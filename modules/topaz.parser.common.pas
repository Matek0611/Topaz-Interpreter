{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Expression And Statement Base Classes
}

unit Topaz.Parser.Common;

{$mode objfpc}{$H+}
{$modeswitch typehelpers}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, TypInfo,
  Topaz.SourceUtils, Topaz.FastContainers;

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

operator := (AHintDirective: TTopazHintDirectiveKind): TTopazSourceString;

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
    skBasicTypeDecl, skRecordUnionDecl, skEnumDecl, skAttributeDecl,
    skFeatureDecl, skComponentDecl, skMetaTypeDecl, skExtensionDecl,
    skIf, skForSimple, skForComplex, skForeach, skWhile, skRepeat,
    skWith, skCase,
    skTryFinally, skTryExcept, skRaise,
    skBreak, skContinue, skExit, skStop, skYield,
    skBlock, skAsm, skPack, skUse, skSynchronized,
    skKernel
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
    eatClass, eatInterface, eatRecord, eatUnion, eatComponent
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

  TTopazAttributeExpression = class;
  TTopazAttributeExpressions = class(specialize TTopazObjectList<TTopazAttributeExpression>);

  { TTopazAbstractElement }

  TTopazAbstractElement = class abstract(TInterfacedObject)
  private
    FBreakpoint: Boolean;
  protected
    FEndPos: TTopazSourcePosition;
    FStartPos: TTopazSourcePosition;
    FAttributes: TTopazAttributeExpressions;
    FDoc: TTopazSourceString;

    procedure CloneBasics(AElement: TTopazAbstractElement); virtual;
  public
    constructor Create; virtual;
    destructor Destroy; override;

    procedure SetPos(const AStart, AEnd: TTopazSourcePosition);

    property StartPos: TTopazSourcePosition read FStartPos write FStartPos;
    property EndPos: TTopazSourcePosition read FEndPos write FEndPos;
    property Attributes: TTopazAttributeExpressions read FAttributes write FAttributes;
    property Doc: TTopazSourceString read FDoc write FDoc;
    property Breakpoint: Boolean read FBreakpoint write FBreakpoint;
  end;

  { TTopazStatement }

  TTopazStatement = class(TTopazAbstractElement)
  private
    FIsPublic: Boolean;
    FIsStatic: Boolean;
  protected
    FKind: TTopazStatementKind;

    procedure CloneBasics(AStmt: TTopazStatement); reintroduce;
  public
    constructor Create; override;

    procedure Accept(AVisitor: TTopazVisitor; const AThread: TThread); virtual;
    function AsString: TTopazSourceString; virtual; abstract;
    function Clone: TTopazStatement; virtual;

    property Kind: TTopazStatementKind read FKind;
    property IsPublic: Boolean read FIsPublic write FIsPublic;
    property IsStatic: Boolean read FIsStatic write FIsStatic;
  end;

  ITopazExpressionVisitor = interface;

  TTopazExpressionKind = (
    ekAttributes,
    ekBinary, ekUnary,
    ekLiteral, ekVarConst, ekAssignment, ekComplexAssignment,
    ekTypeDecl, ekTypeDeclArray, ekTypeDeclMap, ekTypeDeclTask, ekTypeDeclRange,
    ekTypeDeclEvent, ekEvent,
    ekCall, ekRetrieve,
    ekRef, ekSelf, ekVia,
    ekInlineIf, ekInlineFor,
    ekEnhancedString,
    ekList, ekMap, ekArraySpread, ekPack, ekNamedParam
  );

const
  TopazDummyExpressionStatements = [
    ekLiteral, ekAttributes,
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

  { TTopazAttributesExpression }

  TTopazAttributeExpression = class(TInterfacedObject)
  private
    FName: TTopazExpression;
    FParams: TTopazExpression;
  public
    constructor Create; reintroduce;
    destructor Destroy; override;

    function Clone: TTopazAttributeExpression;

    property Name: TTopazExpression read FName write FName;
    property Params: TTopazExpression read FParams write FParams;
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
  function SafeClone(AAttrs: TTopazAttributeExpressions): TTopazAttributeExpressions; overload;

implementation

uses Topaz.NativesAPI;

operator := (AHintDirective: TTopazHintDirectiveKind): TTopazSourceString;
begin
  Result := TTopazSourceString(GetEnumName(TypeInfo(TTopazHintDirectiveKind), Ord(AHintDirective)));
  Result := Copy(Result, 3, Length(Result));
end;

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

function SafeClone(AAttrs: TTopazAttributeExpressions
  ): TTopazAttributeExpressions;
var
  i: SizeInt;
begin
  if Assigned(AAttrs) then begin
    Result := TTopazAttributeExpressions.Create;
    for i := 0 to AAttrs.Count-1 do
      Result.Add(AAttrs[i].Clone);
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

  AElement.FAttributes := SafeClone(FAttributes);
  AElement.FStartPos := FStartPos;
  AElement.FEndPos := FEndPos;
end;

constructor TTopazAbstractElement.Create;
begin
  inherited Create;

  FStartPos := TTopazSourcePosition.Empty;
  FEndPos := TTopazSourcePosition.Empty;

  FAttributes := nil;
  FDoc := '';
  FBreakpoint := False;
end;

destructor TTopazAbstractElement.Destroy;
begin
  FDoc := '';

  if Assigned(FAttributes) then
    FAttributes.Free;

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

  AStmt.FIsPublic := FIsPublic;
  AStmt.FIsStatic := FIsStatic;
end;

constructor TTopazStatement.Create;
begin
  inherited Create;

  FIsPublic := True;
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

{ TTopazAttributeExpression }

constructor TTopazAttributeExpression.Create;
begin
  inherited Create;

  FName := nil;
  FParams := nil;
end;

destructor TTopazAttributeExpression.Destroy;
begin
  if Assigned(FParams) then
    FParams.Free;

  if Assigned(FName) then
    FName.Free;

  inherited Destroy;
end;

function TTopazAttributeExpression.Clone: TTopazAttributeExpression;
begin
  Result := TTopazAttributeExpression.Create;
  Result.FName := SafeClone(FName);
  Result.FParams := SafeClone(FParams);
end;

{ TTopazExpressionKindHelper }

function TTopazExpressionKindHelper.EmitsVarRef: Boolean;
begin
  Result := Self in [ekVarConst, ekAssignment];
end;

end.
