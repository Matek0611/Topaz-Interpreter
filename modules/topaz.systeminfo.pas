{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

unit Topaz.SystemInfo;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Topaz.ErrorMessages;

type

  { TSystemInfoAvailability }

  TSystemInfoAvailability = (siaAvailable, siaUnsupported, siaNotReported,
    siaPermissionDenied);

  { TSystemInfoGpu }

  TSystemInfoGpu = record
    Name, Vendor, Kind: UnicodeString;
    VendorId, DeviceId: Cardinal;
    Identifiers: TSystemInfoAvailability;
    DedicatedVideoBytes, DedicatedSystemBytes, SharedSystemBytes: QWord;
    MemoryAvailability: TSystemInfoAvailability;
  end;

  { TSystemInfoGpuArray }

  TSystemInfoGpuArray = array of TSystemInfoGpu;

  { TSystemInfoSnapshot }

  TSystemInfoSnapshot = record
    OsFamily, OsName, OsVersion, KernelName, KernelVersion: UnicodeString;
    DistributionId, DistributionVersion: UnicodeString;
    OsVersionAvailability: TSystemInfoAvailability;
    ProcessArchitecture, OperatingSystemArchitecture, NativeArchitecture: UnicodeString;
    CpuVendor, CpuModel: UnicodeString;
    CpuIdentity: TSystemInfoAvailability;
    LogicalProcessorCount, PointerBits: Integer;
    ByteOrder: UnicodeString;
    GpuAvailability: TSystemInfoAvailability;
    Gpus: TSystemInfoGpuArray;
  end;

function SystemInfoAvailabilityName(AValue: TSystemInfoAvailability): UnicodeString;
function SystemInfoArchitecture(const AValue: UnicodeString): UnicodeString;
function SystemInfoOsReleaseValue(const AContent, AKey: UnicodeString): UnicodeString;
function CaptureSystemInfo: TSystemInfoSnapshot;

implementation

uses
  Topaz.NativesAPI, Classes
  {$ifdef Windows}, Windows, Registry{$endif}
  {$ifdef Unix}, BaseUnix{$endif};

function SystemInfoAvailabilityName(AValue: TSystemInfoAvailability): UnicodeString;
begin
  case AValue of
    siaAvailable: Result := 'Available';
    siaUnsupported: Result := 'Unsupported';
    siaNotReported: Result := 'NotReported';
    siaPermissionDenied: Result := 'PermissionDenied';
  end;
end;

function SystemInfoArchitecture(const AValue: UnicodeString): UnicodeString;
var
  S: UnicodeString;
begin
  S := LowerCase(AValue);
  if (S = 'x86_64') or (S = 'amd64') or (S = 'x64') then Result := 'X64'
  else if (S = 'i386') or (S = 'i486') or (S = 'i586') or (S = 'i686') or
    (S = 'x86') then Result := 'X86'
  else if (S = 'aarch64') or (S = 'arm64') then Result := 'Arm64'
  else if (S = 'arm') or (Copy(S, 1, 4) = 'armv') then Result := 'Arm32'
  else if S = 'riscv64' then Result := 'RiscV64'
  else Result := 'Unknown';
end;

function SystemInfoOsReleaseValue(const AContent, AKey: UnicodeString): UnicodeString;
var
  Lines: TStringList;
  I, P, J: SizeInt;
  Line, Value: UnicodeString;
  Quote: WideChar;
begin
  Result := '';
  Lines := TStringList.Create;
  try
    Lines.Text := UTF8Encode(AContent);
    for I := 0 to Lines.Count - 1 do begin
      Line := Trim(TopazUTF8Decode(Lines[I]));
      if (Line = '') or (Line[1] = '#') then continue;
      P := Pos('=', Line);
      if P = 0 then raise EConvertError.Create(TopazMessage(tmMalformedOsReleaseLine));
      if Copy(Line, 1, P - 1) <> AKey then continue;
      Value := Copy(Line, P + 1, MaxInt);
      if (Length(Value) > 0) and ((Value[1] = '"') or (Value[1] = '''')) then begin
        Quote := Value[1];
        if (Length(Value) < 2) or (Value[Length(Value)] <> Quote) then
          raise EConvertError.Create(TopazMessage(tmMalformedQuotedOsReleaseValue));
        Delete(Value, Length(Value), 1);
        Delete(Value, 1, 1);
        if Quote = '"' then begin
          J := 1;
          while J < Length(Value) do begin
            if (Value[J] = '\') and (Value[J + 1] in ['\', '"', '$', '`']) then
              Delete(Value, J, 1);
            Inc(J);
          end;
        end;
      end;
      Result := Value;
    end;
  finally
    Lines.Free;
  end;
end;

{$ifdef Windows}
type

  { TRtlVersionInfo }

  TRtlVersionInfo = record
    Size, Major, Minor, Build, Platform: Cardinal;
    ServicePack: array[0..127] of WideChar;
  end;

  { TRtlGetVersion }

  TRtlGetVersion = function(var AVersion: TRtlVersionInfo): LongInt; stdcall;

  { TDxgiAdapterDesc1 }

  TDxgiAdapterDesc1 = record
    Description: array[0..127] of WideChar;
    VendorId, DeviceId, SubSysId, Revision: Cardinal;
    DedicatedVideoMemory, DedicatedSystemMemory, SharedSystemMemory: PtrUInt;
    AdapterLuid: Int64;
    Flags: Cardinal;
  end;

  { TComVTable }

  TComVTable = array[0..15] of Pointer;

  { PComVTable }

  PComVTable = ^TComVTable;

  { PPComVTable }

  PPComVTable = ^PComVTable;

  { TDxgiCreateFactory }

  TDxgiCreateFactory = function(const AIid: TGuid; out AFactory: Pointer): LongInt; stdcall;

  { TComRelease }

  TComRelease = function(AThis: Pointer): Cardinal; stdcall;

  { TDxgiEnumAdapters }

  TDxgiEnumAdapters = function(AThis: Pointer; AIndex: Cardinal; out AAdapter: Pointer): LongInt; stdcall;

  { TDxgiGetDesc }

  TDxgiGetDesc = function(AThis: Pointer; out ADesc: TDxgiAdapterDesc1): LongInt; stdcall;

  { TIsWow64Process2 }

  TIsWow64Process2 = function(AProcess: THandle; out AProcessMachine,
    ANativeMachine: Word): LongBool; stdcall;

  { TGetActiveProcessorCount }

  TGetActiveProcessorCount = function(AGroup: Word): Cardinal; stdcall;

const
  Factory1Guid: TGuid = '{770AAE78-F26F-4DBA-A829-253C83D1B387}';
  DxgiNotFound = LongInt($887A0002);

function WindowsArchitecture(ACode: Word): UnicodeString;
begin
  case ACode of
    0: Result := 'X86';
    5: Result := 'Arm32';
    9: Result := 'X64';
    12: Result := 'Arm64';
  else
    Result := 'Unknown';
  end;
end;

function WindowsMachineArchitecture(ACode: Word): UnicodeString;
begin
  case ACode of
    $014c: Result := 'X86';
    $8664: Result := 'X64';
    $01c4: Result := 'Arm32';
    $aa64: Result := 'Arm64';
  else
    Result := 'Unknown';
  end;
end;

procedure CaptureWindowsGpus(var AResult: TSystemInfoSnapshot);
var
  Lib: HMODULE;
  CreateFactory: TDxgiCreateFactory;
  Factory, Adapter: Pointer;
  Desc: TDxgiAdapterDesc1;
  Status: LongInt;
  I, N: Cardinal;
begin
  AResult.GpuAvailability := siaUnsupported;
  Lib := LoadLibraryW('dxgi.dll');
  if Lib = 0 then exit;
  try
    Pointer(CreateFactory) := GetProcAddress(Lib, 'CreateDXGIFactory1');
    if not Assigned(CreateFactory) then exit;
    Factory := nil;
    Status := CreateFactory(Factory1Guid, Factory);
    if Status < 0 then
      raise Exception.Create(
          TopazMessage(tmCreateDXGIFactory1Failed8x, [Cardinal(Status)]));
    try
      I := 0;
      while True do begin
        Adapter := nil;
        Status := TDxgiEnumAdapters(PPComVTable(Factory)^^[12])(Factory, I, Adapter);
        if Status = DxgiNotFound then break;
        if Status < 0 then
          raise Exception.Create(
              TopazMessage(tmEnumAdapters1Failed8x, [Cardinal(Status)]));
        try
          FillChar(Desc, SizeOf(Desc), 0);
          Status := TDxgiGetDesc(PPComVTable(Adapter)^^[10])(Adapter, Desc);
          if Status < 0 then
            raise Exception.Create(TopazMessage(tmGetDesc1Failed8x, [Cardinal(Status)]));
          N := Length(AResult.Gpus);
          SetLength(AResult.Gpus, N + 1);
          AResult.Gpus[N].Name := UnicodeString(PWideChar(@Desc.Description[0]));
          AResult.Gpus[N].Vendor := 'Unknown';
          case Desc.VendorId of
            $1002, $1022: AResult.Gpus[N].Vendor := 'Amd';
            $10DE: AResult.Gpus[N].Vendor := 'Nvidia';
            $8086: AResult.Gpus[N].Vendor := 'Intel';
            $1414: AResult.Gpus[N].Vendor := 'Microsoft';
          end;
          AResult.Gpus[N].Kind := 'Unknown';
          if (Desc.Flags and 2) <> 0 then AResult.Gpus[N].Kind := 'Software';
          AResult.Gpus[N].VendorId := Desc.VendorId;
          AResult.Gpus[N].DeviceId := Desc.DeviceId;
          AResult.Gpus[N].Identifiers := siaAvailable;
          AResult.Gpus[N].DedicatedVideoBytes := Desc.DedicatedVideoMemory;
          AResult.Gpus[N].DedicatedSystemBytes := Desc.DedicatedSystemMemory;
          AResult.Gpus[N].SharedSystemBytes := Desc.SharedSystemMemory;
          AResult.Gpus[N].MemoryAvailability := siaAvailable;
        finally
          TComRelease(PPComVTable(Adapter)^^[2])(Adapter);
        end;
        Inc(I);
      end;
      AResult.GpuAvailability := siaAvailable;
    finally
      TComRelease(PPComVTable(Factory)^^[2])(Factory);
    end;
  finally
    FreeLibrary(Lib);
  end;
end;

procedure CapturePlatform(var AResult: TSystemInfoSnapshot);
var
  Info: TSystemInfo;
  Version: TRtlVersionInfo;
  RtlVersion: TRtlGetVersion;
  Wow64Process2: TIsWow64Process2;
  GetActiveCount: TGetActiveProcessorCount;
  ProcessMachine, NativeMachine: Word;
  Reg: TRegistry;
begin
  AResult.OsFamily := 'Windows';
  AResult.OsName := 'Windows';
  AResult.KernelName := 'Windows NT';
  FillChar(Version, SizeOf(Version), 0);
  Version.Size := SizeOf(Version);
  Pointer(RtlVersion) := GetProcAddress(GetModuleHandleW('ntdll.dll'), 'RtlGetVersion');
  if not Assigned(RtlVersion) or (RtlVersion(Version) <> 0) then
    raise Exception.Create(TopazMessage(tmRtlGetVersionFailed));
  AResult.OsVersion := UnicodeString(Format('%d.%d.%d', [Version.Major, Version.Minor, Version.Build]));
  AResult.OsVersionAvailability := siaAvailable;
  AResult.KernelVersion := AResult.OsVersion;
  GetNativeSystemInfo(@Info);
  AResult.OperatingSystemArchitecture := WindowsArchitecture(Info.wProcessorArchitecture);
  AResult.NativeArchitecture := AResult.OperatingSystemArchitecture;
  Pointer(Wow64Process2) := GetProcAddress(GetModuleHandleW('kernel32.dll'), 'IsWow64Process2');
  if Assigned(Wow64Process2) then begin
    if not Wow64Process2(GetCurrentProcess, ProcessMachine, NativeMachine) then
      RaiseLastOSError;
    AResult.NativeArchitecture := WindowsMachineArchitecture(NativeMachine);
    AResult.OperatingSystemArchitecture := AResult.NativeArchitecture;
  end;
  Pointer(GetActiveCount) := GetProcAddress(GetModuleHandleW('kernel32.dll'), 'GetActiveProcessorCount');
  if Assigned(GetActiveCount) then begin
    AResult.LogicalProcessorCount := GetActiveCount($FFFF);
    if AResult.LogicalProcessorCount = 0 then RaiseLastOSError;
  end else
    AResult.LogicalProcessorCount := Info.dwNumberOfProcessors;
  AResult.CpuIdentity := siaNotReported;
  Reg := TRegistry.Create(KEY_READ);
  try
    Reg.RootKey := HKEY_LOCAL_MACHINE;
    if Reg.OpenKeyReadOnly('HARDWARE\DESCRIPTION\System\CentralProcessor\0') then begin
      if Reg.ValueExists('VendorIdentifier') then
        AResult.CpuVendor := UnicodeString(Reg.ReadString('VendorIdentifier'));
      if Reg.ValueExists('ProcessorNameString') then
        AResult.CpuModel := Trim(UnicodeString(Reg.ReadString('ProcessorNameString')));
      if (AResult.CpuVendor <> '') or (AResult.CpuModel <> '') then
        AResult.CpuIdentity := siaAvailable;
    end;
  finally
    Reg.Free;
  end;
  CaptureWindowsGpus(AResult);
end;
{$endif}

{$ifdef Unix}
type

  { TSystemInfoUtsName }

  TSystemInfoUtsName = record
    {$ifdef Darwin}
    SysName, NodeName, Release, Version, Machine: array[0..255] of AnsiChar;
    {$else}
    SysName, NodeName, Release, Version, Machine, DomainName: array[0..64] of AnsiChar;
    {$endif}
  end;

function SystemInfoUname(var AName: TSystemInfoUtsName): cint; cdecl; external 'c' name 'uname';
function SystemInfoSysconf(AName: cint): clong; cdecl; external 'c' name 'sysconf';

{$ifdef Darwin}
function SystemInfoSysctlByName(AName: PChar; AOld: Pointer; var ASize: SizeUInt;
  ANew: Pointer; ANewSize: SizeUInt): cint; cdecl; external 'c' name 'sysctlbyname';

function DarwinSysctl(const AName: AnsiString): UnicodeString;
var
  N: SizeUInt;
  Buffer: AnsiString;
begin
  Result := '';
  N := 0;
  if SystemInfoSysctlByName(PChar(AName), nil, N, nil, 0) <> 0 then exit;
  if N = 0 then exit;
  SetLength(Buffer, N);
  if SystemInfoSysctlByName(PChar(AName), @Buffer[1], N, nil, 0) <> 0 then
    raise Exception.Create(TopazMessage(tmSysctlbynameFailed, [AName]));
  if (N > 0) and (Buffer[N] = #0) then Dec(N);
  SetLength(Buffer, N);
  Result := TopazUTF8Decode(Buffer);
end;
{$endif}

procedure CapturePlatform(var AResult: TSystemInfoSnapshot);
var
  U: TSystemInfoUtsName;
  Count: clong;
  {$ifdef Linux}
  Lines: TStringList;
  I, P: Integer;
  Key, Value: UnicodeString;
  OsRelease: UnicodeString;
  {$endif}
begin
  FillChar(U, SizeOf(U), 0);
  if SystemInfoUname(U) <> 0 then
    raise Exception.Create(TopazMessage(tmUnameFailed));
  AResult.KernelName := TopazUTF8Decode(AnsiString(PAnsiChar(@U.SysName[0])));
  AResult.KernelVersion := TopazUTF8Decode(AnsiString(PAnsiChar(@U.Release[0])));
  AResult.OperatingSystemArchitecture := SystemInfoArchitecture(
    TopazUTF8Decode(AnsiString(PAnsiChar(@U.Machine[0]))));
  AResult.NativeArchitecture := 'Unknown';
  {$ifdef Darwin}
  AResult.OsFamily := 'MacOs';
  AResult.OsName := 'macOS';
  AResult.OsVersion := DarwinSysctl('kern.osproductversion');
  if AResult.OsVersion <> '' then AResult.OsVersionAvailability := siaAvailable;
  AResult.CpuVendor := DarwinSysctl('machdep.cpu.vendor');
  AResult.CpuModel := DarwinSysctl('machdep.cpu.brand_string');
  Count := SystemInfoSysconf(58);
  {$else}
  AResult.OsFamily := 'Linux';
  AResult.OsName := 'Linux';
  Count := SystemInfoSysconf(84);
  Lines := TStringList.Create;
  try
    if FileExists('/etc/os-release') then begin
      Lines.LoadFromFile('/etc/os-release');
      OsRelease := TopazUTF8Decode(Lines.Text);
      Value := SystemInfoOsReleaseValue(OsRelease, 'NAME');
      if Value <> '' then AResult.OsName := Value;
      AResult.DistributionId := SystemInfoOsReleaseValue(OsRelease, 'ID');
      AResult.DistributionVersion := SystemInfoOsReleaseValue(OsRelease, 'VERSION_ID');
      AResult.OsVersion := AResult.DistributionVersion;
      if AResult.OsVersion <> '' then AResult.OsVersionAvailability := siaAvailable;
    end;
    if FileExists('/proc/cpuinfo') then begin
      Lines.LoadFromFile('/proc/cpuinfo');
      for I := 0 to Lines.Count - 1 do begin
        P := Pos(':', Lines[I]);
        if P = 0 then continue;
        Key := Trim(UnicodeString(Copy(Lines[I], 1, P - 1)));
        Value := Trim(TopazUTF8Decode(Copy(Lines[I], P + 1, MaxInt)));
        if (Key = 'vendor_id') and (AResult.CpuVendor = '') then AResult.CpuVendor := Value;
        if (Key = 'model name') and (AResult.CpuModel = '') then AResult.CpuModel := Value;
      end;
    end;
  finally
    Lines.Free;
  end;
  {$endif}
  if (Count <= 0) or (Count > High(Integer)) then
    raise Exception.Create(TopazMessage(tmSysconfProcessorCountFailed));
  AResult.LogicalProcessorCount := Count;
  AResult.CpuIdentity := siaNotReported;
  if (AResult.CpuVendor <> '') or (AResult.CpuModel <> '') then
    AResult.CpuIdentity := siaAvailable;
  AResult.GpuAvailability := siaUnsupported;
end;
{$endif}

function CaptureSystemInfo: TSystemInfoSnapshot;
var
  Endian: Word;
begin
  Result := Default(TSystemInfoSnapshot);
  Result.OsVersionAvailability := siaNotReported;
  {$if defined(CPUX86_64)}Result.ProcessArchitecture := 'X64';
  {$elseif defined(CPUI386)}Result.ProcessArchitecture := 'X86';
  {$elseif defined(CPUAARCH64)}Result.ProcessArchitecture := 'Arm64';
  {$elseif defined(CPUARM)}Result.ProcessArchitecture := 'Arm32';
  {$elseif defined(CPURISCV64)}Result.ProcessArchitecture := 'RiscV64';
  {$else}Result.ProcessArchitecture := 'Unknown';{$endif}
  Result.PointerBits := SizeOf(Pointer) * 8;
  Endian := 1;
  if PByte(@Endian)^ = 1 then Result.ByteOrder := 'LittleEndian'
  else Result.ByteOrder := 'BigEndian';
  CapturePlatform(Result);
end;

end.
