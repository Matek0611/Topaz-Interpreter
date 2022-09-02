unit Topaz.FastContainers;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, math;

type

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

  { TTopazDictionaryNode }

  generic TTopazDictionaryNode<K, V> = packed class
  public type
    TSpecializedTopazPairElement = specialize TTopazPairElement<K, V>;
  private
    FForwardLinks: array of TTopazDictionaryNode;
    FPrevious: TTopazDictionaryNode;
    FElement: TSpecializedTopazPairElement;
  public
    constructor Create(const ALevel: SizeInt; const AElement: TSpecializedTopazPairElement);
    constructor Create(const ALevel: SizeInt);

    property Element: TSpecializedTopazPairElement read FElement write FElement;
  end;

  { TTopazDictionaryIterator }

  generic TTopazDictionaryIterator<K, V> = packed record
  public type
    TSpecializedTopazDictionaryNode = specialize TTopazDictionaryNode<K, V>;
    TSpecializedTopazPairElement = specialize TTopazPairElement<K, V>;
  private
    FCurrent: TSpecializedTopazDictionaryNode;
  public
    constructor Create(const ANode: TSpecializedTopazDictionaryNode);
    constructor Create(const AIterator: TTopazDictionaryIterator);

    function Inc: TTopazDictionaryIterator;
    function Dec: TTopazDictionaryIterator;

    class operator =(const a, b: TTopazDictionaryIterator): Boolean;
    class operator :=(const a: TTopazDictionaryIterator): TSpecializedTopazPairElement;

    property Current: TSpecializedTopazDictionaryNode read FCurrent;
  end;

  { TTopazDictionary }

  generic TTopazDictionary<K, V> = packed class
  public type
    TSpecializedTopazDictionaryNode = specialize TTopazDictionaryNode<K, V>;
    TSpecializedTopazDictionaryNodes = array of TSpecializedTopazDictionaryNode;
    TSpecializedTopazDictionaryIterator = specialize TTopazDictionaryIterator<K, V>;
    TSpecializedTopazPairElement = specialize TTopazPairElement<K, V>;
    TTopazDictionaryNodeFreeProc = procedure (var ANode: TSpecializedTopazDictionaryNode) of object;
    TIterator = TSpecializedTopazDictionaryIterator;
  public const
    DefaultLevel = 100;
  protected
    FHead, FTail: TSpecializedTopazDictionaryNode;
    FOnNodeFree: TTopazDictionaryNodeFreeProc;
    FSize, FMax: SizeInt;

    function GetElement(const AKey: K): V; virtual;
    procedure SetElement(const AKey: K; AValue: V); virtual;
    procedure InitMap;
    procedure InitEnds;
    procedure AssignEnds;
    procedure InitSize;
    procedure RemoveElements;
    procedure ResetEnds;
    procedure ResetSize; inline;
    function RandomLevelID(var ANodes: TSpecializedTopazDictionaryNodes): SizeInt;
    function FindBottom(const AKey: K): TSpecializedTopazDictionaryNode;
  public
    constructor Create(const ANodeFreeProc: TTopazDictionaryNodeFreeProc = nil);
    constructor Create(const ADictionary: TTopazDictionary);
    destructor Destroy; override;

    function Insert(const AKey: K; const AValue: V): TSpecializedTopazDictionaryIterator; inline; overload;
    function Insert(const APair: TSpecializedTopazPairElement): TSpecializedTopazDictionaryIterator; overload;
    procedure ItInsert(AStart, AEnd: TIterator);
    procedure Remove(const AKey: K);
    procedure ItRemove(const AIterator: TSpecializedTopazDictionaryIterator); inline;
    function Find(const AKey: K): TSpecializedTopazDictionaryIterator;
    function FindOnly(const AKey: K; out AValue: V): Boolean; overload;
    function FindOnly(const AKey: K): Boolean; inline; overload;
    function ItStart: TIterator; inline;
    function ItEnd: TIterator; inline;
    function Empty: Boolean; inline;
    procedure Clear;
    procedure Assign(const ADictionary: TTopazDictionary);

    property Head: TSpecializedTopazDictionaryNode read FHead;
    property Tail: TSpecializedTopazDictionaryNode read FTail;
    property Size: SizeInt read FSize;
    property Count: SizeInt read FSize;
    property OnNodeFree: TTopazDictionaryNodeFreeProc read FOnNodeFree write FOnNodeFree;
    property Element[const AKey: K]: V read GetElement write SetElement; default;
  end;

  TTopazDictionaryTest = specialize TTopazDictionary<widestring, integer>;

  { TTopazList }

  generic TTopazList<T> = packed class
  public type
    TTopazPT = ^T;
    TTopazListFreeElement = procedure (var AElement: T) of object;
    TTopazListOfT = packed array of T;
    TTopazListCompare = function (const A, B: T): TValueSign of object;
    TTopazListCompareGlobal = function (const A, B: T): TValueSign;
  private
    FArray: TTopazListOfT;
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
    procedure Sort(AComparator: TTopazListCompare);
    procedure Sort(AComparator: TTopazListCompareGlobal);
    procedure Insert(AIndex: SizeInt; const AItem: T);
    procedure Assign(const AList: TTopazList);
    function Empty: Boolean; inline;
    procedure Clear; virtual;
    function Last: T; inline;
    function First: T; inline;
    function Poll: T;
    function Pop: T;
    function ArrayCopy: TTopazListOfT;
    procedure SetArray(const AArray: TTopazListOfT);

    property Item[AIndex: SizeInt]: T read GetItem write SetItem; default;
    property Data: Pointer read GetData;
    property Size: SizeInt read FSize;
    property Count: SizeInt read FSize;
    property OnElementFree: TTopazListFreeElement read FOnElementFree write FOnElementFree;
  end;

  { TTopazObjectList }

  generic TTopazObjectList<T: class> = packed class(specialize TTopazList<T>)
  private
    procedure ElementFree(var AElement: T);
  public
    constructor Create;
    constructor Create(const AArray: TTopazListOfT);
  end;

implementation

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

{ TTopazDictionaryNode }

constructor TTopazDictionaryNode.Create(const ALevel: SizeInt;
  const AElement: TSpecializedTopazPairElement);
begin
  inherited Create;

  SetLength(FForwardLinks, ALevel + 1);
  FPrevious := nil;
  FElement := AElement;
end;

constructor TTopazDictionaryNode.Create(const ALevel: SizeInt);
begin
  Create(ALevel, Default(TSpecializedTopazPairElement));
end;

{ TTopazDictionaryIterator }

constructor TTopazDictionaryIterator.Create(
  const ANode: TSpecializedTopazDictionaryNode);
begin
  FCurrent := ANode;
end;

constructor TTopazDictionaryIterator.Create(
  const AIterator: TTopazDictionaryIterator);
begin
  FCurrent := AIterator.FCurrent;
end;

function TTopazDictionaryIterator.Inc: TTopazDictionaryIterator;
begin
  if Assigned(FCurrent) then
    FCurrent := FCurrent.FForwardLinks[0];

  Result := self;
end;

function TTopazDictionaryIterator.Dec: TTopazDictionaryIterator;
begin
  if Assigned(FCurrent) then
    FCurrent := FCurrent.FPrevious;

  Result := self;
end;

class operator TTopazDictionaryIterator.=(const a, b: TTopazDictionaryIterator
  ): Boolean;
begin
  Result := a.FCurrent = b.FCurrent;
end;

class operator TTopazDictionaryIterator.:=(const a: TTopazDictionaryIterator
  ): TSpecializedTopazPairElement;
begin
  if not Assigned(a.FCurrent) then
    Result := Default(TSpecializedTopazPairElement)
  else
    Result := a.FCurrent.Element;
end;

{ TTopazDictionary }

function TTopazDictionary.GetElement(const AKey: K): V;
var
  pom: TSpecializedTopazDictionaryNode;
  it: TSpecializedTopazDictionaryIterator;
begin
  pom := FindBottom(AKey);

  if not Assigned(pom) then begin
    it := Insert(AKey, Default(V));
    Result := it.Current.Element.Value;
  end else Result := pom.Element.Value;
end;

procedure TTopazDictionary.SetElement(const AKey: K; AValue: V);
var
  pom: TSpecializedTopazDictionaryNode;
begin
  pom := FindBottom(AKey);

  if not Assigned(pom) then
    Insert(AKey, AValue)
  else
    pom.FElement.Value := AValue;
end;

procedure TTopazDictionary.InitMap;
begin
  InitEnds;
  AssignEnds;
  InitSize;
end;

procedure TTopazDictionary.InitEnds;
begin
  FHead := TSpecializedTopazDictionaryNode.Create(DefaultLevel);
  FTail := TSpecializedTopazDictionaryNode.Create(DefaultLevel);
end;

procedure TTopazDictionary.AssignEnds;
begin
  FHead.FForwardLinks[0] := FTail;
  FHead.FPrevious := nil;
  FTail.FForwardLinks[0] := nil;
  FTail.FPrevious := FHead;
end;

procedure TTopazDictionary.InitSize;
begin
  FSize := 0;
  FMax := 0;
end;

procedure TTopazDictionary.RemoveElements;
var
  pomh, pom: TSpecializedTopazDictionaryNode;
begin
  pomh := FHead;
  while Assigned(pomh) do begin
    pom := pomh.FForwardLinks[0];
    if Assigned(FOnNodeFree) then FOnNodeFree(pomh);
    pomh.Free;
    pomh := pom;
  end;
end;

procedure TTopazDictionary.ResetEnds;
begin
  FHead := nil;
  FTail := nil;
end;

procedure TTopazDictionary.ResetSize;
begin
  InitSize;
end;

function TTopazDictionary.RandomLevelID(
  var ANodes: TSpecializedTopazDictionaryNodes): SizeInt;
var
  pom: SizeInt;
begin
  Result := 0;
  while (Result < DefaultLevel) and (Random < 0.5) do Inc(Result);

  if Result > FMax then begin
    pom := FMax + 1;

    while pom <= Result do begin
      ANodes[pom] := FHead;
      Inc(pom);
    end;

    FMax := Result;
  end;
end;

function TTopazDictionary.FindBottom(const AKey: K
  ): TSpecializedTopazDictionaryNode;
var
  pom: TSpecializedTopazDictionaryNode;
  i: SizeInt;
begin
  Result := nil;
  pom := FHead;
  i := FMax;

  while i >= 1 do begin
    while Assigned(pom.FForwardLinks[i]) and (pom.FForwardLinks[i].Element.Key < AKey) do
      pom := pom.FForwardLinks[i];

    Dec(i);
  end;

  while (pom.FForwardLinks[0] <> FTail) and (pom.FForwardLinks[0].Element.Key < AKey) do
    pom := pom.FForwardLinks[0];

  pom := pom.FForwardLinks[0];

  if Assigned(pom) and (pom <> FTail) and (pom.Element.Key = AKey) then
    Result := pom;
end;

constructor TTopazDictionary.Create(
  const ANodeFreeProc: TTopazDictionaryNodeFreeProc);
begin
  inherited Create;

  FOnNodeFree := ANodeFreeProc;
  InitMap;
end;

constructor TTopazDictionary.Create(const ADictionary: TTopazDictionary);
var
  pom: TSpecializedTopazDictionaryNode;
begin
  Create(ADictionary.FOnNodeFree);

  pom := ADictionary.FHead.FForwardLinks[0];
  while (pom <> ADictionary.FTail) and Assigned(pom) do begin
    Insert(pom.FElement);
    pom := pom.FForwardLinks[0];
  end;
end;

destructor TTopazDictionary.Destroy;
begin
  RemoveElements;

  inherited Destroy;
end;

function TTopazDictionary.Insert(const AKey: K; const AValue: V
  ): TSpecializedTopazDictionaryIterator;
begin
  Result := Insert(TSpecializedTopazPairElement.Create(AKey, AValue));
end;

function TTopazDictionary.Insert(const APair: TSpecializedTopazPairElement
  ): TSpecializedTopazDictionaryIterator;
var
  pom, pomu: TSpecializedTopazDictionaryNode;
  poml: TSpecializedTopazDictionaryNodes;
  i, lvl: SizeInt;
begin
  Result := Default(TSpecializedTopazDictionaryIterator);
  pom := FHead;
  SetLength(poml, DefaultLevel + 1);
  i := FMax;

  while i >= 1 do begin
    while Assigned(pom.FForwardLinks[i]) and (pom.FForwardLinks[i].Element.Key < APair.Key) do
      pom := pom.FForwardLinks[i];

    poml[i] := pom;
    Dec(i);
  end;

  while (pom.FForwardLinks[0] <> FTail) and (pom.FForwardLinks[0].Element.Key < APair.Key) do
    pom := pom.FForwardLinks[0];

  poml[0] := pom;
  pomu := pom.FForwardLinks[0];

  if Assigned(pomu) and (pomu.Element.Key = APair.Key) then
    exit(TSpecializedTopazDictionaryIterator.Create(pomu));

  lvl := RandomLevelID(poml);
  pomu := TSpecializedTopazDictionaryNode.Create(DefaultLevel, APair);
  i := 0;

  while i <= lvl do begin
    pomu.FForwardLinks[i] := poml[i].FForwardLinks[i];
    poml[i].FForwardLinks[i] := pomu;
    Inc(i);
  end;

  pomu.FPrevious := poml[0];

  if pomu.FForwardLinks[0] <> FTail then
    pomu.FForwardLinks[0].FPrevious := pomu
  else
    FTail.FPrevious := pomu;

  Inc(FSize);
  Result := TSpecializedTopazDictionaryIterator.Create(pomu);
end;

procedure TTopazDictionary.ItInsert(AStart, AEnd: TIterator);
var
  it: TIterator;
begin
  it := AStart;

  while it <> AEnd do begin
    Insert(it.Current.Element);
    it.Inc;
  end;
end;

procedure TTopazDictionary.Remove(const AKey: K);
var
  pom, pomu: TSpecializedTopazDictionaryNode;
  poml: TSpecializedTopazDictionaryNodes;
  i: SizeInt;
begin
  pom := FHead;
  SetLength(poml, DefaultLevel + 1);
  i := FMax;

  while i >= 1 do begin
    while Assigned(pom.FForwardLinks[i]) and (pom.FForwardLinks[i].Element.Key < AKey) do
      pom := pom.FForwardLinks[i];

    poml[i] := pom;
    Dec(i);
  end;

  while (pom.FForwardLinks[0] <> FTail) and (pom.FForwardLinks[0].Element.Key < AKey) do
    pom := pom.FForwardLinks[0];

  poml[0] := pom;
  pomu := pom.FForwardLinks[0];

  if Assigned(pomu) and (pomu.Element.Key = AKey) then begin
    i := 0;

    while (i <= FMax) and (poml[i].FForwardLinks[i] = pomu) do begin
      poml[i].FForwardLinks[i] := pomu.FForwardLinks[i];
      Inc(i);
    end;

    if pomu.FForwardLinks[0] <> FTail then
      pomu.FForwardLinks[0].FPrevious := pomu.FPrevious
    else begin
      FTail.FPrevious := pomu.FPrevious;
      pomu.FPrevious.FForwardLinks[0] := FTail;
    end;

    if Assigned(FOnNodeFree) then FOnNodeFree(pomu);
    pomu.Free;

    while (FMax > 0) and not Assigned(FHead.FForwardLinks[FMax]) do Dec(FMax);
    Dec(FSize);
  end;
end;

procedure TTopazDictionary.ItRemove(
  const AIterator: TSpecializedTopazDictionaryIterator);
begin
  Remove(AIterator.Current.Element.Key);
end;

function TTopazDictionary.Find(const AKey: K
  ): TSpecializedTopazDictionaryIterator;
var
  n: TSpecializedTopazDictionaryNode;
begin
  n := FindBottom(AKey);

  if not Assigned(n) then
    Result := TSpecializedTopazDictionaryIterator.Create(FTail)
  else
    Result := TSpecializedTopazDictionaryIterator.Create(n);
end;

function TTopazDictionary.FindOnly(const AKey: K; out AValue: V): Boolean;
var
  n: TSpecializedTopazDictionaryNode;
begin
  n := FindBottom(AKey);
  Result := Assigned(n);

  if Result then AValue := n.FElement.Value;
end;

function TTopazDictionary.FindOnly(const AKey: K): Boolean;
var
  dummy: V;
begin
  Result := FindOnly(AKey, dummy);
end;

function TTopazDictionary.ItStart: TIterator;
begin
  Result := TSpecializedTopazDictionaryIterator.Create(FHead.FForwardLinks[0]);
end;

function TTopazDictionary.ItEnd: TIterator;
begin
  Result := TSpecializedTopazDictionaryIterator.Create(FTail);
end;

function TTopazDictionary.Empty: Boolean;
begin
  Result := FSize <= 0;
end;

procedure TTopazDictionary.Clear;
begin
  RemoveElements;
  ResetSize;
  ResetEnds;
  InitMap;
end;

procedure TTopazDictionary.Assign(const ADictionary: TTopazDictionary);
var
  n: TSpecializedTopazDictionaryNode;
begin
  if not Assigned(ADictionary) or (ADictionary = self) then exit;

  RemoveElements;
  InitMap;

  n := ADictionary.FHead.FForwardLinks[0];
  if n = ADictionary.FTail then exit;

  while n <> ADictionary.FTail do begin
    Insert(n.Element);
    n := n.FForwardLinks[0];
  end;
end;

{ TTopazList }

function TTopazList.GetData: Pointer;
begin
  if FSize > 0 then Result := @FArray[0] else Result := nil;
end;

function TTopazList.GetItem(AIndex: SizeInt): T;
begin
  if (AIndex < 0) or (AIndex >= FSize) then
    Result := Default(T)
  else
    Result := FArray[AIndex];
end;

procedure TTopazList.SetItem(AIndex: SizeInt; AValue: T);
begin
  if (AIndex < 0) or (AIndex >= FSize) then exit;

  FArray[AIndex] := AValue;
end;

procedure TTopazList.MergeArray(var AArray: TTopazListOfT; l, r, x, y: SizeInt;
  const AComparator: TTopazListCompare);
var
  i, j, k, s: SizeInt;
  c: TTopazListOfT;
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
begin
  if FSize >= MaxListSize then exit;

  SetLength(FArray, FSize + 1);
  FArray[FSize] := AItem;
  FSize += 1;
end;

procedure TTopazList.Remove(const AItem: T; const AFree: Boolean);
var
  id, i: SizeInt;
begin
  id := Find(AItem);

  if id < 0 then exit;
  if AFree and Assigned(FOnElementFree) then
    FOnElementFree(FArray[id]);

  for i := id to FSize-2 do
    FArray[i] := FArray[i + 1];

  FSize := FSize - 1;
  SetLength(FArray, FSize);
end;

procedure TTopazList.Replace(const AIndex1, AIndex2: SizeInt);
var
  pom: T;
begin
  if (AIndex1 = AIndex2) or (AIndex1 < 0) or (AIndex2 < 0) or (AIndex1 >= Count)
    or (AIndex2 >= Count) then exit;

  pom := Item[AIndex1];
  Item[AIndex1] := Item[AIndex2];
  Item[AIndex2] := pom;
end;

function TTopazList.Find(const AItem: T): SizeInt;
var
  i: SizeInt;
begin
  Result := -1;

  for i := 0 to FSize-1 do
    if FArray[i] = AItem then exit(i);
end;

procedure TTopazList.Sort(AComparator: TTopazListCompare);
begin
  if Empty or not Assigned(AComparator) then exit;

  SortArray(FArray, 0, Length(FArray)-1, AComparator);
end;

procedure TTopazList.Sort(AComparator: TTopazListCompareGlobal);
begin
  if Empty or not Assigned(AComparator) then exit;

  FComp := AComparator;
  SortArray(FArray, 0, Length(FArray)-1, @GlobalComp);
end;

procedure TTopazList.Insert(AIndex: SizeInt; const AItem: T);
var
  i: SizeInt;
begin
  if Empty then begin
    Add(AItem);
    exit;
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
end;

procedure TTopazList.Assign(const AList: TTopazList);
var
  i: SizeInt;
begin
  if not Assigned(AList) or (AList = self) then exit;

  Clear;

  FSize := AList.Count;
  SetLength(FArray, FSize);
  for i := 0 to FSize-1 do
    FArray[i] := AList.FArray[i];
end;

function TTopazList.Empty: Boolean;
begin
  Result := FSize < 1;
end;

procedure TTopazList.Clear;
var
  i: SizeInt;
begin
  if Assigned(FOnElementFree) then begin
    for i := 0 to FSize-1 do
      FOnElementFree(FArray[i]);
  end;

  FSize := 0;
  SetLength(FArray, FSize);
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

function TTopazList.ArrayCopy: TTopazListOfT;
begin
  SetLength(Result, FSize);
  Result := Copy(FArray, 0, FSize);
end;

procedure TTopazList.SetArray(const AArray: TTopazListOfT);
begin
  FSize := Length(AArray);
  SetLength(FArray, FSize);
  FArray := Copy(AArray, 0, FSize);
end;

{ TTopazObjectList }

procedure TTopazObjectList.ElementFree(var AElement: T);
begin
  if Assigned(AElement) then AElement.Free;
end;

constructor TTopazObjectList.Create;
begin
  inherited Create(@ElementFree);
end;

constructor TTopazObjectList.Create(const AArray: TTopazListOfT);
begin
  inherited Create(AArray, @ElementFree);
end;

initialization
  Randomize;

end.

