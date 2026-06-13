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
    dlRegister, dlStack, dlParentStack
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
    Dest: TTopazIRData;
  public
    class operator = (A, B: TTopazIRInstruction): Boolean;
  end;

  TTopazIRInstructions = class(specialize TTopazList<TTopazIRInstruction>);
  TTopazIRInstructionsOptimizeProc = procedure (constref AInstructions: TTopazIRInstructions) of object;

  { TTopazIRVariable }

  TTopazIRVariable = record
    Name: UnicodeString;
    Data: TTopazIRData;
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
    FInstructions: TTopazIRInstructions;
    FName: UnicodeString;
    FParent: TTopazIRFunctionContext;
    FReturnType: TTopazIRDataType;
    FSubcontexts: TTopazIRFunctionContexts;
    FVariables: TTopazIRVariables;

    procedure SetParams(AParams: TTopazIRParams);
  public
    constructor Create(AParent: TTopazIRFunctionContext;
      AParams: TTopazIRParams; AName: UnicodeString = '');
    destructor Destroy; override;

    procedure Optimize(AOptimizeProc: TTopazIRInstructionsOptimizeProc);
    function GetVar(AName: TTopazSourceString; AElmt: TTopazAbstractElement): TTopazIRVariable;

    property Parent: TTopazIRFunctionContext read FParent;
    property Subcontexts: TTopazIRFunctionContexts read FSubcontexts;
    property Name: UnicodeString read FName;
    property Variables: TTopazIRVariables read FVariables;
    property Instructions: TTopazIRInstructions read FInstructions;
    property ReturnType: TTopazIRDataType read FReturnType write FReturnType;
  end;

  { TTopazIRCompiler }

  TTopazIRCompiler = class
  private
    FVM: TTopazVirtualMachineBase;
    FEmitter: TTopazXEmitter;
    FModuleID: SizeInt;
  protected
    procedure CompileBlock(AStmt: TTopazStatement;
      const ACtx: TTopazIRFunctionContext);
    procedure CompileFunc(AFuncStmt: TTopazFuncDeclStatement;
      out ACtx: TTopazIRFunctionContext);

    function GetExpressionDataType(const AExpr: TTopazExpression;
      const ACtx: TTopazIRFunctionContext): TTopazIRDataType;
    function GetTypeKind(const AExpr: TTopazExpression): TTopazIRDataType;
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

{ TTopazIRCompiler }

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
    //skExpression:
      //EmitExpressionToRegister(TTopazExpressionStatement(AStmt).Expression, 0, ACode, AState);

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

      if Data.Typ in [dtDouble, dtSingle] then

      else
        ;
    end;

  ACtx := TTopazIRFunctionContext.Create(nil, Params, AFuncStmt.Name.Term);

  if Assigned(AFuncStmt.Prototype.ReturnType) then
    ACtx.ReturnType := GetTypeKind(AFuncStmt.Prototype.ReturnType);

  CompileBlock(AFuncStmt.Body, ACtx);
end;

function TTopazIRCompiler.GetExpressionDataType(const AExpr: TTopazExpression;
  const ACtx: TTopazIRFunctionContext): TTopazIRDataType;

  function GetExpressionKind(const AEx: TTopazExpression): TTopazIRDataType; forward;

  function GetBinaryExprKind: TTopazIRDataType;
  var
    Ex: TTopazBinaryExpression absolute AExpr;
    OKind, LKind, RKind: TTopazIRDataType;
  begin
    Result := dtInt64;

    if Ex.Operation.Kind in [stkNotEqual..stkIs] then
      exit(dtBoolean);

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
        Result := GetBinaryExprKind;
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
