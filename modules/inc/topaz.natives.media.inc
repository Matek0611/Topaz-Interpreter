{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type

  TMediaPlayerData = class;

  { TMediaViewBinding }

  TMediaViewBinding = class
  public
    Element: PTopazUIElement;
    Data: TMediaPlayerData;
    Graphic: TTopazUIGraphic;
    Player: TTopazXObject;
    Root: TTopazXHostCallback;
    Seen: Cardinal;
    destructor Destroy; override;
    procedure Refresh;
  end;

  { TMediaTicker }

  TMediaTicker = class
  private
    FItems: TFPList;
    FTarget: Double;
    FRunning: Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(AData: TMediaPlayerData);
    procedure Remove(AData: TMediaPlayerData);
    procedure Tick;
  end;

  { TMediaPlayerData }

  TMediaPlayerData = class(TTopazXObjectTypData)
  public
    Player: TTopazMediaPlayer;
    Callbacks: array[TTopazMediaEvent] of TTopazXHostCallback;
    Handlers: array[TTopazMediaEvent] of TTopazXObject;
    VM: TTopazXVirtualMachine;
    Instance: TTopazXObject;
    Views: TFPList;
    TickRoot: TTopazXHostCallback;
    Retired: TFPList;
    Dispatching, Idle: Integer;
    constructor Create(AObject: TTopazXObject); reintroduce;
    destructor Destroy; override;
    procedure Discard(AEvent: TTopazMediaEvent);
    procedure Purge;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
    procedure ReleaseHandlers;
  end;

  { TVideoViewType }

  TVideoViewType = class(TTopazXTypeGUIElement)
  public
    procedure InitializeObject(AObject: TTopazXObject); override;
  end;

  { TMediaPlayerType }

  TMediaPlayerType = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;
    procedure Setup; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function DefaultValue: TTopazXObject; override;
  end;

var
  MediaTicker: TMediaTicker = nil;

procedure MediaWake(AData: TMediaPlayerData);
begin
  if not IsTopazApplicationInitialized or not Assigned(TopazApplication^.Animations) then
    exit;
  if not Assigned(MediaTicker) then
    MediaTicker := TMediaTicker.Create;
  MediaTicker.Add(AData);
end;

{ TMediaPlayerData }

constructor TMediaPlayerData.Create(AObject: TTopazXObject);
begin
  inherited Create(AObject);
  Instance := AObject;
  Views := TFPList.Create;
  Retired := TFPList.Create;
end;

destructor TMediaPlayerData.Destroy;
var
  I: Integer;
begin
  if Assigned(MediaTicker) then
    MediaTicker.Remove(Self);
  for I := 0 to Views.Count - 1 do
    TMediaViewBinding(Views[I]).Data := nil;
  FreeAndNil(TickRoot);
  Dispatching := 0;
  ReleaseHandlers;
  Purge;
  FreeAndNil(Views);
  FreeAndNil(Retired);
  FreeAndNil(Player);
  inherited Destroy;
end;

procedure TMediaPlayerData.Discard(AEvent: TTopazMediaEvent);
begin
  if Assigned(Callbacks[AEvent]) then begin
    Retired.Add(Callbacks[AEvent]);
    Callbacks[AEvent] := nil;
  end;
  Handlers[AEvent] := nil;
  Purge;
end;

procedure TMediaPlayerData.Purge;
var
  I: Integer;
begin
  if Dispatching > 0 then
    exit;
  for I := 0 to Retired.Count - 1 do
    TTopazXHostCallback(Retired[I]).Free;
  Retired.Clear;
end;

function TMediaPlayerData.Clone(ANewHost: TTopazXObject): TTopazXObjectTypData;
begin
  raise EInvalidOperation.Create(TopazMessage(tmMediaCannotBeCloned));
  Result := nil;
end;

procedure TMediaPlayerData.ReleaseHandlers;
var
  Event: TTopazMediaEvent;
begin
  for Event := Low(TTopazMediaEvent) to High(TTopazMediaEvent) do
    Discard(Event);
end;

function MediaData(AObject: TTopazXObject): TMediaPlayerData;
begin
  Result := TMediaPlayerData(AObject.TypData);
end;

procedure MediaRaise(AVM: TTopazVirtualMachineBase; AError: Exception);
begin
  if AError is ETopazMediaError then
    RaiseAssertionFailure(AVM, ETopazMediaError(AError).Text)
  else
    RaiseAssertionFailure(AVM, UnicodeString(AError.Message));
end;

function MediaFailureText(D: TMediaPlayerData): UnicodeString;
begin
  Result := TopazMessage({$if defined(Unix) and not defined(Darwin)}tmMediaCannotPlayPlugin{$else}tmMediaCannotPlay{$endif},
    [D.Player.Source, D.Player.ErrorText]);
end;

procedure MediaFireViews(D: TMediaPlayerData; AEvents: TTopazMediaEvents;
  out AHandled: Boolean);
const
  VIEW_TYPES: array[TTopazMediaEvent] of TTopazUIEventType = (
    uieLoaded, uiePlay, uiePause, uieTimeUpdate, uieEnded, uieError);
  VIEW_NAMES: array[TTopazMediaEvent] of UnicodeString = (
    'loaded', 'play', 'pause', 'timeupdate', 'ended', 'error');
var
  Event: TTopazMediaEvent;
  Bindings: array of TMediaViewBinding;
  Element: PTopazUIElement;
  Ev: TTopazUIEvent;
  I: Integer;
begin
  AHandled := False;
  Bindings := nil;
  SetLength(Bindings, D.Views.Count);
  for I := 0 to High(Bindings) do
    Bindings[I] := TMediaViewBinding(D.Views[I]);
  for Event := Low(TTopazMediaEvent) to High(TTopazMediaEvent) do
    if Event in AEvents then
      for I := 0 to High(Bindings) do begin
        if D.Views.IndexOf(Bindings[I]) < 0 then
          continue;
        Element := Bindings[I].Element;
        if not Element^.Base.Handlers.Has(VIEW_NAMES[Event]) then
          continue;
        Ev := TTopazUIEvent.Create(VIEW_TYPES[Event], Element);
        if Event = meError then begin
          Ev.Text := MediaFailureText(D);
          Ev.ErrorSource := 'media player';
          Ev.ErrorClass := 'RuntimeException';
          AHandled := True;
        end;
        Element^.Base.Handlers.Fire(VIEW_NAMES[Event], @Ev);
      end;
end;

function MediaDispatch(AVM: TTopazVirtualMachineBase; D: TMediaPlayerData;
  out AFailed: Boolean): TTopazMediaEvents;
var
  Event: TTopazMediaEvent;
  Handled, ViewHandled: Boolean;
begin
  AFailed := False;
  Result := D.Player.Poll;
  Inc(D.Dispatching);
  try
  for Event := Low(TTopazMediaEvent) to High(TTopazMediaEvent) do
    if (Event in Result) and Assigned(D.Callbacks[Event]) then begin
      if Event = meError then
        D.Callbacks[Event].Call([NewText(AVM, MediaFailureText(D))], Handled)
      else
        D.Callbacks[Event].Call([], Handled);
    end;
  MediaFireViews(D, Result, ViewHandled);
  finally
    Dec(D.Dispatching);
    D.Purge;
  end;
  AFailed := (meError in Result) and not Assigned(D.Callbacks[meError]) and not ViewHandled;
end;

{ TMediaViewBinding }

destructor TMediaViewBinding.Destroy;
begin
  if Assigned(Data) then
    Data.Views.Remove(Self);
  if Assigned(Graphic) then
    Graphic.ReleaseReference;
  Root.Free;
  inherited Destroy;
end;

procedure TMediaViewBinding.Refresh;
var
  Old: Pointer;
  Serial: Cardinal;
begin
  Serial := Data.Player.FrameSerial;
  if Serial = Seen then
    exit;
  Old := Graphic.Handle;
  if not TopazUIVideoFrame(Graphic, Data.Player) then
    exit;
  Seen := Serial;
  Element^.Properties.Image := Graphic.Handle;
  if Old <> Graphic.Handle then
    ElRefresh(Element)
  else
    Element^.InvalidatePaint;
end;

{ TMediaTicker }

constructor TMediaTicker.Create;
begin
  inherited Create;
  FItems := TFPList.Create;
end;

destructor TMediaTicker.Destroy;
begin
  FItems.Free;
  inherited Destroy;
end;

procedure TMediaTicker.Add(AData: TMediaPlayerData);
var
  Animation: TTopazUIAnimation;
begin
  AData.Idle := 0;
  if not Assigned(AData.TickRoot) then
    AData.TickRoot := TTopazXHostCallback.Create(AData.VM, nil, AData.Instance);
  if FItems.IndexOf(AData) < 0 then
    FItems.Add(AData);
  if not FRunning then begin
    Animation := TopazApplication^.Animations.CreateKeyframeAnimation(PDouble(@FTarget), 1);
    Animation.AddKeyframe(0, 0).AddKeyframe(100, 1).SetLoop.SetRedrawProc(@Tick);
    FRunning := True;
  end;
  TopazUIRequestAnimationFrames;
end;

procedure TMediaTicker.Remove(AData: TMediaPlayerData);
begin
  FItems.Remove(AData);
end;

procedure TMediaTicker.Tick;
var
  Items: array of TMediaPlayerData;
  D: TMediaPlayerData;
  I, J: Integer;
  Failure, Active: Boolean;
begin
  Items := nil;
  SetLength(Items, FItems.Count);
  for I := 0 to High(Items) do
    Items[I] := TMediaPlayerData(FItems[I]);
  for I := 0 to High(Items) do begin
    D := Items[I];
    if FItems.IndexOf(D) < 0 then
      continue;
    MediaDispatch(D.VM, D, Failure);
    if Failure then
      TopazApplication^.ReportError(MediaFailureText(D), 'media player', 'RuntimeException');
    if FItems.IndexOf(D) < 0 then
      continue;
    for J := D.Views.Count - 1 downto 0 do
      TMediaViewBinding(D.Views[J]).Refresh;
    Active := (D.Player.Source <> '') and (D.Player.ErrorCode = 0) and
      (not D.Player.Loaded or not D.Player.Paused);
    if Active then
      D.Idle := 0
    else
      Inc(D.Idle);
    if D.Idle > 90 then begin
      FItems.Remove(D);
      FreeAndNil(D.TickRoot);
    end;
  end;
  if FItems.Count = 0 then begin
    FRunning := False;
    TopazApplication^.Animations.Stop(@FTarget);
  end;
end;

procedure MediaVideoRelease(AUserData: Pointer);
begin
  TMediaViewBinding(AUserData).Free;
end;

function MediaVideoEvent(AEvent: PTopazUIEvent; AUserData: Pointer): Boolean;
begin
  Result := False;
end;

function MediaViewSetPlayer(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Binding: TMediaViewBinding;
  E: PTopazUIElement;
begin
  E := ElOf(AArguments[0]);
  Binding := TMediaViewBinding.Create;
  Binding.Element := E;
  Binding.Player := AArguments[1];
  Binding.Data := MediaData(AArguments[1]);
  Binding.Root := TTopazXHostCallback.Create(TTopazXVirtualMachine(AVM), nil, AArguments[1]);
  Binding.Graphic := TTopazUIGraphic.Create;
  E^.Base.Handlers.SetHandler('videobinding', @MediaVideoEvent, Binding, @MediaVideoRelease);
  if E^.Properties.Graphic <> nil then
    E^.Properties.Graphic.ReleaseReference;
  Binding.Graphic.AddReference;
  E^.Properties.Graphic := Binding.Graphic;
  E^.Properties.Image := nil;
  E^.Properties.OwnsImage := False;
  Binding.Data.Views.Add(Binding);
  ElRefresh(E);
  MediaWake(Binding.Data);
  Result := True;
end;

function MediaViewGetPlayer(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  E: PTopazUIElement;
  I: SizeInt;
begin
  E := ElOf(AArguments[0]);
  I := E^.Base.Handlers.IndexOf('videobinding');
  if I >= 0 then
    AResult := TMediaViewBinding(E^.Base.Handlers.Items[I].UserData).Player
  else
    AResult := SysBool(AVM, False);
  Result := True;
end;

function MediaPlayerNew(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  if Length(AArguments) > 1 then
    try
      MediaData(AArguments[0]).Player.Load(TextArg(AArguments, 1));
    except
      on E: Exception do
        MediaRaise(AVM, E);
    end;
  AResult := AArguments[0];
  Result := True;
end;

function MediaPlayerLoad(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  try
    MediaData(AArguments[0]).Player.Load(TextArg(AArguments, 1));
    MediaWake(MediaData(AArguments[0]));
  except
    on E: Exception do
      MediaRaise(AVM, E);
  end;
  Result := True;
end;

function MediaPlayerPlay(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  try
    MediaData(AArguments[0]).Player.Play;
    MediaWake(MediaData(AArguments[0]));
  except
    on E: Exception do
      MediaRaise(AVM, E);
  end;
  Result := True;
end;

function MediaPlayerPause(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  try
    MediaData(AArguments[0]).Player.Pause;
    MediaWake(MediaData(AArguments[0]));
  except
    on E: Exception do
      MediaRaise(AVM, E);
  end;
  Result := True;
end;

function MediaPlayerStop(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  try
    MediaData(AArguments[0]).Player.Stop;
    MediaWake(MediaData(AArguments[0]));
  except
    on E: Exception do
      MediaRaise(AVM, E);
  end;
  Result := True;
end;

function MediaPlayerClose(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  MediaData(AArguments[0]).Player.Close;
  MediaData(AArguments[0]).ReleaseHandlers;
  Result := True;
end;

function MediaPlayerUpdate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  D: TMediaPlayerData;
  Failure: Boolean;
begin
  D := MediaData(AArguments[0]);
  MediaDispatch(AVM, D, Failure);
  if Failure then
    RaiseAssertionFailure(AVM, MediaFailureText(D));
  AResult := SysBool(AVM, not D.Player.Paused and not D.Player.Ended and (D.Player.ErrorCode = 0));
  Result := True;
end;

function MediaPlayerWait(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  D: TMediaPlayerData;
  Failure: Boolean;
  Seconds: Double;
  Start: QWord;
begin
  D := MediaData(AArguments[0]);
  Seconds := -1;
  if Length(AArguments) > 1 then
    Seconds := PDouble(AArguments[1].Data)^;
  Start := GetTickCount64;
  repeat
    MediaDispatch(AVM, D, Failure);
    if Failure then
      RaiseAssertionFailure(AVM, MediaFailureText(D));
    if (D.Player.Source = '') or D.Player.Paused or D.Player.Ended or (D.Player.ErrorCode <> 0) then
      break;
    if (Seconds >= 0) and ((GetTickCount64 - Start) / 1000 >= Seconds) then
      break;
    Sleep(10);
  until False;
  MediaDispatch(AVM, D, Failure);
  AResult := SysBool(AVM, D.Player.Ended);
  Result := True;
end;

function MediaPlayerGetSource(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := NewText(AVM, MediaData(AArguments[0]).Player.Source);
  Result := True;
end;

function MediaPlayerGetCurrentTime(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := NewDouble(AVM, MediaData(AArguments[0]).Player.CurrentTime);
  Result := True;
end;

function MediaPlayerSetCurrentTime(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  try
    MediaData(AArguments[0]).Player.CurrentTime := PDouble(AArguments[1].Data)^;
    MediaWake(MediaData(AArguments[0]));
  except
    on E: Exception do
      MediaRaise(AVM, E);
  end;
  Result := True;
end;

function MediaPlayerGetDuration(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := NewDouble(AVM, MediaData(AArguments[0]).Player.Duration);
  Result := True;
end;

function MediaPlayerGetVolume(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := NewDouble(AVM, MediaData(AArguments[0]).Player.Volume);
  Result := True;
end;

function MediaPlayerSetVolume(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  MediaData(AArguments[0]).Player.Volume := PDouble(AArguments[1].Data)^;
  Result := True;
end;

function MediaPlayerGetRate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := NewDouble(AVM, MediaData(AArguments[0]).Player.PlaybackRate);
  Result := True;
end;

function MediaPlayerSetRate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  MediaData(AArguments[0]).Player.PlaybackRate := PDouble(AArguments[1].Data)^;
  Result := True;
end;

function MediaPlayerGetMuted(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SysBool(AVM, MediaData(AArguments[0]).Player.Muted);
  Result := True;
end;

function MediaPlayerSetMuted(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  MediaData(AArguments[0]).Player.Muted := PBoolean(AArguments[1].Data)^;
  Result := True;
end;

function MediaPlayerGetLoop(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SysBool(AVM, MediaData(AArguments[0]).Player.Loop);
  Result := True;
end;

function MediaPlayerSetLoop(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  MediaData(AArguments[0]).Player.Loop := PBoolean(AArguments[1].Data)^;
  Result := True;
end;

function MediaPlayerGetPaused(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SysBool(AVM, MediaData(AArguments[0]).Player.Paused);
  Result := True;
end;

function MediaPlayerGetEnded(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SysBool(AVM, MediaData(AArguments[0]).Player.Ended);
  Result := True;
end;

function MediaPlayerGetLoaded(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SysBool(AVM, MediaData(AArguments[0]).Player.Loaded);
  Result := True;
end;

function MediaPlayerGetVideoWidth(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := NewInteger(AVM, MediaData(AArguments[0]).Player.VideoWidth);
  Result := True;
end;

function MediaPlayerGetVideoHeight(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := NewInteger(AVM, MediaData(AArguments[0]).Player.VideoHeight);
  Result := True;
end;

procedure MediaSetHandler(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  AEvent: TTopazMediaEvent);
var
  D: TMediaPlayerData;
begin
  D := MediaData(AArguments[0]);
  D.Discard(AEvent);
  D.Callbacks[AEvent] := TTopazXHostCallback.Create(TTopazXVirtualMachine(AVM), AArguments[1], nil);
  D.Handlers[AEvent] := AArguments[1];
end;

function MediaGetHandler(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  AEvent: TTopazMediaEvent): TTopazXObject;
begin
  Result := MediaData(AArguments[0]).Handlers[AEvent];
  if not Assigned(Result) then
    Result := SysBool(AVM, False);
end;

function MediaGetOnLoaded(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := MediaGetHandler(AVM, AArguments, meLoaded);
  Result := True;
end;

function MediaSetOnLoaded(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  MediaSetHandler(AVM, AArguments, meLoaded);
  Result := True;
end;

function MediaGetOnPlay(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := MediaGetHandler(AVM, AArguments, mePlay);
  Result := True;
end;

function MediaSetOnPlay(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  MediaSetHandler(AVM, AArguments, mePlay);
  Result := True;
end;

function MediaGetOnPause(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := MediaGetHandler(AVM, AArguments, mePause);
  Result := True;
end;

function MediaSetOnPause(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  MediaSetHandler(AVM, AArguments, mePause);
  Result := True;
end;

function MediaGetOnTimeUpdate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := MediaGetHandler(AVM, AArguments, meTimeUpdate);
  Result := True;
end;

function MediaSetOnTimeUpdate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  MediaSetHandler(AVM, AArguments, meTimeUpdate);
  Result := True;
end;

function MediaGetOnEnded(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := MediaGetHandler(AVM, AArguments, meEnded);
  Result := True;
end;

function MediaSetOnEnded(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  MediaSetHandler(AVM, AArguments, meEnded);
  Result := True;
end;

function MediaGetOnError(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := MediaGetHandler(AVM, AArguments, meError);
  Result := True;
end;

function MediaSetOnError(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  MediaSetHandler(AVM, AArguments, meError);
  Result := True;
end;

{ TMediaPlayerType }

constructor TMediaPlayerType.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;
  FVM := AVM;
  FCustomName := 'MEDIAPLAYER';
  SourceName := 'MediaPlayer';
end;

procedure TMediaPlayerType.InitializeObject(AObject: TTopazXObject);
var
  Data: TMediaPlayerData;
begin
  inherited InitializeObject(AObject);
  Data := TMediaPlayerData.Create(AObject);
  Data.VM := VM;
  Data.Player := TTopazMediaPlayer.Create;
  AObject.TypData := Data;
end;

procedure TMediaPlayerType.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;
  inherited FinalizeObject(AObject);
end;

function TMediaPlayerType.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

procedure TMediaPlayerType.Setup;
var
  S, B, D, I, F: TTopazXType;
begin
  inherited Setup;
  S := VM.BasicTypeByKind(okUnicodeString);
  B := VM.BasicTypeByKind(okBoolean);
  D := VM.BasicTypeByKind(okDouble);
  I := VM.BasicTypeByKind(okInt64);
  F := VM.BasicTypeByKind(okFunctionOverloads);

  NativeMethod(Self, 'New', @MediaPlayerNew, Self, [], [], 0, True);
  NativeMethod(Self, 'New', @MediaPlayerNew, Self, ['Source'], [S], 0, True);
  NativeMethod(Self, 'Load', @MediaPlayerLoad, nil, ['Source'], [S]);
  NativeMethod(Self, 'Play', @MediaPlayerPlay, nil, [], []);
  NativeMethod(Self, 'Pause', @MediaPlayerPause, nil, [], []);
  NativeMethod(Self, 'Stop', @MediaPlayerStop, nil, [], []);
  NativeMethod(Self, 'Close', @MediaPlayerClose, nil, [], []);
  NativeMethod(Self, 'Update', @MediaPlayerUpdate, B, [], []);
  NativeMethod(Self, 'Wait', @MediaPlayerWait, B, [], []);
  NativeMethod(Self, 'Wait', @MediaPlayerWait, B, ['Seconds'], [D]);

  NativeProperty(VM, Self, 'Source', S, @MediaPlayerGetSource, nil);
  NativeProperty(VM, Self, 'CurrentTime', D, @MediaPlayerGetCurrentTime, @MediaPlayerSetCurrentTime);
  NativeProperty(VM, Self, 'Duration', D, @MediaPlayerGetDuration, nil);
  NativeProperty(VM, Self, 'Volume', D, @MediaPlayerGetVolume, @MediaPlayerSetVolume);
  NativeProperty(VM, Self, 'PlaybackRate', D, @MediaPlayerGetRate, @MediaPlayerSetRate);
  NativeProperty(VM, Self, 'Muted', B, @MediaPlayerGetMuted, @MediaPlayerSetMuted);
  NativeProperty(VM, Self, 'Loop', B, @MediaPlayerGetLoop, @MediaPlayerSetLoop);
  NativeProperty(VM, Self, 'Paused', B, @MediaPlayerGetPaused, nil);
  NativeProperty(VM, Self, 'Ended', B, @MediaPlayerGetEnded, nil);
  NativeProperty(VM, Self, 'Loaded', B, @MediaPlayerGetLoaded, nil);
  NativeProperty(VM, Self, 'VideoWidth', I, @MediaPlayerGetVideoWidth, nil);
  NativeProperty(VM, Self, 'VideoHeight', I, @MediaPlayerGetVideoHeight, nil);

  NativeProperty(VM, Self, 'OnLoaded', F, @MediaGetOnLoaded, @MediaSetOnLoaded);
  NativeProperty(VM, Self, 'OnPlay', F, @MediaGetOnPlay, @MediaSetOnPlay);
  NativeProperty(VM, Self, 'OnPause', F, @MediaGetOnPause, @MediaSetOnPause);
  NativeProperty(VM, Self, 'OnTimeUpdate', F, @MediaGetOnTimeUpdate, @MediaSetOnTimeUpdate);
  NativeProperty(VM, Self, 'OnEnded', F, @MediaGetOnEnded, @MediaSetOnEnded);
  NativeProperty(VM, Self, 'OnError', F, @MediaGetOnError, @MediaSetOnError);
end;

{ TVideoViewType }

procedure TVideoViewType.InitializeObject(AObject: TTopazXObject);
var
  E: PTopazUIElement;
begin
  inherited InitializeObject(AObject);
  E := ElOf(AObject);
  E^.Properties.Options.ImageFit := 'contain';
  E^.Properties.Options.Active := True;
end;

procedure RegisterStdMedia(AVM: TTopazVirtualMachineBase);
var
  GUIM: TTopazXModule;
  View: TVideoViewType;
  VM: TTopazXVirtualMachine;
  Typ: TMediaPlayerType;
begin
  VM := TTopazXVirtualMachine(AVM);
  Typ := TMediaPlayerType.Create(VM);
  VM.Modules[Hash('CORE.MEDIA')].AddType(Typ);
  Typ.Setup;

  GUIM := VM.Modules[Hash('CORE.GUI')];
  View := TVideoViewType.Create(VM, ckImage, 'VIDEOVIEW');
  View.SourceName := 'VideoView';
  GUIM.AddType(View);
  View.Setup;
  NativeProperty(VM, View, 'PLAYER', Typ, @MediaViewGetPlayer, @MediaViewSetPlayer);
end;
