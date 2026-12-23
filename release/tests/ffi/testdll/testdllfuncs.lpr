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
