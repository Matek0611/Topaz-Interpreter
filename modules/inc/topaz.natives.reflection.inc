{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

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
      raise EArgumentException.Create(TopazMessage(tmAFunctionOrMethodIsRequired));

  Overloads := TTopazXFunctionOverloads(AArguments[0].Data);
  if Overloads.Count <> 1 then
    raise EArgumentException.Create(TopazMessage(tmASingleUnambiguousOverloadIsRequired));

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
    raise EArgumentException.Create(TopazMessage(tmUnknownHintDirective, [Name]));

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
    raise EArgumentException.Create(TopazMessage(tmTheFunctionDoesNotHaveTheRequested));

  AResult := TTopazXTypeString(TTopazXVirtualMachine(AVM).BasicTypeByKind(
    okUnicodeString)).CreateObjectUnicode(Target.HintDirectives[Kind]);
  Result := True;
end;

function ReflectionAttributeTarget(AObject: TTopazXObject): TTopazXDetailedAtom;
var
  Overloads: TTopazXFunctionOverloads;
begin
  if not Assigned(AObject) then
    raise EArgumentException.Create(TopazMessage(tmAReflectionTargetIsRequired));

  case AObject.TargetType.Kind of
    okFunctionOverloads: begin
      if not Assigned(AObject.Data) then
        raise EArgumentException.Create(TopazMessage(tmAFunctionOrMethodIsRequired));
      Overloads := TTopazXFunctionOverloads(AObject.Data);
      if Overloads.Count <> 1 then
        raise EArgumentException.Create(
            TopazMessage(tmASingleUnambiguousOverloadIsRequired));
      Result := Overloads[0];
    end;
    okType: Result := TTopazXType(AObject.Data);
    else
      Result := AObject.TargetType;
  end;

  if not Assigned(Result) then
    raise EArgumentException.Create(TopazMessage(tmInvalidReflectionTarget));
end;

function ReflectionGetFunctionCode(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Overload: TTopazXFunctionOverload;
  Code: UnicodeString;
begin
  if (Length(AArguments) <> 1) or
    (AArguments[0].TargetType.Kind <> okFunctionOverloads) then
    raise EArgumentException.Create(TopazMessage(tmAFunctionOrMethodIsRequired));

  Overload := TTopazXFunctionOverload(ReflectionAttributeTarget(AArguments[0]));
  if fpfKernel in Overload.Prototype.Flags then begin
    Code := Overload.InternalCode;
    if Code = '' then
      raise EInvalidOperation.Create(TopazMessage(tmGPUKernelSourceIsUnavailable));
  end else if fpfNative in Overload.Prototype.Flags then begin
    Code := Overload.InternalCode;
    if Code = '' then
      raise EInvalidOperation.Create(TopazMessage(tmNativeCodeListingIsUnavailable));
  end else if Pos(UnicodeString('; Topaz assembly: '), Overload.InternalCode) = 1 then
    Code := Overload.InternalCode
  else if Overload is TTopazXFunctionDefaultOverload then
    Code := ByteCodeToString(
      TTopazXFunctionDefaultOverload(Overload).RuntimeCode)
  else
    raise EArgumentException.Create(
      TopazMessage(tmInternalCodeIsUnavailableForThisFunction));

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
    if Target.Attributes[I].Typ.Name = Name then
      Inc(Count);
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
    raise EArgumentException.Create(TopazMessage(tmAttributeIndexMustNotBeNegative));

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

    raise EArgumentException.Create(TopazMessage(tmUnknownAttributeField, [FieldName]));
  end;

  raise EArgumentException.Create(TopazMessage(tmAttributeOccurrenceNotFound, [Name]));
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
    raise EArgumentException.Create(TopazMessage(tmAComponentOrComponentTypeIsRequired));
  Typ := AArguments[0].TargetType;
  if Typ.Kind = okType then
    Typ := TTopazXType(AArguments[0].Data);
  if not Assigned(Typ) or not (Typ.WithoutAlias is TTopazXTypeComponent) then
    raise EArgumentException.Create(TopazMessage(tmAComponentOrComponentTypeIsRequired));
  Component := TTopazXTypeComponent(Typ.WithoutAlias);
  Name := TopazUpperCase(UnicodeString(AArguments[1].Data));
  I := Component.Fields.GetFieldIndex(Hash(Name));
  if (I < 0) or (Component.Fields.Elements[I].XType.Kind <> okProperty) or
    not Component.Fields.Elements[I].IsPublic then
    raise EArgumentException.Create(TopazMessage(tmPublicPropertyNotFound, [Name]));
  AResult := ReflectionCopyAttributes(TTopazXVirtualMachine(AVM),
    Component.Fields.Elements[I].Metadata);
  Result := True;
end;

function ReflectionComponentOf(AObject: TTopazXObject): TTopazXTypeComponent;
var
  Typ: TTopazXType;
begin
  if not Assigned(AObject) then
    raise EArgumentException.Create(TopazMessage(tmAComponentOrComponentTypeIsRequired));
  Typ := AObject.TargetType;
  if Typ.Kind = okType then
    Typ := TTopazXType(AObject.Data);
  if not Assigned(Typ) or not (Typ.WithoutAlias is TTopazXTypeComponent) then
    raise EArgumentException.Create(TopazMessage(tmAComponentOrComponentTypeIsRequired));
  Result := TTopazXTypeComponent(Typ.WithoutAlias);
end;

function ReflectionPropertyIndex(AComponent: TTopazXTypeComponent;
  const AName: UnicodeString): SizeInt;
begin
  Result := AComponent.Fields.GetFieldIndex(Hash(TopazUpperCase(AName)));
  if (Result < 0) or (AComponent.Fields.Elements[Result].XType.Kind <> okProperty) or
    not AComponent.Fields.Elements[Result].IsPublic then
    raise EArgumentException.Create(TopazMessage(tmPublicPropertyNotFound, [AName]));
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
          TTopazXObject(NewText(VM, UnicodeString(Component.Fields.Elements[I].SourceName))));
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
          TTopazXObject(NewText(VM, UnicodeString(Component.Fields.Elements[I].SourceName))));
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
          TTopazXObject(NewText(VM, TTopazXTypeEnum(Typ).NameAt(I))));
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
  AResult := NewText(TTopazXVirtualMachine(AVM), Name);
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
  AResult := NewText(TTopazXVirtualMachine(AVM), Name);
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
    raise EArgumentException.Create(TopazMessage(tmPropertyIsWriteOnly));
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
    raise EArgumentException.Create(TopazMessage(tmPropertyIsReadOnly));
  TTopazXVirtualMachine(AVM).CallAccessor(
    Component.Fields.Elements[I].Setter, [AArguments[0], AArguments[2]]);
  Result := True;
end;

function ReflectionGetFieldValue(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Component: TTopazXTypeComponent;
  I: SizeInt;
  Name: UnicodeString;
begin
  Component := ReflectionComponentOf(AArguments[0]);
  if (AArguments[0].TargetType.Kind = okType) or not Assigned(AArguments[0].Data) then
    raise EArgumentException.Create(TopazMessage(tmAComponentInstanceIsRequired));
  Name := UnicodeString(AArguments[1].Data);
  I := Component.Fields.GetFieldIndex(Hash(TopazUpperCase(Name)));
  if (I < 0) or not Component.Fields.Elements[I].IsPublic or
    (Component.Fields.Elements[I].XType.Kind = okProperty) then
    raise EArgumentException.Create(TopazMessage(tmPublicFieldNotFound, [Name]));
  AResult := PTopazXObject(AArguments[0].Data)[I];
  Result := True;
end;

function ReflectionSetEventHandler(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Component: TTopazXTypeComponent;
  I: SizeInt;
  Name: UnicodeString;
  Event, Handler: TTopazXObject;
  List: TTopazXTypeEventList;
begin
  Component := ReflectionComponentOf(AArguments[0]);
  if (AArguments[0].TargetType.Kind = okType) or not Assigned(AArguments[0].Data) then
    raise EArgumentException.Create(TopazMessage(tmAComponentInstanceIsRequired));
  Name := UnicodeString(AArguments[1].Data);
  I := Component.Fields.GetFieldIndex(Hash(TopazUpperCase(Name)));
  if (I < 0) or not Component.Fields.Elements[I].IsPublic or
    (Component.Fields.Elements[I].XType.WithoutAlias.Kind <> okEvent) then
    raise EArgumentException.Create(TopazMessage(tmPublicEventNotFound, [Name]));
  Event := PTopazXObject(AArguments[0].Data)[I];
  List := TTopazXTypeEventList(Event.Data);
  Handler := AArguments[2];
  List.Clear;
  if Assigned(Handler) and Assigned(Handler.Data) and
    (Handler.Typ.WithoutAlias.Kind in [okEvent, okFunctionOverloads]) then begin
    TTopazXTypeEvent(Event.Typ.WithoutAlias).Add(Event, Handler);
    if List.Count = 0 then
      raise EArgumentException.Create(TopazMessage(tmHandlerDoesNotFitEvent, [Name]));
  end else if Assigned(Handler) and Assigned(Handler.Data) then
    raise EArgumentException.Create(TopazMessage(tmHandlerDoesNotFitEvent, [Name]));
  AResult := nil;
  Result := True;
end;

function ReflectionModuleOf(AVM: TTopazXVirtualMachine;
  AObject: TTopazXObject): TTopazXModule;
var
  Name: UnicodeString;
begin
  Result := nil;
  if not Assigned(AObject) or not Assigned(AObject.Data) then
    raise EArgumentException.Create(TopazMessage(tmAModuleNameIsRequired));
  Name := TopazUpperCase(Trim(UnicodeString(AObject.Data)));
  if not AVM.Modules.FindOnly(Hash(Name), Result) then
    raise EArgumentException.Create(TopazMessage(tmUnknownModule, [UTF8Encode(Name)]));
end;

function ReflectionTypeKindName(AType: TTopazXType): UnicodeString;
var
  Plain: TTopazXType;
begin
  Plain := AType;
  if AType is TTopazXTypeAlias then
    Result := 'alias'
  else if Plain is TTopazXTypeEnum then
    Result := 'enum'
  else if Plain is TTopazXTypeRecord then
    Result := 'record'
  else if Plain is TTopazXTypeComponent then
    Result := 'component'
  else
    Result := 'type';
end;

function ReflectionTypeLabel(AType: TTopazXType): UnicodeString;
begin
  Result := '';
  if not Assigned(AType) then
    exit;
  Result := AType.SourceName;
  if Result = '' then
    Result := UnicodeString(AType.Name);
end;

function ReflectionSignature(const AName: UnicodeString;
  AOverload: TTopazXFunctionOverload): UnicodeString;
var
  I: SizeInt;
  Proto: PTopazFunctionPrototype;
begin
  Proto := @AOverload.Prototype;
  Result := AName + '(';
  for I := 0 to High(Proto^.Params.Properties) do begin
    if I > 0 then
      Result := Result + ', ';
    if I <= High(Proto^.Params.Names) then
      Result := Result + Proto^.Params.Names[I];
    Result := Result + ': ' +
      ReflectionTypeLabel(TTopazXType(Proto^.Params.Properties[I].XType));
  end;
  Result := Result + ')';
  if Assigned(Proto^.ReturnXType) then
    Result := Result + ': ' + ReflectionTypeLabel(TTopazXType(Proto^.ReturnXType));
end;

function ReflectionCollectMembers(AVM: TTopazXVirtualMachine;
  AModule: TTopazXModule; const AWanted: UnicodeString;
  ADetailed: Boolean): TTopazXObject;
var
  Seen: array of UInt32;

  procedure Add(const AKind, AName, ADetail: UnicodeString);
  var
    Line: UnicodeString;
  begin
    if (AWanted <> '') and (AWanted <> AKind) then
      exit;
    if ADetailed then
      Line := AKind + '|' + AName + '|' + ADetail
    else
      Line := AName;
    TTopazXTypeArrayData(Result.TypData).Add(TTopazXObject(NewText(AVM, Line)));
  end;

  function Fresh(AHash: UInt32): Boolean;
  var
    K: SizeInt;
  begin
    for K := 0 to High(Seen) do
      if Seen[K] = AHash then
        exit(False);
    SetLength(Seen, Length(Seen) + 1);
    Seen[High(Seen)] := AHash;
    Result := True;
  end;

  procedure AddVariable(AVar: TTopazXAnyVariable);
  var
    K: SizeInt;
    Fn: TTopazXFunction;
    Title: UnicodeString;
  begin
    if not Assigned(AVar) or not Fresh(AVar.NameHash) then
      exit;
    Title := UnicodeString(AVar.Name);
    case AVar.Kind of
      vkFunction: begin
        Fn := TTopazXFunction(AVar);
        if Fn.Overloads.Count = 0 then
          Add('function', Title, Title + '()')
        else
          for K := 0 to Fn.Overloads.Count - 1 do
            Add('function', Title, ReflectionSignature(Title, Fn.Overloads[K]));
      end;
      vkConstant:
        Add('constant', Title, ReflectionTypeLabel(TTopazXConstant(AVar).Typ));
      vkVariable:
        Add('variable', Title, ReflectionTypeLabel(TTopazXVariable(AVar).Typ));
    end;
  end;

var
  GlobalIt: TTopazXVarConstMap.TTopazHashMapIterator;
  TypeIt: TTopazXTypes.TTopazHashMapIterator;
  I: SizeInt;
  Typ: TTopazXType;
  Name: UnicodeString;
begin
  Result := TTopazXObject.New(AVM, TTopazXType(AVM.GetType(Hash('CORE.REFLECTION'),
    Hash('REFLECTIONNAMES'))));
  AVM.GC.AddRoot(Result);
  try
    Seen := nil;
    GlobalIt := AModule.Globals.First;
    while GlobalIt.IsPresent do begin
      AddVariable(GlobalIt.Node^.Value);
      GlobalIt.Next;
    end;
    if Assigned(AModule.MainFrame) and Assigned(AModule.MainFrame.Chunk) then
      for I := 0 to AModule.MainFrame.Chunk.Locals.LSize - 1 do
        if not AModule.MainFrame.Chunk.Locals.L[I].Imported then
          AddVariable(AModule.MainFrame.Chunk.Locals.L[I].Variable);
    TypeIt := AModule.Types.First;
    while TypeIt.IsPresent do begin
      Typ := TypeIt.Node^.Value;
      if Assigned(Typ) then begin
        Name := Typ.SourceName;
        if Name = '' then
          Name := UnicodeString(Typ.Name);
        Add(ReflectionTypeKindName(Typ), Name, ReflectionTypeLabel(Typ));
      end;
      TypeIt.Next;
    end;
  finally
    AVM.GC.RemoveRoot(Result);
  end;
end;

function ReflectionGetModuleMembers(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  AResult := ReflectionCollectMembers(TTopazXVirtualMachine(AVM),
    ReflectionModuleOf(TTopazXVirtualMachine(AVM), AArguments[0]), '', True);
  Result := True;
end;

function ReflectionIsPublicMethod(AMethod: TTopazXFunction): Boolean;
begin
  Result := (AMethod.Overloads.Count > 0) and
    (fpfPublic in AMethod.Overloads.First.Prototype.Flags) and
    not (fpfConstructor in AMethod.Overloads.First.Prototype.Flags);
end;

function ReflectionFindMethod(AMethods: TTopazXMethods;
  ANameHash: UInt32): TTopazXFunction;
var
  Id: SizeInt;
begin
  Result := nil;
  Id := AMethods.GetMethodIndex(ANameHash);
  if (Id >= 0) and ReflectionIsPublicMethod(AMethods[Id]) then
    Result := AMethods[Id];
end;

function ReflectionPublicMethod(AComponent: TTopazXTypeComponent;
  const AName: UnicodeString; AOwnOnly: Boolean = False): TTopazXFunction;
var
  NameHash: UInt32;
  Via: TTopazXTypeFeature;
  I: SizeInt;
begin
  NameHash := Hash(TopazUpperCase(AName));
  Result := ReflectionFindMethod(AComponent.Methods, NameHash);
  if not AOwnOnly and (AComponent.Methods.GetMethodIndex(NameHash) < 0) then begin
    Via := AComponent.FindViaFeature(NameHash);
    if Assigned(Via) then
      Result := ReflectionFindMethod(Via.Methods, NameHash);
    I := 0;
    while not Assigned(Result) and (I < AComponent.Features.Count) do begin
      Result := ReflectionFindMethod(AComponent.Features[I].Methods, NameHash);
      Inc(I);
    end;
  end;
  if not Assigned(Result) then
    raise EArgumentException.Create(TopazMessage(tmPublicMethodNotFound, [AName]));
end;

function ReflectionGetMethodNames(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
  Component: TTopazXTypeComponent;
  Seen: array of UInt32 = nil;
  I, J: SizeInt;

  procedure Append(AMethod: TTopazXFunction);
  var
    NameHash: UInt32;
    K: SizeInt;
  begin
    if not ReflectionIsPublicMethod(AMethod) then
      exit;
    NameHash := Hash(TopazUpperCase(UnicodeString(AMethod.Name)));
    for K := 0 to High(Seen) do
      if Seen[K] = NameHash then
        exit;
    Insert(NameHash, Seen, Length(Seen));
    TTopazXTypeArrayData(AResult.TypData).Add(
      TTopazXObject(NewText(VM, UnicodeString(AMethod.Name))));
  end;

begin
  VM := TTopazXVirtualMachine(AVM);
  Component := ReflectionComponentOf(AArguments[0]);
  AResult := TTopazXObject.New(VM, TTopazXType(VM.GetType(Hash('CORE.REFLECTION'), Hash('REFLECTIONNAMES'))));
  VM.GC.AddRoot(AResult);
  try
    for I := 0 to Component.Methods.Count - 1 do
      Append(Component.Methods[I]);
    for I := 0 to Component.Features.Count - 1 do
      for J := 0 to Component.Features[I].Methods.Count - 1 do
        Append(Component.Features[I].Methods[J]);
  finally
    VM.GC.RemoveRoot(AResult);
  end;
  Result := True;
end;

function ReflectionGetMethodAttributes(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Method: TTopazXFunction;
begin
  Method := ReflectionPublicMethod(ReflectionComponentOf(AArguments[0]),
    UnicodeString(AArguments[1].Data));
  if Method.Overloads.Count <> 1 then
    raise EArgumentException.Create(TopazMessage(tmASingleUnambiguousOverloadIsRequired));
  AResult := ReflectionCopyAttributes(TTopazXVirtualMachine(AVM), Method.Overloads.First);
  Result := True;
end;

function ReflectionCallMethod(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Method: TTopazXFunction;
  Args: TTopazXObjectArray;
  Overload: TTopazXFunctionOverload;
begin
  if AArguments[0].TargetType.Kind = okType then
    raise EArgumentException.Create(TopazMessage(tmAComponentInstanceIsRequired));
  Method := ReflectionPublicMethod(ReflectionComponentOf(AArguments[0]),
    UnicodeString(AArguments[1].Data));
  SetLength(Args, 2);
  Args[0] := AArguments[0];
  Args[1] := AArguments[2];
  if Method.Overloads.Count = 1 then
    Overload := Method.Overloads.First
  else
    Overload := Method.Overloads.Get(Args);
  if not Assigned(Overload) then
    raise EArgumentException.Create(TopazMessage(tmNoOverloadAcceptsTheArgument));
  AResult := TTopazXVirtualMachine(AVM).CallAccessor(Overload, Args);
  if not Assigned(AResult) then
    AResult := TTopazXType(TTopazXVirtualMachine(AVM).BasicTypeByKind(okPointer)).DefaultValue;
  Result := True;
end;

function ReflectionGetMethodSignature(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
  Method: TTopazXFunction;
  Prototype: PTopazFunctionPrototype;
  I: SizeInt;

  procedure Append(AType: Pointer);
  var
    Item: TTopazXObject;
  begin
    if Assigned(AType) then begin
      Item := TTopazXObject.New(VM, TTopazXType(VM.BasicTypeByKind(okType)));
      Item.Data := AType;
    end else
      Item := TTopazXType(VM.BasicTypeByKind(okPointer)).DefaultValue;
    TTopazXTypeArrayData(AResult.TypData).Add(Item);
  end;

begin
  VM := TTopazXVirtualMachine(AVM);
  Method := ReflectionPublicMethod(ReflectionComponentOf(AArguments[0]),
    UnicodeString(AArguments[1].Data));
  if Method.Overloads.Count <> 1 then
    raise EArgumentException.Create(TopazMessage(tmASingleUnambiguousOverloadIsRequired));
  Prototype := @Method.Overloads.First.Prototype;
  AResult := TTopazXObject.New(VM, TTopazXType(VM.GetType(Hash('CORE.REFLECTION'), Hash('REFLECTIONATTRIBUTES'))));
  VM.GC.AddRoot(AResult);
  try
    Append(Prototype^.ReturnXType);
    for I := 0 to High(Prototype^.Params.Properties) do
      Append(Prototype^.Params.Properties[I].XType);
  finally
    VM.GC.RemoveRoot(AResult);
  end;
  Result := True;
end;

function ReflectionTypeValueName(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Name: UnicodeString;
begin
  Name := '';
  if Assigned(AArguments[0]) and (AArguments[0].CoreObjectKind = okType) and
     Assigned(AArguments[0].Data) then
    Name := UnicodeString(TTopazXType(AArguments[0].Data).WithoutAlias.Name);
  AResult := NewText(TTopazXVirtualMachine(AVM), Name);
  Result := True;
end;

function ReflectionIsRecordType(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  AResult := TTopazXTypeBoolean(TTopazXVirtualMachine(AVM).BasicTypeByKind(
    okBoolean)).CreateObject(Assigned(AArguments[0]) and
    (AArguments[0].CoreObjectKind = okType) and Assigned(AArguments[0].Data) and
    (TTopazXType(AArguments[0].Data).WithoutAlias is TTopazXTypeRecord));
  Result := True;
end;

function ReflectionInvokeMethod(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Method: TTopazXFunction;
  Values: TTopazXTypeArrayData;
  Args: TTopazXObjectArray;
  Overload: TTopazXFunctionOverload;
  I: SizeInt;
begin
  if AArguments[0].TargetType.Kind = okType then
    raise EArgumentException.Create(TopazMessage(tmAComponentInstanceIsRequired));
  if not (AArguments[2].TypData is TTopazXTypeArrayData) then
    raise EArgumentException.Create(TopazMessage(tmNoOverloadAcceptsTheArgument));
  Method := ReflectionPublicMethod(ReflectionComponentOf(AArguments[0]),
    UnicodeString(AArguments[1].Data));
  Values := TTopazXTypeArrayData(AArguments[2].TypData);
  SetLength(Args, Values.Size + 1);
  Args[0] := AArguments[0];
  for I := 0 to Values.Size - 1 do
    Args[I + 1] := Values[I];
  if Method.Overloads.Count = 1 then
    Overload := Method.Overloads.First
  else
    Overload := Method.Overloads.Get(Args);
  if not Assigned(Overload) or
     (Length(Overload.Prototype.Params.Properties) <> Values.Size) then
    raise EArgumentException.Create(TopazMessage(tmNoOverloadAcceptsTheArgument));
  AResult := TTopazXVirtualMachine(AVM).CallAccessor(Overload, Args);
  if not Assigned(AResult) then
    AResult := TTopazXType(TTopazXVirtualMachine(AVM).BasicTypeByKind(okPointer)).DefaultValue;
  Result := True;
end;

function ReflectionSameInstance(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  AResult := TTopazXTypeBoolean(TTopazXVirtualMachine(AVM).BasicTypeByKind(
    okBoolean)).CreateObject((AArguments[0].TargetType.Kind = okInstance) and
    (AArguments[1].TargetType.Kind = okInstance) and
    Assigned(AArguments[0].Data) and (AArguments[0].Data = AArguments[1].Data));
  Result := True;
end;

function ReflectionHookValue(const AValue: TTopazXObject): TTopazXObject;
begin
  if not Assigned(AValue) or (AValue.TargetType.Kind <> okFunctionOverloads) or
    not Assigned(AValue.Data) then
    raise EArgumentException.Create(TopazMessage(tmAFunctionOrMethodIsRequired));
  Result := AValue;
end;

function ReflectionOverloadsOf(const AValue: TTopazXObject): TTopazXFunctionOverloads;
begin
  if not Assigned(AValue) or (AValue.TargetType.Kind <> okFunctionOverloads) or
    not Assigned(AValue.Data) then
    raise EArgumentException.Create(TopazMessage(tmAFunctionOrMethodIsRequired));
  Result := TTopazXFunctionOverloads(AValue.Data);
end;

procedure ReflectionApplyHook(AVM: TTopazXVirtualMachine;
  AOverloads: TTopazXFunctionOverloads; AHook: TTopazXObject);
var
  I: SizeInt;
  Item: TTopazXFunctionOverload;
begin
  for I := 0 to AOverloads.Count - 1 do
    if AOverloads[I].ClassType <> TTopazXFunctionDefaultOverload then
      raise ETopazRuntimeError.Create(recInvalidOperation, []);
  for I := 0 to AOverloads.Count - 1 do begin
    Item := AOverloads[I];
    if Assigned(Item.Hook) then
      AVM.GC.RemoveRoot(Item.Hook);
    if Assigned(AHook) then
      AVM.GC.AddRoot(AHook);
    TTopazXFunctionDefaultOverload(Item).InstallHook(AHook);
  end;
end;

function ReflectionSetMethodHook(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Method: TTopazXFunction;
begin
  Method := ReflectionPublicMethod(ReflectionComponentOf(AArguments[0]),
    UnicodeString(AArguments[1].Data), True);
  ReflectionApplyHook(TTopazXVirtualMachine(AVM), Method.Overloads,
    ReflectionHookValue(AArguments[2]));
  AResult := nil;
  Result := True;
end;

function ReflectionClearMethodHook(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Method: TTopazXFunction;
begin
  Method := ReflectionPublicMethod(ReflectionComponentOf(AArguments[0]),
    UnicodeString(AArguments[1].Data), True);
  ReflectionApplyHook(TTopazXVirtualMachine(AVM), Method.Overloads, nil);
  AResult := nil;
  Result := True;
end;

function ReflectionSetFunctionHook(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  ReflectionApplyHook(TTopazXVirtualMachine(AVM),
    ReflectionOverloadsOf(AArguments[0]), ReflectionHookValue(AArguments[1]));
  AResult := nil;
  Result := True;
end;

function ReflectionClearFunctionHook(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  ReflectionApplyHook(TTopazXVirtualMachine(AVM),
    ReflectionOverloadsOf(AArguments[0]), nil);
  AResult := nil;
  Result := True;
end;

function ReflectionRunOriginal(AVM: TTopazXVirtualMachine;
  AOverloads: TTopazXFunctionOverloads; const AArgs: TTopazXObjectArray): TTopazXObject;
var
  Overload: TTopazXFunctionOverload;
begin
  if AOverloads.Count = 1 then
    Overload := AOverloads.First
  else
    Overload := AOverloads.Get(AArgs);
  if not Assigned(Overload) then
    raise EArgumentException.Create(TopazMessage(tmNoOverloadAcceptsTheArgument));
  Overload.HookBypass := True;
  try
    Result := AVM.CallAccessor(Overload, AArgs);
  finally
    Overload.HookBypass := False;
  end;
  if not Assigned(Result) then
    Result := TTopazXType(AVM.BasicTypeByKind(okPointer)).DefaultValue;
end;

function ReflectionCallOriginalMethod(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Method: TTopazXFunction;
  Args: TTopazXObjectArray;
  Data: TTopazXTypeArrayData;
  I: SizeInt;
begin
  if AArguments[0].TargetType.Kind = okType then
    raise EArgumentException.Create(TopazMessage(tmAComponentInstanceIsRequired));
  Method := ReflectionPublicMethod(ReflectionComponentOf(AArguments[0]),
    UnicodeString(AArguments[1].Data));
  Data := TTopazXTypeArrayData(AArguments[2].TypData);
  SetLength(Args, Data.Size + 1);
  Args[0] := AArguments[0];
  for I := 0 to Data.Size - 1 do
    Args[I + 1] := Data[I];
  AResult := ReflectionRunOriginal(TTopazXVirtualMachine(AVM), Method.Overloads, Args);
  Result := True;
end;

function ReflectionCallOriginalFunction(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Args: TTopazXObjectArray;
  Data: TTopazXTypeArrayData;
  I: SizeInt;
begin
  Data := TTopazXTypeArrayData(AArguments[1].TypData);
  SetLength(Args, Data.Size);
  for I := 0 to Data.Size - 1 do
    Args[I] := Data[I];
  AResult := ReflectionRunOriginal(TTopazXVirtualMachine(AVM),
    ReflectionOverloadsOf(AArguments[0]), Args);
  Result := True;
end;

function ReflectionFindFunction(AModule: TTopazXModule;
  const AName: UnicodeString): TTopazXFunction;
var
  Wanted: UnicodeString;
  GlobalIt: TTopazXVarConstMap.TTopazHashMapIterator;
  I: SizeInt;

  function Matches(AVar: TTopazXAnyVariable): Boolean;
  begin
    Result := Assigned(AVar) and (AVar.Kind = vkFunction) and
      (TopazUpperCase(UnicodeString(AVar.Name)) = Wanted);
  end;

begin
  Result := nil;
  Wanted := TopazUpperCase(AName);
  GlobalIt := AModule.Globals.First;
  while GlobalIt.IsPresent do begin
    if Matches(GlobalIt.Node^.Value) then
      exit(TTopazXFunction(GlobalIt.Node^.Value));
    GlobalIt.Next;
  end;
  if Assigned(AModule.MainFrame) and Assigned(AModule.MainFrame.Chunk) then
    for I := 0 to AModule.MainFrame.Chunk.Locals.LSize - 1 do
      if not AModule.MainFrame.Chunk.Locals.L[I].Imported and
        Matches(AModule.MainFrame.Chunk.Locals.L[I].Variable) then
        exit(TTopazXFunction(AModule.MainFrame.Chunk.Locals.L[I].Variable));
end;

function ReflectionGetFunction(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
  Fn: TTopazXFunction;
begin
  VM := TTopazXVirtualMachine(AVM);
  Fn := ReflectionFindFunction(ReflectionModuleOf(VM, AArguments[0]),
    UnicodeString(AArguments[1].Data));
  if not Assigned(Fn) then
    raise EArgumentException.Create(
        TopazMessage(tmFunctionNotFound, [UnicodeString(AArguments[1].Data)]));
  AResult := Fn.OverloadsObject(VM);
  Result := True;
end;

function ReflectionGetModuleType(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Module: TTopazXModule;
  TypeIt: TTopazXTypes.TTopazHashMapIterator;
  Typ: TTopazXType;
  Wanted, Name: UnicodeString;
begin
  Module := ReflectionModuleOf(TTopazXVirtualMachine(AVM), AArguments[0]);
  Wanted := TopazUpperCase(UnicodeString(AArguments[1].Data));
  AResult := nil;
  TypeIt := Module.Types.First;
  while TypeIt.IsPresent do begin
    Typ := TypeIt.Node^.Value;
    if Assigned(Typ) then begin
      Name := UnicodeString(Typ.SourceName);
      if Name = '' then
        Name := UnicodeString(Typ.Name);
      if TopazUpperCase(Name) = Wanted then begin
        AResult := Typ.TypeObject;
        break;
      end;
    end;
    TypeIt.Next;
  end;
  if not Assigned(AResult) then
    raise EArgumentException.Create(
        TopazMessage(tmTypeNotFound, [UnicodeString(AArguments[1].Data)]));
  Result := True;
end;

function ReflectionCreateInstance(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  if (AArguments[0].TargetType.Kind <> okType) then
    raise EArgumentException.Create(TopazMessage(tmAComponentTypeIsRequired));
  AResult := ReflectionComponentOf(AArguments[0]).DefaultValue;
  Result := True;
end;

function ReflectionGetModuleFunctions(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  AResult := ReflectionCollectMembers(TTopazXVirtualMachine(AVM),
    ReflectionModuleOf(TTopazXVirtualMachine(AVM), AArguments[0]), 'function', False);
  Result := True;
end;

function ReflectionGetModuleVariables(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  AResult := ReflectionCollectMembers(TTopazXVirtualMachine(AVM),
    ReflectionModuleOf(TTopazXVirtualMachine(AVM), AArguments[0]), 'variable', False);
  Result := True;
end;

function ReflectionGetModuleConstants(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  AResult := ReflectionCollectMembers(TTopazXVirtualMachine(AVM),
    ReflectionModuleOf(TTopazXVirtualMachine(AVM), AArguments[0]), 'constant', False);
  Result := True;
end;

function ReflectionGetModuleTypes(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Members: TTopazXObject;
  Data, Source: TTopazXTypeArrayData;
  VM: TTopazXVirtualMachine;
  Line: UnicodeString;
  I: SizeInt;
begin
  VM := TTopazXVirtualMachine(AVM);
  Members := ReflectionCollectMembers(VM, ReflectionModuleOf(TTopazXVirtualMachine(AVM), AArguments[0]), '',
    True);
  VM.GC.AddRoot(Members);
  AResult := TTopazXObject.New(VM, TTopazXType(VM.GetType(Hash('CORE.REFLECTION'), Hash('REFLECTIONNAMES'))));
  VM.GC.AddRoot(AResult);
  try
    Source := TTopazXTypeArrayData(Members.TypData);
    Data := TTopazXTypeArrayData(AResult.TypData);
    for I := 0 to Source.Size - 1 do begin
      Line := UnicodeString(Source[I].Data);
      if (Pos('function|', Line) = 1) or (Pos('variable|', Line) = 1) or
         (Pos('constant|', Line) = 1) then
        continue;
      Line := Copy(Line, Pos('|', Line) + 1, Length(Line));
      Data.Add(TTopazXObject(NewText(VM, Copy(Line, 1, Pos('|', Line) - 1))));
    end;
  finally
    VM.GC.RemoveRoot(AResult);
    VM.GC.RemoveRoot(Members);
  end;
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
    raise EInvalidOpException.Create(
        TopazMessage(tmCouldNotRegisterReflectionAttributeArrayType));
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
    raise EInvalidOpException.Create(
        TopazMessage(tmCouldNotRegisterReflectionNameArrayType));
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
  AddFunction('GETFIELDVALUE', @ReflectionGetFieldValue);
  Proto.AddParam('VALUE', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.ReturnXType := nil;
  Proto.UpdateHash;
  AddFunction('SETPROPERTYVALUE', @ReflectionSetPropertyValue);
  AddFunction('SETEVENTHANDLER', @ReflectionSetEventHandler);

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

  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt];
  Proto.AddParam('MODULE', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okUnicodeString), prfConst));
  Proto.ReturnXType := VM.GetType(Hash('CORE.REFLECTION'), Hash('REFLECTIONNAMES'));
  Proto.UpdateHash;
  AddFunction('GETMODULEMEMBERS', @ReflectionGetModuleMembers);
  AddFunction('GETMODULEFUNCTIONS', @ReflectionGetModuleFunctions);
  AddFunction('GETMODULEVARIABLES', @ReflectionGetModuleVariables);
  AddFunction('GETMODULECONSTANTS', @ReflectionGetModuleConstants);
  AddFunction('GETMODULETYPES', @ReflectionGetModuleTypes);

  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt];
  Proto.AddParam('TARGET', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.ReturnXType := VM.GetType(Hash('CORE.REFLECTION'), Hash('REFLECTIONNAMES'));
  Proto.UpdateHash;
  AddFunction('GETMETHODNAMES', @ReflectionGetMethodNames);

  Proto.AddParam('NAME', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okUnicodeString), prfConst));
  Proto.ReturnXType := VM.GetType(Hash('CORE.REFLECTION'), Hash('REFLECTIONATTRIBUTES'));
  Proto.UpdateHash;
  AddFunction('GETMETHODATTRIBUTES', @ReflectionGetMethodAttributes);
  AddFunction('GETMETHODSIGNATURE', @ReflectionGetMethodSignature);

  Proto.AddParam('ARGUMENT', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.ReturnXType := VM.BasicTypeByKind(okAuto);
  Proto.UpdateHash;
  AddFunction('CALLMETHOD', @ReflectionCallMethod);

  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt];
  Proto.AddParam('TARGET', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.AddParam('NAME', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okUnicodeString), prfConst));
  Proto.AddParam('ARGUMENTS', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.ReturnXType := VM.BasicTypeByKind(okAuto);
  Proto.UpdateHash;
  AddFunction('INVOKEMETHOD', @ReflectionInvokeMethod);

  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt];
  Proto.AddParam('VALUE', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.ReturnXType := VM.BasicTypeByKind(okUnicodeString);
  Proto.UpdateHash;
  AddFunction('TYPEVALUENAME', @ReflectionTypeValueName);
  Proto.ReturnXType := VM.BasicTypeByKind(okBoolean);
  Proto.UpdateHash;
  AddFunction('ISRECORDTYPE', @ReflectionIsRecordType);

  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt];
  Proto.AddParam('MODULE', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okUnicodeString), prfConst));
  Proto.AddParam('NAME', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okUnicodeString), prfConst));
  Proto.ReturnXType := VM.BasicTypeByKind(okAuto);
  Proto.UpdateHash;
  AddFunction('GETFUNCTION', @ReflectionGetFunction);
  AddFunction('GETMODULETYPE', @ReflectionGetModuleType);

  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt];
  Proto.AddParam('TYPE', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.ReturnXType := VM.BasicTypeByKind(okAuto);
  Proto.UpdateHash;
  AddFunction('CREATEINSTANCE', @ReflectionCreateInstance);

  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt];
  Proto.AddParam('TARGET', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.AddParam('NAME', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okUnicodeString), prfConst));
  Proto.UpdateHash;
  AddFunction('CLEARMETHODHOOK', @ReflectionClearMethodHook);

  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt];
  Proto.AddParam('LEFT', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.AddParam('RIGHT', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.ReturnXType := VM.BasicTypeByKind(okBoolean);
  Proto.UpdateHash;
  AddFunction('SAMEINSTANCE', @ReflectionSameInstance);

  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt];
  Proto.AddParam('TARGET', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.AddParam('NAME', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okUnicodeString), prfConst));
  Proto.UpdateHash;

  Proto.AddParam('HOOK', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.UpdateHash;
  AddFunction('SETMETHODHOOK', @ReflectionSetMethodHook);

  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt];
  Proto.AddParam('FUNCTION', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.UpdateHash;
  AddFunction('CLEARFUNCTIONHOOK', @ReflectionClearFunctionHook);

  Proto.AddParam('HOOK', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.UpdateHash;
  AddFunction('SETFUNCTIONHOOK', @ReflectionSetFunctionHook);

  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt];
  Proto.AddParam('FUNCTION', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.AddParam('ARGUMENTS', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.ReturnXType := VM.BasicTypeByKind(okAuto);
  Proto.UpdateHash;
  AddFunction('CALLORIGINALFUNCTION', @ReflectionCallOriginalFunction);

  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt];
  Proto.AddParam('TARGET', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.AddParam('NAME', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okUnicodeString), prfConst));
  Proto.AddParam('ARGUMENTS', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.ReturnXType := VM.BasicTypeByKind(okAuto);
  Proto.UpdateHash;
  AddFunction('CALLORIGINALMETHOD', @ReflectionCallOriginalMethod);
end;
