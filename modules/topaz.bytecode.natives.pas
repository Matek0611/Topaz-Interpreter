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
  Classes, SysUtils, Character, Math,
  {$if defined(Windows)}
  Windows, Signals,
  {$elseif defined(Unix)}
  BaseUnix, {$ifdef Darwin} MacOSAll, {$endif}
  {$endif}
  Topaz.SourceUtils, Topaz.FastContainers, Topaz.Regex, Topaz.ErrorCodes,
  Topaz.ByteCode.Types;

procedure RegisterStdSystem(AVM: TTopazVirtualMachineBase);
procedure RegisterStdIO(AVM: TTopazVirtualMachineBase);
procedure RegisterStdTypes(AVM: TTopazVirtualMachineBase);
procedure RegisterStdMath(AVM: TTopazVirtualMachineBase);
procedure RegisterStdRegex(AVM: TTopazVirtualMachineBase);
procedure RegisterStdGUI(AVM: TTopazVirtualMachineBase);

implementation

uses Topaz.ByteCode.Interpreter, Topaz.ByteCode.Emitter, Topaz.NativesAPI,
  Topaz.UI;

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

function XTicks(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject.New(TTopazXVirtualMachine(AVM), TTopazXType(AVM.GetGlobalType(TopazInbuiltBasicHashes[{$ifdef CPU64}okQWord{$else}okLongWord{$endif}])));
  {$ifdef CPU64}QWord{$else}LongWord{$endif}(AResult.Data^) := {$ifdef CPU64}GetTickCount64{$else}GetTickCount{$endif};
end;

{$if defined(Windows)}

var
  OSTimeFrequency: Int64;

function OSMonoTime: Int64; inline;
var
  Counter: Int64 = 0;
begin
  QueryPerformanceCounter(Counter);
  Result := Counter * 1000000000 div OSTimeFrequency;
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
    ]));
    grec.AddField(TTopazXTypeRecordField.Create(Hash('RFC4122'), [
      TTopazXTypeRecordField.Create(Hash('TIME_LOW'), vm.GlobalTypes[TopazInbuiltBasicHashes[okLongWord]]),
      TTopazXTypeRecordField.Create(Hash('TIME_MID'), vm.GlobalTypes[TopazInbuiltBasicHashes[okWord]]),
      TTopazXTypeRecordField.Create(Hash('TIME_HI_AND_VERSION'), vm.GlobalTypes[TopazInbuiltBasicHashes[okWord]]),
      TTopazXTypeRecordField.Create(Hash('CLOCK_SEQ_HI_AND_RESERVED'), vm.GlobalTypes[TopazInbuiltBasicHashes[okByte]]),
      TTopazXTypeRecordField.Create(Hash('CLOCK_SEQ_LOW'), vm.GlobalTypes[TopazInbuiltBasicHashes[okByte]]),
      TTopazXTypeRecordField.Create(Hash('NODE'), vm.GlobalTypes[TopazInbuiltBasicHashes[okByte]], 6)
    ]));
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
  VM.AddMapType('', TopazInbuiltBasicHashes[okAuto], TopazInbuiltBasicHashes[okAuto]);
  VM.AddAliasType('AUTOMAP', TopazBasicHashAutoMap);
  VM.AddMapType('', TopazInbuiltBasicHashes[okUnicodeString], TopazInbuiltBasicHashes[okAuto]);
  VM.AddAliasType('!MAPARGS', TopazBasicHashMapArgs);
  VM.AddArrayType('', TopazInbuiltBasicHashes[okAuto]);
  VM.AddMapType('', TopazInbuiltBasicHashes[okUnicodeString], TopazInbuiltBasicHashes[okUnicodeString]);
end;

procedure RegisterStdMath(AVM: TTopazVirtualMachineBase);
var
  VM: TTopazXVirtualMachine absolute AVM;
  MathM: TTopazXModule;
  DType: TTopazXTypeFloat;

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
    AddDoubleConst('NAN', NaN);
    AddDoubleConst('INFINITY', Infinity);
    AddDoubleConst('NEGATIVE_INFINITY', NegInfinity);
  end;

begin
  MathM := VM.Modules[Hash('CORE.MATH')];
  DType := TTopazXTypeFloat(VM.BasicTypeByKind(okDouble));

  AddConstants;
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

  TopazStrMap := TTopazXTypeMap(AVM.GetGlobalType(Hash('MAP(UNICODESTRING, UNICODESTRING)')));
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

procedure RegisterStdGUI(AVM: TTopazVirtualMachineBase);
var
  vm: TTopazXVirtualMachine absolute AVM;
  GUIM: TTopazXModule;
  PropMapType: TTopazXTypeMap;

  procedure AddBasicTypes;
  begin
    GUIM.AddType(TTopazXTypeAlias.Create('GUIHANDLE', vm.BasicTypeByKind(okQWord)));

  end;

  procedure AddGUIBase;
  var
    Feat: TTopazXTypeFeature;
    Func: TTopazXFunction;
    Ovrl: TTopazXFunctionInbuiltOverload;
    FuncProto: TTopazFunctionPrototype;
  begin
    Feat := TTopazXTypeFeature.Create;
    Feat.CustomName := 'GUIBASE';

    Feat.UsingFields.Add(TTopazXTypeFeatureUsingField.Create('HANDLE', GUIM.Types[Hash('GUIHANDLE')]));
    Feat.UsingFields.Add(TTopazXTypeFeatureUsingField.Create('MARGINS', PropMapType));
    Feat.UsingFields.Add(TTopazXTypeFeatureUsingField.Create('BOUNDS', PropMapType));
    Feat.UsingFields.Add(TTopazXTypeFeatureUsingField.Create('ADVANCEDTOUCH', vm.BasicTypeByKind(okBoolean)));

    FuncProto := Default(TTopazFunctionPrototype);
    FuncProto.Flags := [fpfMethod, fpfPublic, fpfInbuilt];
    FuncProto.AddParam('EVENT', TTopazFunctionPrototypeParamProperty.Create(PropMapType, prfConst));
    FuncProto.UpdateHash;

    Func := TTopazXFunction.Create('PROCESS');
    Ovrl := TTopazXFunctionInbuiltOverload.Create(@GUIBase_Process, 'PROCESS');
    Ovrl.Prototype := FuncProto;
    Func.Overloads.Add(Ovrl);
    Feat.Methods.Add(Func);

    FuncProto.Params.Names[0] := 'PROPERTIES';
    FuncProto.UpdateHash;

    Func := TTopazXFunction.Create('UPDATE');
    Ovrl := TTopazXFunctionInbuiltOverload.Create(@GUIBase_Update, 'UPDATE');
    Ovrl.Prototype := FuncProto;
    Func.Overloads.Add(Ovrl);
    Feat.Methods.Add(Func);

    FuncProto.Params.Names[0] := 'PATH';
    FuncProto.Params.Properties[0].XType := vm.BasicTypeByKind(okUnicodeString);
    FuncProto.ReturnXType := PropMapType;
    FuncProto.UpdateHash;

    Func := TTopazXFunction.Create('RETRIEVE');
    Ovrl := TTopazXFunctionInbuiltOverload.Create(@GUIBase_Retrieve, 'RETRIEVE');
    Ovrl.Prototype := FuncProto;
    Func.Overloads.Add(Ovrl);
    Feat.Methods.Add(Func);

    GUIM.AddType(Feat);
  end;

  procedure AddGUIEvents;
  var
    Feat: TTopazXTypeFeature;
    Func: TTopazXFunction;
    Ovrl: TTopazXFunctionInbuiltOverload;
    FuncProto: TTopazFunctionPrototype;
  begin
    Feat := TTopazXTypeFeature.Create;
    Feat.CustomName := 'GUIEVENTS';



    GUIM.AddType(Feat);
  end;

begin
  GUIM := vm.Modules[Hash('CORE.GUI')];
  PropMapType := TTopazXTypeMap(vm.GetGlobalType(Hash('MAP(UNICODESTRING, AUTO)')));

  AddBasicTypes;
  AddGUIBase;

end;

initialization
  Randomize;

  {$if defined(Windows)}
  QueryPerformanceFrequency(OSTimeFrequency);
  {$endif}

  XMonoTimerValue := OSMonoTime;

end.

