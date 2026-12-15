{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type

  TTopazX64Emitter = class;
  TTopazNativeEmitter = TTopazX64Emitter;

  { TTopazX64Emitter }

  TTopazX64Emitter = class(TTopazNativeBaseEmitter)
  private
    FCacheSlots: array of Int32;
    FCacheRegisters: array of Byte;
    FCacheFloats: array of Boolean;
    FSaveBase: Int32;

    procedure AllocateRegisters(AContext: TTopazIRFunctionContext);
    function CachedRegister(ADisplacement: Int32; AFloat: Boolean): Integer;
    procedure MoveFrame(ARegister: Byte; AFloat, AStore: Boolean; ADisplacement: Int32);
    procedure MoveSaved(ARegister: Byte; AFloat, AStore: Boolean; ADisplacement: Int32);
    procedure ReloadRegisters(AIntegers, AFloats: Boolean);
    procedure PreserveRegisters(ASave: Boolean);
    procedure LoadRCX(const AData: TTopazIRData);
    procedure EmitCall;
  protected
    procedure AddCodeByte(var ACode: TTopazJITCode; AByte: Byte);
    procedure AddCodeBytes(var ACode: TTopazJITCode; ABytes: array of Byte);

    procedure Emit8(var ACode: TTopazJITCode; AValue: UInt8);
    procedure Emit16(var ACode: TTopazJITCode; AValue: UInt16);
    procedure Emit32(var ACode: TTopazJITCode; AValue: UInt32);
    procedure Emit64(var ACode: TTopazJITCode; AValue: UInt64);

    procedure AddFuncInit(AContext: TTopazIRFunctionContext); inline;
    procedure AddReturn; inline;

    procedure CheckData(const AData: TTopazIRData);
    function SlotDisplacement(const AData: TTopazIRData): Int32;
    procedure LoadRAX(const AData: TTopazIRData);
    procedure StoreRAX(const AData: TTopazIRData);
    procedure LoadDouble(const AData: TTopazIRData);
    procedure StoreDouble(const AData: TTopazIRData);
    procedure EmitInstructions(AContext: TTopazIRFunctionContext);
  public
    function Emit(AContext: TTopazIRFunctionContext): Boolean; override;
    function FrameOffset(const AData: TTopazIRData): SizeInt;
  end;

{ TTopazX64Emitter }

procedure TTopazX64Emitter.AddCodeByte(var ACode: TTopazJITCode; AByte: Byte);
begin
  Insert(AByte, ACode, Length(ACode));
end;

procedure TTopazX64Emitter.AddCodeBytes(var ACode: TTopazJITCode;
  ABytes: array of Byte);
var
  i, prevsize: SizeInt;
begin
  prevsize := Length(ACode);
  SetLength(ACode, prevsize + Length(ABytes));

  for i := prevsize to Length(ACode) - 1 do
    ACode[i] := ABytes[i - prevsize];
end;

procedure TTopazX64Emitter.Emit8(var ACode: TTopazJITCode; AValue: UInt8);
begin
  AddCodeByte(ACode, AValue);
end;

procedure TTopazX64Emitter.Emit16(var ACode: TTopazJITCode; AValue: UInt16);
begin
  AddCodeBytes(ACode, [
    Byte(AValue and $FF),
    Byte((AValue shr 8) and $FF)
  ]);
end;

procedure TTopazX64Emitter.Emit32(var ACode: TTopazJITCode; AValue: UInt32);
begin
  AddCodeBytes(ACode, [
    Byte(AValue and $FF),
    Byte((AValue shr 8) and $FF),
    Byte((AValue shr 16) and $FF),
    Byte((AValue shr 24) and $FF)
  ]);
end;

procedure TTopazX64Emitter.Emit64(var ACode: TTopazJITCode; AValue: UInt64);
begin
  AddCodeBytes(ACode, [
    Byte(AValue and $FF),
    Byte((AValue shr 8) and $FF),
    Byte((AValue shr 16) and $FF),
    Byte((AValue shr 24) and $FF),
    Byte((AValue shr 32) and $FF),
    Byte((AValue shr 40) and $FF),
    Byte((AValue shr 48) and $FF),
    Byte((AValue shr 56) and $FF)
  ]);
end;

procedure TTopazX64Emitter.AddFuncInit(AContext: TTopazIRFunctionContext);
begin
  AddCodeBytes(FOutput, [
    $55,
    $48, $89, $E5
  ]);

end;

procedure TTopazX64Emitter.AddReturn;
begin
  AddCodeBytes(FOutput, [
    $C9,
    $C3
  ]);
end;

procedure TTopazX64Emitter.AllocateRegisters(AContext: TTopazIRFunctionContext);
const
  {$ifdef Windows}
  INTEGER_POOL: array[0..6] of Byte = (3, 12, 13, 14, 15, 6, 7);
  {$else}
  INTEGER_POOL: array[0..4] of Byte = (3, 12, 13, 14, 15);
  {$endif}
  FLOAT_POOL: array[0..9] of Byte = (6, 7, 8, 9, 10, 11, 12, 13, 14, 15);
type

  { TCandidate }

  TCandidate = record
    Slot: Int32;
    Weight: Int64;
    Kind: Integer;
  end;
var
  Candidates: array of TCandidate;
  Depth: array of Integer;
  Instruction: TTopazIRInstruction;
  I, K, Best, Count, IntegerUsed, FloatUsed: SizeInt;
  Weight: Int64;

  procedure Visit(const AData: TTopazIRData);
  var
    Slot: Int32;
    Kind, N: Integer;
  begin
    if (AData.Typ = dtUnused) or not (AData.Loc in [dlRegister, dlStack]) then
      exit;
    Slot := SlotDisplacement(AData);
    if AData.Typ = dtDouble then
      Kind := 1
    else if AData.Typ in [dtInt32, dtInt64, dtBoolean, dtArrayInt32,
      dtArrayDouble] then
      Kind := 0
    else
      Kind := 2;
    for N := 0 to Count - 1 do
      if Candidates[N].Slot = Slot then begin
        if Candidates[N].Kind <> Kind then
          Candidates[N].Kind := 2;
        Inc(Candidates[N].Weight, Weight);
        exit;
      end;
    if Count = Length(Candidates) then
      SetLength(Candidates, Count * 2 + 16);
    Candidates[Count].Slot := Slot;
    Candidates[Count].Kind := Kind;
    Candidates[Count].Weight := Weight;
    Inc(Count);
  end;

begin
  FCacheSlots := nil;
  FCacheRegisters := nil;
  FCacheFloats := nil;
  Candidates := nil;
  Count := 0;
  Depth := nil;
  SetLength(Depth, AContext.Instructions.Size);
  for I := 0 to AContext.Instructions.Size - 1 do begin
    Instruction := AContext.Instructions[I];
    if (Instruction.Code in [opJump, opJumpEqual, opJumpNotEqual, opJumpGreater,
       opJumpGreaterEqual, opJumpLess, opJumpLessEqual]) and
       (SizeInt(Instruction.Dest.Imm) <= I) then
      for K := SizeInt(Instruction.Dest.Imm) to I do
        Inc(Depth[K]);
  end;
  for I := 0 to AContext.Instructions.Size - 1 do begin
    Instruction := AContext.Instructions[I];
    K := Depth[I];
    if K > 4 then
      K := 4;
    Weight := Int64(1) shl (3 * K);
    Visit(Instruction.Src1);
    Visit(Instruction.Src2);
    Visit(Instruction.Dest);
  end;

  IntegerUsed := 0;
  FloatUsed := 0;
  repeat
    Best := -1;
    for I := 0 to Count - 1 do
      if (((Candidates[I].Kind = 0) and (IntegerUsed < Length(INTEGER_POOL))) or
         ((Candidates[I].Kind = 1) and (FloatUsed < Length(FLOAT_POOL)))) and
         ((Best < 0) or (Candidates[I].Weight > Candidates[Best].Weight)) then
        Best := I;
    if Best < 0 then
      break;
    K := Length(FCacheSlots);
    SetLength(FCacheSlots, K + 1);
    SetLength(FCacheFloats, K + 1);
    SetLength(FCacheRegisters, K + 1);
    FCacheSlots[K] := Candidates[Best].Slot;
    FCacheFloats[K] := Candidates[Best].Kind = 1;
    if FCacheFloats[K] then begin
      FCacheRegisters[K] := FLOAT_POOL[FloatUsed];
      Inc(FloatUsed);
    end else begin
      FCacheRegisters[K] := INTEGER_POOL[IntegerUsed];
      Inc(IntegerUsed);
    end;
    Candidates[Best].Kind := 2;
  until False;
end;

function TTopazX64Emitter.CachedRegister(ADisplacement: Int32;
  AFloat: Boolean): Integer;
var
  I: SizeInt;
begin
  Result := -1;
  for I := 0 to High(FCacheSlots) do
    if (FCacheSlots[I] = ADisplacement) and (FCacheFloats[I] = AFloat) then
      exit(FCacheRegisters[I]);
end;

procedure TTopazX64Emitter.MoveFrame(ARegister: Byte; AFloat, AStore: Boolean;
  ADisplacement: Int32);
begin
  if AFloat then begin
    AddCodeByte(FOutput, $F2);
    if ARegister >= 8 then
      AddCodeByte(FOutput, $44);
    AddCodeBytes(FOutput, [$0F, $10 + Ord(AStore)]);
  end else begin
    AddCodeByte(FOutput, $48 or ((ARegister shr 3) shl 2));
    if AStore then
      AddCodeByte(FOutput, $89)
    else
      AddCodeByte(FOutput, $8B);
  end;
  AddCodeByte(FOutput, $85 or ((ARegister and 7) shl 3));
  Emit32(FOutput, UInt32(ADisplacement));
end;

procedure TTopazX64Emitter.MoveSaved(ARegister: Byte; AFloat, AStore: Boolean;
  ADisplacement: Int32);
begin
  if not AFloat then begin
    MoveFrame(ARegister, False, AStore, ADisplacement);
    exit;
  end;
  if ARegister >= 8 then
    AddCodeByte(FOutput, $44);
  AddCodeBytes(FOutput, [$0F, $10 + Ord(AStore),
    Byte($85 or ((ARegister and 7) shl 3))]);
  Emit32(FOutput, UInt32(ADisplacement));
end;

procedure TTopazX64Emitter.ReloadRegisters(AIntegers, AFloats: Boolean);
var
  I: SizeInt;
begin
  for I := 0 to High(FCacheSlots) do
    if (FCacheFloats[I] and AFloats) or (not FCacheFloats[I] and AIntegers) then
      MoveFrame(FCacheRegisters[I], FCacheFloats[I], False, FCacheSlots[I]);
end;

procedure TTopazX64Emitter.PreserveRegisters(ASave: Boolean);
var
  I: SizeInt;
  Offset, IntegerCount, FloatCount: Int32;
begin
  IntegerCount := 0;
  FloatCount := 0;
  for I := 0 to High(FCacheSlots) do begin
    if FCacheFloats[I] then begin
      {$ifndef Windows}
      continue;
      {$endif}
      Inc(FloatCount);
      Offset := FSaveBase - 56 - 16 * FloatCount;
    end else begin
      Inc(IntegerCount);
      Offset := FSaveBase - 8 * IntegerCount;
    end;
    MoveSaved(FCacheRegisters[I], FCacheFloats[I], ASave, Offset);
  end;
end;

procedure TTopazX64Emitter.LoadRCX(const AData: TTopazIRData);
var
  Register: Integer;
begin
  Register := -1;
  if (AData.Loc in [dlRegister, dlStack]) and (AData.Typ = dtInt64) then
    Register := CachedRegister(SlotDisplacement(AData), False);
  if Register >= 0 then
    AddCodeBytes(FOutput, [Byte($48 or ((Register shr 3) shl 2)), $89,
      Byte($C1 or ((Register and 7) shl 3))])
  else begin
    LoadRAX(AData);
    AddCodeBytes(FOutput, [$48, $89, $C1]);
  end;
end;

procedure TTopazX64Emitter.EmitCall;
begin
  AddCodeBytes(FOutput, [$FF, $D0]);
  {$ifndef Windows}
  ReloadRegisters(False, True);
  {$endif}
end;

procedure TTopazX64Emitter.CheckData(const AData: TTopazIRData);
begin
  if not (AData.Typ in [dtInt32, dtInt64, dtSingle, dtDouble, dtBoolean,
     dtArrayInt32, dtArrayDouble]) or AData.Ref then
    raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
      TTopazSourcePosition.Empty, secCustom,
      [TopazMessage(tmUnsupportedNativeValueType)]);
end;

function TTopazX64Emitter.FrameOffset(const AData: TTopazIRData): SizeInt;
begin
  Result := SlotDisplacement(AData);
end;

function TTopazX64Emitter.SlotDisplacement(const AData: TTopazIRData): Int32;
begin
  case AData.Loc of
    dlRegister:
      if AData.Typ in [dtSingle, dtDouble] then
        Result := -8 * (INTEGER_REGISTERS + Int32(AData.Imm) + 1)
      else
        Result := -8 * (Int32(AData.Imm) + 1);
    dlStack: Result := -8 * (INTEGER_REGISTERS + FLOAT_REGISTERS + Int32(AData.Imm) + 1);
    else
      raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
        TTopazSourcePosition.Empty, secCustom, [
            TopazMessage(tmInvalidNativeVariableLocation)]);
  end;
end;

procedure TTopazX64Emitter.LoadRAX(const AData: TTopazIRData);
var
  Register: Integer;
begin
  CheckData(AData);
  if AData.Typ in [dtSingle, dtDouble] then
    raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
      TTopazSourcePosition.Empty, secCustom, [TopazMessage(tmExpectedANativeInteger)]);
  if AData.Loc = dlImmediate then begin
    AddCodeBytes(FOutput, [$48, $B8]);
    Emit64(FOutput, AData.Imm);
  end else begin
    Register := CachedRegister(SlotDisplacement(AData), False);
    if Register >= 0 then
      AddCodeBytes(FOutput, [Byte($48 or ((Register shr 3) shl 2)), $89,
        Byte($C0 or ((Register and 7) shl 3))])
    else begin
      AddCodeBytes(FOutput, [$48, $8B, $85]);
      Emit32(FOutput, UInt32(SlotDisplacement(AData)));
    end;
  end;
  if AData.Typ = dtInt32 then
    AddCodeBytes(FOutput, [$48, $63, $C0]);
  if AData.Typ = dtBoolean then
    AddCodeBytes(FOutput, [$48, $85, $C0, $0F, $95, $C0, $48, $0F, $B6, $C0]);
end;

procedure TTopazX64Emitter.StoreRAX(const AData: TTopazIRData);
var
  Register: Integer;
begin
  CheckData(AData);
  if AData.Typ in [dtSingle, dtDouble] then
    raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
      TTopazSourcePosition.Empty, secCustom, [TopazMessage(tmExpectedANativeInteger)]);
  if AData.Typ = dtInt32 then
    AddCodeBytes(FOutput, [$48, $63, $C0]);
  if AData.Typ = dtBoolean then
    AddCodeBytes(FOutput, [$48, $85, $C0, $0F, $95, $C0, $48, $0F, $B6, $C0]);
  AddCodeBytes(FOutput, [$48, $89, $85]);
  Emit32(FOutput, UInt32(SlotDisplacement(AData)));
  Register := CachedRegister(SlotDisplacement(AData), False);
  if Register >= 0 then
    AddCodeBytes(FOutput, [Byte($48 or (Register shr 3)), $89,
      Byte($C0 or (Register and 7))]);
end;

procedure TTopazX64Emitter.LoadDouble(const AData: TTopazIRData);
var
  Register: Integer;
begin
  CheckData(AData);
  Register := -1;
  if (AData.Typ = dtDouble) and (AData.Loc in [dlRegister, dlStack]) then
    Register := CachedRegister(SlotDisplacement(AData), True);
  if Register >= 0 then begin
    AddCodeByte(FOutput, $66);
    if Register >= 8 then
      AddCodeByte(FOutput, $41);
    AddCodeBytes(FOutput, [$0F, $28, Byte($C0 or (Register and 7))]);
  end else if not (AData.Typ in [dtSingle, dtDouble]) then begin
    LoadRAX(AData);
    AddCodeBytes(FOutput, [$66, $0F, $EF, $C0, $F2, $48, $0F, $2A, $C0]);
  end else if AData.Loc = dlImmediate then begin
    AddCodeBytes(FOutput, [$48, $B8]);
    Emit64(FOutput, AData.Imm);
    AddCodeBytes(FOutput, [$66, $48, $0F, $6E, $C0]);
    if AData.Typ = dtSingle then
      AddCodeBytes(FOutput, [$F3, $0F, $5A, $C0]);
  end else begin
    if AData.Typ = dtSingle then
      AddCodeBytes(FOutput, [$F3, $0F, $10, $85])
    else
      AddCodeBytes(FOutput, [$F2, $0F, $10, $85]);
    Emit32(FOutput, UInt32(SlotDisplacement(AData)));
    if AData.Typ = dtSingle then
      AddCodeBytes(FOutput, [$F3, $0F, $5A, $C0]);
  end;
end;

procedure TTopazX64Emitter.StoreDouble(const AData: TTopazIRData);
var
  Register: Integer;
begin
  CheckData(AData);
  if not (AData.Typ in [dtSingle, dtDouble]) then
    raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
      TTopazSourcePosition.Empty, secCustom, [TopazMessage(tmExpectedANativeDouble)]);
  if AData.Typ = dtSingle then begin
    AddCodeBytes(FOutput, [$F2, $0F, $5A, $C0]);
    AddCodeBytes(FOutput, [$F3, $0F, $11, $85]);
  end else
    AddCodeBytes(FOutput, [$F2, $0F, $11, $85]);
  Emit32(FOutput, UInt32(SlotDisplacement(AData)));
  if AData.Typ <> dtDouble then
    exit;
  Register := CachedRegister(SlotDisplacement(AData), True);
  if Register >= 0 then begin
    AddCodeByte(FOutput, $66);
    if Register >= 8 then
      AddCodeByte(FOutput, $44);
    AddCodeBytes(FOutput, [$0F, $28, Byte($C0 or ((Register and 7) shl 3))]);
  end;
end;

procedure TTopazX64Emitter.EmitInstructions(AContext: TTopazIRFunctionContext);
var
  Instruction: TTopazIRInstruction;
  Offsets, PatchPositions, PatchTargets: array of SizeInt;
  PatchCount: SizeInt;
  ArgFloat: array[0..3] of Boolean;
  ArgCount: SizeInt;
  k, SlotCount: SizeInt;
  ResumeAt, ResumeFrom: array[0..TOPAZ_GENERATOR_MAX_YIELDS] of SizeInt;

  procedure LoadArguments;
  {$ifndef Windows}
  const
    INTEGER_ARGUMENT: array[0..3] of Byte = ($7C, $74, $54, $4C);
  var
    K, IntegerIndex, FloatIndex: SizeInt;
  {$endif}
  begin
    {$ifdef Windows}
    AddCodeBytes(FOutput, [
      $48, $8B, $4C, $24, $20,
      $48, $8B, $54, $24, $28,
      $4C, $8B, $44, $24, $30,
      $4C, $8B, $4C, $24, $38,
      $F3, $0F, $7E, $44, $24, $20,
      $F3, $0F, $7E, $4C, $24, $28,
      $F3, $0F, $7E, $54, $24, $30,
      $F3, $0F, $7E, $5C, $24, $38]);
    {$else}
    IntegerIndex := 0;
    FloatIndex := 0;
    for K := 0 to ArgCount - 1 do
      if ArgFloat[K] then begin
        AddCodeBytes(FOutput, [$F3, $0F, $7E, Byte($44 + 8 * FloatIndex), $24,
          Byte($20 + 8 * K)]);
        Inc(FloatIndex);
      end else begin
        AddCodeBytes(FOutput, [$48, $8B, INTEGER_ARGUMENT[IntegerIndex], $24,
          Byte($20 + 8 * K)]);
        Inc(IntegerIndex);
      end;
    {$endif}
    ArgCount := 0;
  end;

  procedure FloatBinary;
  begin
    LoadDouble(Instruction.Src2);
    AddCodeBytes(FOutput, [$66, $0F, $28, $C8]);
    LoadDouble(Instruction.Src1);
    if Instruction.Dest.Typ = dtSingle then begin
      AddCodeBytes(FOutput, [$F2, $0F, $5A, $C0, $F2, $0F, $5A, $C9]);
      case Instruction.Code of
        opAdd: AddCodeBytes(FOutput, [$F3, $0F, $58, $C1]);
        opSub: AddCodeBytes(FOutput, [$F3, $0F, $5C, $C1]);
        opMul: AddCodeBytes(FOutput, [$F3, $0F, $59, $C1]);
        opDiv: AddCodeBytes(FOutput, [$F3, $0F, $5E, $C1]);
      end;
      AddCodeBytes(FOutput, [$F3, $0F, $5A, $C0]);
    end else
      case Instruction.Code of
        opAdd: AddCodeBytes(FOutput, [$F2, $0F, $58, $C1]);
        opSub: AddCodeBytes(FOutput, [$F2, $0F, $5C, $C1]);
        opMul: AddCodeBytes(FOutput, [$F2, $0F, $59, $C1]);
        opDiv: AddCodeBytes(FOutput, [$F2, $0F, $5E, $C1]);
      end;
    StoreDouble(Instruction.Dest);
  end;

  procedure EmitCallHelper(AAddress: Pointer; AFloatArgs: Boolean);
  begin
    if AFloatArgs then begin
      LoadDouble(Instruction.Src2);
      AddCodeBytes(FOutput, [$66, $0F, $28, $C8]);
      LoadDouble(Instruction.Src1);
    end else begin
      LoadRAX(Instruction.Src1);
      {$ifdef Windows}
      AddCodeBytes(FOutput, [$48, $89, $C1]);
      LoadRAX(Instruction.Src2);
      AddCodeBytes(FOutput, [$48, $89, $C2]);
      {$else}
      AddCodeBytes(FOutput, [$48, $89, $C7]);
      LoadRAX(Instruction.Src2);
      AddCodeBytes(FOutput, [$48, $89, $C6]);
      {$endif}
    end;
    AddCodeBytes(FOutput, [$48, $B8]);
    Emit64(FOutput, UInt64(PtrUInt(AAddress)));
    EmitCall;
    if AFloatArgs then
      StoreDouble(Instruction.Dest)
    else
      StoreRAX(Instruction.Dest);
  end;

  procedure EmitAbortOnError;
  begin
    AddCodeBytes(FOutput, [$48, $B8]);
    Emit64(FOutput, UInt64(PtrUInt(@PeekNativeRuntimeError)));
    EmitCall;
    AddCodeBytes(FOutput, [$85, $C0, $0F, $85]);
    PatchPositions[PatchCount] := Length(FOutput);
    if AContext.AbortTarget > 0 then
      PatchTargets[PatchCount] := AContext.AbortTarget
    else
      PatchTargets[PatchCount] := AContext.Instructions.Size;
    Inc(PatchCount);
    Emit32(FOutput, 0);
  end;

  procedure EmitInterruptPoll;
  var
    SkipPosition: SizeInt;
    Helper: Pointer;
    Interval: UInt32;
  begin
    if AContext.Name = '@LOOP' then begin
      Helper := NativeLoopPollHelper;
      Interval := $100;
    end else begin
      Helper := NativeInterruptHelper;
      Interval := $1000;
    end;
    if not Assigned(Helper) then
      exit;
    AddCodeBytes(FOutput, [$48, $FF, $4C, $24, $40, $0F, $85]);
    SkipPosition := Length(FOutput);
    Emit32(FOutput, 0);
    AddCodeBytes(FOutput, [$48, $C7, $44, $24, $40]);
    Emit32(FOutput, Interval);
    AddCodeBytes(FOutput, [$48, $89, {$ifdef Windows}$E9{$else}$EF{$endif}, $48, $B8]);
    Emit64(FOutput, UInt64(PtrUInt(Helper)));
    AddCodeBytes(FOutput, [$FF, $D0]);
    ReloadRegisters(True, True);
    EmitAbortOnError;
    PInt32(@FOutput[SkipPosition])^ := Length(FOutput) - (SkipPosition + 4);
  end;

  procedure EmitIntegerDivision;
  var
    SlowPosition, DonePosition: SizeInt;
  begin
    LoadRCX(Instruction.Src2);
    LoadRAX(Instruction.Src1);
    AddCodeBytes(FOutput, [$48, $8D, $51, $01, $48, $83, $FA, $01, $0F, $86]);
    SlowPosition := Length(FOutput);
    Emit32(FOutput, 0);
    AddCodeBytes(FOutput, [$48, $99, $48, $F7, $F9]);
    if Instruction.Code = opMod then
      AddCodeBytes(FOutput, [$48, $89, $D0]);
    StoreRAX(Instruction.Dest);
    AddCodeByte(FOutput, $E9);
    DonePosition := Length(FOutput);
    Emit32(FOutput, 0);
    PInt32(@FOutput[SlowPosition])^ := Length(FOutput) - (SlowPosition + 4);
    if Instruction.Code = opDiv then
      EmitCallHelper(@NativeIntegerDivide, False)
    else
      EmitCallHelper(@NativeIntegerModulo, False);
    EmitAbortOnError;
    PInt32(@FOutput[DonePosition])^ := Length(FOutput) - (DonePosition + 4);
  end;

  procedure EmitArrayAccess;
  var
    Helper: Pointer;
    SkipPosition: SizeInt;
  begin
    if Instruction.Code = opArraySize then
      Helper := NativeArraySizeHelper
    else if Instruction.Dest.Typ = dtDouble then
      Helper := NativeArrayDoubleHelper
    else if Instruction.Dest.Typ = dtInt32 then
      Helper := NativeArrayInt32Helper
    else
      Helper := nil;
    if not Assigned(Helper) then
      raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
        TTopazSourcePosition.Empty, secCustom, [
            TopazMessage(tmUnsupportedNativeArrayAccess)]);
    LoadRAX(Instruction.Src1);
    AddCodeBytes(FOutput, [$48, $89, {$ifdef Windows}$C1{$else}$C7{$endif}]);
    if Instruction.Code = opArrayRead then begin
      LoadRAX(Instruction.Src2);
      AddCodeBytes(FOutput, [$48, $89, {$ifdef Windows}$C2{$else}$C6{$endif}]);
    end;
    AddCodeBytes(FOutput, [$48, $B8]);
    Emit64(FOutput, UInt64(PtrUInt(Helper)));
    EmitCall;
    if Instruction.Dest.Typ = dtDouble then
      StoreDouble(Instruction.Dest)
    else
      StoreRAX(Instruction.Dest);
    if Instruction.Code = opArrayRead then begin
      if Instruction.Dest.Typ = dtDouble then
        AddCodeBytes(FOutput, [$66, $48, $0F, $7E, $C0]);
      AddCodeBytes(FOutput, [$48, $85, $C0, $0F, $85]);
      SkipPosition := Length(FOutput);
      Emit32(FOutput, 0);
      EmitAbortOnError;
      PInt32(@FOutput[SkipPosition])^ := Length(FOutput) - (SkipPosition + 4);
    end;
  end;

  procedure EmitShift;
  var
    Wide, Immediate: Boolean;
    Width: Int64;
    Operation: Byte;
  begin
    Wide := Instruction.Dest.Typ <> dtInt32;
    Width := 32;
    if Wide then
      Width := 64;
    if Instruction.Code = opShl then
      Operation := $E0
    else if Instruction.Dest.Typ in [dtInt32, dtInt8, dtInt16, dtInt64] then
      Operation := $F8
    else
      Operation := $E8;
    Immediate := Instruction.Src2.Loc = dlImmediate;
    if not Immediate then
      LoadRCX(Instruction.Src2);
    LoadRAX(Instruction.Src1);
    if Immediate then begin
      if (Int64(Instruction.Src2.Imm) < 0) or (Int64(Instruction.Src2.Imm) >= Width) then
        AddCodeBytes(FOutput, [$31, $C0])
      else begin
        if Wide then
          AddCodeByte(FOutput, $48);
        AddCodeBytes(FOutput, [$C1, Operation, Byte(Instruction.Src2.Imm)]);
      end;
    end else begin
      AddCodeBytes(FOutput, [$48, $83, $F9, Byte(Width), $48, $19, $D2]);
      if Wide then
        AddCodeByte(FOutput, $48);
      AddCodeBytes(FOutput, [$D3, Operation, $48, $21, $D0]);
    end;
    StoreRAX(Instruction.Dest);
  end;

  procedure EmitComparison;
  var
    IsFloat: Boolean;
  begin
    IsFloat := Instruction.Src1.Typ in [dtSingle, dtDouble];
    if IsFloat then begin
      LoadDouble(Instruction.Src1);
      AddCodeBytes(FOutput, [$66, $0F, $28, $C8]);
      LoadDouble(Instruction.Src2);
      AddCodeBytes(FOutput, [$66, $0F, $2E, $C8]);
    end else begin
      LoadRCX(Instruction.Src2);
      LoadRAX(Instruction.Src1);
      AddCodeBytes(FOutput, [$48, $39, $C8]);
    end;
    if IsFloat then
      case Instruction.Code of
        opCmpEqual: AddCodeBytes(FOutput, [$0F, $94, $C0]);
        opCmpNotEqual: AddCodeBytes(FOutput, [$0F, $95, $C0]);
        opCmpLess: AddCodeBytes(FOutput, [$0F, $92, $C0]);
        opCmpLessEqual: AddCodeBytes(FOutput, [$0F, $96, $C0]);
        opCmpGreater: AddCodeBytes(FOutput, [$0F, $97, $C0]);
        opCmpGreaterEqual: AddCodeBytes(FOutput, [$0F, $93, $C0]);
      end
    else if Instruction.Unsigned then
      case Instruction.Code of
        opCmpEqual: AddCodeBytes(FOutput, [$0F, $94, $C0]);
        opCmpNotEqual: AddCodeBytes(FOutput, [$0F, $95, $C0]);
        opCmpLess: AddCodeBytes(FOutput, [$0F, $92, $C0]);
        opCmpLessEqual: AddCodeBytes(FOutput, [$0F, $96, $C0]);
        opCmpGreater: AddCodeBytes(FOutput, [$0F, $97, $C0]);
        opCmpGreaterEqual: AddCodeBytes(FOutput, [$0F, $93, $C0]);
      end
    else
      case Instruction.Code of
        opCmpEqual: AddCodeBytes(FOutput, [$0F, $94, $C0]);
        opCmpNotEqual: AddCodeBytes(FOutput, [$0F, $95, $C0]);
        opCmpLess: AddCodeBytes(FOutput, [$0F, $9C, $C0]);
        opCmpLessEqual: AddCodeBytes(FOutput, [$0F, $9E, $C0]);
        opCmpGreater: AddCodeBytes(FOutput, [$0F, $9F, $C0]);
        opCmpGreaterEqual: AddCodeBytes(FOutput, [$0F, $9D, $C0]);
      end;
    if IsFloat then
      case Instruction.Code of
        opCmpEqual, opCmpLess, opCmpLessEqual:
          AddCodeBytes(FOutput, [$0F, $9B, $C1, $20, $C8]);
        opCmpNotEqual:
          AddCodeBytes(FOutput, [$0F, $9A, $C1, $08, $C8]);
      end;
    AddCodeBytes(FOutput, [$48, $0F, $B6, $C0]);
    StoreRAX(Instruction.Dest);
  end;

var
  i, RelativeOffset: SizeInt;
begin
  SetLength(Offsets, AContext.Instructions.Size + 1);
  SetLength(PatchPositions, AContext.Instructions.Size * 3);
  SetLength(PatchTargets, AContext.Instructions.Size * 3);
  PatchCount := 0;
  ArgCount := 0;
  for i := 0 to AContext.Instructions.Size - 1 do begin
    Offsets[i] := Length(FOutput);
    Instruction := AContext.Instructions[i];

    case Instruction.Code of
      opBp: Emit8(FOutput, $CC);
      opSelfArg: begin
        if Instruction.Dest.Imm > High(ArgFloat) then
          raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
            TTopazSourcePosition.Empty, secCustom, [
                TopazMessage(tmTooManyNativeCallArguments)]);
        ArgFloat[Instruction.Dest.Imm] := Instruction.Src1.Typ in [dtSingle, dtDouble];
        ArgCount := Instruction.Dest.Imm + 1;
        if Instruction.Src1.Typ in [dtSingle, dtDouble] then begin
          LoadDouble(Instruction.Src1);
          AddCodeBytes(FOutput, [$F2, $0F, $11, $44, $24, Byte($20 + 8 * Instruction.Dest.Imm)]);
        end else begin
          LoadRAX(Instruction.Src1);
          AddCodeBytes(FOutput, [$48, $89, $44, $24, Byte($20 + 8 * Instruction.Dest.Imm)]);
        end;
      end;
      opSelfCall: begin
        LoadArguments;
        AddCodeByte(FOutput, $E8);
        Emit32(FOutput, UInt32(Int32(-(Length(FOutput) + 4))));
        {$ifndef Windows}
        ReloadRegisters(False, True);
        {$endif}
        if Instruction.Dest.Typ in [dtSingle, dtDouble] then
          StoreDouble(Instruction.Dest)
        else
          StoreRAX(Instruction.Dest);
        EmitAbortOnError;
      end;
      opArraySize, opArrayRead:
        EmitArrayAccess;
      opBufferLoad: begin
        AddCodeBytes(FOutput, [$48, $8B, $85]);
        Emit32(FOutput, UInt32(SlotDisplacement(Instruction.Src1)));
        AddCodeBytes(FOutput, [$48, $8B, $80]);
        Emit32(FOutput, UInt32(Instruction.Src2.Imm * 8));
        AddCodeBytes(FOutput, [$48, $89, $85]);
        Emit32(FOutput, UInt32(SlotDisplacement(Instruction.Dest)));
        for k := 0 to High(FCacheSlots) do
          if FCacheSlots[k] = SlotDisplacement(Instruction.Dest) then
            MoveFrame(FCacheRegisters[k], FCacheFloats[k], False, FCacheSlots[k]);
      end;
      opYield: begin
        SlotCount := INTEGER_REGISTERS + FLOAT_REGISTERS + AContext.StackSize;
        if SlotCount > TOPAZ_GENERATOR_QWORDS - TOPAZ_GENERATOR_SLOTS_AT then
          raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
            TTopazSourcePosition.Empty, secCustom, [
                TopazMessage(tmNativeGeneratorIsTooLarge)]);
        AddCodeBytes(FOutput, [$48, $8B, $85]);
        Emit32(FOutput, UInt32(SlotDisplacement(Instruction.Src1)));
        for k := 0 to SlotCount - 1 do begin
          AddCodeBytes(FOutput, [$48, $8B, $8D]);
          Emit32(FOutput, UInt32(-8 * (k + 1)));
          AddCodeBytes(FOutput, [$48, $89, $88]);
          Emit32(FOutput, (TOPAZ_GENERATOR_SLOTS_AT + k) * 8);
        end;
        AddCodeBytes(FOutput, [$48, $C7, $00]);
        Emit32(FOutput, Instruction.Src2.Imm);
        AddCodeByte(FOutput, $E9);
        PatchPositions[PatchCount] := Length(FOutput);
        PatchTargets[PatchCount] := AContext.Instructions.Size;
        Inc(PatchCount);
        Emit32(FOutput, 0);
        ResumeAt[Instruction.Src2.Imm] := Length(FOutput);
        AddCodeBytes(FOutput, [$48, $8B, $85]);
        Emit32(FOutput, UInt32(SlotDisplacement(Instruction.Src1)));
        for k := 0 to SlotCount - 1 do begin
          AddCodeBytes(FOutput, [$48, $8B, $88]);
          Emit32(FOutput, (TOPAZ_GENERATOR_SLOTS_AT + k) * 8);
          AddCodeBytes(FOutput, [$48, $89, $8D]);
          Emit32(FOutput, UInt32(-8 * (k + 1)));
        end;
        ReloadRegisters(True, True);
      end;
      opResume: begin
        AddCodeBytes(FOutput, [$48, $8B, $85]);
        Emit32(FOutput, UInt32(SlotDisplacement(Instruction.Src1)));
        AddCodeBytes(FOutput, [$48, $8B, $00]);
        for k := 1 to AContext.YieldCount do begin
          AddCodeBytes(FOutput, [$48, $3D]);
          Emit32(FOutput, k);
          AddCodeBytes(FOutput, [$0F, $84]);
          ResumeFrom[k] := Length(FOutput);
          Emit32(FOutput, 0);
        end;
      end;
      opBufferStore: begin
        AddCodeBytes(FOutput, [$48, $8B, $85]);
        Emit32(FOutput, UInt32(SlotDisplacement(Instruction.Src2)));
        AddCodeBytes(FOutput, [$48, $8B, $8D]);
        Emit32(FOutput, UInt32(SlotDisplacement(Instruction.Src1)));
        AddCodeBytes(FOutput, [$48, $89, $81]);
        Emit32(FOutput, UInt32(Instruction.Dest.Imm * 8));
      end;
      opCallAddress: begin
        LoadArguments;
        AddCodeBytes(FOutput, [$48, $B8]);
        Emit64(FOutput, Instruction.Src1.Imm);
        EmitCall;
        if Instruction.Dest.Typ in [dtSingle, dtDouble] then
          StoreDouble(Instruction.Dest)
        else
          StoreRAX(Instruction.Dest);
        EmitAbortOnError;
      end;
      opLoad, opStore, opCnv: begin
        if Instruction.Dest.Typ in [dtSingle, dtDouble] then begin
          LoadDouble(Instruction.Src1);
          StoreDouble(Instruction.Dest);
        end else begin
          LoadRAX(Instruction.Src1);
          StoreRAX(Instruction.Dest);
        end;
      end;
      opAdd, opSub, opMul, opDiv, opMod, opPow: begin
        if Instruction.Dest.Typ in [dtSingle, dtDouble] then begin
          if Instruction.Code in [opMod, opPow] then begin
            if Instruction.Code = opMod then
              EmitCallHelper(@NativeFloatModulo, True)
            else
              EmitCallHelper(@NativeFloatPower, True);
            EmitAbortOnError;
          end else
            FloatBinary;
        end else if (Instruction.Code in [opDiv, opMod]) and
          (Instruction.Unsigned or (Instruction.Dest.Typ = dtUInt64)) then begin
          if Instruction.Code = opDiv then
            EmitCallHelper(@NativeUnsignedDivide, False)
          else
            EmitCallHelper(@NativeUnsignedModulo, False);
          EmitAbortOnError;
        end else if Instruction.Code in [opDiv, opMod] then
          EmitIntegerDivision
        else if Instruction.Code = opPow then begin
          EmitCallHelper(@NativeIntegerPower, False);
          EmitAbortOnError;
        end else begin
          LoadRCX(Instruction.Src2);
          LoadRAX(Instruction.Src1);
          if Instruction.Code = opAdd then
            AddCodeBytes(FOutput, [$48, $01, $C8])
          else if Instruction.Code = opSub then
            AddCodeBytes(FOutput, [$48, $29, $C8])
          else
            AddCodeBytes(FOutput, [$48, $0F, $AF, $C1]);
          StoreRAX(Instruction.Dest);
        end;
      end;
      opAnd, opOr, opXor: begin
        LoadRCX(Instruction.Src2);
        LoadRAX(Instruction.Src1);
        case Instruction.Code of
          opAnd: AddCodeBytes(FOutput, [$48, $21, $C8]);
          opOr: AddCodeBytes(FOutput, [$48, $09, $C8]);
          opXor: AddCodeBytes(FOutput, [$48, $31, $C8]);
        end;
        StoreRAX(Instruction.Dest);
      end;
      opShl, opShr:
        EmitShift;
      opNot: begin
        LoadRAX(Instruction.Src1);
        if Instruction.Dest.Typ = dtBoolean then
          AddCodeBytes(FOutput, [$48, $85, $C0, $0F, $94, $C0, $48, $0F, $B6, $C0])
        else
          AddCodeBytes(FOutput, [$48, $F7, $D0]);
        StoreRAX(Instruction.Dest);
      end;
      opCmpEqual, opCmpNotEqual, opCmpLess, opCmpLessEqual,
      opCmpGreater, opCmpGreaterEqual:
        EmitComparison;
      opNeg: begin
        if Instruction.Dest.Typ in [dtSingle, dtDouble] then begin
          LoadDouble(Instruction.Src1);
          AddCodeBytes(FOutput, [$48, $B8]);
          Emit64(FOutput, UInt64(1) shl 63);
          AddCodeBytes(FOutput, [$66, $48, $0F, $6E, $C8, $66, $0F, $57, $C1]);
          StoreDouble(Instruction.Dest);
        end else begin
          LoadRAX(Instruction.Src1);
          AddCodeBytes(FOutput, [$48, $F7, $D8]);
          StoreRAX(Instruction.Dest);
        end;
      end;
      opJump, opJumpEqual, opJumpNotEqual, opJumpGreater, opJumpGreaterEqual,
      opJumpLess, opJumpLessEqual: begin
        if SizeInt(Instruction.Dest.Imm) <= i then
          EmitInterruptPoll;
        if Instruction.Code = opJump then
          AddCodeByte(FOutput, $E9)
        else begin
          LoadRCX(Instruction.Src2);
          LoadRAX(Instruction.Src1);
          AddCodeBytes(FOutput, [$48, $39, $C8, $0F]);
          if Instruction.Unsigned then
            case Instruction.Code of
              opJumpEqual: AddCodeByte(FOutput, $84);
              opJumpNotEqual: AddCodeByte(FOutput, $85);
              opJumpGreater: AddCodeByte(FOutput, $87);
              opJumpGreaterEqual: AddCodeByte(FOutput, $83);
              opJumpLess: AddCodeByte(FOutput, $82);
              opJumpLessEqual: AddCodeByte(FOutput, $86);
            end
          else case Instruction.Code of
            opJumpEqual: AddCodeByte(FOutput, $84);
            opJumpNotEqual: AddCodeByte(FOutput, $85);
            opJumpGreater: AddCodeByte(FOutput, $8F);
            opJumpGreaterEqual: AddCodeByte(FOutput, $8D);
            opJumpLess: AddCodeByte(FOutput, $8C);
            opJumpLessEqual: AddCodeByte(FOutput, $8E);
          end;
        end;
        PatchPositions[PatchCount] := Length(FOutput);
        PatchTargets[PatchCount] := Instruction.Dest.Imm;
        Inc(PatchCount);
        Emit32(FOutput, 0);
      end;
      else
        raise ETopazSyntaxError.Create(
          TTopazSourcePosition.Empty, TTopazSourcePosition.Empty, secCustom,
          [TopazMessage(tmNativeCodeGenerationDoesNotSupportThis)]);
    end;
  end;
  Offsets[AContext.Instructions.Size] := Length(FOutput);
  for k := 1 to AContext.YieldCount do
    PInt32(@FOutput[ResumeFrom[k]])^ := ResumeAt[k] - (ResumeFrom[k] + 4);
  for i := 0 to PatchCount - 1 do begin
    if (PatchTargets[i] < 0) or (PatchTargets[i] > AContext.Instructions.Size) then
      raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
        TTopazSourcePosition.Empty, secCustom, [TopazMessage(tmInvalidNativeBranchTarget)]);
    RelativeOffset := Offsets[PatchTargets[i]] - (PatchPositions[i] + 4);
    if (RelativeOffset < Low(Int32)) or (RelativeOffset > High(Int32)) then
      raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
        TTopazSourcePosition.Empty, secCustom, [TopazMessage(tmNativeBranchIsOutOfRange)]);
    PInt32(@FOutput[PatchPositions[i]])^ := RelativeOffset;
  end;
end;

function TTopazX64Emitter.Emit(AContext: TTopazIRFunctionContext): Boolean;
var
  StackSize: SizeInt;
  I: SizeInt;
  IntegerArgument, FloatArgument, ArgumentIndex, StackArgument: SizeInt;
  Param: TTopazIRVariable;
  ResultVariable: TTopazIRVariable;
  OnStack: Boolean;

  procedure SetupStack;
  begin
    if StackSize <= 127 then
      AddCodeBytes(FOutput, [
        $48, $83, $EC, UInt8(StackSize)
      ])
    else begin
      AddCodeBytes(FOutput, [$48, $81, $EC]);
      Emit32(FOutput, StackSize);
    end;
  end;

  procedure FreeStack;
  begin
    if StackSize <= 127 then
      AddCodeBytes(FOutput, [
        $48, $83, $C4, UInt8(StackSize)
      ])
    else begin
      AddCodeBytes(FOutput, [$48, $81, $C4]);
      Emit32(FOutput, StackSize);
    end;
  end;

begin
  FOutput := nil;
  Result := False;
  if not (AContext.ReturnType in [dtUnused, dtInt32, dtInt64, dtSingle, dtDouble,
    dtBoolean]) then
    raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
      TTopazSourcePosition.Empty, secCustom, [TopazMessage(tmUnsupportedNativeReturnType)]);

  FSaveBase := -8 * Int32(INTEGER_REGISTERS + FLOAT_REGISTERS + AContext.StackSize + 1);
  StackSize := (-FSaveBase + 216 + 96 + 15) and not 15;
  AllocateRegisters(AContext);

  AddFuncInit(AContext);
  SetupStack;

  {$ifdef Windows}
  for I := 0 to AContext.Instructions.Size - 1 do
    if AContext.Instructions[I].Code = opSelfCall then begin
      AddCodeBytes(FOutput, [
        $65, $48, $8B, $04, $25, $78, $14, $00, $00,
        $48, $05, $00, $00, $02, $00,
        $48, $39, $C4,
        $77, $0E,
        $48, $B8]);
      Emit64(FOutput, UInt64(PtrUInt(@SetNativeStackOverflow)));
      AddCodeBytes(FOutput, [$FF, $D0, $C9, $C3]);
      Break;
    end;
  {$endif}

  AddCodeBytes(FOutput, [$48, $C7, $44, $24, $40]);
  if AContext.Name = '@LOOP' then
    Emit32(FOutput, $100)
  else
    Emit32(FOutput, $1000);

  AddCodeBytes(FOutput, [$48, $31, $C0]);
  for I := 1 to INTEGER_REGISTERS + FLOAT_REGISTERS + AContext.StackSize do begin
    AddCodeBytes(FOutput, [$48, $89, $85]);
    Emit32(FOutput, UInt32(-8 * I));
  end;

  IntegerArgument := 0;
  FloatArgument := 0;
  StackArgument := 0;
  for I := 0 to High(AContext.Params) do begin
    Param := AContext.Params[I];
    CheckData(Param.Data);
    {$ifdef Windows}
    ArgumentIndex := I;
    OnStack := ArgumentIndex >= INTEGER_REGISTERS;
    {$else}
    if Param.Data.Typ in [dtSingle, dtDouble] then begin
      ArgumentIndex := FloatArgument;
      OnStack := ArgumentIndex >= FLOAT_REGISTERS;
    end else begin
      ArgumentIndex := IntegerArgument;
      OnStack := ArgumentIndex >= INTEGER_REGISTERS;
    end;
    {$endif}
    if OnStack then begin
      AddCodeBytes(FOutput, [$48, $8B, $85]);
      {$ifdef Windows}
      Emit32(FOutput, 48 + StackArgument * 8);
      {$else}
      Emit32(FOutput, 16 + StackArgument * 8);
      {$endif}
      AddCodeBytes(FOutput, [$48, $89, $85]);
      Inc(StackArgument);
    end else if Param.Data.Typ in [dtSingle, dtDouble] then begin
      AddCodeBytes(FOutput, [$F2, $0F, $11, Byte($85 + (ArgumentIndex shl 3))]);
    end else begin
    {$ifdef Windows}
    case ArgumentIndex of
      0: AddCodeBytes(FOutput, [$48, $89, $8D]);
      1: AddCodeBytes(FOutput, [$48, $89, $95]);
      2: AddCodeBytes(FOutput, [$4C, $89, $85]);
      3: AddCodeBytes(FOutput, [$4C, $89, $8D]);
    end;
    {$else}
    case ArgumentIndex of
      0: AddCodeBytes(FOutput, [$48, $89, $BD]);
      1: AddCodeBytes(FOutput, [$48, $89, $B5]);
      2: AddCodeBytes(FOutput, [$48, $89, $95]);
      3: AddCodeBytes(FOutput, [$48, $89, $8D]);
      4: AddCodeBytes(FOutput, [$4C, $89, $85]);
      5: AddCodeBytes(FOutput, [$4C, $89, $8D]);
    end;
    {$endif}
    end;
    if Param.Data.Typ in [dtSingle, dtDouble] then
      Inc(FloatArgument)
    else
      Inc(IntegerArgument);
    Emit32(FOutput, UInt32(SlotDisplacement(Param.Data)));
  end;

  {$ifndef Windows}
  for I := 0 to AContext.Instructions.Size - 1 do
    if AContext.Instructions[I].Code = opSelfCall then begin
      AddCodeBytes(FOutput, [$48, $B8]);
      Emit64(FOutput, UInt64(PtrUInt(@TopazNativeStackCheck)));
      AddCodeBytes(FOutput, [$FF, $D0, $85, $C0, $74, $02, $C9, $C3]);
      Break;
    end;
  {$endif}

  if Assigned(NativeYieldHelper) then
    for I := 0 to AContext.Instructions.Size - 1 do
      if AContext.Instructions[I].Code = opSelfCall then begin
        AddCodeBytes(FOutput, [$48, $B8]);
        Emit64(FOutput, UInt64(PtrUInt(@TopazLockWaiters)));
        AddCodeBytes(FOutput, [$83, $38, $00, $74, $0C, $48, $B8]);
        Emit64(FOutput, UInt64(PtrUInt(NativeYieldHelper)));
        AddCodeBytes(FOutput, [$FF, $D0]);
        Break;
      end;

  PreserveRegisters(True);
  ReloadRegisters(True, True);

  EmitInstructions(AContext);

  if AContext.HasVar('RESULT', ResultVariable) then
    if ResultVariable.Data.Typ in [dtSingle, dtDouble] then begin
      LoadDouble(ResultVariable.Data);
      if ResultVariable.Data.Typ = dtSingle then
        AddCodeBytes(FOutput, [$F2, $0F, $5A, $C0]);
    end else
      LoadRAX(ResultVariable.Data);
  PreserveRegisters(False);
  FreeStack;
  AddReturn;

  Result := True;
end;
