{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz threading types for async functions
}

unit Topaz.Threading;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, SyncObjs, Math,
  Topaz.FastContainers;

type

  TTopazAsyncTask = class;
  TTopazAsyncPool = class;

  TTopazAsyncFutureDataKind = (fdkInbuilt, fdkNormal);
  TTopazAsyncFutureStatus = (afsCreated, afsRunning, afsDone, afsCanceled, afsFaulted);

  { TTopazAsyncFutureData }

  TTopazAsyncFutureData = record
  public
    Kind: TTopazAsyncFutureDataKind;
    Data: array of Pointer;
  public
    constructor Create(AKind: TTopazAsyncFutureDataKind; AData: array of Pointer);
  end;

  { TTopazAsyncFuture }

  TTopazAsyncFuture = class
  private
    FData: TTopazAsyncFutureData;
    FLock: TCriticalSection;
    FEvent: TEvent;
    FStatus: TTopazAsyncFutureStatus;
    FResultObject: TObject;
    FExceptionObject: TObject;

    procedure SetExceptionObject(AValue: TObject);
    procedure SetResultObject(AValue: TObject);
  public
    constructor Create;
    destructor Destroy; override;

    procedure Await;
    function IsDone: Boolean;

    property Status: TTopazAsyncFutureStatus read FStatus;
    property ResultObject: TObject read FResultObject write SetResultObject;
    property ExceptionObject: TObject read FExceptionObject write SetExceptionObject;
    property Data: TTopazAsyncFutureData read FData write FData;
  end;

  TTopazAsyncTaskPriority = (atpHigh, atpNormal, atpLow);
  TTopazAsyncTaskProcedure = procedure(const ATask: TTopazAsyncTask; out AResult: TObject) of object;

  { TTopazAsyncTask }

  TTopazAsyncTask = class
  private
    FFuture: TTopazAsyncFuture;
    FPriority: TTopazAsyncTaskPriority;
    FProc: TTopazAsyncTaskProcedure;
    FLock: TCriticalSection;
    FConnections: SizeInt;
    FPool: TTopazAsyncPool;
  public
    constructor Create(AProc: TTopazAsyncTaskProcedure;
      APriority: TTopazAsyncTaskPriority = atpNormal);
    destructor Destroy; override;

    procedure Execute;
    procedure Cancel;
    procedure Reset;

    procedure Connect;
    procedure Disconnect;

    property Future: TTopazAsyncFuture read FFuture;
    property Proc: TTopazAsyncTaskProcedure read FProc;
    property Priority: TTopazAsyncTaskPriority read FPriority;
    property Connections: SizeInt read FConnections;
  end;

  { TTopazAsyncRingLF }

  TTopazAsyncRingLF = class
  public const
    MAX_RING_CAPACITY = High(Word);
  private
    FMask: NativeInt;
    FArray: array of TTopazAsyncTask;
    FBottom: NativeInt;
    FTop: NativeInt;
    FLock: TCriticalSection;
  public
    constructor Create(Capacity: NativeInt = 1024);
    destructor Destroy; override;

    procedure PushBack(const AItem: TTopazAsyncTask);
    function Remove(const AItem: TTopazAsyncTask): Boolean;
    function PopBack(out AItem: TTopazAsyncTask): Boolean;
    function PopFront(out AItem: TTopazAsyncTask): Boolean;
  end;

  { TTopazAsyncWorkerThread }

  TTopazAsyncWorkerThread = class(TThread)
  private
    FPool: TTopazAsyncPool;
    FIndex: SizeInt;
  protected
    procedure Execute; override;
    destructor Destroy; override;
  public
    constructor Create(APool: TTopazAsyncPool; AIndex: SizeInt);
  end;

  { TTopazAsyncPool }

  TTopazAsyncPool = class
  private
    FWorkers: array of TTopazAsyncWorkerThread;
    FDeques: array of array[TTopazAsyncTaskPriority] of TTopazAsyncRingLF;
    FWakeEvent: TEvent;
    FShutdown: Boolean;
    FFreeTasks: TThreadList;

    function GetWorkerIndex: SizeInt;
    procedure EnqueueToWorker(AIndex: SizeInt; ATask: TTopazAsyncTask);
  public
    constructor Create(AWorkerCount: SizeInt = 0; ARingCapacityPerPriority: NativeInt = 1024);
    destructor Destroy; override;

    procedure Submit(ATask: TTopazAsyncTask);
    function RentTask(AProc: TTopazAsyncTaskProcedure; AFutureData: TTopazAsyncFutureData;
      APriority: TTopazAsyncTaskPriority = atpNormal): TTopazAsyncTask;
    procedure ReturnTask(ATask: TTopazAsyncTask);
    procedure Shutdown;

    function RunAsync(AProc: TTopazAsyncTaskProcedure;
      APriority: TTopazAsyncTaskPriority; AFutureData: TTopazAsyncFutureData;
      out ATask: TTopazAsyncTask): Boolean;
  end;

var
  GlobalTopazAsyncPool: TTopazAsyncPool = nil;

implementation

uses Topaz.ByteCode.GC;

function AtomicReadNative(var ATarget: NativeInt): NativeInt; inline;
begin
  {$ifdef cpu64}
  Result := InterlockedExchangeAdd64(ATarget, 0);
  {$else}
  Result := InterlockedExchangeAdd(ATarget, 0);
  {$endif}
end;

function AtomicIncNative(var ATarget: NativeInt): NativeInt; inline;
begin
  {$ifdef cpu64}
  Result := InterlockedIncrement64(ATarget);
  {$else}
  Result := InterlockedIncrement(ATarget);
  {$endif}
end;

function AtomicDecNative(var ATarget: NativeInt): NativeInt; inline;
begin
  {$ifdef cpu64}
  Result := InterlockedDecrement64(ATarget);
  {$else}
  Result := InterlockedDecrement(ATarget);
  {$endif}
end;

function AtomicCasNative(var ATarget: NativeInt; const AComparand, ANewVal: NativeInt): Boolean; inline;
begin
  {$ifdef cpu64}
  Result := InterlockedCompareExchange64(ATarget, ANewVal, AComparand) = AComparand;
  {$else}
  Result := InterlockedCompareExchange(ATarget, ANewVal, AComparand) = AComparand;
  {$endif}
end;

function AtomicCasPtr(var ATarget: Pointer; AOldVal, ANewVal: Pointer): Boolean; inline;
begin
  Result := InterlockedCompareExchange(ATarget, ANewVal, AOldVal) = AOldVal;
end;

function AlignUp(AValue, AAlign: NativeInt): NativeInt; inline;
begin
  Result := ((AValue + AAlign - 1) div AAlign) * AAlign;
end;

{ TTopazAsyncFuture }

procedure TTopazAsyncFuture.SetExceptionObject(AValue: TObject);
begin
  FLock.Acquire;
  try
    if IsDone then
      exit;

    FExceptionObject := AValue;
    FStatus := afsFaulted;
    FEvent.SetEvent;
  finally
    FLock.Release;
  end;
end;

procedure TTopazAsyncFuture.SetResultObject(AValue: TObject);
begin
  FLock.Acquire;
  try
    if IsDone then
      exit;

    FResultObject := AValue;
    FStatus := afsDone;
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
  FStatus := afsCreated;
  FResultObject := nil;
  FExceptionObject := nil;
  FillChar(FData, SizeOf(FData), 0);
end;

destructor TTopazAsyncFuture.Destroy;
begin
  FEvent.Free;
  FLock.Free;

  inherited Destroy;
end;

procedure TTopazAsyncFuture.Await;
begin
  FEvent.WaitFor(INFINITE);
end;

function TTopazAsyncFuture.IsDone: Boolean;
begin
  Result := FStatus in [afsDone, afsCanceled, afsFaulted];
end;

{ TTopazAsyncTask }

constructor TTopazAsyncTask.Create(AProc: TTopazAsyncTaskProcedure;
  APriority: TTopazAsyncTaskPriority);
begin
  inherited Create;

  FProc := AProc;
  FPriority := APriority;
  FFuture := TTopazAsyncFuture.Create;
  FLock := TCriticalSection.Create;
  FConnections := 0;
end;

destructor TTopazAsyncTask.Destroy;
begin
  if Assigned(FFuture) then
    FreeAndNil(FFuture);

  FLock.Free;

  inherited Destroy;
end;

procedure TTopazAsyncTask.Execute;
var
  res: TTopazXManagedObject = nil;
begin
  try
    try
      if Assigned(FFuture) then
        FFuture.FStatus := afsRunning;

      if Assigned(FProc) then
        FProc(Self, res);

      if Assigned(FFuture) then
        FFuture.SetResultObject(res)
      else if Assigned(res) then
        res.Free;
    except
      on e: Exception do
        FFuture.SetExceptionObject(e); // todo: clone or do sth with the exception
    end;
  finally
    FPool.ReturnTask(Self);
  end;
end;

procedure TTopazAsyncTask.Cancel;
begin
  // todo
end;

procedure TTopazAsyncTask.Reset;
begin
  FLock.Acquire;
  try
    FreeAndNil(FFuture);
    FFuture := TTopazAsyncFuture.Create;
    FConnections := 0;
  finally
    FLock.Release;
  end;
end;

procedure TTopazAsyncTask.Connect;
begin
  AtomicIncNative(FConnections);
end;

procedure TTopazAsyncTask.Disconnect;
begin
  if AtomicReadNative(FConnections) > 0 then
    AtomicDecNative(FConnections);
end;

{ TTopazAsyncFutureData }

constructor TTopazAsyncFutureData.Create(AKind: TTopazAsyncFutureDataKind;
  AData: array of Pointer);
var
  i: SizeInt;
begin
  Kind := AKind;
  SetLength(Data, Length(AData));

  for i := Low(AData) to High(AData) do
    Data[i] := AData[i];
end;

{ TTopazAsyncRingLF }

constructor TTopazAsyncRingLF.Create(Capacity: NativeInt);
var
  CapPow2: NativeInt = 1;
begin
  inherited Create;

  if Capacity < 8 then
    Capacity := 8;

  while CapPow2 < Capacity do
    CapPow2 := CapPow2 shl 1;

  SetLength(FArray, CapPow2);
  FMask := CapPow2 - 1;
  FBottom := 0;
  FTop := 0;

  FLock := TCriticalSection.Create;
end;

destructor TTopazAsyncRingLF.Destroy;
var
  i: SizeInt;
begin
  for i := Low(FArray) to High(FArray) do
    if Assigned(FArray[i]) then
      FArray[i].FPool.ReturnTask(FArray[i]);

  FLock.Free;

  inherited Destroy;
end;

procedure TTopazAsyncRingLF.PushBack(const AItem: TTopazAsyncTask);
var
  b, t: NativeInt;
  Spin: Word = 0;
  NewLength: SizeInt;
  NewArray: array of TTopazAsyncTask = nil;
begin
  repeat
    b := AtomicReadNative(FBottom);
    t := AtomicReadNative(FTop);

    if b - t >= Length(FArray) then begin
      if Length(FArray) >= MAX_RING_CAPACITY then
      begin
        TThread.Yield;
        continue;
      end;

      FLock.Acquire;
      try
        if b - t >= Length(FArray) then begin
          NewLength := Min(Length(FArray) * 2, MAX_RING_CAPACITY);
          SetLength(NewArray, NewLength);
          Move(FArray[0], NewArray[0], Length(FArray) * SizeOf(TTopazAsyncTask));
          FArray := NewArray;
          FMask := NewLength - 1;
        end;
      finally
        FLock.Release;
      end;
      continue;
    end;

    if AtomicCasNative(FBottom, b, b + 1) then begin
      FArray[b and FMask] := AItem;
      exit;
    end;

    Inc(Spin);
    if Spin > 1000 then begin
      TThread.Yield;
      Spin := 0;
    end;
  until False;
end;

function TTopazAsyncRingLF.Remove(const AItem: TTopazAsyncTask): Boolean;
var
  i: NativeInt;
begin
  Result := False;

  FLock.Acquire;
  try
    for i := Low(FArray) to High(FArray) do begin
      if FArray[i] <> AItem then
        continue;

      Delete(FArray, i, 1);
      SetLength(FArray, Length(FArray)+1);
      FArray[High(FArray)] := nil;
      FTop := 0;
      Dec(FBottom);
      break;
    end;
  finally
    FLock.Release;
  end;
end;

function TTopazAsyncRingLF.PopBack(out AItem: TTopazAsyncTask): Boolean;
var
  b, t: NativeInt;
begin
  Result := False;

  repeat
    b := AtomicReadNative(FBottom) - 1;
    t := AtomicReadNative(FTop);

    if t > b then
      exit(False);

    if AtomicCasNative(FBottom, b + 1, b) then begin
      AItem := FArray[b and FMask];

      if t = b then
        if not AtomicCasNative(FTop, t, t + 1) then begin
          AtomicCasNative(FBottom, b, b + 1);
          exit(False);
        end;

      exit(True);
    end;
  until False;
end;

function TTopazAsyncRingLF.PopFront(out AItem: TTopazAsyncTask): Boolean;
var
  t, b: NativeInt;
begin
  Result := False;

  repeat
    t := AtomicReadNative(FTop);
    b := AtomicReadNative(FBottom);

    if t >= b then
      exit(False);

    AItem := FArray[t and FMask];

    if AtomicCasNative(FTop, t, t + 1) then
      exit(True);
  until False;
end;

{ TTopazAsyncWorkerThread }

procedure TTopazAsyncWorkerThread.Execute;
var
  Task: TTopazAsyncTask;
  p: TTopazAsyncTaskPriority;
  IdleSpin: Word = 0;
begin
  while not Terminated do begin
    if FPool.FShutdown then
      exit;

    Task := nil;
    for p := High(TTopazAsyncTaskPriority) downto Low(TTopazAsyncTaskPriority) do
      if FPool.FDeques[FIndex][p].PopBack(Task) then begin
        Task.Execute;
        FPool.ReturnTask(Task);
        IdleSpin := 0;
        continue;
      end;

    Inc(IdleSpin);
    if IdleSpin < 100 then
      TThread.Yield
    else begin
      FPool.FWakeEvent.WaitFor(10);
      IdleSpin := 0;
    end;
  end;
end;

destructor TTopazAsyncWorkerThread.Destroy;
begin
  inherited Destroy;
end;

constructor TTopazAsyncWorkerThread.Create(APool: TTopazAsyncPool;
  AIndex: SizeInt);
begin
  inherited Create(False);

  FreeOnTerminate := False;
  FPool := APool;
  FIndex := AIndex;
end;

{ TTopazAsyncPool }

function TTopazAsyncPool.GetWorkerIndex: SizeInt;
var i: SizeInt;
begin
  Result := -1;

  for i := Low(FWorkers) to High(FWorkers) do
    if TThread.CurrentThread = FWorkers[i] then
      exit(i);
end;

procedure TTopazAsyncPool.EnqueueToWorker(AIndex: SizeInt;
  ATask: TTopazAsyncTask);
begin
  ATask.Connect;
  FDeques[AIndex][ATask.Priority].PushBack(ATask);
  FWakeEvent.SetEvent;
end;

constructor TTopazAsyncPool.Create(AWorkerCount: SizeInt;
  ARingCapacityPerPriority: NativeInt);
var
  i: SizeInt;
  p: TTopazAsyncTaskPriority;
begin
  if AWorkerCount <= 0 then
    AWorkerCount := Max(TThread.ProcessorCount, 1);

  SetLength(FWorkers, AWorkerCount);
  SetLength(FDeques, AWorkerCount);

  for i := 0 to AWorkerCount - 1 do
    for p := Low(TTopazAsyncTaskPriority) to High(TTopazAsyncTaskPriority) do
      FDeques[i][p] := TTopazAsyncRingLF.Create(ARingCapacityPerPriority);

  FFreeTasks := TThreadList.Create;
  FFreeTasks.Duplicates := dupIgnore;
  FWakeEvent := TEvent.Create(nil, False, False, '');
  FShutdown := False;

  for i := 0 to AWorkerCount - 1 do
    FWorkers[i] := TTopazAsyncWorkerThread.Create(Self, i);
end;

destructor TTopazAsyncPool.Destroy;
var
  i: SizeInt;
  p: TTopazAsyncTaskPriority;
  List: TList;
begin
  Shutdown;

  for i := Low(FWorkers) to High(FWorkers) do
    if Assigned(FWorkers[i]) then
      FWorkers[i].Terminate;

  for i := Low(FWorkers) to High(FWorkers) do begin
    if not Assigned(FWorkers[i]) then
      continue;

    FWorkers[i].WaitFor;
    FWorkers[i].Free;
  end;

  for i := Low(FWorkers) to High(FWorkers) do
    for p := Low(TTopazAsyncTaskPriority) to High(TTopazAsyncTaskPriority) do
      if Assigned(FDeques[i][p]) then
        FDeques[i][p].Free;

  FreeAndNil(FWakeEvent);

  List := FFreeTasks.LockList;
  try
    for i := 0 to List.Count-1 do
      if Assigned(List[i]) then
        TTopazAsyncTask(List[i]).Free;
  finally
    FFreeTasks.UnlockList;
  end;
  FreeAndNil(FFreeTasks);

  inherited Destroy;
end;

procedure TTopazAsyncPool.Submit(ATask: TTopazAsyncTask);
var
  idx: SizeInt;
begin
  if FShutdown then
    exit;

  idx := GetWorkerIndex;

  if idx >= 0 then
    EnqueueToWorker(idx, ATask)
  else
    EnqueueToWorker(Random(Length(FWorkers)), ATask);
end;

function TTopazAsyncPool.RentTask(AProc: TTopazAsyncTaskProcedure;
  AFutureData: TTopazAsyncFutureData; APriority: TTopazAsyncTaskPriority
  ): TTopazAsyncTask;
var
  List: TList;
  i: SizeInt;
begin
  Result := nil;

  List := FFreeTasks.LockList;
  try
    if List.Count >= MaxListSize div TTopazAsyncTask.InstanceSize then
      exit;

    for i := 0 to List.Count - 1 do
      if TTopazAsyncTask(List[i]).Connections < 1 then begin
        Result := TTopazAsyncTask(List[i]);
        List.Delete(i);
        break;
      end;
  finally
    FFreeTasks.UnlockList;
  end;

  if Result = nil then
    Result := TTopazAsyncTask.Create(AProc, APriority)
  else begin
    Result.Reset;
    Result.FProc := AProc;
    Result.FPriority := APriority;
  end;

  Result.FPool := Self;
  Result.FFuture.FStatus := afsCreated;
  Result.FFuture.Data := AFutureData;
end;

procedure TTopazAsyncPool.ReturnTask(ATask: TTopazAsyncTask);
begin
  FFreeTasks.Add(ATask);
end;

procedure TTopazAsyncPool.Shutdown;
begin
  FShutdown := True;
  if Assigned(FWakeEvent) then
    FWakeEvent.SetEvent;
end;

function TTopazAsyncPool.RunAsync(AProc: TTopazAsyncTaskProcedure;
  APriority: TTopazAsyncTaskPriority; AFutureData: TTopazAsyncFutureData; out
  ATask: TTopazAsyncTask): Boolean;
begin
  Result := False;
  ATask := RentTask(AProc, AFutureData, APriority);
  Result := Assigned(ATask);

  if Result then
    Submit(ATask);
end;

initialization
  Randomize;
  GlobalTopazAsyncPool := TTopazAsyncPool.Create();

finalization
  FreeAndNil(GlobalTopazAsyncPool);

end.

