{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

unit Topaz.LSP.Protocol;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, SyncObjs, Topaz.ErrorMessages;

type

  { ETopazLSPProtocolError }

  ETopazLSPProtocolError = class(Exception);

  { TTopazLSPConnection }

  TTopazLSPConnection = class
  private
    FInput, FOutput: TStream;
    FOwnsStreams: Boolean;
    FWriteLock: TCriticalSection;
    FBuffer: array[0..4095] of Byte;
    FPosition, FCount: SizeInt;

    function ReadByte(out AValue: Byte): Boolean;
    procedure WriteBytes(const ABytes: RawByteString);
  public
    constructor Create(AInput, AOutput: TStream; AOwnsStreams: Boolean = False);
    destructor Destroy; override;

    function ReadMessage(out AMessage: UnicodeString): Boolean;
    procedure SendMessage(const AMessage: UnicodeString);
  end;

implementation

uses Topaz.NativesAPI;

const
  MaxHeaderSize = 8192;
  MaxBodySize = 16 * 1024 * 1024;

procedure ValidateContentType(AValue: RawByteString);
var
  Part, Name, Value: RawByteString;
  Separator, EqualsPos: SizeInt;
  HasCharset: Boolean;
begin
  AValue := LowerCase(AValue);
  Separator := Pos(';', AValue);
  if Separator = 0 then Separator := Length(AValue) + 1;
  if Trim(Copy(AValue, 1, Separator - 1)) <> 'application/vscode-jsonrpc' then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmUnsupportedLSPContentType));
  Delete(AValue, 1, Separator);
  HasCharset := False;
  while AValue <> '' do begin
    Separator := Pos(';', AValue);
    if Separator = 0 then Separator := Length(AValue) + 1;
    Part := Trim(Copy(AValue, 1, Separator - 1));
    Delete(AValue, 1, Separator);
    EqualsPos := Pos('=', Part);
    if EqualsPos <= 1 then
      raise ETopazLSPProtocolError.Create(TopazMessage(tmInvalidLSPContentTypeParameter));
    Name := Trim(Copy(Part, 1, EqualsPos - 1));
    Value := Trim(Copy(Part, EqualsPos + 1, MaxInt));
    if (Length(Value) >= 2) and (Value[1] = '"') and
      (Value[Length(Value)] = '"') then
      Value := Copy(Value, 2, Length(Value) - 2);
    if Name = 'charset' then begin
      if HasCharset then
        raise ETopazLSPProtocolError.Create(TopazMessage(tmDuplicateLSPCharset));
      HasCharset := True;
      if (Value <> 'utf-8') and (Value <> 'utf8') then
        raise ETopazLSPProtocolError.Create(TopazMessage(tmUnsupportedLSPCharset));
    end else
      raise ETopazLSPProtocolError.Create(
          TopazMessage(tmUnsupportedLSPContentTypeParameter));
  end;
end;

{ TTopazLSPConnection }

constructor TTopazLSPConnection.Create(AInput, AOutput: TStream;
  AOwnsStreams: Boolean);
begin
  inherited Create;
  if (AInput = nil) or (AOutput = nil) then
    raise EArgumentException.Create(TopazMessage(tmLSPInputAndOutputStreamsAreRequired));
  FInput := AInput;
  FOutput := AOutput;
  FOwnsStreams := AOwnsStreams;
  FWriteLock := TCriticalSection.Create;
end;

destructor TTopazLSPConnection.Destroy;
begin
  if FOwnsStreams then begin
    if FOutput <> FInput then FOutput.Free;
    FInput.Free;
  end;
  FWriteLock.Free;
  inherited Destroy;
end;

function TTopazLSPConnection.ReadByte(out AValue: Byte): Boolean;
begin
  if FPosition = FCount then begin
    FCount := FInput.Read(FBuffer, SizeOf(FBuffer));
    FPosition := 0;
    if FCount < 0 then
      raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPInputReadFailed));
    if FCount = 0 then exit(False);
  end;
  AValue := FBuffer[FPosition];
  Inc(FPosition);
  Result := True;
end;

function TTopazLSPConnection.ReadMessage(out AMessage: UnicodeString): Boolean;
var
  Line, HeaderName, HeaderValue, Body: RawByteString;
  B: Byte;
  HeaderSize, BodySize, I, Colon, Available: SizeInt;
  ParsedLength: Int64;
  HasLength, HasType: Boolean;
begin
  AMessage := '';
  HeaderSize := 0;
  BodySize := 0;
  HasLength := False;
  HasType := False;
  repeat
    Line := '';
    repeat
      if not ReadByte(B) then begin
        if HeaderSize = 0 then exit(False);
        raise ETopazLSPProtocolError.Create(TopazMessage(tmUnexpectedEOFInLSPHeaders));
      end;
      Inc(HeaderSize);
      if HeaderSize > MaxHeaderSize then
        raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPHeadersExceedTheSizeLimit));
      if B = 13 then begin
        if not ReadByte(B) or (B <> 10) then
          raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPHeadersRequireCRLF));
        Inc(HeaderSize);
        if HeaderSize > MaxHeaderSize then
          raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPHeadersExceedTheSizeLimit));
        break;
      end;
      if ((B < 32) and (B <> 9)) or (B >= 127) then
        raise ETopazLSPProtocolError.Create(TopazMessage(tmInvalidASCIILSPHeader));
      Line := Line + AnsiChar(B);
    until False;
    if Line = '' then break;
    Colon := Pos(':', Line);
    if Colon <= 1 then
      raise ETopazLSPProtocolError.Create(TopazMessage(tmInvalidLSPHeaderField));
    HeaderName := LowerCase(Trim(Copy(Line, 1, Colon - 1)));
    HeaderValue := Trim(Copy(Line, Colon + 1, MaxInt));
    if HeaderName = 'content-length' then begin
      if HasLength then
        raise ETopazLSPProtocolError.Create(TopazMessage(tmDuplicateContentLength));
      HasLength := True;
      if HeaderValue = '' then
        raise ETopazLSPProtocolError.Create(TopazMessage(tmMissingContentLengthValue));
      for I := 1 to Length(HeaderValue) do
        if not (HeaderValue[I] in ['0'..'9']) then
          raise ETopazLSPProtocolError.Create(TopazMessage(tmInvalidContentLength2));
      if not TryStrToInt64(HeaderValue, ParsedLength) or
        (ParsedLength <= 0) or (ParsedLength > MaxBodySize) then
        raise ETopazLSPProtocolError.Create(
            TopazMessage(tmContentLengthIsOutsideTheSupportedRange));
      BodySize := ParsedLength;
    end else if HeaderName = 'content-type' then begin
      if HasType then
        raise ETopazLSPProtocolError.Create(TopazMessage(tmDuplicateContentType));
      HasType := True;
      ValidateContentType(HeaderValue);
    end;
  until False;
  if not HasLength then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmContentLengthIsRequired));
  SetLength(Body, BodySize);
  I := 1;
  while I <= BodySize do begin
    if FPosition = FCount then begin
      if not ReadByte(B) then
        raise ETopazLSPProtocolError.Create(TopazMessage(tmUnexpectedEOFInLSPBody));
      Dec(FPosition);
    end;
    Available := FCount - FPosition;
    if Available > BodySize - I + 1 then Available := BodySize - I + 1;
    Move(FBuffer[FPosition], Body[I], Available);
    Inc(FPosition, Available);
    Inc(I, Available);
  end;
  // Wire bytes must not inherit the host ANSI code page.
  SetCodePage(Body, CP_UTF8, False);
  AMessage := TopazUTF8Decode(Body);
  if UTF8Encode(AMessage) <> Body then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPBodyIsNotValidUTF8));
  Result := True;
end;

procedure TTopazLSPConnection.WriteBytes(const ABytes: RawByteString);
var
  Written, N: SizeInt;
begin
  Written := 0;
  while Written < Length(ABytes) do begin
    N := FOutput.Write(ABytes[Written + 1], Length(ABytes) - Written);
    if (N <= 0) or (N > Length(ABytes) - Written) then
      raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPOutputWriteFailed));
    Inc(Written, N);
  end;
end;

procedure TTopazLSPConnection.SendMessage(const AMessage: UnicodeString);
var
  Body: RawByteString;
begin
  if AMessage = '' then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmAnEmptyLSPMessageCannotBeSent));
  Body := UTF8Encode(AMessage);
  if Length(Body) > MaxBodySize then
    raise ETopazLSPProtocolError.Create(TopazMessage(tmLSPOutputExceedsTheSizeLimit));
  FWriteLock.Enter;
  try
    WriteBytes('Content-Length: ' + IntToStr(Length(Body)) + #13#10#13#10);
    WriteBytes(Body);
  finally
    FWriteLock.Leave;
  end;
end;

end.
