function ReflectionTypeName(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXTypeString(TTopazXVirtualMachine(AVM).BasicTypeByKind(
    okUnicodeString)).CreateObjectUnicode(AArguments[0].TargetType.Name);
end;

function ReflectionSameType(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXTypeBoolean(TTopazXVirtualMachine(AVM).BasicTypeByKind(
    okBoolean)).CreateObject(AArguments[0].TargetType = AArguments[1].TargetType);
end;

function ReflectionHintTarget(const AArguments: TTopazXObjectArray;
  out AKind: TTopazHintDirectiveKind): TTopazXFunctionOverload;
var
  Overloads: TTopazXFunctionOverloads;
  Kind: TTopazHintDirectiveKind;
  Name: UnicodeString;
  Found: Boolean;
begin
  if (Length(AArguments) <> 2) or not Assigned(AArguments[0]) or
    (AArguments[0].TargetType.Kind <> okFunctionOverloads) or
    not Assigned(AArguments[0].Data) then
      raise EArgumentException.Create('A function or method is required.');

  Overloads := TTopazXFunctionOverloads(AArguments[0].Data);
  if Overloads.Count <> 1 then
    raise EArgumentException.Create('A single, unambiguous overload is required.');

  Name := TopazUpperCase(UnicodeString(AArguments[1].Data));
  Found := False;
  AKind := Low(TTopazHintDirectiveKind);
  for Kind := Low(TTopazHintDirectiveKind) to High(TTopazHintDirectiveKind) do
    if TopazUpperCase(TopazHintDirectiveToString[Kind]) = Name then begin
      AKind := Kind;
      Found := True;
      break;
    end;

  if not Found then
    raise EArgumentException.Create('Unknown hint directive: ' + Name);

  Result := Overloads[0];
end;

function ReflectionHasHint(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Kind: TTopazHintDirectiveKind;
  Target: TTopazXFunctionOverload;
begin
  Target := ReflectionHintTarget(AArguments, Kind);
  AResult := TTopazXTypeBoolean(TTopazXVirtualMachine(AVM).BasicTypeByKind(
    okBoolean)).CreateObject(Kind in Target.HintDirectivesKinds);
  Result := True;
end;

function ReflectionHintMessage(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Kind: TTopazHintDirectiveKind;
  Target: TTopazXFunctionOverload;
begin
  Target := ReflectionHintTarget(AArguments, Kind);

  if not (Kind in Target.HintDirectivesKinds) then
    raise EArgumentException.Create('The function does not have the requested hint.');

  AResult := TTopazXTypeString(TTopazXVirtualMachine(AVM).BasicTypeByKind(
    okUnicodeString)).CreateObjectUnicode(Target.HintDirectives[Kind]);
  Result := True;
end;

function ReflectionAttributeTarget(AObject: TTopazXObject): TTopazXDetailedAtom;
var
  Overloads: TTopazXFunctionOverloads;
begin
  if not Assigned(AObject) then
    raise EArgumentException.Create('A reflection target is required.');

  case AObject.TargetType.Kind of
    okFunctionOverloads: begin
      if not Assigned(AObject.Data) then
        raise EArgumentException.Create('A function or method is required.');
      Overloads := TTopazXFunctionOverloads(AObject.Data);
      if Overloads.Count <> 1 then
        raise EArgumentException.Create('A single, unambiguous overload is required.');
      Result := Overloads[0];
    end;
    okType: Result := TTopazXType(AObject.Data);
    else Result := AObject.TargetType;
  end;

  if not Assigned(Result) then
    raise EArgumentException.Create('Invalid reflection target.');
end;

function ReflectionGetFunctionCode(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Overload: TTopazXFunctionOverload;
  Code: UnicodeString;
begin
  if (Length(AArguments) <> 1) or
    (AArguments[0].TargetType.Kind <> okFunctionOverloads) then
    raise EArgumentException.Create('A function or method is required.');

  Overload := TTopazXFunctionOverload(ReflectionAttributeTarget(AArguments[0]));
  if fpfKernel in Overload.Prototype.Flags then begin
    Code := Overload.InternalCode;
    if Code = '' then
      raise EInvalidOperation.Create('GPU kernel source is unavailable.');
  end else if fpfNative in Overload.Prototype.Flags then begin
    Code := Overload.InternalCode;
    if Code = '' then
      raise EInvalidOperation.Create('Native code listing is unavailable.');
  end else if Overload is TTopazXFunctionDefaultOverload then
    Code := ByteCodeToString(
      TTopazXFunctionDefaultOverload(Overload).RuntimeCode)
  else
    raise EArgumentException.Create(
      'Internal code is unavailable for this function.');

  AResult := TTopazXTypeString(TTopazXVirtualMachine(AVM).BasicTypeByKind(
    okUnicodeString)).CreateObjectUnicode(Code);
  Result := True;
end;

function ReflectionAttributeCount(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Target: TTopazXDetailedAtom;
  Name: UnicodeString;
  I, Count: SizeInt;
begin
  Target := ReflectionAttributeTarget(AArguments[0]);
  Name := TopazUpperCase(UnicodeString(AArguments[1].Data));
  Count := 0;
  for I := Low(Target.Attributes) to High(Target.Attributes) do
    if Target.Attributes[I].Typ.Name = Name then Inc(Count);
  AResult := TTopazXTypeInteger(TTopazXVirtualMachine(AVM).BasicTypeByKind(
    okLongInt)).CreateObjectNormal(Count);
  Result := True;
end;

function ReflectionAttributeValue(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Target: TTopazXDetailedAtom;
  AttributeObject: TTopazXObject;
  Instance: TTopazXObject;
  VM: TTopazXVirtualMachine;
  AttributeType: TTopazXTypeAttribute;
  Name, FieldName: UnicodeString;
  Index, I, J: SizeInt;
begin
  Target := ReflectionAttributeTarget(AArguments[0]);
  Name := TopazUpperCase(UnicodeString(AArguments[1].Data));
  Index := TTopazXTypeInteger(AArguments[2].TargetType).AsLongInteger(AArguments[2]);
  FieldName := TopazUpperCase(UnicodeString(AArguments[3].Data));

  if Index < 0 then
    raise EArgumentException.Create('Attribute index must not be negative.');

  for I := Low(Target.Attributes) to High(Target.Attributes) do begin
    AttributeObject := Target.Attributes[I];

    if AttributeObject.Typ.Name <> Name then
    continue;
    if Index > 0 then begin
      Dec(Index);
      continue;
    end;

    AttributeType := TTopazXTypeAttribute(AttributeObject.Typ);
    for J := Low(AttributeType.Fields) to High(AttributeType.Fields) do
      if AttributeType.Fields[J].Name = FieldName then begin
        VM := TTopazXVirtualMachine(AVM);
        Instance := TTopazXObject.New(VM, AttributeType);
        VM.GC.AddRoot(Instance);

        try
          if VM.InitializeAttribute(Instance, AttributeObject) then
            AResult := TTopazXTypeAttributeData(Instance.TypData).GetField(J);
        finally
          VM.GC.RemoveRoot(Instance);
        end;

        exit(True);
      end;

    raise EArgumentException.Create('Unknown attribute field: ' + FieldName);
  end;

  raise EArgumentException.Create('Attribute occurrence not found: ' + Name);
end;

function ReflectionCopyAttributes(VM: TTopazXVirtualMachine;
  Target: TTopazXDetailedAtom): TTopazXObject;
var
  ArrayType: TTopazXTypeArray;
  AttributeType: TTopazXTypeAttribute;
  AttributeObject: TTopazXObject;
  I: SizeInt;
begin
  ArrayType := TTopazXTypeArray(VM.GetType(Hash('CORE.REFLECTION'),
    Hash('REFLECTIONATTRIBUTES')));
  Result := TTopazXObject.New(VM, ArrayType);
  VM.GC.AddRoot(Result);

  try
    if Assigned(Target) then
    for I := Low(Target.Attributes) to High(Target.Attributes) do begin
      AttributeType := TTopazXTypeAttribute(Target.Attributes[I].Typ);
      AttributeObject := TTopazXObject.New(VM, AttributeType);
      TTopazXTypeArrayData(Result.TypData).Add(AttributeObject);
      if not VM.InitializeAttribute(AttributeObject, Target.Attributes[I]) then
        exit(nil);
    end;

    TTopazXTypeArrayData(Result.TypData).Frozen := True;
  finally
    VM.GC.RemoveRoot(Result);
  end;
end;

function ReflectionGetAttributes(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  AResult := ReflectionCopyAttributes(TTopazXVirtualMachine(AVM),
    ReflectionAttributeTarget(AArguments[0]));
  Result := True;
end;

function ReflectionGetPropertyAttributes(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Typ: TTopazXType;
  Component: TTopazXTypeComponent;
  Name: UnicodeString;
  I: SizeInt;
begin
  if not Assigned(AArguments[0]) then
    raise EArgumentException.Create('A component or component type is required.');
  Typ := AArguments[0].TargetType;
  if Typ.Kind = okType then
    Typ := TTopazXType(AArguments[0].Data);
  if not Assigned(Typ) or not (Typ.WithoutAlias is TTopazXTypeComponent) then
    raise EArgumentException.Create('A component or component type is required.');
  Component := TTopazXTypeComponent(Typ.WithoutAlias);
  Name := TopazUpperCase(UnicodeString(AArguments[1].Data));
  I := Component.Fields.GetFieldIndex(Hash(Name));
  if (I < 0) or (Component.Fields.Elements[I].XType.Kind <> okProperty) or
    not Component.Fields.Elements[I].IsPublic then
    raise EArgumentException.Create('Public property not found: ' + Name);
  AResult := ReflectionCopyAttributes(TTopazXVirtualMachine(AVM),
    Component.Fields.Elements[I].Metadata);
  Result := True;
end;

function ReflectionComponentOf(AObject: TTopazXObject): TTopazXTypeComponent;
var
  Typ: TTopazXType;
begin
  if not Assigned(AObject) then
    raise EArgumentException.Create('A component or component type is required.');
  Typ := AObject.TargetType;
  if Typ.Kind = okType then
    Typ := TTopazXType(AObject.Data);
  if not Assigned(Typ) or not (Typ.WithoutAlias is TTopazXTypeComponent) then
    raise EArgumentException.Create('A component or component type is required.');
  Result := TTopazXTypeComponent(Typ.WithoutAlias);
end;

function ReflectionPropertyIndex(AComponent: TTopazXTypeComponent;
  const AName: UnicodeString): SizeInt;
begin
  Result := AComponent.Fields.GetFieldIndex(Hash(TopazUpperCase(AName)));
  if (Result < 0) or (AComponent.Fields.Elements[Result].XType.Kind <> okProperty) or
    not AComponent.Fields.Elements[Result].IsPublic then
    raise EArgumentException.Create('Public property not found: ' + AName);
end;

function ReflectionGetPropertyNames(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
  Component: TTopazXTypeComponent;
  I: SizeInt;
begin
  VM := TTopazXVirtualMachine(AVM);
  Component := ReflectionComponentOf(AArguments[0]);
  AResult := TTopazXObject.New(VM, TTopazXType(VM.GetType(Hash('CORE.REFLECTION'), Hash('REFLECTIONNAMES'))));
  VM.GC.AddRoot(AResult);
  try
    for I := 0 to High(Component.Fields.Elements) do
      if (Component.Fields.Elements[I].XType.Kind = okProperty) and
        Component.Fields.Elements[I].IsPublic then
        TTopazXTypeArrayData(AResult.TypData).Add(
          TTopazXObject(VM.CreateObjectUnicode(UnicodeString(Component.Fields.Elements[I].SourceName))));
  finally
    VM.GC.RemoveRoot(AResult);
  end;
  Result := True;
end;

function ReflectionGetEventNames(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
  Component: TTopazXTypeComponent;
  I: SizeInt;
begin
  VM := TTopazXVirtualMachine(AVM);
  Component := ReflectionComponentOf(AArguments[0]);
  AResult := TTopazXObject.New(VM, TTopazXType(VM.GetType(Hash('CORE.REFLECTION'), Hash('REFLECTIONNAMES'))));
  VM.GC.AddRoot(AResult);
  try
    for I := 0 to High(Component.Fields.Elements) do
      if Assigned(Component.Fields.Elements[I].XType) and
        (Component.Fields.Elements[I].XType.WithoutAlias.Kind = okEvent) and
        Component.Fields.Elements[I].IsPublic then
        TTopazXTypeArrayData(AResult.TypData).Add(
          TTopazXObject(VM.CreateObjectUnicode(UnicodeString(Component.Fields.Elements[I].SourceName))));
  finally
    VM.GC.RemoveRoot(AResult);
  end;
  Result := True;
end;

function ReflectionEnumNames(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
  Typ: TTopazXType;
  I: SizeInt;
begin
  VM := TTopazXVirtualMachine(AVM);
  Typ := AArguments[0].TargetType.WithoutAlias;
  if not (Typ is TTopazXTypeEnum) then
    Typ := AArguments[0].Typ.WithoutAlias;
  AResult := TTopazXObject.New(VM, TTopazXType(VM.GetType(Hash('CORE.REFLECTION'), Hash('REFLECTIONNAMES'))));
  VM.GC.AddRoot(AResult);
  try
    if Typ is TTopazXTypeEnum then
      for I := 0 to TTopazXTypeEnum(Typ).NameCount - 1 do
        TTopazXTypeArrayData(AResult.TypData).Add(
          TTopazXObject(VM.CreateObjectUnicode(TTopazXTypeEnum(Typ).NameAt(I))));
  finally
    VM.GC.RemoveRoot(AResult);
  end;
  Result := True;
end;

function ReflectionEnumParse(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
  Typ: TTopazXType;
  V: Int64;
begin
  VM := TTopazXVirtualMachine(AVM);
  Typ := AArguments[0].TargetType.WithoutAlias;
  if not (Typ is TTopazXTypeEnum) then
    Typ := AArguments[0].Typ.WithoutAlias;
  Result := True;
  if (Typ is TTopazXTypeEnum) and TTopazXTypeEnum(Typ).ValueOfName(UnicodeString(AArguments[1].Data), V) then
    AResult := TTopazXTypeEnum(Typ).CreateObject(V)
  else
    AResult := AArguments[0];
end;

function ReflectionTypeDisplayName(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Typ: TTopazXType;
  Name: UnicodeString;
begin
  Typ := AArguments[0].TargetType.WithoutAlias;
  if (Typ.SourceName = '') and (AArguments[0].Typ.WithoutAlias.SourceName <> '') then
    Typ := AArguments[0].Typ.WithoutAlias;
  Name := Typ.SourceName;
  if Name = '' then begin
    Name := LowerCase(UnicodeString(Typ.Name));
    if Name <> '' then
      Name[1] := UpCase(Name[1]);
  end;
  AResult := TTopazXObject(TTopazXVirtualMachine(AVM).CreateObjectUnicode(Name));
  Result := True;
end;

function ReflectionIsEnum(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  AResult := TTopazXObject(TTopazXVirtualMachine(AVM).CreateObjectBoolean(
    (AArguments[0].TargetType.WithoutAlias is TTopazXTypeEnum) or
    (AArguments[0].Typ.WithoutAlias is TTopazXTypeEnum)));
  Result := True;
end;

function ReflectionHasHandler(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Component: TTopazXTypeComponent;
  I: SizeInt;
  Value: TTopazXObject;
begin
  Component := ReflectionComponentOf(AArguments[0]);
  I := Component.Fields.GetFieldIndex(Hash(TopazUpperCase(UnicodeString(AArguments[1].Data))));
  Value := nil;
  if (I >= 0) and (AArguments[0].TargetType.Kind <> okType) and Assigned(AArguments[0].Data) then
    Value := PTopazXObject(AArguments[0].Data)[I];
  AResult := TTopazXObject(TTopazXVirtualMachine(AVM).CreateObjectBoolean(
    Assigned(Value) and Assigned(Value.Data) and (Value.TargetType.Kind = okEvent) and
      (TTopazXTypeEventList(Value.Data).Count > 0)));
  Result := True;
end;

function ReflectionGetPropertyType(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Component: TTopazXTypeComponent;
  I: SizeInt;
  Name: UnicodeString;
begin
  Component := ReflectionComponentOf(AArguments[0]);
  I := ReflectionPropertyIndex(Component, UnicodeString(AArguments[1].Data));
  Name := '';
  if Assigned(Component.Fields.Elements[I].Getter) and
    Assigned(Component.Fields.Elements[I].Getter.Prototype.ReturnXType) then
    Name := UnicodeString(TTopazXType(Component.Fields.Elements[I].Getter.Prototype.ReturnXType).Name);
  AResult := TTopazXObject(TTopazXVirtualMachine(AVM).CreateObjectUnicode(Name));
  Result := True;
end;

function ReflectionGetPropertyValue(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Component: TTopazXTypeComponent;
  I: SizeInt;
begin
  Component := ReflectionComponentOf(AArguments[0]);
  I := ReflectionPropertyIndex(Component, UnicodeString(AArguments[1].Data));
  if not Assigned(Component.Fields.Elements[I].Getter) then
    raise EArgumentException.Create('Property is write-only.');
  AResult := TTopazXVirtualMachine(AVM).CallAccessor(
    Component.Fields.Elements[I].Getter, [AArguments[0]]);
  Result := True;
end;

function ReflectionSetPropertyValue(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Component: TTopazXTypeComponent;
  I: SizeInt;
begin
  Component := ReflectionComponentOf(AArguments[0]);
  I := ReflectionPropertyIndex(Component, UnicodeString(AArguments[1].Data));
  if not Assigned(Component.Fields.Elements[I].Setter) then
    raise EArgumentException.Create('Property is read-only.');
  TTopazXVirtualMachine(AVM).CallAccessor(
    Component.Fields.Elements[I].Setter, [AArguments[0], AArguments[2]]);
  Result := True;
end;

procedure RegisterStdReflection(AVM: TTopazVirtualMachineBase);
var
  VM: TTopazXVirtualMachine;
  Module: TTopazXModule;
  Func: TTopazXFunction;
  Overload: TTopazXFunctionInbuiltOverload;
  Proto: TTopazFunctionPrototype;

  procedure AddFunction(const AName: UnicodeString;
    ACode: TTopazXFunctionOverloadCodePtr);
  begin
    Func := TTopazXFunction.Create(AName);
    Overload := TTopazXFunctionInbuiltOverload.Create(ACode, AName);
    Overload.Prototype := Proto;
    Func.Overloads.Add(Overload);
    Module.AddVariable(Func);
  end;
begin
  VM := TTopazXVirtualMachine(AVM);
  Module := VM.Modules[Hash('CORE.REFLECTION')];
  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt];
  Proto.ReturnXType := VM.BasicTypeByKind(okUnicodeString);
  Proto.AddParam('VALUE', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.UpdateHash;
  AddFunction('TYPENAME', @ReflectionTypeName);

  Proto.ReturnXType := VM.BasicTypeByKind(okBoolean);
  Proto.AddParam('OTHER', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.UpdateHash;
  AddFunction('SAMETYPE', @ReflectionSameType);

  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt];
  Proto.AddParam('FUNCTION', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.ReturnXType := VM.BasicTypeByKind(okUnicodeString);
  Proto.UpdateHash;
  AddFunction('GETFUNCTIONCODE', @ReflectionGetFunctionCode);

  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt];
  Proto.AddParam('FUNCTION', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.AddParam('NAME', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okUnicodeString), prfConst));
  Proto.ReturnXType := VM.BasicTypeByKind(okBoolean);
  Proto.UpdateHash;
  AddFunction('HASHINT', @ReflectionHasHint);
  Proto.ReturnXType := VM.BasicTypeByKind(okUnicodeString);
  Proto.UpdateHash;
  AddFunction('HINTMESSAGE', @ReflectionHintMessage);

  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt];
  Proto.AddParam('TARGET', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.AddParam('NAME', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okUnicodeString), prfConst));
  Proto.ReturnXType := VM.BasicTypeByKind(okLongInt);
  Proto.UpdateHash;
  AddFunction('ATTRIBUTECOUNT', @ReflectionAttributeCount);
  Proto.AddParam('INDEX', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okLongInt), prfConst));
  Proto.AddParam('FIELD', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okUnicodeString), prfConst));
  Proto.ReturnXType := VM.BasicTypeByKind(okAuto);
  Proto.UpdateHash;
  AddFunction('ATTRIBUTEVALUE', @ReflectionAttributeValue);

  if not VM.AddArrayType('REFLECTIONATTRIBUTES', TopazInbuiltBasicHashes[okAuto],
    Hash('CORE.REFLECTION')) then
    raise EInvalidOpException.Create('Could not register reflection attribute array type.');
  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt];
  Proto.AddParam('TARGET', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.ReturnXType := VM.GetType(Hash('CORE.REFLECTION'), Hash('REFLECTIONATTRIBUTES'));
  Proto.UpdateHash;
  AddFunction('GETATTRIBUTES', @ReflectionGetAttributes);
  Proto.AddParam('NAME', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okUnicodeString), prfConst));
  Proto.UpdateHash;
  AddFunction('GETPROPERTYATTRIBUTES', @ReflectionGetPropertyAttributes);

  if not VM.AddArrayType('REFLECTIONNAMES', TopazInbuiltBasicHashes[okUnicodeString],
    Hash('CORE.REFLECTION')) then
    raise EInvalidOpException.Create('Could not register reflection name array type.');
  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt];
  Proto.AddParam('TARGET', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.ReturnXType := VM.GetType(Hash('CORE.REFLECTION'), Hash('REFLECTIONNAMES'));
  Proto.UpdateHash;
  AddFunction('GETPROPERTYNAMES', @ReflectionGetPropertyNames);
  AddFunction('GETEVENTNAMES', @ReflectionGetEventNames);
  Proto.AddParam('NAME', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okUnicodeString), prfConst));
  Proto.ReturnXType := VM.BasicTypeByKind(okUnicodeString);
  Proto.UpdateHash;
  AddFunction('GETPROPERTYTYPE', @ReflectionGetPropertyType);
  Proto.ReturnXType := VM.BasicTypeByKind(okBoolean);
  Proto.UpdateHash;
  AddFunction('HASHANDLER', @ReflectionHasHandler);
  Proto.ReturnXType := VM.BasicTypeByKind(okUnicodeString);
  Proto.UpdateHash;
  Proto.ReturnXType := VM.BasicTypeByKind(okAuto);
  Proto.UpdateHash;
  AddFunction('GETPROPERTYVALUE', @ReflectionGetPropertyValue);
  Proto.AddParam('VALUE', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.ReturnXType := nil;
  Proto.UpdateHash;
  AddFunction('SETPROPERTYVALUE', @ReflectionSetPropertyValue);

  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt];
  Proto.AddParam('VALUE', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.ReturnXType := VM.GetType(Hash('CORE.REFLECTION'), Hash('REFLECTIONNAMES'));
  Proto.UpdateHash;
  AddFunction('ENUMNAMES', @ReflectionEnumNames);

  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt];
  Proto.AddParam('VALUE', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.AddParam('TEXT', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okUnicodeString), prfConst));
  Proto.ReturnXType := VM.BasicTypeByKind(okAuto);
  Proto.UpdateHash;
  AddFunction('ENUMPARSE', @ReflectionEnumParse);

  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt];
  Proto.AddParam('VALUE', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.ReturnXType := VM.BasicTypeByKind(okBoolean);
  Proto.UpdateHash;
  AddFunction('ISENUM', @ReflectionIsEnum);

  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt];
  Proto.AddParam('VALUE', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.ReturnXType := VM.BasicTypeByKind(okUnicodeString);
  Proto.UpdateHash;
  AddFunction('TYPEDISPLAYNAME', @ReflectionTypeDisplayName);
end;
