{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

procedure RaiseAssertionFailure(AVM: TTopazVirtualMachineBase;
  const AMessage: UnicodeString);
var
  VM: TTopazXVirtualMachine absolute AVM;
  ExceptionType: TTopazXTypeComponent;
  ExceptionObject, MessageObject: TTopazXObject;
  MessageIndex: SizeInt;
begin
  ExceptionType := TTopazXTypeComponent(VM.GetGlobalType(Hash('ERUNTIMEEXCEPTION')));
  ExceptionObject := TTopazXObject.New(VM, ExceptionType);
  MessageIndex := ExceptionType.Fields.GetFieldIndex(Hash('MESSAGE'));
  MessageObject := TTopazXTypeString(VM.GetGlobalType(
    TopazInbuiltBasicHashes[okUnicodeString])).CreateObjectUnicode(AMessage);
  MessageObject.Collector := VM.GC;
  PTopazXObject(ExceptionObject.Data)[MessageIndex] := MessageObject;
  ExceptionObject.AddChild(MessageObject);
  raise ETopazRaisedException.Create(ExceptionObject, AMessage);
end;

function XAssert(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  if not TTopazXTypeBoolean(AArguments[0].Typ).AsBoolean(AArguments[0]) then
    RaiseAssertionFailure(AVM, UnicodeString(AArguments[1].Data));
end;

function XAssertFalse(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  if TTopazXTypeBoolean(AArguments[0].Typ).AsBoolean(AArguments[0]) then
    RaiseAssertionFailure(AVM, UnicodeString(AArguments[1].Data));
end;

procedure RegisterStdDiagnostics(AVM: TTopazVirtualMachineBase);
var
  VM: TTopazXVirtualMachine absolute AVM;
  DiagnosticsModule: TTopazXModule;
  Func: TTopazXFunction;
  Overload: TTopazXFunctionInbuiltOverload;
  FuncProto: TTopazFunctionPrototype;

  procedure AddAssertion(AName: UnicodeString;
    ACode: TTopazXFunctionOverloadCodePtr);
  begin
    Func := TTopazXFunction.Create(AName);
    Overload := TTopazXFunctionInbuiltOverload.Create(ACode, AName);
    Overload.Prototype := FuncProto;
    Func.Overloads.Add(Overload);
    DiagnosticsModule.AddVariable(Func);
  end;

begin
  DiagnosticsModule := VM.Modules[Hash('CORE.DIAGNOSTICS')];

  FuncProto := Default(TTopazFunctionPrototype);
  FuncProto.Flags := [fpfInbuilt];
  FuncProto.AddParam('CONDITION', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okBoolean), prfConst));
  FuncProto.AddParam('MESSAGE', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okUnicodeString), prfConst,
    VM.CreateObjectUnicode('Assertion failed.')));
  FuncProto.UpdateHash;

  AddAssertion('ASSERT', @XAssert);
  AddAssertion('ASSERTTRUE', @XAssert);
  AddAssertion('ASSERTFALSE', @XAssertFalse);
end;
