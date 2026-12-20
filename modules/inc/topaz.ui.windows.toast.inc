{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}


type
  PTopazWinRTVTable = ^TTopazWinRTVTable;
  TTopazWinRTVTable = array[0..31] of Pointer;
  PPTopazWinRTVTable = ^PTopazWinRTVTable;

  TTopazWinRTCreateString = function(ASource: PWideChar; ALength: UINT;
    out AString: Pointer): HRESULT; stdcall;
  TTopazWinRTDeleteString = function(AString: Pointer): HRESULT; stdcall;
  TTopazWinRTRawBuffer = function(AString: Pointer; ALength: PUINT): PWideChar; stdcall;
  TTopazWinRTInitialize = function(AMode: LongInt): HRESULT; stdcall;
  TTopazWinRTActivationFactory = function(AClass: Pointer; const AIID: TGUID;
    out AFactory: Pointer): HRESULT; stdcall;
  TTopazWinRTActivateInstance = function(AClass: Pointer; out AInstance: Pointer): HRESULT; stdcall;
  TTopazSetAppId = function(AId: PWideChar): HRESULT; stdcall;

  PTopazToastDelegate = ^TTopazToastDelegate;

  { TTopazToastDelegate }

  TTopazToastDelegate = record
    Table: PTopazWinRTVTable;
    Refs: LongInt;
    Kind: LongInt;
    ID: PtrUInt;
  end;

  PTopazWin32ToastMeta = ^TTopazWin32ToastMeta;

  { TTopazWin32ToastMeta }

  TTopazWin32ToastMeta = record
    ID: PtrUInt;
    Toast: Pointer;
    Delegates: array[0..2] of PTopazToastDelegate;
    Sequence: UInt32;
    Inputs: UnicodeString;
  end;

  { TTopazToastRaw }

  TTopazToastRaw = record
    Kind: LongInt;
    ID: PtrUInt;
    Args: Pointer;
  end;

const
  TOPAZ_TOAST_APP_ID = 'Topaz.Application';
  TOAST_VT_QUERY = 0;
  TOAST_VT_RELEASE = 2;

var
  WinRTLoaded: Boolean = False;
  WinRTAvailable: Boolean = False;
  WinRTCreateString: TTopazWinRTCreateString;
  WinRTDeleteString: TTopazWinRTDeleteString;
  WinRTRawBuffer: TTopazWinRTRawBuffer;
  WinRTActivationFactory: TTopazWinRTActivationFactory;
  WinRTActivateInstance: TTopazWinRTActivateInstance;
  ToastAppIdReady: Boolean = False;
  Win32Toasts: array of PTopazUIToast;
  Win32ToastNextID: PtrUInt = 0;
  ToastQueue: array[0..63] of TTopazToastRaw;
  ToastQueueCount: LongInt = 0;
  ToastQueueLock: TRTLCriticalSection;
  ToastQueueReady: Boolean = False;
  ToastDelegateTable: TTopazWinRTVTable;
  ToastGuidUnknown, ToastGuidAgile, ToastGuidMarshal, ToastGuidNoMarshal: TGUID;
  ToastGuidNotification2, ToastGuidNotification4, ToastGuidActivated,
    ToastGuidDismissed, ToastGuidFailed, ToastGuidXmlIO, ToastGuidStatics,
    ToastGuidFactory, ToastGuidNotifier2, ToastGuidData, ToastGuidActivated2,
    ToastGuidPropertyValue, ToastGuidMap: TGUID;

function WinRTCall0(AObject: Pointer; AIndex: Integer): HRESULT;
type
  TFn = function(ASelf: Pointer): HRESULT; stdcall;
begin
  Result := TFn(PPTopazWinRTVTable(AObject)^^[AIndex])(AObject);
end;

function WinRTCall1(AObject: Pointer; AIndex: Integer; A: Pointer): HRESULT;
type
  TFn = function(ASelf, A: Pointer): HRESULT; stdcall;
begin
  Result := TFn(PPTopazWinRTVTable(AObject)^^[AIndex])(AObject, A);
end;

function WinRTCall2(AObject: Pointer; AIndex: Integer; A, B: Pointer): HRESULT;
type
  TFn = function(ASelf, A, B: Pointer): HRESULT; stdcall;
begin
  Result := TFn(PPTopazWinRTVTable(AObject)^^[AIndex])(AObject, A, B);
end;

function WinRTCall3(AObject: Pointer; AIndex: Integer; A, B, C: Pointer): HRESULT;
type
  TFn = function(ASelf, A, B, C: Pointer): HRESULT; stdcall;
begin
  Result := TFn(PPTopazWinRTVTable(AObject)^^[AIndex])(AObject, A, B, C);
end;

function WinRTCall4(AObject: Pointer; AIndex: Integer; A, B, C, D: Pointer): HRESULT;
type
  TFn = function(ASelf, A, B, C, D: Pointer): HRESULT; stdcall;
begin
  Result := TFn(PPTopazWinRTVTable(AObject)^^[AIndex])(AObject, A, B, C, D);
end;

procedure WinRTRelease(var AObject: Pointer);
begin
  if AObject <> nil then begin
    WinRTCall0(AObject, TOAST_VT_RELEASE);
    AObject := nil;
  end;
end;

function WinRTQuery(AObject: Pointer; const AIID: TGUID): Pointer;
begin
  Result := nil;
  if (AObject = nil) or (WinRTCall2(AObject, TOAST_VT_QUERY, @AIID, @Result) < 0) then
    Result := nil;
end;

function WinRTString(const AText: UnicodeString): Pointer;
begin
  Result := nil;
  if WinRTCreateString(PWideChar(AText), Length(AText), Result) < 0 then
    Result := nil;
end;

function WinRTText(AString: Pointer): UnicodeString;
var
  Count: UINT;
  Buffer: PWideChar;
begin
  Result := '';
  if AString = nil then
    exit;
  Count := 0;
  Buffer := WinRTRawBuffer(AString, @Count);
  if (Buffer <> nil) and (Count > 0) then begin
    SetLength(Result, Count);
    Move(Buffer^, PWideChar(Result)^, Count * SizeOf(WideChar));
  end;
end;

function WinRTFactory(const AClass: UnicodeString; const AIID: TGUID): Pointer;
var
  Name: Pointer;
begin
  Result := nil;
  Name := WinRTString(AClass);
  if Name = nil then
    exit;
  if WinRTActivationFactory(Name, AIID, Result) < 0 then
    Result := nil;
  WinRTDeleteString(Name);
end;

function WinRTInstance(const AClass: UnicodeString): Pointer;
var
  Name: Pointer;
begin
  Result := nil;
  Name := WinRTString(AClass);
  if Name = nil then
    exit;
  if WinRTActivateInstance(Name, Result) < 0 then
    Result := nil;
  WinRTDeleteString(Name);
end;

function Win32ToastLoad: Boolean;
var
  Lib: HMODULE;
  Init: TTopazWinRTInitialize;
begin
  if WinRTLoaded then
    exit(WinRTAvailable);
  WinRTLoaded := True;
  Lib := LoadLibraryW('combase.dll');
  if Lib = 0 then
    exit(False);
  Pointer(WinRTCreateString) := GetProcAddress(Lib, 'WindowsCreateString');
  Pointer(WinRTDeleteString) := GetProcAddress(Lib, 'WindowsDeleteString');
  Pointer(WinRTRawBuffer) := GetProcAddress(Lib, 'WindowsGetStringRawBuffer');
  Pointer(WinRTActivationFactory) := GetProcAddress(Lib, 'RoGetActivationFactory');
  Pointer(WinRTActivateInstance) := GetProcAddress(Lib, 'RoActivateInstance');
  Pointer(Init) := GetProcAddress(Lib, 'RoInitialize');
  if not (Assigned(WinRTCreateString) and Assigned(WinRTDeleteString) and
    Assigned(WinRTRawBuffer) and Assigned(WinRTActivationFactory) and
    Assigned(WinRTActivateInstance)) then
    exit(False);
  if Assigned(Init) then
    Init(1);
  ToastGuidUnknown := StringToGUID('{00000000-0000-0000-C000-000000000046}');
  ToastGuidAgile := StringToGUID('{94EA2B94-E9CC-49E0-C0FF-EE64CA8F5B90}');
  ToastGuidMarshal := StringToGUID('{00000003-0000-0000-C000-000000000046}');
  ToastGuidNoMarshal := StringToGUID('{ECC8691B-C1DB-4DC0-855E-65F6C551AF49}');
  ToastGuidStatics := StringToGUID('{50AC103F-D235-4598-BBEF-98FE4D1A3AD4}');
  ToastGuidFactory := StringToGUID('{04124B20-82C6-4229-B109-FD9ED4662B53}');
  ToastGuidNotifier2 := StringToGUID('{354389C6-7C01-4BD5-9C20-604340CD2B74}');
  ToastGuidNotification2 := StringToGUID('{9DFB9FD1-143A-490E-90BF-B9FBA7132DE7}');
  ToastGuidNotification4 := StringToGUID('{15154935-28EA-4727-88E9-C58680E2D118}');
  ToastGuidData := StringToGUID('{9FFD2312-9D6A-4AAF-B6AC-FF17F0C1F280}');
  ToastGuidActivated := StringToGUID('{E3BF92F3-C197-436F-8265-0625824F8DAC}');
  ToastGuidActivated2 := StringToGUID('{AB7DA512-CC61-568E-81BE-304AC31038FA}');
  ToastGuidMap := StringToGUID('{1B0D3570-0877-5EC2-8A2C-3B9539506ACA}');
  ToastGuidPropertyValue := StringToGUID('{4BD682DD-7554-40E9-9A9B-82654EDE7E62}');
  ToastGuidDismissed := StringToGUID('{3F89D935-D9CB-4538-A0F0-FFE7659938F8}');
  ToastGuidFailed := StringToGUID('{35176862-CFD4-44F8-AD64-F500FD896C3B}');
  ToastGuidXmlIO := StringToGUID('{6CD0E74E-EE65-4489-9EBF-CA43E87BA637}');
  InitCriticalSection(ToastQueueLock);
  ToastQueueReady := True;
  WinRTAvailable := True;
  Result := True;
end;

function TopazUIToastSupported: Boolean;
var
  Factory: Pointer;
begin
  Result := False;
  if not Win32ToastLoad then
    exit;
  Factory := WinRTFactory('Windows.UI.Notifications.ToastNotificationManager', ToastGuidStatics);
  Result := Factory <> nil;
  WinRTRelease(Factory);
end;

function Win32ToastAppIdName: UnicodeString;
begin
  Result := 'Topaz';
  if IsTopazApplicationInitialized and (TopazApplication^.Name <> '') then
    Result := TopazApplication^.Name;
end;

type

  { TTopazPropKey }

  TTopazPropKey = record
    FormatID: TGUID;
    PropertyID: DWORD;
  end;

  { TTopazPropVariant }

  TTopazPropVariant = record
    VarType: Word;
    Reserved1, Reserved2, Reserved3: Word;
    Value: array[0..1] of Pointer;
  end;

  ITopazPropertyStore = interface(IUnknown)
    ['{886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99}']
    function GetCount(out ACount: DWORD): HRESULT; stdcall;
    function GetAt(AIndex: DWORD; out AKey: TTopazPropKey): HRESULT; stdcall;
    function GetValue(const AKey: TTopazPropKey; out AValue: TTopazPropVariant): HRESULT; stdcall;
    function SetValue(const AKey: TTopazPropKey; const AValue: TTopazPropVariant): HRESULT; stdcall;
    function Commit: HRESULT; stdcall;
  end;

procedure Win32ToastCreateShortcut(const AName: UnicodeString);
var
  Link: IShellLinkW;
  Store: ITopazPropertyStore;
  Persist: IPersistFile;
  Key: TTopazPropKey;
  Value: TTopazPropVariant;
  Exe: array[0..MAX_PATH] of WideChar;
  Programs: array[0..MAX_PATH] of WideChar;
  Path, Id: UnicodeString;
begin
  CoInitializeEx(nil, COINIT_APARTMENTTHREADED);
  if SHGetFolderPathW(0, CSIDL_PROGRAMS, 0, 0, @Programs[0]) <> 0 then
    exit;
  Path := UnicodeString(PWideChar(@Programs[0])) + '\' + AName + '.lnk';
  if CoCreateInstance(StringToGUID('{00021401-0000-0000-C000-000000000046}'), nil,
    CLSCTX_INPROC_SERVER, IShellLinkW, Link) <> 0 then
    exit;
  GetModuleFileNameW(0, @Exe[0], MAX_PATH);
  Link.SetPath(@Exe[0]);
  Link.SetIconLocation(@Exe[0], 0);
  if Link.QueryInterface(ITopazPropertyStore, Store) = 0 then begin
    Key.FormatID := StringToGUID('{9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3}');
    Key.PropertyID := 5;
    Id := TOPAZ_TOAST_APP_ID;
    FillChar(Value, SizeOf(Value), 0);
    Value.VarType := 31;
    Value.Value[0] := PWideChar(Id);
    Store.SetValue(Key, Value);
    Store.Commit;
  end;
  if Link.QueryInterface(IPersistFile, Persist) = 0 then
    Persist.Save(PWideChar(Path), True);
end;

procedure Win32ToastRegisterAppId;
var
  Key: HKEY;
  Name: UnicodeString;
  Path: UnicodeString;
  Disposition: DWORD;
  SetId: TTopazSetAppId;
  Shell: HMODULE;
begin
  if ToastAppIdReady then
    exit;
  ToastAppIdReady := True;
  Name := Win32ToastAppIdName;
  Path := 'Software\Classes\AppUserModelId\' + TOPAZ_TOAST_APP_ID;
  if RegCreateKeyExW(HKEY_CURRENT_USER, PWideChar(Path), 0, nil, 0, KEY_WRITE, nil,
    Key, @Disposition) = ERROR_SUCCESS then begin
    RegSetValueExW(Key, 'DisplayName', 0, REG_SZ, PByte(PWideChar(Name)),
      (Length(Name) + 1) * SizeOf(WideChar));
    RegCloseKey(Key);
  end;
  Shell := LoadLibraryW('shell32.dll');
  if Shell <> 0 then begin
    Pointer(SetId) := GetProcAddress(Shell, 'SetCurrentProcessExplicitAppUserModelID');
    if Assigned(SetId) then
      SetId(TOPAZ_TOAST_APP_ID);
  end;
  Win32ToastCreateShortcut(Name);
end;

function Win32ToastDelegateQuery(ASelf: PTopazToastDelegate; const AIID: TGUID;
  out AObject: Pointer): HRESULT; stdcall;
begin
  if IsEqualGUID(AIID, ToastGuidMarshal) or IsEqualGUID(AIID, ToastGuidNoMarshal) then begin
    AObject := nil;
    exit(HRESULT($80004002));
  end;
  AObject := ASelf;
  InterlockedIncrement(ASelf^.Refs);
  Result := 0;
end;

function Win32ToastDelegateAddRef(ASelf: PTopazToastDelegate): ULONG; stdcall;
begin
  Result := ULONG(InterlockedIncrement(ASelf^.Refs));
end;

function Win32ToastDelegateRelease(ASelf: PTopazToastDelegate): ULONG; stdcall;
begin
  Result := ULONG(InterlockedDecrement(ASelf^.Refs));
  if Result = 0 then
    ;
end;

procedure Win32ToastEnqueue(AKind: LongInt; AID: PtrUInt; AArgs: Pointer);
begin
  if not ToastQueueReady then
    exit;
  EnterCriticalSection(ToastQueueLock);
  if ToastQueueCount < Length(ToastQueue) then begin
    ToastQueue[ToastQueueCount].Kind := AKind;
    ToastQueue[ToastQueueCount].ID := AID;
    ToastQueue[ToastQueueCount].Args := AArgs;
    Inc(ToastQueueCount);
    if AArgs <> nil then
      WinRTCall0(AArgs, 1);
  end;
  LeaveCriticalSection(ToastQueueLock);
  if Win32TrayWindow <> 0 then
    PostMessageW(Win32TrayWindow, TOPAZ_TOAST_MESSAGE, 0, 0);
end;

procedure Win32ToastDispatch(AID: PtrUInt; const AName, AText: UnicodeString); forward;

function Win32ToastReadInputs(AID: PtrUInt; AArgs: Pointer): UnicodeString;
var
  Extra, Map, Raw, Key, Item, Prop, Text: Pointer;
  Rest, Id: UnicodeString;
  Cut: SizeInt;
  Meta: PTopazWin32ToastMeta;
  I: SizeInt;
begin
  Result := '';
  Meta := nil;
  for I := 0 to High(Win32Toasts) do
    if PTopazWin32ToastMeta(Win32Toasts[I]^.Metadata)^.ID = AID then
      Meta := PTopazWin32ToastMeta(Win32Toasts[I]^.Metadata);
  if (Meta = nil) or (Meta^.Inputs = '') then
    exit;
  Extra := WinRTQuery(AArgs, ToastGuidActivated2);
  if Extra = nil then
    exit;
  Raw := nil;
  Map := nil;
  if (WinRTCall1(Extra, 6, @Raw) >= 0) and (Raw <> nil) then
    Map := WinRTQuery(Raw, ToastGuidMap);
  WinRTRelease(Raw);
  if Map <> nil then begin
    Rest := Meta^.Inputs;
    while Rest <> '' do begin
      Cut := Pos(',', Rest);
      if Cut <= 0 then begin
        Id := Rest;
        Rest := '';
      end else begin
        Id := Copy(Rest, 1, Cut - 1);
        Rest := Copy(Rest, Cut + 1, MaxInt);
      end;
      Key := WinRTString(Id);
      Item := nil;
      if (Key <> nil) and (WinRTCall2(Map, 6, Key, @Item) >= 0) and (Item <> nil) then begin
        Prop := WinRTQuery(Item, ToastGuidPropertyValue);
        if Prop <> nil then begin
          Text := nil;
          if WinRTCall1(Prop, 19, @Text) >= 0 then begin
            Result := Result + '~|~' + Id + '^|^' + WinRTText(Text);
            WinRTDeleteString(Text);
          end;
          WinRTRelease(Prop);
        end;
        WinRTRelease(Item);
      end;
      if Key <> nil then
        WinRTDeleteString(Key);
    end;
    WinRTRelease(Map);
  end;
  WinRTRelease(Extra);
end;

procedure Win32ToastProcess(AKind: LongInt; AID: PtrUInt; AArgs: Pointer);
var
  Args: Pointer;
  Text: Pointer;
  Value: LongInt;
  Name, Content: UnicodeString;
begin
  Content := '';
  case AKind of
    0:
      begin
        Name := 'activated';
        Args := WinRTQuery(AArgs, ToastGuidActivated);
        if Args <> nil then begin
          Text := nil;
          if WinRTCall1(Args, 6, @Text) >= 0 then begin
            Content := WinRTText(Text);
            WinRTDeleteString(Text);
          end;
          WinRTRelease(Args);
        end;
        Content := Content + Win32ToastReadInputs(AID, AArgs);
      end;
    1:
      begin
        Name := 'dismissed';
        Content := 'user';
        Args := WinRTQuery(AArgs, ToastGuidDismissed);
        if Args <> nil then begin
          Value := 0;
          if WinRTCall1(Args, 6, @Value) >= 0 then
            case Value of
              1: Content := 'hidden';
              2: Content := 'timeout';
            end;
          WinRTRelease(Args);
        end;
      end;
  else
    begin
      Name := 'failed';
      Args := WinRTQuery(AArgs, ToastGuidFailed);
      if Args <> nil then begin
        Value := 0;
        if WinRTCall1(Args, 6, @Value) >= 0 then
          Content := IntToHex(Value, 8);
        WinRTRelease(Args);
      end;
    end;
  end;
  Win32ToastDispatch(AID, Name, Content);
end;

function Win32ToastDelegateInvoke(ASelf: PTopazToastDelegate; ASender, AArgs: Pointer): HRESULT; stdcall;
begin
  Win32ToastEnqueue(ASelf^.Kind, ASelf^.ID, AArgs);
  Result := 0;
end;

function Win32ToastNewDelegate(AKind: LongInt; AID: PtrUInt): PTopazToastDelegate;
begin
  if ToastDelegateTable[0] = nil then begin
    ToastDelegateTable[0] := @Win32ToastDelegateQuery;
    ToastDelegateTable[1] := @Win32ToastDelegateAddRef;
    ToastDelegateTable[2] := @Win32ToastDelegateRelease;
    ToastDelegateTable[3] := @Win32ToastDelegateInvoke;
  end;
  New(Result);
  Result^.Table := @ToastDelegateTable;
  Result^.Refs := 1;
  Result^.Kind := AKind;
  Result^.ID := AID;
end;

function Win32FindToast(AID: PtrUInt): PTopazUIToast;
var
  I: SizeInt;
begin
  for I := 0 to High(Win32Toasts) do
    if PTopazWin32ToastMeta(Win32Toasts[I]^.Metadata)^.ID = AID then
      exit(Win32Toasts[I]);
  Result := nil;
end;

procedure Win32ToastDispatch(AID: PtrUInt; const AName, AText: UnicodeString);
var
  Toast: PTopazUIToast;
  Event: TTopazUIEvent;
begin
  Toast := Win32FindToast(AID);
  if Toast = nil then
    exit;
  Event := TTopazUIEvent.Create(uieClick, Toast);
  Event.Text := AText;
  try
    Toast^.Handlers.Fire(AName, @Event);
  except
    on E: Exception do
      Win32TrayReport(TopazUTF8Decode(E.Message));
  end;
end;

procedure Win32ToastDrain;
var
  Pending: array[0..63] of TTopazToastRaw;
  Count, I: LongInt;
begin
  if not ToastQueueReady then
    exit;
  EnterCriticalSection(ToastQueueLock);
  Count := ToastQueueCount;
  Move(ToastQueue[0], Pending[0], Count * SizeOf(TTopazToastRaw));
  ToastQueueCount := 0;
  LeaveCriticalSection(ToastQueueLock);
  for I := 0 to Count - 1 do begin
    Win32ToastProcess(Pending[I].Kind, Pending[I].ID, Pending[I].Args);
    if Pending[I].Args <> nil then
      WinRTCall0(Pending[I].Args, 2);
  end;
end;

function Win32ToastNotifier: Pointer;
var
  Statics, Id: Pointer;
begin
  Result := nil;
  Statics := WinRTFactory('Windows.UI.Notifications.ToastNotificationManager', ToastGuidStatics);
  if Statics = nil then
    exit;
  Id := WinRTString(TOPAZ_TOAST_APP_ID);
  if (Id <> nil) and (WinRTCall2(Statics, 7, Id, @Result) < 0) then
    Result := nil;
  if Id <> nil then
    WinRTDeleteString(Id);
  WinRTRelease(Statics);
end;

function Win32ToastData(const AData: UnicodeString; ASequence: UInt32): Pointer;
var
  Values, Key, Value: Pointer;
  Rest, Pair: UnicodeString;
  Split, Cut: SizeInt;
  Replaced: LongInt;
  Interface_: Pointer;
begin
  Result := WinRTInstance('Windows.UI.Notifications.NotificationData');
  if Result = nil then
    exit;
  Interface_ := WinRTQuery(Result, ToastGuidData);
  if Interface_ = nil then begin
    WinRTRelease(Result);
    exit;
  end;
  Values := nil;
  if WinRTCall1(Interface_, 6, @Values) >= 0 then begin
    Rest := AData;
    while Rest <> '' do begin
      Cut := Pos('~|~', Rest);
      if Cut <= 0 then begin
        Pair := Rest;
        Rest := '';
      end else begin
        Pair := Copy(Rest, 1, Cut - 1);
        Rest := Copy(Rest, Cut + 3, MaxInt);
      end;
      Split := Pos('^|^', Pair);
      if Split <= 0 then
        continue;
      Key := WinRTString(Copy(Pair, 1, Split - 1));
      Value := WinRTString(Copy(Pair, Split + 3, MaxInt));
      Replaced := 0;
      if (Key <> nil) and (Value <> nil) then
        WinRTCall3(Values, 10, Key, Value, @Replaced);
      if Key <> nil then
        WinRTDeleteString(Key);
      if Value <> nil then
        WinRTDeleteString(Value);
    end;
    WinRTRelease(Values);
  end;
  WinRTCall1(Interface_, 8, Pointer(PtrUInt(ASequence)));
  WinRTRelease(Interface_);
end;

{ TTopazUIToast }

procedure TTopazUIToast.Init;
var
  Meta: PTopazWin32ToastMeta;
begin
  Win32EnsureTrayWindow;
  Win32ToastLoad;
  New(Meta);
  FillChar(Meta^, SizeOf(Meta^), 0);
  Inc(Win32ToastNextID);
  Meta^.ID := Win32ToastNextID;
  Metadata := Meta;
  Handlers := Default(TTopazUIEventHandlers);
  Insert(@Self, Win32Toasts, Length(Win32Toasts));
end;

procedure TTopazUIToast.Done;
var
  Meta: PTopazWin32ToastMeta;
  I: SizeInt;
begin
  Meta := PTopazWin32ToastMeta(Metadata);
  if Meta = nil then
    exit;
  Metadata := nil;
  for I := 0 to High(Win32Toasts) do
    if Win32Toasts[I] = @Self then begin
      Delete(Win32Toasts, I, 1);
      break;
    end;
  for I := 0 to High(Meta^.Delegates) do
    if Meta^.Delegates[I] <> nil then
      Win32ToastDelegateRelease(Meta^.Delegates[I]);
  WinRTRelease(Meta^.Toast);
  Dispose(Meta);
  Handlers.Clear;
end;

function TTopazUIToast.Show(const AXml, ATag, AGroup, AData, AInputs: UnicodeString): Boolean;
var
  Meta: PTopazWin32ToastMeta;
  Doc, Xml, Factory, Toast, Notifier, Extra, Data, Text: Pointer;
  Token: Int64;
  I: SizeInt;
begin
  Result := False;
  Meta := PTopazWin32ToastMeta(Metadata);
  if (Meta = nil) or not Win32ToastLoad then
    exit;
  Win32ToastRegisterAppId;
  Meta^.Inputs := AInputs;
  Doc := WinRTInstance('Windows.Data.Xml.Dom.XmlDocument');
  if Doc = nil then
    exit;
  Xml := WinRTQuery(Doc, ToastGuidXmlIO);
  Factory := WinRTFactory('Windows.UI.Notifications.ToastNotification', ToastGuidFactory);
  Toast := nil;
  try
    if (Xml = nil) or (Factory = nil) then
      exit;
    Text := WinRTString(AXml);
    if Text = nil then
      exit;
    I := WinRTCall1(Xml, 6, Text);
    WinRTDeleteString(Text);
    if I < 0 then
      exit;
    if WinRTCall2(Factory, 6, Doc, @Toast) < 0 then
      exit;

    Extra := WinRTQuery(Toast, ToastGuidNotification2);
    if Extra <> nil then begin
      if ATag <> '' then begin
        Text := WinRTString(ATag);
        WinRTCall1(Extra, 6, Text);
        WinRTDeleteString(Text);
      end;
      if AGroup <> '' then begin
        Text := WinRTString(AGroup);
        WinRTCall1(Extra, 8, Text);
        WinRTDeleteString(Text);
      end;
      WinRTRelease(Extra);
    end;

    if AData <> '' then begin
      Extra := WinRTQuery(Toast, ToastGuidNotification4);
      if Extra <> nil then begin
        Inc(Meta^.Sequence);
        Data := Win32ToastData(AData, Meta^.Sequence);
        if Data <> nil then begin
          WinRTCall1(Extra, 7, Data);
          WinRTRelease(Data);
        end;
        WinRTRelease(Extra);
      end;
    end;

    for I := 0 to 2 do begin
      if Meta^.Delegates[I] = nil then
        Meta^.Delegates[I] := Win32ToastNewDelegate(I, Meta^.ID);
      Token := 0;
      case I of
        0: WinRTCall2(Toast, 11, Meta^.Delegates[I], @Token);
        1: WinRTCall2(Toast, 9, Meta^.Delegates[I], @Token);
        2: WinRTCall2(Toast, 13, Meta^.Delegates[I], @Token);
      end;
    end;

    Notifier := Win32ToastNotifier;
    if Notifier = nil then
      exit;
    Result := WinRTCall1(Notifier, 6, Toast) >= 0;
    WinRTRelease(Notifier);
    if Result then begin
      WinRTRelease(Meta^.Toast);
      Meta^.Toast := Toast;
      Toast := nil;
    end;
  finally
    WinRTRelease(Toast);
    WinRTRelease(Factory);
    WinRTRelease(Xml);
    WinRTRelease(Doc);
  end;
end;

function TTopazUIToast.Update(const AData, ATag, AGroup: UnicodeString): Boolean;
var
  Meta: PTopazWin32ToastMeta;
  Notifier, Notifier2, Data, Tag, Group: Pointer;
  Outcome: LongInt;
begin
  Result := False;
  Meta := PTopazWin32ToastMeta(Metadata);
  if (Meta = nil) or not Win32ToastLoad then
    exit;
  Notifier := Win32ToastNotifier;
  if Notifier = nil then
    exit;
  Notifier2 := WinRTQuery(Notifier, ToastGuidNotifier2);
  if Notifier2 <> nil then begin
    Inc(Meta^.Sequence);
    Data := Win32ToastData(AData, Meta^.Sequence);
    Tag := WinRTString(ATag);
    Group := WinRTString(AGroup);
    Outcome := 0;
    if (Data <> nil) and (Tag <> nil) and (Group <> nil) then
      Result := (WinRTCall4(Notifier2, 6, Data, Tag, Group, @Outcome) >= 0) and (Outcome = 0);
    if Tag <> nil then
      WinRTDeleteString(Tag);
    if Group <> nil then
      WinRTDeleteString(Group);
    WinRTRelease(Data);
    WinRTRelease(Notifier2);
  end;
  WinRTRelease(Notifier);
end;

procedure TTopazUIToast.Hide;
var
  Meta: PTopazWin32ToastMeta;
  Notifier: Pointer;
begin
  Meta := PTopazWin32ToastMeta(Metadata);
  if (Meta = nil) or (Meta^.Toast = nil) or not Win32ToastLoad then
    exit;
  Notifier := Win32ToastNotifier;
  if Notifier <> nil then begin
    WinRTCall1(Notifier, 7, Meta^.Toast);
    WinRTRelease(Notifier);
  end;
end;
