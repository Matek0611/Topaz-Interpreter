{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type

  { TNetJob }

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

{ TNetJob }

constructor TNetJob.Create(const AMethod, AUrl, ABody: String; AHeaders: TStringList);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  Method := AMethod;
  Url := AUrl;
  Body := ABody;
  Headers := TStringList.Create;
  if AHeaders <> nil then
    Headers.AddStrings(AHeaders);
  Status := -1;
end;

destructor TNetJob.Destroy;
begin
  Headers.Free;
  inherited Destroy;
end;

procedure TNetJob.Execute;
var
  Res: THttpClientResult;
begin
  Res.Headers := nil;
  try
    try
      Res := HttpRequest(Method, Url, Headers, RawByteString(Body), 20000, 10);
      Status := Res.Status;
      ResponseBody := Res.Body;
      ResponseHeaders := RawByteString('HTTP/1.1 ' + IntToStr(Res.Status) + ' ' + Res.Reason + LineEnding +
        Res.Headers.Text);
      if (DownloadPath <> '') and (Status >= 200) and (Status < 300) then
        SysWriteFile(DownloadPath, Res.Body, False);
    except
      on E: Exception do begin
        Status := -1;
        ResponseBody := RawByteString(E.Message);
      end;
    end;
  finally
    Res.Headers.Free;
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
    if Pos(':', Items[I]) > 0 then
      Result.Add(Items[I]);
end;

function NetResultArray(AVM: TTopazVirtualMachineBase; AJob: TNetJob): TTopazXObject;
begin
  Result := SysStringArray(AVM, [UnicodeString(IntToStr(AJob.Status)), TopazUTF8Decode(AJob.ResponseBody),
    TopazUTF8Decode(AJob.ResponseHeaders)]);
end;

procedure NetWaitJob(AVM: TTopazVirtualMachineBase; AJob: TNetJob);
var
  Depth: SizeInt;
begin
  Depth := TTopazXVirtualMachine(AVM).BeginBlocking;
  try
    AJob.WaitFor;
  finally
    TTopazXVirtualMachine(AVM).EndBlocking(Depth);
  end;
end;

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
    NetWaitJob(AVM, Job);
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
    NetWaitJob(AVM, Job);
    AResult := SysBool(AVM, (Job.Status >= 200) and (Job.Status < 300));
  finally
    Job.Free;
  end;
end;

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
  if (Handle >= 0) and (Handle <= High(NetJobs)) then
    Result := NetJobs[Handle]
  else
    Result := nil;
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
    NetWaitJob(AVM, Job);
    Job.Free;
    NetJobs[TextInt(AArguments, 0)] := nil;
  end;
  AResult := SysBool(AVM, Job <> nil);
end;

function NetVerifyCertificates(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  HttpVerifyCertificates := TextInt(AArguments, 0) <> 0;
  AResult := SysBool(AVM, HttpVerifyCertificates);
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
  SysAddFunc(AVM, 'CORE.NET', 'REQUEST', @NetRequest, ['METHOD', 'URL', 'HEADERS', 'BODY'], [S, S, SA, S],
    SA);
  SysAddFunc(AVM, 'CORE.NET', 'DOWNLOAD', @NetDownload, ['URL', 'PATH'], [S, S], B);
  SysAddFunc(AVM, 'CORE.NET', 'START', @NetStart, ['METHOD', 'URL', 'HEADERS', 'BODY'], [S, S, SA, S], I);
  SysAddFunc(AVM, 'CORE.NET', 'ISDONE', @NetIsDone, ['HANDLE'], [I], B);
  SysAddFunc(AVM, 'CORE.NET', 'RESPONSE', @NetResult, ['HANDLE'], [I], SA);
  SysAddFunc(AVM, 'CORE.NET', 'RELEASE', @NetRelease, ['HANDLE'], [I], B);
  SysAddFunc(AVM, 'CORE.NET', 'VERIFY', @NetVerifyCertificates, ['ENABLED'], [I], B);
end;

type

  { THttpPending }

  THttpPending = class
    Id: Integer;
    Method, Path, Query: String;
    Body: RawByteString;
    RequestHeaders: String;
    Done: TEvent;
    Status: Integer;
    ContentType, Content: RawByteString;
    ExtraHeaders: TStringList;
    constructor Create;
    destructor Destroy; override;
  end;

  { THttpHost }

  THttpHost = class
  public
    Server: THttpServer;
    Root: String;
    Lock: TCriticalSection;
    Pend: TList;
    Waiting: TList;
    NextId: Integer;
    Arrived: TEvent;
    constructor Create(const ARoot: String);
    destructor Destroy; override;
    function Start(APort: Word; ASecure: Boolean; const ACert, AKey, APassword: String): String;
    procedure Handle(var ARequest: THttpRequestInfo; var AResponse: THttpResponseInfo);
    function MimeOf(const AFile: String): String;
  end;

var
  HttpHosts: array of THttpHost = nil;

{ THttpPending }

constructor THttpPending.Create;
begin
  Done := TEvent.Create(nil, True, False, '');
  ExtraHeaders := TStringList.Create;
  Status := 200;
  ContentType := 'text/plain; charset=utf-8';
end;

destructor THttpPending.Destroy;
begin
  ExtraHeaders.Free;
  Done.Free;
  inherited Destroy;
end;

{ THttpHost }

constructor THttpHost.Create(const ARoot: String);
begin
  inherited Create;
  Lock := TCriticalSection.Create;
  Pend := TList.Create;
  Waiting := TList.Create;
  Arrived := TEvent.Create(nil, False, False, '');
  Root := ARoot;
end;

destructor THttpHost.Destroy;
begin
  Server.Free;
  Pend.Free;
  Waiting.Free;
  Arrived.Free;
  Lock.Free;
  inherited Destroy;
end;

function THttpHost.Start(APort: Word; ASecure: Boolean; const ACert, AKey, APassword: String): String;
var
  Creds: TTopazTlsCredentials;
begin
  Result := '';
  Creds := nil;
  try
    if ASecure then
      Creds := TlsServerCredentials(ACert, AKey, APassword);
    Server := THttpServer.Create(APort, @Handle, Creds);
    Creds := nil;
    Server.Start;
    if not Server.WaitReady(5000) then
      Result := 'The server did not start in time'
    else
      Result := Server.Failure;
  except
    on E: Exception do begin
      Creds.Free;
      Result := E.Message;
    end;
  end;
end;

function THttpHost.MimeOf(const AFile: String): String;
var
  Ext: String;
begin
  Ext := LowerCase(ExtractFileExt(AFile));
  if (Ext = '.html') or (Ext = '.htm') then
    Result := 'text/html; charset=utf-8'
  else if Ext = '.css' then
    Result := 'text/css; charset=utf-8'
  else if Ext = '.js' then
    Result := 'text/javascript; charset=utf-8'
  else if Ext = '.json' then
    Result := 'application/json; charset=utf-8'
  else if Ext = '.svg' then
    Result := 'image/svg+xml'
  else if Ext = '.png' then
    Result := 'image/png'
  else if (Ext = '.jpg') or (Ext = '.jpeg') then
    Result := 'image/jpeg'
  else if Ext = '.gif' then
    Result := 'image/gif'
  else if Ext = '.ico' then
    Result := 'image/x-icon'
  else if Ext = '.txt' then
    Result := 'text/plain; charset=utf-8'
  else
    Result := 'application/octet-stream';
end;

procedure THttpHost.Handle(var ARequest: THttpRequestInfo; var AResponse: THttpResponseInfo);
var
  Rel, Full, Base: String;
  Raw: RawByteString;
  Pending: THttpPending;
begin
  if (Root <> '') and ((ARequest.Method = 'GET') or (ARequest.Method = 'HEAD')) then begin
    Rel := ARequest.Path;
    if (Rel = '') or (Rel[Length(Rel)] = '/') then
      Rel := Rel + 'index.html';
    Base := IncludeTrailingPathDelimiter(ExpandFileName(Root));
    Full := ExpandFileName(Base + StringReplace(Copy(Rel, 2, MaxInt), '/', DirectorySeparator,
      [rfReplaceAll]));
    if (Copy(Full, 1, Length(Base)) = Base) and FileExists(Full) and SysReadFile(Full, Raw) then begin
      AResponse.Status := 200;
      AResponse.Headers.Add('Content-Type: ' + MimeOf(Full));
      AResponse.Body := Raw;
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
      Pending.Path := ARequest.Path;
      Pending.Query := ARequest.Query;
      Pending.Body := ARequest.Body;
      Pending.RequestHeaders := StringReplace(ARequest.Headers.Text, #13#10, #10, [rfReplaceAll]);
      Pend.Add(Pending);
      Waiting.Add(Pending);
      Arrived.SetEvent;
    finally
      Lock.Leave;
    end;
    if Pending.Done.WaitFor(30000) = wrSignaled then begin
      AResponse.Status := Pending.Status;
      if Pending.ContentType <> '' then
        AResponse.Headers.Add('Content-Type: ' + Pending.ContentType);
      AResponse.Headers.AddStrings(Pending.ExtraHeaders);
      AResponse.Body := Pending.Content;
    end else begin
      AResponse.Status := 504;
      AResponse.Body := 'No handler answered in time.';
    end;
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

function HttpHostAt(const AArgs: TTopazXObjectArray): THttpHost;
var
  Handle: Int64;
begin
  Handle := TextInt(AArgs, 0);
  if (Handle >= 0) and (Handle <= High(HttpHosts)) then
    Result := HttpHosts[Handle]
  else
    Result := nil;
end;

function HttpStartHost(AVM: TTopazVirtualMachineBase; AHost: THttpHost; APort: Word;
  ASecure: Boolean; const ACert, AKey, APassword: String): TTopazXObject;
var
  Slot, I: SizeInt;
begin
  if AHost.Start(APort, ASecure, ACert, AKey, APassword) <> '' then begin
    AHost.Free;
    exit(SysInt(AVM, -1));
  end;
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
  HttpHosts[Slot] := AHost;
  Result := SysInt(AVM, Slot);
end;

function HttpListen(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := HttpStartHost(AVM, THttpHost.Create(SysPath(AArguments, 1)), Word(TextInt(AArguments, 0)),
    False, '', '', '');
end;

function HttpListenTls(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := HttpStartHost(AVM, THttpHost.Create(SysPath(AArguments, 1)), Word(TextInt(AArguments, 0)),
    True, SysPath(AArguments, 2), SysPath(AArguments, 3), String(SysUtf8(AArguments, 4)));
end;

function HttpTake(AVM: TTopazVirtualMachineBase; AHost: THttpHost): TTopazXObject;
var
  Pending: THttpPending;
begin
  Result := nil;
  AHost.Lock.Enter;
  try
    if AHost.Pend.Count > 0 then begin
      Pending := THttpPending(AHost.Pend[0]);
      AHost.Pend.Delete(0);
      Result := SysStringArray(AVM, [UnicodeString(IntToStr(Pending.Id)), TopazUTF8Decode(Pending.Method),
        TopazUTF8Decode(Pending.Path), TopazUTF8Decode(Pending.Query), TopazUTF8Decode(String(Pending.Body)),
        TopazUTF8Decode(Pending.RequestHeaders)]);
    end;
  finally
    AHost.Lock.Leave;
  end;
end;

function HttpNext(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Host: THttpHost;
begin
  Result := True;
  AResult := nil;
  Host := HttpHostAt(AArguments);
  if Host <> nil then
    AResult := HttpTake(AVM, Host);
  if AResult = nil then
    AResult := SysStringArray(AVM, []);
end;

function HttpNextWait(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Host: THttpHost;
  Depth: SizeInt;
  Timeout: SizeInt;
begin
  Result := True;
  AResult := nil;
  Host := HttpHostAt(AArguments);
  if Host <> nil then begin
    AResult := HttpTake(AVM, Host);
    Timeout := TextInt(AArguments, 1);
    if (AResult = nil) and (Timeout > 0) then begin
      Depth := TTopazXVirtualMachine(AVM).BeginBlocking;
      try
        Host.Arrived.WaitFor(Cardinal(Timeout));
      finally
        TTopazXVirtualMachine(AVM).EndBlocking(Depth);
      end;
      AResult := HttpTake(AVM, Host);
    end;
  end;
  if AResult = nil then
    AResult := SysStringArray(AVM, []);
end;

function HttpDeliver(AHost: THttpHost; AId, AStatus: Int64; const AContentType: RawByteString;
  AHeaders: TStrings; const ABody: RawByteString): Boolean;
var
  I: SizeInt;
  Pending: THttpPending;
begin
  Result := False;
  if AHost = nil then
    exit;
  AHost.Lock.Enter;
  try
    for I := 0 to AHost.Waiting.Count - 1 do begin
      Pending := THttpPending(AHost.Waiting[I]);
      if Pending.Id = AId then begin
        Pending.Status := Integer(AStatus);
        Pending.ContentType := AContentType;
        if AHeaders <> nil then
          Pending.ExtraHeaders.AddStrings(AHeaders);
        Pending.Content := ABody;
        Pending.Done.SetEvent;
        Result := True;
        break;
      end;
    end;
  finally
    AHost.Lock.Leave;
  end;
end;

function HttpRespond(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysBool(AVM, HttpDeliver(HttpHostAt(AArguments), TextInt(AArguments, 1),
    TextInt(AArguments, 2), SysUtf8(AArguments, 3), nil, SysUtf8(AArguments, 4)));
end;

function HttpRespondEx(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Headers: TStringList;
begin
  Result := True;
  Headers := NetHeaderList(AArguments[3]);
  try
    AResult := SysBool(AVM, HttpDeliver(HttpHostAt(AArguments), TextInt(AArguments, 1),
      TextInt(AArguments, 2), '', Headers, SysUtf8(AArguments, 4)));
  finally
    Headers.Free;
  end;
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
    Host.Server.Shutdown;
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
  SysAddFunc(AVM, 'CORE.HTTP', 'LISTENTLS', @HttpListenTls, ['PORT', 'ROOT', 'CERTFILE', 'KEYFILE',
    'KEYPASSWORD'], [I, S, S, S, S], I);
  SysAddFunc(AVM, 'CORE.HTTP', 'NEXT', @HttpNext, ['HANDLE'], [I], SA);
  SysAddFunc(AVM, 'CORE.HTTP', 'NEXTWAIT', @HttpNextWait, ['HANDLE', 'TIMEOUT'], [I, I], SA);
  SysAddFunc(AVM, 'CORE.HTTP', 'RESPOND', @HttpRespond, ['HANDLE', 'ID', 'STATUS', 'CONTENTTYPE', 'BODY'],
    [I, I, I, S, S], B);
  SysAddFunc(AVM, 'CORE.HTTP', 'RESPONDEX', @HttpRespondEx, ['HANDLE', 'ID', 'STATUS', 'HEADERS', 'BODY'],
    [I, I, I, SA, S], B);
  SysAddFunc(AVM, 'CORE.HTTP', 'STOP', @HttpStop, ['HANDLE'], [I], B);
end;
