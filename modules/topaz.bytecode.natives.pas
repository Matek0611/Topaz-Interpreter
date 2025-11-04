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
  Classes, SysUtils, Character,
  {$ifdef windows}
  Signals,
  {$else}
  BaseUnix,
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

procedure RegisterStdSystem(AVM: TTopazVirtualMachineBase);
var
  vm: TTopazXVirtualMachine absolute AVM;
  sysm: TTopazXModule;
  typ: TTopazXType;
  grec: TTopazXTypeRecord;
begin
  sysm := vm.Modules[Hash('SYSTEM')];

  with sysm do begin
    typ := {$ifdef Windows}TTopazXTypeNatural{$else}TTopazXTypeInteger{$endif}.Create({$ifdef CPU64}tnsLong{$else}tnsNormal{$endif});
    typ.CustomName := 'HANDLE';
    AddType(typ);

    //...
  end;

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

procedure RegisterStdIO(AVM: TTopazVirtualMachineBase);
var
  vm: TTopazXVirtualMachine absolute AVM;
  fvar: TTopazXFunction;
  fov: TTopazXFunctionOverload;
  fproto: TTopazFunctionPrototype;
begin
  if not Assigned(vm) then
    exit;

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


end.

