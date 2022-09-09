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
  TTopazSourceStrings = specialize TTopazList<TTopazSourceString>;

  TTopazHintDirectiveKind = (hdDeprecated, hdExperimental, hdPlatform, hdUnimplemented);
  TTopazHintDirectives = array[TTopazHintDirectiveKind] of TTopazSourceString;

const
  DefTopazHintDirectives: TTopazHintDirectives = ('', '', '', '');

type

  TTopazVisitor = class;
  TTopazStatement = class;
  TTopazExpression = class;

  ITopazStatementVisitor = interface;

  TTopazStatementKind = (
    skExpression,
    skVarConstDecl, skFuncDecl, skOperatorDecl, skPropertyDecl,
    skClassDecl, skSpecializedClassDecl, skMetaclassDecl,
    skArrayDecl, skSetDecl, skEnumDecl, skPointerDecl,
    skIf, skFor, skWhile, skRepeat, skWith, skTryFinally, skTryExcept,
    skBreak, skContinue, skExit,
    skBlock, skPack, skUses
  );

  { TTopazStatement }

  TTopazStatement = class
  private
    FAttributes: TTopazExpression;
    FEndPos: TTopazSourcePosition;
    FHintDeprecated: TTopazSourceString;
    FHintExperimental: TTopazSourceString;
    FHintPlatform: TTopazSourceString;
    FHintUnimplemented: TTopazSourceString;
    FIsLocal: Boolean;
    FStartPos: TTopazSourcePosition;
  protected
    FKind: TTopazStatementKind;
  public
    constructor Create;
    destructor Destroy; override;

    procedure SetPos(const AStart, AEnd: TTopazSourcePosition);

    procedure Accept(AVisitor: TTopazVisitor); virtual;
    function AsString: TTopazSourceString; virtual; abstract;

    property StartPos: TTopazSourcePosition read FStartPos write FStartPos;
    property EndPos: TTopazSourcePosition read FEndPos write FEndPos;
    property Kind: TTopazStatementKind read FKind;

    property HintDeprecated: TTopazSourceString read FHintDeprecated write FHintDeprecated;
    property HintExperimental: TTopazSourceString read FHintExperimental write FHintExperimental;
    property HintUnimplemented: TTopazSourceString read FHintUnimplemented write FHintUnimplemented;
    property HintPlatform: TTopazSourceString read FHintPlatform write FHintPlatform;
    property IsLocal: Boolean read FIsLocal write FIsLocal;
    property Attributes: TTopazExpression read FAttributes write FAttributes;
  end;

  ITopazExpressionVisitor = interface;

  TTopazExpressionKind = (
    ekBinary, ekUnary,
    ekLiteral, ekVarConst, ekAssignment, ekCAssignment,
    ekTypeDecl, ekTypeDeclSpecialize, ekTypeDeclPointer, ekTypeDeclArray, ekTypeDeclRange,
    ekCall, ekRetrieve,
    ekSelf, ekInherited,
    ekAnonymous,
    ekList, ekPack
  );

  { TTopazExpression }

  TTopazExpression = class
  private
    FEndPos: TTopazSourcePosition;
    FStartPos: TTopazSourcePosition;
  protected
    FKind: TTopazExpressionKind;
    FDepth: SizeInt;
  public
    constructor Create;

    procedure SetPos(const AStart, AEnd: TTopazSourcePosition);

    function Accept(AVisitor: TTopazVisitor): Pointer; virtual;
    function AsString: TTopazSourceString; virtual; abstract;
    procedure Resolve(const ADepth: SizeInt); virtual;

    property StartPos: TTopazSourcePosition read FStartPos write FStartPos;
    property EndPos: TTopazSourcePosition read FEndPos write FEndPos;
    property Kind: TTopazExpressionKind read FKind;
    property Depth: SizeInt read FDepth;
  end;

  { ITopazStatementVisitor }

  ITopazStatementVisitor = interface
    procedure Visit(AStmt: TTopazStatement; const AKind: TTopazStatementKind; const AThread: TThread = nil);
  end;

  { ITopazExpressionVisitor }

  ITopazExpressionVisitor = interface
    function Visit(AExpr: TTopazExpression; const AKind: TTopazExpressionKind; const AThread: TThread = nil): Pointer;
  end;

  TTopazStatements = specialize TTopazObjectList<TTopazStatement>;
  TTopazExpressions = specialize TTopazObjectList<TTopazExpression>;

  { TTopazVisitor }

  TTopazVisitor = class(TInterfacedObject, ITopazStatementVisitor, ITopazExpressionVisitor)
  public
    procedure Visit(AStmt: TTopazStatement; const AKind: TTopazStatementKind; const AThread: TThread = nil); virtual; abstract; overload;
    function Visit(AExpr: TTopazExpression; const AKind: TTopazExpressionKind; const AThread: TThread = nil): Pointer; virtual; abstract; overload;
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

  FIsLocal := false;
  FAttributes := nil;
end;

destructor TTopazStatement.Destroy;
begin
  if Assigned(FAttributes) then FAttributes.Free;

  inherited Destroy;
end;

procedure TTopazStatement.SetPos(const AStart, AEnd: TTopazSourcePosition);
begin
  FStartPos := AStart;
  FEndPos := AEnd;
end;

procedure TTopazStatement.Accept(AVisitor: TTopazVisitor);
begin
  AVisitor.Visit(self, FKind);
end;

{ TTopazExpression }

constructor TTopazExpression.Create;
begin
  inherited Create;

  FStartPos := TTopazSourcePosition.Empty;
  FEndPos := TTopazSourcePosition.Empty;
  FDepth := -1;
end;

procedure TTopazExpression.SetPos(const AStart, AEnd: TTopazSourcePosition);
begin
  FStartPos := AStart;
  FEndPos := AEnd;
end;

function TTopazExpression.Accept(AVisitor: TTopazVisitor): Pointer;
begin
  Result := AVisitor.Visit(self, FKind);
end;

procedure TTopazExpression.Resolve(const ADepth: SizeInt);
begin
  FDepth := ADepth;
end;

end.

