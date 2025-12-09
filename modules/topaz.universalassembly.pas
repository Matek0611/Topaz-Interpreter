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
{$packenum 1}
{$macro on}

{$ifdef CPUX86_64}
  {$asmmode intel}
{$endif}

interface

uses
  Classes, SysUtils;

{
   TUA Instruction (64-bit)

   1: category [2] + opcode [8] + opcode type [6] + (data [48] / register type [6] + offset[42])
   2: category [2] + opcode [8] + opcode type [6] + register types [6] * 2 + offsets [18] * 2
   3: category [2] + opcode [8] + opcode type [6] + register types [6] * 3 + offsets [10] * 3

   offsets in bytes
   rx        -> result reg (128-bit)
   rti0, ... -> global typed regs
   [sti + 2] -> local stack (vars)
   [gti + 2] -> global stack
}

type

  TTUAOpcodeOf1stCategory = (
    opNop, opBrp,
    opPush, opPop,
    opMemGrow, opMemSize, opMemSet, opMemGet,
    opJmp, opJz, opJnz,
    opRet
  );

  TTUAOpcodeOf2ndCategory = (
    opMov,
    opInc, opDec,
    opNot, opNeg,
    opSgn,
    opCvtI2S, opCvtI2D, opCvtS2I, opCvtD2I
  );

  TTUAOpcodeOf3rdCategory = (
    opAdd, opSub,
    opMul, opDiv, opMod,
    opShl, opShr,
    opAnd, opOr, opXor, opNand, opNor
  );

  TTUAOpcodeVariantOf1stCategory = (
    opvNone1
  );

  TTUAOpcodeVariantOf2ndCategory = (
    opvNone2
  );

  TTUAOpcodeVariantOf3rdCategory = (
    opvNone3,
    opvTI, opvSI, opvI, opvLI,
    opvTN, opvSN, opvN, opvLN,
    opvS, opvD,
    opvVTI, opvVSI, opvVI, opvVLI,
    opvVTN, opvVSN, opvVN, opvVLN,
    opvVS, opvVD
  );

  TTUARegisterType = (
    rtRX,
    rtRTI, rtRSI, rtRI, rtRLI,
    rtRTN, rtRSN, rtRN, rtRLN,
    rtRF, rtRD,
    rtRV,
    rtSTI, rtSSI, rtSI, rtSLI,
    rtSTN, rtSSN, rtSN, rtSLN,
    rtSF, rtSD,
    rtSV,
    rtGTI, rtGSI, rtGI, rtGLI,
    rtGTN, rtGSN, rtGN, rtGLN,
    rtGF, rtGD,
    rtGV,
    rtFL
  );

  TTUAV128 = type Int128Rec;
  TTUAV128Octets = 0..15;

  { TTUAV128Helper }

  TTUAV128Helper = type helper for TTUAV128
  private
    function GetLarge: UInt64; inline;
    function GetNormal: UInt32; inline;
    function GetOctet(const AIndex: TTUAV128Octets): UInt8; inline;
    function GetSDouble: Double; inline;
    function GetSFloat: Single; inline;
    function GetSmall: UInt16; inline;
    function GetTiny: UInt8; inline;
    procedure SetLarge(AValue: UInt64); inline;
    procedure SetNormal(AValue: UInt32); inline;
    procedure SetOctet(const AIndex: TTUAV128Octets; AValue: UInt8); inline;
    procedure SetSDouble(AValue: Double); inline;
    procedure SetSFloat(AValue: Single); inline;
    procedure SetSmall(AValue: UInt16); inline;
    procedure SetTiny(AValue: UInt8); inline;
  public
    property Octet[const AIndex: TTUAV128Octets]: UInt8 read GetOctet write SetOctet;
    property Tiny: UInt8 read GetTiny write SetTiny;
    property Small: UInt16 read GetSmall write SetSmall;
    property Normal: UInt32 read GetNormal write SetNormal;
    property Large: UInt64 read GetLarge write SetLarge;
    property SFloat: Single read GetSFloat write SetSFloat;
    property SDouble: Double read GetSDouble write SetSDouble;
  end;

  TTUARegisterNumbers = 0..63;

  { TTUARegisters }

  TTUARegisters = packed record
  private
    function GetIsValid: Boolean; inline;
    procedure SetIsValid(AValue: Boolean); inline;
  public
    R: array[TTUARegisterNumbers] of TTUAV128;
    RX: TTUAV128;
    S: TBytes;
    IP: UInt64;
    FL: UInt8; // (RTL) fatal error, carry, parity, zero, sign, overflow, underflow
  public
    procedure Init;

    property IsValid: Boolean read GetIsValid write SetIsValid;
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
    function OpcodeType: UInt8; inline;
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
    S: TBytes;
    Module: PTUAModule;
    Registers: PTUARegisters;
  public
    constructor Create(AParent: PTUAStackFrame; AReturnIP: UInt64;
      AModule: PTUAModule; ARegisters: PTUARegisters);
  end;

  TTUAPerformInstructionOperation = procedure (const AInstruction: TTUAInstruction;
    var ASF: PTUAStackFrame) of object;
  TTUARegGetter = procedure (const ASF: PTUAStackFrame; const AOffset: UInt32;
    var AValue: TTUAV128) of object;
  TTUARegSetter = procedure (const ASF: PTUAStackFrame; const AOffset: UInt32;
    constref AValue: TTUAV128) of object;

  { TTUAVirtualMachine }

  TTUAVirtualMachine = class
  private
    FMaxSFCount: UInt64;
  protected
    Memory: TBytes;
    Modules: array of TTUAModule;
    Operations: array[0..2, UInt8] of TTUAPerformInstructionOperation;
    RegGetters: array[TTUARegisterType] of TTUARegGetter;
    RegSetters: array[TTUARegisterType] of TTUARegSetter;

    procedure InitOperations; inline;
    procedure InitRegGetters; inline;
    procedure InitRegSetters; inline;

    function NewStackFrame(AParent: PTUAStackFrame; AReturnIP: UInt64;
      AModule: PTUAModule): PTUAStackFrame;
    procedure FreeStackFrame(var ASF: PTUAStackFrame);
    procedure FreeStackFrames(var ASF: PTUAStackFrame);

    function ValidateStackOffset(var AStack: TBytes; const ARegs: PTUARegisters;
      const AOffset, ARegSize: UInt32): Boolean; inline;

    procedure RegGetRX(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetRTI(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetRSI(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetRI(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetRLI(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetRTN(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetRSN(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetRN(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetRLN(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetRF(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetRD(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetRV(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetSTI(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetSSI(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetSI(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetSLI(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetSTN(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetSSN(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetSN(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetSLN(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetSF(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetSD(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetSV(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetGTI(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetGSI(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetGI(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetGLI(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetGTN(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetGSN(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetGN(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetGLN(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetGF(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetGD(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetGV(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;
    procedure RegGetFL(const ASF: PTUAStackFrame; const AOffset: UInt32;
      var AValue: TTUAV128); inline;

    procedure RegSetRX(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetRTI(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetRSI(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetRI(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetRLI(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetRTN(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetRSN(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetRN(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetRLN(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetRF(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetRD(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetRV(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetSTI(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetSSI(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetSI(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetSLI(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetSTN(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetSSN(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetSN(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetSLN(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetSF(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetSD(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetSV(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetGTI(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetGSI(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetGI(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetGLI(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetGTN(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetGSN(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetGN(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetGLN(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetGF(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetGD(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetGV(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;
    procedure RegSetFL(const ASF: PTUAStackFrame; const AOffset: UInt32;
      constref AValue: TTUAV128); inline;

    function GetFirstArgumentValue(const AInstruction: TTUAInstruction; ASF: PTUAStackFrame): TTUAV128; inline;
    function GetSecondArgumentValue(const AInstruction: TTUAInstruction; ASF: PTUAStackFrame): TTUAV128; inline;
    procedure SetRegisterValue(const AInstruction: TTUAInstruction; ASF: PTUAStackFrame; AValue: TTUAV128); inline;

    procedure PerformUNKNOWN(const AInstruction: TTUAInstruction; var ASF: PTUAStackFrame);

    procedure PerformNOP(const AInstruction: TTUAInstruction; var ASF: PTUAStackFrame);
    procedure PerformRET(const AInstruction: TTUAInstruction; var ASF: PTUAStackFrame);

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
  TUA_OPCODE_TYPE_MASK = 63 << 48;
  TUA_1STREG_MASK = 63 << 42;
  TUA_2NDREG_MASK = 63 << 36;
  TUA_3RDREG_MASK = 63 << 32;
  TUA_C1DATA_MASK = not (TUA_CATEGORY_MASK or TUA_OPCODE_MASK);
  TUA_C1OFFS1_MASK = not (TUA_CATEGORY_MASK or TUA_OPCODE_MASK or TUA_1STREG_MASK);
  TUA_C2OFFS2_MASK = $3FFFF;
  TUA_C2OFFS1_MASK = TUA_C2OFFS2_MASK << 18;
  TUA_C3OFFS3_MASK = $3FF;
  TUA_C3OFFS2_MASK = TUA_C3OFFS3_MASK << 10;
  TUA_C3OFFS1_MASK = TUA_C3OFFS2_MASK << 10;

{$if defined(CPUX64) or defined(CPUAARCH64) }
procedure ClearInt128(out AResult: TTUAV128); assembler; nostackframe;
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
procedure ClearInt128(out AResult: TTUAV128); inline;
begin
  AResult.Lo := 0;
  AResult.Hi := 0;
end;
{$endif}

function RegOffset(AValue: UInt32): TTUARegisterNumbers; inline;
begin
  if AValue > High(TTUARegisterNumbers) then
    Result := High(TTUARegisterNumbers)
  else
    Result := TTUARegisterNumbers(AValue);
end;

{ TTUAV128Helper }

function TTUAV128Helper.GetLarge: UInt64;
begin
  Result := Self.Lo;
end;

function TTUAV128Helper.GetNormal: UInt32;
begin
  Result := Self.Words[{$ifdef FPC_LITTLE_ENDIAN}0{$else}3{$endif}];
end;

function TTUAV128Helper.GetOctet(const AIndex: TTUAV128Octets): UInt8;
begin
  Result := Self.Bytes[{$ifndef FPC_LITTLE_ENDIAN}High(TTUAV128Octets) - {$endif}AIndex];
end;

function TTUAV128Helper.GetSDouble: Double;
begin
  Result := Double(GetLarge);
end;

function TTUAV128Helper.GetSFloat: Single;
begin
  Result := Single(GetNormal);
end;

function TTUAV128Helper.GetSmall: UInt16;
begin
  Result := Self.Words[{$ifdef FPC_LITTLE_ENDIAN}0{$else}7{$endif}];
end;

function TTUAV128Helper.GetTiny: UInt8;
begin
  Result := Self.Octet[0];
end;

procedure TTUAV128Helper.SetLarge(AValue: UInt64);
begin
  Self.Lo := AValue;
end;

procedure TTUAV128Helper.SetNormal(AValue: UInt32);
begin
  Self.Words[{$ifdef FPC_LITTLE_ENDIAN}0{$else}3{$endif}] := AValue;
end;

procedure TTUAV128Helper.SetOctet(const AIndex: TTUAV128Octets; AValue: UInt8);
begin
  Self.Bytes[{$ifndef FPC_LITTLE_ENDIAN}High(TTUAV128Octets) - {$endif}AIndex] := AValue;
end;

procedure TTUAV128Helper.SetSDouble(AValue: Double);
begin
  SetLarge(TDoubleRec(AValue).Data);
end;

procedure TTUAV128Helper.SetSFloat(AValue: Single);
begin
  SetNormal(TSingleRec(AValue).Data);
end;

procedure TTUAV128Helper.SetSmall(AValue: UInt16);
begin
  Self.Words[{$ifdef FPC_LITTLE_ENDIAN}0{$else}7{$endif}] := AValue;
end;

procedure TTUAV128Helper.SetTiny(AValue: UInt8);
begin
  Self.Octet[0] := AValue;
end;

{ TTUARegisters }

function TTUARegisters.GetIsValid: Boolean;
begin
  Result := (FL and 1) = 0;
end;

procedure TTUARegisters.SetIsValid(AValue: Boolean);
begin
  FL := (FL and %11111110) or Ord(not AValue);
end;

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

function TTUAInstructionHelper.OpcodeType: UInt8;
begin
  Result := (Self and TUA_OPCODE_TYPE_MASK) shr 48;
end;

function TTUAInstructionHelper.FirstRegisterType: TTUARegisterType;
begin
  Result := TTUARegisterType((Self and TUA_1STREG_MASK) shr 42);
end;

function TTUAInstructionHelper.SecondRegisterType: TTUARegisterType;
begin
  Result := TTUARegisterType((Self and TUA_2NDREG_MASK) shr 36);
end;

function TTUAInstructionHelper.ThirdRegisterType: TTUARegisterType;
begin
  Result := TTUARegisterType((Self and TUA_3RDREG_MASK) shr 32);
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
  Result := (Self and TUA_C2OFFS1_MASK) >> 18;
end;

function TTUAInstructionHelper.C2SecondOffset: UInt32;
begin
  Result := Self and TUA_C2OFFS2_MASK;
end;

function TTUAInstructionHelper.C3FirstOffset: UInt16;
begin
  Result := (Self and TUA_C3OFFS1_MASK) >> 20;
end;

function TTUAInstructionHelper.C3SecondOffset: UInt16;
begin
  Result := (Self and TUA_C3OFFS2_MASK) >> 10;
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
  S := nil;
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

procedure TTUAVirtualMachine.InitRegGetters;
begin
  RegGetters[rtRX] := @RegGetRX;
  RegGetters[rtRTI] := @RegGetRTI;
  RegGetters[rtRSI] := @RegGetRSI;
  RegGetters[rtRI] := @RegGetRI;
  RegGetters[rtRLI] := @RegGetRLI;
  RegGetters[rtRTN] := @RegGetRTN;
  RegGetters[rtRSN] := @RegGetRSN;
  RegGetters[rtRN] := @RegGetRN;
  RegGetters[rtRLN] := @RegGetRLN;
  RegGetters[rtRF] := @RegGetRF;
  RegGetters[rtRD] := @RegGetRD;
  RegGetters[rtRV] := @RegGetRV;
  RegGetters[rtSTI] := @RegGetSTI;
  RegGetters[rtSSI] := @RegGetSSI;
  RegGetters[rtSI] := @RegGetSI;
  RegGetters[rtSLI] := @RegGetSLI;
  RegGetters[rtSTN] := @RegGetSTN;
  RegGetters[rtSSN] := @RegGetSSN;
  RegGetters[rtSN] := @RegGetSN;
  RegGetters[rtSLN] := @RegGetSLN;
  RegGetters[rtSF] := @RegGetSF;
  RegGetters[rtSD] := @RegGetSD;
  RegGetters[rtSV] := @RegGetSV;
  RegGetters[rtGTI] := @RegGetGTI;
  RegGetters[rtGSI] := @RegGetGSI;
  RegGetters[rtGI] := @RegGetGI;
  RegGetters[rtGLI] := @RegGetGLI;
  RegGetters[rtGTN] := @RegGetGTN;
  RegGetters[rtGSN] := @RegGetGSN;
  RegGetters[rtGN] := @RegGetGN;
  RegGetters[rtGLN] := @RegGetGLN;
  RegGetters[rtGF] := @RegGetGF;
  RegGetters[rtGD] := @RegGetGD;
  RegGetters[rtGV] := @RegGetGV;
  RegGetters[rtFL] := @RegGetFL;
end;

procedure TTUAVirtualMachine.InitRegSetters;
begin
  RegSetters[rtRX] := @RegSetRX;
  RegSetters[rtRTI] := @RegSetRTI;
  RegSetters[rtRSI] := @RegSetRSI;
  RegSetters[rtRI] := @RegSetRI;
  RegSetters[rtRLI] := @RegSetRLI;
  RegSetters[rtRTN] := @RegSetRTN;
  RegSetters[rtRSN] := @RegSetRSN;
  RegSetters[rtRN] := @RegSetRN;
  RegSetters[rtRLN] := @RegSetRLN;
  RegSetters[rtRF] := @RegSetRF;
  RegSetters[rtRD] := @RegSetRD;
  RegSetters[rtRV] := @RegSetRV;
  RegSetters[rtSTI] := @RegSetSTI;
  RegSetters[rtSSI] := @RegSetSSI;
  RegSetters[rtSI] := @RegSetSI;
  RegSetters[rtSLI] := @RegSetSLI;
  RegSetters[rtSTN] := @RegSetSTN;
  RegSetters[rtSSN] := @RegSetSSN;
  RegSetters[rtSN] := @RegSetSN;
  RegSetters[rtSLN] := @RegSetSLN;
  RegSetters[rtSF] := @RegSetSF;
  RegSetters[rtSD] := @RegSetSD;
  RegSetters[rtSV] := @RegSetSV;
  RegSetters[rtGTI] := @RegSetGTI;
  RegSetters[rtGSI] := @RegSetGSI;
  RegSetters[rtGI] := @RegSetGI;
  RegSetters[rtGLI] := @RegSetGLI;
  RegSetters[rtGTN] := @RegSetGTN;
  RegSetters[rtGSN] := @RegSetGSN;
  RegSetters[rtGN] := @RegSetGN;
  RegSetters[rtGLN] := @RegSetGLN;
  RegSetters[rtGF] := @RegSetGF;
  RegSetters[rtGD] := @RegSetGD;
  RegSetters[rtGV] := @RegSetGV;
  RegSetters[rtFL] := @RegSetFL;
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

function TTUAVirtualMachine.ValidateStackOffset(var AStack: TBytes;
  const ARegs: PTUARegisters; const AOffset, ARegSize: UInt32): Boolean;
begin
  Result := (AOffset + ARegSize) < Length(AStack);
  ARegs^.IsValid := Result;
end;

procedure TTUAVirtualMachine.RegGetRX(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  AValue := ASF^.Registers^.RX;
end;

procedure TTUAVirtualMachine.RegGetRTI(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  AValue.Tiny := ASF^.Registers^.R[RegOffset(AOffset)].Tiny;
end;

procedure TTUAVirtualMachine.RegGetRSI(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  AValue.Small := ASF^.Registers^.R[RegOffset(AOffset)].Small;
end;

procedure TTUAVirtualMachine.RegGetRI(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  AValue.Normal := ASF^.Registers^.R[RegOffset(AOffset)].Normal;
end;

procedure TTUAVirtualMachine.RegGetRLI(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  AValue.Large := ASF^.Registers^.R[RegOffset(AOffset)].Large;
end;

procedure TTUAVirtualMachine.RegGetRTN(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  RegGetRTI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegGetRSN(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  RegGetRSI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegGetRN(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  RegGetRI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegGetRLN(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  RegGetRLI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegGetRF(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  RegGetRI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegGetRD(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  RegGetRLI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegGetRV(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  AValue := ASF^.Registers^.R[RegOffset(AOffset)];
end;

procedure TTUAVirtualMachine.RegGetSTI(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  if not ValidateStackOffset(ASF^.S, ASF^.Registers, AOffset, 1) then
    exit;

  AValue.Octet[0] := ASF^.S[AOffset];
end;

procedure TTUAVirtualMachine.RegGetSSI(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  if not ValidateStackOffset(ASF^.S, ASF^.Registers, AOffset, 2) then
    exit;

  AValue.Octet[0] := ASF^.S[AOffset];
  AValue.Octet[1] := ASF^.S[AOffset + 1];
end;

procedure TTUAVirtualMachine.RegGetSI(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  if not ValidateStackOffset(ASF^.S, ASF^.Registers, AOffset, 4) then
    exit;

  AValue.Octet[0] := ASF^.S[AOffset];
  AValue.Octet[1] := ASF^.S[AOffset + 1];
  AValue.Octet[2] := ASF^.S[AOffset + 2];
  AValue.Octet[3] := ASF^.S[AOffset + 3];
end;

procedure TTUAVirtualMachine.RegGetSLI(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  if not ValidateStackOffset(ASF^.S, ASF^.Registers, AOffset, 8) then
    exit;

  AValue.Octet[0] := ASF^.S[AOffset];
  AValue.Octet[1] := ASF^.S[AOffset + 1];
  AValue.Octet[2] := ASF^.S[AOffset + 2];
  AValue.Octet[3] := ASF^.S[AOffset + 3];
  AValue.Octet[4] := ASF^.S[AOffset + 4];
  AValue.Octet[5] := ASF^.S[AOffset + 5];
  AValue.Octet[6] := ASF^.S[AOffset + 6];
  AValue.Octet[7] := ASF^.S[AOffset + 7];
end;

procedure TTUAVirtualMachine.RegGetSTN(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  RegGetSTI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegGetSSN(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  RegGetSSI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegGetSN(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  RegGetSI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegGetSLN(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  RegGetSLI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegGetSF(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  RegGetSI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegGetSD(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  RegGetSLI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegGetSV(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  if not ValidateStackOffset(ASF^.S, ASF^.Registers, AOffset, 16) then
    exit;

  AValue.Octet[0] := ASF^.S[AOffset];
  AValue.Octet[1] := ASF^.S[AOffset + 1];
  AValue.Octet[2] := ASF^.S[AOffset + 2];
  AValue.Octet[3] := ASF^.S[AOffset + 3];
  AValue.Octet[4] := ASF^.S[AOffset + 4];
  AValue.Octet[5] := ASF^.S[AOffset + 5];
  AValue.Octet[6] := ASF^.S[AOffset + 6];
  AValue.Octet[7] := ASF^.S[AOffset + 7];
  AValue.Octet[8] := ASF^.S[AOffset + 8];
  AValue.Octet[9] := ASF^.S[AOffset + 9];
  AValue.Octet[10] := ASF^.S[AOffset + 10];
  AValue.Octet[11] := ASF^.S[AOffset + 11];
  AValue.Octet[12] := ASF^.S[AOffset + 12];
  AValue.Octet[13] := ASF^.S[AOffset + 13];
  AValue.Octet[14] := ASF^.S[AOffset + 14];
  AValue.Octet[15] := ASF^.S[AOffset + 15];
end;

procedure TTUAVirtualMachine.RegGetGTI(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  if not ValidateStackOffset(ASF^.Registers^.S, ASF^.Registers, AOffset, 1) then
    exit;

  AValue.Octet[0] := ASF^.Registers^.S[AOffset];
end;

procedure TTUAVirtualMachine.RegGetGSI(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  if not ValidateStackOffset(ASF^.Registers^.S, ASF^.Registers, AOffset, 2) then
    exit;

  AValue.Octet[0] := ASF^.Registers^.S[AOffset];
  AValue.Octet[1] := ASF^.Registers^.S[AOffset + 1];
end;

procedure TTUAVirtualMachine.RegGetGI(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  if not ValidateStackOffset(ASF^.Registers^.S, ASF^.Registers, AOffset, 4) then
    exit;

  AValue.Octet[0] := ASF^.Registers^.S[AOffset];
  AValue.Octet[1] := ASF^.Registers^.S[AOffset + 1];
  AValue.Octet[2] := ASF^.Registers^.S[AOffset + 2];
  AValue.Octet[3] := ASF^.Registers^.S[AOffset + 3];
end;

procedure TTUAVirtualMachine.RegGetGLI(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  if not ValidateStackOffset(ASF^.Registers^.S, ASF^.Registers, AOffset, 8) then
    exit;

  AValue.Octet[0] := ASF^.Registers^.S[AOffset];
  AValue.Octet[1] := ASF^.Registers^.S[AOffset + 1];
  AValue.Octet[2] := ASF^.Registers^.S[AOffset + 2];
  AValue.Octet[3] := ASF^.Registers^.S[AOffset + 3];
  AValue.Octet[4] := ASF^.Registers^.S[AOffset + 4];
  AValue.Octet[5] := ASF^.Registers^.S[AOffset + 5];
  AValue.Octet[6] := ASF^.Registers^.S[AOffset + 6];
  AValue.Octet[7] := ASF^.Registers^.S[AOffset + 7];
end;

procedure TTUAVirtualMachine.RegGetGTN(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  RegGetGTI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegGetGSN(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  RegGetGSI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegGetGN(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  RegGetGI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegGetGLN(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  RegGetGLI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegGetGF(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  RegGetGI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegGetGD(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  RegGetGLI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegGetGV(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  if not ValidateStackOffset(ASF^.Registers^.S, ASF^.Registers, AOffset, 16) then
    exit;

  AValue.Octet[0] := ASF^.Registers^.S[AOffset];
  AValue.Octet[1] := ASF^.Registers^.S[AOffset + 1];
  AValue.Octet[2] := ASF^.Registers^.S[AOffset + 2];
  AValue.Octet[3] := ASF^.Registers^.S[AOffset + 3];
  AValue.Octet[4] := ASF^.Registers^.S[AOffset + 4];
  AValue.Octet[5] := ASF^.Registers^.S[AOffset + 5];
  AValue.Octet[6] := ASF^.Registers^.S[AOffset + 6];
  AValue.Octet[7] := ASF^.Registers^.S[AOffset + 7];
  AValue.Octet[8] := ASF^.Registers^.S[AOffset + 8];
  AValue.Octet[9] := ASF^.Registers^.S[AOffset + 9];
  AValue.Octet[10] := ASF^.Registers^.S[AOffset + 10];
  AValue.Octet[11] := ASF^.Registers^.S[AOffset + 11];
  AValue.Octet[12] := ASF^.Registers^.S[AOffset + 12];
  AValue.Octet[13] := ASF^.Registers^.S[AOffset + 13];
  AValue.Octet[14] := ASF^.Registers^.S[AOffset + 14];
  AValue.Octet[15] := ASF^.Registers^.S[AOffset + 15];
end;

procedure TTUAVirtualMachine.RegGetFL(const ASF: PTUAStackFrame;
  const AOffset: UInt32; var AValue: TTUAV128);
begin
  AValue.Tiny := ASF^.Registers^.FL;
end;

procedure TTUAVirtualMachine.RegSetRX(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  ASF^.Registers^.RX := AValue;
end;

procedure TTUAVirtualMachine.RegSetRTI(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  ASF^.Registers^.R[RegOffset(AOffset)].Tiny := AValue.Tiny;
end;

procedure TTUAVirtualMachine.RegSetRSI(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  ASF^.Registers^.R[RegOffset(AOffset)].Small := AValue.Small;
end;

procedure TTUAVirtualMachine.RegSetRI(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  ASF^.Registers^.R[RegOffset(AOffset)].Normal := AValue.Normal;
end;

procedure TTUAVirtualMachine.RegSetRLI(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  ASF^.Registers^.R[RegOffset(AOffset)].Large := AValue.Large;
end;

procedure TTUAVirtualMachine.RegSetRTN(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  RegSetRTI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegSetRSN(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  RegSetRSI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegSetRN(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  RegSetRI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegSetRLN(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  RegSetRLI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegSetRF(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  RegSetRI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegSetRD(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  RegSetRLI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegSetRV(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  ASF^.Registers^.R[RegOffset(AOffset)] := AValue;
end;

procedure TTUAVirtualMachine.RegSetSTI(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  if not ValidateStackOffset(ASF^.S, ASF^.Registers, AOffset, 1) then
    exit;

  ASF^.S[AOffset] := AValue.Octet[0];
end;

procedure TTUAVirtualMachine.RegSetSSI(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  if not ValidateStackOffset(ASF^.S, ASF^.Registers, AOffset, 2) then
    exit;

  ASF^.S[AOffset] := AValue.Octet[0];
  ASF^.S[AOffset + 1] := AValue.Octet[1];
end;

procedure TTUAVirtualMachine.RegSetSI(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  if not ValidateStackOffset(ASF^.S, ASF^.Registers, AOffset, 4) then
    exit;

  ASF^.S[AOffset] := AValue.Octet[0];
  ASF^.S[AOffset + 1] := AValue.Octet[1];
  ASF^.S[AOffset + 2] := AValue.Octet[2];
  ASF^.S[AOffset + 3] := AValue.Octet[3];
end;

procedure TTUAVirtualMachine.RegSetSLI(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  if not ValidateStackOffset(ASF^.S, ASF^.Registers, AOffset, 8) then
    exit;

  ASF^.S[AOffset] := AValue.Octet[0];
  ASF^.S[AOffset + 1] := AValue.Octet[1];
  ASF^.S[AOffset + 2] := AValue.Octet[2];
  ASF^.S[AOffset + 3] := AValue.Octet[3];
  ASF^.S[AOffset + 4] := AValue.Octet[4];
  ASF^.S[AOffset + 5] := AValue.Octet[5];
  ASF^.S[AOffset + 6] := AValue.Octet[6];
  ASF^.S[AOffset + 7] := AValue.Octet[7];
end;

procedure TTUAVirtualMachine.RegSetSTN(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  RegSetSTI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegSetSSN(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  RegSetSSI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegSetSN(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  RegSetSI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegSetSLN(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  RegSetSLI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegSetSF(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  RegSetSI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegSetSD(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  RegSetSLI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegSetSV(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  if not ValidateStackOffset(ASF^.S, ASF^.Registers, AOffset, 16) then
    exit;

  ASF^.S[AOffset] := AValue.Octet[0];
  ASF^.S[AOffset + 1] := AValue.Octet[1];
  ASF^.S[AOffset + 2] := AValue.Octet[2];
  ASF^.S[AOffset + 3] := AValue.Octet[3];
  ASF^.S[AOffset + 4] := AValue.Octet[4];
  ASF^.S[AOffset + 5] := AValue.Octet[5];
  ASF^.S[AOffset + 6] := AValue.Octet[6];
  ASF^.S[AOffset + 7] := AValue.Octet[7];
  ASF^.S[AOffset + 8] := AValue.Octet[8];
  ASF^.S[AOffset + 9] := AValue.Octet[9];
  ASF^.S[AOffset + 10] := AValue.Octet[10];
  ASF^.S[AOffset + 11] := AValue.Octet[11];
  ASF^.S[AOffset + 12] := AValue.Octet[12];
  ASF^.S[AOffset + 13] := AValue.Octet[13];
  ASF^.S[AOffset + 14] := AValue.Octet[14];
  ASF^.S[AOffset + 15] := AValue.Octet[15];
end;

procedure TTUAVirtualMachine.RegSetGTI(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  if not ValidateStackOffset(ASF^.Registers^.S, ASF^.Registers, AOffset, 1) then
    exit;

  ASF^.Registers^.S[AOffset] := AValue.Octet[0];
end;

procedure TTUAVirtualMachine.RegSetGSI(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  if not ValidateStackOffset(ASF^.Registers^.S, ASF^.Registers, AOffset, 2) then
    exit;

  ASF^.Registers^.S[AOffset] := AValue.Octet[0];
  ASF^.Registers^.S[AOffset + 1] := AValue.Octet[1];
end;

procedure TTUAVirtualMachine.RegSetGI(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  if not ValidateStackOffset(ASF^.Registers^.S, ASF^.Registers, AOffset, 4) then
    exit;

  ASF^.Registers^.S[AOffset] := AValue.Octet[0];
  ASF^.Registers^.S[AOffset + 1] := AValue.Octet[1];
  ASF^.Registers^.S[AOffset + 2] := AValue.Octet[2];
  ASF^.Registers^.S[AOffset + 3] := AValue.Octet[3];
end;

procedure TTUAVirtualMachine.RegSetGLI(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  if not ValidateStackOffset(ASF^.Registers^.S, ASF^.Registers, AOffset, 8) then
    exit;

  ASF^.Registers^.S[AOffset] := AValue.Octet[0];
  ASF^.Registers^.S[AOffset + 1] := AValue.Octet[1];
  ASF^.Registers^.S[AOffset + 2] := AValue.Octet[2];
  ASF^.Registers^.S[AOffset + 3] := AValue.Octet[3];
  ASF^.Registers^.S[AOffset + 4] := AValue.Octet[4];
  ASF^.Registers^.S[AOffset + 5] := AValue.Octet[5];
  ASF^.Registers^.S[AOffset + 6] := AValue.Octet[6];
  ASF^.Registers^.S[AOffset + 7] := AValue.Octet[7];
end;

procedure TTUAVirtualMachine.RegSetGTN(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  RegSetGTI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegSetGSN(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  RegSetGSI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegSetGN(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  RegSetGI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegSetGLN(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  RegSetGLI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegSetGF(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  RegSetGI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegSetGD(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  RegSetGLI(ASF, AOffset, AValue);
end;

procedure TTUAVirtualMachine.RegSetGV(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  if not ValidateStackOffset(ASF^.Registers^.S, ASF^.Registers, AOffset, 16) then
    exit;

  ASF^.Registers^.S[AOffset] := AValue.Octet[0];
  ASF^.Registers^.S[AOffset + 1] := AValue.Octet[1];
  ASF^.Registers^.S[AOffset + 2] := AValue.Octet[2];
  ASF^.Registers^.S[AOffset + 3] := AValue.Octet[3];
  ASF^.Registers^.S[AOffset + 4] := AValue.Octet[4];
  ASF^.Registers^.S[AOffset + 5] := AValue.Octet[5];
  ASF^.Registers^.S[AOffset + 6] := AValue.Octet[6];
  ASF^.Registers^.S[AOffset + 7] := AValue.Octet[7];
  ASF^.Registers^.S[AOffset + 8] := AValue.Octet[8];
  ASF^.Registers^.S[AOffset + 9] := AValue.Octet[9];
  ASF^.Registers^.S[AOffset + 10] := AValue.Octet[10];
  ASF^.Registers^.S[AOffset + 11] := AValue.Octet[11];
  ASF^.Registers^.S[AOffset + 12] := AValue.Octet[12];
  ASF^.Registers^.S[AOffset + 13] := AValue.Octet[13];
  ASF^.Registers^.S[AOffset + 14] := AValue.Octet[14];
  ASF^.Registers^.S[AOffset + 15] := AValue.Octet[15];
end;

procedure TTUAVirtualMachine.RegSetFL(const ASF: PTUAStackFrame;
  const AOffset: UInt32; constref AValue: TTUAV128);
begin
  ASF^.Registers^.IsValid := False;
end;

function TTUAVirtualMachine.GetFirstArgumentValue(
  const AInstruction: TTUAInstruction; ASF: PTUAStackFrame): TTUAV128;
begin
  ClearInt128(Result);
  RegGetters[AInstruction.SecondRegisterType](ASF, AInstruction.SecondOffset, Result);
end;

function TTUAVirtualMachine.GetSecondArgumentValue(
  const AInstruction: TTUAInstruction; ASF: PTUAStackFrame): TTUAV128;
begin
  ClearInt128(Result);
  RegGetters[AInstruction.ThirdRegisterType](ASF, AInstruction.ThirdOffset, Result);
end;

procedure TTUAVirtualMachine.SetRegisterValue(
  const AInstruction: TTUAInstruction; ASF: PTUAStackFrame; AValue: TTUAV128);
begin
  RegSetters[AInstruction.FirstRegisterType](ASF, AInstruction.FirstOffset, AValue);
end;

procedure TTUAVirtualMachine.PerformUNKNOWN(
  const AInstruction: TTUAInstruction; var ASF: PTUAStackFrame);
begin
  ASF^.Registers^.IsValid := False;
end;

procedure TTUAVirtualMachine.PerformNOP(const AInstruction: TTUAInstruction;
  var ASF: PTUAStackFrame);
begin
  //
end;

procedure TTUAVirtualMachine.PerformRET(const AInstruction: TTUAInstruction;
  var ASF: PTUAStackFrame);
begin

end;

procedure TTUAVirtualMachine.PerformADD(const AInstruction: TTUAInstruction;
  var ASF: PTUAStackFrame);
var
  FirstArg, SecondArg, Result: TTUAV128;
begin
  FirstArg := GetFirstArgumentValue(AInstruction, ASF);
  SecondArg := GetSecondArgumentValue(AInstruction, ASF);

  {$if defined(CPUX86_64)}
  case TTUAOpcodeVariantOf3rdCategory(AInstruction.OpcodeType) of
    opvTI, opvTN: asm
      mov al, byte ptr [FirstArg.Lo]
      add al, byte ptr [SecondArg.Lo]
      mov byte ptr [Result.Lo], al
    end ['al'];
    opvSI, opvSN: asm
      mov ax, word ptr [FirstArg.Lo]
      add ax, word ptr [SecondArg.Lo]
      mov word ptr [Result.Lo], ax
    end ['ax'];
    opvI, opvN: asm
      mov eax, dword ptr [FirstArg.Lo]
      add eax, dword ptr [SecondArg.Lo]
      mov dword ptr [Result.Lo], eax
    end ['eax'];
    opvLI, opvLN: asm
      mov rax, [FirstArg.Lo]
      add rax, [SecondArg.Lo]
      mov [Result.Lo], rax
    end ['rax'];
    opvS: asm
      movss xmm0, dword ptr [FirstArg.Lo]
      addss xmm0, dword ptr [SecondArg.Lo]
      movss dword ptr [Result.Lo], xmm0
    end ['xmm0'];
    opvD: asm
      movsd xmm0, [FirstArg.Lo]
      addsd xmm0, [SecondArg.Lo]
      movsd [Result.Lo], xmm0
    end ['xmm0'];
    opvVTI, opvVTN: asm
      vmovdqa xmm0, [FirstArg]
      vpaddb xmm0, xmm0, [SecondArg]
      vmovdqa [Result], xmm0
    end ['xmm0'];
    opvVSI, opvVSN: asm
      vmovdqa xmm0, [FirstArg]
      vpaddw xmm0, xmm0, [SecondArg]
      vmovdqa [Result], xmm0
    end ['xmm0'];
    opvVI, opvVN: asm
      vmovdqa xmm0, [FirstArg]
      vpaddd xmm0, xmm0, [SecondArg]
      vmovdqa [Result], xmm0
    end ['xmm0'];
    opvVLI, opvVLN: asm
      vmovdqa xmm0, [FirstArg]
      vpaddq xmm0, xmm0, [SecondArg]
      vmovdqa [Result], xmm0
    end ['xmm0'];
    opvVS: asm
      vmovaps xmm0, [FirstArg]
      vaddps xmm0, xmm0, [SecondArg]
      vmovaps [Result], xmm0
    end ['xmm0'];
    opvVD: asm
      vmovapd xmm0, [FirstArg]
      vaddpd xmm0, xmm0, [SecondArg]
      vmovapd [Result], xmm0
    end ['xmm0'];
  end;

  {$elseif defined(CPUAARCH64)}

  {$else}
  {$endif}

  SetRegisterValue(AInstruction, ASF, Result);
  Inc(ASF^.Registers^.IP);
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
  InitRegGetters;
  InitRegSetters;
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
  regs: TTUARegisters;
begin
  Result := False;
  regs.Init;

  if not Assigned(ASF) then
    ASF := NewStackFrame(nil, Length(AInstructions), @Modules[0]);

  ASF^.RIP := Length(AInstructions);
  ASF^.Registers := @regs;
  try
    while (ASF^.Registers^.IP < Length(AInstructions)) and ASF^.Registers^.IsValid do
      Operations[AInstructions[ASF^.Registers^.IP].Category][AInstructions[ASF^.Registers^.IP].Opcode](AInstructions[ASF^.Registers^.IP], ASF);

    Result := ASF^.Registers^.IsValid;
  finally
    FreeStackFrame(ASF);
  end;
end;

end.

