library testdllfuncs;

{$mode objfpc}{$H+}

uses
  Classes, SysUtils, Interfaces, Dialogs, math;

procedure test1(p1: integer; p2: pchar); register;
begin
  ShowMessage(IntToStr(p1) + LineEnding + string(p2));
end;

procedure test2(p1: integer; p2: pchar); stdcall;
begin
  ShowMessage(IntToStr(p1) + LineEnding + string(p2));
end;

procedure test3(p1: integer; p2: pchar); safecall;
begin
  ShowMessage(IntToStr(p1) + LineEnding + string(p2));
end;

procedure test4(p1: integer; p2: pchar); cdecl;
begin
  ShowMessage(IntToStr(p1) + LineEnding + string(p2));
end;

procedure test5(const p1: integer; p2: pchar);
begin
  ShowMessage(IntToStr(p1) + LineEnding + string(p2));
end;

function test6(p1: integer): double;
begin
  Result := p1 ** 0.5;
end;

type TTest7Callback = function (x: integer): double;

function test7(p1: TTest7Callback; p2: integer): double;
begin
  Result := (p2 + 1) << 3;

  if Assigned(p1) then
    Result := p1(trunc(Result));
end;

exports test1, test2, test3, test4, test5, test6, test7;

begin
end.

