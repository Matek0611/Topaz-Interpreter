{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Specialized Expressions
}

unit Topaz.Parser.Expressions;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Topaz.SourceUtils, Topaz.FastContainers,
  Topaz.Parser.Common, Topaz.Parser.Statements;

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

  { TTopazRefExpression }

  TTopazRefExpression = class(TTopazExpression)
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
    function ReleaseValue: TTopazExpression;
  end;

  { TTopazRetrieveExpression }

  TTopazRetrieveExpression = class(TTopazExpression)
  private
    FElement: TTopazExpression;
    FIdentifier: TTopazSourceToken;
  public
    constructor Create(const AElement: TTopazExpression);
    constructor Create(const AElement: TTopazExpression;
      const AIdentifier: TTopazSourceToken);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property Element: TTopazExpression read FElement;
    property Identifier: TTopazSourceToken read FIdentifier;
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
    FArrayStyled: Boolean;
    FCallee: TTopazExpression;
  public
    constructor Create(const ACallee, AArguments: TTopazExpression;
      AArrayStyled: Boolean);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property Callee: TTopazExpression read FCallee;
    property Arguments: TTopazExpression read FArguments;
    property ArrayStyled: Boolean read FArrayStyled;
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

  { TTopazViaExpression }

  TTopazViaExpression = class(TTopazExpression)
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
  protected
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

  { TTopazMapExpression }

  TTopazMapExpression = class(TTopazListExpression)
  private
    FKeys: TTopazExpression;
  public
    constructor Create(const ALeft, ARight: TTopazSourceToken;
      const AKeys, AValues: TTopazExpression);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property Keys: TTopazExpression read FKeys;
    property Values: TTopazExpression read FElements;
  end;

  { TTopazNamedPackExpressionItem }

  TTopazNamedPackExpressionItem = class(TTopazExpression)
  private
    FName: TTopazExpression;
    FValue: TTopazExpression;
  public
    constructor Create(const AName, AValue: TTopazExpression);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property Name: TTopazExpression read FName;
    property Value: TTopazExpression read FValue;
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

  { TTopazTypeDeclMapExpression }

  TTopazTypeDeclMapExpression = class(TTopazTypeDeclExpression)
  private
    FKeyType: TTopazTypeDeclExpression;
    FValueType: TTopazTypeDeclExpression;
  public
    constructor Create(const AKeyType, AValueType: TTopazTypeDeclExpression); reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property KeyType: TTopazTypeDeclExpression read FKeyType;
    property ValueType: TTopazTypeDeclExpression read FValueType;
  end;

  { TTopazTypeDeclTaskExpression }

  TTopazTypeDeclTaskExpression = class(TTopazTypeDeclExpression)
  private
    FTaskType: TTopazTypeDeclExpression;
  public
    constructor Create(const AType: TTopazTypeDeclExpression); reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property TaskType: TTopazTypeDeclExpression read FTaskType;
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

  { TTopazTypeDeclEventExpression }

  TTopazTypeDeclEventExpression = class(TTopazTypeDeclExpression)
  private
    FProto: TTopazFunctionPrototypeDecl;
  public
    constructor Create(const AProto: TTopazFunctionPrototypeDecl); reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property Proto: TTopazFunctionPrototypeDecl read FProto;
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

  { TTopazEventExpression }

  TTopazEventExpression = class(TTopazExpression)
  private
    FBody: TTopazStatement;
    FProto: TTopazFunctionPrototypeDecl;
  public
    constructor Create(AProto: TTopazFunctionPrototypeDecl;
      ABody: TTopazStatement);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpression; override;

    property Proto: TTopazFunctionPrototypeDecl read FProto;
    property Body: TTopazStatement read FBody;
  end;

implementation

uses Topaz.ByteCode.GC;

{ TTopazBinaryExpression }

constructor TTopazBinaryExpression.Create(const ALeft,
  ARight: TTopazExpression; const AOperation: TTopazSourceToken);
begin
  inherited Create;

  FKind := ekBinary;

  FLeft := ALeft;
  FRight := ARight;
  FOperation := AOperation;

  SetPos(FLeft.StartPos, FRight.EndPos);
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

{ TTopazRefExpression }

constructor TTopazRefExpression.Create(const AOperand: TTopazExpression;
  const AOperation: TTopazSourceToken);
begin
  inherited Create;

  FKind := ekRef;
  FOperand := AOperand;
  FOperation := AOperation;
  SetPos(AOperation.StartPos, AOperand.EndPos);
end;

destructor TTopazRefExpression.Destroy;
begin
  FOperand.Free;

  inherited Destroy;
end;

function TTopazRefExpression.AsString: TTopazSourceString;
begin
  Result := '<ref ' + FOperand.AsString + '>';
end;

function TTopazRefExpression.Clone: TTopazExpression;
begin
  Result := TTopazRefExpression.Create(FOperand.Clone,
    FOperation);
  CloneBasics(Result);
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
  if Assigned(FObjectPtr) and not TTopazXManagedObject(FObjectPtr).IsManaged then
    TTopazXManagedObject(FObjectPtr).Free;

  inherited Destroy;
end;

function TTopazXLiteralExpression.AsString: TTopazSourceString;
begin
  if Assigned(FObjectPtr) then
    Result := 'object'
  else
    Result := 'nil';

  Result := '<' + Result + '>';
end;

function TTopazXLiteralExpression.Clone: TTopazExpression;
begin
  Result := TTopazXLiteralExpression.Create(FIdentifier, nil);
  CloneBasics(Result);

  if Assigned(FObjectPtr) then
    TTopazXLiteralExpression(Result).FObjectPtr := TTopazCloneableInterfacedObject(FObjectPtr).CloneObject();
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

  if Assigned(AValue) then
    SetPos(FIdentifier.StartPos, AValue.EndPos)
  else
    SetPos(FIdentifier.StartPos, FIdentifier.EndPos);
end;

function TTopazAssignmentExpression.ReleaseValue: TTopazExpression;
begin
  Result := FValue;
  FValue := nil;
end;

destructor TTopazAssignmentExpression.Destroy;
begin
  if Assigned(FValue) then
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

constructor TTopazRetrieveExpression.Create(const AElement: TTopazExpression);
begin
  inherited Create;

  FKind := ekRetrieve;

  FIdentifier := Default(TTopazSourceToken);
  FElement := AElement;

  SetPos(AElement.StartPos, AElement.EndPos);
end;

constructor TTopazRetrieveExpression.Create(const AElement: TTopazExpression;
  const AIdentifier: TTopazSourceToken);
begin
  Create(AElement);

  FIdentifier := AIdentifier;

  SetPos(AElement.StartPos, FIdentifier.EndPos);
end;

destructor TTopazRetrieveExpression.Destroy;
begin
  if Assigned(FElement) then
    FElement.Free;

  inherited Destroy;
end;

function TTopazRetrieveExpression.AsString: TTopazSourceString;
begin
  Result := '<retrieve expression>';
end;

function TTopazRetrieveExpression.Clone: TTopazExpression;
begin
  Result := TTopazRetrieveExpression.Create(SafeClone(FElement));
  Result.SetPos(StartPos, EndPos);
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

  SetPos(FElement.StartPos, FValue.EndPos);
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

constructor TTopazCallExpression.Create(const ACallee, AArguments:
  TTopazExpression; AArrayStyled: Boolean);
begin
  inherited Create;

  FKind := ekCall;

  FCallee := ACallee;
  FArguments := AArguments;
  FArrayStyled := AArrayStyled;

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
  if Assigned(FCallee) then
    FCallee.Free;
  if Assigned(FArguments) then
    FArguments.Free;

  inherited Destroy;
end;

function TTopazCallExpression.AsString: TTopazSourceString;
begin
  Result := '<call>';
end;

function TTopazCallExpression.Clone: TTopazExpression;
begin
  Result := TTopazCallExpression.Create(SafeClone(FCallee), SafeClone(FArguments), FArrayStyled);
  CloneBasics(Result);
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

{ TTopazViaExpression }

constructor TTopazViaExpression.Create(const AKeyword,
  AIdentifier: TTopazSourceToken);
begin
  inherited Create;

  FKind := ekVia;

  FKeyword := AKeyword;
  FIdentifier := AIdentifier;

  SetPos(FKeyword.StartPos, FIdentifier.EndPos);
end;

function TTopazViaExpression.AsString: TTopazSourceString;
begin
  Result := '<inherited>';
end;

function TTopazViaExpression.Clone: TTopazExpression;
begin
  Result := TTopazViaExpression.Create(FKeyword, FIdentifier);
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

  SetPos(ALeft.StartPos, ARight.EndPos);
end;

destructor TTopazListExpression.Destroy;
begin
  if Assigned(FElements) then
    FElements.Free;

  inherited Destroy;
end;

function TTopazListExpression.AsString: TTopazSourceString;
begin
  Result := '<list>';
end;

function TTopazListExpression.Clone: TTopazExpression;
begin
  Result := TTopazListExpression.Create(FLeftBracket, FRightBracket, SafeClone(FElements));
  CloneBasics(Result);
end;

{ TTopazMapExpression }

constructor TTopazMapExpression.Create(const ALeft, ARight: TTopazSourceToken;
  const AKeys, AValues: TTopazExpression);
begin
  inherited Create(ALeft, ARight, AValues);

  FKind := ekMap;

  FKeys := AKeys;
  SetPos(ALeft.StartPos, ARight.EndPos);
end;

destructor TTopazMapExpression.Destroy;
begin
  if Assigned(FKeys) then
    FKeys.Free;

  inherited Destroy;
end;

function TTopazMapExpression.AsString: TTopazSourceString;
begin
  Result := '<map>';
end;

function TTopazMapExpression.Clone: TTopazExpression;
begin
  Result := TTopazMapExpression.Create(FLeftBracket, FRightBracket, SafeClone(FKeys), SafeClone(FElements));
  CloneBasics(Result);
end;

{ TTopazNamedPackExpressionItem }

constructor TTopazNamedPackExpressionItem.Create(const AName, AValue:
  TTopazExpression);
begin
  inherited Create;

  FKind := ekNamedParam;

  FName := AName;
  FValue := AValue;

  if Assigned(FName) then begin
    StartPos := FName.StartPos;
    if Assigned(FValue) then
      EndPos := FValue.EndPos
    else
      EndPos := FName.EndPos;
  end;
end;

destructor TTopazNamedPackExpressionItem.Destroy;
begin
  if Assigned(FName) then
    FreeAndNil(FName);
  if Assigned(FValue) then
    FreeAndNil(FValue);

  inherited Destroy;
end;

function TTopazNamedPackExpressionItem.AsString: TTopazSourceString;
begin
  Result := '<parameter "' + FName.AsString + '"';

  if Assigned(FValue) then
    Result += '="' + FValue.AsString + '"';

  Result += '>';
end;

function TTopazNamedPackExpressionItem.Clone: TTopazExpression;
begin
  Result := TTopazNamedPackExpressionItem.Create(SafeClone(FName), SafeClone(FValue));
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

  SetPos(FIdentifier.StartPos, FIdentifier.EndPos);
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

  if Assigned(FArrayType) then
    SetPos(FArrayType.StartPos, FArrayType.EndPos);
end;

destructor TTopazTypeDeclArrayExpression.Destroy;
begin
  if Assigned(FArrayType) then
    FArrayType.Free;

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

{ TTopazTypeDeclMapExpression }

constructor TTopazTypeDeclMapExpression.Create(const AKeyType,
  AValueType: TTopazTypeDeclExpression);
begin
  inherited Create(Default(TTopazSourceToken));

  FKind := ekTypeDeclMap;
  FKeyType := AKeyType;
  FValueType := AValueType;

  if Assigned(FKeyType) and Assigned(FValueType) then
    SetPos(FKeyType.StartPos, FValueType.EndPos);
end;

destructor TTopazTypeDeclMapExpression.Destroy;
begin
  if Assigned(FKeyType) then
    FKeyType.Free;
  if Assigned(FValueType) then
    FValueType.Free;

  inherited Destroy;
end;

function TTopazTypeDeclMapExpression.AsString: TTopazSourceString;
begin
  Result := 'map of (' + FKeyType.AsString() + ', ' + FValueType.AsString + ')';
end;

function TTopazTypeDeclMapExpression.Clone: TTopazExpression;
begin
  Result := TTopazTypeDeclMapExpression.Create(
    FKeyType.Clone as TTopazTypeDeclExpression,
    FValueType.Clone as TTopazTypeDeclExpression
  );
  CloneBasics(Result);
end;

{ TTopazTypeDeclTaskExpression }

constructor TTopazTypeDeclTaskExpression.Create(
  const AType: TTopazTypeDeclExpression);
begin
  inherited Create(Default(TTopazSourceToken));

  FKind := ekTypeDeclTask;
  FTaskType := AType;

  if Assigned(FTaskType) then
    SetPos(FTaskType.StartPos, FTaskType.EndPos);
end;

destructor TTopazTypeDeclTaskExpression.Destroy;
begin
  if Assigned(FTaskType) then
    FTaskType.Free;

  inherited Destroy;
end;

function TTopazTypeDeclTaskExpression.AsString: TTopazSourceString;
begin
  Result := 'task of ' + TTopazSourceString(FTaskType.ToString());
end;

function TTopazTypeDeclTaskExpression.Clone: TTopazExpression;
begin
  Result := TTopazTypeDeclTaskExpression.Create(FTaskType.Clone as TTopazTypeDeclExpression);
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
  if Assigned(FFromValue) then
    FFromValue.Free;
  if Assigned(FToValue) then
    FToValue.Free;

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

{ TTopazTypeDeclEventExpression }

constructor TTopazTypeDeclEventExpression.Create(
  const AProto: TTopazFunctionPrototypeDecl);
begin
  inherited Create(Default(TTopazSourceToken));

  FKind := ekTypeDeclEvent;
  FProto := AProto;
end;

destructor TTopazTypeDeclEventExpression.Destroy;
begin
  if Assigned(FProto) then
    FProto.Free;

  inherited Destroy;
end;

function TTopazTypeDeclEventExpression.AsString: TTopazSourceString;
begin
  Result := '<event>';
end;

function TTopazTypeDeclEventExpression.Clone: TTopazExpression;
var
  P: TTopazFunctionPrototypeDecl;
begin
  P := TTopazFunctionPrototypeDecl.Create;
  P.Assign(FProto);

  Result := TTopazTypeDeclEventExpression.Create(P);
  CloneBasics(Result);
  TTopazTypeDeclEventExpression(Result).Identifier := FIdentifier;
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

  if Assigned(FCondition) and Assigned(FFalseExpr) then
    SetPos(FCondition.StartPos, FFalseExpr.EndPos);
end;

destructor TTopazInlineIfExpression.Destroy;
begin
  if Assigned(FCondition) then
    FCondition.Free;
  if Assigned(FTrueExpr) then
    FTrueExpr.Free;
  if Assigned(FFalseExpr) then
    FFalseExpr.Free;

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

{ TTopazEventExpression }

constructor TTopazEventExpression.Create(AProto: TTopazFunctionPrototypeDecl;
  ABody: TTopazStatement);
begin
  inherited Create;

  FKind := ekEvent;

  FProto := AProto;
  FBody := ABody;
end;

destructor TTopazEventExpression.Destroy;
begin
  if Assigned(FProto) then
    FProto.Free;
  if Assigned(FBody) then
    FBody.Free;

  inherited Destroy;
end;

function TTopazEventExpression.AsString: TTopazSourceString;
begin
  Result := '<event>';
end;

function TTopazEventExpression.Clone: TTopazExpression;
var
  P: TTopazFunctionPrototypeDecl;
begin
  P := TTopazFunctionPrototypeDecl.Create;
  P.Assign(FProto);
  Result := TTopazEventExpression.Create(P, SafeClone(FBody));
  CloneBasics(Result);
end;

end.
