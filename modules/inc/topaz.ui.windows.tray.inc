{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}


type
  PTopazWin32NotifyIcon = ^TTopazWin32NotifyIcon;

  { TTopazWin32NotifyIcon }

  TTopazWin32NotifyIcon = record
    cbSize: DWORD;
    hWnd: HWND;
    uID: UINT;
    uFlags: UINT;
    uCallbackMessage: UINT;
    hIcon: HICON;
    szTip: array[0..127] of WideChar;
    dwState: DWORD;
    dwStateMask: DWORD;
    szInfo: array[0..255] of WideChar;
    uTimeoutOrVersion: UINT;
    szInfoTitle: array[0..63] of WideChar;
    dwInfoFlags: DWORD;
    guidItem: TGUID;
    hBalloonIcon: HICON;
  end;

  PTopazWin32TrayMeta = ^TTopazWin32TrayMeta;

  { TTopazWin32TrayMeta }

  TTopazWin32TrayMeta = record
    ID: UINT;
    Added: Boolean;
    Transient: Boolean;
    Icon: HICON;
    OwnsIcon: Boolean;
    BalloonIcon: HICON;
    Pending: Boolean;
  end;

const
  TOPAZ_TRAY_CLASS: PWideChar = 'TopazTrayEndpoint';
  TOPAZ_TRAY_MESSAGE = WM_APP + 118;
  TOPAZ_TOAST_MESSAGE = WM_APP + 119;
  TOPAZ_TRAY_TIMER_BASE = 4096;
  TOPAZ_TRAY_TOAST_GUARD = 60000;

  TPZ_NIM_ADD = 0;
  TPZ_NIM_MODIFY = 1;
  TPZ_NIM_DELETE = 2;
  TPZ_NIM_SETVERSION = 4;
  TPZ_NIF_MESSAGE = $01;
  TPZ_NIF_ICON = $02;
  TPZ_NIF_TIP = $04;
  TPZ_NIF_INFO = $10;
  TPZ_NIF_SHOWTIP = $80;
  TPZ_NIIF_USER = $04;
  TPZ_NIIF_LARGE_ICON = $20;
  TPZ_NOTIFYICON_VERSION_4 = 4;
  TPZ_NIN_SELECT = WM_USER + 0;
  TPZ_NIN_BALLOONHIDE = WM_USER + 3;
  TPZ_NIN_BALLOONTIMEOUT = WM_USER + 4;
  TPZ_NIN_BALLOONUSERCLICK = WM_USER + 5;
  TPZ_NIN_KEYSELECT = WM_USER + 1;

function Win32ShellNotify(AMessage: DWORD; AData: PTopazWin32NotifyIcon): BOOL; stdcall;
  external 'shell32.dll' name 'Shell_NotifyIconW';

var
  Win32Trays: array of PTopazUITray;
  Win32TrayWindow: HWND = 0;
  Win32TrayNextID: UINT = 0;
  Win32TaskbarCreated: UINT = 0;

function Win32TrayMeta(ATray: PTopazUITray): PTopazWin32TrayMeta; inline;
begin
  Result := PTopazWin32TrayMeta(ATray^.Metadata);
end;

function Win32FindTray(AID: UINT): PTopazUITray;
var
  I: SizeInt;
begin
  for I := 0 to High(Win32Trays) do
    if Win32TrayMeta(Win32Trays[I])^.ID = AID then
      exit(Win32Trays[I]);
  Result := nil;
end;

procedure Win32TrayCopy(const ASource: UnicodeString; ATarget: PWideChar; ACapacity: SizeInt);
var
  Count: SizeInt;
begin
  Count := Length(ASource);
  if Count > ACapacity - 1 then
    Count := ACapacity - 1;
  if Count > 0 then
    Move(PWideChar(ASource)^, ATarget^, Count * SizeOf(WideChar));
  ATarget[Count] := #0;
end;

procedure Win32TrayFill(ATray: PTopazUITray; out AData: TTopazWin32NotifyIcon);
begin
  FillChar(AData, SizeOf(AData), 0);
  AData.cbSize := SizeOf(AData);
  AData.hWnd := Win32TrayWindow;
  AData.uID := Win32TrayMeta(ATray)^.ID;
  AData.uFlags := TPZ_NIF_MESSAGE or TPZ_NIF_ICON or TPZ_NIF_TIP or TPZ_NIF_SHOWTIP;
  AData.uCallbackMessage := TOPAZ_TRAY_MESSAGE;
  AData.hIcon := Win32TrayMeta(ATray)^.Icon;
  Win32TrayCopy(ATray^.Tooltip, @AData.szTip[0], Length(AData.szTip));
end;

function Win32TrayAdd(ATray: PTopazUITray): Boolean;
var
  Data: TTopazWin32NotifyIcon;
  Meta: PTopazWin32TrayMeta;
begin
  Meta := Win32TrayMeta(ATray);
  if Meta^.Added then
    exit(True);
  Win32TrayFill(ATray, Data);
  Result := Win32ShellNotify(TPZ_NIM_ADD, @Data);
  if not Result then
    exit;
  Data.uTimeoutOrVersion := TPZ_NOTIFYICON_VERSION_4;
  Win32ShellNotify(TPZ_NIM_SETVERSION, @Data);
  Meta^.Added := True;
end;

procedure Win32TrayRemove(ATray: PTopazUITray);
var
  Data: TTopazWin32NotifyIcon;
  Meta: PTopazWin32TrayMeta;
begin
  Meta := Win32TrayMeta(ATray);
  if not Meta^.Added then
    exit;
  Win32TrayFill(ATray, Data);
  Win32ShellNotify(TPZ_NIM_DELETE, @Data);
  Meta^.Added := False;
  Meta^.Transient := False;
  Meta^.Pending := False;
  if Win32TrayWindow <> 0 then
    KillTimer(Win32TrayWindow, TOPAZ_TRAY_TIMER_BASE + Meta^.ID);
end;

procedure Win32TrayReleaseIcon(AMeta: PTopazWin32TrayMeta);
begin
  if AMeta^.OwnsIcon and (AMeta^.Icon <> 0) then
    DestroyIcon(AMeta^.Icon);
  AMeta^.Icon := 0;
  AMeta^.OwnsIcon := False;
end;

procedure Win32TrayResolveIcon(ATray: PTopazUITray);
var
  Meta: PTopazWin32TrayMeta;
  Fresh: HICON;
begin
  Meta := Win32TrayMeta(ATray);
  Fresh := 0;
  if ATray^.Icon <> nil then
    Fresh := Win32ImageIconEx(ATray^.Icon.Handle, GetSystemMetrics(SM_CXSMICON),
      GetSystemMetrics(SM_CYSMICON), False, 0, 0);
  Win32TrayReleaseIcon(Meta);
  if Fresh <> 0 then begin
    Meta^.Icon := Fresh;
    Meta^.OwnsIcon := True;
  end else if IsTopazApplicationInitialized and
    (TopazApplication^.FIconHandle <> nil) then
    Meta^.Icon := HICON(PtrUInt(TopazApplication^.FIconHandle))
  else
    Meta^.Icon := LoadIconW(0, PWideChar(PtrUInt(32512)));
end;

procedure Win32TrayDispose(ATray: PTopazUITray);
var
  I: SizeInt;
begin
  Win32TrayRemove(ATray);
  for I := 0 to High(Win32Trays) do
    if Win32Trays[I] = ATray then begin
      Delete(Win32Trays, I, 1);
      break;
    end;
  Win32TrayReleaseIcon(Win32TrayMeta(ATray));
  if Win32TrayMeta(ATray)^.BalloonIcon <> 0 then
    DestroyIcon(Win32TrayMeta(ATray)^.BalloonIcon);
  Dispose(Win32TrayMeta(ATray));
  ATray^.Metadata := nil;
end;

procedure Win32TrayShowMenu(ATray: PTopazUITray);
var
  Meta: PTopazWin32MenuMeta;
  Cursor: TPoint;
  Cmd: LongInt;
begin
  if (ATray^.Menu = nil) or (Win32TrayWindow = 0) then
    exit;
  ATray^.Menu^.Rebuild;
  Meta := PTopazWin32MenuMeta(ATray^.Menu^.Metadata);
  if (Meta = nil) or (Meta^.Menu = 0) then
    exit;
  GetCursorPos(Cursor);
  SetForegroundWindow(Win32TrayWindow);
  Cmd := LongInt(TrackPopupMenuEx(Meta^.Menu, TPM_RETURNCMD or TPM_RIGHTBUTTON or
    TPM_BOTTOMALIGN, Cursor.X, Cursor.Y, Win32TrayWindow, nil));
  PostMessageW(Win32TrayWindow, WM_NULL, 0, 0);
  if Cmd > 0 then
    Win32RunMenuCommand(ATray^.Menu^.Metadata, Cmd);
end;

procedure Win32TrayFire(ATray: PTopazUITray; const AName: UnicodeString);
var
  Event: TTopazUIEvent;
  Cursor: TPoint;
begin
  Event := TTopazUIEvent.Create(uieClick, ATray);
  GetCursorPos(Cursor);
  Event.GlobalPosition := Cursor;
  Event.LocalPosition := Cursor;
  Event.Text := AName;
  ATray^.Handlers.Fire(AName, @Event);
end;

procedure Win32TrayToastEnded(ATray: PTopazUITray; const AName: UnicodeString);
var
  Meta: PTopazWin32TrayMeta;
begin
  Meta := Win32TrayMeta(ATray);
  Meta^.Pending := False;
  try
    Win32TrayFire(ATray, AName);
  finally
    if Meta^.Transient and not Meta^.Pending then
      Win32TrayRemove(ATray);
  end;
end;

procedure Win32TrayDispatch(ATray: PTopazUITray; ACode: UINT);
begin
  case ACode of
    TPZ_NIN_SELECT, TPZ_NIN_KEYSELECT:
      Win32TrayFire(ATray, 'click');
    WM_LBUTTONDBLCLK:
      Win32TrayFire(ATray, 'dblclick');
    WM_CONTEXTMENU:
      begin
        Win32TrayFire(ATray, 'contextmenu');
        Win32TrayShowMenu(ATray);
      end;
    TPZ_NIN_BALLOONUSERCLICK:
      begin
        Win32TrayMeta(ATray)^.Pending := False;
        Win32TrayFire(ATray, 'toastclick');
        Win32TrayToastEnded(ATray, 'toastclose');
      end;
    TPZ_NIN_BALLOONTIMEOUT, TPZ_NIN_BALLOONHIDE:
      if Win32TrayMeta(ATray)^.Pending then
        Win32TrayToastEnded(ATray, 'toastclose');
  end;
end;

procedure Win32TrayReport(const AMessage: UnicodeString);
begin
  if IsTopazApplicationInitialized then
    TopazApplication^.ReportError(AMessage, 'Tray icon', 'Exception');
end;

procedure Win32ToastDrain; forward;

function Win32TrayCallback(AHandle: HWND; AMessage: UINT; AWParam: WPARAM;
  ALParam: LPARAM): LRESULT; stdcall;
var
  Tray: PTopazUITray;
  I: SizeInt;
begin
  if AMessage = TOPAZ_TRAY_MESSAGE then begin
    Tray := Win32FindTray(UINT(HIWORD(DWORD(ALParam))));
    if Tray <> nil then
      try
        Win32TrayDispatch(Tray, UINT(LOWORD(DWORD(ALParam))));
      except
        on E: Exception do
          Win32TrayReport(TopazUTF8Decode(E.Message));
      end;
    exit(0);
  end;
  if AMessage = TOPAZ_TOAST_MESSAGE then begin
    Win32ToastDrain;
    exit(0);
  end;
  if (AMessage = WM_TIMER) and (AWParam >= TOPAZ_TRAY_TIMER_BASE) then begin
    KillTimer(AHandle, AWParam);
    Tray := Win32FindTray(UINT(AWParam - TOPAZ_TRAY_TIMER_BASE));
    if (Tray <> nil) and Win32TrayMeta(Tray)^.Transient then
      try
        Win32TrayToastEnded(Tray, 'toastclose');
      except
        on E: Exception do
          Win32TrayReport(TopazUTF8Decode(E.Message));
      end;
    exit(0);
  end;
  if (Win32TaskbarCreated <> 0) and (AMessage = Win32TaskbarCreated) then begin
    for I := 0 to High(Win32Trays) do
      if Win32TrayMeta(Win32Trays[I])^.Added then begin
        Win32TrayMeta(Win32Trays[I])^.Added := False;
        Win32TrayAdd(Win32Trays[I]);
      end;
    exit(0);
  end;
  Result := DefWindowProcW(AHandle, AMessage, AWParam, ALParam);
end;

function Win32EnsureTrayWindow: Boolean;
var
  Cls: WNDCLASSEXW;
begin
  if Win32TrayWindow <> 0 then
    exit(True);
  FillChar(Cls, SizeOf(Cls), 0);
  Cls.cbSize := SizeOf(Cls);
  Cls.lpszClassName := TOPAZ_TRAY_CLASS;
  Cls.hInstance := HINSTANCE;
  Cls.lpfnWndProc := @Win32TrayCallback;
  RegisterClassExW(Cls);
  Win32TrayWindow := CreateWindowExW(WS_EX_TOOLWINDOW, TOPAZ_TRAY_CLASS, '',
    WS_POPUP, 0, 0, 0, 0, 0, 0, HINSTANCE, nil);
  Win32TaskbarCreated := RegisterWindowMessageW('TaskbarCreated');
  Result := Win32TrayWindow <> 0;
end;

function TopazUIWorkArea: TRect;
begin
  if not SystemParametersInfoW(SPI_GETWORKAREA, 0, @Result, 0) then
    Result := TRect.Create(0, 0, GetSystemMetrics(SM_CXSCREEN), GetSystemMetrics(SM_CYSCREEN));
end;

{ TTopazUITray }

procedure TTopazUITray.Init;
var
  Meta: PTopazWin32TrayMeta;
begin
  Win32EnsureTrayWindow;
  New(Meta);
  FillChar(Meta^, SizeOf(Meta^), 0);
  Inc(Win32TrayNextID);
  Meta^.ID := Win32TrayNextID;
  Metadata := Meta;
  Tooltip := '';
  Icon := nil;
  Menu := nil;
  Visible := False;
  Handlers := Default(TTopazUIEventHandlers);
  Insert(@Self, Win32Trays, Length(Win32Trays));
  Win32TrayResolveIcon(@Self);
end;

procedure TTopazUITray.Done;
begin
  if Metadata = nil then
    exit;
  Win32TrayDispose(@Self);
  Handlers.Clear;
  if Menu <> nil then begin
    Menu^.ReleaseReference;
    Menu := nil;
  end;
  if Icon <> nil then begin
    Icon.ReleaseReference;
    Icon := nil;
  end;
end;

procedure TTopazUITray.Update;
var
  Data: TTopazWin32NotifyIcon;
  Meta: PTopazWin32TrayMeta;
begin
  Meta := Win32TrayMeta(@Self);
  if Visible then begin
    if not Meta^.Added then
      Win32TrayAdd(@Self)
    else begin
      Win32TrayFill(@Self, Data);
      Win32ShellNotify(TPZ_NIM_MODIFY, @Data);
    end;
    Meta^.Transient := False;
  end else if Meta^.Added and not Meta^.Transient then
    Win32TrayRemove(@Self);
end;

procedure TTopazUITray.SetIcon(AImage: TTopazUIGraphic);
begin
  if AImage <> nil then
    AImage.AddReference;
  if Icon <> nil then
    Icon.ReleaseReference;
  Icon := AImage;
  Win32TrayResolveIcon(@Self);
  Update;
end;

procedure TTopazUITray.SetMenu(AMenu: PTopazUIContextMenu);
begin
  if AMenu = Menu then
    exit;
  if AMenu <> nil then
    AMenu^.AddReference;
  if Menu <> nil then
    Menu^.ReleaseReference;
  Menu := AMenu;
end;

function TTopazUITray.Notify(const ATitle, AText: UnicodeString; AKind,
  ATimeout: Integer; AImage: TTopazUIGraphic): Boolean;
var
  Data: TTopazWin32NotifyIcon;
  Meta: PTopazWin32TrayMeta;
  Added: Boolean;
begin
  Meta := Win32TrayMeta(@Self);
  Added := Meta^.Added;
  if not Added then begin
    if not Win32TrayAdd(@Self) then
      exit(False);
    Meta^.Transient := True;
  end;

  Win32TrayFill(@Self, Data);
  Data.uFlags := TPZ_NIF_INFO;
  Win32TrayCopy(ATitle, @Data.szInfoTitle[0], Length(Data.szInfoTitle));
  Win32TrayCopy(AText, @Data.szInfo[0], Length(Data.szInfo));
  if ATimeout < 1000 then
    ATimeout := 1000;
  Data.uTimeoutOrVersion := ATimeout;
  if AKind < 0 then
    AKind := 0;
  if AKind > 3 then
    AKind := 3;
  Data.dwInfoFlags := DWORD(AKind);

  if Meta^.BalloonIcon <> 0 then begin
    DestroyIcon(Meta^.BalloonIcon);
    Meta^.BalloonIcon := 0;
  end;
  if AImage <> nil then begin
    Meta^.BalloonIcon := Win32ImageIconEx(AImage.Handle, 64, 64, False, 0, 0);
    if Meta^.BalloonIcon <> 0 then begin
      Data.hBalloonIcon := Meta^.BalloonIcon;
      Data.dwInfoFlags := TPZ_NIIF_USER or TPZ_NIIF_LARGE_ICON;
    end;
  end;

  Result := Win32ShellNotify(TPZ_NIM_MODIFY, @Data);
  if Result then begin
    Meta^.Pending := True;
    SetTimer(Win32TrayWindow, TOPAZ_TRAY_TIMER_BASE + Meta^.ID,
      TOPAZ_TRAY_TOAST_GUARD, nil);
  end else if Meta^.Transient then
    Win32TrayRemove(@Self);
end;
