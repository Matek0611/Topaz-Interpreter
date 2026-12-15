{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type

  { TSystemInfoNativeData }

  TSystemInfoNativeData = class(TTopazXObjectTypData)
  public
    Snapshot: TSystemInfoSnapshot;
    ItemIndex: SizeInt;
    Text: UnicodeString;
    Number: Int64;
    Availability: TSystemInfoAvailability;
    Captured: Boolean;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TSystemInfoNativeType }

  TSystemInfoNativeType = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine; const AName: UnicodeString); reintroduce;
    procedure Setup; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function DefaultValue: TTopazXObject; override;
  end;

{ TSystemInfoNativeData }

function TSystemInfoNativeData.Clone(ANewHost: TTopazXObject): TTopazXObjectTypData;
var
  CopyData: TSystemInfoNativeData;
begin
  CopyData := TSystemInfoNativeData.Create(ANewHost);
  CopyData.Snapshot := Snapshot;
  CopyData.ItemIndex := ItemIndex;
  CopyData.Text := Text;
  CopyData.Number := Number;
  CopyData.Availability := Availability;
  CopyData.Captured := Captured;
  Result := CopyData;
end;

function SystemInfoRawData(AObject: TTopazXObject): TSystemInfoNativeData;
begin
  if not Assigned(AObject) or not (AObject.TypData is TSystemInfoNativeData) then
    raise EArgumentException.Create(TopazMessage(tmExpectedASystemInformationComponent));
  Result := TSystemInfoNativeData(AObject.TypData);
end;

function SystemInfoData(AObject: TTopazXObject): TSystemInfoNativeData;
begin
  Result := SystemInfoRawData(AObject);
  if not Result.Captured then
    raise EInvalidOperation.Create(
        TopazMessage(tmSystemInformationSnapshotHasNotBeenCaptured));
end;

function SystemInfoObject(AVM: TTopazVirtualMachineBase; const AName: UnicodeString;
  AFrom: TSystemInfoNativeData): TTopazXObject;
var
  VM: TTopazXVirtualMachine absolute AVM;
  Data: TSystemInfoNativeData;
begin
  Result := TTopazXObject.New(VM, VM.Modules[Hash('CORE.OS')].Types[Hash(TopazUpperCase(AName))]);
  Data := SystemInfoRawData(Result);
  Data.Snapshot := AFrom.Snapshot;
  Data.ItemIndex := AFrom.ItemIndex;
  Data.Captured := AFrom.Captured;
end;

function SystemInfoCapture(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  SystemInfoRawData(AArguments[0]).Snapshot := CaptureSystemInfo;
  SystemInfoRawData(AArguments[0]).Captured := True;
  AResult := AArguments[0];
  Result := True;
end;

function SystemInfoOs(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SystemInfoObject(AVM, 'OsInfo', SystemInfoData(AArguments[0]));
  Result := True;
end;

function SystemInfoArch(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SystemInfoObject(AVM, 'ArchitectureInfo', SystemInfoData(AArguments[0]));
  Result := True;
end;

function SystemInfoCpu(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SystemInfoObject(AVM, 'CpuInfo', SystemInfoData(AArguments[0]));
  Result := True;
end;

function SystemInfoGpus(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SystemInfoObject(AVM, 'GpuList', SystemInfoData(AArguments[0]));
  Result := True;
end;

function SystemInfoFamily(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SysStr(AVM, SystemInfoData(AArguments[0]).Snapshot.OsFamily);
  Result := True;
end;

function SystemInfoOsName(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SysStr(AVM, SystemInfoData(AArguments[0]).Snapshot.OsName);
  Result := True;
end;

function SystemInfoKernelName(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SysStr(AVM, SystemInfoData(AArguments[0]).Snapshot.KernelName);
  Result := True;
end;

function SystemInfoOsVersion(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Source: TSystemInfoNativeData;
begin
  Source := SystemInfoData(AArguments[0]);
  AResult := SystemInfoObject(AVM, 'VersionInfo', Source);
  SystemInfoData(AResult).Text := Source.Snapshot.OsVersion;
  SystemInfoData(AResult).Availability := Source.Snapshot.OsVersionAvailability;
  Result := True;
end;

function SystemInfoKernelVersion(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Source: TSystemInfoNativeData;
begin
  Source := SystemInfoData(AArguments[0]);
  AResult := SystemInfoObject(AVM, 'VersionInfo', Source);
  SystemInfoData(AResult).Text := Source.Snapshot.KernelVersion;
  SystemInfoData(AResult).Availability := siaAvailable;
  Result := True;
end;

function SystemInfoRawText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  if SystemInfoData(AArguments[0]).Availability <> siaAvailable then
    raise EInvalidOperation.Create(TopazMessage(tmVersionIsUnavailable));
  AResult := SysStr(AVM, SystemInfoData(AArguments[0]).Text);
  Result := True;
end;

function SystemInfoProcessArch(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SysStr(AVM, SystemInfoData(AArguments[0]).Snapshot.ProcessArchitecture);
  Result := True;
end;

function SystemInfoOsArch(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SysStr(AVM, SystemInfoData(AArguments[0]).Snapshot.OperatingSystemArchitecture);
  Result := True;
end;

function SystemInfoNativeArch(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SysStr(AVM, SystemInfoData(AArguments[0]).Snapshot.NativeArchitecture);
  Result := True;
end;

function SystemInfoPointerBits(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SysInt(AVM, SystemInfoData(AArguments[0]).Snapshot.PointerBits);
  Result := True;
end;

function SystemInfoByteOrder(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SysStr(AVM, SystemInfoData(AArguments[0]).Snapshot.ByteOrder);
  Result := True;
end;

function SystemInfoCpuVendor(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SysStr(AVM, SystemInfoData(AArguments[0]).Snapshot.CpuVendor);
  Result := True;
end;

function SystemInfoCpuModel(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SysStr(AVM, SystemInfoData(AArguments[0]).Snapshot.CpuModel);
  Result := True;
end;

function SystemInfoCpuIdentityAvailability(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  AResult := SysStr(AVM, SystemInfoAvailabilityName(SystemInfoData(AArguments[0]).Snapshot.CpuIdentity));
  Result := True;
end;

function SystemInfoTopology(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SystemInfoObject(AVM, 'CpuTopology', SystemInfoData(AArguments[0]));
  Result := True;
end;

function SystemInfoLogicalCount(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SysInt(AVM, SystemInfoData(AArguments[0]).Snapshot.LogicalProcessorCount);
  Result := True;
end;

function SystemInfoGpuAvailability(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SysStr(AVM, SystemInfoAvailabilityName(SystemInfoData(AArguments[0]).Snapshot.GpuAvailability));
  Result := True;
end;

function SystemInfoGpuCount(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TSystemInfoNativeData;
begin
  Data := SystemInfoData(AArguments[0]);
  if Data.Snapshot.GpuAvailability <> siaAvailable then
    raise EInvalidOperation.Create(TopazMessage(tmGPUEnumerationIsUnavailable));
  AResult := SysInt(AVM, Length(Data.Snapshot.Gpus));
  Result := True;
end;

function SystemInfoGpuGet(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TSystemInfoNativeData;
  Index: Int64;
begin
  Data := SystemInfoData(AArguments[0]);
  if Data.Snapshot.GpuAvailability <> siaAvailable then
    raise EInvalidOperation.Create(TopazMessage(tmGPUEnumerationIsUnavailable));
  Index := SysIntArg(AArguments, 1);
  if (Index < 0) or (Index >= Length(Data.Snapshot.Gpus)) then
    raise ERangeError.Create(TopazMessage(tmGPUIndexOutOfBounds));
  AResult := SystemInfoObject(AVM, 'GpuInfo', Data);
  SystemInfoData(AResult).ItemIndex := Index;
  Result := True;
end;

function SystemInfoGpuName(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Data: TSystemInfoNativeData;
begin
  Data := SystemInfoData(AArguments[0]);
  AResult := SysStr(AVM, Data.Snapshot.Gpus[Data.ItemIndex].Name);
  Result := True;
end;

function SystemInfoGpuVendor(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Data: TSystemInfoNativeData;
begin
  Data := SystemInfoData(AArguments[0]);
  AResult := SysStr(AVM, Data.Snapshot.Gpus[Data.ItemIndex].Vendor);
  Result := True;
end;

function SystemInfoGpuKind(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Data: TSystemInfoNativeData;
begin
  Data := SystemInfoData(AArguments[0]);
  AResult := SysStr(AVM, Data.Snapshot.Gpus[Data.ItemIndex].Kind);
  Result := True;
end;

function SystemInfoGpuId(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject; ADevice: Boolean): Boolean;
var
  Data, Value: TSystemInfoNativeData;
begin
  Data := SystemInfoData(AArguments[0]);
  AResult := SystemInfoObject(AVM, 'SystemInfoIntegerResult', Data);
  Value := SystemInfoData(AResult);
  Value.Availability := Data.Snapshot.Gpus[Data.ItemIndex].Identifiers;
  if ADevice then
    Value.Number := Data.Snapshot.Gpus[Data.ItemIndex].DeviceId
  else
    Value.Number := Data.Snapshot.Gpus[Data.ItemIndex].VendorId;
  Result := True;
end;

function SystemInfoGpuVendorId(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := SystemInfoGpuId(AVM, AArguments, AResult, False);
end;

function SystemInfoGpuDeviceId(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := SystemInfoGpuId(AVM, AArguments, AResult, True);
end;

function SystemInfoGpuMemory(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Data: TSystemInfoNativeData;
begin
  Data := SystemInfoData(AArguments[0]);
  AResult := SystemInfoObject(AVM, 'GpuMemoryInfo', Data);
  SystemInfoData(AResult).Availability := Data.Snapshot.Gpus[Data.ItemIndex].MemoryAvailability;
  Result := True;
end;

function SystemInfoGpuCapacity(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject;
  AKind: Integer): Boolean;
var
  Data, Value: TSystemInfoNativeData;
  Gpu: TSystemInfoGpu;
  Bytes: QWord;
begin
  Data := SystemInfoData(AArguments[0]);
  Gpu := Data.Snapshot.Gpus[Data.ItemIndex];
  AResult := SystemInfoObject(AVM, 'SystemInfoIntegerResult', Data);
  Value := SystemInfoData(AResult);
  Value.Availability := Gpu.MemoryAvailability;
  if Value.Availability = siaAvailable then begin
    case AKind of
      0: Bytes := Gpu.DedicatedVideoBytes;
      1: Bytes := Gpu.DedicatedSystemBytes;
      2: Bytes := Gpu.SharedSystemBytes;
    else
      raise EArgumentException.Create(TopazMessage(tmUnknownGPUMemoryCapacity));
    end;
    if Bytes > QWord(High(Int64)) then
      raise ERangeError.Create(
          TopazMessage(tmReportedGPUCapacityExceedsTheSupportedInteger));
    Value.Number := Int64(Bytes);
  end;
  Result := True;
end;

function SystemInfoGpuDedicatedVideo(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  Result := SystemInfoGpuCapacity(AVM, AArguments, AResult, 0);
end;

function SystemInfoGpuDedicatedSystem(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  Result := SystemInfoGpuCapacity(AVM, AArguments, AResult, 1);
end;

function SystemInfoGpuSharedSystem(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  Result := SystemInfoGpuCapacity(AVM, AArguments, AResult, 2);
end;

function SystemInfoResultAvailability(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  AResult := SysStr(AVM, SystemInfoAvailabilityName(SystemInfoData(AArguments[0]).Availability));
  Result := True;
end;

function SystemInfoResultInteger(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var Data: TSystemInfoNativeData;
begin
  Data := SystemInfoData(AArguments[0]);
  if Data.Availability <> siaAvailable then
    raise EInvalidOperation.Create(TopazMessage(tmSystemInformationValueIsUnavailable));
  AResult := SysInt(AVM, Data.Number);
  Result := True;
end;

{ TSystemInfoNativeType }

constructor TSystemInfoNativeType.Create(AVM: TTopazXVirtualMachine;
  const AName: UnicodeString);
begin
  inherited Create;
  FVM := AVM;
  FCustomName := TopazUpperCase(AName);
  SourceName := AName;
end;

procedure TSystemInfoNativeType.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);
  AObject.TypData := TSystemInfoNativeData.Create(AObject);
end;

procedure TSystemInfoNativeType.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;
  inherited FinalizeObject(AObject);
end;

function TSystemInfoNativeType.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

procedure TSystemInfoNativeType.Setup;
var
  StrType, IntType: TTopazXType;
  M: TTopazXModule;
begin
  inherited Setup;
  M := VM.Modules[Hash('CORE.OS')];
  StrType := VM.BasicTypeByKind(okUnicodeString);
  IntType := VM.BasicTypeByKind(okInt64);
  if SourceName = 'SystemInfo' then begin
    NativeMethod(Self, 'Capture', @SystemInfoCapture, Self, [], [], 0, True);
    NativeProperty(VM, Self, 'Os', M.Types[Hash('OSINFO')], @SystemInfoOs, nil);
    NativeProperty(VM, Self, 'Architecture', M.Types[Hash('ARCHITECTUREINFO')], @SystemInfoArch, nil);
    NativeProperty(VM, Self, 'Cpu', M.Types[Hash('CPUINFO')], @SystemInfoCpu, nil);
    NativeMethod(Self, 'TryGetGpus', @SystemInfoGpus, M.Types[Hash('GPULIST')], [], []);
  end else if SourceName = 'OsInfo' then begin
    NativeProperty(VM, Self, 'Family', StrType, @SystemInfoFamily, nil);
    NativeProperty(VM, Self, 'Name', StrType, @SystemInfoOsName, nil);
    NativeProperty(VM, Self, 'Version', M.Types[Hash('VERSIONINFO')], @SystemInfoOsVersion, nil);
    NativeProperty(VM, Self, 'KernelName', StrType, @SystemInfoKernelName, nil);
    NativeProperty(VM, Self, 'KernelVersion', M.Types[Hash('VERSIONINFO')], @SystemInfoKernelVersion, nil);
  end else if SourceName = 'VersionInfo' then begin
    NativeProperty(VM, Self, 'Availability', StrType, @SystemInfoResultAvailability, nil);
    NativeProperty(VM, Self, 'RawText', StrType, @SystemInfoRawText, nil);
  end else if SourceName = 'ArchitectureInfo' then begin
    NativeProperty(VM, Self, 'ProcessArchitecture', StrType, @SystemInfoProcessArch, nil);
    NativeProperty(VM, Self, 'OperatingSystemArchitecture', StrType, @SystemInfoOsArch, nil);
    NativeProperty(VM, Self, 'NativeArchitecture', StrType, @SystemInfoNativeArch, nil);
    NativeProperty(VM, Self, 'PointerBits', IntType, @SystemInfoPointerBits, nil);
    NativeProperty(VM, Self, 'ByteOrder', StrType, @SystemInfoByteOrder, nil);
  end else if SourceName = 'CpuInfo' then begin
    NativeProperty(VM, Self, 'Vendor', StrType, @SystemInfoCpuVendor, nil);
    NativeProperty(VM, Self, 'ModelName', StrType, @SystemInfoCpuModel, nil);
    NativeProperty(VM, Self, 'IdentityAvailability', StrType, @SystemInfoCpuIdentityAvailability, nil);
    NativeProperty(VM, Self, 'Topology', M.Types[Hash('CPUTOPOLOGY')], @SystemInfoTopology, nil);
  end else if SourceName = 'CpuTopology' then begin
    NativeProperty(VM, Self, 'LogicalProcessorCount', IntType, @SystemInfoLogicalCount, nil);
  end else if SourceName = 'GpuList' then begin
    NativeProperty(VM, Self, 'Availability', StrType, @SystemInfoGpuAvailability, nil);
    NativeProperty(VM, Self, 'Count', IntType, @SystemInfoGpuCount, nil);
    NativeMethod(Self, 'Get', @SystemInfoGpuGet, M.Types[Hash('GPUINFO')], ['Index'], [IntType]);
  end else if SourceName = 'GpuInfo' then begin
    NativeProperty(VM, Self, 'Name', StrType, @SystemInfoGpuName, nil);
    NativeProperty(VM, Self, 'Vendor', StrType, @SystemInfoGpuVendor, nil);
    NativeProperty(VM, Self, 'Kind', StrType, @SystemInfoGpuKind, nil);
    NativeMethod(Self, 'TryGetVendorId', @SystemInfoGpuVendorId, M.Types[Hash('SYSTEMINFOINTEGERRESULT')], [],
      []);
    NativeMethod(Self, 'TryGetDeviceId', @SystemInfoGpuDeviceId, M.Types[Hash('SYSTEMINFOINTEGERRESULT')], [],
      []);
    NativeMethod(Self, 'TryGetMemoryInfo', @SystemInfoGpuMemory, M.Types[Hash('GPUMEMORYINFO')], [], []);
  end else if SourceName = 'GpuMemoryInfo' then begin
    NativeProperty(VM, Self, 'Availability', StrType, @SystemInfoResultAvailability, nil);
    NativeMethod(Self, 'TryGetDedicatedVideoBytes', @SystemInfoGpuDedicatedVideo,
      M.Types[Hash('SYSTEMINFOINTEGERRESULT')], [], []);
    NativeMethod(Self, 'TryGetDedicatedSystemBytes', @SystemInfoGpuDedicatedSystem,
      M.Types[Hash('SYSTEMINFOINTEGERRESULT')], [], []);
    NativeMethod(Self, 'TryGetSharedSystemBytes', @SystemInfoGpuSharedSystem,
      M.Types[Hash('SYSTEMINFOINTEGERRESULT')], [], []);
  end else if SourceName = 'SystemInfoIntegerResult' then begin
    NativeProperty(VM, Self, 'Availability', StrType, @SystemInfoResultAvailability, nil);
    NativeProperty(VM, Self, 'Value', IntType, @SystemInfoResultInteger, nil);
  end;
end;

procedure RegisterSystemInfoComponents(AVM: TTopazVirtualMachineBase);
const
  Names: array[0..9] of UnicodeString = ('SystemInfo', 'OsInfo', 'VersionInfo',
    'ArchitectureInfo', 'CpuInfo', 'CpuTopology', 'GpuList', 'GpuInfo',
    'SystemInfoIntegerResult', 'GpuMemoryInfo');
var
  VM: TTopazXVirtualMachine absolute AVM;
  M: TTopazXModule;
  Types: array[0..9] of TSystemInfoNativeType;
  I: SizeInt;
begin
  M := VM.Modules[Hash('CORE.OS')];
  for I := Low(Names) to High(Names) do begin
    Types[I] := TSystemInfoNativeType.Create(VM, Names[I]);
    M.AddType(Types[I]);
  end;
  for I := Low(Types) to High(Types) do
    Types[I].Setup;
end;
