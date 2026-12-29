{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

{$push}{$Q-}{$R-}

const
  IR_OPT_CONDITIONS = [opJumpEqual, opJumpNotEqual, opJumpGreater,
    opJumpGreaterEqual, opJumpLess, opJumpLessEqual];
  IR_OPT_JUMPS = [opJump] + IR_OPT_CONDITIONS;
  IR_OPT_COMPARISONS = [opCmpEqual, opCmpNotEqual, opCmpLess, opCmpLessEqual,
    opCmpGreater, opCmpGreaterEqual];
  IR_OPT_PURE = [opLoad, opStore, opCnv, opAdd, opSub, opMul, opNeg, opNot,
    opAnd, opOr, opXor, opShl, opShr] + IR_OPT_COMPARISONS;
  IR_OPT_DEFINES = IR_OPT_PURE + [opDiv, opMod, opPow, opSelfCall,
    opCallAddress, opArrayRead, opArraySize, opBufferLoad];
  IR_OPT_SUBSTITUTABLE = IR_OPT_PURE + [opDiv, opMod] + IR_OPT_CONDITIONS;
  IR_OPT_REUSABLE = [opAdd, opSub, opMul, opAnd, opOr, opXor, opShl, opShr] +
    IR_OPT_COMPARISONS;
  IR_OPT_INTEGERS = [dtInt32, dtInt64, dtBoolean];
  IR_OPT_VALUES = IR_OPT_INTEGERS + [dtDouble];
  IR_OPT_LIMIT = 8000000;
  IR_OPT_ROUNDS = 8;
  IR_OPT_REUSE_DEPTH = 64;

type
  TTopazIRFacts = record
    Known: array of Boolean;
    Values: array of Int64;
    Copies: array of TTopazIRData;
    Copied: array of Boolean;
  end;

function IRNormalize(AType: TTopazIRDataType; AValue: Int64): Int64;
begin
  case AType of
    dtInt32: Result := Int64(LongInt(AValue));
    dtBoolean: Result := Ord(AValue <> 0);
    else
      Result := AValue;
  end;
end;

function IRSameData(const A, B: TTopazIRData): Boolean;
begin
  Result := (A.Typ = B.Typ) and (A.Loc = B.Loc) and (A.Imm = B.Imm) and
    (A.Ref = B.Ref);
end;

function IRIsSlot(const AData: TTopazIRData): Boolean;
begin
  Result := not AData.Ref and (IRSlotKey(AData) >= 0);
end;

procedure IRResetFacts(var AFacts: TTopazIRFacts; ACount: SizeInt);
begin
  AFacts.Known := nil;
  AFacts.Values := nil;
  AFacts.Copies := nil;
  AFacts.Copied := nil;
  SetLength(AFacts.Known, ACount);
  SetLength(AFacts.Values, ACount);
  SetLength(AFacts.Copies, ACount);
  SetLength(AFacts.Copied, ACount);
end;

function IRReadValue(const AData: TTopazIRData; const AFacts: TTopazIRFacts;
  out AValue: Int64): Boolean;
var
  Key: SizeInt;
begin
  Result := False;
  AValue := 0;
  if AData.Ref or not (AData.Typ in IR_OPT_INTEGERS) then
    exit;
  if AData.Loc = dlImmediate then begin
    AValue := IRNormalize(AData.Typ, Int64(AData.Imm));
    exit(True);
  end;
  Key := IRSlotKey(AData);
  if Key < 0 then
    exit;
  if not AFacts.Known[Key] then
    exit;
  AValue := IRNormalize(AData.Typ, AFacts.Values[Key]);
  Result := True;
end;

function IREvaluate(const AInstruction: TTopazIRInstruction;
  const AFacts: TTopazIRFacts; out AValue: Int64): Boolean;
var
  A, B, Width: Int64;
begin
  Result := False;
  AValue := 0;
  if not (AInstruction.Code in IR_OPT_PURE + [opDiv, opMod]) or
    not (AInstruction.Dest.Typ in IR_OPT_INTEGERS) or
    not IRIsSlot(AInstruction.Dest) or
    not IRReadValue(AInstruction.Src1, AFacts, A) then
    exit;
  B := 0;
  if not (AInstruction.Code in [opLoad, opStore, opCnv, opNeg, opNot]) and
    not IRReadValue(AInstruction.Src2, AFacts, B) then
    exit;
  case AInstruction.Code of
    opLoad, opStore, opCnv: AValue := A;
    opAdd: AValue := A + B;
    opSub: AValue := A - B;
    opMul: AValue := A * B;
    opAnd: AValue := A and B;
    opOr: AValue := A or B;
    opXor: AValue := A xor B;
    opNeg: AValue := 0 - A;
    opNot:
      if AInstruction.Dest.Typ = dtBoolean then
        AValue := Ord(A = 0)
      else
        AValue := not A;
    opDiv, opMod: begin
      if AInstruction.Unsigned or (B = 0) or (B = -1) then
        exit;
      if AInstruction.Code = opDiv then
        AValue := A div B
      else
        AValue := A mod B;
    end;
    opShl, opShr: begin
      if AInstruction.Dest.Typ = dtBoolean then
        exit;
      Width := 64;
      if AInstruction.Dest.Typ = dtInt32 then
        Width := 32;
      if (B < 0) or (B >= Width) then
        AValue := 0
      else if AInstruction.Code = opShl then
        AValue := Int64(UInt64(A) shl B)
      else if AInstruction.Dest.Typ = dtInt32 then
        AValue := SarLongint(LongInt(A), B)
      else
        AValue := SarInt64(A, B);
    end;
    opCmpEqual: AValue := Ord(A = B);
    opCmpNotEqual: AValue := Ord(A <> B);
    opCmpLess:
      if AInstruction.Unsigned then
        AValue := Ord(UInt64(A) < UInt64(B))
      else
        AValue := Ord(A < B);
    opCmpLessEqual:
      if AInstruction.Unsigned then
        AValue := Ord(UInt64(A) <= UInt64(B))
      else
        AValue := Ord(A <= B);
    opCmpGreater:
      if AInstruction.Unsigned then
        AValue := Ord(UInt64(A) > UInt64(B))
      else
        AValue := Ord(A > B);
    opCmpGreaterEqual:
      if AInstruction.Unsigned then
        AValue := Ord(UInt64(A) >= UInt64(B))
      else
        AValue := Ord(A >= B);
    else
      exit;
  end;
  AValue := IRNormalize(AInstruction.Dest.Typ, AValue);
  Result := True;
end;

procedure IRTransfer(const AInstruction: TTopazIRInstruction;
  var AFacts: TTopazIRFacts);
var
  Key, K: SizeInt;
  Value: Int64;
  Known: Boolean;
begin
  if AInstruction.Code in IR_OPT_JUMPS + [opNone] then
    exit;
  Key := IRSlotKey(AInstruction.Dest);
  if Key < 0 then
    exit;
  Known := IREvaluate(AInstruction, AFacts, Value);
  AFacts.Known[Key] := Known;
  AFacts.Values[Key] := Value;
  AFacts.Copied[Key] := False;
  for K := 0 to High(AFacts.Copied) do
    if AFacts.Copied[K] and (IRSlotKey(AFacts.Copies[K]) = Key) then
      AFacts.Copied[K] := False;
  if not Known and (AInstruction.Code in [opLoad, opStore]) and
    IRIsSlot(AInstruction.Dest) and IRIsSlot(AInstruction.Src1) and
    (AInstruction.Dest.Typ = AInstruction.Src1.Typ) and
    (AInstruction.Dest.Typ in IR_OPT_VALUES) and
    (IRSlotKey(AInstruction.Src1) <> Key) then begin
    AFacts.Copies[Key] := AInstruction.Src1;
    AFacts.Copied[Key] := True;
  end;
end;

function IRSubstitute(var AData: TTopazIRData;
  const AFacts: TTopazIRFacts): Boolean;
var
  Key: SizeInt;
  Value: Int64;
begin
  Result := False;
  if (AData.Loc = dlImmediate) or not IRIsSlot(AData) then
    exit;
  Key := IRSlotKey(AData);
  if IRReadValue(AData, AFacts, Value) then begin
    AData.Loc := dlImmediate;
    AData.Imm := UInt64(Value);
    exit(True);
  end;
  if AFacts.Copied[Key] and (AFacts.Copies[Key].Typ = AData.Typ) then begin
    AData := AFacts.Copies[Key];
    Result := True;
  end;
end;

procedure IRStoreInstead(var AInstruction: TTopazIRInstruction;
  const ASource: TTopazIRData);
begin
  AInstruction.Code := opStore;
  AInstruction.Src1 := ASource;
  AInstruction.Src2 := Default(TTopazIRData);
  AInstruction.Unsigned := False;
end;

function IRSimplify(var AInstruction: TTopazIRInstruction;
  const AFacts: TTopazIRFacts): Boolean;
var
  A, B, Value: Int64;
  KnownA, KnownB: Boolean;
  Taken: Boolean;
begin
  Result := False;
  if AInstruction.Code in IR_OPT_CONDITIONS then begin
    if not IRReadValue(AInstruction.Src1, AFacts, A) or
      not IRReadValue(AInstruction.Src2, AFacts, B) then
      exit;
    case AInstruction.Code of
      opJumpEqual: Taken := A = B;
      opJumpNotEqual: Taken := A <> B;
      opJumpGreater:
        if AInstruction.Unsigned then Taken := UInt64(A) > UInt64(B)
        else Taken := A > B;
      opJumpGreaterEqual:
        if AInstruction.Unsigned then Taken := UInt64(A) >= UInt64(B)
        else Taken := A >= B;
      opJumpLess:
        if AInstruction.Unsigned then Taken := UInt64(A) < UInt64(B)
        else Taken := A < B;
      else
        if AInstruction.Unsigned then Taken := UInt64(A) <= UInt64(B)
        else Taken := A <= B;
    end;
    if Taken then begin
      AInstruction.Code := opJump;
      AInstruction.Src1 := Default(TTopazIRData);
      AInstruction.Src2 := Default(TTopazIRData);
      AInstruction.Unsigned := False;
    end else
      AInstruction.Code := opNone;
    exit(True);
  end;

  if IREvaluate(AInstruction, AFacts, Value) then begin
    if (AInstruction.Code = opStore) and
      (AInstruction.Src1.Loc = dlImmediate) then
      exit;
    IRStoreInstead(AInstruction, TTopazIRData.Create(AInstruction.Dest.Typ,
      dlImmediate, UInt64(Value)));
    exit(True);
  end;

  if not (AInstruction.Code in [opAdd, opSub, opMul]) or
    not (AInstruction.Dest.Typ in IR_OPT_INTEGERS) or
    AInstruction.Src1.Ref or AInstruction.Src2.Ref or
    not (AInstruction.Src1.Typ in IR_OPT_INTEGERS) or
    not (AInstruction.Src2.Typ in IR_OPT_INTEGERS) then
    exit;
  KnownA := IRReadValue(AInstruction.Src1, AFacts, A);
  KnownB := IRReadValue(AInstruction.Src2, AFacts, B);
  Result := True;
  if KnownB and (((B = 0) and (AInstruction.Code <> opMul)) or
    ((B = 1) and (AInstruction.Code = opMul))) then
    IRStoreInstead(AInstruction, AInstruction.Src1)
  else if KnownA and (((A = 0) and (AInstruction.Code = opAdd)) or
    ((A = 1) and (AInstruction.Code = opMul))) then
    IRStoreInstead(AInstruction, AInstruction.Src2)
  else if (AInstruction.Code = opMul) and
    ((KnownA and (A = 0)) or (KnownB and (B = 0))) then
    IRStoreInstead(AInstruction, TTopazIRData.Create(AInstruction.Dest.Typ,
      dlImmediate, 0))
  else
    Result := False;
end;

function IRThreadJumps(var ACode: TTopazIRCode): Boolean;
var
  I, Target, Next, Steps: SizeInt;
begin
  Result := False;
  for I := 0 to High(ACode) do begin
    if not (ACode[I].Code in IR_OPT_JUMPS) then
      continue;
    Target := SizeInt(ACode[I].Dest.Imm);
    Steps := 0;
    while (Target >= 0) and (Target < Length(ACode)) and
      (ACode[Target].Code = opJump) and (Steps < IR_OPT_ROUNDS) do begin
      Next := SizeInt(ACode[Target].Dest.Imm);
      if (Next = Target) or ((Target <= I) and (Next > I)) then
        break;
      Target := Next;
      Inc(Steps);
    end;
    if Target <> SizeInt(ACode[I].Dest.Imm) then begin
      ACode[I].Dest.Imm := Target;
      Result := True;
    end;
    if Target = I + 1 then begin
      ACode[I].Code := opNone;
      Result := True;
    end;
  end;
end;

function IRRemoveUnreachable(var ACode: TTopazIRCode;
  AAbortTarget: SizeInt): Boolean;
var
  Seen: array of Boolean;
  Pending: array of SizeInt;
  Top, At, I: SizeInt;

  procedure Push(AIndex: SizeInt);
  begin
    if (AIndex < 0) or (AIndex >= Length(ACode)) or Seen[AIndex] then
      exit;
    Seen[AIndex] := True;
    Pending[Top] := AIndex;
    Inc(Top);
  end;

begin
  Result := False;
  Seen := nil;
  Pending := nil;
  SetLength(Seen, Length(ACode));
  SetLength(Pending, Length(ACode));
  Top := 0;
  Push(0);
  if AAbortTarget > 0 then
    Push(AAbortTarget);
  while Top > 0 do begin
    Dec(Top);
    At := Pending[Top];
    if ACode[At].Code in IR_OPT_JUMPS then
      Push(SizeInt(ACode[At].Dest.Imm));
    if ACode[At].Code <> opJump then
      Push(At + 1);
  end;
  for I := 0 to High(ACode) do
    if not Seen[I] and (ACode[I].Code <> opNone) then begin
      ACode[I].Code := opNone;
      Result := True;
    end;
end;

function IRPropagate(var ACode: TTopazIRCode; AKeys, AAbortTarget: SizeInt;
  AGlobal: Boolean): Boolean;
var
  Leaders: array of Boolean;
  BlockOf, Starts: array of SizeInt;
  Incoming, Outgoing: array of TTopazIRFacts;
  Ready: array of Boolean;
  Predecessors: array of array of SizeInt;
  Reusable: TTopazIRCode;
  ReuseCount: SizeInt;
  Facts: TTopazIRFacts;
  I, B, Blocks, Passes: SizeInt;
  Stable, Matched: Boolean;
  Instruction: TTopazIRInstruction;

  procedure Link(AFrom, ATo: SizeInt);
  var
    N: SizeInt;
  begin
    if (ATo < 0) or (ATo >= Length(ACode)) then
      exit;
    N := Length(Predecessors[BlockOf[ATo]]);
    SetLength(Predecessors[BlockOf[ATo]], N + 1);
    Predecessors[BlockOf[ATo]][N] := AFrom;
  end;

  procedure CopyFacts(const ASource: TTopazIRFacts; out ATarget: TTopazIRFacts);
  begin
    ATarget.Known := Copy(ASource.Known);
    ATarget.Values := Copy(ASource.Values);
    ATarget.Copies := nil;
    ATarget.Copied := nil;
    SetLength(ATarget.Copies, AKeys);
    SetLength(ATarget.Copied, AKeys);
  end;

  function Meet(ABlock: SizeInt; out AFacts: TTopazIRFacts): Boolean;
  var
    N, K, P: SizeInt;
    First: Boolean;
  begin
    IRResetFacts(AFacts, AKeys);
    if (ABlock = 0) or
      ((AAbortTarget > 0) and (Starts[ABlock] = AAbortTarget)) then
      exit(True);
    First := True;
    for N := 0 to High(Predecessors[ABlock]) do begin
      P := Predecessors[ABlock][N];
      if not Ready[P] then
        continue;
      if First then begin
        CopyFacts(Outgoing[P], AFacts);
        First := False;
      end else
        for K := 0 to AKeys - 1 do
          if AFacts.Known[K] and (not Outgoing[P].Known[K] or
            (Outgoing[P].Values[K] <> AFacts.Values[K])) then
            AFacts.Known[K] := False;
    end;
    Result := not First;
  end;

  procedure Analyze;
  var
    Block, At, Last, K: SizeInt;
    State: TTopazIRFacts;
  begin
    Passes := 0;
    repeat
      Stable := True;
      for Block := 0 to Blocks - 1 do begin
        if not Meet(Block, State) then
          continue;
        CopyFacts(State, Incoming[Block]);
        if Block = Blocks - 1 then
          Last := High(ACode)
        else
          Last := Starts[Block + 1] - 1;
        for At := Starts[Block] to Last do
          IRTransfer(ACode[At], State);
        if Ready[Block] then begin
          for K := 0 to AKeys - 1 do
            if (State.Known[K] <> Outgoing[Block].Known[K]) or
              (State.Known[K] and
              (State.Values[K] <> Outgoing[Block].Values[K])) then
              Stable := False;
        end else
          Stable := False;
        CopyFacts(State, Outgoing[Block]);
        Ready[Block] := True;
      end;
      Inc(Passes);
    until Stable or (Passes > 4 * IR_OPT_ROUNDS);
  end;

  procedure Forget(AKey: SizeInt);
  var
    N, Kept: SizeInt;
  begin
    Kept := 0;
    for N := 0 to ReuseCount - 1 do
      if (IRSlotKey(Reusable[N].Dest) <> AKey) and
        (IRSlotKey(Reusable[N].Src1) <> AKey) and
        (IRSlotKey(Reusable[N].Src2) <> AKey) then begin
        Reusable[Kept] := Reusable[N];
        Inc(Kept);
      end;
    ReuseCount := Kept;
  end;

  function Reuse(var AInstruction: TTopazIRInstruction): Boolean;
  var
    N: SizeInt;
  begin
    Result := False;
    for N := 0 to ReuseCount - 1 do
      if (Reusable[N].Code = AInstruction.Code) and
        (Reusable[N].Unsigned = AInstruction.Unsigned) and
        (Reusable[N].Dest.Typ = AInstruction.Dest.Typ) and
        IRSameData(Reusable[N].Src1, AInstruction.Src1) and
        IRSameData(Reusable[N].Src2, AInstruction.Src2) and
        (IRSlotKey(Reusable[N].Dest) <> IRSlotKey(AInstruction.Dest)) then begin
        IRStoreInstead(AInstruction, Reusable[N].Dest);
        exit(True);
      end;
  end;

begin
  Result := False;
  if (Length(ACode) = 0) or (AKeys = 0) then
    exit;
  Leaders := nil;
  SetLength(Leaders, Length(ACode));
  Leaders[0] := True;
  for I := 0 to High(ACode) do
    if ACode[I].Code in IR_OPT_JUMPS then begin
      if SizeInt(ACode[I].Dest.Imm) < Length(ACode) then
        Leaders[SizeInt(ACode[I].Dest.Imm)] := True;
      if I < High(ACode) then
        Leaders[I + 1] := True;
    end;
  if (AAbortTarget > 0) and (AAbortTarget < Length(ACode)) then
    Leaders[AAbortTarget] := True;

  BlockOf := nil;
  Starts := nil;
  SetLength(BlockOf, Length(ACode));
  Blocks := 0;
  for I := 0 to High(ACode) do begin
    if Leaders[I] then begin
      SetLength(Starts, Blocks + 1);
      Starts[Blocks] := I;
      Inc(Blocks);
    end;
    BlockOf[I] := Blocks - 1;
  end;

  if Int64(Blocks) * AKeys > IR_OPT_LIMIT div 8 then
    AGlobal := False;
  Incoming := nil;
  if AGlobal then begin
    Predecessors := nil;
    Outgoing := nil;
    Ready := nil;
    SetLength(Predecessors, Blocks);
    SetLength(Incoming, Blocks);
    SetLength(Outgoing, Blocks);
    SetLength(Ready, Blocks);
    for I := 0 to High(ACode) do begin
      if ACode[I].Code in IR_OPT_JUMPS then
        Link(BlockOf[I], SizeInt(ACode[I].Dest.Imm));
      if (ACode[I].Code <> opJump) and (I < High(ACode)) and
        (BlockOf[I + 1] <> BlockOf[I]) then
        Link(BlockOf[I], I + 1);
    end;
    Analyze;
    if not Stable then
      AGlobal := False;
  end;

  Reusable := nil;
  SetLength(Reusable, IR_OPT_REUSE_DEPTH);
  ReuseCount := 0;
  IRResetFacts(Facts, AKeys);
  for I := 0 to High(ACode) do begin
    if Leaders[I] then begin
      B := BlockOf[I];
      IRResetFacts(Facts, AKeys);
      if AGlobal then
        if Ready[B] then
          CopyFacts(Incoming[B], Facts);
      ReuseCount := 0;
    end;
    Instruction := ACode[I];
    if Instruction.Code = opNone then
      continue;
    if Instruction.Code in IR_OPT_SUBSTITUTABLE then begin
      if IRSubstitute(Instruction.Src1, Facts) then
        Result := True;
      if IRSubstitute(Instruction.Src2, Facts) then
        Result := True;
    end;
    if IRSimplify(Instruction, Facts) then
      Result := True;
    Matched := False;
    if AGlobal and (Instruction.Code in IR_OPT_REUSABLE) and
      (Instruction.Dest.Typ in IR_OPT_INTEGERS) and
      IRIsSlot(Instruction.Dest) then begin
      Matched := Reuse(Instruction);
      if Matched then
        Result := True;
    end;
    ACode[I] := Instruction;
    IRTransfer(Instruction, Facts);
    if not (Instruction.Code in IR_OPT_JUMPS) and
      (IRSlotKey(Instruction.Dest) >= 0) then begin
      Forget(IRSlotKey(Instruction.Dest));
      if AGlobal and not Matched and (Instruction.Code in IR_OPT_REUSABLE) and
        (Instruction.Dest.Typ in IR_OPT_INTEGERS) and
        IRIsSlot(Instruction.Dest) and
        (IRSlotKey(Instruction.Src1) <> IRSlotKey(Instruction.Dest)) and
        (IRSlotKey(Instruction.Src2) <> IRSlotKey(Instruction.Dest)) and
        (ReuseCount < IR_OPT_REUSE_DEPTH) then begin
        Reusable[ReuseCount] := Instruction;
        Inc(ReuseCount);
      end;
    end;
  end;
end;

function IRRemoveDead(var ACode: TTopazIRCode; AKeys, AAbortTarget: SizeInt;
  const ANamed: array of SizeInt): Boolean;
var
  Live: array of array of Boolean;
  Named, Current: array of Boolean;
  I, K, Key: SizeInt;
  Stable: Boolean;

  procedure Join(AIndex: SizeInt);
  var
    N: SizeInt;
  begin
    if (AIndex < 0) or (AIndex >= Length(ACode)) then
      exit;
    for N := 0 to AKeys - 1 do
      if Live[AIndex][N] then
        Current[N] := True;
  end;

  procedure LiveOut(AIndex: SizeInt);
  begin
    FillChar(Current[0], Length(Current), 0);
    if ACode[AIndex].Code in IR_OPT_JUMPS then
      Join(SizeInt(ACode[AIndex].Dest.Imm));
    if ACode[AIndex].Code <> opJump then
      Join(AIndex + 1);
    if (AAbortTarget > 0) and not (ACode[AIndex].Code in IR_OPT_PURE) then
      Join(AAbortTarget);
  end;

  procedure Use(const AData: TTopazIRData);
  var
    N: SizeInt;
  begin
    N := IRSlotKey(AData);
    if N >= 0 then
      Current[N] := True;
  end;

begin
  Result := False;
  if (Length(ACode) = 0) or (AKeys = 0) or
    (Int64(Length(ACode)) * AKeys > IR_OPT_LIMIT) then
    exit;
  Named := nil;
  SetLength(Named, AKeys);
  for I := 0 to High(ANamed) do
    if (ANamed[I] >= 0) and (ANamed[I] < AKeys) then
      Named[ANamed[I]] := True;
  Current := nil;
  SetLength(Current, AKeys);
  Live := nil;
  SetLength(Live, Length(ACode), AKeys);

  repeat
    Stable := True;
    for I := High(ACode) downto 0 do begin
      LiveOut(I);
      if ACode[I].Code <> opNone then begin
        if not (ACode[I].Code in IR_OPT_JUMPS) then begin
          Key := IRSlotKey(ACode[I].Dest);
          if Key >= 0 then
            if (ACode[I].Code in IR_OPT_DEFINES) and not ACode[I].Dest.Ref then
              Current[Key] := False
            else
              Current[Key] := True;
        end;
        Use(ACode[I].Src1);
        Use(ACode[I].Src2);
      end;
      for K := 0 to AKeys - 1 do
        if Current[K] and not Live[I][K] then begin
          Live[I][K] := True;
          Stable := False;
        end;
    end;
  until Stable;

  for I := 0 to High(ACode) do begin
    if not (ACode[I].Code in IR_OPT_PURE) or not IRIsSlot(ACode[I].Dest) or
      not (ACode[I].Dest.Typ in IR_OPT_VALUES) or
      not (ACode[I].Src1.Typ in IR_OPT_VALUES + [dtUnused]) or
      not (ACode[I].Src2.Typ in IR_OPT_VALUES + [dtUnused]) then
      continue;
    Key := IRSlotKey(ACode[I].Dest);
    if Named[Key] then
      continue;
    LiveOut(I);
    if not Current[Key] then begin
      ACode[I].Code := opNone;
      Result := True;
    end;
  end;
end;

procedure TTopazIRFunctionContext.Compact(const ACode: TTopazIRCode);
var
  Map: array of SizeInt;
  Instruction: TTopazIRInstruction;
  I, Kept, Count: SizeInt;
begin
  Count := Length(ACode);
  Map := nil;
  SetLength(Map, Count + 1);
  Kept := 0;
  for I := 0 to Count - 1 do begin
    Map[I] := Kept;
    if ACode[I].Code <> opNone then
      Inc(Kept);
  end;
  Map[Count] := Kept;
  FInstructions.Clear;
  for I := 0 to Count - 1 do
    if ACode[I].Code <> opNone then begin
      Instruction := ACode[I];
      if (Instruction.Code in IR_OPT_JUMPS) and
        (SizeInt(Instruction.Dest.Imm) <= Count) then
        Instruction.Dest.Imm := Map[SizeInt(Instruction.Dest.Imm)];
      FInstructions.Add(Instruction);
    end;
  if (FAbortTarget > 0) and (FAbortTarget <= Count) then
    FAbortTarget := Map[FAbortTarget];
end;

function TTopazIRFunctionContext.OptimizeFlow(
  ALevel: TTopazOptimizationLevel): Boolean;
var
  Code: TTopazIRCode;
  Keys, I: SizeInt;

  procedure Count(const AData: TTopazIRData);
  begin
    if IRSlotKey(AData) >= Keys then
      Keys := IRSlotKey(AData) + 1;
  end;

  function Snapshot: TTopazIRCode;
  var
    N: SizeInt;
  begin
    Result := nil;
    SetLength(Result, FInstructions.Size);
    for N := 0 to FInstructions.Size - 1 do
      Result[N] := FInstructions[N];
  end;

begin
  Result := False;
  Code := Snapshot;
  Keys := 0;
  for I := 0 to High(Code) do begin
    if Code[I].Code in [opYield, opResume] then
      exit;
    if (Code[I].Code in IR_OPT_JUMPS) and
      (QWord(Code[I].Dest.Imm) > QWord(Length(Code))) then
      exit;
    if not (Code[I].Code in IR_OPT_JUMPS) then
      Count(Code[I].Dest);
    Count(Code[I].Src1);
    Count(Code[I].Src2);
  end;

  if ALevel >= tlO3 then
    if IRPropagate(Code, Keys, FAbortTarget, ALevel >= tlO4) then
      Result := True;
  if IRThreadJumps(Code) then
    Result := True;
  if IRRemoveUnreachable(Code, FAbortTarget) then
    Result := True;
  if Result then begin
    Compact(Code);
    Code := Snapshot;
  end;
  if (ALevel >= tlO3) and IRRemoveDead(Code, Keys, FAbortTarget, FNamed) then
  begin
    Compact(Code);
    Result := True;
  end;
end;

procedure TTopazIRFunctionContext.Optimize(ALevel: TTopazOptimizationLevel);
var
  I, Rounds: SizeInt;
begin
  for I := 0 to FSubcontexts.Count - 1 do
    FSubcontexts[I].Optimize(ALevel);

  if ALevel = tlO0 then
    exit;
  Peephole;
  if ALevel < tlO2 then
    exit;

  Rounds := 0;
  while (Rounds < IR_OPT_ROUNDS) and OptimizeFlow(ALevel) do begin
    Peephole;
    Inc(Rounds);
  end;
end;

{$pop}
