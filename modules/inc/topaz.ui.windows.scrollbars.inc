{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

const
  TPZ_SCROLLBAR_PROP: PWideChar = 'TopazUIScrollbars';
  TPZ_SCROLLBAR_TIMER = $54505B;
  TPZ_SCROLLBAR_CLASS: PWideChar = 'TopazUIOverlayScrollbar';
  TPZ_SCROLLBAR_NOREDIRECTIONBITMAP = $00200000;

type

  { TTopazWin32ScrollbarLayer }

  TTopazWin32ScrollbarLayer = record
    Context: TTopazWin32DXContext;
    Size: TSize;
    Destination: TPoint;
    Track, Thumb: TTopazUIRect;
    Style: TTopazUIScrollbarStyle;
    Opacity, Expansion: Double;
    Hovered, Pressed, Dark, Valid: Boolean;
  end;

  PTopazWin32ScrollbarLayer = ^TTopazWin32ScrollbarLayer;
  PTopazWin32Scrollbars = ^TTopazWin32Scrollbars;

  { TTopazWin32Scrollbars }

  TTopazWin32Scrollbars = record
    Element: PTopazUIElement;
    Painting: Boolean;
    Axis, HoverAxis, Command: Integer;
    DragOffset: Double;
    Tracking: Boolean;
    Width: Integer;
    Animation: TTopazUIScrollbarAnimation;
    Source: HWND;
    Overlay: array[1..2] of HWND;
    Shared: Boolean;
    NextRepeat: QWord;
    Layers: array[1..2] of TTopazWin32ScrollbarLayer;
  end;

function TopazGetSystemMetricsForDpi(AIndex: Integer; ADpi: UINT): Integer; stdcall;
  external 'user32.dll' name 'GetSystemMetricsForDpi';

function Win32OffsetScrollbarRect(const R: TTopazUIRect; X, Y: Double): TTopazUIRect;
begin
  Result := TTopazUIRect.Create(R.Left + X, R.Top + Y, R.Right + X, R.Bottom + Y);
end;

function Win32IntersectScrollbarRect(const A, B: TTopazUIRect): TTopazUIRect;
begin
  Result := TTopazUIRect.Create(Math.Max(A.Left, B.Left), Math.Max(A.Top, B.Top),
    Math.Min(A.Right, B.Right), Math.Min(A.Bottom, B.Bottom));
end;

function Win32ForwardScrollbarMouse(E: PTopazUIElement; AMessage: UINT;
  AWParam: WPARAM): Boolean;
var
  P: TPoint;
  Target: PTopazUIElement;
  Origin: TPointF;
  Track, Thumb: TTopazUIRect;
  X, Y: Double;
begin
  Result := False;
  if not Assigned(E^.Window) or (GetCapture <> 0) or
    ((AMessage <> WM_MOUSEMOVE) and (AMessage <> WM_LBUTTONDOWN) and
    (AMessage <> WM_LBUTTONDBLCLK)) then
    exit;

  if not GetCursorPos(P) or not ScreenToClient(E^.Window^.Base.Handle, P) then
    RaiseLastOSError;

  X := P.X * 96 / E^.Window^.PPI;
  Y := P.Y * 96 / E^.Window^.PPI;
  Target := E^.Window^.HitTestElements(X, Y);

  if Assigned(Target) and (Target^.Properties.Kind <> ekNative) then begin
    Origin := Target^.AbsoluteOrigin;
    Result := (ElementScrollBar(Target, True, Track, Thumb) and
      Track.Contains(X - Origin.X, Y - Origin.Y)) or
      (ElementScrollBar(Target, False, Track, Thumb) and
      Track.Contains(X - Origin.X, Y - Origin.Y));
  end;

  if Result or ((AMessage = WM_MOUSEMOVE) and Assigned(E^.Window^.HoverElement) and
    (E^.Window^.HoverElement^.Properties.ScrollHoverAxis <> 0)) then
    SendMessageW(E^.Window^.Base.Handle, AMessage, AWParam,
      LPARAM((LongWord(P.Y and $FFFF) shl 16) or (P.X and $FFFF)));
end;

function Win32ScrollbarOverlayProc(AHandle: HWND; AMessage: UINT;
  AWParam: WPARAM; ALParam: LPARAM): LRESULT; stdcall;
var
  Data: PTopazWin32Scrollbars;
  P: TPoint;
  Tracking: TTrackMouseEvent;

  procedure SetVisualVisible(AVisible: Boolean);
  var
    Axis: Integer;
  begin
    for Axis := 1 to 2 do
      if (Data^.Overlay[Axis] = AHandle) and Assigned(Data^.Layers[Axis].Context.DCompParent) then begin
        if AVisible then
          OleCheck(Data^.Layers[Axis].Context.DCompVisual.SetContent(
            Data^.Layers[Axis].Context.Surface))
        else
          OleCheck(Data^.Layers[Axis].Context.DCompVisual.SetContent(nil));

        if not Assigned(ActiveCompositionPainter) then
          OleCheck(GlobalDCompositionDevice.Commit);
      end;
  end;
begin
  if AMessage = WM_NCCREATE then begin
    Data := PTopazWin32Scrollbars(PCREATESTRUCT(ALParam)^.lpCreateParams);
    SetWindowLongPtrW(AHandle, GWLP_USERDATA, LONG_PTR(Data));
  end else
    Data := PTopazWin32Scrollbars(GetWindowLongPtrW(AHandle, GWLP_USERDATA));

  if Assigned(Data) then
    case AMessage of
      WM_MOUSEACTIVATE:
        exit(MA_NOACTIVATE);
      WM_NCHITTEST:
        exit(HTCLIENT);
      WM_ERASEBKGND:
        exit(1);
      WM_PAINT: begin
        ValidateRect(AHandle, nil);
        exit(0);
      end;
      WM_SHOWWINDOW:
        SetVisualVisible(AWParam <> 0);
      WM_WINDOWPOSCHANGED:
        if (PWindowPos(ALParam)^.flags and (SWP_SHOWWINDOW or SWP_HIDEWINDOW)) <> 0 then
          SetVisualVisible((PWindowPos(ALParam)^.flags and SWP_SHOWWINDOW) <> 0);
      WM_MOUSEMOVE, WM_LBUTTONDOWN, WM_LBUTTONDBLCLK, WM_LBUTTONUP,
      WM_MOUSEWHEEL, WM_MOUSEHWHEEL: begin
        if AMessage = WM_MOUSEMOVE then begin
          FillChar(Tracking, SizeOf(Tracking), 0);
          Tracking.cbSize := SizeOf(Tracking);
          Tracking.dwFlags := TME_LEAVE;
          Tracking.hwndTrack := AHandle;

          if not TopazTrackMouseEvent(Tracking) then
            RaiseLastOSError;
        end;

        if not GetCursorPos(P) or not ScreenToClient(Data^.Source, P) then
          RaiseLastOSError;

        if (AMessage <> WM_MOUSEWHEEL) and (AMessage <> WM_MOUSEHWHEEL) then
          ALParam := LPARAM((LongWord(P.Y and $FFFF) shl 16) or (P.X and $FFFF));

        exit(SendMessageW(Data^.Source, AMessage, AWParam, ALParam));
      end;
      WM_MOUSELEAVE:
        if not Data^.Shared then
          exit(SendMessageW(Data^.Source, WM_MOUSELEAVE, 0, 0));
    end;

  Result := DefWindowProcW(AHandle, AMessage, AWParam, ALParam);
end;

procedure Win32CreateScrollbarOverlay(AData: PTopazWin32Scrollbars; AAxis: Integer);
var
  WndClass: WNDCLASSEXW;
  Owner: HWND;
begin
  if AData^.Overlay[AAxis] <> 0 then
    exit;
  FillChar(WndClass, SizeOf(WndClass), 0);
  WndClass.cbSize := SizeOf(WndClass);
  if not GetClassInfoExW(HINSTANCE, TPZ_SCROLLBAR_CLASS, @WndClass) then begin
    FillChar(WndClass, SizeOf(WndClass), 0);
    WndClass.cbSize := SizeOf(WndClass);
    WndClass.hInstance := HINSTANCE;
    WndClass.lpszClassName := TPZ_SCROLLBAR_CLASS;
    WndClass.lpfnWndProc := @Win32ScrollbarOverlayProc;
    WndClass.hCursor := LoadCursor(0, IDC_ARROW);
    if RegisterClassExW(WndClass) = 0 then
      RaiseLastOSError;
  end;
  Owner := GetAncestor(AData^.Source, GA_ROOT);
  AData^.Overlay[AAxis] := CreateWindowExW(TPZ_SCROLLBAR_NOREDIRECTIONBITMAP or
    WS_EX_NOACTIVATE or WS_EX_TRANSPARENT,
    TPZ_SCROLLBAR_CLASS, nil, WS_CHILD, 0, 0, 1, 1,
    Owner, 0, HINSTANCE, AData);
  if AData^.Overlay[AAxis] = 0 then
    RaiseLastOSError;
  if Owner = AData^.Element^.Window^.Base.Handle then
    AData^.Layers[AAxis].Context.Init(AData^.Overlay[AAxis],
      PTopazWin32WindowMetadata(AData^.Element^.Window^.Base.Metadata)^.DXContext.DCompVisual)
  else
    AData^.Layers[AAxis].Context.Init(AData^.Overlay[AAxis]);
  AData^.Layers[AAxis].Context.D2DContext.SetDpi(96, 96);
end;

procedure Win32DestroyScrollbarOverlays(AData: PTopazWin32Scrollbars);
var
  Axis: Integer;
begin
  for Axis := 1 to 2 do begin
    AData^.Layers[Axis].Context.Done;

    if AData^.Overlay[Axis] <> 0 then begin
      if IsWindow(AData^.Overlay[Axis]) and not DestroyWindow(AData^.Overlay[Axis]) then
        RaiseLastOSError;

      AData^.Overlay[Axis] := 0;
    end;
  end;
end;

procedure Win32HideScrollbarOverlay(AHandle: HWND);
begin
  if (AHandle <> 0) and IsWindowVisible(AHandle) then
    ShowWindow(AHandle, SW_HIDE);
end;

procedure Win32SetScrollbarRegion(AHandle: HWND; ARegion: HRGN);
var
  Existing: HRGN;
  Data: PTopazWin32Scrollbars;
  Axis: Integer;
  Bounds: TRect;
begin
  if ARegion = 0 then
    RaiseLastOSError;

  try
    Existing := CreateRectRgn(0, 0, 0, 0);

    if Existing = 0 then
      RaiseLastOSError;

    try
      if (GetWindowRgn(AHandle, Existing) <> ERROR) and EqualRgn(ARegion, Existing) then
        exit;
    finally
      DeleteObject(Existing);
    end;

    if GetRgnBox(ARegion, Bounds) = ERROR then
      RaiseLastOSError;

    Data := PTopazWin32Scrollbars(GetWindowLongPtrW(AHandle, GWLP_USERDATA));

    for Axis := 1 to 2 do
      if Data^.Overlay[Axis] = AHandle then begin
        OleCheck(Data^.Layers[Axis].Context.DCompVisual.SetClip(
          TD2D_RECT_F.Create(Bounds.Left, Bounds.Top, Bounds.Right, Bounds.Bottom)));

        if not Assigned(ActiveCompositionPainter) then
          OleCheck(GlobalDCompositionDevice.Commit);
      end;

    if SetWindowRgn(AHandle, ARegion, False) = 0 then
      RaiseLastOSError;

    ARegion := 0;
  finally
    if ARegion <> 0 then
      DeleteObject(ARegion);
  end;
end;

procedure Win32PositionScrollbarOverlay(AHandle: HWND; AShow: Boolean;
  AAboveGroup: Boolean = False);
var
  Owner, Previous: HWND;
  Name: array[0..63] of WideChar;
  Flags: UINT;
  AlreadyPlaced: Boolean;
  Data: PTopazWin32Scrollbars;
  Axis: Integer;
begin
  Owner := GetParent(AHandle);
  Previous := GetWindow(Owner, GW_CHILD);
  AlreadyPlaced := False;

  while Previous <> 0 do begin
    if Previous = AHandle then
      AlreadyPlaced := True;

    if Previous <> AHandle then begin
      if GetParent(Previous) <> Owner then
        break;
      if (GetClassNameW(Previous, Name, Length(Name)) = 0) or
        (UnicodeString(Name) <> UnicodeString(TPZ_SCROLLBAR_CLASS)) then
        break;
    end;

    Previous := GetWindow(Previous, GW_HWNDNEXT);
  end;
  Flags := SWP_NOMOVE or SWP_NOSIZE or SWP_NOACTIVATE or SWP_NOOWNERZORDER;
  if AShow then
    Flags := Flags or SWP_SHOWWINDOW;

  if (AlreadyPlaced and not AAboveGroup) or (GetWindow(AHandle, GW_HWNDPREV) = 0) then begin
    if not AShow or IsWindowVisible(AHandle) then
      exit;
    Flags := Flags or SWP_NOZORDER;
  end;

  if not SetWindowPos(AHandle, HWND_TOP, 0, 0, 0, 0, Flags) then
    RaiseLastOSError;

  if (Flags and SWP_NOZORDER) = 0 then begin
    Data := PTopazWin32Scrollbars(GetWindowLongPtrW(AHandle, GWLP_USERDATA));
    for Axis := 1 to 2 do
      if (Data^.Overlay[Axis] = AHandle) and Assigned(Data^.Layers[Axis].Context.DCompParent) then
        with Data^.Layers[Axis].Context do begin
          OleCheck(DCompParent.RemoveVisual(DCompVisual));
          OleCheck(DCompParent.AddVisual(DCompVisual, True, nil));
          if not Assigned(ActiveCompositionPainter) then
            OleCheck(GlobalDCompositionDevice.Commit);
        end;
  end;
end;

procedure Win32FreeScrollbarOverlay(AElement: PTopazUIElement);
var
  Data: PTopazWin32Scrollbars;
begin
  Win32ForgetAnimations(AElement);
  Data := PTopazWin32Scrollbars(AElement^.Properties.ScrollbarOverlay);

  if Data = nil then
    exit;

  Win32DestroyScrollbarOverlays(Data);
  Dispose(Data);
  AElement^.Properties.ScrollbarOverlay := nil;
end;

function Win32ScrollbarWidth(AElement: PTopazUIElement): Integer;
begin
  if not AElement^.Properties.ScrollBars then
    exit(0);

  Result := Round(Math.Min(AElement^.Properties.Style.Scrollbar.Thickness,
    Math.Max(AElement^.Window^.Base.Box.Width, AElement^.Window^.Base.Box.Height)) *
    AElement^.Window^.PPI / 96);
end;

function Win32ScrollbarRects(AHandle: HWND; AVertical: Boolean;
  out ATrack, AThumb: TTopazUIRect; out AInfo: TScrollInfo): Boolean;
var
  Client, WindowRect: TRect;
  Origin: TPoint;
  Style: LONG_PTR;
  Data: PTopazWin32Scrollbars;
  Size: Integer;
begin
  Result := False;
  Data := PTopazWin32Scrollbars(GetPropW(AHandle, TPZ_SCROLLBAR_PROP));
  if not Assigned(Data) then
    exit;
  Size := Win32ScrollbarWidth(Data^.Element);
  if Size <= 0 then
    exit;
  Style := GetWindowLongPtrW(AHandle, GWL_STYLE);
  if (AVertical and ((Style and WS_VSCROLL) = 0)) or
    (not AVertical and ((Style and WS_HSCROLL) = 0)) then
    exit;
  FillChar(AInfo, SizeOf(AInfo), 0);
  AInfo.cbSize := SizeOf(AInfo);
  AInfo.fMask := SIF_ALL;
  if not GetScrollInfo(AHandle, IfThen(AVertical, SB_VERT, SB_HORZ), AInfo) then
    exit;
  if not GetClientRect(AHandle, Client) or not GetWindowRect(AHandle, WindowRect) then
    RaiseLastOSError;
  Origin := Point(0, 0);
  if not ClientToScreen(AHandle, Origin) then
    RaiseLastOSError;
  OffsetRect(Client, Origin.X - WindowRect.Left, Origin.Y - WindowRect.Top);
  if AVertical then begin
    if (GetWindowLongPtrW(AHandle, GWL_EXSTYLE) and WS_EX_LEFTSCROLLBAR) <> 0 then
      ATrack := TTopazUIRect.Bounds(Client.Left, Client.Top, Math.Min(Size, Client.Width), Client.Height)
    else
      ATrack := TTopazUIRect.Bounds(Math.Max(Client.Left, Client.Right - Size),
        Client.Top, Math.Min(Size, Client.Width), Client.Height);
  end else
    ATrack := TTopazUIRect.Bounds(Client.Left, Math.Max(Client.Top, Client.Bottom - Size),
      Client.Width, Math.Min(Size, Client.Height));
  if Int64(AInfo.nMax) - AInfo.nMin + 1 <= Math.Max(1, AInfo.nPage) then
    exit;
  ScrollbarGeometry(ATrack, AVertical, Int64(AInfo.nMax) - AInfo.nMin + 1,
    Math.Max(1, AInfo.nPage), Int64(AInfo.nPos) - AInfo.nMin, ATrack, AThumb);
  Result := True;
end;

procedure Win32DrawScrollbarLayer(AData: PTopazWin32Scrollbars; AAxis: Integer;
  const ATrack, AThumb: TTopazUIRect; const AOrigin: TPoint;
  const AAnimation: TTopazUIScrollbarAnimation; AHovered, APressed: Boolean);
var
  Bounds: TRect;
  Destination: TPoint;
  Size: TSize;
  State: PTopazWin32CanvasState;
  Canvas: TTopazUIElementCanvas;
  Track, Thumb: TTopazUIRect;
  Layer: PTopazWin32ScrollbarLayer;
  Dark, Dirty, SizeChanged: Boolean;

  function SameRect(const A, B: TTopazUIRect): Boolean;
  begin
    Result := (A.Left = B.Left) and (A.Top = B.Top) and
      (A.Right = B.Right) and (A.Bottom = B.Bottom);
  end;

  function SameStyle(const A, B: TTopazUIScrollbarStyle): Boolean;
  begin
    Result := (A.Width = B.Width) and (A.Pixels = B.Pixels) and
      (A.AutoColor = B.AutoColor) and (A.ThumbColor = B.ThumbColor) and
      (A.TrackColor = B.TrackColor);
  end;
begin
  Win32CreateScrollbarOverlay(AData, AAxis);
  Bounds := Rect(0, 0, Ceil(ATrack.Width), Ceil(ATrack.Height));
  if (Bounds.Width <= 0) or (Bounds.Height <= 0) then
    exit;
  Destination := Point(AOrigin.X + Floor(ATrack.Left), AOrigin.Y + Floor(ATrack.Top));
  if not ScreenToClient(GetParent(AData^.Overlay[AAxis]), Destination) then
    RaiseLastOSError;
  Size.cx := Bounds.Width;
  Size.cy := Bounds.Height;
  Track := Win32OffsetScrollbarRect(ATrack, -ATrack.Left, -ATrack.Top);
  Thumb := Win32OffsetScrollbarRect(AThumb, -ATrack.Left, -ATrack.Top);
  Layer := @AData^.Layers[AAxis];
  Dark := weDark in AData^.Element^.Window^.Effects;
  Dirty := not Layer^.Valid or not SameRect(Layer^.Track, Track) or
    not SameRect(Layer^.Thumb, Thumb) or
    not SameStyle(Layer^.Style, AData^.Element^.Properties.Style.Scrollbar) or
    (Layer^.Opacity <> AAnimation.Opacity) or (Layer^.Expansion <> AAnimation.Expansion) or
    (Layer^.Hovered <> AHovered) or (Layer^.Pressed <> APressed) or (Layer^.Dark <> Dark);
  SizeChanged := (Layer^.Size.cx <> Size.cx) or (Layer^.Size.cy <> Size.cy);
  if SizeChanged or not Layer^.Valid or (Layer^.Destination.X <> Destination.X) or
    (Layer^.Destination.Y <> Destination.Y) then begin
    if not SetWindowPos(AData^.Overlay[AAxis], 0, Destination.X, Destination.Y, Size.cx, Size.cy,
      SWP_NOZORDER or SWP_NOACTIVATE) then
      RaiseLastOSError;
    if Assigned(Layer^.Context.DCompParent) then begin
      OleCheck(Layer^.Context.DCompVisual.SetOffsetX(Single(Destination.X)));
      OleCheck(Layer^.Context.DCompVisual.SetOffsetY(Single(Destination.Y)));
      if not Assigned(ActiveCompositionPainter) then
        OleCheck(GlobalDCompositionDevice.Commit);
    end;
  end;
  Dirty := Dirty or SizeChanged;
  if Dirty then begin
    Layer^.Valid := False;
    if not Layer^.Context.BeginPaint(Bounds, True) then
      raise EInvalidOperation.Create(TopazMessage(tmCannotBeginScrollbarCompositionDraw));
    New(State);
    State^ := Default(TTopazWin32CanvasState);
    State^.Target := Layer^.Context.D2DContext;
    State^.Transform := Layer^.Context.PaintTransform;
    State^.SnapText := False;
    State^.StackCount := 0;
    State^.FrameCount := 0;
    State^.SharedSolidBrushCache := @Layer^.Context.SolidBrushCache;
    State^.ShadowOn := False;
    Canvas := Default(TTopazUIElementCanvas);
    Canvas.Context := State;
    Canvas.Window := AData^.Element^.Window;
    Canvas.Active := True;
    try
      DrawStyledScrollbar(Canvas, AData^.Element^.Properties.Style.Scrollbar,
        Track, Thumb, AAxis = 1, AHovered, APressed,
        AAnimation.Opacity, AAnimation.Expansion);
    finally
      Win32EndCanvas(State, Canvas);
      Layer^.Context.EndPaint;
    end;
    Layer^.Track := Track;
    Layer^.Thumb := Thumb;
    Layer^.Style := AData^.Element^.Properties.Style.Scrollbar;
    Layer^.Opacity := AAnimation.Opacity;
    Layer^.Expansion := AAnimation.Expansion;
    Layer^.Hovered := AHovered;
    Layer^.Pressed := APressed;
    Layer^.Dark := Dark;
  end;
  Layer^.Size := Size;
  Layer^.Destination := Destination;
  Layer^.Valid := True;
  Win32PositionScrollbarOverlay(AData^.Overlay[AAxis], True);
end;

procedure Win32DrawScrollbars(AHandle: HWND; AData: PTopazWin32Scrollbars);
var
  Axis: Integer;
  Track, Thumb: TTopazUIRect;
  Info: TScrollInfo;
  R: TRect;
  Region: HRGN;
begin
  if AData^.Painting then
    exit;
  AData^.Painting := True;
  try
    if not GetWindowRect(AHandle, R) then
      RaiseLastOSError;
    for Axis := 1 to 2 do
      if IsWindowVisible(AHandle) and not IsIconic(GetAncestor(AHandle, GA_ROOT)) and
        (AData^.Animation.Opacity > 0) and
        Win32ScrollbarRects(AHandle, Axis = 1, Track, Thumb, Info) then begin
        Win32DrawScrollbarLayer(AData, Axis, Track, Thumb, R.TopLeft,
          AData^.Animation, AData^.HoverAxis = Axis, AData^.Axis = Axis);
        Region := CreateRectRgn(0, 0, 0, 0);
        if Region = 0 then
          RaiseLastOSError;
        if GetWindowRgn(AHandle, Region) = ERROR then begin
          if not SetRectRgn(Region, Floor(Track.Left), Floor(Track.Top),
            Ceil(Track.Right), Ceil(Track.Bottom)) then begin
            DeleteObject(Region);
            RaiseLastOSError;
          end;
        end;
        OffsetRgn(Region, -Floor(Track.Left), -Floor(Track.Top));
        Win32SetScrollbarRegion(AData^.Overlay[Axis], Region);
      end
      else
        Win32HideScrollbarOverlay(AData^.Overlay[Axis]);
  finally
    AData^.Painting := False;
  end;
end;

procedure Win32SyncScrollbarOverlays(AWindow: PTopazUIWindow);
var
  I: SizeInt;
  ScreenOrigin: TPoint;
  Found: Boolean;

  procedure Walk(E: PTopazUIElement; AVisible: Boolean; const AClip: TTopazUIRect);
  var
    Data: PTopazWin32Scrollbars;
    Axis, J, Index: Integer;
    Track, Thumb, Bounds, Clip: TTopazUIRect;
    Origin: TPointF;
    Screen: TPoint;
    Region: HRGN;
    Kids: TTopazUIElements;
    OriginValid: Boolean;
  begin
    AVisible := AVisible and E^.Properties.Visible and (E^.Properties.Style.Display <> udNone);
    Data := PTopazWin32Scrollbars(E^.Properties.ScrollbarOverlay);
    OriginValid := False;
    if AVisible and (E^.Properties.Kind <> ekNative) and
      (E^.Properties.ScrollAnimation.Opacity > 0) then
      for Axis := 1 to 2 do
        if ElementScrollBar(E, Axis = 1, Track, Thumb) then begin
          if Data = nil then begin
            New(Data);
            Data^ := Default(TTopazWin32Scrollbars);
            Data^.Shared := True;
            Data^.Element := E;
            Data^.Source := AWindow^.Base.Handle;
            E^.Properties.ScrollbarOverlay := Data;
          end;
          Break;
        end;
    if (Data <> nil) or (E^.Properties.ScrollBars and
      (E^.Properties.Style.Overflow = ovScroll)) then begin
      Found := True;
      if E^.Properties.ScrollAnimation.Opacity > 0 then
        Win32TrackAnimation(PTopazWin32WindowMetadata(
          AWindow^.Base.Metadata)^.ScrollbarAnimations, E);
    end;
    if Data <> nil then
      for Axis := 1 to 2 do
        if AVisible and (E^.Properties.ScrollAnimation.Opacity > 0) and
          ElementScrollBar(E, Axis = 1, Track, Thumb) then begin
          if not OriginValid then begin
            Origin := E^.AbsoluteOrigin;
            OriginValid := True;
          end;
          Bounds := Win32OffsetScrollbarRect(Track, Origin.X, Origin.Y);
          Clip := Win32IntersectScrollbarRect(Bounds, AClip);
          if (Clip.Width > 0) and (Clip.Height > 0) then begin
            Track := TTopazUIRect.Create(Track.Left * AWindow^.PPI / 96,
              Track.Top * AWindow^.PPI / 96, Track.Right * AWindow^.PPI / 96,
              Track.Bottom * AWindow^.PPI / 96);
            Thumb := TTopazUIRect.Create(Thumb.Left * AWindow^.PPI / 96,
              Thumb.Top * AWindow^.PPI / 96, Thumb.Right * AWindow^.PPI / 96,
              Thumb.Bottom * AWindow^.PPI / 96);
            Screen := Point(ScreenOrigin.X + Round(Origin.X * AWindow^.PPI / 96),
              ScreenOrigin.Y + Round(Origin.Y * AWindow^.PPI / 96));
            Win32DrawScrollbarLayer(Data, Axis, Track, Thumb, Screen,
              E^.Properties.ScrollAnimation, E^.Properties.ScrollHoverAxis = Axis,
              E^.Properties.ScrollDragAxis = Axis);
            Region := CreateRectRgn(Round((Clip.Left - Bounds.Left) * AWindow^.PPI / 96),
              Round((Clip.Top - Bounds.Top) * AWindow^.PPI / 96),
              Ceil((Clip.Right - Bounds.Left) * AWindow^.PPI / 96),
              Ceil((Clip.Bottom - Bounds.Top) * AWindow^.PPI / 96));
            if Region = 0 then
              RaiseLastOSError;
            Win32SetScrollbarRegion(Data^.Overlay[Axis], Region);
          end else
            Win32HideScrollbarOverlay(Data^.Overlay[Axis]);
        end else
          Win32HideScrollbarOverlay(Data^.Overlay[Axis]);
    if (E^.Properties.Kind = ekNative) and (E^.Base.Handle <> 0) then begin
      Data := PTopazWin32Scrollbars(GetPropW(E^.Base.Handle, TPZ_SCROLLBAR_PROP));
      if Data <> nil then begin
        Found := True;
        Win32DrawScrollbars(E^.Base.Handle, Data);
      end;
    end;
    Clip := AClip;
    if E^.Properties.Style.Overflow in [ovHidden, ovScroll] then
      Clip := Win32IntersectScrollbarRect(AClip, E^.AbsoluteBounds);
    Kids := SortedChildren(E);
    for J := 0 to High(Kids) do begin
      Index := -1;
      if E^.Properties.Control = ckTabView then
        Index := ChildIndex(E, Kids[J]);
      Walk(Kids[J], AVisible and IsLaidOut(E, Kids[J], Index), Clip);
    end;
    Data := PTopazWin32Scrollbars(E^.Properties.ScrollbarOverlay);
    if Data <> nil then
      for Axis := 1 to 2 do
        if (Data^.Overlay[Axis] <> 0) and IsWindowVisible(Data^.Overlay[Axis]) then
          Win32PositionScrollbarOverlay(Data^.Overlay[Axis], False, True);
  end;

begin
  ScreenOrigin := Point(0, 0);
  Found := False;
  if not ClientToScreen(AWindow^.Base.Handle, ScreenOrigin) then
    RaiseLastOSError;
  for I := 0 to High(AWindow^.Elements) do
    Walk(AWindow^.Elements[I], IsWindowVisible(AWindow^.Base.Handle) and
      not IsIconic(AWindow^.Base.Handle),
      WindowClientRect(AWindow));
  PTopazWin32WindowMetadata(AWindow^.Base.Metadata)^.HasScrollbars := Found;
end;

procedure Win32ScrollNative(AHandle: HWND; AData: PTopazWin32Scrollbars;
  ACommand, APosition: Integer);
var
  Info: TScrollInfo;
  Track, Thumb: TTopazUIRect;
  Item: TRect;
  Node: HTREEITEM;
  I, Direction, PreviousPosition: Integer;
  PreviousDistance: Int64;
  WasPainting: Boolean;
begin
  if not Win32ScrollbarRects(AHandle, AData^.Axis = 1, Track, Thumb, Info) then
    exit;
  if ACommand in [SB_THUMBTRACK, SB_THUMBPOSITION] then begin
    APosition := Math.Max(Info.nMin, Math.Min(
      Int64(Info.nMax) - Math.Max(1, Info.nPage) + 1, APosition));
    case AData^.Element^.Properties.Control of
      ckTextbox: begin
        if AData^.Axis = 1 then
          SendMessageW(AHandle, EM_LINESCROLL, 0, APosition - Info.nPos)
        else
          SendMessageW(AHandle, EM_LINESCROLL, APosition - Info.nPos, 0);
        exit;
      end;
      ckListBox, ckCombobox: if AData^.Axis = 1 then begin
        SendMessageW(AHandle, LB_SETTOPINDEX, APosition, 0);
        exit;
      end;
      ckListView: begin
        if AData^.Axis = 1 then begin
          Item := Rect(LVIR_BOUNDS, 0, 0, 0);
          if SendMessageW(AHandle, LVM_GETITEMRECT, 0, LPARAM(@Item)) = 0 then
            raise EInvalidOperation.Create(
                TopazMessage(tmCannotMeasureAScrollableListViewRow));
          SendMessageW(AHandle, LVM_SCROLL, 0, (APosition - Info.nPos) * Item.Height);
        end else
          SendMessageW(AHandle, LVM_SCROLL, APosition - Info.nPos, 0);
        exit;
      end;
      ckTreeView: if AData^.Axis = 1 then begin
        Node := HTREEITEM(SendMessageW(AHandle, TVM_GETNEXTITEM, TVGN_FIRSTVISIBLE, 0));
        if APosition >= Info.nPos then
          Direction := TVGN_NEXTVISIBLE
        else
          Direction := TVGN_PREVIOUSVISIBLE;
        for I := 1 to Abs(APosition - Info.nPos) do begin
          Node := HTREEITEM(SendMessageW(AHandle, TVM_GETNEXTITEM, Direction, LPARAM(Node)));
          if Node = nil then
            raise EInvalidOperation.Create(TopazMessage(tmCannotLocateAScrollableTreeRow));
        end;
        if Node <> nil then
          SendMessageW(AHandle, TVM_SELECTITEM, TVGN_FIRSTVISIBLE, LPARAM(Node));
        exit;
      end;
    end;
    if (APosition > High(Word)) or (Info.nPos > High(Word)) then begin
      WasPainting := AData^.Painting;
      AData^.Painting := True;
      try
        while Info.nPos <> APosition do begin
          PreviousPosition := Info.nPos;
          PreviousDistance := Abs(Int64(APosition) - PreviousPosition);
          if PreviousDistance >= Math.Max(1, Info.nPage) then
            Direction := SB_PAGEUP
          else
            Direction := SB_LINEUP;
          if APosition > PreviousPosition then
            Inc(Direction);
          SendMessageW(AHandle, WM_HSCROLL, Direction, 0);
          if not GetScrollInfo(AHandle, SB_HORZ, Info) then
            RaiseLastOSError;
          if Abs(Int64(APosition) - Info.nPos) >= PreviousDistance then
            break;
        end;
      finally
        AData^.Painting := WasPainting;
      end;
      exit;
    end;
  end;
  SendMessageW(AHandle, IfThen(AData^.Axis = 1, WM_VSCROLL, WM_HSCROLL),
    WPARAM(ACommand) or (WPARAM(Word(APosition)) shl 16), 0);
end;

function Win32ScrollbarProc(AHandle: HWND; AMessage: UINT; AWParam: WPARAM;
  ALParam: LPARAM; ASubclassID: UINT_PTR; AReference: DWORD_PTR): LRESULT; stdcall;
var
  Data: PTopazWin32Scrollbars;
  Client: PRect;
  Track, Thumb: TTopazUIRect;
  Info: TScrollInfo;
  WindowRect: TRect;
  Point_: TPoint;
  Axis, OldSize, Hit: Integer;
  Position, Start, Finish, Coordinate, Arrow, Travel, Extent: Double;
  Tracking: TTrackMouseEvent;

  procedure Reveal;
  begin
    Data^.Animation.Reveal;
    if SetTimer(AHandle, TPZ_SCROLLBAR_TIMER, 16, nil) = 0 then
      RaiseLastOSError;
  end;

  procedure MousePoint;
  begin
    if not GetCursorPos(Point_) or not GetWindowRect(AHandle, WindowRect) then
      RaiseLastOSError;
    Dec(Point_.X, WindowRect.Left);
    Dec(Point_.Y, WindowRect.Top);
  end;

  procedure Drag;
  begin
    if not Win32ScrollbarRects(AHandle, Data^.Axis = 1, Track, Thumb, Info) then
      exit;
    if Data^.Axis = 1 then begin
      Arrow := Math.Min(Track.Width, Track.Height / 2);
      Coordinate := Point_.Y - Track.Top;
      Travel := Track.Height - Arrow * 2 - Thumb.Height;
    end else begin
      Arrow := Math.Min(Track.Height, Track.Width / 2);
      Coordinate := Point_.X - Track.Left;
      Travel := Track.Width - Arrow * 2 - Thumb.Width;
    end;
    Extent := Int64(Info.nMax) - Info.nMin - Math.Max(1, Info.nPage) + 1;
    if (Travel <= 0) or (Extent <= 0) then
      exit;
    Position := Info.nMin + Math.Max(0, Math.Min(1,
      (Coordinate - Arrow - Data^.DragOffset) / Travel)) * Extent;
    Win32ScrollNative(AHandle, Data, SB_THUMBTRACK, Round(Position));
  end;

begin
  Data := PTopazWin32Scrollbars(AReference);
  if (Data^.Element^.Properties.Control = ckCombobox) and
    Win32ForwardScrollbarMouse(Data^.Element, AMessage, AWParam) then
    exit(0);
  if AMessage = WM_NCDESTROY then begin
    KillTimer(AHandle, TPZ_SCROLLBAR_TIMER);
    Win32DestroyScrollbarOverlays(Data);
    RemovePropW(AHandle, TPZ_SCROLLBAR_PROP);
    Result := TopazDefSubclassProc(AHandle, AMessage, AWParam, ALParam);
    Dispose(Data);
    exit;
  end;
  if AMessage = WM_NCCALCSIZE then begin
    Result := TopazDefSubclassProc(AHandle, AMessage, AWParam, ALParam);
    if AWParam <> 0 then
      Client := @PNCCALCSIZEPARAMS(ALParam)^.rgrc[0]
    else
      Client := PRect(ALParam);
    if (GetWindowLongPtrW(AHandle, GWL_STYLE) and WS_VSCROLL) <> 0 then begin
      OldSize := TopazGetSystemMetricsForDpi(SM_CXVSCROLL, GetDpiForWindow(AHandle));
      if (GetWindowLongPtrW(AHandle, GWL_EXSTYLE) and WS_EX_LEFTSCROLLBAR) <> 0 then
        Dec(Client^.Left, OldSize)
      else
        Inc(Client^.Right, OldSize);
    end;
    if (GetWindowLongPtrW(AHandle, GWL_STYLE) and WS_HSCROLL) <> 0 then
      Inc(Client^.Bottom, TopazGetSystemMetricsForDpi(SM_CYHSCROLL,
        GetDpiForWindow(AHandle)));
    Client^.Right := Math.Max(Client^.Left, Client^.Right);
    Client^.Bottom := Math.Max(Client^.Top, Client^.Bottom);
    exit;
  end;
  if (AMessage in [WM_NCHITTEST, WM_NCMOUSEMOVE, WM_NCLBUTTONDOWN, WM_NCLBUTTONDBLCLK]) or
    (AMessage = WM_MOUSEMOVE) or (AMessage = WM_LBUTTONDOWN) or
    (AMessage = WM_LBUTTONDBLCLK) then begin
    MousePoint;
    Hit := 0;
    for Axis := 1 to 2 do
      if Win32ScrollbarRects(AHandle, Axis = 1, Track, Thumb, Info) and
        Track.Contains(Point_.X, Point_.Y) then begin
          Hit := Axis;
          break;
          end;
    if AMessage = WM_NCHITTEST then begin
      if Hit <> 0 then
        exit(HTCLIENT);
    end else if ((AMessage = WM_NCMOUSEMOVE) or (AMessage = WM_MOUSEMOVE)) and
      (Data^.Axis = 0) then begin
      if Hit <> Data^.HoverAxis then
        Reveal;
      Data^.HoverAxis := Hit;
      FillChar(Tracking, SizeOf(Tracking), 0);
      Tracking.cbSize := SizeOf(Tracking);
      Tracking.dwFlags := TME_LEAVE;
      if AMessage = WM_NCMOUSEMOVE then
        Tracking.dwFlags := Tracking.dwFlags or TME_NONCLIENT;
      Tracking.hwndTrack := AHandle;
      if not TopazTrackMouseEvent(Tracking) then
        RaiseLastOSError;
      Win32DrawScrollbars(AHandle, Data);
      if Hit <> 0 then
        exit(0);
    end else if (Hit <> 0) and ((AMessage = WM_LBUTTONDOWN) or
      (AMessage = WM_LBUTTONDBLCLK) or (AMessage = WM_NCLBUTTONDOWN) or
      (AMessage = WM_NCLBUTTONDBLCLK)) then begin
      Data^.Axis := Hit;
      Data^.NextRepeat := GetTickCount64 + 400;
      Reveal;
      Data^.HoverAxis := Hit;
      SetCapture(AHandle);
      if Hit = 1 then begin
        Coordinate := Point_.Y;
        Start := Track.Top;
        Finish := Track.Bottom;
        Arrow := Math.Min(Track.Width, Track.Height / 2);
        Data^.DragOffset := Coordinate - Thumb.Top;
      end else begin
        Coordinate := Point_.X;
        Start := Track.Left;
        Finish := Track.Right;
        Arrow := Math.Min(Track.Height, Track.Width / 2);
        Data^.DragOffset := Coordinate - Thumb.Left;
      end;
      Data^.Tracking := (Coordinate >= Start + Arrow) and (Coordinate < Finish - Arrow);
      if Data^.Tracking then begin
        if not Thumb.Contains(Point_.X, Point_.Y) then begin
          if Hit = 1 then
            Data^.DragOffset := Thumb.Height / 2
          else
            Data^.DragOffset := Thumb.Width / 2;
        end;
        Drag;
      end else begin
        if Coordinate < Start + Arrow then
          Data^.Command := SB_LINEUP
        else
          Data^.Command := SB_LINEDOWN;
        Win32ScrollNative(AHandle, Data, Data^.Command, 0);
      end;
      Win32DrawScrollbars(AHandle, Data);
      exit(0);
    end;
  end;
  if (AMessage = WM_MOUSEMOVE) and (Data^.Axis <> 0) then begin
    MousePoint;
    if Data^.Tracking then
      Drag;
    Win32DrawScrollbars(AHandle, Data);
    exit(0);
  end;
  if (AMessage = WM_TIMER) and (AWParam = TPZ_SCROLLBAR_TIMER) then begin
    if (Data^.Axis <> 0) and not Data^.Tracking and
      (GetTickCount64 >= Data^.NextRepeat) then begin
      Win32ScrollNative(AHandle, Data, Data^.Command, 0);
      Data^.NextRepeat := GetTickCount64 + 60;
    end;
    if not Data^.Animation.Advance(Data^.HoverAxis <> 0, Data^.Axis <> 0,
      weNoAnimations in Data^.Element^.Window^.Effects) then
      KillTimer(AHandle, TPZ_SCROLLBAR_TIMER);
    Win32DrawScrollbars(AHandle, Data);
    exit(0);
  end;
  if ((AMessage = WM_LBUTTONUP) or (AMessage = WM_CAPTURECHANGED) or
    (AMessage = WM_CANCELMODE)) and (Data^.Axis <> 0) then begin
    Win32ScrollNative(AHandle, Data, SB_ENDSCROLL, 0);
    Data^.Axis := 0;
    Data^.Tracking := False;
    Reveal;
    if GetCapture = AHandle then
      ReleaseCapture;
    Win32DrawScrollbars(AHandle, Data);
    if AMessage = WM_LBUTTONUP then
      exit(0);
  end;

  if (AMessage = WM_NCMOUSELEAVE) or (AMessage = WM_MOUSELEAVE) then begin
    Data^.HoverAxis := 0;
    Reveal;
    Win32DrawScrollbars(AHandle, Data);
  end;

  Result := TopazDefSubclassProc(AHandle, AMessage, AWParam, ALParam);
  case AMessage of
    WM_NCPAINT, WM_PAINT, WM_SIZE, WM_WINDOWPOSCHANGED, WM_SHOWWINDOW,
    WM_VSCROLL, WM_HSCROLL, WM_MOUSEWHEEL,
    WM_MOUSEHWHEEL, WM_KEYDOWN, WM_SETTEXT, LB_ADDSTRING, LB_DELETESTRING,
    LB_RESETCONTENT, LB_SETTOPINDEX, EM_LINESCROLL, LVM_SCROLL, TVM_SELECTITEM:
      begin
        if (Data^.Axis <> 0) and
          (Data^.Element^.Properties.Control in [ckListView, ckTreeView]) and
          ((AMessage = LVM_SCROLL) or (AMessage = TVM_SELECTITEM) or
          (AMessage = WM_VSCROLL) or (AMessage = WM_HSCROLL)) then
          if not UpdateWindow(AHandle) then
            RaiseLastOSError;
        if (AMessage <> WM_PAINT) and (AMessage <> WM_NCPAINT) and
          (AMessage <> WM_SIZE) and (AMessage <> WM_WINDOWPOSCHANGED) and
          (AMessage <> WM_SHOWWINDOW) then
          Reveal;
        Win32DrawScrollbars(AHandle, Data);
      end;
  end;
end;

procedure Win32StyleScrollbars(AHandle: HWND; AElement: PTopazUIElement);
var
  Data: PTopazWin32Scrollbars;
  Size: Integer;
begin
  Data := PTopazWin32Scrollbars(GetPropW(AHandle, TPZ_SCROLLBAR_PROP));

  if not Assigned(Data) then begin
    New(Data);
    Data^ := Default(TTopazWin32Scrollbars);
    Data^.Element := AElement;
    Data^.Source := AHandle;
    Data^.Painting := False;
    Data^.Axis := 0;
    Data^.HoverAxis := 0;
    Data^.Tracking := False;
    Data^.Width := -1;
    Data^.Animation := Default(TTopazUIScrollbarAnimation);

    if not SetPropW(AHandle, TPZ_SCROLLBAR_PROP, HANDLE(Data)) then begin
      Dispose(Data);
      RaiseLastOSError;
    end;

    if not TopazSetWindowSubclass(AHandle, @Win32ScrollbarProc, 2, DWORD_PTR(Data)) then begin
      RemovePropW(AHandle, TPZ_SCROLLBAR_PROP);
      Dispose(Data);
      raise EInvalidOperation.Create(TopazMessage(tmCannotSubclassNativeScrollbars));
    end;
  end;

  Size := Win32ScrollbarWidth(AElement);

  if Data^.Width <> Size then begin
    Data^.Width := Size;
    if not SetWindowPos(AHandle, 0, 0, 0, 0, 0,
      SWP_NOMOVE or SWP_NOSIZE or SWP_NOZORDER or SWP_NOACTIVATE or SWP_FRAMECHANGED) then
        RaiseLastOSError;
  end;

  Win32DrawScrollbars(AHandle, Data);
end;

type

  { TTopazComboBoxInfo }

  TTopazComboBoxInfo = record
    cbSize: DWORD;
    rcItem, rcButton: TRect;
    stateButton: DWORD;
    hwndCombo, hwndItem, hwndList: HWND;
  end;

function TopazGetComboBoxInfo(AHandle: HWND; var AInfo: TTopazComboBoxInfo): BOOL; stdcall;
  external 'user32.dll' name 'GetComboBoxInfo';

procedure Win32StyleComboScrollbars(AElement: PTopazUIElement);
var
  Info: TTopazComboBoxInfo;
begin
  FillChar(Info, SizeOf(Info), 0);
  Info.cbSize := SizeOf(Info);

  if not TopazGetComboBoxInfo(AElement^.Base.Handle, Info) then
    RaiseLastOSError;

  if Info.hwndList <> 0 then
    Win32StyleScrollbars(Info.hwndList, AElement);
end;
