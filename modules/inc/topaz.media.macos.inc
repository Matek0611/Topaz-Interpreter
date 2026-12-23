
const
  CocoaPixelBGRA = $42475241;
  CocoaStatusReady = 1;
  CocoaStatusFailed = 2;

type
  TCocoaTime = record
    Value: Int64;
    TimeScale: LongInt;
    Flags: LongWord;
    Epoch: Int64;
  end;

  TCocoaSize = record
    Width, Height: Double;
  end;

  TCocoaGet = function(AObject, ASelector: Pointer): Pointer; cdecl;
  TCocoaWith = function(AObject, ASelector, AValue: Pointer): Pointer; cdecl;
  TCocoaWithTwo = function(AObject, ASelector, AFirst, ASecond: Pointer): Pointer; cdecl;
  TCocoaNumber = function(AObject, ASelector: Pointer; AValue: LongWord): Pointer; cdecl;
  TCocoaInteger = function(AObject, ASelector: Pointer): PtrInt; cdecl;
  TCocoaFloat = function(AObject, ASelector: Pointer): Single; cdecl;
  TCocoaSetFloat = procedure(AObject, ASelector: Pointer; AValue: Single); cdecl;
  TCocoaSetBool = procedure(AObject, ASelector: Pointer; AValue: ByteBool); cdecl;
  TCocoaGetTime = function(AObject, ASelector: Pointer): TCocoaTime; cdecl;
  TCocoaGetSize = function(AObject, ASelector: Pointer): TCocoaSize; cdecl;
  TCocoaSeek = procedure(AObject, ASelector: Pointer; ATime, ABefore, AAfter: TCocoaTime); cdecl;
  TCocoaHasNew = function(AObject, ASelector: Pointer; ATime: TCocoaTime): ByteBool; cdecl;
  TCocoaCopy = function(AObject, ASelector: Pointer; ATime: TCocoaTime; ADisplay: Pointer): Pointer; cdecl;

var
  objc_getClass: function(AName: PAnsiChar): Pointer; cdecl;
  sel_registerName: function(AName: PAnsiChar): Pointer; cdecl;
  objc_autoreleasePoolPush: function: Pointer; cdecl;
  objc_autoreleasePoolPop: procedure(APool: Pointer); cdecl;
  CMTimeMakeWithSeconds: function(ASeconds: Double; AScale: LongInt): TCocoaTime; cdecl;
  CMTimeGetSeconds: function(ATime: TCocoaTime): Double; cdecl;
  CVPixelBufferLockBaseAddress: function(ABuffer: Pointer; AFlags: QWord): LongInt; cdecl;
  CVPixelBufferUnlockBaseAddress: function(ABuffer: Pointer; AFlags: QWord): LongInt; cdecl;
  CVPixelBufferGetBaseAddress: function(ABuffer: Pointer): PByte; cdecl;
  CVPixelBufferGetBytesPerRow: function(ABuffer: Pointer): PtrUInt; cdecl;
  CVPixelBufferGetWidth: function(ABuffer: Pointer): PtrUInt; cdecl;
  CVPixelBufferGetHeight: function(ABuffer: Pointer): PtrUInt; cdecl;
  CVPixelBufferRelease: procedure(ABuffer: Pointer); cdecl;
  CFRunLoopRunInMode: function(AMode: Pointer; ASeconds: Double; AReturn: ByteBool): LongInt; cdecl;

  CocoaSend, CocoaSendStruct: Pointer;
  CocoaPixelFormatKey, CocoaRunLoopMode: Pointer;
  CocoaReady: Boolean = False;

procedure MediaLoadLibraries;
var
  Objects, Foundation, Media, Video, CoreTime: TLibHandle;

  function Open(const AName: AnsiString): TLibHandle;
  begin
    Result := LoadLibrary(AName);
    if Result = NilHandle then
      raise ETopazMediaError.CreateText(TopazMessage(tmMediaUnavailable));
  end;

  function Find(ALibrary: TLibHandle; const AName: AnsiString): Pointer;
  begin
    Result := GetProcedureAddress(ALibrary, AName);
    if Result = nil then
      raise ETopazMediaError.CreateText(TopazMessage(tmMediaUnavailable));
  end;

  function Framework(const AName: AnsiString): TLibHandle;
  begin
    Result := Open('/System/Library/Frameworks/' + AName + '.framework/' + AName);
  end;

begin
  if CocoaReady then
    exit;
  SetExceptionMask([exInvalidOp, exDenormalized, exZeroDivide, exOverflow, exUnderflow, exPrecision]);
  Objects := Open('/usr/lib/libobjc.A.dylib');
  Foundation := Framework('CoreFoundation');
  Framework('Foundation');
  Framework('AVFoundation');
  CoreTime := Framework('CoreMedia');
  Video := Framework('CoreVideo');
  Pointer(objc_getClass) := Find(Objects, 'objc_getClass');
  Pointer(sel_registerName) := Find(Objects, 'sel_registerName');
  Pointer(objc_autoreleasePoolPush) := Find(Objects, 'objc_autoreleasePoolPush');
  Pointer(objc_autoreleasePoolPop) := Find(Objects, 'objc_autoreleasePoolPop');
  CocoaSend := Find(Objects, 'objc_msgSend');
  {$ifdef CPUX86_64}
  CocoaSendStruct := Find(Objects, 'objc_msgSend_stret');
  {$else}
  CocoaSendStruct := CocoaSend;
  {$endif}
  Pointer(CMTimeMakeWithSeconds) := Find(CoreTime, 'CMTimeMakeWithSeconds');
  Pointer(CMTimeGetSeconds) := Find(CoreTime, 'CMTimeGetSeconds');
  Pointer(CVPixelBufferLockBaseAddress) := Find(Video, 'CVPixelBufferLockBaseAddress');
  Pointer(CVPixelBufferUnlockBaseAddress) := Find(Video, 'CVPixelBufferUnlockBaseAddress');
  Pointer(CVPixelBufferGetBaseAddress) := Find(Video, 'CVPixelBufferGetBaseAddress');
  Pointer(CVPixelBufferGetBytesPerRow) := Find(Video, 'CVPixelBufferGetBytesPerRow');
  Pointer(CVPixelBufferGetWidth) := Find(Video, 'CVPixelBufferGetWidth');
  Pointer(CVPixelBufferGetHeight) := Find(Video, 'CVPixelBufferGetHeight');
  Pointer(CVPixelBufferRelease) := Find(Video, 'CVPixelBufferRelease');
  Pointer(CFRunLoopRunInMode) := Find(Foundation, 'CFRunLoopRunInMode');
  CocoaPixelFormatKey := PPointer(Find(Video, 'kCVPixelBufferPixelFormatTypeKey'))^;
  CocoaRunLoopMode := PPointer(Find(Foundation, 'kCFRunLoopDefaultMode'))^;
  CocoaReady := True;
end;

function CocoaSelector(const AName: AnsiString): Pointer;
begin
  Result := sel_registerName(PAnsiChar(AName));
end;

function CocoaClass(const AName: AnsiString): Pointer;
begin
  Result := objc_getClass(PAnsiChar(AName));
end;

function CocoaCall(AObject: Pointer; const AName: AnsiString): Pointer;
begin
  Result := TCocoaGet(CocoaSend)(AObject, CocoaSelector(AName));
end;

function CocoaCallWith(AObject: Pointer; const AName: AnsiString; AValue: Pointer): Pointer;
begin
  Result := TCocoaWith(CocoaSend)(AObject, CocoaSelector(AName), AValue);
end;

function CocoaString(const AValue: UnicodeString): Pointer;
var
  Utf: AnsiString;
begin
  Utf := UTF8Encode(AValue);
  Result := CocoaCallWith(CocoaClass('NSString'), 'stringWithUTF8String:', PAnsiChar(Utf));
end;

function CocoaItemTime(AItem: Pointer): TCocoaTime;
begin
  Result := TCocoaGetTime(CocoaSendStruct)(AItem, CocoaSelector('currentTime'));
end;

procedure TTopazMediaPlayer.RequirePlayer;
begin
  if FPlayer = nil then
    raise ETopazMediaError.CreateText(TopazMessage(tmMediaNotLoaded));
end;

procedure TTopazMediaPlayer.Load(const ASource: UnicodeString);
var
  Path: UnicodeString;
  Pool, Url, Number, Attributes: Pointer;
  Local: Boolean;
begin
  Path := ASource;
  Local := Pos(UnicodeString('://'), Path) = 0;
  if Local then begin
    Path := ExpandFileName(Path);
    if (ASource = '') or not FileExists(Path) then
      raise ETopazMediaError.CreateText(TopazMessage(tmMediaFileMissing, [ASource]));
  end;
  Close;
  MediaLoadLibraries;
  Pool := objc_autoreleasePoolPush();
  try
    if Local then
      Url := CocoaCallWith(CocoaClass('NSURL'), 'fileURLWithPath:', CocoaString(Path))
    else
      Url := CocoaCallWith(CocoaClass('NSURL'), 'URLWithString:', CocoaString(Path));
    if Url = nil then
      raise ETopazMediaError.CreateText(TopazMessage(tmMediaFileMissing, [ASource]));
    Number := TCocoaNumber(CocoaSend)(CocoaClass('NSNumber'), CocoaSelector('numberWithUnsignedInt:'),
      CocoaPixelBGRA);
    Attributes := TCocoaWithTwo(CocoaSend)(CocoaClass('NSDictionary'),
      CocoaSelector('dictionaryWithObject:forKey:'), Number, CocoaPixelFormatKey);
    FItem := CocoaCallWith(CocoaCall(CocoaClass('AVPlayerItem'), 'alloc'), 'initWithURL:', Url);
    FOutput := CocoaCallWith(CocoaCall(CocoaClass('AVPlayerItemVideoOutput'), 'alloc'),
      'initWithPixelBufferAttributes:', Attributes);
    CocoaCallWith(FItem, 'addOutput:', FOutput);
    FPlayer := CocoaCallWith(CocoaCall(CocoaClass('AVPlayer'), 'alloc'), 'initWithPlayerItem:', FItem);
    if (FPlayer = nil) or (FItem = nil) then
      raise ETopazMediaError.CreateText(TopazMessage(tmMediaUnavailable));
    FSource := ASource;
    TCocoaSetFloat(CocoaSend)(FPlayer, CocoaSelector('setVolume:'), FVolume);
    TCocoaSetBool(CocoaSend)(FPlayer, CocoaSelector('setMuted:'), FMuted);
  finally
    objc_autoreleasePoolPop(Pool);
  end;
end;

procedure TTopazMediaPlayer.Play;
begin
  RequirePlayer;
  if FAtEnd then
    Seek(0);
  if not FPlaying then
    Include(FPendingEvents, mePlay);
  FPlaying := True;
  TCocoaSetFloat(CocoaSend)(FPlayer, CocoaSelector('setRate:'), FRate);
end;

procedure TTopazMediaPlayer.Pause;
begin
  RequirePlayer;
  if FPlaying then
    Include(FPendingEvents, mePause);
  FPlaying := False;
  CocoaCall(FPlayer, 'pause');
end;

procedure TTopazMediaPlayer.Close;
begin
  if FBuffer <> nil then
    CVPixelBufferRelease(FBuffer);
  if FPlayer <> nil then begin
    CocoaCall(FPlayer, 'pause');
    CocoaCall(FPlayer, 'release');
  end;
  if FOutput <> nil then
    CocoaCall(FOutput, 'release');
  if FItem <> nil then
    CocoaCall(FItem, 'release');
  FBuffer := nil;
  FPlayer := nil;
  FOutput := nil;
  FItem := nil;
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
var
  Zero: TCocoaTime;
begin
  Zero := Default(TCocoaTime);
  Zero.TimeScale := 1;
  Zero.Flags := 1;
  TCocoaSeek(CocoaSend)(FPlayer, CocoaSelector('seekToTime:toleranceBefore:toleranceAfter:'),
    CMTimeMakeWithSeconds(ATime, 600), Zero, Zero);
  FAtEnd := False;
  FLastReported := ATime;
  Include(FPendingEvents, meTimeUpdate);
end;

procedure TTopazMediaPlayer.Pull;
var
  Time: TCocoaTime;
  Buffer: Pointer;
begin
  if FOutput = nil then
    exit;
  Time := CocoaItemTime(FItem);
  if not TCocoaHasNew(CocoaSend)(FOutput, CocoaSelector('hasNewPixelBufferForItemTime:'), Time) then
    exit;
  Buffer := TCocoaCopy(CocoaSend)(FOutput, CocoaSelector('copyPixelBufferForItemTime:itemTimeForDisplay:'),
    Time, nil);
  if Buffer = nil then
    exit;
  if FBuffer <> nil then
    CVPixelBufferRelease(FBuffer);
  FBuffer := Buffer;
  FFrame := True;
  FWidth := CVPixelBufferGetWidth(Buffer);
  FHeight := CVPixelBufferGetHeight(Buffer);
end;

function TTopazMediaPlayer.Poll: TTopazMediaEvents;
var
  Pool, Error, Text: Pointer;
  Status: PtrInt;
  Time, Total: Double;
begin
  Result := [];
  if FPlayer = nil then
    exit;
  Pool := objc_autoreleasePoolPush();
  try
    CFRunLoopRunInMode(CocoaRunLoopMode, 0, False);
    Status := TCocoaInteger(CocoaSend)(FItem, CocoaSelector('status'));
    if (Status = CocoaStatusFailed) and (FErrorCode = 0) then begin
      Error := CocoaCall(FItem, 'error');
      if Error <> nil then begin
        FErrorCode := LongWord(TCocoaInteger(CocoaSend)(Error, CocoaSelector('code')));
        Text := CocoaCall(CocoaCall(Error, 'localizedDescription'), 'UTF8String');
        FErrorText := UTF8Decode(AnsiString(PAnsiChar(Text)));
      end;
      if FErrorCode = 0 then
        FErrorCode := 1;
      FPlaying := False;
      Include(Result, meError);
    end;
    if (Status = CocoaStatusReady) and not FLoaded then begin
      FLoaded := True;
      Include(Result, meLoaded);
      if FPendingTime >= 0 then
        Seek(FPendingTime);
      FPendingTime := -1;
    end;
    Pull;
    if FPlaying and FLoaded then begin
      Time := GetCurrentTime;
      Total := GetDuration;
      if (Total > 0) and (Time >= Total - 0.05) and
        (TCocoaFloat(CocoaSend)(FPlayer, CocoaSelector('rate')) = 0) then begin
        if FLoop then begin
          Seek(0);
          TCocoaSetFloat(CocoaSend)(FPlayer, CocoaSelector('setRate:'), FRate);
        end else begin
          FAtEnd := True;
          FPlaying := False;
          Include(Result, meEnded);
          Include(Result, meTimeUpdate);
        end;
      end else if Abs(Time - FLastReported) >= 0.25 then begin
        FLastReported := Time;
        Include(Result, meTimeUpdate);
      end;
    end;
  finally
    objc_autoreleasePoolPop(Pool);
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
  Origin: PByte;
  Stride: PtrUInt;
  Row: Integer;
begin
  Result := False;
  if (FBuffer = nil) or (AWidth <> FWidth) or (AHeight <> FHeight) then
    exit;
  if CVPixelBufferLockBaseAddress(FBuffer, 1) <> 0 then
    exit;
  Origin := CVPixelBufferGetBaseAddress(FBuffer);
  Stride := CVPixelBufferGetBytesPerRow(FBuffer);
  if Origin <> nil then begin
    for Row := 0 to AHeight - 1 do
      Move(Origin[PtrUInt(Row) * Stride], APixels[Row * AStride], AWidth * 4);
    Result := True;
  end;
  CVPixelBufferUnlockBaseAddress(FBuffer, 1);
end;

function TTopazMediaPlayer.GetCurrentTime: Double;
begin
  if FPlayer = nil then
    exit(0);
  if FPendingTime >= 0 then
    exit(FPendingTime);
  if FAtEnd then
    exit(GetDuration);
  Result := CMTimeGetSeconds(CocoaItemTime(FItem));
  if IsNan(Result) then
    Result := 0;
end;

function TTopazMediaPlayer.GetDuration: Double;
begin
  if FPlayer = nil then
    exit(0);
  Result := CMTimeGetSeconds(TCocoaGetTime(CocoaSendStruct)(FItem, CocoaSelector('duration')));
  if IsNan(Result) or IsInfinite(Result) then
    Result := 0;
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
  if (Result = 0) and (FItem <> nil) then
    Result := Round(TCocoaGetSize(CocoaSend)(FItem, CocoaSelector('presentationSize')).Width);
end;

function TTopazMediaPlayer.GetVideoHeight: Integer;
begin
  Result := FHeight;
  if (Result = 0) and (FItem <> nil) then
    Result := Round(TCocoaGetSize(CocoaSend)(FItem, CocoaSelector('presentationSize')).Height);
end;

procedure TTopazMediaPlayer.SetCurrentTime(AValue: Double);
begin
  RequirePlayer;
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
  if FPlayer <> nil then
    TCocoaSetFloat(CocoaSend)(FPlayer, CocoaSelector('setVolume:'), FVolume);
end;

procedure TTopazMediaPlayer.SetMuted(AValue: Boolean);
begin
  FMuted := AValue;
  if FPlayer <> nil then
    TCocoaSetBool(CocoaSend)(FPlayer, CocoaSelector('setMuted:'), AValue);
end;

procedure TTopazMediaPlayer.SetLoop(AValue: Boolean);
begin
  FLoop := AValue;
end;

procedure TTopazMediaPlayer.SetRate(AValue: Double);
begin
  if AValue < 0.25 then
    AValue := 0.25
  else if AValue > 4 then
    AValue := 4;
  FRate := AValue;
  if (FPlayer <> nil) and FPlaying then
    TCocoaSetFloat(CocoaSend)(FPlayer, CocoaSelector('setRate:'), FRate);
end;
