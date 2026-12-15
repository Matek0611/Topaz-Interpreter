{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

procedure NativeProperty(AVM: TTopazXVirtualMachine; AType: TTopazXTypeComponent;
  const AName: UnicodeString; AValueType: TTopazXType;
  AGetter, ASetter: TTopazXFunctionOverloadCodePtr);
var
  Getter, Setter: TTopazXFunctionInbuiltOverload;
begin
  Getter := TTopazXFunctionInbuiltOverload.Create(
    'Get' + AName, AGetter,
    TTopazFunctionPrototype.Create([fpfMethod, fpfPublic, fpfInbuilt], AValueType)
  );
  Setter := nil;
  if Assigned(ASetter) then
    Setter := TTopazXFunctionInbuiltOverload.Create(
      'Set' + AName, ASetter,
      TTopazFunctionPrototype.Create(
        [fpfMethod, fpfPublic, fpfInbuilt], nil, 'Value',
        TTopazFunctionPrototypeParamProperty.Create(AValueType, prfConst)
      )
    );

  AType.Fields.AddField(
    TTopazXTypeComponentField.Create(AName, AVM.BasicTypeByKind(okProperty),
      True, Getter, Setter)
  );
end;

procedure NativeMethod(AType: TTopazXTypeComponent; const AName: UnicodeString;
  ACode: TTopazXFunctionOverloadCodePtr; AReturn: TTopazXType;
  const ANames: array of UnicodeString; const ATypes: array of TTopazXType;
  ADefaults: SizeInt = 0; AConstructor: Boolean = False);
var
  Proto: TTopazFunctionPrototype;
  Func: TTopazXFunction;
  Ovrl: TTopazXFunctionInbuiltOverload;
  DefaultValue: TTopazXObject;
  I, Existing: SizeInt;
begin
  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfMethod, fpfPublic, fpfInbuilt];
  if AConstructor then
    Include(Proto.Flags, fpfConstructor);
  Proto.ReturnXType := AReturn;

  for I := 0 to High(ANames) do
    if I >= Length(ANames) - ADefaults then begin
      DefaultValue := ATypes[I].DefaultValue;
      if Assigned(DefaultValue) and DefaultValue.IsManaged then
        AType.VM.GC.AddRoot(DefaultValue);
      Proto.AddParam(ANames[I], TTopazFunctionPrototypeParamProperty.Create(
        ATypes[I], prfConst, DefaultValue));
    end else
      Proto.AddParam(ANames[I], TTopazFunctionPrototypeParamProperty.Create(
        ATypes[I], prfConst));

  Proto.UpdateHash;

  Func := TTopazXFunction.Create(AName);
  Ovrl := TTopazXFunctionInbuiltOverload.Create(ACode, AName);
  Ovrl.Prototype := Proto;
  Existing := AType.Methods.GetMethodIndex(Hash(TopazUpperCase(AName)));
  if Existing >= 0 then begin
    Func.Free;
    AType.Methods[Existing].Overloads.Add(Ovrl);
  end else begin
    Func.Overloads.Add(Ovrl);
    AType.Methods.AddMethod(Func);
  end;
end;

procedure NativeFeatureMethod(AType: TTopazXTypeFeature; const AName: UnicodeString;
  ACode: TTopazXFunctionOverloadCodePtr; AReturn: TTopazXType;
  const ANames: array of UnicodeString; const ATypes: array of TTopazXType;
  ADefaults: SizeInt = 0);
var
  Proto: TTopazFunctionPrototype;
  Func: TTopazXFunction;
  Ovrl: TTopazXFunctionInbuiltOverload;
  DefaultValue: TTopazXObject;
  I: SizeInt;
begin
  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfMethod, fpfPublic, fpfInbuilt];
  Proto.ReturnXType := AReturn;

  for I := 0 to High(ANames) do
    if I >= Length(ANames) - ADefaults then begin
      DefaultValue := ATypes[I].DefaultValue;
      if Assigned(DefaultValue) and DefaultValue.IsManaged then
        AType.VM.GC.AddRoot(DefaultValue);
      Proto.AddParam(ANames[I], TTopazFunctionPrototypeParamProperty.Create(
        ATypes[I], prfConst, DefaultValue));
    end else
      Proto.AddParam(ANames[I], TTopazFunctionPrototypeParamProperty.Create(
        ATypes[I], prfConst));

  Proto.UpdateHash;

  Func := TTopazXFunction.Create(AName);
  Ovrl := TTopazXFunctionInbuiltOverload.Create(ACode, AName);
  Ovrl.Prototype := Proto;
  Func.Overloads.Add(Ovrl);
  AType.Methods.AddMethod(Func);
end;
