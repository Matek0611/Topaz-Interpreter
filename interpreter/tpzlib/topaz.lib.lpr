library topaz.lib;

{$mode objfpc}{$H+}

uses
  {$ifdef unix}cthreads,{$endif}
  Classes, topaz.lib.elements;

{$R *.res}

exports
  TopazFullVersion,
  TopazIsKeyboardInterrupted,
  TopazIsValidInterpreterHandle,
  TopazCreateInterpreter, TopazFreeInterpreter,
  TopazSetInterpreterEvent,
  TopazSetPackagesPath, TopazRunCode, TopazRunFile, TopazStopExecution,
  TopazGetExitCode, TopazGetLastError;

begin
end.

