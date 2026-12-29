{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Inbuilt Topaz JIT Compiler Features

  * Currently for Windows/Linux/macOS, 64-bit, x64_86 & AArch64.
}

unit Topaz.JIT;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

{$if defined(CPUX86_64)}
  {$asmmode intel}
{$endif}

{$WARN 4055 off : Conversion between ordinals and pointers is not portable}
{$WARN 4105 off : Implicit string type conversion with potential data loss from "$1" to "$2"}
{$WARN 6058 off : Call to subroutine "$1" marked as inline is not inlined}
{$WARN 4104 off : Implicit string type conversion from "$1" to "$2"}

interface

uses
  Classes, SysUtils, Math,
  Topaz.SourceUtils, Topaz.FastContainers, Topaz.ErrorCodes, Topaz.ByteCode.Types,
  Topaz.Parser.Common, Topaz.Parser.Expressions, Topaz.Parser.Statements, Topaz.ErrorMessages;

type

  TTopazGPUKernelSourceTarget = (gkstHLSL, gkstMetal, gkstVulkanGLSL,
    gkstOpenCL, gkstCPU);

  PTopazCodeHeader = ^TTopazCodeHeader;

  { TTopazCodeHeader }

  TTopazCodeHeader = record
    Trampoline: Pointer;
    Size: PtrUInt;
    IsAlive: Boolean;
  end;

  PTopazCodeArena = ^TTopazCodeArena;

  { TTopazCodeArena }

  TTopazCodeArena = record
    WriteBasePtr: Pointer;
    ExecBasePtr: Pointer;
    Offset: PtrUInt;
    Size: PtrUInt;
    Next: PTopazCodeArena;
    {$if defined(Windows)}
    MappingHandle: THandle;
    {$elseif defined(Darwin)}
    WriteAddr, ExecAddr: PtrUInt;
    {$else}
    Fd: LongInt;
    {$endif}
  end;

  PTopazTrampolinePage = ^TTopazTrampolinePage;

  { TTopazTrampolinePage }

  TTopazTrampolinePage = record
    WriteBasePtr: Pointer;
    ExecBasePtr: Pointer;
    Count: PtrUInt;
    Next: PTopazTrampolinePage;
    {$if defined(Windows)}
    MappingHandle: THandle;
    {$elseif defined(Darwin)}
    WriteAddr, ExecAddr: PtrUInt;
    {$else}
    Fd: LongInt;
    {$endif}
  end;

  { TTopazExecutableMemoryManager }

  TTopazExecutableMemoryManager = class sealed
  private
    FTrampolinePages: PTopazTrampolinePage;
    FCurrentCodeArena: PTopazCodeArena;
    FAllCodeArenas: PTopazCodeArena;
    FPendingFreeArenas: PTopazCodeArena;
    FFreeTrampolineWrite, FFreeTrampolineExec: array of Pointer;
    FFreeBlockArenas: array of PTopazCodeArena;
    FFreeBlockOffsets: array of PtrUInt;

    procedure AllocateDualArena(var AArena: TTopazCodeArena; ASize: PtrUInt);
    procedure AllocateDualTrampolinePage(var APage: TTopazTrampolinePage);
    procedure FreeDualArena(var AArena: TTopazCodeArena);
    procedure FreeDualTrampolinePage(var APage: TTopazTrampolinePage);
    procedure UpdateTrampolineAtomically(AWriteT, AExecT, AExecTarget: Pointer);
  public
    constructor Create;
    destructor Destroy; override;

    function Add(ACode: TTopazJITCode; out AAddress: Pointer): Boolean;
    procedure Remove(AExecPtr: Pointer; AReuse: Boolean = False);

    procedure Compact;
    procedure ReclaimDeadMemory;
  end;

const
  TOPAZ_SUPPORTED_NATIVE_TYPES = [okByte..okWideChar, okEnum];
  TOPAZ_NATIVE_ERROR_DIVIDE_BY_ZERO = 1;
  TOPAZ_NATIVE_ERROR_RANGE = 2;
  TOPAZ_NATIVE_ERROR_INVALID_OPERATION = 3;
  TOPAZ_NATIVE_ERROR_STACK_OVERFLOW = 4;
  TOPAZ_NATIVE_ERROR_INDEX = 5;
  TOPAZ_NATIVE_ERROR_INTERRUPTED = 6;
  TOPAZ_NATIVE_ERROR_NOT_APPLICABLE = 7;
  TOPAZ_NATIVE_ERROR_WRITTEN = $100;
  TOPAZ_NATIVE_MAX_FUNC_ARGS = High(Byte);
  TOPAZ_GENERATOR_QWORDS = 128;
  TOPAZ_GENERATOR_SLOTS_AT = 8;
  TOPAZ_GENERATOR_MAX_YIELDS = 16;
  TOPAZ_LOOP_MAX_VARIABLES = 24;
  TOPAZ_LOOP_MAX_GENERATORS = 2;
  TOPAZ_MEMORY_ALIGNMENT = 16;
  TOPAZ_MAX_CALL_DEPTH = 3000;
  TOPAZ_TRAMPOLINES_PER_PAGE = 512;
  TOPAZ_TRAMPOLINE_PAGE_SIZE = TOPAZ_TRAMPOLINES_PER_PAGE * 16;
  TOPAZ_INITIAL_CODE_ARENA_SIZE = 256 * 1024;
  TOPAZ_TRAMPOLINE_QUARANTINE = 64;

  function GetSystemPageSize: SizeUInt;
  procedure DebugBreak;

type
  TTopazLoopKind = (lkNone, lkInteger, lkDouble, lkBoolean, lkIntegerArray,
    lkDoubleArray);
  TTopazLoopKinds = array of TTopazLoopKind;
  TTopazLoopNames = array of UnicodeString;

  TTopazLoopVariable = record
    Name: UnicodeString;
    ID: UInt32;
    Mode: TTopazXVirtualInstructionMode;
    Kind: TTopazLoopKind;
    ReadOnly, Written: Boolean;
    FrameOffset: SizeInt;
    Value: Pointer;
  end;

  TTopazLoopCallee = record
    Name: UnicodeString;
    Params: TTopazLoopKinds;
    ReturnKind: TTopazLoopKind;
    Address: Pointer;
    Generator: Boolean;
    BufferIndex: SizeInt;
    Sources: array of SizeInt;
  end;

  TTopazNativeLoop = class
  public
    Statement: TTopazStatement;
    Variables: array of TTopazLoopVariable;
    Callees: array of TTopazLoopCallee;
    Code: Pointer;
    Compiled, Disabled: Boolean;
    destructor Destroy; override;
  end;

  TTopazLoopResolver = function(var ACallee: TTopazLoopCallee): Boolean of object;

  function CreateTopazNativeLoop(AVM: TTopazVirtualMachineBase;
    AStatement: TTopazStatement): TTopazNativeLoop;
  function CompileTopazNativeLoop(AVM: TTopazVirtualMachineBase;
    ALoop: TTopazNativeLoop; AResolver: TTopazLoopResolver): Boolean;
  function IsAutoCompilable(AVM: TTopazVirtualMachineBase;
    AStatement: TTopazFuncDeclStatement;
    ANoSelfCalls: Boolean = False): Boolean;
  procedure EmitMachineCode(AVM: TTopazVirtualMachineBase; AEmitter: TObject;
    AModuleID: UInt32; AStatement: TTopazFuncDeclStatement;
    out ACompiledCode: TTopazJITCode; out AListing: UnicodeString);
  function GenerateGPUKernelSource(AVM: TTopazVirtualMachineBase;
    AEmitter: TObject; AModuleID: UInt32; AStatement: TTopazFuncDeclStatement;
    ATarget: TTopazGPUKernelSourceTarget; AThreadGroupX, AThreadGroupY,
    AThreadGroupZ: Byte; out AUsesGlobalThreadIndex: Boolean): UnicodeString;

  procedure ResetNativeRuntimeError;
  function ConsumeNativeRuntimeError: Integer;
  function PeekNativeRuntimeError: Integer; cdecl;
  procedure SetNativeStackOverflow; cdecl;
  procedure SetNativeIndexError;
  procedure SetNativeNotApplicable; cdecl;
  procedure MarkNativeWritten; cdecl;
  procedure SetNativeInterrupted;

  procedure RegisterTopazNativeCode(AOwner: TObject; ACode: Pointer);
  procedure RegisterTopazNativeLoop(AOwner: TObject; ALoop: TTopazNativeLoop);
  procedure ReleaseTopazNativeResources(AOwner: TObject);

var
  TopazLockWaiters: LongInt = 0;
  NativeInterruptHelper: Pointer = nil;
  NativeLoopPollHelper: Pointer = nil;
  NativeYieldHelper: Pointer = nil;
  NativeArraySizeHelper: Pointer = nil;
  NativeArrayInt32Helper: Pointer = nil;
  NativeArrayDoubleHelper: Pointer = nil;
  NativeArrayAddIntegerHelper: Pointer = nil;
  NativeArrayAddDoubleHelper: Pointer = nil;
  NativeDenseDataOffset: Integer = 0;
  NativeDenseCountOffset: Integer = 0;
  NativeDenseFlagOffset: Integer = 0;
  NativeFrozenFlagOffset: Integer = 0;

  function NativeIntegerDivide(ALeft, ARight: Int64): Int64; cdecl;
  function NativeIntegerModulo(ALeft, ARight: Int64): Int64; cdecl;
  function NativeUnsignedDivide(ALeft, ARight: Int64): Int64; cdecl;
  function NativeUnsignedModulo(ALeft, ARight: Int64): Int64; cdecl;
  function NativeIntegerPower(ALeft, ARight: Int64): Int64; cdecl;
  function NativeShiftLeft32(ALeft, ACount: Int64): Int64; cdecl;
  function NativeShiftRight32(ALeft, ACount: Int64): Int64; cdecl;
  function NativeShiftLeft64(ALeft, ACount: Int64): Int64; cdecl;
  function NativeShiftRight64(ALeft, ACount: Int64): Int64; cdecl;
  function NativeShiftRightSigned64(ALeft, ACount: Int64): Int64; cdecl;
  function NativeFloatModulo(ALeft, ARight: Double): Double; cdecl;
  function NativeFloatPower(ALeft, ARight: Double): Double; cdecl;

  function IsTypeSupportedNatively(const AType: TTopazObjectKind): Boolean; inline;
  function IsTypeUnsupportedNatively(const AType: TTopazObjectKind): Boolean; inline;

  function ExecutableMemoryManager: TTopazExecutableMemoryManager; inline;

{$if defined(CPUX86_64) or defined(CPUAARCH64)}
function CallTopazNativeInteger(AAddress, AArguments: Pointer;
  AFloatMask: UInt32): Int64;
function CallTopazNativeFloat(AAddress, AArguments: Pointer;
  AFloatMask: UInt32): Double;
function TopazNativeStackCheck: LongInt; cdecl;
{$endif}

threadvar
  TopazKernelSelfCall: Boolean;

implementation

uses
  Topaz.Externals.Calls, Topaz.ByteCode.Emitter, Topaz.GPU,
{$ifdef Windows}
  Windows;

{$else}
  BaseUnix, Unix, UnixType;
{$endif}

{$if defined(CPUX86_64) and defined(Windows)}
function CallTopazNativeInteger(AAddress, AArguments: Pointer;
  AFloatMask: UInt32): Int64; assembler; nostackframe;
asm
  sub rsp, 40
  mov rax, rcx
  mov r10, rdx
  movq xmm0, qword ptr [r10]
  movq xmm1, qword ptr [r10+8]
  movq xmm2, qword ptr [r10+16]
  movq xmm3, qword ptr [r10+24]
  mov rcx, qword ptr [r10]
  mov rdx, qword ptr [r10+8]
  mov r8, qword ptr [r10+16]
  mov r9, qword ptr [r10+24]
  call rax
  add rsp, 40
end;

function CallTopazNativeFloat(AAddress, AArguments: Pointer;
  AFloatMask: UInt32): Double; assembler; nostackframe;
asm
  sub rsp, 40
  mov rax, rcx
  mov r10, rdx
  movq xmm0, qword ptr [r10]
  movq xmm1, qword ptr [r10+8]
  movq xmm2, qword ptr [r10+16]
  movq xmm3, qword ptr [r10+24]
  mov rcx, qword ptr [r10]
  mov rdx, qword ptr [r10+8]
  mov r8, qword ptr [r10+16]
  mov r9, qword ptr [r10+24]
  call rax
  add rsp, 40
end;
{$endif}

{$if defined(CPUAARCH64) or (defined(CPUX86_64) and not defined(Windows))}
type
  TTopazNativeIntegerEntry = function(A, B, C, D: Int64;
    X, Y, Z, W: Double): Int64; cdecl;
  TTopazNativeFloatEntry = function(A, B, C, D: Int64;
    X, Y, Z, W: Double): Double; cdecl;

procedure SplitNativeArguments(AArguments: PInt64; AFloatMask: UInt32;
  out AIntegers: array of Int64; out AFloats: array of Double);
var
  I, IntegerIndex, FloatIndex: SizeInt;
begin
  for I := 0 to 3 do begin
    AIntegers[I] := 0;
    AFloats[I] := 0;
  end;
  IntegerIndex := 0;
  FloatIndex := 0;
  for I := 0 to 3 do
    if (AFloatMask and (UInt32(1) shl I)) <> 0 then begin
      AFloats[FloatIndex] := PDouble(@AArguments[I])^;
      Inc(FloatIndex);
    end else begin
      AIntegers[IntegerIndex] := AArguments[I];
      Inc(IntegerIndex);
    end;
end;

function CallTopazNativeInteger(AAddress, AArguments: Pointer;
  AFloatMask: UInt32): Int64;
var
  A: array[0..3] of Int64;
  X: array[0..3] of Double;
begin
  SplitNativeArguments(PInt64(AArguments), AFloatMask, A, X);
  Result := TTopazNativeIntegerEntry(AAddress)(A[0], A[1], A[2], A[3],
    X[0], X[1], X[2], X[3]);
end;

function CallTopazNativeFloat(AAddress, AArguments: Pointer;
  AFloatMask: UInt32): Double;
var
  A: array[0..3] of Int64;
  X: array[0..3] of Double;
begin
  SplitNativeArguments(PInt64(AArguments), AFloatMask, A, X);
  Result := TTopazNativeFloatEntry(AAddress)(A[0], A[1], A[2], A[3],
    X[0], X[1], X[2], X[3]);
end;
{$endif}

{$if defined(CPUX86_64) or defined(CPUAARCH64)}
function TopazNativeStackCheck: LongInt; cdecl;
begin
  Result := 0;
  if PtrUInt(Sptr) < PtrUInt(StackBottom) + 128 * 1024 then begin
    SetNativeStackOverflow;
    Result := 1;
  end;
end;
{$endif}

threadvar
  NativeRuntimeErrorCode: Integer;

{$ifdef Windows}
const
  FILE_MAP_EXECUTE = $0020;
{$else}
const
  _SC_PAGESIZE = 30;

function sysconf(i: cint): clong; cdecl; external name 'sysconf';
function memfd_create(name: PChar; flags: Cardinal): LongInt; cdecl; external 'libc';
{$endif}

{$ifdef Darwin}
const
  VM_FLAGS_ANYWHERE = $1;
  VM_PROT_NONE = $0;
  VM_PROT_READ = $1;
  VM_PROT_WRITE = $2;
  VM_PROT_EXECUTE = $4;

type
  vm_address_t = PtrUInt;
  vm_size_t = PtrUInt;
  vm_prot_t = LongInt;

function mach_task_self: LongInt; cdecl; external 'libc';
function vm_allocate(target_task: LongInt; var address: vm_address_t;
  size: vm_size_t; flags: LongInt): LongInt; cdecl; external 'libc';
function vm_deallocate(target_task: LongInt; address: vm_address_t;
  size: vm_size_t): LongInt; cdecl; external 'libc';
function vm_remap(target_task: LongInt; var target_address: vm_address_t;
  size: vm_size_t; mask: vm_size_t; flags: LongInt; src_task: LongInt;
  src_address: vm_address_t; copy: LongBool; var cur_protection: vm_prot_t;
  var max_protection: vm_prot_t; inheritance: LongInt): LongInt; cdecl; external 'libc';
procedure sys_icache_invalidate(start: Pointer; len: PtrUInt); cdecl; external 'libc';
{$endif}

{$if defined(Unix) and defined(CPUAARCH64) and not defined(Darwin)}
procedure __clear_cache(begin_addr: Pointer; end_addr: Pointer); cdecl; external 'c' name '__clear_cache';
{$endif}

{$i inc/topaz.jit.ir.inc}
{$i inc/topaz.jit.opt.inc}
{$i inc/topaz.jit.shadermath.inc}
{$i inc/topaz.jit.reflection.inc}
{$i inc/topaz.jit.auto.inc}

type

  { TTopazNativeBaseEmitter }

  TTopazNativeBaseEmitter = class
  private
    FVM: TTopazVirtualMachineBase;
  protected
    FOutput: TTopazJITCode;
  public
    constructor Create(AVM: TTopazVirtualMachineBase); virtual;

    function Emit(AContext: TTopazIRFunctionContext): Boolean; virtual;

    property VM: TTopazVirtualMachineBase read FVM;
    property Output: TTopazJITCode read FOutput;
  end;

  { TTopazNativeBaseEmitter }

  constructor TTopazNativeBaseEmitter.Create(AVM: TTopazVirtualMachineBase);
  begin
    inherited Create;

    FVM := AVM;
    FOutput := nil;
  end;

  function TTopazNativeBaseEmitter.Emit(AContext: TTopazIRFunctionContext): Boolean;
  begin
    Result := False;
  end;

{$if defined(CPUX86_64)}
  {$i inc/topaz.jit.x64.inc}
{$elseif defined(CPUAARCH64)}
  {$i inc/topaz.jit.arm64.inc}
{$else}
type
  TTopazNativeEmitter = class(TTopazNativeBaseEmitter);
{$endif}

{$i inc/topaz.jit.loop.inc}

{ Functions }

function GetSystemPageSize: SizeUInt;
{$ifdef Windows}
var
  SysInfo: TSystemInfo;
{$endif}
begin
  {$ifdef Windows}
    GetSystemInfo(SysInfo{%H-});
    Result := SysInfo.dwPageSize;
  {$else}
    Result := sysconf(_SC_PAGESIZE);
  {$endif}
end;

procedure DebugBreak;
begin
  {$if defined(Windows)}
  Windows.DebugBreak;
  {$elseif defined(Unix)}
  BaseUnix.fpKill(BaseUnix.fpGetPid, SIGTRAP);
  {$else}
  asm
    {$if defined(CPUX86_64)}
    int 3
    {$elseif defined(CPUAARCH64)}
    brk #0
    {$endif}
  end;
  {$endif}
end;

function PeekNativeRuntimeError: Integer; cdecl;
begin
  Result := NativeRuntimeErrorCode;
end;

procedure SetNativeStackOverflow; cdecl;
begin
  NativeRuntimeErrorCode := TOPAZ_NATIVE_ERROR_STACK_OVERFLOW;
end;

procedure SetNativeInterrupted;
begin
  NativeRuntimeErrorCode := TOPAZ_NATIVE_ERROR_INTERRUPTED;
end;

procedure SetNativeIndexError;
begin
  NativeRuntimeErrorCode := TOPAZ_NATIVE_ERROR_INDEX;
end;

procedure SetNativeNotApplicable; cdecl;
begin
  NativeRuntimeErrorCode := TOPAZ_NATIVE_ERROR_NOT_APPLICABLE;
end;

procedure MarkNativeWritten; cdecl;
begin
  if NativeRuntimeErrorCode <> 0 then
    NativeRuntimeErrorCode := NativeRuntimeErrorCode or TOPAZ_NATIVE_ERROR_WRITTEN;
end;

procedure ResetNativeRuntimeError;
begin
  NativeRuntimeErrorCode := 0;
end;

function ConsumeNativeRuntimeError: Integer;
begin
  Result := NativeRuntimeErrorCode;
  NativeRuntimeErrorCode := 0;
end;

function NativeIntegerDivide(ALeft, ARight: Int64): Int64; cdecl;
begin
  try
    Result := ALeft div ARight;
  except
    on E: EDivByZero do begin
      NativeRuntimeErrorCode := TOPAZ_NATIVE_ERROR_DIVIDE_BY_ZERO;
      Result := 0;
    end;
    on E: ERangeError do begin
      NativeRuntimeErrorCode := TOPAZ_NATIVE_ERROR_RANGE;
      Result := 0;
    end;
  end;
end;

function NativeUnsignedDivide(ALeft, ARight: Int64): Int64; cdecl;
begin
  if ARight = 0 then begin
    NativeRuntimeErrorCode := TOPAZ_NATIVE_ERROR_DIVIDE_BY_ZERO;
    exit(0);
  end;
  Result := Int64(UInt64(ALeft) div UInt64(ARight));
end;

function NativeUnsignedModulo(ALeft, ARight: Int64): Int64; cdecl;
begin
  if ARight = 0 then begin
    NativeRuntimeErrorCode := TOPAZ_NATIVE_ERROR_DIVIDE_BY_ZERO;
    exit(0);
  end;
  Result := Int64(UInt64(ALeft) mod UInt64(ARight));
end;

function NativeIntegerModulo(ALeft, ARight: Int64): Int64; cdecl;
begin
  try
    Result := ALeft mod ARight;
  except
    on E: EDivByZero do begin
      NativeRuntimeErrorCode := TOPAZ_NATIVE_ERROR_DIVIDE_BY_ZERO;
      Result := 0;
    end;
    on E: ERangeError do begin
      NativeRuntimeErrorCode := TOPAZ_NATIVE_ERROR_RANGE;
      Result := 0;
    end;
  end;
end;

function NativeIntegerPower(ALeft, ARight: Int64): Int64; cdecl;
begin
  try
    Result := ALeft ** ARight;
  except
    on E: EDivByZero do begin
      NativeRuntimeErrorCode := TOPAZ_NATIVE_ERROR_DIVIDE_BY_ZERO;
      Result := 0;
    end;
    on E: ERangeError do begin
      NativeRuntimeErrorCode := TOPAZ_NATIVE_ERROR_RANGE;
      Result := 0;
    end;
    on E: EInvalidOperation do begin
      NativeRuntimeErrorCode := TOPAZ_NATIVE_ERROR_INVALID_OPERATION;
      Result := 0;
    end;
  end;
end;

function NativeShiftLeft32(ALeft, ACount: Int64): Int64; cdecl;
begin
  if (ACount < 0) or (ACount >= 32) then
    exit(0);
  Result := Int32(UInt32(ALeft) shl ACount);
end;

function NativeShiftRight32(ALeft, ACount: Int64): Int64; cdecl;
begin
  if (ACount < 0) or (ACount >= 32) then
    exit(0);
  Result := SarLongint(Int32(ALeft), ACount);
end;

function NativeShiftLeft64(ALeft, ACount: Int64): Int64; cdecl;
begin
  if (ACount < 0) or (ACount >= 64) then
    exit(0);
  Result := Int64(UInt64(ALeft) shl ACount);
end;

function NativeShiftRight64(ALeft, ACount: Int64): Int64; cdecl;
begin
  if (ACount < 0) or (ACount >= 64) then
    exit(0);
  Result := Int64(UInt64(ALeft) shr ACount);
end;

function NativeShiftRightSigned64(ALeft, ACount: Int64): Int64; cdecl;
begin
  if (ACount < 0) or (ACount >= 64) then
    exit(0);
  Result := SarInt64(ALeft, ACount);
end;

function NativeFloatModulo(ALeft, ARight: Double): Double; cdecl;
begin
  try
    Result := ALeft mod ARight;
  except
    on E: EDivByZero do begin
      NativeRuntimeErrorCode := TOPAZ_NATIVE_ERROR_DIVIDE_BY_ZERO;
      Result := 0;
    end;
    on E: ERangeError do begin
      NativeRuntimeErrorCode := TOPAZ_NATIVE_ERROR_RANGE;
      Result := 0;
    end;
    on E: EInvalidOperation do begin
      NativeRuntimeErrorCode := TOPAZ_NATIVE_ERROR_INVALID_OPERATION;
      Result := 0;
    end;
  end;
end;

function NativeFloatPower(ALeft, ARight: Double): Double; cdecl;
begin
  try
    Result := ALeft ** ARight;
  except
    on E: EDivByZero do begin
      NativeRuntimeErrorCode := TOPAZ_NATIVE_ERROR_DIVIDE_BY_ZERO;
      Result := 0;
    end;
    on E: ERangeError do begin
      NativeRuntimeErrorCode := TOPAZ_NATIVE_ERROR_RANGE;
      Result := 0;
    end;
    on E: EInvalidOperation do begin
      NativeRuntimeErrorCode := TOPAZ_NATIVE_ERROR_INVALID_OPERATION;
      Result := 0;
    end;
  end;
end;

procedure EmitMachineCode(AVM: TTopazVirtualMachineBase; AEmitter: TObject;
  AModuleID: UInt32; AStatement: TTopazFuncDeclStatement; out
  ACompiledCode: TTopazJITCode; out AListing: UnicodeString);
var
  Emitter: TTopazNativeEmitter;
  Context: TTopazIRFunctionContext;
  I: SizeInt;
begin
  ACompiledCode := nil;
  AListing := '';

  if not Assigned(AVM) or not Assigned(AStatement) then
    exit;

  Context := CompileFunctionIR(AVM, AEmitter, AModuleID, AStatement);
  try
    AListing := GenerateIRListing(Context);
    for I := 0 to Context.Instructions.Size - 1 do
      if Context.Instructions[I].Code = opBp then
        raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
          secCustom, [TopazMessage(tmNativeInstructionRequiresInterpreterRuntimeServices)]);

    Emitter := TTopazNativeEmitter.Create(AVM);
    try
      if not Emitter.Emit(Context) then
        raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
          secCustom, [TopazMessage(tmNativeCodeGenerationIsNotImplementedFor)]);
      ACompiledCode := Emitter.Output;
    finally
      Emitter.Free;
    end;
  finally
    Context.Free;
  end;
end;

function IsTypeSupportedNatively(const AType: TTopazObjectKind): Boolean;
begin
  Result := AType in TOPAZ_SUPPORTED_NATIVE_TYPES;
end;

function IsTypeUnsupportedNatively(const AType: TTopazObjectKind): Boolean;
begin
  Result := not IsTypeSupportedNatively(AType);
end;

var
  MemMgr: TTopazExecutableMemoryManager = nil;
  ExecMemoryLock: TRTLCriticalSection;

type
  TTopazNativeResource = record
    Owner: TObject;
    Code: Pointer;
    Loop: TTopazNativeLoop;
  end;

var
  NativeResources: array of TTopazNativeResource;
  NativeResourceCount: SizeInt = 0;

procedure AddNativeResource(AOwner: TObject; ACode: Pointer;
  ALoop: TTopazNativeLoop);
begin
  EnterCriticalSection(ExecMemoryLock);
  try
    if NativeResourceCount = Length(NativeResources) then
      SetLength(NativeResources, NativeResourceCount * 2 + 16);
    NativeResources[NativeResourceCount].Owner := AOwner;
    NativeResources[NativeResourceCount].Code := ACode;
    NativeResources[NativeResourceCount].Loop := ALoop;
    Inc(NativeResourceCount);
  finally
    LeaveCriticalSection(ExecMemoryLock);
  end;
end;

procedure RegisterTopazNativeCode(AOwner: TObject; ACode: Pointer);
begin
  AddNativeResource(AOwner, ACode, nil);
end;

procedure RegisterTopazNativeLoop(AOwner: TObject; ALoop: TTopazNativeLoop);
begin
  AddNativeResource(AOwner, nil, ALoop);
end;

procedure ReleaseTopazNativeResources(AOwner: TObject);
var
  I, Kept: SizeInt;
begin
  EnterCriticalSection(ExecMemoryLock);
  try
    Kept := 0;
    for I := 0 to NativeResourceCount - 1 do
      if NativeResources[I].Owner = AOwner then begin
        if Assigned(NativeResources[I].Code) then
          ExecutableMemoryManager.Remove(NativeResources[I].Code, True);
        NativeResources[I].Loop.Free;
      end else begin
        NativeResources[Kept] := NativeResources[I];
        Inc(Kept);
      end;
    NativeResourceCount := Kept;
    if Kept = 0 then
      NativeResources := nil;
  finally
    LeaveCriticalSection(ExecMemoryLock);
  end;
end;

destructor TTopazNativeLoop.Destroy;
begin
  Statement.Free;

  inherited Destroy;
end;

function ExecutableMemoryManager: TTopazExecutableMemoryManager;
begin
  EnterCriticalSection(ExecMemoryLock);
  try
    if not Assigned(MemMgr) then
      MemMgr := TTopazExecutableMemoryManager.Create;
    Result := MemMgr;
  finally
    LeaveCriticalSection(ExecMemoryLock);
  end;
end;

procedure DoRaiseExecMemoryError(AReason: UnicodeString);
begin
  raise ETopazRuntimeError.Create(recExecMemory, [AReason]);
end;

procedure DoCrashOnDeletedFunction; cdecl;
begin
  DoRaiseExecMemoryError(TopazMessage(tmAttemptToCallARemovedFunction));
end;

procedure FlushICache(Addr: Pointer; Size: PtrUInt); inline;
begin
  {$if defined(Windows)}
  FlushInstructionCache(GetCurrentProcess(), Addr, Size);
  {$elseif defined(Darwin)}
  sys_icache_invalidate(Addr, Size);
  {$elseif defined(Unix) and defined(CPUAARCH64)}
  __clear_cache(Addr, Pointer(PtrUInt(Addr) + Size));
  {$endif}
end;

procedure FlushDualICache(AWritePtr, AExecPtr: Pointer; ASize: PtrUInt); inline;
begin
  if ASize = 0 then
    exit;

  {$if not defined(Windows)}
  FlushICache(AWritePtr, ASize);
  {$endif}

  FlushICache(AExecPtr, ASize);
end;

{ TTopazExecutableMemoryManager }

procedure TTopazExecutableMemoryManager.AllocateDualArena(
  var AArena: TTopazCodeArena; ASize: PtrUInt);
{$ifdef Unix}
var
  Res: LongInt;
  {$ifdef Darwin}
  Task: LongInt;
  CurProt, MaxProt: vm_prot_t;
  {$endif}
{$endif}
begin
  AArena.Size := (ASize + 4095) and not 4095;
  AArena.Offset := 0;
  AArena.Next := nil;
  AArena.WriteBasePtr := nil;
  AArena.ExecBasePtr := nil;

  {$if defined(Windows)}
  AArena.MappingHandle := CreateFileMapping(INVALID_HANDLE_VALUE, nil, PAGE_EXECUTE_READWRITE, 0, AArena.Size, nil);

  if AArena.MappingHandle = 0 then
    DoRaiseExecMemoryError(UnicodeFormat('Arena.Windows.CreateFileMapping(%d)', [GetLastOSError]));

  AArena.WriteBasePtr := MapViewOfFile(AArena.MappingHandle, FILE_MAP_WRITE, 0, 0, AArena.Size);
  AArena.ExecBasePtr := MapViewOfFile(AArena.MappingHandle,
    FILE_MAP_READ or FILE_MAP_EXECUTE, 0, 0, AArena.Size);
  {$elseif defined(Darwin)}
  Task := mach_task_self;
  Res := vm_allocate(Task, AArena.WriteAddr, AArena.Size, VM_FLAGS_ANYWHERE);

  if Res <> 0 then
    DoRaiseExecMemoryError(UnicodeFormat('Arena.macOS.vm_allocate(%d)', [Res]));

  AArena.ExecAddr := 0;
  CurProt := VM_PROT_READ or VM_PROT_EXECUTE;
  MaxProt := CurProt;
  Res := vm_remap(Task, AArena.ExecAddr, AArena.Size, 0, VM_FLAGS_ANYWHERE, Task,
    AArena.WriteAddr, False, CurProt, MaxProt, 2);

  if Res <> 0 then begin
    vm_deallocate(Task, AArena.WriteAddr, AArena.Size);
    DoRaiseExecMemoryError(UnicodeFormat('Arena.macOS.vm_remap(%d)', [Res]));
  end;

  Res := fpmprotect(Pointer(AArena.ExecAddr), AArena.Size, PROT_READ or PROT_EXEC);
  if Res <> 0 then begin
    vm_deallocate(Task, AArena.ExecAddr, AArena.Size);
    vm_deallocate(Task, AArena.WriteAddr, AArena.Size);
    DoRaiseExecMemoryError(UnicodeFormat('Arena.macOS.mprotect(%d)', [Res]));
  end;

  AArena.WriteBasePtr := Pointer(AArena.WriteAddr);
  AArena.ExecBasePtr := Pointer(AArena.ExecAddr);
  {$elseif defined(Unix)}
  AArena.Fd := memfd_create('jit_arena', 0);

  if AArena.Fd < 0 then
    DoRaiseExecMemoryError(UnicodeFormat('Arena.Linux.memfd_create(%d)', [AArena.Fd]));
  if fpFtruncate(AArena.Fd, AArena.Size) < 0 then
    DoRaiseExecMemoryError('Arena.Linux.ftruncate');

  AArena.WriteBasePtr := fpMmap(nil, AArena.Size, PROT_READ or PROT_WRITE, MAP_SHARED, AArena.Fd, 0);
  AArena.ExecBasePtr := fpMmap(nil, AArena.Size, PROT_READ or PROT_EXEC, MAP_SHARED, AArena.Fd, 0);

  if (AArena.WriteBasePtr = MAP_FAILED) or (AArena.ExecBasePtr = MAP_FAILED) then
    AArena.WriteBasePtr := nil;
  {$endif}

  if (AArena.WriteBasePtr = nil) or (AArena.ExecBasePtr = nil) then
    DoRaiseExecMemoryError('Arena.UnsupportedSystem');
end;

procedure TTopazExecutableMemoryManager.AllocateDualTrampolinePage(
  var APage: TTopazTrampolinePage);
{$ifdef Unix}
var
  Res: LongInt;
  {$ifdef Darwin}
  Task: LongInt;
  CurProt, MaxProt: vm_prot_t;
  {$endif}
{$endif}
begin
  APage.Count := 0;
  APage.Next := nil;

  {$if defined(Windows)}
  APage.MappingHandle := CreateFileMapping(INVALID_HANDLE_VALUE, nil, PAGE_EXECUTE_READWRITE, 0, TOPAZ_TRAMPOLINE_PAGE_SIZE, nil);

  if APage.MappingHandle = 0 then
    DoRaiseExecMemoryError(UnicodeFormat('Page.Windows.CreateFileMapping(%d)', [GetLastOSError]));

  APage.WriteBasePtr := MapViewOfFile(APage.MappingHandle, FILE_MAP_WRITE, 0, 0, TOPAZ_TRAMPOLINE_PAGE_SIZE);
  APage.ExecBasePtr := MapViewOfFile(APage.MappingHandle,
    FILE_MAP_READ or FILE_MAP_EXECUTE, 0, 0, TOPAZ_TRAMPOLINE_PAGE_SIZE);
  {$elseif defined(Darwin)}
  Task := mach_task_self;
  Res := vm_allocate(Task, APage.WriteAddr, TOPAZ_TRAMPOLINE_PAGE_SIZE, VM_FLAGS_ANYWHERE);

  if Res <> 0 then
    DoRaiseExecMemoryError(UnicodeFormat('Page.macOS.vm_allocate(%d)', [Res]));

  APage.ExecAddr := 0;
  CurProt := VM_PROT_READ or VM_PROT_EXECUTE;
  MaxProt := CurProt;
  Res := vm_remap(Task, APage.ExecAddr, TOPAZ_TRAMPOLINE_PAGE_SIZE, 0,
    VM_FLAGS_ANYWHERE, Task, APage.WriteAddr, False, CurProt, MaxProt, 2);

  if Res <> 0 then begin
    vm_deallocate(Task, APage.WriteAddr, TOPAZ_TRAMPOLINE_PAGE_SIZE);
    DoRaiseExecMemoryError(UnicodeFormat('Page.macOS.vm_remap(%d)', [Res]));
  end;

  Res := fpmprotect(Pointer(APage.ExecAddr), TOPAZ_TRAMPOLINE_PAGE_SIZE, PROT_READ or PROT_EXEC);
  if Res <> 0 then begin
    vm_deallocate(Task, APage.ExecAddr, TOPAZ_TRAMPOLINE_PAGE_SIZE);
    vm_deallocate(Task, APage.WriteAddr, TOPAZ_TRAMPOLINE_PAGE_SIZE);
    DoRaiseExecMemoryError(UnicodeFormat('Page.macOS.mprotect(%d)', [Res]));
  end;

  APage.WriteBasePtr := Pointer(APage.WriteAddr);
  APage.ExecBasePtr := Pointer(APage.ExecAddr);
  {$elseif defined(Unix)}
  APage.Fd := memfd_create('jit_page', 0);

  if APage.Fd < 0 then
    DoRaiseExecMemoryError(UnicodeFormat('Page.Linux.memfd_create(%d)', [APage.Fd]));
  if fpFtruncate(APage.Fd, TOPAZ_TRAMPOLINE_PAGE_SIZE) < 0 then
    DoRaiseExecMemoryError('Page.Linux.ftruncate');

  APage.WriteBasePtr := fpMmap(nil, TOPAZ_TRAMPOLINE_PAGE_SIZE, PROT_READ or PROT_WRITE, MAP_SHARED, APage.Fd, 0);
  APage.ExecBasePtr := fpMmap(nil, TOPAZ_TRAMPOLINE_PAGE_SIZE, PROT_READ or PROT_EXEC, MAP_SHARED, APage.Fd, 0);

  if (PtrInt(APage.WriteBasePtr) = -1) or (PtrInt(APage.ExecBasePtr) = -1) then
    APage.WriteBasePtr := nil;
  {$endif}

  if (APage.WriteBasePtr = nil) or (APage.ExecBasePtr = nil) then
    DoRaiseExecMemoryError('Page.UnsupportedSystem');
end;

procedure TTopazExecutableMemoryManager.FreeDualArena(
  var AArena: TTopazCodeArena);
begin
  {$if defined(Windows)}
  UnmapViewOfFile(AArena.WriteBasePtr);
  UnmapViewOfFile(AArena.ExecBasePtr);
  CloseHandle(AArena.MappingHandle);
  {$elseif defined(Darwin)}
  vm_deallocate(mach_task_self, AArena.WriteAddr, AArena.Size);
  vm_deallocate(mach_task_self, AArena.ExecAddr, AArena.Size);
  {$elseif defined(Unix)}
  fpMunmap(AArena.WriteBasePtr, AArena.Size);
  fpMunmap(AArena.ExecBasePtr, AArena.Size);
  fpClose(AArena.Fd);
  {$endif}
end;

procedure TTopazExecutableMemoryManager.FreeDualTrampolinePage(
  var APage: TTopazTrampolinePage);
begin
  {$if defined(Windows)}
  UnmapViewOfFile(APage.WriteBasePtr);
  UnmapViewOfFile(APage.ExecBasePtr);
  CloseHandle(APage.MappingHandle);
  {$elseif defined(Darwin)}
  vm_deallocate(mach_task_self, APage.WriteAddr, TOPAZ_TRAMPOLINE_PAGE_SIZE);
  vm_deallocate(mach_task_self, APage.ExecAddr, TOPAZ_TRAMPOLINE_PAGE_SIZE);
  {$elseif defined(Unix)}
  fpMunmap(APage.WriteBasePtr, TOPAZ_TRAMPOLINE_PAGE_SIZE);
  fpMunmap(APage.ExecBasePtr, TOPAZ_TRAMPOLINE_PAGE_SIZE);
  fpClose(APage.Fd);
  {$endif}
end;

procedure TTopazExecutableMemoryManager.UpdateTrampolineAtomically(AWriteT,
  AExecT, AExecTarget: Pointer);
begin
  {$ifdef CPUX86_64}
  PByte(AWriteT)[0] := $FF;
  PByte(AWriteT)[1] := $25; // jmp qword ptr [rip + offset]
  PLongWord(PByte(AWriteT) + 2)^ := $00000000; // offset
  InterlockedExchange64(PPtrUInt(PByte(AWriteT) + 6)^, PtrUInt(AExecTarget));
  {$endif}

  {$ifdef CPUAARCH64}
  PLongWord(AWriteT)[0] := $58000050; // ldr x16, #8
  PLongWord(AWriteT)[1] := $D61F0200; // br x16
  InterlockedExchange(PPointer(PByte(AWriteT) + 8)^, AExecTarget);
  {$endif}

  FlushDualICache(AWriteT, AExecT, TOPAZ_MEMORY_ALIGNMENT);
end;

constructor TTopazExecutableMemoryManager.Create;
begin
  inherited Create;

  FTrampolinePages := nil;
  FAllCodeArenas := nil;
  FPendingFreeArenas := nil;

  New(FAllCodeArenas);
  AllocateDualArena(FAllCodeArenas^, TOPAZ_INITIAL_CODE_ARENA_SIZE);
  FCurrentCodeArena := FAllCodeArenas;

  New(FTrampolinePages);
  AllocateDualTrampolinePage(FTrampolinePages^);
end;

destructor TTopazExecutableMemoryManager.Destroy;
var
  TP: PTopazTrampolinePage;
  CA: PTopazCodeArena;
begin
  ReclaimDeadMemory;

  while FTrampolinePages <> nil do begin
    TP := FTrampolinePages^.Next;
    FreeDualTrampolinePage(FTrampolinePages^);
    Dispose(FTrampolinePages);
    FTrampolinePages := TP;
  end;

  while FAllCodeArenas <> nil do begin
    CA := FAllCodeArenas^.Next;
    FreeDualArena(FAllCodeArenas^);
    Dispose(FAllCodeArenas);
    FAllCodeArenas := CA;
  end;

  inherited Destroy;
end;

function TTopazExecutableMemoryManager.Add(ACode: TTopazJITCode; out
  AAddress: Pointer): Boolean;
var
  NeededSpace, HeaderSizeAligned, CodeSizeAligned: PtrUInt;
  HeaderRW: PTopazCodeHeader;
  CodeSpaceRW, CodeSpaceRX, ExecT, WriteT, SrcCode: Pointer;
  NewArena: PTopazCodeArena;
  NewPage: PTopazTrampolinePage;
  Arena: PTopazCodeArena;
  Offset: PtrUInt;
  I, Last: SizeInt;
begin
  Result := False;

  if Length(ACode) < 1 then
    exit;

  EnterCriticalSection(ExecMemoryLock);
  try

  SrcCode := @ACode[0];
  HeaderSizeAligned := (SizeOf(TTopazCodeHeader) + 15) and not 15;
  CodeSizeAligned := (Length(ACode) + 15) and not 15;
  NeededSpace := HeaderSizeAligned + CodeSizeAligned;

  Arena := nil;
  Offset := 0;
  for I := High(FFreeBlockArenas) downto 0 do begin
    HeaderRW := PTopazCodeHeader(PtrUInt(FFreeBlockArenas[I]^.WriteBasePtr) +
      FFreeBlockOffsets[I]);
    if ((HeaderRW^.Size + 15) and not 15) = CodeSizeAligned then begin
      Arena := FFreeBlockArenas[I];
      Offset := FFreeBlockOffsets[I];
      Last := High(FFreeBlockArenas);
      FFreeBlockArenas[I] := FFreeBlockArenas[Last];
      FFreeBlockOffsets[I] := FFreeBlockOffsets[Last];
      SetLength(FFreeBlockArenas, Last);
      SetLength(FFreeBlockOffsets, Last);
      break;
    end;
  end;

  if not Assigned(Arena) then begin
    if (FCurrentCodeArena^.Offset + NeededSpace) > FCurrentCodeArena^.Size then begin
      New(NewArena);
      AllocateDualArena(NewArena^, Max(NeededSpace, TOPAZ_INITIAL_CODE_ARENA_SIZE));
      NewArena^.Next := FAllCodeArenas;
      FAllCodeArenas := NewArena;
      FCurrentCodeArena := NewArena;
    end;
    Arena := FCurrentCodeArena;
    Offset := Arena^.Offset;
    Arena^.Offset := Offset + NeededSpace;
  end;

  if Length(FFreeTrampolineExec) > TOPAZ_TRAMPOLINE_QUARANTINE then begin
    WriteT := FFreeTrampolineWrite[0];
    ExecT := FFreeTrampolineExec[0];
    Delete(FFreeTrampolineWrite, 0, 1);
    Delete(FFreeTrampolineExec, 0, 1);
  end else begin
    if FTrampolinePages^.Count >= TOPAZ_TRAMPOLINES_PER_PAGE then begin
      New(NewPage);
      AllocateDualTrampolinePage(NewPage^);
      NewPage^.Next := FTrampolinePages;
      FTrampolinePages := NewPage;
    end;
    WriteT := Pointer(PtrUInt(FTrampolinePages^.WriteBasePtr) + (FTrampolinePages^.Count * 16));
    ExecT := Pointer(PtrUInt(FTrampolinePages^.ExecBasePtr) + (FTrampolinePages^.Count * 16));
    Inc(FTrampolinePages^.Count);
  end;

  HeaderRW := PTopazCodeHeader(PtrUInt(Arena^.WriteBasePtr) + Offset);
  HeaderRW^.Trampoline := ExecT;
  HeaderRW^.Size := Length(ACode);
  HeaderRW^.IsAlive := True;

  CodeSpaceRW := Pointer(PtrUInt(HeaderRW) + HeaderSizeAligned);
  CodeSpaceRX := Pointer(PtrUInt(Arena^.ExecBasePtr) + Offset + HeaderSizeAligned);

  Move(SrcCode^, CodeSpaceRW^, Length(ACode));
  FlushDualICache(CodeSpaceRW, CodeSpaceRX, Length(ACode));
  UpdateTrampolineAtomically(WriteT, ExecT, CodeSpaceRX);

  AAddress := ExecT;
  Result := True;
  finally
    LeaveCriticalSection(ExecMemoryLock);
  end;
end;

procedure TTopazExecutableMemoryManager.Remove(AExecPtr: Pointer;
  AReuse: Boolean);
var
  Offset, HeaderSizeAligned: PtrUInt;
  WriteT, ExecTarget: Pointer;
  HeaderRW: PTopazCodeHeader;
  CurrPage: PTopazTrampolinePage;
  CurrCA: PTopazCodeArena;
begin
  EnterCriticalSection(ExecMemoryLock);
  try
  HeaderSizeAligned := (SizeOf(TTopazCodeHeader) + 15) and not 15;
  CurrPage := FTrampolinePages;
  WriteT := nil;

  while CurrPage <> nil do begin
    if (PtrUInt(AExecPtr) >= PtrUInt(CurrPage^.ExecBasePtr)) and
      (PtrUInt(AExecPtr) < PtrUInt(CurrPage^.ExecBasePtr) + TOPAZ_TRAMPOLINE_PAGE_SIZE) then begin
        Offset := PtrUInt(AExecPtr) - PtrUInt(CurrPage^.ExecBasePtr);
        WriteT := Pointer(PtrUInt(CurrPage^.WriteBasePtr) + Offset);
        break;
      end;
    CurrPage := CurrPage^.Next;
  end;

  if WriteT = nil then
    exit;

  {$if defined(CPUX86_64) or defined(CPUAARCH64)}
  ExecTarget := PPointer(PByte(WriteT) + 6 {$ifdef CPUAARCH64}+ 2{$endif})^;
  {$else}
  ExecTarget := nil;
  {$endif}

  if (ExecTarget = Pointer(@DoCrashOnDeletedFunction)) or not Assigned(ExecTarget) then
    exit;

  CurrCA := FAllCodeArenas;
  while CurrCA <> nil do begin
    if (PtrUInt(ExecTarget) >= PtrUInt(CurrCA^.ExecBasePtr)) and
      (PtrUInt(ExecTarget) < PtrUInt(CurrCA^.ExecBasePtr) + CurrCA^.Size) then begin
        Offset := PtrUInt(ExecTarget) - PtrUInt(CurrCA^.ExecBasePtr);
        HeaderRW := PTopazCodeHeader(PtrUInt(CurrCA^.WriteBasePtr) + Offset - HeaderSizeAligned);
        HeaderRW^.IsAlive := False;
        if AReuse then begin
          Insert(CurrCA, FFreeBlockArenas, Length(FFreeBlockArenas));
          Insert(Offset - HeaderSizeAligned, FFreeBlockOffsets,
            Length(FFreeBlockOffsets));
        end;
        break;
      end;
    CurrCA := CurrCA^.Next;
  end;

  UpdateTrampolineAtomically(WriteT, AExecPtr, @DoCrashOnDeletedFunction);
  if AReuse then begin
    Insert(WriteT, FFreeTrampolineWrite, Length(FFreeTrampolineWrite));
    Insert(AExecPtr, FFreeTrampolineExec, Length(FFreeTrampolineExec));
  end;
  finally
    LeaveCriticalSection(ExecMemoryLock);
  end;
end;

procedure TTopazExecutableMemoryManager.Compact;
var
  OldArenasHead, CurrCA, NextCA, NewArena: PTopazCodeArena;
  TotalAliveSize, NewOffset, IteratorOffset, NeededSpace,
  HeaderSizeAligned, CodeSizeAligned: PtrUInt;
  HeaderRW, NewHeaderRW: PTopazCodeHeader;
  NewCodeSpaceRW, NewCodeSpaceRX, WriteT: Pointer;
  PageIterator: PTopazTrampolinePage;
begin
  HeaderSizeAligned := (SizeOf(TTopazCodeHeader) + 15) and not 15;
  OldArenasHead := FAllCodeArenas;
  TotalAliveSize := 0;
  FFreeBlockArenas := nil;
  FFreeBlockOffsets := nil;

  CurrCA := OldArenasHead;
  while CurrCA <> nil do begin
    IteratorOffset := 0;
    while IteratorOffset < CurrCA^.Offset do begin
      HeaderRW := PTopazCodeHeader(PtrUInt(CurrCA^.WriteBasePtr) + IteratorOffset);
      CodeSizeAligned := (HeaderRW^.Size + 15) and not 15;
      NeededSpace := HeaderSizeAligned + CodeSizeAligned;

      if HeaderRW^.IsAlive then
        Inc(TotalAliveSize, NeededSpace);

      Inc(IteratorOffset, NeededSpace);
    end;
    CurrCA := CurrCA^.Next;
  end;

  if TotalAliveSize = 0 then
    TotalAliveSize := TOPAZ_INITIAL_CODE_ARENA_SIZE;
  TotalAliveSize := (TotalAliveSize + 4095) and not 4095;

  New(NewArena);
  AllocateDualArena(NewArena^, TotalAliveSize);
  FAllCodeArenas := NewArena;
  FCurrentCodeArena := NewArena;
  NewOffset := 0;

  CurrCA := OldArenasHead;
  while CurrCA <> nil do begin
    IteratorOffset := 0;
    while IteratorOffset < CurrCA^.Offset do begin
      HeaderRW := PTopazCodeHeader(PtrUInt(CurrCA^.WriteBasePtr) + IteratorOffset);
      CodeSizeAligned := (HeaderRW^.Size + 15) and not 15;
      NeededSpace := HeaderSizeAligned + CodeSizeAligned;

      if HeaderRW^.IsAlive then begin
        NewHeaderRW := PTopazCodeHeader(PtrUInt(NewArena^.WriteBasePtr) + NewOffset);
        Move(HeaderRW^, NewHeaderRW^, NeededSpace);
        NewCodeSpaceRW := Pointer(PtrUInt(NewArena^.WriteBasePtr) + NewOffset + HeaderSizeAligned);
        NewCodeSpaceRX := Pointer(PtrUInt(NewArena^.ExecBasePtr) + NewOffset + HeaderSizeAligned);
        FlushDualICache(NewCodeSpaceRW, NewCodeSpaceRX, HeaderRW^.Size);
        PageIterator := FTrampolinePages;
        WriteT := nil;

        FlushICache(NewCodeSpaceRX, HeaderRW^.Size);

        while PageIterator <> nil do begin
          if (PtrUInt(HeaderRW^.Trampoline) >= PtrUInt(PageIterator^.ExecBasePtr)) and
             (PtrUInt(HeaderRW^.Trampoline) < PtrUInt(PageIterator^.ExecBasePtr) + TOPAZ_TRAMPOLINE_PAGE_SIZE) then begin
             WriteT := Pointer(PtrUInt(PageIterator^.WriteBasePtr) + (PtrUInt(HeaderRW^.Trampoline) - PtrUInt(PageIterator^.ExecBasePtr)));
             break;
          end;
          PageIterator := PageIterator^.Next;
        end;

        if WriteT <> nil then
          UpdateTrampolineAtomically(WriteT, HeaderRW^.Trampoline, NewCodeSpaceRX);

        Inc(NewOffset, NeededSpace);
      end;
      Inc(IteratorOffset, NeededSpace);
    end;
    CurrCA := CurrCA^.Next;
  end;
  NewArena^.Offset := NewOffset;

  CurrCA := OldArenasHead;
  while CurrCA <> nil do begin
    NextCA := CurrCA^.Next;
    CurrCA^.Next := FPendingFreeArenas;
    FPendingFreeArenas := CurrCA;
    CurrCA := NextCA;
  end;
end;

procedure TTopazExecutableMemoryManager.ReclaimDeadMemory;
var
  CA, NextCA: PTopazCodeArena;
begin
  CA := FPendingFreeArenas;

  while CA <> nil do begin
    NextCA := CA^.Next;
    FreeDualArena(CA^);
    Dispose(CA);
    CA := NextCA;
  end;

  FPendingFreeArenas := nil;
end;

initialization
  InitCriticalSection(ExecMemoryLock);

finalization
  if Assigned(MemMgr) then
    MemMgr.Free;
  DoneCriticalSection(ExecMemoryLock);

end.
