{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Source Code Lexer
}

unit Topaz.Lexer;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Topaz.SourceUtils, Topaz.ErrorCodes, Topaz.Parser.Common,
  Topaz.FastContainers, character, LazUTF8, LazUnicode;

type

  { ETopazLexerError }

  ETopazLexerError = class(ETopazSourceError)
  public
    constructor Create(const AStart, AEnd: TTopazSourcePosition; const ACode: TTopazSourceSize;
      const AMsg: TTopazSourceString; const AInterpreter: TObject);
  end;

  TTopazSourceLexer = class;

  { TTopazSourceLexer }

  TTopazSourceLexer = class(TInterfacedObject, specialize ITopazClonable<TTopazSourceLexer>)
  private
    FCode: TTopazSourceString;
    FFileName: TTopazSourceString;
    FPosition: TTopazSourcePosition;
    FCurrent: TTopazSourceChar;
    FTokens: TTopazSourceTokenList;
    FNextTokens: TTopazSourceTokenArray;
    FNextTokenPos: SizeInt;
    FExtraStopChars: TSysCharSet;
  public
    constructor Create(const AFileName, ACode: TTopazSourceString);
    constructor Create;
    destructor Destroy; override;

    procedure Load(const AFileName, ACode: TTopazSourceString);
    function Clone: TTopazSourceLexer;
    procedure Assign(const ALexer: TTopazSourceLexer);

    procedure Next;

    procedure SkipSingleComment;
    procedure SkipMultiComment;

    procedure ConsumeString;
    procedure ConsumeEnhancedString;
    procedure ConsumeIdentifier(const AKeywords: Boolean = true;
      const ExtraPrefix: TTopazSourceString = '');
    procedure ConsumeNumberOrChar(const AIsChar: Boolean = false);

    function Tokenize(ALimit: Int64 = 0): TTopazSourceTokenArray;
    function NextTokens: TTopazSourceTokenArray;

    function NextToken: TTopazSourceToken;
    function PeekToken: TTopazSourceToken;
    function TokensAvailable: Boolean; inline;

    property Current: TTopazSourceChar read FCurrent;
  end;

  function TokensToString(const ATokens: TTopazSourceTokenArray): TTopazSourceString;

implementation

function TokensToString(const ATokens: TTopazSourceTokenArray
  ): TTopazSourceString;
var
  i: SizeInt;
begin
  Result := '';

  for i := Low(ATokens) to High(ATokens) do
    Result += TTopazSourceString(ATokens[i].Kind) + ':"' + ATokens[i].Term + '" ' + LineEnding;

  Result := Trim(Result);
end;

{ ETopazLexerError }

constructor ETopazLexerError.Create(const AStart, AEnd: TTopazSourcePosition;
  const ACode: TTopazSourceSize; const AMsg: TTopazSourceString;
  const AInterpreter: TObject);
begin
  FName := 'Lexer Error';

  inherited Create(AStart, AEnd, AMsg, ACode, AInterpreter);
end;

{ TTopazSourceLexer }

constructor TTopazSourceLexer.Create(const AFileName, ACode: TTopazSourceString
  );
begin
  inherited Create;

  FTokens := TTopazSourceTokenList.Create();

  Load(AFileName, ACode);
end;

constructor TTopazSourceLexer.Create;
begin
  inherited Create;

  FTokens := TTopazSourceTokenList.Create();

  FExtraStopChars := [];
  FFileName := '';
  FCode := '';
  FCurrent := #0;
  FPosition := TTopazSourcePosition.Create('', '');
  SetLength(FNextTokens, 0);
  FNextTokenPos := 0;
end;

destructor TTopazSourceLexer.Destroy;
begin
  FTokens.Free;

  inherited Destroy;
end;

procedure TTopazSourceLexer.Load(const AFileName, ACode: TTopazSourceString);
begin
  FFileName := AFileName;
  FCode := ACode;
  FExtraStopChars := [];
  FCurrent := #0;
  FTokens.Clear;
  FPosition := TTopazSourcePosition.Create(ACode, AFileName);
  SetLength(FNextTokens, 0);
  FNextTokenPos := 0;

  Next;
end;

function TTopazSourceLexer.Clone: TTopazSourceLexer;
begin
  Result := TTopazSourceLexer.Create;

  Result.FExtraStopChars := FExtraStopChars;
  Result.FFileName := FFileName;
  Result.FCode := FCode;
  Result.FCurrent := FCurrent;
  Result.FPosition := FPosition;
  Result.FNextTokens := Copy(FNextTokens, 0, Length(FNextTokens));
  Result.FNextTokenPos := FNextTokenPos;
  Result.FTokens.Assign(FTokens);
end;

procedure TTopazSourceLexer.Assign(const ALexer: TTopazSourceLexer);
begin
  FExtraStopChars := ALexer.FExtraStopChars;
  FFileName := ALexer.FFileName;
  FCode := ALexer.FCode;
  FCurrent := ALexer.FCurrent;
  FPosition := ALexer.FPosition;
  FNextTokens := Copy(ALexer.FNextTokens, 0, Length(ALexer.FNextTokens));
  FNextTokenPos := ALexer.FNextTokenPos;
  FTokens.Assign(ALexer.FTokens);
end;

procedure TTopazSourceLexer.Next;
begin
  FPosition.Next(FCurrent);

  if FPosition.Index <= Length(FCode) then
    FCurrent := FCode[FPosition.Index]
  else
    FCurrent := #0;
end;

procedure TTopazSourceLexer.SkipSingleComment;
begin
  Next;

  while not (FCurrent in [#0, #10, #13]) do Next;

  Next;
  if FCurrent = #10 then Next;
end;

procedure TTopazSourceLexer.SkipMultiComment;
var
  sp: TTopazSourcePosition;
  isdoc: Boolean = false;
  docc: TTopazSourceString = '';
  exb: SizeInt = 0;
begin
  sp := FPosition;
  Next;

  if FCurrent = '*' then begin
    Next;
    if FCurrent = '*' then begin
      isdoc := true;
      Next;
    end;
  end;

  while FCurrent <> #0 do begin
    if FCurrent = '}' then begin
      if exb < 1 then break
      else exb -= 1;
    end else if FCurrent = '{' then exb += 1;

    if isdoc then
      docc += FCurrent;

    Next;
  end;

  if FCurrent <> '}' then
    raise ETopazLexerError.Create(sp, FPosition, TOPAZ_SOURCE_EXPECTED, WideFormat(TOPAZ_RS_SOURCE_EXPECTED, ['}', IfThen(FCurrent = #0, 'EOF', FCurrent)]), nil);

  if isdoc then
    FTokens.Add(TTopazSourceToken.Create(stkDocComment, Trim(docc), sp, FPosition));

  Next;
end;

procedure TTopazSourceLexer.ConsumeString;
var
  sp: TTopazSourcePosition;
  str: TTopazSourceString = '';
begin
  sp := FPosition;
  Next;

  while not (FCurrent in [#0, #39]) do begin
    str += FCurrent;
    Next;
  end;

  if FCurrent <> #39 then
    raise ETopazLexerError.Create(sp, FPosition, TOPAZ_SOURCE_EXPECTED, WideFormat(TOPAZ_RS_SOURCE_EXPECTED, [#39'', IfThen(FCurrent = #0, 'EOF', FCurrent)]), nil);

  if Length(str) < 2 then begin
    if Length(str) = 1 then
      FTokens.Add(TTopazSourceToken.Create(stkChar, IntToStr(Word(str[1])){%H-}, sp, FPosition))
    else
      FTokens.Add(TTopazSourceToken.Create(stkChar, '0', sp, FPosition));
  end else FTokens.Add(TTopazSourceToken.Create(stkString, str, sp, FPosition));

  Next;
end;

procedure TTopazSourceLexer.ConsumeEnhancedString;
var
  sp, cp: TTopazSourcePosition;
  str: TTopazSourceString = '';
  hexstr: TTopazSourceString;
  isu, islongu: Boolean;
  sublex: TTopazSourceLexer;
  tok: TTopazSourceToken;

  procedure CheckHexChar; inline;
  begin
    if not (FCurrent in ['0'..'9', 'a'..'f', 'A'..'F']) then
      raise ETopazLexerError.Create(sp, FPosition, TOPAZ_SOURCE_INVALID_ESCAPE, WideFormat(TOPAZ_RS_SOURCE_INVALID_ESCAPE, [hexstr]), nil);
  end;

begin
  sp := FPosition;
  Next;

  while not (FCurrent in [#0, '"']) do begin
    case FCurrent of
      '\': begin
        Next;

        case FCurrent of
          '0': str += #0;
          'b', 'B': str += #8;
          't', 'T': str += #9;
          'n', 'N': str += #10;
          'v', 'V': str += #11;
          'f', 'F': str += #12;
          'r', 'R': str += #13;
          'x', 'X', 'u', 'U': begin
            isu := FCurrent in ['u', 'U'];
            islongu := FCurrent = 'U';

            Next;
            hexstr := FCurrent;
            CheckHexChar;
            Next;
            hexstr += FCurrent;
            CheckHexChar;

            if isu then begin
              Next;
              hexstr += FCurrent;
              CheckHexChar;
              Next;
              hexstr += FCurrent;
              CheckHexChar;

              if islongu then begin
                Next;
                hexstr += FCurrent;
                CheckHexChar;
                Next;
                hexstr += FCurrent;
                CheckHexChar;
              end;
            end;

            try
              str += UTF8ToUTF16(UnicodeToUTF8(StrToDWord('$' + hexstr{%H-})));
            except
              raise ETopazLexerError.Create(sp, FPosition, TOPAZ_SOURCE_INVALID_CODEPOINT, WideFormat(TOPAZ_RS_SOURCE_INVALID_CODEPOINT, [TopazUpperCase(hexstr)]), nil);
            end;
          end;
          else str += FCurrent;
        end;
      end;
      '$': begin
        cp := FPosition;
        Next;

        if FCurrent = '{' then begin
          tok := TTopazSourceToken.Create(stkInterpolationStart, '${', cp, FPosition);
          Next;
          FTokens.Add(TTopazSourceToken.Create(stkEnhancedString, str, sp, FPosition));
          str := '';
          FTokens.Add(tok);

          sublex := Clone;
          try
            sublex.FExtraStopChars := ['}'];

            while sublex.TokensAvailable do begin
              tok := sublex.NextToken;
              if tok.Kind in [stkNone, stkEOF] then break;

              FTokens.Add(tok);
            end;

            FPosition := sublex.FPosition;
            FCurrent := sublex.FCurrent;
            sp := FPosition;
          finally
            sublex.Free;
          end;

          if FCurrent <> '}' then
            raise ETopazLexerError.Create(sp, FPosition, TOPAZ_SOURCE_EXPECTED, WideFormat(TOPAZ_RS_SOURCE_EXPECTED, ['}' + '', IfThen(FCurrent = #0, 'EOF', FCurrent)]), nil);

          FTokens.Add(TTopazSourceToken.Create(stkInterpolationEnd, '}', FPosition, FPosition));
        end else str += '$' + FCurrent;
      end;
      else str += FCurrent;
    end;

    Next;
  end;

  if FCurrent <> '"' then
    raise ETopazLexerError.Create(sp, FPosition, TOPAZ_SOURCE_EXPECTED, WideFormat(TOPAZ_RS_SOURCE_EXPECTED, ['"' + '', IfThen(FCurrent = #0, 'EOF', FCurrent)]), nil);

  FTokens.Add(TTopazSourceToken.Create(stkEnhancedString, str, sp, FPosition));
  Next;
end;

procedure TTopazSourceLexer.ConsumeIdentifier(const AKeywords: Boolean;
  const ExtraPrefix: TTopazSourceString);
var
  sp: TTopazSourcePosition;
  str: TTopazSourceString = '';

  procedure AddToken(const AKind: TTopazSourceTokenKind); inline;
  begin
    FTokens.Add(TTopazSourceToken.Create(AKind, str, sp, FPosition));
  end;

begin
  sp := FPosition;

  str := ExtraPrefix;

  while (FCurrent <> #0) and (TCharacter.IsLetterOrDigit(FCurrent) or (FCurrent in ['_'])) do begin
    str += FCurrent;
    Next;
  end;

  if AKeywords then
  case UTF8UpperCase(str) of
    'BEGIN': AddToken(stkBegin);
    'END': AddToken(stkEnd);
    'DIV': AddToken(stkDivI);
    'MOD': AddToken(stkMod);
    'TYPE': AddToken(stkType);
    'SHL': AddToken(stkShl);
    'SHR': AddToken(stkShr);
    'NOT': AddToken(stkNot);
    'IN': AddToken(stkIn);
    'IS': AddToken(stkIs);
    'AS': AddToken(stkAs);
    'AND': AddToken(stkAnd);
    'OR': AddToken(stkOR);
    'OF': AddToken(stkOf);
    'XOR': AddToken(stkXor);
    'IF': AddToken(stkIf);
    'THEN': AddToken(stkThen);
    'FOR': AddToken(stkFor);
    'WHILE': AddToken(stkWhile);
    'REPEAT': AddToken(stkRepeat);
    'UNTIL': AddToken(stkUntil);
    'DO': AddToken(stkDo);
    'TO': AddToken(stkTo);
    'DOWNTO': AddToken(stkDownto);
    'BREAK': AddToken(stkBreak);
    'CONTINUE': AddToken(stkContinue);
    'CASE': AddToken(stkCase);
    'ARRAY': AddToken(stkArray);
    'NIL': AddToken(stkNil);
    'TRUE': AddToken(stkTrue);
    'FALSE': AddToken(stkFalse);
    'VAR': AddToken(stkVar);
    'VARARGS': AddToken(stkVarArgs);
    'CONST': AddToken(stkConst);
    'CLASS': AddToken(stkClass);
    'INTERFACE': AddToken(stkInterface);
    'SPECIALIZE': AddToken(stkSpecialize);
    'SELF': AddToken(stkSelf);
    'INHERITED': AddToken(stkInherited);
    'RESULT': AddToken(stkResult);
    'EXIT': AddToken(stkExit);
    'GENERIC': AddToken(stkGeneric);
    'FUNCTION': AddToken(stkFunction);
    'PROCEDURE': AddToken(stkProcedure);
    'OPERATOR': AddToken(stkOperator);
    'CONSTRUCTOR': AddToken(stkConstructor);
    'DESTRUCTOR': AddToken(stkDestructor);
    'ENUMERATOR': AddToken(stkEnumerator);
    'PROPERTY': AddToken(stkProperty);
    'READ': AddToken(stkRead);
    'WRITE': AddToken(stkWrite);
    'PRIVATE': AddToken(stkPrivate);
    'PROTECTED': AddToken(stkProtected);
    'PUBLIC': AddToken(stkPublic);
    'USE': AddToken(stkUse);
    'PLATFORM': AddToken(stkPlatform);
    'UNIMPLEMENTED': AddToken(stkUnimplemented);
    'DEPRECATED': AddToken(stkDeprecated);
    'EXPERIMENTAL': AddToken(stkExperimental);
    'MESSAGE': AddToken(stkMessage);
    'EXTERNAL': AddToken(stkExternal);
    'RAISE': AddToken(stkRaise);
    'TRY': AddToken(stkTry);
    'EXCEPT': AddToken(stkExcept);
    'FINALLY': AddToken(stkFinally);
    'ON': AddToken(stkOn);
    'WITH': AddToken(stkWith);
    'STATIC': AddToken(stkStatic);
    'ASYNC': AddToken(stkAsync);
    'INLINE': AddToken(stkInline);
    //'AWAIT': AddToken(stkAwait);
    'ABSTRACT': AddToken(stkAbstract);
    'SEALED': AddToken(stkSealed);
    'ELSE': AddToken(stkElse);
    'ASM': AddToken(stkAsm);
    else AddToken(stkIdentifier);
  end else AddToken(stkIdentifier);
end;

procedure TTopazSourceLexer.ConsumeNumberOrChar(const AIsChar: Boolean);
var
  sp, cp, prevpos: TTopazSourcePosition;
  n: TTopazSourceString = '';
  pchr: TTopazSourceChar = #0;
  k: TTopazSourceTokenKind = stkInteger;
  nq: QWord;
  nf: Double;
  ispm: Boolean = false;
  ise: Boolean = false;
  isd: Boolean = false;
  is_num_sep: Boolean = false;
  prev: TTopazSourceChar;

  procedure RaiseInvalidNumSepErr;
  begin
    raise ETopazSourceError.Create(sp, FPosition, TOPAZ_RS_SOURCE_INVALID_USE_NUMSEP, TOPAZ_SOURCE_INVALID_USE_NUMSEP, nil);
  end;

  procedure RaiseInvalidNumErr;
  begin
    raise ETopazSourceError.Create(sp, FPosition, WideFormat(TOPAZ_RS_SOURCE_INVALID_NUMBER, [n]), TOPAZ_SOURCE_INVALID_NUMBER, nil);
  end;

begin
  sp := FPosition;
  if AIsChar then Next;

  case FCurrent of
    '%': begin
      Next;

      if FCurrent = '_' then RaiseInvalidNumSepErr;

      while FCurrent in ['0', '1', '_'] do begin
        if FCurrent = '_' then begin
          if not is_num_sep and (pchr <> '_') then
            is_num_sep := true
          else RaiseInvalidNumSepErr;
        end else begin
          n += FCurrent;
          is_num_sep := false;
        end;

        pchr := FCurrent;
        Next;
      end;

      if pchr = '_' then RaiseInvalidNumSepErr;

      n := '%' + n;
      if not TryStrToQWord(n, nq) then
        RaiseInvalidNumErr;

      n := IntToStr(nq);
    end;
    '&': begin
      Next;

      while FCurrent in ['0'..'7'] do begin
        n += FCurrent;
        Next;
      end;

      n := '&' + n;
      if n = '&' then begin
        if FCurrent = '$' then begin
          Next;
          ConsumeIdentifier(false, '$');
        end else ConsumeIdentifier(false);
        exit;
      end else if not TryStrToQWord(n, nq) then
        RaiseInvalidNumErr;

      n := IntToStr(nq);
    end;
    '$': begin
      Next;

      while FCurrent in ['0'..'9', 'A'..'F', 'a'..'f'] do begin
        n += FCurrent;
        Next;
      end;

      n := '$' + n;
      if not TryStrToQWord(n, nq) then
        RaiseInvalidNumErr;

      n := IntToStr(nq);
    end;
    '0'..'9': begin
      n := FCurrent;
      Next;

      while FCurrent in ['0'..'9'] do begin
        n += FCurrent;
        Next;
      end;

      cp := FPosition;

      if FCurrent in ['.', 'E', 'e'] then begin
        if FCurrent = '.' then begin
          prevpos := FPosition;
          Next;
          if FCurrent = '.' then begin
            if AIsChar then k := stkChar
            else k := stkInteger;

            FTokens.Add(TTopazSourceToken.Create(k, n, sp, cp));
            FTokens.Add(TTopazSourceToken.Create(stkRangeDots, '..', sp, FPosition));
            Next;

            exit;
          end else begin
            prev := FCurrent;
            k := stkFloat;
            n += '.' + FCurrent;
            isd := true;
            Next;

            //if not (FCurrent in ['0'..'9', '.', '+', '-']) or ((prev = FCurrent) and (prev in ['E', 'e'])) then begin
            //  FTokens.Add(TTopazSourceToken.Create(stkDot, '.', prevpos, prevpos));
            //  ConsumeIdentifier(true, IfThen(prev in ['0'..'9', '.', '+', '-'], '', prev));
            //  exit;
            //end;
          end;
        end else begin
          k := stkFloat;
          n += FCurrent;

          if FCurrent in ['E', 'e'] then ise := true
          else ispm := true;

          Next;
        end;
                      //type x = 4e5..$1009;
        while FCurrent in ['0'..'9', '.', 'E', 'e', '+', '-'] do begin
          if (FCurrent = '.') and (ise or ispm or isd) then break;
          if ispm and (FCurrent in ['+', '-', '.']) then break;
          if ise and not (FCurrent in ['+', '-', '0'..'9']) then break;
          if FCurrent in ['E', 'e'] then ise := true;
          if FCurrent in ['+', '-'] then
            if ise then ispm := true
            else break;

          n += FCurrent;
          Next;
        end;

        if not TryStrToFloat(n, nf, TopazConvertFormatSettings) then
          RaiseInvalidNumErr;
      end;
    end;
    else raise ETopazLexerError.Create(sp, FPosition, TOPAZ_SOURCE_EXPECTED, WideFormat(TOPAZ_RS_SOURCE_EXPECTED, ['DIGIT', IfThen(FCurrent = #0, 'EOF', FCurrent)]), nil);
  end;

  if AIsChar and (k = stkFloat) then
    raise ETopazLexerError.Create(sp, FPosition, TOPAZ_SOURCE_EXPECTED, WideFormat(TOPAZ_RS_SOURCE_EXPECTED, ['ORDINAL', n]), nil);

  if AIsChar then k := stkChar;

  FTokens.Add(TTopazSourceToken.Create(k, n, sp, FPosition));
end;

function TTopazSourceLexer.Tokenize(ALimit: Int64): TTopazSourceTokenArray;
var
  p: TTopazSourcePosition;
  islimit, extrastopped: boolean;

  procedure AddToken(const AKind: TTopazSourceTokenKind; const ATerm: TTopazSourceString); inline;
  begin
    FTokens.Add(TTopazSourceToken.Create(AKind, ATerm, p, FPosition));
  end;

begin
  islimit := ALimit > 0;
  extrastopped := false;
  FTokens.Clear;

  while (FCurrent <> #0) and (not islimit or (islimit and (ALimit > 0))) do begin
    p := FPosition;

    if FCurrent in FExtraStopChars then begin
      extrastopped := true;
      break;
    end;

    case FCurrent of
      #9..#13, #32, #133, #160, #5760, #8192..#8202, #8232, #8233,
      #8239, #8287, #12288: Next; // whitespace
      '/': begin
        Next;
        if FCurrent = '/' then SkipSingleComment
        else if FCurrent = '=' then begin
          AddToken(stkDivEqual, '/=');
          Next;
        end else AddToken(stkDivR, '/');
      end;
      '{': SkipMultiComment;
      '(': begin
        AddToken(stkRoundLeft, FCurrent);
        Next;
      end;
      ')': begin
        AddToken(stkRoundRight, FCurrent);
        Next;
      end;
      '[': begin
        AddToken(stkSquareLeft, FCurrent);
        Next;
      end;
      ']': begin
        AddToken(stkSquareRight, FCurrent);
        Next;
      end;
      '^': begin
        AddToken(stkCaret, FCurrent);
        Next;
      end;
      '@': begin
        AddToken(stkAt, FCurrent);
        Next;
      end;
      ',': begin
        AddToken(stkComma, FCurrent);
        Next;
      end;
      '.': begin
        Next;
        if FCurrent = '.' then begin
          AddToken(stkRangeDots, '..');
          Next;
        end else AddToken(stkDot, '.');
      end;
      '?': begin
        Next;
        if FCurrent = '?' then begin
          AddToken(stkNilCoalescing, '??');
          Next;
        end else AddToken(stkNilConditional, '?');
      end;
      ';': begin
        AddToken(stkSemicolon, FCurrent);
        Next;
      end;
      ':': begin
        Next;
        if FCurrent = '=' then begin
          AddToken(stkAssign, ':=');
          Next;
        end else AddToken(stkColon, ':');
      end;
      '+': begin
        Next;
        if FCurrent = '=' then begin
          AddToken(stkPlusEqual, '+=');
          Next;
        end else AddToken(stkPlus, '+');
      end;
      '-': begin
        Next;
        if FCurrent = '=' then begin
          AddToken(stkMinusEqual, '-=');
          Next;
        end else AddToken(stkMinus, '-');
      end;
      '*': begin
        Next;
        if FCurrent = '=' then begin
          AddToken(stkAsteriskEqual, '*=');
          Next;
        end else if FCurrent = '*' then begin
          AddToken(stkPower, '**');
          Next;
        end else AddToken(stkAsterisk, '*');
      end;
      '=': begin
        Next;
        if FCurrent = '>' then begin
          AddToken(stkArrow, '=>');
          Next;
        end else AddToken(stkEqual, '=');
      end;
      '<': begin
        Next;
        if FCurrent = '>' then begin
          AddToken(stkNotEqual, '<>');
          Next;
        end else if FCurrent = '=' then begin
          AddToken(stkLessEqual, '<=');
          Next;
        end else if FCurrent = '<' then begin
          AddToken(stkShl, 'SHL');
          Next;
        end else AddToken(stkLess, '<');
      end;
      '>': begin
        Next;
        if FCurrent = '<' then begin
          AddToken(stkDifference, '><');
          Next;
        end else if FCurrent = '=' then begin
          AddToken(stkGreaterEqual, '>=');
          Next;
        end else if FCurrent = '>' then begin
          AddToken(stkShl, 'SHR');
          Next;
        end else AddToken(stkGreater, '<');
      end;
      #39: ConsumeString;
      '"': ConsumeEnhancedString;
      '#': ConsumeNumberOrChar(true);
      '0'..'9', '%', '$', '&': ConsumeNumberOrChar(false);
      else begin
        if TCharacter.IsLetter(FCurrent) or (FCurrent = '_') then
          ConsumeIdentifier
        else begin
          p := FPosition;
          Next;

          raise ETopazLexerError.Create(p, FPosition, TOPAZ_SOURCE_ILLEGAL_CHAR, WideFormat(TOPAZ_RS_SOURCE_ILLEGAL_CHAR, [FCurrent]), nil);
        end;
      end;
    end;

    if islimit then Dec(ALimit);
  end;

  if extrastopped or (not islimit) or (FCurrent = #0) then
    FTokens.Add(TTopazSourceToken.Create(stkEOF, 'EOF', FPosition, TTopazSourcePosition.Empty));

  Result := FTokens.ArrayCopy;
end;

function TTopazSourceLexer.NextTokens: TTopazSourceTokenArray;
begin
  repeat
    Result := Tokenize(1);
  until Length(Result) > 0;
end;

function TTopazSourceLexer.NextToken: TTopazSourceToken;
begin
  if FNextTokenPos = Length(FNextTokens) then begin
    FNextTokens := NextTokens;
    FNextTokenPos := 0;
  end;

  Result := FNextTokens[FNextTokenPos];
  Inc(FNextTokenPos);
end;

function TTopazSourceLexer.PeekToken: TTopazSourceToken;
var
  tpos: SizeInt;
  tlist: TTopazSourceTokenArray;
  curr: TTopazSourceChar;
  pos: TTopazSourcePosition;
begin
  pos := FPosition;
  tpos := FNextTokenPos;
  tlist := Copy(FNextTokens, 0, Length(FNextTokens));
  curr := FCurrent;

  Result := NextToken;

  FPosition := pos;
  FNextTokenPos := tpos;
  FNextTokens := tlist;
  FCurrent := curr;
  FTokens.SetArray(tlist);
end;

function TTopazSourceLexer.TokensAvailable: Boolean;
begin
  Result := (FCurrent <> #0);
end;

end.

