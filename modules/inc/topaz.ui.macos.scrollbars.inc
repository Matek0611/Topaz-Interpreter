type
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

  TTopazCocoaScrollView = objcclass(NSScrollView)
  public
    ElementPtr: PTopazUIElement;
    Animation: TTopazUIScrollbarAnimation;
    AnimationPending: Boolean;
    procedure tile; override;
    procedure reflectScrolledClipView(aClipView: NSClipView); override;
    procedure animateScrollbars; message 'topazAnimateScrollbars';
    procedure scrollbarTick; message 'topazScrollbarTick';
    procedure stopScrollbars; message 'topazStopScrollbars';
  end;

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
  if W = nil then exit;
  P := convertPoint_fromView(aPoint, superview);
  E := W^.HitTestElements(P.x, P.y);
  if E = nil then exit;
  Origin := E^.AbsoluteOrigin;
  if (ElementScrollBar(E, True, Track, Thumb) and
    Track.Contains(P.x - Origin.X, P.y - Origin.Y)) or
    (ElementScrollBar(E, False, Track, Thumb) and
    Track.Contains(P.x - Origin.X, P.y - Origin.Y)) then Result := Self;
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
    if not E^.Properties.Visible or (E^.Properties.Style.Display = udNone) then exit;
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
        if E^.Properties.Control = ckTabView then Index := ChildIndex(E, Kids[J]);
        if IsLaidOut(E, Kids[J], Index) then Walk(Kids[J]);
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
  if W = nil then exit;
  CocoaBeginCanvas(bounds.size.height, W, Canvas, True);
  try
    for I := 0 to High(W^.Elements) do Walk(W^.Elements[I]);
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
    AView.addSubview_positioned_relativeTo(AView.ScrollbarOverlay, NSWindowAbove, nil);
    AView.ScrollbarOverlay.release;
  end else
    AView.addSubview_positioned_relativeTo(AView.ScrollbarOverlay, NSWindowAbove, nil);
  AView.ScrollbarOverlay.setNeedsDisplay(True);
end;

type
  TTopazCocoaScroller = objcclass(NSScroller)
  public
    Vertical, Pressed: Boolean;
    HoverTracking: NSTrackingArea;
    class function isCompatibleWithOverlayScrollers: ObjCBOOL; override;
    function isOpaque: ObjCBOOL; override;
    function isFlipped: ObjCBOOL; override;
    function rectForPart(partCode: NSScrollerPart): NSRect; override;
    function testPart(thePoint: NSPoint): NSScrollerPart; override;
    procedure drawRect(dirtyRect: NSRect); override;
    procedure mouseDown(theEvent: NSEvent); override;
    procedure updateTrackingAreas; override;
    procedure mouseEntered(theEvent: NSEvent); override;
    procedure mouseExited(theEvent: NSEvent); override;
  end;

class function TTopazCocoaScroller.isCompatibleWithOverlayScrollers: ObjCBOOL;
begin
  Result := True;
end;

function TTopazCocoaScroller.isOpaque: ObjCBOOL;
begin
  Result := False;
end;

function TTopazCocoaScroller.isFlipped: ObjCBOOL;
begin
  Result := True;
end;

function TTopazCocoaScroller.rectForPart(partCode: NSScrollerPart): NSRect;
var
  Track, Thumb, Part: TTopazUIRect;
  Size: Double;
begin
  Track := TTopazUIRect.Bounds(0, 0, bounds.size.width, bounds.size.height);
  ScrollbarGeometry(Track, Vertical, 1000000, knobProportion * 1000000,
    doubleValue * (1 - knobProportion) * 1000000, Track, Thumb);
  Part := Track;
  if Vertical then Size := Track.Width else Size := Track.Height;
  case partCode of
    NSScrollerKnob: Part := Thumb;
    NSScrollerKnobSlot:
      if Vertical then begin Part.Top += Size; Part.Bottom -= Size; end
      else begin Part.Left += Size; Part.Right -= Size; end;
    NSScrollerDecrementLine:
      if Vertical then Part.Bottom := Part.Top + Size
      else Part.Right := Part.Left + Size;
    NSScrollerIncrementLine:
      if Vertical then Part.Top := Part.Bottom - Size
      else Part.Left := Part.Right - Size;
    NSScrollerDecrementPage:
      if Vertical then begin Part.Top += Size; Part.Bottom := Thumb.Top; end
      else begin Part.Left += Size; Part.Right := Thumb.Left; end;
    NSScrollerIncrementPage:
      if Vertical then begin Part.Top := Thumb.Bottom; Part.Bottom -= Size; end
      else begin Part.Left := Thumb.Right; Part.Right -= Size; end;
    else exit(NSZeroRect);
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
    if NSPointInRect(P, rectForPart(Part)) then exit(Part);
  Result := NSScrollerNoPart;
end;

procedure TTopazCocoaScroller.drawRect(dirtyRect: NSRect);
var
  View: TTopazCocoaScrollView;
  Canvas: TTopazUIElementCanvas;
  Track, Thumb: TTopazUIRect;
  E: PTopazUIElement;
begin
  View := TTopazCocoaScrollView(enclosingScrollView);
  if View = nil then exit;
  E := View.ElementPtr;
  if E = nil then exit;
  Track := TTopazUIRect.Bounds(0, 0, bounds.size.width, bounds.size.height);
  ScrollbarGeometry(Track, Vertical, 1000000, knobProportion * 1000000,
    doubleValue * (1 - knobProportion) * 1000000, Track, Thumb);
  Canvas := Default(TTopazUIElementCanvas);
  CocoaBeginCanvas(bounds.size.height, E^.Window, Canvas, True);
  try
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
  View := TTopazCocoaScrollView(enclosingScrollView);
  Pressed := True;
  if View <> nil then begin
    View.Animation.Reveal;
    View.animateScrollbars;
  end;
  try
    inherited mouseDown(theEvent);
  finally
    Pressed := False;
    if View <> nil then View.animateScrollbars;
  end;
end;

procedure TTopazCocoaScroller.updateTrackingAreas;
begin
  inherited updateTrackingAreas;
  if HoverTracking <> nil then removeTrackingArea(HoverTracking);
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
  View := TTopazCocoaScrollView(enclosingScrollView);
  if View <> nil then begin
    View.Animation.Reveal;
    View.animateScrollbars;
  end;
end;

procedure TTopazCocoaScroller.mouseExited(theEvent: NSEvent);
begin
  mouseEntered(theEvent);
end;

procedure TTopazCocoaScrollView.tile;
var
  R, V, H: NSRect;
  Size: Double;
begin
  inherited tile;
  if ElementPtr = nil then exit;
  Size := ElementPtr^.Properties.Style.Scrollbar.Thickness;
  if not ElementPtr^.Properties.ScrollBars then Size := 0;
  R := contentView.frame;
  V := NSMakeRect(R.origin.x + R.size.width - Math.Min(Size, R.size.width),
    R.origin.y, Math.Min(Size, R.size.width), R.size.height);
  H := NSMakeRect(R.origin.x, R.origin.y, R.size.width, Math.Min(Size, R.size.height));
  if verticalScroller <> nil then begin
    verticalScroller.setFrame(V);
    verticalScroller.setHidden(not hasVerticalScroller or (Size = 0) or
      (verticalScroller.knobProportion >= 1));
  end;
  if horizontalScroller <> nil then begin
    horizontalScroller.setFrame(H);
    horizontalScroller.setHidden(not hasHorizontalScroller or (Size = 0) or
      (horizontalScroller.knobProportion >= 1));
  end;
end;

procedure TTopazCocoaScrollView.reflectScrolledClipView(aClipView: NSClipView);
begin
  inherited reflectScrolledClipView(aClipView);
  if ElementPtr = nil then exit;
  Animation.Reveal;
  animateScrollbars;
end;

procedure TTopazCocoaScrollView.animateScrollbars;
var
  Mouse: NSPoint;
  Hovered, Pressed: Boolean;
begin
  if AnimationPending then exit;
  if (ElementPtr = nil) or (window = nil) then exit;
  Mouse := convertPoint_fromView(window.mouseLocationOutsideOfEventStream, nil);
  Hovered := ((verticalScroller <> nil) and not verticalScroller.isHidden and
    NSPointInRect(Mouse, verticalScroller.frame)) or
    ((horizontalScroller <> nil) and not horizontalScroller.isHidden and
    NSPointInRect(Mouse, horizontalScroller.frame));
  Pressed := ((verticalScroller <> nil) and
    TTopazCocoaScroller(verticalScroller).Pressed) or
    ((horizontalScroller <> nil) and TTopazCocoaScroller(horizontalScroller).Pressed);
  if Animation.Advance(Hovered, Pressed,
    weNoAnimations in ElementPtr^.Window^.Effects) then begin
    verticalScroller.setAlphaValue(1);
    horizontalScroller.setAlphaValue(1);
    verticalScroller.setNeedsDisplay(True);
    horizontalScroller.setNeedsDisplay(True);
    AnimationPending := True;
    performSelector_withObject_afterDelay(objcselector('topazScrollbarTick'), nil, 1 / 60);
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
  if not AView.verticalScroller.isKindOfClass(TTopazCocoaScroller) then begin
    Scroller := TTopazCocoaScroller.alloc.initWithFrame(NSZeroRect);
    Scroller.Vertical := True;
    AView.setVerticalScroller(Scroller);
    Scroller.release;
    Scroller := TTopazCocoaScroller.alloc.initWithFrame(NSZeroRect);
    Scroller.Vertical := False;
    AView.setHorizontalScroller(Scroller);
    Scroller.release;
  end;
  AView.ElementPtr := AElement;
  AView.setScrollerStyle(NSScrollerStyleOverlay);
  AView.tile;
  AView.verticalScroller.setNeedsDisplay(True);
  AView.horizontalScroller.setNeedsDisplay(True);
  AView.animateScrollbars;
end;

type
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
  if Popup = nil then exit;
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
  Button: TTopazCocoaPopUpView;
begin
  Button := Popup;
  if Button = nil then exit;
  E := Button.ElementPtr;
  if (E = nil) or not E^.Properties.Enabled or (selectedRow < 0) or
    (selectedRow >= Length(E^.Properties.Items)) then exit;
  Button.selectItemAtIndex(selectedRow);
  Button.ScrollPopover.close;
  TTopazCocoaActionTarget(E^.Base.Metadata).activated(Button);
end;

procedure TTopazCocoaComboTable.mouseDown(theEvent: NSEvent);
begin
  inherited mouseDown(theEvent);
  if rowAtPoint(convertPoint_fromView(theEvent.locationInWindow, nil)) >= 0 then
    commitSelection;
end;

procedure TTopazCocoaComboTable.keyDown(theEvent: NSEvent);
begin
  case theEvent.keyCode of
    36, 76: commitSelection;
    53: if Popup <> nil then Popup.ScrollPopover.close;
    else inherited keyDown(theEvent);
  end;
end;

procedure TTopazCocoaPopUpView.closeScrollPopover;
begin
  if PopupScroll <> nil then begin
    TTopazCocoaComboTable(PopupScroll.documentView).Popup := nil;
    TTopazCocoaScrollView(PopupScroll).stopScrollbars;
  end;
  if ScrollPopover <> nil then begin
    ScrollPopover.setDelegate(nil);
    ScrollPopover.close;
    ScrollPopover.release;
    ScrollPopover := nil;
  end;
  PopupScroll := nil;
end;

procedure TTopazCocoaPopUpView.popoverDidClose(notification: NSNotification);
begin
  if PopupScroll <> nil then TTopazCocoaScrollView(PopupScroll).stopScrollbars;
end;

procedure TTopazCocoaPopUpView.performClick(sender: id);
var
  E: PTopazUIElement;
  Scroll: TTopazCocoaScrollView;
  Table: TTopazCocoaComboTable;
  Controller: NSViewController;
  Column: NSTableColumn;
  Width, Height: Double;
begin
  E := ElementPtr;
  if (E = nil) or not E^.Properties.Enabled or (Length(E^.Properties.Items) = 0) then exit;
  if (ScrollPopover <> nil) and ScrollPopover.isShown then begin
    closeScrollPopover;
    exit;
  end;
  closeScrollPopover;
  Width := Math.Max(80, bounds.size.width);
  Height := Math.Min(240, Length(E^.Properties.Items) * 24);
  if window.screen <> nil then Height := Math.Min(Height, window.screen.visibleFrame.size.height / 2);
  Scroll := TTopazCocoaScrollView.alloc.initWithFrame(NSMakeRect(0, 0, Width, Height));
  Table := TTopazCocoaComboTable.alloc.initWithFrame(NSMakeRect(0, 0, Width, Height));
  Controller := NSViewController.alloc.initWithNibName_bundle(nil, nil);
  try
    Table.Popup := Self;
    Table.setHeaderView(nil);
    Table.setRowHeight(24);
    Table.setIntercellSpacing(NSMakeSize(0, 0));
    Column := NSTableColumn.alloc.initWithIdentifier(NSSTR('item'));
    try
      Column.setWidth(Width);
      Table.addTableColumn(Column);
    finally
      Column.release;
    end;
    Table.setDataSource(Table);
    Scroll.setDocumentView(Table);
    Scroll.setHasVerticalScroller(True);
    Scroll.setHasHorizontalScroller(False);
    Scroll.setBorderType(NSNoBorder);
    CocoaStyleScrollbars(Scroll, E);
    Table.reloadData;
    if (E^.Properties.SelectedIndex >= 0) and
      (E^.Properties.SelectedIndex < Length(E^.Properties.Items)) then begin
      Table.selectRowIndexes_byExtendingSelection(
        NSIndexSet.indexSetWithIndex(E^.Properties.SelectedIndex), False);
      Table.scrollRowToVisible(E^.Properties.SelectedIndex);
    end;
    Controller.setView(Scroll);
    ScrollPopover := NSPopover.alloc.init;
    PopupScroll := Scroll;
    ScrollPopover.setDelegate(Self);
    ScrollPopover.setBehavior(NSPopoverBehaviorTransient);
    ScrollPopover.setAnimates(not (weNoAnimations in E^.Window^.Effects));
    ScrollPopover.setContentViewController(Controller);
    ScrollPopover.setContentSize(NSMakeSize(Width, Height));
    ScrollPopover.showRelativeToRect_ofView_preferredEdge(bounds, Self, NSMinYEdge);
    Scroll.window.makeFirstResponder(Table);
    Scroll.Animation.Reveal;
    Scroll.animateScrollbars;
  finally
    Controller.release;
    Table.release;
    Scroll.release;
  end;
end;

procedure TTopazCocoaPopUpView.mouseDown(theEvent: NSEvent);
begin
  performClick(Self);
end;

procedure TTopazCocoaPopUpView.keyDown(theEvent: NSEvent);
begin
  case theEvent.keyCode of
    53: closeScrollPopover;
    48: inherited keyDown(theEvent);
    36, 49, 76, 125, 126: performClick(Self);
    else begin
      performClick(Self);
      if PopupScroll <> nil then PopupScroll.documentView.keyDown(theEvent);
    end;
  end;
end;
