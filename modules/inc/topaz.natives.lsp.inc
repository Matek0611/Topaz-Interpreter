{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type

  { TTopazLSPStream }

  TTopazLSPStream = class(TStream)
  private
    FHandle: TTopazStreamHandle;
    procedure RequireOpen;
  public
    constructor Create(AHandle: TTopazStreamHandle);
    destructor Destroy; override;
    function Read(var Buffer; Count: LongInt): LongInt; override;
    function Write(const Buffer; Count: LongInt): LongInt; override;
    function Seek(const Offset: Int64; Origin: TSeekOrigin): Int64; override;
  end;

  { TTopazLSPPeerKind }

  TTopazLSPPeerKind = (lpRequest, lpConnection, lpClient);

  { TTopazLSPPeerData }

  TTopazLSPPeerData = class(TTopazXObjectTypData)
  public
    Request: TTopazLSPRequest;
    Connection: TTopazLSPRpcConnection;
    Client: TTopazLSPClient;
    Disposed: Boolean;
    destructor Destroy; override;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TTopazXTypeLSPPeer }

  TTopazXTypeLSPPeer = class(TTopazXTypeComponent)
  private
    FPeerKind: TTopazLSPPeerKind;
  public
    constructor Create(AVM: TTopazXVirtualMachine; AKind: TTopazLSPPeerKind); reintroduce;
    procedure Setup; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function DefaultValue: TTopazXObject; override;
  end;

  { TTopazLSPServerData }

  TTopazLSPServerData = class(TTopazXObjectTypData)
  public
    Server: TTopazLSPServer;
    Disposed: Boolean;
    destructor Destroy; override;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TTopazXTypeLSPServer }

  TTopazXTypeLSPServer = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;
    procedure Setup; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function DefaultValue: TTopazXObject; override;
  end;

{ TTopazLSPStream }

constructor TTopazLSPStream.Create(AHandle: TTopazStreamHandle);
begin
  inherited Create;
  if (AHandle = nil) or AHandle.Closed then
    raise EStreamError.Create('An open LSP stream is required.');
  AHandle.AddReference;
  FHandle := AHandle;
end;

destructor TTopazLSPStream.Destroy;
begin
  if FHandle <> nil then
    FHandle.ReleaseReference;
  inherited Destroy;
end;

procedure TTopazLSPStream.RequireOpen;
begin
  if (FHandle = nil) or FHandle.Closed then
    raise EStreamError.Create('LSP stream was closed.');
end;

function TTopazLSPStream.Read(var Buffer; Count: LongInt): LongInt;
begin
  RequireOpen;
  Result := FHandle.Stream.Read(Buffer, Count);
end;

function TTopazLSPStream.Write(const Buffer; Count: LongInt): LongInt;
begin
  RequireOpen;
  Result := FHandle.Stream.Write(Buffer, Count);
end;

function TTopazLSPStream.Seek(const Offset: Int64; Origin: TSeekOrigin): Int64;
begin
  RequireOpen;
  Result := FHandle.Stream.Seek(Offset, Origin);
end;

{ TTopazLSPPeerData }

destructor TTopazLSPPeerData.Destroy;
begin
  Client.Free;
  if Request <> nil then
    Request.ReleaseReference;
  if Connection <> nil then
    Connection.ReleaseReference;
  inherited Destroy;
end;

function TTopazLSPPeerData.Clone(ANewHost: TTopazXObject): TTopazXObjectTypData;
var
  Data: TTopazLSPPeerData;
begin
  if (Request <> nil) or (Connection <> nil) or (Client <> nil) then
    raise EInvalidOperation.Create('Active LSP components cannot be cloned.');
  Data := TTopazLSPPeerData.Create(ANewHost);
  Data.Disposed := Disposed;
  Result := Data;
end;

procedure LSPNativeError(AVM: TTopazVirtualMachineBase; E: Exception);
begin
  RaiseAssertionFailure(AVM, 'Lsp: ' + UnicodeString(E.Message));
end;

function LSPPeerOf(AVM: TTopazVirtualMachineBase;
  AObject: TTopazXObject): TTopazLSPPeerData;
begin
  if not (AObject.TypData is TTopazLSPPeerData) then
    RaiseAssertionFailure(AVM, 'Expected an Lsp component.');
  Result := TTopazLSPPeerData(AObject.TypData);
  if Result.Disposed then
    RaiseAssertionFailure(AVM, 'Lsp component has been disposed.');
end;

function LSPConnectionOf(AVM: TTopazVirtualMachineBase;
  AObject: TTopazXObject): TTopazLSPRpcConnection;
begin
  Result := LSPPeerOf(AVM, AObject).Connection;
  if Result = nil then
    RaiseAssertionFailure(AVM, 'Lsp.Connection is uninitialized.');
end;

function LSPClientOf(AVM: TTopazVirtualMachineBase;
  AObject: TTopazXObject): TTopazLSPClient;
begin
  Result := LSPPeerOf(AVM, AObject).Client;
  if Result = nil then
    RaiseAssertionFailure(AVM, 'Lsp.Client is uninitialized.');
end;

function LSPRequestOf(AVM: TTopazVirtualMachineBase;
  AObject: TTopazXObject): TTopazLSPRequest;
begin
  Result := LSPPeerOf(AVM, AObject).Request;
  if Result = nil then
    RaiseAssertionFailure(AVM, 'Lsp.Request is uninitialized.');
end;

function LSPJsonOf(AVM: TTopazVirtualMachineBase; AObject: TTopazXObject): TJSONData;
begin
  Result := TResourceJsonDocumentData(AObject.TypData).Root;
  if Result = nil then
    RaiseAssertionFailure(AVM, 'Lsp requires an initialized Json.Document.');
end;

function LSPJsonResult(AVM: TTopazVirtualMachineBase; AValue: TJSONData): TTopazXObject;
var
  VM: TTopazXVirtualMachine;
begin
  VM := TTopazXVirtualMachine(AVM);
  try
    Result := TTopazXObject.New(VM, VM.Modules[Hash('CORE.JSON')].Types[Hash('DOCUMENT')]);
  except
    AValue.Free;
    raise;
  end;
  TResourceJsonDocumentData(Result.TypData).Root := AValue;
end;

function LSPRequestResult(AVM: TTopazVirtualMachineBase;
  ARequest: TTopazLSPRequest): TTopazXObject;
var
  VM: TTopazXVirtualMachine;
begin
  VM := TTopazXVirtualMachine(AVM);
  try
    Result := TTopazXObject.New(VM, VM.Modules[Hash('CORE.LSP')].Types[Hash('REQUEST')]);
  except
    ARequest.ReleaseReference;
    raise;
  end;
  TTopazLSPPeerData(Result.TypData).Request := ARequest;
end;

function LSPConnectionNew(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Data: TTopazLSPPeerData;
  Input, Output: TTopazLSPStream;
  Transferred: Boolean;
begin
  Data := LSPPeerOf(AVM, AArguments[0]);
  if Data.Connection <> nil then
    RaiseAssertionFailure(AVM, 'Lsp.Connection is already initialized.');
  Input := nil;
  Output := nil;
  Transferred := False;
  try
    Input := TTopazLSPStream.Create(StreamHandle(AVM, AArguments[1]));
    Output := TTopazLSPStream.Create(StreamHandle(AVM, AArguments[2]));
    Transferred := True;
    Data.Connection := TTopazLSPRpcConnection.Create(Input, Output, True);
  finally
    if not Transferred then begin
      Input.Free;
      Output.Free;
    end;
  end;
  AResult := AArguments[0];
  Result := True;
end;

function LSPClientNew(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Data: TTopazLSPPeerData;
begin
  Data := LSPPeerOf(AVM, AArguments[0]);
  if Data.Client <> nil then
    RaiseAssertionFailure(AVM, 'Lsp.Client is already initialized.');
  try
    Data.Client := TTopazLSPClient.Create(LSPConnectionOf(AVM, AArguments[1]));
  except
    on E: ETopazLSPProtocolError do
      LSPNativeError(AVM, E);
  end;
  AResult := AArguments[0];
  Result := True;
end;

function LSPPeerDispose(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Data: TTopazLSPPeerData;
begin
  Data := TTopazLSPPeerData(AArguments[0].TypData);
  FreeAndNil(Data.Client);
  if Data.Request <> nil then begin
    Data.Request.ReleaseReference;
    Data.Request := nil;
  end;
  if Data.Connection <> nil then begin
    Data.Connection.Close;
    Data.Connection.ReleaseReference;
    Data.Connection := nil;
  end;
  Data.Disposed := True;
  Result := True;
end;

function LSPPeerRequest(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Data: TTopazLSPPeerData;
  Request: TTopazLSPRequest;
begin
  Data := LSPPeerOf(AVM, AArguments[0]);
  try
    if Data.Client <> nil then
      Request := Data.Client.Request(TextArg(AArguments, 1), LSPJsonOf(AVM, AArguments[2]))
    else
      Request := LSPConnectionOf(AVM, AArguments[0]).Request(
        TextArg(AArguments, 1), LSPJsonOf(AVM, AArguments[2]));
    AResult := LSPRequestResult(AVM, Request);
  except
    on E: ETopazLSPProtocolError do
      LSPNativeError(AVM, E);
    on E: EStreamError do
      LSPNativeError(AVM, E);
  end;
  Result := True;
end;

function LSPConnectionNotify(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  try
    LSPConnectionOf(AVM, AArguments[0]).Notify(
      TextArg(AArguments, 1), LSPJsonOf(AVM, AArguments[2]));
  except
    on E: ETopazLSPProtocolError do
      LSPNativeError(AVM, E);
    on E: EStreamError do
      LSPNativeError(AVM, E);
  end;
  Result := True;
end;

function LSPPeerPump(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Data: TTopazLSPPeerData;
  Pumped: Boolean;
begin
  Data := LSPPeerOf(AVM, AArguments[0]);
  try
    if Data.Client <> nil then
      Pumped := Data.Client.Pump
    else
      Pumped := LSPConnectionOf(AVM, AArguments[0]).Pump;
    AResult := SysBool(AVM, Pumped);
  except
    on E: ETopazLSPProtocolError do
      LSPNativeError(AVM, E);
    on E: EStreamError do
      LSPNativeError(AVM, E);
  end;
  Result := True;
end;

function LSPConnectionReceive(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Message: TJSONData;
begin
  Message := LSPConnectionOf(AVM, AArguments[0]).Receive;
  if Message = nil then
    Message := TJSONNull.Create;
  AResult := LSPJsonResult(AVM, Message);
  Result := True;
end;

function LSPConnectionRespond(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Request: TJSONData;
begin
  Request := LSPJsonOf(AVM, AArguments[1]);
  if not (Request is TJSONObject) then
    RaiseAssertionFailure(AVM, 'Lsp.Respond requires a request object.');
  try
    LSPConnectionOf(AVM, AArguments[0]).Respond(
      TJSONObject(Request), LSPJsonOf(AVM, AArguments[2]));
  except
    on E: ETopazLSPProtocolError do
      LSPNativeError(AVM, E);
    on E: EStreamError do
      LSPNativeError(AVM, E);
  end;
  Result := True;
end;

function LSPConnectionReject(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Request: TJSONData;
  Code: Int64;
begin
  Request := LSPJsonOf(AVM, AArguments[1]);
  Code := TextInt(AArguments, 2);
  if not (Request is TJSONObject) or (Code < Low(Integer)) or (Code > High(Integer)) then
    RaiseAssertionFailure(AVM, 'Lsp.Reject requires a request object and an LSP integer code.');
  try
    LSPConnectionOf(AVM, AArguments[0]).Reject(TJSONObject(Request),
      Integer(Code), TextArg(AArguments, 3));
  except
    on E: ETopazLSPProtocolError do
      LSPNativeError(AVM, E);
    on E: EStreamError do
      LSPNativeError(AVM, E);
  end;
  Result := True;
end;

function LSPConnectionClosed(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  AResult := SysBool(AVM, LSPConnectionOf(AVM, AArguments[0]).Closed);
  Result := True;
end;

function LSPRequestState(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
const
  Names: array[TTopazLSPRequestState] of UnicodeString = ('Pending', 'Succeeded', 'Failed');
begin
  AResult := SysStr(AVM, Names[LSPRequestOf(AVM, AArguments[0]).State]);
  Result := True;
end;

function LSPRequestID(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  AResult := SysInt(AVM, LSPRequestOf(AVM, AArguments[0]).ID);
  Result := True;
end;

function LSPRequestCancelRequested(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  AResult := SysBool(AVM, LSPRequestOf(AVM, AArguments[0]).CancelRequested);
  Result := True;
end;

function LSPRequestCancel(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  try
    LSPRequestOf(AVM, AArguments[0]).Cancel;
  except
    on E: ETopazLSPProtocolError do
      LSPNativeError(AVM, E);
    on E: EStreamError do
      LSPNativeError(AVM, E);
  end;
  Result := True;
end;

function LSPRequestResponse(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  try
    AResult := LSPJsonResult(AVM, LSPRequestOf(AVM, AArguments[0]).Response);
  except
    on E: ETopazLSPProtocolError do
      LSPNativeError(AVM, E);
  end;
  Result := True;
end;

function LSPRequestValue(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  try
    AResult := LSPJsonResult(AVM, LSPRequestOf(AVM, AArguments[0]).ResultValue);
  except
    on E: ETopazLSPProtocolError do
      LSPNativeError(AVM, E);
  end;
  Result := True;
end;

function LSPRequestError(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  AResult := SysStr(AVM, LSPRequestOf(AVM, AArguments[0]).Error);
  Result := True;
end;

function LSPClientInitialize(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Params: TJSONData;
begin
  Params := LSPJsonOf(AVM, AArguments[1]);
  if not (Params is TJSONObject) then
    RaiseAssertionFailure(AVM, 'Lsp.Client.Initialize requires an object.');
  try
    AResult := LSPRequestResult(AVM,
      LSPClientOf(AVM, AArguments[0]).Initialize(TJSONObject(Params)));
  except
    on E: ETopazLSPProtocolError do
      LSPNativeError(AVM, E);
    on E: EStreamError do
      LSPNativeError(AVM, E);
  end;
  Result := True;
end;

function LSPClientShutdown(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  try
    AResult := LSPRequestResult(AVM, LSPClientOf(AVM, AArguments[0]).Shutdown);
  except
    on E: ETopazLSPProtocolError do
      LSPNativeError(AVM, E);
    on E: EStreamError do
      LSPNativeError(AVM, E);
  end;
  Result := True;
end;

function LSPClientExit(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  try
    LSPClientOf(AVM, AArguments[0]).Exit;
  except
    on E: ETopazLSPProtocolError do
      LSPNativeError(AVM, E);
    on E: EStreamError do
      LSPNativeError(AVM, E);
  end;
  Result := True;
end;

function LSPClientState(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
const
  Names: array[TTopazLSPClientState] of UnicodeString =
    ('Created', 'Initializing', 'Running', 'ShuttingDown', 'Shutdown', 'Closed', 'Failed');
begin
  try
    AResult := SysStr(AVM, Names[LSPClientOf(AVM, AArguments[0]).State]);
  except
    on E: ETopazLSPProtocolError do
      LSPNativeError(AVM, E);
    on E: EStreamError do
      LSPNativeError(AVM, E);
  end;
  Result := True;
end;

function LSPClientCapabilities(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  try
    AResult := LSPJsonResult(AVM, LSPClientOf(AVM, AArguments[0]).Capabilities);
  except
    on E: ETopazLSPProtocolError do
      LSPNativeError(AVM, E);
    on E: EStreamError do
      LSPNativeError(AVM, E);
  end;
  Result := True;
end;

function LSPClientOpenDocument(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Version: Int64;
begin
  Version := TextInt(AArguments, 4);
  if (Version < Low(Integer)) or (Version > High(Integer)) then
    RaiseAssertionFailure(AVM, 'Lsp document version must be an LSP integer.');
  try
    LSPClientOf(AVM, AArguments[0]).OpenDocument(TextArg(AArguments, 1),
      TextArg(AArguments, 2), TextArg(AArguments, 3), Integer(Version));
  except
    on E: ETopazLSPProtocolError do
      LSPNativeError(AVM, E);
    on E: EStreamError do
      LSPNativeError(AVM, E);
  end;
  Result := True;
end;

function LSPClientChangeDocument(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Version: Int64;
  Changes: TJSONData;
begin
  Version := TextInt(AArguments, 2);
  Changes := LSPJsonOf(AVM, AArguments[3]);
  if (Version < Low(Integer)) or (Version > High(Integer)) or not (Changes is TJSONArray) then
    RaiseAssertionFailure(AVM, 'Lsp.ChangeDocument requires an LSP version and a changes array.');
  try
    LSPClientOf(AVM, AArguments[0]).ChangeDocument(
      TextArg(AArguments, 1), Integer(Version), TJSONArray(Changes));
  except
    on E: ETopazLSPProtocolError do
      LSPNativeError(AVM, E);
    on E: EStreamError do
      LSPNativeError(AVM, E);
  end;
  Result := True;
end;

function LSPClientCloseDocument(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  try
    LSPClientOf(AVM, AArguments[0]).CloseDocument(TextArg(AArguments, 1));
  except
    on E: ETopazLSPProtocolError do
      LSPNativeError(AVM, E);
    on E: EStreamError do
      LSPNativeError(AVM, E);
  end;
  Result := True;
end;

{ TTopazXTypeLSPPeer }

constructor TTopazXTypeLSPPeer.Create(AVM: TTopazXVirtualMachine; AKind: TTopazLSPPeerKind);
const
  Names: array[TTopazLSPPeerKind] of UnicodeString = ('Request', 'Connection', 'Client');
begin
  inherited Create;
  FVM := AVM;
  FPeerKind := AKind;
  SourceName := Names[AKind];
  FCustomName := TopazUpperCase(SourceName);
end;

procedure TTopazXTypeLSPPeer.Setup;
var
  S, I, B, D, R, C: TTopazXType;
begin
  inherited Setup;
  S := VM.BasicTypeByKind(okUnicodeString);
  I := VM.BasicTypeByKind(okInt64);
  B := VM.BasicTypeByKind(okBoolean);
  D := VM.Modules[Hash('CORE.JSON')].Types[Hash('DOCUMENT')];
  NativeMethod(Self, 'Dispose', @LSPPeerDispose, nil, [], []);
  case FPeerKind of
    lpRequest: begin
      NativeMethod(Self, 'Cancel', @LSPRequestCancel, nil, [], []);
      NativeProperty(VM, Self, 'Id', I, @LSPRequestID, nil);
      NativeProperty(VM, Self, 'State', S, @LSPRequestState, nil);
      NativeProperty(VM, Self, 'CancelRequested', B, @LSPRequestCancelRequested, nil);
      NativeProperty(VM, Self, 'Response', D, @LSPRequestResponse, nil);
      NativeProperty(VM, Self, 'Value', D, @LSPRequestValue, nil);
      NativeProperty(VM, Self, 'Error', S, @LSPRequestError, nil);
    end;
    lpConnection: begin
      R := VM.Modules[Hash('CORE.LSP')].Types[Hash('REQUEST')];
      NativeMethod(Self, 'New', @LSPConnectionNew, Self, ['Input', 'Output'],
        [VM.BasicTypeByKind(okAuto), VM.BasicTypeByKind(okAuto)], 0, True);
      NativeMethod(Self, 'Request', @LSPPeerRequest, R, ['MethodName', 'Params'], [S, D]);
      NativeMethod(Self, 'Notify', @LSPConnectionNotify, nil, ['MethodName', 'Params'], [S, D]);
      NativeMethod(Self, 'Pump', @LSPPeerPump, B, [], []);
      NativeMethod(Self, 'Receive', @LSPConnectionReceive, D, [], []);
      NativeMethod(Self, 'Respond', @LSPConnectionRespond, nil, ['Request', 'Value'], [D, D]);
      NativeMethod(Self, 'Reject', @LSPConnectionReject, nil,
        ['Request', 'Code', 'Reason'], [D, I, S]);
      NativeProperty(VM, Self, 'Closed', B, @LSPConnectionClosed, nil);
    end;
    lpClient: begin
      R := VM.Modules[Hash('CORE.LSP')].Types[Hash('REQUEST')];
      C := VM.Modules[Hash('CORE.LSP')].Types[Hash('CONNECTION')];
      NativeMethod(Self, 'New', @LSPClientNew, Self, ['Connection'], [C], 0, True);
      NativeMethod(Self, 'Initialize', @LSPClientInitialize, R, ['Params'], [D]);
      NativeMethod(Self, 'Shutdown', @LSPClientShutdown, R, [], []);
      NativeMethod(Self, 'Finish', @LSPClientExit, nil, [], []);
      NativeMethod(Self, 'Request', @LSPPeerRequest, R, ['MethodName', 'Params'], [S, D]);
      NativeMethod(Self, 'Pump', @LSPPeerPump, B, [], []);
      NativeMethod(Self, 'OpenDocument', @LSPClientOpenDocument, nil,
        ['Uri', 'LanguageId', 'Text', 'Version'], [S, S, S, I]);
      NativeMethod(Self, 'ChangeDocument', @LSPClientChangeDocument, nil,
        ['Uri', 'Version', 'Changes'], [S, I, D]);
      NativeMethod(Self, 'CloseDocument', @LSPClientCloseDocument, nil, ['Uri'], [S]);
      NativeProperty(VM, Self, 'State', S, @LSPClientState, nil);
      NativeProperty(VM, Self, 'Capabilities', D, @LSPClientCapabilities, nil);
    end;
  end;
end;

procedure TTopazXTypeLSPPeer.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);
  AObject.TypData := TTopazLSPPeerData.Create(AObject);
end;

procedure TTopazXTypeLSPPeer.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;
  inherited FinalizeObject(AObject);
end;

function TTopazXTypeLSPPeer.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

{ TTopazLSPServerData }

destructor TTopazLSPServerData.Destroy;
begin
  Server.Free;
  inherited Destroy;
end;

function TTopazLSPServerData.Clone(ANewHost: TTopazXObject): TTopazXObjectTypData;
var
  Data: TTopazLSPServerData;
begin
  if Server <> nil then
    raise EInvalidOperation.Create('An active LSP server cannot be cloned.');
  Data := TTopazLSPServerData.Create(ANewHost);
  Data.Disposed := Disposed;
  Result := Data;
end;

function LSPServerOf(AVM: TTopazVirtualMachineBase;
  AObject: TTopazXObject): TTopazLSPServer;
var
  Data: TTopazLSPServerData;
begin
  Data := TTopazLSPServerData(AObject.TypData);
  if Data.Disposed then
    RaiseAssertionFailure(AVM, 'Lsp.Server has been disposed.');
  if Data.Server = nil then
    Data.Server := TTopazLSPServer.Create;
  Result := Data.Server;
end;

function LSPServerNew(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Data: TTopazLSPServerData;
begin
  Data := TTopazLSPServerData(AArguments[0].TypData);
  if Data.Disposed or (Data.Server <> nil) then
    RaiseAssertionFailure(AVM, 'Lsp.Server is disposed or already initialized.');
  if Length(AArguments) > 1 then
    Data.Server := TTopazLSPServer.Create(LSPConnectionOf(AVM, AArguments[1]));
  AResult := AArguments[0];
  Result := True;
end;

function LSPServerHandle(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Request, Reply: TResourceJsonDocumentData;
  Response: UnicodeString;
  VM: TTopazXVirtualMachine;
begin
  VM := TTopazXVirtualMachine(AVM);
  Request := TResourceJsonDocumentData(AArguments[1].TypData);
  if Request.Root = nil then
    RaiseAssertionFailure(AVM, 'Lsp.Server.Handle requires an initialized Json.Document.');
  Response := LSPServerOf(AVM, AArguments[0]).ProcessMessage(TopazUTF8Decode(Request.Root.AsJSON));
  AResult := TTopazXObject.New(VM, VM.Modules[Hash('CORE.JSON')].Types[Hash('DOCUMENT')]);
  Reply := TResourceJsonDocumentData(AResult.TypData);
  if Response = '' then
    Reply.Root := TJSONNull.Create
  else
    Reply.Root := TopazGetJSON(UTF8Encode(Response));
  Result := True;
end;

function LSPServerRun(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Server: TTopazLSPServer;
begin
  Server := LSPServerOf(AVM, AArguments[0]);
  try
    Server.Run;
  except
    on E: ETopazLSPProtocolError do
      RaiseAssertionFailure(AVM, 'Lsp.Server.Run: ' + UnicodeString(E.Message));
    on E: EStreamError do
      RaiseAssertionFailure(AVM, 'Lsp.Server.Run: ' + UnicodeString(E.Message));
  end;
  AResult := SysInt(AVM, Server.ExitCode);
  Result := True;
end;

function LSPServerState(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
const
  Names: array[TTopazLSPState] of UnicodeString =
    ('Created', 'Initializing', 'Running', 'Shutdown', 'Closed');
begin
  AResult := SysStr(AVM, Names[LSPServerOf(AVM, AArguments[0]).State]);
  Result := True;
end;

function LSPServerExitCode(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  AResult := SysInt(AVM, LSPServerOf(AVM, AArguments[0]).ExitCode);
  Result := True;
end;

function LSPServerDispose(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Data: TTopazLSPServerData;
begin
  Data := TTopazLSPServerData(AArguments[0].TypData);
  FreeAndNil(Data.Server);
  Data.Disposed := True;
  Result := True;
end;

{ TTopazXTypeLSPServer }

constructor TTopazXTypeLSPServer.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;
  FVM := AVM;
  FCustomName := 'SERVER';
  SourceName := 'Server';
end;

procedure TTopazXTypeLSPServer.Setup;
var
  DocumentType: TTopazXType;
begin
  inherited Setup;
  DocumentType := VM.Modules[Hash('CORE.JSON')].Types[Hash('DOCUMENT')];
  NativeMethod(Self, 'New', @LSPServerNew, Self, [], [], 0, True);
  NativeMethod(Self, 'New', @LSPServerNew, Self, ['Connection'],
    [VM.Modules[Hash('CORE.LSP')].Types[Hash('CONNECTION')]], 0, True);
  NativeMethod(Self, 'Handle', @LSPServerHandle, DocumentType,
    ['Envelope'], [DocumentType]);
  NativeMethod(Self, 'Run', @LSPServerRun, VM.BasicTypeByKind(okInt64), [], []);
  NativeMethod(Self, 'Dispose', @LSPServerDispose, nil, [], []);
  NativeProperty(VM, Self, 'State', VM.BasicTypeByKind(okUnicodeString),
    @LSPServerState, nil);
  NativeProperty(VM, Self, 'ExitCode', VM.BasicTypeByKind(okInt64),
    @LSPServerExitCode, nil);
end;

procedure TTopazXTypeLSPServer.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);
  AObject.TypData := TTopazLSPServerData.Create(AObject);
end;

procedure TTopazXTypeLSPServer.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;
  inherited FinalizeObject(AObject);
end;

function TTopazXTypeLSPServer.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

procedure RegisterLSPComponents(AVM: TTopazVirtualMachineBase);
var
  VM: TTopazXVirtualMachine;
  Typ: TTopazXTypeLSPServer;
  Peer: TTopazXTypeLSPPeer;
  Kind: TTopazLSPPeerKind;
begin
  VM := TTopazXVirtualMachine(AVM);
  for Kind := Low(TTopazLSPPeerKind) to High(TTopazLSPPeerKind) do begin
    Peer := TTopazXTypeLSPPeer.Create(VM, Kind);
    Peer.Setup;
    VM.Modules[Hash('CORE.LSP')].AddType(Peer);
  end;
  Typ := TTopazXTypeLSPServer.Create(VM);
  Typ.Setup;
  VM.Modules[Hash('CORE.LSP')].AddType(Typ);
end;
