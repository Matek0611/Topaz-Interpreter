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
  AResult := TTopazXObject.Create(TTopazXType(AVM.GetGlobalType(TopazInbuiltBasicHashes[{$ifdef CPU64}okQWord{$else}okLongWord{$endif}])));
  {$ifdef CPU64}QWord{$else}LongWord{$endif}(AResult.Data^) := {$ifdef CPU64}GetTickCount64{$else}GetTickCount{$endif};
end;

{$if defined(Windows)}

var
  OSTimeFrequency: Int64;

function OSMonoTime: UInt64; inline;
var
  Counter: Int64;
begin
  QueryPerformanceCounter(Counter);
  Result := UInt64(Counter * UInt64(1000000000)) div OSTimeFrequency;
end;

{$elseif defined(UNIX)}

const
  CLOCK_MONOTONIC = 1;

function clock_gettime(clk_id: LongInt; tp: ptimespec): LongInt; cdecl; external 'c';

function OSMonoTime: UInt64; inline;
var
  ts: timespec;
begin
  clock_gettime(CLOCK_MONOTONIC, @ts);
  Result := UInt64(ts.tv_sec * UInt64(1000000000)) + ts.tv_nsec;
end;

{$else}

function OSMonoTime: UInt64; inline;
begin
  Result := GetTickCount64;
end;

{$endif}

function XMonoTime(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject.Create(TTopazXType(AVM.GetGlobalType(TopazInbuiltBasicHashes[okQWord])));
  UInt64(AResult.Data^) := OSMonoTime;
end;

threadvar
  XMonoTimerValue: UInt64;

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
  AResult := TTopazXObject.Create(TTopazXType(AVM.GetGlobalType(TopazInbuiltBasicHashes[okQWord])));
  UInt64(AResult.Data^) := OSMonoTime - XMonoTimerValue;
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
  i: SizeInt;
  txt: UnicodeString = '';
  seen: TTopazXObjectArray = nil;
begin
  Result := True;

  for i := Low(AArguments) to High(AArguments) do
    txt += AArguments[i].AsString(seen);

  ConsoleWrite(txt);
end;

function XPrintLine(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  i: SizeInt;
  txt: UnicodeString = '';
  seen: TTopazXObjectArray = nil;
begin
  Result := True;

  for i := Low(AArguments) to High(AArguments) do
    txt += AArguments[i].AsString(seen);

  ConsoleWriteLine(txt);
end;

function XScan(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  c: System.WideChar = #0;
begin
  Result := True;

  try
    c := ConsoleReadChar;
  except
    Result := False;
    raise;
  end;

  AResult := TTopazXTypeChar(AVM.GetGlobalType(TopazInbuiltBasicHashes[okWideChar])).CreateObjectWideChar(c);
  TTopazXVirtualMachine(AVM).GC.Add(AResult);
end;

function XScanLine(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  txt: UnicodeString = '';
begin
  Result := True;

  try
    txt := ConsoleReadLine;
  except
    Result := False;
    raise;
  end;

  AResult := TTopazXTypeString(AVM.GetGlobalType(TopazInbuiltBasicHashes[okUnicodeString])).CreateObjectUnicode(txt);
  TTopazXVirtualMachine(AVM).GC.Add(AResult);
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
  vm: TTopazXVirtualMachine absolute AVM;
begin
  vm.AddMapType('', TopazInbuiltBasicHashes[okAuto], TopazInbuiltBasicHashes[okAuto]);
  vm.AddAliasType('AUTOMAP', TopazBasicHashAutoMap);
  vm.AddMapType('', TopazInbuiltBasicHashes[okUnicodeString], TopazInbuiltBasicHashes[okAuto]);
  vm.AddAliasType('!MAPARGS', TopazBasicHashMapArgs);

end;

procedure RegisterStdRegex(AVM: TTopazVirtualMachineBase);
var
  vm: TTopazXVirtualMachine absolute AVM;
begin

end;

procedure RegisterStdGUI(AVM: TTopazVirtualMachineBase);
var
  vm: TTopazXVirtualMachine absolute AVM;
begin

end;

initialization
  Randomize;

  {$if defined(Windows)}
  QueryPerformanceFrequency(OSTimeFrequency);
  {$endif}

  XMonoTimerValue := OSMonoTime;

end.

