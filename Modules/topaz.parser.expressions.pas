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

    property Operand: TTopazExpression read FOperand;
    property Operation: TTopazSourceToken read FOperation;
  end;

  { TTopazLiteralExpression }

  TTopazLiteralExpression = class(TTopazExpression)
  private
    FObjectPtr: Pointer;
    FIdentifier: TTopazSourceToken;
  public
    constructor Create(const AID: TTopazSourceToken; const APtr: Pointer);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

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

    property Identifier: TTopazSourceToken read FIdentifier;
    property Operation: TTopazSourceToken read FOperation;
    property Value: TTopazExpression read FValue;
  end;

  TTopazRetrieveKind = (rkDot, rkBrackets);

  { TTopazRetrieveExpression }

  TTopazRetrieveExpression = class(TTopazExpression)
  private
    FArguments: TTopazExpression;
    FElement: TTopazExpression;
    FIdentifier: TTopazSourceToken;
    FRKind: TTopazRetrieveKind;
  public
    constructor Create(const AKind: TTopazRetrieveKind;
      const AElement: TTopazExpression);
    constructor Create(const AKind: TTopazRetrieveKind;
      const AElement: TTopazExpression; const AIdentifier: TTopazSourceToken);
    constructor Create(const AKind: TTopazRetrieveKind;
      const AElement, AArgs: TTopazExpression);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property RKind: TTopazRetrieveKind read FRKind;
    property Element: TTopazExpression read FElement;
    property Identifier: TTopazSourceToken read FIdentifier;
    property Arguments: TTopazExpression read FArguments;
  end;

  { TTopazCAssignmentExpression }

  TTopazCAssignmentExpression = class(TTopazRetrieveExpression)
  private
    FOperation: TTopazSourceToken;
    FValue: TTopazExpression;
  public
    constructor Create(const AKind: TTopazRetrieveKind;
      const AElement, AValue: TTopazExpression;
      const AOperation: TTopazSourceToken);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property Operation: TTopazSourceToken read FOperation;
    property Value: TTopazExpression read FValue;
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

    property Callee: TTopazExpression read FCallee;
    property Arguments: TTopazExpression read FArguments;
  end;

  { TTopazAnonymousExpression }

  TTopazAnonymousExpression = class(TTopazExpression)
  private
    FBody: TTopazStatements;
    FDefaults: TTopazExpressions;
    FParams: TTopazSourceTokenList;
  public
    constructor Create;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property Params: TTopazSourceTokenList read FParams;
    property Defaults: TTopazExpressions read FDefaults;
    property Body: TTopazStatements read FBody;
  end;

  { TTopazSelfExpression }

  TTopazSelfExpression = class(TTopazExpression)
  private
    FKeyword: TTopazSourceToken;
  public
    constructor Create(const AKeyword: TTopazSourceToken);

    function AsString: TTopazSourceString; override;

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

    property LeftBracket: TTopazSourceToken read FLeftBracket;
    property RightBracket: TTopazSourceToken read FRightBracket;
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

    property Elements: TTopazExpressions read FElements;
  end;

  { TTopazTypeDeclExpression }

  TTopazTypeDeclExpression = class(TTopazExpression)
  protected
    FIdentifier: TTopazSourceToken;
  public
    constructor Create(const AIdentifier: TTopazSourceToken); virtual;

    function AsString: TTopazSourceString; override;

    property Identifier: TTopazSourceToken read FIdentifier write FIdentifier;
  end;

  { TTopazTypeDeclSpecializeExpression }

  TTopazTypeDeclSpecializeExpression = class(TTopazTypeDeclExpression)
  private
    FTypes: TTopazSourceTokenList;
  public
    constructor Create(const AIdentifier: TTopazSourceToken); override;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property Types: TTopazSourceTokenList read FTypes;
  end;

  { TTopazTypeDeclPointerExpression }

  TTopazTypeDeclPointerExpression = class(TTopazTypeDeclExpression)
  public
    constructor Create(const AIdentifier: TTopazSourceToken); override;

    function AsString: TTopazSourceString; override;
  end;

  { TTopazTypeDeclArrayExpression }

  TTopazTypeDeclArrayExpression = class(TTopazTypeDeclExpression)
  private
    FArrayType: TTopazTypeDeclExpression;
  public
    constructor Create(const AType: TTopazTypeDeclExpression);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property ArrayType: TTopazTypeDeclExpression read FArrayType;
  end;

  { TTopazTypeDeclRangeExpression }

  TTopazTypeDeclRangeExpression = class(TTopazTypeDeclExpression)
  private
    FFromValue: TTopazExpression;
    FToValue: TTopazExpression;
  public
    constructor Create(const AFrom, ATo: TTopazExpression);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property FromValue: TTopazExpression read FFromValue;
    property ToValue: TTopazExpression read FToValue;
  end;

implementation

uses Topaz.Interpreter;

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
  Result := '<expr_binary "' + FLeft.AsString + '" ' + TTopazSourceString(FOperation) + ' "' + FRight.AsString + '">';
end;

{ TTopazUnaryExpression }

constructor TTopazUnaryExpression.Create(const AOperand: TTopazExpression;
  const AOperation: TTopazSourceToken);
begin
  inherited Create;

  FKind := ekUnary;

  FOperand := AOperand;
  FOperation := AOperation;
end;

destructor TTopazUnaryExpression.Destroy;
begin
  FOperand.Free;

  inherited Destroy;
end;

function TTopazUnaryExpression.AsString: TTopazSourceString;
begin
  Result := '<expr_unary ' + TTopazSourceString(FOperation) + ' "' + FOperand.AsString + '">';
end;

{ TTopazLiteralExpression }

constructor TTopazLiteralExpression.Create(const AID: TTopazSourceToken;
  const APtr: Pointer);
begin
  inherited Create;

  FKind := ekLiteral;

  FObjectPtr := APtr;
  FIdentifier := AID;
end;

destructor TTopazLiteralExpression.Destroy;
begin
  if Assigned(FObjectPtr) then TTopazObject(FObjectPtr).Free;

  inherited Destroy;
end;

function TTopazLiteralExpression.AsString: TTopazSourceString;
begin
  Result := '<expr_literal>';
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
  Result := '<expr_' + IfThen(FIsConst, 'const', 'var') + ' ' + TTopazSourceString(FIdentifier) + '>';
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
  Result := '<expr_assign "' + FIdentifier.Term + '" ' + FOperation.Term + ' "' + FValue.AsString + '">';
end;

{ TTopazRetrieveExpression }

constructor TTopazRetrieveExpression.Create(const AKind: TTopazRetrieveKind;
  const AElement: TTopazExpression);
begin
  inherited Create;

  FKind := ekRetrieve;

  FIdentifier := Default(TTopazSourceToken);
  FArguments := nil;

  FRKind := AKind;
  FElement := AElement;
end;

constructor TTopazRetrieveExpression.Create(const AKind: TTopazRetrieveKind;
  const AElement: TTopazExpression; const AIdentifier: TTopazSourceToken);
begin
  Create(AKind, AElement);

  FIdentifier := AIdentifier;
end;

constructor TTopazRetrieveExpression.Create(const AKind: TTopazRetrieveKind;
  const AElement, AArgs: TTopazExpression);
begin
  Create(AKind, AElement);

  FArguments := AArgs;
end;

destructor TTopazRetrieveExpression.Destroy;
begin
  if Assigned(FArguments) then FArguments.Free;
  if Assigned(FElement) then FElement.Free;

  inherited Destroy;
end;

function TTopazRetrieveExpression.AsString: TTopazSourceString;
begin
  Result := '<expr_retrieve "' + FElement.AsString + '" ' + IfThen(FRKind = rkDot, '.*', '[*]') + '>';
end;

{ TTopazCAssignmentExpression }

constructor TTopazCAssignmentExpression.Create(const AKind: TTopazRetrieveKind;
  const AElement, AValue: TTopazExpression; const AOperation: TTopazSourceToken
  );
begin
  inherited Create(AKind, AElement);

  FKind := ekCAssignment;

  FValue := AValue;
  FOperation := AOperation;
end;

destructor TTopazCAssignmentExpression.Destroy;
begin
  FValue.Free;

  inherited Destroy;
end;

function TTopazCAssignmentExpression.AsString: TTopazSourceString;
begin
  Result := '<expr_cassign>';
end;

{ TTopazCallExpression }

constructor TTopazCallExpression.Create(const ACallee,
  AArguments: TTopazExpression);
begin
  inherited Create;

  FKind := ekCall;

  FCallee := ACallee;
  FArguments := AArguments;
end;

destructor TTopazCallExpression.Destroy;
begin
  if Assigned(FCallee) then FCallee.Free;
  if Assigned(FArguments) then FArguments.Free;

  inherited Destroy;
end;

function TTopazCallExpression.AsString: TTopazSourceString;
begin
  Result := '<expr_call>';
end;

{ TTopazAnonymousExpression }

constructor TTopazAnonymousExpression.Create;
begin
  inherited Create;

  FKind := ekAnonymous;

  FParams := TTopazSourceTokenList.Create();
  FDefaults := TTopazExpressions.Create();
  FBody := TTopazStatements.Create();
end;

destructor TTopazAnonymousExpression.Destroy;
begin
  FParams.Free;
  FDefaults.Free;
  FBody.Free;

  inherited Destroy;
end;

function TTopazAnonymousExpression.AsString: TTopazSourceString;
begin
  Result := '<expr_anonymous_func>';
end;

{ TTopazSelfExpression }

constructor TTopazSelfExpression.Create(const AKeyword: TTopazSourceToken);
begin
  inherited Create;

  FKind := ekSelf;

  FKeyword := AKeyword;
end;

function TTopazSelfExpression.AsString: TTopazSourceString;
begin
  Result := '<expr_self>';
end;

{ TTopazInheritedExpression }

constructor TTopazInheritedExpression.Create(const AKeyword,
  AIdentifier: TTopazSourceToken);
begin
  inherited Create;

  FKind := ekInherited;

  FKeyword := AKeyword;
  FIdentifier := AIdentifier;
end;

function TTopazInheritedExpression.AsString: TTopazSourceString;
begin
  Result := '<expr_inherited>';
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
  Result := '<expr_list>';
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
  Result := '<expr_pack>';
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
  Result := '<type declaration>';
end;

{ TTopazTypeDeclSpecializeExpression }

constructor TTopazTypeDeclSpecializeExpression.Create(
  const AIdentifier: TTopazSourceToken);
begin
  inherited Create(AIdentifier);

  FKind := ekTypeDeclSpecialize;
  FTypes := TTopazSourceTokenList.Create();
end;

destructor TTopazTypeDeclSpecializeExpression.Destroy;
begin
  FTypes.Free;

  inherited Destroy;
end;

function TTopazTypeDeclSpecializeExpression.AsString: TTopazSourceString;
begin
  Result := '<specialized "' + FIdentifier.Term + '">';
end;

{ TTopazTypeDeclPointerExpression }

constructor TTopazTypeDeclPointerExpression.Create(
  const AIdentifier: TTopazSourceToken);
begin
  inherited Create(AIdentifier);

  FKind := ekTypeDeclPointer;
end;

function TTopazTypeDeclPointerExpression.AsString: TTopazSourceString;
begin
  Result := '<pointer to "' + FIdentifier.Term + '">';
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
  Result := '<array of "' + FArrayType.ToString + '">';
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
  Result := '<range "' + FFromValue.ToString + '".."' + FToValue.ToString + '">';
end;

end.

