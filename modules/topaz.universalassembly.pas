{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz universal assembly language for the interpreter
}

unit Topaz.UniversalAssembly;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}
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

  TTUAOpcode = (
    // 0. category
    opNop, opRet, opMem, opPush, opPop,
    // 1. category
    opMov, opInc, opDec, opNot, opNeg, opSgn,
    // 2. category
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
    procedure ;
  end;

  TTUAInstruction = UInt64;
  TTUAInstructions = array of TTUAInstruction;

  TTUAString = UnicodeString;

  { TTUAModule }

  TTUAModule = packed record
  public
    Name: TTUAString;

  end;

  { TTUAVirtualMachine }

  TTUAVirtualMachine = class
  public
    constructor Create;
    destructor Destroy; override;

    function Compile(ASourceCode: TTUAString): Boolean;
    function Run();
  end;

implementation

end.

