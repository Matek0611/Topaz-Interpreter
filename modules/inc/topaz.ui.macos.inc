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

function NSMakeScaledRect(a: PTopazUIWindow; x, y: CGFloat; w, h: CGFloat): NSRect;
begin
  Result := NSMakeRect(
    a^.ScaleValue(x), a^.ScaleValue(y), a^.ScaleValue(w), a^.ScaleValue(h)
  );
end;

function TopazToNSColor(AColor: TTopazUIColor): NSColor;
begin          
  Result := NSColor.colorWithCalibratedRed_green_blue_alpha(
    (AColor shr 24) / 255,
    ((AColor shr 16) and $FF) / 255,
    ((AColor shr 8) and $FF) / 255,
    (AColor and $FF) / 255
  );
end;

procedure InitializeUI;
begin
  FinalizeUI;
  MainPool := NSAutoreleasePool.alloc.init;

  MainMenu := NSMenu.alloc.init.autorelease;
  MainMenu.addItem(NSMenuItem.alloc.init.autorelease);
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

  { TTopazCocoaPanelWindow }

  TTopazCocoaPanelWindow = objcclass(NSPanel)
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
  WndPtr: PTopazUIWindow;
begin
  WindowObject := NSWindow(notification.object_);

  if WindowObject.isKindOfClass(TTopazCocoaWindow) then
    WndPtr := TTopazCocoaWindow(WindowObject).TopazWindowPtr
  else if WindowObject.isKindOfClass(TTopazCocoaPanelWindow) then
    WndPtr := TTopazCocoaPanelWindow(WindowObject).TopazWindowPtr
  else
    exit;

  if not Assigned(WndPtr) or not Assigned(WndPtr^.Application) then
    exit;

  WndPtr^.Application^.RemoveWindow(WndPtr);
end;

procedure RecreateWnd(constref AWnd: PTopazUIWindow); inline;
{$define
  RecreateWnd_Window_Init_TEMPLATE := alloc.initWithContentRect_styleMask_backing_defer(
    NSMakeScaledRect(AWnd, AWnd^.Base.Box.Left, AWnd^.Base.Box.Top, AWnd^.Base.Box.Width, AWnd^.Base.Box.Height),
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
    AWnd^.Done;
  end;

  if AWnd^.Border.Style in [wbsNormal, wbsPlain] then begin
    AWnd^.Base.Handle := UInt64(TTopazCocoaWindow.RecreateWnd_Window_Init_TEMPLATE);
    TTopazCocoaWindow(AWnd^.Base.Handle).TopazWindowPtr := AWnd;
  end else begin
    AWnd^.Base.Handle := UInt64(TTopazCocoaPanelWindow.RecreateWnd_Window_Init_TEMPLATE);
    TTopazCocoaPanelWindow(AWnd^.Base.Handle).TopazWindowPtr := AWnd;
  end;

  NSWindow(AWnd^.Base.Handle).setDelegate(TTopazCocoaWindowDelegate.alloc.init.autorelease);
  NSWindow(AWnd^.Base.Handle).setReleasedWhenClosed(true);

  if Assigned(AWnd^.Parent) then
    NSWindow(AWnd^.Base.Handle).setParentWindow(NSWindow(AWnd^.Parent^.Base.Handle));

  if Assigned(AWnd^.Base.Events) then
    AWnd^.Base.Events(uieCreate, nil, nil);
end;

{ TTopazUIWindow }

procedure TTopazUIWindow.Init(ASelf: PTopazUIWindow;
  AApplication: PTopazUIApplication; AParent: PTopazUIWindow);
begin
  if not Assigned(ASelf) then
    exit;

  Application := AApplication;
  Parent := AParent;
  SelfPtr := ASelf;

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

  RecreateWnd(ASelf);
  Update(wupAll);
end;

procedure TTopazUIWindow.Done;
begin
  if not Base.Initialized then
    exit;

  if Assigned(Base.Events) then
    Base.Events(uieDestroy, nil, nil);

  NSWindow(Base.Handle).close;
end;

procedure TTopazUIWindow.Update(AParts: TTopazUIWindowUpdateParts);

  procedure UpdateTitlebarAndBorders; inline;
  var
    wndmask: NSUInteger = 0;
  begin
    RecreateWnd(SelfPtr);

    wndmask := TOPAZ_WND_BORDER_STYLES[Border.Style];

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

      NSWindow(Base.Handle).standardWindowButton(NSWindowZoomButton).setHidden(not (wtbMaximizeOrRestore in Titlebar.Buttons));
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
    NSWindow(Base.Handle).setTitle(UnicodeStringToNSString(Titlebar.Title));
  end;

  procedure UpdateTitlebarColor; inline;
  var
    tbcolor: NSColor;
  begin
    NSWindow(Base.Handle).setTitlebarAppearsTransparent(true);

    if weBlur in Effects then
      tbcolor := TopazToNSColor($FFFFFF00)
    else
      tbcolor := TopazToNSColor(Titlebar.Color);



    //DwmSetWindowAttribute(Base.Handle, DWMWA_CAPTION_COLOR, @tbcolor, SizeOf(tbcolor));
    //
    //if not (Border.Visible) or (Border.Color.IsTransparent) then
    //  tbcolor := $FFFFFFFE
    //else
    //  tbcolor := TopazToColorRef(Border.Color);
    //
    //DwmSetWindowAttribute(Base.Handle, DWMWA_BORDER_COLOR, @tbcolor, SizeOf(tbcolor));
  end;

  procedure UpdateColor; inline;
  begin
    NSWindow(Base.Handle).setBackgroundColor(TopazToNSColor(Color));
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

  if wupColor in AParts then
    UpdateColor;

  UpdateEffects;

  if wupOpacity in AParts then
    UpdateOpacity;

  //if wupTitlebarVisibility in AParts then
  //  WindowFrameChanged(Base.Handle);
end;

procedure TTopazUIWindow.Show;
begin
  NSWindow(Base.Handle).makeKeyAndOrderFront(nil);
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

