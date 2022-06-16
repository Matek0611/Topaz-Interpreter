unit Topaz.Parser.Common;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Topaz.SourceUtils, Topaz.FastContainers;

type

  TTopazSourceTokenPair = specialize TTopazPairElement<TTopazSourceToken, TTopazSourceToken>;
  TTopazSourceTokenList = specialize TTopazList<TTopazSourceToken>;
  TTopazSourceTokenPairs = specialize TTopazList<TTopazSourceTokenPair>;
  TTopazBoolList = specialize TTopazList<Boolean>;

  TTopazStatement = class;
  TTopazExpression = class;

  ITopazStatementVisitor = interface;

  TTopazStatementKind = (
    skExpression,
    skVarConstDecl, skFuncDecl, skOperatorDecl, skClassDecl, skInterfaceDecl,
    skArrayDecl, skSetDecl, skEnumDecl, skFuncPointerDecl,
    skSpecializedTypeDecl, skPointerDecl, skPropertyDecl,
    skIf, skFor, skWhile, skRepeat, skWith, skTryFinally, skTryExcept,
    skBreak, skContinue, skExit,
    skBlock, skPack, skUses
  );

  { TTopazStatement }

  TTopazStatement = class
  private
    FEndPos: TTopazSourcePosition;
    FHintDeprecated: TTopazSourceString;
    FHintExperimental: TTopazSourceString;
    FHintPlatform: TTopazSourceString;
    FHintUnimplemented: TTopazSourceString;
    FStartPos: TTopazSourcePosition;
  protected
    FKind: TTopazStatementKind;
  public
    constructor Create;

    procedure SetPos(const AStart, AEnd: TTopazSourcePosition);

    procedure Accept(var AVisitor: ITopazStatementVisitor); virtual;
    function AsString: TTopazSourceString; virtual; abstract;

    property StartPos: TTopazSourcePosition read FStartPos write FStartPos;
    property EndPos: TTopazSourcePosition read FEndPos write FEndPos;
    property Kind: TTopazStatementKind read FKind;

    property HintDeprecated: TTopazSourceString read FHintDeprecated write FHintDeprecated;
    property HintExperimental: TTopazSourceString read FHintExperimental write FHintExperimental;
    property HintUnimplemented: TTopazSourceString read FHintUnimplemented write FHintUnimplemented;
    property HintPlatform: TTopazSourceString read FHintPlatform write FHintPlatform;
  end;

  ITopazExpressionVisitor = interface;

  TTopazExpressionKind = (
    ekUnary, ekBinary,
    ekLiteral, ekVarConst, ekAssignment, ekCAssignment,
    ekAnd, ekOr, ekXor, ekNot, ekShl, ekShr,
    ekCall, ekRetrieve,
    ekSelf, ekInherited,
    ekFuncReference, ekPointer,
    ekList,
    ekPack
  );

  { TTopazExpression }

  TTopazExpression = class
  private
    FEndPos: TTopazSourcePosition;
    FStartPos: TTopazSourcePosition;
  protected
    FKind: TTopazExpressionKind;
  public
    procedure SetPos(const AStart, AEnd: TTopazSourcePosition);

    function Accept(var AVisitor: ITopazExpressionVisitor): Pointer; virtual;
    function AsString: TTopazSourceString; virtual; abstract;

    property StartPos: TTopazSourcePosition read FStartPos write FStartPos;
    property EndPos: TTopazSourcePosition read FEndPos write FEndPos;
    property Kind: TTopazExpressionKind read FKind;
  end;

  { ITopazStatementVisitor }

  ITopazStatementVisitor = interface
    procedure Visit(const AStmt: Pointer; const AKind: TTopazStatementKind);
  end;

  { ITopazExpressionVisitor }

  ITopazExpressionVisitor = interface
    function Visit(const AExpr: Pointer; const AKind: TTopazExpressionKind): Pointer;
  end;

  { TTopazStatements }

  TTopazStatements = class(specialize TTopazList<TTopazStatement>)
  private
    procedure StmtFree(var AElement: TTopazStatement);
  public
    constructor Create;
  end;

  { TTopazExpressions }

  TTopazExpressions = class(specialize TTopazList<TTopazExpression>)
  private
    procedure ExprFree(var AElement: TTopazExpression);
  public
    constructor Create;
  end;

implementation

{ TTopazStatement }

constructor TTopazStatement.Create;
begin
  inherited Create;

  FHintDeprecated := '';
  FHintExperimental := '';
  FHintPlatform := '';
  FHintUnimplemented := '';
end;

procedure TTopazStatement.SetPos(const AStart, AEnd: TTopazSourcePosition);
begin
  FStartPos := AStart;
  FEndPos := AEnd;
end;

procedure TTopazStatement.Accept(var AVisitor: ITopazStatementVisitor);
begin
  AVisitor.Visit(self, FKind);
end;

{ TTopazExpression }

procedure TTopazExpression.SetPos(const AStart, AEnd: TTopazSourcePosition);
begin
  FStartPos := AStart;
  FEndPos := AEnd;
end;

function TTopazExpression.Accept(var AVisitor: ITopazExpressionVisitor
  ): Pointer;
begin
  Result := AVisitor.Visit(self, FKind);
end;

{ TTopazStatements }

procedure TTopazStatements.StmtFree(var AElement: TTopazStatement);
begin
  AElement.Free;
end;

constructor TTopazStatements.Create;
begin
  inherited Create(@StmtFree);
end;

{ TTopazExpressions }

procedure TTopazExpressions.ExprFree(var AElement: TTopazExpression);
begin
  AElement.Free;
end;

constructor TTopazExpressions.Create;
begin
  inherited Create(@ExprFree);
end;

end.

