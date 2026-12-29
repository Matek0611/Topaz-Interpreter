{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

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

interface

uses
  Classes, SysUtils, StrUtils, Math,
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
    RecordFloatMask: Byte;
    RecordHFAElementSize: Byte;
    RecordHFAElementCount: Byte;
  end;

  { TTopazExternalFunctionInfo }

  TTopazExternalFunctionInfo = packed record
  public
    Address: Pointer;
    Parameters: array of TTopazExternalFunctionParameter;
    Returns: array[0..5] of Pointer; // integer, SSE, and HFA return registers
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

  FLOATS_OFFSET = INTEGER_REGISTERS * SizeOf(PtrUInt);
  STACK_OFFSET = FLOATS_OFFSET + FLOAT_REGISTERS * SizeOf(Double);

implementation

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
    RecordCopies: array of TByteArray;
    IntegerUsage, FloatUsage: Byte;
    ArgumentUsage: Byte;
    StackBytes: SizeInt;
  public
    procedure Init;

    procedure PushStack(ASource: Pointer; ASize, AAlignment: SizeInt);
    procedure PushScalar(AValue: UInt64; ASize: SizeInt);

    procedure AddInteger(AValue: Int64; ASize: SizeInt = 8);
    procedure AddNatural(AValue: UInt64; ASize: SizeInt = 8);
    procedure AddFloat(AValue: Double);
    procedure AddSingle(AValue: Single);
    procedure AddRecord(AValue: Pointer; ASize: SizeInt;
      AFloatMask: Byte = 0; AHFAElementSize: Byte = 0;
      AHFAElementCount: Byte = 0);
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

procedure TTopazXRegisterCaptureManager.PushStack(ASource: Pointer; ASize,
  AAlignment: SizeInt);
begin
  {$if not (defined(Darwin) and defined(CPUAARCH64))}
  AAlignment := SizeOf(Pointer);
  {$endif}
  StackBytes := (StackBytes + AAlignment - 1) and not (AAlignment - 1);
  SetLength(Registers.Stack,
    (StackBytes + ASize + SizeOf(Pointer) - 1) div SizeOf(Pointer));
  Move(ASource^, (PByte(@Registers.Stack[0]) + StackBytes)^, ASize);
  Inc(StackBytes, ASize);
end;

procedure TTopazXRegisterCaptureManager.PushScalar(AValue: UInt64;
  ASize: SizeInt);
begin
  {$if not (defined(Darwin) and defined(CPUAARCH64))}
  ASize := SizeOf(AValue);
  {$endif}
  PushStack(@AValue, ASize, ASize);
end;

procedure TTopazXRegisterCaptureManager.AddInteger(AValue: Int64; ASize: SizeInt);
begin
  {$if defined(CPUX86_64) and defined(Windows)}
  if ArgumentUsage < INTEGER_REGISTERS then begin
    Registers.Integers[ArgumentUsage] := PtrUInt(AValue);
    Inc(ArgumentUsage);
  end else begin
    PushScalar(UInt64(AValue), ASize);
  end;
  {$else}
  if IntegerUsage < INTEGER_REGISTERS then begin
    Registers.Integers[IntegerUsage] := PtrUInt(AValue);
    Inc(IntegerUsage);
  end else begin
    PushScalar(UInt64(AValue), ASize);
  end;
  {$endif}
end;

procedure TTopazXRegisterCaptureManager.AddNatural(AValue: UInt64; ASize: SizeInt);
begin
  {$if defined(CPUX86_64) and defined(Windows)}
  if ArgumentUsage < INTEGER_REGISTERS then begin
    Registers.Integers[ArgumentUsage] := AValue;
    Inc(ArgumentUsage);
  end else begin
    PushScalar(AValue, ASize);
  end;
  {$else}
  if IntegerUsage < INTEGER_REGISTERS then begin
    Registers.Integers[IntegerUsage] := AValue;
    Inc(IntegerUsage);
  end else begin
    PushScalar(AValue, ASize);
  end;
  {$endif}
end;

procedure TTopazXRegisterCaptureManager.AddFloat(AValue: Double);
begin
  {$if defined(CPUX86_64) and defined(Windows)}
  if ArgumentUsage < FLOAT_REGISTERS then begin
    Registers.Floats[ArgumentUsage] := AValue;
    Inc(ArgumentUsage);
  end else begin
    PushStack(@AValue, SizeOf(AValue), SizeOf(AValue));
  end;
  {$else}
  if FloatUsage < FLOAT_REGISTERS then begin
    Registers.Floats[FloatUsage] := AValue;
    Inc(FloatUsage);
  end else begin
    PushStack(@AValue, SizeOf(AValue), SizeOf(AValue));
  end;
  {$endif}
end;

procedure TTopazXRegisterCaptureManager.AddSingle(AValue: Single);
var
  Bits: UInt32;
begin
  Move(AValue, Bits, SizeOf(Bits));
  {$if defined(CPUX86_64) and defined(Windows)}
  if ArgumentUsage < FLOAT_REGISTERS then begin
    PUInt64(@Registers.Floats[ArgumentUsage])^ := Bits;
    Inc(ArgumentUsage);
  end else begin
    PushScalar(Bits, SizeOf(Bits));
  end;
  {$else}
  if FloatUsage < FLOAT_REGISTERS then begin
    PUInt64(@Registers.Floats[FloatUsage])^ := Bits;
    Inc(FloatUsage);
  end else begin
    PushScalar(Bits, SizeOf(Bits));
  end;
  {$endif}
end;

procedure TTopazXRegisterCaptureManager.AddRecord(AValue: Pointer; ASize:
  SizeInt; AFloatMask, AHFAElementSize, AHFAElementCount: Byte);
var
  sv: PtrUInt = 0;
  Offset, ChunkSize, CopyIndex, IntegerCount, FloatCount, I: SizeInt;

  procedure AddRecordChunksToStack;
  begin
    Offset := 0;
    while Offset < ASize do begin
      sv := 0;
      ChunkSize := Min(SizeOf(sv), ASize - Offset);
      Move((PByte(AValue) + Offset)^, sv, ChunkSize);
      PushStack(@sv, SizeOf(sv), SizeOf(sv));
      Inc(Offset, ChunkSize);
    end;
  end;

  procedure AddIndirectRecord;
  begin
    SetLength(RecordCopies, Length(RecordCopies) + 1);
    CopyIndex := High(RecordCopies);
    SetLength(RecordCopies[CopyIndex], ASize);
    if ASize > 0 then
      Move(AValue^, RecordCopies[CopyIndex][0], ASize);
    if ASize > 0 then
      AddPointer(@RecordCopies[CopyIndex][0])
    else
      AddPointer(nil);
  end;

begin
  if ASize < 1 then
    exit;

  if not Assigned(AValue) then begin
    AddPointer(nil);
    exit;
  end;

  {$if defined(CPUX86_64) and defined(Windows)}
  if ASize in [1, 2, 4, 8] then begin
    Move(AValue^, sv, ASize);
    AddNatural(sv);
  end else
    AddIndirectRecord;
  {$elseif defined(CPUX86_64)}
  if ASize <= PTR_SIZE * 2 then begin
    IntegerCount := 0;
    FloatCount := 0;
    for Offset := 0 to (ASize - 1) div PTR_SIZE do
      if (AFloatMask and (1 shl Offset)) <> 0 then
        Inc(FloatCount)
      else
        Inc(IntegerCount);

    if (IntegerUsage + IntegerCount <= INTEGER_REGISTERS) and
       (FloatUsage + FloatCount <= FLOAT_REGISTERS) then begin
      Offset := 0;
      while Offset < ASize do begin
        sv := 0;
        ChunkSize := Min(SizeOf(sv), ASize - Offset);
        Move((PByte(AValue) + Offset)^, sv, ChunkSize);
        if (AFloatMask and (1 shl (Offset div PTR_SIZE))) <> 0 then begin
          Move(sv, Registers.Floats[FloatUsage], SizeOf(sv));
          Inc(FloatUsage);
        end else
          AddNatural(sv);
        Inc(Offset, ChunkSize);
      end;
    end else
      AddRecordChunksToStack;
  end else
    AddRecordChunksToStack;
  {$elseif defined(CPUAARCH64)}
  if (AHFAElementSize > 0) and (AHFAElementCount > 0) and
     (AHFAElementCount <= 4) then begin
    if FloatUsage + AHFAElementCount <= FLOAT_REGISTERS then
      for I := 0 to AHFAElementCount - 1 do begin
        sv := 0;
        Move((PByte(AValue) + I * AHFAElementSize)^, sv, AHFAElementSize);
        Move(sv, Registers.Floats[FloatUsage], SizeOf(sv));
        Inc(FloatUsage);
      end
    else begin
      FloatUsage := FLOAT_REGISTERS;
      {$if defined(Darwin)}
      PushStack(AValue, ASize, AHFAElementSize);
      {$else}
      AddRecordChunksToStack;
      {$endif}
    end;
  end else if ASize <= PTR_SIZE * 2 then begin
    if IntegerUsage + (ASize + PTR_SIZE - 1) div PTR_SIZE <= INTEGER_REGISTERS then begin
      Offset := 0;
      while Offset < ASize do begin
        sv := 0;
        ChunkSize := Min(SizeOf(sv), ASize - Offset);
        Move((PByte(AValue) + Offset)^, sv, ChunkSize);
        AddNatural(sv);
        Inc(Offset, ChunkSize);
      end;
    end else begin
      IntegerUsage := INTEGER_REGISTERS;
      AddRecordChunksToStack;
    end;
  end else
    AddIndirectRecord;
  {$else}
  if ASize <= PTR_SIZE then begin
    Move(AValue^, sv, ASize);
    AddNatural(sv);
  end else
    AddIndirectRecord;
  {$endif}
end;

procedure TTopazXRegisterCaptureManager.AddPointer(AValue: Pointer);
begin
  AddNatural(PtrUInt(AValue));
end;

procedure TTopazXRegisterCaptureManager.AddValueOnStack(AValue: Pointer; ASize:
  SizeInt; AKind: TTopazObjectKind; AFlags: UInt64);
var
  Item: Pointer;
begin
  case AKind of
    okNone..okPointer, okAnsiString..okPWideChar, okRecord..High(TTopazObjectKind):
      Item := AValue;
    okRange:
      case (AFlags and 30) of
        tefpIntegerRange:
          Item := Pointer(PInt64(AValue)^);
        tefpFloatRange:
          Item := Pointer(PDouble(AValue)^);
        tefpCharRange:
          Item := Pointer(PUInt16(AValue)^);
        else Item := AValue;
      end;
    else case ASize of
      1: Item := Pointer(UInt8(AValue^));
      2: Item := Pointer(UInt16(AValue^));
      4: Item := Pointer(UInt32(AValue^));
      8: Item := Pointer(UInt64(AValue^));
      else Item := AValue;
    end;
  end;
  PushStack(@Item, SizeOf(Item), SizeOf(Item));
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

{$if defined(CPUX86_64)}

procedure PerformNativeExternalCall(
  AAddress: Pointer;
  constref ARegisters: TTopazXCapturedRegisters;
  AResult: Pointer
); assembler; nostackframe;
asm
  // setup sf
  push rbp
  mov  rbp, rsp
  push rbx
  push r12
  push r13

  // copy data
  {$ifdef Windows}
  mov r11, rcx // address
  mov r12, r8  // result ptr
  mov r13, rdx // registers
  {$else}
  mov r11, rdi // address
  mov r12, rdx // result ptr
  mov r13, rsi // registers
  {$endif}

  mov rax, QWORD PTR [r13 + STACK_OFFSET] // stack size
  mov rbx, QWORD PTR [r13 + STACK_OFFSET + PTR_SIZE] // stack ptr

  // setup stack
  sub rsp, 8
  lea rbx, [rbx + rax * 8 - 8]
  jmp @setup_stack

  @add_stack_element:
    push qword ptr [rbx]
    dec rax
    sub rbx, PTR_SIZE

  @setup_stack:
    or rax, rax
    jnz @add_stack_element

  // setup integers
  {$ifdef Windows}
  mov rcx, QWORD PTR [r13 + 0]
  mov rdx, QWORD PTR [r13 + 8]
  mov r8, QWORD PTR [r13 + 16]
  mov r9, QWORD PTR [r13 + 24]
  {$else}
  mov rdi, QWORD PTR [r13 + 0]
  mov rsi, QWORD PTR [r13 + 8]
  mov rdx, QWORD PTR [r13 + 16]
  mov rcx, QWORD PTR [r13 + 24]
  mov r8, QWORD PTR [r13 + 32]
  mov r9, QWORD PTR [r13 + 40]
  {$endif}

  // setup floats
  movsd xmm0, QWORD PTR [r13 + FLOATS_OFFSET]
  movsd xmm1, QWORD PTR [r13 + FLOATS_OFFSET + PTR_SIZE]
  movsd xmm2, QWORD PTR [r13 + FLOATS_OFFSET + PTR_SIZE * 2]
  movsd xmm3, QWORD PTR [r13 + FLOATS_OFFSET + PTR_SIZE * 3]
  {$ifndef Windows}
  movsd xmm4, QWORD PTR [r13 + FLOATS_OFFSET + PTR_SIZE * 4]
  movsd xmm5, QWORD PTR [r13 + FLOATS_OFFSET + PTR_SIZE * 5]
  movsd xmm6, QWORD PTR [r13 + FLOATS_OFFSET + PTR_SIZE * 6]
  movsd xmm7, QWORD PTR [r13 + FLOATS_OFFSET + PTR_SIZE * 7]
  {$endif}

  // perform call
  {$ifdef Windows}
  sub rsp, 32
  {$endif}
  call r11

  // store result
  mov QWORD PTR [r12], rax
  movsd QWORD PTR [r12 + 8], xmm0
  mov QWORD PTR [r12 + 16], rdx
  movsd QWORD PTR [r12 + 24], xmm1

  // finish sf
  lea  rsp, [rbp - 24]
  pop  r13
  pop  r12
  pop  rbx
  pop  rbp
  ret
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
  stp x19, x20, [sp, #-16]!
  stp x21, x22, [sp, #-16]!
  stp x23, x24, [sp, #-16]!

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
  str x1, [x20, #16]
  str d1, [x20, #24]
  str d2, [x20, #32]
  str d3, [x20, #40]

  // restore stack
  add sp, sp, x23

  // finish sf
  ldp x23, x24, [sp], #16
  ldp x21, x22, [sp], #16
  ldp x19, x20, [sp], #16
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
          cmanager.AddNatural(PUInt8(AInfo.Parameters[i].Value)^,
            AInfo.Parameters[i].Size);
        okWord, okWideChar:
          cmanager.AddNatural(PUInt16(AInfo.Parameters[i].Value)^,
            AInfo.Parameters[i].Size);
        okLongWord:
          cmanager.AddNatural(PUInt32(AInfo.Parameters[i].Value)^,
            AInfo.Parameters[i].Size);
        okQWord:
          cmanager.AddNatural(PUInt64(AInfo.Parameters[i].Value)^,
            AInfo.Parameters[i].Size);
        okShortInt:
          cmanager.AddInteger(PInt8(AInfo.Parameters[i].Value)^,
            AInfo.Parameters[i].Size);
        okSmallInt:
          cmanager.AddInteger(PInt16(AInfo.Parameters[i].Value)^,
            AInfo.Parameters[i].Size);
        okLongInt:
          cmanager.AddInteger(PInt32(AInfo.Parameters[i].Value)^,
            AInfo.Parameters[i].Size);
        okInt64, okEnum:
          cmanager.AddInteger(PInt64(AInfo.Parameters[i].Value)^,
            AInfo.Parameters[i].Size);
        okSingle:
          {$if not (defined(Darwin) and defined(CPUAARCH64))}
          if i >= AInfo.VariadicStart then
            cmanager.AddNatural(TSingleRec(PSingle(AInfo.Parameters[i].Value)^).Data)
          else
          {$endif}
          cmanager.AddSingle(PSingle(AInfo.Parameters[i].Value)^);
        okDouble:
          {$if not (defined(Darwin) and defined(CPUAARCH64))}
          if i >= AInfo.VariadicStart then
            cmanager.AddNatural(TDoubleRec(PDouble(AInfo.Parameters[i].Value)^).Data)
          else
          {$endif}
          cmanager.AddFloat(PDouble(AInfo.Parameters[i].Value)^);
        okCurrency:
          {$if not (defined(Darwin) and defined(CPUAARCH64))}
          if i >= AInfo.VariadicStart then
            cmanager.AddNatural(TDoubleRec(Double(PCurrency(AInfo.Parameters[i].Value)^)).Data)
          else
          {$endif}
          cmanager.AddFloat(PCurrency(AInfo.Parameters[i].Value)^);
        okRecord, okUnion:
          cmanager.AddRecord(AInfo.Parameters[i].Value,
            AInfo.Parameters[i].Size, AInfo.Parameters[i].RecordFloatMask,
            AInfo.Parameters[i].RecordHFAElementSize,
            AInfo.Parameters[i].RecordHFAElementCount);
        okRange:
          case (AInfo.Parameters[i].Flags and 30) of
            tefpIntegerRange:
              cmanager.AddInteger(PInt64(AInfo.Parameters[i].Value)^,
            AInfo.Parameters[i].Size);
            tefpFloatRange:
              {$if not (defined(Darwin) and defined(CPUAARCH64))}
              if i >= AInfo.VariadicStart then
                cmanager.AddNatural(TDoubleRec(PDouble(AInfo.Parameters[i].Value)^).Data)
              else
              {$endif}
              cmanager.AddFloat(PDouble(AInfo.Parameters[i].Value)^);
            tefpCharRange:
              cmanager.AddNatural(PUInt16(AInfo.Parameters[i].Value)^,
            AInfo.Parameters[i].Size);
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
            if Assigned(AInfo.Parameters[i].Value) then
              FreeMem(AInfo.Parameters[i].Value);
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
