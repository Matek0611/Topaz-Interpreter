{
  Core.Net (HTTP client) and Core.HTTP (small local HTTP server) natives.

  Both are polling based so Topaz code never runs on a worker thread: background
  work finishes into a handle table and the program asks for the result from a
  GUI timer or animation frame.
}

{ ---- Core.Net ---- }

type
  TNetJob = class(TThread)
  public
    Method, Url, Body: String;
    Headers: TStringList;
    DownloadPath: String;
    Status: Integer;
    ResponseBody, ResponseHeaders: RawByteString;
    JobDone: Boolean;
    constructor Create(const AMethod, AUrl, ABody: String; AHeaders: TStringList);
    destructor Destroy; override;
    procedure Execute; override;
  end;

var
  NetJobs: array of TNetJob = nil;

constructor TNetJob.Create(const AMethod, AUrl, ABody: String; AHeaders: TStringList);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  Method := AMethod;
  Url := AUrl;
  Body := ABody;
  Headers := TStringList.Create;
  if AHeaders <> nil then Headers.AddStrings(AHeaders);
  Status := -1;
end;

destructor TNetJob.Destroy;
begin
  Headers.Free;
  inherited Destroy;
end;

procedure TNetJob.Execute;
var
  Client: TFPHTTPClient;
  Answer: TMemoryStream;
  Codes: array of Integer;
  I: Integer;
  Text: RawByteString;
begin
  Client := TFPHTTPClient.Create(nil);
  Answer := TMemoryStream.Create;
  try
    try
      Client.IOTimeout := 20000;
      Client.AllowRedirect := True;
      Client.MaxRedirects := 5;
      for I := 0 to Headers.Count - 1 do
        Client.AddHeader(Trim(Copy(Headers[I], 1, Pos(':', Headers[I]) - 1)),
          Trim(Copy(Headers[I], Pos(':', Headers[I]) + 1, MaxInt)));
      if Body <> '' then
        Client.RequestBody := TRawByteStringStream.Create(Body);
      SetLength(Codes, 500);
      for I := 0 to 499 do Codes[I] := I + 100;
      Client.HTTPMethod(Method, Url, Answer, Codes);
      Status := Client.ResponseStatusCode;
      SetLength(Text, Answer.Size);
      if Answer.Size > 0 then begin
        Answer.Position := 0;
        Answer.ReadBuffer(Text[1], Answer.Size);
      end;
      ResponseBody := Text;
      ResponseHeaders := RawByteString(Client.ResponseHeaders.Text);
      if (DownloadPath <> '') and (Status >= 200) and (Status < 300) then
        SysWriteFile(DownloadPath, Text, False);
    except
      on E: Exception do begin
        Status := -1;
        ResponseBody := RawByteString(E.Message);
      end;
    end;
  finally
    if Client.RequestBody <> nil then Client.RequestBody.Free;
    Answer.Free;
    Client.Free;
    JobDone := True;
  end;
end;

function NetHeaderList(AObject: TTopazXObject): TStringList;
var
  Items: TStringArray;
  I: SizeInt;
begin
  Result := TStringList.Create;
  Items := SysStrings(AObject);
  for I := 0 to High(Items) do
    if Pos(':', Items[I]) > 0 then Result.Add(Items[I]);
end;

function NetResultArray(AVM: TTopazVirtualMachineBase; AJob: TNetJob): TTopazXObject;
begin
  Result := SysStringArray(AVM, [UnicodeString(IntToStr(AJob.Status)), UTF8Decode(AJob.ResponseBody),
    UTF8Decode(AJob.ResponseHeaders)]);
end;

{ Request(Method, Url, Headers, Body) -> [status, body, headers]; blocks. Status -1 = failure. }
function NetRequest(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Job: TNetJob;
  Headers: TStringList;
begin
  Result := True;
  Headers := NetHeaderList(AArguments[2]);
  Job := TNetJob.Create(String(SysUtf8(AArguments, 0)), String(SysUtf8(AArguments, 1)),
    String(SysUtf8(AArguments, 3)), Headers);
  Headers.Free;
  try
    Job.Start;
    Job.WaitFor;
    AResult := NetResultArray(AVM, Job);
  finally
    Job.Free;
  end;
end;

function NetDownload(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Job: TNetJob;
begin
  Result := True;
  Job := TNetJob.Create('GET', String(SysUtf8(AArguments, 0)), '', nil);
  Job.DownloadPath := SysPath(AArguments, 1);
  try
    Job.Start;
    Job.WaitFor;
    AResult := SysBool(AVM, (Job.Status >= 200) and (Job.Status < 300));
  finally
    Job.Free;
  end;
end;

{ Start(...) -> handle; the request runs on a worker thread. }
function NetStart(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Job: TNetJob;
  Headers: TStringList;
  Slot, I: SizeInt;
begin
  Result := True;
  Headers := NetHeaderList(AArguments[2]);
  Job := TNetJob.Create(String(SysUtf8(AArguments, 0)), String(SysUtf8(AArguments, 1)),
    String(SysUtf8(AArguments, 3)), Headers);
  Headers.Free;
  Slot := -1;
  for I := 0 to High(NetJobs) do
    if NetJobs[I] = nil then begin
      Slot := I;
      break;
    end;
  if Slot < 0 then begin
    Slot := Length(NetJobs);
    SetLength(NetJobs, Slot + 1);
  end;
  NetJobs[Slot] := Job;
  Job.Start;
  AResult := SysInt(AVM, Slot);
end;

function NetJobAt(const AArgs: TTopazXObjectArray): TNetJob;
var
  Handle: Int64;
begin
  Handle := TextInt(AArgs, 0);
  if (Handle >= 0) and (Handle <= High(NetJobs)) then Result := NetJobs[Handle]
  else Result := nil;
end;

function NetIsDone(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Job: TNetJob;
begin
  Result := True;
  Job := NetJobAt(AArguments);
  AResult := SysBool(AVM, (Job <> nil) and Job.JobDone);
end;

function NetResult(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Job: TNetJob;
begin
  Result := True;
  Job := NetJobAt(AArguments);
  if (Job <> nil) and Job.JobDone then
    AResult := NetResultArray(AVM, Job)
  else
    AResult := SysStringArray(AVM, ['-1', '', '']);
end;

function NetRelease(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Job: TNetJob;
begin
  Result := True;
  Job := NetJobAt(AArguments);
  if Job <> nil then begin
    Job.WaitFor;
    Job.Free;
    NetJobs[TextInt(AArguments, 0)] := nil;
  end;
  AResult := SysBool(AVM, Job <> nil);
end;

procedure RegisterStdNet(AVM: TTopazVirtualMachineBase);
var
  VM: TTopazXVirtualMachine;
  S, I, B, SA: TTopazXType;
begin
  VM := TTopazXVirtualMachine(AVM);
  S := VM.BasicTypeByKind(okUnicodeString);
  I := VM.BasicTypeByKind(okInt64);
  B := VM.BasicTypeByKind(okBoolean);
  SA := TTopazXType(VM.GetGlobalType(Hash('ARRAY(UNICODESTRING)')));
  SysAddFunc(AVM, 'CORE.NET', 'REQUEST', @NetRequest, ['METHOD', 'URL', 'HEADERS', 'BODY'], [S, S, SA, S], SA);
  SysAddFunc(AVM, 'CORE.NET', 'DOWNLOAD', @NetDownload, ['URL', 'PATH'], [S, S], B);
  SysAddFunc(AVM, 'CORE.NET', 'START', @NetStart, ['METHOD', 'URL', 'HEADERS', 'BODY'], [S, S, SA, S], I);
  SysAddFunc(AVM, 'CORE.NET', 'ISDONE', @NetIsDone, ['HANDLE'], [I], B);
  SysAddFunc(AVM, 'CORE.NET', 'RESPONSE', @NetResult, ['HANDLE'], [I], SA);
  SysAddFunc(AVM, 'CORE.NET', 'RELEASE', @NetRelease, ['HANDLE'], [I], B);
end;

{ ---- Core.HTTP: local server. Static files are served directly from Root; every other
  request waits (up to 10 s) for the Topaz program to Respond to it. ---- }

type
  THttpPending = class
    Id: Integer;
    Method, Path, Query, Body: String;
    Done: TEvent;
    Status: Integer;
    ContentType, Content: RawByteString;
    constructor Create;
    destructor Destroy; override;
  end;

  THttpHost = class(TThread)
  public
    Server: TFPHTTPServer;
    Root: String;
    Lock: TCriticalSection;
    Pend: TList;
    Waiting: TList;
    NextId: Integer;
    StopRequested: Boolean;
    constructor Create(APort: Word; const ARoot: String);
    destructor Destroy; override;
    procedure Execute; override;
    procedure Handle(Sender: TObject; var ARequest: TFPHTTPConnectionRequest;
      var AResponse: TFPHTTPConnectionResponse);
    function MimeOf(const AFile: String): String;
    procedure IdleCheck(Sender: TObject);
    procedure AllowLocal(Sender: TObject; ASocket: LongInt; var Allow: Boolean);
  end;

var
  HttpHosts: array of THttpHost = nil;

constructor THttpPending.Create;
begin
  Done := TEvent.Create(nil, True, False, '');
  Status := 200;
  ContentType := 'text/plain; charset=utf-8';
end;

destructor THttpPending.Destroy;
begin
  Done.Free;
  inherited Destroy;
end;

constructor THttpHost.Create(APort: Word; const ARoot: String);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  Lock := TCriticalSection.Create;
  Pend := TList.Create;
  Waiting := TList.Create;
  Root := ARoot;
  Server := TFPHTTPServer.Create(nil);
  Server.OnAllowConnect := @AllowLocal;
  Server.AcceptIdleTimeout := 200;
  Server.OnAcceptIdle := @IdleCheck;
  Server.Port := APort;
  Server.Threaded := False;
  Server.OnRequest := @Handle;
end;

destructor THttpHost.Destroy;
begin
  Server.Free;
  Pend.Free;
  Waiting.Free;
  Lock.Free;
  inherited Destroy;
end;

procedure THttpHost.IdleCheck(Sender: TObject);
begin
  if StopRequested then
    Server.Active := False;
end;

procedure THttpHost.AllowLocal(Sender: TObject; ASocket: LongInt; var Allow: Boolean);
var
  Addr: TInetSockAddr;
  Len: TSockLen;
begin
  Len := SizeOf(Addr);
  Allow := (fpgetpeername(ASocket, @Addr, @Len) = 0) and (Addr.sin_addr.s_addr = HostToNet(LongWord($7F000001)));
end;

function THttpHost.MimeOf(const AFile: String): String;
var
  Ext: String;
begin
  Ext := LowerCase(ExtractFileExt(AFile));
  if (Ext = '.html') or (Ext = '.htm') then Result := 'text/html; charset=utf-8'
  else if Ext = '.css' then Result := 'text/css; charset=utf-8'
  else if Ext = '.js' then Result := 'text/javascript; charset=utf-8'
  else if Ext = '.json' then Result := 'application/json; charset=utf-8'
  else if Ext = '.svg' then Result := 'image/svg+xml'
  else if Ext = '.png' then Result := 'image/png'
  else if (Ext = '.jpg') or (Ext = '.jpeg') then Result := 'image/jpeg'
  else if Ext = '.gif' then Result := 'image/gif'
  else if Ext = '.ico' then Result := 'image/x-icon'
  else if Ext = '.txt' then Result := 'text/plain; charset=utf-8'
  else Result := 'application/octet-stream';
end;

procedure THttpHost.Handle(Sender: TObject; var ARequest: TFPHTTPConnectionRequest;
  var AResponse: TFPHTTPConnectionResponse);
var
  Rel, Full, Base: String;
  Raw: RawByteString;
  Pending: THttpPending;
begin
  if Root <> '' then begin
    Rel := ARequest.PathInfo;
    if (Rel = '') or (Rel[Length(Rel)] = '/') then Rel := Rel + 'index.html';
    Base := IncludeTrailingPathDelimiter(ExpandFileName(Root));
    Full := ExpandFileName(Base + StringReplace(Copy(Rel, 2, MaxInt), '/', DirectorySeparator, [rfReplaceAll]));
    { refuse anything that escapes Root }
    if (Copy(Full, 1, Length(Base)) = Base) and FileExists(Full) and SysReadFile(Full, Raw) then begin
      AResponse.Code := 200;
      AResponse.ContentType := MimeOf(Full);
      AResponse.Content := Raw;
      AResponse.ContentLength := Length(Raw);
      exit;
    end;
  end;
  Pending := THttpPending.Create;
  try
    Lock.Enter;
    try
      Inc(NextId);
      Pending.Id := NextId;
      Pending.Method := ARequest.Method;
      Pending.Path := ARequest.PathInfo;
      Pending.Query := ARequest.QueryString;
      Pending.Body := ARequest.Content;
      Pend.Add(Pending);
      Waiting.Add(Pending);
    finally
      Lock.Leave;
    end;
    if Pending.Done.WaitFor(10000) = wrSignaled then begin
      AResponse.Code := Pending.Status;
      AResponse.ContentType := Pending.ContentType;
      AResponse.Content := Pending.Content;
    end else begin
      AResponse.Code := 504;
      AResponse.Content := 'No handler answered in time.';
    end;
    AResponse.ContentLength := Length(AResponse.Content);
  finally
    Lock.Enter;
    try
      Pend.Remove(Pending);
      Waiting.Remove(Pending);
    finally
      Lock.Leave;
    end;
    Pending.Free;
  end;
end;

procedure THttpHost.Execute;
begin
  try
    Server.Active := True;
  except
    on E: Exception do ;
  end;
end;

function HttpHostAt(const AArgs: TTopazXObjectArray): THttpHost;
var
  Handle: Int64;
begin
  Handle := TextInt(AArgs, 0);
  if (Handle >= 0) and (Handle <= High(HttpHosts)) then Result := HttpHosts[Handle]
  else Result := nil;
end;

{ Listen(Port, Root) -> handle; the server only listens on 127.0.0.1. }
function HttpListen(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Host: THttpHost;
  Slot, I: SizeInt;
begin
  Result := True;
  Host := THttpHost.Create(Word(TextInt(AArguments, 0)), SysPath(AArguments, 1));
  Slot := -1;
  for I := 0 to High(HttpHosts) do
    if HttpHosts[I] = nil then begin
      Slot := I;
      break;
    end;
  if Slot < 0 then begin
    Slot := Length(HttpHosts);
    SetLength(HttpHosts, Slot + 1);
  end;
  HttpHosts[Slot] := Host;
  Host.Start;
  AResult := SysInt(AVM, Slot);
end;

{ Next(Handle) -> [id, method, path, query, body] or an empty array when nothing waits. }
function HttpNext(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Host: THttpHost;
  Pending: THttpPending;
begin
  Result := True;
  Host := HttpHostAt(AArguments);
  AResult := nil;
  if Host <> nil then begin
    Host.Lock.Enter;
    try
      if Host.Pend.Count > 0 then begin
        Pending := THttpPending(Host.Pend[0]);
        Host.Pend.Delete(0);
        AResult := SysStringArray(AVM, [UnicodeString(IntToStr(Pending.Id)), UTF8Decode(Pending.Method),
          UTF8Decode(Pending.Path), UTF8Decode(Pending.Query), UTF8Decode(Pending.Body)]);
      end;
    finally
      Host.Lock.Leave;
    end;
  end;
  if AResult = nil then
    AResult := SysStringArray(AVM, []);
end;

function HttpRespond(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Host: THttpHost;
  Pending: THttpPending;
  I: SizeInt;
  Found: Boolean;
begin
  Result := True;
  Host := HttpHostAt(AArguments);
  Found := False;
  if Host <> nil then begin
    Host.Lock.Enter;
    try
      for I := 0 to Host.Waiting.Count - 1 do begin
        Pending := THttpPending(Host.Waiting[I]);
        if Pending.Id = TextInt(AArguments, 1) then begin
          Pending.Status := Integer(TextInt(AArguments, 2));
          Pending.ContentType := SysUtf8(AArguments, 3);
          Pending.Content := SysUtf8(AArguments, 4);
          Pending.Done.SetEvent;
          Found := True;
          break;
        end;
      end;
    finally
      Host.Lock.Leave;
    end;
  end;
  AResult := SysBool(AVM, Found);
end;

function HttpStop(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Host: THttpHost;
  I: SizeInt;
begin
  Result := True;
  Host := HttpHostAt(AArguments);
  if Host <> nil then begin
    Host.Lock.Enter;
    try
      for I := 0 to Host.Waiting.Count - 1 do
        THttpPending(Host.Waiting[I]).Done.SetEvent;
    finally
      Host.Lock.Leave;
    end;
    Host.StopRequested := True;
    Host.WaitFor;
    Host.Free;
    HttpHosts[TextInt(AArguments, 0)] := nil;
  end;
  AResult := SysBool(AVM, Host <> nil);
end;

procedure RegisterStdHTTP(AVM: TTopazVirtualMachineBase);
var
  VM: TTopazXVirtualMachine;
  S, I, B, SA: TTopazXType;
begin
  VM := TTopazXVirtualMachine(AVM);
  S := VM.BasicTypeByKind(okUnicodeString);
  I := VM.BasicTypeByKind(okInt64);
  B := VM.BasicTypeByKind(okBoolean);
  SA := TTopazXType(VM.GetGlobalType(Hash('ARRAY(UNICODESTRING)')));
  SysAddFunc(AVM, 'CORE.HTTP', 'LISTEN', @HttpListen, ['PORT', 'ROOT'], [I, S], I);
  SysAddFunc(AVM, 'CORE.HTTP', 'NEXT', @HttpNext, ['HANDLE'], [I], SA);
  SysAddFunc(AVM, 'CORE.HTTP', 'RESPOND', @HttpRespond, ['HANDLE', 'ID', 'STATUS', 'CONTENTTYPE', 'BODY'], [I, I, I, S, S], B);
  SysAddFunc(AVM, 'CORE.HTTP', 'STOP', @HttpStop, ['HANDLE'], [I], B);
end;
