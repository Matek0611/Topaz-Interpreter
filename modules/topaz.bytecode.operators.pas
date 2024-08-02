unit Topaz.ByteCode.Operators;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, StrUtils, Topaz.SourceUtils;

type

  TTopazInbuiltOperatorProcRange = 1..2;
  TTopazInbuiltOperatorProcValues = array[TTopazInbuiltOperatorProcRange] of Pointer;
  TTopazInbuiltOperatorProcKinds = array[TTopazInbuiltOperatorProcRange] of TTopazObjectKind;
  TTopazInbuiltOperatorProc = procedure (AValues: TTopazInbuiltOperatorProcValues; AResult: Pointer; AResultSize: Word);
  TTopazInbuiltOperatorProcList = array[TTopazInbuiltOperatorProcRange, TTopazObjectKind, TTopazObjectKind] of TTopazInbuiltOperatorProc;
  TTopazInbuiltOperatorProcMap = array[TTopazSourceTokenKind] of TTopazInbuiltOperatorProcList;

  function InvokeInbuiltOperator(AValues: TTopazInbuiltOperatorProcValues;
    AResult: Pointer; AOperator: TTopazSourceTokenKind;
    AArgsCount: TTopazInbuiltOperatorProcRange;
    AValueKinds: TTopazInbuiltOperatorProcKinds;
    AResultSize: Word): Boolean; inline;

implementation

var
  InternalInbuiltOperators: TTopazInbuiltOperatorProcMap;

function InvokeInbuiltOperator(AValues: TTopazInbuiltOperatorProcValues;
  AResult: Pointer; AOperator: TTopazSourceTokenKind;
  AArgsCount: TTopazInbuiltOperatorProcRange;
  AValueKinds: TTopazInbuiltOperatorProcKinds; AResultSize: Word): Boolean;
begin
  Result := Assigned(InternalInbuiltOperators[AOperator, AArgsCount, AValueKinds[1], AValueKinds[2]]);

  if Result then
    InternalInbuiltOperators[AOperator, AArgsCount, AValueKinds[1], AValueKinds[2]](AValues, AResult, AResultSize);
end;

procedure OpTinyPlusTinyNatural(AValues: TTopazInbuiltOperatorProcValues; AResult: Pointer; AResultSize: Word);
var
  res: Byte;
begin
  res := PByte(AValues[1])^ + PByte(AValues[2])^;
  Move(res, AResult^, Min(SizeOf(res), AResultSize));
end;

procedure InitOperators;
begin
  InternalInbuiltOperators[stkPlus, 2, okByte, okByte] := @OpTinyPlusTinyNatural;

end;

initialization
  InitOperators;

end.

