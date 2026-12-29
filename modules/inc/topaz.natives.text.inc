{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

function TextArg(const AArgs: TTopazXObjectArray; AIndex: SizeInt): UnicodeString;
begin
  Result := '';
  if not Assigned(AArgs[AIndex]) or not Assigned(AArgs[AIndex].Data) then
    exit;
  case AArgs[AIndex].TargetType.CurrentKind of
    okChar: Result := UnicodeString(PChar(AArgs[AIndex].Data)^);
    okWideChar: Result := UnicodeString(PWideChar(AArgs[AIndex].Data)^);
    okAnsiString: Result := TopazUTF8Decode(AnsiString(AArgs[AIndex].Data));
    okRawByteString: Result := TopazUTF8Decode(RawByteString(AArgs[AIndex].Data));
    okWideString: Result := WideString(AArgs[AIndex].Data);
  else
    Result := UnicodeString(AArgs[AIndex].Data);
  end;
end;

function TextInt(const AArgs: TTopazXObjectArray; AIndex: SizeInt): SizeInt; inline;
begin
  Result := TTopazXTypeInteger(AArgs[AIndex].TargetType).AsLongInteger(AArgs[AIndex]);
end;

function TextResult(AVM: TTopazVirtualMachineBase; const AValue: UnicodeString): TTopazXObject; inline;
begin
  Result := NewText(AVM, AValue);
end;

function TextLength(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := TTopazXObject(NewInteger(AVM, Length(TextArg(AArguments, 0))));
  Result := True;
end;

function TextCopy(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Start, Count: SizeInt;
begin
  Start := Math.Max(0, TextInt(AArguments, 1));
  Count := Math.Max(0, TextInt(AArguments, 2));
  AResult := TextResult(AVM, Copy(TextArg(AArguments, 0), Start + 1, Count));
  Result := True;
end;

function TextInsert(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  S: UnicodeString;
  Index: SizeInt;
begin
  S := TextArg(AArguments, 0);
  Index := Math.Max(0, Math.Min(Length(S), TextInt(AArguments, 1)));
  AResult := TextResult(AVM, Copy(S, 1, Index) + TextArg(AArguments, 2) + Copy(S, Index + 1, MaxInt));
  Result := True;
end;

function TextDelete(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  S: UnicodeString;
  Index, Count: SizeInt;
begin
  S := TextArg(AArguments, 0);
  Index := Math.Max(0, TextInt(AArguments, 1));
  Count := Math.Max(0, TextInt(AArguments, 2));
  Delete(S, Index + 1, Count);
  AResult := TextResult(AVM, S);
  Result := True;
end;

function TextFind(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Start: SizeInt;
begin
  Start := Math.Max(0, TextInt(AArguments, 2));
  AResult := TTopazXObject(NewInteger(AVM, 
    Pos(TextArg(AArguments, 1), TextArg(AArguments, 0), Start + 1) - 1));
  Result := True;
end;

function TextUpper(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := TextResult(AVM, UnicodeUpperCase(TextArg(AArguments, 0)));
  Result := True;
end;

function TextLower(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := TextResult(AVM, UnicodeLowerCase(TextArg(AArguments, 0)));
  Result := True;
end;

function TextTrim(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := TextResult(AVM, Trim(TextArg(AArguments, 0)));
  Result := True;
end;

function TextCharCode(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  S: UnicodeString;
  Index: SizeInt;
  Code: SizeInt;
begin
  S := TextArg(AArguments, 0);
  Index := TextInt(AArguments, 1);
  Code := -1;
  if (Index >= 0) and (Index < Length(S)) then
    Code := Ord(S[Index + 1]);
  AResult := TTopazXObject(NewInteger(AVM, Code));
  Result := True;
end;

function TextFromCharCode(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := TextResult(AVM, UnicodeString(System.WideChar(TextInt(AArguments, 0) and $FFFF)));
  Result := True;
end;

type

  { TTextScanSpec }

  TTextScanSpec = record
    Source, Keywords, Types, LineComment, Quotes: UnicodeString;
    HashKind: SizeInt;
    CaseSensitive, Assembly: Boolean;
    BlockStarts, BlockEnds: array of UnicodeString;
    BlockKinds: array of SizeInt;
  end;

var
  TextScanCache: TTextScanSpec;

procedure TextScanParse(const ASpec: UnicodeString);
var
  Fields: array of UnicodeString;
  I, Start: SizeInt;
  Blocks, Item: UnicodeString;
  Parts: array of UnicodeString;

  procedure Split(const AText: UnicodeString; ASeparator: System.WideChar; out AParts: array of UnicodeString;
    AMax: SizeInt);
  var
    P, From, N: SizeInt;
  begin
    N := 0;
    From := 1;
    for P := 1 to Length(AText) + 1 do
      if (P > Length(AText)) or (AText[P] = ASeparator) then begin
        if N < AMax then
          AParts[N] := Copy(AText, From, P - From);
        Inc(N);
        From := P + 1;
      end;
    while N < AMax do begin
      AParts[N] := '';
      Inc(N);
    end;
  end;

begin
  if (ASpec <> '') and (TextScanCache.Source = ASpec) then
    exit;
  TextScanCache.Source := ASpec;
  SetLength(Fields, 8);
  Split(ASpec, #30, Fields, 8);
  TextScanCache.Keywords := Fields[0];
  TextScanCache.Types := Fields[1];
  TextScanCache.LineComment := Fields[2];
  TextScanCache.Quotes := Fields[3];
  TextScanCache.HashKind := StrToIntDef(string(Fields[4]), 0);
  TextScanCache.CaseSensitive := Fields[5] = '1';
  Blocks := Fields[6];
  TextScanCache.Assembly := Fields[7] = '1';
  SetLength(TextScanCache.BlockStarts, 0);
  SetLength(TextScanCache.BlockEnds, 0);
  SetLength(TextScanCache.BlockKinds, 0);
  Start := 1;
  for I := 1 to Length(Blocks) + 1 do
    if (I > Length(Blocks)) or (Blocks[I] = #29) then begin
      Item := Copy(Blocks, Start, I - Start);
      Start := I + 1;
      if Item = '' then
        continue;
      SetLength(Parts, 3);
      Split(Item, #31, Parts, 3);
      SetLength(TextScanCache.BlockStarts, Length(TextScanCache.BlockStarts) + 1);
      SetLength(TextScanCache.BlockEnds, Length(TextScanCache.BlockEnds) + 1);
      SetLength(TextScanCache.BlockKinds, Length(TextScanCache.BlockKinds) + 1);
      TextScanCache.BlockStarts[High(TextScanCache.BlockStarts)] := Parts[0];
      TextScanCache.BlockEnds[High(TextScanCache.BlockEnds)] := Parts[1];
      TextScanCache.BlockKinds[High(TextScanCache.BlockKinds)] := StrToIntDef(string(Parts[2]), 3);
    end;
end;

function TextScanWordChar(AChar: System.WideChar): Boolean; inline;
begin
  Result := ((AChar >= '0') and (AChar <= '9')) or ((AChar >= 'A') and (AChar <= 'Z')) or
    ((AChar >= 'a') and (AChar <= 'z')) or (AChar = '_') or (AChar = '$') or (Ord(AChar) > 191);
end;

function TextScanCode(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
  Line, Word: UnicodeString;
  State, I, Size, B, Found, Start, Close, Kind, Count, Delta, Depth: SizeInt;
  C, D: System.WideChar;
  Spans: array of SizeInt;
  Cache: ^TTextScanSpec;
  InAsm, Pending: Boolean;

  procedure AddSpan(AStart, AEnd, AKind: SizeInt);
  begin
    if AEnd <= AStart then
      exit;
    if Count + 3 > Length(Spans) then
      SetLength(Spans, Max(48, Length(Spans) * 2));
    Spans[Count] := AStart;
    Spans[Count + 1] := AEnd;
    Spans[Count + 2] := AKind;
    Inc(Count, 3);
  end;

  procedure ScanAsm;
  var
    P, Q, Words, Commas, Brackets, BrComma: SizeInt;
    Op, W: UnicodeString;
    Cls, Quote, Ch: System.WideChar;
  begin
    P := I;
    while (P < Size) and (Line[P + 1] <= ' ') do
      Inc(P);
    if (P + 3 <= Size) and (UnicodeLowerCase(Copy(Line, P + 1, 3)) = 'end') and
      ((P + 3 = Size) or not TextScanWordChar(Line[P + 4])) then begin
      InAsm := False;
      I := P;
      exit;
    end;
    Words := 0;
    Commas := 0;
    Brackets := 0;
    BrComma := 0;
    Op := '';
    while P < Size do begin
      Ch := Line[P + 1];
      if Ch <= ' ' then
        Inc(P)
      else if Ch = '{' then begin
        Q := P;
        while (Q < Size) and (Line[Q + 1] <> '}') do
          Inc(Q);
        if Q < Size then
          Inc(Q);
        AddSpan(P, Q, 3);
        P := Q;
      end else if (Ch = '/') and (P + 1 < Size) and (Line[P + 2] = '/') then begin
        AddSpan(P, Size, 3);
        P := Size;
      end else if (Ch = '''') or (Ch = '"') then begin
        Quote := Ch;
        Q := P + 1;
        while Q < Size do begin
          if (Quote = '"') and (Line[Q + 1] = '\') then
            Inc(Q, 2)
          else if Line[Q + 1] = Quote then begin
            Inc(Q);
            break;
          end else
            Inc(Q);
        end;
        if Q > Size then
          Q := Size;
        AddSpan(P, Q, 2);
        P := Q;
      end else if Ch = '#' then begin
        Q := P + 1;
        if (Q < Size) and ((Line[Q + 1] = '-') or (Line[Q + 1] = '+')) then
          Inc(Q);
        while (Q < Size) and (TextScanWordChar(Line[Q + 1]) or (Line[Q + 1] = '.')) do
          Inc(Q);
        AddSpan(P, Q, 4);
        P := Q;
        Inc(Words);
      end else if TextScanWordChar(Ch) then begin
        Q := P;
        while (Q < Size) and (TextScanWordChar(Line[Q + 1]) or (Line[Q + 1] = '.')) do
          Inc(Q);
        W := Copy(Line, P + 1, Q - P);
        Cls := TopazAsmWordClass(W);
        if (Ch >= '0') and (Ch <= '9') then
          AddSpan(P, Q, 4)
        else if (Q < Size) and (Line[Q + 1] = ':') and (Words = 0) then begin
          AddSpan(P, Q, 12);
          Inc(Q);
          Words := -1;
          Op := '';
        end else if (Words = 0) and (Cls = 'm') then begin
          AddSpan(P, Q, 1);
          Op := UnicodeLowerCase(W);
        end else if (Brackets > 0) and (BrComma = 0) and
          not ((Cls = 'r') and (UnicodeLowerCase(Copy(W, 1, 1)) = 'o')) then
          Words := Words
        else if Cls = 'r' then
          AddSpan(P, Q, 7)
        else if Brackets > 0 then
          Words := Words
        else if ((Op = 'cast') or (Op = 'new')) and (Commas = 1) then
          AddSpan(P, Q, 5)
        else
          AddSpan(P, Q, 12);
        Inc(Words);
        P := Q;
      end else begin
        if Ch = '[' then begin
          Inc(Brackets);
          BrComma := 0;
        end else if (Ch = ']') and (Brackets > 0) then
          Dec(Brackets)
        else if Ch = ',' then begin
          Inc(Commas);
          Inc(BrComma);
        end;
        Inc(P);
      end;
    end;
    I := Size;
  end;

  procedure Finish(AState: SizeInt);
  var
    K: SizeInt;
    Encoded: UnicodeString;
  begin
    SetLength(Encoded, Count + 1);
    Encoded[1] := System.WideChar(AState);
    for K := 0 to Count - 1 do
      Encoded[K + 2] := System.WideChar(Math.Min(Spans[K], 65535));
    AResult := TextResult(VM, Encoded);
  end;

begin
  VM := TTopazXVirtualMachine(AVM);
  Line := TextArg(AArguments, 0);
  State := TextInt(AArguments, 1);
  TextScanParse(TextArg(AArguments, 2));
  Cache := @TextScanCache;
  Size := Length(Line);
  Count := 0;
  I := 0;
  Result := True;
  InAsm := False;
  Pending := False;
  Depth := 0;
  if State >= 65000 then begin
    InAsm := State = 65000;
    Pending := State = 65001;
    State := 0;
  end;
  if InAsm then begin
    ScanAsm;
    if InAsm then begin
      Finish(65000);
      exit;
    end;
  end;
  if State > 0 then begin
    B := State - 1;
    if B > High(Cache^.BlockEnds) then
      State := 0
    else begin
      Close := PosEx(Cache^.BlockEnds[B], Line, 1) - 1;
      if Close < 0 then begin
        AddSpan(0, Size, Cache^.BlockKinds[B]);
        Finish(State);
        exit;
      end;
      I := Close + Length(Cache^.BlockEnds[B]);
      AddSpan(0, I, Cache^.BlockKinds[B]);
    end;
  end;
  while I < Size do begin
    C := Line[I + 1];
    if (Cache^.LineComment <> '') and (C = Cache^.LineComment[1]) and
      (Copy(Line, I + 1, Length(Cache^.LineComment)) = Cache^.LineComment) then begin
      AddSpan(I, Size, 3);
      break;
    end;
    Found := -1;
    for B := 0 to High(Cache^.BlockStarts) do
      if (Cache^.BlockStarts[B] <> '') and (C = Cache^.BlockStarts[B][1]) and
        (Copy(Line, I + 1, Length(Cache^.BlockStarts[B])) = Cache^.BlockStarts[B]) then begin
        Found := B;
        break;
      end;
    if Found >= 0 then begin
      Delta := Length(Cache^.BlockStarts[Found]);
      Close := PosEx(Cache^.BlockEnds[Found], Line, I + Delta + 1) - 1;
      if Close < 0 then begin
        AddSpan(I, Size, Cache^.BlockKinds[Found]);
        Finish(Found + 1);
        exit;
      end;
      AddSpan(I, Close + Length(Cache^.BlockEnds[Found]), Cache^.BlockKinds[Found]);
      I := Close + Length(Cache^.BlockEnds[Found]);
      continue;
    end;
    if Pos(C, Cache^.Quotes) > 0 then begin
      Start := I;
      Inc(I);
      while I < Size do begin
        D := Line[I + 1];
        if D = '\' then
          Inc(I, 2)
        else if D = C then begin
          Inc(I);
          break;
        end else
          Inc(I);
      end;
      if I > Size then
        I := Size;
      AddSpan(Start, I, 2);
      continue;
    end;
    if (C = '#') and (Cache^.HashKind > 0) then begin
      Start := I;
      Inc(I);
      while (I < Size) and TextScanWordChar(Line[I + 1]) do
        Inc(I);
      AddSpan(Start, I, Cache^.HashKind);
      continue;
    end;
    if (C >= '0') and (C <= '9') then begin
      Start := I;
      while (I < Size) and (TextScanWordChar(Line[I + 1]) or (Line[I + 1] = '.')) do
        Inc(I);
      AddSpan(Start, I, 4);
      continue;
    end;
    if TextScanWordChar(C) then begin
      Start := I;
      while (I < Size) and TextScanWordChar(Line[I + 1]) do
        Inc(I);
      Word := Copy(Line, Start + 1, I - Start);
      if not Cache^.CaseSensitive then
        Word := UnicodeLowerCase(Word);
      Word := ' ' + Word + ' ';
      Kind := 0;
      if Pos(Word, Cache^.Keywords) > 0 then
        Kind := 1
      else if Pos(Word, Cache^.Types) > 0 then
        Kind := 5;
      if Kind > 0 then
        AddSpan(Start, I, Kind);
      if Cache^.Assembly then begin
        if (UnicodeLowerCase(Word) = ' asm ') and not Pending then begin
          InAsm := True;
          ScanAsm;
          if InAsm then begin
            Finish(65000);
            exit;
          end;
        end else if (UnicodeLowerCase(Word) = ' assembly ') and (Start > 0) and (Line[Start] = '@') then begin
          Pending := True;
          Depth := 0;
        end;
      end;
      continue;
    end;
    if Pending then begin
      if C = '(' then
        Inc(Depth)
      else if C = ')' then
        Dec(Depth)
      else if (C = ';') and (Depth <= 0) then begin
        Pending := False;
        Inc(I);
        InAsm := True;
        ScanAsm;
        if InAsm then begin
          Finish(65000);
          exit;
        end;
        continue;
      end;
    end;
    Inc(I);
  end;
  if Pending then
    Finish(65001)
  else
    Finish(0);
end;

function TextSplitLines(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
  Text, Cleaned: UnicodeString;
  I, Start, Size, Out: SizeInt;
  Data: TTopazXTypeArrayData;
begin
  VM := TTopazXVirtualMachine(AVM);
  Text := TextArg(AArguments, 0);
  SetLength(Cleaned, Length(Text) * 2);
  Out := 0;
  for I := 1 to Length(Text) do
    case Text[I] of
      #13: ;
      #9: begin
        Cleaned[Out + 1] := ' ';
        Cleaned[Out + 2] := ' ';
        Inc(Out, 2);
      end;
    else
      Inc(Out);
      Cleaned[Out] := Text[I];
    end;
  SetLength(Cleaned, Out);
  AResult := TTopazXObject.New(VM, TTopazXType(VM.GetGlobalType(Hash('ARRAY(UNICODESTRING)'))));
  VM.GC.AddRoot(AResult);
  try
    Data := TTopazXTypeArrayData(AResult.TypData);
    Start := 1;
    Size := Length(Cleaned);
    for I := 1 to Size + 1 do
      if (I > Size) or (Cleaned[I] = #10) then begin
        Data.Add(NewText(VM, Copy(Cleaned, Start, I - Start)));
        Start := I + 1;
      end;
  finally
    VM.GC.RemoveRoot(AResult);
  end;
  Result := True;
end;

function TextCharCodes(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
  Text: UnicodeString;
  I: SizeInt;
  Data: TTopazXTypeArrayData;
begin
  VM := TTopazXVirtualMachine(AVM);
  Text := TextArg(AArguments, 0);
  AResult := TTopazXObject.New(VM, TTopazXType(VM.GetGlobalType(Hash('ARRAY(INTEGER)'))));
  VM.GC.AddRoot(AResult);
  try
    Data := TTopazXTypeArrayData(AResult.TypData);
    for I := 1 to Length(Text) do
      Data.Add(TTopazXObject(NewInteger(VM, Ord(Text[I]))));
  finally
    VM.GC.RemoveRoot(AResult);
  end;
  Result := True;
end;

function TextJoinLines(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TTopazXTypeArrayData;
  Separator, Joined: UnicodeString;
  I: SizeInt;
  Item: TTopazXObject;
begin
  Separator := TextArg(AArguments, 1);
  Joined := '';
  Data := TTopazXTypeArrayData(AArguments[0].TypData);
  for I := 0 to Data.Size - 1 do begin
    Item := Data[I];
    if I > 0 then
      Joined := Joined + Separator;
    if Assigned(Item) and Assigned(Item.Data) then
      Joined := Joined + UnicodeString(Item.Data);
  end;
  AResult := TextResult(AVM, Joined);
  Result := True;
end;

function TextWordBlob(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TTopazXTypeArrayData;
  List: TStringList;
  Line: UnicodeString;
  From, Upto, L, I, Start: SizeInt;
  Item: TTopazXObject;
  Blob: UnicodeString;
begin
  Data := TTopazXTypeArrayData(AArguments[0].TypData);
  From := Math.Max(0, TextInt(AArguments, 1));
  Upto := Math.Min(Data.Size - 1, TextInt(AArguments, 2));
  List := TStringList.Create;
  try
    List.CaseSensitive := False;
    List.Sorted := True;
    List.Duplicates := dupIgnore;
    for L := From to Upto do begin
      Item := Data[L];
      if not Assigned(Item) or not Assigned(Item.Data) then
        continue;
      Line := UnicodeString(Item.Data);
      I := 1;
      while I <= Length(Line) do begin
        if TextScanWordChar(Line[I]) and not ((Line[I] >= '0') and (Line[I] <= '9')) then begin
          Start := I;
          while (I <= Length(Line)) and TextScanWordChar(Line[I]) do
            Inc(I);
          if (I - Start > 2) and (List.Count < 500) then
            List.Add(string(Copy(Line, Start, I - Start)));
        end else
          Inc(I);
      end;
    end;
    Blob := #10;
    for I := 0 to List.Count - 1 do
      Blob := Blob + UnicodeString(List[I]) + #10;
  finally
    List.Free;
  end;
  AResult := TextResult(AVM, Blob);
  Result := True;
end;

function TextJoinRange(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TTopazXTypeArrayData;
  Joined, Piece: UnicodeString;
  From, Upto, MaxChars, I: SizeInt;
  Item: TTopazXObject;
begin
  Data := TTopazXTypeArrayData(AArguments[0].TypData);
  From := Math.Max(0, TextInt(AArguments, 1));
  Upto := Math.Min(Data.Size - 1, From + TextInt(AArguments, 2) - 1);
  MaxChars := TextInt(AArguments, 3);
  Joined := '';
  for I := From to Upto do begin
    Item := Data[I];
    Piece := '';
    if Assigned(Item) and Assigned(Item.Data) then
      Piece := UnicodeString(Item.Data);
    if (MaxChars > 0) and (Length(Piece) > MaxChars) then
      SetLength(Piece, MaxChars);
    Joined := Joined + Piece + #10;
  end;
  AResult := TextResult(AVM, Joined);
  Result := True;
end;

function TextJoinCells(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TTopazXTypeArrayData;
  Joined: UnicodeString;
  From, Count, I: SizeInt;
  Item: TTopazXObject;
  C: System.WideChar;
begin
  Data := TTopazXTypeArrayData(AArguments[0].TypData);
  From := TextInt(AArguments, 1);
  Count := TextInt(AArguments, 2);
  Joined := '';
  if (From >= 0) and (Count > 0) and (From + Count <= Data.Size) then begin
    SetLength(Joined, Count);
    for I := 0 to Count - 1 do begin
      Item := Data[From + I];
      C := #0;
      if Assigned(Item) and Assigned(Item.Data) and (Length(UnicodeString(Item.Data)) = 1) then
        C := UnicodeString(Item.Data)[1];
      if (C = #0) or ((Ord(C) > 591) and ((Ord(C) < $2500) or (Ord(C) > $259F))) then begin
        Joined := '';
        Break;
      end;
      Joined[I + 1] := C;
    end;
  end;
  AResult := TextResult(AVM, Joined);
  Result := True;
end;

function TextIndent(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
  N: SizeInt;
begin
  Text := TextArg(AArguments, 0);
  N := 0;
  while (N < Length(Text)) and (Text[N + 1] = ' ') do
    Inc(N);
  if N = Length(Text) then
    N := -1;
  AResult := TTopazXObject(NewInteger(AVM, N));
  Result := True;
end;

procedure RegisterStdText(AVM: TTopazVirtualMachineBase);
var
  VM: TTopazXVirtualMachine;
  Module: TTopazXModule;
  S, I: TTopazXType;

  procedure Add(const AName: UnicodeString; ACode: TTopazXFunctionOverloadCodePtr;
    const ANames: array of UnicodeString; const ATypes: array of TTopazXType; AReturn: TTopazXType);
  var
    Proto: TTopazFunctionPrototype;
    Func: TTopazXFunction;
    Overload: TTopazXFunctionInbuiltOverload;
    K: SizeInt;
  begin
    Proto := Default(TTopazFunctionPrototype);
    Proto.Flags := [fpfInbuilt];
    for K := 0 to High(ANames) do
      Proto.AddParam(ANames[K], TTopazFunctionPrototypeParamProperty.Create(ATypes[K], prfConst));
    Proto.ReturnXType := AReturn;
    Proto.UpdateHash;
    Func := TTopazXFunction.Create(AName);
    Overload := TTopazXFunctionInbuiltOverload.Create(ACode, AName);
    Overload.Prototype := Proto;
    Overload.StrictArity := True;
    Overload.DirectScalars := True;
    Func.Overloads.Add(Overload);
    Module.AddVariable(Func);
  end;
begin
  VM := TTopazXVirtualMachine(AVM);
  Module := VM.Modules[Hash('CORE.TEXT')];
  S := VM.BasicTypeByKind(okUnicodeString);
  I := VM.BasicTypeByKind(okInt64);
  Add('LENGTH', @TextLength, ['TEXT'], [S], I);
  Add('COPY', @TextCopy, ['TEXT', 'START', 'COUNT'], [S, I, I], S);
  Add('INSERT', @TextInsert, ['TEXT', 'INDEX', 'PART'], [S, I, S], S);
  Add('DELETE', @TextDelete, ['TEXT', 'INDEX', 'COUNT'], [S, I, I], S);
  Add('FIND', @TextFind, ['TEXT', 'PART', 'START'], [S, S, I], I);
  Add('UPPER', @TextUpper, ['TEXT'], [S], S);
  Add('LOWER', @TextLower, ['TEXT'], [S], S);
  Add('TRIM', @TextTrim, ['TEXT'], [S], S);
  Add('CHARCODE', @TextCharCode, ['TEXT', 'INDEX'], [S, I], I);
  Add('CHARCODES', @TextCharCodes, ['TEXT'], [S], TTopazXType(VM.GetGlobalType(
    Hash('ARRAY(INTEGER)'))));
  Add('FROMCHARCODE', @TextFromCharCode, ['CODE'], [I], S);
  Add('SCANCODE', @TextScanCode, ['LINE', 'STATE', 'SPEC'], [S, I, S], S);
  Add('SPLITLINES', @TextSplitLines, ['TEXT'], [S], TTopazXType(VM.GetGlobalType(
    Hash('ARRAY(UNICODESTRING)'))));
  Add('INDENT', @TextIndent, ['LINE'], [S], I);
  Add('JOINCELLS', @TextJoinCells, ['ITEMS', 'FROM', 'COUNT'], [TTopazXType(
    VM.GetGlobalType(Hash('ARRAY(UNICODESTRING)'))), I, I], S);
  Add('JOINRANGE', @TextJoinRange, ['ITEMS', 'FROM', 'COUNT', 'MAXCHARS'],
    [TTopazXType(VM.GetGlobalType(Hash('ARRAY(UNICODESTRING)'))), I, I, I], S);
  Add('WORDBLOB', @TextWordBlob, ['ITEMS', 'FROM', 'TO'], [TTopazXType(
    VM.GetGlobalType(Hash('ARRAY(UNICODESTRING)'))), I, I], S);
  Add('JOINLINES', @TextJoinLines, ['ITEMS', 'SEPARATOR'], [TTopazXType(
    VM.GetGlobalType(Hash('ARRAY(UNICODESTRING)'))), S], S);
end;
