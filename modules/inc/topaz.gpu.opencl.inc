{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type
  TCLInt = LongInt;
  PCLInt = ^TCLInt;
  TCLHandle = Pointer;
  PCLHandle = ^TCLHandle;

  TclGetPlatformIDs = function(ANumEntries: LongWord; APlatforms: PCLHandle;
    ANumPlatforms: PLongWord): TCLInt; cdecl;
  TclGetDeviceIDs = function(APlatform: TCLHandle; ADeviceType: QWord;
    ANumEntries: LongWord; ADevices: PCLHandle;
    ANumDevices: PLongWord): TCLInt; cdecl;
  TclGetDeviceInfo = function(ADevice: TCLHandle; AParam: LongWord;
    ASize: SizeUInt; AValue: Pointer; AReturned: PSizeUInt): TCLInt; cdecl;
  TclCreateContext = function(AProperties: Pointer; ANumDevices: LongWord;
    ADevices: PCLHandle; ANotify, AUserData: Pointer;
    AError: PCLInt): TCLHandle; cdecl;
  TclCreateCommandQueue = function(AContext, ADevice: TCLHandle;
    AProperties: QWord; AError: PCLInt): TCLHandle; cdecl;
  TclCreateProgramWithSource = function(AContext: TCLHandle; ACount: LongWord;
    AStrings: PPAnsiChar; ALengths: PSizeUInt;
    AError: PCLInt): TCLHandle; cdecl;
  TclBuildProgram = function(AProgram: TCLHandle; ANumDevices: LongWord;
    ADevices: PCLHandle; AOptions: PAnsiChar; ANotify,
    AUserData: Pointer): TCLInt; cdecl;
  TclGetProgramBuildInfo = function(AProgram, ADevice: TCLHandle;
    AParam: LongWord; ASize: SizeUInt; AValue: Pointer;
    AReturned: PSizeUInt): TCLInt; cdecl;
  TclCreateKernel = function(AProgram: TCLHandle; AName: PAnsiChar;
    AError: PCLInt): TCLHandle; cdecl;
  TclCreateBuffer = function(AContext: TCLHandle; AFlags: QWord;
    ASize: SizeUInt; AHost: Pointer; AError: PCLInt): TCLHandle; cdecl;
  TclSetKernelArg = function(AKernel: TCLHandle; AIndex: LongWord;
    ASize: SizeUInt; AValue: Pointer): TCLInt; cdecl;
  TclEnqueueNDRangeKernel = function(AQueue, AKernel: TCLHandle;
    ADimensions: LongWord; AOffset, AGlobal, ALocal: PSizeUInt;
    ANumEvents: LongWord; AWaitList, AEvent: PCLHandle): TCLInt; cdecl;
  TclEnqueueBuffer = function(AQueue, ABuffer: TCLHandle; ABlocking: LongWord;
    AOffset, ASize: SizeUInt; APointer: Pointer; ANumEvents: LongWord;
    AWaitList, AEvent: PCLHandle): TCLInt; cdecl;
  TclFinish = function(AQueue: TCLHandle): TCLInt; cdecl;
  TclRelease = function(AObject: TCLHandle): TCLInt; cdecl;

  { TOpenCLKernelData }

  TOpenCLKernelData = record
    SourceCode: String;
    ProgramHandle: TCLHandle;
    KernelHandle: TCLHandle;
  end;
  POpenCLKernelData = ^TOpenCLKernelData;

const
  CL_DEVICE_TYPE_GPU = 4;
  CL_DEVICE_TYPE_ALL = $FFFFFFFF;
  CL_DEVICE_MAX_MEM_ALLOC_SIZE = $1010;
  CL_DEVICE_GLOBAL_MEM_SIZE = $101F;
  CL_DEVICE_NAME = $102B;
  CL_DEVICE_EXTENSIONS = $1030;
  CL_MEM_READ_WRITE = 1;
  CL_MEM_READ_ONLY = 4;
  CL_PROGRAM_BUILD_LOG = $1183;

var
  OpenCLLibrary: TLibHandle = NilHandle;
  OpenCLContext: TCLHandle = nil;
  OpenCLQueue: TCLHandle = nil;
  OpenCLDeviceHandle: TCLHandle = nil;
  OpenCLHasFP64: Boolean = False;
  OpenCLMaxAlloc: QWord = 0;
  OpenCLGlobalMemory: QWord = 0;
  OpenCLDeviceName: String = '';
  clGetPlatformIDs: TclGetPlatformIDs = nil;
  clGetDeviceIDs: TclGetDeviceIDs = nil;
  clGetDeviceInfo: TclGetDeviceInfo = nil;
  clCreateContext: TclCreateContext = nil;
  clCreateCommandQueue: TclCreateCommandQueue = nil;
  clCreateProgramWithSource: TclCreateProgramWithSource = nil;
  clBuildProgram: TclBuildProgram = nil;
  clGetProgramBuildInfo: TclGetProgramBuildInfo = nil;
  clCreateKernel: TclCreateKernel = nil;
  clCreateBuffer: TclCreateBuffer = nil;
  clSetKernelArg: TclSetKernelArg = nil;
  clEnqueueNDRangeKernel: TclEnqueueNDRangeKernel = nil;
  clEnqueueReadBuffer: TclEnqueueBuffer = nil;
  clEnqueueWriteBuffer: TclEnqueueBuffer = nil;
  clFinish: TclFinish = nil;
  clReleaseMemObject: TclRelease = nil;
  clReleaseKernel: TclRelease = nil;
  clReleaseProgram: TclRelease = nil;
  clReleaseCommandQueue: TclRelease = nil;
  clReleaseContext: TclRelease = nil;

procedure CheckOpenCL(AResult: TCLInt; const AOperation: String);
begin
  if AResult <> 0 then
    raise ETopazRuntimeError.Create(recKernel,
      [TopazMessage(tmOpenCLFailedWithError, [AOperation, AResult])]);
end;

procedure LoadOpenCLFunctions;
begin
  if OpenCLLibrary = NilHandle then begin
    OpenCLLibrary := LoadLibrary('libOpenCL.so.1');
    if OpenCLLibrary = NilHandle then
      OpenCLLibrary := LoadLibrary('libOpenCL.so');
    if OpenCLLibrary = NilHandle then
      raise ETopazRuntimeError.Create(recKernel,
        [TopazMessage(tmOpenCLLoaderLibOpenCLSo1IsUnavailable)]);
  end;
  Pointer(clGetPlatformIDs) := GetProcedureAddress(OpenCLLibrary, 'clGetPlatformIDs');
  Pointer(clGetDeviceIDs) := GetProcedureAddress(OpenCLLibrary, 'clGetDeviceIDs');
  Pointer(clGetDeviceInfo) := GetProcedureAddress(OpenCLLibrary, 'clGetDeviceInfo');
  Pointer(clCreateContext) := GetProcedureAddress(OpenCLLibrary, 'clCreateContext');
  Pointer(clCreateCommandQueue) := GetProcedureAddress(OpenCLLibrary, 'clCreateCommandQueue');
  Pointer(clCreateProgramWithSource) := GetProcedureAddress(OpenCLLibrary, 'clCreateProgramWithSource');
  Pointer(clBuildProgram) := GetProcedureAddress(OpenCLLibrary, 'clBuildProgram');
  Pointer(clGetProgramBuildInfo) := GetProcedureAddress(OpenCLLibrary, 'clGetProgramBuildInfo');
  Pointer(clCreateKernel) := GetProcedureAddress(OpenCLLibrary, 'clCreateKernel');
  Pointer(clCreateBuffer) := GetProcedureAddress(OpenCLLibrary, 'clCreateBuffer');
  Pointer(clSetKernelArg) := GetProcedureAddress(OpenCLLibrary, 'clSetKernelArg');
  Pointer(clEnqueueNDRangeKernel) := GetProcedureAddress(OpenCLLibrary, 'clEnqueueNDRangeKernel');
  Pointer(clEnqueueReadBuffer) := GetProcedureAddress(OpenCLLibrary, 'clEnqueueReadBuffer');
  Pointer(clEnqueueWriteBuffer) := GetProcedureAddress(OpenCLLibrary, 'clEnqueueWriteBuffer');
  Pointer(clFinish) := GetProcedureAddress(OpenCLLibrary, 'clFinish');
  Pointer(clReleaseMemObject) := GetProcedureAddress(OpenCLLibrary, 'clReleaseMemObject');
  Pointer(clReleaseKernel) := GetProcedureAddress(OpenCLLibrary, 'clReleaseKernel');
  Pointer(clReleaseProgram) := GetProcedureAddress(OpenCLLibrary, 'clReleaseProgram');
  Pointer(clReleaseCommandQueue) := GetProcedureAddress(OpenCLLibrary, 'clReleaseCommandQueue');
  Pointer(clReleaseContext) := GetProcedureAddress(OpenCLLibrary, 'clReleaseContext');
  if not Assigned(clGetPlatformIDs) or not Assigned(clGetDeviceIDs) or
     not Assigned(clGetDeviceInfo) or not Assigned(clCreateContext) or
     not Assigned(clCreateCommandQueue) or
     not Assigned(clCreateProgramWithSource) or
     not Assigned(clBuildProgram) or not Assigned(clGetProgramBuildInfo) or
     not Assigned(clCreateKernel) or not Assigned(clCreateBuffer) or
     not Assigned(clSetKernelArg) or not Assigned(clEnqueueNDRangeKernel) or
     not Assigned(clEnqueueReadBuffer) or not Assigned(clEnqueueWriteBuffer) or
     not Assigned(clFinish) or not Assigned(clReleaseMemObject) or
     not Assigned(clReleaseKernel) or not Assigned(clReleaseProgram) or
     not Assigned(clReleaseCommandQueue) or not Assigned(clReleaseContext) then
    raise ETopazRuntimeError.Create(recKernel,
      [TopazMessage(tmOpenCLLoaderIsMissingRequiredEntryPoints)]);
end;

function OpenCLDeviceString(ADevice: TCLHandle; AParam: LongWord): String;
var
  Size: SizeUInt;
begin
  Result := '';
  Size := 0;
  if clGetDeviceInfo(ADevice, AParam, 0, nil, @Size) <> 0 then
    exit;
  if Size = 0 then
    exit;
  SetLength(Result, Size);
  if clGetDeviceInfo(ADevice, AParam, Size, @Result[1], nil) <> 0 then
    Result := ''
  else
    SetLength(Result, StrLen(PChar(Result)));
end;

function OpenCLDeviceNumber(ADevice: TCLHandle; AParam: LongWord): QWord;
begin
  Result := 0;
  if clGetDeviceInfo(ADevice, AParam, SizeOf(Result), @Result, nil) <> 0 then
    Result := 0;
end;

function FindOpenCLDevice: TCLHandle;
var
  Platforms: array of TCLHandle;
  Devices: array of TCLHandle;
  PlatformCount, DeviceCount: LongWord;
  I: SizeInt;
  Pass: Integer;
  DeviceType: QWord;
begin
  Result := nil;
  PlatformCount := 0;
  if (clGetPlatformIDs(0, nil, @PlatformCount) <> 0) or (PlatformCount = 0) then
    raise ETopazRuntimeError.Create(recKernel,
      [TopazMessage(tmNoOpenCLPlatformIsAvailable)]);
  SetLength(Platforms, PlatformCount);
  if clGetPlatformIDs(PlatformCount, @Platforms[0], nil) <> 0 then
    raise ETopazRuntimeError.Create(recKernel,
      [TopazMessage(tmNoOpenCLPlatformIsAvailable)]);
  for Pass := 0 to 1 do begin
    if Pass = 0 then
      DeviceType := CL_DEVICE_TYPE_GPU
    else
      DeviceType := CL_DEVICE_TYPE_ALL;
    for I := 0 to High(Platforms) do begin
      DeviceCount := 0;
      if (clGetDeviceIDs(Platforms[I], DeviceType, 0, nil, @DeviceCount) <> 0) or
         (DeviceCount = 0) then
        Continue;
      SetLength(Devices, DeviceCount);
      if clGetDeviceIDs(Platforms[I], DeviceType, DeviceCount, @Devices[0],
         nil) <> 0 then
        Continue;
      exit(Devices[0]);
    end;
  end;
  raise ETopazRuntimeError.Create(recKernel,
    [TopazMessage(tmNoOpenCLDeviceIsAvailable)]);
end;

procedure EnsureOpenCLDevice;
var
  Error: TCLInt;
begin
  if Assigned(OpenCLQueue) then
    exit;
  LoadOpenCLFunctions;
  OpenCLDeviceHandle := FindOpenCLDevice;
  Error := 0;
  OpenCLContext := clCreateContext(nil, 1, @OpenCLDeviceHandle, nil, nil,
    @Error);
  CheckOpenCL(Error, TopazMessage(tmContextCreation));
  OpenCLQueue := clCreateCommandQueue(OpenCLContext, OpenCLDeviceHandle, 0,
    @Error);
  if Error <> 0 then begin
    clReleaseContext(OpenCLContext);
    OpenCLContext := nil;
    OpenCLQueue := nil;
    CheckOpenCL(Error, TopazMessage(tmCommandQueueCreation));
  end;
  OpenCLDeviceName := OpenCLDeviceString(OpenCLDeviceHandle, CL_DEVICE_NAME);
  OpenCLHasFP64 := Pos('cl_khr_fp64',
    OpenCLDeviceString(OpenCLDeviceHandle, CL_DEVICE_EXTENSIONS)) > 0;
  OpenCLMaxAlloc := OpenCLDeviceNumber(OpenCLDeviceHandle,
    CL_DEVICE_MAX_MEM_ALLOC_SIZE);
  OpenCLGlobalMemory := OpenCLDeviceNumber(OpenCLDeviceHandle,
    CL_DEVICE_GLOBAL_MEM_SIZE);
end;

procedure OpenCLCompileBackend(AKernel: TTopazGPUKernel);
var
  Data: POpenCLKernelData;
  Error: TCLInt;
  SourcePtr: PAnsiChar;
  SourceLength: SizeUInt;
  Log: String;
  LogSize: SizeUInt;
  BuildResult: TCLInt;
begin
  if not Assigned(AKernel) then
    raise ETopazRuntimeError.Create(recKernel, [TopazMessage(tmMissingOpenCLKernel)]);
  if AKernel.SourceCode = '' then
    raise ETopazRuntimeError.Create(recKernel, [TopazMessage(tmOpenCLKernelSourceIsEmpty)]);
  if Assigned(AKernel.CompiledData) then
    exit;

  EnsureOpenCLDevice;
  if (Pos('cl_khr_fp64', AKernel.SourceCode) > 0) and not OpenCLHasFP64 then
    raise ETopazRuntimeError.Create(recKernel,
      [TopazMessage(tmOpenCLDeviceDoesNotSupport64Bit)]);

  New(Data);
  Data^.SourceCode := AKernel.SourceCode;
  Data^.ProgramHandle := nil;
  Data^.KernelHandle := nil;
  try
    SourcePtr := PAnsiChar(Data^.SourceCode);
    SourceLength := Length(Data^.SourceCode);
    Error := 0;
    Data^.ProgramHandle := clCreateProgramWithSource(OpenCLContext, 1,
      @SourcePtr, @SourceLength, @Error);
    CheckOpenCL(Error, TopazMessage(tmProgramCreation));
    BuildResult := clBuildProgram(Data^.ProgramHandle, 1, @OpenCLDeviceHandle,
      nil, nil, nil);
    if BuildResult <> 0 then begin
      Log := '';
      LogSize := 0;
      if (clGetProgramBuildInfo(Data^.ProgramHandle, OpenCLDeviceHandle,
          CL_PROGRAM_BUILD_LOG, 0, nil, @LogSize) = 0) and (LogSize > 1) then begin
        SetLength(Log, LogSize);
        if clGetProgramBuildInfo(Data^.ProgramHandle, OpenCLDeviceHandle,
           CL_PROGRAM_BUILD_LOG, LogSize, @Log[1], nil) = 0 then
          SetLength(Log, StrLen(PChar(Log)))
        else
          Log := '';
      end;
      if Length(Log) > 400 then
        SetLength(Log, 400);
      raise ETopazRuntimeError.Create(recKernel,
        [TopazMessage(tmOpenCLKernelBuildFailed, [BuildResult, Log])]);
    end;
    Data^.KernelHandle := clCreateKernel(Data^.ProgramHandle,
      TOPAZ_GPU_KERNEL_ENTRYPOINT, @Error);
    CheckOpenCL(Error, TopazMessage(tmKernelCreation));
    AKernel.CompiledData := Data;
    Data := nil;
  finally
    if Assigned(Data) then begin
      if Assigned(Data^.KernelHandle) then
        clReleaseKernel(Data^.KernelHandle);
      if Assigned(Data^.ProgramHandle) then
        clReleaseProgram(Data^.ProgramHandle);
      Dispose(Data);
    end;
  end;
end;

procedure OpenCLRunKernel(AKernel: TTopazGPUKernel; AInputBuffer,
  AOutputBuffer: Pointer; AInputSize, AOutputSize: SizeUInt);
var
  Data: POpenCLKernelData;
  InputMem, OutputMem: TCLHandle;
  Error: TCLInt;
  BaseInputSize, BaseOutputSize: SizeUInt;
  InputCopy, OutputCopy: Pointer;
  GlobalSize: SizeUInt;
begin
  if not Assigned(AKernel) or not Assigned(AKernel.CompiledData) then
    raise ETopazRuntimeError.Create(recKernel, [TopazMessage(tmMissingOpenCLKernel)]);
  if ((AInputSize > 0) and not Assigned(AInputBuffer)) or
     ((AOutputSize > 0) and not Assigned(AOutputBuffer)) then
    raise ETopazRuntimeError.Create(recKernel, [TopazMessage(tmInvalidOpenCLKernelBuffer)]);
  if AKernel.WorkItemCount = 0 then
    exit;
  Data := POpenCLKernelData(AKernel.CompiledData);
  BaseInputSize := AInputSize;
  BaseOutputSize := AOutputSize;
  if BaseInputSize < SizeOf(LongWord) then
    BaseInputSize := SizeOf(LongWord);
  if BaseOutputSize < SizeOf(LongWord) then
    BaseOutputSize := SizeOf(LongWord);
  if (BaseInputSize > OpenCLMaxAlloc) or (BaseOutputSize > OpenCLMaxAlloc) then
    raise ETopazRuntimeError.Create(recKernel,
      [TopazMessage(tmGPUKernelBufferExceedsTheOpenCLDevice)]);

  InputMem := nil;
  OutputMem := nil;
  InputCopy := AllocMem(BaseInputSize);
  OutputCopy := AllocMem(BaseOutputSize);
  try
    if AInputSize > 0 then
      Move(AInputBuffer^, InputCopy^, AInputSize);
    Error := 0;
    InputMem := clCreateBuffer(OpenCLContext, CL_MEM_READ_ONLY,
      BaseInputSize, nil, @Error);
    CheckOpenCL(Error, TopazMessage(tmInputBufferCreation));
    OutputMem := clCreateBuffer(OpenCLContext, CL_MEM_READ_WRITE,
      BaseOutputSize, nil, @Error);
    CheckOpenCL(Error, TopazMessage(tmOutputBufferCreation));
    CheckOpenCL(clEnqueueWriteBuffer(OpenCLQueue, InputMem, 1, 0,
      BaseInputSize, InputCopy, 0, nil, nil), TopazMessage(tmInputBufferWrite));
    CheckOpenCL(clEnqueueWriteBuffer(OpenCLQueue, OutputMem, 1, 0,
      BaseOutputSize, OutputCopy, 0, nil, nil), TopazMessage(tmOutputBufferWrite));
    CheckOpenCL(clSetKernelArg(Data^.KernelHandle, 0, SizeOf(TCLHandle),
      @InputMem), TopazMessage(tmKernelArgument0));
    CheckOpenCL(clSetKernelArg(Data^.KernelHandle, 1, SizeOf(TCLHandle),
      @OutputMem), TopazMessage(tmKernelArgument1));
    GlobalSize := AKernel.WorkItemCount;
    CheckOpenCL(clEnqueueNDRangeKernel(OpenCLQueue, Data^.KernelHandle, 1,
      nil, @GlobalSize, nil, 0, nil, nil), TopazMessage(tmKernelDispatch));
    CheckOpenCL(clFinish(OpenCLQueue), TopazMessage(tmQueueWait));
    if AOutputSize > 0 then begin
      CheckOpenCL(clEnqueueReadBuffer(OpenCLQueue, OutputMem, 1, 0,
        BaseOutputSize, OutputCopy, 0, nil, nil), TopazMessage(tmOutputBufferRead));
      Move(OutputCopy^, AOutputBuffer^, AOutputSize);
    end;
  finally
    if Assigned(OutputMem) then
      clReleaseMemObject(OutputMem);
    if Assigned(InputMem) then
      clReleaseMemObject(InputMem);
    FreeMem(OutputCopy);
    FreeMem(InputCopy);
  end;
end;

procedure OpenCLFreeCompiled(AData: Pointer);
var
  Data: POpenCLKernelData;
begin
  if not Assigned(AData) then
    exit;
  Data := POpenCLKernelData(AData);
  if Assigned(Data^.KernelHandle) and Assigned(clReleaseKernel) then
    clReleaseKernel(Data^.KernelHandle);
  if Assigned(Data^.ProgramHandle) and Assigned(clReleaseProgram) then
    clReleaseProgram(Data^.ProgramHandle);
  Dispose(Data);
end;

function OpenCLGPUMemoryLimit: SizeUInt;
begin
  EnsureOpenCLDevice;
  Result := SizeUInt(OpenCLGlobalMemory);
end;

procedure OpenCLFinalize;
begin
  if Assigned(OpenCLQueue) and Assigned(clReleaseCommandQueue) then
    clReleaseCommandQueue(OpenCLQueue);
  OpenCLQueue := nil;
  if Assigned(OpenCLContext) and Assigned(clReleaseContext) then
    clReleaseContext(OpenCLContext);
  OpenCLContext := nil;
  if OpenCLLibrary <> NilHandle then
    UnloadLibrary(OpenCLLibrary);
  OpenCLLibrary := NilHandle;
end;
