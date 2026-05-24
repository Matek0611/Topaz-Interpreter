unit TopazInspector.Protocol;

{$mode ObjFPC}{$H+}
{$modeswitch advancedrecords}
{$packenum 1}
{$WARN 6058 off : Call to subroutine "$1" marked as inline is not inlined}

interface

uses
  Classes, SysUtils, SyncObjs, TypInfo,
  Topaz.NativesAPI, Topaz.Threading, Topaz.Structure;

type

  TTIPCommand = (
    cmdEmpty,
    cmdClose, cmdInfo,
    cmdOpenDocument, cmdEditDocument,
    cmdHighlighting, cmdFolding,
    cmdTooltip, cmdCompletion, cmdDiagnostics
  );

  TTIPPacketResponseKind = (
    rkRequest, rkResponse
  );

  { TTIPPacket }

  TTIPPacket = packed record
  private
    function GetKind: TTIPPacketResponseKind;
    procedure SetKind(AValue: TTIPPacketResponseKind);
  public
    Signature: UInt32;
    Version: UInt32;
    Command: TTIPCommand;
    Flags: UInt8;
    ContentLength: UInt64;
    Content: RawByteString;
  public
    constructor Create(ACommand: TTIPCommand; AFlags: UInt8; AContent: RawByteString);

    procedure Init;
    function AsMessage: RawByteString;
    function IsValid: Boolean;
    function ToString: UnicodeString;

    property Kind: TTIPPacketResponseKind read GetKind write SetKind;
  end;

const
  TIP_METADATA_SIZE = SizeOf(UInt32) * 2 + SizeOf(TTIPCommand) + SizeOf(UInt8) + SizeOf(UInt64);
  TIP_PACKET_SIGNATURE = $7162E69F; // Hashed TOPAZ
  TIP_PACKET_DOC_FROM_FILE = 2;
  TIP_PACKET_DOC_FROM_TEXT = 4;

type

  TTIPServer = class;

  { TTIPTask }

  TTIPTask = class
  private
    FPacket: TTIPPacket;
  public
    constructor Create(APacket: TTIPPacket);

    property Packet: TTIPPacket read FPacket;
  end;

  { TTIPWorker }

  TTIPWorker = class(TThread)
  private
    FServer: TTIPServer;
    FQueue: TThreadList;
    FStop: Boolean;
  protected
    procedure Execute; override;
  public
    constructor Create(AServer: TTIPServer; AQueue: TThreadList);
    procedure Stop;
  end;

  { TTIPThreadPool }

  TTIPThreadPool = class
  private
    FWorkers: array of TTIPWorker;
    FQueue: TThreadList;
  public
    constructor Create(AServer: TTIPServer; ACount: Integer);
    destructor Destroy; override;

    procedure Enqueue(const APacket: TTIPPacket);
  end;

  TTIPRequestHandlerProc = function (const AServer: TTIPServer;
    constref AData: TTIPPacket): TTIPPacket of object;

  { TTIPRequestHandlerManager }

  TTIPRequestHandlerManager = class
  private class var
    FHandlers: array[TTIPCommand] of TTIPRequestHandlerProc;
  private
    class procedure Init;

    class function CommandEmpty(const AServer: TTIPServer; constref AData: TTIPPacket): TTIPPacket;
    class function CommandClose(const AServer: TTIPServer; constref AData: TTIPPacket): TTIPPacket;
    class function CommandInfo(const AServer: TTIPServer; constref AData: TTIPPacket): TTIPPacket;
    class function CommandOpenDocument(const AServer: TTIPServer; constref AData: TTIPPacket): TTIPPacket;
    class function CommandEditDocument(const AServer: TTIPServer; constref AData: TTIPPacket): TTIPPacket;
    class function CommandHighlighting(const AServer: TTIPServer; constref AData: TTIPPacket): TTIPPacket;
    class function CommandFolding(const AServer: TTIPServer; constref AData: TTIPPacket): TTIPPacket;
    class function CommandTooltip(const AServer: TTIPServer; constref AData: TTIPPacket): TTIPPacket;
    class function CommandCompletion(const AServer: TTIPServer; constref AData: TTIPPacket): TTIPPacket;
    class function CommandDiagnostics(const AServer: TTIPServer; constref AData: TTIPPacket): TTIPPacket;
  public
    class function Perform(const AServer: TTIPServer; constref AData: TTIPPacket): TTIPPacket;
  end;

  { TTIPServer }

  TTIPServer = class
  private
    FProjectStructure: TTopazASTProject;
    FRunning: Boolean;
    FLock: TCriticalSection;
    FPool: TTIPThreadPool;
  protected
    function HandleRequest(constref AData: TTIPPacket): TTIPPacket;

    function ReadMessage: TTIPPacket;
    procedure SendMessage(constref AMessage: TTIPPacket);
  public
    constructor Create; reintroduce;
    destructor Destroy; override;

    procedure Run;

    property Running: Boolean read FRunning;
  end;

implementation

procedure Log(AType, AData: UnicodeString; AFile: UnicodeString = './logs.txt');
var
  F: TextFile;
  LogLine: String;
begin
  LogLine := String(UnicodeFormat('[%s] %s: %s', [DateTimeToStr(Now), UpperCase(AType), AData]));

  AssignFile(F, String(AFile));
  try
    if FileExists(AFile) then
      Append(F)
    else
      Rewrite(F);

    Writeln(F, LogLine);
  finally
    CloseFile(F);
  end;
end;

{ TTIPPacket }

function TTIPPacket.GetKind: TTIPPacketResponseKind;
begin
  if Flags and 1 <> 0 then
    Result := rkResponse
  else
    Result := rkRequest;
end;

procedure TTIPPacket.SetKind(AValue: TTIPPacketResponseKind);
begin
  Flags := (Flags and %11111110) or Ord(AValue);
end;

constructor TTIPPacket.Create(ACommand: TTIPCommand; AFlags: UInt8;
  AContent: RawByteString);
begin
  Init;

  Command := ACommand;
  Flags := AFlags;
  ContentLength := Length(AContent);
  Content := AContent;
end;

procedure TTIPPacket.Init;
begin
  Signature := TIP_PACKET_SIGNATURE;
  Version := TOPAZ_FULL_VERSION;

  Command := cmdEmpty;
  Flags := 0;
  ContentLength := 0;
  Content := '';
end;

function TTIPPacket.AsMessage: RawByteString;
begin
  SetLength(Result, TIP_METADATA_SIZE);
  Move(Self, Result[1], Length(Result));
  Result += Content;
end;

function TTIPPacket.IsValid: Boolean;
begin
  Result := (Signature = TIP_PACKET_SIGNATURE) and (Version >= TOPAZ_FULL_VERSION);
end;

function TTIPPacket.ToString: UnicodeString;
begin
  Result := UnicodeFormat(
    'Packet(%d, %d):' + LineEnding + ' Command: %s' + LineEnding + ' Flags: %s' +
      LineEnding + ' Content(%d): %s',
    [Signature, Version, GetEnumName(TypeInfo(TTIPCommand), Ord(Command)),
      BinStr(Flags, 8), ContentLength, Content]
  );
end;

{ TTIPTask }

constructor TTIPTask.Create(APacket: TTIPPacket);
begin
  FPacket := APacket;
end;

{ TTIPWorker }

procedure TTIPWorker.Execute;
var
  List: TList;
  Task: TTIPTask;
  Response: TTIPPacket;
begin
  while not FStop do begin
    List := FQueue.LockList;
    try
      if List.Count > 0 then begin
        Task := TTIPTask(List[0]);
        List.Delete(0);
      end else Task := nil;
    finally
      FQueue.UnlockList;
    end;

    if not Assigned(Task) then begin
      Sleep(10);
      Yield;
      continue;
    end;

    try
      Response := FServer.HandleRequest(Task.FPacket);
      if Response.Kind = rkResponse then
        FServer.SendMessage(Response);
    finally
      Task.Free;
    end;
  end;
end;

constructor TTIPWorker.Create(AServer: TTIPServer; AQueue: TThreadList);
begin
  inherited Create(False);

  FreeOnTerminate := False;
  FServer := AServer;
  FQueue := AQueue;
end;

procedure TTIPWorker.Stop;
begin
  FStop := True;
end;

{ TTIPThreadPool }

constructor TTIPThreadPool.Create(AServer: TTIPServer; ACount: Integer);
var
  i: SizeInt;
begin
  inherited Create;

  FQueue := TThreadList.Create;

  SetLength(FWorkers, ACount);
  for i := 0 to ACount - 1 do
    FWorkers[i] := TTIPWorker.Create(AServer, FQueue);
end;

destructor TTIPThreadPool.Destroy;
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

procedure TTIPThreadPool.Enqueue(const APacket: TTIPPacket);
var
  List: TList;
  Task: TTIPTask;
begin
  Task := TTIPTask.Create(APacket);

  List := FQueue.LockList;
  try
    List.Add(Task);
  finally
    FQueue.UnlockList;
  end;
end;

{ TTIPRequestHandlerManager }

class procedure TTIPRequestHandlerManager.Init;
begin
  FHandlers[cmdEmpty] := @CommandEmpty;
  FHandlers[cmdClose] := @CommandClose;
  FHandlers[cmdInfo] := @CommandInfo;
  FHandlers[cmdOpenDocument] := @CommandOpenDocument;
  FHandlers[cmdEditDocument] := @CommandEditDocument;
  FHandlers[cmdHighlighting] := @CommandHighlighting;
  FHandlers[cmdFolding] := @CommandFolding;
  FHandlers[cmdTooltip] := @CommandTooltip;
  FHandlers[cmdCompletion] := @CommandCompletion;
  FHandlers[cmdDiagnostics] := @CommandDiagnostics;
end;

class function TTIPRequestHandlerManager.CommandEmpty(
  const AServer: TTIPServer; constref AData: TTIPPacket): TTIPPacket;
begin
  Result.Init;
end;

class function TTIPRequestHandlerManager.CommandClose(
  const AServer: TTIPServer; constref AData: TTIPPacket): TTIPPacket;
begin
  Result.Init;
  AServer.FRunning := False;
end;

class function TTIPRequestHandlerManager.CommandInfo(const AServer: TTIPServer;
  constref AData: TTIPPacket): TTIPPacket;
var
  Ver: UInt32 = TOPAZ_FULL_VERSION;
begin
  Result.Init;
  Result.Command := cmdInfo;
  Result.Kind := rkResponse;
  Result.ContentLength := SizeOf(UInt32);

  SetLength(Result.Content, SizeOf(UInt32));
  Move(Ver, Result.Content[1], SizeOf(UInt32));
end;

class function TTIPRequestHandlerManager.CommandOpenDocument(
  const AServer: TTIPServer; constref AData: TTIPPacket): TTIPPacket;
var
  SepPos: Integer;
  FileName, Content: UnicodeString;
begin
  Result.Init;

  if (AData.Flags and TIP_PACKET_DOC_FROM_TEXT) <> 0 then begin
    SepPos := Pos(#10, AData.Content);
    FileName := UTF8Decode(Trim(Copy(AData.Content, 1, SepPos)));
    Content := UTF8Decode(Copy(AData.Content, SepPos + 1));

    AServer.FProjectStructure.LoadModule(FileName, Content);
  end else if (AData.Flags and TIP_PACKET_DOC_FROM_FILE) <> 0 then
    AServer.FProjectStructure.LoadModule(UTF8Decode(Trim(AData.Content)));
end;

class function TTIPRequestHandlerManager.CommandEditDocument(
  const AServer: TTIPServer; constref AData: TTIPPacket): TTIPPacket;
var
  SepPos: Integer;
  FileName, Content: UnicodeString;
begin
  Result.Init;

  SepPos := Pos(#10, AData.Content);
  FileName := UTF8Decode(Trim(Copy(AData.Content, 1, SepPos)));
  Content := UTF8Decode(Copy(AData.Content, SepPos + 1));

  AServer.FProjectStructure.LoadModule(FileName, Content);
end;

class function TTIPRequestHandlerManager.CommandHighlighting(
  const AServer: TTIPServer; constref AData: TTIPPacket): TTIPPacket;
var
  Module: TTopazASTModule = nil;
  i: SizeInt;
begin
  Result.Init;

  Module := AServer.FProjectStructure.Modules.FindModule(Trim(UTF8Decode(AData.Content)));

  if not Assigned(Module) then
    exit;

  Result.Command := cmdHighlighting;
  Result.Kind := rkResponse;
  Result.Content := UTF8Encode(Module.Path.AsText) + #10;

  for i := 0 to Module.Tokens.Count - 1 do
    Result.Content += UTF8Encode(StringOf(Module.Tokens[i].ToBytes));

  Result.ContentLength := Length(Result.Content);
end;

class function TTIPRequestHandlerManager.CommandFolding(
  const AServer: TTIPServer; constref AData: TTIPPacket): TTIPPacket;
begin
  Result.Init;

end;

class function TTIPRequestHandlerManager.CommandTooltip(
  const AServer: TTIPServer; constref AData: TTIPPacket): TTIPPacket;
begin
  Result.Init;

end;

class function TTIPRequestHandlerManager.CommandCompletion(
  const AServer: TTIPServer; constref AData: TTIPPacket): TTIPPacket;
begin
  Result.Init;

end;

class function TTIPRequestHandlerManager.CommandDiagnostics(
  const AServer: TTIPServer; constref AData: TTIPPacket): TTIPPacket;
var
  Module: TTopazASTModule = nil;
begin
  Result.Init;

  Module := AServer.FProjectStructure.Modules.FindModule(Trim(UTF8Decode(AData.Content)));

  if not Assigned(Module) then
    exit;

  Result.Kind := rkResponse;
  //...
end;

class function TTIPRequestHandlerManager.Perform(const AServer: TTIPServer;
  constref AData: TTIPPacket): TTIPPacket;
begin
  Result.Init;

  if not AData.IsValid then
    exit;

  Result := FHandlers[AData.Command](AServer, AData);
end;

{ TTIPServer }

function TTIPServer.HandleRequest(constref AData: TTIPPacket): TTIPPacket;
begin
  Result := TTIPRequestHandlerManager.Perform(Self, AData);
end;

function TTIPServer.ReadMessage: TTIPPacket;
var
  Metadata: RawByteString = '';
  Offset: UInt8;
begin
  Result.Init;

  Metadata := ConsoleReadBlockRaw(TIP_METADATA_SIZE);

  Log('META', Metadata);

  if Length(Metadata) <> TIP_METADATA_SIZE then
    exit;

  Move(Metadata[1], Result.Signature, SizeOf(Result.Signature));
  Offset := 1 + SizeOf(Result.Signature);
  Move(Metadata[Offset], Result.Version, SizeOf(Result.Version));
  Offset += SizeOf(Result.Version);
  Move(Metadata[Offset], Result.Command, SizeOf(Result.Command));
  Offset += SizeOf(Result.Command);
  Move(Metadata[Offset], Result.Flags, SizeOf(Result.Flags));
  Offset += SizeOf(Result.Flags);
  Move(Metadata[Offset], Result.ContentLength, SizeOf(Result.ContentLength));

  Log('PRE-IN', Result.ToString);

  if not Result.IsValid then
    exit;

  Result.Content := ConsoleReadBlockRaw(Result.ContentLength);
  Log('IN', Result.ToString);
end;

procedure TTIPServer.SendMessage(constref AMessage: TTIPPacket);
begin
  if AMessage.Kind <> rkResponse then
    exit;

  FLock.Enter;
  try
    ConsoleWriteRaw(AMessage.AsMessage);
    Log('OUT', AMessage.ToString);
  finally
    FLock.Leave;
  end;
end;

constructor TTIPServer.Create;
begin
  inherited Create;

  FRunning := False;
  FProjectStructure := TTopazASTProject.Create;
  FLock := TCriticalSection.Create;
  FPool := TTIPThreadPool.Create(Self, GetLogicalCPUCount);
end;

destructor TTIPServer.Destroy;
begin
  Log('INSPECTING', 'end');

  FPool.Free;
  FLock.Free;
  FProjectStructure.Free;

  inherited Destroy;
end;

procedure TTIPServer.Run;
var
  Message: TTIPPacket;
begin
  FRunning := True;
  Log('INSPECTING', 'start');

  while FRunning do begin
    try
      Message := ReadMessage;
    except
      FRunning := False;
      exit;
    end;

    if (Message.Command = cmdEmpty) or not Message.IsValid then
      continue;

    FPool.Enqueue(Message);
  end;
end;

initialization
  TTIPRequestHandlerManager.Init;

end.

