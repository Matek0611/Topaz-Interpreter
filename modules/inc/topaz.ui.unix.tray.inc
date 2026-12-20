{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}


type
  PTopazGtkTrayMeta = ^TTopazGtkTrayMeta;

  { TTopazGtkTrayMeta }

  TTopazGtkTrayMeta = record
    Icon: Pointer;
    Tray: PTopazUITray;
  end;

procedure GtkTrayFire(ATray: PTopazUITray; const AName: UnicodeString);
var
  Event: TTopazUIEvent;
begin
  Event := TTopazUIEvent.Create(uieClick, ATray);
  Event.Text := AName;
  ATray^.Handlers.Fire(AName, @Event);
end;

procedure GtkTrayActivate(AIcon, AData: Pointer); cdecl;
begin
  try
    GtkTrayFire(PTopazUITray(AData), 'click');
  except
    on E: Exception do
      if IsTopazApplicationInitialized then
        TopazApplication^.ReportError(TopazUTF8Decode(E.Message), 'Tray icon', 'Exception');
  end;
end;

procedure GtkTrayPopup(AIcon: Pointer; AButton, ATime: cuint; AData: Pointer); cdecl;
var
  Tray: PTopazUITray;
begin
  Tray := PTopazUITray(AData);
  try
    GtkTrayFire(Tray, 'contextmenu');
    if Tray^.Menu <> nil then begin
      Tray^.Menu^.Rebuild;
      if Tray^.Menu^.Metadata <> nil then
        gtk_menu_popup_at_pointer(PTopazGtkMenu(Tray^.Menu^.Metadata)^.Widget, nil);
    end;
  except
    on E: Exception do
      if IsTopazApplicationInitialized then
        TopazApplication^.ReportError(TopazUTF8Decode(E.Message), 'Tray icon', 'Exception');
  end;
end;

procedure GtkTrayApplyIcon(ATray: PTopazUITray);
var
  Meta: PTopazGtkTrayMeta;
  Pixbuf: Pointer;
begin
  Meta := PTopazGtkTrayMeta(ATray^.Metadata);
  if ATray^.Icon = nil then
    exit;
  Pixbuf := GtkImagePixbuf(ATray^.Icon.Handle);
  if Pixbuf = nil then
    exit;
  if Meta^.Icon = nil then begin
    Meta^.Icon := gtk_status_icon_new_from_pixbuf(Pixbuf);
    GtkConnect(Meta^.Icon, 'activate', @GtkTrayActivate, ATray);
    GtkConnect(Meta^.Icon, 'popup-menu', @GtkTrayPopup, ATray);
    gtk_status_icon_set_visible(Meta^.Icon, Ord(ATray^.Visible));
  end else
    gtk_status_icon_set_from_pixbuf(Meta^.Icon, Pixbuf);
  g_object_unref(Pixbuf);
end;

function TopazUIWorkArea: TRect;
var
  Area: TGdkRectangle;
begin
  InitializeGtkDisplay;
  FillChar(Area, SizeOf(Area), 0);
  gdk_screen_get_monitor_workarea(gdk_screen_get_default(), 0, @Area);
  Result := TRect.Create(Area.x, Area.y, Area.x + Area.width, Area.y + Area.height);
end;

{ TTopazUITray }

procedure TTopazUITray.Init;
var
  Meta: PTopazGtkTrayMeta;
begin
  InitializeGtkDisplay;
  New(Meta);
  Meta^.Icon := nil;
  Meta^.Tray := @Self;
  Metadata := Meta;
  Tooltip := '';
  Icon := nil;
  Menu := nil;
  Visible := False;
  Handlers := Default(TTopazUIEventHandlers);
end;

procedure TTopazUITray.Done;
var
  Meta: PTopazGtkTrayMeta;
begin
  Meta := PTopazGtkTrayMeta(Metadata);
  if Meta = nil then
    exit;
  Metadata := nil;
  if Meta^.Icon <> nil then begin
    gtk_status_icon_set_visible(Meta^.Icon, 0);
    g_object_unref(Meta^.Icon);
  end;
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
  Meta: PTopazGtkTrayMeta;
begin
  Meta := PTopazGtkTrayMeta(Metadata);
  if Meta^.Icon = nil then
    GtkTrayApplyIcon(@Self);
  if Meta^.Icon = nil then
    exit;
  gtk_status_icon_set_tooltip_text(Meta^.Icon, PAnsiChar(GtkText(Tooltip)));
  gtk_status_icon_set_visible(Meta^.Icon, Ord(Visible));
end;

procedure TTopazUITray.SetIcon(AImage: TTopazUIGraphic);
begin
  if AImage <> nil then
    AImage.AddReference;
  if Icon <> nil then
    Icon.ReleaseReference;
  Icon := AImage;
  GtkTrayApplyIcon(@Self);
  Update;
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
