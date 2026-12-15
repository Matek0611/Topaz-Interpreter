{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

{$packrecords c}

type
  TVkResult = LongInt;
  TVkBool32 = LongWord;
  TVkFlags = LongWord;
  TVkDeviceSize = QWord;
  TVkHandle = QWord;
  TVkInstance = Pointer;
  TVkPhysicalDevice = Pointer;
  TVkDevice = Pointer;
  TVkQueue = Pointer;
  TVkCommandBuffer = Pointer;

  TVkPhysicalDeviceFeatures = array[0..54] of TVkBool32;

  PVkInstance = ^TVkInstance;
  PVkPhysicalDevice = ^TVkPhysicalDevice;
  PVkDevice = ^TVkDevice;
  PVkQueue = ^TVkQueue;
  PVkCommandBuffer = ^TVkCommandBuffer;
  PVkHandle = ^TVkHandle;
  PVkDeviceSize = ^TVkDeviceSize;

  { TVkApplicationInfo }

  TVkApplicationInfo = record
    SType: LongWord;
    PNext: Pointer;
    PApplicationName: PAnsiChar;
    ApplicationVersion: LongWord;
    PEngineName: PAnsiChar;
    EngineVersion: LongWord;
    ApiVersion: LongWord;
  end;
  PVkApplicationInfo = ^TVkApplicationInfo;

  { TVkInstanceCreateInfo }

  TVkInstanceCreateInfo = record
    SType: LongWord;
    PNext: Pointer;
    Flags: TVkFlags;
    PApplicationInfo: PVkApplicationInfo;
    EnabledLayerCount: LongWord;
    PEnabledLayerNames: Pointer;
    EnabledExtensionCount: LongWord;
    PEnabledExtensionNames: Pointer;
  end;
  PVkInstanceCreateInfo = ^TVkInstanceCreateInfo;

  { TVkDeviceQueueCreateInfo }

  TVkDeviceQueueCreateInfo = record
    SType: LongWord;
    PNext: Pointer;
    Flags: TVkFlags;
    QueueFamilyIndex: LongWord;
    QueueCount: LongWord;
    PQueuePriorities: PSingle;
  end;
  PVkDeviceQueueCreateInfo = ^TVkDeviceQueueCreateInfo;

  { TVkDeviceCreateInfo }

  TVkDeviceCreateInfo = record
    SType: LongWord;
    PNext: Pointer;
    Flags: TVkFlags;
    QueueCreateInfoCount: LongWord;
    PQueueCreateInfos: PVkDeviceQueueCreateInfo;
    EnabledLayerCount: LongWord;
    PEnabledLayerNames: Pointer;
    EnabledExtensionCount: LongWord;
    PEnabledExtensionNames: Pointer;
    PEnabledFeatures: Pointer;
  end;
  PVkDeviceCreateInfo = ^TVkDeviceCreateInfo;

  { TVkQueueFamilyProperties }

  TVkQueueFamilyProperties = record
    QueueFlags: TVkFlags;
    QueueCount: LongWord;
    TimestampValidBits: LongWord;
    MinImageTransferGranularity: array[0..2] of LongWord;
  end;
  PVkQueueFamilyProperties = ^TVkQueueFamilyProperties;

  { TVkMemoryType }

  TVkMemoryType = record
    PropertyFlags: LongWord;
    HeapIndex: LongWord;
  end;
  PVkMemoryType = ^TVkMemoryType;

  { TVkMemoryHeap }

  TVkMemoryHeap = record
    Size: TVkDeviceSize;
    Flags: LongWord;
  end;
  PVkMemoryHeap = ^TVkMemoryHeap;

  { TVkPhysicalDeviceMemoryProperties }

  TVkPhysicalDeviceMemoryProperties = record
    MemoryTypeCount: LongWord;
    MemoryTypes: array[0..31] of TVkMemoryType;
    MemoryHeapCount: LongWord;
    MemoryHeaps: array[0..15] of TVkMemoryHeap;
  end;
  PVkPhysicalDeviceMemoryProperties = ^TVkPhysicalDeviceMemoryProperties;

  { TVkBufferCreateInfo }

  TVkBufferCreateInfo = record
    SType: LongWord;
    PNext: Pointer;
    Flags: TVkFlags;
    Size: TVkDeviceSize;
    Usage: TVkFlags;
    SharingMode: LongWord;
    QueueFamilyIndexCount: LongWord;
    PQueueFamilyIndices: PLongWord;
  end;
  PVkBufferCreateInfo = ^TVkBufferCreateInfo;

  { TVkMemoryRequirements }

  TVkMemoryRequirements = record
    Size: TVkDeviceSize;
    Alignment: TVkDeviceSize;
    MemoryTypeBits: LongWord;
  end;
  PVkMemoryRequirements = ^TVkMemoryRequirements;

  { TVkMemoryAllocateInfo }

  TVkMemoryAllocateInfo = record
    SType: LongWord;
    PNext: Pointer;
    AllocationSize: TVkDeviceSize;
    MemoryTypeIndex: LongWord;
  end;
  PVkMemoryAllocateInfo = ^TVkMemoryAllocateInfo;

  { TVkDescriptorSetLayoutBinding }

  TVkDescriptorSetLayoutBinding = record
    Binding: LongWord;
    DescriptorType: LongWord;
    DescriptorCount: LongWord;
    StageFlags: TVkFlags;
    PImmutableSamplers: Pointer;
  end;
  PVkDescriptorSetLayoutBinding = ^TVkDescriptorSetLayoutBinding;

  { TVkDescriptorSetLayoutCreateInfo }

  TVkDescriptorSetLayoutCreateInfo = record
    SType: LongWord;
    PNext: Pointer;
    Flags: TVkFlags;
    BindingCount: LongWord;
    PBindings: PVkDescriptorSetLayoutBinding;
  end;
  PVkDescriptorSetLayoutCreateInfo = ^TVkDescriptorSetLayoutCreateInfo;

  { TVkPipelineLayoutCreateInfo }

  TVkPipelineLayoutCreateInfo = record
    SType: LongWord;
    PNext: Pointer;
    Flags: TVkFlags;
    SetLayoutCount: LongWord;
    PSetLayouts: PVkHandle;
    PushConstantRangeCount: LongWord;
    PPushConstantRanges: Pointer;
  end;
  PVkPipelineLayoutCreateInfo = ^TVkPipelineLayoutCreateInfo;

  { TVkShaderModuleCreateInfo }

  TVkShaderModuleCreateInfo = record
    SType: LongWord;
    PNext: Pointer;
    Flags: TVkFlags;
    CodeSize: SizeUInt;
    PCode: PLongWord;
  end;
  PVkShaderModuleCreateInfo = ^TVkShaderModuleCreateInfo;

  { TVkPipelineShaderStageCreateInfo }

  TVkPipelineShaderStageCreateInfo = record
    SType: LongWord;
    PNext: Pointer;
    Flags: TVkFlags;
    Stage: TVkFlags;
    Module: TVkHandle;
    PName: PAnsiChar;
    PSpecializationInfo: Pointer;
  end;
  PVkPipelineShaderStageCreateInfo = ^TVkPipelineShaderStageCreateInfo;

  { TVkComputePipelineCreateInfo }

  TVkComputePipelineCreateInfo = record
    SType: LongWord;
    PNext: Pointer;
    Flags: TVkFlags;
    Stage: TVkPipelineShaderStageCreateInfo;
    Layout: TVkHandle;
    BasePipelineHandle: TVkHandle;
    BasePipelineIndex: LongInt;
  end;
  PVkComputePipelineCreateInfo = ^TVkComputePipelineCreateInfo;

  { TVkDescriptorPoolSize }

  TVkDescriptorPoolSize = record
    DescriptorType: LongWord;
    DescriptorCount: LongWord;
  end;
  PVkDescriptorPoolSize = ^TVkDescriptorPoolSize;

  { TVkDescriptorPoolCreateInfo }

  TVkDescriptorPoolCreateInfo = record
    SType: LongWord;
    PNext: Pointer;
    Flags: TVkFlags;
    MaxSets: LongWord;
    PoolSizeCount: LongWord;
    PPoolSizes: PVkDescriptorPoolSize;
  end;
  PVkDescriptorPoolCreateInfo = ^TVkDescriptorPoolCreateInfo;

  { TVkDescriptorSetAllocateInfo }

  TVkDescriptorSetAllocateInfo = record
    SType: LongWord;
    PNext: Pointer;
    DescriptorPool: TVkHandle;
    DescriptorSetCount: LongWord;
    PSetLayouts: PVkHandle;
  end;
  PVkDescriptorSetAllocateInfo = ^TVkDescriptorSetAllocateInfo;

  { TVkDescriptorBufferInfo }

  TVkDescriptorBufferInfo = record
    Buffer: TVkHandle;
    Offset: TVkDeviceSize;
    Range: TVkDeviceSize;
  end;
  PVkDescriptorBufferInfo = ^TVkDescriptorBufferInfo;

  { TVkWriteDescriptorSet }

  TVkWriteDescriptorSet = record
    SType: LongWord;
    PNext: Pointer;
    DstSet: TVkHandle;
    DstBinding: LongWord;
    DstArrayElement: LongWord;
    DescriptorCount: LongWord;
    DescriptorType: LongWord;
    PImageInfo: Pointer;
    PBufferInfo: PVkDescriptorBufferInfo;
    PTexelBufferView: Pointer;
  end;
  PVkWriteDescriptorSet = ^TVkWriteDescriptorSet;

  { TVkCommandPoolCreateInfo }

  TVkCommandPoolCreateInfo = record
    SType: LongWord;
    PNext: Pointer;
    Flags: TVkFlags;
    QueueFamilyIndex: LongWord;
  end;
  PVkCommandPoolCreateInfo = ^TVkCommandPoolCreateInfo;

  { TVkCommandBufferAllocateInfo }

  TVkCommandBufferAllocateInfo = record
    SType: LongWord;
    PNext: Pointer;
    CommandPool: TVkHandle;
    Level: LongWord;
    CommandBufferCount: LongWord;
  end;
  PVkCommandBufferAllocateInfo = ^TVkCommandBufferAllocateInfo;

  { TVkCommandBufferBeginInfo }

  TVkCommandBufferBeginInfo = record
    SType: LongWord;
    PNext: Pointer;
    Flags: TVkFlags;
    PInheritanceInfo: Pointer;
  end;
  PVkCommandBufferBeginInfo = ^TVkCommandBufferBeginInfo;

  { TVkMemoryBarrier }

  TVkMemoryBarrier = record
    SType: LongWord;
    PNext: Pointer;
    SrcAccessMask: TVkFlags;
    DstAccessMask: TVkFlags;
  end;
  PVkMemoryBarrier = ^TVkMemoryBarrier;

  { TVkSubmitInfo }

  TVkSubmitInfo = record
    SType: LongWord;
    PNext: Pointer;
    WaitSemaphoreCount: LongWord;
    PWaitSemaphores: PVkHandle;
    PWaitDstStageMask: PLongWord;
    CommandBufferCount: LongWord;
    PCommandBuffers: Pointer;
    SignalSemaphoreCount: LongWord;
    PSignalSemaphores: PVkHandle;
  end;
  PVkSubmitInfo = ^TVkSubmitInfo;

  TVkCreateInstance = function(CreateInfo: PVkInstanceCreateInfo;
    Allocator: Pointer; Instance: PVkInstance): TVkResult; cdecl;
  TVkDestroyInstance = procedure(Instance: TVkInstance;
    Allocator: Pointer); cdecl;
  TVkEnumeratePhysicalDevices = function(Instance: TVkInstance;
    Count: PLongWord; Devices: PVkPhysicalDevice): TVkResult; cdecl;
  TVkGetPhysicalDeviceQueueFamilyProperties = procedure(
    PhysicalDevice: TVkPhysicalDevice; Count: PLongWord;
    Properties: PVkQueueFamilyProperties); cdecl;
  TVkGetPhysicalDeviceFeatures = procedure(
    PhysicalDevice: TVkPhysicalDevice; Features: Pointer); cdecl;
  TVkGetPhysicalDeviceMemoryProperties = procedure(
    PhysicalDevice: TVkPhysicalDevice; Properties: Pointer); cdecl;
  TVkCreateDevice = function(PhysicalDevice: TVkPhysicalDevice;
    CreateInfo: PVkDeviceCreateInfo; Allocator: Pointer;
    Device: PVkDevice): TVkResult; cdecl;
  TVkDestroyDevice = procedure(Device: TVkDevice; Allocator: Pointer); cdecl;
  TVkGetDeviceQueue = procedure(Device: TVkDevice; QueueFamilyIndex,
    QueueIndex: LongWord; Queue: PVkQueue); cdecl;
  TVkCreateBuffer = function(Device: TVkDevice;
    CreateInfo: PVkBufferCreateInfo; Allocator: Pointer;
    Buffer: PVkHandle): TVkResult; cdecl;
  TVkDestroyBuffer = procedure(Device: TVkDevice; Buffer: TVkHandle;
    Allocator: Pointer); cdecl;
  TVkGetBufferMemoryRequirements = procedure(Device: TVkDevice;
    Buffer: TVkHandle; Requirements: PVkMemoryRequirements); cdecl;
  TVkAllocateMemory = function(Device: TVkDevice;
    AllocateInfo: PVkMemoryAllocateInfo; Allocator: Pointer;
    Memory: PVkHandle): TVkResult; cdecl;
  TVkFreeMemory = procedure(Device: TVkDevice; Memory: TVkHandle;
    Allocator: Pointer); cdecl;
  TVkBindBufferMemory = function(Device: TVkDevice; Buffer, Memory: TVkHandle;
    Offset: TVkDeviceSize): TVkResult; cdecl;
  TVkMapMemory = function(Device: TVkDevice; Memory: TVkHandle;
    Offset, Size: TVkDeviceSize; Flags: TVkFlags;
    Data: PPointer): TVkResult; cdecl;
  TVkUnmapMemory = procedure(Device: TVkDevice; Memory: TVkHandle); cdecl;
  TVkCreateDescriptorSetLayout = function(Device: TVkDevice;
    CreateInfo: PVkDescriptorSetLayoutCreateInfo; Allocator: Pointer;
    Layout: PVkHandle): TVkResult; cdecl;
  TVkDestroyDescriptorSetLayout = procedure(Device: TVkDevice;
    Layout: TVkHandle; Allocator: Pointer); cdecl;
  TVkCreatePipelineLayout = function(Device: TVkDevice;
    CreateInfo: PVkPipelineLayoutCreateInfo; Allocator: Pointer;
    Layout: PVkHandle): TVkResult; cdecl;
  TVkDestroyPipelineLayout = procedure(Device: TVkDevice;
    Layout: TVkHandle; Allocator: Pointer); cdecl;
  TVkCreateShaderModule = function(Device: TVkDevice;
    CreateInfo: PVkShaderModuleCreateInfo; Allocator: Pointer;
    ShaderModule: PVkHandle): TVkResult; cdecl;
  TVkDestroyShaderModule = procedure(Device: TVkDevice;
    ShaderModule: TVkHandle; Allocator: Pointer); cdecl;
  TVkCreateComputePipelines = function(Device: TVkDevice; PipelineCache: TVkHandle;
    CreateInfoCount: LongWord; CreateInfos: PVkComputePipelineCreateInfo;
    Allocator: Pointer; Pipelines: PVkHandle): TVkResult; cdecl;
  TVkDestroyPipeline = procedure(Device: TVkDevice; Pipeline: TVkHandle;
    Allocator: Pointer); cdecl;
  TVkCreateDescriptorPool = function(Device: TVkDevice;
    CreateInfo: PVkDescriptorPoolCreateInfo; Allocator: Pointer;
    Pool: PVkHandle): TVkResult; cdecl;
  TVkDestroyDescriptorPool = procedure(Device: TVkDevice; Pool: TVkHandle;
    Allocator: Pointer); cdecl;
  TVkAllocateDescriptorSets = function(Device: TVkDevice;
    AllocateInfo: PVkDescriptorSetAllocateInfo;
    Sets: PVkHandle): TVkResult; cdecl;
  TVkUpdateDescriptorSets = procedure(Device: TVkDevice;
    WriteCount: LongWord; Writes: PVkWriteDescriptorSet;
    CopyCount: LongWord; Copies: Pointer); cdecl;
  TVkCreateCommandPool = function(Device: TVkDevice;
    CreateInfo: PVkCommandPoolCreateInfo; Allocator: Pointer;
    Pool: PVkHandle): TVkResult; cdecl;
  TVkDestroyCommandPool = procedure(Device: TVkDevice; Pool: TVkHandle;
    Allocator: Pointer); cdecl;
  TVkAllocateCommandBuffers = function(Device: TVkDevice;
    AllocateInfo: PVkCommandBufferAllocateInfo;
    CommandBuffers: PVkCommandBuffer): TVkResult; cdecl;
  TVkBeginCommandBuffer = function(CommandBuffer: TVkCommandBuffer;
    BeginInfo: PVkCommandBufferBeginInfo): TVkResult; cdecl;
  TVkEndCommandBuffer = function(CommandBuffer: TVkCommandBuffer): TVkResult; cdecl;
  TVkCmdBindPipeline = procedure(CommandBuffer: TVkCommandBuffer;
    BindPoint: LongWord; Pipeline: TVkHandle); cdecl;
  TVkCmdBindDescriptorSets = procedure(CommandBuffer: TVkCommandBuffer;
    BindPoint: LongWord; Layout: TVkHandle; FirstSet, SetCount: LongWord;
    Sets: PVkHandle; DynamicOffsetCount: LongWord;
    DynamicOffsets: PLongWord); cdecl;
  TVkCmdDispatch = procedure(CommandBuffer: TVkCommandBuffer;
    GroupCountX, GroupCountY, GroupCountZ: LongWord); cdecl;
  TVkCmdPipelineBarrier = procedure(CommandBuffer: TVkCommandBuffer;
    SrcStageMask, DstStageMask, DependencyFlags: TVkFlags;
    MemoryBarrierCount: LongWord; MemoryBarriers: PVkMemoryBarrier;
    BufferMemoryBarrierCount: LongWord; BufferMemoryBarriers: Pointer;
    ImageMemoryBarrierCount: LongWord; ImageMemoryBarriers: Pointer); cdecl;
  TVkQueueSubmit = function(Queue: TVkQueue; SubmitCount: LongWord;
    Submits: PVkSubmitInfo; Fence: TVkHandle): TVkResult; cdecl;
  TVkQueueWaitIdle = function(Queue: TVkQueue): TVkResult; cdecl;

  { TVulkanKernelData }

  TVulkanKernelData = record
    SourceCode: String;
    DescriptorSetLayout: TVkHandle;
    PipelineLayout: TVkHandle;
    Pipeline: TVkHandle;
  end;
  PVulkanKernelData = ^TVulkanKernelData;

  { TVulkanBuffer }

  TVulkanBuffer = record
    Buffer: TVkHandle;
    Memory: TVkHandle;
    Mapped: Pointer;
    Size: TVkDeviceSize;
  end;

var
  VulkanLibrary: TLibHandle = NilHandle;
  VulkanInstance: TVkInstance = nil;
  VulkanPhysicalDevice: TVkPhysicalDevice = nil;
  VulkanDevice: TVkDevice = nil;
  VulkanQueue: TVkQueue = nil;
  VulkanQueueFamily: LongWord = 0;
  VulkanShaderInt64: Boolean = False;
  VulkanMemoryProperties: TVkPhysicalDeviceMemoryProperties;

  vkCreateInstance: TVkCreateInstance;
  vkDestroyInstance: TVkDestroyInstance;
  vkEnumeratePhysicalDevices: TVkEnumeratePhysicalDevices;
  vkGetPhysicalDeviceQueueFamilyProperties: TVkGetPhysicalDeviceQueueFamilyProperties;
  vkGetPhysicalDeviceFeatures: TVkGetPhysicalDeviceFeatures;
  vkGetPhysicalDeviceMemoryProperties: TVkGetPhysicalDeviceMemoryProperties;
  vkCreateDevice: TVkCreateDevice;
  vkDestroyDevice: TVkDestroyDevice;
  vkGetDeviceQueue: TVkGetDeviceQueue;
  vkCreateBuffer: TVkCreateBuffer;
  vkDestroyBuffer: TVkDestroyBuffer;
  vkGetBufferMemoryRequirements: TVkGetBufferMemoryRequirements;
  vkAllocateMemory: TVkAllocateMemory;
  vkFreeMemory: TVkFreeMemory;
  vkBindBufferMemory: TVkBindBufferMemory;
  vkMapMemory: TVkMapMemory;
  vkUnmapMemory: TVkUnmapMemory;
  vkCreateDescriptorSetLayout: TVkCreateDescriptorSetLayout;
  vkDestroyDescriptorSetLayout: TVkDestroyDescriptorSetLayout;
  vkCreatePipelineLayout: TVkCreatePipelineLayout;
  vkDestroyPipelineLayout: TVkDestroyPipelineLayout;
  vkCreateShaderModule: TVkCreateShaderModule;
  vkDestroyShaderModule: TVkDestroyShaderModule;
  vkCreateComputePipelines: TVkCreateComputePipelines;
  vkDestroyPipeline: TVkDestroyPipeline;
  vkCreateDescriptorPool: TVkCreateDescriptorPool;
  vkDestroyDescriptorPool: TVkDestroyDescriptorPool;
  vkAllocateDescriptorSets: TVkAllocateDescriptorSets;
  vkUpdateDescriptorSets: TVkUpdateDescriptorSets;
  vkCreateCommandPool: TVkCreateCommandPool;
  vkDestroyCommandPool: TVkDestroyCommandPool;
  vkAllocateCommandBuffers: TVkAllocateCommandBuffers;
  vkBeginCommandBuffer: TVkBeginCommandBuffer;
  vkEndCommandBuffer: TVkEndCommandBuffer;
  vkCmdBindPipeline: TVkCmdBindPipeline;
  vkCmdBindDescriptorSets: TVkCmdBindDescriptorSets;
  vkCmdDispatch: TVkCmdDispatch;
  vkCmdPipelineBarrier: TVkCmdPipelineBarrier;
  vkQueueSubmit: TVkQueueSubmit;
  vkQueueWaitIdle: TVkQueueWaitIdle;

const
  VK_SUCCESS = 0;
  VK_STRUCTURE_TYPE_APPLICATION_INFO = 0;
  VK_STRUCTURE_TYPE_INSTANCE_CREATE_INFO = 1;
  VK_STRUCTURE_TYPE_DEVICE_QUEUE_CREATE_INFO = 2;
  VK_STRUCTURE_TYPE_DEVICE_CREATE_INFO = 3;
  VK_STRUCTURE_TYPE_SUBMIT_INFO = 4;
  VK_STRUCTURE_TYPE_MEMORY_ALLOCATE_INFO = 5;
  VK_STRUCTURE_TYPE_BUFFER_CREATE_INFO = 12;
  VK_STRUCTURE_TYPE_SHADER_MODULE_CREATE_INFO = 16;
  VK_STRUCTURE_TYPE_PIPELINE_SHADER_STAGE_CREATE_INFO = 18;
  VK_STRUCTURE_TYPE_COMPUTE_PIPELINE_CREATE_INFO = 29;
  VK_STRUCTURE_TYPE_PIPELINE_LAYOUT_CREATE_INFO = 30;
  VK_STRUCTURE_TYPE_DESCRIPTOR_SET_LAYOUT_CREATE_INFO = 32;
  VK_STRUCTURE_TYPE_DESCRIPTOR_POOL_CREATE_INFO = 33;
  VK_STRUCTURE_TYPE_DESCRIPTOR_SET_ALLOCATE_INFO = 34;
  VK_STRUCTURE_TYPE_WRITE_DESCRIPTOR_SET = 35;
  VK_STRUCTURE_TYPE_COMMAND_POOL_CREATE_INFO = 39;
  VK_STRUCTURE_TYPE_COMMAND_BUFFER_ALLOCATE_INFO = 40;
  VK_STRUCTURE_TYPE_COMMAND_BUFFER_BEGIN_INFO = 42;
  VK_STRUCTURE_TYPE_MEMORY_BARRIER = 46;
  VK_QUEUE_COMPUTE_BIT = $00000002;
  VK_BUFFER_USAGE_STORAGE_BUFFER_BIT = $00000020;
  VK_SHARING_MODE_EXCLUSIVE = 0;
  VK_MEMORY_PROPERTY_HOST_VISIBLE_BIT = $00000002;
  VK_MEMORY_PROPERTY_HOST_COHERENT_BIT = $00000004;
  VK_MEMORY_HEAP_DEVICE_LOCAL_BIT = $00000001;
  VK_DESCRIPTOR_TYPE_STORAGE_BUFFER = 7;
  VK_SHADER_STAGE_COMPUTE_BIT = $00000020;
  VK_PIPELINE_BIND_POINT_COMPUTE = 1;
  VK_COMMAND_POOL_CREATE_RESET_COMMAND_BUFFER_BIT = $00000002;
  VK_COMMAND_BUFFER_LEVEL_PRIMARY = 0;
  VK_COMMAND_BUFFER_USAGE_ONE_TIME_SUBMIT_BIT = $00000001;
  VK_ACCESS_SHADER_WRITE_BIT = $00000040;
  VK_ACCESS_HOST_READ_BIT = $00002000;
  VK_PIPELINE_STAGE_COMPUTE_SHADER_BIT = $00000800;
  VK_PIPELINE_STAGE_HOST_BIT = $00004000;

procedure CheckVulkan(AResult: TVkResult; const AOperation: String);
begin
  if AResult <> VK_SUCCESS then
    raise ETopazRuntimeError.Create(recKernel,
      [TopazMessage(tmVulkanFailedWithError, [AOperation, AResult])]);
end;

procedure LoadVulkanFunctions;
begin
  if VulkanLibrary = NilHandle then begin
    VulkanLibrary := LoadLibrary('libvulkan.so.1');
    if VulkanLibrary = NilHandle then
      raise ETopazRuntimeError.Create(recKernel,
        [TopazMessage(tmVulkanLoaderLibvulkanSo1IsUnavailable)]);
  end;

  Pointer(vkCreateInstance) := GetProcedureAddress(VulkanLibrary, 'vkCreateInstance');
  Pointer(vkDestroyInstance) := GetProcedureAddress(VulkanLibrary, 'vkDestroyInstance');
  Pointer(vkEnumeratePhysicalDevices) := GetProcedureAddress(VulkanLibrary, 'vkEnumeratePhysicalDevices');
  Pointer(vkGetPhysicalDeviceQueueFamilyProperties) := GetProcedureAddress(VulkanLibrary,
    'vkGetPhysicalDeviceQueueFamilyProperties');
  Pointer(vkGetPhysicalDeviceFeatures) := GetProcedureAddress(VulkanLibrary, 'vkGetPhysicalDeviceFeatures');
  Pointer(vkGetPhysicalDeviceMemoryProperties) := GetProcedureAddress(VulkanLibrary,
    'vkGetPhysicalDeviceMemoryProperties');
  Pointer(vkCreateDevice) := GetProcedureAddress(VulkanLibrary, 'vkCreateDevice');
  Pointer(vkDestroyDevice) := GetProcedureAddress(VulkanLibrary, 'vkDestroyDevice');
  Pointer(vkGetDeviceQueue) := GetProcedureAddress(VulkanLibrary, 'vkGetDeviceQueue');
  Pointer(vkCreateBuffer) := GetProcedureAddress(VulkanLibrary, 'vkCreateBuffer');
  Pointer(vkDestroyBuffer) := GetProcedureAddress(VulkanLibrary, 'vkDestroyBuffer');
  Pointer(vkGetBufferMemoryRequirements) := GetProcedureAddress(VulkanLibrary,
    'vkGetBufferMemoryRequirements');
  Pointer(vkAllocateMemory) := GetProcedureAddress(VulkanLibrary, 'vkAllocateMemory');
  Pointer(vkFreeMemory) := GetProcedureAddress(VulkanLibrary, 'vkFreeMemory');
  Pointer(vkBindBufferMemory) := GetProcedureAddress(VulkanLibrary, 'vkBindBufferMemory');
  Pointer(vkMapMemory) := GetProcedureAddress(VulkanLibrary, 'vkMapMemory');
  Pointer(vkUnmapMemory) := GetProcedureAddress(VulkanLibrary, 'vkUnmapMemory');
  Pointer(vkCreateDescriptorSetLayout) := GetProcedureAddress(VulkanLibrary, 'vkCreateDescriptorSetLayout');
  Pointer(vkDestroyDescriptorSetLayout) := GetProcedureAddress(VulkanLibrary, 'vkDestroyDescriptorSetLayout');
  Pointer(vkCreatePipelineLayout) := GetProcedureAddress(VulkanLibrary, 'vkCreatePipelineLayout');
  Pointer(vkDestroyPipelineLayout) := GetProcedureAddress(VulkanLibrary, 'vkDestroyPipelineLayout');
  Pointer(vkCreateShaderModule) := GetProcedureAddress(VulkanLibrary, 'vkCreateShaderModule');
  Pointer(vkDestroyShaderModule) := GetProcedureAddress(VulkanLibrary, 'vkDestroyShaderModule');
  Pointer(vkCreateComputePipelines) := GetProcedureAddress(VulkanLibrary, 'vkCreateComputePipelines');
  Pointer(vkDestroyPipeline) := GetProcedureAddress(VulkanLibrary, 'vkDestroyPipeline');
  Pointer(vkCreateDescriptorPool) := GetProcedureAddress(VulkanLibrary, 'vkCreateDescriptorPool');
  Pointer(vkDestroyDescriptorPool) := GetProcedureAddress(VulkanLibrary, 'vkDestroyDescriptorPool');
  Pointer(vkAllocateDescriptorSets) := GetProcedureAddress(VulkanLibrary, 'vkAllocateDescriptorSets');
  Pointer(vkUpdateDescriptorSets) := GetProcedureAddress(VulkanLibrary, 'vkUpdateDescriptorSets');
  Pointer(vkCreateCommandPool) := GetProcedureAddress(VulkanLibrary, 'vkCreateCommandPool');
  Pointer(vkDestroyCommandPool) := GetProcedureAddress(VulkanLibrary, 'vkDestroyCommandPool');
  Pointer(vkAllocateCommandBuffers) := GetProcedureAddress(VulkanLibrary, 'vkAllocateCommandBuffers');
  Pointer(vkBeginCommandBuffer) := GetProcedureAddress(VulkanLibrary, 'vkBeginCommandBuffer');
  Pointer(vkEndCommandBuffer) := GetProcedureAddress(VulkanLibrary, 'vkEndCommandBuffer');
  Pointer(vkCmdBindPipeline) := GetProcedureAddress(VulkanLibrary, 'vkCmdBindPipeline');
  Pointer(vkCmdBindDescriptorSets) := GetProcedureAddress(VulkanLibrary, 'vkCmdBindDescriptorSets');
  Pointer(vkCmdDispatch) := GetProcedureAddress(VulkanLibrary, 'vkCmdDispatch');
  Pointer(vkCmdPipelineBarrier) := GetProcedureAddress(VulkanLibrary, 'vkCmdPipelineBarrier');
  Pointer(vkQueueSubmit) := GetProcedureAddress(VulkanLibrary, 'vkQueueSubmit');
  Pointer(vkQueueWaitIdle) := GetProcedureAddress(VulkanLibrary, 'vkQueueWaitIdle');
end;

procedure EnsureVulkanDevice;
var
  AppInfo: TVkApplicationInfo;
  InstanceInfo: TVkInstanceCreateInfo;
  QueueInfo: TVkDeviceQueueCreateInfo;
  DeviceInfo: TVkDeviceCreateInfo;
  SupportedFeatures, EnabledFeatures: TVkPhysicalDeviceFeatures;
  Devices: array of TVkPhysicalDevice;
  QueueFamilies: array of TVkQueueFamilyProperties;
  DeviceCount, QueueCount, I, J: LongWord;
  QueuePriority: Single;
  AppName, EngineName: AnsiString;
  FoundQueue: Boolean;
begin
  if Assigned(VulkanDevice) then
    exit;
  LoadVulkanFunctions;
  if not Assigned(vkCreateInstance) or not Assigned(vkDestroyInstance) or
     not Assigned(vkEnumeratePhysicalDevices) or
     not Assigned(vkGetPhysicalDeviceQueueFamilyProperties) or
     not Assigned(vkGetPhysicalDeviceFeatures) or
     not Assigned(vkGetPhysicalDeviceMemoryProperties) or
     not Assigned(vkCreateDevice) or not Assigned(vkDestroyDevice) or
     not Assigned(vkGetDeviceQueue) then
    raise ETopazRuntimeError.Create(recKernel,
      [TopazMessage(tmVulkanLoaderIsMissingRequiredEntryPoints)]);

  AppName := 'Topaz';
  EngineName := 'Topaz GPU';
  FillChar(AppInfo, SizeOf(AppInfo), 0);
  AppInfo.SType := VK_STRUCTURE_TYPE_APPLICATION_INFO;
  AppInfo.PApplicationName := PAnsiChar(AppName);
  AppInfo.ApplicationVersion := 1;
  AppInfo.PEngineName := PAnsiChar(EngineName);
  AppInfo.EngineVersion := 1;
  AppInfo.ApiVersion := $00400000;
  FillChar(InstanceInfo, SizeOf(InstanceInfo), 0);
  InstanceInfo.SType := VK_STRUCTURE_TYPE_INSTANCE_CREATE_INFO;
  InstanceInfo.PApplicationInfo := @AppInfo;
  CheckVulkan(vkCreateInstance(@InstanceInfo, nil, @VulkanInstance),
    TopazMessage(tmInstanceCreation));

  DeviceCount := 0;
  CheckVulkan(vkEnumeratePhysicalDevices(VulkanInstance, @DeviceCount, nil),
    TopazMessage(tmPhysicalDeviceEnumeration));
  if DeviceCount = 0 then
    raise ETopazRuntimeError.Create(recKernel,
      [TopazMessage(tmNoVulkanComputeDeviceIsAvailable)]);
  SetLength(Devices, DeviceCount);
  CheckVulkan(vkEnumeratePhysicalDevices(VulkanInstance, @DeviceCount,
    @Devices[0]), TopazMessage(tmPhysicalDeviceEnumeration));

  FoundQueue := False;
  for I := 0 to DeviceCount - 1 do begin
    QueueCount := 0;
    vkGetPhysicalDeviceQueueFamilyProperties(Devices[I], @QueueCount, nil);
    if QueueCount = 0 then
      continue;
    SetLength(QueueFamilies, QueueCount);
    vkGetPhysicalDeviceQueueFamilyProperties(Devices[I], @QueueCount,
      @QueueFamilies[0]);
    for J := 0 to QueueCount - 1 do
      if (QueueFamilies[J].QueueCount > 0) and
         ((QueueFamilies[J].QueueFlags and VK_QUEUE_COMPUTE_BIT) <> 0) then begin
        VulkanPhysicalDevice := Devices[I];
        VulkanQueueFamily := J;
        FoundQueue := True;
        break;
      end;
    if FoundQueue then
      break;
  end;
  if not FoundQueue then
    raise ETopazRuntimeError.Create(recKernel,
      [TopazMessage(tmNoVulkanComputeQueueIsAvailable)]);

  QueuePriority := 1.0;
  FillChar(QueueInfo, SizeOf(QueueInfo), 0);
  QueueInfo.SType := VK_STRUCTURE_TYPE_DEVICE_QUEUE_CREATE_INFO;
  QueueInfo.QueueFamilyIndex := VulkanQueueFamily;
  QueueInfo.QueueCount := 1;
  QueueInfo.PQueuePriorities := @QueuePriority;
  FillChar(SupportedFeatures, SizeOf(SupportedFeatures), 0);
  FillChar(EnabledFeatures, SizeOf(EnabledFeatures), 0);
  vkGetPhysicalDeviceFeatures(VulkanPhysicalDevice, @SupportedFeatures[0]);
  VulkanShaderInt64 := SupportedFeatures[40] <> 0;
  if VulkanShaderInt64 then
    EnabledFeatures[40] := 1;
  if SupportedFeatures[39] <> 0 then
    EnabledFeatures[39] := 1;
  FillChar(DeviceInfo, SizeOf(DeviceInfo), 0);
  DeviceInfo.SType := VK_STRUCTURE_TYPE_DEVICE_CREATE_INFO;
  DeviceInfo.QueueCreateInfoCount := 1;
  DeviceInfo.PQueueCreateInfos := @QueueInfo;
  DeviceInfo.PEnabledFeatures := @EnabledFeatures[0];
  CheckVulkan(vkCreateDevice(VulkanPhysicalDevice, @DeviceInfo, nil,
    @VulkanDevice), TopazMessage(tmLogicalDeviceCreation));
  vkGetDeviceQueue(VulkanDevice, VulkanQueueFamily, 0, @VulkanQueue);
  if not Assigned(VulkanQueue) then
    raise ETopazRuntimeError.Create(recKernel,
      [TopazMessage(tmVulkanComputeQueueCreationFailed)]);
  vkGetPhysicalDeviceMemoryProperties(VulkanPhysicalDevice,
    @VulkanMemoryProperties);
end;

function FindHostMemoryType(AMemoryTypeBits: LongWord): LongWord;
var
  Count, I, Flags: LongWord;
begin
  Count := VulkanMemoryProperties.MemoryTypeCount;
  if Count > Length(VulkanMemoryProperties.MemoryTypes) then
    Count := Length(VulkanMemoryProperties.MemoryTypes);
  if Count = 0 then
    raise ETopazRuntimeError.Create(recKernel,
      [TopazMessage(tmVulkanDeviceReportsNoMemoryTypes)]);
  for I := 0 to Count - 1 do begin
    if (AMemoryTypeBits and (LongWord(1) shl I)) = 0 then
      continue;
    Flags := VulkanMemoryProperties.MemoryTypes[I].PropertyFlags;
    if (Flags and (VK_MEMORY_PROPERTY_HOST_VISIBLE_BIT or
      VK_MEMORY_PROPERTY_HOST_COHERENT_BIT)) =
      (VK_MEMORY_PROPERTY_HOST_VISIBLE_BIT or
      VK_MEMORY_PROPERTY_HOST_COHERENT_BIT) then
      exit(I);
  end;
  raise ETopazRuntimeError.Create(recKernel,
    [TopazMessage(tmVulkanDeviceHasNoHostVisibleCoherent)]);
end;

procedure CreateHostBuffer(ASize: SizeUInt; out ABuffer: TVulkanBuffer);
var
  BufferInfo: TVkBufferCreateInfo;
  Requirements: TVkMemoryRequirements;
  AllocateInfo: TVkMemoryAllocateInfo;
begin
  FillChar(ABuffer, SizeOf(ABuffer), 0);
  ABuffer.Size := ASize;
  FillChar(BufferInfo, SizeOf(BufferInfo), 0);
  BufferInfo.SType := VK_STRUCTURE_TYPE_BUFFER_CREATE_INFO;
  BufferInfo.Size := ASize;
  BufferInfo.Usage := VK_BUFFER_USAGE_STORAGE_BUFFER_BIT;
  BufferInfo.SharingMode := VK_SHARING_MODE_EXCLUSIVE;
  CheckVulkan(vkCreateBuffer(VulkanDevice, @BufferInfo, nil,
    @ABuffer.Buffer), TopazMessage(tmBufferCreation));
  vkGetBufferMemoryRequirements(VulkanDevice, ABuffer.Buffer, @Requirements);
  FillChar(AllocateInfo, SizeOf(AllocateInfo), 0);
  AllocateInfo.SType := VK_STRUCTURE_TYPE_MEMORY_ALLOCATE_INFO;
  AllocateInfo.AllocationSize := Requirements.Size;
  AllocateInfo.MemoryTypeIndex := FindHostMemoryType(Requirements.MemoryTypeBits);
  CheckVulkan(vkAllocateMemory(VulkanDevice, @AllocateInfo, nil,
    @ABuffer.Memory), TopazMessage(tmBufferMemoryAllocation));
  CheckVulkan(vkBindBufferMemory(VulkanDevice, ABuffer.Buffer,
    ABuffer.Memory, 0), TopazMessage(tmBufferMemoryBinding));
  CheckVulkan(vkMapMemory(VulkanDevice, ABuffer.Memory, 0, ASize, 0,
    @ABuffer.Mapped), TopazMessage(tmBufferMemoryMapping));
end;

procedure DestroyHostBuffer(var ABuffer: TVulkanBuffer);
begin
  if Assigned(ABuffer.Mapped) then
    vkUnmapMemory(VulkanDevice, ABuffer.Memory);
  if ABuffer.Buffer <> 0 then
    vkDestroyBuffer(VulkanDevice, ABuffer.Buffer, nil);
  if ABuffer.Memory <> 0 then
    vkFreeMemory(VulkanDevice, ABuffer.Memory, nil);
  FillChar(ABuffer, SizeOf(ABuffer), 0);
end;

procedure CompileVulkanShader(const ASource: String; out ACode: Pointer;
  out ACodeSize: SizeUInt);
var
  BasePath, SourcePath, SpirvPath, CompilerPath: String;
  SourceStream, SpirvStream: TFileStream;
  Process_: TProcess;
  SourceBytes: UTF8String;
  ReadSucceeded: Boolean;
begin
  ACode := nil;
  ACodeSize := 0;
  ReadSucceeded := False;
  BasePath := GetTempFileName(GetTempDir(False), 'topaz');
  SourcePath := BasePath + '.comp';
  SpirvPath := BasePath + '.spv';
  SourceStream := nil;
  SpirvStream := nil;
  Process_ := nil;
  try
    DeleteFile(BasePath);
    SourceStream := TFileStream.Create(SourcePath, fmCreate);
    SourceBytes := UTF8Encode(ASource);
    if Length(SourceBytes) > 0 then
      SourceStream.WriteBuffer(SourceBytes[1], Length(SourceBytes));
    FreeAndNil(SourceStream);

    CompilerPath := GetEnvironmentVariable('GLSLANG_VALIDATOR');
    if CompilerPath = '' then
      CompilerPath := 'glslangValidator';
    Process_ := TProcess.Create(nil);
    Process_.Executable := CompilerPath;
    Process_.Options := [poWaitOnExit];
    Process_.Parameters.Add('-V');
    Process_.Parameters.Add('--target-env');
    Process_.Parameters.Add('vulkan1.0');
    Process_.Parameters.Add('-S');
    Process_.Parameters.Add('comp');
    Process_.Parameters.Add('-o');
    Process_.Parameters.Add(SpirvPath);
    Process_.Parameters.Add(SourcePath);
    Process_.Execute;
    if Process_.ExitStatus <> 0 then
      raise ETopazRuntimeError.Create(recKernel,
        [TopazMessage(tmGlslangValidatorFailedToCompileTheVulkanKernel)]);

    SpirvStream := TFileStream.Create(SpirvPath, fmOpenRead or fmShareDenyWrite);
    if (SpirvStream.Size = 0) or ((SpirvStream.Size mod SizeOf(LongWord)) <> 0) then
      raise ETopazRuntimeError.Create(recKernel,
        [TopazMessage(tmGlslangValidatorProducedInvalidSPIRVData)]);
    ACodeSize := SpirvStream.Size;
    GetMem(ACode, ACodeSize);
    SpirvStream.ReadBuffer(ACode^, ACodeSize);
    ReadSucceeded := True;
  finally
    Process_.Free;
    SpirvStream.Free;
    SourceStream.Free;
    if not ReadSucceeded and Assigned(ACode) then begin
      FreeMem(ACode);
      ACode := nil;
      ACodeSize := 0;
    end;
    DeleteFile(SourcePath);
    DeleteFile(SpirvPath);
  end;
end;

procedure VulkanCompileBackend(AKernel: TTopazGPUKernel);
var
  ShaderCode: Pointer;
  ShaderCodeSize: SizeUInt;
  ShaderInfo: TVkShaderModuleCreateInfo;
  ShaderModule: TVkHandle;
  Bindings: array[0..1] of TVkDescriptorSetLayoutBinding;
  SetLayoutInfo: TVkDescriptorSetLayoutCreateInfo;
  LayoutInfo: TVkPipelineLayoutCreateInfo;
  StageInfo: TVkPipelineShaderStageCreateInfo;
  PipelineInfo: TVkComputePipelineCreateInfo;
  Data: PVulkanKernelData;
  EntryPoint: AnsiString;
begin
  if not Assigned(AKernel) then
    raise ETopazRuntimeError.Create(recKernel, [TopazMessage(tmMissingVulkanKernel)]);
  if AKernel.SourceCode = '' then
    raise ETopazRuntimeError.Create(recKernel, [TopazMessage(tmVulkanKernelSourceIsEmpty)]);
  if Assigned(AKernel.CompiledData) then begin
    if PVulkanKernelData(AKernel.CompiledData)^.SourceCode <>
       AKernel.SourceCode then
      raise ETopazRuntimeError.Create(recKernel,
        [TopazMessage(tmCompiledVulkanKernelSourceHasChanged)]);
    exit;
  end;

  EnsureVulkanDevice;
  if (Pos('#extension GL_ARB_gpu_shader_int64 : require', AKernel.SourceCode) > 0) and
     not VulkanShaderInt64 then
    raise ETopazRuntimeError.Create(recKernel,
      [TopazMessage(tmVulkanDeviceDoesNotSupport64Bit)]);
  if not Assigned(vkCreateShaderModule) or
     not Assigned(vkDestroyShaderModule) or
     not Assigned(vkCreateDescriptorSetLayout) or
     not Assigned(vkDestroyDescriptorSetLayout) or
     not Assigned(vkCreatePipelineLayout) or
     not Assigned(vkDestroyPipelineLayout) or
     not Assigned(vkCreateComputePipelines) or
     not Assigned(vkDestroyPipeline) then
    raise ETopazRuntimeError.Create(recKernel,
      [TopazMessage(tmVulkanLoaderIsMissingComputePipelineEntry)]);

  CompileVulkanShader(AKernel.SourceCode, ShaderCode, ShaderCodeSize);
  ShaderModule := 0;
  New(Data);
  FillChar(Data^, SizeOf(Data^), 0);
  try
    FillChar(ShaderInfo, SizeOf(ShaderInfo), 0);
    ShaderInfo.SType := VK_STRUCTURE_TYPE_SHADER_MODULE_CREATE_INFO;
    ShaderInfo.CodeSize := ShaderCodeSize;
    ShaderInfo.PCode := PLongWord(ShaderCode);
    CheckVulkan(vkCreateShaderModule(VulkanDevice, @ShaderInfo, nil,
      @ShaderModule), TopazMessage(tmShaderModuleCreation));

    FillChar(Bindings, SizeOf(Bindings), 0);
    Bindings[0].Binding := 0;
    Bindings[0].DescriptorType := VK_DESCRIPTOR_TYPE_STORAGE_BUFFER;
    Bindings[0].DescriptorCount := 1;
    Bindings[0].StageFlags := VK_SHADER_STAGE_COMPUTE_BIT;
    Bindings[1] := Bindings[0];
    Bindings[1].Binding := 1;
    FillChar(SetLayoutInfo, SizeOf(SetLayoutInfo), 0);
    SetLayoutInfo.SType := VK_STRUCTURE_TYPE_DESCRIPTOR_SET_LAYOUT_CREATE_INFO;
    SetLayoutInfo.BindingCount := Length(Bindings);
    SetLayoutInfo.PBindings := @Bindings[0];
    CheckVulkan(vkCreateDescriptorSetLayout(VulkanDevice, @SetLayoutInfo, nil,
      @Data^.DescriptorSetLayout), TopazMessage(tmDescriptorSetLayoutCreation));

    FillChar(LayoutInfo, SizeOf(LayoutInfo), 0);
    LayoutInfo.SType := VK_STRUCTURE_TYPE_PIPELINE_LAYOUT_CREATE_INFO;
    LayoutInfo.SetLayoutCount := 1;
    LayoutInfo.PSetLayouts := @Data^.DescriptorSetLayout;
    CheckVulkan(vkCreatePipelineLayout(VulkanDevice, @LayoutInfo, nil,
      @Data^.PipelineLayout), TopazMessage(tmPipelineLayoutCreation));

    EntryPoint := 'main';
    FillChar(StageInfo, SizeOf(StageInfo), 0);
    StageInfo.SType := VK_STRUCTURE_TYPE_PIPELINE_SHADER_STAGE_CREATE_INFO;
    StageInfo.Stage := VK_SHADER_STAGE_COMPUTE_BIT;
    StageInfo.Module := ShaderModule;
    StageInfo.PName := PAnsiChar(EntryPoint);
    FillChar(PipelineInfo, SizeOf(PipelineInfo), 0);
    PipelineInfo.SType := VK_STRUCTURE_TYPE_COMPUTE_PIPELINE_CREATE_INFO;
    PipelineInfo.Stage := StageInfo;
    PipelineInfo.Layout := Data^.PipelineLayout;
    PipelineInfo.BasePipelineIndex := -1;
    CheckVulkan(vkCreateComputePipelines(VulkanDevice, 0, 1, @PipelineInfo,
      nil, @Data^.Pipeline), TopazMessage(tmComputePipelineCreation));
    Data^.SourceCode := AKernel.SourceCode;
    AKernel.CompiledData := Data;
    Data := nil;
  finally
    if ShaderModule <> 0 then
      vkDestroyShaderModule(VulkanDevice, ShaderModule, nil);
    if Assigned(Data) then begin
      if Data^.Pipeline <> 0 then
        vkDestroyPipeline(VulkanDevice, Data^.Pipeline, nil);
      if Data^.PipelineLayout <> 0 then
        vkDestroyPipelineLayout(VulkanDevice, Data^.PipelineLayout, nil);
      if Data^.DescriptorSetLayout <> 0 then
        vkDestroyDescriptorSetLayout(VulkanDevice, Data^.DescriptorSetLayout,
          nil);
      Dispose(Data);
    end;
    FreeMem(ShaderCode);
  end;
end;

procedure VulkanRunKernel(AKernel: TTopazGPUKernel; AInputBuffer,
  AOutputBuffer: Pointer; AInputSize, AOutputSize: SizeUInt);
var
  Input, Output: TVulkanBuffer;
  PoolSize: TVkDescriptorPoolSize;
  PoolInfo: TVkDescriptorPoolCreateInfo;
  SetAllocateInfo: TVkDescriptorSetAllocateInfo;
  DescriptorPool, DescriptorSet, CommandPool: TVkHandle;
  BufferInfos: array[0..1] of TVkDescriptorBufferInfo;
  Writes: array[0..1] of TVkWriteDescriptorSet;
  CommandPoolInfo: TVkCommandPoolCreateInfo;
  CommandAllocateInfo: TVkCommandBufferAllocateInfo;
  CommandBeginInfo: TVkCommandBufferBeginInfo;
  CommandBuffer: TVkCommandBuffer;
  Barrier: TVkMemoryBarrier;
  SubmitInfo: TVkSubmitInfo;
  BaseInputSize, BaseOutputSize: SizeUInt;
  GroupCountX: UInt32;
begin
  if not Assigned(AKernel) then
    raise ETopazRuntimeError.Create(recKernel, [TopazMessage(tmMissingVulkanKernel)]);
  if ((AInputSize > 0) and not Assigned(AInputBuffer)) or
     ((AOutputSize > 0) and not Assigned(AOutputBuffer)) then
    raise ETopazRuntimeError.Create(recKernel, [TopazMessage(tmInvalidVulkanKernelBuffer)]);
  GroupCountX := KernelDispatchGroupCountX(AKernel);
  if GroupCountX = 0 then
    exit;
  if not Assigned(vkCreateBuffer) or not Assigned(vkDestroyBuffer) or
     not Assigned(vkGetBufferMemoryRequirements) or
     not Assigned(vkAllocateMemory) or not Assigned(vkFreeMemory) or
     not Assigned(vkBindBufferMemory) or not Assigned(vkMapMemory) or
     not Assigned(vkUnmapMemory) or not Assigned(vkCreateDescriptorPool) or
     not Assigned(vkDestroyDescriptorPool) or
     not Assigned(vkAllocateDescriptorSets) or
     not Assigned(vkUpdateDescriptorSets) or
     not Assigned(vkCreateCommandPool) or
     not Assigned(vkDestroyCommandPool) or
     not Assigned(vkAllocateCommandBuffers) or
     not Assigned(vkBeginCommandBuffer) or not Assigned(vkEndCommandBuffer) or
     not Assigned(vkCmdBindPipeline) or
     not Assigned(vkCmdBindDescriptorSets) or
     not Assigned(vkCmdDispatch) or not Assigned(vkCmdPipelineBarrier) or
     not Assigned(vkQueueSubmit) or not Assigned(vkQueueWaitIdle) then
    raise ETopazRuntimeError.Create(recKernel,
      [TopazMessage(tmVulkanLoaderIsMissingComputeDispatchEntry)]);

  BaseInputSize := AInputSize;
  BaseOutputSize := AOutputSize;
  if BaseInputSize < SizeOf(LongWord) then
    BaseInputSize := SizeOf(LongWord);
  if BaseOutputSize < SizeOf(LongWord) then
    BaseOutputSize := SizeOf(LongWord);
  FillChar(Input, SizeOf(Input), 0);
  FillChar(Output, SizeOf(Output), 0);
  DescriptorPool := 0;
  CommandPool := 0;
  CommandBuffer := nil;
  try
    CreateHostBuffer(BaseInputSize, Input);
    CreateHostBuffer(BaseOutputSize, Output);
    if AInputSize > 0 then
      Move(AInputBuffer^, Input.Mapped^, AInputSize)
    else
      FillChar(Input.Mapped^, BaseInputSize, 0);
    FillChar(Output.Mapped^, BaseOutputSize, 0);

    PoolSize.DescriptorType := VK_DESCRIPTOR_TYPE_STORAGE_BUFFER;
    PoolSize.DescriptorCount := 2;
    FillChar(PoolInfo, SizeOf(PoolInfo), 0);
    PoolInfo.SType := VK_STRUCTURE_TYPE_DESCRIPTOR_POOL_CREATE_INFO;
    PoolInfo.MaxSets := 1;
    PoolInfo.PoolSizeCount := 1;
    PoolInfo.PPoolSizes := @PoolSize;
    CheckVulkan(vkCreateDescriptorPool(VulkanDevice, @PoolInfo, nil,
      @DescriptorPool), TopazMessage(tmDescriptorPoolCreation));

    FillChar(SetAllocateInfo, SizeOf(SetAllocateInfo), 0);
    SetAllocateInfo.SType := VK_STRUCTURE_TYPE_DESCRIPTOR_SET_ALLOCATE_INFO;
    SetAllocateInfo.DescriptorPool := DescriptorPool;
    SetAllocateInfo.DescriptorSetCount := 1;
    SetAllocateInfo.PSetLayouts :=
      @PVulkanKernelData(AKernel.CompiledData)^.DescriptorSetLayout;
    CheckVulkan(vkAllocateDescriptorSets(VulkanDevice, @SetAllocateInfo,
      @DescriptorSet), TopazMessage(tmDescriptorSetAllocation));

    BufferInfos[0].Buffer := Input.Buffer;
    BufferInfos[0].Offset := 0;
    BufferInfos[0].Range := BaseInputSize;
    BufferInfos[1].Buffer := Output.Buffer;
    BufferInfos[1].Offset := 0;
    BufferInfos[1].Range := BaseOutputSize;
    FillChar(Writes, SizeOf(Writes), 0);
    Writes[0].SType := VK_STRUCTURE_TYPE_WRITE_DESCRIPTOR_SET;
    Writes[0].DstSet := DescriptorSet;
    Writes[0].DstBinding := 0;
    Writes[0].DescriptorCount := 1;
    Writes[0].DescriptorType := VK_DESCRIPTOR_TYPE_STORAGE_BUFFER;
    Writes[0].PBufferInfo := @BufferInfos[0];
    Writes[1] := Writes[0];
    Writes[1].DstBinding := 1;
    Writes[1].PBufferInfo := @BufferInfos[1];
    vkUpdateDescriptorSets(VulkanDevice, Length(Writes), @Writes[0], 0, nil);

    FillChar(CommandPoolInfo, SizeOf(CommandPoolInfo), 0);
    CommandPoolInfo.SType := VK_STRUCTURE_TYPE_COMMAND_POOL_CREATE_INFO;
    CommandPoolInfo.Flags := VK_COMMAND_POOL_CREATE_RESET_COMMAND_BUFFER_BIT;
    CommandPoolInfo.QueueFamilyIndex := VulkanQueueFamily;
    CheckVulkan(vkCreateCommandPool(VulkanDevice, @CommandPoolInfo, nil,
      @CommandPool), TopazMessage(tmCommandPoolCreation));
    FillChar(CommandAllocateInfo, SizeOf(CommandAllocateInfo), 0);
    CommandAllocateInfo.SType :=
      VK_STRUCTURE_TYPE_COMMAND_BUFFER_ALLOCATE_INFO;
    CommandAllocateInfo.CommandPool := CommandPool;
    CommandAllocateInfo.Level := VK_COMMAND_BUFFER_LEVEL_PRIMARY;
    CommandAllocateInfo.CommandBufferCount := 1;
    CheckVulkan(vkAllocateCommandBuffers(VulkanDevice, @CommandAllocateInfo,
      @CommandBuffer), TopazMessage(tmCommandBufferAllocation));

    FillChar(CommandBeginInfo, SizeOf(CommandBeginInfo), 0);
    CommandBeginInfo.SType := VK_STRUCTURE_TYPE_COMMAND_BUFFER_BEGIN_INFO;
    CommandBeginInfo.Flags := VK_COMMAND_BUFFER_USAGE_ONE_TIME_SUBMIT_BIT;
    CheckVulkan(vkBeginCommandBuffer(CommandBuffer, @CommandBeginInfo),
      TopazMessage(tmCommandBufferBegin));
    vkCmdBindPipeline(CommandBuffer, VK_PIPELINE_BIND_POINT_COMPUTE,
      PVulkanKernelData(AKernel.CompiledData)^.Pipeline);
    vkCmdBindDescriptorSets(CommandBuffer, VK_PIPELINE_BIND_POINT_COMPUTE,
      PVulkanKernelData(AKernel.CompiledData)^.PipelineLayout, 0, 1,
      @DescriptorSet, 0, nil);
    vkCmdDispatch(CommandBuffer, GroupCountX, 1, 1);
    FillChar(Barrier, SizeOf(Barrier), 0);
    Barrier.SType := VK_STRUCTURE_TYPE_MEMORY_BARRIER;
    Barrier.SrcAccessMask := VK_ACCESS_SHADER_WRITE_BIT;
    Barrier.DstAccessMask := VK_ACCESS_HOST_READ_BIT;
    vkCmdPipelineBarrier(CommandBuffer, VK_PIPELINE_STAGE_COMPUTE_SHADER_BIT,
      VK_PIPELINE_STAGE_HOST_BIT, 0, 1, @Barrier, 0, nil, 0, nil);
    CheckVulkan(vkEndCommandBuffer(CommandBuffer), TopazMessage(tmCommandBufferEnd));

    FillChar(SubmitInfo, SizeOf(SubmitInfo), 0);
    SubmitInfo.SType := VK_STRUCTURE_TYPE_SUBMIT_INFO;
    SubmitInfo.CommandBufferCount := 1;
    SubmitInfo.PCommandBuffers := @CommandBuffer;
    CheckVulkan(vkQueueSubmit(VulkanQueue, 1, @SubmitInfo, 0),
      TopazMessage(tmComputeQueueSubmission));
    CheckVulkan(vkQueueWaitIdle(VulkanQueue), TopazMessage(tmComputeQueueWait));
    if AOutputSize > 0 then
      Move(Output.Mapped^, AOutputBuffer^, AOutputSize);
  finally
    if CommandPool <> 0 then
      vkDestroyCommandPool(VulkanDevice, CommandPool, nil);
    if DescriptorPool <> 0 then
      vkDestroyDescriptorPool(VulkanDevice, DescriptorPool, nil);
    DestroyHostBuffer(Output);
    DestroyHostBuffer(Input);
  end;
end;

procedure VulkanFreeCompiledData(AData: Pointer);
var
  Data: PVulkanKernelData;
begin
  if not Assigned(AData) then
    exit;
  Data := PVulkanKernelData(AData);
  if Assigned(VulkanDevice) then begin
    if Data^.Pipeline <> 0 then
      vkDestroyPipeline(VulkanDevice, Data^.Pipeline, nil);
    if Data^.PipelineLayout <> 0 then
      vkDestroyPipelineLayout(VulkanDevice, Data^.PipelineLayout, nil);
    if Data^.DescriptorSetLayout <> 0 then
      vkDestroyDescriptorSetLayout(VulkanDevice, Data^.DescriptorSetLayout,
        nil);
  end;
  Dispose(Data);
end;

function VulkanGPUMemoryLimit: SizeUInt;
var
  HeapCount, I: LongWord;
  HeapSize, MaximumSize, MaximumDeviceLocalSize: QWord;
  HasDeviceLocalHeap: Boolean;
begin
  EnsureVulkanDevice;
  HeapCount := VulkanMemoryProperties.MemoryHeapCount;
  if HeapCount > Length(VulkanMemoryProperties.MemoryHeaps) then
    HeapCount := Length(VulkanMemoryProperties.MemoryHeaps);
  if HeapCount = 0 then
    raise ETopazRuntimeError.Create(recKernel,
      [TopazMessage(tmVulkanDeviceReportsNoMemoryHeaps)]);
  MaximumSize := 0;
  MaximumDeviceLocalSize := 0;
  HasDeviceLocalHeap := False;
  for I := 0 to HeapCount - 1 do begin
    HeapSize := VulkanMemoryProperties.MemoryHeaps[I].Size;
    if HeapSize > MaximumSize then
      MaximumSize := HeapSize;
    if (VulkanMemoryProperties.MemoryHeaps[I].Flags and
      VK_MEMORY_HEAP_DEVICE_LOCAL_BIT) <> 0 then begin
      HasDeviceLocalHeap := True;
      if HeapSize > MaximumDeviceLocalSize then
        MaximumDeviceLocalSize := HeapSize;
    end;
  end;
  if HasDeviceLocalHeap then
    MaximumSize := MaximumDeviceLocalSize;
  Result := MaximumSize;
end;

function VariableKindAsString(AKind: TTopazGPUVariableKind): String;
begin
  case AKind of
    gvTinyInteger: Result := 'char';
    gvSmallInteger: Result := 'short';
    gvInteger: Result := 'int';
    gvLongInteger: Result := 'long';
    gvTinyNatural: Result := 'uchar';
    gvSmallNatural: Result := 'ushort';
    gvNatural: Result := 'uint';
    gvLongNatural: Result := 'ulong';
    gvSingle: Result := 'float';
    gvDouble: Result := 'double';
  end;
end;

procedure VulkanFinalize;
begin
  if Assigned(VulkanDevice) and Assigned(vkDestroyDevice) then
    vkDestroyDevice(VulkanDevice, nil);
  VulkanDevice := nil;
  VulkanShaderInt64 := False;
  if Assigned(VulkanInstance) and Assigned(vkDestroyInstance) then
    vkDestroyInstance(VulkanInstance, nil);
  VulkanInstance := nil;
  if VulkanLibrary <> NilHandle then
    UnloadLibrary(VulkanLibrary);
  VulkanLibrary := NilHandle;
end;

{$packrecords default}
