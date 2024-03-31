{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Code Analyzer
}

unit Topaz.CodeAnalyzer;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, fgl, syncobjs,
  Topaz.Interpreter, Topaz.FastContainers, Topaz.SourceUtils,
  Topaz.Parser.Common;

type

  { TTopazDocNodePosition }

  TTopazDocNodePosition = bitpacked record
  public
    X, Y: Integer;
  public
    constructor Create(AX, AY: Integer);

    class function Empty: TTopazDocNodePosition; static; inline;

    function IsEmpty: Boolean;
    function Length: Double;

    class operator :=(APos: TTopazDocNodePosition): TPoint;
    class operator =(A, B: TTopazDocNodePosition): Boolean;
    class operator <>(A, B: TTopazDocNodePosition): Boolean;
    class operator <(A, B: TTopazDocNodePosition): Boolean;
    class operator >(A, B: TTopazDocNodePosition): Boolean;
  end;

  TTopazDocNodeType = (
      tdnAny,
      tdnContext, tdnModule,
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

  { TTopazDocModuleNode }

  TTopazDocModuleNode = class(TTopazDocNode)
  private
    FContexts: TTopazDocContextNodes;
    FLastUpdated: TDateTime;
    FUpdating: Boolean;
    FCS: TCriticalSection;

    procedure SetUpdating(AValue: Boolean);
  public
    constructor Create(const ADocComment, AFileName: TTopazSourceString); override;
    destructor Destroy; override;

    procedure Reset; inline;

    function FindNode(ASymbol: TTopazSourceString; ASymbolPos: TTopazDocNodePosition): TTopazDocNode;

    property Updating: Boolean read FUpdating write SetUpdating;
    property LastUpdated: TDateTime read FLastUpdated;
    property Contexts: TTopazDocContextNodes read FContexts;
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
    FInterpreter: TTopazInterpreter;

    procedure AnalyzeStatement(const AStmt: TTopazStatement;
      var AModule: TTopazDocModuleNode; const AContext: TTopazDocContextNode);
  public
    constructor CreateFromFile(const AAnalyzer: TTopazDocCodeAnalyzer; AFileName, ASourceCode: TTopazSourceString);
    constructor CreateFromSourceCode(const AAnalyzer: TTopazDocCodeAnalyzer; ASourceCode: TTopazSourceString);
    destructor Destroy; override;

    procedure Execute; override;
  end;

  TTopazDocThreads = class(specialize TTopazHashMap<Pointer, TTopazDocThread, TTopazHashMapPointerFunction>);

  { TTopazDocCodeAnalyzer }

  TTopazDocCodeAnalyzer = class
  private
    FCorePath: TTopazSourceString;
    FMap: TTopazDocModulesMap;
    FThreads: TTopazDocThreads;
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

    property Modules: TTopazDocModulesMap read FMap;
    property CorePath: TTopazSourceString read FCorePath write FCorePath;
  end;

var
  DOC_BUILDIN_TYPE: TTopazSourceString = 'build-in type';

const
  DOC_SEPARATOR = LineEnding + '<hr/>' + LineEnding;

  function DocKeyWord(AWord: TTopazSourceString): TTopazSourceString; inline;
  function DocCode(ACode: TTopazSourceString): TTopazSourceString; inline;
  function DocExtraComment(AComment: TTopazSourceString): TTopazSourceString; inline;

implementation

function DocKeyWord(AWord: TTopazSourceString): TTopazSourceString;
begin
  Result := '<b>' + AWord + '</b>';
end;

function DocCode(ACode: TTopazSourceString): TTopazSourceString;
begin
  Result := '<font name="Consolas">' + ACode + '</font>';
end;

function DocExtraComment(AComment: TTopazSourceString): TTopazSourceString;
begin
  Result := '';

  if AComment = '' then exit;

  Result := DOC_SEPARATOR + AComment;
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
  Result := DocKeyWord(DOC_BUILDIN_TYPE) + ' ' + DocCode(FName) + DocExtraComment(DocComment);
end;

function TTopazDocInbuiltTypeNode.GetMapName: TTopazSourceString;
begin
  Result := FName;
end;

{ TTopazDocNodePosition }

constructor TTopazDocNodePosition.Create(AX, AY: Integer);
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

{ TTopazDocVarConstNode }

constructor TTopazDocVarConstNode.Create(const ADocComment,
  AFileName: TTopazSourceString);
begin
  inherited Create(ADocComment, AFileName);

  FName := '';
  FIsConst := false;
  FTyp := nil;
  FFreeTyp := false;
  FValue := '';
end;

destructor TTopazDocVarConstNode.Destroy;
begin
  if FFreeTyp and Assigned(FTyp) then
    FTyp.Free;

  inherited Destroy;
end;

function TTopazDocVarConstNode.AsHTMLHint: TTopazSourceString;
begin
  Result := inherited AsHTMLHint;

  if not Assigned(FTyp) then exit;


end;

function TTopazDocVarConstNode.GetMapName: TTopazSourceString;
begin
  Result := TopazUpperCase(Name);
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
  Reset;
end;

destructor TTopazDocModuleNode.Destroy;
begin
  FCS.Free;
  FContexts.Free;

  inherited Destroy;
end;

procedure TTopazDocModuleNode.Reset;
begin
  FContexts.Clear;
  FContexts.Add(TTopazDocContextNode.Create('', FileName));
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

{ TTopazDocThread }

procedure TTopazDocThread.AnalyzeStatement(const AStmt: TTopazStatement;
  var AModule: TTopazDocModuleNode; const AContext: TTopazDocContextNode);
begin

end;

constructor TTopazDocThread.CreateFromFile(
  const AAnalyzer: TTopazDocCodeAnalyzer; AFileName,
  ASourceCode: TTopazSourceString);
begin
  FDelete := true;
  FInterpreter := TTopazInterpreter.Create;
  FAnalyzer := AAnalyzer;
  FSourceCode := ASourceCode;
  FFileName := AFileName;

  inherited Create(false);

  FAnalyzer.FThreads[self] := self;
end;

constructor TTopazDocThread.CreateFromSourceCode(
  const AAnalyzer: TTopazDocCodeAnalyzer; ASourceCode: TTopazSourceString);
begin
  FDelete := true;
  FInterpreter := TTopazInterpreter.Create;
  FAnalyzer := AAnalyzer;
  FSourceCode := ASourceCode;
  FFileName := '';

  inherited Create(false);

  FAnalyzer.FThreads[self] := self;
end;

destructor TTopazDocThread.Destroy;
begin
  if FDelete then
    FAnalyzer.FThreads.Remove(self);

  FInterpreter.Free;

  inherited Destroy;
end;

procedure TTopazDocThread.Execute;
var
  modul: TTopazDocModuleNode = nil;
  parser: TTopazParser;
  stmts: TTopazStatements;
  i: SizeInt;
begin
  while FAnalyzer.FThreads.Count >= TThread.ProcessorCount * 2 do
    Sleep(1000);

  try
    if FAnalyzer.FMap.FindOnly(FFileName, modul) then begin
      while modul.Updating do
        Sleep(1000);

      modul.Reset;
    end else begin
      modul := TTopazDocModuleNode.Create('', FFileName);
      FAnalyzer.FMap[FFileName] := modul;
    end;

    parser := TTopazParser.Create;
    try
      modul.Updating := true;

      parser.Interpreter := FInterpreter; // dummy
      parser.Parse(FFileName, FSourceCode, stmts);

      for i := 0 to stmts.Count-1 do
        AnalyzeStatement(stmts[i], modul, modul.Contexts[0]);
    finally
      stmts.Free;
      parser.Free;

      modul.Updating := false;
    end;
  except
    modul.Reset;
    modul.Updating := false;

    Suspended := true;
    Terminate;
  end;
end;

{ TTopazDocCodeAnalyzer }

constructor TTopazDocCodeAnalyzer.Create;
begin
  inherited Create;

  FMap := TTopazDocModulesMap.Create;
  FThreads := TTopazDocThreads.Create;

  FCorePath := TOPAZ_DEFAULT_CORE_PATH;

  Reset;
end;

destructor TTopazDocCodeAnalyzer.Destroy;
var
  it: TTopazDocThreads.TTopazHashMapIterator;
begin
  FMap.Free;

  it := FThreads.First;
  while it.IsPresent do begin
    it.Node^.Value.FDelete := false;
    it.Node^.Value.Free;
    it.Next;
  end;

  FThreads.Free;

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

  procedure AddInbuiltType(AName: TTopazSourceString; AComment: TTopazSourceString = ''); inline;
  begin
    bityp := TTopazDocInbuiltTypeNode.Create('', 'SYSTEM');
    bityp.Name := AName;
    bityp.DocComment := AComment;
    ctx.AddType(bityp);
  end;

begin
  modul := FMap['SYSTEM'];
  modul.Reset;

  ctx := modul.Contexts[0];
  ctx.IgnorePosition := true;

  AddInbuiltType('Pointer');
  AddInbuiltType('TinyNatural', '0..255');
  AddInbuiltType('TinyInteger', '-128..127');
  //...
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

end.

