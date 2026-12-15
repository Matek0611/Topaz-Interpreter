{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type

  { TTopazCocoaScrollbarOverlay }

  TTopazCocoaScrollbarOverlay = objcclass(NSView)
  public
    function isOpaque: ObjCBOOL; override;
    function isFlipped: ObjCBOOL; override;
    function hitTest(aPoint: NSPoint): NSView; override;
    procedure drawRect(dirtyRect: NSRect); override;
    procedure mouseMoved(theEvent: NSEvent); override;
    procedure mouseDown(theEvent: NSEvent); override;
    procedure mouseUp(theEvent: NSEvent); override;
    procedure mouseDragged(theEvent: NSEvent); override;
    procedure scrollWheel(theEvent: NSEvent); override;
  end;

  { TTopazCocoaScrollView }

  TTopazCocoaScrollView = objcclass(NSScrollView)
  public
    ElementPtr: Pointer;
    Animation: TTopazUIScrollbarAnimation;
    AnimationPending: Boolean;
    VerticalOverlay, HorizontalOverlay: NSView;
    VerticalEnabled, HorizontalEnabled: Boolean;

    function hitTest(aPoint: NSPoint): NSView; override;
    procedure tile; override;
    procedure layoutScrollers; message 'topazLayoutScrollers';
    procedure reflectScrolledClipView(aClipView: NSClipView); override;
    procedure animateScrollbars; message 'topazAnimateScrollbars';
    procedure scrollbarTick; message 'topazScrollbarTick';
    procedure stopScrollbars; message 'topazStopScrollbars';
  end;

{ TTopazCocoaScrollbarOverlay }

function TTopazCocoaScrollbarOverlay.isOpaque: ObjCBOOL;
begin
  Result := False;
end;

function TTopazCocoaScrollbarOverlay.isFlipped: ObjCBOOL;
begin
  Result := True;
end;

function TTopazCocoaScrollbarOverlay.hitTest(aPoint: NSPoint): NSView;
var
  W: PTopazUIWindow;
  E: PTopazUIElement;
  P: NSPoint;
  Origin: TPointF;
  Track, Thumb: TTopazUIRect;
begin
  Result := nil;

  W := TTopazCocoaWindowHelper.GetTopazWindow(window);
  if W = nil then
    exit;

  P := convertPoint_fromView(aPoint, superview);
  E := W^.HitTestElements(P.x, P.y);
  if E = nil then
    exit;

  Origin := E^.AbsoluteOrigin;
  if (ElementScrollBar(E, True, Track, Thumb) and
    Track.Contains(P.x - Origin.X, P.y - Origin.Y)) or
    (ElementScrollBar(E, False, Track, Thumb) and
    Track.Contains(P.x - Origin.X, P.y - Origin.Y)) then
    Result := Self;
end;

procedure TTopazCocoaScrollbarOverlay.drawRect(dirtyRect: NSRect);
var
  W: PTopazUIWindow;
  Canvas: TTopazUIElementCanvas;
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

    Canvas.Save;
    try
      Origin := E^.AbsoluteOrigin;
      Canvas.Translate(Origin.X, Origin.Y);

      if E^.Properties.Style.Overflow in [ovHidden, ovScroll] then
        Canvas.ClipRect(TTopazUIRect.Bounds(0, 0, E^.Base.Box.Width, E^.Base.Box.Height));

      Canvas.Translate(-Origin.X, -Origin.Y);
      Kids := SortedChildren(E);

      for J := 0 to High(Kids) do begin
        Index := -1;
        if E^.Properties.Control = ckTabView then
          Index := ChildIndex(E, Kids[J]);
        if IsLaidOut(E, Kids[J], Index) then
          Walk(Kids[J]);
      end;

      Canvas.Translate(Origin.X, Origin.Y);

      if E^.Properties.Kind <> ekNative then
        for Axis := 1 to 2 do
          if ElementScrollBar(E, Axis = 1, Track, Thumb) then
            DrawStyledScrollbar(Canvas, E^.Properties.Style.Scrollbar, Track, Thumb,
              Axis = 1, E^.Properties.ScrollHoverAxis = Axis,
              E^.Properties.ScrollDragAxis = Axis, E^.Properties.ScrollAnimation.Opacity,
              E^.Properties.ScrollAnimation.Expansion);
    finally
      Canvas.Restore;
    end;
  end;

begin
  W := TTopazCocoaWindowHelper.GetTopazWindow(window);
  if W = nil then
    exit;

  CocoaBeginCanvas(bounds.size.height, W, Canvas, True);
  try
    CGContextClearRect(CGContextRef(Canvas.Context), CGRectMake(dirtyRect.origin.x,
      dirtyRect.origin.y, dirtyRect.size.width, dirtyRect.size.height));
    for I := 0 to High(W^.Elements) do
      Walk(W^.Elements[I]);
  finally
    CocoaEndCanvas(Canvas);
  end;
end;

procedure TTopazCocoaScrollbarOverlay.mouseMoved(theEvent: NSEvent);
begin
  TTopazCocoaWindowContentView(superview).mouseMoved(theEvent);
end;

procedure TTopazCocoaScrollbarOverlay.mouseDown(theEvent: NSEvent);
begin
  TTopazCocoaWindowContentView(superview).mouseDown(theEvent);
end;

procedure TTopazCocoaScrollbarOverlay.mouseUp(theEvent: NSEvent);
begin
  TTopazCocoaWindowContentView(superview).mouseUp(theEvent);
end;

procedure TTopazCocoaScrollbarOverlay.mouseDragged(theEvent: NSEvent);
begin
  TTopazCocoaWindowContentView(superview).mouseDragged(theEvent);
end;

procedure TTopazCocoaScrollbarOverlay.scrollWheel(theEvent: NSEvent);
begin
  TTopazCocoaWindowContentView(superview).scrollWheel(theEvent);
end;

procedure CocoaSyncScrollbarOverlay(AView: TTopazCocoaWindowContentView);
begin
  if AView.ScrollbarOverlay = nil then begin
    AView.ScrollbarOverlay := TTopazCocoaScrollbarOverlay.alloc.initWithFrame(AView.bounds);
    AView.ScrollbarOverlay.setAutoresizingMask(NSViewWidthSizable or NSViewHeightSizable);
    AView.ScrollbarOverlay.setWantsLayer(True);
    AView.ScrollbarOverlay.setLayerContentsRedrawPolicy(NSViewLayerContentsRedrawDuringViewResize);
    AView.ScrollbarOverlay.layer.setOpaque(False);
    AView.ScrollbarOverlay.layer.setBackgroundColor(nil);
    AView.addSubview_positioned_relativeTo(AView.ScrollbarOverlay, NSWindowAbove, nil);
    AView.ScrollbarOverlay.release;
  end else
    AView.addSubview_positioned_relativeTo(AView.ScrollbarOverlay, NSWindowAbove, nil);

  AView.ScrollbarOverlay.setNeedsDisplayInRect(AView.bounds);
end;

type

  { TTopazCocoaScroller }

  TTopazCocoaScroller = objcclass(NSView)
  public
    Vertical, Pressed: Boolean;
    HoverTracking: NSTrackingArea;
    ScrollOwner: TTopazCocoaScrollView;

    function isOpaque: ObjCBOOL; override;
    function isFlipped: ObjCBOOL; override;
    procedure scrollMetrics(out AProportion, AValue: Double); message 'topazScrollMetrics:value:';
    function rectForPart(partCode: NSScrollerPart): NSRect; message 'rectForPart:';
    function testPart(thePoint: NSPoint): NSScrollerPart; message 'testPart:';
    procedure drawRect(dirtyRect: NSRect); override;
    procedure mouseDown(theEvent: NSEvent); override;
    procedure trackPart(theEvent: NSEvent); message 'topazTrackPart:';
    procedure scrollWheel(theEvent: NSEvent); override;
    procedure updateTrackingAreas; override;
    procedure mouseEntered(theEvent: NSEvent); override;
    procedure mouseExited(theEvent: NSEvent); override;
  end;

{ TTopazCocoaScroller }

function TTopazCocoaScroller.isOpaque: ObjCBOOL;
begin
  Result := False;
end;

function TTopazCocoaScroller.isFlipped: ObjCBOOL;
begin
  Result := True;
end;

procedure TTopazCocoaScroller.scrollMetrics(out AProportion, AValue: Double);
var
  Clip: NSClipView;
  R: NSRect;
  MinPos, MaxPos, ViewSize, Position: Double;
begin
  Clip := ScrollOwner.contentView;
  R := Clip.bounds;
  if Vertical then begin
    ViewSize := R.size.height - Clip.contentInsets.top - Clip.contentInsets.bottom;
    Position := R.origin.y;
    R.origin.y := -1e9;
    MinPos := Clip.constrainBoundsRect(R).origin.y;
    R.origin.y := 1e9;
    MaxPos := Clip.constrainBoundsRect(R).origin.y;
  end else begin
    ViewSize := R.size.width - Clip.contentInsets.left - Clip.contentInsets.right;
    Position := R.origin.x;
    R.origin.x := -1e9;
    MinPos := Clip.constrainBoundsRect(R).origin.x;
    R.origin.x := 1e9;
    MaxPos := Clip.constrainBoundsRect(R).origin.x;
  end;
  ViewSize := Math.Max(0, ViewSize);
  if MaxPos <= MinPos then begin
    AProportion := 1;
    AValue := 0;
  end else begin
    AProportion := ViewSize / (ViewSize + MaxPos - MinPos);
    AValue := Math.Max(0, Math.Min(1, (Position - MinPos) / (MaxPos - MinPos)));
    if Vertical and not Clip.isFlipped then
      AValue := 1 - AValue;
  end;
end;

function TTopazCocoaScroller.rectForPart(partCode: NSScrollerPart): NSRect;
var
  Track, Thumb, Part: TTopazUIRect;
  Size, Proportion, Value: Double;
begin
  scrollMetrics(Proportion, Value);
  Track := TTopazUIRect.Bounds(0, 0, bounds.size.width, bounds.size.height);
  ScrollbarGeometry(Track, Vertical, 1000000, Proportion * 1000000,
    Value * (1 - Proportion) * 1000000, Track, Thumb);
  Part := Track;

  if Vertical then
    Size := Track.Width
  else
    Size := Track.Height;

  case partCode of
    NSScrollerKnob:
      Part := Thumb;
    NSScrollerKnobSlot:
      if Vertical then begin
        Part.Top += Size;
        Part.Bottom -= Size;
      end else begin
        Part.Left += Size;
        Part.Right -= Size;
      end;
    NSScrollerDecrementLine:
      if Vertical then
        Part.Bottom := Part.Top + Size
      else
        Part.Right := Part.Left + Size;
    NSScrollerIncrementLine:
      if Vertical then
        Part.Top := Part.Bottom - Size
      else
        Part.Left := Part.Right - Size;
    NSScrollerDecrementPage:
      if Vertical then begin
        Part.Top += Size;
        Part.Bottom := Thumb.Top;
      end else begin
        Part.Left += Size;
        Part.Right := Thumb.Left;
      end;
    NSScrollerIncrementPage:
      if Vertical then begin
        Part.Top := Thumb.Bottom;
        Part.Bottom -= Size;
      end else begin
        Part.Left := Thumb.Right;
        Part.Right -= Size;
      end;
    else
      exit(NSZeroRect);
  end;

  Result := NSMakeRect(Part.Left, Part.Top, Math.Max(0, Part.Width),
    Math.Max(0, Part.Height));
end;

function TTopazCocoaScroller.testPart(thePoint: NSPoint): NSScrollerPart;
const
  Parts: array[0..4] of NSScrollerPart = (NSScrollerKnob,
    NSScrollerDecrementLine, NSScrollerIncrementLine,
    NSScrollerDecrementPage, NSScrollerIncrementPage);
var
  Part: NSScrollerPart;
  P: NSPoint;
begin
  P := convertPoint_fromView(thePoint, nil);

  for Part in Parts do
    if NSPointInRect(P, rectForPart(Part)) then
      exit(Part);

  Result := NSScrollerNoPart;
end;

procedure TTopazCocoaScroller.drawRect(dirtyRect: NSRect);
var
  View: TTopazCocoaScrollView;
  Canvas: TTopazUIElementCanvas;
  Track, Thumb: TTopazUIRect;
  E: PTopazUIElement;
  Proportion, Value: Double;
begin
  View := ScrollOwner;
  if View = nil then
    exit;

  E := View.ElementPtr;
  if E = nil then
    exit;

  Track := TTopazUIRect.Bounds(0, 0, bounds.size.width, bounds.size.height);
  scrollMetrics(Proportion, Value);
  ScrollbarGeometry(Track, Vertical, 1000000, Proportion * 1000000,
    Value * (1 - Proportion) * 1000000, Track, Thumb);
  Canvas := Default(TTopazUIElementCanvas);
  CocoaBeginCanvas(bounds.size.height, E^.Window, Canvas, True);

  try
    CGContextClearRect(CGContextRef(Canvas.Context), CGRectMake(dirtyRect.origin.x,
      dirtyRect.origin.y, dirtyRect.size.width, dirtyRect.size.height));
    DrawStyledScrollbar(Canvas, E^.Properties.Style.Scrollbar, Track, Thumb,
      Vertical, View.Animation.Expansion > 0, Pressed,
      View.Animation.Opacity, View.Animation.Expansion);
  finally
    CocoaEndCanvas(Canvas);
  end;
end;

procedure TTopazCocoaScroller.mouseDown(theEvent: NSEvent);
var
  View: TTopazCocoaScrollView;
begin
  View := ScrollOwner;
  Pressed := True;

  if View <> nil then begin
    View.Animation.Reveal;
    View.animateScrollbars;
  end;

  try
    if View <> nil then
      trackPart(theEvent);
  finally
    Pressed := False;
    if View <> nil then
      View.animateScrollbars;
  end;
end;

procedure TTopazCocoaScroller.scrollWheel(theEvent: NSEvent);
begin
  if ScrollOwner <> nil then
    ScrollOwner.scrollWheel(theEvent);
end;

procedure TTopazCocoaScroller.trackPart(theEvent: NSEvent);
var
  View: NSScrollView;
  Clip: NSClipView;
  R: NSRect;
  MinPos, MaxPos, Step, DragOffset: Double;
  Location: NSPoint;
  Part: NSScrollerPart;
  JumpToSpot: Boolean;
  Ev: NSEvent;

  function Axis(const P: NSPoint): Double;
  begin
    if Vertical then
      Result := P.y
    else
      Result := P.x;
  end;

  function Limit(Pos: Double): Double;
  begin
    R := Clip.bounds;
    if Vertical then
      R.origin.y := Pos
    else
      R.origin.x := Pos;
    Result := Axis(Clip.constrainBoundsRect(R).origin);
  end;

  procedure ScrollTo(Value: Double);
  var
    Origin: NSPoint;
  begin
    Value := Math.Max(0, Math.Min(1, Value));
    if Vertical and not Clip.isFlipped then
      Value := 1 - Value;
    Origin := Clip.bounds.origin;
    if Vertical then
      Origin.y := MinPos + Value * (MaxPos - MinPos)
    else
      Origin.x := MinPos + Value * (MaxPos - MinPos);
    Clip.scrollToPoint(Origin);
    View.reflectScrolledClipView(Clip);
  end;

  function CurrentValue: Double;
  begin
    Result := (Axis(Clip.bounds.origin) - MinPos) / (MaxPos - MinPos);
    if Vertical and not Clip.isFlipped then
      Result := 1 - Result;
  end;

  procedure JumpTo(const WindowPoint: NSPoint);
  var
    P: NSPoint;
    Slot, Knob: NSRect;
    SlotStart, SlotLen, KnobLen: Double;
  begin
    P := convertPoint_fromView(WindowPoint, nil);
    Slot := rectForPart(NSScrollerKnobSlot);
    Knob := rectForPart(NSScrollerKnob);
    if Vertical then begin
      SlotStart := Slot.origin.y;
      SlotLen := Slot.size.height;
      KnobLen := Knob.size.height;
    end else begin
      SlotStart := Slot.origin.x;
      SlotLen := Slot.size.width;
      KnobLen := Knob.size.width;
    end;
    if SlotLen > KnobLen then
      ScrollTo((Axis(P) - SlotStart - DragOffset) / (SlotLen - KnobLen));
  end;

  procedure StepPart;
  var
    Delta: Double;
  begin
    if testPart(Location) <> Part then
      exit;
    Delta := Step / (MaxPos - MinPos);
    if Part in [NSScrollerDecrementPage, NSScrollerDecrementLine] then
      Delta := -Delta;
    ScrollTo(CurrentValue + Delta);
  end;

begin
  View := ScrollOwner;
  Clip := View.contentView;
  MinPos := Limit(-1e9);
  MaxPos := Limit(1e9);
  if MaxPos - MinPos < 1 then
    exit;

  Location := theEvent.locationInWindow;
  Part := testPart(Location);
  if Part = NSScrollerNoPart then
    exit;

  DragOffset := 0;
  if Part = NSScrollerKnob then begin
    JumpToSpot := True;
    R := rectForPart(NSScrollerKnob);
    DragOffset := Axis(convertPoint_fromView(Location, nil)) - Axis(R.origin);
  end else if Part in [NSScrollerDecrementLine, NSScrollerIncrementLine] then begin
    JumpToSpot := False;
    if Vertical then
      Step := View.verticalLineScroll
    else
      Step := View.horizontalLineScroll;
    if Step <= 1 then
      Step := 16;
  end else begin
    if Vertical then
      Step := Clip.bounds.size.height - Clip.contentInsets.top -
        Clip.contentInsets.bottom - View.verticalPageScroll
    else
      Step := Clip.bounds.size.width - Clip.contentInsets.left -
        Clip.contentInsets.right - View.horizontalPageScroll;
    Step := Math.Max(1, Step);
    JumpToSpot := NSUserDefaults.standardUserDefaults.boolForKey(
      NSSTR('AppleScrollerPagingBehavior'));
    if (theEvent.modifierFlags and NSAlternateKeyMask) <> 0 then
      JumpToSpot := not JumpToSpot;
    if JumpToSpot then begin
      R := rectForPart(NSScrollerKnob);
      if Vertical then
        DragOffset := R.size.height / 2
      else
        DragOffset := R.size.width / 2;
    end;
  end;

  if JumpToSpot then
    JumpTo(Location)
  else
    StepPart;

  if not JumpToSpot then
    NSEvent.startPeriodicEventsAfterDelay_withPeriod(0.35, 0.05);
  try
    repeat
      Ev := NSApp.nextEventMatchingMask_untilDate_inMode_dequeue(
        NSLeftMouseUpMask or NSLeftMouseDraggedMask or NSPeriodicMask,
        NSDate.distantFuture, NSEventTrackingRunLoopMode, True);
      if Ev = nil then
        break;
      case Ev.type_ of
        NSLeftMouseUp:
          break;
        NSLeftMouseDragged:
          begin
            Location := Ev.locationInWindow;
            if JumpToSpot then
              JumpTo(Location);
          end;
        NSPeriodic:
          StepPart;
      end;
    until False;
  finally
    if not JumpToSpot then
      NSEvent.stopPeriodicEvents;
  end;
end;

procedure TTopazCocoaScroller.updateTrackingAreas;
begin
  inherited updateTrackingAreas;

  if HoverTracking <> nil then
    removeTrackingArea(HoverTracking);

  HoverTracking := NSTrackingArea.alloc.initWithRect_options_owner_userInfo(bounds,
    NSTrackingMouseEnteredAndExited or NSTrackingActiveInActiveApp or
    NSTrackingInVisibleRect, Self, nil);
  addTrackingArea(HoverTracking);
  HoverTracking.release;
end;

procedure TTopazCocoaScroller.mouseEntered(theEvent: NSEvent);
var
  View: TTopazCocoaScrollView;
begin
  View := ScrollOwner;
  if View <> nil then begin
    View.Animation.Reveal;
    View.animateScrollbars;
  end;
end;

procedure TTopazCocoaScroller.mouseExited(theEvent: NSEvent);
begin
  mouseEntered(theEvent);
end;

{ TTopazCocoaScrollView }

function TTopazCocoaScrollView.hitTest(aPoint: NSPoint): NSView;
var
  Scroller: NSView;
  P: NSPoint;
  I: Integer;
begin
  if not isHidden then
    for I := 0 to 1 do begin
      if I = 0 then
        Scroller := VerticalOverlay
      else
        Scroller := HorizontalOverlay;
      if Assigned(Scroller) and not Scroller.isHidden and
        (Scroller.alphaValue > 0) then begin
        P := Scroller.superview.convertPoint_fromView(aPoint, superview);
        if NSPointInRect(P, Scroller.frame) then
          exit(Scroller);
      end;
    end;

  Result := inherited hitTest(aPoint);
end;

procedure TTopazCocoaScrollView.tile;
var
  I: Integer;
  Sub: NSView;
  R: NSRect;
  Border: Double;
begin
  inherited tile;

  if VerticalOverlay <> nil then
    addSubview_positioned_relativeTo(VerticalOverlay, NSWindowAbove, nil);
  if HorizontalOverlay <> nil then
    addSubview_positioned_relativeTo(HorizontalOverlay, NSWindowAbove, nil);

  if ElementPtr <> nil then begin
    Border := contentView.frame.origin.x;
    for I := 0 to NSInteger(subviews.count) - 1 do begin
      Sub := NSView(subviews.objectAtIndex(I));
      if not Sub.isKindOfClass(NSClipView) then
        continue;
      R := Sub.frame;
      R.size.width := Math.Max(0, bounds.size.width - R.origin.x - Border);
      if (Sub = contentView) and isFlipped then
        R.size.height := Math.Max(0, bounds.size.height - R.origin.y - Border)
      else if Sub = contentView then begin
        R.size.height := Math.Max(0, R.origin.y + R.size.height - Border);
        R.origin.y := Border;
      end;
      Sub.setFrame(R);
    end;
  end;

  layoutScrollers;
end;

procedure TTopazCocoaScrollView.layoutScrollers;
var
  R, V, H, Doc: NSRect;
  Insets: NSEdgeInsets;
  Size, Top, Bottom, Left, Right, ViewW, ViewH: Double;
  NeedV, NeedH: Boolean;
begin
  if ElementPtr = nil then
    exit;

  Size := TTopazUIElement(ElementPtr^).Properties.Style.Scrollbar.Thickness;
  if not TTopazUIElement(ElementPtr^).Properties.ScrollBars then
    Size := 0;

  R := contentView.frame;
  Insets := contentView.contentInsets;
  Left := R.origin.x + Insets.left;
  Right := R.origin.x + R.size.width - Insets.right;
  Top := R.origin.y + Insets.top;
  Bottom := R.origin.y + R.size.height - Insets.bottom;
  if not isFlipped then begin
    Top := R.origin.y + Insets.bottom;
    Bottom := R.origin.y + R.size.height - Insets.top;
  end;
  ViewW := Math.Max(0, Right - Left);
  ViewH := Math.Max(0, Bottom - Top);

  NeedV := False;
  NeedH := False;
  if documentView <> nil then begin
    Doc := NSView(documentView).frame;
    NeedV := VerticalEnabled and (Doc.size.height > ViewH + 0.5);
    NeedH := HorizontalEnabled and (Doc.size.width > ViewW + 0.5);
  end;
  NeedV := NeedV and (Size > 0);
  NeedH := NeedH and (Size > 0);

  if isFlipped then
    H := NSMakeRect(Left, Bottom - Math.Min(Size, ViewH), ViewW, Math.Min(Size, ViewH))
  else
    H := NSMakeRect(Left, Top, ViewW, Math.Min(Size, ViewH));
  V := NSMakeRect(Right - Math.Min(Size, ViewW), Top, Math.Min(Size, ViewW), ViewH);

  if NeedV and NeedH then begin
    H.size.width := Math.Max(0, H.size.width - V.size.width);
    V.size.height := Math.Max(0, V.size.height - H.size.height);
    if not isFlipped then
      V.origin.y := V.origin.y + H.size.height;
  end;

  if VerticalOverlay <> nil then begin
    VerticalOverlay.setFrame(V);
    VerticalOverlay.setHidden(not NeedV);
    VerticalOverlay.setNeedsDisplayInRect(VerticalOverlay.bounds);
  end;
  if HorizontalOverlay <> nil then begin
    HorizontalOverlay.setFrame(H);
    HorizontalOverlay.setHidden(not NeedH);
    HorizontalOverlay.setNeedsDisplayInRect(HorizontalOverlay.bounds);
  end;
end;

procedure TTopazCocoaScrollView.reflectScrolledClipView(aClipView: NSClipView);
begin
  inherited reflectScrolledClipView(aClipView);

  if ElementPtr = nil then
    exit;

  layoutScrollers;
  Animation.Reveal;
  animateScrollbars;
end;

procedure TTopazCocoaScrollView.animateScrollbars;
var
  Mouse: NSPoint;
  Hovered, Pressed: Boolean;
begin
  if AnimationPending or (ElementPtr = nil) or (window = nil) then
    exit;

  Mouse := convertPoint_fromView(window.mouseLocationOutsideOfEventStream, nil);
  Hovered := ((VerticalOverlay <> nil) and not VerticalOverlay.isHidden and
    NSPointInRect(Mouse, VerticalOverlay.frame)) or
    ((HorizontalOverlay <> nil) and not HorizontalOverlay.isHidden and
    NSPointInRect(Mouse, HorizontalOverlay.frame));
  Pressed := ((VerticalOverlay <> nil) and
    TTopazCocoaScroller(VerticalOverlay).Pressed) or
    ((HorizontalOverlay <> nil) and TTopazCocoaScroller(HorizontalOverlay).Pressed);

  if Animation.Advance(Hovered, Pressed,
    weNoAnimations in TTopazUIElement(ElementPtr^).Window^.Effects) then begin
    VerticalOverlay.setNeedsDisplayInRect(VerticalOverlay.bounds);
    HorizontalOverlay.setNeedsDisplayInRect(HorizontalOverlay.bounds);
    AnimationPending := True;
    performSelector_withObject_afterDelay_inModes(objcselector('topazScrollbarTick'),
      nil, 1 / 60, NSArray.arrayWithObject(NSRunLoopCommonModes));
  end;
end;

procedure TTopazCocoaScrollView.stopScrollbars;
begin
  NSObject.cancelPreviousPerformRequestsWithTarget(Self);
  AnimationPending := False;
  ElementPtr := nil;
end;

procedure TTopazCocoaScrollView.scrollbarTick;
begin
  AnimationPending := False;
  animateScrollbars;
end;

procedure CocoaStyleScrollbars(AView: TTopazCocoaScrollView;
  AElement: PTopazUIElement);
var
  Scroller: TTopazCocoaScroller;
begin
  AView.ElementPtr := nil;

  if AView.VerticalOverlay = nil then begin
    AView.VerticalEnabled := AView.hasVerticalScroller;
    AView.HorizontalEnabled := AView.hasHorizontalScroller;
    AView.setHasVerticalScroller(False);
    AView.setHasHorizontalScroller(False);
    Scroller := TTopazCocoaScroller.alloc.initWithFrame(NSZeroRect);
    Scroller.Vertical := True;
    Scroller.ScrollOwner := AView;
    Scroller.setWantsLayer(True);
    Scroller.setLayerContentsRedrawPolicy(NSViewLayerContentsRedrawDuringViewResize);
    Scroller.layer.setOpaque(False);
    Scroller.layer.setBackgroundColor(nil);
    AView.addSubview_positioned_relativeTo(Scroller, NSWindowAbove, nil);
    AView.VerticalOverlay := Scroller;
    Scroller.release;
    Scroller := TTopazCocoaScroller.alloc.initWithFrame(NSZeroRect);
    Scroller.Vertical := False;
    Scroller.ScrollOwner := AView;
    Scroller.setWantsLayer(True);
    Scroller.setLayerContentsRedrawPolicy(NSViewLayerContentsRedrawDuringViewResize);
    Scroller.layer.setOpaque(False);
    Scroller.layer.setBackgroundColor(nil);
    AView.addSubview_positioned_relativeTo(Scroller, NSWindowAbove, nil);
    AView.HorizontalOverlay := Scroller;
    Scroller.release;
  end;

  if (AView.documentView <> nil) and
    NSView(AView.documentView).isKindOfClass(NSTableView) then
    NSTableView(AView.documentView).setCornerView(nil);

  AView.ElementPtr := AElement;
  AView.tile;
  AView.VerticalOverlay.setNeedsDisplayInRect(AView.VerticalOverlay.bounds);
  AView.HorizontalOverlay.setNeedsDisplayInRect(AView.HorizontalOverlay.bounds);
  AView.animateScrollbars;
end;

type

  { TTopazCocoaComboTable }

  TTopazCocoaComboTable = objcclass(NSTableView, NSTableViewDataSourceProtocol)
  public
    Popup: TTopazCocoaPopUpView;
    function numberOfRowsInTableView(tableView: NSTableView): NSInteger;
      message 'numberOfRowsInTableView:';
    function tableView_objectValueForTableColumn_row(tableView: NSTableView;
      tableColumn: NSTableColumn; row: NSInteger): id;
      message 'tableView:objectValueForTableColumn:row:';
    procedure drawRow_clipRect(row: NSInteger; clipRect: NSRect); override;
    procedure mouseDown(theEvent: NSEvent); override;
    procedure keyDown(theEvent: NSEvent); override;
    procedure commitSelection; message 'topazCommitSelection';
  end;

{ TTopazCocoaComboTable }

function TTopazCocoaComboTable.numberOfRowsInTableView(tableView: NSTableView): NSInteger;
begin
  Result := 0;
  if (Popup <> nil) and (Popup.ElementPtr <> nil) then
    Result := Length(PTopazUIElement(Popup.ElementPtr)^.Properties.Items);
end;

function TTopazCocoaComboTable.tableView_objectValueForTableColumn_row(
  tableView: NSTableView; tableColumn: NSTableColumn; row: NSInteger): id;
var
  E: PTopazUIElement;
begin
  Result := nil;
  if Popup = nil then
    exit;

  E := Popup.ElementPtr;
  if (E <> nil) and (row >= 0) and (row < Length(E^.Properties.Items)) then
    Result := UnicodeStringToNSString(E^.Properties.Items[row]);
end;

procedure TTopazCocoaComboTable.drawRow_clipRect(row: NSInteger; clipRect: NSRect);
begin
  if Popup <> nil then
    CocoaDrawComboItem(Popup.ElementPtr, row, row = selectedRow, rectOfRow(row), Self);
end;

procedure TTopazCocoaComboTable.commitSelection;
var
  E: PTopazUIElement;
begin
  if Popup = nil then
    exit;

  E := Popup.ElementPtr;
  if (E = nil) or not E^.Properties.Enabled or (selectedRow < 0) or
    (selectedRow >= Length(E^.Properties.Items)) then
      exit;

  Popup.PopupCommitIndex := selectedRow;
  Popup.PopupDone := True;
end;

procedure TTopazCocoaComboTable.mouseDown(theEvent: NSEvent);
var
  Row: NSInteger;
begin
  Row := rowAtPoint(convertPoint_fromView(theEvent.locationInWindow, nil));
  if Row < 0 then
    exit;

  selectRowIndexes_byExtendingSelection(NSIndexSet.indexSetWithIndex(Row), False);
  commitSelection;
end;

procedure TTopazCocoaComboTable.keyDown(theEvent: NSEvent);
var
  Row, Count: NSInteger;
begin
  Count := numberOfRows;
  Row := selectedRow;
  case theEvent.keyCode of
    36, 76: commitSelection;
    53, 48: if Popup <> nil then
      Popup.PopupDone := True;
    125, 126, 115, 119, 116, 121: begin
      if Count = 0 then
        exit;
      case theEvent.keyCode of
        125: if Row < 0 then
          Row := 0
        else
          Row := Row + 1;
        126: if Row < 0 then
          Row := Count - 1
        else
          Row := Row - 1;
        115: Row := 0;
        119: Row := Count - 1;
        116: Row := Row - Math.Max(1, Trunc(visibleRect.size.height / rowHeight) - 1);
        121: Row := Row + Math.Max(1, Trunc(visibleRect.size.height / rowHeight) - 1);
      end;
      Row := Math.Max(0, Math.Min(Count - 1, Row));
      selectRowIndexes_byExtendingSelection(NSIndexSet.indexSetWithIndex(Row), False);
      scrollRowToVisible(Row);
    end;
    else
      inherited keyDown(theEvent);
  end;
end;

{ TTopazCocoaComboPanel }

type
  TTopazCocoaComboPanel = objcclass(NSPanel)
  public
    function canBecomeKeyWindow: ObjCBOOL; override;
    function canBecomeMainWindow: ObjCBOOL; override;
  end;

function TTopazCocoaComboPanel.canBecomeKeyWindow: ObjCBOOL;
begin
  Result := False;
end;

function TTopazCocoaComboPanel.canBecomeMainWindow: ObjCBOOL;
begin
  Result := False;
end;

type
  TTopazCocoaComboBackground = objcclass(NSView)
  public
    procedure drawRect(dirtyRect: NSRect); override;
  end;

{ TTopazCocoaComboBackground }

procedure TTopazCocoaComboBackground.drawRect(dirtyRect: NSRect);
var
  Path: NSBezierPath;
begin
  Path := NSBezierPath.bezierPathWithRoundedRect_xRadius_yRadius(
    NSInsetRect(bounds, 0.5, 0.5), 6, 6);
  NSColor.controlBackgroundColor.setFill;
  Path.fill;
  NSColor.gridColor.setStroke;
  Path.setLineWidth(1);
  Path.stroke;
end;

{ TTopazCocoaPopUpView }

procedure TTopazCocoaPopUpView.closeScrollPopover;
var
  Parent: NSWindow;
begin
  PopupDone := True;
  if PopupScroll <> nil then begin
    TTopazCocoaComboTable(PopupScroll.documentView).Popup := nil;
    TTopazCocoaScrollView(PopupScroll).stopScrollbars;
  end;

  if PopupPanel <> nil then begin
    Parent := PopupPanel.parentWindow;
    if Parent <> nil then
      Parent.removeChildWindow(PopupPanel);
    PopupPanel.orderOut(nil);
    PopupPanel.release;
    PopupPanel := nil;
  end;

  PopupScroll := nil;
end;

function TTopazCocoaPopUpView.isDropdownShown: ObjCBOOL;
begin
  Result := (PopupPanel <> nil) and PopupPanel.isVisible;
end;

procedure TTopazCocoaPopUpView.runDropdown(initialEvent: NSEvent);
const
  Pad = 4;
  RowH = 24;
var
  E: PTopazUIElement;
  Scroll: TTopazCocoaScrollView;
  Table: TTopazCocoaComboTable;
  Column: NSTableColumn;
  Panel: TTopazCocoaComboPanel;
  Background: TTopazCocoaComboBackground;
  Owner: NSWindow;
  Pool: NSAutoreleasePool;
  Event: NSEvent;
  ButtonRect, Visible, PanelRect: NSRect;
  Width, ListHeight, Below, Above: Double;
  Row, CommitIndex: NSInteger;
  ActionTarget: TTopazCocoaActionTarget;
begin
  E := ElementPtr;
  Owner := window;
  if (E = nil) or (Owner = nil) or not E^.Properties.Enabled or
    (Length(E^.Properties.Items) = 0) or (PopupPanel <> nil) then
      exit;

  ButtonRect := Owner.convertRectToScreen(convertRect_toView(bounds, nil));
  if Owner.screen <> nil then
    Visible := Owner.screen.visibleFrame
  else
    Visible := NSScreen.mainScreen.visibleFrame;

  Width := Math.Max(80, ButtonRect.size.width);
  ListHeight := Math.Min(240, Length(E^.Properties.Items) * RowH);
  ListHeight := Math.Min(ListHeight, Visible.size.height / 2);
  Below := ButtonRect.origin.y - Visible.origin.y - 2 * Pad - 2;
  Above := Visible.origin.y + Visible.size.height -
    (ButtonRect.origin.y + ButtonRect.size.height) - 2 * Pad - 2;

  PanelRect.size.width := Width;
  if (ListHeight <= Below) or (Below >= Above) then begin
    ListHeight := Math.Max(RowH, Math.Min(ListHeight, Below));
    PanelRect.size.height := ListHeight + 2 * Pad;
    PanelRect.origin.y := ButtonRect.origin.y - 2 - PanelRect.size.height;
  end else begin
    ListHeight := Math.Max(RowH, Math.Min(ListHeight, Above));
    PanelRect.size.height := ListHeight + 2 * Pad;
    PanelRect.origin.y := ButtonRect.origin.y + ButtonRect.size.height + 2;
  end;
  PanelRect.origin.x := Math.Max(Visible.origin.x, Math.Min(ButtonRect.origin.x,
    Visible.origin.x + Visible.size.width - Width));

  Panel := TTopazCocoaComboPanel.alloc.initWithContentRect_styleMask_backing_defer(
    PanelRect, NSBorderlessWindowMask, NSBackingStoreBuffered, False);
  Panel.setReleasedWhenClosed(False);
  Panel.setOpaque(False);
  Panel.setBackgroundColor(NSColor.clearColor);
  Panel.setHasShadow(True);
  Panel.setLevel(NSPopUpMenuWindowLevel);
  Panel.setAcceptsMouseMovedEvents(True);
  Panel.setHidesOnDeactivate(True);
  if weNoAnimations in E^.Window^.Effects then
    Panel.setAnimationBehavior(NSWindowAnimationBehaviorNone)
  else
    Panel.setAnimationBehavior(NSWindowAnimationBehaviorUtilityWindow);

  Background := TTopazCocoaComboBackground.alloc.initWithFrame(
    NSMakeRect(0, 0, PanelRect.size.width, PanelRect.size.height));
  Background.setAutoresizingMask(NSViewWidthSizable or NSViewHeightSizable);
  Panel.setContentView(Background);
  Background.release;

  Scroll := TTopazCocoaScrollView.alloc.initWithFrame(
    NSMakeRect(0, Pad, Width, ListHeight));
  Table := TTopazCocoaComboTable.alloc.initWithFrame(NSMakeRect(0, 0, Width, ListHeight));
  Table.Popup := Self;
  Table.setHeaderView(nil);
  Table.setRowHeight(RowH);
  Table.setIntercellSpacing(NSMakeSize(0, 0));
  Table.setBackgroundColor(NSColor.clearColor);
  Table.setFocusRingType(NSFocusRingTypeNone);
  Column := NSTableColumn.alloc.initWithIdentifier(NSSTR('item'));
  Column.setWidth(Width);
  Table.addTableColumn(Column);
  Column.release;
  Table.setDataSource(Table);

  Scroll.setDrawsBackground(False);
  Scroll.setDocumentView(Table);
  Scroll.setHasVerticalScroller(True);
  Scroll.setHasHorizontalScroller(False);
  Scroll.setBorderType(NSNoBorder);
  Scroll.setAutoresizingMask(NSViewWidthSizable or NSViewHeightSizable);
  Background.addSubview(Scroll);
  CocoaStyleScrollbars(Scroll, E);
  Table.reloadData;
  Table.release;
  Scroll.release;

  if (E^.Properties.SelectedIndex >= 0) and
    (E^.Properties.SelectedIndex < Length(E^.Properties.Items)) then begin
    Table.selectRowIndexes_byExtendingSelection(
      NSIndexSet.indexSetWithIndex(E^.Properties.SelectedIndex), False);
    Table.scrollRowToVisible(E^.Properties.SelectedIndex);
  end;

  PopupPanel := Panel;
  PopupScroll := Scroll;
  PopupDone := False;
  PopupCommitIndex := -1;
  retain;
  try
    Owner.addChildWindow_ordered(Panel, NSWindowAbove);
    Panel.orderFront(nil);
    Scroll.Animation.Reveal;
    Scroll.animateScrollbars;
    if initialEvent <> nil then
      Table.keyDown(initialEvent);

    while not PopupDone do begin
      Pool := NSAutoreleasePool.alloc.init;
      try
        Event := NSApp.nextEventMatchingMask_untilDate_inMode_dequeue(
          NSAnyEventMask, NSDate.dateWithTimeIntervalSinceNow(0.05),
          NSEventTrackingRunLoopMode, True);
        if not NSApp.isActive or not Owner.isVisible or (PopupPanel = nil) then
          PopupDone := True
        else if Event <> nil then
          case Event.type_ of
            NSLeftMouseDown, NSRightMouseDown, NSOtherMouseDown:
              if Event.window = Panel then
                NSApp.sendEvent(Event)
              else
                PopupDone := True;
            NSMouseMoved, NSLeftMouseDragged:
              if Event.window = Panel then begin
                Row := Table.rowAtPoint(Table.convertPoint_fromView(
                  Event.locationInWindow, nil));
                if (Row >= 0) and (Row <> Table.selectedRow) then
                  Table.selectRowIndexes_byExtendingSelection(
                    NSIndexSet.indexSetWithIndex(Row), False);
                NSApp.sendEvent(Event);
              end;
            NSScrollWheel:
              if Event.window = Panel then
                NSApp.sendEvent(Event);
            NSKeyDown:
              if (Event.modifierFlags and NSCommandKeyMask) <> 0 then
                PopupDone := True
              else
                Table.keyDown(Event);
            NSKeyUp, NSFlagsChanged: ;
            else
              NSApp.sendEvent(Event);
          end;
        NSApp.updateWindows;
      finally
        Pool.release;
      end;
    end;

    CommitIndex := PopupCommitIndex;
    if PopupPanel <> nil then
      closeScrollPopover;

    E := ElementPtr;
    if (CommitIndex >= 0) and (E <> nil) and (CommitIndex < Length(E^.Properties.Items)) then begin
      selectItemAtIndex(CommitIndex);
      ActionTarget := TTopazCocoaActionTarget(E^.Base.Metadata);
      if ActionTarget <> nil then
        ActionTarget.activated(Self);
    end;
  finally
    release;
  end;
end;

procedure TTopazCocoaPopUpView.performClick(sender: id);
begin
  if PopupPanel <> nil then
    PopupDone := True
  else
    runDropdown(nil);
end;

procedure TTopazCocoaPopUpView.mouseDown(theEvent: NSEvent);
begin
  performClick(Self);
end;

procedure TTopazCocoaPopUpView.keyDown(theEvent: NSEvent);
begin
  case theEvent.keyCode of
    53: if PopupPanel <> nil then
      PopupDone := True;
    48: inherited keyDown(theEvent);
    36, 49, 76, 125, 126: performClick(Self);
    else
      runDropdown(theEvent);
  end;
end;
