{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type

  { TTUIActions }

  TTUIActions = packed class
  public
    procedure FileNewModule(AObject: TObject);
    procedure ClearMessages(Sender: TObject);
    procedure CopyMessages(Sender: TObject);
    procedure TabClose(ASender: TObject; AIndex: SizeInt;
      var ACanClose: Boolean);
    procedure ConfirmCloseTab(Sender: TObject);
    procedure CancelCloseTab(Sender: TObject);
    procedure ConfirmExit(Sender: TObject);
    procedure CancelExit(Sender: TObject);
    procedure ApplySettings(Sender: TObject);
    procedure CancelSettings(Sender: TObject);
  end;

  { TTopazXRunWindow }

  TTopazXRunWindow = class(TTUIWindow)
  public
    procedure Close; override;
  end;

  { TTopazXDebugWindow }

  TTopazXDebugWindow = class(TTUIWindow)
  private
    FTabs: TTUITabControl;
    FByteCodeMemo: TTUIMemo;
    FVariablesList, FCallStackList, FRuntimeList: TTUIListView;
    FContinueButton, FStepButton: TTUIButton;

    procedure ContinueExecution(Sender: TObject);
    procedure StepExecution(Sender: TObject);
  public
    constructor Create(ATerminal: TTUITerminal); reintroduce;

    procedure Close; override;
    procedure UpdateSnapshot(const AByteCode, AVariables, ACallStack,
      ARuntime: UnicodeString; ACurrentInstructionLine: SizeInt);
    procedure UpdateCaptions;
  end;

  { TTopazXConsoleInputBox }

  TTopazXConsoleInputBox = class(TTUITextBox)
  protected
    procedure HandleKey(AKey: UnicodeChar; AShiftState: TShiftState); override;
  end;

  { TTopazXConsoleTerminal }

  TTopazXConsoleTerminal = class(TTUIContainer)
  private
    FOutputMemo: TTUIMemo;
    FInputBox: TTopazXConsoleInputBox;
    FInputPrompt: TTUILabel;

    procedure LayoutControls;
  public
    constructor Create(const ATerminal: TTUITerminal); override;
    procedure Resize(AWidth, AHeight: Integer); override;
    procedure SetInputVisible(AValue: Boolean);

    property OutputMemo: TTUIMemo read FOutputMemo;
    property InputBox: TTopazXConsoleInputBox read FInputBox;
  end;

  { TTopazXSettingsWindow }

  TTopazXSettingsWindow = class(TTUIWindow)
  public
    procedure Close; override;
    function ProcessEvent(var AEvent: TTUIEvent): Boolean; override;
  end;

  { TTopazXCloseConfirmWindow }

  TTopazXCloseConfirmWindow = class(TTUIWindow)
  public
    procedure Close; override;
  end;

  { TTopazXFindReplaceWindow }

  TTopazXFindReplaceWindow = class(TTUIWindow)
  private
    FEditor: TTUISourceCodeEditor;
    FFindText, FReplaceText: TTUITextBox;
    FStatusLabel: TTUILabel;
    FReplaceMode: Boolean;
  public
    constructor Create(ATerminal: TTUITerminal;
      AEditor: TTUISourceCodeEditor; AReplaceMode: Boolean); reintroduce;

    procedure Close; override;
    procedure FindNext(Sender: TObject);
    procedure ReplaceNext(Sender: TObject);
    procedure ReplaceAll(Sender: TObject);
    procedure CloseDialog(Sender: TObject);
  end;

var
  TUIActions: TTUIActions;

{ TTopazXRunWindow }

procedure TTopazXRunWindow.Close;
begin
  inherited Close;

  if Application.TUI.RunWnd = Self then begin
    Application.TUI.RunWnd := nil;
    Application.TUI.RunTerminal := nil;
    Application.TUI.RunMemo := nil;
    Application.TUI.RunInput := nil;
  end;
end;

{ TTopazXDebugWindow }

constructor TTopazXDebugWindow.Create(ATerminal: TTUITerminal);
begin
  inherited Create(ATerminal, TTUIStrings.Windows.Debugger);

  Bounds := TRect.Create(3, 1, 77, 23);
  Resizable := True;
  ShowBorderButtons := Application.TUI.ShowBorderButtons;
  Visible := False;

  FTabs := TTUITabControl.Create(ATerminal);
  FTabs.Bounds := TRect.Create(1, 0, 70, 17);
  FTabs.Anchors := [tlaAnchorLeft, tlaAnchorTop, tlaAnchorRight,
    tlaAnchorBottom];
  AddControl(FTabs);

  FByteCodeMemo := TTUIMemo.Create(ATerminal);
  FByteCodeMemo.ReadOnly := True;
  FTabs.AddTab(TTUIStrings.Windows.DebuggerByteCode, FByteCodeMemo);

  FVariablesList := TTUIListView.Create(ATerminal);
  FTabs.AddTab(TTUIStrings.Windows.DebuggerVariables, FVariablesList);

  FCallStackList := TTUIListView.Create(ATerminal);
  FTabs.AddTab(TTUIStrings.Windows.DebuggerCallStack, FCallStackList);

  FRuntimeList := TTUIListView.Create(ATerminal);
  FTabs.AddTab(TTUIStrings.Windows.DebuggerRuntime, FRuntimeList);

  FContinueButton := TTUIButton.Create(ATerminal,
    TTUIStrings.Commands.DebugContinue);
  FContinueButton.Bounds := TRect.Create(35, 18, 51, 21);
  FContinueButton.Anchors := [tlaAnchorRight, tlaAnchorBottom];
  FContinueButton.OnClick := @ContinueExecution;
  AddControl(FContinueButton);

  FStepButton := TTUIButton.Create(ATerminal, TTUIStrings.Commands.DebugStep);
  FStepButton.Bounds := TRect.Create(53, 18, 69, 21);
  FStepButton.Anchors := [tlaAnchorRight, tlaAnchorBottom];
  FStepButton.OnClick := @StepExecution;
  AddControl(FStepButton);
end;

procedure TTopazXDebugWindow.Close;
begin
  inherited Close;

  if Application.TUI.DebugWnd = Self then
    Application.TUI.DebugWnd := nil;
end;

procedure TTopazXDebugWindow.UpdateSnapshot(const AByteCode, AVariables,
  ACallStack, ARuntime: UnicodeString; ACurrentInstructionLine: SizeInt);
var
  Lines: TStringList;
  i: SizeInt;
begin
  FByteCodeMemo.Text := AByteCode;
  FByteCodeMemo.ScrollToLine(ACurrentInstructionLine);
  Lines := TStringList.Create;
  try
    Lines.Text := AVariables;
    FVariablesList.Clear;
    for i := 0 to Lines.Count - 1 do
      if Lines[i] <> '' then begin
        if Lines[i][1] = '#' then
          FVariablesList.AddGroupHeader(Copy(Lines[i], 2, MaxInt))
        else
          FVariablesList.AddItem(Lines[i]);
      end;

    Lines.Text := ACallStack;
    FCallStackList.Clear;
    for i := 0 to Lines.Count - 1 do
      FCallStackList.AddItem(Lines[i]);

    Lines.Text := ARuntime;
    FRuntimeList.Clear;
    for i := 0 to Lines.Count - 1 do
      FRuntimeList.AddItem(Lines[i]);
  finally
    Lines.Free;
  end;
end;

procedure TTopazXDebugWindow.UpdateCaptions;
begin
  Title := TTUIStrings.Windows.Debugger;
  FContinueButton.Caption := TTUIStrings.Commands.DebugContinue;
  FStepButton.Caption := TTUIStrings.Commands.DebugStep;
  FTabs.SetTabCaption(0, TTUIStrings.Windows.DebuggerByteCode);
  FTabs.SetTabCaption(1, TTUIStrings.Windows.DebuggerVariables);
  FTabs.SetTabCaption(2, TTUIStrings.Windows.DebuggerCallStack);
  FTabs.SetTabCaption(3, TTUIStrings.Windows.DebuggerRuntime);
end;

procedure TTopazXDebugWindow.ContinueExecution(Sender: TObject);
begin
  Application.ResumeTUIDebugger(False);
end;

procedure TTopazXDebugWindow.StepExecution(Sender: TObject);
begin
  Application.ResumeTUIDebugger(True);
end;

{ TTopazXConsoleInputBox }

procedure TTopazXConsoleInputBox.HandleKey(AKey: UnicodeChar;
  AShiftState: TShiftState);
begin
  if AKey = #13 then begin
    Application.SubmitRunInput(Text);
    Text := '';
  end else
    inherited HandleKey(AKey, AShiftState);
end;

{ TTopazXConsoleTerminal }

constructor TTopazXConsoleTerminal.Create(const ATerminal: TTUITerminal);
begin
  inherited Create(ATerminal);

  FOutputMemo := TTUIMemo.Create(ATerminal);
  FOutputMemo.ReadOnly := True;
  FOutputMemo.BorderVisible := False;
  AddControl(FOutputMemo);

  FInputBox := TTopazXConsoleInputBox.Create(ATerminal);
  FInputBox.BorderVisible := False;
  FInputBox.Visible := False;
  AddControl(FInputBox);

  FInputPrompt := TTUILabel.Create(ATerminal, '>');
  FInputPrompt.Enabled := False;
  FInputPrompt.Visible := False;
  AddControl(FInputPrompt);

  LayoutControls;
end;

procedure TTopazXConsoleTerminal.LayoutControls;
var
  InputTop: SizeInt;
begin
  InputTop := Max(Bounds.Top, Bounds.Bottom - 3);
  FOutputMemo.Bounds := TRect.Create(Bounds.Left, Bounds.Top,
    Bounds.Right, InputTop - 1);
  FInputBox.Bounds := TRect.Create(Bounds.Left + 2, InputTop,
    Bounds.Right, Bounds.Bottom);
  FInputPrompt.Bounds := TRect.Create(Bounds.Left + 1, InputTop + 1,
    Bounds.Left + 2, InputTop + 1);
end;

procedure TTopazXConsoleTerminal.SetInputVisible(AValue: Boolean);
begin
  FInputBox.Visible := AValue;
  FInputPrompt.Visible := AValue;
end;

procedure TTopazXConsoleTerminal.Resize(AWidth, AHeight: Integer);
begin
  inherited Resize(AWidth, AHeight);

  LayoutControls;
end;

  procedure TTopazXSettingsWindow.Close;
begin
  inherited Close;

  Application.RestoreTUISettingsFocus;
end;

{ TTopazXCloseConfirmWindow }

procedure TTopazXCloseConfirmWindow.Close;
begin
  inherited Close;

  if Application.TUI.ConfirmWindow = Self then begin
    Application.TUI.ConfirmWindow := nil;
    Application.TUI.ClosingEditor := nil;
    Application.TUI.ClosingTabIndex := -1;
  end;
end;

function ActiveTUIEditor: TTUISourceCodeEditor;
var
  Editor: TTUIMultiScriptEditor;
begin
  Result := nil;
  if not Assigned(Application.TUI.SourceWnd) or
    (Length(Application.TUI.SourceWnd.Children) = 0) or
    not (Application.TUI.SourceWnd.Children[0] is TTUIMultiScriptEditor) then
      exit;

  Editor := TTUIMultiScriptEditor(Application.TUI.SourceWnd.Children[0]);
  Result := Editor.ActiveEditor;
end;

procedure ShowTUIFileDialog(AEditor: TTUIMemo; ASaveDialog: Boolean);
var
  Dialog: TTUIFileDialog;
begin
  Dialog := TTUIFileDialog.Create(Application.TUI.Terminal, AEditor, ASaveDialog);
  Dialog.ShowBorderButtons := Application.TUI.ShowBorderButtons;
  Dialog.Modal := True;
  Application.TUI.Terminal.Screen.Windows.Add(Dialog);
end;

function ActionFileNewModule(AObject: TObject): Boolean;
var
  Editor: TTUIMultiScriptEditor;
begin
  Result := Assigned(Application.TUI.SourceWnd);
  if not Result then
    exit;

  Editor := TTUIMultiScriptEditor(Application.TUI.SourceWnd.Children[0]);
  Editor.AddScript(TTUIStrings.Commands.Untitled);
  Editor.ActiveEditor.ShowLineNumbers := Application.TUI.ShowLineNumbers;
  Editor.ActiveEditor.ShowSyntaxHighlighting :=
    Application.TUI.ShowSyntaxHighlighting;
  Editor.ActiveEditor.ShowStatusBar := Application.TUI.ShowStatusBar;
  Editor.ActiveEditor.OnContextMenu := @Application.ShowEditorPopupMenu;
  Editor.ActiveEditor.Focused := True;
end;

function ActionFileOpen(AObject: TObject): Boolean;
var
  Editor: TTUISourceCodeEditor;
begin
  Editor := Application.EnsureActiveTUIEditor;
  Result := Assigned(Editor);
  if Result then
    ShowTUIFileDialog(Editor, False);
end;

function ActionFileSave(AObject: TObject): Boolean;
var
  Editor: TTUISourceCodeEditor;
begin
  Editor := ActiveTUIEditor;
  Result := Assigned(Editor);
  if not Result then
    exit;

  if Editor.FileName = '' then begin
    ShowTUIFileDialog(Editor, True);
    exit;
  end;

  try
    Editor.SaveToFile(Editor.FileName);
  except
    on E: Exception do
      Application.AddTUIMessage(E.Message, tmkError);
  end;
end;

function ActionFileSaveAs(AObject: TObject): Boolean;
var
  Editor: TTUISourceCodeEditor;
begin
  Editor := ActiveTUIEditor;
  Result := Assigned(Editor);
  if Result then
    ShowTUIFileDialog(Editor, True);
end;

function ActionFileSaveAll(AObject: TObject): Boolean;
var
  Editor: TTUIMultiScriptEditor;
  i: SizeInt;
begin
  Editor := TTUIMultiScriptEditor(Application.TUI.SourceWnd.Children[0]);
  Result := True;

  for i := 0 to Editor.TabCount - 1 do begin
    if not Editor.Scripts[i].Modified then
      continue;
    if Editor.Scripts[i].FileName = '' then begin
      ShowTUIFileDialog(Editor.Scripts[i], True);
      exit;
    end;
    try
      Editor.Scripts[i].SaveToFile(Editor.Scripts[i].FileName);
    except
      on E: Exception do
        Application.AddTUIMessage(Editor.Scripts[i].FileName + ': ' + E.Message,
          tmkError);
    end;
  end;
end;

function ActionFileExit(AObject: TObject): Boolean;
var
  Editor: TTUIMultiScriptEditor;
  LabelControl: TTUILabel;
  ExitButton, CancelButton: TTUIButton;
  MessageText: UnicodeString;
  i: SizeInt;
begin
  Result := False;
  Editor := TTUIMultiScriptEditor(Application.TUI.SourceWnd.Children[0]);
  for i := 0 to Editor.TabCount - 1 do
    if Editor.Scripts[i].Modified then begin
      if Assigned(Application.TUI.ConfirmWindow) then
        exit(True);
      if Editor.Scripts[i].FileName = '' then
        MessageText := UnicodeFormat(TTUIStrings.Confirmations.UnnamedTabExit,
          [Editor.Tabs[i]])
      else
        MessageText := UnicodeFormat(TTUIStrings.Confirmations.UnsavedTabExit,
          [Editor.Tabs[i]]);

      Application.TUI.ClosingEditor := nil;
      Application.TUI.ClosingTabIndex := -1;
      Application.TUI.ConfirmWindow := TTopazXCloseConfirmWindow.Create(
        Application.TUI.Terminal, TTUIStrings.Confirmations.ExitTitle);
      Application.TUI.ConfirmWindow.Bounds := TRect.Create(0, 0, 65, 10);
      Application.TUI.ConfirmWindow.Centered := True;
      Application.TUI.ConfirmWindow.Modal := True;
      Application.TUI.ConfirmWindow.ShowBorderButtons := False;
      with Application.TUI.ConfirmWindow do begin
        MinWidth := 58;
        MinHeight := 10;
        LabelControl := TTUILabel.Create(Application.TUI.Terminal,
          MessageText);
        LabelControl.Bounds := TRect.Create(2, 2, 62, 4);
        LabelControl.Alignment := staCenter;
        AddControl(LabelControl);

        ExitButton := TTUIButton.Create(Application.TUI.Terminal,
          TTUIStrings.Confirmations.ExitWithoutSaving);
        ExitButton.Bounds := TRect.Create(2, 6, 34, 8);
        ExitButton.OnClick := @TUIActions.ConfirmExit;
        AddControl(ExitButton);

        CancelButton := TTUIButton.Create(Application.TUI.Terminal,
          TTUIStrings.Settings.Cancel);
        CancelButton.Bounds := TRect.Create(39, 6, 62, 8);
        CancelButton.OnClick := @TUIActions.CancelExit;
        AddControl(CancelButton);
      end;
      Application.TUI.Terminal.Screen.Windows.Add(
        Application.TUI.ConfirmWindow);
      exit(True);
    end;

  Result := True;
  Application.TUI.Terminal.Stop;
end;

function TUIActionFromObject(AObject: TObject): TTUIAction;
begin
  if AObject is TTUIAction then
    Result := TTUIAction(AObject)
  else if AObject is TTUIMenuItem then
    Result := TTUIMenuItem(AObject).Action
  else
    Result := nil;
end;

function ActionEdit(AObject: TObject): Boolean;
var
  Action: TTUIAction;
  Control: TTUIControl;
begin
  Result := False;
  Action := TUIActionFromObject(AObject);
  if not Assigned(Action) then
    exit;

  Control := Application.TUI.Terminal.FocusedControl;
  if not Assigned(Control) then
    exit;

  if Control is TTUIMemo then begin
    if Action.Name = 'Edit.Copy' then
      TTUIMemo(Control).CopySelection
    else if Action.Name = 'Edit.Cut' then
      TTUIMemo(Control).CutSelection
    else if Action.Name = 'Edit.Paste' then
      TTUIMemo(Control).PasteText(Application.TUI.Terminal.Clipboard)
    else if Action.Name = 'Edit.Delete' then
      TTUIMemo(Control).DeleteSelectedText
    else if Action.Name = 'Edit.SelectAll' then
      TTUIMemo(Control).SelectAll
    else if (Action.Name = 'Edit.Indent') and
      (Control is TTUISourceCodeEditor) then
      TTUISourceCodeEditor(Control).IndentSelection
    else if (Action.Name = 'Edit.Outdent') and
      (Control is TTUISourceCodeEditor) then
      TTUISourceCodeEditor(Control).OutdentSelection
    else
      exit;
  end else if Control is TTUITextBox then begin
    if Action.Name = 'Edit.Copy' then
      TTUITextBox(Control).CopySelection
    else if Action.Name = 'Edit.Cut' then
      TTUITextBox(Control).CutSelection
    else if Action.Name = 'Edit.Paste' then
      TTUITextBox(Control).PasteText(Application.TUI.Terminal.Clipboard)
    else if Action.Name = 'Edit.Delete' then
      TTUITextBox(Control).DeleteSelectedText
    else if Action.Name = 'Edit.SelectAll' then
      TTUITextBox(Control).SelectAll
    else
      exit;
  end else
    exit;
  Result := True;
end;

function ActionCanEdit(AObject: TObject): Boolean;
var
  Action: TTUIAction;
  Control: TTUIControl;
begin
  Result := False;

  if not (AObject is TTUIAction) then
    exit;

  Action := TTUIAction(AObject);
  Control := Application.TUI.Terminal.FocusedControl;
  if Action.Name = 'Edit.Paste' then begin
    if Control is TTUIMemo then
      Result := TTUIMemo(Control).CanPaste
    else if Control is TTUITextBox then
      Result := TTUITextBox(Control).CanPaste;
    exit;
  end;

  if not Assigned(Control) then
    exit;

  if (Action.Name = 'Edit.Find') or (Action.Name = 'Edit.FindNext') then
    Result := Control is TTUISourceCodeEditor
  else if Action.Name = 'Edit.Replace' then
    Result := Control is TTUISourceCodeEditor
  else if (Action.Name = 'Edit.Indent') or
    (Action.Name = 'Edit.Outdent') then
    Result := Control is TTUISourceCodeEditor
  else if Control is TTUIMemo then begin
    if Action.Name = 'Edit.Copy' then
      Result := TTUIMemo(Control).CanCopy
    else if (Action.Name = 'Edit.Cut') or
      (Action.Name = 'Edit.Delete') then
      Result := TTUIMemo(Control).CanCut
    else if Action.Name = 'Edit.SelectAll' then
      Result := TTUIMemo(Control).CanSelectAll;
  end else if Control is TTUITextBox then begin
    if Action.Name = 'Edit.Copy' then
      Result := TTUITextBox(Control).CanCopy
    else if (Action.Name = 'Edit.Cut') or
      (Action.Name = 'Edit.Delete') then
      Result := TTUITextBox(Control).CanCut
    else if Action.Name = 'Edit.SelectAll' then
      Result := TTUITextBox(Control).CanSelectAll;
  end;
end;

function ActionHasEditor(AObject: TObject): Boolean;
begin
  Result := Assigned(ActiveTUIEditor);
end;

function ActionCanSaveAll(AObject: TObject): Boolean;
var
  Editor: TTUIMultiScriptEditor;
  i: SizeInt;
begin
  Result := False;

  if not Assigned(Application.TUI.SourceWnd) or
    (Length(Application.TUI.SourceWnd.Children) = 0) or
    not (Application.TUI.SourceWnd.Children[0] is TTUIMultiScriptEditor) then
      exit;

  Editor := TTUIMultiScriptEditor(Application.TUI.SourceWnd.Children[0]);
  for i := 0 to Editor.TabCount - 1 do
    if Editor.Scripts[i].Modified then
      exit(True);
end;

function ActionCanStartRun(AObject: TObject): Boolean;
begin
  Result := Application.CanStartTUIRun;
end;

function ActionCanControlRun(AObject: TObject): Boolean;
begin
  Result := Application.CanControlTUIRun;
end;

function ActionCodePauseRun(AObject: TObject): Boolean;
begin
  Application.ToggleTUIRunPause;
  Result := True;
end;

function ActionCodeStopRun(AObject: TObject): Boolean;
begin
  Application.StopTUIRun;
  Result := True;
end;

function ActionFindReplace(AObject: TObject): Boolean;
var
  Action: TTUIAction;
  Editor: TTUISourceCodeEditor;
  ReplaceMode: Boolean;
  Dialog: TTopazXFindReplaceWindow;
begin
  Action := TUIActionFromObject(AObject);
  Editor := ActiveTUIEditor;
  Result := Assigned(Editor) and Assigned(Action);

  if not Result then
    exit;

  ReplaceMode := Action.Name = 'Edit.Replace';
  Dialog := TTopazXFindReplaceWindow.Create(Application.TUI.Terminal,
    Editor, ReplaceMode);
  Application.TUI.Terminal.Screen.Windows.Add(Dialog);
end;

function ActionFindNext(AObject: TObject): Boolean;
var
  Editor: TTUISourceCodeEditor;
begin
  Editor := ActiveTUIEditor;
  Result := Assigned(Editor);
  if not Result then
    exit;
  if Application.TUI.LastSearchText = '' then begin
    Result := ActionFindReplace(
      Application.TUI.Terminal.Actions.FindAction('Edit.Find'));
    exit;
  end;
  Result := Editor.FindNext(Application.TUI.LastSearchText);
end;

function ActionIndent(AObject: TObject): Boolean;
var
  Editor: TTUISourceCodeEditor;
begin
  Editor := ActiveTUIEditor;
  Result := Assigned(Editor);
  if Result then
    Editor.IndentSelection;
end;

function ActionOutdent(AObject: TObject): Boolean;
var
  Editor: TTUISourceCodeEditor;
begin
  Editor := ActiveTUIEditor;
  Result := Assigned(Editor);
  if Result then
    Editor.OutdentSelection;
end;

{ TTopazXFindReplaceWindow }

constructor TTopazXFindReplaceWindow.Create(ATerminal: TTUITerminal;
  AEditor: TTUISourceCodeEditor; AReplaceMode: Boolean);
var
  FindLabel, ReplaceLabel: TTUILabel;
  FindNextButton, ReplaceNextButton, ReplaceAllButton, CloseButton: TTUIButton;
  Buttons: array[0..3] of TTUIButton;
  ButtonWidths: array[0..3] of Integer;
  ButtonCount, TotalButtonWidth, ButtonLeft, i: Integer;

  function CaptionDisplayWidth(const ACaption: UnicodeString): Integer;
  var
    CaptionIndex: SizeInt;
  begin
    Result := 0;
    CaptionIndex := 1;
    while CaptionIndex <= Length(ACaption) do begin
      if ACaption[CaptionIndex] = '&' then begin
        if (CaptionIndex < Length(ACaption)) and
          (ACaption[CaptionIndex + 1] = '&') then begin
          Inc(Result);
          Inc(CaptionIndex);
        end;
      end else
        Inc(Result);
      Inc(CaptionIndex);
    end;
  end;

begin
  if AReplaceMode then
    inherited Create(ATerminal, TTUIStrings.Edit.Replace)
  else
    inherited Create(ATerminal, TTUIStrings.Edit.Find);

  FEditor := AEditor;
  FReplaceMode := AReplaceMode;
  Bounds := TRect.Create(0, 0, 70, 12);
  Centered := True;
  Modal := True;
  ShowBorderButtons := Application.TUI.ShowBorderButtons;
  ShowMinimizeButton := False;
  ShowMaximizeButton := False;
  MinWidth := 58;

  FindLabel := TTUILabel.Create(ATerminal, TTUIStrings.Edit.SearchFor);
  FindLabel.Bounds := TRect.Create(2, 2, 16, 3);
  AddControl(FindLabel);
  FFindText := TTUITextBox.Create(ATerminal,
    Application.TUI.LastSearchText);
  FFindText.Bounds := TRect.Create(17, 1, 66, 3);
  AddControl(FFindText);

  ReplaceLabel := TTUILabel.Create(ATerminal, TTUIStrings.Edit.ReplaceWith);
  ReplaceLabel.Bounds := TRect.Create(2, 5, 16, 6);
  ReplaceLabel.Visible := FReplaceMode;
  AddControl(ReplaceLabel);
  FReplaceText := TTUITextBox.Create(ATerminal);
  FReplaceText.Bounds := TRect.Create(17, 4, 66, 6);
  FReplaceText.Visible := FReplaceMode;
  AddControl(FReplaceText);

  FStatusLabel := TTUILabel.Create(ATerminal, '');
  FStatusLabel.Bounds := TRect.Create(2, 7, 67, 7);
  AddControl(FStatusLabel);

  FindNextButton := TTUIButton.Create(ATerminal,
    TTUIStrings.Edit.FindNext);
  FindNextButton.OnClick := @FindNext;
  AddControl(FindNextButton);
  ReplaceNextButton := TTUIButton.Create(ATerminal,
    TTUIStrings.Edit.ReplaceNext);
  ReplaceNextButton.OnClick := @ReplaceNext;
  ReplaceNextButton.Visible := FReplaceMode;
  AddControl(ReplaceNextButton);
  ReplaceAllButton := TTUIButton.Create(ATerminal,
    TTUIStrings.Edit.ReplaceAll);
  ReplaceAllButton.OnClick := @ReplaceAll;
  ReplaceAllButton.Visible := FReplaceMode;
  AddControl(ReplaceAllButton);
  CloseButton := TTUIButton.Create(ATerminal, TTUIStrings.Settings.Cancel);
  CloseButton.OnClick := @CloseDialog;
  AddControl(CloseButton);

  Buttons[0] := FindNextButton;
  Buttons[1] := ReplaceNextButton;
  Buttons[2] := ReplaceAllButton;
  Buttons[3] := CloseButton;
  ButtonCount := 0;
  TotalButtonWidth := 0;
  for i := 0 to High(Buttons) do
    if Buttons[i].Visible then begin
      ButtonWidths[ButtonCount] :=
        CaptionDisplayWidth(Buttons[i].Caption) + 3;
      Inc(TotalButtonWidth, ButtonWidths[ButtonCount]);
      Buttons[ButtonCount] := Buttons[i];
      Inc(ButtonCount);
    end;
  if ButtonCount > 1 then
    Inc(TotalButtonWidth, ButtonCount - 1);
  ButtonLeft := Max(1, (Bounds.Width - TotalButtonWidth) div 2);
  for i := 0 to ButtonCount - 1 do begin
    Buttons[i].Bounds := TRect.Create(ButtonLeft, 8,
      ButtonLeft + ButtonWidths[i], 11);
    Inc(ButtonLeft, ButtonWidths[i] + 1);
  end;
  FFindText.Focused := True;
end;

procedure TTopazXFindReplaceWindow.Close;
begin
  inherited Close;

  if Assigned(FEditor) then
    FEditor.Focused := True;
end;

procedure TTopazXFindReplaceWindow.FindNext(Sender: TObject);
begin
  Application.TUI.LastSearchText := FFindText.Text;
  if (FFindText.Text <> '') and FEditor.FindNext(FFindText.Text) then
    FStatusLabel.Caption := TTUIStrings.Edit.FindMatchFound
  else
    FStatusLabel.Caption := TTUIStrings.Edit.FindMatchNotFound;
end;

procedure TTopazXFindReplaceWindow.ReplaceNext(Sender: TObject);
begin
  Application.TUI.LastSearchText := FFindText.Text;
  if FFindText.Text = '' then
    exit;
  if not SameText(FEditor.SelectedText, FFindText.Text) then
    if not FEditor.FindNext(FFindText.Text) then
      exit;
  if FReplaceText.Text = '' then
    FEditor.DeleteSelectedText
  else
    FEditor.PasteText(FReplaceText.Text);
  FEditor.FindNext(FFindText.Text);
end;

procedure TTopazXFindReplaceWindow.ReplaceAll(Sender: TObject);
begin
  Application.TUI.LastSearchText := FFindText.Text;
  FEditor.ReplaceAll(FFindText.Text, FReplaceText.Text);
end;

procedure TTopazXFindReplaceWindow.CloseDialog(Sender: TObject);
begin
  Close;
end;

function ActionCodeRun(AObject: TObject): Boolean;
var
  Editor: TTUISourceCodeEditor;
  SourceName: TTopazSourceString;
begin
  Editor := ActiveTUIEditor;
  Result := Assigned(Editor);
  if not Result then
    Exit;

  Application.TUI.MessagesMemo.Text := '';
  SourceName := Editor.FileName;
  if SourceName = '' then
    SourceName := TOPAZ_CONSOLE_IO_NAME;

  Application.StartTUIRun(SourceName, Editor.Text, False, False);
end;

function ActionCodeDebug(AObject: TObject): Boolean;
var
  Editor: TTUISourceCodeEditor;
  SourceName: TTopazSourceString;
begin
  Editor := ActiveTUIEditor;
  Result := Assigned(Editor);
  if not Result then
    Exit;

  SourceName := Editor.FileName;
  if SourceName = '' then
    SourceName := TOPAZ_CONSOLE_IO_NAME;
  Application.StartTUIRun(SourceName, Editor.Text, True, False);
end;

function ActionCodeRunToCursor(AObject: TObject): Boolean;
var
  Editor: TTUISourceCodeEditor;
  SourceName: TTopazSourceString;
begin
  Editor := ActiveTUIEditor;
  Result := Assigned(Editor);
  if not Result then
    Exit;

  SourceName := Editor.FileName;
  if SourceName = '' then
    SourceName := TOPAZ_CONSOLE_IO_NAME;
  Application.StartTUIRun(SourceName, Editor.Text, True, True,
    Editor.CaretLine);
end;

function ActionViewMessages(AObject: TObject): Boolean;
begin
  Result := True;
  Application.TUI.MessagesWnd.Visible := not Application.TUI.MessagesWnd.Visible;
end;

function ActionWindowCascade(AObject: TObject): Boolean;
begin
  Result := True;
  Application.TUI.Terminal.Screen.Windows.Cascade;
end;

function ActionWindowMinimize(AObject: TObject): Boolean;
var
  Window: TTUIWindow;
begin
  Window := Application.TUI.Terminal.Screen.Windows.ActiveWindow;
  Result := Assigned(Window) and not Window.Closed;
  if Result then
    Window.Minimize;
end;

function ActionWindowMaximizeRestore(AObject: TObject): Boolean;
var
  Window: TTUIWindow;
begin
  Window := Application.TUI.Terminal.Screen.Windows.ActiveWindow;
  Result := Assigned(Window) and not Window.Closed;
  if not Result then
    exit;
  Window.Maximized := not Window.Maximized;
end;

function CycleTUIWindow(ADirection: SizeInt): Boolean;
var
  Windows: TTUIWindows;
  ActiveWindow, Candidate: TTUIWindow;
  ActiveIndex, i, Index: SizeInt;
begin
  Windows := Application.TUI.Terminal.Screen.Windows.Windows;
  ActiveWindow := Application.TUI.Terminal.Screen.Windows.ActiveWindow;
  Result := Length(Windows) > 1;
  if not Result then
    exit;

  ActiveIndex := -1;
  for i := 0 to High(Windows) do
    if Windows[i] = ActiveWindow then begin
      ActiveIndex := i;
      break;
    end;
  if ActiveIndex < 0 then
    ActiveIndex := High(Windows);

  Result := False;
  for i := 1 to Length(Windows) - 1 do begin
    Index := (ActiveIndex + ADirection * i + Length(Windows) * 2) mod
      Length(Windows);
    Candidate := Windows[Index];
    if Candidate.Closed or not Candidate.Visible or Candidate.Minimized or
      Candidate.Modal then
      continue;
    Application.TUI.Terminal.Screen.Windows.Activate(Candidate);
    exit(True);
  end;
end;

function ActionWindowNext(AObject: TObject): Boolean;
begin
  Result := CycleTUIWindow(1);
end;

function ActionWindowPrevious(AObject: TObject): Boolean;
begin
  Result := CycleTUIWindow(-1);
end;

function ActionWindowRestoreMinimized(AObject: TObject): Boolean;
begin
  Result := Application.TUI.Terminal.Screen.Windows.HasMinimizedWindows;
  if Result then
    Application.TUI.Terminal.Screen.Windows.ShowMinimizedWindowsPopup;
end;

function ActionHelpAbout(AObject: TObject): Boolean;
var
  AboutWindow: TTUIWindow;
  AboutLabel, BuildLabel, TargetLabel, CopyrightLabel: TTUILabel;
begin
  Result := True;
  AboutWindow := TTUIWindow.Create(Application.TUI.Terminal, 'Topaz');
  AboutWindow.ShowBorderButtons := True;
  AboutWindow.ShowMinimizeButton := False;
  AboutWindow.ShowMaximizeButton := False;
  AboutWindow.Bounds := TRect.Create(0, 0, 55, 9);
  AboutWindow.Centered := True;
  AboutWindow.Modal := True;
  AboutWindow.MinWidth := 55;
  AboutWindow.MinHeight := 9;

  AboutLabel := TTUILabel.Create(Application.TUI.Terminal,
    UnicodeFormat('Topaz %d.%d', [TOPAZ_MAJOR, TOPAZ_MINOR]));
  AboutLabel.Bounds := TRect.Create(2, 1, 52, 2);
  AboutLabel.Alignment := staCenter;
  AboutWindow.AddControl(AboutLabel);

  BuildLabel := TTUILabel.Create(Application.TUI.Terminal,
    UnicodeFormat('Build: %s %s', [TOPAZ_BUILD_DATE, TOPAZ_BUILD_TIME]));
  BuildLabel.Bounds := TRect.Create(2, 3, 52, 4);
  BuildLabel.Alignment := staCenter;
  AboutWindow.AddControl(BuildLabel);

  TargetLabel := TTUILabel.Create(Application.TUI.Terminal,
    UnicodeFormat('Target: %s/%s', [TOPAZ_TARGET_OS, TOPAZ_TARGET_CPU]));
  TargetLabel.Bounds := TRect.Create(2, 4, 52, 5);
  TargetLabel.Alignment := staCenter;
  AboutWindow.AddControl(TargetLabel);

  CopyrightLabel := TTUILabel.Create(Application.TUI.Terminal,
    'Copyright (c) Marcin Stefanowicz et al.');
  CopyrightLabel.Bounds := TRect.Create(2, 6, 52, 7);
  CopyrightLabel.Alignment := staCenter;
  AboutWindow.AddControl(CopyrightLabel);

  Application.TUI.Terminal.Screen.Windows.Add(AboutWindow);
end;

{ TTopazXSettingsWindow }

function TTopazXSettingsWindow.ProcessEvent(var AEvent: TTUIEvent): Boolean;
begin
  if (AEvent.Kind = teKeyPressed) and (AEvent.Key = #27) then begin
    Close;
    exit(True);
  end;

  Result := inherited ProcessEvent(AEvent);
end;

function ActionFileSettings(AObject: TObject): Boolean;
var
  SettingsTabs: TTUITabControl;
  LanguageList, ThemeList: TTUIListView;
  ApplyButton, CancelButton: TTUIButton;
  EditorPage, AppearancePage, BehaviorPage: TTUIContainer;
  EditorLineNumbers, EditorSyntaxHighlighting, EditorStatusBar, BorderButtons,
    KeyboardMenu, ConfirmModifiedClose,
    AutoSaveEnabled: TTUICheckBox;
  AutoSaveOverwrite, AutoSaveRecovery: TTUIRadioButton;
  ThemeKind: TTUIThemeKind;
begin
  Result := True;
  Application.TUI.SettingsPreviousFocus :=
    Application.TUI.Terminal.FocusedControl;
  Application.TUI.SettingsWnd := TTopazXSettingsWindow.Create(Application.TUI.Terminal,
    TTUIStrings.&File.Settings);
  Application.TUI.SettingsWnd.ShowBorderButtons :=
    Application.TUI.ShowBorderButtons;
  Application.TUI.SettingsWnd.ShowMinimizeButton := False;
  Application.TUI.SettingsWnd.Bounds := TRect.Create(0, 0, 63, 22);
  Application.TUI.SettingsWnd.Centered := True;
  Application.TUI.SettingsWnd.Modal := True;
  Application.TUI.SettingsWnd.Resizable := True;
  Application.TUI.SettingsWnd.MinWidth := 54;
  Application.TUI.SettingsWnd.MinHeight := 20;

  SettingsTabs := TTUITabControl.Create(Application.TUI.Terminal);
  SettingsTabs.Bounds := TRect.Create(1, 0, 60, 17);
  SettingsTabs.Anchors := [tlaAnchorLeft, tlaAnchorTop, tlaAnchorRight,
    tlaAnchorBottom];
  LanguageList := TTUIListView.Create(Application.TUI.Terminal);
  LanguageList.AddItem(TTUIStrings.Settings.English);
  LanguageList.AddItem(TTUIStrings.Settings.Polish);
  LanguageList.AddItem(TTUIStrings.Settings.SystemLanguage);
  if UnicodeSameText(Copy(Application.Language, 1, 2), 'en') then
    LanguageList.SelectedIndex := 0
  else if UnicodeSameText(Copy(Application.Language, 1, 2), 'pl') then
    LanguageList.SelectedIndex := 1
  else
    LanguageList.SelectedIndex := 2;
  Application.TUI.SettingsLanguage := LanguageList;
  SettingsTabs.AddTab(TTUIStrings.Settings.LanguageTab, LanguageList);

  ThemeList := TTUIListView.Create(Application.TUI.Terminal);
  for ThemeKind := Low(TTUIThemeKind) to High(TTUIThemeKind) do
    ThemeList.AddItem(TUIThemeName(ThemeKind));
  ThemeList.SelectedIndex := Ord(Application.TUI.ThemeKind);
  Application.TUI.SettingsTheme := ThemeList;
  SettingsTabs.AddTab(TTUIStrings.Settings.ThemesTab, ThemeList);

  EditorPage := TTUIContainer.Create(Application.TUI.Terminal);
  EditorLineNumbers := TTUICheckBox.Create(Application.TUI.Terminal,
    TTUIStrings.Settings.ShowLineNumbers);
  EditorLineNumbers.Bounds := TRect.Create(3, 4, 43, 5);
  EditorLineNumbers.Checked := Application.TUI.ShowLineNumbers;
  EditorPage.AddControl(EditorLineNumbers);
  Application.TUI.SettingsShowLineNumbers := EditorLineNumbers;
  EditorSyntaxHighlighting := TTUICheckBox.Create(Application.TUI.Terminal,
    TTUIStrings.Settings.SyntaxHighlighting);
  EditorSyntaxHighlighting.Bounds := TRect.Create(3, 6, 48, 7);
  EditorSyntaxHighlighting.Checked :=
    Application.TUI.ShowSyntaxHighlighting;
  EditorPage.AddControl(EditorSyntaxHighlighting);
  Application.TUI.SettingsShowSyntaxHighlighting :=
    EditorSyntaxHighlighting;
  EditorStatusBar := TTUICheckBox.Create(Application.TUI.Terminal,
    TTUIStrings.Settings.ShowStatusBar);
  EditorStatusBar.Bounds := TRect.Create(3, 8, 48, 9);
  EditorStatusBar.Checked := Application.TUI.ShowStatusBar;
  EditorPage.AddControl(EditorStatusBar);
  Application.TUI.SettingsShowStatusBar := EditorStatusBar;
  SettingsTabs.AddTab(TTUIStrings.Settings.EditorTab, EditorPage);

  AppearancePage := TTUIContainer.Create(Application.TUI.Terminal);
  BorderButtons := TTUICheckBox.Create(Application.TUI.Terminal,
    TTUIStrings.Settings.ShowWindowBorderButtons);
  BorderButtons.Bounds := TRect.Create(3, 4, 48, 5);
  BorderButtons.Checked := Application.TUI.ShowBorderButtons;
  AppearancePage.AddControl(BorderButtons);
  KeyboardMenu := TTUICheckBox.Create(Application.TUI.Terminal,
    TTUIStrings.Settings.EnableKeyboardMenu);
  KeyboardMenu.Bounds := TRect.Create(3, 6, 48, 7);
  KeyboardMenu.Checked := Application.TUI.KeyboardMenuEnabled;
  AppearancePage.AddControl(KeyboardMenu);
  Application.TUI.SettingsShowBorderButtons := BorderButtons;
  Application.TUI.SettingsKeyboardMenu := KeyboardMenu;
  SettingsTabs.AddTab(TTUIStrings.Settings.AppearanceTab, AppearancePage);

  BehaviorPage := TTUIContainer.Create(Application.TUI.Terminal);
  ConfirmModifiedClose := TTUICheckBox.Create(Application.TUI.Terminal,
    TTUIStrings.Settings.ConfirmModifiedTabClose);
  ConfirmModifiedClose.Bounds := TRect.Create(3, 4, 48, 5);
  ConfirmModifiedClose.Checked := Application.TUI.ConfirmModifiedClose;
  BehaviorPage.AddControl(ConfirmModifiedClose);
  Application.TUI.SettingsConfirmModifiedClose := ConfirmModifiedClose;
  AutoSaveEnabled := TTUICheckBox.Create(Application.TUI.Terminal,
    TTUIStrings.Settings.EnableAutoSave);
  AutoSaveEnabled.Bounds := TRect.Create(3, 6, 52, 7);
  AutoSaveEnabled.Checked := Application.TUI.AutoSaveEnabled;
  BehaviorPage.AddControl(AutoSaveEnabled);
  Application.TUI.SettingsAutoSaveEnabled := AutoSaveEnabled;
  AutoSaveOverwrite := TTUIRadioButton.Create(Application.TUI.Terminal,
    TTUIStrings.Settings.AutoSaveOverwrite, 1);
  AutoSaveOverwrite.Bounds := TRect.Create(5, 8, 48, 9);
  AutoSaveOverwrite.Checked :=
    Application.TUI.AutoSaveMode = tasmOverwriteSource;
  BehaviorPage.AddControl(AutoSaveOverwrite);
  AutoSaveRecovery := TTUIRadioButton.Create(Application.TUI.Terminal,
    TTUIStrings.Settings.AutoSaveRecovery, 1);
  AutoSaveRecovery.Bounds := TRect.Create(5, 10, 48, 11);
  AutoSaveRecovery.Checked :=
    Application.TUI.AutoSaveMode = tasmRecoveryCopy;
  BehaviorPage.AddControl(AutoSaveRecovery);
  Application.TUI.SettingsAutoSaveOverwrite := AutoSaveOverwrite;
  Application.TUI.SettingsAutoSaveRecovery := AutoSaveRecovery;
  SettingsTabs.AddTab(TTUIStrings.Settings.BehaviorTab, BehaviorPage);

  Application.TUI.SettingsWnd.AddControl(SettingsTabs);

  ApplyButton := TTUIButton.Create(Application.TUI.Terminal,
    TTUIStrings.Settings.Apply);
  ApplyButton.Bounds := TRect.Create(38, 18, 49, 20);
  ApplyButton.Anchors := [tlaAnchorRight, tlaAnchorBottom];
  ApplyButton.OnClick := @TUIActions.ApplySettings;
  Application.TUI.SettingsWnd.AddControl(ApplyButton);

  CancelButton := TTUIButton.Create(Application.TUI.Terminal,
    TTUIStrings.Settings.Cancel);
  CancelButton.Bounds := TRect.Create(51, 18, 60, 20);
  CancelButton.Anchors := [tlaAnchorRight, tlaAnchorBottom];
  CancelButton.OnClick := @TUIActions.CancelSettings;
  Application.TUI.SettingsWnd.AddControl(CancelButton);

  LanguageList.Focused := True;
  Application.TUI.Terminal.Screen.Windows.Add(Application.TUI.SettingsWnd);
end;

{ TTUIActions }

procedure TTUIActions.FileNewModule(AObject: TObject);
begin
  ActionFileNewModule(AObject);
end;

procedure TTUIActions.ClearMessages(Sender: TObject);
begin
  Application.TUI.MessagesMemo.Text := '';
end;

procedure TTUIActions.CopyMessages(Sender: TObject);
begin
  Application.TUI.Terminal.Clipboard := Application.TUI.MessagesMemo.Text;
end;

procedure TTUIActions.TabClose(ASender: TObject; AIndex: SizeInt;
  var ACanClose: Boolean);
var
  Editor: TTUIMultiScriptEditor;
  LabelControl: TTUILabel;
  CloseButton, CancelButton: TTUIButton;
begin
  ACanClose := True;
  if not (ASender is TTUIMultiScriptEditor) then
    exit;

  Editor := TTUIMultiScriptEditor(ASender);
  if (AIndex < 0) or (AIndex >= Editor.TabCount) or
    not Editor.Scripts[AIndex].Modified or
    not Application.TUI.ConfirmModifiedClose then
      exit;

  ACanClose := False;
  if Assigned(Application.TUI.ConfirmWindow) then
    exit;

  Application.TUI.ClosingEditor := Editor;
  Application.TUI.ClosingTabIndex := AIndex;
  Application.TUI.ConfirmWindow := TTopazXCloseConfirmWindow.Create(
    Application.TUI.Terminal, TTUIStrings.Confirmations.CloseTab);
  Application.TUI.ConfirmWindow.Bounds := TRect.Create(0, 0, 53, 9);
  Application.TUI.ConfirmWindow.Centered := True;
  Application.TUI.ConfirmWindow.Modal := True;
  Application.TUI.ConfirmWindow.ShowBorderButtons := False;

  with Application.TUI.ConfirmWindow do begin
    MinWidth := 44;
    MinHeight := 8;
    LabelControl := TTUILabel.Create(Application.TUI.Terminal,
      TTUIStrings.Confirmations.UnsavedTab);
    LabelControl.Bounds := TRect.Create(2, 2, 50, 3);
    LabelControl.Alignment := staCenter;
    AddControl(LabelControl);

    CloseButton := TTUIButton.Create(Application.TUI.Terminal,
      TTUIStrings.Confirmations.CloseWithoutSaving);
    CloseButton.Bounds := TRect.Create(3, 5, 29, 7);
    CloseButton.OnClick := @TUIActions.ConfirmCloseTab;
    AddControl(CloseButton);

    CancelButton := TTUIButton.Create(Application.TUI.Terminal,
      TTUIStrings.Settings.Cancel);
    CancelButton.Bounds := TRect.Create(34, 5, 49, 7);
    CancelButton.OnClick := @TUIActions.CancelCloseTab;
    AddControl(CancelButton);
  end;
  Application.TUI.Terminal.Screen.Windows.Add(Application.TUI.ConfirmWindow);
end;

procedure TTUIActions.ConfirmCloseTab(Sender: TObject);
var
  Editor: TTUIMultiScriptEditor;
  TabIndex: SizeInt;
begin
  Editor := Application.TUI.ClosingEditor;
  TabIndex := Application.TUI.ClosingTabIndex;
  if Assigned(Application.TUI.ConfirmWindow) then
    Application.TUI.ConfirmWindow.Close;
  if not Assigned(Editor) or (TabIndex < 0) or
    (TabIndex >= Editor.TabCount) then
    exit;

  Editor.RemoveScript(TabIndex);
  if Assigned(Editor.ActiveEditor) then
    Editor.ActiveEditor.Focused := True;
end;

procedure TTUIActions.CancelCloseTab(Sender: TObject);
begin
  if Assigned(Application.TUI.ConfirmWindow) then
    Application.TUI.ConfirmWindow.Close;
end;

procedure TTUIActions.ConfirmExit(Sender: TObject);
begin
  if Assigned(Application.TUI.ConfirmWindow) then
    Application.TUI.ConfirmWindow.Close;
  Application.TUI.Terminal.Stop;
end;

procedure TTUIActions.CancelExit(Sender: TObject);
begin
  if Assigned(Application.TUI.ConfirmWindow) then
    Application.TUI.ConfirmWindow.Close;
end;

procedure TTUIActions.ApplySettings(Sender: TObject);
begin
  Application.ApplyTUISettings;
end;

procedure TTUIActions.CancelSettings(Sender: TObject);
begin
  if Assigned(Application.TUI.SettingsWnd) then
    Application.CloseTUISettings;
end;
