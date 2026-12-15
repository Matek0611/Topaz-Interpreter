{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

var
  TopazStrMap: TTopazXTypeMap = nil;
  TopazRegexMatches: TTopazXTypeArray = nil;

function RegexMatch(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Engine: TRegEx;
begin
  Result := True;
  AResult := TTopazXObject.New(TTopazXVirtualMachine(AVM), TTopazXType(
    AVM.GetGlobalType(TopazInbuiltBasicHashes[okBoolean])));

  Engine := TRegEx.Create(UnicodeString(AArguments[0].Data));
  try
    if Engine.Compile() then
      Boolean(AResult.Data^) := Engine.Match(UnicodeString(AArguments[1].Data));
  finally
    Engine.Free;
  end;
end;

function RegexSearch(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Engine: TRegEx;
  Subs: TRegExSubmatches;
  I, MatchGroup: SizeInt;
  CurrObj: TTopazXObject = nil;
begin
  Result := True;
  AResult := TTopazXObject.New(TTopazXVirtualMachine(AVM), TopazRegexMatches);

  Engine := TRegEx.Create(UnicodeString(AArguments[0].Data));
  try
    if not Engine.Compile() or not Engine.Submatch(UnicodeString(AArguments[1].Data), Subs) then
      exit;

    MatchGroup := -1;
    for I := Low(Subs) to High(Subs) do begin
      if MatchGroup <> Subs[I].Group then begin
        if Assigned(CurrObj) then
          TTopazXTypeArrayData(AResult.TypData).Add(CurrObj);

        MatchGroup := Subs[I].Group;
        CurrObj := TTopazXObject.New(TTopazXVirtualMachine(AVM), TopazStrMap);
      end;

      TTopazXTypeMapData(CurrObj.TypData).Element[TTopazXObject(NewText(AVM, Subs[I].Name))] :=
        TTopazXObject(NewText(AVM, Subs[I].Value));
    end;

    if Assigned(CurrObj) then
      TTopazXTypeArrayData(AResult.TypData).Add(CurrObj);
  finally
    Engine.Free;
  end;
end;

function RegexReplace(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Engine: TRegEx;
begin
  Result := True;
  AResult := TTopazXObject.New(TTopazXVirtualMachine(AVM), TTopazXType(
    AVM.GetGlobalType(TopazInbuiltBasicHashes[okUnicodeString])));

  Engine := TRegEx.Create(UnicodeString(AArguments[0].Data));
  try
    if Engine.Compile() then
      TTopazXTypeString(AResult.Typ).UpdateValueUnicode(AResult, Engine.Replace(
        UnicodeString(AArguments[1].Data), UnicodeString(AArguments[2].Data), PInt64(AArguments[3].Data)^));
  finally
    Engine.Free;
  end;
end;

procedure RegisterStdRegex(AVM: TTopazVirtualMachineBase);
var
  VM: TTopazXVirtualMachine absolute AVM;
  RXM: TTopazXModule;
  Func: TTopazXFunction;
  Ovrl: TTopazXFunctionInbuiltOverload;
  FuncProto: TTopazFunctionPrototype;
begin
  RXM := VM.Modules[Hash('CORE.REGEX')];

  VM.AddMapType('REGEXMATCH', TopazInbuiltBasicHashes[okUnicodeString],
    TopazInbuiltBasicHashes[okUnicodeString], Hash('CORE.REGEX'));
  TopazStrMap := TTopazXTypeMap(AVM.GetType(Hash('CORE.REGEX'), Hash('REGEXMATCH')));
  VM.AddArrayType('REGEXMATCHES', TopazStrMap.NameHash, Hash('CORE.REGEX'));
  TopazRegexMatches := TTopazXTypeArray(VM.GetType(Hash('CORE.REGEX'), Hash('REGEXMATCHES')));

  FuncProto := Default(TTopazFunctionPrototype);
  FuncProto.Flags := [fpfInbuilt];
  FuncProto.AddParam('PATTERN', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okUnicodeString), prfConst));
  FuncProto.AddParam('TEXT', TTopazFunctionPrototypeParamProperty.Create(VM.BasicTypeByKind(okUnicodeString),
    prfConst));
  FuncProto.ReturnXType := VM.BasicTypeByKind(okBoolean);
  FuncProto.UpdateHash;

  Func := TTopazXFunction.Create('MATCH');
  Ovrl := TTopazXFunctionInbuiltOverload.Create(@RegexMatch);
  Ovrl.Prototype := FuncProto;
  Func.Overloads.Add(Ovrl);
  RXM.AddVariable(Func);

  FuncProto.ReturnXType := TopazRegexMatches;
  FuncProto.UpdateHash;

  Func := TTopazXFunction.Create('SEARCH');
  Ovrl := TTopazXFunctionInbuiltOverload.Create(@RegexSearch);
  Ovrl.Prototype := FuncProto;
  Func.Overloads.Add(Ovrl);
  RXM.AddVariable(Func);

  FuncProto.ReturnXType := VM.BasicTypeByKind(okUnicodeString);
  FuncProto.AddParam('REPLACEMENT', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okUnicodeString), prfConst));
  FuncProto.AddParam('COUNT', TTopazFunctionPrototypeParamProperty.Create(VM.BasicTypeByKind(okInt64),
    prfConst, VM.CreateObjectLongInteger(0)));
  FuncProto.UpdateHash;

  Func := TTopazXFunction.Create('REPLACE');
  Ovrl := TTopazXFunctionInbuiltOverload.Create(@RegexReplace);
  Ovrl.Prototype := FuncProto;
  Func.Overloads.Add(Ovrl);
  RXM.AddVariable(Func);
end;
