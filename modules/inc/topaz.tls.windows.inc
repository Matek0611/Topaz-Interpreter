{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

{$packrecords C}

type

  { TSecHandle }

  TSecHandle = record
    Lower: PtrUInt;
    Upper: PtrUInt;
  end;
  PSecHandle = ^TSecHandle;

  { TSecBuffer }

  TSecBuffer = record
    cbBuffer: LongWord;
    BufferType: LongWord;
    pvBuffer: Pointer;
  end;
  PSecBuffer = ^TSecBuffer;

  { TSecBufferDesc }

  TSecBufferDesc = record
    ulVersion: LongWord;
    cBuffers: LongWord;
    pBuffers: PSecBuffer;
  end;

  { TSChannelCred }

  TSChannelCred = record
    dwVersion: LongWord;
    cCreds: LongWord;
    paCred: Pointer;
    hRootStore: Pointer;
    cMappers: LongWord;
    aphMappers: Pointer;
    cSupportedAlgs: LongWord;
    palgSupportedAlgs: Pointer;
    grbitEnabledProtocols: LongWord;
    dwMinimumCipherStrength: LongWord;
    dwMaximumCipherStrength: LongWord;
    dwSessionLifespan: LongWord;
    dwFlags: LongWord;
    dwCredFormat: LongWord;
  end;

  { TSChannelStreamSizes }

  TSChannelStreamSizes = record
    cbHeader: LongWord;
    cbTrailer: LongWord;
    cbMaximumMessage: LongWord;
    cBuffers: LongWord;
    cbBlockSize: LongWord;
  end;

  { TCryptBlob }

  TCryptBlob = record
    cbData: LongWord;
    pbData: PByte;
  end;

  { TCryptAlgorithm }

  TCryptAlgorithm = record
    pszObjId: PAnsiChar;
    Parameters: TCryptBlob;
  end;

  { TCryptKeyProvInfo }

  TCryptKeyProvInfo = record
    pwszContainerName: PWideChar;
    pwszProvName: PWideChar;
    dwProvType: LongWord;
    dwFlags: LongWord;
    cProvParam: LongWord;
    rgProvParam: Pointer;
    dwKeySpec: LongWord;
  end;
  PCryptKeyProvInfo = ^TCryptKeyProvInfo;

  { TCryptPrivateKeyInfo }

  TCryptPrivateKeyInfo = record
    Version: LongWord;
    Algorithm: TCryptAlgorithm;
    PrivateKey: TCryptBlob;
    pAttributes: Pointer;
  end;
  PCryptPrivateKeyInfo = ^TCryptPrivateKeyInfo;

{$packrecords default}

function AcquireCredentialsHandleW(pszPrincipal, pszPackage: PWideChar;
  fCredentialUse: LongWord; pvLogonId, pAuthData, pGetKeyFn, pvGetKeyArgument: Pointer;
  phCredential: PSecHandle; ptsExpiry: Pointer): LongInt; stdcall; external 'secur32.dll';
function FreeCredentialsHandle(phCredential: PSecHandle): LongInt; stdcall; external 'secur32.dll';
function InitializeSecurityContextW(phCredential, phContext: PSecHandle;
  pszTargetName: PWideChar; fContextReq, Reserved1, TargetDataRep: LongWord;
  pInput: Pointer; Reserved2: LongWord; phNewContext: PSecHandle; pOutput: Pointer;
  pfContextAttr: PLongWord; ptsExpiry: Pointer): LongInt; stdcall; external 'secur32.dll';
function AcceptSecurityContext(phCredential, phContext: PSecHandle; pInput: Pointer;
  fContextReq, TargetDataRep: LongWord; phNewContext: PSecHandle; pOutput: Pointer;
  pfContextAttr: PLongWord; ptsTimeStamp: Pointer): LongInt; stdcall; external 'secur32.dll';
function DeleteSecurityContext(phContext: PSecHandle): LongInt; stdcall; external 'secur32.dll';
function QueryContextAttributesW(phContext: PSecHandle; ulAttribute: LongWord;
  pBuffer: Pointer): LongInt; stdcall; external 'secur32.dll';
function FreeContextBuffer(pvContextBuffer: Pointer): LongInt; stdcall; external 'secur32.dll';
function EncryptMessage(phContext: PSecHandle; fQOP: LongWord; pMessage: Pointer;
  MessageSeqNo: LongWord): LongInt; stdcall; external 'secur32.dll';
function DecryptMessage(phContext: PSecHandle; pMessage: Pointer; MessageSeqNo: LongWord;
  pfQOP: PLongWord): LongInt; stdcall; external 'secur32.dll';

function CertCreateSelfSignCertificate(hProv: PtrUInt; pSubjectIssuerBlob: Pointer;
  dwFlags: LongWord; pKeyProvInfo, pSignatureAlgorithm, pStartTime, pEndTime,
  pExtensions: Pointer): Pointer; stdcall; external 'crypt32.dll';
function CertStrToNameW(dwCertEncodingType: LongWord; pszX500: PWideChar;
  dwStrType: LongWord; pvReserved: Pointer; pbEncoded: PByte; pcbEncoded: PLongWord;
  ppszError: Pointer): LongBool; stdcall; external 'crypt32.dll';
function CertFreeCertificateContext(pCertContext: Pointer): LongBool; stdcall; external 'crypt32.dll';
function CertCreateCertificateContext(dwCertEncodingType: LongWord; pbCertEncoded: PByte;
  cbCertEncoded: LongWord): Pointer; stdcall; external 'crypt32.dll';
function CertSetCertificateContextProperty(pCertContext: Pointer; dwPropId,
  dwFlags: LongWord; pvData: Pointer): LongBool; stdcall; external 'crypt32.dll';
function CertGetCertificateContextProperty(pCertContext: Pointer; dwPropId: LongWord;
  pvData: Pointer; pcbData: PLongWord): LongBool; stdcall; external 'crypt32.dll';
function CryptStringToBinaryA(pszString: PAnsiChar; cchString, dwFlags: LongWord;
  pbBinary: PByte; pcbBinary, pdwSkip, pdwFlags: PLongWord): LongBool; stdcall; external 'crypt32.dll';
function CryptDecodeObjectEx(dwCertEncodingType: LongWord; lpszStructType: PAnsiChar;
  pbEncoded: PByte; cbEncoded, dwFlags: LongWord; pDecodePara, pvStructInfo: Pointer;
  pcbStructInfo: PLongWord): LongBool; stdcall; external 'crypt32.dll';
function PFXImportCertStore(pPFX: Pointer; szPassword: PWideChar;
  dwFlags: LongWord): Pointer; stdcall; external 'crypt32.dll';
function CertEnumCertificatesInStore(hCertStore, pPrevCertContext: Pointer): Pointer;
  stdcall; external 'crypt32.dll';
function CertCloseStore(hCertStore: Pointer; dwFlags: LongWord): LongBool; stdcall; external 'crypt32.dll';

function CryptAcquireContextW(phProv: PPtrUInt; szContainer, szProvider: PWideChar;
  dwProvType, dwFlags: LongWord): LongBool; stdcall; external 'advapi32.dll';
function CryptReleaseContext(hProv: PtrUInt; dwFlags: LongWord): LongBool; stdcall; external 'advapi32.dll';
function CryptGenKey(hProv: PtrUInt; Algid, dwFlags: LongWord; phKey: PPtrUInt): LongBool;
  stdcall; external 'advapi32.dll';
function CryptImportKey(hProv: PtrUInt; pbData: PByte; dwDataLen: LongWord;
  hPubKey: PtrUInt; dwFlags: LongWord; phKey: PPtrUInt): LongBool; stdcall; external 'advapi32.dll';
function CryptDestroyKey(hKey: PtrUInt): LongBool; stdcall; external 'advapi32.dll';

const
  SECBUFFER_VERSION = 0;
  SECBUFFER_EMPTY = 0;
  SECBUFFER_DATA = 1;
  SECBUFFER_TOKEN = 2;
  SECBUFFER_EXTRA = 5;
  SECBUFFER_STREAM_TRAILER = 6;
  SECBUFFER_STREAM_HEADER = 7;
  SECBUFFER_ALERT = 17;

  SEC_E_OK = 0;
  SEC_I_CONTINUE_NEEDED = $00090312;
  SEC_I_CONTEXT_EXPIRED = $00090317;
  SEC_I_INCOMPLETE_CREDENTIALS = $00090320;
  SEC_I_RENEGOTIATE = $00090321;
  SEC_E_INCOMPLETE_MESSAGE = LongInt($80090318);

  SECPKG_CRED_INBOUND = 1;
  SECPKG_CRED_OUTBOUND = 2;
  SECPKG_ATTR_STREAM_SIZES = 4;

  ISC_REQ_REPLAY_DETECT = $00000004;
  ISC_REQ_SEQUENCE_DETECT = $00000008;
  ISC_REQ_CONFIDENTIALITY = $00000010;
  ISC_REQ_ALLOCATE_MEMORY = $00000100;
  ISC_REQ_EXTENDED_ERROR = $00004000;
  ISC_REQ_STREAM = $00008000;

  ASC_REQ_REPLAY_DETECT = $00000004;
  ASC_REQ_SEQUENCE_DETECT = $00000008;
  ASC_REQ_CONFIDENTIALITY = $00000010;
  ASC_REQ_ALLOCATE_MEMORY = $00000100;
  ASC_REQ_EXTENDED_ERROR = $00008000;
  ASC_REQ_STREAM = $00010000;

  SCH_CRED_NO_SYSTEM_MAPPER = $00000002;
  SCH_CRED_NO_SERVERNAME_CHECK = $00000004;
  SCH_CRED_MANUAL_CRED_VALIDATION = $00000008;
  SCH_CRED_NO_DEFAULT_CREDS = $00000010;
  SCH_CRED_AUTO_CRED_VALIDATION = $00000020;

  TLS_ENCODING = $00010001;
  TLS_PROVIDER_TYPE = 24;
  TLS_PROVIDER_NAME = 'Microsoft Enhanced RSA and AES Cryptographic Provider';
  CRYPT_NEWKEYSET_FLAG = $00000008;
  CRYPT_DELETEKEYSET_FLAG = $00000010;
  CRYPT_EXPORTABLE_FLAG = $00000001;
  CERT_KEY_PROV_INFO_PROP = 2;
  AT_KEYEXCHANGE_SPEC = 1;
  DECODE_ALLOC_FLAG = $00008000;
  RECV_CHUNK = 16384;

type

  { TSChannelCredentials }

  TSChannelCredentials = class(TTopazTlsCredentials)
  public
    Cred: TSecHandle;
    Cert: Pointer;
    Store: Pointer;
    destructor Destroy; override;
  end;

  { TSChannelSession }

  TSChannelSession = class(TTopazTlsSession)
  private
    FSocket: TSocket;
    FCred: TSecHandle;
    FOwnCred: Boolean;
    FCtx: TSecHandle;
    FHasContext: Boolean;
    FSizes: TSChannelStreamSizes;
    FEnc: array of Byte;
    FEncLen: SizeInt;
    FPlain: array of Byte;
    FPlainPos, FPlainLen: SizeInt;
    procedure SendAll(const AData; ALength: SizeInt);
    function RecvMore: Boolean;
    procedure SendOutput(var AOutput: array of TSecBuffer);
    procedure ClientHandshake(const AHost: String; AVerify: Boolean);
    procedure ServerHandshake(ACredentials: TSChannelCredentials);
    procedure Finish;
  public
    constructor CreateClient(ASocket: TSocket; const AHost: String; AVerify: Boolean);
    constructor CreateServer(ASocket: TSocket; ACredentials: TSChannelCredentials);
    destructor Destroy; override;
    function Read(var ABuffer; ACount: Integer): Integer; override;
    function Write(const ABuffer; ACount: Integer): Integer; override;
    procedure Close; override;
  end;

function SecError(AStatus: LongInt): String;
begin
  Result := '0x' + IntToHex(LongWord(AStatus), 8);
  case LongWord(AStatus) of
    $80090325: Result := Result + ', the certificate chain is not trusted';
    $80090322: Result := Result + ', the certificate does not match the host name';
    $80090328: Result := Result + ', the certificate is expired or not yet valid';
    $80090326: Result := Result + ', the peer sent a fatal TLS alert';
    $800B010C: Result := Result + ', the certificate was revoked';
  end;
end;

procedure SetSecBuffer(var ABuffer: TSecBuffer; AType: LongWord; ASize: LongWord; AData: Pointer);
begin
  ABuffer.BufferType := AType;
  ABuffer.cbBuffer := ASize;
  ABuffer.pvBuffer := AData;
end;

procedure SetSecDesc(out ADesc: TSecBufferDesc; ABuffers: PSecBuffer; ACount: LongWord);
begin
  ADesc.ulVersion := SECBUFFER_VERSION;
  ADesc.cBuffers := ACount;
  ADesc.pBuffers := ABuffers;
end;

{ TSChannelCredentials }

destructor TSChannelCredentials.Destroy;
var
  Size: LongWord;
  Data: array of Byte;
  Info: PCryptKeyProvInfo;
  Prov: PtrUInt;
begin
  FreeCredentialsHandle(@Cred);
  if Cert <> nil then begin
    Size := 0;
    if CertGetCertificateContextProperty(Cert, CERT_KEY_PROV_INFO_PROP, nil, @Size) and (Size > 0) then begin
      SetLength(Data, Size);
      if CertGetCertificateContextProperty(Cert, CERT_KEY_PROV_INFO_PROP, @Data[0], @Size) then begin
        Info := PCryptKeyProvInfo(@Data[0]);
        CertFreeCertificateContext(Cert);
        Cert := nil;
        Prov := 0;
        CryptAcquireContextW(@Prov, Info^.pwszContainerName, Info^.pwszProvName,
          Info^.dwProvType, CRYPT_DELETEKEYSET_FLAG);
      end;
    end;
    if Cert <> nil then
      CertFreeCertificateContext(Cert);
  end;
  if Store <> nil then
    CertCloseStore(Store, 0);
  inherited Destroy;
end;

{ TSChannelSession }

constructor TSChannelSession.CreateClient(ASocket: TSocket; const AHost: String; AVerify: Boolean);
begin
  inherited Create;
  FSocket := ASocket;
  FHasContext := False;
  ClientHandshake(AHost, AVerify);
  Finish;
end;

constructor TSChannelSession.CreateServer(ASocket: TSocket; ACredentials: TSChannelCredentials);
begin
  inherited Create;
  FSocket := ASocket;
  FHasContext := False;
  ServerHandshake(ACredentials);
  Finish;
end;

destructor TSChannelSession.Destroy;
begin
  Close;
  inherited Destroy;
end;

procedure TSChannelSession.SendAll(const AData; ALength: SizeInt);
var
  Sent: SizeInt;
  Chunk: SizeInt;
begin
  Sent := 0;
  while Sent < ALength do begin
    Chunk := fpsend(FSocket, PByte(@AData) + Sent, ALength - Sent, 0);
    if Chunk <= 0 then
      raise ETopazTls.Create(TopazMessage(tmTLSSendFailed));
    Inc(Sent, Chunk);
  end;
end;

function TSChannelSession.RecvMore: Boolean;
var
  Got: SizeInt;
begin
  if Length(FEnc) - FEncLen < RECV_CHUNK div 2 then
    SetLength(FEnc, Length(FEnc) + RECV_CHUNK);
  Got := fprecv(FSocket, @FEnc[FEncLen], Length(FEnc) - FEncLen, 0);
  if Got < 0 then
    raise ETopazTls.Create(TopazMessage(tmTLSReceiveFailedOrTimedOut));
  if Got = 0 then
    exit(False);
  Inc(FEncLen, Got);
  Result := True;
end;

procedure TSChannelSession.SendOutput(var AOutput: array of TSecBuffer);
var
  I: Integer;
begin
  for I := 0 to High(AOutput) do begin
    if (AOutput[I].pvBuffer <> nil) and (AOutput[I].cbBuffer > 0) and
      (AOutput[I].BufferType = SECBUFFER_TOKEN) then
      SendAll(AOutput[I].pvBuffer^, AOutput[I].cbBuffer);
    if AOutput[I].pvBuffer <> nil then begin
      FreeContextBuffer(AOutput[I].pvBuffer);
      AOutput[I].pvBuffer := nil;
    end;
  end;
end;

procedure TSChannelSession.ClientHandshake(const AHost: String; AVerify: Boolean);
var
  Cred: TSChannelCred;
  Target: UnicodeString;
  InBufs: array[0..1] of TSecBuffer;
  OutBufs: array[0..2] of TSecBuffer;
  InDesc, OutDesc: TSecBufferDesc;
  Flags, Attrs: LongWord;
  Status: LongInt;
  First, NeedData: Boolean;
  Extra: SizeInt;
begin
  FillChar(Cred, SizeOf(Cred), 0);
  Cred.dwVersion := 4;
  Cred.dwFlags := SCH_CRED_NO_DEFAULT_CREDS;
  if AVerify then
    Cred.dwFlags := Cred.dwFlags or SCH_CRED_AUTO_CRED_VALIDATION
  else
    Cred.dwFlags := Cred.dwFlags or SCH_CRED_MANUAL_CRED_VALIDATION or SCH_CRED_NO_SERVERNAME_CHECK;
  Status := AcquireCredentialsHandleW(nil, 'Microsoft Unified Security Protocol Provider',
    SECPKG_CRED_OUTBOUND, nil, @Cred, nil, nil, @FCred, nil);
  if Status <> SEC_E_OK then
    raise ETopazTls.Create(TopazMessage(tmTLSCredentialsFailed, [SecError(Status)]));
  FOwnCred := True;

  Target := UnicodeString(AHost);
  Flags := ISC_REQ_SEQUENCE_DETECT or ISC_REQ_REPLAY_DETECT or ISC_REQ_CONFIDENTIALITY or
    ISC_REQ_ALLOCATE_MEMORY or ISC_REQ_STREAM or ISC_REQ_EXTENDED_ERROR;
  First := True;
  NeedData := False;
  FEncLen := 0;
  repeat
    if NeedData and not RecvMore then
      raise ETopazTls.Create(TopazMessage(tmTLSHandshakeConnectionClosedByPeer));
    SetSecBuffer(OutBufs[0], SECBUFFER_TOKEN, 0, nil);
    SetSecBuffer(OutBufs[1], SECBUFFER_ALERT, 0, nil);
    SetSecBuffer(OutBufs[2], SECBUFFER_EMPTY, 0, nil);
    SetSecDesc(OutDesc, @OutBufs[0], 3);
    if First then
      Status := InitializeSecurityContextW(@FCred, nil, PWideChar(Target), Flags, 0, 0,
        nil, 0, @FCtx, @OutDesc, @Attrs, nil)
    else begin
      SetSecBuffer(InBufs[0], SECBUFFER_TOKEN, FEncLen, @FEnc[0]);
      SetSecBuffer(InBufs[1], SECBUFFER_EMPTY, 0, nil);
      SetSecDesc(InDesc, @InBufs[0], 2);
      Status := InitializeSecurityContextW(@FCred, @FCtx, PWideChar(Target), Flags, 0, 0,
        @InDesc, 0, @FCtx, @OutDesc, @Attrs, nil);
    end;
    if (Status = SEC_E_OK) or (Status = SEC_I_CONTINUE_NEEDED) or (Status = SEC_E_INCOMPLETE_MESSAGE) then
      FHasContext := True;
    SendOutput(OutBufs);
    if First then begin
      if Status <> SEC_I_CONTINUE_NEEDED then
        raise ETopazTls.Create(TopazMessage(tmTLSHandshakeFailed2, [SecError(Status)]));
      First := False;
      NeedData := True;
      continue;
    end;
    if Status = SEC_E_INCOMPLETE_MESSAGE then begin
      NeedData := True;
      continue;
    end;
    if (Status <> SEC_E_OK) and (Status <> SEC_I_CONTINUE_NEEDED) then
      raise ETopazTls.Create(TopazMessage(tmTLSHandshakeFailed2, [SecError(Status)]));
    Extra := 0;
    if InBufs[1].BufferType = SECBUFFER_EXTRA then
      Extra := InBufs[1].cbBuffer;
    if Extra > 0 then
      Move(FEnc[FEncLen - Extra], FEnc[0], Extra);
    FEncLen := Extra;
    NeedData := (Status = SEC_I_CONTINUE_NEEDED) and (Extra = 0);
  until Status = SEC_E_OK;
end;

procedure TSChannelSession.ServerHandshake(ACredentials: TSChannelCredentials);
var
  InBufs: array[0..1] of TSecBuffer;
  OutBufs: array[0..2] of TSecBuffer;
  InDesc, OutDesc: TSecBufferDesc;
  Flags, Attrs: LongWord;
  Status: LongInt;
  First, NeedData: Boolean;
  Extra: SizeInt;
begin
  FCred := ACredentials.Cred;
  FOwnCred := False;
  Flags := ASC_REQ_SEQUENCE_DETECT or ASC_REQ_REPLAY_DETECT or ASC_REQ_CONFIDENTIALITY or
    ASC_REQ_ALLOCATE_MEMORY or ASC_REQ_STREAM or ASC_REQ_EXTENDED_ERROR;
  First := True;
  NeedData := True;
  FEncLen := 0;
  repeat
    if NeedData and not RecvMore then
      raise ETopazTls.Create(TopazMessage(tmTLSHandshakeConnectionClosedByPeer));
    SetSecBuffer(InBufs[0], SECBUFFER_TOKEN, FEncLen, @FEnc[0]);
    SetSecBuffer(InBufs[1], SECBUFFER_EMPTY, 0, nil);
    SetSecDesc(InDesc, @InBufs[0], 2);
    SetSecBuffer(OutBufs[0], SECBUFFER_TOKEN, 0, nil);
    SetSecBuffer(OutBufs[1], SECBUFFER_ALERT, 0, nil);
    SetSecBuffer(OutBufs[2], SECBUFFER_EMPTY, 0, nil);
    SetSecDesc(OutDesc, @OutBufs[0], 3);
    if First then
      Status := AcceptSecurityContext(@FCred, nil, @InDesc, Flags, 0, @FCtx, @OutDesc, @Attrs, nil)
    else
      Status := AcceptSecurityContext(@FCred, @FCtx, @InDesc, Flags, 0, @FCtx, @OutDesc, @Attrs, nil);
    if (Status = SEC_E_OK) or (Status = SEC_I_CONTINUE_NEEDED) then begin
      First := False;
      FHasContext := True;
    end;
    SendOutput(OutBufs);
    if Status = SEC_E_INCOMPLETE_MESSAGE then begin
      NeedData := True;
      continue;
    end;
    if (Status <> SEC_E_OK) and (Status <> SEC_I_CONTINUE_NEEDED) then
      raise ETopazTls.Create(TopazMessage(tmTLSHandshakeFailed2, [SecError(Status)]));
    Extra := 0;
    if InBufs[1].BufferType = SECBUFFER_EXTRA then
      Extra := InBufs[1].cbBuffer;
    if Extra > 0 then
      Move(FEnc[FEncLen - Extra], FEnc[0], Extra);
    FEncLen := Extra;
    NeedData := (Status = SEC_I_CONTINUE_NEEDED) and (Extra = 0);
  until Status = SEC_E_OK;
end;

procedure TSChannelSession.Finish;
var
  Status: LongInt;
begin
  Status := QueryContextAttributesW(@FCtx, SECPKG_ATTR_STREAM_SIZES, @FSizes);
  if Status <> SEC_E_OK then
    raise ETopazTls.Create(TopazMessage(tmTLSStreamSizesUnavailable, [SecError(Status)]));
  FPlainPos := 0;
  FPlainLen := 0;
end;

function TSChannelSession.Read(var ABuffer; ACount: Integer): Integer;
var
  Bufs: array[0..3] of TSecBuffer;
  Desc: TSecBufferDesc;
  Status: LongInt;
  I: Integer;
  DataPtr: Pointer;
  DataLen, Extra: SizeInt;
  Count: SizeInt;
begin
  Result := 0;
  if ACount <= 0 then
    exit;
  while FPlainPos >= FPlainLen do begin
    FPlainPos := 0;
    FPlainLen := 0;
    if FEncLen = 0 then
      if not RecvMore then
        exit(0);
    SetSecBuffer(Bufs[0], SECBUFFER_DATA, FEncLen, @FEnc[0]);
    SetSecBuffer(Bufs[1], SECBUFFER_EMPTY, 0, nil);
    SetSecBuffer(Bufs[2], SECBUFFER_EMPTY, 0, nil);
    SetSecBuffer(Bufs[3], SECBUFFER_EMPTY, 0, nil);
    SetSecDesc(Desc, @Bufs[0], 4);
    Status := DecryptMessage(@FCtx, @Desc, 0, nil);
    if Status = SEC_E_INCOMPLETE_MESSAGE then begin
      if not RecvMore then
        exit(0);
      continue;
    end;
    if Status = SEC_I_CONTEXT_EXPIRED then begin
      FEncLen := 0;
      exit(0);
    end;
    if Status <> SEC_E_OK then
      raise ETopazTls.Create(TopazMessage(tmTLSDecryptFailed, [SecError(Status)]));
    DataPtr := nil;
    DataLen := 0;
    Extra := 0;
    for I := 1 to 3 do begin
      if Bufs[I].BufferType = SECBUFFER_DATA then begin
        DataPtr := Bufs[I].pvBuffer;
        DataLen := Bufs[I].cbBuffer;
      end else if Bufs[I].BufferType = SECBUFFER_EXTRA then
        Extra := Bufs[I].cbBuffer;
    end;
    if DataLen > 0 then begin
      if Length(FPlain) < DataLen then
        SetLength(FPlain, DataLen);
      Move(DataPtr^, FPlain[0], DataLen);
      FPlainLen := DataLen;
    end;
    if Extra > 0 then
      Move(FEnc[FEncLen - Extra], FEnc[0], Extra);
    FEncLen := Extra;
  end;
  Count := FPlainLen - FPlainPos;
  if Count > ACount then
    Count := ACount;
  Move(FPlain[FPlainPos], ABuffer, Count);
  Inc(FPlainPos, Count);
  Result := Count;
end;

function TSChannelSession.Write(const ABuffer; ACount: Integer): Integer;
var
  Sent, Chunk: SizeInt;
  Tmp: array of Byte;
  Bufs: array[0..3] of TSecBuffer;
  Desc: TSecBufferDesc;
  Status: LongInt;
begin
  Sent := 0;
  while Sent < ACount do begin
    Chunk := ACount - Sent;
    if Chunk > FSizes.cbMaximumMessage then
      Chunk := FSizes.cbMaximumMessage;
    SetLength(Tmp, FSizes.cbHeader + Chunk + FSizes.cbTrailer);
    Move((PByte(@ABuffer) + Sent)^, Tmp[FSizes.cbHeader], Chunk);
    SetSecBuffer(Bufs[0], SECBUFFER_STREAM_HEADER, FSizes.cbHeader, @Tmp[0]);
    SetSecBuffer(Bufs[1], SECBUFFER_DATA, Chunk, @Tmp[FSizes.cbHeader]);
    SetSecBuffer(Bufs[2], SECBUFFER_STREAM_TRAILER, FSizes.cbTrailer, @Tmp[FSizes.cbHeader + Chunk]);
    SetSecBuffer(Bufs[3], SECBUFFER_EMPTY, 0, nil);
    SetSecDesc(Desc, @Bufs[0], 4);
    Status := EncryptMessage(@FCtx, 0, @Desc, 0);
    if Status <> SEC_E_OK then
      raise ETopazTls.Create(TopazMessage(tmTLSEncryptFailed, [SecError(Status)]));
    SendAll(Tmp[0], Bufs[0].cbBuffer + Bufs[1].cbBuffer + Bufs[2].cbBuffer);
    Inc(Sent, Chunk);
  end;
  Result := ACount;
end;

procedure TSChannelSession.Close;
begin
  if FHasContext then begin
    DeleteSecurityContext(@FCtx);
    FHasContext := False;
  end;
  if FOwnCred then begin
    FreeCredentialsHandle(@FCred);
    FOwnCred := False;
  end;
end;

function NewKeyContainerName: UnicodeString;
begin
  Result := UnicodeString('TopazTLS-' + IntToHex(GetCurrentProcessId, 8) + '-' +
    IntToHex(GetTickCount64, 12) + '-' + IntToHex(Random($7FFFFFFF), 8));
end;

function BindKey(ACert: Pointer; const AContainer: UnicodeString): Boolean;
var
  Info: TCryptKeyProvInfo;
begin
  FillChar(Info, SizeOf(Info), 0);
  Info.pwszContainerName := PWideChar(AContainer);
  Info.pwszProvName := TLS_PROVIDER_NAME;
  Info.dwProvType := TLS_PROVIDER_TYPE;
  Info.dwKeySpec := AT_KEYEXCHANGE_SPEC;
  Result := CertSetCertificateContextProperty(ACert, CERT_KEY_PROV_INFO_PROP, 0, @Info);
end;

function MakeSelfSigned: Pointer;
var
  Prov, Key: PtrUInt;
  Container: UnicodeString;
  NameSize: LongWord;
  NameBuf: array of Byte;
  Name: TCryptBlob;
  Info: TCryptKeyProvInfo;
  Alg: TCryptAlgorithm;
  Start, Stop: TSystemTime;
begin
  Container := NewKeyContainerName;
  Prov := 0;
  if not CryptAcquireContextW(@Prov, PWideChar(Container), TLS_PROVIDER_NAME,
    TLS_PROVIDER_TYPE, CRYPT_NEWKEYSET_FLAG) then
    raise ETopazTls.Create(TopazMessage(tmCannotCreateAKeyContainerForThe));
  try
    Key := 0;
    if not CryptGenKey(Prov, AT_KEYEXCHANGE_SPEC, (2048 shl 16) or CRYPT_EXPORTABLE_FLAG, @Key) then
      raise ETopazTls.Create(TopazMessage(tmCannotGenerateAnRSAKey2));
    CryptDestroyKey(Key);
    NameSize := 0;
    CertStrToNameW(TLS_ENCODING, 'CN=localhost', 3, nil, nil, @NameSize, nil);
    SetLength(NameBuf, NameSize);
    if not CertStrToNameW(TLS_ENCODING, 'CN=localhost', 3, nil, @NameBuf[0], @NameSize, nil) then
      raise ETopazTls.Create(TopazMessage(tmCannotEncodeTheCertificateSubject));
    Name.cbData := NameSize;
    Name.pbData := @NameBuf[0];
    FillChar(Info, SizeOf(Info), 0);
    Info.pwszContainerName := PWideChar(Container);
    Info.pwszProvName := TLS_PROVIDER_NAME;
    Info.dwProvType := TLS_PROVIDER_TYPE;
    Info.dwKeySpec := AT_KEYEXCHANGE_SPEC;
    FillChar(Alg, SizeOf(Alg), 0);
    Alg.pszObjId := '1.2.840.113549.1.1.11';
    GetSystemTime(Start);
    Stop := Start;
    Inc(Stop.wYear);
    if Stop.wDay > 28 then
      Stop.wDay := 28;
    Result := CertCreateSelfSignCertificate(Prov, @Name, 0, @Info, @Alg, @Start, @Stop, nil);
    if Result = nil then
      raise ETopazTls.Create(TopazMessage(tmCannotCreateASelfSignedCertificate2));
  finally
    CryptReleaseContext(Prov, 0);
  end;
end;

function LoadPfx(const AFile, APassword: String; out AStore: Pointer): Pointer;
var
  Data: RawByteString;
  Blob: TCryptBlob;
  Wide: UnicodeString;
  Candidate: Pointer;
  Size: LongWord;
begin
  Data := ReadWholeFile(AFile);
  Blob.cbData := Length(Data);
  Blob.pbData := PByte(PAnsiChar(Data));
  Wide := UnicodeString(APassword);
  AStore := PFXImportCertStore(@Blob, PWideChar(Wide), 0);
  if AStore = nil then
    raise ETopazTls.Create(TopazMessage(tmCannotImportThePFXFileWrongPassword));
  Candidate := nil;
  Result := nil;
  repeat
    Candidate := CertEnumCertificatesInStore(AStore, Candidate);
    if Candidate = nil then
      break;
    Size := 0;
    if CertGetCertificateContextProperty(Candidate, CERT_KEY_PROV_INFO_PROP, nil, @Size) then begin
      Result := Candidate;
      break;
    end;
  until False;
  if Result = nil then
    raise ETopazTls.Create(TopazMessage(tmThePFXFileHoldsNoCertificateWith));
end;

function PemToDer(const ABlock: RawByteString): TBytes;
var
  Size: LongWord;
begin
  Result := nil;
  Size := 0;
  if not CryptStringToBinaryA(PAnsiChar(ABlock), Length(ABlock), 0, nil, @Size, nil, nil) then
    raise ETopazTls.Create(TopazMessage(tmInvalidPEMData));
  SetLength(Result, Size);
  if not CryptStringToBinaryA(PAnsiChar(ABlock), Length(ABlock), 0, @Result[0], @Size, nil, nil) then
    raise ETopazTls.Create(TopazMessage(tmInvalidPEMData));
  SetLength(Result, Size);
end;

function LoadPem(const ACertFile, AKeyFile: String): Pointer;
var
  Text, Block: RawByteString;
  Kind: String;
  Der, KeyDer: TBytes;
  Blob: Pointer;
  BlobSize, InfoSize: LongWord;
  Info: PCryptPrivateKeyInfo;
  Prov, Key: PtrUInt;
  Container: UnicodeString;
begin
  Text := ReadWholeFile(ACertFile);
  Block := PemBlock(Text, ['CERTIFICATE', 'TRUSTED CERTIFICATE'], Kind);
  if Block = '' then
    raise ETopazTls.Create(TopazMessage(tmNoCertificateFoundIn, [ACertFile]));
  Der := PemToDer(Block);
  Result := CertCreateCertificateContext(TLS_ENCODING, @Der[0], Length(Der));
  if Result = nil then
    raise ETopazTls.Create(TopazMessage(tmCannotParseTheCertificate));

  if AKeyFile = '' then
    Text := Text
  else
    Text := ReadWholeFile(AKeyFile);
  Block := PemBlock(Text, ['RSA PRIVATE KEY', 'PRIVATE KEY'], Kind);
  if Block = '' then begin
    CertFreeCertificateContext(Result);
    raise ETopazTls.Create(TopazMessage(tmNoRSAPrivateKeyFoundPKCS1));
  end;
  KeyDer := PemToDer(Block);
  if Kind = 'PRIVATE KEY' then begin
    Info := nil;
    InfoSize := 0;
    if not CryptDecodeObjectEx(TLS_ENCODING, PAnsiChar(PtrUInt(44)), @KeyDer[0], Length(KeyDer),
      DECODE_ALLOC_FLAG, nil, @Info, @InfoSize) then begin
      CertFreeCertificateContext(Result);
      raise ETopazTls.Create(TopazMessage(tmCannotParseThePKCS8PrivateKey));
    end;
    try
      if StrComp(Info^.Algorithm.pszObjId, '1.2.840.113549.1.1.1') <> 0 then begin
        CertFreeCertificateContext(Result);
        raise ETopazTls.Create(TopazMessage(tmOnlyRSAPrivateKeysAreSupportedOn));
      end;
      SetLength(KeyDer, Info^.PrivateKey.cbData);
      Move(Info^.PrivateKey.pbData^, KeyDer[0], Info^.PrivateKey.cbData);
    finally
      LocalFree(HLOCAL(Info));
    end;
  end;
  Blob := nil;
  BlobSize := 0;
  if not CryptDecodeObjectEx(TLS_ENCODING, PAnsiChar(PtrUInt(43)), @KeyDer[0], Length(KeyDer),
    DECODE_ALLOC_FLAG, nil, @Blob, @BlobSize) then begin
    CertFreeCertificateContext(Result);
    raise ETopazTls.Create(TopazMessage(tmCannotParseTheRSAPrivateKey));
  end;
  Container := NewKeyContainerName;
  Prov := 0;
  try
    if not CryptAcquireContextW(@Prov, PWideChar(Container), TLS_PROVIDER_NAME,
      TLS_PROVIDER_TYPE, CRYPT_NEWKEYSET_FLAG) then begin
      CertFreeCertificateContext(Result);
      raise ETopazTls.Create(TopazMessage(tmCannotCreateAKeyContainer));
    end;
    Key := 0;
    if not CryptImportKey(Prov, Blob, BlobSize, 0, CRYPT_EXPORTABLE_FLAG, @Key) then begin
      CertFreeCertificateContext(Result);
      raise ETopazTls.Create(TopazMessage(tmCannotImportThePrivateKey));
    end;
    CryptDestroyKey(Key);
    CryptReleaseContext(Prov, 0);
    if not BindKey(Result, Container) then begin
      CertFreeCertificateContext(Result);
      raise ETopazTls.Create(TopazMessage(tmCannotAttachThePrivateKeyToThe));
    end;
  finally
    LocalFree(HLOCAL(Blob));
  end;
end;

function TlsClientSession(ASocket: TSocket; const AHost: String;
  AVerify: Boolean): TTopazTlsSession;
begin
  Result := TSChannelSession.CreateClient(ASocket, AHost, AVerify);
end;

function TlsServerCredentials(const ACertFile, AKeyFile,
  APassword: String): TTopazTlsCredentials;
var
  Creds: TSChannelCredentials;
  Cred: TSChannelCred;
  Ext: String;
  Status: LongInt;
begin
  Creds := TSChannelCredentials.Create;
  try
    if ACertFile = '' then
      Creds.Cert := MakeSelfSigned
    else begin
      Ext := LowerCase(ExtractFileExt(ACertFile));
      if (Ext = '.pfx') or (Ext = '.p12') then
        Creds.Cert := LoadPfx(ACertFile, APassword, Creds.Store)
      else
        Creds.Cert := LoadPem(ACertFile, AKeyFile);
    end;
    FillChar(Cred, SizeOf(Cred), 0);
    Cred.dwVersion := 4;
    Cred.cCreds := 1;
    Cred.paCred := @Creds.Cert;
    Cred.dwFlags := SCH_CRED_NO_SYSTEM_MAPPER;
    Status := AcquireCredentialsHandleW(nil, 'Microsoft Unified Security Protocol Provider',
      SECPKG_CRED_INBOUND, nil, @Cred, nil, nil, @Creds.Cred, nil);
    if Status <> SEC_E_OK then
      raise ETopazTls.Create(
          TopazMessage(tmTLSServerCredentialsFailed, [SecError(Status)]));
  except
    Creds.Free;
    raise;
  end;
  Result := Creds;
end;

function TlsServerSession(ASocket: TSocket;
  ACredentials: TTopazTlsCredentials): TTopazTlsSession;
begin
  Result := TSChannelSession.CreateServer(ASocket, TSChannelCredentials(ACredentials));
end;
