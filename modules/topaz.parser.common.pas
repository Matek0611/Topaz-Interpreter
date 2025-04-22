{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Expression And Statement Base Classes
}

unit Topaz.Parser.Common;

{$mode objfpc}{$H+}
{$modeswitch typehelpers}

interface

uses
  Classes, SysUtils, Topaz.SourceUtils, Topaz.FastContainers;

type

  TTopazSourceTokenPair = specialize TTopazPairElement<TTopazSourceToken, TTopazSourceToken>;
  TTopazSourceTokenList = specialize TTopazList<TTopazSourceToken>;
  TTopazSourceTokenPairs = specialize TTopazList<TTopazSourceTokenPair>;
  TTopazBoolList = specialize TTopazList<Boolean>;
  TTopazSourceStrings = specialize TTopazList<TTopazSourceString>;
  TTopazSourceStringArrayWrapper = specialize TTopazArrayWrapper<TTopazSourceString>;

  TTopazHintDirectiveKind = (hdDeprecated, hdExperimental, hdPlatform, hdUnimplemented, hdMessage, hdWarning);
  TTopazHintDirectiveKinds = set of TTopazHintDirectiveKind;
  TTopazHintDirectives = array[TTopazHintDirectiveKind] of TTopazSourceString;

const
  DefTopazHintDirectives: TTopazHintDirectives = ('', '', '', '', '', '');
  TopazHintDirectiveToString: array[TTopazHintDirectiveKind] of TTopazSourceString = (
    'deprecated', 'experimental', 'platform', 'unimplemented', 'message', 'warning'
  );

var
  TopazHintDirectivesMessages: TTopazHintDirectives;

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
    skRecordDecl, skUnionDecl,
    skArrayDecl, skSetDecl, skEnumDecl, skPointerDecl,
    skIf, skForSimple, skForComplex, skForeach, skWhile, skRepeat, skWith, skCase,
    skTryFinally, skTryExcept,
    skBreak, skContinue, skExit, skStop,
    skBlock, skAsm, skPack, skUse, skProtected,
    skNative, skKernel
  );

  { TTopazAbstractElement }

  TTopazAbstractElement = class abstract(TInterfacedObject)
  private
    FBreakpoint: Boolean;
  protected
    FEndPos: TTopazSourcePosition;
    FStartPos: TTopazSourcePosition;
    FIsLocal: Boolean;
    FIsStatic: Boolean;
    FAttributes: TTopazExpression;
    FDoc: TTopazSourceString;
    FClassStack: TTopazSourceStringArrayWrapper;

    procedure CloneBasics(AElement: TTopazAbstractElement); virtual;
  public
    HintDirectives: TTopazHintDirectives;
    HintDirectivesKinds: TTopazHintDirectiveKinds;

    constructor Create; virtual;
    destructor Destroy; override;

    procedure SetPos(const AStart, AEnd: TTopazSourcePosition);

    property StartPos: TTopazSourcePosition read FStartPos write FStartPos;
    property EndPos: TTopazSourcePosition read FEndPos write FEndPos;
    property IsLocal: Boolean read FIsLocal write FIsLocal;
    property IsStatic: Boolean read FIsStatic write FIsStatic;
    property Attributes: TTopazExpression read FAttributes write FAttributes;
    property Doc: TTopazSourceString read FDoc write FDoc;
    property Breakpoint: Boolean read FBreakpoint write FBreakpoint;
    property ClassStack: TTopazSourceStringArrayWrapper read FClassStack;
  end;

  { TTopazStatement }

  TTopazStatement = class(TTopazAbstractElement)
  private
    FOfClass: Boolean;
  protected
    FKind: TTopazStatementKind;

    procedure CloneBasics(AStmt: TTopazStatement); reintroduce;
  public
    constructor Create; override;

    procedure Accept(AVisitor: TTopazVisitor; const AThread: TThread); virtual;
    function AsString: TTopazSourceString; virtual; abstract;
    function Clone: TTopazStatement; virtual;

    property Kind: TTopazStatementKind read FKind;
    property OfClass: Boolean read FOfClass write FOfClass;
  end;

  ITopazExpressionVisitor = interface;

  TTopazExpressionKind = (
    ekBinary, ekUnary,
    ekLiteral, ekVarConst, ekAssignment, ekComplexAssignment,
    ekTypeDecl, ekTypeDeclArray, ekTypeDeclRange,
    ekCall, ekRetrieve,
    ekSelf, ekInherited, ekSpecialize,
    ekDelegate,
    ekInlineIf, ekInlineFor, ekInlineBlock,
    ekEnhancedString,
    ekList, ekArraySpread, ekPack
  );

const
  TopazDummyExpressionStatements = [
    ekLiteral,
    ekTypeDecl, ekTypeDeclArray, ekTypeDeclRange,
    ekSelf,
    ekInlineIf, ekInlineFor, ekInlineBlock,
    ekEnhancedString,
    ekArraySpread
  ];

type

  { TTopazExpression }

  TTopazExpression = class(TTopazAbstractElement)
  private
    FUnderNilCondition: Boolean;
  protected
    FKind: TTopazExpressionKind;
    FDepth: SizeInt;

    procedure CloneBasics(AExpr: TTopazExpression); reintroduce;
  public
    constructor Create; reintroduce;

    function Accept(AVisitor: TTopazVisitor; const AThread: TThread): Pointer; virtual;
    function AsString: TTopazSourceString; virtual; abstract;
    procedure Resolve(const ADepth: SizeInt); virtual;
    function Clone: TTopazExpression; virtual;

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

  TTopazFuncType = (
    fdtFunction, fdtOperator, fdtProcedure, fdtConstructor, fdtDestructor
  );

  { TTopazExpressionKindHelper }

  TTopazExpressionKindHelper = type helper for TTopazExpressionKind
  public
    function EmitsVarRef: Boolean;
  end;

const
  TopazFuncTypeStrings: array[TTopazFuncType] of TTopazSourceString = (
    'function', 'operator', 'procedure', 'constructor', 'destructor'
  );

  function SafeClone(AExpr: TTopazExpression): TTopazExpression; overload;
  function SafeClone(AStmt: TTopazStatement): TTopazStatement; overload;
  function SafeClone(AExprs: TTopazExpressions): TTopazExpressions; overload;
  function SafeClone(AStmts: TTopazStatements): TTopazStatements; overload;

implementation

function SafeClone(AExpr: TTopazExpression): TTopazExpression;
begin
  if Assigned(AExpr) then Result := AExpr.Clone
  else Result := nil;
end;

function SafeClone(AStmt: TTopazStatement): TTopazStatement;
begin
  if Assigned(AStmt) then Result := AStmt.Clone
  else Result := nil;
end;

function SafeClone(AExprs: TTopazExpressions): TTopazExpressions;
var
  i: SizeInt;
begin
  if Assigned(AExprs) then begin
    Result := TTopazExpressions.Create;
    for i := 0 to AExprs.Count-1 do
      Result.Add(AExprs[i].Clone);
  end else Result := nil;
end;

function SafeClone(AStmts: TTopazStatements): TTopazStatements;
var
  i: SizeInt;
begin
  if Assigned(AStmts) then begin
    Result := TTopazStatements.Create;
    for i := 0 to AStmts.Count-1 do
      Result.Add(AStmts[i].Clone);
  end else Result := nil;
end;

{ TTopazAbstractElement }

procedure TTopazAbstractElement.CloneBasics(AElement: TTopazAbstractElement);
begin
  if not Assigned(AElement) then exit;

  AElement.HintDirectives := HintDirectives;
  AElement.HintDirectivesKinds := HintDirectivesKinds;

  AElement.FIsLocal := FIsLocal;
  AElement.FIsStatic := FIsStatic;
  AElement.FAttributes := SafeClone(FAttributes);
end;

constructor TTopazAbstractElement.Create;
begin
  FStartPos := TTopazSourcePosition.Empty;
  FEndPos := TTopazSourcePosition.Empty;

  HintDirectives := DefTopazHintDirectives;
  HintDirectivesKinds := [];

  FIsLocal := false;
  FIsStatic := false;
  FAttributes := nil;
  FDoc := '';
  FBreakpoint := False;
  FClassStack.Reset;
end;

destructor TTopazAbstractElement.Destroy;
begin
  if Assigned(FAttributes) then FAttributes.Free;
  FDoc := '';

  inherited Destroy;
end;

procedure TTopazAbstractElement.SetPos(const AStart, AEnd: TTopazSourcePosition);
begin
  FStartPos := AStart;
  FEndPos := AEnd;
end;

{ TTopazStatement }

procedure TTopazStatement.CloneBasics(AStmt: TTopazStatement);
begin
  inherited CloneBasics(AStmt);
end;

constructor TTopazStatement.Create;
begin
  inherited Create;

  FOfClass := false;
end;

procedure TTopazStatement.Accept(AVisitor: TTopazVisitor; const AThread: TThread
  );
begin
  AVisitor.Visit(self, FKind, AThread);
end;

function TTopazStatement.Clone: TTopazStatement;
begin
  Result := TTopazStatement.Create{%H-};
  CloneBasics(Result);
end;

{ TTopazExpression }

procedure TTopazExpression.CloneBasics(AExpr: TTopazExpression);
begin
  inherited CloneBasics(AExpr);

  AExpr.FDepth := FDepth;
  AExpr.FKind := FKind;
end;

constructor TTopazExpression.Create;
begin
  inherited Create;

  FDepth := -1;
  FUnderNilCondition := false;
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
  if Assigned(FDefValue) then fv := FDefValue.Clone else fv := nil;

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

{ TTopazExpressionKindHelper }

function TTopazExpressionKindHelper.EmitsVarRef: Boolean;
begin
  Result := Self in [ekVarConst, ekAssignment];
end;

end.

