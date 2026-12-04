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
