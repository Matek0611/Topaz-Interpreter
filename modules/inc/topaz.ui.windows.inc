{ Windows Forms }

{$define D3D12_HEADER_ONLY}
{$i topaz.gpu.d3d12.inc}

type

  { tagMonitorInfo }

  tagMonitorInfo = record
    cbSize: DWord;
    rcMonitor: TRect;
    rcWork: TRect;
    dwFlags: DWord;
  end;

  PMonitorInfo = ^TMonitorInfo;
  TMonitorInfo = tagMonitorInfo;

  { tagMonitorInfoExW }

  tagMonitorInfoExW = record
    cbSize: DWord;
    rcMonitor: TRect;
    rcWork: TRect;
    dwFlags: DWord;
    szDevice: array[0..CCHDEVICENAME - 1] of WideChar;
  end;

  PMonitorInfoExW = ^TMonitorInfoExW;
  TMonitorInfoExW = tagMonitorInfoExW;

  { TOUCHINPUT }

  TOUCHINPUT = record
    x: Integer;
    y: Integer;
    hSource: THandle;
    dwID: DWORD;
    dwFlags: DWORD;
    dwMask: DWORD;
    dwTime: DWORD;
    dwExtraInfo: ULONG_PTR;
    cxContact: DWORD;
    cyContact: DWORD;
  end;

  PTOUCHINPUT = ^TOUCHINPUT;

  { TPOINTER_INFO }

  TPOINTER_INFO = record
    pointerType: UINT;
    pointerId: UINT32;
    frameId: UINT32;
    pointerFlags: UINT;
    sourceDevice: THandle;
    hwndTarget: HWND;
    ptPixelLocation: TPoint;
    ptHimetricLocation: TPoint;
    ptPixelLocationRaw: TPoint;
    ptHimetricLocationRaw: TPoint;
    dwTime: DWORD;
    historyCount: UINT32;
    inputData: INT32;
    dwKeyStates: DWORD;
    PerformanceCount: UINT64;
    ButtonChangeType: UINT;
  end;

  PPOINTER_INFO = ^TPOINTER_INFO;

  { TPOINTER_TOUCH_INFO }

  TPOINTER_TOUCH_INFO = record
    pointerInfo: TPOINTER_INFO;
    touchFlags: UINT;
    touchMask: UINT;
    rcContact: TRect;
    rcContactRaw: TRect;
    orientation: UINT32;
    pressure: UINT32;
  end;

  PPOINTER_TOUCH_INFO = ^TPOINTER_TOUCH_INFO;

  { GESTUREINFO }

  GESTUREINFO = record
    cbSize: UINT;
    dwFlags: DWORD;
    dwID: DWORD;
    hwndTarget: HWND;
    ptsLocation: POINTS;
    dwInstanceID: DWORD;
    dwSequenceID: DWORD;
    ullArguments: ULONGLONG;
    cbExtraArgs: UINT;
  end;

  PGESTUREINFO = ^GESTUREINFO;

  { GESTURECONFIG }

  GESTURECONFIG = record
    dwID: DWORD;
    dwWant: DWORD;
    dwBlock: DWORD;
  end;

  PGESTURECONFIG = ^GESTURECONFIG;

var
  GetDpiForWindow: function (AHandle: HWND): UINT; stdcall;
  MonitorFromWindow: function (AHandle: HWND; AFlags: DWORD): HMONITOR; stdcall;
  GetMonitorInfo: function (AMonitor: HMONITOR; AInfo: Pointer): BOOL; stdcall;
  IsTouchWindow: function (AHandle: HWND; AFlags: PULONG): BOOL; stdcall;
  RegisterTouchWindow: function (AHandle: HWND; AFlags: ULONG): BOOL; stdcall;
  UnregisterTouchWindow: function (AHandle: HWND): BOOL; stdcall;
  GetTouchInputInfo: function (hTouchInput: THandle; cInputs: UINT; pInputs: PTOUCHINPUT; cbSize: Integer): BOOL; stdcall;
  CloseTouchInputHandle: function (hTouchInput: THandle): BOOL; stdcall;
  GetPointerFrameTouchInfo: function (pointerId: UINT32; var pointerCount: UINT32; touchInfo: PPOINTER_TOUCH_INFO): BOOL; stdcall;
  GetGestureInfo: function (hGestureInfo: THandle; var pGestureInfo: GESTUREINFO): BOOL; stdcall;
  CloseGestureInfoHandle: function (hGestureInfo: THandle): BOOL; stdcall;
  SetGestureConfig: function (AHandle: HWND; dwReserved: DWORD; cIDs: UINT; var pGestureConfig: GESTURECONFIG; cbSize: UINT): BOOL; stdcall;

const
  WIN_CLICK_TIMER_ID = $CC0CC0CC;

  MONITOR_DEFAULTTONULL = 0;
  MONITOR_DEFAULTTOPRIMARY = 1;
  MONITOR_DEFAULTTONEAREST = 2;

  WM_TOUCH = $0240;
  WM_POINTERCAPTURECHANGED = $024C;
  WM_POINTERDOWN = $0246;
  WM_POINTERUPDATE = $0245;
  WM_POINTERUP = $0247;
  WM_POINTERENTER = $0249;
  WM_POINTERLEAVE = $024A;
  WM_TABLET_QUERYSYSTEMGESTURESTATUS = $02CC;

  TOUCHEVENTF_MOVE = $0001;
  TOUCHEVENTF_DOWN = $0002;
  TOUCHEVENTF_UP = $0004;

  PT_POINTER = 1;
  PT_TOUCH = 2;
  PT_PEN = 3;

  POINTER_FLAG_DOWN = $00010000;
  POINTER_FLAG_UPDATE = $00020000;
  POINTER_FLAG_UP = $00040000;
  POINTER_FLAG_CANCELED = $000008000;

  TABLET_ROTATE_GESTURE_ENABLE = $02000000;
  GC_ALLGESTURES = $00000001;

  GID_BEGIN = 1;
  GID_END = 2;
  GID_ZOOM = 3;
  GID_PAN = 4;
  GID_ROTATE = 5;
  GID_TWOFINGERTAP = 6;
  GID_PRESSANDTAP = 7;

  TOPAZ_WND_CLASS_NAME: PWideChar = 'TopazWindowClass';

  TOPAZ_WND_BORDER_STYLE_BASE = WS_CLIPCHILDREN or WS_CLIPSIBLINGS;
  TOPAZ_WND_BORDER_STYLES_MASK = WS_OVERLAPPED or WS_THICKFRAME or WS_CAPTION or WS_POPUP or WS_BORDER;
  TOPAZ_WND_BORDER_STYLES: array[TTopazUIWindowBorderStyle] of DWORD = (
    WS_OVERLAPPED or WS_THICKFRAME or WS_CAPTION,
    WS_POPUP or WS_BORDER or WS_CAPTION,
    WS_OVERLAPPED or WS_BORDER or WS_CAPTION,
    WS_POPUP
  );
  TOPAZ_WND_BORDER_EX_STYLE_BASE = 0;
  TOPAZ_WND_BORDER_EX_STYLES_MASK = WS_EX_DLGMODALFRAME or WS_EX_WINDOWEDGE or WS_EX_TOOLWINDOW;
  TOPAZ_WND_BORDER_EX_STYLES: array[TTopazUIWindowBorderStyle] of DWORD = (
    0,
    WS_EX_DLGMODALFRAME or WS_EX_WINDOWEDGE,
    WS_EX_TOOLWINDOW,
    0
  );


function TopazToColorRef(AColor: TTopazUIColor): TCOLORREF; inline;
begin
  AColor := AColor shr 8;
  Result := (AColor shr 16) or (AColor and $FF00) or ((AColor and $FF) shl 16);
end;

function DescaleValue(AHandle: HWND; AValue: Double): Double;
begin
  Result := AValue;

  if Assigned(GetDpiForWindow) then
    Result := 96 / GetDpiForWindow(AHandle) * AValue;
end;

function IsWindowMaximized(AHandle: HWND): Boolean;
var
  plc: WINDOWPLACEMENT;
begin
  FillChar(plc{%H-}, SizeOf(plc), 0);
  plc.length := SizeOf(plc);

  Result := GetWindowPlacement(AHandle, plc) and (plc.showCmd = SW_SHOWMAXIMIZED);
end;

procedure WindowFrameChanged(AHandle: HWND);
var
  wrect: TRect;
begin
  GetWindowRect(AHandle, wrect{%H-});
  SetWindowPos(AHandle, 0, wrect.Left, wrect.Top,
    wrect.Right - wrect.Left, wrect.Bottom - wrect.Top,
    SWP_FRAMECHANGED or SWP_NOMOVE or SWP_NOSIZE);
end;

procedure UpdateWindowStyle(AHandle: HWND; AStyle, AStyleMask: LONG_PTR);
var
  CurrentStyle,
  NewStyle: LONG_PTR;
begin
  CurrentStyle := GetWindowLongPtrW(AHandle, GWL_STYLE);
  NewStyle := (AStyle and AStyleMask) or (CurrentStyle and (not AStyleMask));
  SetWindowLongPtrW(AHandle, GWL_STYLE, NewStyle);
end;

procedure UpdateWindowExStyle(AHandle: HWND; AStyle, AStyleMask: LONG_PTR);
var
  CurrentStyle,
  NewStyle: LONG_PTR;
begin
  CurrentStyle := GetWindowLongPtrW(AHandle, GWL_EXSTYLE);
  NewStyle := (AStyle and AStyleMask) or (CurrentStyle and (not AStyleMask));
  SetWindowLongPtrW(AHandle, GWL_EXSTYLE, NewStyle);
end;

type

  TTopazWin32GestureState = record
  public
    ZoomStartDistance: UINT;
    LastZoomDistance: UINT;
    RotationStartAngle: Double;
    LastRotationAngle: Double;
  end;

  { TTopazWin32WindowMetadata }

  TTopazWin32WindowMetadata = packed record
  public
    GestureState: TTopazWin32GestureState;
    ClickCount: UInt16;
  public
    procedure Init;
  end;

  PTopazWin32WindowMetadata = ^TTopazWin32WindowMetadata;

procedure TTopazWin32WindowMetadata.Init;
begin
  FillChar(GestureState, SizeOf(GestureState), 0);
  ClickCount := 0;
end;

function TopazWindowCallback(AHandle: HWND; AMessage: UINT; AWParam: WPARAM; ALParam: LPARAM): LRESULT; stdcall;
const
  DC_BRUSH = 18;
  DC_PEN = 19;
var
  Self: PTopazUIWindow = nil;
  i: SizeInt;
  pstruct: TPAINTSTRUCT;
  hd: HDC;
  bgbrush: HBRUSH;
  padding: LongInt;
  ncparams: PNCCALCSIZEPARAMS;
  sframe: TSize;
  wrect: TRect;
  obrush: HGDIOBJ;
  EventEx: TTopazUIEvent;
  fullexit: Boolean;
  ginfo: GESTUREINFO;
  tpointerscount: UINT32 = 100;
  tinputs: array of TOUCHINPUT = nil;
  tpointers: array[0..99] of TPOINTER_TOUCH_INFO;

  procedure UpdateEventMousePosition;
  begin
    if GetCursorPos(EventEx.GlobalPosition) then begin
      Self^.MousePosition := EventEx.GlobalPosition;
      ScreenToClient(AHandle, Self^.MousePosition);
    end else begin
      Self^.MousePosition := TPoint.Create(-1, -1);
      EventEx.GlobalPosition := Self^.MousePosition;
    end;
    EventEx.LocalPosition := Self^.MousePosition;
  end;

begin
  if AMessage = WM_CREATE then begin
    Self := {%H-}PCREATESTRUCT(ALParam)^.lpCreateParams;
    SetWindowLongPtrW(AHandle, GWLP_USERDATA, {%H-}LONG_PTR(Self));
  end else Self := {%H-}PTopazUIWindow(GetWindowLongPtrW(AHandle, GWLP_USERDATA));

  case AMessage of
    WM_CREATE: begin
      Self^.Base.SendEvent(TTopazUIEvent.Create(uieCreate, Self));
      WindowFrameChanged(AHandle);
    end;
    WM_DESTROY: begin
      Self^.Base.SendEvent(TTopazUIEvent.Create(uieDestroy, Self));

      fullexit := not Assigned(Self) or not Assigned(Self^.Application) or (Length(Self^.Application^.Windows) <= 1);

      if Assigned(Self) and Assigned(Self^.Application) then
        Self^.Application^.RemoveWindow(Self);

      if fullexit then
        PostQuitMessage(0);

      exit(0);
    end;
    WM_CLOSE: begin
      fullexit := true;

      if not Self^.Base.SendEvent(TTopazUIEvent.Create(uieCloseQuery, Self, @fullexit)) or fullexit then
        DestroyWindow(Self^.Base.Handle);

      exit(0);
    end;
    WM_ERASEBKGND:
      exit(1);
    WM_PAINT: if Assigned(Self) then begin
      hd := BeginPaint(AHandle, pstruct{%H-});
      obrush := SelectObject(hd, GetStockObject(DC_BRUSH));

      if (weBlur in Self^.Effects) and Self^.Color.HasTransparency then begin
        bgbrush := GetStockObject(BLACK_BRUSH);
        FillRect(hd, pstruct.rcPaint, bgbrush);
      end else begin
        bgbrush := CreateSolidBrush(TopazToColorRef(Self^.Color));
        FillRect(hd, pstruct.rcPaint, bgbrush);
        DeleteObject(bgbrush);
      end;

      if (Self^.Border.Style <> wbsPlain) and Assigned(Self^.Application) then begin
        bgbrush := GetStockObject(BLACK_BRUSH);
        FillRect(hd, TRect.Create(pstruct.rcPaint.Left, pstruct.rcPaint.Top, pstruct.rcPaint.Right, pstruct.rcPaint.Top + Self^.ScaleValue(Self^.Base.Box.Padding.Top)), bgbrush);
        FillRect(hd, TRect.Create(pstruct.rcPaint.Left, pstruct.rcPaint.Bottom - Self^.ScaleValue(Self^.Base.Box.Padding.Bottom), pstruct.rcPaint.Right, pstruct.rcPaint.Bottom), bgbrush);
        FillRect(hd, TRect.Create(pstruct.rcPaint.Left, pstruct.rcPaint.Top, pstruct.rcPaint.Left + Self^.ScaleValue(Self^.Base.Box.Padding.Left), pstruct.rcPaint.Bottom), bgbrush);
        FillRect(hd, TRect.Create(pstruct.rcPaint.Right - Self^.ScaleValue(Self^.Base.Box.Padding.Right), pstruct.rcPaint.Top, pstruct.rcPaint.Right, pstruct.rcPaint.Bottom), bgbrush);
      end;

      SelectObject(hd, obrush);
      EndPaint(AHandle, pstruct);

      Self^.Base.SendEvent(TTopazUIEvent.Create(uiePaint, Self));
    end;
    WM_NCCALCSIZE:
    if (AWParam <> 0) and Assigned(Self) and (Self^.Border.Style <> wbsPlain) and (not Self^.Titlebar.Visible) then begin
      padding := Self^.ScaleValue(GetSystemMetrics(SM_CXPADDEDBORDER));
      ncparams := {%H-}PNCCALCSIZEPARAMS(ALParam);
      sframe := TSize.Create(
        Self^.ScaleValue(GetSystemMetrics(SM_CXFRAME)),
        Self^.ScaleValue(GetSystemMetrics(SM_CYFRAME))
      );

      ncparams^.rgrc[0].Right -= sframe.cx + padding;
      ncparams^.rgrc[0].Left += sframe.cx + padding;
      ncparams^.rgrc[0].Bottom -= sframe.cy + padding;

      if IsWindowMaximized(AHandle) then
        ncparams^.rgrc[0].Top += padding;

      exit(0);
    end;
    WM_NCHITTEST: if Assigned(Self) then begin
      padding := Self^.ScaleValue(GetSystemMetrics(SM_CXPADDEDBORDER));
      Self^.MousePosition := TPoint.Create(GET_X_LPARAM(ALParam), GET_Y_LPARAM(ALParam));
      ScreenToClient(AHandle, Self^.MousePosition);

      if Self^.Base.SendEvent(TTopazUIEvent.Create(uieHitTest, Self, @Result)) then
        exit;

      if (Self^.Border.Style = wbsPlain) or not Self^.Resizeable then
        exit(HTCLIENT)
      else if Self^.Titlebar.Visible then begin
        if (Self^.Base.Box.Padding.Top > 0) and (Self^.MousePosition.Y < Self^.Base.Box.Padding.Top) and (Self^.MousePosition.Y > 0) then
          exit(HTCAPTION)
        else
          exit(DefWindowProcW(AHandle, AMessage, AWParam, ALParam));
      end;

      GetClientRect(AHandle, wrect{%H-});
      wrect.Left += Self^.ScaleValue(Self^.Base.Box.Padding.Left + GetSystemMetrics(SM_CXFRAME));
      wrect.Top += Self^.ScaleValue(Self^.Base.Box.Padding.Top + GetSystemMetrics(SM_CYFRAME));
      wrect.Right -= Self^.ScaleValue(Self^.Base.Box.Padding.Right + GetSystemMetrics(SM_CXFRAME));
      wrect.Bottom -= Self^.ScaleValue(Self^.Base.Box.Padding.Bottom + GetSystemMetrics(SM_CYFRAME));
      wrect.Inflate(-padding, -padding);

      if Self^.MousePosition.X < wrect.Left then begin
        if Self^.MousePosition.Y < wrect.Top then
          exit(HTTOPLEFT)
        else if Self^.MousePosition.Y > wrect.Bottom then
          exit(HTBOTTOMLEFT)
        else
          exit(HTLEFT);
      end else if Self^.MousePosition.X > wrect.Right then begin
        if Self^.MousePosition.Y < wrect.Top then
          exit(HTTOPRIGHT)
        else if Self^.MousePosition.Y > wrect.Bottom then
          exit(HTBOTTOMRIGHT)
        else
          exit(HTRIGHT);
      end else if Self^.MousePosition.Y < wrect.Top then
        exit(HTTOP)
      else if Self^.MousePosition.Y > wrect.Bottom then
        exit(HTBOTTOM)
      else exit(HTCLIENT);
    end;
    WM_NCMOUSEMOVE, WM_MOUSEMOVE: if Assigned(Self) then begin
      EventEx := TTopazUIEvent.Create(uieMouseMove, Self);
      UpdateEventMousePosition;
      Self^.Base.SendEvent(EventEx);
    end;
    WM_SETCURSOR: begin
      SetCursor(LoadCursor(0, IDC_ARROW));

    end;
    WM_MOVE, WM_MOVING: begin
      GetWindowRect(AHandle, wrect);
      InvalidateRect(AHandle, wrect, true);

      Self^.Base.Box.Left := Round(DescaleValue(Self^.Base.Handle, wrect.Left));
      Self^.Base.Box.Top := Round(DescaleValue(Self^.Base.Handle, wrect.Top));

      EventEx := TTopazUIEvent.Create(specialize IfThen<TTopazUIEventType>(AMessage = WM_MOVE, uieMoved, uieMoving), Self);
      EventEx.GlobalOrigin := TPoint.Create(Self^.Base.Box.Left, Self^.Base.Box.Top);
      EventEx.LocalOrigin := EventEx.GlobalOrigin;
      Self^.Base.SendEvent(EventEx);
    end;
    WM_SIZE, WM_SIZING: begin
      GetClientRect(AHandle, wrect);
      InvalidateRect(AHandle, wrect, true);

      Self^.Base.Box.Width := Round(DescaleValue(Self^.Base.Handle, wrect.Width));
      Self^.Base.Box.Height := Round(DescaleValue(Self^.Base.Handle, wrect.Height));

      EventEx := TTopazUIEvent.Create(specialize IfThen<TTopazUIEventType>(AMessage = WM_SIZE, uieResized, uieResizing), Self);
      EventEx.Dimensions := TPoint.Create(Self^.Base.Box.Width, Self^.Base.Box.Height);
      Self^.Base.SendEvent(EventEx);
    end;
    WM_LBUTTONDOWN: begin
      if Assigned(Self) then begin
        Inc(PTopazWin32WindowMetadata(Self^.Base.Metadata)^.ClickCount);
        KillTimer(AHandle, WIN_CLICK_TIMER_ID);
        SetTimer(AHandle, WIN_CLICK_TIMER_ID, GetDoubleClickTime, nil);

        EventEx := TTopazUIEvent.Create(uieClick, Self);
        EventEx.MouseClicks := PTopazWin32WindowMetadata(Self^.Base.Metadata)^.ClickCount;
        UpdateEventMousePosition;
        Self^.Base.SendEvent(EventEx);
      end;


    end;
    WM_TIMER: begin
      if AWParam = WIN_CLICK_TIMER_ID then begin
        KillTimer(AHandle, WIN_CLICK_TIMER_ID);
        PTopazWin32WindowMetadata(Self^.Base.Metadata)^.ClickCount := 0;
      end;


    end;
    WM_TOUCH:
    if Assigned(Self) and (Self^.Base.TouchMode = etmAdvanced) then begin
      EventEx := TTopazUIEvent.Create(uieTouch, Self);
      SetLength(tinputs, AWParam);

      if GetTouchInputInfo(ALParam, AWParam, @tinputs[0], SizeOf(TOUCHINPUT)) then
      try
        SetLength(EventEx.Touches, AWParam);

        for i := 0 to AWParam - 1 do
        with tinputs[i] do begin
          if (dwFlags and TOUCHEVENTF_DOWN) <> 0 then
            EventEx.Touches[i].&Type := ettBegin
          else if (dwFlags and TOUCHEVENTF_MOVE) <> 0 then
            EventEx.Touches[i].&Type := ettUpdate
          else if (dwFlags and TOUCHEVENTF_UP) <> 0 then
            EventEx.Touches[i].&Type := ettEnd
          else EventEx.Touches[i].&Type := ettNone;

          EventEx.Touches[i].ScreenOrigin := TPoint.Create(x, y); // todo fix
        end;
      finally
        CloseTouchInputHandle(ALParam);
      end;

      if (Length(EventEx.Touches) = AWParam) and Self^.Base.SendEvent(EventEx) then
        exit(0);
    end;
    WM_POINTERDOWN, WM_POINTERUPDATE, WM_POINTERUP:
    if Assigned(Self) and (Self^.Base.TouchMode = etmAdvanced)
      and Assigned(GetPointerFrameTouchInfo)
      and GetPointerFrameTouchInfo(AWParam and $FFFF, tpointerscount, @tpointers[0]) then begin

      EventEx := TTopazUIEvent.Create(uieTouch, Self);
      tpointerscount := Min(Length(tpointers), tpointerscount);
      SetLength(EventEx.Touches, tpointerscount);

      for i := 0 to tpointerscount-1 do
      with EventEx.Touches[i] do begin
        if (tpointers[i].pointerInfo.pointerFlags and POINTER_FLAG_DOWN) <> 0 then
          &Type := ettBegin
        else if (tpointers[i].pointerInfo.pointerFlags and POINTER_FLAG_UP) <> 0 then
          &Type := ettEnd
        else if (tpointers[i].pointerInfo.pointerFlags and POINTER_FLAG_UPDATE) <> 0 then
          &Type := ettUpdate
        else if (tpointers[i].pointerInfo.pointerFlags and POINTER_FLAG_CANCELED) <> 0 then
          &Type := ettCancel
        else &Type := ettNone;

        ScreenOrigin := tpointers[i].pointerInfo.ptPixelLocation;
        Radius := TPointF.Create(tpointers[i].rcContact.Width / 2, tpointers[i].rcContact.Height / 2);
        Rotation := tpointers[i].orientation;
        Force := tpointers[i].pressure / 1024;
      end;

      Self^.Base.SendEvent(EventEx);
    end;
    WM_POINTERENTER, WM_POINTERLEAVE:
      exit(0);
    WM_TABLET_QUERYSYSTEMGESTURESTATUS:
      exit(TABLET_ROTATE_GESTURE_ENABLE);
    WM_GESTURE:
    if Assigned(Self) and (Self^.Base.TouchMode = etmSimple) then begin
      EventEx := TTopazUIEvent.Create(uieGesture, Self);
      ZeroMemory(@ginfo, SizeOf(GESTUREINFO));
      ginfo.cbSize := SizeOf(GESTUREINFO);

      if GetGestureInfo(ALParam, ginfo) then
      try
        case ginfo.dwID of
          GID_BEGIN:
            EventEx.Gesture.&Type := egStart;
          GID_END:
            EventEx.Gesture.&Type := egEnd;
          GID_ZOOM: begin
            EventEx.Gesture.&Type := egZoom;
            EventEx.Gesture.Scale := UINT(ginfo.ullArguments) / 100;
          end;
          GID_PAN:
            EventEx.Gesture.&Type := egPan;
          GID_ROTATE: begin
            EventEx.Gesture.&Type := egRotate;
            EventEx.Gesture.Rotation := RadToDeg(SmallInt(ginfo.ullArguments and $FFFF) / 65536);
          end;
          GID_TWOFINGERTAP:
            EventEx.Gesture.&Type := egDoubleTap;
          GID_PRESSANDTAP:
            EventEx.Gesture.&Type := egPressedTap;
        end;
      finally
        CloseGestureInfoHandle(ALParam);
      end;

      if Self^.Base.SendEvent(EventEx) then
        exit(0);
    end;
  end;

  Result := DefWindowProcW(AHandle, AMessage, AWParam, ALParam);
end;

procedure InitializeUI;
var
  wndcls: WNDCLASSEXW;
  icc: TINITCOMMONCONTROLSEX;
  libh: TLibHandle = NilHandle;
begin
  InitDwmLibrary;

  FillChar(icc{%H-}, SizeOf(icc), 0);
  icc.dwSize := SizeOf(icc);
  icc.dwICC := ICC_LISTVIEW_CLASSES or ICC_TREEVIEW_CLASSES or ICC_BAR_CLASSES
    or ICC_TAB_CLASSES or ICC_UPDOWN_CLASS or ICC_PROGRESS_CLASS
    or ICC_HOTKEY_CLASS or ICC_ANIMATE_CLASS or ICC_DATE_CLASSES
    or ICC_USEREX_CLASSES or ICC_COOL_CLASSES or ICC_INTERNET_CLASSES
    or ICC_PAGESCROLLER_CLASS or ICC_NATIVEFNTCTL_CLASS or ICC_STANDARD_CLASSES
    or ICC_LINK_CLASS;
  InitCommonControlsEx(icc);

  FillChar(wndcls{%H-}, SizeOf(WNDCLASSEXW), 0);
  wndcls.cbSize := SizeOf(WNDCLASSEXW);
  wndcls.lpszClassName := TOPAZ_WND_CLASS_NAME;
  wndcls.style := CS_HREDRAW or CS_VREDRAW;
  wndcls.hbrBackground := GetStockObject(WHITE_BRUSH);
  wndcls.lpfnWndProc := @TopazWindowCallback;
  RegisterClassExW(wndcls);

  libh := GetModuleHandleW(user32);
  if libh <> NilHandle then begin
    Pointer(GetDpiForWindow) := GetProcAddress(libh, 'GetDpiForWindow');
    Pointer(MonitorFromWindow) := GetProcAddress(libh, 'MonitorFromWindow');
    Pointer(GetMonitorInfo) := GetProcAddress(libh, 'GetMonitorInfoW');
    Pointer(IsTouchWindow) := GetProcAddress(libh, 'IsTouchWindow');
    Pointer(RegisterTouchWindow) := GetProcAddress(libh, 'RegisterTouchWindow');
    Pointer(UnregisterTouchWindow) := GetProcAddress(libh, 'UnregisterTouchWindow');
    Pointer(GetTouchInputInfo) := GetProcAddress(libh, 'GetTouchInputInfo');
    Pointer(CloseTouchInputHandle) := GetProcAddress(libh, 'CloseTouchInputHandle');
    Pointer(GetPointerFrameTouchInfo) := GetProcAddress(libh, 'GetPointerFrameTouchInfo');
    Pointer(GetGestureInfo) := GetProcAddress(libh, 'GetGestureInfo');
    Pointer(CloseGestureInfoHandle) := GetProcAddress(libh, 'CloseGestureInfoHandle');
    Pointer(SetGestureConfig) := GetProcAddress(libh, 'SetGestureConfig');
  end else begin
    GetDpiForWindow := nil;
    MonitorFromWindow := nil;
    GetMonitorInfo := nil;
    IsTouchWindow := nil;
    RegisterTouchWindow := nil;
    UnregisterTouchWindow := nil;
    GetTouchInputInfo := nil;
    CloseTouchInputHandle := nil;
    GetPointerFrameTouchInfo := nil;
    GetGestureInfo := nil;
    CloseGestureInfoHandle := nil;
    SetGestureConfig := nil;
  end;
end;

procedure FinalizeUI;
begin
  UnregisterClassW(TOPAZ_WND_CLASS_NAME, HINSTANCE);
end;

{ TTopazUIWindow }

procedure TTopazUIWindow.Init(ASelf: PTopazUIWindow;
  AApplication: PTopazUIApplication; AParent: PTopazUIWindow);
var
  hparent: HWND = 0;
begin
  if not Assigned(ASelf) then
    exit;

  Application := AApplication;
  Parent := AParent;

  if Assigned(Application) then
    Insert(ASelf, Application^.Windows, Length(Application^.Windows));

  Base.Reset;
  Base.Box.Padding := TTopazUIBoxPart.Create(0);
  Base.Box.Margins := TTopazUIBoxPart.Create(0);
  Base.Box.Left := 0;
  Base.Box.Top := 0;
  Base.Box.Width := TOPAZ_WINDOW_WIDTH_DEF;
  Base.Box.Height := TOPAZ_WINDOW_HEIGHT_DEF;

  New(PTopazWin32WindowMetadata(Base.Metadata));
  PTopazWin32WindowMetadata(Base.Metadata)^.Init;

  Titlebar.Title := TOPAZ_WINDOW_TITLE;
  Titlebar.Buttons := [wtbMinimize, wtbZoom, wtbClose];
  Titlebar.Color := TOPAZ_WINDOW_TITLEBAR_COLOR;
  Titlebar.Visible := true;

  Border.Style := wbsNormal;
  Border.Color := TOPAZ_WINDOW_TITLEBAR_COLOR;
  Border.Visible := true;

  Resizeable := true;
  Color := TOPAZ_WINDOW_COLOR;
  MousePosition := TPoint.Zero;
  Effects := [];
  Opacity := 255;

  if Assigned(Parent) then
    hparent := Parent^.Base.Handle;

  Base.Handle := CreateWindowExW(
    TOPAZ_WND_BORDER_EX_STYLE_BASE or TOPAZ_WND_BORDER_EX_STYLES[Border.Style], TOPAZ_WND_CLASS_NAME, PWideChar(Titlebar.Title),
    TOPAZ_WND_BORDER_STYLE_BASE or TOPAZ_WND_BORDER_STYLES[Border.Style] or WS_SIZEBOX or WS_SYSMENU or WS_MAXIMIZEBOX or WS_MINIMIZEBOX,
    0, 0, ScaleValue(Base.Box.Width), ScaleValue(Base.Box.Height),
    hparent, 0, HINSTANCE, ASelf
  );

  Update([wupBoxPadding, wupTouchMode, wupTitlebarColor, wupBorderColor]);
end;

procedure TTopazUIWindow.Done;
begin
  if not Base.Initialized then
    exit;

  Dispose(PTopazWin32WindowMetadata(Base.Metadata));

  if Assigned(UnregisterTouchWindow) and Assigned(IsTouchWindow) and IsTouchWindow(Base.Handle, nil) then
    UnregisterTouchWindow(Base.Handle);
end;

procedure TTopazUIWindow.Update(AParts: TTopazUIWindowUpdateParts);

  procedure UpdateTitlebarAndBorders; inline;
  var
    titlebarbtns: LongInt = 0;
    menuhandle: HMENU;
    bstyle: TTopazUIWindowBorderStyle;
  begin
    if (Border.Style = wbsUtility) and Resizeable then
      bstyle := wbsNormal
    else
      bstyle := Border.Style;

    if Titlebar.Buttons <> [] then begin
      titlebarbtns := WS_SYSMENU;

      if wtbMinimize in Titlebar.Buttons then
        titlebarbtns += WS_MINIMIZEBOX;
      if wtbZoom in Titlebar.Buttons then
        titlebarbtns += WS_MAXIMIZEBOX;
    end;

    UpdateWindowStyle(Base.Handle, TOPAZ_WND_BORDER_STYLES[bstyle], TOPAZ_WND_BORDER_STYLES_MASK);
    UpdateWindowStyle(Base.Handle, titlebarbtns, WS_SYSMENU or WS_MINIMIZEBOX or WS_MAXIMIZEBOX);
    UpdateWindowExStyle(Base.Handle, TOPAZ_WND_BORDER_EX_STYLES[Border.Style], TOPAZ_WND_BORDER_EX_STYLES_MASK);
    RedrawWindow(Base.Handle, nil, 0, RDW_FRAME or RDW_ERASE or RDW_INVALIDATE or RDW_NOCHILDREN);

    if Titlebar.Buttons <> [] then begin
      menuhandle := GetSystemMenu(Base.Handle, false);

      if wtbClose in Titlebar.Buttons then
        EnableMenuItem(menuhandle, SC_CLOSE, MF_ENABLED)
      else
        EnableMenuItem(menuhandle, SC_CLOSE, MF_GRAYED);
    end;
  end;

  procedure UpdateBoxBounds; inline;
  begin

  end;

  procedure UpdateBoxPadding; inline;
  var
    padding: MARGINS;
  begin
    if (Border.Style = wbsPlain) or not Assigned(DwmExtendFrameIntoClientArea) or not Assigned(Application) then
      exit;

    padding.cxLeftWidth := ScaleValue(Base.Box.Padding.Left);
    padding.cyTopHeight := ScaleValue(Base.Box.Padding.Top);
    padding.cxRightWidth := ScaleValue(Base.Box.Padding.Right);
    padding.cyBottomHeight := ScaleValue(Base.Box.Padding.Bottom);

    DwmExtendFrameIntoClientArea(Base.Handle, @padding);
    WindowFrameChanged(Base.Handle);
  end;

  procedure UpdateTitle; inline;
  begin
    SetWindowTextW(Base.Handle, PWideChar(Titlebar.Title));
  end;

  procedure UpdateTitlebarColor; inline;
  const
    DWMWA_BORDER_COLOR = 34;
    DWMWA_CAPTION_COLOR = 35;
  var
    tbcolor: TCOLORREF;
  begin
    if not Assigned(DwmSetWindowAttribute) then
      exit;

    if weBlur in Effects then
      tbcolor := $FFFFFFFE
    else
      tbcolor := TopazToColorRef(Titlebar.Color);

    DwmSetWindowAttribute(Base.Handle, DWMWA_CAPTION_COLOR, @tbcolor, SizeOf(tbcolor));

    if not (Border.Visible) or (Border.Color.IsTransparent) then
      tbcolor := $FFFFFFFE
    else
      tbcolor := TopazToColorRef(Border.Color);

    DwmSetWindowAttribute(Base.Handle, DWMWA_BORDER_COLOR, @tbcolor, SizeOf(tbcolor));
  end;

  procedure UpdateEffects; inline;
  const
    DWMWA_USE_HOSTBACKDROPBRUSH = 19;
    DWMWA_USE_IMMERSIVE_DARK_MODE = 20;
    DWMWA_WINDOW_CORNER_PREFERENCE = 33;
    DWMWA_SYSTEMBACKDROP_TYPE = 38;
    CS_DROPSHADOW = $00020000;
    DWMWCP_ROUND: Byte = 2;
    DARK_BOOL: Boolean = true;
    FULL_MARGINS: TMargins = (cxLeftWidth: -1; cxRightWidth: -1; cyTopHeight: -1; cyBottomHeight: -1);
  var
    BACKDROP_VALUE: Int32 = 4;
    hostbrush: Boolean;
    shadowclsl: LONG_PTR;
  begin
    if not Assigned(DwmSetWindowAttribute) then
      exit;

    if weDark in Effects then
      DwmSetWindowAttribute(Base.Handle, DWMWA_USE_IMMERSIVE_DARK_MODE, @DARK_BOOL, SizeOf(DARK_BOOL));

    hostbrush := weBlur in Effects;
    DwmSetWindowAttribute(Base.Handle, DWMWA_USE_HOSTBACKDROPBRUSH, @hostbrush, SizeOf(hostbrush));

    if hostbrush then begin
      if weBackdrop in Effects then
        BACKDROP_VALUE := 3;
      DwmExtendFrameIntoClientArea(Base.Handle, @FULL_MARGINS);
      DwmSetWindowAttribute(Base.Handle, DWMWA_SYSTEMBACKDROP_TYPE, @BACKDROP_VALUE, SizeOf(BACKDROP_VALUE));
    end;

    DwmSetWindowAttribute(Base.Handle, DWMWA_WINDOW_CORNER_PREFERENCE, @DWMWCP_ROUND, SizeOf(DWMWCP_ROUND));

    shadowclsl := GetClassLongPtrW(Base.Handle, GCL_STYLE);
    if (weShadow in Effects) and (Border.Style = wbsPlain) and ((shadowclsl and CS_DROPSHADOW) = 0) then
      SetClassLongPtrW(Base.Handle, GCL_STYLE, shadowclsl or CS_DROPSHADOW)
    else if (shadowclsl and CS_DROPSHADOW) <> 0 then
      SetClassLongPtrW(Base.Handle, GCL_STYLE, shadowclsl and not CS_DROPSHADOW);

    WindowFrameChanged(Base.Handle);
  end;

  procedure UpdateOpacity; inline;
  var
    exstyle: DWORD;
  begin
    exstyle := GetWindowLong(Base.Handle, GWL_EXSTYLE);

    if Opacity = 255 then begin
      if (exstyle and WS_EX_LAYERED) <> 0 then
        SetWindowLong(Base.Handle, GWL_EXSTYLE, exstyle and not WS_EX_LAYERED);
      RedrawWindow(Base.Handle, nil, 0, RDW_ERASE or RDW_INVALIDATE or RDW_FRAME or RDW_ALLCHILDREN);
    end else begin
      if (exstyle and WS_EX_LAYERED) = 0 then
        SetWindowLong(Base.Handle, GWL_EXSTYLE, exstyle or WS_EX_LAYERED);
      SetLayeredWindowAttributes(Base.Handle, 0, Opacity, LWA_ALPHA);
    end;
  end;

  procedure UpdateTouchMode; inline;
  const
    gconfig: GESTURECONFIG = (dwID: 0; dwWant: GC_ALLGESTURES; dwBlock: 0);
  begin
    case Base.TouchMode of
      etmSimple: begin
        if Assigned(UnregisterTouchWindow) and Assigned(IsTouchWindow) and IsTouchWindow(Base.Handle, nil) then
          UnregisterTouchWindow(Base.Handle);

        if Assigned(SetGestureConfig) then
          SetGestureConfig(Base.Handle, 0, 1, gconfig, SizeOf(GESTURECONFIG));
      end;
      etmAdvanced:
        if Assigned(RegisterTouchWindow) and Assigned(IsTouchWindow) and not IsTouchWindow(Base.Handle, nil) then
          RegisterTouchWindow(Base.Handle, 0);
    end;
  end;

begin
  if not Base.Initialized then
    exit;

  if [wupBorderStyle, wupTitlebarButtons, wupResizeable] * AParts <> [] then
    UpdateTitlebarAndBorders;

  if wupBoxBounds in AParts then
    UpdateBoxBounds;

  if wupBoxPadding in AParts then
    UpdateBoxPadding;

  if wupTitle in AParts then
    UpdateTitle;

  if wupTitlebarColor in AParts then
    UpdateTitlebarColor;

  UpdateEffects;

  if wupOpacity in AParts then
    UpdateOpacity;

  if wupTitlebarVisibility in AParts then
    WindowFrameChanged(Base.Handle);

  if wupTouchMode in AParts then
    UpdateTouchMode;
end;

procedure TTopazUIWindow.Center(ARelativeToParent: Boolean);
var
  ParentWndRect, ChildWndRect: TRect;
  mhandle: HMONITOR;
  minfo: TMonitorInfo;
  newpos: TPoint;
begin
  if not GetWindowRect(Base.Handle, ChildWndRect{%H-}) then
    exit;

  if ARelativeToParent and Assigned(Parent) then begin
    if not GetWindowRect(Parent^.Base.Handle, ParentWndRect{%H-}) then
      exit;
  end else if Assigned(MonitorFromWindow) and Assigned(GetMonitorInfo) then begin
    mhandle := MonitorFromWindow(Base.Handle, MONITOR_DEFAULTTONEAREST);
    minfo.cbSize := SizeOf(TMonitorInfo);

    if GetMonitorInfo(mhandle, @minfo) then
      ParentWndRect := minfo.rcMonitor
    else
      exit;
  end else exit;

  newpos := TPoint.Create(
    ParentWndRect.Left + (ParentWndRect.Width - ChildWndRect.Width) div 2,
    ParentWndRect.Top + (ParentWndRect.Height - ChildWndRect.Height) div 2
  );
  SetWindowPos(Base.Handle, 0, newpos.X, newpos.Y, 0, 0, SWP_NOZORDER or SWP_NOSIZE);
end;

procedure TTopazUIWindow.Show;
begin
  ShowWindow(Base.Handle, SW_SHOW);
end;

function TTopazUIWindow.ScaleValue(AValue: Double): Double;
begin
  Result := AValue;

  if Base.Initialized and Assigned(GetDpiForWindow) then
    Result := GetDpiForWindow(Base.Handle) / 96 * AValue
  else if Assigned(Application) then
    Result := Application^.ScaleValue(AValue);
end;

{ TTopazUIApplication }

procedure TTopazUIApplication.Init;
var
  dc: HDC;
  dhandle: HWND;
begin
  Terminated := false;

  dhandle := GetDesktopWindow;
  dc := GetDC(dhandle);
  try
    PPI := GetDeviceCaps(dc, LOGPIXELSY);
  finally
    ReleaseDC(dhandle, dc);
  end;
end;

procedure TTopazUIApplication.Done;
begin
  ClearWindows;

end;

procedure TTopazUIApplication.Run;
var
  message: TMSG;
begin
  while not Terminated and GetMessageW(message{%H-}, 0, 0, 0) and (Length(Windows) > 0) do begin
    TranslateMessage(message);
    DispatchMessageW(message);
  end;

  Terminated := true;
end;

procedure TTopazUIApplication.UpdateEvents;
var
  message: TMSG;
begin
  if GetMessageW(message{%H-}, 0, 0, 0) then begin
    TranslateMessage(message);
    DispatchMessageW(message);
  end;
end;

