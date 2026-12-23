{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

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
  NSVisualEffectMaterialDefault = 0;
  NSVisualEffectMaterialMenuLook = 5;
  NSVisualEffectFollowsWindow = 0;
  NSVisualEffectAlwaysActive = 1;

  TOPAZ_WND_BORDER_STYLES: array[TTopazUIWindowBorderStyle] of NSUInteger = (
    NSWindowStyleMaskTitled or NSWindowStyleMaskClosable,
    NSWindowStyleMaskTitled or NSWindowStyleMaskClosable,
    NSWindowStyleMaskTitled or NSWindowStyleMaskClosable or NSWindowStyleMaskUtilityWindow,
    NSWindowStyleMaskBorderless
  );

var
  MainPool: NSAutoreleasePool = nil;
  CocoaMenuBar: NSMenu = nil;
  CocoaDockMenu: NSMenu = nil;
  CocoaDockTargets: NSMutableArray = nil;

function pthread_main_np: cint; cdecl; external 'c';
function TopazSetLocale(ACategory: cint; ALocale: PAnsiChar): PAnsiChar;
  cdecl; external 'c' name 'setlocale';

const
  TOPAZ_LC_ALL = 0;

type
  TTopazUICocoaCallKind = (
    uccApplicationInit, uccApplicationDone, uccApplicationRun,
    uccApplicationUpdateEvents, uccApplicationTerminate,
    uccWindowInit, uccWindowDone, uccWindowUpdate, uccWindowCenter,
    uccWindowShow, uccWindowShowRelative, uccWindowShowAtScreen, uccWindowFadeIn,
    uccWindowSetAnimationOpacity, uccWindowHide,
    uccWindowRequestAnimationFrame,
    uccApplicationSetName, uccApplicationApplyLanguage,
    uccApplicationSetIcon, uccApplicationPublishTasks,
    uccApplicationSetIconImage, uccWindowSetIconImage
  );

  { TTopazUICocoaCall }

  TTopazUICocoaCall = class
  public
    Kind: TTopazUICocoaCallKind;
    Application: PTopazUIApplication;
    Window: PTopazUIWindow;
    Parent: PTopazUIWindow;
    UpdateParts: TTopazUIWindowUpdateParts;
    RelativeToParent: Boolean;
    Value: UnicodeString;
    Image: TTopazUIGraphic;
    Anchor: PTopazUIElement;
    X, Y, AlternateX, AlternateY: Double;
    Duration: Integer;

    procedure Execute;
  end;

procedure RunCocoaCall(AKind: TTopazUICocoaCallKind;
  AApplication: PTopazUIApplication = nil; AWindow: PTopazUIWindow = nil;
  AParent: PTopazUIWindow = nil;
  AUpdateParts: TTopazUIWindowUpdateParts = [];
  ARelativeToParent: Boolean = False; const AValue: UnicodeString = '';
  AImage: TTopazUIGraphic = nil);
var
  Call: TTopazUICocoaCall;
begin
  Call := TTopazUICocoaCall.Create;
  try
    Call.Kind := AKind;
    Call.Application := AApplication;
    Call.Window := AWindow;
    Call.Parent := AParent;
    Call.UpdateParts := AUpdateParts;
    Call.RelativeToParent := ARelativeToParent;
    Call.Value := AValue;
    Call.Image := AImage;
    if pthread_main_np <> 0 then
      Call.Execute
    else
      TThread.Synchronize(nil, @Call.Execute);
  finally
    Call.Free;
  end;
end;

{ TTopazUICocoaCall }

procedure TTopazUICocoaCall.Execute;
begin
  case Kind of
    uccApplicationInit:
      Application^.Init;
    uccApplicationDone:
      Application^.Done;
    uccApplicationRun:
      Application^.Run;
    uccApplicationUpdateEvents:
      Application^.UpdateEvents;
    uccApplicationTerminate:
      Application^.Terminate;
    uccWindowInit:
      Window^.Init(Window, Application, Parent);
    uccWindowDone:
      Window^.Done;
    uccWindowUpdate:
      Window^.Update(UpdateParts);
    uccWindowCenter:
      Window^.Center(RelativeToParent);
    uccWindowShow:
      Window^.Show;
    uccWindowShowRelative:
      Window^.ShowRelative(Anchor, X, Y, AlternateX, AlternateY);
    uccWindowShowAtScreen:
      Window^.ShowAtScreen(Round(X), Round(Y), RelativeToParent);
    uccWindowFadeIn:
      Window^.FadeIn(Duration);
    uccWindowSetAnimationOpacity:
      Window^.SetAnimationOpacity(Byte(Duration));
    uccWindowHide:
      Window^.Hide;
    uccWindowRequestAnimationFrame:
      Window^.RequestAnimationFrame;
    uccApplicationSetName:
      Application^.SetName(Application^.Name);
    uccApplicationApplyLanguage:
      Application^.ApplyLanguage;
    uccApplicationSetIcon:
      Application^.SetIcon(Value);
    uccApplicationSetIconImage:
      Application^.SetIconImage(Image);
    uccWindowSetIconImage:
      Window^.SetIconImage(Image);
    uccApplicationPublishTasks:
      Application^.PublishTasks;
  end;
end;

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
  Result.origin.y := AParentHeight - ABottom;
  Result.size.width := ARight - ALeft;
  Result.size.height := ABottom - ATop;
end;

function NSPointInRect(APoint: NSPoint; ARect: NSRect): Boolean;
begin
  Result := (APoint.x >= ARect.origin.x) and (APoint.x < ARect.origin.x + ARect.size.width)
    and (APoint.y >= ARect.origin.y) and (APoint.y < ARect.origin.y + ARect.size.height);
end;

const
  COCOA_COLOR_CACHE_SIZE = 64;

var
  CocoaColorKeys: array[0..COCOA_COLOR_CACHE_SIZE - 1] of TTopazUIColor;
  CocoaColorValues: array[0..COCOA_COLOR_CACHE_SIZE - 1] of NSColor;

function TopazToNSColor(AColor: TTopazUIColor): NSColor;
var
  Slot: SizeInt;
begin
  Slot := SizeInt(((UInt64(UInt32(AColor)) * 2654435761) and $FFFFFFFF) shr 26);
  if Assigned(CocoaColorValues[Slot]) and (CocoaColorKeys[Slot] = AColor) then
    exit(CocoaColorValues[Slot]);
  Result := NSColor.colorWithCalibratedRed_green_blue_alpha(
    (AColor shr 24) / 255,
    ((AColor shr 16) and $FF) / 255,
    ((AColor shr 8) and $FF) / 255,
    (AColor and $FF) / 255
  );
  if pthread_main_np = 0 then
    exit;
  if Assigned(CocoaColorValues[Slot]) then
    CocoaColorValues[Slot].release;
  Result.retain;
  CocoaColorValues[Slot] := Result;
  CocoaColorKeys[Slot] := AColor;
end;

type

  { TTopazAppDelegate }

  TTopazAppDelegate = objcclass(NSObject, NSApplicationDelegateProtocol)
  public
    function applicationShouldTerminateAfterLastWindowClosed(sender: NSApplication):
      Boolean; message 'applicationShouldTerminateAfterLastWindowClosed:';
    function applicationDockMenu(sender: NSApplication): NSMenu; message 'applicationDockMenu:';
    function applicationShouldTerminate(sender: NSApplication): NSApplicationTerminateReply;
      message 'applicationShouldTerminate:';
  end;

  { TTopazAppDelegate }

  function TTopazAppDelegate.applicationShouldTerminateAfterLastWindowClosed(
    sender: NSApplication): Boolean;
  begin
    Result := False;
  end;

{ TTopazAppDelegate }

function TTopazAppDelegate.applicationDockMenu(sender: NSApplication): NSMenu;
begin
  Result := CocoaDockMenu;
end;

procedure InitializeUI;
var
  AppMenuItem: NSMenuItem;
  AppMainMenu: NSMenu;
  Tab: NSTabView;
  Content: NSRect;
begin
  FinalizeUI;
  MainPool := NSAutoreleasePool.alloc.init;

  CocoaMenuBar := NSMenu.alloc.init.autorelease;
  AppMenuItem := NSMenuItem.alloc.init.autorelease;
  CocoaMenuBar.addItem(AppMenuItem);
  AppMainMenu := NSMenu.alloc.init.autorelease;
  AppMenuItem.setSubmenu(AppMainMenu);

  NSApplication.sharedApplication.setDelegate(TTopazAppDelegate.alloc.init);
  Tab := NSTabView.alloc.initWithFrame(NSMakeRect(0, 0, 200, 200));
  try
    Content := Tab.contentRect;
    CocoaTabPadding.Left := Ceil(Content.origin.x);
    CocoaTabPadding.Right := Ceil(200 - NSMaxX(Content));
    if Tab.isFlipped then begin
      CocoaTabPadding.Top := Ceil(Content.origin.y);
      CocoaTabPadding.Bottom := Ceil(200 - NSMaxY(Content));
    end else begin
      CocoaTabPadding.Top := Ceil(200 - NSMaxY(Content));
      CocoaTabPadding.Bottom := Ceil(Content.origin.y);
    end;
  finally
    Tab.release;
  end;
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
    PopupMode: Boolean;
    PopupSlideDirection: Integer;
  public
    procedure Init;
    procedure Detach;
    procedure Done;
  end;

  PTopazCocoaWindowMetadata = ^TTopazCocoaWindowMetadata;

  { TTopazCocoaWindowContentView }

  TTopazCocoaWindowContentView = objcclass(NSView)
  public
    ScrollbarAnimationPending: Boolean;
    AnimationFramePending: Boolean;
    AnimationFrameStart: Double;
    ScrollbarOverlay: NSView;
    procedure animateScrollbars; message 'topazAnimateScrollbars';
    procedure animationFrame; message 'topazAnimationFrame';
    procedure delayedFrame; message 'topazDelayedFrame';
    function acceptsFirstResponder: Boolean; message 'acceptsFirstResponder'; override;
    function acceptsTouchEvents: ObjCBOOL; message'acceptsTouchEvents'; override;
    procedure drawRect(dirtyRect: NSRect); message 'drawRect:'; override;
    function wantsLayer: ObjCBOOL; message 'wantsLayer'; override;

    procedure mouseMoved(theEvent: NSEvent); message 'mouseMoved:'; override;
    procedure mouseDown(theEvent: NSEvent); message 'mouseDown:'; override;
    procedure mouseUp(theEvent: NSEvent); message 'mouseUp:'; override;
    procedure mouseDragged(theEvent: NSEvent); message 'mouseDragged:'; override;
    procedure rightMouseDown(theEvent: NSEvent); message 'rightMouseDown:'; override;
    procedure rightMouseUp(theEvent: NSEvent); message 'rightMouseUp:'; override;
    procedure rightMouseDragged(theEvent: NSEvent); message 'rightMouseDragged:'; override;
    procedure scrollWheel(theEvent: NSEvent); message 'scrollWheel:'; override;
    procedure keyDown(theEvent: NSEvent); message 'keyDown:'; override;
    procedure keyUp(theEvent: NSEvent); message 'keyUp:'; override;
  end;

  { TTopazCocoaWindow }

  TTopazCocoaWindow = objcclass(NSWindow)
  public
    TopazWindowPtr: Pointer;
  public
    function canBecomeKeyWindow: ObjCBOOL; message 'canBecomeKeyWindow'; override;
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
    procedure windowDidBecomeKey(notification: NSNotification); message 'windowDidBecomeKey:';
    procedure windowDidResignKey(notification: NSNotification); message 'windowDidResignKey:';
    function windowShouldPopUpDocumentPathMenu(window: NSWindow; menu: NSMenu): ObjCBOOL;
      message 'window:shouldPopUpDocumentPathMenu:';
  end;

  { TTopazCocoaViewHelper }

  TTopazCocoaViewHelper = objccategory(NSView)
    function isTopazView: ObjCBOOL; message 'isTopazView';
  end;

{$i topaz.ui.macos.elements.inc}
{$i topaz.ui.macos.menus.inc}
{$i topaz.ui.macos.tray.inc}

{ TTopazCocoaWindowMetadata }

procedure TTopazCocoaWindowMetadata.Init;
begin
  EffectView := NSVisualEffectView.alloc.init;
  EffectView.setBlendingMode(NSVisualEffectBlendingModeBehindWindow);
  PopupMode := False;
  PopupSlideDirection := 1;
end;

procedure TTopazCocoaWindowMetadata.Detach;
begin
  EffectView.removeFromSuperview;
end;

procedure TTopazCocoaWindowMetadata.Done;
begin
  Detach;
  EffectView.release;
  EffectView := nil;
end;

{ TTopazCocoaWindowContentView }

procedure PlatformAnimateScrollbar(AElement: PTopazUIElement);
var
  View: TTopazCocoaWindowContentView;
begin
  if not Assigned(AElement^.Window) then
    exit;
  AElement^.Properties.ScrollAnimation.Reveal;
  View := TTopazCocoaWindowContentView(NSWindow(AElement^.Window^.Base.Handle).contentView);
  if not View.ScrollbarAnimationPending then
    View.animateScrollbars;
end;

procedure TTopazCocoaWindowContentView.animateScrollbars;
var
  W: PTopazUIWindow;
  I: SizeInt;
  Active: Boolean;
  Mouse: NSPoint;

  procedure Walk(E: PTopazUIElement);
  var
    J: SizeInt;
    Origin: TPointF;
    Track, Thumb: TTopazUIRect;
  begin
    if E^.Properties.ScrollHoverAxis <> 0 then begin
      Origin := E^.AbsoluteOrigin;
      if not ElementScrollBar(E, E^.Properties.ScrollHoverAxis = 1, Track, Thumb) or
        not Track.Contains(Mouse.x - Origin.X, Mouse.y - Origin.Y) then
        E^.Properties.ScrollHoverAxis := 0;
    end;

    if E^.Properties.ScrollAnimation.Advance(
      E^.Properties.ScrollHoverAxis <> 0, E^.Properties.ScrollDragAxis <> 0,
      weNoAnimations in W^.Effects) then begin
      Active := True;
      if ScrollbarOverlay <> nil then
        ScrollbarOverlay.setNeedsDisplayInRect(ScrollbarOverlay.bounds);
    end;

    for J := 0 to High(E^.Children) do
      Walk(E^.Children[J]);
  end;

begin
  ScrollbarAnimationPending := False;

  if window = nil then
    exit;
  W := TTopazCocoaWindowHelper.GetTopazWindow(window);
  if W = nil then
    exit;

  Mouse := convertPoint_fromView(window.mouseLocationOutsideOfEventStream, nil);
  Mouse.y := bounds.size.height - Mouse.y;
  Active := False;

  for I := 0 to High(W^.Elements) do
    Walk(W^.Elements[I]);

  if Active then begin
    ScrollbarAnimationPending := True;
    performSelector_withObject_afterDelay(objcselector('topazAnimateScrollbars'), nil, 1 / 60);
  end;
end;

function TTopazCocoaWindowContentView.acceptsFirstResponder: Boolean;
begin
  Result := True;
end;

procedure TTopazCocoaWindowContentView.delayedFrame;
var
  Wnd: PTopazUIWindow;
begin
  if window = nil then
    exit;
  Wnd := TTopazCocoaWindowHelper.GetTopazWindow(window);
  if Assigned(Wnd) then
    Wnd^.DispatchAnimationFrame;
end;

procedure TTopazCocoaWindowContentView.animationFrame;
var
  Wnd: PTopazUIWindow;
begin
  AnimationFramePending := False;
  AnimationFrameStart := NSProcessInfo.processInfo.systemUptime;
  if window = nil then
    exit;
  Wnd := TTopazCocoaWindowHelper.GetTopazWindow(window);
  if Assigned(Wnd) then
    Wnd^.DispatchAnimationFrame;
end;

function TTopazCocoaWindowContentView.acceptsTouchEvents: ObjCBOOL;
begin
  Result := True;
end;

procedure TTopazCocoaWindowContentView.drawRect(dirtyRect: NSRect);
const
  BORDER_RADIUSES: array[TTopazUIWindowBorderStyle] of CGFloat = (
    16, 16, 10, 0
  );
var
  WndPtr: PTopazUIWindow;
  path: NSBezierPath;
  bradius: CGFloat;
begin
  inherited drawRect(dirtyRect);

  WndPtr :=  TTopazCocoaWindowHelper.getTopazWindow(window);

  if Assigned(WndPtr) then begin
    WndPtr^.FlushLayout;
    CocoaPaintElements(Self, WndPtr, dirtyRect);
    CocoaSyncScrollbarOverlay(Self);
    if (weShadow in WndPtr^.Effects) and not window.isOpaque then
      window.invalidateShadow;
  end;

  if not Assigned(WndPtr) or (WndPtr^.Border.Style = wbsPlain) or (window.styleMask and
    NSFullScreenWindowMask <> 0) then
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
  Result := True;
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

  if Assigned(WndPtr) then begin
    CocoaRouteMouse(Self, WndPtr, theEvent, uieMouseMove, 0);
    CocoaApplyElementCursor(WndPtr, convertPoint_fromView(theEvent.locationInWindow, nil).x,
      bounds.size.height - convertPoint_fromView(theEvent.locationInWindow, nil).y);
  end;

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
  EventEx.GlobalPosition := TPoint.Create(Round(theEvent.mouseLocation.x),
    Round(window.screen.frame.size.height - theEvent.mouseLocation.y));

  if not WndPtr^.Base.SendEvent(EventEx) then
    inherited mouseMoved(theEvent);
end;

procedure TTopazCocoaWindowContentView.mouseDown(theEvent: NSEvent);
var
  WndPtr: PTopazUIWindow;
begin
  WndPtr := TTopazCocoaWindowHelper.getTopazWindow(window);

  if Assigned(WndPtr) then begin
    window.makeFirstResponder(Self);
    CocoaRouteMouse(Self, WndPtr, theEvent, uieMouseDown, 1);
  end else
    inherited mouseDown(theEvent);
end;

procedure TTopazCocoaWindowContentView.mouseUp(theEvent: NSEvent);
var
  WndPtr: PTopazUIWindow;
begin
  WndPtr := TTopazCocoaWindowHelper.getTopazWindow(window);

  if Assigned(WndPtr) then
    CocoaRouteMouse(Self, WndPtr, theEvent, uieMouseUp, 1)
  else
    inherited mouseUp(theEvent);
end;

procedure TTopazCocoaWindowContentView.mouseDragged(theEvent: NSEvent);
var
  WndPtr: PTopazUIWindow;
begin
  WndPtr := TTopazCocoaWindowHelper.getTopazWindow(window);

  if Assigned(WndPtr) then
    CocoaRouteMouse(Self, WndPtr, theEvent, uieMouseMove, 1)
  else
    inherited mouseDragged(theEvent);
end;

procedure TTopazCocoaWindowContentView.rightMouseDown(theEvent: NSEvent);
var
  WndPtr: PTopazUIWindow;
begin
  WndPtr := TTopazCocoaWindowHelper.getTopazWindow(window);

  if not Assigned(WndPtr) then begin
    inherited rightMouseDown(theEvent);
    exit;
  end;
  window.makeFirstResponder(Self);
  CocoaRouteMouse(Self, WndPtr, theEvent, uieMouseDown, 2);
end;

procedure TTopazCocoaWindowContentView.rightMouseUp(theEvent: NSEvent);
var
  WndPtr: PTopazUIWindow;
begin
  WndPtr := TTopazCocoaWindowHelper.getTopazWindow(window);

  if not Assigned(WndPtr) then begin
    inherited rightMouseUp(theEvent);
    exit;
  end;
  CocoaRouteMouse(Self, WndPtr, theEvent, uieMouseUp, 2);
  CocoaRouteMouse(Self, WndPtr, theEvent, uieContextMenu, 2);
end;

procedure TTopazCocoaWindowContentView.rightMouseDragged(theEvent: NSEvent);
var
  WndPtr: PTopazUIWindow;
begin
  WndPtr := TTopazCocoaWindowHelper.getTopazWindow(window);

  if Assigned(WndPtr) then
    CocoaRouteMouse(Self, WndPtr, theEvent, uieMouseMove, 2)
  else
    inherited rightMouseDragged(theEvent);
end;

procedure TTopazCocoaWindowContentView.scrollWheel(theEvent: NSEvent);
var
  WndPtr: PTopazUIWindow;
begin
  WndPtr := TTopazCocoaWindowHelper.getTopazWindow(window);

  if not Assigned(WndPtr) or not CocoaRouteMouse(Self, WndPtr, theEvent, uieMouseWheel, 0) then
    inherited scrollWheel(theEvent);
end;

procedure TTopazCocoaWindowContentView.keyDown(theEvent: NSEvent);
var
  WndPtr: PTopazUIWindow;
begin
  WndPtr := TTopazCocoaWindowHelper.getTopazWindow(window);

  if Assigned(WndPtr) then
    CocoaRouteKey(WndPtr, theEvent, uieKeyDown)
  else
    inherited keyDown(theEvent);
end;

procedure TTopazCocoaWindowContentView.keyUp(theEvent: NSEvent);
var
  WndPtr: PTopazUIWindow;
begin
  WndPtr := TTopazCocoaWindowHelper.getTopazWindow(window);

  if not Assigned(WndPtr) or not CocoaRouteKey(WndPtr, theEvent, uieKeyUp) then
    inherited keyUp(theEvent);
end;

{ TTopazCocoaWindow }

function TTopazCocoaWindow.canBecomeKeyWindow: ObjCBOOL;
var
  Wnd: PTopazUIWindow;
begin
  Wnd := PTopazUIWindow(TopazWindowPtr);
  if Assigned(Wnd) and (Wnd^.Border.Style = wbsPlain) then
    exit(Wnd^.Focusable or (Assigned(Wnd^.Base.Metadata) and
      PTopazCocoaWindowMetadata(Wnd^.Base.Metadata)^.PopupMode and
      not Wnd^.PassivePopup));
  Result := inherited canBecomeKeyWindow;
end;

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
  EventEx.GlobalPosition := TPoint.Create(Round(frame.origin.x), Round(
    screen.frame.size.height - frame.origin.y));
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
  EventEx.GlobalPosition := TPoint.Create(Round(frame.origin.x), Round(
    screen.frame.size.height - frame.origin.y));
  WndPtr^.Base.SendEvent(EventEx);
end;

{ TTopazCocoaWindowHelper }

class function TTopazCocoaWindowHelper.IsTopazWindow(AWindow: NSWindow): Boolean;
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

function TTopazAppDelegate.applicationShouldTerminate(sender: NSApplication):
  NSApplicationTerminateReply;
var
  Open: NSArray;
  Window: NSWindow;
  WndPtr: PTopazUIWindow;
  Allowed: ObjCBOOL;
  I: NSUInteger;
begin
  Result := NSTerminateNow;
  Open := NSArray.arrayWithArray(sender.windows);
  if Open.count = 0 then
    exit;

  for I := 0 to Open.count - 1 do begin
    Window := NSWindow(Open.objectAtIndex(I));
    if not Window.isVisible then
      continue;
    WndPtr := TTopazCocoaWindowHelper.getTopazWindow(Window);
    if not Assigned(WndPtr) then
      continue;
    Allowed := True;
    WndPtr^.Base.SendEvent(TTopazUIEvent.Create(uieCloseQuery, WndPtr, @Allowed));
    if not Boolean(Allowed) then
      exit(NSTerminateCancel);
  end;
end;

procedure TTopazCocoaWindowDelegate.windowWillClose(notification: NSNotification
  );
var
  WindowObject: NSWindow;
  WndPtr: PTopazUIWindow;
  i: SizeInt;
begin
  WindowObject := NSWindow(notification.object_);

  if WindowObject.styleMask and NSFullScreenWindowMask <> 0 then
    WindowObject.toggleFullScreen(WindowObject);

  WndPtr := TTopazCocoaWindowHelper.getTopazWindow(WindowObject);

  if not Assigned(WndPtr) or not Assigned(WndPtr^.Application) then
    exit;

  WndPtr^.Base.SendEvent(TTopazUIEvent.Create(uieDestroy, WndPtr));

  for i := Low(WndPtr^.Application^.Windows) to High(WndPtr^.Application^.Windows) do
    if WndPtr^.Application^.Windows[i] = WndPtr then begin
      Delete(WndPtr^.Application^.Windows, i, 1);
      break;
    end;

  if Assigned(WndPtr^.Base.Metadata) then begin
    PTopazCocoaWindowMetadata(WndPtr^.Base.Metadata)^.Done;
    Dispose(PTopazCocoaWindowMetadata(WndPtr^.Base.Metadata));
  end;
  WndPtr^.Base.Metadata := nil;
  WndPtr^.Base.Handle := 0;
  WndPtr^.DoneElements;
end;

type
  NSWindowTopazToolbar = objccategory external (NSWindow)
    procedure topazSetToolbarStyle(style: NSInteger); message 'setToolbarStyle:';
  end;

  TCocoaTitlebarMetrics = record
    Ready: Boolean;
    Height, ButtonX, ButtonStep, TitleX, TitleSize: Double;
  end;

var
  CocoaTitlebars: array[Boolean] of TCocoaTitlebarMetrics;

function CocoaFindTitleField(AView: NSView): NSTextField;
var
  I: NSUInteger;
  Children: NSArray;
begin
  if AView.isKindOfClass(NSTextField) then
    exit(NSTextField(AView));
  Result := nil;
  Children := AView.subviews;
  if Children.count = 0 then
    exit;
  for I := 0 to Children.count - 1 do begin
    Result := CocoaFindTitleField(NSView(Children.objectAtIndex(I)));
    if Assigned(Result) then
      exit;
  end;
end;

function CocoaNativeTitlebar(ACompact: Boolean): TCocoaTitlebarMetrics;
var
  Sample: NSWindow;
  Toolbar: NSToolbar;
  First, Second: NSButton;
  Field: NSTextField;
begin
  if CocoaTitlebars[ACompact].Ready then
    exit(CocoaTitlebars[ACompact]);
  Result.Ready := True;
  Result.Height := 28;
  Result.ButtonX := 7;
  Result.ButtonStep := 20;
  Result.TitleX := 70;
  Result.TitleSize := 13;
  Sample := NSWindow.alloc.initWithContentRect_styleMask_backing_defer(
    NSMakeRect(0, 0, 600, 300), 15, NSBackingStoreBuffered, False);
  Sample.setReleasedWhenClosed(False);
  Sample.setTitle(NSSTR('Title'));
  if ACompact and Sample.respondsToSelector(objcselector('setToolbarStyle:')) then begin
    Toolbar := NSToolbar.alloc.initWithIdentifier(NSSTR('topaz'));
    Sample.setToolbar(Toolbar);
    Sample.topazSetToolbarStyle(4);
    Toolbar.release;
  end;
  Sample.layoutIfNeeded;
  Sample.display;
  Result.Height := Sample.frame.size.height - Sample.contentLayoutRect.size.height;
  First := Sample.standardWindowButton(NSWindowCloseButton);
  Second := Sample.standardWindowButton(NSWindowMiniaturizeButton);
  if Assigned(First) and Assigned(Second) then begin
    Result.ButtonX := First.convertRect_toView(First.bounds, nil).origin.x;
    Result.ButtonStep := Second.convertRect_toView(Second.bounds, nil).origin.x - Result.ButtonX;
  end;
  Field := CocoaFindTitleField(Sample.contentView.superview);
  if Assigned(Field) then begin
    Result.TitleX := Field.convertRect_toView(Field.bounds, nil).origin.x;
    Result.TitleSize := Field.font.pointSize;
  end;
  Sample.release;
  CocoaTitlebars[ACompact] := Result;
end;

procedure CocoaPlaceCaption(AWindow: PTopazUIWindow; ABar: NSView);
var
  Field: NSTextField;
  Icon: NSButton;
  Frame: NSRect;
begin
  Field := CocoaFindTitleField(ABar);
  if not Assigned(Field) then
    exit;
  Frame := Field.frame;
  Frame.origin.y := Round((AWindow^.TitlebarSpan - Frame.size.height) / 2);
  if (AWindow^.TitlebarRight > 0) and (Frame.origin.x + Frame.size.width > AWindow^.TitlebarRight) then
    Frame.size.width := Max(0, AWindow^.TitlebarRight - Frame.origin.x);
  Field.setFrame(Frame);
  Icon := NSWindow(AWindow^.Base.Handle).standardWindowButton(4);
  if Assigned(Icon) then begin
    Frame := Icon.frame;
    Frame.origin.y := Round((AWindow^.TitlebarSpan - Frame.size.height) / 2);
    Icon.setFrame(Frame);
  end;
end;

procedure CocoaApplyTitlebarSpan(AWindow: PTopazUIWindow);
var
  Wnd: NSWindow;
  Button: NSButton;
  Container: NSView;
  Frame: NSRect;
  Kind, I: Integer;
  Native: TCocoaTitlebarMetrics;
begin
  if not Assigned(AWindow) or (AWindow^.TitlebarSpan < 28) or not AWindow^.Base.Initialized then
    exit;
  Wnd := NSWindow(AWindow^.Base.Handle);
  if (Wnd.styleMask and NSFullScreenWindowMask) <> 0 then
    exit;
  Button := Wnd.standardWindowButton(NSWindowCloseButton);
  if not Assigned(Button) or not Assigned(Button.superview) or not Assigned(Button.superview.superview) then
    exit;
  Container := Button.superview.superview;
  Frame := Container.frame;
  Frame.size.height := AWindow^.TitlebarSpan;
  Frame.origin.y := Wnd.frame.size.height - AWindow^.TitlebarSpan;
  Container.setFrame(Frame);
  Native := CocoaNativeTitlebar(True);
  if AWindow^.TitlebarSpan < Native.Height then
    Native := CocoaNativeTitlebar(False);
  Button.superview.setFrame(NSMakeRect(0, 0, Frame.size.width, Frame.size.height));
  for I := 0 to 2 do begin
    case I of
      0: Kind := Ord(NSWindowCloseButton);
      1: Kind := Ord(NSWindowMiniaturizeButton);
    else
      Kind := Ord(NSWindowZoomButton);
    end;
    Button := Wnd.standardWindowButton(Kind);
    if Assigned(Button) then
      Button.setFrameOrigin(NSMakePoint(Native.ButtonX + I * Native.ButtonStep,
        Round((AWindow^.TitlebarSpan - Button.frame.size.height) / 2)));
  end;
  CocoaPlaceCaption(AWindow, Button.superview);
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

  WndPtr^.Base.Box.Width := Round(WindowObject.frame.size.width);
  WndPtr^.Base.Box.Height := Round(WindowObject.frame.size.height);

  EventEx := TTopazUIEvent.Create(uieResized, WndPtr);
  EventEx.Dimensions := TPoint.Create(WndPtr^.Base.Box.Width, WndPtr^.Base.Box.Height);
  WndPtr^.Base.SendEvent(EventEx);

  CocoaApplyTitlebarSpan(WndPtr);
  WndPtr^.LayoutElements(True);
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

  WndPtr^.Base.Box.Left := Round(WindowObject.frame.origin.x);
  WndPtr^.Base.Box.Top := Round(NSScreen(NSScreen.screens.objectAtIndex(0)).frame.origin.y +
    NSScreen(NSScreen.screens.objectAtIndex(0)).frame.size.height -
    WindowObject.frame.size.height - WindowObject.frame.origin.y);

  EventEx := TTopazUIEvent.Create(uieMoved, WndPtr);
  EventEx.GlobalOrigin := TPoint.Create(WndPtr^.Base.Box.Left, WndPtr^.Base.Box.Top);
  EventEx.LocalOrigin := EventEx.GlobalOrigin;
  WndPtr^.Base.SendEvent(EventEx);
end;

procedure TTopazCocoaWindowDelegate.windowDidBecomeKey(notification: NSNotification);
var
  Wnd: PTopazUIWindow;
  Host: NSWindow;
begin
  Host := NSWindow(notification.object_);
  while Assigned(Host.parentWindow) do
    Host := Host.parentWindow;
  CocoaApplyMainMenu(TTopazCocoaWindowHelper.getTopazWindow(Host));
  Wnd := TTopazCocoaWindowHelper.getTopazWindow(NSWindow(notification.object_));
  if Assigned(Wnd) and (Wnd^.TitlebarSpan > 0) then begin
    CocoaApplyTitlebarSpan(Wnd);
    Wnd^.LayoutElements(True);
  end;
end;

function TTopazCocoaWindowDelegate.windowShouldPopUpDocumentPathMenu(window: NSWindow; menu: NSMenu): ObjCBOOL;
begin
  Result := False;
end;

procedure TTopazCocoaWindowDelegate.windowDidResignKey(notification: NSNotification);
var
  Wnd: PTopazUIWindow;
begin
  Wnd := TTopazCocoaWindowHelper.getTopazWindow(NSWindow(notification.object_));
  if Assigned(Wnd) and not (Assigned(Wnd^.Base.Metadata) and
    PTopazCocoaWindowMetadata(Wnd^.Base.Metadata)^.PopupMode) then
    Wnd^.Base.SendEvent(TTopazUIEvent.Create(uieBlur, Wnd));
  if Assigned(Wnd) and (Wnd^.TitlebarSpan > 0) then begin
    CocoaApplyTitlebarSpan(Wnd);
    Wnd^.LayoutElements(True);
  end;
end;

{ TTopazCocoaViewHelper }

function TTopazCocoaViewHelper.isTopazView: ObjCBOOL;
begin
  Result := TTopazCocoaWindowHelper.isTopazWindow(window);
end;

procedure DetachCocoaWindowIcon(AWindow: PTopazUIWindow);
begin
  if not Assigned(AWindow) or (AWindow^.IconHandle = nil) then
    exit;
  if AWindow^.Base.Handle <> 0 then
    NSWindow(AWindow^.Base.Handle).setRepresentedURL(nil);
  NSObject(AWindow^.IconHandle).release;
  AWindow^.IconHandle := nil;
end;

var
  TopazDelegateKey: Byte;

procedure objc_setAssociatedObject(AObject: id; AKey: Pointer; AValue: id; APolicy: PtrUInt); cdecl;
  external 'objc' name 'objc_setAssociatedObject';

procedure RecreateWnd(constref AWnd: PTopazUIWindow); inline;
{$define
  RecreateWnd_Window_Init_TEMPLATE := alloc.initWithContentRect_styleMask_backing_defer(
    NSMakeRect(AWnd^.Base.Box.Left, AWnd^.Base.Box.Top, AWnd^.Base.Box.Width, AWnd^.Base.Box.Height),
    TOPAZ_WND_BORDER_STYLES[AWnd^.Border.Style], NSBackingStoreBuffered, False
  )
}
var
  WindowObject: NSWindow;
  Delegate: TTopazCocoaWindowDelegate;
begin
  if not Assigned(AWnd) then
    exit;

  if AWnd^.Base.Initialized then begin
    WindowObject := NSWindow(AWnd^.Base.Handle);

    if (WindowObject.isKindOfClass(TTopazCocoaWindow) and (AWnd^.Border.Style in [wbsNormal, wbsPlain]))
      or (WindowObject.isKindOfClass(TTopazCocoaPanelWindow) and (AWnd^.Border.Style in [wbsDialog,
        wbsUtility])) then
        exit;

    DetachCocoaWindowIcon(AWnd);
    NSWindow(AWnd^.Base.Handle).setDelegate(nil);
    PTopazCocoaWindowMetadata(AWnd^.Base.Metadata)^.Detach;

    DetachAllElements(AWnd);
    CocoaRecreating := True;
    try
      AWnd^.Done;
    finally
      CocoaRecreating := False;
    end;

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

  Delegate := TTopazCocoaWindowDelegate.alloc.init;
  NSWindow(AWnd^.Base.Handle).setDelegate(Delegate);
  objc_setAssociatedObject(id(AWnd^.Base.Handle), @TopazDelegateKey, id(Delegate), 1);
  Delegate.release;
  NSWindow(AWnd^.Base.Handle).setReleasedWhenClosed(true);
  NSWindow(AWnd^.Base.Handle).setContentView(TTopazCocoaWindowContentView.alloc.init.autorelease);
  NSWindow(AWnd^.Base.Handle).setAcceptsMouseMovedEvents(true);

  if Assigned(AWnd^.Parent) then
    NSWindow(AWnd^.Base.Handle).setParentWindow(NSWindow(AWnd^.Parent^.Base.Handle));

  AttachAllElements(AWnd);
  if AWnd^.IconImage <> nil then
    AWnd^.SetIconImage(AWnd^.IconImage);
  AWnd^.Base.SendEvent(TTopazUIEvent.Create(uieCreate, AWnd));
end;

procedure EnsureCocoaWindow(AWnd: PTopazUIWindow);
begin
  if not Assigned(AWnd) or AWnd^.Base.Initialized then
    exit;

  if Assigned(AWnd^.Application) then
    Insert(AWnd, AWnd^.Application^.Windows,
      Length(AWnd^.Application^.Windows));

  RecreateWnd(AWnd);
  AWnd^.Update(wupAll);
end;

{ TTopazUIWindow }

procedure TTopazUIWindow.Init(ASelf: PTopazUIWindow;
  AApplication: PTopazUIApplication; AParent: PTopazUIWindow);
begin
  if pthread_main_np = 0 then begin
    RunCocoaCall(uccWindowInit, AApplication, ASelf, AParent);
    exit;
  end;

  if not Assigned(ASelf) then
    exit;

  Application := AApplication;
  Parent := AParent;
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
  Titlebar.Visible := true;
  TitlebarSpan := 0;
  TitlebarCaption := False;
  TitlebarRight := 0;

  Border.Style := wbsNormal;
  Border.Color := TOPAZ_WINDOW_TITLEBAR_COLOR;
  Border.Visible := true;

  Resizeable := true;
  MinWidth := 0;
  MinHeight := 0;
  Topmost := False;
  FullScreen := False;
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

  RecreateWnd(ASelf);
  Update(wupAll);
end;

procedure TTopazUIWindow.Done;
var
  WindowObject: NSWindow;
begin
  if pthread_main_np = 0 then begin
    RunCocoaCall(uccWindowDone, nil, @Self);
    exit;
  end;

  if Assigned(Base.Metadata) then begin
    PTopazCocoaWindowMetadata(Base.Metadata)^.Done;
    Dispose(PTopazCocoaWindowMetadata(Base.Metadata));
  end;
  Base.Metadata := nil;

  if not CocoaRecreating then
    DoneElements;

  if not Base.Initialized then
    exit;

  Base.SendEvent(TTopazUIEvent.Create(uieDestroy, @Self));

  WindowObject := NSWindow(Base.Handle);
  WindowObject.setDelegate(nil);
  Base.Handle := 0;
  WindowObject.close;
end;

procedure CocoaUpdatePopupCorners(AWindow: PTopazUIWindow); forward;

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

    if (wndmask and NSWindowStyleMaskTitled) = 0 then
      DetachCocoaWindowIcon(@Self);
    NSWindow(Base.Handle).setStyleMask(wndmask);
    if ((wndmask and NSWindowStyleMaskTitled) <> 0) and
      (IconImage <> nil) and (IconHandle = nil) then
      SetIconImage(IconImage);

    if Titlebar.Buttons <> [] then begin
      NSWindow(Base.Handle).standardWindowButton(NSWindowCloseButton).setEnabled(
        wtbClose in Titlebar.Buttons);

      if Titlebar.Buttons = [wtbClose] then
        NSWindow(Base.Handle).standardWindowButton(NSWindowMiniaturizeButton).setHidden(true)
      else
        NSWindow(Base.Handle).standardWindowButton(NSWindowMiniaturizeButton).setEnabled(
          wtbMinimize in Titlebar.Buttons);

      NSWindow(Base.Handle).standardWindowButton(NSWindowZoomButton).setHidden(
        not (wtbZoom in Titlebar.Buttons));
    end;
  end;

  procedure UpdateBoxBounds; inline;
  var
    PrimaryFrame: NSRect;
    Left, Top, Width, Height: CGFloat;
  begin
    PrimaryFrame := NSScreen(NSScreen.screens.objectAtIndex(0)).frame;
    Left := Base.Box.Left + Base.Box.Margins.Left;
    Top := Base.Box.Top + Base.Box.Margins.Top;
    Width := Base.Box.Width - Base.Box.Margins.Left - Base.Box.Margins.Right;
    Height := Base.Box.Height - Base.Box.Margins.Top - Base.Box.Margins.Bottom;
    NSWindow(Base.Handle).setFrame_display_animate(
      NSMakeRect(Left, PrimaryFrame.origin.y + PrimaryFrame.size.height - Top - Height,
        Width, Height),
      true, false
    );
  end;

  procedure UpdateBoxPadding; inline;
  begin

  end;

  procedure UpdateTitle; inline;
  begin
    NSWindow(Base.Handle).setTitle(UnicodeStringToNSString(Titlebar.Title));
    CocoaApplyTitlebarSpan(@Self);
  end;

  procedure UpdateTitlebar; inline;
  begin
    NSWindow(Base.Handle).setTitlebarAppearsTransparent(not Titlebar.Visible or not Titlebar.Color.IsTransparent);
    NSWindow(Base.Handle).setTitleVisibility(Ord(not (Titlebar.Visible or TitlebarCaption)));
  end;

  procedure UpdateColor; inline;
  begin
    NSWindow(Base.Handle).setBackgroundColor(TopazToNSColor(Color));
    NSWindow(Base.Handle).setOpaque(((Color and $FF) = $FF) and
      not ((weBlur in Effects) or (weBackdrop in Effects)));
  end;

  procedure UpdateEffects; inline;
  var
    effectview: NSVisualEffectView;
    effectadded: Boolean;
    appearance: NSAppearance;
  begin
    if weDark in Effects then
      appearance := NSAppearance.appearanceNamed(NSSTR('NSAppearanceNameDarkAqua'))
    else
      appearance := NSAppearance.appearanceNamed(NSSTR('NSAppearanceNameAqua'));
    if not Assigned(appearance) then
      raise EInvalidOperation.Create(
          TopazMessage(tmRequestedNativeWindowAppearanceIsUnavailable));
    NSWindow(Base.Handle).setAppearance(appearance);
    NSWindow(Base.Handle).setOpaque(((Color and $FF) = $FF) and
      not ((weBlur in Effects) or (weBackdrop in Effects)));
    NSWindow(Base.Handle).contentView.setNeedsDisplayInRect(
      NSWindow(Base.Handle).contentView.bounds);
    if NSWindow(Base.Handle).isKeyWindow then
      CocoaApplyMainMenu(@Self);

    if Assigned(Base.Metadata) then begin
      effectview := PTopazCocoaWindowMetadata(Base.Metadata)^.EffectView;
      effectadded := effectview.superview <> nil;
      if (weBlur in Effects) or (weBackdrop in Effects) then begin
        if not effectadded then begin
          NSWindow(Base.Handle).contentView.superview.addSubview_positioned_relativeTo(
            effectview, NSWindowBelow, NSWindow(Base.Handle).contentView);
          effectview.setFrame(NSWindow(Base.Handle).contentView.frame);
          effectview.setAutoresizingMask(NSViewWidthSizable or NSViewHeightSizable);
        end;
        if weBackdrop in Effects then begin
          effectview.setMaterial(NSVisualEffectMaterialMenuLook);
          effectview.setState(NSVisualEffectAlwaysActive);
        end else begin
          effectview.setMaterial(NSVisualEffectMaterialDefault);
          effectview.setState(NSVisualEffectFollowsWindow);
        end;
      end else if effectadded then
        effectview.removeFromSuperview;
    end;

    NSWindow(Base.Handle).setHasShadow(False);
    NSWindow(Base.Handle).setHasShadow((weShadow in Effects) or (Border.Style <> wbsPlain));
    NSWindow(Base.Handle).display;
    NSWindow(Base.Handle).invalidateShadow;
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
  if pthread_main_np = 0 then begin
    RunCocoaCall(uccWindowUpdate, nil, @Self, nil, AParts);
    exit;
  end;

  if not Base.Initialized then
    exit;

  if [wupBorderStyle, wupTitlebarButtons, wupResizeable] * AParts <> [] then
    UpdateTitlebarAndBorders;

  if wupBoxBounds in AParts then begin
    NSWindow(Base.Handle).setMinSize(NSMakeSize(MinWidth, MinHeight));
    UpdateBoxBounds;
  end;

  if wupBoxPadding in AParts then
    UpdateBoxPadding;

  if wupTitle in AParts then
    UpdateTitle;

  if wupEffects in AParts then begin
    UpdateEffects;
    if Assigned(Base.Metadata) then
      CocoaUpdatePopupCorners(@Self);
  end;

  if [wupTitlebarColor, wupTitlebarVisibility] * AParts <> [] then
    UpdateTitlebar;

  if wupColor in AParts then
    UpdateColor;

  if wupOpacity in AParts then
    UpdateOpacity;

  if wupTopmost in AParts then
    if Topmost then
      NSWindow(Base.Handle).setLevel(NSFloatingWindowLevel)
    else if NSWindow(Base.Handle).level = NSFloatingWindowLevel then
      NSWindow(Base.Handle).setLevel(NSNormalWindowLevel);

  CocoaApplyTitlebarSpan(@Self);
end;

procedure TTopazUIWindow.Center(ARelativeToParent: Boolean);
var
  ParentFrame, ChildFrame: NSRect;
begin
  if pthread_main_np = 0 then begin
    RunCocoaCall(uccWindowCenter, nil, @Self, nil, [],
      ARelativeToParent);
    exit;
  end;

  EnsureCocoaWindow(@Self);

  if ARelativeToParent and Assigned(Parent) and Parent^.Base.Initialized then begin
    ParentFrame := NSWindow(Parent^.Base.Handle).frame;
    ChildFrame := NSWindow(Base.Handle).frame;

    NSWindow(Base.Handle).setFrameOrigin(NSMakePoint(
      NSMidX(parentFrame) - (childFrame.size.width / 2),
      NSMidY(parentFrame) - (childFrame.size.height / 2)
    ));
  end else
    NSWindow(Base.Handle).center;
end;

procedure TTopazUIWindow.CenterOnMonitor(AMode: Integer);
begin
  Center(False);
end;

procedure CocoaUpdatePopupCorners(AWindow: PTopazUIWindow);
var
  View, EffectView: NSView;
  Radius: CGFloat;
begin
  Radius := 0;
  if (AWindow^.Border.Style = wbsPlain) and
    (PTopazCocoaWindowMetadata(AWindow^.Base.Metadata)^.PopupMode or
    (weBackdrop in AWindow^.Effects)) then
    Radius := 8;

  View := NSWindow(AWindow^.Base.Handle).contentView;
  View.setWantsLayer(True);
  View.layer.setCornerRadius(Radius);
  View.layer.setMasksToBounds(Radius > 0);

  EffectView := PTopazCocoaWindowMetadata(AWindow^.Base.Metadata)^.EffectView;
  EffectView.setWantsLayer(True);
  EffectView.layer.setCornerRadius(Radius);
  EffectView.layer.setMasksToBounds(Radius > 0);
  NSWindow(AWindow^.Base.Handle).invalidateShadow;
end;

procedure CocoaApplyFullScreen(AWindow: PTopazUIWindow); forward;

procedure TTopazUIWindow.Show;
begin
  if pthread_main_np = 0 then begin
    RunCocoaCall(uccWindowShow, nil, @Self);
    exit;
  end;

  EnsureCocoaWindow(@Self);
  CocoaUpdatePopupCorners(@Self);
  if not NSWindow(Base.Handle).isVisible then
    TopazStampModal(@Self);

  NSWindow(Base.Handle).setIgnoresMouseEvents(PassivePopup and not PassiveClickable);
  if PTopazCocoaWindowMetadata(Base.Metadata)^.PopupMode and
    not NSWindow(Base.Handle).isVisible then begin
    LayoutElements;
    NSWindow(Base.Handle).contentView.setNeedsDisplay_(True);
    NSWindow(Base.Handle).displayIfNeeded;
    if not PassivePopup then
      NSWindow(Base.Handle).makeKeyAndOrderFront(nil);
    NSWindow(Base.Handle).orderFrontRegardless;
    exit;
  end;
  if not PassivePopup then
    NSWindow(Base.Handle).makeKeyAndOrderFront(nil);
  NSWindow(Base.Handle).orderFrontRegardless;
  LayoutElements;
  if FullScreen then
    CocoaApplyFullScreen(@Self);
end;

procedure TTopazUIWindow.ShowRelative(AAnchor: PTopazUIElement;
  X, Y, AlternateX, AlternateY: Double);
var
  Call: TTopazUICocoaCall;
  AnchorWindow, PopupWindow, OldParent: NSWindow;
  Screen: NSScreen;
  Origin: TPointF;
  Position, Alternate, WorkArea, Frame: NSRect;
begin
  if pthread_main_np = 0 then begin
    Call := TTopazUICocoaCall.Create;
    try
      Call.Kind := uccWindowShowRelative;
      Call.Window := @Self;
      Call.Anchor := AAnchor;
      Call.X := X;
      Call.Y := Y;
      Call.AlternateX := AlternateX;
      Call.AlternateY := AlternateY;
      TThread.Synchronize(nil, @Call.Execute);
    finally
      Call.Free;
    end;
    exit;
  end;
  if not Assigned(AAnchor) or not Assigned(AAnchor^.Window) or
    not AAnchor^.Window^.Base.Initialized then
    raise EInvalidOperation.Create(TopazMessage(tmPopupAnchorMustBeAttachedToA));
  if AAnchor^.Window = @Self then
    raise EInvalidOperation.Create(TopazMessage(tmAPopupCannotBeAnchoredToItself));

  EnsureCocoaWindow(@Self);
  AnchorWindow := NSWindow(AAnchor^.Window^.Base.Handle);
  PopupWindow := NSWindow(Base.Handle);
  OldParent := PopupWindow.parentWindow;
  if OldParent <> AnchorWindow then begin
    if OldParent <> nil then
      OldParent.removeChildWindow(PopupWindow);
    AnchorWindow.addChildWindow_ordered(PopupWindow, NSWindowAbove);
  end;
  Parent := AAnchor^.Window;
  PTopazCocoaWindowMetadata(Base.Metadata)^.PopupMode := not Modal;
  if not PopupWindow.isVisible then
    TopazStampModal(@Self);
  Origin := AAnchor^.AbsoluteOrigin;
  Position := AnchorWindow.contentView.convertRect_toView(NSMakeRect(
    Origin.X + X, AnchorWindow.contentView.bounds.size.height - Origin.Y - Y, 0, 0), nil);
  Position := AnchorWindow.convertRectToScreen(Position);
  Alternate := AnchorWindow.contentView.convertRect_toView(NSMakeRect(
    Origin.X + AlternateX, AnchorWindow.contentView.bounds.size.height -
      Origin.Y - AlternateY, 0, 0), nil);
  Alternate := AnchorWindow.convertRectToScreen(Alternate);
  Frame := PopupWindow.frame;
  Screen := AnchorWindow.screen;
  if Screen = nil then
    Screen := NSScreen.mainScreen;
  if Screen = nil then
    raise EInvalidOperation.Create(TopazMessage(tmPopupAnchorHasNoScreen));
  WorkArea := Screen.visibleFrame;
  PTopazCocoaWindowMetadata(Base.Metadata)^.PopupSlideDirection := 1;
  if Position.origin.x + Frame.size.width > WorkArea.origin.x + WorkArea.size.width then
    Position.origin.x := Alternate.origin.x;
  if Position.origin.y - Frame.size.height < WorkArea.origin.y then begin
    Position.origin.y := Alternate.origin.y;
    PTopazCocoaWindowMetadata(Base.Metadata)^.PopupSlideDirection := -1;
  end;
  Position.origin.x := Max(WorkArea.origin.x,
    Min(Position.origin.x, WorkArea.origin.x + WorkArea.size.width - Frame.size.width));
  Position.origin.y := Max(WorkArea.origin.y,
    Min(Position.origin.y - Frame.size.height,
      WorkArea.origin.y + WorkArea.size.height - Frame.size.height));
  PopupWindow.setFrameOrigin(NSMakePoint(Position.origin.x, Position.origin.y));
  Show;
end;

type
  NSWindowTopazMove = objccategory external (NSWindow)
    procedure topazPerformDrag(event: NSEvent); message 'performWindowDragWithEvent:';
  end;

procedure TTopazUIWindow.BeginMove;
var
  Event: NSEvent;
begin
  if (pthread_main_np = 0) or not Base.Initialized then
    exit;
  Event := NSApp.currentEvent;
  if Assigned(Event) then
    NSWindow(Base.Handle).topazPerformDrag(Event);
end;

procedure TTopazUIWindow.Close;
var
  Allowed: ObjCBOOL;
begin
  if (pthread_main_np = 0) or not Base.Initialized then
    exit;
  if (NSWindow(Base.Handle).styleMask and NSClosableWindowMask) <> 0 then
    NSWindow(Base.Handle).performClose(nil)
  else begin
    Allowed := True;
    Base.SendEvent(TTopazUIEvent.Create(uieCloseQuery, @Self, @Allowed));
    if Boolean(Allowed) then
      NSWindow(Base.Handle).close;
  end;
end;

procedure TTopazUIWindow.Minimize;
begin
  if (pthread_main_np <> 0) and Base.Initialized then
    NSWindow(Base.Handle).miniaturize(nil);
end;

procedure CocoaApplyFullScreen(AWindow: PTopazUIWindow);
var
  Window: NSWindow;
begin
  Window := NSWindow(AWindow^.Base.Handle);
  if ((Window.styleMask and NSFullScreenWindowMask) <> 0) = AWindow^.FullScreen then
    exit;
  Window.setCollectionBehavior(Window.collectionBehavior or NSWindowCollectionBehaviorFullScreenPrimary);
  Window.toggleFullScreen(nil);
end;

procedure TTopazUIWindow.SetFullScreen(AValue: Boolean);
begin
  FullScreen := AValue;
  if (pthread_main_np <> 0) and Base.Initialized and NSWindow(Base.Handle).isVisible then
    CocoaApplyFullScreen(@Self);
end;

function TTopazUIWindow.IsFullScreen: Boolean;
begin
  if (pthread_main_np <> 0) and Base.Initialized and NSWindow(Base.Handle).isVisible then
    Result := (NSWindow(Base.Handle).styleMask and NSFullScreenWindowMask) <> 0
  else
    Result := FullScreen;
end;

procedure TTopazUIWindow.ToggleZoom;
begin
  if (pthread_main_np <> 0) and Base.Initialized and Resizeable then
    NSWindow(Base.Handle).zoom(nil);
end;

procedure TTopazUIWindow.SetCaptionAreas(const AAreas: UnicodeString);
begin
end;

procedure TTopazUIWindow.SetTitlebarHeight(AHeight: Integer);
begin
  if pthread_main_np = 0 then
    exit;
  TitlebarSpan := AHeight;
  CocoaApplyTitlebarSpan(@Self);
end;

procedure TTopazUIWindow.SetTitlebarCaption(AShow: Boolean; ARight: Integer);
begin
  if (pthread_main_np = 0) or not Base.Initialized then
    exit;
  TitlebarRight := ARight;
  TitlebarCaption := AShow;
  NSWindow(Base.Handle).setTitleVisibility(Ord(not AShow));
  CocoaApplyTitlebarSpan(@Self);
end;

function TTopazUIWindow.TitlebarMetrics(ACompact: Boolean): UnicodeString;
var
  Native: TCocoaTitlebarMetrics;
begin
  Result := '';
  if pthread_main_np = 0 then
    exit;
  Native := CocoaNativeTitlebar(ACompact);
  Result := UnicodeString(Format('%d,%d,%d,%d,%d', [Round(Native.Height), Round(Native.ButtonX),
    Round(Native.ButtonStep), Round(Native.TitleX), Round(Native.TitleSize)]));
end;

function TTopazUIWindow.IsZoomed: Boolean;
begin
  Result := (pthread_main_np <> 0) and Base.Initialized and NSWindow(Base.Handle).isZoomed;
end;

function TTopazUIWindow.IsActive: Boolean;
begin
  Result := (pthread_main_np <> 0) and Base.Initialized and NSWindow(Base.Handle).isKeyWindow;
end;

procedure TTopazUIWindow.Hide;
begin
  if pthread_main_np = 0 then begin
    RunCocoaCall(uccWindowHide, nil, @Self);
    exit;
  end;

  if Base.Initialized then
    NSWindow(Base.Handle).orderOut(nil);
  if Assigned(Base.Metadata) then
    PTopazCocoaWindowMetadata(Base.Metadata)^.PopupMode := False;
  PassivePopup := False;
  PassiveClickable := False;
end;

procedure TTopazUIWindow.RequestDelayedFrame(ADelay: Integer);
var
  View: TTopazCocoaWindowContentView;
begin
  if (pthread_main_np = 0) or not Base.Initialized then begin
    RequestAnimationFrame;
    exit;
  end;
  View := TTopazCocoaWindowContentView(NSWindow(Base.Handle).contentView);
  NSObject.cancelPreviousPerformRequestsWithTarget_selector_object(View,
    objcselector('topazDelayedFrame'), nil);
  View.performSelector_withObject_afterDelay_inModes(
    objcselector('topazDelayedFrame'), nil, ADelay / 1000,
    NSArray.arrayWithObject(NSRunLoopCommonModes));
end;

procedure TTopazUIWindow.RequestAnimationFrame;
var
  View: TTopazCocoaWindowContentView;
  Delay: Double;
begin
  if pthread_main_np = 0 then begin
    RunCocoaCall(uccWindowRequestAnimationFrame, nil, @Self);
    exit;
  end;
  if not Base.Initialized then
    exit;
  View := TTopazCocoaWindowContentView(NSWindow(Base.Handle).contentView);
  if View.AnimationFramePending then
    exit;
  View.AnimationFramePending := True;
  Delay := View.AnimationFrameStart + 1 / 60 - NSProcessInfo.processInfo.systemUptime;
  if Delay > 1 / 60 then
    Delay := 1 / 60;
  if Delay < 0.001 then
    Delay := 0.001;
  View.performSelector_withObject_afterDelay_inModes(
    objcselector('topazAnimationFrame'), nil, Delay,
    NSArray.arrayWithObject(NSRunLoopCommonModes));
end;

procedure TTopazUIWindow.ShowAtScreen(X, Y: Integer; AAtPointer: Boolean);
var
  Call: TTopazUICocoaCall;
  Position: NSPoint;
  PrimaryFrame, Frame, WorkArea: NSRect;
  Screen: NSScreen;
begin
  if pthread_main_np = 0 then begin
    Call := TTopazUICocoaCall.Create;
    try
      Call.Kind := uccWindowShowAtScreen;
      Call.Window := @Self;
      Call.X := X;
      Call.Y := Y;
      Call.RelativeToParent := AAtPointer;
      TThread.Synchronize(nil, @Call.Execute);
    finally
      Call.Free;
    end;
    exit;
  end;
  EnsureCocoaWindow(@Self);
  if NSWindow(Base.Handle).parentWindow <> nil then
    NSWindow(Base.Handle).parentWindow.removeChildWindow(NSWindow(Base.Handle));
  Parent := nil;
  PTopazCocoaWindowMetadata(Base.Metadata)^.PopupMode := True;
  PTopazCocoaWindowMetadata(Base.Metadata)^.PopupSlideDirection := 1;
  Frame := NSWindow(Base.Handle).frame;
  if AAtPointer then
    Position := NSEvent.mouseLocation
  else begin
    PrimaryFrame := NSScreen(NSScreen.screens.objectAtIndex(0)).frame;
    Position := NSMakePoint(X, PrimaryFrame.origin.y + PrimaryFrame.size.height - Y);
  end;
  Position.y -= Frame.size.height;
  NSWindow(Base.Handle).setFrameOrigin(Position);
  Screen := NSWindow(Base.Handle).screen;
  if Screen = nil then
    Screen := NSScreen.mainScreen;
  if Screen = nil then
    raise EInvalidOperation.Create(TopazMessage(tmPopupWindowHasNoScreen));
  WorkArea := Screen.visibleFrame;
  Position.x := Max(WorkArea.origin.x, Min(Position.x,
    WorkArea.origin.x + WorkArea.size.width - Frame.size.width));
  Position.y := Max(WorkArea.origin.y, Min(Position.y,
    WorkArea.origin.y + WorkArea.size.height - Frame.size.height));
  NSWindow(Base.Handle).setFrameOrigin(Position);
  Show;
end;

procedure TTopazUIWindow.FadeIn(ADuration: Integer);
var
  Call: TTopazUICocoaCall;
  Target, Start: NSPoint;
  Frame: NSRect;
  Meta: PTopazCocoaWindowMetadata;
begin
  if pthread_main_np = 0 then begin
    Call := TTopazUICocoaCall.Create;
    try
      Call.Kind := uccWindowFadeIn;
      Call.Window := @Self;
      Call.Duration := ADuration;
      TThread.Synchronize(nil, @Call.Execute);
    finally
      Call.Free;
    end;
    exit;
  end;
  if ADuration <= 0 then begin
    NSWindow(Base.Handle).setAlphaValue(1);
    Opacity := 255;
    exit;
  end;
  Meta := PTopazCocoaWindowMetadata(Base.Metadata);
  Frame := NSWindow(Base.Handle).frame;
  Target := Frame.origin;
  Start := Target;
  if Meta^.PopupMode then begin
    Start.y += Meta^.PopupSlideDirection * 8;
    NSWindow(Base.Handle).setFrameOrigin(Start);
  end;
  NSWindow(Base.Handle).setAlphaValue(0);
  NSAnimationContext.beginGrouping;
  try
    NSAnimationContext.currentContext.setDuration(ADuration / 1000);
    NSWindow(NSWindow(Base.Handle).animator).setAlphaValue(1);
    if Meta^.PopupMode then begin
      Frame.origin := Target;
      NSWindow(NSWindow(Base.Handle).animator).setFrame_display(Frame, False);
    end;
  finally
    NSAnimationContext.endGrouping;
  end;
  Opacity := 255;
end;

procedure TTopazUIWindow.SetAnimationOpacity(AOpacity: Byte);
var
  Call: TTopazUICocoaCall;
begin
  if pthread_main_np = 0 then begin
    Call := TTopazUICocoaCall.Create;
    try
      Call.Kind := uccWindowSetAnimationOpacity;
      Call.Window := @Self;
      Call.Duration := AOpacity;
      TThread.Synchronize(nil, @Call.Execute);
    finally
      Call.Free;
    end;
    exit;
  end;
  NSWindow(Base.Handle).setAlphaValue(AOpacity / 255);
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

procedure TTopazUIApplication.SetName(const AValue: UnicodeString);
var
  S: NSString;
  Info: NSMutableDictionary;
begin
  FName := AValue;

  if pthread_main_np = 0 then begin
    RunCocoaCall(uccApplicationSetName, @Self);
    exit;
  end;

  if FName = '' then
    exit;

  S := UnicodeStringToNSString(FName);
  NSProcessInfo.processInfo.setProcessName(S);

  Info := NSMutableDictionary(NSBundle.mainBundle.infoDictionary);
  if Assigned(Info) and Info.isKindOfClass(NSMutableDictionary) then begin
    Info.setObject_forKey(S, NSStr('CFBundleName'));
    Info.setObject_forKey(S, NSStr('CFBundleDisplayName'));
  end;

  if Assigned(CocoaMenuBar) and (CocoaMenuBar.numberOfItems > 0) then begin
    CocoaMenuBar.itemAtIndex(0).setTitle(S);
    if Assigned(CocoaMenuBar.itemAtIndex(0).submenu) then begin
      CocoaMenuBar.itemAtIndex(0).submenu.setTitle(S);
      CocoaFillAppMenu(CocoaMenuBar.itemAtIndex(0).submenu, FName);
    end;
  end;

  if Assigned(NSApp) then
    MainMenu.Rebuild;
end;

procedure TopazUIFontFamilies(ANames: TStrings);
var
  List: NSArray;
  I: SizeInt;
begin
  List := NSFontManager.sharedFontManager.availableFontFamilies;
  for I := 0 to SizeInt(List.count) - 1 do
    ANames.Add(AnsiString(NSString(List.objectAtIndex(I)).UTF8String));
end;

procedure TTopazUIApplication.Init;
begin
  if pthread_main_np = 0 then begin
    RunCocoaCall(uccApplicationInit, @Self);
    exit;
  end;

  Animations := TTopazUIAnimationManager.Create;
  FReportingError := False;
  FLanguage := TopazDefaultUILanguage;
  FIcon := '';
  FIconHandle := nil;
  FIconImage := nil;
  FTasks := nil;
  FNextTaskID := 0;
  FTranslations := nil;
  FLanguageWarning := '';
  FProcessLanguage := '';
  FOriginalLocale := TopazUTF8Decode(TopazSetLocale(TOPAZ_LC_ALL, nil));
  FOriginalLanguageDefaults := NSUserDefaults.standardUserDefaults.
    volatileDomainForName(NSArgumentDomain).copy;
  MainMenu.Init(nil);
  TopazSystemLogStart(False);

  Terminated := False;

  NSApp := TTopazCocoaApplication.sharedApplication;
  FDefaultIconHandle := NSApp.applicationIconImage.copy;
  NSApp.setActivationPolicy(NSApplicationActivationPolicyRegular);
  NSApp.activateIgnoringOtherApps(True);
  NSApp.setMainMenu(CocoaMenuBar);

  if TopazDefaultApplicationName <> '' then
    SetName(TopazDefaultApplicationName)
  else
    SetName('Topaz');
  ApplyLanguage;

  PPI := Round(NSScreen.mainScreen.backingScaleFactor * 96);
end;

procedure TTopazUIApplication.Done;
begin
  if pthread_main_np = 0 then begin
    RunCocoaCall(uccApplicationDone, @Self);
    exit;
  end;

  FreeAndNil(Animations);
  ClearWindows;
  Handlers.Clear;
  CocoaDockMenu.release;
  CocoaDockMenu := nil;
  CocoaDockTargets.release;
  CocoaDockTargets := nil;
  ReleaseTasks;
  SetIcon('');
  if Assigned(FDefaultIconHandle) then
    NSImage(FDefaultIconHandle).release;
  FDefaultIconHandle := nil;
  MainMenu.Done;
  NSApp.setMainMenu(nil);

  if Assigned(FOriginalLanguageDefaults) then begin
    NSUserDefaults.standardUserDefaults.setVolatileDomain_forName(
      NSDictionary(FOriginalLanguageDefaults), NSArgumentDomain);
    NSDictionary(FOriginalLanguageDefaults).release;
    FOriginalLanguageDefaults := nil;
  end else
    NSUserDefaults.standardUserDefaults.removeVolatileDomainForName(NSArgumentDomain);

  if TopazSetLocale(TOPAZ_LC_ALL, PAnsiChar(UTF8Encode(FOriginalLocale))) = nil then
    raise EInvalidOperation.Create(TopazMessage(tmCannotRestoreTheOriginalProcessLocale));
end;

procedure TTopazUIApplication.ApplyLanguage;
var
  I: SizeInt;
  Defaults: NSUserDefaults;
  Domain: NSMutableDictionary;
  LocaleName, BaseLanguage, Prefix, PreviousLocale, Country: UnicodeString;
  Search: TSearchRec;
  Candidates: TStringList;
  Applied: Boolean;
  Parts: TStringArray;
begin
  if pthread_main_np = 0 then begin
    RunCocoaCall(uccApplicationApplyLanguage, @Self);
    exit;
  end;

  if FProcessLanguage <> FLanguage then begin
    Defaults := NSUserDefaults.standardUserDefaults;

    if Assigned(Defaults.volatileDomainForName(NSArgumentDomain)) then
      Domain := NSMutableDictionary.dictionaryWithDictionary(
        Defaults.volatileDomainForName(NSArgumentDomain))
    else
      Domain := NSMutableDictionary.dictionary;

    Domain.setObject_forKey(NSArray.arrayWithObject(
      UnicodeStringToNSString(FLanguage)), NSStr('AppleLanguages'));
    Parts := string(UTF8Encode(FLanguage)).Split(['-']);
    LocaleName := TopazUTF8Decode(Parts[0]);

    for I := 1 to High(Parts) do begin
      if Length(Parts[I]) = 2 then
        Parts[I] := UpperCase(Parts[I])
      else if Length(Parts[I]) = 4 then
        Parts[I][1] := UpCase(Parts[I][1]);
      LocaleName := LocaleName + '_' + TopazUTF8Decode(Parts[I]);
    end;

    BaseLanguage := Copy(FLanguage, 1, Pos('-', FLanguage + '-') - 1);
    PreviousLocale := TopazUTF8Decode(TopazSetLocale(TOPAZ_LC_ALL, nil));
    Candidates := TStringList.Create;
    try
      Candidates.Add(UTF8Encode(LocaleName + '.UTF-8'));

      if Pos('-', FLanguage) = 0 then begin
        Country := CocoaStr(NSString(NSLocale.currentLocale.objectForKey(NSLocaleCountryCode)));
        if Country <> '' then
          Candidates.Add(UTF8Encode(BaseLanguage + '_' + Country + '.UTF-8'));

        Prefix := BaseLanguage + '_';
        if FindFirst('/usr/share/locale/' + UTF8Encode(Prefix) + '*.UTF-8',
          faDirectory, Search) = 0 then begin
          repeat
            if (Search.Attr and faDirectory) <> 0 then
              Candidates.Add(Search.Name);
          until FindNext(Search) <> 0;
          FindClose(Search);
        end;
      end;

      Applied := False;
      for I := 0 to Candidates.Count - 1 do
        if TopazSetLocale(TOPAZ_LC_ALL, PAnsiChar(Candidates[I])) <> nil then begin
          LocaleName := TopazUTF8Decode(Copy(Candidates[I], 1,
            Pos('.', Candidates[I]) - 1));
          Applied := True;
          break;
        end;
    finally
      Candidates.Free;
    end;

    FLanguageWarning := '';

    if not Applied then begin
      if TopazSetLocale(TOPAZ_LC_ALL, PAnsiChar(UTF8Encode(PreviousLocale))) = nil then
        raise EInvalidOperation.Create(
            TopazMessage(tmCannotPreserveThePreviousProcessLocale));

      FLanguageWarning := TopazMessage(tmMacOSHasNoInstalledProcessLocaleFor, [FLanguage]);
      NSLog(NSStr('%@'), UnicodeStringToNSString(FLanguageWarning));
    end;

    Domain.setObject_forKey(UnicodeStringToNSString(LocaleName), NSStr('AppleLocale'));
    Defaults.setVolatileDomain_forName(Domain, NSArgumentDomain);
    FProcessLanguage := FLanguage;
    NSNotificationCenter.defaultCenter.postNotificationName_object(
      NSCurrentLocaleDidChangeNotification, nil);
  end;

  SetName(FName);
  for I := 0 to High(Windows) do
    Windows[I]^.MainMenu.Rebuild;
end;

procedure TTopazUIApplication.SetIcon(const AValue: UnicodeString);
var
  Image: TTopazUIGraphic;
begin
  if pthread_main_np = 0 then begin
    RunCocoaCall(uccApplicationSetIcon, @Self, nil, nil, [], False, AValue);
    exit;
  end;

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
begin
  if pthread_main_np = 0 then begin
    RunCocoaCall(uccApplicationSetIconImage, @Self, nil, nil, [], False, '', AImage);
    exit;
  end;

  if AImage <> nil then begin
    AImage.AddReference;
    NSApp.setApplicationIconImage(CocoaNSImage(AImage.Handle));
  end else
    NSApp.setApplicationIconImage(NSImage(FDefaultIconHandle));

  if FIconImage <> nil then
    FIconImage.ReleaseReference;

  FIconImage := AImage;
  FIconHandle := nil;
  FIcon := '';

  if AImage <> nil then
    FIcon := AImage.FileName;
end;

{ TTopazUIWindow }

procedure TTopazUIWindow.SetIconImage(AImage: TTopazUIGraphic);
var
  Picture: NSImage;
  Button: NSButton;
begin
  if pthread_main_np = 0 then begin
    RunCocoaCall(uccWindowSetIconImage, nil, @Self, nil, [], False, '', AImage);
    exit;
  end;

  Picture := nil;

  if AImage <> nil then
    AImage.AddReference;

  DetachCocoaWindowIcon(@Self);
  if (AImage <> nil) and (Base.Handle <> 0) and
    ((NSWindow(Base.Handle).styleMask and NSWindowStyleMaskTitled) <> 0) then begin
    NSWindow(Base.Handle).setRepresentedURL(NSURL.fileURLWithPath(NSSTR('/')));
    Button := NSWindow(Base.Handle).standardWindowButton(4);
    if Assigned(Button) then begin
      Picture := CocoaNSImage(AImage.Handle).copy;
      Picture.setSize(NSMakeSize(16, 16));
      Button.setImage(Picture);
    end;
  end;
  if IconImage <> nil then
    IconImage.ReleaseReference;

  IconHandle := Picture;
  IconImage := AImage;
end;

function GetsEvent(out event: NSEvent; constref app: PTopazUIApplication): Boolean; inline;
begin
  event := NSApp.nextEventMatchingMask_untilDate_inMode_dequeue(
    NSAnyEventMask,
    NSDate.distantFuture,
    NSDefaultRunLoopMode,
    True
  );
  Result := Assigned(event);
  if GetCurrentThreadID = MainThreadID then
    CheckSynchronize;
  app^.Animations.Update;
end;

type
  TCocoaPopupList = array of PTopazUIWindow;

var
  CocoaAppWasActive: Boolean = True;

function CocoaOpenPopup(AWindow: PTopazUIWindow): Boolean;
begin
  Result := Assigned(AWindow) and AWindow^.Base.Initialized and
    Assigned(AWindow^.Base.Metadata) and
    PTopazCocoaWindowMetadata(AWindow^.Base.Metadata)^.PopupMode and
    not AWindow^.PassivePopup and NSWindow(AWindow^.Base.Handle).isVisible;
end;

function CocoaDeepestPopups(AApp: PTopazUIApplication): TCocoaPopupList;
var
  I, J: SizeInt;
  HasChild: Boolean;
begin
  Result := nil;
  for I := 0 to High(AApp^.Windows) do begin
    if not CocoaOpenPopup(AApp^.Windows[I]) then
      continue;
    HasChild := False;
    for J := 0 to High(AApp^.Windows) do
      if (J <> I) and CocoaOpenPopup(AApp^.Windows[J]) and
        (AApp^.Windows[J]^.Parent = AApp^.Windows[I]) then begin
        HasChild := True;
        break;
      end;
    if not HasChild then
      Insert(AApp^.Windows[I], Result, Length(Result));
  end;
end;

function CocoaInPopupChain(APopup, AClicked: PTopazUIWindow): Boolean;
begin
  Result := APopup = AClicked;
  if not CocoaOpenPopup(AClicked) then
    exit;
  while not Result and CocoaOpenPopup(APopup) do begin
    APopup := APopup^.Parent;
    Result := APopup = AClicked;
  end;
end;

procedure CocoaBlurPopups(AApp: PTopazUIApplication; AClicked: PTopazUIWindow);
var
  Targets: TCocoaPopupList;
  I: SizeInt;
begin
  Targets := CocoaDeepestPopups(AApp);
  for I := 0 to High(Targets) do
    if not CocoaInPopupChain(Targets[I], AClicked) and CocoaOpenPopup(Targets[I]) then
      Targets[I]^.Base.SendEvent(TTopazUIEvent.Create(uieBlur, Targets[I]));
end;

procedure CocoaTrackPopupFocus(AApp: PTopazUIApplication; event: NSEvent);
var
  Clicked: PTopazUIWindow;
begin
  if NSApp.isActive <> CocoaAppWasActive then begin
    CocoaAppWasActive := NSApp.isActive;
    if not CocoaAppWasActive then
      CocoaBlurPopups(AApp, nil);
  end;
  if event = nil then
    exit;
  case event.type_ of
    NSLeftMouseDown, NSRightMouseDown, NSOtherMouseDown: begin
      Clicked := nil;
      if event.window <> nil then
        Clicked := TTopazCocoaWindowHelper.GetTopazWindow(event.window);
      CocoaBlurPopups(AApp, Clicked);
    end;
  end;
end;

function CocoaModalOver(AApp: PTopazUIApplication; AWindow: PTopazUIWindow): PTopazUIWindow;
var
  I: SizeInt;
  Candidate, Top: PTopazUIWindow;
  Floating: Boolean;
begin
  Result := nil;
  if not Assigned(AWindow) then
    exit;
  Top := nil;
  for I := 0 to High(AApp^.Windows) do begin
    Candidate := AApp^.Windows[I];
    if not Assigned(Candidate) or not Candidate^.Modal or not Candidate^.Base.Initialized or
      not NSWindow(Candidate^.Base.Handle).isVisible then
      continue;
    if not Assigned(Top) or (Candidate^.ModalStamp > Top^.ModalStamp) then
      Top := Candidate;
  end;
  Floating := AWindow^.PassivePopup or (Assigned(AWindow^.Base.Metadata) and
    PTopazCocoaWindowMetadata(AWindow^.Base.Metadata)^.PopupMode);
  if TopazModalBlocks(Top, AWindow, Floating) then
    Result := Top;
end;

var
  CocoaSwallowedButtons: set of Byte = [];

function CocoaSwallowClick(AApp: PTopazUIApplication; event: NSEvent): Boolean;
var
  Clicked, Blocking: PTopazUIWindow;
  Button: Byte;
begin
  Result := False;
  if event = nil then
    exit;
  case event.type_ of
    NSScrollWheel, NSKeyDown:
      Result := (event.window <> nil) and Assigned(CocoaModalOver(AApp,
        TTopazCocoaWindowHelper.GetTopazWindow(event.window)));
    NSLeftMouseDown, NSRightMouseDown, NSOtherMouseDown: begin
      if event.window <> nil then begin
        Blocking := CocoaModalOver(AApp,
          TTopazCocoaWindowHelper.GetTopazWindow(event.window));
        if Assigned(Blocking) then begin
          NSWindow(Blocking^.Base.Handle).makeKeyAndOrderFront(nil);
          Include(CocoaSwallowedButtons, Byte(event.buttonNumber));
          exit(True);
        end;
      end;
      if Length(CocoaDeepestPopups(AApp)) = 0 then
        exit;
      Clicked := nil;
      if event.window <> nil then
        Clicked := TTopazCocoaWindowHelper.GetTopazWindow(event.window);
      if CocoaOpenPopup(Clicked) then
        exit;
      Button := Byte(event.buttonNumber);
      Include(CocoaSwallowedButtons, Button);
      Result := True;
    end;
    NSLeftMouseUp, NSRightMouseUp, NSOtherMouseUp: begin
      Button := Byte(event.buttonNumber);
      if Button in CocoaSwallowedButtons then begin
        Exclude(CocoaSwallowedButtons, Button);
        Result := True;
      end;
    end;
    NSLeftMouseDragged, NSRightMouseDragged, NSOtherMouseDragged:
      Result := Byte(event.buttonNumber) in CocoaSwallowedButtons;
  end;
end;

function CocoaDispatchNativeEvent(event: NSEvent): Boolean;
var
  Wnd: PTopazUIWindow;
  Ev: TTopazUIEvent;
begin
  Result := False;

  if not Assigned(event) or not Assigned(event.window) or
    not TTopazCocoaWindowHelper.IsTopazWindow(event.window) then
    exit;

  Wnd := PTopazUIWindow(TTopazCocoaWindowHelper.GetTopazWindow(event.window));
  if not Assigned(Wnd) or not Wnd^.Base.Handlers.Has('nativemessage') then
    exit;

  Ev := TTopazUIEvent.Create(uieNativeMessage, Wnd);
  Ev.Native.Message := UInt64(event.type_);

  case event.type_ of
    NSAppKitDefined, NSSystemDefined, NSApplicationDefined, NSPeriodic: begin
      Ev.Native.Param1 := Int64(event.subtype);
      Ev.Native.Param2 := Int64(event.data1);
      Ev.Native.Param3 := Int64(event.data2);
    end;
  end;

  Result := Wnd^.Base.Handlers.Fire('nativemessage', @Ev);
end;

function CGEventSourceKeyState(AState: LongInt; AKey: Word): ByteBool; cdecl;
  external 'CoreGraphics' name 'CGEventSourceKeyState';

function CGEventSourceFlagsState(AState: LongInt): UInt64; cdecl;
  external 'CoreGraphics' name 'CGEventSourceFlagsState';

function TopazUIKeyDown(AVirtualKey: Integer): Boolean;

  function Flag(AMask: UInt64): Boolean;
  var
    Flags: UInt64;
  begin
    Flags := CGEventSourceFlagsState(0);
    if Assigned(NSApp) and Assigned(NSApp.currentEvent) then
      Flags := Flags or UInt64(NSApp.currentEvent.modifierFlags);
    Result := (Flags and AMask) <> 0;
  end;

  function Down(AMacKey: Word): Boolean;
  begin
    Result := CGEventSourceKeyState(1, AMacKey);
  end;

var
  I: Integer;
begin
  case AVirtualKey of
    16: exit(Flag($20000));
    17: exit(Flag($40000 or $100000));
    18: exit(Flag($80000));
    91, 92: exit(Flag($100000));
  end;
  Result := False;
  for I := 0 to High(COCOA_VK_TABLE) do
    if (COCOA_VK_TABLE[I] = AVirtualKey) and not (I in [52, 54..63, 76]) and Down(I) then
      exit(True);
end;

function TopazUIGetClipboard: UnicodeString;
var
  Pool: NSAutoreleasePool;
  Str: NSString;
begin
  Result := '';
  Pool := NSAutoreleasePool.alloc.init;
  try
    Str := NSPasteboard.generalPasteboard.stringForType(NSPasteboardTypeString);
    if Assigned(Str) then
      Result := CocoaStr(Str);
  finally
    Pool.release;
  end;
end;

procedure TopazUISetClipboard(const AText: UnicodeString);
var
  Pool: NSAutoreleasePool;
  Board: NSPasteboard;
begin
  Pool := NSAutoreleasePool.alloc.init;
  try
    Board := NSPasteboard.generalPasteboard;
    Board.clearContents;
    Board.setString_forType(UnicodeStringToNSString(AText), NSPasteboardTypeString);
  finally
    Pool.release;
  end;
end;

procedure TopazUIOpenUrl(const AUrl: UnicodeString);
var
  Pool: NSAutoreleasePool;
  URL: NSURL;
begin
  Pool := NSAutoreleasePool.alloc.init;
  try
    URL := NSURL.URLWithString(UnicodeStringToNSString(AUrl));
    if Assigned(URL) then
      NSWorkspace.sharedWorkspace.openURL(URL);
  finally
    Pool.release;
  end;
end;

procedure CocoaFlushLayouts(AApplication: PTopazUIApplication);
var
  I: SizeInt;
begin
  for I := 0 to High(AApplication^.Windows) do
    if Assigned(AApplication^.Windows[I]) then
      AApplication^.Windows[I]^.FlushLayout;
end;

var
  CocoaActivationTries: Integer = 0;

procedure CocoaEnsureActive(AApp: PTopazUIApplication);
var
  I: SizeInt;
begin
  if (CocoaActivationTries >= 30) or NSApp.isActive then begin
    if NSApp.isActive then
      CocoaActivationTries := 30;
    exit;
  end;
  Inc(CocoaActivationTries);
  NSApp.activateIgnoringOtherApps(True);
  NSRunningApplication.currentApplication.activateWithOptions(2);
  for I := 0 to High(AApp^.Windows) do
    if Assigned(AApp^.Windows[I]) and (AApp^.Windows[I]^.Base.Handle <> 0) and
      NSWindow(AApp^.Windows[I]^.Base.Handle).isVisible and
      (AApp^.Windows[I]^.Base.Metadata <> nil) and
      not PTopazCocoaWindowMetadata(AApp^.Windows[I]^.Base.Metadata)^.PopupMode then begin
      NSWindow(AApp^.Windows[I]^.Base.Handle).makeKeyAndOrderFront(nil);
      break;
    end;
end;

{ TTopazUIApplication }

procedure TTopazUIApplication.Run;
var
  I: SizeInt;
  Swallow: Boolean;
  event: NSEvent;
  Pool: NSAutoreleasePool;
begin
  if pthread_main_np = 0 then begin
    RunCocoaCall(uccApplicationRun, @Self);
    exit;
  end;

  Terminated := False;
  NSApp.finishLaunching;
  NSApp.setActivationPolicy(NSApplicationActivationPolicyRegular);
  NSApp.setMainMenu(CocoaMenuBar);
  NSApp.activateIgnoringOtherApps(True);
  for I := 0 to High(Windows) do
    if Assigned(Windows[I]) and (Windows[I]^.Base.Handle <> 0) and
      NSWindow(Windows[I]^.Base.Handle).isVisible and
      not PTopazCocoaWindowMetadata(Windows[I]^.Base.Metadata)^.PopupMode then begin
      NSWindow(Windows[I]^.Base.Handle).makeKeyAndOrderFront(nil);
      break;
    end;
  while not Terminated do begin
    Pool := NSAutoreleasePool.alloc.init;
    try
      if not GetsEvent(event, @Self) or (Length(Windows) < 1) then
        break;

      Swallow := CocoaSwallowClick(@Self, event);
      CocoaTrackPopupFocus(@Self, event);
      CocoaEnsureActive(@Self);
      if not Swallow and not CocoaDispatchNativeEvent(event) then
        NSApp.sendEvent(event);
      CocoaFlushLayouts(@Self);
      NSApp.updateWindows;
    finally
      Pool.release;
    end;
  end;

  Terminated := True;
end;

procedure TTopazUIApplication.UpdateEvents;
var
  Swallow: Boolean;
  event: NSEvent;
  Pool: NSAutoreleasePool;
begin
  if not Terminated then
    exit;
  if pthread_main_np = 0 then begin
    RunCocoaCall(uccApplicationUpdateEvents, @Self);
    exit;
  end;

  Pool := NSAutoreleasePool.alloc.init;
  try
    if GetsEvent(event, @Self) then begin
      Swallow := CocoaSwallowClick(@Self, event);
      CocoaTrackPopupFocus(@Self, event);
      if not Swallow and not CocoaDispatchNativeEvent(event) then
        NSApp.sendEvent(event);
      CocoaFlushLayouts(@Self);
      NSApp.updateWindows;
    end;
  finally
    Pool.release;
  end;
end;

procedure TTopazUIApplication.Terminate;
begin
  if pthread_main_np = 0 then begin
    RunCocoaCall(uccApplicationTerminate, @Self);
    exit;
  end;

  Terminated := True;
end;
