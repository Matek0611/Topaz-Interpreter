{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Native Elements
}

unit Topaz.ByteCode.Natives;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Character, Math, TypInfo, StrUtils,
  {$if defined(Windows)}
  Windows, Registry, Signals,
  {$elseif defined(Unix)}
  BaseUnix, {$ifdef Darwin} MacOSAll, {$endif}
  {$endif}
  Topaz.SourceUtils, Topaz.FastContainers, Topaz.Regex, Topaz.ErrorCodes,
  Topaz.ByteCode.Types;

procedure RegisterStdSystem(AVM: TTopazVirtualMachineBase);
procedure RegisterStdIO(AVM: TTopazVirtualMachineBase);
procedure RegisterStdTypes(AVM: TTopazVirtualMachineBase);
procedure RegisterStdMath(AVM: TTopazVirtualMachineBase);
procedure RegisterStdGPU(AVM: TTopazVirtualMachineBase);
procedure RegisterStdRegex(AVM: TTopazVirtualMachineBase);
procedure RegisterStdGUI(AVM: TTopazVirtualMachineBase);
procedure RegisterStdDialogs(AVM: TTopazVirtualMachineBase);
procedure RegisterStdDiagnostics(AVM: TTopazVirtualMachineBase);
procedure RegisterStdReflection(AVM: TTopazVirtualMachineBase);
procedure RegisterStdText(AVM: TTopazVirtualMachineBase);
procedure RegisterStdFiles(AVM: TTopazVirtualMachineBase);
procedure RegisterStdOS(AVM: TTopazVirtualMachineBase);
procedure RegisterStdLanguage(AVM: TTopazVirtualMachineBase);
procedure RegisterStdNet(AVM: TTopazVirtualMachineBase);
procedure RegisterStdHTTP(AVM: TTopazVirtualMachineBase);
procedure RegisterStdJSON(AVM: TTopazVirtualMachineBase);
procedure RegisterStdLocalization(AVM: TTopazVirtualMachineBase);
procedure RegisterStdEncoding(AVM: TTopazVirtualMachineBase);
procedure RegisterStdCrypto(AVM: TTopazVirtualMachineBase);
procedure RegisterStdDateTime(AVM: TTopazVirtualMachineBase);
procedure RegisterStdStorage(AVM: TTopazVirtualMachineBase);

procedure RegisterComposedNatives(AVM: TTopazVirtualMachineBase);
function CreateArrayOperations(AVM: TTopazVirtualMachineBase;
  AArrayType: Pointer): Pointer;

implementation

uses Topaz.ByteCode.Interpreter, Topaz.ByteCode.Emitter, Topaz.ByteCode.GC, Topaz.NativesAPI,
  Topaz.Parser.Common, Topaz.UI, Topaz.Dialogs, base64, Process, DateUtils, md5, sha1, fpjson, jsonparser, fphttpclient, opensslsockets, fphttpserver, httpdefs, syncobjs, sockets, Topaz.Structure,
  Topaz.SystemInfo, Topaz.Value.Primitives, Topaz.Streams, Topaz.LSP,
  Topaz.LSP.Protocol, Topaz.LSP.Rpc, Topaz.LSP.Client;

{$i inc/topaz.natives.components.inc}

type
  TXFuncs = array of specialize TTopazPairElement<UnicodeString, TTopazXFunctionOverloadCodePtr>;

var
  TopazGUIHashModule, TopazGUIHashColor, TopazGUIHashPropertyMap,
    TopazGUIHashStringArray, TopazGUIHashHandle, TopazGUIHashEvents,
    TopazGUIHashCanvas, TopazGUIHashRoot: UInt32;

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

function XDefer(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TThread.Yield;
end;

function XSleep(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TThread.Sleep(UInt32(AArguments[0].Data^));
end;

{$if defined(Windows)}
var
  TicksFrequency: Int64 = 0;
  TicksBase: QWord = 0;
  TicksCounterBase: Int64 = 0;

function TopazPreciseTicks: QWord;
var
  Counter: Int64;
begin
  if TicksFrequency = 0 then begin
    if not QueryPerformanceFrequency(TicksFrequency) or (TicksFrequency <= 0) then begin
      TicksFrequency := -1;
    end else begin
      QueryPerformanceCounter(TicksCounterBase);
      TicksBase := GetTickCount64;
    end;
  end;
  if TicksFrequency < 0 then exit(GetTickCount64);
  QueryPerformanceCounter(Counter);
  Result := TicksBase + QWord(((Counter - TicksCounterBase) * 1000) div TicksFrequency);
end;
{$endif}

function XTicks(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject.New(TTopazXVirtualMachine(AVM), TTopazXType(AVM.GetGlobalType(TopazInbuiltBasicHashes[{$ifdef CPU64}okQWord{$else}okLongWord{$endif}])));
  {$if defined(Windows)}
  {$ifdef CPU64}QWord{$else}LongWord{$endif}(AResult.Data^) := {$ifdef CPU64}TopazPreciseTicks{$else}LongWord(TopazPreciseTicks){$endif};
  {$else}
  {$ifdef CPU64}QWord{$else}LongWord{$endif}(AResult.Data^) := {$ifdef CPU64}GetTickCount64{$else}GetTickCount{$endif};
  {$endif}
end;

{$if defined(Windows)}

var
  OSTimeFrequency: Int64 = 0;

function OSMonoTime: Int64; inline;
var
  Counter: Int64 = 0;
begin
  QueryPerformanceCounter(Counter);
  Result := (Counter div OSTimeFrequency) * 1000000000 +
    ((Counter mod OSTimeFrequency) * 1000000000) div OSTimeFrequency;
end;

{$elseif defined(Darwin)}

type
  mach_timebase_info_data_t = record
    numer: UInt32;
    denom: UInt32;
  end;

function mach_timebase_info(out info: mach_timebase_info_data_t): cint; cdecl; external 'c';
function mach_absolute_time: UInt64; cdecl; external 'c';

function OSMonoTime: Int64;
var
  info: mach_timebase_info_data_t;
begin
  mach_timebase_info(info);
  Result := Int64(mach_absolute_time * info.numer div info.denom);
end;

{$elseif defined(UNIX)}

const
  CLOCK_MONOTONIC = {$ifdef Darwin}6{$else}1{$endif};

function clock_gettime(clk_id: LongInt; tp: ptimespec): LongInt; cdecl; external 'c';

function OSMonoTime: Int64; inline;
var
  ts: timespec;
begin
  clock_gettime(CLOCK_MONOTONIC, @ts);
  Result := ts.tv_sec * 1000000000 + ts.tv_nsec;
end;

{$else}

function OSMonoTime: Int64; inline;
begin
  Result := GetTickCount64;
end;

{$endif}

function XMonoTime(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject.New(TTopazXVirtualMachine(AVM), TTopazXType(AVM.GetGlobalType(TopazInbuiltBasicHashes[okInt64])));
  Int64(AResult.Data^) := OSMonoTime;
end;

threadvar
  XMonoTimerValue: Int64;

function XResetMonoTimer(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  XMonoTimerValue := OSMonoTime;
end;

function XCheckMonoTimer(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject.New(TTopazXVirtualMachine(AVM), TTopazXType(AVM.GetGlobalType(TopazInbuiltBasicHashes[okInt64])));
  Int64(AResult.Data^) := OSMonoTime - XMonoTimerValue;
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

function TextArg(const AArgs: TTopazXObjectArray; AIndex: SizeInt): UnicodeString;
begin
  Result := '';
  if not Assigned(AArgs[AIndex]) or not Assigned(AArgs[AIndex].Data) then
    exit;
  case AArgs[AIndex].TargetType.CurrentKind of
    okChar: Result := UnicodeString(PChar(AArgs[AIndex].Data)^);
    okWideChar: Result := UnicodeString(PWideChar(AArgs[AIndex].Data)^);
    okAnsiString: Result := UTF8Decode(AnsiString(AArgs[AIndex].Data));
    okRawByteString: Result := UTF8Decode(RawByteString(AArgs[AIndex].Data));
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
  Result := TTopazXObject(TTopazXVirtualMachine(AVM).CreateObjectUnicode(AValue));
end;

function TextLength(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := TTopazXObject(TTopazXVirtualMachine(AVM).CreateObjectLongInteger(Length(TextArg(AArguments, 0))));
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
  AResult := TTopazXObject(TTopazXVirtualMachine(AVM).CreateObjectLongInteger(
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
  if (Index >= 0) and (Index < Length(S)) then Code := Ord(S[Index + 1]);
  AResult := TTopazXObject(TTopazXVirtualMachine(AVM).CreateObjectLongInteger(Code));
  Result := True;
end;

function TextFromCharCode(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := TextResult(AVM, UnicodeString(System.WideChar(TextInt(AArguments, 0) and $FFFF)));
  Result := True;
end;

type
  TTextScanSpec = record
    Source, Keywords, Types, LineComment, Quotes: UnicodeString;
    HashKind: SizeInt;
    CaseSensitive: Boolean;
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

  procedure Split(const AText: UnicodeString; ASeparator: System.WideChar; out AParts: array of UnicodeString; AMax: SizeInt);
  var
    P, From, N: SizeInt;
  begin
    N := 0;
    From := 1;
    for P := 1 to Length(AText) + 1 do
      if (P > Length(AText)) or (AText[P] = ASeparator) then begin
        if N < AMax then AParts[N] := Copy(AText, From, P - From);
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
  SetLength(Fields, 7);
  Split(ASpec, #30, Fields, 7);
  TextScanCache.Keywords := Fields[0];
  TextScanCache.Types := Fields[1];
  TextScanCache.LineComment := Fields[2];
  TextScanCache.Quotes := Fields[3];
  TextScanCache.HashKind := StrToIntDef(string(Fields[4]), 0);
  TextScanCache.CaseSensitive := Fields[5] = '1';
  Blocks := Fields[6];
  SetLength(TextScanCache.BlockStarts, 0);
  SetLength(TextScanCache.BlockEnds, 0);
  SetLength(TextScanCache.BlockKinds, 0);
  Start := 1;
  for I := 1 to Length(Blocks) + 1 do
    if (I > Length(Blocks)) or (Blocks[I] = #29) then begin
      Item := Copy(Blocks, Start, I - Start);
      Start := I + 1;
      if Item = '' then continue;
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
  State, I, Size, B, Found, Start, Close, Kind, Count, Delta: SizeInt;
  C, D: System.WideChar;
  Spans: array of SizeInt;
  Cache: ^TTextScanSpec;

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
      if I > Size then I := Size;
      AddSpan(Start, I, 2);
      continue;
    end;
    if (C = '#') and (Cache^.HashKind > 0) then begin
      Start := I;
      Inc(I);
      while (I < Size) and TextScanWordChar(Line[I + 1]) do Inc(I);
      AddSpan(Start, I, Cache^.HashKind);
      continue;
    end;
    if (C >= '0') and (C <= '9') then begin
      Start := I;
      while (I < Size) and (TextScanWordChar(Line[I + 1]) or (Line[I + 1] = '.')) do Inc(I);
      AddSpan(Start, I, 4);
      continue;
    end;
    if TextScanWordChar(C) then begin
      Start := I;
      while (I < Size) and TextScanWordChar(Line[I + 1]) do Inc(I);
      Word := Copy(Line, Start + 1, I - Start);
      if not Cache^.CaseSensitive then
        Word := UnicodeLowerCase(Word);
      Word := ' ' + Word + ' ';
      Kind := 0;
      if Pos(Word, Cache^.Keywords) > 0 then Kind := 1
      else if Pos(Word, Cache^.Types) > 0 then Kind := 5;
      if Kind > 0 then AddSpan(Start, I, Kind);
      continue;
    end;
    Inc(I);
  end;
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
        Data.Add(TTopazXObject(VM.CreateObjectUnicode(Copy(Cleaned, Start, I - Start))));
        Start := I + 1;
      end;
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
    if I > 0 then Joined := Joined + Separator;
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
      if not Assigned(Item) or not Assigned(Item.Data) then continue;
      Line := UnicodeString(Item.Data);
      I := 1;
      while I <= Length(Line) do begin
        if TextScanWordChar(Line[I]) and not ((Line[I] >= '0') and (Line[I] <= '9')) then begin
          Start := I;
          while (I <= Length(Line)) and TextScanWordChar(Line[I]) do Inc(I);
          if (I - Start > 2) and (List.Count < 500) then List.Add(string(Copy(Line, Start, I - Start)));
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

function TextIndent(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
  N: SizeInt;
begin
  Text := TextArg(AArguments, 0);
  N := 0;
  while (N < Length(Text)) and (Text[N + 1] = ' ') do Inc(N);
  if N = Length(Text) then N := -1;
  AResult := TTopazXObject(TTopazXVirtualMachine(AVM).CreateObjectLongInteger(N));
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
  Add('FROMCHARCODE', @TextFromCharCode, ['CODE'], [I], S);
  Add('SCANCODE', @TextScanCode, ['LINE', 'STATE', 'SPEC'], [S, I, S], S);
  Add('SPLITLINES', @TextSplitLines, ['TEXT'], [S], TTopazXType(VM.GetGlobalType(Hash('ARRAY(UNICODESTRING)'))));
  Add('INDENT', @TextIndent, ['LINE'], [S], I);
  Add('JOINRANGE', @TextJoinRange, ['ITEMS', 'FROM', 'COUNT', 'MAXCHARS'], [TTopazXType(VM.GetGlobalType(Hash('ARRAY(UNICODESTRING)'))), I, I, I], S);
  Add('WORDBLOB', @TextWordBlob, ['ITEMS', 'FROM', 'TO'], [TTopazXType(VM.GetGlobalType(Hash('ARRAY(UNICODESTRING)'))), I, I], S);
  Add('JOINLINES', @TextJoinLines, ['ITEMS', 'SEPARATOR'], [TTopazXType(VM.GetGlobalType(Hash('ARRAY(UNICODESTRING)'))), S], S);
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

procedure RegisterStdSystem(AVM: TTopazVirtualMachineBase);
var
  vm: TTopazXVirtualMachine absolute AVM;
  sysm: TTopazXModule;
  typ: TTopazXType;
  grec: TTopazXTypeRecord;
  fvar: TTopazXFunction;
  fov: TTopazXFunctionOverload;
  fproto: TTopazFunctionPrototype;

  procedure AddHandleType; inline;
  begin
    typ := {$ifdef Windows}TTopazXTypeNatural{$else}TTopazXTypeInteger{$endif}.Create({$ifdef CPU64}tnsLong{$else}tnsNormal{$endif});
    typ.CustomName := 'HANDLE';
    sysm.AddType(typ);
  end;

  procedure AddUUIDType; inline;
  begin
    grec := TTopazXTypeRecord.Create('UUID', True);
    grec.AddField(TTopazXTypeRecordField.Create(Hash('RAW'), vm.GlobalTypes[TopazInbuiltBasicHashes[okByte]], 16));
    grec.AddField(TTopazXTypeRecordField.Create(Hash('DATA'), [
      TTopazXTypeRecordField.Create(Hash('DATA1'), vm.GlobalTypes[TopazInbuiltBasicHashes[okLongWord]]),
      TTopazXTypeRecordField.Create(Hash('DATA2'), vm.GlobalTypes[TopazInbuiltBasicHashes[okWord]]),
      TTopazXTypeRecordField.Create(Hash('DATA3'), vm.GlobalTypes[TopazInbuiltBasicHashes[okWord]]),
      TTopazXTypeRecordField.Create(Hash('DATA4'), vm.GlobalTypes[TopazInbuiltBasicHashes[okByte]], 8)
    ], False));
    grec.AddField(TTopazXTypeRecordField.Create(Hash('RFC4122'), [
      TTopazXTypeRecordField.Create(Hash('TIME_LOW'), vm.GlobalTypes[TopazInbuiltBasicHashes[okLongWord]]),
      TTopazXTypeRecordField.Create(Hash('TIME_MID'), vm.GlobalTypes[TopazInbuiltBasicHashes[okWord]]),
      TTopazXTypeRecordField.Create(Hash('TIME_HI_AND_VERSION'), vm.GlobalTypes[TopazInbuiltBasicHashes[okWord]]),
      TTopazXTypeRecordField.Create(Hash('CLOCK_SEQ_HI_AND_RESERVED'), vm.GlobalTypes[TopazInbuiltBasicHashes[okByte]]),
      TTopazXTypeRecordField.Create(Hash('CLOCK_SEQ_LOW'), vm.GlobalTypes[TopazInbuiltBasicHashes[okByte]]),
      TTopazXTypeRecordField.Create(Hash('NODE'), vm.GlobalTypes[TopazInbuiltBasicHashes[okByte]], 6)
    ], False));
    sysm.AddType(grec);
  end;

  procedure AddThreadFuncs; inline;
  begin
    fvar := TTopazXFunction.Create('DEFER');
    fov := TTopazXFunctionInbuiltOverload.Create(@XDefer);
    fproto := Default(TTopazFunctionPrototype);
    fproto.Flags := [fpfInbuilt];
    fov.Prototype := fproto;
    fvar.Overloads.Add(fov);
    sysm.AddVariable(fvar);

    fvar := TTopazXFunction.Create('TICKS');
    fov := TTopazXFunctionInbuiltOverload.Create(@XTicks);
    fproto.ReturnXType := vm.GlobalTypes[TopazInbuiltBasicHashes[{$ifdef CPU64}okQWord{$else}okLongWord{$endif}]];
    fov.Prototype := fproto;
    fvar.Overloads.Add(fov);
    sysm.AddVariable(fvar);

    fvar := TTopazXFunction.Create('SLEEP');
    fov := TTopazXFunctionInbuiltOverload.Create(@XSleep);
    fproto.ReturnXType := nil;
    fproto.AddParam('DURATION', TTopazFunctionPrototypeParamProperty.Create(vm.GlobalTypes[TopazInbuiltBasicHashes[okLongWord]], prfConst));
    fov.Prototype := fproto;
    fvar.Overloads.Add(fov);
    sysm.AddVariable(fvar);
  end;

  procedure AddTimeFuncs; inline;
  begin
    fproto := Default(TTopazFunctionPrototype);
    fproto.Flags := [fpfInbuilt];

    fvar := TTopazXFunction.Create('RESETMONOTIMER');
    fov := TTopazXFunctionInbuiltOverload.Create(@XResetMonoTimer);
    fov.Prototype := fproto;
    fvar.Overloads.Add(fov);
    sysm.AddVariable(fvar);

    fvar := TTopazXFunction.Create('MONOTIME');
    fov := TTopazXFunctionInbuiltOverload.Create(@XMonoTime);
    fproto.ReturnXType := vm.GlobalTypes[TopazInbuiltBasicHashes[okInt64]];
    fov.Prototype := fproto;
    fvar.Overloads.Add(fov);
    sysm.AddVariable(fvar);

    fvar := TTopazXFunction.Create('CHECKMONOTIMER');
    fov := TTopazXFunctionInbuiltOverload.Create(@XCheckMonoTimer);
    fov.Prototype := fproto;
    fvar.Overloads.Add(fov);
    sysm.AddVariable(fvar);
  end;

begin
  sysm := vm.Modules[Hash('SYSTEM')];

  AddHandleType;
  AddUUIDType;

  AddThreadFuncs;
  AddTimeFuncs;
end;

function XPrint(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  I: SizeInt;
  Txt: UnicodeString = '';
  Seen: TTopazXObjectArray = nil;
begin
  Result := True;

  for I := Low(AArguments) to High(AArguments) do
    Txt += AArguments[I].AsString(Seen);

  ConsoleWriteFast(Txt);
end;

function XPrintLine(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  I: SizeInt;
  Txt: UnicodeString = '';
  Seen: TTopazXObjectArray = nil;
begin
  Result := True;

  for I := Low(AArguments) to High(AArguments) do
    Txt += AArguments[I].AsString(Seen);

  ConsoleWriteFast(Txt + LineEnding);
end;

function XScan(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  C: System.WideChar = #0;
begin
  Result := True;

  try
    C := ConsoleReadChar;
  except
    Result := False;
    raise;
  end;

  AResult := TTopazXObject(AVM.CreateObjectWideChar(C));
end;

function XScanLine(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Txt: UnicodeString = '';
begin
  Result := True;

  try
    Txt := ConsoleReadLine;
  except
    Result := False;
    raise;
  end;

  AResult := TTopazXObject(AVM.CreateObjectUnicode(Txt));
end;

procedure RegisterStdIO(AVM: TTopazVirtualMachineBase);
var
  vm: TTopazXVirtualMachine absolute AVM;
  fvar: TTopazXFunction;
  fov: TTopazXFunctionOverload;
  fproto: TTopazFunctionPrototype;

  procedure AddPrintFuncs; inline;
  begin
    fvar := TTopazXFunction.Create('PRINT');
    fov := TTopazXFunctionInbuiltOverload.Create(@XPrint);
    fproto := Default(TTopazFunctionPrototype);
    fproto.Flags := [fpfInbuilt, fpfVariadic];
    fov.Prototype := fproto;
    fvar.Overloads.Add(fov);
    vm.AddGlobalVariable(fvar);

    fvar := TTopazXFunction.Create('PRINTLINE');
    fov := TTopazXFunctionInbuiltOverload.Create(@XPrintLine);
    fov.Prototype := fproto;
    fvar.Overloads.Add(fov);
    vm.AddGlobalVariable(fvar);
  end;

  procedure AddScanFuncs; inline;
  begin
    fvar := TTopazXFunction.Create('SCAN');
    fov := TTopazXFunctionInbuiltOverload.Create(@XScan);
    fproto := Default(TTopazFunctionPrototype);
    fproto.Flags := [fpfInbuilt];
    fproto.ReturnXType := vm.GetGlobalType(TopazInbuiltBasicHashes[okWideChar]);
    fov.Prototype := fproto;
    fvar.Overloads.Add(fov);
    vm.AddGlobalVariable(fvar);

    fvar := TTopazXFunction.Create('SCANLINE');
    fov := TTopazXFunctionInbuiltOverload.Create(@XScanLine);
    fproto.ReturnXType := vm.GetGlobalType(TopazInbuiltBasicHashes[okUnicodeString]);
    fov.Prototype := fproto;
    fvar.Overloads.Add(fov);
    vm.AddGlobalVariable(fvar);
  end;

begin
  if not Assigned(vm) then
    exit;

  AddPrintFuncs;
  AddScanFuncs;
end;

procedure RegisterStdTypes(AVM: TTopazVirtualMachineBase);
var
  VM: TTopazXVirtualMachine absolute AVM;
begin
  VM.AddArrayType('BYTES', TopazInbuiltBasicHashes[okByte]);
  TTopazXType(VM.GetGlobalType(Hash('BYTES'))).SourceName := 'Bytes';
  VM.AddMapType('', TopazInbuiltBasicHashes[okAuto], TopazInbuiltBasicHashes[okAuto]);
  VM.AddAliasType('AUTOMAP', TopazBasicHashAutoMap);
  VM.AddMapType('', TopazInbuiltBasicHashes[okUnicodeString], TopazInbuiltBasicHashes[okAuto]);
  VM.AddAliasType('!MAPARGS', TopazBasicHashMapArgs);
  VM.AddArrayType('', TopazInbuiltBasicHashes[okAuto]);
  VM.AddMapType('', TopazInbuiltBasicHashes[okUnicodeString], TopazInbuiltBasicHashes[okUnicodeString]);
end;

function MathSin(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(Sin(N)));
end;

function MathCos(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(Cos(N)));
end;

function MathTan(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(Tan(N)));
end;

function MathCot(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(Cotan(N)));
end;

function MathSec(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(Sec(N)));
end;

function MathCsc(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(Csc(N)));
end;

function MathCrd(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(2 * Sin(N * 0.5)));
end;

function MathVers(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(1 - Cos(N)));
end;

function MathHav(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(Sin(N * 0.5) ** 2));
end;

function MathCovers(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(1 - Sin(N)));
end;

function MathExsec(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(Sec(N) - 1));
end;

function MathSinc(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(IfThen(N = 0, 1, Sin(N) / N)));
end;

function MathSinh(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(SinH(N)));
end;

function MathCosh(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(CosH(N)));
end;

function MathTanh(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(TanH(N)));
end;

function MathCoth(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(1 / TanH(N)));
end;

function MathSech(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(1 / CosH(N)));
end;

function MathCsch(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(Csc(N)));
end;

function MathHCrd(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(2 * Sin(N * 0.5)));
end;

function MathHVers(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(CosH(N) - 1));
end;

function MathHHav(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(SinH(N * 0.5) ** 2));
end;

function MathHCovers(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(1 - SinH(N)));
end;

function MathExsech(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat((1 / CosH(N)) - 1));
end;

function MathSinhc(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(IfThen(N = 0, 1, SinH(N) / N)));
end;

function MathArcSin(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(ArcSin(N)));
end;

function MathArcCos(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(ArcCos(N)));
end;

function MathArcTan(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(ArcTan(N)));
end;

function MathArcCot(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(Pi / 2 - ArcTan(N)));
end;

function MathArcSec(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(ArcCos(1 / N)));
end;

function MathArcCsc(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(ArcSin(1 / N)));
end;

function MathArcCrd(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(2 * ArcSin(N * 0.5)));
end;

function MathArcVers(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(ArcCos(1 - N)));
end;

function MathArcHav(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(2 * ArcSin(N ** 0.5)));
end;

function MathArcCovers(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(ArcSin(1 - N)));
end;

function MathArcExsec(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(ArcCos(1 / (1 + N))));
end;

function MathArcSinc(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(IfThen(N = 0, 1, ArcSin(N) / N)));
end;

function MathArSinh(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(ArSinH(N)));
end;

function MathArCosh(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(ArCosH(N)));
end;

function MathArTanh(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(ArTanH(N)));
end;

function MathArCoth(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(ArTanH(1 / N)));
end;

function MathArSech(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(ArCosH(1 / N)));
end;

function MathArCsch(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(ArSinH(1 / N)));
end;

function MathArHCrd(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(2 * ArSinH(N * 0.5)));
end;

function MathArHVers(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(ArCosH(N + 1)));
end;

function MathArHHav(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(ArSinH(N ** 0.5)));
end;

function MathArHCovers(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(ArSinH(1 - N)));
end;

function MathArExsech(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat((ArCosH(1 / (1 + N)))));
end;

function MathArSinhc(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(IfThen(N = 0, 1, ArSinH(N) / N)));
end;

function MathSign(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectInteger(Sign(N)));
end;

function MathIsNaN(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectBoolean(IsNan(N)));
end;

function MathIsInfinite(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectBoolean(IsInfinite(N)));
end;

function MathIsFinite(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectBoolean(not IsInfinite(N) and not IsNan(N)));
end;

function MathExp(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(Exp(N)));
end;

function MathLn(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(Ln(N)));
end;

function MathLog(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(Log10(N)));
end;

function MathLog2(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(Log2(N)));
end;

function MathLogN(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  X, N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  X := PDouble(AArguments[1].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(LogN(N, X)));
end;

function MathHypot(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N, K: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  K := PDouble(AArguments[1].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(Hypot(N, K)));
end;

function MathCeiling(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectLongInteger(Ceil64(N)));
end;

function MathFloor(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectLongInteger(Floor64(N)));
end;

function MathTruncate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectLongInteger(trunc(N)));
end;

function MathAbs(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Int64;
begin
  Result := True;

  N := PInt64(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectLongInteger(Abs(N)));
end;

function MathFAbs(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(Abs(N)));
end;

function MathDegToRad(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(DegToRad(N)));
end;

function MathRadToDeg(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(RadToDeg(N)));
end;

function MathGradToRad(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(GradToRad(N)));
end;

function MathRadToGrad(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(RadToGrad(N)));
end;

function MathDegToGrad(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(DegToGrad(N)));
end;

function MathGradToDeg(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(GradToDeg(N)));
end;

function MathNormalizeDegrees(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  AResult := TTopazXObject(AVM.CreateObjectFloat(DegNormalize(N)));
end;

function MathFactorial(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
const
  FACTORIALS: array[0..20] of QWord = (
    1,
    1,
    2,
    6,
    24,
    120,
    720,
    5040,
    40320,
    362880,
    3628800,
    39916800,
    479001600,
    6227020800,
    87178291200,
    1307674368000,
    20922789888000,
    355687428096000,
    6402373705728000,
    121645100408832000,
    2432902008176640000
  );
var
  N: UInt8;
  Res: UInt64 = 0;
begin
  Result := True;

  N := PUInt8(AArguments[0].Data)^;

  if N < 21 then
    Res := FACTORIALS[N];

  AResult := TTopazXObject(AVM.CreateObjectLongNatural(Res));
end;

function _Gamma(AX: Double): Double; inline;
const
  SQRT_2PI = 2.50662827463100050242;
var
  Sum, t: Double;
begin
  if AX > 171.61 then
    exit(Infinity);

  if AX < 0.5 then begin
    if (AX <= 0.0) and (Frac(AX) = 0.0) then
      exit(Math.NaN);

    exit(Pi / (Sin(Pi * AX) * _Gamma(1.0 - AX)));
  end;

  Sum := 0.99999999999980993
       + 676.5203681218851 / AX
       - 1259.1392167234 / (AX + 1.0)
       + 771.32342877765313 / (AX + 2.0)
       - 176.61502916214059 / (AX + 3.0)
       + 12.507343278686905 / (AX + 4.0)
       - 0.13857109526572012 / (AX + 5.0)
       + 9.9843695780195716e-6 / (AX + 6.0)
       + 1.5056327351493116e-7 / (AX + 7.0);

  t := AX + 6.5;
  Result := SQRT_2PI * Exp((AX - 0.5) * Ln(t) - t) * Sum;
end;

function MathGamma(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
  Res: Double = 0;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  Res := _Gamma(N);
  AResult := TTopazXObject(AVM.CreateObjectFloat(Res));
end;

function MathLnGamma(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
  Res: Double = 0;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  Res := Ln(_Gamma(N));
  AResult := TTopazXObject(AVM.CreateObjectFloat(Res));
end;

function _Binomial(N, K: UInt32): Double; inline;
begin
  if K > N then
    exit(0.0);
  if (K = 0) or (K = N) then
    exit(1.0);

  Result := Exp(Ln(_Gamma(N + 1.0)) - Ln(_Gamma(K + 1.0)) - Ln(_Gamma(N - K + 1.0)));
end;

function MathNCK(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N, K: Int64;
  Res: Double = 0;
begin
  Result := True;

  N := PUInt32(AArguments[0].Data)^;
  K := PUInt32(AArguments[1].Data)^;
  Res := _Binomial(N, K);
  AResult := TTopazXObject(AVM.CreateObjectFloat(Res));
end;

function _Erf(AX: Double): Double; inline;
var
  AbsX, X2, Num, Den: Double;
  Sgn: Double;
begin
  if AX < 0 then begin
    Sgn := -1.0;
    AbsX := -AX;
  end else begin
    Sgn := 1.0;
    AbsX := AX;
  end;

  if AbsX >= 6.0 then
    exit(Sgn);

  X2 := AbsX * AbsX;

  if AbsX <= 0.84 then begin
    Num := (((-0.00030272120788374 * X2 + 0.0053384503358344) * X2 - 0.052264952788528) * X2
           + 0.269053017587089) * X2 - 0.958017197681082;
    Den := (((0.0000370691285495 * X2 - 0.00083204968904) * X2 + 0.0102641525643) * X2
           - 0.076822883444) * X2 + 0.8490598195;

    exit(Sgn * AbsX * (Num / Den));
  end;

  Num := ((((0.0000078538612831 * AbsX + 0.00031306054762) * AbsX + 0.0036546351827) * AbsX
         + 0.021669743322) * AbsX + 0.065874916152) * AbsX + 0.088622689257;
  Den := (((((0.0000097105072041 * AbsX + 0.00038760037305) * AbsX + 0.00452331322) * AbsX
         + 0.02685386424) * AbsX + 0.08158580385) * AbsX + 0.1100230755) * AbsX + 0.0500000001;

  Result := Exp(-X2) * (Num / Den);
  Result := Sgn * (1.0 - Result);
end;

function MathErf(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
  Res: Double = 0;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  Res := _Erf(N);
  AResult := TTopazXObject(AVM.CreateObjectFloat(Res));
end;

function MathErfc(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Double;
  Res: Double = 0;
begin
  Result := True;

  N := PDouble(AArguments[0].Data)^;
  Res := 1.0 - _Erf(N);
  AResult := TTopazXObject(AVM.CreateObjectFloat(Res));
end;

function _GCD(A, B: UInt64): UInt64; inline;
var
  Shift: Integer;
  Pom: UInt64;
begin
  if A = 0 then
    exit(B);
  if B = 0 then
    exit(A);

  Shift := BsfQWord(A or B);
  A := A shr BsfQWord(A);

  repeat
    B := B shr BsfQWord(B);
    if A > B then begin
      Pom := A;
      A := B;
      B := Pom;
    end;
    B -= A;
  until B = 0;

  Result := A shl Shift;
end;

function _MultiGCD(const ANums: array of TTopazXObject): UInt64;
var
  I: Integer;
begin
  if Length(ANums) = 0 then
    exit(0);

  Result := PUInt64(ANums[0].Data)^;
  for I := 1 to High(ANums) do begin
    Result := _GCD(Result, PUInt64(ANums[I].Data)^);

    if Result = 1 then
      exit(1);
  end;
end;

function _MultiLCM(const ANums: array of TTopazXObject): UInt64;
var
  I: Integer;
  G, Pom: UInt64;
begin
  if Length(ANums) = 0 then
    exit(0);

  Result := PUInt64(ANums[0].Data)^;
  for I := 1 to High(ANums) do begin
    if (Result = 0) or (PUInt64(ANums[I].Data)^ = 0) then
      exit(0);

    G := _GCD(Result, PUInt64(ANums[I].Data)^);
    Pom := Result div G;

    if PUInt64(ANums[I].Data)^ > (High(UInt64) div Pom) then
      exit(0);

    Result := Pom * PUInt64(ANums[I].Data)^;
  end;
end;

function MathGCD(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: TTopazXObjectArray;
begin
  Result := True;

  N := TTopazXObjectArray(AArguments[0].Data^);
  AResult := TTopazXObject(AVM.CreateObjectLongNatural(_MultiGCD(N)));
end;

function MathLCM(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: TTopazXObjectArray;
begin
  Result := True;

  N := TTopazXObjectArray(AArguments[0].Data^);
  AResult := TTopazXObject(AVM.CreateObjectLongNatural(_MultiLCM(N)));
end;

function MathMin(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  I: SizeInt;
begin
  Result := Length(AArguments) > 0;

  if not Result then
    exit;

  AResult := AArguments[0];

  for I := Low(AArguments) + 1 to High(AArguments) do
    if AArguments[I].Compare(AResult) < 0 then
      AResult := AArguments[I];
end;

function MathMax(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  I: SizeInt;
begin
  Result := Length(AArguments) > 0;

  if not Result then
    exit;

  AResult := AArguments[0];

  for I := Low(AArguments) + 1 to High(AArguments) do
    if AArguments[I].Compare(AResult) > 0 then
      AResult := AArguments[I];
end;

function MathInRange(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject.New(TTopazXVirtualMachine(AVM), TTopazXType(AVM.GetGlobalType(TopazInbuiltBasicHashes[okBoolean])));
  PBoolean(AResult.Data)^ := (AArguments[0].Compare(AArguments[1]) > -1) and (AArguments[0].Compare(AArguments[2]) < 1);
end;

function MathEnsureRange(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := AArguments[0];

  if AArguments[0].Compare(AArguments[1]) < 0 then
    AResult := AArguments[1]
  else if AArguments[0].Compare(AArguments[2]) > 0 then
    AResult := AArguments[2];
end;

procedure RegisterStdMath(AVM: TTopazVirtualMachineBase);
var
  VM: TTopazXVirtualMachine absolute AVM;
  MathM: TTopazXModule;
  DType: TTopazXTypeFloat;
  FuncProto: TTopazFunctionPrototype;

  procedure AddConstants;

    procedure AddDoubleConst(AName: TTopazSourceString; AValue: Double); inline;
    var
      Obj: TTopazXObject;
    begin
      Obj := dtype.CreateObjectDouble(AValue);
      MathM.AddVariable(TTopazXConstant.Create(AName, DType, Obj));
    end;

  const
    _E = 2.71828182845904523536028747135266249775724709369995957496696763;
    _PI = 3.14159265358979323846264338327950288419716939937510582097494459;
    _PHI = 1.61803398874989484820458683436563811772030917980576286213544862;
    _TAU = 2 * _PI;
    _SQRT2 = 1.41421356237309504880168872420969807856967187537694807317667974;
    _SQRT3 = 1.73205080756887729352744634150587236694280525381038062805580698;
    _SQRT5 = 2.23606797749978969640917366873127623544061835961152572427089725;
    _SILVER = 1 + _SQRT2;
  begin
    AddDoubleConst('E', _E);
    AddDoubleConst('PI', _PI);
    AddDoubleConst('PHI', _PHI);
    AddDoubleConst('TAU', _TAU);
    AddDoubleConst('SQRT2', _SQRT2);
    AddDoubleConst('SQRT3', _SQRT3);
    AddDoubleConst('SQRT5', _SQRT5);
    AddDoubleConst('SILVER_RATIO', _SILVER);
    AddDoubleConst('GOLDEN_RATIO', _PHI);
    AddDoubleConst('NAN', Math.NaN);
    AddDoubleConst('INFINITY', Infinity);
    AddDoubleConst('NEGATIVE_INFINITY', NegInfinity);
  end;

  procedure AddFunc(AName: UnicodeString; AFunc: TTopazXFunctionOverloadCodePtr);
  var
    Func: TTopazXFunction;
    Ovrl: TTopazXFunctionInbuiltOverload;
  begin
    Func := TTopazXFunction.Create(AName);
    Ovrl := TTopazXFunctionInbuiltOverload.Create(AFunc);
    Ovrl.Prototype := FuncProto;
    Func.Overloads.Add(Ovrl);
    MathM.AddVariable(Func);
  end;

  procedure AddSingleParameterFuncs;
  var
    I: SizeInt;
  const
    DblFuncs: TXFuncs = (
      (Key: 'FABS'; Value: @MathFAbs),
      (Key: 'ERF'; Value: @MathErf),
      (Key: 'ERFC'; Value: @MathErfc),
      (Key: 'EXP'; Value: @MathExp),
      (Key: 'GAMMA'; Value: @MathGamma),
      (Key: 'LNGAMMA'; Value: @MathLnGamma),
      (Key: 'LN'; Value: @MathLn),
      (Key: 'LOG'; Value: @MathLog),
      (Key: 'LOG2'; Value: @MathLog2),
      (Key: 'LOG10'; Value: @MathLog),
      (Key: 'DEGTORAD'; Value: @MathDegToRad),
      (Key: 'RADTODEG'; Value: @MathRadToDeg),
      (Key: 'GRADTORAD'; Value: @MathGradToRad),
      (Key: 'RADTOGRAD'; Value: @MathRadToGrad),
      (Key: 'DEGTOGRAD'; Value: @MathDegToGrad),
      (Key: 'GRADTODEG'; Value: @MathGradToDeg),
      (Key: 'NORMALIZEDEGREES'; Value: @MathNormalizeDegrees),
      (Key: 'SIN'; Value: @MathSin),
      (Key: 'COS'; Value: @MathCos),
      (Key: 'TAN'; Value: @MathTan),
      (Key: 'COT'; Value: @MathCot),
      (Key: 'SEC'; Value: @MathSec),
      (Key: 'CSC'; Value: @MathCsc),
      (Key: 'CRD'; Value: @MathCrd),
      (Key: 'VERS'; Value: @MathVers),
      (Key: 'HAV'; Value: @MathHav),
      (Key: 'COVERS'; Value: @MathCovers),
      (Key: 'EXSEC'; Value: @MathExsec),
      (Key: 'SINC'; Value: @MathSinc),
      (Key: 'SINH'; Value: @MathSinh),
      (Key: 'COSH'; Value: @MathCosh),
      (Key: 'TANH'; Value: @MathTanh),
      (Key: 'COTH'; Value: @MathCoth),
      (Key: 'SECH'; Value: @MathSech),
      (Key: 'CSCH'; Value: @MathCsch),
      (Key: 'HCRD'; Value: @MathHCrd),
      (Key: 'HVERS'; Value: @MathHVers),
      (Key: 'HHAV'; Value: @MathHHav),
      (Key: 'HCOVERS'; Value: @MathHCovers),
      (Key: 'EXSECH'; Value: @MathExsec),
      (Key: 'SINHC'; Value: @MathSinhc),
      (Key: 'ARCSIN'; Value: @MathArcSin),
      (Key: 'ARCCOS'; Value: @MathArcCos),
      (Key: 'ARCTAN'; Value: @MathArcTan),
      (Key: 'ARCCOT'; Value: @MathArcCot),
      (Key: 'ARCSEC'; Value: @MathArcSec),
      (Key: 'ARCCSC'; Value: @MathArcCsc),
      (Key: 'ARCCRD'; Value: @MathArcCrd),
      (Key: 'ARCVERS'; Value: @MathArcVers),
      (Key: 'ARCHAV'; Value: @MathArcHav),
      (Key: 'ARCCOVERS'; Value: @MathArcCovers),
      (Key: 'ARCEXSEC'; Value: @MathArcExsec),
      (Key: 'ARCSINC'; Value: @MathArcSinc),
      (Key: 'ARSINH'; Value: @MathArSinh),
      (Key: 'ARCOSH'; Value: @MathArCosh),
      (Key: 'ARTANH'; Value: @MathArTanh),
      (Key: 'ARCOTH'; Value: @MathArCoth),
      (Key: 'ARSECH'; Value: @MathArSech),
      (Key: 'ARCSCH'; Value: @MathArCsch),
      (Key: 'ARHCRD'; Value: @MathArHCrd),
      (Key: 'ARHVERS'; Value: @MathArHVers),
      (Key: 'ARHHAV'; Value: @MathArHHav),
      (Key: 'ARHCOVERS'; Value: @MathArHCovers),
      (Key: 'AREXSECH'; Value: @MathArExsech),
      (Key: 'ARSINHC'; Value: @MathArSinhc)
    );
    BlFuncs: TXFuncs = (
      (Key: 'ISNAN'; Value: @MathIsNaN),
      (Key: 'ISINFINITE'; Value: @MathIsInfinite),
      (Key: 'ISFINITE'; Value: @MathIsFinite)
    );
    LIntFuncs: TXFuncs = (
      (Key: 'CEILING'; Value: @MathCeiling),
      (Key: 'FLOOR'; Value: @MathFloor),
      (Key: 'TRUNCATE'; Value: @MathTruncate)
    );
    IntFuncs: TXFuncs = (
      (Key: 'SIGN'; Value: @MathSign)
    );
  begin
    FuncProto := Default(TTopazFunctionPrototype);
    FuncProto.Flags := [fpfInbuilt];
    FuncProto.ReturnXType := DType;
    FuncProto.AddParam('X', TTopazFunctionPrototypeParamProperty.Create(FuncProto.ReturnXType, prfDefault));
    FuncProto.UpdateHash;

    for I := Low(DblFuncs) to High(DblFuncs) do
      AddFunc(DblFuncs[I].Key, DblFuncs[I].Value);

    FuncProto.ReturnXType := VM.BasicTypeByKind(okBoolean);
    FuncProto.UpdateHash;

    for I := Low(BlFuncs) to High(BlFuncs) do
      AddFunc(BlFuncs[I].Key, BlFuncs[I].Value);

    FuncProto.ReturnXType := VM.BasicTypeByKind(okInt64);
    FuncProto.UpdateHash;

    for I := Low(LIntFuncs) to High(LIntFuncs) do
      AddFunc(LIntFuncs[I].Key, LIntFuncs[I].Value);

    FuncProto.Params.Properties[0].XType := FuncProto.ReturnXType;
    FuncProto.UpdateHash;

    AddFunc('ABS', @MathAbs);

    FuncProto.Params.Properties[0].XType := DType;
    FuncProto.ReturnXType := VM.BasicTypeByKind(okLongInt);
    FuncProto.UpdateHash;

    for I := Low(IntFuncs) to High(IntFuncs) do
      AddFunc(IntFuncs[I].Key, IntFuncs[I].Value);

    FuncProto.ReturnXType := VM.BasicTypeByKind(okQWord);
    FuncProto.Params.Properties[0].XType := VM.BasicTypeByKind(okByte);
    FuncProto.UpdateHash;

    AddFunc('FACTORIAL', @MathFactorial);
  end;

  procedure AddDoubleParameterFuncs;
  var
    I: SizeInt;
  const
    Funcs: TXFuncs = (
      (Key: 'LOGN'; Value: @MathLogN),
      (Key: 'HYPOT'; Value: @MathHypot)
    );
  begin
    FuncProto := Default(TTopazFunctionPrototype);
    FuncProto.Flags := [fpfInbuilt];
    FuncProto.ReturnXType := DType;
    FuncProto.AddParam('N', TTopazFunctionPrototypeParamProperty.Create(FuncProto.ReturnXType, prfDefault));
    FuncProto.AddParam('K', TTopazFunctionPrototypeParamProperty.Create(FuncProto.ReturnXType, prfDefault));
    FuncProto.UpdateHash;

    for I := Low(Funcs) to High(Funcs) do
      AddFunc(Funcs[I].Key, Funcs[I].Value);

    FuncProto.Params.Properties[0].XType := VM.BasicTypeByKind(okLongWord);
    FuncProto.Params.Properties[1].XType := FuncProto.Params.Properties[0].XType;
    FuncProto.UpdateHash;

    AddFunc('NCK', @MathNCK);
  end;

  procedure AddIntArrFuncs;
  var
    I: SizeInt;
  const
    Funcs: TXFuncs = (
      (Key: 'GCD'; Value: @MathGCD),
      (Key: 'LCM'; Value: @MathLCM)
    );
  begin
    VM.AddArrayType('', VM.BasicTypeByKind(okQWord).NameHash);

    FuncProto := Default(TTopazFunctionPrototype);
    FuncProto.Flags := [fpfInbuilt];
    FuncProto.ReturnXType := VM.BasicTypeByKind(okQWord);
    FuncProto.AddParam('NUMS', TTopazFunctionPrototypeParamProperty.Create(VM.GetGlobalType(Hash('ARRAY(LONGNATURAL)')), prfDefault));
    FuncProto.UpdateHash;

    for I := Low(Funcs) to High(Funcs) do
      AddFunc(Funcs[I].Key, Funcs[I].Value);
  end;

  procedure AddAutoArrFuncs;
  var
    I: SizeInt;
  const
    Funcs: TXFuncs = (
      (Key: 'MIN'; Value: @MathMin),
      (Key: 'MAX'; Value: @MathMax)
    );
  begin
    FuncProto := Default(TTopazFunctionPrototype);
    FuncProto.Flags := [fpfInbuilt, fpfVariadic];
    FuncProto.ReturnXType := VM.BasicTypeByKind(okAuto);
    FuncProto.UpdateHash;

    for I := Low(Funcs) to High(Funcs) do
      AddFunc(Funcs[I].Key, Funcs[I].Value);
  end;

  procedure AddRangeFuncs;
  begin
    FuncProto := Default(TTopazFunctionPrototype);
    FuncProto.Flags := [fpfInbuilt];
    FuncProto.ReturnXType := VM.BasicTypeByKind(okAuto);
    FuncProto.AddParam('VALUE', TTopazFunctionPrototypeParamProperty.Create(FuncProto.ReturnXType, prfDefault));
    FuncProto.AddParam('A', TTopazFunctionPrototypeParamProperty.Create(FuncProto.ReturnXType, prfDefault));
    FuncProto.AddParam('B', TTopazFunctionPrototypeParamProperty.Create(FuncProto.ReturnXType, prfDefault));
    FuncProto.UpdateHash;

    AddFunc('ENSURERANGE', @MathEnsureRange);

    FuncProto.ReturnXType := VM.BasicTypeByKind(okBoolean);
    FuncProto.UpdateHash;

    AddFunc('INRANGE', @MathInRange);
  end;

begin
  MathM := VM.Modules[Hash('CORE.MATH')];
  DType := TTopazXTypeFloat(VM.BasicTypeByKind(okDouble));

  AddConstants;
  AddSingleParameterFuncs;
  AddDoubleParameterFuncs;
  AddIntArrFuncs;
  AddAutoArrFuncs;
  AddRangeFuncs;
end;

var
  TopazStrMap: TTopazXTypeMap = nil;
  TopazRegexMatches: TTopazXTypeArray = nil;

function RegexMatch(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Engine: TRegEx;
begin
  Result := True;
  AResult := TTopazXObject.New(TTopazXVirtualMachine(AVM), TTopazXType(AVM.GetGlobalType(TopazInbuiltBasicHashes[okBoolean])));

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

      TTopazXTypeMapData(CurrObj.TypData).Element[TTopazXObject(AVM.CreateObjectUnicode(Subs[I].Name))] := TTopazXObject(AVM.CreateObjectUnicode(Subs[I].Value));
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
  AResult := TTopazXObject.New(TTopazXVirtualMachine(AVM), TTopazXType(AVM.GetGlobalType(TopazInbuiltBasicHashes[okUnicodeString])));

  Engine := TRegEx.Create(UnicodeString(AArguments[0].Data));
  try
    if Engine.Compile() then
      TTopazXTypeString(AResult.Typ).UpdateValueUnicode(AResult, Engine.Replace(UnicodeString(AArguments[1].Data), UnicodeString(AArguments[2].Data), PInt64(AArguments[3].Data)^));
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

  VM.AddMapType('REGEXMATCH', TopazInbuiltBasicHashes[okUnicodeString], TopazInbuiltBasicHashes[okUnicodeString], Hash('CORE.REGEX'));
  TopazStrMap := TTopazXTypeMap(AVM.GetType(Hash('CORE.REGEX'), Hash('REGEXMATCH')));
  VM.AddArrayType('REGEXMATCHES', TopazStrMap.NameHash, Hash('CORE.REGEX'));
  TopazRegexMatches := TTopazXTypeArray(VM.GetType(Hash('CORE.REGEX'), Hash('REGEXMATCHES')));

  FuncProto := Default(TTopazFunctionPrototype);
  FuncProto.Flags := [fpfInbuilt];
  FuncProto.AddParam('PATTERN', TTopazFunctionPrototypeParamProperty.Create(VM.BasicTypeByKind(okUnicodeString), prfConst));
  FuncProto.AddParam('TEXT', TTopazFunctionPrototypeParamProperty.Create(VM.BasicTypeByKind(okUnicodeString), prfConst));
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
  FuncProto.AddParam('REPLACEMENT', TTopazFunctionPrototypeParamProperty.Create(VM.BasicTypeByKind(okUnicodeString), prfConst));
  FuncProto.AddParam('COUNT', TTopazFunctionPrototypeParamProperty.Create(VM.BasicTypeByKind(okInt64), prfConst, VM.CreateObjectLongInteger(0)));
  FuncProto.UpdateHash;

  Func := TTopazXFunction.Create('REPLACE');
  Ovrl := TTopazXFunctionInbuiltOverload.Create(@RegexReplace);
  Ovrl.Prototype := FuncProto;
  Func.Overloads.Add(Ovrl);
  RXM.AddVariable(Func);
end;

type

  { TTopazXTypeGUIApplication }

  TTopazXTypeGUIApplication = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;
    destructor Destroy; override;

    procedure Setup; override;

    function DefaultValue: TTopazXObject; override;
  end;

constructor TTopazXTypeGUIApplication.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;

  FVM := AVM;
  FCustomName := '!GUIAPP';
end;

destructor TTopazXTypeGUIApplication.Destroy;
begin
  FDefaultValue := nil;

  inherited Destroy;
end;

function GUIAPP_Run(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TopazApplication^.Run;
end;

function GUIAPP_Terminate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TopazApplication^.Terminate;
end;

function GUIAPP_GetName(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(AVM.CreateObjectUnicode(TopazApplication^.Name));
end;

function GUIAPP_SetName(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TopazApplication^.Name := UnicodeString(AArguments[1].Data);
end;

function GUIAPP_GetLanguage(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := TTopazXObject(AVM.CreateObjectUnicode(TopazApplication^.Language));
  Result := True;
end;

function GUIAPP_GetLanguageWarning(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := TTopazXObject(AVM.CreateObjectUnicode(TopazApplication^.LanguageWarning));
  Result := True;
end;

{$ifdef Windows}
var
  TabletModeCache: Boolean = False;
  TabletModeCheckedAt: QWord = 0;
{$endif}

function GUIAPP_GetTabletMode(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
{$ifdef Windows}
const
  TabletSettings = '\Software\Microsoft\Windows\CurrentVersion\ImmersiveShell';
var
  Settings: TRegistry;
  TabletMode: Boolean;
  Now: QWord;
{$endif}
begin
  {$ifdef Windows}
  Now := GetTickCount64;
  if (TabletModeCheckedAt <> 0) and (Now - TabletModeCheckedAt < 1000) then begin
    AResult := TTopazXObject(AVM.CreateObjectBoolean(TabletModeCache));
    exit(True);
  end;
  TabletMode := GetSystemMetrics($2003) = 0;
  Settings := TRegistry.Create(KEY_READ);
  try
    Settings.RootKey := HKEY_CURRENT_USER;
    if Settings.KeyExists(TabletSettings) then begin
      if not Settings.OpenKeyReadOnly(TabletSettings) then
        TabletMode := False;
      if Settings.ValueExists('TabletMode') then
        TabletMode := Settings.ReadInteger('TabletMode') <> 0;
    end;
  finally
    Settings.Free;
  end;
  TabletModeCache := TabletMode;
  TabletModeCheckedAt := Now;
  AResult := TTopazXObject(AVM.CreateObjectBoolean(TabletMode));
  {$else}
  AResult := TTopazXObject(AVM.CreateObjectBoolean(False));
  {$endif}
  Result := True;
end;

function GUIAPP_SetTranslation(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  try
    TopazApplication^.SetTranslation(UnicodeString(AArguments[1].Data),
      UnicodeString(AArguments[2].Data), UnicodeString(AArguments[3].Data));
  except
    on E: EArgumentException do
      raise ETopazRuntimeError.Create(recFunctionCall,
        ['Application.SetTranslation', E.ClassName, E.Message]);
  end;
  Result := True;
end;

function GUIAPP_Translate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  try
    AResult := TTopazXObject(AVM.CreateObjectUnicode(TopazApplication^.Translate(
      UnicodeString(AArguments[1].Data), UnicodeString(AArguments[2].Data))));
  except
    on E: EArgumentException do
      raise ETopazRuntimeError.Create(recFunctionCall,
        ['Application.Translate', E.ClassName, E.Message]);
  end;
  Result := True;
end;

function GUIAPP_SetLanguage(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  try
    TopazApplication^.Language := UnicodeString(AArguments[1].Data);
    if TopazApplication^.LanguageWarning <> '' then
      ConsoleErrorLine('Warning: ' + TopazApplication^.LanguageWarning);
  except
    on E: EArgumentException do
      raise ETopazRuntimeError.Create(recFunctionCall,
        ['Application.Language', E.ClassName, E.Message]);
  end;
  Result := True;
end;

function GUIAPP_GetIcon(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := TTopazXObject(AVM.CreateObjectUnicode(TopazApplication^.Icon));
  Result := True;
end;

function GUIAPP_SetIcon(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  try
    TopazApplication^.Icon := UnicodeString(AArguments[1].Data);
  except
    on E: EReadError do
      raise ETopazRuntimeError.Create(recFunctionCall,
        ['Application.Icon', E.ClassName, E.Message]);
  end;
  Result := True;
end;

function GUIAPP_AddTask(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;

function GUIAPP_SetTranslations(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;

function GUIAPP_ClearTasks(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  TopazApplication^.ClearTasks;
  Result := True;
end;

function GUIAPP_GetIconImage(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;
function GUIAPP_SetIconImage(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;
function GUIAPP_GetEvents(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;

procedure TTopazXTypeGUIApplication.Setup;
var
  FuncProto: TTopazFunctionPrototype;
  Func: TTopazXFunction;
  Ovrl: TTopazXFunctionInbuiltOverload;
begin
  inherited Setup;

  NativeProperty(FVM, Self, 'EVENTS', TTopazXType(
    FVM.Modules[TopazGUIHashModule].Types[TopazGUIHashEvents]),
    @GUIAPP_GetEvents, nil);
  NativeProperty(FVM, Self, 'LANGUAGE', FVM.BasicTypeByKind(okUnicodeString),
    @GUIAPP_GetLanguage, @GUIAPP_SetLanguage);
  NativeProperty(FVM, Self, 'LANGUAGEWARNING', FVM.BasicTypeByKind(okUnicodeString),
    @GUIAPP_GetLanguageWarning, nil);
  NativeProperty(FVM, Self, 'TABLETMODE', FVM.BasicTypeByKind(okBoolean),
    @GUIAPP_GetTabletMode, nil);
  NativeMethod(Self, 'SETTRANSLATION', @GUIAPP_SetTranslation, nil,
    ['LANGUAGE', 'KEY', 'TEXT'],
    [FVM.BasicTypeByKind(okUnicodeString), FVM.BasicTypeByKind(okUnicodeString),
     FVM.BasicTypeByKind(okUnicodeString)]);
  NativeMethod(Self, 'SETTRANSLATIONS', @GUIAPP_SetTranslations, nil,
    ['LANGUAGE', 'TRANSLATIONS'],
    [FVM.BasicTypeByKind(okUnicodeString), TTopazXType(FVM.GetGlobalType(TopazGUIHashPropertyMap))]);
  NativeMethod(Self, 'TRANSLATE', @GUIAPP_Translate, FVM.BasicTypeByKind(okUnicodeString),
    ['KEY', 'DEFAULT'],
    [FVM.BasicTypeByKind(okUnicodeString), FVM.BasicTypeByKind(okUnicodeString)], 1);
  NativeProperty(FVM, Self, 'ICON', FVM.BasicTypeByKind(okUnicodeString),
    @GUIAPP_GetIcon, @GUIAPP_SetIcon);
  NativeProperty(FVM, Self, 'ICONIMAGE', TTopazXType(
    FVM.Modules[TopazGUIHashModule].Types[Hash('GRAPHIC')]),
    @GUIAPP_GetIconImage, @GUIAPP_SetIconImage);
  NativeMethod(Self, 'ADDTASK', @GUIAPP_AddTask, nil,
    ['ACTION'], [FVM.BasicTypeByKind(okAuto)]);
  NativeMethod(Self, 'CLEARTASKS', @GUIAPP_ClearTasks, nil, [], []);

  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'NAME', FVM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETNAME', @GUIAPP_GetName,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          FVM.BasicTypeByKind(okUnicodeString)
        )
      ),
      TTopazXFunctionInbuiltOverload.Create(
        'SETNAME', @GUIAPP_SetName,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          nil, 'VALUE',
          TTopazFunctionPrototypeParamProperty.Create(
            FVM.BasicTypeByKind(okUnicodeString), prfConst
          )
        )
      )
    )
  );

  FuncProto := Default(TTopazFunctionPrototype);
  FuncProto.Flags := [fpfMethod, fpfPublic, fpfInbuilt];
  FuncProto.UpdateHash;

  Func := TTopazXFunction.Create('RUN');
  Ovrl := TTopazXFunctionInbuiltOverload.Create(@GUIAPP_Run, 'RUN');
  Ovrl.Prototype := FuncProto;
  Func.Overloads.Add(Ovrl);
  Methods.AddMethod(Func);

  Func := TTopazXFunction.Create('TERMINATE');
  Ovrl := TTopazXFunctionInbuiltOverload.Create(@GUIAPP_Terminate, 'TERMINATE');
  Ovrl.Prototype := FuncProto;
  Func.Overloads.Add(Ovrl);
  Methods.AddMethod(Func);
  FDefaultValue := TTopazXObject.New(VM, Self);
  VM.GC.AddRoot(FDefaultValue);
end;

function TTopazXTypeGUIApplication.DefaultValue: TTopazXObject;
begin
  Result := FDefaultValue;
end;

{$i inc/topaz.natives.gui.inc}

type

  { TTopazXTypeGUIWindow }

  TTopazXTypeGUIWindow = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;

    procedure Setup; override;

    function DefaultValue: TTopazXObject; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
  end;

function GUIWindow_Show(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.Show;
end;

function GUIWindow_Hide(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.Hide;
end;

function GUIWindow_ShowRelative(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.ShowRelative(
    ElOf(AArguments[1]), AD(AArguments, 2), AD(AArguments, 3),
    AD(AArguments, 4), AD(AArguments, 5));
  Result := True;
end;

function GUIWindow_ShowHintRelative(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Wnd: PTopazUIWindow;
begin
  Wnd := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data);
  if Wnd^.Focusable then
    raise EInvalidOperation.Create('A hint window must not be focusable.');
  Wnd^.PassivePopup := True;
  try
    Wnd^.ShowRelative(ElOf(AArguments[1]), AD(AArguments, 2), AD(AArguments, 3),
      AD(AArguments, 4), AD(AArguments, 5));
  except
    Wnd^.Hide;
    raise;
  end;
  Result := True;
end;

function GUIWindow_MeasureTextWidth(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Block: TTopazUIElementTextBlock;
  Text: TTopazUIElementText;
begin
  Block.Init;
  Text.Init;
  Text.Content := UnicodeString(AArguments[1].Data);
  Text.Visible := True;
  Text.Font.Size := AD(AArguments, 2);
  Block.AddText(Text);
  AResult := TTopazXObject(TTopazXVirtualMachine(AVM).CreateObjectDouble(
    TopazUIMeasureText(Block, 0).X));
  Result := True;
end;

function GUIWindow_HasVisibleText(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
  I: SizeInt;
  Visible: Boolean;
begin
  Text := UnicodeString(AArguments[1].Data);
  Visible := False;
  for I := 1 to Length(Text) do
    if not TCharacter.IsWhiteSpace(Text[I]) and
      not (Ord(Text[I]) in [0..31, 127..159]) then begin
      Visible := True;
      break;
    end;
  AResult := TTopazXObject(TTopazXVirtualMachine(AVM).CreateObjectBoolean(Visible));
  Result := True;
end;

function GUIWindow_SetAnimationOpacity(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Value: Int64;
begin
  Value := PInt64(AArguments[1].Data)^;
  if (Value < 0) or (Value > 255) then
    raise EArgumentOutOfRangeException.Create('Animation opacity must be between 0 and 255.');
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.SetAnimationOpacity(Byte(Value));
  Result := True;
end;

function GUIWindow_FadeIn(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.FadeIn(PInt64(AArguments[1].Data)^);
  Result := True;
end;

function GUIWindow_ShowAtScreen(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.ShowAtScreen(
    PInt64(AArguments[1].Data)^, PInt64(AArguments[2].Data)^,
    Boolean(AArguments[3].Data^));
  Result := True;
end;

function GUIWindow_NavigationKey(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Key, Normalized: Int64;
begin
  Key := PInt64(AArguments[1].Data)^;
  Normalized := 0;
  {$ifdef DARWIN}
  case Key of
    53: Normalized := 27;
    123: Normalized := 37;
    124: Normalized := 39;
    125: Normalized := 40;
    126: Normalized := 38;
    36, 76: Normalized := 13;
    49: Normalized := 32;
  end;
  {$else}
  case Key of
    13, 27, 32, 37, 38, 39, 40: Normalized := Key;
  end;
  {$endif}
  AResult := TTopazXObject(AVM.CreateObjectLongInteger(Normalized));
  Result := True;
end;

function GUIWindow_Close(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TopazApplication^.Terminate;
end;

function GUIWindow_Center(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.Center(Boolean(AArguments[1].Data^));
end;

function GUIWindow_CenterOnMonitor(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Mode: UnicodeString;
  Index: Integer;
begin
  Result := True;
  Mode := TopazLowerCase(UnicodeString(AArguments[1].Data));
  if (Mode = 'active') or (Mode = 'activewindow') then Index := 1
  else if (Mode = 'cursor') or (Mode = 'mouse') or (Mode = 'pointer') then Index := 2
  else Index := 0;
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.CenterOnMonitor(Index);
end;

function GUIWindow_Resize(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Wnd: PTopazUIWindow;
begin
  Wnd := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data);
  if PInt64(AArguments[1].Data)^ < 1 then
    raise EArgumentOutOfRangeException.Create('Window width must be positive.');
  if PInt64(AArguments[2].Data)^ < 1 then
    raise EArgumentOutOfRangeException.Create('Window height must be positive.');

  Wnd^.Base.Box.Width := PInt64(AArguments[1].Data)^;
  Wnd^.Base.Box.Height := PInt64(AArguments[2].Data)^;
  Wnd^.Update([wupBoxBounds]);
  Result := True;
end;

function GUIWindow_GetPPI(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  Typ: TTopazXType;
begin
  Result := True;
  Typ := VM.BasicTypeByKind(okWord);
  AResult := TTopazXObject.New(VM, Typ);
  UInt16(AResult.Data^) := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.PPI;
end;

function GUIWindow_GetMousePosition(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  Typ: TTopazXTypeMap;
begin
  Result := True;
  Typ := TTopazXTypeMap(VM.GetGlobalType(TopazGUIHashPropertyMap));
  AResult := TTopazXObject.New(VM, Typ);
  with PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^ do
    TTopazXTypeMap(AResult.Typ).SetObjectItems(AResult, [
      TTopazXObject(VM.CreateObjectUnicode('X')), TTopazXObject(VM.CreateObjectLongInteger(MousePosition.X)),
      TTopazXObject(VM.CreateObjectUnicode('Y')), TTopazXObject(VM.CreateObjectLongInteger(MousePosition.Y))
    ]);
  TTopazXTypeMapData(AResult.TypData).Frozen := True;
end;

function GUIWindow_GetTitle(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(AVM.CreateObjectUnicode(PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.Titlebar.Title));
end;

function GUIWindow_SetTitle(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  with PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^ do begin
    Titlebar.Title := UnicodeString(AArguments[1].Data);
    Update([wupTitle]);
  end;
end;

function GUIWindow_GetResizeable(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(AVM.CreateObjectBoolean(PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.Resizeable));
end;

function GUIWindow_SetResizeable(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  with PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^ do begin
    Resizeable := Boolean(AArguments[1].Data^);
    Update([wupResizeable]);
  end;
end;

function GUIWindow_GetFocusable(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(AVM.CreateObjectBoolean(PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.Focusable));
end;

function GUIWindow_SetFocusable(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.Focusable := Boolean(AArguments[1].Data^);
end;

function GUIWindow_GetTopmost(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(AVM.CreateObjectBoolean(PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.Topmost));
end;

function GUIWindow_SetTopmost(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  with PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^ do begin
    Topmost := Boolean(AArguments[1].Data^);
    Update([wupTopmost]);
  end;
end;

function GUIWindow_GetEffects(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
const
  Names: array[Ord(Low(TTopazUIWindowEffect))..Ord(High(TTopazUIWindowEffect))] of UnicodeString =
    ('Dark', 'Shadow', 'Blur', 'Backdrop', 'TaskbarInvisible', 'NoAnimations');
var
  VM: TTopazXVirtualMachine absolute AVM;
  Wnd: PTopazUIWindow;
  Effect: TTopazUIWindowEffect;
  Items: TTopazXObjectArray;
  I: SizeInt;
begin
  Wnd := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data);
  SetLength(Items, Length(Names) * 2);
  I := 0;

  for Effect := Low(TTopazUIWindowEffect) to High(TTopazUIWindowEffect) do begin
    Items[I] := TTopazXObject(VM.CreateObjectUnicode(Names[Ord(Effect)]));
    Items[I + 1] := TTopazXObject(VM.CreateObjectBoolean(Effect in Wnd^.Effects));
    Inc(I, 2);
  end;

  AResult := TTopazXObject.New(VM, TTopazXType(AVM.GetGlobalType(TopazGUIHashPropertyMap)));
  TTopazXTypeMap(AResult.Typ).SetObjectItems(AResult, Items);
  TTopazXTypeMapData(AResult.TypData).Frozen := True;
  Result := True;
end;

function GUIWindow_SetEffects(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  Wnd: PTopazUIWindow;
  Values: TTopazXTypeMapData;
  Effects: TTopazUIWindowEffects;
  Effect: TTopazUIWindowEffect;
  I: SizeInt;
  Enabled: Boolean;
  Name: UnicodeString;
begin
  Wnd := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data);
  Values := TTopazXTypeMapData(AArguments[1].TypData);
  Effects := Wnd^.Effects;

  for I := 0 to High(Values.Entries) do begin
    if not Assigned(Values.Entries[I].Key) then
      continue;
    if not Assigned(Values.Entries[I].Value) then
      raise EArgumentException.Create('Window effects require a name and a Boolean value.');
    if not IsStringKind(Values.Entries[I].Key.TargetType.Kind) then
      raise EArgumentException.Create('Window effect names must be strings.');

    Name := TopazLowerCase(UnicodeString(Values.Entries[I].Key.Data));
    case Name of
      'dark': Effect := weDark;
      'shadow': Effect := weShadow;
      'blur': Effect := weBlur;
      'backdrop': Effect := weBackdrop;
      'taskbarinvisible': Effect := weTaskbarInvisible;
      'noanimations': Effect := weNoAnimations;
    else
      raise EArgumentException.CreateFmt('Unknown window effect: %s.', [Name]);
    end;

    if not ObjBool(VM, Values.Entries[I].Value, Enabled) then
      raise EArgumentException.CreateFmt('Window effect %s requires a Boolean value.', [Name]);

    if Enabled then
      Include(Effects, Effect)
    else
      Exclude(Effects, Effect);
  end;

  if Effects <> Wnd^.Effects then begin
    Wnd^.Effects := Effects;
    Wnd^.Update([wupEffects]);
    Wnd^.InvalidateElements;
  end;

  Result := True;
end;

function GUIWindow_GetOpacity(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(AVM.CreateObjectTinyNatural(PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.Opacity));
end;

function GUIWindow_SetOpacity(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  with PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^ do begin
    Opacity := UInt8(AArguments[1].Data^);
    Update([wupOpacity]);
  end;
end;

function GUIWindow_GetColor(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  TypColor: TTopazXType;
begin
  Result := True;
  TypColor := VM.Modules[TopazGUIHashModule].Types[TopazGUIHashColor];
  AResult := TTopazXObject.New(VM, TypColor);
  UInt64(AResult.Data^) := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.Color;
end;

function GUIWindow_SetColor(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  with PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^ do begin
    Color := UInt64(AArguments[1].Data^);
    Update([wupColor]);
  end;
end;

function GUIWindow_GetTitlebar(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  TypColor: TTopazXType;
  Wnd: PTopazUIWindow;

  function NewColor(AColor: TTopazUIColor): TTopazXObject;
  begin
    Result := TTopazXObject.New(VM, TypColor);
    Int64(Result.Data^) := AColor;
  end;

  function ButtonsToStr: UnicodeString;
  begin
    Result := '';
    if wtbMinimize in Wnd^.Titlebar.Buttons then
      Result += '-';
    if wtbZoom in Wnd^.Titlebar.Buttons then
      Result += '+';
    if wtbClose in Wnd^.Titlebar.Buttons then
      Result += 'x';
  end;

begin
  Result := True;
  TypColor := VM.Modules[TopazGUIHashModule].Types[TopazGUIHashColor];
  Wnd := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data);

  AResult := TTopazXObject.New(VM, TTopazXType(AVM.GetGlobalType(TopazGUIHashPropertyMap)));
  TTopazXTypeMap(AResult.Typ).SetObjectItems(AResult, TTopazXObjectArray.Create(
    TTopazXObject(VM.CreateObjectUnicode('Visible')), TTopazXObject(VM.CreateObjectBoolean(Wnd^.Titlebar.Visible)),
    TTopazXObject(VM.CreateObjectUnicode('Color')), NewColor(Wnd^.Titlebar.Color),
    TTopazXObject(VM.CreateObjectUnicode('Buttons')), TTopazXObject(VM.CreateObjectUnicode(ButtonsToStr))
  ));
  TTopazXTypeMapData(AResult.TypData).Frozen := True;
end;

function GUIWindow_SetTitlebar(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  ValueMap: TTopazXTypeMapData;
  Obj: TTopazXObject;
  I, J: SizeInt;
  Btns: TTopazUIWindowTitlebarButtons = [];
  BtnsData: UnicodeString;
  TypColor: TTopazXType;
  Wnd: PTopazUIWindow;

  function AdjustValue(AType: TTopazXType): Boolean;
  var
    ObjCasted: TTopazXObject;
    Typ: TTopazXType;

    procedure PerformCast;
    begin
      if Obj.PerformCast(AType, ObjCasted) then
        Obj := TTopazXObject(TTopazXVirtualMachine(AVM).GC.RetrieveLiteral(ObjCasted));
    end;

  begin
    Result := Assigned(Obj);

    if not Result then
      exit;

    Typ := Obj.Typ.WithoutAlias;

    if Typ.IsAuto then
      PerformCast
    else case AType.CompatibileWith(Typ) of
      tclSimilar:
        PerformCast;
      tclDifferent:
        exit(False);
    end;
  end;

begin
  Result := True;
  Wnd := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data);
  ValueMap := TTopazXTypeMapData(AArguments[1].TypData);
  TypColor := VM.Modules[TopazGUIHashModule].Types[TopazGUIHashColor];

  for I := Low(ValueMap.Entries) to High(ValueMap.Entries) do begin
    if not Assigned(ValueMap.Entries[I].Key) or not Assigned(ValueMap.Entries[I].Value) then
      continue;

    Obj := ValueMap.Entries[I].Value;

    case TopazLowerCase(UnicodeString(ValueMap.Entries[I].Key.Data)) of
      'visible':
        if AdjustValue(VM.BasicTypeByKind(okBoolean)) then
          Wnd^.Titlebar.Visible := Boolean(Obj.Data^);
      'color':
      if AdjustValue(TypColor) then
        Wnd^.Titlebar.Color := Int64(Obj.Data^);
      'buttons':
      if AdjustValue(VM.BasicTypeByKind(okUnicodeString)) then begin
        BtnsData := UnicodeString(Obj.Data);
        for J := Low(BtnsData) to High(BtnsData) do
        case BtnsData[J] of
          '+':
            Btns += [wtbZoom];
          '-':
            Btns += [wtbMinimize];
          'x':
            Btns += [wtbClose];
        end;
        Wnd^.Titlebar.Buttons := Btns;
      end;
      else continue;
    end;
  end;

  Wnd^.Update(wupTitlebar);
end;

function GUIWindow_GetBorder(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  TypColor: TTopazXType;
  Wnd: PTopazUIWindow;

  function NewColor(AColor: TTopazUIColor): TTopazXObject;
  begin
    Result := TTopazXObject.New(VM, TypColor);
    Int64(Result.Data^) := AColor;
  end;

  function StyleToStr: UnicodeString;
  begin
    Result := UnicodeString({%H-}LowerCase(Copy(GetEnumName(
      TypeInfo(TTopazUIWindowBorderStyle), Integer(Wnd^.Border.Style)), 3)));
  end;

begin
  Result := True;
  TypColor := VM.Modules[TopazGUIHashModule].Types[TopazGUIHashColor];
  Wnd := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data);

  AResult := TTopazXObject.New(VM, TTopazXType(AVM.GetGlobalType(TopazGUIHashPropertyMap)));
  TTopazXTypeMap(AResult.Typ).SetObjectItems(AResult, TTopazXObjectArray.Create(
    TTopazXObject(VM.CreateObjectUnicode('Visible')), TTopazXObject(VM.CreateObjectBoolean(Wnd^.Border.Visible)),
    TTopazXObject(VM.CreateObjectUnicode('Color')), NewColor(Wnd^.Border.Color),
    TTopazXObject(VM.CreateObjectUnicode('Style')), TTopazXObject(VM.CreateObjectUnicode(StyleToStr))
  ));
  TTopazXTypeMapData(AResult.TypData).Frozen := True;
end;

function GUIWindow_SetBorder(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  ValueMap: TTopazXTypeMapData;
  Obj: TTopazXObject;
  I, J: SizeInt;
  StyleData: Integer;
  TypColor: TTopazXType;
  Wnd: PTopazUIWindow;

  function AdjustValue(AType: TTopazXType): Boolean;
  var
    ObjCasted: TTopazXObject;
    Typ: TTopazXType;

    procedure PerformCast;
    begin
      if Obj.PerformCast(AType, ObjCasted) then
        Obj := TTopazXObject(TTopazXVirtualMachine(AVM).GC.RetrieveLiteral(ObjCasted));
    end;

  begin
    Result := Assigned(Obj);

    if not Result then
      exit;

    Typ := Obj.Typ.WithoutAlias;

    if Typ.IsAuto then
      PerformCast
    else case AType.CompatibileWith(Typ) of
      tclSimilar:
        PerformCast;
      tclDifferent:
        exit(False);
    end;
  end;

begin
  Result := True;
  Wnd := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data);
  ValueMap := TTopazXTypeMapData(AArguments[1].TypData);
  TypColor := VM.Modules[TopazGUIHashModule].Types[TopazGUIHashColor];

  for I := Low(ValueMap.Entries) to High(ValueMap.Entries) do begin
    if not Assigned(ValueMap.Entries[I].Key) or not Assigned(ValueMap.Entries[I].Value) then
      continue;

    Obj := ValueMap.Entries[I].Value;

    case TopazLowerCase(UnicodeString(ValueMap.Entries[I].Key.Data)) of
      'visible':
        if AdjustValue(VM.BasicTypeByKind(okBoolean)) then begin
          Wnd^.Border.Visible := Boolean(Obj.Data^);
          Wnd^.Update([wupBorderVisibility]);
        end;
      'color':
      if AdjustValue(TypColor) then begin
        Wnd^.Border.Color := Int64(Obj.Data^);
        Wnd^.Update([wupBorderColor]);
      end;
      'style':
      if AdjustValue(VM.BasicTypeByKind(okUnicodeString)) then begin
        StyleData := GetEnumValue(TypeInfo(TTopazUIWindowBorderStyle), 'wbs' + UnicodeString(Obj.Data){%H-});
        if StyleData >= 0 then begin
          Wnd^.Border.Style := TTopazUIWindowBorderStyle(StyleData);
          Wnd^.Update([wupBorderStyle]);
        end;
      end;
      else continue;
    end;
  end;
end;

constructor TTopazXTypeGUIWindow.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;

  FVM := AVM;
  FCustomName := 'WINDOW';
end;

function GUIWindow_GetIcon(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var W: PTopazUIWindow;
begin
  W := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data);
  if W^.IconImage = nil then
    AResult := TTopazXObject(AVM.CreateObjectUnicode(''))
  else
    AResult := TTopazXObject(AVM.CreateObjectUnicode(W^.IconImage.FileName));
  Result := True;
end;

function GUIWindow_SetIcon(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.SetIcon(
    UnicodeString(AArguments[1].Data));
  Result := True;
end;

function GUIWindow_GetIconImage(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := GUIImageObject(TTopazXVirtualMachine(AVM),
    PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.IconImage);
  Result := True;
end;

function GUIWindow_SetIconImage(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.SetIconImage(GUIImageOf(AArguments[1]));
  Result := True;
end;

procedure TTopazXTypeGUIWindow.Setup;
var
  ColorType: TTopazXType;
  PropMapType: TTopazXTypeMap;
  StrArrType: TTopazXTypeArray;
  GUIM: TTopazXModule;
  Func: TTopazXFunction;
  Ovrl: TTopazXFunctionInbuiltOverload;
  FuncProto: TTopazFunctionPrototype;
begin
  inherited Setup;

  GUIM := VM.Modules[TopazGUIHashModule];
  PropMapType := TTopazXTypeMap(VM.GetGlobalType(TopazGUIHashPropertyMap));
  StrArrType := TTopazXTypeArray(VM.GetGlobalType(TopazGUIHashStringArray));
  ColorType := VM.Modules[TopazGUIHashModule].Types[TopazGUIHashColor];

  // do not change field order!
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'DATA', VM.BasicTypeByKind(okPointer), False, nil, nil
    ),
    False
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'HANDLE', GUIM.Types[TopazGUIHashHandle], False, nil, nil
    ),
    False
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'PPI', VM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETPPI', @GUIWindow_GetPPI,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          VM.BasicTypeByKind(okWord)
        )
      ), nil
    )
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'MOUSEPOSITION', VM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETMOUSEPOSITION', @GUIWindow_GetMousePosition,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          PropMapType
        )
      ), nil
    )
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'TITLE', VM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETTITLE', @GUIWindow_GetTitle,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          VM.BasicTypeByKind(okUnicodeString)
        )
      ),
      TTopazXFunctionInbuiltOverload.Create(
        'SETTITLE', @GUIWindow_SetTitle,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          nil, 'VALUE',
          TTopazFunctionPrototypeParamProperty.Create(
            VM.BasicTypeByKind(okUnicodeString), prfConst
          )
        )
      )
    )
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'RESIZEABLE', VM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETRESIZEABLE', @GUIWindow_GetResizeable,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          VM.BasicTypeByKind(okBoolean)
        )
      ),
      TTopazXFunctionInbuiltOverload.Create(
        'SETRESIZEABLE', @GUIWindow_SetResizeable,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          nil, 'VALUE',
          TTopazFunctionPrototypeParamProperty.Create(
            VM.BasicTypeByKind(okBoolean), prfConst
          )
        )
      )
    )
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'FOCUSABLE', VM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETFOCUSABLE', @GUIWindow_GetFocusable,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          VM.BasicTypeByKind(okBoolean)
        )
      ),
      TTopazXFunctionInbuiltOverload.Create(
        'SETFOCUSABLE', @GUIWindow_SetFocusable,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          nil, 'VALUE',
          TTopazFunctionPrototypeParamProperty.Create(
            VM.BasicTypeByKind(okBoolean), prfConst
          )
        )
      )
    )
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'TOPMOST', VM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETTOPMOST', @GUIWindow_GetTopmost,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          VM.BasicTypeByKind(okBoolean)
        )
      ),
      TTopazXFunctionInbuiltOverload.Create(
        'SETTOPMOST', @GUIWindow_SetTopmost,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          nil, 'VALUE',
          TTopazFunctionPrototypeParamProperty.Create(
            VM.BasicTypeByKind(okBoolean), prfConst
          )
        )
      )
    )
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'OPACITY', VM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETOPACITY', @GUIWindow_GetOpacity,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          VM.BasicTypeByKind(okByte)
        )
      ),
      TTopazXFunctionInbuiltOverload.Create(
        'SETOPACITY', @GUIWindow_SetOpacity,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          nil, 'VALUE',
          TTopazFunctionPrototypeParamProperty.Create(
            VM.BasicTypeByKind(okByte), prfConst
          )
        )
      )
    )
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'COLOR', VM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETCOLOR', @GUIWindow_GetColor,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          ColorType
        )
      ),
      TTopazXFunctionInbuiltOverload.Create(
        'SETCOLOR', @GUIWindow_SetColor,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          nil, 'VALUE',
          TTopazFunctionPrototypeParamProperty.Create(
            ColorType, prfConst
          )
        )
      )
    )
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'TITLEBAR', VM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETTITLEBAR', @GUIWindow_GetTitlebar,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          PropMapType
        )
      ),
      TTopazXFunctionInbuiltOverload.Create(
        'SETTITLEBAR', @GUIWindow_SetTitlebar,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          nil, 'VALUE',
          TTopazFunctionPrototypeParamProperty.Create(
            PropMapType, prfConst
          )
        )
      )
    )
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'BORDER', VM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETBORDER', @GUIWindow_GetBorder,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          PropMapType
        )
      ),
      TTopazXFunctionInbuiltOverload.Create(
        'SETBORDER', @GUIWindow_SetBorder,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          nil, 'VALUE',
          TTopazFunctionPrototypeParamProperty.Create(
            PropMapType, prfConst
          )
        )
      )
    )
  );

  FuncProto := Default(TTopazFunctionPrototype);
  FuncProto.Flags := [fpfMethod, fpfPublic, fpfInbuilt];
  FuncProto.UpdateHash;

  Func := TTopazXFunction.Create('CLOSE');
  Ovrl := TTopazXFunctionInbuiltOverload.Create(@GUIWindow_Close, 'CLOSE');
  Ovrl.Prototype := FuncProto;
  Func.Overloads.Add(Ovrl);
  Methods.AddMethod(Func);

  Func := TTopazXFunction.Create('SHOW');
  Ovrl := TTopazXFunctionInbuiltOverload.Create(@GUIWindow_Show, 'SHOW');
  Ovrl.Prototype := FuncProto;
  Func.Overloads.Add(Ovrl);
  Methods.AddMethod(Func);

  NativeMethod(Self, 'HIDE', @GUIWindow_Hide, nil, [], []);
  NativeMethod(Self, 'FADEIN', @GUIWindow_FadeIn, nil, ['DURATION'], [VM.BasicTypeByKind(okInt64)]);
  NativeMethod(Self, 'SETANIMATIONOPACITY', @GUIWindow_SetAnimationOpacity, nil,
    ['OPACITY'], [VM.BasicTypeByKind(okInt64)]);
  NativeMethod(Self, 'HASVISIBLETEXT', @GUIWindow_HasVisibleText,
    VM.BasicTypeByKind(okBoolean), ['TEXT'], [VM.BasicTypeByKind(okUnicodeString)]);
  NativeMethod(Self, 'NAVIGATIONKEY', @GUIWindow_NavigationKey, VM.BasicTypeByKind(okInt64),
    ['KEY'], [VM.BasicTypeByKind(okInt64)]);
  NativeMethod(Self, 'SHOWATSCREEN', @GUIWindow_ShowAtScreen, nil,
    ['X', 'Y', 'ATPOINTER'], [VM.BasicTypeByKind(okInt64),
    VM.BasicTypeByKind(okInt64), VM.BasicTypeByKind(okBoolean)]);
  NativeMethod(Self, 'SHOWRELATIVE', @GUIWindow_ShowRelative, nil,
    ['ANCHOR', 'X', 'Y', 'ALTERNATEX', 'ALTERNATEY'],
    [VM.BasicTypeByKind(okAuto), VM.BasicTypeByKind(okDouble),
     VM.BasicTypeByKind(okDouble), VM.BasicTypeByKind(okDouble), VM.BasicTypeByKind(okDouble)]);
  NativeMethod(Self, 'SHOWHINTRELATIVE', @GUIWindow_ShowHintRelative, nil,
    ['ANCHOR', 'X', 'Y', 'ALTERNATEX', 'ALTERNATEY'],
    [VM.BasicTypeByKind(okAuto), VM.BasicTypeByKind(okDouble),
     VM.BasicTypeByKind(okDouble), VM.BasicTypeByKind(okDouble), VM.BasicTypeByKind(okDouble)]);
  NativeMethod(Self, 'MEASURETEXTWIDTH', @GUIWindow_MeasureTextWidth,
    VM.BasicTypeByKind(okDouble), ['TEXT', 'SIZE'],
    [VM.BasicTypeByKind(okUnicodeString), VM.BasicTypeByKind(okDouble)]);

  FuncProto.AddParam('RELATIVETOPARENT', TTopazFunctionPrototypeParamProperty.Create(VM.BasicTypeByKind(okBoolean), prfConst, VM.BasicTypeByKind(okBoolean).DefaultValue));
  FuncProto.UpdateHash;

  Func := TTopazXFunction.Create('CENTER');
  Ovrl := TTopazXFunctionInbuiltOverload.Create(@GUIWindow_Center, 'CENTER');
  Ovrl.Prototype := FuncProto;
  Func.Overloads.Add(Ovrl);
  Methods.AddMethod(Func);

  NativeProperty(VM, Self, 'EVENTS', TTopazXType(GUIM.Types[TopazGUIHashEvents]), @GUIWindow_GetEvents, nil);
  NativeMethod(Self, 'CENTERONMONITOR', @GUIWindow_CenterOnMonitor, nil, ['MODE'], [VM.BasicTypeByKind(okUnicodeString)]);
  NativeMethod(Self, 'SENDNATIVEMESSAGE', @GUIWindow_SendNativeMessage,
    VM.BasicTypeByKind(okInt64),
    ['MESSAGE', 'PARAM1', 'PARAM2', 'PARAM3'],
    [VM.BasicTypeByKind(okInt64), VM.BasicTypeByKind(okInt64),
     VM.BasicTypeByKind(okInt64), VM.BasicTypeByKind(okInt64)], 3);
  NativeMethod(Self, 'ADDELEMENT', @GUIWindow_AddElement, nil, ['ELEMENT'], [VM.BasicTypeByKind(okAuto)]);
  NativeMethod(Self, 'BEGINUPDATE', @GUIWindow_BeginUpdate, nil, [], []);
  NativeMethod(Self, 'ENDUPDATE', @GUIWindow_EndUpdate, nil, [], []);
  NativeMethod(Self, 'REMOVEELEMENT', @GUIWindow_RemoveElement, nil, ['ELEMENT'], [VM.BasicTypeByKind(okAuto)]);
  NativeMethod(Self, 'RESIZE', @GUIWindow_Resize, nil, ['WIDTH', 'HEIGHT'],
    [VM.BasicTypeByKind(okInt64), VM.BasicTypeByKind(okInt64)]);
  NativeProperty(VM, Self, 'MENU', TTopazXType(GUIM.Types[Hash('MENU')]), @GUIWindow_GetMenu, nil);
  NativeProperty(VM, Self, 'ICON', VM.BasicTypeByKind(okUnicodeString),
    @GUIWindow_GetIcon, @GUIWindow_SetIcon);
  NativeProperty(VM, Self, 'ICONIMAGE', TTopazXType(GUIM.Types[Hash('GRAPHIC')]),
    @GUIWindow_GetIconImage, @GUIWindow_SetIconImage);
  NativeProperty(VM, Self, 'EFFECTS', TTopazXType(VM.GetGlobalType(TopazGUIHashPropertyMap)),
    @GUIWindow_GetEffects, @GUIWindow_SetEffects);
end;

function TTopazXTypeGUIWindow.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

procedure TTopazXTypeGUIWindow.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);

  SetSlot(AObject, 0, TopazApplication^.CreateWindow(TopazApplication^.OwnerWindow));
end;

procedure TTopazXTypeGUIWindow.FinalizeObject(AObject: TTopazXObject);
begin
  //TopazApplication^.RemoveWindow(PTopazXObject(AObject.Data)[0].Data);

  inherited FinalizeObject(AObject);
end;


function GUIBase_Process(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin

end;

function GUIBase_Update(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin

end;

function GUIBase_Retrieve(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin

end;

function GUIGetClipboardText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
  {$ifdef Windows}
  Data: THandle;
  P: PWideChar;
  {$endif}
begin
  Text := '';
  {$ifdef Darwin}
  Text := TopazUIGetClipboard;
  {$endif}
  {$ifdef Windows}
  if OpenClipboard(0) then
    try
      Data := GetClipboardData(CF_UNICODETEXT);
      if Data <> 0 then begin
        P := GlobalLock(Data);
        if Assigned(P) then
          try
            Text := UnicodeString(P);
          finally
            GlobalUnlock(Data);
          end;
      end;
    finally
      CloseClipboard;
    end;
  {$endif}
  AResult := TTopazXObject(TTopazXVirtualMachine(AVM).CreateObjectUnicode(Text));
  Result := True;
end;

function GUISetClipboardText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
  {$ifdef Windows}
  Data: THandle;
  P: PWideChar;
  {$endif}
begin
  Text := TextArg(AArguments, 0);
  {$ifdef Darwin}
  TopazUISetClipboard(Text);
  {$endif}
  {$ifdef Windows}
  if OpenClipboard(0) then
    try
      EmptyClipboard;
      Data := GlobalAlloc(GMEM_MOVEABLE, (Length(Text) + 1) * SizeOf(WideChar));
      if Data <> 0 then begin
        P := GlobalLock(Data);
        if Length(Text) > 0 then
          Move(Text[1], P^, Length(Text) * SizeOf(WideChar));
        P[Length(Text)] := #0;
        GlobalUnlock(Data);
        SetClipboardData(CF_UNICODETEXT, Data);
      end;
    finally
      CloseClipboard;
    end;
  {$endif}
  Result := True;
end;

{$ifdef Windows}
function ShellExecuteW(hwnd: HWND; lpOperation, lpFile, lpParameters, lpDirectory: PWideChar;
  nShowCmd: LongInt): HINST; stdcall; external 'shell32.dll' name 'ShellExecuteW';
{$endif}

function GUIKeyPressed(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Down: Boolean;
begin
  Down := False;
  {$ifdef Windows}
  Down := (GetKeyState(TTopazXTypeInteger(AArguments[0].TargetType).AsLongInteger(AArguments[0])) and $8000) <> 0;
  {$endif}
  {$ifdef Darwin}
  Down := TopazUIKeyDown(TTopazXTypeInteger(AArguments[0].TargetType).AsLongInteger(AArguments[0]));
  {$endif}
  AResult := TTopazXObject(TTopazXVirtualMachine(AVM).CreateObjectBoolean(Down));
  Result := True;
end;

function GUIOpenUrl(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Url: UnicodeString;
begin
  Url := TextArg(AArguments, 0);
  {$ifdef Darwin}
  if Url <> '' then TopazUIOpenUrl(Url);
  {$endif}
  {$ifdef Windows}
  if Url <> '' then
    ShellExecuteW(0, 'open', PWideChar(Url), nil, nil, SW_SHOWNORMAL);
  {$endif}
  Result := True;
end;

procedure RegisterStdGUI(AVM: TTopazVirtualMachineBase);
var
  VM: TTopazXVirtualMachine absolute AVM;
  GUIM: TTopazXModule;
  PropMapType: TTopazXTypeMap;
  BaseFeat: TTopazXTypeFeature;

  procedure AddBasicTypes;
  var
    GUIHND: TTopazXTypeNatural;
  begin
    GUIHND := TTopazXTypeNatural.Create(tnsLong);
    GUIHND.VM := VM;
    GUIHND.CustomName := 'GUIHANDLE';
    GUIM.AddType(GUIHND);

    GUIM.AddType(TTopazXTypeIntegerRange.Create(0, $FFFFFFFF, 'COLOR'));
    GUIM.AddType(TTopazXTypeIntegerRange.Create(Low(TShortCut), High(TShortCut), 'SHORTCUT'));
  end;

  procedure AddGUIBase;
  var
    Feat: TTopazXTypeFeature;
    Func: TTopazXFunction;
    Ovrl: TTopazXFunctionInbuiltOverload;
    FuncProto: TTopazFunctionPrototype;
  begin
    Feat := TTopazXTypeFeature.Create;
    Feat.VM := VM;
    Feat.CustomName := 'GUIBASE';

    Feat.UsingFields.Add(TTopazXTypeFeatureUsingField.Create('HANDLE', GUIM.Types[TopazGUIHashHandle]));

    FuncProto := Default(TTopazFunctionPrototype);
    FuncProto.Flags := [fpfMethod, fpfPublic, fpfInbuilt];
    FuncProto.AddParam('EVENTINFO', TTopazFunctionPrototypeParamProperty.Create(PropMapType, prfConst));
    FuncProto.UpdateHash;

    Func := TTopazXFunction.Create('PROCESS');
    Ovrl := TTopazXFunctionInbuiltOverload.Create(@GUIBase_Process, 'PROCESS');
    Ovrl.Prototype := FuncProto;
    Func.Overloads.Add(Ovrl);
    Feat.Methods.AddMethod(Func);

    FuncProto.Params.Names[0] := 'PROPERTIES';
    FuncProto.UpdateHash;

    Func := TTopazXFunction.Create('UPDATE');
    Ovrl := TTopazXFunctionInbuiltOverload.Create(@GUIBase_Update, 'UPDATE');
    Ovrl.Prototype := FuncProto;
    Func.Overloads.Add(Ovrl);
    Feat.Methods.AddMethod(Func);

    FuncProto.Params.Names[0] := 'PATH';
    FuncProto.Params.Properties[0].XType := VM.BasicTypeByKind(okUnicodeString);
    FuncProto.ReturnXType := PropMapType;
    FuncProto.UpdateHash;

    Func := TTopazXFunction.Create('RETRIEVE');
    Ovrl := TTopazXFunctionInbuiltOverload.Create(@GUIBase_Retrieve, 'RETRIEVE');
    Ovrl.Prototype := FuncProto;
    Func.Overloads.Add(Ovrl);
    Feat.Methods.AddMethod(Func);

    GUIM.AddType(Feat);
    BaseFeat := Feat;
  end;

  procedure AddVisualFeature(const AName: UnicodeString; AControl: Boolean);
  var
    Feat: TTopazXTypeFeature;
    StrType, AutoType, MapType: TTopazXType;
  begin
    StrType := VM.BasicTypeByKind(okUnicodeString);
    AutoType := VM.BasicTypeByKind(okAuto);
    MapType := PropMapType;

    Feat := TTopazXTypeFeature.Create;
    Feat.VM := VM;
    Feat.CustomName := AName;
    Feat.UsingFields.Add(TTopazXTypeFeatureUsingField.Create('ROOT', AutoType));

    NativeFeatureMethod(Feat, 'UPDATE', @GUIElement_Set, nil, ['PROPERTIES'], [MapType]);
    NativeFeatureMethod(Feat, 'RETRIEVE', @GUIElement_Retrieve, AutoType, ['NAME'], [StrType]);
    NativeFeatureMethod(Feat, 'ADDCHILD', @GUIElement_AddChild, nil, ['CHILD'], [AutoType]);
    NativeFeatureMethod(Feat, 'REMOVECHILD', @GUIElement_RemoveChild, nil, ['CHILD'], [AutoType]);
    NativeFeatureMethod(Feat, 'ADDTAB', @GUIElement_AddTab, nil, ['TITLE', 'PAGE'], [StrType, AutoType]);
    NativeFeatureMethod(Feat, 'REMOVETAB', @GUIElement_RemoveTab, nil, ['PAGE'], [AutoType]);
    NativeFeatureMethod(Feat, 'ADDITEM', @GUIElement_AddItem, nil, ['TEXT'], [StrType]);
    NativeFeatureMethod(Feat, 'FIRE', @GUIElement_Fire, VM.BasicTypeByKind(okBoolean), ['NAME', 'X', 'Y'], [StrType, VM.BasicTypeByKind(okInt64), VM.BasicTypeByKind(okInt64)], 2);
    NativeFeatureMethod(Feat, 'FOCUS', @GUIElement_Focus, nil, [], []);
    NativeFeatureMethod(Feat, 'INVALIDATE', @GUIElement_Invalidate, nil, [], []);

    if AControl then
      NativeFeatureMethod(Feat, 'INITIALIZE', @GUICustomControl_Initialize, nil, [], []);

    GUIM.AddType(Feat);
  end;

  procedure AddGUIVisual;
  begin
    AddVisualFeature('VISUAL', False);
    AddVisualFeature('CUSTOMCONTROL', True);
  end;

  procedure AddGUIEvents;
  var
    FuncProto: TTopazFunctionPrototype;
  begin
    FuncProto := Default(TTopazFunctionPrototype);
    FuncProto.Flags := [fpfVariadic];
    FuncProto.AddParam('ELEMENT', TTopazFunctionPrototypeParamProperty.Create(VM.BasicTypeByKind(okAuto), prfConst));
    FuncProto.AddParam('DETAILS', TTopazFunctionPrototypeParamProperty.Create(PropMapType, prfConst));
    FuncProto.UpdateHash;
    VM.AddEventType('GUIEVENT', FuncProto, GUIM.ID);
  end;

  procedure AddGUIFunction(const AName: UnicodeString; ACode: TTopazXFunctionOverloadCodePtr;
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
    Func.Overloads.Add(Overload);
    GUIM.AddVariable(Func);
  end;

  procedure AddGUIApp;
  var
    Typ: TTopazXTypeGUIApplication;
  begin
    Typ := TTopazXTypeGUIApplication.Create(VM);
    Typ.Setup;
    GUIM.AddType(Typ);
    GUIM.AddVariable(TTopazXVariable.Create('APPLICATION', Typ, Typ.DefaultValue));
  end;

  procedure AddGUIWindow;
  var
    Typ: TTopazXTypeGUIWindow;
  begin
    Typ := TTopazXTypeGUIWindow.Create(VM);
    Typ.Setup;
    Typ.AddFeature(BaseFeat);
    GUIM.AddType(Typ);
  end;

  procedure AddGUIContextMenu;
  var
    Typ: TTopazXTypeGUIContextMenu;
  begin
    Typ := TTopazXTypeGUIContextMenu.Create(VM);
    Typ.Setup;
    GUIM.AddType(Typ);
  end;

  procedure AddGUIMenuItem;
  var
    Typ: TTopazXTypeGUIMenuItem;
  begin
    Typ := TTopazXTypeGUIMenuItem.Create(VM);
    Typ.Setup;
    GUIM.AddType(Typ);
  end;

  procedure AddGUIMenu;
  var
    Typ: TTopazXTypeGUIMenu;
  begin
    Typ := TTopazXTypeGUIMenu.Create(VM);
    GUIM.AddType(Typ);
    Typ.Setup;
  end;

  procedure AddGUIActions;
  var
    ActionTyp: TTopazXTypeGUIAction;
    ListTyp: TTopazXTypeGUIActionList;
  begin
    ActionTyp := TTopazXTypeGUIAction.Create(VM);
    ActionTyp.Setup;
    GUIM.AddType(ActionTyp);

    ListTyp := TTopazXTypeGUIActionList.Create(VM);
    ListTyp.Setup;
    GUIM.AddType(ListTyp);
  end;

  procedure AddGUISupport;
  var
    Events: TTopazXTypeGUIEvents;
    Canvas: TTopazXTypeGUICanvas;
    Font: TTopazXTypeGUIFont;
    Image: TTopazXTypeGUIGraphic;
    Graphics: TTopazXTypeGUIGraphicList;
  begin
    VM.AddArrayType('GUITEXTSIZE', VM.BasicTypeByKind(okDouble).NameHash, TopazGUIHashModule);

    Events := TTopazXTypeGUIEvents.Create(VM);
    GUIM.AddType(Events);
    Canvas := TTopazXTypeGUICanvas.Create(VM);
    GUIM.AddType(Canvas);
    Font := TTopazXTypeGUIFont.Create(VM);
    GUIM.AddType(Font);
    Image := TTopazXTypeGUIGraphic.Create(VM);
    GUIM.AddType(Image);
    Graphics := TTopazXTypeGUIGraphicList.Create(VM);
    GUIM.AddType(Graphics);

    Events.Setup;
    Font.Setup;
    Canvas.Setup;
    Image.Setup;
    Graphics.Setup;
  end;

  procedure AddGUIEnums;
  begin
    VM.AddEnumType('GuiDisplay', ['Block', 'Flex', 'Grid', 'None'], [0, 1, 2, 3], TopazGUIHashModule);
    VM.AddEnumType('GuiPosition', ['Static', 'Relative', 'Absolute'], [0, 1, 2], TopazGUIHashModule);
    VM.AddEnumType('GuiFlexDirection', ['Row', 'RowReverse', 'Column', 'ColumnReverse'], [0, 1, 2, 3], TopazGUIHashModule);
    VM.AddEnumType('GuiFlexWrap', ['NoWrap', 'Wrap'], [0, 1], TopazGUIHashModule);
    VM.AddEnumType('GuiJustifyContent', ['Start', 'End', 'Center', 'SpaceBetween', 'SpaceAround', 'SpaceEvenly'], [0, 1, 2, 3, 4, 5], TopazGUIHashModule);
    VM.AddEnumType('GuiAlignment', ['Auto', 'Start', 'End', 'Center', 'Stretch'], [0, 1, 2, 3, 4], TopazGUIHashModule);
    VM.AddEnumType('GuiOverflow', ['Visible', 'Hidden', 'Scroll'], [0, 1, 2], TopazGUIHashModule);
  end;

  procedure AddGUIControls;
  const
    ControlNames: array[TTopazUIControlKind] of UnicodeString = (
      'Panel', 'TextLabel', 'Button', 'CheckBox', 'RadioButton', 'TextBox',
      'ComboBox', 'ListBox', 'Slider', 'ProgressBar', 'ToggleSwitch', 'Image',
      'ScrollView', 'TabControl', 'Separator', 'GroupBox',
      'ListView', 'TreeView', 'ToolBar', 'SpinEdit', 'StatusBar'
    );
    Controls: array[TTopazUIControlKind] of UnicodeString = (
      'PANEL', 'TEXTLABEL', 'BUTTON', 'CHECKBOX', 'RADIOBUTTON', 'TEXTBOX',
      'COMBOBOX', 'LISTBOX', 'SLIDER', 'PROGRESSBAR', 'TOGGLESWITCH', 'IMAGE',
      'SCROLLVIEW', 'TABCONTROL', 'SEPARATOR', 'GROUPBOX',
      'LISTVIEW', 'TREEVIEW', 'TOOLBAR', 'SPINEDIT', 'STATUSBAR'
    );
  var
    Kind: TTopazUIControlKind;
    Typ: TTopazXTypeGUIElement;
  begin
    for Kind := Low(TTopazUIControlKind) to High(TTopazUIControlKind) do begin
      Typ := TTopazXTypeGUIElement.Create(VM, Kind, Controls[Kind]);
      Typ.SourceName := ControlNames[Kind];
      GUIM.AddType(Typ);
      Typ.Setup;
    end;
  end;

begin
  GUIM := VM.Modules[TopazGUIHashModule];
  PropMapType := TTopazXTypeMap(VM.GetGlobalType(TopazGUIHashPropertyMap));

  AddBasicTypes;
  AddGUIBase;
  AddGUIVisual;
  AddGUIEvents;
  AddGUISupport;
  AddGUIApp;
  AddGUIMenuItem;
  AddGUIMenu;
  AddGUIWindow;
  AddGUIContextMenu;
  AddGUIActions;
  AddGUIControls;
  AddGUIEnums;
  AddGUIFunction('GETCLIPBOARDTEXT', @GUIGetClipboardText, [], [], VM.BasicTypeByKind(okUnicodeString));
  AddGUIFunction('SETCLIPBOARDTEXT', @GUISetClipboardText, ['TEXT'], [VM.BasicTypeByKind(okUnicodeString)], nil);
  AddGUIFunction('OPENURL', @GUIOpenUrl, ['URL'], [VM.BasicTypeByKind(okUnicodeString)], nil);
  AddGUIFunction('KEYPRESSED', @GUIKeyPressed, ['KEY'], [VM.BasicTypeByKind(okInt64)], VM.BasicTypeByKind(okBoolean));
end;

{$i inc/topaz.natives.dialogs.inc}
{$i inc/topaz.natives.system.inc}
{$i inc/topaz.natives.core.inc}
{$i inc/topaz.natives.data.inc}
{$i inc/topaz.natives.net.inc}
{$i inc/topaz.natives.language.inc}
{$i inc/topaz.natives.resources.inc}
{$i inc/topaz.natives.systeminfo.inc}
{$i inc/topaz.natives.services.inc}
{$i inc/topaz.natives.values.inc}
{$i inc/topaz.natives.processes.inc}
{$i inc/topaz.natives.streams.inc}
{$i inc/topaz.natives.lsp.inc}
{$i inc/topaz.natives.arrays.inc}

function GPUArrayData(AObject: TTopazXObject): TTopazXTypeArrayData;
var
  ObjectType: TTopazXType;
begin
  ObjectType := AObject.Typ.WithoutAlias;
  if ObjectType.CurrentKind <> okArray then
    raise ETopazRuntimeError.Create(recInvalidOperation,
      ['GPU math functions require typed vector or matrix values.']);
  Result := TTopazXTypeArrayData(AObject.TypData);
end;

function GPUArrayElementType(AObject: TTopazXObject): TTopazXType;
begin
  Result := TTopazXTypeArray(AObject.Typ.WithoutAlias).ArrayType;
end;

function GPUArrayDeclaredLength(AObject: TTopazXObject): SizeInt;
var
  TypeName: UnicodeString;
begin
  Result := 0;
  TypeName := TopazUpperCase(AObject.Typ.Name);
  case TypeName of
    'INTEGER2', 'SINGLE2', 'DOUBLE2': Result := 2;
    'INTEGER3', 'SINGLE3', 'DOUBLE3': Result := 3;
    'INTEGER4', 'SINGLE4', 'DOUBLE4': Result := 4;
    'INTEGER2X2', 'SINGLE2X2', 'DOUBLE2X2': Result := 4;
    'INTEGER3X3', 'SINGLE3X3', 'DOUBLE3X3': Result := 9;
    'INTEGER4X4', 'SINGLE4X4', 'DOUBLE4X4': Result := 16;
  end;
end;

function GPUReadInteger(AObject: TTopazXObject): LongInt;
var
  ObjectType: TTopazXType;
  Data: Pointer;
  MustFree: Boolean;
begin
  ObjectType := AObject.Typ.WithoutAlias;
  Data := ObjectType.GetExternalPointer(AObject, MustFree);
  try
    case ObjectType.CurrentKind of
      okByte: Result := PByte(Data)^;
      okShortInt: Result := PShortInt(Data)^;
      okWord: Result := PWord(Data)^;
      okSmallInt: Result := PSmallInt(Data)^;
      okLongWord: Result := LongInt(PLongWord(Data)^);
      okLongInt: Result := PLongInt(Data)^;
      else
        raise ETopazRuntimeError.Create(recInvalidOperation,
          ['GPU integer math requires integer elements.']);
    end;
  finally
    if MustFree then
      FreeMem(Data);
  end;
end;

function GPUReadNumber(AObject: TTopazXObject): Double;
var
  ObjectType: TTopazXType;
  Data: Pointer;
  MustFree: Boolean;
begin
  ObjectType := AObject.Typ.WithoutAlias;
  Data := ObjectType.GetExternalPointer(AObject, MustFree);
  try
    case ObjectType.CurrentKind of
      okByte: Result := PByte(Data)^;
      okShortInt: Result := PShortInt(Data)^;
      okWord: Result := PWord(Data)^;
      okSmallInt: Result := PSmallInt(Data)^;
      okLongWord: Result := PLongWord(Data)^;
      okLongInt: Result := PLongInt(Data)^;
      okSingle: Result := PSingle(Data)^;
      okDouble: Result := PDouble(Data)^;
      else
        raise ETopazRuntimeError.Create(recInvalidOperation,
          ['GPU math functions require integer or floating-point elements.']);
    end;
  finally
    if MustFree then
      FreeMem(Data);
  end;
end;

procedure GPUWriteNumber(AObject: TTopazXObject; AInteger: LongInt;
  AFloat: Double);
begin
  case AObject.Typ.WithoutAlias.CurrentKind of
    okByte: PByte(AObject.Data)^ := Byte(AInteger);
    okShortInt: PShortInt(AObject.Data)^ := ShortInt(AInteger);
    okWord: PWord(AObject.Data)^ := Word(AInteger);
    okSmallInt: PSmallInt(AObject.Data)^ := SmallInt(AInteger);
    okLongWord: PLongWord(AObject.Data)^ := LongWord(AInteger);
    okLongInt: PLongInt(AObject.Data)^ := AInteger;
    okSingle: PSingle(AObject.Data)^ := Single(AFloat);
    okDouble: PDouble(AObject.Data)^ := AFloat;
    else
      raise ETopazRuntimeError.Create(recInvalidOperation,
        ['GPU math functions require integer or floating-point elements.']);
  end;
end;

function GPUArrayDot(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  LeftData, RightData: TTopazXTypeArrayData;
  ElementType: TTopazXType;
  I: SizeInt;
  IntegerSum: LongWord;
  FloatSum: Double;
  LeftValue, RightValue: Double;
begin
  Result := False;
  if Length(AArguments) <> 2 then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);
  LeftData := GPUArrayData(AArguments[0]);
  RightData := GPUArrayData(AArguments[1]);
  if (LeftData.Size <> RightData.Size) or
     not (LeftData.Size in [2, 3, 4]) then
    raise ETopazRuntimeError.Create(recInvalidOperation,
      ['Dot requires matching vectors of size 2, 3, or 4.']);
  if ((GPUArrayDeclaredLength(AArguments[0]) > 0) and
      (LeftData.Size <> GPUArrayDeclaredLength(AArguments[0]))) or
     ((GPUArrayDeclaredLength(AArguments[1]) > 0) and
      (RightData.Size <> GPUArrayDeclaredLength(AArguments[1]))) then
    raise ETopazRuntimeError.Create(recInvalidOperation,
      ['Vector size does not match its Core.GPU type.']);
  ElementType := GPUArrayElementType(AArguments[0]);
  if ElementType.CurrentKind = okLongInt then begin
    IntegerSum := 0;
    for I := 0 to LeftData.Size - 1 do
      IntegerSum := LongWord((QWord(IntegerSum) +
        QWord(Int64(GPUReadInteger(LeftData[I])) *
          Int64(GPUReadInteger(RightData[I])))) and High(LongWord));
    AResult := TTopazXObject.New(VM, ElementType);
    PLongInt(AResult.Data)^ := LongInt(IntegerSum);
  end else begin
    FloatSum := 0;
    for I := 0 to LeftData.Size - 1 do begin
      LeftValue := GPUReadNumber(LeftData[I]);
      RightValue := GPUReadNumber(RightData[I]);
      FloatSum += LeftValue * RightValue;
    end;
    AResult := TTopazXObject.New(VM, ElementType);
    GPUWriteNumber(AResult, 0, FloatSum);
  end;
  Result := True;
end;

function GPUArrayCross(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  LeftData, RightData, ResultData: TTopazXTypeArrayData;
  ElementType: TTopazXType;
  A, B, C: array[0..2] of Double;
  IntegerA, IntegerB: array[0..2] of LongInt;
  I: SizeInt;
begin
  Result := False;
  if Length(AArguments) <> 2 then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);
  LeftData := GPUArrayData(AArguments[0]);
  RightData := GPUArrayData(AArguments[1]);
  if (LeftData.Size <> 3) or (RightData.Size <> 3) then
    raise ETopazRuntimeError.Create(recInvalidOperation,
      ['Cross requires two 3-dimensional vectors.']);
  if ((GPUArrayDeclaredLength(AArguments[0]) > 0) and
      (LeftData.Size <> GPUArrayDeclaredLength(AArguments[0]))) or
     ((GPUArrayDeclaredLength(AArguments[1]) > 0) and
      (RightData.Size <> GPUArrayDeclaredLength(AArguments[1]))) then
    raise ETopazRuntimeError.Create(recInvalidOperation,
      ['Vector size does not match its Core.GPU type.']);
  ElementType := GPUArrayElementType(AArguments[0]);
  for I := 0 to 2 do begin
    A[I] := GPUReadNumber(LeftData[I]);
    B[I] := GPUReadNumber(RightData[I]);
    if ElementType.CurrentKind = okLongInt then begin
      IntegerA[I] := GPUReadInteger(LeftData[I]);
      IntegerB[I] := GPUReadInteger(RightData[I]);
    end;
  end;
  C[0] := A[1] * B[2] - A[2] * B[1];
  C[1] := A[2] * B[0] - A[0] * B[2];
  C[2] := A[0] * B[1] - A[1] * B[0];
  AResult := TTopazXObject.New(VM, AArguments[0].Typ);
  ResultData := TTopazXTypeArrayData(AResult.TypData);
  ResultData.Resize(3);
  for I := 0 to 2 do
    if ElementType.CurrentKind = okLongInt then
      GPUWriteNumber(ResultData[I],
        LongInt(Int64(IntegerA[(I + 1) mod 3]) *
          IntegerB[(I + 2) mod 3] -
          Int64(IntegerA[(I + 2) mod 3]) *
          IntegerB[(I + 1) mod 3]), C[I])
    else
      GPUWriteNumber(ResultData[I], 0, C[I]);
  Result := True;
end;

function GPUMatrixMultiply(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  LeftData, RightData, ResultData: TTopazXTypeArrayData;
  ElementType: TTopazXType;
  N, Row, Column, K: SizeInt;
  IntegerSum: LongWord;
  FloatSum: Double;
  Product: Int64;
begin
  Result := False;
  if Length(AArguments) <> 2 then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);
  LeftData := GPUArrayData(AArguments[0]);
  RightData := GPUArrayData(AArguments[1]);
  if (LeftData.Size <> RightData.Size) or
     not (LeftData.Size in [4, 9, 16]) then
    raise ETopazRuntimeError.Create(recInvalidOperation,
      ['MatrixMultiply requires matching square matrices of size 2, 3, or 4.']);
  if ((GPUArrayDeclaredLength(AArguments[0]) > 0) and
      (LeftData.Size <> GPUArrayDeclaredLength(AArguments[0]))) or
     ((GPUArrayDeclaredLength(AArguments[1]) > 0) and
      (RightData.Size <> GPUArrayDeclaredLength(AArguments[1]))) then
    raise ETopazRuntimeError.Create(recInvalidOperation,
      ['Matrix dimensions do not match their Core.GPU types.']);
  case LeftData.Size of
    4: N := 2;
    9: N := 3;
    else N := 4;
  end;
  ElementType := GPUArrayElementType(AArguments[0]);
  AResult := TTopazXObject.New(VM, AArguments[0].Typ);
  ResultData := TTopazXTypeArrayData(AResult.TypData);
  ResultData.Resize(LeftData.Size);
  for Row := 0 to N - 1 do
    for Column := 0 to N - 1 do
      if ElementType.CurrentKind = okLongInt then begin
        IntegerSum := 0;
        for K := 0 to N - 1 do begin
          Product := Int64(GPUReadInteger(LeftData[Row * N + K])) *
            Int64(GPUReadInteger(RightData[K * N + Column]));
          IntegerSum := LongWord((QWord(IntegerSum) +
            QWord(Product)) and High(LongWord));
        end;
        GPUWriteNumber(ResultData[Row * N + Column],
          LongInt(IntegerSum), IntegerSum);
      end else begin
        FloatSum := 0;
        for K := 0 to N - 1 do
          FloatSum += GPUReadNumber(LeftData[Row * N + K]) *
            GPUReadNumber(RightData[K * N + Column]);
        GPUWriteNumber(ResultData[Row * N + Column], 0, FloatSum);
      end;
  Result := True;
end;

procedure RegisterStdGPU(AVM: TTopazVirtualMachineBase);
var
  VM: TTopazXVirtualMachine absolute AVM;
  Module: TTopazXModule;
  DotFunction, CrossFunction, MatrixFunction: TTopazXFunction;
  Overload: TTopazXFunctionInbuiltOverload;
  Prototype: TTopazFunctionPrototype;
  ArrayType, ElementType: TTopazXType;
  VectorSizes, MatrixSizes: array[0..2] of SizeInt;
  ScalarNames: array[0..2] of UnicodeString;
  ScalarName, ArrayName: UnicodeString;
  ScalarIndex, I: SizeInt;

  function GPUType(const AName: UnicodeString): TTopazXType;
  begin
    Result := TTopazXType(VM.GetType(Hash('CORE.GPU'),
      Hash(TopazUpperCase(AName))));
    if not Assigned(Result) then
      raise ETopazRuntimeError.Create(recInvalidOperation,
        ['Missing Core.GPU type ' + AName + '.']);
  end;

  procedure AddOverload(var AFunction: TTopazXFunction;
    const AName: UnicodeString; AArrayType, AReturnType: TTopazXType;
    ACode: TTopazXFunctionOverloadCodePtr);
  begin
    if not Assigned(AFunction) then begin
      AFunction := TTopazXFunction.Create(AName);
      Module.AddVariable(AFunction);
    end;
    Prototype := Default(TTopazFunctionPrototype);
    Prototype.Flags := [fpfInbuilt];
    Prototype.ReturnXType := AReturnType;
    Prototype.AddParam('A', TTopazFunctionPrototypeParamProperty.Create(
      AArrayType, prfConst));
    Prototype.AddParam('B', TTopazFunctionPrototypeParamProperty.Create(
      AArrayType, prfConst));
    Prototype.UpdateHash;
    Overload := TTopazXFunctionInbuiltOverload.Create(ACode, AName);
    Overload.Prototype := Prototype;
    AFunction.Overloads.Add(Overload);
  end;

begin
  Module := VM.Modules[Hash('CORE.GPU')];
  if not Assigned(Module) then
    raise ETopazRuntimeError.Create(recInvalidOperation,
      ['Core.GPU module is not initialized.']);
  DotFunction := nil;
  CrossFunction := nil;
  MatrixFunction := nil;
  ScalarNames[0] := 'Integer';
  ScalarNames[1] := 'Single';
  ScalarNames[2] := 'Double';
  VectorSizes[0] := 2;
  VectorSizes[1] := 3;
  VectorSizes[2] := 4;
  MatrixSizes[0] := 2;
  MatrixSizes[1] := 3;
  MatrixSizes[2] := 4;
  for ScalarIndex := Low(ScalarNames) to High(ScalarNames) do begin
    ScalarName := ScalarNames[ScalarIndex];
    ElementType := TTopazXType(VM.GetGlobalType(
      Hash(TopazUpperCase(ScalarName))));
    if not Assigned(ElementType) then
      raise ETopazRuntimeError.Create(recInvalidOperation,
        ['Missing scalar type ' + ScalarName + '.']);
    for I := Low(VectorSizes) to High(VectorSizes) do begin
      ArrayName := ScalarName + IntToStr(VectorSizes[I]);
      ArrayType := GPUType(ArrayName);
      AddOverload(DotFunction, 'Dot', ArrayType, ElementType, @GPUArrayDot);
    end;
    ArrayName := ScalarName + '3';
    ArrayType := GPUType(ArrayName);
    AddOverload(CrossFunction, 'Cross', ArrayType, ArrayType, @GPUArrayCross);
    for I := Low(MatrixSizes) to High(MatrixSizes) do begin
      ArrayName := ScalarName + IntToStr(MatrixSizes[I]) + 'x' +
        IntToStr(MatrixSizes[I]);
      ArrayType := GPUType(ArrayName);
      AddOverload(MatrixFunction, 'MatrixMultiply', ArrayType, ArrayType,
        @GPUMatrixMultiply);
    end;
  end;
end;


procedure RegisterComposedNatives(AVM: TTopazVirtualMachineBase);
var
  VM: TTopazXVirtualMachine;
  BytesType: TTopazXTypeAlias;
begin
  VM := TTopazXVirtualMachine(AVM);
  BytesType := TTopazXTypeAlias.Create('BYTES',
    TTopazXType(VM.GetGlobalType(Hash('BYTES'))));
  BytesType.VM := VM;
  BytesType.SourceName := 'Bytes';
  BytesType.Setup;
  VM.Modules[Hash('CORE.TYPES')].AddType(BytesType);

  RegisterResourceComponents(AVM);
  RegisterSystemInfoComponents(AVM);
  RegisterServiceComponents(AVM);
  RegisterValueComponents(AVM);
  RegisterProcessComponents(AVM);
  RegisterStreamComponents(AVM);
  RegisterLSPComponents(AVM);
  RegisterArrayStreams(AVM);
end;

initialization
  TopazGUIHashModule := Hash('CORE.GUI');
  TopazGUIHashColor := Hash('COLOR');
  TopazGUIHashPropertyMap := Hash('MAP(UNICODESTRING, AUTO)');
  TopazGUIHashStringArray := Hash('ARRAY(UNICODESTRING)');
  TopazGUIHashHandle := Hash('GUIHANDLE');
  TopazGUIHashEvents := Hash('GUIEVENTS');
  TopazGUIHashCanvas := Hash('CANVAS');
  TopazGUIHashRoot := Hash('ROOT');

  Randomize;

  {$if defined(Windows)}
  QueryPerformanceFrequency(OSTimeFrequency);
  {$endif}

  XMonoTimerValue := OSMonoTime;

finalization
  for LocI := 0 to High(LocCatalogs) do LocCatalogs[LocI].Free;
  LocCatalogs := nil;
  FreeAndNil(LangNatives);

end.
