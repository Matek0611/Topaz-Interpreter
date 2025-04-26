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
  Classes, SysUtils,
  Topaz.ByteCode.Types, Topaz.ErrorCodes, Topaz.ByteCode.Interpreter;

type // todo...

  TTopazInterpreterHandle = type Pointer;
  TTopazInterpreterEventKind = (iekInput := 0, iekOutput, iekError, iekHint);

function TopazFullVersion: QWord; tpzcall;
function TopazIsKeyboardInterrupted: Boolean; tpzcall;

function TopazIsValidInterpreterHandle(const AHandle: TTopazInterpreterHandle): Boolean; tpzcall;
function TopazCreateInterpreter(out AHandle: TTopazInterpreterHandle): Boolean; tpzcall;
function TopazFreeInterpreter(var AHandle: TTopazInterpreterHandle): Boolean; tpzcall;

procedure TopazSetInterpreterEvent(const AHandle: TTopazInterpreterHandle;
  const AKind: TTopazInterpreterEventKind; const AEvent: Pointer); tpzcall;

implementation

function TopazFullVersion: QWord; tpzcall;
begin
  Result := TTopazInterpreter.TOPAZ_FULL_VERSION;
end;

function TopazIsKeyboardInterrupted: Boolean; tpzcall;
begin
  Result := {%H-}IsCtrlCPressed;
end;

function TopazIsValidInterpreterHandle(const AHandle: TTopazInterpreterHandle
  ): Boolean; tpzcall;
begin
  Result := Assigned(AHandle) and (TTopazInterpreter(AHandle).FValidMark = TOPAZ_VALID_MARK);
end;

function TopazCreateInterpreter(out AHandle: TTopazInterpreterHandle): Boolean; tpzcall;
begin
  Result := false;

  try
    AHandle := TTopazInterpreter.Create;
    Result := true;
  except
    AHandle := nil;
  end;
end;

function TopazFreeInterpreter(var AHandle: TTopazInterpreterHandle): Boolean; tpzcall;
begin
  Result := false;

  if not TopazIsValidInterpreterHandle(AHandle) then
    exit;

  try
    TTopazInterpreter(AHandle).Free;
    Result := true;
  except
    AHandle := nil;
  end;
end;

procedure TopazSetInterpreterEvent(const AHandle: TTopazInterpreterHandle;
  const AKind: TTopazInterpreterEventKind; const AEvent: Pointer); tpzcall;
begin
  if not TopazIsValidInterpreterHandle(AHandle) then
    exit;

  case AKind of
    iekInput:
      TTopazInterpreter(AHandle).OnCustomStdIn := TTopazStdInProc(AEvent);
    iekOutput:
      TTopazInterpreter(AHandle).OnCustomStdOut := TTopazStdOutProc(AEvent);
    iekError:
      TTopazInterpreter(AHandle).OnCustomStdErr := TTopazStdErrProc(AEvent);
    iekHint:
      TTopazInterpreter(AHandle).OnCustomHintReport := TTopazHintReportProc(AEvent);
  end;
end;

end.

