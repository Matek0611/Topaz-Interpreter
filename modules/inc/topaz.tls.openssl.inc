{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type
  TOsslVoidFn = function: Pointer; cdecl;
  TOsslPtrFn = function(A: Pointer): Pointer; cdecl;
  TOsslIntFn = function(A: Pointer): cint; cdecl;
  TOsslFreeFn = procedure(A: Pointer); cdecl;

var
  OsslLoaded: Boolean = False;
  OsslFailed: Boolean = False;
  OsslSsl, OsslCrypto: TLibHandle;
  OsslClientMethod, OsslServerMethod: TOsslVoidFn;
  OsslCtxNew: TOsslPtrFn;
  OsslCtxFree, OsslFree: TOsslFreeFn;
  OsslNew: TOsslPtrFn;
  OsslSetFd: function(S: Pointer; Fd: cint): cint; cdecl;
  OsslConnect, OsslAccept, OsslShutdown: TOsslIntFn;
  OsslRead: function(S: Pointer; Buf: Pointer; Num: cint): cint; cdecl;
  OsslWrite: function(S: Pointer; Buf: Pointer; Num: cint): cint; cdecl;
  OsslGetError: function(S: Pointer; Ret: cint): cint; cdecl;
  OsslCtrl: function(S: Pointer; Cmd: cint; LArg: clong; PArg: Pointer): clong; cdecl;
  OsslUseCertChainFile: function(C: Pointer; F: PAnsiChar): cint; cdecl;
  OsslUseKeyFile: function(C: Pointer; F: PAnsiChar; T: cint): cint; cdecl;
  OsslUseCert: function(C: Pointer; X: Pointer): cint; cdecl;
  OsslUseKey: function(C: Pointer; K: Pointer): cint; cdecl;
  OsslDefaultPaths: TOsslIntFn;
  OsslSetVerify: procedure(C: Pointer; Mode: cint; Cb: Pointer); cdecl;
  OsslSetHost: function(S: Pointer; H: PAnsiChar): cint; cdecl;
  OsslSetPasswd: procedure(C: Pointer; U: Pointer); cdecl;
  OsslErrGet: function: culong; cdecl;
  OsslErrString: procedure(E: culong; Buf: PAnsiChar; Len: csize_t); cdecl;
  OsslKeyContextNew: function(Id: cint; Engine: Pointer): Pointer; cdecl;
  OsslKeygenInit: TOsslIntFn;
  OsslKeygen: function(C: Pointer; var K: Pointer): cint; cdecl;
  OsslKeyContextFree: TOsslFreeFn;
  OsslX509New: TOsslVoidFn;
  OsslX509Free: TOsslFreeFn;
  OsslX509SetVersion: function(X: Pointer; V: clong): cint; cdecl;
  OsslX509Serial: TOsslPtrFn;
  OsslAsn1SetInt: function(A: Pointer; V: clong): cint; cdecl;
  OsslX509GmtAdj: function(S: Pointer; Adj: clong): Pointer; cdecl;
  OsslX509NotBefore, OsslX509NotAfter: TOsslPtrFn;
  OsslX509SetPub: function(X: Pointer; K: Pointer): cint; cdecl;
  OsslX509Subject: TOsslPtrFn;
  OsslNameAdd: function(N: Pointer; Field: PAnsiChar; T: cint; Bytes: PAnsiChar;
    Len: cint; Loc: cint; SetV: cint): cint; cdecl;
  OsslX509SetIssuer: function(X: Pointer; N: Pointer): cint; cdecl;
  OsslX509Sign: function(X: Pointer; K: Pointer; Md: Pointer): cint; cdecl;
  OsslSha256: TOsslVoidFn;
  OsslPkeyFree: TOsslFreeFn;

function OsslSym(ALib: TLibHandle; const AName: String): Pointer;
begin
  Result := GetProcedureAddress(ALib, AName);
end;

function OsslTryLoad(const ANames: array of String): TLibHandle;
var
  I: Integer;
begin
  Result := NilHandle;
  for I := 0 to High(ANames) do begin
    Result := LoadLibrary(ANames[I]);
    if Result <> NilHandle then
      exit;
  end;
end;

procedure OsslLoad;
begin
  if OsslLoaded then
    exit;
  if OsslFailed then
    raise ETopazTls.Create(TopazMessage(tmOpenSSLCouldNotBeLoaded));
  OsslSsl := OsslTryLoad(['libssl.so.3', 'libssl.so.1.1', 'libssl.so',
    '/opt/homebrew/opt/openssl@3/lib/libssl.3.dylib',
    '/usr/local/opt/openssl@3/lib/libssl.3.dylib', 'libssl.3.dylib', 'libssl.1.1.dylib']);
  OsslCrypto := OsslTryLoad(['libcrypto.so.3', 'libcrypto.so.1.1', 'libcrypto.so',
    '/opt/homebrew/opt/openssl@3/lib/libcrypto.3.dylib',
    '/usr/local/opt/openssl@3/lib/libcrypto.3.dylib', 'libcrypto.3.dylib', 'libcrypto.1.1.dylib']);
  if (OsslSsl = NilHandle) or (OsslCrypto = NilHandle) then begin
    OsslFailed := True;
    raise ETopazTls.Create(TopazMessage(tmOpenSSLLibsslLibcryptoIsNotInstalled));
  end;
  Pointer(OsslClientMethod) := OsslSym(OsslSsl, 'TLS_client_method');
  Pointer(OsslServerMethod) := OsslSym(OsslSsl, 'TLS_server_method');
  Pointer(OsslCtxNew) := OsslSym(OsslSsl, 'SSL_CTX_new');
  Pointer(OsslCtxFree) := OsslSym(OsslSsl, 'SSL_CTX_free');
  Pointer(OsslNew) := OsslSym(OsslSsl, 'SSL_new');
  Pointer(OsslFree) := OsslSym(OsslSsl, 'SSL_free');
  Pointer(OsslSetFd) := OsslSym(OsslSsl, 'SSL_set_fd');
  Pointer(OsslConnect) := OsslSym(OsslSsl, 'SSL_connect');
  Pointer(OsslAccept) := OsslSym(OsslSsl, 'SSL_accept');
  Pointer(OsslShutdown) := OsslSym(OsslSsl, 'SSL_shutdown');
  Pointer(OsslRead) := OsslSym(OsslSsl, 'SSL_read');
  Pointer(OsslWrite) := OsslSym(OsslSsl, 'SSL_write');
  Pointer(OsslGetError) := OsslSym(OsslSsl, 'SSL_get_error');
  Pointer(OsslCtrl) := OsslSym(OsslSsl, 'SSL_ctrl');
  Pointer(OsslUseCertChainFile) := OsslSym(OsslSsl, 'SSL_CTX_use_certificate_chain_file');
  Pointer(OsslUseKeyFile) := OsslSym(OsslSsl, 'SSL_CTX_use_PrivateKey_file');
  Pointer(OsslUseCert) := OsslSym(OsslSsl, 'SSL_CTX_use_certificate');
  Pointer(OsslUseKey) := OsslSym(OsslSsl, 'SSL_CTX_use_PrivateKey');
  Pointer(OsslDefaultPaths) := OsslSym(OsslSsl, 'SSL_CTX_set_default_verify_paths');
  Pointer(OsslSetVerify) := OsslSym(OsslSsl, 'SSL_CTX_set_verify');
  Pointer(OsslSetHost) := OsslSym(OsslSsl, 'SSL_set1_host');
  Pointer(OsslSetPasswd) := OsslSym(OsslSsl, 'SSL_CTX_set_default_passwd_cb_userdata');
  Pointer(OsslErrGet) := OsslSym(OsslCrypto, 'ERR_get_error');
  Pointer(OsslErrString) := OsslSym(OsslCrypto, 'ERR_error_string_n');
  Pointer(OsslKeyContextNew) := OsslSym(OsslCrypto, 'EVP_PKEY_CTX_new_id');
  Pointer(OsslKeygenInit) := OsslSym(OsslCrypto, 'EVP_PKEY_keygen_init');
  Pointer(OsslKeygen) := OsslSym(OsslCrypto, 'EVP_PKEY_keygen');
  Pointer(OsslKeyContextFree) := OsslSym(OsslCrypto, 'EVP_PKEY_CTX_free');
  Pointer(OsslX509New) := OsslSym(OsslCrypto, 'X509_new');
  Pointer(OsslX509Free) := OsslSym(OsslCrypto, 'X509_free');
  Pointer(OsslX509SetVersion) := OsslSym(OsslCrypto, 'X509_set_version');
  Pointer(OsslX509Serial) := OsslSym(OsslCrypto, 'X509_get_serialNumber');
  Pointer(OsslAsn1SetInt) := OsslSym(OsslCrypto, 'ASN1_INTEGER_set');
  Pointer(OsslX509GmtAdj) := OsslSym(OsslCrypto, 'X509_gmtime_adj');
  Pointer(OsslX509NotBefore) := OsslSym(OsslCrypto, 'X509_getm_notBefore');
  Pointer(OsslX509NotAfter) := OsslSym(OsslCrypto, 'X509_getm_notAfter');
  if OsslX509NotBefore = nil then begin
    Pointer(OsslX509NotBefore) := OsslSym(OsslCrypto, 'X509_get_notBefore');
    Pointer(OsslX509NotAfter) := OsslSym(OsslCrypto, 'X509_get_notAfter');
  end;
  Pointer(OsslX509SetPub) := OsslSym(OsslCrypto, 'X509_set_pubkey');
  Pointer(OsslX509Subject) := OsslSym(OsslCrypto, 'X509_get_subject_name');
  Pointer(OsslNameAdd) := OsslSym(OsslCrypto, 'X509_NAME_add_entry_by_txt');
  Pointer(OsslX509SetIssuer) := OsslSym(OsslCrypto, 'X509_set_issuer_name');
  Pointer(OsslX509Sign) := OsslSym(OsslCrypto, 'X509_sign');
  Pointer(OsslSha256) := OsslSym(OsslCrypto, 'EVP_sha256');
  Pointer(OsslPkeyFree) := OsslSym(OsslCrypto, 'EVP_PKEY_free');
  if (OsslClientMethod = nil) or (OsslServerMethod = nil) or (OsslCtxNew = nil) or
    (OsslNew = nil) or (OsslSetFd = nil) or (OsslConnect = nil) or (OsslAccept = nil) or
    (OsslRead = nil) or (OsslWrite = nil) or (OsslGetError = nil) then begin
    OsslFailed := True;
    raise ETopazTls.Create(TopazMessage(tmTheInstalledOpenSSLIsMissingRequiredFunctions));
  end;
  fpSignal(SIGPIPE, SignalHandler(SIG_IGN));
  OsslLoaded := True;
end;

function OsslLastError: String;
var
  Code: culong;
  Buf: array[0..255] of AnsiChar;
begin
  Result := '';
  if (OsslErrGet = nil) or (OsslErrString = nil) then
    exit;
  Code := OsslErrGet();
  if Code = 0 then
    exit;
  FillChar(Buf, SizeOf(Buf), 0);
  OsslErrString(Code, @Buf[0], SizeOf(Buf) - 1);
  Result := String(PAnsiChar(@Buf[0]));
end;

function LooksLikeIp(const AHost: String): Boolean;
var
  I: Integer;
begin
  Result := AHost <> '';
  for I := 1 to Length(AHost) do
    if not (AHost[I] in ['0'..'9', '.', ':']) then
      exit(False);
end;

type

  { TOpenSslCredentials }

  TOpenSslCredentials = class(TTopazTlsCredentials)
  public
    Ctx: Pointer;
    Password: AnsiString;
    destructor Destroy; override;
  end;

  { TOpenSslSession }

  TOpenSslSession = class(TTopazTlsSession)
  private
    FCtx: Pointer;
    FSsl: Pointer;
    FOwnCtx: Boolean;
  public
    constructor CreateClient(ASocket: TSocket; const AHost: String; AVerify: Boolean);
    constructor CreateServer(ASocket: TSocket; ACredentials: TOpenSslCredentials);
    destructor Destroy; override;
    function Read(var ABuffer; ACount: Integer): Integer; override;
    function Write(const ABuffer; ACount: Integer): Integer; override;
    procedure Close; override;
  end;

{ TOpenSslCredentials }

destructor TOpenSslCredentials.Destroy;
begin
  if (Ctx <> nil) and (OsslCtxFree <> nil) then
    OsslCtxFree(Ctx);
  inherited Destroy;
end;

{ TOpenSslSession }

constructor TOpenSslSession.CreateClient(ASocket: TSocket; const AHost: String; AVerify: Boolean);
var
  Name: AnsiString;
begin
  inherited Create;
  OsslLoad;
  FCtx := OsslCtxNew(OsslClientMethod());
  FOwnCtx := True;
  if FCtx = nil then
    raise ETopazTls.Create(TopazMessage(tmSSLCTXNewFailed, [OsslLastError]));
  if AVerify then begin
    OsslDefaultPaths(FCtx);
    OsslSetVerify(FCtx, 1, nil);
  end else
    OsslSetVerify(FCtx, 0, nil);
  FSsl := OsslNew(FCtx);
  if FSsl = nil then
    raise ETopazTls.Create(TopazMessage(tmSSLNewFailed, [OsslLastError]));
  OsslSetFd(FSsl, cint(ASocket));
  Name := AnsiString(AHost);
  if not LooksLikeIp(AHost) then begin
    OsslCtrl(FSsl, 55, 0, PAnsiChar(Name));
    if AVerify and (OsslSetHost <> nil) then
      OsslSetHost(FSsl, PAnsiChar(Name));
  end;
  if OsslConnect(FSsl) <> 1 then
    raise ETopazTls.Create(TopazMessage(tmTLSHandshakeFailed, [OsslLastError]));
end;

constructor TOpenSslSession.CreateServer(ASocket: TSocket; ACredentials: TOpenSslCredentials);
begin
  inherited Create;
  OsslLoad;
  FCtx := ACredentials.Ctx;
  FOwnCtx := False;
  FSsl := OsslNew(FCtx);
  if FSsl = nil then
    raise ETopazTls.Create(TopazMessage(tmSSLNewFailed, [OsslLastError]));
  OsslSetFd(FSsl, cint(ASocket));
  if OsslAccept(FSsl) <> 1 then
    raise ETopazTls.Create(TopazMessage(tmTLSHandshakeFailed, [OsslLastError]));
end;

destructor TOpenSslSession.Destroy;
begin
  Close;
  inherited Destroy;
end;

function TOpenSslSession.Read(var ABuffer; ACount: Integer): Integer;
var
  Got, Err: cint;
begin
  Got := OsslRead(FSsl, @ABuffer, ACount);
  if Got > 0 then
    exit(Got);
  Err := OsslGetError(FSsl, Got);
  if (Err = 6) or ((Err = 5) and (Got = 0)) then
    exit(0);
  raise ETopazTls.Create(TopazMessage(tmTLSReadFailed, [OsslLastError]));
end;

function TOpenSslSession.Write(const ABuffer; ACount: Integer): Integer;
var
  Sent, Got: Integer;
begin
  Sent := 0;
  while Sent < ACount do begin
    Got := OsslWrite(FSsl, PByte(@ABuffer) + Sent, ACount - Sent);
    if Got <= 0 then
      raise ETopazTls.Create(TopazMessage(tmTLSWriteFailed, [OsslLastError]));
    Inc(Sent, Got);
  end;
  Result := ACount;
end;

procedure TOpenSslSession.Close;
begin
  if FSsl <> nil then begin
    OsslShutdown(FSsl);
    OsslFree(FSsl);
    FSsl := nil;
  end;
  if FOwnCtx and (FCtx <> nil) then begin
    OsslCtxFree(FCtx);
    FCtx := nil;
  end;
end;

function OsslRsaKey: Pointer;
var
  Context: Pointer;
begin
  Result := nil;
  Context := OsslKeyContextNew(6, nil);
  if Context = nil then
    exit;
  if (OsslKeygenInit(Context) <= 0) or (OsslKeygen(Context, Result) <= 0) then
    Result := nil;
  OsslKeyContextFree(Context);
end;

function OsslSelfSigned(ACtx: Pointer): Boolean;
var
  Key, Cert, Name: Pointer;
begin
  Result := False;
  if (OsslKeyContextNew = nil) or (OsslKeygenInit = nil) or (OsslKeygen = nil) or
    (OsslKeyContextFree = nil) or (OsslX509New = nil) then
    raise ETopazTls.Create(TopazMessage(tmGeneratingACertificateNeedsOpenSSL3Pass));
  Key := OsslRsaKey;
  if Key = nil then
    raise ETopazTls.Create(TopazMessage(tmCannotGenerateAnRSAKey, [OsslLastError]));
  Cert := OsslX509New();
  OsslX509SetVersion(Cert, 2);
  OsslAsn1SetInt(OsslX509Serial(Cert), 1);
  OsslX509GmtAdj(OsslX509NotBefore(Cert), 0);
  OsslX509GmtAdj(OsslX509NotAfter(Cert), 31536000);
  OsslX509SetPub(Cert, Key);
  Name := OsslX509Subject(Cert);
  OsslNameAdd(Name, 'CN', $1001, 'localhost', -1, -1, 0);
  OsslX509SetIssuer(Cert, Name);
  if OsslX509Sign(Cert, Key, OsslSha256()) > 0 then
    Result := (OsslUseCert(ACtx, Cert) = 1) and (OsslUseKey(ACtx, Key) = 1);
  OsslX509Free(Cert);
  OsslPkeyFree(Key);
  if not Result then
    raise ETopazTls.Create(
        TopazMessage(tmCannotCreateASelfSignedCertificate, [OsslLastError]));
end;

function TlsClientSession(ASocket: TSocket; const AHost: String;
  AVerify: Boolean): TTopazTlsSession;
begin
  Result := TOpenSslSession.CreateClient(ASocket, AHost, AVerify);
end;

function TlsServerCredentials(const ACertFile, AKeyFile,
  APassword: String): TTopazTlsCredentials;
var
  Creds: TOpenSslCredentials;
  KeyFile: String;
begin
  OsslLoad;
  Creds := TOpenSslCredentials.Create;
  try
    Creds.Ctx := OsslCtxNew(OsslServerMethod());
    if Creds.Ctx = nil then
      raise ETopazTls.Create(TopazMessage(tmSSLCTXNewFailed, [OsslLastError]));
    if ACertFile = '' then
      OsslSelfSigned(Creds.Ctx)
    else begin
      Creds.Password := AnsiString(APassword);
      if (APassword <> '') and (OsslSetPasswd <> nil) then
        OsslSetPasswd(Creds.Ctx, PAnsiChar(Creds.Password));
      if OsslUseCertChainFile(Creds.Ctx, PAnsiChar(AnsiString(ACertFile))) <> 1 then
        raise ETopazTls.Create(TopazMessage(tmCannotLoadTheCertificate, [OsslLastError]));
      KeyFile := AKeyFile;
      if KeyFile = '' then
        KeyFile := ACertFile;
      if OsslUseKeyFile(Creds.Ctx, PAnsiChar(AnsiString(KeyFile)), 1) <> 1 then
        raise ETopazTls.Create(TopazMessage(tmCannotLoadThePrivateKey, [OsslLastError]));
    end;
  except
    Creds.Free;
    raise;
  end;
  Result := Creds;
end;

function TlsServerSession(ASocket: TSocket;
  ACredentials: TTopazTlsCredentials): TTopazTlsSession;
begin
  Result := TOpenSslSession.CreateServer(ASocket, TOpenSslCredentials(ACredentials));
end;
