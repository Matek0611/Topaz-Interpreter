{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Inbuilt DLL Function Call Feature

  * Currently only for Windows x64.
}

unit Topaz.ExternalCalls;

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
  Topaz.SourceUtils;

type

  {$ifdef CPU32}
  TTopazExternalCallingConvention = (eccRegister = 0, eccPascal, eccCdecl,
    eccStdCall, eccSafeCall);
  {$endif}

  { TTopazExternalFunctionCallResult }

  TTopazExternalFunctionCallResult = record
  public
    Success: Boolean;
    ExceptionCode: PtrInt;
    ExceptionDetails: UnicodeString;
  end;


  function CallExternalFunction(
    const AVM: Pointer;
    const AAddress: Pointer;
    const AArguments: array of Pointer;
    const ATypes: array of TTopazObjectKind;
    var AResult: Pointer;
    const AResultType: TTopazObjectKind
    {$ifdef CPU32}
    ;const ACallingConvention: TTopazExternalCallingConvention = eccRegister
    {$endif}
    ): TTopazExternalFunctionCallResult;

implementation

uses
  Topaz.JIT, Topaz.ByteCode.Interpreter;

const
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
      16
    {$endif};
  REGISTER_STACK_SIZE = 128 * SizeOf(Pointer);

type

  { TXCapturedRegisters }

  TXCapturedRegisters = record
    Integers: array[0..INTEGER_REGISTERS-1] of PtrUInt;
    Floats: array[0..FLOAT_REGISTERS-1] of Double;
    Stack: array[0..REGISTER_STACK_SIZE-1] of Pointer;
  end;

function CreateExternalCallback(ACallback: TTopazXObject;
  AVM: TTopazXVirtualMachine): Pointer;
begin

end;

const
  PTR_SIZE = SizeOf(Pointer);
  EMPTY_PCHAR: array[0..0] of Char = #0;
  EMPTY_PWIDECHAR: array[0..0] of WideChar = #0;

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

  BT [RAX+D_SINGLE_BITS], PTR_SIZE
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

{$endif}

function CallExternalFunction(const AVM: Pointer; const AAddress: Pointer;
  const AArguments: array of Pointer; const ATypes: array of TTopazObjectKind;
  var AResult: Pointer; const AResultType: TTopazObjectKind
  {$ifdef CPU32}
  ;const ACallingConvention: TTopazExternalCallingConvention = eccRegister
  {$endif}
  ): TTopazExternalFunctionCallResult;
begin
  Result.Success := False;
  Result.ExceptionCode := 0;
  Result.ExceptionDetails := '';

  try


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

