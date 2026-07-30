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

interface

uses
  Classes, SysUtils, Math, Character,
  Topaz.FastContainers, Topaz.SourceUtils;

const
  REGEX_LF = #$0A; // \n
  REGEX_CR = #$0D; // \r
  REGEX_HTAB = #$09; // \t
  REGEX_VTAB = #$0B; // \v
  REGEX_BREAK = #$0C; // \f

type

  TRegExChar = UnicodeChar;
  TRegExString = UnicodeString;
  TRegExInt = SizeInt;
  TRegExUInt = SizeUInt;
  TRegExStrings = array of TRegExString;

  { TRegExRange }

  TRegExRange = record
  public
    Starts, Ends: TRegExChar;
  public
    constructor Create(AStarts, AEnds: TRegExChar);

    class operator = (A, B: TRegExRange): Boolean;
  end;

  TRegExRanges = class(specialize TTopazList<TRegExRange>);
  TRegExRangeArray = array of TRegExRange;

const
  REGEX_RANGE_ASCII: TRegExRangeArray = ((Starts: #$00; Ends: #$7F));
  REGEX_RANGE_CNTRL: TRegExRangeArray = (
    (Starts: #$00; Ends: #$1F),
    (Starts: #$7F; Ends: #$7F)
  );
  REGEX_RANGE_DIGITS: TRegExRangeArray = ((Starts: '0'; Ends: '9'));
  REGEX_RANGE_LOWER: TRegExRangeArray = ((Starts: 'a'; Ends: 'z'));
  REGEX_RANGE_UPPER: TRegExRangeArray = ((Starts: 'A'; Ends: 'Z'));
  REGEX_RANGE_GRAPH: TRegExRangeArray = ((Starts: '!'; Ends: '~'));
  REGEX_RANGE_PUNCT: TRegExRangeArray = (
    (Starts: '!'; Ends: '/'),
    (Starts: ':'; Ends: '@'),
    (Starts: '['; Ends: '`'),
    (Starts: '{'; Ends: '~')
  );
  REGEX_RANGE_BLANK: TRegExRangeArray = (
    (Starts: ' '; Ends: ' '),
    (Starts: REGEX_HTAB; Ends: REGEX_HTAB)
  );
  REGEX_RANGE_ALPHA: TRegExRangeArray = (
    (Starts: 'a'; Ends: 'z'),
    (Starts: 'A'; Ends: 'Z')
  );
  REGEX_RANGE_ALNUM: TRegExRangeArray = (
    (Starts: 'a'; Ends: 'z'),
    (Starts: 'A'; Ends: 'Z'),
    (Starts: '0'; Ends: '9')
  );
  REGEX_RANGE_WORD: TRegExRangeArray = (
    (Starts: 'a'; Ends: 'z'),
    (Starts: 'A'; Ends: 'Z'),
    (Starts: '0'; Ends: '9'),
    (Starts: '_'; Ends: '_')
  );
  REGEX_RANGE_XDIGIT: TRegExRangeArray = (
    (Starts: 'a'; Ends: 'f'),
    (Starts: 'A'; Ends: 'F'),
    (Starts: '0'; Ends: '9')
  );
  REGEX_RANGE_PRINT: TRegExRangeArray = (
    (Starts: '!'; Ends: '~'),
    (Starts: ' '; Ends: ' ')
  );
  REGEX_RANGE_SPACE: TRegExRangeArray = (
    (Starts: ' '; Ends: ' '),
    (Starts: REGEX_HTAB; Ends: REGEX_HTAB),
    (Starts: REGEX_VTAB; Ends: REGEX_VTAB),
    (Starts: REGEX_BREAK; Ends: REGEX_BREAK),
    (Starts: REGEX_LF; Ends: REGEX_LF),
    (Starts: REGEX_CR; Ends: REGEX_CR)
  );

type

  { TRegExNode }

  TRegExNode = class(TObject);

  TRegExNodes = class(specialize TTopazObjectList<TRegExNode>);
  TRegExNodeArray = array of TRegExNode;

  { TRegExEmptyNode }

  TRegExEmptyNode = class(TRegExNode);

  { TRegExAnyNode }

  TRegExAnyNode = class(TRegExNode);

  { TRegExStartNode }

  TRegExStartNode = class(TRegExNode);

  { TRegExEndNode }

  TRegExEndNode = class(TRegExNode);

  { TRegExParentNode }

  TRegExParentNode = class(TRegExNode)
  private
    FSubnode: TRegExNode;
  public
    constructor Create; virtual; reintroduce;
    destructor Destroy; override;

    property Subnode: TRegExNode read FSubnode write FSubnode;
  end;

  { TRegExGroupNode }

  TRegExGroupNode = class(TRegExParentNode)
  private
    FCapture: TRegExInt;
  public
    constructor Create(ASubnode: TRegExNode; ACapture: TRegExInt); reintroduce;

    property Capture: TRegExInt read FCapture write FCapture;
  end;

  { TRegExGreedyNode }

  TRegExGreedyNode = class(TRegExParentNode)
  private
    FGreedy: Boolean;
  public
    constructor Create(AGreedy: Boolean; ASubnode: TRegExNode); reintroduce;

    property Greedy: Boolean read FGreedy write FGreedy;
  end;

  { TRegExPlusNode }

  TRegExPlusNode = class(TRegExGreedyNode);

  { TRegExStarNode }

  TRegExStarNode = class(TRegExGreedyNode);

  { TRegExQuestionNode }

  TRegExQuestionNode = class(TRegExGreedyNode);

  { TRegExRepeatNode }

  TRegExRepeatNode = class(TRegExGreedyNode)
  private
    FMax: TRegExInt;
    FMin: TRegExInt;
  public
    constructor Create(AGreedy: Boolean; ASubnode: TRegExNode;
      AMin, AMax: TRegExInt); reintroduce;

    property Min: TRegExInt read FMin write FMin;
    property Max: TRegExInt read FMax write FMax;
  end;

  { TRegExNegateNode }

  TRegExNegateNode = class(TRegExNode)
  private
    FNegate: Boolean;
  public
    constructor Create(ANegate: Boolean = False); virtual; reintroduce;

    property Negate: Boolean read FNegate write FNegate;
  end;

  { TRegExLiteralNode }

  TRegExLiteralNode = class(TRegExNode)
  private
    FFolds: Boolean;
    FValue: TRegExChar;
  public
    constructor Create(AValue: TRegExChar; AFolds: Boolean = False); reintroduce;

    property Value: TRegExChar read FValue write FValue;
    property Folds: Boolean read FFolds write FFolds;
  end;

  { TRegExConcatNode }

  TRegExConcatNode = class(TRegExNode)
  private
    FSubnodes: TRegExNodes;
  public
    constructor Create(ASubnodes: TRegExNodeArray = nil); reintroduce;
    destructor Destroy; override;

    property Subnodes: TRegExNodes read FSubnodes;
  end;

  { TRegExAltNode }

  TRegExAltNode = class(TRegExNode)
  private
    FLeft: TRegExNode;
    FRight: TRegExNode;
  public
    constructor Create(ALeft, ARight: TRegExNode); reintroduce;
    destructor Destroy; override;

    property Left: TRegExNode read FLeft write FLeft;
    property Right: TRegExNode read FRight write FRight;
  end;

  { TRegExWordBoundsNode }

  TRegExWordBoundsNode = class(TRegExNegateNode);

  { TRegExClassNode }

  TRegExClassNode = class(TRegExNegateNode)
  private
    FFolds: Boolean;
    FRanges: TRegExRanges;
  public
    constructor Create(ARanges: TRegExRangeArray; ANegate: Boolean = False); reintroduce;
    destructor Destroy; override;

    property Ranges: TRegExRanges read FRanges;
    property Folds: Boolean read FFolds write FFolds;
  end;

  TRegExOperation = (
    opAny,
    opStart,
    opEnd,
    opChar,
    opJump,
    opSplit,
    opSave,
    opWordBounds,
    opClass,
    opMatch
  );

  { TRegExInstruction }

  TRegExInstruction = record
  public
    Operation: TRegExOperation;
    Symbol: TRegExChar;
    X, Y: TRegExInt;
    Size: TRegExInt;
    Negate, Folds: Boolean;
    Ranges: TRegExRangeArray;
  public
    constructor Create(AOperation: TRegExOperation; ASize: TRegExInt = 0;
      ANegate: Boolean = False; AFolds: Boolean = False;
      ARanges: TRegExRangeArray = nil; AX: TRegExInt = 0; AY: TRegExInt = 0;
      ASymbol: TRegExChar = #0);

    class operator = (A, B: TRegExInstruction): Boolean;
  end;

  TRegExInstructions = class(specialize TTopazList<TRegExInstruction>);

  TRegEx = class;

  { TRegExParser }

  TRegExParser = record
  strict private
    FCaps: TRegExInt;
    FFolds: Boolean;
    FNames: TRegExStrings;
    FPosition: TRegExInt;
    FSource: TRegExString;
  private
    function NewCaptureGroup(AName: TRegExString = ''): TRegExInt;
    function IsGreedy: Boolean;
    function GetNumber: TRegExInt;
    function WithOccurence(out AMin, AMax: TRegExInt): Boolean;
    function GetEscapeRanges: TRegExRangeArray;

    function ParseAlt: TRegExNode;
    function ParseConcat: TRegExNode;
    function ParseEscape: TRegExNode;
    function ParseBase: TRegExNode;
    function ParseRepeat: TRegExNode;
    function ParseGroup: TRegExNode;
    function ParseGroupFlag: TRegExNode;
    function ParseClass: TRegExNode;
  public
    procedure Init;

    function Parse(APattern: TRegExString; constref ARegEx: TRegEx): Boolean;

    function Peek: TRegExChar;
    function Next: TRegExChar;
    function Check(AChar: TRegExChar): Boolean;
    function IsEOF: Boolean;

    property Source: TRegExString read FSource;
    property Position: TRegExInt read FPosition;
    property Caps: TRegExInt read FCaps;
    property Folds: Boolean read FFolds;
    property Names: TRegExStrings read FNames;
  end;

  { TRegExSubmatches }

  TRegExSubmatches = array of record
    Name, Value: TRegExString;
  end;

  { TRegExTask }

  TRegExTask = record
    Count: SizeInt;
    Captures: TSizeIntArray;
  end;

  { TRegExTasks }

  TRegExTasks = record
  public
    Elements: array of TRegExTask;
    Seen: TSizeIntArray;
    Counter: SizeInt;
  public
    constructor Create(ASize: SizeInt);

    procedure Clear;
  end;

  { TRegEx }

  TRegEx = class
  private
    FCapture: TRegExInt;
    FExpression: TRegExString;
    FInstructions: TRegExInstructions;
    FNames: TRegExStrings;
    FRoot: TRegExNode;
  protected
    function Count: TRegExInt;
    procedure Splits(APosition: TRegExInt; AGreedy: Boolean; AX, AY: TRegExInt);

    procedure EmitInstructions;

    function Emit(AInstruction: TRegExInstruction): TRegExInt;
    procedure EmitNode(ANode: TRegExNode);
    procedure EmitStar(AGreedy: Boolean; ASubnode: TRegExNode);
    procedure EmitRepeat(ARepeat: TRegExRepeatNode);
    procedure EmitConcat(AConcat: TRegExConcatNode);
    procedure EmitPlus(APlus: TRegExPlusNode);
    procedure EmitQuestion(AQuestion: TRegExQuestionNode);
    procedure EmitAlt(AAlt: TRegExAltNode);
    procedure EmitGroup(AGroup: TRegExGroupNode);
  public
    constructor Create(const AExpression: TRegExString);
    destructor Destroy; override;

    function Compile(APattern: TRegExString = ''): Boolean;
    function Search(AText: TRegExString; AStart: SizeInt): TSizeIntArray;
    function Match(AText: TRegExString): Boolean;
    function Submatch(AText: TRegExString; out AResult: TRegExSubmatches): Boolean;
    function Replace(AText, AReplacement: TRegExString): TRegExString;

    property Expression: TRegExString read FExpression;
    property Names: TRegExStrings read FNames;
    property Instructions: TRegExInstructions read FInstructions;
    property Root: TRegExNode read FRoot;
    property Capture: TRegExInt read FCapture;
  end;

implementation

{ TRegExRange }

constructor TRegExRange.Create(AStarts, AEnds: TRegExChar);
begin
  Starts := AStarts;
  Ends := AEnds;
end;

class operator TRegExRange. = (A, B: TRegExRange): Boolean;
begin
  Result := (A.Starts = B.Starts) and (A.Ends = B.Ends);
end;

{ TRegExParentNode }

constructor TRegExParentNode.Create;
begin
  inherited Create;

  FSubnode := nil;
end;

destructor TRegExParentNode.Destroy;
begin
  if Assigned(FSubnode) then
    FSubnode.Free;

  inherited Destroy;
end;

{ TRegExGroupNode }

constructor TRegExGroupNode.Create(ASubnode: TRegExNode; ACapture: TRegExInt);
begin
  inherited Create;

  FSubnode := ASubnode;
  FCapture := ACapture;
end;

{ TRegExGreedyNode }

constructor TRegExGreedyNode.Create(AGreedy: Boolean; ASubnode: TRegExNode);
begin
  inherited Create;

  FGreedy := AGreedy;
  FSubnode := ASubnode;
end;

{ TRegExRepeatNode }

constructor TRegExRepeatNode.Create(AGreedy: Boolean; ASubnode: TRegExNode;
  AMin, AMax: TRegExInt);
begin
  inherited Create(AGreedy, ASubnode);

  FMin := AMin;
  FMax := AMax;
end;

{ TRegExNegateNode }

constructor TRegExNegateNode.Create(ANegate: Boolean);
begin
  inherited Create;

  FNegate := ANegate;
end;

{ TRegExLiteralNode }

constructor TRegExLiteralNode.Create(AValue: TRegExChar; AFolds: Boolean);
begin
  inherited Create;

  FValue := AValue;
  FFolds := AFolds;
end;

{ TRegExConcatNode }

constructor TRegExConcatNode.Create(ASubnodes: TRegExNodeArray);
begin
  inherited Create;

  FSubnodes := TRegExNodes.Create(ASubnodes);
end;

destructor TRegExConcatNode.Destroy;
begin
  FSubnodes.Free;

  inherited Destroy;
end;

{ TRegExAltNode }

constructor TRegExAltNode.Create(ALeft, ARight: TRegExNode);
begin
  inherited Create;

  FLeft := ALeft;
  FRight := ARight;
end;

destructor TRegExAltNode.Destroy;
begin
  if Assigned(FLeft) then
    FLeft.Free;

  if Assigned(FRight) then
    FRight.Free;

  inherited Destroy;
end;

{ TRegExClassNode }

constructor TRegExClassNode.Create(ARanges: TRegExRangeArray; ANegate: Boolean);
begin
  inherited Create(ANegate);

  FFolds := False;
  FRanges := TRegExRanges.Create(ARanges);
end;

destructor TRegExClassNode.Destroy;
begin
  FRanges.Free;

  inherited Destroy;
end;

{ TRegExInstruction }

constructor TRegExInstruction.Create(AOperation: TRegExOperation;
  ASize: TRegExInt; ANegate: Boolean; AFolds: Boolean;
  ARanges: TRegExRangeArray; AX: TRegExInt; AY: TRegExInt; ASymbol: TRegExChar);
begin
  Operation := AOperation;
  Size := ASize;
  Negate := ANegate;
  Folds := AFolds;
  Ranges := ARanges;
  X := AX;
  Y := AY;
  Symbol := ASymbol;
end;

class operator TRegExInstruction. = (A, B: TRegExInstruction): Boolean;
begin
  Result := (A.Operation = B.Operation) and (A.Symbol = B.Symbol)
    and (A.X = B.X) and (A.Y = B.Y) and (A.Size = B.Size)
    and (A.Negate = B.Negate) and (A.Folds = B.Folds);
end;

{ TRegExParser }

function TRegExParser.NewCaptureGroup(AName: TRegExString): TRegExInt;
begin
  Inc(FCaps);

  if Length(FNames) < FCaps then
    SetLength(FNames, FCaps);

  FNames[FCaps] := AName;
  Result := FCaps;
end;

function TRegExParser.IsGreedy: Boolean;
begin
  Result := Check('?');
end;

function TRegExParser.GetNumber: TRegExInt;
var
  Mul: TRegExUInt = 1;
  Parsed: Boolean = False;
begin
  Result := 0;

  while not IsEOF and TCharacter.IsNumber(FSource, FPosition) do begin
    Result := Trunc(TCharacter.GetNumericValue(FSource, FPosition)) * Mul;
    Mul *= 10;
    Inc(FPosition);
  end;

  if not Parsed then
    Result := -1;
end;

function TRegExParser.WithOccurence(out AMin, AMax: TRegExInt): Boolean;
var
  Start: TRegExInt;
begin
  Result := False;
  Start := FPosition;
  AMin := 0;
  AMax := 0;

  AMin := GetNumber;
  AMax := AMin;
  if AMin = -1 then
    exit;

  if Check(',') then
    AMax := GetNumber;

  if Peek <> '}' then begin
    FPosition := Start;
    exit;
  end;

  Next;
  if (AMax > -1) and (AMin > AMax) then
    specialize Swap<TRegExInt>(AMin, AMax);

  Result := True;
end;

function TRegExParser.GetEscapeRanges: TRegExRangeArray;
var
  C: TRegExChar;
begin
  Result := nil;

  if IsEOF then
    exit;

  C := Next;
  case C of
    'n':
      Result := TRegExRangeArray.Create(TRegExRange.Create(REGEX_LF, REGEX_LF));
    't':
      Result := TRegExRangeArray.Create(TRegExRange.Create(REGEX_HTAB, REGEX_HTAB));
    'r':
      Result := TRegExRangeArray.Create(TRegExRange.Create(REGEX_CR, REGEX_CR));
    'f':
      Result := TRegExRangeArray.Create(TRegExRange.Create(REGEX_BREAK, REGEX_BREAK));
    'v':
      Result := TRegExRangeArray.Create(TRegExRange.Create(REGEX_VTAB, REGEX_VTAB));
    's':
      Result := REGEX_RANGE_SPACE;
    'd':
      Result := REGEX_RANGE_DIGITS;
    'w':
      Result := REGEX_RANGE_WORD;
    else
      Result := TRegExRangeArray.Create(TRegExRange.Create(C, C));
  end;
end;

function TRegExParser.ParseAlt: TRegExNode;
var
  Left, Right: TRegExNode;
begin
  Result := nil;
  Left := ParseConcat;

  while Check('|') do begin
    Right := ParseConcat;
    Left := TRegExAltNode.Create(Left, Right);
  end;

  Result := Left;
end;

function TRegExParser.ParseConcat: TRegExNode;
var
  Subs: TRegExNodeArray = nil;
begin
  Result := nil;

  while not IsEOF do begin
    if Peek in [#0, ')', '|'] then
      case Length(Subs) of
        0:
          exit(TRegExEmptyNode.Create);
        1:
          exit(Subs[0]);
        else
          exit(TRegExConcatNode.Create(Subs));
      end;

    Insert(ParseRepeat, Subs, Length(Subs));
  end;
end;

function TRegExParser.ParseEscape: TRegExNode;
var
  C: TRegExChar;
begin
  Result := nil;

  if IsEOF then
    exit;

  C := Next;
  case C of
    'n':
      Result := TRegExLiteralNode.Create(REGEX_LF);
    't':
      Result := TRegExLiteralNode.Create(REGEX_HTAB);
    'r':
      Result := TRegExLiteralNode.Create(REGEX_CR);
    'f':
      Result := TRegExLiteralNode.Create(REGEX_BREAK);
    'v':
      Result := TRegExLiteralNode.Create(REGEX_VTAB);
    'b', 'B':
      Result := TRegExWordBoundsNode.Create(C = 'B');
    's', 'S':
      Result := TRegExClassNode.Create(REGEX_RANGE_SPACE, C = 'S');
    'd', 'D':
      Result := TRegExClassNode.Create(REGEX_RANGE_DIGITS, C = 'D');
    'w', 'W':
      Result := TRegExClassNode.Create(REGEX_RANGE_WORD, C = 'W');
    else Result := TRegExLiteralNode.Create(C, FFolds);
  end;
end;

function TRegExParser.ParseBase: TRegExNode;
var
  C: TRegExChar;
begin
  Result := nil;

  if IsEOF then
    exit;

  C := Peek;
  case C of
    '.': begin
      Next;
      exit(TRegExAnyNode.Create);
    end;
    '^': begin
      Next;
      exit(TRegExStartNode.Create);
    end;
    '$': begin
      Next;
      exit(TRegExEndNode.Create);
    end;
    '\':
      exit(ParseEscape);
    '(':
      exit(ParseGroup);
    '[':
      exit(ParseClass);
    '+', '*', '?', ')':
      exit;
    else begin
      Next;
      exit(TRegExLiteralNode.Create(C, FFolds));
    end;
  end;
end;

function TRegExParser.ParseRepeat: TRegExNode;
var
  Base: TRegExNode;
  Mn, Mx: TRegExInt;
begin
  Result := nil;
  Base := ParseBase;

  if not Assigned(Base) then
    exit;

  while True do
    case Peek of
      '+': begin
        Next;
        Base := TRegExPlusNode.Create(IsGreedy, Base);
      end;
      '*': begin
        Next;
        Base := TRegExStarNode.Create(IsGreedy, Base);
      end;
      '?': begin
        Next;
        Base := TRegExQuestionNode.Create(IsGreedy, Base);
      end;
      '{':
        if WithOccurence(Mn, Mx) then
          Base := TRegExRepeatNode.Create(IsGreedy, Base, Mn, Mx)
        else
          exit(Base);
      else exit(Base);
    end;
end;

function TRegExParser.ParseGroup: TRegExNode;
var
  Capturing: Boolean = True;
  SavedFold: Boolean;
  Name: TRegExString = '';
  Index: TRegExInt = 0;
  Sub: TRegExNode;
begin
  Result := nil;
  Next;

  if Peek = '?' then begin
    Next;
    case Peek of
      ':': begin
        Next;
        Capturing := False;
      end;
      'i':
        exit(ParseGroupFlag);
      '<': begin
        Next;
        while not IsEOF and (Peek <> '>') do
          Inc(FPosition);

        if Name = '' then
          exit;
        Next;
      end;
      else exit;
    end;
  end;

  if Capturing then
    Index := NewCaptureGroup(Name);

  SavedFold := FFolds;
  Sub := ParseAlt;
  FFolds := SavedFold;

  if Peek <> ')' then begin
    if Assigned(Sub) then
      Sub.Free;
    exit;
  end;

  Next;
  Result := TRegExGroupNode.Create(Sub, Index);
end;

function TRegExParser.ParseGroupFlag: TRegExNode;
var
  SavedFold: Boolean;
  Sub: TRegExNode;
begin
  Result := nil;
  Next;

  case Peek of
    ')': begin
      Next;
      FFolds := True;
      Result := TRegExEmptyNode.Create;
    end;
    ':': begin
      Next;
      SavedFold := FFolds;
      FFolds := True;
      Sub := ParseAlt;
      FFolds := SavedFold;

      if Peek <> ')' then begin
        if Assigned(Sub) then
          Sub.Free;
        exit;
      end;

      Next;
      Result := TRegExGroupNode.Create(Sub, 0);
    end;
  end;
end;

function TRegExParser.ParseClass: TRegExNode;
var
  Cls: TRegExClassNode absolute Result;
  First: Boolean = True;
  C: TRegExChar;
  Starts, Ends: TRegExChar;
  Name: TRegExString = '';
  Ranges: TRegExRangeArray;
begin
  Result := TRegExClassNode.Create(nil);
  Cls.Folds := FFolds;
  Next;

  if Peek = '^' then begin
    Next;
    Cls.Negate := True;
  end;

  while not IsEOF do begin
    C := Peek;
    if not First and (C = ']') then begin
      Next;
      exit;
    end;

    First := False;
    if C = '\' then begin
      Next;
      Cls.Ranges.Append(GetEscapeRanges);
      continue;
    end else if (C = '[') and (FPosition + 1 <= Length(FSource)) and (FSource[FPosition + 1] = ':') then begin
      Next;
      Next;
      while not IsEOF do begin
        if Check(':') then begin
          if not Check(']') or (Name = '') then begin
            FreeAndNil(Result);
            exit;
          end else break;
        end;

        Name += Next;
      end;

      case LowerCase(Name) of
        'alnum':
          Ranges := REGEX_RANGE_ALNUM;
        'alpha':
          Ranges := REGEX_RANGE_ALPHA;
        'ascii':
          Ranges := REGEX_RANGE_ASCII;
        'blank':
          Ranges := REGEX_RANGE_BLANK;
        'cntrl':
          Ranges := REGEX_RANGE_CNTRL;
        'digit':
          Ranges := REGEX_RANGE_DIGITS;
        'graph':
          Ranges := REGEX_RANGE_GRAPH;
        'lower':
          Ranges := REGEX_RANGE_LOWER;
        'print':
          Ranges := REGEX_RANGE_PRINT;
        'punct':
          Ranges := REGEX_RANGE_PUNCT;
        'space':
          Ranges := REGEX_RANGE_SPACE;
        'upper':
          Ranges := REGEX_RANGE_UPPER;
        'word':
          Ranges := REGEX_RANGE_WORD;
        'xdigit':
          Ranges := REGEX_RANGE_XDIGIT;
        else begin
          FreeAndNil(Result);
          exit;
        end;
      end;

      Cls.Ranges.Append(Ranges);
      continue;
    end;

    Starts := Next;
    if (Peek = '-') and (FPosition + 1 <= Length(FSource)) and (FSource[FPosition + 1] <> ']') then begin
      Next;
      Ends := Next;

      if Ends = '\' then
        break;

      if Ends < Starts then
        specialize Swap<TRegExChar>(Starts, Ends);

      Cls.FRanges.Add(TRegExRange.Create(Starts, Ends));
    end else
      Cls.FRanges.Add(TRegExRange.Create(Starts, Starts));
  end;

  if Assigned(Result) then
    FreeAndNil(Result);
end;

procedure TRegExParser.Init;
begin
  FCaps := 0;
  FFolds := False;
  FNames := nil;
  FPosition := 1;
  FSource := '';
end;

function TRegExParser.Parse(APattern: TRegExString; constref ARegEx: TRegEx
  ): Boolean;
var
  R: TRegExNode = nil;
begin
  Result := False;
  Init;
  FSource := APattern;
  R := ParseAlt;

  if FPosition <= Length(FSource) then begin
    if Assigned(R) then
      R.Free;
    exit;
  end;

  if Assigned(ARegEx.FRoot) then
    ARegEx.FRoot.Free;

  ARegEx.FRoot := R;
  ARegEx.FCapture := FCaps;
  ARegEx.FNames := FNames;
  ARegEx.FInstructions := nil;
end;

function TRegExParser.Peek: TRegExChar;
begin
  if FPosition > Length(FSource) then
    exit(#0);

  Result := FSource[Position];
end;

function TRegExParser.Next: TRegExChar;
begin
  Result := FSource[FPosition];
  InterlockedIncrement64(FPosition);
end;

function TRegExParser.Check(AChar: TRegExChar): Boolean;
begin
  Result := Peek = AChar;

  if Result then
    Next;
end;

function TRegExParser.IsEOF: Boolean;
begin
  Result := FPosition > Length(FSource);
end;

{ TRegExTasks }

constructor TRegExTasks.Create(ASize: SizeInt);
begin
  Elements := nil;
  SetLength(Seen, ASize);
  Counter := 0;
end;

procedure TRegExTasks.Clear;
begin
  Elements := nil;
  Inc(Counter);
end;

{ TRegEx }

function TRegEx.Count: TRegExInt;
begin
  Result := FInstructions.Count;
end;

procedure TRegEx.Splits(APosition: TRegExInt; AGreedy: Boolean; AX,
  AY: TRegExInt);
var
  Inst: array of TRegExInstruction;
begin
  Inst := FInstructions.Data;

  if AGreedy then begin
    Inst[APosition].X := AX;
    Inst[APosition].Y := AY;
  end else begin
    Inst[APosition].X := AY;
    Inst[APosition].Y := AX;
  end;
end;

procedure TRegEx.EmitInstructions;
begin
  Emit(TRegExInstruction.Create(opSave));
  EmitNode(FRoot);
  Emit(TRegExInstruction.Create(opSave, 1));
  Emit(TRegExInstruction.Create(opMatch));
end;

function TRegEx.Emit(AInstruction: TRegExInstruction): TRegExInt;
begin
  FInstructions.Add(AInstruction);
  Result := FInstructions.Count - 1;
end;

procedure TRegEx.EmitNode(ANode: TRegExNode);
begin
  case UpperCase(ANode.ClassName) of
    'TREGEXANYNODE':
      Emit(TRegExInstruction.Create(opAny));
    'TREGEXLITERALNODE':
      Emit(TRegExInstruction.Create(opChar, 0, False, TRegExLiteralNode(ANode).Folds, nil, 0, 0, TRegExLiteralNode(ANode).Value));
    'TREGEXSTARNODE':
      EmitStar(TRegExStarNode(ANode).Greedy, TRegExStarNode(ANode).Subnode);
    'TREGEXSTARTNODE':
      Emit(TRegExInstruction.Create(opStart));
    'TREGEXENDNODE':
      Emit(TRegExInstruction.Create(opEnd));
    'TREGEXWORDBOUNDSNODE':
      Emit(TRegExInstruction.Create(opWordBounds, 0, TRegExWordBoundsNode(ANode).Negate));
    'TREGEXCLASSNODE':
      Emit(TRegExInstruction.Create(opClass, 0, TRegExClassNode(ANode).Negate, TRegExClassNode(ANode).Folds, TRegExClassNode(ANode).Ranges.ArrayCopy));
    'TREGEXREPEATNODE':
      EmitRepeat(TRegExRepeatNode(ANode));
    'TREGEXCONCATNODE':
      EmitConcat(TRegExConcatNode(ANode));
    'TREGEXPLUSNODE':
      EmitPlus(TRegExPlusNode(ANode));
    'TREGEXQUESTIONNODE':
      EmitQuestion(TRegExQuestionNode(ANode));
    'TREGEXALTNODE':
      EmitAlt(TRegExAltNode(ANode));
    'TREGEXGROUPNODE':
      EmitGroup(TRegExGroupNode(ANode));
  end;
end;

procedure TRegEx.EmitStar(AGreedy: Boolean; ASubnode: TRegExNode);
var
  Position, Contents: TRegExInt;
begin
  Position := Emit(TRegExInstruction.Create(opSplit));
  Contents := Count;
  EmitNode(ASubnode);
  Emit(TRegExInstruction.Create(opJump, 0, False, False, nil, Position));
  Splits(Position, AGreedy, Contents, Count);
end;

procedure TRegEx.EmitRepeat(ARepeat: TRegExRepeatNode);
var
  I: SizeInt;
  Split, Start: TRegExInt;
begin
  for I := 0 to ARepeat.Min - 1 do
    EmitNode(ARepeat.Subnode);

  if ARepeat.Max = -1 then
    EmitStar(ARepeat.Greedy, ARepeat.Subnode)
  else
    for I := ARepeat.Min to ARepeat.Max - 1 do begin
      Split := Emit(TRegExInstruction.Create(opSplit));
      Start := Count;
      EmitNode(ARepeat.Subnode);
      Splits(Split, ARepeat.Greedy, Start, Count);
    end;
end;

procedure TRegEx.EmitConcat(AConcat: TRegExConcatNode);
var
  I: SizeInt;
begin
  for I := 0 to AConcat.Subnodes.Count - 1 do
    EmitNode(AConcat.Subnodes[I]);
end;

procedure TRegEx.EmitPlus(APlus: TRegExPlusNode);
var
  Start, Split: TRegExInt;
begin
  Start := Count;
  EmitNode(APlus.Subnode);
  Split := Emit(TRegExInstruction.Create(opSplit));
  Splits(Split, APlus.Greedy, Start, Count);
end;

procedure TRegEx.EmitQuestion(AQuestion: TRegExQuestionNode);
var
  Start, Split: TRegExInt;
begin
  Split := Emit(TRegExInstruction.Create(opSplit));
  Start := Count;
  EmitNode(AQuestion.Subnode);
  Splits(Split, AQuestion.Greedy, Start, Count);
end;

procedure TRegEx.EmitAlt(AAlt: TRegExAltNode);
var
  Inst: array of TRegExInstruction;
  Split, Jump: TRegExInt;
begin
  Inst := FInstructions.Data;
  Split := Emit(TRegExInstruction.Create(opSplit));
  Inst[Split].X := Count;
  EmitNode(AAlt.Left);
  Jump := Emit(TRegExInstruction.Create(opJump));
  Inst[Split].Y := Count;
  EmitNode(AAlt.Right);
  Inst[Jump].X := Count;
end;

procedure TRegEx.EmitGroup(AGroup: TRegExGroupNode);
begin
  if AGroup.Capture < 1 then
    EmitNode(AGroup.Subnode)
  else begin
    Emit(TRegExInstruction.Create(opSave, 2 * AGroup.Capture));
    EmitNode(AGroup.Subnode);
    Emit(TRegExInstruction.Create(opSave, 2 * AGroup.Capture + 1));
  end;
end;

constructor TRegEx.Create(const AExpression: TRegExString);
begin
  inherited Create;

  FExpression := AExpression;
  FNames := nil;
  FInstructions := nil;
  FRoot := nil;
  FCapture := 0;
end;

destructor TRegEx.Destroy;
begin
  if Assigned(FRoot) then
    FRoot.Free;

  inherited Destroy;
end;

function TRegEx.Compile(APattern: TRegExString): Boolean;
var
  Parser: TRegExParser;
begin
  Result := False;
  Parser.Init;

  if APattern = '' then
    APattern := FExpression
  else
    FExpression := APattern;

  Result := Parser.Parse(APattern, Self);

  if not Result then
    exit;

  EmitInstructions;
end;

function TRegEx.Search(AText: TRegExString; AStart: SizeInt): TSizeIntArray;
var
  CurrentTasks, NextTasks: TRegExTasks;
  Position: SizeInt;
  Captures: TSizeIntArray = nil;
begin
  Result := nil;
  CurrentTasks := TRegExTasks.Create(FInstructions.Count);
  CurrentTasks.Clear;
  NextTasks := TRegExTasks.Create(FInstructions.Count);

  for Position := AStart to Length(AText) do begin
    if Length(Result) < 1 then begin
      SetLength(Captures, 2 * (FCapture + 1));
      FillChar(Captures[0], Length(Captures) * SizeOf(Captures[0]), 255);

    end;

  end;
end;

function TRegEx.Match(AText: TRegExString): Boolean;
begin

end;

function TRegEx.Submatch(AText: TRegExString; out AResult: TRegExSubmatches
  ): Boolean;
begin

end;

function TRegEx.Replace(AText, AReplacement: TRegExString): TRegExString;
begin

end;

end.

