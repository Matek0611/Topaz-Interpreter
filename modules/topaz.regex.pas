unit Topaz.Regex;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}
{$modeswitch typehelpers}
{$inline on}

interface

uses
  Classes, SysUtils, Math, Character, Topaz.FastContainers, fgl;

const
  REGEX_LF = #$0A; // \n
  REGEX_CR = #$0D; // \r

type

  TRegExChar = UnicodeChar;
  TRegExString = UnicodeString;
  TRegExInt = SizeInt;

  { TRegExStringHelper }

  TRegExStringHelper = type helper for TRegExString
  public
    function Length: TRegExInt; inline;
    function At(const AIndex: TRegExInt): TRegExChar; inline;
  end;

  TRegExFlag = (reNone := 0, reGlobal := 'g', reIgnoreCase := 'i',
    reMultiline := 'm', reRightToLeft := 'r', reDotAll := 's', reExtended := 'x');
  TRegExFlags = set of TRegExFlag;

  { TRegExBuffer }

  generic TRegExBuffer<T> = class(specialize TTopazList<T>)
  public
    function IsSmaller(const A, B: T; const AParams: array of Pointer): Boolean; virtual; abstract;
    function CompareElements(const A, B: T): TValueRelationship; virtual; abstract;

    function Peek(var AElement: T): Boolean;
    function At(AIndex: TRegExInt; ADefault: T = Default(T)): T; inline;
    procedure Restore(const ASize: TRegExInt); inline;

    procedure Sort; overload;
    procedure AddSorted(AElement: T); overload;
    procedure AddSorted(AArray: TTopazListOfT); overload;
  end;

  { TRegExBufferOfInt }

  TRegExBufferOfInt = class(specialize TRegExBuffer<TRegExInt>)
  public
    function IsSmaller(const A, B: TRegExInt; const {%H-}AParams: array of Pointer): Boolean; override;
    function CompareElements(const A, B: TRegExInt): TValueRelationship; override;
  end;

  { TRegExBufferOfChar }

  TRegExBufferOfChar = class(specialize TRegExBuffer<TRegExChar>)
  public
    constructor Create(const AText: TRegExString = ''); overload;

    function IsSmaller(const A, B: TRegExChar; const {%H-}AParams: array of Pointer): Boolean; override;
    function CompareElements(const A, B: TRegExChar): TValueRelationship; override;

    function CompareCaseSensitive(const AText: TRegExString): TRegExInt; inline; overload;
    function CompareCaseSensitive(const ABuffer: TRegExBufferOfChar): TRegExInt; inline; overload;
    function CompareCaseInsensitive(const AText: TRegExString): TRegExInt; inline; overload;
    function CompareCaseInsensitive(const ABuffer: TRegExBufferOfChar): TRegExInt; inline; overload;

    procedure SetString(const AText: TRegExString); inline;
  end;

  { TRegExContext }

  TRegExContext = class
  private
    FCaptureIndex: TRegExBufferOfInt;
    FCaptureStack: TRegExBufferOfInt;
    FCurrentPosition: TRegExInt;
    FFirstPosition: TRegExInt;
    FLastPosition: TRegExInt;
    FLimit: TRegExInt;
    FMatchString: TRegExString;
    FStack: TRegExBufferOfInt;
    FOrder: TRegExInt;
  public
    constructor Create;
    destructor Destroy; override;

    property Stack: TRegExBufferOfInt read FStack;
    property CaptureStack: TRegExBufferOfInt read FCaptureStack;
    property CaptureIndex: TRegExBufferOfInt read FCaptureIndex;

    property MatchString: TRegExString read FMatchString write FMatchString;
    property Limit: TRegExInt read FLimit write FLimit;
    property Order: TRegExInt read FOrder write FOrder;

    property CurrentPosition: TRegExInt read FCurrentPosition write FCurrentPosition;
    property FirstPosition: TRegExInt read FFirstPosition write FFirstPosition;
    property LastPosition: TRegExInt read FLastPosition write FLastPosition;
  end;

  { TRegExContextSnap }

  TRegExContextSnap = packed record
  private
    FCurrentPosition: TRegExInt;
    FStackSize: TRegExInt;
    FCaptureStackSize: TRegExInt;
  public
    constructor Create(const AContext: TRegExContext);

    procedure Restore(const AContext: TRegExContext); inline;

    property CurrentPosition: TRegExInt read FCurrentPosition write FCurrentPosition;
  end;

  { IRegExMatcher }

  IRegExMatcher = interface
    function Match(const AContext: TRegExContext): Boolean;
    function MatchNext(const AContext: TRegExContext): Boolean;
  end;

  { TRegExMatcherAssertion }

  TRegExMatcherAssertion = class(TInterfacedObject, IRegExMatcher)
  private
    FMatcher: IRegExMatcher;
    FPositive: Boolean;
  public
    constructor Create(const AMatcher: IRegExMatcher; const APositive: Boolean = true);

    function Match(const AContext: TRegExContext): Boolean;
    function MatchNext(const AContext: TRegExContext): Boolean;

    property Matcher: IRegExMatcher read FMatcher;
    property Positive: Boolean read FPositive;
  end;

  TRegExMatcherBoundaryKind = (
      bkEdge, // \B, \b
      bkWordStart, // internal
      bkWordEnd, // internal
      bkLineStart, // ^ if not multiline
      bkLineEnd, // $ if not multiline
      bkFileStart, // \A, ^ if multiline
      bkFileEnd, // \z, $ if multiline
      bkFileLineEnd // \Z
    );

  { TRegExMatcherBoundary }

  TRegExMatcherBoundary = class(TInterfacedObject, IRegExMatcher)
  private
    FKind: TRegExMatcherBoundaryKind;
    FPositive: Boolean;
  public
    constructor Create(const AKind: TRegExMatcherBoundaryKind;
      const APositive: Boolean = true);

    function Match(const AContext: TRegExContext): Boolean;
    function MatchNext(const {%H-}AContext: TRegExContext): Boolean;

    property Kind: TRegExMatcherBoundaryKind read FKind;
    property Positive: Boolean read FPositive;
  end;

  { TRegExMatcherAlternative }

  TRegExMatcherAlternative = class(TInterfacedObject, IRegExMatcher)
  private
    FList: TInterfaceList;
  public
    constructor Create;
    destructor Destroy; override;

    function Match(const AContext: TRegExContext): Boolean;
    function MatchNext(const AContext: TRegExContext): Boolean;

    property List: TInterfaceList read FList;
  end;

  //TRegExMatcherList

  { TRegExMatchResult }

  TRegExMatchResult = class
  private
    FResults: TRegExBufferOfInt;
  public
    constructor Create;
    destructor Destroy; override;

    function IsMatched: Boolean;

    function GetStart: TRegExInt;
    function GetEnd: TRegExInt;

    function GetMaxGroupNumber: TRegExInt;
    function GetGroupStart(ANumber: TRegExInt): TRegExInt;
    function GetGroupEnd(ANumber: TRegExInt): TRegExInt;

    property Results: TRegExBufferOfInt read FResults;
  end;

  { TRegExAnalyzer }

  TRegExAnalyzer = class
  public
    constructor Create;
    destructor Destroy; override;

    procedure Clear;
    function NamedGroupNumber(const AName: TRegExBufferOfChar): TRegExInt;
  end;

  function ParseFlag(AValue: TRegExChar): TRegExFlag; inline;
  function ParseFlags(AValue: TRegExString): TRegExFlags;
  function IsWordCharacter(AChar: TRegExChar): Boolean; inline;

implementation

function ParseFlag(AValue: TRegExChar): TRegExFlag;
begin
  if TRegExFlag(AValue) in [reGlobal..reExtended] then
    Result := TRegExFlag(AValue)
  else
    Result := reNone;
end;

function ParseFlags(AValue: TRegExString): TRegExFlags;
var
  c: UnicodeChar;
  f: TRegExFlag;
begin
  Result := [];

  for c in AValue do begin
    f := ParseFlag(c);
    if f <> reNone then
      Result += [f];
  end;
end;

function IsWordCharacter(AChar: TRegExChar): Boolean;
begin
  Result := AChar in ['A'..'Z', 'a'..'z', '0'..'9', '_'];
end;

{ TRegExStringHelper }

function TRegExStringHelper.Length: TRegExInt;
begin
  Result := System.Length(Self);
end;

function TRegExStringHelper.At(const AIndex: TRegExInt): TRegExChar;
begin
  if (AIndex > 0) and (AIndex <= Length) then
    Result := Self[AIndex]
  else
    Result := #0;
end;

{ TRegExBuffer }

function TRegExBuffer.Peek(var AElement: T): Boolean;
begin
  Result := Size > 0;

  if Result then
    AElement := Last;
end;

function TRegExBuffer.At(AIndex: TRegExInt; ADefault: T): T;
begin
  if (AIndex >= 0) and (AIndex < Size) then
    Result := Item[AIndex]
  else
    Result := ADefault;
end;

procedure TRegExBuffer.Restore(const ASize: TRegExInt);
begin
  Resize(ASize, Default(T));
end;

procedure TRegExBuffer.Sort;
begin
  TTopazArraySorter.specialize Sort<T>(FArray, @IsSmaller, []);
end;

procedure TRegExBuffer.AddSorted(AElement: T);
var
  l, r, s: TRegExInt;
begin
  l := 0;
  r := Size - 1;
  s := l + (r - l) div 2;

  while l <= r do begin
    case CompareElements(AElement, Item[s]) of
      -1: r := s - 1;
      1: l := s + 1;
      0: break;
    end;

    s := l + (r - l) div 2;
  end;

  Insert(s, AElement);
end;

procedure TRegExBuffer.AddSorted(AArray: TTopazListOfT);
begin
  Append(AArray);
  Sort;
end;

{ TRegExBufferOfInt }

function TRegExBufferOfInt.IsSmaller(const A, B: TRegExInt;
  const AParams: array of Pointer): Boolean;
begin
  Result := A < B;
end;

function TRegExBufferOfInt.CompareElements(const A, B: TRegExInt): TValueRelationship;
begin
  Result := CompareValue(A, B);
end;

{ TRegExBufferOfChar }

constructor TRegExBufferOfChar.Create(const AText: TRegExString);
begin
  inherited Create([]);

  SetString(AText);
end;

function TRegExBufferOfChar.IsSmaller(const A, B: TRegExChar;
  const AParams: array of Pointer): Boolean;
begin
  Result := A < B;
end;

function TRegExBufferOfChar.CompareElements(const A, B: TRegExChar
  ): TValueRelationship;
var
  v: PtrInt;
begin
  v := UnicodeCompareStr(A, B);

  if v < 0 then
    Result := -1
  else if v > 0 then
    Result := 1
  else
    Result := 0;
end;

function TRegExBufferOfChar.CompareCaseSensitive(const AText: TRegExString
  ): TRegExInt;
var
  i, a, b: SizeInt;
begin
  Result := 0;

  for i := 0 to Count-1 do begin
    a := Ord(At(i));
    b := Ord(AText.At(i));

    if a <> b then
      exit(a - b);
  end;
end;

function TRegExBufferOfChar.CompareCaseSensitive(
  const ABuffer: TRegExBufferOfChar): TRegExInt;
var
  i, a, b: SizeInt;
begin
  Result := 0;

  for i := 0 to Count-1 do begin
    a := Ord(At(i));
    b := Ord(ABuffer.At(i));

    if a <> b then
      exit(a - b);
  end;
end;

function TRegExBufferOfChar.CompareCaseInsensitive(const AText: TRegExString
  ): TRegExInt;
var
  i, a, b: SizeInt;
begin
  Result := 0;

  for i := 0 to Count-1 do begin
    a := Ord(TCharacter.ToUpper(At(i)));
    b := Ord(TCharacter.ToUpper(AText.At(i)));

    if a <> b then
      exit(a - b);
  end;
end;

function TRegExBufferOfChar.CompareCaseInsensitive(
  const ABuffer: TRegExBufferOfChar): TRegExInt;
var
  i, a, b: SizeInt;
begin
  Result := 0;

  for i := 0 to Count-1 do begin
    a := Ord(TCharacter.ToUpper(At(i)));
    b := Ord(TCharacter.ToUpper(ABuffer.At(i)));

    if a <> b then
      exit(a - b);
  end;
end;

procedure TRegExBufferOfChar.SetString(const AText: TRegExString);
begin
  if AText.Length < 1 then begin
    Clear;
    exit;
  end;

  SetLength(FArray, AText.Length);
  Move(AText[1], FArray[0], ByteLength(AText));
end;

{ TRegExContext }

constructor TRegExContext.Create;
begin
  inherited Create;

  FStack := TRegExBufferOfInt.Create();
  FCaptureStack := TRegExBufferOfInt.Create();
  FCaptureIndex := TRegExBufferOfInt.Create();

  FMatchString := '';
  FLimit := 100;
  FOrder := 0;

  FCurrentPosition := 1;
  FFirstPosition := 1;
  FLastPosition := 0;
end;

destructor TRegExContext.Destroy;
begin
  FCaptureIndex.Free;
  FCaptureStack.Free;
  FStack.Free;

  inherited Destroy;
end;

{ TRegExContextSnap }

constructor TRegExContextSnap.Create(const AContext: TRegExContext);
begin
  FCurrentPosition := AContext.FCurrentPosition;
  FStackSize := AContext.FStack.Size;
  FCaptureStackSize := AContext.FCaptureStack.Size;
end;

procedure TRegExContextSnap.Restore(const AContext: TRegExContext);
begin
  AContext.FStack.Restore(FStackSize);
  AContext.FCaptureStack.Restore(FCaptureStackSize);
  AContext.FCurrentPosition := FCurrentPosition;
end;

{ TRegExMatcherAssertion }

constructor TRegExMatcherAssertion.Create(const AMatcher: IRegExMatcher;
  const APositive: Boolean);
begin
  inherited Create;

  FMatcher := AMatcher;
  FPositive := APositive;
end;

function TRegExMatcherAssertion.Match(const AContext: TRegExContext): Boolean;
var
  start, ssize, csize: TRegExInt;
begin
  start := AContext.CurrentPosition;
  ssize := AContext.Stack.Size;
  csize := AContext.CaptureStack.Size;
  Result := FMatcher.Match(AContext);

  if not FPositive then
    Result := not Result;

  AContext.Stack.Restore(ssize);
  AContext.CurrentPosition := start;

  if Result then
    AContext.Stack.Add(csize)
  else
    AContext.CaptureStack.Add(csize);
end;

function TRegExMatcherAssertion.MatchNext(const AContext: TRegExContext
  ): Boolean;
begin
  Result := false;
  AContext.CaptureStack.Restore(AContext.Stack.Pop);
end;

{ TRegExMatcherBoundary }

constructor TRegExMatcherBoundary.Create(
  const AKind: TRegExMatcherBoundaryKind; const APositive: Boolean);
begin
  inherited Create;

  FKind := AKind;
  FPositive := APositive;
end;

function TRegExMatcherBoundary.Match(const AContext: TRegExContext): Boolean;
var
  pos, len: TRegExInt;
  left, right: TRegExChar;
begin
  Result := false;
  pos := AContext.CurrentPosition;
  len := AContext.MatchString.Length;
  left := AContext.MatchString.At(pos - 1);
  right := AContext.MatchString.At(pos);

  case FKind of
    bkEdge: begin
      Result := IsWordCharacter(right);
      if IsWordCharacter(left) then
        Result := not Result;
    end;
    bkWordStart:
      Result := not IsWordCharacter(left) and IsWordCharacter(right);
    bkWordEnd:
      Result := IsWordCharacter(left) and not IsWordCharacter(right);
    bkLineStart:
      Result := (pos <= 1) or (left = REGEX_LF) or ((left = REGEX_CR) and (right = REGEX_LF));
    bkLineEnd:
      Result := (pos > len) or (left = REGEX_CR) or ((left = REGEX_LF) and (right = REGEX_CR));
    bkFileStart:
      Result := pos <= 1;
    bkFileEnd:
      Result := pos > len;
    bkFileLineEnd:
      Result := (pos > len) or ((AContext.MatchString.At(len) = REGEX_LF) and ((pos = len) or ((pos = len-1) and (AContext.MatchString.At(pos) = REGEX_CR))));
  end;

  if not FPositive then
    Result := not Result;
end;

function TRegExMatcherBoundary.MatchNext(const AContext: TRegExContext
  ): Boolean;
begin
  Result := false;
end;

{ TRegExMatcherAlternative }

constructor TRegExMatcherAlternative.Create;
begin
  inherited Create;

  FList := TInterfaceList.Create;
end;

destructor TRegExMatcherAlternative.Destroy;
begin
  FList.Free;

  inherited Destroy;
end;

function TRegExMatcherAlternative.Match(const AContext: TRegExContext): Boolean;
var
  i: TRegExInt;
begin
  Result := false;

  if FList.Count < 1 then
    exit(true);

  for i := 0 to FList.Count-1 do
    if IRegExMatcher(FList[i]).Match(AContext) then begin
      AContext.Stack.Add(i);
      exit(true);
    end;
end;

function TRegExMatcherAlternative.MatchNext(const AContext: TRegExContext
  ): Boolean;
var
  i: TRegExInt = 0;
begin
  Result := false;

  if FList.Count < 1 then exit;

  i := AContext.Stack.Pop;

  if IRegExMatcher(FList[i]).MatchNext(AContext) then begin
    AContext.Stack.Add(i);
    exit(true);
  end;

  for i := i + 1 to FList.Count-1 do
    if IRegExMatcher(FList[i]).Match(AContext) then begin
      AContext.Stack.Add(i);
      exit(true);
    end;
end;

{ TRegExMatchResult }

constructor TRegExMatchResult.Create;
begin
  inherited Create;

  FResults := TRegExBufferOfInt.Create();
end;

destructor TRegExMatchResult.Destroy;
begin
  FResults.Free;

  inherited Destroy;
end;

function TRegExMatchResult.IsMatched: Boolean;
begin
  Result := FResults.At(0) <> 0;
end;

function TRegExMatchResult.GetStart: TRegExInt;
begin
  Result := FResults.At(2, -1);
end;

function TRegExMatchResult.GetEnd: TRegExInt;
begin
  Result := FResults.At(3, -1);
end;

function TRegExMatchResult.GetMaxGroupNumber: TRegExInt;
begin
  Result := FResults.At(1);
end;

function TRegExMatchResult.GetGroupStart(ANumber: TRegExInt): TRegExInt;
begin
  Result := FResults.At(2 + ANumber * 2, -1);
end;

function TRegExMatchResult.GetGroupEnd(ANumber: TRegExInt): TRegExInt;
begin
  Result := FResults.At(2 + ANumber * 2 + 1, -1);
end;

{ TRegExAnalyzer }

constructor TRegExAnalyzer.Create;
begin
  inherited Create;


end;

destructor TRegExAnalyzer.Destroy;
begin


  inherited Destroy;
end;

procedure TRegExAnalyzer.Clear;
begin

end;

function TRegExAnalyzer.NamedGroupNumber(const AName: TRegExBufferOfChar
  ): TRegExInt;
begin

end;

end.

