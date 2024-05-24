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
  Windows, Sockets,
  {$ENDIF}
  Classes, SysUtils, CustApp, Math,
  Topaz.SourceUtils, Topaz.ErrorCodes, Topaz.Console,
  Topaz.ByteCode.Interpreter;

{$R *.res}

type

  { TTopazXApplication }

  TTopazXApplication = class(TCustomApplication)
  protected
    WelcomeShown: Boolean;
    VM: TTopazXVirtualMachine;
    UserCode, UserInput: TTopazSourceString;
    NestedCount, Comment: SizeInt;
    ASMActive: Boolean;

    procedure DoRun; override;
  public
    constructor Create(TheOwner: TComponent); override;
    destructor Destroy; override;

    procedure HandleException(Sender: TObject); override;
    procedure ShowException(E: Exception); override;
  end;

procedure TTopazXApplication.DoRun;
begin
  IsConsole := true;
  //UserInput := ;

  vm.Run('', 'const c := "dds"; var a, b{** koment}: integer; begin var a: double; end;');
  WriteLn('hello');

  Terminate;
end;

constructor TTopazXApplication.Create(TheOwner: TComponent);
begin
  inherited Create(TheOwner);

  StopOnException := false;
  WelcomeShown := false;

  VM := TTopazXVirtualMachine.Create;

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
  if not (ExceptObject is Exception) then begin
    TTopazConsole.ErrorTextColor := ccRed;
    SetLength(Buf, ExceptionErrorMessage(ExceptObject, ExceptAddr, @Buf[1], 255));
    WriteLn(StdErr, WideFormat(TOPAZ_RS_ERROR_MSG_NATIVE, [ExceptObject.ClassName, Buf]));
    TTopazConsole.ResetColors(tcsError);
  end else
    inherited HandleException(Sender);
end;

procedure TTopazXApplication.ShowException(E: Exception);
begin
  TTopazConsole.ErrorTextColor := ccRed;
  if (E is ETopazSourceError) and not Assigned(ETopazSourceError(E).Interpreter) then
    WriteLn(StdErr, ETopazSourceError(E).ToString)
  else
    WriteLn(StdErr, WideFormat(TOPAZ_RS_ERROR_MSG_NATIVE, [E.ClassName, E.Message]));
  TTopazConsole.ResetColors(tcsError);
end;

var
  Application: TTopazXApplication;
  {$IFDEF WINDOWS} OldConsoleEncoding: TSystemCodePage; {$ENDIF}

begin
  {$IFDEF WINDOWS}
  //SetConsoleTitle(PChar('Topaz ' + '%d.%d.%d'.Format([TTopazInterpreter.TOPAZ_MAJOR, TTopazInterpreter.TOPAZ_MINOR, TTopazInterpreter.TOPAZ_RELEASE])));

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
  ReadLn;
  {$ENDIF}
end.

