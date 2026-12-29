{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type

  { TLTok }

  TLTok = record
    Line, Col, EndLine, EndCol: Integer;
    Kind, AsmKind: Char;
    Text, Low: UnicodeString;
    Raw: TTopazSourceTokenKind;
  end;
  TLToks = array of TLTok;

  { TLSym }

  TLSym = class
    Kind, Name, Sig, Doc, Parent, TypeName, Bases, Expr: UnicodeString;
    Line, Col, EndLine, Order, Indent: Integer;
    IsType, IsFunc, Inferred: Boolean;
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
    if Count >= Length(Result) then
      SetLength(Result, Length(Result) * 2 + 64);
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
      Line := TopazUTF8Decode(Lines[L]);
      I := 1;
      if Open then begin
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
          if Copy(Line, I, 3) = '{**' then
            Kind := 'd';
          while (I <= Length(Line)) and (Line[I] <> '}') do
            Inc(I);
          if I <= Length(Line) then begin
            Push(L, Start - 1, L, I, Kind, Copy(Line, Start, I - Start + 1));
            Inc(I);
          end else begin
            Open := True;
            StartLine := L;
            Buffer := Copy(Line, Start, MaxInt);
            if Count >= Length(Result) then
              SetLength(Result, Length(Result) * 2 + 64);
            Result[Count].Col := Start - 1;
            I := Length(Line) + 1;
          end;
        end else if Ch in ['''', '"'] then begin
          Start := I;
          Inc(I);
          while (I <= Length(Line)) do begin
            if (Ch = '"') and (Line[I] = '\') then
              Inc(I, 2)
            else if Line[I] = Ch then begin
              if (Ch = '''') and (I < Length(Line)) and (Line[I + 1] = '''') then
                Inc(I, 2)
              else
                break;
            end else
              Inc(I);
          end;
          Push(L, Start - 1, L, I, 's', Copy(Line, Start, I - Start + 1));
          Inc(I);
        end else if Ch in ['0'..'9'] then begin
          Start := I;
          while (I <= Length(Line)) and (LangIsIdent(Line[I]) or ((Line[I] = '.') and (I < Length(Line)) and
            (Line[I + 1] in ['0'..'9']))) do
            Inc(I);
          Push(L, Start - 1, L, I - 1, 'n', Copy(Line, Start, I - Start));
        end else if LangIsIdent(Ch) then begin
          Start := I;
          while (I <= Length(Line)) and LangIsIdent(Line[I]) do
            Inc(I);
          Push(L, Start - 1, L, I - 1, 'i', Copy(Line, Start, I - Start));
        end else begin
          Start := I;
          if (I < Length(Line)) and (Copy(Line, I, 2) = ':=') then
            Inc(I, 2)
          else
            Inc(I);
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
    if AKind in TOPAZSOURCELEXER_KEYWORDS_TOKENS_SET then
      Result := 'i'
    else
      Result := 'p';
  end;
end;

function LangOpLength(const ASource: UnicodeString; AIndex: SizeInt): SizeInt;
const
  Ops3: array[0..3] of UnicodeString = ('<<=', '>>=', '**=', '...');
  Ops2: array[0..20] of UnicodeString = ('#[', ':=', '<=', '>=', '<>', '=>', '->', '..', '+=', '-=', '*=',
    '/=', '<<', '>>', '**', '?.', '??', '[|', '|]', '!=', '==');
var
  I: SizeInt;
  Piece: UnicodeString;
begin
  Piece := Copy(ASource, AIndex, 3);
  for I := 0 to High(Ops3) do
    if Piece = Ops3[I] then
      exit(3);
  Piece := Copy(ASource, AIndex, 2);
  for I := 0 to High(Ops2) do
    if Piece = Ops2[I] then
      exit(2);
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
  if (StartIndex < 1) or (StartIndex > Length(Source)) or (StopIndex < StartIndex) then
    exit(AToken.Term);
  if not (AToken.Kind in [stkString, stkChar, stkEnhancedString, stkComment, stkDocComment, stkInteger,
    stkFloat, stkIdentifier]) and not (AToken.Kind in TOPAZSOURCELEXER_KEYWORDS_TOKENS_SET) then begin
    if AToken.Kind in [stkInterpolationStart, stkInterpolationEnd] then
      exit(Copy(Source, StartIndex, Length(AToken.Term)));
    exit(Copy(Source, StartIndex, LangOpLength(Source, StartIndex)));
  end;
  if (((AToken.Kind in [stkString, stkChar]) and (Source[StartIndex] in ['''', '"'])) or
     (AToken.Kind = stkEnhancedString)) and (StopIndex <= Length(Source)) and
     (Source[StopIndex] in ['''', '"']) then
    Inc(StopIndex)
  else if (AToken.Kind in [stkComment, stkDocComment]) and (Source[StartIndex] = '{') and
     (StopIndex <= Length(Source)) and (Source[StopIndex] = '}') then
    Inc(StopIndex);
  if (AToken.Kind = stkComment) and (StartIndex > 1) and (Source[StartIndex] = '/') and
    (Source[StartIndex - 1] = '/') then begin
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
  while (Result <> '') and (Result[Length(Result)] in [#10, #13]) do
    Delete(Result, Length(Result), 1);
  if Result = '' then
    Result := AToken.Term;
end;

type

  { TLTokenCollector }

  TLTokenCollector = class
  public
    Items: array of TTopazSourceToken;
    Count: SizeInt;
    procedure Take(constref AToken: TTopazSourceToken);
  end;

{ TLTokenCollector }

procedure TLTokenCollector.Take(constref AToken: TTopazSourceToken);
begin
  if Count >= Length(Items) then
    SetLength(Items, Length(Items) * 2 + 64);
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
      if Kind = #0 then
        continue;
      Src := LangTokenSource(Tok, Skip);
      if Src = '' then
        continue;
      Result[Count].Line := Tok.StartPos.Line - 1 + ALineOffset;
      Result[Count].Col := Tok.StartPos.Column - 1 + Skip;
      Result[Count].Kind := Kind;
      Result[Count].Raw := Tok.Kind;
      Result[Count].Text := Src;
      Result[Count].Low := LowerCase(Src);
      Result[Count].EndLine := Result[Count].Line;
      Result[Count].EndCol := Result[Count].Col + Length(Src) - 1;
      for Cur := 1 to Length(Src) do
        if (Src[Cur] = #10) or ((Src[Cur] = #13) and ((Cur = Length(Src)) or
          (Src[Cur + 1] <> #10))) then begin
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
    if AText[I] = #10 then
      Inc(L);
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
  for N := 0 to High(ASource) do
    ADest[Length(ADest) - Length(ASource) + N] := ASource[N];
end;

threadvar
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
        if Rest = '' then
          exit;
      end;
      on Exception do begin
        LangFell := True;
        LangAppendToks(Result, LangLexLegacy(Rest));
        exit;
      end;
    end;
  end;
end;

threadvar
  LangAsmFirst, LangAsmLast, LangAsmHead: array of Integer;
  LangCacheText: UnicodeString;
  LangCacheToks: TLToks;
  LangSymsList: TList;
  LangIdx: TStringList;
  LangIdxFor: TList;
  LangFileCache: TStringList;
  LangDocDir: String;

procedure LangDropDerived;
var
  I: SizeInt;
begin
  if LangSymsList <> nil then begin
    for I := 0 to LangSymsList.Count - 1 do
      TLSym(LangSymsList[I]).Free;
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
    if AToks[Mid].Line < ALine then
      Lo := Mid + 1
    else
      Hi := Mid;
  end;
  Result := Lo;
end;

function LangCountLines(const AText: UnicodeString; ALength: SizeInt): Integer;
var
  I: SizeInt;
begin
  Result := 0;
  for I := 1 to ALength do
    if AText[I] = #10 then
      Inc(Result);
end;

function LangLexIncremental(const AText: UnicodeString; out AResult: TLToks): Boolean;
var
  OldLen, NewLen, D1, MaxLs, Ls, Q, BN, BO, CS, I, Total, Pos: SizeInt;
  W0, NewBound, OldBound, Delta, I0, I1: Integer;
  Chunk: UnicodeString;
  Mid: TLToks;
  Again, Closed: Boolean;
begin
  Result := False;
  OldLen := Length(LangCacheText);
  NewLen := Length(AText);
  if (OldLen = 0) or (Length(LangCacheToks) = 0) then
    exit;
  D1 := 1;
  while (D1 <= OldLen) and (D1 <= NewLen) and (LangCacheText[D1] = AText[D1]) do
    Inc(D1);
  MaxLs := OldLen;
  if NewLen < MaxLs then
    MaxLs := NewLen;
  Dec(MaxLs, D1 - 1);
  Ls := 0;
  while (Ls < MaxLs) and (LangCacheText[OldLen - Ls] = AText[NewLen - Ls]) do
    Inc(Ls);
  W0 := LangCountLines(AText, D1 - 1);
  BN := NewLen + 1;
  BO := OldLen + 1;
  Closed := False;
  for Q := NewLen - Ls + 1 to NewLen do
    if AText[Q] = #10 then begin
      Closed := True;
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
  if not Closed then begin
    I1 := Length(LangCacheToks);
    Inc(NewBound);
    Inc(OldBound);
    Delta := NewBound - OldBound;
  end;
  if I1 < I0 then
    exit;
  if (I1 > 0) and (LangCacheToks[I1 - 1].EndLine >= OldBound) and (I1 > I0) then
    exit;
  CS := LangLineStart(AText, W0);
  if BN - CS > NewLen div 2 + 400 then
    exit;
  Chunk := Copy(AText, CS, BN - CS);
  LangFell := False;
  Mid := nil;
  if Chunk <> '' then
    Mid := LangLexChunk(Chunk, W0);
  if LangFell then
    exit;
  if (Length(Mid) > 0) and (Mid[High(Mid)].EndLine > Mid[High(Mid)].Line) and
    (Mid[High(Mid)].EndLine >= NewBound - 1) then
    exit;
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

type

  { TLRegion }

  TLRegion = record
    Line, Col, EndCol, Kind: Integer;
    Live, Dead: Boolean;
    Outcome, Note, NoteLine, OpenLine, FirstRef, LastRef: Integer;
    Open, Condition, Expands, Subject: UnicodeString;
  end;
  TLRegions = array of TLRegion;

  { TLDefine }

  TLDefine = record
    Key, Written, Params, Body, Comment, Doc: UnicodeString;
    Line, Removed: Integer;
  end;
  TLDefines = array of TLDefine;

  { TLRef }

  TLRef = record
    Line, Col, EndCol, Def, State: Integer;
    Name, Value, Typ, Call, CallValue: UnicodeString;
  end;
  TLRefs = array of TLRef;

function LangPreprocess(const AText: UnicodeString; var ARegions: TLRegions; var ADefines: TLDefines;
  var ARefs: TLRefs): UnicodeString;
type

  { TBranch }

  TBranch = record
    Parent, Active, Taken: Boolean;
    Open: UnicodeString;
    Line: Integer;
  end;
const
  Words = ' DEF DEFINE NDEF UNDEFINE VAL VALUE IF ELSE END WARN WARNING FATAL ERROR ';
var
  Data: TTopazSourceLexerData;
  Stack: array of TBranch;
  I, N, J, K, Line, LineStart, Count, Depth: SizeInt;
  Quote: System.WideChar;
  Active: Boolean;
  DefineCount, RefCount: Integer;

  function Live: Boolean;
  begin
    Result := (Length(Stack) = 0) or Stack[High(Stack)].Active;
  end;

  procedure Add(ALine, ACol, AEndCol, AKind: Integer);
  begin
    if AEndCol <= ACol then
      exit;
    if Count > High(ARegions) then
      SetLength(ARegions, Count * 2 + 16);
    ARegions[Count].Line := ALine;
    ARegions[Count].Col := ACol;
    ARegions[Count].EndCol := AEndCol;
    ARegions[Count].Kind := AKind;
    ARegions[Count].Live := True;
    ARegions[Count].Dead := False;
    ARegions[Count].Outcome := -1;
    ARegions[Count].Note := 0;
    ARegions[Count].NoteLine := -1;
    ARegions[Count].OpenLine := -1;
    ARegions[Count].FirstRef := RefCount;
    ARegions[Count].LastRef := RefCount - 1;
    ARegions[Count].Open := '';
    ARegions[Count].Condition := '';
    ARegions[Count].Expands := '';
    ARegions[Count].Subject := '';
    Inc(Count);
  end;

  procedure Mute(AFrom, ATo: SizeInt);
  var
    Q, Start: SizeInt;
  begin
    Start := 0;
    for Q := AFrom to ATo do
      if not (Result[Q] in [#10, #13]) then begin
        if (Start = 0) and (Result[Q] > ' ') then
          Start := Q;
        Result[Q] := ' ';
      end;
    if Start > 0 then
      Add(Line, Start - LineStart, ATo + 1 - LineStart, 19);
  end;

  procedure Define(const ADirective: UnicodeString);
  var
    Lexer: TTopazSourceLexer;
  begin
    Lexer := TTopazSourceLexer.Create('DIRECTIVE', ADirective);
    try
      try
        Lexer.Data := Data;
        Lexer.Tokenize(0);
      except
        on E: Exception do;
      end;
    finally
      Lexer.Free;
    end;
  end;

  function Judge(const AExpression: UnicodeString): Integer;
  var
    Value: TTopazSourceDefineItemValue;
  begin
    Result := 2;
    try
      Value := Data.Evaluate(AExpression);
      if Value.Kind <> vkUndefined then
        Result := Ord(Value.AsBoolean);
    except
      on E: Exception do
        Result := 2;
    end;
  end;

  function PlatformGuarded: Boolean;
  var
    K, Q: SizeInt;
    Padded: UnicodeString;
  begin
    Result := False;
    for K := 0 to High(Stack) do begin
      Padded := ' ' + TopazUpperCase(Stack[K].Open) + ' ';
      for Q := 1 to Length(Padded) do
        if not LangIsIdent(Padded[Q]) then
          Padded[Q] := ' ';
      if (Pos(' WINDOWS ', Padded) > 0) or (Pos(' LINUX ', Padded) > 0) or (Pos(' MACOS ', Padded) > 0) or
        (Pos(' UNIX ', Padded) > 0) or (Pos(' CPU64 ', Padded) > 0) or (Pos(' CPU32 ', Padded) > 0) or
        (Pos(' CPU16 ', Padded) > 0) or (Pos(' TARGET_CPU ', Padded) > 0) then
        exit(True);
    end;
  end;

  function Shown(const AValue: TTopazSourceDefineItemValue): UnicodeString;
  begin
    case AValue.Kind of
      vkString: Result := '''' + AValue.AsString + '''';
      vkInteger, vkDouble, vkBoolean: Result := AValue.AsString;
    else
      Result := '';
    end;
  end;

  function TypeOf(const AValue: TTopazSourceDefineItemValue): UnicodeString;
  begin
    case AValue.Kind of
      vkString: Result := 'String';
      vkInteger: Result := 'Integer';
      vkDouble: Result := 'Float';
      vkBoolean: Result := 'Boolean';
    else
      Result := '';
    end;
  end;

  function Computed(const AExpression: UnicodeString): UnicodeString;
  begin
    Result := '';
    try
      Result := Shown(Data.Evaluate(AExpression));
    except
      on E: Exception do
        Result := '';
    end;
  end;

  function Latest(const AKey: UnicodeString): Integer;
  begin
    Result := DefineCount - 1;
    while (Result >= 0) and (ADefines[Result].Key <> AKey) do
      Dec(Result);
  end;

  function DocAbove(AFrom: SizeInt): UnicodeString;
  var
    Q, From: SizeInt;
  begin
    Result := '';
    Q := AFrom - 1;
    while (Q > 0) and (AText[Q] <= ' ') do
      Dec(Q);
    if (Q < 1) or (AText[Q] <> '}') then
      exit;
    From := Q - 1;
    while (From > 0) and (AText[From] <> '{') do
      Dec(From);
    if (From < 1) or (Copy(AText, From, 3) <> '{**') then
      exit;
    if (Q - From > 3) and (AText[Q - 1] = '*') then
      Dec(Q);
    Result := Trim(Copy(AText, From + 3, Q - From - 3));
  end;

  function NameAt(const ARest: UnicodeString): UnicodeString;
  var
    Q: SizeInt;
  begin
    Q := 1;
    while (Q <= Length(ARest)) and LangIsIdent(ARest[Q]) do
      Inc(Q);
    Result := Copy(ARest, 1, Q - 1);
  end;

  procedure Remember(AFrom: SizeInt; const ARest, AComment: UnicodeString);
  var
    Entry: TLDefine;
    Q, Level: SizeInt;
    Tail: UnicodeString;
  begin
    Entry.Written := NameAt(ARest);
    if Entry.Written = '' then
      exit;
    Entry.Key := TopazUpperCase(Entry.Written);
    Entry.Params := '';
    Entry.Body := '';
    Entry.Comment := AComment;
    Entry.Doc := DocAbove(AFrom);
    Entry.Line := Line;
    Entry.Removed := -1;
    Tail := Trim(Copy(ARest, Length(Entry.Written) + 1, Length(ARest)));
    if Copy(Tail, 1, 1) = '(' then begin
      Level := 0;
      Q := 1;
      repeat
        if Tail[Q] = '(' then
          Inc(Level)
        else if Tail[Q] = ')' then
          Dec(Level);
        Inc(Q);
      until (Q > Length(Tail)) or (Level = 0);
      Entry.Params := Copy(Tail, 1, Q - 1);
      Tail := Trim(Copy(Tail, Q, Length(Tail)));
    end;
    if Copy(Tail, 1, 2) = ':=' then
      Entry.Body := Trim(Copy(Tail, 3, Length(Tail)));
    if DefineCount > High(ADefines) then
      SetLength(ADefines, DefineCount * 2 + 8);
    ADefines[DefineCount] := Entry;
    Inc(DefineCount);
  end;

  procedure Refer(AFrom, ATo: SizeInt; const AParams: UnicodeString);
  var
    Q, From, Stop, Level: SizeInt;
    Name, Key: UnicodeString;
    Mark: System.WideChar;
    First: Boolean;
    Item: TTopazSourceDefineItem;
    Ref: TLRef;
  begin
    Q := AFrom + 1;
    First := True;
    while Q < ATo do begin
      if AText[Q] = '~' then
        break;
      if (AText[Q] = '''') or (AText[Q] = '"') then begin
        Mark := AText[Q];
        Inc(Q);
        while (Q < ATo) and (AText[Q] <> Mark) do
          Inc(Q);
        Inc(Q);
      end else if LangIsIdent(AText[Q]) then begin
        From := Q;
        while (Q < ATo) and LangIsIdent(AText[Q]) do
          Inc(Q);
        Name := Copy(AText, From, Q - From);
        Key := TopazUpperCase(Name);
        if not First and not (AText[From] in ['0'..'9']) and
          (Pos(' ' + Key + ' ', ' AND OR NOT XOR IF DIV MOD SHL SHR ') = 0) then begin
          Ref.Line := Line;
          Ref.Col := From - LineStart;
          Ref.EndCol := Q - LineStart;
          Ref.Name := Name;
          Ref.Value := '';
          Ref.Typ := '';
          Ref.Call := '';
          Ref.CallValue := '';
          Ref.Def := Latest(Key);
          Ref.State := 0;
          if Pos(' ' + Key + ' ', AParams) > 0 then
            Ref.State := 4
          else if Data.Defines.FindOnly(Key, Item) then begin
            if Assigned(Item.Body) or (Key = 'DEF') or (Key = 'NDEF') then
              Ref.State := 3
            else begin
              Ref.Value := Shown(Item.Value);
              Ref.Typ := TypeOf(Item.Value);
              if Ref.Value = '' then
                Ref.State := 1
              else
                Ref.State := 2;
            end;
          end;
          Stop := Q;
          while (Stop < ATo) and (AText[Stop] = ' ') do
            Inc(Stop);
          if (Ref.State = 3) and (Stop < ATo) and (AText[Stop] = '(') and (AParams = '') then begin
            Level := 0;
            repeat
              if AText[Stop] = '(' then
                Inc(Level)
              else if AText[Stop] = ')' then
                Dec(Level);
              Inc(Stop);
            until (Stop >= ATo) or (Level = 0);
            if Level = 0 then begin
              Ref.Call := Copy(AText, From, Stop - From);
              Ref.CallValue := Computed(Ref.Call);
            end;
          end;
          if RefCount > High(ARefs) then
            SetLength(ARefs, RefCount * 2 + 16);
          ARefs[RefCount] := Ref;
          Inc(RefCount);
        end;
        First := False;
      end else
        Inc(Q);
    end;
    ARegions[Count - 1].LastRef := RefCount - 1;
  end;

  function Directive(AFrom: SizeInt; out AStop: SizeInt): Boolean;
  var
    Q, From, Cut: SizeInt;
    Mark: System.WideChar;
    Word, Rest, Second, Comment, Subject, Params, Condition: UnicodeString;
    Outer, Wanted: Boolean;
    Outcome, Note, NoteLine, OpenLine, Found: Integer;
    Open, Expands: UnicodeString;
  begin
    Result := False;
    AStop := AFrom;
    Q := AFrom + 1;
    if (Q <= N) and (AText[Q] = '!') then begin
      AStop := Q;
      Add(Line, AFrom - LineStart, Q + 1 - LineStart, 20);
      ARegions[Count - 1].Live := Live;
      ARegions[Count - 1].Dead := not Live;
      exit(True);
    end;
    while (Q <= N) and (AText[Q] in [' ', #9]) do
      Inc(Q);
    From := Q;
    while (Q <= N) and LangIsIdent(AText[Q]) do
      Inc(Q);
    Word := TopazUpperCase(Copy(AText, From, Q - From));
    if (Word = '') or (Pos(' ' + Word + ' ', Words) = 0) then
      exit;
    From := Q;
    while (Q <= N) and not (AText[Q] in ['|', '~', #10]) do begin
      if ((AText[Q] = '''') or (AText[Q] = '"')) and (Word <> 'WARN') and (Word <> 'WARNING') and
        (Word <> 'ERROR') and (Word <> 'FATAL') then begin
        Mark := AText[Q];
        Inc(Q);
        while (Q <= N) and (AText[Q] <> Mark) and (AText[Q] <> #10) do
          Inc(Q);
      end;
      if (Q <= N) and (AText[Q] <> #10) then
        Inc(Q);
    end;
    Rest := Trim(Copy(AText, From, Q - From));
    Cut := Q;
    while (Q <= N) and not (AText[Q] in ['|', #10]) do
      Inc(Q);
    if (Q > N) or (AText[Q] <> '|') then
      exit;
    Comment := '';
    if AText[Cut] = '~' then
      Comment := Trim(Copy(AText, Cut + 1, Q - Cut - 1));
    AStop := Q;
    Result := True;
    Outer := Live;
    Outcome := -1;
    Note := 0;
    NoteLine := -1;
    OpenLine := -1;
    Open := '';
    Expands := '';
    Subject := '';
    Params := '';
    Condition := '';
    if Word = 'IF' then begin
      Condition := Rest;
      Outcome := Judge(Rest);
      Wanted := Outcome <> 0;
      SetLength(Stack, Length(Stack) + 1);
      Stack[High(Stack)].Parent := Outer;
      Stack[High(Stack)].Active := Outer and Wanted;
      Stack[High(Stack)].Taken := Stack[High(Stack)].Active;
      Stack[High(Stack)].Open := Copy(AText, AFrom, Q - AFrom + 1);
      Stack[High(Stack)].Line := Line;
    end else if (Word = 'ELSE') and (Length(Stack) > 0) then begin
      Open := Stack[High(Stack)].Open;
      OpenLine := Stack[High(Stack)].Line;
      Wanted := Stack[High(Stack)].Parent and not Stack[High(Stack)].Taken;
      Second := TopazUpperCase(Copy(Rest, 1, 2));
      if Second = 'IF' then begin
        Condition := Trim(Copy(Rest, 3, Length(Rest)));
        Outcome := Judge(Condition);
        Wanted := Wanted and (Outcome <> 0);
      end;
      Stack[High(Stack)].Active := Wanted;
      if Wanted then
        Stack[High(Stack)].Taken := True;
    end else if (Word = 'END') and (Length(Stack) > 0) then begin
      Open := Stack[High(Stack)].Open;
      OpenLine := Stack[High(Stack)].Line;
      SetLength(Stack, Length(Stack) - 1);
    end else if (Word = 'DEF') or (Word = 'DEFINE') then begin
      Subject := NameAt(Rest);
      Found := Latest(TopazUpperCase(Subject));
      if not Outer then
        Note := 4
      else if (Subject <> '') and Data.Defines.FindOnly(TopazUpperCase(Subject)) then begin
        Note := 1;
        if Found >= 0 then
          NoteLine := ADefines[Found].Line;
      end else begin
        Define(Copy(AText, AFrom, Q - AFrom + 1));
        if Data.Defines.FindOnly(TopazUpperCase(Subject)) then
          Remember(AFrom, Rest, Comment);
      end;
      From := Pos(UnicodeString('('), Rest);
      Cut := Pos(UnicodeString(')'), Rest);
      if (From > 0) and (Cut > From) and (Trim(Copy(Rest, Length(Subject) + 1,
        From - Length(Subject) - 1)) = '') then
        Params := ' ' + TopazUpperCase(UnicodeStringReplace(UnicodeStringReplace(Copy(Rest, From + 1,
          Cut - From - 1), ' ', '', [rfReplaceAll]), ',', ' ', [rfReplaceAll])) + ' ';
    end else if (Word = 'NDEF') or (Word = 'UNDEFINE') then begin
      Subject := NameAt(Rest);
      Found := Latest(TopazUpperCase(Subject));
      if not Outer then
        Note := 4
      else if Data.Defines.FindOnly(TopazUpperCase(Subject)) then begin
        Note := 2;
        Define(Copy(AText, AFrom, Q - AFrom + 1));
        if Found >= 0 then begin
          NoteLine := ADefines[Found].Line;
          ADefines[Found].Removed := Line;
        end;
      end else
        Note := 3;
    end else if (Word = 'VAL') or (Word = 'VALUE') then
      Expands := Computed(Rest)
    else if ((Word = 'ERROR') or (Word = 'FATAL')) and Outer then begin
      Expands := Rest;
      Note := 6;
      if PlatformGuarded then
        Note := 5;
    end;
    Add(Line, AFrom - LineStart, Q + 1 - LineStart, 20);
    ARegions[Count - 1].Live := Live;
    if (Word = 'IF') and (Length(Stack) > 0) then
      ARegions[Count - 1].Dead := not Stack[High(Stack)].Parent
    else if (Word = 'ELSE') and (Length(Stack) > 0) then
      ARegions[Count - 1].Dead := not Stack[High(Stack)].Parent
    else if Word = 'END' then
      ARegions[Count - 1].Dead := not Live
    else
      ARegions[Count - 1].Dead := not Outer;
    ARegions[Count - 1].Outcome := Outcome;
    ARegions[Count - 1].Note := Note;
    ARegions[Count - 1].NoteLine := NoteLine;
    ARegions[Count - 1].OpenLine := OpenLine;
    ARegions[Count - 1].Open := Open;
    ARegions[Count - 1].Condition := Condition;
    ARegions[Count - 1].Expands := Expands;
    ARegions[Count - 1].Subject := Subject;
    if (Word <> 'WARN') and (Word <> 'WARNING') and (Word <> 'ERROR') and (Word <> 'FATAL') and
      (Word <> 'END') then
      Refer(AFrom, Q, Params);
  end;

  procedure NewLine(AAt: SizeInt);
  begin
    Inc(Line);
    LineStart := AAt + 1;
  end;

var
  Stop, From: SizeInt;
  Value: Boolean;
begin
  Result := AText;
  Count := 0;
  DefineCount := 0;
  RefCount := 0;
  SetLength(ARegions, 0);
  SetLength(ADefines, 0);
  SetLength(ARefs, 0);
  if Pos(UnicodeString('|'), AText) = 0 then
    exit;
  UniqueString(Result);
  Data := TTopazSourceLexerData.Create(nil);
  try
    Stack := nil;
    N := Length(AText);
    I := 1;
    Line := 0;
    LineStart := 1;
    From := 1;
    Depth := 0;
    Quote := #0;
    while I <= N do begin
      if AText[I] = #10 then begin
        if not Live then
          Mute(From, I - 1);
        NewLine(I);
        From := I + 1;
        Quote := #0;
        Inc(I);
        continue;
      end;
      if Depth > 0 then begin
        if AText[I] = '{' then
          Inc(Depth)
        else if AText[I] = '}' then
          Dec(Depth);
      end else if Quote <> #0 then begin
        if (Quote = '"') and (AText[I] = '\') and (I < N) and (AText[I + 1] <> #10) then
          Inc(I)
        else if AText[I] = Quote then
          Quote := #0;
      end else if (AText[I] = '''') or (AText[I] = '"') then
        Quote := AText[I]
      else if AText[I] = '{' then
        Depth := 1
      else if (AText[I] = '/') and (I < N) and (AText[I + 1] = '/') then begin
        while (I < N) and (AText[I + 1] <> #10) do
          Inc(I);
      end else if AText[I] = '|' then begin
        Active := Live;
        if Directive(I, Stop) then begin
          if not Active then
            Mute(From, I - 1);
          for J := I to Stop do
            Result[J] := ' ';
          if Active and (Copy(TopazUpperCase(Trim(Copy(AText, I + 1, 6))), 1, 3) = 'VAL') then
            Result[I] := '0';
          I := Stop + 1;
          From := I;
          continue;
        end;
      end;
      Inc(I);
    end;
    if not Live and (From <= N) then
      Mute(From, N);
  finally
    SetLength(ARegions, Count);
    SetLength(ADefines, DefineCount);
    SetLength(ARefs, RefCount);
    Data.Free;
  end;
end;

threadvar
  LangCacheRaw: UnicodeString;
  LangCacheRegions: TLRegions;
  LangCacheDefines: TLDefines;
  LangCacheRefs: TLRefs;

function LangAsmEnd(const AText: UnicodeString; AFrom: SizeInt): SizeInt;
var
  I, Depth: SizeInt;
  LineStart: Boolean;
  Quote: System.WideChar;
begin
  Depth := 0;
  Quote := #0;
  LineStart := True;
  I := AFrom;
  while I <= Length(AText) do begin
    if LineStart and (Depth = 0) and not (AText[I] in [#9, #32, #13, #10]) then begin
      if (I + 2 <= Length(AText)) and (LowerCase(Copy(AText, I, 3)) = 'end') and
        ((I + 3 > Length(AText)) or not LangIsIdent(AText[I + 3])) then
        exit(I);
      LineStart := False;
    end;
    if Quote <> #0 then begin
      if (AText[I] = Quote) or (AText[I] = #10) then
        Quote := #0;
    end else if (AText[I] = '''') or (AText[I] = '"') then
      Quote := AText[I]
    else if AText[I] = '{' then
      Inc(Depth)
    else if (AText[I] = '}') and (Depth > 0) then
      Dec(Depth);
    if AText[I] = #10 then
      LineStart := True;
    Inc(I);
  end;
  Result := Length(AText) + 1;
end;

function LangAsmInside(ALine: Integer): Boolean;
var
  I: SizeInt;
begin
  Result := False;
  for I := 0 to High(LangAsmFirst) do
    if (ALine > LangAsmFirst[I]) and (ALine < LangAsmLast[I]) then
      exit(True);
end;

function LangAsmRetokenize(const AText: UnicodeString; const AToks: TLToks): TLToks;
var
  Starts: array of SizeInt;
  Count, I, N, Body, Stop, Depth, Line, PendingLine, HeadLine: SizeInt;
  Pending: Boolean;

  function Offset(const AToken: TLTok): SizeInt;
  begin
    if AToken.Line < Length(Starts) then
      Result := Starts[AToken.Line] + AToken.Col
    else
      Result := Length(AText) + 1;
  end;

  procedure Put(const AToken: TLTok);
  begin
    if Count = Length(Result) then
      SetLength(Result, Count * 2 + 64);
    Result[Count] := AToken;
    Inc(Count);
  end;

  procedure Emit(AFrom, ATo, ALine: SizeInt; AKind, AAsm: Char; ARaw: TTopazSourceTokenKind);
  var
    Token: TLTok;
    Cur: SizeInt;
  begin
    Token := Default(TLTok);
    Token.Kind := AKind;
    Token.AsmKind := AAsm;
    Token.Raw := ARaw;
    Token.Text := Copy(AText, AFrom, ATo - AFrom);
    Token.Low := LowerCase(Token.Text);
    Token.Line := ALine;
    Token.Col := AFrom - Starts[ALine];
    Token.EndLine := ALine;
    Token.EndCol := Token.Col + Length(Token.Text) - 1;
    for Cur := 1 to Length(Token.Text) do
      if (Token.Text[Cur] = #10) or ((Token.Text[Cur] = #13) and ((Cur = Length(Token.Text)) or
        (Token.Text[Cur + 1] <> #10))) then begin
        Inc(Token.EndLine);
        Token.EndCol := Length(Token.Text) - Cur - 1;
      end;
    Put(Token);
  end;

  procedure Scan(AFrom, ATo, AStartLine: SizeInt);
  var
    P, Q, Cur, Words, Commas, Brackets, BrComma, Seg, K: SizeInt;
    Op, Word: UnicodeString;
    C: System.WideChar;
    Cls: Char;
  begin
    P := AFrom;
    Cur := AStartLine;
    Words := 0;
    Commas := 0;
    Brackets := 0;
    BrComma := 0;
    Op := '';
    while P < ATo do begin
      C := AText[P];
      if C = #10 then begin
        Inc(Cur);
        Words := 0;
        Commas := 0;
        Brackets := 0;
        Op := '';
        Inc(P);
      end else if C <= ' ' then
        Inc(P)
      else if C = '{' then begin
        Q := P;
        while (Q < ATo) and (AText[Q] <> '}') do
          Inc(Q);
        if Q < ATo then
          Inc(Q);
        Emit(P, Q, Cur, 'c', #0, stkComment);
        while P < Q do begin
          if AText[P] = #10 then
            Inc(Cur);
          Inc(P);
        end;
      end else if (C = '/') and (P + 1 < ATo) and (AText[P + 1] = '/') then begin
        Q := P;
        while (Q < ATo) and (AText[Q] <> #10) and (AText[Q] <> #13) do
          Inc(Q);
        Emit(P, Q, Cur, 'c', #0, stkComment);
        P := Q;
      end else if (C = '''') or (C = '"') then begin
        Q := P + 1;
        while (Q < ATo) and (AText[Q] <> #10) and (AText[Q] <> #13) do begin
          if (C = '"') and (AText[Q] = '\') and (Q + 1 < ATo) and (AText[Q + 1] <> #10) then
            Inc(Q, 2)
          else if AText[Q] = C then
            break
          else
            Inc(Q);
        end;
        if (Q < ATo) and (AText[Q] = C) then
          Inc(Q);
        Emit(P, Q, Cur, 's', #0, stkString);
        P := Q;
      end else if C = '#' then begin
        Q := P + 1;
        if (Q < ATo) and ((AText[Q] = '-') or (AText[Q] = '+')) then
          Inc(Q);
        while (Q < ATo) and (LangIsIdent(AText[Q]) or (AText[Q] = '.')) do
          Inc(Q);
        Emit(P, Q, Cur, 'n', #0, stkInteger);
        P := Q;
        Inc(Words);
      end else if LangIsIdent(C) then begin
        Q := P;
        while (Q < ATo) and (LangIsIdent(AText[Q]) or (AText[Q] = '.')) do
          Inc(Q);
        Word := Copy(AText, P, Q - P);
        if (C >= '0') and (C <= '9') then
          Emit(P, Q, Cur, 'n', #0, stkInteger)
        else begin
          Cls := TopazAsmWordClass(Word);
          if (Q < ATo) and (AText[Q] = ':') and (Words = 0) then begin
            Emit(P, Q, Cur, 'a', 'd', stkEOF);
            Inc(Q);
            Words := 0;
            Op := '';
            P := Q;
            continue;
          end else if (Words = 0) and (Cls = 'm') then begin
            Emit(P, Q, Cur, 'a', 'm', stkEOF);
            Op := LowerCase(Word);
          end else if (Brackets > 0) and (BrComma = 0) and not ((Cls = 'r') and (LowerCase(Word[1]) = 'o')) then begin
            Seg := P;
            for K := P to Q do
              if (K = Q) or (AText[K] = '.') then begin
                Emit(Seg, K, Cur, 'i', 'v', stkIdentifier);
                if K < Q then
                  Emit(K, K + 1, Cur, 'p', #0, stkDot);
                Seg := K + 1;
              end;
          end else if (Brackets > 0) and (Cls <> 'r') then
            Emit(P, Q, Cur, 'i', 'v', stkIdentifier)
          else if Cls = 'r' then
            Emit(P, Q, Cur, 'a', 'r', stkEOF)
          else if ((Op = 'cast') or (Op = 'new')) and (Commas = 1) then
            Emit(P, Q, Cur, 'a', 't', stkEOF)
          else
            Emit(P, Q, Cur, 'a', 'l', stkEOF);
        end;
        Inc(Words);
        P := Q;
      end else begin
        if C = '[' then begin
          Inc(Brackets);
          BrComma := 0;
          Emit(P, P + 1, Cur, 'a', 'p', stkEOF);
        end else if C = ']' then begin
          if Brackets > 0 then
            Dec(Brackets);
          Emit(P, P + 1, Cur, 'a', 'p', stkEOF);
        end else if C = ',' then begin
          Inc(Commas);
          Inc(BrComma);
        end;
        Inc(P);
      end;
    end;
    Line := Cur;
  end;

begin
  Result := nil;
  SetLength(LangAsmFirst, 0);
  SetLength(LangAsmLast, 0);
  SetLength(LangAsmHead, 0);
  I := 0;
  while I <= High(AToks) do
    if (AToks[I].Raw = stkAsm) or ((AToks[I].Text = '@') and (I < High(AToks)) and
      (AToks[I + 1].Low = 'assembly')) then
      break
    else
      Inc(I);
  if I > High(AToks) then
    exit(AToks);
  SetLength(Starts, 1);
  Starts[0] := 1;
  for N := 1 to Length(AText) do
    if AText[N] = #10 then begin
      SetLength(Starts, Length(Starts) + 1);
      Starts[High(Starts)] := N + 1;
    end;
  Count := 0;
  Pending := False;
  PendingLine := 0;
  HeadLine := -1;
  Depth := 0;
  I := 0;
  while I <= High(AToks) do begin
    Put(AToks[I]);
    Body := 0;
    if (AToks[I].Raw = stkAsm) and (AToks[I].AsmKind = #0) then begin
      HeadLine := -1;
      Body := Offset(AToks[I]) + Length(AToks[I].Text);
    end else if (AToks[I].Text = '@') and (I < High(AToks)) and (AToks[I + 1].Low = 'assembly') then begin
      Pending := True;
      PendingLine := AToks[I].Line;
      Depth := 0;
    end else if Pending then begin
      if AToks[I].Text = '(' then
        Inc(Depth)
      else if AToks[I].Text = ')' then
        Dec(Depth)
      else if (AToks[I].Text = ';') and (Depth <= 0) then begin
        Pending := False;
        HeadLine := PendingLine;
        Body := Offset(AToks[I]) + 1;
      end;
    end;
    if (Body > 0) and (Body <= Length(AText) + 1) then begin
      Stop := LangAsmEnd(AText, Body);
      Line := AToks[I].Line;
      N := AToks[I].EndLine;
      while (I < High(AToks)) and (Offset(AToks[I + 1]) < Stop) do
        Inc(I);
      Scan(Body, Stop, N);
      SetLength(LangAsmFirst, Length(LangAsmFirst) + 1);
      SetLength(LangAsmLast, Length(LangAsmLast) + 1);
      SetLength(LangAsmHead, Length(LangAsmHead) + 1);
      LangAsmFirst[High(LangAsmFirst)] := N;
      LangAsmLast[High(LangAsmLast)] := Line;
      LangAsmHead[High(LangAsmHead)] := HeadLine;
    end;
    Inc(I);
  end;
  SetLength(Result, Count);
end;

function LangItem(const AKind, ALabel, ADetail, ADoc, AInsert: UnicodeString): UnicodeString; forward;

function LangAsmRegion(ALine: Integer): SizeInt;
var
  I: SizeInt;
begin
  Result := -1;
  for I := 0 to High(LangAsmFirst) do
    if (ALine > LangAsmFirst[I]) and (ALine < LangAsmLast[I]) then
      exit(I);
end;

function LangAsmTokenAt(const AToks: TLToks; ALine, ACol: Integer): SizeInt;
var
  I: SizeInt;
begin
  Result := -1;
  for I := 0 to High(AToks) do
    if (AToks[I].AsmKind <> #0) and (AToks[I].Line = ALine) and (AToks[I].Col <= ACol) and
      (AToks[I].EndCol >= ACol) then
      exit(I);
end;

function LangAsmLabel(const AToks: TLToks; const AName: UnicodeString; ARegion: SizeInt): SizeInt;
var
  I: SizeInt;
begin
  Result := -1;
  if ARegion < 0 then
    exit;
  for I := 0 to High(AToks) do
    if (AToks[I].AsmKind = 'd') and (AToks[I].Low = AName) and (AToks[I].Line > LangAsmFirst[ARegion]) and
      (AToks[I].Line < LangAsmLast[ARegion]) then
      exit(I);
end;

type

  { TLAsmParam }

  TLAsmParam = record
    Name, TypeName, Reg: UnicodeString;
    Line, Col: Integer;
  end;
  TLAsmParams = array of TLAsmParam;

function LangAsmRegFile(const AReg: UnicodeString; out ANumber: Integer): Char;
var
  Word: UnicodeString;
begin
  Result := #0;
  ANumber := -1;
  Word := LowerCase(AReg);
  if (Length(Word) < 2) or (Length(Word) > 3) then
    exit;
  ANumber := StrToIntDef(string(Copy(Word, 2, 2)), -1);
  if ANumber < 0 then
    exit;
  case Word[1] of
    'w', 'x': Result := 'i';
    's', 'd': Result := 'f';
    'o': Result := 'o';
  end;
end;

function LangAsmSameRegister(const AFirst, ASecond: UnicodeString): Boolean;
var
  A, B: Integer;
begin
  Result := (LangAsmRegFile(AFirst, A) <> #0) and (LangAsmRegFile(AFirst, A) = LangAsmRegFile(ASecond, B)) and
    (A = B);
end;

function LangAsmParams(const AToks: TLToks; ARegion: SizeInt; out AResultReg, AResultType: UnicodeString): TLAsmParams;
var
  I, J, Depth, TypeDepth, K: SizeInt;
  Names: array of SizeInt;
  TypeText: UnicodeString;
  InType: Boolean;
  Ints, Floats, Objects: Integer;

  procedure Flush;
  var
    N: SizeInt;
    Entry: TLAsmParam;
  begin
    for N := 0 to High(Names) do begin
      Entry.Name := AToks[Names[N]].Text;
      Entry.TypeName := TypeText;
      Entry.Reg := TopazAsmParamRegister(TypeText, Ints, Floats, Objects);
      Entry.Line := AToks[Names[N]].Line;
      Entry.Col := AToks[Names[N]].Col;
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := Entry;
    end;
    SetLength(Names, 0);
    InType := False;
    TypeText := '';
  end;

begin
  Result := nil;
  AResultReg := '';
  AResultType := '';
  if (ARegion < 0) or (LangAsmHead[ARegion] < 0) then
    exit;
  Ints := 0;
  Floats := 0;
  Objects := 0;
  Names := nil;
  InType := False;
  TypeText := '';
  I := 0;
  while (I <= High(AToks)) and (AToks[I].Line < LangAsmHead[ARegion]) do
    Inc(I);
  while (I <= High(AToks)) and (AToks[I].Line <= LangAsmFirst[ARegion]) and not ((AToks[I].Low = 'function') or
    (AToks[I].Low = 'generator') or (AToks[I].Low = 'method')) do
    Inc(I);
  if (I + 2 > High(AToks)) or (AToks[I].Line > LangAsmFirst[ARegion]) or (AToks[I + 2].Text <> '(') then
    exit;
  J := I + 3;
  Depth := 1;
  TypeDepth := 1;
  while (J <= High(AToks)) and (AToks[J].Line <= LangAsmFirst[ARegion]) do begin
    if AToks[J].Kind in ['c', 'd'] then begin
      Inc(J);
      continue;
    end;
    if AToks[J].Text = '(' then
      Inc(Depth)
    else if AToks[J].Text = ')' then begin
      Dec(Depth);
      if Depth = 0 then begin
        if InType then
          Flush;
        break;
      end;
    end else if (AToks[J].Text = ':') and not InType then begin
      InType := True;
      TypeText := '';
      TypeDepth := Depth;
    end else if (AToks[J].Text = ',') and InType and (Depth = TypeDepth) then
      Flush
    else if InType then begin
      if TypeText = '' then
        TypeText := AToks[J].Text;
    end else if (AToks[J].Kind = 'i') and (AToks[J].Low <> 'const') and (AToks[J].Low <> 'var') and
      (AToks[J].Low <> 'out') then begin
      K := Length(Names);
      SetLength(Names, K + 1);
      Names[K] := J;
    end;
    Inc(J);
  end;
  Inc(J);
  if (J + 1 <= High(AToks)) and (AToks[J].Text = ':') then begin
    AResultType := AToks[J + 1].Text;
    Ints := 0;
    Floats := 0;
    Objects := 0;
    AResultReg := TopazAsmParamRegister(AResultType, Ints, Floats, Objects);
  end;
end;

function LangAsmParamOf(const AParams: TLAsmParams; const AReg: UnicodeString): SizeInt;
var
  I: SizeInt;
begin
  Result := -1;
  for I := 0 to High(AParams) do
    if LangAsmSameRegister(AParams[I].Reg, AReg) then
      exit(I);
end;

function LangAsmFunctionRegion(AFuncLine: Integer): SizeInt;
var
  I: SizeInt;
begin
  Result := -1;
  for I := 0 to High(LangAsmFirst) do
    if (LangAsmHead[I] >= 0) and (AFuncLine >= LangAsmHead[I]) and (AFuncLine <= LangAsmFirst[I]) then
      exit(I);
end;

function LangAsmParamUsed(const AToks: TLToks; AFuncLine: Integer; const AName: UnicodeString): Boolean;
var
  Region: SizeInt;
  Params: TLAsmParams;
  Index: SizeInt;
  ResultReg, ResultType: UnicodeString;
  I: SizeInt;
begin
  Result := False;
  Region := LangAsmFunctionRegion(AFuncLine);
  if Region < 0 then
    exit;
  Params := LangAsmParams(AToks, Region, ResultReg, ResultType);
  Index := -1;
  for I := 0 to High(Params) do
    if LowerCase(Params[I].Name) = LowerCase(AName) then
      Index := I;
  if Index < 0 then
    exit;
  for I := 0 to High(AToks) do
    if (AToks[I].AsmKind = 'r') and (AToks[I].Line > LangAsmFirst[Region]) and (AToks[I].Line < LangAsmLast[Region]) and
      LangAsmSameRegister(Params[Index].Reg, AToks[I].Text) then
      exit(True);
end;

function LangAsmWrites(const AOp: UnicodeString): Boolean;
begin
  case AOp of
    'cmp', 'cmn', 'tst', 'fcmp', 'cbz', 'cbnz', 'push', 'str', 'yield', 'b', 'ret', 'dmb', 'cpy', 'set': Result := False;
  else
    Result := Copy(AOp, 1, 2) <> 'b.';
  end;
end;

function LangAsmWrittenBefore(const AToks: TLToks; ARegion: SizeInt; const AReg: UnicodeString; AUntil: SizeInt): Boolean;
var
  I: SizeInt;
  Op: UnicodeString;
  Pending: Boolean;
begin
  Result := False;
  Pending := False;
  Op := '';
  for I := 0 to AUntil - 1 do begin
    if (AToks[I].Line <= LangAsmFirst[ARegion]) or (AToks[I].Line >= LangAsmLast[ARegion]) then
      continue;
    if AToks[I].AsmKind = 'm' then begin
      if Pending then
        exit(True);
      Op := AToks[I].Low;
    end else if (AToks[I].AsmKind = 'r') and (I > 0) and (AToks[I - 1].AsmKind = 'm') and LangAsmWrites(Op) and
      LangAsmSameRegister(AToks[I].Text, AReg) then
      Pending := True;
  end;
end;

procedure LangAsmHints(const AToks: TLToks; AFrom, AUpto: Integer; AFound: TStringList);
var
  R, I, K: SizeInt;
  Params: TLAsmParams;
  Live: array of Boolean;
  Dead: array of SizeInt;
  ResultReg, ResultType, Op: UnicodeString;
  Dest: Boolean;
begin
  for R := 0 to High(LangAsmFirst) do begin
    if (LangAsmHead[R] < 0) or (LangAsmLast[R] < AFrom) or (LangAsmFirst[R] > AUpto) then
      continue;
    Params := LangAsmParams(AToks, R, ResultReg, ResultType);
    if Length(Params) = 0 then
      continue;
    Live := nil;
    SetLength(Live, Length(Params));
    for K := 0 to High(Live) do
      Live[K] := True;
    Dead := nil;
    Op := '';
    for I := 0 to High(AToks) do begin
      if (AToks[I].Line <= LangAsmFirst[R]) or (AToks[I].Line >= LangAsmLast[R]) then
        continue;
      if AToks[I].AsmKind = 'm' then begin
        for K := 0 to High(Dead) do
          Live[Dead[K]] := False;
        Dead := nil;
        Op := AToks[I].Low;
      end else if AToks[I].AsmKind = 'r' then begin
        K := LangAsmParamOf(Params, AToks[I].Text);
        if K < 0 then
          continue;
        Dest := (I > 0) and (AToks[I - 1].AsmKind = 'm') and LangAsmWrites(Op);
        if Dest then begin
          SetLength(Dead, Length(Dead) + 1);
          Dead[High(Dead)] := K;
        end else if Live[K] and (AToks[I].Line >= AFrom) and (AToks[I].Line <= AUpto) then
          AFound.Add(Format('%.7d:%.5d:', [AToks[I].Line, AToks[I].Col]) +
            string(UTF8Encode(System.WideChar(AToks[I].Col + 1) + Copy(Params[K].Name, 1, 24))));
      end;
    end;
  end;
end;

function LangText(const AKey: UnicodeString): UnicodeString; forward;
function LangTextArgs(const AKey: UnicodeString; const AArgs: array of UnicodeString): UnicodeString; forward;

function LangAsmDescribe(const AWord: UnicodeString): UnicodeString;
var
  Name, Key, Translated: UnicodeString;
begin
  Name := LowerCase(AWord);
  Result := UnicodeString(TopazAsmDescribe(AWord));
  if Result = '' then
    exit;
  if Copy(Name, 1, 2) = 'b.' then
    Key := 'editor.asm.branch'
  else if (Name = 'wzr') or (Name = 'xzr') then
    Key := 'editor.asm.zero'
  else if TopazAsmWordClass(Name) = 'r' then
    Key := 'editor.asm.reg_' + Copy(Name, 1, 1)
  else
    Key := 'editor.asm.' + Name;
  Translated := LangText(Key);
  if Translated = Key then
    exit;
  if Copy(Name, 1, 2) = 'b.' then
    Translated := UnicodeStringReplace(Translated, '{0}', Copy(Name, 3, 2), [rfReplaceAll]);
  Result := Translated;
end;

procedure LangAsmAdd(AOut: TStringList; const AKind, ALabel, ADetail, ADoc, APrefix: UnicodeString);
begin
  if (APrefix = '') or (LowerCase(Copy(ALabel, 1, Length(APrefix))) = LowerCase(APrefix)) then
    AOut.Add(UTF8Encode(LangItem(AKind, ALabel, ADetail, ADoc, ALabel)));
end;

procedure LangAsmRegisters(AOut: TStringList; const ALetters: UnicodeString; const APrefix: UnicodeString;
  const AParams: TLAsmParams);
var
  Owner: SizeInt;
  I, L: SizeInt;
  Letter: UnicodeString;
  Last: Integer;
begin
  for L := 1 to Length(ALetters) do begin
    Letter := Copy(ALetters, L, 1);
    Last := 30;
    if (Letter = 's') or (Letter = 'd') or (Letter = 'v') then
      Last := 31;
    for I := 0 to Last do
      if Letter = 'v' then begin
        LangAsmAdd(AOut, 'const', 'v' + UnicodeString(IntToStr(I)) + '.4s', LangAsmDescribe('v0.4s'), '', APrefix);
        LangAsmAdd(AOut, 'const', 'v' + UnicodeString(IntToStr(I)) + '.4i', LangAsmDescribe('v0.4s'), '', APrefix);
        LangAsmAdd(AOut, 'const', 'v' + UnicodeString(IntToStr(I)) + '.2d', LangAsmDescribe('v0.4s'), '', APrefix);
        LangAsmAdd(AOut, 'const', 'v' + UnicodeString(IntToStr(I)) + '.2l', LangAsmDescribe('v0.4s'), '', APrefix);
      end else
begin
        Owner := LangAsmParamOf(AParams, Letter + UnicodeString(IntToStr(I)));
        if Owner >= 0 then
          LangAsmAdd(AOut, 'param', Letter + UnicodeString(IntToStr(I)), LangTextArgs('editor.asm.paramDetail', [AParams[Owner].Name,
            AParams[Owner].TypeName]), LangAsmDescribe(Letter + '0'), APrefix)
        else
          LangAsmAdd(AOut, 'const', Letter + UnicodeString(IntToStr(I)), LangAsmDescribe(Letter + '0'), '', APrefix);
      end;
  end;
  if (Pos('w', ALetters) > 0) or (Pos('x', ALetters) > 0) then begin
    LangAsmAdd(AOut, 'const', 'wzr', LangAsmDescribe('wzr'), '', APrefix);
    LangAsmAdd(AOut, 'const', 'xzr', LangAsmDescribe('xzr'), '', APrefix);
  end;
end;

function LangLex(const AText: UnicodeString): TLToks;
var
  Fresh: TLToks;
  Clean: UnicodeString;
  Regions: TLRegions;
  Defines: TLDefines;
  Refs: TLRefs;
begin
  if (LangCacheRaw <> '') and (Length(AText) = Length(LangCacheRaw)) and (AText = LangCacheRaw) then
    exit(LangCacheToks);
  Regions := nil;
  Defines := nil;
  Refs := nil;
  Clean := LangPreprocess(AText, Regions, Defines, Refs);
  Fresh := nil;
  if not LangLexIncremental(Clean, Fresh) then begin
    LangFell := False;
    Fresh := LangLexChunk(Clean, 0);
  end;
  Fresh := LangAsmRetokenize(Clean, Fresh);
  LangDropDerived;
  LangCacheRaw := AText;
  LangCacheRegions := Regions;
  LangCacheDefines := Defines;
  LangCacheRefs := Refs;
  LangCacheText := Clean;
  LangCacheToks := Fresh;
  Result := Fresh;
end;

function LangKeywordList: UnicodeString;
var
  I: SizeInt;
begin
  Result := 'enum yield';
  for I := Low(TOPAZSOURCELEXER_KEYWORDS) to High(TOPAZSOURCELEXER_KEYWORDS) do
    Result := Result + ' ' + LowerCase(TOPAZSOURCELEXER_KEYWORDS[I]);
end;

function LangClean(const AText: UnicodeString): UnicodeString;
begin
  Result := UnicodeStringReplace(UnicodeStringReplace(UnicodeStringReplace(AText, '|', ' ', [rfReplaceAll]),
    #10, #9, [rfReplaceAll]), #13, '', [rfReplaceAll]);
end;

function LangCleanDoc(const AText: UnicodeString): UnicodeString;
begin
  Result := LangClean(UnicodeStringReplace(AText, '|', #$00A6, [rfReplaceAll]));
end;

function LangDocText(const ARaw: UnicodeString): UnicodeString;
begin
  Result := ARaw;
  if Copy(Result, 1, 3) = '{**' then
    Delete(Result, 1, 3)
  else if Copy(Result, 1, 1) = '{' then
    Delete(Result, 1, 1);
  if (Result <> '') and (Result[Length(Result)] = '}') then
    Delete(Result, Length(Result), 1);
  if (Result <> '') and (Result[Length(Result)] = '*') then
    Delete(Result, Length(Result), 1);
  Result := Trim(Result);
end;

function LangSpan(const AToks: TLToks; AFrom, ATo: SizeInt): UnicodeString;
var
  I: SizeInt;
begin
  Result := '';
  if ATo > High(AToks) then
    ATo := High(AToks);
  for I := AFrom to ATo do begin
    if (AToks[I].Kind in ['c', 'd']) or (AToks[I].Text = '') then
      continue;
    if (Result <> '') and not (AToks[I].Text[1] in [',', ';', ')', ']', '.', ':']) and
       not (Result[Length(Result)] in ['(', '[', '.']) and not ((AToks[I].Text = '(') and
       (AToks[I - 1].Kind = 'i')) then
      Result := Result + ' ';
    Result := Result + AToks[I].Text;
  end;
end;

function LangUseStart(const AToks: TLToks; I: SizeInt): SizeInt;
begin
  Result := I + 1;
  if (Result + 1 < Length(AToks)) and ((AToks[Result].Low = 'module') or (AToks[Result].Low = 'package')) and
    (AToks[Result + 1].Kind = 'i') then
    Inc(Result);
end;

function LangIsDependency(const AToks: TLToks; I: SizeInt): Boolean;
var
  J: SizeInt;
begin
  J := I + 1;
  while (J < Length(AToks)) and (AToks[J].Kind = 'i') do begin
    Inc(J);
    if (J < Length(AToks)) and (AToks[J].Text = ',') then
      Inc(J)
    else
      break;
  end;
  Result := (J > I + 1) and (J < Length(AToks)) and (AToks[J].Text = ':');
end;

type

  { TLangList }

  TLangList = class(TStringList)
  protected
    function DoCompareText(const s1, s2: String): PtrInt; override;
  end;

{ TLangList }

function TLangList.DoCompareText(const s1, s2: String): PtrInt;
begin
  Result := CompareStr(s1, s2);
end;

function LangText(const AKey: UnicodeString): UnicodeString;
begin
  if IsTopazApplicationInitialized then
    Result := TopazApplication^.Translate(AKey, '')
  else if not TopazEditorText(AKey, TopazDefaultUILanguage, Result) then
    Result := AKey;
end;

function LangTextArgs(const AKey: UnicodeString; const AArgs: array of UnicodeString): UnicodeString;
var
  I: Integer;
begin
  Result := LangText(AKey);
  for I := 0 to High(AArgs) do
    Result := UnicodeStringReplace(Result, UnicodeString('{' + IntToStr(I) + '}'), AArgs[I], [rfReplaceAll]);
end;

procedure LangInferTypes(AVM: TTopazXVirtualMachine; const AToks: TLToks; ASyms: TList;
  ALine: Integer); forward;

function LangSymbolsBuild(const AToks: TLToks): TList;
const
  TypeWords = ' component feature enum record class union event attribute task ';
var
  Syms: TList;
  Scope: TList;
  I, J, K, Depth, Order, FirstDep: SizeInt;
  Doc: UnicodeString;
  LastLine: Integer;
  Sym: TLSym;
  Kw: UnicodeString;
  TypeCol, EntryCol: Integer;

  function StartsType(AAt: SizeInt): Boolean;
  var
    P: SizeInt;
  begin
    P := AAt - 1;
    while (P >= 0) and (AToks[P].Kind in ['c', 'd']) do
      Dec(P);
    Result := (P >= 0) and (AToks[P].Kind = 'i') and (AToks[P].Low = 'type');
    if Result or (TypeCol < 0) or (AToks[AAt].Col <> EntryCol) then
      exit;
    Result := (P >= 0) and (AToks[P].Line < AToks[AAt].Line);
  end;

  function Cont: TLSym;
  begin
    if Scope.Count > 0 then
      Result := TLSym(Scope[Scope.Count - 1])
    else
      Result := nil;
  end;

  function InnerType: TLSym;
  var
    N: SizeInt;
  begin
    Result := nil;
    for N := Scope.Count - 1 downto 0 do
      if TLSym(Scope[N]).IsType then
        exit(TLSym(Scope[N]));
  end;

  function NewSym(const AKind: UnicodeString; ATok: SizeInt): TLSym;
  var
    First: SizeInt;
  begin
    Result := TLSym.Create;
    First := ATok;
    while (First > 0) and (AToks[First - 1].Line = AToks[ATok].Line) and
      not (AToks[First - 1].Kind in ['c', 'd']) do
      Dec(First);
    Result.Indent := AToks[First].Col;
    Result.Kind := AKind;
    Result.Name := AToks[ATok].Text;
    Result.Line := AToks[ATok].Line;
    Result.Col := AToks[ATok].Col;
    Result.EndLine := 1000000;
    Result.Doc := Doc;
    Result.Order := Order;
    Inc(Order);
    if Cont <> nil then
      Result.Parent := Cont.Name;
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
      end else if ((AToks[P].Low = 'const') or (AToks[P].Low = 'var') or (AToks[P].Low = 'out') or
        (AToks[P].Low = 'ref')) and (P + 1 < Length(AToks)) and (AToks[P + 1].Kind = 'i') then
        Inc(P)
      else if (AToks[P].Kind = 'i') and (Level >= 1) and not (AToks[P].Low = 'of') then begin
        SetLength(Names, Length(Names) + 1);
        Names[High(Names)] := P;
        Inc(P);
      end else if (AToks[P].Text = ':') and (Level >= 1) then begin
        TypeStart := P + 1;
        Inc(P);
        Seen := False;
        while (P < Length(AToks)) do begin
          if AToks[P].Kind in ['c', 'd'] then begin
            Inc(P);
            continue;
            end;
          if (AToks[P].Text = '(') then
            Inc(Level)
          else if (AToks[P].Text = ')') then begin
            if Level = 1 then
              break;
            Dec(Level);
          end else if ((AToks[P].Text = ',') or (AToks[P].Text = ';') or (AToks[P].Text = ':=')) and
            (Level = 1) then
            break;
          Seen := True;
          Inc(P);
        end;
        TypeText := '';
        if Seen then
          TypeText := LangSpan(AToks, TypeStart, P - 1);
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
    TypeText, ExprText: UnicodeString;
    S: TLSym;
    Level: SizeInt;
  begin
    P := AStart;
    Names := nil;
    while (P < Length(AToks)) and (AToks[P].Kind = 'i') do begin
      SetLength(Names, Length(Names) + 1);
      Names[High(Names)] := P;
      Inc(P);
      if (P < Length(AToks)) and (AToks[P].Text = ',') then
        Inc(P)
      else
        break;
    end;
    TypeText := '';
    ExprText := '';
    if (P < Length(AToks)) and (AToks[P].Text = ':=') and (P + 1 < Length(AToks)) and
      (AToks[P + 1].Kind = 'i') then begin
      K := P + 1;
      ExprText := AToks[K].Text;
      Inc(K);
      while (K + 1 < Length(AToks)) and (AToks[K].Text = '.') and (AToks[K + 1].Kind = 'i') do begin
        ExprText := ExprText + '.' + AToks[K + 1].Text;
        Inc(K, 2);
      end;
      if (K >= Length(AToks)) or not ((AToks[K].Text = '(') or (AToks[K].Text = ';')) then
        ExprText := '';
    end;
    if (P < Length(AToks)) and (AToks[P].Text = ':') then begin
      K := P + 1;
      Level := 0;
      Inc(P);
      while P < Length(AToks) do begin
        if AToks[P].Kind in ['c', 'd'] then begin
          Inc(P);
          continue;
          end;
        if (AToks[P].Text = '(') or (AToks[P].Text = '[') or (AToks[P].Text = '#[') then
          Inc(Level)
        else if (AToks[P].Text = ')') or (AToks[P].Text = ']') then
          Dec(Level);
        if (Level <= 0) and ((AToks[P].Text = ';') or (AToks[P].Text = ':=')) then
          break;
        Inc(P);
      end;
      TypeText := LangSpan(AToks, K, P - 1);
    end;
    for N := 0 to High(Names) do begin
      S := NewSym(AKind, Names[N]);
      S.TypeName := TypeText;
      S.Expr := ExprText;
      S.Sig := AKind + ' ' + AToks[Names[N]].Text;
      if TypeText <> '' then
        S.Sig := S.Sig + ': ' + TypeText;
    end;
    Level := 0;
    while P < Length(AToks) do begin
      if (AToks[P].Text = '(') or (AToks[P].Text = '[') or (AToks[P].Text = '#[') then
        Inc(Level)
      else if (AToks[P].Text = ')') or (AToks[P].Text = ']') then
        Dec(Level)
      else if (AToks[P].Text = ';') and (Level <= 0) then begin
        Inc(P);
        break;
      end;
      if (AToks[P].Low = 'begin') and (Level <= 0) then
        break;
      Inc(P);
    end;
    Result := P;
  end;

  function RecordPartEnd(AStart: SizeInt): SizeInt;
  var
    Level: SizeInt;
  begin
    Result := AStart;
    Level := 0;
    while Result < Length(AToks) do begin
      if not (AToks[Result].Kind in ['c', 'd']) then begin
        if (AToks[Result].Text = '(') or (AToks[Result].Text = '[') or (AToks[Result].Text = '#[') then
          Inc(Level)
        else if (AToks[Result].Text = ')') or (AToks[Result].Text = ']') then begin
          if Level = 0 then
            exit;
          Dec(Level);
        end else if (Level = 0) and ((AToks[Result].Text = ';') or (AToks[Result].Text = ',')) then
          exit;
      end;
      Inc(Result);
    end;
  end;

  function RecordBlockEnd(AStart: SizeInt): SizeInt;
  var
    Level, N: SizeInt;
    Word: UnicodeString;
  begin
    Result := AStart;
    Level := 0;
    while Result < Length(AToks) do begin
      Word := AToks[Result].Low;
      if (AToks[Result].Kind = 'i') and ((Word = 'begin') or (Word = 'case') or (Word = 'try')) then
        Inc(Level)
      else if (AToks[Result].Kind = 'i') and (Word = 'end') then begin
        Dec(Level);
        if Level <= 0 then
          exit(Result + 1);
      end else if (AToks[Result].Kind = 'i') and ((Word = 'var') or (Word = 'const')) and
        (Result + 1 < Length(AToks)) and (AToks[Result + 1].Kind = 'i') then begin
        N := Syms.Count;
        Result := ParseVar(Result + 1, UnicodeString(Word));
        for N := N to Syms.Count - 1 do
          TLSym(Syms[N]).Parent := '';
        continue;
      end;
      Inc(Result);
    end;
  end;

  function ParseRecord(AOpen: SizeInt): SizeInt;
  var
    P, Last, N: SizeInt;
    Names: array of SizeInt;
    TypeText: UnicodeString;
    Field: TLSym;
  begin
    P := AOpen + 1;
    Doc := '';
    while P < Length(AToks) do begin
      if AToks[P].Kind in ['c', 'd'] then begin
        if AToks[P].Kind = 'd' then
          Doc := LangDocText(AToks[P].Text);
        Inc(P);
        continue;
      end;
      if AToks[P].Text = ')' then
        break;
      if (AToks[P].Text = ',') or (AToks[P].Text = ';') then begin
        Inc(P);
        continue;
      end;
      if ((AToks[P].Low = 'constructor') or (AToks[P].Low = 'destructor')) and
        (P + 2 < Length(AToks)) and (AToks[P + 1].Text = ':') then begin
        Inc(P, 2);
        if AToks[P].Low = 'begin' then
          P := RecordBlockEnd(P)
        else
          P := RecordPartEnd(P);
        Doc := '';
        continue;
      end;
      Names := nil;
      if AToks[P].Text = '(' then begin
        Inc(P);
        while (P < Length(AToks)) and (AToks[P].Text <> ')') do begin
          if AToks[P].Kind = 'i' then begin
            SetLength(Names, Length(Names) + 1);
            Names[High(Names)] := P;
          end;
          Inc(P);
        end;
        Inc(P);
      end else if AToks[P].Kind = 'i' then begin
        SetLength(Names, 1);
        Names[0] := P;
        Inc(P);
      end;
      if (Names = nil) or (P + 1 >= Length(AToks)) or (AToks[P].Text <> ':') then begin
        P := RecordPartEnd(P);
        Doc := '';
        continue;
      end;
      Inc(P);
      Last := P;
      if ((AToks[P].Low = 'record') or (AToks[P].Low = 'union')) and (P + 1 < Length(AToks)) and
        (AToks[P + 1].Text = '(') then
        TypeText := AToks[P].Text
      else begin
        Last := RecordPartEnd(P);
        TypeText := LangSpan(AToks, P, Last - 1);
      end;
      for N := 0 to High(Names) do begin
        Field := NewSym('var', Names[N]);
        Field.TypeName := TypeText;
        Field.Sig := 'var ' + Field.Name + ': ' + TypeText;
      end;
      Doc := '';
      if Last = P then begin
        Field := TLSym.Create;
        Field.Name := AToks[Names[0]].Text;
        Field.Indent := AToks[Names[0]].Col;
        Scope.Add(Field);
        try
          Last := ParseRecord(P + 1);
        finally
          Scope.Delete(Scope.Count - 1);
          Field.Free;
        end;
      end;
      P := Last;
    end;
    Result := P + 1;
  end;

begin
  Syms := TList.Create;
  Scope := TList.Create;
  Order := 0;
  Doc := '';
  LastLine := -1;
  TypeCol := -1;
  EntryCol := -1;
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
      if (AToks[I].Kind = 'i') and (Kw = 'type') and (I + 2 < Length(AToks)) and (AToks[I + 1].Low = 'of') then begin
        TypeCol := AToks[I].Col;
        J := I + 2;
        while (J < Length(AToks)) and (AToks[J].Kind in ['c', 'd']) do
          Inc(J);
        if J < Length(AToks) then
          EntryCol := AToks[J].Col;
        Doc := '';
        Inc(I, 2);
        continue;
      end;
      if (TypeCol >= 0) and (AToks[I].Kind = 'i') and (Kw = 'end') and (AToks[I].Col <= TypeCol) then
        TypeCol := -1;
      if (AToks[I].Kind = 'i') and ((Kw = 'function') or (Kw = 'method') or (Kw = 'constructor') or
         (Kw = 'destructor') or (Kw = 'generator')) and (I + 1 < Length(AToks)) and
         ((AToks[I + 1].Kind = 'i') or (AToks[I + 1].Text = '(')) then begin
        if AToks[I + 1].Kind = 'i' then
          J := I + 1
        else
          J := I;
        Sym := NewSym('function', J);
        if J = I then
          Sym.Name := 'New';
        if Kw = 'method' then
          Sym.Kind := 'method'
        else if Kw = 'constructor' then
          Sym.Kind := 'constructor'
        else if Kw = 'generator' then
          Sym.Kind := 'generator';
        if (Cont <> nil) and Cont.IsType and (Sym.Kind = 'function') then
          Sym.Kind := 'method';
        Sym.IsFunc := True;
        Sym.Col := AToks[I].Col;
        K := J + 1;
        if (K < Length(AToks)) and (AToks[K].Text = '(') then begin
          Scope.Add(Sym);
          ParseParams(K, Sym, K);
          Scope.Delete(Scope.Count - 1);
        end else
          K := J;
        Depth := K + 1;
        if (Depth < Length(AToks)) and (AToks[Depth].Text = ':') then begin
          J := Depth + 1;
          while (J < Length(AToks)) and (AToks[J].Text <> ';') and (AToks[J].Low <> 'begin') and
            (AToks[J].Line = AToks[Depth].Line) do
            Inc(J);
          Sym.TypeName := LangSpan(AToks, Depth + 1, J - 1);
          K := J - 1;
        end;
        Sym.Sig := LangSpan(AToks, I, K);
        Scope.Add(Sym);
        Doc := '';
        I := K + 1;
        continue;
      end;
      if (AToks[I].Kind = 'i') and (Kw = 'property') and (I + 1 < Length(AToks)) and
        (AToks[I + 1].Kind = 'i') then begin
        Sym := NewSym('property', I + 1);
        Sym.Col := AToks[I].Col;
        J := I + 2;
        if (J < Length(AToks)) and (AToks[J].Text = ':') then begin
          K := J + 1;
          while (K < Length(AToks)) and (AToks[K].Low <> 'get') and (AToks[K].Low <> 'set') and
            (AToks[K].Text <> ';') do
            Inc(K);
          Sym.TypeName := LangSpan(AToks, J + 1, K - 1);
        end else
          K := J;
        Sym.Sig := 'property ' + Sym.Name;
        if Sym.TypeName <> '' then
          Sym.Sig := Sym.Sig + ': ' + Sym.TypeName;
        Doc := '';
        I := K;
        continue;
      end;
      if (AToks[I].Kind = 'i') and ((Kw = 'var') or (Kw = 'const')) and (I + 1 < Length(AToks)) and
        (AToks[I + 1].Kind = 'i') then begin
        J := ParseVar(I + 1, UnicodeString(Kw));
        while (J + 1 < Length(AToks)) and (AToks[J].Kind = 'i') and (AToks[J].Col > AToks[I].Col) and
              (AToks[J].Line > AToks[I].Line) and ((AToks[J + 1].Text = ':') or (AToks[J + 1].Text = ',') or
              ((AToks[J + 1].Text = ':=') and (AToks[I + 1].Line > AToks[I].Line))) do
          J := ParseVar(J, UnicodeString(Kw));
        Doc := '';
        I := J;
        continue;
      end;
      if (AToks[I].Kind = 'i') and (Kw = 'use') and LangIsDependency(AToks, I) then begin
        FirstDep := Syms.Count;
        J := ParseVar(I + 1, 'var');
        for Depth := FirstDep to Syms.Count - 1 do begin
          Sym := TLSym(Syms[Depth]);
          Sym.Sig := 'use ' + Sym.Name + ': ' + Sym.TypeName;
          if Sym.Doc <> '' then
            Sym.Doc := Sym.Doc + #10#10;
          if Sym.Parent <> '' then
            Sym.Doc := Sym.Doc + LangTextArgs('editor.doc.dependency',
              [Sym.Parent, Sym.Name + ': ' + Sym.TypeName]);
        end;
        Doc := '';
        I := J;
        continue;
      end;
      if (AToks[I].Kind = 'i') and (Kw = 'use') then begin
        J := LangUseStart(AToks, I);
        while (J < Length(AToks)) and (AToks[J].Text <> ';') do begin
          if (AToks[J].Kind = 'i') and ((J = LangUseStart(AToks, I)) or (AToks[J - 1].Text = ',')) then begin
            K := J;
            while (K + 2 < Length(AToks)) and (AToks[K + 1].Text = '.') and (AToks[K + 2].Kind = 'i') do
              Inc(K, 2);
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
        while (K < Length(AToks)) and (AToks[K].Text <> ';') do
          Inc(K);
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
      if (AToks[I].Kind = 'i') and (I + 2 < Length(AToks)) and (AToks[I + 1].Text = '=') and
         (Pos(' ' + AToks[I + 2].Low + ' ', TypeWords) = 0) and StartsType(I) then begin
        K := I + 2;
        Depth := 0;
        while K < Length(AToks) do begin
          if (AToks[K].Text = '(') or (AToks[K].Text = '[') or (AToks[K].Text = '#[') then
            Inc(Depth)
          else if (AToks[K].Text = ')') or (AToks[K].Text = ']') then
            Dec(Depth)
          else if (AToks[K].Text = ';') and (Depth <= 0) then
            break;
          Inc(K);
        end;
        Sym := NewSym('type', I);
        Sym.TypeName := LangSpan(AToks, I + 2, K - 1);
        Sym.Sig := 'type ' + Sym.Name + ' = ' + Sym.TypeName;
        Doc := '';
        I := K + 1;
        continue;
      end;
      if (AToks[I].Kind = 'i') and (I + 2 < Length(AToks)) and (AToks[I + 1].Text = '=') and
         (AToks[I + 2].Kind = 'i') and (Pos(' ' + AToks[I + 2].Low + ' ', TypeWords) > 0) then begin
        Sym := NewSym('type', I);
        Sym.IsType := True;
        Sym.TypeName := AToks[I + 2].Low;
        J := I + 3;
        if ((Sym.TypeName = 'record') or (Sym.TypeName = 'union')) and (J < Length(AToks)) and
          (AToks[J].Text = '(') then begin
          Sym.Sig := LangSpan(AToks, I, I + 2);
          Scope.Add(Sym);
          try
            I := ParseRecord(J);
          finally
            Scope.Delete(Scope.Count - 1);
          end;
          if I <= Length(AToks) then
            Sym.EndLine := AToks[I - 1].Line;
          Doc := '';
          continue;
        end;
        if (J < Length(AToks)) and (AToks[J].Text = '(') then begin
          K := J + 1;
          while (K < Length(AToks)) and (AToks[K].Text <> ')') do
            Inc(K);
          Sym.Bases := LangSpan(AToks, J + 1, K - 1);
          J := K + 1;
        end;
        Sym.Sig := LangSpan(AToks, I, J - 1);
        if Sym.TypeName = 'enum' then begin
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
      if Kw <> 'public' then
        if (Kw <> 'private') then
          if Kw <> 'protected' then
            if Kw <> 'published' then
              if AToks[I].Kind <> 'c' then
                if (Kw <> 'type') and (Kw <> 'of') then
                  Doc := '';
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
    if LangSymsList = nil then
      LangSymsList := LangSymbolsBuild(AToks);
    exit(LangSymsList);
  end;
  Result := LangSymbolsBuild(AToks);
end;

procedure LangFreeSyms(ASyms: TList);
var
  I: SizeInt;
begin
  if ASyms = LangSymsList then
    exit;
  if ASyms = LangIdxFor then
    LangIdxFor := nil;
  for I := 0 to ASyms.Count - 1 do
    TLSym(ASyms[I]).Free;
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
    if (AToks[I].Kind = 'i') and (AToks[I].Line = ALine) and (AToks[I].Col <= ACol) and
      (AToks[I].EndCol >= ACol - 0) and (AToks[I].EndCol >= ACol) then
      exit(I);
end;

function LangLine(const AText: UnicodeString; ALine: Integer): UnicodeString;
var
  Lines: TStringList;
begin
  Lines := TStringList.Create;
  try
    Lines.Text := UTF8Encode(StringReplace(AText, #13, '', [rfReplaceAll]));
    if (ALine >= 0) and (ALine < Lines.Count) then
      Result := TopazUTF8Decode(Lines[ALine])
    else
      Result := '';
  finally
    Lines.Free;
  end;
end;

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
    if ALine[P] in [')', ']'] then begin
      Depth := 0;
      while P > 0 do begin
        if ALine[P] in [')', ']'] then
          Inc(Depth)
        else if ALine[P] in ['(', '['] then begin
          Dec(Depth);
          if Depth = 0 then
            break;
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
    if Word = '' then
      break;
    SetLength(Parts, Length(Parts) + 1);
    Parts[High(Parts)] := Word;
    if (P > 0) and (ALine[P] = '.') then
      Dec(P)
    else
      break;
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
    if TLSym(ASyms[I]).IsType and (LowerCase(TLSym(ASyms[I]).Name) = LowerCase(AName)) then
      exit(TLSym(ASyms[I]));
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
      if (Result = nil) or (S.Line >= Result.Line) then
        Result := S;
  end;
end;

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
         LangIsLocalKind(S.Kind) then
        Result := S;
    end;
  if Result <> nil then
    exit;
  for I := 0 to ASyms.Count - 1 do begin
    S := TLSym(ASyms[I]);
    if (LowerCase(S.Name) = LowerCase(AName)) and (S.Parent = '') then
      Result := S;
  end;
  if Result = nil then
    for I := 0 to ASyms.Count - 1 do begin
      S := TLSym(ASyms[I]);
      if LowerCase(S.Name) = LowerCase(AName) then
        exit(S);
    end;
end;

procedure LangCollectMembers(ASyms: TList; const ATypeName: UnicodeString; AOut: TList; ADepth: Integer);
var
  I: SizeInt;
  T: TLSym;
  Bases: TStringArray;
  Base: String;
begin
  if ADepth > 6 then
    exit;
  for I := 0 to ASyms.Count - 1 do
    if (LowerCase(TLSym(ASyms[I]).Parent) = LowerCase(ATypeName)) and (TLSym(ASyms[I]).Kind <> 'param') and
       (TLSym(ASyms[I]).Kind <> 'var') or ((TLSym(ASyms[I]).Kind = 'var') and
       (LowerCase(TLSym(ASyms[I]).Parent) = LowerCase(ATypeName)) and
       (LangFindType(ASyms, ATypeName) <> nil)) then
      if LowerCase(TLSym(ASyms[I]).Parent) = LowerCase(ATypeName) then
        AOut.Add(ASyms[I]);
  T := LangFindType(ASyms, ATypeName);
  if (T <> nil) and (T.Bases <> '') then begin
    Bases := SplitString(String(UTF8Encode(T.Bases)), ',');
    for Base in Bases do
      LangCollectMembers(ASyms, TopazUTF8Decode(Trim(Base)), AOut, ADepth + 1);
  end;
end;

function LangItem(const AKind, ALabel, ADetail, ADoc, AInsert: UnicodeString): UnicodeString;
begin
  Result := LangClean(AKind) + '|' + LangClean(ALabel) + '|' + LangClean(ADetail) + '|' + LangCleanDoc(ADoc) +
    '|' + LangClean(AInsert);
end;

function LangArgs(const AArgs: TTopazXObjectArray; out AText: UnicodeString; out ALine, ACol: Integer):
  Boolean;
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
  while (I < Length(Toks)) and (Toks[I].Kind in ['c', 'd']) do
    Inc(I);
  if (I + 1 >= Length(Toks)) or (Toks[I].Low <> 'module') then
    exit;
  Inc(I);
  Result := Toks[I].Text;
  while (I + 2 < Length(Toks)) and (Toks[I + 1].Text = '.') do begin
    Result := Result + '.' + Toks[I + 2].Text;
    Inc(I, 2);
  end;
  Result := Result + '.tpz';
end;

function LangLintText(ALine, ACol, ALength: Integer; const ASeverity, AMessage: UnicodeString): UnicodeString;
begin
  Result := UnicodeString(IntToStr(ALine)) + '|' + UnicodeString(IntToStr(ACol)) + '|' +
    UnicodeString(IntToStr(ALength)) + '|' + ASeverity + '|' + LangClean(AMessage);
end;

var
  LangVirtualNames: array of String;
  LangVirtualTexts: array of UnicodeString;
  LangVirtualAges: array of Int64;
  LangVirtualStamp: Int64 = 1;
  LangVirtualLock: TRTLCriticalSection;
  LangVirtualReady: Boolean = False;

procedure ReleaseLangVirtual;
begin
  if not LangVirtualReady then
    exit;
  LangVirtualReady := False;
  DoneCriticalSection(LangVirtualLock);
end;

procedure PrepareLangVirtual;
begin
  if LangVirtualReady then
    exit;
  InitCriticalSection(LangVirtualLock);
  LangVirtualReady := True;
  AddExitProc(@ReleaseLangVirtual);
end;

function LangVirtualIndex(const AFileName: String): SizeInt;
var
  I: SizeInt;
  Full: String;
begin
  Result := -1;
  if Length(LangVirtualNames) = 0 then
    exit;
  Full := ExpandFileName(AFileName);
  for I := 0 to High(LangVirtualNames) do
    if SameFileName(LangVirtualNames[I], Full) then
      exit(I);
end;

function LangVirtualFind(const AFileName: String; out AText: UnicodeString; out AAge: Int64): Boolean;
var
  I: SizeInt;
begin
  Result := False;
  AText := '';
  AAge := 0;
  if not LangVirtualReady then
    exit;
  EnterCriticalSection(LangVirtualLock);
  try
    I := LangVirtualIndex(AFileName);
    Result := I >= 0;
    if Result then begin
      AText := LangVirtualTexts[I];
      UniqueString(AText);
      AAge := LangVirtualAges[I];
    end;
  finally
    LeaveCriticalSection(LangVirtualLock);
  end;
end;

procedure LangVirtualStore(const AFileName: String; const AText: UnicodeString);
var
  I, Last: SizeInt;
begin
  PrepareLangVirtual;
  EnterCriticalSection(LangVirtualLock);
  try
    I := LangVirtualIndex(AFileName);
    if AText = '' then begin
      if I < 0 then
        exit;
      Last := High(LangVirtualNames);
      LangVirtualNames[I] := LangVirtualNames[Last];
      LangVirtualTexts[I] := LangVirtualTexts[Last];
      LangVirtualAges[I] := LangVirtualAges[Last];
      SetLength(LangVirtualNames, Last);
      SetLength(LangVirtualTexts, Last);
      SetLength(LangVirtualAges, Last);
      exit;
    end;
    if I < 0 then begin
      I := Length(LangVirtualNames);
      SetLength(LangVirtualNames, I + 1);
      SetLength(LangVirtualTexts, I + 1);
      SetLength(LangVirtualAges, I + 1);
      LangVirtualNames[I] := ExpandFileName(AFileName);
    end else if LangVirtualTexts[I] = AText then
      exit;
    LangVirtualTexts[I] := AText;
    UniqueString(LangVirtualTexts[I]);
    Inc(LangVirtualStamp);
    LangVirtualAges[I] := -1 - LangVirtualStamp;
  finally
    LeaveCriticalSection(LangVirtualLock);
  end;
end;

function LangSourceAge(const AFileName: String): Int64;
var
  Text: UnicodeString;
begin
  if not LangVirtualFind(AFileName, Text, Result) then
    Result := SysUtils.FileAge(AFileName);
end;

function LangReadSource(const AFileName: String): UnicodeString;
var
  Stream: TFileStream;
  Raw: RawByteString;
  Age: Int64;
begin
  if LangVirtualFind(AFileName, Result, Age) then
    exit;
  Result := '';
  Stream := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
  try
    Raw := '';
    SetLength(Raw, Stream.Size);
    if Length(Raw) > 0 then
      Stream.ReadBuffer(Raw[1], Length(Raw));
    if Copy(Raw, 1, 3) = #$EF#$BB#$BF then
      Delete(Raw, 1, 3);
    SetCodePage(Raw, CP_UTF8, False);
    Result := TopazUTF8Decode(Raw);
  finally
    Stream.Free;
  end;
end;

function LangFindModuleFile(const ADirectory, AName: String): String;
var
  Search: TSearchRec;
begin
  Result := '';
  if SysUtils.FindFirst(IncludeTrailingPathDelimiter(ADirectory) + '*', faAnyFile, Search) <> 0 then
    exit;
  try
    repeat
      if (Search.Name = '.') or (Search.Name = '..') then
        continue;
      if (Search.Attr and faDirectory) <> 0 then
        Result := LangFindModuleFile(IncludeTrailingPathDelimiter(ADirectory) + Search.Name, AName)
      else if SameText(Search.Name, AName) then
        Result := IncludeTrailingPathDelimiter(ADirectory) + Search.Name;
    until (Result <> '') or (SysUtils.FindNext(Search) <> 0);
  finally
    SysUtils.FindClose(Search);
  end;
end;

function LangLexFile(const AFileName: String): TLToks;
var
  Regions: TLRegions;
  Defines: TLDefines;
  Refs: TLRefs;
begin
  Regions := nil;
  Defines := nil;
  Refs := nil;
  Result := LangLexChunk(LangPreprocess(LangReadSource(AFileName), Regions, Defines, Refs), 0);
end;

function LangPlatformNotice(const ARegions: TLRegions): UnicodeString;
var
  I: SizeInt;
begin
  Result := '';
  for I := 0 to High(ARegions) do
    if (ARegions[I].Kind = 20) and (ARegions[I].Note = 5) then
      exit(ARegions[I].Expands);
end;

function LangFileNotice(const AFileName: String): UnicodeString;
var
  Regions: TLRegions;
  Defines: TLDefines;
  Refs: TLRefs;
begin
  Regions := nil;
  Defines := nil;
  Refs := nil;
  LangPreprocess(LangReadSource(AFileName), Regions, Defines, Refs);
  Result := LangPlatformNotice(Regions);
end;

procedure LangDeclaredNames(const AFileName: String; AOut: TStringList);
var
  Toks: TLToks;
  Syms: TList;
  I, K: SizeInt;
  S: TLSym;
begin
  Toks := LangLexFile(AFileName);
  Syms := LangSymbolsBuild(Toks);
  try
    for I := 0 to Syms.Count - 1 do begin
      S := TLSym(Syms[I]);
      if (S.Parent = '') and (S.Kind <> 'module') then
        AOut.Add(UTF8Encode(LowerCase(S.Name)));
    end;
    for I := 0 to High(Toks) - 1 do begin
      if Toks[I].Kind <> 'i' then
        continue;
      if ((I = 0) or (Toks[I - 1].Line < Toks[I].Line) or (Toks[I - 1].Low = 'type')) and
        ((Toks[I + 1].Text = '=') or (Toks[I + 1].Text = '<')) then
        AOut.Add(UTF8Encode(Toks[I].Low))
      else if (Toks[I].Col = 0) and ((Toks[I].Low = 'function') or (Toks[I].Low = 'var') or
        (Toks[I].Low = 'const') or (Toks[I].Low = 'generator')) then begin
        K := I + 1;
        while (K <= High(Toks)) and (Toks[K].Kind = 'i') do begin
          AOut.Add(UTF8Encode(Toks[K].Low));
          if (K + 2 > High(Toks)) or (Toks[K + 1].Text <> ',') then
            break;
          Inc(K, 2);
        end;
      end;
    end;
  finally
    LangFreeSyms(Syms);
  end;
end;

function LangStandaloneFile(const APath: UnicodeString; out AFileName: String; out AStandalone: Boolean):
  Boolean;
var
  I, J, K: SizeInt;
  Path, Dir: UnicodeString;
  Name, Candidate: String;

  function Found(const ADir: String): Boolean;
  begin
    Candidate := Name;
    if ADir <> '' then
      Candidate := IncludeTrailingPathDelimiter(ADir) + Name;
    Result := FileExists(Candidate) or (LangSourceAge(Candidate) < -1);
    if Result then
      AFileName := Candidate;
  end;

begin
  Result := False;
  AStandalone := False;
  AFileName := '';
  I := 0;
  while I + 2 < Length(LangCacheToks) do begin
    if (LangCacheToks[I].Low <> 'use') or (LangCacheToks[I + 1].Low <> 'module') then begin
      Inc(I);
      continue;
    end;
    J := I + 2;
    Path := '';
    while (J < Length(LangCacheToks)) and ((LangCacheToks[J].Kind = 'i') or (LangCacheToks[J].Text = '.')) and
      (LangCacheToks[J].Low <> 'in') and (LangCacheToks[J].Low <> 'as') do begin
      Path := Path + LangCacheToks[J].Text;
      Inc(J);
    end;
    I := J;
    if not SameText(Path, APath) then
      continue;
    AStandalone := True;
    Name := UTF8Encode(Path) + '.tpz';
    Dir := '';
    K := J;
    while (K + 1 < Length(LangCacheToks)) and (LangCacheToks[K].Text <> ';') and
      (LangCacheToks[K].Text <> ',') do begin
      if (LangCacheToks[K].Low = 'in') and (LangCacheToks[K + 1].Kind = 's') then
        Dir := LangCacheToks[K + 1].Text;
      Inc(K);
    end;
    while (Length(Dir) > 0) and ((Dir[1] = '''') or (Dir[1] = '"')) do
      Delete(Dir, 1, 1);
    while (Length(Dir) > 0) and ((Dir[Length(Dir)] = '''') or (Dir[Length(Dir)] = '"')) do
      Delete(Dir, Length(Dir), 1);
    if Dir <> '' then begin
      if (LangDocDir <> '') and Found(IncludeTrailingPathDelimiter(LangDocDir) + UTF8Encode(Dir)) then
        exit(True);
      exit(Found(UTF8Encode(Dir)));
    end;
    if (LangDocDir <> '') and Found(LangDocDir) then
      exit(True);
    exit(Found(''));
  end;
end;

function LangModuleFile(AVM: TTopazXVirtualMachine; const APath: UnicodeString; out AFileName: String):
  Boolean;
var
  Dot: SizeInt;
  Root, Package: String;
  Search: TSearchRec;
  Standalone: Boolean;
begin
  Result := LangStandaloneFile(APath, AFileName, Standalone);
  if Standalone then
    exit;
  AFileName := '';
  Dot := Pos('.', APath);
  Root := UTF8Encode(UnicodeString(AVM.Packages.Path));
  if (Dot = 0) or (Root = '') or not DirectoryExists(Root) then
    exit;
  Package := UTF8Encode(Copy(APath, 1, Dot - 1));
  Root := IncludeTrailingPathDelimiter(Root);
  if not DirectoryExists(Root + Package) then
    if SysUtils.FindFirst(Root + '*', faDirectory, Search) = 0 then
    try
      repeat
        if ((Search.Attr and faDirectory) <> 0) and SameText(Search.Name, Package) then
          Package := Search.Name;
      until SysUtils.FindNext(Search) <> 0;
    finally
      SysUtils.FindClose(Search);
    end;
  if not DirectoryExists(Root + Package) then
    exit;
  AFileName := LangFindModuleFile(Root + Package, UTF8Encode(Copy(APath, Dot + 1, Length(APath))) + '.tpz');
  Result := AFileName <> '';
end;

function LangFieldsOf(const AToks: TLToks; ASyms: TList; const AName: UnicodeString; AOut: TStringList):
  Boolean;
var
  I, K, N, From: SizeInt;
  Holder, V: TLSym;
  Value: UnicodeString;
begin
  Result := False;
  Holder := LangFindType(ASyms, AName);
  if (Holder = nil) or (Holder.TypeName <> 'attribute') then
    exit;
  Result := True;
  for I := 0 to ASyms.Count - 1 do begin
    V := TLSym(ASyms[I]);
    if ((V.Kind <> 'var') and (V.Kind <> 'property')) or (V.Parent <> Holder.Name) then
      continue;
    Value := '';
    for K := 0 to High(AToks) do
      if (AToks[K].Line = V.Line) and (AToks[K].Col = V.Col) then begin
        From := K + 1;
        while (From <= High(AToks)) and (AToks[From].Text <> ':=') and (AToks[From].Text <> ';') and
          (AToks[From].Line = V.Line) do
          Inc(From);
        if (From < High(AToks)) and (AToks[From].Text = ':=') then begin
          N := From + 1;
          while (N <= High(AToks)) and (AToks[N].Text <> ';') and (AToks[N].Line = V.Line) do
            Inc(N);
          Value := UnicodeStringReplace(LangSpan(AToks, From + 1, N - 1), '# ', '#[', [rfReplaceAll]);
        end;
        break;
      end;
    AOut.Add(UTF8Encode(LangClean(V.Name) + '|' + LangClean(Trim(V.TypeName)) + '|' + LangClean(Value) + '|' +
      LangCleanDoc(V.Doc)));
  end;
end;

function LangAttributeFields(AVM: TTopazXVirtualMachine; const AToks: TLToks; ASyms: TList;
  const AName: UnicodeString;
  AOut: TStringList; out AModule: UnicodeString): Boolean;
var
  I, K, Stop: SizeInt;
  Path, Wanted: UnicodeString;
  Listed: Boolean;
  FileName: String;
  Other: TLToks;
  OtherSyms: TList;
begin
  AModule := '';
  Result := LangFieldsOf(AToks, ASyms, AName, AOut);
  if Result then
    exit;
  I := 0;
  while I < Length(AToks) do begin
    if (AToks[I].Low <> 'use') or LangIsDependency(AToks, I) then begin
      Inc(I);
      continue;
    end;
    K := LangUseStart(AToks, I);
    Path := '';
    while (K < Length(AToks)) and ((AToks[K].Kind = 'i') or (AToks[K].Text = '.')) do begin
      Path := Path + AToks[K].Text;
      Inc(K);
    end;
    Stop := K;
    Listed := False;
    Wanted := AName;
    while (Stop < Length(AToks)) and (AToks[Stop].Text <> ';') do begin
      if AToks[Stop].Text = '*' then
        Listed := True
      else if SameText(AToks[Stop].Text, AName) then begin
        Listed := True;
        if (Stop >= 2) and (AToks[Stop - 1].Low = 'as') then
          Wanted := AToks[Stop - 2].Text;
      end;
      Inc(Stop);
    end;
    I := Stop;
    if not Listed or not LangModuleFile(AVM, Path, FileName) then
      continue;
    Other := LangLexFile(FileName);
    OtherSyms := LangSymbolsBuild(Other);
    try
      if LangFieldsOf(Other, OtherSyms, Wanted, AOut) then begin
        AModule := Path;
        exit(True);
      end;
    finally
      LangFreeSyms(OtherSyms);
    end;
  end;
end;

function LangAttributeAt(const AToks: TLToks; ALine, ACol: Integer; out AName, AOpen: SizeInt): Boolean;
var
  I, Depth: SizeInt;
begin
  Result := False;
  AName := -1;
  AOpen := -1;
  I := High(AToks);
  while (I >= 0) and ((AToks[I].Line > ALine) or ((AToks[I].Line = ALine) and (AToks[I].Col >= ACol))) do
    Dec(I);
  Depth := 0;
  while I >= 0 do begin
    if (AToks[I].Text = ')') or (AToks[I].Text = ']') then
      Inc(Depth)
    else if (AToks[I].Text = '(') or (AToks[I].Text = '[') or (AToks[I].Text = '#[') then begin
      if Depth = 0 then begin
        if (AToks[I].Text = '(') and (I >= 2) and (AToks[I - 2].Text = '@') then begin
          AName := I - 1;
          AOpen := I;
          exit(True);
        end;
        if (AToks[I].Text = '(') and (I >= 1) and (AToks[I - 1].Kind = 'i') then
          exit;
      end else
        Dec(Depth);
    end else if AToks[I].Text = ';' then
      exit;
    Dec(I);
  end;
end;

function LangPackageDir(AVM: TTopazXVirtualMachine; const AName: UnicodeString; out ADir: String):
  Boolean; forward;
function LangFunctionSignature(AFunc: TTopazXFunction; const AName: UnicodeString): UnicodeString; forward;
function LangTypeCategory(const AName: UnicodeString): Char; forward;
function LangNativeTypeLabel(AType: TTopazXType): UnicodeString; forward;
function LangNativeMember(AType: TTopazXType; const AName: UnicodeString; out AKind, ASignature,
  AParams: UnicodeString; out AReturn: TTopazXType): Boolean; forward;
function LangLiteralCategory(const AToken: TLTok): Char; forward;

function LangYield(ASym: TLSym): UnicodeString;
begin
  Result := ASym.TypeName;
  if ASym.Kind <> 'generator' then
    exit;
  if Result = '' then
    Result := 'auto';
  Result := 'generator of ' + Result;
end;

function LangTypeLabel(const AName: UnicodeString): UnicodeString;
const
  Known: array[0..21] of UnicodeString = ('TinyInteger', 'TinyNatural', 'SmallInteger', 'SmallNatural',
    'Integer', 'Natural', 'LongInteger', 'LongNatural', 'Single', 'Double', 'Currency', 'Boolean', 'Char',
    'WideChar', 'UnicodeChar', 'String', 'AnsiString', 'WideString', 'RawByteString', 'CString',
    'CWideString', 'Pointer');
var
  I: Integer;
begin
  Result := AName;
  if SameText(AName, 'UnicodeString') then
    exit('String');
  for I := 0 to High(Known) do
    if SameText(AName, Known[I]) then
      exit(Known[I]);
  if SameText(Copy(AName, 1, 6), 'ARRAY(') then
    Result := 'array of ' + LangTypeLabel(Copy(AName, 7, Length(AName) - 7));
end;

type

  { TLangFile }

  TLangFile = class
    Age: Int64;
    Syms: TList;
    destructor Destroy; override;
  end;

{ TLangFile }

destructor TLangFile.Destroy;
begin
  if Syms <> nil then
    LangFreeSyms(Syms);
  inherited Destroy;
end;

procedure ReleaseLangFiles;
var
  I: SizeInt;
begin
  if LangFileCache = nil then
    exit;
  for I := 0 to LangFileCache.Count - 1 do
    LangFileCache.Objects[I].Free;
  FreeAndNil(LangFileCache);
end;

function LangFileSyms(const AFileName: String): TList;
var
  K: Integer;
  Age: Int64;
  Item: TLangFile;
  Toks: TLToks;
begin
  if LangFileCache = nil then
    LangFileCache := TStringList.Create;
  Age := LangSourceAge(AFileName);
  K := LangFileCache.IndexOf(AFileName);
  if K < 0 then
    K := LangFileCache.AddObject(AFileName, TLangFile.Create);
  Item := TLangFile(LangFileCache.Objects[K]);
  if (Item.Syms = nil) or (Item.Age <> Age) then begin
    if Item.Syms <> nil then
      LangFreeSyms(Item.Syms);
    Toks := LangLexFile(AFileName);
    Item.Syms := LangSymbolsBuild(Toks);
    Item.Age := Age;
    LangInferTypes(nil, Toks, Item.Syms, -1);
  end;
  Result := Item.Syms;
end;

procedure LangInferTypes(AVM: TTopazXVirtualMachine; const AToks: TLToks; ASyms: TList; ALine: Integer);
var
  Toks: TLToks;
  Count: SizeInt;
  Names, Cache: TStringList;
  I: SizeInt;
  Uses_, Types: array of SizeInt;
  Owners: array of SizeInt;
  UseCount, TypeCount, Depth: SizeInt;
  Stack: array of SizeInt;

  function Recall(const AKey: UnicodeString; out AValue: UnicodeString): Boolean;
  var
    K: Integer;
  begin
    AValue := '';
    Result := Cache.Find(UTF8Encode(AKey), K);
    if Result then
      AValue := TLSym(Cache.Objects[K]).TypeName;
  end;

  procedure Remember(const AKey, AValue: UnicodeString);
  var
    Item: TLSym;
  begin
    Item := TLSym.Create;
    Item.TypeName := AValue;
    Cache.AddObject(UTF8Encode(AKey), Item);
  end;

  function At(AIndex: SizeInt): UnicodeString;
  begin
    if (AIndex >= 0) and (AIndex < Count) then
      Result := Toks[AIndex].Low
    else
      Result := '';
  end;

  function TokenOf(ALine, ACol: Integer): SizeInt;
  var
    Lo, Hi, Mid: SizeInt;
  begin
    Lo := 0;
    Hi := Count;
    while Lo < Hi do begin
      Mid := (Lo + Hi) div 2;
      if (Toks[Mid].Line < ALine) or ((Toks[Mid].Line = ALine) and (Toks[Mid].Col < ACol)) then
        Lo := Mid + 1
      else
        Hi := Mid;
    end;
    if (Lo < Count) and (Toks[Lo].Line = ALine) and (Toks[Lo].Col = ACol) then
      Result := Lo
    else
      Result := -1;
  end;

  function Named(const ALow: UnicodeString): TList;
  var
    K: Integer;
  begin
    if Names.Find(UTF8Encode(ALow), K) then
      Result := TList(Names.Objects[K])
    else
      Result := nil;
  end;

  function Opens(AIndex: SizeInt): Boolean;
  begin
    Result := (At(AIndex) = '(') or (At(AIndex) = '[') or (At(AIndex) = '#[') or (At(AIndex) = '#') or
      (At(AIndex) = '[|');
  end;

  function Closes(AIndex: SizeInt): Boolean;
  begin
    Result := (At(AIndex) = ')') or (At(AIndex) = ']') or (At(AIndex) = '|]');
  end;

  function MatchOf(AIndex, ALimit: SizeInt): SizeInt;
  var
    Level: SizeInt;
  begin
    Level := 0;
    Result := AIndex;
    while Result <= ALimit do begin
      if Opens(Result) then
        Inc(Level)
      else if Closes(Result) then
        Dec(Level);
      if Level = 0 then
        exit;
      Inc(Result);
    end;
  end;

  function Ending(AFrom: SizeInt): SizeInt;
  var
    Level: SizeInt;
  begin
    Level := 0;
    Result := AFrom;
    while Result < Count do begin
      if Opens(Result) then
        Inc(Level)
      else if Closes(Result) then
        Dec(Level);
      if Level < 0 then
        break;
      if (Level = 0) and ((At(Result) = ';') or (At(Result) = ',') or (At(Result) = '..') or
        (At(Result) = 'do') or (At(Result) = 'begin')) then
        break;
      Inc(Result);
    end;
    Dec(Result);
  end;

  function ElementOf(const AType: UnicodeString): UnicodeString;
  var
    Same: TList;
    K: SizeInt;
    S: TLSym;
    Full: UnicodeString;
  begin
    Full := AType;
    Same := Named(LowerCase(AType));
    if Same <> nil then
      for K := 0 to Same.Count - 1 do begin
        S := TLSym(ASyms[PtrInt(Same[K])]);
        if (S.Kind = 'type') and not S.IsType and (S.TypeName <> '') then
          Full := S.TypeName;
      end;
    if SameText(Copy(Full, 1, 9), 'array of ') then
      Result := Trim(Copy(Full, 10, Length(Full)))
    else if SameText(Copy(Full, 1, 13), 'generator of ') then
      Result := Trim(Copy(Full, 14, Length(Full)))
    else if SameText(Full, 'String') then
      Result := 'Char'
    else
      Result := '';
    if SameText(Result, 'auto') then
      Result := '';
  end;

  function NativeFind(const AModule, AName: UnicodeString): UnicodeString;
  var
    K: SizeInt;
    Fields: TStringArray;
    Prefix, Line: String;
    Module: TTopazXModule;
    Found: TTopazXAnyVariable;
  begin
    Result := '';
    if AVM <> nil then begin
      Module := AVM.Modules.Find(Hash(TopazUpperCase(AModule)));
      if (Module <> nil) and Module.Globals.FindOnly(Hash(TopazUpperCase(AName)), Found) and
        (Found is TTopazXFunction) and (TTopazXFunction(Found).Overloads.Count > 0) and
        (TTopazXFunction(Found).Overloads[0].Prototype.ReturnXType <> nil) then
        exit(LangTypeLabel(UnicodeString(TTopazXType(TTopazXFunction(Found).Overloads[
          0].Prototype.ReturnXType).Name)));
    end;
    if LangNatives = nil then
      exit;
    Prefix := UTF8Encode(AModule + '|' + AName + '|');
    for K := 0 to LangNatives.Count - 1 do begin
      Line := LangNatives[K];
      if (Length(Line) <= Length(Prefix)) or (StrLIComp(PAnsiChar(Line), PAnsiChar(Prefix),
        Length(Prefix)) <> 0) then
        continue;
      Fields := SplitString(Line, '|');
      if Length(Fields) >= 5 then begin
        Result := TopazUTF8Decode(Fields[4]);
        if Result = 'Integer' then
          Result := 'LongInteger';
        exit(LangTypeLabel(Result));
      end;
    end;
  end;

  function NativeReturn(const AModule, AName: UnicodeString): UnicodeString;
  var
    Key: UnicodeString;
  begin
    Key := 'n' + LowerCase(AModule + '|' + AName);
    if Recall(Key, Result) then
      exit;
    Result := NativeFind(AModule, AName);
    Remember(Key, Result);
  end;

  function Lookup(const AName: UnicodeString; ACalled: Boolean; out AIsType: Boolean): UnicodeString;
  var
    K, N, Stop, U: SizeInt;
    Path, Wanted: UnicodeString;
    Found: TTopazXAnyVariable;
    Module: TTopazXModule;
    Listed: Boolean;
    FileName: String;
    OtherSyms: TList;
    S: TLSym;
  begin
    Result := '';
    AIsType := False;
    for U := 0 to UseCount - 1 do begin
      K := Uses_[U];
      N := LangUseStart(Toks, K);
      Path := '';
      while (N < Count) and ((Toks[N].Kind = 'i') or (At(N) = '.')) do begin
        Path := Path + Toks[N].Text;
        Inc(N);
      end;
      Stop := N;
      Listed := False;
      Wanted := AName;
      while (Stop < Count) and (At(Stop) <> ';') do begin
        if At(Stop) = '*' then
          Listed := True
        else if SameText(Toks[Stop].Text, AName) then begin
          Listed := True;
          if At(Stop - 1) = 'as' then
            Wanted := Toks[Stop - 2].Text;
        end;
        Inc(Stop);
      end;
      if not Listed then
        continue;
      if SameText(Copy(Path, 1, 5), 'core.') then begin
        Result := NativeReturn(Path, Wanted);
        if Result <> '' then
          exit;
        if AVM <> nil then begin
          Module := AVM.Modules.Find(Hash(TopazUpperCase(Path)));
          if (Module <> nil) and (Module.Types.Find(Hash(TopazUpperCase(Wanted))) <> nil) then begin
            AIsType := True;
            exit(AName);
          end;
        end;
      end else if (AVM <> nil) and LangModuleFile(AVM, Path, FileName) then begin
        OtherSyms := LangFileSyms(FileName);
        for N := 0 to OtherSyms.Count - 1 do begin
          S := TLSym(OtherSyms[N]);
          if (S.Parent <> '') or not SameText(S.Name, Wanted) then
            continue;
          if S.Kind = 'type' then begin
            AIsType := True;
            exit(AName);
          end;
          if S.IsFunc then
            exit(LangYield(S));
          if not S.IsFunc and not ACalled then
            exit(S.TypeName);
        end;
      end;
    end;
    if (AVM <> nil) and AVM.GlobalVarConst.FindOnly(Hash(TopazUpperCase(AName)), Found) and
      (Found is TTopazXFunction) and (TTopazXFunction(Found).Overloads.Count > 0) and
      (TTopazXFunction(Found).Overloads[0].Prototype.ReturnXType <> nil) then
      exit(LangTypeLabel(UnicodeString(TTopazXType(TTopazXFunction(Found).Overloads[
        0].Prototype.ReturnXType).Name)));
    if (AVM <> nil) and AVM.HasGlobalType(Hash(TopazUpperCase(AName))) then begin
      AIsType := True;
      Result := AName;
    end;
  end;

  function External_(const AName: UnicodeString; ACalled: Boolean; out AIsType: Boolean): UnicodeString;
  var
    Key, Value: UnicodeString;
  begin
    Key := 'x' + BoolToStr(ACalled, '1', '0') + LowerCase(AName);
    if Recall(Key, Value) then begin
      AIsType := Copy(Value, 1, 1) = 't';
      exit(Copy(Value, 2, Length(Value)));
    end;
    Result := Lookup(AName, ACalled, AIsType);
    if AIsType then
      Remember(Key, 't' + Result)
    else
      Remember(Key, 'v' + Result);
  end;

  function TypeOf(ASym: TLSym; ADepth: Integer): UnicodeString; forward;

  function Variable(const ALow: UnicodeString; ALine: Integer): TLSym;
  var
    Same: TList;
    K, Q: SizeInt;
    V, F: TLSym;
    Best: Integer;
  begin
    Result := nil;
    Best := -1;
    Same := Named(ALow);
    if Same = nil then
      exit;
    for Q := 0 to Same.Count - 1 do begin
      K := PtrInt(Same[Q]);
      V := TLSym(ASyms[K]);
      if not ((V.Kind = 'var') or (V.Kind = 'const') or (V.Kind = 'param')) or (V.Line > ALine) then
        continue;
      if V.Parent = '' then begin
        if Best <= 0 then begin
          Result := V;
          Best := 0;
        end;
        continue;
      end;
      if Owners[K] >= 0 then begin
        F := TLSym(ASyms[Owners[K]]);
        if (F.EndLine >= ALine) and (F.Line >= Best) then begin
          Result := V;
          Best := F.Line;
        end;
      end;
    end;
  end;

  function Declared(const ALow: UnicodeString; AFunc: Boolean): TLSym;
  var
    Same: TList;
    Q: SizeInt;
    V: TLSym;
  begin
    Result := nil;
    Same := Named(ALow);
    if Same = nil then
      exit;
    for Q := 0 to Same.Count - 1 do begin
      V := TLSym(ASyms[PtrInt(Same[Q])]);
      if AFunc and V.IsFunc and ((V.Kind = 'function') or (V.Kind = 'generator')) then
        exit(V);
      if not AFunc and (V.Kind = 'type') then
        exit(V);
    end;
  end;

  function Holder(ALine: Integer): UnicodeString;
  var
    Q: SizeInt;
    V: TLSym;
  begin
    Result := '';
    for Q := 0 to TypeCount - 1 do begin
      V := TLSym(ASyms[Types[Q]]);
      if V.Line > ALine then
        break;
      if V.EndLine >= ALine then
        Result := V.Name;
    end;
  end;

  function LibraryMember(const AType, AName: UnicodeString): UnicodeString;
  var
    K, N, Q, U: SizeInt;
    Path, Kind, Signature, Params, Real_: UnicodeString;
    Native, Returned: TTopazXType;
    Module: TTopazXModule;
    Listed: Boolean;
    FileName: String;
    Members, OtherSyms: TList;
  begin
    Result := '';
    if (AVM = nil) or (AType = '') or (Pos(' ', AType) > 0) then
      exit;
    Native := nil;
    if AVM.HasGlobalType(Hash(TopazUpperCase(AType))) then
      Native := TTopazXType(AVM.GetGlobalType(Hash(TopazUpperCase(AType))));
    for U := 0 to UseCount - 1 do begin
      K := Uses_[U];
      N := LangUseStart(Toks, K);
      Path := '';
      while (N < Count) and ((Toks[N].Kind = 'i') or (At(N) = '.')) do begin
        Path := Path + Toks[N].Text;
        Inc(N);
      end;
      Listed := False;
      Real_ := AType;
      while (N < Count) and (At(N) <> ';') do begin
        if At(N) = '*' then
          Listed := True
        else if SameText(Toks[N].Text, AType) then begin
          Listed := True;
          if At(N - 1) = 'as' then
            Real_ := Toks[N - 2].Text;
        end;
        Inc(N);
      end;
      if (Native = nil) and SameText(Copy(Path, 1, 5), 'core.') then begin
        Module := AVM.Modules.Find(Hash(TopazUpperCase(Path)));
        if Module <> nil then
          Native := Module.Types.Find(Hash(TopazUpperCase(Real_)));
      end else if Listed and (Native = nil) and LangModuleFile(AVM, Path, FileName) then begin
        OtherSyms := LangFileSyms(FileName);
        Members := TList.Create;
        try
          LangCollectMembers(OtherSyms, Real_, Members, 0);
          for Q := 0 to Members.Count - 1 do
            if SameText(TLSym(Members[Q]).Name, AName) then
              Result := Trim(TLSym(Members[Q]).TypeName);
        finally
          Members.Free;
        end;
        if Result <> '' then
          exit;
      end;
    end;
    if (Native <> nil) and LangNativeMember(Native.WithoutAlias, AName, Kind, Signature, Params, Returned) and
      (Returned <> nil) then
      Result := LangTypeLabel(LangNativeTypeLabel(Returned));
  end;

  function MemberOf(const AType, AName: UnicodeString; ADepth: Integer): TLSym;
  var
    Same: TList;
    Q: SizeInt;
    V: TLSym;
    Base: String;
  begin
    Result := nil;
    if (AType = '') or (ADepth > 6) then
      exit;
    Same := Named(LowerCase(AName));
    if Same <> nil then
      for Q := 0 to Same.Count - 1 do begin
        V := TLSym(ASyms[PtrInt(Same[Q])]);
        if (V.Kind <> 'param') and SameText(V.Parent, AType) then
          Result := V;
      end;
    if Result <> nil then
      exit;
    Same := Named(LowerCase(AType));
    if Same = nil then
      exit;
    for Q := 0 to Same.Count - 1 do begin
      V := TLSym(ASyms[PtrInt(Same[Q])]);
      if not V.IsType or (V.Bases = '') then
        continue;
      for Base in SplitString(String(UTF8Encode(V.Bases)), ',') do begin
        Result := MemberOf(TopazUTF8Decode(Trim(Base)), AName, ADepth + 1);
        if Result <> nil then
          exit;
      end;
    end;
  end;

  function MemberType(const AType, AName: UnicodeString; ADepth: Integer): UnicodeString;
  var
    Member: TLSym;
  begin
    Result := '';
    Member := MemberOf(AType, AName, 0);
    if Member <> nil then
      Result := TypeOf(Member, ADepth + 1);
    if Result = '' then
      Result := LibraryMember(AType, AName);
  end;

  function Expression(AFrom, ATo: SizeInt; ADepth: Integer): UnicodeString; forward;

  function Chain(AFrom, ATo: SizeInt; ADepth: Integer): UnicodeString;
  var
    K: SizeInt;
    Name, Path: UnicodeString;
    IsType, Called: Boolean;
    S, V: TLSym;
    Fn: TLSym;
  begin
    Result := '';
    K := AFrom;
    Name := At(K);
    IsType := False;
    Called := At(K + 1) = '(';
    if Name = 'self' then
      Result := Holder(Toks[K].Line)
    else if Name = 'result' then begin
      Fn := LangInnermost(ASyms, Toks[K].Line, True);
      if Fn <> nil then
        Result := Fn.TypeName;
    end else if (Name = 'core') and (At(K + 1) = '.') and (At(K + 3) = '.') and (K + 4 <= ATo) then begin
      Path := 'Core.' + Toks[K + 2].Text;
      Result := NativeReturn(Path, Toks[K + 4].Text);
      K := K + 4;
      if At(K + 1) = '(' then
        K := MatchOf(K + 1, ATo);
    end else begin
      V := Variable(Name, Toks[K].Line);
      if V <> nil then
        Result := TypeOf(V, ADepth + 1)
      else begin
        S := Declared(Name, False);
        if S <> nil then begin
          Result := S.Name;
          IsType := True;
        end else begin
          S := Declared(Name, True);
          if S <> nil then begin
            if not Called then
              exit('');
            Result := LangYield(S);
            K := MatchOf(K + 1, ATo);
          end else if LangTypeCategory(Name) <> #0 then begin
            Result := LangTypeLabel(Toks[K].Text);
            IsType := True;
          end else begin
            Result := External_(Toks[K].Text, Called, IsType);
            if Called and not IsType and (Result <> '') then
              K := MatchOf(K + 1, ATo);
          end;
        end;
      end;
    end;
    Inc(K);
    while (K <= ATo) and (Result <> '') do begin
      if At(K) = '(' then begin
        IsType := False;
        K := MatchOf(K, ATo) + 1;
      end else if At(K) = '[' then begin
        Result := ElementOf(Result);
        K := MatchOf(K, ATo) + 1;
      end else if (At(K) = '.') and (K + 1 <= ATo) then begin
        Name := At(K + 1);
        if IsType and (Name = 'new') then begin
        end else if IsType and (Declared(LowerCase(Result), False) <> nil) and
          (Declared(LowerCase(Result), False).TypeName = 'enum') then
          IsType := False
        else if (ElementOf(Result) <> '') or SameText(Copy(Result, 1, 9), 'array of ') then begin
          if Name = 'size' then
            Result := 'LongNatural'
          else if Name = 'get' then
            Result := ElementOf(Result)
          else
            Result := '';
          IsType := False;
        end else begin
          Result := MemberType(Result, Toks[K + 1].Text, ADepth);
          IsType := False;
        end;
        K := K + 2;
        if (At(K) = '(') and (Name <> 'new') then
          K := MatchOf(K, ATo) + 1;
      end else
        exit('');
    end;
    if IsType then
      Result := '';
  end;

  function Expression(AFrom, ATo: SizeInt; ADepth: Integer): UnicodeString;
  var
    K, Level, Start: SizeInt;
    Word, Part, Seen: UnicodeString;
    Arithmetic, Divided, Unknown, Text, Real_: Boolean;

    procedure Take(AStop: SizeInt);
    begin
      Part := Expression(Start, AStop, ADepth + 1);
      if Part = '' then
        Unknown := True
      else if (Part = 'String') or (Part = 'Char') then
        Text := True
      else if Part = 'Double' then
        Real_ := True;
      if Seen = '' then
        Seen := Part;
    end;

  begin
    Result := '';
    if (AFrom > ATo) or (AFrom < 0) or (ADepth > 12) then
      exit;
    Word := At(AFrom);
    if Word = '^' then
      exit('function');
    Level := 0;
    Arithmetic := False;
    Divided := False;
    for K := AFrom to ATo do begin
      if Opens(K) then
        Inc(Level)
      else if Closes(K) then
        Dec(Level)
      else if (Level = 0) and (K > AFrom) then begin
        Word := At(K);
        if (Word = '=') or (Word = '<>') or (Word = '<') or (Word = '>') or (Word = '<=') or (Word = '>=') or
          (Word = 'in') or (Word = 'is') then
          exit('Boolean');
        if (Word = 'as') and (K < ATo) then
          exit(LangTypeLabel(Toks[ATo].Text));
        if (Word = 'and') or (Word = 'or') or (Word = 'xor') then
          exit(Expression(AFrom, K - 1, ADepth + 1));
        if (Word = '+') or (Word = '-') or (Word = '*') or (Word = '/') or (Word = 'div') or
          (Word = 'mod') then
          Arithmetic := True;
        if Word = '/' then
          Divided := True;
      end;
    end;
    if Arithmetic then begin
      Seen := '';
      Unknown := False;
      Text := False;
      Real_ := False;
      Start := AFrom;
      Level := 0;
      for K := AFrom to ATo do begin
        if Opens(K) then
          Inc(Level)
        else if Closes(K) then
          Dec(Level)
        else if (Level = 0) and (K > Start) then begin
          Word := At(K);
          if (Word = '+') or (Word = '-') or (Word = '*') or (Word = '/') or (Word = 'div') or
            (Word = 'mod') then begin
            Take(K - 1);
            Start := K + 1;
          end;
        end;
      end;
      Take(ATo);
      if Text then
        exit('String');
      if Unknown then
        exit('');
      if Divided or Real_ then
        exit('Double');
      exit(Seen);
    end;
    Word := At(AFrom);
    if (Word = '-') or (Word = 'not') then
      exit(Expression(AFrom + 1, ATo, ADepth + 1));
    if (Word = '#[') or (Word = '#') then
      exit('AutoMap');
    if (Word = '(') and (MatchOf(AFrom, ATo) = ATo) then
      exit(Expression(AFrom + 1, ATo - 1, ADepth + 1));
    if (Word = '[') and (MatchOf(AFrom, ATo) = ATo) then begin
      Seen := '';
      Start := AFrom + 1;
      Level := 0;
      for K := AFrom + 1 to ATo do begin
        if Opens(K) then
          Inc(Level)
        else if Closes(K) then
          Dec(Level);
        if (K = ATo) or ((Level = 0) and (At(K) = ',')) then begin
          if K > Start then begin
            Part := Expression(Start, K - 1, ADepth + 1);
            if (Part = '') or ((Seen <> '') and (Seen <> Part)) then
              exit('array of auto');
            Seen := Part;
          end;
          Start := K + 1;
        end;
      end;
      if Seen = '' then
        Seen := 'auto';
      exit('array of ' + Seen);
    end;
    if Toks[AFrom].Kind = 's' then begin
      if (AFrom = ATo) or (Toks[AFrom].Raw = stkEnhancedString) then
        exit('String');
      exit('');
    end;
    if (Toks[AFrom].Kind = 'n') or (Word = 'true') or (Word = 'false') then begin
      if AFrom <> ATo then
        exit('');
      case LangLiteralCategory(Toks[AFrom]) of
        'i': exit('Integer');
        'f': exit('Double');
        'b': exit('Boolean');
      end;
      exit('');
    end;
    if Toks[AFrom].Kind = 'i' then
      Result := Chain(AFrom, ATo, ADepth);
  end;

  function TypeOf(ASym: TLSym; ADepth: Integer): UnicodeString;
  var
    K: SizeInt;
    Value: UnicodeString;
    Word: UnicodeString;
  begin
    Result := Trim(ASym.TypeName);
    if SameText(Result, 'auto') then
      exit('');
    if (Result <> '') or (ADepth > 12) or not ((ASym.Kind = 'var') or (ASym.Kind = 'const')) or
      ASym.Inferred then
      exit;
    K := TokenOf(ASym.Line, ASym.Col);
    if K < 0 then
      exit;
    Inc(K);
    while (At(K) = ',') and (K + 1 < Count) and (Toks[K + 1].Kind = 'i') do
      Inc(K, 2);
    ASym.Inferred := True;
    Value := '';
    if (At(K) = ':=') or (At(K) = '=') then
      Value := Expression(K + 1, Ending(K + 1), ADepth)
    else if At(K) = 'in' then
      Value := ElementOf(Expression(K + 1, Ending(K + 1), ADepth));
    if (At(K) = ':=') and (At(TokenOf(ASym.Line, ASym.Col) - 2) = 'for') then
      Value := 'Integer';
    if Value <> '' then begin
      ASym.TypeName := Value;
      Result := Value;
    end else
      ASym.Inferred := False;
    if ASym.Kind = 'const' then
      Word := 'const'
    else
      Word := 'var';
    if Value = '' then
      Value := 'auto';
    ASym.Sig := Word + ' ' + ASym.Name + ': ' + Value;
  end;

var
  N: Integer;
  Key: String;
  S: TLSym;
begin
  Toks := nil;
  SetLength(Toks, Length(AToks));
  Count := 0;
  for I := 0 to High(AToks) do
    if not (AToks[I].Kind in ['c', 'd']) then begin
      Toks[Count] := AToks[I];
      Inc(Count);
    end;
  Uses_ := nil;
  UseCount := 0;
  SetLength(Uses_, 16);
  for I := 0 to Count - 1 do
    if (Toks[I].Low = 'use') and not LangIsDependency(Toks, I) then begin
      if UseCount = Length(Uses_) then
        SetLength(Uses_, UseCount * 2);
      Uses_[UseCount] := I;
      Inc(UseCount);
    end;
  Owners := nil;
  Types := nil;
  Stack := nil;
  SetLength(Owners, ASyms.Count);
  SetLength(Types, ASyms.Count);
  SetLength(Stack, ASyms.Count);
  TypeCount := 0;
  Depth := 0;
  for I := 0 to ASyms.Count - 1 do begin
    S := TLSym(ASyms[I]);
    while (Depth > 0) and (TLSym(ASyms[Stack[Depth - 1]]).EndLine < S.Line) do
      Dec(Depth);
    Owners[I] := -1;
    for N := Depth - 1 downto 0 do
      if TLSym(ASyms[Stack[N]]).Name = S.Parent then begin
        Owners[I] := Stack[N];
        break;
      end;
    if S.IsFunc then begin
      Stack[Depth] := I;
      Inc(Depth);
    end;
    if S.IsType then begin
      Types[TypeCount] := I;
      Inc(TypeCount);
    end;
  end;
  Names := TLangList.Create;
  Cache := TLangList.Create;
  try
    Cache.Sorted := True;
    Names.Sorted := True;
    for I := 0 to ASyms.Count - 1 do begin
      S := TLSym(ASyms[I]);
      Key := UTF8Encode(LowerCase(S.Name));
      if not Names.Find(Key, N) then
        N := Names.AddObject(Key, TList.Create);
      TList(Names.Objects[N]).Add(Pointer(I));
    end;
    for I := 0 to ASyms.Count - 1 do begin
      S := TLSym(ASyms[I]);
      if ((S.Kind = 'var') or (S.Kind = 'const')) and ((ALine < 0) or (Owners[I] < 0) or
        ((TLSym(ASyms[Owners[I]]).Line <= ALine) and (TLSym(ASyms[Owners[I]]).EndLine >= ALine))) then
        if (Copy(S.Sig, 1, 4) <> 'use ') and (Trim(S.TypeName) = '') then
          TypeOf(S, 0);
      if (S.Kind = 'param') and (Trim(S.TypeName) = '') then
        S.Sig := S.Name + ': auto';
    end;
  finally
    for I := 0 to Names.Count - 1 do
      Names.Objects[I].Free;
    Names.Free;
    for I := 0 to Cache.Count - 1 do
      Cache.Objects[I].Free;
    Cache.Free;
  end;
end;

function LangFieldPart(const ALine: String; AIndex: Integer): UnicodeString;
var
  Parts: TStringArray;
begin
  Parts := SplitString(ALine, '|');
  if AIndex < Length(Parts) then
    Result := TopazUTF8Decode(Parts[AIndex])
  else
    Result := '';
end;

function LangFieldSignature(const ALine: String): UnicodeString;
begin
  Result := LangFieldPart(ALine, 0) + ': ' + LangFieldPart(ALine, 1);
  if LangFieldPart(ALine, 2) <> '' then
    Result := Result + ' := ' + LangFieldPart(ALine, 2);
end;

function LangTypeCategory(const AName: UnicodeString): Char;
var
  Padded: UnicodeString;
begin
  Padded := ' ' + LowerCase(AName) + ' ';
  Result := #0;
  if Pos(' ', AName) > 0 then
    exit;
  if Pos(Padded, ' tinyinteger tinynatural smallinteger smallnatural integer natural longinteger longnatural ') > 0 then
    Result := 'i'
  else if Pos(Padded, ' single double currency ') > 0 then
    Result := 'f'
  else if Pos(Padded, ' string unicodestring ansistring widestring rawbytestring ') > 0 then
    Result := 's'
  else if Pos(Padded, ' char widechar unicodechar ') > 0 then
    Result := 'c'
  else if Padded = ' boolean ' then
    Result := 'b';
end;

function LangCategoryName(ACategory: Char): UnicodeString;
begin
  case ACategory of
    'i': Result := 'Integer';
    'f': Result := 'Double';
    's': Result := 'String';
    'c': Result := 'Char';
    'b': Result := 'Boolean';
  else
    Result := '';
  end;
end;

function LangLiteralCategory(const AToken: TLTok): Char;
var
  Body: UnicodeString;
begin
  Result := #0;
  if AToken.Kind = 'n' then begin
    if (AToken.Text = '') or not (AToken.Text[1] in ['0'..'9', '$', '.']) then
      exit;
    if AToken.Text[1] = '$' then
      exit('i');
    if (Pos('.', AToken.Text) > 0) or ((Pos('e', AToken.Low) > 0) and (Pos('0x', AToken.Low) = 0)) then
      exit('f');
    exit('i');
  end;
  if AToken.Kind = 's' then begin
    if AToken.Raw = stkEnhancedString then
      exit('s');
    Body := AToken.Text;
    if (Body <> '') and (Body[1] = '#') then
      exit('c');
    if Length(Body) = 3 then
      exit('c');
    exit('s');
  end;
  if (AToken.Low = 'true') or (AToken.Low = 'false') then
    Result := 'b';
end;

function LangMismatch(ATarget, AValue: Char): Boolean;
begin
  Result := (ATarget <> #0) and (AValue <> #0) and (ATarget <> AValue) and
    not ((ATarget = 'f') and (AValue = 'i')) and not ((ATarget = 's') and (AValue = 'c'));
end;

procedure LangCheck(AVM: TTopazXVirtualMachine; const AToks: TLToks; ACount: SizeInt; ASyms: TList;
  AOut: TStringList);
const
  Contextual: UnicodeString = ' overload override virtual reintroduce final sealed strict published protected readonly ' + 'await new super inherited otherwise default on with out step downto to core self result value nil true false ' + 'enum extension repeatable specialize globalthreadindex ';
  Declarators: UnicodeString = ' var const method function constructor destructor property event get set operator type as ' + 'generator feature component use label module package ';
  Builtins: UnicodeString = ' native kernel varargs mapargs external inline deprecated experimental platform message assembly ';
  Headers: UnicodeString = ' function method constructor destructor operator generator event task ';
var
  Declared, Spots, Members, Wild, Index_, TypeNames: TStringList;
  Blind: Boolean;
  I, J: SizeInt;
  Index: Integer;
  S: TLSym;
  Name, Before: UnicodeString;

  function At(AIndex: SizeInt): UnicodeString;
  begin
    if (AIndex >= 0) and (AIndex < ACount) then
      Result := AToks[AIndex].Low
    else
      Result := '';
  end;

  function Named(const ALow: UnicodeString): TList;
  var
    K: Integer;
  begin
    if Index_.Find(UTF8Encode(ALow), K) then
      Result := TList(Index_.Objects[K])
    else
      Result := nil;
  end;

  function IsTypeName(const AName: UnicodeString): Boolean;
  var
    K: Integer;
  begin
    Result := TypeNames.Find(UTF8Encode(LowerCase(AName)), K);
  end;

  procedure BuildIndex;
  var
    K: SizeInt;
    N: Integer;
    V: TLSym;
    Key: String;
  begin
    for K := 0 to ASyms.Count - 1 do begin
      V := TLSym(ASyms[K]);
      Key := UTF8Encode(LowerCase(V.Name));
      if not Index_.Find(Key, N) then
        N := Index_.AddObject(Key, TList.Create);
      TList(Index_.Objects[N]).Add(Pointer(K));
      if V.IsType then
        TypeNames.Add(Key);
    end;
  end;

  function IsWord(const AList, AWord: UnicodeString): Boolean;
  begin
    Result := (AWord <> '') and (Pos(' ' + AWord + ' ', AList) > 0);
  end;

  function IsName(AIndex: SizeInt): Boolean;
  begin
    Result := (AIndex >= 0) and (AIndex < ACount) and (AToks[AIndex].Kind = 'i');
  end;

  function Spot(ALine, ACol: Integer): String;
  begin
    Result := IntToStr(ALine) + ':' + IntToStr(ACol);
  end;

  procedure Declare(const AName: UnicodeString);
  begin
    Declared.Add(UTF8Encode(LowerCase(AName)));
  end;

  procedure Report(const ATok: TLTok; ALength: Integer; const ASeverity, AMessage: UnicodeString);
  begin
    if AOut.Count < 300 then
      AOut.AddObject(UTF8Encode(LangLintText(ATok.Line, ATok.Col, ALength, ASeverity, AMessage)),
        TObject(PtrInt(ATok.Line * 4 + Ord(ASeverity = 'warning'))));
  end;

  procedure DeclareHeader(AIndex: SizeInt);
  var
    K, Level: SizeInt;
    Prev, Next: UnicodeString;
  begin
    K := AIndex + 1;
    if At(AIndex) = 'operator' then begin
      while (K < ACount) and (At(K) <> '(') and (AToks[K].Line = AToks[AIndex].Line) do
        Inc(K);
    end else
      while IsName(K) or (At(K) = '.') do
        Inc(K);
    if At(K) = '<' then begin
      while (K < ACount) and (At(K) <> '>') do begin
        if IsName(K) then
          Declare(AToks[K].Text);
        Inc(K);
      end;
      Inc(K);
    end;
    if At(K) <> '(' then
      exit;
    Level := 0;
    while K < ACount do begin
      if At(K) = '(' then
        Inc(Level)
      else if At(K) = ')' then
        Dec(Level)
      else if IsName(K) then begin
        Prev := At(K - 1);
        Next := At(K + 1);
        if ((Prev = '(') or (Prev = ',') or (Prev = ';') or (Prev = 'ref') or (Prev = 'const') or
          (Prev = 'var') or (Prev = ']') or (Prev = 'varargs') or (Prev = 'mapargs')) and
          ((Next = ',') or (Next = ':') or (Next = ')') or (Next = ';') or (Next = ':=') or (Next = '=')) then
          Declare(AToks[K].Text);
      end;
      if Level <= 0 then
        break;
      Inc(K);
    end;
  end;

  procedure DeclareTokens;
  var
    K, N, Stop: SizeInt;
    Path: UnicodeString;
  begin
    K := 0;
    while K < ACount do begin
      if (AToks[K].Low = 'use') and not LangIsDependency(AToks, K) then begin
        N := LangUseStart(AToks, K);
        Path := '';
        while IsName(N) or (At(N) = '.') do begin
          Path := Path + AToks[N].Text;
          if IsName(N) then
            Declare(AToks[N].Text);
          Inc(N);
        end;
        Stop := N;
        while (Stop < ACount) and (At(Stop) <> ';') do begin
          if IsName(Stop) then
            Declare(AToks[Stop].Text);
          if At(Stop) = '*' then
            Wild.Add(UTF8Encode(Path));
          Spots.Add(Spot(AToks[Stop].Line, AToks[Stop].Col));
          Inc(Stop);
        end;
        K := Stop;
      end else if AToks[K].Low = 'for' then begin
        N := K + 1;
        if At(N) = 'var' then
          Inc(N);
        while IsName(N) or (At(N) = ',') or (At(N) = '(') or (At(N) = ')') do begin
          if IsName(N) then
            Declare(AToks[N].Text);
          Inc(N);
        end;
      end else if ((AToks[K].Low = 'var') or (AToks[K].Low = 'const')) and IsName(K + 1) and
        not ((At(K - 1) = 'public') or (At(K - 1) = 'private') or (At(K - 1) = 'protected') or
        (At(K - 1) = 'published') or (At(K - 1) = 'static')) then begin
        N := K + 1;
        while IsName(N) do begin
          Declare(AToks[N].Text);
          if At(N + 1) <> ',' then
            break;
          Inc(N, 2);
        end;
        Stop := 0;
        while (N < ACount) and (At(N) <> ';') and (At(N) <> 'begin') do begin
          if (At(N) = '(') or (At(N) = '[') or (At(N) = '#[') then
            Inc(Stop)
          else if (At(N) = ')') or (At(N) = ']') then
            Dec(Stop)
          else if (Stop = 0) and (At(N) = ',') and IsName(N + 1) and
            ((At(N + 2) = ',') or (At(N + 2) = ':')) then
            Declare(AToks[N + 1].Text);
          if Stop < 0 then
            break;
          Inc(N);
        end;
      end else if ((AToks[K].Low = 'var') or (AToks[K].Low = 'const')) and (At(K + 1) = '(') then begin
        N := K + 2;
        while (N < ACount) and (At(N) <> ')') do begin
          if IsName(N) then
            Declare(AToks[N].Text);
          Inc(N);
        end;
      end else if ((AToks[K].Low = 'as') or (AToks[K].Low = 'on')) and IsName(K + 1) then
        Declare(AToks[K + 1].Text)
      else if IsWord(Headers, AToks[K].Low) then
        DeclareHeader(K)
      else if IsName(K) and ((At(K + 1) = '=') or (At(K + 1) = '<')) and
        ((At(K - 1) = 'type') or (K = 0) or (AToks[K - 1].Line < AToks[K].Line)) then begin
        Declare(AToks[K].Text);
        if At(K + 1) = '<' then begin
          N := K + 2;
          while (N < ACount) and (At(N) <> '>') and (AToks[N].Line = AToks[K].Line) do begin
            if IsName(N) then
              Declare(AToks[N].Text);
            Inc(N);
          end;
        end;
      end;
      Inc(K);
    end;
  end;

  function InWildcard(const AName: UnicodeString): Boolean;
  var
    K: SizeInt;
    Module: TTopazXModule;
    Found: TTopazXAnyVariable;
  begin
    Result := False;
    for K := 0 to Wild.Count - 1 do begin
      Module := AVM.Modules.Find(Hash(TopazUpperCase(TopazUTF8Decode(Wild[K]))));
      if Module = nil then
        continue;
      if Module.Types.Find(Hash(TopazUpperCase(AName))) <> nil then
        exit(True);
      if Module.Globals.FindOnly(Hash(TopazUpperCase(AName)), Found) then
        exit(True);
    end;
  end;

  function IsGlobal(const AName: UnicodeString): Boolean;
  var
    Found: TTopazXAnyVariable;
  begin
    Result := AVM.HasGlobalType(Hash(TopazUpperCase(AName))) or
      AVM.GlobalVarConst.FindOnly(Hash(TopazUpperCase(AName)), Found) or
      (LangTypeCategory(AName) <> #0) or
      IsWord(' auto array map bytes attribute exception generator task object pointer cstring cwidestring ',
      LowerCase(AName));
  end;

  function TokenOf(ALine, ACol: Integer): SizeInt;
  var
    Lo, Hi, Mid: SizeInt;
  begin
    Lo := 0;
    Hi := ACount;
    while Lo < Hi do begin
      Mid := (Lo + Hi) div 2;
      if (AToks[Mid].Line < ALine) or ((AToks[Mid].Line = ALine) and (AToks[Mid].Col < ACol)) then
        Lo := Mid + 1
      else
        Hi := Mid;
    end;
    if (Lo < ACount) and (AToks[Lo].Line = ALine) and (AToks[Lo].Col = ACol) then
      Result := Lo
    else
      Result := -1;
  end;

  function SymCategory(ASym: TLSym): Char;
  var
    K: SizeInt;
  begin
    if ASym.Inferred then
      Result := #0
    else
      Result := LangTypeCategory(Trim(ASym.TypeName));
    if (Result <> #0) and IsTypeName(Trim(ASym.TypeName)) then
      exit(#0);
    if (Result <> #0) or ((ASym.TypeName <> '') and not ASym.Inferred) or (ASym.Kind = 'param') then
      exit;
    K := TokenOf(ASym.Line, ASym.Col);
    if (K >= 0) and (At(K + 1) = ':=') and (K + 2 < ACount) and ((At(K + 3) = ';') or (At(K + 3) = '')) then
      Result := LangLiteralCategory(AToks[K + 2]);
    if (Result = 'c') and (ASym.Kind = 'var') then
      Result := 's';
  end;

  function Visible(const AName: UnicodeString; ALine: Integer): TLSym;
  var
    K, N, Q: SizeInt;
    V, F: TLSym;
    Best: Integer;
    Same: TList;
  begin
    Result := nil;
    Best := -1;
    Same := Named(LowerCase(AName));
    if Same = nil then
      exit;
    for Q := 0 to Same.Count - 1 do begin
      K := PtrInt(Same[Q]);
      V := TLSym(ASyms[K]);
      if not ((V.Kind = 'var') or (V.Kind = 'const') or (V.Kind = 'param')) or (V.Line > ALine) then
        continue;
      if V.Parent = '' then begin
        if Best < 0 then begin
          Result := V;
          Best := 0;
        end;
        continue;
      end;
      for N := K - 1 downto 0 do begin
        F := TLSym(ASyms[N]);
        if F.IsFunc and (F.Name = V.Parent) and (F.Line <= V.Line) and (F.EndLine >= V.Line) then begin
          if (F.EndLine >= ALine) and (F.Line >= Best) then begin
            Result := V;
            Best := F.Line;
          end;
          break;
        end;
      end;
    end;
  end;

  function ValueCategory(AIndex: SizeInt; out ALast: SizeInt): Char;
  var
    V: TLSym;
  begin
    Result := #0;
    ALast := AIndex;
    if (AIndex < 0) or (AIndex >= ACount) then
      exit;
    if (At(AIndex) = '-') and (AIndex + 1 < ACount) and (AToks[AIndex + 1].Kind = 'n') then begin
      ALast := AIndex + 1;
      exit(LangLiteralCategory(AToks[ALast]));
    end;
    Result := LangLiteralCategory(AToks[AIndex]);
    if (Result <> #0) or not IsName(AIndex) or (AToks[AIndex].Raw <> stkIdentifier) then
      exit;
    V := Visible(AToks[AIndex].Text, AToks[AIndex].Line);
    if V <> nil then
      Result := SymCategory(V);
    if Result = 'c' then
      Result := #0;
  end;

  procedure CheckValue(const AName: UnicodeString; ATarget: Char; AValue: SizeInt);
  var
    Got: Char;
    Last: SizeInt;
  begin
    if ATarget = #0 then
      exit;
    Got := ValueCategory(AValue, Last);
    if not LangMismatch(ATarget, Got) then
      exit;
    if not ((At(Last + 1) = ';') or (At(Last + 1) = 'end') or (At(Last + 1) = 'else') or
      (At(Last + 1) = '')) then
      exit;
    Report(AToks[AValue], AToks[Last].EndCol - AToks[AValue].Col + 1, 'warning',
      LangTextArgs('editor.diag.assignType', [AName, LangCategoryName(ATarget), LangCategoryName(Got)]));
  end;

  procedure CheckCall(AIndex: SizeInt);
  var
    K, Found, Level, Arg, First, Last: SizeInt;
    Func, P: TLSym;
    Params, Same: TList;
    Want, Got: Char;
  begin
    Same := Named(AToks[AIndex].Low);
    if (Same = nil) or (Same.Count <> 1) then
      exit;
    Found := PtrInt(Same[0]);
    Func := TLSym(ASyms[Found]);
    if not Func.IsFunc or (Func.Kind <> 'function') then
      exit;
    Params := TList.Create;
    try
      K := Found + 1;
      while (K < ASyms.Count) and (TLSym(ASyms[K]).Kind = 'param') and
        (TLSym(ASyms[K]).Parent = Func.Name) do begin
        Params.Add(ASyms[K]);
        Inc(K);
      end;
      Level := 0;
      Arg := 0;
      First := AIndex + 2;
      K := AIndex + 1;
      while K < ACount do begin
        if (At(K) = '(') or (At(K) = '[') or (At(K) = '#[') or (At(K) = '[|') then
          Inc(Level)
        else if (At(K) = ')') or (At(K) = ']') or (At(K) = '|]') then
          Dec(Level);
        if (Level = 0) or ((Level = 1) and (At(K) = ',')) then begin
          if (Arg < Params.Count) and (K > First) then begin
            P := TLSym(Params[Arg]);
            Want := SymCategory(P);
            if Want <> #0 then begin
              Got := ValueCategory(First, Last);
              if (Last = K - 1) and LangMismatch(Want, Got) then
                Report(AToks[First], AToks[Last].EndCol - AToks[First].Col + 1, 'error',
                  LangTextArgs('editor.diag.argType', [P.Name, LangCategoryName(Want),
                  LangCategoryName(Got)]));
            end;
          end;
          Inc(Arg);
          First := K + 1;
          if Level = 0 then
            break;
        end;
        Inc(K);
      end;
    finally
      Params.Free;
    end;
  end;

  function Listed(AIndex: SizeInt): Boolean;
  var
    N: SizeInt;
  begin
    N := AIndex;
    while (At(N + 1) = ',') and IsName(N + 2) do
      Inc(N, 2);
    Result := (At(N + 1) = ':') or ((At(N + 1) = ')') and (At(N + 2) = ':'));
  end;

  function NamedArgument(AIndex: SizeInt): Boolean;
  begin
    Result := (At(AIndex + 1) = ':=') and ((At(AIndex - 1) = '(') or (At(AIndex - 1) = ','));
  end;

  procedure CheckAttributes;
  var
    K, N, Q, Level, Cached: SizeInt;
    Cache: TStringList;
    Fields: TStringList;
    Module: UnicodeString;
    Found, Known: Boolean;
    Want, Got: Char;
  begin
    Cache := TStringList.Create;
    try
      for K := 0 to ACount - 3 do begin
        if (At(K) <> '@') or not IsName(K + 1) or (At(K + 2) <> '(') then
          continue;
        Cached := Cache.IndexOf(UTF8Encode(At(K + 1)));
        if Cached < 0 then begin
          Fields := TStringList.Create;
          if not LangAttributeFields(AVM, AToks, ASyms, AToks[K + 1].Text, Fields, Module) then
            FreeAndNil(Fields);
          Cached := Cache.AddObject(UTF8Encode(At(K + 1)), Fields);
        end;
        Fields := TStringList(Cache.Objects[Cached]);
        if Fields = nil then
          continue;
        Level := 0;
        N := K + 2;
        while N < ACount do begin
          if (At(N) = '(') or (At(N) = '[') or (At(N) = '#[') then
            Inc(Level)
          else if (At(N) = ')') or (At(N) = ']') then
            Dec(Level)
          else if (Level = 1) and IsName(N) and NamedArgument(N) then begin
            Known := False;
            for Q := 0 to Fields.Count - 1 do
              if SameText(LangFieldPart(Fields[Q], 0), AToks[N].Text) then begin
                Known := True;
                Want := LangTypeCategory(LangFieldPart(Fields[Q], 1));
                if (N + 2 < ACount) and ((At(N + 3) = ',') or (At(N + 3) = ')')) then begin
                  Got := LangLiteralCategory(AToks[N + 2]);
                  if LangMismatch(Want, Got) then
                    Report(AToks[N + 2], AToks[N + 2].EndCol - AToks[N + 2].Col + 1, 'error',
                      LangTextArgs('editor.diag.assignType', [AToks[N].Text, LangCategoryName(Want),
                      LangCategoryName(Got)]));
                end;
                break;
              end;
            if not Known then
              Report(AToks[N], Length(AToks[N].Text), 'error',
                LangTextArgs('editor.diag.unknownField', [AToks[K + 1].Text, AToks[N].Text]));
          end;
          if Level = 0 then
            break;
          Inc(N);
        end;
      end;
    finally
      for K := 0 to Cache.Count - 1 do
        Cache.Objects[K].Free;
      Cache.Free;
    end;
  end;

  procedure CheckImports;
  var
    K, N, First, Q: SizeInt;
    Path, Wanted, Form, Notice: UnicodeString;
    Module: TTopazXModule;
    Found: TTopazXAnyVariable;
    Names: TStringList;
    FileName, Packages: String;
    Core, Missing, Valid, Elsewhere: Boolean;
  const
    PackageMessage: array[Boolean] of UnicodeString = ('editor.diag.moduleNotFound',
      'editor.diag.packageNotFound');
  begin
    Packages := UTF8Encode(UnicodeString(AVM.Packages.Path));
    Elsewhere := LangPlatformNotice(LangCacheRegions) <> '';
    K := 0;
    while K < ACount do begin
      if (AToks[K].Low <> 'use') or LangIsDependency(AToks, K) or not IsName(K + 1) then begin
        Inc(K);
        continue;
      end;
      N := LangUseStart(AToks, K);
      Form := '';
      if N = K + 2 then
        Form := AToks[K + 1].Low;
      repeat
        First := N;
        Path := '';
        while (N < ACount) and (IsName(N) or (At(N) = '.')) do begin
          Path := Path + AToks[N].Text;
          Inc(N);
          if At(N) <> '.' then
            if At(N - 1) <> '.' then
              break;
        end;
        if (At(N) <> '(') and (At(N) <> ';') and (At(N) <> ',') then
          break;
        Core := SameText(Copy(Path, 1, 5), 'core.');
        Module := AVM.Modules.Find(Hash(TopazUpperCase(Path)));
        Names := nil;
        FileName := '';
        Missing := False;
        if Core then
          Missing := Module = nil
        else if Form = 'module' then begin
          if LangModuleFile(AVM, Path, FileName) then begin
            Names := TLangList.Create;
            Names.Sorted := True;
            Names.Duplicates := dupIgnore;
            LangDeclaredNames(FileName, Names);
          end else
            Missing := (LangDocDir <> '') and (Module = nil);
        end else if Form = 'package' then begin
          if (Packages <> '') and DirectoryExists(Packages) and (At(N) <> '(') then
            Missing := not (SameText(Path, 'core') or LangPackageDir(AVM, Path, FileName) or
              (LangDocDir <> '') and DirectoryExists(LangDocDir + UTF8Encode(Path)));
          if (N < ACount) and (AToks[N].Low = 'in') then
            Missing := False;
        end else if (Form = '') and (Pos('.', Path) > 0) and (Packages <> '') and
          DirectoryExists(Packages) then begin
          if LangModuleFile(AVM, Path, FileName) then begin
            Names := TLangList.Create;
            Names.Sorted := True;
            Names.Duplicates := dupIgnore;
            LangDeclaredNames(FileName, Names);
          end else
            Missing := Module = nil;
        end;
        if Missing then
          Report(AToks[First], AToks[N - 1].Col + Length(AToks[N - 1].Text) - AToks[First].Col, 'error',
            LangTextArgs(PackageMessage[Form = 'package'], [Path]));
        if (Names <> nil) and not Elsewhere then begin
          Notice := LangFileNotice(FileName);
          if Notice <> '' then
            Report(AToks[First], AToks[N - 1].Col + Length(AToks[N - 1].Text) - AToks[First].Col, 'error',
              Notice);
        end;
        if At(N) = '(' then begin
          Inc(N);
          while (N < ACount) and (At(N) <> ')') and (At(N) <> ';') do begin
            if IsName(N) and (At(N - 1) <> 'as') and (At(N) <> 'as') then begin
              Wanted := AToks[N].Text;
              Valid := True;
              if not Missing then begin
                if Names <> nil then
                  Valid := Names.Find(UTF8Encode(AToks[N].Low), Index)
                else if Core and (Module <> nil) then
                  Valid := Module.Globals.FindOnly(Hash(TopazUpperCase(Wanted)), Found) or
                    (Module.Types.Find(Hash(TopazUpperCase(Wanted))) <> nil);
              end;
              if not Valid then
                Report(AToks[N], Length(Wanted), 'error', LangTextArgs('editor.diag.importName',
                  [Path, Wanted]));
            end;
            Inc(N);
          end;
          Inc(N);
        end;
        Names.Free;
        if At(N) <> ',' then
          break;
        Inc(N);
      until N >= ACount;
      K := N;
    end;
  end;

  procedure CheckTypes;
  var
    K, N: SizeInt;
    V, Fn, Holder: TLSym;
    Prev: UnicodeString;
    Q: SizeInt;
  begin
    for Q := 0 to ASyms.Count - 1 do begin
      V := TLSym(ASyms[Q]);
      if not ((V.Kind = 'var') or (V.Kind = 'const')) or V.Inferred or
        (LangTypeCategory(Trim(V.TypeName)) = #0) then
        continue;
      K := TokenOf(V.Line, V.Col);
      if K < 0 then
        continue;
      N := K + 1;
      while (N < ACount) and (At(N) <> ':=') and (At(N) <> ';') and (AToks[N].Line = V.Line) do
        Inc(N);
      if At(N) = ':=' then
        CheckValue(V.Name, SymCategory(V), N + 1);
    end;
    for K := 0 to ACount - 2 do begin
      if (At(K + 1) = '(') and IsName(K) and (AToks[K].Raw = stkIdentifier) and (At(K - 1) <> '.') and
        not IsWord(Declarators, At(K - 1)) then
        CheckCall(K);
      if At(K + 1) <> ':=' then
        continue;
      Prev := At(K - 1);
      if not ((K = 0) or (Prev = ';') or (Prev = 'begin') or (Prev = 'then') or (Prev = 'else') or
        (Prev = 'do') or (Prev = 'try') or (Prev = 'repeat') or ((Prev <> '.') and
        (AToks[K - 1].Line < AToks[K].Line)) or ((Prev = '.') and (At(K - 2) = 'self'))) then
        continue;
      if At(K) = 'result' then begin
        Fn := LangInnermost(ASyms, AToks[K].Line, True);
        if (Fn <> nil) and (Fn.Name <> 'New') then
          CheckValue('Result', LangTypeCategory(Trim(Fn.TypeName)), K + 2);
      end else if Prev = '.' then begin
        Holder := nil;
        for N := 0 to ASyms.Count - 1 do begin
          V := TLSym(ASyms[N]);
          if V.IsType and (V.Line <= AToks[K].Line) and (V.EndLine >= AToks[K].Line) then
            Holder := V;
        end;
        if (Holder = nil) or (Named(At(K)) = nil) then
          continue;
        for N := 0 to Named(At(K)).Count - 1 do begin
          V := TLSym(ASyms[PtrInt(Named(At(K))[N])]);
          if (V.Kind = 'var') and (V.Parent = Holder.Name) then begin
            CheckValue(V.Name, SymCategory(V), K + 2);
            break;
          end;
        end;
      end else if IsName(K) and (AToks[K].Raw = stkIdentifier) then begin
        V := Visible(AToks[K].Text, AToks[K].Line);
        if (V <> nil) and not ((V.Line = AToks[K].Line) and (V.Col = AToks[K].Col)) then
          CheckValue(V.Name, SymCategory(V), K + 2);
      end;
    end;
  end;

begin
  Declared := TLangList.Create;
  Spots := TLangList.Create;
  Members := TLangList.Create;
  Wild := TStringList.Create;
  Index_ := TLangList.Create;
  TypeNames := TLangList.Create;
  try
    Index_.Sorted := True;
    TypeNames.Sorted := True;
    TypeNames.Duplicates := dupIgnore;
    BuildIndex;
    Declared.Sorted := True;
    Declared.Duplicates := dupIgnore;
    Spots.Sorted := True;
    Spots.Duplicates := dupIgnore;
    Members.Sorted := True;
    Members.Duplicates := dupIgnore;
    for I := 0 to ASyms.Count - 1 do begin
      S := TLSym(ASyms[I]);
      Spots.Add(Spot(S.Line, S.Col));
      if (S.Kind = 'enummember') or (not S.IsType and (S.Parent <> '') and (S.Kind <> 'param') and
        IsTypeName(S.Parent)) then
        Members.Add(UTF8Encode(LowerCase(S.Name)))
      else
        Declare(S.Name);
    end;
    DeclareTokens;
    Blind := False;
    for I := 0 to Wild.Count - 1 do
      if AVM.Modules.Find(Hash(TopazUpperCase(TopazUTF8Decode(Wild[I])))) = nil then
        Blind := True;
    if not Blind then begin
      J := -1;
      for I := 0 to ACount - 1 do begin
        if (AToks[I].Text = '|') and ((I = 0) or (AToks[I - 1].Line < AToks[I].Line)) then
          J := AToks[I].Line;
        if (AToks[I].Line = J) or (AToks[I].Kind <> 'i') or (AToks[I].Raw <> stkIdentifier) then
          continue;
        Name := AToks[I].Text;
        if (Name = '') or not ((Name[1] in ['A'..'Z', 'a'..'z', '_']) or (Ord(Name[1]) > 191)) then
          continue;
        Before := At(I - 1);
        if (Before = '.') or (Before = '?.') or Listed(I) or NamedArgument(I) or
          IsWord(Declarators, Before) or IsWord(Contextual, AToks[I].Low) then
          continue;
        if (Before = '@') and IsWord(Builtins, AToks[I].Low) then
          continue;
        if (Before = ':') and Members.Find(UTF8Encode(AToks[I].Low), Index) then
          continue;
        if (Before = '[') and ((I < 2) or (AToks[I - 2].Line < AToks[I].Line)) then
          continue;
        if Declared.Find(UTF8Encode(AToks[I].Low), Index) or Spots.Find(Spot(AToks[I].Line, AToks[I].Col),
          Index) then
          continue;
        if IsGlobal(Name) or InWildcard(Name) then
          continue;
        if Members.Find(UTF8Encode(AToks[I].Low), Index) then
          Report(AToks[I], Length(Name), 'error', LangTextArgs('editor.diag.unknownMember', [Name]))
        else
          Report(AToks[I], Length(Name), 'error', LangTextArgs('editor.diag.unknown', [Name]));
      end;
    end;
    CheckTypes;
    CheckAttributes;
    CheckImports;
  finally
    Declared.Free;
    Spots.Free;
    Members.Free;
    Wild.Free;
    for I := 0 to Index_.Count - 1 do
      Index_.Objects[I].Free;
    Index_.Free;
    TypeNames.Free;
  end;
end;

procedure LangLint(AVM: TTopazXVirtualMachine; const AText: UnicodeString; AOut: TStringList);
var
  All, Toks: TLToks;
  Syms: TList;
  Uses_, Texts: TStringList;
  I, J, N, Count, Level: SizeInt;
  Index: Integer;
  Sym, Func: TLSym;
  Word, Quoted: UnicodeString;

  procedure Report(ALine, ACol, ALength: Integer; const ASeverity, AMessage: UnicodeString);
  begin
    if AOut.Count < 200 then
      AOut.AddObject(UTF8Encode(LangLintText(ALine, ACol, ALength, ASeverity, AMessage)),
        TObject(PtrInt(ALine * 4 + 1 + Ord(ASeverity = 'hint'))));
  end;

  function At(AIndex: SizeInt): UnicodeString;
  begin
    if (AIndex >= 0) and (AIndex < Count) then
      Result := Toks[AIndex].Low
    else
      Result := '';
  end;

  function StartsStatement(AIndex: SizeInt): Boolean;
  var
    Before: UnicodeString;
  begin
    Before := At(AIndex - 1);
    Result := (AIndex = 0) or (Before = ';') or (Before = 'begin') or (Before = 'try') or
      (Before = 'finally') or (Before = 'repeat');
  end;

  function FirstOnLine(ALine: Integer): SizeInt;
  var
    Lo, Hi, Mid: SizeInt;
  begin
    Lo := 0;
    Hi := Count;
    while Lo < Hi do begin
      Mid := (Lo + Hi) div 2;
      if Toks[Mid].Line < ALine then
        Lo := Mid + 1
      else
        Hi := Mid;
    end;
    Result := Lo;
  end;

  function InText(const AName: UnicodeString): Boolean;
  var
    K: SizeInt;
  begin
    Result := False;
    for K := 0 to Texts.Count - 1 do
      if Pos(AName, TopazUTF8Decode(Texts[K])) > 0 then
        exit(True);
  end;

  function Declared(ASym: TLSym; const AWord: UnicodeString): Boolean;
  var
    K: SizeInt;
  begin
    K := FirstOnLine(ASym.Line);
    while (K < Count) and (Toks[K].Line = ASym.Line) do begin
      if Toks[K].Low = AWord then
        exit(True);
      Inc(K);
    end;
    Result := False;
  end;

  function Bodyless(AFunc: TLSym): Boolean;
  var
    K, Level: SizeInt;
  begin
    Result := False;
    K := FirstOnLine(AFunc.Line);
    while (K < Count) and (Toks[K].Line = AFunc.Line) and (Toks[K].Low <> LowerCase(AFunc.Name)) do
      Inc(K);
    Dec(K);
    while K >= 0 do begin
      if Toks[K].Kind in ['c', 'd'] then
        Dec(K)
      else if (At(K) = ')') or (At(K) = ']') then begin
        Level := 0;
        repeat
          if (At(K) = ')') or (At(K) = ']') then
            Inc(Level)
          else if (At(K) = '(') or (At(K) = '[') then
            Dec(Level);
          Dec(K);
        until (K < 0) or (Level = 0);
      end else if At(K - 1) = '@' then begin
        if (At(K) = 'external') or (At(K) = 'abstract') then
          exit(True);
        Dec(K, 2);
      end else if (At(K) = 'function') or (At(K) = 'method') or (At(K) = 'public') or (At(K) = 'private') or
        (At(K) = 'protected') or (At(K) = 'static') or (At(K) = 'async') then
        Dec(K)
      else
        break;
    end;
  end;

  procedure CheckLocal(ASym, AFunc: TLSym);
  var
    K, Reads, Assigned_: SizeInt;
    Name: UnicodeString;
    HasBody: Boolean;
  begin
    Name := LowerCase(ASym.Name);
    Reads := 0;
    Assigned_ := 0;
    HasBody := False;
    K := FirstOnLine(AFunc.Line);
    while (K < Count) and (Toks[K].Line <= AFunc.EndLine) do begin
      if (Toks[K].Line > AFunc.Line) and (Toks[K].Col > AFunc.Indent) then
        HasBody := True;
      if (Toks[K].Kind = 'i') and (Toks[K].Low = Name) and (At(K - 1) <> '.') and
        not ((Toks[K].Line = ASym.Line) and (Toks[K].Col = ASym.Col)) then begin
        if (At(K + 1) = ':=') and StartsStatement(K) then
          Inc(Assigned_)
        else
          Inc(Reads);
      end;
      Inc(K);
    end;
    if (Reads > 0) or not HasBody or InText(Name) or Bodyless(AFunc) then
      exit;
    if ASym.Kind = 'param' then begin
      if LangAsmParamUsed(All, AFunc.Line, Name) then
        exit;
      if (Assigned_ = 0) and (Name <> 'sender') and not Declared(AFunc, 'public') then
        Report(ASym.Line, ASym.Col, Length(ASym.Name), 'hint', LangTextArgs('editor.diag.unusedParam',
          [ASym.Name]));
    end else if Assigned_ = 0 then
      Report(ASym.Line, ASym.Col, Length(ASym.Name), 'warning', LangTextArgs('editor.diag.unusedVar',
        [ASym.Name]))
    else
      Report(ASym.Line, ASym.Col, Length(ASym.Name), 'warning', LangTextArgs('editor.diag.neverRead',
        [ASym.Name]));
  end;

begin
  All := LangLex(AText);
  SetLength(Toks, Length(All));
  Count := 0;
  Texts := TStringList.Create;
  Uses_ := TLangList.Create;
  Syms := nil;
  try
    for I := 0 to High(All) do
      if not (All[I].Kind in ['c', 'd']) then begin
        Toks[Count] := All[I];
        Inc(Count);
        if All[I].Kind = 's' then begin
          Quoted := All[I].Low;
          if Pos('{', Quoted) > 0 then
            Texts.Add(UTF8Encode(LowerCase(Quoted)));
        end;
      end;
    Uses_.Sorted := True;
    Uses_.Duplicates := dupIgnore;
    for I := 0 to Count - 1 do
      if Toks[I].Kind = 'i' then begin
        Uses_.Add(UTF8Encode(Toks[I].Low));
        if Uses_.Find(UTF8Encode(Toks[I].Low), Index) then
          Uses_.Objects[Index] := TObject(PtrInt(Uses_.Objects[Index]) + 1);
      end;
    Syms := LangSymbols(All);

    for I := 0 to Syms.Count - 1 do begin
      Sym := TLSym(Syms[I]);
      if (Sym.Kind = 'var') or (Sym.Kind = 'const') or (Sym.Kind = 'param') then begin
        Func := nil;
        for J := I - 1 downto 0 do
          if TLSym(Syms[J]).IsFunc and (TLSym(Syms[J]).Name = Sym.Parent) and
            (TLSym(Syms[J]).Line <= Sym.Line) and (TLSym(Syms[J]).EndLine >= Sym.Line) then begin
            Func := TLSym(Syms[J]);
            break;
          end;
        if Func <> nil then begin
          CheckLocal(Sym, Func);
          continue;
        end;
      end;
      if ((Sym.Kind = 'var') or (Sym.Kind = 'method')) and (Sym.Parent <> '') and
        Declared(Sym, 'private') then
        if Uses_.Find(UTF8Encode(LowerCase(Sym.Name)), Index) and (PtrInt(Uses_.Objects[Index]) = 1) and
          not InText(LowerCase(Sym.Name)) then begin
          if Sym.Kind = 'var' then
            Word := 'editor.diag.unusedField'
          else
            Word := 'editor.diag.unusedMethod';
          Report(Sym.Line, Sym.Col, Length(Sym.Name), 'warning', LangTextArgs(Word, [Sym.Name]));
        end;
    end;

    I := 0;
    while I < Count do begin
      if (Toks[I].Low = 'use') and StartsStatement(I) then begin
        Level := 0;
        J := I + 1;
        while (J < Count) and (Toks[J].Text <> ';') do begin
          if Toks[J].Text = '(' then
            Inc(Level)
          else if Toks[J].Text = ')' then
            Dec(Level)
          else if (Level > 0) and (Toks[J].Kind = 'i') and ((At(J - 1) = '(') or (At(J - 1) = ',')) then begin
            N := J;
            if At(J + 1) = 'as' then
              N := J + 2;
            if (N < Count) and Uses_.Find(UTF8Encode(Toks[N].Low), Index) then
              if PtrInt(Uses_.Objects[Index]) = 1 then
                Report(Toks[J].Line, Toks[J].Col, Length(Toks[J].Text), 'hint',
                  LangTextArgs('editor.diag.unusedImport', [Toks[N].Text]));
          end;
          Inc(J);
        end;
        I := J;
      end else if ((Toks[I].Low = 'exit') or (Toks[I].Low = 'break') or (Toks[I].Low = 'continue') or
        (Toks[I].Low = 'raise')) and StartsStatement(I) then begin
        Level := 0;
        J := I + 1;
        while J < Count do begin
          if (Toks[J].Text = '(') or (Toks[J].Text = '[') or (Toks[J].Text = '#[') then
            Inc(Level)
          else if (Toks[J].Text = ')') or (Toks[J].Text = ']') then
            Dec(Level)
          else if (Level = 0) and ((Toks[J].Text = ';') or (Toks[J].Low = 'end')) then
            break;
          Inc(J);
        end;
        if (J + 1 < Count) and (Toks[J].Text = ';') then begin
          N := J + 1;
          Word := Toks[N].Low;
          if (Toks[N].Line > Toks[J].Line) and (Toks[N].Col = Toks[I].Col) and (Word <> 'end') and
            (Word <> 'else') and (Word <> 'except') and (Word <> 'finally') and (Word <> 'until') and
            (Word <> 'function') and (Word <> 'method') and (Word <> 'public') and (Word <> 'private') and
            (Word <> 'protected') and (Word <> 'published') and (Word <> 'property') and
            (Word <> 'type') and (At(N + 1) <> ':') then
            Report(Toks[N].Line, Toks[N].Col, Length(Toks[N].Text), 'warning',
              LangTextArgs('editor.diag.unreachable', [Toks[I].Low]));
        end;
      end else if (Toks[I].Kind = 'i') and (At(I + 1) = ':=') and (At(I + 2) = Toks[I].Low) and
        (At(I + 3) = ';') and StartsStatement(I) then
        Report(Toks[I].Line, Toks[I].Col, Length(Toks[I].Text), 'warning',
          LangTextArgs('editor.diag.selfAssign', [Toks[I].Text]))
      else if ((Toks[I].Text = '=') or (Toks[I].Text = '<>')) and ((At(I + 1) = 'true') or
        (At(I + 1) = 'false')) then begin
        J := I - 1;
        while (J >= 0) and (Toks[J].Line = Toks[I].Line) do begin
          if (Toks[J].Low = 'if') or (Toks[J].Low = 'while') then begin
            Report(Toks[I].Line, Toks[I].Col, Toks[I + 1].Col + Length(Toks[I + 1].Text) - Toks[I].Col,
              'hint', LangText('editor.diag.boolCompare'));
            break;
          end;
          Dec(J);
        end;
      end;
      Inc(I);
    end;
    LangCheck(AVM, Toks, Count, Syms, AOut);
  finally
    if Syms <> nil then
      LangFreeSyms(Syms);
    Texts.Free;
    Uses_.Free;
  end;
end;

function LangCompareLint(AList: TStringList; A, B: Integer): Integer;
begin
  Result := PtrInt(AList.Objects[A]) - PtrInt(AList.Objects[B]);
  if Result = 0 then
    Result := CompareStr(AList[A], AList[B]);
end;

function LangRecoverable(const ALine: UnicodeString): Boolean;
var
  Padded: UnicodeString;
  I: SizeInt;
begin
  Padded := ' ' + LowerCase(ALine) + ' ';
  for I := 1 to Length(Padded) do
    if not LangIsIdent(Padded[I]) then
      Padded[I] := ' ';
  Result := (Pos(' begin ', Padded) = 0) and (Pos(' end ', Padded) = 0) and (Pos(' try ', Padded) = 0) and
    (Pos(' case ', Padded) = 0) and (Pos(' repeat ', Padded) = 0) and (Pos(' record ', Padded) = 0) and
    (Pos(' component ', Padded) = 0) and (Pos(' function ', Padded) = 0) and (Pos(' method ', Padded) = 0);
end;

function LangUseLine(const AClean, AFailed: UnicodeString; out ACol, ASpan: SizeInt): SizeInt;
var
  Lines: TStringList;
  I, Q, From: SizeInt;
  Line, Name, Wanted: UnicodeString;
  Seen: Boolean;
begin
  Result := 0;
  ACol := 0;
  ASpan := 1;
  Seen := False;
  Wanted := UnicodeStringReplace(LowerCase(AFailed), '\', '/', [rfReplaceAll]);
  Lines := TStringList.Create;
  try
    Lines.Text := UTF8Encode(AClean);
    for I := 0 to Lines.Count - 1 do begin
      Line := TopazUTF8Decode(Lines[I]);
      if LowerCase(Copy(TrimLeft(Line), 1, 4)) <> 'use ' then
        continue;
      From := Pos(UnicodeString('use '), LowerCase(Line)) + 4;
      Q := From;
      while (Q <= Length(Line)) and (LangIsIdent(Line[Q]) or (Line[Q] = '.')) do
        Inc(Q);
      Name := UnicodeStringReplace(LowerCase(Copy(Line, From, Q - From)), '.', '/', [rfReplaceAll]);
      if (Name = '') or (Copy(Name, 1, 5) = 'core/') then
        continue;
      if not Seen or (Pos(Name + '.tpz', Wanted) > 0) then begin
        Result := I;
        ACol := From - 1;
        ASpan := Q - From;
        Seen := True;
        if Pos(Name + '.tpz', Wanted) > 0 then
          break;
      end;
    end;
  finally
    Lines.Free;
  end;
end;

procedure LangParseErrors(AProject: TTopazASTProject; const AText, APath: UnicodeString; AFound: TStringList);
var
  Module: TTopazASTModule;
  Diagnostics: TTopazASTDiagnostics;
  Line, Col, Span, LastError, Errors, LineStart, LineStop: SizeInt;
  I: Integer;
  Source, Clean, Message_, Failed: UnicodeString;
  Regions: TLRegions;
  Defines: TLDefines;
  Refs: TLRefs;
  Foreign: Boolean;
begin
  Regions := nil;
  Defines := nil;
  Refs := nil;
  Clean := LangPreprocess(AText, Regions, Defines, Refs);
  Foreign := False;
  for I := 0 to High(Regions) do
    if (Regions[I].Kind = 20) and (Regions[I].Note = 5) then begin
      AFound.AddObject(UTF8Encode(LangLintText(Regions[I].Line, Regions[I].Col,
        Regions[I].EndCol - Regions[I].Col, 'warning', LangTextArgs('editor.diag.otherPlatform',
        [Regions[I].Expands]))), TObject(PtrInt(Regions[I].Line * 4)));
      Foreign := True;
    end;
  if Foreign then
    exit;
  Source := AText;
  UniqueString(Source);
  LastError := -1;
  for Errors := 1 to 8 do begin
    try
      Module := TTopazASTModule.Load(AProject, APath, Source);
      try
        Diagnostics := Module.DiagnosticSnapshot;
      finally
        Module.Free;
      end;
    except
      on E: ETopazError do begin
        Failed := '';
        if E is ETopazSyntaxError then
          Failed := ETopazSyntaxError(E).StartPos.FileName;
        Message_ := E.ToString;
        I := Pos(#10, Message_);
        if I > 0 then
          Message_ := TrimRight(Copy(Message_, 1, I - 1));
        Line := LangUseLine(Clean, Failed, Col, Span);
        AFound.AddObject(UTF8Encode(LangLintText(Line, Col, Span, 'error', Message_)),
          TObject(PtrInt(Line * 4)));
        break;
      end;
    end;
    if Length(Diagnostics) = 0 then
      break;
    Line := Diagnostics[0].Range.Start.Line - 1;
    Col := Diagnostics[0].Range.Start.Column - 1;
    if Line <= LastError then
      break;
    Span := 1;
    if Diagnostics[0].Range.Stop.Line = Diagnostics[0].Range.Start.Line then
      Span := Diagnostics[0].Range.Stop.Column - Diagnostics[0].Range.Start.Column;
    if Span < 1 then
      Span := 1;
    LineStart := LangLineStart(Source, Line);
    if (LineStart < 1) or (LineStart > Length(Source)) then
      LineStop := LineStart
    else begin
      LineStop := LineStart;
      while (LineStop <= Length(Source)) and (Source[LineStop] <> #10) and (Source[LineStop] <> #13) do
        Inc(LineStop);
    end;
    if (LastError >= 0) and (LineStop >= Length(Source)) then
      break;
    AFound.AddObject(UTF8Encode(LangLintText(Line, Col, Span, 'error', Diagnostics[0].Message)),
      TObject(PtrInt(Line * 4)));
    LastError := Line;
    if (LineStop <= LineStart) or not LangRecoverable(Copy(Source, LineStart, LineStop - LineStart)) then
      break;
    for I := LineStart to LineStop - 1 do
      Source[I] := ' ';
  end;
end;

type

  { TLangParseThread }

  TLangParseThread = class(TThread)
  public
    Wake: PRTLEvent;
    State: LongInt;
    VM: TTopazXVirtualMachine;
    Text, Path: UnicodeString;
    DocDir: String;
    Found: TStringList;
    Collected: QWord;
    constructor Create;
    destructor Destroy; override;
  protected
    procedure Execute; override;
  end;

var
  LangJob: TLangParseThread = nil;
  LangJobExitRegistered: Boolean = False;

procedure LangThreadRelease;
begin
  LangDropDerived;
  FreeAndNil(LangIdx);
  ReleaseLangFiles;
  LangCacheText := '';
  LangCacheToks := nil;
  LangCacheRaw := '';
  LangCacheRegions := nil;
  LangCacheDefines := nil;
  LangCacheRefs := nil;
  LangDocDir := '';
end;

{ TLangParseThread }

constructor TLangParseThread.Create;
begin
  Wake := RTLEventCreate;
  Found := TStringList.Create;
  inherited Create(False);
end;

destructor TLangParseThread.Destroy;
begin
  inherited Destroy;
  RTLEventDestroy(Wake);
  Found.Free;
end;

procedure TLangParseThread.Execute;
var
  Project: TTopazASTProject;
begin
  try
    while not Terminated do begin
      RTLEventWaitFor(Wake);
      if Terminated then
        break;
      if InterlockedCompareExchange(State, 1, 1) <> 1 then
        continue;
      try
        Found.Clear;
        LangDocDir := DocDir;
        LangLint(VM, Text, Found);
        Project := TTopazASTProject.Create;
        try
          if Path = '' then
            LangParseErrors(Project, Text, LangDocumentPath(Text), Found)
          else
            LangParseErrors(Project, Text, Path, Found);
        finally
          Project.Free;
        end;
      except
        on E: Exception do
          Found.InsertObject(0, UTF8Encode(LangLintText(0, 0, 1, 'error', UnicodeString(E.Message))), nil);
      end;
      Found.CustomSort(@LangCompareLint);
      InterlockedExchange(State, 2);
    end;
  finally
    LangThreadRelease;
  end;
end;

procedure ReleaseLangJob;
begin
  if LangJob = nil then
    exit;
  LangJob.Terminate;
  RTLEventSetEvent(LangJob.Wake);
  LangJob.WaitFor;
  FreeAndNil(LangJob);
end;

procedure ReleaseLangCompleteFor(AVM: TObject); forward;

procedure LangVMShutdown(AVM: TObject);
begin
  if (LangJob <> nil) and (TObject(LangJob.VM) = AVM) then
    ReleaseLangJob;
  ReleaseLangCompleteFor(AVM);
end;

function LangPacked(AVM: TTopazVirtualMachineBase; AFound: TStringList; ALimit: Integer): TTopazXObject;
var
  Items: array of UnicodeString;
  I, Count: Integer;
begin
  Items := nil;
  Count := AFound.Count;
  if (ALimit > 0) and (Count > ALimit) then
    Count := ALimit;
  SetLength(Items, Count);
  for I := 0 to Count - 1 do
    Items[I] := TopazUTF8Decode(AFound[I]);
  Result := SysStringArray(AVM, Items);
end;

function LangSorted(AVM: TTopazVirtualMachineBase; AFound: TStringList): TTopazXObject;
begin
  AFound.CustomSort(@LangCompareLint);
  Result := LangPacked(AVM, AFound, 0);
end;

function LangDiagnostics(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Found: TStringList;
  Text, Path: UnicodeString;
begin
  if (Length(AArguments) > 1) and (TextArg(AArguments, 1) <> '') then
    LangDocDir := ExtractFilePath(UTF8Encode(TextArg(AArguments, 1)));
  Result := True;
  Text := TextArg(AArguments, 0);
  Path := '';
  if Length(AArguments) > 1 then
    Path := TextArg(AArguments, 1);
  if Path = '' then
    Path := LangDocumentPath(Text);
  Found := TStringList.Create;
  try
    try
      LangLint(TTopazXVirtualMachine(AVM), Text, Found);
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
      LangParseErrors(LangProject, Text, Path, Found);
    except
      on E: Exception do
        Found.InsertObject(0, UTF8Encode(LangLintText(0, 0, 1, 'error', UnicodeString(E.Message))), nil);
    end;
    AResult := LangSorted(AVM, Found);
  finally
    Found.Free;
  end;
end;

function LangProvide(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Path: String;
begin
  Result := True;
  Path := UTF8Encode(TextArg(AArguments, 0));
  if Path <> '' then begin
    LangVirtualStore(Path, TextArg(AArguments, 1));
    ReleaseLangFiles;
  end;
  AResult := SysStringArray(AVM, []);
end;

function LangDiagnosticsAsync(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text, Path: UnicodeString;
begin
  if (Length(AArguments) > 1) and (TextArg(AArguments, 1) <> '') then
    LangDocDir := ExtractFilePath(UTF8Encode(TextArg(AArguments, 1)));
  Result := True;
  Text := TextArg(AArguments, 0);
  Path := '';
  if Length(AArguments) > 1 then
    Path := TextArg(AArguments, 1);
  if LangJob = nil then begin
    if not LangJobExitRegistered then begin
      AddExitProc(@ReleaseLangJob);
      LangJobExitRegistered := True;
    end;
    LangJob := TLangParseThread.Create;
  end;
  if InterlockedCompareExchange(LangJob.State, 2, 2) = 2 then begin
    if (LangJob.Text = Text) and (LangJob.Path = Path) and (LangJob.VM = TTopazXVirtualMachine(
      AVM)) then begin
      LangJob.State := 0;
      AResult := LangPacked(AVM, LangJob.Found, 1000);
      LangJob.Found.Clear;
      LangJob.Text := '';
      exit;
    end;
    if LangJob.Collected = 0 then
      LangJob.Collected := GetTickCount64
    else if GetTickCount64 - LangJob.Collected > 500 then
      LangJob.State := 0;
    if LangJob.Path = Path then
      LangJob.State := 0;
  end;
  if InterlockedCompareExchange(LangJob.State, 0, 0) = 0 then begin
    LangJob.VM := TTopazXVirtualMachine(AVM);
    LangJob.Text := Text;
    LangJob.Path := Path;
    LangJob.DocDir := LangDocDir;
    UniqueString(LangJob.Text);
    UniqueString(LangJob.Path);
    UniqueString(LangJob.DocDir);
    LangJob.Collected := 0;
    InterlockedExchange(LangJob.State, 1);
    RTLEventSetEvent(LangJob.Wake);
  end;
  AResult := SysStringArray(AVM, ['pending']);
end;

procedure LangInferFor(AVM: TTopazXVirtualMachine; const AText: UnicodeString; ALine: Integer); forward;

function LangSymbolsNative(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Syms: TList;
  Items: array of UnicodeString;
  I: SizeInt;
  S: TLSym;
begin
  Result := True;
  LangInferFor(TTopazXVirtualMachine(AVM), TextArg(AArguments, 0), -1);
  Syms := LangSymbols(LangLex(TextArg(AArguments, 0)));
  try
    SetLength(Items, Syms.Count);
    for I := 0 to Syms.Count - 1 do begin
      S := TLSym(Syms[I]);
      Items[I] := LangClean(S.Kind) + '|' + LangClean(S.Name) + '|' + UnicodeString(IntToStr(S.Line)) + '|' +
        UnicodeString(IntToStr(S.Col)) + '|' + LangClean(S.Sig) + '|' + LangCleanDoc(S.Doc) + '|' +
        LangClean(S.Parent) + '|' + LangClean(S.TypeName) + '|' + UnicodeString(IntToStr(S.EndLine));
    end;
    AResult := SysStringArray(AVM, Items);
  finally
    LangFreeSyms(Syms);
  end;
end;

function LangResolvable(ASyms: TList; ASym: TLSym): UnicodeString;
begin
  Result := ASym.TypeName;
  if (ASym.Expr <> '') and (LangFindType(ASyms, Result) = nil) and
    not SameText(Copy(Result, 1, 9), 'array of ') then
    Result := ASym.Expr;
end;

{$i topaz.natives.metadata.inc}

procedure LangAddNatives(const AModuleUpper, APrefix: UnicodeString; AOut: TStringList; AMembers: Boolean);
var
  I: SizeInt;
  Fields: TStringArray;
  Line: String;
begin
  if LangNatives = nil then
    exit;
  for I := 0 to LangNatives.Count - 1 do begin
    Line := LangNatives[I];
    Fields := SplitString(Line, '|');
    if Length(Fields) < 5 then
      continue;
    if AMembers and (UpperCase(Fields[0]) = UTF8Encode(AModuleUpper)) then
      if (APrefix = '') or (Copy(LowerCase(UnicodeString(Fields[1])), 1,
        Length(APrefix)) = LowerCase(APrefix)) then
        AOut.Add(UTF8Encode(LangItem('function', TopazUTF8Decode(Fields[1]), TopazUTF8Decode(Fields[2]), '',
          TopazUTF8Decode(Fields[1]) + '(')));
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
  Fields := SplitString('CORE.TYPES|CORE.COLLECTIONS|CORE.STREAMS|CORE.CSV|CORE.LOGGING|CORE.RANDOM|' +
    'CORE.CRYPTO|CORE.DATETIME|CORE.DIAGNOSTICS|CORE.DIALOGS|CORE.ENCODING|CORE.GPU|CORE.GUI|CORE.HTTP|CORE.IO|' +
    'CORE.JSON|CORE.LANGUAGE|CORE.LOCALIZATION|CORE.LSP|CORE.MATH|CORE.MEDIA|CORE.NET|CORE.OS|CORE.REFLECTION|' +
    'CORE.REGEX|CORE.STORAGE|CORE.TEXT|CORE.TUI', '|');
  for I := 0 to High(Fields) do
    Result.Add(Fields[I]);
  if LangNatives = nil then
    exit;
  for I := 0 to LangNatives.Count - 1 do begin
    Fields := SplitString(LangNatives[I], '|');
    if Length(Fields) > 0 then
      Result.Add(Fields[0]);
  end;
end;

procedure LangInferFor(AVM: TTopazXVirtualMachine; const AText: UnicodeString; ALine: Integer);
var
  Toks: TLToks;
  Syms: TList;
begin
  Toks := LangLex(AText);
  Syms := LangSymbols(Toks);
  try
    LangInferTypes(AVM, Toks, Syms, ALine);
  finally
    LangFreeSyms(Syms);
  end;
end;

procedure LangWalkChain(AVM: TTopazXVirtualMachine; const AChain: TStringArray; ALast, ALine: Integer;
  var ATypeName: UnicodeString; var ASyms: TList; var AToks: TLToks); forward;

type
  TLangStrings = array of UnicodeString;

function LangAttributeComplete(AVM: TTopazXVirtualMachine; const AText: UnicodeString; ALine, ACol: Integer;
  out AItems: TLangStrings): Boolean;
var
  Toks: TLToks;
  Syms: TList;
  Fields: TStringList;
  Name, Open, K, T: SizeInt;
  Module, Prefix, LineText, Field: UnicodeString;
  Used: Boolean;
  P: Integer;
  Q: Integer;
begin
  Result := False;
  AItems := nil;
  Toks := LangLex(AText);
  if not LangAttributeAt(Toks, ALine, ACol, Name, Open) then
    exit;
  LineText := LangLine(AText, ALine);
  if ACol > Length(LineText) then
    ACol := Length(LineText);
  P := ACol;
  while (P > 0) and LangIsIdent(LineText[P]) do
    Dec(P);
  Prefix := Copy(LineText, P + 1, ACol - P);
  T := High(Toks);
  while (T >= 0) and ((Toks[T].Line > ALine) or ((Toks[T].Line = ALine) and (Toks[T].Col >= P))) do
    Dec(T);
  if (T < 0) or not ((Toks[T].Text = '(') or (Toks[T].Text = ',')) then
    exit;
  Syms := LangSymbols(Toks);
  Fields := TStringList.Create;
  try
    if not LangAttributeFields(AVM, Toks, Syms, Toks[Name].Text, Fields, Module) then
      exit;
    for Q := 0 to Fields.Count - 1 do begin
      Field := LangFieldPart(Fields[Q], 0);
      if (Prefix <> '') and (Copy(LowerCase(Field), 1, Length(Prefix)) <> LowerCase(Prefix)) then
        continue;
      Used := False;
      K := Open + 1;
      while (K + 1 < Length(Toks)) and (Toks[K].Text <> ';') and (Toks[K].Low <> 'property') do begin
        if SameText(Toks[K].Text, Field) and (Toks[K + 1].Text = ':=') and
          not ((Toks[K].Line = ALine) and (Toks[K].Col = P)) then
          Used := True;
        Inc(K);
      end;
      if Used then
        continue;
      SetLength(AItems, Length(AItems) + 1);
      AItems[High(AItems)] := LangItem('property', Field, LangFieldPart(Fields[Q], 1),
        LangTextArgs('editor.doc.attributeField', [Toks[Name].Text]), Field + ' := ');
    end;
    Result := True;
  finally
    Fields.Free;
    LangFreeSyms(Syms);
  end;
end;

function LangAttributeHover(AVM: TTopazXVirtualMachine; const AText: UnicodeString; ALine, ACol: Integer;
  out AResult: TTopazXObject): Boolean;
var
  Toks: TLToks;
  Syms: TList;
  Fields: TStringList;
  Name, Open, T: SizeInt;
  Module, Doc: UnicodeString;
  Q: Integer;
begin
  Result := False;
  AResult := nil;
  Toks := LangLex(AText);
  T := LangTokenAt(Toks, ALine, ACol);
  if (T < 0) or (Toks[T].Kind <> 'i') then
    exit;
  Name := -1;
  if (T > 0) and (Toks[T - 1].Text = '@') then
    Name := T
  else if not ((T + 1 < Length(Toks)) and (Toks[T + 1].Text = ':=') and
    LangAttributeAt(Toks, Toks[T].Line, Toks[T].Col, Name, Open)) then
    exit;
  Syms := LangSymbols(Toks);
  Fields := TStringList.Create;
  try
    if not LangAttributeFields(AVM, Toks, Syms, Toks[Name].Text, Fields, Module) then
      exit;
    if Name = T then begin
      Doc := '';
      for Q := 0 to Fields.Count - 1 do
        Doc := Doc + '- `' + LangFieldSignature(Fields[Q]) + '`' + #10;
      AResult := SysStringArray(AVM, ['type', 'attribute ' + Toks[T].Text, Doc, Module]);
      exit(True);
    end;
    for Q := 0 to Fields.Count - 1 do
      if SameText(LangFieldPart(Fields[Q], 0), Toks[T].Text) then begin
        Doc := LangTextArgs('editor.doc.attributeField', [Toks[Name].Text]);
        if LangFieldPart(Fields[Q], 3) <> '' then
          Doc := Doc + #10#10 + UnicodeStringReplace(LangFieldPart(Fields[Q], 3), #9, #10, [rfReplaceAll]);
        AResult := SysStringArray(AVM, ['property', LangFieldSignature(Fields[Q]), Doc, Toks[Name].Text]);
        exit(True);
      end;
  finally
    Fields.Free;
    LangFreeSyms(Syms);
  end;
end;

function LangAttributeSignature(AVM: TTopazXVirtualMachine; const AText: UnicodeString; ALine, ACol: Integer;
  out AResult: TTopazXObject): Boolean;
var
  Toks: TLToks;
  Syms: TList;
  Fields: TStringList;
  Name, Open, K, Level: SizeInt;
  Module, Signature, Current: UnicodeString;
  Items: array of UnicodeString;
  Active, Q: Integer;
begin
  Result := False;
  AResult := nil;
  Toks := LangLex(AText);
  if not LangAttributeAt(Toks, ALine, ACol, Name, Open) then
    exit;
  Syms := LangSymbols(Toks);
  Fields := TStringList.Create;
  try
    if not LangAttributeFields(AVM, Toks, Syms, Toks[Name].Text, Fields, Module) then
      exit;
    Active := 0;
    Current := '';
    Level := 0;
    K := Open;
    while (K < Length(Toks)) and ((Toks[K].Line < ALine) or ((Toks[K].Line = ALine) and
      (Toks[K].Col < ACol))) do begin
      if (Toks[K].Text = '(') or (Toks[K].Text = '[') or (Toks[K].Text = '#[') then
        Inc(Level)
      else if (Toks[K].Text = ')') or (Toks[K].Text = ']') then
        Dec(Level)
      else if (Level = 1) and (Toks[K].Text = ',') then begin
        Inc(Active);
        Current := '';
      end else if (Level = 1) and (Toks[K].Text = ':=') then
        Current := Toks[K - 1].Text;
      Inc(K);
    end;
    SetLength(Items, Fields.Count + 2);
    Signature := '';
    for Q := 0 to Fields.Count - 1 do begin
      if Q > 0 then
        Signature := Signature + ', ';
      Signature := Signature + LangFieldPart(Fields[Q], 0) + ': ' + LangFieldPart(Fields[Q], 1);
      Items[Q + 2] := LangFieldPart(Fields[Q], 0) + ': ' + LangFieldPart(Fields[Q], 1);
      if SameText(LangFieldPart(Fields[Q], 0), Current) then
        Active := Q;
    end;
    Items[0] := Toks[Name].Text + '(' + Signature + ')';
    Items[1] := UnicodeString(IntToStr(Active));
    AResult := SysStringArray(AVM, Items);
    Result := True;
  finally
    Fields.Free;
    LangFreeSyms(Syms);
  end;
end;

function LangUseContext(const AText: UnicodeString; ALine, ACol: Integer; out APath: UnicodeString;
  out AInList: Boolean; AListed: TStringList): Boolean;
var
  Toks: TLToks;
  First, Count, K, N: SizeInt;
  Typed: Boolean;

  function Before(I: SizeInt): Boolean;
  begin
    Result := (I <= High(Toks)) and ((Toks[I].Line < ALine) or ((Toks[I].Line = ALine) and (Toks[I].Col < ACol)));
  end;

begin
  Result := False;
  APath := '';
  AInList := False;
  Toks := LangLex(AText);
  Count := 0;
  while Before(Count) do
    Inc(Count);
  First := Count - 1;
  while (First >= 0) and (Toks[First].Text <> ';') and (Toks[First].Low <> 'use') do
    Dec(First);
  if (First < 0) or (Toks[First].Low <> 'use') or (Toks[First].Col <> 0) then
    exit;
  K := First + 1;
  if (K < Count) and ((Toks[K].Low = 'module') or (Toks[K].Low = 'package')) then
    exit;
  while K < Count do begin
    if (Toks[K].Kind = 'i') and ((APath = '') or (APath[Length(APath)] = '.')) then
      APath := APath + Toks[K].Text
    else if (Toks[K].Text = '.') and (APath <> '') and (APath[Length(APath)] <> '.') then
      APath := APath + '.'
    else
      break;
    Inc(K);
  end;
  if K >= Count then begin
    Typed := (Count > First + 1) and (Toks[Count - 1].Kind = 'i') and (Toks[Count - 1].Line = ALine) and
      (Toks[Count - 1].Col + Length(Toks[Count - 1].Text) >= ACol);
    if Typed then
      SetLength(APath, Length(APath) - Length(Toks[Count - 1].Text))
    else if (APath <> '') and (APath[Length(APath)] <> '.') then
      exit;
    exit((Count > First + 1) or (Toks[First].Line < ALine) or (ACol > Toks[First].Col + 3));
  end;
  if (Toks[K].Text <> '(') or (APath = '') then
    exit;
  for N := K + 1 to Count - 1 do
    if (Toks[N].Kind <> 'i') and (Toks[N].Text <> ',') and (Toks[N].Text <> '*') then
      exit;
  AInList := True;
  if ((Count - 1 > K) and (Toks[Count - 1].Low = 'as')) or ((Count - 2 > K) and (Toks[Count - 2].Low = 'as')) then begin
    APath := '';
    exit(True);
  end;
  N := K + 1;
  while (N <= High(Toks)) and ((Toks[N].Kind = 'i') or (Toks[N].Text = ',') or (Toks[N].Text = '*')) do begin
    if (Toks[N].Kind = 'i') and not ((Toks[N].Line = ALine) and (Toks[N].Col <= ACol) and
      (Toks[N].Col + Length(Toks[N].Text) >= ACol)) and ((Toks[N - 1].Text = ',') or (N = K + 1)) then
      AListed.Add(UTF8Encode(Toks[N].Low));
    Inc(N);
  end;
  Result := True;
end;

procedure LangPackageUnits(const ADirectory: String; AOut: TStringList; ADepth: Integer);
var
  Search: TSearchRec;
begin
  if (ADepth > 6) or (SysUtils.FindFirst(IncludeTrailingPathDelimiter(ADirectory) + '*', faAnyFile, Search) <> 0) then
    exit;
  try
    repeat
      if (Search.Name = '.') or (Search.Name = '..') then
        continue;
      if (Search.Attr and faDirectory) <> 0 then
        LangPackageUnits(IncludeTrailingPathDelimiter(ADirectory) + Search.Name, AOut, ADepth + 1)
      else if SameText(ExtractFileExt(Search.Name), '.tpz') then
        AOut.Add(ChangeFileExt(Search.Name, ''));
    until SysUtils.FindNext(Search) <> 0;
  finally
    SysUtils.FindClose(Search);
  end;
end;

function LangPackageName(const AFolder: String): String;
const
  Cased: array[0..4] of String = ('AppKit', 'ObjC', 'REST', 'StdC', 'UnitTest');
var
  I: SizeInt;
begin
  Result := AFolder;
  if AFolder <> LowerCase(AFolder) then
    exit;
  for I := 0 to High(Cased) do
    if SameText(Cased[I], AFolder) then
      exit(Cased[I]);
  if Result <> '' then
    Result[1] := UpCase(Result[1]);
end;

procedure LangModulePaths(AVM: TTopazXVirtualMachine; const APath: UnicodeString; AOut: TStringList);
var
  Root, Package: String;
  Search: TSearchRec;
  Units, Cores: TStringList;
  I, K: SizeInt;
  Name: UnicodeString;
begin
  Cores := LangModuleNames;
  try
    for I := 0 to Cores.Count - 1 do begin
      Name := 'Core.' + LangPretty(TopazUTF8Decode(Copy(Cores[I], 6, MaxInt)));
      AOut.Add(UTF8Encode(Name));
    end;
  finally
    Cores.Free;
  end;
  Root := UTF8Encode(UnicodeString(AVM.Packages.Path));
  if (Root = '') or not DirectoryExists(Root) then
    exit;
  Root := IncludeTrailingPathDelimiter(Root);
  if SysUtils.FindFirst(Root + '*', faDirectory, Search) <> 0 then
    exit;
  try
    repeat
      if ((Search.Attr and faDirectory) = 0) or (Search.Name = '.') or (Search.Name = '..') then
        continue;
      Package := LangPackageName(Search.Name);
      Units := TStringList.Create;
      try
        LangPackageUnits(Root + Search.Name, Units, 0);
        for K := 0 to Units.Count - 1 do
          AOut.Add(Package + '.' + Units[K]);
      finally
        Units.Free;
      end;
    until SysUtils.FindNext(Search) <> 0;
  finally
    SysUtils.FindClose(Search);
  end;
end;

procedure LangModuleExports(AVM: TTopazXVirtualMachine; const APath: UnicodeString; AOut: TStringList);
var
  Module: TTopazXModule;
  Types: TTopazXTypes.TTopazHashMapIterator;
  Globals: TTopazXVarConstMap.TTopazHashMapIterator;
  Fields: TStringArray;
  I: SizeInt;
  Name: UnicodeString;
  FileName: String;
  Syms: TList;
  Sym: TLSym;
  Seen: TStringList;

  procedure Put(const AKind, AName, ADetail, ADoc: UnicodeString);
  var
    Key: String;
    At: Integer;
  begin
    Key := UTF8Encode(LowerCase(AName));
    if (AName = '') or (AName[1] = '!') or Seen.Find(Key, At) then
      exit;
    Seen.Add(Key);
    AOut.Add(Key + #1 + UTF8Encode(LangItem(AKind, AName, ADetail, ADoc, AName)));
  end;

begin
  Seen := TStringList.Create;
  Seen.Sorted := True;
  try
    if SameText(Copy(APath, 1, 5), 'core.') then begin
      if LangNatives <> nil then
        for I := 0 to LangNatives.Count - 1 do begin
          Fields := SplitString(LangNatives[I], '|');
          if (Length(Fields) >= 5) and SameText(TopazUTF8Decode(Fields[0]), APath) then
            Put('function', TopazUTF8Decode(Fields[1]), TopazUTF8Decode(Fields[2]), '');
        end;
      Module := AVM.Modules.Find(Hash(TopazUpperCase(APath)));
      if Module = nil then
        exit;
      Types := Module.Types.First;
      while Types.IsPresent do begin
        Name := LangNativeTypeLabel(Types.Node^.Value);
        if (Pos('(', Name) = 0) and (Pos(' ', Name) = 0) then
          Put('type', Name, 'type ' + APath + '.' + Name, '');
        Types.Next;
      end;
      Globals := Module.Globals.First;
      while Globals.IsPresent do begin
        Name := LangPretty(Globals.Node^.Value.Name);
        case Globals.Node^.Value.Kind of
          vkFunction: Put('function', Name, 'function ' + APath + '.' + Name, '');
          vkConstant: Put('constant', Name, APath + '.' + Name, '');
        else
          Put('var', Name, APath + '.' + Name, '');
        end;
        Globals.Next;
      end;
    end else if LangModuleFile(AVM, APath, FileName) then begin
      Syms := LangFileSyms(FileName);
      for I := 0 to Syms.Count - 1 do begin
        Sym := TLSym(Syms[I]);
        if (Sym.Parent <> '') or (Sym.Kind = 'module') or (Sym.Kind = 'enummember') then
          continue;
        Put(Sym.Kind, Sym.Name, Sym.Sig, Sym.Doc);
      end;
    end;
  finally
    AOut.Sort;
    for I := 0 to AOut.Count - 1 do
      AOut[I] := Copy(AOut[I], Pos(#1, AOut[I]) + 1, MaxInt);
    Seen.Free;
  end;
end;

procedure LangUseItems(AVM: TTopazXVirtualMachine; const APath, APrefix: UnicodeString; AInList: Boolean;
  AListed, AOut: TStringList);
var
  Found: TStringList;
  I, Pass: SizeInt;
  Fields: TStringArray;
  Name, Rest: UnicodeString;

  function Fits(const AName: UnicodeString): Boolean;
  begin
    Result := (APrefix = '') or (Pos(LowerCase(APrefix), LowerCase(AName)) > 0);
  end;

begin
  Found := TStringList.Create;
  try
    if AInList then begin
      LangModuleExports(AVM, APath, Found);
      for Pass := 0 to 1 do
        for I := 0 to Found.Count - 1 do begin
          Fields := SplitString(Found[I], '|');
          Name := TopazUTF8Decode(Fields[1]);
          if (AListed.IndexOf(UTF8Encode(LowerCase(Name))) < 0) and Fits(Name) and
            ((Pass = 0) = ((APrefix = '') or (Pos(LowerCase(APrefix), LowerCase(Name)) = 1))) then
            AOut.Add(Found[I]);
        end;
    end else begin
      LangModulePaths(AVM, APath, Found);
      Found.Sort;
      for Pass := 0 to 1 do
        for I := 0 to Found.Count - 1 do begin
          Name := TopazUTF8Decode(Found[I]);
          if not SameText(Copy(Name, 1, Length(APath)), APath) then
            continue;
          Rest := Copy(Name, Length(APath) + 1, MaxInt);
          if Fits(Rest) and ((Pass = 0) = ((APrefix = '') or (Pos(LowerCase(APrefix), LowerCase(Rest)) = 1))) then
            AOut.Add(UTF8Encode(LangItem('module', Rest, Name, '', Rest)));
        end;
    end;
  finally
    Found.Free;
  end;
end;

procedure LangImportedItems(AVM: TTopazXVirtualMachine; const AToks: TLToks; AOut: TStringList);
var
  I, K, Stop, J: SizeInt;
  Path, Real, Alias: UnicodeString;
  Found, Taken: TStringList;
  Loaded: Boolean;

  procedure Offer(const AReal, AAlias: UnicodeString);
  var
    N: SizeInt;
    Fields: TStringArray;
    Name, Insert: UnicodeString;
  begin
    if Taken.IndexOf(UTF8Encode(LowerCase(AAlias))) >= 0 then
      exit;
    if not Loaded then begin
      LangModuleExports(AVM, Path, Found);
      Loaded := True;
    end;
    for N := 0 to Found.Count - 1 do begin
      Fields := SplitString(Found[N], '|');
      if (Length(Fields) < 2) or not SameText(TopazUTF8Decode(Fields[1]), AReal) then
        continue;
      Taken.Add(UTF8Encode(LowerCase(AAlias)));
      if AReal = AAlias then
        AOut.Add(Found[N])
      else begin
        Insert := AAlias;
        if (Length(Fields) > 4) and (Pos('(', Fields[4]) > 0) then
          Insert := AAlias + '(';
        Name := '';
        if Length(Fields) > 3 then
          Name := TopazUTF8Decode(Fields[3]);
        AOut.Add(UTF8Encode(LangItem(TopazUTF8Decode(Fields[0]), AAlias, Path + '.' + AReal, Name, Insert)));
      end;
      exit;
    end;
  end;

begin
  Found := TStringList.Create;
  Taken := TStringList.Create;
  try
    for J := 0 to AOut.Count - 1 do
      Taken.Add(LowerCase(SplitString(AOut[J], '|')[1]));
    I := 0;
    while I < Length(AToks) do begin
      if (AToks[I].Low <> 'use') or LangIsDependency(AToks, I) then begin
        Inc(I);
        continue;
      end;
      K := LangUseStart(AToks, I);
      Path := '';
      while (K < Length(AToks)) and ((AToks[K].Kind = 'i') or (AToks[K].Text = '.')) do begin
        Path := Path + AToks[K].Text;
        Inc(K);
      end;
      Stop := K;
      while (Stop < Length(AToks)) and (AToks[Stop].Text <> ';') do
        Inc(Stop);
      if (K < Stop) and (AToks[K].Text = '(') then begin
        Found.Clear;
        Loaded := False;
        Inc(K);
        while (K < Stop) and (AToks[K].Text <> ')') do begin
          if AToks[K].Text = '*' then begin
            LangModuleExports(AVM, Path, Found);
            Loaded := True;
            for J := 0 to Found.Count - 1 do begin
              Real := TopazUTF8Decode(SplitString(Found[J], '|')[1]);
              Offer(Real, Real);
            end;
          end else if AToks[K].Kind = 'i' then begin
            Real := AToks[K].Text;
            Alias := Real;
            if (K + 2 < Stop) and (AToks[K + 1].Low = 'as') then begin
              Alias := AToks[K + 2].Text;
              Inc(K, 2);
            end;
            Offer(Real, Alias);
          end;
          Inc(K);
        end;
      end;
      I := Stop + 1;
    end;
  finally
    Taken.Free;
    Found.Free;
  end;
end;

procedure LangCompleteCompute(AVM: TTopazVirtualMachineBase; const AText: UnicodeString; ALine, ACol: Integer;
  out AItems: TLangStrings);
var
  Imported: TStringList;
  UsePath: UnicodeString;
  InList: Boolean;
  Listed: TStringList;
  Text, LineText, Prefix: UnicodeString;
  Line, Col, P, I, J: Integer;
  AsmParams: TLAsmParams;
  AsmResultReg, AsmResultType: UnicodeString;
  Syms, Members, Home: TList;
  HomeToks: TLToks;
  Out_: TStringList;
  Chain: TStringArray;
  Sym, Owner: TLSym;
  Word: String;
  Modules: TStringList;
  Seen: TStringList;
  TypeName, Head, Op, Kinds, Kind: UnicodeString;
  K, Idx: Integer;
  Toks: TLToks;
  MemberCtx: Boolean;

  function Humps(const ALabel: UnicodeString; AFrom, AAt: SizeInt): Boolean;
  var
    N: SizeInt;
    Wanted: UnicodeString;
  begin
    if AFrom > Length(Prefix) then
      exit(True);
    Result := False;
    Wanted := LowerCase(Copy(Prefix, AFrom, 1));
    for N := AAt to Length(ALabel) do
      if (LowerCase(Copy(ALabel, N, 1)) = Wanted) and
         ((N = AAt) or ((ALabel[N] >= 'A') and (ALabel[N] <= 'Z')) or (ALabel[N - 1] = '_')) then
        if Humps(ALabel, AFrom + 1, N + 1) then
          exit(True);
  end;

  function TakesFunctionItself: Boolean;
  var
    N, Depth, Last: SizeInt;
  begin
    Result := False;
    N := LangLineStart(Text, Line) + P - 1;
    Depth := 0;
    while N > 0 do begin
      case Text[N] of
        ')', ']': Inc(Depth);
        '[': Dec(Depth);
        '(': if Depth = 0 then
               break
             else
               Dec(Depth);
        ',', ';': if Depth = 0 then
                    exit;
      end;
      Dec(N);
    end;
    Dec(N);
    while (N > 0) and (Text[N] <= ' ') do
      Dec(N);
    Last := N;
    while (N > 0) and LangIsIdent(Text[N]) do
      Dec(N);
    Result := SameText(Copy(Text, N + 1, Last - N), 'GetFunctionCode');
  end;

  procedure InsertBareNames;
  var
    N: Integer;
    Item: String;
  begin
    for N := 0 to Out_.Count - 1 do begin
      Item := Out_[N];
      if (Item <> '') and (Item[Length(Item)] = '(') then
        Out_[N] := Copy(Item, 1, Length(Item) - 1);
    end;
  end;

  function Matches(const ALabel: UnicodeString): Boolean;
  begin
    Result := (Prefix = '') or (Copy(LowerCase(ALabel), 1, Length(Prefix)) = LowerCase(Prefix));
    if not Result and (Length(Prefix) > 1) and (ALabel <> '') and (LowerCase(Copy(ALabel, 1,
      1)) = LowerCase(Copy(Prefix, 1, 1))) then
      Result := Humps(ALabel, 2, 2);
  end;

  procedure AddSym(S: TLSym);
  var
    Key: UnicodeString;
    Kind: UnicodeString;
  begin
    if not Matches(S.Name) then
      exit;
    Key := LowerCase(S.Kind + S.Name);
    if Seen.IndexOf(UTF8Encode(Key)) >= 0 then
      exit;
    Seen.Add(UTF8Encode(Key));
    Kind := S.Kind;
    if S.IsFunc and (Kind = 'function') then
      Kind := 'function';
    if S.Kind = 'method' then
      Out_.Add(UTF8Encode(LangItem('method', S.Name, S.Sig, S.Doc, S.Name + '(')))
    else if (S.Kind = 'function') or (S.Kind = 'generator') then
      Out_.Add(UTF8Encode(LangItem('function', S.Name, S.Sig, S.Doc, S.Name + '(')))
    else
      Out_.Add(UTF8Encode(LangItem(Kind, S.Name, S.Sig, S.Doc, S.Name)));
  end;

begin
  AItems := nil;
  Text := AText;
  Line := ALine;
  Col := ACol;
  if LangAttributeComplete(TTopazXVirtualMachine(AVM), Text, Line, Col, AItems) then
    exit;
  LangInferFor(TTopazXVirtualMachine(AVM), Text, Line);
  LineText := LangLine(Text, Line);
  if Col > Length(LineText) then
    Col := Length(LineText);
  P := Col;
  while (P > 0) and LangIsIdent(LineText[P]) do
    Dec(P);
  Prefix := Copy(LineText, P + 1, Col - P);
  MemberCtx := (P > 0) and (LineText[P] = '.');
  Listed := TStringList.Create;
  try
    if LangUseContext(Text, Line, Col, UsePath, InList, Listed) then begin
      Out_ := TStringList.Create;
      try
        LangUseItems(TTopazXVirtualMachine(AVM), UsePath, Prefix, InList, Listed, Out_);
        SetLength(AItems, Out_.Count);
        for I := 0 to Out_.Count - 1 do
          AItems[I] := TopazUTF8Decode(Out_[I]);
      finally
        Out_.Free;
      end;
      exit;
    end;
  finally
    Listed.Free;
  end;
  Out_ := TStringList.Create;
  Seen := TStringList.Create;
  Syms := LangSymbols(LangLex(Text));
  try
    if LangAsmInside(Line) then begin
      Toks := LangLex(Text);
      AsmParams := LangAsmParams(Toks, LangAsmRegion(Line), AsmResultReg, AsmResultType);
      P := Col;
      while (P > 0) and (LangIsIdent(LineText[P]) or (LineText[P] = '.')) do
        Dec(P);
      Prefix := Copy(LineText, P + 1, Col - P);
      Head := Copy(LineText, 1, P);
      J := 0;
      K := 0;
      for I := 1 to Length(Head) do
        if Head[I] = '[' then begin
          Inc(J);
          K := 0;
        end else if (Head[I] = ']') and (J > 0) then
          Dec(J)
        else if (Head[I] = ',') and (J > 0) then
          Inc(K);
      Head := Trim(Head);
      Idx := Pos(':', Head);
      if (Idx > 0) and (Pos('[', Copy(Head, 1, Idx)) = 0) then
        Head := Trim(Copy(Head, Idx + 1, Length(Head)));
      if Head = '' then begin
        for Word in SplitString(UTF8Encode(TopazAsmMnemonics), ' ') do
          LangAsmAdd(Out_, 'keyword', TopazUTF8Decode(Word), TopazUTF8Decode(Word) + ' ' + TopazAsmForm(TopazUTF8Decode(Word), Kinds),
            LangAsmDescribe(TopazUTF8Decode(Word)), Prefix);
      end else if J > 0 then begin
        if K = 0 then begin
          Owner := LangInnermost(Syms, Line, True);
          for I := 0 to Syms.Count - 1 do begin
            Sym := TLSym(Syms[I]);
            if Sym.IsType or Sym.IsFunc or (Sym.Kind = 'module') or (Sym.Kind = 'enummember') then
              continue;
            if (Sym.Parent <> '') and ((Owner = nil) or (Sym.Parent <> Owner.Name) or
              not LangIsLocalKind(Sym.Kind) or (Sym.Line > Line)) then
              continue;
            AddSym(Sym);
          end;
          LangAsmRegisters(Out_, 'o', Prefix, AsmParams);
        end else
          LangAsmRegisters(Out_, 'wx', Prefix, AsmParams);
      end else begin
        Idx := Pos(' ', Head);
        if Idx = 0 then
          Op := LowerCase(Head)
        else
          Op := LowerCase(Copy(Head, 1, Idx - 1));
        TopazAsmForm(Op, Kinds);
        K := 0;
        for I := 1 to Length(Head) do
          if Head[I] = ',' then
            Inc(K);
        Kind := 'A';
        if K < Length(Kinds) then
          Kind := Kinds[K + 1];
        case Kind of
          'R': LangAsmRegisters(Out_, 'wx', Prefix, AsmParams);
          'F': LangAsmRegisters(Out_, 'sd', Prefix, AsmParams);
          'O': LangAsmRegisters(Out_, 'o', Prefix, AsmParams);
          'V': LangAsmRegisters(Out_, 'v', Prefix, AsmParams);
          'L': begin
            Idx := LangAsmRegion(Line);
            for I := 0 to High(Toks) do
              if (Toks[I].AsmKind = 'd') and (Idx >= 0) and (Toks[I].Line > LangAsmFirst[Idx]) and
                (Toks[I].Line < LangAsmLast[Idx]) then
                LangAsmAdd(Out_, 'function', Toks[I].Text, LangText('editor.asm.labelKind'), '', Prefix);
          end;
          'T': begin
            for Word in SplitString(UTF8Encode(' Integer LongInteger Natural LongNatural Single Double Boolean Char String '), ' ') do
              if Word <> '' then
                LangAsmAdd(Out_, 'type', TopazUTF8Decode(Word), LangText('editor.asm.typeKind'), '', Prefix);
            for I := 0 to Syms.Count - 1 do
              if TLSym(Syms[I]).IsType then
                LangAsmAdd(Out_, 'type', TLSym(Syms[I]).Name, LangText('editor.asm.typeKind'), '', Prefix);
          end;
          'M': ;
        else
          LangAsmRegisters(Out_, 'wxsdo', Prefix, AsmParams);
        end;
        if (Op = 'bl') and (K >= 1) then
          for I := 0 to Syms.Count - 1 do
            if TLSym(Syms[I]).IsFunc and (TLSym(Syms[I]).Parent = '') then
              AddSym(TLSym(Syms[I]));
      end;
      SetLength(AItems, Out_.Count);
      for I := 0 to Out_.Count - 1 do
        AItems[I] := TopazUTF8Decode(Out_[I]);
      exit;
    end;
    if MemberCtx then begin
      Chain := LangChainBefore(LineText, P - 1);
      if Length(Chain) > 0 then begin
        Word := LowerCase(Chain[0]);
        if (Word = 'core') and (Length(Chain) = 1) then begin
          Modules := LangModuleNames;
          try
            for I := 0 to Modules.Count - 1 do begin
              Word := Copy(Modules[I], 6, MaxInt);
              if Matches(LangPretty(TopazUTF8Decode(Word))) then
                Out_.Add(UTF8Encode(LangItem('module', LangPretty(TopazUTF8Decode(Word)), 'Core.' +
                  LangPretty(TopazUTF8Decode(Word)), '', LangPretty(TopazUTF8Decode(Word)))));
            end;
          finally
            Modules.Free;
          end;
        end else if (Word = 'core') and (Length(Chain) = 2) then begin
          LangAddNatives('CORE.' + UpperCase(TopazUTF8Decode(Chain[1])), Prefix, Out_, True);
          LangAddNativeTypes(TTopazXVirtualMachine(AVM),
            'Core.' + LangPretty(TopazUTF8Decode(Chain[1])), Prefix, Out_);
        end
        else begin
          TypeName := '';
          Members := TList.Create;
          try
            if Word = 'self' then begin
              Owner := LangInnermost(Syms, Line, False);
              if Owner <> nil then begin
                if Owner.IsType then
                  TypeName := Owner.Name
                else begin
                  Sym := LangFindType(Syms, Owner.Parent);
                  if Sym <> nil then
                    TypeName := Sym.Name;
                end;
              end;
            end else begin
              Sym := LangResolve(Syms, TopazUTF8Decode(Chain[0]), Line);
              if Sym <> nil then begin
                if Sym.IsType then
                  TypeName := Sym.Name
                else if Sym.Kind = 'enummember' then
                  TypeName := Sym.TypeName
                else
                  TypeName := Sym.TypeName;
                if (Sym.Kind = 'function') or (Sym.Kind = 'method') or (Sym.Kind = 'generator') then
                  TypeName := Sym.TypeName;
              end;
            end;
            Home := Syms;
            HomeToks := LangLex(Text);
            LangWalkChain(TTopazXVirtualMachine(AVM), Chain, High(Chain), Line, TypeName, Home, HomeToks);
            if TypeName <> '' then begin
              LangCollectMembers(Home, TypeName, Members, 0);
              for I := 0 to Members.Count - 1 do
                AddSym(TLSym(Members[I]));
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
      for J := 0 to 1 do
      for I := 0 to Syms.Count - 1 do begin
        Sym := TLSym(Syms[I]);
        if (J = 0) <> (Sym.Parent <> '') then
          continue;
        if Sym.Kind = 'module' then
          continue;
        if Sym.Kind = 'enummember' then
          continue;
        if (Sym.Parent <> '') then begin
          if (Owner = nil) or (Sym.Parent <> Owner.Name) or not LangIsLocalKind(Sym.Kind) or
            (Sym.Line > Line) then
            continue;
        end;
        AddSym(Sym);
      end;
      Imported := TStringList.Create;
      try
        Imported.Assign(Out_);
        LangImportedItems(TTopazXVirtualMachine(AVM), LangLex(Text), Imported);
        for I := Out_.Count to Imported.Count - 1 do
          if Matches(TopazUTF8Decode(SplitString(Imported[I], '|')[1])) then
            Out_.Add(Imported[I]);
      finally
        Imported.Free;
      end;
      for Word in SplitString(UTF8Encode(LangKeywordList), ' ') do
        if Matches(TopazUTF8Decode(Word)) and (Seen.IndexOf('kw' + LowerCase(Word)) < 0) then begin
          Seen.Add('kw' + LowerCase(Word));
          Out_.Add(UTF8Encode(LangItem('keyword', TopazUTF8Decode(Word), LangText('editor.detail.keyword'), '',
            TopazUTF8Decode(Word))));
        end;
      for Word in SplitString('PrintLine(Values...)|Print(Values...)|ScanLine(): String|Scan(): Char', '|') do begin
        Head := TopazUTF8Decode(Copy(Word, 1, Pos('(', Word) - 1));
        if Matches(Head) and (Seen.IndexOf('function' + LowerCase(Word)) < 0) then
          Out_.Add(UTF8Encode(LangItem('function', Head, TopazUTF8Decode(Word), '', Head + '(')));
      end;
      if Matches('Core') then
        Out_.Add(UTF8Encode(LangItem('module', 'Core', LangText('editor.detail.namespace'), '', 'Core')));
      for I := 0 to Syms.Count - 1 do
        if (TLSym(Syms[I]).Kind = 'module') and Matches('') then ;
    end;
    if TakesFunctionItself then
      InsertBareNames;
    SetLength(AItems, Out_.Count);
    for I := 0 to Out_.Count - 1 do
      AItems[I] := TopazUTF8Decode(Out_[I]);
  finally
    LangFreeSyms(Syms);
    Out_.Free;
    Seen.Free;
  end;
end;

function LangComplete(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
  Line, Col: Integer;
  Items: TLangStrings;
begin
  Result := True;
  LangArgs(AArguments, Text, Line, Col);
  LangCompleteCompute(AVM, Text, Line, Col, Items);
  AResult := SysStringArray(AVM, Items);
end;

procedure LangReferencesCompute(AVM: TTopazVirtualMachineBase; const Text: UnicodeString; Line, Col: Integer;
  out Items: TLangStrings); forward;

type
  TLangCompleteThread = class(TThread)
  public
    Wake: PRTLEvent;
    State: LongInt;
    VM: TTopazVirtualMachineBase;
    Text: UnicodeString;
    Line, Col: Integer;
    DocDir: String;
    Items: TLangStrings;
    Usages: Boolean;
    constructor Create;
    destructor Destroy; override;
  protected
    procedure Execute; override;
  end;

var
  LangUsagesJob: TLangCompleteThread = nil;
  LangCompleteJob: TLangCompleteThread = nil;
  LangCompleteJobExitRegistered: Boolean = False;

constructor TLangCompleteThread.Create;
begin
  Wake := RTLEventCreate;
  inherited Create(False);
end;

destructor TLangCompleteThread.Destroy;
begin
  inherited Destroy;
  RTLEventDestroy(Wake);
end;

procedure TLangCompleteThread.Execute;
begin
  try
    while not Terminated do begin
      RTLEventWaitFor(Wake);
      if Terminated then
        break;
      if InterlockedCompareExchange(State, 1, 1) <> 1 then
        continue;
      try
        LangDocDir := DocDir;
        if Usages then
          LangReferencesCompute(VM, Text, Line, Col, Items)
        else
          LangCompleteCompute(VM, Text, Line, Col, Items);
      except
        Items := nil;
      end;
      InterlockedExchange(State, 2);
    end;
  finally
    LangThreadRelease;
  end;
end;

procedure ReleaseLangJob(var AJob: TLangCompleteThread);
begin
  if AJob = nil then
    exit;
  AJob.Terminate;
  RTLEventSetEvent(AJob.Wake);
  AJob.WaitFor;
  FreeAndNil(AJob);
end;

procedure ReleaseLangCompleteJob;
begin
  ReleaseLangJob(LangCompleteJob);
  ReleaseLangJob(LangUsagesJob);
end;

procedure ReleaseLangCompleteFor(AVM: TObject);
begin
  if (LangCompleteJob <> nil) and (TObject(LangCompleteJob.VM) = AVM) then
    ReleaseLangJob(LangCompleteJob);
  if (LangUsagesJob <> nil) and (TObject(LangUsagesJob.VM) = AVM) then
    ReleaseLangJob(LangUsagesJob);
end;

function LangJobAsync(var AJob: TLangCompleteThread; AUsages: Boolean; AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
  Line, Col: Integer;
begin
  Result := True;
  LangArgs(AArguments, Text, Line, Col);
  if AJob = nil then begin
    if not LangCompleteJobExitRegistered then begin
      AddExitProc(@ReleaseLangCompleteJob);
      LangCompleteJobExitRegistered := True;
    end;
    AJob := TLangCompleteThread.Create;
    AJob.Usages := AUsages;
  end;
  if InterlockedCompareExchange(AJob.State, 2, 2) = 2 then begin
    if (AJob.Line = Line) and (AJob.Col = Col) and (AJob.VM = AVM) and (AJob.Text = Text) then begin
      AResult := SysStringArray(AVM, AJob.Items);
      AJob.Items := nil;
      AJob.Text := '';
      AJob.State := 0;
      exit;
    end;
    AJob.State := 0;
  end;
  if InterlockedCompareExchange(AJob.State, 0, 0) = 0 then begin
    AJob.VM := AVM;
    AJob.Text := Text;
    AJob.Line := Line;
    AJob.Col := Col;
    AJob.DocDir := LangDocDir;
    UniqueString(AJob.Text);
    UniqueString(AJob.DocDir);
    InterlockedExchange(AJob.State, 1);
    RTLEventSetEvent(AJob.Wake);
  end;
  AResult := SysStringArray(AVM, ['pending']);
end;

function LangCompleteAsync(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := LangJobAsync(LangCompleteJob, False, AVM, AArguments, AResult);
end;

function LangReferencesAsync(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := LangJobAsync(LangUsagesJob, True, AVM, AArguments, AResult);
end;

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
    if (AToks[I].Kind <> 'i') or (AToks[I].Low <> 'use') or LangIsDependency(AToks, I) then begin
      Inc(I);
      continue;
    end;
    J := LangUseStart(AToks, I);
    Path := '';
    while (J < Length(AToks)) and ((AToks[J].Kind = 'i') or (AToks[J].Text = '.')) do begin
      Path := Path + AToks[J].Text;
      Inc(J);
    end;
    PathEnd := J - 1;
    StmtEnd := J;
    while (StmtEnd < Length(AToks)) and (AToks[StmtEnd].Text <> ';') do
      Inc(StmtEnd);
    if StmtEnd >= Length(AToks) then
      StmtEnd := High(AToks);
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

function LangNativeModuleInfo(AVM: TTopazVirtualMachineBase; const AModule: UnicodeString; out AKind, ASig,
  ADoc: UnicodeString): Boolean;
var
  I, Count: SizeInt;
  Fields: TStringArray;
  Upper: String;
begin
  AKind := 'module';
  ASig := 'module ' + AModule;
  ADoc := '';
  Result := TTopazXVirtualMachine(AVM).Modules.Find(Hash(TopazUpperCase(AModule))) <> nil;
  if not Result then
    exit;
  Count := 0;
  Upper := UpperCase(UTF8Encode(AModule));
  if LangNatives <> nil then
    for I := 0 to LangNatives.Count - 1 do begin
      Fields := SplitString(LangNatives[I], '|');
      if (Length(Fields) >= 5) and (UpperCase(Fields[0]) = Upper) then
        Inc(Count);
    end;
  ADoc := LangTextArgs('editor.doc.builtinModule', [AModule]);
  if Count > 0 then
    ADoc := ADoc + #10 + LangTextArgs('editor.doc.functionCount', [UnicodeString(IntToStr(Count))]);
end;

function LangPackageImport(AVM: TTopazXVirtualMachine; const AToks: TLToks; const AName: UnicodeString;
  out AModule: UnicodeString; out ASym: TLSym; out ASyms: TList): Boolean;
var
  I, K, N: SizeInt;
  Path, Wanted: UnicodeString;
  Listed: Boolean;
  FileName: String;
  Other: TList;
begin
  Result := False;
  AModule := '';
  ASym := nil;
  ASyms := nil;
  I := 0;
  while I < Length(AToks) do begin
    if (AToks[I].Low <> 'use') or LangIsDependency(AToks, I) then begin
      Inc(I);
      continue;
    end;
    K := LangUseStart(AToks, I);
    Path := '';
    while (K < Length(AToks)) and ((AToks[K].Kind = 'i') or (AToks[K].Text = '.')) do begin
      Path := Path + AToks[K].Text;
      Inc(K);
    end;
    Listed := False;
    Wanted := AName;
    while (K < Length(AToks)) and (AToks[K].Text <> ';') do begin
      if AToks[K].Text = '*' then
        Listed := True
      else if SameText(AToks[K].Text, AName) then begin
        Listed := True;
        if AToks[K - 1].Low = 'as' then
          Wanted := AToks[K - 2].Text;
      end;
      Inc(K);
    end;
    I := K;
    if not Listed or SameText(Copy(Path, 1, 5), 'core.') or not LangModuleFile(AVM, Path, FileName) then
      continue;
    Other := LangFileSyms(FileName);
    for N := 0 to Other.Count - 1 do
      if (TLSym(Other[N]).Parent = '') and (TLSym(Other[N]).Kind <> 'module') and
        SameText(TLSym(Other[N]).Name, Wanted) then begin
        AModule := Path;
        ASym := TLSym(Other[N]);
        ASyms := Other;
        exit(True);
      end;
  end;
end;

function LangSymbolCard(AVM: TTopazVirtualMachineBase; ASym: TLSym; const AModule: UnicodeString):
  TTopazXObject;
var
  Doc: UnicodeString;
begin
  Doc := ASym.Doc;
  if Doc <> '' then
    Doc := Doc + #10#10;
  Doc := Doc + LangTextArgs('editor.doc.importedFrom', [AModule]);
  Result := SysStringArray(AVM, [ASym.Kind, ASym.Sig, Doc, AModule]);
end;

function LangPackageDir(AVM: TTopazXVirtualMachine; const AName: UnicodeString; out ADir: String): Boolean;
var
  Root: String;
  Search: TSearchRec;
begin
  Result := False;
  ADir := '';
  Root := UTF8Encode(UnicodeString(AVM.Packages.Path));
  if (Root = '') or not DirectoryExists(Root) then
    exit;
  Root := IncludeTrailingPathDelimiter(Root);
  if SysUtils.FindFirst(Root + '*', faDirectory, Search) = 0 then
  try
    repeat
      if ((Search.Attr and faDirectory) <> 0) and SameText(Search.Name, UTF8Encode(AName)) then begin
        ADir := Root + Search.Name;
        Result := True;
      end;
    until Result or (SysUtils.FindNext(Search) <> 0);
  finally
    SysUtils.FindClose(Search);
  end;
end;

function LangPackageCard(AVM: TTopazVirtualMachineBase; const AName: UnicodeString): TTopazXObject;
var
  Dir: String;
  Pkg: TTopazPackage;
  Sig, Doc, Footer, List: UnicodeString;
  Modules: TStringList;
  Search: TSearchRec;
  I: SizeInt;
begin
  Sig := 'package ' + AName;
  Doc := '';
  Footer := '';
  if SameText(AName, 'core') then
    exit(SysStringArray(AVM, ['package', 'package Core', LangText('editor.doc.corePackage'), '']));
  if LangPackageDir(TTopazXVirtualMachine(AVM), AName, Dir) then begin
    Pkg := nil;
    if FileExists(IncludeTrailingPathDelimiter(Dir) + 'package.tpk') then
      try
        if not TTopazPackage.Load(TopazUTF8Decode(IncludeTrailingPathDelimiter(Dir) + 'package.tpk'),
          LangReadSource(IncludeTrailingPathDelimiter(Dir) + 'package.tpk'), Pkg) then
          Pkg := nil;
      except
        on E: Exception do
          Pkg := nil;
      end;
    if Pkg <> nil then begin
      Sig := 'package ' + AName + ' ' + Pkg.Version.ToString;
      Doc := UnicodeString(Pkg.Description);
      if Pkg.Category <> '' then
        Doc := Doc + #10#10 + LangTextArgs('editor.doc.packageCategory', [UnicodeString(Pkg.Category)]);
      List := '';
      for I := 0 to Pkg.Authors.Size - 1 do begin
        if List <> '' then
          List := List + ', ';
        List := List + Pkg.Authors[I].Key;
      end;
      if List <> '' then
        Doc := Doc + #10#10 + LangTextArgs('editor.doc.packageAuthors', [List]);
      List := '';
      for I := 0 to Pkg.Keywords.Size - 1 do begin
        if List <> '' then
          List := List + ', ';
        List := List + Pkg.Keywords[I];
      end;
      if List <> '' then
        Doc := Doc + #10#10 + LangTextArgs('editor.doc.packageKeywords', [List]);
      Pkg.Free;
    end;
    Modules := TStringList.Create;
    try
      if SysUtils.FindFirst(IncludeTrailingPathDelimiter(Dir) + '*.tpz', faAnyFile, Search) = 0 then
      try
        repeat
          Modules.Add(ChangeFileExt(Search.Name, ''));
        until SysUtils.FindNext(Search) <> 0;
      finally
        SysUtils.FindClose(Search);
      end;
      Modules.Sort;
      List := '';
      for I := 0 to Modules.Count - 1 do begin
        if List <> '' then
          List := List + ', ';
        List := List + TopazUTF8Decode(Modules[I]);
      end;
      if List <> '' then
        Doc := Doc + #10#10 + LangTextArgs('editor.doc.packageModules', [List]);
    finally
      Modules.Free;
    end;
  end;
  Result := SysStringArray(AVM, ['package', Sig, Doc, Footer]);
end;

function LangModuleCard(AVM: TTopazVirtualMachineBase; const AModule: UnicodeString; AStandalone: Boolean):
  TTopazXObject;
var
  FileName: String;
  Doc, List: UnicodeString;
  Syms: TList;
  Toks: TLToks;
  I, Shown, Total: SizeInt;
  S: TLSym;
begin
  Doc := '';
  if not LangModuleFile(TTopazXVirtualMachine(AVM), AModule, FileName) then
    exit(SysStringArray(AVM, ['module', 'module ' + AModule, '', '']));
  if AStandalone then
    Doc := LangTextArgs('editor.doc.standaloneModule', [TopazUTF8Decode(ExtractFileName(FileName))])
  else
    Doc := LangTextArgs('editor.doc.moduleOfPackage', [Copy(AModule, 1, Pos('.', AModule) - 1)]);
  Toks := LangLexFile(FileName);
  I := 0;
  while (I < Length(Toks)) and (Toks[I].Kind = 'c') do
    Inc(I);
  if (I < Length(Toks)) and (Toks[I].Kind = 'd') then
    Doc := LangDocText(Toks[I].Text) + #10#10 + Doc;
  Syms := LangFileSyms(FileName);
  List := '';
  Shown := 0;
  Total := 0;
  for I := 0 to Syms.Count - 1 do begin
    S := TLSym(Syms[I]);
    if (S.Parent <> '') or (S.Kind = 'module') or (S.Kind = 'var') then
      continue;
    Inc(Total);
    if Shown >= 14 then
      continue;
    if List <> '' then
      List := List + ', ';
    List := List + '`' + S.Name + '`';
    Inc(Shown);
  end;
  if Total > Shown then
    List := List + ' +' + UnicodeString(IntToStr(Total - Shown));
  if List <> '' then
    Doc := Doc + #10#10 + LangTextArgs('editor.doc.moduleDeclares', [List]);
  Result := SysStringArray(AVM, ['module', 'module ' + AModule, Doc, '']);
end;

function LangImportEntry(AVM: TTopazXVirtualMachine; const AToks: TLToks; AToken: SizeInt;
  const AName: UnicodeString;
  out AModule, AReal, AAlias: UnicodeString; out ADecl: SizeInt): Boolean;
var
  I, K, Real, Alias, Stop: SizeInt;
  Path, Wild: UnicodeString;
  Module: TTopazXModule;
  Found: TTopazXAnyVariable;
  FileName: String;
  Syms: TList;
begin
  Result := False;
  AModule := '';
  AReal := '';
  AAlias := '';
  ADecl := -1;
  Wild := '';
  I := 0;
  while I < Length(AToks) do begin
    if (AToks[I].Low <> 'use') or LangIsDependency(AToks, I) then begin
      Inc(I);
      continue;
    end;
    K := LangUseStart(AToks, I);
    Path := '';
    while (K < Length(AToks)) and ((AToks[K].Kind = 'i') or (AToks[K].Text = '.')) do begin
      Path := Path + AToks[K].Text;
      Inc(K);
    end;
    Stop := K;
    while (Stop < Length(AToks)) and (AToks[Stop].Text <> ';') do
      Inc(Stop);
    if (K < Stop) and (AToks[K].Text = '(') then begin
      Inc(K);
      while (K < Stop) and (AToks[K].Text <> ')') do begin
        if (AToks[K].Text = '*') and (AToken < 0) and (Wild = '') then begin
          Module := AVM.Modules.Find(Hash(TopazUpperCase(Path)));
          if Module <> nil then begin
            if (Module.Types.Find(Hash(TopazUpperCase(AName))) <> nil) or
              Module.Globals.FindOnly(Hash(TopazUpperCase(AName)), Found) then
              Wild := Path;
          end else if LangModuleFile(AVM, Path, FileName) then begin
            Syms := LangFileSyms(FileName);
            for Real := 0 to Syms.Count - 1 do
              if (TLSym(Syms[Real]).Parent = '') and (TLSym(Syms[Real]).Kind <> 'module') and
                SameText(TLSym(Syms[Real]).Name, AName) then
                Wild := Path;
          end;
        end else if AToks[K].Kind = 'i' then begin
          Real := K;
          Alias := K;
          if (K + 2 < Stop) and (AToks[K + 1].Low = 'as') then begin
            Alias := K + 2;
            K := K + 2;
          end;
          if ((AToken >= 0) and ((AToken = Real) or (AToken = Alias))) or
            ((AToken < 0) and SameText(AToks[Alias].Text, AName)) then begin
            AModule := Path;
            AReal := AToks[Real].Text;
            AAlias := AToks[Alias].Text;
            ADecl := Alias;
            exit(True);
          end;
        end;
        Inc(K);
      end;
    end;
    I := Stop + 1;
  end;
  if Wild <> '' then begin
    AModule := Wild;
    AReal := AName;
    AAlias := AName;
    Result := True;
  end;
end;

function LangImportCard(AVM: TTopazVirtualMachineBase; const AModule, AReal, AAlias: UnicodeString):
  TTopazXObject;
var
  VM: TTopazXVirtualMachine;
  FileName: String;
  Syms: TList;
  Sym: TLSym;
  Module: TTopazXModule;
  NType: TTopazXType;
  Found: TTopazXAnyVariable;
  Fields: TStringArray;
  Kind, Sig, Doc, Note: UnicodeString;
  I: SizeInt;
begin
  VM := TTopazXVirtualMachine(AVM);
  Kind := 'import';
  Sig := AReal;
  Doc := '';
  Sym := nil;
  if not SameText(Copy(AModule, 1, 5), 'core.') and LangModuleFile(VM, AModule, FileName) then begin
    Syms := LangFileSyms(FileName);
    for I := 0 to Syms.Count - 1 do
      if (TLSym(Syms[I]).Parent = '') and (TLSym(Syms[I]).Kind <> 'module') and
        SameText(TLSym(Syms[I]).Name, AReal) then begin
        Sym := TLSym(Syms[I]);
        break;
      end;
  end;
  if Sym <> nil then begin
    Kind := Sym.Kind;
    Sig := Sym.Sig;
    Doc := Sym.Doc;
  end else begin
    Module := VM.Modules.Find(Hash(TopazUpperCase(AModule)));
    NType := nil;
    if Module <> nil then
      NType := Module.Types.Find(Hash(TopazUpperCase(AReal)));
    if NType <> nil then begin
      Kind := 'type';
      if NType is TTopazXTypeComponent then
        Sig := 'type ' + LangNativeTypeLabel(NType) + ' = component'
      else
        Sig := 'type ' + LangNativeTypeLabel(NType);
    end else begin
      if LangNatives <> nil then
        for I := 0 to LangNatives.Count - 1 do begin
          Fields := SplitString(LangNatives[I], '|');
          if (Length(Fields) >= 5) and (UpperCase(Fields[0]) = UpperCase(UTF8Encode(AModule))) and
             (LowerCase(Fields[1]) = LowerCase(UTF8Encode(AReal))) then begin
            Kind := 'function';
            Sig := TopazUTF8Decode(Fields[2]);
            break;
          end;
        end;
      if (Kind = 'import') and (Module <> nil) and Module.Globals.FindOnly(Hash(TopazUpperCase(AReal)),
        Found) then begin
        if Found is TTopazXFunction then begin
          Kind := 'function';
          Sig := LangFunctionSignature(TTopazXFunction(Found), AReal);
        end else if Found is TTopazXVariable then begin
          Kind := 'var';
          Sig := 'var ' + AReal + ': ' + LangNativeTypeLabel(TTopazXVariable(Found).Typ);
          if Pos(UnicodeString('!'), Sig) > 0 then
            Sig := 'var ' + AReal;
        end;
      end;
    end;
  end;
  if Kind = 'function' then begin
    I := Pos(LowerCase(AReal), LowerCase(Sig));
    if I > 0 then
      Sig := Copy(Sig, 1, I - 1) + AReal + Copy(Sig, I + Length(AReal), Length(Sig));
  end;
  Note := LangTextArgs('editor.doc.importedFrom', [AModule]);
  if not SameText(AReal, AAlias) then
    Note := LangTextArgs('editor.doc.aliasOf', [AAlias, AReal]) + #10#10 + Note;
  if Doc <> '' then
    Doc := Doc + #10#10;
  Result := SysStringArray(AVM, [Kind, Sig, Doc + Note, AModule]);
end;

function LangImportHover(AVM: TTopazVirtualMachineBase; const AText: UnicodeString; const AToks: TLToks;
  T: SizeInt;
  out AResult: TTopazXObject): Boolean;
var
  Module, Kind, Sig, Doc, Name, Form, Real, Alias: UnicodeString;
  InUse, IsPath: Boolean;
  I, Decl: SizeInt;
begin
  Result := False;
  AResult := nil;
  Name := AToks[T].Text;
  if AToks[T].Kind <> 'i' then
    exit;
  if not LangUseScan(TTopazXVirtualMachine(AVM), AToks, T, Name, Module, InUse, IsPath) then begin
    if not LangUseScan(TTopazXVirtualMachine(AVM), AToks, -1, Name, Module, InUse, IsPath) then
      exit;
    InUse := False;
  end;
  if InUse and IsPath then begin
    if (AToks[T].Low = 'use') then
      exit;
    I := T;
    while (I >= 2) and (AToks[I - 1].Text = '.') do
      Dec(I, 2);
    Form := '';
    if (I > 0) and ((AToks[I - 1].Low = 'module') or (AToks[I - 1].Low = 'package')) then
      Form := AToks[I - 1].Low;
    if (AToks[T].Low = 'module') or (AToks[T].Low = 'package') then
      if (T > 0) and (AToks[T - 1].Low = 'use') then
        exit;
    if Form = 'package' then
      AResult := LangPackageCard(AVM, Module)
    else if (Form = '') and (I = T) and (Pos('.', Module) > 0) then
      AResult := LangPackageCard(AVM, AToks[T].Text)
    else if LangNativeModuleInfo(AVM, Module, Kind, Sig, Doc) and SameText(Copy(Module, 1, 5), 'core.') then
      AResult := SysStringArray(AVM, [Kind, Sig, Doc, ''])
    else
      AResult := LangModuleCard(AVM, Module, Form = 'module');
    exit(True);
  end;
  if (AToks[T].Low = 'use') or (AToks[T].Low = 'as') then
    exit;
  I := -1;
  if InUse then
    I := T;
  if LangImportEntry(TTopazXVirtualMachine(AVM), AToks, I, Name, Module, Real, Alias, Decl) then begin
    AResult := LangImportCard(AVM, Module, Real, Alias);
    exit(True);
  end;
end;

function LangBuiltinHover(AVM: TTopazVirtualMachineBase; const AName: UnicodeString;
  out AResult: TTopazXObject): Boolean;
const
  Table: array[0..31] of String = (
    'tinyinteger|TinyInteger|8-bit signed integer. Range -128 to 127.',
    'tinynatural|TinyNatural|8-bit unsigned integer. Range 0 to 255.',
    'smallinteger|SmallInteger|16-bit signed integer. Range -32768 to 32767.',
    'smallnatural|SmallNatural|16-bit unsigned integer. Range 0 to 65535.',
    'integer|Integer|32-bit signed integer. Range -2147483648 to 2147483647. Use `LongInteger` for larger values.', 'natural|Natural|32-bit unsigned integer. Range 0 to 4294967295.', 'longinteger|LongInteger|64-bit signed integer. Range -9223372036854775808 to 9223372036854775807. Colours (`$RRGGBBAA`) are `LongInteger` values.', 'longnatural|LongNatural|64-bit unsigned integer. Range 0 to 18446744073709551615.', 'single|Single|32-bit IEEE 754 floating point number, about 7 significant digits.', 'double|Double|64-bit IEEE 754 floating point number, about 15 significant digits.', 'currency|Currency|Fixed-point number with four decimal places, for exact money arithmetic.', 'boolean|Boolean|Truth value: `True` or `False`. `and` / `or` evaluate both operands.', 'char|Char|Single 8-bit character.', 'widechar|WideChar|Single 16-bit (UTF-16) character.', 'string|String|Unicode text, an alias of `UnicodeString`. Characters are indexed from 0; use `Length`, `Copy` and `Find` to work with it.', 'unicodestring|UnicodeString|UTF-16 text. Characters are indexed from 0.', 'ansistring|AnsiString|8-bit code page text.', 'widestring|WideString|UTF-16 text managed by the system allocator, used by COM-style interfaces.', 'rawbytestring|RawByteString|Text stored as raw bytes with no code page conversion.', 'cstring|CString|Pointer to a null-terminated 8-bit C string, used when calling native libraries.', 'cwidestring|CWideString|Pointer to a null-terminated UTF-16 C string, used when calling native libraries.', 'pointer|Pointer|Untyped memory address, used when calling native libraries.', 'auto|auto|Dynamic type: a variable keeps whatever type of value it was assigned.', 'array|array|Resizable list. Declare as `array of Type`; use `Add`, `Insert`, `Remove`, `Size()` and `Resize`. Indexed from 0.', 'bytes|Bytes|Array of raw bytes.', 'map|Map|Key/value dictionary. A literal is written `#[key: value]`.', 'attribute|Attribute|Base type of declaration attributes such as `[Inspectable]`.', 'exception|Exception|Base feature of every exception type. Raise one and catch it with `except of Type`.', 'generator|Generator|Lazy sequence produced by a function that yields its values one at a time.', 'task|Task|Handle to an asynchronous operation; reports its status and result.', 'object|object|Base type of component instances.', 'unicodechar|UnicodeChar|A single Unicode character.'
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
      Doc := UTF8Encode(LangText(UnicodeString('editor.type.' + Key)));
      Found := True;
      break;
    end;
  end;
  if not Found then begin
    if not TTopazXVirtualMachine(AVM).HasGlobalType(Hash(TopazUpperCase(AName))) then
      exit;
    if TTopazXType(TTopazXVirtualMachine(AVM).GetGlobalType(Hash(TopazUpperCase(
      AName)))) is TTopazXTypeComponent then
      Doc := UTF8Encode(LangText('editor.doc.componentType'))
    else
      Doc := UTF8Encode(LangText('editor.doc.builtinType'));
  end;
  AResult := SysStringArray(AVM, ['type', 'type ' + TopazUTF8Decode(Display), TopazUTF8Decode(Doc),
    LangText('editor.footer.builtinType')]);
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
    if (AToks[I].Kind <> 'i') or (AToks[I].Low <> 'use') or LangIsDependency(AToks, I) then begin
      Inc(I);
      continue;
    end;
    K := LangUseStart(AToks, I);
    Path := '';
    while (K < Length(AToks)) and ((AToks[K].Kind = 'i') or (AToks[K].Text = '.')) do begin
      Path := Path + AToks[K].Text;
      Inc(K);
    end;
    I := K;
    if (K >= Length(AToks)) or (AToks[K].Text <> '(') then
      continue;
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
        if SameText(Alias, AName) then
          Wanted := Real;
      end;
      Inc(K);
    end;
    if (Module = nil) or (Wanted = '') then
      continue;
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
  if AFunc.Overloads.Count = 0 then
    exit;
  Proto := AFunc.Overloads[0].Prototype;
  Params := '';
  for I := 0 to High(Proto.Params.Names) do begin
    if I > 0 then
      Params := Params + ', ';
    Params := Params + LangPretty(Proto.Params.Names[I]) + ': ' +
      LangNativeTypeLabel(TTopazXType(Proto.Params.Properties[I].XType));
  end;
  if fpfVariadic in Proto.Flags then begin
    if Params <> '' then
      Params := Params + ', ';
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

function LangTypeHome(AVM: TTopazXVirtualMachine; var ATypeName: UnicodeString; var ASyms: TList;
  var AToks: TLToks): Boolean;
var
  Depth: Integer;
  Module, Real, Alias: UnicodeString;
  Decl: SizeInt;
  FileName: String;
begin
  for Depth := 0 to 8 do begin
    if ATypeName = '' then
      break;
    if LangFindType(ASyms, ATypeName) <> nil then
      exit(True);
    if not LangImportEntry(AVM, AToks, -1, ATypeName, Module, Real, Alias, Decl) or
      SameText(Copy(Module, 1, 5), 'core.') or not LangModuleFile(AVM, Module, FileName) then
      break;
    ASyms := LangFileSyms(FileName);
    AToks := LangLexFile(FileName);
    ATypeName := Real;
  end;
  Result := False;
end;

procedure LangWalkChain(AVM: TTopazXVirtualMachine; const AChain: TStringArray; ALast, ALine: Integer;
  var ATypeName: UnicodeString; var ASyms: TList; var AToks: TLToks);
var
  I, J: SizeInt;
  Members: TList;
  Next: UnicodeString;
begin
  for I := 1 to ALast do begin
    if ATypeName = '' then
      exit;
    Next := '';
    ATypeName := LangUnalias(ASyms, ATypeName, ALine);
    LangTypeHome(AVM, ATypeName, ASyms, AToks);
    Members := TList.Create;
    try
      LangCollectMembers(ASyms, ATypeName, Members, 0);
      for J := 0 to Members.Count - 1 do
        if SameText(TLSym(Members[J]).Name, TopazUTF8Decode(AChain[I])) then
          Next := TLSym(Members[J]).TypeName;
    finally
      Members.Free;
    end;
    ATypeName := Next;
  end;
  ATypeName := LangUnalias(ASyms, ATypeName, ALine);
  LangTypeHome(AVM, ATypeName, ASyms, AToks);
end;

function LangReceiverType(AVM: TTopazXVirtualMachine; ASyms: TList; const AToks: TLToks;
  const AChain: TStringArray; ALine: Integer; out ANative: TTopazXType; out AHome: TList;
  out AHomeToks: TLToks): UnicodeString;
var
  Sym, Fn: TLSym;
  Head, Module: UnicodeString;
  Func: TTopazXFunction;
begin
  Result := '';
  AHome := ASyms;
  AHomeToks := AToks;
  ANative := nil;
  if Length(AChain) = 0 then
    exit;
  Head := TopazUTF8Decode(AChain[0]);
  if SameText(Head, 'self') then begin
    Sym := LangInnermost(ASyms, ALine, False);
    if (Sym <> nil) and not Sym.IsType then
      Sym := LangFindType(ASyms, Sym.Parent);
    if Sym <> nil then
      Result := Sym.Name;
  end else if SameText(Head, 'result') then begin
    Fn := LangInnermost(ASyms, ALine, True);
    if Fn <> nil then
      Result := Fn.TypeName;
  end else begin
    Sym := LangResolve(ASyms, Head, ALine);
    if Sym = nil then
      exit;
    if Sym.IsType then
      Result := Sym.Name
    else
      Result := LangResolvable(ASyms, Sym);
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
  if High(AChain) > 0 then
    ANative := nil;
  LangWalkChain(AVM, AChain, High(AChain), ALine, Result, AHome, AHomeToks);
end;

function LangArrayMethodHover(AVM: TTopazVirtualMachineBase; const AName, AElement, AOwner: UnicodeString;
  out AResult: TTopazXObject): Boolean;
var
  Signature, Doc: UnicodeString;
begin
  Result := True;
  case LowerCase(UTF8Encode(AName)) of
    'add': begin
      Signature := 'Add(Value: ' + AElement + ')';
      Doc := LangText('editor.array.add');
      end;
    'insert': begin
      Signature := 'Insert(Index: Integer, Value: ' + AElement + ')';
      Doc := LangText('editor.array.insert');
      end;
    'remove': begin
      Signature := 'Remove(Index: Integer)';
      Doc := LangText('editor.array.remove');
      end;
    'delete': begin
      Signature := 'Delete(Start: Integer, End: Integer)';
      Doc := LangText('editor.array.delete');
      end;
    'size': begin
      Signature := 'Size(): LongNatural';
      Doc := LangText('editor.array.size');
      end;
    'resize': begin
      Signature := 'Resize(Size: Integer)';
      Doc := LangText('editor.array.resize');
      end;
    'clear': begin
      Signature := 'Clear()';
      Doc := LangText('editor.array.clear');
      end;
    'fill': begin
      Signature := 'Fill(Value: ' + AElement + ')';
      Doc := LangText('editor.array.fill');
      end;
    'get': begin
      Signature := 'Get(Index: Integer): ' + AElement;
      Doc := LangText('editor.array.get');
      end;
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
  Members, Other, Home: TList;
  HomeToks: TLToks;
  Sym, Only: TLSym;
  I, Count: SizeInt;
begin
  Result := False;
  VM := TTopazXVirtualMachine(AVM);
  TypeName := LangReceiverType(VM, ASyms, AToks, AChain, ALine, Native, Home, HomeToks);
  if TypeName <> '' then begin
    Members := TList.Create;
    try
      LangCollectMembers(Home, TypeName, Members, 0);
      for I := 0 to Members.Count - 1 do
        if SameText(TLSym(Members[I]).Name, AName) then begin
          Sym := TLSym(Members[I]);
          AResult := SysStringArray(AVM, [Sym.Kind, Sym.Sig, Sym.Doc, Sym.Parent]);
          exit(True);
        end;
    finally
      Members.Free;
    end;
    if LangPackageImport(VM, HomeToks, TypeName, Element, Only, Other) then begin
      Members := TList.Create;
      try
        LangCollectMembers(Other, Only.Name, Members, 0);
        for I := 0 to Members.Count - 1 do
          if SameText(TLSym(Members[I]).Name, AName) then begin
            Sym := TLSym(Members[I]);
            AResult := SysStringArray(AVM, [Sym.Kind, Sym.Sig, Sym.Doc, Sym.Parent]);
            exit(True);
          end;
      finally
        Members.Free;
      end;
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
  if (Native <> nil) and LangNativeMember(Native.WithoutAlias, AName, Kind, Signature, Params,
    Returned) then begin
    if TypeName = '' then
      TypeName := LangNativeTypeLabel(Native);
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

type
  TLBinding = array of SizeInt;

procedure LangBind(AVM: TTopazXVirtualMachine; const AText: UnicodeString; const AToks: TLToks; ASyms: TList;
  AWanted: TStringList; out ABind: TLBinding; out ADecl: TLBinding);
var
  Map, Rows, Owners, Reach, Group, Seen, ExtraAt, ExtraSeen, ExtraReach: TLBinding;
  Count, RowCount, Extras: SizeInt;
  Names, Chains: TStringList;
  Empty: TList;
  Stack: TLBinding;
  Depth, I, N, K, T: SizeInt;
  S: TLSym;
  Key, Part: String;
  Slot: Integer;
  Inferred: Boolean;

  function Tok(AIndex: SizeInt): UnicodeString;
  begin
    if (AIndex >= 0) and (AIndex < Count) then
      Result := AToks[Map[AIndex]].Low
    else
      Result := '';
  end;

  function LineOf(AIndex: SizeInt): Integer;
  begin
    Result := AToks[Map[AIndex]].Line;
  end;

  function Named(const ALow: UnicodeString): TList;
  var
    Q: Integer;
  begin
    if Names.Find(UTF8Encode(ALow), Q) then
      Result := TList(Names.Objects[Q])
    else
      Result := nil;
  end;

  function TypeSym(const AName: UnicodeString): SizeInt;
  var
    Same: TList;
    Q: SizeInt;
  begin
    Result := -1;
    Same := Named(LowerCase(AName));
    if Same = nil then
      exit;
    for Q := 0 to Same.Count - 1 do
      if TLSym(ASyms[PtrInt(Same[Q])]).Kind = 'type' then
        exit(PtrInt(Same[Q]));
  end;

  function IsMember(AIndex: SizeInt): Boolean;
  var
    V: TLSym;
  begin
    V := TLSym(ASyms[AIndex]);
    Result := (V.Parent <> '') and (V.Kind <> 'param') and (TypeSym(V.Parent) >= 0) and
      ((Owners[AIndex] < 0) or (V.Kind = 'enummember'));
  end;

  function Root(AType: SizeInt): SizeInt;
  begin
    Result := AType;
    while Group[Result] <> Result do
      Result := Group[Result];
    Group[AType] := Result;
  end;

  function MemberOf(const AType, ALow: UnicodeString; ALevel: Integer): SizeInt;
  var
    Same: TList;
    Q, At: SizeInt;
    Base: String;
    Found: SizeInt;
  begin
    Result := -1;
    At := TypeSym(AType);
    if (At >= 0) and (TLSym(ASyms[At]).Bases <> '') and (ALevel < 6) then
      for Base in SplitString(String(UTF8Encode(TLSym(ASyms[At]).Bases)), ',') do begin
        Found := MemberOf(TopazUTF8Decode(Trim(Base)), ALow, ALevel + 1);
        if Found >= 0 then
          exit(Found);
      end;
    Same := Named(ALow);
    if Same = nil then
      exit;
    for Q := 0 to Same.Count - 1 do
      if IsMember(PtrInt(Same[Q])) and SameText(TLSym(ASyms[PtrInt(Same[Q])]).Parent, AType) then
        exit(PtrInt(Same[Q]));
  end;

  function Canon(AIndex: SizeInt): SizeInt;
  var
    Same: TList;
    Q: SizeInt;
    V, O: TLSym;
  begin
    Result := AIndex;
    if AIndex < 0 then
      exit;
    V := TLSym(ASyms[AIndex]);
    if IsMember(AIndex) then begin
      Same := Named(LowerCase(V.Name));
      for Q := 0 to Same.Count - 1 do
        if IsMember(PtrInt(Same[Q])) and
          (Root(TypeSym(TLSym(ASyms[PtrInt(Same[Q])]).Parent)) = Root(TypeSym(V.Parent))) then
          exit(PtrInt(Same[Q]));
      exit;
    end;
    if not V.IsFunc then
      exit;
    Same := Named(LowerCase(V.Name));
    for Q := 0 to Same.Count - 1 do begin
      O := TLSym(ASyms[PtrInt(Same[Q])]);
      if O.IsFunc and (O.Parent = V.Parent) and (Owners[PtrInt(Same[Q])] = Owners[AIndex]) then
        exit(PtrInt(Same[Q]));
    end;
  end;

  function DeclToken(AIndex: SizeInt): SizeInt;
  var
    V: TLSym;
    Lo, Hi, Mid: SizeInt;
    Wanted: UnicodeString;
  begin
    Result := -1;
    V := TLSym(ASyms[AIndex]);
    Wanted := LowerCase(V.Name);
    Lo := 0;
    Hi := Count;
    while Lo < Hi do begin
      Mid := (Lo + Hi) div 2;
      if (LineOf(Mid) < V.Line) or ((LineOf(Mid) = V.Line) and (AToks[Map[Mid]].Col < V.Col)) then
        Lo := Mid + 1
      else
        Hi := Mid;
    end;
    while (Lo < Count) and (LineOf(Lo) = V.Line) do begin
      if (AToks[Map[Lo]].Kind = 'i') and (Tok(Lo) = Wanted) then
        exit(Lo);
      Inc(Lo);
    end;
  end;

  function RowOf(AToken: SizeInt): SizeInt;
  var
    Lo, Hi, Mid: SizeInt;
  begin
    Lo := 0;
    Hi := RowCount - 1;
    while Lo < Hi do begin
      Mid := (Lo + Hi + 1) div 2;
      if Rows[Mid] <= AToken then
        Lo := Mid
      else
        Hi := Mid - 1;
    end;
    Result := Lo;
  end;

  function Settled(AToken: SizeInt): SizeInt;
  var
    Level: SizeInt;
  begin
    if ((Tok(AToken + 1) = ':=') or (Tok(AToken + 1) = '=')) and (Tok(AToken + 2) = '^') then
      exit(AToken);
    Level := 0;
    Result := AToken + 1;
    while Result < Count - 1 do begin
      if (Tok(Result) = '(') or (Tok(Result) = '[') or (Tok(Result) = '#[') then
        Inc(Level)
      else if (Tok(Result) = ')') or (Tok(Result) = ']') then
        Dec(Level);
      if (Level <= 0) and ((Tok(Result) = ';') or (Tok(Result) = 'do')) then
        break;
      Inc(Result);
    end;
  end;

  function Dedent(AToken: SizeInt; ACap: Integer): Integer;
  var
    Row, Q: SizeInt;
    Indent, Col: Integer;
    Header: Boolean;
  begin
    Result := ACap;
    Row := RowOf(AToken);
    Indent := AToks[Map[Rows[Row]]].Col;
    Header := Tok(Rows[Row]) = 'for';
    for Q := Row + 1 to RowCount - 1 do begin
      Col := AToks[Map[Rows[Q]]].Col;
      if (Col < Indent) or (Header and (Col <= Indent)) then begin
        if Header and (Tok(Rows[Q]) = 'end') then
          exit(LineOf(Rows[Q]));
        exit(LineOf(Rows[Q]) - 1);
      end;
    end;
  end;

  procedure Extra(AToken, AVisible: SizeInt; AReach: Integer);
  var
    Where: Integer;
  begin
    if (ABind[Map[AToken]] <> -2) or not AWanted.Find(UTF8Encode(Tok(AToken)), Where) then
      exit;
    if Extras = Length(ExtraAt) then begin
      SetLength(ExtraAt, Extras * 2 + 8);
      SetLength(ExtraSeen, Extras * 2 + 8);
      SetLength(ExtraReach, Extras * 2 + 8);
    end;
    ExtraAt[Extras] := AToken;
    ExtraSeen[Extras] := AVisible;
    ExtraReach[Extras] := AReach;
    Inc(Extras);
    ABind[Map[AToken]] := -100 - Map[AToken];
  end;

  procedure Collect;
  var
    T, Q, R, Row: SizeInt;
    Level, Indent, Reach_: Integer;
  begin
    for T := 0 to Count - 2 do begin
      if ((Tok(T) = 'var') or (Tok(T) = 'const')) and (AToks[Map[T + 1]].Kind = 'i') then begin
        Q := T + 1;
        repeat
          Extra(Q, Settled(Q), Dedent(Q, MaxInt));
          Inc(Q, 2);
        until (Tok(Q - 1) <> ',') or (Q >= Count) or (AToks[Map[Q]].Kind <> 'i');
      end else if (Tok(T) = '^') and ((Tok(T + 1) = 'function') or (Tok(T + 1) = 'generator')) and
        (Tok(T + 2) = '(') then begin
        Row := RowOf(T);
        Indent := AToks[Map[Rows[Row]]].Col;
        Reach_ := MaxInt;
        for R := Row + 1 to RowCount - 1 do
          if AToks[Map[Rows[R]]].Col <= Indent then begin
            Reach_ := LineOf(Rows[R]);
            break;
          end;
        Level := 1;
        Q := T + 3;
        while (Q < Count) and (Level > 0) do begin
          if Tok(Q) = '(' then
            Inc(Level)
          else if Tok(Q) = ')' then
            Dec(Level)
          else if (AToks[Map[Q]].Kind = 'i') and (Level = 1) and ((Tok(Q - 1) = '(') or
            (Tok(Q - 1) = ',')) then
            Extra(Q, Q, Reach_);
          Inc(Q);
        end;
      end;
    end;
  end;

  function LastLine(AIndex, AToken: SizeInt): Integer;
  begin
    Result := MaxInt;
    if Owners[AIndex] >= 0 then
      Result := TLSym(ASyms[Owners[AIndex]]).EndLine;
    if TLSym(ASyms[AIndex]).Kind <> 'param' then
      Result := Dedent(AToken, Result);
  end;

  function Plain(AToken: SizeInt; const ALow: UnicodeString): SizeInt;
  var
    Same: TList;
    Q, At, Best: SizeInt;
    V: TLSym;
    Line: Integer;
  begin
    Result := -1;
    Line := LineOf(AToken);
    Best := -1;
    Same := Named(ALow);
    if Same = nil then
      Same := Empty;
    for Q := 0 to Same.Count - 1 do begin
      At := PtrInt(Same[Q]);
      V := TLSym(ASyms[At]);
      if (V.Kind = 'module') or IsMember(At) then
        continue;
      if (ADecl[At] >= 0) and (AToken > Seen[At]) and (ADecl[At] > Best) and (Line <= Reach[At]) then begin
        Best := ADecl[At];
        Result := At;
      end;
    end;
    for Q := 0 to Extras - 1 do
      if (Tok(ExtraAt[Q]) = ALow) and (AToken > ExtraSeen[Q]) and (ExtraAt[Q] > Best) and
        (Line <= ExtraReach[Q]) then begin
        Best := ExtraAt[Q];
        Result := -100 - Map[ExtraAt[Q]];
      end;
    if (Result <> -1) then
      exit;
    for Q := 0 to Same.Count - 1 do begin
      At := PtrInt(Same[Q]);
      V := TLSym(ASyms[At]);
      if (V.Kind = 'module') or (V.Kind = 'param') or (Owners[At] >= 0) or IsMember(At) or
        (V.Parent <> '') then
        continue;
      if (Result < 0) or (ADecl[At] <= AToken) then
        Result := At;
    end;
  end;

  function ChainBefore(AToken: SizeInt): TStringArray;
  var
    Q, Level, N, I: SizeInt;
    Parts: array[0..15] of String;
  begin
    Result := nil;
    N := 0;
    Q := AToken - 1;
    while (Q > 0) and (Tok(Q) = '.') and (N <= High(Parts)) do begin
      Dec(Q);
      while (Q > 0) and ((Tok(Q) = ')') or (Tok(Q) = ']')) do begin
        Level := 0;
        while Q >= 0 do begin
          if (Tok(Q) = ')') or (Tok(Q) = ']') then
            Inc(Level)
          else if (Tok(Q) = '(') or (Tok(Q) = '[') or (Tok(Q) = '#[') then
            Dec(Level);
          if Level = 0 then
            break;
          Dec(Q);
        end;
        Dec(Q);
      end;
      if (Q < 0) or (AToks[Map[Q]].Kind <> 'i') then
        break;
      Parts[N] := UTF8Encode(AToks[Map[Q]].Text);
      Inc(N);
      Dec(Q);
    end;
    SetLength(Result, N);
    for I := 0 to N - 1 do
      Result[N - 1 - I] := Parts[I];
  end;

  function Dotted(AToken: SizeInt; const ALow: UnicodeString): SizeInt;
  var
    Home: TList;
    HomeToks: TLToks;
    Same, Types: TList;
    Q, At, Only: SizeInt;
    Chain: TStringArray;
    Receiver, Cached: UnicodeString;
    Native: TTopazXType;
    Line: Integer;
    CacheKey: String;
    Where: Integer;
    Fn: TLSym;
    Head: UnicodeString;
  begin
    Result := -1;
    Same := Named(ALow);
    if Same = nil then
      exit;
    Only := -1;
    Types := TList.Create;
    try
      for Q := 0 to Same.Count - 1 do begin
        At := PtrInt(Same[Q]);
        if not IsMember(At) then
          continue;
        At := Canon(At);
        if Types.IndexOf(Pointer(At)) < 0 then
          Types.Add(Pointer(At));
        Only := At;
      end;
      if Only < 0 then
        exit;
      Line := LineOf(AToken);
      Chain := ChainBefore(AToken);
      Receiver := '';
      Native := nil;
      if (Length(Chain) = 1) and (TypeSym(TopazUTF8Decode(Chain[0])) >= 0) then
        Receiver := TopazUTF8Decode(Chain[0])
      else if Length(Chain) > 0 then begin
        Head := LowerCase(TopazUTF8Decode(Chain[0]));
        Fn := LangInnermost(ASyms, Line, True);
        CacheKey := IntToStr(PtrUInt(Fn));
        for Q := 0 to High(Chain) do
          CacheKey := CacheKey + '.' + LowerCase(Chain[Q]);
        if Chains.Find(CacheKey, Where) then
          Receiver := TLSym(Chains.Objects[Where]).TypeName
        else begin
          At := -1;
          if Head = 'self' then begin
            Fn := LangInnermost(ASyms, Line, False);
            if (Fn <> nil) and not Fn.IsType then
              Fn := LangFindType(ASyms, Fn.Parent);
            if Fn <> nil then
              Receiver := Fn.Name;
          end else
            At := Plain(AToken - 2 * Length(Chain), Head);
          if (Length(Chain) = 1) and (Head = 'self') then begin
          end else if (Length(Chain) = 1) and (At >= 0) and (TypeSym(TLSym(ASyms[At]).TypeName) >= 0) then
            Receiver := TLSym(ASyms[At]).TypeName
          else if (Length(Chain) = 1) and (At >= 0) and (TLSym(ASyms[At]).TypeName = '') and
            (TypeSym(TLSym(ASyms[At]).Expr) >= 0) then
            Receiver := TLSym(ASyms[At]).Expr
          else begin
            if (At >= 0) and (TLSym(ASyms[At]).TypeName = '') and not Inferred then begin
              LangInferFor(AVM, AText, -1);
              Inferred := True;
            end;
            Receiver := LangReceiverType(AVM, ASyms, AToks, Chain, Line, Native, Home, HomeToks);
            if (Receiver = '') and (Native <> nil) then
              Receiver := '!';
          end;
          Fn := TLSym.Create;
          Fn.TypeName := Receiver;
          Chains.AddObject(CacheKey, Fn);
        end;
      end;
      if Tok(AToken - 2) = ']' then begin
        if SameText(Copy(Receiver, 1, 9), 'array of ') then
          Receiver := Trim(Copy(Receiver, 10, Length(Receiver)))
        else
          Receiver := '';
      end;
      if SameText(Receiver, 'auto') then
        Receiver := '';
      if Receiver = '' then begin
        if Types.Count = 1 then
          Result := Only;
      end else
        Result := Canon(MemberOf(Receiver, ALow, 0));
    finally
      Types.Free;
    end;
  end;

  function Argument(AToken: SizeInt; const ALow: UnicodeString; out AIs: Boolean): SizeInt;
  var
    Q, Level, At: SizeInt;
    Callee: UnicodeString;
    Same: TList;
  begin
    Result := -1;
    AIs := False;
    if (Tok(AToken + 1) <> ':=') or ((Tok(AToken - 1) <> '(') and (Tok(AToken - 1) <> ',')) then
      exit;
    Level := 0;
    Q := AToken - 1;
    while Q >= 0 do begin
      if (Tok(Q) = ')') or (Tok(Q) = ']') then
        Inc(Level)
      else if (Tok(Q) = '(') or (Tok(Q) = '[') or (Tok(Q) = '#[') then begin
        if Level = 0 then
          break;
        Dec(Level);
      end else if (Level = 0) and (Tok(Q) = ';') then
        exit;
      Dec(Q);
    end;
    if (Q < 1) or (Tok(Q) <> '(') or (AToks[Map[Q - 1]].Kind <> 'i') or
      (Pos(' ' + Tok(Q - 1) + ' ',
      ' then else and or not xor return in is as if while until case of do begin ') > 0) then
      exit;
    AIs := True;
    Callee := Tok(Q - 1);
    if Tok(Q - 2) = '@' then
      exit(MemberOf(Callee, ALow, 0));
    Same := Named(ALow);
    if Same = nil then
      exit;
    for Q := 0 to Same.Count - 1 do begin
      At := PtrInt(Same[Q]);
      if (TLSym(ASyms[At]).Kind = 'param') and SameText(TLSym(ASyms[At]).Parent, Callee) then
        exit(At);
    end;
    if TypeSym(Callee) >= 0 then
      Result := MemberOf(Callee, ALow, 0);
  end;

  function InSetter(AToken: SizeInt): Boolean;
  var
    Q: SizeInt;
    Word: UnicodeString;
  begin
    Result := False;
    Q := AToken - 1;
    while Q >= 0 do begin
      Word := Tok(Q);
      if (Word = 'set') and (Tok(Q - 1) <> '.') then
        exit(True);
      if (Word = 'method') or (Word = 'function') or (Word = 'constructor') or (Word = 'destructor') or
        (Word = 'property') or (Word = 'get') then
        exit;
      Dec(Q);
    end;
  end;

  function InUse(AToken: SizeInt): Boolean;
  var
    Q: SizeInt;
  begin
    Q := AToken - 1;
    while (Q >= 0) and ((Tok(Q) = '.') or (AToks[Map[Q]].Kind = 'i')) do begin
      if Tok(Q) = 'use' then
        exit(True);
      Dec(Q);
    end;
    Result := False;
  end;

var
  Named_, Is_: Boolean;
  Low, Single: UnicodeString;
  Where: Integer;
begin
  Map := nil;
  Rows := nil;
  SetLength(Map, Length(AToks));
  SetLength(Rows, Length(AToks));
  ABind := nil;
  SetLength(ABind, Length(AToks));
  Count := 0;
  RowCount := 0;
  Inferred := False;
  for I := 0 to High(AToks) do begin
    ABind[I] := -2;
    if AToks[I].Kind in ['c', 'd'] then
      continue;
    Map[Count] := I;
    if (Count = 0) or (AToks[Map[Count - 1]].Line <> AToks[I].Line) then begin
      Rows[RowCount] := Count;
      Inc(RowCount);
    end;
    Inc(Count);
  end;
  ADecl := nil;
  Owners := nil;
  Reach := nil;
  Stack := nil;
  SetLength(ADecl, ASyms.Count);
  SetLength(Owners, ASyms.Count);
  SetLength(Reach, ASyms.Count);
  Seen := nil;
  SetLength(Seen, ASyms.Count);
  ExtraAt := nil;
  ExtraSeen := nil;
  ExtraReach := nil;
  Extras := 0;
  Empty := TList.Create;
  SetLength(Stack, ASyms.Count);
  Names := TLangList.Create;
  Chains := TLangList.Create;
  try
    Names.Sorted := True;
    Chains.Sorted := True;
    Single := '';
    if AWanted.Count = 1 then
      Single := TopazUTF8Decode(AWanted[0]);
    Depth := 0;
    for I := 0 to ASyms.Count - 1 do begin
      S := TLSym(ASyms[I]);
      while (Depth > 0) and (TLSym(ASyms[Stack[Depth - 1]]).EndLine < S.Line) do
        Dec(Depth);
      Owners[I] := -1;
      for N := Depth - 1 downto 0 do
        if TLSym(ASyms[Stack[N]]).Name = S.Parent then begin
          Owners[I] := Stack[N];
          break;
        end;
      if S.IsFunc then begin
        Stack[Depth] := I;
        Inc(Depth);
      end;
      Key := UTF8Encode(LowerCase(S.Name));
      if not Names.Find(Key, Slot) then
        Slot := Names.AddObject(Key, TList.Create);
      TList(Names.Objects[Slot]).Add(Pointer(I));
    end;
    Group := nil;
    SetLength(Group, ASyms.Count);
    for I := 0 to ASyms.Count - 1 do
      Group[I] := I;
    for I := 0 to ASyms.Count - 1 do begin
      S := TLSym(ASyms[I]);
      if (S.Kind <> 'type') or (S.Bases = '') then
        continue;
      for Part in SplitString(String(UTF8Encode(S.Bases)), ',') do begin
        N := TypeSym(TopazUTF8Decode(Trim(Part)));
        if N >= 0 then
          Group[Root(N)] := Root(I);
      end;
    end;
    for I := 0 to ASyms.Count - 1 do begin
      ADecl[I] := -1;
      Reach[I] := -1;
      if not AWanted.Find(UTF8Encode(LowerCase(TLSym(ASyms[I]).Name)), Where) then
        continue;
      ADecl[I] := DeclToken(I);
      if ADecl[I] >= 0 then begin
        Reach[I] := LastLine(I, ADecl[I]);
        S := TLSym(ASyms[I]);
        if (S.Kind = 'var') or (S.Kind = 'const') then
          Seen[I] := Settled(ADecl[I])
        else
          Seen[I] := ADecl[I];
      end;
    end;
    for I := 0 to ASyms.Count - 1 do
      if ADecl[I] >= 0 then
        ABind[Map[ADecl[I]]] := Canon(I);
    Collect;
    for T := 0 to Count - 1 do begin
      K := Map[T];
      if (AToks[K].Kind <> 'i') or (ABind[K] <> -2) then
        continue;
      Low := AToks[K].Low;
      if Single <> '' then begin
        if Low <> Single then
          continue;
      end else if not AWanted.Find(UTF8Encode(Low), Where) then
        continue;
      if InUse(T) or ((Low = 'value') and (Tok(T - 1) <> '.') and InSetter(T)) then
        ABind[K] := -1
      else if Tok(T - 1) = '.' then
        ABind[K] := Dotted(T, Low)
      else begin
        N := Argument(T, Low, Is_);
        if Is_ then
          ABind[K] := Canon(N)
        else
          ABind[K] := Canon(Plain(T, Low));
      end;
    end;
    for I := 0 to ASyms.Count - 1 do
      if ADecl[I] >= 0 then
        ADecl[I] := Map[ADecl[I]];
  finally
    for I := 0 to Names.Count - 1 do
      Names.Objects[I].Free;
    Names.Free;
    for I := 0 to Chains.Count - 1 do
      Chains.Objects[I].Free;
    Chains.Free;
    Empty.Free;
  end;
end;

function LangBindAt(AVM: TTopazXVirtualMachine; const AText: UnicodeString; const AToks: TLToks; ASyms: TList;
  AToken: SizeInt; out ABind, ADecl: TLBinding): SizeInt;
var
  Wanted: TStringList;
begin
  Wanted := TLangList.Create;
  try
    Wanted.Sorted := True;
    Wanted.Add(UTF8Encode(AToks[AToken].Low));
    LangBind(AVM, AText, AToks, ASyms, Wanted, ABind, ADecl);
  finally
    Wanted.Free;
  end;
  Result := ABind[AToken];
end;

function LangTypeMember(AVM: TTopazXVirtualMachine; const AToks: TLToks; ASyms: TList; const AType,
  AName: UnicodeString;
  ADepth: Integer; out AResult: TTopazXObject): Boolean;
var
  Holder, Sym: TLSym;
  I: SizeInt;
  Bases: TStringArray;
  Base: String;
  Module, Real, Alias, Kind, Signature, Params: UnicodeString;
  Decl: SizeInt;
  FileName: String;
  Native: TTopazXModule;
  NType, Returned: TTopazXType;
begin
  Result := False;
  AResult := nil;
  if (ADepth > 8) or (AType = '') then
    exit;
  Holder := LangFindType(ASyms, AType);
  if Holder <> nil then begin
    for I := 0 to ASyms.Count - 1 do begin
      Sym := TLSym(ASyms[I]);
      if (Sym.Kind <> 'param') and SameText(Sym.Parent, Holder.Name) and SameText(Sym.Name, AName) then begin
        AResult := SysStringArray(AVM, [Sym.Kind, Sym.Sig, Sym.Doc, Sym.Parent]);
        exit(True);
      end;
    end;
    if Holder.Bases <> '' then begin
      Bases := SplitString(String(UTF8Encode(Holder.Bases)), ',');
      for Base in Bases do
        if LangTypeMember(AVM, AToks, ASyms, TopazUTF8Decode(Trim(Base)), AName, ADepth + 1, AResult) then
          exit(True);
    end;
    exit;
  end;
  Real := AType;
  if LangImportEntry(AVM, AToks, -1, AType, Module, Real, Alias, Decl) then
    if not SameText(Copy(Module, 1, 5), 'core.') and LangModuleFile(AVM, Module, FileName) then
      exit(LangTypeMember(AVM, AToks, LangFileSyms(FileName), Real, AName, ADepth + 1, AResult));
  if Real = '' then
    Real := AType;
  Native := AVM.Modules.Find(Hash('CORE.GUI'));
  NType := nil;
  if Native <> nil then
    NType := Native.Types.Find(Hash(TopazUpperCase(Real)));
  if (NType <> nil) and LangNativeMember(NType.WithoutAlias, AName, Kind, Signature, Params,
    Returned) then begin
    AResult := SysStringArray(AVM, [Kind, Signature, '', Real]);
    Result := True;
  end;
end;

function LangMemberFallback(AVM: TTopazVirtualMachineBase; ASyms: TList; const AToks: TLToks; const AText,
  AName: UnicodeString;
  const AChain: TStringArray; ALine: Integer; out AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
  TypeName, Head, Module, Real, Alias, Owners: UnicodeString;
  Native: TTopazXType;
  Sym, Only: TLSym;
  I, Decl: SizeInt;
  Home: TList;
  HomeToks: TLToks;
  Library_: TTopazXModule;
begin
  Result := True;
  VM := TTopazXVirtualMachine(AVM);
  Head := '';
  if Length(AChain) > 0 then
    Head := TopazUTF8Decode(AChain[0]);
  if SameText(Head, 'core') then begin
    if Length(AChain) = 1 then
      AResult := SysStringArray(AVM, ['module', 'module Core.' + AName,
        LangTextArgs('editor.doc.builtinModule', ['Core.' + AName]), ''])
    else
      AResult := LangImportCard(AVM, 'Core.' + TopazUTF8Decode(AChain[1]), AName, AName);
    exit;
  end;
  if SameText(Head, 'system') and (Length(AChain) = 1) then begin
    AResult := LangImportCard(AVM, 'System', AName, AName);
    exit;
  end;
  TypeName := '';
  Home := ASyms;
  HomeToks := AToks;
  if Length(AChain) > 0 then
    TypeName := LangReceiverType(VM, ASyms, AToks, AChain, ALine, Native, Home, HomeToks);
  if (TypeName <> '') and LangTypeMember(VM, HomeToks, Home, TypeName, AName, 0, AResult) then
    exit;
  if (Length(AChain) = 1) and LangImportEntry(VM, AToks, -1, Head, Module, Real, Alias, Decl) then begin
    Library_ := VM.Modules.Find(Hash(TopazUpperCase(Module)));
    Native := nil;
    if Library_ <> nil then
      Native := Library_.Types.Find(Hash(TopazUpperCase(Real)));
    if (Native <> nil) and (Native.WithoutAlias is TTopazXTypeEnum) then begin
      AResult := SysStringArray(AVM, ['enummember', Real + '.' + AName,
        LangTextArgs('editor.doc.importedFrom', [Module]), Real]);
      exit;
    end;
  end;
  Only := nil;
  Owners := '';
  for I := 0 to ASyms.Count - 1 do begin
    Sym := TLSym(ASyms[I]);
    if (Sym.Parent <> '') and (Sym.Kind <> 'param') and SameText(Sym.Name, AName) and
      (LangFindType(ASyms, Sym.Parent) <> nil) then begin
      if Only = nil then
        Only := Sym;
      if Owners <> '' then
        Owners := Owners + ', ';
      Owners := Owners + '`' + Sym.Parent + '`';
    end;
  end;
  if Only <> nil then
    AResult := SysStringArray(AVM, [Only.Kind, Only.Sig,
      Only.Doc + #10#10 + LangTextArgs('editor.doc.unknownReceiverDeclared', [Owners]), Only.Parent])
  else
    AResult := SysStringArray(AVM, ['member', AName, LangText('editor.doc.unknownReceiver'), '']);
end;

function LangBuiltinNote(const AKey: UnicodeString): UnicodeString;
begin
  Result := '';
  if AKey = 'WINDOWS' then
    Result := LangTextArgs('editor.pre.platform', ['Windows'])
  else if AKey = 'LINUX' then
    Result := LangTextArgs('editor.pre.platform', ['Linux'])
  else if AKey = 'MACOS' then
    Result := LangTextArgs('editor.pre.platform', ['macOS'])
  else if AKey = 'UNIX' then
    Result := LangTextArgs('editor.pre.platform', ['Unix'])
  else if AKey = 'CPU64' then
    Result := LangTextArgs('editor.pre.cpu', ['64'])
  else if AKey = 'CPU32' then
    Result := LangTextArgs('editor.pre.cpu', ['32'])
  else if AKey = 'CPU16' then
    Result := LangTextArgs('editor.pre.cpu', ['16'])
  else if AKey = 'TARGET_CPU' then
    Result := LangText('editor.pre.arch')
  else if AKey = 'TOPAZ_NATIVE' then
    Result := LangText('editor.pre.native')
  else if AKey = 'TOPAZ_VERSION' then
    Result := LangText('editor.pre.version')
  else if (AKey = 'TRUE') or (AKey = 'FALSE') then
    Result := LangText('editor.pre.constant')
  else if AKey = 'DEF' then
    Result := LangText('editor.pre.def')
  else if AKey = 'NDEF' then
    Result := LangText('editor.pre.ndef');
end;

function LangSymbolLine(const ARef: TLRef): UnicodeString;
var
  Key: UnicodeString;
  Entry: TLDefine;
begin
  Key := TopazUpperCase(ARef.Name);
  Entry := Default(TLDefine);
  Entry.Line := -1;
  Entry.Removed := -1;
  if ARef.Def >= 0 then
    Entry := LangCacheDefines[ARef.Def];
  case ARef.State of
    1: Result := LangTextArgs('editor.pre.isFlag', [ARef.Name]);
    2: Result := '`' + ARef.Name + ' = ' + ARef.Value + '` (' + ARef.Typ + ')';
    3: if Entry.Line >= 0 then
      Result := '`' + Entry.Written + Entry.Params + ' := ' + Entry.Body + '`'
       else
         Result := '`' + ARef.Name + '`';
  else
    Result := LangTextArgs('editor.pre.isMissing', [ARef.Name]);
  end;
  if (ARef.State > 0) and (Entry.Line >= 0) then
    Result := Result + ', ' + LangTextArgs('editor.pre.line', [IntToStr(Entry.Line + 1)])
  else if (ARef.State > 0) and (LangBuiltinNote(Key) <> '') then
    Result := Result + ', ' + LangText('editor.pre.builtin')
  else if (ARef.State = 0) and (ARef.Def >= 0) and (Entry.Removed >= 0) then
    Result := Result + ', ' + LangTextArgs('editor.pre.removedOn', [IntToStr(Entry.Removed + 1)]);
  if (ARef.Call <> '') and (ARef.CallValue <> '') then
    Result := Result + ' ' + System.WideChar($2192) + ' `' + ARef.Call + '` = `' + ARef.CallValue + '`';
end;

function LangSymbolDoc(const ARef: TLRef; AHere: Boolean; out ASignature: UnicodeString): UnicodeString;
var
  Key, Note: UnicodeString;
  Entry: TLDefine;
  I, Count: SizeInt;

  procedure Para(const AText: UnicodeString);
  begin
    if AText = '' then
      exit;
    if Result <> '' then
      Result := Result + #10#10;
    Result := Result + AText;
  end;

begin
  Result := '';
  Key := TopazUpperCase(ARef.Name);
  ASignature := ARef.Name;
  if ARef.State = 4 then begin
    Para(LangText('editor.pre.parameter'));
    exit;
  end;
  Note := LangBuiltinNote(Key);
  Entry := Default(TLDefine);
  if ARef.Def >= 0 then
    Entry := LangCacheDefines[ARef.Def];
  if (Key = 'DEF') or (Key = 'NDEF') then
    ASignature := LowerCase(ARef.Name) + '(symbol): Boolean'
  else if (ARef.State > 0) and (ARef.Def >= 0) then begin
    ASignature := 'define ' + Entry.Written + Entry.Params;
    if Entry.Body <> '' then
      ASignature := ASignature + ' := ' + Entry.Body;
  end else if (ARef.State > 0) and (ARef.Value <> '') then
    ASignature := 'define ' + ARef.Name + ' := ' + ARef.Value
  else if ARef.State > 0 then
    ASignature := 'define ' + ARef.Name;
  Para(Entry.Doc);
  Para(Entry.Comment);
  Para(Note);
  if (Key <> 'DEF') and (Key <> 'NDEF') then
    case ARef.State of
      0: if ARef.Def >= 0 then
        Para(LangTextArgs('editor.pre.removed', [IntToStr(Entry.Removed + 1)]))
         else
           Para(LangText('editor.pre.missing'));
      1: Para(LangText('editor.pre.flag'));
      2: Para(LangTextArgs('editor.pre.valueIs', [ARef.Value, ARef.Typ]));
      3: Para(LangText('editor.pre.macro'));
    end;
  if (ARef.Call <> '') and (ARef.CallValue <> '') then
    Para(LangTextArgs('editor.pre.call', [ARef.Call, ARef.CallValue]));
  if (ARef.State > 0) and (ARef.Def >= 0) and not AHere then
    Para(LangTextArgs('editor.pre.definedOn', [IntToStr(Entry.Line + 1)]))
  else if (ARef.State > 0) and (Note <> '') and (Key <> 'DEF') and (Key <> 'NDEF') then
    Para(LangText('editor.pre.builtinSymbol'));
  if (Key <> 'DEF') and (Key <> 'NDEF') then begin
    Count := 0;
    for I := 0 to High(LangCacheRefs) do
      if (LangCacheRefs[I].State <> 4) and (TopazUpperCase(LangCacheRefs[I].Name) = Key) and
        ((ARef.Def < 0) or (LangCacheRefs[I].Line <> Entry.Line)) then
        Inc(Count);
    Para(LangTextArgs('editor.pre.uses', [IntToStr(Count)]));
  end;
end;

function LangDirectiveHover(AVM: TTopazVirtualMachineBase; const AText: UnicodeString; ALine, ACol: Integer;
  out AResult: TTopazXObject): Boolean;
var
  I, R: SizeInt;
  At: TLRegion;
  LineText, Source, Body, Word, Key, Doc, Signature, List, Seen, Item: UnicodeString;
  Q: SizeInt;

  procedure Para(const AValue: UnicodeString);
  begin
    if AValue = '' then
      exit;
    Doc := Doc + #10#10 + AValue;
  end;

begin
  Result := False;
  LangLex(AText);
  for I := 0 to High(LangCacheRefs) do
    if (LangCacheRefs[I].Line = ALine) and (ACol >= LangCacheRefs[I].Col) and
      (ACol < LangCacheRefs[I].EndCol) then begin
      Doc := LangSymbolDoc(LangCacheRefs[I], False, Signature);
      AResult := SysStringArray(AVM, ['directive', Signature, Doc, '']);
      exit(True);
    end;
  for I := 0 to High(LangCacheRegions) do begin
    At := LangCacheRegions[I];
    if (At.Kind <> 20) or (At.Line <> ALine) or (ACol < At.Col) or (ACol >= At.EndCol) then
      continue;
    LineText := LangLine(AText, ALine);
    Source := Copy(LineText, At.Col + 1, At.EndCol - At.Col);
    Body := Trim(Copy(Source, 2, Length(Source) - 2));
    Q := 1;
    while (Q <= Length(Body)) and LangIsIdent(Body[Q]) do
      Inc(Q);
    Word := LowerCase(Copy(Body, 1, Q - 1));
    if (Source = '|!') or (Copy(Body, 1, 1) = '!') then
      Key := 'break'
    else if Word = 'if' then
      Key := 'if'
    else if Word = 'else' then
      Key := 'else'
    else if Word = 'end' then
      Key := 'end'
    else if (Word = 'def') or (Word = 'define') then
      Key := 'define'
    else if (Word = 'ndef') or (Word = 'undefine') then
      Key := 'undefine'
    else if (Word = 'val') or (Word = 'value') then
      Key := 'value'
    else if (Word = 'warn') or (Word = 'warning') then
      Key := 'warning'
    else
      Key := 'error';
    Doc := LangText('editor.pre.' + Key);
    if At.OpenLine >= 0 then
      Para(LangTextArgs('editor.pre.opened', [At.Open, IntToStr(At.OpenLine + 1)]));
    if (At.Condition <> '') and (At.Outcome = 2) then
      Para(LangTextArgs('editor.pre.invalid', [At.Condition]))
    else if (At.Condition <> '') and (At.Outcome >= 0) then begin
      if At.Outcome = 1 then
        Item := 'TRUE'
      else
        Item := 'FALSE';
      Para(LangTextArgs('editor.pre.result', [At.Condition, Item]));
    end;
    if (Key = 'if') or (Key = 'else') then begin
      if At.Live then
        Para(LangText('editor.pre.compiled'))
      else
        Para(LangText('editor.pre.skipped'));
    end;
    if At.Expands <> '' then
      Para(LangTextArgs('editor.pre.expands', [At.Expands]));
    case At.Note of
      1: if At.NoteLine >= 0 then
           Para(LangTextArgs('editor.pre.ignoredLine', [At.Subject, IntToStr(At.NoteLine + 1)]))
         else
           Para(LangTextArgs('editor.pre.ignored', [At.Subject]));
      2: if At.NoteLine >= 0 then
           Para(LangTextArgs('editor.pre.removes', [At.Subject, IntToStr(At.NoteLine + 1)]))
         else
           Para(LangTextArgs('editor.pre.removesBuiltin', [At.Subject]));
      3: Para(LangTextArgs('editor.pre.removesNothing', [At.Subject]));
      4: Para(LangText('editor.pre.inactive'));
    end;
    List := '';
    Seen := ' ';
    if (Key = 'define') and (At.Subject <> '') then begin
      Seen := ' ' + TopazUpperCase(At.Subject) + ' ';
      if (At.Note = 0) and (At.FirstRef <= At.LastRef) then
        Para(LangSymbolDoc(LangCacheRefs[At.FirstRef], True, Signature));
    end;
    for R := At.FirstRef to At.LastRef do begin
      Item := TopazUpperCase(LangCacheRefs[R].Name);
      if (LangCacheRefs[R].State = 4) or (Item = 'DEF') or (Item = 'NDEF') or (Item = 'TRUE') or
        (Item = 'FALSE') or (Pos(' ' + Item + ' ', Seen) > 0) or ((Key = 'undefine') and
        (Item = TopazUpperCase(At.Subject))) then
        continue;
      Seen := Seen + Item + ' ';
      List := List + #10 + '- ' + LangSymbolLine(LangCacheRefs[R]);
    end;
    if List <> '' then
      Para(LangText('editor.pre.symbols') + List);
    AResult := SysStringArray(AVM, ['directive', Source, Doc, '']);
    exit(True);
  end;
end;

function LangLifetimeHover(AVM: TTopazVirtualMachineBase; ASyms: TList; const AToks: TLToks;
  const AText: UnicodeString; AAt: SizeInt; var AResult: TTopazXObject): Boolean;
var
  I, Line: SizeInt;
  Owner, Item: TLSym;
  Signature, Doc, Note, Key: UnicodeString;
begin
  Result := False;
  if (AToks[AAt].Kind <> 'i') or ((AToks[AAt].Low <> 'constructor') and (AToks[AAt].Low <> 'destructor')) or
    (AAt + 1 >= Length(AToks)) or ((AToks[AAt + 1].Text <> ':') and (AToks[AAt + 1].Text <> '(')) then
    exit;
  Line := AToks[AAt].Line;
  Owner := nil;
  for I := 0 to ASyms.Count - 1 do begin
    Item := TLSym(ASyms[I]);
    if Item.IsType and (Item.Line <= Line) and (Item.EndLine >= Line) then
      Owner := Item;
  end;
  if Owner = nil then
    exit;
  Signature := Trim(Copy(LangLine(AText, Line), AToks[AAt].Col + 1, MaxInt));
  if (Signature <> '') and (Signature[Length(Signature)] = ';') then
    Delete(Signature, Length(Signature), 1);
  Doc := '';
  I := AAt - 1;
  if (I >= 0) and (AToks[I].Kind = 'd') then
    Doc := LangDocText(AToks[I].Text) + #10#10;
  Key := 'editor.doc.' + UnicodeString(AToks[AAt].Low);
  Note := LangTextArgs(Key, [Owner.Name]);
  AResult := SysStringArray(AVM, [UnicodeString('constructor'), Signature, Doc + Note, Owner.Name]);
  Result := True;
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
  Bind, Decl: TLBinding;
  B: SizeInt;
  Region: SizeInt;
  Parameters: TLAsmParams;
  ResultReg, ResultType, Note: UnicodeString;
begin
  Result := True;
  LangArgs(AArguments, Text, Line, Col);
  if LangDirectiveHover(AVM, Text, Line, Col, AResult) then
    exit(True);
  if LangAttributeHover(TTopazXVirtualMachine(AVM), Text, Line, Col, AResult) then
    exit(True);
  LangInferFor(TTopazXVirtualMachine(AVM), Text, Line);
  Toks := LangLex(Text);
  T := LangAsmTokenAt(Toks, Line, Col);
  if (T >= 0) and (Toks[T].AsmKind in ['m', 'r']) then begin
    Name := Toks[T].Text;
    if Toks[T].AsmKind = 'm' then begin
      TopazAsmForm(Name, NativeParams);
      Name := Name + ' ' + TopazAsmForm(Toks[T].Text, NativeParams);
    end;
    if Toks[T].AsmKind = 'r' then begin
      Region := LangAsmRegion(Line);
      Parameters := LangAsmParams(Toks, Region, ResultReg, ResultType);
      B := LangAsmParamOf(Parameters, Toks[T].Text);
      if (B >= 0) and LangAsmWrittenBefore(Toks, Region, Toks[T].Text, T) then
        B := -1;
      Note := UnicodeString(LangAsmDescribe(Toks[T].Text));
      if B >= 0 then begin
        Note := LangTextArgs('editor.asm.paramNote', [Parameters[B].Name, Parameters[B].Reg]) + ' ' + Note;
        if LangAsmSameRegister(ResultReg, Toks[T].Text) then
          Note := Note + ' ' + LangText('editor.asm.resultToo');
        AResult := SysStringArray(AVM, ['param', Parameters[B].Name + ': ' + Parameters[B].TypeName, Note, '']);
        exit(True);
      end;
      if (ResultReg <> '') and LangAsmSameRegister(ResultReg, Toks[T].Text) then
        Note := Note + ' ' + LangTextArgs('editor.asm.resultOf', [ResultType]);
      AResult := SysStringArray(AVM, ['keyword', Trim(Name), Note, '']);
      exit(True);
    end;
    AResult := SysStringArray(AVM, ['keyword', Trim(Name), UnicodeString(LangAsmDescribe(Toks[T].Text)), '']);
    exit(True);
  end;
  if (T >= 0) and (Toks[T].AsmKind in ['l', 'd']) then begin
    B := LangAsmLabel(Toks, Toks[T].Low, LangAsmRegion(Line));
    if B >= 0 then
      AResult := SysStringArray(AVM, ['function', Toks[T].Text + ':', LangTextArgs('editor.asm.labelAt',
        [UnicodeString(IntToStr(Toks[B].Line + 1))]), ''])
    else
      AResult := SysStringArray(AVM, ['function', Toks[T].Text, LangText('editor.asm.callName'), '']);
    exit(True);
  end;
  if (T >= 0) and (Toks[T].AsmKind = 't') then begin
    AResult := SysStringArray(AVM, ['type', Toks[T].Text, LangText('editor.asm.typeNote'), '']);
    exit(True);
  end;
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
      if Toks[T].Low = 'yield' then begin
        AResult := SysStringArray(AVM, ['keyword', 'yield', LangText('editor.doc.yield'), '']);
        Found := True;
      end else if UseCtx then begin
        Found := LangImportHover(AVM, Text, Toks, T, AResult);
      end else if LangLifetimeHover(AVM, Syms, Toks, Text, T, AResult) then begin
        Found := True;
      end else if (T > 0) and (Toks[T - 1].Low = 'module') then begin
        AResult := SysStringArray(AVM, ['module', 'module ' + Name, '', '']);
        Found := True;
      end else if (P > 0) and (LineText[P] = '.') then begin
        Chain := LangChainBefore(LineText, P - 1);
        if (Length(Chain) = 2) and (LowerCase(Chain[0]) = 'core') and (LangNatives <> nil) then begin
        end;
        if (Length(Chain) >= 2) and (LowerCase(Chain[0]) = 'core') and (LangNatives <> nil) then begin
          for I := 0 to LangNatives.Count - 1 do begin
            Fields := SplitString(LangNatives[I], '|');
            if (Length(Fields) >= 5) and (UpperCase(Fields[0]) = 'CORE.' +
              UpperCase(UTF8Encode(TopazUTF8Decode(Chain[1])))) and (LowerCase(Fields[1]) = LowerCase(
              UTF8Encode(Name))) then begin
              AResult := SysStringArray(AVM, ['function', TopazUTF8Decode(Fields[2]),
                LangTextArgs('editor.doc.nativeFunction', ['Core.' + LangPretty(TopazUTF8Decode(Chain[1]))])]);
              Found := True;
              break;
            end;
          end;
        end else begin
          TypeName := '';
          Sym := nil;
          if Length(Chain) = 0 then
            Sym := nil
          else if LowerCase(Chain[0]) = 'self' then begin
            Sym := LangInnermost(Syms, Line, False);
            if (Sym <> nil) and not Sym.IsType then
              Sym := LangFindType(Syms, Sym.Parent);
            if Sym <> nil then
              TypeName := Sym.Name;
          end else begin
            Sym := LangResolve(Syms, TopazUTF8Decode(Chain[0]), Line);
            if Sym <> nil then
              TypeName := Sym.TypeName;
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
        B := LangBindAt(TTopazXVirtualMachine(AVM), Text, Toks, Syms, T, Bind, Decl);
        if B >= 0 then
          Sym := TLSym(Syms[B])
        else if B <= -100 then
          Sym := nil
        else
          Sym := LangResolve(Syms, Name, Line);
        if B <= -100 then begin
          I := -100 - B;
          UsePath := (I + 2 < Length(Toks)) and (Toks[I + 1].Text = ':') and (Toks[I + 2].Kind = 'i');
          if UsePath then
            TypeName := Toks[I + 2].Text
          else
            TypeName := 'auto';
          if (I > 0) and ((Toks[I - 1].Low = 'var') or (Toks[I - 1].Low = 'const')) then
            AResult := SysStringArray(AVM, ['var', Toks[I - 1].Low + ' ' + Toks[I].Text + ': ' + TypeName, '',
              ''])
          else
            AResult := SysStringArray(AVM, ['param', Toks[I].Text + ': ' + TypeName, '', '']);
          Found := True;
        end else if (Sym <> nil) and (Sym.Kind <> 'module') then begin
          AResult := SysStringArray(AVM, [Sym.Kind, Sym.Sig, Sym.Doc]);
          Found := True;
        end else if SameText(Name, 'result') and (LangInnermost(Syms, Line, True) <> nil) and
          (LangInnermost(Syms, Line, True).TypeName <> '') then begin
          Sym := LangInnermost(Syms, Line, True);
          AResult := SysStringArray(AVM, ['var', 'var Result: ' + Sym.TypeName,
            LangTextArgs('editor.doc.returnValue', [Sym.Name]), Sym.Name]);
          Found := True;
        end else if LangImportHover(AVM, Text, Toks, T, AResult) then
          Found := True
        else if (Toks[T].Kind = 'i') and LangImportedFunction(TTopazXVirtualMachine(AVM), Toks, Name,
          UseModule, Func) then begin
          if UseModule = '' then
            AResult := SysStringArray(AVM, ['function', LangFunctionSignature(Func, Name),
              LangText('editor.doc.builtinFunction'), ''])
          else
            AResult := SysStringArray(AVM, ['function', LangFunctionSignature(Func, Name),
              LangTextArgs('editor.doc.importedFrom', [UseModule]), UseModule]);
          Found := True;
        end else if (Toks[T].Kind = 'i') and LangBuiltinHover(AVM, Name, AResult) then
          Found := True;
      end;
      if not Found and (P > 0) and (T > 0) and (Toks[T].Kind = 'i') and (LineText[P] = '.') then
        Found := LangMemberHover(AVM, Syms, Toks, Text, Name, LangChainBefore(LineText, P - 1), Line,
          AResult);
      if not Found and (P > 0) and (T > 0) and (Toks[T].Kind = 'i') and (LineText[P] = '.') then
        Found := LangMemberFallback(AVM, Syms, Toks, Text, Name, LangChainBefore(LineText, P - 1), Line,
          AResult);
      if not Found and SameText(Name, 'self') then begin
        Sym := LangInnermost(Syms, Line, False);
        if (Sym <> nil) and not Sym.IsType then
          Sym := LangFindType(Syms, Sym.Parent);
        if Sym = nil then
          for I := 0 to Syms.Count - 1 do
            if TLSym(Syms[I]).IsType and (TLSym(Syms[I]).Line <= Line) then
              Sym := TLSym(Syms[I]);
        if Sym <> nil then begin
          AResult := SysStringArray(AVM, ['var', 'var Self: ' + Sym.Name, Sym.Doc, '']);
          Found := True;
        end;
      end;
      if not Found and SameText(Name, 'core') then begin
        AResult := LangPackageCard(AVM, 'Core');
        Found := True;
      end;
      if not Found and SameText(Name, 'varargs') then begin
        AResult := SysStringArray(AVM, ['keyword', Name, LangText('editor.doc.varargs'), '']);
        Found := True;
      end;
    finally
      LangFreeSyms(Syms);
      Members.Free;
    end;
  end;
  if not Found then
    AResult := SysStringArray(AVM, []);
end;

function LangSignature(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text, LineText, Params: UnicodeString;
  Line, Col, P, Depth, Active, I: Integer;
  Chain: TStringArray;
  Syms, Members, Source, Other, Home: TList;
  HomeToks: TLToks;
  Holder: TLSym;
  Module: UnicodeString;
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
  if LangAttributeSignature(TTopazXVirtualMachine(AVM), Text, Line, Col, AResult) then
    exit(True);
  LangLex(Text);
  if LangAsmInside(Line) then begin
    LineText := LangLine(Text, Line);
    if Col > Length(LineText) then
      Col := Length(LineText);
    Params := Trim(Copy(LineText, 1, Col));
    Depth := Pos(':', Params);
    if (Depth > 0) and (Pos('[', Copy(Params, 1, Depth)) = 0) then
      Params := Trim(Copy(Params, Depth + 1, Length(Params)));
    Depth := Pos(' ', Params);
    if Depth > 0 then begin
      Sig := LowerCase(Copy(Params, 1, Depth - 1));
      Active := 0;
      for I := Depth to Length(Params) do
        if Params[I] = ',' then
          Inc(Active);
      Module := '';
      Sig := Sig + ' ' + TopazAsmForm(Sig, Module);
      Fields := SplitString(UTF8Encode(Trim(Copy(Sig, Pos(' ', Sig) + 1, Length(Sig)))), ',');
      SetLength(Items, 2 + Length(Fields));
      Items[0] := Trim(Sig);
      Items[1] := UnicodeString(IntToStr(Active));
      for I := 0 to High(Fields) do
        Items[2 + I] := TopazUTF8Decode(Trim(Fields[I]));
      if Trim(Copy(Sig, Pos(' ', Sig) + 1, Length(Sig))) = '' then
        SetLength(Items, 2);
      if TopazAsmWordClass(Copy(Sig, 1, Pos(' ', Sig) - 1)) = 'm' then begin
        AResult := SysStringArray(AVM, Items);
        exit(True);
      end;
    end;
    AResult := SysStringArray(AVM, []);
    exit(True);
  end;
  LangInferFor(TTopazXVirtualMachine(AVM), Text, Line);
  LineText := LangLine(Text, Line);
  if Col > Length(LineText) then
    Col := Length(LineText);
  Depth := 0;
  Active := 0;
  P := Col;
  while P > 0 do begin
    if LineText[P] = ')' then
      Inc(Depth)
    else if LineText[P] = '(' then begin
      if Depth = 0 then
        break;
      Dec(Depth);
    end else if (LineText[P] = ',') and (Depth = 0) then
      Inc(Active);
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
              Sig := TopazUTF8Decode(Fields[2]);
              Params := TopazUTF8Decode(Fields[3]);
              break;
            end;
          end;
        end else begin
          Sym := nil;
          Home := Syms;
          if Length(Chain) = 1 then
            Sym := LangResolve(Syms, TopazUTF8Decode(Chain[0]), Line)
          else begin
            TypeName := '';
            if LowerCase(Chain[0]) = 'self' then begin
              Sym := LangInnermost(Syms, Line, False);
              if (Sym <> nil) and not Sym.IsType then
                Sym := LangFindType(Syms, Sym.Parent);
              if Sym <> nil then
                TypeName := Sym.Name;
            end else begin
              Sym := LangResolve(Syms, TopazUTF8Decode(Chain[0]), Line);
              if Sym <> nil then
                if Sym.IsType then
                  TypeName := Sym.Name
                else
                  TypeName := Sym.TypeName;
            end;
            Sym := nil;
            Home := Syms;
            HomeToks := LangLex(Text);
            LangWalkChain(TTopazXVirtualMachine(AVM), Chain, High(Chain) - 1, Line, TypeName, Home, HomeToks);
            if TypeName <> '' then begin
              LangCollectMembers(Home, TypeName, Members, 0);
              for I := 0 to Members.Count - 1 do
                if LowerCase(TLSym(Members[I]).Name) = LowerCase(TopazUTF8Decode(Chain[High(Chain)])) then begin
                  Sym := TLSym(Members[I]);
                  break;
                end;
            end;
          end;
          Source := Home;
          if (Sym <> nil) and (Sym.Kind = 'module') then
            Sym := nil;
          if (Sym = nil) and (Length(Chain) = 1) and
            LangPackageImport(TTopazXVirtualMachine(AVM), LangLex(Text), TopazUTF8Decode(Chain[0]), Module, Sym,
            Other) then
            Source := Other;
          if (Sym = nil) and (Length(Chain) = 2) and (TypeName <> '') and
            LangPackageImport(TTopazXVirtualMachine(AVM), LangLex(Text), TypeName, Module, Holder,
            Other) then begin
            Members.Clear;
            LangCollectMembers(Other, Holder.Name, Members, 0);
            for I := 0 to Members.Count - 1 do
              if SameText(TLSym(Members[I]).Name, TopazUTF8Decode(Chain[1])) then begin
                Sym := TLSym(Members[I]);
                Source := Other;
                break;
              end;
          end;
          if (Sym <> nil) and (Sym.Kind = 'type') then
            for I := 0 to Source.Count - 1 do
              if (TLSym(Source[I]).Kind = 'constructor') and SameText(TLSym(Source[I]).Parent,
                Sym.Name) then begin
                Sym := TLSym(Source[I]);
                break;
              end;
          if (Sym <> nil) and Sym.IsFunc then begin
            Sig := Sym.Sig;
            for I := 0 to Source.Count - 1 do
              if (TLSym(Source[I]).Kind = 'param') and (TLSym(Source[I]).Parent = Sym.Name) and
                (TLSym(Source[I]).Line >= Sym.Line) and (TLSym(Source[I]).Line <= Sym.Line + 3) then begin
                if Params <> '' then
                  Params := Params + ', ';
                Params := Params + TLSym(Source[I]).Sig;
              end;
          end;
        end;
        if (Sig = '') and (Length(Chain) > 1) then begin
          NativeType := LangNativeResolveType(TTopazXVirtualMachine(AVM),
            Text, LangNativeChain(Chain, Length(Chain) - 1), Syms, Line);
          LangNativeMember(NativeType, TopazUTF8Decode(Chain[High(Chain)]),
            NativeKind, Sig, Params, NativeReturn);
        end;
        if Sig <> '' then begin
          Pieces := SplitString(string(UTF8Encode(Params)), ',');
          SetLength(Items, 2 + Length(Pieces));
          Items[0] := LangClean(Sig);
          Items[1] := UnicodeString(IntToStr(Active));
          for I := 0 to High(Pieces) do
            if Params = '' then
              Items[2 + I] := ''
            else
              Items[2 + I] := TopazUTF8Decode(Trim(Pieces[I]));
          if Params = '' then
            SetLength(Items, 2);
          Found := True;
        end;
      finally
        LangFreeSyms(Syms);
        Members.Free;
      end;
    end;
  end;
  if not Found then
    Items := nil;
  AResult := SysStringArray(AVM, Items);
end;

function LangDefinition(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
  Line, Col: Integer;
  Toks: TLToks;
  Syms: TList;
  T: SizeInt;
  Sym: TLSym;
  Bind, Decl: TLBinding;
  B: SizeInt;
begin
  Result := True;
  LangArgs(AArguments, Text, Line, Col);
  Toks := LangLex(Text);
  T := LangAsmTokenAt(Toks, Line, Col);
  if (T >= 0) and (Toks[T].AsmKind in ['l', 'd']) then begin
    B := LangAsmLabel(Toks, Toks[T].Low, LangAsmRegion(Line));
    if B >= 0 then
      AResult := SysStringArray(AVM, [UnicodeString(IntToStr(Toks[B].Line)), UnicodeString(IntToStr(Toks[B].Col))])
    else
      AResult := SysStringArray(AVM, []);
    exit(True);
  end;
  T := LangTokenAt(Toks, Line, Col);
  AResult := nil;
  if T >= 0 then begin
    Syms := LangSymbols(Toks);
    try
      B := LangBindAt(TTopazXVirtualMachine(AVM), Text, Toks, Syms, T, Bind, Decl);
      if B >= 0 then
        Sym := TLSym(Syms[B])
      else if B <= -100 then
        Sym := nil
      else
        Sym := LangResolve(Syms, Toks[T].Text, Line);
      if B <= -100 then
        AResult := SysStringArray(AVM, [UnicodeString(IntToStr(Toks[-100 - B].Line)),
          UnicodeString(IntToStr(Toks[-100 - B].Col))]);
      if Sym <> nil then
        AResult := SysStringArray(AVM, [UnicodeString(IntToStr(Sym.Line)), UnicodeString(IntToStr(Sym.Col))]);
    finally
      LangFreeSyms(Syms);
    end;
  end;
  if AResult = nil then
    AResult := SysStringArray(AVM, []);
end;

procedure LangReferencesCompute(AVM: TTopazVirtualMachineBase; const Text: UnicodeString; Line, Col: Integer;
  out Items: TLangStrings);
var
  Toks: TLToks;
  T, I, B: SizeInt;
  Syms: TList;
  Bind, Decl: TLBinding;
begin
  Toks := LangLex(Text);
  Items := nil;
  T := LangAsmTokenAt(Toks, Line, Col);
  if (T >= 0) and (Toks[T].AsmKind in ['l', 'd']) then begin
    B := LangAsmRegion(Line);
    for I := 0 to High(Toks) do
      if (Toks[I].AsmKind in ['l', 'd']) and (Toks[I].Low = Toks[T].Low) and (B >= 0) and
        (Toks[I].Line > LangAsmFirst[B]) and (Toks[I].Line < LangAsmLast[B]) then begin
        SetLength(Items, Length(Items) + 1);
        Items[High(Items)] := UnicodeString(IntToStr(Toks[I].Line)) + '|' +
          UnicodeString(IntToStr(Toks[I].Col)) + '|' + UnicodeString(IntToStr(Length(Toks[I].Text)));
      end;
    exit;
  end;
  T := LangTokenAt(Toks, Line, Col);
  if T >= 0 then begin
    Syms := LangSymbols(Toks);
    try
      B := LangBindAt(TTopazXVirtualMachine(AVM), Text, Toks, Syms, T, Bind, Decl);
    finally
      LangFreeSyms(Syms);
    end;
    for I := 0 to High(Toks) do
      if (Toks[I].Kind = 'i') and (Toks[I].Low = Toks[T].Low) and (Bind[I] = B) then begin
        SetLength(Items, Length(Items) + 1);
        Items[High(Items)] := UnicodeString(IntToStr(Toks[I].Line)) + '|' +
          UnicodeString(IntToStr(Toks[I].Col)) + '|' + UnicodeString(IntToStr(Length(Toks[I].Text)));
      end;
  end;
end;

function LangReferences(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
  Line, Col: Integer;
  Items: TLangStrings;
begin
  Result := True;
  LangArgs(AArguments, Text, Line, Col);
  LangReferencesCompute(AVM, Text, Line, Col, Items);
  AResult := SysStringArray(AVM, Items);
end;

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
  if T >= 0 then
    AResult := SysStr(AVM, Toks[T].Text)
  else
    AResult := SysStr(AVM, '');
end;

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
    if ALine[I] in ['a'..'z', 'A'..'Z', '0'..'9', '_'] then
      Word := Word + ALine[I]
    else begin
      Flush;
      if ALine[I] = '=' then begin
        Word := '=';
        Flush;
      end;
    end;
  Flush;
end;

function LangFormat(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
type

  { TFrame }

  TFrame = record
    Paren: Boolean;
    Base: Integer;
  end;

  { TBranch }

  TBranch = record
    Frames: array of TFrame;
    Bases, Depths: array of Integer;
    Top, Ifs, Hang, SectionCol, SectionBase, HeadCol, HeadChars, Level, Lead, Nest, Code: Integer;
    WasOperator: Boolean;
  end;
var
  Text, Eol, Output, Source: UnicodeString;
  Toks: TLToks;
  Lines: array of UnicodeString;
  Openers, Indents: array of Integer;
  Stack: array of TFrame;
  IfBase, IfDepth: array of Integer;
  Top, Ifs, Width, Line, T, First, Last, K, Level, Indent, Hang, SectionCol, SectionBase, HeadCol, HeadChars,
    Chars, Branches, N: Integer;
  Verbatim, WasOperator, Opened: Boolean;
  Branch: array of TBranch;
  Directive: UnicodeString;
  Regions: TLRegions;
  Defines: TLDefines;
  Refs: TLRefs;

  function Trimmed(const ASource: UnicodeString): UnicodeString;
  var
    From, Upto: Integer;
  begin
    From := 1;
    Upto := Length(ASource);
    while (From <= Upto) and (ASource[From] <= ' ') do
      Inc(From);
    while (Upto >= From) and (ASource[Upto] <= ' ') do
      Dec(Upto);
    Result := Copy(ASource, From, Upto - From + 1);
  end;

  function Leading(const ASource: UnicodeString): Integer;
  begin
    Result := 0;
    while (Result < Length(ASource)) and ((ASource[Result + 1] = ' ') or (ASource[Result + 1] = #9)) do
      Inc(Result);
  end;

  function Blanks(ACount: Integer): UnicodeString;
  var
    J: Integer;
  begin
    SetLength(Result, ACount);
    for J := 1 to ACount do
      Result[J] := ' ';
  end;

  function IsComment(AIndex: Integer): Boolean;
  begin
    Result := Toks[AIndex].Kind in ['c', 'd'];
  end;

  function Prev(AIndex: Integer): Integer;
  begin
    Result := AIndex - 1;
    while (Result >= 0) and IsComment(Result) do
      Dec(Result);
  end;

  function Next(AIndex: Integer): Integer;
  begin
    Result := AIndex + 1;
    while (Result < Length(Toks)) and IsComment(Result) do
      Inc(Result);
  end;

  function LowAt(AIndex: Integer): UnicodeString;
  begin
    if (AIndex >= 0) and (AIndex < Length(Toks)) then
      Result := Toks[AIndex].Low
    else
      Result := '';
  end;

  function TextAt(AIndex: Integer): UnicodeString;
  begin
    if (AIndex >= 0) and (AIndex < Length(Toks)) then
      Result := Toks[AIndex].Text
    else
      Result := '';
  end;

  function IsOpenParen(const AText: UnicodeString): Boolean;
  begin
    Result := (AText = '(') or (AText = '[') or (AText = '#[');
  end;

  function IsCloseParen(const AText: UnicodeString): Boolean;
  begin
    Result := (AText = ')') or (AText = ']');
  end;

  procedure FindHeader(AKeyword: Integer);
  var
    J, Depth: Integer;
    Before: UnicodeString;
  begin
    Before := LowAt(Prev(AKeyword));
    if (Before = '(') or (Before = ',') or (Before = ':') or (Before = 'event') or (Before = '=') or
      (Before = 'of') then
      exit;
    if TextAt(Next(AKeyword)) = ':' then
      exit;
    J := Prev(AKeyword);
    while (J >= 0) and (Toks[J].Text <> ';') and (Toks[J].Low <> 'end') and (Toks[J].Low <> 'begin') do begin
      if (Toks[J].Low = 'external') or (Toks[J].Low = 'abstract') then
        exit;
      J := Prev(J);
    end;
    Depth := 0;
    J := Next(AKeyword);
    while J < Length(Toks) do begin
      if IsOpenParen(Toks[J].Text) then
        Inc(Depth)
      else if IsCloseParen(Toks[J].Text) then begin
        Dec(Depth);
        if Depth < 0 then
          exit;
      end else if Depth = 0 then begin
        if (Toks[J].Text = '=>') or (Toks[J].Low = 'begin') then
          exit;
        if Toks[J].Text = ';' then begin
          Openers[J] := AKeyword;
          exit;
        end;
      end;
      J := Next(J);
    end;
  end;

  procedure Push(AParen: Boolean; ABase: Integer);
  begin
    if Top >= Length(Stack) then
      SetLength(Stack, Top * 2 + 16);
    Stack[Top].Paren := AParen;
    Stack[Top].Base := ABase;
    Inc(Top);
  end;

  procedure PushIf(ABase: Integer);
  begin
    if Ifs >= Length(IfBase) then begin
      SetLength(IfBase, Ifs * 2 + 16);
      SetLength(IfDepth, Ifs * 2 + 16);
    end;
    IfBase[Ifs] := ABase;
    IfDepth[Ifs] := Top;
    Inc(Ifs);
  end;

  function ContentLevel: Integer;
  begin
    if Top = 0 then
      Result := 0
    else
      Result := Stack[Top - 1].Base + 1;
  end;

  function BaseOf(AParen: Boolean): Integer;
  var
    J: Integer;
  begin
    for J := Top - 1 downto 0 do
      if Stack[J].Paren = AParen then
        exit(Stack[J].Base);
    Result := 0;
  end;

  function StatementHead(AFrom: Integer): Integer;
  var
    Depth: Integer;
  begin
    Depth := 0;
    Result := AFrom - 1;
    while Result >= 0 do begin
      if IsCloseParen(Toks[Result].Text) then
        Inc(Depth)
      else if IsOpenParen(Toks[Result].Text) then begin
        if Depth = 0 then
          exit(-1);
        Dec(Depth);
      end else if Depth = 0 then begin
        if (Toks[Result].Low = 'if') or (Toks[Result].Low = 'for') or (Toks[Result].Low = 'while') then
          exit;
        if (Toks[Result].Text = ';') or (Toks[Result].Low = 'begin') then
          exit(-1);
      end;
      Dec(Result);
    end;
  end;

  function AllBranches: UnicodeString;
  var
    I, J, At, Row: Integer;
    Starts: array of Integer;
  begin
    Regions := nil;
    Defines := nil;
    Refs := nil;
    Result := LangPreprocess(Text, Regions, Defines, Refs);
    Starts := nil;
    SetLength(Starts, 1);
    Starts[0] := 1;
    for I := 1 to Length(Text) do
      if Text[I] = #10 then begin
        SetLength(Starts, Length(Starts) + 1);
        Starts[High(Starts)] := I + 1;
      end;
    UniqueString(Result);
    for I := 0 to High(Regions) do begin
      Row := Regions[I].Line;
      if (Regions[I].Kind <> 19) or (Row > High(Starts)) then
        continue;
      for J := Regions[I].Col to Regions[I].EndCol - 1 do begin
        At := Starts[Row] + J;
        if (At <= Length(Text)) and (At <= Length(Result)) then
          Result[At] := Text[At];
      end;
    end;
  end;

  function DirectiveWord(const ALine: UnicodeString): UnicodeString;
  var
    I: Integer;
    Line: UnicodeString;
  begin
    Result := '';
    Line := Trimmed(ALine);
    if (Length(Line) < 3) or (Line[1] <> '|') or (Line[Length(Line)] <> '|') or
      (Pos(UnicodeString('|'), Copy(Line, 2, Length(Line) - 1)) <> Length(Line) - 1) then
      exit;
    I := 2;
    while (I < Length(Line)) and (Line[I] > ' ') and (Line[I] <> '(') do begin
      Result := Result + Line[I];
      Inc(I);
    end;
    Result := LowerCase(Result);
  end;

  function Shift(ALine, ALevel: Integer): Integer;
  begin
    if Branches = 0 then
      exit(0);
    if Branch[Branches - 1].Code < 0 then begin
      Result := Leading(Lines[ALine]) div Width - ALevel;
      if Result > Branches then
        Result := Branches;
      if Result < 0 then
        Result := 0;
      Branch[Branches - 1].Code := Result;
    end;
    Result := Branch[Branches - 1].Code;
  end;

  function Nested(ALine, ACount: Integer): Integer;
  begin
    if ACount = 0 then
      exit(0);
    Result := Branch[ACount - 1].Nest;
    if Leading(Lines[ALine]) > Branch[ACount - 1].Lead then
      Inc(Result);
  end;

  procedure Remember(var ABranch: TBranch);
  begin
    ABranch.Frames := Copy(Stack);
    ABranch.Bases := Copy(IfBase);
    ABranch.Depths := Copy(IfDepth);
    ABranch.Top := Top;
    ABranch.Ifs := Ifs;
    ABranch.Hang := Hang;
    ABranch.SectionCol := SectionCol;
    ABranch.SectionBase := SectionBase;
    ABranch.HeadCol := HeadCol;
    ABranch.HeadChars := HeadChars;
    ABranch.WasOperator := WasOperator;
  end;

  procedure Restore(const ABranch: TBranch);
  begin
    Stack := Copy(ABranch.Frames);
    IfBase := Copy(ABranch.Bases);
    IfDepth := Copy(ABranch.Depths);
    Top := ABranch.Top;
    Ifs := ABranch.Ifs;
    Hang := ABranch.Hang;
    SectionCol := ABranch.SectionCol;
    SectionBase := ABranch.SectionBase;
    HeadCol := ABranch.HeadCol;
    HeadChars := ABranch.HeadChars;
    WasOperator := ABranch.WasOperator;
  end;

  procedure Process(AIndex: Integer);
  var
    Word, Raw, Before: UnicodeString;
    Block: Boolean;
    Head: Integer;
  begin
    Word := Toks[AIndex].Low;
    Raw := Toks[AIndex].Text;
    Before := LowAt(Prev(AIndex));
    if Openers[AIndex] >= 0 then begin
      Push(False, Indents[Toks[Openers[AIndex]].Line]);
      Opened := True;
      exit;
    end;
    if IsOpenParen(Raw) then begin
      Push(True, Indent);
      exit;
    end;
    if IsCloseParen(Raw) then begin
      if (Top > 0) and Stack[Top - 1].Paren then
        Dec(Top);
      exit;
    end;
    if Toks[AIndex].Kind <> 'i' then
      exit;
    if (Word = 'end') or (Word = 'until') then begin
      while Top > 0 do begin
        Dec(Top);
        if not Stack[Top].Paren then
          break;
      end;
      while (Ifs > 0) and (IfDepth[Ifs - 1] > Top) do
        Dec(Ifs);
      exit;
    end;
    if Word = 'if' then begin
      PushIf(Indent);
      exit;
    end;
    Block := (Word = 'begin') or (Word = 'try') or (Word = 'repeat') or (Word = 'case') or (Word = 'asm');
    if (Word = 'component') or (Word = 'feature') or (Word = 'attribute') or (Word = 'extension') or
      (Word = 'task') then
      Block := Before = '=';
    if Word = 'of' then
      Block := (Before = 'type') or (Before = 'var') or (Before = 'const') or (Before = 'use');
    if Word = 'synchronized' then
      Block := LowAt(Next(AIndex)) <> 'begin';
    if Block then begin
      Head := -1;
      if (Word = 'begin') and ((Before = 'then') or (Before = 'do')) and
        (Toks[Prev(AIndex)].Line = Toks[AIndex].Line) then
        Head := StatementHead(Prev(AIndex));
      if Head >= 0 then
        Push(False, Indents[Toks[Head].Line])
      else
        Push(False, Indent);
      Opened := True;
    end;
  end;

begin
  Result := True;
  Width := Integer(TextInt(AArguments, 1));
  if (Width < 1) or (Width > 8) then
    Width := 2;
  Text := TextArg(AArguments, 0);
  if Pos(UnicodeString(#13#10), Text) > 0 then
    Eol := #13#10
  else
    Eol := #10;

  Lines := nil;
  N := 0;
  K := 1;
  for T := 1 to Length(Text) do
    if Text[T] = #10 then begin
      if N >= Length(Lines) then
        SetLength(Lines, N * 2 + 64);
      Lines[N] := Copy(Text, K, T - K);
      if (Lines[N] <> '') and (Lines[N][Length(Lines[N])] = #13) then
        SetLength(Lines[N], Length(Lines[N]) - 1);
      Inc(N);
      K := T + 1;
    end;
  SetLength(Lines, N + 1);
  Lines[N] := Copy(Text, K, Length(Text) - K + 1);

  LangLex(Text);
  Toks := LangLexChunk(AllBranches, 0);
  Openers := nil;
  SetLength(Openers, Length(Toks));
  for T := 0 to High(Toks) do
    Openers[T] := -1;
  for T := 0 to High(Toks) do
    if Toks[T].Kind = 'i' then
      if (Toks[T].Low = 'function') or (Toks[T].Low = 'method') or (Toks[T].Low = 'constructor') or
        (Toks[T].Low = 'destructor') or (Toks[T].Low = 'operator') or (Toks[T].Low = 'generator') or
        (Toks[T].Low = 'procedure') or ((Toks[T].Low = 'package') and (Prev(T) < 0)) then
        FindHeader(T);

  Indents := nil;
  SetLength(Indents, Length(Lines));
  Stack := nil;
  IfBase := nil;
  IfDepth := nil;
  Top := 0;
  Ifs := 0;
  Hang := 0;
  SectionCol := -1;
  SectionBase := 0;
  WasOperator := False;
  HeadCol := 0;
  HeadChars := 0;
  Branches := 0;
  Branch := nil;
  Output := '';
  T := 0;
  Last := -1;
  for Line := 0 to High(Lines) do begin
    Verbatim := ((Last >= 0) and (Toks[Last].EndLine >= Line) and (Toks[Last].Line < Line)) or LangAsmInside(Line);
    while (T < Length(Toks)) and (Toks[T].Line < Line) do
      Inc(T);
    First := T;
    while (First < Length(Toks)) and (Toks[First].Line = Line) and IsComment(First) do
      Inc(First);
    if (First >= Length(Toks)) or (Toks[First].Line <> Line) then
      First := -1;
    Level := ContentLevel;
    Indent := Level + Hang;
    if First >= 0 then begin
      if (Toks[First].Low = 'end') or (Toks[First].Low = 'until') then
        Indent := BaseOf(False)
      else if (Toks[First].Low = 'except') or (Toks[First].Low = 'finally') then
        Indent := BaseOf(False)
      else if IsCloseParen(Toks[First].Text) then
        Indent := BaseOf(True)
      else if Toks[First].Low = 'else' then begin
        while (Ifs > 0) and (IfDepth[Ifs - 1] > Top) do
          Dec(Ifs);
        Indent := Level;
        if (Ifs > 0) and (IfDepth[Ifs - 1] = Top) then begin
          Dec(Ifs);
          Indent := IfBase[Ifs];
        end;
      end else if Toks[First].Low = 'begin' then begin
        Indent := Level;
        if Hang > 1 then
          Indent := Level + Hang - 1;
      end else if (Hang = 0) and ((Toks[First].Text = '+') or (Toks[First].Text = '.') or
        (Toks[First].Low = 'and') or (Toks[First].Low = 'or')) then
        Indent := Level + 1;
    end;
    if (SectionCol >= 0) and (First >= 0) then
      if Toks[First].Col > SectionCol then
        Indent := SectionBase + 1 + Hang
      else
        SectionCol := -1;
    Indents[Line] := Indent;

    Chars := Indent * Width;
    if First >= 0 then
      if (WasOperator or (Top > 0) and Stack[Top - 1].Paren) and not IsCloseParen(Toks[First].Text) and
        (Toks[First].Low <> 'begin') then begin
        K := Leading(Lines[Line]) - HeadCol;
        if (K >= 1) and (K <= 48) then
          Chars := HeadChars + K;
      end else begin
        HeadCol := Leading(Lines[Line]);
        HeadChars := Chars;
      end;

    Source := Lines[Line];
    Directive := '';
    if not Verbatim then begin
      Source := Trimmed(Source);
      if (Source <> '') and (Source[1] = '|') then
        Directive := DirectiveWord(Source);
      if Directive = 'if' then begin
        if Branches >= Length(Branch) then
          SetLength(Branch, Branches * 2 + 4);
        Remember(Branch[Branches]);
        Branch[Branches].Level := Indent;
        Branch[Branches].Lead := Leading(Lines[Line]);
        Branch[Branches].Nest := Nested(Line, Branches);
        Branch[Branches].Code := -1;
        Source := Blanks((Indent + Branch[Branches].Nest) * Width) + Source;
        Inc(Branches);
      end else if (Directive = 'else') and (Branches > 0) then begin
        Restore(Branch[Branches - 1]);
        Source := Blanks((Branch[Branches - 1].Level + Branch[Branches - 1].Nest) * Width) + Source;
      end else if (Directive = 'end') and (Branches > 0) then begin
        Dec(Branches);
        Source := Blanks((Branch[Branches].Level + Branch[Branches].Nest) * Width) + Source;
      end else if Directive <> '' then
        Source := Blanks((Indent + Nested(Line, Branches)) * Width) + Source
      else if Source <> '' then
        if (T >= Length(Toks)) or (Toks[T].Line <> Line) or (Source[1] = '|') then
          Source := Lines[Line]
        else
          Source := Blanks(Chars + Shift(Line, Indent) * Width) + Source;
    end;
    if Line > 0 then
      Output := Output + Eol;
    Output := Output + Source;

    Opened := False;
    K := T;
    N := -1;
    while (K < Length(Toks)) and (Toks[K].Line = Line) do begin
      Last := K;
      if not IsComment(K) then begin
        Process(K);
        N := K;
      end;
      Inc(K);
    end;

    if (N >= 0) and (N = First) and ((Toks[N].Low = 'var') or (Toks[N].Low = 'const')) then begin
      SectionCol := Toks[N].Col;
      SectionBase := Indent;
    end;

    if N >= 0 then begin
      Level := Indent - ContentLevel;
      if Level < 0 then
        Level := 0;
      if (Toks[N].Text = ';') or Opened and (Toks[N].Low <> 'then') or
        (Toks[N].Text = ':') and (First >= 0) and (Toks[First].Low = 'except') then begin
        Hang := 0;
        WasOperator := False;
      end else if (Toks[N].Low = 'then') or (Toks[N].Low = 'do') or (Toks[N].Low = 'else') or
        (Toks[N].Text = ':') then begin
        K := -1;
        if (Toks[N].Low = 'then') or (Toks[N].Low = 'do') then
          K := StatementHead(N);
        if K >= 0 then
          Level := Indents[Toks[K].Line] - ContentLevel;
        if Level < 0 then
          Level := 0;
        Hang := Level + 1;
        WasOperator := False;
      end else if (Toks[N].Text = ':=') or (Toks[N].Text = '+') or (Toks[N].Text = '-') or
        (Toks[N].Text = '*') or (Toks[N].Text = '/') or (Toks[N].Text = '=>') or (Toks[N].Text = '=') or
        (Toks[N].Low = 'and') or (Toks[N].Low = 'or') then begin
        if not WasOperator then begin
          Hang := Level + 1;
          if (Top > 0) and Stack[Top - 1].Paren then
            Hang := 0;
        end;
        WasOperator := True;
      end else begin
        Hang := 0;
        WasOperator := False;
      end;
    end;
  end;
  AResult := SysStr(AVM, Output);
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
      if TLSym(Syms[I]).IsType then
        Types.Add(UTF8Encode(TLSym(Syms[I]).Name));
    SetLength(Items, Syms.Count);
    for I := 0 to Syms.Count - 1 do begin
      S := TLSym(Syms[I]);
      if not (S.IsType or S.IsFunc or (S.Kind = 'property')) then
        continue;
      Depth := 0;
      if S.Parent <> '' then begin
        if Types.IndexOf(UTF8Encode(S.Parent)) >= 0 then
          Depth := 1
        else
          continue;
      end;
      Items[Count] := UnicodeString(IntToStr(Depth)) + '|' + UnicodeString(IntToStr(S.Line)) + '|' +
        LangClean(S.Kind) + '|' + LangClean(S.Name);
      Inc(Count);
    end;
    SetLength(Items, Count);
    AResult := SysStringArray(AVM, Items);
  finally
    Types.Free;
    LangFreeSyms(Syms);
  end;
end;

function LangMembers(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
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
      if TLSym(Syms[I]).IsType then
        Types.Add(UTF8Encode(TLSym(Syms[I]).Name));
    SetLength(Items, Syms.Count);
    for I := 0 to Syms.Count - 1 do begin
      S := TLSym(Syms[I]);
      if (S.Kind = 'module') or (S.Kind = 'import') then
        continue;
      Depth := 0;
      if S.Parent <> '' then begin
        if Types.IndexOf(UTF8Encode(S.Parent)) < 0 then
          continue;
        Depth := 1;
      end;
      Items[Count] := UnicodeString(IntToStr(Depth)) + '|' + UnicodeString(IntToStr(S.Line)) + '|' +
        LangClean(S.Kind) + '|' + LangClean(S.Name) + '|' + LangClean(S.Sig);
      Inc(Count);
    end;
    SetLength(Items, Count);
    AResult := SysStringArray(AVM, Items);
  finally
    Types.Free;
    LangFreeSyms(Syms);
  end;
end;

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
        if Text <> '' then
          Text := Text + ' > ';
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
  case AToken.AsmKind of
    'm': exit('keyword');
    'r': exit('enum');
    'l', 'd': exit('function');
    'v': exit('identifier');
    't': exit('type');
    'p': exit('operator');
  end;
  case AToken.Kind of
    'c': exit('comment');
    'd': exit('doc');
    's': exit('string');
    'n': exit('number');
  end;
  if AToken.Raw in [stkNil, stkTrue, stkFalse, stkSelf, stkResult] then
    exit('const');
  if AToken.Raw in [stkDivI, stkMod, stkShl, stkShr, stkNot, stkIn, stkIs, stkAs, stkAnd, stkOr, stkXor] then
    exit('operator');
  if AToken.Raw in [stkPlus..stkShr, stkAssign..stkRangeDots, stkNilConditional, stkNilCoalescing] then
    exit('operator');
  if AToken.Raw in TOPAZSOURCELEXER_KEYWORDS_TOKENS_SET then
    exit('keyword');
  if (AToken.Kind = 'i') and ((AToken.Low = 'yield') or (AToken.Low = 'enum')) then
    exit('keyword');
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
          if Sym.Name = '' then
            continue;
          if Sym.IsType then
            LangIdx.AddObject(UTF8Encode(LowerCase(Sym.Name)), TObject(PtrInt(1)))
          else if Sym.IsFunc then
            LangIdx.AddObject(UTF8Encode(LowerCase(Sym.Name)), TObject(PtrInt(2)))
          else if Sym.Kind = 'enummember' then
            LangIdx.AddObject(UTF8Encode(LowerCase(Sym.Name)), TObject(PtrInt(3)))
          else if Sym.Kind = 'property' then
            LangIdx.AddObject(UTF8Encode(LowerCase(Sym.Name)), TObject(PtrInt(4)));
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
  if (Sem = 'keyword') or (Sem = 'const') or
     (AToks[AIndex].Raw in [stkDivI, stkMod, stkShl, stkShr, stkNot, stkIn, stkIs, stkAs, stkAnd, stkOr, stkXor]) then
    exit(1);
  if Sem = 'string' then
    exit(2);
  if (Sem = 'comment') or (Sem = 'doc') then
    exit(3);
  if Sem = 'number' then
    exit(4);
  if Sem = 'type' then
    exit(5);
  if Sem = 'function' then
    exit(12);
  if (Sem = 'property') or (Sem = 'enum') then
    exit(7);
  if Sem = 'identifier' then begin
    if Pos(' ' + AToks[AIndex].Low + ' ', Builtin) > 0 then
      exit(5);
    if (AIndex < High(AToks)) and (AToks[AIndex + 1].Text = '(') and
      (AToks[AIndex + 1].Line = AToks[AIndex].Line) then
      exit(12);
  end;
  Result := 0;
end;

procedure LangMarkKinds(const AToks: TLToks; var AKinds: array of Integer);
var
  I, J, Level: SizeInt;
  Form: UnicodeString;
begin
  Level := 0;
  I := 0;
  while I <= High(AToks) do begin
    if AToks[I].Kind in ['c', 'd', 's'] then begin
      Inc(I);
      continue;
    end;
    if (AToks[I].Text = '(') or (AToks[I].Text = '[') or (AToks[I].Text = '#[') then begin
      AKinds[I] := 16 + Level mod 3;
      Inc(Level);
    end else if (AToks[I].Text = ')') or (AToks[I].Text = ']') then begin
      if Level > 0 then begin
        Dec(Level);
        AKinds[I] := 16 + Level mod 3;
      end;
    end else if (AToks[I].Text = '@') and (I < High(AToks)) and (AToks[I + 1].Kind = 'i') then begin
      AKinds[I] := 13;
      J := I + 1;
      AKinds[J] := 13;
      while (J + 2 <= High(AToks)) and (AToks[J + 1].Text = '.') and (AToks[J + 2].Kind = 'i') do begin
        Inc(J, 2);
        AKinds[J] := 13;
      end;
      I := J;
    end else if (AToks[I].Low = 'use') and not LangIsDependency(AToks, I) then begin
      J := LangUseStart(AToks, I);
      Form := '';
      if J = I + 2 then
        Form := AToks[I + 1].Low;
      if (J <= High(AToks)) and (AToks[J].Kind = 'i') then begin
        if (Form = 'package') or ((Form = '') and (J < High(AToks)) and (AToks[J + 1].Text = '.')) then
          AKinds[J] := 14
        else
          AKinds[J] := 15;
        while (J + 2 <= High(AToks)) and (AToks[J + 1].Text = '.') and (AToks[J + 2].Kind = 'i') do begin
          if Form = 'module' then
            AKinds[J + 1] := 15;
          Inc(J, 2);
          AKinds[J] := 15;
        end;
        I := J;
      end;
    end;
    Inc(I);
  end;
end;

function LangExtraSpans(const AText: UnicodeString): TLRegions;
var
  Muted: UnicodeString;
  Lines: array of SizeInt;
  Toks: TLToks;
  Syms: TList;
  Marks: array of Integer;
  I, K, L, N, R, Count, Found, C0, C1, Kind: SizeInt;

  procedure Put(const AItem: TLRegion);
  begin
    if Count > High(Result) then
      SetLength(Result, Count * 2 + 16);
    Result[Count] := AItem;
    Inc(Count);
  end;

  procedure Directives(ALine, ACol: Integer);
  var
    At: TLRegion;
  begin
    while R < Length(LangCacheRegions) do begin
      if LangCacheRegions[R].Kind = 20 then begin
        if (LangCacheRegions[R].Line > ALine) or ((LangCacheRegions[R].Line = ALine) and
          (LangCacheRegions[R].Col >= ACol)) then
          break;
        At := LangCacheRegions[R];
        if At.Dead then
          Inc(At.Kind, 32);
        Put(At);
      end;
      Inc(R);
    end;
  end;

var
  Item: TLRegion;
begin
  Result := nil;
  if Length(LangCacheRegions) = 0 then
    exit;
  Count := 0;
  R := 0;
  Found := 0;
  for I := 0 to High(LangCacheRegions) do
    if LangCacheRegions[I].Kind = 19 then
      Inc(Found);
  if Found > 0 then begin
    N := Length(AText);
    SetLength(Lines, 1);
    Lines[0] := 1;
    SetLength(Muted, N);
    for I := 1 to N do
      if AText[I] in [#10, #13] then begin
        Muted[I] := AText[I];
        if AText[I] = #10 then begin
          SetLength(Lines, Length(Lines) + 1);
          Lines[High(Lines)] := I + 1;
        end;
      end else
        Muted[I] := ' ';
    for I := 0 to High(LangCacheRegions) do
      if (LangCacheRegions[I].Kind = 19) and (LangCacheRegions[I].Line <= High(Lines)) then
        for K := LangCacheRegions[I].Col to LangCacheRegions[I].EndCol - 1 do begin
          L := Lines[LangCacheRegions[I].Line] + K;
          if (L <= N) and not (AText[L] in [#10, #13]) then
            Muted[L] := AText[L];
        end;
    Toks := LangLexChunk(Muted, 0);
    Syms := LangSymbolsBuild(Toks);
    try
      Marks := nil;
      SetLength(Marks, Length(Toks));
      LangMarkKinds(Toks, Marks);
      for I := 0 to High(Toks) do begin
        if Marks[I] > 0 then
          Kind := Marks[I]
        else
          Kind := LangSpanKind(Toks, I, Syms);
        for L := Toks[I].Line to Toks[I].EndLine do begin
          if L > High(Lines) then
            break;
          C0 := 0;
          if L = Toks[I].Line then
            C0 := Toks[I].Col;
          if L = Toks[I].EndLine then
            C1 := Toks[I].EndCol + 1
          else begin
            C1 := 0;
            while (Lines[L] + C1 <= N) and not (AText[Lines[L] + C1] in [#10, #13]) do
              Inc(C1);
          end;
          if C1 <= C0 then
            continue;
          Directives(L, C0);
          Item.Line := L;
          Item.Col := C0;
          Item.EndCol := C1;
          Item.Kind := 32 + Kind;
          Put(Item);
        end;
      end;
    finally
      LangFreeSyms(Syms);
    end;
  end;
  Directives(MaxInt, 0);
  SetLength(Result, Count);
end;

procedure LangSpansCompute(const AText: UnicodeString; AFrom, AUpto: Integer; out ABuf: TLangStrings);
var
  Text: UnicodeString;
  Toks: TLToks;
  Syms: TList;
  Lens: array of Integer;
  Marks: array of Integer;
  Buf: array of UnicodeString;
  LineCount, From, Upto, I, K, L, C0, C1, Kind, First, Last: Integer;
  R: SizeInt;
  Extra: TLRegions;
  CoverLine, CoverEnd: Integer;

  procedure Flush(ALine, ACol: Integer);
  var
    At: TLRegion;
  begin
    while R < Length(Extra) do begin
      At := Extra[R];
      if (At.Line > ALine) or ((At.Line = ALine) and (At.Col > ACol)) then
        break;
      CoverLine := At.Line;
      CoverEnd := At.EndCol;
      if (At.Line >= From) and (At.Line <= Upto) then
        Buf[At.Line - From] := Buf[At.Line - From] + System.WideChar(At.Col) + System.WideChar(At.EndCol) +
          System.WideChar(At.Kind);
      Inc(R);
    end;
  end;

begin
  Text := AText;
  From := AFrom;
  Upto := AUpto;
  Toks := LangLex(Text);
  Syms := LangSymbols(Toks);
  try
    LineCount := 1;
    for I := 1 to Length(Text) do
      if Text[I] = #10 then
        Inc(LineCount);
    SetLength(Lens, LineCount);
    K := 0;
    L := 0;
    for I := 1 to Length(Text) do
      if Text[I] = #10 then begin
        Lens[L] := K;
        Inc(L);
        K := 0;
      end else if Text[I] <> #13 then
        Inc(K);
    Lens[L] := K;
    if From < 0 then
      From := 0;
    if Upto >= LineCount then
      Upto := LineCount - 1;
    if Upto < From then
      SetLength(Buf, 0)
    else
      SetLength(Buf, Upto - From + 1);
    for L := 0 to High(Buf) do
      Buf[L] := System.WideChar(0);
    Marks := nil;
    SetLength(Marks, Length(Toks));
    LangMarkKinds(Toks, Marks);
    R := 0;
    CoverLine := -1;
    CoverEnd := 0;
    Extra := LangExtraSpans(Text);
    for I := 0 to High(Toks) do begin
      if (Toks[I].EndLine < From) or (Toks[I].Line > Upto) then
        continue;
      Flush(Toks[I].Line, Toks[I].Col);
      if (Toks[I].Line = CoverLine) and (Toks[I].Col < CoverEnd) then
        continue;
      if Marks[I] > 0 then
        Kind := Marks[I]
      else
        Kind := LangSpanKind(Toks, I, Syms);
      if Kind = 0 then
        continue;
      First := Toks[I].Line;
      if First < From then
        First := From;
      Last := Toks[I].EndLine;
      if Last > Upto then
        Last := Upto;
      for L := First to Last do begin
        C0 := 0;
        if L = Toks[I].Line then
          C0 := Toks[I].Col;
        if L = Toks[I].EndLine then
          C1 := Toks[I].EndCol + 1
        else
          C1 := Lens[L];
        if C1 > Lens[L] then
          C1 := Lens[L];
        if C1 > C0 then
          Buf[L - From] := Buf[L - From] + System.WideChar(C0) + System.WideChar(C1) + System.WideChar(Kind);
      end;
    end;
    Flush(MaxInt, 0);
    ABuf := Buf;
  finally
    LangFreeSyms(Syms);
  end;
end;

function LangSpans(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Buf: TLangStrings;
begin
  Result := True;
  Buf := nil;
  LangSpansCompute(TextArg(AArguments, 0), Integer(TextInt(AArguments, 1)), Integer(TextInt(AArguments, 2)), Buf);
  AResult := SysStringArray(AVM, Buf);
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
  for I := 0 to High(Words) do
    Items[I] := TopazUTF8Decode(Words[I]);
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
    if ATo > AFrom then
      AOut.Add(UTF8Encode(UnicodeString(IntToStr(AFrom)) + '|' + UnicodeString(IntToStr(ATo)) + '|' + AKind));
  end;

begin
  for I := 0 to ASyms.Count - 1 do begin
    Sym := TLSym(ASyms[I]);
    if not (Sym.IsType or Sym.IsFunc) then
      continue;
    EndLine := Sym.EndLine;
    if EndLine >= ALines then
      EndLine := ALines - 1;
    Emit(Sym.Line, EndLine, 'region');
  end;
  SetLength(Stack, 0);
  Top := 0;
  for I := 0 to High(AToks) do begin
    if AToks[I].Kind in ['c', 'd'] then begin
      if AToks[I].EndLine > AToks[I].Line then
        Emit(AToks[I].Line, AToks[I].EndLine, 'comment');
      continue;
    end;
    if AToks[I].Kind <> 'i' then
      continue;
    if (AToks[I].Raw = stkBegin) or (AToks[I].Raw = stkTry) or (AToks[I].Raw = stkCase) or
       (AToks[I].Raw = stkAsm) or (AToks[I].Raw = stkRepeat) then begin
      if Top >= Length(Stack) then
        SetLength(Stack, Top * 2 + 8);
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
  T, I, Uses_, B: SizeInt;
  Sym: TLSym;
  Bind, Decl: TLBinding;
  At: SizeInt;
  Module, Real, Alias: UnicodeString;
begin
  Result := True;
  LangArgs(AArguments, Text, Line, Col);
  Toks := LangLex(Text);
  T := LangTokenAt(Toks, Line, Col);
  AResult := nil;
  if T >= 0 then begin
    Syms := LangSymbols(Toks);
    try
      B := LangBindAt(TTopazXVirtualMachine(AVM), Text, Toks, Syms, T, Bind, Decl);
      if B >= 0 then
        Sym := TLSym(Syms[B])
      else
        Sym := nil;
      if (B > -100) and ((Sym = nil) or (Sym.Kind = 'module')) then begin
        Sym := nil;
        if (T = 0) or (Toks[T - 1].Text <> '.') then
          if LangImportEntry(TTopazXVirtualMachine(AVM), Toks, -1, Toks[T].Text, Module, Real, Alias, At) or
            LangImportEntry(TTopazXVirtualMachine(AVM), Toks, T, Toks[T].Text, Module, Real, Alias, At) then
            if At >= 0 then begin
              Uses_ := 0;
              I := 0;
              while I <= High(Toks) do begin
                if (Toks[I].Low = 'use') and not LangIsDependency(Toks, I) then begin
                  while (I < High(Toks)) and (Toks[I].Text <> ';') do
                    Inc(I);
                end else if (Toks[I].Kind = 'i') and (Toks[I].Low = Toks[At].Low) and
                  ((I = 0) or (Toks[I - 1].Text <> '.')) then
                  Inc(Uses_);
                Inc(I);
              end;
              AResult := SysStringArray(AVM, ['import', Toks[At].Text, '', '', '', '',
                UnicodeString(IntToStr(Toks[At].Line)), UnicodeString(IntToStr(Toks[At].Col)),
                UnicodeString(IntToStr(Toks[At].Line)), UnicodeString(IntToStr(Uses_))]);
            end;
      end;
      if Sym <> nil then begin
        Uses_ := 0;
        for I := 0 to High(Toks) do
          if (Toks[I].Kind = 'i') and (Bind[I] = B) then
            Inc(Uses_);
        for I := 0 to High(Decl) do
          if (Decl[I] >= 0) and (Bind[Decl[I]] = B) then
            Dec(Uses_);
        if Uses_ < 0 then
          Uses_ := 0;
        AResult := SysStringArray(AVM, [LangClean(Sym.Kind), LangClean(Sym.Name), LangClean(Sym.Sig),
          LangCleanDoc(Sym.Doc), LangClean(Sym.Parent), LangClean(Sym.TypeName),
          UnicodeString(IntToStr(Sym.Line)), UnicodeString(IntToStr(Sym.Col)),
          UnicodeString(IntToStr(Sym.EndLine)), UnicodeString(IntToStr(Uses_))]);
      end;
    finally
      LangFreeSyms(Syms);
    end;
  end;
  if AResult = nil then
    AResult := SysStringArray(AVM, []);
end;

function LangFoldMapCompute(const AText: UnicodeString): UnicodeString;
var
  Text, Map: UnicodeString;
  Toks: TLToks;
  Syms: TList;
  Out_: TStringList;
  Lines, I, From, Upto, Cut: Integer;
  Entry: String;
begin
  Text := AText;
  Toks := LangLex(Text);
  Syms := LangSymbols(Toks);
  Out_ := TStringList.Create;
  try
    Lines := 1;
    for I := 1 to Length(Text) do
      if Text[I] = #10 then
        Inc(Lines);
    SetLength(Map, Lines);
    for I := 1 to Lines do
      Map[I] := #0;
    LangFoldRanges(Toks, Syms, Lines, Out_);
    for I := 0 to Out_.Count - 1 do begin
      Entry := Out_[I];
      Cut := Pos('|', Entry);
      From := StrToIntDef(Copy(Entry, 1, Cut - 1), -1);
      Entry := Copy(Entry, Cut + 1, MaxInt);
      Cut := Pos('|', Entry);
      Upto := StrToIntDef(Copy(Entry, 1, Cut - 1), -1);
      if (From >= 0) and (From < Lines) and (Upto > From) then begin
        if Upto - From > 65535 then
          Upto := From + 65535;
        if Ord(Map[From + 1]) < Upto - From then
          Map[From + 1] := System.WideChar(Upto - From);
      end;
    end;
    Result := Map;
  finally
    Out_.Free;
    LangFreeSyms(Syms);
  end;
end;

function LangFoldMap(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, LangFoldMapCompute(TextArg(AArguments, 0)));
end;

type

  { TLangFoldThread }

  TLangFoldThread = class(TThread)
  public
    Wake: PRTLEvent;
    State: LongInt;
    Text, Map: UnicodeString;
    DocDir: String;
    constructor Create;
    destructor Destroy; override;
  protected
    procedure Execute; override;
  end;

var
  LangFoldJob: TLangFoldThread = nil;
  LangFoldJobExitRegistered: Boolean = False;

constructor TLangFoldThread.Create;
begin
  Wake := RTLEventCreate;
  inherited Create(False);
end;

destructor TLangFoldThread.Destroy;
begin
  inherited Destroy;
  RTLEventDestroy(Wake);
end;

procedure TLangFoldThread.Execute;
begin
  try
    while not Terminated do begin
      RTLEventWaitFor(Wake);
      if Terminated then
        break;
      if InterlockedCompareExchange(State, 1, 1) <> 1 then
        continue;
      try
        LangDocDir := DocDir;
        Map := LangFoldMapCompute(Text);
      except
        Map := '';
      end;
      InterlockedExchange(State, 2);
    end;
  finally
    LangThreadRelease;
  end;
end;

procedure ReleaseLangFoldJob;
begin
  if LangFoldJob = nil then
    exit;
  LangFoldJob.Terminate;
  RTLEventSetEvent(LangFoldJob.Wake);
  LangFoldJob.WaitFor;
  FreeAndNil(LangFoldJob);
end;

function LangFoldMapAsync(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
begin
  Result := True;
  Text := TextArg(AArguments, 0);
  if LangFoldJob = nil then begin
    if not LangFoldJobExitRegistered then begin
      AddExitProc(@ReleaseLangFoldJob);
      LangFoldJobExitRegistered := True;
    end;
    LangFoldJob := TLangFoldThread.Create;
  end;
  if InterlockedCompareExchange(LangFoldJob.State, 2, 2) = 2 then begin
    if LangFoldJob.Text = Text then begin
      AResult := SysStr(AVM, LangFoldJob.Map);
      LangFoldJob.Map := '';
      LangFoldJob.Text := '';
      LangFoldJob.State := 0;
      exit;
    end;
    LangFoldJob.State := 0;
  end;
  if InterlockedCompareExchange(LangFoldJob.State, 0, 0) = 0 then begin
    LangFoldJob.Text := Text;
    LangFoldJob.DocDir := LangDocDir;
    UniqueString(LangFoldJob.Text);
    UniqueString(LangFoldJob.DocDir);
    InterlockedExchange(LangFoldJob.State, 1);
    RTLEventSetEvent(LangFoldJob.Wake);
  end;
  AResult := SysStr(AVM, System.WideChar(65535));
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
      if (Sym.IsType or Sym.IsFunc) and (Sym.Line < Line) and (Sym.EndLine >= Line) and
        (Sym.EndLine < 1000000) then begin
        SetLength(Items, Length(Items) + 1);
        Items[High(Items)] := UnicodeString(IntToStr(Sym.Line));
      end;
    end;
    if Length(Items) > 3 then begin
      for K := 0 to 2 do
        Items[K] := Items[Length(Items) - 3 + K];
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
    if (AToks[T].Kind = 'i') and (AToks[T].Low = LowerCase(ASym.Name)) and (AToks[T].Col >= ASym.Col) then
      exit(AToks[T].Col);
    Inc(T);
  end;
end;

procedure LangLensCompute(AVM: TTopazVirtualMachineBase; const AText: UnicodeString; AFrom, AUpto: Integer;
  out AItems: TLangStrings);
var
  Toks: TLToks;
  Syms: TList;
  Cand: TStringList;
  Items: array of UnicodeString;
  From, Upto, I, Idx: Integer;
  Wanted: TStringList;
  Bind, Decl: TLBinding;
  Counts: array of Integer;
  Sym, Owner: TLSym;
  Key, Word: String;
  Uses_: Integer;
  Note: UnicodeString;
begin
  Counts := nil;
  From := AFrom;
  Upto := AUpto;
  Items := nil;
  if Upto < From then begin
    AItems := Items;
    exit;
  end;
  Toks := LangLex(AText);
  Syms := LangSymbols(Toks);
  SetLength(Items, Upto - From + 1);
  Cand := TStringList.Create;
  Cand.Sorted := True;
  Cand.Duplicates := dupIgnore;
  Cand.CaseSensitive := True;
  try
    for I := 0 to Syms.Count - 1 do begin
      Sym := TLSym(Syms[I]);
      if (Sym.Line < From) or (Sym.Line > Upto) or (Sym.Name = '') then
        continue;
      Word := LowerCase(string(UTF8Encode(Sym.Name)));
      if (Word = 'constructor') or (Word = 'destructor') then
        continue;
      if Sym.IsType or Sym.IsFunc then
        Cand.AddObject(UTF8Encode(LowerCase(Sym.Name)), nil)
      else if ((Sym.Kind = 'var') or (Sym.Kind = 'property') or (Sym.Kind = 'const')) and
        LangMemberLine(Toks, Sym.Line) then
        Cand.AddObject(UTF8Encode(LowerCase(Sym.Name)), nil);
    end;
    if Cand.Count = 0 then begin
      AItems := Items;
      exit;
    end;
    Wanted := TLangList.Create;
    try
      Wanted.Sorted := True;
      Wanted.Duplicates := dupIgnore;
      for I := 0 to Cand.Count - 1 do
        Wanted.Add(Cand[I]);
      LangBind(TTopazXVirtualMachine(AVM), AText, Toks, Syms, Wanted, Bind, Decl);
    finally
      Wanted.Free;
    end;
    SetLength(Counts, Syms.Count);
    for I := 0 to High(Toks) do
      if (Toks[I].Kind = 'i') and (Bind[I] >= 0) then
        Inc(Counts[Bind[I]]);
    for I := 0 to High(Decl) do
      if (Decl[I] >= 0) and (Bind[Decl[I]] >= 0) then
        Dec(Counts[Bind[Decl[I]]]);
    for I := 0 to Syms.Count - 1 do begin
      Sym := TLSym(Syms[I]);
      if (Sym.Line < From) or (Sym.Line > Upto) or (Sym.Name = '') then
        continue;
      Key := UTF8Encode(LowerCase(Sym.Name));
      Idx := Cand.IndexOf(Key);
      if Idx < 0 then
        continue;
      if Items[Sym.Line - From] <> '' then
        continue;
      if (Decl[I] < 0) or (Bind[Decl[I]] < 0) then
        continue;
      Uses_ := Counts[Bind[Decl[I]]];
      if Uses_ < 0 then
        Uses_ := 0;
      if Uses_ = 0 then
        Note := LangText('editor.usages.none')
      else if Uses_ = 1 then
        Note := LangText('editor.usages.one')
      else if (Uses_ mod 10 >= 2) and (Uses_ mod 10 <= 4) and ((Uses_ mod 100 < 12) or
        (Uses_ mod 100 > 14)) then
        Note := LangTextArgs('editor.usages.few', [UnicodeString(IntToStr(Uses_))])
      else
        Note := LangTextArgs('editor.usages.many', [UnicodeString(IntToStr(Uses_))]);
      Items[Sym.Line - From] := System.WideChar(LangNameCol(Toks, Sym) + 1) + Note;
    end;
    AItems := Items;
  finally
    Cand.Free;
    LangFreeSyms(Syms);
  end;
end;

procedure LangHintsCompute(AVM: TTopazVirtualMachineBase; const AText: UnicodeString; AFrom, AUpto: Integer;
  out AItems: TLangStrings);
var
  Toks: TLToks;
  Syms, Source, Other: TList;
  Module: UnicodeString;
  Found: TStringList;
  Items: array of UnicodeString;
  Names: array of UnicodeString;
  From, Upto, T, P, J, Depth, ArgIndex, Level: Integer;
  Sym, Cand: TLSym;
  Starting, Member: Boolean;
  Prev, Name: UnicodeString;
  Key: String;
begin
  From := AFrom;
  Upto := AUpto;
  Items := nil;
  if Upto < From then begin
    AItems := Items;
    exit;
  end;
  SetLength(Items, Upto - From + 1);
  Toks := LangLex(AText);
  Syms := LangSymbols(Toks);
  Found := TStringList.Create;
  Found.Sorted := True;
  Found.Duplicates := dupIgnore;
  try
    T := LangFirstLine(Toks, From);
    while (T <= High(Toks)) and (Toks[T].Line <= Upto) do begin
      if (Toks[T].Kind = 'i') and (T + 1 <= High(Toks)) and (Toks[T + 1].Text = '(') and
        (Toks[T + 1].Line = Toks[T].Line) then begin
        Prev := '';
        if T > 0 then
          Prev := Toks[T - 1].Low;
        if (Prev <> 'function') and (Prev <> 'method') and (Prev <> 'constructor') and (Prev <> 'event') and
          (Prev <> 'procedure') and (Prev <> 'generator') and (Prev <> 'destructor') then begin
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
            if (Sym <> nil) and not Sym.IsFunc then
              Sym := nil;
          end;
          Source := Syms;
          if (Sym <> nil) and (Sym.Kind = 'module') then
            Sym := nil;
          if (Sym = nil) and not Member and
            LangPackageImport(TTopazXVirtualMachine(AVM), Toks, Toks[T].Text, Module, Sym, Other) then begin
            Source := Other;
            if not Sym.IsFunc then
              Sym := nil;
          end;
          if Sym <> nil then begin
            Names := nil;
            for J := 0 to Source.Count - 1 do
              if (TLSym(Source[J]).Kind = 'param') and (TLSym(Source[J]).Parent = Sym.Name) and
                (TLSym(Source[J]).Line >= Sym.Line) and (TLSym(Source[J]).Line <= Sym.Line + 3) then begin
                SetLength(Names, Length(Names) + 1);
                Names[High(Names)] := TLSym(Source[J]).Name;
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
                  if Toks[P].Text = ')' then
                    break;
                  Starting := False;
                  if (ArgIndex < Length(Names)) and (Toks[P].Line >= From) and
                    (Toks[P].Line <= Upto) then begin
                    Level := 0;
                    if (P < High(Toks)) and (Toks[P].Kind = 'i') and
                      (Toks[P].Low = LowerCase(Names[ArgIndex])) and
                      ((Toks[P + 1].Text = ',') or (Toks[P + 1].Text = ')')) then
                      Level := 1;
                    if (P < High(Toks)) and (Toks[P + 1].Text = ':=') then
                      Level := 1;
                    if Level = 0 then begin
                      Name := Names[ArgIndex];
                      if Length(Name) > 24 then
                        Name := Copy(Name, 1, 24);
                      Found.Add(Format('%.7d:%.5d:', [Toks[P].Line, Toks[P].Col]) +
                        string(UTF8Encode(System.WideChar(Toks[P].Col + 1) + Name)));
                    end;
                  end;
                end;
                if (Toks[P].Text = '(') or (Toks[P].Text = '[') or (Toks[P].Text = '#[') then
                  Inc(Depth)
                else if (Toks[P].Text = ')') or (Toks[P].Text = ']') then
                  Dec(Depth)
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
    LangAsmHints(Toks, From, Upto, Found);
    for T := 0 to Found.Count - 1 do begin
      Key := Found[T];
      P := StrToIntDef(Copy(Key, 1, 7), -1) - From;
      if (P >= 0) and (P < Length(Items)) then begin
        Name := TopazUTF8Decode(Copy(Key, 15, MaxInt));
        if Items[P] <> '' then
          Items[P] := Items[P] + #1;
        Items[P] := Items[P] + Name;
      end;
    end;
    AItems := Items;
  finally
    Found.Free;
    LangFreeSyms(Syms);
  end;
end;

function LangLens(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Items: TLangStrings;
begin
  Result := True;
  Items := nil;
  LangLensCompute(AVM, TextArg(AArguments, 0), Integer(TextInt(AArguments, 1)), Integer(TextInt(AArguments, 2)), Items);
  AResult := SysStringArray(AVM, Items);
end;

function LangParamHints(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Items: TLangStrings;
begin
  Result := True;
  Items := nil;
  LangHintsCompute(AVM, TextArg(AArguments, 0), Integer(TextInt(AArguments, 1)), Integer(TextInt(AArguments, 2)), Items);
  AResult := SysStringArray(AVM, Items);
end;

type

  { TLangLayerThread }

  TLangLayerThread = class(TThread)
  public
    Wake: PRTLEvent;
    State: LongInt;
    VM: TTopazVirtualMachineBase;
    Text: UnicodeString;
    From, Upto, Want: Integer;
    DocDir: String;
    Spans, Hints, Lenses: TLangStrings;
    constructor Create;
    destructor Destroy; override;
  protected
    procedure Execute; override;
  end;

var
  LangLayerJob: TLangLayerThread = nil;
  LangLayerJobExitRegistered: Boolean = False;

constructor TLangLayerThread.Create;
begin
  Wake := RTLEventCreate;
  inherited Create(False);
end;

destructor TLangLayerThread.Destroy;
begin
  inherited Destroy;
  RTLEventDestroy(Wake);
end;

procedure TLangLayerThread.Execute;
begin
  try
    while not Terminated do begin
      RTLEventWaitFor(Wake);
      if Terminated then
        break;
      if InterlockedCompareExchange(State, 1, 1) <> 1 then
        continue;
      try
        Spans := nil;
        Hints := nil;
        Lenses := nil;
        LangDocDir := DocDir;
        LangSpansCompute(Text, From, Upto, Spans);
        if Want and 1 <> 0 then
          LangHintsCompute(VM, Text, From, Upto, Hints);
        if Want and 2 <> 0 then
          LangLensCompute(VM, Text, From, Upto, Lenses);
      except
        Spans := nil;
        Hints := nil;
        Lenses := nil;
      end;
      InterlockedExchange(State, 2);
    end;
  finally
    LangThreadRelease;
  end;
end;

procedure ReleaseLangLayerJob;
begin
  if LangLayerJob = nil then
    exit;
  LangLayerJob.Terminate;
  RTLEventSetEvent(LangLayerJob.Wake);
  LangLayerJob.WaitFor;
  FreeAndNil(LangLayerJob);
end;

function LangLayersAsync(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
  From, Upto, Want, I: Integer;
  Items: TLangStrings;
begin
  Result := True;
  Text := TextArg(AArguments, 0);
  From := Integer(TextInt(AArguments, 1));
  Upto := Integer(TextInt(AArguments, 2));
  Want := Integer(TextInt(AArguments, 3));
  if LangLayerJob = nil then begin
    if not LangLayerJobExitRegistered then begin
      AddExitProc(@ReleaseLangLayerJob);
      LangLayerJobExitRegistered := True;
    end;
    LangLayerJob := TLangLayerThread.Create;
  end;
  if InterlockedCompareExchange(LangLayerJob.State, 2, 2) = 2 then begin
    if (LangLayerJob.From = From) and (LangLayerJob.Upto = Upto) and (LangLayerJob.Want = Want) and
      (LangLayerJob.Text = Text) then begin
      Items := nil;
      SetLength(Items, 1 + Length(LangLayerJob.Spans) + Length(LangLayerJob.Hints) + Length(LangLayerJob.Lenses));
      Items[0] := UnicodeString(IntToStr(Length(LangLayerJob.Spans))) + '|' + UnicodeString(IntToStr(
        Length(LangLayerJob.Hints))) + '|' + UnicodeString(IntToStr(Length(LangLayerJob.Lenses)));
      for I := 0 to High(LangLayerJob.Spans) do
        Items[1 + I] := LangLayerJob.Spans[I];
      for I := 0 to High(LangLayerJob.Hints) do
        Items[1 + Length(LangLayerJob.Spans) + I] := LangLayerJob.Hints[I];
      for I := 0 to High(LangLayerJob.Lenses) do
        Items[1 + Length(LangLayerJob.Spans) + Length(LangLayerJob.Hints) + I] := LangLayerJob.Lenses[I];
      LangLayerJob.Spans := nil;
      LangLayerJob.Hints := nil;
      LangLayerJob.Lenses := nil;
      LangLayerJob.Text := '';
      LangLayerJob.State := 0;
      AResult := SysStringArray(AVM, Items);
      exit;
    end;
    LangLayerJob.State := 0;
  end;
  if InterlockedCompareExchange(LangLayerJob.State, 0, 0) = 0 then begin
    LangLayerJob.VM := AVM;
    LangLayerJob.Text := Text;
    LangLayerJob.From := From;
    LangLayerJob.Upto := Upto;
    LangLayerJob.Want := Want;
    LangLayerJob.DocDir := LangDocDir;
    UniqueString(LangLayerJob.Text);
    UniqueString(LangLayerJob.DocDir);
    InterlockedExchange(LangLayerJob.State, 1);
    RTLEventSetEvent(LangLayerJob.Wake);
  end;
  AResult := SysStringArray(AVM, ['pending']);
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
      if Text[I] = #10 then
        Inc(Lines);
    LangFoldRanges(Toks, Syms, Lines, Out_);
    SetLength(Items, Out_.Count);
    for I := 0 to Out_.Count - 1 do
      Items[I] := TopazUTF8Decode(Out_[I]);
    AResult := SysStringArray(AVM, Items);
  finally
    Out_.Free;
    LangFreeSyms(Syms);
  end;
end;

var
  LangHostVM: TTopazXVirtualMachine = nil;

function LangDefinitionFile(const AText: UnicodeString; ALine, AColumn: Integer): TTopazLSPStrings;
var
  Toks: TLToks;
  Syms, Other: TList;
  T, First, K, PathStart, PathEnd, Found: SizeInt;
  Path, Module: UnicodeString;
  FileName: String;
  Sym: TLSym;
  Bind, Decl: TLBinding;

  function Locate(const AModule, AName: UnicodeString; out AResult: TTopazLSPStrings): Boolean;
  var
    N: SizeInt;
    Items: TList;
  begin
    AResult := nil;
    Result := LangModuleFile(LangHostVM, AModule, FileName);
    if not Result then
      exit;
    SetLength(AResult, 3);
    AResult[0] := TopazUTF8Decode(ExpandFileName(FileName));
    AResult[1] := '0';
    AResult[2] := '0';
    if AName = '' then
      exit;
    Items := LangFileSyms(FileName);
    for N := 0 to Items.Count - 1 do
      if (TLSym(Items[N]).Parent = '') and (TLSym(Items[N]).Kind <> 'module') and
        SameText(TLSym(Items[N]).Name, AName) then begin
        AResult[1] := UnicodeString(IntToStr(TLSym(Items[N]).Line));
        AResult[2] := UnicodeString(IntToStr(LangNameCol(LangLexFile(FileName), TLSym(Items[N]))));
        exit;
      end;
    Result := False;
    AResult := nil;
  end;

  function UsePath(AUse: SizeInt; out AStart, AEnd: SizeInt): UnicodeString;
  var
    N: SizeInt;
  begin
    Result := '';
    N := LangUseStart(Toks, AUse);
    AStart := N;
    while (N < Length(Toks)) and ((Toks[N].Kind = 'i') or (Toks[N].Text = '.')) do begin
      Result := Result + Toks[N].Text;
      Inc(N);
    end;
    AEnd := N - 1;
  end;

begin
  Result := nil;
  Toks := LangLex(AText);
  T := LangTokenAt(Toks, ALine, AColumn);
  if (T < 0) or (Toks[T].Kind <> 'i') then
    exit;

  First := T;
  while (First > 0) and (Toks[First - 1].Text <> ';') and not (Toks[First - 1].Kind in ['c', 'd']) do
    Dec(First);
  if (Toks[First].Low = 'use') and not LangIsDependency(Toks, First) then begin
    Path := UsePath(First, PathStart, PathEnd);
    if (T >= PathStart) and (T <= PathEnd) then
      Locate(Path, '', Result)
    else if T > PathEnd then
      if (Toks[T - 1].Low = 'as') and (T >= 2) then
        Locate(Path, Toks[T - 2].Text, Result)
      else
        Locate(Path, Toks[T].Text, Result);
    exit;
  end;

  Syms := LangSymbols(Toks);
  try
    Found := LangBindAt(LangHostVM, AText, Toks, Syms, T, Bind, Decl);
    if (Found >= 0) and (TLSym(Syms[Found]).Kind <> 'module') then
      exit;
  finally
    LangFreeSyms(Syms);
  end;

  if (T >= 2) and (Toks[T - 1].Text = '.') then begin
    for K := 0 to High(Toks) do
      if (Toks[K].Low = 'use') and not LangIsDependency(Toks, K) then begin
        Path := UsePath(K, PathStart, PathEnd);
        if (PathEnd >= 0) and (Toks[PathEnd].Low = Toks[T - 2].Low) and
          Locate(Path, Toks[T].Text, Result) then
          exit;
      end;
    exit;
  end;

  if LangPackageImport(LangHostVM, Toks, Toks[T].Text, Module, Sym, Other) then begin
    if not LangModuleFile(LangHostVM, Module, FileName) then
      exit;
    SetLength(Result, 3);
    Result[0] := TopazUTF8Decode(ExpandFileName(FileName));
    Result[1] := UnicodeString(IntToStr(Sym.Line));
    Result[2] := UnicodeString(IntToStr(LangNameCol(LangLexFile(FileName), Sym)));
  end;
end;

function LangQuery(const AName: String; const AText: UnicodeString; ALine, AColumn: Integer):
  TTopazLSPStrings;
var
  Args: TTopazXObjectArray;
  Res: TTopazXObject;
  Data: TTopazXTypeArrayData;
  One: TTopazXObjectArray;
  I: SizeInt;
begin
  Result := nil;
  if LangHostVM = nil then
    LangHostVM := TTopazXVirtualMachine.Create;
  if TopazLSPDocumentPath <> '' then
    LangDocDir := ExtractFilePath(UTF8Encode(TopazLSPDocumentPath));
  if AName = 'definitionfile' then
    exit(LangDefinitionFile(AText, ALine, AColumn));
  SetLength(Args, 3);
  Args[0] := TTopazXObject(NewText(LangHostVM, AText));
  if AName = 'diagnostics' then
    Args[1] := TTopazXObject(NewText(LangHostVM, TopazLSPDocumentPath))
  else
    Args[1] := TTopazXObject(NewInteger(LangHostVM, ALine));
  Args[2] := TTopazXObject(NewInteger(LangHostVM, AColumn));
  for I := 0 to 2 do
    LangHostVM.GC.AddRoot(Args[I]);
  Res := nil;
  try
    if AName = 'complete' then
      LangComplete(LangHostVM, Args, Res)
    else if AName = 'diagnostics' then
      LangDiagnostics(LangHostVM, Args, Res)
    else if AName = 'paramhints' then
      LangParamHints(LangHostVM, Args, Res)
    else if AName = 'hover' then
      LangHover(LangHostVM, Args, Res)
    else if AName = 'signature' then
      LangSignature(LangHostVM, Args, Res)
    else if AName = 'definition' then
      LangDefinition(LangHostVM, Args, Res)
    else if AName = 'references' then
      LangReferences(LangHostVM, Args, Res)
    else if AName = 'wordat' then
      LangWord(LangHostVM, Args, Res)
    else if AName = 'symbols' then
      LangSymbolsNative(LangHostVM, Args, Res)
    else if AName = 'format' then
      LangFormat(LangHostVM, Args, Res)
    else if AName = 'folds' then
      LangFolds(LangHostVM, Args, Res)
    else if AName = 'tokens' then
      LangTokens(LangHostVM, Args, Res);
    if Res = nil then
      exit;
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
    for I := 0 to 2 do
      LangHostVM.GC.RemoveRoot(Args[I]);
  end;
end;

function LangResolveName(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
  Text, Name, TypeName, Module, Real, Alias: UnicodeString;
  Toks, Context: TLToks;
  Syms, Home: TList;
  Parts: TStringList;
  Found, Owner: TLSym;
  Line, I, N, First: SizeInt;
  Decl: SizeInt;
  FileName: String;

  function TopLevel(AList: TList; const AName: UnicodeString): TLSym;
  var
    K: SizeInt;
  begin
    Result := nil;
    for K := 0 to AList.Count - 1 do
      if (TLSym(AList[K]).Parent = '') and (TLSym(AList[K]).Kind <> 'module') and
        SameText(TLSym(AList[K]).Name, AName) then
        exit(TLSym(AList[K]));
  end;

  function MemberIn(AList: TList; const AType, AName: UnicodeString): TLSym;
  var
    K: SizeInt;
    Members: TList;
  begin
    Result := nil;
    Members := TList.Create;
    try
      LangCollectMembers(AList, AType, Members, 0);
      for K := 0 to Members.Count - 1 do
        if SameText(TLSym(Members[K]).Name, AName) then
          Result := TLSym(Members[K]);
    finally
      Members.Free;
    end;
  end;

  function Part(AIndex: SizeInt): UnicodeString;
  begin
    Result := TopazUTF8Decode(Parts[AIndex]);
  end;

  procedure Answer(AList: TList; ASym: TLSym);
  var
    K, Col: SizeInt;
    Where: UnicodeString;
    Lexed: TLToks;
  begin
    Where := '';
    Lexed := Toks;
    if (AList <> Syms) and (LangFileCache <> nil) then
      for K := 0 to LangFileCache.Count - 1 do
        if TLangFile(LangFileCache.Objects[K]).Syms = AList then begin
          Where := TopazUTF8Decode(ExpandFileName(LangFileCache[K]));
          Lexed := LangLexFile(LangFileCache[K]);
        end;
    Col := 0;
    if ASym <> nil then
      Col := LangNameCol(Lexed, ASym);
    if ASym = nil then
      AResult := SysStringArray(AVM, [Where, '0', '0'])
    else
      AResult := SysStringArray(AVM, [Where, UnicodeString(IntToStr(ASym.Line)), UnicodeString(IntToStr(Col))]);
  end;

begin
  Result := True;
  VM := TTopazXVirtualMachine(AVM);
  Text := TextArg(AArguments, 0);
  Line := Integer(TextInt(AArguments, 1));
  Name := TextArg(AArguments, 2);
  AResult := nil;
  if (Length(Name) > 2) and (Copy(Name, Length(Name) - 1, 2) = '()') then
    SetLength(Name, Length(Name) - 2);
  Parts := TStringList.Create;
  Toks := LangLex(Text);
  Syms := LangSymbols(Toks);
  try
    Parts.StrictDelimiter := True;
    Parts.Delimiter := '.';
    Parts.DelimitedText := UTF8Encode(Name);
    for I := 0 to Parts.Count - 1 do begin
      if Parts[I] = '' then
        Parts.Clear;
      if Parts.Count = 0 then
        break;
      for N := 1 to Length(Parts[I]) do
        if not (Parts[I][N] in ['A'..'Z', 'a'..'z', '0'..'9', '_', '&', '$', #128..#255]) then begin
          Parts.Clear;
          break;
        end;
      if Parts.Count = 0 then
        break;
    end;
    if Parts.Count > 0 then begin
      Home := Syms;
      Context := Toks;
      Owner := LangInnermost(Syms, Line, False);
      if (Owner <> nil) and not Owner.IsType then
        Owner := LangFindType(Syms, Owner.Parent);
      First := 0;
      TypeName := '';
      Found := nil;
      for I := Parts.Count - 1 downto 1 do begin
        Module := '';
        for N := 0 to I do
          if N = 0 then
            Module := Part(N)
          else
            Module := Module + '.' + Part(N);
        if LangModuleFile(VM, Module, FileName) then begin
          Home := LangFileSyms(FileName);
          Context := LangLexFile(FileName);
          First := I + 1;
          break;
        end;
      end;
      if First >= Parts.Count then
        Answer(Home, nil)
      else begin
        if SameText(Part(First), 'self') and (Owner <> nil) then begin
          TypeName := Owner.Name;
          Found := Owner;
        end else begin
          if (First = 0) and (Owner <> nil) then
            Found := MemberIn(Syms, Owner.Name, Part(0));
          if Found = nil then
            Found := TopLevel(Home, Part(First));
          if (Found = nil) and (First = 0) and LangImportEntry(VM, Toks, -1, Part(0), Module, Real, Alias,
            Decl) and LangModuleFile(VM, Module, FileName) then begin
            Home := LangFileSyms(FileName);
            Context := LangLexFile(FileName);
            Found := TopLevel(Home, Real);
          end;
          if Found <> nil then
            if Found.IsType then
              TypeName := Found.Name
            else
              TypeName := Found.TypeName;
        end;
        for I := First + 1 to Parts.Count - 1 do begin
          if Found = nil then
            break;
          Found := nil;
          if (TypeName <> '') and LangTypeHome(VM, TypeName, Home, Context) then begin
            Found := MemberIn(Home, TypeName, Part(I));
            if Found <> nil then
              TypeName := Found.TypeName;
          end;
        end;
        if (Found = nil) and (Parts.Count = 1) then begin
          N := 0;
          for I := 0 to Syms.Count - 1 do
            if (TLSym(Syms[I]).Parent <> '') and (TLSym(Syms[I]).Kind <> 'param') and
              SameText(TLSym(Syms[I]).Name, Part(0)) then begin
              Found := TLSym(Syms[I]);
              Home := Syms;
              Inc(N);
            end;
          if N <> 1 then
            Found := nil;
        end;
        if Found <> nil then
          Answer(Home, Found);
      end;
    end;
  finally
    LangFreeSyms(Syms);
    Parts.Free;
  end;
  if AResult = nil then
    AResult := SysStringArray(AVM, []);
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
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'DIAGNOSTICSASYNC', @LangDiagnosticsAsync, ['TEXT'], [S], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'DIAGNOSTICSASYNC', @LangDiagnosticsAsync, ['TEXT', 'PATH'], [S, S], SA);
  PrepareLangVirtual;
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'PROVIDE', @LangProvide, ['PATH', 'TEXT'], [S, S], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'SYMBOLS', @LangSymbolsNative, ['TEXT'], [S], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'COMPLETE', @LangComplete, ['TEXT', 'LINE', 'COLUMN'], [S, I, I], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'COMPLETEASYNC', @LangCompleteAsync, ['TEXT', 'LINE', 'COLUMN'], [S, I, I], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'HOVER', @LangHover, ['TEXT', 'LINE', 'COLUMN'], [S, I, I], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'SIGNATURE', @LangSignature, ['TEXT', 'LINE', 'COLUMN'], [S, I, I], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'DEFINITION', @LangDefinition, ['TEXT', 'LINE', 'COLUMN'], [S, I, I], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'RESOLVE', @LangResolveName, ['TEXT', 'LINE', 'NAME'], [S, I, S], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'REFERENCES', @LangReferences, ['TEXT', 'LINE', 'COLUMN'], [S, I, I], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'REFERENCESASYNC', @LangReferencesAsync, ['TEXT', 'LINE', 'COLUMN'], [S, I, I], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'WORDAT', @LangWord, ['TEXT', 'LINE', 'COLUMN'], [S, I, I], S);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'FORMAT', @LangFormat, ['TEXT', 'WIDTH'], [S, I], S);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'OUTLINE', @LangOutline, ['TEXT'], [S], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'MEMBERS', @LangMembers, ['TEXT'], [S], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'BREADCRUMB', @LangBreadcrumb, ['TEXT', 'LINE'], [S, I], S);
  TopazLSPLanguageQuery := @LangQuery;
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'TOKENS', @LangTokens, ['TEXT'], [S], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'FOLDS', @LangFolds, ['TEXT'], [S], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'KEYWORDS', @LangKeywordsNative, [], [], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'SPANS', @LangSpans, ['TEXT', 'FROM', 'TO'], [S, I, I], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'LAYERSASYNC', @LangLayersAsync, ['TEXT', 'FROM', 'TO', 'WANT'], [S, I, I, I], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'SYMBOLAT', @LangSymbolAt, ['TEXT', 'LINE', 'COLUMN'], [S, I, I], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'FOLDMAP', @LangFoldMap, ['TEXT'], [S], S);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'FOLDMAPASYNC', @LangFoldMapAsync, ['TEXT'], [S], S);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'STICKY', @LangSticky, ['TEXT', 'LINE'], [S, I], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'LENS', @LangLens, ['TEXT', 'FROM', 'TO'], [S, I, I], SA);
  SysAddFunc(AVM, 'CORE.LANGUAGE', 'PARAMHINTS', @LangParamHints, ['TEXT', 'FROM', 'TO'], [S, I, I], SA);
end;
