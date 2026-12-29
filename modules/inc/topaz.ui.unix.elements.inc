{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type
  PTopazGtkNative = ^TTopazGtkNative;

  { TTopazGtkNative }

  TTopazGtkNative = record
    Element: PTopazUIElement;
    Clip, Widget, Inner, Peer: PGtkWidget;
    Updating, Multiline, Password: Boolean;
    ModelRevision: UInt64;
    Items: array of UnicodeString;
    ItemsReady: Boolean;
    Provider: Pointer;
    PulseTimer: cuint;
  end;

procedure GtkEmit(AElement: PTopazUIElement; AType: TTopazUIEventType;
  const AText: UnicodeString = '');
var
  Ev: TTopazUIEvent;
begin
  Ev := TTopazUIEvent.Create(AType, AElement);
  Ev.Text := AText;
  AElement^.Dispatch(@Ev);
end;

procedure GtkUncheckGroup(AWindow: PTopazUIWindow; AExcept: PTopazUIElement);

  procedure Walk(E: PTopazUIElement);
  var
    I: SizeInt;
    N: PTopazGtkNative;
  begin
    if (E <> AExcept) and (E^.Properties.Control = ckRadio) and
      (E^.Properties.Group = AExcept^.Properties.Group) and E^.Properties.Checked then begin
      E^.Properties.Checked := False;
      N := PTopazGtkNative(E^.Base.Metadata);
      if Assigned(N) and (E^.Base.Handle <> 0) then begin
        N^.Updating := True;
        gtk_toggle_button_set_active(N^.Peer, 1);
        N^.Updating := False;
      end;
      GtkEmit(E, uieChange);
    end;
    for I := 0 to High(E^.Children) do
      Walk(E^.Children[I]);
  end;

var
  I: SizeInt;
begin
  for I := 0 to High(AWindow^.Elements) do
    Walk(AWindow^.Elements[I]);
end;

procedure GtkNativeActivated(AWidget: Pointer; AData: PTopazGtkNative); cdecl;
var
  E: PTopazUIElement;
begin
  if AData^.Updating then
    exit;
  E := AData^.Element;
  if not Assigned(E^.Window) then
    exit;
  with E^.Properties do
    case Control of
      ckCheckbox: begin
        if Options.Indeterminate then begin
          Options.Indeterminate := False;
          gtk_toggle_button_set_inconsistent(AData^.Widget, 0);
        end;
        Checked := gtk_toggle_button_get_active(AData^.Widget) <> 0;
      end;
      ckRadio: begin
        if gtk_toggle_button_get_active(AData^.Widget) = 0 then
          exit;
        Checked := True;
        GtkUncheckGroup(E^.Window, E);
      end;
      ckCombobox: begin
        SelectedIndex := gtk_combo_box_get_active(AData^.Widget);
        if (SelectedIndex >= 0) and (SelectedIndex <= High(Items)) then
          E^.SetText(Items[SelectedIndex]);
      end;
      ckSlider: begin
        Value := TopazUISliderSnap(E, gtk_range_get_value(AData^.Widget));
        if Value <> gtk_range_get_value(AData^.Widget) then begin
          AData^.Updating := True;
          gtk_range_set_value(AData^.Widget, Value);
          AData^.Updating := False;
        end;
      end;
      ckSpinEdit:
        Value := gtk_spin_button_get_value(AData^.Widget);
      else;
    end;
  case E^.Properties.Control of
    ckButton:
      GtkEmit(E, uieClick);
    ckCheckbox, ckRadio: begin
      GtkEmit(E, uieChange);
      GtkEmit(E, uieClick);
    end;
    ckCombobox: begin
      GtkEmit(E, uieSelect);
      GtkEmit(E, uieChange);
    end;
    ckSlider, ckSpinEdit: begin
      GtkEmit(E, uieInput);
      GtkEmit(E, uieChange);
    end;
    else;
  end;
end;

function GtkBufferText(ABuffer: Pointer): UnicodeString;
var
  First, Last: TGtkTextIter;
  P: PAnsiChar;
begin
  gtk_text_buffer_get_bounds(ABuffer, @First, @Last);
  P := gtk_text_buffer_get_text(ABuffer, @First, @Last, 1);
  Result := TopazUTF8Decode(StrPas(P));
  g_free(P);
end;

function GtkTextboxText(AData: PTopazGtkNative): UnicodeString;
begin
  if AData^.Multiline then
    Result := GtkBufferText(gtk_text_view_get_buffer(AData^.Inner))
  else
    Result := TopazUTF8Decode(StrPas(gtk_entry_get_text(AData^.Widget)));
end;

procedure GtkTextChanged(ASender: Pointer; AData: PTopazGtkNative); cdecl;
var
  E: PTopazUIElement;
  Part: TTopazUIElementText;
begin
  if AData^.Updating then
    exit;
  E := AData^.Element;
  if Length(E^.Properties.Text.Parts) = 0 then begin
    Part.Init;
    E^.Properties.Text.AddText(Part);
  end;
  E^.Properties.Text.Parts[0].Content := TopazUIFilterText(E, GtkTextboxText(AData));
  if E^.Properties.Text.Parts[0].Content <> GtkTextboxText(AData) then begin
    AData^.Updating := True;
    if AData^.Multiline then
      gtk_text_buffer_set_text(gtk_text_view_get_buffer(AData^.Inner),
        PAnsiChar(GtkText(E^.Properties.Text.Parts[0].Content)), -1)
    else
      gtk_entry_set_text(AData^.Widget, PAnsiChar(GtkText(E^.Properties.Text.Parts[0].Content)));
    AData^.Updating := False;
  end;
  GtkEmit(E, uieInput, E^.GetText);
  GtkEmit(E, uieChange, E^.GetText);
end;

function GtkSelectedTag(AData: PTopazGtkNative): Integer;
var
  Model: Pointer;
  Iter: TGtkTreeIter;
  Tag: cint;
begin
  Result := -1;
  Model := nil;
  if gtk_tree_selection_get_selected(gtk_tree_view_get_selection(AData^.Inner), @Model, @Iter) <> 0 then begin
    Tag := -1;
    gtk_tree_model_get(Model, @Iter, cint(0), @Tag, cint(-1));
    Result := Tag;
  end;
end;

procedure GtkSelectionChanged(ASelection: Pointer; AData: PTopazGtkNative); cdecl;
var
  E: PTopazUIElement;
  Index: Integer;
begin
  if AData^.Updating then
    exit;
  E := AData^.Element;
  Index := GtkSelectedTag(AData);
  if (Index < 0) or (Index = E^.Properties.SelectedIndex) then
    exit;
  E^.Properties.SelectedIndex := Index;
  GtkEmit(E, uieSelect);
  GtkEmit(E, uieChange);
end;

function GtkNativeFocusIn(AWidget, AEvent: Pointer; AData: PTopazGtkNative): cint; cdecl;
begin
  Result := 0;
  if not AData^.Updating and Assigned(AData^.Element^.Window) then
    AData^.Element^.Window^.FocusElement(AData^.Element);
end;

procedure NativeCreate(AElement: PTopazUIElement);
var
  N: PTopazGtkNative;
  View: PGtkWidget;
  Root: PGtkWidget;
begin
  if (AElement^.Base.Handle <> 0) or not Assigned(AElement^.Window) or
    not AElement^.Window^.Base.Initialized or
    not Assigned(AElement^.Window^.Base.Metadata) then
      exit;
  New(N);
  N^ := Default(TTopazGtkNative);
  N^.Element := AElement;
  N^.Multiline := AElement^.Properties.Multiline;
  N^.Password := AElement^.Properties.Password;
  N^.ModelRevision := High(UInt64);

  with AElement^.Properties do
    case Control of
      ckButton: begin
        N^.Widget := gtk_button_new();
        GtkConnect(N^.Widget, 'clicked', @GtkNativeActivated, N);
      end;
      ckCheckbox: begin
        N^.Widget := gtk_check_button_new();
        GtkConnect(N^.Widget, 'toggled', @GtkNativeActivated, N);
      end;
      ckRadio: begin
        N^.Widget := gtk_radio_button_new(nil);
        N^.Peer := gtk_radio_button_new_from_widget(N^.Widget);
        g_object_ref_sink(N^.Peer);
        GtkConnect(N^.Widget, 'toggled', @GtkNativeActivated, N);
      end;
      ckTextbox:
        if Multiline then begin
          if Password then begin
            Dispose(N);
            raise EInvalidOperation.Create(
                TopazMessage(tmMultilinePasswordTextBoxesAreNotSupported));
          end;
          N^.Widget := gtk_scrolled_window_new(nil, nil);
          gtk_scrolled_window_set_shadow_type(N^.Widget, 1);
          N^.Inner := gtk_text_view_new();
          gtk_text_view_set_wrap_mode(N^.Inner, 2);
          gtk_container_add(N^.Widget, N^.Inner);
          GtkConnect(gtk_text_view_get_buffer(N^.Inner), 'changed', @GtkTextChanged, N);
        end else begin
          N^.Widget := gtk_entry_new();
          gtk_entry_set_width_chars(N^.Widget, 1);
          gtk_entry_set_visibility(N^.Widget, Ord(not Password));
          GtkConnect(N^.Widget, 'changed', @GtkTextChanged, N);
        end;
      ckCombobox: begin
        N^.Widget := gtk_combo_box_text_new();
        GtkConnect(N^.Widget, 'changed', @GtkNativeActivated, N);
      end;
      ckSlider: begin
        N^.Widget := gtk_scale_new_with_range(GTK_ORIENTATION_HORIZONTAL, 0, 100, 1);
        gtk_scale_set_draw_value(N^.Widget, 0);
        GtkConnect(N^.Widget, 'value-changed', @GtkNativeActivated, N);
      end;
      ckProgress:
        N^.Widget := gtk_progress_bar_new();
      ckSpinEdit: begin
        N^.Widget := gtk_spin_button_new_with_range(0, 100, 1);
        gtk_entry_set_width_chars(N^.Widget, 1);
        GtkConnect(N^.Widget, 'value-changed', @GtkNativeActivated, N);
      end;
      ckListBox, ckListView, ckTreeView: begin
        N^.Widget := gtk_scrolled_window_new(nil, nil);
        gtk_scrolled_window_set_shadow_type(N^.Widget, 1);
        N^.Inner := gtk_tree_view_new();
        gtk_tree_view_set_headers_visible(N^.Inner, Ord(Control = ckListView));
        gtk_container_add(N^.Widget, N^.Inner);
        GtkConnect(gtk_tree_view_get_selection(N^.Inner), 'changed', @GtkSelectionChanged, N);
      end;
      ckStatusBar:
        N^.Widget := gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 8);
      else begin
        Dispose(N);
        exit;
      end;
    end;

  View := N^.Widget;
  if Assigned(N^.Inner) then
    View := N^.Inner;
  GtkConnect(View, 'focus-in-event', @GtkNativeFocusIn, N);

  N^.Clip := gtk_layout_new(nil, nil);
  gtk_layout_put(N^.Clip, N^.Widget, 0, 0);
  gtk_widget_show_all(N^.Clip);
  Root := GtkWindowCanvas(AElement^.Window);
  gtk_layout_put(Root, N^.Clip, 0, 0);

  AElement^.Base.Metadata := N;
  AElement^.Base.Handle := PtrUInt(N^.Widget);
  NativeUpdate(AElement);
end;

procedure NativeDestroy(AElement: PTopazUIElement);
var
  N: PTopazGtkNative;
begin
  N := PTopazGtkNative(AElement^.Base.Metadata);
  if (AElement^.Base.Handle = 0) or (N = nil) then
    exit;
  N^.Updating := True;
  AElement^.Base.Handle := 0;
  AElement^.Base.Metadata := nil;
  if Assigned(AElement^.Window) and Assigned(AElement^.Window^.Base.Metadata) then
    gtk_widget_destroy(N^.Clip);
  if N^.PulseTimer <> 0 then
    g_source_remove(N^.PulseTimer);
  if Assigned(N^.Provider) then
    g_object_unref(N^.Provider);
  if Assigned(N^.Peer) then
    g_object_unref(N^.Peer);
  Dispose(N);
end;

function GtkItemsChanged(AData: PTopazGtkNative; const AItems: array of UnicodeString): Boolean;
var
  I: SizeInt;
begin
  Result := not AData^.ItemsReady or (Length(AData^.Items) <> Length(AItems));
  if not Result then
    for I := 0 to High(AItems) do
      if AData^.Items[I] <> AItems[I] then
        Result := True;
  if Result then begin
    SetLength(AData^.Items, Length(AItems));
    for I := 0 to High(AItems) do
      AData^.Items[I] := AItems[I];
    AData^.ItemsReady := True;
  end;
end;

procedure GtkAddColumn(AView: PGtkWidget; const ATitle: UnicodeString; AIndex, AWidth: Integer);
var
  Column, Cell: Pointer;
begin
  Column := gtk_tree_view_column_new();
  Cell := gtk_cell_renderer_text_new();
  gtk_tree_view_column_set_title(Column, PAnsiChar(GtkText(ATitle)));
  gtk_tree_view_column_pack_start(Column, Cell, 1);
  gtk_tree_view_column_add_attribute(Column, Cell, 'text', AIndex);
  gtk_tree_view_column_set_resizable(Column, 1);
  if AWidth > 0 then
    gtk_tree_view_column_set_fixed_width(Column, AWidth);
  gtk_tree_view_append_column(AView, Column);
end;

procedure GtkClearColumns(AView: PGtkWidget);
var
  Column: Pointer;
begin
  repeat
    Column := gtk_tree_view_get_column(AView, 0);
    if Column <> nil then
      gtk_tree_view_remove_column(AView, Column);
  until Column = nil;
end;

procedure GtkFillListBox(AData: PTopazGtkNative; const AItems: array of UnicodeString);
var
  Types: array[0..1] of PtrUInt;
  Store: Pointer;
  Iter: TGtkTreeIter;
  I: SizeInt;
  Value: UTF8String;
begin
  Types[0] := G_TYPE_INT;
  Types[1] := G_TYPE_STRING;
  Store := gtk_list_store_newv(2, @Types[0]);
  for I := 0 to High(AItems) do begin
    Value := GtkText(AItems[I]);
    gtk_list_store_append(Store, @Iter);
    gtk_list_store_set(Store, @Iter, cint(0), cint(I), cint(1), PAnsiChar(Value), cint(-1));
  end;
  GtkClearColumns(AData^.Inner);
  GtkAddColumn(AData^.Inner, '', 1, 0);
  gtk_tree_view_set_model(AData^.Inner, Store);
  g_object_unref(Store);
end;

procedure GtkFillModel(E: PTopazUIElement; AData: PTopazGtkNative);
var
  M: TTopazUIControlModel;
  Types: array of PtrUInt;
  Store, Path: Pointer;
  Iter: TGtkTreeIter;
  Iters: array of TGtkTreeIter;
  I, J, G: SizeInt;
  Columns: SizeInt;
  Value: UTF8String;
  Part: PGtkWidget;
  Placed: array of Boolean;
  Progress: Boolean;

  procedure AddRow(AIndex: SizeInt);
  var
    C: SizeInt;
  begin
    gtk_list_store_append(Store, @Iter);
    gtk_list_store_set(Store, @Iter, cint(0), cint(AIndex), cint(-1));
    for C := 0 to Math.Min(Columns, Length(M.Rows[AIndex].Cells)) - 1 do begin
      Value := GtkText(M.Rows[AIndex].Cells[C]);
      gtk_list_store_set(Store, @Iter, cint(C + 1), PAnsiChar(Value), cint(-1));
    end;
  end;

  procedure AddNode(AIndex: SizeInt; AParent: PGtkTreeIter);
  begin
    Value := GtkText(M.Nodes[AIndex].Text);
    gtk_tree_store_append(Store, @Iters[AIndex], AParent);
    gtk_tree_store_set(Store, @Iters[AIndex], cint(0), cint(AIndex), cint(1), PAnsiChar(Value), cint(-1));
    Placed[AIndex] := True;
  end;

begin
  M := E^.Properties.Model;
  if (M = nil) or (M.Revision = AData^.ModelRevision) then
    exit;
  AData^.ModelRevision := M.Revision;
  case E^.Properties.Control of
    ckListView: begin
      Columns := Math.Max(1, Length(M.Columns));
      SetLength(Types, Columns + 1);
      Types[0] := G_TYPE_INT;
      for I := 1 to Columns do
        Types[I] := G_TYPE_STRING;
      Store := gtk_list_store_newv(Length(Types), @Types[0]);
      for G := -1 to High(M.Groups) do begin
        if G >= 0 then begin
          Value := GtkText(M.Groups[G].Text);
          gtk_list_store_append(Store, @Iter);
          gtk_list_store_set(Store, @Iter, cint(0), cint(-1), cint(1), PAnsiChar(Value), cint(-1));
        end;
        for J := 0 to High(M.Rows) do
          if ((G = -1) and (M.Rows[J].GroupID = 0)) or
            ((G >= 0) and (M.Rows[J].GroupID = M.Groups[G].ID)) then
              AddRow(J);
      end;
      GtkClearColumns(AData^.Inner);
      for I := 0 to High(M.Columns) do
        GtkAddColumn(AData^.Inner, M.Columns[I].Text, I + 1, M.Columns[I].Width);
      if Length(M.Columns) = 0 then
        GtkAddColumn(AData^.Inner, '', 1, 0);
      gtk_tree_view_set_model(AData^.Inner, Store);
      g_object_unref(Store);
    end;
    ckTreeView: begin
      SetLength(Types, 2);
      Types[0] := G_TYPE_INT;
      Types[1] := G_TYPE_STRING;
      Store := gtk_tree_store_newv(2, @Types[0]);
      SetLength(Iters, Length(M.Nodes));
      SetLength(Placed, Length(M.Nodes));
      repeat
        Progress := False;
        for I := 0 to High(M.Nodes) do begin
          if Placed[I] then
            continue;
          if M.Nodes[I].ParentID = 0 then begin
            AddNode(I, nil);
            Progress := True;
          end else
            for J := 0 to High(M.Nodes) do
              if Placed[J] and (M.Nodes[J].ID = M.Nodes[I].ParentID) then begin
                AddNode(I, @Iters[J]);
                Progress := True;
                break;
              end;
        end;
      until not Progress;
      GtkClearColumns(AData^.Inner);
      GtkAddColumn(AData^.Inner, '', 1, 0);
      gtk_tree_view_set_model(AData^.Inner, Store);
      for I := 0 to High(M.Nodes) do
        if Placed[I] and M.Nodes[I].Expanded then begin
          Path := gtk_tree_model_get_path(Store, @Iters[I]);
          gtk_tree_view_expand_row(AData^.Inner, Path, 0);
          gtk_tree_path_free(Path);
        end;
      g_object_unref(Store);
    end;
    ckStatusBar: begin
      gtk_widget_destroy(AData^.Widget);
      AData^.Widget := gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 8);
      for I := 0 to High(M.Columns) do begin
        Part := gtk_label_new(PAnsiChar(GtkText(M.Columns[I].Text)));
        gtk_widget_set_size_request(Part, M.Columns[I].Width, -1);
        gtk_box_pack_start(AData^.Widget, Part, 0, 0, 0);
      end;
      gtk_layout_put(AData^.Clip, AData^.Widget, 0, 0);
      gtk_widget_show_all(AData^.Widget);
      E^.Base.Handle := PtrUInt(AData^.Widget);
    end;
    else;
  end;
end;

function GtkSelectTag(AView: PGtkWidget; AModel: Pointer; AParent: PGtkTreeIter;
  ATag: Integer): Boolean;
var
  Iter: TGtkTreeIter;
  Tag: cint;
begin
  Result := False;
  if gtk_tree_model_iter_children(AModel, @Iter, AParent) = 0 then
    exit;
  repeat
    Tag := -1;
    gtk_tree_model_get(AModel, @Iter, cint(0), @Tag, cint(-1));
    if Tag = ATag then begin
      gtk_tree_selection_select_iter(gtk_tree_view_get_selection(AView), @Iter);
      exit(True);
    end;
    if GtkSelectTag(AView, AModel, @Iter, ATag) then
      exit(True);
  until gtk_tree_model_iter_next(AModel, @Iter) = 0;
end;

function GtkElementVisible(AElement: PTopazUIElement): Boolean;
var
  Cur, Parent: PTopazUIElement;
begin
  Cur := AElement;
  while Assigned(Cur) do begin
    if not Cur^.Properties.Visible or (Cur^.Properties.Style.Display = udNone) or
      Cur^.Properties.NativeHidden then
      exit(False);
    if Cur^.ParentType <> eptElement then
      break;
    Parent := Cur^.ParentElement;
    if (Parent^.Properties.Control = ckTabView) and
      ((Parent^.Properties.SelectedIndex < 0) or
       (Parent^.Properties.SelectedIndex >= Length(Parent^.Children)) or
       (Parent^.Children[Parent^.Properties.SelectedIndex] <> Cur)) then
        exit(False);
    Cur := Parent;
  end;
  Result := True;
end;

function GtkClipBounds(AElement: PTopazUIElement; const ABounds: TTopazUIRect): TTopazUIRect;
var
  Cur: PTopazUIElement;
  R: TTopazUIRect;
begin
  Result := ABounds;
  Cur := AElement;
  while Cur^.ParentType = eptElement do begin
    Cur := Cur^.ParentElement;
    if Cur^.Properties.Style.Overflow = ovVisible then
      continue;
    R := Cur^.AbsoluteBounds;
    Result := TTopazUIRect.Create(Math.Max(Result.Left, R.Left), Math.Max(Result.Top, R.Top),
      Math.Min(Result.Right, R.Right), Math.Min(Result.Bottom, R.Bottom));
  end;
end;

procedure GtkPlace(AElement: PTopazUIElement; AData: PTopazGtkNative);
var
  Bounds, Clip: TTopazUIRect;
  Visible: Boolean;
begin
  Bounds := AElement^.AbsoluteBounds;
  Clip := GtkClipBounds(AElement, Bounds);
  Visible := GtkElementVisible(AElement) and (Clip.Width >= 1) and (Clip.Height >= 1);
  gtk_widget_set_visible(AData^.Clip, Ord(Visible));
  if not Visible then
    exit;
  gtk_layout_move(GtkWindowCanvas(AElement^.Window), AData^.Clip, Round(Clip.Left), Round(Clip.Top));
  gtk_widget_set_size_request(AData^.Clip, Round(Clip.Width), Round(Clip.Height));
  gtk_layout_move(AData^.Clip, AData^.Widget, Round(Bounds.Left - Clip.Left),
    Round(Bounds.Top - Clip.Top));
  gtk_widget_set_size_request(AData^.Widget, Math.Max(1, Round(Bounds.Width)),
    Math.Max(1, Round(Bounds.Height)));
end;

procedure GtkApplyHitTransparency(AElement: PTopazUIElement; AClip: PGtkWidget);
var
  Current: PTopazUIElement;
  Win, Region: Pointer;
begin
  Win := gtk_widget_get_window(AClip);
  if Win = nil then
    exit;

  Current := AElement;
  while Assigned(Current) do begin
    if Current^.Properties.HitTransparent then begin
      Region := cairo_region_create();
      gdk_window_input_shape_combine_region(Win, Region, 0, 0);
      cairo_region_destroy(Region);
      exit;
    end;
    if Current^.ParentType <> eptElement then
      break;
    Current := Current^.ParentElement;
  end;
  gdk_window_input_shape_combine_region(Win, nil, 0, 0);
end;

function GtkPulseTick(AData: Pointer): cint; cdecl;
begin
  gtk_progress_bar_pulse(PTopazGtkNative(AData)^.Widget);
  Result := 1;
end;

procedure GtkStyleNative(N: PTopazGtkNative; AWidget: PGtkWidget; const ACss: AnsiString);
begin
  if N^.Provider = nil then begin
    N^.Provider := gtk_css_provider_new();
    gtk_style_context_add_provider(gtk_widget_get_style_context(AWidget), N^.Provider, 600);
  end;
  gtk_css_provider_load_from_data(N^.Provider, PAnsiChar(ACss), -1, nil);
end;

procedure GtkApplyOptions(AElement: PTopazUIElement; N: PTopazGtkNative);
var
  Css, Number: AnsiString;
  Target, Child: PGtkWidget;
  Column, List: Pointer;
  Node: ^Pointer;
  I: SizeInt;
  Align: Single;
  Format: TFormatSettings;
begin
  with AElement^.Properties do begin
    if not Options.Active then
      exit;
    Target := N^.Widget;
    if Assigned(N^.Inner) then
      Target := N^.Inner;
    if Options.Hint = '' then
      gtk_widget_set_tooltip_text(Target, nil)
    else
      gtk_widget_set_tooltip_text(Target, PAnsiChar(GtkText(Options.Hint)));
    Css := '';
    Format := DefaultFormatSettings;
    Format.DecimalSeparator := '.';
    if Length(Text.Parts) > 0 then
      with Text.Parts[0].Font do begin
        if (Name <> '') and not SameText(Name, 'default') then
          Css := Css + 'font-family: "' + GtkText(StringReplace(Name, '"', '', [rfReplaceAll])) + '"; ';
        if Size > 0 then begin
          Str(Size:0:2, Number);
          Css := Css + 'font-size: ' + Number + 'px; ';
        end;
        if Weight >= 600 then
          Css := Css + 'font-weight: bold; ';
        if Style <> fsNormal then
          Css := Css + 'font-style: italic; ';
      end;
    if Css <> '' then
      Css := '* { ' + Css + '}';
    GtkStyleNative(N, Target, Css);
    Align := -1;
    if Options.TextAlign = 'left' then
      Align := 0
    else if Options.TextAlign = 'center' then
      Align := 0.5
    else if Options.TextAlign = 'right' then
      Align := 1;
    case Control of
      ckButton, ckCheckbox, ckRadio: begin
        Child := gtk_bin_get_child(N^.Widget);
        if (Align >= 0) and Assigned(Child) then
          gtk_widget_set_halign(Child, Round(Align * 2) + 1);
        if Control = ckButton then begin
          if Options.ImagePosition = 'right' then
            gtk_button_set_image_position(N^.Widget, 1)
          else if Options.ImagePosition = 'top' then
            gtk_button_set_image_position(N^.Widget, 2)
          else if Options.ImagePosition = 'bottom' then
            gtk_button_set_image_position(N^.Widget, 3)
          else
            gtk_button_set_image_position(N^.Widget, 0);
          if Options.IconOnly and Assigned(Image) then
            gtk_button_set_label(N^.Widget, '');
        end else begin
          if Options.TextOnLeft then
            gtk_widget_set_direction(N^.Widget, 2)
          else
            gtk_widget_set_direction(N^.Widget, 0);
          if Control = ckCheckbox then
            gtk_toggle_button_set_inconsistent(N^.Widget, Ord(Options.Indeterminate));
        end;
      end;
      ckTextbox:
        if Multiline then begin
          gtk_text_view_set_editable(N^.Inner, Ord(Enabled and not Options.ReadOnly));
          if Options.TextAlign = 'center' then
            gtk_text_view_set_justification(N^.Inner, 2)
          else if Options.TextAlign = 'right' then
            gtk_text_view_set_justification(N^.Inner, 1)
          else
            gtk_text_view_set_justification(N^.Inner, 0);
        end else begin
          gtk_editable_set_editable(N^.Widget, Ord(not Options.ReadOnly));
          gtk_entry_set_alignment(N^.Widget, Math.Max(0, Align));
        end;
      ckSpinEdit: begin
        gtk_editable_set_editable(N^.Widget, Ord(not Options.ReadOnly));
        gtk_entry_set_alignment(N^.Widget, Math.Max(0, Align));
        gtk_spin_button_set_wrap(N^.Widget, Ord(Options.WrapValue));
        if Options.Decimals >= 0 then
          gtk_spin_button_set_digits(N^.Widget, Math.Min(10, Options.Decimals));
      end;
      ckSlider: begin
        gtk_orientable_set_orientation(N^.Widget, Ord(Options.Vertical));
        gtk_range_set_inverted(N^.Widget, Ord(Options.Inverted xor Options.Vertical));
        gtk_scale_clear_marks(N^.Widget);
        if (Options.TickCount >= 2) and (Max > Min) then
          for I := 0 to Math.Min(Options.TickCount, 200) - 1 do
            gtk_scale_add_mark(N^.Widget, Min + (Max - Min) * I / (Math.Min(Options.TickCount, 200) - 1),
              3, nil);
      end;
      ckProgress:
        if Options.Indeterminate then begin
          if N^.PulseTimer = 0 then
            N^.PulseTimer := g_timeout_add(100, @GtkPulseTick, N);
        end else if N^.PulseTimer <> 0 then begin
          g_source_remove(N^.PulseTimer);
          N^.PulseTimer := 0;
        end;
      ckStatusBar: begin
        List := gtk_container_get_children(N^.Widget);
        Node := List;
        while Node <> nil do begin
          gtk_label_set_xalign(Node^, IfThen(Align < 0, 0.5, Align));
          Node := PPointer(PByte(Node) + SizeOf(Pointer))^;
        end;
        g_list_free(List);
      end;
      ckListBox, ckListView, ckTreeView: begin
        gtk_tree_view_set_grid_lines(N^.Inner, IfThen(Options.ShowGrid and (Control = ckListView), 3, 0));
        if Control = ckListView then
          gtk_tree_view_set_headers_visible(N^.Inner, Ord(not Options.HideHeader))
        else if Options.RowHeight > 0 then begin
          Column := gtk_tree_view_get_column(N^.Inner, 0);
          if Column <> nil then begin
            List := gtk_cell_layout_get_cells(Column);
            Node := List;
            while Node <> nil do begin
              gtk_cell_renderer_set_fixed_size(Node^, -1, Options.RowHeight);
              Node := PPointer(PByte(Node) + SizeOf(Pointer))^;
            end;
            g_list_free(List);
          end;
        end;
      end;
      else;
    end;
  end;
end;

procedure NativeUpdate(AElement: PTopazUIElement);
var
  N: PTopazGtkNative;
  I: SizeInt;
  NewText: UnicodeString;
  Pixbuf: Pointer;
  Range: Double;
  HadFocus: Boolean;
begin
  N := PTopazGtkNative(AElement^.Base.Metadata);
  if (AElement^.Base.Handle = 0) or (N = nil) or not Assigned(AElement^.Window) or
    not AElement^.Window^.Base.Initialized then
      exit;

  GtkApplyHitTransparency(AElement, N^.Clip);
  if (AElement^.Properties.Control = ckTextbox) and
    ((N^.Multiline <> AElement^.Properties.Multiline) or
     (N^.Password <> AElement^.Properties.Password)) then begin
    HadFocus := AElement^.Window^.FocusedElement = AElement;
    NativeDestroy(AElement);
    NativeCreate(AElement);
    if HadFocus then
      NativeFocus(AElement);
    exit;
  end;

  N^.Updating := True;
  try
    GtkFillModel(AElement, N);
    with AElement^.Properties do begin
      case Control of
        ckButton, ckCheckbox, ckRadio: begin
          gtk_button_set_label(N^.Widget, PAnsiChar(GtkText(AElement^.GetText)));
          if (Control = ckButton) and Assigned(Image) then begin
            Pixbuf := GtkImagePixbuf(Image);
            gtk_button_set_image(N^.Widget, gtk_image_new_from_pixbuf(Pixbuf));
            gtk_button_set_always_show_image(N^.Widget, 1);
            g_object_unref(Pixbuf);
          end;
          if Control = ckButton then
            gtk_button_set_relief(N^.Widget, IfThen(NativeBorder, 0, 2))
          else if Checked then
            gtk_toggle_button_set_active(N^.Widget, 1)
          else if Control = ckRadio then
            gtk_toggle_button_set_active(N^.Peer, 1)
          else
            gtk_toggle_button_set_active(N^.Widget, 0);
        end;
        ckTextbox: begin
          NewText := AElement^.GetText;
          if GtkTextboxText(N) <> NewText then
            if Multiline then
              gtk_text_buffer_set_text(gtk_text_view_get_buffer(N^.Inner), PAnsiChar(GtkText(NewText)), -1)
            else
              gtk_entry_set_text(N^.Widget, PAnsiChar(GtkText(NewText)));
          if Multiline then
            gtk_text_view_set_editable(N^.Inner, Ord(Enabled))
          else begin
            gtk_entry_set_placeholder_text(N^.Widget, PAnsiChar(GtkText(Placeholder)));
            gtk_entry_set_has_frame(N^.Widget, Ord(NativeBorder));
          end;
        end;
        ckCombobox: begin
          if GtkItemsChanged(N, Items) then begin
            gtk_combo_box_text_remove_all(N^.Widget);
            for I := 0 to High(Items) do
              gtk_combo_box_text_append_text(N^.Widget, PAnsiChar(GtkText(Items[I])));
          end;
          if (SelectedIndex >= -1) and (SelectedIndex <= High(Items)) then
            gtk_combo_box_set_active(N^.Widget, SelectedIndex);
        end;
        ckSlider: begin
          gtk_range_set_range(N^.Widget, Min, Math.Max(Min + 1E-9, Max));
          gtk_range_set_value(N^.Widget, Value);
        end;
        ckSpinEdit: begin
          if IsNan(Value) or IsInfinite(Value) or IsNan(Min) or IsInfinite(Min) or
            IsNan(Max) or IsInfinite(Max) or (Min > Max) then
              raise EArgumentException.Create(TopazMessage(tmInvalidSpinEditRangeOrValue));
          Value := Math.Max(Min, Math.Min(Max, Value));
          gtk_spin_button_set_range(N^.Widget, Min, Max);
          gtk_spin_button_set_increments(N^.Widget, Math.Max(1E-9, Step), Math.Max(1E-9, Step) * 10);
          gtk_spin_button_set_digits(N^.Widget, IfThen(Frac(Step) = 0, 0, 3));
          gtk_spin_button_set_value(N^.Widget, Value);
        end;
        ckProgress: begin
          Range := Max - Min;
          if Range > 0 then
            gtk_progress_bar_set_fraction(N^.Widget, Math.Max(0, Math.Min(1, (Value - Min) / Range)))
          else
            gtk_progress_bar_set_fraction(N^.Widget, 0);
        end;
        ckListBox, ckListView, ckTreeView: begin
          if (Control = ckListBox) and GtkItemsChanged(N, Items) then
            GtkFillListBox(N, Items);
          if gtk_tree_view_get_model(N^.Inner) <> nil then
            if SelectedIndex < 0 then
              gtk_tree_selection_unselect_all(gtk_tree_view_get_selection(N^.Inner))
            else if GtkSelectedTag(N) <> SelectedIndex then
              GtkSelectTag(N^.Inner, gtk_tree_view_get_model(N^.Inner), nil, SelectedIndex);
        end;
        else;
      end;
      gtk_widget_set_sensitive(N^.Widget, Ord(Enabled));
    end;
    GtkApplyOptions(AElement, N);
    GtkPlace(AElement, N);
  finally
    N^.Updating := False;
  end;
end;

procedure NativeFocus(AElement: PTopazUIElement);
var
  N: PTopazGtkNative;
begin
  N := PTopazGtkNative(AElement^.Base.Metadata);
  if (AElement^.Base.Handle = 0) or (N = nil) then
    exit;
  N^.Updating := True;
  if Assigned(N^.Inner) then
    gtk_widget_grab_focus(N^.Inner)
  else
    gtk_widget_grab_focus(N^.Widget);
  N^.Updating := False;
end;
