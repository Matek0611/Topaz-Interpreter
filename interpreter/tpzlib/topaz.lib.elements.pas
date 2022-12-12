unit topaz.lib.elements;

{$mode objfpc}{$H+}

{$macro on}
{$ifdef windows}
  {$define tpzcall := stdcall}
{$else}
  {$define tpzcall := cdecl}
{$endif}

interface

uses
  Classes, SysUtils, Topaz.Interpreter;

function TopazLibVersion: QWord; tpzcall;
function CreateTopazInterpreter(out AEngine: ITopazEngine): Boolean; tpzcall;
function FreeTopazInterpreter(var AEngine: ITopazEngine): Boolean; tpzcall;
function IsCtrlSignalActivated: Boolean; tpzcall;

implementation

function TopazLibVersion: QWord; tpzcall;
begin
  Result := TTopazInterpreter.TOPAZ_FULL_VERSION;
end;

function CreateTopazInterpreter(out AEngine: ITopazEngine): Boolean; tpzcall;
begin
  Result := false;

  try
    AEngine := TTopazInterpreter.Create;
    Result := true;
  except
    on Exception do AEngine := nil;
  end;
end;

function FreeTopazInterpreter(var AEngine: ITopazEngine): Boolean; tpzcall;
begin
  if not Assigned(AEngine) then exit(false);
  Result := true;

  try
    AEngine._Release;
  except
    on Exception do Result := false;
  end;
end;

function IsCtrlSignalActivated: Boolean; tpzcall;
begin
  Result := IsCtrlCPressed;
end;

end.

