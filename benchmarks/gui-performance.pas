program GUIPerformance;

{$mode objfpc}{$H+}

uses
  Windows, SysUtils, Math, Types, Topaz.UI;

const
  ElementCount = 1200;
  Iterations = 100;

type
  PScrollbarEnumeration = ^TScrollbarEnumeration;
  TScrollbarEnumeration = record
    Callback: ENUMWINDOWSPROC;
    Data: LPARAM;
  end;
  PScrollbarSnapshot = ^TScrollbarSnapshot;
  TScrollbarSnapshot = record
    Capturing: Boolean;
    Handles: array of HWND;
    Bounds: array of TRect;
  end;

var
  App: PTopazUIApplication;
  W: PTopazUIWindow;
  Root, E, Hit: PTopazUIElement;
  I, J: SizeInt;
  Started, Frequency, Finished: Int64;
  PaintCount: SizeInt = 0;
  LastDamage: TTopazUIRect;
  DamageCount: SizeInt = 0;
  OverlayPositionCount: Integer = 0;
  ReentrantPaintWindow: HWND = 0;
  ReentrantPaintRequests: Integer = 0;

function BenchmarkSetWindowSubclass(AHandle: HWND; AProc: Pointer;
  AID, AReference: PtrUInt): BOOL; stdcall; external 'comctl32.dll' name 'SetWindowSubclass';
function BenchmarkDefSubclassProc(AHandle: HWND; AMessage: UINT;
  AWParam: WPARAM; ALParam: LPARAM): LRESULT; stdcall;
  external 'comctl32.dll' name 'DefSubclassProc';
function BenchmarkDwmFlush: HRESULT; stdcall; external 'dwmapi.dll' name 'DwmFlush';

function EnumerateScrollbarChildren(AHandle: HWND; AData: LPARAM): BOOL; stdcall;
var
  Enumeration: PScrollbarEnumeration;
begin
  Enumeration := PScrollbarEnumeration(AData);
  Result := Enumeration^.Callback(AHandle, Enumeration^.Data);
  if Result then EnumChildWindows(AHandle, Enumeration^.Callback, Enumeration^.Data);
end;

function EnumScrollbarWindows(AThread: DWORD; ACallback: ENUMWINDOWSPROC; AData: LPARAM): BOOL;
var
  Enumeration: TScrollbarEnumeration;
begin
  Enumeration.Callback := ACallback;
  Enumeration.Data := AData;
  Result := EnumThreadWindows(AThread, @EnumerateScrollbarChildren, LPARAM(@Enumeration));
end;

function ObserveOverlay(AHandle: HWND; AMessage: UINT; AWParam: WPARAM;
  ALParam: LPARAM; AID, AReference: PtrUInt): LRESULT; stdcall;
begin
  if AMessage = WM_WINDOWPOSCHANGED then Inc(OverlayPositionCount);
  Result := BenchmarkDefSubclassProc(AHandle, AMessage, AWParam, ALParam);
end;

function RequestParentPaint(AHandle: HWND; AMessage: UINT; AWParam: WPARAM;
  ALParam: LPARAM; AID, AReference: PtrUInt): LRESULT; stdcall;
begin
  if (AMessage = WM_WINDOWPOSCHANGED) and (ReentrantPaintRequests > 0) then begin
    Dec(ReentrantPaintRequests);
    SendMessageW(ReentrantPaintWindow, WM_PAINT, 0, 0);
  end;
  Result := BenchmarkDefSubclassProc(AHandle, AMessage, AWParam, ALParam);
end;

function ObserveScrollbarOverlays(AHandle: HWND; AData: LPARAM): BOOL; stdcall;
var
  Name: array[0..63] of WideChar;
begin
  Result := True;
  if (GetClassNameW(AHandle, Name, Length(Name)) > 0) and
    (UnicodeString(Name) = 'TopazUIOverlayScrollbar') then
    if not BenchmarkSetWindowSubclass(AHandle, @ObserveOverlay, 99, 0) then RaiseLastOSError;
end;

function HideScrollbarOverlays(AHandle: HWND; AData: LPARAM): BOOL; stdcall;
var
  Name: array[0..63] of WideChar;
begin
  Result := True;
  if (GetClassNameW(AHandle, Name, Length(Name)) > 0) and
    (UnicodeString(Name) = 'TopazUIOverlayScrollbar') then ShowWindow(AHandle, SW_HIDE);
end;

procedure Check(ACondition: Boolean; const AMessage: string);
begin
  if not ACondition then
    raise Exception.Create(AMessage);
end;

function CheckScrollbarPosition(AHandle: HWND; AData: LPARAM): BOOL; stdcall;
var
  Snapshot: PScrollbarSnapshot;
  Name: array[0..63] of WideChar;
  Bounds: TRect;
  I: SizeInt;
begin
  Result := True;
  if (GetClassNameW(AHandle, Name, Length(Name)) = 0) or
    (UnicodeString(Name) <> 'TopazUIOverlayScrollbar') then exit;
  Snapshot := PScrollbarSnapshot(AData);
  Check(GetWindowRect(AHandle, Bounds), 'Scrollbar screen bounds');
  Check(ScreenToClient(GetParent(AHandle), Bounds.TopLeft) and
    ScreenToClient(GetParent(AHandle), Bounds.BottomRight), 'Scrollbar parent-client bounds');
  if Snapshot^.Capturing then begin
    I := Length(Snapshot^.Handles);
    SetLength(Snapshot^.Handles, I + 1);
    SetLength(Snapshot^.Bounds, I + 1);
    Snapshot^.Handles[I] := AHandle;
    Snapshot^.Bounds[I] := Bounds;
  end else begin
    I := 0;
    while (I < Length(Snapshot^.Handles)) and (Snapshot^.Handles[I] <> AHandle) do Inc(I);
    Check(I < Length(Snapshot^.Handles), 'Existing scrollbar surface must be retained');
    Check(EqualRect(Snapshot^.Bounds[I], Bounds), 'Scrollbar must stay aligned when its window moves');
  end;
end;

procedure StartTiming;
begin
  QueryPerformanceCounter(Started);
end;

procedure Report(const AName: string);
begin
  QueryPerformanceCounter(Finished);
  WriteLn(AName, ': ', ((Finished - Started) * 1000 / Frequency):0:3, ' ms');
end;

function Painted(AEvent: PTopazUIEvent; AData: Pointer): Boolean;
begin
  Inc(PaintCount);
  Result := False;
end;

function RecordDamage(AEvent: PTopazUIEvent; AData: Pointer): Boolean;
begin
  LastDamage := AEvent^.DirtyRect;
  Inc(DamageCount);
  Result := False;
end;

function PaintOtherWindow(AEvent: PTopazUIEvent; AData: Pointer): Boolean;
begin
  Check(UpdateWindow(PTopazUIWindow(AData)^.Base.Handle), 'Nested window paint');
  Result := False;
end;

function DrawShapes(AEvent: PTopazUIEvent; AData: Pointer): Boolean;
var
  Element: PTopazUIElement;
  Brush: TTopazUIElementShapeBrush;
  K: Integer;
begin
  Element := PTopazUIElement(AEvent^.Target);
  for K := 0 to 79 do begin
    Brush.SetSolid(TTopazUIColor($203040FF + K * $10000));
    Element^.Canvas.FillRect(TTopazUIRect.Bounds(K, 0, 1, 2), Brush);
  end;
  Result := False;
end;

procedure TestTextMeasurements;
var
  Block: TTopazUIElementTextBlock;
  Part: TTopazUIElementText;
  Wide, Narrow, Repeated, Unwrapped: TPointF;
  K: Integer;
begin
  Block.Init;
  Part.Init;
  Part.Content := 'Measured text wrapping across multiple lines';
  Part.Wrap := twStable;
  Block.AddText(Part);
  Wide := TopazUIMeasureText(Block, 300);
  Narrow := TopazUIMeasureText(Block, 40);
  Check(Narrow.Y > Wide.Y, 'Wrapping must honor changed constraints');
  for K := 0 to 5999 do begin
    Block.Parts[0].Content := UnicodeString('Cache eviction ' + IntToStr(K));
    TopazUIMeasureText(Block, 80);
  end;
  Block.Parts[0].Content := Part.Content;
  Repeated := TopazUIMeasureText(Block, 40);
  Check((Repeated.X = Narrow.X) and (Repeated.Y = Narrow.Y),
    'Text cache collisions/evictions must preserve measurement');
  Repeated := TopazUIMeasureText(Block, 300);
  Check((Repeated.X = Wide.X) and (Repeated.Y = Wide.Y),
    'Text cache width reuse must preserve measurement');
  Block.Parts[0].Wrap := twNone;
  Unwrapped := TopazUIMeasureText(Block, 40);
  Check(Unwrapped.Y < Narrow.Y, 'Text wrapping cache key');
  Block.Parts[0].Font.Size := 30;
  Repeated := TopazUIMeasureText(Block, 40);
  Check(Repeated.Y > Unwrapped.Y, 'Text font size cache key');
end;

procedure TestHitTesting;
begin
  Root := TTopazUIElementFactory.NewContainer;
  try
    Root^.Base.Box.Width := 100;
    Root^.Base.Box.Height := 100;
    for I := 0 to ElementCount - 1 do begin
      E := TTopazUIElementFactory.NewLabel(UnicodeString('Hit ' + IntToStr(I)));
      E^.Base.Box.Width := 100;
      E^.Base.Box.Height := 100;
      E^.Properties.Style.ZIndex := ElementCount - I;
      Root^.AddChild(E);
    end;
    StartTiming;
    for J := 1 to Iterations do
      Check(Root^.HitTest(10, 10) = Root^.Children[0], 'Z-order hit test');
    Report('Reverse z-order hit testing');
    for I := 0 to High(Root^.Children) do
      Root^.Children[I]^.Properties.Style.ZIndex := 0;
    Check(Root^.HitTest(10, 10) = Root^.Children[High(Root^.Children)],
      'Equal z-order must preserve insertion order');
    Root^.Properties.Control := ckTabView;
    Root^.Properties.SelectedIndex := 7;
    Check(Root^.HitTest(10, 10) = Root^.Children[7], 'Selected tab hit test');
    Root^.Children[7]^.Properties.Visible := False;
    Check(Root^.HitTest(10, 10) = Root, 'Hidden tab hit test');
  finally
    Root^.Done;
    Dispose(Root);
  end;
end;

procedure TestWindow;
var
  Heights: array of Int64;
  Origins: array of TPointF;
  Native: PTopazUIElement;
  Bounds: TRect;
  Origin: TPoint;
  OldHeight: Int64;
begin
  W := App^.CreateWindow;
  W^.BeginUpdate;
  Root := TTopazUIElementFactory.NewContainer;
  Root^.Properties.Style.Width := TTopazUILength.Percent(100);
  Root^.Properties.Style.Height := TTopazUILength.Percent(100);
  for I := 0 to ElementCount - 1 do begin
    E := TTopazUIElementFactory.NewLabel(UnicodeString('Component ' + IntToStr(I)));
    E^.Properties.Text.Parts[0].Font.Size := 11;
    E^.Properties.Text.Parts[0].Wrap := twNone;
    E^.Properties.Style.Width := TTopazUILength.Px(95);
    Root^.AddChild(E);
  end;
  Native := TTopazUIElementFactory.NewButton('Native layout');
  Native^.Properties.Style.Position := upAbsolute;
  Native^.Properties.Style.Left := TTopazUILength.Px(10);
  Native^.Properties.Style.Top := TTopazUILength.Px(10);
  Root^.AddChild(Native);
  W^.AddElement(Root);
  W^.EndUpdate;
  W^.Show;

  StartTiming;
  for J := 1 to Iterations do
    W^.LayoutElements;
  Report('Full layout');
  StartTiming;
  for J := 1 to Iterations do
    Check(SetWindowPos(W^.Base.Handle, 0, 0, 0, 800 + J mod 2, 650,
      SWP_NOMOVE or SWP_NOZORDER or SWP_NOACTIVATE), 'Resize window');
  Report('Resize layout');
  SetLength(Heights, Length(Root^.Children));
  SetLength(Origins, Length(Root^.Children));
  for I := 0 to High(Root^.Children) do begin
    Heights[I] := Root^.Children[I]^.Base.Box.Height;
    Origins[I] := Root^.Children[I]^.AbsoluteOrigin;
  end;
  W^.LayoutElements;
  for I := 0 to High(Root^.Children) do begin
    E := Root^.Children[I];
    Check(Heights[I] = E^.Base.Box.Height, 'Resize/full layout height mismatch');
    Check((Origins[I].X = E^.AbsoluteOrigin.X) and
      (Origins[I].Y = E^.AbsoluteOrigin.Y), 'Resize/full layout origin mismatch');
  end;
  Check(GetWindowRect(Native^.Base.Handle, Bounds), 'Native bounds');
  Origin := Bounds.TopLeft;
  Check(ScreenToClient(W^.Base.Handle, Origin), 'Native origin');
  Check((Origin.X = Round(Native^.AbsoluteOrigin.X * W^.PPI / 96)) and
    (Origin.Y = Round(Native^.AbsoluteOrigin.Y * W^.PPI / 96)), 'Native layout origin');

  OldHeight := Root^.Children[0]^.Base.Box.Height;
  Root^.Children[0]^.Properties.Text.Parts[0].Font.Size := 30;
  W^.LayoutElements;
  W^.LayoutElements(True);
  Check(Root^.Children[0]^.Base.Box.Height > OldHeight, 'Font change invalidation');

  W^.BeginUpdate;
  for I := 0 to ElementCount - 1 do begin
    E := Root^.Children[I];
    E^.Properties.Style.Position := upAbsolute;
    E^.Properties.Style.Left := TTopazUILength.Px((I mod 8) * 95);
    E^.Properties.Style.Top := TTopazUILength.Px((I div 8) * 16);
    E^.Properties.Style.Height := TTopazUILength.Px(16);
    E^.Properties.Text.Parts[0].Font.Size := 11;
  end;
  W^.EndUpdate;
  E := Root^.Children[0];
  E^.Base.Handlers.SetHandler('beforepaint', @Painted);
  E^.Base.Handlers.SetHandler('paint', @Painted);
  E^.Base.Handlers.SetHandler('afterpaint', @Painted);
  App^.UpdateEvents;
  PaintCount := 0;
  StartTiming;
  for J := 1 to 30 do begin
    W^.InvalidateElements;
    Check(UpdateWindow(W^.Base.Handle), 'Draw window');
  end;
  Report('30 frames (visible labels, offscreen siblings, native control)');
  Check(PaintCount = 90, 'Custom paint hooks must fire once per frame');
  Hit := W^.HitTestElements(E^.AbsoluteOrigin.X + 1, E^.AbsoluteOrigin.Y + 1);
  Check(Hit = E, 'Window hit test');
  E^.Base.Handlers.SetHandler('paint', @DrawShapes);
  E^.Properties.Text.Selection.Select(0, 4);
  E^.Properties.Text.Parts[0].Outline.Size := 1;
  W^.InvalidateElements;
  Check(UpdateWindow(W^.Base.Handle), 'Rich text and brush cache eviction frame');
  E^.Properties.Text.Selection.Positions := nil;
  E^.Properties.Text.Parts[0].Outline.Size := 0;
  E^.Properties.Text.Parts[0].Color := $008000FF;
  W^.InvalidateElements;
  Check(UpdateWindow(W^.Base.Handle), 'Plain text after rich cached layout frame');
  App^.RemoveWindow(W);
end;

function SetLegacyComposition(AHandle: HWND; AData: LPARAM): BOOL; stdcall;
var
  Style: LONG_PTR;
  Name: array[0..63] of WideChar;
begin
  Style := GetWindowLongPtrW(AHandle, GWL_EXSTYLE);
  if AData = 0 then Style := Style and not WS_EX_COMPOSITED
  else if (GetAncestor(AHandle, GA_ROOT) = AHandle) or
    ((GetClassNameW(AHandle, Name, Length(Name)) > 0) and (UnicodeString(Name) = 'BUTTON')) then
    Style := Style or WS_EX_COMPOSITED;
  SetWindowLongPtrW(AHandle, GWL_EXSTYLE, Style);
  Result := True;
end;

function CheckDirectCompositionStyles(AHandle: HWND; AData: LPARAM): BOOL; stdcall;
begin
  Check((GetWindowLongPtrW(AHandle, GWL_EXSTYLE) and (WS_EX_COMPOSITED or WS_EX_LAYERED)) = 0,
    'DirectComposition windows must not use legacy compositing or layered-window presentation');
  Result := True;
end;

procedure TestWindowPresentation;
const
  EffectNames: array[0..2] of string = ('opaque', 'blur', 'backdrop-dark');
var
  Window: PTopazUIWindow;
  Container, Control: PTopazUIElement;
  Mode, Effect, K: Integer;
  ResizeTicks, DrawTicks, T0, T1, T2: Int64;
  FrameTicks, LegacyFrameTicks, LegacyResizeTicks: Int64;
begin
  Window := App^.CreateWindow;
  try
    Container := TTopazUIElementFactory.NewContainer;
    Container^.Properties.Style.Width := TTopazUILength.Percent(100);
    Container^.Properties.Style.Display := udFlex;
    Container^.Properties.Style.FlexDirection := fdColumn;
    for K := 0 to 11 do begin
      if K mod 3 = 0 then Control := TTopazUIElementFactory.NewTextbox('Native edit')
      else Control := TTopazUIElementFactory.NewButton('Native button');
      Control^.Properties.Style.Width := TTopazUILength.Percent(100);
      Control^.Properties.Style.Height := TTopazUILength.Px(28);
      Container^.AddChild(Control);
    end;
    Window^.AddElement(Container);
    Window^.Show;
    CheckDirectCompositionStyles(Window^.Base.Handle, 0);
    EnumChildWindows(Window^.Base.Handle, @CheckDirectCompositionStyles, 0);
    Check(BenchmarkSetWindowSubclass(Control^.Base.Handle, @RequestParentPaint, 100, 0),
      'Observe synchronous painting during native layout');
    ReentrantPaintWindow := Window^.Base.Handle;
    Window^.Base.Handlers.SetHandler('paint', @Painted);
    SendMessageW(Window^.Base.Handle, WM_ENTERSIZEMOVE, 0, 0);
    Check(SetWindowPos(Window^.Base.Handle, 0, 0, 0, 640, 520,
      SWP_NOMOVE or SWP_NOZORDER or SWP_NOACTIVATE), 'Queue resize layout');
    PaintCount := 0;
    ReentrantPaintRequests := 1;
    Check(UpdateWindow(Window^.Base.Handle), 'Flush resize with nested paint request');
    Check(ReentrantPaintRequests = 0, 'Native layout must request a nested parent paint');
    Check(PaintCount = 1, 'Native layout must not recursively render the same window');
    SendMessageW(Window^.Base.Handle, WM_EXITSIZEMOVE, 0, 0);
    ReentrantPaintWindow := 0;
    for Effect := 0 to 2 do begin
      case Effect of
        0: Window^.Effects := [];
        1: Window^.Effects := [weBlur];
        2: Window^.Effects := [weBackdrop, weDark];
      end;
      if Effect = 0 then Window^.Color := $FFFFFFFF
      else Window^.Color := $FFFFFF00;
      Window^.Update([wupEffects, wupColor]);
      Check(not (weNoAnimations in Window^.Effects), 'Presentation benchmarks must keep animations enabled');
      for Mode := 1 downto 0 do begin
        SetLegacyComposition(Window^.Base.Handle, Mode);
        EnumChildWindows(Window^.Base.Handle, @SetLegacyComposition, Mode);
        if Mode = 0 then begin
          CheckDirectCompositionStyles(Window^.Base.Handle, 0);
          EnumChildWindows(Window^.Base.Handle, @CheckDirectCompositionStyles, 0);
        end;
        Check(RedrawWindow(Window^.Base.Handle, nil, 0,
          RDW_INVALIDATE or RDW_ERASE or RDW_ALLCHILDREN or RDW_UPDATENOW), 'Warm up window presentation');
        StartTiming;
        for K := 1 to 30 do begin
          Window^.InvalidateElements;
          Check(UpdateWindow(Window^.Base.Handle), 'Present mixed native/drawn frame');
        end;
        Report('30 mixed-control frames, ' + EffectNames[Effect] + ', legacy compositing=' + IntToStr(Mode));
        FrameTicks := Finished - Started;
        ResizeTicks := 0;
        DrawTicks := 0;
        SendMessageW(Window^.Base.Handle, WM_ENTERSIZEMOVE, 0, 0);
        try
          StartTiming;
          for K := 1 to 30 do begin
            QueryPerformanceCounter(T0);
            Check(SetWindowPos(Window^.Base.Handle, 0, 0, 0, 600 + K mod 2 * 20,
              500 + K mod 2 * 20, SWP_NOMOVE or SWP_NOZORDER or SWP_NOACTIVATE), 'Resize mixed-control window');
            QueryPerformanceCounter(T1);
            Check(RedrawWindow(Window^.Base.Handle, nil, 0,
              RDW_INVALIDATE or RDW_ALLCHILDREN or RDW_UPDATENOW), 'Present resized native/drawn frame');
            QueryPerformanceCounter(T2);
            Inc(ResizeTicks, T1 - T0);
            Inc(DrawTicks, T2 - T1);
          end;
          Report('30 mixed-control resizes, ' + EffectNames[Effect] + ', legacy compositing=' + IntToStr(Mode));
          if Mode = 1 then begin
            LegacyFrameTicks := FrameTicks;
            LegacyResizeTicks := Finished - Started;
          end else begin
            Check(FrameTicks <= LegacyFrameTicks * 2 + Frequency div 20,
              'DirectComposition painting must not regress against legacy subtree buffering');
            Check(Finished - Started <= LegacyResizeTicks * 2 + Frequency div 20,
              'DirectComposition resize must not regress against legacy subtree buffering');
          end;
        finally
          SendMessageW(Window^.Base.Handle, WM_EXITSIZEMOVE, 0, 0);
        end;
        WriteLn('  window position: ', (ResizeTicks * 1000 / Frequency):0:3,
          ' ms; layout/paint: ', (DrawTicks * 1000 / Frequency):0:3, ' ms');
      end;
    end;
  finally
    App^.RemoveWindow(Window);
  end;
end;

procedure TestNestedLayouts;
type
  TGeometry = record
    Element: PTopazUIElement;
    Box: TTopazUIBox;
    ContentWidth, ContentHeight, ScrollX, ScrollY: Double;
  end;
var
  Geometry: array of TGeometry;
  Container, Grid, Tabs, Page, Relative: PTopazUIElement;
  K, N: SizeInt;

  procedure Capture(AElement: PTopazUIElement);
  var
    Index, C: SizeInt;
  begin
    Index := Length(Geometry);
    SetLength(Geometry, Index + 1);
    Geometry[Index].Element := AElement;
    Geometry[Index].Box := AElement^.Base.Box;
    Geometry[Index].ContentWidth := AElement^.Properties.ContentWidth;
    Geometry[Index].ContentHeight := AElement^.Properties.ContentHeight;
    Geometry[Index].ScrollX := AElement^.Properties.ScrollX;
    Geometry[Index].ScrollY := AElement^.Properties.ScrollY;
    for C := 0 to High(AElement^.Children) do Capture(AElement^.Children[C]);
  end;

begin
  W := App^.CreateWindow;
  W^.BeginUpdate;
  Root := TTopazUIElementFactory.NewContainer;
  Root^.Properties.Style.Width := TTopazUILength.Percent(100);
  Root^.Properties.Style.Height := TTopazUILength.Percent(100);
  Root^.Properties.Style.Display := udFlex;
  Root^.Properties.Style.FlexDirection := fdColumn;
  Container := TTopazUIElementFactory.NewContainer;
  Container^.Properties.Style.Height := TTopazUILength.Px(80);
  Container^.Properties.Style.Display := udFlex;
  Container^.Properties.Style.FlexDirection := fdRow;
  Container^.Properties.Style.FlexWrap := fwWrap;
  for K := 0 to 19 do begin
    E := TTopazUIElementFactory.NewButton(UnicodeString('Flex ' + IntToStr(K)));
    E^.Properties.Style.FlexGrow := 1;
    E^.Properties.Style.MinWidth := TTopazUILength.Px(60);
    Container^.AddChild(E);
  end;
  Root^.AddChild(Container);
  Tabs := TTopazUIElementFactory.NewTabView(['First', 'Second']);
  Tabs^.Properties.Style.FlexGrow := 1;
  Tabs^.Properties.Style.FlexBasis := TTopazUILength.Px(0);
  for N := 0 to 1 do begin
    Page := TTopazUIElementFactory.NewScrollView;
    Page^.Properties.Style.Width := TTopazUILength.Percent(100);
    Page^.Properties.Style.Height := TTopazUILength.Percent(100);
    Grid := TTopazUIElementFactory.NewContainer;
    Grid^.Properties.Style.Display := udGrid;
    Grid^.Properties.Style.Width := TTopazUILength.Percent(100);
    SetLength(Grid^.Properties.Style.GridColumns, 3);
    Grid^.Properties.Style.GridColumns[0] := TTopazUILength.Px(90);
    Grid^.Properties.Style.GridColumns[1] := TTopazUILength.Fr(1);
    Grid^.Properties.Style.GridColumns[2] := TTopazUILength.Fr(2);
    Grid^.Properties.Style.ColumnGap := 4;
    Grid^.Properties.Style.RowGap := 3;
    for K := 0 to 79 do begin
      if K mod 3 = 0 then
        E := TTopazUIElementFactory.NewLabel('Wrapping text for a grid cell')
      else
        E := TTopazUIElementFactory.NewButton(UnicodeString('Grid ' + IntToStr(K)));
      if K mod 13 = 0 then E^.Properties.Style.GridColumnSpan := 2;
      if K mod 17 = 0 then E^.Properties.Style.GridRowSpan := 2;
      if K mod 11 = 0 then E^.Properties.Visible := False;
      Grid^.AddChild(E);
    end;
    Relative := TTopazUIElementFactory.NewLabel('Relative child');
    Relative^.Properties.Style.Position := upRelative;
    Relative^.Properties.Style.Left := TTopazUILength.Px(3);
    Grid^.AddChild(Relative);
    Page^.AddChild(Grid);
    Tabs^.AddChild(Page);
  end;
  Root^.AddChild(Tabs);
  W^.AddElement(Root);
  W^.EndUpdate;
  W^.Show;
  StartTiming;
  for J := 1 to 20 do begin
    if J mod 5 = 0 then begin
      Tabs^.Properties.SelectedIndex := 1 - Tabs^.Properties.SelectedIndex;
      W^.LayoutElements;
    end;
    Check(SetWindowPos(W^.Base.Handle, 0, 0, 0, 500 + (J mod 4) * 100,
      350 + (J mod 3) * 100, SWP_NOMOVE or SWP_NOZORDER or SWP_NOACTIVATE),
      'Nested resize');
    Geometry := nil;
    Capture(Root);
    W^.LayoutElements;
    for K := 0 to High(Geometry) do begin
      E := Geometry[K].Element;
      Check((Geometry[K].Box.Left = E^.Base.Box.Left) and
        (Geometry[K].Box.Top = E^.Base.Box.Top) and
        (Geometry[K].Box.Width = E^.Base.Box.Width) and
        (Geometry[K].Box.Height = E^.Base.Box.Height),
        'Nested resize/full layout box mismatch at ' + IntToStr(K));
      Check((Geometry[K].ContentWidth = E^.Properties.ContentWidth) and
        (Geometry[K].ContentHeight = E^.Properties.ContentHeight) and
        (Geometry[K].ScrollX = E^.Properties.ScrollX) and
        (Geometry[K].ScrollY = E^.Properties.ScrollY),
        'Nested resize/full layout content mismatch at ' + IntToStr(K));
    end;
  end;
  Report('20 nested flex/grid/tab/native resize equivalence checks');
  SendMessageW(W^.Base.Handle, WM_ENTERSIZEMOVE, 0, 0);
  for J := 1 to 10 do begin
    Check(SetWindowPos(W^.Base.Handle, 0, 0, 0, 600 + J, 450 + J,
      SWP_NOMOVE or SWP_NOZORDER or SWP_NOACTIVATE), 'Interactive resize');
    Check(UpdateWindow(W^.Base.Handle), 'Interactive resize frame');
  end;
  SendMessageW(W^.Base.Handle, WM_EXITSIZEMOVE, 0, 0);
  App^.UpdateEvents;
  App^.RemoveWindow(W);
end;

procedure TestCompositionDamage;
var
  View, Native, OtherRoot: PTopazUIElement;
  Other: PTopazUIWindow;
  Damage, Bounds: TRect;
  Origin: TPoint;
  Ev: TTopazUIEvent;
  K, OldPPI, TestPPI: Integer;
  Scale: Double;
begin
  W := App^.CreateWindow;
  W^.BeginUpdate;
  W^.Base.Box.Padding := TTopazUIBoxPart.Create(7);
  Root := TTopazUIElementFactory.NewContainer;
  Root^.Properties.Style.Width := TTopazUILength.Percent(100);
  Root^.Properties.Style.Height := TTopazUILength.Percent(100);
  Root^.Base.Handlers.SetHandler('paint', @RecordDamage);
  View := TTopazUIElementFactory.NewScrollView;
  View^.Properties.Style.Position := upAbsolute;
  View^.Properties.Style.Left := TTopazUILength.Px(40);
  View^.Properties.Style.Top := TTopazUILength.Px(50);
  View^.Properties.Style.Width := TTopazUILength.Px(220);
  View^.Properties.Style.Height := TTopazUILength.Px(160);
  for K := 0 to 29 do begin
    E := TTopazUIElementFactory.NewLabel(UnicodeString('Scroll row ' + IntToStr(K)));
    E^.Properties.Style.Height := TTopazUILength.Px(24);
    View^.AddChild(E);
  end;
  Native := TTopazUIElementFactory.NewTextbox('Native scrolling');
  Native^.Properties.Style.Position := upAbsolute;
  Native^.Properties.Style.Left := TTopazUILength.Px(5);
  Native^.Properties.Style.Top := TTopazUILength.Px(80);
  Native^.Properties.Style.Width := TTopazUILength.Px(150);
  View^.AddChild(Native);
  Root^.AddChild(View);
  W^.AddElement(Root);
  W^.EndUpdate;
  W^.Show;
  App^.UpdateEvents;

  Check(UpdateWindow(W^.Base.Handle), 'Initial composition frame');
  StartTiming;
  for K := 0 to 29 do begin
    Damage := Rect(320 + K, 30, 330 + K, 40);
    DamageCount := 0;
    Check(InvalidateRect(W^.Base.Handle, @Damage, False), 'Partial invalidation');
    Check(UpdateWindow(W^.Base.Handle), 'Partial composition frame');
    Check(DamageCount = 1, 'Partial frame must dispatch paint exactly once');
    Scale := W^.PPI / 96;
    Check((Abs(LastDamage.Left - (Damage.Left / Scale - 7)) < 0.01) and
      (Abs(LastDamage.Top - (Damage.Top / Scale - 7)) < 0.01) and
      (Abs(LastDamage.Width - 10 / Scale) < 0.01) and
      (Abs(LastDamage.Height - 10 / Scale) < 0.01),
      Format('Physical damage mapping: got %.2f,%.2f %.2fx%.2f; PPI %d, root %d,%d',
        [LastDamage.Left, LastDamage.Top, LastDamage.Width, LastDamage.Height,
         W^.PPI, Root^.Base.Box.Left, Root^.Base.Box.Top]));
  end;
  Report('30 partial DirectComposition frames (10x10 pixels)');

  View^.Invalidate;
  Check(UpdateWindow(W^.Base.Handle), 'Element damage frame');
  Check((LastDamage.Width < 230) and (LastDamage.Height < 170),
    'Element invalidation must not repaint the full window');

  Ev := TTopazUIEvent.Create(uieMouseWheel, W);
  Origin := Point(Round(View^.AbsoluteOrigin.X + 20), Round(View^.AbsoluteOrigin.Y + 20));
  Ev.LocalPosition := Origin;
  Ev.ScrollingDeltaY := -40;
  Check(W^.RouteEvent(@Ev), 'Scroll wheel routing');
  Check(View^.Properties.ScrollAnimating, 'Smooth scroll must start');
  View^.Properties.ScrollStarted := GetTickCount64 - 200;
  SendMessageW(W^.Base.Handle, WM_TIMER, $CC0CC0CD, 0);
  Check(not View^.Properties.ScrollAnimating and
    (Abs(View^.Properties.ScrollY - 40) < 0.01), 'Scroll must reach its target');
  Check(UpdateWindow(W^.Base.Handle), 'Scroll composition frame');
  Check((LastDamage.Width < 230) and (LastDamage.Height < 170),
    'Scrolling must damage only its viewport and moved native controls');
  Check(GetWindowRect(Native^.Base.Handle, Bounds), 'Scrolled native bounds');
  Origin := Bounds.TopLeft;
  Check(ScreenToClient(W^.Base.Handle, Origin), 'Scrolled native origin');
  Check((Origin.X = Round(Native^.AbsoluteOrigin.X * W^.PPI / 96)) and
    (Origin.Y = Round(Native^.AbsoluteOrigin.Y * W^.PPI / 96)),
    'Native HWND and composed scroll content must stay aligned');

  OldPPI := W^.PPI;
  TestPPI := 144;
  if OldPPI = TestPPI then TestPPI := 192;
  SendMessageW(W^.Base.Handle, $02E0, TestPPI or (TestPPI shl 16), 0);
  Check(UpdateWindow(W^.Base.Handle), 'DPI full composition frame');
  Damage := Rect(450, 30, 465, 45);
  Check(InvalidateRect(W^.Base.Handle, @Damage, False), 'DPI damage invalidation');
  Check(UpdateWindow(W^.Base.Handle), 'DPI composition frame');
  Scale := TestPPI / 96;
  Check((Abs(LastDamage.Left - (450 / Scale - 7)) < 0.01) and
    (Abs(LastDamage.Top - (30 / Scale - 7)) < 0.01) and
    (Abs(LastDamage.Width - 15 / Scale) < 0.01),
    'Partial painting must use the current per-window DPI');
  SendMessageW(W^.Base.Handle, $02E0, OldPPI or (OldPPI shl 16), 0);
  App^.UpdateEvents;

  Other := App^.CreateWindow;
  OtherRoot := TTopazUIElementFactory.NewContainer;
  OtherRoot^.Properties.Style.Width := TTopazUILength.Percent(100);
  OtherRoot^.Properties.Style.Height := TTopazUILength.Percent(100);
  OtherRoot^.Base.Handlers.SetHandler('paint', @RecordDamage);
  Other^.AddElement(OtherRoot);
  Other^.Show;
  App^.UpdateEvents;
  for K := 1 to 5 do begin
    W^.InvalidateElements;
    Other^.InvalidateElements;
    Check(UpdateWindow(W^.Base.Handle), 'First window composition commit');
    Check(UpdateWindow(Other^.Base.Handle), 'Second window composition commit');
  end;
  OtherRoot^.Base.Handlers.SetHandler('paint', @PaintOtherWindow, W);
  DamageCount := 0;
  W^.InvalidateElements;
  Other^.InvalidateElements;
  Check(UpdateWindow(Other^.Base.Handle), 'Reentrant multi-window composition');
  Check(DamageCount = 1, 'Nested window paint must render before returning');
  App^.RemoveWindow(Other);
  App^.RemoveWindow(W);
  WriteLn('PASS: partial damage, scrolling HWND alignment, DPI and multiple windows');
end;

function CountScrollbarOverlays(AHandle: HWND; AData: LPARAM): BOOL; stdcall;
var
  Name: array[0..63] of WideChar;
  Previous: HWND;
begin
  Result := True;
  if (GetClassNameW(AHandle, Name, Length(Name)) > 0) and
    (UnicodeString(Name) = 'TopazUIOverlayScrollbar') and IsWindowVisible(AHandle) then begin
    Check((GetWindowLongPtrW(AHandle, GWL_EXSTYLE) and $00200000) <> 0,
      'Scrollbar overlays must use DirectComposition without bitmap redirection');
    Check((GetWindowLongPtrW(AHandle, GWL_STYLE) and WS_CHILD) <> 0,
      'Scrollbar overlays must move with their parent, not as separate top-level windows');
    Check((GetWindowLongPtrW(AHandle, GWL_EXSTYLE) and WS_EX_NOACTIVATE) <> 0,
      'Scrollbar overlays must not steal focus');
    Previous := GetWindow(AHandle, GW_HWNDPREV);
    while Previous <> 0 do begin
      Check((GetClassNameW(Previous, Name, Length(Name)) > 0) and
        (UnicodeString(Name) = 'TopazUIOverlayScrollbar'),
        'Scrollbar input overlays must remain above native sibling controls');
      Previous := GetWindow(Previous, GW_HWNDPREV);
    end;
    Inc(PInteger(AData)^);
  end;
end;

procedure TestScrollbarComposition;
var
  Window: PTopazUIWindow;
  Scroll, Child: PTopazUIElement;
  Bounds: TTopazUIRect;
  P: TPoint;
  DC: HDC;
  Color, Background: COLORREF;
  Overlay: HWND;
  Name: array[0..63] of WideChar;
  OriginalCursor, ClientPoint: TPoint;
  K, Effect: Integer;
  Alpha: Integer;

  function ReadTrack: COLORREF;
  begin
    Check(UpdateWindow(Window^.Base.Handle), 'Paint retained scrollbar composition');
    Sleep(250);
    Check(BenchmarkDwmFlush = S_OK, 'Wait for scrollbar composition presentation');
    DC := GetDC(0);
    Check(DC <> 0, 'Read presented scrollbar pixels');
    try
      Result := GetPixel(DC, P.X, P.Y);
      Check(Result <> CLR_INVALID, 'Scrollbar pixel lies on screen');
    finally
      ReleaseDC(0, DC);
    end;
  end;

begin
  Check(GetCursorPos(OriginalCursor), 'Save cursor before scrollbar hover test');
  Window := App^.CreateWindow;
  try
    Window^.Effects := [weNoAnimations];
    Window^.Color := $FFFFFFFF;
    Scroll := TTopazUIElementFactory.NewScrollView;
    with Scroll^.Properties.Style do begin
      Width := TTopazUILength.Px(240);
      Height := TTopazUILength.Px(160);
      Scrollbar.Width := swPixels;
      Scrollbar.Pixels := 24;
      Scrollbar.AutoColor := False;
      Scrollbar.TrackColor := $FF000000;
      Scrollbar.ThumbColor := $FF00FFFF;
    end;
    Child := TTopazUIElementFactory.NewTextbox('');
    Child^.Properties.NativeBorder := False;
    Child^.Properties.Style.Width := TTopazUILength.Percent(100);
    Child^.Properties.Style.Height := TTopazUILength.Px(600);
    Scroll^.AddChild(Child);
    Window^.AddElement(Scroll);
    Window^.Show;
    Check(SetWindowPos(Window^.Base.Handle, HWND_TOPMOST, 40, 40, 0, 0,
      SWP_NOSIZE or SWP_NOACTIVATE), 'Expose scrollbar composition test window');
    Scroll^.Properties.ScrollAnimation.Reveal;
    Scroll^.Properties.ScrollAnimation.Advance(True, False, True);
    Window^.InvalidateElements;
    Bounds := Scroll^.AbsoluteBounds;
    P := Point(Round((Bounds.Right - 3) * Window^.PPI / 96),
      Round((Bounds.Top + 80) * Window^.PPI / 96));
    Check(ClientToScreen(Window^.Base.Handle, P), 'Presented scrollbar coordinates');
    Background := ReadTrack;
    Scroll^.Properties.Style.Scrollbar.TrackColor := $FF00FFFF;
    Window^.InvalidateElements;
    Color := ReadTrack;
    Check(Color = RGB(255, 0, 255),
      Format('Shared scrollbar visual must appear above retained content (pixel %x at %d,%d, bounds %.0f,%.0f,%.0f,%.0f)',
        [Color, P.X, P.Y, Bounds.Left, Bounds.Top, Bounds.Right, Bounds.Bottom]));
    Overlay := GetWindow(Window^.Base.Handle, GW_CHILD);
    while Overlay <> 0 do begin
      if (GetClassNameW(Overlay, Name, Length(Name)) > 0) and
        (UnicodeString(Name) = 'TopazUIOverlayScrollbar') then break;
      Overlay := GetWindow(Overlay, GW_HWNDNEXT);
    end;
    Check(Overlay <> 0, 'Find visible scrollbar input overlay');
    Check(SetCursorPos(P.X, P.Y), 'Hover transparent scrollbar input window');
    Check(WindowFromPoint(P) = Overlay, 'Transparent overlay must still receive mouse input');
    DC := GetDC(Child^.Base.Handle);
    Check(DC <> 0, 'Inspect native background clipping under scrollbar');
    try
      Bounds := Child^.AbsoluteBounds;
      Check(PtVisible(DC, Round((Bounds.Width - 3) * Window^.PPI / 96),
        Round(80 * Window^.PPI / 96)), 'Transparent overlay must not clip painting of native content behind it');
    finally
      ReleaseDC(Child^.Base.Handle, DC);
    end;
    ShowWindow(Overlay, SW_HIDE);
    Check(ReadTrack = Background, 'Hiding the input overlay must hide its composition visual');
    Check(SetWindowPos(Overlay, 0, 0, 0, 0, 0, SWP_NOMOVE or SWP_NOSIZE or
      SWP_NOZORDER or SWP_NOACTIVATE or SWP_SHOWWINDOW), 'Reveal retained scrollbar via SetWindowPos');
    Check(ReadTrack = RGB(255, 0, 255), 'Showing retained overlay must restore its composition content');
    ClientPoint := P;
    Check(ScreenToClient(Window^.Base.Handle, ClientPoint), 'Scrollbar hover client coordinates');
    for K := 1 to 3 do begin
      SendMessageW(Window^.Base.Handle, WM_MOUSEMOVE, 0, 0);
      Scroll^.Properties.ScrollAnimation.VisibleUntil := 0;
      SendMessageW(Window^.Base.Handle, WM_TIMER, $CC0CC0CE, 0);
      Check(not IsWindowVisible(Overlay), 'Expired scrollbar must be hidden');
      Check(SetCursorPos(P.X, P.Y), 'Move cursor back into scrollbar hit area');
      SendMessageW(Window^.Base.Handle, WM_MOUSEMOVE, 0,
        LPARAM((LongWord(ClientPoint.Y) shl 16) or Word(ClientPoint.X)));
      SendMessageW(Window^.Base.Handle, WM_TIMER, $CC0CC0CE, 0);
      Check(IsWindowVisible(Overlay), 'Hover must reveal a previously hidden scrollbar');
      Color := ReadTrack;
      Check(Color = RGB(255, 0, 255), Format(
        'Repeated hover must restore scrollbar surface (pixel %x, axis %d, opacity %.2f, expansion %.2f)',
        [Color, Scroll^.Properties.ScrollHoverAxis, Scroll^.Properties.ScrollAnimation.Opacity,
         Scroll^.Properties.ScrollAnimation.Expansion]));
    end;
    Scroll^.Properties.Style.Scrollbar.TrackColor := $FF000080;
    Window^.InvalidateElements;
    Color := ReadTrack;
    Check((Abs(Integer(GetRValue(Color)) - Round((255 * 128 + GetRValue(Background) * 127) / 255)) <= 2) and
      (Abs(Integer(GetGValue(Color)) - Round(GetGValue(Background) * 127 / 255)) <= 2) and
      (Abs(Integer(GetBValue(Color)) - Round(GetBValue(Background) * 127 / 255)) <= 2),
      Format('Presented scrollbar must preserve RGBA alpha (pixel %x over %x)', [Color, Background]));
    Scroll^.Properties.Style.Scrollbar.TrackColor := $FF000000;
    Window^.InvalidateElements;
    Check(ReadTrack = Background, 'Fully transparent track must reveal retained content');
    for Effect := 0 to 2 do begin
      case Effect of
        0: begin Window^.Effects := [weNoAnimations]; Window^.Color := $00FF00FF; end;
        1: begin Window^.Effects := [weBlur, weNoAnimations]; Window^.Color := $FFFFFF00; end;
        2: begin Window^.Effects := [weBackdrop, weNoAnimations]; Window^.Color := $FFFFFF00; end;
      end;
      Window^.Update([wupEffects, wupColor]);
      Background := ReadTrack;
      Scroll^.Properties.Style.Scrollbar.TrackColor := $FF000080;
      for K := 4 downto 1 do begin
        Scroll^.Properties.ScrollAnimation.Opacity := K / 4;
        Scroll^.Properties.ScrollAnimation.Expansion := K / 4;
        Alpha := Round(128 * Sqr(K / 4));
        Window^.InvalidateElements;
        Color := ReadTrack;
        Check((Abs(Integer(GetRValue(Color)) - Round((255 * Alpha + GetRValue(Background) * (255 - Alpha)) / 255)) <= 2) and
          (Abs(Integer(GetGValue(Color)) - Round(GetGValue(Background) * (255 - Alpha) / 255)) <= 2) and
          (Abs(Integer(GetBValue(Color)) - Round(GetBValue(Background) * (255 - Alpha) / 255)) <= 2),
          'Animated track must blend with refreshed native content without accumulating stale pixels');
      end;
      Scroll^.Properties.ScrollAnimation.Opacity := 1;
      Scroll^.Properties.ScrollAnimation.Expansion := 1;
      Scroll^.Properties.Style.Scrollbar.TrackColor := $FF000000;
      Window^.InvalidateElements;
      Check(ReadTrack = Background, 'Transparent track must not retain stale background pixels');
    end;
    WriteLn('PASS: presented scrollbar layering and RGBA alpha blending');
  finally
    App^.RemoveWindow(Window);
    Check(SetCursorPos(OriginalCursor.X, OriginalCursor.Y), 'Restore cursor after scrollbar hover test');
  end;
end;

procedure TestNativeScrollPixels;
type
  TPixels = array of DWORD;
var
  Window: PTopazUIWindow;
  Control: PTopazUIElement;
  Kind, Effect, K, I, Differences: Integer;
  Before, After: TPixels;
  OriginalCursor, DragPoint: TPoint;
  Client: TRect;

  function Capture: TPixels;
  var
    Bounds: TRect;
    Info: TBitmapInfo;
    DC, MemoryDC: HDC;
    Bitmap, Previous: HGDIOBJ;
    Bits: Pointer;
  begin
    Check(GetClientRect(Control^.Base.Handle, Bounds), 'Native scroll capture bounds');
    FillChar(Info, SizeOf(Info), 0);
    Info.bmiHeader.biSize := SizeOf(TBitmapInfoHeader);
    Info.bmiHeader.biWidth := Bounds.Width;
    Info.bmiHeader.biHeight := -Bounds.Height;
    Info.bmiHeader.biPlanes := 1;
    Info.bmiHeader.biBitCount := 32;
    DC := GetDC(Control^.Base.Handle);
    Check(DC <> 0, 'Native scroll capture DC');
    MemoryDC := CreateCompatibleDC(DC);
    Check(MemoryDC <> 0, 'Native scroll memory DC');
    Bitmap := CreateDIBSection(DC, Info, DIB_RGB_COLORS, Bits, 0, 0);
    Check(Bitmap <> 0, 'Native scroll capture bitmap');
    Previous := SelectObject(MemoryDC, Bitmap);
    try
      Check(BitBlt(MemoryDC, 0, 0, Bounds.Width, Bounds.Height, DC, 0, 0, SRCCOPY),
        'Capture retained native row pixels');
      SetLength(Result, Bounds.Width * Bounds.Height);
      Move(Bits^, Result[0], Length(Result) * SizeOf(DWORD));
    finally
      SelectObject(MemoryDC, Previous);
      DeleteObject(Bitmap);
      DeleteDC(MemoryDC);
      ReleaseDC(Control^.Base.Handle, DC);
    end;
  end;
begin
  Check(GetCursorPos(OriginalCursor), 'Save cursor for native scrollbar drag test');
  for Kind := 0 to 1 do begin
    Window := App^.CreateWindow;
    try
      if Kind = 0 then Control := TTopazUIElementFactory.New(ckListView)
      else Control := TTopazUIElementFactory.New(ckTreeView);
      Control^.Properties.Style.Width := TTopazUILength.Px(240);
      Control^.Properties.Style.Height := TTopazUILength.Px(180);
      with Control^.Properties.Model do begin
        if Kind = 0 then begin
          SetLength(Columns, 1);
          Columns[0].ID := 1;
          Columns[0].Text := 'Header';
          Columns[0].Width := 300;
          SetLength(Rows, 100);
          for K := 0 to High(Rows) do begin
            Rows[K].ID := K + 1;
            SetLength(Rows[K].Cells, 1);
            Rows[K].Cells[0] := UnicodeString('Unique row ' + IntToStr(K));
          end;
        end else begin
          SetLength(Nodes, 100);
          for K := 0 to High(Nodes) do begin
            Nodes[K].ID := K + 1;
            Nodes[K].Text := UnicodeString('Unique node ' + IntToStr(K));
          end;
        end;
        Changed;
      end;
      Window^.AddElement(Control);
      Window^.Show;
      Check(SetWindowPos(Window^.Base.Handle, HWND_TOPMOST, 40, 40, 0, 0,
        SWP_NOSIZE or SWP_NOACTIVATE), 'Expose native scroll pixel test');
      Sleep(250);
      for Effect := 0 to 2 do begin
        Window^.Effects := [weNoAnimations];
        Window^.Color := $FFFFFFFF;
        if Effect <> 0 then begin
          if Effect = 1 then Include(Window^.Effects, weBackdrop)
          else Include(Window^.Effects, weBlur);
          Window^.Color := $FFFFFF00;
        end;
        Window^.Update([wupColor, wupEffects]);
        Check(RedrawWindow(Window^.Base.Handle, nil, 0,
          RDW_INVALIDATE or RDW_ERASE or RDW_ALLCHILDREN or RDW_UPDATENOW), 'Paint native scroll baseline');
        Sleep(250);
        Check(GetClientRect(Control^.Base.Handle, Client), 'Scrollbar drag client');
        DragPoint := Point(Client.Right - 6, 45);
        Check(ClientToScreen(Control^.Base.Handle, DragPoint), 'Scrollbar drag screen origin');
        Check(SetCursorPos(DragPoint.X, DragPoint.Y), 'Move into native thumb track');
        SendMessageW(Control^.Base.Handle, WM_LBUTTONDOWN, MK_LBUTTON, 0);
        Check(GetCapture = Control^.Base.Handle, 'Native scrollbar must capture thumb dragging');
        for K := 1 to 24 do begin
          Check(SetCursorPos(DragPoint.X, DragPoint.Y + (12 - Abs(12 - K)) * 4), 'Drag native scrollbar thumb');
          SendMessageW(Control^.Base.Handle, WM_MOUSEMOVE, MK_LBUTTON, 0);
          Check(not GetUpdateRect(Control^.Base.Handle, nil, False),
            'Thumb dragging must not leave exposed native rows waiting for a later paint');
          SendMessageW(Control^.Base.Handle, WM_TIMER, $54505B, 0);
          Before := Capture;
          Check(RedrawWindow(Control^.Base.Handle, nil, 0,
            RDW_INVALIDATE or RDW_ERASE or RDW_ALLCHILDREN or RDW_UPDATENOW), 'Fully redraw scrolled rows');
          After := Capture;
          Differences := 0;
          for I := 0 to High(Before) do
            if (I mod Client.Width < Client.Width - Round(12 * Window^.PPI / 96)) and
              (I div Client.Width < Client.Height - Round(12 * Window^.PPI / 96)) and
              (Before[I] <> After[I]) then Inc(Differences);
          Check(Differences = 0, Format(
            'Incremental scrolling must match full row repaint (kind %d, effect %d, step %d, pixels %d)',
            [Kind, Effect, K, Differences]));
        end;
        SendMessageW(Control^.Base.Handle, WM_LBUTTONUP, 0, 0);
      end;
    finally
      if GetCapture = Control^.Base.Handle then ReleaseCapture;
      App^.RemoveWindow(Window);
      Check(SetCursorPos(OriginalCursor.X, OriginalCursor.Y), 'Restore native scrollbar test cursor');
    end;
  end;
  WriteLn('PASS: list/tree incremental scrolling matches full repaint');
end;

procedure TestScrollbarOverlays;
type
  TComboInfo = record
    Size: DWORD;
    ItemRect, ButtonRect: TRect;
    ButtonState: DWORD;
    Combo, Edit, List: HWND;
  end;
var
  Window: PTopazUIWindow;
  List, Scroll, Child, Combo: PTopazUIElement;
  Natives: array[0..2] of PTopazUIElement;
  Popup: TComboInfo;
  Animation: TTopazUIScrollbarAnimation;
  Before, After, Outer: TRect;
  Info: TScrollInfo;
  K, N, OverlayCount, PreviousPosition: Integer;
  Blocker, Above: HWND;
  ClassName: array[0..63] of WideChar;
  Snapshot: TScrollbarSnapshot;
  MovementTicks, BaselineTicks: Int64;
begin
  Blocker := 0;
  Animation := Default(TTopazUIScrollbarAnimation);
  Animation.Reveal;
  Animation.LastTick := GetTickCount64 - 50;
  Check(Animation.Advance(True, False, False), 'Animation starts');
  Check((Animation.Opacity > 0) and (Animation.Opacity < 1), 'Fade has intermediate alpha');
  Check((Animation.Expansion > 0) and (Animation.Expansion < 1),
    'Width transition has intermediate geometry');
  Animation.Advance(True, False, True);
  Check((Animation.Opacity = 1) and (Animation.Expansion = 1),
    'Reduced motion reaches visible endpoints immediately');
  Animation.VisibleUntil := 0;
  Animation.Advance(False, False, True);
  Check((Animation.Opacity = 0) and (Animation.Expansion = 0), 'Hidden animation endpoint');
  Animation.Opacity := 1;
  Animation.Expansion := 1;
  for K := 1 to 5 do begin
    Animation.LastTick := GetTickCount64 - 40;
    Animation.Advance(False, False, False);
  end;
  Check((Animation.Opacity < 0.000001) and (Animation.Expansion = 0),
    'Fade-out completes in 200 ms; collapse completes in 120 ms');

  Window := App^.CreateWindow;
  Window^.Effects := Window^.Effects + [weNoAnimations];
  List := TTopazUIElementFactory.NewListBox([]);
  List^.Properties.NativeBorder := False;
  List^.Properties.Style.Width := TTopazUILength.Px(240);
  List^.Properties.Style.Height := TTopazUILength.Px(160);
  List^.Properties.Style.Scrollbar.AutoColor := False;
  List^.Properties.Style.Scrollbar.ThumbColor := $FF000080;
  List^.Properties.Style.Scrollbar.TrackColor := $10203040;
  SetLength(List^.Properties.Items, 200);
  for K := 0 to High(List^.Properties.Items) do
    List^.Properties.Items[K] := UnicodeString('Item ' + IntToStr(K));
  Window^.AddElement(List);

  Scroll := TTopazUIElementFactory.NewScrollView;
  Scroll^.Properties.Style.Width := TTopazUILength.Px(240);
  Scroll^.Properties.Style.Height := TTopazUILength.Px(160);
  Child := TTopazUIElementFactory.NewButton('Native content beneath overlay');
  Child^.Properties.Style.Width := TTopazUILength.Px(240);
  Child^.Properties.Style.Height := TTopazUILength.Px(600);
  Scroll^.AddChild(Child);
  Window^.AddElement(Scroll);
  Combo := TTopazUIElementFactory.NewCombobox([]);
  Combo^.Properties.Items := Copy(List^.Properties.Items);
  Window^.AddElement(Combo);
  Natives[0] := TTopazUIElementFactory.NewTextbox('First line' + #13#10);
  Natives[0]^.Properties.Multiline := True;
  for K := 1 to 100 do
    Natives[0]^.Properties.Text.Parts[0].Content += 'Line' + #13#10;
  Natives[1] := TTopazUIElementFactory.New(ckListView);
  with Natives[1]^.Properties.Model do begin
    SetLength(Columns, 1);
    Columns[0].ID := 1;
    Columns[0].Text := 'Column';
    Columns[0].Width := 100;
    SetLength(Rows, 100);
    for K := 0 to High(Rows) do begin
      Rows[K].ID := K + 1;
      SetLength(Rows[K].Cells, 1);
      Rows[K].Cells[0] := 'Row';
    end;
    Changed;
  end;
  Natives[2] := TTopazUIElementFactory.New(ckTreeView);
  with Natives[2]^.Properties.Model do begin
    SetLength(Nodes, 100);
    for K := 0 to High(Nodes) do begin
      Nodes[K].ID := K + 1;
      Nodes[K].Text := 'Node';
    end;
    Changed;
  end;
  for N := 0 to High(Natives) do begin
    Natives[N]^.Properties.NativeBorder := False;
    with Natives[N]^.Properties.Style do begin
      Position := upAbsolute;
      Left := TTopazUILength.Px(300);
      Top := TTopazUILength.Px(N * 100);
      Width := TTopazUILength.Px(180);
      Height := TTopazUILength.Px(90);
    end;
    Window^.AddElement(Natives[N]);
  end;
  Window^.Show;
  Check(UpdateWindow(Window^.Base.Handle), 'Paint overlay test window');
  try
    Check(GetClientRect(List^.Base.Handle, Before), 'Native client bounds');
    Check(GetWindowRect(List^.Base.Handle, Outer), 'Native outer bounds');
    Check(Before.Width = Outer.Width, 'Native scrollbar must not reserve client width');
    FillChar(Info, SizeOf(Info), 0);
    Info.cbSize := SizeOf(Info);
    Info.fMask := SIF_ALL;
    Check(GetScrollInfo(List^.Base.Handle, SB_VERT, Info), 'Native scroll range');
    PreviousPosition := Info.nPos;
    SendMessageW(List^.Base.Handle, WM_VSCROLL, SB_PAGEDOWN, 0);
    SendMessageW(List^.Base.Handle, WM_TIMER, $54505B, 0);
    Check(GetScrollInfo(List^.Base.Handle, SB_VERT, Info) and
      (Info.nPos > PreviousPosition), 'Native overlay preserves scrolling');
    OverlayCount := 0;
    Check(EnumScrollbarWindows(GetCurrentThreadId, @CountScrollbarOverlays,
      LPARAM(@OverlayCount)), 'Enumerate native overlays');
    Check(OverlayCount > 0, 'Native scrollbar layer appears after scrolling');
    for K := 0 to 3 do begin
      List^.Properties.Style.Scrollbar.Width := TTopazUIScrollbarWidth(K);
      List^.Properties.Style.Scrollbar.Pixels := 24;
      List^.UpdateNative;
      Check(GetClientRect(List^.Base.Handle, After), 'Styled client bounds');
      Check(EqualRect(Before, After), 'Changing width must not relayout native content');
    end;
    Scroll^.Properties.ScrollAnimation.Reveal;
    Scroll^.Properties.ScrollAnimation.Advance(False, False, True);
    Window^.InvalidateElements;
    Check(UpdateWindow(Window^.Base.Handle), 'Paint shared scrollbar overlay');
    OverlayCount := 0;
    Check(EnumScrollbarWindows(GetCurrentThreadId, @CountScrollbarOverlays,
      LPARAM(@OverlayCount)), 'Enumerate shared overlays');
    Check((OverlayCount >= 2) and (Scroll^.Properties.ScrollbarOverlay <> nil),
      'Drawn containers also have overlays above native child controls');
    Check(GetWindowRect(Child^.Base.Handle, Outer), 'Native child geometry');
    Check(Outer.Width = Round(240 * Window^.PPI / 96),
      'Native children keep full viewport width beneath overlay');
    Check(EnumScrollbarWindows(GetCurrentThreadId, @ObserveScrollbarOverlays, 0),
      'Observe redundant overlay updates');
    SendMessageW(List^.Base.Handle, WM_TIMER, $54505B, 0);
    SendMessageW(Window^.Base.Handle, WM_TIMER, $CC0CC0CE, 0);
    OverlayPositionCount := 0;
    StartTiming;
    for K := 1 to 30 do begin
      SendMessageW(List^.Base.Handle, WM_TIMER, $54505B, 0);
      SendMessageW(Window^.Base.Handle, WM_TIMER, $CC0CC0CE, 0);
    end;
    Report('30 unchanged scrollbar timer ticks');
    WriteLn('Unchanged scrollbar position notifications: ', OverlayPositionCount);
    Check(OverlayPositionCount = 0, 'Unchanged scrollbar ticks must not reposition or upload layers');
    Check(GetWindowRect(Window^.Base.Handle, Before), 'Initial moving window bounds');
    Check(UpdateWindow(Window^.Base.Handle), 'Flush before movement');
    Snapshot := Default(TScrollbarSnapshot);
    Snapshot.Capturing := True;
    EnumChildWindows(Window^.Base.Handle, @CheckScrollbarPosition, LPARAM(@Snapshot));
    Check(Length(Snapshot.Handles) > 0, 'Capture retained scrollbar positions');
    Snapshot.Capturing := False;
    PaintCount := 0;
    Window^.Base.Handlers.SetHandler('paint', @Painted);
    StartTiming;
    for K := 1 to 30 do begin
      Check(SetWindowPos(Window^.Base.Handle, 0, Before.Left + K mod 2, Before.Top,
        0, 0, SWP_NOSIZE or SWP_NOZORDER or SWP_NOACTIVATE), 'Move without resizing');
    end;
    Report('30 window moves with visible overlays');
    MovementTicks := Finished - Started;
    WriteLn('Window repaints during movement: ', PaintCount);
    Check(PaintCount = 0, 'Pure window movement must not repaint the content');
    Check(SetWindowPos(Window^.Base.Handle, 0, Before.Left + 17, Before.Top + 11,
      0, 0, SWP_NOSIZE or SWP_NOZORDER or SWP_NOACTIVATE), 'Move visible overlays to nonzero offset');
    EnumChildWindows(Window^.Base.Handle, @CheckScrollbarPosition, LPARAM(@Snapshot));
    Check(EnumScrollbarWindows(GetCurrentThreadId, @HideScrollbarOverlays, 0),
      'Hide indicators for movement baseline');
    StartTiming;
    for K := 1 to 30 do begin
      Check(SetWindowPos(Window^.Base.Handle, 0, Before.Left + K mod 2, Before.Top,
        0, 0, SWP_NOSIZE or SWP_NOZORDER or SWP_NOACTIVATE), 'Move with hidden indicators');
    end;
    Report('30 window moves with hidden overlays (OS baseline)');
    BaselineTicks := Finished - Started;
    Check(MovementTicks <= BaselineTicks * 4 + Frequency div 20,
      'Visible overlays must not add per-window synchronous composition stalls during movement');
    Check(SetWindowPos(Window^.Base.Handle, 0, Before.Left + 23, Before.Top + 17,
      0, 0, SWP_NOSIZE or SWP_NOZORDER or SWP_NOACTIVATE), 'Move hidden overlays to nonzero offset');
    Window^.InvalidateElements;
    Check(UpdateWindow(Window^.Base.Handle), 'Restore retained overlay contents');
    EnumChildWindows(Window^.Base.Handle, @CheckScrollbarPosition, LPARAM(@Snapshot));
    for N := 0 to High(Natives) do begin
      Check(GetClientRect(Natives[N]^.Base.Handle, Before), 'Native control client');
      Check(GetWindowRect(Natives[N]^.Base.Handle, Outer), 'Native control bounds');
      Check(Before.Width = Outer.Width, 'Text/table/tree controls have no scrollbar gutter');
      Check(GetScrollInfo(Natives[N]^.Base.Handle, SB_VERT, Info),
        'Text/table/tree scroll ranges');
      PreviousPosition := Info.nPos;
      SendMessageW(Natives[N]^.Base.Handle, WM_VSCROLL, SB_PAGEDOWN, 0);
      SendMessageW(Natives[N]^.Base.Handle, WM_TIMER, $54505B, 0);
      Check(GetScrollInfo(Natives[N]^.Base.Handle, SB_VERT, Info) and
        (Info.nPos > PreviousPosition), 'Text/table/tree native scrolling');
      Natives[N]^.Properties.Style.Scrollbar.Width := swThin;
      Natives[N]^.UpdateNative;
      Check(GetClientRect(Natives[N]^.Base.Handle, After) and EqualRect(Before, After),
        'Text/table/tree width changes preserve layout');
    end;
    SendMessageW(Combo^.Base.Handle, CB_SHOWDROPDOWN, 1, 0);
    FillChar(Popup, SizeOf(Popup), 0);
    Popup.Size := SizeOf(Popup);
    Check(SendMessageW(Combo^.Base.Handle, $0164, 0, LPARAM(@Popup)) <> 0,
      'ComboBox dropdown information');
    Check(GetClientRect(Popup.List, Before) and GetWindowRect(Popup.List, Outer),
      'ComboBox dropdown geometry');
    Check(Outer.Width - Before.Width < GetSystemMetrics(SM_CXVSCROLL),
      'ComboBox dropdown has no native scrollbar gutter');
    Check(GetScrollInfo(Popup.List, SB_VERT, Info), 'ComboBox dropdown scroll range');
    PreviousPosition := Info.nPos;
    SendMessageW(Popup.List, WM_VSCROLL, SB_PAGEDOWN, 0);
    SendMessageW(Popup.List, WM_TIMER, $54505B, 0);
    Check(GetScrollInfo(Popup.List, SB_VERT, Info) and (Info.nPos > PreviousPosition),
      'ComboBox dropdown preserves scrolling');
    SendMessageW(Combo^.Base.Handle, CB_SHOWDROPDOWN, 0, 0);
    Blocker := CreateWindowExW(0, 'STATIC', nil, WS_POPUP, 0, 0, 1, 1,
      0, 0, 0, nil);
    Check(Blocker <> 0, 'Create unrelated foreground window');
    Check(SetWindowPos(Blocker, HWND_TOP, 0, 0, 1, 1,
      SWP_NOACTIVATE or SWP_SHOWWINDOW), 'Position unrelated window');
    SendMessageW(List^.Base.Handle, WM_TIMER, $54505B, 0);
    SendMessageW(Window^.Base.Handle, WM_TIMER, $CC0CC0CE, 0);
    Above := GetWindow(Blocker, GW_HWNDPREV);
    while Above <> 0 do begin
      if (GetWindowThreadProcessId(Above, nil) = GetCurrentThreadId) and
        (GetClassNameW(Above, ClassName, Length(ClassName)) > 0) then
        Check(UnicodeString(ClassName) <> 'TopazUIOverlayScrollbar',
          'Animated overlays must not rise above unrelated windows');
      Above := GetWindow(Above, GW_HWNDPREV);
    end;
  finally
    if Blocker <> 0 then Check(DestroyWindow(Blocker), 'Destroy unrelated test window');
    App^.RemoveWindow(Window);
  end;
  OverlayCount := 0;
  Check(EnumScrollbarWindows(GetCurrentThreadId, @CountScrollbarOverlays,
    LPARAM(@OverlayCount)), 'Enumerate remaining overlays');
  Check(OverlayCount = 0, 'Scrollbar layers are destroyed with their controls');
  WriteLn('PASS: overlay client geometry, RGBA composition, scrolling and animation endpoints');
end;

begin
  try
    QueryPerformanceFrequency(Frequency);
    TestHitTesting;
    App := TopazApplication;
    TestTextMeasurements;
    TestWindow;
    TestWindowPresentation;
    TestNestedLayouts;
    TestCompositionDamage;
    TestScrollbarOverlays;
    TestScrollbarComposition;
    TestNativeScrollPixels;
    ResetTopazApplication;
    WriteLn('PASS: GUI performance regression checks');
  except
    on E: Exception do begin
      WriteLn(StdErr, E.ClassName, ': ', E.Message);
      DumpExceptionBackTrace(StdErr);
      Halt(1);
    end;
  end;
end.
