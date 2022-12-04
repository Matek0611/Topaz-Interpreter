unit Topaz.Parser.Statements;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, Topaz.SourceUtils, Topaz.FastContainers,
  Topaz.Parser.Common, Topaz.ExternalCalls;

type

  { TTopazErrorStatement }

  TTopazErrorStatement = class(TTopazStatement)
  public
    function AsString: TTopazSourceString; override;
  end;

  { TTopazExpressionStatement }

  TTopazExpressionStatement = class(TTopazStatement)
  protected
    FExpression: TTopazExpression;
  public
    constructor Create(const AExpr: TTopazExpression);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property Expression: TTopazExpression read FExpression write FExpression;
  end;

  { TTopazVarConstDeclStatement }

  TTopazVarConstDeclStatement = class(TTopazStatement)
  protected
    FName: TTopazSourceToken;
    FIsConst: Boolean;
    FExpression, FTyp: TTopazExpression;
  public
    constructor Create(const AName: TTopazSourceToken; const AType,
      AExpr: TTopazExpression; const AIsConst: Boolean);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property Expression: TTopazExpression read FExpression write FExpression;
    property IsConst: Boolean read FIsConst write FIsConst;
    property Name: TTopazSourceToken read FName write FName;
    property Typ: TTopazExpression read FTyp write FTyp;
  end;

  { TTopazFuncDeclStatement }

  TTopazFuncDeclStatement = class(TTopazStatement)
  private
    FIsAbstract: Boolean;
    FIsAsync: Boolean;
    FIsExternal: Boolean;
    FIsGeneric: Boolean;
    FIsStatic: Boolean;
    FIsVarArgs: Boolean;
  protected
    FExternalName, FExternalDLL: TTopazExpression; // named funcs always, lambda must have both
    FName: TTopazSourceToken;
    FReturns: TTopazSourceToken;
    FParams: TTopazSourceTokenPairs;
    FParamsRefState: TTopazBoolList;
    FDefaultValues: TTopazExpressions;
    FBody: TTopazStatements;
    FDirectives: TTopazSourceTokenList;
    FGenericSpecs: TTopazSourceTokenList;
  public
    constructor Create(const AName, AReturns: TTopazSourceToken);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property Name: TTopazSourceToken read FName write FName;
    property Returns: TTopazSourceToken read FReturns write FReturns;
    property Params: TTopazSourceTokenPairs read FParams write FParams;
    property ParamsRefState: TTopazBoolList read FParamsRefState write FParamsRefState;
    property DefaultValues: TTopazExpressions read FDefaultValues write FDefaultValues;
    property Body: TTopazStatements read FBody write FBody;
    property Directives: TTopazSourceTokenList read FDirectives write FDirectives;
    property GenericSpecs: TTopazSourceTokenList read FGenericSpecs;
    property IsGeneric: Boolean read FIsGeneric write FIsGeneric;
    property IsVarArgs: Boolean read FIsVarArgs write FIsVarArgs;
    property IsAsync: Boolean read FIsAsync write FIsAsync;
    property IsStatic: Boolean read FIsStatic write FIsStatic;
    property IsAbstract: Boolean read FIsAbstract write FIsAbstract;
    property IsExternal: Boolean read FIsExternal write FIsExternal;
    property ExternalName: TTopazExpression read FExternalName write FExternalName;
    property ExternalDLL: TTopazExpression read FExternalDLL write FExternalDLL;
  end;

  { TTopazOperatorDeclStatement }

  TTopazOperatorDeclStatement = class(TTopazStatement)  // szukanie operatorów od dołu listy (by dla danego wzorca był zastosowany ostatni zadeklarowany)
  protected
    FName: TTopazSourceToken;
    FReturns: TTopazSourceToken;
    FParams: TTopazSourceTokenList; // const only
    FBody: TTopazStatements;
    FIsGlobal: Boolean;
  public
    constructor Create(const AName, AReturns: TTopazSourceToken;
      const AParams: TTopazSourceTokenList; const ABody: TTopazStatements;
      const AGlobal: Boolean);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property Name: TTopazSourceToken read FName write FName;
    property Returns: TTopazSourceToken read FReturns write FReturns;
    property Params: TTopazSourceTokenList read FParams write FParams;
    property Body: TTopazStatements read FBody write FBody;
    property IsGlobal: Boolean read FIsGlobal write FIsGlobal;
  end;

  TTopazVarConstDeclStatements = specialize TTopazObjectList<TTopazVarConstDeclStatement>;
  TTopazFuncDeclStatements = specialize TTopazObjectList<TTopazFuncDeclStatement>;
  TTopazOperatorDeclStatements = specialize TTopazObjectList<TTopazOperatorDeclStatement>;

  { TTopazPropertyDeclStatement }

  TTopazPropertyDeclStatement = class(TTopazStatement)
  protected
    FName, FTyp: TTopazSourceToken;
    FParams: TTopazSourceTokenPairs;
    FReadName, FWriteName: TTopazSourceToken;
    FReadFunc, FWriteFunc: TTopazExpression;
  public
    constructor Create(const AName, AType: TTopazSourceToken);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property Name: TTopazSourceToken read FName write FName;
    property Typ: TTopazSourceToken read FTyp write FTyp;
    property ReadName: TTopazSourceToken read FReadName write FReadName;
    property WriteName: TTopazSourceToken read FWriteName write FWriteName;
    property ReadFunc: TTopazExpression read FReadFunc write FReadFunc;
    property WriteFunc: TTopazExpression read FWriteFunc write FWriteFunc;
    property Params: TTopazSourceTokenPairs read FParams write FParams;
  end;

  TTopazPropertyDeclStatements = specialize TTopazObjectList<TTopazPropertyDeclStatement>;

  { TTopazClassDeclStatement }

  TTopazClassDeclStatement = class(TTopazStatement)
  protected
    FName: TTopazSourceToken;
    FIsInterface: Boolean;
    FIsSealed: Boolean;
    FParentClass: TTopazVarConstDeclStatement;
    FGenericTypes: TTopazSourceTokenList;
    FOperators: TTopazOperatorDeclStatements;
    FConstructors: TTopazFuncDeclStatements;
    FDestructor: TTopazFuncDeclStatement;
    FPrivateFields, FProtectedFields, FPublicFields: TTopazVarConstDeclStatements;
    FPrivateFuncs, FProtectedFuncs, FPublicFuncs: TTopazFuncDeclStatements;
    FProperties: TTopazPropertyDeclStatements;
  public
    constructor Create(const AName: TTopazSourceToken;
      const AParentClass: TTopazVarConstDeclStatement);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property Name: TTopazSourceToken read FName write FName;
    property IsSealed: Boolean read FIsSealed write FIsSealed;
    property IsInterface: Boolean read FIsInterface write FIsInterface;
    property ParentClass: TTopazVarConstDeclStatement read FParentClass write FParentClass;
    property GenericTypes: TTopazSourceTokenList read FGenericTypes;
    property Operators: TTopazOperatorDeclStatements read FOperators;
    property Constructors: TTopazFuncDeclStatements read FConstructors;
    property &Destructor: TTopazFuncDeclStatement read FDestructor write FDestructor;
    property PrivateFields: TTopazVarConstDeclStatements read FPrivateFields;
    property ProtectedFields: TTopazVarConstDeclStatements read FProtectedFields;
    property PublicFields: TTopazVarConstDeclStatements read FPublicFields;
    property PrivateFuncs: TTopazFuncDeclStatements read FPrivateFuncs;
    property ProtectedFuncs: TTopazFuncDeclStatements read FProtectedFuncs;
    property PublicFuncs: TTopazFuncDeclStatements read FPublicFuncs;
    property Properties: TTopazPropertyDeclStatements read FProperties;
  end;

  { TTopazSpecializedClassDeclStatement }

  TTopazSpecializedClassDeclStatement = class(TTopazStatement)
  protected
    FName: TTopazSourceToken;
    FSpecializePart: TTopazExpression;
  public
    constructor Create(const AName: TTopazSourceToken; const ASpec: TTopazExpression);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property Name: TTopazSourceToken read FName write FName;
    property SpecializePart: TTopazExpression read FSpecializePart write FSpecializePart;
  end;

  { TTopazBlockStatement }

  TTopazBlockStatement = class(TTopazStatement)
  private
    FContext: TObject;
  protected
    FStmts: TTopazStatements;
  public
    constructor Create(const AStmts: TTopazStatements);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property Statements: TTopazStatements read FStmts write FStmts;
    property Context: TObject read FContext write FContext;
  end;

  { TTopazPackStatement }

  TTopazPackStatement = class(TTopazBlockStatement)
  public
    constructor Create(const AStmts: TTopazStatements);

    function AsString: TTopazSourceString; override;
  end;

  { TTopazIfStatement }

  TTopazIfStatement = class(TTopazStatement)
  protected
    FCondition: TTopazExpression;
    FElseBranch: TTopazStatement;
    FTrueBranch: TTopazStatement;
  public
    constructor Create(const ACondition: TTopazExpression; const ATrue: TTopazStatement;
      const AElse: TTopazStatement = nil);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property Condition: TTopazExpression read FCondition;
    property TrueBranch: TTopazStatement read FTrueBranch;
    property ElseBranch: TTopazStatement read FElseBranch;
  end;

  { TTopazWhileStatement }

  TTopazWhileStatement = class(TTopazStatement)
  protected
    FCondition: TTopazExpression;
    FBody: TTopazStatement;
  public
    constructor Create(const ACondition: TTopazExpression; const ABody: TTopazStatement);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property Condition: TTopazExpression read FCondition;
    property Body: TTopazStatement read FBody;
  end;

  { TTopazLoopControlStatement }

  TTopazLoopControlStatement = class(TTopazStatement)
  private
    FCondition: TTopazExpression;
    FToken: TTopazSourceToken;
  public
    constructor Create(const AToken: TTopazSourceToken; const ACondition: TTopazExpression);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property Token: TTopazSourceToken read FToken;
    property Condition: TTopazExpression read FCondition;
  end;

  TTopazBreakExitType = (betDefault, betAll, betParam);

  { TTopazBreakStatement }

  TTopazBreakStatement = class(TTopazLoopControlStatement)
  private
    FExitParam: TTopazExpression;
    FExitType: TTopazBreakExitType;
    FLoopDepth: SizeInt;
  public
    constructor Create(const AToken: TTopazSourceToken;
      const ACondition, AExitParam: TTopazExpression;
      const AExitType: TTopazBreakExitType);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property ExitParam: TTopazExpression read FExitParam;
    property ExitType: TTopazBreakExitType read FExitType;
    property LoopDepth: SizeInt read FLoopDepth write FLoopDepth;
  end;

  { TTopazContinueStatement }

  TTopazContinueStatement = class(TTopazLoopControlStatement)
  public
    constructor Create(const AToken: TTopazSourceToken;
      const ACondition: TTopazExpression);

    function AsString: TTopazSourceString; override;
  end;

  ETopazBreakControl = class(ETopazException);
  ETopazContinueControl = class(ETopazException);

  { ETopazBreakWithParamControl }

  ETopazBreakWithParamControl = class(ETopazException)
  private
    FLoopsLeft: SizeInt;
  public
    constructor Create(const AMsg: string; const ALoopsLeft: SizeInt);

    property LoopsLeft: SizeInt read FLoopsLeft;
  end;

implementation

uses Topaz.Interpreter;

{ TTopazErrorStatement }

function TTopazErrorStatement.AsString: TTopazSourceString;
begin
  Result := '<error>';
end;

{ TTopazExpressionStatement }

constructor TTopazExpressionStatement.Create(const AExpr: TTopazExpression);
begin
  inherited Create;

  FKind := skExpression;

  FExpression := AExpr;
  SetPos(FExpression.StartPos, FExpression.EndPos);
end;

destructor TTopazExpressionStatement.Destroy;
begin
  if Assigned(FExpression) then FExpression.Free;

  inherited Destroy;
end;

function TTopazExpressionStatement.AsString: TTopazSourceString;
begin
  Result := FExpression.AsString;
end;

{ TTopazVarConstDeclStatement }

constructor TTopazVarConstDeclStatement.Create(const AName: TTopazSourceToken;
  const AType, AExpr: TTopazExpression; const AIsConst: Boolean);
begin
  inherited Create;

  FKind := skVarConstDecl;

  FName := AName;
  FTyp := AType;
  FIsConst := AIsConst;
  FExpression := AExpr;

  if Assigned(AExpr) then SetPos(FName.StartPos, AExpr.EndPos)
  else if Assigned(AType) then SetPos(FName.StartPos, FTyp.EndPos)
  else SetPos(FName.StartPos, FName.EndPos);
end;

destructor TTopazVarConstDeclStatement.Destroy;
begin
  if Assigned(FExpression) then FExpression.Free;
  if Assigned(FTyp) then FTyp.Free;

  inherited Destroy;
end;

function TTopazVarConstDeclStatement.AsString: TTopazSourceString;
begin
  if IsConst then Result := 'const'
  else Result := 'var';

  Result += FName.Term + ': ' + FTyp.ToString;

  if Assigned(FExpression) then
    Result += ' = ' + FExpression.AsString;
end;

{ TTopazFuncDeclStatement }

constructor TTopazFuncDeclStatement.Create(const AName,
  AReturns: TTopazSourceToken);
begin
  inherited Create;

  FKind:= skFuncDecl;

  FName := AName;
  FReturns := AReturns;
  FParams := TTopazSourceTokenPairs.Create();
  FParamsRefState := TTopazBoolList.Create();
  FDefaultValues := TTopazExpressions.Create;
  FBody := TTopazStatements.Create;
  FDirectives := TTopazSourceTokenList.Create();
  FGenericSpecs := TTopazSourceTokenList.Create();

  FIsExternal := false;
  FExternalName := nil;
  FExternalDLL := nil;

  FIsAbstract := false;
  FIsStatic := false;
  FIsAsync := false;
  FIsVarArgs := false;
  FIsGeneric := false;

  if Assigned(FBody) and not FBody.Empty then
    SetPos(FName.StartPos, FBody.Last.EndPos)
  else if Assigned(FDirectives) and not FDirectives.Empty then
    SetPos(FName.StartPos, FDirectives.Last.EndPos)
  else if not FReturns.IsDefault then
    SetPos(FName.StartPos, FReturns.EndPos)
  else if Assigned(FParams) and not FParams.Empty then
    SetPos(FName.StartPos, FParams.Last.Value.EndPos)
  else
    SetPos(FName.StartPos, FName.EndPos);
end;

destructor TTopazFuncDeclStatement.Destroy;
begin
  if Assigned(FExternalName) then FExternalName.Free;
  if Assigned(FExternalDLL) then FExternalDLL.Free;
  if Assigned(FParams) then FParams.Free;
  if Assigned(FDefaultValues) then FDefaultValues.Free;
  if Assigned(FBody) then FBody.Free;
  if Assigned(FDirectives) then FDirectives.Free;

  inherited Destroy;
end;

function TTopazFuncDeclStatement.AsString: TTopazSourceString;
var
  i: SizeInt;
begin
  case FReturns.Kind of
    stkProcedure: Result := 'procedure';
    stkConstructor: Result := 'constructor';
    stkDestructor: Result := 'destructor';
    stkGeneric: Result := 'generic';
    else Result := 'function';
  end;

  Result += ' ' + FName.Term;

  //if FParams.Count > 0 then begin
  //  Result += '(';
  //
  //  for i := 0 to FParams.Count-1 do begin
  //    if FParamsRefState[i] then Result += 'var '
  //    else Result += 'const ';
  //
  //    Result += FParams[i].Key.Term + ': ' + FParams[i].Value.Term;
  //
  //    if i < FParams.Count-1 then Result += '; ';
  //  end;
  //
  //  Result += ')';
  //end;
  //
  //if not (FReturns.Kind in [stkProcedure, stkConstructor, stkDestructor]) then
  //  Result += ': ' + FReturns.Term;
  //Result += ';';
  //
  //if FDirectives.Count > 0 then begin
  //  for i := 0 to FDirectives.Count-1 do begin
  //    Result += FDirectives[i].Term;
  //
  //    if i < FDirectives.Count-1 then Result += '; ';
  //  end;
  //end;
  //
  //Result += LineEnding + 'begin' + LineEnding;
  //
  //for i := 0 to FBody.Count-1 do
  //  Result += '  ' + FBody[i].AsString + LineEnding;
  //
  //Result += 'end;';
end;

{ TTopazOperatorDeclStatement }

constructor TTopazOperatorDeclStatement.Create(const AName,
  AReturns: TTopazSourceToken; const AParams: TTopazSourceTokenList;
  const ABody: TTopazStatements; const AGlobal: Boolean);
begin
  inherited Create;

  FKind := skOperatorDecl;

  FName := AName;
  FReturns := AReturns;
  FParams := AParams;
  FBody := ABody;
  FIsGlobal := AGlobal;

  if Assigned(FBody) and not FBody.Empty then
    SetPos(FName.StartPos, FBody.Last.EndPos)
  else if not FReturns.IsDefault then
    SetPos(FName.StartPos, FReturns.EndPos)
  else if Assigned(FParams) and not FParams.Empty then
    SetPos(FName.StartPos, FParams.Last.EndPos)
  else
    SetPos(FName.StartPos, FName.EndPos);
end;

destructor TTopazOperatorDeclStatement.Destroy;
begin
  if Assigned(FParams) then FParams.Free;
  if Assigned(FBody) then FBody.Free;

  inherited Destroy;
end;

function TTopazOperatorDeclStatement.AsString: TTopazSourceString;
var
  i: SizeInt;
begin
  Result := 'operator ';
  if not FIsGlobal then Result := 'class ' + Result;

  Result += FName.Term;

  if FParams.Count > 0 then begin
    Result += '(';

    for i := 0 to FParams.Count-1 do begin
      if FParams[i].Kind = stkConst then Result += 'const '
      else Result += 'var ';

      Result += FParams[i].Term;

      if i < FParams.Count-1 then Result += '; ';
    end;

    Result += ')';
  end;

  Result += ': ' + FReturns.Term + ';';
  Result += LineEnding + 'begin' + LineEnding;

  for i := 0 to FBody.Count-1 do
    Result += '  ' + FBody[i].AsString + LineEnding;

  Result += 'end;';
end;

{ TTopazPropertyDeclStatement }

constructor TTopazPropertyDeclStatement.Create(const AName,
  AType: TTopazSourceToken);
begin
  inherited Create;

  FKind := skPropertyDecl;

  FName := AName;
  FTyp := AType;

  FReadName := Default(TTopazSourceToken);
  FWriteName := Default(TTopazSourceToken);
  FReadFunc := nil;
  FWriteFunc := nil;

  FParams := TTopazSourceTokenPairs.Create();

  if not FWriteName.IsDefault then
    SetPos(FName.StartPos, FWriteName.EndPos)
  else
    SetPos(FName.StartPos, FReadName.EndPos);
end;

destructor TTopazPropertyDeclStatement.Destroy;
begin
  if Assigned(FParams) then FParams.Free;
  if Assigned(FReadFunc) then FReadFunc.Free;
  if Assigned(FWriteFunc) then FWriteFunc.Free;

  inherited Destroy;
end;

function TTopazPropertyDeclStatement.AsString: TTopazSourceString;
var
  i: SizeInt;
begin
  Result := '<property ' + FName.Term;

  if Assigned(FParams) then begin
    Result += '[';

    for i := 0 to FParams.Count-1 do begin
      Result += FParams[i].Key.Term + ': ' + FParams[i].Value.Term;

      if i < FParams.Count-1 then Result += '; ';
    end;

    Result += ']';
  end;

  Result += ': ' + FTyp.Term; // + ' ';

  //if not FRead.IsDefault then
  //  Result += 'read ' + FRead.Term;
  //if not FWrite.IsDefault then
  //  Result += 'write ' + FWrite.Term;

  Result += '>';
end;

{ TTopazClassDeclStatement }

constructor TTopazClassDeclStatement.Create(const AName: TTopazSourceToken;
  const AParentClass: TTopazVarConstDeclStatement);
begin
  inherited Create;

  FKind := skClassDecl;

  FName := AName;
  FParentClass := AParentClass;
  FGenericTypes := TTopazSourceTokenList.Create();
  FOperators := TTopazOperatorDeclStatements.Create;
  FConstructors := TTopazFuncDeclStatements.Create;
  FDestructor := nil;
  FPrivateFields := TTopazVarConstDeclStatements.Create;
  FProtectedFields := TTopazVarConstDeclStatements.Create;
  FPublicFields := TTopazVarConstDeclStatements.Create;
  FPrivateFuncs := TTopazFuncDeclStatements.Create;
  FProtectedFuncs := TTopazFuncDeclStatements.Create;
  FPublicFuncs := TTopazFuncDeclStatements.Create;
  FProperties := TTopazPropertyDeclStatements.Create;
  FIsSealed := false;
  FIsInterface := false;

  SetPos(AName.StartPos, AName.EndPos);
end;

destructor TTopazClassDeclStatement.Destroy;
begin
  if Assigned(FParentClass) then FParentClass.Free;
  if Assigned(FGenericTypes) then FGenericTypes.Free;
  if Assigned(FOperators) then FOperators.Free;
  if Assigned(FConstructors) then FConstructors.Free;
  if Assigned(FDestructor) then FDestructor.Free;
  if Assigned(FPrivateFields) then FPrivateFields.Free;
  if Assigned(FProtectedFields) then FProtectedFields.Free;
  if Assigned(FPublicFields) then FPublicFields.Free;
  if Assigned(FPrivateFuncs) then FPrivateFuncs.Free;
  if Assigned(FProtectedFuncs) then FProtectedFuncs.Free;
  if Assigned(FPublicFuncs) then FPublicFuncs.Free;
  if Assigned(FProperties) then FProperties.Free;

  inherited Destroy;
end;

function TTopazClassDeclStatement.AsString: TTopazSourceString;
begin
  Result := '<';

  if Assigned(FGenericTypes) and not FGenericTypes.Empty then
    Result += 'generic ';

  Result += 'class ';
  if FIsSealed then Result += 'sealed ';
  Result += '"' + FName.Term + '">';
end;

{ TTopazSpecializedClassDeclStatement }

constructor TTopazSpecializedClassDeclStatement.Create(
  const AName: TTopazSourceToken; const ASpec: TTopazExpression);
begin
  inherited Create;

  FKind := skSpecializedClassDecl;

  FName := AName;
  FSpecializePart := ASpec;

  SetPos(FName.StartPos, FName.EndPos);
end;

destructor TTopazSpecializedClassDeclStatement.Destroy;
begin
  if Assigned(FSpecializePart) then FSpecializePart.Free;

  inherited Destroy;
end;

function TTopazSpecializedClassDeclStatement.AsString: TTopazSourceString;
begin
  Result := '<specialized class "' + FName.Term + '">';
end;

{ TTopazBlockStatement }

constructor TTopazBlockStatement.Create(const AStmts: TTopazStatements);
begin
  inherited Create;

  FKind := skBlock;

  FStmts := AStmts;
  FContext := nil;

  if not Assigned(AStmts) or AStmts.Empty then
    SetPos(Default(TTopazSourcePosition), Default(TTopazSourcePosition))
  else
    SetPos(AStmts.First.StartPos, AStmts.Last.EndPos);
end;

destructor TTopazBlockStatement.Destroy;
begin
  if Assigned(FStmts) then FStmts.Free;
  if Assigned(FContext) and not TTopazContext(FContext).IsGlobal then FContext.Free;

  inherited Destroy;
end;

function TTopazBlockStatement.AsString: TTopazSourceString;
var
  i: SizeInt;
begin
  Result := 'begin' + LineEnding;

  if Assigned(FStmts) then
  for i := 0 to FStmts.Count-1 do begin
    Result += FStmts[i].AsString + LineEnding;
  end;

  Result := 'end;';
end;

{ TTopazPackStatement }

constructor TTopazPackStatement.Create(const AStmts: TTopazStatements);
begin
  inherited Create(AStmts);

  FKind := skPack;
end;

function TTopazPackStatement.AsString: TTopazSourceString;
var
  i: SizeInt;
begin
  Result := '';

  if Assigned(FStmts) then
  for i := 0 to FStmts.Count-1 do begin
    Result += FStmts[i].AsString;

    if i < FStmts.Count-1 then Result += LineEnding;
  end;
end;

{ TTopazIfStatement }

constructor TTopazIfStatement.Create(const ACondition: TTopazExpression;
  const ATrue: TTopazStatement; const AElse: TTopazStatement);
begin
  inherited Create;

  FKind := skIf;

  FCondition := ACondition;
  FTrueBranch := ATrue;
  FElseBranch := AElse;

  if Assigned(FCondition) then SetPos(FCondition.StartPos, FCondition.EndPos);
  if Assigned(FElseBranch) then EndPos := FElseBranch.EndPos
  else if Assigned(FTrueBranch) then EndPos := FTrueBranch.EndPos;
end;

destructor TTopazIfStatement.Destroy;
begin
  if Assigned(FCondition) then FCondition.Free;
  if Assigned(FTrueBranch) then FTrueBranch.Free;
  if Assigned(FElseBranch) then FElseBranch.Free;

  inherited Destroy;
end;

function TTopazIfStatement.AsString: TTopazSourceString;
begin
  Result := '<if statement>';
end;

{ TTopazWhileStatement }

constructor TTopazWhileStatement.Create(const ACondition: TTopazExpression;
  const ABody: TTopazStatement);
begin
  inherited Create;

  FKind := skWhile;

  FCondition := ACondition;
  FBody := ABody;

  if Assigned(FCondition) then SetPos(FCondition.StartPos, FCondition.EndPos);
  if Assigned(FBody) then EndPos := FBody.EndPos;
end;

destructor TTopazWhileStatement.Destroy;
begin
  if Assigned(FCondition) then FCondition.Free;
  if Assigned(FBody) then FBody.Free;

  inherited Destroy;
end;

function TTopazWhileStatement.AsString: TTopazSourceString;
begin
  Result := '<while>';
end;

{ TTopazLoopControlStatement }

constructor TTopazLoopControlStatement.Create(const AToken: TTopazSourceToken;
  const ACondition: TTopazExpression);
begin
  inherited Create;

  FToken := AToken;
  FCondition := ACondition;

  SetPos(FToken.StartPos, FToken.EndPos);
  if Assigned(FCondition) then EndPos := FCondition.EndPos;
end;

destructor TTopazLoopControlStatement.Destroy;
begin
  if Assigned(FCondition) then FCondition.Free;

  inherited Destroy;
end;

function TTopazLoopControlStatement.AsString: TTopazSourceString;
begin
  Result := '<loop control>';
end;

{ TTopazBreakStatement }

constructor TTopazBreakStatement.Create(const AToken: TTopazSourceToken;
  const ACondition, AExitParam: TTopazExpression;
  const AExitType: TTopazBreakExitType);
begin
  inherited Create(AToken, ACondition);

  FKind := skBreak;

  FExitParam := AExitParam;
  FLoopDepth := 0;
  FExitType := AExitType;
end;

destructor TTopazBreakStatement.Destroy;
begin
  if Assigned(FExitParam) then FExitParam.Free;

  inherited Destroy;
end;

function TTopazBreakStatement.AsString: TTopazSourceString;
begin
  Result := '<loop break>';
end;

{ TTopazContinueStatement }

constructor TTopazContinueStatement.Create(const AToken: TTopazSourceToken;
  const ACondition: TTopazExpression);
begin
  inherited Create(AToken, ACondition);

  FKind := skContinue;
end;

function TTopazContinueStatement.AsString: TTopazSourceString;
begin
  Result := '<loop continue>';
end;

{ ETopazBreakWithParamControl }

constructor ETopazBreakWithParamControl.Create(const AMsg: string;
  const ALoopsLeft: SizeInt);
begin
  inherited Create(AMsg);

  FLoopsLeft := ALoopsLeft;
end;

end.

