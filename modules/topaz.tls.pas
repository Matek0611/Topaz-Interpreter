{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz TLS: SChannel on Windows, OpenSSL (loaded at run time) elsewhere
}

unit Topaz.TLS;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, sockets, Topaz.ErrorMessages;

type
  ETopazTls = class(Exception);

  TTopazTlsCredentials = class
  public
    destructor Destroy; override;
  end;

  TTopazTlsSession = class
  public
    function Read(var ABuffer; ACount: Integer): Integer; virtual; abstract;
    function Write(const ABuffer; ACount: Integer): Integer; virtual; abstract;
    procedure Close; virtual; abstract;
  end;

function TlsClientSession(ASocket: TSocket; const AHost: String;
  AVerify: Boolean): TTopazTlsSession;
function TlsServerCredentials(const ACertFile, AKeyFile,
  APassword: String): TTopazTlsCredentials;
function TlsServerSession(ASocket: TSocket;
  ACredentials: TTopazTlsCredentials): TTopazTlsSession;

implementation

{$ifdef Windows}
uses Windows;
{$else}
uses dynlibs, BaseUnix, ctypes;
{$endif}

destructor TTopazTlsCredentials.Destroy;
begin
  inherited Destroy;
end;

function ReadWholeFile(const AFileName: String): RawByteString;
var
  Stream: TFileStream;
begin
  Result := '';
  Stream := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
  try
    SetLength(Result, Stream.Size);
    if Length(Result) > 0 then
      Stream.ReadBuffer(Result[1], Length(Result));
  finally
    Stream.Free;
  end;
end;

function PemBlock(const AText: RawByteString; const AKinds: array of String;
  out AKind: String): RawByteString;
var
  I, StartPos, EndPos: SizeInt;
  Head, Tail: String;
begin
  Result := '';
  AKind := '';
  for I := 0 to High(AKinds) do begin
    Head := '-----BEGIN ' + AKinds[I] + '-----';
    Tail := '-----END ' + AKinds[I] + '-----';
    StartPos := Pos(Head, AText);
    if StartPos = 0 then continue;
    EndPos := Pos(Tail, AText);
    if EndPos <= StartPos then continue;
    AKind := AKinds[I];
    Result := Copy(AText, StartPos, EndPos + Length(Tail) - StartPos);
    exit;
  end;
end;

{$if defined(Windows)}
{$i inc/topaz.tls.windows.inc}
{$else}
{$i inc/topaz.tls.openssl.inc}
{$endif}

end.
