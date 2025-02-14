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

uses
  {$IFDEF UNIX}
  cthreads,
  {$ENDIF}
  {$IFDEF DARWIN}
  MacOSAll, CocoaAll,
  {$ENDIF}
  {$IFDEF WINDOWS}
  Windows,
  {$ENDIF}
  Interfaces, Classes, SysUtils, CustApp, Math,
  Topaz.SourceUtils, Topaz.ErrorCodes, Topaz.NativesAPI, Topaz.CUI,
  Topaz.ByteCode.Interpreter;

{$R *.res}

type

  { TTopazXApplication }

  TTopazXApplication = class(TCustomApplication)
  protected
    VM: TTopazXVirtualMachine;
    UserCode, UserInput: TTopazSourceString;
    Interactive: Boolean;
    CUIEnabled: Boolean;

    procedure DoRun; override;
  public
    constructor Create(TheOwner: TComponent); override;
    destructor Destroy; override;

    procedure HandleException(Sender: TObject); override;
    procedure ShowException(E: Exception); override;
  end;

  procedure VMWarningEvent(AKind: TTopazWarningCode; AFileName, AMsg: UnicodeString;
    APos: TTopazSourcePosition);
  var
    msg: UnicodeString;
  begin
    msg := UnicodeFormat(TopazWarningName, [Ord(AKind)]) + ': ' + AMsg;

    if APos <> TTopazSourcePosition.Empty then
      msg := UnicodeFormat(TopazErrorPositionDescription, [AFileName, APos.Line, APos.Column]) + msg;

    ConsoleErrorLine(msg, ConsoleRGB(9, 105, 218));
  end;

procedure TTopazXApplication.DoRun;
var
  txt: UnicodeString;
  inputend: 0..2 = 0;
begin
  if Interactive then begin
    if CUIEnabled then begin
      //...

      Terminate;
      exit;
    end;

    ConsoleWrite('>>> ', ConsoleRGB(255, 124, 0));

    UserInput := ConsoleReadLine + LineEnding;
    txt := Trim(UserInput);

    while (txt <> '') or (inputend < 1) do begin
      ConsoleWrite('... ', ConsoleRGB(78, 5, 155));

      txt := Trim(ConsoleReadLine);
      UserInput += txt + LineEnding;

      if txt = '' then
        Inc(inputend)
      else
        inputend := 0;
    end;

    if not VM.Run(TOPAZ_CONSOLE_IO_NAME, UserInput) and VM.LastError.Occured then begin
      if VM.LastError.Kind = ETopazExit then
        Terminate(VM.LastError.Code)
      else begin
        ConsoleErrorLine(VM.LastError.Message, ConsoleRGB(255, 0, 0));

        if not Interactive then
          Terminate(VM.LastError.Code);
      end;
    end;
  end else begin
    try
      if not VM.RunFromFile(TopazArguments[0]) and (VM.LastError.Code = -2) then
        raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty, TTopazSourcePosition.Empty, secReadFile, [TopazArguments[0]]);
    finally
      if VM.LastError.Occured and (VM.LastError.Kind = ETopazExit) then
        Terminate(VM.LastError.Code)
      else
        Terminate;
    end;
  end;
end;

constructor TTopazXApplication.Create(TheOwner: TComponent);
var
  pom: String;
begin
  inherited Create(TheOwner);

  IsConsole := true;
  CaseSensitiveOptions := false;
  StopOnException := false;
  Interactive := HasOption('i', 'interactive') or not FileExists(TopazArguments[0]);

  if HasOption('virtual-terminal') then
    TerminalVirtualProcessing := true;

  CUIEnabled := not HasOption('simple-repl');

  VM := TTopazXVirtualMachine.Create;
  VM.OnWarning := @VMWarningEvent;

  case LowerCase(GetOptionValue('v', 'verbosity')) of
    's', 'silent':
      VM.Verbosity := vmvSilent;
    'm', 'moderate':
      VM.Verbosity := vmvModerate;
    'l', 'loud':
      VM.Verbosity := vmvLoud;
  end;

  pom := Trim(GetOptionValue('p', 'packages')).DeQuotedString;
  if (pom <> '') and DirectoryExists(pom) then
    VM.Packages.Path := {%H-}pom;

  pom := Trim(GetOptionValue('l', 'language')).DeQuotedString;
  if pom <> '' then
    TranslateErrorsRes(pom{%H-});

  {$IFDEF DEBUG}
  if FileExists(Location + 'heapinfo.txt') then
    DeleteFile(Location + 'heapinfo.txt');
  SetHeapTraceOutput(Location + 'heapinfo.txt');
  {$ENDIF}
end;

destructor TTopazXApplication.Destroy;
begin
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

var
  Application: TTopazXApplication;
  {$IFDEF WINDOWS} OldConsoleEncoding: TSystemCodePage; {$ENDIF}

begin
  {$IFDEF WINDOWS}
  SetConsoleTitle(PChar('Topaz ' + '%d.%d'.Format([TOPAZ_MAJOR, TOPAZ_MINOR])));

  OldConsoleEncoding := GetConsoleOutputCP;
  SetConsoleOutputCP(CP_UTF16);
  {$ENDIF}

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
  end;

  {$IFDEF WINDOWS}
  SetConsoleOutputCP(OldConsoleEncoding);
  {$ENDIF}

  {$IFDEF DEBUG_STOP}
  ConsoleReadChar;
  {$ENDIF}
end.

