{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

library testdllfuncs;

{$mode objfpc}{$H+}

uses
  {$ifdef unix}cthreads,{$endif}
  {$ifdef Windows}Windows{$else}Classes{$endif};

type
  TVoidCallback = procedure; cdecl;
  PVoidCallback = ^TVoidCallback;
  TIntTransformCallback = function(value: LongInt): LongInt; cdecl;
  TSingleTransformCallback = function(value: Single): Single; cdecl;
  TDoubleTransformCallback = function(value: Double): Double; cdecl;
  TIntRefCallback = procedure(var value: LongInt); cdecl;
  TDoubleRefCallback = procedure(var value: Double); cdecl;
  TMixedTransformCallback = function(integer1: LongInt; float1: Double;
    integer2: LongInt; float2: Double): Double; cdecl;

  {$ifndef Windows}
  TCallbackThread = class(TThread)
  private
    FCallback: TVoidCallback;
  protected
    procedure Execute; override;
  public
    constructor Create(ACallback: TVoidCallback);
  end;
  {$endif}

  TIntPair = record
    First, Second: LongInt;
  end;

  TDoublePair = record
    First, Second: Double;
  end;

  TRectValue = record
    X, Y, Width, Height: Double;
  end;

  TMixedPair = record
    Number: Int64;
    Value: Double;
  end;

  TManyCallback = function(a, b, c, d, e, f, g, h: Int64;
    x: Double): Int64; cdecl;
  TManyFloatCallback = function(a, b, c, d, e, f, g, h, i, j: Double): Double; cdecl;
  TRecordCallback = function(tag: Int64; rect: TRectValue; pair: TDoublePair;
    mixed: TMixedPair; small: TIntPair; single_: Single; last: Int64): Double; cdecl;
  TLateRecordCallback = function(a, b, c, d, e, f: Int64; mixed: TMixedPair;
    pair: TDoublePair): Double; cdecl;
  TRectCallback = function(scale: Double): TRectValue; cdecl;
  TDoublePairCallback = function(scale: Double): TDoublePair; cdecl;
  TMixedPairCallback = function(scale: Int64): TMixedPair; cdecl;
  TIntPairCallback = function(scale: LongInt): TIntPair; cdecl;

  TPointValue = record
    X, Y: Double;
  end;

  TNestedRect = record
    Origin, Size: TPointValue;
  end;

  TNarrowCallback = function(a, b, c, d, e, f, g, h: Int64; i: ShortInt;
    j: SmallInt; k: LongInt; l: Int64; d1, d2, d3, d4, d5, d6, d7, d8: Double;
    s1, s2: Single; d9: Double): Double; cdecl;
  TNestedRectCallback = function(scale: Double; first, second: TNestedRect;
    tail: Double): TNestedRect; cdecl;

  TNumberUnion = record
    case Byte of
      0: (Number: Int64);
      1: (Flag: Boolean);
  end;

var
  StoredVoidCallback: TVoidCallback;

{$ifndef Windows}
constructor TCallbackThread.Create(ACallback: TVoidCallback);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  FCallback := ACallback;
end;

procedure TCallbackThread.Execute;
begin
  if Assigned(FCallback) then
    FCallback();
end;
{$endif}

{$ifdef Windows}
function CallbackThreadProc(Parameter: Pointer): DWORD; stdcall;
begin
  if Assigned(PVoidCallback(Parameter)^) then
    PVoidCallback(Parameter)^();
  Result := 0;
end;
{$endif}

function SumLongIntegerArray(values: PInt64; count: LongWord): Int64; cdecl;
var
  i: LongWord;
begin
  Result := 0;
  if count = 0 then
    Exit;

  for i := 0 to count - 1 do
    Inc(Result, values[i]);
end;

procedure SetNaturalValue(value: PLongWord); cdecl;
begin
  value^ := 123456789;
end;

procedure UpdateIntegerReferences(first, second: PLongInt); cdecl;
begin
  first^ := 37;
  Inc(second^, 5);
end;

function WideStringLengthSum(first, second: PWideChar): LongInt; cdecl;
begin
  Result := Length(WideString(first)) + Length(WideString(second));
end;

procedure InvokeVoidCallback(callback: TVoidCallback); cdecl;
begin
  if Assigned(callback) then
    callback();
end;

function InvokeVoidCallbackOnThread(callback: TVoidCallback): LongInt; cdecl;
{$ifdef Windows}
var
  ThreadHandle: THandle;
  ThreadID: DWORD;
begin
  ThreadHandle := CreateThread(nil, 0,
    @CallbackThreadProc, @callback, 0, ThreadID);
  if ThreadHandle = 0 then
    Exit(GetLastError);

  try
    if WaitForSingleObject(ThreadHandle, INFINITE) <> WAIT_OBJECT_0 then
      Result := GetLastError
    else
      Result := 0;
  finally
    CloseHandle(ThreadHandle);
  end;
end;
{$else}
var
  CallbackThread: TCallbackThread;
begin
  CallbackThread := TCallbackThread.Create(callback);
  try
    CallbackThread.Start;
    Result := CallbackThread.WaitFor;
  finally
    CallbackThread.Free;
  end;
end;
{$endif}

procedure StoreVoidCallback(callback: TVoidCallback); cdecl;
begin
  StoredVoidCallback := callback;
end;

procedure InvokeStoredVoidCallback; cdecl;
begin
  if Assigned(StoredVoidCallback) then
    StoredVoidCallback();
end;

function InvokeIntegerTransform(callback: TIntTransformCallback;
  value: LongInt): LongInt; cdecl;
begin
  if Assigned(callback) then
    Result := callback(value)
  else
    Result := 0;
end;

function InvokeDoubleTransform(callback: TDoubleTransformCallback;
  value: Double): Double; cdecl;
begin
  if Assigned(callback) then
    Result := callback(value)
  else
    Result := 0;
end;

function SingleIdentity(value: Single): Single; cdecl;
begin
  Result := value;
end;

function InvokeSingleTransform(callback: TSingleTransformCallback;
  value: Single): Single; cdecl;
begin
  if Assigned(callback) then
    Result := callback(value)
  else
    Result := 0;
end;

function FifthSingle(a: LongInt; b: Double; c: LongInt; d: Double;
  e: Single): Single; cdecl;
begin
  Result := e;
end;

function InvokeIntegerRefCallback(callback: TIntRefCallback;
  initialValue: LongInt): LongInt; cdecl;
var
  value: LongInt;
begin
  value := initialValue;
  if Assigned(callback) then
    callback(value);
  Result := value;
end;

function InvokeDoubleRefCallback(callback: TDoubleRefCallback;
  initialValue: Double): Double; cdecl;
var
  value: Double;
begin
  value := initialValue;
  if Assigned(callback) then
    callback(value);
  Result := value;
end;

function InvokeMixedTransform(callback: TMixedTransformCallback): Double; cdecl;
begin
  if Assigned(callback) then
    Result := callback(2, 1.5, 4, 2.0)
  else
    Result := 0;
end;

function SumIntegerPair(value: TIntPair): Int64; cdecl;
begin
  Result := Int64(value.First) + value.Second;
end;

function MakeIntegerPair(first, second: LongInt): TIntPair; cdecl;
begin
  Result.First := first;
  Result.Second := second;
end;

function SumDoublePair(value: TDoublePair): Double; cdecl;
begin
  Result := value.First + value.Second;
end;

function ReadNumberUnion(value: TNumberUnion): Int64; cdecl;
begin
  Result := value.Number;
end;

function MakeNumberUnion(value: Int64): TNumberUnion; cdecl;
begin
  Result.Number := value;
end;

function InvokeMany(callback: TManyCallback): Int64; cdecl;
begin
  Result := callback(1, 2, 3, 4, 5, 6, 7, 8, 9.0);
end;

function InvokeManyFloats(callback: TManyFloatCallback): Double; cdecl;
begin
  Result := callback(1, 2, 3, 4, 5, 6, 7, 8, 9, 10);
end;

function InvokeRecords(callback: TRecordCallback): Double; cdecl;
var
  rect: TRectValue;
  pair: TDoublePair;
  mixed: TMixedPair;
  small: TIntPair;
begin
  rect.X := 1;
  rect.Y := 2;
  rect.Width := 3;
  rect.Height := 4;
  pair.First := 5;
  pair.Second := 6;
  mixed.Number := 7;
  mixed.Value := 8;
  small.First := 9;
  small.Second := 10;
  Result := callback(11, rect, pair, mixed, small, 12, 13);
end;

function InvokeLateRecords(callback: TLateRecordCallback): Double; cdecl;
var
  mixed: TMixedPair;
  pair: TDoublePair;
begin
  mixed.Number := 7;
  mixed.Value := 8;
  pair.First := 9;
  pair.Second := 10;
  Result := callback(1, 2, 3, 4, 5, 6, mixed, pair);
end;

function InvokeRectResult(callback: TRectCallback): Double; cdecl;
var
  value: TRectValue;
begin
  value := callback(2);
  Result := value.X + 10 * value.Y + 100 * value.Width + 1000 * value.Height;
end;

function InvokeDoublePairResult(callback: TDoublePairCallback): Double; cdecl;
var
  value: TDoublePair;
begin
  value := callback(2);
  Result := value.First + 10 * value.Second;
end;

function InvokeMixedPairResult(callback: TMixedPairCallback): Double; cdecl;
var
  value: TMixedPair;
begin
  value := callback(2);
  Result := value.Number + 10 * value.Value;
end;

function InvokeIntPairResult(callback: TIntPairCallback): Int64; cdecl;
var
  value: TIntPair;
begin
  value := callback(2);
  Result := value.First + 10 * value.Second;
end;

function InvokeNarrow(callback: TNarrowCallback): Double; cdecl;
begin
  Result := callback(1, 2, 3, 4, 5, 6, 7, 8, -9, -10, -11, 12,
    13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23);
end;

function SumNarrow(a, b, c, d, e, f, g, h: Int64; i: ShortInt; j: SmallInt;
  k: LongInt; l: Int64; d1, d2, d3, d4, d5, d6, d7, d8: Double;
  s1, s2: Single; d9: Double): Double; cdecl;
begin
  Result := a + 2 * b + 3 * c + 4 * d + 5 * e + 6 * f + 7 * g + 8 * h +
    9 * i + 10 * j + 11 * k + 12 * l + 13 * d1 + 14 * d2 + 15 * d3 +
    16 * d4 + 17 * d5 + 18 * d6 + 19 * d7 + 20 * d8 + 21 * s1 + 22 * s2 +
    23 * d9;
end;

function SumNestedRects(scale: Double; first, second: TNestedRect;
  tail: Double): Double; cdecl;
begin
  Result := scale + 2 * first.Origin.X + 3 * first.Origin.Y +
    4 * first.Size.X + 5 * first.Size.Y + 6 * second.Origin.X +
    7 * second.Origin.Y + 8 * second.Size.X + 9 * second.Size.Y + 10 * tail;
end;

function InvokeNestedRect(callback: TNestedRectCallback): Double; cdecl;
var
  first, second, value: TNestedRect;
begin
  first.Origin.X := 2;
  first.Origin.Y := 3;
  first.Size.X := 4;
  first.Size.Y := 5;
  second.Origin.X := 6;
  second.Origin.Y := 7;
  second.Size.X := 8;
  second.Size.Y := 9;
  value := callback(1, first, second, 10);
  Result := value.Origin.X + 10 * value.Origin.Y + 100 * value.Size.X +
    1000 * value.Size.Y;
end;

exports InvokeNarrow, SumNarrow, SumNestedRects, InvokeNestedRect;

exports InvokeMany, InvokeManyFloats, InvokeRecords, InvokeLateRecords,
  InvokeRectResult, InvokeDoublePairResult, InvokeMixedPairResult,
  InvokeIntPairResult;

exports SumLongIntegerArray, SetNaturalValue, UpdateIntegerReferences, WideStringLengthSum,
  SumIntegerPair, MakeIntegerPair, SumDoublePair, ReadNumberUnion,
  MakeNumberUnion, InvokeVoidCallback, InvokeIntegerTransform,
  InvokeVoidCallbackOnThread, InvokeDoubleTransform,
  InvokeIntegerRefCallback, InvokeDoubleRefCallback, InvokeMixedTransform,
  SingleIdentity, FifthSingle, InvokeSingleTransform,
  StoreVoidCallback,
  InvokeStoredVoidCallback;

begin
end.
