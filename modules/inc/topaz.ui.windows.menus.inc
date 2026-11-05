{ Win32: main menu and popup menus built on HMENU }

type

  TTopazWin32MenuCommand = record
    Item: PTopazUIContextMenuItem;
    Value: Integer;
  end;

  PTopazWin32MenuMeta = ^TTopazWin32MenuMeta;

  TTopazWin32MenuMeta = record
    Menu: HMENU;
    Commands: array of TTopazWin32MenuCommand;
  end;

const
  TPZ_SHORTCUT_CTRL = 1;
  TPZ_SHORTCUT_SHIFT = 2;
  TPZ_SHORTCUT_ALT = 4;

function Win32ParseShortcut(const AShortcut: UnicodeString; out AMods: Integer; out AKey: Integer): Boolean;
var
  Parts: TStringArray;
  Tok, Key: string;
  I, N: Integer;
begin
  AMods := 0;
  AKey := 0;
  Key := '';
  Parts := string(UTF8Encode(AShortcut)).Split(['+']);

  for I := 0 to High(Parts) do begin
    Tok := LowerCase(Trim(Parts[I]));

    if (Tok = 'ctrl') or (Tok = 'cmd') or (Tok = 'meta') or (Tok = 'control') then
      AMods := AMods or TPZ_SHORTCUT_CTRL
    else if Tok = 'shift' then
      AMods := AMods or TPZ_SHORTCUT_SHIFT
    else if (Tok = 'alt') or (Tok = 'option') then
      AMods := AMods or TPZ_SHORTCUT_ALT
    else
      Key := Tok;
  end;

  if Key = '' then
    exit(False);

  Result := True;

  if (Length(Key) = 1) and (Key[1] in ['a'..'z', '0'..'9']) then
    AKey := Ord(UpCase(Key[1]))
  else if (Key = 'enter') or (Key = 'return') then
    AKey := VK_RETURN
  else if (Key = 'esc') or (Key = 'escape') then
    AKey := VK_ESCAPE
  else if Key = 'space' then
    AKey := VK_SPACE
  else if Key = 'tab' then
    AKey := VK_TAB
  else if Key = 'delete' then
    AKey := VK_DELETE
  else if Key = 'backspace' then
    AKey := VK_BACK
  else if Key = 'up' then
    AKey := VK_UP
  else if Key = 'down' then
    AKey := VK_DOWN
  else if Key = 'left' then
    AKey := VK_LEFT
  else if Key = 'right' then
    AKey := VK_RIGHT
  else if (Key[1] = 'f') and TryStrToInt(Copy(Key, 2, Length(Key)), N) and (N >= 1) and (N <= 12) then
    AKey := VK_F1 + N - 1
  else
    Result := False;
end;

function Win32MenuEscape(const AText: UnicodeString): UnicodeString;
begin
  Result := UnicodeStringReplace(AText, '&', '&&', [rfReplaceAll]);
end;

function Win32MenuCaption(AItem: PTopazUIContextMenuItem): UnicodeString;
begin
  Result := AItem^.Text;

  if (Result = '') and (AItem^.Kind <> mikTextbox) then
    Result := AItem^.Name;

  Result := Win32MenuEscape(Result);

  if AItem^.Shortcut <> '' then
    Result := Result + #9 + AItem^.Shortcut;
end;

function Win32AddMenuCommand(var AMeta: TTopazWin32MenuMeta; AItem: PTopazUIContextMenuItem;
  AValue: Integer): UINT_PTR;
var
  C: TTopazWin32MenuCommand;
begin
  C.Item := AItem;
  C.Value := AValue;
  Insert(C, AMeta.Commands, Length(AMeta.Commands));
  Result := Length(AMeta.Commands);
end;

function Win32BuildMenu(var AItems: array of TTopazUIContextMenuItem; var AMeta: TTopazWin32MenuMeta;
  ATopLevel: Boolean): HMENU;
var
  I, J: Integer;
  Item: PTopazUIContextMenuItem;
  Flags: UINT;
  Sub: HMENU;
  SubFlags: UINT;
begin
  if ATopLevel then
    Result := CreateMenu
  else
    Result := CreatePopupMenu;

  for I := 0 to High(AItems) do begin
    Item := @AItems[I];

    if not Item^.Visible then
      continue;

    if Item^.Kind = mikSeparator then begin
      AppendMenuW(Result, MF_SEPARATOR, 0, nil);
      continue;
    end;

    Flags := MF_STRING;

    if not Item^.Enabled then
      Flags := Flags or MF_GRAYED;

    if (Item^.Kind = mikCombobox) or ((Item^.Kind = mikNormal) and (Length(Item^.Subitems) > 0)) then begin
      if Item^.Kind = mikCombobox then begin
        Sub := CreatePopupMenu;

        for J := 0 to High(Item^.Values) do begin
          SubFlags := MF_STRING;

          if Item^.Values[J] = Item^.Text then
            SubFlags := SubFlags or MF_CHECKED;

          AppendMenuW(Sub, SubFlags, Win32AddMenuCommand(AMeta, Item, J), PWideChar(Win32MenuEscape(Item^.Values[J])));
        end;
      end else
        Sub := Win32BuildMenu(Item^.Subitems, AMeta, False);

      AppendMenuW(Result, Flags or MF_POPUP, UINT_PTR(Sub), PWideChar(Win32MenuCaption(Item)));
      continue;
    end;

    if Item^.Checked then
      Flags := Flags or MF_CHECKED;

    AppendMenuW(Result, Flags, Win32AddMenuCommand(AMeta, Item, -1), PWideChar(Win32MenuCaption(Item)));
  end;
end;

procedure Win32FreeMenuMeta(var AMetadata: Pointer);
var
  Meta: PTopazWin32MenuMeta;
begin
  if not Assigned(AMetadata) then
    exit;

  Meta := PTopazWin32MenuMeta(AMetadata);

  if Meta^.Menu <> 0 then
    DestroyMenu(Meta^.Menu);

  Meta^.Commands := nil;
  Dispose(Meta);
  AMetadata := nil;
end;

function Win32NewMenuMeta(var AItems: TTopazUIContextMenuItems; ATopLevel: Boolean): Pointer;
var
  Meta: PTopazWin32MenuMeta;
begin
  New(Meta);
  Meta^.Menu := 0;
  Meta^.Commands := nil;
  Meta^.Menu := Win32BuildMenu(AItems, Meta^, ATopLevel);
  Result := Meta;
end;

function Win32RunMenuCommand(AMetadata: Pointer; ACommand: Integer): Boolean;
var
  Meta: PTopazWin32MenuMeta;
  C: TTopazWin32MenuCommand;
begin
  Result := False;

  if not Assigned(AMetadata) then
    exit;

  Meta := PTopazWin32MenuMeta(AMetadata);

  if (ACommand < 1) or (ACommand > Length(Meta^.Commands)) then
    exit;

  C := Meta^.Commands[ACommand - 1];

  if (C.Value >= 0) and (C.Value <= High(C.Item^.Values)) then
    C.Item^.Text := C.Item^.Values[C.Value];

  C.Item^.Activate;
  Result := True;
end;

function Win32MainMenuCommand(AWindow: PTopazUIWindow; ACommand: Integer): Boolean;
begin
  Result := Win32RunMenuCommand(AWindow^.MainMenu.Metadata, ACommand);
end;

function Win32FindShortcut(var AItems: array of TTopazUIContextMenuItem; AMods, AKey: Integer): PTopazUIContextMenuItem;
var
  I: Integer;
  Mods, Key: Integer;
begin
  Result := nil;

  for I := 0 to High(AItems) do begin
    if not AItems[I].Visible or not AItems[I].Enabled then
      continue;

    if (AItems[I].Shortcut <> '') and Win32ParseShortcut(AItems[I].Shortcut, Mods, Key) and
      (Mods = AMods) and (Key = AKey) then
        exit(@AItems[I]);

    if Length(AItems[I].Subitems) > 0 then begin
      Result := Win32FindShortcut(AItems[I].Subitems, AMods, AKey);

      if Assigned(Result) then
        exit;
    end;
  end;
end;

function Win32MenuShortcut(AWindow: PTopazUIWindow; AKey: WPARAM): Boolean;
var
  Mods: Integer;
  Item: PTopazUIContextMenuItem;
begin
  Result := False;
  Mods := 0;

  if GetKeyState(VK_CONTROL) < 0 then
    Mods := Mods or TPZ_SHORTCUT_CTRL;
  if GetKeyState(VK_SHIFT) < 0 then
    Mods := Mods or TPZ_SHORTCUT_SHIFT;
  if GetKeyState(VK_MENU) < 0 then
    Mods := Mods or TPZ_SHORTCUT_ALT;

  if Mods = 0 then
    exit;

  Item := Win32FindShortcut(AWindow^.MainMenu.Items, Mods, AKey);

  if Assigned(Item) then
    Result := Item^.Activate;
end;

{ TTopazUIMainMenu }

procedure Win32ClearMenuHandlers(var AItems: array of TTopazUIContextMenuItem);
var
  I: SizeInt;
begin
  for I := 0 to High(AItems) do begin
    AItems[I].Handlers.Clear;
    Win32ClearMenuHandlers(AItems[I].Subitems);
  end;
end;

procedure TTopazUIMainMenu.Init(AWindow: PTopazUIWindow);
begin
  Metadata := nil;
  Window := AWindow;
  Items := nil;
end;

procedure TTopazUIMainMenu.Done;
begin
  if Assigned(Window) and (Window^.Base.Handle <> 0) then
    SetMenu(HWND(Window^.Base.Handle), 0);

  Win32FreeMenuMeta(Metadata);
  Win32ClearMenuHandlers(Items);
  Items := nil;
end;

procedure TTopazUIMainMenu.Rebuild;
var
  Old: Pointer;
begin
  if not Assigned(Window) or (Window^.Base.Handle = 0) then
    exit;

  Old := Metadata;
  Metadata := nil;

  if Length(Items) > 0 then begin
    Metadata := Win32NewMenuMeta(Items, True);
    SetMenu(HWND(Window^.Base.Handle), PTopazWin32MenuMeta(Metadata)^.Menu);
  end else
    SetMenu(HWND(Window^.Base.Handle), 0);

  Win32FreeMenuMeta(Old);
  DrawMenuBar(HWND(Window^.Base.Handle));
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
begin
  Win32FreeMenuMeta(Metadata);
  Win32ClearMenuHandlers(Items);
  Items := nil;
end;

procedure TTopazUIContextMenu.Rebuild;
begin
  Win32FreeMenuMeta(Metadata);
  Metadata := Win32NewMenuMeta(Items, False);
end;

procedure TTopazUIContextMenu.Show(AHandle: TTopazUIHandle; X, Y: SizeInt);
var
  Wnd: PTopazUIWindow;
  P: TPoint;
  S: Double;
  Cmd: LongInt;
begin
  if AHandle = 0 then
    exit;

  Rebuild;

  if PTopazWin32MenuMeta(Metadata)^.Menu = 0 then
    exit;

  Wnd := nil;

  if IsTopazApplicationInitialized then
    Wnd := TopazApplication^.FindWindow(AHandle);

  S := 1;

  if Assigned(Wnd) and (Wnd^.PPI > 0) then
    S := Wnd^.PPI / 96;

  P := TPoint.Create(Round(X * S), Round(Y * S));
  ClientToScreen(HWND(AHandle), P);
  SetForegroundWindow(HWND(AHandle));
  Cmd := LongInt(TrackPopupMenuEx(PTopazWin32MenuMeta(Metadata)^.Menu,
    TPM_RETURNCMD or TPM_RIGHTBUTTON, P.X, P.Y, HWND(AHandle), nil));
  PostMessageW(HWND(AHandle), WM_NULL, 0, 0);

  if Cmd > 0 then
    Win32RunMenuCommand(Metadata, Cmd);
end;
