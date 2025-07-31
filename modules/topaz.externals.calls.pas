{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Inbuilt DLL Function Call Feature

  * Currently for Windows/Linux/macOS x64/ARM64.
}

unit Topaz.Externals.Calls;

{$mode delphi}{$H+}
{$ifdef CPUX86_64}
  {$asmmode intel}
{$endif}
{$macro on}
{$warnings off}
{$warn 4055 off : Conversion between ordinals and pointers is not portable}

interface

uses
  Classes, SysUtils, StrUtils,
  Topaz.SourceUtils, Topaz.ErrorCodes;

const

  { External Function Flags }

  tefpNone = 0;
  tefpFree = 1;
  tefpIntegerRange = 2;
  tefpFloatRange = 4;
  tefpCharRange = 8;
  tefpStringRange = 16;
  tefpByRef = 32;

type

  TTopazExternalCallingConvention = (eccRegister = 0, eccPascal, eccCdecl,
    eccStdCall, eccSafeCall);

  { TTopazExternalFunctionParameter }

  TTopazExternalFunctionParameter = packed record
  public
    Value: Pointer;
    Kind: TTopazObjectKind;
    Flags: UInt64;
    Size: SizeInt;
  end;

  { TTopazExternalFunctionInfo }

  TTopazExternalFunctionInfo = packed record
  public
    Address: Pointer;
    Parameters: array of TTopazExternalFunctionParameter;
    Returns: array[0..1] of Pointer; // 0 - integer, 1 - double
    CallingConvention: TTopazExternalCallingConvention;
    VariadicStart: SizeInt;
  end;

  { TTopazExternalFunctionCallResult }

  TTopazExternalFunctionCallResult = record
  public
    Success: Boolean;
    ExceptionCode: PtrInt;
    ExceptionDetails: UnicodeString;
  end;

  function CallExternalFunction(constref AInfo: TTopazExternalFunctionInfo): TTopazExternalFunctionCallResult;

implementation

const
  PTR_SIZE = SizeOf(Pointer);

  INTEGER_REGISTERS =
    {$ifdef CPUX86_64}
      {$ifdef Windows}4{$else}6{$endif}
    {$else AArch64}
      8
    {$endif};
  FLOAT_REGISTERS =
    {$ifdef CPUX86_64}
      {$ifdef Windows}4{$else}8{$endif}
    {$else AArch64}
      8
    {$endif};

type

  { TTopazXCapturedRegisters }

  TTopazXCapturedRegisters = packed record
  public
    Integers: array[0..INTEGER_REGISTERS-1] of PtrUInt;
    Floats: array[0..FLOAT_REGISTERS-1] of Double;
    StackSize: PtrInt;
    Stack: array of Pointer;
  end;

  { TTopazXRegisterCaptureManager }

  TTopazXRegisterCaptureManager = packed record
  public
    Registers: TTopazXCapturedRegisters;
    IntegerUsage, FloatUsage: Byte;
  public
    procedure Init;

    procedure AddInteger(AValue: Int64);
    procedure AddNatural(AValue: UInt64);
    procedure AddFloat(AValue: Double);
    procedure AddRecord(AValue: TByteArray; ASize: SizeInt);
    procedure AddPointer(AValue: Pointer);
    procedure AddValueOnStack(AValue: Pointer; ASize: SizeInt;
      AKind: TTopazObjectKind; AFlags: UInt64);

    procedure AlignStack;
    procedure UpdateStackSize;
  end;

  { TTopazXRegisterCaptureManager }

procedure TTopazXRegisterCaptureManager.Init;
begin
  FillChar(Self, SizeOf(Self), 0);
end;

procedure TTopazXRegisterCaptureManager.AddInteger(AValue: Int64);
begin
  if IntegerUsage < INTEGER_REGISTERS then begin
    Registers.Integers[IntegerUsage] := AValue;
    Inc(IntegerUsage);
  end else begin
    SetLength(Registers.Stack, Length(Registers.Stack) + 1);
    PInt64(@Registers.Stack[High(Registers.Stack)])^ := AValue;
  end;
end;

procedure TTopazXRegisterCaptureManager.AddNatural(AValue: UInt64);
begin
  if IntegerUsage < INTEGER_REGISTERS then begin
    Registers.Integers[IntegerUsage] := AValue;
    Inc(IntegerUsage);
  end else begin
    SetLength(Registers.Stack, Length(Registers.Stack) + 1);
    PUInt64(@Registers.Stack[High(Registers.Stack)])^ := AValue;
  end;
end;

procedure TTopazXRegisterCaptureManager.AddFloat(AValue: Double);
begin
  if FloatUsage < FLOAT_REGISTERS then begin
    Registers.Floats[FloatUsage] := AValue;
    Inc(FloatUsage);
  end else begin
    SetLength(Registers.Stack, Length(Registers.Stack) + 1);
    PDouble(@Registers.Stack[High(Registers.Stack)])^ := AValue;
  end;
end;

procedure TTopazXRegisterCaptureManager.AddRecord(AValue: TByteArray; ASize:
  SizeInt);
var
  sv: PtrUInt = 0;
begin
  if ASize < PTR_SIZE then begin
    Move(AValue[0], sv, ASize);
    AddNatural(sv);
  end else if Length(AValue) > 0 then
    AddPointer(@AValue[0])
  else
    AddPointer(nil);
end;

procedure TTopazXRegisterCaptureManager.AddPointer(AValue: Pointer);
begin
  AddNatural(PtrUInt(AValue));
end;

procedure TTopazXRegisterCaptureManager.AddValueOnStack(AValue: Pointer; ASize:
  SizeInt; AKind: TTopazObjectKind; AFlags: UInt64);
begin
  SetLength(Registers.Stack, Length(Registers.Stack) + 1);

  case AKind of
    okNone..okPointer, okAnsiString..okPWideChar, okRecord..High(TTopazObjectKind):
      Registers.Stack[High(Registers.Stack)] := AValue;
    okRange:
      case (AFlags and 30) of
        tefpIntegerRange:
          Registers.Stack[High(Registers.Stack)] := Pointer(PInt64(AValue)^);
        tefpFloatRange:
          Registers.Stack[High(Registers.Stack)] := Pointer(PDouble(AValue)^);
        tefpCharRange:
          Registers.Stack[High(Registers.Stack)] := Pointer(PUInt16(AValue)^);
        else Registers.Stack[High(Registers.Stack)] := AValue;
      end;
    else case ASize of
      1: Registers.Stack[High(Registers.Stack)] := Pointer(UInt8(AValue^));
      2: Registers.Stack[High(Registers.Stack)] := Pointer(UInt16(AValue^));
      4: Registers.Stack[High(Registers.Stack)] := Pointer(UInt32(AValue^));
      8: Registers.Stack[High(Registers.Stack)] := Pointer(UInt64(AValue^));
      else Registers.Stack[High(Registers.Stack)] := AValue;
    end;
  end;
end;

procedure TTopazXRegisterCaptureManager.AlignStack;
begin
  if Length(Registers.Stack) mod 2 <> 0 then
    SetLength(Registers.Stack, Length(Registers.Stack) + 1);

  UpdateStackSize;
end;

procedure TTopazXRegisterCaptureManager.UpdateStackSize;
begin
  Registers.StackSize := Length(Registers.Stack);
end;

//function CreateExternalCallback(ACallback: TTopazXObject;
//  AVM: TTopazXVirtualMachine): Pointer;
//begin
//
//end;


{$ifdef CPUX86_64}

type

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

{$ifdef WINDOWS}

const
  // reg offsets (+)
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

  // arg offsets (-)
  ARG_ADDR = PTR_SIZE * 1; // AAddress
  ARG_RAX = PTR_SIZE * 2; // ASM_RAX
  ARG_XMM0 = PTR_SIZE * 3; // ASM_XMM0
  ARG_REG = PTR_SIZE * 4; // ARegisters

procedure ExternalX64Call(const AAddress: Pointer;
  out ASM_RAX: PtrUInt; var ASM_XMM0: Double;
  var ARegisters: TTopazExternalCallRegisters); assembler; nostackframe;
asm
  // frame base pointer
  push rbp
  mov rbp, rsp

  // parameters (AAddress, ASM_RAX, ASM_XMM0, ARegisters)
  push rcx
  push rdx
  push r8
  push r9

  mov rax, [rbp - ARG_REG]
  mov rdx, [rax + D_STACK]
  mov rcx, [rax + D_STACK_SIZE]

  // stack setup
  jmp @setupstack

  @stackelement:
    push qword ptr [rdx]
    dec rcx
    sub rdx, PTR_SIZE

  @setupstack:
    or rcx, rcx
    jnz @stackelement

  // reg copy
  mov rcx, [rax + D_SINGLE_BITS]

  // xmm1
  bt rcx, 1
  jnc @rc1
    cvtsd2ss xmm1, [rax + D_XMM1]
    jmp @rc1e
  @rc1:
    movsd xmm1, [rax + D_XMM1]
  @rc1e: // done

  // xmm2
  bt rcx, 2
  jnc @rc2
    cvtsd2ss xmm2, [rax + D_XMM2]
    jmp @rc2e
  @rc2:
    movsd xmm2, [rax + D_XMM2]
  @rc2e: // done

  // xmm3
  bt rcx, 3
  jnc @rc3
    cvtsd2ss xmm3, [rax + D_XMM3]
    jmp @rc3e
  @rc3:
    movsd xmm3, [rax + D_XMM3]
  @rc3e: // done

  // xmm0
  bt rcx, 0
  jnc @rc0
    mov rdx, [rbp - ARG_XMM0]
    cvtsd2ss xmm0, [rdx]
    jmp @rc0e
  @rc0:
    mov rdx, [rbp - ARG_XMM0]
    movsd xmm0, [rdx]
  @rc0e: // done

  // rest
  mov rcx, [rax + D_RCX]
  mov rdx, [rax + D_RDX]
  mov r8, [rax + D_R8]
  mov r9, [rax + D_R9]
  mov rax, [rbp - ARG_ADDR]

  // call
  sub rsp, 32
  call rax
  add rsp, 32

  // result copy
  mov rdx, [rbp - ARG_RAX]
  mov [rdx], rax
  mov rax, [rbp - ARG_REG]

  bt [rax + D_SINGLE_BITS], PTR_SIZE
  jnc @rcs
    cvtss2sd xmm1, xmm0
    mov rdx, [rbp - ARG_XMM0]
    movsd qword ptr [rdx], xmm1
    jmp @rcse
  @rcs:
    mov rdx, [rbp - ARG_XMM0]
    movsd qword ptr [rdx], xmm0
  @rcse: // done

  leave
  ret
end;
{$else}

const
  // reg offsets
  D_RDI = PTR_SIZE * 0;
  D_RSI = PTR_SIZE * 1;
  D_RDX = PTR_SIZE * 2;
  D_RCX = PTR_SIZE * 3;
  D_R8 = PTR_SIZE * 4;
  D_R9 = PTR_SIZE * 5;
  D_XMM1 = PTR_SIZE * 6;
  D_XMM2 = PTR_SIZE * 7;
  D_XMM3 = PTR_SIZE * 8;
  D_XMM4 = PTR_SIZE * 9;
  D_XMM5 = PTR_SIZE * 10;
  D_XMM6 = PTR_SIZE * 11;
  D_XMM7 = PTR_SIZE * 12;
  D_SINGLE_BITS = PTR_SIZE * 13;



{$endif}{$endif}



{$if defined(CPUX86_64)}

procedure PerformNativeExternalCall(
  AAddress: Pointer;
  constref ARegisters: TTopazXCapturedRegisters;
  AResult: Pointer
); assembler; nostackframe;
asm

end;

{$elseif defined(CPUAARCH64)}

procedure PerformNativeExternalCall(
  AAddress: Pointer;
  constref ARegisters: TTopazXCapturedRegisters;
  AResult: Pointer
); assembler; nostackframe;
label
  copy_stack_item_loop, finish_stack_setup;
asm
  // setup sf
  stp x29, x30, [sp, #-16]!
  mov x29, sp

  // copy data
  mov x9, x0   // address
  mov x19, x1  // registers
  mov x20, x2  // result ptr
  ldr x21, [x19, #128] // stack size
  ldr x22, [x19, #136] // stack ptr

  // setup stack
  mov x14, x21
  lsl x14, x14, #3
  add x14, x14, #15
  and x14, x14, #~15
  sub sp, sp, x14
  mov x23, x14

  cbz x21, finish_stack_setup

  mov x0, x21
  mov x1, x22
  mov x3, xzr

  copy_stack_item_loop:
    ldr x2, [x1], #8
    str x2, [sp, x3]
    add x3, x3, #8
    subs x0, x0, #1
    cbnz x0, copy_stack_item_loop

  finish_stack_setup:

  // setup integers
  ldr x0, [x19, #0]
  ldr x1, [x19, #8]
  ldr x2, [x19, #16]
  ldr x3, [x19, #24]
  ldr x4, [x19, #32]
  ldr x5, [x19, #40]
  ldr x6, [x19, #48]
  ldr x7, [x19, #56]

  // setup floats
  ldr d0, [x19, #64]
  ldr d1, [x19, #72]
  ldr d2, [x19, #80]
  ldr d3, [x19, #88]
  ldr d4, [x19, #96]
  ldr d5, [x19, #104]
  ldr d6, [x19, #112]
  ldr d7, [x19, #120]

  // perform call
  blr x9

  // store result
  str x0, [x20]
  str d0, [x20, #8]

  // restore stack
  add sp, sp, x23

  // finish sf
  ldp x29, x30, [sp], #16
  ret
end;

{$else}

procedure PerformNativeExternalCall(
  AAddress: Pointer;
  constref ARegisters: TTopazXCapturedRegisters;
  var AResult: Pointer;
  const ACC: TTopazExternalCallingConvention = eccRegister
);
begin
  raise ETopazRuntimeError.Create(recInvalidOperation, []);
end;

{$endif}

function CallExternalFunction(constref AInfo: TTopazExternalFunctionInfo):
  TTopazExternalFunctionCallResult;
var
  cmanager: TTopazXRegisterCaptureManager;
  i: SizeInt;
begin
  Result.Success := False;
  Result.ExceptionCode := 0;
  Result.ExceptionDetails := '';

  try
    cmanager.Init;

    for i := Low(AInfo.Parameters) to High(AInfo.Parameters) do begin
      {$if defined(Darwin) and defined(CPUAARCH64)}
      if i >= AInfo.VariadicStart then
        cmanager.AddValueOnStack(
          AInfo.Parameters[i].Value,
          AInfo.Parameters[i].Size,
          AInfo.Parameters[i].Kind,
          AInfo.Parameters[i].Flags
        )
      else
      {$endif}
      if (AInfo.Parameters[i].Flags and tefpByRef) <> 0 then
        cmanager.AddPointer(AInfo.Parameters[i].Value)
      else case AInfo.Parameters[i].Kind of
        okByte, okChar, okBoolean:
          cmanager.AddNatural(PUInt8(AInfo.Parameters[i].Value)^);
        okWord, okWideChar:
          cmanager.AddNatural(PUInt16(AInfo.Parameters[i].Value)^);
        okLongWord:
          cmanager.AddNatural(PUInt32(AInfo.Parameters[i].Value)^);
        okQWord:
          cmanager.AddNatural(PUInt64(AInfo.Parameters[i].Value)^);
        okShortInt:
          cmanager.AddInteger(PInt8(AInfo.Parameters[i].Value)^);
        okSmallInt:
          cmanager.AddInteger(PInt16(AInfo.Parameters[i].Value)^);
        okLongInt:
          cmanager.AddInteger(PInt32(AInfo.Parameters[i].Value)^);
        okInt64, okEnum:
          cmanager.AddInteger(PInt64(AInfo.Parameters[i].Value)^);
        okSingle:
          cmanager.AddFloat(PSingle(AInfo.Parameters[i].Value)^);
        okDouble:
          cmanager.AddFloat(PDouble(AInfo.Parameters[i].Value)^);
        okCurrency:
          cmanager.AddFloat(PCurrency(AInfo.Parameters[i].Value)^);
        okRecord, okUnion:
          cmanager.AddRecord(AInfo.Parameters[i].Value, AInfo.Parameters[i].Size);
        okRange:
          case (AInfo.Parameters[i].Flags and 30) of
            tefpIntegerRange:
              cmanager.AddInteger(PInt64(AInfo.Parameters[i].Value)^);
            tefpFloatRange:
              cmanager.AddFloat(PDouble(AInfo.Parameters[i].Value)^);
            tefpCharRange:
              cmanager.AddNatural(PUInt16(AInfo.Parameters[i].Value)^);
            else cmanager.AddPointer(AInfo.Parameters[i].Value);
          end;

        else cmanager.AddPointer(AInfo.Parameters[i].Value);
      end;
    end;

    cmanager.AlignStack;

    try
      PerformNativeExternalCall(
        AInfo.Address,
        cmanager.Registers,
        @AInfo.Returns[0]
        {$ifdef CPU32}, AInfo.CallingConvention{$endif}
      );
      Result.Success := true;
    finally
      for i := Low(AInfo.Parameters) to High(AInfo.Parameters) do
        if (AInfo.Parameters[i].Flags and tefpFree) <> 0 then
        case AInfo.Parameters[i].Kind of
          okPChar:
            StrDispose(PChar(AInfo.Parameters[i].Value));
          okPWideChar:
            StrDispose(PWideChar(AInfo.Parameters[i].Value));
          okArray:
            ; // todo
          else Finalize(AInfo.Parameters[i].Value);
        end;
    end;
  except
    on E: TObject do begin
      Result.Success := false;
      Result.ExceptionCode := GetLastOSError;
      Result.ExceptionDetails := E.ToString;
    end;
  end;
end;

end.

