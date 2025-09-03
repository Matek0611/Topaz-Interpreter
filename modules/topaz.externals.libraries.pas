{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  External Library Manager
}

unit Topaz.Externals.Libraries;

{$mode objfpc}{$H+}

interface

uses
  {$ifdef Windows}
  Windows,
  {$endif}
  Classes, SysUtils, dynlibs, ctypes, Strings;

type

  { TTopazExternalLibraryManager }

  TTopazExternalLibraryManager = class
  private
    FLibs: array of record
      LHandle: TLibHandle;
      LName: UnicodeString;
    end;

    function GetLibHandle(AName: UnicodeString): TLibHandle;
  public
    constructor Create;
    destructor Destroy; override;

    function FindFunction(ALibrary, AFunc: UnicodeString): Pointer;
  end;

function ExternalLibraryManager: TTopazExternalLibraryManager;

implementation

uses Topaz.SourceUtils;

var
  XExternalLibraryManager: TTopazExternalLibraryManager = nil;

function ExternalLibraryManager: TTopazExternalLibraryManager;
begin
  if not Assigned(XExternalLibraryManager) then
    XExternalLibraryManager := TTopazExternalLibraryManager.Create;

  Result := XExternalLibraryManager;
end;

{ TTopazExternalLibraryManager }

function TTopazExternalLibraryManager.GetLibHandle(AName: UnicodeString):
  TLibHandle;
{$ifndef Windows}
var
  i: SizeInt;
{$endif}
begin
  {$ifdef Windows}
  Result := GetModuleHandleW(PWideChar(AName));
  {$else}
  Result := NilHandle;

  for i := Low(FLibs) to High(FLibs) do
    if UnicodeCompareStr(FLibs[i].LName, AName) = 0 then
      exit(FLibs[i].LHandle);
  {$endif}

  if Result = NilHandle then begin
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
end;

constructor TTopazExternalLibraryManager.Create;
begin
  inherited Create;

  FLibs := nil;
end;

destructor TTopazExternalLibraryManager.Destroy;
var
  i: SizeInt;
begin
  for i := Low(FLibs) to High(FLibs) do
    FreeLibrary(FLibs[i].LHandle);

  Finalize(FLibs);

  inherited Destroy;
end;

function TTopazExternalLibraryManager.FindFunction(ALibrary, AFunc:
  UnicodeString): Pointer;
var
  libh: TLibHandle;
  fname: AnsiString;
begin
  Result := nil;
  fname := AnsiString(AFunc);
  libh := GetLibHandle(ALibrary);

  if libh = NilHandle then
    exit;

  Result := GetProcedureAddress(libh, fname);
end;

finalization
  if Assigned(XExternalLibraryManager) then
    FreeAndNil(XExternalLibraryManager);

end.

