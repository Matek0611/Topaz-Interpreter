{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz HTTP/1.1 client and server over plain sockets and Topaz.TLS
}

unit Topaz.HTTP;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, sockets, syncobjs, Topaz.TLS, Topaz.ErrorMessages;

type
  EHttpError = class(Exception);

  THttpRequestInfo = record
    Id: Integer;
    Method: String;
    Target: String;
    Path: String;
    Query: String;
    Version: String;
    Headers: TStringList;
    Body: RawByteString;
    Secure: Boolean;
  end;

  THttpResponseInfo = record
    Status: Integer;
    Headers: TStringList;
    Body: RawByteString;
  end;

  THttpHandler = procedure(var ARequest: THttpRequestInfo;
    var AResponse: THttpResponseInfo) of object;

  THttpClientResult = record
    Status: Integer;
    Reason: String;
    Version: String;
    Headers: TStringList;
    Body: RawByteString;
    FinalUrl: String;
  end;

  THttpServer = class(TThread)
  private
    FPort: Word;
    FListener: TSocket;
    FHandler: THttpHandler;
    FCredentials: TTopazTlsCredentials;
    FStopping: Boolean;
    FReady: syncobjs.TEvent;
    FFailure: String;
    FCounter: Integer;
    FLock: syncobjs.TCriticalSection;
    FConnections: Integer;
    FActive: array of TSocket;
  protected
    procedure Execute; override;
  public
    constructor Create(APort: Word; AHandler: THttpHandler;
      ACredentials: TTopazTlsCredentials);
    destructor Destroy; override;
    procedure ConnectionDone;
    procedure RegisterSocket(ASocket: TSocket);
    procedure UnregisterSocket(ASocket: TSocket);
    procedure Shutdown;
    function WaitReady(ATimeoutMs: Integer): Boolean;
    property Failure: String read FFailure;
    property Port: Word read FPort;
  end;

function HttpRequest(const AMethod, AUrl: String; AHeaders: TStrings;
  const ABody: RawByteString; ATimeoutMs, AMaxRedirects: Integer): THttpClientResult;
function HttpHeaderValue(AHeaders: TStrings; const AName: String): String;
function HttpUrlDecode(const AText: String; APlusIsSpace: Boolean = False): String;
function HttpUrlEncode(const AText: String): String;
function HttpReason(AStatus: Integer): String;
function HttpDate(const AValue: TDateTime): String;

var
  HttpVerifyCertificates: Boolean = True;

implementation

uses
  {$ifdef Windows}
  Windows, zbase, zinflate;
  {$else}
  BaseUnix, netdb, zbase, zinflate;
  {$endif}

{$ifdef Windows}
type
  THostEntryRecord = record
    Name: PAnsiChar;
    Aliases: PPAnsiChar;
    AddrType: SmallInt;
    Length: SmallInt;
    AddrList: PPAnsiChar;
  end;
  PHostEntry = ^THostEntryRecord;

function gethostbyname(AName: PAnsiChar): PHostEntry; stdcall; external 'ws2_32.dll' name 'gethostbyname';
{$endif}

const
  MaxLineLength = 16384;
  MaxHeaderLines = 200;
  MaxBodyBytes = 256 * 1024 * 1024;
  DayNames: array[0..6] of String = ('Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat');
  MonthNames: array[1..12] of String = ('Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec');

type
  TConn = class
  private
    FSocket: TSocket;
    FTls: TTopazTlsSession;
    FBuffer: array[0..8191] of Byte;
    FPos, FLen: Integer;
    function Fill: Boolean;
  public
    constructor Create(ASocket: TSocket);
    destructor Destroy; override;
    function ReadLine(out ALine: String): Boolean;
    function ReadExact(ACount: Int64): RawByteString;
    function ReadToEnd(AMax: Int64): RawByteString;
    procedure WriteAll(const AData: RawByteString);
    procedure Detach;
    property Tls: TTopazTlsSession read FTls write FTls;
  end;

constructor TConn.Create(ASocket: TSocket);
begin
  inherited Create;
  FSocket := ASocket;
  FPos := 0;
  FLen := 0;
end;

destructor TConn.Destroy;
begin
  FTls.Free;
  if FSocket <> TSocket(-1) then
    CloseSocket(FSocket);
  inherited Destroy;
end;

procedure TConn.Detach;
begin
  FSocket := TSocket(-1);
end;

function TConn.Fill: Boolean;
var
  Got: Integer;
begin
  FPos := 0;
  FLen := 0;
  if FTls <> nil then
    Got := FTls.Read(FBuffer[0], SizeOf(FBuffer))
  else
    Got := fprecv(FSocket, @FBuffer[0], SizeOf(FBuffer), 0);
  if Got < 0 then
    raise EHttpError.Create(TopazMessage(tmConnectionErrorOrTimeoutWhileReading));
  if Got = 0 then
    exit(False);
  FLen := Got;
  Result := True;
end;

function TConn.ReadLine(out ALine: String): Boolean;
var
  Ch: Byte;
  Count: Integer;
begin
  ALine := '';
  Count := 0;
  Result := False;
  while True do begin
    if FPos >= FLen then
      if not Fill then
        exit(Count > 0);
    Ch := FBuffer[FPos];
    Inc(FPos);
    Result := True;
    if Ch = 10 then begin
      if (Length(ALine) > 0) and (ALine[Length(ALine)] = #13) then
        SetLength(ALine, Length(ALine) - 1);
      exit(True);
    end;
    Inc(Count);
    if Count > MaxLineLength then
      raise EHttpError.Create(TopazMessage(tmHeaderLineTooLong));
    ALine := ALine + Char(Ch);
  end;
end;

function TConn.ReadExact(ACount: Int64): RawByteString;
var
  Done, Chunk: Int64;
begin
  if ACount < 0 then
    raise EHttpError.Create(TopazMessage(tmInvalidLength));
  SetLength(Result, ACount);
  Done := 0;
  while Done < ACount do begin
    if FPos >= FLen then
      if not Fill then
        raise EHttpError.Create(TopazMessage(tmConnectionClosedBeforeTheBodyWasComplete));
    Chunk := FLen - FPos;
    if Chunk > ACount - Done then
      Chunk := ACount - Done;
    Move(FBuffer[FPos], Result[Done + 1], Chunk);
    Inc(FPos, Chunk);
    Inc(Done, Chunk);
  end;
end;

function TConn.ReadToEnd(AMax: Int64): RawByteString;
var
  Chunk: Integer;
  Old: SizeInt;
begin
  Result := '';
  while True do begin
    if FPos >= FLen then
      if not Fill then
        exit;
    Chunk := FLen - FPos;
    Old := Length(Result);
    if Old + Chunk > AMax then
      raise EHttpError.Create(TopazMessage(tmResponseBodyTooLarge));
    SetLength(Result, Old + Chunk);
    Move(FBuffer[FPos], Result[Old + 1], Chunk);
    FPos := FLen;
  end;
end;

procedure TConn.WriteAll(const AData: RawByteString);
var
  Sent, Got: SizeInt;
begin
  if AData = '' then
    exit;
  if FTls <> nil then begin
    FTls.Write(AData[1], Length(AData));
    exit;
  end;
  Sent := 0;
  while Sent < Length(AData) do begin
    Got := fpsend(FSocket, @AData[Sent + 1], Length(AData) - Sent, 0);
    if Got <= 0 then
      raise EHttpError.Create(TopazMessage(tmConnectionErrorWhileWriting));
    Inc(Sent, Got);
  end;
end;

procedure SetSocketTimeouts(ASocket: TSocket; AMs: Integer);
{$ifdef Windows}
var
  Value: DWORD;
begin
  Value := AMs;
  fpsetsockopt(ASocket, SOL_SOCKET, SO_RCVTIMEO, @Value, SizeOf(Value));
  fpsetsockopt(ASocket, SOL_SOCKET, SO_SNDTIMEO, @Value, SizeOf(Value));
end;
{$else}
var
  Value: timeval;
begin
  Value.tv_sec := AMs div 1000;
  Value.tv_usec := (AMs mod 1000) * 1000;
  fpsetsockopt(ASocket, SOL_SOCKET, SO_RCVTIMEO, @Value, SizeOf(Value));
  fpsetsockopt(ASocket, SOL_SOCKET, SO_SNDTIMEO, @Value, SizeOf(Value));
end;
{$endif}

function HttpHeaderValue(AHeaders: TStrings; const AName: String): String;
var
  I, P: Integer;
  Line: String;
begin
  Result := '';
  if AHeaders = nil then
    exit;
  for I := 0 to AHeaders.Count - 1 do begin
    Line := AHeaders[I];
    P := Pos(':', Line);
    if (P > 1) and SameText(Trim(System.Copy(Line, 1, P - 1)), AName) then
      exit(Trim(System.Copy(Line, P + 1, MaxInt)));
  end;
end;

function HasHeader(AHeaders: TStrings; const AName: String): Boolean;
var
  I, P: Integer;
  Line: String;
begin
  Result := False;
  if AHeaders = nil then
    exit;
  for I := 0 to AHeaders.Count - 1 do begin
    Line := AHeaders[I];
    P := Pos(':', Line);
    if (P > 1) and SameText(Trim(System.Copy(Line, 1, P - 1)), AName) then
      exit(True);
  end;
end;

procedure RemoveHeader(AHeaders: TStrings; const AName: String);
var
  I, P: Integer;
begin
  for I := AHeaders.Count - 1 downto 0 do begin
    P := Pos(':', AHeaders[I]);
    if (P > 1) and SameText(Trim(System.Copy(AHeaders[I], 1, P - 1)), AName) then
      AHeaders.Delete(I);
  end;
end;

function HttpUrlDecode(const AText: String; APlusIsSpace: Boolean): String;
var
  I: Integer;
  Code: Integer;
begin
  Result := '';
  I := 1;
  while I <= Length(AText) do begin
    if (AText[I] = '%') and (I + 2 <= Length(AText)) and
      TryStrToInt('$' + System.Copy(AText, I + 1, 2), Code) then begin
      Result := Result + Char(Code);
      Inc(I, 3);
    end else if APlusIsSpace and (AText[I] = '+') then begin
      Result := Result + ' ';
      Inc(I);
    end else begin
      Result := Result + AText[I];
      Inc(I);
    end;
  end;
end;

function HttpUrlEncode(const AText: String): String;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(AText) do
    if AText[I] in ['A'..'Z', 'a'..'z', '0'..'9', '-', '_', '.', '~'] then
      Result := Result + AText[I]
    else
      Result := Result + '%' + IntToHex(Ord(AText[I]), 2);
end;

function HttpReason(AStatus: Integer): String;
begin
  case AStatus of
    100: Result := 'Continue';
    101: Result := 'Switching Protocols';
    200: Result := 'OK';
    201: Result := 'Created';
    202: Result := 'Accepted';
    203: Result := 'Non-Authoritative Information';
    204: Result := 'No Content';
    205: Result := 'Reset Content';
    206: Result := 'Partial Content';
    300: Result := 'Multiple Choices';
    301: Result := 'Moved Permanently';
    302: Result := 'Found';
    303: Result := 'See Other';
    304: Result := 'Not Modified';
    307: Result := 'Temporary Redirect';
    308: Result := 'Permanent Redirect';
    400: Result := 'Bad Request';
    401: Result := 'Unauthorized';
    403: Result := 'Forbidden';
    404: Result := 'Not Found';
    405: Result := 'Method Not Allowed';
    406: Result := 'Not Acceptable';
    408: Result := 'Request Timeout';
    409: Result := 'Conflict';
    410: Result := 'Gone';
    411: Result := 'Length Required';
    412: Result := 'Precondition Failed';
    413: Result := 'Payload Too Large';
    414: Result := 'URI Too Long';
    415: Result := 'Unsupported Media Type';
    416: Result := 'Range Not Satisfiable';
    417: Result := 'Expectation Failed';
    418: Result := 'I''m a teapot';
    422: Result := 'Unprocessable Entity';
    429: Result := 'Too Many Requests';
    431: Result := 'Request Header Fields Too Large';
    500: Result := 'Internal Server Error';
    501: Result := 'Not Implemented';
    502: Result := 'Bad Gateway';
    503: Result := 'Service Unavailable';
    504: Result := 'Gateway Timeout';
    505: Result := 'HTTP Version Not Supported';
  else
    Result := 'Status';
  end;
end;

function HttpDate(const AValue: TDateTime): String;
var
  Y, M, D, H, N, S, MS: Word;
begin
  DecodeDate(AValue, Y, M, D);
  DecodeTime(AValue, H, N, S, MS);
  Result := Format('%s, %.2d %s %.4d %.2d:%.2d:%.2d GMT',
    [DayNames[DayOfWeek(AValue) - 1], D, MonthNames[M], Y, H, N, S]);
end;

function UtcNow: TDateTime;
{$ifdef Windows}
var
  St: TSystemTime;
begin
  GetSystemTime(St);
  Result := SystemTimeToDateTime(St);
end;
{$else}
begin
  Result := Now - (GetLocalTimeOffset / 1440);
end;
{$endif}

function ParseHeaderBlock(AConn: TConn; AHeaders: TStringList): Boolean;
var
  Line: String;
  Count: Integer;
begin
  Count := 0;
  Result := False;
  while True do begin
    if not AConn.ReadLine(Line) then
      exit(False);
    if Line = '' then
      exit(True);
    Inc(Count);
    if Count > MaxHeaderLines then
      raise EHttpError.Create(TopazMessage(tmTooManyHeaderLines));
    if (Line[1] in [' ', #9]) and (AHeaders.Count > 0) then
      AHeaders[AHeaders.Count - 1] := AHeaders[AHeaders.Count - 1] + ' ' + Trim(Line)
    else if Pos(':', Line) > 1 then
      AHeaders.Add(Trim(System.Copy(Line, 1, Pos(':', Line) - 1)) + ': ' + Trim(System.Copy(Line, Pos(':', Line) + 1, MaxInt)));
  end;
end;

function ReadChunked(AConn: TConn; AHeaders: TStringList; AMax: Int64): RawByteString;
var
  Line, SizeText: String;
  Size: Int64;
  P: Integer;
begin
  Result := '';
  while True do begin
    if not AConn.ReadLine(Line) then
      raise EHttpError.Create(TopazMessage(tmConnectionClosedInsideAChunkedBody));
    P := Pos(';', Line);
    if P > 0 then
      SizeText := Trim(System.Copy(Line, 1, P - 1))
    else
      SizeText := Trim(Line);
    if not TryStrToInt64('$' + SizeText, Size) or (Size < 0) then
      raise EHttpError.Create(TopazMessage(tmInvalidChunkSize));
    if Size = 0 then begin
      while AConn.ReadLine(Line) and (Line <> '') do
        if (AHeaders <> nil) and (Pos(':', Line) > 1) then
          AHeaders.Add(Trim(System.Copy(Line, 1, Pos(':', Line) - 1)) + ': ' + Trim(System.Copy(Line, Pos(':', Line) + 1, MaxInt)));
      exit;
    end;
    if Length(Result) + Size > AMax then
      raise EHttpError.Create(TopazMessage(tmBodyTooLarge));
    Result := Result + AConn.ReadExact(Size);
    if not AConn.ReadLine(Line) then
      raise EHttpError.Create(TopazMessage(tmConnectionClosedInsideAChunkedBody));
  end;
end;

function RawInflate(const AData: RawByteString; AOffset: SizeInt; AWindowBits: Integer;
  out AOutput: RawByteString): Boolean;
var
  Strm: z_stream;
  Buffer: array[0..16383] of Byte;
  Code: Integer;
  Produced: SizeInt;
begin
  Result := False;
  AOutput := '';
  FillChar(Strm, SizeOf(Strm), 0);
  if inflateInit2_(Strm, AWindowBits, ZLIB_VERSION, SizeOf(Strm)) <> Z_OK then
    exit;
  try
    Strm.next_in := PByte(@AData[AOffset + 1]);
    Strm.avail_in := Length(AData) - AOffset;
    repeat
      Strm.next_out := @Buffer[0];
      Strm.avail_out := SizeOf(Buffer);
      Code := inflate(Strm, Z_NO_FLUSH);
      if (Code <> Z_OK) and (Code <> Z_STREAM_END) then
        exit;
      Produced := SizeOf(Buffer) - Strm.avail_out;
      if Produced > 0 then begin
        SetLength(AOutput, Length(AOutput) + Produced);
        Move(Buffer[0], AOutput[Length(AOutput) - Produced + 1], Produced);
      end;
      if Length(AOutput) > MaxBodyBytes then
        exit;
    until Code = Z_STREAM_END;
    Result := True;
  finally
    inflateEnd(Strm);
  end;
end;

function DecodeContent(const AEncoding: String; const AData: RawByteString): RawByteString;
var
  Enc: String;
  Pos0, Flags: Integer;
  Extra: Integer;
  Output: RawByteString;
begin
  Enc := LowerCase(Trim(AEncoding));
  if (Enc = '') or (Enc = 'identity') then
    exit(AData);
  if (Enc = 'gzip') or (Enc = 'x-gzip') then begin
    if (Length(AData) < 18) or (AData[1] <> #$1F) or (AData[2] <> #$8B) then
      raise EHttpError.Create(TopazMessage(tmInvalidGzipBody));
    Flags := Ord(AData[4]);
    Pos0 := 10;
    if (Flags and 4) <> 0 then begin
      Extra := Ord(AData[Pos0 + 1]) or (Ord(AData[Pos0 + 2]) shl 8);
      Inc(Pos0, 2 + Extra);
    end;
    if (Flags and 8) <> 0 then begin
      while (Pos0 < Length(AData)) and (AData[Pos0 + 1] <> #0) do Inc(Pos0);
      Inc(Pos0);
    end;
    if (Flags and 16) <> 0 then begin
      while (Pos0 < Length(AData)) and (AData[Pos0 + 1] <> #0) do Inc(Pos0);
      Inc(Pos0);
    end;
    if (Flags and 2) <> 0 then
      Inc(Pos0, 2);
    if not RawInflate(AData, Pos0, -15, Output) then
      raise EHttpError.Create(TopazMessage(tmCannotDecompressTheGzipBody));
    exit(Output);
  end;
  if Enc = 'deflate' then begin
    if RawInflate(AData, 0, 15, Output) then
      exit(Output);
    if RawInflate(AData, 0, -15, Output) then
      exit(Output);
    raise EHttpError.Create(TopazMessage(tmCannotDecompressTheDeflateBody));
  end;
  Result := AData;
end;

type
  TUrlParts = record
    Scheme, Host, UserInfo, Path: String;
    Port: Integer;
    Secure: Boolean;
  end;

function ParseUrl(const AUrl: String): TUrlParts;
var
  Rest, Authority, HostPort: String;
  P: Integer;
begin
  Result.Scheme := '';
  Rest := Trim(AUrl);
  P := Pos('://', Rest);
  if P < 2 then
    raise EHttpError.Create(TopazMessage(tmInvalidURL, [AUrl]));
  Result.Scheme := LowerCase(System.Copy(Rest, 1, P - 1));
  Rest := System.Copy(Rest, P + 3, MaxInt);
  P := Pos('#', Rest);
  if P > 0 then
    Rest := System.Copy(Rest, 1, P - 1);
  P := 1;
  while (P <= Length(Rest)) and not (Rest[P] in ['/', '?']) do Inc(P);
  Authority := System.Copy(Rest, 1, P - 1);
  Result.Path := System.Copy(Rest, P, MaxInt);
  if (Result.Path = '') or (Result.Path[1] = '?') then
    Result.Path := '/' + Result.Path;
  if Result.Scheme = 'https' then begin
    Result.Secure := True;
    Result.Port := 443;
  end else if Result.Scheme = 'http' then begin
    Result.Secure := False;
    Result.Port := 80;
  end else
    raise EHttpError.Create(TopazMessage(tmUnsupportedURLScheme, [Result.Scheme]));
  P := LastDelimiter('@', Authority);
  if P > 0 then begin
    Result.UserInfo := HttpUrlDecode(System.Copy(Authority, 1, P - 1));
    Authority := System.Copy(Authority, P + 1, MaxInt);
  end else
    Result.UserInfo := '';
  HostPort := Authority;
  if (HostPort <> '') and (HostPort[1] = '[') then begin
    P := Pos(']', HostPort);
    if P = 0 then
      raise EHttpError.Create(TopazMessage(tmInvalidURLHost));
    Result.Host := System.Copy(HostPort, 2, P - 2);
    HostPort := System.Copy(HostPort, P + 1, MaxInt);
    if (HostPort <> '') and (HostPort[1] = ':') then
      Result.Port := StrToIntDef(System.Copy(HostPort, 2, MaxInt), Result.Port);
  end else begin
    P := Pos(':', HostPort);
    if P > 0 then begin
      Result.Host := System.Copy(HostPort, 1, P - 1);
      Result.Port := StrToIntDef(System.Copy(HostPort, P + 1, MaxInt), Result.Port);
    end else
      Result.Host := HostPort;
  end;
  if Result.Host = '' then
    raise EHttpError.Create(TopazMessage(tmTheURLHasNoHost));
end;

function ResolveIPv4(const AHost: String): LongWord;
var
  Parts: TStringArray;
  I, Part: Integer;
  Numeric: Boolean;
  {$ifdef Windows}
  Entry: PHostEntry;
  {$else}
  Entry: THostEntry;
  {$endif}
begin
  Numeric := True;
  Parts := AHost.Split('.');
  if Length(Parts) <> 4 then
    Numeric := False
  else
    for I := 0 to 3 do
      if not TryStrToInt(Parts[I], Part) or (Part < 0) or (Part > 255) then
        Numeric := False;
  if Numeric then begin
    Result := 0;
    for I := 0 to 3 do
      Result := (Result shl 8) or LongWord(StrToInt(Parts[I]));
    exit(HToNL(Result));
  end;
  if SameText(AHost, 'localhost') then
    exit(HToNL($7F000001));
  {$ifdef Windows}
  Entry := gethostbyname(PAnsiChar(AnsiString(AHost)));
  if (Entry = nil) or (Entry^.AddrList = nil) or (Entry^.AddrList^ = nil) then
    raise EHttpError.Create(TopazMessage(tmCannotResolveHost, [AHost]));
  Result := PLongWord(Entry^.AddrList^)^;
  {$else}
  if not GetHostByName(AHost, Entry) then
    raise EHttpError.Create(TopazMessage(tmCannotResolveHost, [AHost]));
  Result := Entry.Addr.s_addr;
  {$endif}
end;

function ConnectTo(const AHost: String; APort: Integer; ATimeoutMs: Integer): TSocket;
var
  Addr: TInetSockAddr;
  Flag: Integer;
begin
  Result := fpsocket(AF_INET, SOCK_STREAM, 0);
  if Result = TSocket(-1) then
    raise EHttpError.Create(TopazMessage(tmCannotCreateASocket));
  try
    SetSocketTimeouts(Result, ATimeoutMs);
    FillChar(Addr, SizeOf(Addr), 0);
    Addr.sin_family := AF_INET;
    Addr.sin_port := htons(Word(APort));
    Addr.sin_addr.s_addr := ResolveIPv4(AHost);
    if fpconnect(Result, @Addr, SizeOf(Addr)) <> 0 then
      raise EHttpError.Create(TopazMessage(tmCannotConnectTo, [AHost, IntToStr(APort)]));
    Flag := 1;
    fpsetsockopt(Result, IPPROTO_TCP, TCP_NODELAY, @Flag, SizeOf(Flag));
  except
    CloseSocket(Result);
    raise;
  end;
end;

function Base64Encode(const AText: RawByteString): String;
const
  Table = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
var
  I, N: Integer;
  B: Cardinal;
begin
  Result := '';
  I := 1;
  while I <= Length(AText) do begin
    N := Length(AText) - I + 1;
    if N > 3 then
      N := 3;
    B := Ord(AText[I]) shl 16;
    if N > 1 then B := B or (Ord(AText[I + 1]) shl 8);
    if N > 2 then B := B or Ord(AText[I + 2]);
    Result := Result + Table[((B shr 18) and 63) + 1] + Table[((B shr 12) and 63) + 1];
    if N > 1 then Result := Result + Table[((B shr 6) and 63) + 1] else Result := Result + '=';
    if N > 2 then Result := Result + Table[(B and 63) + 1] else Result := Result + '=';
    Inc(I, 3);
  end;
end;

function ResolveLocation(const ABase: TUrlParts; const ALocation: String): String;
var
  Origin, BasePath, Dir: String;
  P: Integer;
begin
  if (Pos('://', ALocation) > 0) and (Pos('://', ALocation) < 8) then
    exit(ALocation);
  Origin := ABase.Scheme + '://' + ABase.Host;
  if ((ABase.Scheme = 'http') and (ABase.Port <> 80)) or ((ABase.Scheme = 'https') and (ABase.Port <> 443)) then
    Origin := Origin + ':' + IntToStr(ABase.Port);
  if System.Copy(ALocation, 1, 2) = '//' then
    exit(ABase.Scheme + ':' + ALocation);
  if (ALocation <> '') and (ALocation[1] = '/') then
    exit(Origin + ALocation);
  BasePath := ABase.Path;
  P := Pos('?', BasePath);
  if P > 0 then
    BasePath := System.Copy(BasePath, 1, P - 1);
  P := LastDelimiter('/', BasePath);
  Dir := System.Copy(BasePath, 1, P);
  Result := Origin + Dir + ALocation;
end;

function HttpRequest(const AMethod, AUrl: String; AHeaders: TStrings;
  const ABody: RawByteString; ATimeoutMs, AMaxRedirects: Integer): THttpClientResult;
var
  Url: String;
  Method: String;
  Body: RawByteString;
  Headers: TStringList;
  Redirects: Integer;
  Parts, NextParts: TUrlParts;
  Conn: TConn;
  Sock: TSocket;
  Request, StatusLine, Location, Encoding, Te: String;
  I, P: Integer;
  RespHeaders: TStringList;
  Code: Integer;
  RawBody: RawByteString;
  NoBody, Redirect: Boolean;
  Length0: Int64;
  HostHeader: String;
begin
  Url := AUrl;
  Method := UpperCase(Trim(AMethod));
  if Method = '' then
    Method := 'GET';
  Body := ABody;
  Headers := TStringList.Create;
  try
    if AHeaders <> nil then
      Headers.AddStrings(AHeaders);
    Redirects := 0;
    Result.Headers := nil;
    while True do begin
      Parts := ParseUrl(Url);
      Sock := ConnectTo(Parts.Host, Parts.Port, ATimeoutMs);
      Conn := TConn.Create(Sock);
      RespHeaders := TStringList.Create;
      try
        if Parts.Secure then
          Conn.Tls := TlsClientSession(Sock, Parts.Host, HttpVerifyCertificates);
        HostHeader := Parts.Host;
        if Pos(':', HostHeader) > 0 then
          HostHeader := '[' + HostHeader + ']';
        if ((Parts.Secure) and (Parts.Port <> 443)) or ((not Parts.Secure) and (Parts.Port <> 80)) then
          HostHeader := HostHeader + ':' + IntToStr(Parts.Port);
        Request := Method + ' ' + Parts.Path + ' HTTP/1.1'#13#10;
        if not HasHeader(Headers, 'Host') then
          Request := Request + 'Host: ' + HostHeader + #13#10;
        for I := 0 to Headers.Count - 1 do
          if Pos(':', Headers[I]) > 1 then
            Request := Request + Headers[I] + #13#10;
        if not HasHeader(Headers, 'User-Agent') then
          Request := Request + 'User-Agent: Topaz'#13#10;
        if not HasHeader(Headers, 'Accept') then
          Request := Request + 'Accept: */*'#13#10;
        if not HasHeader(Headers, 'Accept-Encoding') then
          Request := Request + 'Accept-Encoding: gzip, deflate'#13#10;
        if (Parts.UserInfo <> '') and not HasHeader(Headers, 'Authorization') then
          Request := Request + 'Authorization: Basic ' + Base64Encode(Parts.UserInfo) + #13#10;
        if (Body <> '') or (Method = 'POST') or (Method = 'PUT') or (Method = 'PATCH') then
          if not HasHeader(Headers, 'Content-Length') then
            Request := Request + 'Content-Length: ' + IntToStr(Length(Body)) + #13#10;
        Request := Request + 'Connection: close'#13#10#13#10;
        Conn.WriteAll(Request + Body);

        while True do begin
          if not Conn.ReadLine(StatusLine) then
            raise EHttpError.Create(TopazMessage(tmTheServerClosedTheConnectionWithoutA));
          if StatusLine <> '' then
            break;
        end;
        P := Pos(' ', StatusLine);
        if (System.Copy(StatusLine, 1, 5) <> 'HTTP/') or (P = 0) then
          raise EHttpError.Create(
              TopazMessage(tmInvalidHTTPResponse, [System.Copy(StatusLine, 1, 40)]));
        Result.Version := System.Copy(StatusLine, 1, P - 1);
        StatusLine := System.Copy(StatusLine, P + 1, MaxInt);
        P := Pos(' ', StatusLine);
        if P = 0 then begin
          Code := StrToIntDef(StatusLine, -1);
          Result.Reason := '';
        end else begin
          Code := StrToIntDef(System.Copy(StatusLine, 1, P - 1), -1);
          Result.Reason := System.Copy(StatusLine, P + 1, MaxInt);
        end;
        if Code < 100 then
          raise EHttpError.Create(TopazMessage(tmInvalidHTTPStatusLine));
        while (Code >= 100) and (Code < 200) and (Code <> 101) do begin
          RespHeaders.Clear;
          ParseHeaderBlock(Conn, RespHeaders);
          if not Conn.ReadLine(StatusLine) then
            raise EHttpError.Create(
                TopazMessage(tmConnectionClosedAfterAnInformationalResponse));
          P := Pos(' ', StatusLine);
          if P = 0 then
            raise EHttpError.Create(TopazMessage(tmInvalidHTTPStatusLine));
          StatusLine := System.Copy(StatusLine, P + 1, MaxInt);
          P := Pos(' ', StatusLine);
          if P = 0 then Code := StrToIntDef(StatusLine, -1)
          else Code := StrToIntDef(System.Copy(StatusLine, 1, P - 1), -1);
        end;
        RespHeaders.Clear;
        if not ParseHeaderBlock(Conn, RespHeaders) then
          raise EHttpError.Create(TopazMessage(tmTruncatedResponseHeaders));

        NoBody := (Method = 'HEAD') or (Code = 204) or (Code = 304) or (Code = 101);
        RawBody := '';
        if not NoBody then begin
          Te := LowerCase(HttpHeaderValue(RespHeaders, 'Transfer-Encoding'));
          if Pos('chunked', Te) > 0 then
            RawBody := ReadChunked(Conn, RespHeaders, MaxBodyBytes)
          else if HttpHeaderValue(RespHeaders, 'Content-Length') <> '' then begin
            Length0 := StrToInt64Def(HttpHeaderValue(RespHeaders, 'Content-Length'), -1);
            if (Length0 < 0) or (Length0 > MaxBodyBytes) then
              raise EHttpError.Create(TopazMessage(tmInvalidContentLength));
            RawBody := Conn.ReadExact(Length0);
          end else
            RawBody := Conn.ReadToEnd(MaxBodyBytes);
        end;
        Encoding := HttpHeaderValue(RespHeaders, 'Content-Encoding');
        if (Encoding <> '') and not NoBody then
          RawBody := DecodeContent(Encoding, RawBody);

        Redirect := ((Code = 301) or (Code = 302) or (Code = 303) or (Code = 307) or (Code = 308)) and (HttpHeaderValue(RespHeaders, 'Location') <> '');
        if Redirect and (Redirects < AMaxRedirects) then begin
          Location := ResolveLocation(Parts, HttpHeaderValue(RespHeaders, 'Location'));
          NextParts := ParseUrl(Location);
          if (Code = 303) and (Method <> 'HEAD') then begin
            Method := 'GET';
            Body := '';
          end else if ((Code = 301) or (Code = 302)) and (Method = 'POST') then begin
            Method := 'GET';
            Body := '';
          end;
          if Body = '' then begin
            RemoveHeader(Headers, 'Content-Length');
            RemoveHeader(Headers, 'Content-Type');
          end;
          if not SameText(NextParts.Host, Parts.Host) or (NextParts.Port <> Parts.Port) then begin
            RemoveHeader(Headers, 'Authorization');
            RemoveHeader(Headers, 'Cookie');
            RemoveHeader(Headers, 'Host');
          end;
          Url := Location;
          Inc(Redirects);
          continue;
        end;

        Result.Status := Code;
        Result.Headers := RespHeaders;
        RespHeaders := nil;
        Result.Body := RawBody;
        Result.FinalUrl := Url;
        exit;
      finally
        RespHeaders.Free;
        Conn.Free;
      end;
    end;
  finally
    Headers.Free;
  end;
end;

type
  TConnectionThread = class(TThread)
  private
    FServer: THttpServer;
    FSocket: TSocket;
    FHandler: THttpHandler;
    FCredentials: TTopazTlsCredentials;
    FId: Integer;
  protected
    procedure Execute; override;
  public
    constructor Create(AServer: THttpServer; ASocket: TSocket; AHandler: THttpHandler;
      ACredentials: TTopazTlsCredentials; AId: Integer);
  end;

constructor TConnectionThread.Create(AServer: THttpServer; ASocket: TSocket;
  AHandler: THttpHandler; ACredentials: TTopazTlsCredentials; AId: Integer);
begin
  inherited Create(True);
  FreeOnTerminate := True;
  FServer := AServer;
  FSocket := ASocket;
  FHandler := AHandler;
  FCredentials := ACredentials;
  FId := AId;
end;

procedure SendError(AConn: TConn; AStatus: Integer; const AText: String);
var
  Body: String;
begin
  Body := AText;
  try
    AConn.WriteAll('HTTP/1.1 ' + IntToStr(AStatus) + ' ' + HttpReason(AStatus) + #13#10 +
      'Date: ' + HttpDate(UtcNow) + #13#10 + 'Server: Topaz'#13#10 +
      'Content-Type: text/plain; charset=utf-8'#13#10 +
      'Content-Length: ' + IntToStr(Length(Body)) + #13#10 +
      'Connection: close'#13#10#13#10 + Body);
  except
  end;
end;

procedure TConnectionThread.Execute;
var
  Conn: TConn;
  Line, Method, Target, Version, Connection, Te, ExpectHeader: String;
  P: Integer;
  KeepAlive: Boolean;
  Request: THttpRequestInfo;
  Response: THttpResponseInfo;
  Head, ContentLength: Int64;
  Out: String;
  I: Integer;
  HasLength, HasType: Boolean;
  Requests: Integer;
  Name: String;
begin
  Conn := TConn.Create(FSocket);
  FServer.RegisterSocket(FSocket);
  try
    try
      SetSocketTimeouts(FSocket, 30000);
      if FCredentials <> nil then
        Conn.Tls := TlsServerSession(FSocket, FCredentials);
      Requests := 0;
      repeat
        if Requests > 0 then
          SetSocketTimeouts(FSocket, 15000);
        repeat
          if not Conn.ReadLine(Line) then
            exit;
        until Line <> '';
        Inc(Requests);
        SetSocketTimeouts(FSocket, 30000);
        P := Pos(' ', Line);
        if P = 0 then begin
          SendError(Conn, 400, 'Bad request.');
          exit;
        end;
        Method := System.Copy(Line, 1, P - 1);
        Line := System.Copy(Line, P + 1, MaxInt);
        P := LastDelimiter(' ', Line);
        if P = 0 then begin
          SendError(Conn, 400, 'Bad request.');
          exit;
        end;
        Target := System.Copy(Line, 1, P - 1);
        Version := System.Copy(Line, P + 1, MaxInt);
        if (Version <> 'HTTP/1.1') and (Version <> 'HTTP/1.0') then begin
          SendError(Conn, 505, 'HTTP version not supported.');
          exit;
        end;
        if Length(Target) > 8000 then begin
          SendError(Conn, 414, 'URI too long.');
          exit;
        end;
        FillChar(Request, SizeOf(Request), 0);
        FillChar(Response, SizeOf(Response), 0);
        Request.Headers := TStringList.Create;
        Response.Headers := TStringList.Create;
        try
          if not ParseHeaderBlock(Conn, Request.Headers) then begin
            SendError(Conn, 400, 'Bad request.');
            exit;
          end;
          Request.Method := Method;
          Request.Target := Target;
          Request.Version := Version;
          Request.Secure := FCredentials <> nil;
          P := Pos('?', Target);
          if P > 0 then begin
            Request.Path := HttpUrlDecode(System.Copy(Target, 1, P - 1));
            Request.Query := System.Copy(Target, P + 1, MaxInt);
          end else begin
            Request.Path := HttpUrlDecode(Target);
            Request.Query := '';
          end;
          if (Pos('://', Target) > 0) and (Pos('://', Target) < 8) then begin
            Request.Path := HttpUrlDecode(System.Copy(Target, Pos('/', System.Copy(Target, Pos('://', Target) + 3, MaxInt)) + Pos('://', Target) + 2, MaxInt));
            P := Pos('?', Request.Path);
            if P > 0 then begin
              Request.Query := System.Copy(Request.Path, P + 1, MaxInt);
              Request.Path := System.Copy(Request.Path, 1, P - 1);
            end;
          end;
          Request.Id := FId;
          Connection := LowerCase(HttpHeaderValue(Request.Headers, 'Connection'));
          if Version = 'HTTP/1.1' then
            KeepAlive := Pos('close', Connection) = 0
          else
            KeepAlive := Pos('keep-alive', Connection) > 0;
          ExpectHeader := LowerCase(HttpHeaderValue(Request.Headers, 'Expect'));
          if Pos('100-continue', ExpectHeader) > 0 then
            Conn.WriteAll('HTTP/1.1 100 Continue'#13#10#13#10);
          Te := LowerCase(HttpHeaderValue(Request.Headers, 'Transfer-Encoding'));
          if Pos('chunked', Te) > 0 then
            Request.Body := ReadChunked(Conn, Request.Headers, 64 * 1024 * 1024)
          else if HttpHeaderValue(Request.Headers, 'Content-Length') <> '' then begin
            ContentLength := StrToInt64Def(HttpHeaderValue(Request.Headers, 'Content-Length'), -1);
            if ContentLength < 0 then begin
              SendError(Conn, 400, 'Invalid Content-Length.');
              exit;
            end;
            if ContentLength > 64 * 1024 * 1024 then begin
              SendError(Conn, 413, 'Payload too large.');
              exit;
            end;
            Request.Body := Conn.ReadExact(ContentLength);
          end;
          Response.Status := 200;
          try
            FHandler(Request, Response);
          except
            on E: Exception do begin
              Response.Status := 500;
              Response.Headers.Clear;
              Response.Body := 'Internal server error.';
            end;
          end;
          if (Response.Status < 100) or (Response.Status > 999) then
            Response.Status := 500;
          HasLength := False;
          HasType := HasHeader(Response.Headers, 'Content-Type');
          Out := 'HTTP/1.1 ' + IntToStr(Response.Status) + ' ' + HttpReason(Response.Status) + #13#10;
          if not HasHeader(Response.Headers, 'Date') then
            Out := Out + 'Date: ' + HttpDate(UtcNow) + #13#10;
          if not HasHeader(Response.Headers, 'Server') then
            Out := Out + 'Server: Topaz'#13#10;
          for I := 0 to Response.Headers.Count - 1 do begin
            Name := Trim(System.Copy(Response.Headers[I], 1, Pos(':', Response.Headers[I]) - 1));
            if (Name = '') or SameText(Name, 'Connection') or SameText(Name, 'Transfer-Encoding') then
              continue;
            if SameText(Name, 'Content-Length') then
              HasLength := True;
            Out := Out + Response.Headers[I] + #13#10;
          end;
          if (Response.Status < 200) or (Response.Status = 204) or (Response.Status = 304) then begin
            Response.Body := '';
            HasLength := True;
          end;
          if not HasLength then
            Out := Out + 'Content-Length: ' + IntToStr(Length(Response.Body)) + #13#10;
          if not KeepAlive then
            Out := Out + 'Connection: close'#13#10
          else if Version = 'HTTP/1.0' then
            Out := Out + 'Connection: keep-alive'#13#10;
          Out := Out + #13#10;
          if SameText(Method, 'HEAD') then
            Conn.WriteAll(Out)
          else
            Conn.WriteAll(Out + Response.Body);
        finally
          Request.Headers.Free;
          Response.Headers.Free;
        end;
      until not KeepAlive;
    except
      on E: Exception do ;
    end;
  finally
    FServer.UnregisterSocket(FSocket);
    Conn.Free;
    FServer.ConnectionDone;
  end;
end;

constructor THttpServer.Create(APort: Word; AHandler: THttpHandler;
  ACredentials: TTopazTlsCredentials);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  FPort := APort;
  FHandler := AHandler;
  FCredentials := ACredentials;
  FListener := TSocket(-1);
  FReady := syncobjs.TEvent.Create(nil, True, False, '');
  FLock := syncobjs.TCriticalSection.Create;
end;

destructor THttpServer.Destroy;
begin
  FReady.Free;
  FLock.Free;
  FCredentials.Free;
  inherited Destroy;
end;

procedure THttpServer.RegisterSocket(ASocket: TSocket);
begin
  FLock.Enter;
  try
    SetLength(FActive, Length(FActive) + 1);
    FActive[High(FActive)] := ASocket;
  finally
    FLock.Leave;
  end;
end;

procedure THttpServer.UnregisterSocket(ASocket: TSocket);
var
  I: Integer;
begin
  FLock.Enter;
  try
    for I := 0 to High(FActive) do
      if FActive[I] = ASocket then begin
        FActive[I] := FActive[High(FActive)];
        SetLength(FActive, Length(FActive) - 1);
        break;
      end;
  finally
    FLock.Leave;
  end;
end;

procedure THttpServer.ConnectionDone;
begin
  FLock.Enter;
  try
    Dec(FConnections);
  finally
    FLock.Leave;
  end;
end;

function THttpServer.WaitReady(ATimeoutMs: Integer): Boolean;
begin
  Result := FReady.WaitFor(ATimeoutMs) = wrSignaled;
end;

procedure THttpServer.Execute;
var
  Addr, Peer: TInetSockAddr;
  PeerLen: TSockLen;
  Client: TSocket;
  One: Integer;
begin
  FListener := fpsocket(AF_INET, SOCK_STREAM, 0);
  if FListener = TSocket(-1) then begin
    FFailure := TopazMessage(tmCannotCreateASocket);
    FReady.SetEvent;
    exit;
  end;
  One := 1;
  {$ifndef Windows}
  fpsetsockopt(FListener, SOL_SOCKET, SO_REUSEADDR, @One, SizeOf(One));
  {$endif}
  FillChar(Addr, SizeOf(Addr), 0);
  Addr.sin_family := AF_INET;
  Addr.sin_port := htons(FPort);
  Addr.sin_addr.s_addr := HToNL($7F000001);
  if (fpbind(FListener, @Addr, SizeOf(Addr)) <> 0) or (fplisten(FListener, 128) <> 0) then begin
    FFailure := TopazMessage(tmCannotListenOnPort, [IntToStr(FPort)]);
    CloseSocket(FListener);
    FListener := TSocket(-1);
    FReady.SetEvent;
    exit;
  end;
  FReady.SetEvent;
  while not FStopping do begin
    PeerLen := SizeOf(Peer);
    Client := fpaccept(FListener, @Peer, @PeerLen);
    if FStopping then begin
      if Client <> TSocket(-1) then
        CloseSocket(Client);
      break;
    end;
    if Client = TSocket(-1) then
      continue;
    if Peer.sin_addr.s_addr <> HToNL($7F000001) then begin
      CloseSocket(Client);
      continue;
    end;
    Inc(FCounter);
    FLock.Enter;
    try
      Inc(FConnections);
    finally
      FLock.Leave;
    end;
    TConnectionThread.Create(Self, Client, FHandler, FCredentials, FCounter).Start;
  end;
  if FListener <> TSocket(-1) then
    CloseSocket(FListener);
  FListener := TSocket(-1);
end;

procedure THttpServer.Shutdown;
var
  Wake: TSocket;
  Addr: TInetSockAddr;
  Waited: Integer;
  Pending: Integer;
begin
  FStopping := True;
  Wake := fpsocket(AF_INET, SOCK_STREAM, 0);
  if Wake <> TSocket(-1) then begin
    FillChar(Addr, SizeOf(Addr), 0);
    Addr.sin_family := AF_INET;
    Addr.sin_port := htons(FPort);
    Addr.sin_addr.s_addr := HToNL($7F000001);
    fpconnect(Wake, @Addr, SizeOf(Addr));
    CloseSocket(Wake);
  end;
  WaitFor;
  FLock.Enter;
  try
    for Waited := 0 to High(FActive) do
      fpshutdown(FActive[Waited], 2);
  finally
    FLock.Leave;
  end;
  Waited := 0;
  repeat
    FLock.Enter;
    try
      Pending := FConnections;
    finally
      FLock.Leave;
    end;
    if Pending <= 0 then
      break;
    Sleep(20);
    Inc(Waited, 20);
  until Waited > 8000;
end;

end.
