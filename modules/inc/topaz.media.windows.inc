
type
  ITopazMediaNotify = interface(IUnknown)
    ['{FEE7C112-E776-42B5-9BBF-0048524E2BD5}']
    function EventNotify(AEvent: DWORD; AParam1: PtrUInt; AParam2: DWORD): HResult; stdcall;
  end;

  ITopazMediaSignals = interface(IUnknown)
    ['{5B0D3C1E-8E0B-4F0F-9C59-6D1D54D1E0A7}']
    function Take(out AError: LongWord): LongInt;
  end;

  TTopazMediaNotify = class(TInterfacedObject, ITopazMediaNotify, ITopazMediaSignals)
  private
    FFlags, FError: LongInt;
  public
    function EventNotify(AEvent: DWORD; AParam1: PtrUInt; AParam2: DWORD): HResult; stdcall;
    function Take(out AError: LongWord): LongInt;
  end;

  ITopazMediaEngine = interface(IUnknown)
    ['{98A1B0BB-03EB-4935-AE7C-93C1FA0E1C93}']
    function GetError(out AError: IUnknown): HResult; stdcall;
    function SetErrorCode(ACode: Integer): HResult; stdcall;
    function SetSourceElements(AElements: IUnknown): HResult; stdcall;
    function SetSource(AUrl: PWideChar): HResult; stdcall;
    function GetCurrentSource(out AUrl: PWideChar): HResult; stdcall;
    function GetNetworkState: Word; stdcall;
    function GetPreload: Integer; stdcall;
    function SetPreload(AValue: Integer): HResult; stdcall;
    function GetBuffered(out ARanges: IUnknown): HResult; stdcall;
    function Load: HResult; stdcall;
    function CanPlayType(AType: PWideChar; out AAnswer: Integer): HResult; stdcall;
    function GetReadyState: Word; stdcall;
    function IsSeeking: BOOL; stdcall;
    function GetCurrentTime: Double; stdcall;
    function SetCurrentTime(AValue: Double): HResult; stdcall;
    function GetStartTime: Double; stdcall;
    function GetDuration: Double; stdcall;
    function IsPaused: BOOL; stdcall;
    function GetDefaultPlaybackRate: Double; stdcall;
    function SetDefaultPlaybackRate(AValue: Double): HResult; stdcall;
    function GetPlaybackRate: Double; stdcall;
    function SetPlaybackRate(AValue: Double): HResult; stdcall;
    function GetPlayed(out ARanges: IUnknown): HResult; stdcall;
    function GetSeekable(out ARanges: IUnknown): HResult; stdcall;
    function IsEnded: BOOL; stdcall;
    function GetAutoPlay: BOOL; stdcall;
    function SetAutoPlay(AValue: BOOL): HResult; stdcall;
    function GetLoop: BOOL; stdcall;
    function SetLoop(AValue: BOOL): HResult; stdcall;
    function Play: HResult; stdcall;
    function Pause: HResult; stdcall;
    function GetMuted: BOOL; stdcall;
    function SetMuted(AValue: BOOL): HResult; stdcall;
    function GetVolume: Double; stdcall;
    function SetVolume(AValue: Double): HResult; stdcall;
    function HasVideo: BOOL; stdcall;
    function HasAudio: BOOL; stdcall;
    function GetNativeVideoSize(out AWidth, AHeight: DWORD): HResult; stdcall;
    function GetVideoAspectRatio(out AX, AY: DWORD): HResult; stdcall;
    function Shutdown: HResult; stdcall;
    function TransferVideoFrame(ASurface: IUnknown; ASource: Pointer; ATarget: PRect;
      AColor: Pointer): HResult; stdcall;
    function OnVideoStreamTick(out ATime: Int64): HResult; stdcall;
  end;

  ITopazMediaFactory = interface(IUnknown)
    ['{4D645ACE-26AA-4688-9BE1-DF3516990B93}']
    function CreateInstance(AFlags: DWORD; AAttributes: IUnknown;
      out AEngine: ITopazMediaEngine): HResult; stdcall;
  end;

  ITopazMediaAttributes = interface(IUnknown)
    ['{2CD2D921-C447-44A7-A13C-4ADABFC247E3}']
    procedure Skip00; procedure Skip01; procedure Skip02; procedure Skip03; procedure Skip04;
    procedure Skip05; procedure Skip06; procedure Skip07; procedure Skip08; procedure Skip09;
    procedure Skip10; procedure Skip11; procedure Skip12; procedure Skip13; procedure Skip14;
    procedure Skip15; procedure Skip16; procedure Skip17;
    function SetUINT32(const AKey: TGUID; AValue: DWORD): HResult; stdcall;
    procedure Skip19; procedure Skip20; procedure Skip21; procedure Skip22; procedure Skip23;
    function SetUnknown(const AKey: TGUID; AValue: IUnknown): HResult; stdcall;
  end;

  ITopazMediaDeviceManager = interface(IUnknown)
    ['{EB533D5D-2DB6-40F8-97A9-494692014F07}']
    procedure Skip0; procedure Skip1; procedure Skip2; procedure Skip3;
    function ResetDevice(ADevice: IUnknown; AToken: UINT): HResult; stdcall;
  end;

  TTopazMFCreateDeviceManager = function(out AToken: UINT;
    out AManager: ITopazMediaDeviceManager): HResult; stdcall;
  TTopazMFStartup = function(AVersion, AFlags: DWORD): HResult; stdcall;
  TTopazMFCreateAttributes = function(out AAttributes: ITopazMediaAttributes;
    ASize: DWORD): HResult; stdcall;

const
  MediaClassFactory: TGUID = '{B44392DA-499B-446B-A4CB-005FEAD0E6D5}';
  MediaCallbackKey: TGUID = '{C60381B8-83A4-41F8-A3D0-DE05076849A9}';
  MediaOutputFormatKey: TGUID = '{5066893C-8CF9-42BC-8B8A-472212E52726}';
  MediaDeviceManagerKey: TGUID = '{065702DA-1094-486D-8617-EE7CC4EE4648}';

var
  MediaFactory: ITopazMediaFactory;
  MediaCreateAttributes: TTopazMFCreateAttributes;
  MediaCreateDeviceManager: TTopazMFCreateDeviceManager;

function TTopazMediaNotify.EventNotify(AEvent: DWORD; AParam1: PtrUInt;
  AParam2: DWORD): HResult; stdcall;
var
  Flag, Old: LongInt;
begin
  Result := S_OK;
  case AEvent of
    5: begin
      if AParam2 <> 0 then
        InterlockedExchange(FError, LongInt(AParam2))
      else
        InterlockedExchange(FError, LongInt(E_FAIL));
      Flag := 1 shl Ord(meError);
    end;
    8: Flag := 1 shl Ord(mePlay);
    9: Flag := 1 shl Ord(mePause);
    10: Flag := 1 shl Ord(meLoaded);
    18: Flag := 1 shl Ord(meTimeUpdate);
    19: Flag := 1 shl Ord(meEnded);
  else
    exit;
  end;
  repeat
    Old := FFlags;
  until InterlockedCompareExchange(FFlags, Old or Flag, Old) = Old;
end;

function TTopazMediaNotify.Take(out AError: LongWord): LongInt;
begin
  Result := InterlockedExchange(FFlags, 0);
  AError := LongWord(FError);
end;

procedure MediaCheck(AResult: HResult);
begin
  if Failed(AResult) then
    raise ETopazMediaError.CreateText(TopazMessage(tmMediaSystemError,
      [UnicodeString(IntToHex(LongWord(AResult), 8))]));
end;

procedure MediaStartup;
var
  Platforms: HMODULE;
  Startup: TTopazMFStartup;
  Init: HResult;
  Factory: ITopazMediaFactory;
begin
  Init := CoInitializeEx(nil, COINIT_APARTMENTTHREADED);
  if Failed(Init) and (Init <> HResult($80010106)) then
    MediaCheck(Init);
  if Assigned(MediaFactory) then
    exit;
  Platforms := LoadLibraryW('mfplat.dll');
  if Platforms = 0 then
    raise ETopazMediaError.CreateText(TopazMessage(tmMediaUnavailable));
  Pointer(Startup) := GetProcAddress(Platforms, 'MFStartup');
  Pointer(MediaCreateAttributes) := GetProcAddress(Platforms, 'MFCreateAttributes');
  Pointer(MediaCreateDeviceManager) := GetProcAddress(Platforms, 'MFCreateDXGIDeviceManager');
  if not Assigned(Startup) or not Assigned(MediaCreateAttributes) then
    raise ETopazMediaError.CreateText(TopazMessage(tmMediaUnavailable));
  MediaCheck(Startup($00020070, 0));
  if Failed(CoCreateInstance(MediaClassFactory, nil, CLSCTX_INPROC_SERVER,
    ITopazMediaFactory, Factory)) then
    raise ETopazMediaError.CreateText(TopazMessage(tmMediaUnavailable));
  MediaFactory := Factory;
end;

procedure TTopazMediaPlayer.RequireEngine;
begin
  if not Assigned(FEngine) then
    raise ETopazMediaError.CreateText(TopazMessage(tmMediaNotLoaded));
end;

procedure TTopazMediaPlayer.Load(const ASource: UnicodeString);
var
  Attributes: ITopazMediaAttributes;
  Notify: ITopazMediaNotify;
  Engine: ITopazMediaEngine;
  Path: UnicodeString;
  Url: PWideChar;
  Manager: ITopazMediaDeviceManager;
  Token: UINT;
begin
  Path := ASource;
  if Pos(UnicodeString('://'), Path) = 0 then begin
    Path := ExpandFileName(Path);
    if (ASource = '') or not FileExists(Path) then
      raise ETopazMediaError.CreateText(TopazMessage(tmMediaFileMissing, [ASource]));
  end;
  Close;
  MediaStartup;
  Notify := TTopazMediaNotify.Create;
  MediaCheck(MediaCreateAttributes(Attributes, 2));
  MediaCheck(Attributes.SetUnknown(MediaCallbackKey, Notify));
  MediaCheck(Attributes.SetUINT32(MediaOutputFormatKey, 87));
  if Assigned(TopazMediaDevice) then
    FDevice := TopazMediaDevice();
  if Assigned(FDevice) and Assigned(MediaCreateDeviceManager) then begin
    MediaCheck(MediaCreateDeviceManager(Token, Manager));
    MediaCheck(Manager.ResetDevice(IUnknown(FDevice), Token));
    MediaCheck(Attributes.SetUnknown(MediaDeviceManagerKey, Manager));
  end;
  MediaCheck(MediaFactory.CreateInstance(0, Attributes, Engine));
  FEngine := Engine;
  FNotify := Notify;
  FSource := ASource;
  Engine.SetVolume(FVolume);
  Engine.SetMuted(FMuted);
  Engine.SetLoop(FLoop);
  Engine.SetDefaultPlaybackRate(FRate);
  Url := SysAllocString(PWideChar(Path));
  try
    MediaCheck(Engine.SetSource(Url));
  finally
    SysFreeString(Url);
  end;
end;

procedure TTopazMediaPlayer.Play;
begin
  RequireEngine;
  MediaCheck(ITopazMediaEngine(FEngine).Play);
end;

procedure TTopazMediaPlayer.Pause;
begin
  RequireEngine;
  MediaCheck(ITopazMediaEngine(FEngine).Pause);
end;

procedure TTopazMediaPlayer.Close;
begin
  if Assigned(FEngine) then
    ITopazMediaEngine(FEngine).Shutdown;
  FEngine := nil;
  FNotify := nil;
  FSource := '';
  FLoaded := False;
  FErrorCode := 0;
  FErrorText := '';
  FFrame := False;
  FDevice := nil;
  FPendingTime := -1;
end;

function TTopazMediaPlayer.Poll: TTopazMediaEvents;
var
  Flags: LongInt;
  Error: LongWord;
  Event: TTopazMediaEvent;
begin
  Result := [];
  if not Assigned(FNotify) then
    exit;
  Tick;
  Flags := (FNotify as ITopazMediaSignals).Take(Error);
  for Event := Low(TTopazMediaEvent) to High(TTopazMediaEvent) do
    if Flags and (1 shl Ord(Event)) <> 0 then
      Include(Result, Event);
  if meError in Result then begin
    FErrorCode := Error;
    FErrorText := UnicodeString(IntToHex(Error, 8));
  end;
  if meLoaded in Result then begin
    FLoaded := True;
    ITopazMediaEngine(FEngine).SetPlaybackRate(FRate);
    if FPendingTime >= 0 then
      ITopazMediaEngine(FEngine).SetCurrentTime(FPendingTime);
    FPendingTime := -1;
  end;
end;

procedure TTopazMediaPlayer.Tick;
var
  Time: Int64;
begin
  if Assigned(FEngine) and ITopazMediaEngine(FEngine).HasVideo and
    (ITopazMediaEngine(FEngine).OnVideoStreamTick(Time) = S_OK) then
    FFrame := True;
end;

function TTopazMediaPlayer.NewFrame: Boolean;
begin
  Tick;
  Result := FFrame;
  FFrame := False;
end;

function TTopazMediaPlayer.TransferFrame(const ASurface: IUnknown; AWidth, AHeight: Integer): Boolean;
var
  Target: TRect;
  Black: DWORD;
begin
  Target.Left := 0;
  Target.Top := 0;
  Target.Right := AWidth;
  Target.Bottom := AHeight;
  Black := $FF000000;
  Result := Assigned(FEngine) and
    Succeeded(ITopazMediaEngine(FEngine).TransferVideoFrame(ASurface, nil, @Target, @Black));
end;

function TTopazMediaPlayer.GetCurrentTime: Double;
begin
  if not Assigned(FEngine) then
    exit(0);
  if FPendingTime >= 0 then
    exit(FPendingTime);
  Result := ITopazMediaEngine(FEngine).GetCurrentTime;
  if IsNan(Result) then
    Result := 0;
end;

function TTopazMediaPlayer.GetDuration: Double;
begin
  if not Assigned(FEngine) then
    exit(0);
  Result := ITopazMediaEngine(FEngine).GetDuration;
  if IsNan(Result) or IsInfinite(Result) then
    Result := 0;
end;

function TTopazMediaPlayer.GetPaused: Boolean;
begin
  Result := not Assigned(FEngine) or ITopazMediaEngine(FEngine).IsPaused or
    ITopazMediaEngine(FEngine).IsEnded;
end;

function TTopazMediaPlayer.GetEnded: Boolean;
begin
  Result := Assigned(FEngine) and ITopazMediaEngine(FEngine).IsEnded;
end;

function TTopazMediaPlayer.GetVideoWidth: Integer;
var
  W, H: DWORD;
begin
  Result := 0;
  if Assigned(FEngine) and Succeeded(ITopazMediaEngine(FEngine).GetNativeVideoSize(W, H)) then
    Result := W;
end;

function TTopazMediaPlayer.GetVideoHeight: Integer;
var
  W, H: DWORD;
begin
  Result := 0;
  if Assigned(FEngine) and Succeeded(ITopazMediaEngine(FEngine).GetNativeVideoSize(W, H)) then
    Result := H;
end;

procedure TTopazMediaPlayer.SetCurrentTime(AValue: Double);
begin
  RequireEngine;
  if AValue < 0 then
    AValue := 0;
  if FLoaded then
    MediaCheck(ITopazMediaEngine(FEngine).SetCurrentTime(AValue))
  else
    FPendingTime := AValue;
end;

procedure TTopazMediaPlayer.SetVolume(AValue: Double);
begin
  FVolume := EnsureRange(AValue, 0, 1);
  if Assigned(FEngine) then
    ITopazMediaEngine(FEngine).SetVolume(FVolume);
end;

procedure TTopazMediaPlayer.SetMuted(AValue: Boolean);
begin
  FMuted := AValue;
  if Assigned(FEngine) then
    ITopazMediaEngine(FEngine).SetMuted(AValue);
end;

procedure TTopazMediaPlayer.SetLoop(AValue: Boolean);
begin
  FLoop := AValue;
  if Assigned(FEngine) then
    ITopazMediaEngine(FEngine).SetLoop(AValue);
end;

procedure TTopazMediaPlayer.SetRate(AValue: Double);
begin
  FRate := EnsureRange(AValue, 0.25, 4);
  if Assigned(FEngine) then begin
    ITopazMediaEngine(FEngine).SetDefaultPlaybackRate(FRate);
    ITopazMediaEngine(FEngine).SetPlaybackRate(FRate);
  end;
end;
