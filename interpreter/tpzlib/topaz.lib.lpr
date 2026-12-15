{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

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

