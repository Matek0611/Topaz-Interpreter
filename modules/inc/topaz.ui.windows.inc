{ Windows Forms }

const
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

function TopazWindowCallback(AHandle: HWND; AMessage: UINT; AWParam: WPARAM; ALParam: LPARAM): LRESULT; stdcall;
const
  DC_BRUSH = 18;
  DC_PEN = 19;
var
  Self: PTopazUIWindow = nil;
  pstruct: TPAINTSTRUCT;
  hd: HDC;
  bgbrush: HBRUSH;
  padding: LongInt;
  ncparams: PNCCALCSIZEPARAMS;
  sframe: TSize;
  wrect: TRect;
  obrush: HGDIOBJ;

  function HasEvent: Boolean;
  begin
    Result := Assigned(Self) and Assigned(Self^.Base.Events);
  end;

begin
  if AMessage = WM_CREATE then begin
    Self := {%H-}PCREATESTRUCT(ALParam)^.lpCreateParams;
    SetWindowLongPtrW(AHandle, GWLP_USERDATA, {%H-}LONG_PTR(Self));
  end else Self := {%H-}PTopazUIWindow(GetWindowLongPtrW(AHandle, GWLP_USERDATA));

  case AMessage of
    WM_CREATE: begin
      if HasEvent then
        Self^.Base.Events(uieCreate, nil, nil);

      WindowFrameChanged(AHandle);
    end;
    WM_DESTROY: begin
      if HasEvent then
        Self^.Base.Events(uieDestroy, nil, nil);

      PostQuitMessage(0);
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
        FillRect(hd, TRect.Create(pstruct.rcPaint.Left, pstruct.rcPaint.Top, pstruct.rcPaint.Right, pstruct.rcPaint.Top + Self^.Application^.ScaleValue(Self^.Base.Box.Padding.Top)), bgbrush);
        FillRect(hd, TRect.Create(pstruct.rcPaint.Left, pstruct.rcPaint.Bottom - Self^.Application^.ScaleValue(Self^.Base.Box.Padding.Bottom), pstruct.rcPaint.Right, pstruct.rcPaint.Bottom), bgbrush);
        FillRect(hd, TRect.Create(pstruct.rcPaint.Left, pstruct.rcPaint.Top, pstruct.rcPaint.Left + Self^.Application^.ScaleValue(Self^.Base.Box.Padding.Left), pstruct.rcPaint.Bottom), bgbrush);
        FillRect(hd, TRect.Create(pstruct.rcPaint.Right - Self^.Application^.ScaleValue(Self^.Base.Box.Padding.Right), pstruct.rcPaint.Top, pstruct.rcPaint.Right, pstruct.rcPaint.Bottom), bgbrush);
      end;

      SelectObject(hd, obrush);
      EndPaint(AHandle, pstruct);

      if HasEvent then
        Self^.Base.Events(uiePaint, nil, nil);
    end;
    WM_NCCALCSIZE:
    if (AWParam <> 0) and Assigned(Self) and (Self^.Border.Style <> wbsPlain) and (not Self^.Titlebar.Visible) then begin
      padding := Self^.Application^.ScaleValue(GetSystemMetrics(SM_CXPADDEDBORDER));
      ncparams := {%H-}PNCCALCSIZEPARAMS(ALParam);
      sframe := TSize.Create(
        Self^.Application^.ScaleValue(GetSystemMetrics(SM_CXFRAME)),
        Self^.Application^.ScaleValue(GetSystemMetrics(SM_CYFRAME))
      );

      ncparams^.rgrc[0].Right -= sframe.cx + padding;
      ncparams^.rgrc[0].Left += sframe.cx + padding;
      ncparams^.rgrc[0].Bottom -= sframe.cy + padding;

      if IsWindowMaximized(AHandle) then
        ncparams^.rgrc[0].Top += padding;

      exit(0);
    end;
    WM_NCHITTEST: if Assigned(Self) then begin
      padding := Self^.Application^.ScaleValue(GetSystemMetrics(SM_CXPADDEDBORDER));
      Self^.MousePosition := TPoint.Create(GET_X_LPARAM(ALParam), GET_Y_LPARAM(ALParam));
      ScreenToClient(AHandle, Self^.MousePosition);

      if HasEvent and Self^.Base.Events(uieHitTest, nil, @Result) then
        exit;

      if (Self^.Border.Style = wbsPlain) or not Self^.Sizeable then
        exit(HTCLIENT)
      else if Self^.Titlebar.Visible then begin
        if (Self^.Base.Box.Padding.Top > 0) and (Self^.MousePosition.Y < Self^.Base.Box.Padding.Top) and (Self^.MousePosition.Y > 0) then
          exit(HTCAPTION)
        else
          exit(DefWindowProcW(AHandle, AMessage, AWParam, ALParam));
      end;

      GetClientRect(AHandle, wrect{%H-});
      wrect.Left += Self^.Application^.ScaleValue(Self^.Base.Box.Padding.Left + GetSystemMetrics(SM_CXFRAME));
      wrect.Top += Self^.Application^.ScaleValue(Self^.Base.Box.Padding.Top + GetSystemMetrics(SM_CYFRAME));
      wrect.Right -= Self^.Application^.ScaleValue(Self^.Base.Box.Padding.Right + GetSystemMetrics(SM_CXFRAME));
      wrect.Bottom -= Self^.Application^.ScaleValue(Self^.Base.Box.Padding.Bottom + GetSystemMetrics(SM_CYFRAME));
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
      if GetCursorPos(Self^.MousePosition) then
        ScreenToClient(AHandle, Self^.MousePosition)
      else
        Self^.MousePosition := TPoint.Create(-1, -1);


    end;
    WM_SETCURSOR: begin
      SetCursor(LoadCursor(0, IDC_ARROW));

    end;
    WM_MOVE: begin
      GetClientRect(AHandle, wrect);
      InvalidateRect(AHandle, wrect, true);


    end;

  end;

  Result := DefWindowProcW(AHandle, AMessage, AWParam, ALParam);
end;

procedure InitializeUI;
var
  wndcls: WNDCLASSEXW;
  icc: TINITCOMMONCONTROLSEX;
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
end;

procedure FinalizeUI;
begin
  UnregisterClassW(TOPAZ_WND_CLASS_NAME, HINSTANCE);
end;

{ TTopazUIControl }

procedure TTopazUIControl.Reset;
begin
  Handle := 0;
  Events := nil;
  FillChar(Box, SizeOf(TTopazUIBox), 0);
end;

function TTopazUIControl.Initialized: Boolean;
begin
  Result := Handle <> 0;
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

  Titlebar.Title := TOPAZ_WINDOW_TITLE;
  Titlebar.Buttons := [wtbMinimize, wtbMaximizeOrRestore, wtbClose];
  Titlebar.Color := TOPAZ_WINDOW_TITLEBAR_COLOR;
  Titlebar.Visible := true;

  Border.Style := wbsNormal;
  Border.Color := TOPAZ_WINDOW_TITLEBAR_COLOR;
  Border.Visible := true;

  Sizeable := true;
  Color := TOPAZ_WINDOW_COLOR;
  MousePosition := TPoint.Zero;
  Effects := [];
  Opacity := 255;

  if Assigned(Parent) then
    hparent := Parent^.Base.Handle;

  Base.Handle := CreateWindowExW(
    TOPAZ_WND_BORDER_EX_STYLE_BASE or TOPAZ_WND_BORDER_EX_STYLES[Border.Style], TOPAZ_WND_CLASS_NAME, PWideChar(Titlebar.Title),
    TOPAZ_WND_BORDER_STYLE_BASE or TOPAZ_WND_BORDER_STYLES[Border.Style] or WS_SIZEBOX or WS_SYSMENU or WS_MAXIMIZEBOX or WS_MINIMIZEBOX,
    0, 0, Application^.ScaleValue(Base.Box.Width), Application^.ScaleValue(Base.Box.Height),
    hparent, 0, HINSTANCE, ASelf
  );

  Update([wupBoxPadding, wupTitlebarColor, wupBorderColor]);
end;

procedure TTopazUIWindow.Done;
begin
  if not Base.Initialized then
    exit;


end;

procedure TTopazUIWindow.Update(AParts: TTopazUIWindowUpdateParts);

  procedure UpdateTitlebarAndBorders; inline;
  var
    titlebarbtns: LongInt = 0;
    menuhandle: HMENU;
    bstyle: TTopazUIWindowBorderStyle;
  begin
    if (Border.Style = wbsUtility) and Sizeable then
      bstyle := wbsNormal
    else
      bstyle := Border.Style;

    if Titlebar.Buttons <> [] then begin
      titlebarbtns := WS_SYSMENU;

      if wtbMinimize in Titlebar.Buttons then
        titlebarbtns += WS_MINIMIZEBOX;
      if wtbMaximizeOrRestore in Titlebar.Buttons then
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

    padding.cxLeftWidth := Application^.ScaleValue(Base.Box.Padding.Left);
    padding.cyTopHeight := Application^.ScaleValue(Base.Box.Padding.Top);
    padding.cxRightWidth := Application^.ScaleValue(Base.Box.Padding.Right);
    padding.cyBottomHeight := Application^.ScaleValue(Base.Box.Padding.Bottom);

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
    BACKDROP_VALUE: Int32 = 4;
    FULL_MARGINS: TMargins = (cxLeftWidth: -1; cxRightWidth: -1; cyTopHeight: -1; cyBottomHeight: -1);
  var
    hostbrush: Boolean;
    shadowclsl: LONG_PTR;
  begin
    if not Assigned(DwmSetWindowAttribute) then
      exit;

    if weDark in Effects then
      DwmSetWindowAttribute(Base.Handle, DWMWA_USE_IMMERSIVE_DARK_MODE, @DARK_BOOL, SizeOf(DARK_BOOL));

    hostbrush := weBlur in Effects;
    DwmSetWindowAttribute(Base.Handle, DWMWA_USE_HOSTBACKDROPBRUSH, @hostbrush, SizeOf(hostbrush));

    if weBlur in Effects then begin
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

begin
  if not Base.Initialized then
    exit;

  if [wupBorderStyle, wupTitlebarButtons, wupSizeable] * AParts <> [] then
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
end;

procedure TTopazUIWindow.Show;
begin
  ShowWindow(Base.Handle, SW_SHOW);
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

end;

procedure TTopazUIApplication.Run;
var
  message: TMSG;
begin
  while not Terminated and GetMessageW(message{%H-}, 0, 0, 0) do begin
    TranslateMessage(message);
    DispatchMessageW(message);
  end;

  Terminated := true;
end;

function TTopazUIApplication.ScaleValue(AValue: Int64): Int64;
begin
  Result := Round(AValue * PPI / 96);
end;

