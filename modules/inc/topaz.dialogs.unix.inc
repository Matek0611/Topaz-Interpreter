{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

const
  GTK_DIALOG_ACCEPT = -3;
  GTK_DIALOG_CANCEL = -6;

procedure GtkAddDialogFilters(ADialog: PGtkWidget; const AFilter: UnicodeString);
var
  Parts, Patterns: TStringArray;
  Filter: Pointer;
  I, J: SizeInt;
begin
  if AFilter = '' then
    exit;
  Parts := String(UTF8Encode(AFilter)).Split(['|']);
  if Odd(Length(Parts)) then
    raise EArgumentException.Create(TopazMessage(tmFilterMustContainLabelPatternsPairs));
  I := 0;
  while I < Length(Parts) do begin
    if (Parts[I] = '') or (Parts[I + 1] = '') then
      raise EArgumentException.Create(TopazMessage(tmFilterLabelsAndPatternsMustNotBe));
    Filter := gtk_file_filter_new();
    gtk_file_filter_set_name(Filter, PAnsiChar(Parts[I]));
    Patterns := Parts[I + 1].Split([';']);
    for J := 0 to High(Patterns) do
      if Patterns[J] = '*.*' then
        gtk_file_filter_add_pattern(Filter, '*')
      else
        gtk_file_filter_add_pattern(Filter, PAnsiChar(Patterns[J]));
    gtk_file_chooser_add_filter(ADialog, Filter);
    Inc(I, 2);
  end;
end;

procedure GtkCloseDialog(ADialog: PGtkWidget);
begin
  gtk_widget_destroy(ADialog);
  while gtk_events_pending() <> 0 do
    gtk_main_iteration_do(0);
end;

procedure GtkFileDialog(AKind: TTopazDialogKind; const AOptions: TTopazDialogOptions;
  AParent: PGtkWidget; var AResult: TTopazDialogResult);
var
  Dialog: PGtkWidget;
  Title, Path: UnicodeString;
  Action: Integer;
  List, Item: PGSList;
  Accept: PAnsiChar;
begin
  case AKind of
    dkSaveFile: Action := 1;
    dkOpenFolder, dkSaveFolder: Action := 2;
    else
      Action := 0;
  end;
  Accept := '_Open';
  if AKind in [dkSaveFile, dkSaveFolder] then
    Accept := '_Save';
  Title := AOptions.Title;
  Dialog := gtk_file_chooser_dialog_new(PAnsiChar(GtkText(Title)), AParent, Action, nil, nil);
  try
    gtk_dialog_add_button(Dialog, '_Cancel', GTK_DIALOG_CANCEL);
    gtk_dialog_add_button(Dialog, Accept, GTK_DIALOG_ACCEPT);
    gtk_dialog_set_default_response(Dialog, GTK_DIALOG_ACCEPT);
    gtk_file_chooser_set_select_multiple(Dialog, Ord(AOptions.Multiple));
    if AKind = dkSaveFile then
      gtk_file_chooser_set_do_overwrite_confirmation(Dialog, 1);
    GtkAddDialogFilters(Dialog, AOptions.Filter);
    Path := AOptions.Path;
    if Path <> '' then
      if DirectoryExists(Path) then
        gtk_file_chooser_set_current_folder(Dialog, PAnsiChar(GtkText(ExpandFileName(Path))))
      else begin
        gtk_file_chooser_set_current_folder(Dialog,
          PAnsiChar(GtkText(ExtractFileDir(ExpandFileName(Path)))));
        if AKind = dkSaveFile then
          gtk_file_chooser_set_current_name(Dialog, PAnsiChar(GtkText(ExtractFileName(Path))));
      end;
    if gtk_dialog_run(Dialog) <> GTK_DIALOG_ACCEPT then
      exit;
    List := gtk_file_chooser_get_filenames(Dialog);
    Item := List;
    while Item <> nil do begin
      Path := TopazUTF8Decode(StrPas(PAnsiChar(Item^.data)));
      if (AKind = dkSaveFile) and (AOptions.DefaultExtension <> '') and
        (ExtractFileExt(Path) = '') then
          Path += '.' + AOptions.DefaultExtension;
      Insert(Path, AResult.Paths, Length(AResult.Paths));
      g_free(Item^.data);
      Item := Item^.next;
    end;
    g_slist_free(List);
    AResult.Accepted := Length(AResult.Paths) > 0;
  finally
    GtkCloseDialog(Dialog);
  end;
end;

function GtkColorChannel(AValue: Double): Cardinal;
begin
  Result := Round(Max(0, Min(1, AValue)) * 255);
end;

function NativeShowDialog(AKind: TTopazDialogKind;
  const AOptions: TTopazDialogOptions): TTopazDialogResult;
var
  Parent, Dialog, Content, TextWidget: PGtkWidget;
  Color: TGdkRGBA;
  Description: Pointer;
  Message: UnicodeString;
  I, Response: Integer;
begin
  if AKind in [dkPrint, dkAuthenticate] then
    raise ENotSupportedException.Create(
        TopazMessage(tmPrintAndAuthenticationDialogsAreNotSupported));
  InitializeGtkDisplay;
  Result := Default(TTopazDialogResult);
  Result.Button := -1;
  Parent := nil;
  if Assigned(AOptions.Owner) then
    Parent := PGtkWidget(PtrUInt(AOptions.Owner^.Base.Handle));

  case AKind of
    dkOpenFile, dkSaveFile, dkOpenFolder, dkSaveFolder:
      GtkFileDialog(AKind, AOptions, Parent, Result);
    dkColor: begin
      Dialog := gtk_color_chooser_dialog_new(PAnsiChar(GtkText(AOptions.Title)), Parent);
      try
        Color.red := (AOptions.Color shr 24) / 255;
        Color.green := ((AOptions.Color shr 16) and $FF) / 255;
        Color.blue := ((AOptions.Color shr 8) and $FF) / 255;
        Color.alpha := (AOptions.Color and $FF) / 255;
        gtk_color_chooser_set_rgba(Dialog, @Color);
        if gtk_dialog_run(Dialog) = -5 then begin
          gtk_color_chooser_get_rgba(Dialog, @Color);
          Result.Color := (GtkColorChannel(Color.red) shl 24) or
            (GtkColorChannel(Color.green) shl 16) or
            (GtkColorChannel(Color.blue) shl 8) or GtkColorChannel(Color.alpha);
          Result.Accepted := True;
        end;
      finally
        GtkCloseDialog(Dialog);
      end;
    end;
    dkFont: begin
      Dialog := gtk_font_chooser_dialog_new(PAnsiChar(GtkText(AOptions.Title)), Parent);
      try
        Message := AOptions.FontName;
        if AOptions.Bold then
          Message += ' Bold';
        if AOptions.Italic then
          Message += ' Italic';
        Message += ' ' + UnicodeString(IntToStr(Round(AOptions.FontSize)));
        gtk_font_chooser_set_font(Dialog, PAnsiChar(GtkText(Message)));
        if gtk_dialog_run(Dialog) = -5 then begin
          Description := gtk_font_chooser_get_font_desc(Dialog);
          if Description <> nil then begin
            Result.FontName := TopazUTF8Decode(StrPas(pango_font_description_get_family(Description)));
            Result.FontSize := pango_font_description_get_size(Description) / 1024;
            Result.Bold := pango_font_description_get_weight(Description) >= 600;
            Result.Italic := pango_font_description_get_style(Description) <> 0;
            pango_font_description_free(Description);
            Result.Accepted := True;
          end;
        end;
      finally
        GtkCloseDialog(Dialog);
      end;
    end;
    dkTask: begin
      Dialog := gtk_dialog_new();
      try
        gtk_window_set_title(Dialog, PAnsiChar(GtkText(AOptions.Title)));
        if Parent <> nil then
          gtk_window_set_transient_for(Dialog, Parent);
        Message := AOptions.Text;
        if AOptions.Detail <> '' then
          Message += LineEnding + LineEnding + AOptions.Detail;
        Content := gtk_dialog_get_content_area(Dialog);
        TextWidget := gtk_label_new(PAnsiChar(GtkText(Message)));
        gtk_widget_set_size_request(TextWidget, 320, 80);
        gtk_box_pack_start(Content, TextWidget, 1, 1, 12);
        for I := 0 to High(AOptions.Buttons) do
          gtk_dialog_add_button(Dialog, PAnsiChar(GtkText(AOptions.Buttons[I])), I + 1);
        gtk_dialog_set_default_response(Dialog, AOptions.DefaultButton + 1);
        gtk_widget_show_all(Content);
        repeat
          Response := gtk_dialog_run(Dialog);
        until (Response > 0) or (AOptions.CancelButton >= 0);
        if Response > 0 then
          Result.Button := Response - 1
        else
          Result.Button := AOptions.CancelButton;
        Result.Accepted := Result.Button <> AOptions.CancelButton;
      finally
        GtkCloseDialog(Dialog);
      end;
    end;
    else;
  end;

  if Result.Accepted then
    Result.Status := 'accepted'
  else
    Result.Status := 'cancelled';
end;
