unit Topaz.ExternalCalls;

{$mode objfpc}{$H+}
{$asmmode intel}

interface

uses
  Classes, SysUtils;

type

  TTopazExternalCallingConvention = (eccRegister = 0, eccPascal, eccCdecl,
    eccStdCall, eccSafeCall); // for the future x86 support

  TTopazExternalCallRegisters = packed record
  {$IFDEF WINDOWS}
    ASM_RCX, ASM_RDX: PtrUInt;
    ASM_R8, ASM_R9: PtrUInt;
    ASM_XMM1, ASM_XMM2, ASM_XMM3: Double;
    Stack: Pointer;
    StackSize: PtrUInt;
    SingleBits: LongInt;
  {$ELSE}
    ASM_RDI, ASM_RSI, ASM_RDX, ASM_RCX: PtrUInt;
    ASM_R8, ASM_R9: PtrUInt;
    ASM_XMM1, ASM_XMM2, ASM_XMM3, ASM_XMM4, ASM_XMM5, ASM_XMM6, ASM_XMM7: Double;
    SingleBits: LongInt;
  {$ENDIF}
  end;

implementation

end.

