{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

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
  {$endif}
  Classes, SysUtils, CustApp, Math,
  Topaz.SourceUtils, Topaz.ErrorCodes, Topaz.NativesAPI, Topaz.TUI, Topaz.UI,
  Topaz.ByteCode.Interpreter, Topaz.ByteCode.Types;

{$R *.res}

type

  { TTopazXApplication }

  TTopazXApplication = class(TCustomApplication)
  protected
    VM: TTopazXVirtualMachine;
    UserCode, UserInput: TTopazSourceString;
    Interactive: Boolean;
    TUIEnabled: Boolean;
    TUITerminal: TTUITerminal;
    TUISourceWnd: TTUIWindow;
    DisasmFile: TTopazSourceString;

    procedure DoRun; override;
    procedure SetupTUI;
  public
    constructor Create(TheOwner: TComponent); override;
    destructor Destroy; override;

    procedure HandleException(Sender: TObject); override;
    procedure ShowException(E: Exception); override;
  end;

var
  Application: TTopazXApplication;
  {$ifdef Windows} OldConsoleEncoding: TSystemCodePage; {$endif}

{$i inc/topazx.actions.inc}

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
begin
  //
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
  //
  ARun := True;
end;

{ TTopazXApplication }

procedure TTopazXApplication.DoRun;
var
  Txt: UnicodeString;
  InputEnd: 0..2 = 0;
begin
  if Interactive then begin
    {$ifdef Darwin}
    if IsTopazApplicationInitialized then
      TopazApplication^.UpdateEvents;
    {$endif}

    if TUIEnabled then begin
      TUITerminal.Start;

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
      else if not VM.RunFromFile(Txt) and (VM.LastError.Code = -2) then
        raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty, TTopazSourcePosition.Empty, secReadFile, [TopazArguments{%H-}[0]]);
    finally
      if VM.LastError.Occured and (VM.LastError.Kind = ETopazExit) then
        Terminate(VM.LastError.Code)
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
    with TUITerminal.Actions do begin
      AddAction(TTUIAction.Create(TTUIStrings.&File.NewModule, 'File.NewModule', @ActionFileNewModule, KeyToShortcut(Ord('N'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}])));
      AddAction(TTUIAction.Create(TTUIStrings.&File.NewPackage, 'File.NewPackage', nil, KeyToShortcut(Ord('N'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}, ssShift])));
      AddAction(TTUIAction.Create(TTUIStrings.&File.Save, 'File.Save', nil, KeyToShortcut(Ord('S'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}])));
      AddAction(TTUIAction.Create(TTUIStrings.&File.SaveAs, 'File.SaveAs', nil, KeyToShortcut(Ord('S'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}, ssShift])));
      AddAction(TTUIAction.Create(TTUIStrings.&File.SaveAll, 'File.SaveAll', nil, KeyToShortcut(Ord('S'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}, ssAlt])));
      AddAction(TTUIAction.Create(TTUIStrings.&File.Open, 'File.Open', nil, KeyToShortcut(Ord('O'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}])));
      AddAction(TTUIAction.Create(TTUIStrings.&File.OpenRecent, 'File.OpenRecent', nil, KeyToShortcut(Ord('O'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}, ssAlt])));
      AddAction(TTUIAction.Create(TTUIStrings.&File.Settings, 'File.Settings', nil, KeyToShortcut(Ord('U'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}])));
      AddAction(TTUIAction.Create(TTUIStrings.&File.&Exit, 'File.Exit', @ActionFileExit, KeyToShortcut($79, [])));

      AddAction(TTUIAction.Create(TTUIStrings.Edit.Undo, 'Edit.Undo', nil, KeyToShortcut(Ord('Z'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}])));
      AddAction(TTUIAction.Create(TTUIStrings.Edit.Redo, 'Edit.Redo', nil, KeyToShortcut(Ord('Y'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}])));
      AddAction(TTUIAction.Create(TTUIStrings.Edit.Copy, 'Edit.Copy', nil, KeyToShortcut(Ord('C'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}])));
      AddAction(TTUIAction.Create(TTUIStrings.Edit.Cut, 'Edit.Cut', nil, KeyToShortcut(Ord('X'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}])));
      AddAction(TTUIAction.Create(TTUIStrings.Edit.Paste, 'Edit.Paste', nil, KeyToShortcut(Ord('V'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}])));
      AddAction(TTUIAction.Create(TTUIStrings.Edit.Delete, 'Edit.Delete', nil, KeyToShortcut($2E, [])));
      AddAction(TTUIAction.Create(TTUIStrings.Edit.SelectAll, 'Edit.SelectAll', nil, KeyToShortcut(Ord('A'), [{$ifdef Darwin}ssMeta{$else}ssCtrl{$endif}])));
    end;
  end;

  procedure SetupMainMenu;
  begin
    MI := TTUIMenuItem.Create(nil, TUITerminal.Actions.AddAction(TTUIAction.Create(TTUIStrings.MenuBar.&File, 'File')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUITerminal.Actions.FindAction('File.NewModule')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUITerminal.Actions.FindAction('File.NewPackage')));
    MI.SubItems.Add(TTUIMenuItem.CreateSeparator(MI));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUITerminal.Actions.FindAction('File.Save')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUITerminal.Actions.FindAction('File.SaveAs')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUITerminal.Actions.FindAction('File.SaveAll')));
    MI.SubItems.Add(TTUIMenuItem.CreateSeparator(MI));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUITerminal.Actions.FindAction('File.Open')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUITerminal.Actions.FindAction('File.OpenRecent')));
    MI.SubItems.Add(TTUIMenuItem.CreateSeparator(MI));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUITerminal.Actions.FindAction('File.Settings')));
    MI.SubItems.Add(TTUIMenuItem.CreateSeparator(MI));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUITerminal.Actions.FindAction('File.Exit')));
    TUITerminal.Screen.MainMenu.Items.Add(MI);

    MI := TTUIMenuItem.Create(nil, TUITerminal.Actions.AddAction(TTUIAction.Create(TTUIStrings.MenuBar.Edit, 'Edit')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUITerminal.Actions.FindAction('Edit.Undo')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUITerminal.Actions.FindAction('Edit.Redo')));
    MI.SubItems.Add(TTUIMenuItem.CreateSeparator(MI));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUITerminal.Actions.FindAction('Edit.Copy')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUITerminal.Actions.FindAction('Edit.Cut')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUITerminal.Actions.FindAction('Edit.Paste')));
    MI.SubItems.Add(TTUIMenuItem.CreateSeparator(MI));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUITerminal.Actions.FindAction('Edit.Delete')));
    MI.SubItems.Add(TTUIMenuItem.Create(MI, TUITerminal.Actions.FindAction('Edit.SelectAll')));
    TUITerminal.Screen.MainMenu.Items.Add(MI);

    MI := TTUIMenuItem.Create(nil, TUITerminal.Actions.AddAction(TTUIAction.Create(TTUIStrings.MenuBar.Code, 'Code')));
    TUITerminal.Screen.MainMenu.Items.Add(MI);

    MI := TTUIMenuItem.Create(nil, TUITerminal.Actions.AddAction(TTUIAction.Create(TTUIStrings.MenuBar.Build, 'Build')));
    TUITerminal.Screen.MainMenu.Items.Add(MI);

    MI := TTUIMenuItem.Create(nil, TUITerminal.Actions.AddAction(TTUIAction.Create(TTUIStrings.MenuBar.View, 'View')));
    TUITerminal.Screen.MainMenu.Items.Add(MI);

    MI := TTUIMenuItem.Create(nil, TUITerminal.Actions.AddAction(TTUIAction.Create(TTUIStrings.MenuBar.Window, 'Window')));
    TUITerminal.Screen.MainMenu.Items.Add(MI);

    MI := TTUIMenuItem.Create(nil, TUITerminal.Actions.AddAction(TTUIAction.Create(TTUIStrings.MenuBar.Help, 'Help')));
    TUITerminal.Screen.MainMenu.Items.Add(MI);
  end;

  procedure SetupEditor;
  var
    Edt: TTUIMultiScriptEditor;
  begin
    TUISourceWnd := TTUIWindow.Create(TUITerminal, 'Source Code Editor');
    TUISourceWnd.Resizable := True;

    Edt := TTUIMultiScriptEditor.Create(TUITerminal);
    Edt.ClosableTabs := True;
    Edt.ShowAddButton := True;
    Edt.OnAddTab := @TUIActions.FileNewModule;
    TUISourceWnd.AddControl(Edt);

    TUITerminal.Screen.Windows.Add(TUISourceWnd);
  end;

begin
  //TUITerminal.Theme := TUIThemeDark;

  SetupActions;

  SetupMainMenu;
  SetupEditor;

end;

constructor TTopazXApplication.Create(TheOwner: TComponent);
var
  Pom: String;
  SS: TStringStream;
begin
  inherited Create(TheOwner);

  IsConsole := true;
  CaseSensitiveOptions := false;
  StopOnException := false;
  Interactive := HasOption('i', 'interactive');
  DisasmFile := '';

  if HasOption('virtual-terminal') then
    TerminalVirtualProcessing := true;

  TUIEnabled := HasOption('tui');
  TUITerminal := nil;

  if TUIEnabled then begin
    TUITerminal := TTUITerminal.Create;
    SetupTUI;
  end;

  VM := TTopazXVirtualMachine.Create;

  if Interactive and TUIEnabled then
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
    VM.Packages.LoadCompressedSet(TTopazSourceString(Pom));
  VM.Packages.UpdatePackages;

  case GetOptionValue('O', 'optimization-level').Trim of
    '0': VM.OptimizationLevel := tlO0;
    '1': VM.OptimizationLevel := tlO1;
    '2': VM.OptimizationLevel := tlO2;
    '3': VM.OptimizationLevel := tlO3;
    '4': VM.OptimizationLevel := tlO4;
  end;

  if HasOption('d', 'disassemble') then begin
    VM.OnByteCodeEmitted := @VMByteCodeEmittedEvent;

    if Interactive and TUIEnabled then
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

  Pom := Trim(GetOptionValue('l', 'language')).DeQuotedString;
  if Pom <> '' then
    TranslateErrorsRes(Pom{%H-});

  {$if defined(DEBUG)}
  if FileExists(Location + 'heapinfo.txt') then
    DeleteFile(Location + 'heapinfo.txt');
  SetHeapTraceOutput(Location + 'heapinfo.txt');
  {$endif}
end;

destructor TTopazXApplication.Destroy;
begin
  if Assigned(TUITerminal) then
    TUITerminal.Free;

  VM.Free;

  inherited Destroy;
end;

procedure TTopazXApplication.HandleException(Sender: TObject);
var
  Buf: ShortString;
begin
  if VM.Verbosity = vmvSilent then exit;

  if not (ExceptObject is Exception) then begin
    SetLength(Buf, ExceptionErrorMessage(ExceptObject, ExceptAddr, @Buf[1], 255));
    ConsoleErrorLine(UnicodeFormat(TopazOtherErrorName + ' (%s): ' + '%s', [ExceptObject.ClassName, Buf]), ConsoleRGB(255, 0, 0));
  end else
    inherited HandleException(Sender);
end;

procedure TTopazXApplication.ShowException(E: Exception);
begin
  if VM.Verbosity = vmvSilent then exit;

  if E is ETopazError then
    ConsoleErrorLine(ETopazError(E).ToString, ConsoleRGB(255, 0, 0))
  else
    ConsoleErrorLine(UnicodeFormat(TopazOtherErrorName + ': ' + '%s', [StringReplace(E.ToString, LineEnding, ' ', [rfReplaceAll])]), ConsoleRGB(255, 0, 0));
end;

{$ifdef Unix}
const
  LC_ALL = 6;
procedure setlocale(cat: integer; p: PAnsiChar); cdecl; external clib;
{$endif}

begin
  {$ifdef Windows}
  SetConsoleTitle(PChar('Topaz ' + '%d.%d'.Format([TOPAZ_MAJOR, TOPAZ_MINOR])));

  OldConsoleEncoding := GetConsoleOutputCP;
  SetConsoleOutputCP(CP_UTF16);
  {$endif}
  {$ifdef Unix}
  setlocale(LC_ALL, '');
  {$endif}

  TUIActions := TTUIActions.Create;

  //with TopazApplication^ do begin
  //  with CreateWindow(nil)^ do begin
  //    //Titlebar.Buttons := [];
  //    //Titlebar.Visible := False;
  //    Titlebar.Title := 'Zażółć gęślą jaźń';
  //    //Resizeable := False;
  //    //Focusable := False;
  //    Topmost := True;
  //    //Base.Box.Padding.Top := 20;
  //    //Border.Style := wbsDialog;
  //    //Border.Color := $FA00AA55;
  //    //Border.Color := 0;
  //    Color := $ffffff22;
  //    //Opacity := 250;
  //    //Effects := [weBlur, weDark, weBackdrop];
  //    //Effects += [weTaskbarInvisible];
  //    Base.TouchMode := etmAdvanced;
  //    Update(wupAll);
  //    Center();
  //    Show;
  //
  //    Animations.Animate(@Base.Box.Top, 1, 400, 1.5, TTopazUIAnimationCubicBezier.EaseInOut).SetRedrawProc(@UpdateBounds);
  //    //Animations.Animate(@Base.Box.Width, 100, 600, 1.5, TTopazUIAnimationCubicBezier.EaseIn).SetRedrawProc(@UpdateBounds);
  //    //Animations.Animate(@Base.Box.Height, 100, 300, 2, TTopazUIAnimationCubicBezier.EaseInOut).SetRedrawProc(@UpdateBounds);
  //  end;
  //
  //  Run;
  //end;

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

