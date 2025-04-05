{ D3D12 (Windows) }

const
  D3DCOMPILER_DLL = 'd3dcompiler_47.dll';
  D3D_COMPILER_VERSION = 47;

  D3DCOMPILE_DEBUG = (1 shl 0);
  D3DCOMPILE_SKIP_VALIDATION = (1 shl 1);
  D3DCOMPILE_SKIP_OPTIMIZATION = (1 shl 2);
  D3DCOMPILE_PACK_MATRIX_ROW_MAJOR = (1 shl 3);
  D3DCOMPILE_PACK_MATRIX_COLUMN_MAJOR = (1 shl 4);
  D3DCOMPILE_PARTIAL_PRECISION = (1 shl 5);
  D3DCOMPILE_FORCE_VS_SOFTWARE_NO_OPT = (1 shl 6);
  D3DCOMPILE_FORCE_PS_SOFTWARE_NO_OPT = (1 shl 7);
  D3DCOMPILE_NO_PRESHADER = (1 shl 8);
  D3DCOMPILE_AVOID_FLOW_CONTROL = (1 shl 9);
  D3DCOMPILE_PREFER_FLOW_CONTROL = (1 shl 10);
  D3DCOMPILE_ENABLE_STRICTNESS = (1 shl 11);
  D3DCOMPILE_ENABLE_BACKWARDS_COMPATIBILITY = (1 shl 12);
  D3DCOMPILE_IEEE_STRICTNESS = (1 shl 13);
  D3DCOMPILE_OPTIMIZATION_LEVEL0 = (1 shl 14);
  D3DCOMPILE_OPTIMIZATION_LEVEL1 = 0;
  D3DCOMPILE_OPTIMIZATION_LEVEL2 = (1 shl 14) or (1 shl 15);
  D3DCOMPILE_OPTIMIZATION_LEVEL3 = (1 shl 15);
  D3DCOMPILE_RESERVED16 = (1 shl 16);
  D3DCOMPILE_RESERVED17 = (1 shl 17);
  D3DCOMPILE_WARNINGS_ARE_ERRORS = (1 shl 18);
  D3DCOMPILE_RESOURCES_MAY_ALIAS = (1 shl 19);
  D3DCOMPILE_ENABLE_UNBOUNDED_DESCRIPTOR_TABLES = (1 shl 20);
  D3DCOMPILE_ALL_RESOURCES_BOUND = (1 shl 21);

  IID_ID3D12Object: TGUID = '{c4fec28f-7966-4e95-9f94-f431cb56c3b8}';
  IID_ID3D12Device: TGUID = '{189819f1-1db6-4b57-be54-1821339b85f7}';
  IID_ID3D12Device1: TGUID = '{77acce80-638e-4e65-8895-c1f23386863e}';
  IID_ID3D12Device2: TGUID = '{30baa41e-b15b-475c-a0bb-1af5c5b64328}';
  IID_ID3D12DeviceChild: TGUID = '{905db94b-a00c-4140-9df5-2b64ca9ea357}';
  IID_ID3D10Blob: TGUID = '{8BA5FB08-5195-40e2-AC58-0D989C3A0102}';
  IID_ID3D12RootSignature: TGUID = '{c54a6b66-72df-4ee8-8be5-a946a1429214}';

type

  { ID3D12Object }

  ID3D12Object = interface(IUnknown)
    [IID_ID3D12Object]
    function GetPrivateData(const riid: TGUID; var pDataSize: UINT; out pData: pointer): HResult; stdcall;
    function SetPrivateData(const riid: TGUID; DataSize: UINT; pData: Pointer): HResult; stdcall;
    function SetPrivateDataInterface(const riid: TGUID; pData: IUnknown): HResult; stdcall;
    function SetName(Name: PWideChar): HResult; stdcall;
  end;

  { ID3D12DeviceChild }

  ID3D12DeviceChild = interface(ID3D12Object)
    [IID_ID3D12DeviceChild]
    function GetDevice(const riid: TGUID; out ppvDevice): HResult; stdcall;
  end;

  { ID3D12RootSignature }

  ID3D12RootSignature = interface(ID3D12DeviceChild)
    [IID_ID3D12RootSignature]
  end;

  { TD3D12_SHADER_BYTECODE }

  TD3D12_SHADER_BYTECODE = record
    pShaderBytecode: PByte;
    BytecodeLength: SIZE_T;
  end;

  { TD3D12_STREAM_OUTPUT_DESC }

  TD3D12_STREAM_OUTPUT_DESC = record
    pSODeclaration: PD3D12_SO_DECLARATION_ENTRY;
    NumEntries: UINT;
    pBufferStrides: PUINT;
    NumStrides: UINT;
    RasterizedStream: UINT;
  end;

  { TD3D12_INPUT_LAYOUT_DESC }

  TD3D12_INPUT_LAYOUT_DESC = record
    pInputElementDescs: PD3D12_INPUT_ELEMENT_DESC;
    NumElements: UINT;
  end;

  TD3D12_INDEX_BUFFER_STRIP_CUT_VALUE = (
    D3D12_INDEX_BUFFER_STRIP_CUT_VALUE_DISABLED = 0,
    D3D12_INDEX_BUFFER_STRIP_CUT_VALUE_0xFFFF = 1,
    D3D12_INDEX_BUFFER_STRIP_CUT_VALUE_0XFFFFFFFF = 2
  );

  { TD3D12_CACHED_PIPELINE_STATE }

  TD3D12_CACHED_PIPELINE_STATE = record
    pCachedBlob: pointer;
    CachedBlobSizeInBytes: SIZE_T;
  end;

  TD3D12_PIPELINE_STATE_FLAGS = (
    D3D12_PIPELINE_STATE_FLAG_NONE = 0,
    D3D12_PIPELINE_STATE_FLAG_TOOL_DEBUG = $1
  );

  { TD3D12_GRAPHICS_PIPELINE_STATE_DESC }

  TD3D12_GRAPHICS_PIPELINE_STATE_DESC = record
    pRootSignature: ID3D12RootSignature;
    VS: TD3D12_SHADER_BYTECODE;
    PS: TD3D12_SHADER_BYTECODE;
    DS: TD3D12_SHADER_BYTECODE;
    HS: TD3D12_SHADER_BYTECODE;
    GS: TD3D12_SHADER_BYTECODE;
    StreamOutput: TD3D12_STREAM_OUTPUT_DESC;
    BlendState: TD3D12_BLEND_DESC;
    SampleMask: UINT;
    RasterizerState: TD3D12_RASTERIZER_DESC;
    DepthStencilState: TD3D12_DEPTH_STENCIL_DESC;
    InputLayout: TD3D12_INPUT_LAYOUT_DESC;
    IBStripCutValue: TD3D12_INDEX_BUFFER_STRIP_CUT_VALUE;
    PrimitiveTopologyType: TD3D12_PRIMITIVE_TOPOLOGY_TYPE;
    NumRenderTargets: UINT;
    RTVFormats: array [0..7] of TDXGI_FORMAT;
    DSVFormat: TDXGI_FORMAT;
    SampleDesc: TDXGI_SAMPLE_DESC;
    NodeMask: UINT;
    CachedPSO: TD3D12_CACHED_PIPELINE_STATE;
    Flags: TD3D12_PIPELINE_STATE_FLAGS;
  end;

  { TD3D12_COMPUTE_PIPELINE_STATE_DESC }

  TD3D12_COMPUTE_PIPELINE_STATE_DESC = record
    pRootSignature: ID3D12RootSignature;
    CS: TD3D12_SHADER_BYTECODE;
    NodeMask: UINT;
    CachedPSO: TD3D12_CACHED_PIPELINE_STATE;
    Flags: TD3D12_PIPELINE_STATE_FLAGS;
  end;

  { TD3D12_RT_FORMAT_ARRAY }

  TD3D12_RT_FORMAT_ARRAY = record
    RTFormats: array [0..7] of TDXGI_FORMAT;
    NumRenderTargets: UINT;
  end;

  { TD3D12_PIPELINE_STATE_STREAM_DESC }

  TD3D12_PIPELINE_STATE_STREAM_DESC = record
    SizeInBytes: SIZE_T;
    pPipelineStateSubobjectStream: Pointer;
  end;

  { ID3D12Device }

  ID3D12Device = interface(ID3D12Object)
    [IID_ID3D12Device]
    function GetNodeCount(): UINT; stdcall;
    function CreateCommandQueue(const pDesc: TD3D12_COMMAND_QUEUE_DESC; const riid: TGUID; out ppCommandQueue): HResult; stdcall;
    function CreateCommandAllocator(_type: TD3D12_COMMAND_LIST_TYPE; const riid: TGUID; out ppCommandAllocator): HResult; stdcall;
    function CreateGraphicsPipelineState(const pDesc: TD3D12_GRAPHICS_PIPELINE_STATE_DESC; const riid: TGUID;
        out ppPipelineState): HResult; stdcall;
    function CreateComputePipelineState(const pDesc: TD3D12_COMPUTE_PIPELINE_STATE_DESC; const riid: TGUID;
        out ppPipelineState): HResult; stdcall;
    function CreateCommandList(nodeMask: UINT; _type: TD3D12_COMMAND_LIST_TYPE; pCommandAllocator: ID3D12CommandAllocator;
        pInitialState: ID3D12PipelineState; const riid: TGUID; out ppCommandList): HResult; stdcall;
    function CheckFeatureSupport(Feature: TD3D12_FEATURE; var pFeatureSupportData: pointer;
        FeatureSupportDataSize: UINT): HResult; stdcall;
    function CreateDescriptorHeap(const pDescriptorHeapDesc: TD3D12_DESCRIPTOR_HEAP_DESC; const riid: TGUID;
        out ppvHeap): HResult; stdcall;
    function GetDescriptorHandleIncrementSize(DescriptorHeapType: TD3D12_DESCRIPTOR_HEAP_TYPE): UINT; stdcall;
    function CreateRootSignature(nodeMask: UINT; pBlobWithRootSignature: Pointer; blobLengthInBytes: SIZE_T;
        const riid: TGUID; out ppvRootSignature): HResult; stdcall;
    procedure CreateConstantBufferView(const pDesc: TD3D12_CONSTANT_BUFFER_VIEW_DESC;
        DestDescriptor: TD3D12_CPU_DESCRIPTOR_HANDLE); stdcall;
    procedure CreateShaderResourceView(pResource: ID3D12Resource; const pDesc: TD3D12_SHADER_RESOURCE_VIEW_DESC;
        DestDescriptor: TD3D12_CPU_DESCRIPTOR_HANDLE); stdcall;
    procedure CreateUnorderedAccessView(pResource: ID3D12Resource; pCounterResource: ID3D12Resource;
        const pDesc: TD3D12_UNORDERED_ACCESS_VIEW_DESC; DestDescriptor: TD3D12_CPU_DESCRIPTOR_HANDLE); stdcall;
    procedure CreateRenderTargetView(pResource: ID3D12Resource; const pDesc: TD3D12_RENDER_TARGET_VIEW_DESC;
        DestDescriptor: TD3D12_CPU_DESCRIPTOR_HANDLE); stdcall;
    procedure CreateDepthStencilView(pResource: ID3D12Resource; const pDesc: TD3D12_DEPTH_STENCIL_VIEW_DESC;
        DestDescriptor: TD3D12_CPU_DESCRIPTOR_HANDLE); stdcall;
    procedure CreateSampler(const pDesc: TD3D12_SAMPLER_DESC; DestDescriptor: TD3D12_CPU_DESCRIPTOR_HANDLE); stdcall;
    procedure CopyDescriptors(NumDestDescriptorRanges: UINT; pDestDescriptorRangeStarts: PD3D12_CPU_DESCRIPTOR_HANDLE;
        pDestDescriptorRangeSizes: PUINT; NumSrcDescriptorRanges: UINT; pSrcDescriptorRangeStarts: PD3D12_CPU_DESCRIPTOR_HANDLE;
        pSrcDescriptorRangeSizes: PUINT; DescriptorHeapsType: TD3D12_DESCRIPTOR_HEAP_TYPE); stdcall;
    procedure CopyDescriptorsSimple(NumDescriptors: UINT; DestDescriptorRangeStart: TD3D12_CPU_DESCRIPTOR_HANDLE;
        SrcDescriptorRangeStart: TD3D12_CPU_DESCRIPTOR_HANDLE; DescriptorHeapsType: TD3D12_DESCRIPTOR_HEAP_TYPE); stdcall;
    function GetResourceAllocationInfo(visibleMask: UINT; numResourceDescs: UINT;
        pResourceDescs: PD3D12_RESOURCE_DESC): TD3D12_RESOURCE_ALLOCATION_INFO; stdcall;
    function GetCustomHeapProperties(nodeMask: UINT; heapType: TD3D12_HEAP_TYPE): TD3D12_HEAP_PROPERTIES; stdcall;
    function CreateCommittedResource(const pHeapProperties: TD3D12_HEAP_PROPERTIES; HeapFlags: TD3D12_HEAP_FLAGS;
        const pResourceDesc: TD3D12_RESOURCE_DESC; InitialResourceState: TD3D12_RESOURCE_STATES;
        const pOptimizedClearValue: TD3D12_CLEAR_VALUE; const riidResource: TGUID; out ppvResource): HResult; stdcall;
    function CreateHeap(const pDesc: TD3D12_HEAP_DESC; const riid: TGUID; out ppvHeap): HResult; stdcall;
    function CreatePlacedResource(pHeap: ID3D12Heap; HeapOffset: UINT64; const pDesc: TD3D12_RESOURCE_DESC;
        InitialState: TD3D12_RESOURCE_STATES; const pOptimizedClearValue: TD3D12_CLEAR_VALUE; const riid: TGUID;
        out ppvResource): HResult; stdcall;
    function CreateReservedResource(const pDesc: TD3D12_RESOURCE_DESC; InitialState: TD3D12_RESOURCE_STATES;
        const pOptimizedClearValue: TD3D12_CLEAR_VALUE; const riid: TGUID; out ppvResource): HResult; stdcall;
    function CreateSharedHandle(pObject: ID3D12DeviceChild; pAttributes: PSECURITY_ATTRIBUTES; Access: DWORD;
        Name: PWideChar; out pHandle: THANDLE): HResult; stdcall;
    function OpenSharedHandle(NTHandle: THANDLE; const riid: TGUID; out ppvObj): HResult; stdcall;
    function OpenSharedHandleByName(Name: PWideChar; Access: DWORD; out pNTHandle: THANDLE): HResult; stdcall;
    function MakeResident(NumObjects: UINT; ppObjects: PID3D12Pageable): HResult; stdcall;
    function Evict(NumObjects: UINT; ppObjects: PID3D12Pageable): HResult; stdcall;
    function CreateFence(InitialValue: UINT64; Flags: TD3D12_FENCE_FLAGS; const riid: TGUID; out ppFence): HResult; stdcall;
    function GetDeviceRemovedReason(): HResult; stdcall;
    procedure GetCopyableFootprints(const pResourceDesc: TD3D12_RESOURCE_DESC; FirstSubresource: UINT;
        NumSubresources: UINT; BaseOffset: UINT64; out pLayouts: PD3D12_PLACED_SUBRESOURCE_FOOTPRINT;
        out pNumRows: PUINT; out pRowSizeInBytes: PUINT64; out pTotalBytes: UINT64); stdcall;
    function CreateQueryHeap(const pDesc: TD3D12_QUERY_HEAP_DESC; const riid: TGUID; out ppvHeap): HResult; stdcall;
    function SetStablePowerState(Enable: boolean): HResult; stdcall;
    function CreateCommandSignature(const pDesc: TD3D12_COMMAND_SIGNATURE_DESC; pRootSignature: ID3D12RootSignature;
        const riid: TGUID; out ppvCommandSignature): HResult; stdcall;
    procedure GetResourceTiling(pTiledResource: ID3D12Resource; out pNumTilesForEntireResource: UINT;
        out pPackedMipDesc: TD3D12_PACKED_MIP_INFO; out pStandardTileShapeForNonPackedMips: TD3D12_TILE_SHAPE;
        var pNumSubresourceTilings: UINT; FirstSubresourceTilingToGet: UINT;
        out pSubresourceTilingsForNonPackedMips: PD3D12_SUBRESOURCE_TILING); stdcall;
    function GetAdapterLuid(): LUID; stdcall;
  end;

  { ID3D12Device1 }

  ID3D12Device1 = interface(ID3D12Device)
    [IID_ID3D12Device1]
    function CreatePipelineLibrary(pLibraryBlob: Pointer; BlobLength: SIZE_T; const riid: TGUID;
        out ppPipelineLibrary): HResult; stdcall;
    function SetEventOnMultipleFenceCompletion(ppFences: PID3D12Fence; pFenceValues: PUINT64; NumFences: UINT;
        Flags: TD3D12_MULTIPLE_FENCE_WAIT_FLAGS; hEvent: HANDLE): HResult; stdcall;
    function SetResidencyPriority(NumObjects: UINT; ppObjects: PID3D12Pageable;
        pPriorities: PD3D12_RESIDENCY_PRIORITY): HResult; stdcall;
  end;

  { ID3D12Device2 }

  ID3D12Device2 = interface(ID3D12Device1)
    [IID_ID3D12Device2]
    function CreatePipelineState(const pDesc: TD3D12_PIPELINE_STATE_STREAM_DESC; const riid: TGUID;
        out ppPipelineState): HResult; stdcall;
  end;

  { TD3D_SHADER_MACRO }

  TD3D_SHADER_MACRO = record
    Name: PAnsiChar;
    Definition: PAnsiChar;
  end;

  PD3D_SHADER_MACRO = ^TD3D_SHADER_MACRO;

  { ID3D10Blob }

  ID3D10Blob = interface(IUnknown)
    [IID_ID3D10Blob]
    function GetBufferPointer(): pointer; stdcall;
    function GetBufferSize(): SIZE_T; stdcall;
  end;

  PID3D10Blob = ^ID3D10Blob;
  ID3DBlob = ID3D10Blob;
  PID3DBlob = ^ID3DBlob;

const
   D3D12KernelSourceTemplate =
     'struct TopazInput { %s };' + LineEnding +
     'struct TopazOutput { %s };' + LineEnding +
     'StructuredBuffer<TopazInput> local : register(u0);' + LineEnding +
     'RWStructuredBuffer<TopazOutput> result : register(u1);' + LineEnding +
     '[numthreads(%d, %d, %d)]' + LineEnding +
     'void ' + TOPAZ_GPU_KERNEL_ENTRYPOINT + '(uint3 index : SV_DispatchThreadID) ' +
     '{ %s }';

  function D3DCompile(pSrcData: Pointer; SrcDataSize: SIZE_T; pSourceName: PAnsiChar; pDefines: PD3D_SHADER_MACRO;
    pInclude: ID3DInclude; pEntrypoint: PAnsiChar; pTarget: PAnsiChar; Flags1: UINT; Flags2: UINT; out ppCode: ID3DBlob;
    out ppErrorMsgs: ID3DBlob): HResult; stdcall; external D3DCOMPILER_DLL; // change to dynlib


procedure RunKernelCode(ASource: String; AInputBuffer, AOutputBuffer: Pointer;
  AInputSize, AOutputSize: SizeUInt; ANumThreads: TTopazGPUNumThreads);
begin

end;

procedure CompileKernel(AStmt: TTopazKernelStatement; out AKernel: TTopazGPUKernel);
begin

end;

function GPUMemoryLimit: SizeUInt;
begin

end;

function VariableKindAsString(AKind: TTopazGPUVariableKind): String;
begin
  case AKind of
    gvTinyInteger:
      Result := 'min12int';
    gvSmallInteger:
      Result := 'int16_t';
    gvInteger:
      Result := 'int';
    gvLongInteger:
      Result := 'int64_t';
    gvTinyNatural:
      Result := 'min12uint';
    gvSmallNatural:
      Result := 'uint16_t';
    gvNatural:
      Result := 'uint';
    gvLongNatural:
      Result := 'uint64_t';
    gvSingle:
      Result := 'float';
    gvDouble:
      Result := 'double';
  end;
end;

procedure InitializeGPU;
begin

end;

procedure FinalizeGPU;
begin

end;

