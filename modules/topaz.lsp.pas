unit Topaz.LSP;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, SyncObjs,
  fpjson, jsonparser,
  Topaz.SourceUtils, Topaz.Parser.Common, Topaz.Parser.Expressions,
  Topaz.Parser.Statements, Topaz.ByteCode.Emitter, Topaz.Structure,
  Topaz.NativesAPI, Topaz.Threading;

type

  TTopazLSPServer = class;

  { TTopazLSPTask }

  TTopazLSPTask = class
  private
    FData: TJSONObject;
  public
    constructor Create(AData: UnicodeString);
    destructor Destroy; override;

    property Data: TJSONObject read FData;
  end;

  { TTopazLSPWorker }

  TTopazLSPWorker = class(TThread)
  private
    FServer: TTopazLSPServer;
    FQueue: TThreadList;
    FStop: Boolean;
  protected
    procedure Execute; override;
  public
    constructor Create(AServer: TTopazLSPServer; AQueue: TThreadList);
    procedure Stop;
  end;

  { TTopazLSPThreadPool }

  TTopazLSPThreadPool = class
  private
    FWorkers: array of TTopazLSPWorker;
    FQueue: TThreadList;
  public
    constructor Create(AServer: TTopazLSPServer;
      ACount: Integer);
    destructor Destroy; override;

    procedure Enqueue(const AData: UnicodeString);
  end;

  { TTopazLSPServer }

  TTopazLSPServer = class
  private
    FProjectStructure: TTopazASTProject;
    FRunning: Boolean;
    FLock: TCriticalSection;
    FPool: TTopazLSPThreadPool;

    procedure HandleInitialize(const ARequest, AResponse: TJSONObject);
    procedure HandleShutdown(const ARequest, AResponse: TJSONObject);
    procedure HandleTextDocumentDidOpen(const ARequest, AResponse: TJSONObject);
    procedure HandleTextDocumentDidChange(const ARequest, AResponse: TJSONObject);
    procedure HandleTextDocumentCompletion(const ARequest, AResponse: TJSONObject);
    procedure HandleTextDocumentDefinition(const ARequest, AResponse: TJSONObject);
    procedure HandleTextDocumentFoldingRange(const ARequest, AResponse: TJSONObject);
    procedure HandleTextDocumentSemanticTokensFull(const ARequest, AResponse: TJSONObject);

    function ReadMessage: UnicodeString;
    procedure SendMessage(const AMessage: UnicodeString);
  public
    constructor Create; reintroduce;
    destructor Destroy; override;

    procedure Run;

    function HandleRequest(const AData: TJSONObject): UnicodeString;
    procedure SyncHandleRequest(const AData: UnicodeString);

    property Running: Boolean read FRunning;
  end;

const
  CONTENT_LENGTH_HEADER = 'Content-Length: ';

implementation

{ TTopazLSPTask }

constructor TTopazLSPTask.Create(AData: UnicodeString);
begin
  inherited Create;

  try
    FData := TJSONObject(GetJSON(UTF8Encode(AData)));
  except
    FData := nil;
  end;
end;

destructor TTopazLSPTask.Destroy;
begin
  if Assigned(FData) then
    FData.Free;

  inherited Destroy;
end;

{ TTopazLSPWorker }

procedure TTopazLSPWorker.Execute;
var
  List: TList;
  Task: TTopazLSPTask;
  Response: UnicodeString;
begin
  while not FStop do begin
    List := FQueue.LockList;
    try
      if List.Count > 0 then begin
        Task := TTopazLSPTask(List[0]);
        List.Delete(0);
      end else Task := nil;
    finally
      FQueue.UnlockList;
    end;

    if not Assigned(Task) then begin
      Sleep(250);
      continue;
    end;

    try
      Response := FServer.HandleRequest(Task.Data);
      if Response <> '' then
        FServer.SendMessage(Response);
    finally
      Task.Free;
    end;
  end;
end;

constructor TTopazLSPWorker.Create(AServer: TTopazLSPServer; AQueue: TThreadList
  );
begin
  inherited Create(False);

  FreeOnTerminate := False;
  FServer := AServer;
  FQueue := AQueue;
end;

procedure TTopazLSPWorker.Stop;
begin
  FStop := True;
end;

{ TTopazLSPThreadPool }

constructor TTopazLSPThreadPool.Create(AServer: TTopazLSPServer; ACount: Integer
  );
var
  i: SizeInt;
begin
  inherited Create;

  FQueue := TThreadList.Create;

  SetLength(FWorkers, ACount);
  for i := 0 to ACount - 1 do
    FWorkers[i] := TTopazLSPWorker.Create(AServer, FQueue);
end;

destructor TTopazLSPThreadPool.Destroy;
var
  i: SizeInt;
begin
  for i := 0 to High(FWorkers) do begin
    FWorkers[i].Stop;
    FWorkers[i].WaitFor;
    FWorkers[i].Free;
  end;

  FQueue.Free;

  inherited Destroy;
end;

procedure TTopazLSPThreadPool.Enqueue(const AData: UnicodeString);
var
  List: TList;
  Task: TTopazLSPTask;
begin
  Task := TTopazLSPTask.Create(AData);

  List := FQueue.LockList;
  try
    List.Add(Task);
  finally
    FQueue.UnlockList;
  end;
end;

{ TTopazLSPServer }

procedure TTopazLSPServer.HandleInitialize(const ARequest,
  AResponse: TJSONObject);
begin
  AResponse.Add('result', TJSONObject.Create([
    'capabilities', TJSONObject.Create([
      'textDocumentSync', 1,
      'hoverProvider', True,
      'foldingRangeProvider', True,
      'completionProvider', TJSONObject.Create([
        'triggerCharacters', TJSONArray.Create(['.'])
      ]),
      'semanticTokensProvider', TJSONObject.Create([
        'legend', TJSONObject.Create([
          'tokenTypes', TJSONArray.Create([
            'none',
            'keyword', 'identifier', 'special', 'operator', 'symbol',
            'type', 'const',
            'comment', 'docs',
            'number', 'char', 'string'
          ]),
          'tokenModifiers', TJSONArray.Create([
            'private', 'public', 'static',
            'deprecated', 'experimental', 'unimplemented', 'platform', 'message',
            'varargs', 'mapargs', 'async', 'abstract', 'external'
          ])
        ]),
        'full', True
      ])
    ])
  ]));
end;

procedure TTopazLSPServer.HandleShutdown(const ARequest, AResponse: TJSONObject
  );
begin
  AResponse.Add('result');
end;

procedure TTopazLSPServer.HandleTextDocumentDidOpen(const ARequest,
  AResponse: TJSONObject);
var
  Params: TJSONObject;
begin
  Params := ARequest.Objects['params'];
  FProjectStructure.LoadModule(
    URIToPath(Params.GetPath('textDocument.uri').AsUnicodeString),
    Params.GetPath('textDocument.text').AsUnicodeString
  );
  AResponse.Add('result');
end;

procedure TTopazLSPServer.HandleTextDocumentDidChange(const ARequest,
  AResponse: TJSONObject);
var
  Params: TJSONObject;
begin
  Params := ARequest.Objects['params'];
  FProjectStructure.UpdateModule(
    URIToPath(Params.GetPath('textDocument.uri').AsUnicodeString),
    Params.GetPath('textDocument.text').AsUnicodeString
  );
  AResponse.Add('result');
end;

procedure TTopazLSPServer.HandleTextDocumentCompletion(const ARequest,
  AResponse: TJSONObject);
begin
  // todo
  AResponse.Add('result');
end;

procedure TTopazLSPServer.HandleTextDocumentDefinition(const ARequest,
  AResponse: TJSONObject);
begin
  // todo
  AResponse.Add('result');
end;

procedure TTopazLSPServer.HandleTextDocumentFoldingRange(const ARequest,
  AResponse: TJSONObject);
begin
  // todo
  AResponse.Add('result');
end;

procedure TTopazLSPServer.HandleTextDocumentSemanticTokensFull(const ARequest,
  AResponse: TJSONObject);
var
  URI: UnicodeString;
  Params: TJSONObject;
  Data: TJSONArray;
  Module: TTopazASTModule;
  Token: TTopazASTToken;
  i, PrevLine, PrevStart: SizeInt;
begin
  Params := ARequest.Objects['params'];
  URI := URIToPath(Params.GetPath('textDocument.uri').AsUnicodeString);
  Module := FProjectStructure.Modules.FindModule(URI);

  if not Assigned(Module) then begin
    FProjectStructure.LoadModule(URI);
    Module := FProjectStructure.Modules.FindModule(URI);
  end;

  Data := TJSONArray.Create;

  PrevLine := 0;
  PrevStart := 0;
  for i := 0 to Module.Tokens.Count - 1 do begin
    Token := Module.Tokens[i];

    Data.Add(Token.Position.Line - PrevLine - 1);
    Data.Add(Token.Position.Column - PrevStart - 1);
    Data.Add(Length(Token.Value));
    Data.Add(Ord(Token.Typ));
    Data.Add(0); // Integer(Token.Modifiers)

    PrevLine := Token.Position.Line;
    PrevStart := Token.Position.Column;
  end;

  AResponse.Add('result', TJSONObject.Create(['data', Data]));
end;

function TTopazLSPServer.ReadMessage: UnicodeString;
var
  Line: UnicodeString;
  Len: SizeInt = -1;
begin
  Result := '';

  try
    while True do begin
      Line := Trim(ConsoleReadRawLine);

      if Line = '' then
        break;

      if Pos(LowerCase(CONTENT_LENGTH_HEADER), LowerCase(Line)) = 1 then
        Len := StrToInt64Def(Trim(Copy(Line, 16)){%H-}, 0);
    end;

    if Len <= 0 then
      exit;

    Result := ConsoleReadBlock(Len);
  except
    Result := '';
    FRunning := False;
  end;
end;

procedure TTopazLSPServer.SendMessage(const AMessage: UnicodeString);
var
  Msg: AnsiString;
begin
  Msg := UTF8Encode(AMessage);

  FLock.Enter;
  try
    ConsoleWriteRaw(CONTENT_LENGTH_HEADER + IntToStr(Length(Msg)) + #13#10#13#10);
    ConsoleWriteRaw(Msg);
  finally
    FLock.Leave;
  end;
end;

constructor TTopazLSPServer.Create;
begin
  inherited Create;

  FRunning := False;
  FProjectStructure := TTopazASTProject.Create;
  FLock := TCriticalSection.Create;
  FPool := TTopazLSPThreadPool.Create(Self, GetLogicalCPUCount);
end;

destructor TTopazLSPServer.Destroy;
begin
  FPool.Free;
  FLock.Free;
  FProjectStructure.Free;

  inherited Destroy;
end;

procedure TTopazLSPServer.Run;
var
  Message: UnicodeString;
begin
  FRunning := True;

  while FRunning do begin
    Message := ReadMessage;

    if Message = '' then
      continue;

    //FPool.Enqueue(Message);
    SyncHandleRequest(Message);
  end;
end;

function TTopazLSPServer.HandleRequest(const AData: TJSONObject): UnicodeString;
var
  Request: TJSONObject absolute AData;
  Response: TJSONObject;
  Method: TJSONStringType;
begin
  Result := '';

  if not Assigned(AData) then
    exit;

  Response := TJSONObject.Create;
  try
    Method := Request.Get('method', '');

    try
      case Method of
        'initialize':
          HandleInitialize(Request, Response);
        'shutdown':
          HandleShutdown(Request, Response);
        'exit': begin
          FRunning := False;
          exit;
        end;
        'textDocument/didOpen':
          HandleTextDocumentDidOpen(Request, Response);
        'textDocument/didChange':
          HandleTextDocumentDidChange(Request, Response);
        'textDocument/completion':
          HandleTextDocumentCompletion(Request, Response);
        'textDocument/definition':
          HandleTextDocumentDefinition(Request, Response);
        'textDocument/foldingRange':
          HandleTextDocumentFoldingRange(Request, Response);
        'textDocument/semanticTokens/full':
          HandleTextDocumentSemanticTokensFull(Request, Response);
        else
         Response.Add('result');
      end;
    except
      Response.Clear;
      Response.Add('result');
    end;

    Response.Add('jsonrpc', '2.0');
    Response.Add('id', Request.Find('id'));

    Result := UTF8Decode(Response.AsJSON);
  finally
    Response.Free;
  end;
end;

procedure TTopazLSPServer.SyncHandleRequest(const AData: UnicodeString);
var
  Data: TJSONObject = nil;
begin
  if Trim(AData) = '' then
    exit;

  Data := TJSONObject(GetJSON(UTF8Encode(AData)));
  try
    if not Assigned(Data) then
      exit;

    SendMessage(HandleRequest(Data));
  finally
    if Assigned(Data) then
      Data.Free;
  end;
end;

end.

