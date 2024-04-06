library topaz.lib;

{$mode objfpc}{$H+}

uses
  Classes, topaz.lib.elements;

{$R *.res}

exports
  TopazFullVersion,
  TopazIsKeyboardInterrupted,
  TopazIsValidInterpreterHandle,
  TopazCreateInterpreter, TopazFreeInterpreter,
  TopazSetInterpreterEvent;

begin
end.

