{ OpenCL (other platforms) }

const
  OpenCLKernelSourceTemplate =
    '__kernel void ' + TOPAZ_GPU_KERNEL_ENTRYPOINT + '() {' + LineEnding +
      '  const int3 index = (int3)(get_global_id(0), get_global_id(1), get_global_id(2));' + LineEnding +
    '%s' + LineEnding + '}';


procedure FreeKernelCompiledData(AData: Pointer);
begin

end;

procedure CompileKernelSource(AKernel: TTopazGPUKernel);
begin
  raise ETopazRuntimeError.Create(recKernel, ['OpenCL kernel compilation is not implemented.']);
end;

procedure RunKernel(AKernel: TTopazGPUKernel; AInputBuffer,
  AOutputBuffer: Pointer; AInputSize, AOutputSize: SizeUInt);
begin
  raise ETopazRuntimeError.Create(recKernel, ['OpenCL kernel dispatch is not implemented.']);
end;

procedure CompileKernel(AStmt: TTopazKernelStatement; out AKernel: TTopazGPUKernel);
begin
  AKernel := nil;
  raise ETopazRuntimeError.Create(recKernel, ['OpenCL kernel translation is not implemented.']);
end;

function GPUMemoryLimit: SizeUInt;
begin
  Result := 0;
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
