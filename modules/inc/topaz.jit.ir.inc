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
    dtPointer
  );

  TTopazIRDataLocalisation = (
    dlImmediate, dlRegister, dlStack, dlParentStack
  );

  { TTopazIRData }

  TTopazIRData = record
    Imm: UInt64;
    Ref: Boolean;
    Typ: TTopazIRDataType;
    Loc: TTopazIRDataLocalisation;
  end;

  TTopazIROpCode = (
    opNone,
    opLoad, opStore,
    opCall, opRet,
    opCnv,
    opNeg, opNot,
    opAdd, opSub, opMul, opDiv, opMod, opPow,
    opShl, opShr, opOr, opXor, opAnd,
    opCmp,
    opInstCall
  );

  { TTopazIRInstruction }

  TTopazIRInstruction = record
  public
    Code: TTopazIROpCode;
    Dest, Src1, Src2: TTopazIRData;
  public
    class operator = (A, B: TTopazIRInstruction): Boolean;
  end;

  TTopazIRInstructions = class(specialize TTopazList<TTopazIRInstruction>);
  TTopazIRInstructionsOptimizeProc = procedure (constref AInstructions: TTopazIRInstructions) of object;

  { TTopazIRVariable }

  TTopazIRVariable = record
    Name: UnicodeString;
    Data: TTopazIRData;
    Constant: Boolean;
    case IsArgument: Boolean of
      False: (Lvl: Integer);
      True: ();
  end;

  TTopazIRParams = array of TTopazIRVariable;
  TTopazIRVariables = class(specialize TTopazHashMap<UnicodeString, TTopazIRVariable, TTopazHashMapStringFunction>);

  TTopazIRFunctionContext = class;
  TTopazIRFunctionContexts = class(specialize TTopazObjectList<TTopazIRFunctionContext>);

  { TTopazIRFunctionContext }

  TTopazIRFunctionContext = class
  private
    FFloatRegisters: SizeInt;
    FInstructions: TTopazIRInstructions;
    FIntegerRegisters: SizeInt;
    FName: UnicodeString;
    FParent: TTopazIRFunctionContext;
    FReturnType: TTopazIRDataType;
    FStackSize: SizeInt;
    FSubcontexts: TTopazIRFunctionContexts;
    FVariables: TTopazIRVariables;

    procedure SetParams(AParams: TTopazIRParams);
  public
    constructor Create(AParent: TTopazIRFunctionContext;
      AParams: TTopazIRParams; AName: UnicodeString = '');
    destructor Destroy; override;

    procedure Optimize(AOptimizeProc: TTopazIRInstructionsOptimizeProc);
    function GetVar(AName: TTopazSourceString; AElmt: TTopazAbstractElement): TTopazIRVariable;
    function HasVar(AName: TTopazSourceString): Boolean; overload;
    function HasVar(AName: TTopazSourceString; out AVariable: TTopazIRVariable): Boolean; overload;
    function NewVar(AName: TTopazSourceString; AType: TTopazIRDataType;
      AIsConst: Boolean = False; AByRef: Boolean = False): Boolean;

    property Parent: TTopazIRFunctionContext read FParent;
    property Subcontexts: TTopazIRFunctionContexts read FSubcontexts;
    property Name: UnicodeString read FName;
    property Variables: TTopazIRVariables read FVariables;
    property Instructions: TTopazIRInstructions read FInstructions;
    property ReturnType: TTopazIRDataType read FReturnType write FReturnType;
    property IntegerRegisters: SizeInt read FIntegerRegisters;
    property FloatRegisters: SizeInt read FFloatRegisters;
    property StackSize: SizeInt read FStackSize;
  end;

  { TTopazIRCompiler }

  TTopazIRCompiler = class
  private
    FVM: TTopazVirtualMachineBase;
    FEmitter: TTopazXEmitter;
    FModuleID: SizeInt;
  protected
    procedure CompileExpr(AExpr: TTopazExpression;
      const ACtx: TTopazIRFunctionContext);
    procedure CompileBlock(AStmt: TTopazStatement;
      const ACtx: TTopazIRFunctionContext);
    procedure CompileFunc(AFuncStmt: TTopazFuncDeclStatement;
      out ACtx: TTopazIRFunctionContext);

    function GetExpressionDataType(const AExpr: TTopazExpression;
      const ACtx: TTopazIRFunctionContext): TTopazIRDataType;
    function GetTypeKind(const AExpr: TTopazExpression): TTopazIRDataType;
    function GetConstantValue(const AExpr: TTopazExpression;
      const ACtx: TTopazIRFunctionContext; out AData: TTopazIRData): Boolean;
    procedure Optimize(constref AInstructions: TTopazIRInstructions);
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
    else Result := dtInvalid;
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
      IntVal := Int64(UIntVal); FloatVal := UIntVal;
    end;
    dtUInt16: begin
      UIntVal := Word(AData.Imm);
      IntVal := Int64(UIntVal); FloatVal := UIntVal;
    end;
    dtUInt32: begin
      UIntVal := Cardinal(AData.Imm);
      IntVal := Int64(UIntVal); FloatVal := UIntVal;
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
      IntVal := Int64(UIntVal); FloatVal := UIntVal;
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
    if AType in [dtDouble, dtSingle, dtCurrency] then begin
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
    else SrcStr := UnicodeString(IntToStr(IntVal));
  end;

  case AType of
    dtInt8:
      if SrcIsFloat then
        AData.Imm := UInt64(ShortInt(Trunc(FloatVal)))
      else if AData.Typ = dtUInt64 then
        AData.Imm := UInt64(ShortInt(UIntVal))
      else AData.Imm := UInt64(ShortInt(IntVal));
    dtInt16:
      if SrcIsFloat then
        AData.Imm := UInt64(SmallInt(Trunc(FloatVal)))
      else if AData.Typ = dtUInt64 then
        AData.Imm := UInt64(SmallInt(UIntVal))
      else AData.Imm := UInt64(SmallInt(IntVal));
    dtInt32:
      if SrcIsFloat then
        AData.Imm := UInt64(LongInt(Trunc(FloatVal)))
      else if AData.Typ = dtUInt64 then
        AData.Imm := UInt64(LongInt(UIntVal))
      else AData.Imm := UInt64(LongInt(IntVal));
    dtInt64:
      if SrcIsFloat then
        AData.Imm := UInt64(Int64(Trunc(FloatVal)))
      else if AData.Typ = dtUInt64 then
        AData.Imm := UInt64(Int64(UIntVal))
      else AData.Imm := UInt64(Int64(IntVal));
    dtUInt8, dtChar:
      if SrcIsFloat then
        AData.Imm := Byte(Trunc(FloatVal))
      else if AData.Typ = dtUInt64 then
        AData.Imm := Byte(UIntVal)
      else AData.Imm := Byte(IntVal);
    dtUInt16, dtWideChar:
      if SrcIsFloat then
        AData.Imm := Word(Trunc(FloatVal))
      else if AData.Typ = dtUInt64 then
        AData.Imm := Word(UIntVal)
      else AData.Imm := Word(IntVal);
    dtUInt32:
      if SrcIsFloat then
        AData.Imm := Cardinal(Trunc(FloatVal))
      else if AData.Typ = dtUInt64 then
        AData.Imm := Cardinal(UIntVal)
      else AData.Imm := Cardinal(IntVal);
    dtUInt64, dtPointer:
      if SrcIsFloat then
        AData.Imm := UInt64(Trunc(FloatVal))
      else if AData.Typ = dtUInt64 then
        AData.Imm := UInt64(UIntVal)
      else AData.Imm := UInt64(IntVal);
    dtSingle: begin
      if SrcIsFloat then
        TmpSingle := Single(FloatVal)
      else if AData.Typ = dtUInt64 then
        TmpSingle := Single(UIntVal)
      else TmpSingle := Single(IntVal);

      AData.Imm := 0;
      Move(TmpSingle, AData.Imm, SizeOf(Single));
    end;
    dtDouble: begin
      if SrcIsFloat then
        FloatVal := Double(FloatVal)
      else if AData.Typ = dtUInt64 then
        FloatVal := Double(UIntVal)
      else FloatVal := Double(IntVal);

      Move(FloatVal, AData.Imm, SizeOf(Double));
    end;
    dtBoolean: begin
      if SrcIsFloat then
        AData.Imm := Ord(FloatVal <> 0.0)
      else if AData.Typ = dtUInt64 then
        AData.Imm := Ord(UIntVal <> 0)
      else if SrcIsString then
        AData.Imm := Ord(Length(SrcStr) > 0)
      else AData.Imm := Ord(IntVal <> 0);
    end;
    dtCurrency: begin
      if SrcIsFloat then
        IntVal := Trunc(FloatVal * 10000.0)
      else if AData.Typ = dtUInt64 then
        IntVal := Int64(UIntVal * 10000)
      else IntVal := IntVal * 10000;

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
  Result := True;
end;

{ TTopazIRInstruction }

class operator TTopazIRInstruction. = (A, B: TTopazIRInstruction): Boolean;
begin
  Result := (A.Code = B.Code);
end;

{ TTopazIRFunctionContext }

procedure TTopazIRFunctionContext.SetParams(AParams: TTopazIRParams);
var
  i: SizeInt;
begin
  for i := Low(AParams) to High(AParams) do begin
    AParams[i].IsArgument := True;
    FVariables[AParams[i].Name] := AParams[i];

    case AParams[i].Data.Loc of
      dlRegister:
        if AParams[i].Data.Typ in [dtDouble, dtSingle, dtCurrency] then
          Inc(FFloatRegisters)
        else
          Inc(FIntegerRegisters);
      dlStack:
        Inc(FStackSize);
    end;
  end;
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
  FStackSize := 0;
  FIntegerRegisters := 0;
  FFloatRegisters := 0;

  SetParams(AParams);
end;

destructor TTopazIRFunctionContext.Destroy;
begin
  FSubcontexts.Free;
  FInstructions.Free;
  FVariables.Free;

  inherited Destroy;
end;

procedure TTopazIRFunctionContext.Optimize(
  AOptimizeProc: TTopazIRInstructionsOptimizeProc);
var
  i: SizeInt;
begin
  if not Assigned(AOptimizeProc) then
    exit;

  AOptimizeProc(FInstructions);

  for i := 0 to FSubcontexts.Count - 1 do
    FSubcontexts[i].Optimize(AOptimizeProc);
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
  AType: TTopazIRDataType; AIsConst: Boolean; AByRef: Boolean): Boolean;
var
  V: TTopazIRVariable;

  procedure AddToStack; inline;
  begin
    V.Data.Loc := dlStack;
    V.Data.Imm := FStackSize;
    Inc(FStackSize);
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

  if AType in [dtDouble, dtSingle, dtCurrency] then begin
    if FFloatRegisters < FLOAT_REGISTERS then begin
      V.Data.Loc := dlRegister;
      V.Data.Imm := FFloatRegisters;
      Inc(FFloatRegisters);
    end else AddToStack;
  end else if FIntegerRegisters < INTEGER_REGISTERS then begin
    V.Data.Loc := dlRegister;
    V.Data.Imm := FIntegerRegisters;
    Inc(FIntegerRegisters);
  end else AddToStack;

  FVariables[AName] := V;
end;

{ TTopazIRCompiler }

procedure TTopazIRCompiler.CompileExpr(AExpr: TTopazExpression;
  const ACtx: TTopazIRFunctionContext);
var
  Instruction: TTopazIRInstruction;
  ConstData: TTopazIRData;
begin
  if not Assigned(AExpr) then
    exit;

  if GetConstantValue(AExpr, ACtx, ConstData) then begin
    Instruction.Code := opLoad;
    //Instruction.Dest := ;
  end;
end;

procedure TTopazIRCompiler.CompileBlock(AStmt: TTopazStatement;
  const ACtx: TTopazIRFunctionContext);
var
  i: SizeInt;
begin
  if not Assigned(AStmt) then
    exit;

  case AStmt.Kind of
    skBlock:
      for i := 0 to TTopazBlockStatement(AStmt).Statements.Count - 1 do
        CompileBlock(TTopazBlockStatement(AStmt).Statements[i], ACtx);
    skExpression:
      CompileExpr(TTopazExpressionStatement(AStmt).Expression, ACtx);

    else raise ETopazSyntaxError.Create(AStmt.StartPos, AStmt.EndPos, secIllegalExpression, []);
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
begin
  ACtx := nil;
  SetLength(Params, AFuncStmt.Prototype.Params.Count);

  for i := Low(Params) to High(Params) do
    with Params[i] do begin
      Name := TopazUpperCase(AFuncStmt.Prototype.Params[i].Name.Term);
      IsArgument := True;
      Data.Typ := GetTypeKind(AFuncStmt.Prototype.Params[i].ParamXType);
      Data.Ref := AFuncStmt.Prototype.Params[i].ParamRefType = prfRef;

      if Data.Typ in [dtDouble, dtSingle, dtCurrency] then begin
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

  ACtx := TTopazIRFunctionContext.Create(nil, Params, AFuncStmt.Name.Term);

  if Assigned(AFuncStmt.Prototype.ReturnType) then begin
    ACtx.ReturnType := GetTypeKind(AFuncStmt.Prototype.ReturnType);
    ACtx.NewVar('RESULT', ACtx.ReturnType);
  end;

  CompileBlock(AFuncStmt.Body, ACtx);
end;

function TTopazIRCompiler.GetExpressionDataType(const AExpr: TTopazExpression;
  const ACtx: TTopazIRFunctionContext): TTopazIRDataType;

  function GetExpressionKind(const AEx: TTopazExpression): TTopazIRDataType; forward;

  function GetBinaryExprKind(const AEx: TTopazExpression): TTopazIRDataType;
  var
    Ex: TTopazBinaryExpression absolute AEx;
    OKind, LKind, RKind: TTopazIRDataType;
  begin
    Result := dtInt64;

    case Ex.Operation.Kind of
      stkNotEqual..stkIs:
        exit(dtBoolean);
      stkDivR:
        exit(dtDouble);
    end;

    LKind := GetExpressionKind(Ex.Left);
    RKind := GetExpressionKind(Ex.Right);

    for OKind in [dtDouble, dtSingle, dtCurrency] do
      if (LKind = OKind) or (RKind = OKind) then
        exit(OKind);
  end;

  function GetExpressionKind(const AEx: TTopazExpression): TTopazIRDataType;
  begin
    case AEx.Kind of
      ekLiteral:
        Result := ObjectKindToIR(TTopazObjectKind(FVM.GetObjectKind(TTopazXLiteralExpression(AEx).ObjectPtr)));
      ekUnary:
        Result := GetExpressionKind(TTopazUnaryExpression(AEx).Operand);
      ekBinary:
        Result := GetBinaryExprKind(AEx);
      ekAssignment:
        Result := ACtx.GetVar(TTopazAssignmentExpression(AEx).Identifier.Term, AEx).Data.Typ;
      ekComplexAssignment:
        Result := GetExpressionKind(TTopazComplexAssignmentExpression(AEx).Element);
      ekEnhancedString:
        Result := dtUnicodeString;
      else Result := dtInvalid;
    end;
  end;

begin
  Result := GetExpressionKind(AExpr);
end;

function TTopazIRCompiler.GetTypeKind(const AExpr: TTopazExpression
  ): TTopazIRDataType;
var
  id: UInt32;
begin
  id := FEmitter.GetType(AExpr, FModuleID);
  Result := ObjectKindToIR(TTopazObjectKind(FVM.GetTypeKind(FVM.GetType(FModuleID, id))));

  if Result = dtInvalid then
    raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos, secIllegalExpression, []);
end;

function TTopazIRCompiler.GetConstantValue(const AExpr: TTopazExpression;
  const ACtx: TTopazIRFunctionContext; out AData: TTopazIRData): Boolean;

  procedure AnalyzeLiteral;
  var
    Lit: TTopazXLiteralExpression absolute AExpr;
    LData: Pointer;
  begin
    Result := True;
    LData := FVM.GetObjectDataPtr(Lit.ObjectPtr);

    AData.Ref := False;
    AData.Typ := GetTypeKind(AExpr);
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
      else Result := False;
    end;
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
            PSingle(@PData)^ := -PSingle(@PData)^;
        end;
      dtDouble:
        case Unary.Operation.Kind of
          stkMinus:
            PDouble(@PData)^ := -PDouble(@PData)^;
        end;
      dtCurrency:
        case Unary.Operation.Kind of
          stkMinus:
            PCurrency(@PData)^ := -PCurrency(@PData)^;
        end;
      dtBoolean:
        case Unary.Operation.Kind of
          stkNot:
            PBoolean(@PData)^ := not PBoolean(@PData)^;
        end;
      dtInt8:
        case Unary.Operation.Kind of
          stkMinus:
            PInt8(@PData)^ := -PInt8(@PData)^;
          stkNot:
            PInt8(@PData)^ := not PInt8(@PData)^;
        end;
      dtInt16:
        case Unary.Operation.Kind of
          stkMinus:
            PInt16(@PData)^ := -PInt16(@PData)^;
          stkNot:
            PInt16(@PData)^ := not PInt16(@PData)^;
        end;
      dtInt32:
        case Unary.Operation.Kind of
          stkMinus:
            PInt32(@PData)^ := -PInt32(@PData)^;
          stkNot:
            PInt32(@PData)^ := not PInt32(@PData)^;
        end;
      dtInt64:
        case Unary.Operation.Kind of
          stkMinus:
            PInt64(@PData)^ := -PInt64(@PData)^;
          stkNot:
            PInt64(@PData)^ := not PInt64(@PData)^;
        end;
      dtUInt8:
        case Unary.Operation.Kind of
          stkMinus:
            PUInt8(@PData)^ := -PUInt8(@PData)^;
          stkNot:
            PUInt8(@PData)^ := not PUInt8(@PData)^;
        end;
      dtUInt16:
        case Unary.Operation.Kind of
          stkMinus:
            PUInt16(@PData)^ := -PUInt16(@PData)^;
          stkNot:
            PUInt16(@PData)^ := not PUInt16(@PData)^;
        end;
      dtUInt32:
        case Unary.Operation.Kind of
          stkMinus:
            PUInt32(@PData)^ := -PUInt32(@PData)^;
          stkNot:
            PUInt32(@PData)^ := not PUInt32(@PData)^;
        end;
      dtUInt64:
        case Unary.Operation.Kind of
          stkMinus:
            PUInt64(@PData)^ := -PUInt64(@PData)^;
          stkNot:
            PUInt64(@PData)^ := not PUInt64(@PData)^;
        end;
    end;

    Move(PData^, AData.Imm, IRTypeDataSize(AData.Typ));
  end;

  procedure AnalyzeBinary;
  var
    Binary: TTopazBinaryExpression absolute AExpr;
    LData, RData: TTopazIRData;
    DTyp: TTopazIRDataType;
  begin
    if not GetConstantValue(Binary.Left, ACtx, LData) or not GetConstantValue(Binary.Right, ACtx, RData) then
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
            PInt64(@AData.Imm)^ := PInt64(@LData.Imm)^ shr PInt64(@RData.Imm)^;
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
          // todo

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
      AnalyzeLiteral;
    ekUnary:
      AnalyzeUnary;
    ekBinary:
      AnalyzeBinary;
  end;
end;

procedure TTopazIRCompiler.Optimize(constref AInstructions: TTopazIRInstructions
  );
begin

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
  CompileFunc(AFuncStmt, ACtx);

  if Assigned(ACtx) then
    ACtx.Optimize(@Optimize);
end;
