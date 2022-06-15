unit Topaz.Parser.Statements;

{$mode objfpc}{$H+}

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
    FIdentifier: TTopazSourceToken;
    FIsConst: Boolean;
    FExpression: TTopazExpression;
  public
    constructor Create(const AToken: TTopazSourceToken; const AIsConst: Boolean;
      const AExpr: TTopazExpression);

    function AsString: TTopazSourceString; override;

    property Expression: TTopazExpression read FExpression write FExpression;
    property IsConst: Boolean read FIsConst write FIsConst;
    property Identifier: TTopazSourceToken read FIdentifier write FIdentifier;
  end;

  { TTopazFuncDeclStatement }

  TTopazFuncDeclStatement = class(TTopazStatement)
  protected
    FName: TTopazSourceToken;
    FReturns: TTopazSourceToken;
    FParams: TTopazSourceTokenPairs;
    FDefaultValues: TTopazExpressions;
    FBody: TTopazStatements;
    FDirectives: TTopazSourceTokenList;
  public
    constructor Create(const AName, AReturns: TTopazSourceToken;
      const AParams: TTopazSourceTokenPairs; const ADefs: TTopazExpressions;
      const ABody: TTopazStatements; const ADirs: TTopazSourceTokenList = nil);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property Name: TTopazSourceToken read FName write FName;
    property Returns: TTopazSourceToken read FReturns write FReturns;
    property Params: TTopazSourceTokenPairs read FParams write FParams;
    property DefaultValues: TTopazExpressions read FDefaultValues write FDefaultValues;
    property Body: TTopazStatements read FBody write FBody;
    property Directives: TTopazSourceTokenList read FDirectives write FDirectives;
  end;

  { TTopazOperatorDeclStatement }

  TTopazOperatorDeclStatement = class(TTopazStatement)  // szukanie operatorów od dołu listy (by  dla danego wzorca był zastosowany ostatni zadeklarowany)
  protected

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

constructor TTopazVarConstDeclStatement.Create(const AToken: TTopazSourceToken;
  const AIsConst: Boolean; const AExpr: TTopazExpression);
begin
  inherited Create;

  FKind := skVarConstDecl;

  FIdentifier := AToken;
  FIsConst := AIsConst;
  FExpression := AExpr;

  if Assigned(AExpr) then SetPos(FIdentifier.StartPos, AExpr.EndPos)
  else SetPos(FIdentifier.StartPos, FIdentifier.EndPos);
end;

function TTopazVarConstDeclStatement.AsString: TTopazSourceString;
begin
  if IsConst then Result := 'const'
  else Result := 'var';

  Result += ' ' + FIdentifier.Term;

  if Assigned(FExpression) then
    Result += ' = ' + FExpression.AsString;
end;

{ TTopazFuncDeclStatement }

constructor TTopazFuncDeclStatement.Create(const AName,
  AReturns: TTopazSourceToken; const AParams: TTopazSourceTokenPairs;
  const ADefs: TTopazExpressions; const ABody: TTopazStatements;
  const ADirs: TTopazSourceTokenList);
begin
  inherited Create;

  FName := AName;
  FReturns := AReturns;
  FParams := AParams;
  FDefaultValues := ADefs;
  FBody := ABody;
  FDirectives := ADirs;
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
      if FParams[i].Key.Kind = stkConst then Result += 'const '
      else Result += 'var ';

      Result += FParams[i].Value.Term;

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

end.

