unit Topaz.ExternalCalls;

{$mode objfpc}{$H+}
{$asmmode intel}
{$macro on}

// currently for Windows x64 only

interface

uses
  Classes, SysUtils, Topaz.Interpreter;

const
  PTR_SIZE = SizeOf(Pointer);

type

  TTopazExternalCallingConvention = (eccRegister = 0, eccPascal, eccCdecl,
    eccStdCall, eccSafeCall);

{$ifdef CPUX86_64}

  TTopazExternalCallRegisters = packed record
  {$ifdef WINDOWS}
    ASM_RCX,
    ASM_RDX: PtrUInt;
    ASM_R8,
    ASM_R9: PtrUInt;
    ASM_XMM1,
    ASM_XMM2,
    ASM_XMM3: Double;
    Stack: Pointer;
    StackSize: PtrUInt;
    SingleBits: LongInt;
  {$else}
    ASM_RDI,
    ASM_RSI,
    ASM_RDX,
    ASM_RCX: PtrUInt;
    ASM_R8,
    ASM_R9: PtrUInt;
    ASM_XMM1,
    ASM_XMM2,
    ASM_XMM3,
    ASM_XMM4,
    ASM_XMM5,
    ASM_XMM6,
    ASM_XMM7: Double;
    SingleBits: LongInt;
  {$endif}
  end;

const // reg offsets (+)
  {$ifdef WINDOWS}
    D_RCX = PTR_SIZE * 0;
    D_RDX = PTR_SIZE * 1;
    D_R8 = PTR_SIZE * 2;
    D_R9 = PTR_SIZE * 3;
    D_XMM1 = PTR_SIZE * 4;
    D_XMM2 = PTR_SIZE * 5;
    D_XMM3 = PTR_SIZE * 6;
    D_STACK = PTR_SIZE * 7;
    D_STACK_SIZE = PTR_SIZE * 8;
    D_SINGLE_BITS = PTR_SIZE * 9;
  {$else}
    D_RDI = 0;
    //...
  {$endif}

{$else}
  //x86
{$endif}

  function CallExternalFunction(const AAddress: Pointer;
    const AParams: TTopazObjectArray; out AResult: TTopazObject;
    const ACallingConvention: TTopazExternalCallingConvention = eccRegister): Boolean;

implementation

{$ifdef CPUX86_64}

{$ifdef WINDOWS}

const // arg offsets (-)
  ARG_ADDR = PTR_SIZE * 1; // AAddress
  ARG_RAX = PTR_SIZE * 2; // ASM_RAX
  ARG_XMM0 = PTR_SIZE * 3; // ASM_XMM0
  ARG_REG = PTR_SIZE * 4; // ARegisters

procedure ExternalX64Call(const AAddress: Pointer;
  out ASM_RAX: PtrUInt; var ASM_XMM0: Double;
  var ARegisters: TTopazExternalCallRegisters); assembler; nostackframe;
asm
  // frame base pointer
  PUSH RBP
  MOV RBP, RSP

  // parameters (AAddress, ASM_RAX, ASM_XMM0, ARegisters)
  PUSH RCX
  PUSH RDX
  PUSH R8
  PUSH R9

  MOV RAX, [RBP-ARG_REG]
  MOV RDX, [RAX+D_STACK]
  MOV RCX, [RAX+D_STACK_SIZE]

  JMP @setupstack // stack setup

  @stackelement:
    PUSH QWORD PTR [RDX]
    DEC RCX
    SUB RDX, PTR_SIZE

  @setupstack:
    OR RCX, RCX
    JNZ @stackelement

  // reg copy
  MOV RCX, [RAX+D_SINGLE_BITS]

  // xmm1
  BT RCX, 1
  JNC @rc1
    CVTSD2SS XMM1, [RAX+D_XMM1]
    JMP @rc1e
  @rc1:
    MOVSD XMM1, [RAX+D_XMM1]
  @rc1e: // done

  // xmm2
  BT RCX, 2
  JNC @rc2
    CVTSD2SS XMM2, [RAX+D_XMM2]
    JMP @rc2e
  @rc2:
    MOVSD XMM2, [RAX+D_XMM2]
  @rc2e: // done

  // xmm3
  BT RCX, 3
  JNC @rc3
    CVTSD2SS XMM3, [RAX+D_XMM3]
    JMP @rc3e
  @rc3:
    MOVSD XMM3, [RAX+D_XMM3]
  @rc3e: // done

  // xmm0
  BT RCX, 0
  JNC @rc0
    MOV RDX, [RBP-ARG_XMM0]
    CVTSD2SS XMM0, [RDX]
    JMP @rc0e
  @rc0:
    MOV RDX, [RBP-ARG_XMM0]
    MOVSD XMM0, [RDX]
  @rc0e: // done

  // rest
  MOV RCX, [RAX+D_RCX]
  MOV RDX, [RAX+D_RDX]
  MOV R8, [RAX+D_R8]
  MOV R9, [RAX+D_R9]
  MOV RAX, [RBP-ARG_ADDR]

  // call
  SUB RSP, 32
  CALL RAX
  ADD RSP, 32

  // result copy
  MOV RDX, [RBP-ARG_RAX]
  MOV [RDX], RAX
  MOV RAX, [RBP-ARG_REG]

  BT [RAX+D_SINGLE_BITS], 8
  JNC @rcs
    CVTSS2SD XMM1, XMM0
    MOV RDX, [RBP-ARG_XMM0]
    MOVSD QWORD PTR [RDX], XMM1
    JMP @rcse
  @rcs:
    MOV RDX, [RBP-ARG_XMM0]
    MOVSD QWORD PTR [RDX], XMM0
  @rcse: // done

  LEAVE
  RET
end;

{$endif}

function CallExternalFunction(const AAddress: Pointer;
  const AParams: TTopazObjectArray; out AResult: TTopazObject;
  const ACallingConvention: TTopazExternalCallingConvention): Boolean;
begin
  Result := false;


end;

{$else}

function CallExternalFunction(const AAddress: Pointer;
  const AParams: TTopazObjectArray; out AResult: TTopazObject;
  const ACallingConvention: TTopazExternalCallingConvention): Boolean;
begin
  Result := false;
end;

{$endif}

end.

