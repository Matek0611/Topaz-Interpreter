{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

unit Topaz.LSP.Client;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, Topaz.LSP.Protocol, Topaz.LSP.Rpc, Topaz.ErrorMessages;

type

  { TTopazLSPClientState }

  TTopazLSPClientState = (lcCreated, lcInitializing, lcRunning,
    lcShuttingDown, lcShutdown, lcClosed, lcFailed);

  { TTopazLSPClientDocument }

  TTopazLSPClientDocument = class
    Version: Integer;
  end;

  { TTopazLSPClient }

  TTopazLSPClient = class
  private
    FConnection: TTopazLSPRpcConnection;
    FState: TTopazLSPClientState;
    FInitialize, FShutdown: TTopazLSPRequest;
    FCapabilities: TJSONObject;
    FDocuments: TStringList;
    procedure RequireRunning;
    procedure Refresh;
    function GetState: TTopazLSPClientState;
    function DocumentIndex(const AURI: UnicodeString): SizeInt;
    function TextSyncKind(out AOpenClose: Boolean): Integer;
  public
    constructor Create(AConnection: TTopazLSPRpcConnection);
    destructor Destroy; override;
    function Initialize(AParams: TJSONObject): TTopazLSPRequest;
    function Shutdown: TTopazLSPRequest;
    procedure Exit;
    function Pump: Boolean;
    function Capabilities: TJSONObject;
    function Request(const AMethod: UnicodeString; AParams: TJSONData): TTopazLSPRequest;
    procedure OpenDocument(const AURI, ALanguageID, AText: UnicodeString; AVersion: Integer);
    procedure ChangeDocument(const AURI: UnicodeString; AVersion: Integer; AChanges: TJSONArray);
    procedure CloseDocument(const AURI: UnicodeString);
    property State: TTopazLSPClientState read GetState;
  end;

implementation

function ObjectField(AObject: TJSONObject; const AName: String): TJSONObject;
var
  Value: TJSONData;
begin
  Value := AObject.Find(AName);
  if not (Value is TJSONObject) then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmMustBeAnObject, [AName]));
  Result := TJSONObject(Value);
end;

procedure ValidatePosition(AData: TJSONData);
var
  Position: TJSONObject;
  Line, Column: TJSONData;
begin
  if not (AData is TJSONObject) then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPSourcePositionMustBeAnObject));
  Position := TJSONObject(AData);
  Line := Position.Find('line');
  Column := Position.Find('character');
  if not LSPValidID(Line) or (Line.JSONType <> jtNumber) or (Line.AsInteger < 0) or
    not LSPValidID(Column) or (Column.JSONType <> jtNumber) or (Column.AsInteger < 0) then
    raise ETopazLSPProtocolError.Create(
        TopazMessage(tmLSPSourcePositionsRequireNonnegativeIntegers));
end;

{ TTopazLSPClient }

constructor TTopazLSPClient.Create(AConnection: TTopazLSPRpcConnection);
begin
  inherited Create;
  if (AConnection = nil) or AConnection.Closed then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmAnOpenLSPConnectionIsRequired));
  FConnection := AConnection;
  FConnection.AddReference;
  FDocuments := TStringList.Create;
  FDocuments.CaseSensitive := True;
  FDocuments.Sorted := True;
end;

destructor TTopazLSPClient.Destroy;
var
  I: SizeInt;
begin
  if FInitialize <> nil then 
    FInitialize.ReleaseReference;
  if FShutdown <> nil then 
    FShutdown.ReleaseReference;

  FCapabilities.Free;

  if FDocuments <> nil then
    for I := 0 to FDocuments.Count - 1 do 
      FDocuments.Objects[I].Free;

  FDocuments.Free;
  
  if FConnection <> nil then 
    FConnection.ReleaseReference;
  
  inherited Destroy;
end;

function TTopazLSPClient.Initialize(AParams: TJSONObject): TTopazLSPRequest;
var
  Params, ClientCapabilities, General: TJSONObject;
begin
  if FState <> lcCreated then
    raise ETopazLSPProtocolError.Create(
        TopazMessage(tmLSPClientInitializationMayOnlyStartOnce));
  if AParams = nil then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPInitializationParamsAreRequired));
  
  Params := TJSONObject(AParams.Clone);
  try
    if Params.Find('capabilities') = nil then
      Params.Add('capabilities', TJSONObject.Create);
    ClientCapabilities := ObjectField(Params, 'capabilities');
    if ClientCapabilities.Find('general') = nil then
      ClientCapabilities.Add('general', TJSONObject.Create);
    General := ObjectField(ClientCapabilities, 'general');
    General.Delete('positionEncodings');
    General.Add('positionEncodings', TJSONArray.Create(['utf-16']));
    FInitialize := FConnection.Request('initialize', Params);
    FState := lcInitializing;
    FInitialize.AddReference;
    Result := FInitialize;
  finally
    Params.Free;
  end;
end;

procedure TTopazLSPClient.Refresh;
var
  Value, Encoding: TJSONData;
  Params: TJSONObject;
begin
  if (FState = lcInitializing) and (FInitialize.State <> lrPending) then begin
    if FInitialize.State = lrFailed then begin
      FState := lcFailed;
      exit;
    end;
    Value := FInitialize.ResultValue;
    try
      FState := lcFailed;
      if not (Value is TJSONObject) then
        raise ETopazLSPProtocolError.Create(
            TopazMessage(tmLSPInitializeResultMustBeAnObject));
      FCapabilities := TJSONObject(ObjectField(TJSONObject(Value), 'capabilities').Clone);
      Encoding := FCapabilities.Find('positionEncoding');
      if (Encoding <> nil) and ((Encoding.JSONType <> jtString) or
        (Encoding.AsString <> 'utf-16')) then
        raise ETopazLSPProtocolError.Create(
            TopazMessage(tmLSPServerSelectedAnUnsupportedPositionEncoding));
      Params := TJSONObject.Create;
      try
        FConnection.Notify('initialized', Params);
      finally
        Params.Free;
      end;
      FState := lcRunning;
    finally
      Value.Free;
    end;
  end;
  if (FState = lcShuttingDown) and (FShutdown.State <> lrPending) then begin
    if FShutdown.State = lrFailed then FState := lcFailed
    else begin
      Value := FShutdown.ResultValue;
      try
        FState := lcFailed;
        if Value.JSONType <> jtNull then
          raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPShutdownResultMustBeNull));
        FState := lcShutdown;
      finally
        Value.Free;
      end;
    end;
  end;
  if FConnection.Closed and not (FState in [lcClosed, lcFailed]) then
    FState := lcClosed;
end;

function TTopazLSPClient.GetState: TTopazLSPClientState;
begin
  Refresh;
  Result := FState;
end;

procedure TTopazLSPClient.RequireRunning;
begin
  Refresh;
  if FState <> lcRunning then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPClientIsNotRunning));
end;

function TTopazLSPClient.Pump: Boolean;
begin
  Result := FConnection.Pump;
  Refresh;
end;

function TTopazLSPClient.Capabilities: TJSONObject;
begin
  Refresh;
  if (FCapabilities = nil) or (FState = lcFailed) then
    raise ETopazLSPProtocolError.Create(
        TopazMessage(tmLSPServerCapabilitiesAreNotAvailable));
  Result := TJSONObject(FCapabilities.Clone);
end;

function TTopazLSPClient.TextSyncKind(out AOpenClose: Boolean): Integer;
var
  Sync, Change, OpenClose: TJSONData;
begin
  Result := 0;
  AOpenClose := False;
  Sync := FCapabilities.Find('textDocumentSync');
  if Sync = nil then exit;
  if Sync is TJSONObject then begin
    OpenClose := TJSONObject(Sync).Find('openClose');
    if OpenClose <> nil then begin
      if OpenClose.JSONType <> jtBoolean then
        raise ETopazLSPProtocolError.Create(
            TopazMessage(tmLSPOpenCloseCapabilityMustBeBoolean));
      AOpenClose := OpenClose.AsBoolean;
    end;
    Change := TJSONObject(Sync).Find('change');
    if Change = nil then exit;
  end else
    Change := Sync;
  if not LSPValidID(Change) or (Change.JSONType <> jtNumber) or
    (Change.AsInteger < 0) or (Change.AsInteger > 2) then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPTextSynchronizationKindMustBe0));
  Result := Change.AsInteger;
  if not (Sync is TJSONObject) then AOpenClose := Result <> 0;
end;

function TTopazLSPClient.Request(const AMethod: UnicodeString;
  AParams: TJSONData): TTopazLSPRequest;
begin
  RequireRunning;
  if (AMethod = 'initialize') or (AMethod = 'shutdown') or (AMethod = 'exit') or
    (AMethod = 'initialized') or (Copy(AMethod, 1, 16) = 'textDocument/did') then
    raise ETopazLSPProtocolError.Create(
        TopazMessage(tmUseTheLSPClientLifecycleDocumentMethods));
  Result := FConnection.Request(AMethod, AParams);
end;

function TTopazLSPClient.Shutdown: TTopazLSPRequest;
begin
  RequireRunning;
  FShutdown := FConnection.Request('shutdown', nil);
  FState := lcShuttingDown;
  FShutdown.AddReference;
  Result := FShutdown;
end;

procedure TTopazLSPClient.Exit;
begin
  Refresh;
  if FState <> lcShutdown then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPShutdownMustCompleteBeforeExit));
  FConnection.Notify('exit', nil);
  FConnection.Close;
  FState := lcClosed;
end;

function TTopazLSPClient.DocumentIndex(const AURI: UnicodeString): SizeInt;
begin
  Result := FDocuments.IndexOf(UTF8Encode(AURI));
  if Result < 0 then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPClientDocumentIsNotOpen));
end;

procedure TTopazLSPClient.OpenDocument(const AURI, ALanguageID, AText: UnicodeString;
  AVersion: Integer);
var
  Params: TJSONObject;
  Document: TTopazLSPClientDocument;
  OpenClose: Boolean;
begin
  RequireRunning;
  TextSyncKind(OpenClose);
  if not OpenClose then
    raise ETopazLSPProtocolError.Create(
        TopazMessage(tmLSPServerDoesNotSupportDocumentOpen));
  if (AURI = '') or (ALanguageID = '') or (FDocuments.IndexOf(UTF8Encode(AURI)) >= 0) then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmDocumentURILanguageIsEmptyOrThe));
  Document := TTopazLSPClientDocument.Create;
  Params := TJSONObject.Create(['textDocument', TJSONObject.Create([
    'uri', UTF8Encode(AURI), 'languageId', UTF8Encode(ALanguageID),
    'version', AVersion, 'text', UTF8Encode(AText)])]);
  try
    FConnection.Notify('textDocument/didOpen', Params);
    Document.Version := AVersion;
    FDocuments.AddObject(UTF8Encode(AURI), Document);
    Document := nil;
  finally
    Document.Free;
    Params.Free;
  end;
end;

procedure TTopazLSPClient.ChangeDocument(const AURI: UnicodeString;
  AVersion: Integer; AChanges: TJSONArray);
var
  Params, Change, RangeObject: TJSONObject;
  Document: TTopazLSPClientDocument;
  I: SizeInt;
  Text, RangeData: TJSONData;
  OpenClose: Boolean;
  SyncKind: Integer;
  StartPos, EndPos: TJSONObject;
begin
  RequireRunning;
  SyncKind := TextSyncKind(OpenClose);
  if SyncKind = 0 then
    raise ETopazLSPProtocolError.Create(
        TopazMessage(tmLSPServerDoesNotSupportDocumentChanges));
  Document := TTopazLSPClientDocument(FDocuments.Objects[DocumentIndex(AURI)]);
  if AVersion <= Document.Version then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPDocumentVersionMustIncrease));
  if (AChanges = nil) or (AChanges.Count = 0) then
    raise ETopazLSPProtocolError.Create(
        TopazMessage(tmLSPContentChangesMustBeANonemptyArray));
  for I := 0 to AChanges.Count - 1 do begin
    if not (AChanges[I] is TJSONObject) then
      raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPContentChangeMustBeAnObject));
    Change := TJSONObject(AChanges[I]);
    Text := Change.Find('text');
    if (Text = nil) or (Text.JSONType <> jtString) then
      raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPContentChangeTextMustBeA));
    RangeData := Change.Find('range');
    if RangeData <> nil then begin
      if SyncKind <> 2 then
        raise ETopazLSPProtocolError.Create(
            TopazMessage(tmLSPServerRequiresFullContentChanges));
      if not (RangeData is TJSONObject) then
        raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPContentChangeRangeMustBeAn));
      RangeObject := TJSONObject(RangeData);
      ValidatePosition(RangeObject.Find('start'));
      ValidatePosition(RangeObject.Find('end'));
      StartPos := TJSONObject(RangeObject.Find('start'));
      EndPos := TJSONObject(RangeObject.Find('end'));
      if (EndPos.Integers['line'] < StartPos.Integers['line']) or
        ((EndPos.Integers['line'] = StartPos.Integers['line']) and
        (EndPos.Integers['character'] < StartPos.Integers['character'])) then
        raise ETopazLSPProtocolError.Create(
            TopazMessage(tmLSPContentChangeRangeIsReversed));
    end;
  end;
  Params := TJSONObject.Create(['textDocument', TJSONObject.Create([
    'uri', UTF8Encode(AURI), 'version', AVersion])]);
  try
    Params.Add('contentChanges', AChanges.Clone);
    FConnection.Notify('textDocument/didChange', Params);
    Document.Version := AVersion;
  finally
    Params.Free;
  end;
end;

procedure TTopazLSPClient.CloseDocument(const AURI: UnicodeString);
var
  Params: TJSONObject;
  Index: SizeInt;
begin
  RequireRunning;
  Index := DocumentIndex(AURI);
  Params := TJSONObject.Create(['textDocument',
    TJSONObject.Create(['uri', UTF8Encode(AURI)])]);
  try
    FConnection.Notify('textDocument/didClose', Params);
    FDocuments.Objects[Index].Free;
    FDocuments.Delete(Index);
  finally
    Params.Free;
  end;
end;

end.
