{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Regular Expressions Engine
}

unit Topaz.Regex;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}
{$modeswitch typehelpers}
{$inline on}
{$ifdef Darwin}
  {$interfaces corba}
{$endif}

interface

uses
  Classes, SysUtils, Math, Character, fgl, Topaz.FastContainers;

const
  REGEX_LF = #$0A; // \n
  REGEX_CR = #$0D; // \r
  REGEX_HTAB = #$09; // \t
  REGEX_VTAB = #$0B; // \v
  REGEX_BREAK = #$0C; // \f

  REGEX_CAPTURE_GROUP_NUMBER = 0;
  REGEX_CAPTURE_GROUP_START = 1;
  REGEX_CAPTURE_GROUP_END = 2;
  REGEX_CAPTURE_GROUP_ORDER = 3;
  REGEX_CAPTURE_SIZE = 4;

  REGEX_ASCII_CLASS_ASCII = [#$00..#$7F];
  REGEX_ASCII_CLASS_CNTRL = [#$00..#$1F, #$7F];
  REGEX_ASCII_CLASS_DIGIT = ['0'..'9'];
  REGEX_ASCII_CLASS_LOWER = ['a'..'z'];
  REGEX_ASCII_CLASS_UPPER = ['A'..'Z'];
  REGEX_ASCII_CLASS_GRAPH = ['!'..'~'];
  REGEX_ASCII_CLASS_PUNCT = ['!'..'/', ':'..'@', '['..'`', '{'..'~'];
  REGEX_ASCII_CLASS_BLANK = [' ', REGEX_HTAB];
  REGEX_ASCII_CLASS_ALPHA = REGEX_ASCII_CLASS_LOWER + REGEX_ASCII_CLASS_UPPER;
  REGEX_ASCII_CLASS_ALNUM = REGEX_ASCII_CLASS_ALPHA + REGEX_ASCII_CLASS_DIGIT;
  REGEX_ASCII_CLASS_WORD = REGEX_ASCII_CLASS_ALNUM + ['_'];
  REGEX_ASCII_CLASS_XDIGIT = ['a'..'f', 'A'..'F'] + REGEX_ASCII_CLASS_DIGIT;
  REGEX_ASCII_CLASS_PRINT = [' '] + REGEX_ASCII_CLASS_GRAPH;
  REGEX_ASCII_CLASS_SPACE = REGEX_ASCII_CLASS_BLANK + [REGEX_LF, REGEX_CR, REGEX_VTAB, REGEX_BREAK];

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

    procedure ChangeBy(const AIndex, AValue: TRegExInt);
  end;

  { TRegExBufferOfChar }

  TRegExBufferOfChar = class(specialize TRegExBuffer<TRegExChar>)
  public
    constructor Create(const AText: TRegExString = ''); overload;

    function IsSmaller(const A, B: TRegExChar; const {%H-}AParams: array of Pointer): Boolean; override;
    function CompareElements(const A, B: TRegExChar): TValueRelationship; override;

    function CompareCaseSensitive(const AText: TRegExString; const AStart: TRegExInt = 1): TRegExInt; inline; overload;
    function CompareCaseSensitive(const ABuffer: TRegExBufferOfChar; const AStart: TRegExInt = 0): TRegExInt; inline; overload;
    function CompareCaseInsensitive(const AText: TRegExString; const AStart: TRegExInt = 1): TRegExInt; inline; overload;
    function CompareCaseInsensitive(const ABuffer: TRegExBufferOfChar; const AStart: TRegExInt = 0): TRegExInt; inline; overload;

    procedure SetString(const AText: TRegExString); inline;
    function AsString: TRegExString; inline;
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

  IRegExMatcher = interface(IUnknown)
    function Match(const AContext: TRegExContext): Boolean;
    function MatchNext(const AContext: TRegExContext): Boolean;
  end;

  { TRegExMatcherNull }

  TRegExMatcherNull = class(TInterfacedObject, IRegExMatcher)
  public
    function Match(const {%H-}AContext: TRegExContext): Boolean;
    function MatchNext(const {%H-}AContext: TRegExContext): Boolean;
  end;

  { TRegExMatcherGlobal }

  TRegExMatcherGlobal = class(TInterfacedObject, IRegExMatcher)
  public
    function Match(const AContext: TRegExContext): Boolean;
    function MatchNext(const {%H-}AContext: TRegExContext): Boolean;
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

  { TRegExMatcherWithList }

  generic TRegExMatcherWithList<T> = class(TInterfacedObject)
  public type
    TREList = class(specialize TFPGInterfacedObjectList<T>);
  protected
    FList: TREList;
  public
    constructor Create;
    destructor Destroy; override;

    property List: TREList read FList;
  end;

  TRegExDefaultMatcherWithList = class(specialize TRegExMatcherWithList<IRegExMatcher>);

  { TRegExMatcherList }

  TRegExMatcherList = class(TRegExDefaultMatcherWithList, IRegExMatcher)
  private
    FIsRightToLeft: Boolean;
  public
    constructor Create(const ARTL: Boolean);

    function Match(const AContext: TRegExContext): Boolean;
    function MatchNext(const AContext: TRegExContext): Boolean;

    property IsRightToLeft: Boolean read FIsRightToLeft;
  end;

  { TRegExMatcherAlternative }

  TRegExMatcherAlternative = class(TRegExDefaultMatcherWithList, IRegExMatcher)
  public
    function Match(const AContext: TRegExContext): Boolean;
    function MatchNext(const AContext: TRegExContext): Boolean;
  end;

  { TRegExMatcherBracket }

  TRegExMatcherBracket = class(TInterfacedObject, IRegExMatcher)
  private
    FBalance: TRegExBufferOfChar;
    FBalancing: TRegExInt;
    FIsRightToLeft: Boolean;
    FName: TRegExBufferOfChar;
    FNumber: TRegExInt;
  public
    constructor Create(const ANumber: TRegExInt; const ARTL: Boolean);
    destructor Destroy; override;

    function Match(const AContext: TRegExContext): Boolean;
    function MatchNext(const AContext: TRegExContext): Boolean;

    property Number: TRegExInt read FNumber;
    property IsRightToLeft: Boolean read FIsRightToLeft;
    property Balancing: TRegExInt read FBalancing write FBalancing;
    property Name: TRegExBufferOfChar read FName;
    property Balance: TRegExBufferOfChar read FBalance;
  end;

  { TRegExMatcherASCIIClass }

  TRegExMatcherASCIIClass = class(TInterfacedObject, IRegExMatcher)
  private
    FClassSet: TSysCharSet;
    FIsRightToLeft: Boolean;
    FNegative: Boolean;
  public
    constructor Create(AClass: TRegExString; const ARTL: Boolean);

    function Match(const AContext: TRegExContext): Boolean;
    function MatchNext(const AContext: TRegExContext): Boolean;

    property IsRightToLeft: Boolean read FIsRightToLeft;
    property Negative: Boolean read FNegative;
    property ClassSet: TSysCharSet read FClassSet;
  end;

  { TRegExMatcherString }

  TRegExMatcherString = class(TInterfacedObject, IRegExMatcher)
  private
    FIsCaseInsensitive: Boolean;
    FIsRightToLeft: Boolean;
    FPattern: TRegExBufferOfChar;
  public
    constructor Create(const APattern: TRegExString; const ARTL, AIgnore: Boolean);
    destructor Destroy; override;

    function Match(const AContext: TRegExContext): Boolean;
    function MatchNext(const AContext: TRegExContext): Boolean;

    property IsRightToLeft: Boolean read FIsRightToLeft;
    property IsCaseInsensitive: Boolean read FIsCaseInsensitive;
    property Pattern: TRegExBufferOfChar read FPattern;
  end;

  { TRegExMatcherRecursiveCall }

  TRegExMatcherRecursiveCall = class(TInterfacedObject, IRegExMatcher)
  private
    FMatcher: IRegExMatcher;
    FName: TRegExBufferOfChar;
    FNumber: TRegExInt;
  public
    constructor Create(const ANumber: TRegExInt = 0);
    destructor Destroy; override;

    function Match(const AContext: TRegExContext): Boolean;
    function MatchNext(const AContext: TRegExContext): Boolean;

    property Number: TRegExInt read FNumber;
    property Name: TRegExBufferOfChar read FName;
    property Matcher: IRegExMatcher read FMatcher write FMatcher;
  end;

  { IRegExMatchResult }

  IRegExMatchResult = interface(IUnknown)
    function IsMatched: Boolean;

    function GetStart: TRegExInt;
    function GetEnd: TRegExInt;

    function GetMaxGroupNumber: TRegExInt;
    function GetGroupStart(const ANumber: TRegExInt): TRegExInt;
    function GetGroupEnd(const ANumber: TRegExInt): TRegExInt;

    function GetData: TRegExBufferOfInt;
    property Data: TRegExBufferOfInt read GetData;
  end;

  { IRegExMatchResults }

  IRegExMatchResults = interface(IUnknown)
    function Count: TRegExInt;
    function Get(const AIndex: TRegExInt): IRegExMatchResult;
  end;

  { TRegExMatchResult }

  TRegExMatchResult = class(TInterfacedObject, IRegExMatchResult)
  private
    FData: TRegExBufferOfInt;

    function GetData: TRegExBufferOfInt;
  public
    constructor Create(const AContext: TRegExContext = nil; const AMax: TRegExInt = -1);
    destructor Destroy; override;

    function IsMatched: Boolean;

    function GetStart: TRegExInt;
    function GetEnd: TRegExInt;

    function GetMaxGroupNumber: TRegExInt;
    function GetGroupStart(const ANumber: TRegExInt): TRegExInt;
    function GetGroupEnd(const ANumber: TRegExInt): TRegExInt;

    property Data: TRegExBufferOfInt read GetData;
  end;

  { TRegExMatchResults }

  TRegExMatchResults = class(specialize TRegExMatcherWithList<IRegExMatchResult>, IRegExMatchResults)
  public
    function Count: TRegExInt;
    function Get(const AIndex: TRegExInt): IRegExMatchResult;
  end;

  { TRegExCharToken }

  TRegExCharToken = bitpacked record
  public
    Value: TRegExChar;
    Fixed: Boolean;
    Position: TRegExInt;
    Length: TRegExInt;
  public
    constructor Create(const AValue: TRegExChar; const AFixed: Boolean = true;
      const APosition: TRegExInt = 0; const ALength: TRegExInt = 0);

    class operator =(A, B: TRegExCharToken): Boolean;
  end;

  { TRegExAnalyzerData }

  TRegExAnalyzerData = packed record
  public
    Previous, Current, Next, AfterNext: TRegExCharToken;
    NextPosition, Charsets: TRegExInt;
    Quoted: Boolean;
    QuoteSet: TSysCharSet;
  public

  end;

  //TRegExAnalyzer

  { TRegExAnalyzer }

  TRegExAnalyzer = class
  private
    FFlags: TRegExFlags;
    FMaxNumber: TRegExInt;
    FPattern: TRegExBufferOfChar;
    FData: TRegExAnalyzerData;
    FRoot: IRegExMatcher;
  public
    constructor Create;
    destructor Destroy; override;

    procedure Clear;
    function NamedGroupNumber(const AName: TRegExString): TRegExInt;

    function Analyze(const APattern: TRegExString; const AFlags: TRegExFlags): IRegExMatcher;

    property Flags: TRegExFlags read FFlags;
    property Root: IRegExMatcher read FRoot;
    property MaxNumber: TRegExInt read FMaxNumber;
  end;

  { IRegEx }

  IRegEx = interface
    function Match(const AText: TRegExString; const AStart: TRegExInt = -1): IRegExMatchResult;
    function MatchAll(const AText: TRegExString; const AStart: TRegExInt = -1): IRegExMatchResults;
    function Find(const ASource: TRegExString; const AStart: TRegExInt = -1): TRegExInt;
    function Test(const AText: TRegExString; const AStart: TRegExInt = -1): Boolean;
    function Replace(const ASource, AReplacement: TRegExString; const ACount: TRegExInt = -1;
      const AStart: TRegExInt = -1): TRegExString;
    function ToString: TRegExString;
  end;

  { TRegEx }

  TRegEx = class(TInterfacedObject, IRegEx)
  private
    FAnalyzer: TRegExAnalyzer;
  protected
    function SetupMatch(const AText: TRegExString; AStart: TRegExInt;
      var AContext: TRegExContext): Boolean;
  public
    constructor Create(const APattern: TRegExString; const AFlags: TRegExFlags = []);
    destructor Destroy; override;

    function Match(const AText: TRegExString; const AStart: TRegExInt = -1): IRegExMatchResult;
    function MatchAll(const AText: TRegExString; const AStart: TRegExInt = -1): IRegExMatchResults;
    function Find(const ASource: TRegExString; const AStart: TRegExInt = -1): TRegExInt;
    function Test(const AText: TRegExString; const AStart: TRegExInt = -1): Boolean;
    function Replace(const ASource, AReplacement: TRegExString; const ACount: TRegExInt = -1;
      const AStart: TRegExInt = -1): TRegExString;
    function ToString: TRegExString; reintroduce;
  end;

  function ParseFlag(const AValue: TRegExChar): TRegExFlag; inline;
  function ParseFlags(const AValue: TRegExString): TRegExFlags;
  function FlagsToString(const AValue: TRegExFlags): TRegExString;
  function IsWordCharacter(const AChar: TRegExChar): Boolean; inline;
  function IsCapture(const AContext: TRegExContext; var AIndex: TRegExInt; const ANumber: TRegExInt): Boolean;

implementation

function ParseFlag(const AValue: TRegExChar): TRegExFlag;
begin
  if TRegExFlag(AValue) in [reGlobal..reExtended] then
    Result := TRegExFlag(AValue)
  else
    Result := reNone;
end;

function ParseFlags(const AValue: TRegExString): TRegExFlags;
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

function FlagsToString(const AValue: TRegExFlags): TRegExString;
var
  f: TRegExFlag;
begin
  Result := '';

  if (AValue = []) or (reNone in AValue) then exit;

  for f in TRegExFlags do
    Result += TRegExChar(Ord(f));
end;

function IsWordCharacter(const AChar: TRegExChar): Boolean;
begin
  Result := AChar in REGEX_ASCII_CLASS_WORD;
end;

function IsCapture(const AContext: TRegExContext; var AIndex: TRegExInt;
  const ANumber: TRegExInt): Boolean;
begin
  Result := false;

  if AIndex >= AContext.CaptureStack.Size then
    AIndex := AContext.CaptureStack.Size - REGEX_CAPTURE_SIZE;

  while AIndex > -1 do begin
    if AContext.CaptureStack[AIndex] = ANumber then
      exit(true);

    AIndex -= REGEX_CAPTURE_SIZE;
  end;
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

procedure TRegExBufferOfInt.ChangeBy(const AIndex, AValue: TRegExInt);
begin
  Self[AIndex] := Self[AIndex] + AValue;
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

function TRegExBufferOfChar.CompareCaseSensitive(const AText: TRegExString;
  const AStart: TRegExInt): TRegExInt;
var
  i, a, b: SizeInt;
begin
  Result := 0;

  for i := 0 to Count-1 do begin
    a := Ord(At(i));
    b := Ord(AText.At(i + AStart));

    if a <> b then
      exit(a - b);
  end;
end;

function TRegExBufferOfChar.CompareCaseSensitive(
  const ABuffer: TRegExBufferOfChar; const AStart: TRegExInt): TRegExInt;
var
  i, a, b: SizeInt;
begin
  Result := 0;

  for i := 0 to Count-1 do begin
    a := Ord(At(i));
    b := Ord(ABuffer.At(i + AStart));

    if a <> b then
      exit(a - b);
  end;
end;

function TRegExBufferOfChar.CompareCaseInsensitive(const AText: TRegExString;
  const AStart: TRegExInt): TRegExInt;
var
  i, a, b: SizeInt;
begin
  Result := 0;

  for i := 0 to Count-1 do begin
    a := Ord(TCharacter.ToUpper(At(i)));
    b := Ord(TCharacter.ToUpper(AText.At(i + AStart)));

    if a <> b then
      exit(a - b);
  end;
end;

function TRegExBufferOfChar.CompareCaseInsensitive(
  const ABuffer: TRegExBufferOfChar; const AStart: TRegExInt): TRegExInt;
var
  i, a, b: SizeInt;
begin
  Result := 0;

  for i := 0 to Count-1 do begin
    a := Ord(TCharacter.ToUpper(At(i)));
    b := Ord(TCharacter.ToUpper(ABuffer.At(i + AStart)));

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

function TRegExBufferOfChar.AsString: TRegExString;
begin
  Result := '';

  if Empty then exit;

  SetLength(Result, Size);
  Move(FArray[0], Result[1], ByteLength(Result));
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

{ TRegExMatcherNull }

function TRegExMatcherNull.Match(const AContext: TRegExContext): Boolean;
begin
  Result := true;
end;

function TRegExMatcherNull.MatchNext(const AContext: TRegExContext): Boolean;
begin
  Result := false;
end;

{ TRegExMatcherGlobal }

function TRegExMatcherGlobal.Match(const AContext: TRegExContext): Boolean;
begin
  Result := AContext.FirstPosition = AContext.CurrentPosition;
end;

function TRegExMatcherGlobal.MatchNext(const AContext: TRegExContext): Boolean;
begin
  Result := false;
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

{ TRegExMatcherWithList }

constructor TRegExMatcherWithList.Create;
begin
  inherited Create;

  FList := TREList.Create;
end;

destructor TRegExMatcherWithList.Destroy;
begin
  FList.Free;

  inherited Destroy;
end;

{ TRegExMatcherList }

constructor TRegExMatcherList.Create(const ARTL: Boolean);
begin
  inherited Create;

  FIsRightToLeft := ARTL;
end;

function TRegExMatcherList.Match(const AContext: TRegExContext): Boolean;
var
  line_start, line_end, step, i: TRegExInt;
  matcher: IRegExMatcher;
begin
  Result := false;

  if FList.Count < 1 then
    exit(true);

  line_start := IfThen(FIsRightToLeft, FList.Count, -1);
  line_end := IfThen(FIsRightToLeft, -1, FList.Count);
  step := IfThen(FIsRightToLeft, -1, 1);

  i := line_start + step;

  while i <> line_end do begin
    if not IRegExMatcher(FList[i]).Match(AContext) then begin
      i -= step;

      while (i <> line_start) and not IRegExMatcher(FList[i]).Match(AContext) do
        i -= step;

      if i = line_start then exit;
    end;

    i += step;
  end;

  Result := true;
end;

function TRegExMatcherList.MatchNext(const AContext: TRegExContext): Boolean;
var
  line_start, line_end, step, i: TRegExInt;
begin
  Result := false;

  if FList.Count < 1 then
    exit(true);

  line_start := IfThen(FIsRightToLeft, FList.Count, -1);
  line_end := IfThen(FIsRightToLeft, -1, FList.Count);
  step := IfThen(FIsRightToLeft, -1, 1);

  i := line_end - step;

  while (i <> line_start) and not IRegExMatcher(FList[i]).Match(AContext) do
    i -= step;

  if i = line_start then exit;

  i += step;

  while i <> line_end do begin
    if not IRegExMatcher(FList[i]).Match(AContext) then begin
      i -= step;

      while (i <> line_start) and not IRegExMatcher(FList[i]).Match(AContext) do
        i -= step;

      if i = line_start then exit;
    end;

    i += step;
  end;

  Result := true;
end;

{ TRegExMatcherAlternative }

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

{ TRegExMatcherBracket }

constructor TRegExMatcherBracket.Create(const ANumber: TRegExInt;
  const ARTL: Boolean);
begin
  inherited Create;

  FName := TRegExBufferOfChar.Create();
  FBalance := TRegExBufferOfChar.Create();

  FNumber := ANumber;
  FIsRightToLeft := ARTL;
  FBalancing := -1;
end;

destructor TRegExMatcherBracket.Destroy;
begin
  FBalance.Free;
  FName.Free;

  inherited Destroy;
end;

function TRegExMatcherBracket.Match(const AContext: TRegExContext): Boolean;
var
  id, bid: TRegExInt;
begin
  Result := false;

  if FNumber < 0 then exit;

  if FIsRightToLeft then begin
    id := AContext.CaptureIndex[FNumber];

    if IsCapture(AContext, id, FNumber) then begin
      if AContext.CaptureStack[id + REGEX_CAPTURE_GROUP_ORDER] < 0 then begin
        AContext.FCaptureStack.ChangeBy(id + REGEX_CAPTURE_GROUP_ORDER, 1);
        exit(true);
      end;

      bid := -1;
      if FBalancing > -1 then begin
        bid := AContext.CaptureIndex[FBalancing];

        if not IsCapture(AContext, bid, FBalancing) then
          exit;
      end;

      AContext.CaptureStack[id + REGEX_CAPTURE_GROUP_END] := AContext.CurrentPosition;
      AContext.CaptureStack[id + REGEX_CAPTURE_GROUP_ORDER] := AContext.Order;

      AContext.FOrder += 1;

      if FBalancing > -1 then begin
        AContext.Stack.Add(bid);

        if bid > -1 then begin
          AContext.CaptureStack[id + REGEX_CAPTURE_GROUP_END] := AContext.CaptureStack[id + REGEX_CAPTURE_GROUP_START];
          AContext.CaptureStack[id + REGEX_CAPTURE_GROUP_START] := AContext.CaptureStack[bid + REGEX_CAPTURE_GROUP_END];

          AContext.CaptureStack[bid + REGEX_CAPTURE_GROUP_NUMBER] := -1;
          bid -= REGEX_CAPTURE_SIZE;
          IsCapture(AContext, bid, FBalancing);
          AContext.CaptureIndex[FBalancing] := bid;
        end;
      end;
    end;
  end else begin
    AContext.CaptureIndex.Resize(FNumber, -1);
    id := AContext.CaptureIndex[FNumber];

    if (AContext.CaptureStack[id + REGEX_CAPTURE_GROUP_END] < 0) and IsCapture(AContext, id, FNumber) then begin
      AContext.CaptureStack.ChangeBy(id + REGEX_CAPTURE_GROUP_ORDER, -1);
      exit(true);
    end;

    if FBalancing > -1 then begin
      bid := AContext.CaptureIndex[FBalancing];

      if (AContext.CaptureStack[bid + REGEX_CAPTURE_GROUP_END] < 0) or not IsCapture(AContext, bid, FBalancing) then exit;
    end;

    AContext.CaptureIndex[FNumber] := AContext.CaptureStack.Size;
    AContext.CaptureStack.Add(FNumber);
    AContext.CaptureStack.Add(AContext.CurrentPosition);
    AContext.CaptureStack.Add(-1);
    AContext.CaptureStack.Add(0);
  end;

  Result := true;
end;

function TRegExMatcherBracket.MatchNext(const AContext: TRegExContext): Boolean;
var
  id, bid: TRegExInt;
begin
  Result := false;
  id := AContext.CaptureIndex[FNumber];

  if not IsCapture(AContext, id, FNumber) then exit;

  if not FIsRightToLeft then begin
    if AContext.CaptureStack[id + REGEX_CAPTURE_GROUP_ORDER] < 0 then begin
      AContext.CaptureStack.ChangeBy(id + REGEX_CAPTURE_GROUP_ORDER, 1);
      exit;
    end;

    AContext.CaptureStack.Restore(AContext.CaptureStack.Size - REGEX_CAPTURE_SIZE);
    IsCapture(AContext, id, FNumber);
    AContext.CaptureIndex[FNumber] := id;
  end else if AContext.CaptureStack[id + REGEX_CAPTURE_GROUP_END] < 1 then
    AContext.CaptureStack.ChangeBy(id + REGEX_CAPTURE_GROUP_ORDER, -1)
  else begin
    if FBalancing > -1 then begin
      bid := -1;
      if not AContext.Stack.Empty then
        bid := AContext.Stack.Pop;

      if bid > -1 then begin
        AContext.CaptureStack[bid] := FBalancing;
        AContext.CaptureIndex[FBalancing] := bid;
      end;
    end;

    AContext.CaptureStack[id + REGEX_CAPTURE_GROUP_END] := -1;
    AContext.CaptureStack[id + REGEX_CAPTURE_GROUP_ORDER] := 0;
  end;
end;

{ TRegExMatcherASCIIClass }

constructor TRegExMatcherASCIIClass.Create(AClass: TRegExString;
  const ARTL: Boolean);
begin
  inherited Create;

  FIsRightToLeft := ARTL;
  FNegative := AClass.At(2) = '^';

  case UnicodeLowerCase(Copy(AClass, IfThen(FNegative, 3, 2), Length(AClass) - IfThen(FNegative, 2, 1))) of
    'alnum': FClassSet := REGEX_ASCII_CLASS_ALNUM;
    'alpha': FClassSet := REGEX_ASCII_CLASS_ALPHA;
    'ascii': FClassSet := REGEX_ASCII_CLASS_ASCII;
    'blank': FClassSet := REGEX_ASCII_CLASS_BLANK;
    'cntrl': FClassSet := REGEX_ASCII_CLASS_CNTRL;
    'digit': FClassSet := REGEX_ASCII_CLASS_DIGIT;
    'graph': FClassSet := REGEX_ASCII_CLASS_GRAPH;
    'lower': FClassSet := REGEX_ASCII_CLASS_LOWER;
    'print': FClassSet := REGEX_ASCII_CLASS_PRINT;
    'punct': FClassSet := REGEX_ASCII_CLASS_PUNCT;
    'space': FClassSet := REGEX_ASCII_CLASS_SPACE;
    'upper': FClassSet := REGEX_ASCII_CLASS_UPPER;
    'word': FClassSet := REGEX_ASCII_CLASS_WORD;
    'xdigit': FClassSet := REGEX_ASCII_CLASS_XDIGIT;
    else FClassSet := [];
  end;
end;

function TRegExMatcherASCIIClass.Match(const AContext: TRegExContext): Boolean;
var
  pos: TRegExInt;
begin
  Result := false;

  if FClassSet = [] then exit;

  pos := AContext.CurrentPosition;
  if FIsRightToLeft then
    Dec(pos);

  if (pos < 1) or (pos > AContext.MatchString.Length) then exit;

  Result := AContext.MatchString.At(pos) in FClassSet;

  if FNegative then
    Result := not Result;

  if not Result then exit;

  if FIsRightToLeft then
    Dec(AContext.FCurrentPosition)
  else
    Inc(AContext.FCurrentPosition);
end;

function TRegExMatcherASCIIClass.MatchNext(const AContext: TRegExContext
  ): Boolean;
begin
  Result := false;

  if FIsRightToLeft then
    Inc(AContext.FCurrentPosition)
  else
    Dec(AContext.FCurrentPosition);
end;

{ TRegExMatcherString }

constructor TRegExMatcherString.Create(const APattern: TRegExString;
  const ARTL, AIgnore: Boolean);
begin
  inherited Create;

  FIsRightToLeft := ARTL;
  FIsCaseInsensitive := AIgnore;
  FPattern := TRegExBufferOfChar.Create(APattern);
end;

destructor TRegExMatcherString.Destroy;
begin
  FPattern.Free;

  inherited Destroy;
end;

function TRegExMatcherString.Match(const AContext: TRegExContext): Boolean;
var
  pos, plen: TRegExInt;
begin
  Result := false;
  pos := AContext.CurrentPosition;
  plen := FPattern.Size;

  if FIsRightToLeft then begin
    if pos - 1 < plen then exit;

    if FIsCaseInsensitive then
      Result := FPattern.CompareCaseInsensitive(AContext.MatchString, pos - plen) <> 0
    else
      Result := FPattern.CompareCaseSensitive(AContext.MatchString, pos - plen) <> 0;

    if Result then
      AContext.FCurrentPosition -= plen;
  end else begin
    if pos + plen - 1 > Length(AContext.MatchString) then exit;

    if FIsCaseInsensitive then
      Result := FPattern.CompareCaseInsensitive(AContext.MatchString, pos) <> 0
    else
      Result := FPattern.CompareCaseSensitive(AContext.MatchString, pos) <> 0;

    if Result then
      AContext.FCurrentPosition += plen;
  end;
end;

function TRegExMatcherString.MatchNext(const AContext: TRegExContext): Boolean;
begin
  Result := false;
  AContext.FCurrentPosition += FPattern.Size * IfThen(FIsRightToLeft, 1, -1);
end;

{ TRegExMatcherRecursiveCall }

constructor TRegExMatcherRecursiveCall.Create(const ANumber: TRegExInt);
begin
  inherited Create;

  FNumber := ANumber;
  FName := TRegExBufferOfChar.Create();
  FMatcher := nil;
end;

destructor TRegExMatcherRecursiveCall.Destroy;
begin
  FName.Free;

  inherited Destroy;
end;

function TRegExMatcherRecursiveCall.Match(const AContext: TRegExContext
  ): Boolean;
begin
  Result := false;

  if not Assigned(FMatcher) then
    exit(true);

  if AContext.Limit <= 0 then exit;

  Dec(AContext.FLimit);
  Result := FMatcher.Match(AContext);
  Inc(AContext.FLimit);
end;

function TRegExMatcherRecursiveCall.MatchNext(const AContext: TRegExContext
  ): Boolean;
begin
  Result := false;

  if Assigned(FMatcher) then
    Result := FMatcher.MatchNext(AContext);
end;

{ TRegExMatchResult }

function TRegExMatchResult.GetData: TRegExBufferOfInt;
begin
  Result := FData;
end;

constructor TRegExMatchResult.Create(const AContext: TRegExContext;
  const AMax: TRegExInt);
var
  i, id, p1, p2: TRegExInt;
begin
  inherited Create;

  FData := TRegExBufferOfInt.Create();

  if not Assigned(AContext) then exit;

  FData.Resize(AMax * 2 + 3, -1);
  FData[0] := 1;
  FData[1] := AMax;

  for i := 0 to AMax do begin
    id := AContext.CaptureIndex[i];

    if not IsCapture(AContext, id, i) then continue;

    p1 := AContext.CaptureStack[id + REGEX_CAPTURE_GROUP_START];
    p2 := AContext.CaptureStack[id + REGEX_CAPTURE_GROUP_END];

    FData[i * 2 + 2] := Min(p1, p2);
    FData[i * 2 + 3] := Max(p1, p2);
  end;
end;

destructor TRegExMatchResult.Destroy;
begin
  FData.Free;

  inherited Destroy;
end;

function TRegExMatchResult.IsMatched: Boolean;
begin
  Result := FData.At(0) <> 0;
end;

function TRegExMatchResult.GetStart: TRegExInt;
begin
  Result := FData.At(2, 0);
end;

function TRegExMatchResult.GetEnd: TRegExInt;
begin
  Result := FData.At(3, 0);
end;

function TRegExMatchResult.GetMaxGroupNumber: TRegExInt;
begin
  Result := FData.At(1);
end;

function TRegExMatchResult.GetGroupStart(const ANumber: TRegExInt): TRegExInt;
begin
  Result := FData.At(2 + ANumber * 2, -1);
end;

function TRegExMatchResult.GetGroupEnd(const ANumber: TRegExInt): TRegExInt;
begin
  Result := FData.At(2 + ANumber * 2 + 1, -1);
end;

{ TRegExMatchResults }

function TRegExMatchResults.Count: TRegExInt;
begin
  Result := FList.Count;
end;

function TRegExMatchResults.Get(const AIndex: TRegExInt): IRegExMatchResult;
begin
  if (AIndex < 0) or (AIndex >= FList.Count) then
    Result := nil
  else
    Result := IRegExMatchResult(FList[AIndex]);
end;

{ TRegExCharToken }

constructor TRegExCharToken.Create(const AValue: TRegExChar;
  const AFixed: Boolean; const APosition: TRegExInt; const ALength: TRegExInt);
begin
  Value := AValue;
  Fixed := AFixed;
  Position := APosition;
  Length := ALength;
end;

class operator TRegExCharToken.=(A, B: TRegExCharToken): Boolean;
begin
  Result := (A.Value = B.Value) and (A.Fixed = B.Fixed);
end;

{ TRegExAnalyzer }

constructor TRegExAnalyzer.Create;
begin
  inherited Create;

  FPattern := TRegExBufferOfChar.Create();
end;

destructor TRegExAnalyzer.Destroy;
begin
  FPattern.Free;

  inherited Destroy;
end;

procedure TRegExAnalyzer.Clear;
begin

end;

function TRegExAnalyzer.NamedGroupNumber(const AName: TRegExString): TRegExInt;
begin

end;

function TRegExAnalyzer.Analyze(const APattern: TRegExString;
  const AFlags: TRegExFlags): IRegExMatcher;
begin
  FPattern.SetString(APattern);
  FFlags := AFlags;


end;

{ TRegEx }

function TRegEx.SetupMatch(const AText: TRegExString; AStart: TRegExInt;
  var AContext: TRegExContext): Boolean;
begin
  Result := false;
  if not Assigned(FAnalyzer.FRoot) then exit;

  AContext.MatchString := AText;

  if AStart >= 0 then begin
    if AStart > Length(AText) then
      AStart := Length(AText) + IfThen(reRightToLeft in FAnalyzer.FFlags, 0, 1);

    AContext.FirstPosition := AStart;
    AContext.CurrentPosition := AStart;
  end else begin
    if reRightToLeft in FAnalyzer.FFlags then begin
      AContext.FirstPosition := Length(AText);
      AContext.CurrentPosition := Length(AText);
    end else begin
      AContext.FirstPosition := 1;
      AContext.CurrentPosition := 1;
    end;
  end;

  Result := true;
end;

constructor TRegEx.Create(const APattern: TRegExString;
  const AFlags: TRegExFlags);
begin
  inherited Create;

  FAnalyzer := TRegExAnalyzer.Create;
  FAnalyzer.Analyze(APattern, AFlags);
end;

destructor TRegEx.Destroy;
begin
  FAnalyzer.Free;

  inherited Destroy;
end;

function TRegEx.Match(const AText: TRegExString; const AStart: TRegExInt
  ): IRegExMatchResult;
var
  ctx: TRegExContext;
  step, epos: TRegExInt;
begin
  Result := nil;

  ctx := TRegExContext.Create;
  try
    if not SetupMatch(AText, AStart, ctx) then
      exit;

    if reRightToLeft in FAnalyzer.FFlags then begin
      step := -1;
      epos := 0;
    end else begin
      step := 1;
      epos := Length(AText) + 1;
    end;

    while ctx.CurrentPosition <> epos do begin
      ctx.CaptureIndex.Resize(FAnalyzer.MaxNumber, -1);
      ctx.CaptureIndex[0] := 0;
      ctx.CaptureIndex.Add(0);
      ctx.CaptureIndex.Add(ctx.CurrentPosition);
      ctx.CaptureIndex.Add(-1);
      ctx.CaptureIndex.Add(-1);

      if FAnalyzer.FRoot.Match(ctx) then begin
        ctx.CaptureStack[2] := ctx.CurrentPosition;

        if ctx.CaptureStack[1] = ctx.CurrentPosition then
          ctx.FCurrentPosition += step;

        ctx.LastPosition := ctx.FirstPosition;
        ctx.FirstPosition := ctx.CurrentPosition;

        exit(TRegExMatchResult.Create(ctx, FAnalyzer.MaxNumber));
      end else ctx.FCurrentPosition += step;
    end;
  finally
    ctx.Free;
  end;
end;

function TRegEx.MatchAll(const AText: TRegExString; const AStart: TRegExInt
  ): IRegExMatchResults;
var
  res: TRegExMatchResults;
  m: IRegExMatchResult;
  last: TRegExInt = -1;

  function GetMatchResult: Boolean; inline;
  begin
    m := Match(AText, last);
    Result := Assigned(m) and m.IsMatched;
  end;

begin
  res := TRegExMatchResults.Create;
  Result := res;

  try
    while GetMatchResult do begin
      res.FList.Add(m);
      last := m.GetEnd;
    end;
  except
    res.Free;
    Result := nil;
  end;
end;

function TRegEx.Find(const ASource: TRegExString; const AStart: TRegExInt
  ): TRegExInt;
var
  m: IRegExMatchResult;
begin
  Result := 0;

  try
    m := Match(ASource, AStart);

    if Assigned(m) and m.IsMatched then
      Result := m.GetStart;
  except
    Result := 0;
  end;
end;

function TRegEx.Test(const AText: TRegExString; const AStart: TRegExInt
  ): Boolean;
begin
  Result := Find(AText, AStart) > 0;
end;

function TRegEx.Replace(const ASource, AReplacement: TRegExString;
  const ACount: TRegExInt; const AStart: TRegExInt): TRegExString;
begin
  Result := '';


end;

function TRegEx.ToString: TRegExString;
begin
  Result := '/' + FAnalyzer.FPattern.AsString + '/' + FlagsToString(FAnalyzer.Flags);
end;

end.

