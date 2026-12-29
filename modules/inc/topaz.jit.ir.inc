{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type

  TTopazIRDataType = (
    dtUnused, dtInvalid,
    dtInt8, dtInt16, dtInt32, dtInt64,
    dtUInt8, dtUInt16, dtUInt32, dtUInt64,
    dtDouble, dtSingle, dtCurrency,
    dtBoolean,
    dtChar, dtWideChar,
    dtAnsiString, dtWideString, dtUnicodeString, dtRawString,
    dtCString, dtCWideString,
    dtInstance,
    dtPointer,
    dtArrayInt32, dtArraySingle, dtArrayDouble
  );

const
  IR_DATATYPE_FLOATS = [dtDouble, dtSingle, dtCurrency];
  IR_DATATYPE_ARRAYS = [dtArrayInt32, dtArraySingle, dtArrayDouble];

type

  TTopazIRDataLocalisation = (
    dlImmediate, dlRegister, dlStack, dlParentStack
  );

  { TTopazIRData }

  TTopazIRData = record
  public
    Typ: TTopazIRDataType;
    Loc: TTopazIRDataLocalisation;
    Imm: UInt64;
    Ref: Boolean;
  public
    constructor Create(ATyp: TTopazIRDataType; ALoc: TTopazIRDataLocalisation = dlRegister;
      AImm: UInt64 = 0; ARef: Boolean = False);
  end;

  TTopazIROpCode = (
    opNone, opBp,
    opLoad, opStore,
    opCall, opRet,
    opCnv,
    opNeg, opNot,
    opAdd, opSub, opMul, opDiv, opMod, opPow,
    opShl, opShr, opOr, opXor, opAnd,
    opCmpEqual, opCmpNotEqual, opCmpLess, opCmpLessEqual, opCmpGreater,
    opCmpGreaterEqual, opJump, opJumpEqual, opJumpNotEqual, opJumpGreater, opJumpGreaterEqual,
    opJumpLess, opJumpLessEqual,
    opInstCall,
    opArrayRead, opArrayWrite, opArraySize, opArrayCopy,
    opGlobalThreadIndex,
    opSelfArg, opSelfCall,
    opBufferLoad, opBufferStore, opCallAddress, opYield, opResume, opMath
  );

  { TTopazIRInstruction }

  TTopazIRInstruction = record
  public
    Code: TTopazIROpCode;
    Dest, Src1, Src2: TTopazIRData;
    Unsigned: Boolean;
  public
    constructor Create(ACode: TTopazIROpCode); overload;
    constructor Create(ACode: TTopazIROpCode; ADest: TTopazIRData); overload;
    constructor Create(ACode: TTopazIROpCode; ADest, ASrc1: TTopazIRData); overload;
    constructor Create(ACode: TTopazIROpCode; ADest, ASrc1, ASrc2: TTopazIRData); overload;

    procedure Reset; inline;

    class operator = (A, B: TTopazIRInstruction): Boolean;
  end;

  TTopazIRInstructions = class(specialize TTopazList<TTopazIRInstruction>);

  TTopazIRCode = array of TTopazIRInstruction;

  { TTopazIRVariable }

  TTopazIRVariable = record
    Name: UnicodeString;
    Data: TTopazIRData;
    InternalType: Pointer;
    Constant: Boolean;
    case IsArgument: Boolean of
      False: (Lvl: Integer);
      True: ();
  end;

  TTopazIRParams = array of TTopazIRVariable;

  { TTopazIRVariables }

  TTopazIRVariables = class(specialize TTopazHashMap<UnicodeString, TTopazIRVariable,
    TTopazHashMapStringFunction>);

  { TTopazIRLoopContext }

  TTopazIRLoopContext = record
    BreakJumps, ContinueJumps: array of SizeInt;
  end;

  TTopazIRFunctionContext = class;
  TTopazIRFunctionContexts = class(specialize TTopazObjectList<TTopazIRFunctionContext>);

  { TTopazIRFunctionContext }

  TTopazIRFunctionContext = class
  private
    FFloatRegisters: TBooleanArray;
    FIntegerRegisters: TBooleanArray;
    FInstructions: TTopazIRInstructions;
    FName: UnicodeString;
    FParent: TTopazIRFunctionContext;
    FParams: TTopazIRParams;
    FReturnType: TTopazIRDataType;
    FAbortTarget: SizeInt;
    FYieldCount: SizeInt;
    FStack: TBooleanArray;
    FSubcontexts: TTopazIRFunctionContexts;
    FVariables: TTopazIRVariables;
    FNamed: array of SizeInt;

    function GetStackSize: SizeInt;
    procedure SetParams(AParams: TTopazIRParams);
  public
    constructor Create(AParent: TTopazIRFunctionContext;
      AParams: TTopazIRParams; AName: UnicodeString = '');
    destructor Destroy; override;

    procedure Optimize(ALevel: TTopazOptimizationLevel);
    procedure Peephole;
    function OptimizeFlow(ALevel: TTopazOptimizationLevel): Boolean;
    procedure Compact(const ACode: TTopazIRCode);

    function GetVar(AName: TTopazSourceString; AElmt: TTopazAbstractElement): TTopazIRVariable;
    function HasVar(AName: TTopazSourceString): Boolean; overload;
    function HasVar(AName: TTopazSourceString; out AVariable: TTopazIRVariable): Boolean; overload;
    function NewVar(AName: TTopazSourceString; AType: TTopazIRDataType;
      AInternalType: Pointer; AIsConst: Boolean = False; AByRef: Boolean = False): Boolean;

    function SwapVariables(AVariables: TTopazIRVariables): TTopazIRVariables;
    function PushStackItem: SizeInt;
    procedure FreeStackItem(AID: SizeInt);
    procedure ReserveItem(var AData: TTopazIRData);
    procedure FreeItem(constref AData: TTopazIRData);

    property Parent: TTopazIRFunctionContext read FParent;
    property Subcontexts: TTopazIRFunctionContexts read FSubcontexts;
    property Name: UnicodeString read FName;
    property YieldCount: SizeInt read FYieldCount write FYieldCount;
    property AbortTarget: SizeInt read FAbortTarget write FAbortTarget;
    property Variables: TTopazIRVariables read FVariables;
    property Instructions: TTopazIRInstructions read FInstructions;
    property ReturnType: TTopazIRDataType read FReturnType write FReturnType;
    property StackSize: SizeInt read GetStackSize;
    property Params: TTopazIRParams read FParams;
  end;

  { TTopazIRCompiler }

  TTopazIRCompiler = class
  private
    FVM: TTopazVirtualMachineBase;
    FEmitter: TTopazXEmitter;
    FModuleID: SizeInt;
    FKernel: Boolean;
    FArrayParams: Boolean;
    FInferTypes: Boolean;
    FLoop: TObject;
    FGeneratorLoops: SizeInt;
    FExitJumps: array of SizeInt;
    FAsmLabels, FAsmJumps: array of record
      ID, Position: SizeInt;
    end;
    FLoopContexts: array of TTopazIRLoopContext;
    FInlined: array of TTopazFuncDeclStatement;

    function KernelScope: Boolean;
    function IsNamedCall(const AExpr: TTopazExpression;
      const ACtx: TTopazIRFunctionContext): Boolean;
    function CallArguments(ACall: TTopazCallExpression): TTopazExpressions;
    function IntrinsicType(const AName: UnicodeString;
      const AKinds: array of TTopazIRDataType): TTopazIRDataType;
    function NamedCallType(const AExpr: TTopazExpression;
      const ACtx: TTopazIRFunctionContext): TTopazIRDataType;
    function CompileNamedCall(const AExpr: TTopazExpression;
      const ACtx: TTopazIRFunctionContext): TTopazIRData;
    function CompileIntrinsic(const AExpr: TTopazExpression;
      const AName: UnicodeString;
      const ACtx: TTopazIRFunctionContext): TTopazIRData;
    function CompileInline(const AExpr: TTopazExpression;
      ADecl: TTopazFuncDeclStatement; AModuleID: UInt32;
      const ACtx: TTopazIRFunctionContext): TTopazIRData;
  protected
    procedure CompileVarConstDecl(AStmt: TTopazVarConstDeclStatement;
      const ACtx: TTopazIRFunctionContext);
    function CompileExpr(AExpr: TTopazExpression;
      const ACtx: TTopazIRFunctionContext): TTopazIRData;
    procedure CompileBlock(AStmt: TTopazStatement;
      const ACtx: TTopazIRFunctionContext);
    procedure CompileFunc(AFuncStmt: TTopazFuncDeclStatement;
      out ACtx: TTopazIRFunctionContext);

    function GetExpressionDataType(const AExpr: TTopazExpression;
      const ACtx: TTopazIRFunctionContext): TTopazIRDataType;
    function GetTypeKind(const AExpr: TTopazExpression): TTopazIRDataType;
    function IsSelfCall(const AExpr: TTopazExpression;
      const ACtx: TTopazIRFunctionContext): Boolean;
    function FindExternal(const AExpr: TTopazExpression;
      const ACtx: TTopazIRFunctionContext; out AReturn: TTopazIRDataType;
      out AAddress: Pointer; out AParams: SizeInt): Boolean;
    function GetConstantValue(const AExpr: TTopazExpression;
      const ACtx: TTopazIRFunctionContext; out AData: TTopazIRData): Boolean;
  public
    constructor Create(AVM: TTopazVirtualMachineBase; AEmitter: TTopazXEmitter;
      AModuleID: SizeInt);

    procedure Compile(AFuncStmt: TTopazFuncDeclStatement;
      out ACtx: TTopazIRFunctionContext);
  end;

function ObjectKindToIR(AKind: TTopazObjectKind): TTopazIRDataType;
begin
  case AKind of
    okInstance:
      Result := dtInstance;
    okPointer:
      Result := dtPointer;
    okByte:
      Result := dtUInt8;
    okWord:
      Result := dtUInt16;
    okLongWord:
      Result := dtUInt32;
    okQWord:
      Result := dtUInt64;
    okShortInt:
      Result := dtInt8;
    okSmallInt:
      Result := dtInt16;
    okLongInt:
      Result := dtInt32;
    okInt64, okEnum:
      Result := dtInt64;
    okSingle:
      Result := dtSingle;
    okDouble:
      Result := dtDouble;
    okCurrency:
      Result := dtCurrency;
    okBoolean:
      Result := dtBoolean;
    okChar:
      Result := dtChar;
    okWideChar:
      Result := dtWideChar;
    okAnsiString:
      Result := dtAnsiString;
    okWideString:
      Result := dtWideString;
    okRawByteString:
      Result := dtRawString;
    okUnicodeString:
      Result := dtUnicodeString;
    okPChar:
      Result := dtCString;
    okPWideChar:
      Result := dtCWideString;
    else
      Result := dtInvalid;
  end;

end;

function IRArrayElementType(AType: TTopazIRDataType): TTopazIRDataType;
begin
  case AType of
    dtArrayInt32: Result := dtInt32;
    dtArraySingle: Result := dtSingle;
    dtArrayDouble: Result := dtDouble;
    else
      Result := dtInvalid;
  end;
end;

function IRTypeDataSize(AType: TTopazIRDataType): SizeInt;
begin
  case AType of
    dtInt8, dtUInt8, dtChar:
      Result := SizeOf(Int8);
    dtInt16, dtUInt16, dtWideChar:
      Result := SizeOf(Int16);
    dtInt32, dtUInt32:
      Result := SizeOf(Int32);
    dtInt64, dtUInt64, dtCurrency:
      Result := SizeOf(Int64);
    dtDouble:
      Result := SizeOf(Double);
    dtSingle:
      Result := SizeOf(Single);
    dtBoolean:
      Result := SizeOf(Boolean);
    dtAnsiString, dtWideString, dtUnicodeString, dtRawString,
    dtCString, dtCWideString,
    dtInstance, dtPointer:
      Result := SizeOf(Pointer);
    else
      Result := 0;
  end;
end;

function IRDataConv(var AData: TTopazIRData; AType: TTopazIRDataType): Boolean;
var
  SrcIsFloat: Boolean = False;
  SrcIsString: Boolean = False;
  IntVal: Int64 = 0;
  UIntVal: UInt64 = 0;
  FloatVal: Double = 0.0;
  TmpSingle: Single = 0.0;
  SrcStr: UnicodeString = '';
begin
  Result := False;

  if AData.Typ = AType then
    exit(True);

  case AData.Typ of
    dtInt8: begin
      IntVal := ShortInt(AData.Imm);
      FloatVal := IntVal;
    end;
    dtInt16: begin
      IntVal := SmallInt(AData.Imm);
      FloatVal := IntVal;
    end;
    dtInt32: begin
      IntVal := LongInt(AData.Imm);
      FloatVal := IntVal;
    end;
    dtInt64: begin
      IntVal := Int64(AData.Imm);
      FloatVal := IntVal;
    end;
    dtUInt8: begin
      UIntVal := Byte(AData.Imm);
      IntVal := Int64(UIntVal);
      FloatVal := UIntVal;
    end;
    dtUInt16: begin
      UIntVal := Word(AData.Imm);
      IntVal := Int64(UIntVal);
      FloatVal := UIntVal;
    end;
    dtUInt32: begin
      UIntVal := Cardinal(AData.Imm);
      IntVal := Int64(UIntVal);
      FloatVal := UIntVal;
    end;
    dtUInt64: begin
      UIntVal := AData.Imm;
      FloatVal := UIntVal;
    end;
    dtBoolean: begin
      if AData.Imm <> 0 then
        IntVal := 1
      else
        IntVal := 0;

      UIntVal := UInt64(IntVal);
      FloatVal := IntVal;
    end;
    dtChar: begin
      UIntVal := Byte(AData.Imm);
      IntVal := Int64(UIntVal);
      FloatVal := UIntVal;
    end;
    dtWideChar: begin
      UIntVal := Word(AData.Imm);
      IntVal := Int64(UIntVal);
      FloatVal := UIntVal;
    end;
    dtPointer: begin
      UIntVal := AData.Imm;
      IntVal := Int64(UIntVal);
      FloatVal := UIntVal;
    end;
    dtSingle: begin
      SrcIsFloat := True;
      Move(AData.Imm, TmpSingle, 4);
      FloatVal := TmpSingle;
    end;
    dtDouble: begin
      SrcIsFloat := True;
      Move(AData.Imm, FloatVal, 8);
    end;
    dtCurrency: begin
      SrcIsFloat := True;
      FloatVal := Int64(AData.Imm) / 10000.0;
    end;
    dtAnsiString, dtRawString: begin
      SrcIsString := True;
      SrcStr := UnicodeString(PAnsiString(PtrUInt(AData.Imm))^);
    end;
    dtUnicodeString: begin
      SrcIsString := True;
      SrcStr := PUnicodeString(PtrUInt(AData.Imm))^;
    end;
    dtWideString: begin
      SrcIsString := True;
      SrcStr := UnicodeString(PWideString(PtrUInt(AData.Imm))^);
    end;
    dtCString: begin
      SrcIsString := True;
      SrcStr := UnicodeString(PAnsiChar(PtrUInt(AData.Imm)));
      end;
    dtCWideString: begin
      SrcIsString := True;
      SrcStr := UnicodeString(PWideChar(PtrUInt(AData.Imm)));
    end;
    else
      exit(False);
  end;

  if SrcIsString and not (AType in [dtAnsiString..dtCWideString]) then begin
    if AType in IR_DATATYPE_FLOATS then begin
      if not TryStrToFloat(String(SrcStr), FloatVal) then
        exit(False);
      SrcIsFloat := True;
    end else begin
      if not TryStrToInt64(String(SrcStr), IntVal) then
        exit(False);
      UIntVal := UInt64(IntVal);
    end;
  end;

  if not SrcIsString and (AType in [dtAnsiString..dtCWideString]) then begin
    SrcIsString := True;
    if SrcIsFloat then
      SrcStr := UnicodeString(FloatToStr(FloatVal))
    else if AData.Typ = dtUInt64 then
      SrcStr := UnicodeString(UIntToStr(UIntVal))
    else
      SrcStr := UnicodeString(IntToStr(IntVal));
  end;

  case AType of
    dtInt8:
      if SrcIsFloat then
        AData.Imm := UInt64(ShortInt(Trunc(FloatVal)))
      else if AData.Typ = dtUInt64 then
        AData.Imm := UInt64(ShortInt(UIntVal))
      else
        AData.Imm := UInt64(ShortInt(IntVal));
    dtInt16:
      if SrcIsFloat then
        AData.Imm := UInt64(SmallInt(Trunc(FloatVal)))
      else if AData.Typ = dtUInt64 then
        AData.Imm := UInt64(SmallInt(UIntVal))
      else
        AData.Imm := UInt64(SmallInt(IntVal));
    dtInt32:
      if SrcIsFloat then
        AData.Imm := UInt64(LongInt(Trunc(FloatVal)))
      else if AData.Typ = dtUInt64 then
        AData.Imm := UInt64(LongInt(UIntVal))
      else
        AData.Imm := UInt64(LongInt(IntVal));
    dtInt64:
      if SrcIsFloat then
        AData.Imm := UInt64(Int64(Trunc(FloatVal)))
      else if AData.Typ = dtUInt64 then
        AData.Imm := UInt64(Int64(UIntVal))
      else
        AData.Imm := UInt64(Int64(IntVal));
    dtUInt8, dtChar:
      if SrcIsFloat then
        AData.Imm := Byte(Trunc(FloatVal))
      else if AData.Typ = dtUInt64 then
        AData.Imm := Byte(UIntVal)
      else
        AData.Imm := Byte(IntVal);
    dtUInt16, dtWideChar:
      if SrcIsFloat then
        AData.Imm := Word(Trunc(FloatVal))
      else if AData.Typ = dtUInt64 then
        AData.Imm := Word(UIntVal)
      else
        AData.Imm := Word(IntVal);
    dtUInt32:
      if SrcIsFloat then
        AData.Imm := Cardinal(Trunc(FloatVal))
      else if AData.Typ = dtUInt64 then
        AData.Imm := Cardinal(UIntVal)
      else
        AData.Imm := Cardinal(IntVal);
    dtUInt64, dtPointer:
      if SrcIsFloat then
        AData.Imm := UInt64(Trunc(FloatVal))
      else if AData.Typ = dtUInt64 then
        AData.Imm := UInt64(UIntVal)
      else
        AData.Imm := UInt64(IntVal);
    dtSingle: begin
      if SrcIsFloat then
        TmpSingle := Single(FloatVal)
      else if AData.Typ = dtUInt64 then
        TmpSingle := Single(UIntVal)
      else
        TmpSingle := Single(IntVal);

      AData.Imm := 0;
      Move(TmpSingle, AData.Imm, SizeOf(Single));
    end;
    dtDouble: begin
      if SrcIsFloat then
        FloatVal := Double(FloatVal)
      else if AData.Typ = dtUInt64 then
        FloatVal := Double(UIntVal)
      else
        FloatVal := Double(IntVal);

      Move(FloatVal, AData.Imm, SizeOf(Double));
    end;
    dtBoolean: begin
      if SrcIsFloat then
        AData.Imm := Ord(FloatVal <> 0.0)
      else if AData.Typ = dtUInt64 then
        AData.Imm := Ord(UIntVal <> 0)
      else if SrcIsString then
        AData.Imm := Ord(Length(SrcStr) > 0)
      else
        AData.Imm := Ord(IntVal <> 0);
    end;
    dtCurrency: begin
      if SrcIsFloat then
        IntVal := Trunc(FloatVal * 10000.0)
      else if AData.Typ = dtUInt64 then
        IntVal := Int64(UIntVal * 10000)
      else
        IntVal := IntVal * 10000;

      Move(IntVal, AData.Imm, SizeOf(Currency));
    end;
    dtAnsiString:
      PAnsiString(@AData.Imm)^ := SrcStr;
    dtRawString:
      PRawByteString(@AData.Imm)^ := SrcStr;
    dtUnicodeString:
      PUnicodeString(@AData.Imm)^ := SrcStr;
    dtWideString:
      PWideString(@AData.Imm)^ := SrcStr;
    else
      exit(False);
  end;

  AData.Typ := AType;
  AData.Ref := False;
  Result := True;
end;

{ TTopazIRData }

function IRSlotKey(const AData: TTopazIRData): SizeInt;
begin
  Result := -1;
  if AData.Typ = dtUnused then
    exit;
  case AData.Loc of
    dlRegister:
      Result := SizeInt(AData.Imm) * 3 + Ord(AData.Typ in IR_DATATYPE_FLOATS);
    dlStack:
      Result := SizeInt(AData.Imm) * 3 + 2;
  end;
end;

constructor TTopazIRData.Create(ATyp: TTopazIRDataType;
  ALoc: TTopazIRDataLocalisation; AImm: UInt64; ARef: Boolean);
begin
  Typ := ATyp;
  Loc := ALoc;
  Imm := AImm;
  Ref := ARef;
end;

{ TTopazIRInstruction }

constructor TTopazIRInstruction.Create(ACode: TTopazIROpCode);
begin
  Reset;

  Code := ACode;
end;

constructor TTopazIRInstruction.Create(ACode: TTopazIROpCode;
  ADest: TTopazIRData);
begin
  Create(ACode);

  Dest := ADest;
end;

constructor TTopazIRInstruction.Create(ACode: TTopazIROpCode; ADest,
  ASrc1: TTopazIRData);
begin
  Create(ACode, ADest);

  Src1 := ASrc1;
end;

constructor TTopazIRInstruction.Create(ACode: TTopazIROpCode; ADest, ASrc1,
  ASrc2: TTopazIRData);
begin
  Create(ACode, ADest, ASrc1);

  Src2 := ASrc2;
end;

procedure TTopazIRInstruction.Reset;
begin
  FillChar(Self, SizeOf(Self), 0);
end;

class operator TTopazIRInstruction. = (A, B: TTopazIRInstruction): Boolean;
begin
  Result := (A.Code = B.Code);
end;

{ TTopazIRFunctionContext }

procedure TTopazIRFunctionContext.SetParams(AParams: TTopazIRParams);
var
  i: SizeInt;
begin
  FParams := Copy(AParams);
  for i := Low(AParams) to High(AParams) do begin
    AParams[i].IsArgument := True;
    FVariables[AParams[i].Name] := AParams[i];
    Insert(IRSlotKey(AParams[i].Data), FNamed, Length(FNamed));

    case AParams[i].Data.Loc of
      dlRegister:
        if AParams[i].Data.Typ in IR_DATATYPE_FLOATS then
          Insert(True, FFloatRegisters, Length(FFloatRegisters))
        else
          Insert(True, FIntegerRegisters, Length(FIntegerRegisters));
      dlStack:
        PushStackItem;
    end;
  end;
end;

function TTopazIRFunctionContext.GetStackSize: SizeInt;
begin
  Result := Length(FStack);
end;

constructor TTopazIRFunctionContext.Create(AParent: TTopazIRFunctionContext;
  AParams: TTopazIRParams; AName: UnicodeString);
begin
  inherited Create;

  FParent := AParent;
  FName := TopazUpperCase(AName);
  FReturnType := dtUnused;
  FVariables := TTopazIRVariables.Create();
  FInstructions := TTopazIRInstructions.Create();
  FSubcontexts := TTopazIRFunctionContexts.Create;
  FStack := nil;
  FIntegerRegisters := nil;
  FFloatRegisters := nil;

  SetParams(AParams);
end;

destructor TTopazIRFunctionContext.Destroy;
begin
  FSubcontexts.Free;
  FInstructions.Free;
  FVariables.Free;

  inherited Destroy;
end;

procedure TTopazIRFunctionContext.Peephole;
const
  JUMPS = [opJump, opJumpEqual, opJumpNotEqual, opJumpGreater,
    opJumpGreaterEqual, opJumpLess, opJumpLessEqual];
  PURE = [opLoad, opStore, opCnv, opAdd, opSub, opMul, opNeg, opNot, opAnd,
    opOr, opXor, opShl, opShr, opCmpEqual, opCmpNotEqual, opCmpLess,
    opCmpLessEqual, opCmpGreater, opCmpGreaterEqual];
  COMPARISONS = [opCmpEqual, opCmpNotEqual, opCmpLess, opCmpLessEqual,
    opCmpGreater, opCmpGreaterEqual];
var
  Code: array of TTopazIRInstruction;
  Targets: array of Boolean;
  Seen, Pending, Map: array of SizeInt;
  Count, Stamp, Top, I, Kept: SizeInt;

  function IsNamed(AKey: SizeInt): Boolean;
  var
    K: SizeInt;
  begin
    Result := False;
    for K := 0 to High(FNamed) do
      if FNamed[K] = AKey then
        exit(True);
  end;

  procedure Push(AIndex: SizeInt);
  begin
    if (AIndex < 0) or (AIndex >= Count) or (Seen[AIndex] = Stamp) then
      exit;
    Seen[AIndex] := Stamp;
    Pending[Top] := AIndex;
    Inc(Top);
  end;

  function LiveAfter(AIndex, AKey: SizeInt): Boolean;
  var
    At: SizeInt;
  begin
    Result := False;
    Inc(Stamp);
    Top := 0;
    if Code[AIndex].Code in JUMPS then
      Push(SizeInt(Code[AIndex].Dest.Imm));
    if Code[AIndex].Code <> opJump then
      Push(AIndex + 1);
    while Top > 0 do begin
      Dec(Top);
      At := Pending[Top];
      if (IRSlotKey(Code[At].Src1) = AKey) or (IRSlotKey(Code[At].Src2) = AKey) then
        exit(True);
      if not (Code[At].Code in JUMPS) and (IRSlotKey(Code[At].Dest) = AKey) then
        continue;
      if Code[At].Code in JUMPS then
        Push(SizeInt(Code[At].Dest.Imm));
      if Code[At].Code <> opJump then
        Push(At + 1);
    end;
  end;

  function IsTemporary(const AData: TTopazIRData): Boolean;
  var
    Key: SizeInt;
  begin
    Key := IRSlotKey(AData);
    Result := (Key >= 0) and not IsNamed(Key);
  end;

  procedure FuseComparison(AIndex: SizeInt);
  var
    Compare, Jump: TTopazIRInstruction;
    Inverse: TTopazIROpCode;
  begin
    Compare := Code[AIndex];
    Jump := Code[AIndex + 1];
    if not (Compare.Code in COMPARISONS) or (Jump.Code <> opJumpEqual) or
       Targets[AIndex + 1] or (Compare.Src1.Typ in IR_DATATYPE_FLOATS) or
       (Compare.Src2.Typ in IR_DATATYPE_FLOATS) or
       (Jump.Src2.Loc <> dlImmediate) or (Jump.Src2.Imm <> 0) or
       not IsTemporary(Compare.Dest) or
       (IRSlotKey(Jump.Src1) <> IRSlotKey(Compare.Dest)) or
       LiveAfter(AIndex + 1, IRSlotKey(Compare.Dest)) then
      exit;
    case Compare.Code of
      opCmpEqual: Inverse := opJumpNotEqual;
      opCmpNotEqual: Inverse := opJumpEqual;
      opCmpLess: Inverse := opJumpGreaterEqual;
      opCmpLessEqual: Inverse := opJumpGreater;
      opCmpGreater: Inverse := opJumpLessEqual;
      else
        Inverse := opJumpLess;
    end;
    Jump.Code := Inverse;
    Jump.Src1 := Compare.Src1;
    Jump.Src2 := Compare.Src2;
    Jump.Unsigned := Compare.Unsigned;
    Code[AIndex + 1] := Jump;
    Code[AIndex].Code := opNone;
  end;

  procedure MergeStore(AIndex: SizeInt);
  var
    Producer, Store: TTopazIRInstruction;
  begin
    Producer := Code[AIndex];
    Store := Code[AIndex + 1];
    if not ((Producer.Code in PURE) or
       ((Producer.Code = opDiv) and (Producer.Dest.Typ = dtDouble))) or
       not (Store.Code in [opStore, opLoad]) or Targets[AIndex + 1] or
       not IsTemporary(Producer.Dest) or (IRSlotKey(Store.Dest) < 0) or
       (Store.Dest.Typ <> Producer.Dest.Typ) or
       (Store.Src1.Typ <> Producer.Dest.Typ) or
       (IRSlotKey(Store.Src1) <> IRSlotKey(Producer.Dest)) then
      exit;
    if (IRSlotKey(Store.Dest) <> IRSlotKey(Producer.Dest)) and
       LiveAfter(AIndex + 1, IRSlotKey(Producer.Dest)) then
      exit;
    Producer.Dest := Store.Dest;
    Code[AIndex + 1] := Producer;
    Code[AIndex].Code := opNone;
  end;

begin
  Count := FInstructions.Size;
  if Count < 2 then
    exit;
  Code := nil;
  SetLength(Code, Count);
  Targets := nil;
  SetLength(Targets, Count + 1);
  Seen := nil;
  SetLength(Seen, Count);
  SetLength(Pending, Count);
  Stamp := 0;
  for I := 0 to Count - 1 do
    Code[I] := FInstructions[I];
  for I := 0 to Count - 1 do
    if (Code[I].Code in JUMPS) and (SizeInt(Code[I].Dest.Imm) <= Count) then
      Targets[SizeInt(Code[I].Dest.Imm)] := True;
  if (FAbortTarget > 0) and (FAbortTarget <= Count) then
    Targets[FAbortTarget] := True;

  for I := 0 to Count - 2 do
    if Code[I].Code <> opNone then begin
      FuseComparison(I);
      if Code[I].Code <> opNone then
        MergeStore(I);
    end;

  Map := nil;
  SetLength(Map, Count + 1);
  Kept := 0;
  for I := 0 to Count - 1 do begin
    Map[I] := Kept;
    if Code[I].Code <> opNone then
      Inc(Kept);
  end;
  Map[Count] := Kept;
  if Kept = Count then
    exit;
  FInstructions.Clear;
  for I := 0 to Count - 1 do
    if Code[I].Code <> opNone then begin
      if (Code[I].Code in JUMPS) and (SizeInt(Code[I].Dest.Imm) <= Count) then
        Code[I].Dest.Imm := Map[SizeInt(Code[I].Dest.Imm)];
      FInstructions.Add(Code[I]);
    end;
  if (FAbortTarget > 0) and (FAbortTarget <= Count) then
    FAbortTarget := Map[FAbortTarget];
end;

function TTopazIRFunctionContext.GetVar(AName: TTopazSourceString;
  AElmt: TTopazAbstractElement): TTopazIRVariable;
var
  Ctx: TTopazIRFunctionContext;
  Level: Integer;
begin
  Ctx := Self;
  Level := 0;
  AName := TopazUpperCase(AName);

  while Assigned(Ctx) do begin
    if Ctx.Variables.FindOnly(AName, Result) then begin
      Result.Lvl := Level;
      if Level > 0 then
        Result.Data.Loc := dlParentStack;
      exit;
    end;

    Ctx := Ctx.Parent;
    Inc(Level);
  end;

  raise ETopazSyntaxError.Create(AElmt.StartPos, AElmt.EndPos, secIdentifierNotFound, [AName]);
end;

function TTopazIRFunctionContext.HasVar(AName: TTopazSourceString): Boolean;
var
  Dummy: TTopazIRVariable;
begin
  Result := HasVar(AName, Dummy);
end;

function TTopazIRFunctionContext.HasVar(AName: TTopazSourceString; out
  AVariable: TTopazIRVariable): Boolean;
begin
  AName := TopazUpperCase(AName);
  Result := FVariables.FindOnly(AName, AVariable);
end;

function TTopazIRFunctionContext.NewVar(AName: TTopazSourceString;
  AType: TTopazIRDataType; AInternalType: Pointer; AIsConst: Boolean;
  AByRef: Boolean): Boolean;
var
  V: TTopazIRVariable;

  procedure AddToStack; inline;
  begin
    V.Data.Loc := dlStack;
    V.Data.Imm := PushStackItem;
  end;

begin
  AName := TopazUpperCase(AName);

  if HasVar(AName) then
    exit(False);

  V.Name := AName;
  V.Constant := AIsConst;
  V.IsArgument := False;
  V.Lvl := 0;
  V.Data.Imm := 0;
  V.Data.Typ := AType;
  V.Data.Ref := AByRef;
  V.InternalType := AInternalType;

  if AType in IR_DATATYPE_FLOATS then begin
    if Length(FFloatRegisters) < FLOAT_REGISTERS then begin
      V.Data.Loc := dlRegister;
      V.Data.Imm := Length(FFloatRegisters);
      Insert(True, FFloatRegisters, Length(FFloatRegisters));
    end else
      AddToStack;
  end else if Length(FIntegerRegisters) < INTEGER_REGISTERS then begin
    V.Data.Loc := dlRegister;
    V.Data.Imm := Length(FIntegerRegisters);
    Insert(True, FIntegerRegisters, Length(FIntegerRegisters));
  end else
    AddToStack;

  FVariables[AName] := V;
  Insert(IRSlotKey(V.Data), FNamed, Length(FNamed));
  Result := True;
end;

function TTopazIRFunctionContext.SwapVariables(
  AVariables: TTopazIRVariables): TTopazIRVariables;
begin
  Result := FVariables;
  FVariables := AVariables;
end;

function TTopazIRFunctionContext.PushStackItem: SizeInt;
var
  i: SizeInt;
begin
  for i := Low(FStack) to High(FStack) do
    if not FStack[i] then begin
      FStack[i] := True;
      exit(i);
    end;

  Result := Length(FStack);
  SetLength(FStack, Result + 1);
  FStack[Result] := True;
end;

procedure TTopazIRFunctionContext.FreeStackItem(AID: SizeInt);
begin
  if (AID < 0) or (AID >= Length(FStack)) then
    exit;

  FStack[AID] := False;
end;

procedure TTopazIRFunctionContext.ReserveItem(var AData: TTopazIRData);
var
  RegLimit: UInt8;
  i: SizeInt;
  Regs: PBooleanArray;
begin
  if AData.Typ in IR_DATATYPE_FLOATS then begin
    RegLimit := FLOAT_REGISTERS;
    Regs := @FFloatRegisters;
  end else begin
    RegLimit := INTEGER_REGISTERS;
    Regs := @FIntegerRegisters;
  end;

  AData.Loc := dlRegister;
  AData.Ref := False;

  for i := 0 to High(Regs^) do
    if not Regs^[i] then begin
      Regs^[i] := True;
      AData.Imm := i;
      exit;
    end;

  if Length(Regs^) < RegLimit then begin
    AData.Imm := Length(Regs^);
    Insert(True, Regs^, AData.Imm);
  end else begin
    AData.Loc := dlStack;
    AData.Imm := PushStackItem;
  end;
end;

procedure TTopazIRFunctionContext.FreeItem(constref AData: TTopazIRData);
begin
  case AData.Loc of
    dlRegister:
      if AData.Typ in IR_DATATYPE_FLOATS then
        FFloatRegisters[AData.Imm] := False
      else
        FIntegerRegisters[AData.Imm] := False;
    dlStack:
      FStack[AData.Imm] := False;
  end;
end;

{ TTopazIRCompiler }

procedure TTopazIRCompiler.CompileVarConstDecl(
  AStmt: TTopazVarConstDeclStatement; const ACtx: TTopazIRFunctionContext);
var
  Decl: TTopazVarConstDeclStatement absolute AStmt;
  VType: Pointer;
  DVType: TTopazIRDataType;
  VNewData, VTmpData: TTopazIRData;
  Vrbl: TTopazIRVariable;
  Ins: TTopazIRInstruction;
begin
  if not Assigned(AStmt) then
    exit;

  if not Assigned(AStmt.Typ) and Assigned(AStmt.Expression) then begin
    VNewData := CompileExpr(AStmt.Expression, ACtx);
    if not ACtx.NewVar(AStmt.Name.Term, VNewData.Typ, nil, AStmt.IsConst, False) then
      raise ETopazSyntaxError.Create(AStmt.StartPos, AStmt.EndPos,
        secDuplicateIdentifier, [AStmt.Name.Term]);
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opStore,
      ACtx.GetVar(AStmt.Name.Term, AStmt).Data, VNewData));
    ACtx.FreeItem(VNewData);
    exit;
  end;

  VType := FEmitter.GetInternalType(AStmt.Typ, FModuleID);
  if FKernel then
    DVType := GetTypeKind(AStmt.Typ)
  else
    DVType := ObjectKindToIR(TTopazObjectKind(FVM.GetTypeKind(VType)));
  if DVType in IR_DATATYPE_ARRAYS then
    raise ETopazSyntaxError.Create(AStmt.StartPos, AStmt.EndPos, secCustom,
      [TopazMessage(tmGPUKernelsCannotAllocateLocalDynamicArrays)]);

  if not ACtx.NewVar(Decl.Name.Term, DVType, VType, Decl.IsConst, False) then
    raise ETopazSyntaxError.Create(
      Decl.StartPos,
      Decl.EndPos,
      secDuplicateIdentifier,
      [Decl.Name.Term]
    );

  if Assigned(Decl.Expression) then begin
    Vrbl := ACtx.GetVar(Decl.Name.Term, Decl);

    VNewData := CompileExpr(Decl.Expression, ACtx);
    VTmpData := TTopazIRData.Create(Vrbl.Data.Typ);
    ACtx.ReserveItem(VTmpData);
    Ins.Reset;

    if Vrbl.Data.Typ <> VNewData.Typ then begin
      Ins.Code := opCnv;
      Ins.Dest := VTmpData;
      Ins.Src1 := VNewData;
      ACtx.Instructions.Add(Ins);

      VNewData := VTmpData;
    end;

    Ins.Reset;
    Ins.Code := opStore;
    Ins.Dest := Vrbl.Data;
    Ins.Src1 := VNewData;
    ACtx.Instructions.Add(Ins);

    ACtx.FreeItem(VNewData);
  end else if DVType in [dtBoolean, dtInt32, dtUInt32, dtInt64, dtUInt64,
    dtSingle, dtDouble] then
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opStore,
      ACtx.GetVar(Decl.Name.Term, Decl).Data,
      TTopazIRData.Create(DVType, dlImmediate, 0)));
end;

function TTopazIRCompiler.FindExternal(const AExpr: TTopazExpression;
  const ACtx: TTopazIRFunctionContext; out AReturn: TTopazIRDataType;
  out AAddress: Pointer; out AParams: SizeInt): Boolean;
var
  Call: TTopazCallExpression;
  Name: UnicodeString;
  I: SizeInt;
begin
  Result := False;
  AReturn := dtInvalid;
  AAddress := nil;
  AParams := 0;
  if not Assigned(FLoop) or (AExpr.Kind <> ekCall) then
    exit;
  Call := TTopazCallExpression(AExpr);
  if Call.ArrayStyled or (Call.Callee.Kind <> ekVarConst) then
    exit;
  Name := TopazUpperCase(TTopazVarConstExpression(Call.Callee).Identifier.Term);
  with TTopazNativeLoop(FLoop) do
    for I := 0 to High(Callees) do
      if Callees[I].Name = Name then begin
        case Callees[I].ReturnKind of
          lkInteger: AReturn := dtInt32;
          lkDouble: AReturn := dtDouble;
          lkBoolean: AReturn := dtBoolean;
        end;
        AAddress := Callees[I].Address;
        AParams := Length(Callees[I].Params);
        exit(True);
      end;
end;

function TTopazIRCompiler.IsSelfCall(const AExpr: TTopazExpression;
  const ACtx: TTopazIRFunctionContext): Boolean;
var
  Call: TTopazCallExpression;
  Name: UnicodeString;
  I: SizeInt;
begin
  Result := False;
  if FKernel and (AExpr.Kind = ekCall) and
     not TTopazCallExpression(AExpr).ArrayStyled and
     (TTopazCallExpression(AExpr).Callee.Kind = ekVarConst) and
     (TopazUpperCase(TTopazVarConstExpression(
       TTopazCallExpression(AExpr).Callee).Identifier.Term) =
       TopazUpperCase(ACtx.Name)) and not ACtx.HasVar(TopazUpperCase(ACtx.Name)) then
    TopazKernelSelfCall := True;
  {$if defined(CPUX86_64) and defined(Windows)}
  if AExpr.Kind <> ekCall then
    exit;
  if FKernel then
    for I := 0 to High(ACtx.Params) do
      if not (ACtx.Params[I].Data.Typ in [dtInt32, dtInt64, dtDouble, dtBoolean]) then
        exit;
  Call := TTopazCallExpression(AExpr);
  if Call.ArrayStyled or (Call.Callee.Kind <> ekVarConst) or
     (ACtx.ReturnType = dtUnused) then
    exit;
  Name := TopazUpperCase(TTopazVarConstExpression(Call.Callee).Identifier.Term);
  Result := (Name = TopazUpperCase(ACtx.Name)) and not ACtx.HasVar(Name) and
    (Length(ACtx.Params) <= 4);
  {$endif}
end;

function IRCastCall(AExpr: TTopazExpression; out AType: TTopazIRDataType;
  out AArgument: TTopazExpression): Boolean;
var
  Call: TTopazCallExpression;
  Name: UnicodeString;
begin
  Result := False;
  AType := dtInvalid;
  AArgument := nil;
  if AExpr.Kind <> ekCall then
    exit;
  Call := TTopazCallExpression(AExpr);
  if Call.ArrayStyled or (Call.Callee.Kind <> ekVarConst) or not Assigned(Call.Arguments) then
    exit;
  Name := TopazUpperCase(TTopazVarConstExpression(Call.Callee).Identifier.Term);
  if Name = 'INTEGER' then
    AType := dtInt32
  else if Name = 'DOUBLE' then
    AType := dtDouble
  else if Name = 'LONGINTEGER' then
    AType := dtInt64
  else if Name = 'SINGLE' then
    AType := dtSingle
  else
    exit;
  if Call.Arguments.Kind <> ekPack then
    AArgument := Call.Arguments
  else if TTopazPackExpression(Call.Arguments).Elements.Count = 1 then
    AArgument := TTopazPackExpression(Call.Arguments).Elements[0];
  Result := Assigned(AArgument);
end;

function IRUnsignedCast(AExpr: TTopazExpression; out AWide: Boolean;
  out AArgument: TTopazExpression): Boolean;
var
  Call: TTopazCallExpression;
  Name: UnicodeString;
begin
  Result := False;
  AWide := False;
  AArgument := nil;
  if not Assigned(AExpr) or (AExpr.Kind <> ekCall) then
    exit;
  Call := TTopazCallExpression(AExpr);
  if Call.ArrayStyled or (Call.Callee.Kind <> ekVarConst) or not Assigned(Call.Arguments) then
    exit;
  Name := TopazUpperCase(TTopazVarConstExpression(Call.Callee).Identifier.Term);
  if Name = 'LONGNATURAL' then
    AWide := True
  else if Name <> 'NATURAL' then
    exit;
  if Call.Arguments.Kind <> ekPack then
    AArgument := Call.Arguments
  else if TTopazPackExpression(Call.Arguments).Elements.Count = 1 then
    AArgument := TTopazPackExpression(Call.Arguments).Elements[0];
  Result := Assigned(AArgument);
end;

function TTopazIRCompiler.CompileExpr(AExpr: TTopazExpression;
  const ACtx: TTopazIRFunctionContext): TTopazIRData;
var
  Instruction: TTopazIRInstruction;
  AsmResult: TTopazIRData;

  function AnalyzeAsmLength: Boolean;
  var
    Call: TTopazCallExpression;
    ArrayData: TTopazIRData;
  begin
    Result := False;
    if AExpr.Kind <> ekCall then
      exit;
    Call := TTopazCallExpression(AExpr);
    if Call.ArrayStyled or (Call.Callee.Kind <> ekVarConst) or
       (TopazUpperCase(TTopazVarConstExpression(Call.Callee).Identifier.Term) <> '__ASMLEN') then
      exit;
    ArrayData := CompileExpr(TTopazPackExpression(Call.Arguments).Elements[0], ACtx);
    if not (ArrayData.Typ in IR_DATATYPE_ARRAYS) then
      raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
        secCustom, [TopazMessage(tmSizeRequiresANumericGPUArray)]);
    AsmResult := TTopazIRData.Create(dtInt32);
    ACtx.ReserveItem(AsmResult);
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opArraySize, AsmResult, ArrayData));
    ACtx.FreeItem(ArrayData);
    Result := True;
  end;

  function CompileUnsigned(AOperand: TTopazExpression; AWide: Boolean): TTopazIRData;
  var
    Narrow: TTopazIRData;
  begin
    Result := CompileExpr(AOperand, ACtx);
    if not (Result.Typ in [dtInt32, dtInt64]) then
      raise ETopazSyntaxError.Create(AOperand.StartPos, AOperand.EndPos,
        secIllegalExpression, []);
    if AWide or (Result.Typ = dtInt32) then
      exit;
    Narrow := TTopazIRData.Create(dtInt32);
    ACtx.ReserveItem(Narrow);
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opCnv, Narrow, Result));
    ACtx.FreeItem(Result);
    Result := Narrow;
  end;

  function UnsignedOperands(AValue: TTopazExpression; out ALeft, ARight: TTopazExpression;
    out AWide: Boolean): Boolean;
  var
    RightWide: Boolean;
  begin
    Result := not FKernel and (AValue.Kind = ekBinary) and
      IRUnsignedCast(TTopazBinaryExpression(AValue).Left, AWide, ALeft) and
      IRUnsignedCast(TTopazBinaryExpression(AValue).Right, RightWide, ARight) and
      (AWide = RightWide);
  end;

  function AnalyzeUnsignedDivision(AValue: TTopazExpression; ATarget: TTopazIRDataType): Boolean;
  var
    Left, Right: TTopazExpression;
    Wide: Boolean;
    Operands: array[0..1] of TTopazIRData;
    Extended_: TTopazIRData;
    Division: TTopazIRInstruction;
    I: Integer;
  begin
    Result := UnsignedOperands(AValue, Left, Right, Wide) and
      (TTopazBinaryExpression(AValue).Operation.Kind in [stkDivI, stkMod]) and
      (ATarget in [dtInt32, dtInt64]) and (Wide = (ATarget = dtInt64));
    if not Result then
      exit;
    Operands[0] := CompileUnsigned(Left, Wide);
    Operands[1] := CompileUnsigned(Right, Wide);
    for I := 0 to 1 do begin
      if Operands[I].Typ <> dtInt64 then begin
        Extended_ := TTopazIRData.Create(dtInt64);
        ACtx.ReserveItem(Extended_);
        ACtx.Instructions.Add(TTopazIRInstruction.Create(opCnv, Extended_, Operands[I]));
        ACtx.FreeItem(Operands[I]);
        Operands[I] := Extended_;
      end;
      if not Wide then begin
        Extended_ := TTopazIRData.Create(dtInt64);
        ACtx.ReserveItem(Extended_);
        ACtx.Instructions.Add(TTopazIRInstruction.Create(opAnd, Extended_, Operands[I],
          TTopazIRData.Create(dtInt64, dlImmediate, $FFFFFFFF)));
        ACtx.FreeItem(Operands[I]);
        Operands[I] := Extended_;
      end;
    end;
    AsmResult := TTopazIRData.Create(dtInt64);
    ACtx.ReserveItem(AsmResult);
    if TTopazBinaryExpression(AValue).Operation.Kind = stkDivI then
      Division := TTopazIRInstruction.Create(opDiv, AsmResult, Operands[0], Operands[1])
    else
      Division := TTopazIRInstruction.Create(opMod, AsmResult, Operands[0], Operands[1]);
    Division.Unsigned := True;
    ACtx.Instructions.Add(Division);
    ACtx.FreeItem(Operands[0]);
    ACtx.FreeItem(Operands[1]);
    if ATarget = dtInt32 then begin
      Extended_ := TTopazIRData.Create(dtInt32);
      ACtx.ReserveItem(Extended_);
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opCnv, Extended_, AsmResult));
      ACtx.FreeItem(AsmResult);
      AsmResult := Extended_;
    end;
  end;

  function AnalyzeCast: Boolean;
  var
    Target: TTopazIRDataType;
    Argument: TTopazExpression;
    Value: TTopazIRData;
  begin
    Result := IRCastCall(AExpr, Target, Argument);
    if not Result then
      exit;
    if AnalyzeUnsignedDivision(Argument, Target) then
      exit;
    Value := CompileExpr(Argument, ACtx);
    if not (Value.Typ in [dtInt32, dtInt64, dtSingle, dtDouble]) then
      raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
        secIllegalExpression, []);
    if Value.Typ = Target then begin
      AsmResult := Value;
      exit;
    end;
    AsmResult := TTopazIRData.Create(Target);
    ACtx.ReserveItem(AsmResult);
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opCnv, AsmResult, Value));
    ACtx.FreeItem(Value);
  end;

  procedure AnalyzePack;
  var
    Pack: TTopazPackExpression absolute AExpr;
    i: SizeInt;
  begin
    for i := 0 to Pack.Elements.Count - 1 do
      Result := CompileExpr(Pack.Elements[i], ACtx);
  end;

  procedure AnalyzeVarConst;
  var
    VC: TTopazVarConstExpression absolute AExpr;
    Vrbl: TTopazIRVariable;
  begin
    Vrbl := ACtx.GetVar(VC.Identifier.Term, VC);
    Result := TTopazIRData.Create(Vrbl.Data.Typ);
    ACtx.ReserveItem(Result);
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opLoad, Result, Vrbl.Data));
  end;

  procedure AnalyzeUnary;
  var
    Unary: TTopazUnaryExpression absolute AExpr;
    LData: TTopazIRData;
    TargetTyp: TTopazIRDataType;
  begin
    LData := CompileExpr(Unary.Operand, ACtx);

    if LData.Typ in IR_DATATYPE_ARRAYS then
      raise ETopazSyntaxError.Create(Unary.StartPos, Unary.EndPos, secCustom,
        [TopazMessage(tmGPUArraysDoNotSupportUnaryArithmetic)]);
    if Unary.Operation.Kind = stkPlus then begin
      Result := LData;
      exit;
    end;

    case Unary.Operation.Kind of
      stkMinus:
        if not (LData.Typ in [dtInt32, dtInt64, dtSingle, dtDouble]) then
          raise ETopazSyntaxError.Create(Unary.StartPos, Unary.EndPos,
            secIllegalExpression, []);
      stkNot:
        if not (LData.Typ in [dtInt32, dtInt64, dtBoolean]) then
          raise ETopazSyntaxError.Create(Unary.StartPos, Unary.EndPos,
            secIllegalExpression, []);
    end;

    Instruction.Src1 := LData;
    TargetTyp := GetExpressionDataType(Unary, ACtx);
    Instruction.Dest.Typ := TargetTyp;
    ACtx.ReserveItem(Instruction.Dest);

    case Unary.Operation.Kind of
      stkMinus:
        Instruction.Code := opNeg;
      stkNot:
        Instruction.Code := opNot;
      else
        raise ETopazSyntaxError.Create(Unary.StartPos, Unary.EndPos,
          secIllegalExpression, []);
    end;

    ACtx.Instructions.Add(Instruction);
    ACtx.FreeItem(LData);
    Result := Instruction.Dest;
  end;

  procedure AnalyzeBinary;
  var
    Binary: TTopazBinaryExpression absolute AExpr;
    LData, RData: TTopazIRData;
    TargetTyp, OperandTyp, RightTyp: TTopazIRDataType;
    JumpIndex, JumpTarget: SizeInt;
    JumpCode: TTopazIROpCode;

    procedure ConvertOperand(var AData: TTopazIRData; AType: TTopazIRDataType);
    begin
      if AData.Typ = AType then
        exit;
      Instruction := TTopazIRInstruction.Create(opCnv,
        TTopazIRData.Create(AType), AData);
      ACtx.ReserveItem(Instruction.Dest);
      ACtx.Instructions.Add(Instruction);
      ACtx.FreeItem(AData);
      AData := Instruction.Dest;
    end;

    function IsComparison(AOperator: TTopazSourceTokenKind): Boolean;
    begin
      Result := AOperator in [stkEqual, stkNotEqual, stkDifference,
        stkLess, stkLessEqual, stkGreater, stkGreaterEqual];
    end;

    procedure AnalyzeComparison;
    begin
      if (LData.Typ in [dtSingle, dtDouble]) or
         (RData.Typ in [dtSingle, dtDouble]) then
        OperandTyp := dtDouble
      else if (LData.Typ = dtBoolean) and (RData.Typ = dtBoolean) then
        OperandTyp := dtBoolean
      else if (LData.Typ in [dtInt32, dtInt64]) and
              (RData.Typ in [dtInt32, dtInt64]) then
        OperandTyp := dtInt64
      else
        raise ETopazSyntaxError.Create(Binary.StartPos, Binary.EndPos,
          secIllegalExpression, []);

      ConvertOperand(LData, OperandTyp);
      ConvertOperand(RData, OperandTyp);
      Result := TTopazIRData.Create(dtBoolean);
      ACtx.ReserveItem(Result);
      case Binary.Operation.Kind of
        stkEqual:
          Instruction.Code := opCmpEqual;
        stkNotEqual, stkDifference:
          Instruction.Code := opCmpNotEqual;
        stkLess:
          Instruction.Code := opCmpLess;
        stkLessEqual:
          Instruction.Code := opCmpLessEqual;
        stkGreater:
          Instruction.Code := opCmpGreater;
        stkGreaterEqual:
          Instruction.Code := opCmpGreaterEqual;
        else
          raise ETopazSyntaxError.Create(Binary.StartPos, Binary.EndPos,
            secIllegalExpression, []);
      end;
      Instruction.Dest := Result;
      Instruction.Src1 := LData;
      Instruction.Src2 := RData;
      ACtx.Instructions.Add(Instruction);
    end;

    procedure AnalyzeShortCircuit;
    var
      Zero: TTopazIRData;
    begin
      if (LData.Typ = dtBoolean) and (RightTyp = dtBoolean) then
        TargetTyp := dtBoolean
      else
        raise ETopazSyntaxError.Create(Binary.StartPos, Binary.EndPos,
          secIllegalExpression, []);

      ConvertOperand(LData, TargetTyp);
      Result := TTopazIRData.Create(TargetTyp);
      ACtx.ReserveItem(Result);
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opLoad, Result, LData));

      Zero := TTopazIRData.Create(TargetTyp, dlImmediate, 0);
      if Binary.Operation.Kind = stkAnd then
        JumpCode := opJumpEqual
      else
        JumpCode := opJumpNotEqual;
      JumpIndex := ACtx.Instructions.Size;
      ACtx.Instructions.Add(TTopazIRInstruction.Create(JumpCode,
        Default(TTopazIRData), LData, Zero));

      RData := CompileExpr(Binary.Right, ACtx);
      ConvertOperand(RData, TargetTyp);
      if Binary.Operation.Kind = stkAnd then
        Instruction.Code := opAnd
      else
        Instruction.Code := opOr;
      Instruction.Dest := Result;
      Instruction.Src1 := LData;
      Instruction.Src2 := RData;
      ACtx.Instructions.Add(Instruction);
      JumpTarget := ACtx.Instructions.Size;
      Instruction := ACtx.Instructions[JumpIndex];
      Instruction.Dest.Imm := JumpTarget;
      ACtx.Instructions[JumpIndex] := Instruction;

      ACtx.FreeItem(LData);
      ACtx.FreeItem(RData);
    end;

  var
    LeftArgument, RightArgument: TTopazExpression;
    Wide: Boolean;
    Last: TTopazIRInstruction;
  begin
    if IsComparison(Binary.Operation.Kind) and
       UnsignedOperands(AExpr, LeftArgument, RightArgument, Wide) then begin
      LData := CompileUnsigned(LeftArgument, Wide);
      RData := CompileUnsigned(RightArgument, Wide);
      AnalyzeComparison;
      Last := ACtx.Instructions[ACtx.Instructions.Size - 1];
      Last.Unsigned := True;
      ACtx.Instructions[ACtx.Instructions.Size - 1] := Last;
      ACtx.FreeItem(LData);
      ACtx.FreeItem(RData);
      exit;
    end;

    LData := CompileExpr(Binary.Left, ACtx);

    if (Binary.Operation.Kind in [stkAnd, stkOr]) and
       (LData.Typ = dtBoolean) and
       (GetExpressionDataType(Binary.Right, ACtx) = dtBoolean) then begin
      RightTyp := GetExpressionDataType(Binary.Right, ACtx);
      AnalyzeShortCircuit;
      exit;
    end;

    RData := CompileExpr(Binary.Right, ACtx);
    if (LData.Typ in IR_DATATYPE_ARRAYS) or (RData.Typ in IR_DATATYPE_ARRAYS) then
      raise ETopazSyntaxError.Create(Binary.StartPos, Binary.EndPos, secCustom,
        [TopazMessage(tmGPUArraysDoNotSupportScalarBinary)]);
    TargetTyp := GetExpressionDataType(Binary, ACtx);

    if IsComparison(Binary.Operation.Kind) then begin
      AnalyzeComparison;
      ACtx.FreeItem(LData);
      ACtx.FreeItem(RData);
      exit;
    end;

    if Binary.Operation.Kind in [stkShl, stkShr] then begin
      if not (LData.Typ in [dtInt32, dtInt64]) or
         not (RData.Typ in [dtInt32, dtInt64]) then
        raise ETopazSyntaxError.Create(Binary.StartPos, Binary.EndPos,
          secIllegalExpression, []);
      TargetTyp := LData.Typ;
      ConvertOperand(RData, dtInt64);
    end else if Binary.Operation.Kind in [stkAnd, stkOr, stkXor] then begin
      if (LData.Typ = dtBoolean) and (RData.Typ = dtBoolean) then
        TargetTyp := dtBoolean
      else if (LData.Typ in [dtInt32, dtInt64]) and
              (RData.Typ in [dtInt32, dtInt64]) then begin
        if (LData.Typ = dtInt32) and (RData.Typ = dtInt32) then
          TargetTyp := dtInt32
        else
          TargetTyp := dtInt64;
      end else
        raise ETopazSyntaxError.Create(Binary.StartPos, Binary.EndPos,
          secIllegalExpression, []);
    end;

    if (TargetTyp = dtSingle) and
       ((LData.Typ <> dtSingle) or (RData.Typ <> dtSingle)) then
      raise ETopazSyntaxError.Create(Binary.StartPos, Binary.EndPos, secCustom,
        [TopazMessage(tmMixedSingleAndIntegerNativeArithmeticIs)]);

    if not (Binary.Operation.Kind in [stkShl, stkShr]) then begin
      ConvertOperand(LData, TargetTyp);
      ConvertOperand(RData, TargetTyp);
    end;

    Result.Typ := TargetTyp;
    ACtx.ReserveItem(Result);
    Instruction.Dest := Result;
    Instruction.Src1 := LData;
    Instruction.Src2 := RData;

    case Binary.Operation.Kind of
      stkPlus:
        Instruction.Code := opAdd;
      stkMinus:
        Instruction.Code := opSub;
      stkAsterisk:
        Instruction.Code := opMul;
      stkDivI, stkDivR:
        Instruction.Code := opDiv;
      stkMod:
        Instruction.Code := opMod;
      stkPower:
        Instruction.Code := opPow;
      stkAnd:
        Instruction.Code := opAnd;
      stkOr:
        Instruction.Code := opOr;
      stkXor:
        Instruction.Code := opXor;
      stkShl:
        Instruction.Code := opShl;
      stkShr:
        Instruction.Code := opShr;
      else
        raise ETopazSyntaxError.Create(Binary.StartPos, Binary.EndPos, secIllegalExpression, []);
    end;

    ACtx.Instructions.Add(Instruction);
    ACtx.FreeItem(LData);
    ACtx.FreeItem(RData);
  end;

  procedure AnalyzeAssignment;
  var
    Asgn: TTopazAssignmentExpression absolute AExpr;
    VNewData, VTmpData: TTopazIRData;
    Vrbl: TTopazIRVariable;
    Ins: TTopazIRInstruction;
    Op: TTopazIROpCode = opNone;
  begin
    Vrbl := ACtx.GetVar(Asgn.Identifier.Term, Asgn);
    VNewData := CompileExpr(Asgn.Value, ACtx);

    if Vrbl.Data.Typ in IR_DATATYPE_ARRAYS then begin
      if (Vrbl.Name <> 'RESULT') or (Asgn.Operation.Kind <> stkAssign) or
         (VNewData.Typ <> Vrbl.Data.Typ) then
        raise ETopazSyntaxError.Create(Asgn.StartPos, Asgn.EndPos, secCustom,
          [TopazMessage(tmOnlyAssignmentOfAMatchingArrayTo)]);
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opArrayCopy,
        Vrbl.Data, VNewData));
      ACtx.FreeItem(VNewData);
      Result := Vrbl.Data;
      exit;
    end;
    if VNewData.Typ in IR_DATATYPE_ARRAYS then
      raise ETopazSyntaxError.Create(Asgn.StartPos, Asgn.EndPos, secCustom,
        [TopazMessage(tmAGPUArrayCannotBeAssignedTo)]);

    if Asgn.Operation.Kind <> stkAssign then begin
      if (Vrbl.Data.Typ = dtSingle) and (VNewData.Typ <> dtSingle) then
        raise ETopazSyntaxError.Create(Asgn.StartPos, Asgn.EndPos, secCustom,
          [TopazMessage(tmMixedSingleCompoundNativeArithmeticIsNot)]);
      case Asgn.Operation.Kind of
        stkPlusEqual:
          Op := opAdd;
        stkMinusEqual:
          Op := opSub;
        stkAsteriskEqual:
          Op := opMul;
        stkDivEqual:
          Op := opDiv;
        stkShlEqual:
          Op := opShl;
        stkShrEqual:
          Op := opShr;
        stkPowEqual:
          Op := opPow;
        else
          raise ETopazSyntaxError.Create(Asgn.StartPos, Asgn.EndPos,
            secIllegalExpression, []);
      end;

      if VNewData.Typ <> Vrbl.Data.Typ then begin
        VTmpData := TTopazIRData.Create(Vrbl.Data.Typ);
        ACtx.ReserveItem(VTmpData);
        Ins.Reset;
        Ins.Code := opCnv;
        Ins.Dest := VTmpData;
        Ins.Src1 := VNewData;
        ACtx.Instructions.Add(Ins);
        ACtx.FreeItem(VNewData);
        VNewData := VTmpData;
      end;

      VTmpData := TTopazIRData.Create(Vrbl.Data.Typ);
      ACtx.ReserveItem(VTmpData);
      Ins.Reset;
      Ins.Code := Op;
      Ins.Dest := VTmpData;
      Ins.Src1 := Vrbl.Data;
      Ins.Src2 := VNewData;
      ACtx.Instructions.Add(Ins);
      ACtx.FreeItem(VNewData);

      Ins.Reset;
      Ins.Code := opStore;
      Ins.Dest := Vrbl.Data;
      Ins.Src1 := VTmpData;
      ACtx.Instructions.Add(Ins);
      ACtx.FreeItem(VTmpData);

      exit;
    end else if Vrbl.Data.Typ <> VNewData.Typ then begin
      VTmpData := TTopazIRData.Create(Vrbl.Data.Typ);
      ACtx.ReserveItem(VTmpData);
      Ins.Reset;
      Ins.Code := opCnv;
      Ins.Dest := VTmpData;
      Ins.Src1 := VNewData;
      ACtx.Instructions.Add(Ins);
      ACtx.FreeItem(VNewData);
      VNewData := VTmpData;
    end;

    Ins.Reset;
    Ins.Code := opStore;
    Ins.Dest := Vrbl.Data;
    Ins.Src1 := VNewData;
    ACtx.Instructions.Add(Ins);
    ACtx.FreeItem(VNewData);
  end;

  function ArrayCallIndex(ACall: TTopazCallExpression): TTopazExpression;
  var
    Pack: TTopazPackExpression;
  begin
    if not Assigned(ACall.Arguments) or (ACall.Arguments.Kind <> ekPack) then
      raise ETopazSyntaxError.Create(ACall.StartPos, ACall.EndPos,
        secCustom, [TopazMessage(tmGPUArrayIndexingRequiresOneIndex)]);
    Pack := TTopazPackExpression(ACall.Arguments);
    if Pack.Elements.Count <> 1 then
      raise ETopazSyntaxError.Create(ACall.StartPos, ACall.EndPos,
        secCustom, [TopazMessage(tmGPUArrayIndexingRequiresOneIndex)]);
    Result := Pack.Elements[0];
  end;

  procedure AnalyzeExternalCall(AReturn: TTopazIRDataType; AAddress: Pointer);
  var
    Call: TTopazCallExpression absolute AExpr;
    Values: array of TTopazIRData;
    Target: TTopazIRData;
    K: SizeInt;
  begin
    Values := nil;
    if Assigned(Call.Arguments) then
      if Call.Arguments.Kind = ekPack then begin
        SetLength(Values, TTopazPackExpression(Call.Arguments).Elements.Count);
        for K := 0 to High(Values) do
          Values[K] := CompileExpr(TTopazPackExpression(Call.Arguments).Elements[K], ACtx);
      end else
        Values := [CompileExpr(Call.Arguments, ACtx)];
    for K := 0 to High(Values) do begin
      Target := TTopazIRData.Create(Values[K].Typ, dlImmediate, K);
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opSelfArg, Target, Values[K]));
    end;
    for K := 0 to High(Values) do
      ACtx.FreeItem(Values[K]);
    Result := TTopazIRData.Create(AReturn);
    ACtx.ReserveItem(Result);
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opCallAddress, Result,
      TTopazIRData.Create(dtInt64, dlImmediate, UInt64(PtrUInt(AAddress)))));
  end;

  procedure AnalyzeSelfCall;
  var
    Call: TTopazCallExpression absolute AExpr;
    Arguments: array of TTopazExpression;
    Values: array of TTopazIRData;
    Converted, Target: TTopazIRData;
    Pack: TTopazPackExpression;
    K: SizeInt;
  begin
    Arguments := nil;
    if Assigned(Call.Arguments) then
      if Call.Arguments.Kind = ekPack then begin
        Pack := TTopazPackExpression(Call.Arguments);
        SetLength(Arguments, Pack.Elements.Count);
        for K := 0 to Pack.Elements.Count - 1 do
          Arguments[K] := Pack.Elements[K];
      end else
        Arguments := [Call.Arguments];
    if Length(Arguments) <> Length(ACtx.Params) then
      raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
        secIllegalExpression, []);

    SetLength(Values, Length(Arguments));
    for K := 0 to High(Arguments) do begin
      Values[K] := CompileExpr(Arguments[K], ACtx);
      if Values[K].Typ <> ACtx.Params[K].Data.Typ then begin
        if not (((Values[K].Typ in [dtInt32, dtInt64]) and
           (ACtx.Params[K].Data.Typ in [dtInt32, dtInt64, dtDouble]))) then
          raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
            secIllegalExpression, []);
        Converted := TTopazIRData.Create(ACtx.Params[K].Data.Typ);
        ACtx.ReserveItem(Converted);
        ACtx.Instructions.Add(TTopazIRInstruction.Create(opCnv, Converted, Values[K]));
        ACtx.FreeItem(Values[K]);
        Values[K] := Converted;
      end;
    end;

    for K := 0 to High(Values) do begin
      Target := TTopazIRData.Create(Values[K].Typ, dlImmediate, K);
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opSelfArg, Target, Values[K]));
    end;
    for K := 0 to High(Values) do
      ACtx.FreeItem(Values[K]);

    Result := TTopazIRData.Create(ACtx.ReturnType);
    ACtx.ReserveItem(Result);
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opSelfCall, Result));
  end;

  procedure AnalyzeArrayCall;
  var
    Call: TTopazCallExpression absolute AExpr;
    ArrayData, IndexData: TTopazIRData;
    Member: TTopazRetrieveExpression;
  begin
    if not (FKernel or FArrayParams) then
      raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
        secIllegalExpression, []);
    if Call.ArrayStyled then begin
      ArrayData := CompileExpr(Call.Callee, ACtx);
      if not (ArrayData.Typ in IR_DATATYPE_ARRAYS) then
        raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
          secCustom, [TopazMessage(tmGPUIndexingRequiresANumericArray)]);
      IndexData := CompileExpr(ArrayCallIndex(Call), ACtx);
      if not (IndexData.Typ in [dtInt32, dtInt64]) then
        raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
          secCustom, [TopazMessage(tmGPUArrayIndexMustBeASigned)]);
      Result := TTopazIRData.Create(IRArrayElementType(ArrayData.Typ));
      ACtx.ReserveItem(Result);
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opArrayRead,
        Result, ArrayData, IndexData));
      ACtx.FreeItem(ArrayData);
      ACtx.FreeItem(IndexData);
    end else if Call.Callee.Kind = ekRetrieve then begin
      Member := TTopazRetrieveExpression(Call.Callee);
      if (TopazUpperCase(Member.Identifier.Term) <> 'SIZE') or
         not Assigned(Call.Arguments) or (Call.Arguments.Kind <> ekPack) or
         (TTopazPackExpression(Call.Arguments).Elements.Count <> 0) then
        raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
          secCustom, [TopazMessage(tmOnlySizeIsSupportedOnGPUArrays)]);
      ArrayData := CompileExpr(Member.Element, ACtx);
      if not (ArrayData.Typ in IR_DATATYPE_ARRAYS) then
        raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
          secCustom, [TopazMessage(tmSizeRequiresANumericGPUArray)]);
      Result := TTopazIRData.Create(dtInt32);
      ACtx.ReserveItem(Result);
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opArraySize,
        Result, ArrayData));
      ACtx.FreeItem(ArrayData);
    end else
      raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
        secIllegalExpression, []);
  end;

  procedure CompileCallExpression;
  var
    ReturnTyp: TTopazIRDataType;
    Address: Pointer;
    ParamCount: SizeInt;
    Call: TTopazCallExpression;
    Member: TTopazRetrieveExpression;
    ArrayData, Value, Target: TTopazIRData;
  begin
    Call := TTopazCallExpression(AExpr);
    if Call.ArrayStyled then begin
      AnalyzeArrayCall;
      exit;
    end;
    if Call.Callee.Kind = ekRetrieve then begin
      Member := TTopazRetrieveExpression(Call.Callee);
      if TopazUpperCase(Member.Identifier.Term) <> 'ADD' then begin
        AnalyzeArrayCall;
        exit;
      end;
      ArrayData := CompileExpr(Member.Element, ACtx);
      Value := CompileExpr(ArrayCallIndex(Call), ACtx);
      if ArrayData.Typ = dtArrayDouble then
        Address := NativeArrayAddDoubleHelper
      else
        Address := NativeArrayAddIntegerHelper;
      if not Assigned(Address) then
        raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
          secIllegalExpression, []);
      Target := TTopazIRData.Create(ArrayData.Typ, dlImmediate, 0);
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opSelfArg, Target, ArrayData));
      Target := TTopazIRData.Create(Value.Typ, dlImmediate, 1);
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opSelfArg, Target, Value));
      ACtx.FreeItem(ArrayData);
      ACtx.FreeItem(Value);
      Result := TTopazIRData.Create(dtInt64);
      ACtx.ReserveItem(Result);
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opCallAddress, Result,
        TTopazIRData.Create(dtInt64, dlImmediate, UInt64(PtrUInt(Address)))));
      ACtx.FreeItem(Result);
      exit;
    end;
    if FindExternal(AExpr, ACtx, ReturnTyp, Address, ParamCount) then
      AnalyzeExternalCall(ReturnTyp, Address)
    else
      raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
        secIllegalExpression, []);
  end;

  procedure AnalyzeArrayAssignment;
  var
    Assignment: TTopazComplexAssignmentExpression absolute AExpr;
    Call: TTopazCallExpression;
    Variable: TTopazIRVariable;
    IndexData, ValueData, Converted: TTopazIRData;
  begin
    if not FKernel or (Assignment.Element.Kind <> ekCall) then
      raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
        secIllegalExpression, []);
    Call := TTopazCallExpression(Assignment.Element);
    if not Call.ArrayStyled or (Call.Callee.Kind <> ekVarConst) then
      raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
        secCustom, [TopazMessage(tmGPUArrayWritesRequireAnArrayVariable)]);
    Variable := ACtx.GetVar(TTopazVarConstExpression(Call.Callee).Identifier.Term,
      Call.Callee);
    if not (Variable.Data.Typ in IR_DATATYPE_ARRAYS) or
       (Variable.Name <> 'RESULT') then
      raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
        secCustom, [TopazMessage(tmGPUArrayWritesAreSupportedOnlyOn)]);
    if Assignment.Operation.Kind <> stkAssign then
      raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
        secCustom, [TopazMessage(tmGPUArrayCompoundAssignmentsAreNotSupported)]);
    IndexData := CompileExpr(ArrayCallIndex(Call), ACtx);
    if not (IndexData.Typ in [dtInt32, dtInt64]) then
      raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
        secCustom, [TopazMessage(tmGPUArrayIndexMustBeASigned)]);
    ValueData := CompileExpr(Assignment.Value, ACtx);
    if ValueData.Typ <> IRArrayElementType(Variable.Data.Typ) then begin
      if not (ValueData.Typ in [dtInt32, dtInt64, dtSingle, dtDouble]) then
        raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
          secIllegalExpression, []);
      Converted := TTopazIRData.Create(IRArrayElementType(Variable.Data.Typ));
      ACtx.ReserveItem(Converted);
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opCnv, Converted, ValueData));
      ACtx.FreeItem(ValueData);
      ValueData := Converted;
    end;
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opArrayWrite,
      Variable.Data, IndexData, ValueData));
    ACtx.FreeItem(IndexData);
    ACtx.FreeItem(ValueData);
    Result := Default(TTopazIRData);
  end;

  procedure AnalyzeGPUIntrinsic;
  var
    Call: TTopazCallExpression absolute AExpr;
    Arguments: TTopazPackExpression;
    FunctionName: UnicodeString;
    ArrayA, ArrayB, ResultArray: TTopazIRData;
    ResultVariable: TTopazIRVariable;
    ElementType: TTopazIRDataType;
    LengthData, IndexData, Accumulator, ValueA, ValueB, Product,
      NextValue, NData, RowData, ColumnData, KData, SumData,
      LeftIndex, RightIndex, OutputIndex: TTopazIRData;
    Jump, Jump2, Jump3, Jump4, SkipJump, LoopStart, LoopEnd, Branch: SizeInt;
    ImmediateZero, ImmediateOne, ImmediateTwo, ImmediateFour,
      ImmediateNine: TTopazIRData;

    function NewTemp(AType: TTopazIRDataType): TTopazIRData;
    begin
      Result := TTopazIRData.Create(AType);
      ACtx.ReserveItem(Result);
    end;

    procedure EmitStore(const ADest, AValue: TTopazIRData);
    begin
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opStore, ADest, AValue));
    end;

    procedure EmitJump(ACode: TTopazIROpCode; const ALeft, ARight: TTopazIRData;
      out AIndex: SizeInt);
    begin
      AIndex := ACtx.Instructions.Size;
      ACtx.Instructions.Add(TTopazIRInstruction.Create(ACode,
        Default(TTopazIRData), ALeft, ARight));
    end;

    procedure PatchJump(AIndex, ATarget: SizeInt);
    var
      JumpInstruction: TTopazIRInstruction;
    begin
      JumpInstruction := ACtx.Instructions[AIndex];
      JumpInstruction.Dest.Imm := ATarget;
      ACtx.Instructions[AIndex] := JumpInstruction;
    end;

    function ReadArray(const AArray: TTopazIRData;
      const AIndex: TTopazIRData): TTopazIRData;
    begin
      Result := NewTemp(ElementType);
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opArrayRead,
        Result, AArray, AIndex));
    end;

    procedure WriteCrossComponent(AOutputIndex, ALeftA, ALeftB,
      ARightA, ARightB: SizeInt);
    var
      AIndex1, AIndex2, BIndex1, BIndex2: TTopazIRData;
      AValue1, AValue2, BValue1, BValue2: TTopazIRData;
      Product1, Product2, Difference: TTopazIRData;
    begin
      AIndex1 := TTopazIRData.Create(dtInt32, dlImmediate, ALeftA);
      AIndex2 := TTopazIRData.Create(dtInt32, dlImmediate, ALeftB);
      BIndex1 := TTopazIRData.Create(dtInt32, dlImmediate, ARightA);
      BIndex2 := TTopazIRData.Create(dtInt32, dlImmediate, ARightB);
      AValue1 := ReadArray(ArrayA, AIndex1);
      AValue2 := ReadArray(ArrayA, AIndex2);
      BValue1 := ReadArray(ArrayB, BIndex1);
      BValue2 := ReadArray(ArrayB, BIndex2);
      Product1 := NewTemp(ElementType);
      Product2 := NewTemp(ElementType);
      Difference := NewTemp(ElementType);
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opMul, Product1,
        AValue1, BValue2));
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opMul, Product2,
        AValue2, BValue1));
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opSub, Difference,
        Product1, Product2));
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opArrayWrite,
        ResultArray, TTopazIRData.Create(dtInt32, dlImmediate, AOutputIndex),
        Difference));
      ACtx.FreeItem(AValue1);
      ACtx.FreeItem(AValue2);
      ACtx.FreeItem(BValue1);
      ACtx.FreeItem(BValue2);
      ACtx.FreeItem(Product1);
      ACtx.FreeItem(Product2);
      ACtx.FreeItem(Difference);
    end;

  begin
    if not FKernel or Call.ArrayStyled or (Call.Callee.Kind <> ekVarConst) or
       not Assigned(Call.Arguments) or (Call.Arguments.Kind <> ekPack) then
      raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
        secIllegalExpression, []);
    FunctionName := TopazUpperCase(
      TTopazVarConstExpression(Call.Callee).Identifier.Term);
    if (FunctionName <> 'DOT') and (FunctionName <> 'CROSS') and
       (FunctionName <> 'MATRIXMULTIPLY') then
      raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
        secIllegalExpression, []);
    Arguments := TTopazPackExpression(Call.Arguments);
    if Arguments.Elements.Count <> 2 then
      raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
        secCustom, [TopazMessage(tmRequiresTwoArrayArguments, [FunctionName])]);
    ArrayA := CompileExpr(Arguments.Elements[0], ACtx);
    ArrayB := CompileExpr(Arguments.Elements[1], ACtx);
    if not (ArrayA.Typ in IR_DATATYPE_ARRAYS) or
       (ArrayB.Typ <> ArrayA.Typ) then
      raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
        secCustom, [TopazMessage(tmRequiresMatchingNumericArrays, [FunctionName])]);
    ElementType := IRArrayElementType(ArrayA.Typ);

    if FunctionName = 'DOT' then begin
      LengthData := NewTemp(dtInt32);
      IndexData := NewTemp(dtInt32);
      Accumulator := NewTemp(ElementType);
      ValueA := NewTemp(ElementType);
      ValueB := NewTemp(ElementType);
      Product := NewTemp(ElementType);
      NextValue := NewTemp(ElementType);
      ImmediateZero := TTopazIRData.Create(ElementType, dlImmediate, 0);
      ImmediateOne := TTopazIRData.Create(dtInt32, dlImmediate, 1);
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opArraySize,
        LengthData, ArrayA));
      EmitStore(IndexData, TTopazIRData.Create(dtInt32, dlImmediate, 0));
      EmitStore(Accumulator, ImmediateZero);
      LoopStart := ACtx.Instructions.Size;
      EmitJump(opJumpGreaterEqual, IndexData, LengthData, Jump);
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opArrayRead,
        ValueA, ArrayA, IndexData));
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opArrayRead,
        ValueB, ArrayB, IndexData));
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opMul, Product,
        ValueA, ValueB));
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opAdd, NextValue,
        Accumulator, Product));
      EmitStore(Accumulator, NextValue);
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opAdd, IndexData,
        IndexData, ImmediateOne));
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opJump,
        TTopazIRData.Create(dtUnused, dlImmediate, LoopStart)));
      PatchJump(Jump, ACtx.Instructions.Size);
      ACtx.FreeItem(ArrayA);
      ACtx.FreeItem(ArrayB);
      ACtx.FreeItem(LengthData);
      ACtx.FreeItem(IndexData);
      ACtx.FreeItem(ValueA);
      ACtx.FreeItem(ValueB);
      ACtx.FreeItem(Product);
      ACtx.FreeItem(NextValue);
      Result := Accumulator;
      exit;
    end;

    if not ACtx.Variables.FindOnly('RESULT', ResultVariable) or
       (ResultVariable.Data.Typ <> ArrayA.Typ) then
      raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
        secCustom, [TopazMessage(tmMustReturnAMatchingNumericArray, [FunctionName])]);
    ResultArray := ResultVariable.Data;

    if FunctionName = 'CROSS' then begin
      WriteCrossComponent(0, 1, 2, 1, 2);
      WriteCrossComponent(1, 2, 0, 2, 0);
      WriteCrossComponent(2, 0, 1, 0, 1);
      ACtx.FreeItem(ArrayA);
      ACtx.FreeItem(ArrayB);
      Result := ResultArray;
      exit;
    end;

    LengthData := NewTemp(dtInt32);
    NData := NewTemp(dtInt32);
    RowData := NewTemp(dtInt32);
    ColumnData := NewTemp(dtInt32);
    KData := NewTemp(dtInt32);
    SumData := NewTemp(ElementType);
    LeftIndex := NewTemp(dtInt32);
    RightIndex := NewTemp(dtInt32);
    OutputIndex := NewTemp(dtInt32);
    ValueA := NewTemp(ElementType);
    ValueB := NewTemp(ElementType);
    Product := NewTemp(ElementType);
    NextValue := NewTemp(ElementType);
    ImmediateZero := TTopazIRData.Create(dtInt32, dlImmediate, 0);
    ImmediateOne := TTopazIRData.Create(dtInt32, dlImmediate, 1);
    ImmediateTwo := TTopazIRData.Create(dtInt32, dlImmediate, 2);
    ImmediateFour := TTopazIRData.Create(dtInt32, dlImmediate, 4);
    ImmediateNine := TTopazIRData.Create(dtInt32, dlImmediate, 9);
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opArraySize,
      LengthData, ArrayA));
    EmitStore(NData, ImmediateTwo);
    EmitJump(opJumpGreater, LengthData, ImmediateFour, Jump3);
    SkipJump := ACtx.Instructions.Size;
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opJump,
      TTopazIRData.Create(dtUnused, dlImmediate, 0)));
    Branch := ACtx.Instructions.Size;
    EmitStore(NData, TTopazIRData.Create(dtInt32, dlImmediate, 3));
    PatchJump(Jump3, Branch);
    PatchJump(SkipJump, ACtx.Instructions.Size);
    EmitJump(opJumpGreater, LengthData, ImmediateNine, Jump4);
    SkipJump := ACtx.Instructions.Size;
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opJump,
      TTopazIRData.Create(dtUnused, dlImmediate, 0)));
    Branch := ACtx.Instructions.Size;
    EmitStore(NData, TTopazIRData.Create(dtInt32, dlImmediate, 4));
    PatchJump(Jump4, Branch);
    PatchJump(SkipJump, ACtx.Instructions.Size);

    EmitStore(RowData, ImmediateZero);
    LoopStart := ACtx.Instructions.Size;
    EmitJump(opJumpGreaterEqual, RowData, NData, Jump);
    EmitStore(ColumnData, ImmediateZero);
    Branch := ACtx.Instructions.Size;
    EmitJump(opJumpGreaterEqual, ColumnData, NData, Jump2);
    EmitStore(KData, ImmediateZero);
    EmitStore(SumData, TTopazIRData.Create(ElementType, dlImmediate, 0));
    LoopEnd := ACtx.Instructions.Size;
    EmitJump(opJumpGreaterEqual, KData, NData, Jump3);
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opMul, LeftIndex,
      RowData, NData));
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opAdd, LeftIndex,
      LeftIndex, KData));
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opMul, RightIndex,
      KData, NData));
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opAdd, RightIndex,
      RightIndex, ColumnData));
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opArrayRead,
      ValueA, ArrayA, LeftIndex));
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opArrayRead,
      ValueB, ArrayB, RightIndex));
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opMul, Product,
      ValueA, ValueB));
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opAdd, NextValue,
      SumData, Product));
    EmitStore(SumData, NextValue);
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opAdd, KData,
      KData, ImmediateOne));
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opJump,
      TTopazIRData.Create(dtUnused, dlImmediate, LoopEnd)));
    PatchJump(Jump3, ACtx.Instructions.Size);
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opMul, OutputIndex,
      RowData, NData));
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opAdd, OutputIndex,
      OutputIndex, ColumnData));
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opArrayWrite,
      ResultArray, OutputIndex, SumData));
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opAdd, ColumnData,
      ColumnData, ImmediateOne));
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opJump,
      TTopazIRData.Create(dtUnused, dlImmediate, Branch)));
    PatchJump(Jump2, ACtx.Instructions.Size);
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opAdd, RowData,
      RowData, ImmediateOne));
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opJump,
      TTopazIRData.Create(dtUnused, dlImmediate, LoopStart)));
    PatchJump(Jump, ACtx.Instructions.Size);

    ACtx.FreeItem(ArrayA);
    ACtx.FreeItem(ArrayB);
    ACtx.FreeItem(LengthData);
    ACtx.FreeItem(NData);
    ACtx.FreeItem(RowData);
    ACtx.FreeItem(ColumnData);
    ACtx.FreeItem(KData);
    ACtx.FreeItem(SumData);
    ACtx.FreeItem(LeftIndex);
    ACtx.FreeItem(RightIndex);
    ACtx.FreeItem(OutputIndex);
    ACtx.FreeItem(ValueA);
    ACtx.FreeItem(ValueB);
    ACtx.FreeItem(Product);
    ACtx.FreeItem(NextValue);
    Result := ResultArray;
  end;

  procedure AnalyzeGPUThreadIndex;
  var
    Call: TTopazCallExpression absolute AExpr;
    Arguments: TTopazPackExpression;
  begin
    if not FKernel or Call.ArrayStyled or
       (Call.Callee.Kind <> ekVarConst) then
      raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
        secIllegalExpression, []);
    if Assigned(Call.Arguments) then begin
      if (Call.Arguments.Kind <> ekPack) then
        raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
          secIllegalExpression, []);
      Arguments := TTopazPackExpression(Call.Arguments);
      if Arguments.Elements.Count <> 0 then
        raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
          secIllegalExpression, []);
    end;
    Result := TTopazIRData.Create(dtInt32);
    ACtx.ReserveItem(Result);
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opGlobalThreadIndex,
      Result));
  end;

begin
  if AnalyzeAsmLength or AnalyzeCast then
    exit(AsmResult);
  FillChar(Result, SizeOf(Result), 0);

  if not Assigned(AExpr) then
    exit;

  if GetConstantValue(AExpr, ACtx, Result) then
    exit;

  Instruction.Reset;

  case AExpr.Kind of
    ekPack:
      AnalyzePack;
    ekVarConst:
      AnalyzeVarConst;
    ekUnary:
      AnalyzeUnary;
    ekBinary:
      AnalyzeBinary;
    ekAssignment:
      AnalyzeAssignment;
    ekCall:
      if Assigned(FLoop) then
        CompileCallExpression
      else if IsSelfCall(AExpr, ACtx) then
        AnalyzeSelfCall
      else if FKernel and not TTopazCallExpression(AExpr).ArrayStyled and
        (TTopazCallExpression(AExpr).Callee.Kind = ekVarConst) and
        (TopazUpperCase(TTopazVarConstExpression(
          TTopazCallExpression(AExpr).Callee).Identifier.Term) =
            'GLOBALTHREADINDEX') then
        AnalyzeGPUThreadIndex
      else if FKernel and not TTopazCallExpression(AExpr).ArrayStyled and
        (TTopazCallExpression(AExpr).Callee.Kind = ekVarConst) and
        ((TopazUpperCase(TTopazVarConstExpression(
          TTopazCallExpression(AExpr).Callee).Identifier.Term) = 'DOT') or
         (TopazUpperCase(TTopazVarConstExpression(
          TTopazCallExpression(AExpr).Callee).Identifier.Term) = 'CROSS') or
         (TopazUpperCase(TTopazVarConstExpression(
          TTopazCallExpression(AExpr).Callee).Identifier.Term) =
            'MATRIXMULTIPLY')) then
        AnalyzeGPUIntrinsic
      else if IsNamedCall(AExpr, ACtx) then
        Result := CompileNamedCall(AExpr, ACtx)
      else
        AnalyzeArrayCall;
    ekComplexAssignment:
      AnalyzeArrayAssignment;
    else
      raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
        secIllegalExpression, []);
  end;
end;

procedure TTopazIRCompiler.CompileBlock(AStmt: TTopazStatement;
  const ACtx: TTopazIRFunctionContext);
var
  i, LoopStart, ZeroExit, NegativeJump, PositiveExit, BodyJump,
    NegativeExit, ContinueTarget: SizeInt;
  LoopStmt: TTopazSimpleForStatement;
  InitialValue, FinalValue, StepValue, CounterValue, ZeroValue: TTopazIRData;
  CounterVariable, PreviousVariable: TTopazIRVariable;
  Instr: TTopazIRInstruction;
  HadPrevious: Boolean;

  function CompileConditionFalse(ACondition: TTopazExpression): SizeInt;
  var
    ConditionValue, ZeroValue: TTopazIRData;
  begin
    if not Assigned(ACondition) then
      raise ETopazSyntaxError.Create(AStmt.StartPos, AStmt.EndPos, secCustom,
        [TopazMessage(tmNativeConditionsRequireAScalarBooleanExpression)]);
    ConditionValue := CompileExpr(ACondition, ACtx);
    if ConditionValue.Typ <> dtBoolean then
      raise ETopazSyntaxError.Create(ACondition.StartPos, ACondition.EndPos,
        secCustom, [TopazMessage(tmNativeConditionsRequireAScalarBooleanExpression)]);
    ZeroValue := TTopazIRData.Create(dtBoolean, dlImmediate, 0);
    Result := ACtx.Instructions.Size;
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opJumpEqual,
      Default(TTopazIRData), ConditionValue, ZeroValue));
    ACtx.FreeItem(ConditionValue);
  end;

  procedure PatchJump(AIndex, ATarget: SizeInt);
  var
    Jump: TTopazIRInstruction;
  begin
    Jump := ACtx.Instructions[AIndex];
    Jump.Dest.Imm := ATarget;
    ACtx.Instructions[AIndex] := Jump;
  end;

  procedure BeginLoop;
  begin
    SetLength(FLoopContexts, Length(FLoopContexts) + 1);
    FLoopContexts[High(FLoopContexts)] := Default(TTopazIRLoopContext);
  end;

  procedure EndLoop(ABreakTarget, AContinueTarget: SizeInt);
  var
    LoopContext: TTopazIRLoopContext;
    Index: SizeInt;
  begin
    if Length(FLoopContexts) = 0 then
      raise EInvalidOperation.Create(TopazMessage(tmNativeLoopContextStackIsEmpty));
    LoopContext := FLoopContexts[High(FLoopContexts)];
    SetLength(FLoopContexts, Length(FLoopContexts) - 1);
    for Index := 0 to High(LoopContext.BreakJumps) do
      PatchJump(LoopContext.BreakJumps[Index], ABreakTarget);
    for Index := 0 to High(LoopContext.ContinueJumps) do
      PatchJump(LoopContext.ContinueJumps[Index], AContinueTarget);
  end;

  function CompileAsmStatement(AExpr: TTopazExpression): Boolean;
  var
    Name: UnicodeString;
    Arguments: TTopazExpressions;
    Condition, Zero: TTopazIRData;
    First, Total, K, J: SizeInt;

    function LabelArgument(AIndex: SizeInt): SizeInt;
    begin
      Result := StrToInt64(String(TTopazXLiteralExpression(Arguments[AIndex]).Identifier.Term));
    end;

    procedure AddJump(AID: SizeInt);
    begin
      SetLength(FAsmJumps, Length(FAsmJumps) + 1);
      FAsmJumps[High(FAsmJumps)].ID := AID;
      FAsmJumps[High(FAsmJumps)].Position := ACtx.Instructions.Size;
    end;

  begin
    Result := False;
    if (AExpr.Kind <> ekCall) or TTopazCallExpression(AExpr).ArrayStyled or
       (TTopazCallExpression(AExpr).Callee.Kind <> ekVarConst) then
      exit;
    Name := TopazUpperCase(TTopazVarConstExpression(TTopazCallExpression(AExpr).Callee).Identifier.Term);
    if Copy(Name, 1, 5) <> '__ASM' then
      exit;
    Arguments := TTopazPackExpression(TTopazCallExpression(AExpr).Arguments).Elements;

    if Name = '__ASMLABEL' then begin
      SetLength(FAsmLabels, Length(FAsmLabels) + 1);
      FAsmLabels[High(FAsmLabels)].ID := LabelArgument(0);
      FAsmLabels[High(FAsmLabels)].Position := ACtx.Instructions.Size;
    end else if Name = '__ASMJUMP' then begin
      AddJump(LabelArgument(0));
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opJump));
    end else if Name = '__ASMJUMPIF' then begin
      Condition := CompileExpr(Arguments[1], ACtx);
      if Condition.Typ <> dtBoolean then
        raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos, secCustom,
          [TopazMessage(tmNativeConditionsRequireAScalarBooleanExpression)]);
      Zero := TTopazIRData.Create(dtBoolean, dlImmediate, 0);
      AddJump(LabelArgument(0));
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opJumpNotEqual,
        Default(TTopazIRData), Condition, Zero));
      ACtx.FreeItem(Condition);
    end else if Name = '__ASMEND' then begin
      First := LabelArgument(0);
      Total := LabelArgument(1);
      for K := High(FAsmJumps) downto 0 do
        if (FAsmJumps[K].ID >= First) and (FAsmJumps[K].ID < First + Total) then begin
          for J := High(FAsmLabels) downto 0 do
            if FAsmLabels[J].ID = FAsmJumps[K].ID then begin
              PatchJump(FAsmJumps[K].Position, FAsmLabels[J].Position);
              break;
            end;
          Delete(FAsmJumps, K, 1);
        end;
      for J := High(FAsmLabels) downto 0 do
        if (FAsmLabels[J].ID >= First) and (FAsmLabels[J].ID < First + Total) then
          Delete(FAsmLabels, J, 1);
    end else
      exit;
    Result := True;
  end;

  procedure CompileLoopControl(AControl: TTopazLoopControlStatement;
    AIsBreak: Boolean);
  var
    JumpIndex, SkipJump, Levels, Target: SizeInt;
    Jump: TTopazIRInstruction;
    Jumps: array of SizeInt;
  begin
    if Length(FLoopContexts) = 0 then
      raise ETopazSyntaxError.Create(AControl.StartPos, AControl.EndPos,
        secOutsideLoop, [IfThen(AIsBreak, 'break', 'continue')]);
    Levels := AControl.Levels;
    if Levels < 0 then
      Levels := Length(FLoopContexts);
    if Levels > Length(FLoopContexts) then
      raise ETopazSyntaxError.Create(AControl.StartPos, AControl.EndPos,
        secOutsideLoop, [IfThen(AIsBreak, 'break', 'continue')]);
    Target := Length(FLoopContexts) - Levels;

    SkipJump := -1;
    if Assigned(AControl.Condition) then
      SkipJump := CompileConditionFalse(AControl.Condition);

    JumpIndex := ACtx.Instructions.Size;
    Jump := TTopazIRInstruction.Create(opJump);
    ACtx.Instructions.Add(Jump);
    if AIsBreak then
      Jumps := FLoopContexts[Target].BreakJumps
    else
      Jumps := FLoopContexts[Target].ContinueJumps;
    SetLength(Jumps, Length(Jumps) + 1);
    Jumps[High(Jumps)] := JumpIndex;
    if AIsBreak then
      FLoopContexts[Target].BreakJumps := Jumps
    else
      FLoopContexts[Target].ContinueJumps := Jumps;

    if SkipJump >= 0 then
      PatchJump(SkipJump, ACtx.Instructions.Size);
  end;

  procedure CompileExit(AExit: TTopazExitStatement);
  var
    Assignment: TTopazAssignmentExpression;
    Jump: TTopazIRInstruction;
  begin
    if Assigned(FLoop) or (ACtx.Parent <> nil) or
       (Assigned(AExit.CodeExpression) and not ACtx.HasVar('RESULT')) then
      raise ETopazSyntaxError.Create(AExit.StartPos, AExit.EndPos,
        secIllegalExpression, []);
    if Assigned(AExit.CodeExpression) then begin
      Assignment := TTopazAssignmentExpression.Create(
        TTopazSourceToken.Create(stkIdentifier, 'RESULT', AExit.StartPos, AExit.EndPos),
        TTopazSourceToken.Create(stkAssign, ':=', AExit.StartPos, AExit.EndPos),
        AExit.CodeExpression);
      try
        CompileExpr(Assignment, ACtx);
      finally
        Assignment.ReleaseValue;
        Assignment.Free;
      end;
    end;
    SetLength(FExitJumps, Length(FExitJumps) + 1);
    FExitJumps[High(FExitJumps)] := ACtx.Instructions.Size;
    Jump := TTopazIRInstruction.Create(opJump);
    ACtx.Instructions.Add(Jump);
  end;

  procedure CheckConditionalBody(ABody: TTopazStatement);
  var
    Index: SizeInt;
  begin
    if not Assigned(ABody) then
      exit;
    case ABody.Kind of
      skVarConstDecl:
        raise ETopazSyntaxError.Create(ABody.StartPos, ABody.EndPos, secCustom,
          [TopazMessage(tmNativeDeclarationsInsideConditionalBlocksAreNot)]);
      skBlock, skPack:
        for Index := 0 to TTopazBlockStatement(ABody).Statements.Count - 1 do
          if TTopazBlockStatement(ABody).Statements[Index].Kind <> skVarConstDecl then
            CheckConditionalBody(TTopazBlockStatement(ABody).Statements[Index]);
      skIf: begin
        CheckConditionalBody(TTopazIfStatement(ABody).TrueBranch);
        CheckConditionalBody(TTopazIfStatement(ABody).ElseBranch);
      end;
      skWhile: CheckConditionalBody(TTopazWhileStatement(ABody).Body);
      skRepeat: CheckConditionalBody(TTopazRepeatStatement(ABody).Body);
      skForSimple: CheckConditionalBody(TTopazSimpleForStatement(ABody).Body);
    end;
  end;

  procedure CompileScoped(ABody: TTopazStatement);
  var
    Names: array of TTopazSourceString;
    Saved: array of TTopazIRVariable;
    Existed: array of Boolean;
    Previous: TTopazIRVariable;
    Child: TTopazStatement;
    Name: TTopazSourceString;
    Index, Count: SizeInt;
  begin
    if not Assigned(ABody) or not (ABody.Kind in [skBlock, skPack]) then begin
      CompileBlock(ABody, ACtx);
      exit;
    end;
    Names := nil;
    Saved := nil;
    Existed := nil;
    for Index := 0 to TTopazBlockStatement(ABody).Statements.Count - 1 do begin
      Child := TTopazBlockStatement(ABody).Statements[Index];
      if Child.Kind <> skVarConstDecl then
        continue;
      Name := TopazUpperCase(TTopazVarConstDeclStatement(Child).Name.Term);
      Count := Length(Names);
      SetLength(Names, Count + 1);
      SetLength(Saved, Count + 1);
      SetLength(Existed, Count + 1);
      Names[Count] := Name;
      Existed[Count] := ACtx.HasVar(Name, Saved[Count]);
      if Existed[Count] then
        ACtx.Variables.Remove(Name);
    end;
    CompileBlock(ABody, ACtx);
    for Index := High(Names) downto 0 do begin
      if ACtx.HasVar(Names[Index], Previous) then begin
        ACtx.Variables.Remove(Names[Index]);
        ACtx.FreeItem(Previous.Data);
      end;
      if Existed[Index] then
        ACtx.Variables[Names[Index]] := Saved[Index];
    end;
  end;

  function CompileLoopOperand(AExpr: TTopazExpression): TTopazIRData;
  var
    Variable: TTopazIRVariable;
  begin
    if (AExpr.Kind = ekVarConst) and (not KernelScope or
       ACtx.HasVar(TTopazVarConstExpression(AExpr).Identifier.Term)) then begin
      Variable := ACtx.GetVar(TTopazVarConstExpression(AExpr).Identifier.Term, AExpr);
      Result := Variable.Data;
    end else
      Result := CompileExpr(AExpr, ACtx);
  end;

  procedure CompileCase(ACase: TTopazCaseStatement);
  var
    Selector, LabelValue: TTopazIRData;
    MatchJumps, ExitJumps: array of SizeInt;
    MatchStarts, MatchCounts: array of SizeInt;
    Part: TTopazCaseStatementPart;
    I, J, SkipLabel, MatchJump, BodyStart, DefaultJump, EndTarget: SizeInt;

    procedure WidenInteger(var AValue: TTopazIRData);
    var
      Wide: TTopazIRData;
    begin
      if AValue.Typ <> dtInt32 then
        exit;
      Wide := TTopazIRData.Create(dtInt64);
      ACtx.ReserveItem(Wide);
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opCnv, Wide, AValue));
      ACtx.FreeItem(AValue);
      AValue := Wide;
    end;

    procedure CompileCaseLabel(AExpression: TTopazExpression);
    var
      SkipJump: SizeInt;
    begin
      LabelValue := CompileExpr(AExpression, ACtx);
      if not FKernel and (Selector.Typ = dtInt64) and
        (LabelValue.Typ in [dtInt32, dtInt64]) then
        WidenInteger(LabelValue);
      if LabelValue.Typ <> Selector.Typ then
        raise ETopazSyntaxError.Create(AExpression.StartPos, AExpression.EndPos,
          secCustom, [TopazMessage(tmGPUCaseLabelsMustMatchTheSelector)]);

      SkipJump := ACtx.Instructions.Size;
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opJumpNotEqual,
        Default(TTopazIRData), Selector, LabelValue));
      MatchJump := ACtx.Instructions.Size;
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opJump));
      PatchJump(SkipJump, ACtx.Instructions.Size);

      SetLength(MatchJumps, Length(MatchJumps) + 1);
      MatchJumps[High(MatchJumps)] := MatchJump;
      ACtx.FreeItem(LabelValue);
    end;

  begin
    if Assigned(ACase.DefaultCase) then
      CheckConditionalBody(ACase.DefaultCase.Statement);
    for I := 0 to ACase.Cases.Count - 1 do
      CheckConditionalBody(ACase.Cases[I].Statement);

    Selector := CompileExpr(ACase.Value, ACtx);
    if not FKernel and (Selector.Typ in [dtInt32, dtInt64]) then
      WidenInteger(Selector);
    MatchJumps := nil;
    ExitJumps := nil;
    SetLength(MatchStarts, ACase.Cases.Count);
    SetLength(MatchCounts, ACase.Cases.Count);
    for I := 0 to ACase.Cases.Count - 1 do begin
      Part := ACase.Cases[I];
      MatchStarts[I] := Length(MatchJumps);
      if Part.Conditions.Kind = ekPack then begin
        for J := 0 to TTopazPackExpression(Part.Conditions).Elements.Count - 1 do
          CompileCaseLabel(TTopazPackExpression(Part.Conditions).Elements[J]);
      end else
        CompileCaseLabel(Part.Conditions);
      MatchCounts[I] := Length(MatchJumps) - MatchStarts[I];
    end;

    DefaultJump := ACtx.Instructions.Size;
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opJump));
    for I := 0 to ACase.Cases.Count - 1 do begin
      BodyStart := ACtx.Instructions.Size;
      for J := 0 to MatchCounts[I] - 1 do
        PatchJump(MatchJumps[MatchStarts[I] + J], BodyStart);
      CompileScoped(ACase.Cases[I].Statement);
      SetLength(ExitJumps, Length(ExitJumps) + 1);
      ExitJumps[High(ExitJumps)] := ACtx.Instructions.Size;
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opJump));
    end;

    if Assigned(ACase.DefaultCase) then begin
      BodyStart := ACtx.Instructions.Size;
      PatchJump(DefaultJump, BodyStart);
      CompileScoped(ACase.DefaultCase.Statement);
    end;

    EndTarget := ACtx.Instructions.Size;
    if not Assigned(ACase.DefaultCase) then
      PatchJump(DefaultJump, EndTarget);
    for I := 0 to High(ExitJumps) do
      PatchJump(ExitJumps[I], EndTarget);
    ACtx.FreeItem(Selector);
  end;

  procedure StoreBuffer(const ABuffer: TTopazIRData; AIndex: SizeInt;
    const AValue: TTopazIRData);
  begin
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opBufferStore,
      TTopazIRData.Create(dtInt32, dlImmediate, AIndex), ABuffer, AValue));
  end;

  procedure LoadBuffer(const ADest, ABuffer: TTopazIRData; AIndex: SizeInt);
  begin
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opBufferLoad, ADest,
      ABuffer, TTopazIRData.Create(dtInt32, dlImmediate, AIndex)));
  end;

  function NewSlot(AType: TTopazIRDataType): TTopazIRData;
  begin
    Result := TTopazIRData.Create(AType);
    ACtx.ReserveItem(Result);
  end;

  function Constant(AValue: SizeInt): TTopazIRData;
  begin
    Result := NewSlot(dtInt64);
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opStore, Result,
      TTopazIRData.Create(dtInt64, dlImmediate, AValue)));
  end;

  function Converted(const AValue: TTopazIRData;
    AType: TTopazIRDataType): TTopazIRData;
  begin
    Result := NewSlot(AType);
    if AValue.Typ <> AType then
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opCnv, Result, AValue))
    else
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opStore, Result, AValue));
  end;

  procedure CompileYield(AYield: TTopazYieldStatement);
  var
    Buffer, Value, Stored, One: TTopazIRData;
  begin
    Buffer := ACtx.GetVar('@BUFFER', AYield).Data;
    Value := CompileExpr(AYield.Expression, ACtx);
    Stored := Converted(Value, ACtx.ReturnType);
    ACtx.FreeItem(Value);
    StoreBuffer(Buffer, 2, Stored);
    One := Constant(1);
    StoreBuffer(Buffer, 1, One);
    ACtx.FreeItem(One);
    ACtx.FreeItem(Stored);
    ACtx.YieldCount := ACtx.YieldCount + 1;
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opYield,
      Default(TTopazIRData), Buffer,
      TTopazIRData.Create(dtInt32, dlImmediate, ACtx.YieldCount)));
  end;

  procedure CompileArrayLoop(AEach: TTopazForeachStatement;
    const ASource: TTopazIRData);
  var
    Position, Count, One, Flag, NotSet, Counter: TTopazIRData;
    Start, ExitJump, ContinueAt: SizeInt;
    Jump: TTopazIRInstruction;
  begin
    if AEach.CustomCounter and not ACtx.HasVar(AEach.Counter.Term) then
      ACtx.NewVar(AEach.Counter.Term, IRArrayElementType(ASource.Typ), nil);

    Position := NewSlot(dtInt32);
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opStore, Position,
      TTopazIRData.Create(dtInt32, dlImmediate, 0)));
    Count := NewSlot(dtInt32);
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opArraySize, Count,
      ASource));
    One := NewSlot(dtInt32);
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opStore, One,
      TTopazIRData.Create(dtInt32, dlImmediate, 1)));
    Flag := NewSlot(dtBoolean);
    NotSet := TTopazIRData.Create(dtBoolean, dlImmediate, 0);

    Start := ACtx.Instructions.Size;
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opCmpLess, Flag,
      Position, Count));
    ExitJump := ACtx.Instructions.Size;
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opJumpEqual,
      Default(TTopazIRData), Flag, NotSet));
    Counter := ACtx.GetVar(AEach.Counter.Term, AEach).Data;
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opArrayRead, Counter,
      ASource, Position));

    BeginLoop;
    CompileBlock(AEach.Body, ACtx);
    ContinueAt := ACtx.Instructions.Size;
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opAdd, Position,
      Position, One));
    Jump := TTopazIRInstruction.Create(opJump);
    Jump.Dest.Imm := Start;
    ACtx.Instructions.Add(Jump);
    PatchJump(ExitJump, ACtx.Instructions.Size);
    EndLoop(ACtx.Instructions.Size, ContinueAt);

    ACtx.FreeItem(Flag);
    ACtx.FreeItem(One);
    ACtx.FreeItem(Count);
    ACtx.FreeItem(Position);
  end;

  procedure CompileGeneratorLoop(AEach: TTopazForeachStatement);
  var
    Call: TTopazCallExpression;
    Callee, Index, I, Start, ExitJump, Ordinal: SizeInt;
    Args: array of TTopazExpression;
    Buffer, Gen, Value, Stored, Zero, Flag, Dummy, Counter: TTopazIRData;
    Jump: TTopazIRInstruction;
    Name: UnicodeString;
  begin
    if not Assigned(FLoop) or (AEach.Collection.Kind <> ekCall) then
      raise ETopazSyntaxError.Create(AEach.StartPos, AEach.EndPos,
        secIllegalExpression, []);
    Call := TTopazCallExpression(AEach.Collection);
    Args := nil;
    if Assigned(Call.Arguments) then
      if Call.Arguments.Kind = ekPack then begin
        SetLength(Args, TTopazPackExpression(Call.Arguments).Elements.Count);
        for I := 0 to High(Args) do
          Args[I] := TTopazPackExpression(Call.Arguments).Elements[I];
      end else begin
        SetLength(Args, 1);
        Args[0] := Call.Arguments;
      end;

    Name := TopazUpperCase(TTopazVarConstExpression(Call.Callee).Identifier.Term);
    Callee := -1;
    Ordinal := 0;
    for I := 0 to High(TTopazNativeLoop(FLoop).Callees) do
      if TTopazNativeLoop(FLoop).Callees[I].Generator then begin
        if Ordinal = FGeneratorLoops then
          Callee := I;
        Inc(Ordinal);
      end;
    Inc(FGeneratorLoops);
    if (Callee < 0) or (TTopazNativeLoop(FLoop).Callees[Callee].Name <> Name) or
       (Length(TTopazNativeLoop(FLoop).Callees[Callee].Params) <> Length(Args)) then
      raise ETopazSyntaxError.Create(AEach.StartPos, AEach.EndPos,
        secIllegalExpression, []);
    Index := TTopazNativeLoop(FLoop).Callees[Callee].BufferIndex;

    Buffer := ACtx.GetVar('@BUFFER', AEach).Data;
    Gen := NewSlot(dtInt64);
    LoadBuffer(Gen, Buffer, Index);
    Zero := Constant(0);
    StoreBuffer(Gen, 0, Zero);
    for I := 0 to High(Args) do begin
      if TTopazNativeLoop(FLoop).Callees[Callee].Params[I] in
         [lkIntegerArray, lkDoubleArray] then begin
        StoreBuffer(Gen, 3 + I, ACtx.GetVar(
          TTopazVarConstExpression(Args[I]).Identifier.Term, Args[I]).Data);
        continue;
      end;
      Value := CompileExpr(Args[I], ACtx);
      case TTopazNativeLoop(FLoop).Callees[Callee].Params[I] of
        lkInteger: Stored := Converted(Value, dtInt32);
        lkDouble: Stored := Converted(Value, dtDouble);
        else
          Stored := Converted(Value, dtBoolean);
      end;
      StoreBuffer(Gen, 3 + I, Stored);
      ACtx.FreeItem(Stored);
      ACtx.FreeItem(Value);
    end;

    Flag := NewSlot(dtInt64);
    Dummy := NewSlot(dtInt64);
    Start := ACtx.Instructions.Size;
    StoreBuffer(Gen, 1, Zero);
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opSelfArg,
      TTopazIRData.Create(dtInt64, dlImmediate, 0), Gen));
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opCallAddress, Dummy,
      TTopazIRData.Create(dtInt64, dlImmediate,
        PtrUInt(TTopazNativeLoop(FLoop).Callees[Callee].Address))));
    LoadBuffer(Flag, Gen, 1);
    ExitJump := ACtx.Instructions.Size;
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opJumpEqual,
      Default(TTopazIRData), Flag, Zero));
    if AEach.CustomCounter and not ACtx.HasVar(AEach.Counter.Term) then
      case TTopazNativeLoop(FLoop).Callees[Callee].ReturnKind of
        lkInteger: ACtx.NewVar(AEach.Counter.Term, dtInt32, nil);
        lkDouble: ACtx.NewVar(AEach.Counter.Term, dtDouble, nil);
        else
          ACtx.NewVar(AEach.Counter.Term, dtBoolean, nil);
      end;
    Counter := ACtx.GetVar(AEach.Counter.Term, AEach).Data;
    LoadBuffer(Counter, Gen, 2);
    BeginLoop;
    CompileBlock(AEach.Body, ACtx);
    Jump := TTopazIRInstruction.Create(opJump);
    Jump.Dest.Imm := Start;
    ACtx.Instructions.Add(Jump);
    PatchJump(ExitJump, ACtx.Instructions.Size);
    EndLoop(ACtx.Instructions.Size, Start);
    ACtx.FreeItem(Dummy);
    ACtx.FreeItem(Flag);
    ACtx.FreeItem(Zero);
    ACtx.FreeItem(Gen);
  end;

begin
  if not Assigned(AStmt) then
    exit;

  if AStmt.Breakpoint then
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opBp));

  case AStmt.Kind of
    skBlock:
      for i := 0 to TTopazBlockStatement(AStmt).Statements.Count - 1 do
        CompileBlock(TTopazBlockStatement(AStmt).Statements[i], ACtx);
    skPack:
      for i := 0 to TTopazPackStatement(AStmt).Statements.Count - 1 do
        CompileBlock(TTopazPackStatement(AStmt).Statements[i], ACtx);
    skExpression:
      if not CompileAsmStatement(TTopazExpressionStatement(AStmt).Expression) then
        CompileExpr(TTopazExpressionStatement(AStmt).Expression, ACtx);
    skYield:
      CompileYield(TTopazYieldStatement(AStmt));
    skForeach:
      if ACtx.HasVar('@BUFFER') and
         (TTopazForeachStatement(AStmt).Collection.Kind = ekVarConst) then
        CompileArrayLoop(TTopazForeachStatement(AStmt),
          ACtx.GetVar(TTopazVarConstExpression(
            TTopazForeachStatement(AStmt).Collection).Identifier.Term,
            TTopazForeachStatement(AStmt).Collection).Data)
      else
        CompileGeneratorLoop(TTopazForeachStatement(AStmt));
    skVarConstDecl:
      CompileVarConstDecl(TTopazVarConstDeclStatement(AStmt), ACtx);
    skIf: begin
      CheckConditionalBody(TTopazIfStatement(AStmt).TrueBranch);
      CheckConditionalBody(TTopazIfStatement(AStmt).ElseBranch);
      ZeroExit := CompileConditionFalse(TTopazIfStatement(AStmt).Condition);
      CompileScoped(TTopazIfStatement(AStmt).TrueBranch);
      if Assigned(TTopazIfStatement(AStmt).ElseBranch) then begin
        BodyJump := ACtx.Instructions.Size;
        ACtx.Instructions.Add(TTopazIRInstruction.Create(opJump));
        PatchJump(ZeroExit, ACtx.Instructions.Size);
        CompileScoped(TTopazIfStatement(AStmt).ElseBranch);
        PatchJump(BodyJump, ACtx.Instructions.Size);
      end else
        PatchJump(ZeroExit, ACtx.Instructions.Size);
    end;
    skCase:
      CompileCase(TTopazCaseStatement(AStmt));
    skWhile: begin
      CheckConditionalBody(TTopazWhileStatement(AStmt).Body);
      LoopStart := ACtx.Instructions.Size;
      ZeroExit := CompileConditionFalse(TTopazWhileStatement(AStmt).Condition);
      BeginLoop;
      CompileScoped(TTopazWhileStatement(AStmt).Body);
      Instr := TTopazIRInstruction.Create(opJump);
      Instr.Dest.Imm := LoopStart;
      ACtx.Instructions.Add(Instr);
      PatchJump(ZeroExit, ACtx.Instructions.Size);
      EndLoop(ACtx.Instructions.Size, LoopStart);
    end;
    skRepeat: begin
      CheckConditionalBody(TTopazRepeatStatement(AStmt).Body);
      LoopStart := ACtx.Instructions.Size;
      BeginLoop;
      CompileScoped(TTopazRepeatStatement(AStmt).Body);
      ContinueTarget := ACtx.Instructions.Size;
      ZeroExit := CompileConditionFalse(TTopazRepeatStatement(AStmt).Condition);
      PatchJump(ZeroExit, LoopStart);
      EndLoop(ACtx.Instructions.Size, ContinueTarget);
    end;
    skForSimple: begin
      LoopStmt := TTopazSimpleForStatement(AStmt);
      InitialValue := CompileExpr(LoopStmt.InitValue, ACtx);
      FinalValue := CompileLoopOperand(LoopStmt.FinalValue);
      StepValue := CompileLoopOperand(LoopStmt.Step);
      if not (InitialValue.Typ in [dtInt32, dtInt64]) or
        not (FinalValue.Typ in [dtInt32, dtInt64]) or
        not (StepValue.Typ in [dtInt32, dtInt64]) then
        raise ETopazSyntaxError.Create(LoopStmt.StartPos, LoopStmt.EndPos,
          secCustom, [TopazMessage(tmNativeLoopBoundsAndStepMustBe)]);
      HadPrevious := False;
      if LoopStmt.CustomCounter then begin
        HadPrevious := ACtx.HasVar(LoopStmt.Counter.Term, PreviousVariable);
        if HadPrevious then
          ACtx.Variables.Remove(TopazUpperCase(LoopStmt.Counter.Term));
        if Assigned(LoopStmt.CounterType) then
          CounterValue.Typ := GetTypeKind(LoopStmt.CounterType)
        else
          CounterValue.Typ := InitialValue.Typ;
        if not (CounterValue.Typ in [dtInt32, dtInt64]) then
          raise ETopazSyntaxError.Create(LoopStmt.StartPos, LoopStmt.EndPos,
            secCustom, [TopazMessage(tmNativeLoopCounterMustBeASigned)]);
        ACtx.NewVar(LoopStmt.Counter.Term, CounterValue.Typ, nil);
      end;
      CounterVariable := ACtx.GetVar(LoopStmt.Counter.Term, LoopStmt);
      CounterValue := CounterVariable.Data;
      if CounterVariable.Constant or not (CounterValue.Typ in [dtInt32, dtInt64]) then
        raise ETopazSyntaxError.Create(LoopStmt.StartPos, LoopStmt.EndPos,
          secIllegalExpression, []);
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opStore, CounterValue, InitialValue));
      ACtx.FreeItem(InitialValue);
      ZeroValue := TTopazIRData.Create(dtInt32, dlImmediate, 0);
      ZeroExit := ACtx.Instructions.Size;
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opJumpEqual,
        Default(TTopazIRData), StepValue, ZeroValue));
      LoopStart := ACtx.Instructions.Size;
      NegativeJump := ACtx.Instructions.Size;
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opJumpLessEqual,
        Default(TTopazIRData), StepValue, ZeroValue));
      PositiveExit := ACtx.Instructions.Size;
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opJumpGreater,
        Default(TTopazIRData), CounterValue, FinalValue));
      BodyJump := ACtx.Instructions.Size;
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opJump));
      Instr := ACtx.Instructions[NegativeJump];
      Instr.Dest.Imm := ACtx.Instructions.Size;
      ACtx.Instructions[NegativeJump] := Instr;
      NegativeExit := ACtx.Instructions.Size;
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opJumpLess,
        Default(TTopazIRData), CounterValue, FinalValue));
      Instr := ACtx.Instructions[BodyJump];
      Instr.Dest.Imm := ACtx.Instructions.Size;
      ACtx.Instructions[BodyJump] := Instr;
      BeginLoop;
      CompileScoped(LoopStmt.Body);
      ContinueTarget := ACtx.Instructions.Size;
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opAdd, CounterValue, CounterValue, StepValue));
      Instr := TTopazIRInstruction.Create(opJump);
      Instr.Dest.Imm := LoopStart;
      ACtx.Instructions.Add(Instr);
      Instr := ACtx.Instructions[ZeroExit];
      Instr.Dest.Imm := ACtx.Instructions.Size;
      ACtx.Instructions[ZeroExit] := Instr;
      Instr := ACtx.Instructions[PositiveExit];
      Instr.Dest.Imm := ACtx.Instructions.Size;
      ACtx.Instructions[PositiveExit] := Instr;
      Instr := ACtx.Instructions[NegativeExit];
      Instr.Dest.Imm := ACtx.Instructions.Size;
      ACtx.Instructions[NegativeExit] := Instr;
      EndLoop(ACtx.Instructions.Size, ContinueTarget);
      if LoopStmt.FinalValue.Kind <> ekVarConst then
        ACtx.FreeItem(FinalValue);
      if LoopStmt.Step.Kind <> ekVarConst then
        ACtx.FreeItem(StepValue);
      if LoopStmt.CustomCounter then begin
        ACtx.Variables.Remove(TopazUpperCase(LoopStmt.Counter.Term));
        ACtx.FreeItem(CounterValue);
        if HadPrevious then
          ACtx.Variables[TopazUpperCase(LoopStmt.Counter.Term)] := PreviousVariable;
      end;
    end;
    skBreak:
      CompileLoopControl(TTopazBreakStatement(AStmt), True);
    skContinue:
      CompileLoopControl(TTopazContinueStatement(AStmt), False);
    skExit:
      CompileExit(TTopazExitStatement(AStmt));

    else
      raise ETopazSyntaxError.Create(AStmt.StartPos, AStmt.EndPos, secIllegalExpression, []);
  end;
end;

procedure TTopazIRCompiler.CompileFunc(AFuncStmt: TTopazFuncDeclStatement; out
  ACtx: TTopazIRFunctionContext);
var
  i: SizeInt;
  StkOff: SizeInt = 0;
  IntCnt: UInt8 = 0;
  FltCnt: UInt8 = 0;
  Params: TTopazIRParams = nil;
  Generator: Boolean;
  Buffer: TTopazIRData;
  Patch: TTopazIRInstruction;
begin
  ACtx := nil;
  SetLength(Params, AFuncStmt.Prototype.Params.Count);

  FArrayParams := False;
  if not FKernel then
    for i := Low(Params) to High(Params) do
      if TTopazObjectKind(FVM.GetTypeKind(FVM.GetType(FModuleID, FEmitter.GetType(
        AFuncStmt.Prototype.Params[i].ParamXType, FModuleID)))) = okArray then
        FArrayParams := True;

  for i := Low(Params) to High(Params) do
    with Params[i] do begin
      Name := TopazUpperCase(AFuncStmt.Prototype.Params[i].Name.Term);
      IsArgument := True;
      Data.Typ := GetTypeKind(AFuncStmt.Prototype.Params[i].ParamXType);
      Data.Ref := AFuncStmt.Prototype.Params[i].ParamRefType = prfRef;
      InternalType := FEmitter.GetInternalType(AFuncStmt.Prototype.Params[i].ParamXType, FModuleID);

      if Data.Typ in IR_DATATYPE_FLOATS then begin
        if FltCnt < FLOAT_REGISTERS then begin
          Data.Loc := dlRegister;
          Data.Imm := FltCnt;
          Inc(FltCnt);
        end else begin
          Data.Loc := dlStack;
          Data.Imm := StkOff;
          Inc(StkOff);
        end;
      end else begin
        if IntCnt < INTEGER_REGISTERS then begin
          Data.Loc := dlRegister;
          Data.Imm := IntCnt;
          Inc(IntCnt);
        end else begin
          Data.Loc := dlStack;
          Data.Imm := StkOff;
          Inc(StkOff);
        end;
      end;
    end;

  Generator := not FKernel and (fpfGenerator in AFuncStmt.Prototype.Flags);
  if Generator then begin
    SetLength(Params, 1);
    Params[0] := Default(TTopazIRVariable);
    Params[0].Name := '@BUFFER';
    Params[0].IsArgument := True;
    Params[0].Data := TTopazIRData.Create(dtInt64, dlRegister, 0);
    ACtx := TTopazIRFunctionContext.Create(nil, Params, '@GEN');
  end else
    ACtx := TTopazIRFunctionContext.Create(nil, Params, AFuncStmt.Name.Term);

  try
    if Generator then begin
      FInferTypes := True;
      ACtx.ReturnType := GetTypeKind(AFuncStmt.Prototype.ReturnType);
      Buffer := ACtx.GetVar('@BUFFER', AFuncStmt).Data;
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opResume,
        Default(TTopazIRData), Buffer));
      for i := 0 to AFuncStmt.Prototype.Params.Count - 1 do begin
        if not ACtx.NewVar(AFuncStmt.Prototype.Params[i].Name.Term,
          GetTypeKind(AFuncStmt.Prototype.Params[i].ParamXType), nil) then
          raise ETopazSyntaxError.Create(AFuncStmt.StartPos, AFuncStmt.EndPos,
            secIllegalExpression, []);
        ACtx.Instructions.Add(TTopazIRInstruction.Create(opBufferLoad,
          ACtx.GetVar(AFuncStmt.Prototype.Params[i].Name.Term, AFuncStmt).Data,
          Buffer, TTopazIRData.Create(dtInt32, dlImmediate, 3 + i)));
      end;
    end else if Assigned(AFuncStmt.Prototype.ReturnType) then begin
      ACtx.ReturnType := GetTypeKind(AFuncStmt.Prototype.ReturnType);
      ACtx.NewVar('RESULT', ACtx.ReturnType, FEmitter.GetInternalType(AFuncStmt.Prototype.ReturnType,
        FModuleID));
    end;

    FExitJumps := nil;
    CompileBlock(AFuncStmt.Body, ACtx);
    for i := 0 to High(FExitJumps) do begin
      Patch := ACtx.Instructions[FExitJumps[i]];
      Patch.Dest.Imm := ACtx.Instructions.Size;
      ACtx.Instructions[FExitJumps[i]] := Patch;
    end;
    FExitJumps := nil;
  except
    FreeAndNil(ACtx);
    raise;
  end;
end;

function TTopazIRCompiler.GetExpressionDataType(const AExpr: TTopazExpression;
  const ACtx: TTopazIRFunctionContext): TTopazIRDataType;

  function GetExpressionKind(const AEx: TTopazExpression): TTopazIRDataType; forward;

  function GetNameKind(const AEx: TTopazExpression): TTopazIRDataType;
  var
    Data: TTopazIRData;
  begin
    if GetConstantValue(AEx, ACtx, Data) then
      exit(Data.Typ);
    Result := ACtx.GetVar(TTopazVarConstExpression(AEx).Identifier.Term, AEx).Data.Typ;
  end;

  function GetExternalKind(const AEx: TTopazExpression): TTopazIRDataType;
  var
    Address: Pointer;
    ParamCount: SizeInt;
  begin
    if TTopazCallExpression(AEx).ArrayStyled then
      Result := IRArrayElementType(GetExpressionKind(
        TTopazCallExpression(AEx).Callee))
    else if TTopazCallExpression(AEx).Callee.Kind = ekRetrieve then
      Result := dtInt32
    else
      FindExternal(AEx, ACtx, Result, Address, ParamCount);
  end;

  function GetBinaryExprKind(const AEx: TTopazExpression): TTopazIRDataType;
  var
    Ex: TTopazBinaryExpression absolute AEx;
    OKind, LKind, RKind: TTopazIRDataType;
  begin
    Result := dtInt64;

    case Ex.Operation.Kind of
      stkEqual, stkNotEqual, stkDifference, stkLess, stkLessEqual,
      stkGreater, stkGreaterEqual, stkIn, stkIs:
        exit(dtBoolean);
    end;

    LKind := GetExpressionKind(Ex.Left);
    RKind := GetExpressionKind(Ex.Right);

    if Ex.Operation.Kind in [stkAnd, stkOr, stkXor] then begin
      if (LKind = dtBoolean) and (RKind = dtBoolean) then
        exit(dtBoolean);
      if (LKind = dtInt32) and (RKind = dtInt32) then
        exit(dtInt32);
      exit(dtInt64);
    end;

    if Ex.Operation.Kind in [stkShl, stkShr] then
      exit(LKind);

    for OKind in IR_DATATYPE_FLOATS do
      if (LKind = OKind) or (RKind = OKind) then
        exit(OKind);
    if Ex.Operation.Kind = stkDivR then
      exit(dtDouble);
    if (Ex.Operation.Kind in [stkPlus, stkMinus, stkAsterisk, stkDivI, stkMod]) and
       ((LKind = dtUInt64) or (RKind = dtUInt64)) then
      exit(dtUInt64);
    if (Ex.Operation.Kind in [stkPlus, stkMinus, stkAsterisk, stkDivI, stkMod]) and
       (LKind in [dtInt8, dtInt16, dtInt32, dtUInt8, dtUInt16]) and
       (RKind in [dtInt8, dtInt16, dtInt32, dtUInt8, dtUInt16]) then
      exit(dtInt32);
  end;

  function GetExpressionKind(const AEx: TTopazExpression): TTopazIRDataType;
  var
    Argument: TTopazExpression;
  begin
    if IRCastCall(AEx, Result, Argument) then
      exit;
    case AEx.Kind of
      ekLiteral:
        Result := ObjectKindToIR(TTopazObjectKind(FVM.GetObjectKind(
          TTopazXLiteralExpression(AEx).ObjectPtr)));
      ekVarConst:
        Result := GetNameKind(AEx);
      ekUnary:
        Result := GetExpressionKind(TTopazUnaryExpression(AEx).Operand);
      ekBinary:
        Result := GetBinaryExprKind(AEx);
      ekAssignment:
        Result := ACtx.GetVar(TTopazAssignmentExpression(AEx).Identifier.Term, AEx).Data.Typ;
      ekComplexAssignment:
        Result := GetExpressionKind(TTopazComplexAssignmentExpression(AEx).Element);
      ekCall:
        if Assigned(FLoop) then
          Result := GetExternalKind(AEx)
        else if IsSelfCall(AEx, ACtx) then
          Result := ACtx.ReturnType
        else if FKernel and not TTopazCallExpression(AEx).ArrayStyled and
          (TTopazCallExpression(AEx).Callee.Kind = ekVarConst) and
          (TopazUpperCase(TTopazVarConstExpression(
            TTopazCallExpression(AEx).Callee).Identifier.Term) =
              'GLOBALTHREADINDEX') then
          Result := dtInt32
        else if (FKernel or FArrayParams) and TTopazCallExpression(AEx).ArrayStyled then
          Result := IRArrayElementType(GetExpressionKind(TTopazCallExpression(AEx).Callee))
        else if (FKernel or FArrayParams) and (TTopazCallExpression(AEx).Callee.Kind = ekRetrieve) and
          (TopazUpperCase(TTopazRetrieveExpression(TTopazCallExpression(
          AEx).Callee).Identifier.Term) = 'SIZE') then
          Result := dtInt32
        else if IsNamedCall(AEx, ACtx) then
          Result := NamedCallType(AEx, ACtx)
        else
          Result := dtInvalid;
      ekEnhancedString:
        Result := dtUnicodeString;
      else
        Result := dtInvalid;
    end;
  end;

begin
  Result := GetExpressionKind(AExpr);
end;

function TTopazIRCompiler.GetTypeKind(const AExpr: TTopazExpression
  ): TTopazIRDataType;
var
  id: UInt32;
  ElementKind: TTopazIRDataType;
  TypeName: UnicodeString;
begin
  id := FEmitter.GetType(AExpr, FModuleID);
  if (FKernel or FArrayParams) and
    (TTopazObjectKind(FVM.GetTypeKind(FVM.GetType(FModuleID, id))) = okArray) then begin
    if AExpr.Kind = ekTypeDeclArray then
      ElementKind := GetTypeKind(
        TTopazTypeDeclArrayExpression(AExpr).ArrayType)
    else if AExpr.Kind = ekTypeDecl then begin
      TypeName := TopazUpperCase(
        TTopazTypeDeclExpression(AExpr).Identifier.Term);
      if (TypeName = 'INTEGER2') or (TypeName = 'INTEGER3') or
        (TypeName = 'INTEGER4') or (TypeName = 'INTEGER2X2') or
        (TypeName = 'INTEGER3X3') or (TypeName = 'INTEGER4X4') then
        ElementKind := dtInt32
      else if (TypeName = 'SINGLE2') or (TypeName = 'SINGLE3') or
        (TypeName = 'SINGLE4') or (TypeName = 'SINGLE2X2') or
        (TypeName = 'SINGLE3X3') or (TypeName = 'SINGLE4X4') then
        ElementKind := dtSingle
      else if (TypeName = 'DOUBLE2') or (TypeName = 'DOUBLE3') or
        (TypeName = 'DOUBLE4') or (TypeName = 'DOUBLE2X2') or
        (TypeName = 'DOUBLE3X3') or (TypeName = 'DOUBLE4X4') then
        ElementKind := dtDouble
      else
        raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
          secCustom,
          [TopazMessage(tmGPUArrayTypesMustBeNumericArrays)]);
    end else
      raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos, secCustom,
        [TopazMessage(tmGPUArrayTypesMustBeExplicitlyDeclared)]);
    case ElementKind of
      dtInt32: exit(dtArrayInt32);
      dtSingle: exit(dtArraySingle);
      dtDouble: exit(dtArrayDouble);
      else
        raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
          secCustom, [TopazMessage(tmGPUArraysRequireIntegerSingleOrDouble)]);
    end;
  end;
  Result := ObjectKindToIR(TTopazObjectKind(
    FVM.GetTypeKind(FVM.GetType(FModuleID, id))));

  if Result = dtInvalid then
    raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos, secIllegalExpression, []);
end;

function TTopazIRCompiler.GetConstantValue(const AExpr: TTopazExpression;
  const ACtx: TTopazIRFunctionContext; out AData: TTopazIRData): Boolean;

  procedure AnalyzeObject(AObject: Pointer);
  var
    LData: Pointer;
  begin
    Result := True;
    LData := FVM.GetObjectDataPtr(AObject);

    AData.Ref := False;
    AData.Typ := ObjectKindToIR(TTopazObjectKind(FVM.GetObjectKind(AObject)));
    AData.Loc := dlImmediate;

    case AData.Typ of
      dtInt8:
        AData.Imm := Int8(LData^);
      dtInt16:
        AData.Imm := Int16(LData^);
      dtInt32:
        AData.Imm := Int32(LData^);
      dtInt64:
        AData.Imm := Int64(LData^);
      dtUInt8:
        AData.Imm := UInt8(LData^);
      dtUInt16:
        AData.Imm := UInt16(LData^);
      dtUInt32:
        AData.Imm := UInt32(LData^);
      dtUInt64:
        AData.Imm := UInt64(LData^);
      dtDouble:
        Move(Double(LData^), AData.Imm, SizeOf(Double));
      dtSingle:
        Move(Single(LData^), AData.Imm, SizeOf(Single));
      dtCurrency:
        Move(Currency(LData^), AData.Imm, SizeOf(Currency));
      dtBoolean:
        AData.Imm := Ord(Boolean(LData^));
      dtChar:
        AData.Imm := Ord(Char(LData^));
      dtWideChar:
        AData.Imm := Ord(WideChar(LData^));
      dtUnicodeString:
        AData.Imm := FEmitter.GetStringLiteral(UnicodeString(LData));
      dtInstance, dtPointer:
        AData.Imm := PtrUInt(LData);
      else
        Result := False;
    end;
  end;

  procedure AnalyzeConstant;
  var
    Name: UnicodeString;
    Value: Pointer;
  begin
    if not KernelScope then
      exit;
    Name := TTopazVarConstExpression(AExpr).Identifier.Term;
    if ACtx.HasVar(Name) then
      exit;
    Value := FEmitter.KernelConstant(Name, FModuleID);
    if Assigned(Value) and
       (ObjectKindToIR(TTopazObjectKind(FVM.GetObjectKind(Value))) in
         [dtInt8, dtInt16, dtInt32, dtInt64, dtUInt8, dtUInt16, dtUInt32,
          dtUInt64, dtSingle, dtDouble, dtBoolean]) then
      AnalyzeObject(Value);
  end;

  procedure AnalyzeUnary;
  var
    Unary: TTopazUnaryExpression absolute AExpr;
    LData: TTopazIRData;
    PData: Pointer;
  begin
    if not GetConstantValue(Unary.Operand, ACtx, LData) then
      exit;

    Result := True;

    AData.Ref := False;
    AData.Typ := LData.Typ;
    AData.Loc := dlImmediate;

    PData := @LData.Imm;

    case AData.Typ of
      dtSingle:
        case Unary.Operation.Kind of
          stkMinus:
            PSingle(PData)^ := -PSingle(PData)^;
        end;
      dtDouble:
        case Unary.Operation.Kind of
          stkMinus:
            PDouble(PData)^ := -PDouble(PData)^;
        end;
      dtCurrency:
        case Unary.Operation.Kind of
          stkMinus:
            PCurrency(PData)^ := -PCurrency(PData)^;
        end;
      dtBoolean:
        case Unary.Operation.Kind of
          stkNot:
            PBoolean(PData)^ := not PBoolean(PData)^;
        end;
      dtInt8:
        case Unary.Operation.Kind of
          stkMinus:
            PInt8(PData)^ := -PInt8(PData)^;
          stkNot:
            PInt8(PData)^ := not PInt8(PData)^;
        end;
      dtInt16:
        case Unary.Operation.Kind of
          stkMinus:
            PInt16(PData)^ := -PInt16(PData)^;
          stkNot:
            PInt16(PData)^ := not PInt16(PData)^;
        end;
      dtInt32:
        case Unary.Operation.Kind of
          stkMinus:
            PInt32(PData)^ := -PInt32(PData)^;
          stkNot:
            PInt32(PData)^ := not PInt32(PData)^;
        end;
      dtInt64:
        case Unary.Operation.Kind of
          stkMinus:
            PInt64(PData)^ := -PInt64(PData)^;
          stkNot:
            PInt64(PData)^ := not PInt64(PData)^;
        end;
      dtUInt8:
        case Unary.Operation.Kind of
          stkMinus:
            PUInt8(PData)^ := -PUInt8(PData)^;
          stkNot:
            PUInt8(PData)^ := not PUInt8(PData)^;
        end;
      dtUInt16:
        case Unary.Operation.Kind of
          stkMinus:
            PUInt16(PData)^ := -PUInt16(PData)^;
          stkNot:
            PUInt16(PData)^ := not PUInt16(PData)^;
        end;
      dtUInt32:
        case Unary.Operation.Kind of
          stkMinus:
            PUInt32(PData)^ := -PUInt32(PData)^;
          stkNot:
            PUInt32(PData)^ := not PUInt32(PData)^;
        end;
      dtUInt64:
        case Unary.Operation.Kind of
          stkMinus:
            PUInt64(PData)^ := -PUInt64(PData)^;
          stkNot:
            PUInt64(PData)^ := not PUInt64(PData)^;
        end;
    end;

    Move(PData^, AData.Imm, IRTypeDataSize(AData.Typ));
  end;

  procedure AnalyzeBinary;
  var
    Binary: TTopazBinaryExpression absolute AExpr;
    LData, RData: TTopazIRData;
    DTyp: TTopazIRDataType;
    Name: TTopazSourceString;
    HName: UInt32;
    LTypPtr: Pointer;
  begin
    if not GetConstantValue(Binary.Left, ACtx, LData) then
      exit;

    case Binary.Operation.Kind of
      stkIs: begin
        if Binary.Right.Kind <> ekVarConst then
          raise ETopazSyntaxError.Create(Binary.Right.StartPos, Binary.Right.EndPos, secIllegalExpression,
            []);

        Name := TTopazVarConstExpression(Binary.Right).Identifier;
        HName := Hash(TopazUpperCase(Name));
        LTypPtr := FVM.GetType(FModuleID, HName);

        if not Assigned(LTypPtr) then
          raise ETopazSyntaxError.Create(Binary.Right.StartPos, Binary.Right.EndPos, secIdentifierNotFound,
            [Name]);

        AData.Typ := dtBoolean;
        AData.Loc := dlImmediate;
        AData.Imm := Ord(ObjectKindToIR(TTopazObjectKind(FVM.GetTypeKind(LTypPtr))) = LData.Typ);
        Result := True;
        exit;
      end;
      stkDifference, stkIn: exit;
    end;

    if not GetConstantValue(Binary.Right, ACtx, RData) then
      exit;

    AData.Ref := False;
    DTyp := GetExpressionDataType(AExpr, ACtx);
    AData.Typ := DTyp;
    AData.Loc := dlImmediate;

    case DTyp of
      dtDouble, dtSingle: begin
        AData.Typ := dtDouble;
        IRDataConv(LData, dtDouble);
        IRDataConv(RData, dtDouble);

        case Binary.Operation.Kind of
          stkPlus:
            PDouble(@AData.Imm)^ := PDouble(@LData.Imm)^ + PDouble(@RData.Imm)^;
          stkMinus:
            PDouble(@AData.Imm)^ := PDouble(@LData.Imm)^ - PDouble(@RData.Imm)^;
          stkAsterisk:
            PDouble(@AData.Imm)^ := PDouble(@LData.Imm)^ * PDouble(@RData.Imm)^;
          stkDivR, stkDivI:
            PDouble(@AData.Imm)^ := PDouble(@LData.Imm)^ / PDouble(@RData.Imm)^;
          stkMod:
            PDouble(@AData.Imm)^ := PDouble(@LData.Imm)^ mod PDouble(@RData.Imm)^;
          stkPower:
            PDouble(@AData.Imm)^ := PDouble(@LData.Imm)^ ** PDouble(@RData.Imm)^;
        end;

        IRDataConv(AData, DTyp);
      end;
      dtCurrency: begin
        IRDataConv(LData, dtCurrency);
        IRDataConv(RData, dtCurrency);

        case Binary.Operation.Kind of
          stkPlus:
            PCurrency(@AData.Imm)^ := PCurrency(@LData.Imm)^ + PCurrency(@RData.Imm)^;
          stkMinus:
            PCurrency(@AData.Imm)^ := PCurrency(@LData.Imm)^ - PCurrency(@RData.Imm)^;
          stkAsterisk:
            PCurrency(@AData.Imm)^ := PCurrency(@LData.Imm)^ * PCurrency(@RData.Imm)^;
          stkDivR:
            PCurrency(@AData.Imm)^ {%H-}:= PCurrency(@LData.Imm)^ / PCurrency(@RData.Imm)^;
          stkDivI:
            PCurrency(@AData.Imm)^ := PCurrency(@LData.Imm)^ div PCurrency(@RData.Imm)^;
          stkMod:
            PCurrency(@AData.Imm)^ := PCurrency(@LData.Imm)^ mod PCurrency(@RData.Imm)^;
          stkPower:
            PCurrency(@AData.Imm)^ := PCurrency(@LData.Imm)^ ** PCurrency(@RData.Imm)^;
        end;
      end;
      dtInt8..dtInt64: begin
        AData.Typ := dtInt64;
        IRDataConv(LData, dtInt64);
        IRDataConv(RData, dtInt64);

        case Binary.Operation.Kind of
          stkPlus:
            PInt64(@AData.Imm)^ := PInt64(@LData.Imm)^ + PInt64(@RData.Imm)^;
          stkMinus:
            PInt64(@AData.Imm)^ := PInt64(@LData.Imm)^ - PInt64(@RData.Imm)^;
          stkAsterisk:
            PInt64(@AData.Imm)^ := PInt64(@LData.Imm)^ * PInt64(@RData.Imm)^;
          stkDivR, stkDivI:
            PInt64(@AData.Imm)^ := PInt64(@LData.Imm)^ div PInt64(@RData.Imm)^;
          stkMod:
            PInt64(@AData.Imm)^ := PInt64(@LData.Imm)^ mod PInt64(@RData.Imm)^;
          stkPower:
            PInt64(@AData.Imm)^ := PInt64(@LData.Imm)^ ** PInt64(@RData.Imm)^;
          stkShl:
            PInt64(@AData.Imm)^ := PInt64(@LData.Imm)^ shl PInt64(@RData.Imm)^;
          stkShr:
            if DTyp = dtInt32 then
              PInt64(@AData.Imm)^ := NativeShiftRight32(PInt64(@LData.Imm)^,
                PInt64(@RData.Imm)^)
            else
              PInt64(@AData.Imm)^ := NativeShiftRightSigned64(
                PInt64(@LData.Imm)^, PInt64(@RData.Imm)^);
        end;

        IRDataConv(AData, DTyp);
      end;
      dtUInt8..dtUInt64, dtChar, dtWideChar, dtPointer: begin
        AData.Typ := dtUInt64;
        IRDataConv(LData, dtUInt64);
        IRDataConv(RData, dtUInt64);

        case Binary.Operation.Kind of
          stkPlus:
            PUInt64(@AData.Imm)^ := PUInt64(@LData.Imm)^ + PUInt64(@RData.Imm)^;
          stkMinus:
            PUInt64(@AData.Imm)^ := PUInt64(@LData.Imm)^ - PUInt64(@RData.Imm)^;
          stkAsterisk:
            PUInt64(@AData.Imm)^ := PUInt64(@LData.Imm)^ * PUInt64(@RData.Imm)^;
          stkDivR, stkDivI:
            PUInt64(@AData.Imm)^ := PUInt64(@LData.Imm)^ div PUInt64(@RData.Imm)^;
          stkMod:
            PUInt64(@AData.Imm)^ := PUInt64(@LData.Imm)^ mod PUInt64(@RData.Imm)^;
          stkPower:
            PUInt64(@AData.Imm)^ := PUInt64(@LData.Imm)^ ** PUInt64(@RData.Imm)^;
          stkShl:
            PUInt64(@AData.Imm)^ := PUInt64(@LData.Imm)^ shl PUInt64(@RData.Imm)^;
          stkShr:
            PUInt64(@AData.Imm)^ := PUInt64(@LData.Imm)^ shr PUInt64(@RData.Imm)^;
        end;

        IRDataConv(AData, DTyp);
      end;
      dtBoolean: begin
        AData.Typ := dtBoolean;

        if (LData.Typ <> dtBoolean) and (RData.Typ <> dtBoolean) then begin

          exit;
        end;

        IRDataConv(LData, dtBoolean);
        IRDataConv(RData, dtBoolean);

        case Binary.Operation.Kind of
          stkAnd:
            PBoolean(@AData.Imm)^ := PBoolean(@LData.Imm)^ and PBoolean(@RData.Imm)^;
          stkOr:
            PBoolean(@AData.Imm)^ := PBoolean(@LData.Imm)^ or PBoolean(@RData.Imm)^;
          stkXor:
            PBoolean(@AData.Imm)^ := PBoolean(@LData.Imm)^ xor PBoolean(@RData.Imm)^;
        end;

        IRDataConv(AData, DTyp);
      end;
    end;
  end;

begin
  Result := False;

  if not Assigned(AExpr) then
    exit;

  case AExpr.Kind of
    ekLiteral:
      AnalyzeObject(TTopazXLiteralExpression(AExpr).ObjectPtr);
    ekVarConst:
      AnalyzeConstant;
    ekUnary:
      AnalyzeUnary;
    ekBinary:
      AnalyzeBinary;

  end;
end;

function TTopazIRCompiler.KernelScope: Boolean;
begin
  Result := FKernel or (not Assigned(FLoop) and Assigned(FEmitter) and
    FEmitter.KernelNative);
end;

function TTopazIRCompiler.IsNamedCall(const AExpr: TTopazExpression;
  const ACtx: TTopazIRFunctionContext): Boolean;
var
  Call: TTopazCallExpression;
begin
  Result := False;
  if not KernelScope or (AExpr.Kind <> ekCall) then
    exit;
  Call := TTopazCallExpression(AExpr);
  Result := not Call.ArrayStyled and (Call.Callee.Kind = ekVarConst) and
    not ACtx.HasVar(TTopazVarConstExpression(Call.Callee).Identifier.Term);
end;

function TTopazIRCompiler.CallArguments(
  ACall: TTopazCallExpression): TTopazExpressions;
begin
  Result := nil;
  if not Assigned(ACall.Arguments) then
    exit;
  if ACall.Arguments.Kind = ekPack then
    Result := TTopazPackExpression(ACall.Arguments).Elements;
end;

function TTopazIRCompiler.IntrinsicType(const AName: UnicodeString;
  const AKinds: array of TTopazIRDataType): TTopazIRDataType;
var
  I: SizeInt;
  Singles, Doubles, Longs: SizeInt;
begin
  Result := dtInvalid;
  if Length(AKinds) = 0 then
    exit;
  Singles := 0;
  Doubles := 0;
  Longs := 0;
  for I := 0 to High(AKinds) do
    case AKinds[I] of
      dtSingle: Inc(Singles);
      dtDouble: Inc(Doubles);
      dtInt64: Inc(Longs);
      dtInt32: ;
      else
        exit;
    end;
  if (AName = 'MIN') or (AName = 'MAX') then begin
    if Singles = Length(AKinds) then
      exit(dtSingle);
    if Singles + Doubles > 0 then
      exit(dtDouble);
    if Longs > 0 then
      exit(dtInt64);
    exit(dtInt32);
  end;
  if Length(AKinds) <> 1 then
    exit;
  if AName = 'ABS' then begin
    if Singles + Doubles = 0 then
      Result := dtInt64;
  end else if AName = 'SIGN' then
    Result := dtInt32
  else if (AName = 'FLOOR') or (AName = 'CEILING') or (AName = 'TRUNCATE') then
    Result := dtInt64
  else if Singles = 1 then
    Result := dtSingle
  else
    Result := dtDouble;
end;

function IRMathFunction(const AName: UnicodeString;
  out AFunction: TTopazGPUMathFunction): Boolean;
const
  Names: array[TTopazGPUMathFunction] of UnicodeString = ('FABS', 'SQRT',
    'EXP', 'LN', 'LOG2', 'LOG10', 'SIN', 'COS', 'TAN', 'ARCSIN', 'ARCCOS',
    'ARCTAN', 'SINH', 'COSH', 'TANH');
var
  Candidate: TTopazGPUMathFunction;
begin
  Result := False;
  AFunction := gmfAbs;
  if AName = 'LOG' then begin
    AFunction := gmfLog10;
    exit(True);
  end;
  for Candidate := Low(TTopazGPUMathFunction) to High(TTopazGPUMathFunction) do
    if Names[Candidate] = AName then begin
      AFunction := Candidate;
      exit(True);
    end;
end;

function TTopazIRCompiler.NamedCallType(const AExpr: TTopazExpression;
  const ACtx: TTopazIRFunctionContext): TTopazIRDataType;
var
  Call: TTopazCallExpression;
  Arguments: TTopazExpressions;
  Kinds: array of TTopazIRDataType;
  Declaration: TTopazFuncDeclStatement;
  DeclarationModule: UInt32;
  Intrinsic: UnicodeString;
  SavedModule: SizeInt;
  I: SizeInt;
begin
  Result := dtInvalid;
  Call := TTopazCallExpression(AExpr);
  if not FEmitter.KernelFunction(
    TTopazVarConstExpression(Call.Callee).Identifier.Term, FModuleID,
    Declaration, DeclarationModule, Intrinsic) then
    exit;
  if Intrinsic <> '' then begin
    Arguments := CallArguments(Call);
    Kinds := nil;
    if Assigned(Arguments) then begin
      SetLength(Kinds, Arguments.Count);
      for I := 0 to High(Kinds) do
        Kinds[I] := GetExpressionDataType(Arguments[I], ACtx);
    end else if Assigned(Call.Arguments) then
      Kinds := [GetExpressionDataType(Call.Arguments, ACtx)];
    exit(IntrinsicType(Intrinsic, Kinds));
  end;
  SavedModule := FModuleID;
  FModuleID := DeclarationModule;
  try
    Result := GetTypeKind(Declaration.Prototype.ReturnType);
  finally
    FModuleID := SavedModule;
  end;
end;

function TTopazIRCompiler.CompileNamedCall(const AExpr: TTopazExpression;
  const ACtx: TTopazIRFunctionContext): TTopazIRData;
var
  Declaration: TTopazFuncDeclStatement;
  DeclarationModule: UInt32;
  Intrinsic: UnicodeString;
begin
  if not FEmitter.KernelFunction(TTopazVarConstExpression(
    TTopazCallExpression(AExpr).Callee).Identifier.Term, FModuleID,
    Declaration, DeclarationModule, Intrinsic) then
    raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
      secIllegalExpression, []);
  if Intrinsic <> '' then
    Result := CompileIntrinsic(AExpr, Intrinsic, ACtx)
  else
    Result := CompileInline(AExpr, Declaration, DeclarationModule, ACtx);
end;

function TTopazIRCompiler.CompileIntrinsic(const AExpr: TTopazExpression;
  const AName: UnicodeString;
  const ACtx: TTopazIRFunctionContext): TTopazIRData;
var
  Call: TTopazCallExpression;
  Arguments: TTopazExpressions;
  Values: array of TTopazIRData;
  Kinds: array of TTopazIRDataType;
  Target, Operand: TTopazIRDataType;
  MathFunction: TTopazGPUMathFunction;
  Truncated, Back: TTopazIRData;
  I, Jump: SizeInt;

  function NewTemp(AType: TTopazIRDataType): TTopazIRData;
  begin
    Result := TTopazIRData.Create(AType);
    ACtx.ReserveItem(Result);
  end;

  function Immediate(AType: TTopazIRDataType; AValue: Int64): TTopazIRData;
  begin
    Result := TTopazIRData.Create(AType, dlImmediate, UInt64(AValue));
  end;

  procedure Convert(var AData: TTopazIRData; AType: TTopazIRDataType);
  var
    Converted: TTopazIRData;
  begin
    if AData.Typ = AType then
      exit;
    Converted := NewTemp(AType);
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opCnv, Converted, AData));
    ACtx.FreeItem(AData);
    AData := Converted;
  end;

  function SkipWhen(ACode: TTopazIROpCode; const ALeft, ARight: TTopazIRData): SizeInt;
  begin
    Result := ACtx.Instructions.Size;
    ACtx.Instructions.Add(TTopazIRInstruction.Create(ACode,
      Default(TTopazIRData), ALeft, ARight));
  end;

  procedure Land(AIndex: SizeInt);
  var
    Instruction: TTopazIRInstruction;
  begin
    Instruction := ACtx.Instructions[AIndex];
    Instruction.Dest.Imm := ACtx.Instructions.Size;
    ACtx.Instructions[AIndex] := Instruction;
  end;

  procedure Fail;
  begin
    raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
      secIllegalExpression, []);
  end;

begin
  Call := TTopazCallExpression(AExpr);
  Arguments := CallArguments(Call);
  Values := nil;
  if Assigned(Arguments) then begin
    SetLength(Values, Arguments.Count);
    for I := 0 to High(Values) do
      Values[I] := CompileExpr(Arguments[I], ACtx);
  end else if Assigned(Call.Arguments) then
    Values := [CompileExpr(Call.Arguments, ACtx)];
  SetLength(Kinds, Length(Values));
  for I := 0 to High(Values) do
    Kinds[I] := Values[I].Typ;
  Target := IntrinsicType(AName, Kinds);
  if Target = dtInvalid then
    Fail;

  if (AName = 'MIN') or (AName = 'MAX') then begin
    for I := 0 to High(Values) do
      Convert(Values[I], Target);
    Result := NewTemp(Target);
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opStore, Result, Values[0]));
    for I := 1 to High(Values) do begin
      if AName = 'MIN' then
        Jump := SkipWhen(opJumpGreaterEqual, Values[I], Result)
      else
        Jump := SkipWhen(opJumpLessEqual, Values[I], Result);
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opStore, Result, Values[I]));
      Land(Jump);
    end;
  end else if AName = 'ABS' then begin
    Convert(Values[0], dtInt64);
    Result := NewTemp(dtInt64);
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opStore, Result, Values[0]));
    Jump := SkipWhen(opJumpGreaterEqual, Values[0], Immediate(dtInt64, 0));
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opNeg, Result, Values[0]));
    Land(Jump);
  end else if AName = 'SIGN' then begin
    Operand := Values[0].Typ;
    Result := NewTemp(dtInt32);
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opStore, Result,
      Immediate(dtInt32, 0)));
    Jump := SkipWhen(opJumpLessEqual, Values[0], Immediate(Operand, 0));
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opStore, Result,
      Immediate(dtInt32, 1)));
    Land(Jump);
    Jump := SkipWhen(opJumpGreaterEqual, Values[0], Immediate(Operand, 0));
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opStore, Result,
      Immediate(dtInt32, -1)));
    Land(Jump);
  end else if (AName = 'FLOOR') or (AName = 'CEILING') or
    (AName = 'TRUNCATE') then begin
    Operand := Values[0].Typ;
    Result := NewTemp(dtInt64);
    if Operand = dtInt64 then
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opStore, Result, Values[0]))
    else
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opCnv, Result, Values[0]));
    if (Operand in [dtSingle, dtDouble]) and (AName <> 'TRUNCATE') then begin
      Truncated := NewTemp(dtInt64);
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opStore, Truncated, Result));
      Back := NewTemp(Operand);
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opCnv, Back, Truncated));
      if AName = 'FLOOR' then begin
        Jump := SkipWhen(opJumpGreaterEqual, Values[0], Back);
        ACtx.Instructions.Add(TTopazIRInstruction.Create(opSub, Result,
          Truncated, Immediate(dtInt64, 1)));
      end else begin
        Jump := SkipWhen(opJumpLessEqual, Values[0], Back);
        ACtx.Instructions.Add(TTopazIRInstruction.Create(opAdd, Result,
          Truncated, Immediate(dtInt64, 1)));
      end;
      Land(Jump);
      ACtx.FreeItem(Truncated);
      ACtx.FreeItem(Back);
    end;
  end else begin
    if not FKernel or not IRMathFunction(AName, MathFunction) then
      Fail;
    Convert(Values[0], Target);
    Result := NewTemp(Target);
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opMath, Result, Values[0],
      Immediate(dtInt32, Ord(MathFunction))));
  end;

  for I := 0 to High(Values) do
    ACtx.FreeItem(Values[I]);
end;

function TTopazIRCompiler.CompileInline(const AExpr: TTopazExpression;
  ADecl: TTopazFuncDeclStatement; AModuleID: UInt32;
  const ACtx: TTopazIRFunctionContext): TTopazIRData;
var
  Call: TTopazCallExpression;
  Arguments: TTopazExpressions;
  Actual: array of TTopazExpression;
  Values: array of TTopazIRData;
  Types: array of TTopazIRDataType;
  ReturnType, SavedReturnType: TTopazIRDataType;
  Scope, Caller: TTopazIRVariables;
  Iterator: specialize TTopazHashMap<UnicodeString, TTopazIRVariable,
    TTopazHashMapStringFunction>.TTopazHashMapIterator;
  Variable: TTopazIRVariable;
  SavedExits: array of SizeInt;
  SavedLoops: array of TTopazIRLoopContext;
  Patch: TTopazIRInstruction;
  SavedModule: SizeInt;
  Count, I: SizeInt;

  procedure Fail;
  begin
    raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
      secIllegalExpression, []);
  end;

  procedure Convert(var AData: TTopazIRData; AType: TTopazIRDataType);
  var
    Converted: TTopazIRData;
  begin
    if AData.Typ = AType then
      exit;
    if not (((AData.Typ = dtInt32) and (AType in [dtInt64, dtDouble])) or
       ((AData.Typ = dtInt64) and (AType = dtDouble)) or
       ((AData.Typ = dtSingle) and (AType = dtDouble))) then
      Fail;
    Converted := TTopazIRData.Create(AType);
    ACtx.ReserveItem(Converted);
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opCnv, Converted, AData));
    ACtx.FreeItem(AData);
    AData := Converted;
  end;

begin
  for I := 0 to High(FInlined) do
    if FInlined[I] = ADecl then
      Fail;
  if Length(FInlined) >= 16 then
    Fail;

  Call := TTopazCallExpression(AExpr);
  Arguments := CallArguments(Call);
  Actual := nil;
  if Assigned(Arguments) then begin
    SetLength(Actual, Arguments.Count);
    for I := 0 to High(Actual) do
      Actual[I] := Arguments[I];
  end else if Assigned(Call.Arguments) then
    Actual := [Call.Arguments];
  Count := ADecl.Prototype.Params.Count;
  if Length(Actual) > Count then
    Fail;

  SetLength(Types, Count);
  SavedModule := FModuleID;
  FModuleID := AModuleID;
  try
    for I := 0 to Count - 1 do begin
      if ADecl.Prototype.Params[I].ParamRefType = prfRef then
        Fail;
      Types[I] := GetTypeKind(ADecl.Prototype.Params[I].ParamXType);
    end;
    ReturnType := GetTypeKind(ADecl.Prototype.ReturnType);
  finally
    FModuleID := SavedModule;
  end;
  if ReturnType in IR_DATATYPE_ARRAYS then
    Fail;

  SetLength(Values, Count);
  for I := 0 to Count - 1 do begin
    if Types[I] in IR_DATATYPE_ARRAYS then begin
      if (I > High(Actual)) or (Actual[I].Kind <> ekVarConst) then
        Fail;
      Values[I] := ACtx.GetVar(
        TTopazVarConstExpression(Actual[I]).Identifier.Term, Actual[I]).Data;
      if Values[I].Typ <> Types[I] then
        Fail;
      continue;
    end;
    if I <= High(Actual) then
      Values[I] := CompileExpr(Actual[I], ACtx)
    else begin
      if not Assigned(ADecl.Prototype.Params[I].DefaultValue) then
        Fail;
      SavedModule := FModuleID;
      FModuleID := AModuleID;
      try
        Values[I] := CompileExpr(ADecl.Prototype.Params[I].DefaultValue, ACtx);
      finally
        FModuleID := SavedModule;
      end;
    end;
    Convert(Values[I], Types[I]);
  end;

  Result := TTopazIRData.Create(ReturnType);
  ACtx.ReserveItem(Result);

  SavedModule := FModuleID;
  SavedReturnType := ACtx.ReturnType;
  SavedExits := FExitJumps;
  SavedLoops := FLoopContexts;
  FModuleID := AModuleID;
  ACtx.ReturnType := ReturnType;
  FExitJumps := nil;
  FLoopContexts := nil;
  Insert(ADecl, FInlined, Length(FInlined));
  Scope := TTopazIRVariables.Create;
  Caller := ACtx.SwapVariables(Scope);
  try
    ACtx.NewVar('RESULT', ReturnType, nil);
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opStore,
      ACtx.GetVar('RESULT', ADecl).Data,
      TTopazIRData.Create(ReturnType, dlImmediate, 0)));
    for I := 0 to Count - 1 do begin
      if Types[I] in IR_DATATYPE_ARRAYS then begin
        Variable := Default(TTopazIRVariable);
        Variable.Name := TopazUpperCase(ADecl.Prototype.Params[I].Name.Term);
        Variable.Data := Values[I];
        ACtx.Variables[Variable.Name] := Variable;
        continue;
      end;
      if not ACtx.NewVar(ADecl.Prototype.Params[I].Name.Term, Types[I], nil) then
        Fail;
      ACtx.Instructions.Add(TTopazIRInstruction.Create(opStore,
        ACtx.GetVar(ADecl.Prototype.Params[I].Name.Term, ADecl).Data, Values[I]));
      ACtx.FreeItem(Values[I]);
    end;
    CompileBlock(ADecl.Body, ACtx);
    for I := 0 to High(FExitJumps) do begin
      Patch := ACtx.Instructions[FExitJumps[I]];
      Patch.Dest.Imm := ACtx.Instructions.Size;
      ACtx.Instructions[FExitJumps[I]] := Patch;
    end;
    ACtx.Instructions.Add(TTopazIRInstruction.Create(opStore, Result,
      ACtx.GetVar('RESULT', ADecl).Data));
    Iterator := ACtx.Variables.First;
    while Iterator.IsPresent do begin
      Variable := Iterator.Node^.Value;
      if not (Variable.Data.Typ in IR_DATATYPE_ARRAYS) then
        ACtx.FreeItem(Variable.Data);
      Iterator.Next;
    end;
  finally
    ACtx.SwapVariables(Caller);
    Scope.Free;
    SetLength(FInlined, Length(FInlined) - 1);
    FLoopContexts := SavedLoops;
    FExitJumps := SavedExits;
    ACtx.ReturnType := SavedReturnType;
    FModuleID := SavedModule;
  end;
end;

constructor TTopazIRCompiler.Create(AVM: TTopazVirtualMachineBase;
  AEmitter: TTopazXEmitter; AModuleID: SizeInt);
begin
  inherited Create;

  FVM := AVM;
  FEmitter := AEmitter;
  FModuleID := AModuleID;
end;

procedure TTopazIRCompiler.Compile(AFuncStmt: TTopazFuncDeclStatement; out
  ACtx: TTopazIRFunctionContext);
begin
  FLoopContexts := nil;
  CompileFunc(AFuncStmt, ACtx);

  if Assigned(ACtx) and not FKernel then
    ACtx.Optimize(FVM.OptimizationLevel);
end;
