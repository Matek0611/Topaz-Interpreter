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
  Classes, SysUtils, Topaz.Interpreter, Topaz.FastContainers, Topaz.SourceUtils,
  Topaz.Parser.Common, fgl, syncobjs;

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

  TTopazDocNodeType = (tdnAny, tdnContext, tdnModule, tdnVarConst,
    tdnFunction, tdnProcedure, tdnOperator, tdnGeneric, tdnExtension,
    tdnInbuiltType,
    tdnTypeAlias, tdnTypePointer, tdnTypeRange, tdnTypeArray, tdnTypeClass);

  { TTopazDocNode }

  TTopazDocNode = packed class
  private
    FDocComment: TTopazSourceString;
    FFileName: TTopazSourceString;
    FKind: TTopazDocNodeType;
    FPosition: TTopazDocNodePosition;
  public
    constructor Create(const ADocComment, AFileName: TTopazSourceString); virtual;

    property DocComment: TTopazSourceString read FDocComment write FDocComment;
    property Position: TTopazDocNodePosition read FPosition write FPosition;
    property FileName: TTopazSourceString read FFileName write FFileName;
    property Kind: TTopazDocNodeType read FKind;
  end;

  { TTopazDocVarConstNode }

  TTopazDocVarConstNode = class(TTopazDocNode)

  end;

  { TTopazDocContextNode }

  TTopazDocContextNode = class(TTopazDocNode)
  private
    FIgnorePosition: Boolean;
  public
    constructor Create(const ADocComment, AFileName: TTopazSourceString); override;
    destructor Destroy; override;

    function FindNode(ASymbol: TTopazSourceString; ASymbolPos: TTopazDocNodePosition): TTopazDocNode;

    property IgnorePosition: Boolean read FIgnorePosition write FIgnorePosition;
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

implementation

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
end;

{ TTopazDocContextNode }

constructor TTopazDocContextNode.Create(const ADocComment,
  AFileName: TTopazSourceString);
begin
  inherited Create(ADocComment, AFileName);

  FKind := tdnContext;
  FIgnorePosition := false;
end;

destructor TTopazDocContextNode.Destroy;
begin


  inherited Destroy;
end;

function TTopazDocContextNode.FindNode(ASymbol: TTopazSourceString;
  ASymbolPos: TTopazDocNodePosition): TTopazDocNode;
begin
  Result := nil;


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
begin
  Result := nil;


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

    modul.Updating := true;

    parser := TTopazParser.Create;
    try
      parser.Interpreter := FInterpreter; // dummy
      parser.Parse(FFileName, FSourceCode, stmts);

      for i := 0 to stmts.Count-1 do
        AnalyzeStatement(stmts[i], modul, modul.Contexts[0]);
    finally
      stmts.Free;
      parser.Free;
    end;

    modul.Updating := false;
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
begin
  modul := FMap['SYSTEM'];
  modul.Reset;

  ctx := modul.Contexts[0];
  ctx.IgnorePosition := true;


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

  Result := node.DocComment; // ulepszyć!!!
end;

end.

