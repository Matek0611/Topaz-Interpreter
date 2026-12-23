
const
  GstStatePaused = 3;
  GstStatePlaying = 4;
  GstFormatTime = 3;
  GstSeekFlush = 1;
  GstSeekAccurate = 2;
  GstSeekSet = 1;
  GstMessageEos = 1;
  GstMessageError = 2;
  GstMessageAsyncDone = 1 shl 21;
  GstMessageTypeOffset = 64;
  GstSecond = 1000000000;

type
  TGstMapInfo = record
    Memory: Pointer;
    Flags: LongInt;
    Data: PByte;
    Size, MaxSize: PtrUInt;
    UserData: array[0..3] of Pointer;
    Reserved: array[0..3] of Pointer;
  end;

  PTopazGError = ^TTopazGError;
  TTopazGError = record
    Domain: LongWord;
    Code: LongInt;
    Message: PAnsiChar;
  end;

var
  gst_init_check: function(AArgc, AArgv, AError: Pointer): LongInt; cdecl;
  gst_element_factory_make: function(AFactory, AName: PAnsiChar): Pointer; cdecl;
  gst_parse_bin_from_description: function(ADescription: PAnsiChar; AGhost: LongInt; AError: Pointer): Pointer; cdecl;
  gst_util_set_object_arg: procedure(AObject: Pointer; AName, AValue: PAnsiChar); cdecl;
  gst_element_set_state: function(AElement: Pointer; AState: LongInt): LongInt; cdecl;
  gst_element_get_bus: function(AElement: Pointer): Pointer; cdecl;
  gst_bus_timed_pop_filtered: function(ABus: Pointer; ATimeout: QWord; ATypes: LongWord): Pointer; cdecl;
  gst_message_parse_error: procedure(AMessage: Pointer; out AError: PTopazGError; ADebug: Pointer); cdecl;
  gst_mini_object_unref: procedure(AObject: Pointer); cdecl;
  gst_object_unref: procedure(AObject: Pointer); cdecl;
  gst_element_query_position: function(AElement: Pointer; AFormat: LongInt; out AValue: Int64): LongInt; cdecl;
  gst_element_query_duration: function(AElement: Pointer; AFormat: LongInt; out AValue: Int64): LongInt; cdecl;
  gst_element_seek: function(AElement: Pointer; ARate: Double; AFormat, AFlags, AStartType: LongInt;
    AStart: Int64; AStopType: LongInt; AStop: Int64): LongInt; cdecl;
  gst_filename_to_uri: function(AFileName: PAnsiChar; AError: Pointer): PAnsiChar; cdecl;
  gst_sample_get_buffer: function(ASample: Pointer): Pointer; cdecl;
  gst_sample_get_caps: function(ASample: Pointer): Pointer; cdecl;
  gst_caps_get_structure: function(ACaps: Pointer; AIndex: LongWord): Pointer; cdecl;
  gst_structure_get_int: function(AStructure: Pointer; AName: PAnsiChar; out AValue: LongInt): LongInt; cdecl;
  gst_buffer_map: function(ABuffer: Pointer; out AInfo: TGstMapInfo; AFlags: LongInt): LongInt; cdecl;
  gst_buffer_unmap: procedure(ABuffer: Pointer; var AInfo: TGstMapInfo); cdecl;
  gst_app_sink_try_pull_sample: function(ASink: Pointer; ATimeout: QWord): Pointer; cdecl;
  gst_app_sink_try_pull_preroll: function(ASink: Pointer; ATimeout: QWord): Pointer; cdecl;
  g_object_set: procedure(AObject: Pointer; AName: PAnsiChar); cdecl; varargs;
  g_free: procedure(AData: Pointer); cdecl;
  g_error_free: procedure(AError: PTopazGError); cdecl;

  GstReady: Boolean = False;

procedure MediaLoadLibraries;
var
  Core, App, Objects, Glib: TLibHandle;

  function Open(const AName: AnsiString): TLibHandle;
  begin
    Result := LoadLibrary(AName);
    if Result = NilHandle then
      raise ETopazMediaError.CreateText(TopazMessage(tmMediaUnavailable));
  end;

  procedure Resolve(var AProc; ALibrary: TLibHandle; const AName: AnsiString);
  begin
    Pointer(AProc) := GetProcedureAddress(ALibrary, AName);
    if Pointer(AProc) = nil then
      raise ETopazMediaError.CreateText(TopazMessage(tmMediaUnavailable));
  end;

begin
  if GstReady then
    exit;
  SetExceptionMask([exInvalidOp, exDenormalized, exZeroDivide, exOverflow, exUnderflow, exPrecision]);
  Core := Open('libgstreamer-1.0.so.0');
  App := Open('libgstapp-1.0.so.0');
  Objects := Open('libgobject-2.0.so.0');
  Glib := Open('libglib-2.0.so.0');
  Resolve(gst_init_check, Core, 'gst_init_check');
  Resolve(gst_element_factory_make, Core, 'gst_element_factory_make');
  Resolve(gst_parse_bin_from_description, Core, 'gst_parse_bin_from_description');
  Resolve(gst_util_set_object_arg, Core, 'gst_util_set_object_arg');
  Resolve(gst_element_set_state, Core, 'gst_element_set_state');
  Resolve(gst_element_get_bus, Core, 'gst_element_get_bus');
  Resolve(gst_bus_timed_pop_filtered, Core, 'gst_bus_timed_pop_filtered');
  Resolve(gst_message_parse_error, Core, 'gst_message_parse_error');
  Resolve(gst_mini_object_unref, Core, 'gst_mini_object_unref');
  Resolve(gst_object_unref, Core, 'gst_object_unref');
  Resolve(gst_element_query_position, Core, 'gst_element_query_position');
  Resolve(gst_element_query_duration, Core, 'gst_element_query_duration');
  Resolve(gst_element_seek, Core, 'gst_element_seek');
  Resolve(gst_filename_to_uri, Core, 'gst_filename_to_uri');
  Resolve(gst_sample_get_buffer, Core, 'gst_sample_get_buffer');
  Resolve(gst_sample_get_caps, Core, 'gst_sample_get_caps');
  Resolve(gst_caps_get_structure, Core, 'gst_caps_get_structure');
  Resolve(gst_structure_get_int, Core, 'gst_structure_get_int');
  Resolve(gst_buffer_map, Core, 'gst_buffer_map');
  Resolve(gst_buffer_unmap, Core, 'gst_buffer_unmap');
  Resolve(gst_app_sink_try_pull_sample, App, 'gst_app_sink_try_pull_sample');
  Resolve(gst_app_sink_try_pull_preroll, App, 'gst_app_sink_try_pull_preroll');
  Resolve(g_object_set, Objects, 'g_object_set');
  Resolve(g_free, Glib, 'g_free');
  Resolve(g_error_free, Glib, 'g_error_free');
  if gst_init_check(nil, nil, nil) = 0 then
    raise ETopazMediaError.CreateText(TopazMessage(tmMediaUnavailable));
  GstReady := True;
end;

procedure MediaSetArgument(AObject: Pointer; const AName, AValue: AnsiString);
begin
  gst_util_set_object_arg(AObject, PAnsiChar(AName), PAnsiChar(AValue));
end;

function MediaNumber(AValue: Double): AnsiString;
var
  Settings: TFormatSettings;
begin
  Settings := DefaultFormatSettings;
  Settings.DecimalSeparator := '.';
  Result := FloatToStr(AValue, Settings);
end;

procedure TTopazMediaPlayer.RequirePipeline;
begin
  if FPipeline = nil then
    raise ETopazMediaError.CreateText(TopazMessage(tmMediaNotLoaded));
end;

procedure TTopazMediaPlayer.Load(const ASource: UnicodeString);
var
  Path: UnicodeString;
  Utf: AnsiString;
  Uri: PAnsiChar;
  Probe: Pointer;
begin
  Path := ASource;
  if Pos(UnicodeString('://'), Path) = 0 then begin
    Path := ExpandFileName(Path);
    if (ASource = '') or not FileExists(Path) then
      raise ETopazMediaError.CreateText(TopazMessage(tmMediaFileMissing, [ASource]));
  end;
  Close;
  MediaLoadLibraries;
  FPipeline := gst_element_factory_make('playbin', nil);
  FSink := gst_element_factory_make('appsink', nil);
  if (FPipeline = nil) or (FSink = nil) then begin
    Close;
    raise ETopazMediaError.CreateText(TopazMessage(tmMediaUnavailable));
  end;
  MediaSetArgument(FSink, 'caps', 'video/x-raw,format=BGRA');
  MediaSetArgument(FSink, 'max-buffers', '1');
  MediaSetArgument(FSink, 'drop', 'true');
  g_object_set(FPipeline, 'video-sink', FSink, nil);
  Probe := gst_element_factory_make('autoaudiosink', nil);
  if Probe <> nil then
    gst_object_unref(Probe)
  else begin
    Probe := nil;
    if FMuted then
      Probe := gst_element_factory_make('fakesink', nil);
    if Probe = nil then begin
      Close;
      raise ETopazMediaError.CreateText(TopazMessage(tmMediaUnavailable));
    end;
    MediaSetArgument(Probe, 'sync', 'true');
    g_object_set(FPipeline, 'audio-sink', Probe, nil);
  end;
  Utf := UTF8Encode(Path);
  if Pos('://', Utf) = 0 then begin
    Uri := gst_filename_to_uri(PAnsiChar(Utf), nil);
    if Uri <> nil then begin
      Utf := Uri;
      g_free(Uri);
    end;
  end;
  MediaSetArgument(FPipeline, 'uri', Utf);
  MediaSetArgument(FPipeline, 'volume', MediaNumber(FVolume));
  MediaSetArgument(FPipeline, 'mute', LowerCase(BoolToStr(FMuted, True)));
  FBus := gst_element_get_bus(FPipeline);
  FSource := ASource;
  gst_element_set_state(FPipeline, GstStatePaused);
end;

procedure TTopazMediaPlayer.Play;
begin
  RequirePipeline;
  if FAtEnd then
    Seek(0);
  if not FPlaying then
    Include(FPendingEvents, mePlay);
  FPlaying := True;
  gst_element_set_state(FPipeline, GstStatePlaying);
end;

procedure TTopazMediaPlayer.Pause;
begin
  RequirePipeline;
  if FPlaying then
    Include(FPendingEvents, mePause);
  FPlaying := False;
  gst_element_set_state(FPipeline, GstStatePaused);
end;

procedure TTopazMediaPlayer.Close;
begin
  if FSample <> nil then
    gst_mini_object_unref(FSample);
  if FPipeline <> nil then
    gst_element_set_state(FPipeline, 1);
  if FBus <> nil then
    gst_object_unref(FBus);
  if FPipeline <> nil then
    gst_object_unref(FPipeline)
  else if FSink <> nil then
    gst_object_unref(FSink);
  FSample := nil;
  FBus := nil;
  FPipeline := nil;
  FSink := nil;
  FSource := '';
  FLoaded := False;
  FFrame := False;
  FPlaying := False;
  FAtEnd := False;
  FPendingEvents := [];
  FLastReported := 0;
  FWidth := 0;
  FHeight := 0;
  FErrorCode := 0;
  FErrorText := '';
  FPendingTime := -1;
end;

procedure TTopazMediaPlayer.Seek(ATime: Double);
begin
  if gst_element_seek(FPipeline, FRate, GstFormatTime, GstSeekFlush or GstSeekAccurate, GstSeekSet,
    Round(ATime * GstSecond), 0, -1) <> 0 then begin
    FAtEnd := False;
    FLastReported := ATime;
    Include(FPendingEvents, meTimeUpdate);
  end;
end;

procedure TTopazMediaPlayer.Pull;
var
  Sample, Structure: Pointer;
  W, H: LongInt;
begin
  if FSink = nil then
    exit;
  if FPlaying then
    Sample := gst_app_sink_try_pull_sample(FSink, 0)
  else
    Sample := gst_app_sink_try_pull_preroll(FSink, 0);
  if Sample = nil then
    exit;
  if Sample = FSample then begin
    gst_mini_object_unref(Sample);
    exit;
  end;
  if FSample <> nil then
    gst_mini_object_unref(FSample);
  FSample := Sample;
  FFrame := True;
  Structure := gst_caps_get_structure(gst_sample_get_caps(Sample), 0);
  if (gst_structure_get_int(Structure, 'width', W) <> 0) and
    (gst_structure_get_int(Structure, 'height', H) <> 0) then begin
    FWidth := W;
    FHeight := H;
  end;
end;

function TTopazMediaPlayer.Poll: TTopazMediaEvents;
var
  Message: Pointer;
  Kind: LongWord;
  Error: PTopazGError;
  Time: Double;
begin
  Result := [];
  if FPipeline = nil then
    exit;
  repeat
    Message := gst_bus_timed_pop_filtered(FBus, 0, GstMessageEos or GstMessageError or GstMessageAsyncDone);
    if Message = nil then
      break;
    Kind := PLongWord(PByte(Message) + GstMessageTypeOffset)^;
    if Kind = GstMessageError then begin
      Error := nil;
      gst_message_parse_error(Message, Error, nil);
      if Error <> nil then begin
        FErrorCode := LongWord(Error^.Code);
        if FErrorCode = 0 then
          FErrorCode := 1;
        FErrorText := UTF8Decode(AnsiString(Error^.Message));
        g_error_free(Error);
      end;
      FPlaying := False;
      Include(Result, meError);
    end else if Kind = GstMessageAsyncDone then begin
      if not FLoaded then begin
        FLoaded := True;
        Include(Result, meLoaded);
        Pull;
        if (FPendingTime >= 0) or (FRate <> 1) then
          Seek(Max(FPendingTime, 0));
        FPendingTime := -1;
      end;
    end else if Kind = GstMessageEos then begin
      if FLoop then
        Seek(0)
      else begin
        FAtEnd := True;
        FPlaying := False;
        Include(Result, meEnded);
        Include(Result, meTimeUpdate);
      end;
    end;
    gst_mini_object_unref(Message);
  until False;
  Pull;
  if FPlaying then begin
    Time := GetCurrentTime;
    if Abs(Time - FLastReported) >= 0.25 then begin
      FLastReported := Time;
      Include(Result, meTimeUpdate);
    end;
  end;
  Result := Result + FPendingEvents;
  FPendingEvents := [];
end;

function TTopazMediaPlayer.NewFrame: Boolean;
begin
  Pull;
  Result := FFrame;
  FFrame := False;
end;

function TTopazMediaPlayer.CopyFrame(APixels: PByte; AStride, AWidth, AHeight: Integer): Boolean;
var
  Buffer: Pointer;
  Map: TGstMapInfo;
  Row: Integer;
begin
  Result := False;
  if (FSample = nil) or (AWidth <> FWidth) or (AHeight <> FHeight) then
    exit;
  Buffer := gst_sample_get_buffer(FSample);
  if gst_buffer_map(Buffer, Map, 1) = 0 then
    exit;
  if Map.Size >= PtrUInt(AWidth) * 4 * PtrUInt(AHeight) then begin
    for Row := 0 to AHeight - 1 do
      Move(Map.Data[Row * AWidth * 4], APixels[Row * AStride], AWidth * 4);
    Result := True;
  end;
  gst_buffer_unmap(Buffer, Map);
end;

function TTopazMediaPlayer.GetCurrentTime: Double;
var
  Value: Int64;
begin
  if FPipeline = nil then
    exit(0);
  if FPendingTime >= 0 then
    exit(FPendingTime);
  if FAtEnd then
    exit(GetDuration);
  if gst_element_query_position(FPipeline, GstFormatTime, Value) = 0 then
    exit(FLastReported);
  Result := Value / GstSecond;
end;

function TTopazMediaPlayer.GetDuration: Double;
var
  Value: Int64;
begin
  if (FPipeline = nil) or (gst_element_query_duration(FPipeline, GstFormatTime, Value) = 0) or
    (Value < 0) then
    exit(0);
  Result := Value / GstSecond;
end;

function TTopazMediaPlayer.GetPaused: Boolean;
begin
  Result := not FPlaying;
end;

function TTopazMediaPlayer.GetEnded: Boolean;
begin
  Result := FAtEnd;
end;

function TTopazMediaPlayer.GetVideoWidth: Integer;
begin
  Result := FWidth;
end;

function TTopazMediaPlayer.GetVideoHeight: Integer;
begin
  Result := FHeight;
end;

procedure TTopazMediaPlayer.SetCurrentTime(AValue: Double);
begin
  RequirePipeline;
  if AValue < 0 then
    AValue := 0;
  if FLoaded then
    Seek(AValue)
  else
    FPendingTime := AValue;
end;

procedure TTopazMediaPlayer.SetVolume(AValue: Double);
begin
  if AValue < 0 then
    AValue := 0
  else if AValue > 1 then
    AValue := 1;
  FVolume := AValue;
  if FPipeline <> nil then
    MediaSetArgument(FPipeline, 'volume', MediaNumber(FVolume));
end;

procedure TTopazMediaPlayer.SetMuted(AValue: Boolean);
begin
  FMuted := AValue;
  if FPipeline <> nil then
    MediaSetArgument(FPipeline, 'mute', LowerCase(BoolToStr(FMuted, True)));
end;

procedure TTopazMediaPlayer.SetLoop(AValue: Boolean);
begin
  FLoop := AValue;
end;

procedure TTopazMediaPlayer.SetRate(AValue: Double);
var
  Time: Double;
begin
  if AValue < 0.25 then
    AValue := 0.25
  else if AValue > 4 then
    AValue := 4;
  FRate := AValue;
  if (FPipeline <> nil) and FLoaded then begin
    Time := GetCurrentTime;
    Seek(Time);
  end;
end;
