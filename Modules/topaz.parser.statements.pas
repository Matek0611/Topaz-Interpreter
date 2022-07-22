unit Topaz.Parser.Statements;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, Topaz.SourceUtils, Topaz.FastContainers,
  Topaz.Parser.Common;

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
    FName, FTyp: TTopazSourceToken;
    FIsConst: Boolean;
    FExpression: TTopazExpression;
  public
    constructor Create(const AName, AType: TTopazSourceToken; const AIsConst: Boolean;
      const AExpr: TTopazExpression);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property Expression: TTopazExpression read FExpression write FExpression;
    property IsConst: Boolean read FIsConst write FIsConst;
    property Name: TTopazSourceToken read FName write FName;
    property Typ: TTopazSourceToken read FTyp write FTyp;
  end;

  { TTopazFuncDeclStatement }

  TTopazFuncDeclStatement = class(TTopazStatement)
  protected
    FName: TTopazSourceToken;
    FReturns: TTopazSourceToken;
    FParams: TTopazSourceTokenPairs;
    FParamsRefState: TTopazBoolList;
    FDefaultValues: TTopazExpressions;
    FBody: TTopazStatements;
    FDirectives: TTopazSourceTokenList;
  public
    constructor Create(const AName, AReturns: TTopazSourceToken;
      const AParams: TTopazSourceTokenPairs; const ARefs: TTopazBoolList;
      const ADefs: TTopazExpressions; const ABody: TTopazStatements;
      const ADirs: TTopazSourceTokenList = nil);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property Name: TTopazSourceToken read FName write FName;
    property Returns: TTopazSourceToken read FReturns write FReturns;
    property Params: TTopazSourceTokenPairs read FParams write FParams;
    property ParamsRefState: TTopazBoolList read FParamsRefState write FParamsRefState;
    property DefaultValues: TTopazExpressions read FDefaultValues write FDefaultValues;
    property Body: TTopazStatements read FBody write FBody;
    property Directives: TTopazSourceTokenList read FDirectives write FDirectives;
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
  public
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
      const AParentClass: TTopazVarConstDeclStatement;
      const AGenerics: TTopazSourceTokenList;
      const AOperators: TTopazOperatorDeclStatements;
      const AConstructors: TTopazFuncDeclStatements;
      const ADestructor: TTopazFuncDeclStatement;
      const APrivateFds, AProtectedFds, APublicFds: TTopazVarConstDeclStatements;
      const APrivateFuncs, AProtectedFuncs, APublicFuncs: TTopazFuncDeclStatements;
      const AProperties: TTopazPropertyDeclStatements);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property Name: TTopazSourceToken read FName write FName;
    property IsSealed: Boolean read FIsSealed write FIsSealed;
    property IsInterface: Boolean read FIsInterface write FIsInterface;
  end;

  { TTopazSpecializedClassDeclStatement }

  TTopazSpecializedClassDeclStatement = class(TTopazStatement)
  protected
    FName: TTopazSourceToken;
    FNameSpec: TTopazSourceToken;
    FGenericSpecs: TTopazSourceTokenList;
  public
    constructor Create(const AName, ANameSpec: TTopazSourceToken;
      const AGenSpecs: TTopazSourceTokenList);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property Name: TTopazSourceToken read FName write FName;
    property NameSpec: TTopazSourceToken read FNameSpec write FNameSpec;
    property GenericSpecs: TTopazSourceTokenList read FGenericSpecs write FGenericSpecs;
  end;

  { TTopazBlockStatement }

  TTopazBlockStatement = class(TTopazStatement)
  protected
    FStmts: TTopazStatements;
  public
    constructor Create(const AStmts: TTopazStatements);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property Statements: TTopazStatements read FStmts write FStmts;
  end;

  { TTopazPackStatement }

  TTopazPackStatement = class(TTopazBlockStatement)
  public
    constructor Create(const AStmts: TTopazStatements);

    function AsString: TTopazSourceString; override;
  end;

  { TTopazExternalFunctionStatement }

  TTopazExternalFunctionStatement = class(TTopazStatement)

  end;

  { TTopazIfStatement }

  TTopazIfStatement = class(TTopazStatement)
  protected

  end;

implementation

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

constructor TTopazVarConstDeclStatement.Create(const AName,
  AType: TTopazSourceToken; const AIsConst: Boolean;
  const AExpr: TTopazExpression);
begin
  inherited Create;

  FKind := skVarConstDecl;

  FName := AName;
  FTyp := AType;
  FIsConst := AIsConst;
  FExpression := AExpr;

  if Assigned(AExpr) then SetPos(FName.StartPos, AExpr.EndPos)
  else if not FTyp.IsDefault then SetPos(FName.StartPos, FTyp.EndPos)
  else SetPos(FName.StartPos, FName.EndPos);
end;

destructor TTopazVarConstDeclStatement.Destroy;
begin
  if Assigned(FExpression) then FExpression.Free;

  inherited Destroy;
end;

function TTopazVarConstDeclStatement.AsString: TTopazSourceString;
begin
  if IsConst then Result := 'const'
  else Result := 'var';

  Result += FName.Term + ': ' + FTyp.Term;

  if Assigned(FExpression) then
    Result += ' = ' + FExpression.AsString;
end;

{ TTopazFuncDeclStatement }

constructor TTopazFuncDeclStatement.Create(const AName,
  AReturns: TTopazSourceToken; const AParams: TTopazSourceTokenPairs;
  const ARefs: TTopazBoolList; const ADefs: TTopazExpressions;
  const ABody: TTopazStatements; const ADirs: TTopazSourceTokenList);
begin
  inherited Create;

  FKind:= skFuncDecl;

  FName := AName;
  FReturns := AReturns;
  FParams := AParams;
  FParamsRefState := ARefs;
  FDefaultValues := ADefs;
  FBody := ABody;
  FDirectives := ADirs;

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
    else Result := 'function';
  end;

  Result += ' ' + FName.Term;

  if FParams.Count > 0 then begin
    Result += '(';

    for i := 0 to FParams.Count-1 do begin
      if FParamsRefState[i] then Result += 'var '
      else Result += 'const ';

      Result += FParams[i].Key.Term + ': ' + FParams[i].Value.Term;

      if i < FParams.Count-1 then Result += '; ';
    end;

    Result += ')';
  end;

  if not (FReturns.Kind in [stkProcedure, stkConstructor, stkDestructor]) then
    Result += ': ' + FReturns.Term;
  Result += ';';

  if FDirectives.Count > 0 then begin
    for i := 0 to FDirectives.Count-1 do begin
      Result += FDirectives[i].Term;

      if i < FDirectives.Count-1 then Result += '; ';
    end;
  end;

  Result += LineEnding + 'begin' + LineEnding;

  for i := 0 to FBody.Count-1 do
    Result += '  ' + FBody[i].AsString + LineEnding;

  Result += 'end;';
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
  const AParentClass: TTopazVarConstDeclStatement;
  const AGenerics: TTopazSourceTokenList;
  const AOperators: TTopazOperatorDeclStatements;
  const AConstructors: TTopazFuncDeclStatements;
  const ADestructor: TTopazFuncDeclStatement; const APrivateFds, AProtectedFds,
  APublicFds: TTopazVarConstDeclStatements; const APrivateFuncs,
  AProtectedFuncs, APublicFuncs: TTopazFuncDeclStatements;
  const AProperties: TTopazPropertyDeclStatements);
begin
  inherited Create;

  FKind := skClassDecl;

  FName := AName;
  FParentClass := AParentClass;
  FGenericTypes := AGenerics;
  FOperators := AOperators;
  FConstructors := AConstructors;
  FDestructor := ADestructor;
  FPrivateFields := APrivateFds;
  FProtectedFields := AProtectedFds;
  FPublicFields := APublicFds;
  FPrivateFuncs := APrivateFuncs;
  FProtectedFuncs := AProtectedFuncs;
  FPublicFuncs := APublicFuncs;
  FProperties := AProperties;
  FIsSealed := false;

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

constructor TTopazSpecializedClassDeclStatement.Create(const AName,
  ANameSpec: TTopazSourceToken; const AGenSpecs: TTopazSourceTokenList);
begin
  inherited Create;

  FKind := skSpecializedClassDecl;

  FName := AName;
  FNameSpec := ANameSpec;
  FGenericSpecs := AGenSpecs;

  SetPos(FName.StartPos, FNameSpec.EndPos);
end;

destructor TTopazSpecializedClassDeclStatement.Destroy;
begin
  if Assigned(FGenericSpecs) then FGenericSpecs.Free;

  inherited Destroy;
end;

function TTopazSpecializedClassDeclStatement.AsString: TTopazSourceString;
begin
  Result := '<';

  if Assigned(FGenericSpecs) and not FGenericSpecs.Empty then
    Result += 'specialized ';

  Result += 'class "' + FName.Term + '" based on class "' + FNameSpec.Term + '">';
end;

{ TTopazBlockStatement }

constructor TTopazBlockStatement.Create(const AStmts: TTopazStatements);
begin
  inherited Create;

  FKind := skBlock;

  FStmts := AStmts;

  if AStmts.Empty then
    SetPos(Default(TTopazSourcePosition), Default(TTopazSourcePosition))
  else
    SetPos(AStmts.First.StartPos, AStmts.Last.EndPos);
end;

destructor TTopazBlockStatement.Destroy;
begin
  if Assigned(FStmts) then FStmts.Free;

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

end.

