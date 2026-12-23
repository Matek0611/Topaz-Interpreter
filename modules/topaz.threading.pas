{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz threading types for async functions
}

unit Topaz.Threading;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, SyncObjs, Math, ctypes,
  Topaz.FastContainers, Topaz.ErrorMessages;

type

  TTopazAsyncTask = class;
  TTopazAsyncPool = class;

  TTopazAsyncTaskError = class(TObject)
  private
    FCode: Int64;
    FMessage: UnicodeString;
  public
    constructor Create(const AMessage: UnicodeString; ACode: Int64 = -1);
    property Code: Int64 read FCode;
    property Message: UnicodeString read FMessage;
  end;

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

    function GetStatus: TTopazAsyncFutureStatus;
    procedure SetStatus(AValue: TTopazAsyncFutureStatus);
    procedure SetExceptionObject(AValue: TObject);
    procedure SetResultObject(AValue: TObject);
    procedure SetCanceled;
  public
    constructor Create;
    destructor Destroy; override;

    procedure Await;
    function WaitFor(ATimeout: Cardinal): Boolean;
    function IsDone: Boolean;

    property Status: TTopazAsyncFutureStatus read GetStatus;
    property ResultObject: TObject read FResultObject write SetResultObject;
    property ExceptionObject: TObject read FExceptionObject write SetExceptionObject;
    property Data: TTopazAsyncFutureData read FData write FData;
  end;

  TTopazAsyncTaskPriority = (atpHigh, atpNormal, atpLow);
  TTopazAsyncTaskProcedure = procedure(const ATask: TTopazAsyncTask; out AResult: TObject) of object;
  TTopazAsyncTaskCleanup = procedure(const ATask: TTopazAsyncTask) of object;

  { TTopazAsyncTask }

  TTopazAsyncTask = class
  private
    FFuture: TTopazAsyncFuture;
    FPriority: TTopazAsyncTaskPriority;
    FProc: TTopazAsyncTaskProcedure;
    FCanceledCleanup: TTopazAsyncTaskCleanup;
    FLock: TCriticalSection;
    FConnections: SizeInt;
    FPool: TTopazAsyncPool;
    FStartedTime: TDateTime;
    FCancelRequested: Boolean;

    function GetID: UInt64;
    function GetCancellationRequested: Boolean;
  public
    constructor Create(AProc: TTopazAsyncTaskProcedure;
      APriority: TTopazAsyncTaskPriority = atpNormal);
    destructor Destroy; override;

    procedure Execute;
    function Cancel: Boolean;
    procedure Reset;

    procedure Connect;
    procedure Disconnect;
    procedure BeginBlockingWait;
    procedure EndBlockingWait;

    property Future: TTopazAsyncFuture read FFuture;
    property Proc: TTopazAsyncTaskProcedure read FProc;
    property Priority: TTopazAsyncTaskPriority read FPriority;
    property Connections: SizeInt read FConnections;
    property StartedTime: TDateTime read FStartedTime;
    property CancellationRequested: Boolean read GetCancellationRequested;
    property ID: UInt64 read GetID;
  end;

  { TTopazAsyncRingLF }

  TTopazAsyncRingLF = class
  public const
    MAX_RING_CAPACITY = High(Word);
  private
    FArray: array of TTopazAsyncTask;
    FCount: SizeInt;
    FLock: TCriticalSection;
  public
    constructor Create(Capacity: Cardinal = 1024);
    destructor Destroy; override;

    procedure Push(const AItem: TTopazAsyncTask);
    function Pop(out AItem: TTopazAsyncTask): Boolean;
  end;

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
  private
    FWorkers: array of TTopazAsyncWorkerThread;
    FDeques: array of array[TTopazAsyncTaskPriority] of TTopazAsyncRingLF;
    FWorkerCount: SizeInt;
    FWaitingWorkerCount: SizeInt;
    FWorkerRingCapacity: NativeInt;
    FWakeEvent: TEvent;
    FShutdown: Boolean;
    FFreeTasks: TThreadList;
    FActiveTasks: TList;
    FLock: TCriticalSection;

    procedure EnqueueToWorker(AIndex: SizeInt; ATask: TTopazAsyncTask);
    procedure InitializeWorkers;
    procedure FinishTask(ATask: TTopazAsyncTask);
    procedure BeginWorkerWait;
    procedure EndWorkerWait;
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
      out ATask: TTopazAsyncTask;
      ACanceledCleanup: TTopazAsyncTaskCleanup = nil): Boolean;
  end;

function GetLogicalCPUCount: Integer;
function CurrentAsyncTask: TTopazAsyncTask;

implementation

uses Topaz.ByteCode.GC, Topaz.ByteCode.Types, Topaz.NativesAPI,
  Topaz.SourceUtils;

{$ifdef Linux}
function sysconf(AName: cint): clong; cdecl; external 'c' name 'sysconf';
{$endif}

threadvar
  ExecutingAsyncTask: TTopazAsyncTask;

function CurrentAsyncTask: TTopazAsyncTask;
begin
  Result := ExecutingAsyncTask;
end;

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

function RoundUpToPowerOfTwo(n: Cardinal): Cardinal;
begin
  if n = 0 then
    exit(1);

  if (n and (n - 1)) = 0 then
    exit(n);

  Dec(n);
  n := n or (n shr 1);
  n := n or (n shr 2);
  n := n or (n shr 4);
  n := n or (n shr 8);
  n := n or (n shr 16);
  Inc(n);

  Result := n;
end;

{$ifdef Darwin}
function sysctlbyname(name: PChar; oldp: Pointer; var oldlenp: csize_t;
  newp: Pointer; newlen: csize_t): cint; cdecl; external 'c';
{$endif}

function GetLogicalCPUCount: Integer;
{$ifdef Darwin}
var
  size: csize_t;
{$endif}
begin
  {$ifdef Linux}
  Result := sysconf(84);
  if Result > 0 then
    exit;
  {$endif}
  Result := 1;
  {$ifdef Darwin}
  size := SizeOf(Result);
  if (sysctlbyname('hw.logicalcpu', @Result, size, nil, 0) <> 0) or (Result < 1) then
  {$endif}
    Result := TThread.ProcessorCount;
end;

{ TTopazAsyncFuture }

constructor TTopazAsyncTaskError.Create(const AMessage: UnicodeString;
  ACode: Int64);
begin
  inherited Create;
  FMessage := AMessage;
  FCode := ACode;
end;

function TTopazAsyncFuture.GetStatus: TTopazAsyncFutureStatus;
begin
  FLock.Acquire;
  try
    Result := FStatus;
  finally
    FLock.Release;
  end;
end;

procedure TTopazAsyncFuture.SetStatus(AValue: TTopazAsyncFutureStatus);
begin
  FLock.Acquire;
  try
    if FStatus in [afsDone, afsCanceled, afsFaulted] then
      exit;
    FStatus := AValue;
    if AValue in [afsDone, afsCanceled, afsFaulted] then
      FEvent.SetEvent;
  finally
    FLock.Release;
  end;
end;

procedure TTopazAsyncFuture.SetExceptionObject(AValue: TObject);
begin
  FLock.Acquire;
  try
    if FStatus in [afsDone, afsCanceled, afsFaulted] then begin
      AValue.Free;
      exit;
    end;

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
    if FStatus in [afsDone, afsCanceled, afsFaulted] then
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

  if Assigned(FExceptionObject) then
    FExceptionObject.Free;

  inherited Destroy;
end;

procedure TTopazAsyncFuture.Await;
begin
  FEvent.WaitFor(INFINITE);
end;

function TTopazAsyncFuture.WaitFor(ATimeout: Cardinal): Boolean;
begin
  Result := FEvent.WaitFor(ATimeout) = wrSignaled;
end;

function TTopazAsyncFuture.IsDone: Boolean;
begin
  Result := GetStatus in [afsDone, afsCanceled, afsFaulted];
end;

procedure TTopazAsyncFuture.SetCanceled;
begin
  SetStatus(afsCanceled);
end;

{ TTopazAsyncTask }

function TTopazAsyncTask.GetID: UInt64;
var
  HData: array[0..2] of UInt64;
begin
  HData[0] := PtrUInt(Self);
  HData[1] := PtrUInt(FFuture);
  HData[2] := TDoubleRec(FStartedTime).Data;
  Result := TopazHash(@HData[0], SizeOf(@HData[0]) * Length(HData));
end;

constructor TTopazAsyncTask.Create(AProc: TTopazAsyncTaskProcedure;
  APriority: TTopazAsyncTaskPriority);
begin
  inherited Create;

  FProc := AProc;
  FPriority := APriority;
  FCanceledCleanup := nil;
  FFuture := TTopazAsyncFuture.Create;
  FLock := TCriticalSection.Create;
  FConnections := 0;
  FStartedTime := Now;
  FCancelRequested := False;
end;

destructor TTopazAsyncTask.Destroy;
begin
  FLock.Free;

  if Assigned(FFuture) then
    FreeAndNil(FFuture);

  inherited Destroy;
end;

procedure TTopazAsyncTask.Execute;
var
  Res: TTopazXManagedObject = nil;
  Error: TTopazAsyncTaskError = nil;
  ShouldRun: Boolean;
begin
  ExecutingAsyncTask := Self;
  try
    FLock.Acquire;
    try
      ShouldRun := Assigned(FFuture) and not FCancelRequested and
        (FFuture.Status = afsCreated);
      if ShouldRun then
        FFuture.SetStatus(afsRunning);
    finally
      FLock.Release;
    end;

    if ShouldRun then begin
      FStartedTime := Now;
      try
        if Assigned(FProc) then
          FProc(Self, Res);
      except
        on E: Exception do begin
          if E is ETopazError then
            Error := TTopazAsyncTaskError.Create(ETopazError(E).ToString,
              ETopazError(E).Code)
          else
            Error := TTopazAsyncTaskError.Create(E.ToString);
        end;
      end;

      FLock.Acquire;
      try
        if FCancelRequested then begin
          Error.Free;
          Error := nil;
          FFuture.SetCanceled;
        end else if Assigned(Error) then begin
          FFuture.ExceptionObject := Error;
          Error := nil;
        end else
          FFuture.ResultObject := Res;
      finally
        FLock.Release;
      end;
    end else begin
      try
        if Assigned(FCanceledCleanup) then
          FCanceledCleanup(Self);
        if Assigned(FFuture) then
          FFuture.SetCanceled;
      except
        on E: Exception do
          FFuture.ExceptionObject := TTopazAsyncTaskError.Create(E.ToString);
      end;
    end;
  finally
    Error.Free;
    ExecutingAsyncTask := nil;
    FPool.FinishTask(Self);
    Disconnect;
    FPool.ReturnTask(Self);
  end;
end;

function TTopazAsyncTask.GetCancellationRequested: Boolean;
begin
  FLock.Acquire;
  try
    Result := FCancelRequested;
  finally
    FLock.Release;
  end;
end;

function TTopazAsyncTask.Cancel: Boolean;
begin
  FLock.Acquire;
  try
    if not Assigned(FFuture) or FFuture.IsDone then
      exit(False);

    FCancelRequested := True;
    Result := True;
  finally
    FLock.Release;
  end;
end;

procedure TTopazAsyncTask.Reset;
begin
  FLock.Acquire;
  try
    FreeAndNil(FFuture);
    FFuture := TTopazAsyncFuture.Create;
    FConnections := 0;
    FCancelRequested := False;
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

procedure TTopazAsyncTask.BeginBlockingWait;
begin
  FPool.BeginWorkerWait;
end;

procedure TTopazAsyncTask.EndBlockingWait;
begin
  FPool.EndWorkerWait;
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

constructor TTopazAsyncRingLF.Create(Capacity: Cardinal);
begin
  inherited Create;

  Capacity := Min(Max(8, RoundUpToPowerOfTwo(Capacity)), MAX_RING_CAPACITY);

  SetLength(FArray, Capacity);
  FCount := 0;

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

procedure TTopazAsyncRingLF.Push(const AItem: TTopazAsyncTask);
begin
  FLock.Acquire;
  try
    if FCount >= Length(FArray) then begin
      if FCount >= MAX_RING_CAPACITY then
        raise ERangeError.Create(TopazMessage(tmAsyncTaskQueueCapacityExceeded));
      SetLength(FArray, Min(RoundUpToPowerOfTwo(FCount + 1), MAX_RING_CAPACITY));
    end;
    FArray[FCount] := AItem;
    Inc(FCount);
  finally
    FLock.Release;
  end;
end;

function TTopazAsyncRingLF.Pop(out AItem: TTopazAsyncTask): Boolean;
begin
  Result := False;
  FLock.Acquire;
  try
    if FCount < 1 then
      exit;
    AItem := FArray[FCount - 1];
    Dec(FCount);
    FArray[FCount] := nil;
    Result := True;
  finally
    FLock.Release;
  end;
end;

{ TTopazAsyncWorkerThread }

procedure TTopazAsyncWorkerThread.Execute;
var
  Task: TTopazAsyncTask;
  p: TTopazAsyncTaskPriority;
  IdleSpin: Word = 0;
  Processed: Boolean;
  I, QueueIndex: SizeInt;
begin
  while not Terminated do begin
    Task := nil;
    Processed := False;
    for p := Low(TTopazAsyncTaskPriority) to High(TTopazAsyncTaskPriority) do begin
      for I := 0 to FPool.FWorkerCount - 1 do begin
        QueueIndex := (FIndex + I) mod FPool.FWorkerCount;
        if FPool.FDeques[QueueIndex][p].Pop(Task) then begin
          Processed := True;
          if FPool.FShutdown then
            Task.Cancel;
          Task.Execute;
          IdleSpin := 0;
          break;
        end;
      end;
    end;

    if FPool.FShutdown and not Processed then
      exit;

    Inc(IdleSpin);
    if IdleSpin < 100 then
      TThread.Yield
    else begin
      FPool.FWakeEvent.WaitFor(10);
      IdleSpin := 0;
    end;
  end;
end;

constructor TTopazAsyncWorkerThread.Create(APool: TTopazAsyncPool;
  AIndex: SizeInt);
begin
  inherited Create(True);

  FreeOnTerminate := False;
  FPool := APool;
  FIndex := AIndex;
  Start;
end;

{ TTopazAsyncPool }

procedure TTopazAsyncPool.EnqueueToWorker(AIndex: SizeInt;
  ATask: TTopazAsyncTask);
begin
  ATask.Connect;
  try
    FDeques[AIndex][ATask.Priority].Push(ATask);
  except
    ATask.Disconnect;
    raise;
  end;
  FWakeEvent.SetEvent;
end;

constructor TTopazAsyncPool.Create(AWorkerCount: SizeInt;
  ARingCapacityPerPriority: NativeInt);
begin
  FLock := TCriticalSection.Create;

  if AWorkerCount <= 0 then
    AWorkerCount := Max(GetLogicalCPUCount, 1);

  FWorkerCount := AWorkerCount;
  FWaitingWorkerCount := 0;
  FWorkerRingCapacity := ARingCapacityPerPriority;

  FFreeTasks := TThreadList.Create;
  FActiveTasks := TList.Create;
  FFreeTasks.Duplicates := dupIgnore;
  FWakeEvent := TEvent.Create(nil, False, False, '');
  FShutdown := False;
end;

procedure TTopazAsyncPool.InitializeWorkers;
var
  i: SizeInt;
  p: TTopazAsyncTaskPriority;
begin
  if Length(FWorkers) > 0 then
    exit;

  SetLength(FWorkers, FWorkerCount);
  SetLength(FDeques, FWorkerCount);

  try
    for i := 0 to FWorkerCount - 1 do
      for p := Low(TTopazAsyncTaskPriority) to High(TTopazAsyncTaskPriority) do
        FDeques[i][p] := TTopazAsyncRingLF.Create(FWorkerRingCapacity);

    for i := 0 to FWorkerCount - 1 do
      FWorkers[i] := TTopazAsyncWorkerThread.Create(Self, i);
  except
    for i := 0 to High(FWorkers) do
      if Assigned(FWorkers[i]) then
        FWorkers[i].Terminate;

    for i := 0 to High(FWorkers) do
      if Assigned(FWorkers[i]) then begin
        FWorkers[i].WaitFor;
        FWorkers[i].Free;
      end;

    for i := 0 to High(FDeques) do
      for p := Low(TTopazAsyncTaskPriority) to High(TTopazAsyncTaskPriority) do
        FreeAndNil(FDeques[i][p]);

    FWorkers := nil;
    FDeques := nil;
    raise;
  end;
end;

destructor TTopazAsyncPool.Destroy;
var
  i: SizeInt;
  p: TTopazAsyncTaskPriority;
  List: TList;
begin
  Shutdown;

  for i := Low(FWorkers) to High(FWorkers) do begin
    if not Assigned(FWorkers[i]) then
      continue;

    FWorkers[i].WaitFor;
    FWorkers[i].Free;
  end;

  for i := Low(FDeques) to High(FDeques) do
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
  FActiveTasks.Free;

  FLock.Free;

  inherited Destroy;
end;

procedure TTopazAsyncPool.Submit(ATask: TTopazAsyncTask);
begin
  if FShutdown then
    exit;

  InitializeWorkers;
  EnqueueToWorker(Random(FWorkerCount), ATask);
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

procedure TTopazAsyncPool.FinishTask(ATask: TTopazAsyncTask);
begin
  FLock.Acquire;
  try
    FActiveTasks.Remove(ATask);
  finally
    FLock.Release;
  end;
end;

procedure TTopazAsyncPool.BeginWorkerWait;
var
  Index: SizeInt;
begin
  FLock.Acquire;
  try
    Inc(FWaitingWorkerCount);
    try
      if not FShutdown and (Length(FWorkers) - FWaitingWorkerCount < FWorkerCount) then begin
        Index := Length(FWorkers);
        SetLength(FWorkers, Index + 1);
        try
          FWorkers[Index] := TTopazAsyncWorkerThread.Create(Self,
            Index mod FWorkerCount);
        except
          SetLength(FWorkers, Index);
          raise;
        end;
      end;
    except
      Dec(FWaitingWorkerCount);
      raise;
    end;
  finally
    FLock.Release;
  end;
end;

procedure TTopazAsyncPool.EndWorkerWait;
begin
  FLock.Acquire;
  try
    Dec(FWaitingWorkerCount);
  finally
    FLock.Release;
  end;
end;

procedure TTopazAsyncPool.Shutdown;
var
  I: SizeInt;
begin
  FLock.Acquire;
  try
    FShutdown := True;
    for I := 0 to FActiveTasks.Count - 1 do
      TTopazAsyncTask(FActiveTasks[I]).Cancel;
    if Assigned(FWakeEvent) then
      FWakeEvent.SetEvent;
  finally
    FLock.Release;
  end;
end;

function TTopazAsyncPool.RunAsync(AProc: TTopazAsyncTaskProcedure;
  APriority: TTopazAsyncTaskPriority; AFutureData: TTopazAsyncFutureData; out
  ATask: TTopazAsyncTask; ACanceledCleanup: TTopazAsyncTaskCleanup): Boolean;
begin
  Result := False;

  FLock.Acquire;
  try
    if FShutdown then begin
      ATask := nil;
      exit;
    end;

    InitializeWorkers;
    ATask := RentTask(AProc, AFutureData, APriority);
    Result := Assigned(ATask);

    if Result then begin
      ATask.FCanceledCleanup := ACanceledCleanup;
      ATask.Connect;
      try
        FActiveTasks.Add(ATask);
        Submit(ATask);
      except
        FActiveTasks.Remove(ATask);
        ATask.Disconnect;
        ReturnTask(ATask);
        ATask := nil;
        raise;
      end;
    end;
  finally
    FLock.Release;
  end;
end;

initialization
  Randomize;

end.
