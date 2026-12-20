{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

function LangNativeTypeLabel(AType: TTopazXType): UnicodeString;
begin
  Result := '';
  if AType = nil then
    exit;

  case AType.Kind of
    okUnicodeString: Result := 'String';
    okInt64: Result := 'Integer';
    okBoolean: Result := 'Boolean';
  else
    if AType.SourceName <> '' then
      Result := AType.SourceName
    else
      Result := LangPretty(AType.Name);
  end;
end;

function LangNativeImportedType(AVM: TTopazXVirtualMachine;
  const AText, AName: UnicodeString): TTopazXType;
var
  Tokens: TLToks;
  I: SizeInt;
  ModuleName, Name, AliasName: UnicodeString;
  Module: TTopazXModule;
  Found: TTopazXAnyVariable;
begin
  Result := nil;
  Tokens := LangLex(AText);
  I := 0;
  while I < Length(Tokens) do begin
    if Tokens[I].Low <> 'use' then begin
      Inc(I);
      continue;
    end;

    I := LangUseStart(Tokens, I);
    ModuleName := '';
    while (I < Length(Tokens)) and
      ((Tokens[I].Kind = 'i') or (Tokens[I].Text = '.')) do begin
      ModuleName := ModuleName + Tokens[I].Text;
      Inc(I);
    end;
    Module := AVM.Modules.Find(Hash(TopazUpperCase(ModuleName)));
    if (Module = nil) or (I >= Length(Tokens)) or
      (Tokens[I].Text <> '(') then
      continue;

    Inc(I);
    while (I < Length(Tokens)) and (Tokens[I].Text <> ')') do begin
      if Tokens[I].Text = '*' then begin
        Result := Module.Types.Find(Hash(TopazUpperCase(AName)));
        if Result <> nil then
          exit;
        Inc(I);
        continue;
      end;
      if Tokens[I].Kind <> 'i' then begin
        Inc(I);
        continue;
      end;

      Name := Tokens[I].Text;
      AliasName := Name;
      Inc(I);
      if (I + 1 < Length(Tokens)) and (Tokens[I].Low = 'as') then begin
        AliasName := Tokens[I + 1].Text;
        Inc(I, 2);
      end;
      if SameText(AliasName, AName) then begin
        Result := Module.Types.Find(Hash(TopazUpperCase(Name)));
        if Result <> nil then
          exit;
        if Module.Globals.FindOnly(Hash(TopazUpperCase(Name)), Found) and (Found is TTopazXVariable) then
          exit(TTopazXVariable(Found).Typ);
      end;
    end;
  end;
end;

function LangNativeMember(AType: TTopazXType;
  const AName: UnicodeString; out AKind, ASignature,
  AParams: UnicodeString; out AReturn: TTopazXType): Boolean;
var
  Component: TTopazXTypeComponent;
  Index, I: SizeInt;
  Field: TTopazXTypeComponentField;
  Overload: TTopazXFunctionOverload;
  Proto: TTopazFunctionPrototype;
  MemberName: UnicodeString;
begin
  Result := False;
  AKind := '';
  ASignature := '';
  AParams := '';
  AReturn := nil;
  if AType is TTopazXTypeArray then
    Component := TTopazXTypeArray(AType).CompositionType
  else if AType is TTopazXTypeComponent then
    Component := TTopazXTypeComponent(AType)
  else
    exit;
  Index := Component.Fields.GetFieldIndex(Hash(TopazUpperCase(AName)));
  if Index >= 0 then begin
    Field := Component.Fields.Elements[Index];
    if not Field.IsPublic then
      exit;

    AKind := 'property';
    AReturn := Field.XType;
    if Field.Getter <> nil then
      AReturn := TTopazXType(Field.Getter.Prototype.ReturnXType);
    MemberName := Field.SourceName;
    if MemberName = '' then
      MemberName := LangPretty(Field.Name);
    ASignature := 'property ' + MemberName + ': ' +
      LangNativeTypeLabel(AReturn);
    exit(True);
  end;

  Index := Component.Methods.GetMethodIndex(Hash(TopazUpperCase(AName)));
  if Index < 0 then
    exit;

  for I := 0 to Component.Methods[Index].Overloads.Count - 1 do begin
    Overload := Component.Methods[Index].Overloads[I];
    if not (fpfPublic in Overload.Prototype.Flags) then
      continue;

    Proto := Overload.Prototype;
    AReturn := TTopazXType(Proto.ReturnXType);
    AKind := 'method';
    MemberName := LangPretty(Component.Methods[Index].Name);
    if Overload is TTopazXFunctionInbuiltOverload then
      MemberName := TTopazXFunctionInbuiltOverload(Overload).Name;
    if MemberName = TopazUpperCase(MemberName) then
      MemberName := AName;
    if fpfConstructor in Proto.Flags then begin
      AReturn := AType;
      ASignature := 'constructor ';
    end else
      ASignature := 'method ';
    Break;
  end;
  if AKind = '' then
    exit;

  for I := 0 to High(Proto.Params.Names) do begin
    if I > 0 then
      AParams := AParams + ', ';
    AParams := AParams + LangPretty(Proto.Params.Names[I]) + ': ' +
      LangNativeTypeLabel(TTopazXType(Proto.Params.Properties[I].XType));
  end;
  ASignature := ASignature + MemberName + '(' + AParams + ')';
  if AReturn <> nil then
    ASignature := ASignature + ': ' + LangNativeTypeLabel(AReturn);
  Result := True;
end;

function LangNativeResolveType(AVM: TTopazXVirtualMachine;
  const AText, AExpression: UnicodeString; ASyms: TList;
  ALine: Integer; ADepth: SizeInt = 0): TTopazXType;
var
  Parts: TStringArray;
  Index: SizeInt;
  Module: TTopazXModule;
  Sym: TLSym;
  Kind, Signature, Params: UnicodeString;
  ReturnType: TTopazXType;
begin
  Result := nil;
  if (AExpression = '') or (ADepth > 12) then
    exit;

  if SameText(Copy(AExpression, 1, 9), 'array of ') then begin
    ReturnType := LangNativeResolveType(AVM, AText,
      Trim(Copy(AExpression, 10, MaxInt)), ASyms, ALine, ADepth + 1);
    if ReturnType <> nil then begin
      if not AVM.HasGlobalType(Hash('ARRAY(' + ReturnType.Name + ')')) then
        AVM.AddArrayType('', ReturnType.NameHash);
      Result := TTopazXType(AVM.GetGlobalType(
        Hash('ARRAY(' + ReturnType.Name + ')')));
    end;
    exit;
  end;
  if AVM.HasGlobalType(Hash(TopazUpperCase(AExpression))) then
    exit(TTopazXType(AVM.GetGlobalType(Hash(TopazUpperCase(AExpression)))).WithoutAlias);

  Parts := SplitString(UTF8Encode(AExpression), '.');
  if Length(Parts) = 0 then
    exit;

  Index := 1;
  if (Length(Parts) >= 3) and SameText(Parts[0], 'Core') then begin
    Module := AVM.Modules.Find(Hash('CORE.' + TopazUpperCase(
      TopazUTF8Decode(Parts[1]))));
    if Module <> nil then
      Result := Module.Types.Find(Hash(TopazUpperCase(TopazUTF8Decode(Parts[2]))));
    Index := 3;
  end else begin
    Sym := LangResolve(ASyms, TopazUTF8Decode(Parts[0]), ALine);
    if (Sym <> nil) and not Sym.IsType and
      not SameText(LangResolvable(ASyms, Sym), AExpression) then
      Result := LangNativeResolveType(AVM, AText, LangResolvable(ASyms, Sym),
        ASyms, ALine, ADepth + 1);
    if Result = nil then
      Result := LangNativeImportedType(AVM, AText, TopazUTF8Decode(Parts[0]));
  end;

  while (Result <> nil) and (Index < Length(Parts)) do begin
    if not LangNativeMember(Result, TopazUTF8Decode(Parts[Index]),
      Kind, Signature, Params, ReturnType) then
      exit(nil);
    Result := ReturnType;
    Inc(Index);
  end;
end;

procedure LangAddNativeTypes(AVM: TTopazXVirtualMachine;
  const AModule, APrefix: UnicodeString; AOut: TStringList);
var
  Module: TTopazXModule;
  Iterator: TTopazXTypes.TTopazHashMapIterator;
  Name: UnicodeString;
begin
  Module := AVM.Modules.Find(Hash(TopazUpperCase(AModule)));
  if Module = nil then
    exit;

  Iterator := Module.Types.First;
  while Iterator.IsPresent do begin
    Name := LangNativeTypeLabel(Iterator.Node^.Value);
    if (APrefix = '') or SameText(Copy(Name, 1, Length(APrefix)), APrefix) then
      AOut.Add(UTF8Encode(LangItem('type', Name,
        'type ' + AModule + '.' + Name, '', Name)));
    Iterator.Next;
  end;
end;

procedure LangAddNativeMembers(AVM: TTopazXVirtualMachine;
  const AText, AExpression, APrefix: UnicodeString; ASyms: TList;
  ALine: Integer; AOut, ASeen: TStringList);
var
  Typ: TTopazXType;
  Component: TTopazXTypeComponent;
  I: SizeInt;
  Name, Kind, Signature, Params, Key, InsertText: UnicodeString;
  ReturnType: TTopazXType;

  procedure AddMember(const AName: UnicodeString);
  begin
    if (APrefix <> '') and
      not SameText(Copy(AName, 1, Length(APrefix)), APrefix) then
      exit;
    if not LangNativeMember(Typ, AName, Kind, Signature, Params, ReturnType) then
      exit;

    Key := LowerCase(Kind + AName);
    if ASeen.IndexOf(UTF8Encode(Key)) >= 0 then
      exit;
    ASeen.Add(UTF8Encode(Key));
    InsertText := AName;
    if Kind = 'method' then
      InsertText := InsertText + '(';
    AOut.Add(UTF8Encode(LangItem(Kind, AName, Signature, '', InsertText)));
  end;

begin
  Typ := LangNativeResolveType(AVM, AText, AExpression, ASyms, ALine);
  if Typ is TTopazXTypeArray then
    Component := TTopazXTypeArray(Typ).CompositionType
  else if Typ is TTopazXTypeComponent then
    Component := TTopazXTypeComponent(Typ)
  else
    exit;
  for I := 0 to High(Component.Fields.Elements) do begin
    Name := Component.Fields.Elements[I].SourceName;
    if Name = '' then
      Name := LangPretty(Component.Fields.Elements[I].Name);
    AddMember(Name);
  end;
  for I := 0 to Component.Methods.Count - 1 do begin
    Name := LangPretty(Component.Methods[I].Name);
    if (Component.Methods[I].Overloads.Count > 0) and
      (Component.Methods[I].Overloads[0] is TTopazXFunctionInbuiltOverload) then
      Name := TTopazXFunctionInbuiltOverload(
        Component.Methods[I].Overloads[0]).Name;
    AddMember(Name);
  end;
end;

function LangNativeChain(const AChain: TStringArray;
  ACount: SizeInt): UnicodeString;
var
  I: SizeInt;
begin
  Result := '';
  for I := 0 to ACount - 1 do begin
    if I > 0 then
      Result := Result + '.';
    Result := Result + TopazUTF8Decode(AChain[I]);
  end;
end;
