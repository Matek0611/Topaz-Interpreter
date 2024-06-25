{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Fast Interpreter Main Program
}

program topazx;

{$mode objfpc}{$H+}
{$codepage utf8}
{$macro on}

{$IFDEF DEBUG}
  {$DEFINE DEBUG_STOP}
{$ENDIF}

uses
  {$IFDEF UNIX}
  cthreads,
  {$ENDIF}
  {$IFDEF WINDOWS}
  Windows,
  {$ENDIF}
  Classes, SysUtils, CustApp, Math, iostream,
  Topaz.SourceUtils, Topaz.ErrorCodes, Topaz.Console, Topaz.NativesAPI,
  Topaz.ByteCode.Interpreter;

{$R *.res}

type

  { TTopazXApplication }

  TTopazXApplication = class(TCustomApplication)
  protected
    WelcomeShown: Boolean;
    VM: TTopazXVirtualMachine;
    UserCode, UserInput: TTopazSourceString;
    Interactive: Boolean;

    procedure DoRun; override;
  public
    constructor Create(TheOwner: TComponent); override;
    destructor Destroy; override;

    procedure HandleException(Sender: TObject); override;
    procedure ShowException(E: Exception); override;
  end;

procedure TTopazXApplication.DoRun;
begin
  if HasOption('w', 'version') then begin
    ConsoleWriteLine('');
    exit;
  end;

  if HasOption('?') or HasOption('h', 'help') then begin
    ConsoleWriteLine('');
    exit;
  end;

  UserInput := ConsoleReadLine;

  vm.Run('', '{const c := 2;} var a, b{** koment}: integer; begin var a: double; end;');
  ConsoleWriteLine(UserInput);

  Terminate;
end;

constructor TTopazXApplication.Create(TheOwner: TComponent);
var
  pom: String;
begin
  inherited Create(TheOwner);

  IsConsole := true;
  CaseSensitiveOptions := false;
  StopOnException := false;
  WelcomeShown := false;
  Interactive := HasOption('i', 'interactive');

  VM := TTopazXVirtualMachine.Create;

  case LowerCase(GetOptionValue('v', 'verbosity')) of
    's', 'silent':
      VM.Verbosity := vmvSilent;
    'm', 'moderate':
      VM.Verbosity := vmvModerate;
    'l', 'loud':
      VM.Verbosity := vmvLoud;
  end;

  pom := Trim(GetOptionValue('c', 'corepath')).DeQuotedString;
  if (pom <> '') and DirectoryExists(pom) then
    VM.CorePath := {%H-}pom;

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
    TTopazConsole.ErrorTextColor := ccRed;
    SetLength(Buf, ExceptionErrorMessage(ExceptObject, ExceptAddr, @Buf[1], 255));
    ConsoleError(WideFormat(TOPAZ_RS_ERROR_MSG_NATIVE, [ExceptObject.ClassName, Buf]));
    TTopazConsole.ResetColors(tcsError);
  end else
    inherited HandleException(Sender);
end;

procedure TTopazXApplication.ShowException(E: Exception);
begin
  if VM.Verbosity = vmvSilent then exit;

  TTopazConsole.ErrorTextColor := ccRed;
  if (E is ETopazSourceError) and not Assigned(ETopazSourceError(E).Interpreter) then
    ConsoleError(ETopazSourceError(E).ToString)
  else
    ConsoleError(WideFormat(TOPAZ_RS_ERROR_MSG_NATIVE, [E.ClassName, E.Message]));
  TTopazConsole.ResetColors(tcsError);
end;

var
  Application: TTopazXApplication;
  {$IFDEF WINDOWS} OldConsoleEncoding: TSystemCodePage; {$ENDIF}

begin
  {$IFDEF WINDOWS}
  SetConsoleTitle(PChar('Topaz ' + '%d.%d.%d'.Format([TOPAZ_MAJOR, TOPAZ_MINOR, TOPAZ_RELEASE])));

  OldConsoleEncoding := GetConsoleOutputCP;
  SetConsoleOutputCP(CP_UTF16);
  {$ENDIF}

  Application := TTopazXApplication.Create(nil);
  try
    Application.Title := 'Topaz';
    Application.Run;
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

