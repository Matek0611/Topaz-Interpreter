{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Inbuilt Topaz JIT Compiler Features

  * Currently for Windows/Linux/macOS 64-bit.
}

unit Topaz.JIT;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils,
  Topaz.SourceUtils, Topaz.ErrorCodes;

type

  { TTopazExecutableMemory }

  TTopazExecutableMemory = class
  private
    FAddress: Pointer;
    FCode: TTopazJITCode;
    FSize: SizeUInt;
  public
    constructor Create(ACode: TTopazJITCode);
    destructor Destroy; override;

    function Valid: Boolean;
    function Protect: Boolean;
    procedure UpdateCode;

    property Code: TTopazJITCode read FCode;
    property Address: Pointer read FAddress;
    property Size: SizeUInt read FSize;
  end;

implementation

uses
{$ifdef Windows}
  Windows;
{$else}
  BaseUnix, Unix, UnixType;
{$endif}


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
  if not Valid then
    exit;

  Result :=
    {$ifdef Windows}
      VirtualProtect(FAddress, Length(FCode), PAGE_EXECUTE_READWRITE, OldProtect);
    {$else}
      FpMProtect(FAddress, Length(FCode), PROT_READ or PROT_WRITE or PROT_EXEC) = 0;
    {$endif}
end;

procedure TTopazExecutableMemory.UpdateCode;
begin
  if not Valid then
    exit;

  Move(FCode, FAddress^, Length(FCode));
end;

end.

