{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Inbuilt DLL Function Call Feature

  * Currently only for Windows x64.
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
  Classes, SysUtils,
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
    Value: TByteArray;
    Kind: TTopazObjectKind;
    Flags: UInt64;
    Length: SizeInt;
  end;

  { TTopazExternalFunctionInfo }

  TTopazExternalFunctionInfo = packed record
  public
    Address: Pointer;
    Parameters: array of TTopazExternalFunctionParameter;
    Returns: array[0..1] of Pointer; // 0 - integer, 1 - double
    CallingConvention: TTopazExternalCallingConvention;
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
    Stack: array of Pointer;
    StackSize: PtrInt;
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
  end else
    AddPointer(@AValue[0]);
end;

procedure TTopazXRegisterCaptureManager.AddPointer(AValue: Pointer);
begin
  AddNatural(PtrUInt(AValue));
end;

procedure TTopazXRegisterCaptureManager.AlignStack;
begin
  if Length(Registers.Stack) mod 16 <> 0 then
    SetLength(Registers.Stack, Length(Registers.Stack) + 16 - Length(Registers.Stack) mod 16);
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

//function WinCallExternalFunction(const AAddress: Pointer;
//  const AParams: TTopazObjectArray; const AParamsRefState: array of Boolean;
//  out AResult: TTopazObject; out AError: TTopazSourceString;
//  const AResultKind: TTopazObjectKind; const AResultRangeKind: TTopazNativeRangeValueType;
//  const ACallingConvention: TTopazExternalCallingConvention): Boolean;
//var
//  ASM_REG: TTopazExternalCallRegisters;
//  ASM_REG_SIZE: Byte = 0;
//  ASM_RAX: PtrUInt = 0;
//  ASM_XMM0: Double = 0;
//  ASM_STACK: array of Byte;
//  ASM_STACK_PTR: Pointer = nil;
//
//  procedure AddPointerToRegistry(const AValue: PtrUInt);
//  var
//    ptr: Pointer = nil;
//  begin
//    case ASM_REG_SIZE of
//      0: ASM_REG.ASM_RCX := AValue;
//      1: ASM_REG.ASM_RDX := AValue;
//      2: ASM_REG.ASM_R8 := AValue;
//      3: ASM_REG.ASM_R9 := AValue;
//      else begin
//        SetLength(ASM_STACK, Length(ASM_STACK)+PTR_SIZE);
//        ptr := @ASM_STACK[Length(ASM_STACK)-PTR_SIZE];
//        PtrUInt(ptr^) := AValue;
//      end;
//    end;
//
//    if ASM_REG_SIZE <= 3 then Inc(ASM_REG_SIZE);
//  end;
//
//  procedure AddSingleToRegistry(const AValue: Single);
//  var
//    ptr: Pointer = nil;
//  begin
//    case ASM_REG_SIZE of
//      0: ASM_XMM0 := AValue;
//      1: ASM_REG.ASM_XMM1 := AValue;
//      2: ASM_REG.ASM_XMM2 := AValue;
//      3: ASM_REG.ASM_XMM3 := AValue;
//      else begin
//        SetLength(ASM_STACK, Length(ASM_STACK)+PTR_SIZE);
//        ptr := @ASM_STACK[Length(ASM_STACK)-PTR_SIZE];
//        Double(ptr^) := AValue;
//      end;
//    end;
//
//    if ASM_REG_SIZE <= 3 then begin
//      ASM_REG.SingleBits := ASM_REG.SingleBits or (1 << ASM_REG_SIZE);
//      Inc(ASM_REG_SIZE);
//    end;
//  end;
//
//  procedure AddDoubleToRegistry(const AValue: Double);
//  var
//    ptr: Pointer = nil;
//  begin
//    case ASM_REG_SIZE of
//      0: ASM_XMM0 := AValue;
//      1: ASM_REG.ASM_XMM1 := AValue;
//      2: ASM_REG.ASM_XMM2 := AValue;
//      3: ASM_REG.ASM_XMM3 := AValue;
//      else begin
//        SetLength(ASM_STACK, Length(ASM_STACK)+PTR_SIZE);
//        ptr := @ASM_STACK[Length(ASM_STACK)-PTR_SIZE];
//        Double(ptr^) := AValue;
//      end;
//    end;
//
//    if ASM_REG_SIZE <= 3 then Inc(ASM_REG_SIZE);
//  end;
//
//  function AddObject(const AObject: TTopazObject; const AIsVar: Boolean): Boolean;
//  begin
//    Result := false;
//    if not Assigned(AObject) then exit;
//
//    if AIsVar then AddPointerToRegistry(PtrUInt(AObject.Data.GetPtr))
//    else case AObject.DataType of
//      okInstance, okCallable, okAnsiString, okWideString, okUnicodeString,
//      okRawByteString, okCurrency:
//        AddPointerToRegistry(PtrUInt(AObject.Data.GetPtr^));
//      okByte, okShortInt, okChar:
//        AddPointerToRegistry(PtrUInt(Byte(AObject.Data.GetPtr^)));
//      okSmallInt, okWord, okWideChar:
//        AddPointerToRegistry(PtrUInt(Word(AObject.Data.GetPtr^)));
//      okLongWord, okLongInt:
//        AddPointerToRegistry(PtrUInt(LongWord(AObject.Data.GetPtr^)));
//      okQWord:
//        AddPointerToRegistry(PtrUInt(QWord(AObject.Data.GetPtr^)));
//      okInt64, okEnum:
//        AddPointerToRegistry(PtrUInt(Int64(AObject.Data.GetPtr^)));
//      okSingle:
//        AddSingleToRegistry(Single(AObject.Data.GetPtr^));
//      okDouble:
//        AddDoubleToRegistry(Double(AObject.Data.GetPtr^));
//      okBoolean:
//        AddPointerToRegistry(PtrUInt(Boolean(AObject.Data.GetPtr^)));
//      okPChar:
//        if AObject.Data.GetPtr = nil then
//          AddPointerToRegistry(PtrUInt(@EMPTY_PCHAR))
//        else
//          AddPointerToRegistry(PtrUInt(AObject.Data.GetPtr^));
//      okPWideChar:
//        if AObject.Data.GetPtr = nil then
//          AddPointerToRegistry(PtrUInt(@EMPTY_PWIDECHAR))
//        else
//          AddPointerToRegistry(PtrUInt(AObject.Data.GetPtr^));
//      okArray:
//        AddPointerToRegistry(PtrUInt(AObject.Data.FArray.GetRawPtr));
//      okRange:
//        case AObject.Data.FRange.Kind of
//          rvtInteger: AddPointerToRegistry(PtrUInt(LongWord(AObject.Data.GetPtr^)));
//          rvtDouble: AddDoubleToRegistry(Double(AObject.Data.GetPtr^));
//          rvtChar: AddPointerToRegistry(PtrUInt(Word(AObject.Data.GetPtr^)));
//          rvtString: AddPointerToRegistry(PtrUInt(AObject.Data.GetPtr^));
//        end;
//      okRecord:
//        AddPointerToRegistry(PtrUInt(AObject.Data.FRecord.Data));
//      okPointer:
//        AddPointerToRegistry(PtrUInt(AObject.Data.FPointer.Data));
//      else AddPointerToRegistry(PtrUInt(AObject.Data.GetPtr));
//    end;
//
//    Result := true;
//  end;
//
//var
//  i, s: SizeInt;
//begin
//  Result := false;
//  AResult := nil;
//  AError := '';
//  if (Length(AParams) <> Length(AParamsRefState)) or not Assigned(AAddress) then exit;
//
//  try
//    SetLength(ASM_STACK, 0);
//    FillChar(ASM_REG, SizeOf(TTopazExternalCallRegisters), 0);
//
//    if AResultKind = okSingle then
//      ASM_REG.SingleBits := 256;
//
//    if (AResultKind in [okAnsiString, okWideString, okUnicodeString, okRawByteString, okArray])
//    or ((AResultKind = okRange) and (AResultRangeKind = rvtString)) then begin
//      case AResultKind of
//        okAnsiString: AResult := TTopazObject.Create(AnsiString(''));
//        okWideString: AResult := TTopazObject.Create(WideString(''));
//        okUnicodeString, okRange: AResult := TTopazObject.Create(UnicodeString(''));
//        okRawByteString: AResult := TTopazObject.Create(RawByteString(''));
//        okArray: AResult := TTopazObject.Create(Default(TTopazNativeArray));
//      end;
//
//      AddObject(AResult, true);
//    end;
//
//    for i := Low(AParams) to High(AParams) do begin
//      if not AddObject(AParams[i], AParamsRefState[i]) then exit;
//    end;
//
//    s := Length(ASM_STACK) mod (PTR_SIZE * 2);
//    if s <> 0 then
//      SetLength(ASM_STACK, Length(ASM_STACK) + (PTR_SIZE * 2 - s));
//    if Length(ASM_STACK) > 0 then
//      ASM_STACK_PTR := @ASM_STACK[Length(ASM_STACK)-PTR_SIZE];
//
//    ASM_REG.Stack := ASM_STACK_PTR;
//    ASM_REG.StackSize := Length(ASM_STACK) div PTR_SIZE;
//
//    ExternalX64Call(AAddress, ASM_RAX, ASM_XMM0, ASM_REG);
//
//    if AResultKind <> okNone then begin
//      case AResultKind of
//        okBoolean: AResult := TTopazObject.Create(Boolean(ASM_RAX));
//        okSingle: AResult := TTopazObject.Create(CastDoubleToSingle(ASM_XMM0));
//        okDouble: AResult := TTopazObject.Create(Double(ASM_XMM0));
//        okPChar: AResult := TTopazObject.Create(PChar(ASM_RAX));
//        okPWideChar: AResult := TTopazObject.Create(PWideChar(ASM_RAX));
//        okByte: AResult := TTopazObject.Create(Byte(ASM_RAX));
//        okShortInt: AResult := TTopazObject.Create(ShortInt(Byte(ASM_RAX)));
//        okChar: AResult := TTopazObject.Create(Char(Byte(ASM_RAX)));
//        okWord: AResult := TTopazObject.Create(Word(ASM_RAX));
//        okSmallInt: AResult := TTopazObject.Create(SmallInt(Word(ASM_RAX)));
//        okWideChar: AResult := TTopazObject.Create(WideChar(Word(ASM_RAX)));
//        okLongWord: AResult := TTopazObject.Create(LongWord(ASM_RAX));
//        okLongInt: AResult := TTopazObject.Create(LongInt(LongWord(ASM_RAX)));
//        okQWord: AResult := TTopazObject.Create(QWord(ASM_RAX));
//        okInt64, okEnum: AResult := TTopazObject.Create(Int64(ASM_RAX), AResultKind = okEnum);
//        okCurrency: AResult := TTopazObject.Create(Currency(Int64(ASM_RAX)));
//        okRange: case AResultRangeKind of
//          rvtChar: AResult := TTopazObject.Create(Char(Byte(ASM_RAX)));
//          rvtInteger: AResult := TTopazObject.Create(LongInt(LongWord(ASM_RAX)));
//          rvtDouble: AResult := TTopazObject.Create(Double(ASM_XMM0));
//          rvtString: ;
//        end;
//        okAnsiString, okWideString, okUnicodeString, okRawByteString, okArray: ;
//        okPointer:
//          AResult := TTopazObject.Create(TTopazNativePointer.Create(Pointer(ASM_RAX), MemSize(Pointer(ASM_RAX))));
//        else if not Assigned(AResult) then
//          AResult := TTopazObject.Create(QWord(ASM_RAX));
//      end;
//    end;
//
//    Result := true;
//  except
//    on e: exception do begin
//      AError := e{%H-}.ToString;
//      Result := false;
//      if Assigned(AResult) then
//        FreeAndNil(AResult);
//    end;
//  end;
//end;
//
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



{$endif}



{$else}
{$if defined(CPUAARCH64) or defined(CPUARM)}

type

  { TTopazExternalCallRegisters }

  TTopazExternalCallRegisters = packed record
    ASM_X0, ASM_X1, ASM_X2, ASM_X3: PtrUInt;
    ASM_X4, ASM_X5, ASM_X6, ASM_X7: PtrUInt;
    ASM_V0, ASM_V1, ASM_V2, ASM_V3: Double;
    ASM_V4, ASM_V5, ASM_V6, ASM_V7: Double;
    Stack: Pointer;
    StackSize: PtrUInt;
    SingleBits: LongInt;
  end;

const
  // reg offsets
  D_X0 = PTR_SIZE * 0;
  D_X1 = PTR_SIZE * 1;
  D_X2 = PTR_SIZE * 2;
  D_X3 = PTR_SIZE * 3;
  D_X4 = PTR_SIZE * 4;
  D_X5 = PTR_SIZE * 5;
  D_X6 = PTR_SIZE * 6;
  D_X7 = PTR_SIZE * 7;
  D_V0 = PTR_SIZE * 8;
  D_V1 = PTR_SIZE * 9;
  D_V2 = PTR_SIZE * 10;
  D_V3 = PTR_SIZE * 11;
  D_V4 = PTR_SIZE * 12;
  D_V5 = PTR_SIZE * 13;
  D_V6 = PTR_SIZE * 14;
  D_V7 = PTR_SIZE * 15;
  D_STACK = PTR_SIZE * 16;
  D_STACK_SIZE = PTR_SIZE * 17;
  D_SINGLE_BITS = PTR_SIZE * 18;

procedure ExternalX64Call(const AAddress: Pointer;
  out ASM_X0: PtrUInt; var ASM_V0: Double;
  var ARegisters: TTopazExternalCallRegisters); assembler; nostackframe;
label
  SetupStack, StackSetupDone,
  LoadV0Double, V0Loaded, LoadV1Double, V1Loaded, LoadV2Double, V2Loaded,
  LoadV3Double, V3Loaded, LoadV4Double, V4Loaded, LoadV5Double, V5Loaded,
  LoadV6Double, V6Loaded, LoadV7Double, V7Loaded,
  StoreV0Double, StoreV0Done;
asm
  // frame base pointer
  stp x29, x30, [sp, #-16]!
  mov x29, sp

  // load stack pointer and size
  ldr x4, [x3, #D_STACK]
  ldr x5, [x3, #D_STACK_SIZE]

  // stack setup
  SetupStack:
    cbz x5, StackSetupDone
    sub x5, x5, #PTR_SIZE
    ldr x6, [x4, x5]
    str x6, [sp, #-PTR_SIZE]!
    b SetupStack
  StackSetupDone:

  // setup floats
  ldr w6, [x3, #D_SINGLE_BITS]

  tbz w6, #0, LoadV0Double
  ldr s0, [x3, #D_V0]
  b V0Loaded
  LoadV0Double:
    ldr     d0, [x3, #D_V0]
  V0Loaded:

  tbz w6, #1, LoadV1Double
  ldr s1, [x3, #D_V1]
  b V1Loaded
  LoadV1Double:
    ldr d1, [x3, #D_V1]
  V1Loaded:

  tbz w6, #2, LoadV2Double
  ldr s2, [x3, #D_V2]
  b V2Loaded
  LoadV2Double:
    ldr d2, [x3, #D_V2]
  V2Loaded:

  tbz w6, #3, LoadV3Double
  ldr s3, [x3, #D_V3]
  b V3Loaded
  LoadV3Double:
    ldr d3, [x3, #D_V3]
  V3Loaded:

  tbz w6, #4, LoadV4Double
  ldr s4, [x3, #D_V4]
  b V4Loaded
  LoadV4Double:
    ldr d4, [x3, #D_V4]
  V4Loaded:

  tbz w6, #5, LoadV5Double
  ldr s5, [x3, #D_V5]
  b V5Loaded
  LoadV5Double:
    ldr d5, [x3, #D_V5]
  V5Loaded:

  tbz w6, #6, LoadV6Double
  ldr s6, [x3, #D_V6]
  b V6Loaded
  LoadV6Double:
    ldr d6, [x3, #D_V6]
  V6Loaded:

  tbz w6, #7, LoadV7Double
  ldr s7, [x3, #D_V7]
  b V7Loaded
  LoadV7Double:
    ldr d7, [x3, #D_V7]
  V7Loaded:

  // general regs
  mov x16, x0
  ldr x0, [x3, #D_X0]
  ldr x1, [x3, #D_X1]
  ldr x2, [x3, #D_X2]
  ldr x3, [x3, #D_X3]
  ldr x4, [x3, #D_X4]
  ldr x5, [x3, #D_X5]
  ldr x6, [x3, #D_X6]
  ldr x7, [x3, #D_X7]

  // call
  blr x16

  // store int result
  str x0, [x1]

  // convert to float
  ldr w6, [x3, #D_SINGLE_BITS]
  tbz w6, #8, StoreV0Double
  fcvt d1, s0
  str d1, [x2]
  b StoreV0Done
  StoreV0Double:
    str d0, [x2]
  StoreV0Done:

  ldp x29, x30, [sp], #16
  ret
end;

{$endif}
{$endif}

{$ifdef CPUX86_64}

procedure PerformNativeExternalCall(
  AAddress: Pointer;
  constref ARegisters: TTopazXCapturedRegisters;
  AResult: Pointer
); assembler; nostackframe;
asm

end;

{$else}
{$ifdef CPUAARCH64}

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
  mov x10, x1  // registers
  mov x11, x2  // result ptr
  ldr x12, [x10, #128] // stack size
  ldr x13, [x10, #136] // stack ptr

  // setup stack
  cbnz x12, finish_stack_setup

  mov x14, x12
  lsl x14, x14, #3
  add x14, x14, #15
  and x14, x14, #~15
  sub sp, sp, x14

  mov x0, x12
  mov x1, x13
  add x1, x1, x14
  mov x3, x14

  copy_stack_item_loop:
    sub x1, x1, #8
    ldr x2, [x1]
    sub x3, x3, #8
    str x2, [sp, x3]
    subs x0, x0, #1
    cbnz x0, copy_stack_item_loop

  finish_stack_setup:

  // setup integers
  ldr x0, [x10, #0]
  ldr x1, [x10, #8]
  ldr x2, [x10, #16]
  ldr x3, [x10, #24]
  ldr x4, [x10, #32]
  ldr x5, [x10, #40]
  ldr x6, [x10, #48]
  ldr x7, [x10, #56]

  // setup floats
  ldr d0, [x10, #64]
  ldr d1, [x10, #72]
  ldr d2, [x10, #80]
  ldr d3, [x10, #88]
  ldr d4, [x10, #96]
  ldr d5, [x10, #104]
  ldr d6, [x10, #112]
  ldr d7, [x10, #120]

  // perform call
  blr x9

  // store result
  str x0, [x11]
  str d0, [x11, #8]

  // restore stack
  add sp, sp, x14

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
{$endif}

function CallExternalFunction(constref AInfo: TTopazExternalFunctionInfo):
  TTopazExternalFunctionCallResult;
//const
//  EMPTY_PCHAR: array[0..0] of Char = #0;
//  EMPTY_PWIDECHAR: array[0..0] of WideChar = #0;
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
      if (AInfo.Parameters[i].Flags and tefpByRef) <> 0 then
        cmanager.AddPointer(Pointer(@AInfo.Parameters[i].Value[0]))
      else case AInfo.Parameters[i].Kind of
        okByte, okChar, okBoolean:
          cmanager.AddNatural(AInfo.Parameters[i].Value[0]);
        okWord, okWideChar:
          cmanager.AddNatural(PUInt16(@AInfo.Parameters[i].Value[0])^);
        okLongWord:
          cmanager.AddNatural(PUInt32(@AInfo.Parameters[i].Value[0])^);
        okQWord:
          cmanager.AddNatural(PUInt64(@AInfo.Parameters[i].Value[0])^);
        okShortInt:
          cmanager.AddInteger(AInfo.Parameters[i].Value[0]);
        okSmallInt:
          cmanager.AddInteger(PInt16(@AInfo.Parameters[i].Value[0])^);
        okLongInt:
          cmanager.AddInteger(PInt32(@AInfo.Parameters[i].Value[0])^);
        okInt64, okEnum:
          cmanager.AddInteger(PInt64(@AInfo.Parameters[i].Value[0])^);
        okSingle:
          cmanager.AddFloat(PSingle(@AInfo.Parameters[i].Value[0])^);
        okDouble:
          cmanager.AddFloat(PDouble(@AInfo.Parameters[i].Value[0])^);
        okCurrency:
          cmanager.AddFloat(PCurrency(@AInfo.Parameters[i].Value[0])^);
        okRecord, okUnion:
          cmanager.AddRecord(AInfo.Parameters[i].Value, AInfo.Parameters[i].Length);
        okRange:
          case (AInfo.Parameters[i].Flags and 30) of
            tefpIntegerRange:
              cmanager.AddInteger(PInt64(@AInfo.Parameters[i].Value[0])^);
            tefpFloatRange:
              cmanager.AddFloat(PDouble(@AInfo.Parameters[i].Value[0])^);
            tefpCharRange:
              cmanager.AddNatural(PUInt16(@AInfo.Parameters[i].Value[0])^);
            else cmanager.AddPointer(Pointer(@AInfo.Parameters[i].Value[0]));
          end;

        else cmanager.AddPointer(Pointer(@AInfo.Parameters[i].Value[0]));
      end;
    end;

    cmanager.AlignStack;
    cmanager.UpdateStackSize;

    PerformNativeExternalCall(
      AInfo.Address,
      cmanager.Registers,
      @AInfo.Returns[0]
      {$ifdef CPU32}, AInfo.CallingConvention{$endif}
    );

    Result.Success := true;
  except
    on E: TObject do begin
      Result.Success := false;
      Result.ExceptionCode := GetLastOSError;
      Result.ExceptionDetails := E.ToString;
    end;
  end;
end;

end.

