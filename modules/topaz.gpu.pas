{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz GPU Functions Implementation
}

unit Topaz.GPU;

{$mode objfpc}{$H+}

{$modeswitch advancedrecords}
{$modeswitch typehelpers}

{$ifdef Darwin}
  {$modeswitch objectivec2}
  {$modeswitch cvar}
{$endif}

{$WARN 5028 off : Local $1 "$2" is not used}

interface

uses
  {$ifdef Darwin}
  MacOSAll, CocoaAll,
  {$endif}
  {$ifdef Windows}
  Windows,
  {$endif}
  Classes, SysUtils, SyncObjs, ctypes,
  Topaz.Parser.Statements, Topaz.ErrorCodes, Topaz.SourceUtils, Topaz.ErrorMessages;

type

  TTopazGPUVariableKind = (
    gvTinyInteger, gvSmallInteger, gvInteger, gvLongInteger,
    gvTinyNatural, gvSmallNatural, gvNatural, gvLongNatural,
    gvSingle, gvDouble
  );

  { TTopazGPUVariableKindHelper }

  TTopazGPUVariableKindHelper = type helper for TTopazGPUVariableKind
  public
    function Size: SizeUInt; inline;
  end;

  { TTopazGPUVariable }

  TTopazGPUVariable = packed record
  public
    Rows, Cols: 1..4;
    Size: UInt32;
    Kind: TTopazGPUVariableKind;
  public
    function FullSize: SizeUInt; inline;
    function AsString: String; inline;
  end;

  { TTopazGPUNumThreads }

  TTopazGPUNumThreads = packed record
  public
    X, Y, Z: Byte;
  public
    constructor Create(AX: Byte; AY: Byte = 1; AZ: Byte = 1);
    function Count: UInt32;
  end;

  { TTopazGPUKernel }

  TTopazGPUKernel = class
  public
    Arguments: array of TTopazGPUVariable;
    NumThreads: TTopazGPUNumThreads;
    WorkItemCount: UInt32;
    SourceCode: String;
    CompiledData: Pointer;
  public
    constructor Create;
    destructor Destroy; override;
  end;

  { TTopazGPUKernelMatrix }

  generic TTopazGPUKernelMatrix<T> = packed record
  public
    Data: array of array of T;
  end;

  { Dispatches one threadgroup. The shader must respect the supplied buffer sizes;
    output starts zeroed. Direct3D binds input at t0 and output at u0, while
    Metal binds them at buffer indices 0 and 1. }
  procedure RunKernel(AKernel: TTopazGPUKernel; AInputBuffer, AOutputBuffer: Pointer;
    AInputSize, AOutputSize: SizeUInt);
  procedure CompileKernelSource(AKernel: TTopazGPUKernel);
  procedure CompileKernel(AStmt: TTopazKernelStatement; out AKernel: TTopazGPUKernel);

  function GPUMemoryLimit: SizeUInt;

  function KernelSourceSection(const ASource: String;
    ASection: Integer): String;

type
  TTopazGPUMathFunction = (gmfAbs, gmfSqrt, gmfExp, gmfLn, gmfLog2, gmfLog10,
    gmfSin, gmfCos, gmfTan, gmfArcSin, gmfArcCos, gmfArcTan, gmfSinh, gmfCosh,
    gmfTanh);

const
  TOPAZ_GPU_KERNEL_ENTRYPOINT = 'TopazKernelMain';
  TOPAZ_GPU_SECTION_OPENCL = #10'//@@TOPAZ-OPENCL@@'#10;
  TOPAZ_GPU_SECTION_CPU = #10'//@@TOPAZ-CPU@@'#10;

implementation

{$if defined(Windows) or defined(Darwin)}
  uses Topaz.NativesAPI, Math;
{$else}
  uses Topaz.NativesAPI, Dynlibs, Process, Math;
{$endif}

procedure InitializeGPU; forward;
procedure FinalizeGPU; forward;

function VariableKindAsString(AKind: TTopazGPUVariableKind): String; forward;
procedure FreeKernelCompiledData(AData: Pointer); forward;
procedure CompileKernelSourceBackend(AKernel: TTopazGPUKernel); forward;
function KernelDispatchGroupCountX(AKernel: TTopazGPUKernel): UInt32; forward;

type
  TTopazGPUKernelCacheEntry = record
    SourceCode: String;
    NumThreads: TTopazGPUNumThreads;
    CompiledData: Pointer;
  end;

var
  GPUKernelCache: array of TTopazGPUKernelCacheEntry;
  GPUKernelCacheLock: TCriticalSection;

{$ifdef Windows}
  {$i inc/topaz.gpu.cpu.inc}
  {$i inc/topaz.gpu.d3d12.inc}
{$else}
  {$ifdef Darwin}
    {$i inc/topaz.gpu.metal.inc}
  {$else}
    {$i inc/topaz.gpu.vulkan.inc}
    {$i inc/topaz.gpu.opencl.inc}
  {$endif}
  {$i inc/topaz.gpu.cpu.inc}
  {$i inc/topaz.gpu.unix.inc}
{$endif}

function KernelSourceSection(const ASource: String;
  ASection: Integer): String;
var
  OpenCLPos, CPUPos: SizeInt;
begin
  OpenCLPos := Pos(TOPAZ_GPU_SECTION_OPENCL, ASource);
  CPUPos := Pos(TOPAZ_GPU_SECTION_CPU, ASource);
  if OpenCLPos = 0 then begin
    if ASection = 0 then Result := ASource
    else Result := '';
    exit;
  end;
  if CPUPos = 0 then
    CPUPos := Length(ASource) + 1;
  case ASection of
    0: Result := Copy(ASource, 1, OpenCLPos - 1);
    1: Result := Copy(ASource, OpenCLPos + Length(TOPAZ_GPU_SECTION_OPENCL),
      CPUPos - OpenCLPos - Length(TOPAZ_GPU_SECTION_OPENCL));
    else
      if CPUPos > Length(ASource) then Result := ''
      else Result := Copy(ASource, CPUPos + Length(TOPAZ_GPU_SECTION_CPU),
        Length(ASource));
  end;
end;

function KernelDispatchGroupCountX(AKernel: TTopazGPUKernel): UInt32;
var
  GroupCount, ThreadCount: QWord;
begin
  if not Assigned(AKernel) then
    raise ETopazRuntimeError.Create(recKernel, [TopazMessage(tmMissingGPUKernel)]);
  if AKernel.WorkItemCount = 0 then
    exit(0);
  ThreadCount := AKernel.NumThreads.Count;
  GroupCount := (QWord(AKernel.WorkItemCount) + ThreadCount - 1) div
    ThreadCount;
  if GroupCount > 65535 then
    raise ETopazRuntimeError.Create(recKernel,
      [TopazMessage(tmGPUKernelDispatchExceedsTheSupportedX)]);
  Result := UInt32(GroupCount);
end;

procedure CompileKernelSource(AKernel: TTopazGPUKernel);
var
  I: SizeInt;
begin
  if not Assigned(AKernel) then
    raise ETopazRuntimeError.Create(recKernel, [TopazMessage(tmMissingGPUKernel)]);

  GPUKernelCacheLock.Acquire;
  try
    if not Assigned(AKernel.CompiledData) then
      for I := 0 to High(GPUKernelCache) do
        if (GPUKernelCache[I].SourceCode = AKernel.SourceCode) and
           (GPUKernelCache[I].NumThreads.X = AKernel.NumThreads.X) and
           (GPUKernelCache[I].NumThreads.Y = AKernel.NumThreads.Y) and
           (GPUKernelCache[I].NumThreads.Z = AKernel.NumThreads.Z) then begin
          AKernel.CompiledData := GPUKernelCache[I].CompiledData;
          Break;
        end;

    CompileKernelSourceBackend(AKernel);

    if not Assigned(AKernel.CompiledData) then
      raise ETopazRuntimeError.Create(recKernel,
        [TopazMessage(tmGPUKernelCompilationProducedNoReusableData)]);

    for I := 0 to High(GPUKernelCache) do
      if GPUKernelCache[I].CompiledData = AKernel.CompiledData then
        Exit;

    I := Length(GPUKernelCache);
    SetLength(GPUKernelCache, I + 1);
    GPUKernelCache[I].SourceCode := AKernel.SourceCode;
    GPUKernelCache[I].NumThreads := AKernel.NumThreads;
    GPUKernelCache[I].CompiledData := AKernel.CompiledData;
  finally
    GPUKernelCacheLock.Release;
  end;
end;

procedure ClearGPUKernelCache;
var
  I: SizeInt;
begin
  GPUKernelCacheLock.Acquire;
  try
    for I := 0 to High(GPUKernelCache) do
      FreeKernelCompiledData(GPUKernelCache[I].CompiledData);
    SetLength(GPUKernelCache, 0);
  finally
    GPUKernelCacheLock.Release;
  end;
end;

{ TTopazGPUVariableKindHelper }

function TTopazGPUVariableKindHelper.Size: SizeUInt;
const
  ByteSizes: array[TTopazGPUVariableKind] of Byte = (
    SizeOf({$ifdef Windows}Int16{$else}Int8{$endif}), SizeOf(Int16), SizeOf(Int32), SizeOf(Int64),
    SizeOf({$ifdef Windows}UInt16{$else}UInt8{$endif}), SizeOf(UInt16), SizeOf(UInt32), SizeOf(UInt64),
    SizeOf(Single), SizeOf(Double)
  );
begin
  Result := ByteSizes[Self];
end;

{ TTopazGPUVariable }

function TTopazGPUVariable.FullSize: SizeUInt;
begin
  Result := Size * Rows * Cols * Kind.Size;
end;

function TTopazGPUVariable.AsString: String;
begin
  Result := VariableKindAsString(Kind);
end;

{ TTopazGPUNumThreads }

constructor TTopazGPUNumThreads.Create(AX: Byte; AY: Byte; AZ: Byte);
begin
  X := AX;
  Y := AY;
  Z := AZ;
end;

function TTopazGPUNumThreads.Count: UInt32;
begin
  if (X = 0) or (Y = 0) or (Z = 0) then
    raise ETopazRuntimeError.Create(recKernel,
      [TopazMessage(tmKernelThreadDimensionsMustBeNonzero)]);
  Result := UInt32(X) * UInt32(Y) * UInt32(Z);
end;

{ TTopazGPUKernel }

constructor TTopazGPUKernel.Create;
begin
  inherited Create;

  Arguments := nil;
  NumThreads := TTopazGPUNumThreads.Create(1);
  WorkItemCount := 1;
  SourceCode := '';
  CompiledData := nil;
end;

destructor TTopazGPUKernel.Destroy;
begin
  inherited Destroy;
end;

initialization
  GPUKernelCacheLock := TCriticalSection.Create;
  InitializeGPU;

finalization
  ClearGPUKernelCache;
  FinalizeGPU;
  FreeAndNil(GPUKernelCacheLock);

end.
