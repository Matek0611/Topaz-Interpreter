program topazinspector;

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}
  cthreads,
  {$ENDIF}
  Classes, TopazInspector.Protocol;

var
  Server: TTIPServer;

begin
  Server := TTIPServer.Create;
  try
    Server.Run;
  finally
    Server.Free;
  end;
end.

