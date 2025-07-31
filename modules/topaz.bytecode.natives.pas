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

procedure RegisterStdIO(AVM: TTopazVirtualMachineBase);

implementation

uses Topaz.ByteCode.Interpreter, Topaz.NativesAPI;

procedure XPrint(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject);
var
  i: SizeInt;
  txt: UnicodeString = '';
  seen: TTopazXObjectArray = nil;
begin
  for i := Low(AArguments) to High(AArguments) do
    txt += AArguments[i].AsString(seen);

  ConsoleWrite(txt);
end;

procedure XPrintLine(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject);
var
  i: SizeInt;
  txt: UnicodeString = '';
  seen: TTopazXObjectArray = nil;
begin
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


end.

