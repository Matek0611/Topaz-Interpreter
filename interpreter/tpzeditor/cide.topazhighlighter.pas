unit CIDE.TopazHighlighter;

{$mode ObjFPC}{$H+}
{$inline on}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, Graphics, Character, Math,
  LCLIntf, LCLType,
  SynEditHighlighter, SynEditTypes, SynEditStrConst, SynEditHighlighterFoldBase,
  Topaz.SourceUtils, Topaz.Lexer, Topaz.FastContainers, Topaz.Parser.Common;

type

  TTopazSyntaxTokenKind = (
    tkNone, tkWhiteSpace, tkComment, tkCommentParam,
    tkPreprocessor, tkPreprocessorComment,
    tkKeyword, tkBasicType, tkIdentifier, tkSymbol, tkString, tkStringSpecial,
    tkInvokable, tkNumber,
    tkEOF);

  TTopazSyntaxRangeState = (
    rsNone,
    rsBlockContext, rsAsmContext, rsPreprocessor, rsPreprocessorContext,
    rsCase,
    rsBrackets,
    rsMultilineComment, rsDocComment,
    rsString, rsEnhancedString,
    rsVarConst, rsTypeClass, rsTypeExtension, rsTypeSection,
    rsLast
  );

  TTopazSyntaxRangeStateLevel = (
    rslDefault,
    rslLast
  );

  TTopazBracketsLevelColors = array[0..2] of TColor;

  TTopazSyntaxProcTableProc = procedure of object;

  TTopazSyntaxHighlighterKeywordMap = class(specialize TTopazHashMap<String, SizeInt, TTopazHashMapStringFunction>);

  TTopazSyntaxHighlighterBracketsArray = specialize TTopazArrayWrapper<Byte>;
  TTopazSyntaxHighlighterBracketsMap = class(specialize TTopazHashMap<Char, TTopazSyntaxHighlighterBracketsArray, TTopazHashMapStringFunction>);

  { TTopazSyntaxPreprocessorCoord }

  TTopazSyntaxPreprocessorCoord = packed record
  public
    Line, Column: Integer;
    Name, Content: UnicodeString;
  public
    constructor Create(ALine, AColumn: Integer; AName, AContent: UnicodeString);

    function IsSmaller(AOther: TTopazSyntaxPreprocessorCoord; AParams: array of Pointer): Boolean;
    class operator =(a, b: TTopazSyntaxPreprocessorCoord): Boolean;
  end;

  TTopazSyntaxPreprocessorCoords = packed array of TTopazSyntaxPreprocessorCoord;
  TTopazSyntaxPreprocessorCoordHelper = specialize TTopazArrayHelper<TTopazSyntaxPreprocessorCoord>;

  { TTopazSyntaxPreprocessorLangRegion }

  TTopazSyntaxPreprocessorLangRegion = packed record
  public
    LineFrom, LineTo: Integer;
    Lang: UnicodeString;
  public
    constructor Create(ALineFrom, ALineTo: Integer; ALang: UnicodeString);

    function IsSmaller(AOther: TTopazSyntaxPreprocessorLangRegion; AParams: array of Pointer): Boolean;
    class operator =(a, b: TTopazSyntaxPreprocessorLangRegion): Boolean;
  end;

  TTopazSyntaxPreprocessorLangRegions = packed array of TTopazSyntaxPreprocessorLangRegion;
  TTopazSyntaxPreprocessorLangRegionHelper = specialize TTopazArrayHelper<TTopazSyntaxPreprocessorLangRegion>;

  { TTopazSyntaxHighlighter }

  TTopazSyntaxHighlighter = class(TSynCustomFoldHighlighter)
  private
    FBgColor: TColor;
    FCommentAttr: TSynHighlighterAttributes;
    FIdentifierAttr: TSynHighlighterAttributes;
    FInvokableAttr: TSynHighlighterAttributes;
    FKeywordAttr: TSynHighlighterAttributes;
    FLexerData: TTopazSourceLexerData;
    FLinesColor: TColor;
    FNumberAttr: TSynHighlighterAttributes;
    FPrepAttr: TSynHighlighterAttributes;
    FPrepCommentAttr: TSynHighlighterAttributes;
    FRange: TTopazSyntaxRangeState;
    FRangeLevel: TTopazSyntaxRangeStateLevel;
    FLine: PChar;
    FLineNumber: SizeInt;
    FProcTable: array[#0..#255] of TTopazSyntaxProcTableProc;
    FSecondaryBgColor: TColor;
    FSelectedLineColor: TColor;
    FSelectionColor: TColor;
    FStringAttr: TSynHighlighterAttributes;
    FStringSpecialAttr: TSynHighlighterAttributes;
    FSyncroMatchActive: TColor;
    FSyncroMatchSync: TColor;
    FToIdent: PChar;
    FTokenPos: SizeInt;
    FTokenID: TTopazSyntaxTokenKind;
    FUnknownAttr: TSynHighlighterAttributes;
    FKeywordMap: TTopazSyntaxHighlighterKeywordMap;
    FBaseTypesAttr: TSynHighlighterAttributes;
    FCommentBrackets: Integer;

    procedure PrepMsgEvent(AKind: TTopazHintDirectiveKind; AMessage: TTopazSourceString);

    procedure MakeMethodTables;
    procedure RebuildKeywordMap;

    procedure UnknownProc;
    procedure NullProc;
    procedure SpaceProc;
    procedure IdentProc;
    procedure StringProc;
    procedure EnhancedStringProc;
    procedure MultiLineCommentProc;
    procedure AtProc;
    procedure DocCommentParamProc;
    procedure EndCommentProc;
    procedure PreprocessorProc;
    procedure ColonProc;
    procedure SlashProc;
    procedure SymbolProc;
    procedure NumberOrCharProc;
    procedure IdentOrNumberProc;
    procedure StringEscapeProc;
    procedure StringInterpolProc;
  protected
    Run, FStringLen: SizeInt;

    function GetIdentChars: TSynIdentChars; override;
    function GetSampleSource: string; override;
    function IdentKind(MayBe: PChar): TTopazSyntaxTokenKind; virtual;
    function IsComment: Boolean;
    function CanColorBrackets: Boolean;
    function CanAcceptKeywords: Boolean;
    function CreateFoldConfigInstance(Index: Integer): TSynCustomFoldConfig;
      override;
    function GetFoldConfigInstance(Index: Integer): TSynCustomFoldConfig;
      override;
  public
    class function GetLanguageName: string; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;

    function GetEol: Boolean; override;
    function GetRange: Pointer; override;
    function GetToken: string; override;
    function GetTokenAttribute: TSynHighlighterAttributes; override;
    function GetDefaultAttribute(Index: integer): TSynHighlighterAttributes;
      override;
    function GetTokenKind: Integer; override;
    function GetTokenPos: Integer; override;
    procedure SetLine(const NewValue: String; LineNumber: Integer); override;
    procedure Next; override;
    procedure SetRange(Value: Pointer); override;
    procedure ResetRange; override;
    procedure GetTokenEx(out TokenStart: PChar; out TokenLength: integer); override;
    function GetLanguage(ALine: Integer): UnicodeString;

    procedure ChangeColorTheme(const AToDark: Boolean);
    procedure ResetBracketsColors;
  public
    BracketsLevelColors: TTopazBracketsLevelColors;
    FPrepLangs: TTopazSyntaxPreprocessorLangRegions;
  published
    property LexerData: TTopazSourceLexerData read FLexerData;

    property BgColor: TColor read FBgColor;
    property SecondaryBgColor: TColor read FSecondaryBgColor;
    property LinesColor: TColor read FLinesColor;
    property SelectionColor: TColor read FSelectionColor;
    property SelectedLineColor: TColor read FSelectedLineColor;
    property SyncroMatchActive: TColor read FSyncroMatchActive;
    property SyncroMatchSync: TColor read FSyncroMatchSync;

    property UnknownAttr: TSynHighlighterAttributes read FUnknownAttr write FUnknownAttr;
    property KeywordAttr: TSynHighlighterAttributes read FKeywordAttr write FKeywordAttr;
    property IdentifierAttr: TSynHighlighterAttributes read FIdentifierAttr write FIdentifierAttr;
    property BaseTypesAttr: TSynHighlighterAttributes read FBaseTypesAttr write FBaseTypesAttr;
    property CommentAttr: TSynHighlighterAttributes read FCommentAttr write FCommentAttr;
    property PrepAttr: TSynHighlighterAttributes read FPrepAttr write FPrepAttr;
    property PrepCommentAttr: TSynHighlighterAttributes read FPrepCommentAttr write FPrepCommentAttr;
    property NumberAttr: TSynHighlighterAttributes read FNumberAttr write FNumberAttr;
    property StringAttr: TSynHighlighterAttributes read FStringAttr write FStringAttr;
    property StringSpecialAttr: TSynHighlighterAttributes read FStringSpecialAttr write FStringSpecialAttr;
    property InvokableAttr: TSynHighlighterAttributes read FInvokableAttr write FInvokableAttr;
  end;

const
  TopazSyntaxRangeStateEssential = [rsMultilineComment..rsTypeSection];
  TopazSyntaxRangeStateContext = [rsBlockContext, rsAsmContext, rsBrackets];

var
  Identifiers: array[#0..#255] of ByteBool;

implementation

uses Topaz.ByteCode.Interpreter;

{ TTopazSyntaxPreprocessorCoord }

constructor TTopazSyntaxPreprocessorCoord.Create(ALine, AColumn: Integer;
  AName, AContent: UnicodeString);
begin
  Line := ALine;
  Column := AColumn;
  Name := AName;
  Content := AContent;
end;

function TTopazSyntaxPreprocessorCoord.IsSmaller(
  AOther: TTopazSyntaxPreprocessorCoord; AParams: array of Pointer
  ): Boolean;
begin
  if Line = AOther.Line then
    Result := Column < AOther.Column
  else
    Result := Line < AOther.Line;
end;

class operator TTopazSyntaxPreprocessorCoord.=(a,
  b: TTopazSyntaxPreprocessorCoord): Boolean;
begin
  Result := (a.Line = b.Line) and (a.Column = b.Column);
end;

{ TTopazSyntaxPreprocessorLangRegion }

constructor TTopazSyntaxPreprocessorLangRegion.Create(ALineFrom,
  ALineTo: Integer; ALang: UnicodeString);
begin
  LineFrom := ALineFrom;
  LineTo := ALineTo;
  Lang := ALang;
end;

function TTopazSyntaxPreprocessorLangRegion.IsSmaller(
  AOther: TTopazSyntaxPreprocessorLangRegion; AParams: array of Pointer
  ): Boolean;
begin
  if LineFrom = AOther.LineFrom then
    Result := LineTo < AOther.LineTo
  else
    Result := LineFrom < AOther.LineFrom;
end;

class operator TTopazSyntaxPreprocessorLangRegion.=(a,
  b: TTopazSyntaxPreprocessorLangRegion): Boolean;
begin
  Result := (a.LineFrom = b.LineFrom) and (a.LineTo = b.LineTo) and (a.Lang = b.Lang);
end;

{ TTopazSyntaxHighlighter }

procedure TTopazSyntaxHighlighter.PrepMsgEvent(AKind: TTopazHintDirectiveKind;
  AMessage: TTopazSourceString);
begin
  //
end;

procedure TTopazSyntaxHighlighter.MakeMethodTables;
var
  I: Char;
begin
  for I := #0 to #255 do
    case I of
      ',', ']', '[', '*', ')', '(', ';', '=',
      '-', '+', '.', '>', '<', '?':
        FProcTable[I] := @SymbolProc;
      '@':
        FProcTable[I] := @AtProc;
      '|':
        FProcTable[I] := @PreprocessorProc;
      ':':
        FProcTable[I] := @ColonProc;
      '/':
        FProcTable[I] := @SlashProc;
      '&':
        FProcTable[I] := @IdentOrNumberProc;
      '0'..'9', '$', '%', '#':
        FProcTable[I] := @NumberOrCharProc;
      '{', '}':
        FProcTable[I] := @MultiLineCommentProc;
      'A'..'Z', 'a'..'z', '_':
        FProcTable[I] := @IdentProc;
      #0:
        FProcTable[I] := @NullProc;
      #1..#32:
        FProcTable[I] := @SpaceProc;
      '''':
        FProcTable[I] := @StringProc;
      '"':
        FProcTable[I] := @EnhancedStringProc;
    else
      if (I in TSynSpecialChars) then
        FProcTable[I] := @IdentProc
      else
        FProcTable[I] := @UnknownProc;
    end;
end;

procedure TTopazSyntaxHighlighter.RebuildKeywordMap;
var
  i: SizeInt;
begin
  FKeywordMap.Clear;

  for i := Low(TOPAZSOURCELEXER_KEYWORDS) to High(TOPAZSOURCELEXER_KEYWORDS) do
    FKeywordMap[TOPAZSOURCELEXER_KEYWORDS[i]{%H-}] := i;
end;

procedure TTopazSyntaxHighlighter.UnknownProc;
begin
  Inc(Run);

  while (FLine[Run] in [#128..#191]) or // continued utf8 subcode
    ((FLine[Run] <> #0) and (FProcTable[FLine[Run]] = @UnknownProc)) do Inc(Run);

  FTokenID := tkNone;
end;

procedure TTopazSyntaxHighlighter.NullProc;
begin
  FTokenID := tkEOF;
end;

procedure TTopazSyntaxHighlighter.SpaceProc;
begin
  Inc(Run);
  FTokenID := tkWhitespace;

  while FLine[Run] in [#1..#9, #11, #12, #14..#32] do
    Inc(Run);
end;

procedure TTopazSyntaxHighlighter.IdentProc;
begin
  FTokenID := IdentKind(FLine + Run);
  if (FTokenID = tkIdentifier) and (FLine[Run+FStringLen] = '(') then
    FTokenID := tkInvokable;

  Inc(Run, FStringLen);
end;

procedure TTopazSyntaxHighlighter.StringProc;
begin
  FTokenID := tkString;

  if FRange <> rsString then begin
    Inc(Run);
    FRange := rsString;
  end;

  while not (FLine[Run] in [#0, '''']) do Inc(Run);

  if FLine[Run] = '''' then begin
    Inc(Run);
    FRange := rsNone;
  end;
end;

procedure TTopazSyntaxHighlighter.EnhancedStringProc;
begin
  FTokenID := tkString;

  if FRange <> rsEnhancedString then begin
    Inc(Run);
    FRange := rsEnhancedString;
  end;

  while not (FLine[Run] in [#0, '"']) do begin
    if ((FLine[Run] = '$') and (FLine[Run+1] = '{')) or (FLine[Run] = '\') then exit
    else Inc(Run);
  end;

  if FLine[Run] = '"' then begin
    Inc(Run);
    FRange := rsNone;
  end;
end;

procedure TTopazSyntaxHighlighter.MultiLineCommentProc;
begin
  FTokenID := tkComment;

  if not (FRange in [rsMultilineComment, rsDocComment]) and (FLine[Run] = '{') then begin
    FRange := rsMultilineComment;
    FCommentBrackets := 1;

    Inc(Run);
    if (FLine[Run] = '*') and (FLine[Run+1] = '*') then begin
      Inc(Run, 2);
      FRange := rsDocComment;
    end;

    StartCodeFoldBlock({%H-}Pointer(Ord(FRange)));
  end;

  while not (FLine[Run] in [#0, #13, #10]) do begin
    case FLine[Run] of
      '{': Inc(FCommentBrackets);
      '}': begin
        Dec(FCommentBrackets);
        if FCommentBrackets < 1 then exit;
      end;
      '@': if (FRange = rsDocComment) and Identifiers[FLine[Run+1]] then exit;
    end;

    Inc(Run);
  end;

  while (FLine[Run] in [#13, #10]) do Inc(Run);
end;

procedure TTopazSyntaxHighlighter.AtProc;
begin
  if FRange = rsDocComment then
    DocCommentParamProc
  else
    UnknownProc;
end;

procedure TTopazSyntaxHighlighter.DocCommentParamProc;
begin
  FTokenID := tkCommentParam;
  Inc(Run);

  while Identifiers[FLine[Run]] do Inc(Run);
end;

procedure TTopazSyntaxHighlighter.EndCommentProc;
begin
  if not IsComment then begin
    FTokenID := tkNone;
    Inc(Run);
  end else begin
    Inc(Run);
    EndCodeFoldBlock();
    FRange := rsNone;
  end;
end;

procedure TTopazSyntaxHighlighter.PreprocessorProc;
var
  s: UnicodeString = '';
begin
  FTokenID := tkPreprocessor;

  if not (FRange in [rsPreprocessor, rsPreprocessorContext]) then begin
    Inc(Run);
    FRange := rsPreprocessor;

    while FLine[Run] in [#1..#32] do Inc(Run);

    if FLine[Run] <> #0 then begin
      while Identifiers[FLine[Run]] do begin
        s += FLine{%H-}[Run];
        Inc(Run);
      end;

      s := TopazUpperCase(s);

      //if (s = FLexerData.PrepList[4]) then
      //  StartCodeFoldBlock({%H-}Pointer(Ord(rsPreprocessorContext)))
      //else if (s = FLexerData.PrepList[5]) then begin
      //  EndCodeFoldBlock();
      //  StartCodeFoldBlock({%H-}Pointer(Ord(rsPreprocessorContext)));
      //end else if (s = FLexerData.PrepList[6]) then
      //  EndCodeFoldBlock();

      while FLine[Run] <> #0 do begin
        if FLine[Run] in ['|', '~'] then exit;

        Inc(Run);
      end;
    end;
  end else begin
    if FLine[Run] = '~' then begin
      FRange := rsPreprocessor;
      FTokenID := tkPreprocessorComment;
      Inc(Run);

      while FLine[Run] <> #0 do begin
        if (FLine[Run] = '|') and (FLine[Run-1] <> '\') then exit;

        Inc(Run);
      end;
    end else while FLine[Run] <> #0 do begin
      if (FLine[Run] = '|') and (FLine[Run-1] <> '\') then begin
        Inc(Run);
        FRange := rsNone;
        exit;
      end;

      Inc(Run);
    end;
  end;

  while (FLine[Run] in [#13, #10]) do Inc(Run);
end;

procedure TTopazSyntaxHighlighter.ColonProc;
begin
  if FRange in [rsPreprocessor, rsPreprocessorContext] then
    PreprocessorProc
  else
    SymbolProc;
end;

procedure TTopazSyntaxHighlighter.SlashProc;
begin
  if FLine[Run+1] = '/' then begin
    FTokenID := tkComment;
    Inc(Run, 2);

    while not (FLine[Run] in [#0, #13, #10]) do Inc(Run);
  end else begin
    FTokenID := tkSymbol;
    Inc(Run);
  end;
end;

procedure TTopazSyntaxHighlighter.SymbolProc;

  procedure CheckNextSymbol(APos: SizeInt);
  begin
    if FProcTable[FLine[APos]] <> @SymbolProc then
      FTokenID := tkSymbol
    else
      FTokenID := tkNone;
  end;

begin
  case FLine[Run] of
    '(', ')', '[', ']', ';', '+', '-': begin
      FTokenID := tkSymbol;
      Inc(Run);
    end;
    ',': begin
      CheckNextSymbol(Run+1);
      Inc(Run);
    end;
    '.', '?', '*': begin
      if FLine[Run+1] = FLine[Run] then begin
        CheckNextSymbol(Run+2);
        Inc(Run, 2);
      end else begin
        CheckNextSymbol(Run+1);
        Inc(Run);
      end;
    end;
    ':': begin
      if FLine[Run+1] = '=' then begin
        CheckNextSymbol(Run+2);
        Inc(Run, 2);
      end else begin
        CheckNextSymbol(Run+1);
        Inc(Run);
      end;
    end;
    '=': begin
      if FLine[Run+1] = '>' then begin
        CheckNextSymbol(Run+2);
        Inc(Run, 2);
      end else begin
        CheckNextSymbol(Run+1);
        Inc(Run);
      end;
    end;
    '<', '>': begin
      if FLine[Run+1] in ['>', '=', '<'] then begin
        CheckNextSymbol(Run+2);
        Inc(Run, 2);
      end else begin
        if not ((FLine[Run] = '>') and (FLine[Run+1] = '(')) then
          CheckNextSymbol(Run+1);
        Inc(Run);
      end;
    end;
    else begin
      FTokenID := tkNone;
      Inc(Run);
    end;
  end;
end;

procedure TTopazSyntaxHighlighter.NumberOrCharProc;
var
  hasE, hasdot: Boolean;
begin
  if FLine[Run] = '#' then begin
    Inc(Run);

    if FLine[Run] = #0 then begin
      FTokenID := tkNone;
      exit;
    end else FTokenID := tkString;
  end else FTokenID := tkNumber;

  case FLine[Run] of
    '&': begin
      if not (FLine[Run+1] in ['0'..'7']) then begin
        Inc(Run, IfThen(FLine[Run+1] = #0, 1, 2));
        FTokenID := tkNone;
        exit;
      end;

      Inc(Run);
      while FLine[Run] in ['0'..'7'] do Inc(Run);
    end;
    '%': begin
      if not (FLine[Run+1] in ['0', '1']) then begin
        Inc(Run, IfThen(FLine[Run+1] = #0, 1, 2));
        FTokenID := tkNone;
        exit;
      end;

      Inc(Run);
      while FLine[Run] in ['0', '1', '_'] do begin
        if (FLine[Run] = '_') and ((FLine[Run-1] = '_') or (FLine[Run+1] = '_')) then begin
          Inc(Run);
          FTokenID := tkNone;
          exit;
        end else Inc(Run);
      end;
    end;
    '$': begin
      if not (FLine[Run+1] in ['0'..'9', 'a'..'f', 'A'..'F']) then begin
        Inc(Run, IfThen(FLine[Run+1] = #0, 1, 2));
        FTokenID := tkNone;
        exit;
      end;

      Inc(Run);
      while FLine[Run] in ['0'..'9', 'a'..'f', 'A'..'F'] do Inc(Run);
    end;
    '0'..'9': begin
      hasE := false;
      hasdot := false;

      while FLine[Run] in ['0'..'9', 'E', 'e', '.'] do begin
        case FLine[Run] of
          '0'..'9':
            Inc(Run);
          'E', 'e':
            if hasE or not (FLine[Run+1] in ['0'..'9', '+', '-']) then begin
              FTokenID := tkNone;
              Inc(Run);
              exit;
            end else begin
              hasE := true;
              if FLine[Run+1] in ['+', '-'] then Inc(Run, 2)
              else Inc(Run);
            end;
          '.':
            if hasdot or hasE then begin
              FTokenID := tkNone;
              Inc(Run);
              exit;
            end else begin
              hasdot := true;
              Inc(Run);
            end;
        end;
      end;
    end;
    else begin
      FTokenID := tkNone;
      Inc(Run);
      exit;
    end;
  end;

  if Identifiers[FLine[Run]] then begin
    FTokenID := tkNone;
    Inc(Run);
  end;
end;

procedure TTopazSyntaxHighlighter.IdentOrNumberProc;
begin
  if (TCharacter{%H-}.IsLetter(FLine[Run+1]) or (FLine[Run+1] in ['_', '$'])) then begin
    FTokenID := tkIdentifier;
    Inc(Run, IfThen(FLine[Run+1] = '$', 2, 1));
    IdentProc();
  end else if FLine[Run+1] in ['0'..'9'] then
    NumberOrCharProc()
  else begin
    FTokenID := tkNone;
    Inc(Run);
  end;
end;

procedure TTopazSyntaxHighlighter.StringEscapeProc;
var
  isu, islongu: Boolean;
  i: byte;
begin
  FTokenID := tkStringSpecial;
  Inc(Run);

  if FLine[Run] = #0 then begin
    FTokenID := tkString;
    exit;
  end;

  isu := false;
  islongu := false;

  if FLine[Run] in ['x', 'X', 'u', 'U'] then begin
    isu := FLine[Run] in ['u', 'U'];
    islongu := FLine[Run] = 'U';
    Inc(Run);

    for i := 1 to IfThen(islongu, 4, IfThen(isu, 2, 0)) + 2 do begin
      if not (FLine[Run] in ['0'..'9', 'a'..'f', 'A'..'F']) then begin
        FTokenID := tkString;
        Inc(Run);
        exit;
      end else Inc(Run);
    end;
  end else begin
    if FLine[Run] = #0 then
      FTokenID := tkString;
    Inc(Run);
  end;
end;

procedure TTopazSyntaxHighlighter.StringInterpolProc;
var
  br: SizeInt = 1;
begin
  FTokenID := tkStringSpecial;
  Inc(Run, 2);

  while FLine[Run] <> #0 do begin
    case FLine[Run] of
      '{':
        Inc(br);
      '}': begin
        Dec(br);
        if br <= 0 then begin
          Inc(Run);
          exit;
        end;
      end;
    end;

    Inc(Run);
  end;
end;

function TTopazSyntaxHighlighter.GetIdentChars: TSynIdentChars;
begin
  Result := TSynValidStringChars;
end;

function TTopazSyntaxHighlighter.GetSampleSource: string;
begin
  Result := 'System.WriteLine(System.Version);';
end;

function TTopazSyntaxHighlighter.IdentKind(MayBe: PChar): TTopazSyntaxTokenKind;
var
  pom: PChar;
  s: string;
  lang: UnicodeString;
  i: SizeInt;
begin
  FToIdent := MayBe;
  pom := MayBe;

  while Identifiers[pom^] do Inc(pom);

  FStringLen := pom - FToIdent;
  SetString(s, FToIdent, FStringLen);
  s := {%H-}TopazUpperCase(s{%H-});

  //if s{%H-} = FLexerData.KeywordsList[0] then begin
  //  StartCodeFoldBlock(Pointer(Ord(rsBlockContext)));
  //  FRange := rsBlockContext;
  //  exit(tkKeyword);
  //end else if s = 'ASM' then begin
  //  StartCodeFoldBlock(Pointer(Ord(rsAsmContext)));
  //  FRange := rsAsmContext;
  //  exit(tkKeyword);
  //end else if s{%H-} = FLexerData.KeywordsList[26] then begin
  //  StartCodeFoldBlock(Pointer(Ord(rsCase)));
  //  FRange := rsCase;
  //  exit(tkKeyword);
  //end else if s{%H-} = FLexerData.KeywordsList[34] then begin
  //  StartCodeFoldBlock(Pointer(Ord(rsTypeClass)));
  //  FRange := rsTypeClass;
  //  exit(tkKeyword);
  //end else if s{%H-} = FLexerData.KeywordsList[1] then begin
  //  EndCodeFoldBlock();
  //  exit(tkKeyword);
  //end else if IsBuiltInTypeFast(s{%H-}) then
  //  exit(tkBasicType)
  //else
  begin
    //lang := GetLanguage(FLineNumber);
    //if (FLexerData.Language <> lang) and FLexerData.ChangeLang(lang) then
    //  RebuildKeywordMap;

    if FKeywordMap.FindOnly(s, i) then begin
      if CanAcceptKeywords then
        exit(tkKeyword)
      else
        exit(tkNone);
    end;
  end;

  Result := tkIdentifier;
end;

function TTopazSyntaxHighlighter.IsComment: Boolean;
begin
  Result := FRange in [rsMultilineComment, rsDocComment];
end;

function TTopazSyntaxHighlighter.CanColorBrackets: Boolean;
begin
  Result := not (FRange in [rsMultilineComment..rsDocComment]);
end;

function TTopazSyntaxHighlighter.CanAcceptKeywords: Boolean;
begin
  Result := not (FRange in [rsVarConst]);
end;

function TTopazSyntaxHighlighter.CreateFoldConfigInstance(Index: Integer
  ): TSynCustomFoldConfig;
var
  m: TSynCustomFoldConfigModes;
begin
  m := [fmFold, fmMarkup];

  if TTopazSyntaxRangeState(Index) in TopazSyntaxRangeStateContext then
    m += [fmOutline];

  Result := TSynCustomFoldConfig.Create(m, TTopazSyntaxRangeState(Index) in TopazSyntaxRangeStateEssential);
end;

function TTopazSyntaxHighlighter.GetFoldConfigInstance(Index: Integer
  ): TSynCustomFoldConfig;
begin
  Result := inherited GetFoldConfigInstance(Index);

  Result.Modes := [fmFold, fmMarkup];

  if TTopazSyntaxRangeState(Index) in TopazSyntaxRangeStateContext then
    Result.Modes := Result.Modes + [fmOutline];
end;

class function TTopazSyntaxHighlighter.GetLanguageName: string;
begin
  Result := 'Topaz';
end;

constructor TTopazSyntaxHighlighter.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);

  MakeMethodTables;
  FLexerData := TTopazSourceLexerData.Create(@PrepMsgEvent);

  FKeywordMap := TTopazSyntaxHighlighterKeywordMap.Create();
  RebuildKeywordMap;

  FRange := rsNone;
  FRangeLevel := rslDefault;

  FCommentBrackets := 0;

  SetLength(FPrepLangs, 0);

  FUnknownAttr := TSynHighlighterAttributes.Create('Unknown', 'Unknown');
  FUnknownAttr.FrameStyle := slsWaved;
  FUnknownAttr.FrameEdges := sfeBottom;
  AddAttribute(FUnknownAttr);

  FKeywordAttr := TSynHighlighterAttributes.Create('Keyword', 'Keyword');
  FKeywordAttr.Style := [fsBold];
  AddAttribute(FKeywordAttr);

  FIdentifierAttr := TSynHighlighterAttributes.Create('Identifier', 'Identifier');
  AddAttribute(FIdentifierAttr);

  FBaseTypesAttr := TSynHighlighterAttributes.Create('Base Type', 'Base Type');
  AddAttribute(FBaseTypesAttr);

  FCommentAttr := TSynHighlighterAttributes.Create('Comment', 'Comment');
  FCommentAttr.Style := [fsItalic];
  AddAttribute(FCommentAttr);

  FPrepAttr := TSynHighlighterAttributes.Create('Preprocessor', 'Preprocessor');
  FPrepAttr.FrameStyle := slsDashed;
  FPrepAttr.FrameEdges := sfeBottom;
  AddAttribute(FPrepAttr);

  FPrepCommentAttr := TSynHighlighterAttributes.Create('Preprocessor Comment', 'Preprocessor Comment');
  FPrepCommentAttr.FrameStyle := slsDotted;
  FPrepCommentAttr.FrameEdges := sfeBottom;
  FPrepCommentAttr.Style := [fsItalic];
  AddAttribute(FPrepCommentAttr);

  FNumberAttr := TSynHighlighterAttributes.Create('Number', 'Number');
  AddAttribute(FNumberAttr);

  FStringAttr := TSynHighlighterAttributes.Create('String', 'String');
  AddAttribute(FStringAttr);

  FStringSpecialAttr := TSynHighlighterAttributes.Create('String Special', 'String Special');
  AddAttribute(FStringSpecialAttr);

  FInvokableAttr := TSynHighlighterAttributes.Create('Invokable', 'Invokable');
  AddAttribute(FInvokableAttr);

  ChangeColorTheme(False);
  ResetBracketsColors;
end;

destructor TTopazSyntaxHighlighter.Destroy;
begin
  FLexerData.Free;
  FKeywordMap.Free;

  inherited Destroy;
end;

function TTopazSyntaxHighlighter.GetEol: Boolean;
begin
  Result := FTokenID = tkEOF;
end;

function TTopazSyntaxHighlighter.GetRange: Pointer;
begin
  CodeFoldRange.RangeType := {%H-}Pointer(PtrInt(FRange));
  Result := inherited GetRange;
end;

function TTopazSyntaxHighlighter.GetToken: string;
var
  Len: LongInt;
begin
  Result := '';
  Len := Run - FTokenPos;
  SetString(Result, (FLine + FTokenPos), Len);
end;

function TTopazSyntaxHighlighter.GetTokenAttribute: TSynHighlighterAttributes;
begin
  Result := GetDefaultAttribute(Ord(FTokenID));
end;

function TTopazSyntaxHighlighter.GetDefaultAttribute(Index: integer
  ): TSynHighlighterAttributes;
begin
  case TTopazSyntaxTokenKind(Index) of
    tkKeyword:
      Result := FKeywordAttr;
    tkBasicType:
      Result := FBaseTypesAttr;
    tkIdentifier:
      Result := FIdentifierAttr;
    tkNumber:
      Result := FNumberAttr;
    tkComment:
      Result := FCommentAttr;
    tkString:
      Result := FStringAttr;
    tkCommentParam, tkStringSpecial:
      Result := FStringSpecialAttr;
    tkInvokable:
      Result := FInvokableAttr;
    tkPreprocessor:
      Result := FPrepAttr;
    tkPreprocessorComment:
      Result := FPrepCommentAttr;
    tkNone:
      Result := FUnknownAttr;
    else Result := nil;
  end;
end;

function TTopazSyntaxHighlighter.GetTokenKind: Integer;
begin
  Result := Ord(FTokenID);
end;

function TTopazSyntaxHighlighter.GetTokenPos: Integer;
begin
  Result := FTokenPos;
end;

procedure TTopazSyntaxHighlighter.SetLine(const NewValue: String;
  LineNumber: Integer);
begin
  inherited SetLine(NewValue, LineNumber);

  if LineNumber = 0 then begin
    //FLexerData.ChangeLang('EN');
    RebuildKeywordMap;
    SetLength(FPrepLangs, 1);
    TTopazSyntaxPreprocessorLangRegionHelper.PushBack(FPrepLangs, TTopazSyntaxPreprocessorLangRegion.Create(0, MaxInt, 'EN'));
  end;

  FLine := PChar(NewValue);
  Run := 0;
  FLineNumber := LineNumber;
  Next;
end;

procedure TTopazSyntaxHighlighter.Next;
begin
  FTokenPos := Run;

  case FRange of
    rsMultilineComment:
      case FLine[Run] of
        #0: NullProc();
        '}': if FCommentBrackets < 1 then EndCommentProc() else MultiLineCommentProc();
        else MultiLineCommentProc();
      end;
    rsDocComment:
      case FLine[Run] of
        #0: NullProc();
        '}': if FCommentBrackets < 1 then EndCommentProc() else MultiLineCommentProc();
        '@': AtProc();
        else MultiLineCommentProc();
      end;
    rsString:
      case FLine[Run] of
        #0: NullProc();
        else StringProc();
      end;
    rsEnhancedString:
      case FLine[Run] of
        #0: NullProc();
        '\': StringEscapeProc();
        '$': if FLine[Run+1] = '{' then StringInterpolProc() else EnhancedStringProc();
        else EnhancedStringProc();
      end;
    rsPreprocessor:
      case FLine[Run] of
        #0: NullProc();
        else PreprocessorProc();
      end;
    else begin
      if not IsComment and (FLine[Run] = '}') then
        EndCommentProc()
      else begin
        FRange := rsNone;
        FCommentBrackets := 0;
        FProcTable[FLine[Run]]();
      end;
    end;
  end;
end;

procedure TTopazSyntaxHighlighter.SetRange(Value: Pointer);
begin
  inherited SetRange(Value);

  FRange := TTopazSyntaxRangeState({%H-}PtrUInt(CodeFoldRange.RangeType));
  FRangeLevel := rslDefault;
end;

procedure TTopazSyntaxHighlighter.ResetRange;
begin
  inherited ResetRange;

  FRange := rsNone;
  FRangeLevel := rslDefault;
  FCommentBrackets := 0;
end;

procedure TTopazSyntaxHighlighter.GetTokenEx(out TokenStart: PChar; out
  TokenLength: integer);
begin
  TokenLength := Run - FTokenPos;
  TokenStart := FLine + FTokenPos;
end;

function TTopazSyntaxHighlighter.GetLanguage(ALine: Integer): UnicodeString;
var
  i, l, r: integer;
begin
  Result := 'EN';

  l := Low(FPrepLangs);
  r := High(FPrepLangs);
  i := l + (r - l) div 2;

  repeat
    if (ALine >= FPrepLangs[i].LineFrom) and (ALine <= FPrepLangs[i].LineTo) then
      exit(FPrepLangs[i].Lang);

    if ALine < FPrepLangs[i].LineFrom then
      r := i - 1
    else
      l := i + 1;

    i := l + (r - l) div 2;
  until i = 0;
end;

procedure TTopazSyntaxHighlighter.ChangeColorTheme(const AToDark: Boolean);
begin
  if AToDark then begin
    FBgColor := $001E1E1E;
    FSecondaryBgColor := $00191919;
    FLinesColor := $00404040;
    FSelectionColor := $00784F26;
    FSelectedLineColor := $00282828;
    FSyncroMatchActive := $004B4B4B;
    FSyncroMatchSync := $00454545;

    FUnknownAttr.FrameColor := $0000A7CC;
    FKeywordAttr.Foreground := $00D69C57;
    FIdentifierAttr.Foreground := $00D4D4D4;
    FBaseTypesAttr.Foreground := $00B0C95E;
    FCommentAttr.Foreground := $0055996A;
    FPrepAttr.Foreground := $00C186C5;
    FPrepCommentAttr.Foreground := $00C186C5;
    FNumberAttr.Foreground := $00A5C9B1;
    FStringAttr.Foreground := $007890CE;
    FStringSpecialAttr.Foreground := $007DBAD7;
    FInvokableAttr.Foreground := $00AADCDC;
  end else begin
    FBgColor := clWhite;
    FSecondaryBgColor := $00FAFAFA;
    FLinesColor := $00D3D3D3;
    FSelectionColor := $00FFD6AD;
    FSelectedLineColor := $00EEEEEE;
    FSyncroMatchActive := $00C8C8C8;
    FSyncroMatchSync := $00D5D5D5;

    FUnknownAttr.FrameColor := $000388BF;
    FKeywordAttr.Foreground := $00FF0000;
    FIdentifierAttr.Foreground := $00801000;
    FBaseTypesAttr.Foreground := $00997F25;
    FCommentAttr.Foreground := $00008100;
    FPrepAttr.Foreground := $00DB00AF;
    FPrepCommentAttr.Foreground := $00DB00AF;
    FNumberAttr.Foreground := $005E8A12;
    FStringAttr.Foreground := $001515A4;
    FStringSpecialAttr.Foreground := $000000F1;
    FInvokableAttr.Foreground := $00265E79;
  end;

  FPrepAttr.FrameColor := FPrepAttr.Foreground;
  FPrepCommentAttr.FrameColor := FPrepCommentAttr.Foreground;
end;

procedure TTopazSyntaxHighlighter.ResetBracketsColors;
begin
  BracketsLevelColors[0] := $00FF9F1A;
  BracketsLevelColors[1] := $000ED7FF;
  BracketsLevelColors[2] := $00C570DA;
end;

procedure MakeIdentTable;
var
  I: Char;
begin
  for I := #0 to #255 do
    Identifiers[I] := (I in ['_', '$', '0'..'9', 'a'..'z', 'A'..'Z']) or (I in TSynSpecialChars);
end;

initialization
  MakeIdentTable;

end.

