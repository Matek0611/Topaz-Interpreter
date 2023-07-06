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

    function Length: Double;

    class operator :=(APos: TTopazDocNodePosition): TPoint;
    class operator =(A, B: TTopazDocNodePosition): Boolean;
    class operator <>(A, B: TTopazDocNodePosition): Boolean;
    class operator <(A, B: TTopazDocNodePosition): Boolean;
    class operator >(A, B: TTopazDocNodePosition): Boolean;
  end;

  TTopazDocNodeType = (tdnAny, tdnLiteral, tdnVarConst,
    tdnFunction, tdnProcedure, tdnOperator, tdnGeneric,
    tdnTypeAlias, tdnTypePointer, tdnTypeRange, tdnTypeArray, tdnTypeClass);

  { TTopazDocNode }

  TTopazDocNode = packed class
  private
    FDocComment: TTopazSourceString;
    FFileName: TTopazSourceString;
    FKind: TTopazDocNodeType;
    FPosition: TTopazDocNodePosition;
  public
    constructor Create(const ADocComment, AFileName: TTopazSourceString);

    property DocComment: TTopazSourceString read FDocComment write FDocComment;
    property Position: TTopazDocNodePosition read FPosition write FPosition;
    property FileName: TTopazSourceString read FFileName write FFileName;
    property Kind: TTopazDocNodeType read FKind;
  end;

  { TTopazDocNodes }

  TTopazDocNodes = class(specialize TTopazClassMap<TTopazDocNodePosition, TTopazDocNode>)
  private
    FLastUpdated: TDateTime;
    FUpdating: Boolean;
  public
    constructor Create; reintroduce;

    property Updating: Boolean read FUpdating write FUpdating;
    property LastUpdated: TDateTime read FLastUpdated write FLastUpdated;
  end;

  TTopazDocNodesMap = class(specialize TTopazClassHashMap<TTopazSourceString, TTopazDocNodes, TTopazHashMapStringFunction>);

  TTopazDocCodeAnalyzer = class;

  { TTopazDocThread }

  TTopazDocThread = class(TThread)
  private
    FAnalyzer: TTopazDocCodeAnalyzer;
    FFileName: TTopazSourceString;
    FSourceCode: TTopazSourceString;

    procedure AnalyzeStatement(AStmt: TTopazStatement; ANodes: TTopazDocNodes);
  public
    constructor CreateFromFile(const AAnalyzer: TTopazDocCodeAnalyzer; AFileName: TTopazSourceString);
    constructor CreateFromSourceCode(const AAnalyzer: TTopazDocCodeAnalyzer; ASourceCode: TTopazSourceString);
    destructor Destroy; override;

    procedure Execute; override;
  end;

  TTopazDocThreads = class(specialize TTopazMap<Pointer, TTopazDocThread>);

  { TTopazDocCodeAnalyzer }

  TTopazDocCodeAnalyzer = class
  private
    FCorePath: TTopazSourceString;
    FMap: TTopazDocNodesMap;
    FThreads: TTopazDocThreads;
  public
    constructor Create;
    destructor Destroy; override;

    procedure AnalyzeDefaults;
    procedure AnalyzeFile(AFileName: TTopazSourceString);
    procedure AnalyzeSourceCode(ASourceCode: TTopazSourceString);

    function FindNode(ASymbol: TTopazSourceString; ASymbolPos: TTopazDocNodePosition;
      AFileName: TTopazSourceString): TTopazDocNode;

    property Elements: TTopazDocNodesMap read FMap;
    property CorePath: TTopazSourceString read FCorePath write FCorePath;
  end;

implementation

{ TTopazDocNodePosition }

constructor TTopazDocNodePosition.Create(AX, AY: Integer);
begin
  X := AX;
  Y := AY;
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

{ TTopazDocNodes }

constructor TTopazDocNodes.Create;
begin
  inherited Create;

  FUpdating := false;
  FLastUpdated := Now;
end;

{ TTopazDocThread }

procedure TTopazDocThread.AnalyzeStatement(AStmt: TTopazStatement;
  ANodes: TTopazDocNodes);
begin

end;

constructor TTopazDocThread.CreateFromFile(
  const AAnalyzer: TTopazDocCodeAnalyzer; AFileName: TTopazSourceString);
begin
  FAnalyzer := AAnalyzer;
  FSourceCode := '';
  FFileName := AFileName;

  inherited Create(false);

  FAnalyzer.FThreads[self] := self;
end;

constructor TTopazDocThread.CreateFromSourceCode(
  const AAnalyzer: TTopazDocCodeAnalyzer; ASourceCode: TTopazSourceString);
begin
  FAnalyzer := AAnalyzer;
  FSourceCode := ASourceCode;
  FFileName := '';

  inherited Create(false);

  FAnalyzer.FThreads[self] := self;
end;

destructor TTopazDocThread.Destroy;
begin
  FAnalyzer.FThreads.Remove(self);

  inherited Destroy;
end;

procedure TTopazDocThread.Execute;
var
  nodes: TTopazDocNodes = nil;
  parser: TTopazParser;
  stmts: TTopazStatements;
  i: SizeInt;
begin
  while FAnalyzer.FThreads.Count >= 10 do
    Sleep(1000);

  try
    if FAnalyzer.FMap.FindOnly(FFileName, nodes) then begin
      while nodes.Updating do
        Sleep(1000);

      nodes.Clear;
    end else begin
      nodes := TTopazDocNodes.Create;
      FAnalyzer.FMap[FFileName] := nodes;
    end;

    nodes.Updating := true;

    parser := TTopazParser.Create;
    try
      parser.Parse(FFileName, FSourceCode, stmts);

      for i := 0 to stmts.Count-1 do
        AnalyzeStatement(stmts[i], nodes);
    finally
      stmts.Free;
      parser.Free;
    end;

    nodes.Updating := false;
    nodes.LastUpdated := Now;
  except
    nodes.Clear;
    nodes.Updating := false;

    Suspended := true;
    Terminate;
  end;
end;

{ TTopazDocCodeAnalyzer }

constructor TTopazDocCodeAnalyzer.Create;
begin
  inherited Create;

  FMap := TTopazDocNodesMap.Create;
  FThreads := TTopazDocThreads.Create;

  FCorePath := TOPAZ_DEFAULT_CORE_PATH;
end;

destructor TTopazDocCodeAnalyzer.Destroy;
begin
  FMap.Free;
  FThreads.Free;

  inherited Destroy;
end;

procedure TTopazDocCodeAnalyzer.AnalyzeDefaults;
begin

end;

procedure TTopazDocCodeAnalyzer.AnalyzeFile(AFileName: TTopazSourceString);
begin

end;

procedure TTopazDocCodeAnalyzer.AnalyzeSourceCode(
  ASourceCode: TTopazSourceString);
var
  nodes: TTopazDocNodes;
begin
  if FMap.FindOnly('', nodes) and nodes.Updating then
    ;
end;

function TTopazDocCodeAnalyzer.FindNode(ASymbol: TTopazSourceString;
  ASymbolPos: TTopazDocNodePosition; AFileName: TTopazSourceString
  ): TTopazDocNode;
begin

end;

end.

