unit Topaz.Parser.Statements;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, Topaz.SourceUtils, Topaz.FastContainers,
  Topaz.Parser.Common;

type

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

  TTopazVarConstDeclStatements = specialize TTopazList<TTopazVarConstDeclStatement>;
  TTopazFuncDeclStatements = specialize TTopazList<TTopazFuncDeclStatement>;
  TTopazOperatorDeclStatements = specialize TTopazList<TTopazOperatorDeclStatement>;

  { TTopazPropertyDeclStatement }

  TTopazPropertyDeclStatement = class(TTopazStatement)
  protected
    FName, FTyp: TTopazSourceToken;
    FParams: TTopazSourceTokenPairs;
    FRead, FWrite: TTopazSourceToken;
  public
    constructor Create(const AName, AType, ARead, AWrite: TTopazSourceToken;
      const AParams: TTopazSourceTokenPairs = nil);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property Name: TTopazSourceToken read FName write FName;
    property Typ: TTopazSourceToken read FTyp write FTyp;
    property Read: TTopazSourceToken read FRead write FRead;
    property Write: TTopazSourceToken read FWrite write FWrite;
    property Params: TTopazSourceTokenPairs read FParams write FParams;
  end;

  TTopazPropertyDeclStatements = specialize TTopazList<TTopazPropertyDeclStatement>;

  { TTopazClassDeclStatement }

  TTopazClassDeclStatement = class(TTopazStatement)
  protected
    FName: TTopazSourceToken;
    FParentClass: TTopazVarConstDeclStatement;
    FGenericTypes: TTopazSourceTokenList;
    FOperators: TTopazOperatorDeclStatements;
    FConstructors: TTopazOperatorDeclStatements;
    FDestructor: TTopazOperatorDeclStatement;
    FPrivateFields, FProtectedFields, FPublicFields: TTopazVarConstDeclStatements;
    FPrivateFuncs, FProtectedFuncs, FPublicFuncs: TTopazFuncDeclStatements;
    FProperties: TTopazPropertyDeclStatements;
  public

  end;

implementation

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

constructor TTopazPropertyDeclStatement.Create(const AName, AType, ARead,
  AWrite: TTopazSourceToken; const AParams: TTopazSourceTokenPairs);
begin
  inherited Create;

  FName := AName;
  FTyp := AType;
  FRead := ARead;
  FWrite := AWrite;
  FParams := AParams;

  if not FWrite.IsDefault then
    SetPos(FName.StartPos, FWrite.EndPos)
  else
    SetPos(FName.StartPos, FRead.EndPos);
end;

destructor TTopazPropertyDeclStatement.Destroy;
begin
  if Assigned(FParams) then FParams.Free;

  inherited Destroy;
end;

function TTopazPropertyDeclStatement.AsString: TTopazSourceString;
var
  i: SizeInt;
begin
  Result := 'property ' + FName.Term;

  if Assigned(FParams) then begin
    Result += '[';

    for i := 0 to FParams.Count-1 do begin
      Result += FParams[i].Key.Term + ': ' + FParams[i].Value.Term;

      if i < FParams.Count-1 then Result += '; ';
    end;

    Result += ']';
  end;

  Result += ': ' + FTyp.Term + ' ';

  if not FRead.IsDefault then
    Result += 'read ' + FRead.Term;
  if not FWrite.IsDefault then
    Result += 'write ' + FWrite.Term;
end;

end.

