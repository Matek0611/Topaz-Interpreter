{ Metal (macOS) }

{$linkframework Metal}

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
    function commandBufferWithUnretainedReferences: MTLCommandBufferProtocol; message 'commandBufferWithUnretainedReferences';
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
    function newBufferWithLength_options(length: NSUInteger; options: MTLResourceOptions): MTLBufferProtocol; message 'newBufferWithLength:options:';
    function newCommandQueue: MTLCommandQueueProtocol; message 'newCommandQueue';
    function newLibraryWithSource_options_error(source: NSString; options: MTLCompileOptions; error: NSErrorPtr): MTLLibraryProtocol; message 'newLibraryWithSource:options:error:';
    function newComputePipelineStateWithFunction_error(computeFunction: MTLFunctionProtocol; error: NSErrorPtr): MTLComputePipelineStateProtocol; message 'newComputePipelineStateWithFunction:error:';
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
    function newFunctionWithName (functionName: NSString): MTLFunctionProtocol; message 'newFunctionWithName:';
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

  MTLComputeCommandEncoderProtocol = objcprotocol external name 'MTLComputeCommandEncoder' (MTLCommandEncoderProtocol)
    procedure setComputePipelineState (state: MTLComputePipelineStateProtocol); message 'setComputePipelineState:';
    procedure setBytes_length_atIndex (bytes: pointer; length: NSUInteger; index: NSUInteger); message 'setBytes:length:atIndex:';
    procedure setBuffer_offset_atIndex (buffer: MTLBufferProtocol; offset: NSUInteger; index: NSUInteger); message 'setBuffer:offset:atIndex:';
    procedure setBufferOffset_atIndex (offset: NSUInteger; index: NSUInteger); message 'setBufferOffset:atIndex:';
    procedure setBuffers_offsets_withRange (buffers: MTLBufferProtocol; offsets: NSUIntegerPtr; range: NSRange); message 'setBuffers:offsets:withRange:';
    procedure setThreadgroupMemoryLength_atIndex (length: NSUInteger; index: NSUInteger); message 'setThreadgroupMemoryLength:atIndex:';
    procedure useResource_usage (resource: MTLResourceProtocol; usage: MTLResourceUsage); message 'useResource:usage:';
    procedure useResources_count_usage (resources: MTLResourceProtocol; count: NSUInteger; usage: MTLResourceUsage); message 'useResources:count:usage:';
    procedure dispatchThreadgroups_threadsPerThreadgroup (threadgroupsPerGrid: MTLSize; threadsPerThreadgroup: MTLSize); message 'dispatchThreadgroups:threadsPerThreadgroup:';
  end;

const
  MTLLanguageVersion1_0 = 1 shl 16 { available in NA, 9_0 };
  MTLLanguageVersion1_1 = 1 shl 16 { available in 10_11, 9_0 };
  MTLLanguageVersion1_2 = 1 shl 16 { available in 10_12, 10_0 };
  MTLLanguageVersion2_0 = 2 shl 16 { available in 10_13, 11_0 };

  MTLStorageModeShared = 0;
  MTLStorageModeManaged = 1 { available in 10_11, NA };
  MTLStorageModePrivate = 2;
  MTLStorageModeMemoryless = 3 { available in NA, 10_0 };

  MTLResourceCPUCacheModeShift = 0;
  MTLResourceStorageModeShift = 4;
  MTLResourceHazardTrackingModeShift = 8;

  MTLResourceStorageModeShared = MTLStorageModeShared shl MTLResourceStorageModeShift { available in 10_11, 9_0 };
  MTLResourceStorageModeManaged = MTLStorageModeManaged shl MTLResourceStorageModeShift { available in 10_11, NA };
  MTLResourceStorageModePrivate = MTLStorageModePrivate shl MTLResourceStorageModeShift { available in 10_11, 9_0 };
  MTLResourceStorageModeMemoryless = MTLStorageModeMemoryless shl MTLResourceStorageModeShift { available in NA,    10_0 };
  MTLResourceHazardTrackingModeUntracked = $1 shl MTLResourceHazardTrackingModeShift { available in 10_13, 10_0 };

  MTLResourceUsageRead = 1 shl 0;
  MTLResourceUsageWrite = 1 shl 1;
  MTLResourceUsageSample = 1 shl 2;

  MTLKernelSourceTemplate =
    '#include <metal_stdlib>' + LineEnding +
    'using namespace metal;' + LineEnding +
    'struct TopazInput { %s };' + LineEnding +
    'struct TopazOutput { %s };' + LineEnding +
    '[[kernel]] void ' + TOPAZ_GPU_KERNEL_ENTRYPOINT +
      'TopazInput local [[buffer(0)]], TopazOutput result [[buffer(1)]], ' +
      'const uint3 index [[thread_position_in_grid]])' + LineEnding +
    '{ %s }';

var
  device: MTLDeviceProtocol = nil;

function MTLCreateSystemDefaultDevice: MTLDeviceProtocol; cdecl; external;

function MTLSizeMake(width, height, depth: NSUInteger): MTLSize; overload;
begin
  Result.width := width;
  Result.height := height;
  Result.depth := depth;
end;

function MTLSizeMake(numthreads: TTopazGPUNumThreads): MTLSize; overload;
begin
  Result.width := numthreads.X mod device.maxThreadsPerThreadgroup.width;
  Result.height := numthreads.Y mod device.maxThreadsPerThreadgroup.height;
  Result.depth := numthreads.Z mod device.maxThreadsPerThreadgroup.depth;
end;

procedure FreeKernelCompiledData(AData: Pointer);
begin

end;

procedure RunKernel(AKernel: TTopazGPUKernel; AInputBuffer,
  AOutputBuffer: Pointer; AInputSize, AOutputSize: SizeUInt);
var
  inbuffer, outbuffer: MTLBufferProtocol;
  commandqueue: MTLCommandQueueProtocol;
  options: MTLCompileOptions;
  lib: MTLLibraryProtocol;
  error: NSError;
  kernel: MTLFunctionProtocol;
  pipelinestate: MTLComputePipelineStateProtocol;
  commandbuffer: MTLCommandBufferProtocol;
  commandencoder: MTLComputeCommandEncoderProtocol;
begin
  if not Assigned(device) then
    raise ETopazRuntimeError.Create(recKernel, ['Metal is not supported on this device.']);

  //commandqueue := device.newCommandQueue.autorelease;
  //options := MTLCompileOptions.alloc.init.autorelease;
  //options.setLanguageVersion(MTLLanguageVersion2_0);
  //lib := device.newLibraryWithSource_options_error(NSStr(ASource), options, @error);
  //
  //if not Assigned(lib) then
  //  raise ETopazRuntimeError.Create(recKernel, [UTF8String(error.localizedDescription)]);
  //
  //lib.autorelease;
  //kernel := lib.newFunctionWithName(NSStr(TOPAZ_GPU_KERNEL_ENTRYPOINT));
  //
  //if not Assigned(kernel) then
  //  raise ETopazRuntimeError.Create(recKernel, ['Failed to initialize kernel entry point.']);
  //
  //kernel.autorelease;
  //pipelinestate := device.newComputePipelineStateWithFunction_error(kernel, @error);
  //
  //if not Assigned(pipelinestate) then
  //  raise ETopazRuntimeError.Create(recKernel, [UTF8String(error.localizedDescription)]);
  //
  //pipelinestate.autorelease;
  //inbuffer := device.newBufferWithLength_options(AInputSize, MTLResourceStorageModeShared).autorelease;
  //outbuffer := device.newBufferWithLength_options(AOutputSize, MTLResourceStorageModeShared).autorelease;
  //
  //Move(AInputBuffer^, inbuffer.contents^, AInputSize);
  //commandbuffer := commandQueue.commandBuffer;
  //commandencoder := commandBuffer.computeCommandEncoder;
  //commandEncoder.setComputePipelineState(pipelinestate);
  //commandEncoder.setBuffer_offset_atIndex(inbuffer, 0, 0);
  //commandEncoder.setBuffer_offset_atIndex(outbuffer, 0, 1);
  //commandEncoder.dispatchThreadgroups_threadsPerThreadgroup(MTLSizeMake(ANumThreads), MTLSizeMake(ANumThreads));
  //commandEncoder.endEncoding;
  //commandBuffer.commit;
  //commandBuffer.waitUntilCompleted;
  //Move(outbuffer.contents^, AOutputBuffer^, AOutputSize);
end;

procedure CompileKernel(AStmt: TTopazKernelStatement; out AKernel: TTopazGPUKernel);
begin

end;

function GPUMemoryLimit: SizeUInt;
begin
  Result := device.recommendedMaxWorkingSetSize;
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

procedure InitializeGPU;
begin
  device := MTLCreateSystemDefaultDevice;
end;

procedure FinalizeGPU;
begin
  if Assigned(device) then
    device.release;
end;

