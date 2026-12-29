{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type
  PTopazWin32MenuDrawing = ^TTopazWin32MenuDrawing;

  { TTopazWin32MenuDrawing }

  TTopazWin32MenuDrawing = record
    Caption: UnicodeString;
    Bitmap: HBITMAP;
    TopLevel, Separator, Submenu, Radio: Boolean;
    Scale: Double;
    Font: HFONT;
  end;

  { TTopazWin32MenuCommand }

  TTopazWin32MenuCommand = record
    Item: PTopazUIContextMenuItem;
    Value: Integer;
  end;

  PTopazWin32MenuMeta = ^TTopazWin32MenuMeta;

  { TTopazWin32MenuMeta }

  TTopazWin32MenuMeta = record
    Menu: HMENU;
    Commands: array of TTopazWin32MenuCommand;
    Bitmaps: array of HBITMAP;
    Drawings: array of PTopazWin32MenuDrawing;
    Background: HBRUSH;
    Font: HFONT;
  end;

const
  TPZ_SHORTCUT_CTRL = 1;
  TPZ_SHORTCUT_SHIFT = 2;
  TPZ_SHORTCUT_ALT = 4;

function TopazMenuAlphaBlend(ADC: HDC; AX, AY, AWidth, AHeight: Integer;
  ASource: HDC; ASrcX, ASrcY, ASrcWidth, ASrcHeight: Integer;
  ABlend: DWORD): BOOL; stdcall; external 'msimg32.dll' name 'AlphaBlend';

procedure Win32DarkMenu(AMenu: HMENU; var AMeta: TTopazWin32MenuMeta;
  ATopLevel: Boolean; AScale: Double);
var
  I: Integer;
  Info: TMenuItemInfoW;
  MenuInfo: TMenuInfo;
  Caption: UnicodeString;
  Drawing: PTopazWin32MenuDrawing;
begin
  if AMeta.Background = 0 then begin
    AMeta.Background := CreateSolidBrush($202020);
    if AMeta.Background = 0 then
      RaiseLastOSError;
  end;
  if AMeta.Font = 0 then begin
    Win32LoadSystemFont;
    AMeta.Font := CreateFontW(-Round(Win32SystemFontSize * AScale), 0, 0, 0,
      FW_NORMAL, 0, 0, 0, DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS,
      TPZ_CLEARTYPE_NATURAL_QUALITY, DEFAULT_PITCH or FF_DONTCARE,
      PWideChar(Win32SystemFontName));
    if AMeta.Font = 0 then
      RaiseLastOSError;
  end;
  FillChar(MenuInfo, SizeOf(MenuInfo), 0);
  MenuInfo.cbSize := SizeOf(MenuInfo);
  MenuInfo.fMask := MIM_BACKGROUND;
  MenuInfo.hbrBack := AMeta.Background;
  if not SetMenuInfo(AMenu, @MenuInfo) then
    RaiseLastOSError;
  for I := 0 to GetMenuItemCount(AMenu) - 1 do begin
    FillChar(Info, SizeOf(Info), 0);
    Info.cbSize := SizeOf(Info);
    Info.fMask := MIIM_FTYPE or MIIM_STRING or MIIM_SUBMENU or MIIM_BITMAP;
    if not GetMenuItemInfoW(AMenu, I, True, @Info) then
      RaiseLastOSError;
    SetLength(Caption, Info.cch + 1);
    Info.dwTypeData := PWideChar(Caption);
    Info.cch := Length(Caption);
    if not GetMenuItemInfoW(AMenu, I, True, @Info) then
      RaiseLastOSError;
    SetLength(Caption, Info.cch);
    New(Drawing);
    Drawing^.Caption := Caption;
    Drawing^.Font := AMeta.Font;
    Drawing^.Bitmap := Info.hbmpItem;
    Drawing^.TopLevel := ATopLevel;
    Drawing^.Separator := (Info.fType and MFT_SEPARATOR) <> 0;
    Drawing^.Radio := (Info.fType and MFT_RADIOCHECK) <> 0;
    Drawing^.Submenu := Info.hSubMenu <> 0;
    Drawing^.Scale := AScale;
    Insert(Drawing, AMeta.Drawings, Length(AMeta.Drawings));
    if Drawing^.Submenu then
      Win32DarkMenu(Info.hSubMenu, AMeta, False, AScale);
    Info.fMask := MIIM_FTYPE or MIIM_DATA;
    Info.fType := Info.fType or MFT_OWNERDRAW;
    Info.dwItemData := ULONG_PTR(Drawing);
    if not SetMenuItemInfoW(AMenu, I, True, @Info) then
      RaiseLastOSError;
  end;
end;

function Win32MeasureMenu(ALParam: LPARAM): Boolean;
var
  Item: PMeasureItemStruct;
  Drawing: PTopazWin32MenuDrawing;
  DC: HDC;
  Font: HGDIOBJ;
  Bounds: TRect;
begin
  Result := False;
  if ALParam = 0 then
    exit;
  Item := PMeasureItemStruct(ALParam);
  if (Item^.CtlType <> ODT_MENU) or (Item^.itemData = 0) then
    exit;
  Drawing := PTopazWin32MenuDrawing(Item^.itemData);
  DC := GetDC(0);
  if DC = 0 then
    RaiseLastOSError;
  Font := SelectObject(DC, Drawing^.Font);
  try
    Bounds := Rect(0, 0, 0, 0);
    DrawTextW(DC, PWideChar(Drawing^.Caption), Length(Drawing^.Caption), Bounds,
      DT_CALCRECT or DT_SINGLELINE or DT_EXPANDTABS);
    Item^.itemWidth := Bounds.Width + Round(56 * Drawing^.Scale);
    if Drawing^.TopLevel then
      Item^.itemWidth := Bounds.Width + Round(16 * Drawing^.Scale);
    Item^.itemHeight := Math.Max(GetSystemMetrics(SM_CYMENU),
      Bounds.Height + Round(10 * Drawing^.Scale));
    if Drawing^.Separator then
      Item^.itemHeight := Round(8 * Drawing^.Scale);
  finally
    SelectObject(DC, Font);
    ReleaseDC(0, DC);
  end;
  Result := True;
end;

function Win32DrawMenu(ALParam: LPARAM): Boolean;
var
  Item: PDrawItemStruct;
  Drawing: PTopazWin32MenuDrawing;
  Bounds, TextBounds: TRect;
  Saved, Gutter, Tab: Integer;
  Caption, Shortcut, Mark: UnicodeString;
  ImageDC: HDC;
  OldBitmap: HGDIOBJ;
begin
  Result := False;
  if ALParam = 0 then
    exit;
  Item := PDrawItemStruct(ALParam);
  if (Item^.CtlType <> ODT_MENU) or (Item^.itemData = 0) then
    exit;
  Drawing := PTopazWin32MenuDrawing(Item^.itemData);
  Saved := SaveDC(Item^.hDC);
  try
    Bounds := Item^.rcItem;
    SetDCBrushColor(Item^.hDC, $202020);
    if (Item^.itemState and ODS_SELECTED) <> 0 then
      SetDCBrushColor(Item^.hDC, $404040);
    if FillRect(Item^.hDC, Bounds, HBRUSH(GetStockObject(TPZ_DC_BRUSH))) = 0 then
      RaiseLastOSError;
    SetBkMode(Item^.hDC, TRANSPARENT);
    SetTextColor(Item^.hDC, $F0F0F0);
    if (Item^.itemState and (ODS_DISABLED or ODS_GRAYED)) <> 0 then
      SetTextColor(Item^.hDC, $808080);
    SelectObject(Item^.hDC, Drawing^.Font);
    Gutter := Round(26 * Drawing^.Scale);
    TextBounds := Bounds;
    Inc(TextBounds.Left, Gutter);
    Dec(TextBounds.Right, Gutter);
    if Drawing^.TopLevel then begin
      TextBounds.Left := Bounds.Left + Round(8 * Drawing^.Scale);
      TextBounds.Right := Bounds.Right - Round(8 * Drawing^.Scale);
    end;
    if Drawing^.Separator then begin
      SetDCBrushColor(Item^.hDC, $505050);
      TextBounds.Top := (Bounds.Top + Bounds.Bottom) div 2;
      TextBounds.Bottom := TextBounds.Top + 1;
      if FillRect(Item^.hDC, TextBounds, HBRUSH(GetStockObject(TPZ_DC_BRUSH))) = 0 then
        RaiseLastOSError;
    end else begin
      Caption := Drawing^.Caption;
      Shortcut := '';
      Tab := Pos(#9, Caption);
      if Tab > 0 then begin
        Shortcut := Copy(Caption, Tab + 1, Length(Caption));
        Caption := Copy(Caption, 1, Tab - 1);
      end;
      DrawTextW(Item^.hDC, PWideChar(Caption), Length(Caption), TextBounds,
        DT_SINGLELINE or DT_VCENTER);
      DrawTextW(Item^.hDC, PWideChar(Shortcut), Length(Shortcut), TextBounds,
        DT_SINGLELINE or DT_VCENTER or DT_RIGHT);
      if Drawing^.Bitmap <> 0 then begin
        ImageDC := CreateCompatibleDC(Item^.hDC);
        if ImageDC = 0 then
          RaiseLastOSError;
        OldBitmap := SelectObject(ImageDC, Drawing^.Bitmap);
        try
          if not TopazMenuAlphaBlend(Item^.hDC, Bounds.Left + 3,
            Bounds.Top + (Bounds.Height - GetSystemMetrics(SM_CYMENUCHECK)) div 2,
            GetSystemMetrics(SM_CXMENUCHECK), GetSystemMetrics(SM_CYMENUCHECK),
            ImageDC, 0, 0, GetSystemMetrics(SM_CXMENUCHECK),
            GetSystemMetrics(SM_CYMENUCHECK), $01FF0000) then
            RaiseLastOSError;
        finally
          SelectObject(ImageDC, OldBitmap);
          DeleteDC(ImageDC);
        end;
      end
      else if (Item^.itemState and ODS_CHECKED) <> 0 then begin
        TextBounds := Bounds;
        TextBounds.Right := TextBounds.Left + Gutter;
        if Drawing^.Radio then
          Mark := WideChar($2022)
        else
          Mark := WideChar($2713);
        DrawTextW(Item^.hDC, PWideChar(Mark), Length(Mark), TextBounds,
          DT_SINGLELINE or DT_VCENTER or DT_CENTER);
      end;
      if Drawing^.Submenu and not Drawing^.TopLevel then begin
        TextBounds := Bounds;
        TextBounds.Left := TextBounds.Right - Gutter;
        Mark := WideChar($25B6);
        DrawTextW(Item^.hDC, PWideChar(Mark), Length(Mark), TextBounds,
          DT_SINGLELINE or DT_VCENTER or DT_CENTER);
      end;
    end;
  finally
    RestoreDC(Item^.hDC, Saved);
  end;
  Result := True;
end;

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
  Bitmap: HBITMAP;
  Info: TMenuItemInfoW;

  procedure ApplyImage;
  begin
    if Item^.Icon = nil then
      exit;
    Bitmap := Win32ImageBitmap(Item^.Icon,
      GetSystemMetrics(SM_CXMENUCHECK), GetSystemMetrics(SM_CYMENUCHECK));
    Insert(Bitmap, AMeta.Bitmaps, Length(AMeta.Bitmaps));
    FillChar(Info, SizeOf(Info), 0);
    Info.cbSize := SizeOf(Info);
    Info.fMask := MIIM_BITMAP;
    Info.hbmpItem := Bitmap;
    if not SetMenuItemInfoW(Result, GetMenuItemCount(Result) - 1, True, @Info) then
      RaiseLastOSError;
  end;
begin
  if ATopLevel then
    Result := CreateMenu
  else
    Result := CreatePopupMenu;
  if Result = 0 then
    RaiseLastOSError;
  Sub := 0;
  try
  for I := 0 to High(AItems) do begin
    Item := @AItems[I];

    if not Item^.Visible then
      continue;

    if Item^.Kind = mikSeparator then begin
      if not AppendMenuW(Result, MF_SEPARATOR, 0, nil) then
        RaiseLastOSError;
      continue;
    end;

    Flags := MF_STRING;

    if not Item^.Enabled then
      Flags := Flags or MF_GRAYED;

    if (Item^.Kind = mikCombobox) or ((Item^.Kind = mikNormal) and (Length(Item^.Subitems) > 0)) then begin
      if Item^.Kind = mikCombobox then begin
        Sub := CreatePopupMenu;
        if Sub = 0 then
          RaiseLastOSError;

        for J := 0 to High(Item^.Values) do begin
          SubFlags := MF_STRING;

          if Item^.Values[J] = Item^.Text then
            SubFlags := SubFlags or MF_CHECKED;

          if not AppendMenuW(Sub, SubFlags, Win32AddMenuCommand(AMeta, Item, J),
            PWideChar(Win32MenuEscape(Item^.Values[J]))) then
            RaiseLastOSError;
        end;
      end else
        Sub := Win32BuildMenu(Item^.Subitems, AMeta, False);

      if not AppendMenuW(Result, Flags or MF_POPUP, UINT_PTR(Sub),
        PWideChar(Win32MenuCaption(Item))) then
        RaiseLastOSError;
      Sub := 0;
      ApplyImage;
      continue;
    end;

    if Item^.Checked then
      Flags := Flags or MF_CHECKED;

    if not AppendMenuW(Result, Flags, Win32AddMenuCommand(AMeta, Item, -1),
      PWideChar(Win32MenuCaption(Item))) then
      RaiseLastOSError;
    ApplyImage;
  end;
  except
    if Sub <> 0 then
      DestroyMenu(Sub);
    DestroyMenu(Result);
    raise;
  end;
end;

procedure Win32FreeMenuMeta(var AMetadata: Pointer);
var
  Meta: PTopazWin32MenuMeta;
  I: SizeInt;
begin
  if not Assigned(AMetadata) then
    exit;

  Meta := PTopazWin32MenuMeta(AMetadata);

  if Meta^.Menu <> 0 then
    DestroyMenu(Meta^.Menu);

  Meta^.Commands := nil;
  for I := 0 to High(Meta^.Bitmaps) do
    DeleteObject(Meta^.Bitmaps[I]);
  Meta^.Bitmaps := nil;
  for I := 0 to High(Meta^.Drawings) do
    Dispose(Meta^.Drawings[I]);
  Meta^.Drawings := nil;
  if Meta^.Background <> 0 then
    DeleteObject(Meta^.Background);
  if Meta^.Font <> 0 then
    DeleteObject(Meta^.Font);
  Dispose(Meta);
  AMetadata := nil;
end;

function Win32NewMenuMeta(var AItems: TTopazUIContextMenuItems; ATopLevel: Boolean): Pointer;
var
  Meta: PTopazWin32MenuMeta;
  Data: Pointer;
begin
  New(Meta);
  Meta^.Menu := 0;
  Meta^.Commands := nil;
  Meta^.Bitmaps := nil;
  Meta^.Drawings := nil;
  Meta^.Background := 0;
  Meta^.Font := 0;
  try
    Meta^.Menu := Win32BuildMenu(AItems, Meta^, ATopLevel);
  except
    Data := Meta;
    Win32FreeMenuMeta(Data);
    raise;
  end;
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

function Win32FindShortcut(var AItems: array of TTopazUIContextMenuItem; AMods, AKey: Integer):
  PTopazUIContextMenuItem;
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

  if (GetKeyState(VK_RMENU) < 0) and (Mods and TPZ_SHORTCUT_CTRL <> 0) then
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
    AItems[I].Done;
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
  Old, Replacement: Pointer;
begin
  if not Assigned(Window) or (Window^.Base.Handle = 0) then
    exit;
  if (Length(Items) = 0) and not Assigned(Metadata) then
    exit;
  if not Window^.Titlebar.Visible and not Assigned(Metadata) then
    exit;

  Old := Metadata;
  Replacement := nil;

  if (Length(Items) > 0) and Window^.Titlebar.Visible then
    Replacement := Win32NewMenuMeta(Items, True);
  if Assigned(Replacement) and (weDark in Window^.Effects) then
    try
      Win32DarkMenu(PTopazWin32MenuMeta(Replacement)^.Menu,
        PTopazWin32MenuMeta(Replacement)^, True, Window^.PPI / 96);
    except
      Win32FreeMenuMeta(Replacement);
      raise;
    end;
  if Assigned(Replacement) then begin
    if not SetMenu(HWND(Window^.Base.Handle), PTopazWin32MenuMeta(Replacement)^.Menu) then begin
      try
        RaiseLastOSError;
      finally
        Win32FreeMenuMeta(Replacement);
      end;
    end;
  end else if not SetMenu(HWND(Window^.Base.Handle), 0) then
    RaiseLastOSError;
  Metadata := Replacement;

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
var
  Replacement: Pointer;
begin
  Replacement := Win32NewMenuMeta(Items, False);
  Win32FreeMenuMeta(Metadata);
  Metadata := Replacement;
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
  if Assigned(Wnd) and (weDark in Wnd^.Effects) then
    Win32DarkMenu(PTopazWin32MenuMeta(Metadata)^.Menu,
      PTopazWin32MenuMeta(Metadata)^, False, S);

  P := TPoint.Create(Round(X * S), Round(Y * S));
  ClientToScreen(HWND(AHandle), P);
  SetForegroundWindow(HWND(AHandle));
  Cmd := LongInt(TrackPopupMenuEx(PTopazWin32MenuMeta(Metadata)^.Menu,
    TPM_RETURNCMD or TPM_RIGHTBUTTON, P.X, P.Y, HWND(AHandle), nil));
  PostMessageW(HWND(AHandle), WM_NULL, 0, 0);

  if Cmd > 0 then
    Win32RunMenuCommand(Metadata, Cmd);
end;
