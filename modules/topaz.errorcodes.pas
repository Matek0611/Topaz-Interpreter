{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Error Codes And Their Descriptions
}

unit Topaz.ErrorCodes;

{$codepage utf8}
{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, gettext, Topaz.Translations;

type

  TTopazSyntaxErrorCode = (
    secUnknown, secCustom,
    secReadFile,
    secIllegalChar, secIllegalQualifier, secIllegalExpression,
    secExpected,
    secInvalidNumber, secInvalidNumberSeparator, secInvalidAssignment,
    secInvalidEscape, secInvalidCodePoint, secInvalidInline,
    secInvalidTypeDeclaration, secInvalidMethodDeclaration,
    secDirectiveExists, secDuplicateIdentifier, secIdentifierNotFound,
    secAbstractBody, secReservedName, secOutsideLoop,
    secUnsupportedNativeType, secUnsupportedNativeArch,
    secInvalidPreprocessor, secRegistersOverflow, secMaxArguments,
    secFuncNotReturn, secLocalsLimit
  );

  TTopazRuntimeErrorCode = (
    recUnknown, recInvalidOperation, recAccessViolation,
    recKeyboardInterrupt, recEnterCS, recInvalidObject,
    recVirtualMemory, recExecMemory, recKernel,
    recUnknownIdentifier, recExistingElement, recIncompatibileTypes,
    recInvalidMember,
    recConstantAssigned, recInvalidUnary, recInvalidBinary, recInvalidLocalParam,
    recArgumentStackOverflow,
    recInvalidFunctionCall, recFunctionCall, recFunctionCallInside, recInvalidTypeCast,
    recInvalidPackage, recInvalidPackageSource, recPackageLoaded, recIncompatibilePackage,
    recModuleNotFound, recModuleFileNotFound, recModuleImportFailed, recSourceReadFailed,
    recValueOutOfRange, recMissingArguments, recValueExpected,
    recPackageSetNotFound, recPackageSetInvalid, recPackageSetUnsafe,
    recPackageRequirementMissing, recPackageRequirementVersion
  );

  TTopazWarningCode = (
    wcUnknown, wcNotification,
    wcBigPtrSize
  );

  { TTopazTUIStrings }

  TTUIStrings = class sealed
  public class var
    MenuBar: record
      &File, Edit, View, Run, Window, Help: UnicodeString;
    end;
    Windows: record
      Editor, Messages, Output, Debugger, DebuggerByteCode,
        DebuggerVariables, DebuggerCallStack, DebuggerRuntime,
        DebuggerFrame, DebuggerActiveFrame, DebuggerLocals,
        DebuggerRegisters, DebuggerFullByteCodeDump, DebuggerPosition,
        DebuggerCurrentInstruction, DebuggerBreakpoint,
        DebuggerCurrentModule, DebuggerFile, DebuggerAsync,
        DebuggerCriticalSection, DebuggerInstruction,
        DebuggerStackFrameCount, DebuggerActiveStackFrame,
        DebuggerSourcePosition, DebuggerFrameStateFormat,
        DebuggerMainFrame, DebuggerNoActiveChunk, DebuggerArgumentStack,
        DebuggerLoadedModules, DebuggerYes, DebuggerNo,
        DebuggerStateInitial, DebuggerStateRunning,
        DebuggerStateSuspended, DebuggerStateFinished,
        DebuggerStateUnknown, DebuggerImported, DebuggerNone,
        DebuggerEmpty, DebuggerNoStackFrames,
        DebuggerNoStackFrameVariables, DebuggerUnassigned,
        DebuggerMissingVariable, DebuggerAnyValue,
        DebuggerFunctionValue, DebuggerUninitialized,
        DebuggerUnknownValue: UnicodeString;
    end;
    &File: record
      NewModule, NewPackage: UnicodeString;
      Save, SaveAll, SaveAs: UnicodeString;
      Open, OpenRecent: UnicodeString;
      Settings: UnicodeString;
      &Exit: UnicodeString;
    end;
    Edit: record
      Undo, Redo: UnicodeString;
      Copy, Cut, Paste, Delete, SelectAll, Find, Replace, FindNext,
        ReplaceNext, ReplaceAll, SearchFor, ReplaceWith, Indent, Outdent,
        FindMatchFound, FindMatchNotFound, ClearMessages,
        CopyMessages: UnicodeString;
    end;
    Settings: record
      Language, LanguageTab, ThemesTab, English, Polish, SystemLanguage,
        EditorTab, AppearanceTab, BehaviorTab,
        ShowLineNumbers, SyntaxHighlighting, ShowStatusBar,
        StatusLineFormat, ShowWindowBorderButtons,
        EnableKeyboardMenu,
        ConfirmModifiedTabClose,
        EnableAutoSave, AutoSaveOverwrite, AutoSaveRecovery,
          LightTheme, DarkTheme,
          ThemeLight, ThemeDark, ThemeDracula, ThemeNord,
        ThemeSolarizedLight, ThemeSolarizedDark, ThemeMonokai,
        ThemeGruvboxLight, ThemeGruvboxDark, ThemeTokyoNight,
        ThemeCatppuccinMocha, ThemeGitHubLight, ThemeGitHubDark,
        ThemeOcean, ThemeForest, ThemeOneDark, ThemeOneLight, ThemeCobalt,
        ThemeAyuDark, ThemeAyuLight, ThemeMaterial, ThemeEverforest,
        ThemeSynthwave, ThemeNightOwl, ThemeHighContrast, Apply, Cancel:
        UnicodeString;
    end;
    Confirmations: record
      UnsavedTab, CloseWithoutSaving, CloseTab, ExitTitle,
        ExitWithoutSaving, UnsavedTabExit, UnnamedTabExit: UnicodeString;
    end;
    Commands: record
      Run, RunToCursor, Debug, MessagesPanel, CascadeWindows, MinimizeWindow,
        MaximizeRestoreWindow, NextWindow, PreviousWindow,
        RestoreMinimizedWindows, DebugContinue, DebugStep, Pause, Resume, Stop,
        About, Untitled, RunCompleted: UnicodeString;
    end;
    Dialogs: record
      OpenFile, SaveFile, FileName, Open, Save, Cancel: UnicodeString;
      SelectFile, EnterFileName, FileNotFound, FileExistsOverwrite,
        CannotListDirectory: UnicodeString;
    end;
  end;

var
  TopazErrorPositionDescription,
  TopazSyntaxErrorName, TopazRuntimeErrorName, TopazWarningName,
  TopazOtherErrorName, TopazErrorWord: UnicodeString;

  TopazSyntaxErrorNames: array[TTopazSyntaxErrorCode] of UnicodeString;
  TopazRuntimeErrorNames: array[TTopazRuntimeErrorCode] of UnicodeString;
  TopazWarningNames: array[TTopazWarningCode] of UnicodeString;

  TopazHelpInfo: array[0..29] of UnicodeString;

  function GetSystemLanguage: UnicodeString;
  procedure TranslateErrorsRes(AName: UnicodeString = '');
  procedure TopazVisitTexts(AVisitor: TTopazTextVisitor);
  function TopazExportTranslation(const ALanguage: UnicodeString): UnicodeString;

implementation

uses TypInfo, Topaz.SourceUtils, Topaz.Parser.Common, Topaz.ErrorMessages;

type

  TTopazTextApplier = class
    procedure Apply(const AKey: UnicodeString; var AText: UnicodeString);
  end;

type

  TTopazTextCollector = class
    Keys, Texts: array of UnicodeString;
    procedure Collect(const AKey: UnicodeString; var AText: UnicodeString);
  end;

procedure TTopazTextCollector.Collect(const AKey: UnicodeString; var AText: UnicodeString);
begin
  Insert(AKey, Keys, Length(Keys));
  Insert(AText, Texts, Length(Texts));
end;

procedure TTopazTextApplier.Apply(const AKey: UnicodeString; var AText: UnicodeString);
begin
  AText := TopazTranslated(AKey, AText);
end;

const
  TopazPolishFormatSettings: TFormatSettings = (
    CurrencyFormat: 3;
    NegCurrFormat: 8;
    ThousandSeparator: '.';
    DecimalSeparator: ',';
    CurrencyDecimals: 2;
    DateSeparator: '.';
    TimeSeparator: ':';
    ListSeparator: ',';
    CurrencyString: 'zł';
    ShortDateFormat: 'd.m.y';
    LongDateFormat: 'dd" "mmmm" "yyyy';
    TimeAMString: 'AM';
    TimePMString: 'PM';
    ShortTimeFormat: 'hh:nn';
    LongTimeFormat: 'hh:nn:ss';
    ShortMonthNames: ('Sty','Lut','Mar','Kwi','Maj','Cze',
                      'Lip','Sie','Wrz','Paź','Lis','Gru');
    LongMonthNames: ('Styczeń','Luty','Marzec','Kwiecień','Maj','Czerwiec',
                     'Lipiec','Sierpień','Wrzesień','Październik','Listopad','Grudzień');
    ShortDayNames: ('Ndz', 'Pon','Wt','Śr','Czw','Pt','Sob');
    LongDayNames:  ('Niedziela','Poniedziałek','Wtorek','Środa','Czwartek','Piątek','Sobota');
    TwoDigitYearCenturyWindow: 50;
  );

procedure TranslateErrorsResENGLISH;
begin
  TopazVMFormatSettings := TopazConvertFormatSettings;

  TopazErrorPositionDescription := '<%s>(%d,%d): ';
  TopazSyntaxErrorName := 'Error TS%0.3d';
  TopazRuntimeErrorName := 'Error TR%0.3d';
  TopazWarningName := 'Warning TW%0.3d';
  TopazOtherErrorName := 'Unhandled Error';
  TopazErrorWord := 'Error';
  TopazMessageLanguage := tmlEnglish;

  TopazSyntaxErrorNames[secUnknown] := 'Unknown.';
  TopazSyntaxErrorNames[secCustom] := '%s';
  TopazSyntaxErrorNames[secReadFile] := 'Cannot open or read file "%s".';
  TopazSyntaxErrorNames[secIllegalChar] := 'Illegal character "%s".';
  TopazSyntaxErrorNames[secIllegalQualifier] := 'Illegal qualifier "%s".';
  TopazSyntaxErrorNames[secIllegalExpression] := 'Illegal expression.';
  TopazSyntaxErrorNames[secExpected] := '"%s" expected but "%s" found.';
  TopazSyntaxErrorNames[secInvalidNumber] := '"%s" is not a valid number.';
  TopazSyntaxErrorNames[secInvalidNumberSeparator] := 'Incorrect use of numeric separator.';
  TopazSyntaxErrorNames[secInvalidAssignment] := 'Illegal assignment.';
  TopazSyntaxErrorNames[secInvalidEscape] := 'Invalid escape sequence in enhanced string: "\%s".';
  TopazSyntaxErrorNames[secInvalidCodePoint] := 'Invalid Unicode code point: U+%06s.';
  TopazSyntaxErrorNames[secInvalidInline] := 'Invalid inline expression.';
  TopazSyntaxErrorNames[secInvalidTypeDeclaration] := 'Invalid type declaration.';
  TopazSyntaxErrorNames[secInvalidMethodDeclaration] := 'Invalid method declaration.';
  TopazSyntaxErrorNames[secDirectiveExists] := 'Directive "%s" is already set.';
  TopazSyntaxErrorNames[secDuplicateIdentifier] := 'Duplicate identifier "%s".';
  TopazSyntaxErrorNames[secIdentifierNotFound] := 'Identifier "%s" not found.';
  TopazSyntaxErrorNames[secAbstractBody] := 'An abstract function cannot have any implementation.';
  TopazSyntaxErrorNames[secReservedName] := 'The names of namespace parts, functions, parameters, modules, aliases and exports cannot be names of built-in elements.';
  TopazSyntaxErrorNames[secOutsideLoop] := '"%s" instruction cannot be placed outside the loop.';
  TopazSyntaxErrorNames[secUnsupportedNativeType] := 'Currently, "%s" type is not supported in a native function.';
  TopazSyntaxErrorNames[secUnsupportedNativeArch] := 'Currently, native functions are not supported on your CPU (%s).';
  TopazSyntaxErrorNames[secInvalidPreprocessor] := 'Invalid preprocessor construction.';
  TopazSyntaxErrorNames[secRegistersOverflow] := 'Register overflow due to too many complex expressions.';
  TopazSyntaxErrorNames[secMaxArguments] := 'No function can accept more than %d arguments.';
  TopazSyntaxErrorNames[secFuncNotReturn] := 'The enclosing function returns no value.';
  TopazSyntaxErrorNames[secLocalsLimit] := 'Scope cannot have more locals or depth greater than %d.';

  TopazRuntimeErrorNames[recUnknown] := 'Unknown.';
  TopazRuntimeErrorNames[recInvalidOperation] := 'Invalid operation.';
  TopazRuntimeErrorNames[recAccessViolation] := 'Access violation.';
  TopazRuntimeErrorNames[recKeyboardInterrupt] := 'Keyboard interrupt.';
  TopazRuntimeErrorNames[recEnterCS] := 'Cannot enter critical section.';
  TopazRuntimeErrorNames[recInvalidObject] := 'Invalid object found.';
  TopazRuntimeErrorNames[recVirtualMemory] := 'Illegal virtual memory management action.';
  TopazRuntimeErrorNames[recExecMemory] := 'Invalid executable memory process: %s';
  TopazRuntimeErrorNames[recKernel] := 'GPU compute kernel error: %s';
  TopazRuntimeErrorNames[recUnknownIdentifier] := 'Identifier "%s" is unknown.';
  TopazRuntimeErrorNames[recExistingElement] := 'Element "%s" has already been declared.';
  TopazRuntimeErrorNames[recIncompatibileTypes] := 'Types "%s" and "%s" are not compatibile.';
  TopazRuntimeErrorNames[recInvalidMember] := 'Type "%s" has no member named "%s".';
  TopazRuntimeErrorNames[recConstantAssigned] := 'Constant value cannot be changed.';
  TopazRuntimeErrorNames[recInvalidUnary] := 'Unary operator is not overloaded: "%s" "%s".';
  TopazRuntimeErrorNames[recInvalidBinary] := 'Binary operator is not overloaded: "%s" "%s" "%s".';
  TopazRuntimeErrorNames[recInvalidLocalParam] := 'Invalid reference (%d, %d) to a local parameter of a native function.';
  TopazRuntimeErrorNames[recArgumentStackOverflow] := 'Stack overflow of arguments passed during existing function calls.';
  TopazRuntimeErrorNames[recInvalidFunctionCall] := 'The function could not be called because no suitable overload was found.';
  TopazRuntimeErrorNames[recFunctionCall] := 'Call to function "%s" resulted in error (%s): %s';
  TopazRuntimeErrorNames[recFunctionCallInside] := 'The call to function "%s" failed.';
  TopazRuntimeErrorNames[recInvalidTypeCast] := 'Invalid "%s" type cast.';
  TopazRuntimeErrorNames[recInvalidPackage] := 'Package "%s" could not be located and loaded.';
  TopazRuntimeErrorNames[recInvalidPackageSource] := 'Package source could not be loaded correctly.';
  TopazRuntimeErrorNames[recPackageLoaded] := 'The package "%s" is already loaded.';
  TopazRuntimeErrorNames[recIncompatibilePackage] := 'The package "%s" version %s is incompatible with the current Topaz environment configuration.';
  TopazRuntimeErrorNames[recModuleNotFound] := 'Module "%s" could not be found in its package.';
  TopazRuntimeErrorNames[recModuleFileNotFound] := 'Module "%s" could not be found at path "%s".';
  TopazRuntimeErrorNames[recModuleImportFailed] := 'Could not import names from module "%s".';
  TopazRuntimeErrorNames[recSourceReadFailed] := 'Could not read source file "%s": %s';
  TopazRuntimeErrorNames[recValueOutOfRange] := 'Value %s is outside the range %s..%s.';
  TopazRuntimeErrorNames[recMissingArguments] := 'The call to "%s" needs at least %s argument(s), but %s were given.';
  TopazRuntimeErrorNames[recValueExpected] := 'A value of type "%s" is expected.';
  TopazRuntimeErrorNames[recPackageSetNotFound] := 'The package set "%s" could not be found.';
  TopazRuntimeErrorNames[recPackageSetInvalid] := 'The package set "%s" could not be unpacked.';
  TopazRuntimeErrorNames[recPackageSetUnsafe] := 'The package set "%s" contains the unsafe entry "%s".';
  TopazRuntimeErrorNames[recPackageRequirementMissing] := 'The package "%s" requires the package "%s", which is not available.';
  TopazRuntimeErrorNames[recPackageRequirementVersion] := 'The package "%s" requires "%s" %s %s, but version %s is available.';

  TopazWarningNames[wcUnknown] := 'Unknown.';
  TopazWarningNames[wcNotification] := 'Note: %s';
  TopazWarningNames[wcBigPtrSize] := 'Attempting to allocate a large number of bytes.';

  TopazHelpInfo[0] := 'Usage: ';
  TopazHelpInfo[1] := '[options] [file] [arguments]';
  TopazHelpInfo[2] := 'Available options:';
  TopazHelpInfo[3] := 'Option';
  TopazHelpInfo[4] := 'Parameter';
  TopazHelpInfo[5] := 'Description';
  TopazHelpInfo[6] := 'Displays this help message and exits immediately.';
  TopazHelpInfo[7] := 'Enters interactive mode, which uses standard console streams (input, output and error).';
  TopazHelpInfo[8] := 'language name';
  TopazHelpInfo[9] := 'Sets the language of all messages: en - English (default), pl - Polish, auto - system language, another language code (read from lang/topaz.<code>.po) or a path to a .po file.';
  TopazHelpInfo[10] := 'path';
  TopazHelpInfo[11] := 'Changes the search path for all packages to the one specified in the parameter.';
  TopazHelpInfo[12] := 'verbosity level';
  TopazHelpInfo[13] := 'Sets the verbosity level to one of the following: s/silent (no notifications), m/moderate (errors only), l/loud (all message types).';
  TopazHelpInfo[14] := 'Forces formatting of the virtual terminal.';
  TopazHelpInfo[15] := 'Launches the terminal IDE.';
  TopazHelpInfo[16] := 'Interprets the given Topaz source code, or opens it in a new editor tab when the terminal IDE is launched.';
  TopazHelpInfo[17] := 'code';
  TopazHelpInfo[18] := 'Displays basic information about Topaz and exits immediately.';
  TopazHelpInfo[19] := 'file';
  TopazHelpInfo[20] := 'Disassembles the compiled Topaz source code and writes it to file (when a file path is given) or displays it to the console (otherwise).';
  TopazHelpInfo[21] := 'file or folder';
  TopazHelpInfo[22] := 'Runs a .tpz file, or a folder that holds main.tpz. A name not found here is looked up in the Topaz folder and its tools folder. With --tui, opens the file in the terminal IDE instead.';
  TopazHelpInfo[23] := '0-4';
  TopazHelpInfo[24] := 'Sets bytecode optimization level: 0 disables optimization, 1-4 enables the optimizations.';
  TopazHelpInfo[25] := 'Enables or disables Rust-style source snippets in error messages (default: true).';
  TopazHelpInfo[26] := 'true or false';
  TopazHelpInfo[27] := 'Writes a translation template with all messages to the given .po file and exits.';
  TopazHelpInfo[28] := 'file or folder';
  TopazHelpInfo[29] := 'Loads packages from a package set, which is a .zip archive or a folder with one sub-folder per package. Its packages take precedence over those found in the packages path.';

  TopazHintDirectivesMessages[hdDeprecated] := 'Element "%s" is deprecated';
  TopazHintDirectivesMessages[hdExperimental] := 'Element "%s" is experimental';
  TopazHintDirectivesMessages[hdUnimplemented] := 'Element "%s" is not implemented';
  TopazHintDirectivesMessages[hdPlatform] := 'Element "%s" is not portable';
  TopazHintDirectivesMessages[hdMessage] := 'Element "%s" is described';
  TopazHintDirectivesMessages[hdWarning] := '';

  with TTUIStrings.MenuBar do begin
    &File := '&File';
    Edit := '&Edit';
    View := '&View';
    Run := '&Run';
    Window := '&Window';
    Help := '&Help';
  end;

  with TTUIStrings.Windows do begin
    Editor := 'Source Code Editor';
    Messages := 'Messages';
    Output := 'Output';
    Debugger := 'Debugger';
    DebuggerByteCode := 'Bytecode';
    DebuggerVariables := 'Variables';
    DebuggerCallStack := 'Call Stack';
    DebuggerRuntime := 'Runtime';
    DebuggerFrame := 'Frame';
    DebuggerActiveFrame := 'active';
    DebuggerLocals := 'Locals and parameters';
    DebuggerRegisters := 'Registers';
    DebuggerFullByteCodeDump := 'Full bytecode dump';
    DebuggerPosition := 'Position';
    DebuggerCurrentInstruction := 'current instruction';
    DebuggerBreakpoint := 'breakpoint';
    DebuggerCurrentModule := 'Current module';
    DebuggerFile := 'File';
    DebuggerAsync := 'Async';
    DebuggerCriticalSection := 'Critical section';
    DebuggerInstruction := 'Instruction';
    DebuggerStackFrameCount := 'Stack frame count';
    DebuggerActiveStackFrame := 'Active stack frame';
    DebuggerSourcePosition := 'Source position';
    DebuggerFrameStateFormat := '  state=%s, source=%d:%d, register base=%d';
    DebuggerMainFrame := 'Main frame';
    DebuggerNoActiveChunk := '<no active chunk>';
    DebuggerArgumentStack := 'Argument stack';
    DebuggerLoadedModules := 'Loaded modules';
    DebuggerYes := 'yes';
    DebuggerNo := 'no';
    DebuggerStateInitial := 'initial';
    DebuggerStateRunning := 'running';
    DebuggerStateSuspended := 'suspended';
    DebuggerStateFinished := 'finished';
    DebuggerStateUnknown := 'unknown';
    DebuggerImported := '[imported]';
    DebuggerNone := '<none>';
    DebuggerEmpty := '<empty>';
    DebuggerNoStackFrames := '<no stack frames>';
    DebuggerNoStackFrameVariables := '<no stack frame variables>';
    DebuggerUnassigned := '<unassigned>';
    DebuggerMissingVariable := '<missing variable>';
    DebuggerAnyValue := '<any>';
    DebuggerFunctionValue := '<function>';
    DebuggerUninitialized := '<uninitialized>';
    DebuggerUnknownValue := '<unknown>';
  end;

  with TTUIStrings.&File do begin
    NewModule := 'New &Module';
    NewPackage := 'New Packa&ge';
    Save := '&Save';
    SaveAll := 'Save &All';
    SaveAs := 'Sa&ve As';
    Open := '&Open';
    OpenRecent := 'Open &Recent';
    Settings := 'Se&ttings';
    &Exit := '&Exit';
  end;

  with TTUIStrings.Edit do begin
    Undo := '&Undo';
    Redo := '&Redo';
    Copy := '&Copy';
    Cut := 'Cu&t';
    Paste := '&Paste';
    Delete  := '&Delete';
    SelectAll := 'Select &All';
    Find := '&Find';
    Replace := '&Replace';
    FindNext := 'Find &Next';
    ReplaceNext := 'Replace &Next';
    ReplaceAll := 'Replace &All';
    SearchFor := 'Find:';
    ReplaceWith := 'Replace with:';
    FindMatchFound := 'Match found.';
    FindMatchNotFound := 'No match found.';
    Indent := '&Indent';
    Outdent := '&Outdent';
    ClearMessages := '&Clear';
    CopyMessages := '&Copy all';
  end;

  with TTUIStrings.Settings do begin
    Language := '&Language';
    LanguageTab := 'Language';
    ThemesTab := 'Themes';
    EditorTab := 'Editor';
    AppearanceTab := 'Appearance';
    BehaviorTab := 'Behavior';
    ShowLineNumbers := 'Show line numbers';
    SyntaxHighlighting := 'Syntax highlighting';
    ShowStatusBar := 'Show editor status bar';
    StatusLineFormat := 'Line %d, Column %d';
    ShowWindowBorderButtons := 'Show window border buttons';
    EnableKeyboardMenu := 'Enable keyboard menu access';
    ConfirmModifiedTabClose := 'Confirm closing modified tabs';
    EnableAutoSave := 'Enable autosave (2 seconds after editing)';
    AutoSaveOverwrite := 'Overwrite source file';
    AutoSaveRecovery := 'Write a recovery copy';
    English := 'English';
    Polish := 'Polski';
    SystemLanguage := 'System default';
    ThemeLight := 'Light';
    ThemeDark := 'Dark';
    LightTheme := ThemeLight;
    DarkTheme := ThemeDark;
    ThemeDracula := 'Dracula';
    ThemeNord := 'Nord';
    ThemeSolarizedLight := 'Solarized Light';
    ThemeSolarizedDark := 'Solarized Dark';
    ThemeMonokai := 'Monokai';
    ThemeGruvboxLight := 'Gruvbox Light';
    ThemeGruvboxDark := 'Gruvbox Dark';
    ThemeTokyoNight := 'Tokyo Night';
    ThemeCatppuccinMocha := 'Catppuccin Mocha';
    ThemeGitHubLight := 'GitHub Light';
    ThemeGitHubDark := 'GitHub Dark';
    ThemeOcean := 'Ocean';
    ThemeForest := 'Forest';
    ThemeOneDark := 'One Dark';
    ThemeOneLight := 'One Light';
    ThemeCobalt := 'Cobalt';
    ThemeAyuDark := 'Ayu Dark';
    ThemeAyuLight := 'Ayu Light';
    ThemeMaterial := 'Material';
    ThemeEverforest := 'Everforest';
    ThemeSynthwave := 'Synthwave';
    ThemeNightOwl := 'Night Owl';
    ThemeHighContrast := 'High Contrast';
    Apply := '&Apply';
    Cancel := '&Cancel';
  end;

  with TTUIStrings.Confirmations do begin
    UnsavedTab := 'This tab has unsaved changes.';
    CloseWithoutSaving := 'Close without saving';
    CloseTab := 'Close tab?';
    ExitTitle := 'Exit Topaz?';
    ExitWithoutSaving := 'Exit without saving';
    UnsavedTabExit := 'The tab "%s" has unsaved changes. Exit without saving?';
    UnnamedTabExit := 'The tab "%s" has no file name. Exit without saving?';
  end;

  with TTUIStrings.Commands do begin
    Run := '&Run';
    RunToCursor := 'Run to &Cursor';
    Debug := '&Debug';
    MessagesPanel := '&Messages Panel';
    CascadeWindows := '&Cascade Windows';
    MinimizeWindow := '&Minimize Window';
    MaximizeRestoreWindow := 'Ma&ximize/Restore Window';
    NextWindow := '&Next Window';
    PreviousWindow := '&Previous Window';
    RestoreMinimizedWindows := '&Restore Minimized Window';
    DebugContinue := '&Continue';
    DebugStep := '&Step';
    Pause := '&Pause';
    Resume := '&Resume';
    Stop := '&Stop';
    About := '&About Topaz';
    Untitled := 'Untitled';
    RunCompleted := 'Run completed.';
  end;

  with TTUIStrings.Dialogs do begin
    OpenFile := 'Open File';
    SaveFile := 'Save File';
    FileName := 'File Name:';
    Open := 'Open';
    Save := 'Save';
    Cancel := 'Cancel';
    SelectFile := 'Select a file or enter a file name.';
    EnterFileName := 'Enter a file name.';
    FileNotFound := 'File not found: "%s"';
    FileExistsOverwrite := 'File exists. Press Save again to overwrite.';
    CannotListDirectory := 'Cannot list directory: "%s"';
  end;
end;

procedure TranslateErrorsResPOLISH;
begin
  TopazVMFormatSettings := TopazPolishFormatSettings;

  TopazErrorPositionDescription := '<%s>(%d,%d): ';
  TopazSyntaxErrorName := 'Błąd TS%0.3d';
  TopazRuntimeErrorName := 'Błąd TR%0.3d';
  TopazWarningName := 'Ostrzeżenie TW%0.3d';
  TopazOtherErrorName := 'Nieobsłużony błąd';
  TopazErrorWord := 'Błąd';
  TopazMessageLanguage := tmlPolish;

  TopazSyntaxErrorNames[secUnknown] := 'Nieznany.';
  TopazSyntaxErrorNames[secCustom] := '%s';
  TopazSyntaxErrorNames[secReadFile] := 'Nie można otworzyć lub odczytać pliku „%s”.';
  TopazSyntaxErrorNames[secIllegalChar] := 'Niedozwolony znak „%s”.';
  TopazSyntaxErrorNames[secIllegalQualifier] := 'Niedozwolony kwalifikator „%s”.';
  TopazSyntaxErrorNames[secIllegalExpression] := 'Niedozwolone wyrażenie.';
  TopazSyntaxErrorNames[secExpected] := 'Oczekiwano „%s”, ale znaleziono „%s”.';
  TopazSyntaxErrorNames[secInvalidNumber] := '„%s” nie jest poprawną liczbą.';
  TopazSyntaxErrorNames[secInvalidNumberSeparator] := 'Niepoprawne użycie separatora liczbowego.';
  TopazSyntaxErrorNames[secInvalidAssignment] := 'Niedozwolone przypisanie.';
  TopazSyntaxErrorNames[secInvalidEscape] := 'Nieprawidłowa sekwencja wyjścia w rozszerzonym łańcuchu: „\%s”.';
  TopazSyntaxErrorNames[secInvalidCodePoint] := 'Nieprawidłowy punkt kodowy Unicode: U+%06s.';
  TopazSyntaxErrorNames[secInvalidInline] := 'Nieprawidłowe wyrażenie wbudowane.';
  TopazSyntaxErrorNames[secInvalidTypeDeclaration] := 'Nieprawidłowa deklaracja typu.';
  TopazSyntaxErrorNames[secInvalidMethodDeclaration] := 'Nieprawidłowa deklaracja metody.';
  TopazSyntaxErrorNames[secDirectiveExists] := 'Dyrektywa „%s” jest już ustawiona.';
  TopazSyntaxErrorNames[secDuplicateIdentifier] := 'Zduplikowano identyfikator „%s”.';
  TopazSyntaxErrorNames[secIdentifierNotFound] := 'Nie odnaleziono identyfikatora „%s”.';
  TopazSyntaxErrorNames[secAbstractBody] := 'Funkcja abstrakcyjna nie może mieć żadnej implementacji.';
  TopazSyntaxErrorNames[secReservedName] := 'Nazwy części przestrzeni nazw, funkcji, parametrów, modułów, aliasów i eksportów nie mogą być nazwami elementów wbudowanych.';
  TopazSyntaxErrorNames[secOutsideLoop] := 'Instrukcja „%s” nie może być umieszczona poza pętlą.';
  TopazSyntaxErrorNames[secUnsupportedNativeType] := 'Obecnie typ „%s” nie jest wspierany w natywnych funkcjach.';
  TopazSyntaxErrorNames[secUnsupportedNativeArch] := 'Obecnie natywne funkcje nie są wspierane na twoim CPU (%s).';
  TopazSyntaxErrorNames[secInvalidPreprocessor] := 'Nieprawidłowa konstrukcja preprocesora.';
  TopazSyntaxErrorNames[secRegistersOverflow] := 'Przepełnienie rejestrów ze względu na zbyt dużą liczbę skomplikowanych wyrażeń.';
  TopazSyntaxErrorNames[secMaxArguments] := 'Żadna funkcja nie może przyjmować argumentów powyżej %d.';
  TopazSyntaxErrorNames[secFuncNotReturn] := 'Obejmująca funkcja nie zwraca żadnej wartości.';
  TopazSyntaxErrorNames[secLocalsLimit] := 'Zakres nie może mieć głębokości oraz liczby zmiennych lokalnych większej niż %d.';

  TopazRuntimeErrorNames[recUnknown] := 'Nieznany.';
  TopazRuntimeErrorNames[recInvalidOperation] := 'Niedozwolona operacja.';
  TopazRuntimeErrorNames[recAccessViolation] := 'Naruszenie dostępu.';
  TopazRuntimeErrorNames[recKeyboardInterrupt] := 'Przerwanie klawiaturowe.';
  TopazRuntimeErrorNames[recEnterCS] := 'Nie można wejść do sekcji krytycznej.';
  TopazRuntimeErrorNames[recInvalidObject] := 'Znaleziono nieprawidłowy obiekt.';
  TopazRuntimeErrorNames[recVirtualMemory] := 'Niedozwolona akcja zarządzania pamięcią wirtualną.';
  TopazRuntimeErrorNames[recExecMemory] := 'Nieprawidłowy proces pamięci wykonywalnej: %s';
  TopazRuntimeErrorNames[recKernel] := 'Błąd jądra obliczeniowego GPU: %s';
  TopazRuntimeErrorNames[recUnknownIdentifier] := 'Identyfikator „%s” jest nieznany.';
  TopazRuntimeErrorNames[recExistingElement] := 'Element „%s” został już zadeklarowany.';
  TopazRuntimeErrorNames[recIncompatibileTypes] := 'Typy „%s” i „%s” nie są kompatybilne.';
  TopazRuntimeErrorNames[recInvalidMember] := 'Typ „%s” nie ma członka o nazwie „%s”.';
  TopazRuntimeErrorNames[recConstantAssigned] := 'Nie można zmienić wartości stałej.';
  TopazRuntimeErrorNames[recInvalidUnary] := 'Operator jednoargumentowy nie jest przeciążony: „%s” „%s”.';
  TopazRuntimeErrorNames[recInvalidBinary] := 'Operator dwuargumentowy nie jest przeciążony: „%s” „%s” „%s”.';
  TopazRuntimeErrorNames[recInvalidLocalParam] := 'Nieprawidłowe odwołanie (%d, %d) do lokalnego parametru natywnej funkcji.';
  TopazRuntimeErrorNames[recArgumentStackOverflow] := 'Przepełnienie stosu argumentów przekazywanych podczas wywoływania dotychczasowych funkcji.';
  TopazRuntimeErrorNames[recInvalidFunctionCall] := 'Nie można wywołać funkcji, ponieważ nie odnaleziono jej odpowiedniego przeciążenia.';
  TopazRuntimeErrorNames[recFunctionCall] := 'Wywołanie funkcji „%s” zakończyło się błędem (%s): %s';
  TopazRuntimeErrorNames[recFunctionCallInside] := 'Wywołanie funkcji „%s” nie powiodło się.';
  TopazRuntimeErrorNames[recInvalidTypeCast] := 'Nieprawidłowe rzutowanie typu „%s”.';
  TopazRuntimeErrorNames[recInvalidPackage] := 'Nie udało się odnaleźć i załadować pakietu „%s”.';
  TopazRuntimeErrorNames[recInvalidPackageSource] := 'Źródło pakietu nie może zostać poprawnie załadowane.';
  TopazRuntimeErrorNames[recPackageLoaded] := 'Pakiet „%s” jest już załadowany.';
  TopazRuntimeErrorNames[recIncompatibilePackage] := 'Pakiet „%s” w wersji %s jest niekompatybilny z obecną konfiguracją środowiska Topaza.';
  TopazRuntimeErrorNames[recModuleNotFound] := 'Nie znaleziono modułu „%s” w jego pakiecie.';
  TopazRuntimeErrorNames[recModuleFileNotFound] := 'Nie znaleziono modułu „%s” w lokalizacji „%s”.';
  TopazRuntimeErrorNames[recModuleImportFailed] := 'Nie udało się zaimportować nazw z modułu „%s”.';
  TopazRuntimeErrorNames[recSourceReadFailed] := 'Nie udało się odczytać pliku źródłowego „%s”: %s';
  TopazRuntimeErrorNames[recValueOutOfRange] := 'Wartość %s jest poza zakresem %s..%s.';
  TopazRuntimeErrorNames[recMissingArguments] := 'Wywołanie „%s” wymaga co najmniej %s argumentów, a podano %s.';
  TopazRuntimeErrorNames[recValueExpected] := 'Oczekiwano wartości typu „%s”.';
  TopazRuntimeErrorNames[recPackageSetNotFound] := 'Nie znaleziono zestawu pakietów „%s”.';
  TopazRuntimeErrorNames[recPackageSetInvalid] := 'Nie udało się rozpakować zestawu pakietów „%s”.';
  TopazRuntimeErrorNames[recPackageSetUnsafe] := 'Zestaw pakietów „%s” zawiera niebezpieczny wpis „%s”.';
  TopazRuntimeErrorNames[recPackageRequirementMissing] := 'Pakiet „%s” wymaga pakietu „%s”, który jest niedostępny.';
  TopazRuntimeErrorNames[recPackageRequirementVersion] := 'Pakiet „%s” wymaga „%s” %s %s, ale dostępna jest wersja %s.';

  TopazWarningNames[wcUnknown] := 'Nieznane.';
  TopazWarningNames[wcNotification] := 'Powiadomienie: %s';
  TopazWarningNames[wcBigPtrSize] := 'Próba alokacji dużej liczby bajtów.';

  TopazHelpInfo[0] := 'Użycie: ';
  TopazHelpInfo[1] := '[opcje] [plik] [argumenty]';
  TopazHelpInfo[2] := 'Dostępne opcje:';
  TopazHelpInfo[3] := 'Opcja';
  TopazHelpInfo[4] := 'Parametr';
  TopazHelpInfo[5] := 'Opis';
  TopazHelpInfo[6] := 'Wyświetla ten komunikat pomocy i natychmiast kończy działanie.';
  TopazHelpInfo[7] := 'Przechodzi w tryb interaktywny, który wykorzystuje standardowe strumienie konsoli (wejścia, wyjścia i błędów).';
  TopazHelpInfo[8] := 'nazwa języka';
  TopazHelpInfo[9] := 'Ustawia język wszystkich komunikatów: en - angielski (domyślny), pl - polski, auto - język systemu, inny kod języka (odczytywany z lang/topaz.<kod>.po) lub ścieżka do pliku .po.';
  TopazHelpInfo[10] := 'ścieżka';
  TopazHelpInfo[11] := 'Zmienia ścieżkę poszukiwań dla wszystkich pakietów na tę podaną w parametrze.';
  TopazHelpInfo[12] := 'poziom gadatliwości';
  TopazHelpInfo[13] := 'Ustawia poziom gadatliwości na jeden z podanych: s/silent (brak powiadomień), m/moderate (tylko błędy), l/loud (wszystkie typy komunikatów).';
  TopazHelpInfo[14] := 'Wymusza formatowanie wirtualnego terminala.';
  TopazHelpInfo[15] := 'Uruchamia terminalowe środowisko IDE.';
  TopazHelpInfo[16] := 'Interpretuje podany kod źródłowy Topaza lub otwiera go w nowej karcie edytora po uruchomieniu terminalowego IDE.';
  TopazHelpInfo[17] := 'kod';
  TopazHelpInfo[18] := 'Wyświetla podstawowe informacje o Topazie i natychmiast kończy działanie.';
  TopazHelpInfo[19] := 'plik';
  TopazHelpInfo[20] := 'Wykonuje dezasemblację skompilowanego kodu źródłowego Topaza i zapisuje go do pliku (jeśli podano ścieżkę do pliku) lub wyświetla na konsoli (w przeciwnym wypadku).';
  TopazHelpInfo[21] := 'plik lub folder';
  TopazHelpInfo[22] := 'Uruchamia plik .tpz lub folder z plikiem main.tpz. Nazwa, której nie ma w bieżącym folderze, jest szukana w folderze Topaza i jego folderze tools. Z opcją --tui otwiera plik w terminalowym IDE.';
  TopazHelpInfo[23] := '0-4';
  TopazHelpInfo[24] := 'Ustawia poziom optymalizacji kodu bajtowego: 0 wyłącza optymalizację, a 1-4 je włącza.';
  TopazHelpInfo[25] := 'Włącza lub wyłącza wycinki kodu źródłowego w komunikatach błędów (domyślnie true).';
  TopazHelpInfo[26] := 'true lub false';
  TopazHelpInfo[27] := 'Zapisuje szablon tłumaczenia ze wszystkimi komunikatami do podanego pliku .po i kończy działanie.';
  TopazHelpInfo[28] := 'plik lub folder';
  TopazHelpInfo[29] := 'Ładuje pakiety z zestawu pakietów, czyli archiwum .zip lub folderu z jednym podfolderem na pakiet. Jego pakiety mają pierwszeństwo przed pakietami ze ścieżki pakietów.';

  TopazHintDirectivesMessages[hdDeprecated] := 'Element „%s” jest przestarzały';
  TopazHintDirectivesMessages[hdExperimental] := 'Element „%s” jest eksperymentalny';
  TopazHintDirectivesMessages[hdUnimplemented] := 'Element „%s” nie jest zaimplementowany';
  TopazHintDirectivesMessages[hdPlatform] := 'Element „%s” jest zależny od danej platformy';
  TopazHintDirectivesMessages[hdMessage] := 'Element „%s” jest opisany';
  TopazHintDirectivesMessages[hdWarning] := '';

  with TTUIStrings.MenuBar do begin
    &File := '&Plik';
    Edit := '&Edycja';
    View := '&Widok';
    Run := '&Uruchom';
    Window := '&Okno';
    Help := 'Po&moc';
  end;

  with TTUIStrings.Windows do begin
    Editor := 'Edytor kodu źródłowego';
    Messages := 'Powiadomienia';
    Output := 'Dane wyjściowe';
    Debugger := 'Odpluskwiacz';
    DebuggerByteCode := 'Kod bajtowy';
    DebuggerVariables := 'Zmienne';
    DebuggerCallStack := 'Stos wywołań';
    DebuggerRuntime := 'Środowisko';
    DebuggerFrame := 'Ramka';
    DebuggerActiveFrame := 'aktywna';
    DebuggerLocals := 'Zmienne lokalne i parametry';
    DebuggerRegisters := 'Rejestry';
    DebuggerFullByteCodeDump := 'Pełny zrzut kodu bajtowego';
    DebuggerPosition := 'Pozycja';
    DebuggerCurrentInstruction := 'bieżąca instrukcja';
    DebuggerBreakpoint := 'punkt przerwania';
    DebuggerCurrentModule := 'Bieżący moduł';
    DebuggerFile := 'Plik';
    DebuggerAsync := 'Asynchroniczność';
    DebuggerCriticalSection := 'Sekcja krytyczna';
    DebuggerInstruction := 'Instrukcja';
    DebuggerStackFrameCount := 'Liczba ramek stosu';
    DebuggerActiveStackFrame := 'Aktywna ramka stosu';
    DebuggerSourcePosition := 'Pozycja źródłowa';
    DebuggerFrameStateFormat :=
      '  stan=%s, źródło=%d:%d, początek rejestrów=%d';
    DebuggerMainFrame := 'Ramka główna';
    DebuggerNoActiveChunk := '<brak aktywnego fragmentu>';
    DebuggerArgumentStack := 'Stos argumentów';
    DebuggerLoadedModules := 'Załadowane moduły';
    DebuggerYes := 'tak';
    DebuggerNo := 'nie';
    DebuggerStateInitial := 'początkowy';
    DebuggerStateRunning := 'działający';
    DebuggerStateSuspended := 'wstrzymany';
    DebuggerStateFinished := 'zakończony';
    DebuggerStateUnknown := 'nieznany';
    DebuggerImported := '[zaimportowany]';
    DebuggerNone := '<brak>';
    DebuggerEmpty := '<pusty>';
    DebuggerNoStackFrames := '<brak ramek stosu>';
    DebuggerNoStackFrameVariables := '<brak zmiennych ramek stosu>';
    DebuggerUnassigned := '<nieprzypisany>';
    DebuggerMissingVariable := '<brak zmiennej>';
    DebuggerAnyValue := '<dowolny>';
    DebuggerFunctionValue := '<funkcja>';
    DebuggerUninitialized := '<niezainicjalizowany>';
    DebuggerUnknownValue := '<nieznany>';
  end;

  with TTUIStrings.&File do begin
    NewModule := 'Nowy &moduł';
    NewPackage := 'Nowy pa&kiet';
    Save := '&Zapisz';
    SaveAll := 'Zapisz &wszystko';
    SaveAs := 'Za&pisz jako';
    Open := 'Otw&órz';
    OpenRecent := 'Ostatnio &otwierane';
    Settings := 'U&stawienia';
    &Exit := '&Wyjdź';
  end;

  with TTUIStrings.Edit do begin
    Undo := '&Cofnij';
    Redo := '&Przywróć';
    Copy := '&Kopiuj';
    Cut := 'Wy&tnij';
    Paste := '&Wklej';
    Delete  := '&Usuń';
    SelectAll := 'Zaznacz wsz&ystko';
    Find := '&Znajdź';
    Replace := '&Zamień';
    FindNext := 'Znajdź &następny';
    ReplaceNext := 'Zamień &następny';
    ReplaceAll := 'Zamień &wszystko';
    SearchFor := 'Znajdź:';
    ReplaceWith := 'Zamień na:';
    FindMatchFound := 'Znaleziono dopasowanie.';
    FindMatchNotFound := 'Nie znaleziono dopasowania.';
    Indent := '&Wcięcie';
    Outdent := '&Usuń wcięcie';
    ClearMessages := '&Wyczyść';
    CopyMessages := '&Kopiuj wszystko';
  end;

  with TTUIStrings.Settings do begin
    Language := '&Język';
    LanguageTab := 'Język';
    ThemesTab := 'Motywy';
    EditorTab := 'Edytor';
    AppearanceTab := 'Wygląd';
    BehaviorTab := 'Zachowanie';
    ShowLineNumbers := 'Pokaż numery wierszy';
    SyntaxHighlighting := 'Kolorowanie składni';
    ShowStatusBar := 'Pokaż pasek stanu edytora';
    StatusLineFormat := 'Wiersz %d, kolumna %d';
    ShowWindowBorderButtons := 'Pokaż przyciski obramowania okien';
    EnableKeyboardMenu := 'Włącz obsługę menu klawiaturą';
    ConfirmModifiedTabClose := 'Potwierdzaj zamykanie zmienionych kart';
    EnableAutoSave := 'Włącz automatyczny zapis (2 sekundy po edycji)';
    AutoSaveOverwrite := 'Nadpisz plik źródłowy';
    AutoSaveRecovery := 'Zapisz kopię odzyskiwania';
    English := 'English';
    Polish := 'Polski';
    SystemLanguage := 'Domyślny systemu';
    ThemeLight := 'Jasny';
    ThemeDark := 'Ciemny';
    LightTheme := ThemeLight;
    DarkTheme := ThemeDark;
    ThemeDracula := 'Drakula';
    ThemeNord := 'Nord';
    ThemeSolarizedLight := 'Solaryzowany jasny';
    ThemeSolarizedDark := 'Solaryzowany ciemny';
    ThemeMonokai := 'Monokai';
    ThemeGruvboxLight := 'Gruvbox jasny';
    ThemeGruvboxDark := 'Gruvbox ciemny';
    ThemeTokyoNight := 'Tokyo Night';
    ThemeCatppuccinMocha := 'Catppuccin Mocha';
    ThemeGitHubLight := 'GitHub jasny';
    ThemeGitHubDark := 'GitHub ciemny';
    ThemeOcean := 'Ocean';
    ThemeForest := 'Forest';
    ThemeOneDark := 'One Dark';
    ThemeOneLight := 'One Light';
    ThemeCobalt := 'Kobalt';
    ThemeAyuDark := 'Ayu ciemny';
    ThemeAyuLight := 'Ayu jasny';
    ThemeMaterial := 'Material';
    ThemeEverforest := 'Everforest';
    ThemeSynthwave := 'Synthwave';
    ThemeNightOwl := 'Night Owl';
    ThemeHighContrast := 'Wysoki kontrast';
    Apply := '&Zastosuj';
    Cancel := '&Anuluj';
  end;

  with TTUIStrings.Confirmations do begin
    UnsavedTab := 'Ta karta zawiera niezapisane zmiany.';
    CloseWithoutSaving := 'Zamknij bez zapisywania';
    CloseTab := 'Zamknąć kartę?';
    ExitTitle := 'Zamknąć Topaz?';
    ExitWithoutSaving := 'Zamknij bez zapisywania';
    UnsavedTabExit := 'Karta „%s” zawiera niezapisane zmiany. Zamknąć bez zapisywania?';
    UnnamedTabExit := 'Karta „%s” nie ma nazwy pliku. Zamknąć bez zapisywania?';
  end;

  with TTUIStrings.Commands do begin
    Run := '&Uruchom';
    RunToCursor := 'Uruchom do &kursora';
    Debug := '&Debuguj';
    MessagesPanel := 'Panel &powiadomień';
    CascadeWindows := '&Kaskaduj okna';
    MinimizeWindow := '&Minimalizuj okno';
    MaximizeRestoreWindow := 'Ma&ksymalizuj/przywróć okno';
    NextWindow := '&Następne okno';
    PreviousWindow := '&Poprzednie okno';
    RestoreMinimizedWindows := '&Przywróć zminimalizowane okno';
    DebugContinue := '&Kontynuuj';
    DebugStep := '&Zrób krok';
    Pause := '&Wstrzymaj';
    Resume := '&Wznów';
    Stop := '&Zatrzymaj';
    About := '&O Topazie';
    Untitled := 'Bez tytułu';
    RunCompleted := 'Uruchomiono pomyślnie.';
  end;

  with TTUIStrings.Dialogs do begin
    OpenFile := 'Otwórz plik';
    SaveFile := 'Zapisz plik';
    FileName := 'Nazwa pliku:';
    Open := 'Otwórz';
    Save := 'Zapisz';
    Cancel := 'Anuluj';
    SelectFile := 'Wybierz plik lub wpisz jego nazwę.';
    EnterFileName := 'Wpisz nazwę pliku.';
    FileNotFound := 'Nie znaleziono pliku: „%s”';
    FileExistsOverwrite := 'Plik istnieje. Naciśnij Zapisz ponownie, aby go zastąpić.';
    CannotListDirectory := 'Nie można wyświetlić zawartości folderu: „%s”';
  end;
end;

procedure TranslateErrorsResSYSTEM;
begin
  TranslateErrorsRes(GetSystemLanguage);
end;

function GetSystemLanguage: UnicodeString;
var
  tmpres: String = '';
  defloc: String = 'en-US';
  c: UnicodeChar;
  p: SizeInt;
begin
  GetLanguageIDs(tmpres, defloc);
  Result := UnicodeString(StringReplace(tmpres, '_', '-', [rfReplaceAll]));

  for c in ['.', '/', '\', ':', '|', ','] do begin
    p := Pos(c, Result);
    if p > 0 then
      Delete(Result, p, Length(Result));
  end;
end;

procedure TopazVisitTexts(AVisitor: TTopazTextVisitor);
var
  Syntax: TTopazSyntaxErrorCode;
  Runtime: TTopazRuntimeErrorCode;
  Warning: TTopazWarningCode;
  Hint: TTopazHintDirectiveKind;
  I: Integer;

  procedure Visit(const AKey: UnicodeString; var AText: UnicodeString);
  begin
    if (AText <> '') and (AText <> '%s') then
      AVisitor(AKey, AText);
  end;

  function Name(AType: PTypeInfo; AValue: Integer): UnicodeString;
  begin
    Result := UnicodeString(GetEnumName(AType, AValue));
  end;

begin
  Visit('error.position', TopazErrorPositionDescription);
  Visit('error.syntaxName', TopazSyntaxErrorName);
  Visit('error.runtimeName', TopazRuntimeErrorName);
  Visit('error.warningName', TopazWarningName);
  Visit('error.otherName', TopazOtherErrorName);
  Visit('error.word', TopazErrorWord);

  for Syntax in TTopazSyntaxErrorCode do
    Visit('syntax.' + Name(TypeInfo(TTopazSyntaxErrorCode), Ord(Syntax)), TopazSyntaxErrorNames[Syntax]);
  for Runtime in TTopazRuntimeErrorCode do
    Visit('runtime.' + Name(TypeInfo(TTopazRuntimeErrorCode), Ord(Runtime)), TopazRuntimeErrorNames[Runtime]);
  for Warning in TTopazWarningCode do
    Visit('warning.' + Name(TypeInfo(TTopazWarningCode), Ord(Warning)), TopazWarningNames[Warning]);
  for Hint in TTopazHintDirectiveKind do
    Visit('hint.' + Name(TypeInfo(TTopazHintDirectiveKind), Ord(Hint)), TopazHintDirectivesMessages[Hint]);
  for I := Low(TopazHelpInfo) to High(TopazHelpInfo) do
    Visit('help.' + UnicodeString(IntToStr(I)), TopazHelpInfo[I]);

  Visit('tui.MenuBar.File', TTUIStrings.MenuBar.&File);
  Visit('tui.MenuBar.Edit', TTUIStrings.MenuBar.Edit);
  Visit('tui.MenuBar.View', TTUIStrings.MenuBar.View);
  Visit('tui.MenuBar.Run', TTUIStrings.MenuBar.Run);
  Visit('tui.MenuBar.Window', TTUIStrings.MenuBar.Window);
  Visit('tui.MenuBar.Help', TTUIStrings.MenuBar.Help);
  Visit('tui.Windows.Editor', TTUIStrings.Windows.Editor);
  Visit('tui.Windows.Messages', TTUIStrings.Windows.Messages);
  Visit('tui.Windows.Output', TTUIStrings.Windows.Output);
  Visit('tui.Windows.Debugger', TTUIStrings.Windows.Debugger);
  Visit('tui.Windows.DebuggerByteCode', TTUIStrings.Windows.DebuggerByteCode);
  Visit('tui.Windows.DebuggerVariables', TTUIStrings.Windows.DebuggerVariables);
  Visit('tui.Windows.DebuggerCallStack', TTUIStrings.Windows.DebuggerCallStack);
  Visit('tui.Windows.DebuggerRuntime', TTUIStrings.Windows.DebuggerRuntime);
  Visit('tui.Windows.DebuggerFrame', TTUIStrings.Windows.DebuggerFrame);
  Visit('tui.Windows.DebuggerActiveFrame', TTUIStrings.Windows.DebuggerActiveFrame);
  Visit('tui.Windows.DebuggerLocals', TTUIStrings.Windows.DebuggerLocals);
  Visit('tui.Windows.DebuggerRegisters', TTUIStrings.Windows.DebuggerRegisters);
  Visit('tui.Windows.DebuggerFullByteCodeDump', TTUIStrings.Windows.DebuggerFullByteCodeDump);
  Visit('tui.Windows.DebuggerPosition', TTUIStrings.Windows.DebuggerPosition);
  Visit('tui.Windows.DebuggerCurrentInstruction', TTUIStrings.Windows.DebuggerCurrentInstruction);
  Visit('tui.Windows.DebuggerBreakpoint', TTUIStrings.Windows.DebuggerBreakpoint);
  Visit('tui.Windows.DebuggerCurrentModule', TTUIStrings.Windows.DebuggerCurrentModule);
  Visit('tui.Windows.DebuggerFile', TTUIStrings.Windows.DebuggerFile);
  Visit('tui.Windows.DebuggerAsync', TTUIStrings.Windows.DebuggerAsync);
  Visit('tui.Windows.DebuggerCriticalSection', TTUIStrings.Windows.DebuggerCriticalSection);
  Visit('tui.Windows.DebuggerInstruction', TTUIStrings.Windows.DebuggerInstruction);
  Visit('tui.Windows.DebuggerStackFrameCount', TTUIStrings.Windows.DebuggerStackFrameCount);
  Visit('tui.Windows.DebuggerActiveStackFrame', TTUIStrings.Windows.DebuggerActiveStackFrame);
  Visit('tui.Windows.DebuggerSourcePosition', TTUIStrings.Windows.DebuggerSourcePosition);
  Visit('tui.Windows.DebuggerFrameStateFormat', TTUIStrings.Windows.DebuggerFrameStateFormat);
  Visit('tui.Windows.DebuggerMainFrame', TTUIStrings.Windows.DebuggerMainFrame);
  Visit('tui.Windows.DebuggerNoActiveChunk', TTUIStrings.Windows.DebuggerNoActiveChunk);
  Visit('tui.Windows.DebuggerArgumentStack', TTUIStrings.Windows.DebuggerArgumentStack);
  Visit('tui.Windows.DebuggerLoadedModules', TTUIStrings.Windows.DebuggerLoadedModules);
  Visit('tui.Windows.DebuggerYes', TTUIStrings.Windows.DebuggerYes);
  Visit('tui.Windows.DebuggerNo', TTUIStrings.Windows.DebuggerNo);
  Visit('tui.Windows.DebuggerStateInitial', TTUIStrings.Windows.DebuggerStateInitial);
  Visit('tui.Windows.DebuggerStateRunning', TTUIStrings.Windows.DebuggerStateRunning);
  Visit('tui.Windows.DebuggerStateSuspended', TTUIStrings.Windows.DebuggerStateSuspended);
  Visit('tui.Windows.DebuggerStateFinished', TTUIStrings.Windows.DebuggerStateFinished);
  Visit('tui.Windows.DebuggerStateUnknown', TTUIStrings.Windows.DebuggerStateUnknown);
  Visit('tui.Windows.DebuggerImported', TTUIStrings.Windows.DebuggerImported);
  Visit('tui.Windows.DebuggerNone', TTUIStrings.Windows.DebuggerNone);
  Visit('tui.Windows.DebuggerEmpty', TTUIStrings.Windows.DebuggerEmpty);
  Visit('tui.Windows.DebuggerNoStackFrames', TTUIStrings.Windows.DebuggerNoStackFrames);
  Visit('tui.Windows.DebuggerNoStackFrameVariables', TTUIStrings.Windows.DebuggerNoStackFrameVariables);
  Visit('tui.Windows.DebuggerUnassigned', TTUIStrings.Windows.DebuggerUnassigned);
  Visit('tui.Windows.DebuggerMissingVariable', TTUIStrings.Windows.DebuggerMissingVariable);
  Visit('tui.Windows.DebuggerAnyValue', TTUIStrings.Windows.DebuggerAnyValue);
  Visit('tui.Windows.DebuggerFunctionValue', TTUIStrings.Windows.DebuggerFunctionValue);
  Visit('tui.Windows.DebuggerUninitialized', TTUIStrings.Windows.DebuggerUninitialized);
  Visit('tui.Windows.DebuggerUnknownValue', TTUIStrings.Windows.DebuggerUnknownValue);
  Visit('tui.File.NewModule', TTUIStrings.&File.NewModule);
  Visit('tui.File.NewPackage', TTUIStrings.&File.NewPackage);
  Visit('tui.File.Save', TTUIStrings.&File.Save);
  Visit('tui.File.SaveAll', TTUIStrings.&File.SaveAll);
  Visit('tui.File.SaveAs', TTUIStrings.&File.SaveAs);
  Visit('tui.File.Open', TTUIStrings.&File.Open);
  Visit('tui.File.OpenRecent', TTUIStrings.&File.OpenRecent);
  Visit('tui.File.Settings', TTUIStrings.&File.Settings);
  Visit('tui.File.Exit', TTUIStrings.&File.&Exit);
  Visit('tui.Edit.Undo', TTUIStrings.Edit.Undo);
  Visit('tui.Edit.Redo', TTUIStrings.Edit.Redo);
  Visit('tui.Edit.Copy', TTUIStrings.Edit.Copy);
  Visit('tui.Edit.Cut', TTUIStrings.Edit.Cut);
  Visit('tui.Edit.Paste', TTUIStrings.Edit.Paste);
  Visit('tui.Edit.Delete', TTUIStrings.Edit.Delete);
  Visit('tui.Edit.SelectAll', TTUIStrings.Edit.SelectAll);
  Visit('tui.Edit.Find', TTUIStrings.Edit.Find);
  Visit('tui.Edit.Replace', TTUIStrings.Edit.Replace);
  Visit('tui.Edit.FindNext', TTUIStrings.Edit.FindNext);
  Visit('tui.Edit.ReplaceNext', TTUIStrings.Edit.ReplaceNext);
  Visit('tui.Edit.ReplaceAll', TTUIStrings.Edit.ReplaceAll);
  Visit('tui.Edit.SearchFor', TTUIStrings.Edit.SearchFor);
  Visit('tui.Edit.ReplaceWith', TTUIStrings.Edit.ReplaceWith);
  Visit('tui.Edit.FindMatchFound', TTUIStrings.Edit.FindMatchFound);
  Visit('tui.Edit.FindMatchNotFound', TTUIStrings.Edit.FindMatchNotFound);
  Visit('tui.Edit.Indent', TTUIStrings.Edit.Indent);
  Visit('tui.Edit.Outdent', TTUIStrings.Edit.Outdent);
  Visit('tui.Edit.ClearMessages', TTUIStrings.Edit.ClearMessages);
  Visit('tui.Edit.CopyMessages', TTUIStrings.Edit.CopyMessages);
  Visit('tui.Settings.Language', TTUIStrings.Settings.Language);
  Visit('tui.Settings.LanguageTab', TTUIStrings.Settings.LanguageTab);
  Visit('tui.Settings.ThemesTab', TTUIStrings.Settings.ThemesTab);
  Visit('tui.Settings.EditorTab', TTUIStrings.Settings.EditorTab);
  Visit('tui.Settings.AppearanceTab', TTUIStrings.Settings.AppearanceTab);
  Visit('tui.Settings.BehaviorTab', TTUIStrings.Settings.BehaviorTab);
  Visit('tui.Settings.ShowLineNumbers', TTUIStrings.Settings.ShowLineNumbers);
  Visit('tui.Settings.SyntaxHighlighting', TTUIStrings.Settings.SyntaxHighlighting);
  Visit('tui.Settings.ShowStatusBar', TTUIStrings.Settings.ShowStatusBar);
  Visit('tui.Settings.StatusLineFormat', TTUIStrings.Settings.StatusLineFormat);
  Visit('tui.Settings.ShowWindowBorderButtons', TTUIStrings.Settings.ShowWindowBorderButtons);
  Visit('tui.Settings.EnableKeyboardMenu', TTUIStrings.Settings.EnableKeyboardMenu);
  Visit('tui.Settings.ConfirmModifiedTabClose', TTUIStrings.Settings.ConfirmModifiedTabClose);
  Visit('tui.Settings.EnableAutoSave', TTUIStrings.Settings.EnableAutoSave);
  Visit('tui.Settings.AutoSaveOverwrite', TTUIStrings.Settings.AutoSaveOverwrite);
  Visit('tui.Settings.AutoSaveRecovery', TTUIStrings.Settings.AutoSaveRecovery);
  Visit('tui.Settings.SystemLanguage', TTUIStrings.Settings.SystemLanguage);
  Visit('tui.Settings.ThemeLight', TTUIStrings.Settings.ThemeLight);
  Visit('tui.Settings.ThemeDark', TTUIStrings.Settings.ThemeDark);
  Visit('tui.Settings.ThemeDracula', TTUIStrings.Settings.ThemeDracula);
  Visit('tui.Settings.ThemeNord', TTUIStrings.Settings.ThemeNord);
  Visit('tui.Settings.ThemeSolarizedLight', TTUIStrings.Settings.ThemeSolarizedLight);
  Visit('tui.Settings.ThemeSolarizedDark', TTUIStrings.Settings.ThemeSolarizedDark);
  Visit('tui.Settings.ThemeMonokai', TTUIStrings.Settings.ThemeMonokai);
  Visit('tui.Settings.ThemeGruvboxLight', TTUIStrings.Settings.ThemeGruvboxLight);
  Visit('tui.Settings.ThemeGruvboxDark', TTUIStrings.Settings.ThemeGruvboxDark);
  Visit('tui.Settings.ThemeTokyoNight', TTUIStrings.Settings.ThemeTokyoNight);
  Visit('tui.Settings.ThemeCatppuccinMocha', TTUIStrings.Settings.ThemeCatppuccinMocha);
  Visit('tui.Settings.ThemeGitHubLight', TTUIStrings.Settings.ThemeGitHubLight);
  Visit('tui.Settings.ThemeGitHubDark', TTUIStrings.Settings.ThemeGitHubDark);
  Visit('tui.Settings.ThemeOcean', TTUIStrings.Settings.ThemeOcean);
  Visit('tui.Settings.ThemeForest', TTUIStrings.Settings.ThemeForest);
  Visit('tui.Settings.ThemeOneDark', TTUIStrings.Settings.ThemeOneDark);
  Visit('tui.Settings.ThemeOneLight', TTUIStrings.Settings.ThemeOneLight);
  Visit('tui.Settings.ThemeCobalt', TTUIStrings.Settings.ThemeCobalt);
  Visit('tui.Settings.ThemeAyuDark', TTUIStrings.Settings.ThemeAyuDark);
  Visit('tui.Settings.ThemeAyuLight', TTUIStrings.Settings.ThemeAyuLight);
  Visit('tui.Settings.ThemeMaterial', TTUIStrings.Settings.ThemeMaterial);
  Visit('tui.Settings.ThemeEverforest', TTUIStrings.Settings.ThemeEverforest);
  Visit('tui.Settings.ThemeSynthwave', TTUIStrings.Settings.ThemeSynthwave);
  Visit('tui.Settings.ThemeNightOwl', TTUIStrings.Settings.ThemeNightOwl);
  Visit('tui.Settings.ThemeHighContrast', TTUIStrings.Settings.ThemeHighContrast);
  Visit('tui.Settings.Apply', TTUIStrings.Settings.Apply);
  Visit('tui.Settings.Cancel', TTUIStrings.Settings.Cancel);
  Visit('tui.Confirmations.UnsavedTab', TTUIStrings.Confirmations.UnsavedTab);
  Visit('tui.Confirmations.CloseWithoutSaving', TTUIStrings.Confirmations.CloseWithoutSaving);
  Visit('tui.Confirmations.CloseTab', TTUIStrings.Confirmations.CloseTab);
  Visit('tui.Confirmations.ExitTitle', TTUIStrings.Confirmations.ExitTitle);
  Visit('tui.Confirmations.ExitWithoutSaving', TTUIStrings.Confirmations.ExitWithoutSaving);
  Visit('tui.Confirmations.UnsavedTabExit', TTUIStrings.Confirmations.UnsavedTabExit);
  Visit('tui.Confirmations.UnnamedTabExit', TTUIStrings.Confirmations.UnnamedTabExit);
  Visit('tui.Commands.Run', TTUIStrings.Commands.Run);
  Visit('tui.Commands.RunToCursor', TTUIStrings.Commands.RunToCursor);
  Visit('tui.Commands.Debug', TTUIStrings.Commands.Debug);
  Visit('tui.Commands.MessagesPanel', TTUIStrings.Commands.MessagesPanel);
  Visit('tui.Commands.CascadeWindows', TTUIStrings.Commands.CascadeWindows);
  Visit('tui.Commands.MinimizeWindow', TTUIStrings.Commands.MinimizeWindow);
  Visit('tui.Commands.MaximizeRestoreWindow', TTUIStrings.Commands.MaximizeRestoreWindow);
  Visit('tui.Commands.NextWindow', TTUIStrings.Commands.NextWindow);
  Visit('tui.Commands.PreviousWindow', TTUIStrings.Commands.PreviousWindow);
  Visit('tui.Commands.RestoreMinimizedWindows', TTUIStrings.Commands.RestoreMinimizedWindows);
  Visit('tui.Commands.DebugContinue', TTUIStrings.Commands.DebugContinue);
  Visit('tui.Commands.DebugStep', TTUIStrings.Commands.DebugStep);
  Visit('tui.Commands.Pause', TTUIStrings.Commands.Pause);
  Visit('tui.Commands.Resume', TTUIStrings.Commands.Resume);
  Visit('tui.Commands.Stop', TTUIStrings.Commands.Stop);
  Visit('tui.Commands.About', TTUIStrings.Commands.About);
  Visit('tui.Commands.Untitled', TTUIStrings.Commands.Untitled);
  Visit('tui.Commands.RunCompleted', TTUIStrings.Commands.RunCompleted);
  Visit('tui.Dialogs.OpenFile', TTUIStrings.Dialogs.OpenFile);
  Visit('tui.Dialogs.SaveFile', TTUIStrings.Dialogs.SaveFile);
  Visit('tui.Dialogs.FileName', TTUIStrings.Dialogs.FileName);
  Visit('tui.Dialogs.Open', TTUIStrings.Dialogs.Open);
  Visit('tui.Dialogs.Save', TTUIStrings.Dialogs.Save);
  Visit('tui.Dialogs.Cancel', TTUIStrings.Dialogs.Cancel);
  Visit('tui.Dialogs.SelectFile', TTUIStrings.Dialogs.SelectFile);
  Visit('tui.Dialogs.EnterFileName', TTUIStrings.Dialogs.EnterFileName);
  Visit('tui.Dialogs.FileNotFound', TTUIStrings.Dialogs.FileNotFound);
  Visit('tui.Dialogs.FileExistsOverwrite', TTUIStrings.Dialogs.FileExistsOverwrite);
  Visit('tui.Dialogs.CannotListDirectory', TTUIStrings.Dialogs.CannotListDirectory);
  TTUIStrings.Settings.LightTheme := TTUIStrings.Settings.ThemeLight;
  TTUIStrings.Settings.DarkTheme := TTUIStrings.Settings.ThemeDark;
end;

procedure TranslateErrorsResCUSTOM(const AName: UnicodeString);
var
  FileName: UnicodeString;
  Applier: TTopazTextApplier;
begin
  FileName := TopazFindTranslationFile(AName);
  if (FileName = '') or not TopazLoadTranslation(FileName) then begin
    TranslateErrorsResENGLISH;
    exit;
  end;

  if (TopazTranslationLanguage = 'pl') or (Copy(TopazTranslationLanguage, 1, 3) = 'pl-') then
    TranslateErrorsResPOLISH
  else
    TranslateErrorsResENGLISH;

  Applier := TTopazTextApplier.Create;
  try
    TopazVisitTexts(@Applier.Apply);
  finally
    Applier.Free;
  end;
end;

procedure TranslateErrorsRes(AName: UnicodeString = '');
var
  Code: UnicodeString;
  p: SizeInt;
begin
  TopazClearTranslation;

  if SameText(ExtractFileExt(String(AName)), '.po') then begin
    TranslateErrorsResCUSTOM(AName);
    exit;
  end;

  Code := AName;
  p := Pos('-', Code);
  if p > 0 then
    Delete(Code, p, Length(Code));

  case TopazLowerCase(Code) of
    'en': TranslateErrorsResENGLISH;
    'pl': TranslateErrorsResPOLISH;
    'auto': TranslateErrorsResSYSTEM;
    else TranslateErrorsResCUSTOM(AName);
  end;
end;

function TopazExportTranslation(const ALanguage: UnicodeString): UnicodeString;
var
  Source, Target: TTopazTextCollector;
  Message: TTopazMessage;
  Code, Text, Translation: UnicodeString;
  I: Integer;
begin
  Source := TTopazTextCollector.Create;
  Target := TTopazTextCollector.Create;
  try
    TranslateErrorsRes('en');
    TopazVisitTexts(@Source.Collect);
    TranslateErrorsRes(ALanguage);
    TopazVisitTexts(@Target.Collect);

    if TopazTranslationLoaded then
      Result := TopazPOHeader(TopazTranslationLanguage)
    else if TopazMessageLanguage = tmlPolish then
      Result := TopazPOHeader('pl')
    else
      Result := TopazPOHeader('en');

    for I := 0 to High(Source.Keys) do begin
      Translation := '';
      if (I <= High(Target.Texts)) and (Target.Texts[I] <> Source.Texts[I]) then
        Translation := Target.Texts[I];
      Result := Result + TopazPOEntry(Source.Keys[I], Source.Texts[I], Translation);
    end;

    for Message in TTopazMessage do begin
      Code := TopazMessageCode(Message);
      Text := TopazMessageText(Message, tmlEnglish);
      Translation := TopazTranslated(Code, TopazMessageText(Message, TopazMessageLanguage));
      if Translation = Text then
        Translation := '';
      Result := Result + TopazPOEntry(Code, Text, Translation);
    end;
  finally
    Source.Free;
    Target.Free;
  end;
end;

initialization
  TranslateErrorsResSYSTEM;

end.
