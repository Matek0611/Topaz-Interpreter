type

  TTopazX64Emitter = class;
  TTopazNativeEmitter = TTopazX64Emitter;

  { TTopazX64Emitter }

  TTopazX64Emitter = class(TTopazNativeBaseEmitter)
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
    $55, // push rbp
    $48, $89, $E5 // mov rbp, rsp
  ]);

end;

procedure TTopazX64Emitter.AddReturn;
begin
  AddCodeBytes(FOutput, [
    $C9, // leave
    $C3  // ret
  ]);
end;

procedure TTopazX64Emitter.CheckData(const AData: TTopazIRData);
begin
  if not (AData.Typ in [dtInt32, dtInt64, dtSingle, dtDouble, dtBoolean,
     dtArrayInt32, dtArrayDouble]) or AData.Ref then
    raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
      TTopazSourcePosition.Empty, secCustom,
      ['Unsupported native value type.']);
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
    else raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
      TTopazSourcePosition.Empty, secCustom, ['Invalid native variable location.']);
  end;
end;

procedure TTopazX64Emitter.LoadRAX(const AData: TTopazIRData);
begin
  CheckData(AData);
  if AData.Typ in [dtSingle, dtDouble] then
    raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
      TTopazSourcePosition.Empty, secCustom, ['Expected a native integer.']);
  if AData.Loc = dlImmediate then begin
    AddCodeBytes(FOutput, [$48, $B8]);
    Emit64(FOutput, AData.Imm);
  end else begin
    AddCodeBytes(FOutput, [$48, $8B, $85]);
    Emit32(FOutput, UInt32(SlotDisplacement(AData)));
  end;
  if AData.Typ = dtInt32 then
    AddCodeBytes(FOutput, [$48, $63, $C0]);
  if AData.Typ = dtBoolean then
    AddCodeBytes(FOutput, [$48, $85, $C0, $0F, $95, $C0, $48, $0F, $B6, $C0]);
end;

procedure TTopazX64Emitter.StoreRAX(const AData: TTopazIRData);
begin
  CheckData(AData);
  if AData.Typ in [dtSingle, dtDouble] then
    raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
      TTopazSourcePosition.Empty, secCustom, ['Expected a native integer.']);
  if AData.Typ = dtInt32 then
    AddCodeBytes(FOutput, [$48, $63, $C0]);
  if AData.Typ = dtBoolean then
    AddCodeBytes(FOutput, [$48, $85, $C0, $0F, $95, $C0, $48, $0F, $B6, $C0]);
  AddCodeBytes(FOutput, [$48, $89, $85]);
  Emit32(FOutput, UInt32(SlotDisplacement(AData)));
end;

procedure TTopazX64Emitter.LoadDouble(const AData: TTopazIRData);
begin
  CheckData(AData);
  if not (AData.Typ in [dtSingle, dtDouble]) then begin
    LoadRAX(AData);
    AddCodeBytes(FOutput, [$F2, $48, $0F, $2A, $C0]);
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
begin
  CheckData(AData);
  if not (AData.Typ in [dtSingle, dtDouble]) then
    raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
      TTopazSourcePosition.Empty, secCustom, ['Expected a native Double.']);
  if AData.Typ = dtSingle then begin
    AddCodeBytes(FOutput, [$F2, $0F, $5A, $C0]);
    AddCodeBytes(FOutput, [$F3, $0F, $11, $85]);
  end else
    AddCodeBytes(FOutput, [$F2, $0F, $11, $85]);
  Emit32(FOutput, UInt32(SlotDisplacement(AData)));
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

  procedure Binary;
  begin
    LoadRAX(Instruction.Src1);
    AddCodeByte(FOutput, $50);
    LoadRAX(Instruction.Src2);
    AddCodeBytes(FOutput, [$48, $89, $C1, $58]);
    case Instruction.Code of
      opAdd: AddCodeBytes(FOutput, [$48, $01, $C8]);
      opSub: AddCodeBytes(FOutput, [$48, $29, $C8]);
      opMul: AddCodeBytes(FOutput, [$48, $0F, $AF, $C1]);
    end;
    StoreRAX(Instruction.Dest);
  end;

  procedure FloatBinary;
  begin
    LoadDouble(Instruction.Src1);
    AddCodeBytes(FOutput, [$F2, $0F, $11, $04, $24]);
    LoadDouble(Instruction.Src2);
    AddCodeBytes(FOutput, [$66, $0F, $28, $C8, $F2, $0F, $10, $04, $24]);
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
    AddCodeBytes(FOutput, [$FF, $D0]);
    if AFloatArgs then
      StoreDouble(Instruction.Dest)
    else
      StoreRAX(Instruction.Dest);
  end;

  procedure EmitAbortOnError;
  begin
    AddCodeBytes(FOutput, [$48, $B8]);
    Emit64(FOutput, UInt64(PtrUInt(@PeekNativeRuntimeError)));
    AddCodeBytes(FOutput, [$FF, $D0, $85, $C0, $0F, $85]);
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
    EmitAbortOnError;
    PInt32(@FOutput[SkipPosition])^ := Length(FOutput) - (SkipPosition + 4);
  end;

  procedure EmitArrayAccess;
  var
    Helper: Pointer;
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
        TTopazSourcePosition.Empty, secCustom, ['Unsupported native array access.']);
    LoadRAX(Instruction.Src1);
    AddCodeBytes(FOutput, [$48, $89, {$ifdef Windows}$C1{$else}$C7{$endif}]);
    if Instruction.Code = opArrayRead then begin
      LoadRAX(Instruction.Src2);
      AddCodeBytes(FOutput, [$48, $89, {$ifdef Windows}$C2{$else}$C6{$endif}]);
    end;
    AddCodeBytes(FOutput, [$48, $B8]);
    Emit64(FOutput, UInt64(PtrUInt(Helper)));
    AddCodeBytes(FOutput, [$FF, $D0]);
    if Instruction.Dest.Typ = dtDouble then
      StoreDouble(Instruction.Dest)
    else
      StoreRAX(Instruction.Dest);
    if Instruction.Code = opArrayRead then
      EmitAbortOnError;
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
      LoadRAX(Instruction.Src1);
      AddCodeByte(FOutput, $50);
      LoadRAX(Instruction.Src2);
      AddCodeBytes(FOutput, [$48, $89, $C1, $58, $48, $39, $C8]);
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
            TTopazSourcePosition.Empty, secCustom, ['Too many native call arguments.']);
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
      end;
      opYield: begin
        SlotCount := INTEGER_REGISTERS + FLOAT_REGISTERS + AContext.StackSize;
        if SlotCount > TOPAZ_GENERATOR_QWORDS - TOPAZ_GENERATOR_SLOTS_AT then
          raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
            TTopazSourcePosition.Empty, secCustom, ['Native generator is too large.']);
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
        AddCodeBytes(FOutput, [$FF, $D0]);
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
          if Instruction.Code = opMod then
            EmitCallHelper(@NativeFloatModulo, True)
          else if Instruction.Code = opPow then
            EmitCallHelper(@NativeFloatPower, True)
          else
            FloatBinary;
        end else begin
          if Instruction.Code in [opDiv, opMod, opPow] then begin
            if Instruction.Code = opDiv then
              EmitCallHelper(@NativeIntegerDivide, False)
            else if Instruction.Code = opMod then
              EmitCallHelper(@NativeIntegerModulo, False)
            else
              EmitCallHelper(@NativeIntegerPower, False);
            EmitAbortOnError;
          end else begin
            LoadRAX(Instruction.Src1);
            AddCodeByte(FOutput, $50);
            LoadRAX(Instruction.Src2);
            AddCodeBytes(FOutput, [$48, $89, $C1, $58]);
            if Instruction.Code = opAdd then
              AddCodeBytes(FOutput, [$48, $01, $C8])
            else if Instruction.Code = opSub then
              AddCodeBytes(FOutput, [$48, $29, $C8])
            else
              AddCodeBytes(FOutput, [$48, $0F, $AF, $C1]);
            StoreRAX(Instruction.Dest);
          end;
        end;
      end;
      opAnd, opOr, opXor: begin
        LoadRAX(Instruction.Src1);
        AddCodeByte(FOutput, $50);
        LoadRAX(Instruction.Src2);
        AddCodeBytes(FOutput, [$48, $89, $C1, $58]);
        case Instruction.Code of
          opAnd: AddCodeBytes(FOutput, [$48, $21, $C8]);
          opOr: AddCodeBytes(FOutput, [$48, $09, $C8]);
          opXor: AddCodeBytes(FOutput, [$48, $31, $C8]);
        end;
        StoreRAX(Instruction.Dest);
      end;
      opShl, opShr: begin
        if Instruction.Dest.Typ = dtInt32 then begin
          if Instruction.Code = opShl then
            EmitCallHelper(@NativeShiftLeft32, False)
          else
            EmitCallHelper(@NativeShiftRight32, False);
        end else if Instruction.Code = opShl then
          EmitCallHelper(@NativeShiftLeft64, False)
        else
          EmitCallHelper(@NativeShiftRight64, False);
      end;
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
          LoadRAX(Instruction.Src1);
          AddCodeByte(FOutput, $50);
          LoadRAX(Instruction.Src2);
          AddCodeBytes(FOutput, [$48, $89, $C1, $58, $48, $39, $C8, $0F]);
          case Instruction.Code of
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
      else raise ETopazSyntaxError.Create(
        TTopazSourcePosition.Empty, TTopazSourcePosition.Empty, secCustom,
        ['Native code generation does not support this operation.']);
    end;
  end;
  Offsets[AContext.Instructions.Size] := Length(FOutput);
  for k := 1 to AContext.YieldCount do
    PInt32(@FOutput[ResumeFrom[k]])^ := ResumeAt[k] - (ResumeFrom[k] + 4);
  for i := 0 to PatchCount - 1 do begin
    if (PatchTargets[i] < 0) or (PatchTargets[i] > AContext.Instructions.Size) then
      raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
        TTopazSourcePosition.Empty, secCustom, ['Invalid native branch target.']);
    RelativeOffset := Offsets[PatchTargets[i]] - (PatchPositions[i] + 4);
    if (RelativeOffset < Low(Int32)) or (RelativeOffset > High(Int32)) then
      raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
        TTopazSourcePosition.Empty, secCustom, ['Native branch is out of range.']);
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
        $48, $83, $EC, UInt8(StackSize) // sub rsp, imm8
      ])
    else begin
      // sub rsp, imm32
      AddCodeBytes(FOutput, [$48, $81, $EC]);
      Emit32(FOutput, StackSize);
    end;
  end;

  procedure FreeStack;
  begin
    if StackSize <= 127 then
      AddCodeBytes(FOutput, [
        $48, $83, $C4, UInt8(StackSize) // add rsp, imm8
      ])
    else begin
      // add rsp, imm32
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
      TTopazSourcePosition.Empty, secCustom, ['Unsupported native return type.']);

  StackSize := ((INTEGER_REGISTERS + FLOAT_REGISTERS + AContext.StackSize + 1) * 8 + 96 + 15) and not 15;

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

  EmitInstructions(AContext);

  if AContext.HasVar('RESULT', ResultVariable) then
    if ResultVariable.Data.Typ in [dtSingle, dtDouble] then begin
      LoadDouble(ResultVariable.Data);
      if ResultVariable.Data.Typ = dtSingle then
        AddCodeBytes(FOutput, [$F2, $0F, $5A, $C0]);
    end else
      LoadRAX(ResultVariable.Data);
  FreeStack;
  AddReturn;

  Result := True;
end;
