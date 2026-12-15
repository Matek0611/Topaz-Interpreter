{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Code Analyzer
}

unit Topaz.CodeAnalyzer;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, fgl, syncobjs,
  Topaz.FastContainers, Topaz.SourceUtils, Topaz.NativesAPI,
  Topaz.Parser.Common, Topaz.Parser.Expressions, Topaz.Parser.Statements;

type

  { TTopazDocNodePosition }

  TTopazDocNodePosition = bitpacked record
  public
    X, Y: SizeInt;
  public
    constructor Create(AX, AY: SizeInt);

    class function Empty: TTopazDocNodePosition; static; inline;

    function IsEmpty: Boolean;
    function Length: Double;

    class operator :=(APos: TTopazDocNodePosition): TPoint;
    class operator =(A, B: TTopazDocNodePosition): Boolean;
    class operator <>(A, B: TTopazDocNodePosition): Boolean;
    class operator <(A, B: TTopazDocNodePosition): Boolean;
    class operator >(A, B: TTopazDocNodePosition): Boolean;

    property Line: SizeInt read Y write Y;
    property Column: SizeInt read X write X;
  end;

  TTopazDocNodeType = (
      tdnAny,
      tdnContext, tdnModule, tdnNamespace,
      tdnVarConst,
      tdnFunction, tdnProcedure, tdnOperator, tdnGeneric,
      tdnExtension,
      tdnInbuiltType,
      tdnTypeAlias, tdnTypeRange, tdnTypeArray, tdnTypeClass,
      tdnRecord, tdnUnion,
      tdnUnknownType
    );

  { TTopazDocNode }

  TTopazDocNode = packed class
  private
    FDocComment: TTopazSourceString;
    FEndPosition: TTopazDocNodePosition;
    FFileName: TTopazSourceString;
    FKind: TTopazDocNodeType;
    FStartPosition: TTopazDocNodePosition;
  public
    constructor Create(const ADocComment, AFileName: TTopazSourceString); virtual;

    function AsHTMLHint: TTopazSourceString; virtual;
    function IsType: Boolean; inline;
    function IsInside(APosition: TTopazDocNodePosition): Boolean;
    procedure UpdatePosition(APosition: TTopazDocNodePosition); inline;
    function GetMapName: TTopazSourceString; virtual;
    function GetTypeShortName: TTopazSourceString; virtual;

    property DocComment: TTopazSourceString read FDocComment write FDocComment;
    property StartPosition: TTopazDocNodePosition read FStartPosition write FStartPosition;
    property EndPosition: TTopazDocNodePosition read FEndPosition write FEndPosition;
    property FileName: TTopazSourceString read FFileName write FFileName;
    property Kind: TTopazDocNodeType read FKind;
  end;

  TTopazDocNodesMap = class(specialize TTopazClassHashMap<TTopazSourceString, TTopazDocNode, TTopazHashMapStringFunction>);

  { TTopazDocVarConstNode }

  TTopazDocVarConstNode = class(TTopazDocNode)
  private
    FCustomType: TTopazSourceString;
    FFreeTyp: Boolean;
    FIsConst: Boolean;
    FName: TTopazSourceString;
    FTyp: TTopazDocNode;
    FValue: TTopazSourceString;
  public
    constructor Create(const ADocComment, AFileName: TTopazSourceString); override;
    destructor Destroy; override;

    function AsHTMLHint: TTopazSourceString; override;
    function GetMapName: TTopazSourceString; override;

    property Name: TTopazSourceString read FName write FName;
    property IsConst: Boolean read FIsConst write FIsConst;
    property Typ: TTopazDocNode read FTyp write FTyp;
    property FreeTyp: Boolean read FFreeTyp write FFreeTyp;
    property CustomType: TTopazSourceString read FCustomType write FCustomType;
    property Value: TTopazSourceString read FValue write FValue;
  end;

  TTopazDocVarConstNodes = class(specialize TTopazClassHashMap<TTopazSourceString, TTopazDocVarConstNode, TTopazHashMapStringFunction>);

  { TTopazDocInbuiltTypeNode }

  TTopazDocInbuiltTypeNode = class(TTopazDocNode)
  private
    FName: TTopazSourceString;
  public
    constructor Create(const ADocComment, AFileName: TTopazSourceString); override;

    function AsHTMLHint: TTopazSourceString; override;
    function GetMapName: TTopazSourceString; override;
    function GetTypeShortName: TTopazSourceString; override;

    property Name: TTopazSourceString read FName write FName;
  end;

  { TTopazDocContextNode }

  TTopazDocContextNode = class(TTopazDocNode)
  private
    FConstants: TTopazDocVarConstNodes;
    FIgnorePosition: Boolean;
    FTypes: TTopazDocNodesMap;
    FVariables: TTopazDocVarConstNodes;
  public
    constructor Create(const ADocComment, AFileName: TTopazSourceString); override;
    destructor Destroy; override;

    function FindNode(ASymbol: TTopazSourceString; ASymbolPos: TTopazDocNodePosition): TTopazDocNode;

    property IgnorePosition: Boolean read FIgnorePosition write FIgnorePosition;

    procedure AddVariable(AVar: TTopazDocVarConstNode); inline;
    procedure AddConst(AConst: TTopazDocVarConstNode); inline;
    procedure AddType(ATyp: TTopazDocNode); inline;

    property Variables: TTopazDocVarConstNodes read FVariables;
    property Constants: TTopazDocVarConstNodes read FConstants;
    property Types: TTopazDocNodesMap read FTypes;
  end;

  TTopazDocContextNodes = class(specialize TTopazObjectList<TTopazDocContextNode>);

  { TTopazDocNamespaceNode }

  TTopazDocNamespaceNode = class(TTopazDocNode)
  private
    FFreeNext: Boolean;
    FName: TTopazSourceString;
    FNext: TTopazDocNamespaceNode;
  public
    constructor Create(const ADocComment, AFileName: TTopazSourceString); override;
    destructor Destroy; override;

    property Name: TTopazSourceString read FName write FName;
    property Next: TTopazDocNamespaceNode read FNext write FNext;
    property FreeNext: Boolean read FFreeNext write FFreeNext;
  end;

  TTopazDocNamespaceNodes = class(specialize TTopazClassHashMap<TTopazSourceString, TTopazDocNamespaceNode, TTopazHashMapStringFunction>);

  { TTopazDocModuleNode }

  TTopazDocModuleNode = class(TTopazDocNode)
  private
    FContexts: TTopazDocContextNodes;
    FLastUpdated: TDateTime;
    FNamespaces: TTopazDocNamespaceNodes;
    FUpdating: Boolean;
    FCS: TCriticalSection;

    procedure SetUpdating(AValue: Boolean);
  public
    constructor Create(const ADocComment, AFileName: TTopazSourceString); override;
    destructor Destroy; override;

    procedure Reset; inline;

    function FindNode(ASymbol: TTopazSourceString; ASymbolPos: TTopazDocNodePosition): TTopazDocNode;
    function FirstMutableContext: TTopazDocContextNode;

    property Updating: Boolean read FUpdating write SetUpdating;
    property LastUpdated: TDateTime read FLastUpdated;
    property Contexts: TTopazDocContextNodes read FContexts;
    property Namespaces: TTopazDocNamespaceNodes read FNamespaces;
  end;

  TTopazDocModulesMap = class(specialize TTopazClassHashMap<TTopazSourceString, TTopazDocModuleNode, TTopazHashMapStringFunction>);

  TTopazDocCodeAnalyzer = class;

  { TTopazDocThread }

  TTopazDocThread = class(TThread)
  private
    FAnalyzer: TTopazDocCodeAnalyzer;
    FFileName: TTopazSourceString;
    FSourceCode: TTopazSourceString;
    FDelete: Boolean;
  protected
    procedure AnalyzeStatement(const AStmt: TTopazStatement;
      var AModule: TTopazDocModuleNode; AContext: TTopazDocContextNode);
  public
    constructor CreateFromFile(const AAnalyzer: TTopazDocCodeAnalyzer; AFileName, ASourceCode: TTopazSourceString);
    constructor CreateFromSourceCode(const AAnalyzer: TTopazDocCodeAnalyzer; ASourceCode: TTopazSourceString);
    destructor Destroy; override;

    procedure Execute; override;
  end;

  TTopazDocThreads = class(TThreadList);

  { TTopazDocCodeAnalyzer }

  TTopazDocCodeAnalyzer = class
  private
    FCorePath: TTopazSourceString;
    FMap: TTopazDocModulesMap;
    FThreads: TTopazDocThreads;
    FCS: TCriticalSection;
  public
    constructor Create;
    destructor Destroy; override;

    procedure Reset; inline;

    procedure AnalyzeDefaults;
    procedure AnalyzeFile(AFileName: TTopazSourceString);
    procedure AnalyzeSourceCode(ASourceCode: TTopazSourceString);

    function FindNode(ASymbol: TTopazSourceString; ASymbolPos: TTopazDocNodePosition;
      AFileName: TTopazSourceString): TTopazDocNode;
    function GetHTMLHint(ASymbol: TTopazSourceString; ASymbolPos: TTopazDocNodePosition;
      AFileName: TTopazSourceString): TTopazSourceString;
    function GetUpdatingModulesCount: SizeInt;

    property Modules: TTopazDocModulesMap read FMap;
    property CorePath: TTopazSourceString read FCorePath write FCorePath;
  end;

var
  DOC_BUILDIN_TYPE: TTopazSourceString = 'build-in type';

const
  DOC_SEPARATOR = '<br/>' + LineEnding + '<hr/>' + LineEnding;

  function DocKeyWord(AWord: TTopazSourceString): TTopazSourceString; inline;
  function DocCode(ACode: TTopazSourceString): TTopazSourceString; inline;
  function DocExtraComment(AComment: TTopazSourceString): TTopazSourceString; inline;
  function DocItalic(ACode: TTopazSourceString): TTopazSourceString; inline;
  function DocUnderline(ACode: TTopazSourceString): TTopazSourceString; inline;

implementation

function DocKeyWord(AWord: TTopazSourceString): TTopazSourceString;
begin
  Result := '<b>' + AWord + '</b>';
end;

function DocCode(ACode: TTopazSourceString): TTopazSourceString;
begin
  Result := '<code>' + ACode + '</code>';
end;

function DocExtraComment(AComment: TTopazSourceString): TTopazSourceString;
begin
  Result := '';

  if AComment = '' then exit;

  Result := DOC_SEPARATOR + AComment;
end;

function DocItalic(ACode: TTopazSourceString): TTopazSourceString;
begin
  Result := '<i>' + ACode + '</i>';
end;

function DocUnderline(ACode: TTopazSourceString): TTopazSourceString;
begin
  Result := '<u>' + ACode + '</u>';
end;

{ TTopazDocNodePosition }

constructor TTopazDocNodePosition.Create(AX, AY: SizeInt);
begin
  X := AX;
  Y := AY;
end;

class function TTopazDocNodePosition.Empty: TTopazDocNodePosition;
begin
  Result.X := -1;
  Result.Y := -1;
end;

function TTopazDocNodePosition.IsEmpty: Boolean;
begin
  Result := (Self.X = -1) or (Self.Y = -1);
end;

function TTopazDocNodePosition.Length: Double;
begin
  Result := Sqrt(X * X + Y * Y);
end;

class operator TTopazDocNodePosition.:=(APos: TTopazDocNodePosition): TPoint;
begin
  Result := TPoint.Create(APos.X, APos.Y);
end;

class operator TTopazDocNodePosition.=(A, B: TTopazDocNodePosition): Boolean;
begin
  Result := (A.X = B.X) and (A.Y = B.Y);
end;

class operator TTopazDocNodePosition.<>(A, B: TTopazDocNodePosition): Boolean;
begin
  Result := (A.X <> B.X) or (A.Y <> B.Y);
end;

class operator TTopazDocNodePosition.<(A, B: TTopazDocNodePosition): Boolean;
begin
  Result := (A.X < B.X) or ((A.X = B.X) and (A.Y < B.Y));
end;

class operator TTopazDocNodePosition.>(A, B: TTopazDocNodePosition): Boolean;
begin
  Result := (A.X > B.X) or ((A.X = B.X) and (A.Y > B.Y));
end;

{ TTopazDocNode }

constructor TTopazDocNode.Create(const ADocComment,
  AFileName: TTopazSourceString);
begin
  inherited Create;

  FKind := tdnAny;

  FDocComment := ADocComment;
  FFileName := AFileName;

  FStartPosition := TTopazDocNodePosition.Empty;
  FEndPosition := TTopazDocNodePosition.Empty;
end;

function TTopazDocNode.AsHTMLHint: TTopazSourceString;
begin
  Result := FDocComment;
end;

function TTopazDocNode.IsType: Boolean;
begin
  Result := FKind in [tdnInbuiltType..tdnUnknownType];
end;

function TTopazDocNode.IsInside(APosition: TTopazDocNodePosition): Boolean;
begin
  Result := not APosition.IsEmpty;

  if not Result or (APosition.Y < FStartPosition.Y) or (APosition.Y > FEndPosition.Y) then exit;

  if (APosition.Y = FStartPosition.Y) and (FStartPosition.Y = FEndPosition.Y) then
    Result := (APosition.X >= FStartPosition.X) and (APosition.X <= FEndPosition.X)
  else if APosition.Y = FStartPosition.Y then
    Result := APosition.X >= FStartPosition.X
  else if APosition.Y = FEndPosition.Y then
    Result := APosition.X <= FEndPosition.X
  else Result := true;
end;

procedure TTopazDocNode.UpdatePosition(APosition: TTopazDocNodePosition);
begin
  if APosition.IsEmpty then exit;

  if (FStartPosition.Y < 0) or (FStartPosition.Y > APosition.Y) then
    FStartPosition.Y := APosition.Y;

  if (FStartPosition.X < 0) or (FStartPosition.X > APosition.X) then
    FStartPosition.Y := APosition.Y;

  if FEndPosition.IsEmpty then begin
    FEndPosition := FStartPosition;
    exit;
  end;

  if (FEndPosition.Y < 0) or (FEndPosition.Y < APosition.Y) then
    FEndPosition.Y := APosition.Y;

  if (FEndPosition.X < 0) or (FEndPosition.X < APosition.X) then
    FEndPosition.Y := APosition.Y;
end;

function TTopazDocNode.GetMapName: TTopazSourceString;
begin
  Result := '';
end;

function TTopazDocNode.GetTypeShortName: TTopazSourceString;
begin
  Result := '';
end;

{ TTopazDocVarConstNode }

constructor TTopazDocVarConstNode.Create(const ADocComment,
  AFileName: TTopazSourceString);
begin
  inherited Create(ADocComment, AFileName);

  FName := '';
  FIsConst := false;
  FTyp := nil;
  FFreeTyp := false;
  FCustomType := '';
  FValue := '';
end;

destructor TTopazDocVarConstNode.Destroy;
begin
  if FFreeTyp and Assigned(FTyp) then
    FTyp.Free;

  inherited Destroy;
end;

function TTopazDocVarConstNode.AsHTMLHint: TTopazSourceString;
var
  pom: TTopazSourceString;
begin
  Result := inherited AsHTMLHint;

  if not Assigned(FTyp) then exit;

  Result := DocKeyWord(IfThen(FIsConst, 'const', 'var')) + ' ' + FName;

  if FCustomType <> '' then
    Result += ': ' + DocItalic(FCustomType)
  else if Assigned(FTyp) then begin
    pom := FTyp.GetTypeShortName;
    if pom <> '' then
      Result += ': ' + DocItalic(pom);
  end;

  if FValue <> '' then
    Result += ' := ' + UnicodeStringReplace(UnicodeStringReplace(FValue, '<', '&lt;', [rfReplaceAll]), '>', '&gt;', [rfReplaceAll]);

  Result := DocCode(Result) + DocExtraComment(DocComment);
end;

function TTopazDocVarConstNode.GetMapName: TTopazSourceString;
begin
  Result := TopazUpperCase(Name);
end;

{ TTopazDocInbuiltTypeNode }

constructor TTopazDocInbuiltTypeNode.Create(const ADocComment,
  AFileName: TTopazSourceString);
begin
  inherited Create(ADocComment, AFileName);

  FKind := tdnInbuiltType;

  FName := '';
end;

function TTopazDocInbuiltTypeNode.AsHTMLHint: TTopazSourceString;
begin
  Result := DocCode(DocKeyWord(DOC_BUILDIN_TYPE) + ' ' + FName) + DocExtraComment(DocComment);
end;

function TTopazDocInbuiltTypeNode.GetMapName: TTopazSourceString;
begin
  Result := TopazUpperCase(FName);
end;

function TTopazDocInbuiltTypeNode.GetTypeShortName: TTopazSourceString;
begin
  Result := FName;
end;

{ TTopazDocContextNode }

constructor TTopazDocContextNode.Create(const ADocComment,
  AFileName: TTopazSourceString);
begin
  inherited Create(ADocComment, AFileName);

  FKind := tdnContext;
  FIgnorePosition := false;

  FVariables := TTopazDocVarConstNodes.Create;
  FConstants := TTopazDocVarConstNodes.Create;
  FTypes := TTopazDocNodesMap.Create;
end;

destructor TTopazDocContextNode.Destroy;
begin
  FVariables.Free;
  FConstants.Free;
  FTypes.Free;

  inherited Destroy;
end;

function TTopazDocContextNode.FindNode(ASymbol: TTopazSourceString;
  ASymbolPos: TTopazDocNodePosition): TTopazDocNode;
var
  vcnode: TTopazDocVarConstNode;
begin
  Result := nil;

  if not FIgnorePosition and not IsInside(ASymbolPos) then exit;

  if FTypes.FindOnly(ASymbol, Result) then
    exit;

  if FConstants.FindOnly(ASymbol, vcnode) or FVariables.FindOnly(ASymbol, vcnode) then
    exit(vcnode);
end;

procedure TTopazDocContextNode.AddVariable(AVar: TTopazDocVarConstNode);
begin
  FVariables[AVar.GetMapName] := AVar;

  UpdatePosition(AVar.StartPosition);
  UpdatePosition(AVar.EndPosition);
end;

procedure TTopazDocContextNode.AddConst(AConst: TTopazDocVarConstNode);
begin
  FConstants[AConst.GetMapName] := AConst;

  UpdatePosition(AConst.StartPosition);
  UpdatePosition(AConst.EndPosition);
end;

procedure TTopazDocContextNode.AddType(ATyp: TTopazDocNode);
begin
  FTypes[ATyp.GetMapName] := ATyp;

  UpdatePosition(ATyp.StartPosition);
  UpdatePosition(ATyp.EndPosition);
end;

{ TTopazDocNamespaceNode }

constructor TTopazDocNamespaceNode.Create(const ADocComment,
  AFileName: TTopazSourceString);
begin
  inherited Create(ADocComment, AFileName);

  FKind := tdnNamespace;

  FName := '';
  FNext := nil;
  FFreeNext := true;
end;

destructor TTopazDocNamespaceNode.Destroy;
begin
  if FFreeNext and Assigned(FNext) then
    FNext.Free;

  inherited Destroy;
end;

{ TTopazDocModuleNode }

procedure TTopazDocModuleNode.SetUpdating(AValue: Boolean);
begin
  FCS.Enter;
  try
    if FUpdating = AValue then exit;

    if not AValue then
      FLastUpdated := Now;

    FUpdating := AValue;

  finally
    FCS.Leave;
  end;
end;

constructor TTopazDocModuleNode.Create(const ADocComment,
  AFileName: TTopazSourceString);
begin
  inherited Create(ADocComment, AFileName);

  FKind := tdnModule;
  FUpdating := false;
  FLastUpdated := Now;

  FCS := TCriticalSection.Create;

  FContexts := TTopazDocContextNodes.Create;
  FNamespaces := TTopazDocNamespaceNodes.Create;

  Reset;
end;

destructor TTopazDocModuleNode.Destroy;
begin
  FCS.Free;
  FContexts.Free;
  FNamespaces.Free;

  inherited Destroy;
end;

procedure TTopazDocModuleNode.Reset;
begin
  FContexts.Clear;
  FContexts.Add(TTopazDocContextNode.Create('', FileName)); // native context
  FContexts[0].IgnorePosition := true;
  FContexts.Add(TTopazDocContextNode.Create('', FileName)); // global context
end;

function TTopazDocModuleNode.FindNode(ASymbol: TTopazSourceString;
  ASymbolPos: TTopazDocNodePosition): TTopazDocNode;
var
  i: SizeInt;
begin
  Result := nil;

  ASymbol := TopazUpperCase(ASymbol);

  for i := 0 to FContexts.Count-1 do begin
    Result := FContexts[i].FindNode(ASymbol, ASymbolPos);

    if Assigned(Result) then exit;
  end;
end;

function TTopazDocModuleNode.FirstMutableContext: TTopazDocContextNode;
var
  i: SizeInt;
begin
  Result := nil;

  for i := 0 to FContexts.Count-1 do
    if not FContexts[i].IgnorePosition then
      exit(FContexts[i]);
end;

{ TTopazDocThread }

procedure InterpreterDummyOutput(const AData: UnicodeString;
  const ALn: Boolean);
begin
  //
end;

procedure InterpreterDummyInput(constref AData: Pointer;
  const AKind: TTopazObjectKind; const ALn: Boolean);
begin
  //
end;

procedure InterpreterDummyError(const AData: UnicodeString;
  const ALn: Boolean);
begin
  //
end;

procedure InterpreterDummyHint(const AKind: TTopazHintDirectiveKind;
  const AName, AMsg: UnicodeString);
begin
  //
end;

procedure TTopazDocThread.AnalyzeStatement(const AStmt: TTopazStatement;
  var AModule: TTopazDocModuleNode; AContext: TTopazDocContextNode);

  procedure SetNodeStmtPosition(ANode: TTopazDocNode); inline;
  begin
    ANode.StartPosition := TTopazDocNodePosition.Create(AStmt.StartPos.Column-1, AStmt.StartPos.Line-1);
    ANode.EndPosition := TTopazDocNodePosition.Create(AStmt.EndPos.Column-1, AStmt.EndPos.Line-1);
  end;

  procedure StatementsProc;
  var
    s: TTopazBlockStatement absolute AStmt;
    i: SizeInt;
    pctx: TTopazDocContextNode;
  begin
    if s.Kind <> skPack then begin
      FAnalyzer.FCS.Enter;
      try
        pctx := TTopazDocContextNode.Create(s.Doc, AModule.FileName);
        AModule.Contexts.Add(pctx);
      finally
        FAnalyzer.FCS.Leave;
      end;
    end else pctx := AContext;

    for i := 0 to s.Statements.Count-1 do
      AnalyzeStatement(s.Statements[i], AModule, pctx);
  end;

  procedure VarConstDeclProc; //inline;
  var
    s: TTopazVarConstDeclStatement absolute AStmt;
    styp: TTopazSourceString = '';
    vcnode: TTopazDocVarConstNode;
    node: TTopazDocNode = nil;
  begin
    vcnode := TTopazDocVarConstNode.Create(s.Doc, AModule.FileName);
    vcnode.Name := s.Name.Term;
    vcnode.IsConst := s.IsConst;

    if Assigned(s.Expression) then
      vcnode.Value := s.Expression.AsString();

    if Assigned(s.Typ) then begin
      styp := s.Typ.AsString();

      if styp <> '' then begin
        if s.Typ.Kind = ekTypeDecl then
          node := FAnalyzer.FindNode(styp, TTopazDocNodePosition.Create(s.StartPos.Column, s.StartPos.Line), AModule.FileName);

        if Assigned(node) then
          vcnode.Typ := node
        else
          vcnode.CustomType := styp;
      end;
    end;

    SetNodeStmtPosition(vcnode);

    if vcnode.IsConst then
      AContext.AddConst(vcnode)
    else
      AContext.AddVariable(vcnode);
  end;

begin
  if not Assigned(AStmt) or not Assigned(AModule) or not Assigned(AContext) then exit;

  //case AStmt.Kind of
  //  skPack, skBlock, skProtected: StatementsProc;
  //  skVarConstDecl: VarConstDeclProc;
  //end;

  AContext.UpdatePosition(TTopazDocNodePosition.Create(AStmt.StartPos.Column-1, AStmt.StartPos.Line-1));
  AContext.UpdatePosition(TTopazDocNodePosition.Create(AStmt.EndPos.Column-1, AStmt.EndPos.Line-1));
end;

constructor TTopazDocThread.CreateFromFile(
  const AAnalyzer: TTopazDocCodeAnalyzer; AFileName,
  ASourceCode: TTopazSourceString);
begin
  FDelete := true;
  FAnalyzer := AAnalyzer;
  FSourceCode := ASourceCode;
  FFileName := AFileName;

  inherited Create(false);

  FAnalyzer.FThreads.Add(self);
end;

constructor TTopazDocThread.CreateFromSourceCode(
  const AAnalyzer: TTopazDocCodeAnalyzer; ASourceCode: TTopazSourceString);
begin
  FDelete := true;
  FAnalyzer := AAnalyzer;
  FSourceCode := ASourceCode;
  FFileName := '';

  inherited Create(false);

  FAnalyzer.FThreads.Add(self);
end;

destructor TTopazDocThread.Destroy;
begin
  if FDelete then
    FAnalyzer.FThreads.Remove(self);

  inherited Destroy;
end;

procedure TTopazDocThread.Execute;
var
  modul: TTopazDocModuleNode = nil;
  //parser: TTopazParser;
  stmts: TTopazStatements;
  i: SizeInt;
  //itp: TTopazInterpreter;
begin
  while FAnalyzer.GetUpdatingModulesCount >= TThread.ProcessorCount * 2 do begin
    Sleep(1000);

    if Terminated or Suspended then
      exit;
  end;

  try
    if FAnalyzer.FMap.FindOnly(FFileName, modul) then begin
      if modul.Updating then
        exit;

      FAnalyzer.FCS.Enter;
      try
        modul.Reset;
      finally
        FAnalyzer.FCS.Leave;
      end;
    end else begin
      FAnalyzer.FCS.Enter;
      try
        modul := TTopazDocModuleNode.Create('', FFileName);
        FAnalyzer.FMap[FFileName] := modul;
      finally
        FAnalyzer.FCS.Leave;
      end;
    end;

    modul.Updating := true;

    //parser := TTopazParser.Create;
    //try
    //  itp := TTopazInterpreter.Create;
    //  try
    //    itp.OnCustomStdErr := @InterpreterDummyError;
    //    itp.OnCustomStdIn := @InterpreterDummyInput;
    //    itp.OnCustomStdOut := @InterpreterDummyOutput;
    //    itp.OnCustomHintReport := @InterpreterDummyHint;
    //    itp.CorePath := FAnalyzer.CorePath;
    //
    //    parser.Interpreter := itp; // dummy
    //    parser.Parse(FFileName, FSourceCode, stmts);
    //  finally
    //    itp.Free;
    //  end;
    //
    //  for i := 0 to stmts.Count-1 do
    //    AnalyzeStatement(stmts[i], modul, modul.FirstMutableContext);
    //finally
    //  stmts.Free;
    //  parser.Free;
    //
    //  modul.Updating := false;
    //end;
  except
    FAnalyzer.FCS.Enter;
    try
      modul.Reset;
    finally
      FAnalyzer.FCS.Leave;
    end;

    modul.Updating := false;

    Suspended := true;
    Terminate;
  end;
end;

{ TTopazDocCodeAnalyzer }

constructor TTopazDocCodeAnalyzer.Create;
begin
  inherited Create;

  FCS := TCriticalSection.Create;

  FMap := TTopazDocModulesMap.Create;
  FThreads := TTopazDocThreads.Create;

  FCorePath := TOPAZ_DEFAULT_PACKAGES_PATH;

  Reset;
end;

destructor TTopazDocCodeAnalyzer.Destroy;
var
  i: SizeInt;
  lst: TList;
begin
  FCS.Enter;
  try
    lst := FThreads.LockList;

    for i := 0 to lst.Count-1 do begin
      //TTopazDocThread(lst[i]).FDelete := false;
      //TTopazDocThread(lst[i]).Terminate;
      //TTopazDocThread(lst[i]).Free;
    end;

    FThreads.UnlockList;
  finally
    FCS.Leave;
  end;

  FThreads.Free;

  FCS.Free;
  FMap.Free;

  inherited Destroy;
end;

procedure TTopazDocCodeAnalyzer.Reset;
begin
  FThreads.Clear;
  FMap.Clear;

  FMap['SYSTEM'] := TTopazDocModuleNode.Create('', 'SYSTEM');
  AnalyzeDefaults;
end;

procedure TTopazDocCodeAnalyzer.AnalyzeDefaults;
var
  modul: TTopazDocModuleNode;
  ctx: TTopazDocContextNode;
  bityp: TTopazDocInbuiltTypeNode;
  vnode: TTopazDocVarConstNode;

  procedure AddInbuiltType(AName: TTopazSourceString; AComment: TTopazSourceString = ''); inline;
  begin
    bityp := TTopazDocInbuiltTypeNode.Create('', 'SYSTEM');
    bityp.Name := AName;
    bityp.DocComment := AComment;
    ctx.AddType(bityp);
  end;

begin
  FCS.Enter;
  try
    modul := FMap['SYSTEM'];
    modul.Reset;

    ctx := modul.Contexts[0];
    ctx.IgnorePosition := true;

    AddInbuiltType('Pointer');
    AddInbuiltType('TinyNatural', '0 .. 255');
    AddInbuiltType('TinyInteger', '-128 .. 127');
    AddInbuiltType('SmallInteger', '-32768 .. 32767');
    AddInbuiltType('SmallNatural', '0 .. 65535');
    AddInbuiltType('Integer', '-2147483648 .. 2147483647');
    AddInbuiltType('Natural', '0 .. 4294967295');
    AddInbuiltType('LongInteger', '-2<sup>63</sup> .. 2<sup>63</sup>-1');
    AddInbuiltType('LongNatural', '0 .. 2<sup>64</sup>-1');
    AddInbuiltType('Single', '1.5E-45 .. 3.4E38');
    AddInbuiltType('Double', '5.0E-324 .. 1.7E308');
    AddInbuiltType('Currency', '-922337203685477.5808 .. 922337203685477.5807');
    AddInbuiltType('Boolean', 'true, false');
    AddInbuiltType('Char', '#0 .. #255');
    AddInbuiltType('WideChar', '#0 .. #65535');
    AddInbuiltType('AnsiString', '');
    AddInbuiltType('WideString', '');
    AddInbuiltType('RawByteString', '');
    AddInbuiltType('UnicodeString', '');
    AddInbuiltType('CString', '');
    AddInbuiltType('CWideString', '');
    AddInbuiltType('Auto', '');
    AddInbuiltType('Delegate', '');
    AddInbuiltType('Object', '');
    AddInbuiltType('Exception', '');
    AddInbuiltType('Attribute', '');
    AddInbuiltType('TClass', '');
    AddInbuiltType('System', '');
    AddInbuiltType('TTypeInfo', '');

    vnode := TTopazDocVarConstNode.Create('', 'System');
    vnode.Name := 'Self';
    vnode.IsConst := true;
    vnode.StartPosition := TTopazDocNodePosition.Create(0, 0);
    vnode.EndPosition := vnode.StartPosition;
    vnode.Typ := ctx.FindNode('AUTO', vnode.StartPosition);
    ctx.AddConst(vnode);
  finally
    FCS.Leave;
  end;
end;

procedure TTopazDocCodeAnalyzer.AnalyzeFile(AFileName: TTopazSourceString);
var
  ss: TStringStream;
  modul: TTopazDocModuleNode = nil;
begin
  if not FileExists(AFileName) or (FMap.FindOnly(AFileName, modul) and modul.Updating) then exit;

  ss := TStringStream.Create;
  try
    try
      ss.LoadFromFile(AFileName{%H-});
    except
      exit;
    end;

    TTopazDocThread.CreateFromFile(self, TopazUpperCase(AFileName), ss.UnicodeDataString);
  finally
    ss.Free;
  end;
end;

procedure TTopazDocCodeAnalyzer.AnalyzeSourceCode(
  ASourceCode: TTopazSourceString);
var
  modul: TTopazDocModuleNode;
begin
  if FMap.FindOnly('', modul) and modul.Updating then exit;

  TTopazDocThread.CreateFromSourceCode(self, ASourceCode);
end;

function TTopazDocCodeAnalyzer.FindNode(ASymbol: TTopazSourceString;
  ASymbolPos: TTopazDocNodePosition; AFileName: TTopazSourceString
  ): TTopazDocNode;
var
  modul: TTopazDocModuleNode;
begin
  Result := nil;

  if FMap.FindOnly('SYSTEM', modul) then begin
    Result := modul.FindNode(ASymbol, ASymbolPos);
    if Assigned(Result) then exit;
  end;

  if not FMap.FindOnly(TopazUpperCase(AFileName), modul) then exit;

  Result := modul.FindNode(ASymbol, ASymbolPos);
end;

function TTopazDocCodeAnalyzer.GetHTMLHint(ASymbol: TTopazSourceString;
  ASymbolPos: TTopazDocNodePosition; AFileName: TTopazSourceString
  ): TTopazSourceString;
var
  node: TTopazDocNode;
begin
  Result := '';
  node := FindNode(ASymbol, ASymbolPos, AFileName);

  if not Assigned(node) then exit;

  Result := node.AsHTMLHint;
end;

function TTopazDocCodeAnalyzer.GetUpdatingModulesCount: SizeInt;
var
  it: TTopazDocModulesMap.TTopazHashMapIterator;
begin
  Result := 0;

  FCS.Enter;
  try
    it := FMap.First;
    while it.IsPresent do begin
      if it.Node^.Value.Updating then
        Inc(Result);

      it.Next;
    end;
  finally
    FCS.Leave;
  end;
end;

end.

