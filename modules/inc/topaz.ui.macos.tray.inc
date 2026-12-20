{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}


type
  TTopazCocoaTrayTarget = objcclass(NSObject)
  public
    Owner: Pointer;
  public
    procedure trayClicked(sender: id); message 'trayClicked:';
  end;

  PTopazCocoaTrayMeta = ^TTopazCocoaTrayMeta;

  { TTopazCocoaTrayMeta }

  TTopazCocoaTrayMeta = record
    Item: NSStatusItem;
    Target: TTopazCocoaTrayTarget;
    Image: NSImage;
  end;

const
  COCOA_STATUS_ITEM_VARIABLE = -1.0;
  COCOA_STATUS_ICON_SIZE = 18;

{ TTopazCocoaTrayTarget }

procedure TTopazCocoaTrayTarget.trayClicked(sender: id);
var
  Tray: PTopazUITray;
  Meta: PTopazCocoaTrayMeta;
  Event: TTopazUIEvent;
begin
  Tray := PTopazUITray(Owner);
  if Tray = nil then
    exit;
  Meta := PTopazCocoaTrayMeta(Tray^.Metadata);
  Event := TTopazUIEvent.Create(uieClick, Tray);
  Event.Text := 'click';
  try
    Tray^.Handlers.Fire('click', @Event);
    if (Tray^.Menu <> nil) and (Meta <> nil) then begin
      Tray^.Menu^.Rebuild;
      if Tray^.Menu^.Metadata <> nil then
        Meta^.Item.popUpStatusItemMenu(TTopazCocoaMenuMeta(Tray^.Menu^.Metadata).Menu);
    end;
  except
    on E: Exception do
      if IsTopazApplicationInitialized then
        TopazApplication^.ReportError(TopazUTF8Decode(E.Message), 'Tray icon', 'Exception');
  end;
end;

procedure CocoaTrayApplyIcon(ATray: PTopazUITray);
var
  Meta: PTopazCocoaTrayMeta;
  Fresh: NSImage;
begin
  Meta := PTopazCocoaTrayMeta(ATray^.Metadata);
  if Meta^.Image <> nil then begin
    Meta^.Image.release;
    Meta^.Image := nil;
  end;
  if ATray^.Icon <> nil then begin
    Fresh := CocoaNSImage(ATray^.Icon.Handle);
    if Fresh <> nil then begin
      Meta^.Image := NSImage(Fresh.copy);
      Meta^.Image.setSize(NSMakeSize(COCOA_STATUS_ICON_SIZE, COCOA_STATUS_ICON_SIZE));
    end;
  end;
  if Meta^.Item <> nil then
    Meta^.Item.setImage(Meta^.Image);
end;

function TopazUIWorkArea: TRect;
var
  Frame, Visible: NSRect;
begin
  Frame := NSScreen.mainScreen.frame;
  Visible := NSScreen.mainScreen.visibleFrame;
  Result := TRect.Create(Round(Visible.origin.x),
    Round(Frame.size.height - Visible.origin.y - Visible.size.height),
    Round(Visible.origin.x + Visible.size.width),
    Round(Frame.size.height - Visible.origin.y));
end;

{ TTopazUITray }

procedure TTopazUITray.Init;
var
  Meta: PTopazCocoaTrayMeta;
begin
  New(Meta);
  Meta^.Item := nil;
  Meta^.Image := nil;
  Meta^.Target := TTopazCocoaTrayTarget.alloc.init;
  Meta^.Target.Owner := @Self;
  Metadata := Meta;
  Tooltip := '';
  Icon := nil;
  Menu := nil;
  Visible := False;
  Handlers := Default(TTopazUIEventHandlers);
end;

procedure TTopazUITray.Done;
var
  Meta: PTopazCocoaTrayMeta;
begin
  Meta := PTopazCocoaTrayMeta(Metadata);
  if Meta = nil then
    exit;
  Metadata := nil;
  if Meta^.Item <> nil then begin
    NSStatusBar.systemStatusBar.removeStatusItem(Meta^.Item);
    Meta^.Item.release;
  end;
  if Meta^.Image <> nil then
    Meta^.Image.release;
  Meta^.Target.Owner := nil;
  Meta^.Target.release;
  Dispose(Meta);
  Handlers.Clear;
  if Menu <> nil then begin
    Menu^.ReleaseReference;
    Menu := nil;
  end;
  if Icon <> nil then begin
    Icon.ReleaseReference;
    Icon := nil;
  end;
end;

procedure TTopazUITray.Update;
var
  Meta: PTopazCocoaTrayMeta;
begin
  Meta := PTopazCocoaTrayMeta(Metadata);
  if Visible and (Meta^.Item = nil) then begin
    Meta^.Item := NSStatusBar.systemStatusBar.statusItemWithLength(COCOA_STATUS_ITEM_VARIABLE);
    Meta^.Item.retain;
    Meta^.Item.setHighlightMode(True);
    Meta^.Item.setTarget(Meta^.Target);
    Meta^.Item.setAction(objcselector('trayClicked:'));
    Meta^.Item.setImage(Meta^.Image);
  end else if not Visible and (Meta^.Item <> nil) then begin
    NSStatusBar.systemStatusBar.removeStatusItem(Meta^.Item);
    Meta^.Item.release;
    Meta^.Item := nil;
  end;
  if Meta^.Item <> nil then
    Meta^.Item.setToolTip(UnicodeStringToNSString(Tooltip));
end;

procedure TTopazUITray.SetIcon(AImage: TTopazUIGraphic);
begin
  if AImage <> nil then
    AImage.AddReference;
  if Icon <> nil then
    Icon.ReleaseReference;
  Icon := AImage;
  CocoaTrayApplyIcon(@Self);
end;

procedure TTopazUITray.SetMenu(AMenu: PTopazUIContextMenu);
begin
  if AMenu = Menu then
    exit;
  if AMenu <> nil then
    AMenu^.AddReference;
  if Menu <> nil then
    Menu^.ReleaseReference;
  Menu := AMenu;
end;

function TTopazUITray.Notify(const ATitle, AText: UnicodeString; AKind,
  ATimeout: Integer; AImage: TTopazUIGraphic): Boolean;
begin
  Result := False;
end;

function TopazUIToastSupported: Boolean;
begin
  Result := False;
end;

{ TTopazUIToast }

procedure TTopazUIToast.Init;
begin
  Metadata := nil;
  Handlers := Default(TTopazUIEventHandlers);
end;

procedure TTopazUIToast.Done;
begin
  Handlers.Clear;
end;

function TTopazUIToast.Show(const AXml, ATag, AGroup, AData, AInputs: UnicodeString): Boolean;
begin
  Result := False;
end;

function TTopazUIToast.Update(const AData, ATag, AGroup: UnicodeString): Boolean;
begin
  Result := False;
end;

procedure TTopazUIToast.Hide;
begin
end;
