{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Expression And Statement Base Classes
}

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

  TTopazHintDirectiveKind = (hdDeprecated, hdExperimental, hdPlatform, hdUnimplemented, hdMessage);
  TTopazHintDirectiveKinds = set of TTopazHintDirectiveKind;
  TTopazHintDirectives = array[TTopazHintDirectiveKind] of TTopazSourceString;

const
  DefTopazHintDirectives: TTopazHintDirectives = ('', '', '', '', '');
  TopazHintDirectiveToString: array[TTopazHintDirectiveKind] of TTopazSourceString = (
    'deprecated', 'experimental', 'platform', 'unimplemented', 'message'
  );

type

  TTopazVisitor = class;
  TTopazStatement = class;
  TTopazExpression = class;

  TTopazStatementClass = class of TTopazStatement;
  TTopazExpressionClass = class of TTopazExpression;

  ITopazStatementVisitor = interface;

  TTopazStatementKind = (
    skExpression,
    skVarConstDecl, skFuncDecl, skPropertyDecl,
    skClassDecl, skSpecializedClassDecl, skMetaclassDecl,
    skArrayDecl, skSetDecl, skEnumDecl, skPointerDecl,
    skIf, skFor, skWhile, skRepeat, skWith, skTryFinally, skTryExcept,
    skBreak, skContinue, skExit,
    skBlock, skAsm, skPack, skUses
  );

  { TTopazAbstractElement }

  TTopazAbstractElement = class abstract
  protected
    FIsLocal: Boolean;
    FIsPublic: Boolean;
    FAttributes: TTopazExpression;
  public
    HintDirectives: TTopazHintDirectives;
    HintDirectivesKinds: TTopazHintDirectiveKinds;

    property IsLocal: Boolean read FIsLocal write FIsLocal;
    property IsPublic: Boolean read FIsPublic write FIsPublic;
    property Attributes: TTopazExpression read FAttributes write FAttributes;
  end;

  { TTopazStatement }

  TTopazStatement = class(TTopazAbstractElement)
  private
    FEndPos: TTopazSourcePosition;
    FStartPos: TTopazSourcePosition;
  protected
    FKind: TTopazStatementKind;
  public
    constructor Create;
    destructor Destroy; override;

    procedure SetPos(const AStart, AEnd: TTopazSourcePosition);

    procedure Accept(AVisitor: TTopazVisitor; const AThread: TThread); virtual;
    function AsString: TTopazSourceString; virtual; abstract;

    property StartPos: TTopazSourcePosition read FStartPos write FStartPos;
    property EndPos: TTopazSourcePosition read FEndPos write FEndPos;
    property Kind: TTopazStatementKind read FKind;
  end;

  ITopazExpressionVisitor = interface;

  TTopazExpressionKind = (
    ekBinary, ekUnary,
    ekLiteral, ekVarConst, ekAssignment, ekComplexAssignment,
    ekTypeDecl, ekTypeDeclSpecialize, ekTypeDeclPointer, ekTypeDeclArray, ekTypeDeclRange,
    ekCall, ekRetrieve,
    ekSelf, ekInherited,
    ekAnonymous,
    ekInlineIf, ekInlineFor, ekInlineBlock,
    ekList, ekPack
  );

  { TTopazExpression }

  TTopazExpression = class(TTopazAbstractElement)
  private
    FEndPos: TTopazSourcePosition;
    FStartPos: TTopazSourcePosition;
    FUnderNilCondition: Boolean;
  protected
    FKind: TTopazExpressionKind;
    FDepth: SizeInt;

    procedure CloneBasics(AExpr: TTopazExpression);
  public
    constructor Create;

    procedure SetPos(const AStart, AEnd: TTopazSourcePosition);

    function Accept(AVisitor: TTopazVisitor; const AThread: TThread): Pointer; virtual;
    function AsString: TTopazSourceString; virtual; abstract;
    procedure Resolve(const ADepth: SizeInt); virtual;
    function Clone: TTopazExpression; virtual;

    property StartPos: TTopazSourcePosition read FStartPos write FStartPos;
    property EndPos: TTopazSourcePosition read FEndPos write FEndPos;
    property Kind: TTopazExpressionKind read FKind;
    property Depth: SizeInt read FDepth;
    property UnderNilCondition: Boolean read FUnderNilCondition write FUnderNilCondition;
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

  { TTopazFuncParamDecl }

  TTopazFuncParamDecl = class
  private
    FByRef: Boolean;
    FDefValue: TTopazExpression;
    FIsConst: Boolean;
    FName: TTopazSourceToken;
    FTyp: TTopazExpression;
  public
    constructor Create(const AName: TTopazSourceToken; const ATyp, ADefValue: TTopazExpression;
      const AByRef, AIsConst: Boolean);
    destructor Destroy; override;

    function Clone: TTopazFuncParamDecl;

    property Name: TTopazSourceToken read FName write FName;
    property Typ: TTopazExpression read FTyp write FTyp;
    property ByRef: Boolean read FByRef write FByRef;
    property IsConst: Boolean read FIsConst write FIsConst;
    property DefValue: TTopazExpression read FDefValue write FDefValue;
  end;

  { TTopazFuncParamDeclList }

  TTopazFuncParamDeclList = class(specialize TTopazObjectList<TTopazFuncParamDecl>)
  public
    function Clone: TTopazFuncParamDeclList;
  end;

  TTopazFuncType = (fdtFunction, fdtOperator, fdtProcedure, fdtConstructor,
    fdtDestructor, fdtGeneric);

implementation

{ TTopazStatement }

constructor TTopazStatement.Create;
begin
  inherited Create;

  HintDirectives := DefTopazHintDirectives;
  HintDirectivesKinds := [];

  FIsLocal := false;
  FIsPublic := false;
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

procedure TTopazStatement.Accept(AVisitor: TTopazVisitor; const AThread: TThread
  );
begin
  AVisitor.Visit(self, FKind, AThread);
end;

{ TTopazExpression }

procedure TTopazExpression.CloneBasics(AExpr: TTopazExpression);
begin
  AExpr.FStartPos := FStartPos;
  AExpr.FEndPos := FEndPos;
  AExpr.FDepth := FDepth;
  AExpr.FKind := FKind;
end;

constructor TTopazExpression.Create;
begin
  inherited Create;

  FStartPos := TTopazSourcePosition.Empty;
  FEndPos := TTopazSourcePosition.Empty;
  FDepth := -1;
  FUnderNilCondition := false;
end;

procedure TTopazExpression.SetPos(const AStart, AEnd: TTopazSourcePosition);
begin
  FStartPos := AStart;
  FEndPos := AEnd;
end;

function TTopazExpression.Accept(AVisitor: TTopazVisitor; const AThread: TThread
  ): Pointer;
begin
  Result := AVisitor.Visit(self, FKind, AThread);
end;

procedure TTopazExpression.Resolve(const ADepth: SizeInt);
begin
  FDepth := ADepth;
end;

function TTopazExpression.Clone: TTopazExpression;
begin
  Result := TTopazExpression.Create{%H-};

  CloneBasics(Result);
end;

{ TTopazFuncParamDecl }

constructor TTopazFuncParamDecl.Create(const AName: TTopazSourceToken;
  const ATyp, ADefValue: TTopazExpression; const AByRef, AIsConst: Boolean);
begin
  inherited Create;

  FName := AName;
  FTyp := ATyp;
  FDefValue := ADefValue;
  FByRef := AByRef;
  FIsConst := AIsConst;
end;

destructor TTopazFuncParamDecl.Destroy;
begin
  if Assigned(FTyp) then FTyp.Free;
  if Assigned(FDefValue) then FDefValue.Free;

  inherited Destroy;
end;

function TTopazFuncParamDecl.Clone: TTopazFuncParamDecl;
var
  ft, fv: TTopazExpression;
begin
  if Assigned(FTyp) then ft := FTyp.Clone else ft := nil;
  if Assigned(FDefValue) then fv := FDefValue.Clone else ft := nil;

  Result := TTopazFuncParamDecl.Create(FName, ft, fv, FByRef, FIsConst);
end;

{ TTopazFuncParamDeclList }

function TTopazFuncParamDeclList.Clone: TTopazFuncParamDeclList;
var
  i: SizeInt;
begin
  Result := TTopazFuncParamDeclList.Create;

  for i := 0 to Count-1 do Result.Add(Item[i].Clone);
end;

end.

