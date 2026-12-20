{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type

  { TResourceJsonPathItem }

  TResourceJsonPathItem = record
    IsIndex: Boolean;
    Key: String;
    Index: Int64;
  end;

  { TResourceJsonPath }

  TResourceJsonPath = array of TResourceJsonPathItem;

  { TResourceJsonDocumentData }

  TResourceJsonDocumentData = class(TTopazXObjectTypData)
  public
    Root: TJSONData;
    destructor Destroy; override;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TResourceJsonNodeData }

  TResourceJsonNodeData = class(TTopazXObjectTypData)
  public
    Document: TTopazXObject;
    Path: TResourceJsonPath;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TResourceJsonDocumentType }

  TResourceJsonDocumentType = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;
    procedure Setup; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function DefaultValue: TTopazXObject; override;
  end;

  { TResourceJsonNodeType }

  TResourceJsonNodeType = class(TTopazXTypeComponent)
  private
    FGetter: TTopazXFunctionInbuiltOverload;
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;
    destructor Destroy; override;
    procedure Setup; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function DefaultValue: TTopazXObject; override;
    function GetPropertyIndexer(ABase: TTopazXObject; AGetter: Boolean):
      TTopazXFunctionOverload; override;
  end;

{ TResourceJsonDocumentData }

destructor TResourceJsonDocumentData.Destroy;
begin
  Root.Free;
  inherited Destroy;
end;

function TResourceJsonDocumentData.Clone(ANewHost: TTopazXObject): TTopazXObjectTypData;
var
  Data: TResourceJsonDocumentData;
begin
  Data := TResourceJsonDocumentData.Create(ANewHost);
  if Root <> nil then
    Data.Root := Root.Clone;
  Result := Data;
end;

{ TResourceJsonNodeData }

function TResourceJsonNodeData.Clone(ANewHost: TTopazXObject): TTopazXObjectTypData;
var
  Data: TResourceJsonNodeData;
begin
  Data := TResourceJsonNodeData.Create(ANewHost);
  Data.Document := Document;
  Data.Path := Copy(Path, 0, Length(Path));
  if Document <> nil then
    ANewHost.AddChild(Document);
  Result := Data;
end;

function ResourceJsonResolve(AVM: TTopazVirtualMachineBase;
  AData: TResourceJsonNodeData; ALength: SizeInt): TJSONData;
var
  I, Index: SizeInt;
  Step: TResourceJsonPathItem;
begin
  if (AData = nil) or (AData.Document = nil) or
    not (AData.Document.TypData is TResourceJsonDocumentData) then
    RaiseAssertionFailure(AVM, TopazMessage(tmJsonNodeNodeHasNoDocument));

  Result := TResourceJsonDocumentData(AData.Document.TypData).Root;
  for I := 0 to ALength - 1 do begin
    Step := AData.Path[I];
    if Step.IsIndex then begin
      if not (Result is TJSONArray) or (Step.Index < 0) or
        (Step.Index >= Result.Count) then
        RaiseAssertionFailure(AVM, TopazMessage(tmJsonNodeArrayIndexIsInvalid));
      Result := Result.Items[Step.Index];
    end else begin
      if not (Result is TJSONObject) then
        RaiseAssertionFailure(AVM, TopazMessage(tmJsonNodeExpectedAnObject));
      Index := TJSONObject(Result).IndexOfName(Step.Key);
      if Index < 0 then
        RaiseAssertionFailure(AVM, TopazMessage(tmJsonNodeObjectKeyIsMissing));
      Result := Result.Items[Index];
    end;
  end;
  if Result = nil then
    RaiseAssertionFailure(AVM, TopazMessage(tmJsonNodeDocumentIsUninitialized));
end;

function ResourceJsonNode(AVM: TTopazVirtualMachineBase; ADocument: TTopazXObject;
  const APath: TResourceJsonPath): TTopazXObject;
var
  VM: TTopazXVirtualMachine;
  Data: TResourceJsonNodeData;
begin
  VM := TTopazXVirtualMachine(AVM);
  Result := TTopazXObject.New(VM, VM.Modules[Hash('CORE.JSON')].Types[Hash('NODE')]);
  Data := TResourceJsonNodeData(Result.TypData);
  Data.Document := ADocument;
  Data.Path := Copy(APath, 0, Length(APath));
  Result.AddChild(ADocument);
end;

function ResourceJsonParse(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TResourceJsonDocumentData;
  Root: TJSONData;
begin
  try
    Root := TopazGetJSON(String(SysUtf8(AArguments, 1)));
  except
    on E: Exception do begin
      RaiseAssertionFailure(AVM, 
          TopazMessage(tmJsonDocumentParse, [UnicodeString(E.Message)]));
      exit(False);
    end;
  end;
  Data := TResourceJsonDocumentData(AArguments[0].TypData);
  Data.Root.Free;
  Data.Root := Root;
  AResult := AArguments[0];
  Result := True;
end;

function ResourceJsonRoot(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Path: TResourceJsonPath;
begin
  Path := nil;
  if TResourceJsonDocumentData(AArguments[0].TypData).Root = nil then
    RaiseAssertionFailure(AVM, TopazMessage(tmJsonDocumentRootDocumentIsUninitialized));
  AResult := ResourceJsonNode(AVM, AArguments[0], Path);
  Result := True;
end;

function ResourceJsonToJson(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TResourceJsonDocumentData;
begin
  Data := TResourceJsonDocumentData(AArguments[0].TypData);
  if Data.Root = nil then
    RaiseAssertionFailure(AVM, TopazMessage(tmJsonDocumentToJsonDocumentIsUninitialized));
  AResult := SysStr(AVM, TopazUTF8Decode(Data.Root.AsJSON));
  Result := True;
end;

function ResourceJsonClone(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Source, Target: TResourceJsonDocumentData;
begin
  Source := TResourceJsonDocumentData(AArguments[0].TypData);
  if Source.Root = nil then
    RaiseAssertionFailure(AVM, TopazMessage(tmJsonDocumentCloneDocumentIsUninitialized));
  AResult := TTopazXObject.New(TTopazXVirtualMachine(AVM), AArguments[0].Typ);
  Target := TResourceJsonDocumentData(AResult.TypData);
  Target.Root := Source.Root.Clone;
  Result := True;
end;

function ResourceJsonIndex(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TResourceJsonNodeData;
  Path: TResourceJsonPath;
  Parent: TJSONData;
  Value: TTopazXObject;
  Kind: TTopazObjectKind;
  I: SizeInt;
begin
  Data := TResourceJsonNodeData(AArguments[0].TypData);
  Parent := ResourceJsonResolve(AVM, Data, Length(Data.Path));
  Value := AArguments[1];
  Kind := Value.TargetType.Kind;
  Path := Copy(Data.Path, 0, Length(Data.Path));
  I := Length(Path);
  SetLength(Path, I + 1);
  if IsStringKind(Kind) then begin
    if not (Parent is TJSONObject) then
      RaiseAssertionFailure(AVM, TopazMessage(tmJsonNodeStringIndexingRequiresAnObject));
    Path[I].Key := String(SysUtf8(AArguments, 1));
    if TJSONObject(Parent).IndexOfName(Path[I].Key) < 0 then
      RaiseAssertionFailure(AVM, TopazMessage(tmJsonNodeObjectKeyIsMissing));
  end else if Kind in [okShortInt, okSmallInt, okLongInt, okInt64,
    okByte, okWord, okLongWord, okQWord] then begin
    if not (Parent is TJSONArray) then
      RaiseAssertionFailure(AVM, TopazMessage(tmJsonNodeIntegerIndexingRequiresAnArray));
    Path[I].IsIndex := True;
    Path[I].Index := SysIntArg(AArguments, 1);
    if (Path[I].Index < 0) or (Path[I].Index >= Parent.Count) then
      RaiseAssertionFailure(AVM, TopazMessage(tmJsonNodeArrayIndexIsInvalid));
  end else
    RaiseAssertionFailure(AVM, TopazMessage(tmJsonNodeIndexMustBeAString));
  AResult := ResourceJsonNode(AVM, Data.Document, Path);
  Result := True;
end;

function ResourceJsonContains(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TResourceJsonNodeData;
  Node: TJSONData;
begin
  Data := TResourceJsonNodeData(AArguments[0].TypData);
  Node := ResourceJsonResolve(AVM, Data, Length(Data.Path));
  if not (Node is TJSONObject) then
    RaiseAssertionFailure(AVM, TopazMessage(tmJsonNodeContainsExpectedAnObject));
  AResult := SysBool(AVM, TJSONObject(Node).IndexOfName(String(SysUtf8(AArguments, 1))) >= 0);
  Result := True;
end;

function ResourceJsonCount(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TResourceJsonNodeData;
  Node: TJSONData;
begin
  Data := TResourceJsonNodeData(AArguments[0].TypData);
  Node := ResourceJsonResolve(AVM, Data, Length(Data.Path));
  if not (Node.JSONType in [jtObject, jtArray]) then
    RaiseAssertionFailure(AVM, TopazMessage(tmJsonNodeCountExpectedAnObjectOr));
  AResult := SysInt(AVM, Node.Count);
  Result := True;
end;

function ResourceJsonKeys(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TResourceJsonNodeData;
  Node: TJSONData;
  Items: array of UnicodeString;
  I: SizeInt;
begin
  Data := TResourceJsonNodeData(AArguments[0].TypData);
  Node := ResourceJsonResolve(AVM, Data, Length(Data.Path));
  if not (Node is TJSONObject) then
    RaiseAssertionFailure(AVM, TopazMessage(tmJsonNodeKeysExpectedAnObject));
  SetLength(Items, Node.Count);
  for I := 0 to Node.Count - 1 do
    Items[I] := TopazUTF8Decode(TJSONObject(Node).Names[I]);
  AResult := SysStringArray(AVM, Items);
  Result := True;
end;

function ResourceJsonKind(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TResourceJsonNodeData;
  Node: TJSONData;
  EnumType: TTopazXTypeEnum;
begin
  Data := TResourceJsonNodeData(AArguments[0].TypData);
  Node := ResourceJsonResolve(AVM, Data, Length(Data.Path));
  EnumType := TTopazXTypeEnum(TTopazXVirtualMachine(AVM).Modules[Hash('CORE.JSON')].Types[Hash('JSONKIND')]);
  AResult := EnumType.CreateObject(Ord(Node.JSONType));
  Result := True;
end;

function ResourceJsonAsString(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TResourceJsonNodeData;
  Node: TJSONData;
begin
  Data := TResourceJsonNodeData(AArguments[0].TypData);
  Node := ResourceJsonResolve(AVM, Data, Length(Data.Path));
  if Node.JSONType <> jtString then
    RaiseAssertionFailure(AVM, TopazMessage(tmJsonNodeAsStringExpectedAString));
  AResult := SysStr(AVM, TopazUTF8Decode(Node.AsString));
  Result := True;
end;

function ResourceJsonAsInteger(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TResourceJsonNodeData;
  Node: TJSONData;
  Value: Int64;
begin
  Data := TResourceJsonNodeData(AArguments[0].TypData);
  Node := ResourceJsonResolve(AVM, Data, Length(Data.Path));
  if (Node.JSONType <> jtNumber) or not TryStrToInt64(Node.AsJSON, Value) then
    RaiseAssertionFailure(AVM, TopazMessage(tmJsonNodeAsIntegerExpectedASigned64));
  AResult := SysInt(AVM, Value);
  Result := True;
end;

function ResourceJsonAsFloat(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TResourceJsonNodeData;
  Node: TJSONData;
begin
  Data := TResourceJsonNodeData(AArguments[0].TypData);
  Node := ResourceJsonResolve(AVM, Data, Length(Data.Path));
  if Node.JSONType <> jtNumber then
    RaiseAssertionFailure(AVM, TopazMessage(tmJsonNodeAsFloatExpectedANumber));
  AResult := TTopazXObject(NewDouble(AVM, Node.AsFloat));
  Result := True;
end;

function ResourceJsonAsBoolean(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TResourceJsonNodeData;
  Node: TJSONData;
begin
  Data := TResourceJsonNodeData(AArguments[0].TypData);
  Node := ResourceJsonResolve(AVM, Data, Length(Data.Path));
  if Node.JSONType <> jtBoolean then
    RaiseAssertionFailure(AVM, TopazMessage(tmJsonNodeAsBooleanExpectedABoolean));
  AResult := SysBool(AVM, Node.AsBoolean);
  Result := True;
end;

procedure ResourceJsonReplace(AVM: TTopazVirtualMachineBase;
  AData: TResourceJsonNodeData; AValue: TJSONData);
var
  Parent: TJSONData;
  Index: SizeInt;
  Step: TResourceJsonPathItem;
begin
  try
    ResourceJsonResolve(AVM, AData, Length(AData.Path));
    if Length(AData.Path) = 0 then begin
      TResourceJsonDocumentData(AData.Document.TypData).Root.Free;
      TResourceJsonDocumentData(AData.Document.TypData).Root := AValue;
    end else begin
      Parent := ResourceJsonResolve(AVM, AData, Length(AData.Path) - 1);
      Step := AData.Path[High(AData.Path)];
      if Step.IsIndex then
        Index := Step.Index
      else
        Index := TJSONObject(Parent).IndexOfName(Step.Key);
      Parent.Items[Index] := AValue;
    end;
  except
    AValue.Free;
    raise;
  end;
end;

function ResourceJsonSetString(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  ResourceJsonReplace(AVM, TResourceJsonNodeData(AArguments[0].TypData),
    TJSONString.Create(String(SysUtf8(AArguments, 1))));
  Result := True;
end;

function ResourceJsonSetInteger(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  ResourceJsonReplace(AVM, TResourceJsonNodeData(AArguments[0].TypData),
    TJSONInt64Number.Create(SysIntArg(AArguments, 1)));
  Result := True;
end;

function ResourceJsonSetFloat(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Value: Double;
begin
  Value := PDouble(AArguments[1].Data)^;
  if IsNan(Value) or IsInfinite(Value) then
    RaiseAssertionFailure(AVM, TopazMessage(tmJsonNodeSetFloatValueMustBeFinite));
  ResourceJsonReplace(AVM, TResourceJsonNodeData(AArguments[0].TypData),
    TJSONFloatNumber.Create(Value));
  Result := True;
end;

function ResourceJsonSetBoolean(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  ResourceJsonReplace(AVM, TResourceJsonNodeData(AArguments[0].TypData),
    TJSONBoolean.Create(TTopazXTypeBoolean(AArguments[1].Typ).AsBoolean(AArguments[1])));
  Result := True;
end;

function ResourceJsonSetNull(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  ResourceJsonReplace(AVM, TResourceJsonNodeData(AArguments[0].TypData), TJSONNull.Create);
  Result := True;
end;

function ResourceJsonAdd(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data, Other: TResourceJsonNodeData;
  Node, Value: TJSONData;
begin
  Data := TResourceJsonNodeData(AArguments[0].TypData);
  Other := TResourceJsonNodeData(AArguments[1].TypData);
  Node := ResourceJsonResolve(AVM, Data, Length(Data.Path));
  if not (Node is TJSONArray) then
    RaiseAssertionFailure(AVM, TopazMessage(tmJsonNodeAddExpectedAnArray));
  Value := ResourceJsonResolve(AVM, Other, Length(Other.Path)).Clone;
  TJSONArray(Node).Add(Value);
  Result := True;
end;

function ResourceJsonAddKey(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data, Other: TResourceJsonNodeData;
  Node, Value: TJSONData;
  Key: String;
begin
  Data := TResourceJsonNodeData(AArguments[0].TypData);
  Other := TResourceJsonNodeData(AArguments[2].TypData);
  Node := ResourceJsonResolve(AVM, Data, Length(Data.Path));
  if not (Node is TJSONObject) then
    RaiseAssertionFailure(AVM, TopazMessage(tmJsonNodeAddExpectedAnObject));
  Key := String(SysUtf8(AArguments, 1));
  if TJSONObject(Node).IndexOfName(Key) >= 0 then
    RaiseAssertionFailure(AVM, TopazMessage(tmJsonNodeAddObjectKeyAlreadyExists));
  Value := ResourceJsonResolve(AVM, Other, Length(Other.Path)).Clone;
  TJSONObject(Node).Add(Key, Value);
  Result := True;
end;

function ResourceJsonRemoveKey(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TResourceJsonNodeData;
  Node: TJSONData;
  Index: SizeInt;
begin
  Data := TResourceJsonNodeData(AArguments[0].TypData);
  Node := ResourceJsonResolve(AVM, Data, Length(Data.Path));
  if not (Node is TJSONObject) then
    RaiseAssertionFailure(AVM, TopazMessage(tmJsonNodeRemoveExpectedAnObject));
  Index := TJSONObject(Node).IndexOfName(String(SysUtf8(AArguments, 1)));
  if Index < 0 then
    RaiseAssertionFailure(AVM, TopazMessage(tmJsonNodeRemoveObjectKeyIsMissing));
  TJSONObject(Node).Delete(Index);
  Result := True;
end;

function ResourceJsonRemoveIndex(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TResourceJsonNodeData;
  Node: TJSONData;
  Index: Int64;
begin
  Data := TResourceJsonNodeData(AArguments[0].TypData);
  Node := ResourceJsonResolve(AVM, Data, Length(Data.Path));
  if not (Node is TJSONArray) then
    RaiseAssertionFailure(AVM, TopazMessage(tmJsonNodeRemoveExpectedAnArray));
  Index := SysIntArg(AArguments, 1);
  if (Index < 0) or (Index >= Node.Count) then
    RaiseAssertionFailure(AVM, TopazMessage(tmJsonNodeRemoveArrayIndexIsInvalid));
  TJSONArray(Node).Delete(Index);
  Result := True;
end;

function ResourceJsonRemove(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Kind: TTopazObjectKind;
begin
  Kind := AArguments[1].TargetType.Kind;
  if IsStringKind(Kind) then
    Result := ResourceJsonRemoveKey(AVM, AArguments, AResult)
  else if Kind in [okShortInt, okSmallInt, okLongInt, okInt64,
    okByte, okWord, okLongWord, okQWord] then
    Result := ResourceJsonRemoveIndex(AVM, AArguments, AResult)
  else begin
    RaiseAssertionFailure(AVM, TopazMessage(tmJsonNodeRemoveKeyMustBeA));
    Result := False;
  end;
end;

{ TResourceJsonDocumentType }

constructor TResourceJsonDocumentType.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;
  FVM := AVM;
  FCustomName := 'DOCUMENT';
  SourceName := 'Document';
end;

procedure TResourceJsonDocumentType.Setup;
var
  NodeType, StringType: TTopazXType;
begin
  inherited Setup;
  NodeType := VM.Modules[Hash('CORE.JSON')].Types[Hash('NODE')];
  StringType := VM.BasicTypeByKind(okUnicodeString);
  NativeMethod(Self, 'Parse', @ResourceJsonParse, Self, ['Text'], [StringType], 0, True);
  NativeMethod(Self, 'Clone', @ResourceJsonClone, Self, [], []);
  NativeMethod(Self, 'ToJson', @ResourceJsonToJson, StringType, [], []);
  NativeProperty(VM, Self, 'Root', NodeType, @ResourceJsonRoot, nil);
end;

procedure TResourceJsonDocumentType.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);
  AObject.TypData := TResourceJsonDocumentData.Create(AObject);
end;

procedure TResourceJsonDocumentType.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;
  inherited FinalizeObject(AObject);
end;

function TResourceJsonDocumentType.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

{ TResourceJsonNodeType }

constructor TResourceJsonNodeType.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;
  FVM := AVM;
  FCustomName := 'NODE';
  SourceName := 'Node';
end;

destructor TResourceJsonNodeType.Destroy;
begin
  FGetter.Free;
  inherited Destroy;
end;

procedure TResourceJsonNodeType.Setup;
var
  Proto: TTopazFunctionPrototype;
  StrType, IntType, FloatType, BoolType, KeysType, KindType: TTopazXType;
begin
  inherited Setup;
  StrType := VM.BasicTypeByKind(okUnicodeString);
  IntType := VM.BasicTypeByKind(okInt64);
  FloatType := VM.BasicTypeByKind(okDouble);
  BoolType := VM.BasicTypeByKind(okBoolean);
  KeysType := TTopazXType(VM.GetGlobalType(Hash('ARRAY(UNICODESTRING)')));
  KindType := VM.Modules[Hash('CORE.JSON')].Types[Hash('JSONKIND')];
  NativeProperty(VM, Self, 'Kind', KindType, @ResourceJsonKind, nil);
  NativeProperty(VM, Self, 'Count', IntType, @ResourceJsonCount, nil);
  NativeMethod(Self, 'Keys', @ResourceJsonKeys, KeysType, [], []);
  NativeMethod(Self, 'Contains', @ResourceJsonContains, BoolType, ['Key'], [StrType]);
  NativeMethod(Self, 'AsString', @ResourceJsonAsString, StrType, [], []);
  NativeMethod(Self, 'AsInteger', @ResourceJsonAsInteger, IntType, [], []);
  NativeMethod(Self, 'AsFloat', @ResourceJsonAsFloat, FloatType, [], []);
  NativeMethod(Self, 'AsBoolean', @ResourceJsonAsBoolean, BoolType, [], []);
  NativeMethod(Self, 'SetString', @ResourceJsonSetString, nil, ['Value'], [StrType]);
  NativeMethod(Self, 'SetInteger', @ResourceJsonSetInteger, nil, ['Value'], [IntType]);
  NativeMethod(Self, 'SetFloat', @ResourceJsonSetFloat, nil, ['Value'], [FloatType]);
  NativeMethod(Self, 'SetBoolean', @ResourceJsonSetBoolean, nil, ['Value'], [BoolType]);
  NativeMethod(Self, 'SetNull', @ResourceJsonSetNull, nil, [], []);
  NativeMethod(Self, 'Add', @ResourceJsonAdd, nil, ['Value'], [Self]);
  NativeMethod(Self, 'Add', @ResourceJsonAddKey, nil, ['Key', 'Value'], [StrType, Self]);
  NativeMethod(Self, 'Remove', @ResourceJsonRemove, nil, ['Key'], [VM.BasicTypeByKind(okAuto)]);

  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt, fpfMethod];
  Proto.ReturnXType := Self;
  Proto.AddParam('INDEX', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okAuto), prfConst));
  Proto.UpdateHash;
  FGetter := TTopazXFunctionInbuiltOverload.Create(@ResourceJsonIndex, 'Node[Index]');
  FGetter.Prototype := Proto;
end;

procedure TResourceJsonNodeType.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);
  AObject.TypData := TResourceJsonNodeData.Create(AObject);
end;

procedure TResourceJsonNodeType.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;
  inherited FinalizeObject(AObject);
end;

function TResourceJsonNodeType.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

function TResourceJsonNodeType.GetPropertyIndexer(ABase: TTopazXObject;
  AGetter: Boolean): TTopazXFunctionOverload;
begin
  if AGetter then
    Result := FGetter
  else
    Result := nil;
end;

procedure RegisterResourceComponents(AVM: TTopazVirtualMachineBase);
var
  VM: TTopazXVirtualMachine;
  Module: TTopazXModule;
  Document: TResourceJsonDocumentType;
  Node: TResourceJsonNodeType;
  Kind: TTopazXTypeEnum;
begin
  VM := TTopazXVirtualMachine(AVM);
  Module := VM.Modules[Hash('CORE.JSON')];
  Kind := TTopazXTypeEnum.Create('JsonKind');
  Kind.VM := VM;
  Kind.SourceName := 'JsonKind';
  Kind.Setup;
  Kind.AddValue('Unknown', Ord(jtUnknown));
  Kind.AddValue('Number', Ord(jtNumber));
  Kind.AddValue('String', Ord(jtString));
  Kind.AddValue('Boolean', Ord(jtBoolean));
  Kind.AddValue('Null', Ord(jtNull));
  Kind.AddValue('Array', Ord(jtArray));
  Kind.AddValue('Object', Ord(jtObject));
  Module.AddType(Kind);
  Document := TResourceJsonDocumentType.Create(VM);
  Node := TResourceJsonNodeType.Create(VM);
  Module.AddType(Document);
  Module.AddType(Node);
  Document.Setup;
  Node.Setup;
end;
