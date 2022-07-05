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
  public
    constructor Create(const APtr: Pointer);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property ObjectPtr: Pointer read FObjectPtr;
  end;

  { TTopazVarConstExpression }

  TTopazVarConstExpression = class(TTopazExpression)
  private
    FDepth: SizeInt;
    FIdentifier: TTopazSourceToken;
    FIsConst: Boolean;
  public
    constructor Create(const AID: TTopazSourceToken; const AConst: Boolean);

    function AsString: TTopazSourceString; override;

    property Identifier: TTopazSourceToken read FIdentifier;
    property Depth: SizeInt read FDepth;
    property IsConst: Boolean read FIsConst;
  end;

  { TTopazAssignmentExpression }

  TTopazAssignmentExpression = class(TTopazExpression)
  private
    FDepth: SizeInt;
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
    property Depth: SizeInt read FDepth;
  end;

  TTopazRetrieveKind = (rkDot, rkBrackets);

  { TTopazRetrieveExpression }

  TTopazRetrieveExpression = class(TTopazExpression)
  private
    FArguments: TTopazExpressions;
    FElement: TTopazExpression;
    FIdentifiers: TTopazSourceTokenList;
    FRKind: TTopazRetrieveKind;
  public
    constructor Create(const AKind: TTopazRetrieveKind;
      const AElement: TTopazExpression);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;

    property RKind: TTopazRetrieveKind read FRKind;
    property Element: TTopazExpression read FElement;
    property Identifiers: TTopazSourceTokenList read FIdentifiers;  //a[1, '33']...
    property Arguments: TTopazExpressions read FArguments;
  end;

  { TTopazCAssignmentExpression }

  TTopazCAssignmentExpression = class(TTopazExpression)

  end;

implementation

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

constructor TTopazLiteralExpression.Create(const APtr: Pointer);
begin
  inherited Create;

  FKind := ekLiteral;

  FObjectPtr := APtr;
end;

destructor TTopazLiteralExpression.Destroy;
begin
  //TObject(FObjectPtr).Free;  ?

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

  FIdentifiers := TTopazSourceTokenList.Create();
  FArguments := TTopazExpressions.Create;

  FRKind := AKind;
  FElement := AElement;
end;

destructor TTopazRetrieveExpression.Destroy;
begin
  FArguments.Free;
  FIdentifiers.Free;
  FElement.Free;

  inherited Destroy;
end;

function TTopazRetrieveExpression.AsString: TTopazSourceString;
begin
  Result := '<expr_retrieve "' + FElement.AsString + '" ' + IfThen(FRKind = rkDot, '.*', '[*]') + '>';
end;

end.

