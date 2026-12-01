type
  TLTok = record
    Line, Col, EndLine, EndCol: Integer;
    Kind: Char;                 { i identifier, n number, s string, c comment, d doc comment, p punctuation }
    Text, Low: UnicodeString;
  end;
  TLToks = array of TLTok;

  TLSym = class
    Kind, Name, Sig, Doc, Parent, TypeName, Bases: UnicodeString;
    Line, Col, EndLine, Order: Integer;
    IsType, IsFunc: Boolean;
  end;

function LangIsIdent(AChar: System.WideChar): Boolean; inline;
begin
  Result := (AChar in ['A'..'Z', 'a'..'z', '0'..'9', '_', '$', '&']) or (Ord(AChar) > 191);
end;

function LangLex(const AText: UnicodeString): TLToks;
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

function LangSymbols(const AToks: TLToks): TList;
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
  begin
    Result := TLSym.Create;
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
    while (Scope.Count > 0) and (ACol <= TLSym(Scope[Scope.Count - 1]).Col) do begin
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

procedure LangFreeSyms(ASyms: TList);
var
  I: SizeInt;
begin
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

const
  LangKeywords = 'begin end if then else while do for to in var const function method constructor destructor component feature type of use module exit break continue try except finally raise and or not div mod true false nil as is property public private protected attribute event generator async await new case repeat until record enum array map auto self result return';

{ Diagnostics(Text) -> ["line|col|length|severity|message"]; the real parser decides. }
function LangDiagnostics(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Module: TTopazASTModule;
  Items: array of UnicodeString;
  Msg, Where: UnicodeString;
  Line, Col, P, Q: SizeInt;
  Text: UnicodeString;
  Toks: TLToks;
begin
  Result := True;
  Items := nil;
  Text := TextArg(AArguments, 0);
  try
    { the analysis VM keeps every literal of every parse alive, so it is recycled regularly }
    if (LangProject <> nil) and (LangParses >= 40) then begin
      LangProject.Free;
      LangProject := nil;
      LangParses := 0;
    end;
    if LangProject = nil then LangProject := TTopazASTProject.Create;
    Inc(LangParses);
    Module := TTopazASTModule.Load(LangProject, 'DOCUMENT', Text);
    try
      if Module.ParserError.Occured then begin
        Msg := TrimRight(Module.ParserError.Message);
        Line := 0;
        Col := 0;
        { the message continues with "--> path:line:column" and a source preview }
        P := Pos('-->', Msg);
        if P > 0 then begin
          Where := Copy(Msg, P + 3, MaxInt);
          Q := Pos(#10, Where);
          if Q > 0 then Where := Copy(Where, 1, Q - 1);
          Where := Trim(Where);
          Q := LastDelimiter(':', string(Where));
          if Q > 0 then begin
            Col := StrToIntDef(string(Copy(Where, Q + 1, MaxInt)), 1) - 1;
            Where := Copy(Where, 1, Q - 1);
            Q := LastDelimiter(':', string(Where));
            Line := StrToIntDef(string(Copy(Where, Q + 1, MaxInt)), 1) - 1;
          end;
          Msg := Copy(Msg, 1, P - 1);
        end;
        P := Pos(#10, Msg);
        if P > 0 then Msg := Copy(Msg, 1, P - 1);
        Msg := Trim(Msg);
        Toks := LangLex(Text);
        SetLength(Items, 1);
        Items[0] := UnicodeString(IntToStr(Line)) + '|' + UnicodeString(IntToStr(Col)) + '|1|error|' + LangClean(Msg);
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
      for Word in SplitString(LangKeywords, ' ') do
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
  Found: Boolean;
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
      if (P > 0) and (LineText[P] = '.') then begin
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
        if Sym <> nil then begin
          AResult := SysStringArray(AVM, [Sym.Kind, Sym.Sig, Sym.Doc]);
          Found := True;
        end else if Pos(' ' + Toks[T].Low + ' ', ' ' + LowerCase(LangKeywords) + ' ') > 0 then begin
          AResult := SysStringArray(AVM, ['keyword', Name, '']);
          Found := True;
        end;
      end;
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
end;
