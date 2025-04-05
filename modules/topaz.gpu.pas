{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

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
  Classes, SysUtils,
  Topaz.Parser.Common, Topaz.Parser.Statements, Topaz.ErrorCodes,
  Topaz.SourceUtils;

type

  TTopazGPUArgumentKind = (
    gatTinyInteger, gatSmallInteger, gatInteger, gatLongInteger,
    gatTinyNatural, gatSmallNatural, gatNatural, gatLongNatural,
    gatSingle, gatDouble
  );

  { TTopazGPUArgument }

  TTopazGPUArgument = packed record
  public
    Rows, Cols: 1..4;
    Size: UInt32;
    Kind: TTopazGPUArgumentKind;
  public
    function FullSize: SizeUInt;
    function IsValid: Boolean;
    function AsString: String;
  end;

  { TTopazGPUNumThreads }

  TTopazGPUNumThreads = packed record
  public
    X, Y, Z: Byte;
  public
    constructor Create(AX: Byte; AY: Byte = 1; AZ: Byte = 1);
  end;

  { TTopazGPUKernel }

  TTopazGPUKernel = packed record
  public
    Arguments: array of TTopazGPUArgument;

  end;

  procedure RunKernelCode(ASource: String; AInputBuffer, AOutputBuffer: Pointer;
    AInputSize, AOutputSize: SizeUInt; ANumThreads: TTopazGPUNumThreads); platform;
  procedure CompileKernel(AStmt: TTopazKernelStatement; out AKernel: TTopazGPUKernel);

  function MaxArgSize: SizeUInt;

const
  TOPAZ_GPU_KERNEL_ENTRYPOINT = 'TopazKernelMain';

implementation

{$ifdef Windows}
  {$i inc/topaz.gpu.d3d12.inc}
{$else}
  {$ifdef Darwin}
    {$i inc/topaz.gpu.metal.inc}
  {$else}
    {$i inc/topaz.gpu.opencl.inc}
  {$endif}
{$endif}

{ TTopazGPUArgument }

function TTopazGPUArgument.FullSize: SizeUInt;
const
  ByteSizes: array[TTopazGPUArgumentKind] of Byte = (
    SizeOf(Int8), SizeOf(Int16), SizeOf(Int32), SizeOf(Int64),
    SizeOf(UInt8), SizeOf(UInt16), SizeOf(UInt32), SizeOf(UInt64),
    SizeOf(Single), SizeOf(Double)
  );
begin
  Result := Size * Rows * Cols * ByteSizes[Kind];
end;

function TTopazGPUArgument.IsValid: Boolean;
begin
  Result := FullSize <= MaxArgSize;
end;

function TTopazGPUArgument.AsString: String;
begin

end;

{ TTopazGPUNumThreads }

constructor TTopazGPUNumThreads.Create(AX: Byte; AY: Byte; AZ: Byte);
begin
  X := AX;
  Y := AY;
  Z := AZ;
end;

end.

