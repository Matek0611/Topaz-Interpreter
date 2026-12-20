{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

{$linkframework Metal}
{$linkframework CoreGraphics}

type

  MTLSize = record
    width, height, depth: NSUInteger;
  end;

  MTLDeviceProtocol = objcprotocol;
  MTLCommandQueueProtocol = objcprotocol;
  MTLCompileOptions = objcclass;
  MTLLibraryProtocol = objcprotocol;
  MTLFunctionProtocol = objcprotocol;
  MTLBufferProtocol = objcprotocol;
  MTLComputeCommandEncoderProtocol = objcprotocol;

  MTLCommandBufferStatus = NSUInteger;

  MTLCommandBufferProtocol = objcprotocol external name 'MTLCommandBuffer' (NSObjectProtocol)
    function device: MTLDeviceProtocol; message 'device';
    function commandQueue: MTLCommandQueueProtocol; message 'commandQueue';
    function retainedReferences: boolean; message 'retainedReferences';
    procedure setLabel(newValue: NSString); message 'setLabel:';
    function label_: NSString; message 'label';
    function kernelStartTime: CFTimeInterval; message 'kernelStartTime';
    function kernelEndTime: CFTimeInterval; message 'kernelEndTime';
    function GPUStartTime: CFTimeInterval; message 'GPUStartTime';
    function GPUEndTime: CFTimeInterval; message 'GPUEndTime';
    procedure enqueue; message 'enqueue';
    procedure commit; message 'commit';
    procedure waitUntilScheduled; message 'waitUntilScheduled';
    procedure waitUntilCompleted; message 'waitUntilCompleted';
    function status: MTLCommandBufferStatus; message 'status';
    function error: NSError; message 'error';
    function computeCommandEncoder: MTLComputeCommandEncoderProtocol; message 'computeCommandEncoder';
    procedure pushDebugGroup (string_: NSString); message 'pushDebugGroup:';
    procedure popDebugGroup; message 'popDebugGroup';
  end;

  MTLCommandQueueProtocol = objcprotocol external name 'MTLCommandQueue' (NSObjectProtocol)
    procedure setLabel(newValue: NSString); message 'setLabel:';
    function label_: NSString; message 'label';
    function device: MTLDeviceProtocol; message 'device';
    function commandBuffer: MTLCommandBufferProtocol; message 'commandBuffer';
    function commandBufferWithUnretainedReferences:
      MTLCommandBufferProtocol; message 'commandBufferWithUnretainedReferences';
    procedure insertDebugCaptureBoundary; message 'insertDebugCaptureBoundary'; deprecated 'in 10_11, 10_13, 8_0, 11_0, "Use MTLCaptureScope instead"';
  end;

  MTLComputePipelineStateProtocol = objcprotocol external name 'MTLComputePipelineState' (NSObjectProtocol)
    function label_: NSString; message 'label';
    function device: MTLDeviceProtocol; message 'device';
    function maxTotalThreadsPerThreadgroup: NSUInteger; message 'maxTotalThreadsPerThreadgroup';
    function threadExecutionWidth: NSUInteger; message 'threadExecutionWidth';
    function staticThreadgroupMemoryLength: NSUInteger; message 'staticThreadgroupMemoryLength';
  end;

  MTLResourceOptions = NSUInteger;

  MTLDeviceProtocol = objcprotocol external name 'MTLDevice' (NSObjectProtocol)
    function maxThreadsPerThreadgroup: MTLSize; message 'maxThreadsPerThreadgroup';
    function recommendedMaxWorkingSetSize: cuint64; message 'recommendedMaxWorkingSetSize';
    function newBufferWithLength_options(length: NSUInteger; options: MTLResourceOptions):
      MTLBufferProtocol; message 'newBufferWithLength:options:';
    function newCommandQueue: MTLCommandQueueProtocol; message 'newCommandQueue';
    function newLibraryWithSource_options_error(source: NSString; options: MTLCompileOptions;
      error: NSErrorPtr): MTLLibraryProtocol; message 'newLibraryWithSource:options:error:';
    function newComputePipelineStateWithFunction_error(computeFunction: MTLFunctionProtocol;
      error: NSErrorPtr):
      MTLComputePipelineStateProtocol; message 'newComputePipelineStateWithFunction:error:';
  end;

  MTLResourceProtocol = objcprotocol external name 'MTLResource' (NSObjectProtocol)
    procedure setLabel(newValue: NSString); message 'setLabel:';
    function label_: NSString; message 'label';
    function device: MTLDeviceProtocol; message 'device';
    function allocatedSize: NSUInteger; message 'allocatedSize';
    procedure makeAliasable; message 'makeAliasable';
    function isAliasable: boolean; message 'isAliasable';
  end;

  MTLBufferProtocol = objcprotocol external name 'MTLBuffer' (MTLResourceProtocol)
    function length: NSUInteger; message 'length';
    function contents: pointer; message 'contents';
    procedure didModifyRange (range: NSRange); message 'didModifyRange:';
    procedure addDebugMarker_range (marker: NSString; range: NSRange); message 'addDebugMarker:range:';
    procedure removeAllDebugMarkers; message 'removeAllDebugMarkers';
  end;

  MTLLanguageVersion = NSUInteger;

  MTLCompileOptions = objcclass external (NSObject, NSCopyingProtocol)
  public
    procedure setPreprocessorMacros(newValue: NSDictionary); message 'setPreprocessorMacros:';
    function preprocessorMacros: NSDictionary; message 'preprocessorMacros';
    procedure setFastMathEnabled(newValue: boolean); message 'setFastMathEnabled:';
    function fastMathEnabled: boolean; message 'fastMathEnabled';
    procedure setLanguageVersion(newValue: MTLLanguageVersion); message 'setLanguageVersion:';
    function languageVersion: MTLLanguageVersion; message 'languageVersion';
    function copyWithZone (_zone: NSZonePtr): id; message 'copyWithZone:';
  end;

  MTLFunctionType = NSUInteger;
  MTLPatchType = NSUInteger;

  MTLFunctionProtocol = objcprotocol external name 'MTLFunction' (NSObjectProtocol)
    procedure setLabel(newValue: NSString); message 'setLabel:';
    function label_: NSString; message 'label';
    function device: MTLDeviceProtocol; message 'device';
    function functionType: MTLFunctionType; message 'functionType';
    function patchType: MTLPatchType; message 'patchType';
    function patchControlPointCount: NSInteger; message 'patchControlPointCount';
    function vertexAttributes: NSArray; message 'vertexAttributes';
    function stageInputAttributes: NSArray; message 'stageInputAttributes';
    function name: NSString; message 'name';
    function functionConstantsDictionary: NSDictionary; message 'functionConstantsDictionary';
  end;

  MTLLibraryProtocol = objcprotocol external name 'MTLLibrary' (NSObjectProtocol)
    procedure setLabel(newValue: NSString); message 'setLabel:';
    function label_: NSString; message 'label';
    function device: MTLDeviceProtocol; message 'device';
    function newFunctionWithName (functionName: NSString):
      MTLFunctionProtocol; message 'newFunctionWithName:';
    function functionNames: NSArray; message 'functionNames';
  end;

  MTLResourceUsage = NSUInteger;

  MTLCommandEncoderProtocol = objcprotocol external name 'MTLCommandEncoder' (NSObjectProtocol)
    function device: MTLDeviceProtocol; message 'device';
    procedure setLabel(newValue: NSString); message 'setLabel:';
    function label_: NSString; message 'label';
    procedure endEncoding; message 'endEncoding';
    procedure insertDebugSignpost (string_: NSString); message 'insertDebugSignpost:';
    procedure pushDebugGroup (string_: NSString); message 'pushDebugGroup:';
    procedure popDebugGroup; message 'popDebugGroup';
  end;

  MTLComputeCommandEncoderProtocol = objcprotocol external name 'MTLComputeCommandEncoder' (
    MTLCommandEncoderProtocol)
    procedure setComputePipelineState (
      state: MTLComputePipelineStateProtocol); message 'setComputePipelineState:';
    procedure setBytes_length_atIndex (bytes: pointer; length: NSUInteger;
      index: NSUInteger); message 'setBytes:length:atIndex:';
    procedure setBuffer_offset_atIndex (buffer: MTLBufferProtocol; offset: NSUInteger;
      index: NSUInteger); message 'setBuffer:offset:atIndex:';
    procedure setBufferOffset_atIndex (offset: NSUInteger;
      index: NSUInteger); message 'setBufferOffset:atIndex:';
    procedure setBuffers_offsets_withRange (buffers: MTLBufferProtocol; offsets: NSUIntegerPtr;
      range: NSRange); message 'setBuffers:offsets:withRange:';
    procedure setThreadgroupMemoryLength_atIndex (length: NSUInteger;
      index: NSUInteger); message 'setThreadgroupMemoryLength:atIndex:';
    procedure useResource_usage (resource: MTLResourceProtocol;
      usage: MTLResourceUsage); message 'useResource:usage:';
    procedure useResources_count_usage (resources: MTLResourceProtocol; count: NSUInteger;
      usage: MTLResourceUsage); message 'useResources:count:usage:';
    procedure dispatchThreadgroups_threadsPerThreadgroup (threadgroupsPerGrid: MTLSize;
      threadsPerThreadgroup: MTLSize); message 'dispatchThreadgroups:threadsPerThreadgroup:';
  end;

const
  MTLLanguageVersion1_0 = 1 shl 16 ;
  MTLLanguageVersion1_1 = 1 shl 16 ;
  MTLLanguageVersion1_2 = 1 shl 16 ;
  MTLLanguageVersion2_0 = 2 shl 16 ;

  MTLCommandBufferStatusCompleted = 4;

  MTLStorageModeShared = 0;
  MTLStorageModeManaged = 1 ;
  MTLStorageModePrivate = 2;
  MTLStorageModeMemoryless = 3 ;

  MTLResourceCPUCacheModeShift = 0;
  MTLResourceStorageModeShift = 4;
  MTLResourceHazardTrackingModeShift = 8;

  MTLResourceStorageModeShared = MTLStorageModeShared shl MTLResourceStorageModeShift ;
  MTLResourceStorageModeManaged = MTLStorageModeManaged shl MTLResourceStorageModeShift ;
  MTLResourceStorageModePrivate = MTLStorageModePrivate shl MTLResourceStorageModeShift ;
  MTLResourceStorageModeMemoryless = MTLStorageModeMemoryless shl MTLResourceStorageModeShift ;
  MTLResourceHazardTrackingModeUntracked = $1 shl MTLResourceHazardTrackingModeShift ;

  MTLResourceUsageRead = 1 shl 0;
  MTLResourceUsageWrite = 1 shl 1;
  MTLResourceUsageSample = 1 shl 2;

var
  MetalDevice: MTLDeviceProtocol = nil;
  MetalQueue: MTLCommandQueueProtocol = nil;

type
  PMetalKernelData = ^TMetalKernelData;

  { TMetalKernelData }

  TMetalKernelData = record
    Pipeline: MTLComputePipelineStateProtocol;
    SourceCode: String;
  end;

function MTLCreateSystemDefaultDevice: MTLDeviceProtocol; cdecl; external;

function MTLSizeMake(width, height, depth: NSUInteger): MTLSize; overload;
begin
  Result.width := width;
  Result.height := height;
  Result.depth := depth;
end;

function MTLSizeMake(numthreads: TTopazGPUNumThreads): MTLSize; overload;
begin
  Result.width := numthreads.X;
  Result.height := numthreads.Y;
  Result.depth := numthreads.Z;
end;

procedure EnsureMetalDevice;
var
  Pool: NSAutoreleasePool;
begin
  if Assigned(MetalQueue) then
    exit;
  Pool := NSAutoreleasePool.alloc.init;
  try
    if not Assigned(MetalDevice) then
      MetalDevice := MTLCreateSystemDefaultDevice;
    if not Assigned(MetalDevice) then
      raise ETopazRuntimeError.Create(recKernel, [TopazMessage(tmMetalDeviceIsUnavailable)]);
    MetalQueue := MetalDevice.newCommandQueue;
    if not Assigned(MetalQueue) then
      raise ETopazRuntimeError.Create(recKernel, [
          TopazMessage(tmMetalBufferOrQueueAllocationFailed)]);
  finally
    Pool.drain;
  end;
end;

function MetalErrorText(AError: NSError; AFallback: TTopazMessage): UnicodeString;
begin
  if Assigned(AError) then
    Result := TopazUTF8Decode(AError.localizedDescription.UTF8String)
  else
    Result := TopazMessage(AFallback);
end;

procedure MetalFreeCompiledData(AData: Pointer);
begin
  if not Assigned(AData) then
    exit;
  if Assigned(PMetalKernelData(AData)^.Pipeline) then
    PMetalKernelData(AData)^.Pipeline.release;
  Dispose(PMetalKernelData(AData));
end;

procedure MetalCompileBackend(AKernel: TTopazGPUKernel);
var
  Library_: MTLLibraryProtocol;
  Error_: NSError;
  KernelFunction: MTLFunctionProtocol;
  PipelineState: MTLComputePipelineStateProtocol;
  Options: MTLCompileOptions;
  Pool: NSAutoreleasePool;
  Source: UTF8String;
  Data: PMetalKernelData;
begin
  if not Assigned(AKernel) then
    raise ETopazRuntimeError.Create(recKernel, [TopazMessage(tmMissingMetalKernel)]);
  if Assigned(AKernel.CompiledData) then begin
    if PMetalKernelData(AKernel.CompiledData)^.SourceCode <> AKernel.SourceCode then
      raise ETopazRuntimeError.Create(recKernel, [
          TopazMessage(tmCompiledMetalKernelSourceHasChanged)]);
    exit;
  end;
  if AKernel.SourceCode = '' then
    raise ETopazRuntimeError.Create(recKernel, [
        TopazMessage(tmMetalDoesNotSupportDoubleGPUValues)]);
  EnsureMetalDevice;

  Pool := NSAutoreleasePool.alloc.init;
  Library_ := nil;
  KernelFunction := nil;
  PipelineState := nil;
  Options := nil;
  try
    Source := UTF8String(AKernel.SourceCode);
    Options := MTLCompileOptions.alloc.init;
    Options.setFastMathEnabled(False);
    Error_ := nil;
    Library_ := MetalDevice.newLibraryWithSource_options_error(
      NSString.stringWithUTF8String(PAnsiChar(Source)), Options, @Error_);
    if not Assigned(Library_) then
      raise ETopazRuntimeError.Create(recKernel,
        [MetalErrorText(Error_, tmMetalShaderCompilationFailed)]);
    KernelFunction := Library_.newFunctionWithName(NSStr(TOPAZ_GPU_KERNEL_ENTRYPOINT));
    if not Assigned(KernelFunction) then
      raise ETopazRuntimeError.Create(recKernel, [
          TopazMessage(tmMetalKernelEntryPointIsMissing)]);
    Error_ := nil;
    PipelineState := MetalDevice.newComputePipelineStateWithFunction_error(
      KernelFunction, @Error_);
    if not Assigned(PipelineState) then
      raise ETopazRuntimeError.Create(recKernel,
        [MetalErrorText(Error_, tmMetalPipelineCreationFailed)]);
    New(Data);
    Data^.SourceCode := AKernel.SourceCode;
    Data^.Pipeline := PipelineState;
    PipelineState := nil;
    AKernel.CompiledData := Data;
  finally
    if Assigned(PipelineState) then
      PipelineState.release;
    if Assigned(KernelFunction) then
      KernelFunction.release;
    if Assigned(Library_) then
      Library_.release;
    if Assigned(Options) then
      Options.release;
    Pool.drain;
  end;
end;

procedure MetalRunKernel(AKernel: TTopazGPUKernel; AInputBuffer,
  AOutputBuffer: Pointer; AInputSize, AOutputSize: SizeUInt);
var
  InBuffer, OutBuffer: MTLBufferProtocol;
  PipelineState: MTLComputePipelineStateProtocol;
  CommandBuffer: MTLCommandBufferProtocol;
  CommandEncoder: MTLComputeCommandEncoderProtocol;
  Pool: NSAutoreleasePool;
  Threads, Maximum: MTLSize;
  GroupCountX: UInt32;
  BaseInputSize, BaseOutputSize: SizeUInt;
begin
  if not Assigned(AKernel) or not Assigned(AKernel.CompiledData) then
    raise ETopazRuntimeError.Create(recKernel, [TopazMessage(tmMissingMetalKernel)]);
  if ((AInputSize > 0) and not Assigned(AInputBuffer)) or
     ((AOutputSize > 0) and not Assigned(AOutputBuffer)) then
    raise ETopazRuntimeError.Create(recKernel, [TopazMessage(tmInvalidMetalKernelBuffer)]);
  GroupCountX := KernelDispatchGroupCountX(AKernel);
  if GroupCountX = 0 then
    exit;

  BaseInputSize := AInputSize;
  BaseOutputSize := AOutputSize;
  if BaseInputSize < SizeOf(LongWord) then
    BaseInputSize := SizeOf(LongWord);
  if BaseOutputSize < SizeOf(LongWord) then
    BaseOutputSize := SizeOf(LongWord);

  Pool := NSAutoreleasePool.alloc.init;
  InBuffer := nil;
  OutBuffer := nil;
  try
    Threads := MTLSizeMake(AKernel.NumThreads);
    Maximum := MetalDevice.maxThreadsPerThreadgroup;
    PipelineState := PMetalKernelData(AKernel.CompiledData)^.Pipeline;
    if (AKernel.NumThreads.Count > PipelineState.maxTotalThreadsPerThreadgroup) or
       (Threads.width > Maximum.width) or (Threads.height > Maximum.height) or
       (Threads.depth > Maximum.depth) then
      raise ETopazRuntimeError.Create(recKernel, [
          TopazMessage(tmInvalidMetalThreadgroupDimensions)]);
    InBuffer := MetalDevice.newBufferWithLength_options(BaseInputSize,
      MTLResourceStorageModeShared);
    OutBuffer := MetalDevice.newBufferWithLength_options(BaseOutputSize,
      MTLResourceStorageModeShared);
    if not Assigned(InBuffer) or not Assigned(OutBuffer) or
       not Assigned(InBuffer.contents) or not Assigned(OutBuffer.contents) then
      raise ETopazRuntimeError.Create(recKernel, [
          TopazMessage(tmMetalBufferOrQueueAllocationFailed)]);
    FillChar(InBuffer.contents^, BaseInputSize, 0);
    FillChar(OutBuffer.contents^, BaseOutputSize, 0);
    if AInputSize > 0 then
      Move(AInputBuffer^, InBuffer.contents^, AInputSize);
    CommandBuffer := MetalQueue.commandBuffer;
    if not Assigned(CommandBuffer) then
      raise ETopazRuntimeError.Create(recKernel, [
          TopazMessage(tmMetalCommandBufferCreationFailed)]);
    CommandEncoder := CommandBuffer.computeCommandEncoder;
    if not Assigned(CommandEncoder) then
      raise ETopazRuntimeError.Create(recKernel, [
          TopazMessage(tmMetalComputeEncoderCreationFailed)]);
    CommandEncoder.setComputePipelineState(PipelineState);
    CommandEncoder.setBuffer_offset_atIndex(InBuffer, 0, 0);
    CommandEncoder.setBuffer_offset_atIndex(OutBuffer, 0, 1);
    CommandEncoder.dispatchThreadgroups_threadsPerThreadgroup(
      MTLSizeMake(GroupCountX, 1, 1), Threads);
    CommandEncoder.endEncoding;
    CommandBuffer.commit;
    CommandBuffer.waitUntilCompleted;
    if CommandBuffer.status <> MTLCommandBufferStatusCompleted then
      raise ETopazRuntimeError.Create(recKernel,
        [MetalErrorText(CommandBuffer.error, tmMetalKernelExecutionFailed)]);
    if AOutputSize > 0 then
      Move(OutBuffer.contents^, AOutputBuffer^, AOutputSize);
  finally
    if Assigned(OutBuffer) then
      OutBuffer.release;
    if Assigned(InBuffer) then
      InBuffer.release;
    Pool.drain;
  end;
end;

function MetalGPUMemoryLimit: SizeUInt;
begin
  EnsureMetalDevice;
  Result := MetalDevice.recommendedMaxWorkingSetSize;
end;

function VariableKindAsString(AKind: TTopazGPUVariableKind): String;
begin
  case AKind of
    gvTinyInteger:
      Result := 'char';
    gvSmallInteger:
      Result := 'short';
    gvInteger:
      Result := 'int';
    gvLongInteger:
      Result := 'long';
    gvTinyNatural:
      Result := 'uchar';
    gvSmallNatural:
      Result := 'ushort';
    gvNatural:
      Result := 'uint';
    gvLongNatural:
      Result := 'ulong';
    gvSingle:
      Result := 'float';
    gvDouble:
      Result := 'double';
  end;
end;

procedure MetalFinalize;
begin
  if Assigned(MetalQueue) then
    MetalQueue.release;
  MetalQueue := nil;
  if Assigned(MetalDevice) then
    MetalDevice.release;
  MetalDevice := nil;
end;
