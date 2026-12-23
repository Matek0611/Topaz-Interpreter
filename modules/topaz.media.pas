{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Media Player
}

unit Topaz.Media;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Math{$ifdef Windows}, Windows, ActiveX{$endif}{$ifdef Unix}, dynlibs{$endif};

type
  ETopazMediaError = class(Exception)
  private
    FText: UnicodeString;
  public
    constructor CreateText(const AText: UnicodeString);
    property Text: UnicodeString read FText;
  end;

  TTopazMediaEvent = (meLoaded, mePlay, mePause, meTimeUpdate, meEnded, meError);
  TTopazMediaEvents = set of TTopazMediaEvent;

  TTopazMediaDeviceProvider = function: Pointer;

  TTopazMediaPlayer = class
  private
    FSerial: Cardinal;
    FSource: UnicodeString;
    FVolume, FRate, FPendingTime: Double;
    FMuted, FLoop, FLoaded, FFrame: Boolean;
    FErrorCode: LongWord;
    FErrorText: UnicodeString;
    {$ifdef Windows}
    FEngine, FNotify: IUnknown;
    FDevice: Pointer;
    procedure RequireEngine;
    procedure Tick;
    {$endif}
    {$if defined(Unix) and not defined(Darwin)}
    FPipeline, FSink, FBus, FSample: Pointer;
    FPlaying, FAtEnd: Boolean;
    FPendingEvents: TTopazMediaEvents;
    FLastReported: Double;
    FWidth, FHeight: Integer;
    procedure RequirePipeline;
    procedure Seek(ATime: Double);
    procedure Pull;
    {$endif}
    {$ifdef Darwin}
    FPlayer, FItem, FOutput, FBuffer: Pointer;
    FPlaying, FAtEnd: Boolean;
    FPendingEvents: TTopazMediaEvents;
    FLastReported: Double;
    FWidth, FHeight: Integer;
    procedure RequirePlayer;
    procedure Seek(ATime: Double);
    procedure Pull;
    {$endif}
    function GetCurrentTime: Double;
    function GetDuration: Double;
    function GetPaused: Boolean;
    function GetEnded: Boolean;
    function GetVideoWidth: Integer;
    function GetVideoHeight: Integer;
    procedure SetCurrentTime(AValue: Double);
    procedure SetVolume(AValue: Double);
    procedure SetMuted(AValue: Boolean);
    procedure SetLoop(AValue: Boolean);
    procedure SetRate(AValue: Double);
  public
    constructor Create;
    destructor Destroy; override;

    procedure Load(const ASource: UnicodeString);
    procedure Play;
    procedure Pause;
    procedure Stop;
    procedure Close;
    function Poll: TTopazMediaEvents;
    function NewFrame: Boolean;
    function FrameSerial: Cardinal;
    {$ifdef Windows}
    function TransferFrame(const ASurface: IUnknown; AWidth, AHeight: Integer): Boolean;
    property Device: Pointer read FDevice;
    {$else}
    function CopyFrame(APixels: PByte; AStride, AWidth, AHeight: Integer): Boolean;
    {$endif}

    property Source: UnicodeString read FSource;
    property CurrentTime: Double read GetCurrentTime write SetCurrentTime;
    property Duration: Double read GetDuration;
    property Volume: Double read FVolume write SetVolume;
    property Muted: Boolean read FMuted write SetMuted;
    property Loop: Boolean read FLoop write SetLoop;
    property PlaybackRate: Double read FRate write SetRate;
    property Paused: Boolean read GetPaused;
    property Ended: Boolean read GetEnded;
    property Loaded: Boolean read FLoaded;
    property ErrorCode: LongWord read FErrorCode;
    property ErrorText: UnicodeString read FErrorText;
    property VideoWidth: Integer read GetVideoWidth;
    property VideoHeight: Integer read GetVideoHeight;
  end;

var
  TopazMediaDevice: TTopazMediaDeviceProvider = nil;

implementation

uses Topaz.ErrorMessages;

constructor ETopazMediaError.CreateText(const AText: UnicodeString);
begin
  inherited Create(UTF8Encode(AText));
  FText := AText;
end;

{$ifdef Windows}
  {$i inc/topaz.media.windows.inc}
{$else}
  {$ifdef Darwin}
    {$i inc/topaz.media.macos.inc}
  {$else}
    {$i inc/topaz.media.gstreamer.inc}
  {$endif}
{$endif}

constructor TTopazMediaPlayer.Create;
begin
  inherited Create;
  FVolume := 1;
  FRate := 1;
  FPendingTime := -1;
end;

destructor TTopazMediaPlayer.Destroy;
begin
  Close;
  inherited Destroy;
end;

function TTopazMediaPlayer.FrameSerial: Cardinal;
begin
  if NewFrame then
    Inc(FSerial);
  Result := FSerial;
end;

procedure TTopazMediaPlayer.Stop;
begin
  if FSource = '' then
    exit;
  Pause;
  CurrentTime := 0;
end;

end.
