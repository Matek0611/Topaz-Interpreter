{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Garbage Collector
}

unit Topaz.ByteCode.GC;

{$mode objfpc}
{$goto on}{$H+}
{$modeswitch advancedrecords}
{$optimization orderfields on}
{$align 1}

interface

uses
  {$ifdef WINDOWS}Windows,{$endif}
  Classes, SysUtils, Math, syncobjs, Topaz.SourceUtils, Topaz.FastContainers,
  Topaz.Parser.Expressions, Topaz.ErrorMessages;

type

  TTopazXGarbageObjectMarkState = (
    gmsCandidateForCollection,
    gmsDiscoveredNotScanned,
    gmsReachableAndScanned
  );

  TTopazXManagedObject = class;

  PTopazXManagedObjectArray = ^TTopazXManagedObjectArray;
  TTopazXManagedObjectArray = array of TTopazXManagedObject;

  TTopazXGarbageCollector = class;

  TTopazXFinalizerFilter = function(AObject: TTopazXManagedObject): Boolean of object;
  TTopazXScanHook = procedure(AObject: TTopazXManagedObject) of object;

  { TTopazXManagedObject }

  TTopazXManagedObject = class(TTopazCloneableInterfacedObject)
  protected
    function GetCollector: TTopazXGarbageCollector; virtual;
    function GetIsLiteral: ByteBool; virtual;
    function GetIsYoung: ByteBool; virtual;
    function GetIsFinalized: ByteBool; inline;
    procedure SetIsFinalized(AValue: ByteBool); inline;
    procedure SetCollector(AValue: TTopazXGarbageCollector); virtual;
    procedure SetIsLiteral(AValue: ByteBool); virtual;
    procedure SetIsYoung(AValue: ByteBool); virtual;
  protected
    FPrevObject: TTopazXManagedObject;
    FNextObject: TTopazXManagedObject;
    FGrayIndex: SizeInt;
    FCollector: TTopazXGarbageCollector;
    FMarkState: TTopazXGarbageObjectMarkState;
    FChildren: TTopazXManagedObjectArray;
    FChildrenCount: SizeInt;
    FChildrenCapacity: SizeInt;
    FIsTracked: Boolean;
    FIsRoot: Boolean;
    FGCMeta: Byte;
    // Number of child slots (in collector-owned parents) referencing this object.
    // Zero lets DetachObjectFromParents skip the full heap scan.
    FParentRefs: SizeInt;
    procedure ReleaseChildRefs;
  public
    constructor Create; virtual;
    destructor Destroy; override;

    function IsManaged: Boolean; inline;
    function IsCollectable: Boolean; inline;
    function IsCollectionEnabled: Boolean; virtual;
    function IsRecyclable: Boolean; virtual;
    function HasParentRefs: Boolean; inline;
    procedure ScanExtraChildren(AGC: TTopazXGarbageCollector); virtual;
    function IsRootObject: Boolean; inline;

    procedure AddChild(AChild: TTopazXManagedObject);
    procedure AppendChild(AChild: TTopazXManagedObject);
    procedure RemoveChild(AChild: TTopazXManagedObject);
    procedure ReplaceChild(AOld, ANew: TTopazXManagedObject; var AHint: SizeInt);
    procedure PopChild;
    procedure ClearChildren;
    procedure SetChildSlot(AID: SizeInt; AChild: TTopazXManagedObject);
    function GetChild(AID: SizeInt): TTopazXManagedObject;

    function LiteralHash: UInt32; virtual;
    function ObjectKind: TTopazObjectKind; virtual;
    function Compare(A: TTopazXManagedObject): TValueRelationship; virtual;
    function RawClone: TTopazXManagedObject; virtual;
    function CloneObject: Pointer; override;
    procedure Kill; virtual;

    function PerformUnaryOperationEx(const AOperator: TTopazSourceTokenKind): TTopazXManagedObject; virtual; overload;
    function PerformBinaryOperationEx(AOther: TTopazXManagedObject;
      const AOperator: TTopazSourceTokenKind): TTopazXManagedObject; virtual; overload;

    function Supports(AIID: TGuid): Boolean; virtual;

    property Collector: TTopazXGarbageCollector read GetCollector write SetCollector;
    property IsLiteral: ByteBool read GetIsLiteral write SetIsLiteral;
    property IsYoung: ByteBool read GetIsYoung write SetIsYoung;
    property IsFinalized: ByteBool read GetIsFinalized write SetIsFinalized;
    property Children[AID: SizeInt]: TTopazXManagedObject read GetChild;
  end;

  { TTopazXCollectableObject }

  TTopazXCollectableObject = class(TTopazXManagedObject)
  public
    function IsCollectionEnabled: Boolean; override;
  end;

  { TTopazXGarbageCollector }

  TTopazXGarbageCollector = class(TTopazThreadsafeContainer)
  private
    FLiterals: array[TTopazObjectKind] of array of TTopazXManagedObject;
    FCollecting: Boolean;
    FStale: Boolean;
    FForeign: array of TTopazXManagedObject;
    FForeignCount: SizeInt;
    FObjects: TTopazXManagedObject;
    FRoot: TTopazXManagedObject;
    FRootCount, FRootCapacity: SizeInt;
    FRoots: array of TTopazXManagedObject;
    FGrayStack: array of TTopazXManagedObject;
    FGrayStackCount: SizeInt;
    FObjectCount: SizeInt;
    FAllocationsSinceCollection: SizeInt;
    FBytesSinceCollection: SizeInt;
    FCollectionDue: Boolean;
    FSweepPaced: SizeInt;
    FUnusedObjects: array of TTopazXManagedObject; // for TTopazXObject only!
    FUnusedObjectsSize: SizeInt;
    FClearing: Boolean;
    FFinalizerFilter: TTopazXFinalizerFilter;
    FOnScan: TTopazXScanHook;
    FPending: TTopazXManagedObjectArray;
    FPendingCount: SizeInt;
    FSweeping: Boolean;
    FSweepStamp: Int64;
    FSweepCurrent: TTopazXManagedObject;

    procedure DeferFinalizers;
    function IsObjectSmaller(const A, B: TTopazXManagedObject; const AParams: array of Pointer): Boolean;

    procedure PushGray(AObject: TTopazXManagedObject);
    function PopGray: TTopazXManagedObject;

    procedure DiscoverObject(AObject: TTopazXManagedObject);
    procedure ScanObject(AObject: TTopazXManagedObject);

    procedure Sweep;
    procedure SweepStep(ABudget: SizeInt);
    procedure FinishSweep;
    procedure CollectNow(ALazy: Boolean);
    procedure Mark;
    procedure RememberForeign(AObject: TTopazXManagedObject);
    procedure ResetForeign;
    procedure EnsureRootCapacity;
    procedure DetachObjectFromParents(AObject: TTopazXManagedObject);

    procedure ClearUnusedObjects;
    function AddUnusedObject(const AObject: TTopazXManagedObject): Boolean;
  public
    function ReachableFromRoots(AObject: TTopazXManagedObject): Boolean;
    procedure MarkObject(AObject: TTopazXManagedObject);
    constructor Create;
    destructor Destroy; override;

    procedure StartIncrementalCollection;
    procedure Step;
    procedure Collect;
    procedure AutoCollect;
    procedure AddMemoryPressure(ABytes: SizeInt);
    procedure CollectWhenIdle;
    procedure ListObjects(out AObjects: TTopazXManagedObjectArray);
    procedure Clear;
    function TakePendingFinalizer: TTopazXManagedObject;

    procedure Track(AObject: TTopazXManagedObject);
    procedure Untrack(AObject: TTopazXManagedObject);
    procedure AddRoot(AObject: TTopazXManagedObject);
    procedure RemoveRoot(AObject: TTopazXManagedObject);
    procedure WriteBarrier(AParent, AChild: TTopazXManagedObject);

    function ReuseObject: TTopazXManagedObject;

    function GetLiteral(AValue: TTopazXLiteralExpression): TTopazXManagedObject;
    function GetLiteral(AObject: TTopazXManagedObject): TTopazXManagedObject;
    procedure AddLiteral(AObject: TTopazXManagedObject);
    function HasLiteral(AObject: TTopazXManagedObject): TValueSign;
    function RetrieveLiteral(AObject: TTopazXManagedObject; AFree: Boolean = True): TTopazXManagedObject;
    procedure ClearLiterals;

    property Root: TTopazXManagedObject read FRoot;
    property Clearing: Boolean read FClearing;
    property CollectionDue: Boolean read FCollectionDue;
    property FinalizerFilter: TTopazXFinalizerFilter read FFinalizerFilter write FFinalizerFilter;
    property OnScan: TTopazXScanHook read FOnScan write FOnScan;
  end;

const
  MAX_UNUSED_OBJECTS = 2 << 10;

var
  TopazGCFloor: SizeInt = 16384;
  TopazGCByteFloor: SizeInt = 64 shl 20;
  LazySweepChunk: SizeInt = 128;
  LazySweepPace: SizeInt = 4;
  LazySweepMicros: Int64 = 1500;
  LazySweepGapMicros: Int64 = 8000;
  TopazGCRecycleLimit: SizeInt = MAX_UNUSED_OBJECTS;

implementation

function GCMicros: Int64;
{$ifdef WINDOWS}
var
  Counter, Frequency: Int64;
begin
  QueryPerformanceCounter(Counter);
  QueryPerformanceFrequency(Frequency);
  Result := Counter * 1000000 div Frequency;
end;
{$else}
begin
  Result := Int64(GetTickCount64) * 1000;
end;
{$endif}

{ TTopazXManagedObject }

function TTopazXManagedObject.GetCollector: TTopazXGarbageCollector;
begin
  Result := FCollector;
end;

function TTopazXManagedObject.GetIsLiteral: ByteBool;
begin
  Result := FGCMeta and 1 <> 0;
end;

function TTopazXManagedObject.GetIsFinalized: ByteBool;
begin
  Result := FGCMeta and 4 <> 0;
end;

procedure TTopazXManagedObject.SetIsFinalized(AValue: ByteBool);
begin
  if AValue then FGCMeta := FGCMeta or 4
  else FGCMeta := FGCMeta and not Byte(4);
end;

function TTopazXManagedObject.GetIsYoung: ByteBool;
begin
  Result := FGCMeta and 2 <> 0;
end;

procedure TTopazXManagedObject.SetCollector(AValue: TTopazXGarbageCollector);
label
  Done;
var
  OldCollector, FirstCollector, SecondCollector: TTopazXGarbageCollector;
  WasRoot: Boolean;
  ChildWasRoot: Boolean;
  I: SizeInt;
  PendingCount, PendingIndex, PendingCap: SizeInt;
  SeenCapacity, SeenCount: SizeInt;
  CurrentObject, Child: TTopazXManagedObject;
  SmallPending: array[0..15] of TTopazXManagedObject;
  PendingPtr: PPointer;
  HeapPending: array of Pointer;
  SmallSeen: array[0..15] of Pointer;
  SeenSet: array of Pointer;

  procedure SeenInsertNoCheck(AObject: Pointer);
  var
    Slot: SizeInt;
  begin
    Slot := (PtrUInt(AObject) shr 4) * 2654435761 and (SeenCapacity - 1);
    while Assigned(SeenSet[Slot]) do
      Slot := (Slot + 1) and (SeenCapacity - 1);
    SeenSet[Slot] := AObject;
  end;

  function SeenSetAdd(AObject: Pointer): Boolean;
  var
    Slot, J: SizeInt;
    Old: array of Pointer;
  begin
    if SeenCapacity = 0 then begin
      for J := 0 to SeenCount - 1 do
        if SmallSeen[J] = AObject then
          exit(False);
      if SeenCount < Length(SmallSeen) then begin
        SmallSeen[SeenCount] := AObject;
        Inc(SeenCount);
        exit(True);
      end;
      SeenCapacity := 64;
      SetLength(SeenSet, SeenCapacity);
      for J := 0 to SeenCount - 1 do
        SeenInsertNoCheck(SmallSeen[J]);
    end;

    if (SeenCount + 1) * 2 > SeenCapacity then begin
      Old := SeenSet;
      SeenCapacity := SeenCapacity * 2;
      SeenSet := nil;
      SetLength(SeenSet, SeenCapacity);
      for J := 0 to High(Old) do
        if Assigned(Old[J]) then
          SeenInsertNoCheck(Old[J]);
    end;
    Slot := (PtrUInt(AObject) shr 4) * 2654435761 and (SeenCapacity - 1);
    while Assigned(SeenSet[Slot]) do begin
      if SeenSet[Slot] = AObject then
        exit(False);
      Slot := (Slot + 1) and (SeenCapacity - 1);
    end;
    SeenSet[Slot] := AObject;
    Inc(SeenCount);
    Result := True;
  end;

begin
  if (FCollector = AValue) or not IsCollectionEnabled then
    exit;

  OldCollector := FCollector;
  FirstCollector := nil;
  SecondCollector := nil;

  if Assigned(OldCollector) and Assigned(AValue) then begin
    if PtrUInt(OldCollector) < PtrUInt(AValue) then begin
      FirstCollector := OldCollector;
      SecondCollector := AValue;
    end else begin
      FirstCollector := AValue;
      SecondCollector := OldCollector;
    end;
  end else if Assigned(OldCollector) then
    FirstCollector := OldCollector
  else
    FirstCollector := AValue;

  if Assigned(FirstCollector) then
    FirstCollector.FCS.Enter;
  if Assigned(SecondCollector) then
    SecondCollector.FCS.Enter;
  try
    if FCollector <> OldCollector then
      goto Done;

    WasRoot := FIsRoot;
    if Assigned(OldCollector) then
      OldCollector.Untrack(Self);

    FCollector := AValue;

    if Assigned(FCollector) then begin
      FCollector.Track(Self);

      if WasRoot then
        FCollector.AddRoot(Self);

      if FChildrenCount > 0 then begin
        SeenCapacity := 0;
        SeenCount := 0;
        PendingCap := Length(SmallPending);
        PendingPtr := @SmallPending[0];
        PendingPtr[0] := Self;
        PendingCount := 1;
        PendingIndex := 0;
        SeenSetAdd(Self);

        while PendingIndex < PendingCount do begin
          CurrentObject := TTopazXManagedObject(PendingPtr[PendingIndex]);
          Inc(PendingIndex);

          for I := 0 to CurrentObject.FChildrenCount - 1 do begin
            Child := CurrentObject.FChildren[I];
            if not Assigned(Child) then
              continue;

            if Child.FCollector = OldCollector then begin
              ChildWasRoot := Child.FIsRoot;
              if Assigned(OldCollector) then
                OldCollector.Untrack(Child);
              Child.FCollector := AValue;
              AValue.Track(Child);
              if ChildWasRoot then
                AValue.AddRoot(Child);
            end else if Child.FCollector = nil then begin
              ChildWasRoot := Child.FIsRoot;
              Child.FCollector := AValue;
              AValue.Track(Child);
              if ChildWasRoot then
                AValue.AddRoot(Child);
            end;

            if Child.FCollector <> AValue then
              continue;

            if not Child.FIsTracked then
              AValue.Track(Child);

            if SeenSetAdd(Child) then begin
              if PendingCount >= PendingCap then begin
                if Length(HeapPending) = 0 then begin
                  SetLength(HeapPending, PendingCap * 2);
                  Move(PendingPtr^, HeapPending[0], PendingCount * SizeOf(Pointer));
                end else
                  SetLength(HeapPending, Length(HeapPending) * 2);
                PendingCap := Length(HeapPending);
                PendingPtr := @HeapPending[0];
              end;
              PendingPtr[PendingCount] := Child;
              Inc(PendingCount);
            end;
          end;
        end;
      end;
    end;

    Done:
  finally
    if Assigned(SecondCollector) then
      SecondCollector.FCS.Leave;
    if Assigned(FirstCollector) then
      FirstCollector.FCS.Leave;
  end;
end;

procedure TTopazXManagedObject.SetIsLiteral(AValue: ByteBool);
label
  Done;
var
  GC: TTopazXGarbageCollector;
begin
  if IsLiteral = AValue then
    exit;

  GC := FCollector;
  if Assigned(GC) then
    GC.FCS.Enter;
  try
    if IsLiteral = AValue then
      goto Done;

    if Assigned(GC) then
      GC.Untrack(Self);

    if AValue then FGCMeta := FGCMeta or 1
    else FGCMeta := FGCMeta and not Byte(1);

    if Assigned(GC) then
      GC.Track(Self);

    Done:
  finally
    if Assigned(GC) then
      GC.FCS.Leave;
  end;
end;

procedure TTopazXManagedObject.SetIsYoung(AValue: ByteBool);
var
  GC: TTopazXGarbageCollector;
begin
  GC := FCollector;
  if Assigned(GC) then
    GC.FCS.Enter;
  try
    if AValue then FGCMeta := FGCMeta or 2
    else FGCMeta := FGCMeta and not Byte(2);
  finally
    if Assigned(GC) then
      GC.FCS.Leave;
  end;
end;

constructor TTopazXManagedObject.Create;
begin
  inherited Create;

  FNextObject := nil;
  FPrevObject := nil;
  FGrayIndex := -1;
  FMarkState := gmsCandidateForCollection;
  FCollector := nil;
  FGCMeta := %00000000;
  SetLength(FChildren, 0);
  FChildrenCapacity := 0;
  FChildrenCount := 0;
  FIsTracked := False;
  FIsRoot := False;
end;

destructor TTopazXManagedObject.Destroy;
var
  GC: TTopazXGarbageCollector;
begin
  GC := FCollector;
  if Assigned(GC) then begin
    GC.FCS.Enter;
    try
      GC.DetachObjectFromParents(Self);
      GC.Untrack(Self);
      ReleaseChildRefs;
      FCollector := nil;
    finally
      GC.FCS.Leave;
    end;
  end;

  SetLength(FChildren, 0);

  inherited Destroy;
end;

function TTopazXManagedObject.IsManaged: Boolean;
begin
  Result := Assigned(FCollector);
end;

function TTopazXManagedObject.IsCollectable: Boolean;
begin
  Result := not IsManaged and not IsLiteral and IsCollectionEnabled;
end;

function TTopazXManagedObject.IsCollectionEnabled: Boolean;
begin
  Result := False;
end;

procedure TTopazXManagedObject.ScanExtraChildren(AGC: TTopazXGarbageCollector);
begin
end;

function TTopazXManagedObject.HasParentRefs: Boolean;
begin
  Result := FParentRefs > 0;
end;

function TTopazXManagedObject.IsRootObject: Boolean;
begin
  Result := FIsRoot;
end;

function TTopazXManagedObject.IsRecyclable: Boolean;
begin
  Result := False;
end;

procedure TTopazXManagedObject.AddChild(AChild: TTopazXManagedObject);
begin
  AppendChild(AChild);
end;

procedure TTopazXManagedObject.AppendChild(AChild: TTopazXManagedObject);
var
  GC: TTopazXGarbageCollector;
begin
  if not Assigned(AChild) or not AChild.IsCollectionEnabled then
    exit;

  repeat
    GC := FCollector;
    if not Assigned(GC) and AChild.IsLiteral then
      break;
    if AChild.FCollector <> GC then
      AChild.Collector := GC;

    if not Assigned(GC) then
      break;

    GC.FCS.Enter;
    if (FCollector = GC) and (AChild.FCollector = GC) then
      break;
    GC.FCS.Leave;
  until False;

  try
    if FChildrenCount >= FChildrenCapacity then begin
      if FChildrenCapacity = 0 then
        FChildrenCapacity := 4
      else if FChildrenCapacity > High(SizeInt) div 2 then
        raise EOutOfMemory.Create(TopazMessage(tmManagedObjectChildCapacityExceeded))
      else
        FChildrenCapacity := FChildrenCapacity * 2;
      SetLength(FChildren, FChildrenCapacity);
    end;

    FChildren[FChildrenCount] := AChild;
    Inc(FChildrenCount);
    Inc(AChild.FParentRefs);

    if Assigned(GC) and
       (FMarkState = gmsReachableAndScanned) and
       (AChild.FMarkState = gmsCandidateForCollection) then
      GC.DiscoverObject(AChild);
  finally
    if Assigned(GC) then
      GC.FCS.Leave;
  end;
end;

procedure TTopazXManagedObject.ReplaceChild(AOld, ANew: TTopazXManagedObject;
  var AHint: SizeInt);
var
  GC: TTopazXGarbageCollector;
  i: SizeInt;
  Replaced: Boolean;
begin
  Replaced := False;
  GC := FCollector;
  if Assigned(GC) and Assigned(AOld) and Assigned(ANew) and
     ANew.IsCollectionEnabled then begin
    if ANew.FCollector <> GC then
      ANew.Collector := GC;
    GC.FCS.Enter;
    try
      if (FCollector = GC) and (ANew.FCollector = GC) then begin
        i := AHint;
        if (i < 0) or (i >= FChildrenCount) or (FChildren[i] <> AOld) then begin
          i := FChildrenCount - 1;
          while (i >= 0) and (FChildren[i] <> AOld) do
            Dec(i);
        end;
        if i >= 0 then begin
          if AOld.FParentRefs > 0 then
            Dec(AOld.FParentRefs);
          FChildren[i] := ANew;
          AHint := i;
          Inc(ANew.FParentRefs);
          if (FMarkState = gmsReachableAndScanned) and
             (ANew.FMarkState = gmsCandidateForCollection) then
            GC.DiscoverObject(ANew);
          Replaced := True;
        end;
      end;
    finally
      GC.FCS.Leave;
    end;
  end;

  if not Replaced then begin
    RemoveChild(AOld);
    AddChild(ANew);
  end;
end;

procedure TTopazXManagedObject.RemoveChild(AChild: TTopazXManagedObject);
label
  Done;
var
  GC: TTopazXGarbageCollector;
  i: SizeInt;
begin
  GC := FCollector;
  if Assigned(GC) then
    GC.FCS.Enter;

  try
    for i := FChildrenCount - 1 downto 0 do begin
      if FChildren[i] = AChild then begin
        if Assigned(GC) and (AChild.FParentRefs > 0) then
          Dec(AChild.FParentRefs);
        if i < FChildrenCount - 1 then
          FChildren[i] := FChildren[FChildrenCount - 1];
        Dec(FChildrenCount);
        FChildren[FChildrenCount] := nil;
        goto Done;
      end;
    end;

    Done:
  finally
    if Assigned(GC) then
      GC.FCS.Leave;
  end;
end;

procedure TTopazXManagedObject.PopChild;
var
  GC: TTopazXGarbageCollector;
begin
  GC := FCollector;
  if Assigned(GC) then
    GC.FCS.Enter;

  try
    if FChildrenCount > 0 then begin
      Dec(FChildrenCount);
      if Assigned(GC) and Assigned(FChildren[FChildrenCount]) and
        (FChildren[FChildrenCount].FParentRefs > 0) then
        Dec(FChildren[FChildrenCount].FParentRefs);
      FChildren[FChildrenCount] := nil;
    end;
  finally
    if Assigned(GC) then
      GC.FCS.Leave;
  end;
end;

procedure TTopazXManagedObject.ClearChildren;
var
  GC: TTopazXGarbageCollector;
begin
  GC := FCollector;
  if Assigned(GC) then
    GC.FCS.Enter;

  try
    if Assigned(GC) then ReleaseChildRefs;
    SetLength(FChildren, 0);
    FChildrenCapacity := 0;
    FChildrenCount := 0;
  finally
    if Assigned(GC) then
      GC.FCS.Leave;
  end;
end;

procedure TTopazXManagedObject.SetChildSlot(AID: SizeInt;
  AChild: TTopazXManagedObject);
begin
  if (AID < 0) or (AID >= FChildrenCount) or (FChildren[AID] = AChild) then
    exit;
  if Assigned(FCollector) and Assigned(FChildren[AID]) and
    (FChildren[AID].FParentRefs > 0) then
    Dec(FChildren[AID].FParentRefs);
  FChildren[AID] := AChild;
  if Assigned(AChild) then Inc(AChild.FParentRefs);
end;

function TTopazXManagedObject.GetChild(AID: SizeInt): TTopazXManagedObject;
label
  Done;
var
  GC: TTopazXGarbageCollector;
begin
  Result := nil;

  GC := FCollector;
  if Assigned(GC) then
    GC.FCS.Enter;

  try
    if (AID < 0) or (AID >= FChildrenCount) then
      goto Done;

    Result := FChildren[AID];

    Done:
  finally
    if Assigned(GC) then
      GC.FCS.Leave;
  end;
end;

function TTopazXManagedObject.LiteralHash: UInt32;
begin
  Result := 0;
end;

function TTopazXManagedObject.ObjectKind: TTopazObjectKind;
begin
  Result := okNone;
end;

function TTopazXManagedObject.Compare(A: TTopazXManagedObject
  ): TValueRelationship;
begin
  Result := -1;
end;

procedure TTopazXManagedObject.ReleaseChildRefs;
var
  I: SizeInt;
begin
  for I := 0 to FChildrenCount - 1 do
    if Assigned(FChildren[I]) and (FChildren[I].FParentRefs > 0) then
      Dec(FChildren[I].FParentRefs);
end;

function TTopazXManagedObject.RawClone: TTopazXManagedObject;
begin
  Result := TTopazXManagedObject.Create;
  Result.Collector := FCollector;
end;

function TTopazXManagedObject.CloneObject: Pointer;
begin
  Result := RawClone();
  TTopazXManagedObject(Result).Collector := FCollector;
end;

procedure TTopazXManagedObject.Kill;
begin
  if Assigned(FCollector) then
    FCollector.DetachObjectFromParents(Self);

  ClearChildren;

  Collector := nil;
  FPrevObject := nil;
  FNextObject := nil;
  FGrayIndex := -1;
  FIsTracked := False;
  FIsRoot := False;
  FMarkState := gmsCandidateForCollection;
  FGCMeta := 0;
end;

function TTopazXManagedObject.PerformUnaryOperationEx(const AOperator:
  TTopazSourceTokenKind): TTopazXManagedObject;
begin
  Result := nil;
end;

function TTopazXManagedObject.PerformBinaryOperationEx(AOther:
  TTopazXManagedObject; const AOperator: TTopazSourceTokenKind):
  TTopazXManagedObject;
begin
  Result := nil;
end;

function TTopazXManagedObject.Supports(AIID: TGuid): Boolean;
begin
  Result := False;
end;

{ TTopazXCollectableObject }

function TTopazXCollectableObject.IsCollectionEnabled: Boolean;
begin
  Result := True;
end;

{ TTopazXGarbageCollector }

function TTopazXGarbageCollector.IsObjectSmaller(const A, B: TTopazXManagedObject;
  const AParams: array of Pointer): Boolean;
begin
  Result := A.Compare(B) < 0;
end;

procedure TTopazXGarbageCollector.PushGray(AObject: TTopazXManagedObject);
begin
  FCS.Enter;
  try
    if FGrayStackCount >= Length(FGrayStack) then begin
      if Length(FGrayStack) > High(SizeInt) div 2 then
        raise EOutOfMemory.Create(
            TopazMessage(tmGarbageCollectorGrayStackCapacityExceeded));
      SetLength(FGrayStack, Max(4, Length(FGrayStack) * 2));
    end;

    FGrayStack[FGrayStackCount] := AObject;
    AObject.FGrayIndex := FGrayStackCount;
    Inc(FGrayStackCount);
  finally
    FCS.Leave;
  end;
end;

function TTopazXGarbageCollector.PopGray: TTopazXManagedObject;
label
  Done;
begin
  FCS.Enter;
  try
    if FGrayStackCount = 0 then begin
      Result := nil;
      goto Done;
    end;

    Dec(FGrayStackCount);
    Result := FGrayStack[FGrayStackCount];
    FGrayStack[FGrayStackCount] := nil;

    if Assigned(Result) then
      Result.FGrayIndex := -1;

    Done:
  finally
    FCS.Leave;
  end;
end;

procedure TTopazXGarbageCollector.DiscoverObject(AObject: TTopazXManagedObject);
begin
  if not Assigned(AObject) or (AObject.FMarkState <> gmsCandidateForCollection) then
    exit;

  AObject.FMarkState := gmsDiscoveredNotScanned;
  PushGray(AObject);
  if AObject.FCollector <> Self then
    RememberForeign(AObject);
end;

procedure TTopazXGarbageCollector.RememberForeign(AObject: TTopazXManagedObject);
begin
  if FForeignCount >= Length(FForeign) then
    SetLength(FForeign, Max(16, Length(FForeign) * 2));
  FForeign[FForeignCount] := AObject;
  Inc(FForeignCount);
end;

procedure TTopazXGarbageCollector.ResetForeign;
var
  I: SizeInt;
begin
  for I := 0 to FForeignCount - 1 do
    if not FForeign[I].IsLiteral then
      FForeign[I].FMarkState := gmsCandidateForCollection;
  FForeignCount := 0;
end;

procedure TTopazXGarbageCollector.ScanObject(AObject: TTopazXManagedObject);
var
  i: SizeInt;
begin
  for i := 0 to AObject.FChildrenCount - 1 do
    DiscoverObject(AObject.FChildren[i]);

  AObject.ScanExtraChildren(Self);
  if Assigned(FOnScan) then
    FOnScan(AObject);

  AObject.FMarkState := gmsReachableAndScanned;
  AObject.IsYoung := False;
end;

procedure TTopazXGarbageCollector.Mark;
var
  Current, Child: TTopazXManagedObject;
  I: SizeInt;
begin
  while FGrayStackCount > 0 do begin
    Dec(FGrayStackCount);
    Current := FGrayStack[FGrayStackCount];
    FGrayStack[FGrayStackCount] := nil;
    if not Assigned(Current) then
      continue;
    Current.FGrayIndex := -1;

    for I := 0 to Current.FChildrenCount - 1 do begin
      Child := Current.FChildren[I];
      if Assigned(Child) and (Child.FMarkState = gmsCandidateForCollection) then begin
        if FGrayStackCount >= Length(FGrayStack) then
          PushGray(Child)
        else begin
          FGrayStack[FGrayStackCount] := Child;
          Child.FGrayIndex := FGrayStackCount;
          Inc(FGrayStackCount);
        end;
        Child.FMarkState := gmsDiscoveredNotScanned;
        if Child.FCollector <> Self then
          RememberForeign(Child);
      end;
    end;

    Current.ScanExtraChildren(Self);
    if Assigned(FOnScan) then
      FOnScan(Current);

    Current.FMarkState := gmsReachableAndScanned;
    Current.FGCMeta := Current.FGCMeta and not Byte(2);
  end;
end;

procedure TTopazXGarbageCollector.SweepStep(ABudget: SizeInt);
var
  Cur, Prev, Next: TTopazXManagedObject;
begin
  Cur := FSweepCurrent;

  while Assigned(Cur) and (ABudget > 0) do begin
    Next := Cur.FNextObject;
    Dec(ABudget);

    if Cur.FMarkState = gmsCandidateForCollection then begin
      Prev := Cur.FPrevObject;
      if not Assigned(Prev) then
        FObjects := Next
      else
        Prev.FNextObject := Next;

      if Assigned(Next) then
        Next.FPrevObject := Prev;

      Cur.FPrevObject := nil;
      Cur.FNextObject := nil;
      Cur.FGrayIndex := -1;
      Cur.FCollector := nil;
      Cur.FIsTracked := False;
      Cur.FIsRoot := False;
      Dec(FObjectCount);
      FSweepCurrent := Next;
      if (FUnusedObjectsSize < 0) or not Cur.IsRecyclable or not AddUnusedObject(Cur) then
        Cur.Free;
      Next := FSweepCurrent;
    end else
      Cur.FMarkState := gmsCandidateForCollection;

    Cur := Next;
    FSweepCurrent := Cur;
  end;

  FSweepCurrent := Cur;
  if not Assigned(Cur) then
    FSweeping := False;
end;

procedure TTopazXGarbageCollector.FinishSweep;
begin
  if not FSweeping then
    exit;

  FCS.Enter;
  try
    SweepStep(High(SizeInt));
    FSweeping := False;
    FSweepCurrent := nil;
  finally
    FCS.Leave;
  end;
end;

procedure TTopazXGarbageCollector.Sweep;
var
  Cur, Prev, Next: TTopazXManagedObject;
begin
  Prev := nil;
  Cur := FObjects;

  while Assigned(Cur) do begin
    Next := Cur.FNextObject;

    if Cur.FMarkState = gmsCandidateForCollection then begin
      if not Assigned(Prev) then
        FObjects := Next
      else
        Prev.FNextObject := Next;

      if Assigned(Next) then
        Next.FPrevObject := Prev;

      Cur.FPrevObject := nil;
      Cur.FNextObject := nil;
      Cur.FGrayIndex := -1;
      Cur.FCollector := nil;
      Cur.FIsTracked := False;
      Cur.FIsRoot := False;
      Dec(FObjectCount);
      if (FUnusedObjectsSize < 0) or not Cur.IsRecyclable or not AddUnusedObject(Cur) then
        Cur.Free;
    end else begin
      Cur.FMarkState := gmsCandidateForCollection;
      Prev := Cur;
    end;

    Cur := Next;
  end;
end;

procedure TTopazXGarbageCollector.EnsureRootCapacity;
begin
  if FRootCount >= FRootCapacity then begin
    if FRootCapacity > High(SizeInt) div 2 then
      raise EOutOfMemory.Create(TopazMessage(tmGarbageCollectorRootCapacityExceeded));
    FRootCapacity := Max(64, FRootCapacity * 2);
    SetLength(FRoots, FRootCapacity);
  end;
end;

procedure TTopazXGarbageCollector.DetachObjectFromParents(
  AObject: TTopazXManagedObject);
var
  Parent: TTopazXManagedObject;
  Kind: TTopazObjectKind;
  I, ChildIndex: SizeInt;

  procedure RemoveReferences(AParent: TTopazXManagedObject);
  begin
    if not Assigned(AParent) then
      exit;

    ChildIndex := 0;
    while ChildIndex < AParent.FChildrenCount do
      if AParent.FChildren[ChildIndex] = AObject then begin
        if AObject.FParentRefs > 0 then Dec(AObject.FParentRefs);
        Dec(AParent.FChildrenCount);
        AParent.FChildren[ChildIndex] :=
          AParent.FChildren[AParent.FChildrenCount];
        AParent.FChildren[AParent.FChildrenCount] := nil;
      end else
        Inc(ChildIndex);
  end;
begin
  if not Assigned(AObject) or (AObject.FParentRefs <= 0) then
    exit;

  FCS.Enter;
  try
    Parent := FObjects;
    while Assigned(Parent) do begin
      RemoveReferences(Parent);
      Parent := Parent.FNextObject;
    end;

    for Kind := Low(FLiterals) to High(FLiterals) do
      for I := Low(FLiterals[Kind]) to High(FLiterals[Kind]) do
        RemoveReferences(FLiterals[Kind, I]);
  finally
    FCS.Leave;
  end;
end;

procedure TTopazXGarbageCollector.ClearUnusedObjects;
var
  i: SizeInt;
begin
  FCS.Enter;
  try
    for i := 0 to FUnusedObjectsSize - 1 do begin
      if Assigned(FUnusedObjects[i]) then
        FUnusedObjects[i].Free;
      FUnusedObjects[i] := nil;
    end;

    FUnusedObjectsSize := 0;
  finally
    FCS.Leave;
  end;
end;

function TTopazXGarbageCollector.AddUnusedObject(
  const AObject: TTopazXManagedObject): Boolean;
label
  Done;
begin
  Result := False;

  FCS.Enter;
  try
    if FUnusedObjectsSize >= TopazGCRecycleLimit then
      goto Done;

    AObject.Kill;
    FUnusedObjects[FUnusedObjectsSize] := AObject;
    Inc(FUnusedObjectsSize);
    Result := True;

    Done:
  finally
    FCS.Leave;
  end;
end;

constructor TTopazXGarbageCollector.Create;
begin
  inherited Create;

  FCollecting := False;
  FRootCapacity := 64;
  FRootCount := 0;
  SetLength(FRoots, FRootCapacity);

  FObjects := nil;
  SetLength(FGrayStack, 256);
  FGrayStackCount := 0;

  FUnusedObjectsSize := 0;
  SetLength(FUnusedObjects, MAX_UNUSED_OBJECTS);
  FObjectCount := 0;
  FAllocationsSinceCollection := 0;

  ClearLiterals;
end;

procedure TTopazXGarbageCollector.ListObjects(
  out AObjects: TTopazXManagedObjectArray);
var
  Current: TTopazXManagedObject;
  Count: SizeInt;
begin
  AObjects := nil;
  FCS.Enter;
  try
    SetLength(AObjects, FObjectCount);
    Count := 0;
    Current := FObjects;
    while Assigned(Current) and (Count < Length(AObjects)) do begin
      AObjects[Count] := Current;
      Inc(Count);
      Current := Current.FNextObject;
    end;
    SetLength(AObjects, Count);
  finally
    FCS.Leave;
  end;
end;

destructor TTopazXGarbageCollector.Destroy;
begin
  ClearUnusedObjects;
  FUnusedObjectsSize := -1;
  Collect;
  FClearing := True;
  Clear;
  ClearLiterals;

  inherited Destroy;
end;

procedure TTopazXGarbageCollector.MarkObject(AObject: TTopazXManagedObject);
begin
  DiscoverObject(AObject);
end;

function TTopazXGarbageCollector.ReachableFromRoots(AObject: TTopazXManagedObject): Boolean;
var
  Cur: TTopazXManagedObject;
begin
  FCS.Enter;
  try
    StartIncrementalCollection;
    while FGrayStackCount > 0 do
      Step;
    Result := AObject.FMarkState <> gmsCandidateForCollection;
    ResetForeign;
    Cur := FObjects;
    while Assigned(Cur) do begin
      Cur.FMarkState := gmsCandidateForCollection;
      Cur := Cur.FNextObject;
    end;
  finally
    FCS.Leave;
  end;
end;

procedure TTopazXGarbageCollector.StartIncrementalCollection;
var
  i: SizeInt;
  k: TTopazObjectKind;
  Cur: TTopazXManagedObject;
begin
  FCS.Enter;
  try
    FinishSweep;
    for i := 0 to FGrayStackCount - 1 do begin
      if Assigned(FGrayStack[i]) then begin
        FGrayStack[i].FGrayIndex := -1;
        FGrayStack[i].FMarkState := gmsCandidateForCollection;
      end;
      FGrayStack[i] := nil;
    end;
    FGrayStackCount := 0;

    if FStale then begin
      Cur := FObjects;
      while Assigned(Cur) do begin
        Cur.FMarkState := gmsCandidateForCollection;
        Cur := Cur.FNextObject;
      end;
    end;

    for i := 0 to FRootCount - 1 do
      DiscoverObject(FRoots[i]);

    for i := 0 to FPendingCount - 1 do
      DiscoverObject(FPending[i]);

    for k := Low(FLiterals) to High(FLiterals) do
      for i := Low(FLiterals[k]) to High(FLiterals[k]) do
        DiscoverObject(FLiterals[k, i]);
  finally
    FCS.Leave;
  end;
end;

procedure TTopazXGarbageCollector.Step;
begin
  FCS.Enter;
  try
    if FGrayStackCount > 0 then
      ScanObject(PopGray);
  finally
    FCS.Leave;
  end;
end;

procedure TTopazXGarbageCollector.Collect;
begin
  CollectNow(False);
end;

procedure TTopazXGarbageCollector.CollectNow(ALazy: Boolean);
label
  Done;
begin
  FCS.Enter;
  try
    if FCollecting then
      goto Done;

    FinishSweep;
    FCollecting := True;
    try
      StartIncrementalCollection;
      FStale := True;
      Mark;
      DeferFinalizers;
      ResetForeign;

      if ALazy and (FUnusedObjectsSize >= 0) then begin
        FSweepCurrent := FObjects;
        FSweeping := True;
        FSweepPaced := 0;
        SweepStep(LazySweepChunk);
        FSweepStamp := GCMicros;
      end else
        Sweep;
      FStale := False;
      FAllocationsSinceCollection := 0;
      FBytesSinceCollection := 0;
      FCollectionDue := False;
    finally
      FCollecting := False;
    end;

    Done:
  finally
    FCS.Leave;
  end;
end;

procedure TTopazXGarbageCollector.DeferFinalizers;
var
  Current: TTopazXManagedObject;
  First, I: SizeInt;
begin
  if not Assigned(FFinalizerFilter) or (FUnusedObjectsSize < 0) then
    exit;

  First := FPendingCount;
  Current := FObjects;
  while Assigned(Current) do begin
    if (Current.FMarkState = gmsCandidateForCollection) and FFinalizerFilter(Current) then begin
      if FPendingCount >= Length(FPending) then
        SetLength(FPending, Max(16, Length(FPending) * 2));
      FPending[FPendingCount] := Current;
      Inc(FPendingCount);
    end;
    Current := Current.FNextObject;
  end;

  if FPendingCount = First then
    exit;

  for I := First to FPendingCount - 1 do
    DiscoverObject(FPending[I]);
  Mark;
end;

function TTopazXGarbageCollector.TakePendingFinalizer: TTopazXManagedObject;
begin
  Result := nil;
  FCS.Enter;
  try
    if FPendingCount > 0 then begin
      Dec(FPendingCount);
      Result := FPending[FPendingCount];
      FPending[FPendingCount] := nil;
      AddRoot(Result);
    end;
  finally
    FCS.Leave;
  end;
end;

procedure TTopazXGarbageCollector.AutoCollect;
var
  DoCollect: Boolean;
  Deadline: Int64;
  Owed: SizeInt;
begin
  FCS.Enter;
  try
    if FSweeping then begin
      Owed := FAllocationsSinceCollection - FSweepPaced;
      if Owed >= LazySweepChunk then begin
        FSweepPaced := FAllocationsSinceCollection;
        SweepStep(Owed * LazySweepPace);
      end;
      Deadline := GCMicros;
      if FSweeping and (Deadline - FSweepStamp >= LazySweepGapMicros) then begin
        Deadline := Deadline + LazySweepMicros;
        repeat
          SweepStep(LazySweepChunk);
        until not FSweeping or (GCMicros >= Deadline);
        FSweepStamp := GCMicros;
      end;
      exit;
    end;
    DoCollect := (FAllocationsSinceCollection >=
      Max(TopazGCFloor, FObjectCount div 2)) or
      (FBytesSinceCollection >= TopazGCByteFloor);
  finally
    FCS.Leave;
  end;

  if DoCollect then
    CollectNow(True);
end;

procedure TTopazXGarbageCollector.AddMemoryPressure(ABytes: SizeInt);
begin
  FCS.Enter;
  try
    if FBytesSinceCollection < High(SizeInt) - ABytes then
      Inc(FBytesSinceCollection, ABytes);
    if FBytesSinceCollection >= TopazGCByteFloor then
      FCollectionDue := True;
  finally
    FCS.Leave;
  end;
end;

procedure TTopazXGarbageCollector.CollectWhenIdle;
var
  DoCollect: Boolean;
begin
  FCS.Enter;
  try
    if FSweeping then begin
      SweepStep(LazySweepChunk * 8);
      FSweepStamp := GCMicros;
      exit;
    end;
    DoCollect := FAllocationsSinceCollection >=
      Max(TopazGCFloor, FObjectCount div 2) div 2;
  finally
    FCS.Leave;
  end;

  if DoCollect then
    CollectNow(True);
end;

procedure TTopazXGarbageCollector.Clear;
var
  Cur, Next: TTopazXManagedObject;
  i: SizeInt;
begin
  FCS.Enter;
  try
    for i := 0 to FGrayStackCount - 1 do begin
      if Assigned(FGrayStack[i]) then
        FGrayStack[i].FGrayIndex := -1;
      FGrayStack[i] := nil;
    end;
    FGrayStackCount := 0;
    FSweeping := False;
    FSweepCurrent := nil;

    Cur := FObjects;
    while Assigned(Cur) do begin
      Next := Cur.FNextObject;
      Cur.FPrevObject := nil;
      Cur.FNextObject := nil;
      Cur.FGrayIndex := -1;
      Cur.FCollector := nil;
      Cur.FIsTracked := False;
      Cur.FIsRoot := False;
      Cur.Free;
      Cur := Next;
    end;

    FObjects := nil;
    FObjectCount := 0;
    FAllocationsSinceCollection := 0;

    SetLength(FRoots, 0);
    FRootCount := 0;
    FRootCapacity := 0;
  finally
    FCS.Leave;
  end;
end;

procedure TTopazXGarbageCollector.Track(AObject: TTopazXManagedObject);
label
  Done;
begin
  if not Assigned(AObject) then
    exit;

  if AObject.FCollector <> Self then begin
    AObject.Collector := Self;
    exit;
  end;

  FCS.Enter;
  try
    if AObject.FIsTracked then
      goto Done;

    if AObject.IsLiteral then begin
      AddRoot(AObject);
      goto Done;
    end;

    AObject.FIsTracked := True;
    AObject.FMarkState := gmsCandidateForCollection;
    AObject.FPrevObject := nil;
    AObject.FNextObject := FObjects;
    if Assigned(FObjects) then
      FObjects.FPrevObject := AObject;
    FObjects := AObject;
    Inc(FObjectCount);
    if FAllocationsSinceCollection < High(SizeInt) then
      Inc(FAllocationsSinceCollection);
    if FCollecting then
      DiscoverObject(AObject);

    Done:
  finally
    FCS.Leave;
  end;
end;

procedure TTopazXGarbageCollector.Untrack(AObject: TTopazXManagedObject);
var
  Typ: TTopazObjectKind;
  i, j: SizeInt;
begin
  if not Assigned(AObject) then
    exit;

  FCS.Enter;
  try
    if AObject.IsLiteral then begin
      Typ := AObject.ObjectKind;
      i := Low(FLiterals[Typ]);
      while i <= High(FLiterals[Typ]) do
        if FLiterals[Typ, i] = AObject then begin
          for j := i to High(FLiterals[Typ]) - 1 do
            FLiterals[Typ, j] := FLiterals[Typ, j + 1];
          SetLength(FLiterals[Typ], Length(FLiterals[Typ]) - 1);
        end else
          Inc(i);
    end;

    if AObject.FIsRoot then begin
      for i := 0 to FRootCount - 1 do
        if FRoots[i] = AObject then begin
          Dec(FRootCount);
          FRoots[i] := FRoots[FRootCount];
          FRoots[FRootCount] := nil;
          break;
        end;
      AObject.FIsRoot := False;
    end;

    if (AObject.FGrayIndex >= 0) and
       (AObject.FGrayIndex < FGrayStackCount) and
       (FGrayStack[AObject.FGrayIndex] = AObject) then begin
      i := AObject.FGrayIndex;
      Dec(FGrayStackCount);
      if i < FGrayStackCount then begin
        FGrayStack[i] := FGrayStack[FGrayStackCount];
        FGrayStack[i].FGrayIndex := i;
      end;
      FGrayStack[FGrayStackCount] := nil;
    end;

    if AObject.FIsTracked and not AObject.IsLiteral then begin
      if FSweepCurrent = AObject then
        FSweepCurrent := AObject.FNextObject;
      if Assigned(AObject.FPrevObject) then
        AObject.FPrevObject.FNextObject := AObject.FNextObject
      else if FObjects = AObject then
        FObjects := AObject.FNextObject;

      if Assigned(AObject.FNextObject) then
        AObject.FNextObject.FPrevObject := AObject.FPrevObject;
      Dec(FObjectCount);
    end;

    AObject.FPrevObject := nil;
    AObject.FNextObject := nil;
    AObject.FGrayIndex := -1;
    AObject.FMarkState := gmsCandidateForCollection;
    AObject.FIsTracked := False;
  finally
    FCS.Leave;
  end;
end;

procedure TTopazXGarbageCollector.AddRoot(AObject: TTopazXManagedObject);
label
  Done;
var
  i: SizeInt;
  Detach: Boolean;
begin
  if not Assigned(AObject) then
    exit;

  if not AObject.IsCollectionEnabled and not AObject.IsLiteral then
    exit;

  if AObject.IsLiteral then begin
    if AObject.FCollector <> Self then begin
      AObject.Collector := Self;
      exit;
    end;

    Detach := False;
    FCS.Enter;
    try
      case HasLiteral(AObject) of
        0: AddLiteral(AObject);
        1: Detach := True;
      end;
    finally
      FCS.Leave;
    end;

    if Detach then
      AObject.Collector := nil;

    exit;
  end;

  if AObject.FCollector <> Self then
    AObject.Collector := Self;

  FCS.Enter;
  try
    // FIsRoot is kept in sync with FRoots (cleared on every removal), so the
    // flag replaces a linear scan of all roots on each local variable creation.
    if AObject.FIsRoot then
      goto Done;

    EnsureRootCapacity;
    FRoots[FRootCount] := AObject;
    Inc(FRootCount);
    AObject.FIsRoot := True;

    Done:
  finally
    FCS.Leave;
  end;
end;

procedure TTopazXGarbageCollector.RemoveRoot(AObject: TTopazXManagedObject);
var
  i: SizeInt;
begin
  if not Assigned(AObject) or not AObject.IsManaged or AObject.IsLiteral
    or not AObject.IsCollectionEnabled then exit;

  FCS.Enter;
  try
    for i := FRootCount - 1 downto 0 do
      if FRoots[i] = AObject then begin
        Dec(FRootCount);
        FRoots[i] := FRoots[FRootCount];
        FRoots[FRootCount] := nil;
        break;
      end;
    AObject.FIsRoot := False;
  finally
    FCS.Leave;
  end;
end;

procedure TTopazXGarbageCollector.WriteBarrier(AParent,
  AChild: TTopazXManagedObject);
begin
  if not Assigned(AParent) or not Assigned(AChild) then
    exit;

  FCS.Enter;
  try
    if not FSweeping and
       (AParent.FMarkState = gmsReachableAndScanned) and
       (AChild.FMarkState = gmsCandidateForCollection) then
         DiscoverObject(AChild);
  finally
    FCS.Leave;
  end;
end;

function TTopazXGarbageCollector.ReuseObject: TTopazXManagedObject;
label
  Done;
begin
  Result := nil;

  FCS.Enter;
  try
    if FUnusedObjectsSize < 1 then
      goto Done;

    Dec(FUnusedObjectsSize);
    Result := FUnusedObjects[FUnusedObjectsSize];
    FUnusedObjects[FUnusedObjectsSize] := nil;

    Done:
  finally
    FCS.Leave;
  end;
end;

function TTopazXGarbageCollector.GetLiteral(AValue: TTopazXLiteralExpression
  ): TTopazXManagedObject;
label
  Done;
var
  Typ: TTopazObjectKind;
  Left, Right, S: SizeInt;
  Obj: TTopazXManagedObject;
begin
  Result := nil;

  if not Assigned(AValue) or not Assigned(AValue.ObjectPtr) then
    exit;

  FCS.Enter;
  try
    Obj := TTopazXManagedObject(AValue.ObjectPtr);

    if not Obj.IsCollectionEnabled then
      begin Result := Obj; goto Done; end;

    Typ := Obj.ObjectKind;
    Left := Low(FLiterals[Typ]);
    Right := High(FLiterals[Typ]);

    while Left <= Right do begin
      S := Left + (Right - Left) div 2;
      case FLiterals[Typ, S].Compare(Obj) of
        -1: Left := S + 1;
        0: begin Result := FLiterals[Typ, S]; goto Done; end;
        1: Right := S - 1;
      end;
    end;

    Result := Obj.RawClone();
    Result.IsLiteral := True;

    if Result.Collector <> Self then
      Result.Collector := Self;

    Done:
  finally
    FCS.Leave;
  end;
end;

function TTopazXGarbageCollector.GetLiteral(AObject: TTopazXManagedObject
  ): TTopazXManagedObject;
label
  Done;
var
  Typ: TTopazObjectKind;
  Left, Right, S: SizeInt;
begin
  Result := nil;

  if not Assigned(AObject) or not AObject.IsCollectionEnabled then
    exit(AObject);

  FCS.Enter;
  try
    Typ := AObject.ObjectKind;
    Left := Low(FLiterals[Typ]);
    Right := High(FLiterals[Typ]);

    while Left <= Right do begin
      S := Left + (Right - Left) div 2;
      case FLiterals[Typ, S].Compare(AObject) of
        -1: Left := S + 1;
        0: begin Result := FLiterals[Typ, S]; goto Done; end;
        1: Right := S - 1;
      end;
    end;

    Done:
  finally
    FCS.Leave;
  end;
end;

procedure TTopazXGarbageCollector.AddLiteral(AObject: TTopazXManagedObject);
label
  Done;
var
  typ: TTopazObjectKind;
  l, r, s, i: SizeInt;
begin
  if not AObject.IsLiteral then
    exit;

  FCS.Enter;
  try
    typ := AObject.ObjectKind;

    for i := Low(FLiterals[typ]) to High(FLiterals[typ]) do
      if FLiterals[typ, i] = AObject then
        goto Done;

    l := Low(FLiterals[typ]);
    r := High(FLiterals[typ]);
    s := r + 1;

    while l <= r do begin
      s := (l + r) shr 1;
      case FLiterals[typ, s].Compare(AObject) of
        -1: l := s + 1;
        1: r := s - 1;
        else goto Done;
      end;
    end;
    s := l;

    SetLength(FLiterals[typ], Length(FLiterals[typ]) + 1);
    for i := High(FLiterals[typ]) downto s + 1 do
      FLiterals[typ, i] := FLiterals[typ, i - 1];
    FLiterals[typ, s] := AObject;
    AObject.FIsTracked := True;
    AObject.FMarkState := gmsCandidateForCollection;

    Done:
  finally
    FCS.Leave;
  end;
end;

function TTopazXGarbageCollector.HasLiteral(AObject: TTopazXManagedObject
  ): TValueSign;
label
  Done;
var
  typ: TTopazObjectKind;
  l, r, s: SizeInt;
begin
  Result := 0;

  if not Assigned(AObject) then
    exit;

  FCS.Enter;
  try
    typ := AObject.ObjectKind;
    l := Low(FLiterals[typ]);
    r := High(FLiterals[typ]);

    while l <= r do begin
      s := (l + r) div 2;

      if FLiterals[typ, s] = AObject then
        begin Result := -1; goto Done; end;

      case FLiterals[typ, s].Compare(AObject) of
        -1: l := s + 1;
        0: begin Result := 1; goto Done; end;
        1: r := s - 1;
      end;
    end;

    Done:
  finally
    FCS.Leave;
  end;
end;

function TTopazXGarbageCollector.RetrieveLiteral(AObject: TTopazXManagedObject;
  AFree: Boolean): TTopazXManagedObject;
begin
  if not Assigned(AObject) then
    exit(nil);

  FCS.Enter;
  try
    Result := GetLiteral(AObject);

    if not Assigned(Result) then begin
      Result := AObject;
      Result.Collector := Self;
    end else if AObject <> Result then begin
      if AFree then
        AObject.Free;
    end;
  finally
    FCS.Leave;
  end;
end;

procedure TTopazXGarbageCollector.ClearLiterals;
var
  k: TTopazObjectKind;
  Obj: TTopazXManagedObject;
begin
  FCS.Enter;
  try
    for k := Low(FLiterals) to High(FLiterals) do begin
      while Length(FLiterals[k]) > 0 do begin
        Obj := FLiterals[k, 0];
        if Assigned(Obj) then begin
          Untrack(Obj);
          Obj.FCollector := nil;
          Obj.FPrevObject := nil;
          Obj.FNextObject := nil;
          Obj.FGrayIndex := -1;
          Obj.FIsTracked := False;
          Obj.FIsRoot := False;
          Obj.Free;
        end else begin
          SetLength(FLiterals[k], Length(FLiterals[k]) - 1);
        end;
      end;
    end;
  finally
    FCS.Leave;
  end;
end;

end.
