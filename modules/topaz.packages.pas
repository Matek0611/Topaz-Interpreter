{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Package Management
}

unit Topaz.Packages;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, Math, Topaz.SourceUtils, Topaz.ErrorCodes, Topaz.Lexer,
  Topaz.NativesAPI, Topaz.FastContainers;

type

  TTopazPackageDependencyRequirement = (
    drOlder, drOlderEqual, drEqual, drNewer, drNewerEqual, drNotEqual
  );

  { TTopazPackageDependency }

  TTopazPackageDependency = record
  public
    Name, Version: TTopazSourceString;
    Requirement: TTopazPackageDependencyRequirement;
  public
    constructor Create(AName: TTopazSourceString; AVersion: TTopazSourceString = '';
      ARequirement: TTopazPackageDependencyRequirement = drEqual);

    class operator =(A, B: TTopazPackageDependency): Boolean;
  end;

  TTopazPackageDependencies = specialize TTopazArrayWrapper<TTopazPackageDependency>;

  { TTopazPackageCompatibility }

  TTopazPackageCompatibility = record
  public
    Major, Minor: UInt32;
    Requirement: TTopazPackageDependencyRequirement;
  public
    constructor Create(AMajor, AMinor: UInt32;
      ARequirement: TTopazPackageDependencyRequirement = drNewerEqual);
  end;

  { TTopazPackage }

  TTopazPackage = class
  private
    FAuthors: TTopazStringPairs;
    FCategory: TTopazSourceString;
    FCompatibility: TTopazPackageCompatibility;
    FContains: TTopazStringArrayWrapper;
    FDescription: TTopazSourceString;
    FKeywords: TTopazStringArrayWrapper;
    FName: TTopazSourceString;
    FReadme: TTopazSourceString;
    FRequires: TTopazPackageDependencies;
    FVersion: TTopazSourceString;
  public
    constructor Create(AName: TTopazSourceString);

    function IsSmaller(const A: TTopazPackage; const AParams: array of Pointer): Boolean;

    property Name: TTopazSourceString read FName write FName;
    property Version: TTopazSourceString read FVersion write FVersion;
    property Compatibility: TTopazPackageCompatibility read FCompatibility write FCompatibility;
    property Authors: TTopazStringPairs read FAuthors;
    property Description: TTopazSourceString read FDescription write FDescription;
    property Readme: TTopazSourceString read FReadme write FReadme;
    property Category: TTopazSourceString read FCategory write FCategory;
    property Keywords: TTopazStringArrayWrapper read FKeywords;
    property Requires: TTopazPackageDependencies read FRequires;
    property Contains: TTopazStringArrayWrapper read FContains;
  end;

  { TTopazPackages }

  TTopazPackages = class(specialize TTopazObjectList<TTopazPackage>)
  public
    procedure DeleteAt(AIndex: SizeInt); inline;
    procedure Sort; inline; overload;
  end;

  { TTopazInternalPackageManager }

  TTopazInternalPackageManager = class
  private
    FPath: TTopazSourceString;
    FPackages: TTopazPackages;
  protected
    function FindPackage(AName: TTopazSourceString; out APackage: TTopazPackage): SizeInt;
  public
    constructor Create;
    destructor Destroy; override;

    procedure AddPackage(APackage: TTopazPackage);
    procedure RemovePackage(AName: TTopazSourceString);
    function GetPackage(AName: TTopazSourceString; out APackage: TTopazPackage): Boolean;
    function LoadPackage(AFileName: TTopazSourceString): Boolean;
    procedure UpdatePackages;

    property Path: TTopazSourceString read FPath write FPath;
  end;

implementation

{ TTopazPackageDependency }

constructor TTopazPackageDependency.Create(AName: TTopazSourceString;
  AVersion: TTopazSourceString; ARequirement: TTopazPackageDependencyRequirement
  );
begin
  Name := TopazLowerCase(AName);
  Version := AVersion;
  Requirement := ARequirement;
end;

class operator TTopazPackageDependency.=(A, B: TTopazPackageDependency
  ): Boolean;
begin
  Result := (A.Name = B.Name) and (A.Version = B.Version) and (A.Requirement = B.Requirement);
end;

{ TTopazPackageCompatibility }

constructor TTopazPackageCompatibility.Create(AMajor, AMinor: UInt32;
  ARequirement: TTopazPackageDependencyRequirement);
begin
  Major := AMajor;
  Minor := AMinor;
  Requirement := ARequirement;
end;

{ TTopazPackage }

constructor TTopazPackage.Create(AName: TTopazSourceString);
begin
  inherited Create;

  FName := TopazLowerCase(AName);

  FVersion := '0';
  FCompatibility := TTopazPackageCompatibility.Create(TOPAZ_MAJOR, TOPAZ_MINOR, drNewerEqual);
  FAuthors.Reset;
  FDescription := '';
  FReadme := '';
  FCategory := '';
  FKeywords.Reset;
  FRequires.Reset;
  FContains.Reset;
end;

function TTopazPackage.IsSmaller(const A: TTopazPackage;
  const AParams: array of Pointer): Boolean;
begin
  Result := FName < A.FName;
end;

{ TTopazPackages }

procedure TTopazPackages.DeleteAt(AIndex: SizeInt);
begin
  if (AIndex < 0) or (AIndex >= Count) then exit;

  Delete(FArray, AIndex, 1);
end;

procedure TTopazPackages.Sort;
begin
  TTopazArraySorter.specialize Sort<TTopazPackage>(FArray, []);
end;

{ TTopazInternalPackageManager }

function TTopazInternalPackageManager.FindPackage(AName: TTopazSourceString;
  out APackage: TTopazPackage): SizeInt;
var
  l, r, s, c: SizeInt;
begin
  Result := -1;
  APackage := nil;
  l := 0;
  r := FPackages.Size - 1;

  while l <= r do begin
    s := Floor64((l + r) / 2);
    c := UnicodeCompareText(FPackages[s].FName, AName);

    if c = 0 then begin
      APackage := FPackages[s];
      exit(s);
    end else if c > 0 then
      r := s - 1
    else l := s + 1;
  end;
end;

constructor TTopazInternalPackageManager.Create;
begin
  inherited Create;

  FPath := TOPAZ_DEFAULT_PACKAGES_PATH;

  FPackages := TTopazPackages.Create;
end;

destructor TTopazInternalPackageManager.Destroy;
begin
  FPackages.Free;

  inherited Destroy;
end;

procedure TTopazInternalPackageManager.AddPackage(APackage: TTopazPackage);
var
  pkg: TTopazPackage;
begin
  if not Assigned(APackage) or GetPackage(APackage.Name, pkg) then exit;

  FPackages.Add(APackage);
  FPackages.Sort;
end;

procedure TTopazInternalPackageManager.RemovePackage(AName: TTopazSourceString);
var
  pkg: TTopazPackage;
begin
  FPackages.DeleteAt(FindPackage(AName, pkg));
end;

function TTopazInternalPackageManager.GetPackage(AName: TTopazSourceString; out
  APackage: TTopazPackage): Boolean;
begin
  Result := FindPackage(AName, APackage) > -1;
end;

function TTopazInternalPackageManager.LoadPackage(AFileName: TTopazSourceString
  ): Boolean;
var
  ss: TStringStream;
begin
  Result := FileExists(AFileName);

  if not Result then exit;

  try
    ss := TStringStream.Create('');
    try

    finally
      ss.Free;
    end;


  except
    exit(false);
  end;


end;

procedure TTopazInternalPackageManager.UpdatePackages;
begin

end;

end.

