unit CIDE.TopazHighlighter;

{$mode ObjFPC}{$H+}
{$inline on}

interface

uses
  Classes, SysUtils, Graphics,
  LCLIntf, LCLType,
  SynEditHighlighter, SynEditTypes, SynEditStrConst, SynEditHighlighterFoldBase,
  Topaz.SourceUtils, Topaz.Lexer, Topaz.FastContainers, Topaz.Parser.Common;

type

  TTopazSyntaxTokenKind = (
    tkNone, tkWhiteSpace, tkComment, tkCommentParam,
    tkKeyword, tkBasicType, tkIdentifier, tkSymbol, tkString,
    tkEOF);

  TTopazSyntaxRangeState = (
    rsNone,
    rsBlockContext, rsAsmContext,
    rsCase,
    rsBrackets,
    rsMultilineComment, rsDocComment,
    rsString, rsEnhancedString,
    rsVarConst, rsType, rsTypeAlias, rsTypeEnum, rsTypeRecordUnion, rsTypeClass,
    rsTypeExtension, rsTypeSection,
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

  { TTopazSyntaxHighlighter }

  TTopazSyntaxHighlighter = class(TSynCustomFoldHighlighter)
  private
    FBgColor: TColor;
    FCommentAttr: TSynHighlighterAttributes;
    FIdentifierAttr: TSynHighlighterAttributes;
    FKeywordAttr: TSynHighlighterAttributes;
    FLexerData: TTopazSourceLexerData;
    FLinesColor: TColor;
    FNumberAttr: TSynHighlighterAttributes;
    FPrepAttr: TSynHighlighterAttributes;
    FRange: TTopazSyntaxRangeState;
    FRangeLevel: TTopazSyntaxRangeStateLevel;
    FLine: PChar;
    FLineNumber: SizeInt;
    FProcTable: array[#0..#255] of TTopazSyntaxProcTableProc;
    FSecondaryBgColor: TColor;
    FSelectedLineColor: TColor;
    FSelectionColor: TColor;
    FStringAttr: TSynHighlighterAttributes;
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
    procedure PreprocessorProc;
    procedure SlashProc;
    procedure SymbolProc;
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

    procedure ChangeColorTheme(const AToDark: Boolean);
    procedure ResetBracketsColors;
  public
    BracketsLevelColors: TTopazBracketsLevelColors;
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
    property NumberAttr: TSynHighlighterAttributes read FNumberAttr write FNumberAttr;
    property StringAttr: TSynHighlighterAttributes read FStringAttr write FStringAttr;
  end;

const
  TopazSyntaxRangeStateEssential = [rsMultilineComment..rsTypeSection];
  TopazSyntaxRangeStateContext = [rsBlockContext, rsAsmContext, rsBrackets];

implementation

uses Topaz.Interpreter;

var
  Identifiers: array[#0..#255] of ByteBool;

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
      ':', ',', ']', '[', '*', ')', '(', ';', '=',
      '-', '+', '.', '>', '<', '?':
        FProcTable[I] := @SymbolProc;
      '@':
        FProcTable[I] := @AtProc;
      '/':
        FProcTable[I] := @SlashProc;
      '{', '}':
        FProcTable[I] := @MultiLineCommentProc;
      'A'..'Z', 'a'..'z', '_':
        FProcTable[I] := @IdentProc;
      #0:
        FProcTable[I] := @NullProc;
      #1..#32:
        FProcTable[I] := @SpaceProc;
      //'''': FProcTable[I] := @StringProc;
      //'"': FProcTable[I] := @EnhancedStringProc;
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

  for i := Low(FLexerData.KeywordsList) to High(FLexerData.KeywordsList) do
    FKeywordMap[FLexerData.KeywordsList[i]{%H-}] := i;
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
  Inc(Run, FStringLen);

  while Identifiers[FLine[Run]] do Inc(Run);
end;

procedure TTopazSyntaxHighlighter.StringProc;
begin

end;

procedure TTopazSyntaxHighlighter.EnhancedStringProc;
begin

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
        if FCommentBrackets < 1 then begin
          Inc(Run);
          EndCodeFoldBlock();
          FRange := rsNone;
          exit;
        end;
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
    PreprocessorProc;
end;

procedure TTopazSyntaxHighlighter.DocCommentParamProc;
begin
  FTokenID := tkCommentParam;
  Inc(Run);

  while Identifiers[FLine[Run]] do Inc(Run);
end;

procedure TTopazSyntaxHighlighter.PreprocessorProc;
begin
  UnknownProc;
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
  i: SizeInt;
begin
  FToIdent := MayBe;
  pom := MayBe;

  while Identifiers[pom^] do Inc(pom);

  FStringLen := pom - FToIdent;
  SetString(s, FToIdent, FStringLen);
  s := {%H-}TopazUpperCase(s{%H-});

  if s{%H-} = FLexerData.KeywordsList[0] then begin
    StartCodeFoldBlock(Pointer(Ord(rsBlockContext)));
    FRange := rsBlockContext;
    exit(tkKeyword);
  end else if s = 'ASM' then begin
    StartCodeFoldBlock(Pointer(Ord(rsAsmContext)));
    FRange := rsAsmContext;
    exit(tkKeyword);
  end else if s = 'CASE' then begin
    StartCodeFoldBlock(Pointer(Ord(rsCase)));
    FRange := rsCase;
    exit(tkKeyword);
  end else if s{%H-} = FLexerData.KeywordsList[1] then begin
    EndCodeFoldBlock();
    exit(tkKeyword);
  end else if IsBuiltInTypeFast(s{%H-}) then
    exit(tkBasicType)
  else if FKeywordMap.FindOnly(s, i) then begin
    if CanAcceptKeywords then
      exit(tkKeyword)
    else
      exit(tkNone);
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
  //if TPascalCodeFoldBlockType(Index) in PascalWordTripletRanges then
  //  m := [fmMarkup];

  //case TPascalCodeFoldBlockType(Index) of
  //  cfbtRegion, cfbtNestedComment, cfbtAnsiComment, cfbtBorCommand, cfbtSlashComment:
  //    m := [fmFold, fmHide] + m;
  //  cfbtIfThen, cfbtForDo, cfbtWhileDo, cfbtWithDo, cfbtIfElse:
  //    m := m;
  //  cfbtFirstPrivate..high(TPascalCodeFoldBlockType):
  //    m := [];
  //  else
  //    m := [fmFold] + m;
  //end;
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
  FPrepAttr.Style := [fsUnderline];
  AddAttribute(FPrepAttr);

  FNumberAttr := TSynHighlighterAttributes.Create('Number', 'Number');
  AddAttribute(FNumberAttr);

  FStringAttr := TSynHighlighterAttributes.Create('String', 'String');
  AddAttribute(FStringAttr);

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
    tkKeyword, tkCommentParam: Result := FKeywordAttr;
    tkBasicType: Result := FBaseTypesAttr;
    tkIdentifier: Result := FIdentifierAttr;
    tkComment: Result := FCommentAttr;
    tkNone: Result := FUnknownAttr;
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
        else MultiLineCommentProc();
      end;
    rsDocComment:
      case FLine[Run] of
        #0: NullProc();
        '@': AtProc();
        else MultiLineCommentProc();
      end;
    else begin
      FRange := rsNone;
      FCommentBrackets := 0;
      FProcTable[FLine[Run]]();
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
    FNumberAttr.Foreground := $00A5C9B1;
    FStringAttr.Foreground := $007890CE;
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
    FNumberAttr.Foreground := $005E8A12;
    FStringAttr.Foreground := $001515A4;
  end;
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

