{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  External Library Manager
}

unit Topaz.Externals.Libraries;

{$mode objfpc}{$H+}

interface

uses
  {$ifdef Windows}
  Windows,
  {$endif}
  Classes, SysUtils, dynlibs, ctypes, Strings, Topaz.ErrorMessages;

type

  { TTopazExternalLibraryManager }

  TTopazExternalLibraryManager = class
  private
    FLibs: array of record
      LHandle: TLibHandle;
      LName: UnicodeString;
    end;
    FLock: TRTLCriticalSection;
    FVMCount: SizeInt;

    function GetLibHandle(AName: UnicodeString): TLibHandle;
  public
    constructor Create;
    destructor Destroy; override;

    procedure RegisterVM;
    procedure UnregisterVM;
    function ReleaseLibraries: Boolean;
    function FindFunction(ALibrary, AFunc: UnicodeString): Pointer;
  end;

function ExternalLibraryManager: TTopazExternalLibraryManager;
function ReleaseExternalLibraries: Boolean;

implementation

uses Topaz.SourceUtils;

var
  XExternalLibraryManager: TTopazExternalLibraryManager = nil;
  XExternalLibraryManagerLock: TRTLCriticalSection;

function ExternalLibraryManager: TTopazExternalLibraryManager;
begin
  EnterCriticalSection(XExternalLibraryManagerLock);
  try
    if not Assigned(XExternalLibraryManager) then
      XExternalLibraryManager := TTopazExternalLibraryManager.Create;
    Result := XExternalLibraryManager;
  finally
    LeaveCriticalSection(XExternalLibraryManagerLock);
  end;
end;

function ReleaseExternalLibraries: Boolean;
begin
  Result := ExternalLibraryManager.ReleaseLibraries;
end;

{ TTopazExternalLibraryManager }

function TTopazExternalLibraryManager.GetLibHandle(AName: UnicodeString):
  TLibHandle;
var
  i: SizeInt;
begin
  Result := NilHandle;

  for i := Low(FLibs) to High(FLibs) do begin
    {$ifdef Windows}
    if UnicodeCompareText(FLibs[i].LName, AName) = 0 then
    {$else}
    if UnicodeCompareStr(FLibs[i].LName, AName) = 0 then
    {$endif}
      exit(FLibs[i].LHandle);

    if not UnicodeEnds(AName, ['.' + SharedSuffix]) then begin
      {$ifdef Windows}
      if UnicodeCompareText(FLibs[i].LName,
        AName + '.' + SharedSuffix) = 0 then
      {$else}
      if UnicodeCompareStr(FLibs[i].LName,
        AName + '.' + SharedSuffix) = 0 then
      {$endif}
        exit(FLibs[i].LHandle);
    end;
  end;

  Result := SafeLoadLibrary(AName);

  if (Result = NilHandle) and not UnicodeEnds(AName, ['.' + SharedSuffix]) then begin
    AName += '.' + SharedSuffix;
    Result := SafeLoadLibrary(AName);
  end;

  if Result = NilHandle then
    exit;

  SetLength(FLibs, Length(FLibs) + 1);
  with FLibs[High(FLibs)] do begin
    LHandle := Result;
    LName := AName;
  end;
end;

constructor TTopazExternalLibraryManager.Create;
begin
  inherited Create;

  FLibs := nil;
  FVMCount := 0;
  InitCriticalSection(FLock);
end;

destructor TTopazExternalLibraryManager.Destroy;
begin
  Finalize(FLibs);
  DoneCriticalSection(FLock);

  inherited Destroy;
end;

procedure TTopazExternalLibraryManager.RegisterVM;
begin
  EnterCriticalSection(FLock);
  try
    Inc(FVMCount);
  finally
    LeaveCriticalSection(FLock);
  end;
end;

procedure TTopazExternalLibraryManager.UnregisterVM;
begin
  EnterCriticalSection(FLock);
  try
    if FVMCount <= 0 then
      raise Exception.Create(
          TopazMessage(tmExternalLibraryManagerVMReferenceCountUnderflow));

    Dec(FVMCount);
  finally
    LeaveCriticalSection(FLock);
  end;
end;

function TTopazExternalLibraryManager.ReleaseLibraries: Boolean;
type
  TLibHandles = array of TLibHandle;
var
  Handles: TLibHandles;
  i: SizeInt;
begin
  Handles := nil;

  EnterCriticalSection(FLock);
  try
    Result := FVMCount = 0;
    if not Result then
      exit;

    SetLength(Handles, Length(FLibs));
    for i := Low(FLibs) to High(FLibs) do
      Handles[i] := FLibs[i].LHandle;
    FLibs := nil;
  finally
    LeaveCriticalSection(FLock);
  end;

  for i := Low(Handles) to High(Handles) do
    if Handles[i] <> NilHandle then
      UnloadLibrary(Handles[i]);
end;

function TTopazExternalLibraryManager.FindFunction(ALibrary, AFunc:
  UnicodeString): Pointer;
var
  libh: TLibHandle;
  fname: AnsiString;
begin
  Result := nil;
  fname := AnsiString(AFunc);
  EnterCriticalSection(FLock);
  try
    libh := GetLibHandle(ALibrary);

    if libh = NilHandle then
      exit;

    Result := GetProcedureAddress(libh, fname);
  finally
    LeaveCriticalSection(FLock);
  end;
end;

initialization
  InitCriticalSection(XExternalLibraryManagerLock);

finalization
  EnterCriticalSection(XExternalLibraryManagerLock);
  try
    FreeAndNil(XExternalLibraryManager);
  finally
    LeaveCriticalSection(XExternalLibraryManagerLock);
    DoneCriticalSection(XExternalLibraryManagerLock);
  end;

end.
