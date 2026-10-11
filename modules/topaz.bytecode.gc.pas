{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Garbage Collector
}

unit Topaz.ByteCode.GC;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}
{$optimization orderfields on}
{$align 1}

interface

uses
  Classes, SysUtils, Math, syncobjs, Topaz.SourceUtils, Topaz.FastContainers,
  Topaz.Parser.Expressions;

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

  { TTopazXManagedObject }

  TTopazXManagedObject = class(TTopazCloneableInterfacedObject)
  protected
    function GetCollector: TTopazXGarbageCollector; virtual;
    function GetIsLiteral: ByteBool; virtual;
    function GetIsYoung: ByteBool; virtual;
    procedure SetCollector(AValue: TTopazXGarbageCollector); virtual;
    procedure SetIsLiteral(AValue: ByteBool); virtual;
    procedure SetIsYoung(AValue: ByteBool); virtual;
  protected
    FNextObject: TTopazXManagedObject;
    FCollector: TTopazXGarbageCollector;
    FMarkState: TTopazXGarbageObjectMarkState;
    FChildren: TTopazXManagedObjectArray;
    FChildrenCount: SizeInt;
    FChildrenCapacity: SizeInt;
    FGCMeta: Byte;
  public
    constructor Create; virtual;
    destructor Destroy; override;

    function IsManaged: Boolean; inline;
    function IsCollectable: Boolean; inline;
    function IsCollectionEnabled: Boolean; virtual;
    function IsRecyclable: Boolean; virtual;

    procedure AddChild(AChild: TTopazXManagedObject);
    procedure AppendChild(AChild: TTopazXManagedObject);
    procedure RemoveChild(AChild: TTopazXManagedObject);
    procedure PopChild;
    procedure ClearChildren;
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
    FObjects: TTopazXManagedObject;
    FRoot: TTopazXManagedObject;
    FRootCount, FRootCapacity: SizeInt;
    FRoots: array of TTopazXManagedObject;
    FGrayStack: array of TTopazXManagedObject;
    FGrayStackCount: SizeInt;
    FAutoStep: SizeInt;
    FUnusedObjects: array of TTopazXManagedObject; // for TTopazXObject only!
    FUnusedObjectsSize: SizeInt;

    function IsObjectSmaller(const A, B: TTopazXManagedObject; const AParams: array of Pointer): Boolean;

    procedure PushGray(AObject: TTopazXManagedObject);
    function PopGray: TTopazXManagedObject;

    procedure DiscoverObject(AObject: TTopazXManagedObject);
    procedure ScanObject(AObject: TTopazXManagedObject);

    procedure Sweep;
    procedure EnsureRootCapacity;

    procedure ClearUnusedObjects;
    function AddUnusedObject(const AObject: TTopazXManagedObject): Boolean;
  public
    constructor Create;
    destructor Destroy; override;

    procedure StartIncrementalCollection;
    procedure Step;
    procedure Collect;
    procedure AutoCollect;
    procedure Clear;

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
  end;

const
  MAX_UNUSED_OBJECTS = 2 << 20;

implementation

{ TTopazXManagedObject }

function TTopazXManagedObject.GetCollector: TTopazXGarbageCollector;
begin
  Result := FCollector;
end;

function TTopazXManagedObject.GetIsLiteral: ByteBool;
begin
  Result := FGCMeta and 1 <> 0;
end;

function TTopazXManagedObject.GetIsYoung: ByteBool;
begin
  Result := FGCMeta and 2 <> 0;
end;

procedure TTopazXManagedObject.SetCollector(AValue: TTopazXGarbageCollector);
begin
  if (FCollector = AValue) or not IsCollectionEnabled then
    exit;

  if Assigned(FCollector) then
    FCollector.Untrack(Self);

  FCollector := AValue;

  if Assigned(FCollector) then
    FCollector.Track(Self);
end;

procedure TTopazXManagedObject.SetIsLiteral(AValue: ByteBool);
begin
  FGCMeta := (FGCMeta and not 1) or Ord(AValue);
end;

procedure TTopazXManagedObject.SetIsYoung(AValue: ByteBool);
begin
  FGCMeta := (FGCMeta and not 2) or Ord(AValue);
end;

constructor TTopazXManagedObject.Create;
begin
  inherited Create;

  FNextObject := nil;
  FMarkState := gmsCandidateForCollection;
  FCollector := nil;
  FGCMeta := %00000000;
  SetLength(FChildren, 0);
  FChildrenCapacity := 0;
  FChildrenCount := 0;
end;

destructor TTopazXManagedObject.Destroy;
begin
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

function TTopazXManagedObject.IsRecyclable: Boolean;
begin
  Result := False;
end;

procedure TTopazXManagedObject.AddChild(AChild: TTopazXManagedObject);
begin
  if not AChild.IsCollectionEnabled then
    exit;

  if AChild.Collector <> FCollector then
    AChild.Collector := FCollector;

  if FChildrenCount >= FChildrenCapacity then begin
    if FChildrenCapacity = 0 then
      FChildrenCapacity := 4
    else
      FChildrenCapacity := FChildrenCapacity * 2;
    SetLength(FChildren, FChildrenCapacity);
  end;

  FChildren[FChildrenCount] := AChild;
  Inc(FChildrenCount);

  if Assigned(FCollector) then
    FCollector.WriteBarrier(Self, AChild);
end;

procedure TTopazXManagedObject.AppendChild(AChild: TTopazXManagedObject);
begin
  if not AChild.IsCollectionEnabled then
    exit;

  if AChild.Collector <> FCollector then
    AChild.Collector := FCollector;

  if Assigned(FCollector) then
    FCollector.FCS.Enter;
  try
    if FChildrenCount >= FChildrenCapacity then begin
      if FChildrenCapacity = 0 then
        FChildrenCapacity := 4
      else
        FChildrenCapacity := FChildrenCapacity * 2;
      SetLength(FChildren, FChildrenCapacity);
    end;

    FChildren[FChildrenCount] := AChild;
    Inc(FChildrenCount);
  finally
    if FCollector <> nil then
      FCollector.FCS.Leave;
  end;

  if Assigned(FCollector) then
    FCollector.WriteBarrier(Self, AChild);
end;

procedure TTopazXManagedObject.RemoveChild(AChild: TTopazXManagedObject);
var
  i: SizeInt;
begin
  if FCollector <> nil then
    FCollector.FCS.Enter;
  try
    for i := 0 to FChildrenCount - 1 do begin
      if FChildren[i] = AChild then begin
        if i < FChildrenCount - 1 then
          FChildren[i] := FChildren[FChildrenCount - 1];
        Dec(FChildrenCount);
        exit;
      end;
    end;
  finally
    if FCollector <> nil then
      FCollector.FCS.Leave;
  end;
end;

procedure TTopazXManagedObject.PopChild;
begin
  if FCollector <> nil then
    FCollector.FCS.Enter;
  try
    if FChildrenCount > 0 then
      Dec(FChildrenCount);
  finally
    if FCollector <> nil then
      FCollector.FCS.Leave;
  end;
end;

procedure TTopazXManagedObject.ClearChildren;
begin
  if FCollector <> nil then
    FCollector.FCS.Enter;
  try
    SetLength(FChildren, 0);
    FChildrenCapacity := 0;
    FChildrenCount := 0;
  finally
    if FCollector <> nil then
      FCollector.FCS.Leave;
  end;
end;

function TTopazXManagedObject.GetChild(AID: SizeInt): TTopazXManagedObject;
begin
  Result := nil;

  if Assigned(FCollector) then
    FCollector.FCS.Enter;
  try
    if (AID < 0) or (AID >= FChildrenCount) then
      exit;

    Result := FChildren[AID];
  finally
    if Assigned(FCollector) then
      FCollector.FCS.Leave;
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
  ClearChildren;

  FNextObject := nil;
  FMarkState := gmsCandidateForCollection;
  FCollector := nil;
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
    if FGrayStackCount >= Length(FGrayStack) then
      SetLength(FGrayStack, Max(4, Length(FGrayStack) * 2));

    FGrayStack[FGrayStackCount] := AObject;
    Inc(FGrayStackCount);
  finally
    FCS.Leave;
  end;
end;

function TTopazXGarbageCollector.PopGray: TTopazXManagedObject;
begin
  FCS.Enter;
  try
    if FGrayStackCount = 0 then
      exit(nil);

    Dec(FGrayStackCount);
    Result := FGrayStack[FGrayStackCount];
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
end;

procedure TTopazXGarbageCollector.ScanObject(AObject: TTopazXManagedObject);
var
  i: SizeInt;
begin
  for i := 0 to AObject.FChildrenCount - 1 do
    DiscoverObject(AObject.FChildren[i]);

  AObject.FMarkState := gmsReachableAndScanned;
  AObject.IsYoung := False;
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
    FRootCapacity := Max(64, FRootCapacity * 2);
    SetLength(FRoots, FRootCapacity);
  end;
end;

procedure TTopazXGarbageCollector.ClearUnusedObjects;
var
  i: SizeInt;
begin
  FCS.Enter;
  try
    for i := Low(FUnusedObjects) to FUnusedObjectsSize - 1 do
      if Assigned(FUnusedObjects[i]) then
        FUnusedObjects[i].Free;

    FUnusedObjectsSize := 0;
  finally
    FCS.Leave;
  end;
end;

function TTopazXGarbageCollector.AddUnusedObject(
  const AObject: TTopazXManagedObject): Boolean;
begin
  Result := False;

  FCS.Enter;
  try
    if Length(FUnusedObjects) >= MAX_UNUSED_OBJECTS then
      exit;

    if FUnusedObjectsSize >= Length(FUnusedObjects) then
      SetLength(FUnusedObjects, Length(FUnusedObjects) << 1);

    AObject.Kill;
    FUnusedObjects[FUnusedObjectsSize] := AObject;
    Inc(FUnusedObjectsSize);
    Result := True;
  finally
    FCS.Leave;
  end;
end;

constructor TTopazXGarbageCollector.Create;
begin
  inherited Create;

  FCollecting := False;
  FAutoStep := 1;

  FRootCapacity := 64;
  FRootCount := 0;
  SetLength(FRoots, FRootCapacity);

  FObjects := nil;
  SetLength(FGrayStack, 256);
  FGrayStackCount := 0;

  FUnusedObjectsSize := 0;
  SetLength(FUnusedObjects, 2 << 10);

  ClearLiterals;
end;

destructor TTopazXGarbageCollector.Destroy;
begin
  ClearLiterals;
  ClearUnusedObjects;
  FUnusedObjectsSize := -1;
  Collect;
  Clear;

  inherited Destroy;
end;

procedure TTopazXGarbageCollector.StartIncrementalCollection;
var
  i: SizeInt;
  k: TTopazObjectKind;
  Cur: TTopazXManagedObject;
begin
  FGrayStackCount := 0;

  Cur := FObjects;

  while Assigned(Cur) do begin
    Cur.FMarkState := gmsCandidateForCollection;
    Cur := Cur.FNextObject;
  end;

  for i := 0 to FRootCount - 1 do
    DiscoverObject(FRoots[i]);

  for k := Low(FLiterals) to High(FLiterals) do
    for i := Low(FLiterals[k]) to High(FLiterals[k]) do
      DiscoverObject(FLiterals[k, i]);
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
  if FCollecting then
    exit;

  FCS.Enter;
  try
    FCollecting := True;
    StartIncrementalCollection;

    while FGrayStackCount > 0 do
      Step;

    Sweep;
  finally
    FCollecting := False;
    FCS.Leave;
  end;
end;

procedure TTopazXGarbageCollector.AutoCollect;
begin
  FAutoStep := (FAutoStep + 1) mod 10000;

  if FAutoStep = 0 then
    Collect
  else if FAutoStep mod 1000 = 0 then
    Step;
end;

procedure TTopazXGarbageCollector.Clear;
var
  Cur, Next: TTopazXManagedObject;
begin
  FCS.Enter;
  try
    Cur := FObjects;
    while Assigned(Cur) do begin
      Next := Cur.FNextObject;
      Cur.Free;
      Cur := Next;
    end;

    FObjects := nil;
    FGrayStackCount := 0;

    SetLength(FRoots, 0);
    FRootCount := 0;
    FRootCapacity := 0;
  finally
    FCS.Leave;
  end;
end;

procedure TTopazXGarbageCollector.Track(AObject: TTopazXManagedObject);
begin
  if not Assigned(AObject) then
    exit;

  if AObject.IsLiteral then begin
    AddRoot(AObject);
    exit;
  end;

  FCS.Enter;
  try
    AObject.FNextObject := FObjects;
    FObjects := AObject;
    DiscoverObject(AObject);
  finally
    FCS.Leave;
  end;
end;

procedure TTopazXGarbageCollector.Untrack(AObject: TTopazXManagedObject);
var
  Cur, Prev: TTopazXManagedObject;
begin
  if not Assigned(AObject) then
    exit;

  FCS.Enter;
  try
    Cur := FObjects;
    Prev := nil;

    while Assigned(Cur) do begin
      if Cur = AObject then begin
        if not Assigned(Prev) then
          FObjects := Cur.FNextObject
        else
          Prev.FNextObject := Cur.FNextObject;

        Cur.FNextObject := nil;
        break;
      end;

      Prev := Cur;
      Cur := Cur.FNextObject;
    end;
  finally
    FCS.Leave;
  end;
end;

procedure TTopazXGarbageCollector.AddRoot(AObject: TTopazXManagedObject);
var
  i: SizeInt;
begin
  if not Assigned(AObject) then
    exit;

  if not AObject.IsCollectionEnabled and not AObject.IsLiteral then
    exit;

  if AObject.IsLiteral then begin
    FCS.Enter;
    try
      case HasLiteral(AObject) of
        0: AddLiteral(AObject);
        1: AObject.FCollector := nil;
      end;
    finally
      FCS.Leave;
    end;

    exit;
  end;

  if AObject.FCollector <> Self then
    AObject.Collector := Self;

  FCS.Enter;
  try
    for i := 0 to FRootCount - 1 do
      if FRoots[i] = AObject then
        exit;

    EnsureRootCapacity;
    FRoots[FRootCount] := AObject;
    Inc(FRootCount);
  finally
    FCS.Leave;
  end;
end;

procedure TTopazXGarbageCollector.RemoveRoot(AObject: TTopazXManagedObject);
var
  i, j: SizeInt;
begin
  if not Assigned(AObject) or not AObject.IsManaged or AObject.IsLiteral
    or not AObject.IsCollectionEnabled then exit;

  FCS.Enter;
  try
    for i := 0 to FRootCount - 1 do
      if FRoots[i] = AObject then begin
        for j := i to FRootCount - 2 do
          FRoots[j] := FRoots[j + 1];

        Dec(FRootCount);
        break;
      end;
  finally
    FCS.Leave;
  end;
end;

procedure TTopazXGarbageCollector.WriteBarrier(AParent,
  AChild: TTopazXManagedObject);
begin
  if not Assigned(AParent) or not Assigned(AChild) then
    exit;

  if (AParent.FMarkState = gmsReachableAndScanned) and
     (AChild.FMarkState = gmsCandidateForCollection) then
       DiscoverObject(AChild);
end;

function TTopazXGarbageCollector.ReuseObject: TTopazXManagedObject;
begin
  Result := nil;

  if FUnusedObjectsSize < 1 then
    exit;

  FCS.Enter;
  try
    Dec(FUnusedObjectsSize);
    Result := FUnusedObjects[FUnusedObjectsSize];
  finally
    FCS.Leave;
  end;
end;

function TTopazXGarbageCollector.GetLiteral(AValue: TTopazXLiteralExpression
  ): TTopazXManagedObject;
var
  Typ: TTopazObjectKind;
  Left, Right, S: SizeInt;
  Obj: TTopazXManagedObject;
begin
  Result := nil;

  if not Assigned(AValue) or not Assigned(AValue.ObjectPtr) then
    exit;

  Obj := TTopazXManagedObject(AValue.ObjectPtr);

  if not Obj.IsCollectionEnabled then
    exit(Obj);

  Typ := Obj.ObjectKind;
  Left := Low(FLiterals[Typ]);
  Right := High(FLiterals[Typ]);

  while Left <= Right do begin
    S := Left + (Right - Left) div 2;
    case FLiterals[Typ, S].Compare(Obj) of
      -1: Left := S + 1;
      0: exit(FLiterals[Typ, S]);
      1: Right := S - 1;
    end;
  end;

  Result := Obj.RawClone();
  Result.IsLiteral := True;

  if Result.Collector <> Self then
    Result.Collector := Self
  else
    AddLiteral(Result);
end;

function TTopazXGarbageCollector.GetLiteral(AObject: TTopazXManagedObject
  ): TTopazXManagedObject;
var
  Typ: TTopazObjectKind;
  Left, Right, S: SizeInt;
begin
  Result := nil;

  if not Assigned(AObject) or not AObject.IsCollectionEnabled then
    exit(AObject);

  Typ := AObject.ObjectKind;
  Left := Low(FLiterals[Typ]);
  Right := High(FLiterals[Typ]);

  while Left <= Right do begin
    S := Left + (Right - Left) div 2;
    case FLiterals[Typ, S].Compare(AObject) of
      -1: Left := S + 1;
      0: exit(FLiterals[Typ, S]);
      1: Right := S - 1;
    end;
  end;
end;

procedure TTopazXGarbageCollector.AddLiteral(AObject: TTopazXManagedObject);
var
  typ: TTopazObjectKind;
  l, r, s, i: SizeInt;
begin
  if not AObject.IsLiteral then
    exit;

  FCS.Enter;
  try
    typ := AObject.ObjectKind;

    l := Low(FLiterals[typ]);
    r := High(FLiterals[typ]);
    s := r + 1;

    while l <= r do begin
      s := (l + r) shr 1;
      case FLiterals[typ, s].Compare(AObject) of
        -1: l := s + 1;
        1: r := s - 1;
        else exit;
      end;
    end;
    s := l;

    SetLength(FLiterals[typ], Length(FLiterals[typ]) + 1);
    for i := High(FLiterals[typ]) downto s + 1 do
      FLiterals[typ, i] := FLiterals[typ, i - 1];
    FLiterals[typ, s] := AObject;
  finally
    FCS.Leave;
  end;
end;

function TTopazXGarbageCollector.HasLiteral(AObject: TTopazXManagedObject
  ): TValueSign;
var
  typ: TTopazObjectKind;
  l, r, s: SizeInt;
begin
  Result := 0;

  if not Assigned(AObject) then
    exit;

  typ := AObject.ObjectKind;
  l := Low(FLiterals[typ]);
  r := High(FLiterals[typ]);

  while l <= r do begin
    s := (l + r) div 2;

    if FLiterals[typ, s] = AObject then
      exit(-1);

    case FLiterals[typ, s].Compare(AObject) of
      -1: l := s + 1;
      0: exit(1);
      1: r := s - 1;
    end;
  end;
end;

function TTopazXGarbageCollector.RetrieveLiteral(AObject: TTopazXManagedObject;
  AFree: Boolean): TTopazXManagedObject;
begin
  Result := GetLiteral(AObject);

  if not Assigned(Result) then begin
    Result := AObject;
    Result.Collector := Self;
  end else if Assigned(AObject) and (AObject <> Result) then
    AObject.Free;
end;

procedure TTopazXGarbageCollector.ClearLiterals;
var
  k: TTopazObjectKind;
  i: SizeInt;
begin
  FCS.Enter;
  try
    for k := Low(FLiterals) to High(FLiterals) do begin
      for i := Low(FLiterals[k]) to High(FLiterals[k]) do
        if Assigned(FLiterals[k, i]) then begin
          FLiterals[k, i].FCollector := nil;
          FLiterals[k, i].Free;
        end;

      SetLength(FLiterals[k], 0);
    end;
  finally
    FCS.Leave;
  end;
end;

end.

