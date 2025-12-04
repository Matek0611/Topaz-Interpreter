{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz universal assembly language for the interpreter
}

unit Topaz.UniversalAssembly;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}
{$modeswitch typehelpers}

{$packset 8}
{$macro on}

{$ifdef CPUX86_64}
  {$asmmode intel}
{$endif}

interface

uses
  Classes, SysUtils;

{
   TUA Instruction (64-bit)

   1: category [2] + opcode [8] + (data [54] / register type [4] + offset[50])
   2: category [2] + opcode [8] + register types [4] * 2 + offsets [23] * 2
   3: category [2] + opcode [8] + register types [4] * 3 + offsets [14] * 3

   offsets in bytes
}

type

  TTUAOpcodeOf1stCategory = (
    opNop, opBrp,
    opPush, opPop,
    opMemGrow, opMemSize, opMemSet, opMemGet,
    opRet
  );

  TTUAOpcodeOf2ndCategory = (
    opMov,
    opInc, opDec,
    opNot, opNeg,
    opSgn
  );

  TTUAOpcodeOf3rdCategory = (
    opAdd, opSub, opMul, opDiv
  );

  TTUARegisterType = (
    rtI8  = %0000, // ITX
    rtI16 = %0001, // ISX
    rtI32 = %0010, // IX
    rtI64 = %0011, // ILX
    rtN8  = %0100, // NTX
    rtN16 = %0101, // NSX
    rtN32 = %0110, // NX
    rtN64 = %0111, // NLX
    rtF32 = %1000, // FX
    rtF64 = %1001, // DX
    rtV   = %1010, // VX
    rtSPI = %1011, // SPI
    rtSPN = %1100, // SPN
    rtSPF = %1110, // SPF
    rtSPV = %1111  // SPV
  );

  { TTUARegisters }

  TTUARegisters = packed record
  public
    R: array[0..63] of Int128Rec;
    RX: Int128Rec;
    SP: array of UInt64;
    IP: UInt64;
    FLAGS: UInt8; // result equals 0, ... , fatal error
  public
    procedure Init;
  end;

  PTUARegisters = ^TTUARegisters;

  TTUAInstructionCategory = 0..3; // 0 is invalid
  TTUAInstruction = type UInt64;
  TTUAInstructions = array of TTUAInstruction;

  { TTUAInstructionHelper }

  TTUAInstructionHelper = type helper for TTUAInstruction
  public
    function Category: TTUAInstructionCategory; inline;
    function Opcode: UInt8; inline;
    function FirstRegisterType: TTUARegisterType; inline;
    function SecondRegisterType: TTUARegisterType; inline;
    function ThirdRegisterType: TTUARegisterType; inline;
    function C1Data: UInt64; inline;
    function C1Offset: UInt64; inline;
    function C2FirstOffset: UInt32; inline;
    function C2SecondOffset: UInt32; inline;
    function C3FirstOffset: UInt16; inline;
    function C3SecondOffset: UInt16; inline;
    function C3ThirdOffset: UInt16; inline;
    function FirstOffset: UInt32; inline;
    function SecondOffset: UInt32; inline;
    function ThirdOffset: UInt16; inline;
  end;

  TTUAString = UnicodeString;

  { TTUAModule }

  TTUAModule = packed record
  public
    Name: TTUAString;
    // funcs, vars, consts
  end;

  PTUAModule = ^TTUAModule;
  PTUAStackFrame = ^TTUAStackFrame;

  { TTUAStackFrame }

  TTUAStackFrame = packed record
  public
    ID: SizeInt;
    PSF: PTUAStackFrame;
    RIP: UInt64;
    SP: array of UInt64;
    Module: PTUAModule;
    Registers: PTUARegisters;
  public
    constructor Create(AParent: PTUAStackFrame; AReturnIP: UInt64;
      AModule: PTUAModule; ARegisters: PTUARegisters);
  end;

  TTUAPerformInstructionOperation = procedure (const AInstruction: TTUAInstruction;
    var ASF: PTUAStackFrame) of object;

  { TTUAVirtualMachine }

  TTUAVirtualMachine = class
  private
    FMaxSFCount: UInt64;
  protected
    Memory: TBytes;
    Modules: array of TTUAModule;
    Operations: array[0..2, UInt8] of TTUAPerformInstructionOperation;

    procedure InitOperations;

    function NewStackFrame(AParent: PTUAStackFrame; AReturnIP: UInt64;
      AModule: PTUAModule): PTUAStackFrame;
    procedure FreeStackFrame(var ASF: PTUAStackFrame);
    procedure FreeStackFrames(var ASF: PTUAStackFrame);

    function GetFirstArgumentValue(const AInstruction: TTUAInstruction; ASF: PTUAStackFrame): Int128Rec; inline;
    function GetSecondArgumentValue(const AInstruction: TTUAInstruction; ASF: PTUAStackFrame): Int128Rec; inline;
    procedure SetRegisterValue(const AInstruction: TTUAInstruction; ASF: PTUAStackFrame; AValue: Int128Rec); inline;

    procedure PerformUNKNOWN(const AInstruction: TTUAInstruction; var ASF: PTUAStackFrame);

    procedure PerformNOP(const AInstruction: TTUAInstruction; var ASF: PTUAStackFrame);

    procedure PerformADD(const AInstruction: TTUAInstruction; var ASF: PTUAStackFrame);
    procedure PerformSUB(const AInstruction: TTUAInstruction; var ASF: PTUAStackFrame);
  public
    constructor Create;
    destructor Destroy; override;

    function Compile(ASourceCode: TTUAString; out AInstructions: TTUAInstructions): Boolean;
    function Run(AInstructions: TTUAInstructions; ASF: PTUAStackFrame = nil): Boolean;

    property MaxSFCount: UInt64 read FMaxSFCount write FMaxSFCount;
  end;

implementation

const
  TUA_CATEGORY_MASK = 3 << 62;
  TUA_OPCODE_MASK = 255 << 54;
  TUA_1STREG_MASK = 15 << 50;
  TUA_2NDREG_MASK = 15 << 46;
  TUA_3RDREG_MASK = 15 << 42;
  TUA_C1DATA_MASK = not (TUA_CATEGORY_MASK or TUA_OPCODE_MASK);
  TUA_C1OFFS1_MASK = not (TUA_CATEGORY_MASK or TUA_OPCODE_MASK or TUA_1STREG_MASK);
  TUA_C2OFFS2_MASK = $7FFFFF;
  TUA_C2OFFS1_MASK = TUA_C2OFFS2_MASK << 23;
  TUA_C3OFFS3_MASK = $3FFF;
  TUA_C3OFFS2_MASK = TUA_C3OFFS3_MASK << 14;
  TUA_C3OFFS1_MASK = TUA_C3OFFS2_MASK << 14;

{$if defined(CPUX64) or defined(CPUAARCH64) }
procedure ClearInt128(out AResult: Int128Rec); assembler; nostackframe;
asm
  {$ifdef CPUX64}
  vpxor xmm0, xmm0, xmm0
  vmovdqa [{$ifdef Windows}rcx{$else}rdi{$endif}], xmm0
  {$else}
  eor v0.16B, v0.16B, v0.16B
  str q0, [x0]
  {$endif}
  ret
end;
{$else}
procedure ClearInt128(out AResult: Int128Rec); inline;
begin
  AResult.Lo := 0;
  AResult.Hi := 0;
end;
{$endif}

{ TTUARegisters }

procedure TTUARegisters.Init;
begin
  FillChar(Self, SizeOf(Self), 0);
end;

{ TTUAInstructionHelper }

function TTUAInstructionHelper.Category: TTUAInstructionCategory;
begin
  Result := TTUAInstructionCategory((Self and TUA_CATEGORY_MASK) shr 62);
end;

function TTUAInstructionHelper.Opcode: UInt8;
begin
  Result := (Self and TUA_OPCODE_MASK) shr 54;
end;

function TTUAInstructionHelper.FirstRegisterType: TTUARegisterType;
begin
  Result := TTUARegisterType((Self and TUA_1STREG_MASK) shr 50);
end;

function TTUAInstructionHelper.SecondRegisterType: TTUARegisterType;
begin
  Result := TTUARegisterType((Self and TUA_2NDREG_MASK) shr 46);
end;

function TTUAInstructionHelper.ThirdRegisterType: TTUARegisterType;
begin
  Result := TTUARegisterType((Self and TUA_3RDREG_MASK) shr 42);
end;

function TTUAInstructionHelper.C1Data: UInt64;
begin
  Result := Self and TUA_C1DATA_MASK;
end;

function TTUAInstructionHelper.C1Offset: UInt64;
begin
  Result := Self and TUA_C1OFFS1_MASK;
end;

function TTUAInstructionHelper.C2FirstOffset: UInt32;
begin
  Result := (Self and TUA_C2OFFS1_MASK) >> 23;
end;

function TTUAInstructionHelper.C2SecondOffset: UInt32;
begin
  Result := Self and TUA_C2OFFS2_MASK;
end;

function TTUAInstructionHelper.C3FirstOffset: UInt16;
begin
  Result := (Self and TUA_C3OFFS1_MASK) >> 28;
end;

function TTUAInstructionHelper.C3SecondOffset: UInt16;
begin
  Result := (Self and TUA_C3OFFS2_MASK) >> 14;
end;

function TTUAInstructionHelper.C3ThirdOffset: UInt16;
begin
  Result := Self and TUA_C3OFFS3_MASK;
end;

function TTUAInstructionHelper.FirstOffset: UInt32;
begin
  case Category of
    1:
      Result := C1Offset;
    2:
      Result := C2FirstOffset;
    3:
      Result := C3FirstOffset;
  end;
end;

function TTUAInstructionHelper.SecondOffset: UInt32;
begin
  case Category of
    2:
      Result := C2SecondOffset;
    3:
      Result := C3SecondOffset;
    else
      Result := 0;
  end;
end;

function TTUAInstructionHelper.ThirdOffset: UInt16;
begin
  if Category = 3 then
    Result := C3ThirdOffset
  else
    Result := 0;
end;

{ TTUAStackFrame }

constructor TTUAStackFrame.Create(AParent: PTUAStackFrame; AReturnIP: UInt64;
  AModule: PTUAModule; ARegisters: PTUARegisters);
begin
  PSF := AParent;
  RIP := AReturnIP;
  SP := nil;
  Module := AModule;
  Registers := ARegisters;

  if Assigned(AParent) then
    ID := AParent^.ID + 1
  else
    ID := 0;
end;

{ TTUAVirtualMachine }

procedure TTUAVirtualMachine.InitOperations;
var
  i, category: UInt16;
begin
  for category := 0 to 2 do
    for i := Low(Operations[category]) to High(Operations[category]) do
      Operations[category][i] := @PerformUNKNOWN;

  Operations[0][Ord(opNop)] := @PerformNOP;

end;

function TTUAVirtualMachine.NewStackFrame(AParent: PTUAStackFrame;
  AReturnIP: UInt64; AModule: PTUAModule): PTUAStackFrame;
begin
  Result := nil;

  if Assigned(AParent) and (AParent^.ID + 1 >= FMaxSFCount) then
    exit;

  New(Result);

  if not Assigned(Result) then
    exit;

  Result^ := TTUAStackFrame.Create(AParent, AReturnIP, AModule, nil);
end;

procedure TTUAVirtualMachine.FreeStackFrame(var ASF: PTUAStackFrame);
begin
  Dispose(ASF);
  ASF := nil;
end;

procedure TTUAVirtualMachine.FreeStackFrames(var ASF: PTUAStackFrame);
var
  sf, tmp: PTUAStackFrame;
begin
  sf := ASF;
  while Assigned(sf) do begin
    tmp := sf;
    sf := sf^.PSF;
    FreeStackFrame(tmp);
  end;
  ASF := nil;
end;

function TTUAVirtualMachine.GetFirstArgumentValue(
  const AInstruction: TTUAInstruction; ASF: PTUAStackFrame): Int128Rec;
var
  regtype: TTUARegisterType;
  offset: UInt32;
  start: PByte;
begin
  offset := AInstruction.SecondOffset;
  ClearInt128(Result);

  //case AInstruction.SecondRegisterType of
  //  rtI8..rtV:
  //    Result := Registers.R[offset];
  //  rtSPI..rtSPF:
  //    if offset < Length(Registers.SP) then
  //      Result.Lo := Registers.SP[offset];
  //  rtSPV:
  //    if offset + 1 < Length(Registers.SP) then begin
  //      Result.Lo := Registers.SP[offset];
  //      Result.Hi := Registers.SP[offset + 1];
  //    end;
  //end;
end;

function TTUAVirtualMachine.GetSecondArgumentValue(
  const AInstruction: TTUAInstruction; ASF: PTUAStackFrame): Int128Rec;
var
  offset: UInt32;
begin
  offset := AInstruction.ThirdOffset;
  ClearInt128(Result);

  //case AInstruction.ThirdRegisterType of
  //  rtI8..rtV:
  //    Result := Registers.R[offset];
  //  rtSPI..rtSPF:
  //    if offset < Length(Registers.SP) then
  //      Result.Lo := Registers.SP[offset];
  //  rtSPV:
  //    if offset + 1 < Length(Registers.SP) then begin
  //      Result.Lo := Registers.SP[offset];
  //      Result.Hi := Registers.SP[offset + 1];
  //    end;
  //end;
end;

procedure TTUAVirtualMachine.SetRegisterValue(
  const AInstruction: TTUAInstruction; ASF: PTUAStackFrame; AValue: Int128Rec);
var
  regtype: TTUARegisterType;
  offset: UInt32;
  start: PByte;
begin
  regtype := AInstruction.FirstRegisterType;
  offset := AInstruction.FirstOffset;

  if regtype < rtSPI then begin
    if offset >= Length(ASF^.Registers^.R) * SizeOf(Int128Rec) then
      exit;
    start := PByte(@ASF^.Registers^.R[0]) + offset;
  end else begin
    if offset >= Length(ASF^.Registers^.SP) * SizeOf(UInt64) then
      exit;
    start := PByte(@ASF^.Registers^.SP[0]) + offset;
  end;

  case regtype of
    rtI8, rtN8:
      Move(AValue.Bytes[0], start^, 1);
    rtI16, rtN16:
      Move(AValue.Bytes[0], start^, 2);
    rtI32, rtN32:
      Move(AValue.Bytes[0], start^, 4);
    rtI64, rtN64, rtSPI..rtSPF:
      Move(AValue.Bytes[0], start^, 8);
    rtV, rtSPV:
      Move(AValue.Bytes[0], start^, 16);
  end;
end;

procedure TTUAVirtualMachine.PerformUNKNOWN(
  const AInstruction: TTUAInstruction; var ASF: PTUAStackFrame);
begin
  //AModule.Registers.FLAGS.Fatal := True;
end;

procedure TTUAVirtualMachine.PerformNOP(const AInstruction: TTUAInstruction;
  var ASF: PTUAStackFrame);
begin
  //
end;

procedure TTUAVirtualMachine.PerformADD(const AInstruction: TTUAInstruction;
  var ASF: PTUAStackFrame);
begin

end;

procedure TTUAVirtualMachine.PerformSUB(const AInstruction: TTUAInstruction;
  var ASF: PTUAStackFrame);
begin

end;

constructor TTUAVirtualMachine.Create;
begin
  inherited Create;

  FMaxSFCount := High(Word);

  Memory := nil;

  InitOperations;
end;

destructor TTUAVirtualMachine.Destroy;
begin


  inherited Destroy;
end;

function TTUAVirtualMachine.Compile(ASourceCode: TTUAString; out
  AInstructions: TTUAInstructions): Boolean;
begin
  Result := False;


end;

function TTUAVirtualMachine.Run(AInstructions: TTUAInstructions;
  ASF: PTUAStackFrame): Boolean;
var
  pip: UInt64 = 0;
  regs: TTUARegisters;
begin
  Result := False;
  regs.Init;

  if not Assigned(ASF) then
    ASF := NewStackFrame(nil, Length(AInstructions), @Modules[0]);

  ASF^.Registers := @regs;
  try
    while (pip < Length(AInstructions)) {and (Registers.FLAGS.IsFatal)} do
      Operations[AInstructions[pip].Category][AInstructions[pip].Opcode](AInstructions[pip], ASF);

    Result := True;
  finally
    FreeStackFrame(ASF);
  end;
end;

end.

