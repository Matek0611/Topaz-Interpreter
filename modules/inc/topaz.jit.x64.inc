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

  { TTopazX64Emitter }

  TTopazX64Emitter = class(TTopazNativeBaseEmitter)
  protected
    procedure AddCodeByte(var ACode: TTopazJITCode; AByte: Byte);
    procedure AddCodeBytes(var ACode: TTopazJITCode; ABytes: array of Byte);

    procedure AddFuncInit(AContext: TTopazIRFunctionContext); inline;
    procedure AddReturn; inline;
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

procedure TTopazX64Emitter.AddFuncInit(AContext: TTopazIRFunctionContext);
begin
  AddCodeBytes(FOutput, [
    $55, // push rbp
    $48, $89, $E5 // mov rbp, rsp
  ]);

  if AContext.ReturnType > dtInvalid then
    AddCodeBytes(FOutput, [
      $48, $31, $C0, // xor rax, rax
      $66, $0F, $EF, $C0 // pxor xmm0, xmm0
    ]);
end;

procedure TTopazX64Emitter.AddReturn;
begin
  AddCodeBytes(FOutput, [
    $C9, // leave
    $C3  // ret
  ]);
end;

function TTopazX64Emitter.Emit(AContext: TTopazIRFunctionContext): Boolean;
begin
  FOutput := nil;
  Result := False;

  AddFuncInit(AContext);



  AddReturn;
  Result := True;
end;

