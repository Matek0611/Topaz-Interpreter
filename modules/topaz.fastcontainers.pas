{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Core Map And List Implementations
}

unit Topaz.FastContainers;

{$codepage utf8}
{$mode objfpc}
{$goto on}{$H+}{$Q-}{$R-}
{$modeswitch advancedrecords}
{$modeswitch nestedprocvars}
{$modeswitch typehelpers}
{$inline on}

interface

uses
  Classes, SysUtils, Math, syncobjs;

type

  { ITopazClonable }

  generic ITopazClonable<T> = interface
    function Clone: T;
  end;

  { TTopazCloneableInterfacedObject }

  TTopazCloneableInterfacedObject = class(TInterfacedObject)
  public
    function CloneObject: Pointer; virtual;
  end;

  { TTopazLightLock }

  TTopazLightLock = record
  private
    FOwner: TThreadID;
    FDepth: LongInt;
    FState: LongInt;
  public
    procedure Init;
    procedure Enter;
    procedure Leave;
  end;

  { TTopazThreadsafeContainer }

  TTopazThreadsafeContainer = class
  protected
    FCS: TTopazLightLock;
  public
    constructor Create;
    destructor Destroy; override;
  end;

  { TTopazPairElement }

  generic TTopazPairElement<K, V> = packed record
  public
    Key: K;
    Value: V;
  public
    constructor Create(AKey: K; AValue: V);

    class operator =(a, b: TTopazPairElement): Boolean;
    class operator <(a, b: TTopazPairElement): Boolean;
    class operator >(a, b: TTopazPairElement): Boolean;
  end;

  TTopazMapColor = (tmcRed, tmcBlack);

  { TTopazMapNode }

  generic TTopazMapNode<K, V> = packed class
  public type
    TTopazMapNodePair = specialize TTopazPairElement<K, V>;
  private
    FColor: TTopazMapColor;
    FLeft: TTopazMapNode;
    FPair: TTopazMapNodePair;
    FParent: TTopazMapNode;
    FRight: TTopazMapNode;
  public
    constructor Create(const AElement: TTopazMapNodePair; const ALeft, ARight,
      AParent: TTopazMapNode; AColor: TTopazMapColor);

    property Color: TTopazMapColor read FColor;
    property Left: TTopazMapNode read FLeft;
    property Right: TTopazMapNode read FRight;
    property Parent: TTopazMapNode read FParent;
    property Pair: TTopazMapNodePair read FPair;
  end;

  { TTopazMap } // Red-Black Tree

  generic TTopazMap<K, V> = packed class(TTopazThreadsafeContainer)
  public type
    TTopazMapNodeFor = specialize TTopazMapNode<K, V>;
    TTopazMapNodePairFor = TTopazMapNodeFor.TTopazMapNodePair;
    TTopazMapNodeFreeProc = procedure (var AValue: V) of object;
    TTopazMapNodeForeachProc = procedure (const ANode: TTopazMapNodeFor) of object;
    TTopazMapNodeCompare = function (const A, B: K): TValueSign of object;
    TTopazMapNodeClone = procedure (const ANode: TTopazMapNodeFor; out AValue: V) of object;
  private
    FRoot: TTopazMapNodeFor;
    FFirst: TTopazMapNodeFor;
    FLast: TTopazMapNodeFor;
    FOnNodeFree: TTopazMapNodeFreeProc;
    FSize: SizeInt;

    function GetElement(const AKey: K): V;
    procedure SetElement(const AKey: K; AValue: V);

    procedure FreeNode(var ANode: TTopazMapNodeFor);
    procedure ClearElements(var ANode: TTopazMapNodeFor);

    function FindMin(const ANode: TTopazMapNodeFor): TTopazMapNodeFor;
    function FindMax(const ANode: TTopazMapNodeFor): TTopazMapNodeFor;
    procedure RotateLeft(var ANode: TTopazMapNodeFor);
    procedure RotateRight(var ANode: TTopazMapNodeFor);
    procedure RecursiveInsert(const ANode: TTopazMapNodeFor);
    procedure RecursiveForeach(const ANode: TTopazMapNodeFor;
      const AProc: TTopazMapNodeForeachProc; const AFromTop: Boolean = true);
    procedure RecursiveRemoveRepeating(const ANode: TTopazMapNodeFor);
    procedure RecursiveClone(const ANode: TTopazMapNodeFor; const AProc: TTopazMapNodeClone);
  protected
    function Compare(const A, B: K): TValueSign; virtual;
    function DefaultFindValue: V; virtual;
    function DefaultInsertValue: V; virtual;
  public
    constructor Create(const ANodeFreeProc: TTopazMapNodeFreeProc = nil); virtual;
    destructor Destroy; override;

    function Insert(const AKey: K; const AValue: V): TTopazMapNodeFor; overload;
    function Insert(const APair: TTopazMapNodePairFor): TTopazMapNodeFor; overload;
    procedure Remove(const AKey: K);
    function Find(const AKey: K): V;
    function FindNode(const AKey: K; AComparator: TTopazMapNodeCompare = nil): TTopazMapNodeFor;
    function FindOnly(const AKey: K; out AValue: V): Boolean; overload;
    function FindOnly(const AKey: K): Boolean; inline; overload;
    function Empty: Boolean; inline;
    procedure Clear; virtual;
    procedure Assign(const AMap: TTopazMap);
    function Clone(const ACloneProc: TTopazMapNodeClone): TTopazMap;
    procedure CloneFrom(const AMap: TTopazMap; const ACloneProc: TTopazMapNodeClone);
    procedure RemoveRepeatingElements(const AMap: TTopazMap; const AFree: Boolean);
    procedure Foreach(const AProc: TTopazMapNodeForeachProc; const AFromTop: Boolean = true);

    property OnNodeFree: TTopazMapNodeFreeProc read FOnNodeFree write FOnNodeFree;
    property OnElementFree: TTopazMapNodeFreeProc read FOnNodeFree write FOnNodeFree;
    property Element[const AKey: K]: V read GetElement write SetElement; default;
    property First: TTopazMapNodeFor read FFirst;
    property Last: TTopazMapNodeFor read FLast;
    property Root: TTopazMapNodeFor read FRoot;
    property Size: SizeInt read FSize;
    property Count: SizeInt read FSize;
  end;

  { TTopazClassMap }

  generic TTopazClassMap<K; V: class> = packed class(specialize TTopazMap<K, V>)
  protected
    procedure FreeObject(var AValue: V);

    property OnNodeFree;
  public
    constructor Create; reintroduce;
  end;

  { TTopazHashMapAbstractFunction }

  generic TTopazHashMapAbstractFunction<T> = packed class
  public
    class function Hash(AValue: T): UInt32; virtual; abstract;
  end;

  { TTopazHashMapUInt32Function }

  TTopazHashMapUInt32Function = packed class(specialize TTopazHashMapAbstractFunction<UInt32>)
  public
    class function Hash(AValue: UInt32): UInt32; override;
  end;

  { TTopazHashMapUInt64Function }

  TTopazHashMapUInt64Function = packed class(specialize TTopazHashMapAbstractFunction<UInt64>)
  public
    class function Hash(AValue: UInt64): UInt32; override;
  end;

  { TTopazHashMapDoubleFunction }

  TTopazHashMapDoubleFunction = packed class(specialize TTopazHashMapAbstractFunction<Double>)
  public
    class function Hash(AValue: Double): UInt32; override;
  end;

  { TTopazHashMapStringFunction }

  TTopazHashMapStringFunction = packed class(specialize TTopazHashMapAbstractFunction<UnicodeString>)
  public
    class function Hash(AValue: UnicodeString): UInt32; override;
  end;

  { TTopazHashMapPointerFunction }

  TTopazHashMapPointerFunction = packed class(specialize TTopazHashMapAbstractFunction<Pointer>)
  public
    class function Hash(AValue: Pointer): UInt32; override;
  end;

  { TTopazHashMap }

  generic TTopazHashMap<K, V, F> = packed class(TTopazThreadsafeContainer)
  public const
    GROW_AMOUNT = 2;
    BUCKET_COUNT = 32;
  public type
    PTopazHashMapNode = ^TTopazHashMapNode;
    TTopazHashMapNode = packed record
      Key: K;
      Value: V;
      HashCode: UInt32;
      Bucket: UInt32;
      Next: PTopazHashMapNode;
    end;
    PPTopazHashMapNode = array of PTopazHashMapNode;

    { TTopazHashMapIterator }

    TTopazHashMapIterator = bitpacked record
    private
      FMap: TTopazHashMap;
      FNode: PTopazHashMapNode;
    public
      constructor Create(AMap: TTopazHashMap; ANode: PTopazHashMapNode);
      constructor Create(AIterator: TTopazHashMapIterator);

      function Inc: TTopazHashMapIterator;
      procedure Next;
      function IsLast: Boolean; inline;
      function IsPresent: Boolean; inline;
      class operator =(A, B: TTopazHashMapIterator): Boolean;

      property Map: TTopazHashMap read FMap;
      property Node: PTopazHashMapNode read FNode;
    end;

    TTopazHashMapElementFreeProc = procedure(var AElement: V) of object;
    TTopazHashMapElementCloneProc = procedure (const AElement: V; out AValue: V) of object;
    TTopazHashMapForeachObjProc = procedure(var AElement: PTopazHashMapNode) of object;
    TTopazHashMapForeachProc = procedure(var AElement: PTopazHashMapNode);
    TTopazHashMapForeachNestedProc = procedure(const AElement: PTopazHashMapNode) is nested;
  private
    FFreeProc: TTopazHashMapElementFreeProc;
    FBuckets: PPTopazHashMapNode;
    FBucketsCount: UInt32;
    FSize: UInt32;

    function GetElement(const AKey: K): V;
    procedure SetElement(const AKey: K; AValue: V);
  protected
    function DefaultFindValue: V; virtual;
    function DefaultInsertValue: V; virtual;

    procedure InternalResize(ANewSize: UInt32);
    function InternalCreateNode(AID: UInt32; ANext: PTopazHashMapNode): PTopazHashMapNode;
    function InternalFindNode(const AKey: K): TTopazHashMapIterator; overload;
    function InternalFindNode(const AKey: K; out AID, AHashCode: UInt32): PTopazHashMapNode; overload;
    procedure InternalFreeNode(ANode: PTopazHashMapNode; const AFree: Boolean = True);
    function InternalRemoveNode(const AKey: K; const AFree: Boolean = True): Boolean; overload;
    function InternalRemoveNode(AIterator: TTopazHashMapIterator): Boolean; overload;
    function InternalRemoveNode(ANode: PTopazHashMapNode): Boolean; overload;
  public
    constructor Create(const AFreeProc: TTopazHashMapElementFreeProc = nil);
    destructor Destroy; override;

    function First: TTopazHashMapIterator;
    function Last: TTopazHashMapIterator;
    procedure Clear;
    function Empty: Boolean;
    function Insert(const AKey: K; const AValue: V): Boolean;
    procedure Add(const AKey: K; const AValue: V);
    procedure Remove(const AKey: K);
    procedure Eject(const AKey: K);
    function Find(const AKey: K): V;
    function FindOnly(const AKey: K; out AValue: V): Boolean; overload;
    function FindOnly(const AKey: K): Boolean; inline; overload;
    function Mutable(const AKey: K): PTopazHashMapNode; inline;
    procedure Assign(const AMap: TTopazHashMap);
    function Clone(const ACloneProc: TTopazHashMapElementCloneProc): TTopazHashMap;
    procedure CloneFrom(const AMap: TTopazHashMap; const ACloneProc: TTopazHashMapElementCloneProc);
    procedure Foreach(AProc: TTopazHashMapForeachProc); overload;
    procedure Foreach(AProc: TTopazHashMapForeachObjProc); overload;
    procedure Foreach(AProc: TTopazHashMapForeachNestedProc); overload;

    property OnElementFree: TTopazHashMapElementFreeProc read FFreeProc write FFreeProc;
    property Element[const AKey: K]: V read GetElement write SetElement; default;
    property Size: UInt32 read FSize;
    property Count: UInt32 read FSize;
  end;

  { TTopazClassHashMap }

  generic TTopazClassHashMap<K; V: class; F> = class(specialize TTopazHashMap<K, V, F>)
  protected
    procedure ElementFree(var AElement: V);
  public
    constructor Create;
  end;

  { TTopazList }

  generic TTopazList<T> = packed class(TTopazThreadsafeContainer)
  public type
    TTopazPT = ^T;
    TTopazListFreeElement = procedure (var AElement: T) of object;
    TTopazListOfT = array of T;
    TTopazListCompare = function (const A, B: T): TValueSign of object;
    TTopazListCompareGlobal = function (const A, B: T): TValueSign;
  protected
    FArray: TTopazListOfT;
  private
    FSize: SizeInt;
    FComp: TTopazListCompareGlobal;

    function GetData: Pointer;
    function GetItem(AIndex: SizeInt): T;
    procedure SetItem(AIndex: SizeInt; AValue: T);

    procedure MergeArray(var AArray: TTopazListOfT; l, r, x, y: SizeInt;
      const AComparator: TTopazListCompare);
    procedure SortArray(var AArray: TTopazListOfT; ALeft, ARight: SizeInt;
      const AComparator: TTopazListCompare);
    function GlobalComp(const A, B: T): TValueSign; inline;
  protected
    FOnElementFree: TTopazListFreeElement;
  public
    constructor Create(const AElementFree: TTopazListFreeElement = nil);
    constructor Create(const AArray: TTopazListOfT; const AElementFree: TTopazListFreeElement = nil);
    destructor Destroy; override;

    procedure Add(const AItem: T); virtual;
    procedure Remove(const AItem: T; const AFree: Boolean = true); virtual;
    procedure Replace(const AIndex1, AIndex2: SizeInt);
    function Find(const AItem: T): SizeInt; virtual;
    function QuickFind(const AItem: T; AComparator: TTopazListCompare): SizeInt; virtual; overload;
    function QuickFind(const AItem: T; AComparator: TTopazListCompareGlobal): SizeInt; virtual; overload;
    procedure Sort(AComparator: TTopazListCompare);
    procedure Sort(AComparator: TTopazListCompareGlobal);
    procedure Insert(AIndex: SizeInt; const AItem: T);
    procedure Assign(const AList: TTopazList);
    function Empty: Boolean;
    procedure Clear; virtual;
    function Peek(AIndex: SizeInt): T; inline;
    function Last: T; inline;
    function First: T; inline;
    function Poll: T;
    function Pop: T;
    procedure PopBack; inline;
    function ArrayCopy: TTopazListOfT;
    procedure SetArray(const AArray: TTopazListOfT);
    procedure Append(const AArray: TTopazListOfT); virtual;
    procedure Resize(const ANewSize: SizeInt; const AFill: T);

    property Item[AIndex: SizeInt]: T read GetItem write SetItem; default;
    property Data: Pointer read GetData;
    property Size: SizeInt read FSize;
    property Count: SizeInt read FSize;
    property OnElementFree: TTopazListFreeElement read FOnElementFree write FOnElementFree;
  end;

  TTopazStringList = class(specialize TTopazList<UnicodeString>);
  TTopazIntegerList = class(specialize TTopazList<SizeInt>);

  { TTopazObjectList }

  generic TTopazObjectList<T: class> = packed class(specialize TTopazList<T>)
  protected
    procedure ElementFree(var AElement: T); virtual;
  public
    constructor Create;
    constructor Create(const AArray: TTopazListOfT);
  end;

  { TTopazArrayHelper }

  generic TTopazArrayHelper<T> = bitpacked record
  public type
    THelperArray = array of T;
    TArrayItemCompare = function (A: T; const B: Pointer): TValueRelationship;
  public
    class procedure PushBack(var AArray: THelperArray; const AElement: T); static; inline;
    class procedure PopBack(var AArray: THelperArray); static; inline;
    class function Convert(AArray: array of T; APopCount: SizeInt; APushElements: array of T): THelperArray; static;
    class procedure FinalizeElements(var AArray: THelperArray); static;
    class function FindElement(var AArray: THelperArray; const AElement: T): SizeInt; static;
    class function BinaryFindElement(var AArray: THelperArray; const AElement: Pointer; AComparator: TArrayItemCompare): SizeInt; static;
  end;

  TTopazBooleanArrayHelper = specialize TTopazArrayHelper<Boolean>;

  { TTopazArrayWrapper }

  generic TTopazArrayWrapper<T> = packed record
  public type
    THelperOfT = specialize TTopazArrayHelper<T>;
  public
    FData: THelperOfT.THelperArray;

    function GetElement(AID: SizeInt): T;
    procedure SetElement(AID: SizeInt; AValue: T);
  public
    procedure Reset;
    procedure Add(const AElement: T);
    function Pop: T;
    function Poll: T;
    procedure Modify(APopCount: SizeInt; APushElements: array of T);
    function Size: SizeInt;
    function Empty: Boolean;
    function First: T;
    function Last: T;
    procedure Assign(const AWrapper: TTopazArrayWrapper);

    property Element[AID: SizeInt]: T read GetElement write SetElement; default;
    property Data: THelperOfT.THelperArray read FData;
  end;

  TTopazStringArrayWrapper = specialize TTopazArrayWrapper<UnicodeString>;

  TTopazStringPair = specialize TTopazPairElement<UnicodeString, UnicodeString>;
  TTopazStringPairs = specialize TTopazArrayWrapper<TTopazStringPair>;

  { TTopazAbstractHolder }

  TTopazAbstractHolder = packed class abstract
  end;

  { TTopazAnyHolder }

  generic TTopazAnyHolder<T> = packed class(TTopazAbstractHolder)
  private
    FData: T;
  public
    constructor Create(const AData: T);

    property Data: T read FData;
  end;

  { TTopazObjectHolder }

  generic TTopazObjectHolder<T: class> = packed class(specialize TTopazAnyHolder<T>)
  private
    FFree: Boolean;
  public
    constructor Create(const AData: T; const AFree: Boolean = true);
    destructor Destroy; override;
  end;

  generic TTopazArraySorterCompare<T> = function(const A, B: T; const AParams: array of Pointer): Boolean of object;

  { TTopazArraySorter }

  TTopazArraySorter = class
  private
    class var FMaxBlockSize: SizeInt;
    class var FBlockSize: SizeInt;

    class procedure SetBlockSize(AValue: SizeInt); static;
    class procedure SetMaxBlockSize(AValue: SizeInt); static;
  public
    generic class function IsSmaller<T>(const A, B: T; const AParams: array of Pointer): Boolean; static;

    // Block Sort
    generic class procedure Sort<T>(var AData: array of T;
      const AParams: array of Pointer); static; overload; // T needs IsSmaller(other, extra_params) function
    generic class procedure Sort<T>(var AData: array of T;
      ASmallerCompare: specialize TTopazArraySorterCompare<T>;
      const AParams: array of Pointer); static; overload;

    class property BlockSize: SizeInt read FBlockSize write SetBlockSize;
    class property MaxBlockSize: SizeInt read FMaxBlockSize write SetMaxBlockSize;
  end;

  generic TTopazXIdentifiersMap<T> = class(specialize TTopazHashMap<UInt32, T, TTopazHashMapUInt32Function>);
  generic TTopazXClassIdentifiersMap<T: class> = class(specialize TTopazClassHashMap<UInt32, T, TTopazHashMapUInt32Function>);
  TTopazXAddressMap = class(specialize TTopazXIdentifiersMap<UInt32>);

var
  TopazLookupVersion: UInt32 = 0;
  TopazFrameSerial: LongInt = 0;

implementation

{ TTopazCloneableInterfacedObject }

function TTopazCloneableInterfacedObject.CloneObject: Pointer;
begin
  Result := TTopazCloneableInterfacedObject.Create;
end;

{ TTopazLightLock }

procedure TTopazLightLock.Init;
begin
  FOwner := TThreadID(0);
  FDepth := 0;
  FState := 0;
end;

procedure TTopazLightLock.Enter;
var
  Current: TThreadID;
  Spins: Integer;
begin
  Current := GetCurrentThreadId;
  if (FState <> 0) and (FOwner = Current) then begin
    Inc(FDepth);
    exit;
  end;
  Spins := 0;
  while InterlockedCompareExchange(FState, 1, 0) <> 0 do begin
    Inc(Spins);
    if Spins >= 64 then begin
      ThreadSwitch;
      Spins := 0;
    end;
  end;
  FOwner := Current;
  FDepth := 1;
end;

procedure TTopazLightLock.Leave;
begin
  Dec(FDepth);
  if FDepth = 0 then begin
    FOwner := TThreadID(0);
    InterlockedExchange(FState, 0);
  end;
end;

{ TTopazThreadsafeContainer }

constructor TTopazThreadsafeContainer.Create;
begin
  inherited Create;

  FCS.Init;
end;

destructor TTopazThreadsafeContainer.Destroy;
begin
  inherited Destroy;
end;

{ TTopazPairElement }

constructor TTopazPairElement.Create(AKey: K; AValue: V);
begin
  Key := AKey;
  Value := AValue;
end;

class operator TTopazPairElement.=(a, b: TTopazPairElement): Boolean;
begin
  Result := (a.Key = b.Key) and (a.Value = b.Value);
end;

class operator TTopazPairElement.<(a, b: TTopazPairElement): Boolean;
begin
  Result := a.Key < b.Key;
end;

class operator TTopazPairElement.>(a, b: TTopazPairElement): Boolean;
begin
  Result := a.Key > b.Key;
end;

{ TTopazMapNode }

constructor TTopazMapNode.Create(const AElement: TTopazMapNodePair;
  const ALeft, ARight, AParent: TTopazMapNode; AColor: TTopazMapColor);
begin
  inherited Create;

  FPair := AElement;
  FLeft := ALeft;
  FRight := ARight;
  FParent := AParent;
  FColor := AColor;
end;

{ TTopazMap }

function TTopazMap.GetElement(const AKey: K): V;
begin
  if not FindOnly(AKey, Result) then
    Result := Insert(AKey, DefaultInsertValue).Pair.Value;
end;

procedure TTopazMap.SetElement(const AKey: K; AValue: V);
var
  node: TTopazMapNodeFor;
begin
  node := FindNode(AKey);
  if not Assigned(node) then
    Insert(AKey, AValue)
  else
    node.FPair.Value := AValue;
end;

procedure TTopazMap.FreeNode(var ANode: TTopazMapNodeFor);
begin
  if not Assigned(ANode) then exit;

  if Assigned(FOnNodeFree) then
    FOnNodeFree(ANode.FPair.Value);

  ANode.Free;
  ANode := nil;
end;

procedure TTopazMap.ClearElements(var ANode: TTopazMapNodeFor);
begin
  if Assigned(ANode.FLeft) then
    ClearElements(ANode.FLeft);
  if Assigned(ANode.FRight) then
    ClearElements(ANode.FRight);

  FreeNode(ANode);
end;

function TTopazMap.FindMin(const ANode: TTopazMapNodeFor): TTopazMapNodeFor;
begin
  Result := ANode;

  while Assigned(Result) and Assigned(Result.Left) do
    Result := Result.Left;
end;

function TTopazMap.FindMax(const ANode: TTopazMapNodeFor): TTopazMapNodeFor;
begin
  Result := ANode;

  while Assigned(Result) and Assigned(Result.Right) do
    Result := Result.Right;
end;

procedure TTopazMap.RotateLeft(var ANode: TTopazMapNodeFor);
var
  n: TTopazMapNodeFor;
begin
  if not Assigned(ANode) then exit;

  n := ANode.FRight;
  ANode.FRight := n.FLeft;

  if Assigned(n.FLeft) then
    n.FLeft.FParent := ANode;
  n.FParent := ANode.FParent;

  if ANode = FRoot then
    FRoot := n
  else if ANode = ANode.FParent.FLeft then
    ANode.FParent.FLeft := n
  else ANode.FParent.FRight := n;

  n.FLeft := ANode;
  ANode.FParent := n;
end;

procedure TTopazMap.RotateRight(var ANode: TTopazMapNodeFor);
var
  n: TTopazMapNodeFor;
begin
  if not Assigned(ANode) then exit;

  n := ANode.FLeft;
  ANode.FLeft := n.FRight;

  if Assigned(n.FRight) then
    n.FRight.FParent := ANode;
  n.FParent := ANode.FParent;

  if ANode = FRoot then
    FRoot := n
  else if ANode = ANode.FParent.FRight then
    ANode.FParent.FRight := n
  else ANode.FParent.FLeft := n;

  n.FRight := ANode;
  ANode.FParent := n;
end;

procedure TTopazMap.RecursiveInsert(const ANode: TTopazMapNodeFor);
begin
  if not Assigned(ANode) then exit;

  Insert(ANode.Pair);

  RecursiveInsert(ANode.Left);
  RecursiveInsert(ANode.Right);
end;

procedure TTopazMap.RecursiveForeach(const ANode: TTopazMapNodeFor;
  const AProc: TTopazMapNodeForeachProc; const AFromTop: Boolean);
begin
  if not Assigned(ANode) then exit;

  if AFromTop and Assigned(AProc) then
    AProc(ANode);

  RecursiveForeach(ANode.Left, AProc, AFromTop);
  RecursiveForeach(ANode.Right, AProc, AFromTop);

  if not AFromTop and Assigned(AProc) then
    AProc(ANode);
end;

procedure TTopazMap.RecursiveRemoveRepeating(const ANode: TTopazMapNodeFor);
begin
  if not Assigned(ANode) then exit;

  if FindOnly(ANode.Pair.Key) then
    Remove(ANode.Pair.Key);

  RecursiveRemoveRepeating(ANode.Left);
  RecursiveRemoveRepeating(ANode.Right);
end;

procedure TTopazMap.RecursiveClone(const ANode: TTopazMapNodeFor;
  const AProc: TTopazMapNodeClone);
var
  nv: V;
begin
  if not Assigned(ANode) then exit;

  nv := Default(V);
  AProc(ANode, nv);
  Insert(ANode.Pair.Key, nv);

  RecursiveClone(ANode.Left, AProc);
  RecursiveClone(ANode.Right, AProc);
end;

function TTopazMap.Compare(const A, B: K): TValueSign;
begin
  if A < B then Result := -1
  else if A > B then Result := 1
  else Result := 0;
end;

function TTopazMap.DefaultFindValue: V;
begin
  Result := Default(V);
end;

function TTopazMap.DefaultInsertValue: V;
begin
  Result := Default(V);
end;

constructor TTopazMap.Create(const ANodeFreeProc: TTopazMapNodeFreeProc);
begin
  inherited Create;

  FOnNodeFree := ANodeFreeProc;
  FRoot := nil;
  FFirst := nil;
  FLast := nil;
  FSize := 0;
end;

destructor TTopazMap.Destroy;
begin
  Clear;

  inherited Destroy;
end;

function TTopazMap.Insert(const AKey: K; const AValue: V): TTopazMapNodeFor;
begin
  Result := Insert(TTopazMapNodePairFor.Create(AKey, AValue));
end;

function TTopazMap.Insert(const APair: TTopazMapNodePairFor): TTopazMapNodeFor;
label
  TopazLeave0;
var
  x, y, n, p: TTopazMapNodeFor;
begin
  Result := FindNode(APair.Key);

  FCS.Enter;
  try
    if Assigned(Result) then begin
      Result.FPair.Value := APair.Value;
      goto TopazLeave0;
    end;

    n := TTopazMapNodeFor.Create(APair, nil, nil, nil, tmcRed);
    Result := n;

    if not Assigned(FFirst) or (Compare(APair.Key, FFirst.Pair.Key) < 0) then
      FFirst := n;
    if not Assigned(FLast) or (Compare(FLast.Pair.Key, APair.Key) < 0) then
      FLast := n;

    x := FRoot;
    y := nil;

    while Assigned(x) do begin
      y := x;

      case Compare(APair.Key, x.Pair.Key) of
        -1: x := x.FLeft;
        1: x := x.FRight;
        0: begin // w razie czego
          Result.Free;
          Result := x;
          x.FPair.Value := APair.Value;
          goto TopazLeave0;
        end;
      end;
    end;

    n.FParent := y;
    if not Assigned(y) then
      FRoot := n
    else if Compare(APair.Key, y.Pair.Key) < 0 then
      y.FLeft := n
    else y.FRight := n;

    while (n <> FRoot) and (n.FParent.FColor = tmcRed) do begin
      p := n.FParent.FParent;

      if n.FParent = p.FLeft then begin
        y := p.FRight;

        if Assigned(y) and (y.FColor = tmcRed) then begin
          n.FParent.FColor := tmcBlack;
          y.FColor := tmcBlack;
          p.FColor := tmcRed;
          n := p;
        end else begin
          if n = n.FParent.FRight then begin
            n := n.FParent;
            RotateLeft(n);
          end;

          n.FParent.FColor := tmcBlack;
          p.FColor := tmcRed;
          RotateRight(p);
        end;
      end else begin
        y := p.FLeft;

        if Assigned(y) and (y.FColor = tmcRed) then begin
          n.FParent.FColor := tmcBlack;
          y.FColor := tmcBlack;
          p.FColor := tmcRed;
          n := p;
        end else begin
          if (n = n.FParent.FLeft) then begin
            n := n.FParent;
            RotateRight(n);
          end;

          n.FParent.FColor := tmcBlack;
          p.FColor := tmcRed;
          RotateLeft(p);
        end;
      end;
    end;

    FRoot.FColor := tmcBlack;
    Inc(FSize);
    ;
  TopazLeave0:
  finally
    FCS.Leave;
  end;
end;

procedure TTopazMap.Remove(const AKey: K);
label
  TopazLeave1;
var
  x, y, z, n, p: TTopazMapNodeFor;
  c: TTopazMapColor;
begin
  z := FindNode(AKey);

  FCS.Enter;
  try
    if not Assigned(z) then goto TopazLeave1;

    y := z;
    x := nil;
    p := nil;

    if not Assigned(y.FLeft) then
      x := y.FRight
    else begin
      if not Assigned(y.FRight) then
        x := y.FLeft
      else begin
        y := y.FRight;
        while Assigned(y.FLeft) do begin
          y := y.FLeft;
        end;
        x := y.FRight;
      end;
    end;

    if y <> z then begin
      z.FLeft.FParent := y;
      y.FLeft := z.FLeft;

      if y <> z.FRight then begin
        p := y.FParent;

        if Assigned(x) then
          x.FParent := y.FParent;

        y.FParent.FLeft := x;
        y.FRight := z.FRight;
        z.FRight.FParent := y;
      end else p := y;

      if FRoot = z then
        FRoot := y
      else if (z.FParent.FLeft = z) then
        z.FParent.FLeft := y
      else z.FParent.FRight := y;

      y.FParent := z.FParent;
      c := y.FColor;
      y.FColor := z.FColor;
      z.FColor := c;
      y := z;
    end else begin
      p := y.FParent;

      if Assigned(x) then
        x.FParent := y.FParent;

      if FRoot = z then
        FRoot := x
      else begin
        if z.FParent.FLeft = z then
          z.FParent.FLeft := x
        else z.FParent.FRight := x;
      end;

      if FFirst = z then begin
        if not Assigned(z.FRight) then
          FFirst := z.FParent
        else FFirst := FindMin(x);
      end;

      if FLast = z then begin
        if not Assigned(z.FLeft) then
          FLast := z.FParent
        else FLast := FindMax(x);
      end;
    end;

    if y.FColor = tmcBlack then begin
      while (x <> FRoot) and (not Assigned(x) or (x.FColor = tmcBlack)) do begin
        if x = p.FLeft then begin
          n := p.FRight;

          if n.FColor = tmcRed then begin
            n.FColor := tmcBlack;
            p.FColor := tmcRed;
            RotateLeft(p);
            n := p.FRight;
          end;

          if (not Assigned(n.FLeft) or (n.FLeft.FColor = tmcBlack)) and
            (not Assigned(n.FRight) or (n.FRight.FColor = tmcBlack)) then begin
              n.FColor := tmcRed;
              x := p;
              p := p.FParent;
          end else begin
            if not Assigned(n.FRight) or (n.FRight.FColor = tmcBlack) then begin
              n.FLeft.FColor := tmcBlack;
              n.FColor := tmcRed;
              RotateRight(n);
              n := p.FRight;
            end;

            n.FColor := p.FColor;
            p.FColor := tmcBlack;

            if Assigned(n.FRight) then
              n.FRight.FColor := tmcBlack;

            RotateLeft(p);
            x := FRoot;
         end;
        end else begin
          n := p.FLeft;

          if n.FColor = tmcRed then begin
            n.FColor := tmcBlack;
            p.FColor := tmcRed;
            RotateRight(p);
            n := p.FLeft;
          end;

          if ((n.FRight = nil) or (n.FRight.FColor = tmcBlack)) and
            ((n.FLeft = nil) or (n.FLeft.FColor = tmcBlack)) then begin
              n.FColor := tmcRed;
              x := p;
              p := p.FParent;
          end else begin
            if not Assigned(n.FLeft) or (n.FLeft.FColor = tmcBlack) then begin
              n.FRight.FColor := tmcBlack;
              n.FColor := tmcRed;
              RotateLeft(n);
              n := p.FLeft;
            end;

            n.FColor := p.FColor;
            p.FColor := tmcBlack;

            if Assigned(n.FLeft) then
              n.FLeft.FColor := tmcBlack;

            RotateRight(p);
            x := FRoot;
          end;
        end;
      end;
      if Assigned(x) then
        x.FColor := tmcBlack;
    end;

    FreeNode(y);
    Dec(FSize);
    ;
  TopazLeave1:
  finally
    FCS.Leave;
  end;
end;

function TTopazMap.Find(const AKey: K): V;
begin
  FindOnly(AKey, Result);
end;

function TTopazMap.FindNode(const AKey: K; AComparator: TTopazMapNodeCompare
  ): TTopazMapNodeFor;
label
  TopazLeave2;
var
  c: TTopazMapNodeCompare;
begin
  FCS.Enter;
  try
    Result := FRoot;

    if Assigned(AComparator) then
      c := AComparator
    else
      c := @Compare;

    while Assigned(Result) do begin
      case c(Result.Pair.Key, AKey) of
        -1: Result := Result.Right;
        1: Result := Result.Left;
        0: goto TopazLeave2;
      end;
    end;
    ;
  TopazLeave2:
  finally
    FCS.Leave;
  end;
end;

function TTopazMap.FindOnly(const AKey: K; out AValue: V): Boolean;
var
  n: TTopazMapNodeFor;
begin
  n := FindNode(AKey);

  FCS.Enter;
  try
    Result := Assigned(n);
    if Result then
      AValue := n.Pair.Value
    else
      AValue := DefaultFindValue;
  finally
    FCS.Leave;
  end;
end;

function TTopazMap.FindOnly(const AKey: K): Boolean;
begin
  FCS.Enter;
  try
    Result := Assigned(FindNode(AKey));
  finally
    FCS.Enter;
  end;
end;

function TTopazMap.Empty: Boolean;
begin
  FCS.Enter;
  try
    Result := not Assigned(FRoot);
  finally
    FCS.Leave;
  end;
end;

procedure TTopazMap.Clear;
begin
  FCS.Enter;
  try
    if Assigned(FRoot) then
      ClearElements(FRoot);

    FRoot := nil;
    FFirst := nil;
    FLast := nil;
    FSize := 0;
  finally
    FCS.Leave;
  end;
end;

procedure TTopazMap.Assign(const AMap: TTopazMap);
begin
  FCS.Enter;
  try
    Clear;
    RecursiveInsert(AMap.FRoot);
  finally
    FCS.Leave;
  end;
end;

function TTopazMap.Clone(const ACloneProc: TTopazMapNodeClone): TTopazMap;
begin
  FCS.Enter;
  try
    Result := TTopazMap.Create(FOnNodeFree);
    CloneFrom(Result, ACloneProc);
  finally
    FCS.Leave;
  end;
end;

procedure TTopazMap.CloneFrom(const AMap: TTopazMap;
  const ACloneProc: TTopazMapNodeClone);
label
  TopazLeave9;
begin
  FCS.Enter;
  try
    if not Assigned(AMap) then goto TopazLeave9;

    if not Assigned(ACloneProc) then
      Assign(AMap)
    else
      RecursiveClone(AMap.FRoot, ACloneProc);
    ;
  TopazLeave9:
  finally
    FCS.Leave;
  end;
end;

procedure TTopazMap.RemoveRepeatingElements(const AMap: TTopazMap;
  const AFree: Boolean);
var
  ev: TTopazMapNodeFreeProc = nil;
begin
  FCS.Enter;
  try
    if not AFree and Assigned(FOnNodeFree) then begin
      ev := FOnNodeFree;
      FOnNodeFree := nil;
    end;

    RecursiveRemoveRepeating(AMap.FRoot);

    if not AFree and Assigned(ev) then
      FOnNodeFree := ev;
  finally
    FCS.Leave;
  end;
end;

procedure TTopazMap.Foreach(const AProc: TTopazMapNodeForeachProc;
  const AFromTop: Boolean);
begin
  FCS.Enter;
  try
    RecursiveForeach(FRoot, AProc, AFromTop);
  finally
    FCS.Leave;
  end;
end;

{ TTopazClassMap }

procedure TTopazClassMap.FreeObject(var AValue: V);
begin
  if Assigned(AValue) then
    AValue.Free;
end;

constructor TTopazClassMap.Create;
begin
  inherited Create(@FreeObject);
end;

{ TTopazHashMapUInt32Function }

class function TTopazHashMapUInt32Function.Hash(AValue: UInt32): UInt32;
begin
  Result := AValue;
end;

{ TTopazHashMapUInt64Function }

class function TTopazHashMapUInt64Function.Hash(AValue: UInt64): UInt32;
begin
  AValue := not AValue + (AValue shl 18);
  AValue := AValue xor (AValue shr 31);
  AValue := AValue * 21;
  AValue := AValue xor (AValue shr 11);
  AValue := AValue + (AValue shl 6);
  AValue := AValue xor (AValue shr 22);

  Result := UInt32(AValue and $3FFFFFFF);
end;

{ TTopazHashMapDoubleFunction }

class function TTopazHashMapDoubleFunction.Hash(AValue: Double): UInt32;
begin
  Result := TTopazHashMapUInt64Function.Hash(TDoubleRec(AValue).Data);
end;

{ TTopazHashMapStringFunction }

class function TTopazHashMapStringFunction.Hash(AValue: UnicodeString): UInt32;
var
  i: UInt32;
  r: {$IFDEF CPU64}UInt64{$ELSE}UInt32{$ENDIF};
begin
  r := {$IFDEF CPU64}14695981039346656037{$ELSE}2166136261{$ENDIF};

  for i := 1 to Length(AValue) do begin
    r := r xor Word(AValue[i]);
    Inc(r, (r shl 1) + (r shl 4) + (r shl 7) + (r shl 8) + {$IFDEF CPU64}(r shl 5) + (r shl 40){$ELSE}(r shl 24){$ENDIF});
  end;

  Result := {$IFDEF CPU64}TTopazHashMapUInt64Function.Hash{$ENDIF}(r);
end;

{ TTopazHashMapPointerFunction }

class function TTopazHashMapPointerFunction.Hash(AValue: Pointer): UInt32;
begin
  Result := TTopazHashMapUInt64Function.Hash({%H-}PtrUInt(AValue));
end;

{ TTopazHashMap.TTopazHashMapIterator }

constructor TTopazHashMap.TTopazHashMapIterator.Create(AMap: TTopazHashMap;
  ANode: PTopazHashMapNode);
begin
  FMap := AMap;
  FNode := ANode;
end;

constructor TTopazHashMap.TTopazHashMapIterator.Create(
  AIterator: TTopazHashMapIterator);
begin
  Create(AIterator.FMap, AIterator.FNode);
end;

function TTopazHashMap.TTopazHashMapIterator.Inc: TTopazHashMapIterator;
begin
  Result := self;
  Result.Next;
end;

procedure TTopazHashMap.TTopazHashMapIterator.Next;
var
  i: UInt32;
  nxt: PTopazHashMapNode;
begin
  nxt := FNode^.Next;

  if not Assigned(nxt) then begin
    for i := FNode^.Bucket + 1 to FMap.FBucketsCount-1 do begin
      nxt := FMap.FBuckets[i];
      if Assigned(nxt) then break;
    end;
  end;

  FNode := nxt;
end;

function TTopazHashMap.TTopazHashMapIterator.IsLast: Boolean;
begin
  Result := not Assigned(FNode);
end;

function TTopazHashMap.TTopazHashMapIterator.IsPresent: Boolean;
begin
  Result := Assigned(FNode);
end;

class operator TTopazHashMap.TTopazHashMapIterator.=(A, B: TTopazHashMapIterator
  ): Boolean;
begin
  Result := A.FNode = B.FNode;
end;

{ TTopazHashMap }

function TTopazHashMap.GetElement(const AKey: K): V;
var
  it: TTopazHashMapIterator;
begin
  it := InternalFindNode(AKey);

  if Assigned(it.Node) then
    Result := it.Node^.Value
  else begin
    Result := DefaultInsertValue;
    Self.Insert(AKey, Result);
  end;
end;

procedure TTopazHashMap.SetElement(const AKey: K; AValue: V);
begin
  Self.Insert(AKey, AValue);
end;

function TTopazHashMap.DefaultFindValue: V;
begin
  Result := Default(V);
end;

function TTopazHashMap.DefaultInsertValue: V;
begin
  Result := Default(V);
end;

procedure TTopazHashMap.InternalResize(ANewSize: UInt32);
var
  nbuckets: PPTopazHashMapNode = nil;
  n, next: PTopazHashMapNode;
  i: UInt32;
begin
  if FBucketsCount = ANewSize then exit;

  SetLength(nbuckets, ANewSize);

  if not Empty then begin
    for i := 0 to FBucketsCount-1 do begin
      n := FBuckets[i];

      while Assigned(n) do begin
        next := n^.Next;
        n^.Bucket := n^.HashCode mod ANewSize;
        n^.Next := nbuckets[n^.Bucket];
        nbuckets[n^.Bucket] := n;
        n := next;
      end;
    end;
  end;

  SetLength(FBuckets, ANewSize);
  FBuckets := Copy(nbuckets, 0, Length(nbuckets));
  FBucketsCount := ANewSize;
end;

function TTopazHashMap.InternalCreateNode(AID: UInt32; ANext: PTopazHashMapNode
  ): PTopazHashMapNode;
begin
  Inc(TopazLookupVersion);
  Inc(FSize);
  New(Result);
  Result^.Bucket := AID;
  Result^.Next := ANext;
end;

function TTopazHashMap.InternalFindNode(const AKey: K): TTopazHashMapIterator;
var
  id, HashCode: UInt32;
  n: PTopazHashMapNode;
begin
  if not Assigned(FBuckets) then exit(Last);

  HashCode := F.Hash(AKey);
  id := HashCode mod FBucketsCount;
  n := FBuckets[id];

  while Assigned(n) do begin
    if n^.HashCode = HashCode then
      if n^.Key = AKey then
        break;
    n := n^.Next;
  end;

  Result := TTopazHashMapIterator.Create(self, n);
end;

function TTopazHashMap.InternalFindNode(const AKey: K; out AID,
  AHashCode: UInt32
  ): PTopazHashMapNode;
begin
  AHashCode := F.Hash(AKey);
  AID := AHashCode mod FBucketsCount;

  if Empty then exit(nil);

  Result := FBuckets[AID];
  while Assigned(Result) do begin
    if Result^.HashCode = AHashCode then
      if Result^.Key = AKey then
        break;
    Result := Result^.Next;
  end;
end;

procedure TTopazHashMap.InternalFreeNode(ANode: PTopazHashMapNode;
  const AFree: Boolean);
begin
  if not Assigned(ANode) then exit;

  Inc(TopazLookupVersion);
  Dec(FSize);

  if AFree and Assigned(FFreeProc) then
  try
    FFreeProc(ANode^.Value);
  except
  end;

  Dispose(ANode);
  ANode := nil;
end;

function TTopazHashMap.InternalRemoveNode(const AKey: K; const AFree: Boolean
  ): Boolean;
var
  HashCode: UInt32;
  id: UInt32;
  prev: ^PTopazHashMapNode;
  n: PTopazHashMapNode;
begin
  Result := false;
  if not Assigned(FBuckets) then exit;
  HashCode := F.Hash(AKey);
  id := HashCode mod FBucketsCount;

  prev := @FBuckets[id];
  n := prev^;

  while Assigned(n) do begin
    if n^.HashCode = HashCode then
      if n^.Key = AKey then begin
        prev^ := n^.Next;
        InternalFreeNode(n, AFree);

        exit(true);
      end;

    prev := @n^.Next;
    n := n^.Next;
  end;
end;

function TTopazHashMap.InternalRemoveNode(AIterator: TTopazHashMapIterator
  ): Boolean;
begin
  if AIterator <> Last then
    Result := InternalRemoveNode(AIterator.Node^.Key)
  else
    Result := false;
end;

function TTopazHashMap.InternalRemoveNode(ANode: PTopazHashMapNode): Boolean;
begin
  if Assigned(ANode) then
    Result := InternalRemoveNode(ANode^.Key)
  else
    Result := false;
end;

constructor TTopazHashMap.Create(const AFreeProc: TTopazHashMapElementFreeProc);
begin
  inherited Create;

  FFreeProc := AFreeProc;
  SetLength(FBuckets, 0);
  FSize := 0;
  FBucketsCount := BUCKET_COUNT;
end;

destructor TTopazHashMap.Destroy;
begin
  Clear;

  inherited Destroy;
end;

function TTopazHashMap.First: TTopazHashMapIterator;
label
  TopazLeave13;
var
  i: UInt32;
begin
  FCS.Enter;
  try
    if Length(FBuckets) > 0 then begin
      for i := 0 to FBucketsCount-1 do begin
        if Assigned(FBuckets[i]) then
          begin Result := TTopazHashMapIterator.Create(self, FBuckets[i]); goto TopazLeave13; end;
      end;
    end;

    Result := Last;
    ;
  TopazLeave13:
  finally
    FCS.Leave;
  end;
end;

function TTopazHashMap.Last: TTopazHashMapIterator;
begin
  Result := TTopazHashMapIterator.Create(self, nil);
end;

procedure TTopazHashMap.Clear;
label
  TopazLeave14;
var
  i: UInt32;
  n, next: PTopazHashMapNode;
begin
  FCS.Enter;
  try
    if Length(FBuckets) = 0 then goto TopazLeave14;

    for i := 0 to FBucketsCount-1 do begin
      n := FBuckets[i];

      while Assigned(n) do begin
        next := n^.Next;
        InternalFreeNode(n);
        n := next;
      end;

      FBuckets[i] := nil;
    end;

    FSize := 0;
    SetLength(FBuckets, 0);
    ;
  TopazLeave14:
  finally
    FCS.Leave;
  end;
end;

function TTopazHashMap.Empty: Boolean;
begin
  FCS.Enter;
  try
    Result := FSize = 0;
  finally
    FCS.Leave;
  end;
end;

function TTopazHashMap.Insert(const AKey: K; const AValue: V): Boolean;
var
  id, HashCode: UInt32;
  n: PTopazHashMapNode;
begin
  FCS.Enter;
  try
    n := InternalFindNode(AKey, id, HashCode);

    if not Assigned(n) then begin
      if Length(FBuckets) = 0 then
        SetLength(FBuckets, FBucketsCount);

      n := InternalCreateNode(id, FBuckets[id]);
      FBuckets[id] := n;
      n^.Key := AKey;
      n^.Value := AValue;
      n^.HashCode := HashCode;

      if FBucketsCount * GROW_AMOUNT < FSize then
        InternalResize(FBucketsCount * GROW_AMOUNT);
    end else begin
      Inc(TopazLookupVersion);
      n^.Value := AValue;
    end;

    Result := true;
  finally
    FCS.Leave;
  end;
end;

procedure TTopazHashMap.Add(const AKey: K; const AValue: V);
begin
  Insert(AKey, AValue);
end;

procedure TTopazHashMap.Remove(const AKey: K);
begin
  FCS.Enter;
  try
    InternalRemoveNode(AKey);
  finally
    FCS.Leave;
  end;
end;

procedure TTopazHashMap.Eject(const AKey: K);
begin
  FCS.Enter;
  try
    InternalRemoveNode(AKey, false);
  finally
    FCS.Leave;
  end;
end;

function TTopazHashMap.Find(const AKey: K): V;
begin
  FindOnly(AKey, Result);
end;

function TTopazHashMap.FindOnly(const AKey: K; out AValue: V): Boolean;
var
  it: TTopazHashMapIterator;
begin
  FCS.Enter;
  try
    it := InternalFindNode(AKey);
    Result := it <> Last;

    if Result then
      AValue := it.Node^.Value
    else
      AValue := DefaultFindValue;
  finally
    FCS.Leave;
  end;
end;

function TTopazHashMap.FindOnly(const AKey: K): Boolean;
begin
  FCS.Enter;
  try
    Result := InternalFindNode(AKey) <> Last;
  finally
    FCS.Leave;
  end;
end;

function TTopazHashMap.Mutable(const AKey: K): PTopazHashMapNode;
var
  xid, HashCode: UInt32;
begin
  FCS.Enter;
  try
    Result := InternalFindNode(AKey, xid, HashCode);
  finally
    FCS.Leave;
  end;
end;

procedure TTopazHashMap.Assign(const AMap: TTopazHashMap);
label
  TopazLeave22;
var
  i: UInt32;
  n: PTopazHashMapNode;
begin
  FCS.Enter;
  try
    Clear;

    FFreeProc := AMap.FFreeProc;

    if Length(AMap.FBuckets) = 0 then goto TopazLeave22;

    for i := 0 to AMap.FBucketsCount-1 do begin
      n := AMap.FBuckets[i];

      while Assigned(n) do begin
        Insert(n^.Key, n^.Value);
        n := n^.Next;
      end;
    end;
    ;
  TopazLeave22:
  finally
    FCS.Leave;
  end;
end;

function TTopazHashMap.Clone(const ACloneProc: TTopazHashMapElementCloneProc
  ): TTopazHashMap;
begin
  FCS.Enter;
  try
    Result := TTopazHashMap.Create(FFreeProc);
    CloneFrom(Result, ACloneProc);
  finally
    FCS.Leave;
  end;
end;

procedure TTopazHashMap.CloneFrom(const AMap: TTopazHashMap;
  const ACloneProc: TTopazHashMapElementCloneProc);
label
  TopazLeave24;
var
  i: UInt32;
  n: PTopazHashMapNode;
  x: V;
begin
  if not Assigned(AMap) then exit;

  FCS.Enter;
  try
    if not Assigned(ACloneProc) then
      Assign(AMap)
    else begin
      Clear;

      FFreeProc := AMap.FFreeProc;

      if Length(AMap.FBuckets) = 0 then goto TopazLeave24;

      for i := 0 to AMap.FBucketsCount-1 do begin
        n := AMap.FBuckets[i];

        while Assigned(n) do begin
          ACloneProc(n^.Value, x);
          Insert(n^.Key, x);
          n := n^.Next;
        end;
      end;
    end;
    ;
  TopazLeave24:
  finally
    FCS.Leave;
  end;
end;

procedure TTopazHashMap.Foreach(AProc: TTopazHashMapForeachProc);
label
  TopazLeave25;
var
  i: UInt32;
  n: PTopazHashMapNode;
begin
  FCS.Enter;
  try
    if Length(FBuckets) = 0 then goto TopazLeave25;

    for i := 0 to FBucketsCount-1 do begin
      n := FBuckets[i];

      while Assigned(n) do begin
        AProc(n);
        if Assigned(n) then
          n := n^.Next;
      end;
    end;
    ;
  TopazLeave25:
  finally
    FCS.Leave;
  end;
end;

procedure TTopazHashMap.Foreach(AProc: TTopazHashMapForeachObjProc);
label
  TopazLeave26;
var
  i: UInt32;
  n: PTopazHashMapNode;
begin
  FCS.Enter;
  try
    if Length(FBuckets) = 0 then goto TopazLeave26;

    for i := 0 to FBucketsCount-1 do begin
      n := FBuckets[i];

      while Assigned(n) do begin
        AProc(n);
        if Assigned(n) then
          n := n^.Next;
      end;
    end;
    ;
  TopazLeave26:
  finally
    FCS.Leave;
  end;
end;

procedure TTopazHashMap.Foreach(AProc: TTopazHashMapForeachNestedProc);
label
  TopazLeave27;
var
  i: UInt32;
  n: PTopazHashMapNode;
begin
  FCS.Enter;
  try
    if Length(FBuckets) = 0 then goto TopazLeave27;

    for i := 0 to FBucketsCount-1 do begin
      n := FBuckets[i];

      while Assigned(n) do begin
        AProc(n);
        if Assigned(n) then
          n := n^.Next;
      end;
    end;
    ;
  TopazLeave27:
  finally
    FCS.Leave;
  end;
end;

{ TTopazClassHashMap }

procedure TTopazClassHashMap.ElementFree(var AElement: V);
begin
  if Assigned(AElement) then
    AElement.Free;
end;

constructor TTopazClassHashMap.Create;
begin
  inherited Create(@ElementFree);
end;

{ TTopazList }

function TTopazList.GetData: Pointer;
begin
  if FSize > 0 then Result := @FArray[0] else Result := nil;
end;

function TTopazList.Peek(AIndex: SizeInt): T;
begin
  if (AIndex < 0) or (AIndex >= FSize) then
    Result := Default(T)
  else
    Result := FArray[AIndex];
end;

function TTopazList.GetItem(AIndex: SizeInt): T;
begin
  FCS.Enter;
  try
    if (AIndex < 0) or (AIndex >= FSize) then
      Result := Default(T)
    else
      Result := FArray[AIndex];
  finally
    FCS.Leave;
  end;
end;

procedure TTopazList.SetItem(AIndex: SizeInt; AValue: T);
label
  TopazLeave29;
begin
  FCS.Enter;
  try
    if (AIndex < 0) or (AIndex >= FSize) then goto TopazLeave29;

    FArray[AIndex] := AValue;
    ;
  TopazLeave29:
  finally
    FCS.Leave;
  end;
end;

procedure TTopazList.MergeArray(var AArray: TTopazListOfT; l, r, x, y: SizeInt;
  const AComparator: TTopazListCompare);
var
  i, j, k, s: SizeInt;
  c: TTopazListOfT = nil;
  a: TTopazListOfT absolute AArray;
begin
  i := l;
  j := y;
  k := 0;
  SetLength(c, r - l + 1 + y - x + 1);

  while (l <= r) and (x <= y) do begin
    if AComparator(a[l], a[x]) = -1 then begin
      c[k] := a[l];
      Inc(l);
    end else begin
      c[k] := a[x];
      Inc(x);
    end;
    Inc(k);
  end;

  if l <= r then for s := l to r do begin
    c[k] := a[s];
    Inc(k);
  end else for s := x to y do begin
    c[k] := a[s];
    Inc(k);
  end;

  k := 0;
  for s := i to j do begin
    a[s] := c[k];
    Inc(k);
  end;
end;

procedure TTopazList.SortArray(var AArray: TTopazListOfT; ALeft,
  ARight: SizeInt; const AComparator: TTopazListCompare);
var
  m: SizeInt;
begin
  if ALeft >= ARight then exit;

  m := (ALeft + ARight) div 2;
  SortArray(AArray, ALeft, m, AComparator);
  SortArray(AArray, m + 1, ARight, AComparator);
  MergeArray(AArray, ALeft, m, m + 1, ARight, AComparator);
end;

function TTopazList.GlobalComp(const A, B: T): TValueSign;
begin
  Result := FComp(A, B);
end;

constructor TTopazList.Create(const AElementFree: TTopazListFreeElement);
begin
  inherited Create;

  FOnElementFree := AElementFree;
  FSize := 0;
  SetLength(FArray, 0);
end;

constructor TTopazList.Create(const AArray: TTopazListOfT;
  const AElementFree: TTopazListFreeElement);
begin
  inherited Create;

  FOnElementFree := AElementFree;
  FSize := Length(AArray);
  SetLength(FArray, FSize);
  FArray := Copy(AArray, 0, FSize);
end;

destructor TTopazList.Destroy;
begin
  Clear;

  inherited Destroy;
end;

procedure TTopazList.Add(const AItem: T);
label
  TopazLeave30;
begin
  FCS.Enter;
  try
    if FSize >= MaxListSize then goto TopazLeave30;

    SetLength(FArray, FSize + 1);
    FArray[FSize] := AItem;
    FSize += 1;
    ;
  TopazLeave30:
  finally
    FCS.Leave;
  end;
end;

procedure TTopazList.Remove(const AItem: T; const AFree: Boolean);
label
  TopazLeave31;
var
  id, i: SizeInt;
begin
  FCS.Enter;
  try
    id := Find(AItem);

    if id < 0 then goto TopazLeave31;
    if AFree and Assigned(FOnElementFree) then
    try
      FOnElementFree(FArray[id]);
    except
    end;

    for i := id to FSize-2 do
      FArray[i] := FArray[i + 1];

    FSize := FSize - 1;
    SetLength(FArray, FSize);
    ;
  TopazLeave31:
  finally
    FCS.Leave;
  end;
end;

procedure TTopazList.Replace(const AIndex1, AIndex2: SizeInt);
label
  TopazLeave33;
var
  pom: T;
begin
  FCS.Enter;
  try
    if (AIndex1 = AIndex2) or (AIndex1 < 0) or (AIndex2 < 0) or (AIndex1 >= Count)
      or (AIndex2 >= Count) then goto TopazLeave33;

    pom := Item[AIndex1];
    Item[AIndex1] := Item[AIndex2];
    Item[AIndex2] := pom;
    ;
  TopazLeave33:
  finally
    FCS.Leave;
  end;
end;

function TTopazList.Find(const AItem: T): SizeInt;
label
  TopazLeave34;
var
  i: SizeInt;
begin
  FCS.Enter;
  try
    Result := -1;

    for i := 0 to FSize-1 do
      if FArray[i] = AItem then begin Result := i; goto TopazLeave34; end;
    ;
  TopazLeave34:
  finally
    FCS.Leave;
  end;
end;

function TTopazList.QuickFind(const AItem: T; AComparator: TTopazListCompare
  ): SizeInt;
label
  TopazLeave35;
var
  l, r, s: SizeInt;
begin
  FCS.Enter;
  try
    Result := -1;

    l := 0;
    r := Size - 1;

    while l <= r do begin
      s := Floor64((l + r) / 2);

      case AComparator(FArray[s], AItem) of
        -1: l := s + 1;
        0: begin Result := s; goto TopazLeave35; end;
        1: r := s - 1;
      end;
    end;
    ;
  TopazLeave35:
  finally
    FCS.Leave;
  end;
end;

function TTopazList.QuickFind(const AItem: T;
  AComparator: TTopazListCompareGlobal): SizeInt;
label
  TopazLeave36;
var
  l, r, s: SizeInt;
begin
  FCS.Enter;
  try
    Result := -1;

    l := 0;
    r := Size - 1;

    while l <= r do begin
      s := Floor64((l + r) / 2);

      case AComparator(FArray[s], AItem) of
        -1: l := s + 1;
        0: begin Result := s; goto TopazLeave36; end;
        1: r := s - 1;
      end;
    end;
    ;
  TopazLeave36:
  finally
    FCS.Leave;
  end;
end;

procedure TTopazList.Sort(AComparator: TTopazListCompare);
label
  TopazLeave37;
begin
  FCS.Enter;
  try
    if Empty or not Assigned(AComparator) then goto TopazLeave37;

    SortArray(FArray, 0, Length(FArray)-1, AComparator);
    ;
  TopazLeave37:
  finally
    FCS.Leave;
  end;
end;

procedure TTopazList.Sort(AComparator: TTopazListCompareGlobal);
label
  TopazLeave38;
begin
  FCS.Enter;
  try
    if Empty or not Assigned(AComparator) then goto TopazLeave38;

    FComp := AComparator;
    SortArray(FArray, 0, Length(FArray)-1, @GlobalComp);
    ;
  TopazLeave38:
  finally
    FCS.Leave;
  end;
end;

procedure TTopazList.Insert(AIndex: SizeInt; const AItem: T);
label
  TopazLeave39;
var
  i: SizeInt;
begin
  FCS.Enter;
  try
    if Empty then begin
      Add(AItem);
      goto TopazLeave39;
    end;

    if AIndex < 0 then AIndex := 0
    else if AIndex > Count-1 then AIndex := max(0, Count);

    if AIndex < Count then begin
      SetLength(FArray, Count+1);
      FArray[Count] := Default(T);

      for i := High(FArray) downto AIndex do
        FArray[i] := FArray[i-1];

      FArray[AIndex] := AItem;
      FSize += 1;
    end else Add(AItem);
    ;
  TopazLeave39:
  finally
    FCS.Leave;
  end;
end;

procedure TTopazList.Assign(const AList: TTopazList);
label
  TopazLeave40;
begin
  FCS.Enter;
  try
    if not Assigned(AList) or (AList = self) then goto TopazLeave40;

    Clear;

    FSize := AList.Count;
    SetLength(FArray, FSize);
    FArray := Copy(AList.FArray, Low(AList.FArray), Length(AList.FArray));
    ;
  TopazLeave40:
  finally
    FCS.Leave;
  end;
end;

function TTopazList.Empty: Boolean;
begin
  FCS.Enter;
  try
    Result := FSize < 1;
  finally
    FCS.Leave;
  end;
end;

procedure TTopazList.Clear;
var
  i: SizeInt;
begin
  FCS.Enter;
  try
    if Assigned(FOnElementFree) then begin
      for i := 0 to FSize-1 do
      try
        FOnElementFree(FArray[i]);
      except
      end;
    end;

    FSize := 0;
    SetLength(FArray, FSize);
  finally
    FCS.Leave;
  end;
end;

function TTopazList.Last: T;
begin
  Result := GetItem(FSize - 1);
end;

function TTopazList.First: T;
begin
  Result := GetItem(0);
end;

function TTopazList.Poll: T;
begin
  Result := First;

  if not Empty then Remove(First, false);
end;

function TTopazList.Pop: T;
begin
  Result := Last;

  if not Empty then Remove(Last, false);
end;

procedure TTopazList.PopBack;
begin
  if not Empty then
    Remove(Last);
end;

function TTopazList.ArrayCopy: TTopazListOfT;
begin
  FCS.Enter;
  try
    Result := nil;
    SetLength(Result, FSize);
    Result := Copy(FArray, 0, FSize);
  finally
    FCS.Leave;
  end;
end;

procedure TTopazList.SetArray(const AArray: TTopazListOfT);
begin
  FCS.Enter;
  try
    FSize := Length(AArray);
    SetLength(FArray, FSize);
    FArray := Copy(AArray, 0, FSize);
  finally
    FCS.Leave;
  end;
end;

procedure TTopazList.Append(const AArray: TTopazListOfT);
begin
  FCS.Enter;
  try
    FArray := Concat(FArray, AArray);
    FSize := Length(FArray);
  finally
    FCS.Leave;
  end;
end;

procedure TTopazList.Resize(const ANewSize: SizeInt; const AFill: T);
label
  TopazLeave47;
var
  i: SizeInt;
begin
  FCS.Enter;
  try
    if (ANewSize < 0) or (ANewSize > MaxListSize) then
      goto TopazLeave47;

    if (ANewSize < FSize) and Assigned(FOnElementFree) then
      for i := ANewSize to FSize-1 do
      try
        FOnElementFree(FArray[i]);
      except
      end;

    SetLength(FArray, ANewSize);

    if ANewSize > FSize then
      for i := FSize to ANewSize-1 do
        FArray[i] := AFill;

    FSize := ANewSize;
    ;
  TopazLeave47:
  finally
    FCS.Leave;
  end;
end;

{ TTopazObjectList }

procedure TTopazObjectList.ElementFree(var AElement: T);
begin
  if Assigned(AElement) then
    AElement.Free;
end;

constructor TTopazObjectList.Create;
begin
  inherited Create(@ElementFree);
end;

constructor TTopazObjectList.Create(const AArray: TTopazListOfT);
begin
  inherited Create(AArray, @ElementFree);
end;

{ TTopazArrayHelper }

class procedure TTopazArrayHelper.PushBack(var AArray: THelperArray;
  const AElement: T);
begin
  SetLength(AArray, Length(AArray)+1);
  AArray[High(AArray)] := AElement;
end;

class procedure TTopazArrayHelper.PopBack(var AArray: THelperArray);
begin
  if Length(AArray) > 0 then
    SetLength(AArray, Length(AArray)-1);
end;

class function TTopazArrayHelper.Convert(AArray: array of T;
  APopCount: SizeInt; APushElements: array of T): THelperArray;
var
  i: SizeInt;
begin
  Result := nil;
  SetLength(Result, 0);
  if APopCount > Length(AArray) then exit;
  SetLength(Result, Length(AArray)-APopCount);

  for i := 0 to Length(Result)-1 do
    Result[i] := AArray[i];

  for i := 0 to Length(APushElements)-1 do
    PushBack(Result, APushElements[i]);
end;

class procedure TTopazArrayHelper.FinalizeElements(var AArray: THelperArray);
var
  i: SizeInt;
begin
  for i := Low(AArray) to High(AArray) do
    FreeAndNil(AArray[i]);

  SetLength(AArray, 0);
end;

class function TTopazArrayHelper.FindElement(var AArray: THelperArray;
  const AElement: T): SizeInt;
var
  i: SizeInt;
begin
  Result := -1;

  for i := Low(AArray) to High(AArray) do
    if AArray[i] = AElement then exit(i);
end;

class function TTopazArrayHelper.BinaryFindElement(var AArray: THelperArray;
  const AElement: Pointer; AComparator: TArrayItemCompare): SizeInt;
var
  l, r, s: SizeInt;
begin
  Result := -1;

  l := 0;
  r := Length(AArray) - 1;

  while l <= r do begin
    s := Floor64((l + r) / 2);

    case AComparator(AArray[s], AElement) of
      -1: l := s + 1;
      0: exit(s);
      1: r := s - 1;
    end;
  end;
end;

{ TTopazArrayWrapper }

function TTopazArrayWrapper.GetElement(AID: SizeInt): T;
begin
  Result := FData[AID];
end;

procedure TTopazArrayWrapper.SetElement(AID: SizeInt; AValue: T);
begin
  FData[AID] := AValue;
end;

procedure TTopazArrayWrapper.Reset;
begin
  SetLength(FData, 0);
end;

procedure TTopazArrayWrapper.Add(const AElement: T);
begin
  THelperOfT.PushBack(FData, AElement);
end;

function TTopazArrayWrapper.Pop: T;
begin
  Result := Last;
  THelperOfT.PopBack(FData);
end;

function TTopazArrayWrapper.Poll: T;
begin
  Result := First;

  if not Empty then
    Delete(FData, 0, 1);
end;

procedure TTopazArrayWrapper.Modify(APopCount: SizeInt;
  APushElements: array of T);
begin
  FData := THelperOfT.Convert(FData, APopCount, APushElements);
end;

function TTopazArrayWrapper.Size: SizeInt;
begin
  Result := Length(FData);
end;

function TTopazArrayWrapper.Empty: Boolean;
begin
  Result := Length(FData) < 1;
end;

function TTopazArrayWrapper.First: T;
begin
  if Empty then
    Result := Default(T)
  else
    Result := FData[0];
end;

function TTopazArrayWrapper.Last: T;
begin
  if Empty then
    Result := Default(T)
  else
    Result := FData[High(FData)];
end;

procedure TTopazArrayWrapper.Assign(const AWrapper: TTopazArrayWrapper);
begin
  FData := Copy(AWrapper.FData, 0, Length(AWrapper.FData));
end;

{ TTopazAnyHolder }

constructor TTopazAnyHolder.Create(const AData: T);
begin
  inherited Create;

  FData := AData;
end;

{ TTopazObjectHolder }

constructor TTopazObjectHolder.Create(const AData: T; const AFree: Boolean);
begin
  inherited Create(AData);

  FFree := AFree;
end;

destructor TTopazObjectHolder.Destroy;
begin
  if FFree then FData.Free;

  inherited Destroy;
end;

{ TTopazArraySorter }

class procedure TTopazArraySorter.SetBlockSize(AValue: SizeInt);
begin
  if (FBlockSize = AValue) or (AValue < 2) or (Ceil64(Log2(AValue)) <> Floor64(Log2(AValue))) then exit;
  FBlockSize := AValue;
end;

class procedure TTopazArraySorter.SetMaxBlockSize(AValue: SizeInt);
begin
  if (FMaxBlockSize = AValue) or (AValue < 2) or (Ceil64(Log2(AValue)) <> Floor64(Log2(AValue))) then exit;
  FMaxBlockSize := AValue;
end;

generic class function TTopazArraySorter.IsSmaller<T>(const A, B: T;
  const AParams: array of Pointer): Boolean;
begin
  Result := A.IsSmaller(B, AParams);
end;

generic class procedure TTopazArraySorter.Sort<T>(var AData: array of T;
  const AParams: array of Pointer);
var
  i, j, pos, pt, pstart, pend, bsize, bstart, bend, delta: SizeInt;
  key: T;
  extra: array of T = nil;
begin
  pstart := Low(AData);
  pend := pstart + BlockSize;

  while pstart <= High(AData) do begin
    if pend > High(AData) then
      pend := High(AData) + 1;

    for pos := pstart + 1 to pend - 1 do begin
      key := AData[pos];
      j := pos - 1;

      while (j >= pstart) and (key.IsSmaller(AData[j], AParams)) do begin
        AData[j + 1] := AData[j];
        Dec(j);
      end;

      AData[j + 1] := key;
    end;

    pstart := pend;
    pend += BlockSize;
  end;

  if High(AData) - Low(AData) < BlockSize then exit;

  SetLength(extra, Min(MaxBlockSize, Length(AData)));
  bsize := BlockSize;
  pt := 1;

  while (bsize < Length(AData)) and (bsize <= MaxBlockSize) do begin
    bstart := Low(AData);

    while bstart <= High(AData) do begin
      if bsize shl pt > MaxBlockSize then
        bend := High(AData)
      else
        bend := Min(High(AData), bstart - 1 + (bsize shl pt));

      if bend - bstart < bsize then break;

      pstart := bstart + bsize;
      pend := Min(pstart + bsize, bend + 1);

      for pos := 0 to bsize - 1 do
        extra[pos] := AData[bstart + pos];

      for pos := pstart to pend - 1 do
        AData[pos - bsize] := AData[pos];

      j := pend - 1 - bsize;
      pstart := bstart + (bsize shl 1);
      pend := pstart + bsize;

      while pstart <= bend do begin
        if pend > bend + 1 then begin
          pend := bend + 1;
          delta := pend - pstart;
        end else delta := bsize;

        for i := pend - 1 downto pstart do begin
          key := AData[i];

          while (j >= bstart) and (key.IsSmaller(AData[j], AParams)) do begin
            AData[j + delta] := AData[j];
            Dec(j);
          end;

          AData[j + delta] := key;
          Dec(delta);
        end;

        j := pend - 1 - bsize;
        pstart := pend;
        pend += bsize;
      end;

      delta := bsize;
      j := bend - delta;

      for i := delta - 1 downto 0 do begin
        key := extra[i];

        while (j >= bstart) and not (AData[j].IsSmaller(key, AParams)) do begin
          AData[j + delta] := AData[j];
          Dec(j);
        end;

        AData[j + delta] := key;
        Dec(delta);
      end;

      bstart := bend + 1;
    end;

    bsize := bsize shl pt;
  end;

  SetLength(extra, 0);
end;

generic class procedure TTopazArraySorter.Sort<T>(var AData: array of T;
  ASmallerCompare: specialize TTopazArraySorterCompare<T>;
  const AParams: array of Pointer);
var
  i, j, pos, pt, pstart, pend, bsize, bstart, bend, delta: SizeInt;
  key: T;
  extra: array of T = nil;
begin
  pstart := Low(AData);
  pend := pstart + BlockSize;

  while pstart <= High(AData) do begin
    if pend > High(AData) then
      pend := High(AData) + 1;

    for pos := pstart + 1 to pend - 1 do begin
      key := AData[pos];
      j := pos - 1;

      while (j >= pstart) and (ASmallerCompare(key, AData[j], AParams)) do begin
        AData[j + 1] := AData[j];
        Dec(j);
      end;

      AData[j + 1] := key;
    end;

    pstart := pend;
    pend += BlockSize;
  end;

  if High(AData) - Low(AData) < BlockSize then exit;

  SetLength(extra, Min(MaxBlockSize, Length(AData)));
  bsize := BlockSize;
  pt := 1;

  while (bsize < Length(AData)) and (bsize <= MaxBlockSize) do begin
    bstart := Low(AData);

    while bstart <= High(AData) do begin
      if bsize shl pt > MaxBlockSize then
        bend := High(AData)
      else
        bend := Min(High(AData), bstart - 1 + (bsize shl pt));

      if bend - bstart < bsize then break;

      pstart := bstart + bsize;
      pend := Min(pstart + bsize, bend + 1);

      for pos := 0 to bsize - 1 do
        extra[pos] := AData[bstart + pos];

      for pos := pstart to pend - 1 do
        AData[pos - bsize] := AData[pos];

      j := pend - 1 - bsize;
      pstart := bstart + (bsize shl 1);
      pend := pstart + bsize;

      while pstart <= bend do begin
        if pend > bend + 1 then begin
          pend := bend + 1;
          delta := pend - pstart;
        end else delta := bsize;

        for i := pend - 1 downto pstart do begin
          key := AData[i];

          while (j >= bstart) and (ASmallerCompare(key, AData[j], AParams)) do begin
            AData[j + delta] := AData[j];
            Dec(j);
          end;

          AData[j + delta] := key;
          Dec(delta);
        end;

        j := pend - 1 - bsize;
        pstart := pend;
        pend += bsize;
      end;

      delta := bsize;
      j := bend - delta;

      for i := delta - 1 downto 0 do begin
        key := extra[i];

        while (j >= bstart) and not (ASmallerCompare(AData[j], key, AParams)) do begin
          AData[j + delta] := AData[j];
          Dec(j);
        end;

        AData[j + delta] := key;
        Dec(delta);
      end;

      bstart := bend + 1;
    end;

    bsize := bsize shl pt;
  end;

  SetLength(extra, 0);
end;

initialization
  SetExceptionMask(GetExceptionMask + [exZeroDivide, exOverflow, exUnderflow,
    exPrecision, exInvalidOp]);
  SetPrecisionMode(pmDouble);

  Randomize;

  TTopazArraySorter.FBlockSize := 1 shl 4;
  TTopazArraySorter.FMaxBlockSize := 1 shl 20;

end.
