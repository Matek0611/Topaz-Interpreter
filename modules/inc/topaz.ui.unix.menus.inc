{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type
  PTopazGtkMenu = ^TTopazGtkMenu;

  { TTopazGtkMenu }

  TTopazGtkMenu = record
    Widget: PGtkWidget;
    Accelerators: Pointer;
    Owner: PTopazUIWindow;
  end;

  PTopazGtkChoice = ^TTopazGtkChoice;

  { TTopazGtkChoice }

  TTopazGtkChoice = record
    Item: PTopazUIContextMenuItem;
    Value: UnicodeString;
  end;

var
  GtkBuildingMenu: Boolean = False;

procedure GtkMenuActivated(AWidget, AData: Pointer); cdecl;
var
  Item: PTopazUIContextMenuItem;
begin
  if GtkBuildingMenu then
    exit;
  Item := PTopazUIContextMenuItem(AData);
  Item^.Activate;
end;

procedure GtkChoiceActivated(AWidget, AData: Pointer); cdecl;
var
  Choice: PTopazGtkChoice;
begin
  if GtkBuildingMenu then
    exit;
  Choice := PTopazGtkChoice(AData);
  Choice^.Item^.Text := Choice^.Value;
  Choice^.Item^.Activate;
end;

procedure GtkChoiceDestroyed(AData: Pointer; AClosure: Pointer); cdecl;
begin
  Dispose(PTopazGtkChoice(AData));
end;

procedure GtkAddShortcut(AWidget: PGtkWidget; AGroup: Pointer; const AShortcut: UnicodeString);
var
  Parts: TStringArray;
  Accel, Key: String;
  I: SizeInt;
  Code, Mods: cuint;
begin
  if (AGroup = nil) or (AShortcut = '') then
    exit;
  Parts := String(UTF8Encode(AShortcut)).Split(['+']);
  if Length(Parts) = 0 then
    exit;
  Accel := '';
  for I := 0 to High(Parts) - 1 do
    case LowerCase(Trim(Parts[I])) of
      'ctrl', 'control', 'cmd': Accel += '<Control>';
      'shift': Accel += '<Shift>';
      'alt', 'option': Accel += '<Alt>';
      'meta', 'win', 'super': Accel += '<Super>';
    end;
  Key := Trim(Parts[High(Parts)]);
  case LowerCase(Key) of
    'del': Key := 'Delete';
    'esc': Key := 'Escape';
    'enter': Key := 'Return';
    'ins': Key := 'Insert';
  end;
  if Length(Key) = 1 then
    Key := LowerCase(Key);
  Accel += Key;
  Code := 0;
  Mods := 0;
  gtk_accelerator_parse(PAnsiChar(Accel), @Code, @Mods);
  if Code <> 0 then
    gtk_widget_add_accelerator(AWidget, 'activate', AGroup, Code, Mods, 1);
end;

procedure GtkFillMenu(AShell: PGtkWidget; var AItems: TTopazUIContextMenuItems;
  AGroup: Pointer);
var
  I, J: SizeInt;
  Item: PTopazUIContextMenuItem;
  Widget, Sub, Child: PGtkWidget;
  Caption: UnicodeString;
  Choice: PTopazGtkChoice;
begin
  for I := 0 to High(AItems) do begin
    Item := @AItems[I];
    if not Item^.Visible then
      continue;
    Caption := Item^.Text;
    if (Item^.Kind = mikElement) and (Length(Item^.Elements) > 0) then
      Caption := Item^.Elements[0]^.GetText;
    if Item^.Kind = mikSeparator then
      Widget := gtk_separator_menu_item_new()
    else if Item^.Checked then begin
      Widget := gtk_check_menu_item_new_with_label(PAnsiChar(GtkText(Caption)));
      gtk_check_menu_item_set_active(Widget, 1);
    end else
      Widget := gtk_menu_item_new_with_label(PAnsiChar(GtkText(Caption)));
    gtk_widget_set_sensitive(Widget, Ord(Item^.Enabled));

    if Length(Item^.Subitems) > 0 then begin
      Sub := gtk_menu_new();
      GtkFillMenu(Sub, Item^.Subitems, AGroup);
      gtk_menu_item_set_submenu(Widget, Sub);
    end else if Item^.Kind = mikCombobox then begin
      Sub := gtk_menu_new();
      for J := 0 to High(Item^.Values) do begin
        Child := gtk_menu_item_new_with_label(PAnsiChar(GtkText(Item^.Values[J])));
        New(Choice);
        Choice^.Item := Item;
        Choice^.Value := Item^.Values[J];
        g_signal_connect_data(Child, 'activate', @GtkChoiceActivated, Choice,
          @GtkChoiceDestroyed, 0);
        gtk_menu_shell_append(Sub, Child);
      end;
      gtk_menu_item_set_submenu(Widget, Sub);
    end else if Item^.Kind <> mikSeparator then begin
      GtkConnect(Widget, 'activate', @GtkMenuActivated, Item);
      GtkAddShortcut(Widget, AGroup, Item^.Shortcut);
    end;

    gtk_menu_shell_append(AShell, Widget);
  end;
end;

procedure GtkFreeMenu(var AMetadata: Pointer);
var
  Meta: PTopazGtkMenu;
begin
  Meta := PTopazGtkMenu(AMetadata);
  AMetadata := nil;
  if Meta = nil then
    exit;
  gtk_widget_destroy(Meta^.Widget);
  g_object_unref(Meta^.Widget);
  if Assigned(Meta^.Accelerators) then begin
    if Assigned(Meta^.Owner) and (Meta^.Owner^.Base.Handle <> 0) then
      gtk_window_remove_accel_group(PGtkWidget(PtrUInt(Meta^.Owner^.Base.Handle)), Meta^.Accelerators);
    g_object_unref(Meta^.Accelerators);
  end;
  Dispose(Meta);
end;

procedure GtkApplyMainMenu(AWindow: PTopazUIWindow);
var
  Menu: PTopazUIMainMenu;
  Meta: PTopazGtkMenu;
  Window: PTopazGtkWindow;
begin
  if not Assigned(AWindow) or not AWindow^.Base.Initialized then
    exit;
  Window := PTopazGtkWindow(AWindow^.Base.Metadata);
  GtkFreeMenu(Window^.MenuMeta);
  Menu := @AWindow^.MainMenu;
  if (Length(Menu^.Items) = 0) and Assigned(AWindow^.Application) and
    not Assigned(AWindow^.Parent) and (AWindow^.Border.Style = wbsNormal) then
      Menu := @AWindow^.Application^.MainMenu;
  if Length(Menu^.Items) = 0 then
    exit;
  New(Meta);
  Meta^.Owner := AWindow;
  Meta^.Accelerators := gtk_accel_group_new();
  Meta^.Widget := gtk_menu_bar_new();
  g_object_ref_sink(Meta^.Widget);
  GtkBuildingMenu := True;
  try
    GtkFillMenu(Meta^.Widget, Menu^.Items, Meta^.Accelerators);
  finally
    GtkBuildingMenu := False;
  end;
  gtk_window_add_accel_group(Window^.Window, Meta^.Accelerators);
  if AWindow^.Titlebar.Visible then begin
    gtk_box_pack_start(Window^.Box, Meta^.Widget, 0, 0, 0);
    gtk_box_reorder_child(Window^.Box, Meta^.Widget, 0);
    gtk_widget_show_all(Meta^.Widget);
  end;
  Window^.MenuMeta := Meta;
end;

{ TTopazUIMainMenu }

procedure TTopazUIMainMenu.Init(AWindow: PTopazUIWindow);
begin
  Metadata := nil;
  Window := AWindow;
  Items := nil;
end;

procedure TTopazUIMainMenu.Done;
var
  I: SizeInt;
begin
  if Assigned(Window) and Assigned(Window^.Base.Metadata) then
    GtkFreeMenu(PTopazGtkWindow(Window^.Base.Metadata)^.MenuMeta);
  for I := 0 to High(Items) do
    Items[I].Done;
  Items := nil;
end;

procedure TTopazUIMainMenu.Rebuild;
var
  I: SizeInt;
begin
  if Assigned(Window) then
    GtkApplyMainMenu(Window)
  else if IsTopazApplicationInitialized then
    for I := 0 to High(TopazApplication^.Windows) do
      GtkApplyMainMenu(TopazApplication^.Windows[I]);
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
var
  I: SizeInt;
begin
  GtkFreeMenu(Metadata);
  for I := 0 to High(Items) do
    Items[I].Done;
  Items := nil;
end;

procedure TTopazUIContextMenu.Rebuild;
var
  Meta: PTopazGtkMenu;
begin
  InitializeGtkDisplay;
  GtkFreeMenu(Metadata);
  New(Meta);
  Meta^.Owner := nil;
  Meta^.Accelerators := nil;
  Meta^.Widget := gtk_menu_new();
  g_object_ref_sink(Meta^.Widget);
  GtkBuildingMenu := True;
  try
    GtkFillMenu(Meta^.Widget, Items, nil);
  finally
    GtkBuildingMenu := False;
  end;
  gtk_widget_show_all(Meta^.Widget);
  Metadata := Meta;
end;

procedure TTopazUIContextMenu.Show(AHandle: TTopazUIHandle; X, Y: SizeInt);
var
  Rect: TGdkRectangle;
  Window: PTopazUIWindow;
begin
  if (AHandle = 0) or not IsTopazApplicationInitialized then
    exit;
  Window := TopazApplication^.FindWindow(AHandle);
  if Window = nil then
    exit;
  Rebuild;
  Rect.x := X;
  Rect.y := Y;
  Rect.width := 1;
  Rect.height := 1;
  gtk_menu_popup_at_rect(PTopazGtkMenu(Metadata)^.Widget,
    gtk_layout_get_bin_window(GtkWindowCanvas(Window)), @Rect, 1, 1, nil);
end;

{ TTopazUIApplication }

procedure TTopazUIApplication.PublishTasks;
begin
end;
