{ OpenCL (other platforms) }

const
  OpenCLKernelSourceTemplate =
    '__kernel void ' + TOPAZ_GPU_KERNEL_ENTRYPOINT + '() {' + LineEnding +
      '  const int3 index = (int3)(get_global_id(0), get_global_id(1), get_global_id(2));' + LineEnding +
    '%s' + LineEnding + '}';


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

end;

procedure FinalizeGPU;
begin

end;

