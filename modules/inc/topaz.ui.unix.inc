{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type

  { TTopazGtkState }

  TTopazGtkState = record
    Opacity: Double;
    Shadow: Boolean;
    ShadowColor: TTopazUIColor;
    ShadowX, ShadowY, ShadowBlur: Double;
  end;

  PTopazGtkContext = ^TTopazGtkContext;

  { TTopazGtkContext }

  TTopazGtkContext = record
    Cr: PCairo;
    State: TTopazGtkState;
    Stack: array of TTopazGtkState;
  end;

  PTopazGtkWindow = ^TTopazGtkWindow;

  { TTopazGtkWindow }

  TTopazGtkWindow = record
    Owner: PTopazUIWindow;
    Window, Box, Canvas, Header: PGtkWidget;
    Style: Pointer;
    Serial: Cardinal;
    Placed, Clear, Shaped, Argb, Rounded: Boolean;
    BtnMin, BtnMax, BtnClose: PGtkWidget;
    Backdrop: Pointer;
    LastX, LastY: Integer;
    MenuMeta: Pointer;
    Context: TTopazGtkContext;
    Popup, FramePending, Closing: Boolean;
    DelayedFrameDue: QWord;
    ClientWidth, ClientHeight: Integer;
    FadeStart: QWord;
    FadeDuration: Integer;
    ShadowWin: PGtkWidget;
    SlideStart: QWord;
    SlideX, SlideY: Integer;
    SlideTimer: Cardinal;
    SlideComp, ShadowPending: Boolean;
    ShadowSurf: Pointer;
    CursorName: ShortString;
    ScrollAnims: TTopazUIElements;
    ScrollTimer: Cardinal;
  end;

procedure GtkRoundPath(ACr: PCairo; AX, AY, AW, AH, AR: Double); forward;
procedure GtkPopupUnmap(AWidget: PGtkWidget; AData: PTopazGtkWindow); cdecl; forward;
procedure GtkDestroyShadow(AMeta: PTopazGtkWindow); forward;
procedure GtkHideShadow(AMeta: PTopazGtkWindow); forward;

var
  GtkDeadWindows: array of Pointer;
  GtkKeys: array[0..255] of Boolean;
  GtkLastClickTick: QWord = 0;
  GtkLastClickWindow: PTopazUIWindow = nil;
  GtkLastClick: TPoint;
  GtkNameSet: Boolean = False;
  GtkEventsHooked: Boolean = False;
  GtkAppActive: Boolean = False;
  GtkWindowSerial: Cardinal = 0;

function GtkWindowCanvas(AWindow: PTopazUIWindow): PGtkWidget; forward;

{$i topaz.ui.unix.canvas.inc}
{$i topaz.ui.unix.menus.inc}
{$i topaz.ui.unix.tray.inc}
{$i topaz.ui.unix.elements.inc}

function GtkWindowCanvas(AWindow: PTopazUIWindow): PGtkWidget;
begin
  Result := nil;
  if Assigned(AWindow) and Assigned(AWindow^.Base.Metadata) then
    Result := PTopazGtkWindow(AWindow^.Base.Metadata)^.Canvas;
end;

procedure InitializeUI;
begin
end;

procedure FinalizeUI;
begin
end;

function WindowClientRect(AWindow: PTopazUIWindow): TTopazUIRect;
var
  Meta: PTopazGtkWindow;
begin
  Meta := PTopazGtkWindow(AWindow^.Base.Metadata);
  if Assigned(Meta) and (Meta^.ClientWidth > 1) then
    Result := TTopazUIRect.Bounds(0, 0, Meta^.ClientWidth, Meta^.ClientHeight)
  else
    Result := TTopazUIRect.Bounds(0, 0, AWindow^.Base.Box.Width, AWindow^.Base.Box.Height);
end;

procedure InvalidateWindowRect(AWindow: PTopazUIWindow; const ARect: TTopazUIRect);
begin
  if not Assigned(AWindow) or (GtkWindowCanvas(AWindow) = nil) then
    exit;
  if (ARect.Width <= 0) or (ARect.Height <= 0) then
    exit;
  gtk_widget_queue_draw_area(GtkWindowCanvas(AWindow), Floor(ARect.Left) - 1,
    Floor(ARect.Top) - 1, Ceil(ARect.Width) + 2, Ceil(ARect.Height) + 2);
end;

procedure PlatformElementsChanged(AWindow: PTopazUIWindow);
begin
  if Assigned(AWindow) and (GtkWindowCanvas(AWindow) <> nil) then
    gtk_widget_queue_draw(GtkWindowCanvas(AWindow));
end;

function GtkScrollTick(AData: PTopazGtkWindow): cint; cdecl;
var
  I: SizeInt;
  E: PTopazUIElement;
  Active: Boolean;
begin
  Result := 0;
  if (AData = nil) or AData^.Closing or (AData^.Owner = nil) then
    exit;
  for I := High(AData^.ScrollAnims) downto 0 do begin
    E := AData^.ScrollAnims[I];
    Active := E^.Properties.ScrollAnimation.Advance(E^.Properties.ScrollHoverAxis <> 0,
      E^.Properties.ScrollDragAxis <> 0, weNoAnimations in AData^.Owner^.Effects);
    Active := Active or (E^.Properties.ScrollHoverAxis <> 0) or (E^.Properties.ScrollDragAxis <> 0);
    if not Active then
      Delete(AData^.ScrollAnims, I, 1);
  end;
  if AData^.Canvas <> nil then
    gtk_widget_queue_draw(AData^.Canvas);
  if Length(AData^.ScrollAnims) = 0 then begin
    AData^.ScrollTimer := 0;
    exit;
  end;
  Result := 1;
end;

procedure PlatformAnimateScrollbar(AElement: PTopazUIElement);
var
  Track, Thumb: TTopazUIRect;
  Meta: PTopazGtkWindow;
  I: SizeInt;
  Found: Boolean;
begin
  if not Assigned(AElement^.Window) or (AElement^.Window^.Base.Metadata = nil) then
    exit;
  if not ElementScrollBar(AElement, True, Track, Thumb) and
    not ElementScrollBar(AElement, False, Track, Thumb) then
      exit;
  Meta := PTopazGtkWindow(AElement^.Window^.Base.Metadata);
  AElement^.Properties.ScrollAnimation.Reveal;
  Found := False;
  for I := 0 to High(Meta^.ScrollAnims) do
    if Meta^.ScrollAnims[I] = AElement then
      Found := True;
  if not Found then
    Insert(AElement, Meta^.ScrollAnims, Length(Meta^.ScrollAnims));
  if Meta^.ScrollTimer = 0 then
    Meta^.ScrollTimer := g_timeout_add(16, @GtkScrollTick, Meta);
  AElement^.InvalidatePaint;
end;

procedure GtkForgetScrollElement(AElement: PTopazUIElement);
var
  Meta: PTopazGtkWindow;
  I: SizeInt;
begin
  if not Assigned(AElement^.Window) or (AElement^.Window^.Base.Metadata = nil) then
    exit;
  Meta := PTopazGtkWindow(AElement^.Window^.Base.Metadata);
  for I := High(Meta^.ScrollAnims) downto 0 do
    if Meta^.ScrollAnims[I] = AElement then
      Delete(Meta^.ScrollAnims, I, 1);
end;

procedure GtkPaintScrollbars(var ACanvas: TTopazUIElementCanvas; AWindow: PTopazUIWindow);
var
  I: SizeInt;

  procedure Walk(E: PTopazUIElement);
  var
    J, Axis, Index: SizeInt;
    Track, Thumb: TTopazUIRect;
    Origin: TPointF;
    Kids: TTopazUIElements;
  begin
    if not E^.Properties.Visible or (E^.Properties.Style.Display = udNone) then
      exit;
    ACanvas.Save;
    try
      Origin := E^.AbsoluteOrigin;
      ACanvas.Translate(Origin.X, Origin.Y);
      if E^.Properties.Style.Overflow in [ovHidden, ovScroll] then
        ACanvas.ClipRect(TTopazUIRect.Bounds(0, 0, E^.Base.Box.Width, E^.Base.Box.Height));
      ACanvas.Translate(-Origin.X, -Origin.Y);
      Kids := SortedChildren(E);
      for J := 0 to High(Kids) do begin
        Index := -1;
        if E^.Properties.Control = ckTabView then
          Index := ChildIndex(E, Kids[J]);
        if IsLaidOut(E, Kids[J], Index) then
          Walk(Kids[J]);
      end;
      ACanvas.Translate(Origin.X, Origin.Y);
      if E^.Properties.Kind <> ekNative then
        for Axis := 1 to 2 do
          if ElementScrollBar(E, Axis = 1, Track, Thumb) then
            DrawStyledScrollbar(ACanvas, E^.Properties.Style.Scrollbar, Track, Thumb,
              Axis = 1, E^.Properties.ScrollHoverAxis = Axis,
              E^.Properties.ScrollDragAxis = Axis, E^.Properties.ScrollAnimation.Opacity,
              E^.Properties.ScrollAnimation.Expansion);
    finally
      ACanvas.Restore;
    end;
  end;
begin
  for I := 0 to High(AWindow^.Elements) do
    Walk(AWindow^.Elements[I]);
end;

procedure GtkSendPaint(AWindow: PTopazUIWindow; var ACanvas: TTopazUIElementCanvas);
var
  Ev: TTopazUIEvent;
begin
  Ev := TTopazUIEvent.Create(uiePaint, AWindow);
  Ev.DrawCanvas := @ACanvas;
  Ev.Dimensions := TPoint.Create(AWindow^.Base.Box.Width, AWindow^.Base.Box.Height);
  AWindow^.Base.SendEvent(Ev);
end;

procedure GtkPaintWindow(AData: PTopazGtkWindow; ACr: PCairo);
var
  Canvas: TTopazUIElementCanvas;
  Window: PTopazUIWindow;
  X1, Y1, X2, Y2: Double;
  Roots: TTopazUIElements;
  I: SizeInt;
  E: PTopazUIElement;
  Brush: TTopazUIElementShapeBrush;
begin
  Window := AData^.Owner;
  GtkBeginCanvas(AData^.Context, ACr, Window, Canvas);
  cairo_save(ACr);
  try
    if AData^.Popup and AData^.Shaped and (weShadow in Window^.Effects) then begin
      GtkRoundPath(ACr, 0, 0, Window^.Base.Box.Width, Window^.Base.Box.Height, 8);
      cairo_clip(ACr);
    end;
    cairo_clip_extents(ACr, @X1, @Y1, @X2, @Y2);
    if AData^.Clear then begin
      cairo_set_operator(ACr, 1);
      cairo_set_source_rgba(ACr, ((Window^.Color shr 24) and $FF) / 255,
        ((Window^.Color shr 16) and $FF) / 255, ((Window^.Color shr 8) and $FF) / 255,
        (Window^.Color and $FF) / 255);
      cairo_paint(ACr);
      cairo_set_operator(ACr, 2);
    end else begin
      Brush.SetSolid(Window^.Color);
      Canvas.FillRect(TTopazUIRect.Create(X1, Y1, X2, Y2), Brush);
    end;
    Roots := Copy(Window^.Elements);
    for I := 0 to High(Roots) do begin
      E := Roots[I];
      if ((E^.Properties.Kind = ekNative) and not E^.Properties.Container) or
        not E^.Properties.Visible then
          continue;
      Canvas.Save;
      Canvas.Translate(E^.Base.Box.Left, E^.Base.Box.Top);
      E^.Paint(Canvas, TTopazUIRect.Bounds(X1 - E^.Base.Box.Left, Y1 - E^.Base.Box.Top,
        X2 - X1, Y2 - Y1));
      Canvas.Restore;
    end;
    GtkPaintScrollbars(Canvas, Window);
    if Window^.Base.Handlers.Has('paint') or Assigned(Window^.Base.Events) then begin
      Canvas.Save;
      GtkSendPaint(Window, Canvas);
      Canvas.Restore;
    end;
  finally
    while Length(AData^.Context.Stack) > 0 do
      Canvas.Restore;
    cairo_restore(ACr);
  end;
end;

const
  GTK_WINDOW_RADIUS = 8;

procedure GtkPaintBase(AWindow: PTopazUIWindow; ACr: PCairo);
begin
  if weDark in AWindow^.Effects then
    cairo_set_source_rgba(ACr, 0.17, 0.17, 0.17, 1)
  else
    cairo_set_source_rgba(ACr, 0.953, 0.953, 0.953, 1);
  cairo_paint(ACr);
end;

function GtkDraw(AWidget: PGtkWidget; ACr: PCairo; AData: PTopazGtkWindow): cint; cdecl;
var
  Surface: Pointer;
  Cr: PCairo;
  Region: Pointer;
  W, H, I, J, Stride: Integer;
  Data: PByte;
begin
  Result := 0;
  if gtk_cairo_should_draw_window(ACr, gtk_layout_get_bin_window(AWidget)) = 0 then
    exit;
  if not AData^.Shaped then begin
    if not AData^.Rounded then begin
      if AData^.Owner^.Effects * [weBlur, weBackdrop, weDark] <> [] then
        GtkPaintBase(AData^.Owner, ACr);
      GtkPaintWindow(AData, ACr);
      exit;
    end;
    cairo_save(ACr);
    if not AData^.Owner^.FullScreen and (gtk_window_is_maximized(AData^.Window) = 0) then begin
      GtkRoundRectPath(ACr, TTopazUIRect.Bounds(0, 0, gtk_widget_get_allocated_width(AWidget),
        gtk_widget_get_allocated_height(AWidget)), GTK_WINDOW_RADIUS);
      cairo_clip(ACr);
    end;
    if AData^.Owner^.Effects * [weBlur, weBackdrop, weDark] <> [] then
      GtkPaintBase(AData^.Owner, ACr)
    else
      gtk_render_background(gtk_widget_get_style_context(AData^.Window), ACr, 0, 0,
        gtk_widget_get_allocated_width(AWidget), gtk_widget_get_allocated_height(AWidget));
    GtkPaintWindow(AData, ACr);
    cairo_restore(ACr);
    exit;
  end;
  W := Math.Max(1, gtk_widget_get_allocated_width(AWidget));
  H := Math.Max(1, gtk_widget_get_allocated_height(AWidget));
  Surface := cairo_image_surface_create(0, W, H);
  Cr := cairo_create(Surface);
  GtkPaintWindow(AData, Cr);
  cairo_destroy(Cr);
  cairo_surface_flush(Surface);
  if AData^.Argb then begin
    cairo_save(ACr);
    cairo_set_operator(ACr, 1);
    cairo_set_source_rgba(ACr, 0, 0, 0, 0);
    cairo_paint(ACr);
    cairo_restore(ACr);
    if AData^.Backdrop <> nil then begin
      cairo_set_source_surface(ACr, AData^.Backdrop, 0, 0);
      cairo_mask_surface(ACr, Surface, 0, 0);
    end;
    cairo_set_source_surface(ACr, Surface, 0, 0);
    cairo_paint(ACr);
    cairo_surface_destroy(Surface);
    exit;
  end;
  Data := cairo_image_surface_get_data(Surface);
  Stride := cairo_image_surface_get_stride(Surface);
  for J := 0 to H - 1 do
    for I := 0 to W - 1 do
      if Data[J * Stride + I * 4 + 3] < 100 then
        PCardinal(Data + J * Stride + I * 4)^ := 0;
  cairo_surface_mark_dirty(Surface);
  Region := gdk_cairo_region_create_from_surface(Surface);
  gdk_window_shape_combine_region(gtk_widget_get_window(AData^.Window), Region, 0, 0);
  cairo_region_destroy(Region);
  if AData^.Backdrop <> nil then begin
    cairo_set_source_surface(ACr, AData^.Backdrop, 0, 0);
    cairo_paint(ACr);
  end;
  cairo_set_source_surface(ACr, Surface, 0, 0);
  cairo_paint(ACr);
  cairo_surface_destroy(Surface);
end;

procedure GtkFillModifiers(var AEvent: TTopazUIEvent; ASource: Pointer);
var
  State: cuint;
begin
  State := 0;
  gdk_event_get_state(ASource, @State);
  AEvent.ShiftKey := State and 1 <> 0;
  AEvent.CtrlKey := State and 4 <> 0;
  AEvent.AltKey := State and 8 <> 0;
  AEvent.MetaKey := State and (1 shl 26) <> 0;
  if State and 256 <> 0 then
    AEvent.MouseButtons := AEvent.MouseButtons or 1;
  if State and 1024 <> 0 then
    AEvent.MouseButtons := AEvent.MouseButtons or 2;
  if State and 512 <> 0 then
    AEvent.MouseButtons := AEvent.MouseButtons or 4;
end;

function GtkRoute(AData: PTopazGtkWindow; var AEvent: TTopazUIEvent): Boolean;
var
  Window: PTopazUIWindow;
begin
  Window := AData^.Owner;
  Result := Window^.Base.SendEvent(AEvent);
  if not Result and (Window^.Base.Handle <> 0) then
    Result := Window^.RouteEvent(@AEvent);
end;

function GtkMouse(AData: PTopazGtkWindow; ASource: Pointer; AType: TTopazUIEventType): TTopazUIEvent;
var
  X, Y: Double;
  OX, OY: cint;
begin
  Result := TTopazUIEvent.Create(AType, AData^.Owner);
  X := 0;
  Y := 0;
  gdk_event_get_coords(ASource, @X, @Y);
  Result.LocalPosition := TPoint.Create(Round(X), Round(Y));
  OX := 0;
  OY := 0;
  gdk_window_get_origin(gtk_layout_get_bin_window(AData^.Canvas), @OX, @OY);
  Result.GlobalPosition := TPoint.Create(OX + Round(X), OY + Round(Y));
  AData^.Owner^.MousePosition := Result.LocalPosition;
  GtkFillModifiers(Result, ASource);
end;

function GtkButtonMask(ASource: Pointer): Byte;
var
  Button: cuint;
begin
  Button := 0;
  gdk_event_get_button(ASource, @Button);
  case Button of
    1: Result := 1;
    2: Result := 4;
    3: Result := 2;
    8: Result := 8;
    9: Result := 16;
    else
      Result := 0;
  end;
end;

function GtkResizeEdge(AData: PTopazGtkWindow; AX, AY: Integer): cint;
const
  Grip = 6;
var
  W, H: Integer;
  Row, Col: Integer;
begin
  Result := -1;
  if AData^.Owner^.Titlebar.Visible or not AData^.Owner^.Resizeable or (AData^.Owner^.Border.Style = wbsPlain) then
    exit;
  if (gtk_window_is_maximized(AData^.Window) <> 0) or AData^.Owner^.FullScreen then
    exit;
  W := gtk_widget_get_allocated_width(PGtkWidget(AData^.Canvas));
  H := gtk_widget_get_allocated_height(PGtkWidget(AData^.Canvas));
  Col := 1;
  if AX < Grip then
    Col := 0
  else if AX >= W - Grip then
    Col := 2;
  Row := 1;
  if AY < Grip then
    Row := 0
  else if AY >= H - Grip then
    Row := 2;
  if (Row = 1) and (Col = 1) then
    exit;
  case Row * 3 + Col of
    0: Result := 0;
    1: Result := 1;
    2: Result := 2;
    3: Result := 3;
    5: Result := 4;
    6: Result := 5;
    7: Result := 6;
    8: Result := 7;
  end;
end;

function GtkButtonEvent(AWidget: PGtkWidget; ASource: Pointer; AData: PTopazGtkWindow): cint; cdecl;
var
  Ev: TTopazUIEvent;
  Kind: cint;
  Edge: cint;
begin
  Result := 0;
  if gdk_event_get_window(ASource) <> gtk_layout_get_bin_window(AWidget) then
    exit;
  Kind := gdk_event_get_event_type(ASource);
  if (Kind = 4) and (GtkButtonMask(ASource) = 1) then begin
    Ev := GtkMouse(AData, ASource, uieMouseDown);
    Edge := GtkResizeEdge(AData, Ev.LocalPosition.X, Ev.LocalPosition.Y);
    if Edge >= 0 then begin
      gtk_window_begin_resize_drag(AData^.Window, Edge, 1, Ev.GlobalPosition.X, Ev.GlobalPosition.Y, 0);
      exit(1);
    end;
  end;
  if (Kind = 5) or (Kind = 6) then
    exit(1);
  if Kind = 7 then
    Ev := GtkMouse(AData, ASource, uieMouseUp)
  else
    Ev := GtkMouse(AData, ASource, uieMouseDown);
  Ev.MouseButtons := GtkButtonMask(ASource);
  Ev.MouseClicks := 1;
  if Kind = 4 then begin
    gtk_widget_grab_focus(AWidget);
    if (GetTickCount64 - GtkLastClickTick < 400) and (GtkLastClickWindow = AData^.Owner) and
      (Abs(GtkLastClick.X - Ev.LocalPosition.X) < 5) and
      (Abs(GtkLastClick.Y - Ev.LocalPosition.Y) < 5) then begin
        Ev.MouseClicks := 2;
        GtkLastClickTick := 0;
      end else
        GtkLastClickTick := GetTickCount64;
    GtkLastClick := Ev.LocalPosition;
    GtkLastClickWindow := AData^.Owner;
  end;
  GtkRoute(AData, Ev);
  if (Kind = 4) and (GtkButtonMask(ASource) = 2) and (AData^.Owner^.Base.Handle <> 0) then begin
    Ev.&Type := uieContextMenu;
    GtkRoute(AData, Ev);
  end;
  Result := 1;
end;

function GtkCursorName(const AName: UnicodeString): ShortString;
begin
  case LowerCase(AName) of
    'hand', 'pointer': Result := 'pointer';
    'text', 'ibeam': Result := 'text';
    'wait': Result := 'wait';
    'busy', 'progress': Result := 'progress';
    'cross', 'crosshair': Result := 'crosshair';
    'sizewe', 'ew', 'resizeh', 'ew-resize', 'col-resize': Result := 'ew-resize';
    'sizens', 'ns', 'resizev', 'ns-resize', 'row-resize': Result := 'ns-resize';
    'sizenwse', 'nwse', 'nwse-resize': Result := 'nwse-resize';
    'sizenesw', 'nesw', 'nesw-resize': Result := 'nesw-resize';
    'sizeall', 'move', 'all-scroll': Result := 'move';
    'no', 'forbidden', 'not-allowed': Result := 'not-allowed';
    'help': Result := 'help';
    'up': Result := 'n-resize';
    'grab': Result := 'grab';
    'grabbing': Result := 'grabbing';
  else
    Result := 'default';
  end;
end;

procedure GtkApplyCursor(AData: PTopazGtkWindow; AX, AY: Double);
var
  Element: PTopazUIElement;
  Name: ShortString;
  Cursor: Pointer;
  Win: Pointer;
  Edge: cint;
begin
  Name := 'default';
  Edge := GtkResizeEdge(AData, Round(AX), Round(AY));
  if Edge >= 0 then begin
    case Edge of
      0: Name := 'nw-resize';
      1: Name := 'n-resize';
      2: Name := 'ne-resize';
      3: Name := 'w-resize';
      4: Name := 'e-resize';
      5: Name := 'sw-resize';
      6: Name := 's-resize';
      7: Name := 'se-resize';
    end;
  end else if AData^.Owner^.DragActive then begin
    if AData^.Owner^.DragAccepted then
      Name := 'move'
    else
      Name := 'not-allowed';
  end else begin
    Element := AData^.Owner^.HitTestElements(AX, AY);
    while Assigned(Element) do begin
      if Element^.Properties.Cursor <> '' then begin
        Name := GtkCursorName(Element^.Properties.Cursor);
        break;
      end;
      if Element^.ParentType <> eptElement then
        break;
      Element := Element^.ParentElement;
    end;
  end;
  if AData^.CursorName = Name then
    exit;
  AData^.CursorName := Name;
  Win := gtk_layout_get_bin_window(AData^.Canvas);
  if Win = nil then
    exit;
  if Name = 'default' then
    gdk_window_set_cursor(Win, nil)
  else begin
    Cursor := gdk_cursor_new_from_name(gdk_display_get_default(), PAnsiChar(AnsiString(Name)));
    gdk_window_set_cursor(Win, Cursor);
    if Cursor <> nil then
      g_object_unref(Cursor);
  end;
end;

function GtkMotionEvent(AWidget: PGtkWidget; ASource: Pointer; AData: PTopazGtkWindow): cint; cdecl;
var
  Ev: TTopazUIEvent;
begin
  Result := 0;
  if gdk_event_get_window(ASource) <> gtk_layout_get_bin_window(AWidget) then
    exit;
  Ev := GtkMouse(AData, ASource, uieMouseMove);
  GtkRoute(AData, Ev);
  if AData^.Owner^.Base.Handle <> 0 then
    GtkApplyCursor(AData, Ev.LocalPosition.X, Ev.LocalPosition.Y);
  Result := 1;
end;

function GtkLeaveEvent(AWidget: PGtkWidget; ASource: Pointer; AData: PTopazGtkWindow): cint; cdecl;
var
  Window: PTopazUIWindow;
  Old: PTopazUIElement;
  Ev: TTopazUIEvent;
begin
  Result := 0;
  Window := AData^.Owner;
  Old := Window^.HoverElement;
  if Assigned(Old) then begin
    Window^.HoverElement := nil;
    Old^.Properties.Hovered := False;
    Old^.Properties.ScrollHoverAxis := 0;
    Ev := TTopazUIEvent.Create(uieMouseLeave, Old);
    Old^.Dispatch(@Ev);
    Old^.InvalidatePaint;
  end;
end;

function GtkScrollEvent(AWidget: PGtkWidget; ASource: Pointer; AData: PTopazGtkWindow): cint; cdecl;
var
  Ev: TTopazUIEvent;
  DX, DY: Double;
  Direction: cint;
begin
  Ev := GtkMouse(AData, ASource, uieMouseWheel);
  DX := 0;
  DY := 0;
  Direction := 0;
  if gdk_event_get_scroll_direction(ASource, @Direction) <> 0 then
    case Direction of
      0: DY := -1;
      1: DY := 1;
      2: DX := -1;
      3: DX := 1;
    end
  else
    gdk_event_get_scroll_deltas(ASource, @DX, @DY);
  Ev.ScrollingDeltaX := -DX * 40;
  Ev.ScrollingDeltaY := -DY * 40;
  Result := Ord(GtkRoute(AData, Ev));
end;

function GtkVirtualKey(AKeyval: cuint): Integer;
begin
  case AKeyval of
    Ord('a')..Ord('z'): Result := AKeyval - 32;
    Ord('A')..Ord('Z'), Ord('0')..Ord('9'), 32: Result := AKeyval;
    $FF08: Result := 8;
    $FF09, $FE20: Result := 9;
    $FF0D, $FF8D: Result := 13;
    $FF1B: Result := 27;
    $FF50: Result := 36;
    $FF51: Result := 37;
    $FF52: Result := 38;
    $FF53: Result := 39;
    $FF54: Result := 40;
    $FF55: Result := 33;
    $FF56: Result := 34;
    $FF57: Result := 35;
    $FF63: Result := 45;
    $FFFF: Result := 46;
    $FFE1, $FFE2: Result := 16;
    $FFE3, $FFE4: Result := 17;
    $FFE9, $FFEA: Result := 18;
    $FFBE..$FFC9: Result := 112 + Integer(AKeyval - $FFBE);
    $FFB0..$FFB9: Result := 96 + Integer(AKeyval - $FFB0);
    else
      Result := 0;
  end;
end;

function GtkKeyEvent(AWidget: PGtkWidget; ASource: Pointer; AData: PTopazGtkWindow): cint; cdecl;
var
  Letter: LongWord;
  Ev: TTopazUIEvent;
  Keyval: cuint;
  Code: cuint32;
  Down, OnCanvas: Boolean;
  Focus: PGtkWidget;
begin
  Result := 0;
  Keyval := 0;
  gdk_event_get_keyval(ASource, @Keyval);
  Down := gdk_event_get_event_type(ASource) = 8;
  if Down then
    Ev := TTopazUIEvent.Create(uieKeyDown, AData^.Owner)
  else
    Ev := TTopazUIEvent.Create(uieKeyUp, AData^.Owner);
  GtkFillModifiers(Ev, ASource);
  Ev.MouseButtons := 0;
  Ev.KeyCode := GtkVirtualKey(Keyval);
  if Ev.KeyCode <= High(GtkKeys) then
    GtkKeys[Ev.KeyCode] := Down;
  Code := gdk_keyval_to_unicode(Keyval);
  case Ev.KeyCode of
    8, 9, 13, 27: Ev.Text := UnicodeString(WideChar(Ev.KeyCode));
    else if (Code >= 32) and (Code <> 127) then
      Ev.Text := UCS4StringToUnicodeString(UCS4String([UCS4Char(Code), UCS4Char(0)]));
  end;
  Focus := gtk_window_get_focus(AData^.Window);
  OnCanvas := (Focus = nil) or (Focus = AData^.Canvas);
  if GtkRoute(AData, Ev) then
    exit(1);
  if Down and OnCanvas and (Code >= 32) and (Code <> 127) and not Ev.CtrlKey and
    not Ev.MetaKey and (AData^.Owner^.Base.Handle <> 0) then begin
      Ev.&Type := uieChar;
      Result := Ord(GtkRoute(AData, Ev));
    end
  else if Down and OnCanvas and Ev.CtrlKey and not Ev.AltKey and not Ev.MetaKey and (AData^.Owner^.Base.Handle <> 0) then begin
    Letter := Code or $20;
    if (Code < 128) and (Letter >= Ord('a')) and (Letter <= Ord('z')) and not (AnsiChar(Letter) in ['h', 'j', 'm']) then begin
      if (Letter = Ord('z')) and Ev.ShiftKey then
        Letter := Ord('y');
      Ev.&Type := uieChar;
      Ev.Text := UnicodeString(WideChar(Letter - Ord('a') + 1));
      Result := Ord(GtkRoute(AData, Ev));
    end;
  end;
end;

function GtkPopupOpen(AWindow: PTopazUIWindow): Boolean;
var
  Meta: PTopazGtkWindow;
begin
  Meta := PTopazGtkWindow(AWindow^.Base.Metadata);
  Result := Assigned(Meta) and Meta^.Popup and not Meta^.Closing and
    not AWindow^.PassivePopup and (gtk_widget_get_visible(Meta^.Window) <> 0);
end;

function GtkDeepestPopup: PTopazUIWindow;
var
  I, J: SizeInt;
  HasChild: Boolean;
begin
  Result := nil;
  if not IsTopazApplicationInitialized then
    exit;
  for I := High(TopazApplication^.Windows) downto 0 do begin
    if not GtkPopupOpen(TopazApplication^.Windows[I]) then
      continue;
    HasChild := False;
    for J := 0 to High(TopazApplication^.Windows) do
      if (J <> I) and GtkPopupOpen(TopazApplication^.Windows[J]) and
        (TopazApplication^.Windows[J]^.Parent = TopazApplication^.Windows[I]) then
          HasChild := True;
    if not HasChild then
      exit(TopazApplication^.Windows[I]);
  end;
end;

function GtkPopupAt(AX, AY: Double): Boolean;
var
  I: SizeInt;
  Window: PTopazUIWindow;
  X, Y: cint;
begin
  Result := False;
  for I := 0 to High(TopazApplication^.Windows) do begin
    Window := TopazApplication^.Windows[I];
    if not GtkPopupOpen(Window) then
      continue;
    X := 0;
    Y := 0;
    gdk_window_get_origin(gtk_layout_get_bin_window(GtkWindowCanvas(Window)), @X, @Y);
    if (AX >= X) and (AY >= Y) and (AX < X + Window^.Base.Box.Width) and
      (AY < Y + Window^.Base.Box.Height) then
        exit(True);
  end;
end;

procedure GtkDismissPopups;
var
  Window, Previous: PTopazUIWindow;
begin
  Previous := nil;
  repeat
    Window := GtkDeepestPopup;
    if (Window = nil) or (Window = Previous) then
      break;
    Previous := Window;
    Window^.Base.SendEvent(TTopazUIEvent.Create(uieBlur, Window));
  until False;
end;

procedure GtkGrabPopup(AWindow: PTopazUIWindow);
var
  Meta: PTopazGtkWindow;
begin
  Meta := PTopazGtkWindow(AWindow^.Base.Metadata);
  gdk_seat_grab(gdk_display_get_default_seat(gdk_display_get_default()),
    gtk_widget_get_window(Meta^.Window), 7, 1, nil, nil, nil, nil);
end;

procedure GtkReleasePopup;
var
  Window: PTopazUIWindow;
begin
  gdk_seat_ungrab(gdk_display_get_default_seat(gdk_display_get_default()));
  Window := GtkDeepestPopup;
  if Window <> nil then
    GtkGrabPopup(Window);
end;

procedure GtkEventFilter(AEvent, AData: Pointer); cdecl;
var
  Kind: cint;
  X, Y: Double;
  Keyval: cuint;
  Popup: PTopazUIWindow;
  Meta: PTopazGtkWindow;
begin
  Kind := gdk_event_get_event_type(AEvent);
  if (Kind = 4) or (Kind = 8) or (Kind = 9) then begin
    Popup := GtkDeepestPopup;
    if Popup <> nil then
      if Kind = 4 then begin
        X := 0;
        Y := 0;
        gdk_event_get_root_coords(AEvent, @X, @Y);
        if not GtkPopupAt(X, Y) then
          GtkDismissPopups;
      end else begin
        Meta := PTopazGtkWindow(Popup^.Base.Metadata);
        if GtkKeyEvent(Meta^.Window, AEvent, Meta) <> 0 then
          exit;
        Keyval := 0;
        gdk_event_get_keyval(AEvent, @Keyval);
        if (Kind = 8) and (Keyval = $FF1B) then begin
          GtkDismissPopups;
          exit;
        end;
      end;
  end;
  gtk_main_do_event(AEvent);
end;

procedure GtkTrackActivation(AApplication: PTopazUIApplication);
var
  I: SizeInt;
  Meta: PTopazGtkWindow;
  Active: Boolean;
begin
  Active := False;
  for I := 0 to High(AApplication^.Windows) do begin
    Meta := PTopazGtkWindow(AApplication^.Windows[I]^.Base.Metadata);
    if Assigned(Meta) and not Meta^.Popup and (gtk_window_is_active(Meta^.Window) <> 0) then
      Active := True;
  end;
  if GtkAppActive and not Active then
    GtkDismissPopups;
  GtkAppActive := Active;
end;

procedure GtkSizeAllocate(AWidget: PGtkWidget; AAllocation: PGdkRectangle; AData: PTopazGtkWindow); cdecl;
var
  Window: PTopazUIWindow;
  Ev: TTopazUIEvent;
begin
  if AData^.Closing or ((AData^.ClientWidth = AAllocation^.width) and
    (AData^.ClientHeight = AAllocation^.height)) then
      exit;
  AData^.ClientWidth := AAllocation^.width;
  AData^.ClientHeight := AAllocation^.height;
  Window := AData^.Owner;
  Window^.Base.Box.Width := AAllocation^.width;
  Window^.Base.Box.Height := AAllocation^.height;
  Ev := TTopazUIEvent.Create(uieResized, Window);
  Ev.Dimensions := TPoint.Create(AAllocation^.width, AAllocation^.height);
  Window^.Base.SendEvent(Ev);
  if not AData^.Closing then
    Window^.RequestLayout(nil);
end;

function GtkConfigure(AWidget: PGtkWidget; ASource: Pointer; AData: PTopazGtkWindow): cint; cdecl;
var
  X, Y: cint;
  Window: PTopazUIWindow;
  Ev: TTopazUIEvent;
begin
  Result := 0;
  X := 0;
  Y := 0;
  gtk_window_get_position(AData^.Window, @X, @Y);
  Window := AData^.Owner;
  if (Window^.Base.Box.Left = X) and (Window^.Base.Box.Top = Y) then
    exit;
  Window^.Base.Box.Left := X;
  Window^.Base.Box.Top := Y;
  AData^.LastX := X;
  AData^.LastY := Y;
  if not AData^.Popup then
    GtkDismissPopups;
  Ev := TTopazUIEvent.Create(uieMoved, Window);
  Ev.GlobalOrigin := TPoint.Create(X, Y);
  Ev.LocalOrigin := Ev.GlobalOrigin;
  Window^.Base.SendEvent(Ev);
end;

procedure GtkDestroyWindow(AWindow: PTopazUIWindow);
var
  Meta: PTopazGtkWindow;
  Widget: PGtkWidget;
begin
  Meta := PTopazGtkWindow(AWindow^.Base.Metadata);
  if (Meta = nil) or Meta^.Closing then
    exit;
  Meta^.Closing := True;
  if Meta^.ScrollTimer <> 0 then begin
    g_source_remove(Meta^.ScrollTimer);
    Meta^.ScrollTimer := 0;
  end;
  Meta^.ScrollAnims := nil;
  GtkDestroyShadow(Meta);
  AWindow^.DoneElements;
  GtkFreeMenu(Meta^.MenuMeta);
  Widget := Meta^.Window;
  AWindow^.Base.Handle := 0;
  AWindow^.Base.Metadata := nil;
  gtk_widget_destroy(Widget);
  if Meta^.Style <> nil then begin
    gtk_style_context_remove_provider_for_screen(gdk_screen_get_default(), Meta^.Style);
    g_object_unref(Meta^.Style);
    Meta^.Style := nil;
  end;
  if Meta^.Backdrop <> nil then begin
    cairo_surface_destroy(Meta^.Backdrop);
    Meta^.Backdrop := nil;
  end;
  Insert(Meta, GtkDeadWindows, Length(GtkDeadWindows));
end;

function GtkDeleteEvent(AWidget: PGtkWidget; ASource: Pointer; AData: PTopazGtkWindow): cint; cdecl;
var
  Window: PTopazUIWindow;
  Should: Boolean;
  I: SizeInt;
begin
  Result := 1;
  if AData^.Closing then
    exit;
  Window := AData^.Owner;
  Should := True;
  Window^.Base.SendEvent(TTopazUIEvent.Create(uieCloseQuery, Window, @Should));
  if not Should or AData^.Closing then
    exit;
  Window^.Base.SendEvent(TTopazUIEvent.Create(uieDestroy, Window));
  if Assigned(Window^.Application) then
    for I := 0 to High(Window^.Application^.Windows) do
      if Window^.Application^.Windows[I] = Window then begin
        Delete(Window^.Application^.Windows, I, 1);
        break;
      end;
  GtkDestroyWindow(Window);
end;

{ TTopazUIWindow }

procedure TTopazUIWindow.Init(ASelf: PTopazUIWindow; AApplication: PTopazUIApplication;
  AParent: PTopazUIWindow);
var
  Meta: PTopazGtkWindow;
begin
  if not Assigned(ASelf) then
    exit;
  InitializeGtkDisplay;

  Application := AApplication;
  Parent := AParent;
  FullScreen := False;
  PPI := 96;
  if Assigned(Application) and (Application^.PPI > 0) then
    PPI := Application^.PPI;
  if Assigned(Application) then
    Insert(ASelf, Application^.Windows, Length(Application^.Windows));

  Base.Reset;
  InitElements(ASelf);
  Base.Box.Padding := TTopazUIBoxPart.Create(0);
  Base.Box.Margins := TTopazUIBoxPart.Create(0);
  Base.Box.Left := 0;
  Base.Box.Top := 0;
  Base.Box.Width := TOPAZ_WINDOW_WIDTH_DEF;
  Base.Box.Height := TOPAZ_WINDOW_HEIGHT_DEF;

  Titlebar.Title := TOPAZ_WINDOW_TITLE;
  if Assigned(Application) then
    Titlebar.Title := TopazUIText(uitWindow, Application^.Language);
  Titlebar.Buttons := [wtbMinimize, wtbZoom, wtbClose];
  Titlebar.Color := TOPAZ_WINDOW_TITLEBAR_COLOR;
  Titlebar.Visible := True;
  Border.Style := wbsNormal;
  Border.Color := TOPAZ_WINDOW_TITLEBAR_COLOR;
  Border.Visible := True;
  Resizeable := True;
  MinWidth := 0;
  MinHeight := 0;
  Focusable := True;
  PassivePopup := False;
  Modal := False;
  ModalStamp := 0;
  ModalHeld := False;
  PassiveClickable := False;
  Color := TOPAZ_WINDOW_COLOR;
  MousePosition := TPoint.Zero;
  Effects := [];
  Opacity := 255;

  New(Meta);
  Meta^ := Default(TTopazGtkWindow);
  Meta^.Owner := ASelf;
  Meta^.Window := gtk_window_new(GTK_WINDOW_TOPLEVEL);
  Meta^.Box := gtk_box_new(GTK_ORIENTATION_VERTICAL, 0);
  Meta^.Canvas := gtk_layout_new(nil, nil);
  gtk_widget_set_can_focus(Meta^.Canvas, 1);
  gtk_widget_add_events(Meta^.Canvas, (1 shl 2) or (1 shl 8) or (1 shl 9) or
    (1 shl 13) or (1 shl 21) or (1 shl 23));
  gtk_box_pack_start(Meta^.Box, Meta^.Canvas, 1, 1, 0);
  gtk_container_add(Meta^.Window, Meta^.Box);
  gtk_widget_show_all(Meta^.Box);

  Base.Handle := PtrUInt(Meta^.Window);
  Base.Metadata := Meta;
  Inc(GtkWindowSerial);
  Meta^.Serial := GtkWindowSerial;
  gtk_widget_set_name(Meta^.Window, PAnsiChar(AnsiString('topazw' + IntToStr(Meta^.Serial))));

  GtkConnect(Meta^.Canvas, 'draw', @GtkDraw, Meta);
  GtkConnect(Meta^.Canvas, 'button-press-event', @GtkButtonEvent, Meta);
  GtkConnect(Meta^.Canvas, 'button-release-event', @GtkButtonEvent, Meta);
  GtkConnect(Meta^.Canvas, 'motion-notify-event', @GtkMotionEvent, Meta);
  GtkConnect(Meta^.Canvas, 'leave-notify-event', @GtkLeaveEvent, Meta);
  GtkConnect(Meta^.Canvas, 'scroll-event', @GtkScrollEvent, Meta);
  GtkConnect(Meta^.Canvas, 'size-allocate', @GtkSizeAllocate, Meta);
  GtkConnect(Meta^.Window, 'key-press-event', @GtkKeyEvent, Meta);
  GtkConnect(Meta^.Window, 'key-release-event', @GtkKeyEvent, Meta);
  GtkConnect(Meta^.Window, 'configure-event', @GtkConfigure, Meta);
  GtkConnect(Meta^.Window, 'delete-event', @GtkDeleteEvent, Meta);

  Update(wupAll - [wupBoxBounds]);
  if Resizeable then
    gtk_window_set_default_size(Meta^.Window, Base.Box.Width, Base.Box.Height);
  GtkApplyMainMenu(ASelf);
end;

procedure TTopazUIWindow.Done;
begin
  if not Base.Initialized then begin
    DoneElements;
    exit;
  end;
  Base.SendEvent(TTopazUIEvent.Create(uieDestroy, @Self));
  GtkDestroyWindow(@Self);
end;

function GtkCssColor(AColor: TTopazUIColor): AnsiString;
var
  V: Cardinal;
  Alpha: AnsiString;
begin
  V := Cardinal(AColor);
  Str((V and $FF) / 255 : 0 : 3, Alpha);
  Result := 'rgba(' + IntToStr(V shr 24) + ',' + IntToStr((V shr 16) and $FF) + ',' +
    IntToStr((V shr 8) and $FF) + ',' + Alpha + ')';
end;

function GtkContrastColor(AColor: TTopazUIColor): AnsiString;
var
  V: Cardinal;
begin
  V := Cardinal(AColor);
  if 299 * (V shr 24) + 587 * ((V shr 16) and $FF) + 114 * ((V shr 8) and $FF) < 150000 then
    Result := '#ffffff'
  else
    Result := '#1a1a1a';
end;

procedure GtkStyleWindow(AWindow: PTopazUIWindow);
var
  Meta: PTopazGtkWindow;
  Css, Bar, Frame, Solid, Text: AnsiString;
begin
  Meta := PTopazGtkWindow(AWindow^.Base.Metadata);
  Bar := 'headerbar#topazh' + IntToStr(Meta^.Serial);
  Frame := 'window#topazw' + IntToStr(Meta^.Serial) + ' decoration';
  Css := Bar + ' { min-height: 30px; padding: 0 6px; box-shadow: none; }' +
    Bar + ' button { min-height: 24px; min-width: 28px; padding: 0; margin: 0; background: none; border: none; box-shadow: none; font-size: 15px; }' + Bar + ' button:hover { background-color: rgba(128,128,128,0.35); }';
  if (AWindow^.Effects * [weBlur, weBackdrop, weDark] = []) and
    not AWindow^.Titlebar.Color.IsTransparent then begin
      Text := GtkContrastColor(AWindow^.Titlebar.Color);
      Css += Bar + ', ' + Bar + ':backdrop { background-image: none; background-color: ' +
        GtkCssColor(AWindow^.Titlebar.Color) + '; border-color: ' + GtkCssColor(AWindow^.Titlebar.Color) +
        '; color: ' + Text + '; }' +
        Bar + ' .title, ' + Bar + ' button, ' + Bar + ' button label, ' + Bar + ' button image { color: ' +
        Text + '; text-shadow: none; }';
    end;
  Solid := 'window#topazw' + IntToStr(Meta^.Serial) + '.solid-csd decoration';
  if AWindow^.Border.Visible and not AWindow^.Border.Color.IsTransparent then
    Css += Frame + ', ' + Frame + ':backdrop { border: 1px solid ' + GtkCssColor(AWindow^.Border.Color) +
      '; }' + Solid + ', ' + Solid +
      ':backdrop { border: none; padding: 1px; box-shadow: none; background-color: ' +
      GtkCssColor(AWindow^.Border.Color) + '; }'
  else if not AWindow^.Border.Visible then
    Css += Frame + ', ' + Frame + ':backdrop { border: none; }' +
      Solid + ', ' + Solid + ':backdrop { padding: 0; box-shadow: none; }';
  if Meta^.Rounded then begin
    Frame := 'window#topazw' + IntToStr(Meta^.Serial);
    Css += Frame + ' decoration, ' + Frame + ' decoration:backdrop { border-radius: ' +
      IntToStr(GTK_WINDOW_RADIUS) + 'px; margin: 10px; box-shadow: 0 2px 8px rgba(0,0,0,0.22), ' +
      '0 8px 24px rgba(0,0,0,0.22), 0 0 0 1px rgba(0,0,0,0.16); }' +
      Frame + '.maximized decoration, ' + Frame + '.fullscreen decoration, ' + Frame +
      '.tiled decoration { border-radius: 0; margin: 0; box-shadow: none; }';
  end;
  if Meta^.Style = nil then begin
    Meta^.Style := gtk_css_provider_new();
    gtk_style_context_add_provider_for_screen(gdk_screen_get_default(), Meta^.Style, 601);
  end;
  gtk_css_provider_load_from_data(Meta^.Style, PAnsiChar(Css), -1, nil);
end;

procedure GtkMinimizeClick(AButton: PGtkWidget; AData: PTopazGtkWindow); cdecl;
begin
  gtk_window_iconify(AData^.Window);
end;

procedure GtkMaximizeClick(AButton: PGtkWidget; AData: PTopazGtkWindow); cdecl;
begin
  if gtk_window_is_maximized(AData^.Window) <> 0 then
    gtk_window_unmaximize(AData^.Window)
  else
    gtk_window_maximize(AData^.Window);
end;

procedure GtkCloseClick(AButton: PGtkWidget; AData: PTopazGtkWindow); cdecl;
begin
  gtk_window_close(AData^.Window);
end;

function GtkHeaderButton(AMeta: PTopazGtkWindow; const AIcon, AGlyph: UTF8String; AHandler: Pointer):
  PGtkWidget;
begin
  if gtk_icon_theme_has_icon(gtk_icon_theme_get_default(), PAnsiChar(AIcon)) <> 0 then
    Result := gtk_button_new_from_icon_name(PAnsiChar(AIcon), 1)
  else
    Result := gtk_button_new_with_label(PAnsiChar(AGlyph));
  gtk_widget_set_can_focus(Result, 0);
  GtkConnect(Result, 'clicked', AHandler, AMeta);
  gtk_header_bar_pack_end(AMeta^.Header, Result);
  gtk_widget_show(Result);
end;

procedure GtkEnsureHeader(AWindow: PTopazUIWindow);
var
  Meta: PTopazGtkWindow;
begin
  Meta := PTopazGtkWindow(AWindow^.Base.Metadata);
  if Meta^.Popup then
    exit;
  if Meta^.Header = nil then begin
    if (gtk_widget_get_window(Meta^.Window) <> nil) or (AWindow^.Border.Style = wbsPlain) or
      not AWindow^.Titlebar.Visible then
        exit;
    if AWindow^.Titlebar.Color.IsTransparent and
      (AWindow^.Titlebar.Buttons = [wtbMinimize, wtbZoom, wtbClose]) then
        exit;
    Meta^.Header := gtk_header_bar_new();
    gtk_widget_set_name(Meta^.Header, PAnsiChar(AnsiString('topazh' + IntToStr(Meta^.Serial))));
    gtk_window_set_titlebar(Meta^.Window, Meta^.Header);
    gtk_header_bar_set_show_close_button(Meta^.Header, 0);
    Meta^.BtnClose := GtkHeaderButton(Meta, 'window-close-symbolic', #$C3#$97, @GtkCloseClick);
    Meta^.BtnMax := GtkHeaderButton(Meta, 'window-maximize-symbolic', #$E2#$96#$A1, @GtkMaximizeClick);
    Meta^.BtnMin := GtkHeaderButton(Meta, 'window-minimize-symbolic', #$E2#$88#$92, @GtkMinimizeClick);
  end;
  gtk_widget_set_visible(Meta^.BtnClose, Ord(wtbClose in AWindow^.Titlebar.Buttons));
  gtk_widget_set_visible(Meta^.BtnMax, Ord((wtbZoom in AWindow^.Titlebar.Buttons) and
    (AWindow^.Border.Style = wbsNormal) and AWindow^.Resizeable));
  gtk_widget_set_visible(Meta^.BtnMin, Ord((wtbMinimize in AWindow^.Titlebar.Buttons) and
    (AWindow^.Border.Style = wbsNormal)));
  gtk_header_bar_set_title(Meta^.Header, PAnsiChar(GtkText(AWindow^.Titlebar.Title)));
  gtk_widget_set_visible(Meta^.Header, Ord((AWindow^.Border.Style <> wbsPlain) and
    AWindow^.Titlebar.Visible));
  GtkStyleWindow(AWindow);
end;

procedure TTopazUIWindow.Update(AParts: TTopazUIWindowUpdateParts);
var
  Meta: PTopazGtkWindow;
  Width, Height, MenuHeight, Minimum: cint;
begin
  Meta := PTopazGtkWindow(Base.Metadata);
  if not Base.Initialized or (Meta = nil) then
    exit;

  if [wupBorderStyle, wupBorderVisibility, wupTitlebarVisibility] * AParts <> [] then begin
    gtk_window_set_decorated(Meta^.Window, Ord((Border.Style <> wbsPlain) and
      (Titlebar.Visible or Meta^.Rounded)));
    if wupTitlebarVisibility in AParts then
      MainMenu.Rebuild;
    if gtk_widget_get_visible(Meta^.Window) = 0 then
      case Border.Style of
        wbsDialog: gtk_window_set_type_hint(Meta^.Window, 1);
        wbsUtility: gtk_window_set_type_hint(Meta^.Window, 5);
        else;
      end;
  end;
  if wupTitlebarButtons in AParts then
    gtk_window_set_deletable(Meta^.Window, Ord(wtbClose in Titlebar.Buttons));
  if wupResizeable in AParts then
    begin
      gtk_window_set_resizable(Meta^.Window, Ord(Resizeable));
      if not Resizeable then begin
        gtk_window_set_default_size(Meta^.Window, -1, -1);
        gtk_widget_set_size_request(Meta^.Canvas, Base.Box.Width, Base.Box.Height);
      end;
    end;
  if wupTitle in AParts then
    gtk_window_set_title(Meta^.Window, PAnsiChar(GtkText(Titlebar.Title)));
  if wupTopmost in AParts then
    gtk_window_set_keep_above(Meta^.Window, Ord(Topmost));
  if wupEffects in AParts then
    gtk_window_set_skip_taskbar_hint(Meta^.Window, Ord(weTaskbarInvisible in Effects));
  if wupBoxBounds in AParts then begin
    Width := Math.Max(1, Base.Box.Width - Base.Box.Margins.Left - Base.Box.Margins.Right);
    Height := Math.Max(1, Base.Box.Height - Base.Box.Margins.Top - Base.Box.Margins.Bottom);
    MenuHeight := 0;
    Minimum := 0;
    if Assigned(Meta^.MenuMeta) then
      gtk_widget_get_preferred_height(PTopazGtkMenu(Meta^.MenuMeta)^.Widget, @Minimum, @MenuHeight);
    if Meta^.Popup then
      gtk_widget_set_size_request(Meta^.Window, Width, Height + MenuHeight)
    else if Resizeable then
      gtk_widget_set_size_request(Meta^.Canvas, IfThen(MinWidth > 0, MinWidth, -1),
        IfThen(MinHeight > 0, MinHeight, -1))
    else begin
      gtk_window_set_default_size(Meta^.Window, -1, -1);
      gtk_widget_set_size_request(Meta^.Canvas, Width, Height);
    end;
    gtk_window_resize(Meta^.Window, Width, Height + MenuHeight);
    if Meta^.Popup or Meta^.Placed or (Base.Box.Left <> Meta^.LastX) or
      (Base.Box.Top <> Meta^.LastY) then begin
        Meta^.Placed := True;
        Meta^.LastX := Base.Box.Left;
        Meta^.LastY := Base.Box.Top;
        gtk_window_move(Meta^.Window, Base.Box.Left + Base.Box.Margins.Left,
          Base.Box.Top + Base.Box.Margins.Top);
      end;
    if gtk_widget_get_visible(Meta^.Window) = 0 then begin
      Meta^.ClientWidth := 0;
      Meta^.ClientHeight := 0;
    end;
  end;
  if wupOpacity in AParts then
    gtk_widget_set_opacity(Meta^.Window, Opacity / 255);
  if [wupColor, wupEffects] * AParts <> [] then
    gtk_widget_queue_draw(Meta^.Canvas);
  if (Meta^.Header <> nil) and ([wupTitle, wupTitlebarButtons, wupTitlebarColor,
    wupTitlebarVisibility, wupBorderStyle, wupBorderColor, wupBorderVisibility,
    wupResizeable, wupEffects] * AParts <> []) then
      GtkEnsureHeader(@Self)
  else if (Meta^.Header = nil) and ([wupBorderColor, wupBorderVisibility] * AParts <> []) then
    GtkStyleWindow(@Self);
end;

function GtkAreaAt(X, Y: Integer): TGdkRectangle;
var
  Monitor: Pointer;
begin
  Result := Default(TGdkRectangle);
  Monitor := gdk_display_get_monitor_at_point(gdk_display_get_default(), X, Y);
  if Monitor <> nil then
    gdk_monitor_get_workarea(Monitor, @Result);
end;

procedure GtkClamp(const AArea: TGdkRectangle; var X, Y: Integer; AWidth, AHeight: Integer);
begin
  if (AArea.width <= 0) or (AArea.height <= 0) then
    exit;
  X := Math.Max(AArea.x, Math.Min(X, AArea.x + AArea.width - AWidth));
  Y := Math.Max(AArea.y, Math.Min(Y, AArea.y + AArea.height - AHeight));
end;

function GtkWorkArea(AMode: Integer): TGdkRectangle;
var
  Display, Monitor, Device, Screen: Pointer;
  X, Y: cint;
begin
  Display := gdk_display_get_default();
  Monitor := gdk_display_get_primary_monitor(Display);
  if AMode <> 0 then begin
    Device := gdk_seat_get_pointer(gdk_display_get_default_seat(Display));
    X := 0;
    Y := 0;
    Screen := nil;
    gdk_device_get_position(Device, @Screen, @X, @Y);
    Monitor := gdk_display_get_monitor_at_point(Display, X, Y);
  end;
  if Monitor = nil then
    Monitor := gdk_display_get_monitor(Display, 0);
  Result := Default(TGdkRectangle);
  if Monitor <> nil then
    gdk_monitor_get_workarea(Monitor, @Result);
end;

procedure GtkMoveTo(AWindow: PTopazUIWindow; X, Y: Integer);
var
  Meta: PTopazGtkWindow;
begin
  Meta := PTopazGtkWindow(AWindow^.Base.Metadata);
  AWindow^.Base.Box.Left := X;
  AWindow^.Base.Box.Top := Y;
  Meta^.Placed := True;
  Meta^.LastX := X;
  Meta^.LastY := Y;
  gtk_window_move(Meta^.Window, X, Y);
end;

procedure GtkMakePopup(AWindow: PTopazUIWindow);
var
  Meta: PTopazGtkWindow;
begin
  Meta := PTopazGtkWindow(AWindow^.Base.Metadata);
  Meta^.Popup := True;
  gtk_window_set_decorated(Meta^.Window, 0);
  gtk_window_set_skip_taskbar_hint(Meta^.Window, 1);
  if (AWindow^.Color and $FF < $FF) or (weShadow in AWindow^.Effects) then
    Meta^.Shaped := True;
  if Meta^.Shaped and (gdk_screen_is_composited(gdk_screen_get_default()) <> 0) and
    (gdk_screen_get_rgba_visual(gdk_screen_get_default()) <> nil) then begin
    gtk_widget_set_visual(Meta^.Window, gdk_screen_get_rgba_visual(gdk_screen_get_default()));
    gtk_widget_set_app_paintable(Meta^.Window, 1);
    Meta^.Argb := True;
  end;
  gtk_widget_set_size_request(Meta^.Window, AWindow^.Base.Box.Width, AWindow^.Base.Box.Height);
  gtk_window_resize(Meta^.Window, AWindow^.Base.Box.Width, AWindow^.Base.Box.Height);
  gtk_widget_realize(Meta^.Window);
  gdk_window_set_override_redirect(gtk_widget_get_window(Meta^.Window), 1);
  GtkConnect(Meta^.Window, 'unmap', @GtkPopupUnmap, Meta);
  Meta^.ClientWidth := 0;
  Meta^.ClientHeight := 0;
end;

procedure TTopazUIWindow.Center(ARelativeToParent: Boolean);
var
  Area: TGdkRectangle;
  X, Y: Integer;
begin
  if not Base.Initialized then
    exit;
  if ARelativeToParent and Assigned(Parent) and Parent^.Base.Initialized then begin
    X := Parent^.Base.Box.Left + (Parent^.Base.Box.Width - Base.Box.Width) div 2;
    Y := Parent^.Base.Box.Top + (Parent^.Base.Box.Height - Base.Box.Height) div 2;
    Area := GtkAreaAt(X, Y);
    GtkClamp(Area, X, Y, Base.Box.Width, Base.Box.Height);
    GtkMoveTo(@Self, X, Y);
  end else
    CenterOnMonitor(0);
end;

procedure TTopazUIWindow.CenterOnMonitor(AMode: Integer);
var
  Area: TGdkRectangle;
  X, Y: Integer;
begin
  if not Base.Initialized then
    exit;
  Area := GtkWorkArea(AMode);
  if (Area.width <= 0) or (Area.height <= 0) then
    exit;
  X := Area.x + Math.Max(0, (Area.width - Base.Box.Width) div 2);
  Y := Area.y + Math.Max(0, (Area.height - Base.Box.Height) div 2);
  GtkMoveTo(@Self, X, Y);
end;

procedure GtkCaptureBackdrop(AWindow: PTopazUIWindow);
var
  Meta: PTopazGtkWindow;
  Root, Pixbuf: Pointer;
  X, Y, W, H, Row, Chan, I, J: Integer;
  Src, Dst: PByte;
  Stride: Integer;
  Cr: PCairo;
begin
  Meta := PTopazGtkWindow(AWindow^.Base.Metadata);
  if Meta^.Backdrop <> nil then begin
    cairo_surface_destroy(Meta^.Backdrop);
    Meta^.Backdrop := nil;
  end;
  if AWindow^.Effects * [weBlur, weBackdrop] = [] then
    exit;
  if gdk_screen_is_composited(gdk_screen_get_default()) <> 0 then begin
    Meta^.Backdrop := cairo_image_surface_create(0, Math.Max(1, AWindow^.Base.Box.Width),
      Math.Max(1, AWindow^.Base.Box.Height));
    Cr := cairo_create(Meta^.Backdrop);
    if weDark in AWindow^.Effects then
      cairo_set_source_rgba(Cr, 0.17, 0.17, 0.17, 1)
    else
      cairo_set_source_rgba(Cr, 0.953, 0.953, 0.953, 1);
    cairo_paint(Cr);
    cairo_destroy(Cr);
    exit;
  end;
  Root := gdk_get_default_root_window();
  W := AWindow^.Base.Box.Width;
  H := AWindow^.Base.Box.Height;
  X := AWindow^.Base.Box.Left;
  Y := AWindow^.Base.Box.Top;
  if (X < 0) or (Y < 0) or (X + W > gdk_window_get_width(Root)) or (Y + H > gdk_window_get_height(Root)) or
    (W < 1) or (H < 1) then
      exit;
  Pixbuf := gdk_pixbuf_get_from_window(Root, X, Y, W, H);
  if Pixbuf = nil then
    exit;
  Meta^.Backdrop := cairo_image_surface_create(0, W, H);
  Dst := cairo_image_surface_get_data(Meta^.Backdrop);
  Stride := cairo_image_surface_get_stride(Meta^.Backdrop);
  Src := gdk_pixbuf_get_pixels(Pixbuf);
  Row := gdk_pixbuf_get_rowstride(Pixbuf);
  Chan := gdk_pixbuf_get_n_channels(Pixbuf);
  for J := 0 to H - 1 do
    for I := 0 to W - 1 do begin
      Dst[J * Stride + I * 4 + 0] := Src[J * Row + I * Chan + 2];
      Dst[J * Stride + I * 4 + 1] := Src[J * Row + I * Chan + 1];
      Dst[J * Stride + I * 4 + 2] := Src[J * Row + I * Chan + 0];
      Dst[J * Stride + I * 4 + 3] := 255;
    end;
  g_object_unref(Pixbuf);
  for I := 0 to 2 do
    GtkBlurClamped(Dst + I, W, H, Stride, 5, 4);
  cairo_surface_mark_dirty(Meta^.Backdrop);
end;

const
  GTK_SHADOW_MARGIN = 14;
  GTK_SHADOW_DROP = 4;
  GTK_SHADOW_RADIUS = 8;

procedure GtkRoundPath(ACr: PCairo; AX, AY, AW, AH, AR: Double);
begin
  cairo_new_path(ACr);
  cairo_arc(ACr, AX + AW - AR, AY + AR, AR, -Pi / 2, 0);
  cairo_arc(ACr, AX + AW - AR, AY + AH - AR, AR, 0, Pi / 2);
  cairo_arc(ACr, AX + AR, AY + AH - AR, AR, Pi / 2, Pi);
  cairo_arc(ACr, AX + AR, AY + AR, AR, Pi, Pi * 3 / 2);
  cairo_close_path(ACr);
end;

function GtkShadowDraw(AWidget: PGtkWidget; ACr: PCairo; AData: PTopazGtkWindow): cint; cdecl;
begin
  Result := 1;
  if AData^.ShadowSurf = nil then
    exit;
  cairo_set_operator(ACr, 1);
  cairo_set_source_surface(ACr, AData^.ShadowSurf, 0, 0);
  cairo_paint(ACr);
end;

procedure GtkHideShadow(AMeta: PTopazGtkWindow);
begin
  if (AMeta <> nil) and (AMeta^.ShadowWin <> nil) then
    gtk_widget_hide(AMeta^.ShadowWin);
end;

function GtkSlideTick(AData: PTopazGtkWindow): cint; cdecl;
var
  T, E: Double;
  Off: Integer;
begin
  Result := 0;
  if (AData = nil) or AData^.Closing or (AData^.Window = nil) then
    exit;
  T := (GetTickCount64 - AData^.SlideStart) / 160;
  if T > 1 then
    T := 1;
  E := 1 - (1 - T) * (1 - T) * (1 - T);
  Off := -Round(12 * (1 - E));
  gtk_window_move(AData^.Window, AData^.SlideX, AData^.SlideY + Off);
  if AData^.SlideComp then begin
    gtk_widget_set_opacity(AData^.Window, E);
    if AData^.ShadowWin <> nil then begin
      gtk_window_move(AData^.ShadowWin, AData^.SlideX - GTK_SHADOW_MARGIN, AData^.SlideY - GTK_SHADOW_MARGIN +
        Off);
      gtk_widget_set_opacity(AData^.ShadowWin, E);
    end;
  end;
  if T >= 1 then begin
    AData^.SlideTimer := 0;
    if AData^.ShadowPending and (AData^.ShadowWin <> nil) then begin
      gtk_widget_show(AData^.ShadowWin);
      gdk_window_raise(gtk_widget_get_window(AData^.Window));
    end;
    AData^.ShadowPending := False;
    exit;
  end;
  Result := 1;
end;

procedure GtkPopupUnmap(AWidget: PGtkWidget; AData: PTopazGtkWindow); cdecl;
begin
  if AData^.SlideTimer <> 0 then begin
    g_source_remove(AData^.SlideTimer);
    AData^.SlideTimer := 0;
  end;
  AData^.ShadowPending := False;
  GtkHideShadow(AData);
end;

procedure GtkDestroyShadow(AMeta: PTopazGtkWindow);
begin
  if AMeta^.ShadowWin <> nil then begin
    gtk_widget_destroy(AMeta^.ShadowWin);
    AMeta^.ShadowWin := nil;
  end;
  if AMeta^.ShadowSurf <> nil then begin
    cairo_surface_destroy(AMeta^.ShadowSurf);
    AMeta^.ShadowSurf := nil;
  end;
end;

procedure GtkPrepareShadow(AWindow: PTopazUIWindow);
var
  Meta: PTopazGtkWindow;
  W, H, SW, SH, I, J, Stride, X, Y, Alpha, Row, Chan: Integer;
  Comp: Boolean;
  Surface, Final, Pixbuf, Root: Pointer;
  Cr: PCairo;
  Data, Dst, Src: PByte;
begin
  Meta := PTopazGtkWindow(AWindow^.Base.Metadata);
  if not Meta^.Popup or not (weShadow in AWindow^.Effects) then begin
    GtkHideShadow(Meta);
    exit;
  end;
  W := AWindow^.Base.Box.Width;
  H := AWindow^.Base.Box.Height;
  if (W < 1) or (H < 1) then
    exit;
  SW := W + 2 * GTK_SHADOW_MARGIN;
  SH := H + 2 * GTK_SHADOW_MARGIN + GTK_SHADOW_DROP;
  X := AWindow^.Base.Box.Left - GTK_SHADOW_MARGIN;
  Y := AWindow^.Base.Box.Top - GTK_SHADOW_MARGIN;
  Comp := (gdk_screen_is_composited(gdk_screen_get_default()) <> 0) and
    (gdk_screen_get_rgba_visual(gdk_screen_get_default()) <> nil);
  Surface := cairo_image_surface_create(0, SW, SH);
  Cr := cairo_create(Surface);
  cairo_set_source_rgba(Cr, 0, 0, 0, 1);
  GtkRoundPath(Cr, GTK_SHADOW_MARGIN, GTK_SHADOW_MARGIN + GTK_SHADOW_DROP, W, H, GTK_SHADOW_RADIUS);
  cairo_fill(Cr);
  cairo_destroy(Cr);
  cairo_surface_flush(Surface);
  Data := cairo_image_surface_get_data(Surface);
  Stride := cairo_image_surface_get_stride(Surface);
  GtkBoxBlur(Data + 3, SW, SH, Stride, 4, 4);
  for J := 0 to SH - 1 do
    for I := 0 to SW - 1 do
      Data[J * Stride + I * 4 + 3] := Data[J * Stride + I * 4 + 3] * 90 div 255;
  cairo_surface_mark_dirty(Surface);
  Cr := cairo_create(Surface);
  cairo_set_operator(Cr, 0);
  GtkRoundPath(Cr, GTK_SHADOW_MARGIN, GTK_SHADOW_MARGIN, W, H, GTK_SHADOW_RADIUS);
  cairo_fill(Cr);
  cairo_destroy(Cr);
  cairo_surface_flush(Surface);
  Final := Surface;
  if not Comp then begin
    Root := gdk_get_default_root_window();
    if (X < 0) or (Y < 0) or (X + SW > gdk_window_get_width(Root)) or
      (Y + SH > gdk_window_get_height(Root)) then begin
      cairo_surface_destroy(Surface);
      GtkHideShadow(Meta);
      exit;
    end;
    Pixbuf := gdk_pixbuf_get_from_window(Root, X, Y, SW, SH);
    if Pixbuf = nil then begin
      cairo_surface_destroy(Surface);
      GtkHideShadow(Meta);
      exit;
    end;
    Final := cairo_image_surface_create(0, SW, SH);
    Dst := cairo_image_surface_get_data(Final);
    Src := gdk_pixbuf_get_pixels(Pixbuf);
    Row := gdk_pixbuf_get_rowstride(Pixbuf);
    Chan := gdk_pixbuf_get_n_channels(Pixbuf);
    for J := 0 to SH - 1 do
      for I := 0 to SW - 1 do begin
        Alpha := 255 - Data[J * Stride + I * 4 + 3];
        Dst[J * Stride + I * 4 + 0] := Src[J * Row + I * Chan + 2] * Alpha div 255;
        Dst[J * Stride + I * 4 + 1] := Src[J * Row + I * Chan + 1] * Alpha div 255;
        Dst[J * Stride + I * 4 + 2] := Src[J * Row + I * Chan + 0] * Alpha div 255;
        Dst[J * Stride + I * 4 + 3] := 255;
      end;
    g_object_unref(Pixbuf);
    cairo_surface_mark_dirty(Final);
    cairo_surface_destroy(Surface);
  end;
  if Meta^.ShadowSurf <> nil then
    cairo_surface_destroy(Meta^.ShadowSurf);
  Meta^.ShadowSurf := Final;
  if Meta^.ShadowWin = nil then begin
    Meta^.ShadowWin := gtk_window_new(1);
    if Comp then begin
      gtk_widget_set_visual(Meta^.ShadowWin, gdk_screen_get_rgba_visual(gdk_screen_get_default()));
    end;
    gtk_widget_set_app_paintable(Meta^.ShadowWin, 1);
    GtkConnect(Meta^.ShadowWin, 'draw', @GtkShadowDraw, Meta);
    gtk_widget_realize(Meta^.ShadowWin);
    gdk_window_set_override_redirect(gtk_widget_get_window(Meta^.ShadowWin), 1);
    Root := cairo_region_create();
    gdk_window_input_shape_combine_region(gtk_widget_get_window(Meta^.ShadowWin), Root, 0, 0);
    cairo_region_destroy(Root);
  end;
  gtk_widget_set_size_request(Meta^.ShadowWin, SW, SH);
  gtk_window_resize(Meta^.ShadowWin, SW, SH);
  gtk_window_move(Meta^.ShadowWin, X, Y);
  gtk_widget_show(Meta^.ShadowWin);
  gtk_widget_queue_draw(Meta^.ShadowWin);
  if gtk_widget_get_visible(Meta^.Window) <> 0 then
    gdk_window_raise(gtk_widget_get_window(Meta^.Window));
end;

procedure TTopazUIWindow.Show;
var
  Slide: Boolean;
  Meta: PTopazGtkWindow;
  X, Y: Integer;
  Area: TGdkRectangle;
begin
  Meta := PTopazGtkWindow(Base.Metadata);
  if not Base.Initialized or (Meta = nil) then
    exit;
  if not Meta^.Popup and (gtk_widget_get_visible(Meta^.Window) = 0) then begin
    GtkEnsureHeader(@Self);
    Area := GtkAreaAt(Base.Box.Left + Base.Box.Width div 2, Base.Box.Top + Base.Box.Height div 2);
    if not Meta^.Placed then
      Area := GtkWorkArea(1);
    if (Area.width > 0) and (Area.height > 0) and Resizeable and
      ((Base.Box.Width > Area.width) or (Base.Box.Height > Area.height - 40)) then begin
      Base.Box.Width := Math.Min(Base.Box.Width, Area.width);
      Base.Box.Height := Math.Min(Base.Box.Height, Area.height - 40);
      Update([wupBoxBounds]);
    end;
    if Meta^.Placed then begin
      X := Base.Box.Left;
      Y := Base.Box.Top;
      GtkClamp(GtkAreaAt(X + Base.Box.Width div 2, Y + Base.Box.Height div 2), X, Y,
        Base.Box.Width, Base.Box.Height);
      if (X <> Base.Box.Left) or (Y <> Base.Box.Top) then
        GtkMoveTo(@Self, X, Y);
    end else if Assigned(Parent) and Parent^.Base.Initialized then
      gtk_window_set_position(Meta^.Window, 4)
    else
      gtk_window_set_position(Meta^.Window, 1);
  end;
  if not Meta^.Popup and not Meta^.Shaped and (gtk_widget_get_window(Meta^.Window) = nil) and
    not Titlebar.Visible and (Border.Style <> wbsPlain) and
    (gdk_screen_is_composited(gdk_screen_get_default()) <> 0) and
    (gdk_screen_get_rgba_visual(gdk_screen_get_default()) <> nil) then begin
      gtk_widget_set_visual(Meta^.Window, gdk_screen_get_rgba_visual(gdk_screen_get_default()));
      gtk_widget_set_app_paintable(Meta^.Window, 1);
      Meta^.Rounded := True;
      gtk_window_set_titlebar(Meta^.Window, gtk_box_new(GTK_ORIENTATION_VERTICAL, 0));
      gtk_window_set_decorated(Meta^.Window, 1);
      GtkStyleWindow(@Self);
  end;
  if Meta^.Shaped and (gtk_widget_get_visible(Meta^.Window) = 0) then
    GtkCaptureBackdrop(@Self);
  if Assigned(Parent) and Parent^.Base.Initialized then
    gtk_window_set_transient_for(Meta^.Window, PTopazGtkWindow(Parent^.Base.Metadata)^.Window);
  gtk_window_set_modal(Meta^.Window, Ord(Modal));
  gtk_window_set_accept_focus(Meta^.Window, Ord(Focusable and not PassivePopup));
  LayoutElements;
  Slide := Meta^.Popup and (gtk_widget_get_visible(Meta^.Window) = 0) and
    not (weNoAnimations in Effects) and (Meta^.FadeDuration = 0) and not PassivePopup;
  if Meta^.Popup then
    GtkPrepareShadow(@Self);
  if Slide then begin
    Meta^.SlideComp := (gdk_screen_is_composited(gdk_screen_get_default()) <> 0) and
      (gdk_screen_get_rgba_visual(gdk_screen_get_default()) <> nil);
    Meta^.SlideX := Base.Box.Left;
    Meta^.SlideY := Base.Box.Top;
    Meta^.SlideStart := GetTickCount64;
    Meta^.ShadowPending := False;
    if (Meta^.ShadowWin <> nil) and not Meta^.SlideComp and (gtk_widget_get_visible(
      Meta^.ShadowWin) <> 0) then begin
      gtk_widget_hide(Meta^.ShadowWin);
      Meta^.ShadowPending := True;
    end;
    gtk_window_move(Meta^.Window, Meta^.SlideX, Meta^.SlideY - 12);
    if Meta^.SlideComp then begin
      gtk_widget_set_opacity(Meta^.Window, 0);
      if Meta^.ShadowWin <> nil then begin
        gtk_window_move(Meta^.ShadowWin, Meta^.SlideX - GTK_SHADOW_MARGIN,
          Meta^.SlideY - GTK_SHADOW_MARGIN - 12);
        gtk_widget_set_opacity(Meta^.ShadowWin, 0);
      end;
    end;
    if Meta^.SlideTimer = 0 then
      Meta^.SlideTimer := g_timeout_add(15, @GtkSlideTick, Meta);
  end;
  if FullScreen then
    gtk_window_fullscreen(Meta^.Window);
  gtk_widget_show(Meta^.Window);
  if Meta^.Popup then begin
    if not PassivePopup then
      GtkGrabPopup(@Self);
  end else if not PassivePopup then
    gtk_window_present(Meta^.Window);
  Base.SendEvent(TTopazUIEvent.Create(uieShow, @Self));
end;

procedure TTopazUIWindow.ShowRelative(AAnchor: PTopazUIElement; X, Y, AlternateX,
  AlternateY: Double);
var
  OX, OY: cint;
  IX, IY: Integer;
  Origin: TPointF;
  Area: TGdkRectangle;
  PX, PY: Double;
  Anchor: PTopazUIWindow;
begin
  if not Base.Initialized or not Assigned(AAnchor) or not Assigned(AAnchor^.Window) or
    not AAnchor^.Window^.Base.Initialized then
      raise EInvalidOperation.Create(TopazMessage(tmThePopupAnchorMustBelongToAn));
  Anchor := AAnchor^.Window;
  Parent := Anchor;
  OX := 0;
  OY := 0;
  gdk_window_get_origin(gtk_layout_get_bin_window(GtkWindowCanvas(Anchor)), @OX, @OY);
  Origin := AAnchor^.AbsoluteOrigin;
  PX := OX + Origin.X + X;
  PY := OY + Origin.Y + Y;
  Area := GtkAreaAt(Round(PX), Round(PY));
  if (Area.width > 0) and (PX + Base.Box.Width > Area.x + Area.width) then
    PX := OX + Origin.X + AlternateX;
  if (Area.height > 0) and (PY + Base.Box.Height > Area.y + Area.height) then
    PY := OY + Origin.Y + AlternateY;
  IX := Round(PX);
  IY := Round(PY);
  GtkClamp(Area, IX, IY, Base.Box.Width, Base.Box.Height);
  if not Focusable or PassivePopup then
    GtkMakePopup(@Self);
  GtkMoveTo(@Self, IX, IY);
  Show;
end;

procedure TTopazUIWindow.ShowAtScreen(X, Y: Integer; AAtPointer: Boolean);
var
  Device, Screen: Pointer;
  PX, PY: cint;
  IX, IY: Integer;
begin
  if not Base.Initialized then
    exit;
  PX := X;
  PY := Y;
  if AAtPointer then begin
    Device := gdk_seat_get_pointer(gdk_display_get_default_seat(gdk_display_get_default()));
    Screen := nil;
    gdk_device_get_position(Device, @Screen, @PX, @PY);
  end;
  IX := PX;
  IY := PY;
  GtkClamp(GtkAreaAt(PX, PY), IX, IY, Base.Box.Width, Base.Box.Height);
  if not Focusable or PassivePopup then
    GtkMakePopup(@Self);
  GtkMoveTo(@Self, IX, IY);
  Show;
end;

procedure TTopazUIWindow.FadeIn(ADuration: Integer);
var
  Meta: PTopazGtkWindow;
begin
  Meta := PTopazGtkWindow(Base.Metadata);
  Opacity := 255;
  if not Base.Initialized then
    exit;
  Meta^.FadeDuration := Math.Max(0, ADuration);
  Meta^.FadeStart := GetTickCount64;
  gtk_widget_set_opacity(Meta^.Window, Ord(ADuration <= 0));
end;

procedure TTopazUIWindow.SetAnimationOpacity(AOpacity: Byte);
begin
  if Base.Initialized then
    gtk_widget_set_opacity(PTopazGtkWindow(Base.Metadata)^.Window, AOpacity / 255);
end;

procedure TTopazUIWindow.BeginMove;
var
  Display, Seat, Pointing: Pointer;
  X: cint = 0;
  Y: cint = 0;
begin
  if FullScreen then
    exit;
  if not Base.Initialized then
    exit;
  Display := gdk_display_get_default();
  if Display = nil then
    exit;
  Seat := gdk_display_get_default_seat(Display);
  if Seat = nil then
    exit;
  Pointing := gdk_seat_get_pointer(Seat);
  if Pointing = nil then
    exit;
  gdk_device_get_position(Pointing, nil, @X, @Y);
  gtk_window_begin_move_drag(PTopazGtkWindow(Base.Metadata)^.Window, 1, X, Y, 0);
end;

procedure TTopazUIWindow.Close;
begin
  if Base.Initialized then
    gtk_window_close(PTopazGtkWindow(Base.Metadata)^.Window);
end;

procedure TTopazUIWindow.Minimize;
begin
  if Base.Initialized then
    gtk_window_iconify(PTopazGtkWindow(Base.Metadata)^.Window);
end;

procedure TTopazUIWindow.SetFullScreen(AValue: Boolean);
begin
  FullScreen := AValue;
  if not Base.Initialized then
    exit;
  if AValue then
    gtk_window_fullscreen(PTopazGtkWindow(Base.Metadata)^.Window)
  else
    gtk_window_unfullscreen(PTopazGtkWindow(Base.Metadata)^.Window);
end;

function TTopazUIWindow.IsFullScreen: Boolean;
begin
  Result := FullScreen;
end;

procedure TTopazUIWindow.ToggleZoom;
var
  Window: PGtkWidget;
begin
  if not Base.Initialized or not Resizeable or FullScreen then
    exit;
  Window := PTopazGtkWindow(Base.Metadata)^.Window;
  if gtk_window_is_maximized(Window) <> 0 then
    gtk_window_unmaximize(Window)
  else
    gtk_window_maximize(Window);
end;

procedure TTopazUIWindow.SetTitlebarHeight(AHeight: Integer);
begin
  TitlebarSpan := AHeight;
end;

procedure TTopazUIWindow.SetCaptionAreas(const AAreas: UnicodeString);
begin
end;

procedure TTopazUIWindow.SetTitlebarCaption(AShow: Boolean; ARight: Integer);
begin
end;

function TTopazUIWindow.TitlebarMetrics(ACompact: Boolean): UnicodeString;
begin
  Result := '';
end;

function TTopazUIWindow.IsZoomed: Boolean;
begin
  Result := Base.Initialized and (gtk_window_is_maximized(PTopazGtkWindow(Base.Metadata)^.Window) <> 0);
end;

function TTopazUIWindow.IsActive: Boolean;
begin
  Result := Base.Initialized and (gtk_window_is_active(PTopazGtkWindow(Base.Metadata)^.Window) <> 0);
end;

procedure TTopazUIWindow.Hide;
var
  WasPopup: Boolean;
begin
  if Base.Initialized then begin
    WasPopup := GtkPopupOpen(@Self);
    gtk_widget_hide(PTopazGtkWindow(Base.Metadata)^.Window);
    GtkHideShadow(PTopazGtkWindow(Base.Metadata));
    if WasPopup then
      GtkReleasePopup;
    Base.SendEvent(TTopazUIEvent.Create(uieHide, @Self));
  end;
  PassivePopup := False;
  PassiveClickable := False;
end;

procedure TTopazUIWindow.RequestDelayedFrame(ADelay: Integer);
var
  Meta: PTopazGtkWindow;
  Due: QWord;
begin
  if not Base.Initialized then
    exit;
  Meta := PTopazGtkWindow(Base.Metadata);
  Due := GetTickCount64 + QWord(ADelay);
  if (Meta^.DelayedFrameDue = 0) or (Due < Meta^.DelayedFrameDue) then
    Meta^.DelayedFrameDue := Due;
end;

procedure TTopazUIWindow.RequestAnimationFrame;
begin
  if Base.Initialized then
    PTopazGtkWindow(Base.Metadata)^.FramePending := True;
end;

function TTopazUIWindow.SendNativeMessage(AMessage: UInt64; AParam1: Int64;
  AParam2: Int64; AParam3: Int64): Int64;
var
  Ev: TTopazUIEvent;
begin
  Ev := TTopazUIEvent.Create(uieNativeMessage, @Self);
  Ev.Native.Message := AMessage;
  Ev.Native.Param1 := AParam1;
  Ev.Native.Param2 := AParam2;
  Ev.Native.Param3 := AParam3;
  if Base.Handlers.Fire('nativemessage', @Ev) then
    Result := Ev.Native.ReturnValue
  else
    Result := 0;
end;

function TTopazUIWindow.ScaleValue(AValue: Double): Double;
begin
  Result := AValue;
end;

procedure TTopazUIWindow.SetIconImage(AImage: TTopazUIGraphic);
var
  Pixbuf: Pointer;
begin
  if AImage <> nil then
    AImage.AddReference;
  if Base.Initialized then begin
    Pixbuf := nil;
    if AImage <> nil then
      Pixbuf := GtkImagePixbuf(AImage.Handle);
    gtk_window_set_icon(PTopazGtkWindow(Base.Metadata)^.Window, Pixbuf);
    if Pixbuf <> nil then
      g_object_unref(Pixbuf);
  end;
  if IconImage <> nil then
    IconImage.ReleaseReference;
  IconImage := AImage;
  IconHandle := nil;
end;

{ TTopazUIApplication }

procedure TTopazUIApplication.SetName(const AValue: UnicodeString);
begin
  FName := AValue;
  if not GtkNameSet and (AValue <> 'Topaz') then begin
    GtkNameSet := True;
    g_set_application_name(PAnsiChar(GtkText(AValue)));
  end;
end;

procedure TopazUIFontFamilies(ANames: TStrings);
var
  Families: PPointer;
  Count, I: LongInt;
begin
  if not Assigned(pango_cairo_font_map_get_default) or not Assigned(pango_font_map_list_families) then
    exit;
  Families := nil;
  Count := 0;
  pango_font_map_list_families(pango_cairo_font_map_get_default(), Families, Count);
  if Families = nil then
    exit;
  for I := 0 to Count - 1 do
    ANames.Add(AnsiString(pango_font_family_get_name(Families[I])));
  g_free(Families);
end;

procedure TTopazUIApplication.Init;
begin
  InitializeGtkDisplay;
  if not GtkEventsHooked then begin
    gdk_event_handler_set(@GtkEventFilter, nil, nil);
    GtkEventsHooked := True;
  end;
  Animations := TTopazUIAnimationManager.Create;
  FReportingError := False;
  FLanguage := TopazDefaultUILanguage;
  FIcon := '';
  FIconHandle := nil;
  FIconImage := nil;
  TopazSystemLogStart(False);
  FTasks := nil;
  FNextTaskID := 0;
  FTranslations := nil;
  FLanguageWarning := '';
  FProcessLanguage := '';
  FOriginalLocale := '';
  FOriginalLanguageDefaults := nil;
  MainMenu.Init(nil);
  Terminated := False;
  Running := False;
  PPI := 96;
  if TopazDefaultApplicationName <> '' then
    SetName(TopazDefaultApplicationName)
  else
    SetName('Topaz');
end;

procedure GtkCollectDead;
var
  I: SizeInt;
begin
  for I := 0 to High(GtkDeadWindows) do
    Dispose(PTopazGtkWindow(GtkDeadWindows[I]));
  GtkDeadWindows := nil;
end;

procedure GtkPump;
begin
  while gtk_events_pending() <> 0 do
    gtk_main_iteration_do(0);
end;

procedure TTopazUIApplication.Done;
begin
  FreeAndNil(Animations);
  ClearWindows;
  Handlers.Clear;
  ReleaseTasks;
  SetIconImage(nil);
  MainMenu.Done;
  GtkPump;
  GtkCollectDead;
end;

procedure TTopazUIApplication.ApplyLanguage;
var
  I: SizeInt;
begin
  for I := 0 to High(Windows) do
    Windows[I]^.MainMenu.Rebuild;
end;

procedure TTopazUIApplication.SetIcon(const AValue: UnicodeString);
var
  Image: TTopazUIGraphic;
begin
  Image := nil;
  if AValue <> '' then
    Image := TTopazUIGraphic.Create(AValue);
  try
    SetIconImage(Image);
    FIcon := AValue;
  finally
    if Image <> nil then
      Image.ReleaseReference;
  end;
end;

procedure TTopazUIApplication.SetIconImage(AImage: TTopazUIGraphic);
var
  Pixbuf: Pointer;
begin
  if AImage <> nil then begin
    AImage.AddReference;
    Pixbuf := GtkImagePixbuf(AImage.Handle);
    gtk_window_set_default_icon(Pixbuf);
    g_object_unref(Pixbuf);
  end;
  if FIconImage <> nil then
    FIconImage.ReleaseReference;
  FIconImage := AImage;
  FIconHandle := nil;
  FIcon := '';
  if AImage <> nil then
    FIcon := AImage.FileName;
end;

function GtkAnyVisible(AApplication: PTopazUIApplication): Boolean;
var
  I: SizeInt;
  Meta: PTopazGtkWindow;
begin
  Result := False;
  for I := 0 to High(AApplication^.Windows) do begin
    Meta := PTopazGtkWindow(AApplication^.Windows[I]^.Base.Metadata);
    if Assigned(Meta) and (gtk_widget_get_visible(Meta^.Window) <> 0) then
      exit(True);
  end;
end;

procedure GtkStep(AApplication: PTopazUIApplication);
var
  I: SizeInt;
  Window: PTopazUIWindow;
  Meta: PTopazGtkWindow;
  Snapshot: array of PTopazUIWindow;
  Progress: Double;
begin
  if GetCurrentThreadID = MainThreadID then
    CheckSynchronize;
  GtkTrackActivation(AApplication);
  if Assigned(AApplication^.Animations) then
    AApplication^.Animations.Update;
  Snapshot := Copy(AApplication^.Windows);
  for I := 0 to High(Snapshot) do begin
    Window := Snapshot[I];
    Meta := PTopazGtkWindow(Window^.Base.Metadata);
    if Meta = nil then
      continue;
    if Meta^.FadeDuration > 0 then begin
      Progress := Math.Min(1, (GetTickCount64 - Meta^.FadeStart) / Meta^.FadeDuration);
      gtk_widget_set_opacity(Meta^.Window, Progress);
      if Progress >= 1 then
        Meta^.FadeDuration := 0;
    end;
    if (Meta^.DelayedFrameDue <> 0) and (GetTickCount64 >= Meta^.DelayedFrameDue) then begin
      Meta^.DelayedFrameDue := 0;
      Meta^.FramePending := True;
    end;
    if Meta^.FramePending then begin
      Meta^.FramePending := False;
      Window^.DispatchAnimationFrame;
    end;
    if Window^.Base.Initialized then
      Window^.FlushLayout;
  end;
end;

function GtkTick(AData: Pointer): cint; cdecl;
begin
  Result := 1;
end;

procedure TTopazUIApplication.Run;
var
  Timer: cuint;
begin
  Terminated := False;
  Running := True;
  Timer := g_timeout_add(15, @GtkTick, nil);
  try
    while not Terminated and GtkAnyVisible(@Self) do begin
      gtk_main_iteration_do(1);
      GtkStep(@Self);
      GtkCollectDead;
    end;
  finally
    g_source_remove(Timer);
    Running := False;
    Terminated := True;
    GtkPump;
  end;
end;

procedure TTopazUIApplication.UpdateEvents;
begin
  if Running then
    exit;
  GtkPump;
  GtkStep(@Self);
  GtkCollectDead;
end;

procedure TTopazUIApplication.Terminate;
begin
  Terminated := True;
end;

function TopazUIGetClipboard: UnicodeString;
var
  P: PAnsiChar;
begin
  InitializeGtkDisplay;
  Result := '';
  P := gtk_clipboard_wait_for_text(gtk_clipboard_get(gdk_atom_intern_static_string('CLIPBOARD')));
  if P <> nil then begin
    Result := TopazUTF8Decode(StrPas(P));
    g_free(P);
  end;
end;

procedure TopazUISetClipboard(const AText: UnicodeString);
begin
  InitializeGtkDisplay;
  gtk_clipboard_set_text(gtk_clipboard_get(gdk_atom_intern_static_string('CLIPBOARD')),
    PAnsiChar(GtkText(AText)), -1);
end;

function TopazUIKeyDown(AVirtualKey: Integer): Boolean;
begin
  Result := (AVirtualKey >= 0) and (AVirtualKey <= High(GtkKeys)) and GtkKeys[AVirtualKey];
end;

procedure TopazUIOpenUrl(const AUrl: UnicodeString);
var
  P: TProcess;
begin
  P := TProcess.Create(nil);
  try
    P.Executable := 'xdg-open';
    P.Parameters.Add(String(UTF8Encode(AUrl)));
    P.Execute;
  finally
    P.Free;
  end;
end;
