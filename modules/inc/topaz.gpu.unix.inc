{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type
  {$ifdef Darwin}
  TUnixBackend = (ubMetal, ubCPU);
  {$else}
  TUnixBackend = (ubVulkan, ubOpenCL, ubCPU);
  {$endif}

  { TUnixKernelData }

  TUnixKernelData = record
    SourceCode: String;
    {$ifdef Darwin}
    MetalData: Pointer;
    {$else}
    VulkanData: Pointer;
    OpenCLData: Pointer;
    {$endif}
    CPUProgram: TCPUProgram;
    Failed: array[TUnixBackend] of Boolean;
  end;
  PUnixKernelData = ^TUnixKernelData;

const
  {$ifdef Darwin}
  UnixBackendNames: array[TUnixBackend] of String = ('metal', 'cpu');
  {$else}
  UnixBackendNames: array[TUnixBackend] of String = ('vulkan', 'opencl', 'cpu');
  {$endif}

var
  UnixGPULock: TCriticalSection = nil;
  UnixBackendOrder: array of TUnixBackend;
  UnixBackendState: array[TUnixBackend] of ShortInt;
  UnixBackendDebug: Boolean = False;
  UnixBackendDump: Boolean = False;

procedure UnixConfigureBackends;
var
  Setting: String;
  Parts: TStringList;
  I: SizeInt;
  Backend: TUnixBackend;
begin
  SetLength(UnixBackendOrder, 0);
  Setting := LowerCase(Trim(GetEnvironmentVariable('TOPAZ_GPU_BACKEND')));
  UnixBackendDebug := GetEnvironmentVariable('TOPAZ_GPU_DEBUG') <> '';
  UnixBackendDump := GetEnvironmentVariable('TOPAZ_GPU_DEBUG') = '2';
  if Setting <> '' then begin
    Parts := TStringList.Create;
    try
      Parts.Delimiter := ',';
      Parts.StrictDelimiter := True;
      Parts.DelimitedText := Setting;
      for I := 0 to Parts.Count - 1 do
        for Backend := Low(TUnixBackend) to High(TUnixBackend) do
          if UnixBackendNames[Backend] = Trim(Parts[I]) then begin
            SetLength(UnixBackendOrder, Length(UnixBackendOrder) + 1);
            UnixBackendOrder[High(UnixBackendOrder)] := Backend;
          end;
    finally
      Parts.Free;
    end;
  end;
  if Length(UnixBackendOrder) = 0 then
    for Backend := Low(TUnixBackend) to High(TUnixBackend) do begin
      SetLength(UnixBackendOrder, Length(UnixBackendOrder) + 1);
      UnixBackendOrder[High(UnixBackendOrder)] := Backend;
    end;
  for Backend := Low(TUnixBackend) to High(TUnixBackend) do
    UnixBackendState[Backend] := 0;
end;

function UnixErrorText(E: Exception): String;
begin
  if E is ETopazRuntimeError then
    Result := String(ETopazRuntimeError(E).ToString)
  else
    Result := E.Message;
end;

procedure UnixReport(const AMessage: String);
begin
  if UnixBackendDebug then
    WriteLn(StdErr, '[topaz-gpu] ', AMessage);
end;

function UnixBackendUsable(ABackend: TUnixBackend): Boolean;
begin
  if UnixBackendState[ABackend] = 0 then begin
    try
      case ABackend of
        {$ifdef Darwin}
        ubMetal: EnsureMetalDevice;
        {$else}
        ubVulkan: EnsureVulkanDevice;
        ubOpenCL: EnsureOpenCLDevice;
        {$endif}
        else ;
      end;
      UnixBackendState[ABackend] := 1;
    except
      on E: Exception do begin
        UnixBackendState[ABackend] := -1;
        UnixReport(UnixBackendNames[ABackend] + ' unavailable: ' +
          UnixErrorText(E));
      end;
    end;
  end;
  Result := UnixBackendState[ABackend] > 0;
end;

procedure UnixPrepareShim(AKernel, AShim: TTopazGPUKernel;
  const ASource: String; ASection: Integer; ACompiled: Pointer);
begin
  AShim.SourceCode := KernelSourceSection(ASource, ASection);
  AShim.NumThreads := AKernel.NumThreads;
  AShim.WorkItemCount := AKernel.WorkItemCount;
  AShim.CompiledData := ACompiled;
end;

{$ifdef Darwin}
procedure UnixRunMetal(AKernel: TTopazGPUKernel; AData: PUnixKernelData;
  AInputBuffer, AOutputBuffer: Pointer; AInputSize, AOutputSize: SizeUInt);
var
  Shim: TTopazGPUKernel;
begin
  Shim := TTopazGPUKernel.Create;
  try
    UnixPrepareShim(AKernel, Shim, AData^.SourceCode, 0, AData^.MetalData);
    if UnixBackendDump and not Assigned(Shim.CompiledData) then
      UnixReport('Metal source:' + LineEnding + Shim.SourceCode);
    MetalCompileBackend(Shim);
    AData^.MetalData := Shim.CompiledData;
    MetalRunKernel(Shim, AInputBuffer, AOutputBuffer, AInputSize, AOutputSize);
  finally
    Shim.Free;
  end;
end;
{$else}
procedure UnixRunVulkan(AKernel: TTopazGPUKernel; AData: PUnixKernelData;
  AInputBuffer, AOutputBuffer: Pointer; AInputSize, AOutputSize: SizeUInt);
var
  Shim: TTopazGPUKernel;
begin
  Shim := TTopazGPUKernel.Create;
  try
    UnixPrepareShim(AKernel, Shim, AData^.SourceCode, 0, AData^.VulkanData);
    if Shim.SourceCode = '' then
      raise ETopazRuntimeError.Create(recKernel,
        [TopazMessage(tmGPUKernelSourceIsEmpty)]);
    VulkanCompileBackend(Shim);
    AData^.VulkanData := Shim.CompiledData;
    VulkanRunKernel(Shim, AInputBuffer, AOutputBuffer, AInputSize, AOutputSize);
  finally
    Shim.Free;
  end;
end;

procedure UnixRunOpenCL(AKernel: TTopazGPUKernel; AData: PUnixKernelData;
  AInputBuffer, AOutputBuffer: Pointer; AInputSize, AOutputSize: SizeUInt);
var
  Shim: TTopazGPUKernel;
begin
  Shim := TTopazGPUKernel.Create;
  try
    UnixPrepareShim(AKernel, Shim, AData^.SourceCode, 1, AData^.OpenCLData);
    if UnixBackendDump and not Assigned(Shim.CompiledData) then
      UnixReport('OpenCL source:' + LineEnding + Shim.SourceCode);
    OpenCLCompileBackend(Shim);
    AData^.OpenCLData := Shim.CompiledData;
    OpenCLRunKernel(Shim, AInputBuffer, AOutputBuffer, AInputSize, AOutputSize);
  finally
    Shim.Free;
  end;
end;

{$endif}

procedure UnixRunCPU(AKernel: TTopazGPUKernel; AData: PUnixKernelData;
  AInputBuffer, AOutputBuffer: Pointer; AInputSize, AOutputSize: SizeUInt);
var
  Source: String;
begin
  if not Assigned(AData^.CPUProgram) then begin
    Source := KernelSourceSection(AData^.SourceCode, 2);
    if Source = '' then
      raise ETopazRuntimeError.Create(recKernel,
        [TopazMessage(tmGPUKernelCPUProgramIsUnavailable)]);
    AData^.CPUProgram := CPUParseProgram(Source);
  end;
  CPURunProgram(AData^.CPUProgram, AInputBuffer, AInputSize, AOutputBuffer,
    AOutputSize, AKernel.WorkItemCount);
end;

procedure CompileKernelSourceBackend(AKernel: TTopazGPUKernel);
var
  Data: PUnixKernelData;
  Backend: TUnixBackend;
begin
  if not Assigned(AKernel) then
    raise ETopazRuntimeError.Create(recKernel, [TopazMessage(tmMissingGPUKernel)]);
  if AKernel.SourceCode = '' then
    raise ETopazRuntimeError.Create(recKernel, [TopazMessage(tmGPUKernelSourceIsEmpty)]);
  if Assigned(AKernel.CompiledData) then begin
    if PUnixKernelData(AKernel.CompiledData)^.SourceCode <>
       AKernel.SourceCode then
      raise ETopazRuntimeError.Create(recKernel,
        [TopazMessage(tmCompiledGPUKernelSourceHasChanged)]);
    exit;
  end;
  New(Data);
  Data^.SourceCode := AKernel.SourceCode;
  {$ifdef Darwin}
  Data^.MetalData := nil;
  {$else}
  Data^.VulkanData := nil;
  Data^.OpenCLData := nil;
  {$endif}
  Data^.CPUProgram := nil;
  for Backend := Low(TUnixBackend) to High(TUnixBackend) do
    Data^.Failed[Backend] := False;
  AKernel.CompiledData := Data;
end;

procedure RunKernel(AKernel: TTopazGPUKernel; AInputBuffer,
  AOutputBuffer: Pointer; AInputSize, AOutputSize: SizeUInt);
var
  Data: PUnixKernelData;
  I: SizeInt;
  Backend: TUnixBackend;
  LastError: String;
begin
  if not Assigned(AKernel) then
    raise ETopazRuntimeError.Create(recKernel, [TopazMessage(tmMissingGPUKernel)]);
  if ((AInputSize > 0) and not Assigned(AInputBuffer)) or
     ((AOutputSize > 0) and not Assigned(AOutputBuffer)) then
    raise ETopazRuntimeError.Create(recKernel, [TopazMessage(tmInvalidGPUKernelBuffer)]);
  if AKernel.WorkItemCount = 0 then
    exit;
  CompileKernelSource(AKernel);
  Data := PUnixKernelData(AKernel.CompiledData);
  LastError := TopazMessage(tmNoBackendIsEnabled);
  UnixGPULock.Acquire;
  try
    for I := 0 to High(UnixBackendOrder) do begin
      Backend := UnixBackendOrder[I];
      if Data^.Failed[Backend] or not UnixBackendUsable(Backend) then
        Continue;
      try
        case Backend of
          {$ifdef Darwin}
          ubMetal:
            UnixRunMetal(AKernel, Data, AInputBuffer, AOutputBuffer,
              AInputSize, AOutputSize);
          {$else}
          ubVulkan:
            UnixRunVulkan(AKernel, Data, AInputBuffer, AOutputBuffer,
              AInputSize, AOutputSize);
          ubOpenCL:
            UnixRunOpenCL(AKernel, Data, AInputBuffer, AOutputBuffer,
              AInputSize, AOutputSize);
          {$endif}
          ubCPU:
            UnixRunCPU(AKernel, Data, AInputBuffer, AOutputBuffer,
              AInputSize, AOutputSize);
        end;
        exit;
      except
        {$ifndef Darwin}
        on E: EProcess do begin
          Data^.Failed[Backend] := True;
          UnixBackendState[Backend] := -1;
          LastError := UnixErrorText(E);
          UnixReport(UnixBackendNames[Backend] + ' failed: ' + LastError);
        end;
        {$endif}
        on E: Exception do begin
          Data^.Failed[Backend] := True;
          LastError := UnixErrorText(E);
          UnixReport(UnixBackendNames[Backend] + ' failed: ' + LastError);
        end;
      end;
    end;
  finally
    UnixGPULock.Release;
  end;
  raise ETopazRuntimeError.Create(recKernel,
    [TopazMessage(tmNoGPUBackendCouldRunTheKernel, [LastError])]);
end;

procedure FreeKernelCompiledData(AData: Pointer);
var
  Data: PUnixKernelData;
begin
  if not Assigned(AData) then
    exit;
  Data := PUnixKernelData(AData);
  {$ifdef Darwin}
  MetalFreeCompiledData(Data^.MetalData);
  {$else}
  VulkanFreeCompiledData(Data^.VulkanData);
  OpenCLFreeCompiled(Data^.OpenCLData);
  {$endif}
  Data^.CPUProgram.Free;
  Dispose(Data);
end;

procedure CompileKernel(AStmt: TTopazKernelStatement;
  out AKernel: TTopazGPUKernel);
begin
  AKernel := nil;
  raise ETopazRuntimeError.Create(recKernel,
    [TopazMessage(tmStandaloneGPUKernelStatementsAreNotSupported)]);
end;

function GPUMemoryLimit: SizeUInt;
var
  I: SizeInt;
begin
  Result := 0;
  for I := 0 to High(UnixBackendOrder) do
    case UnixBackendOrder[I] of
      {$ifdef Darwin}
      ubMetal:
        if UnixBackendUsable(ubMetal) then
          exit(MetalGPUMemoryLimit);
      {$else}
      ubVulkan:
        if UnixBackendUsable(ubVulkan) then
          exit(VulkanGPUMemoryLimit);
      ubOpenCL:
        if UnixBackendUsable(ubOpenCL) then
          exit(OpenCLGPUMemoryLimit);
      {$endif}
      ubCPU:
        exit(SizeUInt(High(LongWord)));
    end;
end;

procedure InitializeGPU;
begin
  UnixGPULock := TCriticalSection.Create;
  UnixConfigureBackends;
end;

procedure FinalizeGPU;
begin
  {$ifdef Darwin}
  MetalFinalize;
  {$else}
  OpenCLFinalize;
  VulkanFinalize;
  {$endif}
  FreeAndNil(UnixGPULock);
end;
