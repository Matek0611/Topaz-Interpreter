unit Topaz.SystemLog;

{$mode objfpc}{$H+}

interface

var
  TopazSystemLogSink: procedure(const ALevel, AMessage: UnicodeString) = nil;

procedure TopazSystemLogStart(AAlways: Boolean);
procedure TopazSystemLogRaw(const ALine: UnicodeString);

implementation

{$ifdef Unix}
uses
  Classes, SysUtils, BaseUnix, termio;

type
  TTopazSystemLogReader = class(TThread)
  private
    FInput: cint;
    FPartial: RawByteString;
    FLevels, FMessages: TStringList;
    FLock: TRTLCriticalSection;
    procedure Take(const AData: RawByteString);
    procedure Line(const ALine: RawByteString);
  protected
    procedure Execute; override;
  public
    constructor Create(AInput: cint);
    destructor Destroy; override;
    procedure Deliver;
  end;

var
  Reader: TTopazSystemLogReader = nil;
  Original: cint = -1;

procedure WriteBytes(const AData: RawByteString);
var
  Handle: cint;
  Done, Written: SizeInt;
begin
  Handle := Original;
  if Handle < 0 then
    Handle := 2;
  Done := 0;
  while Done < Length(AData) do begin
    Written := FpWrite(Handle, AData[Done + 1], Length(AData) - Done);
    if Written <= 0 then
      exit;
    Inc(Done, Written);
  end;
end;

procedure TopazSystemLogRaw(const ALine: UnicodeString);
begin
  WriteBytes(UTF8Encode(ALine) + LineEnding);
end;

function SystemMessage(const ALine: RawByteString; out ALevel, AMessage: RawByteString): Boolean;
var
  At: SizeInt;
  Lower: RawByteString;
begin
  Result := False;
  AMessage := '';
  ALevel := 'Warn';
  if (Length(ALine) > 30) and (ALine[5] = '-') and (ALine[8] = '-') and (ALine[11] = ' ') and
    (ALine[14] = ':') and (ALine[20] = '.') and (ALine[1] in ['0'..'9']) then begin
    At := Pos(RawByteString('] '), ALine);
    if (At = 0) or (Pos(RawByteString('['), ALine) > At) then
      exit;
    AMessage := Copy(ALine, At + 2, MaxInt);
  end else if (Pos(RawByteString('-WARNING **'), ALine) > 0) or (Pos(RawByteString('-CRITICAL **'), ALine) > 0) then
    AMessage := ALine
  else
    exit;
  Lower := LowerCase(AMessage);
  if (Pos(RawByteString('error'), Lower) > 0) or (Pos(RawByteString('critical'), Lower) > 0) then
    ALevel := 'Error';
  Result := True;
end;

constructor TTopazSystemLogReader.Create(AInput: cint);
begin
  FInput := AInput;
  FLevels := TStringList.Create;
  FMessages := TStringList.Create;
  InitCriticalSection(FLock);
  inherited Create(False);
end;

destructor TTopazSystemLogReader.Destroy;
begin
  inherited Destroy;
  DoneCriticalSection(FLock);
  FLevels.Free;
  FMessages.Free;
end;

procedure TTopazSystemLogReader.Line(const ALine: RawByteString);
var
  Level, Message: RawByteString;
begin
  if not SystemMessage(ALine, Level, Message) then begin
    WriteBytes(ALine + #10);
    exit;
  end;
  EnterCriticalSection(FLock);
  try
    FLevels.Add(Level);
    FMessages.Add(Message);
  finally
    LeaveCriticalSection(FLock);
  end;
  TThread.Queue(nil, @Deliver);
end;

procedure TTopazSystemLogReader.Take(const AData: RawByteString);
var
  At: SizeInt;
  Head: RawByteString;
begin
  FPartial := FPartial + AData;
  repeat
    At := Pos(RawByteString(#10), FPartial);
    if At = 0 then
      break;
    Head := Copy(FPartial, 1, At - 1);
    Delete(FPartial, 1, At);
    Line(Head);
  until False;
  if (FPartial <> '') and not (FPartial[1] in ['0'..'9', '(']) then begin
    WriteBytes(FPartial);
    FPartial := '';
  end;
end;

procedure TTopazSystemLogReader.Execute;
var
  Ready: TFDSet;
  Buffer: array[0..4095] of Byte;
  Count: TSSize;
  Chunk: RawByteString;
begin
  repeat
    fpFD_ZERO(Ready);
    fpFD_SET(FInput, Ready);
    if fpSelect(FInput + 1, @Ready, nil, nil, 50) > 0 then begin
      Count := FpRead(FInput, Buffer, SizeOf(Buffer));
      if Count <= 0 then
        break;
      SetString(Chunk, PAnsiChar(@Buffer[0]), Count);
      Take(Chunk);
    end else if Terminated then
      break;
  until False;
  if FPartial <> '' then begin
    WriteBytes(FPartial);
    FPartial := '';
  end;
end;

procedure TTopazSystemLogReader.Deliver;
var
  Level, Message: RawByteString;
begin
  repeat
    EnterCriticalSection(FLock);
    try
      if FMessages.Count = 0 then
        exit;
      Level := FLevels[0];
      Message := FMessages[0];
      FLevels.Delete(0);
      FMessages.Delete(0);
    finally
      LeaveCriticalSection(FLock);
    end;
    try
      if Assigned(TopazSystemLogSink) then
        TopazSystemLogSink(UTF8Decode(Level), UTF8Decode(Message))
      else
        WriteBytes(Level + ' system: ' + Message + #10);
    except
      on Exception do
        WriteBytes(Level + ' system: ' + Message + #10);
    end;
  until False;
end;

procedure TopazSystemLogStart(AAlways: Boolean);
var
  Ends: TFilDes;
  Input, Output: cint;
begin
  if Assigned(Reader) then
    exit;
  if not AAlways and (IsATTY(2) <> 1) then
    exit;
  if FpPipe(Ends) <> 0 then
    exit;
  Input := Ends[0];
  Output := Ends[1];
  Original := FpDup(2);
  if (Original < 0) or (FpDup2(Output, 2) < 0) then begin
    FpClose(Input);
    FpClose(Output);
    Original := -1;
    exit;
  end;
  FpFcntl(Input, F_SETFD, 1);
  FpFcntl(Original, F_SETFD, 1);
  FpClose(Output);
  Reader := TTopazSystemLogReader.Create(Input);
end;

procedure Stop;
begin
  if not Assigned(Reader) then
    exit;
  FpDup2(Original, 2);
  Reader.Terminate;
  Reader.WaitFor;
  TopazSystemLogSink := nil;
  Reader.Deliver;
  TThread.RemoveQueuedEvents(Reader, @Reader.Deliver);
  FpClose(Reader.FInput);
  FreeAndNil(Reader);
  FpClose(Original);
  Original := -1;
end;

finalization
  Stop;
{$else}
procedure TopazSystemLogStart(AAlways: Boolean);
begin
end;

procedure TopazSystemLogRaw(const ALine: UnicodeString);
begin
  {$I-}
  WriteLn(StdErr, UTF8Encode(ALine));
  {$I+}
end;
{$endif}

end.
