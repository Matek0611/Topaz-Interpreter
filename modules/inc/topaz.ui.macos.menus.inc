{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

const
  COCOA_MENU_ELEMENT_WIDTH = 240;
  COCOA_MENU_CONTROL_WIDTH = 220;

type
  TTopazDockTaskTarget = objcclass(NSObject)
  public
    Application: Pointer;
    TaskID: PtrUInt;
    procedure activate(sender: id); message 'activate:';
  end;

  { TTopazCocoaMenuMeta }

  TTopazCocoaMenuMeta = objcclass(NSObject)
  public
    Menu: NSMenu;
    Targets: NSMutableArray;
  end;

  { TTopazCocoaMenuTarget }

  TTopazCocoaMenuTarget = objcclass(NSObject)
  public
    ItemPtr: Pointer;
  public
    procedure itemActivated(sender: id); message 'itemActivated:';
  end;

  { TTopazCocoaMenuElementView }

  TTopazCocoaMenuElementView = objcclass(NSView)
  public
    ItemPtr: Pointer;
  public
    function acceptsFirstMouse(theEvent: NSEvent): ObjCBOOL; message 'acceptsFirstMouse:'; override;
    procedure drawRect(dirtyRect: NSRect); message 'drawRect:'; override;
    procedure mouseUp(theEvent: NSEvent); message 'mouseUp:'; override;
  end;

{ TTopazDockTaskTarget }

procedure TTopazDockTaskTarget.activate(sender: id);
begin
  PTopazUIApplication(Application)^.ExecuteTask(TaskID);
end;

{ TTopazUIApplication }

procedure TTopazUIApplication.PublishTasks;
var
  Menu: NSMenu;
  Targets: NSMutableArray;
  Target: TTopazDockTaskTarget;
  Item: NSMenuItem;
  I: SizeInt;
begin
  if pthread_main_np = 0 then begin
    RunCocoaCall(uccApplicationPublishTasks, @Self);
    exit;
  end;

  Menu := NSMenu.alloc.init;
  Targets := NSMutableArray.alloc.init;
  for I := 0 to High(FTasks) do begin
    Target := TTopazDockTaskTarget.alloc.init.autorelease;
    Target.Application := @Self;
    Target.TaskID := FTasks[I].ID;
    Targets.addObject(Target);
    Item := NSMenuItem.alloc.initWithTitle_action_keyEquivalent(
      UnicodeStringToNSString(FTasks[I].Text), objcselector('activate:'), NSStr('')).autorelease;
    Item.setTarget(Target);
    Menu.addItem(Item);
  end;
  CocoaDockMenu.release;
  CocoaDockTargets.release;
  CocoaDockMenu := Menu;
  CocoaDockTargets := Targets;
end;

{ TTopazCocoaMenuTarget }

procedure TTopazCocoaMenuTarget.itemActivated(sender: id);
var
  Item: PTopazUIContextMenuItem;
  Obj: NSObject;
begin
  Item := ItemPtr;

  if not Assigned(Item) then
    exit;

  Obj := NSObject(sender);

  if Obj.isKindOfClass(NSPopUpButton) then
    Item^.Text := CocoaStr(NSPopUpButton(Obj).titleOfSelectedItem)
  else if Obj.isKindOfClass(NSTextField) then
    Item^.Text := CocoaStr(NSTextField(Obj).stringValue);

  Item^.Activate;
end;

{ TTopazCocoaMenuElementView }

function TTopazCocoaMenuElementView.acceptsFirstMouse(theEvent: NSEvent): ObjCBOOL;
begin
  Result := True;
end;

procedure TTopazCocoaMenuElementView.drawRect(dirtyRect: NSRect);
var
  Item: PTopazUIContextMenuItem;
  Canvas: TTopazUIElementCanvas;
  I: SizeInt;
  E: PTopazUIElement;
  H: Double;
begin
  Item := ItemPtr;

  if not Assigned(Item) then
    exit;

  H := bounds.size.height;
  CocoaBeginCanvas(H, nil, Canvas);
  try
    for I := 0 to High(Item^.Elements) do begin
      E := Item^.Elements[I];

      if (E^.Properties.Kind = ekNative) or not E^.Properties.Visible then
        continue;

      Canvas.Save;
      Canvas.Translate(E^.Base.Box.Left, E^.Base.Box.Top);
      E^.Paint(Canvas, TTopazUIRect.Bounds(dirtyRect.origin.x - E^.Base.Box.Left,
        H - dirtyRect.origin.y - dirtyRect.size.height - E^.Base.Box.Top, dirtyRect.size.width,
        dirtyRect.size.height));
      Canvas.Restore;
    end;
  finally
    CocoaEndCanvas(Canvas);
  end;
end;

procedure TTopazCocoaMenuElementView.mouseUp(theEvent: NSEvent);
var
  Item: PTopazUIContextMenuItem;
  Pt: NSPoint;
  I: SizeInt;
  E, Hit: PTopazUIElement;
  Ev: TTopazUIEvent;
begin
  Item := ItemPtr;

  if not Assigned(Item) then
    exit;

  Pt := convertPoint_fromView(theEvent.locationInWindow, nil);
  Pt.y := bounds.size.height - Pt.y;

  for I := High(Item^.Elements) downto 0 do begin
    E := Item^.Elements[I];
    Hit := E^.HitTest(Pt.x - E^.Base.Box.Left, Pt.y - E^.Base.Box.Top);

    if not Assigned(Hit) then
      continue;

    Ev := TTopazUIEvent.Create(uieClick, Hit);
    Ev.LocalPosition := TPoint.Create(Round(Pt.x), Round(Pt.y));
    Ev.MouseButtons := 1;

    if not Hit^.Dispatch(@Ev) then
      DefaultClick(Hit, @Ev);

    setNeedsDisplay_(True);
    break;
  end;
end;

function CocoaKeyCodeStr(ACode: Integer): NSString;
var
  S: UnicodeString;
begin
  S := UnicodeString(UnicodeChar(ACode));
  Result := UnicodeStringToNSString(S);
end;

function CocoaMenuKey(const AShortcut: UnicodeString; out AMask: NSUInteger): NSString;
var
  Parts: TStringArray;
  Tok, Key: UnicodeString;
  I, N: Integer;
begin
  AMask := 0;
  Key := '';
  Parts := string(UTF8Encode(AShortcut)).Split(['+']);

  for I := 0 to High(Parts) do begin
    Tok := LowerCase(Trim(Parts[I]));

    if (Tok = 'ctrl') or (Tok = 'cmd') or (Tok = 'meta') or (Tok = 'control') then
      AMask := AMask or NSCommandKeyMask
    else if Tok = 'shift' then
      AMask := AMask or NSShiftKeyMask
    else if (Tok = 'alt') or (Tok = 'option') then
      AMask := AMask or NSAlternateKeyMask
    else
      Key := Tok;
  end;

  if Key = '' then
    exit(NSStr(''));

  if Length(Key) = 1 then begin
    if AMask and NSShiftKeyMask <> 0 then begin
      N := Pos(Key, UnicodeString('`1234567890-=[]\;'',./'));
      if N > 0 then
        Key := Copy(UnicodeString('~!@#$%^&*()_+{}|:"<>?'), N, 1)
      else
        Key := UnicodeUpperCase(Key);
    end;
    exit(UnicodeStringToNSString(Key));
  end;

  if (Key = 'enter') or (Key = 'return') then
    exit(UnicodeStringToNSString(#13));
  if (Key = 'esc') or (Key = 'escape') then
    exit(UnicodeStringToNSString(#27));
  if Key = 'space' then
    exit(UnicodeStringToNSString(' '));
  if Key = 'tab' then
    exit(UnicodeStringToNSString(#9));
  if Key = 'delete' then
    exit(CocoaKeyCodeStr($F728));
  if Key = 'backspace' then
    exit(UnicodeStringToNSString(#8));
  if Key = 'up' then
    exit(CocoaKeyCodeStr($F700));
  if Key = 'down' then
    exit(CocoaKeyCodeStr($F701));
  if Key = 'left' then
    exit(CocoaKeyCodeStr($F702));
  if Key = 'right' then
    exit(CocoaKeyCodeStr($F703));

  if (Key[1] = 'f') and TryStrToInt(Copy(Key, 2, Length(Key)), N) and (N >= 1) and (N <= 12) then
    exit(CocoaKeyCodeStr($F704 + N - 1));

  Result := NSStr('');
end;

function CocoaLayoutMenuElements(AItem: PTopazUIContextMenuItem; AWidth: Double): Double;
var
  Root: TTopazUIElement;
  I: SizeInt;
begin
  for I := 0 to High(AItem^.Elements) do begin
    AItem^.Elements[I]^.ParentType := eptMenuItem;
    AItem^.Elements[I]^.ParentMenuItem := AItem;
  end;

  Root.Init(ckContainer);
  Root.Children := AItem^.Elements;
  LayoutNode(@Root, AWidth, 0, True);
  Result := Root.Base.Box.Height;
  Root.Children := nil;
end;

function CocoaBuildMenu(var AItems: TTopazUIContextMenuItems; const ATitle: UnicodeString;
  ATargets: NSMutableArray): NSMenu; forward;

procedure CocoaAddMenuItem(AMenu: NSMenu; AItem: PTopazUIContextMenuItem; ATargets: NSMutableArray);
var
  MI: NSMenuItem;
  Target: TTopazCocoaMenuTarget;
  Mask: NSUInteger;
  Key: NSString;
  Holder: NSView;
  Pop: NSPopUpButton;
  Edit: NSTextField;
  Host: TTopazCocoaMenuElementView;
  Icon: NSImage;
  I: SizeInt;
  Idx: Integer;
  H: Double;
begin
  if not AItem^.Visible then
    exit;

  if AItem^.Kind = mikSeparator then begin
    AMenu.addItem(NSMenuItem.separatorItem);
    exit;
  end;

  Target := TTopazCocoaMenuTarget.alloc.init;
  Target.ItemPtr := AItem;
  ATargets.addObject(Target);
  Target.release;

  Key := CocoaMenuKey(AItem^.Shortcut, Mask);
  MI := NSMenuItem.alloc.initWithTitle_action_keyEquivalent(UnicodeStringToNSString(AItem^.Text),
    objcselector('itemActivated:'), Key).autorelease;
  MI.setTarget(Target);
  MI.setEnabled(AItem^.Enabled);
  MI.setTag(AItem^.Tag);

  if Mask <> 0 then
    MI.setKeyEquivalentModifierMask(Mask);

  if AItem^.Checked then
    MI.setState(NSOnState);

  if Assigned(AItem^.Icon) then begin
    Icon := NSImage(CocoaNSImage(AItem^.Icon).copy);
    Icon.setSize(NSMakeSize(16, 16));
    MI.setImage(Icon);
    Icon.release;
  end;

  case AItem^.Kind of
    mikCombobox: begin
      Holder := NSView.alloc.initWithFrame(NSMakeRect(0, 0, COCOA_MENU_CONTROL_WIDTH + 20, 28)).autorelease;
      Pop := NSPopUpButton.alloc.initWithFrame_pullsDown(NSMakeRect(10, 2, COCOA_MENU_CONTROL_WIDTH, 24),
        False).autorelease;
      Idx := -1;

      for I := 0 to High(AItem^.Values) do begin
        Pop.addItemWithTitle(UnicodeStringToNSString(AItem^.Values[I]));
        if AItem^.Values[I] = AItem^.Text then
          Idx := I;
      end;

      if Idx >= 0 then
        Pop.selectItemAtIndex(Idx);

      Pop.setTarget(Target);
      Pop.setAction(objcselector('itemActivated:'));
      Holder.addSubview(Pop);
      MI.setView(Holder);
    end;

    mikTextbox: begin
      Holder := NSView.alloc.initWithFrame(NSMakeRect(0, 0, COCOA_MENU_CONTROL_WIDTH + 20, 30)).autorelease;
      Edit := NSTextField.alloc.initWithFrame(NSMakeRect(10, 4, COCOA_MENU_CONTROL_WIDTH, 22)).autorelease;
      Edit.setStringValue(UnicodeStringToNSString(AItem^.Text));
      Edit.setTarget(Target);
      Edit.setAction(objcselector('itemActivated:'));
      Holder.addSubview(Edit);
      MI.setView(Holder);
    end;

    mikElement: begin
      H := CocoaLayoutMenuElements(AItem, COCOA_MENU_ELEMENT_WIDTH);
      Host := TTopazCocoaMenuElementView.alloc.initWithFrame(NSMakeRect(0, 0, COCOA_MENU_ELEMENT_WIDTH,
        H)).autorelease;
      Host.ItemPtr := AItem;
      MI.setView(Host);
    end;
  else
    if Length(AItem^.Subitems) > 0 then begin
      MI.setSubmenu(CocoaBuildMenu(AItem^.Subitems, AItem^.Text, ATargets));
      MI.setAction(nil);
    end;
  end;

  AMenu.addItem(MI);
end;

function CocoaBuildMenu(var AItems: TTopazUIContextMenuItems; const ATitle: UnicodeString;
  ATargets: NSMutableArray): NSMenu;
var
  I: SizeInt;
begin
  Result := NSMenu.alloc.initWithTitle(UnicodeStringToNSString(ATitle)).autorelease;
  Result.setAutoenablesItems(False);

  for I := 0 to High(AItems) do
    CocoaAddMenuItem(Result, @AItems[I], ATargets);
end;

procedure CocoaFillAppMenu(AMenu: NSMenu; const AName: UnicodeString);
var
  MI: NSMenuItem;
  Language: UnicodeString;
begin
  Language := 'en';
  if IsTopazApplicationInitialized then
    Language := TopazApplication^.Language;

  while AMenu.numberOfItems > 0 do
    AMenu.removeItemAtIndex(0);

  AMenu.addItem(NSMenuItem.alloc.initWithTitle_action_keyEquivalent(
    UnicodeStringToNSString(TopazUIText(uitAbout, Language) + AName),
    objcselector('orderFrontStandardAboutPanel:'), NSStr('')).autorelease);
  AMenu.addItem(NSMenuItem.separatorItem);
  AMenu.addItem(NSMenuItem.alloc.initWithTitle_action_keyEquivalent(
    UnicodeStringToNSString(TopazUIText(uitHide, Language) + AName), objcselector('hide:'),
    NSStr('h')).autorelease);

  MI := NSMenuItem.alloc.initWithTitle_action_keyEquivalent(
    UnicodeStringToNSString(TopazUIText(uitHideOthers, Language)), objcselector('hideOtherApplications:'),
    NSStr('h')).autorelease;
  MI.setKeyEquivalentModifierMask(NSCommandKeyMask or NSAlternateKeyMask);
  AMenu.addItem(MI);

  AMenu.addItem(NSMenuItem.alloc.initWithTitle_action_keyEquivalent(
    UnicodeStringToNSString(TopazUIText(uitShowAll, Language)), objcselector('unhideAllApplications:'),
    NSStr('')).autorelease);
  AMenu.addItem(NSMenuItem.separatorItem);
  AMenu.addItem(NSMenuItem.alloc.initWithTitle_action_keyEquivalent(
    UnicodeStringToNSString(TopazUIText(uitQuit, Language) + AName), objcselector('terminate:'),
    NSStr('q')).autorelease);
end;

function CocoaBuildMainMenu(var AItems: TTopazUIContextMenuItems; const AName: UnicodeString;
  ATargets: NSMutableArray): NSMenu;
var
  AppItem, MI: NSMenuItem;
  AppMenu: NSMenu;
  I: SizeInt;
begin
  Result := NSMenu.alloc.init.autorelease;
  AppItem := NSMenuItem.alloc.init.autorelease;
  AppMenu := NSMenu.alloc.initWithTitle(UnicodeStringToNSString(AName)).autorelease;
  CocoaFillAppMenu(AppMenu, AName);
  AppItem.setSubmenu(AppMenu);
  Result.addItem(AppItem);

  for I := 0 to High(AItems) do begin
    if not AItems[I].Visible then
      continue;

    MI := NSMenuItem.alloc.initWithTitle_action_keyEquivalent(
      UnicodeStringToNSString(AItems[I].Text), nil, NSStr('')).autorelease;
    MI.setSubmenu(CocoaBuildMenu(AItems[I].Subitems, AItems[I].Text, ATargets));
    Result.addItem(MI);
  end;
end;

function CocoaMenuMetaCreate(AMenu: NSMenu; ATargets: NSMutableArray): Pointer;
var
  Meta: TTopazCocoaMenuMeta;
begin
  Meta := TTopazCocoaMenuMeta.alloc.init;
  Meta.Menu := AMenu.retain;
  Meta.Targets := ATargets;
  Result := Meta;
end;

procedure CocoaMenuMetaFree(var AMeta: Pointer);
begin
  if not Assigned(AMeta) then
    exit;

  TTopazCocoaMenuMeta(AMeta).Menu.release;
  TTopazCocoaMenuMeta(AMeta).Targets.release;
  TTopazCocoaMenuMeta(AMeta).release;
  AMeta := nil;
end;

procedure CocoaApplyMenuAppearance(Menu: NSMenu; Appearance: NSAppearance);
var
  I: NSInteger;
  Item: NSMenuItem;
begin
  if not Assigned(Menu) then
    exit;
  if not Menu.respondsToSelector(objcselector('setAppearance:')) then
    raise EInvalidOperation.Create(TopazMessage(tmNativeMenuAppearanceIsUnavailable));
  Menu.performSelector_withObject(objcselector('setAppearance:'), Appearance);
  for I := 0 to NSInteger(Menu.numberOfItems) - 1 do begin
    Item := Menu.itemAtIndex(I);
    if Assigned(Item.submenu) then
      CocoaApplyMenuAppearance(Item.submenu, Appearance);
    if Assigned(Item.view) then
      Item.view.setAppearance(Appearance);
  end;
end;

procedure CocoaApplyMainMenu(AWindow: PTopazUIWindow);
var
  App: PTopazUIApplication;
begin
  App := nil;

  if Assigned(AWindow) then
    App := AWindow^.Application;

  if not Assigned(App) then
    App := TopazApplication;

  if Assigned(AWindow) and Assigned(AWindow^.MainMenu.Metadata) then
    NSApp.setMainMenu(TTopazCocoaMenuMeta(AWindow^.MainMenu.Metadata).Menu)
  else if Assigned(App) and Assigned(App^.MainMenu.Metadata) then
    NSApp.setMainMenu(TTopazCocoaMenuMeta(App^.MainMenu.Metadata).Menu)
  else if Assigned(CocoaMenuBar) then
    NSApp.setMainMenu(CocoaMenuBar);
  if Assigned(AWindow) and (AWindow^.Base.Handle <> 0) then
    CocoaApplyMenuAppearance(NSApp.mainMenu, NSWindow(AWindow^.Base.Handle).appearance);
end;

function CocoaAppName(AWindow: PTopazUIWindow): UnicodeString;
begin
  Result := 'Topaz';

  if Assigned(AWindow) and Assigned(AWindow^.Application) and (AWindow^.Application^.Name <> '') then
    Result := AWindow^.Application^.Name
  else if IsTopazApplicationInitialized and (TopazApplication^.Name <> '') then
    Result := TopazApplication^.Name;
end;

{ TTopazUIMainMenu }

procedure TTopazUIMainMenu.Init(AWindow: PTopazUIWindow);
begin
  Metadata := nil;
  Window := AWindow;
  Items := nil;
end;

procedure TTopazUIMainMenu.Done;
var I: SizeInt;
begin
  CocoaMenuMetaFree(Metadata);
  for I := 0 to High(Items) do
    Items[I].Done;
  Items := nil;
end;

procedure TTopazUIMainMenu.Rebuild;
var
  Targets: NSMutableArray;
  Menu: NSMenu;
begin
  if pthread_main_np = 0 then
    exit;

  CocoaMenuMetaFree(Metadata);

  if Length(Items) > 0 then begin
    Targets := NSMutableArray.alloc.init;
    Menu := CocoaBuildMainMenu(Items, CocoaAppName(Window), Targets);
    Metadata := CocoaMenuMetaCreate(Menu, Targets);
  end;

  if Assigned(NSApp) and (not Assigned(Window) or ((Window^.Base.Handle <> 0) and
    NSWindow(Pointer(Window^.Base.Handle)).isKeyWindow)) then
    CocoaApplyMainMenu(Window);
end;

{ TTopazUIContextMenu }

procedure TTopazUIContextMenu.Init;
begin
  Metadata := nil;
  ReferenceCount := 1;
  NextItemTag := 0;
  Items := nil;
end;

procedure TTopazUIContextMenu.Done;
var I: SizeInt;
begin
  CocoaMenuMetaFree(Metadata);
  for I := 0 to High(Items) do
    Items[I].Done;
  Items := nil;
end;

procedure TTopazUIContextMenu.Rebuild;
var
  Targets: NSMutableArray;
  Menu: NSMenu;
begin
  if pthread_main_np = 0 then
    exit;

  CocoaMenuMetaFree(Metadata);
  Targets := NSMutableArray.alloc.init;
  Menu := CocoaBuildMenu(Items, '', Targets);
  Metadata := CocoaMenuMetaCreate(Menu, Targets);
end;

procedure TTopazUIContextMenu.Show(AHandle: TTopazUIHandle; X, Y: SizeInt);
var
  View: NSView;
begin
  if (AHandle = 0) or (pthread_main_np = 0) then
    exit;

  Rebuild;
  View := NSWindow(AHandle).contentView;
  CocoaApplyMenuAppearance(TTopazCocoaMenuMeta(Metadata).Menu, NSWindow(AHandle).appearance);

  TTopazCocoaMenuMeta(Metadata).Menu.popUpMenuPositioningItem_atLocation_inView(nil,
    NSMakePoint(X, View.bounds.size.height - Y), View);
end;
