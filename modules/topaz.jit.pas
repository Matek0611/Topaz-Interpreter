{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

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
  Topaz.Parser.Common, Topaz.Parser.Expressions, Topaz.Parser.Statements;

type

  TTopazGPUKernelSourceTarget = (gkstHLSL, gkstMetal, gkstVulkanGLSL);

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

    procedure AllocateDualArena(var AArena: TTopazCodeArena; ASize: PtrUInt);
    procedure AllocateDualTrampolinePage(var APage: TTopazTrampolinePage);
    procedure FreeDualArena(var AArena: TTopazCodeArena);
    procedure FreeDualTrampolinePage(var APage: TTopazTrampolinePage);
    procedure UpdateTrampolineAtomically(AWriteT, AExecT, AExecTarget: Pointer);
  public
    constructor Create;
    destructor Destroy; override;

    function Add(ACode: TTopazJITCode; out AAddress: Pointer): Boolean;
    procedure Remove(AExecPtr: Pointer);

    procedure Compact;
    procedure ReclaimDeadMemory;
  end;

const
  TOPAZ_SUPPORTED_NATIVE_TYPES = [okByte..okWideChar, okEnum];
  TOPAZ_NATIVE_ERROR_DIVIDE_BY_ZERO = 1;
  TOPAZ_NATIVE_ERROR_RANGE = 2;
  TOPAZ_NATIVE_ERROR_INVALID_OPERATION = 3;
  TOPAZ_NATIVE_MAX_FUNC_ARGS = High(Byte);
  TOPAZ_MEMORY_ALIGNMENT = 16;
  TOPAZ_MAX_CALL_DEPTH = 3000;
  TOPAZ_TRAMPOLINES_PER_PAGE = 512;
  TOPAZ_TRAMPOLINE_PAGE_SIZE = TOPAZ_TRAMPOLINES_PER_PAGE * 16;
  TOPAZ_INITIAL_CODE_ARENA_SIZE = 256 * 1024;

  function GetSystemPageSize: SizeUInt;
  procedure DebugBreak;

  procedure EmitMachineCode(AVM: TTopazVirtualMachineBase; AEmitter: TObject;
    AModuleID: UInt32; AStatement: TTopazFuncDeclStatement;
    out ACompiledCode: TTopazJITCode; out AListing: UnicodeString);
  function GenerateGPUKernelSource(AVM: TTopazVirtualMachineBase;
    AEmitter: TObject; AModuleID: UInt32; AStatement: TTopazFuncDeclStatement;
    ATarget: TTopazGPUKernelSourceTarget; AThreadGroupX, AThreadGroupY,
    AThreadGroupZ: Byte; out AUsesGlobalThreadIndex: Boolean): UnicodeString;

  procedure ResetNativeRuntimeError;
  function ConsumeNativeRuntimeError: Integer;
  function NativeIntegerDivide(ALeft, ARight: Int64): Int64; cdecl;
  function NativeIntegerModulo(ALeft, ARight: Int64): Int64; cdecl;
  function NativeIntegerPower(ALeft, ARight: Int64): Int64; cdecl;
  function NativeShiftLeft32(ALeft, ACount: Int64): Int64; cdecl;
  function NativeShiftRight32(ALeft, ACount: Int64): Int64; cdecl;
  function NativeShiftLeft64(ALeft, ACount: Int64): Int64; cdecl;
  function NativeShiftRight64(ALeft, ACount: Int64): Int64; cdecl;
  function NativeFloatModulo(ALeft, ARight: Double): Double; cdecl;
  function NativeFloatPower(ALeft, ARight: Double): Double; cdecl;

  function IsTypeSupportedNatively(const AType: TTopazObjectKind): Boolean; inline;
  function IsTypeUnsupportedNatively(const AType: TTopazObjectKind): Boolean; inline;

  function ExecutableMemoryManager: TTopazExecutableMemoryManager; inline;

implementation

uses
  Topaz.Externals.Calls, Topaz.ByteCode.Emitter,
{$ifdef Windows}
  Windows;
{$else}
  BaseUnix, Unix, UnixType;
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
{$i inc/topaz.jit.reflection.inc}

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
  Result := Int32(UInt32(ALeft) shr ACount);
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
          secCustom, ['Native instruction requires interpreter runtime services.']);

    Emitter := TTopazNativeEmitter.Create(AVM);
    try
      if not Emitter.Emit(Context) then
        raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
          secCustom, ['Native code generation is not implemented for this architecture.']);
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

function ExecutableMemoryManager: TTopazExecutableMemoryManager;
begin
  if not Assigned(MemMgr) then
    MemMgr := TTopazExecutableMemoryManager.Create;

  Result := MemMgr;
end;

procedure DoRaiseExecMemoryError(AReason: UnicodeString);
begin
  raise ETopazRuntimeError.Create(recExecMemory, [AReason]);
end;

procedure DoCrashOnDeletedFunction; cdecl;
begin
  DoRaiseExecMemoryError('Attempt to call a removed function.');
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
begin
  Result := False;

  if Length(ACode) < 1 then
    exit;

  SrcCode := @ACode[0];
  HeaderSizeAligned := (SizeOf(TTopazCodeHeader) + 15) and not 15;
  CodeSizeAligned := (Length(ACode) + 15) and not 15;
  NeededSpace := HeaderSizeAligned + CodeSizeAligned;

  if (FCurrentCodeArena^.Offset + NeededSpace) > FCurrentCodeArena^.Size then begin
    New(NewArena);
    AllocateDualArena(NewArena^, TOPAZ_INITIAL_CODE_ARENA_SIZE);
    NewArena^.Next := FAllCodeArenas;
    FAllCodeArenas := NewArena;
    FCurrentCodeArena := NewArena;
  end;

  if FTrampolinePages^.Count >= TOPAZ_TRAMPOLINES_PER_PAGE then begin
    New(NewPage);
    AllocateDualTrampolinePage(NewPage^);
    NewPage^.Next := FTrampolinePages;
    FTrampolinePages := NewPage;
  end;

  WriteT := Pointer(PtrUInt(FTrampolinePages^.WriteBasePtr) + (FTrampolinePages^.Count * 16));
  ExecT := Pointer(PtrUInt(FTrampolinePages^.ExecBasePtr) + (FTrampolinePages^.Count * 16));
  Inc(FTrampolinePages^.Count);

  HeaderRW := PTopazCodeHeader(PtrUInt(FCurrentCodeArena^.WriteBasePtr) + FCurrentCodeArena^.Offset);
  HeaderRW^.Trampoline := ExecT;
  HeaderRW^.Size := Length(ACode);
  HeaderRW^.IsAlive := True;

  CodeSpaceRW := Pointer(PtrUInt(HeaderRW) + HeaderSizeAligned);
  CodeSpaceRX := Pointer(PtrUInt(FCurrentCodeArena^.ExecBasePtr) + FCurrentCodeArena^.Offset + HeaderSizeAligned);

  Move(SrcCode^, CodeSpaceRW^, Length(ACode));
  FlushDualICache(CodeSpaceRW, CodeSpaceRX, Length(ACode));
  UpdateTrampolineAtomically(WriteT, ExecT, CodeSpaceRX);
  FCurrentCodeArena^.Offset := FCurrentCodeArena^.Offset + NeededSpace;

  AAddress := ExecT;
  Result := True;
end;

procedure TTopazExecutableMemoryManager.Remove(AExecPtr: Pointer);
var
  Offset, HeaderSizeAligned: PtrUInt;
  WriteT, ExecTarget: Pointer;
  HeaderRW: PTopazCodeHeader;
  CurrPage: PTopazTrampolinePage;
  CurrCA: PTopazCodeArena;
begin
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
        break;
      end;
    CurrCA := CurrCA^.Next;
  end;

  UpdateTrampolineAtomically(WriteT, AExecPtr, @DoCrashOnDeletedFunction);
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

finalization
  if Assigned(MemMgr) then
    MemMgr.Free;

end.
