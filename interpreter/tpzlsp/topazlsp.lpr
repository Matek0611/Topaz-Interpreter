{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

program topazlsp;

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}
  cthreads,
  {$ENDIF}
  Classes, SysUtils, CustApp,
  Topaz.LSP, Topaz.NativesAPI, Topaz.ErrorCodes;

type

  { TTopazLSP }

  TTopazLSP = class(TCustomApplication)
  protected
    procedure DoRun; override;
  public
    constructor Create(TheOwner: TComponent); override;
    procedure WriteHelp; virtual;
  end;

{ TTopazLSP }

procedure TTopazLSP.DoRun;
var
  Server: TTopazLSPServer;
  Value: String;
begin
  if HasOption('h', 'help') then begin
    WriteHelp;
    Terminate;
    exit;
  end;

  if HasOption('w', 'version') then begin
    writeln('topaz-lsp ', TOPAZ_MAJOR, '.', TOPAZ_MINOR);
    Terminate;
    exit;
  end;

  Value := Trim(GetOptionValue('p', 'packages')).DeQuotedString;
  if (Value <> '') and DirectoryExists(Value) then
    TOPAZ_DEFAULT_PACKAGES_PATH := TopazUTF8Decode(IncludeTrailingPathDelimiter(ExpandFileName(Value)));

  Value := Trim(GetOptionValue('l', 'language')).DeQuotedString;
  if Value = '' then
    Value := 'en';
  TranslateErrorsRes(TopazUTF8Decode(Value));

  Server := TTopazLSPServer.Create;
  try
    Server.Run;
    ExitCode := Server.ExitCode;
  finally
    Server.Free;
  end;
  Terminate;
end;

constructor TTopazLSP.Create(TheOwner: TComponent);
begin
  inherited Create(TheOwner);

  StopOnException := True;
end;

procedure TTopazLSP.WriteHelp;
begin
  writeln('Usage: ', ExeName, ' [--packages=<directory>] [--language=en|pl|auto]');
  writeln('The server speaks the Language Server Protocol over standard input and output.');
end;

var
  Application: TTopazLSP;

{$R *.res}

begin
  Application := TTopazLSP.Create(nil);
  Application.Title := 'Topaz LSP';
  Application.Run;
  Application.Free;
end.
