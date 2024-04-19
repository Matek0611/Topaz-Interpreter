{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Specialized Expressions
}

unit Topaz.Parser.Expressions;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Topaz.SourceUtils, Topaz.FastContainers,
  Topaz.Parser.Common;

type

  { TTopazBinaryExpression }

  TTopazBinaryExpression = class(TTopazExpression)
  private
    FLeft: TTopazExpression;
    FOperation: TTopazSourceToken;
    FRight: TTopazExpression;
  public
    constructor Create(const ALeft, ARight: TTopazExpression;
      const AOperation: TTopazSourceToken);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property Left: TTopazExpression read FLeft;
    property Right: TTopazExpression read FRight;
    property Operation: TTopazSourceToken read FOperation;
  end;

  { TTopazUnaryExpression }

  TTopazUnaryExpression = class(TTopazExpression)
  private
    FOperand: TTopazExpression;
    FOperation: TTopazSourceToken;
  public
    constructor Create(const AOperand: TTopazExpression;
      const AOperation: TTopazSourceToken);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property Operand: TTopazExpression read FOperand;
    property Operation: TTopazSourceToken read FOperation;
  end;

  { TTopazLiteralExpression }

  TTopazLiteralExpression = class(TTopazExpression)
  private
    FObjectPtr: Pointer;
    FFreeObj: Boolean;
    FIdentifier: TTopazSourceToken;
  public
    constructor Create(const AID: TTopazSourceToken; const APtr: Pointer);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property ObjectPtr: Pointer read FObjectPtr write FObjectPtr;
    property Identifier: TTopazSourceToken read FIdentifier;
    property FreeObj: Boolean read FFreeObj write FFreeObj;
  end;

  { TTopazXLiteralExpression }

  TTopazXLiteralExpression = class(TTopazExpression)
  private
    FObjectPtr: Pointer;
    FIdentifier: TTopazSourceToken;
  public
    constructor Create(const AID: TTopazSourceToken; const APtr: Pointer);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property ObjectPtr: Pointer read FObjectPtr write FObjectPtr;
    property Identifier: TTopazSourceToken read FIdentifier;
  end;

  { TTopazVarConstExpression }

  TTopazVarConstExpression = class(TTopazExpression)
  private
    FIdentifier: TTopazSourceToken;
    FIsConst: Boolean;
  public
    constructor Create(const AID: TTopazSourceToken; const AConst: Boolean);

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property Identifier: TTopazSourceToken read FIdentifier;
    property IsConst: Boolean read FIsConst;
  end;

  { TTopazAssignmentExpression }

  TTopazAssignmentExpression = class(TTopazExpression)
  private
    FIdentifier: TTopazSourceToken;
    FOperation: TTopazSourceToken;
    FValue: TTopazExpression;
  public
    constructor Create(const AID, AOperation: TTopazSourceToken;
      const AValue: TTopazExpression);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property Identifier: TTopazSourceToken read FIdentifier;
    property Operation: TTopazSourceToken read FOperation;
    property Value: TTopazExpression read FValue;
  end;

  TTopazRetrieveKind = (rkDot, rkBrackets, rkRange);

  { TTopazRetrieveExpression }

  TTopazRetrieveExpression = class(TTopazExpression)
  private
    FArguments: TTopazExpression;
    FElement: TTopazExpression;
    FIdentifier: TTopazSourceToken;
    FRKind: TTopazRetrieveKind;
    FSpecialized: TTopazExpression;
  public
    constructor Create(const AKind: TTopazRetrieveKind;
      const AElement: TTopazExpression);
    constructor Create(const AKind: TTopazRetrieveKind;
      const AElement: TTopazExpression; const AIdentifier: TTopazSourceToken);
    constructor Create(const AKind: TTopazRetrieveKind;
      const AElement, AArgs: TTopazExpression);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property RKind: TTopazRetrieveKind read FRKind;
    property Element: TTopazExpression read FElement;
    property Identifier: TTopazSourceToken read FIdentifier;
    property Arguments: TTopazExpression read FArguments;
    property Specialized: TTopazExpression read FSpecialized write FSpecialized;
  end;

  { TTopazCAssignmentExpression }

  TTopazComplexAssignmentExpression = class(TTopazExpression)
  private
    FOperation: TTopazSourceToken;
    FElement, FValue: TTopazExpression;
  public
    constructor Create(const AElement, AValue: TTopazExpression;
      const AOperation: TTopazSourceToken);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property Operation: TTopazSourceToken read FOperation;
    property Value: TTopazExpression read FValue;
    property Element: TTopazExpression read FElement;
  end;

  { TTopazCallExpression }

  TTopazCallExpression = class(TTopazExpression)
  private
    FArguments: TTopazExpression;
    FCallee: TTopazExpression;
  public
    constructor Create(const ACallee, AArguments: TTopazExpression);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property Callee: TTopazExpression read FCallee;
    property Arguments: TTopazExpression read FArguments;
  end;

  { TTopazDelegateExpression }

  TTopazDelegateExpression = class(TTopazExpression)
  private
    FIsAbstract: Boolean;
    FIsAsync: Boolean;
    FIsExternal: Boolean;
    FIsVarArgs: Boolean;
    FTyp: TTopazFuncType;
    FBody: TTopazStatements;
    FExternalName, FExternalDLL: TTopazExpression; // named funcs always, lambda must have both
    FReturns: TTopazExpression;
    FParams: TTopazFuncParamDeclList;
    FDirectives: TTopazSourceTokenList;
    FGenericSpecs: TTopazSourceTokenList;
  public
    constructor Create(const ATyp: TTopazFuncType);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property Returns: TTopazExpression read FReturns write FReturns;
    property Params: TTopazFuncParamDeclList read FParams write FParams;
    property Body: TTopazStatements read FBody write FBody;
    property Directives: TTopazSourceTokenList read FDirectives write FDirectives;
    property GenericSpecs: TTopazSourceTokenList read FGenericSpecs;
    property Typ: TTopazFuncType read FTyp;
    property IsVarArgs: Boolean read FIsVarArgs write FIsVarArgs;
    property IsAsync: Boolean read FIsAsync write FIsAsync;
    property IsAbstract: Boolean read FIsAbstract write FIsAbstract;
    property IsExternal: Boolean read FIsExternal write FIsExternal;
    property ExternalName: TTopazExpression read FExternalName write FExternalName;
    property ExternalDLL: TTopazExpression read FExternalDLL write FExternalDLL;
  end;

  { TTopazSelfExpression }

  TTopazSelfExpression = class(TTopazExpression)
  private
    FKeyword: TTopazSourceToken;
  public
    constructor Create(const AKeyword: TTopazSourceToken);

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property Keyword: TTopazSourceToken read FKeyword;
  end;

  { TTopazInheritedExpression }

  TTopazInheritedExpression = class(TTopazExpression)
  private
    FIdentifier: TTopazSourceToken;
    FKeyword: TTopazSourceToken;
  public
    constructor Create(const AKeyword, AIdentifier: TTopazSourceToken);

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property Keyword: TTopazSourceToken read FKeyword;
    property Identifier: TTopazSourceToken read FIdentifier;
  end;

  { TTopazListExpression }

  TTopazListExpression = class(TTopazExpression)
  private
    FElements: TTopazExpression;
    FLeftBracket: TTopazSourceToken;
    FRightBracket: TTopazSourceToken;
  public
    constructor Create(const ALeft, ARight: TTopazSourceToken;
      const AElements: TTopazExpression);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property LeftBracket: TTopazSourceToken read FLeftBracket write FLeftBracket;
    property RightBracket: TTopazSourceToken read FRightBracket write FRightBracket;
    property Elements: TTopazExpression read FElements;
  end;

  { TTopazPackExpression }

  TTopazPackExpression = class(TTopazExpression)
  private
    FElements: TTopazExpressions;
  public
    constructor Create;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property Elements: TTopazExpressions read FElements;
  end;

  { TTopazTypeDeclExpression }

  TTopazTypeDeclExpression = class(TTopazExpression)
  protected
    FIdentifier: TTopazSourceToken;
  public
    constructor Create(const AIdentifier: TTopazSourceToken); virtual;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property Identifier: TTopazSourceToken read FIdentifier write FIdentifier;
  end;

  { TTopazTypeDeclArrayExpression }

  TTopazTypeDeclArrayExpression = class(TTopazTypeDeclExpression)
  private
    FArrayType: TTopazTypeDeclExpression;
  public
    constructor Create(const AType: TTopazTypeDeclExpression); reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property ArrayType: TTopazTypeDeclExpression read FArrayType;
  end;

  { TTopazTypeDeclRangeExpression }

  TTopazTypeDeclRangeExpression = class(TTopazTypeDeclExpression)
  private
    FFromValue: TTopazExpression;
    FToValue: TTopazExpression;
  public
    constructor Create(const AFrom, ATo: TTopazExpression); reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property FromValue: TTopazExpression read FFromValue;
    property ToValue: TTopazExpression read FToValue;
  end;

  { TTopazSpecializeExpression }

  TTopazSpecializeExpression = class(TTopazExpression)
  private
    FName: TTopazSourceToken;
    FTypes: TTopazSourceTokenList;
  public
    constructor Create(const AName: TTopazSourceToken);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property Name: TTopazSourceToken read FName;
    property Types: TTopazSourceTokenList read FTypes;
  end;

  { TTopazInlineExpression }

  TTopazInlineExpression = class(TTopazExpression);

  { TTopazInlineIfExpression }

  TTopazInlineIfExpression = class(TTopazInlineExpression)
  private
    FCondition: TTopazExpression;
    FFalseExpr: TTopazExpression;
    FTrueExpr: TTopazExpression;
  public
    constructor Create(const ACondition, ATrue, AFalse: TTopazExpression);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property Condition: TTopazExpression read FCondition;
    property TrueExpr: TTopazExpression read FTrueExpr;
    property FalseExpr: TTopazExpression read FFalseExpr;
  end;

  { TTopazEnhancedStringExpression }

  TTopazEnhancedStringExpression = class(TTopazPackExpression)
  public
    constructor Create;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;
  end;

  { TTopazArraySpreadExpression }

  TTopazArraySpreadExpression = class(TTopazExpression)
  private
    FArrayName: TTopazSourceToken;
  public
    constructor Create(const AArrayName: TTopazSourceToken);

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property ArrayName: TTopazSourceToken read FArrayName write FArrayName;
  end;

implementation

uses Topaz.Interpreter, Topaz.ByteCode.Interpreter;

{ TTopazBinaryExpression }

constructor TTopazBinaryExpression.Create(const ALeft,
  ARight: TTopazExpression; const AOperation: TTopazSourceToken);
begin
  inherited Create;

  FKind := ekBinary;

  FLeft := ALeft;
  FRight := ARight;
  FOperation := AOperation;
end;

destructor TTopazBinaryExpression.Destroy;
begin
  FLeft.Free;
  FRight.Free;

  inherited Destroy;
end;

function TTopazBinaryExpression.AsString: TTopazSourceString;
begin
  Result := '<' + FLeft.AsString + ' ' + TTopazSourceString(FOperation.Kind) + ' ' + FRight.AsString + '>';
end;

function TTopazBinaryExpression.Clone: TTopazExpression;
begin
  Result := TTopazBinaryExpression.Create(FLeft.Clone, FRight.Clone, FOperation);
  CloneBasics(Result);
end;

{ TTopazUnaryExpression }

constructor TTopazUnaryExpression.Create(const AOperand: TTopazExpression;
  const AOperation: TTopazSourceToken);
begin
  inherited Create;

  FKind := ekUnary;

  FOperand := AOperand;
  FOperation := AOperation;

  if not Assigned(FOperand) then
    SetPos(FOperation.StartPos, FOperation.EndPos)
  else if FOperation.StartPos.Index <= FOperand.StartPos.Index then
    SetPos(FOperation.StartPos, FOperand.EndPos)
  else
    SetPos(FOperand.StartPos, FOperation.EndPos);
end;

destructor TTopazUnaryExpression.Destroy;
begin
  FOperand.Free;

  inherited Destroy;
end;

function TTopazUnaryExpression.AsString: TTopazSourceString;
begin
  Result := '<' + TTopazSourceString(FOperation.Kind) + ' ' + FOperand.AsString + '>';
end;

function TTopazUnaryExpression.Clone: TTopazExpression;
begin
  Result := TTopazUnaryExpression.Create(FOperand.Clone, FOperation);
  CloneBasics(Result);
end;

{ TTopazLiteralExpression }

constructor TTopazLiteralExpression.Create(const AID: TTopazSourceToken;
  const APtr: Pointer);
begin
  inherited Create;

  FKind := ekLiteral;

  FObjectPtr := APtr;
  if Assigned(FObjectPtr) then
    TTopazObject(FObjectPtr).IsLiteral := true;
  FFreeObj := true;
  FIdentifier := AID;

  SetPos(FIdentifier.StartPos, FIdentifier.EndPos);
end;

destructor TTopazLiteralExpression.Destroy;
begin
  try
    if Assigned(FObjectPtr) and FFreeObj and (TTopazObject(FObjectPtr).RefCount > 0)
    and (TTopazObject(FObjectPtr).SetCount >= 0) then
      if TTopazObject(FObjectPtr).IsLiteral then
        TTopazObject(FObjectPtr).Free
      else
        TTopazObject(FObjectPtr).DecRef; // todo gc
  except
  end;

  inherited Destroy;
end;

function TTopazLiteralExpression.AsString: TTopazSourceString;
begin
  if Assigned(FObjectPtr) then
    Result := TTopazObject(FObjectPtr).AsString()
  else
    Result := 'nil';

  Result := '<' + Result + '>';
end;

function TTopazLiteralExpression.Clone: TTopazExpression;
begin
  Result := TTopazLiteralExpression.Create(FIdentifier, nil);
  CloneBasics(Result);

  TTopazLiteralExpression(Result).FFreeObj := true;

  if Assigned(FObjectPtr) then
    TTopazLiteralExpression(Result).FObjectPtr := TTopazObject(FObjectPtr).Clone();
end;

{ TTopazXLiteralExpression }

constructor TTopazXLiteralExpression.Create(const AID: TTopazSourceToken;
  const APtr: Pointer);
begin
  FKind := ekLiteral;

  FObjectPtr := APtr;
  FIdentifier := AID;

  SetPos(FIdentifier.StartPos, FIdentifier.EndPos);
end;

destructor TTopazXLiteralExpression.Destroy;
begin
  if Assigned(FObjectPtr) then
    TTopazXObject(FObjectPtr).Free;

  inherited Destroy;
end;

function TTopazXLiteralExpression.AsString: TTopazSourceString;
begin
  if Assigned(FObjectPtr) then
    Result := TTopazXObject(FObjectPtr).AsString()
  else
    Result := 'nil';

  Result := '<' + Result + '>';
end;

function TTopazXLiteralExpression.Clone: TTopazExpression;
begin
  Result := TTopazXLiteralExpression.Create(FIdentifier, nil);
  CloneBasics(Result);

  if Assigned(FObjectPtr) then
    TTopazLiteralExpression(Result).FObjectPtr := TTopazXObject(FObjectPtr).Clone();
end;

{ TTopazVarConstExpression }

constructor TTopazVarConstExpression.Create(const AID: TTopazSourceToken;
  const AConst: Boolean);
begin
  inherited Create;

  FKind := ekVarConst;

  FIdentifier := AID;
  FIsConst := AConst;
  FDepth := -1;

  SetPos(AID.StartPos, AID.EndPos);
end;

function TTopazVarConstExpression.AsString: TTopazSourceString;
begin
  Result := '<' + IfThen(FIsConst, 'const', 'var') + ' ' + FIdentifier.Term + '>';
end;

function TTopazVarConstExpression.Clone: TTopazExpression;
begin
  Result := TTopazVarConstExpression.Create(FIdentifier, FIsConst);
  CloneBasics(Result);
end;

{ TTopazAssignmentExpression }

constructor TTopazAssignmentExpression.Create(const AID,
  AOperation: TTopazSourceToken; const AValue: TTopazExpression);
begin
  inherited Create;

  FKind := ekAssignment;

  FIdentifier := AID;
  FOperation := AOperation;
  FValue := AValue;
  FDepth := -1;
end;

destructor TTopazAssignmentExpression.Destroy;
begin
  FValue.Free;

  inherited Destroy;
end;

function TTopazAssignmentExpression.AsString: TTopazSourceString;
begin
  Result := FIdentifier.Term + ' ' + FOperation.Term + ' ' + FValue.AsString;
end;

function TTopazAssignmentExpression.Clone: TTopazExpression;
begin
  Result := TTopazAssignmentExpression.Create(FIdentifier, FOperation, FValue.Clone);
  CloneBasics(Result);
end;

{ TTopazRetrieveExpression }

constructor TTopazRetrieveExpression.Create(const AKind: TTopazRetrieveKind;
  const AElement: TTopazExpression);
begin
  inherited Create;

  FKind := ekRetrieve;

  FIdentifier := Default(TTopazSourceToken);
  FArguments := nil;
  FSpecialized := nil;

  FRKind := AKind;
  FElement := AElement;

  SetPos(AElement.StartPos, AElement.EndPos);
end;

constructor TTopazRetrieveExpression.Create(const AKind: TTopazRetrieveKind;
  const AElement: TTopazExpression; const AIdentifier: TTopazSourceToken);
begin
  Create(AKind, AElement);

  FIdentifier := AIdentifier;

  SetPos(FIdentifier.StartPos, FIdentifier.EndPos);
end;

constructor TTopazRetrieveExpression.Create(const AKind: TTopazRetrieveKind;
  const AElement, AArgs: TTopazExpression);
begin
  Create(AKind, AElement);

  FArguments := AArgs;

  if Assigned(AArgs) then
    if (AArgs is TTopazPackExpression) and not TTopazPackExpression(AArgs).Elements.Empty then
      SetPos(TTopazPackExpression(AArgs).Elements.First.StartPos, TTopazPackExpression(AArgs).Elements.Last.EndPos)
    else
      SetPos(AArgs.StartPos, AArgs.EndPos);
end;

destructor TTopazRetrieveExpression.Destroy;
begin
  if Assigned(FArguments) then FArguments.Free;
  if Assigned(FElement) then FElement.Free;
  if Assigned(FSpecialized) then FSpecialized.Free;

  inherited Destroy;
end;

function TTopazRetrieveExpression.AsString: TTopazSourceString;
begin
  Result := '<retrieve expression>';
end;

function TTopazRetrieveExpression.Clone: TTopazExpression;
begin
  Result := TTopazRetrieveExpression.Create(FRKind, FElement.Clone);
  Result.SetPos(StartPos, EndPos);
  if Assigned(FArguments) then
    TTopazRetrieveExpression(Result).FArguments := FArguments.Clone;
  TTopazRetrieveExpression(Result).FIdentifier := FIdentifier;
  CloneBasics(Result);
end;

{ TTopazComplexAssignmentExpression }

constructor TTopazComplexAssignmentExpression.Create(const AElement,
  AValue: TTopazExpression; const AOperation: TTopazSourceToken);
begin
  inherited Create;

  FKind := ekComplexAssignment;

  FElement := AElement;
  FValue := AValue;
  FOperation := AOperation;
end;

destructor TTopazComplexAssignmentExpression.Destroy;
begin
  FElement.Free;
  FValue.Free;

  inherited Destroy;
end;

function TTopazComplexAssignmentExpression.AsString: TTopazSourceString;
begin
  Result := '<complex assignment>';
end;

function TTopazComplexAssignmentExpression.Clone: TTopazExpression;
begin
  Result := TTopazComplexAssignmentExpression.Create(FElement.Clone, FValue.Clone, FOperation);
  CloneBasics(Result);
end;

{ TTopazCallExpression }

constructor TTopazCallExpression.Create(const ACallee,
  AArguments: TTopazExpression);
begin
  inherited Create;

  FKind := ekCall;

  FCallee := ACallee;
  FArguments := AArguments;

  if Assigned(ACallee) then begin
    StartPos := ACallee.StartPos;
    EndPos := ACallee.EndPos;
  end;

  if Assigned(AArguments) then begin
    if (AArguments is TTopazPackExpression) and not TTopazPackExpression(AArguments).Elements.Empty then
      EndPos := TTopazPackExpression(AArguments).Elements.Last.EndPos
    else
      EndPos := AArguments.EndPos;
  end;
end;

destructor TTopazCallExpression.Destroy;
begin
  if Assigned(FCallee) then FCallee.Free;
  if Assigned(FArguments) then FArguments.Free;

  inherited Destroy;
end;

function TTopazCallExpression.AsString: TTopazSourceString;
begin
  Result := '<call>';
end;

function TTopazCallExpression.Clone: TTopazExpression;
var
  c, a: TTopazExpression;
begin
  if Assigned(FCallee) then c := FCallee.Clone else c := nil;
  if Assigned(FArguments) then a := FArguments.Clone else a := nil;

  Result := TTopazCallExpression.Create(c, a);
  CloneBasics(Result);
end;

{ TTopazDelegateExpression }

constructor TTopazDelegateExpression.Create(const ATyp: TTopazFuncType);
begin
  inherited Create;

  FKind := ekDelegate;

  FReturns := nil;
  FParams := TTopazFuncParamDeclList.Create();
  FBody := nil;
  FDirectives := TTopazSourceTokenList.Create();
  FGenericSpecs := TTopazSourceTokenList.Create();
  FTyp := ATyp;

  FIsExternal := false;
  FExternalName := nil;
  FExternalDLL := nil;

  FIsAbstract := false;
  FIsStatic := false;
  FIsAsync := false;
  FIsVarArgs := false;
end;

destructor TTopazDelegateExpression.Destroy;
begin
  if Assigned(FExternalName) then FExternalName.Free;
  if Assigned(FExternalDLL) then FExternalDLL.Free;
  if Assigned(FParams) then FParams.Free;
  if Assigned(FBody) then FBody.Free;
  if Assigned(FDirectives) then FDirectives.Free;
  if Assigned(FGenericSpecs) then FGenericSpecs.Free;
  if Assigned(FReturns) then FReturns.Free;

  inherited Destroy;
end;

function TTopazDelegateExpression.AsString: TTopazSourceString;
begin
  Result := '<delegate function>';
end;

function TTopazDelegateExpression.Clone: TTopazExpression;
var
  res: TTopazDelegateExpression absolute Result;
begin
  Result := TTopazDelegateExpression.Create(FTyp);
  CloneBasics(Result);

  if Assigned(FReturns) then res.FReturns := FReturns.Clone;
  if Assigned(FParams) and not FParams.Empty then begin
    if Assigned(res.FParams) then res.FParams.Free;
    res.FParams := FParams.Clone;
  end;
  if Assigned(FBody) and not FBody.Empty then begin
    if Assigned(res.FBody) then res.FBody.Free;
    res.FBody := SafeClone(FBody);
  end;

  res.FDirectives.Assign(FDirectives);
  res.FGenericSpecs.Assign(FGenericSpecs);
  res.FTyp := FTyp;

  res.IsExternal := FIsExternal;
  if Assigned(FExternalName) then res.FExternalName := FExternalName.Clone;
  if Assigned(FExternalDLL) then res.FExternalDLL := FExternalDLL.Clone;

  res.FIsAbstract := FIsAbstract;
  res.FIsStatic := FIsStatic;
  res.FIsAsync := FIsAsync;
  res.FIsVarArgs := FIsVarArgs;
end;

{ TTopazSelfExpression }

constructor TTopazSelfExpression.Create(const AKeyword: TTopazSourceToken);
begin
  inherited Create;

  FKind := ekSelf;

  FKeyword := AKeyword;
  SetPos(FKeyword.StartPos, FKeyword.EndPos);
end;

function TTopazSelfExpression.AsString: TTopazSourceString;
begin
  Result := '<self>';
end;

function TTopazSelfExpression.Clone: TTopazExpression;
begin
  Result := TTopazSelfExpression.Create(FKeyword);
  CloneBasics(Result);
end;

{ TTopazInheritedExpression }

constructor TTopazInheritedExpression.Create(const AKeyword,
  AIdentifier: TTopazSourceToken);
begin
  inherited Create;

  FKind := ekInherited;

  FKeyword := AKeyword;
  FIdentifier := AIdentifier;

  SetPos(FKeyword.StartPos, FIdentifier.EndPos);
end;

function TTopazInheritedExpression.AsString: TTopazSourceString;
begin
  Result := '<inherited>';
end;

function TTopazInheritedExpression.Clone: TTopazExpression;
begin
  Result := TTopazInheritedExpression.Create(FKeyword, FIdentifier);
  CloneBasics(Result);
end;

{ TTopazListExpression }

constructor TTopazListExpression.Create(const ALeft, ARight: TTopazSourceToken;
  const AElements: TTopazExpression);
begin
  inherited Create;

  FKind := ekList;

  FLeftBracket := ALeft;
  FRightBracket := ARight;
  FElements := AElements;
end;

destructor TTopazListExpression.Destroy;
begin
  if Assigned(FElements) then FElements.Free;

  inherited Destroy;
end;

function TTopazListExpression.AsString: TTopazSourceString;
begin
  Result := '<list>';
end;

function TTopazListExpression.Clone: TTopazExpression;
begin
  Result := TTopazListExpression.Create(FLeftBracket, FRightBracket, FElements.Clone);
  CloneBasics(Result);
end;

{ TTopazPackExpression }

constructor TTopazPackExpression.Create;
begin
  inherited Create;

  FKind := ekPack;

  FElements := TTopazExpressions.Create();
end;

destructor TTopazPackExpression.Destroy;
begin
  FElements.Free;

  inherited Destroy;
end;

function TTopazPackExpression.AsString: TTopazSourceString;
begin
  Result := '<packed>';
end;

function TTopazPackExpression.Clone: TTopazExpression;
var
  i: SizeInt;
begin
  Result := TTopazPackExpression.Create;
  for i := 0 to FElements.Count-1 do
    TTopazPackExpression(Result).Elements.Add(FElements[i].Clone);
  CloneBasics(Result);
end;

{ TTopazTypeDeclExpression }

constructor TTopazTypeDeclExpression.Create(const AIdentifier: TTopazSourceToken
  );
begin
  inherited Create;

  FKind := ekTypeDecl;
  FIdentifier := AIdentifier;
end;

function TTopazTypeDeclExpression.AsString: TTopazSourceString;
begin
  Result := FIdentifier.Term;
end;

function TTopazTypeDeclExpression.Clone: TTopazExpression;
begin
  Result := TTopazTypeDeclExpression.Create(FIdentifier);
  CloneBasics(Result);
end;

{ TTopazTypeDeclArrayExpression }

constructor TTopazTypeDeclArrayExpression.Create(
  const AType: TTopazTypeDeclExpression);
begin
  inherited Create(Default(TTopazSourceToken));

  FKind := ekTypeDeclArray;
  FArrayType := AType;
end;

destructor TTopazTypeDeclArrayExpression.Destroy;
begin
  if Assigned(FArrayType) then FArrayType.Free;

  inherited Destroy;
end;

function TTopazTypeDeclArrayExpression.AsString: TTopazSourceString;
begin
  Result := 'array of ' + TTopazSourceString(FArrayType.ToString());
end;

function TTopazTypeDeclArrayExpression.Clone: TTopazExpression;
begin
  Result := TTopazTypeDeclArrayExpression.Create(FArrayType.Clone as TTopazTypeDeclExpression);
  CloneBasics(Result);
end;

{ TTopazTypeDeclRangeExpression }

constructor TTopazTypeDeclRangeExpression.Create(const AFrom,
  ATo: TTopazExpression);
begin
  inherited Create(Default(TTopazSourceToken));

  FKind := ekTypeDeclRange;
  FFromValue := AFrom;
  FToValue := ATo;

  SetPos(AFrom.StartPos, ATo.EndPos);
end;

destructor TTopazTypeDeclRangeExpression.Destroy;
begin
  if Assigned(FFromValue) then FFromValue.Free;
  if Assigned(FToValue) then FToValue.Free;

  inherited Destroy;
end;

function TTopazTypeDeclRangeExpression.AsString: TTopazSourceString;
begin
  Result := TTopazSourceString(FFromValue.ToString() + '..' + FToValue.ToString());
end;

function TTopazTypeDeclRangeExpression.Clone: TTopazExpression;
begin
  Result := TTopazTypeDeclRangeExpression.Create(FFromValue.Clone, FToValue.Clone);
  CloneBasics(Result);
end;

{ TTopazSpecializeExpression }

constructor TTopazSpecializeExpression.Create(const AName: TTopazSourceToken);
begin
  inherited Create;

  FKind := ekSpecialize;

  FName := AName;
  FTypes := TTopazSourceTokenList.Create();
end;

destructor TTopazSpecializeExpression.Destroy;
begin
  FTypes.Free;

  inherited Destroy;
end;

function TTopazSpecializeExpression.AsString: TTopazSourceString;
var
  i: SizeInt;
begin
  Result := 'specialize ' + FName.Term + '<';

  for i := 0 to FTypes.Count-1 do begin
    Result += FTypes[i].Term;
    if i < FTypes.Count-1 then Result += ', ';
  end;

  Result += '>';
end;

function TTopazSpecializeExpression.Clone: TTopazExpression;
begin
  Result := TTopazSpecializeExpression.Create(FName);
  TTopazSpecializeExpression(Result).FTypes.Assign(FTypes);
  CloneBasics(Result);
end;

{ TTopazInlineIfExpression }

constructor TTopazInlineIfExpression.Create(const ACondition, ATrue,
  AFalse: TTopazExpression);
begin
  inherited Create;

  FKind := ekInlineIf;
  FCondition := ACondition;
  FTrueExpr := ATrue;
  FFalseExpr := AFalse;

  SetPos(FCondition.StartPos, FFalseExpr.EndPos);
end;

destructor TTopazInlineIfExpression.Destroy;
begin
  if Assigned(FCondition) then FCondition.Free;
  if Assigned(FTrueExpr) then FTrueExpr.Free;
  if Assigned(FFalseExpr) then FFalseExpr.Free;

  inherited Destroy;
end;

function TTopazInlineIfExpression.AsString: TTopazSourceString;
begin
  Result := '<inline if>';
end;

function TTopazInlineIfExpression.Clone: TTopazExpression;
begin
  Result := TTopazInlineIfExpression.Create(FCondition.Clone, FTrueExpr.Clone, FFalseExpr.Clone);
  CloneBasics(Result);
end;

{ TTopazEnhancedStringExpression }

constructor TTopazEnhancedStringExpression.Create;
begin
  inherited Create;

  FKind := ekEnhancedString;
end;

function TTopazEnhancedStringExpression.AsString: TTopazSourceString;
begin
  Result := '<enhanced string>';
end;

function TTopazEnhancedStringExpression.Clone: TTopazExpression;
begin
  Result := TTopazEnhancedStringExpression.Create;
  TTopazEnhancedStringExpression(Result).FElements.Free;
  TTopazEnhancedStringExpression(Result).FElements := SafeClone(FElements);
  CloneBasics(Result);
end;

{ TTopazArraySpreadExpression }

constructor TTopazArraySpreadExpression.Create(
  const AArrayName: TTopazSourceToken);
begin
  inherited Create;

  FKind := ekArraySpread;

  FArrayName := AArrayName;

  SetPos(FArrayName.StartPos, FArrayName.EndPos);
  FArrayName.StartPos.Index -= 2;
end;

function TTopazArraySpreadExpression.AsString: TTopazSourceString;
begin
  Result := '<..' + FArrayName.Term + '>';
end;

function TTopazArraySpreadExpression.Clone: TTopazExpression;
begin
  Result := TTopazArraySpreadExpression.Create(FArrayName);
  CloneBasics(Result);
end;

end.

