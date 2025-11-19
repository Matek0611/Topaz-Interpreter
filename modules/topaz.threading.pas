{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz threading types for async functions
}

unit Topaz.Threading;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, syncobjs;

type

  { TTopazAsyncFuture }

  TTopazAsyncFuture = class
  private
    FLock: TCriticalSection;
    FEvent: TEvent;
    FDone: Boolean;
    FResultObject: Pointer;
    FExceptionObject: Pointer;

    procedure SetExceptionObject(AValue: Pointer);
    procedure SetResultObject(AValue: Pointer);
  public
    constructor Create;
    destructor Destroy; override;

    property Done: Boolean read FDone;
    property ResultObject: Pointer read FResultObject write SetResultObject;
    property ExceptionObject: Pointer read FExceptionObject write SetExceptionObject;
  end;

  TTopazAsyncTaskPriority = (atpHigh, atpNormal, atpLow);
  TTopazAsyncTaskProcedure = procedure(out AResult: Pointer) of object;

  { TTopazAsyncTask }

  TTopazAsyncTask = class
  private
    FFuture: TTopazAsyncFuture;
    FPriority: TTopazAsyncTaskPriority;
    FProc: TTopazAsyncTaskProcedure;
  protected
    FPoolNext: Pointer;
  public
    constructor Create(AProc: TTopazAsyncTaskProcedure; APriority: TTopazAsyncTaskPriority = atpNormal);
    destructor Destroy; override;

    procedure Execute;
    procedure Reset;

    property Future: TTopazAsyncFuture read FFuture;
    property Proc: TTopazAsyncTaskProcedure read FProc;
    property Priority: TTopazAsyncTaskPriority read FPriority;
  end;

  { TTopazAsyncRingLF }

  TTopazAsyncRingLF = class
  private
    FMask: NativeInt;
    FArray: array of TTopazAsyncTask;
    FBottom: NativeInt;
    FTop: NativeInt;
  public
    constructor Create(Capacity: NativeInt = 1024);
    destructor Destroy; override;

    procedure PushBack(const Item: TTopazAsyncTask);
    function PopBack(out Item: TTopazAsyncTask): Boolean;
    function PopFront(out Item: TTopazAsyncTask): Boolean;
  end;

  PTopazAsyncSlabHeader = ^TTopazAsyncSlabHeader;

  { TTopazAsyncSlabHeader }

  TTopazAsyncSlabHeader = record
    Next: Pointer;
    FreeHead: Pointer;
    BumpIndex: NativeInt;
    Capacity: NativeInt;
    ObjSize: NativeInt;
    DataStart: Pointer;
  end;

  TTopazAsyncPool = class;

  { TTopazAsyncWorkerThread }

  TTopazAsyncWorkerThread = class(TThread)
  private
    FPool: TTopazAsyncPool;
    FIndex: SizeInt;
  protected
    procedure Execute; override;
  public
    constructor Create(APool: TTopazAsyncPool; AIndex: SizeInt);
  end;

  { TTopazAsyncPool }

  TTopazAsyncPool = class

  end;

implementation

uses Topaz.ByteCode.GC;

function AtomicCasNative(var ATarget: NativeInt; const AComparand, ANewVal: NativeInt): Boolean; inline;
begin
  Result := InterlockedCompareExchange64(ATarget, ANewVal, AComparand) = AComparand;
end;

function AlignUp(AValue, AAlign: NativeInt): NativeInt; inline;
begin
  Result := ((AValue + AAlign - 1) div AAlign) * AAlign;
end;

{ TTopazAsyncFuture }

procedure TTopazAsyncFuture.SetExceptionObject(AValue: Pointer);
begin
  FLock.Acquire;
  try
    if FDone then
      exit;

    FExceptionObject := AValue;
    FDone := True;
    FEvent.SetEvent;
  finally
    FLock.Release;
  end;
end;

procedure TTopazAsyncFuture.SetResultObject(AValue: Pointer);
begin
  FLock.Acquire;
  try
    if FDone then
      exit;

    FResultObject := AValue;
    FDone := True;
    FEvent.SetEvent;
  finally
    FLock.Release;
  end;
end;

constructor TTopazAsyncFuture.Create;
begin
  inherited Create;

  FLock := TCriticalSection.Create;
  FEvent := TEvent.Create(nil, True, False, '');
  FDone := False;
  FResultObject := nil;
  FExceptionObject := nil;
end;

destructor TTopazAsyncFuture.Destroy;
begin
  FEvent.Free;
  FLock.Free;

  if Assigned(FResultObject) then
    FreeAndNil(FResultObject);

  if Assigned(FExceptionObject) then
    FreeAndNil(FExceptionObject);

  inherited Destroy;
end;

{ TTopazAsyncTask }

constructor TTopazAsyncTask.Create(AProc: TTopazAsyncTaskProcedure;
  APriority: TTopazAsyncTaskPriority);
begin
  inherited Create;

  FProc := AProc;
  FPriority := APriority;
  FFuture := TTopazAsyncFuture.Create;
  FPoolNext := nil;
end;

destructor TTopazAsyncTask.Destroy;
begin
  if Assigned(FFuture) then
    FreeAndNil(FFuture);

  inherited Destroy;
end;

procedure TTopazAsyncTask.Execute;
var
  res: Pointer = nil;
begin
  try
    FProc(res);
    FFuture.SetResultObject(res);
  except
    //on e: Exception do
      //FFuture.SetExceptionObject(e); // todo: clone or do sth with the exception
  end;
end;

procedure TTopazAsyncTask.Reset;
begin
  if Assigned(FFuture) then
    FreeAndNil(FFuture);

  FFuture := TTopazAsyncFuture.Create;
  FPoolNext := nil;
end;

{ TTopazAsyncRingLF }

constructor TTopazAsyncRingLF.Create(Capacity: NativeInt);
var
  CapPow2: NativeInt;
begin
  inherited Create;

  if Capacity < 8 then
    Capacity := 8;

  CapPow2 := 1;

  while CapPow2 < Capacity do
    CapPow2 := CapPow2 shl 1;

  SetLength(FArray, CapPow2);
  FMask := CapPow2 - 1;
  FBottom := 0;
  FTop := 0;
end;

destructor TTopazAsyncRingLF.Destroy;
begin


  inherited Destroy;
end;

procedure TTopazAsyncRingLF.PushBack(const Item: TTopazAsyncTask);
var
  b, t: NativeInt;
begin
  b := FBottom;
  InterlockedExchange64(t{%H-}, FTop);

  if b - t >= Length(FArray) - 1 then
    Sleep(1);

  FArray[b and FMask] := Item;
  InterlockedExchange64(FBottom, InterlockedIncrement64(b));
end;

function TTopazAsyncRingLF.PopBack(out Item: TTopazAsyncTask): Boolean;
var
  b, t: NativeInt;
begin
  Result := False;
  b := InterlockedDecrement64(FBottom);
  InterlockedExchange64(FBottom, b);
  InterlockedExchange64(t{%H-}, FTop);

  if t <= b then begin
    Item := FArray[b and FMask];
    if t = b then
      if not AtomicCasNative(FTop, t, t + 1) then begin
        InterlockedExchange64(FBottom, b + 1);
        exit(False);
      end;
    exit(True);
  end;

  InterlockedExchange64(FBottom, InterlockedIncrement64(b));
end;

function TTopazAsyncRingLF.PopFront(out Item: TTopazAsyncTask): Boolean;
var
  t, b: NativeInt;
begin
  Result := False;

  repeat
    InterlockedExchange64(t{%H-}, FTop);
    InterlockedExchange64(b{%H-}, FBottom);

    if t >= b then
      Exit(False);

    Item := FArray[t and FMask];

    if AtomicCasNative(FTop, t, t + 1) then
      exit(True);
  until False;
end;

{ TTopazAsyncWorkerThread }

procedure TTopazAsyncWorkerThread.Execute;
begin

end;

constructor TTopazAsyncWorkerThread.Create(APool: TTopazAsyncPool;
  AIndex: SizeInt);
begin
  inherited Create(False);

  FreeOnTerminate := False;
  FPool := APool;
  FIndex := AIndex;
end;

end.

