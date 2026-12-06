type
  TLTok = record
    Line, Col, EndLine, EndCol: Integer;
    Kind: Char;                 { i identifier, n number, s string, c comment, d doc comment, p punctuation }
    Text, Low: UnicodeString;
    Raw: TTopazSourceTokenKind;
  end;
  TLToks = array of TLTok;

  TLSym = class
    Kind, Name, Sig, Doc, Parent, TypeName, Bases: UnicodeString;
    Line, Col, EndLine, Order, Indent: Integer;
    IsType, IsFunc: Boolean;
  end;

function LangIsIdent(AChar: System.WideChar): Boolean; inline;
begin
  Result := (AChar in ['A'..'Z', 'a'..'z', '0'..'9', '_', '$', '&']) or (Ord(AChar) > 191);
end;

function LangLexLegacy(const AText: UnicodeString): TLToks;
var
  Lines: TStringList;
  Count: SizeInt;
  L, I, Start, StartLine: SizeInt;
  Line, Buffer: UnicodeString;
  Ch: System.WideChar;
  Open: Boolean;
  Kind: Char;

  procedure Push(ALine, ACol, AEndLine, AEndCol: Integer; AKind: Char; const AValue: UnicodeString);
  begin
    if Count >= Length(Result) then SetLength(Result, Length(Result) * 2 + 64);
    Result[Count].Line := ALine;
    Result[Count].Col := ACol;
    Result[Count].EndLine := AEndLine;
    Result[Count].EndCol := AEndCol;
    Result[Count].Kind := AKind;
    Result[Count].Text := AValue;
    Result[Count].Low := LowerCase(AValue);
    Inc(Count);
  end;

begin
  Result := nil;
  Count := 0;
  Lines := TStringList.Create;
  try
    Lines.Text := UTF8Encode(StringReplace(AText, #13, '', [rfReplaceAll]));
    Open := False;
    Buffer := '';
    StartLine := 0;
    Start := 0;
    Kind := 'c';
    for L := 0 to Lines.Count - 1 do begin
      Line := UTF8Decode(Lines[L]);
      I := 1;
      if Open then begin
        { inside a { } comment that started on an earlier line }
        Start := Pos('}', Line);
        if Start = 0 then begin
          Buffer := Buffer + #10 + Line;
          continue;
        end;
        Buffer := Buffer + #10 + Copy(Line, 1, Start);
        Push(StartLine, Result[Count].Col, L, Start, Kind, Buffer);
        Open := False;
        I := Start + 1;
      end;
      while I <= Length(Line) do begin
        Ch := Line[I];
        if Ch in [' ', #9] then
          Inc(I)
        else if (Ch = '/') and (I < Length(Line)) and (Line[I + 1] = '/') then begin
          Push(L, I - 1, L, Length(Line), 'c', Copy(Line, I, MaxInt));
          I := Length(Line) + 1;
        end else if Ch = '{' then begin
          Start := I;
          Kind := 'c';
          if Copy(Line, I, 3) = '{**' then Kind := 'd';
          while (I <= Length(Line)) and (Line[I] <> '}') do Inc(I);
          if I <= Length(Line) then begin
            Push(L, Start - 1, L, I, Kind, Copy(Line, Start, I - Start + 1));
            Inc(I);
          end else begin
            { open comment: remember its start and wait for the closing brace }
            Open := True;
            StartLine := L;
            Buffer := Copy(Line, Start, MaxInt);
            { placeholder so Push can read the column on close }
            if Count >= Length(Result) then SetLength(Result, Length(Result) * 2 + 64);
            Result[Count].Col := Start - 1;
            I := Length(Line) + 1;
          end;
        end else if Ch in ['''', '"'] then begin
          Start := I;
          Inc(I);
          while (I <= Length(Line)) do begin
            if (Ch = '"') and (Line[I] = '\') then Inc(I, 2)
            else if Line[I] = Ch then begin
              if (Ch = '''') and (I < Length(Line)) and (Line[I + 1] = '''') then Inc(I, 2)
              else break;
            end else Inc(I);
          end;
          Push(L, Start - 1, L, I, 's', Copy(Line, Start, I - Start + 1));
          Inc(I);
        end else if Ch in ['0'..'9'] then begin
          Start := I;
          while (I <= Length(Line)) and (LangIsIdent(Line[I]) or ((Line[I] = '.') and (I < Length(Line)) and (Line[I + 1] in ['0'..'9']))) do Inc(I);
          Push(L, Start - 1, L, I - 1, 'n', Copy(Line, Start, I - Start));
        end else if LangIsIdent(Ch) then begin
          Start := I;
          while (I <= Length(Line)) and LangIsIdent(Line[I]) do Inc(I);
          Push(L, Start - 1, L, I - 1, 'i', Copy(Line, Start, I - Start));
        end else begin
          Start := I;
          if (I < Length(Line)) and (Copy(Line, I, 2) = ':=') then Inc(I, 2)
          else Inc(I);
          Push(L, Start - 1, L, I - 1, 'p', Copy(Line, Start, I - Start));
        end;
      end;
    end;
  finally
    Lines.Free;
  end;
  SetLength(Result, Count);
end;

function LangTokenKind(AKind: TTopazSourceTokenKind): Char;
begin
  case AKind of
    stkComment: Result := 'c';
    stkDocComment: Result := 'd';
    stkString, stkChar, stkEnhancedString: Result := 's';
    stkInteger, stkFloat: Result := 'n';
    stkInterpolationStart, stkInterpolationEnd: Result := 'p';
    stkIdentifier: Result := 'i';
    stkNone, stkEOF: Result := #0;
  else
    if AKind in TOPAZSOURCELEXER_KEYWORDS_TOKENS_SET then Result := 'i'
    else Result := 'p';
  end;
end;

function LangOpLength(const ASource: UnicodeString; AIndex: SizeInt): SizeInt;
const
  Ops3: array[0..3] of UnicodeString = ('<<=', '>>=', '**=', '...');
  Ops2: array[0..19] of UnicodeString = (':=', '<=', '>=', '<>', '=>', '->', '..', '+=', '-=', '*=', '/=',
    '<<', '>>', '**', '?.', '??', '[|', '|]', '!=', '==');
var
  I: SizeInt;
  Piece: UnicodeString;
begin
  Piece := Copy(ASource, AIndex, 3);
  for I := 0 to High(Ops3) do
    if Piece = Ops3[I] then exit(3);
  Piece := Copy(ASource, AIndex, 2);
  for I := 0 to High(Ops2) do
    if Piece = Ops2[I] then exit(2);
  Result := 1;
end;

function LangTokenSource(const AToken: TTopazSourceToken; out ASkip: Integer): UnicodeString;
var
  Source: UnicodeString;
  StartIndex, StopIndex: SizeInt;
begin
  Result := '';
  ASkip := 0;
  Source := AToken.StartPos.FileSource;
  StartIndex := AToken.StartPos.Index;
  StopIndex := AToken.EndPos.Index;
  if (StartIndex < 1) or (StartIndex > Length(Source)) or (StopIndex < StartIndex) then exit(AToken.Term);
  if not (AToken.Kind in [stkString, stkChar, stkEnhancedString, stkComment, stkDocComment, stkInteger, stkFloat, stkIdentifier]) and
     not (AToken.Kind in TOPAZSOURCELEXER_KEYWORDS_TOKENS_SET) then begin
    if AToken.Kind in [stkInterpolationStart, stkInterpolationEnd] then
      exit(Copy(Source, StartIndex, Length(AToken.Term)));
    exit(Copy(Source, StartIndex, LangOpLength(Source, StartIndex)));
  end;
  if (((AToken.Kind in [stkString, stkChar]) and (Source[StartIndex] in ['''', '"'])) or
     (AToken.Kind = stkEnhancedString)) and (StopIndex <= Length(Source)) and (Source[StopIndex] in ['''', '"']) then
    Inc(StopIndex)
  else if (AToken.Kind in [stkComment, stkDocComment]) and (Source[StartIndex] = '{') and
     (StopIndex <= Length(Source)) and (Source[StopIndex] = '}') then
    Inc(StopIndex);
  if (AToken.Kind = stkComment) and (StartIndex > 1) and (Source[StartIndex] = '/') and (Source[StartIndex - 1] = '/') then begin
    Dec(StartIndex);
    ASkip := -1;
  end;
  if (AToken.Kind = stkEnhancedString) and (Source[StartIndex] = '}') then begin
    Inc(StartIndex);
    ASkip := 1;
  end;
  if (AToken.Kind = stkEnhancedString) and (StopIndex > StartIndex + 1) and
     (Source[StopIndex - 2] = '$') and (Source[StopIndex - 1] = '{') then
    Dec(StopIndex, 2);
  Result := Copy(Source, StartIndex, StopIndex - StartIndex);
  while (Result <> '') and (Result[Length(Result)] in [#10, #13]) do Delete(Result, Length(Result), 1);
  if Result = '' then Result := AToken.Term;
end;

type
  TLTokenCollector = class
  public
    Items: array of TTopazSourceToken;
    Count: SizeInt;
    procedure Take(constref AToken: TTopazSourceToken);
  end;

procedure TLTokenCollector.Take(constref AToken: TTopazSourceToken);
begin
  if Count >= Length(Items) then SetLength(Items, Length(Items) * 2 + 64);
  Items[Count] := AToken;
  Inc(Count);
end;

function LangLexReal(const AText: UnicodeString; ALineOffset: Integer): TLToks;
var
  Lexer: TTopazSourceLexer;
  Collector: TLTokenCollector;
  Data: TTopazSourceLexerData;
  Tokens: TTopazSourceTokenArray;
  Merged: array of TTopazSourceToken;
  I, J, K, Count, Cur: SizeInt;
  Skip: Integer;
  Tok: TTopazSourceToken;
  Kind: Char;
  Src: UnicodeString;
begin
  Result := nil;
  Collector := TLTokenCollector.Create;
  Data := TTopazSourceLexerData.Create(nil);
  Lexer := nil;
  try
    Lexer := TTopazSourceLexer.Create('DOCUMENT', AText);
    Lexer.Data := Data;
    Lexer.OnUnusedCodeAnalysis := @Collector.Take;
    Tokens := Lexer.Tokenize(0);
    SetLength(Merged, Length(Tokens) + Collector.Count);
    I := 0;
    J := 0;
    K := 0;
    while (I < Length(Tokens)) or (J < Collector.Count) do begin
      if (J >= Collector.Count) or ((I < Length(Tokens)) and
         (Tokens[I].StartPos.Index <= Collector.Items[J].StartPos.Index)) then begin
        Merged[K] := Tokens[I];
        Inc(I);
      end else begin
        Merged[K] := Collector.Items[J];
        Inc(J);
      end;
      Inc(K);
    end;
    SetLength(Result, K);
    Count := 0;
    for I := 0 to K - 1 do begin
      Tok := Merged[I];
      Kind := LangTokenKind(Tok.Kind);
      if Kind = #0 then continue;
      Src := LangTokenSource(Tok, Skip);
      if Src = '' then continue;
      Result[Count].Line := Tok.StartPos.Line - 1 + ALineOffset;
      Result[Count].Col := Tok.StartPos.Column - 1 + Skip;
      Result[Count].Kind := Kind;
      Result[Count].Raw := Tok.Kind;
      Result[Count].Text := Src;
      Result[Count].Low := LowerCase(Src);
      Result[Count].EndLine := Result[Count].Line;
      Result[Count].EndCol := Result[Count].Col + Length(Src) - 1;
      for Cur := 1 to Length(Src) do
        if (Src[Cur] = #10) or ((Src[Cur] = #13) and ((Cur = Length(Src)) or (Src[Cur + 1] <> #10))) then begin
          Inc(Result[Count].EndLine);
          Result[Count].EndCol := Length(Src) - Cur - 1;
        end;
      Inc(Count);
    end;
    SetLength(Result, Count);
  finally
    Lexer.Free;
    Data.Free;
    Collector.Free;
  end;
end;

function LangLineStart(const AText: UnicodeString; ALine: Integer): SizeInt;
var
  I: SizeInt;
  L: Integer;
begin
  L := 0;
  I := 1;
  while (L < ALine) and (I <= Length(AText)) do begin
    if AText[I] = #10 then Inc(L);
    Inc(I);
  end;
  Result := I;
end;

procedure LangAppendToks(var ADest: TLToks; const ASource: TLToks);
var
  N: SizeInt;
begin
  N := Length(ADest);
  SetLength(ADest, N + Length(ASource));
  for N := 0 to High(ASource) do ADest[Length(ADest) - Length(ASource) + N] := ASource[N];
end;

var
  LangFell: Boolean;

function LangLexChunk(const AText: UnicodeString; AOffset: Integer): TLToks;
var
  Rest, Head, Bad: UnicodeString;
  Offset, ErrLine, Guard: Integer;
  Part: TLToks;
  Cut, After: SizeInt;
  I: SizeInt;
begin
  Result := nil;
  Rest := AText;
  Offset := AOffset;
  Guard := 0;
  while True do begin
    try
      Part := LangLexReal(Rest, Offset);
      LangAppendToks(Result, Part);
      exit;
    except
      on E: ETopazSyntaxError do begin
        LangFell := True;
        ErrLine := E.StartPos.Line - 1;
        Inc(Guard);
        if (ErrLine < 0) or (Guard > 200) then begin
          LangAppendToks(Result, LangLexLegacy(Rest));
          exit;
        end;
        Cut := LangLineStart(Rest, ErrLine);
        After := LangLineStart(Rest, ErrLine + 1);
        Head := Copy(Rest, 1, Cut - 1);
        Bad := Copy(Rest, Cut, After - Cut);
        if Head <> '' then begin
          try
            LangAppendToks(Result, LangLexReal(Head, Offset));
          except
            LangAppendToks(Result, LangLexLegacy(Head));
          end;
        end;
        Part := LangLexLegacy(Bad);
        for I := 0 to High(Part) do begin
          Inc(Part[I].Line, Offset + ErrLine);
          Inc(Part[I].EndLine, Offset + ErrLine);
        end;
        LangAppendToks(Result, Part);
        Rest := Copy(Rest, After, MaxInt);
        Inc(Offset, ErrLine + 1);
        if Rest = '' then exit;
      end;
      on Exception do begin
        LangFell := True;
        LangAppendToks(Result, LangLexLegacy(Rest));
        exit;
      end;
    end;
  end;
end;

var
  LangCacheText: UnicodeString;
  LangCacheToks: TLToks;
  LangSymsList: TList;
  LangIdx: TStringList;
  LangIdxFor: TList;

procedure LangDropDerived;
var
  I: SizeInt;
begin
  if LangSymsList <> nil then begin
    for I := 0 to LangSymsList.Count - 1 do TLSym(LangSymsList[I]).Free;
    FreeAndNil(LangSymsList);
  end;
  LangIdxFor := nil;
end;

function LangFirstLine(const AToks: TLToks; ALine: Integer): SizeInt;
var
  Lo, Hi, Mid: SizeInt;
begin
  Lo := 0;
  Hi := Length(AToks);
  while Lo < Hi do begin
    Mid := (Lo + Hi) div 2;
    if AToks[Mid].Line < ALine then Lo := Mid + 1 else Hi := Mid;
  end;
  Result := Lo;
end;

function LangCountLines(const AText: UnicodeString; ALength: SizeInt): Integer;
var
  I: SizeInt;
begin
  Result := 0;
  for I := 1 to ALength do
    if AText[I] = #10 then Inc(Result);
end;

function LangLexIncremental(const AText: UnicodeString; out AResult: TLToks): Boolean;
var
  OldLen, NewLen, D1, MaxLs, Ls, Q, BN, BO, CS, I, Total, Pos: SizeInt;
  W0, NewBound, OldBound, Delta, I0, I1: Integer;
  Chunk: UnicodeString;
  Mid: TLToks;
  Again: Boolean;
begin
  Result := False;
  OldLen := Length(LangCacheText);
  NewLen := Length(AText);
  if (OldLen = 0) or (Length(LangCacheToks) = 0) then exit;
  D1 := 1;
  while (D1 <= OldLen) and (D1 <= NewLen) and (LangCacheText[D1] = AText[D1]) do Inc(D1);
  MaxLs := OldLen;
  if NewLen < MaxLs then MaxLs := NewLen;
  Dec(MaxLs, D1 - 1);
  Ls := 0;
  while (Ls < MaxLs) and (LangCacheText[OldLen - Ls] = AText[NewLen - Ls]) do Inc(Ls);
  W0 := LangCountLines(AText, D1 - 1);
  BN := NewLen + 1;
  BO := OldLen + 1;
  for Q := NewLen - Ls + 1 to NewLen do
    if AText[Q] = #10 then begin
      BN := Q + 1;
      BO := Q - (NewLen - OldLen) + 1;
      break;
    end;
  NewBound := LangCountLines(AText, BN - 1);
  OldBound := LangCountLines(LangCacheText, BO - 1);
  Delta := NewBound - OldBound;
  repeat
    Again := False;
    I0 := LangFirstLine(LangCacheToks, W0);
    if (I0 > 0) and (LangCacheToks[I0 - 1].EndLine >= W0) then begin
      W0 := LangCacheToks[I0 - 1].Line;
      Again := True;
    end;
  until not Again;
  I1 := LangFirstLine(LangCacheToks, OldBound);
  if I1 < I0 then exit;
  if (I1 > 0) and (LangCacheToks[I1 - 1].EndLine >= OldBound) and (I1 > I0) then exit;
  CS := LangLineStart(AText, W0);
  if BN - CS > NewLen div 2 + 400 then exit;
  Chunk := Copy(AText, CS, BN - CS);
  LangFell := False;
  Mid := nil;
  if Chunk <> '' then Mid := LangLexChunk(Chunk, W0);
  if LangFell then exit;
  if (Length(Mid) > 0) and (Mid[High(Mid)].EndLine > Mid[High(Mid)].Line) and (Mid[High(Mid)].EndLine >= NewBound - 1) then exit;
  Total := I0 + Length(Mid) + (Length(LangCacheToks) - I1);
  SetLength(AResult, Total);
  Pos := 0;
  for I := 0 to I0 - 1 do begin
    AResult[Pos] := LangCacheToks[I];
    Inc(Pos);
  end;
  for I := 0 to High(Mid) do begin
    AResult[Pos] := Mid[I];
    Inc(Pos);
  end;
  for I := I1 to High(LangCacheToks) do begin
    AResult[Pos] := LangCacheToks[I];
    Inc(AResult[Pos].Line, Delta);
    Inc(AResult[Pos].EndLine, Delta);
    Inc(Pos);
  end;
  Result := True;
end;

function LangLex(const AText: UnicodeString): TLToks;
var
  Fresh: TLToks;
begin
  if (LangCacheText <> '') and (Length(AText) = Length(LangCacheText)) and (AText = LangCacheText) then exit(LangCacheToks);
  Fresh := nil;
  if not LangLexIncremental(AText, Fresh) then begin
    LangFell := False;
    Fresh := LangLexChunk(AText, 0);
  end;
  LangDropDerived;
  LangCacheText := AText;
  LangCacheToks := Fresh;
  Result := Fresh;
end;

function LangKeywordList: UnicodeString;
var
  I: SizeInt;
begin
  Result := 'enum';
  for I := Low(TOPAZSOURCELEXER_KEYWORDS) to High(TOPAZSOURCELEXER_KEYWORDS) do
    Result := Result + ' ' + LowerCase(TOPAZSOURCELEXER_KEYWORDS[I]);
end;

function LangClean(const AText: UnicodeString): UnicodeString;
begin
  Result := StringReplace(StringReplace(StringReplace(AText, '|', ' ', [rfReplaceAll]), #10, #9, [rfReplaceAll]), #13, '', [rfReplaceAll]);
end;

function LangDocText(const ARaw: UnicodeString): UnicodeString;
begin
  Result := ARaw;
  if Copy(Result, 1, 3) = '{**' then Delete(Result, 1, 3)
  else if Copy(Result, 1, 1) = '{' then Delete(Result, 1, 1);
  if (Result <> '') and (Result[Length(Result)] = '}') then Delete(Result, Length(Result), 1);
  Result := Trim(Result);
end;

{ Source text between two token indexes, collapsing whitespace. }
function LangSpan(const AToks: TLToks; AFrom, ATo: SizeInt): UnicodeString;
var
  I: SizeInt;
begin
  Result := '';
  for I := AFrom to ATo do begin
    if AToks[I].Kind in ['c', 'd'] then continue;
    if (Result <> '') and not (AToks[I].Text[1] in [',', ';', ')', ']', '.', ':']) and
       not (Result[Length(Result)] in ['(', '[', '.']) and not ((AToks[I].Text = '(') and (AToks[I - 1].Kind = 'i')) then
      Result := Result + ' ';
    Result := Result + AToks[I].Text;
  end;
end;

function LangSymbolsBuild(const AToks: TLToks): TList;
const
  TypeWords = ' component feature enum record class union event attribute task ';
var
  Syms: TList;
  Scope: TList;           { containers currently open, innermost last }
  I, J, K, Depth, Order: SizeInt;
  Doc: UnicodeString;
  LastLine: Integer;
  Sym: TLSym;
  Kw: UnicodeString;

  function Cont: TLSym;
  begin
    if Scope.Count > 0 then Result := TLSym(Scope[Scope.Count - 1]) else Result := nil;
  end;

  function InnerType: TLSym;
  var
    N: SizeInt;
  begin
    Result := nil;
    for N := Scope.Count - 1 downto 0 do
      if TLSym(Scope[N]).IsType then exit(TLSym(Scope[N]));
  end;

  function NewSym(const AKind: UnicodeString; ATok: SizeInt): TLSym;
  var
    First: SizeInt;
  begin
    Result := TLSym.Create;
    First := ATok;
    while (First > 0) and (AToks[First - 1].Line = AToks[ATok].Line) and not (AToks[First - 1].Kind in ['c', 'd']) do Dec(First);
    Result.Indent := AToks[First].Col;
    Result.Kind := AKind;
    Result.Name := AToks[ATok].Text;
    Result.Line := AToks[ATok].Line;
    Result.Col := AToks[ATok].Col;
    Result.EndLine := 1000000;
    Result.Doc := Doc;
    Result.Order := Order;
    Inc(Order);
    if Cont <> nil then Result.Parent := Cont.Name;
    Syms.Add(Result);
  end;

  procedure PopScopes(ALine, ACol: Integer);
  var
    S: TLSym;
  begin
    while (Scope.Count > 0) and (ACol <= TLSym(Scope[Scope.Count - 1]).Indent) do begin
      S := TLSym(Scope[Scope.Count - 1]);
      S.EndLine := ALine;
      Scope.Delete(Scope.Count - 1);
    end;
  end;

  procedure ParseParams(AOpen: SizeInt; AOwner: TLSym; out ACloseIndex: SizeInt);
  var
    P, Level: SizeInt;
    Names: array of SizeInt;
    TypeStart: SizeInt;
    N: SizeInt;
    TypeText: UnicodeString;
    PSym: TLSym;
    Seen: Boolean;
  begin
    Level := 1;
    P := AOpen + 1;
    Names := nil;
    while (P < Length(AToks)) and (Level > 0) do begin
      if AToks[P].Kind in ['c', 'd'] then begin
        Inc(P);
        continue;
      end;
      if AToks[P].Text = '(' then begin
        Inc(Level);
        Inc(P);
      end else if AToks[P].Text = ')' then begin
        Dec(Level);
        Inc(P);
      end else if (AToks[P].Kind = 'i') and (Level >= 1) and not (AToks[P].Low = 'of') then begin
        SetLength(Names, Length(Names) + 1);
        Names[High(Names)] := P;
        Inc(P);
      end else if (AToks[P].Text = ':') and (Level >= 1) then begin
        TypeStart := P + 1;
        Inc(P);
        Seen := False;
        while (P < Length(AToks)) do begin
          if AToks[P].Kind in ['c', 'd'] then begin Inc(P); continue; end;
          if (AToks[P].Text = '(') then Inc(Level)
          else if (AToks[P].Text = ')') then begin
            if Level = 1 then break;
            Dec(Level);
          end else if ((AToks[P].Text = ',') or (AToks[P].Text = ';') or (AToks[P].Text = ':=')) and (Level = 1) then break;
          Seen := True;
          Inc(P);
        end;
        TypeText := '';
        if Seen then TypeText := LangSpan(AToks, TypeStart, P - 1);
        for N := 0 to High(Names) do begin
          PSym := NewSym('param', Names[N]);
          PSym.Parent := AOwner.Name;
          PSym.TypeName := TypeText;
          PSym.Sig := AToks[Names[N]].Text + ': ' + TypeText;
          PSym.Doc := '';
        end;
        Names := nil;
        if (P < Length(AToks)) and (AToks[P].Text = ')') and (Level = 1) then begin
          Dec(Level);
          Inc(P);
        end;
      end else
        Inc(P);
    end;
    ACloseIndex := P - 1;
  end;

  function ParseVar(AStart: SizeInt; const AKind: UnicodeString): SizeInt;
  var
    P, N: SizeInt;
    Names: array of SizeInt;
    TypeText: UnicodeString;
    S: TLSym;
    Level: SizeInt;
  begin
    P := AStart;
    Names := nil;
    while (P < Length(AToks)) and (AToks[P].Kind = 'i') do begin
      SetLength(Names, Length(Names) + 1);
      Names[High(Names)] := P;
      Inc(P);
      if (P < Length(AToks)) and (AToks[P].Text = ',') then Inc(P) else break;
    end;
    TypeText := '';
    if (P < Length(AToks)) and (AToks[P].Text = ':') then begin
      K := P + 1;
      Level := 0;
      Inc(P);
      while P < Length(AToks) do begin
        if AToks[P].Kind in ['c', 'd'] then begin Inc(P); continue; end;
        if (AToks[P].Text = '(') or (AToks[P].Text = '[') then Inc(Level)
        else if (AToks[P].Text = ')') or (AToks[P].Text = ']') then Dec(Level);
        if (Level <= 0) and ((AToks[P].Text = ';') or (AToks[P].Text = ':=')) then break;
        Inc(P);
      end;
      TypeText := LangSpan(AToks, K, P - 1);
    end else if (P < Length(AToks)) and (AToks[P].Text = ':=') then begin
      K := P + 1;
      if (K < Length(AToks)) and (AToks[K].Kind = 'i') then begin
        TypeText := AToks[K].Text;
        Inc(K);
        while (K + 1 < Length(AToks)) and (AToks[K].Text = '.') and
          (AToks[K + 1].Kind = 'i') do begin
          TypeText := TypeText + '.' + AToks[K + 1].Text;
          Inc(K, 2);
        end;
        if (K >= Length(AToks)) or
          not ((AToks[K].Text = '(') or (AToks[K].Text = ';')) then
          TypeText := '';
      end;
    end;
    for N := 0 to High(Names) do begin
      S := NewSym(AKind, Names[N]);
      S.TypeName := TypeText;
      S.Sig := AKind + ' ' + AToks[Names[N]].Text;
      if TypeText <> '' then S.Sig := S.Sig + ': ' + TypeText;
    end;
    { skip the initializer up to the end of this declaration }
    Level := 0;
    while P < Length(AToks) do begin
      if (AToks[P].Text = '(') or (AToks[P].Text = '[') then Inc(Level)
      else if (AToks[P].Text = ')') or (AToks[P].Text = ']') then Dec(Level)
      else if (AToks[P].Text = ';') and (Level <= 0) then begin
        Inc(P);
        break;
      end;
      if (AToks[P].Low = 'begin') and (Level <= 0) then break;
      Inc(P);
    end;
    Result := P;
  end;

begin
  Syms := TList.Create;
  Scope := TList.Create;
  Order := 0;
  Doc := '';
  LastLine := -1;
  I := 0;
  try
    while I < Length(AToks) do begin
      if AToks[I].Kind = 'd' then begin
        Doc := LangDocText(AToks[I].Text);
        Inc(I);
        continue;
      end;
      if AToks[I].Kind = 'c' then begin
        Inc(I);
        continue;
      end;
      if AToks[I].Line <> LastLine then begin
        PopScopes(AToks[I].Line, AToks[I].Col);
        LastLine := AToks[I].Line;
      end;
      Kw := AToks[I].Low;
      if (AToks[I].Kind = 'i') and ((Kw = 'function') or (Kw = 'method') or (Kw = 'constructor') or
         (Kw = 'destructor') or (Kw = 'generator')) and (I + 1 < Length(AToks)) and
         ((AToks[I + 1].Kind = 'i') or (AToks[I + 1].Text = '(')) then begin
        if AToks[I + 1].Kind = 'i' then J := I + 1 else J := I;
        Sym := NewSym('function', J);
        if J = I then Sym.Name := 'New';
        if Kw = 'method' then Sym.Kind := 'method'
        else if Kw = 'constructor' then Sym.Kind := 'constructor';
        if (Cont <> nil) and Cont.IsType and (Sym.Kind = 'function') then Sym.Kind := 'method';
        Sym.IsFunc := True;
        Sym.Col := AToks[I].Col;
        { skip modifiers like "public" before the keyword is not needed: keyword col is the decl col }
        K := J + 1;
        if (K < Length(AToks)) and (AToks[K].Text = '(') then begin
          Scope.Add(Sym);
          ParseParams(K, Sym, K);
          Scope.Delete(Scope.Count - 1);
        end else
          K := J;
        { return type }
        Depth := K + 1;
        if (Depth < Length(AToks)) and (AToks[Depth].Text = ':') then begin
          J := Depth + 1;
          while (J < Length(AToks)) and (AToks[J].Text <> ';') and (AToks[J].Low <> 'begin') and (AToks[J].Line = AToks[Depth].Line) do Inc(J);
          Sym.TypeName := LangSpan(AToks, Depth + 1, J - 1);
          K := J - 1;
        end;
        Sym.Sig := LangSpan(AToks, I, K);
        Scope.Add(Sym);
        Doc := '';
        I := K + 1;
        continue;
      end;
      if (AToks[I].Kind = 'i') and (Kw = 'property') and (I + 1 < Length(AToks)) and (AToks[I + 1].Kind = 'i') then begin
        Sym := NewSym('property', I + 1);
        Sym.Col := AToks[I].Col;
        J := I + 2;
        if (J < Length(AToks)) and (AToks[J].Text = ':') then begin
          K := J + 1;
          while (K < Length(AToks)) and (AToks[K].Low <> 'get') and (AToks[K].Low <> 'set') and (AToks[K].Text <> ';') do Inc(K);
          Sym.TypeName := LangSpan(AToks, J + 1, K - 1);
        end else
          K := J;
        Sym.Sig := 'property ' + Sym.Name;
        if Sym.TypeName <> '' then Sym.Sig := Sym.Sig + ': ' + Sym.TypeName;
        Doc := '';
        I := K;
        continue;
      end;
      if (AToks[I].Kind = 'i') and ((Kw = 'var') or (Kw = 'const')) and (I + 1 < Length(AToks)) and (AToks[I + 1].Kind = 'i') then begin
        J := ParseVar(I + 1, UnicodeString(Kw));
        { var/const blocks: further "Name: Type;" entries indented under the keyword }
        while (J + 1 < Length(AToks)) and (AToks[J].Kind = 'i') and (AToks[J].Col > AToks[I].Col) and
              (AToks[J].Line > AToks[I].Line) and ((AToks[J + 1].Text = ':') or (AToks[J + 1].Text = ':=') or (AToks[J + 1].Text = ',')) do
          J := ParseVar(J, UnicodeString(Kw));
        Doc := '';
        I := J;
        continue;
      end;
      if (AToks[I].Kind = 'i') and (Kw = 'use') then begin
        J := I + 1;
        while (J < Length(AToks)) and (AToks[J].Text <> ';') do begin
          if (AToks[J].Kind = 'i') and ((J = I + 1) or (AToks[J - 1].Text = ',')) then begin
            K := J;
            while (K + 2 < Length(AToks)) and (AToks[K + 1].Text = '.') and (AToks[K + 2].Kind = 'i') do Inc(K, 2);
            Sym := NewSym('module', J);
            Sym.Name := LangSpan(AToks, J, K);
            Sym.Sig := 'use ' + Sym.Name;
            Sym.Parent := '';
            J := K;
          end;
          Inc(J);
        end;
        Doc := '';
        I := J;
        continue;
      end;
      if (AToks[I].Kind = 'i') and (I + 3 < Length(AToks)) and (AToks[I + 1].Text = '=') and
         (AToks[I + 2].Low = 'array') and (AToks[I + 3].Low = 'of') then begin
        K := I + 4;
        while (K < Length(AToks)) and (AToks[K].Text <> ';') do Inc(K);
        Sym := NewSym('type', I);
        Sym.TypeName := LangSpan(AToks, I + 2, K - 1);
        Sym.Sig := 'type ' + Sym.Name + ' = ' + Sym.TypeName;
        Doc := '';
        I := K;
        continue;
      end;
      if (AToks[I].Kind = 'i') and (I > 0) and (I + 1 < Length(AToks)) and (AToks[I + 1].Text = ':') and
         (AToks[I - 1].Line < AToks[I].Line) and (Cont <> nil) and Cont.IsType and
         ((Cont.TypeName = 'attribute') or (Cont.TypeName = 'record') or (Cont.TypeName = 'union')) then begin
        I := ParseVar(I, 'var');
        Doc := '';
        continue;
      end;
      { type declaration: Name = component(...) / enum (...) / feature ... }
      if (AToks[I].Kind = 'i') and (I + 2 < Length(AToks)) and (AToks[I + 1].Text = '=') and
         (AToks[I + 2].Kind = 'i') and (Pos(' ' + AToks[I + 2].Low + ' ', TypeWords) > 0) then begin
        Sym := NewSym('type', I);
        Sym.IsType := True;
        Sym.TypeName := AToks[I + 2].Low;
        J := I + 3;
        if (J < Length(AToks)) and (AToks[J].Text = '(') then begin
          K := J + 1;
          while (K < Length(AToks)) and (AToks[K].Text <> ')') do Inc(K);
          Sym.Bases := LangSpan(AToks, J + 1, K - 1);
          J := K + 1;
        end;
        Sym.Sig := LangSpan(AToks, I, J - 1);
        if Sym.TypeName = 'enum' then begin
          { enum members become constants of the type }
          K := I + 3;
          while (K < Length(AToks)) and (AToks[K].Text <> ';') do begin
            if (AToks[K].Kind = 'i') and ((AToks[K - 1].Text = '(') or (AToks[K - 1].Text = ',')) then begin
              Sym.EndLine := AToks[K].Line;
              K += 0;
              with NewSym('enummember', K) do begin
                Parent := Sym.Name;
                TypeName := Sym.Name;
                Sig := Sym.Name + '.' + AToks[K].Text;
              end;
            end;
            Inc(K);
          end;
          Sym.EndLine := 1000000;
          Sym.IsType := False;
          Doc := '';
          I := K;
          continue;
        end;
        Scope.Add(Sym);
        Doc := '';
        I := J;
        continue;
      end;
      if (AToks[I].Kind = 'i') and ((Kw = 'end') or (Kw = 'begin')) then
        Doc := ''
      else if (AToks[I].Kind <> 'i') or (AToks[I].Line <> LastLine) then
        ;
      if Kw <> 'public' then if (Kw <> 'private') then if Kw <> 'protected' then if Kw <> 'published' then
        if AToks[I].Kind <> 'c' then
          if (Kw <> 'type') and (Kw <> 'of') then Doc := '';
      Inc(I);
    end;
    while Scope.Count > 0 do begin
      TLSym(Scope[Scope.Count - 1]).EndLine := 1000000;
      Scope.Delete(Scope.Count - 1);
    end;
  finally
    Scope.Free;
  end;
  Result := Syms;
end;

function LangSymbols(const AToks: TLToks): TList;
begin
  if (Pointer(AToks) <> nil) and (Pointer(AToks) = Pointer(LangCacheToks)) then begin
    if LangSymsList = nil then LangSymsList := LangSymbolsBuild(AToks);
    exit(LangSymsList);
  end;
  Result := LangSymbolsBuild(AToks);
end;

procedure LangFreeSyms(ASyms: TList);
var
  I: SizeInt;
begin
  if ASyms = LangSymsList then exit;
  if ASyms = LangIdxFor then LangIdxFor := nil;
  for I := 0 to ASyms.Count - 1 do TLSym(ASyms[I]).Free;
  ASyms.Free;
end;

function LangIsLocalKind(const AKind: UnicodeString): Boolean;
begin
  Result := (AKind = 'param') or (AKind = 'var') or (AKind = 'const');
end;

function LangTokenAt(const AToks: TLToks; ALine, ACol: Integer): SizeInt;
var
  I: SizeInt;
begin
  Result := -1;
  for I := 0 to High(AToks) do
    if (AToks[I].Kind = 'i') and (AToks[I].Line = ALine) and (AToks[I].Col <= ACol) and (AToks[I].EndCol >= ACol - 0) and
       (AToks[I].EndCol >= ACol) then
      exit(I);
end;

function LangLine(const AText: UnicodeString; ALine: Integer): UnicodeString;
var
  Lines: TStringList;
begin
  Lines := TStringList.Create;
  try
    Lines.Text := UTF8Encode(StringReplace(AText, #13, '', [rfReplaceAll]));
    if (ALine >= 0) and (ALine < Lines.Count) then Result := UTF8Decode(Lines[ALine])
    else Result := '';
  finally
    Lines.Free;
  end;
end;

{ Collects the receiver chain before AEnd, e.g. Self.Items.Add. }
function LangChainBefore(const ALine: UnicodeString; AEnd: Integer): TStringArray;
var
  P: Integer;
  Parts: array of UnicodeString;
  Word: UnicodeString;
  Depth: Integer;
begin
  Result := nil;
  Parts := nil;
  P := AEnd;
  while P > 0 do begin
    { skip balanced call parentheses/brackets: Foo(1).Bar }
    if ALine[P] in [')', ']'] then begin
      Depth := 0;
      while P > 0 do begin
        if ALine[P] in [')', ']'] then Inc(Depth)
        else if ALine[P] in ['(', '['] then begin
          Dec(Depth);
          if Depth = 0 then break;
        end;
        Dec(P);
      end;
      Dec(P);
    end;
    Word := '';
    while (P > 0) and LangIsIdent(ALine[P]) do begin
      Word := ALine[P] + Word;
      Dec(P);
    end;
    if Word = '' then break;
    SetLength(Parts, Length(Parts) + 1);
    Parts[High(Parts)] := Word;
    if (P > 0) and (ALine[P] = '.') then Dec(P) else break;
  end;
  SetLength(Result, Length(Parts));
  for P := 0 to High(Parts) do
    Result[High(Parts) - P] := UTF8Encode(Parts[P]);
end;

function LangFindType(ASyms: TList; const AName: UnicodeString): TLSym;
var
  I: SizeInt;
begin
  Result := nil;
  for I := 0 to ASyms.Count - 1 do
    if TLSym(ASyms[I]).IsType and (LowerCase(TLSym(ASyms[I]).Name) = LowerCase(AName)) then exit(TLSym(ASyms[I]));
end;

function LangInnermost(ASyms: TList; ALine: Integer; AFuncOnly: Boolean): TLSym;
var
  I: SizeInt;
  S: TLSym;
begin
  Result := nil;
  for I := 0 to ASyms.Count - 1 do begin
    S := TLSym(ASyms[I]);
    if (S.IsFunc or (S.IsType and not AFuncOnly)) and (S.Line <= ALine) and (ALine <= S.EndLine) then
      if (Result = nil) or (S.Line >= Result.Line) then Result := S;
  end;
end;

{ Visible symbols named AName at ALine (locals of the enclosing function first). }
function LangResolve(ASyms: TList; const AName: UnicodeString; ALine: Integer): TLSym;
var
  I: SizeInt;
  S: TLSym;
  Fn: TLSym;
begin
  Result := nil;
  Fn := LangInnermost(ASyms, ALine, True);
  if Fn <> nil then
    for I := 0 to ASyms.Count - 1 do begin
      S := TLSym(ASyms[I]);
      if (LowerCase(S.Name) = LowerCase(AName)) and (S.Parent = Fn.Name) and (S.Line <= ALine) and
         LangIsLocalKind(S.Kind) then Result := S;
    end;
  if Result <> nil then exit;
  for I := 0 to ASyms.Count - 1 do begin
    S := TLSym(ASyms[I]);
    if (LowerCase(S.Name) = LowerCase(AName)) and (S.Parent = '') then Result := S;
  end;
  if Result = nil then
    for I := 0 to ASyms.Count - 1 do begin
      S := TLSym(ASyms[I]);
      if LowerCase(S.Name) = LowerCase(AName) then exit(S);
    end;
end;

procedure LangCollectMembers(ASyms: TList; const ATypeName: UnicodeString; AOut: TList; ADepth: Integer);
var
  I: SizeInt;
  T: TLSym;
  Bases: TStringArray;
  Base: String;
begin
  if ADepth > 6 then exit;
  for I := 0 to ASyms.Count - 1 do
    if (LowerCase(TLSym(ASyms[I]).Parent) = LowerCase(ATypeName)) and (TLSym(ASyms[I]).Kind <> 'param') and
       (TLSym(ASyms[I]).Kind <> 'var') or ((TLSym(ASyms[I]).Kind = 'var') and (LowerCase(TLSym(ASyms[I]).Parent) = LowerCase(ATypeName)) and
        (LangFindType(ASyms, ATypeName) <> nil)) then
      if LowerCase(TLSym(ASyms[I]).Parent) = LowerCase(ATypeName) then AOut.Add(ASyms[I]);
  T := LangFindType(ASyms, ATypeName);
  if (T <> nil) and (T.Bases <> '') then begin
    Bases := SplitString(String(UTF8Encode(T.Bases)), ',');
    for Base in Bases do
      LangCollectMembers(ASyms, UTF8Decode(Trim(Base)), AOut, ADepth + 1);
  end;
end;

function LangItem(const AKind, ALabel, ADetail, ADoc, AInsert: UnicodeString): UnicodeString;
begin
  Result := LangClean(AKind) + '|' + LangClean(ALabel) + '|' + LangClean(ADetail) + '|' + LangClean(ADoc) + '|' + LangClean(AInsert);
end;

{ Strings: Text, Line, Column. }
function LangArgs(const AArgs: TTopazXObjectArray; out AText: UnicodeString; out ALine, ACol: Integer): Boolean;
begin
  AText := TextArg(AArgs, 0);
  ALine := Integer(TextInt(AArgs, 1));
  ACol := Integer(TextInt(AArgs, 2));
  Result := True;
end;


procedure ReleaseLangProject;
begin
  FreeAndNil(LangProject);
  LangParses := 0;
end;

function LangDocumentPath(const AText: UnicodeString): UnicodeString;
var
  Toks: TLToks;
  I: SizeInt;
begin
  Result := 'DOCUMENT';
  Toks := LangLex(AText);
  I := 0;
  while (I < Length(Toks)) and (Toks[I].Kind in ['c', 'd']) do Inc(I);
  if (I + 1 >= Length(Toks)) or (Toks[I].Low <> 'module') then exit;
  Inc(I);
  Result := Toks[I].Text;
  while (I + 2 < Length(Toks)) and (Toks[I + 1].Text = '.') do begin
    Result := Result + '.' + Toks[I + 2].Text;
    Inc(I, 2);
  end;
  Result := Result + '.tpz';
end;

{ Diagnostics(Text, [Path]) -> ["line|col|length|severity|message"]; the real parser decides. }
function LangDiagnostics(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Module: TTopazASTModule;
  Diagnostics: TTopazASTDiagnostics;
  Items: array of UnicodeString;
  Line, Col, Span, I: SizeInt;
  Text, Path: UnicodeString;
begin
  Result := True;
  Items := nil;
  Text := TextArg(AArguments, 0);
  Path := '';
  if Length(AArguments) > 1 then Path := TextArg(AArguments, 1);
  if Path = '' then Path := LangDocumentPath(Text);
  try
    { the analysis VM keeps every literal of every parse alive, so it is recycled regularly }
    if (LangProject <> nil) and (LangParses >= 40) then begin
      LangProject.Free;
      LangProject := nil;
      LangParses := 0;
    end;
    if LangProject = nil then begin
      LangProject := TTopazASTProject.Create;
      if not LangExitRegistered then begin
        AddExitProc(@ReleaseLangProject);
        LangExitRegistered := True;
      end;
    end;
    Inc(LangParses);
    Module := TTopazASTModule.Load(LangProject, Path, Text);
    try
      Diagnostics := Module.DiagnosticSnapshot;
      SetLength(Items, Length(Diagnostics));
      for I := 0 to High(Diagnostics) do begin
        Line := Diagnostics[I].Range.Start.Line - 1;
        Col := Diagnostics[I].Range.Start.Column - 1;
        Span := 1;
        if Diagnostics[I].Range.Stop.Line = Diagnostics[I].Range.Start.Line then
          Span := Diagnostics[I].Range.Stop.Column - Diagnostics[I].Range.Start.Column;
        if Span < 1 then Span := 1;
        Items[I] := UnicodeString(IntToStr(Line)) + '|' + UnicodeString(IntToStr(Col)) +
          '|' + UnicodeString(IntToStr(Span)) + '|error|' + LangClean(Diagnostics[I].Message);
      end;
    finally
      Module.Free;
    end;
  except
    on E: Exception do begin
      SetLength(Items, 1);
      Items[0] := '0|0|1|error|' + LangClean(UnicodeString(E.Message));
    end;
  end;
  AResult := SysStringArray(AVM, Items);
end;

{ Symbols(Text) -> ["kind|name|line|col|signature|doc|parent|type|endline"] }
function LangSymbolsNative(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Syms: TList;
  Items: array of UnicodeString;
  I: SizeInt;
  S: TLSym;
begin
  Result := True;
  Syms := LangSymbols(LangLex(TextArg(AArguments, 0)));
  try
    SetLength(Items, Syms.Count);
    for I := 0 to Syms.Count - 1 do begin
      S := TLSym(Syms[I]);
      Items[I] := LangClean(S.Kind) + '|' + LangClean(S.Name) + '|' + UnicodeString(IntToStr(S.Line)) + '|' +
        UnicodeString(IntToStr(S.Col)) + '|' + LangClean(S.Sig) + '|' + LangClean(S.Doc) + '|' + LangClean(S.Parent) + '|' +
        LangClean(S.TypeName) + '|' + UnicodeString(IntToStr(S.EndLine));
    end;
    AResult := SysStringArray(AVM, Items);
  finally
    LangFreeSyms(Syms);
  end;
end;

{$i topaz.natives.metadata.inc}

procedure LangAddNatives(const AModuleUpper, APrefix: UnicodeString; AOut: TStringList; AMembers: Boolean);
var
  I: SizeInt;
  Fields: TStringArray;
  Line: String;
begin
  if LangNatives = nil then exit;
  for I := 0 to LangNatives.Count - 1 do begin
    Line := LangNatives[I];
    Fields := SplitString(Line, '|');
    if Length(Fields) < 5 then continue;
    if AMembers and (UpperCase(Fields[0]) = UTF8Encode(AModuleUpper)) then
      if (APrefix = '') or (Copy(LowerCase(UnicodeString(Fields[1])), 1, Length(APrefix)) = LowerCase(APrefix)) then
        AOut.Add(UTF8Encode(LangItem('function', UTF8Decode(Fields[1]), UTF8Decode(Fields[2]), '', UTF8Decode(Fields[1]) + '(')));
  end;
end;

function LangModuleNames: TStringList;
var
  I: SizeInt;
  Fields: TStringArray;
begin
  Result := TStringList.Create;
  Result.Sorted := True;
  Result.Duplicates := dupIgnore;
  Fields := SplitString('CORE.TYPES|CORE.COLLECTIONS|CORE.STREAMS|CORE.CSV|CORE.LOGGING|CORE.RANDOM', '|');
  for I := 0 to High(Fields) do
    Result.Add(Fields[I]);
  if LangNatives = nil then exit;
  for I := 0 to LangNatives.Count - 1 do begin
    Fields := SplitString(LangNatives[I], '|');
    if Length(Fields) > 0 then Result.Add(Fields[0]);
  end;
end;

{ Complete(Text, Line, Column) -> ["kind|label|detail|doc|insert"] }
function LangComplete(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text, LineText, Prefix: UnicodeString;
  Line, Col, P, I, J: Integer;
  Syms, Members: TList;
  Out_: TStringList;
  Chain: TStringArray;
  Sym, Owner: TLSym;
  Word: String;
  Items: array of UnicodeString;
  Modules: TStringList;
  Seen: TStringList;
  TypeName: UnicodeString;
  MemberCtx: Boolean;

  function Matches(const ALabel: UnicodeString): Boolean;
  begin
    Result := (Prefix = '') or (Copy(LowerCase(ALabel), 1, Length(Prefix)) = LowerCase(Prefix));
  end;

  procedure AddSym(S: TLSym);
  var
    Key: UnicodeString;
    Kind: UnicodeString;
  begin
    if not Matches(S.Name) then exit;
    Key := LowerCase(S.Kind + S.Name);
    if Seen.IndexOf(UTF8Encode(Key)) >= 0 then exit;
    Seen.Add(UTF8Encode(Key));
    Kind := S.Kind;
    if S.IsFunc and (Kind = 'function') then Kind := 'function';
    if S.Kind = 'method' then Out_.Add(UTF8Encode(LangItem('method', S.Name, S.Sig, S.Doc, S.Name + '(')))
    else if S.Kind = 'function' then Out_.Add(UTF8Encode(LangItem('function', S.Name, S.Sig, S.Doc, S.Name + '(')))
    else Out_.Add(UTF8Encode(LangItem(Kind, S.Name, S.Sig, S.Doc, S.Name)));
  end;

begin
  Result := True;
  LangArgs(AArguments, Text, Line, Col);
  LineText := LangLine(Text, Line);
  if Col > Length(LineText) then Col := Length(LineText);
  P := Col;
  while (P > 0) and LangIsIdent(LineText[P]) do Dec(P);
  Prefix := Copy(LineText, P + 1, Col - P);
  MemberCtx := (P > 0) and (LineText[P] = '.');
  Out_ := TStringList.Create;
  Seen := TStringList.Create;
  Syms := LangSymbols(LangLex(Text));
  try
    if MemberCtx then begin
      Chain := LangChainBefore(LineText, P - 1);
      if Length(Chain) > 0 then begin
        Word := LowerCase(Chain[0]);
        if (Word = 'core') and (Length(Chain) = 1) then begin
          Modules := LangModuleNames;
          try
            for I := 0 to Modules.Count - 1 do begin
              Word := Copy(Modules[I], 6, MaxInt);
              if Matches(LangPretty(UTF8Decode(Word))) then
                Out_.Add(UTF8Encode(LangItem('module', LangPretty(UTF8Decode(Word)), 'Core.' + LangPretty(UTF8Decode(Word)), '', LangPretty(UTF8Decode(Word)))));
            end;
          finally
            Modules.Free;
          end;
        end else if (Word = 'core') and (Length(Chain) = 2) then begin
          LangAddNatives('CORE.' + UpperCase(UTF8Decode(Chain[1])), Prefix, Out_, True);
          LangAddNativeTypes(TTopazXVirtualMachine(AVM),
            'Core.' + LangPretty(UTF8Decode(Chain[1])), Prefix, Out_);
        end
        else begin
          { resolve the receiver type }
          TypeName := '';
          Members := TList.Create;
          try
            if Word = 'self' then begin
              Owner := LangInnermost(Syms, Line, False);
              if Owner <> nil then begin
                if Owner.IsType then TypeName := Owner.Name
                else begin
                  Sym := LangFindType(Syms, Owner.Parent);
                  if Sym <> nil then TypeName := Sym.Name;
                end;
              end;
            end else begin
              Sym := LangResolve(Syms, UTF8Decode(Chain[0]), Line);
              if Sym <> nil then begin
                if Sym.IsType then TypeName := Sym.Name
                else if Sym.Kind = 'enummember' then TypeName := Sym.TypeName
                else TypeName := Sym.TypeName;
                if (Sym.Kind = 'function') or (Sym.Kind = 'method') then TypeName := Sym.TypeName;
              end;
            end;
            for J := 1 to High(Chain) do begin
              if TypeName = '' then break;
              LangCollectMembers(Syms, TypeName, Members, 0);
              TypeName := '';
              for I := 0 to Members.Count - 1 do
                if LowerCase(TLSym(Members[I]).Name) = LowerCase(UTF8Decode(Chain[J])) then begin
                  TypeName := TLSym(Members[I]).TypeName;
                  break;
                end;
              Members.Clear;
            end;
            if TypeName <> '' then begin
              LangCollectMembers(Syms, TypeName, Members, 0);
              for I := 0 to Members.Count - 1 do AddSym(TLSym(Members[I]));
            end;
          finally
            Members.Free;
          end;
          LangAddNativeMembers(TTopazXVirtualMachine(AVM), Text,
            LangNativeChain(Chain, Length(Chain)), Prefix,
            Syms, Line, Out_, Seen);
        end;
      end;
    end else begin
      Owner := LangInnermost(Syms, Line, True);
      for I := 0 to Syms.Count - 1 do begin
        Sym := TLSym(Syms[I]);
        if Sym.Kind = 'module' then continue;
        if Sym.Kind = 'enummember' then continue;
        if (Sym.Parent <> '') then begin
          { locals and parameters of the function around the cursor; members only through Self }
          if (Owner = nil) or (Sym.Parent <> Owner.Name) or not LangIsLocalKind(Sym.Kind) or (Sym.Line > Line) then continue;
        end;
        AddSym(Sym);
      end;
      for Word in SplitString(UTF8Encode(LangKeywordList), ' ') do
        if Matches(UTF8Decode(Word)) and (Seen.IndexOf('kw' + LowerCase(Word)) < 0) then begin
          Seen.Add('kw' + LowerCase(Word));
          Out_.Add(UTF8Encode(LangItem('keyword', UTF8Decode(Word), 'keyword', '', UTF8Decode(Word))));
        end;
      if Matches('Core') then Out_.Add(UTF8Encode(LangItem('module', 'Core', 'standard library namespace', '', 'Core')));
      for I := 0 to Syms.Count - 1 do
        if (TLSym(Syms[I]).Kind = 'module') and Matches('') then ;
    end;
    SetLength(Items, Out_.Count);
    for I := 0 to Out_.Count - 1 do Items[I] := UTF8Decode(Out_[I]);
    AResult := SysStringArray(AVM, Items);
  finally
    LangFreeSyms(Syms);
    Out_.Free;
    Seen.Free;
  end;
end;

{ Hover(Text, Line, Column) -> [kind, signature, documentation] or []. }
function LangUseScan(AVM: TTopazXVirtualMachine; const AToks: TLToks; T: SizeInt; const AName: UnicodeString;
  out AModule: UnicodeString; out AInUse, AIsPath: Boolean): Boolean;
var
  I, J, PathEnd, StmtEnd, K: SizeInt;
  Path, Alias, Real: UnicodeString;
  Module: TTopazXModule;
begin
  Result := False;
  AModule := '';
  AInUse := False;
  AIsPath := False;
  I := 0;
  while I < Length(AToks) do begin
    if (AToks[I].Kind <> 'i') or (AToks[I].Low <> 'use') then begin
      Inc(I);
      continue;
    end;
    J := I + 1;
    Path := '';
    while (J < Length(AToks)) and ((AToks[J].Kind = 'i') or (AToks[J].Text = '.')) do begin
      Path := Path + AToks[J].Text;
      Inc(J);
    end;
    PathEnd := J - 1;
    StmtEnd := J;
    while (StmtEnd < Length(AToks)) and (AToks[StmtEnd].Text <> ';') do Inc(StmtEnd);
    if StmtEnd >= Length(AToks) then StmtEnd := High(AToks);
    if (T >= I) and (T <= StmtEnd) then begin
      AInUse := True;
      AIsPath := T <= PathEnd;
      AModule := Path;
      exit(True);
    end;
    if (T < 0) and (J < Length(AToks)) and (AToks[J].Text = '(') then begin
      Module := AVM.Modules.Find(Hash(TopazUpperCase(Path)));
      K := J + 1;
      while (K < StmtEnd) and (AToks[K].Text <> ')') do begin
        if AToks[K].Text = '*' then begin
          if (Module <> nil) and (Module.Types.Find(Hash(TopazUpperCase(AName))) <> nil) then begin
            AModule := Path;
            exit(True);
          end;
        end else if AToks[K].Kind = 'i' then begin
          Real := AToks[K].Text;
          Alias := Real;
          if (K + 2 < StmtEnd) and (AToks[K + 1].Low = 'as') then begin
            Alias := AToks[K + 2].Text;
            Inc(K, 2);
          end;
          if SameText(Alias, AName) then begin
            AModule := Path;
            exit(True);
          end;
        end;
        Inc(K);
      end;
    end;
    I := StmtEnd + 1;
  end;
end;

function LangNativeModuleInfo(AVM: TTopazVirtualMachineBase; const AModule: UnicodeString; out AKind, ASig, ADoc: UnicodeString): Boolean;
var
  I, Count: SizeInt;
  Fields: TStringArray;
  Upper: String;
begin
  AKind := 'module';
  ASig := 'module ' + AModule;
  ADoc := '';
  Result := TTopazXVirtualMachine(AVM).Modules.Find(Hash(TopazUpperCase(AModule))) <> nil;
  if not Result then exit;
  Count := 0;
  Upper := UpperCase(UTF8Encode(AModule));
  if LangNatives <> nil then
    for I := 0 to LangNatives.Count - 1 do begin
      Fields := SplitString(LangNatives[I], '|');
      if (Length(Fields) >= 5) and (UpperCase(Fields[0]) = Upper) then Inc(Count);
    end;
  ADoc := 'Built-in module **' + AModule + '**.';
  if Count > 0 then ADoc := ADoc + #10 + '- ' + UnicodeString(IntToStr(Count)) + ' functions';
end;

function LangImportHover(AVM: TTopazVirtualMachineBase; const AText: UnicodeString; const AToks: TLToks; T: SizeInt;
  out AResult: TTopazXObject): Boolean;
var
  Module, Kind, Sig, Doc, Name: UnicodeString;
  InUse, IsPath: Boolean;
  NType: TTopazXType;
  I: SizeInt;
  Fields: TStringArray;
begin
  Result := False;
  AResult := nil;
  Name := AToks[T].Text;
  if AToks[T].Kind <> 'i' then exit;
  if not LangUseScan(TTopazXVirtualMachine(AVM), AToks, T, Name, Module, InUse, IsPath) then begin
    if not LangUseScan(TTopazXVirtualMachine(AVM), AToks, -1, Name, Module, InUse, IsPath) then exit;
    InUse := False;
  end;
  if InUse and IsPath then begin
    if (AToks[T].Low = 'use') then exit;
    if LangNativeModuleInfo(AVM, Module, Kind, Sig, Doc) then
      AResult := SysStringArray(AVM, [Kind, Sig, Doc, ''])
    else
      AResult := SysStringArray(AVM, ['module', 'module ' + Module, '', '']);
    exit(True);
  end;
  if AToks[T].Low = 'use' then exit;
  NType := LangNativeImportedType(TTopazXVirtualMachine(AVM), AText, Name);
  if NType <> nil then begin
    Kind := 'type';
    if NType is TTopazXTypeComponent then Sig := 'type ' + LangNativeTypeLabel(NType) + ' = component'
    else Sig := 'type ' + LangNativeTypeLabel(NType);
    AResult := SysStringArray(AVM, [Kind, Sig, 'Imported from **' + Module + '**.', Module]);
    exit(True);
  end;
  if LangNatives <> nil then
    for I := 0 to LangNatives.Count - 1 do begin
      Fields := SplitString(LangNatives[I], '|');
      if (Length(Fields) >= 5) and (UpperCase(Fields[0]) = UpperCase(UTF8Encode(Module))) and
         (LowerCase(Fields[1]) = LowerCase(UTF8Encode(Name))) then begin
        AResult := SysStringArray(AVM, ['function', UTF8Decode(Fields[2]), 'Imported from **' + Module + '**.', Module]);
        exit(True);
      end;
    end;
end;


function LangBuiltinHover(AVM: TTopazVirtualMachineBase; const AName: UnicodeString; out AResult: TTopazXObject): Boolean;
const
  Table: array[0..31] of String = (
    'tinyinteger|TinyInteger|8-bit signed integer. Range -128 to 127.',
    'tinynatural|TinyNatural|8-bit unsigned integer. Range 0 to 255.',
    'smallinteger|SmallInteger|16-bit signed integer. Range -32768 to 32767.',
    'smallnatural|SmallNatural|16-bit unsigned integer. Range 0 to 65535.',
    'integer|Integer|32-bit signed integer. Range -2147483648 to 2147483647. Use `LongInteger` for larger values.',
    'natural|Natural|32-bit unsigned integer. Range 0 to 4294967295.',
    'longinteger|LongInteger|64-bit signed integer. Range -9223372036854775808 to 9223372036854775807. Colours (`$RRGGBBAA`) are `LongInteger` values.',
    'longnatural|LongNatural|64-bit unsigned integer. Range 0 to 18446744073709551615.',
    'single|Single|32-bit IEEE 754 floating point number, about 7 significant digits.',
    'double|Double|64-bit IEEE 754 floating point number, about 15 significant digits.',
    'currency|Currency|Fixed-point number with four decimal places, for exact money arithmetic.',
    'boolean|Boolean|Truth value: `True` or `False`. `and` / `or` evaluate both operands.',
    'char|Char|Single 8-bit character.',
    'widechar|WideChar|Single 16-bit (UTF-16) character.',
    'string|String|Unicode text, an alias of `UnicodeString`. Characters are indexed from 0; use `Length`, `Copy` and `Find` to work with it.',
    'unicodestring|UnicodeString|UTF-16 text. Characters are indexed from 0.',
    'ansistring|AnsiString|8-bit code page text.',
    'widestring|WideString|UTF-16 text managed by the system allocator, used by COM-style interfaces.',
    'rawbytestring|RawByteString|Text stored as raw bytes with no code page conversion.',
    'cstring|CString|Pointer to a null-terminated 8-bit C string, used when calling native libraries.',
    'cwidestring|CWideString|Pointer to a null-terminated UTF-16 C string, used when calling native libraries.',
    'pointer|Pointer|Untyped memory address, used when calling native libraries.',
    'auto|auto|Dynamic type: a variable keeps whatever type of value it was assigned.',
    'array|array|Resizable list. Declare as `array of Type`; use `Add`, `Insert`, `Remove`, `Size()` and `Resize`. Indexed from 0.',
    'bytes|Bytes|Array of raw bytes.',
    'map|Map|Key/value dictionary. A literal is written `#[key: value]`.',
    'attribute|Attribute|Base type of declaration attributes such as `[Inspectable]`.',
    'exception|Exception|Base feature of every exception type. Raise one and catch it with `except of Type`.',
    'generator|Generator|Lazy sequence produced by a function that yields its values one at a time.',
    'task|Task|Handle to an asynchronous operation; reports its status and result.',
    'object|object|Base type of component instances.',
    'unicodechar|UnicodeChar|A single Unicode character.'
  );
var
  I, C1, C2: Integer;
  Key, Display, Doc, Row: String;
  Found: Boolean;
begin
  Result := False;
  AResult := nil;
  Key := LowerCase(UTF8Encode(AName));
  Display := UTF8Encode(AName);
  Doc := '';
  Found := False;
  for I := 0 to High(Table) do begin
    Row := Table[I];
    C1 := Pos('|', Row);
    if Copy(Row, 1, C1 - 1) = Key then begin
      Row := Copy(Row, C1 + 1, MaxInt);
      C2 := Pos('|', Row);
      Display := Copy(Row, 1, C2 - 1);
      Doc := Copy(Row, C2 + 1, MaxInt);
      Found := True;
      break;
    end;
  end;
  if not Found then begin
    if not TTopazXVirtualMachine(AVM).HasGlobalType(Hash(TopazUpperCase(AName))) then exit;
    if TTopazXType(TTopazXVirtualMachine(AVM).GetGlobalType(Hash(TopazUpperCase(AName)))) is TTopazXTypeComponent then
      Doc := 'Built-in component type.'
    else
      Doc := 'Built-in type.';
  end;
  AResult := SysStringArray(AVM, ['type', 'type ' + UTF8Decode(Display), UTF8Decode(Doc), 'Built-in type']);
  Result := True;
end;

function LangImportedFunction(AVM: TTopazXVirtualMachine; const AToks: TLToks; const AName: UnicodeString;
  out AModule: UnicodeString; out AFunc: TTopazXFunction): Boolean;
var
  I, K: SizeInt;
  Path, Real, Alias, Wanted: UnicodeString;
  Module: TTopazXModule;
  Found: TTopazXAnyVariable;
begin
  Result := False;
  AModule := '';
  AFunc := nil;
  I := 0;
  while I < Length(AToks) do begin
    if (AToks[I].Kind <> 'i') or (AToks[I].Low <> 'use') then begin
      Inc(I);
      continue;
    end;
    K := I + 1;
    Path := '';
    while (K < Length(AToks)) and ((AToks[K].Kind = 'i') or (AToks[K].Text = '.')) do begin
      Path := Path + AToks[K].Text;
      Inc(K);
    end;
    I := K;
    if (K >= Length(AToks)) or (AToks[K].Text <> '(') then continue;
    Module := AVM.Modules.Find(Hash(TopazUpperCase(Path)));
    Wanted := '';
    Inc(K);
    while (K < Length(AToks)) and (AToks[K].Text <> ')') and (AToks[K].Text <> ';') do begin
      if AToks[K].Text = '*' then
        Wanted := AName
      else if AToks[K].Kind = 'i' then begin
        Real := AToks[K].Text;
        Alias := Real;
        if (K + 2 < Length(AToks)) and (AToks[K + 1].Low = 'as') then begin
          Alias := AToks[K + 2].Text;
          Inc(K, 2);
        end;
        if SameText(Alias, AName) then Wanted := Real;
      end;
      Inc(K);
    end;
    if (Module = nil) or (Wanted = '') then continue;
    if Module.Globals.FindOnly(Hash(TopazUpperCase(Wanted)), Found) and (Found is TTopazXFunction) then begin
      AModule := Path;
      AFunc := TTopazXFunction(Found);
      exit(True);
    end;
  end;
  if AVM.GlobalVarConst.FindOnly(Hash(TopazUpperCase(AName)), Found) and (Found is TTopazXFunction) then begin
    AFunc := TTopazXFunction(Found);
    Result := True;
  end;
end;

function LangFunctionSignature(AFunc: TTopazXFunction; const AName: UnicodeString): UnicodeString;
var
  Proto: TTopazFunctionPrototype;
  I: SizeInt;
  Params: UnicodeString;
begin
  Result := 'function ' + AName;
  if AFunc.Overloads.Count = 0 then exit;
  Proto := AFunc.Overloads[0].Prototype;
  Params := '';
  for I := 0 to High(Proto.Params.Names) do begin
    if I > 0 then Params := Params + ', ';
    Params := Params + LangPretty(Proto.Params.Names[I]) + ': ' +
      LangNativeTypeLabel(TTopazXType(Proto.Params.Properties[I].XType));
  end;
  if fpfVariadic in Proto.Flags then begin
    if Params <> '' then Params := Params + ', ';
    Params := Params + '...';
  end;
  Result := Result + '(' + Params + ')';
  if Proto.ReturnXType <> nil then
    Result := Result + ': ' + LangNativeTypeLabel(TTopazXType(Proto.ReturnXType));
end;

function LangUnalias(ASyms: TList; const ATypeName: UnicodeString; ALine: Integer): UnicodeString;
var
  Sym: TLSym;
begin
  Result := ATypeName;
  Sym := LangResolve(ASyms, ATypeName, ALine);
  if (Sym <> nil) and (Sym.Kind = 'type') and not Sym.IsType and (Sym.TypeName <> '') then
    Result := Sym.TypeName;
end;

function LangReceiverType(AVM: TTopazXVirtualMachine; ASyms: TList; const AToks: TLToks;
  const AChain: TStringArray; ALine: Integer; out ANative: TTopazXType): UnicodeString;
var
  I, J: SizeInt;
  Sym, Fn: TLSym;
  Head, Module: UnicodeString;
  Func: TTopazXFunction;
  Members: TList;
  Next: UnicodeString;
begin
  Result := '';
  ANative := nil;
  if Length(AChain) = 0 then exit;
  Head := UTF8Decode(AChain[0]);
  if SameText(Head, 'self') then begin
    Sym := LangInnermost(ASyms, ALine, False);
    if (Sym <> nil) and not Sym.IsType then Sym := LangFindType(ASyms, Sym.Parent);
    if Sym <> nil then Result := Sym.Name;
  end else if SameText(Head, 'result') then begin
    Fn := LangInnermost(ASyms, ALine, True);
    if Fn <> nil then Result := Fn.TypeName;
  end else begin
    Sym := LangResolve(ASyms, Head, ALine);
    if Sym = nil then exit;
    if Sym.IsType then Result := Sym.Name
    else Result := Sym.TypeName;
    if (Result <> '') and (Pos(' ', Result) = 0) then begin
      Fn := LangResolve(ASyms, Result, ALine);
      if (Fn <> nil) and Fn.IsFunc then
        Result := Fn.TypeName
      else if (Fn = nil) and LangImportedFunction(AVM, AToks, Result, Module, Func) and
        (Func.Overloads.Count > 0) then begin
        ANative := TTopazXType(Func.Overloads[0].Prototype.ReturnXType);
        Result := '';
      end;
    end;
  end;
  for I := 1 to High(AChain) do begin
    Next := '';
    Members := TList.Create;
    try
      LangCollectMembers(ASyms, LangUnalias(ASyms, Result, ALine), Members, 0);
      for J := 0 to Members.Count - 1 do
        if SameText(TLSym(Members[J]).Name, UTF8Decode(AChain[I])) then Next := TLSym(Members[J]).TypeName;
    finally
      Members.Free;
    end;
    Result := Next;
    ANative := nil;
  end;
  Result := LangUnalias(ASyms, Result, ALine);
end;

function LangArrayMethodHover(AVM: TTopazVirtualMachineBase; const AName, AElement, AOwner: UnicodeString;
  out AResult: TTopazXObject): Boolean;
var
  Signature, Doc: UnicodeString;
begin
  Result := True;
  case LowerCase(UTF8Encode(AName)) of
    'add': begin Signature := 'Add(Value: ' + AElement + ')'; Doc := 'Appends a value to the end.'; end;
    'insert': begin Signature := 'Insert(Index: Integer, Value: ' + AElement + ')'; Doc := 'Inserts a value before the element at `Index`.'; end;
    'remove': begin Signature := 'Remove(Index: Integer)'; Doc := 'Removes the element at `Index`.'; end;
    'delete': begin Signature := 'Delete(Start: Integer, End: Integer)'; Doc := 'Removes the elements from `Start` to `End`.'; end;
    'size': begin Signature := 'Size(): LongNatural'; Doc := 'Number of elements.'; end;
    'resize': begin Signature := 'Resize(Size: Integer)'; Doc := 'Grows or shrinks the array to `Size` elements.'; end;
    'clear': begin Signature := 'Clear()'; Doc := 'Removes all elements.'; end;
    'fill': begin Signature := 'Fill(Value: ' + AElement + ')'; Doc := 'Sets elements to `Value`; an optional start and end limit the range.'; end;
    'get': begin Signature := 'Get(Index: Integer): ' + AElement; Doc := 'Element at `Index`; an optional second argument is the default.'; end;
  else
    exit(False);
  end;
  AResult := SysStringArray(AVM, ['method', 'method ' + Signature, Doc, AOwner]);
end;

function LangMemberHover(AVM: TTopazVirtualMachineBase; ASyms: TList; const AToks: TLToks;
  const AText, AName: UnicodeString; const AChain: TStringArray; ALine: Integer;
  out AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
  TypeName, Element, Kind, Signature, Params: UnicodeString;
  Native, Returned: TTopazXType;
  Members: TList;
  Sym, Only: TLSym;
  I, Count: SizeInt;
begin
  Result := False;
  VM := TTopazXVirtualMachine(AVM);
  TypeName := LangReceiverType(VM, ASyms, AToks, AChain, ALine, Native);
  if TypeName <> '' then begin
    Members := TList.Create;
    try
      LangCollectMembers(ASyms, TypeName, Members, 0);
      for I := 0 to Members.Count - 1 do
        if SameText(TLSym(Members[I]).Name, AName) then begin
          Sym := TLSym(Members[I]);
          AResult := SysStringArray(AVM, [Sym.Kind, Sym.Sig, Sym.Doc, Sym.Parent]);
          exit(True);
        end;
    finally
      Members.Free;
    end;
    if SameText(Copy(TypeName, 1, 8), 'array of') then begin
      Element := Trim(Copy(TypeName, 9, MaxInt));
      exit(LangArrayMethodHover(AVM, AName, Element, TypeName, AResult));
    end;
    Native := LangNativeResolveType(VM, AText, TypeName, ASyms, ALine);
  end;
  if (Native <> nil) and (Native.WithoutAlias is TTopazXTypeArray) and
    LangArrayMethodHover(AVM, AName, 'auto', 'array', AResult) then
    exit(True);
  if (Native <> nil) and LangNativeMember(Native.WithoutAlias, AName, Kind, Signature, Params, Returned) then begin
    if TypeName = '' then TypeName := LangNativeTypeLabel(Native);
    AResult := SysStringArray(AVM, [Kind, Signature, '', TypeName]);
    exit(True);
  end;
  Only := nil;
  Count := 0;
  for I := 0 to ASyms.Count - 1 do begin
    Sym := TLSym(ASyms[I]);
    if (Sym.Parent <> '') and (Sym.Kind <> 'param') and SameText(Sym.Name, AName) and
      (LangFindType(ASyms, Sym.Parent) <> nil) then begin
      Only := Sym;
      Inc(Count);
    end;
  end;
  if Count = 1 then begin
    AResult := SysStringArray(AVM, [Only.Kind, Only.Sig, Only.Doc, Only.Parent]);
    Result := True;
  end;
end;

function LangHover(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text, LineText: UnicodeString;
  Line, Col, P: Integer;
  Toks: TLToks;
  Syms, Members: TList;
  T, I: SizeInt;
  Chain: TStringArray;
  Sym: TLSym;
  TypeName: UnicodeString;
  Fields: TStringArray;
  Name, NativeKind, NativeSignature, NativeParams: UnicodeString;
  NativeType, NativeReturn: TTopazXType;
  Found, UseCtx, UseIn, UsePath: Boolean;
  UseModule: UnicodeString;
  Func: TTopazXFunction;
begin
  Result := True;
  LangArgs(AArguments, Text, Line, Col);
  Toks := LangLex(Text);
  T := LangTokenAt(Toks, Line, Col);
  Found := False;
  AResult := nil;
  if T >= 0 then begin
    Name := Toks[T].Text;
    LineText := LangLine(Text, Line);
    P := Toks[T].Col;
    Syms := LangSymbols(Toks);
    Members := TList.Create;
    try
      UseCtx := LangUseScan(TTopazXVirtualMachine(AVM), Toks, T, Name, UseModule, UseIn, UsePath) and UseIn;
      if UseCtx then begin
        Found := LangImportHover(AVM, Text, Toks, T, AResult);
      end else if (T > 0) and (Toks[T - 1].Low = 'module') then begin
        AResult := SysStringArray(AVM, ['module', 'module ' + Name, '', '']);
        Found := True;
      end else if (P > 0) and (LineText[P] = '.') then begin
        Chain := LangChainBefore(LineText, P - 1);
        if (Length(Chain) = 2) and (LowerCase(Chain[0]) = 'core') and (LangNatives <> nil) then begin
          { Core.Module name }
        end;
        if (Length(Chain) >= 2) and (LowerCase(Chain[0]) = 'core') and (LangNatives <> nil) then begin
          for I := 0 to LangNatives.Count - 1 do begin
            Fields := SplitString(LangNatives[I], '|');
            if (Length(Fields) >= 5) and (UpperCase(Fields[0]) = 'CORE.' + UpperCase(UTF8Encode(UTF8Decode(Chain[1])))) and
               (LowerCase(Fields[1]) = LowerCase(UTF8Encode(Name))) then begin
              AResult := SysStringArray(AVM, ['function', UTF8Decode(Fields[2]), 'Core.' + LangPretty(UTF8Decode(Chain[1])) + ' native function']);
              Found := True;
              break;
            end;
          end;
        end else begin
          TypeName := '';
          Sym := nil;
          if LowerCase(Chain[0]) = 'self' then begin
            Sym := LangInnermost(Syms, Line, False);
            if (Sym <> nil) and not Sym.IsType then Sym := LangFindType(Syms, Sym.Parent);
            if Sym <> nil then TypeName := Sym.Name;
          end else begin
            Sym := LangResolve(Syms, UTF8Decode(Chain[0]), Line);
            if Sym <> nil then TypeName := Sym.TypeName;
          end;
          if (TypeName <> '') and (Length(Chain) = 1) then begin
            LangCollectMembers(Syms, TypeName, Members, 0);
            for I := 0 to Members.Count - 1 do
              if LowerCase(TLSym(Members[I]).Name) = LowerCase(Name) then begin
                Sym := TLSym(Members[I]);
                AResult := SysStringArray(AVM, [Sym.Kind, Sym.Sig, Sym.Doc]);
                Found := True;
                break;
              end;
          end;
          if not Found and (P > 0) and (LineText[P] = '.') then begin
              Chain := LangChainBefore(LineText, P - 1);
              NativeType := LangNativeResolveType(TTopazXVirtualMachine(AVM),
                Text, LangNativeChain(Chain, Length(Chain)), Syms, Line);
              if LangNativeMember(NativeType, Name, NativeKind,
                NativeSignature, NativeParams, NativeReturn) then begin
                AResult := SysStringArray(AVM, [NativeKind, NativeSignature, '']);
                Found := True;
              end;
          end;
        end;
      end else begin
        Sym := LangResolve(Syms, Name, Line);
        if (Sym <> nil) and (Sym.Kind <> 'module') then begin
          AResult := SysStringArray(AVM, [Sym.Kind, Sym.Sig, Sym.Doc]);
          Found := True;
        end else if SameText(Name, 'result') and (LangInnermost(Syms, Line, True) <> nil) and
          (LangInnermost(Syms, Line, True).TypeName <> '') then begin
          Sym := LangInnermost(Syms, Line, True);
          AResult := SysStringArray(AVM, ['var', 'var Result: ' + Sym.TypeName,
            'Return value of **' + Sym.Name + '**.', Sym.Name]);
          Found := True;
        end else if LangImportHover(AVM, Text, Toks, T, AResult) then
          Found := True
        else if (Toks[T].Kind = 'i') and LangImportedFunction(TTopazXVirtualMachine(AVM), Toks, Name, UseModule, Func) then begin
          if UseModule = '' then
            AResult := SysStringArray(AVM, ['function', LangFunctionSignature(Func, Name), 'Built-in function.', ''])
          else
            AResult := SysStringArray(AVM, ['function', LangFunctionSignature(Func, Name), 'Imported from **' + UseModule + '**.', UseModule]);
          Found := True;
        end else if (Toks[T].Kind = 'i') and LangBuiltinHover(AVM, Name, AResult) then
          Found := True;
      end;
      if not Found and (P > 0) and (T > 0) and (Toks[T].Kind = 'i') and (LineText[P] = '.') then
        Found := LangMemberHover(AVM, Syms, Toks, Text, Name, LangChainBefore(LineText, P - 1), Line, AResult);
    finally
      LangFreeSyms(Syms);
      Members.Free;
    end;
  end;
  if not Found then AResult := SysStringArray(AVM, []);
end;

{ Signature(Text, Line, Column) -> [signature, activeIndex, param1, param2, ...] or []. }
function LangSignature(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text, LineText, Params: UnicodeString;
  Line, Col, P, Depth, Active, I: Integer;
  Chain: TStringArray;
  Syms, Members: TList;
  Sym: TLSym;
  Items: array of UnicodeString;
  Fields, Pieces: TStringArray;
  TypeName: UnicodeString;
  Sig: UnicodeString;
  Found: Boolean;
  NativeKind: UnicodeString;
  NativeType, NativeReturn: TTopazXType;
begin
  Result := True;
  LangArgs(AArguments, Text, Line, Col);
  LineText := LangLine(Text, Line);
  if Col > Length(LineText) then Col := Length(LineText);
  Depth := 0;
  Active := 0;
  P := Col;
  while P > 0 do begin
    if LineText[P] = ')' then Inc(Depth)
    else if LineText[P] = '(' then begin
      if Depth = 0 then break;
      Dec(Depth);
    end else if (LineText[P] = ',') and (Depth = 0) then Inc(Active);
    Dec(P);
  end;
  Found := False;
  Items := nil;
  if P > 0 then begin
    Chain := LangChainBefore(LineText, P - 1);
    if Length(Chain) > 0 then begin
      Syms := LangSymbols(LangLex(Text));
      Members := TList.Create;
      try
        Sig := '';
        Params := '';
        if (LowerCase(Chain[0]) = 'core') and (Length(Chain) = 3) and (LangNatives <> nil) then begin
          for I := 0 to LangNatives.Count - 1 do begin
            Fields := SplitString(LangNatives[I], '|');
            if (Length(Fields) >= 5) and (UpperCase(Fields[0]) = 'CORE.' + UpperCase(Chain[1])) and
               (LowerCase(Fields[1]) = LowerCase(Chain[2])) then begin
              Sig := UTF8Decode(Fields[2]);
              Params := UTF8Decode(Fields[3]);
              break;
            end;
          end;
        end else begin
          Sym := nil;
          if Length(Chain) = 1 then Sym := LangResolve(Syms, UTF8Decode(Chain[0]), Line)
          else begin
            TypeName := '';
            if LowerCase(Chain[0]) = 'self' then begin
              Sym := LangInnermost(Syms, Line, False);
              if (Sym <> nil) and not Sym.IsType then Sym := LangFindType(Syms, Sym.Parent);
              if Sym <> nil then TypeName := Sym.Name;
            end else begin
              Sym := LangResolve(Syms, UTF8Decode(Chain[0]), Line);
              if Sym <> nil then if Sym.IsType then TypeName := Sym.Name else TypeName := Sym.TypeName;
            end;
            Sym := nil;
            if TypeName <> '' then begin
              LangCollectMembers(Syms, TypeName, Members, 0);
              for I := 0 to Members.Count - 1 do
                if LowerCase(TLSym(Members[I]).Name) = LowerCase(UTF8Decode(Chain[High(Chain)])) then begin
                  Sym := TLSym(Members[I]);
                  break;
                end;
            end;
          end;
          if (Sym <> nil) and Sym.IsFunc then begin
            Sig := Sym.Sig;
            for I := 0 to Syms.Count - 1 do
              if (TLSym(Syms[I]).Kind = 'param') and (TLSym(Syms[I]).Parent = Sym.Name) and (TLSym(Syms[I]).Line >= Sym.Line) and
                 (TLSym(Syms[I]).Line <= Sym.Line + 3) then begin
                if Params <> '' then Params := Params + ', ';
                Params := Params + TLSym(Syms[I]).Sig;
              end;
          end;
        end;
        if (Sig = '') and (Length(Chain) > 1) then begin
          NativeType := LangNativeResolveType(TTopazXVirtualMachine(AVM),
            Text, LangNativeChain(Chain, Length(Chain) - 1), Syms, Line);
          LangNativeMember(NativeType, UTF8Decode(Chain[High(Chain)]),
            NativeKind, Sig, Params, NativeReturn);
        end;
        if Sig <> '' then begin
          Pieces := SplitString(string(UTF8Encode(Params)), ',');
          SetLength(Items, 2 + Length(Pieces));
          Items[0] := LangClean(Sig);
          Items[1] := UnicodeString(IntToStr(Active));
          for I := 0 to High(Pieces) do
            if Params = '' then Items[2 + I] := '' else Items[2 + I] := UTF8Decode(Trim(Pieces[I]));
          if Params = '' then SetLength(Items, 2);
          Found := True;
        end;
      finally
        LangFreeSyms(Syms);
        Members.Free;
      end;
    end;
  end;
  if not Found then Items := nil;
  AResult := SysStringArray(AVM, Items);
end;

{ Definition(Text, Line, Column) -> [line, column] or []. }
function LangDefinition(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
  Line, Col: Integer;
  Toks: TLToks;
  Syms: TList;
  T: SizeInt;
  Sym: TLSym;
begin
  Result := True;
  LangArgs(AArguments, Text, Line, Col);
  Toks := LangLex(Text);
  T := LangTokenAt(Toks, Line, Col);
  AResult := nil;
  if T >= 0 then begin
    Syms := LangSymbols(Toks);
    try
      Sym := LangResolve(Syms, Toks[T].Text, Line);
      if Sym <> nil then
        AResult := SysStringArray(AVM, [UnicodeString(IntToStr(Sym.Line)), UnicodeString(IntToStr(Sym.Col))]);
    finally
      LangFreeSyms(Syms);
    end;
  end;
  if AResult = nil then AResult := SysStringArray(AVM, []);
end;

function LangReferences(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
  Line, Col: Integer;
  Toks: TLToks;
  T, I: SizeInt;
  Items: array of UnicodeString;
begin
  Result := True;
  LangArgs(AArguments, Text, Line, Col);
  Toks := LangLex(Text);
  T := LangTokenAt(Toks, Line, Col);
  Items := nil;
  if T >= 0 then
    for I := 0 to High(Toks) do
      if (Toks[I].Kind = 'i') and (Toks[I].Low = Toks[T].Low) then begin
        SetLength(Items, Length(Items) + 1);
        Items[High(Items)] := UnicodeString(IntToStr(Toks[I].Line)) + '|' + UnicodeString(IntToStr(Toks[I].Col)) + '|' +
          UnicodeString(IntToStr(Length(Toks[I].Text)));
      end;
  AResult := SysStringArray(AVM, Items);
end;

{ Word(Text, Line, Column) -> identifier under the cursor. }
function LangWord(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
  Line, Col: Integer;
  Toks: TLToks;
  T: SizeInt;
begin
  Result := True;
  LangArgs(AArguments, Text, Line, Col);
  Toks := LangLex(Text);
  T := LangTokenAt(Toks, Line, Col);
  if T >= 0 then AResult := SysStr(AVM, Toks[T].Text)
  else AResult := SysStr(AVM, '');
end;

{ Words of a line: identifier runs plus single '=' tokens. }
function LangWords(const ALine: String): TStringArray;
var
  I: SizeInt;
  Word: String;

  procedure Flush;
  begin
    if Word <> '' then begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := Word;
      Word := '';
    end;
  end;

begin
  Result := nil;
  Word := '';
  for I := 1 to Length(ALine) do
    if ALine[I] in ['a'..'z', 'A'..'Z', '0'..'9', '_'] then Word := Word + ALine[I]
    else begin
      Flush;
      if ALine[I] = '=' then begin
        Word := '=';
        Flush;
      end;
    end;
  Flush;
end;

{ Format(Text, Indent) re-indents block structure (begin/end, then/else bodies, type members). }
function LangFormat(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Lines, Output: TStringList;
  Indent, Width, I, Level, Opens, Closes, W: Integer;
  Line, Trimmed, Low, First: String;
  InBlock: Boolean;
  Words: TStringArray;
begin
  Result := True;
  Width := Integer(TextInt(AArguments, 1));
  if (Width < 1) or (Width > 8) then Width := 2;
  Lines := TStringList.Create;
  Output := TStringList.Create;
  try
    Lines.Text := UTF8Encode(TextArg(AArguments, 0));
    Level := 0;
    InBlock := False;
    for I := 0 to Lines.Count - 1 do begin
      Trimmed := Trim(Lines[I]);
      if InBlock then begin
        Output.Add(Lines[I]);
        if Pos('}', Trimmed) > 0 then InBlock := False;
        continue;
      end;
      if (Trimmed <> '') and (Trimmed[1] = '{') and (Pos('}', Trimmed) = 0) then begin
        Output.Add(StringOfChar(' ', Level * Width) + Trimmed);
        InBlock := True;
        continue;
      end;
      Low := LowerCase(Trimmed);
      Words := LangWords(Low);
      Opens := 0;
      Closes := 0;
      First := '';
      for W := 1 to Length(Low) do
        if Low[W] in ['a'..'z', '_'] then First := First + Low[W] else break;
      if (First = 'end') or (First = 'until') then Closes := 1;
      Indent := Level - Closes;
      if Indent < 0 then Indent := 0;
      if Trimmed = '' then Output.Add('')
      else Output.Add(StringOfChar(' ', Indent * Width) + Trimmed);
      { count openers on this line }
      for W := 0 to High(Words) do begin
        if (Words[W] = 'begin') or (Words[W] = 'repeat') then Inc(Opens)
        else if (Words[W] = 'end') or (Words[W] = 'until') then Inc(Closes)
        else if ((Words[W] = 'component') or (Words[W] = 'feature') or (Words[W] = 'record')) and
                (W >= 2) and (Words[W - 1] = '=') then Inc(Opens)
        else if (Words[W] = 'try') or ((Words[W] = 'case') and (Pos(' of', Low) > 0)) then Inc(Opens);
      end;
      Level := Level + Opens - Closes;
      if Level < 0 then Level := 0;
    end;
    AResult := SysStr(AVM, UTF8Decode(Output.Text));
  finally
    Lines.Free;
    Output.Free;
  end;
end;

function LangOutline(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Syms: TList;
  Types: TStringList;
  Items: array of UnicodeString;
  I, Count: SizeInt;
  S: TLSym;
  Depth: Integer;
begin
  Result := True;
  Items := nil;
  Count := 0;
  Syms := LangSymbols(LangLex(TextArg(AArguments, 0)));
  Types := TStringList.Create;
  try
    Types.CaseSensitive := False;
    for I := 0 to Syms.Count - 1 do
      if TLSym(Syms[I]).IsType then Types.Add(UTF8Encode(TLSym(Syms[I]).Name));
    SetLength(Items, Syms.Count);
    for I := 0 to Syms.Count - 1 do begin
      S := TLSym(Syms[I]);
      if not (S.IsType or S.IsFunc or (S.Kind = 'property')) then continue;
      Depth := 0;
      if S.Parent <> '' then begin
        if Types.IndexOf(UTF8Encode(S.Parent)) >= 0 then Depth := 1
        else continue;   { local routine of another routine }
      end;
      Items[Count] := UnicodeString(IntToStr(Depth)) + '|' + UnicodeString(IntToStr(S.Line)) + '|' + LangClean(S.Kind) + '|' + LangClean(S.Name);
      Inc(Count);
    end;
    SetLength(Items, Count);
    AResult := SysStringArray(AVM, Items);
  finally
    Types.Free;
    LangFreeSyms(Syms);
  end;
end;

{ Breadcrumb(Text, Line) -> "Type > Method" for a 0-based line, or ''. }
function LangBreadcrumb(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Syms: TList;
  I: SizeInt;
  S: TLSym;
  Line: Integer;
  Text: UnicodeString;
begin
  Result := True;
  Text := '';
  Line := Integer(TextInt(AArguments, 1));
  Syms := LangSymbols(LangLex(TextArg(AArguments, 0)));
  try
    for I := 0 to Syms.Count - 1 do begin
      S := TLSym(Syms[I]);
      if (S.IsType or S.IsFunc) and (S.Line <= Line) and (Line <= S.EndLine) then begin
        if Text <> '' then Text := Text + ' > ';
        Text := Text + S.Name;
      end;
    end;
  finally
    LangFreeSyms(Syms);
  end;
  AResult := SysStr(AVM, Text);
end;

function LangSemantic(const AToken: TLTok; ASyms: TList): UnicodeString;
var
  I: SizeInt;
  Sym: TLSym;
begin
  case AToken.Kind of
    'c': exit('comment');
    'd': exit('doc');
    's': exit('string');
    'n': exit('number');
  end;
  if AToken.Raw in [stkNil, stkTrue, stkFalse, stkSelf, stkResult] then exit('const');
  if AToken.Raw in [stkDivI, stkMod, stkShl, stkShr, stkNot, stkIn, stkIs, stkAs, stkAnd, stkOr, stkXor] then exit('operator');
  if AToken.Raw in [stkPlus..stkShr, stkAssign..stkRangeDots, stkNilConditional, stkNilCoalescing] then exit('operator');
  if AToken.Raw in TOPAZSOURCELEXER_KEYWORDS_TOKENS_SET then exit('keyword');
  if AToken.Kind = 'i' then begin
    if ASyms <> nil then begin
      if (LangIdx = nil) or (LangIdxFor <> ASyms) then begin
        if LangIdx = nil then begin
          LangIdx := TStringList.Create;
          LangIdx.Sorted := True;
          LangIdx.Duplicates := dupIgnore;
          LangIdx.CaseSensitive := True;
        end;
        LangIdx.Clear;
        for I := 0 to ASyms.Count - 1 do begin
          Sym := TLSym(ASyms[I]);
          if Sym.Name = '' then continue;
          if Sym.IsType then LangIdx.AddObject(UTF8Encode(LowerCase(Sym.Name)), TObject(PtrInt(1)))
          else if Sym.IsFunc then LangIdx.AddObject(UTF8Encode(LowerCase(Sym.Name)), TObject(PtrInt(2)))
          else if Sym.Kind = 'enummember' then LangIdx.AddObject(UTF8Encode(LowerCase(Sym.Name)), TObject(PtrInt(3)))
          else if Sym.Kind = 'property' then LangIdx.AddObject(UTF8Encode(LowerCase(Sym.Name)), TObject(PtrInt(4)));
        end;
        LangIdxFor := ASyms;
      end;
      I := LangIdx.IndexOf(UTF8Encode(AToken.Low));
      if I >= 0 then
        case PtrInt(LangIdx.Objects[I]) of
          1: exit('type');
          2: exit('function');
          3: exit('enum');
          4: exit('property');
        end;
    end;
    exit('identifier');
  end;
  Result := 'symbol';
end;

function LangTokens(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Toks: TLToks;
  Syms: TList;
  Items: array of UnicodeString;
  I: SizeInt;
begin
  Result := True;
  Toks := LangLex(TextArg(AArguments, 0));
  Syms := LangSymbols(Toks);
  try
    SetLength(Items, Length(Toks));
    for I := 0 to High(Toks) do
      Items[I] := UnicodeString(IntToStr(Toks[I].Line)) + '|' + UnicodeString(IntToStr(Toks[I].Col)) + '|' +
        UnicodeString(IntToStr(Toks[I].EndLine)) + '|' + UnicodeString(IntToStr(Toks[I].EndCol + 1)) + '|' +
        LangSemantic(Toks[I], Syms);
    AResult := SysStringArray(AVM, Items);
  finally
    LangFreeSyms(Syms);
  end;
end;

function LangSpanKind(const AToks: TLToks; AIndex: SizeInt; ASyms: TList): Integer;
const
  Builtin = ' tinyinteger tinynatural smallinteger smallnatural integer natural longnatural currency widechar ansistring rawbytestring cstring cwidestring unicodechar double string boolean char longinteger array auto int64 byte word cardinal single smallint shortint longword unicodestring widestring variant pointer color canvas graphic panel window font button label textbox ';
var
  Sem: UnicodeString;
begin
  Sem := LangSemantic(AToks[AIndex], ASyms);
  if (Sem = 'keyword') or (Sem = 'const') then exit(1);
  if Sem = 'string' then exit(2);
  if (Sem = 'comment') or (Sem = 'doc') then exit(3);
  if Sem = 'number' then exit(4);
  if Sem = 'type' then exit(5);
  if Sem = 'function' then exit(12);
  if (Sem = 'property') or (Sem = 'enum') then exit(7);
  if Sem = 'identifier' then begin
    if Pos(' ' + AToks[AIndex].Low + ' ', Builtin) > 0 then exit(5);
    if (AIndex < High(AToks)) and (AToks[AIndex + 1].Text = '(') and (AToks[AIndex + 1].Line = AToks[AIndex].Line) then exit(12);
  end;
  Result := 0;
end;

function LangSpans(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
  Toks: TLToks;
  Syms: TList;
  Lens: array of Integer;
  Buf: array of UnicodeString;
  LineCount, From, Upto, I, K, L, C0, C1, Kind, First, Last: Integer;
begin
  Result := True;
  Text := TextArg(AArguments, 0);
  From := Integer(TextInt(AArguments, 1));
  Upto := Integer(TextInt(AArguments, 2));
  Toks := LangLex(Text);
  Syms := LangSymbols(Toks);
  try
    LineCount := 1;
    for I := 1 to Length(Text) do
      if Text[I] = #10 then Inc(LineCount);
    SetLength(Lens, LineCount);
    K := 0;
    L := 0;
    for I := 1 to Length(Text) do
      if Text[I] = #10 then begin
        Lens[L] := K;
        Inc(L);
        K := 0;
      end else if Text[I] <> #13 then Inc(K);
    Lens[L] := K;
    if From < 0 then From := 0;
    if Upto >= LineCount then Upto := LineCount - 1;
    if Upto < From then SetLength(Buf, 0)
    else SetLength(Buf, Upto - From + 1);
    for L := 0 to High(Buf) do Buf[L] := WideChar(0);
    for I := 0 to High(Toks) do begin
      if (Toks[I].EndLine < From) or (Toks[I].Line > Upto) then continue;
      Kind := LangSpanKind(Toks, I, Syms);
      if Kind = 0 then continue;
      First := Toks[I].Line;
      if First < From then First := From;
      Last := Toks[I].EndLine;
      if Last > Upto then Last := Upto;
      for L := First to Last do begin
        C0 := 0;
        if L = Toks[I].Line then C0 := Toks[I].Col;
        if L = Toks[I].EndLine then C1 := Toks[I].EndCol + 1
        else C1 := Lens[L];
        if C1 > Lens[L] then C1 := Lens[L];
        if C1 > C0 then Buf[L - From] := Buf[L - From] + WideChar(C0) + WideChar(C1) + WideChar(Kind);
      end;
    end;
    AResult := SysStringArray(AVM, Buf);
  finally
    LangFreeSyms(Syms);
  end;
end;

function LangKeywordsNative(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Words: TStringArray;
  Items: array of UnicodeString;
  I: SizeInt;
begin
  Result := True;
  Words := SplitString(UTF8Encode(LangKeywordList), ' ');
  SetLength(Items, Length(Words));
  for I := 0 to High(Words) do Items[I] := UTF8Decode(Words[I]);
  AResult := SysStringArray(AVM, Items);
end;

procedure LangFoldRanges(const AToks: TLToks; ASyms: TList; ALines: Integer; AOut: TStringList);
var
  Stack: array of SizeInt;
  Top: SizeInt;
  I: SizeInt;
  Sym: TLSym;
  EndLine: Integer;

  procedure Emit(AFrom, ATo: Integer; const AKind: UnicodeString);
  begin
    if ATo > AFrom then AOut.Add(UTF8Encode(UnicodeString(IntToStr(AFrom)) + '|' + UnicodeString(IntToStr(ATo)) + '|' + AKind));
  end;

begin
  for I := 0 to ASyms.Count - 1 do begin
    Sym := TLSym(ASyms[I]);
    if not (Sym.IsType or Sym.IsFunc) then continue;
    EndLine := Sym.EndLine;
    if EndLine >= ALines then EndLine := ALines - 1;
    Emit(Sym.Line, EndLine, 'region');
  end;
  SetLength(Stack, 0);
  Top := 0;
  for I := 0 to High(AToks) do begin
    if AToks[I].Kind in ['c', 'd'] then begin
      if AToks[I].EndLine > AToks[I].Line then Emit(AToks[I].Line, AToks[I].EndLine, 'comment');
      continue;
    end;
    if AToks[I].Kind <> 'i' then continue;
    if (AToks[I].Raw = stkBegin) or (AToks[I].Raw = stkTry) or (AToks[I].Raw = stkCase) or
       (AToks[I].Raw = stkAsm) or (AToks[I].Raw = stkRepeat) then begin
      if Top >= Length(Stack) then SetLength(Stack, Top * 2 + 8);
      Stack[Top] := I;
      Inc(Top);
    end else if ((AToks[I].Raw = stkEnd) or (AToks[I].Raw = stkUntil)) and (Top > 0) then begin
      Dec(Top);
      Emit(AToks[Stack[Top]].Line, AToks[I].Line, 'block');
    end;
  end;
end;

function LangSymbolAt(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
  Line, Col: Integer;
  Toks: TLToks;
  Syms: TList;
  T, I, Uses_: SizeInt;
  Sym: TLSym;
begin
  Result := True;
  LangArgs(AArguments, Text, Line, Col);
  Toks := LangLex(Text);
  T := LangTokenAt(Toks, Line, Col);
  AResult := nil;
  if T >= 0 then begin
    Syms := LangSymbols(Toks);
    try
      Sym := LangResolve(Syms, Toks[T].Text, Line);
      if Sym <> nil then begin
        Uses_ := 0;
        for I := 0 to High(Toks) do
          if (Toks[I].Kind = 'i') and (Toks[I].Low = LowerCase(Sym.Name)) then Inc(Uses_);
        if Uses_ > 0 then Dec(Uses_);
        AResult := SysStringArray(AVM, [LangClean(Sym.Kind), LangClean(Sym.Name), LangClean(Sym.Sig), LangClean(Sym.Doc),
          LangClean(Sym.Parent), LangClean(Sym.TypeName), UnicodeString(IntToStr(Sym.Line)), UnicodeString(IntToStr(Sym.Col)),
          UnicodeString(IntToStr(Sym.EndLine)), UnicodeString(IntToStr(Uses_))]);
      end;
    finally
      LangFreeSyms(Syms);
    end;
  end;
  if AResult = nil then AResult := SysStringArray(AVM, []);
end;

function LangFoldMap(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text, Map: UnicodeString;
  Toks: TLToks;
  Syms: TList;
  Out_: TStringList;
  Lines, I, From, Upto, Cut: Integer;
  Entry: String;
begin
  Result := True;
  Text := TextArg(AArguments, 0);
  Toks := LangLex(Text);
  Syms := LangSymbols(Toks);
  Out_ := TStringList.Create;
  try
    Lines := 1;
    for I := 1 to Length(Text) do
      if Text[I] = #10 then Inc(Lines);
    SetLength(Map, Lines);
    for I := 1 to Lines do Map[I] := #0;
    LangFoldRanges(Toks, Syms, Lines, Out_);
    for I := 0 to Out_.Count - 1 do begin
      Entry := Out_[I];
      Cut := Pos('|', Entry);
      From := StrToIntDef(Copy(Entry, 1, Cut - 1), -1);
      Entry := Copy(Entry, Cut + 1, MaxInt);
      Cut := Pos('|', Entry);
      Upto := StrToIntDef(Copy(Entry, 1, Cut - 1), -1);
      if (From >= 0) and (From < Lines) and (Upto > From) then begin
        if Upto - From > 65535 then Upto := From + 65535;
        if Ord(Map[From + 1]) < Upto - From then Map[From + 1] := WideChar(Upto - From);
      end;
    end;
    AResult := SysStr(AVM, Map);
  finally
    Out_.Free;
    LangFreeSyms(Syms);
  end;
end;

function LangSticky(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Toks: TLToks;
  Syms: TList;
  Items: array of UnicodeString;
  I, K: SizeInt;
  Sym: TLSym;
  Line: Integer;
begin
  Result := True;
  Line := Integer(TextInt(AArguments, 1));
  Toks := LangLex(TextArg(AArguments, 0));
  Syms := LangSymbols(Toks);
  Items := nil;
  try
    for I := 0 to Syms.Count - 1 do begin
      Sym := TLSym(Syms[I]);
      if (Sym.IsType or Sym.IsFunc) and (Sym.Line < Line) and (Sym.EndLine >= Line) and (Sym.EndLine < 1000000) then begin
        SetLength(Items, Length(Items) + 1);
        Items[High(Items)] := UnicodeString(IntToStr(Sym.Line));
      end;
    end;
    if Length(Items) > 3 then begin
      for K := 0 to 2 do Items[K] := Items[Length(Items) - 3 + K];
      SetLength(Items, 3);
    end;
    AResult := SysStringArray(AVM, Items);
  finally
    LangFreeSyms(Syms);
  end;
end;

function LangMemberLine(const AToks: TLToks; ALine: Integer): Boolean;
var
  T: SizeInt;
begin
  Result := False;
  T := LangFirstLine(AToks, ALine);
  if (T <= High(AToks)) and (AToks[T].Line = ALine) then
    Result := (AToks[T].Low = 'public') or (AToks[T].Low = 'private') or (AToks[T].Low = 'protected');
end;

function LangNameCol(const AToks: TLToks; ASym: TLSym): Integer;
var
  T: SizeInt;
begin
  Result := ASym.Col;
  T := LangFirstLine(AToks, ASym.Line);
  while (T <= High(AToks)) and (AToks[T].Line = ASym.Line) do begin
    if (AToks[T].Kind = 'i') and (AToks[T].Low = LowerCase(ASym.Name)) and (AToks[T].Col >= ASym.Col) then exit(AToks[T].Col);
    Inc(T);
  end;
end;

function LangLens(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Toks: TLToks;
  Syms: TList;
  Cand: TStringList;
  Items: array of UnicodeString;
  From, Upto, I, K, Idx, Decls: Integer;
  Sym, Owner: TLSym;
  Key, Word: String;
  Uses_: Integer;
  Note: UnicodeString;
begin
  Result := True;
  From := Integer(TextInt(AArguments, 1));
  Upto := Integer(TextInt(AArguments, 2));
  Items := nil;
  if Upto < From then begin
    AResult := SysStringArray(AVM, Items);
    exit;
  end;
  Toks := LangLex(TextArg(AArguments, 0));
  Syms := LangSymbols(Toks);
  SetLength(Items, Upto - From + 1);
  Cand := TStringList.Create;
  Cand.Sorted := True;
  Cand.Duplicates := dupIgnore;
  Cand.CaseSensitive := True;
  try
    for I := 0 to Syms.Count - 1 do begin
      Sym := TLSym(Syms[I]);
      if (Sym.Line < From) or (Sym.Line > Upto) or (Sym.Name = '') then continue;
      Word := LowerCase(string(UTF8Encode(Sym.Name)));
      if (Word = 'constructor') or (Word = 'destructor') then continue;
      if Sym.IsType or Sym.IsFunc then Cand.AddObject(UTF8Encode(LowerCase(Sym.Name)), nil)
      else if ((Sym.Kind = 'var') or (Sym.Kind = 'property') or (Sym.Kind = 'const')) and LangMemberLine(Toks, Sym.Line) then
        Cand.AddObject(UTF8Encode(LowerCase(Sym.Name)), nil);
    end;
    if Cand.Count = 0 then begin
      AResult := SysStringArray(AVM, Items);
      exit;
    end;
    for I := 0 to High(Toks) do
      if Toks[I].Kind = 'i' then begin
        Idx := Cand.IndexOf(UTF8Encode(Toks[I].Low));
        if Idx >= 0 then Cand.Objects[Idx] := TObject(PtrInt(Cand.Objects[Idx]) + 1);
      end;
    for I := 0 to Syms.Count - 1 do begin
      Sym := TLSym(Syms[I]);
      if (Sym.Line < From) or (Sym.Line > Upto) or (Sym.Name = '') then continue;
      Key := UTF8Encode(LowerCase(Sym.Name));
      Idx := Cand.IndexOf(Key);
      if Idx < 0 then continue;
      if Items[Sym.Line - From] <> '' then continue;
      Decls := 0;
      for K := 0 to Syms.Count - 1 do
        if LowerCase(TLSym(Syms[K]).Name) = LowerCase(Sym.Name) then Inc(Decls);
      Uses_ := Integer(PtrInt(Cand.Objects[Idx])) - Decls;
      if Uses_ < 0 then Uses_ := 0;
      if Uses_ = 0 then Note := 'no usages'
      else if Uses_ = 1 then Note := '1 usage'
      else Note := UnicodeString(IntToStr(Uses_)) + ' usages';
      Items[Sym.Line - From] := WideChar(LangNameCol(Toks, Sym) + 1) + Note;
    end;
    AResult := SysStringArray(AVM, Items);
  finally
    Cand.Free;
    LangFreeSyms(Syms);
  end;
end;

function LangParamHints(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Toks: TLToks;
  Syms: TList;
  Found: TStringList;
  Items: array of UnicodeString;
  Names: array of UnicodeString;
  From, Upto, T, P, J, Depth, ArgIndex, Level: Integer;
  Sym, Cand: TLSym;
  Starting, Member: Boolean;
  Prev, Name: UnicodeString;
  Key: String;
begin
  Result := True;
  From := Integer(TextInt(AArguments, 1));
  Upto := Integer(TextInt(AArguments, 2));
  Items := nil;
  if Upto < From then begin
    AResult := SysStringArray(AVM, Items);
    exit;
  end;
  SetLength(Items, Upto - From + 1);
  Toks := LangLex(TextArg(AArguments, 0));
  Syms := LangSymbols(Toks);
  Found := TStringList.Create;
  Found.Sorted := True;
  Found.Duplicates := dupIgnore;
  try
    T := LangFirstLine(Toks, From);
    while (T <= High(Toks)) and (Toks[T].Line <= Upto) do begin
      if (Toks[T].Kind = 'i') and (T + 1 <= High(Toks)) and (Toks[T + 1].Text = '(') and (Toks[T + 1].Line = Toks[T].Line) then begin
        Prev := '';
        if T > 0 then Prev := Toks[T - 1].Low;
        if (Prev <> 'function') and (Prev <> 'method') and (Prev <> 'constructor') and (Prev <> 'event') and (Prev <> 'procedure') then begin
          Member := Prev = '.';
          Sym := nil;
          if Member then begin
            for J := 0 to Syms.Count - 1 do begin
              Cand := TLSym(Syms[J]);
              if Cand.IsFunc and (Cand.Parent <> '') and (LowerCase(Cand.Name) = Toks[T].Low) then begin
                Sym := Cand;
                break;
              end;
            end;
          end else begin
            Sym := LangResolve(Syms, Toks[T].Text, Toks[T].Line);
            if (Sym <> nil) and not Sym.IsFunc then Sym := nil;
          end;
          if Sym <> nil then begin
            Names := nil;
            for J := 0 to Syms.Count - 1 do
              if (TLSym(Syms[J]).Kind = 'param') and (TLSym(Syms[J]).Parent = Sym.Name) and (TLSym(Syms[J]).Line >= Sym.Line) and
                 (TLSym(Syms[J]).Line <= Sym.Line + 3) then begin
                SetLength(Names, Length(Names) + 1);
                Names[High(Names)] := TLSym(Syms[J]).Name;
              end;
            if Length(Names) > 0 then begin
              P := T + 2;
              Depth := 1;
              ArgIndex := 0;
              Starting := True;
              while (P <= High(Toks)) and (Depth > 0) do begin
                if Toks[P].Kind in ['c', 'd'] then begin
                  Inc(P);
                  continue;
                end;
                if Starting and (Depth = 1) then begin
                  if Toks[P].Text = ')' then break;
                  Starting := False;
                  if (ArgIndex < Length(Names)) and (Toks[P].Line >= From) and (Toks[P].Line <= Upto) then begin
                    Level := 0;
                    if (P < High(Toks)) and (Toks[P].Kind = 'i') and (Toks[P].Low = LowerCase(Names[ArgIndex])) and
                       ((Toks[P + 1].Text = ',') or (Toks[P + 1].Text = ')')) then Level := 1;
                    if (P < High(Toks)) and (Toks[P + 1].Text = ':=') then Level := 1;
                    if Level = 0 then begin
                      Name := Names[ArgIndex];
                      if Length(Name) > 24 then Name := Copy(Name, 1, 24);
                      Found.Add(Format('%.7d:%.5d:', [Toks[P].Line, Toks[P].Col]) + string(UTF8Encode(WideChar(Toks[P].Col + 1) + Name)));
                    end;
                  end;
                end;
                if (Toks[P].Text = '(') or (Toks[P].Text = '[') then Inc(Depth)
                else if (Toks[P].Text = ')') or (Toks[P].Text = ']') then Dec(Depth)
                else if (Toks[P].Text = ',') and (Depth = 1) then begin
                  Inc(ArgIndex);
                  Starting := True;
                end;
                Inc(P);
              end;
            end;
          end;
        end;
      end;
      Inc(T);
    end;
    for T := 0 to Found.Count - 1 do begin
      Key := Found[T];
      P := StrToIntDef(Copy(Key, 1, 7), -1) - From;
      if (P >= 0) and (P < Length(Items)) then begin
        Name := UTF8Decode(Copy(Key, 15, MaxInt));
        if Items[P] <> '' then Items[P] := Items[P] + #1;
        Items[P] := Items[P] + Name;
      end;
    end;
    AResult := SysStringArray(AVM, Items);
  finally
    Found.Free;
    LangFreeSyms(Syms);
  end;
end;

function LangFolds(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
  Toks: TLToks;
  Syms: TList;
  Out_: TStringList;
  Items: array of UnicodeString;
  Lines, I: SizeInt;
begin
  Result := True;
  Text := TextArg(AArguments, 0);
  Toks := LangLex(Text);
  Syms := LangSymbols(Toks);
  Out_ := TStringList.Create;
  Out_.Sorted := True;
  Out_.Duplicates := dupIgnore;
  try
    Lines := 1;
    for I := 1 to Length(Text) do
      if Text[I] = #10 then Inc(Lines);
    LangFoldRanges(Toks, Syms, Lines, Out_);
    SetLength(Items, Out_.Count);
    for I := 0 to Out_.Count - 1 do Items[I] := UTF8Decode(Out_[I]);
    AResult := SysStringArray(AVM, Items);
  finally
    Out_.Free;
    LangFreeSyms(Syms);
  end;
end;

var
  LangHostVM: TTopazXVirtualMachine = nil;

function LangQuery(const AName: String; const AText: UnicodeString; ALine, AColumn: Integer): TTopazLSPStrings;
var
  Args: TTopazXObjectArray;
  Res: TTopazXObject;
  Data: TTopazXTypeArrayData;
  One: TTopazXObjectArray;
  I: SizeInt;
begin
  Result := nil;
  if LangHostVM = nil then LangHostVM := TTopazXVirtualMachine.Create;
  SetLength(Args, 3);
  Args[0] := TTopazXObject(LangHostVM.CreateObjectUnicode(AText));
  Args[1] := TTopazXObject(LangHostVM.CreateObjectLongInteger(ALine));
  Args[2] := TTopazXObject(LangHostVM.CreateObjectLongInteger(AColumn));
  for I := 0 to 2 do LangHostVM.GC.AddRoot(Args[I]);
  Res := nil;
  try
    if AName = 'complete' then LangComplete(LangHostVM, Args, Res)
    else if AName = 'hover' then LangHover(LangHostVM, Args, Res)
    else if AName = 'signature' then LangSignature(LangHostVM, Args, Res)
    else if AName = 'definition' then LangDefinition(LangHostVM, Args, Res)
    else if AName = 'references' then LangReferences(LangHostVM, Args, Res)
    else if AName = 'wordat' then LangWord(LangHostVM, Args, Res)
    else if AName = 'symbols' then LangSymbolsNative(LangHostVM, Args, Res)
    else if AName = 'format' then LangFormat(LangHostVM, Args, Res)
    else if AName = 'folds' then LangFolds(LangHostVM, Args, Res)
    else if AName = 'tokens' then LangTokens(LangHostVM, Args, Res);
    if Res = nil then exit;
    LangHostVM.GC.AddRoot(Res);
    try
      if Res.TypData is TTopazXTypeArrayData then begin
        Data := TTopazXTypeArrayData(Res.TypData);
        SetLength(Result, Data.Size);
        for I := 0 to Data.Size - 1 do begin
          SetLength(One, 1);
          One[0] := Data[I];
          Result[I] := TextArg(One, 0);
        end;
      end else begin
        SetLength(One, 1);
        One[0] := Res;
        SetLength(Result, 1);
        Result[0] := TextArg(One, 0);
      end;
    finally
      LangHostVM.GC.RemoveRoot(Res);
    end;
  finally
    for I := 0 to 2 do LangHostVM.GC.RemoveRoot(Args[I]);
  end;
end;

procedure RegisterStdLanguage(AVM: TTopazVirtualMachineBase);
var
  VM: TTopazXVirtualMachine;
  S, I: TTopazXType;
  SA: TTopazXType;
begin
  VM := TTopazXVirtualMachine(AVM);
  S := VM.BasicTypeByKind(okUnicodeString);
  I := VM.BasicTypeByKind(okInt64);
  SA := TTopazXType(VM.GetGlobalType(Hash('ARRAY(UNICODESTRING)')));
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'DIAGNOSTICS', @LangDiagnostics, ['TEXT'], [S], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'DIAGNOSTICS', @LangDiagnostics, ['TEXT', 'PATH'], [S, S], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'SYMBOLS', @LangSymbolsNative, ['TEXT'], [S], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'COMPLETE', @LangComplete, ['TEXT', 'LINE', 'COLUMN'], [S, I, I], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'HOVER', @LangHover, ['TEXT', 'LINE', 'COLUMN'], [S, I, I], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'SIGNATURE', @LangSignature, ['TEXT', 'LINE', 'COLUMN'], [S, I, I], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'DEFINITION', @LangDefinition, ['TEXT', 'LINE', 'COLUMN'], [S, I, I], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'REFERENCES', @LangReferences, ['TEXT', 'LINE', 'COLUMN'], [S, I, I], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'WORDAT', @LangWord, ['TEXT', 'LINE', 'COLUMN'], [S, I, I], S);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'FORMAT', @LangFormat, ['TEXT', 'WIDTH'], [S, I], S);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'OUTLINE', @LangOutline, ['TEXT'], [S], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'BREADCRUMB', @LangBreadcrumb, ['TEXT', 'LINE'], [S, I], S);
  TopazLSPLanguageQuery := @LangQuery;
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'TOKENS', @LangTokens, ['TEXT'], [S], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'FOLDS', @LangFolds, ['TEXT'], [S], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'KEYWORDS', @LangKeywordsNative, [], [], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'SPANS', @LangSpans, ['TEXT', 'FROM', 'TO'], [S, I, I], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'SYMBOLAT', @LangSymbolAt, ['TEXT', 'LINE', 'COLUMN'], [S, I, I], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'FOLDMAP', @LangFoldMap, ['TEXT'], [S], S);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'STICKY', @LangSticky, ['TEXT', 'LINE'], [S, I], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'LENS', @LangLens, ['TEXT', 'FROM', 'TO'], [S, I, I], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'PARAMHINTS', @LangParamHints, ['TEXT', 'FROM', 'TO'], [S, I, I], SA);
end;
