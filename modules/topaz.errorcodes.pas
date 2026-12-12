{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Error Codes And Their Descriptions
}

unit Topaz.ErrorCodes;

{$codepage utf8}
{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, gettext;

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
    recValueOutOfRange, recMissingArguments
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
  TopazOtherErrorName: UnicodeString;

  TopazSyntaxErrorNames: array[TTopazSyntaxErrorCode] of UnicodeString;
  TopazRuntimeErrorNames: array[TTopazRuntimeErrorCode] of UnicodeString;
  TopazWarningNames: array[TTopazWarningCode] of UnicodeString;

  TopazHelpInfo: array[0..26] of UnicodeString;

  function GetSystemLanguage: UnicodeString;
  procedure TranslateErrorsRes(AName: UnicodeString = '');

implementation

uses Topaz.SourceUtils, Topaz.Parser.Common;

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
  TopazSyntaxErrorNames[secInvalidEscape] := 'Invalid escape sequence in enhanced string: \%s.';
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
  TopazRuntimeErrorNames[recInvalidUnary] := 'Unary operator is not overloaded: %s "%s".';
  TopazRuntimeErrorNames[recInvalidBinary] := 'Binary operator is not overloaded: "%s" %s "%s".';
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
  TopazRuntimeErrorNames[recMissingArguments] := 'The call to %s needs at least %s argument(s), but %s were given.';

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
  TopazHelpInfo[9] := 'Changes the language of all messages to the one given as a parameter: en - English (default), pl - Polish, auto - automatic language detection).';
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
  TopazHelpInfo[21] := 'module file';
  TopazHelpInfo[22] := 'Opens the specified module source file in the terminal IDE.';
  TopazHelpInfo[23] := '0-4';
  TopazHelpInfo[24] := 'Sets bytecode optimization level: 0 disables optimization, 1-4 enables the optimizations.';
  TopazHelpInfo[25] := 'Enables or disables Rust-style source snippets in error messages (default: true).';
  TopazHelpInfo[26] := 'true or false';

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
    FileNotFound := 'File not found: %s';
    FileExistsOverwrite := 'File exists; press Save again to overwrite.';
    CannotListDirectory := 'Cannot list directory: %s';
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
  TopazSyntaxErrorNames[secInvalidEscape] := 'Nieprawidłowa sekwencja wyjścia w rozszerzonym łańcuchu: \%s.';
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
  TopazRuntimeErrorNames[recInvalidUnary] := 'Operator jednoargumentowy nie jest przeciążony: %s „%s”.';
  TopazRuntimeErrorNames[recInvalidBinary] := 'Operator dwuargumentowy nie jest przeciążony: „%s” %s „%s”.';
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
  TopazRuntimeErrorNames[recMissingArguments] := 'Wywołanie %s wymaga co najmniej %s argumentów, a podano %s.';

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
  TopazHelpInfo[9] := 'Zmienia język wszystkich komunikatów na określony w parametrze: en - angielski (domyślny), pl - polski, auto - automatyczne wykrywanie języka).';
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
  TopazHelpInfo[21] := 'plik modułu';
  TopazHelpInfo[22] := 'Otwiera wskazany plik źródłowy modułu w nowej karcie edytora po uruchomieniu terminalowego IDE.';
  TopazHelpInfo[23] := '0-4';
  TopazHelpInfo[24] := 'Ustawia poziom optymalizacji kodu bajtowego: 0 wyłącza optymalizację, a 1-4 je włącza.';
  TopazHelpInfo[25] := 'Włącza lub wyłącza wycinki kodu źródłowego w komunikatach błędów (domyślnie true).';
  TopazHelpInfo[26] := 'true lub false';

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
    UnsavedTabExit := 'Karta "%s" zawiera niezapisane zmiany. Zamknąć bez zapisywania?';
    UnnamedTabExit := 'Karta "%s" nie ma nazwy pliku. Zamknąć bez zapisywania?';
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
    FileNotFound := 'Nie znaleziono pliku: %s';
    FileExistsOverwrite := 'Plik istnieje; naciśnij Zapisz ponownie, aby go zastąpić.';
    CannotListDirectory := 'Nie można wyświetlić zawartości folderu: %s';
  end;
end;

procedure TranslateErrorsResSYSTEM; inline;
begin
  TranslateErrorsRes(GetSystemLanguage);
end;

procedure TranslateErrorsResCUSTOM(const AFileName: UnicodeString);
begin
  if not FileExists(AFileName) then begin
    TranslateErrorsResENGLISH;
    exit;
  end;

  //...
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

procedure TranslateErrorsRes(AName: UnicodeString = '');
var
  p: SizeInt;
begin
  p := Pos('-', AName);
  if p > 0 then
    Delete(AName, p, Length(AName));

  case TopazLowerCase(AName) of
    'en': TranslateErrorsResENGLISH;
    'pl': TranslateErrorsResPOLISH;
    'auto': TranslateErrorsResSYSTEM;
    else TranslateErrorsResCUSTOM(AName);
  end;
end;

initialization
  TranslateErrorsResSYSTEM;

end.
