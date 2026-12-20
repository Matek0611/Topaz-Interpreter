{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

unit Topaz.LSP.Rpc;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser, Topaz.LSP.Protocol, Topaz.ErrorMessages, Topaz.NativesAPI;

type

  { TTopazLSPRequestState }

  TTopazLSPRequestState = (lrPending, lrSucceeded, lrFailed);

  TTopazLSPRpcConnection = class;

  { TTopazLSPRequest }

  TTopazLSPRequest = class
  private
    FReferences: SizeInt;
    FConnection: TTopazLSPRpcConnection;
    FID: Integer;
    FState: TTopazLSPRequestState;
    FCancelRequested: Boolean;
    FResponse: TJSONObject;
    FError: UnicodeString;
    procedure Complete(AResponse: TJSONObject);
    procedure Fail(const AMessage: UnicodeString);
  public
    constructor Create(AConnection: TTopazLSPRpcConnection; AID: Integer);
    destructor Destroy; override;
    procedure AddReference;
    procedure ReleaseReference;
    procedure Cancel;
    function Response: TJSONObject;
    function ResultValue: TJSONData;
    property ID: Integer read FID;
    property State: TTopazLSPRequestState read FState;
    property CancelRequested: Boolean read FCancelRequested;
    property Error: UnicodeString read FError;
  end;

  { TTopazLSPMessageHandler }

  TTopazLSPMessageHandler = function(const AMessage: UnicodeString): UnicodeString of object;

  { TTopazLSPRpcConnection }

  TTopazLSPRpcConnection = class
  private
    FReferences: SizeInt;
    FTransport: TTopazLSPConnection;
    FPending, FMessages: TList;
    FInboundIDs: TStringList;
    FNextID: Integer;
    FClosed: Boolean;
    FHandler: TTopazLSPMessageHandler;
    procedure RequireOpen;
    procedure Send(AEnvelope: TJSONObject);
    procedure ProcessInbound(const AMessage: UnicodeString);
    procedure ForwardToHandler(const AMessage: UnicodeString);
    procedure Cancel(ARequest: TTopazLSPRequest);
    function FindPending(AID: Integer): SizeInt;
  public
    constructor Create(AInput, AOutput: TStream; AOwnsStreams: Boolean = False);
    destructor Destroy; override;
    procedure AddReference;
    procedure ReleaseReference;
    procedure Close(const AReason: UnicodeString = 'LSP connection closed.');
    function Request(const AMethod: UnicodeString; AParams: TJSONData): TTopazLSPRequest;
    procedure Notify(const AMethod: UnicodeString; AParams: TJSONData);
    procedure Respond(ARequest: TJSONObject; AResult: TJSONData);
    procedure Reject(ARequest: TJSONObject; ACode: Integer; const AMessage: UnicodeString);
    function Pump: Boolean;
    function Receive: TJSONObject;
    procedure AttachHandler(AHandler: TTopazLSPMessageHandler);
    procedure DetachHandler;
    property Closed: Boolean read FClosed;
  end;

function LSPValidID(AID: TJSONData): Boolean;

implementation

const
  MaxPending = 1024;
  MaxMessages = 1024;

function LSPValidID(AID: TJSONData): Boolean;
begin
  Result := (AID <> nil) and ((AID.JSONType = jtString) or
    ((AID is TJSONNumber) and (TJSONNumber(AID).NumberType in [ntInteger, ntInt64]) and
    (AID.AsInt64 >= Low(Integer)) and (AID.AsInt64 <= High(Integer))));
end;

function IDKey(AID: TJSONData): String;
begin
  if not LSPValidID(AID) then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPRequestIDMustBeAString));
  if AID.JSONType = jtString then Result := 's:' + AID.AsString
  else Result := 'i:' + AID.AsString;
end;

procedure ValidateParams(const AMethod: UnicodeString; AParams: TJSONData);
begin
  if AMethod = '' then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmAnLSPMethodIsRequired));
  if (AParams <> nil) and not (AParams.JSONType in [jtObject, jtArray]) then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPParamsMustBeAnObjectOr));
end;

{ TTopazLSPRequest }

constructor TTopazLSPRequest.Create(AConnection: TTopazLSPRpcConnection; AID: Integer);
begin
  inherited Create;
  FReferences := 1;
  FConnection := AConnection;
  FID := AID;
end;

destructor TTopazLSPRequest.Destroy;
begin
  FResponse.Free;
  inherited Destroy;
end;

procedure TTopazLSPRequest.AddReference;
begin
  Inc(FReferences);
end;

procedure TTopazLSPRequest.ReleaseReference;
begin
  Dec(FReferences);
  if FReferences = 0 then Free;
end;

procedure TTopazLSPRequest.Complete(AResponse: TJSONObject);
begin
  FResponse := AResponse;
  FConnection := nil;
  if AResponse.Find('error') <> nil then begin
    FState := lrFailed;
    FError := AResponse.Objects['error'].Find('message').AsUnicodeString;
  end else
    FState := lrSucceeded;
end;

procedure TTopazLSPRequest.Fail(const AMessage: UnicodeString);
begin
  FConnection := nil;
  FState := lrFailed;
  FError := AMessage;
end;

procedure TTopazLSPRequest.Cancel;
begin
  if (FState <> lrPending) or (FConnection = nil) then
    raise ETopazLSPProtocolError.Create(
        TopazMessage(tmOnlyPendingLSPRequestsCanBeCancelled));
  if not FCancelRequested then begin
    FConnection.Cancel(Self);
    FCancelRequested := True;
  end;
end;

function TTopazLSPRequest.Response: TJSONObject;
begin
  if FState = lrPending then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPResponseIsNotAvailableYetPump));
  if FResponse = nil then
    raise ETopazLSPProtocolError.Create(UTF8Encode(FError));
  Result := TJSONObject(FResponse.Clone);
end;

function TTopazLSPRequest.ResultValue: TJSONData;
begin
  if FState <> lrSucceeded then begin
    if FState = lrPending then
      raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPRequestIsStillPending));
    raise ETopazLSPProtocolError.Create(UTF8Encode(FError));
  end;
  Result := FResponse.Find('result').Clone;
end;

{ TTopazLSPRpcConnection }

constructor TTopazLSPRpcConnection.Create(AInput, AOutput: TStream; AOwnsStreams: Boolean);
begin
  inherited Create;
  FReferences := 1;
  FTransport := TTopazLSPConnection.Create(AInput, AOutput, AOwnsStreams);
  FPending := TList.Create;
  FMessages := TList.Create;
  FInboundIDs := TStringList.Create;
  FInboundIDs.CaseSensitive := True;
  FInboundIDs.Sorted := True;
end;

destructor TTopazLSPRpcConnection.Destroy;
var
  I: SizeInt;
begin
  Close;
  if FMessages <> nil then
    for I := 0 to FMessages.Count - 1 do TJSONObject(FMessages[I]).Free;
  FMessages.Free;
  FPending.Free;
  FInboundIDs.Free;
  FTransport.Free;
  inherited Destroy;
end;

procedure TTopazLSPRpcConnection.AddReference;
begin
  Inc(FReferences);
end;

procedure TTopazLSPRpcConnection.ReleaseReference;
begin
  Dec(FReferences);
  if FReferences = 0 then Free;
end;

procedure TTopazLSPRpcConnection.RequireOpen;
begin
  if FClosed then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPConnectionIsClosed));
end;

procedure TTopazLSPRpcConnection.Close(const AReason: UnicodeString);
var
  I: SizeInt;
  RequestObject: TTopazLSPRequest;
begin
  if FClosed then exit;
  FClosed := True;
  FHandler := nil;
  if FPending <> nil then begin
    for I := 0 to FPending.Count - 1 do begin
      RequestObject := TTopazLSPRequest(FPending[I]);
      RequestObject.Fail(AReason);
      RequestObject.ReleaseReference;
    end;
    FPending.Clear;
  end;
end;

procedure TTopazLSPRpcConnection.Send(AEnvelope: TJSONObject);
begin
  RequireOpen;
  try
    FTransport.SendMessage(TopazUTF8Decode(AEnvelope.AsJSON));
  except
    on E: ETopazLSPProtocolError do begin
      Close(UnicodeString(E.Message));
      raise;
    end;
    on E: EStreamError do begin
      Close(UnicodeString(E.Message));
      raise;
    end;
  end;
end;

function TTopazLSPRpcConnection.Request(const AMethod: UnicodeString;
  AParams: TJSONData): TTopazLSPRequest;
var
  Envelope: TJSONObject;
begin
  RequireOpen;
  ValidateParams(AMethod, AParams);
  if FPending.Count >= MaxPending then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmTooManyPendingLSPRequests));
  if FNextID = High(Integer) then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPRequestIDSpaceExhausted));
  Inc(FNextID);
  Envelope := TJSONObject.Create(['jsonrpc', '2.0', 'id', FNextID,
    'method', UTF8Encode(AMethod)]);
  Result := nil;
  try
    if AParams <> nil then Envelope.Add('params', AParams.Clone);
    Result := TTopazLSPRequest.Create(Self, FNextID);
    FPending.Add(Result);
    Result.AddReference;
    try
      Send(Envelope);
    except
      Result.ReleaseReference;
      Result := nil;
      raise;
    end;
  finally
    Envelope.Free;
  end;
end;

procedure TTopazLSPRpcConnection.Notify(const AMethod: UnicodeString; AParams: TJSONData);
var
  Envelope: TJSONObject;
begin
  RequireOpen;
  ValidateParams(AMethod, AParams);
  Envelope := TJSONObject.Create(['jsonrpc', '2.0', 'method', UTF8Encode(AMethod)]);
  try
    if AParams <> nil then Envelope.Add('params', AParams.Clone);
    Send(Envelope);
  finally
    Envelope.Free;
  end;
end;

procedure TTopazLSPRpcConnection.Cancel(ARequest: TTopazLSPRequest);
var
  Params: TJSONObject;
begin
  Params := TJSONObject.Create(['id', ARequest.ID]);
  try
    Notify('$/cancelRequest', Params);
  finally
    Params.Free;
  end;
end;

function TTopazLSPRpcConnection.FindPending(AID: Integer): SizeInt;
var
  I: SizeInt;
begin
  for I := 0 to FPending.Count - 1 do
    if TTopazLSPRequest(FPending[I]).ID = AID then exit(I);
  Result := -1;
end;

procedure TTopazLSPRpcConnection.ProcessInbound(const AMessage: UnicodeString);
var
  Data, ID, Method, Value, ErrorData: TJSONData;
  Envelope: TJSONObject;
  Index: SizeInt;
  RequestObject: TTopazLSPRequest;
  Key: String;
begin
  Data := nil;
  try
    try
      Data := TopazGetJSON(UTF8Encode(AMessage));
    except
      on E: EJSONParser do begin
        if Assigned(FHandler) then begin
          ForwardToHandler(AMessage);
          exit;
        end;
        raise ETopazLSPProtocolError.Create(TopazMessage(tmInvalidLSPJSON, [E.Message]));
      end;
    end;
    if not (Data is TJSONObject) then begin
      if Assigned(FHandler) then begin
        ForwardToHandler(AMessage);
        exit;
      end;
      raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPEnvelopesMustBeObjects));
    end;
    Envelope := TJSONObject(Data);
    if Assigned(FHandler) and ((Envelope.Find('method') <> nil) or
      ((Envelope.Find('result') = nil) and (Envelope.Find('error') = nil))) then begin
      ForwardToHandler(AMessage);
      exit;
    end;
    Value := Envelope.Find('jsonrpc');
    if (Value = nil) or (Value.JSONType <> jtString) or (Value.AsString <> '2.0') then
      raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPJsonrpcMustBe20));
    ID := Envelope.Find('id');
    Method := Envelope.Find('method');
    if Method <> nil then begin
      if Method.JSONType <> jtString then
        raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPMethodMustBeAString));
      ValidateParams(Method.AsUnicodeString, Envelope.Find('params'));
      if (Envelope.Find('result') <> nil) or (Envelope.Find('error') <> nil) then
        raise ETopazLSPProtocolError.Create(TopazMessage(tmAnLSPRequestCannotAlsoBeA));
      if ID <> nil then begin
        Key := IDKey(ID);
        if FInboundIDs.IndexOf(Key) >= 0 then
          raise ETopazLSPProtocolError.Create(
              TopazMessage(tmDuplicatePendingInboundLSPRequestID));
      end;
      if (FMessages.Count >= MaxMessages) or
        ((ID <> nil) and (FInboundIDs.Count >= MaxPending)) then
        raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPInboundMessageQueueIsFull));
      if ID <> nil then FInboundIDs.Add(Key);
      FMessages.Add(Envelope);
      Data := nil;
    end else begin
      if not LSPValidID(ID) then
        raise ETopazLSPProtocolError.Create(TopazMessage(tmUnexpectedLSPResponseID));
      if (Envelope.Find('result') = nil) = (Envelope.Find('error') = nil) then
        raise ETopazLSPProtocolError.Create(
            TopazMessage(tmLSPResponseRequiresExactlyOneOfResult));
      ErrorData := Envelope.Find('error');
      if ErrorData <> nil then begin
        if not (ErrorData is TJSONObject) then
          raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPErrorMustBeAnObject));
        Value := TJSONObject(ErrorData).Find('code');
        if not LSPValidID(Value) or (Value.JSONType <> jtNumber) then
          raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPErrorCodeMustBeAnInteger));
        Value := TJSONObject(ErrorData).Find('message');
        if (Value = nil) or (Value.JSONType <> jtString) then
          raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPErrorMessageMustBeAString));
      end;
      if ID.JSONType = jtNumber then Index := FindPending(ID.AsInteger)
      else Index := -1;
      if Index < 0 then begin
        if Assigned(FHandler) then begin
          ForwardToHandler(AMessage);
          exit;
        end;
        raise ETopazLSPProtocolError.Create(
            TopazMessage(tmLSPResponseDoesNotMatchAPending));
      end;
      RequestObject := TTopazLSPRequest(FPending[Index]);
      RequestObject.Complete(Envelope);
      Data := nil;
      FPending.Delete(Index);
      RequestObject.ReleaseReference;
    end;
  finally
    Data.Free;
  end;
end;

procedure TTopazLSPRpcConnection.ForwardToHandler(const AMessage: UnicodeString);
var
  Reply: UnicodeString;
begin
  Reply := FHandler(AMessage);
  if Reply <> '' then FTransport.SendMessage(Reply);
end;

procedure TTopazLSPRpcConnection.Respond(ARequest: TJSONObject; AResult: TJSONData);
var
  Envelope: TJSONObject;
  Key: String;
  Index: SizeInt;
begin
  RequireOpen;
  if (ARequest = nil) or (AResult = nil) then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmARequestAndResultAreRequired));
  Key := IDKey(ARequest.Find('id'));
  Index := FInboundIDs.IndexOf(Key);
  if Index < 0 then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmInboundLSPRequestWasNotReceivedOr));
  Envelope := TJSONObject.Create(['jsonrpc', '2.0']);
  try
    Envelope.Add('id', ARequest.Find('id').Clone);
    Envelope.Add('result', AResult.Clone);
    Send(Envelope);
    FInboundIDs.Delete(Index);
  finally
    Envelope.Free;
  end;
end;

procedure TTopazLSPRpcConnection.Reject(ARequest: TJSONObject; ACode: Integer;
  const AMessage: UnicodeString);
var
  Envelope: TJSONObject;
  Index: SizeInt;
begin
  RequireOpen;
  if ARequest = nil then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmAnInboundLSPRequestIsRequired));
  Index := FInboundIDs.IndexOf(IDKey(ARequest.Find('id')));
  if Index < 0 then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmInboundLSPRequestWasNotReceivedOr));
  Envelope := TJSONObject.Create(['jsonrpc', '2.0']);
  try
    Envelope.Add('id', ARequest.Find('id').Clone);
    Envelope.Add('error', TJSONObject.Create(['code', ACode, 'message', UTF8Encode(AMessage)]));
    Send(Envelope);
    FInboundIDs.Delete(Index);
  finally
    Envelope.Free;
  end;
end;

function TTopazLSPRpcConnection.Pump: Boolean;
var
  Message: UnicodeString;
begin
  if FClosed then exit(False);
  try
    if not FTransport.ReadMessage(Message) then begin
      Close(TopazMessage(tmLSPInputReachedEOF));
      exit(False);
    end;
    ProcessInbound(Message);
    Result := True;
  except
    on E: ETopazLSPProtocolError do begin
      Close(UnicodeString(E.Message));
      raise;
    end;
    on E: EStreamError do begin
      Close(UnicodeString(E.Message));
      raise;
    end;
  end;
end;

function TTopazLSPRpcConnection.Receive: TJSONObject;
begin
  if FMessages.Count = 0 then exit(nil);
  Result := TJSONObject(FMessages[0]);
  FMessages.Delete(0);
end;

procedure TTopazLSPRpcConnection.AttachHandler(AHandler: TTopazLSPMessageHandler);
begin
  RequireOpen;
  if not Assigned(AHandler) then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmAnLSPMessageHandlerIsRequired));
  if Assigned(FHandler) or (FMessages.Count <> 0) or (FInboundIDs.Count <> 0) then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPConnectionAlreadyHasAnOwnerOr));
  FHandler := AHandler;
end;

procedure TTopazLSPRpcConnection.DetachHandler;
begin
  FHandler := nil;
end;

end.
