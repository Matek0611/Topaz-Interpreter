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
{$WARN 4055 off : Conversion between ordinals and pointers is not portable}
{$WARN 4105 off : Implicit string type conversion with potential data loss from "$1" to "$2"}
{$WARN 6058 off : Call to subroutine "$1" marked as inline is not inlined}

interface

uses
  Classes, SysUtils, Math,
  Topaz.SourceUtils, Topaz.FastContainers, Topaz.ErrorCodes, Topaz.ByteCode.Types,
  Topaz.Parser.Common, Topaz.Parser.Expressions, Topaz.Parser.Statements;

type

  { TTopazExecutableMemory }

  TTopazExecutableMemory = class
  private
    FAddress: Pointer;
    FCode: TTopazJITCode;
    FSize: SizeUInt;
    FProtected: Boolean;
  public
    constructor Create(ACode: TTopazJITCode);
    destructor Destroy; override;

    function Valid: Boolean;
    function Protect: Boolean;

    procedure AddCode(ACode: TTopazJITCode);
    procedure UpdateCode;

    function FreeSpace: SizeInt; inline;

    property Code: TTopazJITCode read FCode;
    property Address: Pointer read FAddress;
    property Size: SizeUInt read FSize;
  end;

  TTopazExecutableMemoryBlocks = class(specialize TTopazObjectList<TTopazExecutableMemory>);

  { TTopazExecutableMemoryManager }

  TTopazExecutableMemoryManager = class
  private
    FMemoryBlocks: TTopazExecutableMemoryBlocks;
    FAvailableIndex: SizeInt;
  public
    constructor Create;
    destructor Destroy; override;

    function Add(ACode: TTopazJITCode; out AAddress: Pointer): Boolean;
  end;

const
  TOPAZ_SUPPORTED_NATIVE_TYPES = [okByte..okWideChar, okEnum];
  TOPAZ_NATIVE_MAX_FUNC_ARGS = High(Byte);
  TOPAZ_MEMORY_ALIGNMENT = 16;
  TOPAZ_MAX_CALL_DEPTH = 3000;

  procedure EmitMachineCode(AVM: TTopazVirtualMachineBase;
    AStatement: TTopazFuncDeclStatement; out ACompiledCode: TTopazJITCode);

  function IsTypeSupportedNatively(const AType: TTopazObjectKind): Boolean; inline;
  function IsTypeUnsupportedNatively(const AType: TTopazObjectKind): Boolean; inline;

  function ExecutableMemoryManager: TTopazExecutableMemoryManager; inline;

implementation

uses
{$ifdef Windows}
  Windows;
{$else}
  BaseUnix, Unix, UnixType;

const
  _SC_PAGESIZE = 30;

function sysconf(i: cint): clong; cdecl; external name 'sysconf';

{$endif}

type

  { TTopazNativeBaseEmitter }

  TTopazNativeBaseEmitter = class
  private
    FVM: TTopazVirtualMachineBase;
  protected
    FOutput: TTopazJITCode;
  public
    constructor Create(AVM: TTopazVirtualMachineBase); virtual;

    function Emit(AStatement: TTopazFuncDeclStatement): TTopazJITCode; virtual;

    property VM: TTopazVirtualMachineBase read FVM;
  end;

  { TTopazNativeBaseEmitter }

  constructor TTopazNativeBaseEmitter.Create(AVM: TTopazVirtualMachineBase);
  begin
    inherited Create;

    FVM := AVM;
    FOutput := nil;
  end;

  function TTopazNativeBaseEmitter.Emit(AStatement: TTopazFuncDeclStatement
    ): TTopazJITCode;
  begin
    Result := nil;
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

procedure EmitMachineCode(AVM: TTopazVirtualMachineBase;
  AStatement: TTopazFuncDeclStatement; out ACompiledCode: TTopazJITCode);
var
  emitter: TTopazNativeEmitter;
begin
  ACompiledCode := nil;

  if not Assigned(AVM) or not Assigned(AStatement) then
    exit;

  emitter := TTopazNativeEmitter.Create(AVM);
  try
    ACompiledCode := emitter.Emit(AStatement);
  finally
    emitter.Free;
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

{ TTopazExecutableMemory }

constructor TTopazExecutableMemory.Create(ACode: TTopazJITCode);

  function GetPageSize: SizeUInt;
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

  function GetMemorySize: SizeUInt;
  var
    psize: SizeUInt;
  begin
    psize := GetPageSize;
    Result := (Length(ACode) + psize - 1) and not (psize - 1);
  end;

begin
  FCode := ACode;
  FAddress := nil;
  FSize := GetMemorySize;
  FProtected := false;

  FAddress :=
    {$ifdef Windows}
      VirtualAlloc(nil, FSize, MEM_COMMIT or MEM_RESERVE, PAGE_READWRITE);
    {$else}
      FpMmap(nil, Size, PROT_READ or PROT_WRITE, MAP_PRIVATE or MAP_ANONYMOUS, -1, 0);

      if FAddress = MAP_FAILED then
        FAddress := nil;
    {$endif}

  UpdateCode;
end;

destructor TTopazExecutableMemory.Destroy;

  function TryFree: Boolean;
  begin
    Result :=
      {$ifdef Windows}
        VirtualFree(FAddress, 0, MEM_RELEASE);
      {$else}
        FpMunmap(FAddress, FSize) = 0;
      {$endif}
  end;

begin
  if Valid and not TryFree then
    raise ETopazRuntimeError.Create(recVirtualMemory, []);

  inherited Destroy;
end;

function TTopazExecutableMemory.Valid: Boolean;
begin
  Result := Assigned(FAddress) and (FSize > 0);
end;

function TTopazExecutableMemory.Protect: Boolean;
{$ifdef Windows}
var
  OldProtect: Cardinal = 0;
{$endif}
begin
  if FProtected then
    exit(True);
  if not Valid then
    exit(False);

  Result :=
    {$ifdef Windows}
      VirtualProtect(FAddress, Length(FCode), PAGE_EXECUTE_READWRITE, OldProtect);
    {$else}
      FpMProtect(FAddress, Length(FCode), PROT_READ or PROT_WRITE or PROT_EXEC) = 0;
    {$endif}

  FProtected := Result;
end;

procedure TTopazExecutableMemory.AddCode(ACode: TTopazJITCode);
begin
  FCode := Concat(FCode, ACode);
  UpdateCode;
end;

procedure TTopazExecutableMemory.UpdateCode;
begin
  if not Valid then
    exit;

  Move(FCode, FAddress^, Length(FCode));
end;

function TTopazExecutableMemory.FreeSpace: SizeInt;
begin
  Result := FSize - Length(FCode);
end;

{ TTopazExecutableMemoryManager }

constructor TTopazExecutableMemoryManager.Create;
begin
  inherited Create;

  FMemoryBlocks := TTopazExecutableMemoryBlocks.Create;
  FAvailableIndex := 0;
end;

destructor TTopazExecutableMemoryManager.Destroy;
begin
  FMemoryBlocks.Free;

  inherited Destroy;
end;

function TTopazExecutableMemoryManager.Add(ACode: TTopazJITCode; out
  AAddress: Pointer): Boolean;
begin
  Result := False;


end;

finalization
  if Assigned(MemMgr) then
    FreeAndNil(MemMgr);

end.

