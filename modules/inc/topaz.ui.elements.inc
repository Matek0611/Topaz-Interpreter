{ Platform independent UI elements: events, layout, hit testing and default painting }

procedure NativeCreate(AElement: PTopazUIElement); forward;
procedure NativeDestroy(AElement: PTopazUIElement); forward;
procedure NativeUpdate(AElement: PTopazUIElement); forward;
procedure NativeFocus(AElement: PTopazUIElement); forward;
procedure InvalidateWindowRect(AWindow: PTopazUIWindow; const ARect: TTopazUIRect); forward;
function WindowClientRect(AWindow: PTopazUIWindow): TTopazUIRect; forward;
procedure PlatformElementsChanged(AWindow: PTopazUIWindow); forward;

const
  TOPAZ_EVENT_NAMES: array[TTopazUIEventType] of UnicodeString = (
    'create', 'destroy', 'paint', 'hittest', 'closequery', 'dpichanged',
    'resized', 'resizing', 'moved', 'moving',
    'mouseenter', 'mouseleave', 'mousemove', 'mousedown', 'mouseup', 'click',
    'touch', 'gesture',
    'dblclick', 'wheel', 'keydown', 'keyup', 'char', 'focus', 'blur', 'change',
    'input', 'select', 'scroll', 'contextmenu', 'show', 'hide', 'beforepaint',
    'afterpaint', 'nativemessage'
  );

  LISTBOX_ROW_HEIGHT = 22;
  TABVIEW_HEADER_HEIGHT = 32;
  TOPAZ_COLOR_ACCENT = $0078D4FF;
  TOPAZ_COLOR_BORDER = $C8C8C8FF;
  TOPAZ_COLOR_TEXT = $000000FF;

function TopazUIEventName(AType: TTopazUIEventType): UnicodeString;
begin
  Result := TOPAZ_EVENT_NAMES[AType];
end;

function TopazUIEventTypeByName(const AName: UnicodeString;
  out AType: TTopazUIEventType): Boolean;
var
  T: TTopazUIEventType;
  Key: UnicodeString;
begin
  Key := LowerCase(AName);

  for T := Low(TTopazUIEventType) to High(TTopazUIEventType) do
    if TOPAZ_EVENT_NAMES[T] = Key then begin
      AType := T;
      exit(True);
    end;

  Result := False;
end;

{ TTopazUIEventHandlers }

function TTopazUIEventHandlers.IndexOf(const AName: UnicodeString): SizeInt;
var
  i: SizeInt;
  Key: UnicodeString;
begin
  Key := LowerCase(AName);

  for i := 0 to High(Items) do
    if Items[i].Name = Key then
      exit(i);

  Result := -1;
end;

function TTopazUIEventHandlers.Has(const AName: UnicodeString): Boolean;
begin
  Result := IndexOf(AName) >= 0;
end;

procedure TTopazUIEventHandlers.SetHandler(const AName: UnicodeString;
  AProc: TTopazUIHandlerProc; AUserData: Pointer;
  ARelease: TTopazUIHandlerReleaseProc);
var
  Idx: SizeInt;
begin
  if not Assigned(AProc) then begin
    Remove(AName);
    exit;
  end;

  Idx := IndexOf(AName);

  if Idx < 0 then begin
    Idx := Length(Items);
    SetLength(Items, Idx + 1);
  end else if Assigned(Items[Idx].Release) then
    Items[Idx].Release(Items[Idx].UserData);

  Items[Idx].Name := LowerCase(AName);
  Items[Idx].Proc := AProc;
  Items[Idx].UserData := AUserData;
  Items[Idx].Release := ARelease;
end;

function TTopazUIEventHandlers.Remove(const AName: UnicodeString): Boolean;
var
  Idx: SizeInt;
begin
  Idx := IndexOf(AName);
  Result := Idx >= 0;

  if not Result then
    exit;

  if Assigned(Items[Idx].Release) then
    Items[Idx].Release(Items[Idx].UserData);

  Delete(Items, Idx, 1);
end;

procedure TTopazUIEventHandlers.Clear;
var
  i: SizeInt;
  Old: array of TTopazUIEventHandler;
begin
  Old := Items;
  Items := nil;

  for i := 0 to High(Old) do
    if Assigned(Old[i].Release) then
      Old[i].Release(Old[i].UserData);
end;

function TTopazUIEventHandlers.Fire(const AName: UnicodeString;
  AEvent: PTopazUIEvent): Boolean;
var
  Idx: SizeInt;
  H: TTopazUIEventHandler;
begin
  Idx := IndexOf(AName);

  if Idx < 0 then
    exit(False);

  H := Items[Idx];
  Result := H.Proc(AEvent, H.UserData);
end;

{ TTopazUILength }

class function TTopazUILength.Auto: TTopazUILength;
begin
  Result.Kind := lkAuto;
  Result.Value := 0;
end;

class function TTopazUILength.Px(AValue: Double): TTopazUILength;
begin
  Result.Kind := lkPx;
  Result.Value := AValue;
end;

class function TTopazUILength.Percent(AValue: Double): TTopazUILength;
begin
  Result.Kind := lkPercent;
  Result.Value := AValue;
end;

class function TTopazUILength.Fr(AValue: Double): TTopazUILength;
begin
  Result.Kind := lkFr;
  Result.Value := AValue;
end;

{ TTopazUIElementStyle }

procedure TTopazUIElementStyle.Init;
begin
  Display := udBlock;
  Position := upStatic;
  Width := TTopazUILength.Auto;
  Height := TTopazUILength.Auto;
  MinWidth := TTopazUILength.Auto;
  MinHeight := TTopazUILength.Auto;
  MaxWidth := TTopazUILength.Auto;
  MaxHeight := TTopazUILength.Auto;
  Left := TTopazUILength.Auto;
  Top := TTopazUILength.Auto;
  Right := TTopazUILength.Auto;
  Bottom := TTopazUILength.Auto;
  BorderBox := True;
  FlexDirection := fdRow;
  FlexWrap := fwNoWrap;
  JustifyContent := jcStart;
  AlignItems := alStretch;
  AlignSelf := alAuto;
  FlexGrow := 0;
  FlexShrink := 1;
  FlexBasis := TTopazUILength.Auto;
  ColumnGap := 0;
  RowGap := 0;
  GridColumns := nil;
  GridRows := nil;
  GridColumn := 0;
  GridRow := 0;
  GridColumnSpan := 1;
  GridRowSpan := 1;
  Overflow := ovVisible;
  ZIndex := 0;
  Opacity := 1;
  Shape.Fill.SetSolid(0);
  Shape.BorderColor := TOPAZ_COLOR_BORDER;
  Shape.BorderWidth := 0;
  Shape.Radius := 0;
end;

{ TTopazUIElementProperties }

procedure TTopazUIElementProperties.Init;
begin
  Visible := True;
  Enabled := True;
  Focusable := False;
  Hovered := False;
  Pressed := False;
  Focused := False;
  CustomPaint := False;
  Text.Init;
  Container := False;
  Control := ckContainer;
  Kind := ekContainer;
  Style.Init;
  Checked := False;
  Value := 0;
  Min := 0;
  Max := 100;
  Items := nil;
  SelectedIndex := -1;
  Placeholder := '';
  Multiline := False;
  Password := False;
  Group := '';
  ScrollX := 0;
  ScrollY := 0;
  ContentWidth := 0;
  ContentHeight := 0;
  Image := nil;
  ContextMenu := nil;
  ActionProc := nil;
  ActionData := nil;
  ActionRelease := nil;
  Other := nil;
end;

procedure TTopazUIElementProperties.Done;
begin
  if Assigned(ContextMenu) then
    PTopazUIContextMenu(ContextMenu)^.ReleaseReference;
  ContextMenu := nil;
  if Assigned(ActionRelease) then
    ActionRelease(ActionData);
  ActionProc := nil;
  ActionData := nil;
  ActionRelease := nil;
  Items := nil;
  Other := nil;
  Style.GridColumns := nil;
  Style.GridRows := nil;
  Text.Parts := nil;
end;

{ Element helpers }

procedure ApplyControlDefaults(AElement: PTopazUIElement; AControl: TTopazUIControlKind);
begin
  with AElement^, Properties do begin
    Control := AControl;
    Container := AControl in [ckContainer, ckScrollView, ckTabView, ckGroupBox];

    case AControl of
      ckContainer, ckScrollView:
        Kind := ekContainer;
      ckButton, ckCheckbox, ckRadio, ckTextbox, ckCombobox, ckSlider, ckProgress:
        Kind := ekNative;
      {$IFDEF DARWIN}
      ckTabView, ckSwitch:
        Kind := ekNative;
      {$ENDIF}
    else
      Kind := ekDrawn;
    end;

    Focusable := AControl in [ckButton, ckCheckbox, ckRadio, ckTextbox,
      ckCombobox, ckListBox, ckSlider, ckSwitch, ckTabView];

    case AControl of
      ckScrollView:
        Style.Overflow := ovScroll;
      ckListBox: begin
        Style.Shape.Fill.SetSolid($FFFFFFFF);
        Style.Shape.BorderWidth := 1;
        Style.Shape.Radius := 4;
        Style.Overflow := ovHidden;
      end;
      ckTabView: begin
        {$IFDEF DARWIN}
        Base.Box.Padding := TTopazUIBoxPart.Create(16, TABVIEW_HEADER_HEIGHT + 6, 16, 14);
        {$ELSE}
        Base.Box.Padding.Top := TABVIEW_HEADER_HEIGHT;
        {$ENDIF}
        SelectedIndex := 0;
      end;
      ckGroupBox: begin
        Base.Box.Padding := TTopazUIBoxPart.Create(12, 22, 12, 12);
        Style.Shape.BorderWidth := 1;
        Style.Shape.Radius := 6;
      end;
      ckSeparator:
        Style.Shape.Fill.SetSolid(TOPAZ_COLOR_BORDER);
      ckProgress: begin
        Min := 0;
        Max := 100;
      end;
    end;
  end;
end;

function ElemText(AElement: PTopazUIElement): UnicodeString;
begin
  with AElement^.Properties.Text do
    if Length(Parts) > 0 then
      Result := Parts[0].Content
    else
      Result := '';
end;

function MakeTextBlock(const AText: UnicodeString; AColor: TTopazUIColor;
  AHorizontal, AVertical: TTopazUIElementTextPosition;
  ASize: Double = 0): TTopazUIElementTextBlock;
var
  T: TTopazUIElementText;
begin
  Result.Init;
  T.Init;
  T.Content := AText;
  T.Color := AColor;
  T.HorizontalPosition := AHorizontal;
  T.VerticalPosition := AVertical;
  if ASize > 0 then
    T.Font.Size := ASize;
  Result.AddText(T);
end;

{ TTopazUIElement }

procedure TTopazUIElement.Init(AControl: TTopazUIControlKind);
begin
  FMaxContentWidthValid := False;
  FMaxContentWidth := 0;
  FLayoutValid := False;
  FLayoutAutoHeight := False;
  FLayoutWidth := 0;
  FLayoutHeight := 0;
  Base.Reset;
  Name := '';
  Window := nil;
  Canvas.Context := nil;
  Canvas.Window := nil;
  Canvas.Width := 0;
  Canvas.Height := 0;
  Canvas.Active := False;
  Canvas.Path := nil;
  Children := nil;
  Properties.Init;
  ParentType := eptNone;
  ApplyControlDefaults(@Self, AControl);
end;

procedure TTopazUIElement.Done;
var
  I: SizeInt;
begin
  Detach;

  for I := Low(Children) to High(Children) do begin
    Children[I]^.Done;
    Dispose(Children[I]);
  end;

  Children := nil;
  Base.Handlers.Clear;
  Properties.Done;
  Canvas.Path := nil;
end;

procedure TTopazUIElement.AddChild(AChild: PTopazUIElement);
begin
  AChild^.ParentType := eptElement;
  AChild^.ParentElement := @Self;
  Insert(AChild, Children, Length(Children));

  if Assigned(Window) then begin
    AChild^.Attach(Window);
    Window^.LayoutElements;
  end;
end;

procedure TTopazUIElement.RemoveChild(AChild: PTopazUIElement; AFree: Boolean);
var
  I: SizeInt;
  Wnd: PTopazUIWindow;
begin
  Wnd := Window;

  for I := Low(Children) to High(Children) do begin
    if Children[I] <> AChild then
      continue;

    AChild^.Detach;
    Delete(Children, I, 1);
    AChild^.ParentType := eptNone;

    if AFree then begin
      AChild^.Done;
      Dispose(AChild);
    end;

    if Assigned(Wnd) then
      Wnd^.LayoutElements;

    exit;
  end;
end;

procedure TTopazUIElement.SetText(const AText: UnicodeString);
var
  T: TTopazUIElementText;
begin
  if Length(Properties.Text.Parts) = 0 then begin
    T.Init;
    Properties.Text.AddText(T);
  end;

  Properties.Text.Parts[0].Content := AText;

  if Assigned(Window) then begin
    Window^.LayoutElements;
    UpdateNative;
  end;
end;

function TTopazUIElement.GetText: UnicodeString;
begin
  Result := ElemText(@Self);
end;

function TTopazUIElement.Fire(const AName: UnicodeString;
  AEvent: PTopazUIEvent): Boolean;
begin
  Result := Base.Handlers.Fire(AName, AEvent);
end;

function TTopazUIElement.Dispatch(AEvent: PTopazUIEvent): Boolean;
var
  Cur: PTopazUIElement;
  EvName: UnicodeString;
  Bubbles: Boolean;
begin
  Result := False;
  EvName := TopazUIEventName(AEvent^.&Type);
  Bubbles := AEvent^.&Type in [uieMouseMove, uieMouseDown, uieMouseUp, uieClick,
    uieDblClick, uieMouseWheel, uieKeyDown, uieKeyUp, uieChar, uieContextMenu];

  if not Properties.Enabled and Bubbles then
    exit;

  Cur := @Self;
  AEvent^.Target := @Self;

  while Assigned(Cur) do begin
    if Cur^.Base.Handlers.Fire(EvName, AEvent) then
      exit(True);

    if (Cur = @Self) and Assigned(Properties.ActionProc) and
       Properties.ActionProc(@Self, AEvent, Properties.ActionData) then
      exit(True);

    if Assigned(Cur^.Base.Events) and (Cur = @Self) and Cur^.Base.Events(AEvent) then
      exit(True);

    if not Bubbles then
      exit;

    case Cur^.ParentType of
      eptElement:
        Cur := Cur^.ParentElement;
      eptWindow: begin
        Result := Cur^.ParentWindow^.Base.Handlers.Fire(EvName, AEvent);
        exit;
      end;
    else
      exit;
    end;
  end;
end;


procedure TTopazUIElement.Invalidate;
var
  R: TTopazUIRect;
  Cur: PTopazUIElement;
begin
  if not Assigned(Window) then
    exit;

  R := AbsoluteBounds;
  InvalidateWindowRect(Window, R.Inflate(2, 2));

  if Properties.Kind = ekNative then
    NativeUpdate(@Self);

  Cur := @Self;

  while Cur^.ParentType = eptElement do begin
    Cur := Cur^.ParentElement;

    if (Cur^.Properties.Control = ckTabView) and (Cur^.Base.Handle <> 0) then
      NativeUpdate(Cur);
  end;
end;

procedure TTopazUIElement.UpdateNative;
begin
  if Properties.Kind = ekNative then
    NativeUpdate(@Self);

  Invalidate;
end;

procedure TTopazUIElement.Focus;
begin
  if Assigned(Window) then
    Window^.FocusElement(@Self);
end;

procedure TTopazUIElement.Attach(AWindow: PTopazUIWindow);
var
  I: SizeInt;
begin
  Window := AWindow;

  for I := 0 to High(Children) do
    Children[I]^.Attach(AWindow);

  if (Properties.Kind = ekNative) and Assigned(AWindow) and
    AWindow^.Base.Initialized and (Base.Handle = 0) then
      NativeCreate(@Self);
end;

procedure TTopazUIElement.Detach;
var
  I: SizeInt;
begin
  for I := 0 to High(Children) do
    Children[I]^.Detach;

  if Assigned(Window) then begin
    if Window^.FocusedElement = @Self then
      Window^.FocusedElement := nil;
    if Window^.HoverElement = @Self then
      Window^.HoverElement := nil;
    if Window^.PressedElement = @Self then
      Window^.PressedElement := nil;
  end;

  if Base.Handle <> 0 then
    NativeDestroy(@Self);

  Window := nil;
end;

{ Layout }

function MarginH(E: PTopazUIElement): Double; inline;
begin
  Result := E^.Base.Box.Margins.Left + E^.Base.Box.Margins.Right;
end;

function MarginV(E: PTopazUIElement): Double; inline;
begin
  Result := E^.Base.Box.Margins.Top + E^.Base.Box.Margins.Bottom;
end;

function InsetH(E: PTopazUIElement): Double; inline;
begin
  Result := E^.Base.Box.Padding.Left + E^.Base.Box.Padding.Right +
    2 * E^.Properties.Style.Shape.BorderWidth;
end;

function InsetV(E: PTopazUIElement): Double; inline;
begin
  Result := E^.Base.Box.Padding.Top + E^.Base.Box.Padding.Bottom +
    2 * E^.Properties.Style.Shape.BorderWidth;
end;

function InsetLeft(E: PTopazUIElement): Double; inline;
begin
  Result := E^.Base.Box.Padding.Left + E^.Properties.Style.Shape.BorderWidth;
end;

function InsetTop(E: PTopazUIElement): Double; inline;
begin
  Result := E^.Base.Box.Padding.Top + E^.Properties.Style.Shape.BorderWidth;
end;

function InFlow(AParent, AChild: PTopazUIElement; AIndex: SizeInt): Boolean;
begin
  Result := AChild^.Properties.Visible and
    (AChild^.Properties.Style.Display <> udNone) and
    (AChild^.Properties.Style.Position <> upAbsolute);

  if Result and (AParent^.Properties.Control = ckTabView) then
    Result := AIndex = AParent^.Properties.SelectedIndex;
end;

function IsLaidOut(AParent, AChild: PTopazUIElement; AIndex: SizeInt): Boolean;
begin
  Result := AChild^.Properties.Visible and
    (AChild^.Properties.Style.Display <> udNone);

  if Result and (AParent^.Properties.Control = ckTabView) then
    Result := AIndex = AParent^.Properties.SelectedIndex;
end;

function SpecSize(E: PTopazUIElement; AHoriz: Boolean; ARef: Double;
  AKnown: Boolean; out V: Double): Boolean;
var
  L: TTopazUILength;
begin
  if AHoriz then
    L := E^.Properties.Style.Width
  else
    L := E^.Properties.Style.Height;

  Result := False;
  V := 0;

  case L.Kind of
    lkPx: begin
      V := L.Value;
      Result := True;
    end;
    lkPercent:
      if AKnown then begin
        V := ARef * L.Value / 100;
        Result := True;
      end;
  end;

  if Result and not E^.Properties.Style.BorderBox then
    if AHoriz then
      V += InsetH(E)
    else
      V += InsetV(E);
end;

procedure ApplyMinMax(E: PTopazUIElement; AHoriz: Boolean; ARef: Double;
  AKnown: Boolean; var V: Double);

  function Resolve(const L: TTopazUILength; out R: Double): Boolean;
  begin
    Result := False;
    R := 0;

    case L.Kind of
      lkPx: begin
        R := L.Value;
        Result := True;
      end;
      lkPercent:
        if AKnown then begin
          R := ARef * L.Value / 100;
          Result := True;
        end;
    end;

    if Result and not E^.Properties.Style.BorderBox then
      if AHoriz then
        R += InsetH(E)
      else
        R += InsetV(E);
  end;

var
  R: Double;
begin
  with E^.Properties.Style do begin
    if AHoriz then begin
      if Resolve(MaxWidth, R) then
        V := Math.Min(V, R);
      if Resolve(MinWidth, R) then
        V := Math.Max(V, R);
    end else begin
      if Resolve(MaxHeight, R) then
        V := Math.Min(V, R);
      if Resolve(MinHeight, R) then
        V := Math.Max(V, R);
    end;
  end;

  if V < 0 then
    V := 0;
end;

function TextSizeOf(E: PTopazUIElement; AMaxW: Double): TPointF;
begin
  if Length(E^.Properties.Text.Parts) = 0 then
    exit(TPointF.Create(0, 0));

  Result := TopazUIMeasureText(E^.Properties.Text, AMaxW);
end;

function LeafSize(E: PTopazUIElement; AMaxW: Double): TPointF;
var
  T: TPointF;
  I: SizeInt;
  W, ItemW: Double;
  InnerMax: Double;
  Img: TPointF;
begin
  InnerMax := 0;
  if AMaxW > 0 then
    InnerMax := Math.Max(1, AMaxW - InsetH(E));

  case E^.Properties.Control of
    ckSwitch, ckSlider, ckProgress, ckTextbox, ckListBox, ckImage, ckSeparator:
      T := TPointF.Create(0, 0);
  else
    T := TextSizeOf(E, InnerMax);
  end;

  with E^.Properties do
    case Control of
      ckButton:
        Result := TPointF.Create(T.X + 28, Math.Max(T.Y + 10, 28));
      ckCheckbox, ckRadio:
        Result := TPointF.Create(T.X + 26, Math.Max(T.Y, 20));
      ckSwitch:
        Result := TPointF.Create(40, 20);
      ckSlider:
        Result := TPointF.Create(140, 22);
      ckProgress:
        Result := TPointF.Create(140, 10);
      ckTextbox:
        Result := TPointF.Create(140, IfThen(Multiline, 60, 26));
      ckCombobox: begin
        W := T.X;
        for I := 0 to High(Items) do begin
          ItemW := TopazUIMeasureText(MakeTextBlock(Items[I], 0, tpStart, tpStart), 0).X;
          if ItemW > W then
            W := ItemW;
        end;
        Result := TPointF.Create(W + 40, 28);
      end;
      ckListBox:
        Result := TPointF.Create(160, Math.Max(60, Length(Items) * LISTBOX_ROW_HEIGHT + 4));
      ckImage: begin
        Img := TPointF.Create(0, 0);
        if Assigned(Image) then
          Img := TopazUIImageSize(Image);
        Result := Img;
      end;
      ckSeparator:
        Result := TPointF.Create(1, 1);
    else
      Result := T;
    end;

  Result.X += InsetH(E);
  Result.Y += InsetV(E);
end;

type
  TTopazUIGridPlace = record
    Col, Row, ColSpan, RowSpan: Integer;
  end;

  TTopazUIGridPlaces = array of TTopazUIGridPlace;

procedure PlaceGrid(E: PTopazUIElement; out APlaces: TTopazUIGridPlaces;
  out ARows, ACols: Integer);
var
  Occ: array of array of Boolean = nil;
  CursorR, CursorC: Integer;
  I: SizeInt;
  P: PTopazUIElement;

  function Free(R, C, RS, CS: Integer): Boolean;
  var
    RR, CC: Integer;
  begin
    for RR := R to R + RS - 1 do
      for CC := C to C + CS - 1 do
        if (RR < Length(Occ)) and Occ[RR][CC] then
          exit(False);

    Result := True;
  end;

  procedure Take(R, C, RS, CS: Integer);
  var
    RR, CC: Integer;
  begin
    while Length(Occ) < R + RS do begin
      SetLength(Occ, Length(Occ) + 1);
      SetLength(Occ[High(Occ)], ACols);
    end;

    for RR := R to R + RS - 1 do
      for CC := C to C + CS - 1 do
        Occ[RR][CC] := True;
  end;

var
  CS, RS, R, C: Integer;
  Found: Boolean;
begin
  ACols := Math.Max(1, Length(E^.Properties.Style.GridColumns));
  SetLength(APlaces, Length(E^.Children));
  CursorR := 0;
  CursorC := 0;

  for I := 0 to High(E^.Children) do begin
    P := E^.Children[I];
    APlaces[I].Col := -1;

    if not InFlow(E, P, I) then
      continue;

    CS := Math.Min(Math.Max(1, P^.Properties.Style.GridColumnSpan), ACols);
    RS := Math.Max(1, P^.Properties.Style.GridRowSpan);

    if (P^.Properties.Style.GridColumn > 0) and (P^.Properties.Style.GridRow > 0) then begin
      C := Math.Min(P^.Properties.Style.GridColumn - 1, ACols - CS);
      R := P^.Properties.Style.GridRow - 1;
      Found := True;
    end else begin
      R := CursorR;
      C := CursorC;
      if P^.Properties.Style.GridColumn > 0 then
        C := Math.Min(P^.Properties.Style.GridColumn - 1, ACols - CS);
      Found := False;

      while not Found do begin
        if (C + CS <= ACols) and Free(R, C, RS, CS) then
          Found := True
        else if P^.Properties.Style.GridColumn > 0 then
          Inc(R)
        else begin
          Inc(C);
          if C + CS > ACols then begin
            C := 0;
            Inc(R);
          end;
        end;
      end;
    end;

    Take(R, C, RS, CS);
    APlaces[I].Col := C;
    APlaces[I].Row := R;
    APlaces[I].ColSpan := CS;
    APlaces[I].RowSpan := RS;
    CursorR := R;
    CursorC := C + CS;
    if CursorC >= ACols then begin
      CursorC := 0;
      Inc(CursorR);
    end;
  end;

  ARows := Math.Max(Length(Occ), Length(E^.Properties.Style.GridRows));
end;

function MaxContentW(E: PTopazUIElement): Double; forward;
procedure LayoutNode(E: PTopazUIElement; BW, BH: Double; AutoH: Boolean); forward;

procedure ClearLayoutMeasurements(E: PTopazUIElement);
var
  I: SizeInt;
begin
  E^.FMaxContentWidthValid := False;
  E^.FLayoutValid := False;
  for I := 0 to High(E^.Children) do
    ClearLayoutMeasurements(E^.Children[I]);
end;

function OuterMaxW(E: PTopazUIElement): Double;
begin
  Result := MaxContentW(E) + MarginH(E);
end;

function MaxContentW(E: PTopazUIElement): Double;
var
  I: SizeInt;
  V, Sum, Cur: Double;
  Places: TTopazUIGridPlaces;
  NRows, NCols, C: Integer;
  ColW: array of Double;
  Gap: Double;
  P: PTopazUIElement;
begin
  if E^.FMaxContentWidthValid then
    exit(E^.FMaxContentWidth);

  if SpecSize(E, True, 0, False, V) then begin
    ApplyMinMax(E, True, 0, False, V);
    E^.FMaxContentWidth := V;
    E^.FMaxContentWidthValid := True;
    exit(V);
  end;

  with E^.Properties do
    if not Container then
      V := LeafSize(E, 0).X
    else begin
      Sum := 0;
      Cur := 0;
      Gap := Style.ColumnGap;

      case Style.Display of
        udFlex:
          for I := 0 to High(E^.Children) do begin
            P := E^.Children[I];
            if not InFlow(E, P, I) then
              continue;
            if Style.FlexDirection in [fdRow, fdRowReverse] then begin
              if Sum > 0 then
                Sum += Gap;
              Sum += OuterMaxW(P);
            end else
              Sum := Math.Max(Sum, OuterMaxW(P));
          end;
        udGrid: begin
          PlaceGrid(E, Places, NRows, NCols);
          SetLength(ColW, NCols);
          for C := 0 to NCols - 1 do
            if (C <= High(Style.GridColumns)) and (Style.GridColumns[C].Kind = lkPx) then
              ColW[C] := Style.GridColumns[C].Value
            else
              ColW[C] := 0;

          for I := 0 to High(E^.Children) do
            if (Places[I].Col >= 0) and (Places[I].ColSpan = 1) then begin
              C := Places[I].Col;
              if not ((C <= High(Style.GridColumns)) and (Style.GridColumns[C].Kind = lkPx)) then
                ColW[C] := Math.Max(ColW[C], OuterMaxW(E^.Children[I]));
            end;

          for C := 0 to NCols - 1 do
            Sum += ColW[C];
          Sum += Gap * (NCols - 1);
        end;
      else
        for I := 0 to High(E^.Children) do
          if InFlow(E, E^.Children[I], I) then
            Sum := Math.Max(Sum, OuterMaxW(E^.Children[I]));
      end;

      if Control = ckTabView then
        Sum := Math.Max(Sum, 0);

      V := Sum + InsetH(E);
    end;

  ApplyMinMax(E, True, 0, False, V);
  E^.FMaxContentWidth := V;
  E^.FMaxContentWidthValid := True;
  Result := V;
end;

procedure LayoutAbsolute(E: PTopazUIElement; CW, CH: Double);
var
  I: SizeInt;
  P: PTopazUIElement;
  W, H, X, Y: Double;
  HasW, HasH: Boolean;
  BaseX, BaseY: Double;
begin
  BaseX := E^.Properties.Style.Shape.BorderWidth;
  BaseY := BaseX;

  for I := 0 to High(E^.Children) do begin
    P := E^.Children[I];

    if not IsLaidOut(E, P, I) or (P^.Properties.Style.Position <> upAbsolute) then
      continue;

    with P^.Properties.Style do begin
      HasW := SpecSize(P, True, CW, True, W);
      HasH := SpecSize(P, False, CH, True, H);

      if not HasW then
        if (Left.Kind = lkPx) and (Right.Kind = lkPx) then
          W := CW - Left.Value - Right.Value - MarginH(P)
        else
          W := MaxContentW(P);

      ApplyMinMax(P, True, CW, True, W);

      if not HasH and (Top.Kind = lkPx) and (Bottom.Kind = lkPx) then begin
        H := CH - Top.Value - Bottom.Value - MarginV(P);
        HasH := True;
      end;

      if HasH then begin
        ApplyMinMax(P, False, CH, True, H);
        LayoutNode(P, W, H, False);
      end else
        LayoutNode(P, W, 0, True);

      H := P^.Base.Box.Height;

      if Left.Kind = lkPx then
        X := Left.Value + P^.Base.Box.Margins.Left
      else if Right.Kind = lkPx then
        X := CW - Right.Value - W - P^.Base.Box.Margins.Right
      else
        X := P^.Base.Box.Margins.Left;

      if Top.Kind = lkPx then
        Y := Top.Value + P^.Base.Box.Margins.Top
      else if Bottom.Kind = lkPx then
        Y := CH - Bottom.Value - H - P^.Base.Box.Margins.Bottom
      else
        Y := P^.Base.Box.Margins.Top;
    end;

    P^.Base.Box.Left := Round(BaseX + X);
    P^.Base.Box.Top := Round(BaseY + Y);
  end;
end;

procedure ApplyRelative(E: PTopazUIElement);
var
  I: SizeInt;
  P: PTopazUIElement;
begin
  for I := 0 to High(E^.Children) do begin
    P := E^.Children[I];

    if P^.Properties.Style.Position <> upRelative then
      continue;

    with P^.Properties.Style do begin
      if Left.Kind = lkPx then
        P^.Base.Box.Left += Round(Left.Value)
      else if Right.Kind = lkPx then
        P^.Base.Box.Left -= Round(Right.Value);

      if Top.Kind = lkPx then
        P^.Base.Box.Top += Round(Top.Value)
      else if Bottom.Kind = lkPx then
        P^.Base.Box.Top -= Round(Bottom.Value);
    end;
  end;
end;

function StretchesInBlock(E: PTopazUIElement): Boolean;
begin
  Result := E^.Properties.Container or
    (E^.Properties.Control in [ckLabel, ckSeparator, ckListBox]);
end;

procedure LayoutBlock(E: PTopazUIElement; CW, CH: Double; AutoH: Boolean;
  out AContentW, AContentH: Double);
var
  I: SizeInt;
  P: PTopazUIElement;
  Y, W, H, X: Double;
  HasW, HasH: Boolean;
  Ink: Double;
begin
  Y := 0;
  AContentW := 0;
  Ink := 0;

  for I := 0 to High(E^.Children) do begin
    P := E^.Children[I];

    if not InFlow(E, P, I) then
      continue;

    HasW := SpecSize(P, True, CW, True, W);

    if not HasW then
      if StretchesInBlock(P) then
        W := CW - MarginH(P)
      else
        W := Math.Min(MaxContentW(P), Math.Max(0, CW - MarginH(P)));

    ApplyMinMax(P, True, CW, True, W);
    HasH := SpecSize(P, False, CH, not AutoH, H);

    if HasH then begin
      ApplyMinMax(P, False, CH, not AutoH, H);
      LayoutNode(P, W, H, False);
    end else
      LayoutNode(P, W, 0, True);

    H := P^.Base.Box.Height;
    X := P^.Base.Box.Margins.Left;

    P^.Base.Box.Left := Round(InsetLeft(E) + X);
    P^.Base.Box.Top := Round(InsetTop(E) + Y + P^.Base.Box.Margins.Top);
    Y += H + MarginV(P);
    AContentW := Math.Max(AContentW, X + W + P^.Base.Box.Margins.Right);
  end;

  AContentH := Y;
end;

type
  TFlexItem = record
    P: PTopazUIElement;
    Main, Cross: Double;
    MarginMain, MarginCross: Double;
    Grow, Shrink: Double;
    Align: TTopazUIAlign;
    PosMain, PosCross: Double;
    Laid: Boolean;
    LW, LH: Double;
    CrossAuto: Boolean;
  end;

procedure LayoutFlex(E: PTopazUIElement; CW, CH: Double; AutoH: Boolean;
  out AContentW, AContentH: Double);
var
  Items: array of TFlexItem = nil;
  IsRow, Rev, MainFinite, CrossKnown, Wrap: Boolean;
  AvailMain, AvailCross, MainGap, CrossGap: Double;
  I, J, LineStart, N: SizeInt;
  P: PTopazUIElement;
  V, Sum, Free, TotalGrow, TotalScaled, Used, Off, GapExtra, LineCross, CrossCursor,
    MaxMain, Cursor, W, H, MC: Double;
  Count: SizeInt;
  HasSpec: Boolean;

  function BasisOf(var It: TFlexItem): Double;
  var
    L: TTopazUILength;
    Spec: Double;
  begin
    L := P^.Properties.Style.FlexBasis;

    if L.Kind = lkPx then
      exit(L.Value);
    if L.Kind = lkPercent then
      if MainFinite then
        exit(AvailMain * L.Value / 100);

    if SpecSize(P, IsRow, AvailMain, MainFinite, Spec) then
      exit(Spec);

    if IsRow then
      Result := MaxContentW(P)
    else begin
      LayoutNode(P, It.Cross, 0, True);
      It.Laid := True;
      It.LW := It.Cross;
      It.LH := P^.Base.Box.Height;
      Result := It.LH;
    end;
  end;

  function OuterMain(const It: TFlexItem): Double; inline;
  begin
    Result := It.Main + It.MarginMain;
  end;

  procedure FinishLine(AFrom, ATo: SizeInt);
  var
    K: SizeInt;
    LineMax: Double;
  begin
    Count := ATo - AFrom + 1;
    Sum := MainGap * (Count - 1);
    TotalGrow := 0;
    TotalScaled := 0;

    for K := AFrom to ATo do begin
      Sum += OuterMain(Items[K]);
      TotalGrow += Items[K].Grow;
      TotalScaled += Items[K].Shrink * Items[K].Main;
    end;

    if MainFinite then begin
      Free := AvailMain - Sum;

      if (Free > 0) and (TotalGrow > 0) then
        for K := AFrom to ATo do
          Items[K].Main += Free * Items[K].Grow / TotalGrow
      else if (Free < 0) and (TotalScaled > 0) then
        for K := AFrom to ATo do
          Items[K].Main += Free * (Items[K].Shrink * Items[K].Main) / TotalScaled;
    end;

    Used := MainGap * (Count - 1);

    for K := AFrom to ATo do begin
      P := Items[K].P;
      if Items[K].Main < 0 then
        Items[K].Main := 0;
      ApplyMinMax(P, IsRow, AvailMain, MainFinite, Items[K].Main);
      Used += OuterMain(Items[K]);

      if IsRow then begin
        if SpecSize(P, False, CH, not AutoH, H) then begin
          ApplyMinMax(P, False, CH, not AutoH, H);
          Items[K].Cross := H;
          Items[K].CrossAuto := False;
        end else begin
          if not (Items[K].Laid and (Items[K].LW = Items[K].Main)) then begin
            LayoutNode(P, Items[K].Main, 0, True);
            Items[K].Laid := True;
            Items[K].LW := Items[K].Main;
            Items[K].LH := P^.Base.Box.Height;
          end;
          Items[K].Cross := Items[K].LH;
          Items[K].CrossAuto := True;
        end;
      end;
    end;

    LineMax := 0;
    for K := AFrom to ATo do
      LineMax := Math.Max(LineMax, Items[K].Cross + Items[K].MarginCross);

    if (not Wrap) and CrossKnown then
      LineCross := AvailCross
    else
      LineCross := LineMax;

    Free := 0;
    if MainFinite then
      Free := Math.Max(0, AvailMain - Used);

    Off := 0;
    GapExtra := 0;

    case E^.Properties.Style.JustifyContent of
      jcEnd:
        Off := Free;
      jcCenter:
        Off := Free / 2;
      jcSpaceBetween:
        if Count > 1 then
          GapExtra := Free / (Count - 1);
      jcSpaceAround: begin
        GapExtra := Free / Count;
        Off := GapExtra / 2;
      end;
      jcSpaceEvenly: begin
        GapExtra := Free / (Count + 1);
        Off := GapExtra;
      end;
    end;

    Cursor := Off;

    for K := 0 to Count - 1 do begin
      if Rev then
        J := ATo - K
      else
        J := AFrom + K;

      with Items[J] do begin
        P := Items[J].P;

        if Align = alStretch then
          if (IsRow and CrossAuto) or (not IsRow and Items[J].CrossAuto) then
            Cross := LineCross - MarginCross;

        case Align of
          alEnd:
            PosCross := LineCross - Cross - MarginCross;
          alCenter:
            PosCross := (LineCross - Cross - MarginCross) / 2;
        else
          PosCross := 0;
        end;

        PosCross += CrossCursor;
        PosMain := Cursor;
        Cursor += OuterMain(Items[J]) + MainGap + GapExtra;

        if IsRow then begin
          W := Main;
          H := Cross;
        end else begin
          W := Cross;
          H := Main;
        end;

        if not (Laid and (LW = W) and (LH = H)) then
          LayoutNode(P, W, H, False);

        if IsRow then begin
          P^.Base.Box.Left := Round(InsetLeft(E) + PosMain + P^.Base.Box.Margins.Left);
          P^.Base.Box.Top := Round(InsetTop(E) + PosCross + P^.Base.Box.Margins.Top);
        end else begin
          P^.Base.Box.Left := Round(InsetLeft(E) + PosCross + P^.Base.Box.Margins.Left);
          P^.Base.Box.Top := Round(InsetTop(E) + PosMain + P^.Base.Box.Margins.Top);
        end;
      end;
    end;

    MaxMain := Math.Max(MaxMain, Used);
    CrossCursor += LineCross + CrossGap;
  end;

begin
  with E^.Properties.Style do begin
    IsRow := FlexDirection in [fdRow, fdRowReverse];
    Rev := FlexDirection in [fdRowReverse, fdColumnReverse];
    Wrap := FlexWrap = fwWrap;
    MainGap := IfThen(IsRow, ColumnGap, RowGap);
    CrossGap := IfThen(IsRow, RowGap, ColumnGap);
  end;

  if IsRow then begin
    MainFinite := True;
    AvailMain := CW;
    CrossKnown := not AutoH;
    AvailCross := CH;
  end else begin
    MainFinite := not AutoH;
    AvailMain := CH;
    CrossKnown := True;
    AvailCross := CW;
  end;

  SetLength(Items, Length(E^.Children));
  N := 0;
  for I := 0 to High(E^.Children) do begin
    P := E^.Children[I];

    if not InFlow(E, P, I) then
      continue;

    Items[N] := Default(TFlexItem);
    Items[N].P := P;
    Items[N].Grow := P^.Properties.Style.FlexGrow;
    Items[N].Shrink := P^.Properties.Style.FlexShrink;

    if P^.Properties.Style.AlignSelf <> alAuto then
      Items[N].Align := P^.Properties.Style.AlignSelf
    else
      Items[N].Align := E^.Properties.Style.AlignItems;

    if IsRow then begin
      Items[N].MarginMain := MarginH(P);
      Items[N].MarginCross := MarginV(P);
    end else begin
      Items[N].MarginMain := MarginV(P);
      Items[N].MarginCross := MarginH(P);

      HasSpec := SpecSize(P, True, CW, True, W);
      if HasSpec then begin
        Items[N].CrossAuto := False;
      end else if Items[N].Align = alStretch then begin
        W := CW - MarginH(P);
        Items[N].CrossAuto := True;
      end else begin
        W := Math.Min(MaxContentW(P), Math.Max(0, CW - MarginH(P)));
        Items[N].CrossAuto := False;
      end;

      ApplyMinMax(P, True, CW, True, W);
      Items[N].Cross := W;
    end;

    Items[N].Main := BasisOf(Items[N]);
    ApplyMinMax(P, IsRow, AvailMain, MainFinite, Items[N].Main);
    Inc(N);
  end;
  SetLength(Items, N);

  CrossCursor := 0;
  MaxMain := 0;
  LineStart := 0;
  Sum := 0;

  if Length(Items) > 0 then begin
    for I := 0 to High(Items) do begin
      MC := OuterMain(Items[I]);

      if Wrap and MainFinite and (I > LineStart) and
        (Sum + MainGap + MC > AvailMain) then begin
          FinishLine(LineStart, I - 1);
          LineStart := I;
          Sum := 0;
      end;

      if I > LineStart then
        Sum += MainGap;
      Sum += MC;
    end;

    FinishLine(LineStart, High(Items));
    CrossCursor -= CrossGap;
  end else
    CrossCursor := 0;

  if IsRow then begin
    AContentW := MaxMain;
    AContentH := CrossCursor;
  end else begin
    AContentW := CrossCursor;
    AContentH := MaxMain;
  end;
end;

procedure LayoutGrid(E: PTopazUIElement; CW, CH: Double; AutoH: Boolean;
  out AContentW, AContentH: Double);
var
  Places: TTopazUIGridPlaces;
  NRows, NCols, I, C, R, K: Integer;
  ColW, RowH, ColX, RowY: array of Double;
  FrSum, Fixed, Remaining, W, H, X, Y, CellW, CellH, V: Double;
  P: PTopazUIElement;
  L: TTopazUILength;
  Align: TTopazUIAlign;
begin
  PlaceGrid(E, Places, NRows, NCols);
  SetLength(ColW, NCols);
  SetLength(RowH, NRows);
  SetLength(ColX, NCols);
  SetLength(RowY, NRows);

  with E^.Properties.Style do begin
    Fixed := ColumnGap * (NCols - 1);
    FrSum := 0;

    for C := 0 to NCols - 1 do begin
      if C <= High(GridColumns) then
        L := GridColumns[C]
      else
        L := TTopazUILength.Fr(1);

      case L.Kind of
        lkPx:
          ColW[C] := L.Value;
        lkPercent:
          ColW[C] := CW * L.Value / 100;
        lkFr: begin
          ColW[C] := -1;
          FrSum += L.Value;
        end;
      else
        ColW[C] := 0;
        for I := 0 to High(E^.Children) do
          if (Places[I].Col = C) and (Places[I].ColSpan = 1) then
            ColW[C] := Math.Max(ColW[C], OuterMaxW(E^.Children[I]));
      end;

      if ColW[C] >= 0 then
        Fixed += ColW[C];
    end;

    Remaining := Math.Max(0, CW - Fixed);

    for C := 0 to NCols - 1 do
      if ColW[C] < 0 then begin
        if C <= High(GridColumns) then
          V := GridColumns[C].Value
        else
          V := 1;
        ColW[C] := IfThen(FrSum > 0, Remaining * V / FrSum, 0);
      end;

    X := 0;
    for C := 0 to NCols - 1 do begin
      ColX[C] := X;
      X += ColW[C] + ColumnGap;
    end;

    for R := 0 to NRows - 1 do begin
      if R <= High(GridRows) then
        L := GridRows[R]
      else
        L := TTopazUILength.Auto;

      case L.Kind of
        lkPx:
          RowH[R] := L.Value;
        lkPercent:
          RowH[R] := IfThen(AutoH, 0, CH * L.Value / 100);
      else
        RowH[R] := 0;
      end;
    end;

    for I := 0 to High(E^.Children) do begin
      if Places[I].Col < 0 then
        continue;

      P := E^.Children[I];
      R := Places[I].Row;

      if (Places[I].RowSpan <> 1) or
        ((R <= High(GridRows)) and (GridRows[R].Kind in [lkPx, lkPercent])) then
          continue;

      CellW := ColW[Places[I].Col];
      for K := 1 to Places[I].ColSpan - 1 do
        CellW += ColumnGap + ColW[Places[I].Col + K];
      CellW -= MarginH(P);

      if not SpecSize(P, True, CellW, True, W) then
        W := CellW;
      ApplyMinMax(P, True, CellW, True, W);

      if SpecSize(P, False, 0, False, H) then
        ApplyMinMax(P, False, 0, False, H)
      else begin
        LayoutNode(P, W, 0, True);
        H := P^.Base.Box.Height;
      end;

      RowH[R] := Math.Max(RowH[R], H + MarginV(P));
    end;

    Y := 0;
    for R := 0 to NRows - 1 do begin
      RowY[R] := Y;
      Y += RowH[R] + RowGap;
    end;

    AContentW := X - ColumnGap;
    AContentH := Y - RowGap;

    if NRows = 0 then
      AContentH := 0;

    for I := 0 to High(E^.Children) do begin
      if Places[I].Col < 0 then
        continue;

      P := E^.Children[I];
      C := Places[I].Col;
      R := Places[I].Row;

      CellW := ColW[C];
      for K := 1 to Places[I].ColSpan - 1 do
        CellW += ColumnGap + ColW[C + K];

      CellH := 0;
      for K := 0 to Places[I].RowSpan - 1 do
        if R + K < NRows then
          CellH += RowH[R + K] + IfThen(K > 0, RowGap, 0);

      CellW -= MarginH(P);
      CellH -= MarginV(P);

      if not SpecSize(P, True, CellW, True, W) then
        W := CellW;
      ApplyMinMax(P, True, CellW, True, W);

      if P^.Properties.Style.AlignSelf <> alAuto then
        Align := P^.Properties.Style.AlignSelf
      else
        Align := AlignItems;

      if SpecSize(P, False, CellH, True, H) then
        ApplyMinMax(P, False, CellH, True, H)
      else if Align = alStretch then
        H := CellH
      else begin
        LayoutNode(P, W, 0, True);
        H := P^.Base.Box.Height;
      end;

      LayoutNode(P, W, H, False);

      Y := 0;
      case Align of
        alEnd:
          Y := CellH - H;
        alCenter:
          Y := (CellH - H) / 2;
      end;

      P^.Base.Box.Left := Round(InsetLeft(E) + ColX[C] + P^.Base.Box.Margins.Left);
      P^.Base.Box.Top := Round(InsetTop(E) + RowY[R] + Y + P^.Base.Box.Margins.Top);
    end;
  end;
end;

procedure LayoutNode(E: PTopazUIElement; BW, BH: Double; AutoH: Boolean);
var
  CW, CH, ContentW, ContentH, Total: Double;
begin
  // Sizing and placement can visit the same subtree with identical constraints.
  if E^.FLayoutValid and (E^.FLayoutWidth = BW) and
    (E^.FLayoutHeight = BH) and (E^.FLayoutAutoHeight = AutoH) then
      exit;
  E^.FLayoutValid := False;
  E^.FLayoutWidth := BW;
  E^.FLayoutHeight := BH;
  E^.FLayoutAutoHeight := AutoH;
  E^.Base.Box.Width := Round(BW);
  CW := Math.Max(0, BW - InsetH(E));
  CH := Math.Max(0, BH - InsetV(E));
  ContentW := 0;
  ContentH := 0;

  if Length(E^.Children) > 0 then begin
    case E^.Properties.Style.Display of
      udFlex:
        LayoutFlex(E, CW, CH, AutoH, ContentW, ContentH);
      udGrid:
        LayoutGrid(E, CW, CH, AutoH, ContentW, ContentH);
    else
      LayoutBlock(E, CW, CH, AutoH, ContentW, ContentH);
    end;
  end;

  if AutoH then begin
    if Length(E^.Children) = 0 then
      Total := LeafSize(E, BW).Y
    else
      Total := ContentH + InsetV(E);

    ApplyMinMax(E, False, 0, False, Total);
    BH := Total;
    CH := Math.Max(0, BH - InsetV(E));
  end;

  E^.Base.Box.Height := Round(BH);

  if Length(E^.Children) > 0 then begin
    LayoutAbsolute(E, CW + E^.Base.Box.Padding.Left + E^.Base.Box.Padding.Right,
      CH + E^.Base.Box.Padding.Top + E^.Base.Box.Padding.Bottom);
    ApplyRelative(E);
  end;

  E^.Properties.ContentWidth := ContentW + InsetH(E);
  E^.Properties.ContentHeight := ContentH + InsetV(E);

  with E^.Properties do begin
    ScrollX := Math.Max(0, Math.Min(ScrollX, Math.Max(0, ContentWidth - BW)));
    ScrollY := Math.Max(0, Math.Min(ScrollY, Math.Max(0, ContentHeight - BH)));
  end;
  E^.FLayoutValid := True;
end;

procedure SyncNativeTree(AElement: PTopazUIElement);
var
  I: SizeInt;
begin
  if (AElement^.Properties.Kind = ekNative) and AElement^.Base.Initialized then
    NativeUpdate(AElement);

  for I := 0 to High(AElement^.Children) do
    SyncNativeTree(AElement^.Children[I]);
end;

procedure TTopazUIElement.Layout;
begin
  ClearLayoutMeasurements(@Self);
  LayoutNode(@Self, Base.Box.Width, Base.Box.Height, False);
  SyncNativeTree(@Self);
  Invalidate;
end;

function TTopazUIElement.AbsoluteOrigin: TPointF;
var
  Cur: PTopazUIElement;
  Client: TTopazUIRect;
begin
  Result := TPointF.Create(0, 0);
  Cur := @Self;

  while Assigned(Cur) do begin
    Result.X += Cur^.Base.Box.Left;
    Result.Y += Cur^.Base.Box.Top;

    case Cur^.ParentType of
      eptElement: begin
        Cur := Cur^.ParentElement;
        if Cur^.Properties.Style.Overflow = ovScroll then begin
          Result.X -= Cur^.Properties.ScrollX;
          Result.Y -= Cur^.Properties.ScrollY;
        end;
      end;
      eptWindow: begin
        Client := WindowClientRect(Cur^.ParentWindow);
        Result.X += Client.Left;
        Result.Y += Client.Top;
        break;
      end;
    else
      break;
    end;
  end;
end;

function TTopazUIElement.AbsoluteBounds: TTopazUIRect;
var
  O: TPointF;
begin
  O := AbsoluteOrigin;
  Result := TTopazUIRect.Bounds(O.X, O.Y, Base.Box.Width, Base.Box.Height);
end;

function SortedChildren(E: PTopazUIElement): TTopazUIElements;
var
  I, J: SizeInt;
  Tmp: PTopazUIElement;
begin
  Result := Copy(E^.Children);

  for I := 1 to High(Result) do begin
    Tmp := Result[I];
    J := I - 1;
    while (J >= 0) and (Result[J]^.Properties.Style.ZIndex > Tmp^.Properties.Style.ZIndex) do begin
      Result[J + 1] := Result[J];
      Dec(J);
    end;
    Result[J + 1] := Tmp;
  end;
end;

function ChildIndex(AParent, AChild: PTopazUIElement): SizeInt;
begin
  for Result := 0 to High(AParent^.Children) do
    if AParent^.Children[Result] = AChild then
      exit;

  Result := -1;
end;

function TTopazUIElement.HitTest(AX, AY: Double): PTopazUIElement;
var
  Kids: TTopazUIElements;
  I: SizeInt;
  LX, LY: Double;
begin
  Result := nil;

  if not Properties.Visible or (Properties.Style.Display = udNone) then
    exit;

  if (AX < 0) or (AY < 0) or (AX >= Base.Box.Width) or (AY >= Base.Box.Height) then
    exit;

  LX := AX;
  LY := AY;

  if Properties.Style.Overflow = ovScroll then begin
    LX += Properties.ScrollX;
    LY += Properties.ScrollY;
  end;

  Kids := SortedChildren(@Self);

  for I := High(Kids) downto 0 do
    if IsLaidOut(@Self, Kids[I], ChildIndex(@Self, Kids[I])) then begin
      Result := Kids[I]^.HitTest(LX - Kids[I]^.Base.Box.Left, LY - Kids[I]^.Base.Box.Top);
      if Assigned(Result) then
        exit;
    end;

  Result := @Self;
end;

{ Painting }

function IsTransparentBrush(const ABrush: TTopazUIElementShapeBrush): Boolean;
begin
  Result := (ABrush.Kind = bkSolid) and ABrush.Color.IsTransparent;
end;

procedure PaintDefault(AElement: PTopazUIElement; var ACanvas: TTopazUIElementCanvas);
var
  W, H, BW, X, Y, Track: Double;
  Rect, Inner: TTopazUIRect;
  I: SizeInt;
  Sel: Boolean;
  Brush: TTopazUIElementShapeBrush;
  Block: TTopazUIElementTextBlock;
  Cur: Double;
begin
  W := AElement^.Base.Box.Width;
  H := AElement^.Base.Box.Height;

  with AElement^.Properties, Style do begin
    Rect := TTopazUIRect.Bounds(0, 0, W, H);
    BW := Shape.BorderWidth;

    if not IsTransparentBrush(Shape.Fill) then
      ACanvas.FillRoundRect(Rect, Shape.Radius, Shape.Fill);

    if (BW > 0) and not Shape.BorderColor.IsTransparent then
      ACanvas.StrokeRoundRect(Rect.Inflate(-BW / 2, -BW / 2), Math.Max(0, Shape.Radius - BW / 2),
        Shape.BorderColor, BW);

    Inner := TTopazUIRect.Create(InsetLeft(AElement), InsetTop(AElement),
      W - InsetLeft(AElement) - AElement^.Base.Box.Padding.Right - BW,
      H - InsetTop(AElement) - AElement^.Base.Box.Padding.Bottom - BW);

    case Control of
      ckLabel:
        ACanvas.DrawText(Text, Inner);

      ckContainer, ckScrollView:
        if (Length(Text.Parts) > 0) and (Text.Parts[0].Content <> '') then
          ACanvas.DrawText(Text, Inner);

      ckGroupBox:
        if (Length(Text.Parts) > 0) and (Text.Parts[0].Content <> '') then
          ACanvas.DrawText(Text, TTopazUIRect.Create(14, 2, W - 14, 20));

      ckSeparator:
        ACanvas.FillRect(Rect, Shape.Fill);

      ckImage:
        if Assigned(Image) then
          ACanvas.DrawImage(Image, Inner);

      ckSwitch: begin
        // WinUI ToggleSwitch: 40x20 track, 12px knob
        Track := Math.Min(H, 20);
        Y := (H - Track) / 2;
        if Checked then begin
          Brush.SetSolid(TOPAZ_COLOR_ACCENT);
          ACanvas.FillRoundRect(TTopazUIRect.Bounds(0, Y, 40, Track), Track / 2, Brush);
          Brush.SetSolid($FFFFFFFF);
          X := 40 - 4 - 12;
        end else begin
          ACanvas.StrokeRoundRect(TTopazUIRect.Bounds(0.5, Y + 0.5, 39, Track - 1), (Track - 1) / 2,
            $6B6B6BFF, 1);
          Brush.SetSolid($5A5A5AFF);
          X := 4;
        end;
        ACanvas.FillEllipse(TTopazUIRect.Bounds(X, Y + 4, 12, 12), Brush);
      end;

      ckListBox: begin
        ACanvas.Save;
        ACanvas.ClipRoundRect(Rect, Shape.Radius);

        for I := 0 to High(Items) do begin
          Y := 2 + I * LISTBOX_ROW_HEIGHT - ScrollY;
          if (Y + LISTBOX_ROW_HEIGHT < 0) or (Y > H) then
            continue;

          Sel := I = SelectedIndex;
          if Sel then begin
            Brush.SetSolid(TOPAZ_COLOR_ACCENT);
            ACanvas.FillRect(TTopazUIRect.Bounds(2, Y, W - 4, LISTBOX_ROW_HEIGHT), Brush);
          end;

          Block := MakeTextBlock(Items[I], IfThen(Sel, $FFFFFFFF, TOPAZ_COLOR_TEXT),
            tpStart, tpCenter);
          ACanvas.DrawText(Block, TTopazUIRect.Bounds(8, Y, W - 16, LISTBOX_ROW_HEIGHT));
        end;

        ACanvas.Restore;
      end;

      ckTabView: begin
        Cur := BW;
        ACanvas.DrawLine(0, TABVIEW_HEADER_HEIGHT - 0.5, W, TABVIEW_HEADER_HEIGHT - 0.5, TOPAZ_COLOR_BORDER, 1);

        for I := 0 to High(Items) do begin
          Block := MakeTextBlock(Items[I], IfThen(I = SelectedIndex, TOPAZ_COLOR_ACCENT, TOPAZ_COLOR_TEXT),
            tpCenter, tpCenter);
          Track := TopazUIMeasureText(Block, 0).X + 24;
          ACanvas.DrawText(Block, TTopazUIRect.Bounds(Cur, 0, Track, TABVIEW_HEADER_HEIGHT - 2));

          if I = SelectedIndex then
            ACanvas.DrawLine(Cur, TABVIEW_HEADER_HEIGHT - 1.5, Cur + Track, TABVIEW_HEADER_HEIGHT - 1.5,
              TOPAZ_COLOR_ACCENT, 3);

          Cur += Track;
        end;
      end;
    end;
  end;
end;

procedure TTopazUIElement.Paint(var ACanvas: TTopazUIElementCanvas;
  const ADirty: TTopazUIRect);
var
  Ev: TTopazUIEvent;
  Kids: TTopazUIElements;
  I, Idx: SizeInt;
  Clip: Boolean;
  Handled: Boolean;
begin
  if not Properties.Visible or (Properties.Style.Display = udNone) then
    exit;

  Canvas := ACanvas;
  Canvas.Width := Base.Box.Width;
  Canvas.Height := Base.Box.Height;
  Canvas.Active := True;

  Canvas.Save;

  if Properties.Style.Opacity < 1 then
    Canvas.SetOpacity(Properties.Style.Opacity);

  Ev := TTopazUIEvent.Create(uieBeforePaint, @Self);
  Ev.DirtyRect := ADirty;
  Base.Handlers.Fire('beforepaint', @Ev);

  Ev := TTopazUIEvent.Create(uiePaint, @Self);
  Ev.DirtyRect := ADirty;
  Handled := Base.Handlers.Fire('paint', @Ev);

  if not Handled and (Properties.Kind <> ekNative) then
    PaintDefault(@Self, Canvas);

  Clip := Properties.Style.Overflow <> ovVisible;
  Canvas.Save;

  if Clip then
    Canvas.ClipRoundRect(TTopazUIRect.Bounds(0, 0, Base.Box.Width, Base.Box.Height),
      Properties.Style.Shape.Radius);

  if Properties.Style.Overflow = ovScroll then
    Canvas.Translate(-Properties.ScrollX, -Properties.ScrollY);

  Kids := SortedChildren(@Self);

  for I := 0 to High(Kids) do begin
    Idx := ChildIndex(@Self, Kids[I]);

    if ((Kids[I]^.Properties.Kind = ekNative) and (Kids[I]^.Base.Handle <> 0) and
      not Kids[I]^.Properties.Container) or
      ((Properties.Control = ckTabView) and (Base.Handle <> 0)) or
      not IsLaidOut(@Self, Kids[I], Idx) then
      continue;

    Canvas.Save;
    Canvas.Translate(Kids[I]^.Base.Box.Left, Kids[I]^.Base.Box.Top);
    Kids[I]^.Paint(Canvas, TTopazUIRect.Bounds(ADirty.Left - Kids[I]^.Base.Box.Left,
      ADirty.Top - Kids[I]^.Base.Box.Top, ADirty.Width, ADirty.Height));
    Canvas.Restore;
  end;

  Canvas.Restore;

  Ev := TTopazUIEvent.Create(uieAfterPaint, @Self);
  Ev.DirtyRect := ADirty;
  Base.Handlers.Fire('afterpaint', @Ev);

  Canvas.Restore;
  Canvas.Active := False;
end;

{ TTopazUIElementFactory }

class function TTopazUIElementFactory.New(AControl: TTopazUIControlKind;
  const AText: UnicodeString): PTopazUIElement;
begin
  System.New(Result);
  Result^.Init(AControl);

  if AText <> '' then begin
    Result^.Properties.Text.Init;
    Result^.SetText(AText);
  end;
end;

class function TTopazUIElementFactory.NewContainer: PTopazUIElement;
begin
  Result := New(ckContainer);
end;

class function TTopazUIElementFactory.NewLabel(const AText: UnicodeString
  ): PTopazUIElement;
begin
  Result := New(ckLabel, AText);
end;

class function TTopazUIElementFactory.NewButton(const AText: UnicodeString
  ): PTopazUIElement;
begin
  Result := New(ckButton, AText);
end;

class function TTopazUIElementFactory.NewCheckbox(const AText: UnicodeString;
  AChecked: Boolean): PTopazUIElement;
begin
  Result := New(ckCheckbox, AText);
  Result^.Properties.Checked := AChecked;
end;

class function TTopazUIElementFactory.NewRadio(const AText,
  AGroup: UnicodeString): PTopazUIElement;
begin
  Result := New(ckRadio, AText);
  Result^.Properties.Group := AGroup;
end;

class function TTopazUIElementFactory.NewTextbox(const AText: UnicodeString
  ): PTopazUIElement;
begin
  Result := New(ckTextbox, AText);
end;

class function TTopazUIElementFactory.NewCombobox(
  const AItems: array of UnicodeString): PTopazUIElement;
var
  I: SizeInt;
begin
  Result := New(ckCombobox);
  SetLength(Result^.Properties.Items, Length(AItems));

  for I := 0 to High(AItems) do
    Result^.Properties.Items[I] := AItems[I];

  if Length(AItems) > 0 then
    Result^.Properties.SelectedIndex := 0;
end;

class function TTopazUIElementFactory.NewListBox(
  const AItems: array of UnicodeString): PTopazUIElement;
var
  I: SizeInt;
begin
  Result := New(ckListBox);
  SetLength(Result^.Properties.Items, Length(AItems));

  for I := 0 to High(AItems) do
    Result^.Properties.Items[I] := AItems[I];
end;

class function TTopazUIElementFactory.NewSlider(AMin, AMax, AValue: Double
  ): PTopazUIElement;
begin
  Result := New(ckSlider);
  Result^.Properties.Min := AMin;
  Result^.Properties.Max := AMax;
  Result^.Properties.Value := AValue;
end;

class function TTopazUIElementFactory.NewProgress(AMin, AMax, AValue: Double
  ): PTopazUIElement;
begin
  Result := New(ckProgress);
  Result^.Properties.Min := AMin;
  Result^.Properties.Max := AMax;
  Result^.Properties.Value := AValue;
end;

class function TTopazUIElementFactory.NewSwitch(AChecked: Boolean
  ): PTopazUIElement;
begin
  Result := New(ckSwitch);
  Result^.Properties.Checked := AChecked;
end;

class function TTopazUIElementFactory.NewImage(AImage: Pointer
  ): PTopazUIElement;
begin
  Result := New(ckImage);
  Result^.Properties.Image := AImage;
end;

class function TTopazUIElementFactory.NewScrollView: PTopazUIElement;
begin
  Result := New(ckScrollView);
end;

class function TTopazUIElementFactory.NewTabView(
  const ATabs: array of UnicodeString): PTopazUIElement;
var
  I: SizeInt;
begin
  Result := New(ckTabView);
  SetLength(Result^.Properties.Items, Length(ATabs));

  for I := 0 to High(ATabs) do
    Result^.Properties.Items[I] := ATabs[I];
end;

class function TTopazUIElementFactory.NewSeparator: PTopazUIElement;
begin
  Result := New(ckSeparator);
end;

class function TTopazUIElementFactory.NewGroupBox(const ATitle: UnicodeString
  ): PTopazUIElement;
begin
  Result := New(ckGroupBox, ATitle);
end;

{ TTopazUIElementCanvas: path building }

procedure AddPathCommand(var ACanvas: TTopazUIElementCanvas; AKind: TTopazUICanvasPathKind;
  AX1, AY1, AX2, AY2, AX3, AY3: Double);
var
  Cmd: TTopazUICanvasPathCommand;
begin
  Cmd.Kind := AKind;
  Cmd.X1 := AX1;
  Cmd.Y1 := AY1;
  Cmd.X2 := AX2;
  Cmd.Y2 := AY2;
  Cmd.X3 := AX3;
  Cmd.Y3 := AY3;
  Insert(Cmd, ACanvas.Path, Length(ACanvas.Path));
end;

procedure TTopazUIElementCanvas.BeginPath;
begin
  Path := nil;
  PathX := 0;
  PathY := 0;
end;

procedure TTopazUIElementCanvas.MoveTo(AX, AY: Double);
begin
  AddPathCommand(Self, cpMove, AX, AY, 0, 0, 0, 0);
  PathX := AX;
  PathY := AY;
end;

procedure TTopazUIElementCanvas.LineTo(AX, AY: Double);
begin
  if Length(Path) = 0 then
    MoveTo(AX, AY)
  else
    AddPathCommand(Self, cpLine, AX, AY, 0, 0, 0, 0);

  PathX := AX;
  PathY := AY;
end;

procedure TTopazUIElementCanvas.QuadTo(ACX, ACY, AX, AY: Double);
begin
  if Length(Path) = 0 then
    MoveTo(ACX, ACY);

  AddPathCommand(Self, cpQuad, ACX, ACY, AX, AY, 0, 0);
  PathX := AX;
  PathY := AY;
end;

procedure TTopazUIElementCanvas.CurveTo(AC1X, AC1Y, AC2X, AC2Y, AX, AY: Double);
begin
  if Length(Path) = 0 then
    MoveTo(AC1X, AC1Y);

  AddPathCommand(Self, cpCubic, AC1X, AC1Y, AC2X, AC2Y, AX, AY);
  PathX := AX;
  PathY := AY;
end;

procedure TTopazUIElementCanvas.ArcTo(ACX, ACY, ARadius, AStartRad, AEndRad: Double);
var
  Sweep, Delta, K, A, SX, SY, EX, EY: Double;
  N, I: Integer;
begin
  Sweep := AEndRad - AStartRad;
  N := Math.Max(1, Ceil(Abs(Sweep) / (Pi / 2)));
  Delta := Sweep / N;
  K := 4 / 3 * Tan(Delta / 4);
  A := AStartRad;
  SX := ACX + ARadius * Cos(A);
  SY := ACY + ARadius * Sin(A);

  if Length(Path) = 0 then
    MoveTo(SX, SY)
  else
    LineTo(SX, SY);

  for I := 1 to N do begin
    EX := ACX + ARadius * Cos(A + Delta);
    EY := ACY + ARadius * Sin(A + Delta);
    CurveTo(
      SX - K * ARadius * Sin(A), SY + K * ARadius * Cos(A),
      EX + K * ARadius * Sin(A + Delta), EY - K * ARadius * Cos(A + Delta),
      EX, EY
    );
    SX := EX;
    SY := EY;
    A += Delta;
  end;
end;

procedure TTopazUIElementCanvas.ClosePath;
begin
  AddPathCommand(Self, cpClose, 0, 0, 0, 0, 0, 0);
end;

function CanvasPathBounds(const ACanvas: TTopazUIElementCanvas): TTopazUIRect;
var
  I: SizeInt;
  MinX, MinY, MaxX, MaxY: Double;

  procedure Add(AX, AY: Double);
  begin
    MinX := Math.Min(MinX, AX);
    MinY := Math.Min(MinY, AY);
    MaxX := Math.Max(MaxX, AX);
    MaxY := Math.Max(MaxY, AY);
  end;

begin
  MinX := MaxDouble;
  MinY := MaxDouble;
  MaxX := -MaxDouble;
  MaxY := -MaxDouble;

  for I := 0 to High(ACanvas.Path) do
    with ACanvas.Path[I] do
      case Kind of
        cpMove, cpLine:
          Add(X1, Y1);
        cpQuad: begin
          Add(X1, Y1);
          Add(X2, Y2);
        end;
        cpCubic: begin
          Add(X1, Y1);
          Add(X2, Y2);
          Add(X3, Y3);
        end;
      end;

  if MinX > MaxX then
    Result := TTopazUIRect.Bounds(0, 0, 0, 0)
  else
    Result := TTopazUIRect.Bounds(MinX, MinY, MaxX - MinX, MaxY - MinY);
end;

{ TTopazUIWindow: element tree }

procedure TTopazUIWindow.InitElements(ASelf: PTopazUIWindow);
begin
  Elements := nil;
  FocusedElement := nil;
  HoverElement := nil;
  PressedElement := nil;
  ContextMenu := nil;
  MainMenu.Init(ASelf);
end;

procedure TTopazUIWindow.DoneElements;
var
  i: SizeInt;
  Old: TTopazUIElements;
begin
  Old := Elements;
  Elements := nil;
  FocusedElement := nil;
  HoverElement := nil;
  PressedElement := nil;
  SetContextMenu(nil);

  for i := 0 to High(Old) do begin
    Old[i]^.Done;
    Dispose(Old[i]);
  end;

  MainMenu.Done;
end;

procedure TTopazUIWindow.AddElement(AElement: PTopazUIElement);
begin
  if not Assigned(AElement) then
    exit;

  AElement^.ParentType := eptWindow;
  AElement^.ParentWindow := @Self;
  Insert(AElement, Elements, Length(Elements));
  AElement^.Attach(@Self);
  PlatformElementsChanged(@Self);
  LayoutElements;
end;

procedure TTopazUIWindow.RemoveElement(AElement: PTopazUIElement; AFree: Boolean);
var
  i: SizeInt;
begin
  for i := 0 to High(Elements) do
    if Elements[i] = AElement then begin
      AElement^.Detach;
      Delete(Elements, i, 1);
      AElement^.ParentType := eptNone;

      if AFree then begin
        AElement^.Done;
        Dispose(AElement);
      end;

      LayoutElements;
      exit;
    end;
end;

procedure TTopazUIWindow.LayoutElements;
var
  Root: TTopazUIElement;
  Client: TTopazUIRect;
  i: SizeInt;
begin
  if not Base.Initialized then
    exit;

  Client := WindowClientRect(@Self);

  Root.Init(ckContainer);
  Root.Children := Elements;
  Root.Base.Box.Width := Round(Client.Width);
  Root.Base.Box.Height := Round(Client.Height);
  Root.Properties.Style.Display := udBlock;
  ClearLayoutMeasurements(@Root);
  LayoutNode(@Root, Client.Width, Client.Height, False);

  for i := 0 to High(Elements) do
    SyncNativeTree(Elements[i]);

  Root.Children := nil;
  InvalidateElements;
end;

procedure TTopazUIWindow.InvalidateElements;
begin
  InvalidateWindowRect(@Self, WindowClientRect(@Self));
end;

function TTopazUIWindow.HitTestElements(AX, AY: Double): PTopazUIElement;
var
  Client: TTopazUIRect;
  i: SizeInt;
  Root: TTopazUIElement;
  Kids: TTopazUIElements;
begin
  Result := nil;
  Client := WindowClientRect(@Self);
  Root.Init(ckContainer);
  Root.Children := Elements;
  Root.Base.Box.Width := Round(Client.Width);
  Root.Base.Box.Height := Round(Client.Height);
  Kids := SortedChildren(@Root);

  for i := High(Kids) downto 0 do begin
    Result := Kids[i]^.HitTest(AX - Client.Left - Kids[i]^.Base.Box.Left,
      AY - Client.Top - Kids[i]^.Base.Box.Top);
    if Assigned(Result) then
      break;
  end;

  Root.Children := nil;
end;

procedure TTopazUIWindow.FocusElement(AElement: PTopazUIElement);
var
  Ev: TTopazUIEvent;
  Old: PTopazUIElement;
begin
  if AElement = FocusedElement then
    exit;

  Old := FocusedElement;
  FocusedElement := AElement;

  if Assigned(Old) then begin
    Old^.Properties.Focused := False;
    Ev := TTopazUIEvent.Create(uieBlur, Old);
    Old^.Dispatch(@Ev);
    Old^.Invalidate;
  end;

  if Assigned(AElement) then begin
    AElement^.Properties.Focused := True;
    if AElement^.Properties.Kind = ekNative then
      NativeFocus(AElement);
    Ev := TTopazUIEvent.Create(uieFocus, AElement);
    AElement^.Dispatch(@Ev);
    AElement^.Invalidate;
  end;
end;

procedure TTopazUIWindow.FocusNext(AReverse: Boolean);
var
  List: TTopazUIElements = nil;
  i, Cur: SizeInt;

  procedure Collect(E: PTopazUIElement);
  var
    k: SizeInt;
  begin
    if not E^.Properties.Visible or (E^.Properties.Style.Display = udNone) or
      not E^.Properties.Enabled then
        exit;

    if E^.Properties.Focusable then
      Insert(E, List, Length(List));

    for k := 0 to High(E^.Children) do
      Collect(E^.Children[k]);
  end;

begin
  for i := 0 to High(Elements) do
    Collect(Elements[i]);

  if Length(List) = 0 then
    exit;

  Cur := -1;
  for i := 0 to High(List) do
    if List[i] = FocusedElement then
      Cur := i;

  if AReverse then
    Cur := (Cur - 1 + Length(List)) mod Length(List)
  else
    Cur := (Cur + 1) mod Length(List);

  FocusElement(List[Cur]);
end;

procedure TTopazUIWindow.SetContextMenu(AMenu: PTopazUIContextMenu);
var
  OldMenu: PTopazUIContextMenu;
begin
  if ContextMenu = AMenu then
    exit;

  OldMenu := ContextMenu;
  ContextMenu := AMenu;

  if Assigned(ContextMenu) then
    ContextMenu^.AddReference;

  if Assigned(OldMenu) then
    OldMenu^.ReleaseReference;
end;

function ScrollableAncestor(E: PTopazUIElement): PTopazUIElement;
begin
  Result := E;

  while Assigned(Result) do begin
    if (Result^.Properties.Style.Overflow = ovScroll) or
      (Result^.Properties.Control = ckListBox) then
        exit;

    if Result^.ParentType = eptElement then
      Result := Result^.ParentElement
    else
      Result := nil;
  end;
end;

procedure DefaultClick(AElement: PTopazUIElement; AEvent: PTopazUIEvent);
var
  O: TPointF;
  LX, LY, Cur, Track: Double;
  Idx, I: SizeInt;
  Ev: TTopazUIEvent;
begin
  O := AElement^.AbsoluteOrigin;
  LX := AEvent^.LocalPosition.X - O.X;
  LY := AEvent^.LocalPosition.Y - O.Y;

  with AElement^.Properties do
    case Control of
      ckSwitch: begin
        Checked := not Checked;
        Ev := TTopazUIEvent.Create(uieChange, AElement);
        AElement^.Dispatch(@Ev);
        AElement^.Invalidate;
      end;

      ckListBox: begin
        Idx := Trunc((LY - 2 + ScrollY) / LISTBOX_ROW_HEIGHT);
        if (Idx >= 0) and (Idx <= High(Items)) and (Idx <> SelectedIndex) then begin
          SelectedIndex := Idx;
          Ev := TTopazUIEvent.Create(uieSelect, AElement);
          AElement^.Dispatch(@Ev);
          Ev := TTopazUIEvent.Create(uieChange, AElement);
          AElement^.Dispatch(@Ev);
          AElement^.Invalidate;
        end;
      end;

      ckTabView:
        if LY < TABVIEW_HEADER_HEIGHT then begin
          Cur := InsetLeft(AElement);
          for I := 0 to High(Items) do begin
            Track := TopazUIMeasureText(MakeTextBlock(Items[I], 0, tpCenter, tpCenter), 0).X + 24;
            if (LX >= Cur) and (LX < Cur + Track) then begin
              if SelectedIndex <> I then begin
                SelectedIndex := I;
                Ev := TTopazUIEvent.Create(uieSelect, AElement);
                AElement^.Dispatch(@Ev);
                if Assigned(AElement^.Window) then
                  AElement^.Window^.LayoutElements;
              end;
              break;
            end;
            Cur += Track;
          end;
        end;
    end;
end;

function TTopazUIWindow.RouteEvent(AEvent: PTopazUIEvent): Boolean;
var
  Hit, Old, Scroll: PTopazUIElement;
  Ev: TTopazUIEvent;
  Menu: PTopazUIContextMenu;
  Cur: PTopazUIElement;
  MaxScroll: Double;
begin
  Result := False;
  Hit := HitTestElements(AEvent^.LocalPosition.X, AEvent^.LocalPosition.Y);

  case AEvent^.&Type of
    uieMouseMove: begin
      if Hit <> HoverElement then begin
        Old := HoverElement;
        HoverElement := Hit;

        if Assigned(Old) then begin
          Old^.Properties.Hovered := False;
          Ev := TTopazUIEvent.Create(uieMouseLeave, Old);
          Ev.LocalPosition := AEvent^.LocalPosition;
          Old^.Dispatch(@Ev);
          Old^.Invalidate;
        end;

        if Assigned(Hit) then begin
          Hit^.Properties.Hovered := True;
          Ev := TTopazUIEvent.Create(uieMouseEnter, Hit);
          Ev.LocalPosition := AEvent^.LocalPosition;
          Hit^.Dispatch(@Ev);
          Hit^.Invalidate;
        end;
      end;

      if Assigned(Hit) then
        Result := Hit^.Dispatch(AEvent);
    end;

    uieMouseDown:
      if Assigned(Hit) then begin
        PressedElement := Hit;
        Hit^.Properties.Pressed := True;

        if Hit^.Properties.Focusable and Hit^.Properties.Enabled then
          FocusElement(Hit);

        Result := Hit^.Dispatch(AEvent);

        if AEvent^.MouseClicks = 2 then begin
          Ev := AEvent^;
          Ev.&Type := uieDblClick;
          Hit^.Dispatch(@Ev);
        end;

        Hit^.Invalidate;
      end else
        FocusElement(nil);

    uieMouseUp: begin
      Old := PressedElement;
      PressedElement := nil;

      if Assigned(Old) then begin
        Old^.Properties.Pressed := False;
        Old^.Invalidate;
      end;

      if Assigned(Hit) then begin
        Result := Hit^.Dispatch(AEvent);

        if (Hit = Old) and (AEvent^.MouseButtons and 1 <> 0) then begin
          Ev := AEvent^;
          Ev.&Type := uieClick;
          if not Hit^.Dispatch(@Ev) then
            DefaultClick(Hit, @Ev);
          Result := True;
        end;
      end;
    end;

    uieMouseWheel:
      if Assigned(Hit) then begin
        Result := Hit^.Dispatch(AEvent);

        if not Result then begin
          Scroll := ScrollableAncestor(Hit);

          if Assigned(Scroll) then begin
            if Scroll^.Properties.Control = ckListBox then
              MaxScroll := Length(Scroll^.Properties.Items) * LISTBOX_ROW_HEIGHT + 4 - Scroll^.Base.Box.Height
            else
              MaxScroll := Scroll^.Properties.ContentHeight - Scroll^.Base.Box.Height;

            Scroll^.Properties.ScrollY := Math.Max(0, Math.Min(Math.Max(0, MaxScroll),
              Scroll^.Properties.ScrollY - AEvent^.ScrollingDeltaY));
            Scroll^.Properties.ScrollX := Math.Max(0, Math.Min(
              Math.Max(0, Scroll^.Properties.ContentWidth - Scroll^.Base.Box.Width),
              Scroll^.Properties.ScrollX - AEvent^.ScrollingDeltaX));

            Ev := TTopazUIEvent.Create(uieScroll, Scroll);
            Scroll^.Dispatch(@Ev);
            Scroll^.Invalidate;
            Result := True;
          end;
        end;
      end;

    uieContextMenu: begin
      if Assigned(Hit) then
        Result := Hit^.Dispatch(AEvent);

      if not Result then begin
        Menu := ContextMenu;
        Cur := Hit;

        while Assigned(Cur) do begin
          if Assigned(Cur^.Properties.ContextMenu) then begin
            Menu := PTopazUIContextMenu(Cur^.Properties.ContextMenu);
            break;
          end;

          if Cur^.ParentType = eptElement then
            Cur := Cur^.ParentElement
          else
            Cur := nil;
        end;

        if Assigned(Menu) then begin
          Menu^.Show(Base.Handle, AEvent^.LocalPosition.X, AEvent^.LocalPosition.Y);
          Result := True;
        end;
      end;
    end;

    uieKeyDown, uieKeyUp, uieChar:
      if Assigned(FocusedElement) then begin
        Result := FocusedElement^.Dispatch(AEvent);

        if not Result and (AEvent^.&Type = uieKeyDown) and (AEvent^.Text = #9) then begin
          FocusNext(AEvent^.ShiftKey);
          Result := True;
        end;
      end else if (AEvent^.&Type = uieKeyDown) and (AEvent^.Text = #9) then begin
        FocusNext(AEvent^.ShiftKey);
        Result := True;
      end;
  end;
end;

procedure DetachAllElements(AWindow: PTopazUIWindow);
var
  i: SizeInt;
begin
  for i := 0 to High(AWindow^.Elements) do
    AWindow^.Elements[i]^.Detach;
end;

procedure AttachAllElements(AWindow: PTopazUIWindow);
var
  i: SizeInt;
begin
  for i := 0 to High(AWindow^.Elements) do
    AWindow^.Elements[i]^.Attach(AWindow);

  AWindow^.LayoutElements;
end;
