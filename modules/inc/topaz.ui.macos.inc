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

function NSMakeScaledRect(a: PTopazUIApplication; x, y: CGFloat; w, h: CGFloat): NSRect;
begin
  Result := NSMakeRect(
    a^.ScaleValue(x), a^.ScaleValue(y), a^.ScaleValue(w), a^.ScaleValue(h)
  );
end;

procedure InitializeUI;
begin
  FinalizeUI;
  MainPool := NSAutoreleasePool.alloc.init;

  MainMenu := NSMenu.alloc.init.autorelease;
  //MainMenu.addItem(NSMenuItem.alloc.initWithTitle_action_keyEquivalent(NSSTR(#$EF#$A3#$BF), nil, nil).autorelease);
end;

procedure FinalizeUI;
begin
  if Assigned(MainPool) then begin
    MainPool.release;
    MainPool := nil;
  end;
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

type

  { TTopazCocoaWindow }

  TTopazCocoaWindow = objcclass(NSWindow)
  public
    TopazWindowPtr: Pointer;
  end;

  { TTopazCocoaWindowDelegate }

  TTopazCocoaWindowDelegate = objcclass(NSObject, NSWindowDelegateProtocol)
  public
    procedure windowWillClose(notification: NSNotification); message 'windowWillClose:';
  end;

{ TTopazCocoaWindowDelegate }

procedure TTopazCocoaWindowDelegate.windowWillClose(notification: NSNotification
  );
var
  WindowObject: NSWindow;
  CurrentWindow: TTopazCocoaWindow;
  WndPtr: PTopazUIWindow;
begin
  WindowObject := NSWindow(notification.object_);

  if not WindowObject.isKindOfClass(TTopazCocoaWindow) then
    exit;

  CurrentWindow := TTopazCocoaWindow(WindowObject);
  WndPtr := CurrentWindow.TopazWindowPtr;

  if not Assigned(WndPtr) or not Assigned(WndPtr^.Application) then
    exit;

  WndPtr^.Application^.RemoveWindow(WndPtr);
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
  Titlebar.Buttons := [wtbMinimize, wtbMaximizeOrRestore, wtbClose];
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

  Base.Handle := UInt64(TTopazCocoaWindow.alloc.initWithContentRect_styleMask_backing_defer(
    NSMakeScaledRect(Application, Base.Box.Left, Base.Box.Top, Base.Box.Width, Base.Box.Height),
    TOPAZ_WND_BORDER_STYLES[Border.Style], NSBackingStoreBuffered, false
  ));

  TTopazCocoaWindow(Base.Handle).TopazWindowPtr := ASelf;
  TTopazCocoaWindow(Base.Handle).setDelegate(TTopazCocoaWindowDelegate.alloc.init.autorelease);
  TTopazCocoaWindow(Base.Handle).setReleasedWhenClosed(false);

  if Assigned(Parent) then
    TTopazCocoaWindow(Base.Handle).setParentWindow(TTopazCocoaWindow(Parent^.Base.Handle));

  Update(wupAll);
end;

procedure TTopazUIWindow.Done;
begin
  if not Base.Initialized then
    exit;

  TTopazCocoaWindow(Base.Handle).close;
  TTopazCocoaWindow(Base.Handle).release;
end;

procedure TTopazUIWindow.Update(AParts: TTopazUIWindowUpdateParts);

  procedure UpdateTitlebarAndBorders; inline;
  var
    wndmask: NSUInteger = 0;
    wndb: Boolean;    toolbar: NSToolbar;
  begin
    wndmask := TOPAZ_WND_BORDER_STYLES[Border.Style];

    if Titlebar.Buttons <> [] then begin
      wndmask := wndmask or NSWindowStyleMaskClosable;

      if wtbMinimize in Titlebar.Buttons then
        wndmask := wndmask or NSWindowStyleMaskMiniaturizable;
    end;

    if Resizeable then
      wndmask := wndmask or NSWindowStyleMaskResizable;

    TTopazCocoaWindow(Base.Handle).setStyleMask(wndmask);

    if Titlebar.Buttons <> [] then begin
      TTopazCocoaWindow(Base.Handle).standardWindowButton(NSWindowCloseButton).setEnabled(wtbClose in Titlebar.Buttons);

      if Titlebar.Buttons = [wtbClose] then
        TTopazCocoaWindow(Base.Handle).standardWindowButton(NSWindowMiniaturizeButton).setHidden(true)
      else
        TTopazCocoaWindow(Base.Handle).standardWindowButton(NSWindowMiniaturizeButton).setEnabled(wtbMinimize in Titlebar.Buttons);

      TTopazCocoaWindow(Base.Handle).standardWindowButton(NSWindowZoomButton).setHidden(not (wtbMaximizeOrRestore in Titlebar.Buttons));
    end;

    if Border.Style in [wbsDialog, wbsUtility] then begin
      toolbar := NSToolbar.alloc.init.autorelease;
      toolbar.setDisplayMode(NSToolbarDisplayModeIconOnly);
      if toolbar.respondsToSelector(sel_registerName('setToolbarStyle')) then
        objc_msgSend(toolbar, sel_registerName('setToolbarStyle'), 4 {NSToolbarStyleUnifiedCompact});
      TTopazCocoaWindow(Base.Handle).setToolbar(toolbar);
    end;
  end;

  procedure UpdateBoxBounds; inline;
  begin

  end;

  procedure UpdateBoxPadding; inline;
  //var
  //  padding: MARGINS;
  begin
    //if (Border.Style = wbsPlain) or not Assigned(DwmExtendFrameIntoClientArea) or not Assigned(Application) then
    //  exit;
    //
    //padding.cxLeftWidth := Application^.ScaleValue(Base.Box.Padding.Left);
    //padding.cyTopHeight := Application^.ScaleValue(Base.Box.Padding.Top);
    //padding.cxRightWidth := Application^.ScaleValue(Base.Box.Padding.Right);
    //padding.cyBottomHeight := Application^.ScaleValue(Base.Box.Padding.Bottom);
    //
    //DwmExtendFrameIntoClientArea(Base.Handle, @padding);
    //WindowFrameChanged(Base.Handle);
  end;

  procedure UpdateTitle; inline;
  begin
    TTopazCocoaWindow(Base.Handle).setTitle(UnicodeStringToNSString(Titlebar.Title));
  end;

  procedure UpdateTitlebarColor; inline;
  //const
  //  DWMWA_BORDER_COLOR = 34;
  //  DWMWA_CAPTION_COLOR = 35;
  //var
  //  tbcolor: TCOLORREF;
  begin
    //if not Assigned(DwmSetWindowAttribute) then
    //  exit;
    //
    //if weBlur in Effects then
    //  tbcolor := $FFFFFFFE
    //else
    //  tbcolor := TopazToColorRef(Titlebar.Color);
    //
    //DwmSetWindowAttribute(Base.Handle, DWMWA_CAPTION_COLOR, @tbcolor, SizeOf(tbcolor));
    //
    //if not (Border.Visible) or (Border.Color.IsTransparent) then
    //  tbcolor := $FFFFFFFE
    //else
    //  tbcolor := TopazToColorRef(Border.Color);
    //
    //DwmSetWindowAttribute(Base.Handle, DWMWA_BORDER_COLOR, @tbcolor, SizeOf(tbcolor));
  end;

  procedure UpdateEffects; inline;
  //const
  //  DWMWA_USE_HOSTBACKDROPBRUSH = 19;
  //  DWMWA_USE_IMMERSIVE_DARK_MODE = 20;
  //  DWMWA_WINDOW_CORNER_PREFERENCE = 33;
  //  DWMWA_SYSTEMBACKDROP_TYPE = 38;
  //  CS_DROPSHADOW = $00020000;
  //  DWMWCP_ROUND: Byte = 2;
  //  DARK_BOOL: Boolean = true;
  //  BACKDROP_VALUE: Int32 = 4;
  //  FULL_MARGINS: TMargins = (cxLeftWidth: -1; cxRightWidth: -1; cyTopHeight: -1; cyBottomHeight: -1);
  //var
  //  hostbrush: Boolean;
  //  shadowclsl: LONG_PTR;
  begin
    //if not Assigned(DwmSetWindowAttribute) then
    //  exit;
    //
    //if weDark in Effects then
    //  DwmSetWindowAttribute(Base.Handle, DWMWA_USE_IMMERSIVE_DARK_MODE, @DARK_BOOL, SizeOf(DARK_BOOL));
    //
    //hostbrush := weBlur in Effects;
    //DwmSetWindowAttribute(Base.Handle, DWMWA_USE_HOSTBACKDROPBRUSH, @hostbrush, SizeOf(hostbrush));
    //
    //if weBlur in Effects then begin
    //  DwmExtendFrameIntoClientArea(Base.Handle, @FULL_MARGINS);
    //  DwmSetWindowAttribute(Base.Handle, DWMWA_SYSTEMBACKDROP_TYPE, @BACKDROP_VALUE, SizeOf(BACKDROP_VALUE));
    //end;
    //
    //DwmSetWindowAttribute(Base.Handle, DWMWA_WINDOW_CORNER_PREFERENCE, @DWMWCP_ROUND, SizeOf(DWMWCP_ROUND));
    //
    //shadowclsl := GetClassLongPtrW(Base.Handle, GCL_STYLE);
    //if (weShadow in Effects) and (Border.Style = wbsPlain) and ((shadowclsl and CS_DROPSHADOW) = 0) then
    //  SetClassLongPtrW(Base.Handle, GCL_STYLE, shadowclsl or CS_DROPSHADOW)
    //else if (shadowclsl and CS_DROPSHADOW) <> 0 then
    //  SetClassLongPtrW(Base.Handle, GCL_STYLE, shadowclsl and not CS_DROPSHADOW);
    //
    //WindowFrameChanged(Base.Handle);
  end;

  procedure UpdateOpacity; inline;
  begin
    //exstyle := GetWindowLong(Base.Handle, GWL_EXSTYLE);
    //
    //if Opacity = 255 then begin
    //  if (exstyle and WS_EX_LAYERED) <> 0 then
    //    SetWindowLong(Base.Handle, GWL_EXSTYLE, exstyle and not WS_EX_LAYERED);
    //  RedrawWindow(Base.Handle, nil, 0, RDW_ERASE or RDW_INVALIDATE or RDW_FRAME or RDW_ALLCHILDREN);
    //end else begin
    //  if (exstyle and WS_EX_LAYERED) = 0 then
    //    SetWindowLong(Base.Handle, GWL_EXSTYLE, exstyle or WS_EX_LAYERED);
    //  SetLayeredWindowAttributes(Base.Handle, 0, Opacity, LWA_ALPHA);
    //end;
  end;

begin
  if not Base.Initialized then
    exit;

  if [wupBorderStyle, wupTitlebarButtons, wupResizeable] * AParts <> [] then
    UpdateTitlebarAndBorders;

  if wupBoxBounds in AParts then
    UpdateBoxBounds;

  if wupBoxPadding in AParts then
    UpdateBoxPadding;

  if wupTitle in AParts then
    UpdateTitle;

  if wupTitlebarColor in AParts then
    UpdateTitlebarColor;

  UpdateEffects;

  if wupOpacity in AParts then
    UpdateOpacity;

  //if wupTitlebarVisibility in AParts then
  //  WindowFrameChanged(Base.Handle);
end;

procedure TTopazUIWindow.Show;
begin
  TTopazCocoaWindow(Base.Handle).makeKeyAndOrderFront(nil);
end;

type

  { TTopazCocoaApplication }

  TTopazCocoaApplication = objcclass(NSApplication)

  end;

{ TTopazUIApplication }

procedure TTopazUIApplication.Init;
begin
  Terminated := false;

  NSApp := TTopazCocoaApplication.sharedApplication;
  NSApp.setActivationPolicy(NSApplicationActivationPolicyRegular);
  NSApp.activateIgnoringOtherApps(true);
  NSApp.setMainMenu(MainMenu);

  PPI := Round(NSScreen.mainScreen.backingScaleFactor * 96);
end;

procedure TTopazUIApplication.Done;
begin
  ClearWindows;

end;

procedure TTopazUIApplication.Run;
var
  event: NSEvent;

  function GetsEvent: Boolean; inline;
  begin
    event := NSApp.nextEventMatchingMask_untilDate_inMode_dequeue(
      NSAnyEventMask,
      NSDate.distantFuture,
      NSDefaultRunLoopMode,
      true
    );
    Result := Assigned(event);
  end;

begin
  while not Terminated and GetsEvent do begin
    if Length(Windows) < 1 then
      break;

    NSApp.sendEvent(event);
    NSApp.updateWindows;
  end;

  Terminated := true;
end;

