{ OpenCL (other platforms) }

const
  OpenCLKernelSourceTemplate =
    '__kernel void ' + TOPAZ_GPU_KERNEL_ENTRYPOINT + '() {' + LineEnding +
      '  const int3 index = (int3)(get_global_id(0), get_global_id(1), get_global_id(2));' + LineEnding +
    '%s' + LineEnding + '}';

