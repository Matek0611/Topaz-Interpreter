{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

function JsonParse(const AText: String): TJSONData;
begin
  Result := nil;
  if Trim(AText) = '' then
    exit;
  try
    Result := TopazGetJSON(AText);
  except
    Result := nil;
  end;
end;

function JsonTokens(const APath: String): TStringArray;
var
  I: SizeInt;
  Current: String;

  procedure Flush;
  begin
    if Current <> '' then begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := Current;
      Current := '';
    end;
  end;

begin
  Result := nil;
  Current := '';
  I := 1;
  while I <= Length(APath) do begin
    case APath[I] of
      '.': Flush;
      '[': begin
        Flush;
        Inc(I);
        Current := '#';
        while (I <= Length(APath)) and (APath[I] <> ']') do begin
          Current := Current + APath[I];
          Inc(I);
        end;
        Flush;
      end;
    else
      Current := Current + APath[I];
    end;
    Inc(I);
  end;
  Flush;
end;

function JsonStep(AData: TJSONData; const AToken: String): TJSONData;
var
  Index: LongInt;
begin
  Result := nil;
  if AData = nil then
    exit;
  if (AToken <> '') and (AToken[1] = '#') then begin
    if (AData is TJSONArray) and TryStrToInt(Copy(AToken, 2, MaxInt), Index) and
       (Index >= 0) and (Index < AData.Count) then
      Result := AData.Items[Index];
  end else if AData is TJSONObject then
    Result := TJSONObject(AData).Find(AToken);
end;

function JsonFind(ARoot: TJSONData; const APath: String): TJSONData;
var
  Tokens: TStringArray;
  I: SizeInt;
begin
  Result := ARoot;
  Tokens := JsonTokens(APath);
  for I := 0 to High(Tokens) do begin
    Result := JsonStep(Result, Tokens[I]);
    if Result = nil then
      exit;
  end;
end;

function JsonText(AData: TJSONData): String;
begin
  Result := '';
  if AData = nil then
    exit;
  case AData.JSONType of
    jtString: Result := AData.AsString;
    jtBoolean: if AData.AsBoolean then
      Result := 'true'
    else
      Result := 'false';
    jtNull: Result := 'null';
    jtNumber: Result := AData.AsJSON;
  else
    Result := AData.AsJSON;
  end;
end;

function JsonIsValid(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Root: TJSONData;
begin
  Result := True;
  Root := JsonParse(String(SysUtf8(AArguments, 0)));
  AResult := SysBool(AVM, Root <> nil);
  Root.Free;
end;

function JsonRead(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Root: TJSONData;
begin
  Result := True;
  Root := JsonParse(String(SysUtf8(AArguments, 0)));
  try
    AResult := SysStr(AVM, TopazUTF8Decode(JsonText(JsonFind(Root, String(SysUtf8(AArguments, 1))))));
  finally
    Root.Free;
  end;
end;

function JsonKind(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Root, Node: TJSONData;
  Name: String;
begin
  Result := True;
  Name := '';
  Root := JsonParse(String(SysUtf8(AArguments, 0)));
  try
    Node := JsonFind(Root, String(SysUtf8(AArguments, 1)));
    if Node <> nil then
      case Node.JSONType of
        jtObject: Name := 'object';
        jtArray: Name := 'array';
        jtString: Name := 'string';
        jtNumber: Name := 'number';
        jtBoolean: Name := 'boolean';
        jtNull: Name := 'null';
      end;
    AResult := SysStr(AVM, TopazUTF8Decode(Name));
  finally
    Root.Free;
  end;
end;

function JsonCount(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Root, Node: TJSONData;
  Count: Int64;
begin
  Result := True;
  Count := -1;
  Root := JsonParse(String(SysUtf8(AArguments, 0)));
  try
    Node := JsonFind(Root, String(SysUtf8(AArguments, 1)));
    if (Node <> nil) and (Node.JSONType in [jtObject, jtArray]) then
      Count := Node.Count;
    AResult := SysInt(AVM, Count);
  finally
    Root.Free;
  end;
end;

function JsonKeys(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Root, Node: TJSONData;
  Items: array of UnicodeString;
  I: SizeInt;
begin
  Result := True;
  Items := nil;
  Root := JsonParse(String(SysUtf8(AArguments, 0)));
  try
    Node := JsonFind(Root, String(SysUtf8(AArguments, 1)));
    if (Node <> nil) and (Node is TJSONObject) then begin
      SetLength(Items, Node.Count);
      for I := 0 to Node.Count - 1 do
        Items[I] := TopazUTF8Decode(TJSONObject(Node).Names[I]);
    end;
    AResult := SysStringArray(AVM, Items);
  finally
    Root.Free;
  end;
end;

function JsonItem(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Root, Node: TJSONData;
  Index: Int64;
  Text: String;
begin
  Result := True;
  Text := '';
  Root := JsonParse(String(SysUtf8(AArguments, 0)));
  try
    Node := JsonFind(Root, String(SysUtf8(AArguments, 1)));
    Index := TextInt(AArguments, 2);
    if (Node <> nil) and (Node.JSONType in [jtObject, jtArray]) and (Index >= 0) and (Index < Node.Count) then
      Text := JsonText(Node.Items[Index]);
    AResult := SysStr(AVM, TopazUTF8Decode(Text));
  finally
    Root.Free;
  end;
end;

function JsonQuote(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Node: TJSONString;
begin
  Result := True;
  Node := TJSONString.Create(String(SysUtf8(AArguments, 0)));
  try
    AResult := SysStr(AVM, TopazUTF8Decode(Node.AsJSON));
  finally
    Node.Free;
  end;
end;

function JsonWrite(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Root, Value, Node, Child: TJSONData;
  Tokens: TStringArray;
  I: SizeInt;
  Index: LongInt;
  Last: String;
  Failed: Boolean;
begin
  Result := True;
  Root := JsonParse(String(SysUtf8(AArguments, 0)));
  if Root = nil then
    Root := TJSONObject.Create;
  Value := JsonParse(String(SysUtf8(AArguments, 2)));
  if Value = nil then
    Value := TJSONString.Create(String(SysUtf8(AArguments, 2)));
  Tokens := JsonTokens(String(SysUtf8(AArguments, 1)));
  Failed := False;
  try
    if Length(Tokens) = 0 then begin
      Root.Free;
      Root := Value;
      Value := nil;
    end else begin
      Node := Root;
      for I := 0 to High(Tokens) - 1 do begin
        Child := JsonStep(Node, Tokens[I]);
        if Child = nil then begin
          if Node is TJSONObject then begin
            if (Tokens[I + 1] <> '') and (Tokens[I + 1][1] = '#') then
              Child := TJSONArray.Create
            else
              Child := TJSONObject.Create;
            TJSONObject(Node).Add(Tokens[I], Child);
          end else begin
            Failed := True;
            break;
          end;
        end;
        Node := Child;
      end;
      if not Failed then begin
        Last := Tokens[High(Tokens)];
        if (Last <> '') and (Last[1] = '#') and (Node is TJSONArray) then begin
          if TryStrToInt(Copy(Last, 2, MaxInt), Index) and (Index >= 0) then begin
            while TJSONArray(Node).Count <= Index do
              TJSONArray(Node).Add(TJSONNull.Create);
            TJSONArray(Node).Items[Index] := Value;
            Value := nil;
          end;
        end else if Node is TJSONObject then begin
          if TJSONObject(Node).IndexOfName(Last) >= 0 then
            TJSONObject(Node).Delete(Last);
          TJSONObject(Node).Add(Last, Value);
          Value := nil;
        end;
      end;
    end;
    AResult := SysStr(AVM, TopazUTF8Decode(Root.AsJSON));
  finally
    Value.Free;
    Root.Free;
  end;
end;

function JsonRemove(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Root, Node: TJSONData;
  Tokens: TStringArray;
  Last: String;
  Index: LongInt;
begin
  Result := True;
  Root := JsonParse(String(SysUtf8(AArguments, 0)));
  if Root = nil then begin
    AResult := SysStr(AVM, TopazUTF8Decode(String(SysUtf8(AArguments, 0))));
    exit;
  end;
  try
    Tokens := JsonTokens(String(SysUtf8(AArguments, 1)));
    if Length(Tokens) > 0 then begin
      Last := Tokens[High(Tokens)];
      SetLength(Tokens, High(Tokens));
      Node := Root;
      for Index := 0 to High(Tokens) do begin
        Node := JsonStep(Node, Tokens[Index]);
        if Node = nil then
          break;
      end;
      if Node <> nil then
        if (Last <> '') and (Last[1] = '#') and (Node is TJSONArray) then begin
          if TryStrToInt(Copy(Last, 2, MaxInt), Index) and (Index >= 0) and (Index < Node.Count) then
            TJSONArray(Node).Delete(Index);
        end else if (Node is TJSONObject) and (TJSONObject(Node).IndexOfName(Last) >= 0) then
          TJSONObject(Node).Delete(Last);
    end;
    AResult := SysStr(AVM, TopazUTF8Decode(Root.AsJSON));
  finally
    Root.Free;
  end;
end;

function JsonFormat(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Root: TJSONData;
  Indent: Int64;
begin
  Result := True;
  Root := JsonParse(String(SysUtf8(AArguments, 0)));
  try
    Indent := TextInt(AArguments, 1);
    if Root = nil then
      AResult := SysStr(AVM, TopazUTF8Decode(String(SysUtf8(AArguments, 0))))
    else if Indent <= 0 then
      AResult := SysStr(AVM, TopazUTF8Decode(Root.AsJSON))
    else
      AResult := SysStr(AVM, TopazUTF8Decode(Root.FormatJSON(DefaultFormat, Indent)));
  finally
    Root.Free;
  end;
end;

procedure RegisterStdJSON(AVM: TTopazVirtualMachineBase);
var
  VM: TTopazXVirtualMachine;
  S, I, B, SA: TTopazXType;
begin
  VM := TTopazXVirtualMachine(AVM);
  S := VM.BasicTypeByKind(okUnicodeString);
  I := VM.BasicTypeByKind(okInt64);
  B := VM.BasicTypeByKind(okBoolean);
  SA := TTopazXType(VM.GetGlobalType(Hash('ARRAY(UNICODESTRING)')));
  SysAddFunc(AVM, 'CORE.JSON', 'ISVALID', @JsonIsValid, ['JSON'], [S], B);
  SysAddFunc(AVM, 'CORE.JSON', 'READ', @JsonRead, ['JSON', 'PATH'], [S, S], S);
  SysAddFunc(AVM, 'CORE.JSON', 'KIND', @JsonKind, ['JSON', 'PATH'], [S, S], S);
  SysAddFunc(AVM, 'CORE.JSON', 'COUNT', @JsonCount, ['JSON', 'PATH'], [S, S], I);
  SysAddFunc(AVM, 'CORE.JSON', 'KEYS', @JsonKeys, ['JSON', 'PATH'], [S, S], SA);
  SysAddFunc(AVM, 'CORE.JSON', 'ITEM', @JsonItem, ['JSON', 'PATH', 'INDEX'], [S, S, I], S);
  SysAddFunc(AVM, 'CORE.JSON', 'QUOTE', @JsonQuote, ['TEXT'], [S], S);
  SysAddFunc(AVM, 'CORE.JSON', 'WRITE', @JsonWrite, ['JSON', 'PATH', 'VALUE'], [S, S, S], S);
  SysAddFunc(AVM, 'CORE.JSON', 'REMOVE', @JsonRemove, ['JSON', 'PATH'], [S, S], S);
  SysAddFunc(AVM, 'CORE.JSON', 'FORMAT', @JsonFormat, ['JSON', 'INDENT'], [S, I], S);
end;

type

  { TLocCatalog }

  TLocCatalog = class
    Language, Name, PluralExpr: String;
    PluralCount: Integer;
    Keys: TStringList;
    constructor Create;
    destructor Destroy; override;
    procedure Put(const AContext, AId: String; AForms: TStringList);
    function Find(const AContext, AId: String): TStringList;
  end;

var
  LocCatalogs: array of TLocCatalog = nil;
  LocI: SizeInt;

{ TLocCatalog }

constructor TLocCatalog.Create;
begin
  Keys := TStringList.Create;
  Keys.Sorted := True;
  Keys.CaseSensitive := True;
  Keys.Duplicates := dupIgnore;
  PluralExpr := 'n != 1';
  PluralCount := 2;
end;

destructor TLocCatalog.Destroy;
var
  I: SizeInt;
begin
  for I := 0 to Keys.Count - 1 do
    Keys.Objects[I].Free;
  Keys.Free;
  inherited Destroy;
end;

procedure TLocCatalog.Put(const AContext, AId: String; AForms: TStringList);
var
  Index: SizeInt;
begin
  Index := Keys.IndexOf(AContext + #4 + AId);
  if Index >= 0 then begin
    Keys.Objects[Index].Free;
    Keys.Objects[Index] := AForms;
  end else
    Keys.AddObject(AContext + #4 + AId, AForms);
end;

function TLocCatalog.Find(const AContext, AId: String): TStringList;
var
  Index: SizeInt;
begin
  Result := nil;
  Index := Keys.IndexOf(AContext + #4 + AId);
  if Index >= 0 then
    Result := TStringList(Keys.Objects[Index]);
end;

function LocEvalPlural(const AExpr: String; AN: Int64): Int64;
var
  Pos: SizeInt;

  procedure Skip;
  begin
    while (Pos <= Length(AExpr)) and (AExpr[Pos] in [' ', #9]) do
      Inc(Pos);
  end;

  function Peek(const AToken: String): Boolean;
  begin
    Skip;
    Result := Copy(AExpr, Pos, Length(AToken)) = AToken;
  end;

  function Take(const AToken: String): Boolean;
  begin
    Result := Peek(AToken);
    if Result then
      Inc(Pos, Length(AToken));
  end;

  function Ternary(): Int64; forward;

  function Primary: Int64;
  var
    Start: SizeInt;
  begin
    Skip;
    Result := 0;
    if Take('(') then begin
      Result := Ternary();
      Take(')');
    end else if Take('!') then begin
      if Primary = 0 then
        Result := 1
      else
        Result := 0;
    end else if Take('-') then
      Result := -Primary
    else if (Pos <= Length(AExpr)) and (AExpr[Pos] = 'n') then begin
      Inc(Pos);
      Result := AN;
    end else begin
      Start := Pos;
      while (Pos <= Length(AExpr)) and (AExpr[Pos] in ['0'..'9']) do
        Inc(Pos);
      Result := StrToInt64Def(Copy(AExpr, Start, Pos - Start), 0);
    end;
  end;

  function Multiply: Int64;
  var
    Right: Int64;
  begin
    Result := Primary;
    while True do
      if Take('*') then
        Result := Result * Primary
      else if Take('/') then begin
        Right := Primary;
        if Right <> 0 then
          Result := Result div Right;
      end else if Take('%') then begin
        Right := Primary;
        if Right <> 0 then
          Result := Result mod Right;
      end else
        break;
  end;

  function Additive: Int64;
  begin
    Result := Multiply;
    while True do
      if Take('+') then
        Result := Result + Multiply
      else if Peek('-') then begin
        Take('-');
        Result := Result - Multiply;
      end else
        break;
  end;

  function Relational: Int64;
  var
    Right: Int64;
  begin
    Result := Additive;
    while True do
      if Take('<=') then begin
        Right := Additive;
        Result := Ord(Result <= Right);
        end
      else if Take('>=') then begin
        Right := Additive;
        Result := Ord(Result >= Right);
        end
      else if Peek('<') then begin
        Take('<');
        Right := Additive;
        Result := Ord(Result < Right);
        end
      else if Peek('>') then begin
        Take('>');
        Right := Additive;
        Result := Ord(Result > Right);
        end
      else
        break;
  end;

  function Equality: Int64;
  var
    Right: Int64;
  begin
    Result := Relational;
    while True do
      if Take('==') then begin
        Right := Relational;
        Result := Ord(Result = Right);
        end
      else if Take('!=') then begin
        Right := Relational;
        Result := Ord(Result <> Right);
        end
      else
        break;
  end;

  function LogicalAnd: Int64;
  var
    Right: Int64;
  begin
    Result := Equality;
    while Take('&&') do begin
      Right := Equality;
      Result := Ord((Result <> 0) and (Right <> 0));
    end;
  end;

  function LogicalOr: Int64;
  var
    Right: Int64;
  begin
    Result := LogicalAnd;
    while Take('||') do begin
      Right := LogicalAnd;
      Result := Ord((Result <> 0) or (Right <> 0));
    end;
  end;

  function Ternary(): Int64;
  var
    Yes, No: Int64;
  begin
    Result := LogicalOr;
    if Take('?') then begin
      Yes := Ternary();
      Take(':');
      No := Ternary();
      if Result <> 0 then
        Result := Yes
      else
        Result := No;
    end;
  end;

begin
  Pos := 1;
  Result := Ternary();
end;

function LocUnquote(const AText: String): String;
var
  I: SizeInt;
  Inside: Boolean;
begin
  Result := '';
  Inside := False;
  I := 1;
  while I <= Length(AText) do begin
    if (AText[I] = '"') and not Inside then
      Inside := True
    else if (AText[I] = '"') and Inside then
      Inside := False
    else if Inside and (AText[I] = '\') and (I < Length(AText)) then begin
      Inc(I);
      case AText[I] of
        'n': Result := Result + #10;
        't': Result := Result + #9;
        'r': Result := Result + #13;
        '"': Result := Result + '"';
        '\': Result := Result + '\';
      else
        Result := Result + AText[I];
      end;
    end else if Inside then
      Result := Result + AText[I];
    Inc(I);
  end;
end;

procedure LocApplyHeader(ACatalog: TLocCatalog; const AHeader: String);
var
  Lines: TStringList;
  Line, Rest: String;
  P: SizeInt;
begin
  Lines := TStringList.Create;
  try
    Lines.Text := AHeader;
    for Line in Lines do begin
      P := Pos(':', Line);
      if P = 0 then
        continue;
      Rest := Trim(Copy(Line, P + 1, MaxInt));
      case LowerCase(Trim(Copy(Line, 1, P - 1))) of
        'language': ACatalog.Language := Rest;
        'x-name', 'language-name': ACatalog.Name := Rest;
        'plural-forms': begin
          P := Pos('nplurals=', Rest);
          if P > 0 then
            ACatalog.PluralCount := StrToIntDef(Trim(Copy(Rest, P + 9, Pos(';', Copy(Rest, P, MaxInt)) - 10)),
              2);
          P := Pos('plural=', Rest);
          if P > 0 then begin
            ACatalog.PluralExpr := Copy(Rest, P + 7, MaxInt);
            if Pos(';', ACatalog.PluralExpr) > 0 then
              ACatalog.PluralExpr := Copy(ACatalog.PluralExpr, 1, Pos(';', ACatalog.PluralExpr) - 1);
          end;
        end;
      end;
    end;
  finally
    Lines.Free;
  end;
end;

function LocParsePo(const AText: String): TLocCatalog;
var
  Lines: TStringList;
  Line: String;
  Context, Id, IdPlural: String;
  Forms: array of String;
  Target: Integer;
  FormIndex: Integer;
  HaveEntry: Boolean;

  procedure Commit;
  var
    List: TStringList;
    I: SizeInt;
  begin
    if HaveEntry then begin
      if (Id = '') and (Context = '') then begin
        if Length(Forms) > 0 then
          LocApplyHeader(Result, Forms[0]);
      end else begin
        List := TStringList.Create;
        for I := 0 to High(Forms) do
          List.Add(Forms[I]);
        Result.Put(Context, Id, List);
      end;
    end;
    Context := '';
    Id := '';
    IdPlural := '';
    Forms := nil;
    Target := 0;
    HaveEntry := False;
  end;

  procedure Append(const AValue: String);
  begin
    case Target of
      1: Context := Context + AValue;
      2: Id := Id + AValue;
      3: IdPlural := IdPlural + AValue;
      4: begin
        if FormIndex >= Length(Forms) then
          SetLength(Forms, FormIndex + 1);
        Forms[FormIndex] := Forms[FormIndex] + AValue;
      end;
    end;
  end;

begin
  Result := TLocCatalog.Create;
  Lines := TStringList.Create;
  try
    Lines.Text := AText;
    Context := '';
    Id := '';
    IdPlural := '';
    Forms := nil;
    Target := 0;
    FormIndex := 0;
    HaveEntry := False;
    for Line in Lines do begin
      if (Trim(Line) = '') then begin
        Commit;
        continue;
      end;
      if Line[1] = '#' then
        continue;
      if Copy(Line, 1, 7) = 'msgctxt' then begin
        if Target = 4 then
          Commit;
        Target := 1;
        HaveEntry := True;
        Append(LocUnquote(Copy(Line, 8, MaxInt)));
      end else if Copy(Line, 1, 12) = 'msgid_plural' then begin
        Target := 3;
        Append(LocUnquote(Copy(Line, 13, MaxInt)));
      end else if Copy(Line, 1, 5) = 'msgid' then begin
        if Target = 4 then
          Commit;
        Target := 2;
        HaveEntry := True;
        Append(LocUnquote(Copy(Line, 6, MaxInt)));
      end else if Copy(Line, 1, 6) = 'msgstr' then begin
        Target := 4;
        FormIndex := 0;
        if Copy(Line, 7, 1) = '[' then
          FormIndex := StrToIntDef(Copy(Line, 8, Pos(']', Line) - 8), 0);
        if FormIndex >= Length(Forms) then
          SetLength(Forms, FormIndex + 1);
        Append(LocUnquote(Copy(Line, Pos(' ', Line) + 1, MaxInt)));
      end else if Line[1] = '"' then
        Append(LocUnquote(Line));
    end;
    Commit;
  finally
    Lines.Free;
  end;
end;

function LocParseJson(const AText: String): TLocCatalog;
var
  Root, Strings, Entry: TJSONData;
  I, J: SizeInt;
  Name: String;
  Forms: TStringList;
begin
  Result := TLocCatalog.Create;
  Root := JsonParse(AText);
  try
    if (Root = nil) or not (Root is TJSONObject) then
      exit;
    Strings := Root;
    if TJSONObject(Root).Find('strings') is TJSONObject then begin
      Strings := TJSONObject(Root).Find('strings');
      if TJSONObject(Root).Find('language') <> nil then
        Result.Language := TJSONObject(Root).Find('language').AsString;
      if TJSONObject(Root).Find('name') <> nil then
        Result.Name := TJSONObject(Root).Find('name').AsString;
      if TJSONObject(Root).Find('plural') <> nil then
        Result.PluralExpr := TJSONObject(Root).Find('plural').AsString;
    end;
    for I := 0 to Strings.Count - 1 do begin
      Name := TJSONObject(Strings).Names[I];
      Entry := Strings.Items[I];
      Forms := TStringList.Create;
      if Entry is TJSONArray then
        for J := 0 to Entry.Count - 1 do
          Forms.Add(Entry.Items[J].AsString)
      else if Entry.JSONType = jtString then
        Forms.Add(Entry.AsString)
      else begin
        Forms.Free;
        continue;
      end;
      Result.Put('', Name, Forms);
    end;
  finally
    Root.Free;
  end;
end;

function LocAt(const AArgs: TTopazXObjectArray): TLocCatalog;
var
  Handle: Int64;
begin
  Handle := TextInt(AArgs, 0);
  if (Handle >= 0) and (Handle <= High(LocCatalogs)) then
    Result := LocCatalogs[Handle]
  else
    Result := nil;
end;

function LocLoad(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Catalog: TLocCatalog;
  Slot, I: SizeInt;
  Text: String;
begin
  Result := True;
  Text := String(SysUtf8(AArguments, 1));
  if LowerCase(String(SysUtf8(AArguments, 0))) = 'json' then
    Catalog := LocParseJson(Text)
  else
    Catalog := LocParsePo(Text);
  Slot := -1;
  for I := 0 to High(LocCatalogs) do
    if LocCatalogs[I] = nil then begin
      Slot := I;
      break;
    end;
  if Slot < 0 then begin
    Slot := Length(LocCatalogs);
    SetLength(LocCatalogs, Slot + 1);
  end;
  LocCatalogs[Slot] := Catalog;
  AResult := SysInt(AVM, Slot);
end;

function LocTranslate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Catalog: TLocCatalog;
  Forms: TStringList;
  Text: String;
begin
  Result := True;
  Catalog := LocAt(AArguments);
  Text := '';
  if Catalog <> nil then begin
    Forms := Catalog.Find(String(SysUtf8(AArguments, 1)), String(SysUtf8(AArguments, 2)));
    if (Forms <> nil) and (Forms.Count > 0) then
      Text := Forms[0];
  end;
  AResult := SysStr(AVM, TopazUTF8Decode(Text));
end;

function LocPlural(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Catalog: TLocCatalog;
  Forms: TStringList;
  Index: Int64;
  Text: String;
begin
  Result := True;
  Catalog := LocAt(AArguments);
  Text := '';
  if Catalog <> nil then begin
    Forms := Catalog.Find(String(SysUtf8(AArguments, 1)), String(SysUtf8(AArguments, 2)));
    if (Forms <> nil) and (Forms.Count > 0) then begin
      Index := LocEvalPlural(Catalog.PluralExpr, TextInt(AArguments, 3));
      if (Index < 0) or (Index >= Forms.Count) then
        Index := Forms.Count - 1;
      Text := Forms[Index];
    end;
  end;
  AResult := SysStr(AVM, TopazUTF8Decode(Text));
end;

function LocCount(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Catalog: TLocCatalog;
begin
  Result := True;
  Catalog := LocAt(AArguments);
  if Catalog = nil then
    AResult := SysInt(AVM, -1)
  else
    AResult := SysInt(AVM, Catalog.Keys.Count);
end;

function LocLanguage(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Catalog: TLocCatalog;
begin
  Result := True;
  Catalog := LocAt(AArguments);
  if Catalog = nil then
    AResult := SysStr(AVM, '')
  else
    AResult := SysStr(AVM, TopazUTF8Decode(Catalog.Language));
end;

function LocName(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Catalog: TLocCatalog;
begin
  Result := True;
  Catalog := LocAt(AArguments);
  if Catalog = nil then
    AResult := SysStr(AVM, '')
  else
    AResult := SysStr(AVM, TopazUTF8Decode(Catalog.Name));
end;

function LocRelease(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Catalog: TLocCatalog;
  Handle: Int64;
begin
  Result := True;
  Catalog := LocAt(AArguments);
  if Catalog <> nil then begin
    Handle := TextInt(AArguments, 0);
    Catalog.Free;
    LocCatalogs[Handle] := nil;
  end;
  AResult := SysBool(AVM, Catalog <> nil);
end;

procedure LocPlaceholders(const AText: String; AList: TStringList);
var
  I, J: SizeInt;
begin
  I := 1;
  while I <= Length(AText) do begin
    if AText[I] = '%' then begin
      J := I + 1;
      while (J <= Length(AText)) and not (AText[J] in ['s', 'd', 'f', 'x', 'u', 'g', '%']) do
        Inc(J);
      if J <= Length(AText) then begin
        if AText[J] <> '%' then
          AList.Add(Copy(AText, I, J - I + 1));
        I := J;
      end;
    end else if AText[I] = '{' then begin
      J := I + 1;
      while (J <= Length(AText)) and (AText[J] <> '}') do
        Inc(J);
      if J <= Length(AText) then begin
        AList.Add(Copy(AText, I, J - I + 1));
        I := J;
      end;
    end;
    Inc(I);
  end;
  AList.Sort;
end;

function LocPlaceholdersMatch(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  A, B: TStringList;
begin
  Result := True;
  A := TStringList.Create;
  B := TStringList.Create;
  try
    LocPlaceholders(String(SysUtf8(AArguments, 0)), A);
    LocPlaceholders(String(SysUtf8(AArguments, 1)), B);
    AResult := SysBool(AVM, A.Text = B.Text);
  finally
    A.Free;
    B.Free;
  end;
end;

function LocCompare(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysInt(AVM, UnicodeCompareText(TextArg(AArguments, 0), TextArg(AArguments, 1)));
end;

procedure RegisterStdLocalization(AVM: TTopazVirtualMachineBase);
var
  VM: TTopazXVirtualMachine;
  S, I, B: TTopazXType;
begin
  VM := TTopazXVirtualMachine(AVM);
  S := VM.BasicTypeByKind(okUnicodeString);
  I := VM.BasicTypeByKind(okInt64);
  B := VM.BasicTypeByKind(okBoolean);
  SysAddFunc(AVM, 'CORE.LOCALIZATION', 'LOAD', @LocLoad, ['KIND', 'TEXT'], [S, S], I);
  SysAddFunc(AVM, 'CORE.LOCALIZATION', 'TRANSLATE', @LocTranslate, ['HANDLE', 'CONTEXT', 'ID'], [I, S, S], S);
  SysAddFunc(AVM, 'CORE.LOCALIZATION', 'PLURAL', @LocPlural, ['HANDLE', 'CONTEXT', 'ID', 'COUNT'],
    [I, S, S, I], S);
  SysAddFunc(AVM, 'CORE.LOCALIZATION', 'COUNT', @LocCount, ['HANDLE'], [I], I);
  SysAddFunc(AVM, 'CORE.LOCALIZATION', 'LANGUAGE', @LocLanguage, ['HANDLE'], [I], S);
  SysAddFunc(AVM, 'CORE.LOCALIZATION', 'NAME', @LocName, ['HANDLE'], [I], S);
  SysAddFunc(AVM, 'CORE.LOCALIZATION', 'RELEASE', @LocRelease, ['HANDLE'], [I], B);
  SysAddFunc(AVM, 'CORE.LOCALIZATION', 'PLACEHOLDERSMATCH', @LocPlaceholdersMatch, ['A', 'B'], [S, S], B);
  SysAddFunc(AVM, 'CORE.LOCALIZATION', 'COMPARE', @LocCompare, ['A', 'B'], [S, S], I);
end;
