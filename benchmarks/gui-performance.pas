program GUIPerformance;

{$mode objfpc}{$H+}

uses
  Windows, SysUtils, Math, Topaz.UI;

const
  ElementCount = 1200;
  Iterations = 100;

var
  App: PTopazUIApplication;
  W: PTopazUIWindow;
  Root, E, Hit: PTopazUIElement;
  I, J: SizeInt;
  Started, Frequency, Finished: Int64;
  PaintCount: SizeInt = 0;

procedure Check(ACondition: Boolean; const AMessage: string);
begin
  if not ACondition then
    raise Exception.Create(AMessage);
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

begin
  try
    QueryPerformanceFrequency(Frequency);
    TestHitTesting;
    App := TopazApplication;
    TestTextMeasurements;
    TestWindow;
    TestNestedLayouts;
    ResetTopazApplication;
    WriteLn('PASS: GUI performance regression checks');
  except
    on E: Exception do begin
      WriteLn(StdErr, E.ClassName, ': ', E.Message);
      Halt(1);
    end;
  end;
end.
