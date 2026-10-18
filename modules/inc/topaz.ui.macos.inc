{ macOS Cocoa UI }

const
  NSWindowTitleVisible = 0;
  NSWindowTitleHidden = 1;

  NSWindowCloseButton = 0;
  NSWindowMiniaturizeButton = 1;
  NSWindowZoomButton = 2;
  NSWindowToolbarButton = 3;
  NSWindowDocumentIconButton = 4;
  NSWindowDocumentVersionsButton = 6;

  NSWindowStyleMaskBorderless = 0;
  NSWindowStyleMaskTitled = 1;
  NSWindowStyleMaskClosable = 2;
  NSWindowStyleMaskMiniaturizable = 4;
  NSWindowStyleMaskResizable = 8;
  NSWindowStyleMaskTexturedBackground = 256;
  NSWindowStyleMaskUnifiedTitleAndToolbar = 4096;
  NSWindowStyleMaskFullScreen = 16384;
  NSWindowStyleMaskFullSizeContentView = 32768;
  NSWindowStyleMaskUtilityWindow = 16;
  NSWindowStyleMaskDocModalWindow = 64;
  NSWindowStyleMaskNonactivatingPanel = 128;

  NSVisualEffectMaterialSidebar = 7;

  TOPAZ_WND_BORDER_STYLES: array[TTopazUIWindowBorderStyle] of NSUInteger = (
    NSWindowStyleMaskTitled or NSWindowStyleMaskClosable,
    NSWindowStyleMaskTitled or NSWindowStyleMaskClosable,
    NSWindowStyleMaskTitled or NSWindowStyleMaskClosable or NSWindowStyleMaskUtilityWindow,
    NSWindowStyleMaskBorderless
  );

var
  MainPool: NSAutoreleasePool = nil;
  MainMenu: NSMenu = nil;

function UnicodeStringToNSString(const S: UnicodeString): NSString;
var
  UTF8Str: UTF8String;
begin
  UTF8Str := UTF8Encode(S);
  Result := NSString.alloc.initWithUTF8String(PAnsiChar(UTF8Str)).autorelease;
end;

function TopazToNSRect(ALeft, ATop, ARight, ABottom: CGFloat; AParentHeight: CGFloat = -1): NSRect;
begin
  Result.origin.x := ALeft;
  Result.origin.y := AParentHeight - ABottom - 2 * ATop;
  Result.size.width := ARight - ALeft;
  Result.size.height := ABottom - ATop;
end;

function NSMakeScaledRect(a: PTopazUIWindow; x, y, w, h: CGFloat; ph: CGFloat = -1): NSRect;
begin
  Result := TopazToNSRect(
    a^.ScaleValue(x), a^.ScaleValue(y), a^.ScaleValue(w), a^.ScaleValue(h), ph
  );
end;

function NSPointInRect(APoint: NSPoint; ARect: NSRect): Boolean;
begin
  Result := (APoint.x >= ARect.origin.x) and (APoint.x < ARect.origin.x + ARect.size.width)
    and (APoint.y >= ARect.origin.y) and (APoint.y < ARect.origin.y + ARect.size.height);
end;

function TopazToNSColor(AColor: TTopazUIColor): NSColor;
begin          
  Result := NSColor.colorWithCalibratedRed_green_blue_alpha(
    (AColor shr 24) / 255,
    ((AColor shr 16) and $FF) / 255,
    ((AColor shr 8) and $FF) / 255,
    (AColor and $FF) / 255
  ).autorelease;
end;

function DescaleValue(AWindow: NSWindow; AValue: Double): Double;
begin
  Result := AValue / AWindow.backingScaleFactor;
end;

type

  { TTopazAppDelegate }

  TTopazAppDelegate = objcclass(NSObject, NSApplicationDelegateProtocol)
  public
    function applicationShouldTerminateAfterLastWindowClosed(sender: NSApplication): Boolean; message 'applicationShouldTerminateAfterLastWindowClosed:';
  end;

  { TTopazAppDelegate }

  function TTopazAppDelegate.applicationShouldTerminateAfterLastWindowClosed(
    sender: NSApplication): Boolean;
  begin
    Result := False;
  end;

procedure InitializeUI;
var
  AppMenuItem: NSMenuItem;
  AppMainMenu: NSMenu;
  CustomView: NSView;
  Btn1, Btn2: NSButton;
  ViewItem, mi: NSMenuItem;
  CustomMenu: NSMenu;
begin
  FinalizeUI;
  MainPool := NSAutoreleasePool.alloc.init;

  MainMenu := NSMenu.alloc.init.autorelease;
  AppMenuItem := NSMenuItem.alloc.init.autorelease;
  MainMenu.addItem(AppMenuItem);
  AppMainMenu := NSMenu.alloc.init.autorelease;
  AppMenuItem.setSubmenu(AppMainMenu);

  NSApplication.sharedApplication.setDelegate(TTopazAppDelegate.alloc.init);

  mi := NSMenuItem.alloc.init;
  AppMainMenu.addItem(mi);
  ViewItem := NSMenuItem.alloc.initWithTitle_action_keyEquivalent(NSStr(''), nil, NSStr(''));
  CustomView := NSView.alloc.initWithFrame(NSMakeRect(0, 0, 200, 30));
  Btn1 := NSButton.alloc.initWithFrame(NSMakeRect(10, 3, 80, 24));
  Btn1.setTitle(NSStr('Button 1'));
  Btn2 := NSButton.alloc.initWithFrame(NSMakeRect(110, 3, 80, 24));
  Btn2.setTitle(NSStr('Button 2'));
  CustomView.addSubview(Btn1);
  CustomView.addSubview(Btn2);
  ViewItem.setView(CustomView);
  CustomMenu := NSMenu.alloc.initWithTitle(NSStr('Custom Controls'));
  CustomMenu.addItem(ViewItem);
  mi.setSubmenu(CustomMenu);
end;

procedure FinalizeUI;
begin
  if Assigned(MainPool) then begin
    MainPool.release;
    MainPool := nil;
  end;
end;

type

  { TTopazCocoaWindowMetadata }

  TTopazCocoaWindowMetadata = packed record
  public
    EffectView: NSVisualEffectView;
  public
    procedure Init;
    procedure Detach;
  end;

  PTopazCocoaWindowMetadata = ^TTopazCocoaWindowMetadata;

  { TTopazCocoaWindowContentView }

  TTopazCocoaWindowContentView = objcclass(NSView)
  public
    function acceptsFirstResponder: Boolean; message 'acceptsFirstResponder'; override;
    function acceptsTouchEvents: ObjCBOOL; message'acceptsTouchEvents'; override;
    procedure drawRect(dirtyRect: NSRect); message 'drawRect:'; override;
    function wantsLayer: ObjCBOOL; message 'wantsLayer'; override;

    procedure mouseMoved(theEvent: NSEvent); message 'mouseMoved:'; override;
  end;

  { TTopazCocoaWindow }

  TTopazCocoaWindow = objcclass(NSWindow)
  public
    TopazWindowPtr: Pointer;
  public
    procedure setFrameOrigin(aPoint: NSPoint); message'setFrameOrigin:'; override;
  end;

  { TTopazCocoaPanelWindow }

  TTopazCocoaPanelWindow = objcclass(NSPanel)
  public
    TopazWindowPtr: Pointer;
  public
    procedure setFrameOrigin(aPoint: NSPoint); message'setFrameOrigin:'; override;
  end;

  { TTopazCocoaWindowHelper }

  TTopazCocoaWindowHelper = class
  public
    class function IsTopazWindow(AWindow: NSWindow): Boolean; static;
    class function GetTopazWindow(AWindow: NSWindow): Pointer; static;
  end;

  { TTopazCocoaWindowDelegate }

  TTopazCocoaWindowDelegate = objcclass(NSObject, NSWindowDelegateProtocol)
  public
    function windowShouldClose(sender: id): ObjCBOOL; message 'windowShouldClose:';
    procedure windowWillClose(notification: NSNotification); message 'windowWillClose:';
    procedure windowDidResize(notification: NSNotification); message 'windowDidResize:';
    procedure windowDidMove(notification: NSNotification); message 'windowDidMove:';
  end;

  { TTopazCocoaViewHelper }

  TTopazCocoaViewHelper = objccategory(NSView)
    function isTopazView: ObjCBOOL; message 'isTopazView';
  end;

{ TTopazCocoaWindowMetadata }

procedure TTopazCocoaWindowMetadata.Init;
begin
  EffectView := NSVisualEffectView.alloc.init.autorelease;
  EffectView.setBlendingMode(NSVisualEffectBlendingModeBehindWindow);
end;

procedure TTopazCocoaWindowMetadata.Detach;
begin
  EffectView.removeFromSuperview;
end;

{ Cocoa Base Events }

function CocoaBaseEventPaint(AView: NSView; ARect: NSRect): Boolean;
//var
//  WndPtr: PTopazUIControl;
begin
  Result := Assigned(AView) and AView.isTopazView;

  if not Result then
    exit;

  //WndPtr := AView.getTopazControl;

  //if not Assigned(WndPtr) then
  //  exit(false);

  //Result :=
end;

{ TTopazCocoaWindowContentView }

function TTopazCocoaWindowContentView.acceptsFirstResponder: Boolean;
begin
  Result := True;
end;

function TTopazCocoaWindowContentView.acceptsTouchEvents: ObjCBOOL;
begin
  Result := True;
end;

procedure TTopazCocoaWindowContentView.drawRect(dirtyRect: NSRect);
const
  BORDER_RADIUSES: array[TTopazUIWindowBorderStyle] of CGFloat = (
    14, 14, 10, 0  // 10, 10, 8, 0
  );
var
  WndPtr: PTopazUIWindow;
  path: NSBezierPath;
  bradius: CGFloat;
begin
  inherited drawRect(dirtyRect);

  WndPtr :=  TTopazCocoaWindowHelper.getTopazWindow(window);

  if not Assigned(WndPtr) or (WndPtr^.Border.Style = wbsPlain) or (window.styleMask and NSFullScreenWindowMask <> 0) then
    exit;

  if WndPtr^.Titlebar.Visible then begin
    TopazToNSColor(WndPtr^.Titlebar.Color).setFill;
    path := NSBezierPath.bezierPathWithRect(TopazToNSRect(
      0, 0,
      NSWidth(window.contentView.frame),
      NSHeight(window.contentView.frame) - NSHeight(window.contentLayoutRect),
      superview.frame.size.height
    ));
    path.fill;
  end;

  bradius := window.backingScaleFactor * BORDER_RADIUSES[WndPtr^.Border.Style];
  TopazToNSColor(WndPtr^.Border.Color).setStroke;

  path := NSBezierPath.bezierPathWithRoundedRect_xRadius_yRadius(window.contentView.frame, bradius, bradius);
  path.setLineWidth(2 * window.backingScaleFactor);
  path.stroke;
end;

function TTopazCocoaWindowContentView.wantsLayer: ObjCBOOL;
begin
  Result := true;
end;

procedure TTopazCocoaWindowContentView.mouseMoved(theEvent: NSEvent);
var
  WndPtr: PTopazUIWindow;
  pt: NSPoint;
  wrect: NSRect;
  titleheight: CGFloat;
  EventEx: TTopazUIEvent;
begin
  WndPtr := TTopazCocoaWindowHelper.getTopazWindow(window);
  pt := NSMakePoint(theEvent.locationInWindow.x, bounds.size.height - theEvent.locationInWindow.y);
  wrect := frame;
  titleheight := NSHeight(window.contentView.frame) - NSHeight(window.contentLayoutRect);

  if not Assigned(WndPtr) then begin
    inherited mouseMoved(theEvent);
    exit;
  end;

  if WndPtr^.Titlebar.Visible then begin
    pt.y -= titleheight;
    wrect.size.height -= titleheight;
  end;

  if not NSPointInRect(pt, wrect) then begin
    inherited mouseMoved(theEvent);
    exit;
  end;

  WndPtr^.MousePosition := TPoint.Create(Round(pt.x), Round(pt.y));

  EventEx := TTopazUIEvent.Create(uieMouseMove, WndPtr);
  EventEx.LocalPosition := WndPtr^.MousePosition;
  EventEx.GlobalPosition := TPoint.Create(Round(theEvent.mouseLocation.x), Round(window.screen.frame.size.height - theEvent.mouseLocation.y));

  if not WndPtr^.Base.SendEvent(EventEx) then
    inherited mouseMoved(theEvent);
end;

{ TTopazCocoaWindow }

procedure TTopazCocoaWindow.setFrameOrigin(aPoint: NSPoint);
var
  WndPtr: PTopazUIWindow;
  EventEx: TTopazUIEvent;
begin
  inherited setFrameOrigin(aPoint);

  if not Assigned(TopazWindowPtr) then
    exit;

  WndPtr := TopazWindowPtr;
  EventEx := TTopazUIEvent.Create(uieMoving, WndPtr);
  EventEx.GlobalPosition := TPoint.Create(Round(frame.origin.x), Round(screen.frame.size.height - frame.origin.y));
  WndPtr^.Base.SendEvent(EventEx);
end;

{ TTopazCocoaPanelWindow }

procedure TTopazCocoaPanelWindow.setFrameOrigin(aPoint: NSPoint);
var
  WndPtr: PTopazUIWindow;
  EventEx: TTopazUIEvent;
begin
  inherited setFrameOrigin(aPoint);

  if not Assigned(TopazWindowPtr) then
    exit;

  WndPtr := TopazWindowPtr;
  EventEx := TTopazUIEvent.Create(uieMoving, WndPtr);
  EventEx.GlobalPosition := TPoint.Create(Round(frame.origin.x), Round(screen.frame.size.height - frame.origin.y));
  WndPtr^.Base.SendEvent(EventEx);
end;

{ TTopazCocoaWindowHelper }

class function TTopazCocoaWindowHelper.IsTopazWindow(AWindow: NSWindow): Boolean
  ;
begin
  Result := AWindow.isKindOfClass(TTopazCocoaWindow) or AWindow.isKindOfClass(TTopazCocoaPanelWindow);
end;

class function TTopazCocoaWindowHelper.GetTopazWindow(AWindow: NSWindow):
  Pointer;
var
  obj: NSObject;
begin
  obj := NSObject(AWindow);

  if obj.isKindOfClass(TTopazCocoaWindow) then
    Result := TTopazCocoaWindow(obj).TopazWindowPtr
  else if obj.isKindOfClass(TTopazCocoaPanelWindow) then
    Result := TTopazCocoaPanelWindow(obj).TopazWindowPtr;
end;

{ TTopazCocoaWindowDelegate }

function TTopazCocoaWindowDelegate.windowShouldClose(sender: id): ObjCBOOL;
var
  should: Boolean absolute Result;
  WndPtr: PTopazUIWindow;
begin
  should := true;
  WndPtr := TTopazCocoaWindowHelper.getTopazWindow(NSWindow(sender));

  if not Assigned(WndPtr) then
    exit;

  WndPtr^.Base.SendEvent(TTopazUIEvent.Create(uieCloseQuery, WndPtr, @should));
end;

procedure TTopazCocoaWindowDelegate.windowWillClose(notification: NSNotification
  );
var
  WindowObject: NSWindow;
  WndPtr: PTopazUIWindow;
begin
  WindowObject := NSWindow(notification.object_);

  if WindowObject.styleMask and NSFullScreenWindowMask <> 0 then
    WindowObject.toggleFullScreen(WindowObject);

  WndPtr := TTopazCocoaWindowHelper.getTopazWindow(WindowObject);

  if not Assigned(WndPtr) or not Assigned(WndPtr^.Application) then
    exit;

  WndPtr^.Application^.RemoveWindow(WndPtr);
end;

procedure TTopazCocoaWindowDelegate.windowDidResize(notification: NSNotification
  );
var
  WindowObject: NSWindow;
  WndPtr: PTopazUIWindow;
  EventEx: TTopazUIEvent;
begin
  WindowObject := NSWindow(notification.object_);
  WndPtr := TTopazCocoaWindowHelper.getTopazWindow(WindowObject);

  if not Assigned(WndPtr) then
    exit;

  WndPtr^.Base.Box.Width := Round(DescaleValue(WindowObject, WindowObject.frame.size.width));
  WndPtr^.Base.Box.Height := Round(DescaleValue(WindowObject, WindowObject.frame.size.height));

  EventEx := TTopazUIEvent.Create(uieResized, WndPtr);
  EventEx.Dimensions := TPoint.Create(WndPtr^.Base.Box.Width, WndPtr^.Base.Box.Height);
  WndPtr^.Base.SendEvent(EventEx);
end;

procedure TTopazCocoaWindowDelegate.windowDidMove(notification: NSNotification);
var
  WindowObject: NSWindow;
  WndPtr: PTopazUIWindow;
  EventEx: TTopazUIEvent;
begin
  WindowObject := NSWindow(notification.object_);
  WndPtr := TTopazCocoaWindowHelper.getTopazWindow(WindowObject);

  if not Assigned(WndPtr) then
    exit;

  WndPtr^.Base.Box.Left := Round(DescaleValue(WindowObject, WindowObject.frame.origin.x));
  WndPtr^.Base.Box.Top := Round(DescaleValue(WindowObject, WindowObject.screen.frame.size.height - WindowObject.frame.size.height - WindowObject.frame.origin.y));

  EventEx := TTopazUIEvent.Create(uieMoved, WndPtr);
  EventEx.GlobalOrigin := TPoint.Create(WndPtr^.Base.Box.Left, WndPtr^.Base.Box.Top);
  EventEx.LocalOrigin := EventEx.GlobalOrigin;
  WndPtr^.Base.SendEvent(EventEx);
end;

{ TTopazCocoaViewHelper }

function TTopazCocoaViewHelper.isTopazView: ObjCBOOL;
begin
  Result := TTopazCocoaWindowHelper.isTopazWindow(window);
end;

{ Recreate Cocoa Window View }

procedure RecreateWnd(constref AWnd: PTopazUIWindow); inline;
{$define
  RecreateWnd_Window_Init_TEMPLATE := alloc.initWithContentRect_styleMask_backing_defer(
    NSMakeRect(AWnd^.Base.Box.Left, AWnd^.Base.Box.Top, AWnd^.Base.Box.Width, AWnd^.Base.Box.Height),
    TOPAZ_WND_BORDER_STYLES[AWnd^.Border.Style], NSBackingStoreBuffered, false
  )
}
var
  WindowObject: NSWindow;
begin
  if not Assigned(AWnd) then
    exit;

  if AWnd^.Base.Initialized then begin
    WindowObject := NSWindow(AWnd^.Base.Handle);

    if (WindowObject.isKindOfClass(TTopazCocoaWindow) and (AWnd^.Border.Style in [wbsNormal, wbsPlain]))
      or (WindowObject.isKindOfClass(TTopazCocoaPanelWindow) and (AWnd^.Border.Style in [wbsDialog, wbsUtility])) then
        exit;

    NSWindow(AWnd^.Base.Handle).setDelegate(nil);
    PTopazCocoaWindowMetadata(AWnd^.Base.Metadata)^.Detach;

    AWnd^.Done;

    New(PTopazCocoaWindowMetadata(AWnd^.Base.Metadata));
    PTopazCocoaWindowMetadata(AWnd^.Base.Metadata)^.Init;
  end;

  if AWnd^.Border.Style in [wbsNormal, wbsPlain] then begin
    AWnd^.Base.Handle := TTopazUIHandle(TTopazCocoaWindow.RecreateWnd_Window_Init_TEMPLATE);
    TTopazCocoaWindow(AWnd^.Base.Handle).TopazWindowPtr := AWnd;
  end else begin
    AWnd^.Base.Handle := TTopazUIHandle(TTopazCocoaPanelWindow.RecreateWnd_Window_Init_TEMPLATE);
    TTopazCocoaPanelWindow(AWnd^.Base.Handle).TopazWindowPtr := AWnd;
  end;

  if not Assigned(AWnd^.Base.Metadata) then begin
    New(PTopazCocoaWindowMetadata(AWnd^.Base.Metadata));
    PTopazCocoaWindowMetadata(AWnd^.Base.Metadata)^.Init;
  end;

  NSWindow(AWnd^.Base.Handle).setDelegate(TTopazCocoaWindowDelegate.alloc.init.autorelease);
  NSWindow(AWnd^.Base.Handle).setReleasedWhenClosed(true);
  NSWindow(AWnd^.Base.Handle).setContentView(TTopazCocoaWindowContentView.alloc.init.autorelease);
  NSWindow(AWnd^.Base.Handle).setAcceptsMouseMovedEvents(true);
  //NSWindow(AWnd^.Base.Handle).setCollectionBehavior(NSWindowCollectionBehaviorCanJoinAllSpaces);

  if Assigned(AWnd^.Parent) then
    NSWindow(AWnd^.Base.Handle).setParentWindow(NSWindow(AWnd^.Parent^.Base.Handle));

  AWnd^.Base.SendEvent(TTopazUIEvent.Create(uieCreate, AWnd));
end;

{ TTopazUIContextMenu }

procedure TTopazUIContextMenu.Init;
begin

end;

procedure TTopazUIContextMenu.Done;
begin

end;

procedure TTopazUIContextMenu.Rebuild;
begin

end;

procedure TTopazUIContextMenu.Show(AHandle: TTopazUIHandle; X, Y: SizeInt);
begin

end;

{ TTopazUIWindow }

procedure TTopazUIWindow.Init(ASelf: PTopazUIWindow;
  AApplication: PTopazUIApplication; AParent: PTopazUIWindow);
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

  RecreateWnd(ASelf);
  Update(wupAll);
end;

procedure TTopazUIWindow.Done;
begin
  if Assigned(Base.Metadata) then
    Dispose(PTopazCocoaWindowMetadata(Base.Metadata));
  Base.Metadata := nil;

  if not Base.Initialized then
    exit;

  Base.SendEvent(TTopazUIEvent.Create(uieDestroy, @Self));

  NSWindow(Base.Handle).close;
end;

procedure TTopazUIWindow.Update(AParts: TTopazUIWindowUpdateParts);

  procedure UpdateTitlebarAndBorders; inline;
  var
    wndmask: NSUInteger = 0;
  begin
    RecreateWnd(@Self);

    wndmask := TOPAZ_WND_BORDER_STYLES[Border.Style] or NSWindowStyleMaskFullSizeContentView;

    if Titlebar.Buttons <> [] then begin
      wndmask := wndmask or NSWindowStyleMaskClosable;

      if wtbMinimize in Titlebar.Buttons then
        wndmask := wndmask or NSWindowStyleMaskMiniaturizable;
    end;

    if Resizeable then
      wndmask := wndmask or NSWindowStyleMaskResizable;

    NSWindow(Base.Handle).setStyleMask(wndmask);

    if Titlebar.Buttons <> [] then begin
      NSWindow(Base.Handle).standardWindowButton(NSWindowCloseButton).setEnabled(wtbClose in Titlebar.Buttons);

      if Titlebar.Buttons = [wtbClose] then
        NSWindow(Base.Handle).standardWindowButton(NSWindowMiniaturizeButton).setHidden(true)
      else
        NSWindow(Base.Handle).standardWindowButton(NSWindowMiniaturizeButton).setEnabled(wtbMinimize in Titlebar.Buttons);

      NSWindow(Base.Handle).standardWindowButton(NSWindowZoomButton).setHidden(not (wtbZoom in Titlebar.Buttons));
    end;
  end;

  procedure UpdateBoxBounds; inline;
  begin
    NSWindow(Base.Handle).setFrame_display_animate(
      NSMakeScaledRect(
        @Self,
        Base.Box.Left + Base.Box.Margins.Left,
        Base.Box.Top + Base.Box.Margins.Top,
        Base.Box.Width - Base.Box.Margins.Right,
        Base.Box.Height - Base.Box.Margins.Bottom,
        NSWindow(Base.Handle).screen.frame.size.height
      ),
      true, true
    );
  end;

  procedure UpdateBoxPadding; inline;
  begin

  end;

  procedure UpdateTitle; inline;
  begin
    NSWindow(Base.Handle).setTitle(UnicodeStringToNSString(Titlebar.Title));
  end;

  procedure UpdateTitlebar; inline;
  begin
    NSWindow(Base.Handle).setTitlebarAppearsTransparent(true);
    NSWindow(Base.Handle).setTitleVisibility(Ord(not Titlebar.Visible));
  end;

  procedure UpdateColor; inline;
  begin
    NSWindow(Base.Handle).setBackgroundColor(TopazToNSColor(Color));
  end;

  procedure UpdateEffects; //inline;
  var
    effectview: NSVisualEffectView;
    effectadded: Boolean;
  begin
    if weDark in Effects then
      NSWindow(Base.Handle).setAppearance(NSAppearance.alloc.appearanceNamed(NSAppearanceNameVibrantDark).autorelease)
    else
      NSWindow(Base.Handle).setAppearance(NSAppearance.alloc.appearanceNamed(NSAppearanceNameVibrantLight).autorelease);

    NSWindow(Base.Handle).setTitlebarAppearsTransparent(weBlur in Effects);

    if Assigned(Base.Metadata) then begin
      effectview := PTopazCocoaWindowMetadata(Base.Metadata)^.EffectView;
      effectadded := NSWindow(Base.Handle).contentView.doesContain(effectview);
      if weBlur in Effects then begin
        if not effectadded then begin
          NSWindow(Base.Handle).contentView.addSubview_positioned_relativeTo(effectview, NSWindowAbove, NSWindow(Base.Handle).contentView);
          effectview.setFrame(NSWindow(Base.Handle).contentView.frame);
          effectview.setAutoresizingMask(NSViewWidthSizable or NSViewHeightSizable or NSViewMinXMargin or NSViewMinYMargin or NSViewMaxXMargin or NSViewMaxYMargin);
        end;
      end else if effectadded then
        effectview.removeFromSuperview;
    end;

    NSWindow(Base.Handle).setHasShadow((weShadow in Effects) or (Border.Style <> wbsPlain));
  end;

  procedure UpdateOpacity; inline;
  var
    opval: CGFloat = 1;
  begin
    if Opacity < 255 then
      opval := Opacity / 255;

    NSWindow(Base.Handle).setAlphaValue(opval);
  end;

begin
  if not Base.Initialized then
    exit;

  if [wupBorderStyle, wupTitlebarButtons, wupResizeable, wupEffects] * AParts <> [] then
    UpdateTitlebarAndBorders;

  if wupBoxBounds in AParts then
    UpdateBoxBounds;

  if wupBoxPadding in AParts then
    UpdateBoxPadding;

  if wupTitle in AParts then
    UpdateTitle;

  if wupEffects in AParts then
    UpdateEffects;

  if [wupTitlebarColor, wupTitlebarVisibility] * AParts <> [] then
    UpdateTitlebar;

  if wupColor in AParts then
    UpdateColor;

  if wupOpacity in AParts then
    UpdateOpacity;
end;

procedure TTopazUIWindow.Center(ARelativeToParent: Boolean);
var
  ParentFrame, ChildFrame: NSRect;
begin
  if ARelativeToParent and Assigned(Parent) then begin
    ParentFrame := NSWindow(Parent^.Base.Handle).frame;
    ChildFrame := NSWindow(Base.Handle).frame;

    NSWindow(Base.Handle).setFrameOrigin(NSMakePoint(
      NSMidX(parentFrame) - (childFrame.size.width / 2),
      NSMidY(parentFrame) - (childFrame.size.height / 2)
    ));
  end else NSWindow(Base.Handle).center;
end;

procedure TTopazUIWindow.Show;
begin
  NSWindow(Base.Handle).makeKeyAndOrderFront(nil);
  NSWindow(Base.Handle).orderFrontRegardless;
end;

function TTopazUIWindow.ScaleValue(AValue: Double): Double;
begin
  Result := AValue;

  if Base.Initialized then
    Result := NSWindow(Base.Handle).backingScaleFactor * AValue
  else if Assigned(Application) then
    Result := Application^.ScaleValue(AValue);
end;

type

  { TTopazCocoaApplication }

  TTopazCocoaApplication = objcclass(NSApplication)

  end;

{ TTopazUIApplication }

procedure TTopazUIApplication.Init;
begin
  Animations := TTopazUIAnimationManager.Create;

  Terminated := False;

  NSApp := TTopazCocoaApplication.sharedApplication;
  NSApp.setActivationPolicy(NSApplicationActivationPolicyRegular);
  NSApp.activateIgnoringOtherApps(true);
  NSApp.setMainMenu(MainMenu);

  PPI := Round(NSScreen.mainScreen.backingScaleFactor * 96);
end;

procedure TTopazUIApplication.Done;
begin
  Animations.Free;
  ClearWindows;
  NSApp.setMainMenu(nil);
end;

function GetsEvent(out event: NSEvent): Boolean; inline;
begin
  event := NSApp.nextEventMatchingMask_untilDate_inMode_dequeue(
    NSAnyEventMask,
    NSDate.distantFuture,
    NSDefaultRunLoopMode,
    true
  );
  Result := Assigned(event);
  Animations.Update;
end;

procedure TTopazUIApplication.Run;
var
  event: NSEvent;
begin
  Terminated := False;
  while not Terminated and GetsEvent(event) do begin
    if Length(Windows) < 1 then
      break;

    NSApp.sendEvent(event);
    NSApp.updateWindows;
  end;

  Terminated := true;
end;

procedure TTopazUIApplication.UpdateEvents;
var
  event: NSEvent;
begin
  if Terminated and GetsEvent(event) then begin
    NSApp.sendEvent(event);
    NSApp.updateWindows;
  end;
end;
