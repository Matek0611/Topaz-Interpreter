{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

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
