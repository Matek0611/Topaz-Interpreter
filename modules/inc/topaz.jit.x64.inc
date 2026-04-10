type

  TTopazX64Emitter = class;
  TTopazNativeEmitter = TTopazX64Emitter;

  TTopazX64EmitterRegister = (
    // General (64-bit)
    regRAX, regRBX, regRCX, regRDX,
    regRSI, regRDI, regRBP, regRSP,
    regR8,  regR9,  regR10, regR11,
    regR12, regR13, regR14, regR15,

    // 32-bit
    regEAX, regEBX, regECX, regEDX,
    regESI, regEDI, regEBP, regESP,
    regR8D, regR9D, regR10D, regR11D,
    regR12D, regR13D, regR14D, regR15D,

    // 16-bit
    regAX, regBX, regCX, regDX,
    regSI, regDI, regBP, regSP,
    regR8W, regR9W, regR10W, regR11W,
    regR12W, regR13W, regR14W, regR15W,

    // 8-bit (low/high)
    regAL, regAH, regBL, regBH,
    regCL, regCH, regDL, regDH,
    regSIL, regDIL, regBPL, regSPL,
    regR8B, regR9B, regR10B, regR11B,
    regR12B, regR13B, regR14B, regR15B,

    // Segments
    regCS, regDS, regES, regSS, regFS, regGS,

    // Control registers
    regCR0, regCR2, regCR3, regCR4, regCR8,

    // Debug registers
    regDR0, regDR1, regDR2, regDR3, regDR6, regDR7,

    // x87 FPU stack
    regST0, regST1, regST2, regST3,
    regST4, regST5, regST6, regST7,

    // MMX
    regMM0, regMM1, regMM2, regMM3,
    regMM4, regMM5, regMM6, regMM7,

    // SIMD: SSE/AVX (128-bit)
    regXMM0,  regXMM1,  regXMM2,  regXMM3,
    regXMM4,  regXMM5,  regXMM6,  regXMM7,
    regXMM8,  regXMM9,  regXMM10, regXMM11,
    regXMM12, regXMM13, regXMM14, regXMM15,
    regXMM16, regXMM17, regXMM18, regXMM19,
    regXMM20, regXMM21, regXMM22, regXMM23,
    regXMM24, regXMM25, regXMM26, regXMM27,
    regXMM28, regXMM29, regXMM30, regXMM31,

    // SIMD: AVX (256-bit)
    regYMM0,  regYMM1,  regYMM2,  regYMM3,
    regYMM4,  regYMM5,  regYMM6,  regYMM7,
    regYMM8,  regYMM9,  regYMM10, regYMM11,
    regYMM12, regYMM13, regYMM14, regYMM15,
    regYMM16, regYMM17, regYMM18, regYMM19,
    regYMM20, regYMM21, regYMM22, regYMM23,
    regYMM24, regYMM25, regYMM26, regYMM27,
    regYMM28, regYMM29, regYMM30, regYMM31,

    // SIMD: AVX-512 (512-bit)
    regZMM0,  regZMM1,  regZMM2,  regZMM3,
    regZMM4,  regZMM5,  regZMM6,  regZMM7,
    regZMM8,  regZMM9,  regZMM10, regZMM11,
    regZMM12, regZMM13, regZMM14, regZMM15,
    regZMM16, regZMM17, regZMM18, regZMM19,
    regZMM20, regZMM21, regZMM22, regZMM23,
    regZMM24, regZMM25, regZMM26, regZMM27,
    regZMM28, regZMM29, regZMM30, regZMM31,

    // AVX-512 mask registers
    regK0, regK1, regK2, regK3,
    regK4, regK5, regK6, regK7
  );

  { TTopazX64EmitterStateVariable }

  PTopazX64EmitterStateVariable = ^TTopazX64EmitterStateVariable;
  TTopazX64EmitterStateVariable = record
  public
    NameHash: UInt32;
    Register: TTopazX64EmitterRegister;
    Offset: SizeInt;
  public
    constructor Create(ANameHash: UInt32; ARegister: TTopazX64EmitterRegister;
      AOffset: SizeInt = 0);
  end;

  { TTopazX64EmitterState }

  PTopazX64EmitterState = ^TTopazX64EmitterState;
  TTopazX64EmitterState = record
  public
    Parent: PTopazX64EmitterState;
    Variables: array of TTopazX64EmitterStateVariable;
  public
    constructor Create(AParent: PTopazX64EmitterState);

    procedure AddVariable(ANameHash: UInt32; ARegister: TTopazX64EmitterRegister;
      AOffset: SizeInt = 0);
    function GetVariableID(ANameHash: UInt32): SizeInt;
    function GetVariable(ANameHash: UInt32): PTopazX64EmitterStateVariable;
  end;

  { TTopazX64Emitter }

  TTopazX64Emitter = class(TTopazNativeBaseEmitter)
  private
    Registers: array[TTopazX64EmitterRegister] of UInt64;
  protected
    procedure ResetRegisters; inline;

    procedure AddCodeByte(var ACode: TTopazJITCode; AByte: Byte);
    procedure AddCodeBytes(var ACode: TTopazJITCode; ABytes: array of Byte);

    function EmitFunction(const AStmt: TTopazFuncDeclStatement;
      var AState: TTopazX64EmitterState): TTopazJITCode;
    function EmitBlock(const AStmt: TTopazBlockStatement;
      var AState: TTopazX64EmitterState): TTopazJITCode;
  public
    function Emit(AStatement: TTopazFuncDeclStatement): TTopazJITCode; override;
  end;

{ TTopazX64EmitterStateVariable }

constructor TTopazX64EmitterStateVariable.Create(ANameHash: UInt32;
  ARegister: TTopazX64EmitterRegister; AOffset: SizeInt);
begin
  NameHash := ANameHash;
  Register := ARegister;
  Offset := AOffset;
end;

{ TTopazX64EmitterState }

constructor TTopazX64EmitterState.Create(AParent: PTopazX64EmitterState);
begin
  Parent := AParent;
  Variables := nil;
end;

procedure TTopazX64EmitterState.AddVariable(ANameHash: UInt32;
  ARegister: TTopazX64EmitterRegister; AOffset: SizeInt);
begin

end;

function TTopazX64EmitterState.GetVariableID(ANameHash: UInt32): SizeInt;
begin
  Result := -1;


end;

function TTopazX64EmitterState.GetVariable(ANameHash: UInt32
  ): PTopazX64EmitterStateVariable;
var
  id: SizeInt;
begin
  Result := nil;
  id := GetVariableID(ANameHash);

  if id < 0 then
    exit;

  Result := @Variables[id];
end;

{ TTopazX64Emitter }

procedure TTopazX64Emitter.ResetRegisters;
begin
  FillChar(Registers, SizeOf(Registers[regRAX]) * Length(Registers), 0);
end;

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

function TTopazX64Emitter.EmitFunction(const AStmt: TTopazFuncDeclStatement;
  var AState: TTopazX64EmitterState): TTopazJITCode;

  procedure SetupArguments;
  begin

  end;

begin
  Result := nil;

  AddCodeBytes(Result, [
    $55, // push rbp
    $48, $89, $E5 // mov rbp, rsp
  ]);

  if Assigned(AStmt.Prototype.ReturnType) then begin

    AddCodeBytes(Result, [
      $48, $31, $C0, // xor rax, rax
      $66, $0F, $EF, $C0 // pxor xmm0, xmm0
    ]);
  end;

  if not AStmt.Prototype.Params.Empty then
    SetupArguments;

  if Assigned(AStmt.Body) then
    AddCodeBytes(Result, EmitBlock(TTopazBlockStatement(AStmt.Body), AState));

  AddCodeBytes(Result, [
    $C9, // leave
    $C3  // ret
  ]);
end;

function TTopazX64Emitter.EmitBlock(const AStmt: TTopazBlockStatement;
  var AState: TTopazX64EmitterState): TTopazJITCode;
begin
  Result := nil;

  if AStmt.Kind = skSynchronized then
    ;



  if AStmt.Kind = skSynchronized then
    ;
end;

function TTopazX64Emitter.Emit(AStatement: TTopazFuncDeclStatement
  ): TTopazJITCode;
var
  state: TTopazX64EmitterState;
begin
  Result := nil;

  if not Assigned(AStatement) or not (fpfNative in AStatement.Prototype.Flags) then
    exit;

  ResetRegisters;
  state := TTopazX64EmitterState.Create(nil);
  Result := EmitFunction(AStatement, state);
end;

