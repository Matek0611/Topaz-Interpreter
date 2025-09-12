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
  Topaz.SourceUtils, Topaz.ErrorCodes, Topaz.ByteCode.Types, Topaz.Parser.Common,
  Topaz.Parser.Expressions, Topaz.Parser.Statements;

type

  { TTopazExecutableMemory }

  TTopazExecutableMemory = class
  private
    FAddress: Pointer;
    FCode: TTopazJITCode;
    FSize: SizeUInt;
    FMemory: TByteArray;
    FProtected: Boolean;
  public
    constructor Create(ACode: TTopazJITCode; AMemory: TByteArray);
    destructor Destroy; override;

    function Valid: Boolean;
    function Protect: Boolean;
    procedure UpdateCode;

    property Code: TTopazJITCode read FCode;
    property Address: Pointer read FAddress;
    property Size: SizeUInt read FSize;
  end;

  { TTopazNativeEmitterLocal }

  TTopazNativeEmitterLocal = packed record
  public
    BaseOffset: SizeInt;
    TypeSize: SizeInt;
    Count: SizeInt;
    IsFloat: Boolean;
  public
    constructor Create(ABaseOffset, ATypeSize, ACount: SizeInt; AIsFloat: Boolean);

    function ReservedSpace: SizeInt;
  end;

const
  TOPAZ_SUPPORTED_NATIVE_TYPES = [okByte..okWideChar, okEnum];
  TOPAZ_NATIVE_MAX_FUNC_ARGS = High(Byte);
  TOPAZ_STACK_ALIGNMENT = 16;
  TOPAZ_MAX_CALL_DEPTH = 3000;

  procedure EmitMachineCode(AVM: TTopazVirtualMachineBase;
    AStatement: TTopazFuncDeclStatement; out ACompiledCode: TTopazJITCode);

  function IsTypeSupportedNatively(const AType: TTopazObjectKind): Boolean;
  function IsTypeUnsupportedNatively(const AType: TTopazObjectKind): Boolean;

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

{ TTopazExecutableMemory }

constructor TTopazExecutableMemory.Create(ACode: TTopazJITCode;
  AMemory: TByteArray);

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
  FMemory := AMemory;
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
    exit(true);
  if not Valid then
    exit(false);

  Result :=
    {$ifdef Windows}
      VirtualProtect(FAddress, Length(FCode), PAGE_EXECUTE_READWRITE, OldProtect);
    {$else}
      FpMProtect(FAddress, Length(FCode), PROT_READ or PROT_WRITE or PROT_EXEC) = 0;
    {$endif}

  FProtected := Result;
end;

procedure TTopazExecutableMemory.UpdateCode;
begin
  if not Valid then
    exit;

  Move(FCode, FAddress^, Length(FCode));
end;

{ TTopazNativeEmitterLocal }

constructor TTopazNativeEmitterLocal.Create(ABaseOffset, ATypeSize, ACount: SizeInt;
  AIsFloat: Boolean);
begin
  BaseOffset := ABaseOffset;
  TypeSize := ATypeSize;
  Count := ACount;
  IsFloat := AIsFloat;
end;

function TTopazNativeEmitterLocal.ReservedSpace: SizeInt;
begin
  Result := TypeSize * Count;
end;

end.

