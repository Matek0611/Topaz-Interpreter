{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Expression And Statement Base Classes
}

unit Topaz.Parser.Common;

{$mode objfpc}{$H+}
{$modeswitch typehelpers}
{$modeswitch advancedrecords}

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
    skClassDecl, skMetaclassDecl,
    skRecordDecl, skUnionDecl,
    skArrayDecl, skSetDecl, skEnumDecl,
    skIf, skForSimple, skForComplex, skForeach, skWhile, skRepeat, skWith, skCase,
    skTryFinally, skTryExcept,
    skBreak, skContinue, skExit, skStop,
    skBlock, skAsm, skPack, skUse, skProtected,
    skNative, skKernel
  );

  { TTopazElementAttributeElement }

  TTopazElementAttributeElement = packed record
  public
    Name: TTopazSourceString;
    Value: Pointer;
  public
    constructor Create(AName: TTopazSourceString; AValue: Pointer = nil);
  end;

  TTopazElementAttributeTarget = (
    eatNone,
    eatVar, eatProperty,
    eatFunction, eatMethod,
    eatClass, eatInterface, eatRecord, eatUnion
  );

  TTopazElementAttributeTargets = set of TTopazElementAttributeTarget;

  { TTopazElementAttribute }

  TTopazElementAttribute = packed record
  public
    ID: UInt64;
    Name: TTopazSourceString;
    Elements: array of TTopazElementAttributeElement;
    Doc: TTopazSourceString;
    Repeatable: Boolean;
    Targets: TTopazElementAttributeTargets;
  public
    constructor Create(AName: TTopazSourceString);
  end;

  TTopazElementAttributeList = array of TTopazElementAttribute;

  TTopazElementNewAttributeResult = (
    afrAdded,
    afrRepeated, afrTarget
  );

  { TTopazElementAttributes }

  TTopazElementAttributes = packed record
  public
    Target: TTopazElementAttributeTarget;
    List: TTopazElementAttributeList;
  public
    constructor Create(ATarget: TTopazElementAttributeTarget);

    function Find(AID: UInt64): TTopazElementAttributeList; overload;
    function Find(AName: TTopazSourceString): TTopazElementAttributeList; overload;
    function Add(AAttribute: TTopazElementAttribute): TTopazElementNewAttributeResult;
    function Clone: TTopazElementAttributes;
    procedure Reset; inline;
  end;

  { TTopazAbstractElement }

  TTopazAbstractElement = class abstract(TInterfacedObject)
  private
    FBreakpoint: Boolean;
  protected
    FEndPos: TTopazSourcePosition;
    FStartPos: TTopazSourcePosition;
    FIsLocal: Boolean;
    FIsStatic: Boolean;
    FAttributes: TTopazElementAttributes;
    FDoc: TTopazSourceString;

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
    property Attributes: TTopazElementAttributes read FAttributes;
    property Doc: TTopazSourceString read FDoc write FDoc;
    property Breakpoint: Boolean read FBreakpoint write FBreakpoint;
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
    ekRef, ekSelf, ekInherited,
    ekClosure,
    ekInlineIf, ekInlineFor,
    ekEnhancedString,
    ekList, ekArraySpread, ekPack
  );

const
  TopazDummyExpressionStatements = [
    ekLiteral,
    ekTypeDecl, ekTypeDeclArray, ekTypeDeclRange,
    ekRef, ekSelf,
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

  { TTopazExpressionKindHelper }

  TTopazExpressionKindHelper = type helper for TTopazExpressionKind
  public
    function EmitsVarRef: Boolean;
  end;

  function SafeClone(AExpr: TTopazExpression): TTopazExpression; overload;
  function SafeClone(AStmt: TTopazStatement): TTopazStatement; overload;
  function SafeClone(AExprs: TTopazExpressions): TTopazExpressions; overload;
  function SafeClone(AStmts: TTopazStatements): TTopazStatements; overload;

implementation

uses Topaz.NativesAPI;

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

{ TTopazElementAttributeElement }

constructor TTopazElementAttributeElement.Create(AName: TTopazSourceString;
  AValue: Pointer);
begin
  Name := TopazUpperCase(AName);
  Value := AValue;
end;

{ TTopazElementAttribute }

constructor TTopazElementAttribute.Create(AName: TTopazSourceString);
begin
  Name := TopazUpperCase(AName);
  ID := TopazHash(Pointer(Name), ByteLength(Name));
  Elements := nil;
  Doc := '';
  Repeatable := false;
  Targets := [Low(TTopazElementAttributeTargets)..High(TTopazElementAttributeTargets)];
end;

{ TTopazElementAttributes }

constructor TTopazElementAttributes.Create(ATarget: TTopazElementAttributeTarget);
begin
  Target := ATarget;
  Reset;
end;

function TTopazElementAttributes.Find(AID: UInt64): TTopazElementAttributeList;
var
  i: SizeInt;
begin
  Result := nil;

  for i := Low(List) to High(List) do
    if List[i].ID = AID then
      Insert(List[i], Result, High(Result));
end;

function TTopazElementAttributes.Find(AName: TTopazSourceString
  ): TTopazElementAttributeList;
begin
  Result := Find(TopazHash(Pointer(TopazUpperCase(AName)), ByteLength(AName)));
end;

function TTopazElementAttributes.Add(AAttribute: TTopazElementAttribute
  ): TTopazElementNewAttributeResult;
var
  i: SizeInt;
  exattr: TTopazElementAttributeList;
begin
  if not (Target in AAttribute.Targets) then
    exit(afrTarget);

  exattr := Find(AAttribute.ID);

  for i := Low(exattr) to High(exattr) do begin
    if not (exattr[i].Repeatable and AAttribute.Repeatable) then
      exit(afrRepeated);
  end;

  Insert(AAttribute, List, High(List));

  Result := afrAdded;
end;

function TTopazElementAttributes.Clone: TTopazElementAttributes;
begin
  Result.Target := Target;
  Result.List := Copy(List, Low(List), Length(List));
end;

procedure TTopazElementAttributes.Reset;
begin
  List := nil;
end;

{ TTopazAbstractElement }

procedure TTopazAbstractElement.CloneBasics(AElement: TTopazAbstractElement);
begin
  if not Assigned(AElement) then exit;

  AElement.HintDirectives := HintDirectives;
  AElement.HintDirectivesKinds := HintDirectivesKinds;

  AElement.FIsLocal := FIsLocal;
  AElement.FIsStatic := FIsStatic;
  AElement.FAttributes := FAttributes.Clone;
end;

constructor TTopazAbstractElement.Create;
begin
  FStartPos := TTopazSourcePosition.Empty;
  FEndPos := TTopazSourcePosition.Empty;

  HintDirectives := DefTopazHintDirectives;
  HintDirectivesKinds := [];

  FIsLocal := false;
  FIsStatic := false;
  FAttributes := TTopazElementAttributes.Create(eatNone);
  FDoc := '';
  FBreakpoint := False;
end;

destructor TTopazAbstractElement.Destroy;
begin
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

{ TTopazExpressionKindHelper }

function TTopazExpressionKindHelper.EmitsVarRef: Boolean;
begin
  Result := Self in [ekVarConst, ekAssignment];
end;

end.

