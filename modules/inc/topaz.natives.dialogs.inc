{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

function DialogOptions(VM: TTopazXVirtualMachine;
  AObject: TTopazXObject): TTopazDialogOptions;
var
  Map: TTopazXTypeMapData;
  Value: TTopazXObject;
  Items: TTopazXTypeArrayData;
  Key, Name: UnicodeString;
  Seen: TTopazDialogStrings;
  I, J: SizeInt;
  Number: Int64;
  OwnerParent: Boolean;

  function Text(AValue: TTopazXObject): UnicodeString;
  begin
    if not Assigned(AValue) or not IsStringKind(AValue.TargetType.Kind) or
       not ObjStr(VM, AValue, Result) then
      raise EArgumentException.Create(
          TopazMessage(tmDialogOptionMustBeAString, [UTF8Encode(Key)]));
    if Pos(#0, Result) <> 0 then
      raise EArgumentException.Create(
          TopazMessage(tmDialogStringsMustNotContainNULCharacters));
  end;

  function Bool: Boolean;
  begin
    if (Value.TargetType.Kind <> okBoolean) or not ObjBool(VM, Value, Result) then
      raise EArgumentException.Create(
          TopazMessage(tmDialogOptionMustBeBoolean, [UTF8Encode(Key)]));
  end;

  function RealValue: Double;
  var
    Typ: TTopazXType;
  begin
    Typ := Value.TargetType;
    if not ((Typ is TTopazXTypeNatural) or (Typ is TTopazXTypeInteger) or
       (Typ is TTopazXTypeFloat) or (Typ is TTopazXTypeIntegerRange) or
       (Typ is TTopazXTypeFloatRange)) or
       not ObjDbl(VM, Value, Result) then
      raise EArgumentException.Create(
          TopazMessage(tmDialogOptionMustBeNumeric, [UTF8Encode(Key)]));
    if IsNan(Result) or IsInfinite(Result) then
      raise EArgumentException.Create(TopazMessage(tmDialogNumbersMustBeFinite));
  end;

  function IntegerValue(AMin, AMax: Int64): Int64;
  var
    N: Double;
  begin
    N := RealValue;
    if (N < AMin) or (N > AMax) or (Frac(N) <> 0) then
      raise EArgumentException.Create(
          TopazMessage(tmDialogOptionMustBeAnIntegerIn, [UTF8Encode(Key)]));
    Result := Round(N);
  end;

begin
  Result := TTopazDialogOptions.Defaults;
  OwnerParent := False;
  if not Assigned(AObject) then
    exit;
  if not (AObject.TypData is TTopazXTypeMapData) then
    raise EArgumentException.Create(TopazMessage(tmDialogOptionsMustBeADictionary));
  Map := TTopazXTypeMapData(AObject.TypData);
  Seen := nil;
  for I := Low(Map.Entries) to High(Map.Entries) do begin
    if not Assigned(Map.Entries[I].Key) then
      continue;
    Key := Text(Map.Entries[I].Key);
    Name := TopazLowerCase(Key);
    for J := 0 to High(Seen) do
      if Seen[J] = Name then
        raise EArgumentException.Create(
            TopazMessage(tmDuplicateDialogOption, [UTF8Encode(Key)]));
    Insert(Name, Seen, Length(Seen));
    Value := Map.Entries[I].Value;
    if not Assigned(Value) then
      raise EArgumentException.Create(
          TopazMessage(tmMissingDialogOptionValue, [UTF8Encode(Key)]));
    case Name of
      'owner': begin
        if not (Value.TargetType is TTopazXTypeGUIWindow) or not Assigned(Value.Data) or
           not Assigned(PTopazXObject(Value.Data)[0]) then
          raise EArgumentException.Create(TopazMessage(tmOwnerMustBeAGUIWindow));
        Result.Owner := PTopazUIWindow(PTopazXObject(Value.Data)[0].Data);
        if not Assigned(Result.Owner) then
          raise EArgumentException.Create(
              TopazMessage(tmOwnerIsNoLongerAnInitializedWindow));
      end;
      'ownerparent': OwnerParent := Bool;
      'title': Result.Title := Text(Value);
      'text': Result.Text := Text(Value);
      'detail': Result.Detail := Text(Value);
      'path': Result.Path := Text(Value);
      'filter': Result.Filter := Text(Value);
      'defaultextension': Result.DefaultExtension := Text(Value);
      'multiple': Result.Multiple := Bool;
      'allowfallback': Result.AllowFallback := Bool;
      'color': begin
        Number := IntegerValue(0, $FFFFFFFF);
        Result.Color := TTopazUIColor(Number);
      end;
      'fontname': Result.FontName := Text(Value);
      'fontsize': Result.FontSize := RealValue;
      'bold': Result.Bold := Bool;
      'italic': Result.Italic := Bool;
      'buttons': begin
        if not (Value.TypData is TTopazXTypeArrayData) then
          raise EArgumentException.Create(TopazMessage(tmButtonsMustBeAnArrayOfStrings));
        Items := TTopazXTypeArrayData(Value.TypData);
        SetLength(Result.Buttons, Items.Size);
        for J := 0 to Items.Size - 1 do
          Result.Buttons[J] := Text(Items[J]);
      end;
      'defaultbutton': Result.DefaultButton := IntegerValue(0, 31);
      'cancelbutton': Result.CancelButton := IntegerValue(-1, 31);
      'copies': Result.Copies := IntegerValue(1, 9999);
      'frompage': Result.FromPage := IntegerValue(1, 65535);
      'topage': Result.ToPage := IntegerValue(1, 65535);
      else
        raise EArgumentException.Create(
            TopazMessage(tmUnknownDialogOption, [UTF8Encode(Key)]));
    end;
  end;
  if OwnerParent then begin
    if not Assigned(Result.Owner) then
      raise EArgumentException.Create(TopazMessage(tmOwnerParentRequiresAnOwnerWindow));
    Result.Owner := Result.Owner^.Parent;
    while Assigned(Result.Owner) and not Result.Owner^.Focusable and
      Assigned(Result.Owner^.Parent) do
      Result.Owner := Result.Owner^.Parent;
  end;
end;

function DialogResultObject(VM: TTopazXVirtualMachine;
  const AValue: TTopazDialogResult): TTopazXObject;
var
  Pairs, Paths: TTopazXObjectArray;
  PathArray, PathObject: TTopazXObject;
  I: SizeInt;

  procedure Put(const AKey: UnicodeString; AObject: TTopazXObject);
  var
    KeyObject: TTopazXObject;
  begin
    VM.GC.AddRoot(AObject);
    try
      Result.AddChild(AObject);
      KeyObject := TTopazXObject(VM.CreateObjectUnicode(AKey));
      Result.AddChild(KeyObject);
      Insert(KeyObject, Pairs, Length(Pairs));
      Insert(AObject, Pairs, Length(Pairs));
    finally
      VM.GC.RemoveRoot(AObject);
    end;
  end;

begin
  Result := TTopazXObject.New(VM, TTopazXType(VM.GetGlobalType(TopazGUIHashPropertyMap)));
  VM.GC.AddRoot(Result);
  try
    Pairs := nil;
    Put('Accepted', TTopazXObject(VM.CreateObjectBoolean(AValue.Accepted)));
    Put('Status', TTopazXObject(NewText(VM, AValue.Status)));
    if Length(AValue.Paths) > 0 then
      Put('Path', TTopazXObject(NewText(VM, AValue.Paths[0])))
    else
      Put('Path', TTopazXObject(VM.CreateObjectUnicode('')));
    PathArray := TTopazXObject.New(VM, TTopazXType(VM.GetGlobalType(TopazGUIHashStringArray)));
    Put('Paths', PathArray);
    SetLength(Paths, Length(AValue.Paths));
    for I := 0 to High(AValue.Paths) do begin
      PathObject := TTopazXObject(NewText(VM, AValue.Paths[I]));
      PathArray.AddChild(PathObject);
      Paths[I] := PathObject;
    end;
    TTopazXTypeArray(PathArray.Typ).SetObjectItems(PathArray, Paths);
    Put('Color', TTopazXObject(NewInteger(VM, Int64(AValue.Color))));
    Put('FontName', TTopazXObject(NewText(VM, AValue.FontName)));
    Put('FontSize', TTopazXObject(NewDouble(VM, AValue.FontSize)));
    Put('Bold', TTopazXObject(VM.CreateObjectBoolean(AValue.Bold)));
    Put('Italic', TTopazXObject(VM.CreateObjectBoolean(AValue.Italic)));
    Put('Button', TTopazXObject(NewInteger(VM, AValue.Button)));
    Put('Printer', TTopazXObject(NewText(VM, AValue.Printer)));
    Put('Copies', TTopazXObject(NewInteger(VM, AValue.Copies)));
    Put('FromPage', TTopazXObject(NewInteger(VM, AValue.FromPage)));
    Put('ToPage', TTopazXObject(NewInteger(VM, AValue.ToPage)));
    TTopazXTypeMap(Result.Typ).SetObjectItems(Result, Pairs);
  finally
    VM.GC.RemoveRoot(Result);
  end;
end;

function RunDialog(AVM: TTopazVirtualMachineBase;
  const AArguments: TTopazXObjectArray; AKind: TTopazDialogKind;
  const AName: UnicodeString; var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  OptionsObject: TTopazXObject;
  Options: TTopazDialogOptions;
  Value: TTopazDialogResult;
begin
  OptionsObject := nil;
  if Length(AArguments) > 0 then
    OptionsObject := AArguments[0];
  if Assigned(OptionsObject) then
    VM.GC.AddRoot(OptionsObject);
  try
    try
      Options := DialogOptions(VM, OptionsObject);
      Value := TopazShowDialog(AKind, Options);
      AResult := DialogResultObject(VM, Value);
    except
      on E: Exception do
        raise ETopazRuntimeError.Create(recFunctionCall,
          ['Core.Dialogs.' + AName, E.ClassName, E.Message]);
    end;
  finally
    if Assigned(OptionsObject) then
      VM.GC.RemoveRoot(OptionsObject);
  end;
  Result := True;
end;

function Dialog_OpenFile(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := RunDialog(AVM, AArguments, dkOpenFile, 'OpenFile', AResult);
end;

function Dialog_SaveFile(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := RunDialog(AVM, AArguments, dkSaveFile, 'SaveFile', AResult);
end;

function Dialog_OpenFolder(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := RunDialog(AVM, AArguments, dkOpenFolder, 'OpenFolder', AResult);
end;

function Dialog_SaveFolder(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := RunDialog(AVM, AArguments, dkSaveFolder, 'SaveFolder', AResult);
end;

function Dialog_Print(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := RunDialog(AVM, AArguments, dkPrint, 'Print', AResult);
end;

function Dialog_Authenticate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := RunDialog(AVM, AArguments, dkAuthenticate, 'Authenticate', AResult);
end;

function Dialog_Color(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := RunDialog(AVM, AArguments, dkColor, 'Color', AResult);
end;

function Dialog_Task(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := RunDialog(AVM, AArguments, dkTask, 'Task', AResult);
end;

function Dialog_Font(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := RunDialog(AVM, AArguments, dkFont, 'Font', AResult);
end;

procedure RegisterStdDialogs(AVM: TTopazVirtualMachineBase);
const
  Names: array[TTopazDialogKind] of UnicodeString = ('OPENFILE', 'SAVEFILE',
    'OPENFOLDER', 'SAVEFOLDER', 'PRINT', 'AUTHENTICATE', 'COLOR', 'TASK', 'FONT');
  Codes: array[TTopazDialogKind] of TTopazXFunctionOverloadCodePtr = (
    @Dialog_OpenFile, @Dialog_SaveFile, @Dialog_OpenFolder, @Dialog_SaveFolder,
    @Dialog_Print, @Dialog_Authenticate, @Dialog_Color, @Dialog_Task, @Dialog_Font);
var
  VM: TTopazXVirtualMachine absolute AVM;
  DialogModule: TTopazXModule;
  Kind: TTopazDialogKind;
  Func: TTopazXFunction;
  Overload: TTopazXFunctionInbuiltOverload;
  Proto: TTopazFunctionPrototype;
  MapType: TTopazXType;
  N: Integer;
begin
  DialogModule := VM.Modules[Hash('CORE.DIALOGS')];
  MapType := TTopazXType(VM.GetGlobalType(TopazGUIHashPropertyMap));
  for Kind := Low(TTopazDialogKind) to High(TTopazDialogKind) do begin
    Func := TTopazXFunction.Create(Names[Kind]);
    for N := 0 to 1 do begin
      Proto := Default(TTopazFunctionPrototype);
      Proto.Flags := [fpfInbuilt];
      Proto.ReturnXType := MapType;
      if N = 1 then
        Proto.AddParam('OPTIONS', TTopazFunctionPrototypeParamProperty.Create(
          VM.BasicTypeByKind(okAuto), prfConst));
      Proto.UpdateHash;
      Overload := TTopazXFunctionInbuiltOverload.Create(Codes[Kind], Names[Kind]);
      Overload.Prototype := Proto;
      Func.Overloads.Add(Overload);
    end;
    DialogModule.AddVariable(Func);
  end;
end;
