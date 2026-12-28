{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Fast Interpreter Main Program
}

program topazx;

{$mode objfpc}{$H+}{$Q-}{$R-}
{$codepage utf8}
{$macro on}
{$warn 4105 off : Implicit string type conversion with potential data loss from "$1" to "$2"}

uses
  {$ifdef Unix}
  cthreads, initc,
  {$endif}
  {$ifdef Darwin}
  MacOSAll, CocoaAll,
  {$endif}
  {$ifdef Windows}
  Windows,
  {$ifdef TOPAZ_SAMPLE}Topaz.Sampler,{$endif}
  {$endif}
  Classes, SysUtils, CustApp, Math, SyncObjs, IniFiles,
  Topaz.SourceUtils, Topaz.ErrorCodes, Topaz.NativesAPI, Topaz.TUI, Topaz.UI,
  Topaz.ByteCode.Interpreter, Topaz.ByteCode.Types, Topaz.ErrorMessages, Topaz.Translations,
  Topaz.Standalone;

{$R *.res}

type

  TTUIMessageKind = (tmkInformation, tmkSuccess, tmkWarning, tmkError);
  TTUIAutoSaveMode = (tasmOverwriteSource, tasmRecoveryCopy);

  TTUIAutoSaveState = record
    Editor: TTUISourceCodeEditor;
    LastText, LastSavedText: UnicodeString;
    LastChangeTick: QWord;
  end;

  TTUIAutoSaveStates = array of TTUIAutoSaveState;
  TTopazXConsoleTerminal = class;
  TTopazXDebugWindow = class;

  TTUIState = record
    Enabled: Boolean;
    Terminal: TTUITerminal;
    ThemeKind: TTUIThemeKind;
    ShowLineNumbers: Boolean;
    ShowSyntaxHighlighting: Boolean;
    ShowStatusBar: Boolean;
    AutoSaveEnabled: Boolean;
    AutoSaveMode: TTUIAutoSaveMode;
    AutoSaveStates: TTUIAutoSaveStates;
    ShowBorderButtons: Boolean;
    KeyboardMenuEnabled: Boolean;
    ConfirmModifiedClose: Boolean;
    SourceWnd, MessagesWnd: TTUIWindow;
    MessagesMemo: TTUIMemo;
    EditorPopupMenu: TTUIMenu;
    LastSearchText: UnicodeString;
    MessagesClearButton, MessagesCopyButton: TTUIButton;
    RunWnd: TTUIWindow;
    RunTerminal: TTopazXConsoleTerminal;
    RunMemo: TTUIMemo;
    RunInput: TTUITextBox;
    DebugWnd: TTopazXDebugWindow;
    SettingsWnd: TTUIWindow;
    SettingsLanguage, SettingsTheme: TTUIListView;
    SettingsShowLineNumbers, SettingsShowSyntaxHighlighting,
      SettingsShowStatusBar, SettingsShowBorderButtons: TTUICheckBox;
    SettingsKeyboardMenu, SettingsConfirmModifiedClose: TTUICheckBox;
    SettingsAutoSaveEnabled: TTUICheckBox;
    SettingsAutoSaveOverwrite, SettingsAutoSaveRecovery: TTUIRadioButton;
    SettingsPreviousFocus: TTUIControl;
    ConfirmWindow: TTUIWindow;
    ClosingEditor: TTUIMultiScriptEditor;
    ClosingTabIndex: SizeInt;
  end;

  TTopazXApplication = class;

  TTopazXRunThread = class(TThread)
  private
    FApplication: TTopazXApplication;
    FSource: UnicodeString;
    FSourceName: UnicodeString;
    FDebug: Boolean;
  protected
    procedure Execute; override;
  public
    constructor Create(AApplication: TTopazXApplication;
      const ASource, ASourceName: UnicodeString; ADebug: Boolean);
  end;

  { TTopazXApplication }

  TTopazXApplication = class(TCustomApplication)
  protected
    VM: TTopazXVirtualMachine;
    UserCode, UserInput: TTopazSourceString;
    Interactive: Boolean;
    TUI: TTUIState;
    Language: UnicodeString;
    DisasmFile: TTopazSourceString;
    FRunThread: TTopazXRunThread;
    FRunControlVM: TTopazXVirtualMachine;
    FRunInputReady: TEvent;
    FDebugCommandReady: TEvent;
    FRunLock: TRTLCriticalSection;
    FSettingsFileName: String;
    FRunActive, FRunFinished, FRunWaitingForInput, FRunCancelled,
      FRunPaused, FRunSuccess: Boolean;
    FDebugPaused, FDebugStepRequested, FDebugSnapshotPending: Boolean;
    FDebugBreakpointInserted: Boolean;
    FDebugTargetLine, FDebugInstructionLine: SizeInt;
    FRunOutput, FRunErrorOutput, FRunInputValue, FRunError: UnicodeString;
    FDebugByteCodeSnapshot, FDebugVariablesSnapshot,
      FDebugCallStackSnapshot, FDebugRuntimeSnapshot: UnicodeString;

    procedure DoRun; override;
    procedure SetupTUI;
    procedure LoadTUIStartupInputs;
    procedure AddTUIMessage(const AMessage: UnicodeString;
      AKind: TTUIMessageKind = tmkInformation);
    procedure ProcessTUIIdle(Sender: TObject);
    procedure ShowEditorPopupMenu(Sender: TObject;
      const APosition: TPoint);
    function CanStartTUIRun: Boolean;
    function EnsureActiveTUIEditor: TTUISourceCodeEditor;
    procedure ApplyTUISettings;
    procedure LoadTUISettings;
    procedure SaveTUISettings;
    procedure CloseTUISettings;
    procedure RestoreTUISettingsFocus;
    procedure StartTUIRun(const ASourceName, ASource: UnicodeString;
      ADebug, ARunToCursor: Boolean; ATargetLine: SizeInt = -1);
    procedure ExecuteTUIRun(const ASource, ASourceName: UnicodeString;
      ADebug: Boolean);
    procedure EmitTUIDebugByteCode(AByteCode: TTopazXRuntimeCode;
      var ARun: Boolean);
    function ReadTUIRunInputChar: UnicodeChar;
    procedure WriteTUIRunOutput(const AText: UnicodeString);
    procedure WriteTUIRunError(const AText: UnicodeString);
    procedure ProcessRunConsole;
    procedure SubmitRunInput(const AValue: UnicodeString);
    procedure PauseTUIRunAtBreakpoint(
      AState: PTopazXVirtualMachineRunState);
    procedure ResumeTUIDebugger(AStep: Boolean);
  public
    constructor Create(TheOwner: TComponent); override;
    destructor Destroy; override;

    procedure HandleException(Sender: TObject); override;
    procedure ShowException(E: Exception); override;
    function CanControlTUIRun: Boolean;
    procedure ToggleTUIRunPause;
    procedure StopTUIRun;
  end;

var
  Application: TTopazXApplication;
  {$ifdef Windows} OldConsoleEncoding: TSystemCodePage; {$endif}

{$i inc/topazx.actions.inc}

function TTopazXApplication.CanStartTUIRun: Boolean;
begin
  Result := not FRunActive and Assigned(ActiveTUIEditor);
end;

function TTopazXApplication.EnsureActiveTUIEditor: TTUISourceCodeEditor;
var
  Editor: TTUIMultiScriptEditor;
begin
  Result := ActiveTUIEditor;
  if Assigned(Result) then
    exit;
  if not Assigned(TUI.SourceWnd) or
    (Length(TUI.SourceWnd.Children) = 0) or
    not (TUI.SourceWnd.Children[0] is TTUIMultiScriptEditor) then
    exit;

  Editor := TTUIMultiScriptEditor(TUI.SourceWnd.Children[0]);
  Result := Editor.AddScript(TTUIStrings.Commands.Untitled);
  if not Assigned(Result) then
    exit;
  Result.ShowLineNumbers := TUI.ShowLineNumbers;
  Result.ShowSyntaxHighlighting := TUI.ShowSyntaxHighlighting;
  Result.ShowStatusBar := TUI.ShowStatusBar;
  Result.OnContextMenu := @ShowEditorPopupMenu;
  Result.Focused := True;
end;

procedure TTopazXApplication.ShowEditorPopupMenu(Sender: TObject;
  const APosition: TPoint);
begin
  if Assigned(TUI.EditorPopupMenu) then
    TUI.Terminal.Screen.PopupMenusManager.Popup(APosition.X, APosition.Y,
      TUI.EditorPopupMenu.ItemsPointer);
end;

procedure VMWarningEvent(AKind: TTopazWarningCode; AFileName, AMsg: UnicodeString;
  APos: TTopazSourcePosition);
var
  Msg: UnicodeString;
begin
  Msg := UnicodeFormat(TopazWarningName, [Ord(AKind)]) + ': ' + AMsg;

  if APos <> TTopazSourcePosition.Empty then
    Msg := UnicodeFormat(TopazErrorPositionDescription, [AFileName, APos.Line, APos.Column]) + Msg;

  ConsoleErrorLine(Msg, ConsoleRGB(9, 105, 218));
end;

procedure CUIVMWarningEvent(AKind: TTopazWarningCode; AFileName, AMsg: UnicodeString;
  APos: TTopazSourcePosition);
var
  Msg: UnicodeString;
begin
  Msg := UnicodeFormat(TopazWarningName, [Ord(AKind)]) + ': ' + AMsg;

  if APos <> TTopazSourcePosition.Empty then
    Msg := UnicodeFormat(TopazErrorPositionDescription,
      [AFileName, APos.Line, APos.Column]) + Msg;

  if Assigned(Application) then
    Application.AddTUIMessage(Msg, tmkWarning);
end;

procedure VMByteCodeEmittedEvent(AByteCode: TTopazXRuntimeCode; var ARun: Boolean);
var
  SS: TStringList;
  Code: UnicodeString;
begin
  Code := ByteCodeToString(AByteCode);
  if Code = '' then
    exit;

  if Application.DisasmFile <> '' then begin
    ARun := Application.Interactive;
    try
      SS := TStringList.Create();
      try
        if FileExists(Application.DisasmFile) then
          SS.LoadFromFile(Application.DisasmFile);

        SS.Add(Code);
        SS.SaveToFile(Application.DisasmFile);
      finally
        SS.Free;
      end;
    except
    end;
  end else begin
    ConsoleErrorLine(LineEnding + Code, ConsoleRGB(255, 19, 76));
    ARun := True;
  end;
end;

procedure CUIVMByteCodeEmittedEvent(AByteCode: TTopazXRuntimeCode; var ARun: Boolean);
begin
  ARun := True;
end;

procedure TUIRunVMWarningEvent(AKind: TTopazWarningCode; AFileName,
  AMsg: UnicodeString; APos: TTopazSourcePosition);
var
  Msg: UnicodeString;
begin
  Msg := UnicodeFormat(TopazWarningName, [Ord(AKind)]) + ': ' + AMsg;
  if APos <> TTopazSourcePosition.Empty then
    Msg := UnicodeFormat(TopazErrorPositionDescription,
      [AFileName, APos.Line, APos.Column]) + Msg;
  if Assigned(Application) then
    Application.WriteTUIRunOutput(Msg + LineEnding);
end;

procedure TUIDebugByteCodeEmitted(AByteCode: TTopazXRuntimeCode;
  var ARun: Boolean);
begin
  if Assigned(Application) then
    Application.EmitTUIDebugByteCode(AByteCode, ARun);
end;

procedure TUIRunBreakpoint(AState: PTopazXVirtualMachineRunState);
begin
  if Assigned(Application) then
    Application.PauseTUIRunAtBreakpoint(AState);
end;

{ TTopazXApplication }

function IsBuiltInLanguage(const ALanguage: UnicodeString): Boolean;
var
  Code: UnicodeString;
  P: SizeInt;
begin
  Code := ALanguage;
  P := Pos('-', Code);
  if P > 0 then
    Delete(Code, P, Length(Code));
  Result := UnicodeSameText(Code, 'en') or UnicodeSameText(Code, 'pl') or
    UnicodeSameText(Code, 'auto');
end;

function UITextLanguage(const ALanguage: UnicodeString): UnicodeString;
begin
  if TopazTranslationLoaded then
    Result := TopazTranslationLanguage
  else if TopazMessageLanguage = tmlPolish then
    Result := 'pl'
  else
    Result := 'en';
end;

procedure TTopazXApplication.DoRun;
var
  Export: TStringStream;
  Txt: UnicodeString;
  OptionValue: String;
  InputEnd: 0..2 = 0;
begin
  if HasOption('export-translations') then begin
    if not HasOption('l', 'language') then
      Language := 'en';
    TranslateErrorsRes(Language);
    Export := TStringStream.Create(UTF8Encode(TopazExportTranslation(Language) +
      TopazUITranslationEntries(UITextLanguage(Language))));
    try
      Export.SaveToFile(GetOptionValue('export-translations').DeQuotedString);
    finally
      Export.Free;
    end;
    Terminate;
    exit;
  end;

  if HasOption('friendly-errors') then begin
    OptionValue := LowerCase(Trim(GetOptionValue('friendly-errors')).DeQuotedString);
    if OptionValue = 'true' then
      TopazFriendlyDiagnostics := True
    else if OptionValue = 'false' then
      TopazFriendlyDiagnostics := False
    else
      raise Exception.Create(
        TopazMessage(tmOptionFriendlyErrorsExpectsTrueOrFalse));
  end;

  if Interactive then begin
    {$ifdef Darwin}
    if IsTopazApplicationInitialized then
      TopazApplication^.UpdateEvents;
    {$endif}

    if TUI.Enabled then begin
      LoadTUIStartupInputs;
      TUI.Terminal.Start;

      Terminate;
      exit;
    end;

    ConsoleFlushFast;

    while VM.IsAsyncCodeRunning do
      TThread.Yield;

    ConsoleWrite('>>> ', ConsoleRGB(255, 124, 0){%H-});

    UserInput := ConsoleReadLine + LineEnding;
    Txt := Trim(UserInput);

    while (Txt <> '') or (InputEnd < 1) do begin
      Txt := Trim(ConsoleReadLine);
      UserInput += Txt + LineEnding;

      if Txt = '' then
        Inc(InputEnd)
      else
        InputEnd := 0;
    end;

    if not VM.Run(TOPAZ_CONSOLE_IO_NAME, UserInput) and VM.LastError.Occured then begin
      if VM.LastError.Kind = ETopazExit then
        Terminate(VM.LastError.Code)
      else begin
        ConsoleErrorLine(VM.LastError.Message, ConsoleRGB(255, 0, 0){%H-});

        if not Interactive then
          Terminate(VM.LastError.Code);
      end;
    end;
  end else begin
    try
      if HasOption('c', 'code') then
        Txt := {%H-}GetOptionValue('c', 'code')
      else if HasOption('m', 'module') then
        Txt := TopazProgramFile(Trim(GetOptionValue('m', 'module')).DeQuotedString)
      else begin
        Txt := TopazArguments[0];

        if Txt = '' then begin
          Interactive := True;
          ConsoleWriteLine(TopazVersionText);
          exit;
        end;
      end;

      if HasOption('c', 'code') then
        VM.Run(TOPAZ_CONSOLE_ARG_NAME, Txt)
      else
        VM.RunFromFile(Txt);

    finally
      if VM.LastError.Occured then begin
        if VM.LastError.Kind = ETopazExit then
          Terminate(VM.LastError.Code)
        else begin
          ConsoleErrorLine(VM.LastError.Message, '');
          Terminate(1);
        end;
      end
      else if Txt <> '' then
        Terminate;
    end;
  end;
end;

procedure TTopazXApplication.SetupTUI;
var
  MI: TTUIMenuItem;

  procedure SetupActions;
  begin
    with TUI.Terminal.Actions do begin
      AddAction(TTUIAction.Create(TTUIStrings.&File.NewModule, 'File.NewModule', @ActionFileNewModule, KeyToShortcut(Ord('N'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}])));
      AddAction(TTUIAction.Create(TTUIStrings.&File.Save, 'File.Save', @ActionFileSave, KeyToShortcut(Ord('S'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}]), @ActionHasEditor));
      AddAction(TTUIAction.Create(TTUIStrings.&File.SaveAs, 'File.SaveAs', @ActionFileSaveAs, KeyToShortcut(Ord('S'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}, ssShift]), @ActionHasEditor));
      AddAction(TTUIAction.Create(TTUIStrings.&File.SaveAll, 'File.SaveAll', @ActionFileSaveAll, KeyToShortcut(Ord('S'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}, ssAlt]), @ActionCanSaveAll));
      AddAction(TTUIAction.Create(TTUIStrings.&File.Open, 'File.Open', @ActionFileOpen, KeyToShortcut(Ord('O'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}])));
      AddAction(TTUIAction.Create(TTUIStrings.&File.Settings, 'File.Settings', @ActionFileSettings));
      AddAction(TTUIAction.Create(TTUIStrings.&File.&Exit, 'File.Exit', @ActionFileExit, KeyToShortcut(Ord('Q'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}])));

      AddAction(TTUIAction.Create(TTUIStrings.Edit.Copy, 'Edit.Copy', @ActionEdit, KeyToShortcut(Ord('C'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}]), @ActionCanEdit));
      AddAction(TTUIAction.Create(TTUIStrings.Edit.Cut, 'Edit.Cut', @ActionEdit, KeyToShortcut(Ord('X'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}]), @ActionCanEdit));
      AddAction(TTUIAction.Create(TTUIStrings.Edit.Paste, 'Edit.Paste', @ActionEdit, KeyToShortcut(Ord('V'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}]), @ActionCanEdit));
      AddAction(TTUIAction.Create(TTUIStrings.Edit.Delete, 'Edit.Delete', @ActionEdit, 0, @ActionCanEdit));
      AddAction(TTUIAction.Create(TTUIStrings.Edit.SelectAll, 'Edit.SelectAll', @ActionEdit, KeyToShortcut(Ord('A'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}]), @ActionCanEdit));
      AddAction(TTUIAction.Create(TTUIStrings.Edit.Find, 'Edit.Find', @ActionFindReplace, KeyToShortcut(Ord('F'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}]), @ActionCanEdit));
      AddAction(TTUIAction.Create(TTUIStrings.Edit.Replace, 'Edit.Replace', @ActionFindReplace, KeyToShortcut(Ord('H'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}]), @ActionCanEdit));
      AddAction(TTUIAction.Create(TTUIStrings.Edit.FindNext, 'Edit.FindNext', @ActionFindNext, KeyToShortcut(Ord('G'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}]), @ActionCanEdit));
      AddAction(TTUIAction.Create(TTUIStrings.Edit.Indent, 'Edit.Indent', @ActionEdit, 0, @ActionCanEdit));
      AddAction(TTUIAction.Create(TTUIStrings.Edit.Outdent, 'Edit.Outdent', @ActionEdit, 0, @ActionCanEdit));

      AddAction(TTUIAction.Create(TTUIStrings.Commands.Run, 'Run.Run', @ActionCodeRun, KeyToShortcut(Ord('R'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}]), @ActionCanStartRun));
      AddAction(TTUIAction.Create(TTUIStrings.Commands.RunToCursor, 'Run.ToCursor', @ActionCodeRunToCursor, 0, @ActionCanStartRun));
      AddAction(TTUIAction.Create(TTUIStrings.Commands.Debug, 'Run.Debug', @ActionCodeDebug, 0, @ActionCanStartRun));
      AddAction(TTUIAction.Create(TTUIStrings.Commands.Pause, 'Run.Pause', @ActionCodePauseRun, 0, @ActionCanControlRun));
      AddAction(TTUIAction.Create(TTUIStrings.Commands.Stop, 'Run.Stop', @ActionCodeStopRun, 0, @ActionCanControlRun));
      AddAction(TTUIAction.Create(TTUIStrings.Commands.MessagesPanel, 'View.Messages', @ActionViewMessages));
      AddAction(TTUIAction.Create(TTUIStrings.Commands.CascadeWindows, 'Window.Cascade', @ActionWindowCascade));
      AddAction(TTUIAction.Create(TTUIStrings.Commands.MinimizeWindow, 'Window.Minimize', @ActionWindowMinimize));
      AddAction(TTUIAction.Create(TTUIStrings.Commands.MaximizeRestoreWindow, 'Window.MaximizeRestore', @ActionWindowMaximizeRestore));
      AddAction(TTUIAction.Create(TTUIStrings.Commands.NextWindow, 'Window.Next', @ActionWindowNext));
      AddAction(TTUIAction.Create(TTUIStrings.Commands.PreviousWindow, 'Window.Previous', @ActionWindowPrevious));
      AddAction(TTUIAction.Create(TTUIStrings.Commands.RestoreMinimizedWindows, 'Window.RestoreMinimized', @ActionWindowRestoreMinimized));
      AddAction(TTUIAction.Create(TTUIStrings.Commands.About, 'Help.About', @ActionHelpAbout));
    end;
  end;

  procedure SetupMainMenu;
  begin
    MI := TTUIMenuItem.Create(nil, TUI.Terminal.Actions.AddAction(TTUIAction.Create(TTUIStrings.MenuBar.&File, 'File')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('File.NewModule')));
    MI.SubItems.Add(TTUIMenuItem.CreateSeparator(MI));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('File.Save')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('File.SaveAs')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('File.SaveAll')));
    MI.SubItems.Add(TTUIMenuItem.CreateSeparator(MI));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('File.Open')));
    MI.SubItems.Add(TTUIMenuItem.CreateSeparator(MI));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('File.Settings')));
    MI.SubItems.Add(TTUIMenuItem.CreateSeparator(MI));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('File.Exit')));
    TUI.Terminal.Screen.MainMenu.Items.Add(MI);

    MI := TTUIMenuItem.Create(nil, TUI.Terminal.Actions.AddAction(TTUIAction.Create(TTUIStrings.MenuBar.Edit, 'Edit')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('Edit.Copy')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('Edit.Cut')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('Edit.Paste')));
    MI.SubItems.Add(TTUIMenuItem.CreateSeparator(MI));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('Edit.Delete')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('Edit.SelectAll')));
    MI.SubItems.Add(TTUIMenuItem.CreateSeparator(MI));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('Edit.Find')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('Edit.FindNext')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('Edit.Replace')));
    MI.SubItems.Add(TTUIMenuItem.CreateSeparator(MI));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('Edit.Indent')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('Edit.Outdent')));
    TUI.Terminal.Screen.MainMenu.Items.Add(MI);

    MI := TTUIMenuItem.Create(nil, TUI.Terminal.Actions.AddAction(TTUIAction.Create(TTUIStrings.MenuBar.Run, 'RunMenu')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('Run.Run')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('Run.ToCursor')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('Run.Debug')));
    MI.SubItems.Add(TTUIMenuItem.CreateSeparator(MI));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('Run.Pause')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('Run.Stop')));
    TUI.Terminal.Screen.MainMenu.Items.Add(MI);

    MI := TTUIMenuItem.Create(nil, TUI.Terminal.Actions.AddAction(TTUIAction.Create(TTUIStrings.MenuBar.View, 'View')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('View.Messages')));
    TUI.Terminal.Screen.MainMenu.Items.Add(MI);

    MI := TTUIMenuItem.Create(nil, TUI.Terminal.Actions.AddAction(TTUIAction.Create(TTUIStrings.MenuBar.Window, 'Window')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('Window.Cascade')));
    MI.SubItems.Add(TTUIMenuItem.CreateSeparator(MI));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('Window.Minimize')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('Window.MaximizeRestore')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('Window.Next')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('Window.Previous')));
    MI.SubItems.Add(TTUIMenuItem.CreateSeparator(MI));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('Window.RestoreMinimized')));
    TUI.Terminal.Screen.MainMenu.Items.Add(MI);

    MI := TTUIMenuItem.Create(nil, TUI.Terminal.Actions.AddAction(TTUIAction.Create(TTUIStrings.MenuBar.Help, 'Help')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUI.Terminal.Actions.FindAction('Help.About')));
    TUI.Terminal.Screen.MainMenu.Items.Add(MI);

    TUI.EditorPopupMenu := TTUIMenu.Create(TUI.Terminal);
    TUI.EditorPopupMenu.AddItem(TTUIMenuItem.Create(nil,
      TUI.Terminal.Actions.FindAction('Edit.Cut')));
    TUI.EditorPopupMenu.AddItem(TTUIMenuItem.Create(nil,
      TUI.Terminal.Actions.FindAction('Edit.Copy')));
    TUI.EditorPopupMenu.AddItem(TTUIMenuItem.Create(nil,
      TUI.Terminal.Actions.FindAction('Edit.Paste')));
    TUI.EditorPopupMenu.AddItem(TTUIMenuItem.CreateSeparator(nil));
    TUI.EditorPopupMenu.AddItem(TTUIMenuItem.Create(nil,
      TUI.Terminal.Actions.FindAction('Edit.Find')));
    TUI.EditorPopupMenu.AddItem(TTUIMenuItem.Create(nil,
      TUI.Terminal.Actions.FindAction('Edit.Replace')));
    TUI.EditorPopupMenu.AddItem(TTUIMenuItem.CreateSeparator(nil));
    TUI.EditorPopupMenu.AddItem(TTUIMenuItem.Create(nil,
      TUI.Terminal.Actions.FindAction('Edit.Indent')));
    TUI.EditorPopupMenu.AddItem(TTUIMenuItem.Create(nil,
      TUI.Terminal.Actions.FindAction('Edit.Outdent')));
  end;

  procedure SetupEditor;
  var
    Edt: TTUIMultiScriptEditor;
  begin
    TUI.SourceWnd := TTUIWindow.Create(TUI.Terminal, TTUIStrings.Windows.Editor);
    TUI.SourceWnd.Resizable := True;
    TUI.SourceWnd.ShowBorderButtons := TUI.ShowBorderButtons;
    TUI.SourceWnd.ShowCloseButton := False;

    Edt := TTUIMultiScriptEditor.Create(TUI.Terminal);
    Edt.ClosableTabs := True;
    Edt.ShowAddButton := True;
    Edt.OnAddTab := @TUIActions.FileNewModule;
    Edt.OnTabClose := @TUIActions.TabClose;
    Edt.AddScript(TTUIStrings.Commands.Untitled);
    Edt.ActiveEditor.ShowLineNumbers := TUI.ShowLineNumbers;
    Edt.ActiveEditor.ShowSyntaxHighlighting := TUI.ShowSyntaxHighlighting;
    Edt.ActiveEditor.ShowStatusBar := TUI.ShowStatusBar;
    Edt.ActiveEditor.OnContextMenu := @ShowEditorPopupMenu;
    TUI.SourceWnd.AddControl(Edt);

    TUI.Terminal.Screen.Windows.Add(TUI.SourceWnd);
    Edt.ActiveEditor.Focused := True;
  end;

  procedure SetupMessages;
  var
    Toolbar: TTUIToolBar;
  begin
    TUI.MessagesWnd := TTUIWindow.Create(TUI.Terminal, TTUIStrings.Windows.Messages);
    TUI.MessagesWnd.Resizable := True;
    TUI.MessagesWnd.ShowBorderButtons := TUI.ShowBorderButtons;
    Toolbar := TTUIToolBar.Create(TUI.Terminal);
    Toolbar.Bounds := TRect.Create(0, 0, 38, 1);
    Toolbar.Anchors := [tlaAnchorLeft, tlaAnchorTop, tlaAnchorRight];
    TUI.MessagesClearButton := Toolbar.AddButton(
      TTUIStrings.Edit.ClearMessages, @TUIActions.ClearMessages);
    TUI.MessagesCopyButton := Toolbar.AddButton(
      TTUIStrings.Edit.CopyMessages, @TUIActions.CopyMessages);
    TUI.MessagesWnd.AddControl(Toolbar);

    TUI.MessagesMemo := TTUIMemo.Create(TUI.Terminal);
    TUI.MessagesMemo.BorderVisible := False;
    TUI.MessagesMemo.ReadOnly := True;
    TUI.MessagesMemo.Bounds := TRect.Create(0, 2, 38, 9);
    TUI.MessagesMemo.Anchors := [tlaAnchorLeft, tlaAnchorTop,
      tlaAnchorRight, tlaAnchorBottom];
    TUI.MessagesWnd.AddControl(TUI.MessagesMemo);

    TUI.Terminal.Screen.Windows.Add(TUI.MessagesWnd);
    TUI.Terminal.Screen.Windows.DockToScreen(TUI.MessagesWnd, tdBottom, 0.25);
  end;

begin
  SetupActions;
  SetupMainMenu;
  TUI.Terminal.Screen.MainMenu.KeyboardEnabled := TUI.KeyboardMenuEnabled;
  SetupEditor;
  SetupMessages;

  TUI.Terminal.Screen.Windows.Activate(TUI.SourceWnd);
  TTUIMultiScriptEditor(TUI.SourceWnd.Children[0]).ActiveEditor.Focused := True;
end;

procedure TTopazXApplication.LoadTUIStartupInputs;
var
  Editor: TTUIMultiScriptEditor;
  NewEditor: TTUISourceCodeEditor;
  ModulePath, Code: UnicodeString;
  NewTabIndex: SizeInt;
  ReuseEditor: Boolean;

  procedure ConfigureEditor(AEditor: TTUISourceCodeEditor);
  begin
    AEditor.ShowLineNumbers := TUI.ShowLineNumbers;
    AEditor.ShowSyntaxHighlighting := TUI.ShowSyntaxHighlighting;
    AEditor.ShowStatusBar := TUI.ShowStatusBar;
    AEditor.OnContextMenu := @ShowEditorPopupMenu;
  end;

begin
  if not Assigned(TUI.SourceWnd) or
    (Length(TUI.SourceWnd.Children) = 0) or
    not (TUI.SourceWnd.Children[0] is TTUIMultiScriptEditor) then
    exit;
  Editor := TTUIMultiScriptEditor(TUI.SourceWnd.Children[0]);

  if HasOption('m', 'module') then begin
    ModulePath := Trim(GetOptionValue('m', 'module')).DeQuotedString;
    try
      if ModulePath = '' then
        raise Exception.Create(TopazMessage(tmAModuleFilePathIsRequired));
      ModulePath := ExpandFileName(TopazProgramFile(ModulePath));
      if not FileExists(ModulePath) then
        raise Exception.Create(TopazMessage(tmFileNotFound, [ModulePath]));
      NewEditor := Editor.ActiveEditor;
      ReuseEditor := False;
      if Assigned(NewEditor) then
        ReuseEditor := (NewEditor.FileName = '') and not NewEditor.Modified and
          (NewEditor.Text = '');
      if ReuseEditor then
        NewTabIndex := Editor.ActiveIndex
      else begin
        NewEditor := Editor.AddScript(ExtractFileName(ModulePath));
        if not Assigned(NewEditor) then
          raise Exception.Create(TopazMessage(tmUnableToOpenModuleInANew));
        NewTabIndex := Editor.ActiveIndex;
      end;
      ConfigureEditor(NewEditor);
      try
        NewEditor.LoadFromFile(ModulePath);
      except
        if not ReuseEditor then
          Editor.RemoveScript(NewTabIndex);
        raise;
      end;
      Editor.SetTabCaption(NewTabIndex, ExtractFileName(ModulePath));
      NewEditor.Focused := True;
    except
      on E: Exception do
        AddTUIMessage(E.Message, tmkError);
    end;
  end;

  if HasOption('c', 'code') then begin
    Code := GetOptionValue('c', 'code');
    NewEditor := Editor.AddScript(TTUIStrings.Commands.Untitled, Code);
    if not Assigned(NewEditor) then
      raise Exception.Create(TopazMessage(tmUnableToAddCommandLineCodeIn));
    ConfigureEditor(NewEditor);
    NewEditor.Focused := True;
  end;
end;

procedure TTopazXApplication.AddTUIMessage(const AMessage: UnicodeString;
  AKind: TTUIMessageKind);
var
  Foreground: TTUIColor;
  TextStyles: TTUIPixelTextStyles;
begin
  if not Assigned(TUI.MessagesMemo) then
    exit;

  Foreground := TUI.Terminal.Theme.WindowForeground;
  TextStyles := [];
  case AKind of
    tmkSuccess: begin
      Foreground := TTUIColor.Create(80, 190, 100);
      TextStyles := [ptsBold];
    end;
    tmkWarning: begin
      Foreground := TTUIColor.Create(220, 170, 60);
      TextStyles := [ptsBold];
    end;
    tmkError: begin
      Foreground := TTUIColor.Create(220, 80, 80);
      TextStyles := [ptsBold];
    end;
  end;
  TUI.MessagesMemo.AddFormattedLine(ConsoleStripStyles(AMessage), Foreground,
    TextStyles);
  TUI.MessagesMemo.ScrollToBottom;
end;

procedure TTopazXApplication.LoadTUISettings;
var
  Settings: TIniFile;
  ThemeIndex: Integer;
  SavedLanguage: String;
begin
  Settings := TIniFile.Create(FSettingsFileName);
  try
    ThemeIndex := Settings.ReadInteger('Appearance', 'Theme',
      Ord(TUI.ThemeKind));
    if (ThemeIndex >= Ord(Low(TTUIThemeKind))) and
      (ThemeIndex <= Ord(High(TTUIThemeKind))) then
      TUI.ThemeKind := TTUIThemeKind(ThemeIndex);

    TUI.ShowLineNumbers := Settings.ReadBool('Editor', 'ShowLineNumbers',
      TUI.ShowLineNumbers);
    TUI.ShowSyntaxHighlighting := Settings.ReadBool('Editor',
      'ShowSyntaxHighlighting', TUI.ShowSyntaxHighlighting);
    TUI.ShowStatusBar := Settings.ReadBool('Editor', 'ShowStatusBar',
      TUI.ShowStatusBar);
    TUI.ShowBorderButtons := Settings.ReadBool('Appearance',
      'ShowBorderButtons', TUI.ShowBorderButtons);
    TUI.KeyboardMenuEnabled := Settings.ReadBool('Appearance',
      'KeyboardMenuEnabled', TUI.KeyboardMenuEnabled);
    TUI.ConfirmModifiedClose := Settings.ReadBool('Behavior',
      'ConfirmModifiedClose', TUI.ConfirmModifiedClose);
    TUI.AutoSaveEnabled := Settings.ReadBool('Behavior', 'AutoSaveEnabled',
      TUI.AutoSaveEnabled);
    TUI.AutoSaveMode := TTUIAutoSaveMode(EnsureRange(
      Settings.ReadInteger('Behavior', 'AutoSaveMode', Ord(TUI.AutoSaveMode)),
      Ord(Low(TTUIAutoSaveMode)), Ord(High(TTUIAutoSaveMode))));

    if not HasOption('l', 'language') then begin
      SavedLanguage := Settings.ReadString('General', 'Language', Language);
      if UnicodeSameText(SavedLanguage, 'en') or
        UnicodeSameText(SavedLanguage, 'pl') or
        UnicodeSameText(SavedLanguage, 'auto') then
        Language := SavedLanguage;
    end;
  finally
    Settings.Free;
  end;
end;

procedure TTopazXApplication.SaveTUISettings;
var
  Settings: TIniFile;
begin
  if not ForceDirectories(ExtractFileDir(FSettingsFileName)) then
    raise Exception.Create(
        TopazMessage(tmUnableToCreateSettingsDirectory, [ExtractFileDir(FSettingsFileName)]));

  Settings := TIniFile.Create(FSettingsFileName);
  try
    Settings.WriteInteger('Appearance', 'Theme', Ord(TUI.ThemeKind));
    Settings.WriteBool('Editor', 'ShowLineNumbers', TUI.ShowLineNumbers);
    Settings.WriteBool('Editor', 'ShowSyntaxHighlighting',
      TUI.ShowSyntaxHighlighting);
    Settings.WriteBool('Editor', 'ShowStatusBar', TUI.ShowStatusBar);
    Settings.WriteBool('Appearance', 'ShowBorderButtons',
      TUI.ShowBorderButtons);
    Settings.WriteBool('Appearance', 'KeyboardMenuEnabled',
      TUI.KeyboardMenuEnabled);
    Settings.WriteBool('Behavior', 'ConfirmModifiedClose',
      TUI.ConfirmModifiedClose);
    Settings.WriteBool('Behavior', 'AutoSaveEnabled', TUI.AutoSaveEnabled);
    Settings.WriteInteger('Behavior', 'AutoSaveMode', Ord(TUI.AutoSaveMode));
    Settings.WriteString('General', 'Language', Language);
    Settings.UpdateFile;
  finally
    Settings.Free;
  end;
end;

constructor TTopazXRunThread.Create(AApplication: TTopazXApplication;
  const ASource, ASourceName: UnicodeString; ADebug: Boolean);
begin
  inherited Create(True);
  FApplication := AApplication;
  FSource := ASource;
  FSourceName := ASourceName;
  FDebug := ADebug;
  FreeOnTerminate := False;
end;

procedure TTopazXRunThread.Execute;
begin
  FApplication.ExecuteTUIRun(FSource, FSourceName, FDebug);
end;

procedure TTopazXApplication.EmitTUIDebugByteCode(
  AByteCode: TTopazXRuntimeCode; var ARun: Boolean);
var
  i, BreakpointPosition: SizeInt;
begin
  ARun := True;
  if FDebugBreakpointInserted then
    exit;

  BreakpointPosition := -1;
  if FDebugTargetLine < 0 then begin
    if Length(AByteCode) > 0 then
      BreakpointPosition := 0;
  end else
    for i := Low(AByteCode) to High(AByteCode) do
      if (AByteCode[i].Instruction = viPos) and
        (AByteCode[i].Source.First = UInt32(FDebugTargetLine + 1)) and
        (i < High(AByteCode)) then begin
        BreakpointPosition := i + 1;
        break;
      end;

  if BreakpointPosition >= 0 then begin
    AByteCode[BreakpointPosition].HasBreakpoint := True;
    FDebugBreakpointInserted := True;
  end;
end;

procedure TTopazXApplication.StartTUIRun(const ASourceName,
  ASource: UnicodeString; ADebug, ARunToCursor: Boolean;
  ATargetLine: SizeInt);
var
  Window: TTUIWindow;
begin
  if FRunActive then begin
    AddTUIMessage(TopazMessage(tmAProgramIsAlreadyRunning), tmkWarning);
    exit;
  end;

  EnterCriticalSection(FRunLock);
  FRunActive := True;
  FRunFinished := False;
  FRunWaitingForInput := False;
  FRunCancelled := False;
  FRunPaused := False;
  FRunSuccess := False;
  FRunOutput := '';
  FRunErrorOutput := '';
  FRunInputValue := '';
  FRunError := '';
  FDebugPaused := False;
  FDebugStepRequested := False;
  FDebugSnapshotPending := False;
  FDebugByteCodeSnapshot := '';
  FDebugVariablesSnapshot := '';
  FDebugCallStackSnapshot := '';
  FDebugRuntimeSnapshot := '';
  FDebugBreakpointInserted := False;
  if ARunToCursor then
    FDebugTargetLine := ATargetLine
  else
    FDebugTargetLine := -1;
  LeaveCriticalSection(FRunLock);
  FRunInputReady.ResetEvent;
  FDebugCommandReady.ResetEvent;

  if not Assigned(TUI.RunWnd) then begin
    Window := TTopazXRunWindow.Create(TUI.Terminal,
      TTUIStrings.Windows.Output);
    Window.Bounds := TRect.Create(4, 2, 74, 21);
    Window.Centered := True;
    Window.Centered := False;
    Window.Resizable := True;
    Window.ShowBorderButtons := TUI.ShowBorderButtons;
    Window.Closable := False;
    TUI.RunWnd := Window;
    TUI.RunTerminal := TTopazXConsoleTerminal.Create(TUI.Terminal);
    TUI.RunTerminal.Bounds := TRect.Create(1, 1, 68, 18);
    TUI.RunTerminal.Anchors := [tlaAnchorLeft, tlaAnchorTop,
      tlaAnchorRight, tlaAnchorBottom];
    TUI.RunMemo := TUI.RunTerminal.OutputMemo;
    TUI.RunInput := TUI.RunTerminal.InputBox;
    Window.AddControl(TUI.RunTerminal);
    TUI.Terminal.Screen.Windows.Add(Window);
    TUI.Terminal.Screen.Windows.Activate(Window);
  end else begin
    TUI.RunMemo.Text := '';
    TUI.RunWnd.Closable := False;
    TUI.RunInput.Text := '';
    TUI.RunTerminal.SetInputVisible(False);
    TUI.RunInput.Focused := False;
    TUI.Terminal.Screen.Windows.Activate(TUI.RunWnd);
  end;
  TUI.Terminal.Actions.FindAction('Run.Pause').Caption :=
    TTUIStrings.Commands.Pause;

  if ADebug then begin
    if not Assigned(TUI.DebugWnd) then begin
      TUI.DebugWnd := TTopazXDebugWindow.Create(TUI.Terminal);
      TUI.DebugWnd.Closable := False;
      TUI.Terminal.Screen.Windows.Add(TUI.DebugWnd);
    end else if TUI.DebugWnd.Closed then begin
      TUI.DebugWnd := TTopazXDebugWindow.Create(TUI.Terminal);
      TUI.DebugWnd.Closable := False;
      TUI.Terminal.Screen.Windows.Add(TUI.DebugWnd);
    end;
    TUI.DebugWnd.UpdateCaptions;
    TUI.DebugWnd.Visible := False;
    TUI.DebugWnd.Closable := False;
  end else if Assigned(TUI.DebugWnd) then
    TUI.DebugWnd.Visible := False;

  try
    FRunThread := TTopazXRunThread.Create(Self, ASource, ASourceName,
      ADebug);
    FRunThread.Start;
  except
    on E: Exception do begin
      EnterCriticalSection(FRunLock);
      FRunActive := False;
      FRunWaitingForInput := False;
      FRunFinished := False;
      FRunPaused := False;
      LeaveCriticalSection(FRunLock);
      TUI.RunWnd.Closable := True;
      TUI.RunTerminal.SetInputVisible(False);
      TUI.Terminal.Actions.FindAction('Run.Pause').Caption :=
        TTUIStrings.Commands.Pause;
      if Assigned(TUI.DebugWnd) then
        TUI.DebugWnd.Closable := True;
      AddTUIMessage(TopazMessage(tmUnableToStartTheProgram, [E.Message]), tmkError);
    end;
  end;
end;

procedure TTopazXApplication.ExecuteTUIRun(const ASource,
  ASourceName: UnicodeString; ADebug: Boolean);
var
  RunVM: TTopazXVirtualMachine;
  PackagePath, PackageSet, OptionValue: UnicodeString;
  RunResult, RunCancelled: Boolean;
begin
  RunVM := nil;
  RunCancelled := False;
  TopazConsoleReadCharHandler := @ReadTUIRunInputChar;
  TopazConsoleWriteHandler := @WriteTUIRunOutput;
  TopazConsoleErrorHandler := @WriteTUIRunError;
  try
    RunVM := TTopazXVirtualMachine.Create;
    EnterCriticalSection(FRunLock);
    try
      FRunControlVM := RunVM;
      if FRunCancelled then
        RunVM.StopExecution;
    finally
      LeaveCriticalSection(FRunLock);
    end;
    if Interactive and TUI.Enabled then
      RunVM.OnWarning := @TUIRunVMWarningEvent
    else
      RunVM.OnWarning := @VMWarningEvent;

    case LowerCase(GetOptionValue('v', 'verbosity')) of
      's', 'silent':
        RunVM.Verbosity := vmvSilent;
      'm', 'moderate':
        RunVM.Verbosity := vmvModerate;
      'l', 'loud':
        RunVM.Verbosity := vmvLoud;
    end;

    PackagePath := Trim(GetOptionValue('p', 'packages')).DeQuotedString;
    if (PackagePath <> '') and DirectoryExists(PackagePath) then
      RunVM.Packages.Path := TTopazSourceString(PackagePath);
    PackageSet := Trim(GetOptionValue('package-set')).DeQuotedString;
    if PackageSet <> '' then
      try
        RunVM.Packages.LoadCompressedSet(TTopazSourceString(PackageSet));
      except
        on E: ETopazError do
          AddTUIMessage(E.ToString, tmkError);
      end;
    RunVM.Packages.UpdatePackages;

    OptionValue := GetOptionValue('O', 'optimization-level').Trim;
    case OptionValue of
      '0': RunVM.OptimizationLevel := tlO0;
      '1': RunVM.OptimizationLevel := tlO1;
      '2': RunVM.OptimizationLevel := tlO2;
      '3': RunVM.OptimizationLevel := tlO3;
      '4': RunVM.OptimizationLevel := tlO4;
    end;

    if ADebug then begin
      if Ord(RunVM.OptimizationLevel) > Ord(tlO2) then
        RunVM.OptimizationLevel := tlO2;
      RunVM.OnByteCodeEmitted := @TUIDebugByteCodeEmitted;
      RunVM.OnBreakpoint := @TUIRunBreakpoint;
    end;

    RunResult := RunVM.Run(ASourceName, ASource);

    EnterCriticalSection(FRunLock);
    try
      RunCancelled := FRunCancelled;
      FRunSuccess := (RunResult or
        (RunVM.LastError.Occured and
          (RunVM.LastError.Kind = ETopazExit) and
          (RunVM.LastError.Code = 0))) and not RunCancelled;
      if RunVM.LastError.Occured and not RunCancelled and
        not ((RunVM.LastError.Kind = ETopazExit) and
          (RunVM.LastError.Code = 0)) then
        FRunError := RunVM.LastError.Message;
    finally
      LeaveCriticalSection(FRunLock);
    end;
  except
    on E: Exception do begin
      EnterCriticalSection(FRunLock);
      try
        FRunError := E.Message;
        FRunSuccess := False;
      finally
        LeaveCriticalSection(FRunLock);
      end;
    end;
  end;
  try
    ResetTopazApplication;
  except
    on E: Exception do begin
      EnterCriticalSection(FRunLock);
      try
        if FRunError = '' then
          FRunError := E.Message;
        FRunSuccess := False;
      finally
        LeaveCriticalSection(FRunLock);
      end;
    end;
  end;
  try
    EnterCriticalSection(FRunLock);
    try
      FRunControlVM := nil;
    finally
      LeaveCriticalSection(FRunLock);
    end;
    RunVM.Free;
  except
    on E: Exception do begin
      EnterCriticalSection(FRunLock);
      try
        if FRunError = '' then
          FRunError := E.Message;
        FRunSuccess := False;
      finally
        LeaveCriticalSection(FRunLock);
      end;
    end;
  end;
  TopazConsoleReadCharHandler := nil;
  TopazConsoleWriteHandler := nil;
  TopazConsoleErrorHandler := nil;
  EnterCriticalSection(FRunLock);
  try
    FRunFinished := True;
  finally
    LeaveCriticalSection(FRunLock);
  end;
end;

procedure TTopazXApplication.PauseTUIRunAtBreakpoint(
  AState: PTopazXVirtualMachineRunState);
var
  ByteCodeSnapshot, VariablesSnapshot, CallStackSnapshot,
    RuntimeSnapshot: TStringList;
  Seen: TTopazXObjectArray;
  Frame: TTopazXStackFrame;
  Local: TTopazXChunkLocal;
  Variable: TTopazXAnyVariable;
  Value: TTopazXObject;
  FrameMarker: UnicodeString;
  i, FrameIndex, SourceLine, SourceColumn, RegisterIndex: SizeInt;
  ShouldWait, StepRequested, Cancelled, HasRegisters: Boolean;

  function DescribeObject(AObject: TTopazXObject): UnicodeString;
  begin
    if not Assigned(AObject) then
      exit(TTUIStrings.Windows.DebuggerUnassigned);
    Seen := nil;
    Result := AObject.Typ.Name + ' = ' + AObject.AsString(Seen);
    if Length(Result) > 240 then
      Result := Copy(Result, 1, 237) + '...';
  end;

  function DescribeVariable(AVariable: TTopazXAnyVariable): UnicodeString;
  begin
    if not Assigned(AVariable) then
      exit(TTUIStrings.Windows.DebuggerMissingVariable);
    Result := AVariable.Name + ': ';
    case AVariable.Kind of
      vkAny:
        Result += TTUIStrings.Windows.DebuggerAnyValue;
      vkFunction:
        Result += TTUIStrings.Windows.DebuggerFunctionValue;
      vkVariable, vkConstant:
        begin
          if (AVariable.Kind = vkConstant) and
            not TTopazXConstant(AVariable).Initialized then
            Result += TTUIStrings.Windows.DebuggerUninitialized
          else
            Result += DescribeObject(TTopazXVariable(AVariable).Value);
        end;
      else
        Result += TTUIStrings.Windows.DebuggerUnknownValue;
    end;
  end;

  procedure AddByteCodeLine(AIndex: SizeInt);
  var
    Marker, BreakpointMarker, SourceLocation: UnicodeString;
    Instruction: TTopazXVirtualCode;
  begin
    Instruction := AState^.Code[AIndex];
    Marker := '  ';
    if AIndex = AState^.Position then
      Marker := '->';
    BreakpointMarker := ' ';
    if Instruction.HasBreakpoint then
      BreakpointMarker := '*';
    SourceLocation := '';
    if Instruction.Instruction = viPos then begin
      SourceLine := Instruction.Source.First;
      SourceColumn := Instruction.Source.Second;
    end;
    if SourceLine > 0 then
      SourceLocation := UnicodeFormat('%d:%d', [SourceLine, SourceColumn]);
    ByteCodeSnapshot.Add(Marker + BreakpointMarker + ' ' +
      UnicodeFormat('%6d', [AIndex]) + '  ' +
      IntToHex(Instruction.Code[0], 16) + ' ' +
      IntToHex(Instruction.Code[1], 16) + '  ' +
      Instruction.ToString + '  ' + SourceLocation);
  end;

  function ChunkStateName(AChunkState: TTopazXChunkState): UnicodeString;
  begin
    case AChunkState of
      csInitial: Result := TTUIStrings.Windows.DebuggerStateInitial;
      csRunning: Result := TTUIStrings.Windows.DebuggerStateRunning;
      csSuspended: Result := TTUIStrings.Windows.DebuggerStateSuspended;
      csFinished: Result := TTUIStrings.Windows.DebuggerStateFinished;
      else Result := TTUIStrings.Windows.DebuggerStateUnknown;
    end;
  end;
begin
  if not Assigned(AState) then
    exit;

  ByteCodeSnapshot := TStringList.Create;
  VariablesSnapshot := TStringList.Create;
  CallStackSnapshot := TStringList.Create;
  RuntimeSnapshot := TStringList.Create;
  try
    ByteCodeSnapshot.Add(TTUIStrings.Windows.DebuggerFullByteCodeDump +
      ' | ' + AState^.FileName);
    ByteCodeSnapshot.Add(TTUIStrings.Windows.DebuggerPosition + ': ' +
      IntToStr(AState^.Position) + '/' + IntToStr(Length(AState^.Code)) +
      ' | ' + TTUIStrings.Windows.DebuggerCurrentModule + ': $' +
      IntToHex(AState^.CurrentModule, 8));
    ByteCodeSnapshot.Add('-> ' +
      TTUIStrings.Windows.DebuggerCurrentInstruction + '  * ' +
      TTUIStrings.Windows.DebuggerBreakpoint);
    ByteCodeSnapshot.Add('');
    SourceLine := 0;
    SourceColumn := 0;
    for i := Low(AState^.Code) to High(AState^.Code) do
      AddByteCodeLine(i);

    RuntimeSnapshot.Add(TTUIStrings.Windows.DebuggerFile + ': ' +
      AState^.FileName);
    RuntimeSnapshot.Add(TTUIStrings.Windows.DebuggerCurrentModule + ': $' +
      IntToHex(AState^.CurrentModule, 8));
    if AState^.IsAsync then
      RuntimeSnapshot.Add(TTUIStrings.Windows.DebuggerAsync + ': ' +
        TTUIStrings.Windows.DebuggerYes)
    else
      RuntimeSnapshot.Add(TTUIStrings.Windows.DebuggerAsync + ': ' +
        TTUIStrings.Windows.DebuggerNo);
    if AState^.CSDepth > 0 then
      RuntimeSnapshot.Add(TTUIStrings.Windows.DebuggerCriticalSection +
        ': ' + TTUIStrings.Windows.DebuggerYes)
    else
      RuntimeSnapshot.Add(TTUIStrings.Windows.DebuggerCriticalSection +
        ': ' + TTUIStrings.Windows.DebuggerNo);
    RuntimeSnapshot.Add(TTUIStrings.Windows.DebuggerInstruction + ': ' +
      IntToStr(AState^.Position) + '/' +
      IntToStr(Length(AState^.Code)));
    RuntimeSnapshot.Add(TTUIStrings.Windows.DebuggerStackFrameCount + ': ' +
      IntToStr(AState^.StackFrames.Count));
    RuntimeSnapshot.Add(TTUIStrings.Windows.DebuggerActiveStackFrame + ': ' +
      IntToStr(AState^.CurentStackFrame));
    if (AState^.CurentStackFrame >= 0) and
      (AState^.CurentStackFrame < AState^.StackFrames.Count) and
      Assigned(AState^.StackFrames[AState^.CurentStackFrame]) and
      Assigned(AState^.StackFrames[AState^.CurentStackFrame].Chunk) then
      RuntimeSnapshot.Add(UnicodeFormat(
        TTUIStrings.Windows.DebuggerSourcePosition + ': %d:%d',
        [AState^.StackFrames[AState^.CurentStackFrame].Chunk.SourcePos.Line,
         AState^.StackFrames[AState^.CurentStackFrame].Chunk.SourcePos.Column]));

    for FrameIndex := 0 to AState^.StackFrames.Count - 1 do begin
      Frame := AState^.StackFrames[FrameIndex];
      if not Assigned(Frame) then
        continue;
      if FrameIndex = AState^.CurentStackFrame then
        CallStackSnapshot.Add(UnicodeFormat('%s %d (%s)',
          [TTUIStrings.Windows.DebuggerFrame, FrameIndex,
           TTUIStrings.Windows.DebuggerActiveFrame]))
      else
        CallStackSnapshot.Add(UnicodeFormat('%s %d',
          [TTUIStrings.Windows.DebuggerFrame, FrameIndex]));
      if Frame.IsMain then
        CallStackSnapshot.Add('  ' + TTUIStrings.Windows.DebuggerMainFrame);
      if not Assigned(Frame.Chunk) then begin
        CallStackSnapshot.Add('  ' +
          TTUIStrings.Windows.DebuggerNoActiveChunk);
        continue;
      end;
      CallStackSnapshot.Add(UnicodeFormat(
        TTUIStrings.Windows.DebuggerFrameStateFormat,
        [ChunkStateName(Frame.Chunk.State), Frame.Chunk.SourcePos.Line,
         Frame.Chunk.SourcePos.Column, Frame.Chunk.RegistersOffset]));

      FrameMarker := '';
      if FrameIndex = AState^.CurentStackFrame then
        FrameMarker := ' (' + TTUIStrings.Windows.DebuggerActiveFrame + ')';
      VariablesSnapshot.Add('#' + TTUIStrings.Windows.DebuggerFrame + ' ' +
        IntToStr(FrameIndex) + FrameMarker);
      VariablesSnapshot.Add('#  ' + TTUIStrings.Windows.DebuggerLocals);
      if Frame.Chunk.Locals.LSize = 0 then
        VariablesSnapshot.Add('    ' + TTUIStrings.Windows.DebuggerNone);
      for i := 0 to Frame.Chunk.Locals.LSize - 1 do begin
        Local := Frame.Chunk.Locals.L[i];
        Variable := Local.Variable;
        if Local.Imported then
          VariablesSnapshot.Add('    ' +
            TTUIStrings.Windows.DebuggerImported + ' ' +
            DescribeVariable(Variable))
        else
          VariablesSnapshot.Add('    ' + DescribeVariable(Variable));
      end;

      VariablesSnapshot.Add('#  ' + TTUIStrings.Windows.DebuggerRegisters);
      HasRegisters := False;
      for RegisterIndex := 0 to TOPAZ_SCOPE_REGISTERS - 1 do begin
        Value := AState^.Registers[
          Frame.Chunk.RegistersOffset + RegisterIndex];
        if Assigned(Value) then begin
          HasRegisters := True;
          VariablesSnapshot.Add(UnicodeFormat('    R%d: ', [RegisterIndex]) +
            DescribeObject(Value));
        end;
      end;
      if not HasRegisters then
        VariablesSnapshot.Add('    ' + TTUIStrings.Windows.DebuggerEmpty);
    end;
    if AState^.StackFrames.Count = 0 then begin
      CallStackSnapshot.Add(TTUIStrings.Windows.DebuggerNoStackFrames);
      VariablesSnapshot.Add('#' + TTUIStrings.Windows.DebuggerVariables);
      VariablesSnapshot.Add('  ' +
        TTUIStrings.Windows.DebuggerNoStackFrameVariables);
    end;

    RuntimeSnapshot.Add('');
    RuntimeSnapshot.Add(TTUIStrings.Windows.DebuggerArgumentStack + ':');
    if AState^.Registers.A.Count = 0 then
      RuntimeSnapshot.Add('  ' + TTUIStrings.Windows.DebuggerEmpty);
    for i := 0 to AState^.Registers.A.Count - 1 do begin
      Value := AState^.Registers.A[i];
      RuntimeSnapshot.Add(UnicodeFormat('  [%d]: ', [i]) +
        DescribeObject(Value));
    end;

    RuntimeSnapshot.Add('');
    RuntimeSnapshot.Add(TTUIStrings.Windows.DebuggerLoadedModules + ':');
    if Length(AState^.LoadedModules) = 0 then
      RuntimeSnapshot.Add('  ' + TTUIStrings.Windows.DebuggerNone);
    for i := Low(AState^.LoadedModules) to High(AState^.LoadedModules) do
      RuntimeSnapshot.Add('  $' + IntToHex(AState^.LoadedModules[i], 8));

    AState^.Code[AState^.Position].HasBreakpoint := False;
    EnterCriticalSection(FRunLock);
    try
      FDebugByteCodeSnapshot := ByteCodeSnapshot.Text;
      FDebugVariablesSnapshot := VariablesSnapshot.Text;
      FDebugCallStackSnapshot := CallStackSnapshot.Text;
      FDebugRuntimeSnapshot := RuntimeSnapshot.Text;
      FDebugInstructionLine := AState^.Position + 4;
      FDebugSnapshotPending := True;
      FDebugPaused := True;
      FDebugStepRequested := False;
      FDebugCommandReady.ResetEvent;
    finally
      LeaveCriticalSection(FRunLock);
    end;
  finally
    ByteCodeSnapshot.Free;
    VariablesSnapshot.Free;
    CallStackSnapshot.Free;
    RuntimeSnapshot.Free;
  end;

  repeat
    FDebugCommandReady.WaitFor(50);
    EnterCriticalSection(FRunLock);
    try
      ShouldWait := FDebugPaused and not FRunCancelled;
    finally
      LeaveCriticalSection(FRunLock);
    end;
  until not ShouldWait;

  EnterCriticalSection(FRunLock);
  try
    Cancelled := FRunCancelled;
    StepRequested := FDebugStepRequested and not FRunCancelled;
    FDebugPaused := False;
    FDebugSnapshotPending := False;
  finally
    LeaveCriticalSection(FRunLock);
  end;

  if Cancelled then
    raise ETopazRuntimeError.Create(recKeyboardInterrupt, []);

  if StepRequested and
    (AState^.Position + 1 < Length(AState^.Code)) then
    AState^.Code[AState^.Position + 1].HasBreakpoint := True;
end;

procedure TTopazXApplication.ResumeTUIDebugger(AStep: Boolean);
begin
  EnterCriticalSection(FRunLock);
  try
    if not FDebugPaused then
      exit;
    FDebugStepRequested := AStep;
    FDebugPaused := False;
    FDebugCommandReady.SetEvent;
  finally
    LeaveCriticalSection(FRunLock);
  end;
  if Assigned(TUI.RunWnd) and not TUI.RunWnd.Closed then
    TUI.Terminal.Screen.Windows.Activate(TUI.RunWnd);
end;

function TTopazXApplication.ReadTUIRunInputChar: UnicodeChar;
var
  Cancelled, HasInput: Boolean;
begin
  while True do begin
    EnterCriticalSection(FRunLock);
    try
      HasInput := FRunInputValue <> '';
      Cancelled := FRunCancelled;
      if FRunInputValue <> '' then begin
        Result := FRunInputValue[1];
        Delete(FRunInputValue, 1, 1);
        if FRunInputValue = '' then
          FRunWaitingForInput := False;
      end;
      if not HasInput and not Cancelled then begin
        FRunWaitingForInput := True;
        FRunInputReady.ResetEvent;
      end;
    finally
      LeaveCriticalSection(FRunLock);
    end;

    if HasInput then
      exit;
    if Cancelled then
      raise ETopazRuntimeError.Create(recKeyboardInterrupt, []);
    FRunInputReady.WaitFor(50);
  end;
end;

procedure TTopazXApplication.WriteTUIRunOutput(const AText: UnicodeString);
begin
  if AText = '' then
    exit;
  EnterCriticalSection(FRunLock);
  try
    FRunOutput += AText;
  finally
    LeaveCriticalSection(FRunLock);
  end;
end;

procedure TTopazXApplication.WriteTUIRunError(const AText: UnicodeString);
begin
  if AText = '' then
    exit;
  EnterCriticalSection(FRunLock);
  try
    FRunErrorOutput += AText;
  finally
    LeaveCriticalSection(FRunLock);
  end;
end;

procedure TTopazXApplication.ProcessRunConsole;
var
  OutputText, ErrorText, RunError: UnicodeString;
  DebugByteCodeSnapshot, DebugVariablesSnapshot, DebugCallStackSnapshot,
    DebugRuntimeSnapshot: UnicodeString;
  DebugInstructionLine: SizeInt;
  Active, WaitingForInput, Finished, RunSuccess: Boolean;
  ShowDebugSnapshot: Boolean;

  procedure AppendOutput(const AText: UnicodeString);
  var
    Position, SegmentStart, AvailableColumns, VisibleColumns: SizeInt;

    procedure AppendSegment(AStart, AEnd: SizeInt);
    var
      LineIndex, LineLength, Count: SizeInt;
    begin
      while AStart <= AEnd do begin
        LineIndex := TUI.RunMemo.LineCount - 1;
        LineLength := Length(TUI.RunMemo.Lines[LineIndex]);
        VisibleColumns := Max(1, TUI.RunMemo.OutputWidth);
        AvailableColumns := VisibleColumns - LineLength;
        if AvailableColumns <= 0 then begin
          TUI.RunMemo.AddLine('');
          continue;
        end;

        Count := Min(AvailableColumns, AEnd - AStart + 1);
        TUI.RunMemo.Lines[LineIndex] :=
          TUI.RunMemo.Lines[LineIndex] + Copy(AText, AStart, Count);
        Inc(AStart, Count);
        if AStart <= AEnd then
          TUI.RunMemo.AddLine('');
      end;
    end;
  begin
    SegmentStart := 1;
    Position := 1;
    while Position <= Length(AText) do begin
      if AText[Position] in [#10, #13] then begin
        AppendSegment(SegmentStart, Position - 1);
        if (AText[Position] = #13) and
          (Position < Length(AText)) and (AText[Position + 1] = #10) then
          Inc(Position);
        TUI.RunMemo.AddLine('');
        SegmentStart := Position + 1;
      end;
      Inc(Position);
    end;
    AppendSegment(SegmentStart, Length(AText));
    TUI.RunMemo.ScrollToBottom;
  end;
begin
  EnterCriticalSection(FRunLock);
  Active := FRunActive;
  OutputText := FRunOutput;
  FRunOutput := '';
  ErrorText := FRunErrorOutput;
  FRunErrorOutput := '';
  WaitingForInput := FRunWaitingForInput;
  Finished := FRunFinished;
  RunSuccess := FRunSuccess;
  RunError := FRunError;

  ShowDebugSnapshot := FDebugSnapshotPending;
  if ShowDebugSnapshot then begin
    DebugByteCodeSnapshot := FDebugByteCodeSnapshot;
    DebugVariablesSnapshot := FDebugVariablesSnapshot;
    DebugCallStackSnapshot := FDebugCallStackSnapshot;
    DebugRuntimeSnapshot := FDebugRuntimeSnapshot;
    DebugInstructionLine := FDebugInstructionLine;
    FDebugSnapshotPending := False;
  end else begin
    DebugByteCodeSnapshot := '';
    DebugVariablesSnapshot := '';
    DebugCallStackSnapshot := '';
    DebugRuntimeSnapshot := '';
    DebugInstructionLine := 0;
  end;
  LeaveCriticalSection(FRunLock);

  if not Active or not Assigned(TUI.RunWnd) or
    not Assigned(TUI.RunMemo) or not Assigned(TUI.RunInput) then
    exit;

  if ShowDebugSnapshot and Assigned(TUI.DebugWnd) then begin
    TUI.DebugWnd.UpdateSnapshot(DebugByteCodeSnapshot,
      DebugVariablesSnapshot, DebugCallStackSnapshot,
      DebugRuntimeSnapshot, DebugInstructionLine);
    TUI.DebugWnd.Visible := True;
    TUI.Terminal.Screen.Windows.Activate(TUI.DebugWnd);
  end;

  if OutputText <> '' then
    AppendOutput(ConsoleStripStyles(OutputText));
  if ErrorText <> '' then
    AddTUIMessage(ConsoleStripStyles(ErrorText), tmkError);
  if WaitingForInput and not Finished then begin
    if not TUI.RunInput.Visible then begin
      TUI.RunTerminal.SetInputVisible(True);
    end;
    if TUI.RunMemo.Focused then
      TUI.RunMemo.Focused := False;
    if not TUI.RunInput.Focused then
      TUI.RunInput.Focused := True;
  end else begin
    if TUI.RunInput.Focused then
      TUI.RunInput.Focused := False;
    if TUI.RunInput.Visible then
      TUI.RunTerminal.SetInputVisible(False);
  end;

  if not Finished then
    exit;

  if Assigned(FRunThread) then begin
    FRunThread.WaitFor;
    FreeAndNil(FRunThread);
  end;

  EnterCriticalSection(FRunLock);
  FRunActive := False;
  FRunWaitingForInput := False;
  FRunFinished := False;
  LeaveCriticalSection(FRunLock);
  TUI.RunWnd.Closable := True;
  TUI.Terminal.Actions.FindAction('Run.Pause').Caption :=
    TTUIStrings.Commands.Pause;

  if Assigned(TUI.DebugWnd) then
    TUI.DebugWnd.Closable := True;

  if (RunError <> '') and
    ((ErrorText = '') or
      (Pos(RunError, ConsoleStripStyles(ErrorText)) = 0)) then
    AddTUIMessage(ConsoleStripStyles(RunError), tmkError)
  else if RunSuccess then
    TUI.RunMemo.AddLine(TTUIStrings.Commands.RunCompleted);

  if (ErrorText <> '') or (RunError <> '') then
    TUI.MessagesMemo.ScrollToBottom;

  TUI.RunMemo.ScrollToBottom;
end;

procedure TTopazXApplication.ToggleTUIRunPause;
var
  Paused: Boolean;
begin
  EnterCriticalSection(FRunLock);
  try
    if not FRunActive or FRunFinished or FRunCancelled or
      not Assigned(FRunControlVM) then
      exit;
    FRunPaused := not FRunPaused;
    Paused := FRunPaused;
    if Paused then
      FRunControlVM.PauseExecution
    else
      FRunControlVM.ResumeExecution;
  finally
    LeaveCriticalSection(FRunLock);
  end;
  if Assigned(TUI.Terminal) then
    if Paused then
      TUI.Terminal.Actions.FindAction('Run.Pause').Caption :=
        TTUIStrings.Commands.Resume
    else
      TUI.Terminal.Actions.FindAction('Run.Pause').Caption :=
        TTUIStrings.Commands.Pause;
end;

function TTopazXApplication.CanControlTUIRun: Boolean;
begin
  EnterCriticalSection(FRunLock);
  try
    Result := FRunActive and not FRunFinished and not FRunCancelled;
  finally
    LeaveCriticalSection(FRunLock);
  end;
end;

procedure TTopazXApplication.StopTUIRun;
begin
  EnterCriticalSection(FRunLock);
  try
    if not FRunActive or FRunFinished then
      exit;
    FRunCancelled := True;
    FRunPaused := False;
    if Assigned(FRunControlVM) then
      FRunControlVM.StopExecution;
    FRunInputReady.SetEvent;
    FDebugCommandReady.SetEvent;
  finally
    LeaveCriticalSection(FRunLock);
  end;
  if Assigned(TUI.Terminal) then
    TUI.Terminal.Actions.FindAction('Run.Pause').Caption :=
      TTUIStrings.Commands.Pause;
end;

procedure TTopazXApplication.SubmitRunInput(const AValue: UnicodeString);
begin
  EnterCriticalSection(FRunLock);
  try
    if FRunActive then begin
      FRunOutput += AValue + LineEnding;
      FRunInputValue += AValue + #10;
      FRunInputReady.SetEvent;
    end;
  finally
    LeaveCriticalSection(FRunLock);
  end;
end;

procedure TTopazXApplication.ProcessTUIIdle(Sender: TObject);
const
  AutoSaveDelay = 2000;
var
  Editor: TTUIMultiScriptEditor;
  Script: TTUISourceCodeEditor;
  SaveLines: TStringList;
  CurrentText, TargetFileName: UnicodeString;
  i, LineIndex: SizeInt;
  CurrentTick: QWord;
begin
  {$ifdef Darwin}
  CheckSynchronize(0);
  {$endif}
  ProcessRunConsole;
  if not TUI.AutoSaveEnabled or not Assigned(TUI.SourceWnd) or
    (Length(TUI.SourceWnd.Children) = 0) or
    not (TUI.SourceWnd.Children[0] is TTUIMultiScriptEditor) then
      exit;

  Editor := TTUIMultiScriptEditor(TUI.SourceWnd.Children[0]);
  CurrentTick := GetTickCount64;
  if Length(TUI.AutoSaveStates) <> Editor.TabCount then
    SetLength(TUI.AutoSaveStates, Editor.TabCount);

  for i := 0 to Editor.TabCount - 1 do begin
    Script := Editor.Scripts[i];
    CurrentText := Script.Text;

    if TUI.AutoSaveStates[i].Editor <> Script then begin
      TUI.AutoSaveStates[i].Editor := Script;
      TUI.AutoSaveStates[i].LastText := CurrentText;
      if Script.Modified then
        TUI.AutoSaveStates[i].LastSavedText := ''
      else
        TUI.AutoSaveStates[i].LastSavedText := CurrentText;
      TUI.AutoSaveStates[i].LastChangeTick := CurrentTick;
    end;

    if not Script.Modified then begin
      TUI.AutoSaveStates[i].LastText := CurrentText;
      TUI.AutoSaveStates[i].LastSavedText := CurrentText;
      TUI.AutoSaveStates[i].LastChangeTick := CurrentTick;
      continue;
    end;

    if TUI.AutoSaveStates[i].LastText <> CurrentText then begin
      TUI.AutoSaveStates[i].LastText := CurrentText;
      TUI.AutoSaveStates[i].LastChangeTick := CurrentTick;
    end;
    if (CurrentText = TUI.AutoSaveStates[i].LastSavedText) or
      (CurrentTick - TUI.AutoSaveStates[i].LastChangeTick < AutoSaveDelay) or
      (Script.FileName = '') then
      continue;

    if TUI.AutoSaveMode = tasmOverwriteSource then
      TargetFileName := Script.FileName
    else
      TargetFileName := Script.FileName + '.autosave';

    TUI.AutoSaveStates[i].LastChangeTick := CurrentTick;
    try
      if TUI.AutoSaveMode = tasmOverwriteSource then
        Script.SaveToFile(TargetFileName)
      else begin
        SaveLines := TStringList.Create;
        try
          for LineIndex := 0 to Script.LineCount - 1 do
            SaveLines.Add(Script.Lines[LineIndex]);
          SaveLines.SaveToFile(TargetFileName);
        finally
          SaveLines.Free;
        end;
      end;
      TUI.AutoSaveStates[i].LastSavedText := CurrentText;
    except
      on E: Exception do
        AddTUIMessage(TopazMessage(tmAutosaveFailedFor, [TargetFileName, E.Message]), tmkError);
    end;
  end;
end;

procedure TTopazXApplication.ApplyTUISettings;
var
  Editor: TTUIMultiScriptEditor;
  i: SizeInt;
  NewAutoSaveMode: TTUIAutoSaveMode;
begin
  if (TUI.SettingsTheme.SelectedIndex >= Ord(Low(TTUIThemeKind))) and
    (TUI.SettingsTheme.SelectedIndex <= Ord(High(TTUIThemeKind))) then begin
    TUI.ThemeKind := TTUIThemeKind(TUI.SettingsTheme.SelectedIndex);
    TUI.Terminal.Theme := TUITheme(TUI.ThemeKind);
  end;

  TUI.ShowLineNumbers := TUI.SettingsShowLineNumbers.Checked;
  TUI.ShowSyntaxHighlighting := TUI.SettingsShowSyntaxHighlighting.Checked;
  TUI.ShowStatusBar := TUI.SettingsShowStatusBar.Checked;
  TUI.ShowBorderButtons := TUI.SettingsShowBorderButtons.Checked;
  TUI.ConfirmModifiedClose := TUI.SettingsConfirmModifiedClose.Checked;
  TUI.AutoSaveEnabled := TUI.SettingsAutoSaveEnabled.Checked;
  if TUI.SettingsAutoSaveRecovery.Checked then
    NewAutoSaveMode := tasmRecoveryCopy
  else
    NewAutoSaveMode := tasmOverwriteSource;
  if TUI.AutoSaveMode <> NewAutoSaveMode then begin
    TUI.AutoSaveMode := NewAutoSaveMode;
    for i := 0 to High(TUI.AutoSaveStates) do begin
      TUI.AutoSaveStates[i].LastSavedText := '';
      TUI.AutoSaveStates[i].LastChangeTick := GetTickCount64;
    end;
  end;
  TUI.Terminal.Screen.MainMenu.KeyboardEnabled :=
    TUI.SettingsKeyboardMenu.Checked;
  TUI.KeyboardMenuEnabled := TUI.SettingsKeyboardMenu.Checked;
  for i := 0 to High(TUI.Terminal.Screen.Windows.Windows) do
    TUI.Terminal.Screen.Windows.Windows[i].ShowBorderButtons :=
      TUI.ShowBorderButtons;

  if Assigned(TUI.SourceWnd) and (Length(TUI.SourceWnd.Children) > 0) and
    (TUI.SourceWnd.Children[0] is TTUIMultiScriptEditor) then begin
    Editor := TTUIMultiScriptEditor(TUI.SourceWnd.Children[0]);
    for i := 0 to Editor.TabCount - 1 do
      begin
        Editor.Scripts[i].ShowLineNumbers := TUI.ShowLineNumbers;
        Editor.Scripts[i].ShowSyntaxHighlighting :=
          TUI.ShowSyntaxHighlighting;
        Editor.Scripts[i].ShowStatusBar := TUI.ShowStatusBar;
      end;
  end;

  case TUI.SettingsLanguage.SelectedIndex of
    0: Language := 'en';
    1: Language := 'pl';
    2: Language := 'auto';
  else
    exit;
  end;

  TranslateErrorsRes(Language);
  if Assigned(TUI.MessagesClearButton) then
    TUI.MessagesClearButton.Caption := TTUIStrings.Edit.ClearMessages;
  if Assigned(TUI.MessagesCopyButton) then
    TUI.MessagesCopyButton.Caption := TTUIStrings.Edit.CopyMessages;
  with TUI.Terminal.Actions do begin
    FindAction('File').Caption := TTUIStrings.MenuBar.&File;
    FindAction('Edit').Caption := TTUIStrings.MenuBar.Edit;
    FindAction('RunMenu').Caption := TTUIStrings.MenuBar.Run;
    FindAction('View').Caption := TTUIStrings.MenuBar.View;
    FindAction('Window').Caption := TTUIStrings.MenuBar.Window;
    FindAction('Help').Caption := TTUIStrings.MenuBar.Help;

    FindAction('File.NewModule').Caption := TTUIStrings.&File.NewModule;
    FindAction('File.Save').Caption := TTUIStrings.&File.Save;
    FindAction('File.SaveAs').Caption := TTUIStrings.&File.SaveAs;
    FindAction('File.SaveAll').Caption := TTUIStrings.&File.SaveAll;
    FindAction('File.Open').Caption := TTUIStrings.&File.Open;
    FindAction('File.Settings').Caption := TTUIStrings.&File.Settings;
    FindAction('File.Exit').Caption := TTUIStrings.&File.&Exit;
    FindAction('Edit.Copy').Caption := TTUIStrings.Edit.Copy;
    FindAction('Edit.Cut').Caption := TTUIStrings.Edit.Cut;
    FindAction('Edit.Paste').Caption := TTUIStrings.Edit.Paste;
    FindAction('Edit.Delete').Caption := TTUIStrings.Edit.Delete;
    FindAction('Edit.SelectAll').Caption := TTUIStrings.Edit.SelectAll;
    FindAction('Edit.Find').Caption := TTUIStrings.Edit.Find;
    FindAction('Edit.Replace').Caption := TTUIStrings.Edit.Replace;
    FindAction('Edit.FindNext').Caption := TTUIStrings.Edit.FindNext;
    FindAction('Edit.Indent').Caption := TTUIStrings.Edit.Indent;
    FindAction('Edit.Outdent').Caption := TTUIStrings.Edit.Outdent;
    FindAction('Run.Run').Caption := TTUIStrings.Commands.Run;
    FindAction('Run.ToCursor').Caption := TTUIStrings.Commands.RunToCursor;
    FindAction('Run.Debug').Caption := TTUIStrings.Commands.Debug;
    if FRunPaused then
      FindAction('Run.Pause').Caption := TTUIStrings.Commands.Resume
    else
      FindAction('Run.Pause').Caption := TTUIStrings.Commands.Pause;
    FindAction('Run.Stop').Caption := TTUIStrings.Commands.Stop;
    FindAction('View.Messages').Caption := TTUIStrings.Commands.MessagesPanel;
    FindAction('Window.Cascade').Caption := TTUIStrings.Commands.CascadeWindows;
    FindAction('Window.Minimize').Caption := TTUIStrings.Commands.MinimizeWindow;
    FindAction('Window.MaximizeRestore').Caption :=
      TTUIStrings.Commands.MaximizeRestoreWindow;
    FindAction('Window.Next').Caption := TTUIStrings.Commands.NextWindow;
    FindAction('Window.Previous').Caption := TTUIStrings.Commands.PreviousWindow;
    FindAction('Window.RestoreMinimized').Caption :=
      TTUIStrings.Commands.RestoreMinimizedWindows;
    FindAction('Help.About').Caption := TTUIStrings.Commands.About;
  end;
  TUI.SourceWnd.Title := TTUIStrings.Windows.Editor;
  TUI.MessagesWnd.Title := TTUIStrings.Windows.Messages;
  if Assigned(TUI.RunWnd) then
    TUI.RunWnd.Title := TTUIStrings.Windows.Output;
  if Assigned(TUI.DebugWnd) then
    TUI.DebugWnd.UpdateCaptions;
  CloseTUISettings;
  try
    SaveTUISettings;
  except
    on E: Exception do
      AddTUIMessage(TopazMessage(tmUnableToSaveSettings, [E.Message]), tmkError);
  end;
end;

procedure TTopazXApplication.CloseTUISettings;
begin
  TUI.SettingsWnd.Close;
end;

procedure TTopazXApplication.RestoreTUISettingsFocus;
var
  Component: TTUIComponent;
begin
  Component := TUI.SettingsPreviousFocus;
  while Assigned(Component) and not (Component is TTUIWindow) do
    Component := Component.Parent;
  if Assigned(TUI.SettingsPreviousFocus) and Assigned(Component) and
    (TTUIWindow(Component) = TUI.Terminal.Screen.Windows.ActiveWindow) then
    TUI.SettingsPreviousFocus.Focused := True;
  TUI.SettingsPreviousFocus := nil;
end;

constructor TTopazXApplication.Create(TheOwner: TComponent);
var
  Pom: String;
  SS: TStringStream;
  i: SizeInt;
begin
  inherited Create(TheOwner);

  InitCriticalSection(FRunLock);
  FRunInputReady := TEvent.Create(nil, True, False, '');
  FDebugCommandReady := TEvent.Create(nil, True, False, '');
  FRunThread := nil;
  FRunControlVM := nil;
  FRunActive := False;
  FRunFinished := False;
  FRunWaitingForInput := False;
  FRunCancelled := False;
  FRunPaused := False;

  IsConsole := true;
  CaseSensitiveOptions := false;
  StopOnException := false;
  TUI.Enabled := HasOption('tui');
  Interactive := HasOption('i', 'interactive') or TUI.Enabled;
  DisasmFile := '';
  Language := Trim(GetOptionValue('l', 'language')){%H-}.DeQuotedString;
  if Language = '' then
    Language := 'auto';

  if HasOption('virtual-terminal') then
    TerminalVirtualProcessing := true;

  TUI.Terminal := nil;
  TUI.ThemeKind := ttkLight;
  TUI.ShowLineNumbers := True;
  TUI.ShowSyntaxHighlighting := True;
  TUI.ShowStatusBar := True;
  TUI.AutoSaveEnabled := False;
  TUI.AutoSaveMode := tasmOverwriteSource;
  TUI.AutoSaveStates := nil;
  TUI.ShowBorderButtons := True;
  TUI.KeyboardMenuEnabled := True;
  TUI.ConfirmModifiedClose := True;
  FSettingsFileName := IncludeTrailingPathDelimiter(GetAppConfigDir(False)) +
    'topazx.ini';
  LoadTUISettings;
  TranslateErrorsRes(Language);
  if HasOption('l', 'language') and not TopazTranslationLoaded and
    not IsBuiltInLanguage(Language) then
      ConsoleErrorLine(TopazMessage(tmCannotLoadTranslation, [Language]), '');
  TUI.SourceWnd := nil;
  TUI.MessagesWnd := nil;
  TUI.RunWnd := nil;
  TUI.RunTerminal := nil;
  TUI.RunMemo := nil;
  TUI.RunInput := nil;
  TUI.DebugWnd := nil;
  TUI.MessagesMemo := nil;
  TUI.EditorPopupMenu := nil;
  TUI.LastSearchText := '';
  TUI.MessagesClearButton := nil;
  TUI.MessagesCopyButton := nil;
  TUI.SettingsWnd := nil;
  TUI.SettingsLanguage := nil;
  TUI.SettingsTheme := nil;
  TUI.SettingsShowLineNumbers := nil;
  TUI.SettingsShowSyntaxHighlighting := nil;
  TUI.SettingsShowStatusBar := nil;
  TUI.SettingsShowBorderButtons := nil;
  TUI.SettingsKeyboardMenu := nil;
  TUI.SettingsConfirmModifiedClose := nil;
  TUI.SettingsAutoSaveEnabled := nil;
  TUI.SettingsAutoSaveOverwrite := nil;
  TUI.SettingsAutoSaveRecovery := nil;
  TUI.SettingsPreviousFocus := nil;
  TUI.ConfirmWindow := nil;
  TUI.ClosingEditor := nil;
  TUI.ClosingTabIndex := -1;

  if TUI.Enabled then begin
    TUI.Terminal := TTUITerminal.Create;
    TUI.Terminal.Theme := TUITheme(TUI.ThemeKind);
    TUI.Terminal.OnIdle := @ProcessTUIIdle;
    SetupTUI;

    for i := 0 to High(TUI.Terminal.Screen.Windows.Windows) do
      TUI.Terminal.Screen.Windows.Windows[i].ShowBorderButtons :=
        TUI.ShowBorderButtons;
  end;

  VM := TTopazXVirtualMachine.Create;

  if Interactive and TUI.Enabled then
    VM.OnWarning := @CUIVMWarningEvent
  else
    VM.OnWarning := @VMWarningEvent;

  case LowerCase(GetOptionValue('v', 'verbosity')) of
    's', 'silent':
      VM.Verbosity := vmvSilent;
    'm', 'moderate':
      VM.Verbosity := vmvModerate;
    'l', 'loud':
      VM.Verbosity := vmvLoud;
  end;

  Pom := Trim(GetOptionValue('p', 'packages')).DeQuotedString;
  if (Pom <> '') and DirectoryExists(Pom) then
    VM.Packages.Path := TTopazSourceString(Pom);
  Pom := Trim(GetOptionValue('package-set')).DeQuotedString;
  if Pom <> '' then
    try
      VM.Packages.LoadCompressedSet(TTopazSourceString(Pom));
    except
      on E: ETopazError do begin
        WriteLn(StdErr, E.ToString);
        Halt(1);
      end;
    end;
  VM.Packages.UpdatePackages;

  if HasOption('app-name') then
    TopazDefaultApplicationName := UTF8Decode(Trim(GetOptionValue('app-name')).DeQuotedString);

  case GetOptionValue('O', 'optimization-level').Trim of
    '0': VM.OptimizationLevel := tlO0;
    '1': VM.OptimizationLevel := tlO1;
    '2': VM.OptimizationLevel := tlO2;
    '3': VM.OptimizationLevel := tlO3;
    '4': VM.OptimizationLevel := tlO4;
  end;

  if HasOption('d', 'disassemble') then begin
    VM.OnByteCodeEmitted := @VMByteCodeEmittedEvent;

    if Interactive and TUI.Enabled then
      VM.OnByteCodeEmitted := @CUIVMByteCodeEmittedEvent
    else begin
      DisasmFile := Trim(GetOptionValue('d', 'disassemble')){%H-}.DeQuotedString;

      if FileExists(DisasmFile) then
      try
        SS := TStringStream.Create();
        try
          SS.LoadFromFile(DisasmFile);
          SS.Clear;
          SS.SaveToFile(DisasmFile);
        finally
          SS.Free;
        end;
      except
      end;
    end;
  end;

  {$if defined(DEBUG)}
  if FileExists(Location + 'heapinfo.txt') and not DeleteFile(Location + 'heapinfo.txt') then
    SetHeapTraceOutput(Location + 'heapinfo-' + IntToStr(GetProcessID) + '.txt')
  else
    SetHeapTraceOutput(Location + 'heapinfo.txt');
  {$endif}
end;

destructor TTopazXApplication.Destroy;
begin
  if Assigned(FRunThread) then begin
    EnterCriticalSection(FRunLock);
    FRunCancelled := True;
    if Assigned(FRunControlVM) then
      FRunControlVM.StopExecution;
    LeaveCriticalSection(FRunLock);
    FRunInputReady.SetEvent;
    FDebugCommandReady.SetEvent;
    FRunThread.WaitFor;
    FreeAndNil(FRunThread);
  end;
  if Assigned(TUI.Terminal) then
    FreeAndNil(TUI.EditorPopupMenu);
  if Assigned(TUI.Terminal) then
    TUI.Terminal.Free;

  ResetTopazApplication;
  VM.Free;
  FDebugCommandReady.Free;
  FRunInputReady.Free;
  DoneCriticalSection(FRunLock);

  inherited Destroy;
end;

procedure TTopazXApplication.HandleException(Sender: TObject);
var
  Buf: ShortString;
begin
  if VM.Verbosity = vmvSilent then
    exit;

  if not (ExceptObject is Exception) then begin
    SetLength(Buf, ExceptionErrorMessage(ExceptObject, ExceptAddr, @Buf[1], 255));
    if TUI.Enabled then
      AddTUIMessage(UnicodeFormat(TopazOtherErrorName + ' (%s): ' + '%s',
        [ExceptObject.ClassName, Buf]), tmkError)
    else
      ConsoleErrorLine(UnicodeFormat(TopazOtherErrorName + ' (%s): ' + '%s',
        [ExceptObject.ClassName, Buf]), ConsoleRGB(255, 0, 0));
  end else
    inherited HandleException(Sender);
end;

procedure TTopazXApplication.ShowException(E: Exception);
var
  MessageText: UnicodeString;
begin
  if E is ETopazExit then begin
    Terminate(ETopazExit(E).Code);
    exit;
  end;

  if VM.Verbosity = vmvSilent then exit;

  if E is ETopazError then
    MessageText := ETopazError(E).ToString
  else
    MessageText := UnicodeFormat(TopazOtherErrorName + ': ' + '%s',
      [StringReplace(E.ToString, LineEnding, ' ', [rfReplaceAll])]);
  if TUI.Enabled then
    AddTUIMessage(MessageText, tmkError)
  else
    ConsoleErrorLine(MessageText, ConsoleRGB(255, 0, 0));
end;

{$ifdef Unix}
const
  LC_ALL = 6;
procedure setlocale(cat: integer; p: PAnsiChar); cdecl; external clib;
{$endif}

function RunStandalone: Boolean;
var
  MainFile, PackagesDir, Optimization, AppName: String;
  AppVM: TTopazXVirtualMachine;
  I: SizeInt;
begin
  Result := False;
  try
    if not TopazStandaloneUnpack(MainFile, PackagesDir, Optimization, AppName) then
      exit;
    TopazDefaultApplicationName := UTF8Decode(AppName);
    Result := True;

    SetLength(TopazArguments, ParamCount + 1);
    TopazArguments[0] := UnicodeString(MainFile);
    for I := 1 to ParamCount do
      TopazArguments[I] := {%H-}ParamStr(I);

    TranslateErrorsRes('auto');
    AppVM := TTopazXVirtualMachine.Create;
    try
      AppVM.OnWarning := @VMWarningEvent;
      AppVM.Packages.Path := TTopazSourceString(PackagesDir);
      AppVM.Packages.UpdatePackages;
      case Optimization of
        '0': AppVM.OptimizationLevel := tlO0;
        '1': AppVM.OptimizationLevel := tlO1;
        '2': AppVM.OptimizationLevel := tlO2;
        '3': AppVM.OptimizationLevel := tlO3;
        '4': AppVM.OptimizationLevel := tlO4;
      end;
      AppVM.RunFromFile(UnicodeString(MainFile));
      if AppVM.LastError.Occured then begin
        if AppVM.LastError.Kind = ETopazExit then
          ExitCode := AppVM.LastError.Code
        else begin
          ConsoleErrorLine(AppVM.LastError.Message, '');
          ExitCode := 1;
        end;
      end;
    finally
      AppVM.Free;
    end;
  except
    on E: Exception do begin
      Result := True;
      ConsoleErrorLine(UnicodeString(E.Message), '');
      ExitCode := 1;
    end;
  end;
end;

function BuildStandalone: Boolean;
var
  Input, Output, PackagesDir, Stub, Target, Argument: String;
  I: SizeInt;

  function ValueOf(const AName: String; var AValue: String): Boolean;
  begin
    Result := SameText(Copy(Argument, 1, Length(AName) + 3), '--' + AName + '=');
    if Result then
      AValue := Copy(Argument, Length(AName) + 4, MaxInt);
  end;

begin
  Input := '';
  Output := '';
  Stub := '';
  Target := '';
  PackagesDir := '';
  for I := 1 to ParamCount do begin
    Argument := ParamStr(I);
    if (Argument = '-p') or SameText(Argument, '--packages') then
      PackagesDir := ParamStr(I + 1)
    else if not ValueOf('build', Input) and not ValueOf('build-output', Output) and
      not ValueOf('build-stub', Stub) and not ValueOf('build-target', Target) then
        ValueOf('packages', PackagesDir);
  end;
  Result := Input <> '';
  if not Result then
    exit;
  if PackagesDir = '' then
    PackagesDir := ExpandFileName(TOPAZ_DEFAULT_PACKAGES_PATH);
  try
    ConsoleWriteLine(UnicodeString(TopazStandaloneBuild(Input, Output, PackagesDir, Stub, Target)));
  except
    on E: Exception do begin
      ConsoleErrorLine(UnicodeString(E.Message), '');
      ExitCode := 1;
    end;
  end;
end;

begin
  {$ifdef Windows}
  try
    if TopazUIHandleTaskCommandLine then
      Halt(0);
  except
    on E: Exception do begin
      MessageBoxW(0, PWideChar(TopazUTF8Decode(E.Message)),
        'Topaz application task', MB_OK or MB_ICONERROR);
      Halt(1);
    end;
  end;
  SetConsoleTitle(PChar('Topaz ' + '%d.%d'.Format([TOPAZ_MAJOR, TOPAZ_MINOR])));

  OldConsoleEncoding := GetConsoleOutputCP;
  SetConsoleOutputCP(CP_UTF16);
  {$endif}
  {$ifdef Unix}
  setlocale(LC_ALL, '');
  {$endif}

  if RunStandalone or BuildStandalone then
    exit;

  TUIActions := TTUIActions.Create;

  Application := TTopazXApplication.Create(nil);
  try
    if Application.HasOption('w', 'version') then
      ConsoleWriteLine(TopazVersionText)
    else if Application.HasOption('?') or Application.HasOption('h', 'help') then
      ConsoleWriteLine(TopazHelpText)
    else begin
      if Application.Interactive then
        ConsoleWriteLine(TopazVersionText);

      Application.Title := 'Topaz';
      Application.Run;
    end;
  finally
    Application.Free;
    TUIActions.Free;
  end;

  {$ifdef Windows}
  SetConsoleOutputCP(OldConsoleEncoding);
  {$endif}

  {$ifdef DEBUG_STOP}
  ConsoleReadChar;
  {$endif}
end.
