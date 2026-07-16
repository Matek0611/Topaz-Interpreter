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

    procedure EmitInstructions(AContext: TTopazIRFunctionContext);
  public
    function Emit(AContext: TTopazIRFunctionContext): Boolean; override;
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

  if AContext.ReturnType > dtInvalid then
    if AContext.ReturnType in IR_DATATYPE_FLOATS then
      AddCodeBytes(FOutput, [
        $66, $0F, $EF, $C0 // pxor xmm0, xmm0
      ])
    else
      AddCodeBytes(FOutput, [
        $48, $31, $C0 // xor rax, rax
      ]);
end;

procedure TTopazX64Emitter.AddReturn;
begin
  AddCodeBytes(FOutput, [
    $C9, // leave
    $C3  // ret
  ]);
end;

procedure TTopazX64Emitter.EmitInstructions(AContext: TTopazIRFunctionContext);
var
  Instruction: TTopazIRInstruction;

  procedure Breakpoint;
  begin
    Emit8(FOutput, $CC); // int 3
  end;

  procedure Store;
  begin

  end;

  procedure Add;
  begin

  end;

var
  i: SizeInt;
begin
  for i := 0 to AContext.Instructions.Size - 1 do begin
    Instruction := AContext.Instructions[i];

    case Instruction.Code of
      opBp: Breakpoint;
      opStore: Store;
      opAdd: Add;

    end;
  end;
end;

function TTopazX64Emitter.Emit(AContext: TTopazIRFunctionContext): Boolean;
var
  StackSize: SizeInt;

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
  StackSize := (AContext.StackSize * 8 {$ifdef Windows}+ 32{$endif} + 15) and not 15;

  AddFuncInit(AContext);
  SetupStack;

  // todo subctxs
  EmitInstructions(AContext);

  FreeStack;
  AddReturn;

  Result := True;
end;

