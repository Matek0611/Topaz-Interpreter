{ Windows Forms }

const
  TOPAZ_WND_CLASS_NAME: PWideChar = 'TOPAZ_WINDOW';


function TopazWindowCallback(AHandle: HWND; AMessage: UINT; AWParam: WPARAM; ALParam: LPARAM): LRESULT; stdcall;
var
  Self: PTopazUIWindow = nil;
  wrect: TRect;
  pstruct: TPAINTSTRUCT;
  hd: HDC;
  bgbrush: HBRUSH;
  padding: LongInt;
  ncparams: PNCCALCSIZEPARAMS;
  sframe: TSize;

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

      GetWindowRect(AHandle, wrect{%H-});
      SetWindowPos(AHandle, 0, wrect.Left, wrect.Top,
        wrect.Right - wrect.Left, wrect.Bottom - wrect.Top,
        SWP_FRAMECHANGED or SWP_NOMOVE or SWP_NOSIZE);
    end;
    WM_DESTROY: begin
      if HasEvent then
        Self^.Base.Events(uieDestroy, nil, nil);

      PostQuitMessage(0);
      exit(0);
    end;
    WM_PAINT: begin
      hd := BeginPaint(AHandle, pstruct{%H-});
      bgbrush := CreateSolidBrush(RGB(250, 250, 250));
      FillRect(hd, pstruct.rcPaint, bgbrush);
      DeleteObject(bgbrush);
      EndPaint(AHandle, pstruct);

      if HasEvent then
        Self^.Base.Events(uiePaint, nil, nil);
    end;
    WM_NCCALCSIZE:
    if (AWParam <> 0) and Assigned(Self) and (Self^.BorderStyle = wbsBorderless) then begin
      padding := Self^.Application^.ScaleValue(GetSystemMetrics(SM_CXPADDEDBORDER));
      ncparams := {%H-}PNCCALCSIZEPARAMS(ALParam);
      sframe := TSize.Create(
        Self^.Application^.ScaleValue(GetSystemMetrics(SM_CXFRAME)),
        Self^.Application^.ScaleValue(GetSystemMetrics(SM_CYFRAME))
      );

      ncparams^.rgrc[0].Right -= sframe.cx + padding;
      ncparams^.rgrc[0].Left += sframe.cx + padding;
      ncparams^.rgrc[0].Bottom -= sframe.cy + padding;

      exit(0);
    end;
    WM_NCHITTEST: begin
      //exit(HTCLIENT);
    end;

  end;

  Result := DefWindowProcW(AHandle, AMessage, AWParam, ALParam);
end;

procedure InitializeUI;
var
  wndcls: WNDCLASSEXW;
begin
  FillChar(wndcls{%H-}, SizeOf(WNDCLASSEXW), 0);
  wndcls.cbSize := SizeOf(WNDCLASSEXW);
  wndcls.lpszClassName := TOPAZ_WND_CLASS_NAME;
  wndcls.style := CS_HREDRAW or CS_VREDRAW;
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

  Base.Reset;
  Base.Box.Padding := TTopazUIBoxPart.Create(
    GetSystemMetrics(SM_CXFRAME), GetSystemMetrics(SM_CYFRAME)
  );
  Base.Box.Margins := TTopazUIBoxPart.Create(0);
  Base.Box.Left := 0;
  Base.Box.Top := 0;
  Base.Box.Width := TOPAZ_WINDOW_WIDTH_DEF;
  Base.Box.Height := TOPAZ_WINDOW_HEIGHT_DEF;

  Title := 'Window';
  Sizeable := true;
  BorderStyle := wbsNormal;

  if Assigned(Parent) then
    hparent := Parent^.Base.Handle;

  Base.Handle := CreateWindowExW(
    WS_EX_OVERLAPPEDWINDOW, TOPAZ_WND_CLASS_NAME, PWideChar(Title),
    WS_THICKFRAME or WS_SYSMENU or WS_MAXIMIZEBOX or WS_MINIMIZEBOX,
    0, 0, Application^.ScaleValue(Base.Box.Width), Application^.ScaleValue(Base.Box.Height),
    hparent, 0, HINSTANCE, ASelf
  );
end;

procedure TTopazUIWindow.Done;
begin
  if not Base.Initialized then
    exit;


end;

procedure TTopazUIWindow.Update(AParts: TTopazUIWindowUpdateParts);

  procedure UpdateTitle;
  begin
    SetWindowTextW(Base.Handle, PWideChar(Title));
  end;

begin
  if not Base.Initialized then
    exit;

  if wupTitle in AParts then
    UpdateTitle;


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

