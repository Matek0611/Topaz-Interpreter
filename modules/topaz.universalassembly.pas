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

interface

uses
  Classes, SysUtils;

{
   TUA Instruction (64-bit)

   1: category [2] + opcode [8] + (data [54] / register type [4] + offset[50])
   2: category [2] + opcode [8] + register types [4] * 2 + offsets [23] * 2
   3: category [2] + opcode [8] + register types [4] * 3 + offsets [14] * 3
}

type

  TTUAOpcodeOf1stCategory = (
    opNop,
    opRet,
    opMem,
    opPush, opPop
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
    rtI8  = %0000,
    rtI16 = %0001,
    rtI32 = %0010,
    rtI64 = %0011,
    rtN8  = %0100,
    rtN16 = %0101,
    rtN32 = %0110,
    rtN64 = %0111,
    rtF32 = %1000,
    rtF64 = %1001,
    rtV   = %1010,
    rtSPI = %1011,
    rtSPN = %1100,
    rtSPF = %1110,
    rtSPV = %1111
  );

  { TTUARegisters }

  TTUARegisters = packed record
  public
    R: array[0..63] of Int128Rec;
    SP: array of UInt8;
    IP: UInt64;
    FLAGS: UInt8; // result equals 0, ... , fatal error
  public
    //procedure ;
  end;

  TTUAInstruction = UInt64;
  TTUAInstructions = array of TTUAInstruction;

  { TTUAInstructionHelper }

  TTUAInstructionHelper = type helper for TTUAInstruction
  public
    function Category: Byte; inline;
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
    SP: array of UInt8;
    Module: PTUAModule;
  public
    constructor Create(AParent: PTUAStackFrame; AReturnIP: UInt64; AModule: PTUAModule);
  end;

  TTUAPerformInstructionOperation = procedure (const AInstruction: TTUAInstruction;
    ASF: PTUAStackFrame) of object;

  { TTUAVirtualMachine }

  TTUAVirtualMachine = class
  private
    FMaxSFCount: UInt64;
  protected
    Registers: TTUARegisters;
    Modules: array of TTUAModule;
    Operations: array[0..2, UInt8] of TTUAPerformInstructionOperation;

    procedure InitOperations;
    function NewStackFrame(AParent: PTUAStackFrame; AReturnIP: UInt64;
      AModule: PTUAModule): PTUAStackFrame;
    procedure FreeStackFrame(var ASF: PTUAStackFrame);

    procedure PerformUNKNOWN(const AInstruction: TTUAInstruction; ASF: PTUAStackFrame);
    procedure PerformNOP(const AInstruction: TTUAInstruction; ASF: PTUAStackFrame);
  public
    constructor Create;
    destructor Destroy; override;

    function Compile(ASourceCode: TTUAString; out AInstructions: TTUAInstructions): Boolean;
    function Run(AInstructions: TTUAInstructions; ASF: PTUAStackFrame = nil): Boolean;

    property MaxSFCount: UInt64 read FMaxSFCount write FMaxSFCount;
  end;

implementation

const
  TUA_CATEGORY_MASK = %1100000000000000000000000000000000000000000000000000000000000000;
  TUA_OPCODE_MASK = %0011111111000000000000000000000000000000000000000000000000000000;

{ TTUAInstructionHelper }

function TTUAInstructionHelper.Category: Byte;
begin
  Result := (Self and TUA_CATEGORY_MASK) shr 62;
end;

function TTUAInstructionHelper.Opcode: UInt8;
begin
  Result := (Self and TUA_OPCODE_MASK) shr 54;
end;

function TTUAInstructionHelper.FirstRegisterType: TTUARegisterType;
begin

end;

function TTUAInstructionHelper.SecondRegisterType: TTUARegisterType;
begin

end;

function TTUAInstructionHelper.ThirdRegisterType: TTUARegisterType;
begin

end;

function TTUAInstructionHelper.C1Data: UInt64;
begin

end;

function TTUAInstructionHelper.C1Offset: UInt64;
begin

end;

function TTUAInstructionHelper.C2FirstOffset: UInt32;
begin

end;

function TTUAInstructionHelper.C2SecondOffset: UInt32;
begin

end;

function TTUAInstructionHelper.C3FirstOffset: UInt16;
begin

end;

function TTUAInstructionHelper.C3SecondOffset: UInt16;
begin

end;

function TTUAInstructionHelper.C3ThirdOffset: UInt16;
begin

end;

{ TTUAStackFrame }

constructor TTUAStackFrame.Create(AParent: PTUAStackFrame; AReturnIP: UInt64;
  AModule: PTUAModule);
begin
  PSF := AParent;
  RIP := AReturnIP;
  SP := nil;
  Module := AModule;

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

  Result^ := TTUAStackFrame.Create(AParent, AReturnIP, AModule);
end;

procedure TTUAVirtualMachine.FreeStackFrame(var ASF: PTUAStackFrame);
var
  sf, tmp: PTUAStackFrame;
begin
  sf := ASF;
  while Assigned(sf) do begin
    tmp := sf;
    sf := sf^.PSF;
    Dispose(tmp);
  end;
  ASF := nil;
end;

procedure TTUAVirtualMachine.PerformUNKNOWN(
  const AInstruction: TTUAInstruction; ASF: PTUAStackFrame);
begin
  //AModule.Registers.FLAGS.Fatal := True;
end;

procedure TTUAVirtualMachine.PerformNOP(const AInstruction: TTUAInstruction;
  ASF: PTUAStackFrame);
begin
  //
end;

constructor TTUAVirtualMachine.Create;
begin
  inherited Create;

  FMaxSFCount := High(Word);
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
begin
  Result := False;

  if not Assigned(ASF) then
    ASF := NewStackFrame(nil, Length(AInstructions), @Modules[0])
  else
    pip := Registers.IP;
  try
    while (pip < Length(AInstructions)) {and (Registers.FLAGS.IsFatal)} do
      Operations[AInstructions[pip].Category][AInstructions[pip].Opcode](AInstructions[pip], ASF);

    Result := True;
  finally
    Dispose(ASF);
    ASF := nil;
  end;
end;

end.

