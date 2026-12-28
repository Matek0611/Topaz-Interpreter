{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Package Management
}

unit Topaz.Packages;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

{$WARN 6058 off : Call to subroutine "$1" marked as inline is not inlined}

interface

uses
  Classes, SysUtils, Math,
  Topaz.SourceUtils, Topaz.FastContainers;

type

  TTopazPackageRequirement = (
    drOlder, drOlderEqual, drEqual, drNewer, drNewerEqual, drNotEqual
  );

  { TTopazPackageCompatibility }

  TTopazPackageCompatibility = record
  public
    Major, Minor: UInt32;
    Requirement: TTopazPackageRequirement;
  public
    constructor Create(AMajor, AMinor: UInt32;
      ARequirement: TTopazPackageRequirement = drNewerEqual);

    function IsCompatibileWith(AMajor, AMinor: UInt32): Boolean;
  end;

  { TTopazPackageVersion }

  TTopazPackageVersion = record
  public
    Major, Minor, Revision: UInt32;
    Build: UInt64;
  public
    constructor Create(AText: AnsiString);

    procedure Reset;
    function Change(AText: AnsiString): Boolean;
    function Compare(constref AVersion: TTopazPackageVersion): TValueRelationship;
    function ToString: UnicodeString;

    class operator =(A, B: TTopazPackageVersion): Boolean;
  end;

  { TTopazPackageDependency }

  TTopazPackageDependency = record
  public
    Name: TTopazSourceString;
    Version: TTopazPackageVersion;
    Requirement: TTopazPackageRequirement;
  public
    constructor Create(AName: TTopazSourceString; AVersion: TTopazPackageVersion;
      ARequirement: TTopazPackageRequirement = drEqual);

    class operator =(A, B: TTopazPackageDependency): Boolean;

    procedure Reset;
  end;

  TTopazPackageDependencies = specialize TTopazArrayWrapper<TTopazPackageDependency>;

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
    FPath: TTopazSourceString;
    FReadme: TTopazSourceString;
    FRequires: TTopazPackageDependencies;
    FVersion: TTopazPackageVersion;

    function UStrIsSmaller(const A, B: UnicodeString; const AParams: array of Pointer): Boolean;
  public
    constructor Create(AName, APath: TTopazSourceString);

    function IsSmaller(const A: TTopazPackage; const AParams: array of Pointer): Boolean;
    function GetFullPath(ARelative: UnicodeString): UnicodeString;

    class procedure SortAndRemoveDuplicates(var AArray: TTopazStringArrayWrapper);
    class function Load(AFileName, ASourceCode: UnicodeString; out APackage: TTopazPackage): Boolean;

    property Path: TTopazSourceString read FPath;
    property Name: TTopazSourceString read FName;
    property Version: TTopazPackageVersion read FVersion write FVersion;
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

  TTopazArchiveResult = (arOk, arUnreadable, arUnsafe);

  { TTopazInternalPackageManager }

  TTopazInternalPackageManager = class
  private
    FPath: TTopazSourceString;
    FPackages: TTopazPackages;
    FSetRoots: array of TTopazSourceString;
  protected
    function LocatePackage(AName: TTopazSourceString; out APackage: TTopazPackage): Boolean;
    function ExtractPackageSet(AFileName: TTopazSourceString): TTopazSourceString;
    procedure LoadPackagesIn(ARoot: TTopazSourceString);
    function FindPackage(AName: TTopazSourceString; out APackage: TTopazPackage): SizeInt;
    procedure LoadPackageSource(AFileName, ASourceCode: UnicodeString);
  public
    constructor Create;
    destructor Destroy; override;

    procedure AddPackage(APackage: TTopazPackage);
    procedure RemovePackage(AName: TTopazSourceString);
    function GetPackage(AName: TTopazSourceString; out APackage: TTopazPackage): Boolean;
    function HasPackage(AName: TTopazSourceString): Boolean;
    function LoadPackage(AFileName: TTopazSourceString;
      ARaiseOnError: Boolean = False): Boolean;
    procedure UpdatePackages;
    function Check(APackage: TTopazPackage): Boolean;
    procedure VerifyRequirements(APackage: TTopazPackage);

    function LoadModuleSource(APackageName, AModuleName: TTopazSourceString;
      out AFileName, ASourceCode: TTopazSourceString): Boolean;
    procedure LoadCompressedSet(AFileName: TTopazSourceString);

    property Path: TTopazSourceString read FPath write FPath;
  end;

function TopazUnpackArchive(const AArchive, ADirectory: String;
  out ABadEntry: String): TTopazArchiveResult;
function TopazPackDirectory(const ADirectory, AArchive, APrefix: String): Boolean;
function TopazRequirementText(ARequirement: TTopazPackageRequirement): UnicodeString;

implementation

uses {$ifdef UNIX}BaseUnix, {$endif}Zipper, Topaz.ErrorCodes, Topaz.Lexer, Topaz.NativesAPI;

function TopazRequirementText(ARequirement: TTopazPackageRequirement): UnicodeString;
begin
  case ARequirement of
    drOlder: Result := '<';
    drOlderEqual: Result := '<=';
    drNewer: Result := '>';
    drNewerEqual: Result := '>=';
    drEqual: Result := '=';
    else Result := '<>';
  end;
end;

function IsSafeArchiveEntry(const AName: String): Boolean;
var
  Parts: TStringArray;
  I: SizeInt;
begin
  Result := False;
  if (AName = '') or (AName[1] = '/') or (AName[1] = '\') then
    exit;
  if (Length(AName) > 1) and (AName[2] = ':') then
    exit;
  Parts := StringReplace(AName, '\', '/', [rfReplaceAll]).Split(['/']);
  for I := 0 to High(Parts) do
    if Parts[I] = '..' then
      exit;
  Result := True;
end;

{$ifdef UNIX}
procedure EnsureReadable(const APath: String);
var
  Info: Stat;
begin
  if (FpStat(APath, Info) = 0) and ((Info.st_mode and &600) <> &600) then
    if FpS_ISDIR(Info.st_mode) then
      FpChmod(APath, (Info.st_mode and &777) or &755)
    else
      FpChmod(APath, (Info.st_mode and &777) or &644);
end;
{$endif}

function TopazUnpackArchive(const AArchive, ADirectory: String;
  out ABadEntry: String): TTopazArchiveResult;
var
  Zip: TUnZipper;
  I: SizeInt;
begin
  Result := arUnreadable;
  ABadEntry := '';
  Zip := TUnZipper.Create;
  try
    try
      Zip.FileName := AArchive;
      Zip.OutputPath := ADirectory;
      Zip.Examine;
      for I := 0 to Zip.Entries.Count - 1 do
        if not IsSafeArchiveEntry(Zip.Entries[I].ArchiveFileName) then begin
          ABadEntry := Zip.Entries[I].ArchiveFileName;
          exit(arUnsafe);
        end;
      ForceDirectories(ADirectory);
      Zip.UnZipAllFiles;
      {$ifdef UNIX}
      for I := 0 to Zip.Entries.Count - 1 do
        EnsureReadable(IncludeTrailingPathDelimiter(ADirectory) +
          Zip.Entries[I].ArchiveFileName);
      {$endif}
      Result := arOk;
    except
      Result := arUnreadable;
    end;
  finally
    Zip.Free;
  end;
end;

function TopazPackDirectory(const ADirectory, AArchive, APrefix: String): Boolean;
var
  Zip: TZipper;
  Base: String;

  procedure Walk(const ASub: String);
  var
    SRec: TSearchRec;
    Rel: String;
  begin
    if FindFirst(Base + ASub + '*', faAnyFile, SRec) <> 0 then
      exit;
    try
      repeat
        if (SRec.Name = '.') or (SRec.Name = '..') then
          continue;
        Rel := ASub + SRec.Name;
        if (SRec.Attr and faDirectory) <> 0 then
          Walk(Rel + '/')
        else
          Zip.Entries.AddFileEntry(Base + Rel, APrefix + Rel);
      until FindNext(SRec) <> 0;
    finally
      FindClose(SRec);
    end;
  end;

begin
  Result := False;
  Base := IncludeTrailingPathDelimiter(ADirectory);
  if not DirectoryExists(ADirectory) then
    exit;
  Zip := TZipper.Create;
  try
    try
      Zip.FileName := AArchive;
      Walk('');
      Zip.ZipAllFiles;
      Result := True;
    except
      Result := False;
    end;
  finally
    Zip.Free;
  end;
end;

{$push}{$Q-}{$R-}
function Fnv1a(const AText: String): String;
var
  H: UInt32;
  I: SizeInt;
begin
  H := 2166136261;
  for I := 1 to Length(AText) do
    H := (H xor Ord(AText[I])) * 16777619;
  Result := LowerCase(IntToHex(H, 8));
end;
{$pop}

{ TTopazPackageCompatibility }

constructor TTopazPackageCompatibility.Create(AMajor, AMinor: UInt32;
  ARequirement: TTopazPackageRequirement);
begin
  Major := AMajor;
  Minor := AMinor;
  Requirement := ARequirement;
end;

function TTopazPackageCompatibility.IsCompatibileWith(AMajor, AMinor: UInt32):
  Boolean;
var
  ma, mi: TValueRelationship;
begin
  ma := CompareValue(AMajor, Major);
  mi := CompareValue(AMinor, Minor);

  case Requirement of
    drOlder:
      Result := (ma = -1) or ((ma = 0) and (mi = -1));
    drOlderEqual:
      Result := (ma = -1) or ((ma = 0) and (mi < 1));
    drNewer:
      Result := (ma = 1) or ((ma = 0) and (mi = 1));
    drNewerEqual:
      Result := (ma = 1) or ((ma = 0) and (mi > -1));
    drEqual:
      Result := (ma = 0) and (mi = 0);
    drNotEqual:
      Result := (ma <> 0) or ((ma = 0) and (mi <> 0));
  end;
end;

{ TTopazPackageVersion }

constructor TTopazPackageVersion.Create(AText: AnsiString);
begin
  Reset;
  Change(AText);
end;

procedure TTopazPackageVersion.Reset;
begin
  Major := 0;
  Minor := 0;
  Revision := 0;
  Build := 0;
end;

function TTopazPackageVersion.Change(AText: AnsiString): Boolean;
var
  rver: TStringArray;
begin
  Result := false;
  rver := AnsiString(AText).Split(['.']);

  if (Length(rver) < 1) or (Length(rver) > 4) then
    exit;

  try
    Major := StrToUInt(rver[0]);
    if Length(rver) >= 2 then begin
      Minor := StrToUInt(rver[1]);
      if Length(rver) >= 3 then begin
        Revision := StrToUInt(rver[2]);
        if Length(rver) = 4 then
          Build := StrToUInt64('$' + rver[3]);
      end;
    end;
  except
    exit;
  end;

  Result := true;
end;

function TTopazPackageVersion.Compare(constref AVersion: TTopazPackageVersion):
  TValueRelationship;
begin
  Result := CompareValue(Major, AVersion.Major);
  if Result = 0 then begin
    Result := CompareValue(Minor, AVersion.Minor);
    if Result = 0 then begin
      Result := CompareValue(Revision, AVersion.Revision);
      if Result = 0 then
        Result := CompareValue(Build, AVersion.Build);
    end;
  end;
end;

function TTopazPackageVersion.ToString: UnicodeString;
begin
  Result := UIntToStr(Major) + '.' + UIntToStr(Minor) + '.' {%H-}+ UIntToStr(Revision);

  if Build > 0 then
    Result += '.' {%H-}+ UIntToStr(Build);
end;

class operator TTopazPackageVersion.=(A, B: TTopazPackageVersion): Boolean;
begin
  Result := (A.Major = B.Major) and (A.Minor = B.Minor) and (A.Revision = B.Revision) and (A.Build = B.Build);
end;

{ TTopazPackageDependency }

constructor TTopazPackageDependency.Create(AName: TTopazSourceString; AVersion:
  TTopazPackageVersion; ARequirement: TTopazPackageRequirement);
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

procedure TTopazPackageDependency.Reset;
begin
  Name := '';
  Version.Reset;
  Requirement := drNewerEqual;
end;

{ TTopazPackage }

function TTopazPackage.UStrIsSmaller(const A, B: UnicodeString; const AParams:
  array of Pointer): Boolean;
begin
  Result := A < B;
end;

constructor TTopazPackage.Create(AName, APath: TTopazSourceString);
begin
  inherited Create;

  FName := TopazLowerCase(AName);
  FPath := APath;
  FVersion.Reset;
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

function TTopazPackage.GetFullPath(ARelative: UnicodeString): UnicodeString;
begin
  Result := ExpandFileName(ConcatPaths([FPath, ARelative]));
end;

class procedure TTopazPackage.SortAndRemoveDuplicates(var AArray: TTopazStringArrayWrapper);
var
  i: SizeInt = 1;
begin
  TTopazArraySorter.specialize Sort<UnicodeString>(AArray.FData, @UStrIsSmaller, []);

  while i < AArray.Size - 1 do begin
    if TopazLowerCase(AArray[i]) <> TopazLowerCase(AArray[i - 1]) then begin
      Inc(i);
      continue;
    end;

    Delete(AArray.FData, i, 1);
  end;
end;

class function TTopazPackage.Load(AFileName, ASourceCode: UnicodeString; out
  APackage: TTopazPackage): Boolean;
var
  Lex: TTopazSourceLexer;
  Lexdata: TTopazSourceLexerData;
  Token: TTopazSourceToken;
  LParts: UInt8 = 0;

  function KindsToString(AKinds: TTopazSourceTokenKinds): TTopazSourceString; inline;
  var
    Stk: TTopazSourceTokenKind;
  begin
    Result := '';

    for Stk in AKinds do
      Result += TTopazSourceString(Stk) + '|';

    if Result[High(Result)] = '|' then
      Delete(Result, High(Result), 1);
  end;

  procedure NextToken; inline;
  begin
    Token := Lex.NextToken;

    while Token.Kind = stkDocComment do
      Token := Lex.NextToken;
  end;

  function CheckToken(AKinds: TTopazSourceTokenKinds): Boolean; inline;
  begin
    Result := Token.Kind in AKinds;
  end;

  procedure ExpectToken(AKinds: TTopazSourceTokenKinds); inline;
  begin
    if not CheckToken(AKinds) then
      raise ETopazSyntaxError.Create(Token.StartPos, Token.EndPos, secExpected, [KindsToString(AKinds), TTopazSourceString(Token.Kind)]);
  end;

  procedure SkipSemicolon; inline;
  begin
    ExpectToken([stkSemicolon]);
    NextToken;

    while CheckToken([stkSemicolon]) do
      NextToken;
  end;

  procedure SkipAssign; inline;
  begin
    ExpectToken([stkAssign]);
    NextToken;
  end;

  function GetString: UnicodeString; inline;
  begin
    Result := '';

    ExpectToken([stkChar, stkString, stkEnhancedString]);
    if Token.Kind = stkChar then
      Result := WideChar(StrToIntDef(Token.Term{%H-}, 0))
    else
      Result := Token.Term;
    NextToken;

    while CheckToken([stkPlus]) do begin
      NextToken;
      ExpectToken([stkChar, stkString, stkEnhancedString]);
      if Token.Kind = stkChar then
        Result += WideChar(StrToIntDef(Token.Term{%H-}, 0))
      else
        Result += Token.Term;
      NextToken;
    end;
  end;

  procedure DeclaredItemCheck(const AID: UInt8; AName: TTopazSourceString);
  begin
    if (LParts and AID) = AID then
      raise ETopazSyntaxError.Create(Token.StartPos, Token.EndPos, secDuplicateIdentifier, [AName]);

    NextToken;
  end;

  procedure AnalyzeVersion; inline;
  begin
    DeclaredItemCheck(1, 'version');
    SkipAssign;

    if not APackage.FVersion.Change(AnsiString(GetString)) then
      raise ETopazSyntaxError.Create(Token.StartPos, Token.EndPos, secIllegalExpression, []);
  end;

  procedure AnalyzeCompatibility; inline;
  var
    RVer: TStringArray;
  begin
    DeclaredItemCheck(2, 'compatibility');

    ExpectToken([stkLess, stkLessEqual, stkGreater, stkGreaterEqual, stkEqual, stkNotEqual, stkAssign]);
    case Token.Kind of
      stkLess:
        APackage.FCompatibility.Requirement := drOlder;
      stkLessEqual:
        APackage.FCompatibility.Requirement := drOlderEqual;
      stkGreater:
        APackage.FCompatibility.Requirement := drNewer;
      stkGreaterEqual:
        APackage.FCompatibility.Requirement := drNewerEqual;
      stkEqual, stkAssign:
        APackage.FCompatibility.Requirement := drEqual;
      stkNotEqual:
        APackage.FCompatibility.Requirement := drNotEqual;
    end;
    NextToken;

    RVer := AnsiString(GetString).Split(['.']);

    if Length(RVer) <> 2 then
      raise ETopazSyntaxError.Create(Token.StartPos, Token.EndPos, secIllegalExpression, []);

    APackage.FCompatibility.Major := StrToUIntDef(RVer[0], 0);
    APackage.FCompatibility.Minor := StrToUIntDef(RVer[1], 0);
  end;

  procedure AnalyzeAuthors; inline;
  var
    Pair: TTopazStringPair;
  begin
    DeclaredItemCheck(3, 'authors');
    SkipAssign;

    while Lex.TokensAvailable and not CheckToken([stkSemicolon]) do begin
      Pair.Key := Trim(GetString);
      Pair.Value := '';

      if CheckToken([stkRoundLeft]) then begin
        NextToken;
        Pair.Value := Trim(GetString);
        ExpectToken([stkRoundRight]);
        NextToken;
      end;

      APackage.Authors.Add(Pair);

      if CheckToken([stkComma]) then
        NextToken;
    end;
  end;

  procedure AnalyzeDescription; inline;
  begin
    DeclaredItemCheck(4, 'description');
    SkipAssign;

    APackage.Description := GetString;
  end;

  procedure AnalyzeReadme; inline;
  var
    Txt, Fn: UnicodeString;
    SS: TStringStream;
  begin
    DeclaredItemCheck(5, 'readme');
    SkipAssign;

    Txt := GetString;
    Fn := APackage.GetFullPath(Txt);

    if FileExists(Fn) then begin
      SS := TStringStream.Create(Fn);
      try
        SS.LoadFromFile(Fn{%H-});
        Txt := SS.UnicodeDataString;
      finally
        SS.Free;
      end;
    end;

    APackage.Readme := Txt;
  end;

  procedure AnalyzeCategory; inline;
  begin
    DeclaredItemCheck(6, 'category');
    SkipAssign;

    APackage.Category := GetString;
  end;

  procedure AnalyzeKeywords; inline;
  begin
    DeclaredItemCheck(7, 'keywords');
    SkipAssign;

    while Lex.TokensAvailable and not CheckToken([stkSemicolon]) do begin
      APackage.Keywords.Add(LowerCase(Trim(GetString)));

      if CheckToken([stkComma]) then
        NextToken;
    end;

    SortAndRemoveDuplicates(APackage.FKeywords);
  end;

  procedure AnalyzeRequires; inline;
  var
    Dep: TTopazPackageDependency;
  begin
    DeclaredItemCheck(8, 'requires');
    SkipAssign;

    repeat
      Dep.Reset;
      Dep.Name := LowerCase(Trim(GetString));

      if CheckToken([stkLess, stkLessEqual, stkGreater, stkGreaterEqual, stkEqual, stkNotEqual, stkAssign]) then begin
        case Token.Kind of
          stkLess:
            Dep.Requirement := drOlder;
          stkLessEqual:
            Dep.Requirement := drOlderEqual;
          stkGreater:
            Dep.Requirement := drNewer;
          stkGreaterEqual:
            Dep.Requirement := drNewerEqual;
          stkEqual, stkAssign:
            Dep.Requirement := drEqual;
          stkNotEqual:
            Dep.Requirement := drNotEqual;
        end;
        NextToken;
        if not Dep.Version.Change(AnsiString(GetString)) then
          raise ETopazSyntaxError.Create(Token.StartPos, Token.EndPos, secIllegalExpression, []);
      end;

      APackage.Requires.Add(Dep);

      if not CheckToken([stkComma]) then
        break;
      NextToken;
    until False;
  end;

  procedure AnalyzeContains; inline;
  begin
    DeclaredItemCheck(9, 'contains');
    SkipAssign;

    while Lex.TokensAvailable and not CheckToken([stkSemicolon]) do begin
      APackage.Contains.Add(APackage.GetFullPath(Trim(GetString)));

      if CheckToken([stkComma]) then
        NextToken;
    end;

    SortAndRemoveDuplicates(APackage.FContains);
  end;

begin
  Result := False;
  APackage := nil;

  try
    Lexdata := TTopazSourceLexerData.Create(nil);
    Lex := TTopazSourceLexer.Create(AFileName, ASourceCode);
    try
      Lex.Data := Lexdata;

      NextToken;
      ExpectToken([stkPackage]);

      NextToken;
      ExpectToken([stkIdentifier]);

      APackage := TTopazPackage.Create(Token.Term, ExtractFilePath(AFileName));

      NextToken;
      SkipSemicolon;

      while Lex.TokensAvailable and not CheckToken([stkNone, stkEOF]) do begin
        if CheckToken([stkEnd]) then begin
          NextToken;
          ExpectToken([stkDot]);
          break;
        end else begin
          ExpectToken([stkIdentifier]);
          case TopazLowerCase(Token.Term) of
            'version':
              AnalyzeVersion;
            'compatibility':
              AnalyzeCompatibility;
            'authors':
              AnalyzeAuthors;
            'description':
              AnalyzeDescription;
            'readme':
              AnalyzeReadme;
            'category':
              AnalyzeCategory;
            'keywords':
              AnalyzeKeywords;
            'requires':
              AnalyzeRequires;
            'contains':
              AnalyzeContains;
            else raise ETopazSyntaxError.Create(Token.StartPos, Token.EndPos, secInvalidAssignment, []);
          end;
          SkipSemicolon;
        end;
      end;
    finally
      Lex.Free;
      Lexdata.Free;
    end;

    if APackage.Contains.Size = 0 then
      APackage.Contains.Add(APackage.GetFullPath('.'));

    Result := true;
  except
    if Assigned(APackage) then
      FreeAndNil(APackage);
    raise;
  end;
end;

{ TTopazPackages }

procedure TTopazPackages.DeleteAt(AIndex: SizeInt);
begin
  if (AIndex < 0) or (AIndex >= Count) then
    exit;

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
  AName := TopazLowerCase(AName);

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

procedure TTopazInternalPackageManager.LoadPackageSource(AFileName, ASourceCode
  : UnicodeString);
var
  LPkg: TTopazPackage = nil;
  CPkg: TTopazPackage;
begin
  try
    if not TTopazPackage.Load(AFileName, ASourceCode, LPkg) then
      raise ETopazRuntimeError.Create(recInvalidPackageSource, []);

    if FindPackage(LPkg.Name, CPkg) > -1 then
      raise ETopazRuntimeError.Create(recPackageLoaded, [LPkg.Name]);

    if not Check(LPkg) then
      raise ETopazRuntimeError.Create(recIncompatibilePackage, [LPkg.Name, LPkg.Version.ToString]);

    AddPackage(LPkg);
  except
    if Assigned(LPkg) then
      FreeAndNil(LPkg);

    raise;
  end;
end;

constructor TTopazInternalPackageManager.Create;
begin
  inherited Create;

  FPath := ExpandFileName(TOPAZ_DEFAULT_PACKAGES_PATH);
  FPackages := TTopazPackages.Create;
end;

destructor TTopazInternalPackageManager.Destroy;
begin
  FPackages.Free;

  inherited Destroy;
end;

procedure TTopazInternalPackageManager.AddPackage(APackage: TTopazPackage);
var
  Pkg: TTopazPackage;
begin
  if not Assigned(APackage) or GetPackage(APackage.Name, Pkg) then
    exit;

  FPackages.Add(APackage);
  FPackages.Sort;
end;

procedure TTopazInternalPackageManager.RemovePackage(AName: TTopazSourceString);
var
  Pkg: TTopazPackage;
begin
  FPackages.DeleteAt(FindPackage(AName, Pkg));
end;

function TTopazInternalPackageManager.GetPackage(AName: TTopazSourceString; out
  APackage: TTopazPackage): Boolean;
begin
  Result := FindPackage(AName, APackage) > -1;
end;

function TTopazInternalPackageManager.HasPackage(AName: TTopazSourceString
  ): Boolean;
var
  Pkg: TTopazPackage;
begin
  Result := FindPackage(AName, Pkg) > -1;
end;

function TTopazInternalPackageManager.LoadPackage(AFileName: TTopazSourceString;
  ARaiseOnError: Boolean): Boolean;
var
  SS: TStringStream;
begin
  Result := FileExists(AFileName);

  if not Result then
    exit;

  try
    SS := TStringStream.Create('');
    try
      try
        SS.LoadFromFile(AFileName{%H-});
      except
        on E: EFOpenError do
          raise ETopazRuntimeError.Create(recSourceReadFailed, [AFileName, E.Message]);
        on E: EReadError do
          raise ETopazRuntimeError.Create(recSourceReadFailed, [AFileName, E.Message]);
      end;
      LoadPackageSource(AFileName, SS.UnicodeDataString);
    finally
      SS.Free;
    end;
  except
    if ARaiseOnError then raise;
    exit(False);
  end;
end;

procedure TTopazInternalPackageManager.UpdatePackages;
begin
  LoadPackagesIn(FPath);
end;

procedure TTopazInternalPackageManager.LoadPackagesIn(ARoot: TTopazSourceString);
var
  SRec: TSearchRec;
  Pth, DPath: UnicodeString;
begin
  Pth := IncludeTrailingPathDelimiter(ARoot);

  if FileExists(Pth + 'package.tpk') then
    LoadPackage(ExpandFileName(Pth + 'package.tpk'));

  if FindFirst(AnsiString(Pth) + '*', faDirectory, SRec) <> 0 then
    exit;

  try
    repeat
      DPath := {%H-}ExpandFileName(ConcatPaths([Pth, SRec{%H-}.Name, 'package.tpk']));

      if FileExists(DPath) and not ((SRec{%H-}.Name = '.') or (SRec{%H-}.Name = '..')) then
        LoadPackage(DPath);
    until FindNext(SRec) <> 0;
  finally
    FindClose(SRec);
  end;
end;

function TTopazInternalPackageManager.Check(APackage: TTopazPackage): Boolean;
begin
  Result := False;

  if not Assigned(APackage) then
    exit;

  Result := APackage.Compatibility.IsCompatibileWith(TOPAZ_MAJOR, TOPAZ_MINOR);
end;

procedure TTopazInternalPackageManager.VerifyRequirements(APackage: TTopazPackage);
var
  Visited: array of TTopazSourceString;

  procedure Visit(APkg: TTopazPackage);
  var
    I: SizeInt;
    Dep: TTopazPackageDependency;
    Found: TTopazPackage;
    Cmp: TValueRelationship;
    Ok: Boolean;
  begin
    for I := 0 to High(Visited) do
      if Visited[I] = APkg.Name then
        exit;
    SetLength(Visited, Length(Visited) + 1);
    Visited[High(Visited)] := APkg.Name;

    for I := 0 to APkg.Requires.Size - 1 do begin
      Dep := APkg.Requires[I];
      if not LocatePackage(Dep.Name, Found) then
        raise ETopazRuntimeError.Create(recPackageRequirementMissing, [APkg.Name, Dep.Name]);
      Cmp := Found.Version.Compare(Dep.Version);
      case Dep.Requirement of
        drOlder: Ok := Cmp < 0;
        drOlderEqual: Ok := Cmp <= 0;
        drNewer: Ok := Cmp > 0;
        drNewerEqual: Ok := Cmp >= 0;
        drEqual: Ok := Cmp = 0;
        else Ok := Cmp <> 0;
      end;
      if not Ok then
        raise ETopazRuntimeError.Create(recPackageRequirementVersion,
          [APkg.Name, Dep.Name, TopazRequirementText(Dep.Requirement),
           Dep.Version.ToString, Found.Version.ToString]);
      Visit(Found);
    end;
  end;

begin
  if Assigned(APackage) then
    Visit(APackage);
end;

function TTopazInternalPackageManager.LoadModuleSource(APackageName,
  AModuleName: TTopazSourceString; out AFileName,
  ASourceCode: TTopazSourceString): Boolean;
var
  I: SizeInt;
  Pkg: TTopazPackage = nil;
  Pth: String;
  Paths: array of String = nil;
  SRec: TSearchRec;
  SS: TStringStream = nil;

  procedure PushPath(APath: String);
  begin
    SetLength(Paths, Length(Paths) + 1);
    Paths[High(Paths)] := APath;
  end;

  function PopPath: String;
  begin
    Result := Paths[High(Paths)];
    Delete(Paths, High(Paths), 1);
  end;

begin
  Result := False;
  ASourceCode := '';
  AFileName := '';

  if FindPackage(APackageName, Pkg) < 0 then
    exit;

  for I := Pkg.Contains.Size - 1 downto 0 do
    PushPath(String(Pkg.Contains[I]) + DirectorySeparator);

  while Length(Paths) > 0 do begin
    Pth := PopPath;

    if FindFirst(Pth + '*.*', faAnyFile, SRec) = 0 then
    try
      repeat
        if (SRec.Name = '.') or (SRec.Name = '..') then
          continue;

        if (SRec.Attr and faDirectory) <> 0 then
          PushPath(Pth + SRec.Name + PathDelim)
        else if TopazLowerCase(ExtractFileName(UnicodeString(Pth) + SRec{%H-}.Name)) = TopazLowerCase(AModuleName + '.tpz') then begin
          SS := TStringStream.Create('');
          try
            AFileName := ConcatPaths([Pth, SRec.Name]);
            SS.LoadFromFile(AFileName);
            ASourceCode := SS.UnicodeDataString;
            Result := True;
            exit;
          except
            on E: EFOpenError do
              raise ETopazRuntimeError.Create(recSourceReadFailed, [AFileName, E.Message]);
            on E: EReadError do
              raise ETopazRuntimeError.Create(recSourceReadFailed, [AFileName, E.Message]);
          end;
        end;
      until FindNext(SRec) <> 0;
    finally
      FindClose(SRec);

      if Assigned(SS) then
        FreeAndNil(SS);
    end;

    if Result then
      exit;
  end;
end;

function TTopazInternalPackageManager.LocatePackage(AName: TTopazSourceString;
  out APackage: TTopazPackage): Boolean;
var
  I: SizeInt;
  Root: TTopazSourceString;
  Search: TSearchRec;
begin
  Result := FindPackage(AName, APackage) > -1;
  if Result then
    exit;

  for I := -1 to High(FSetRoots) do begin
    if I < 0 then
      Root := FPath
    else
      Root := FSetRoots[I];

    if FindFirst(IncludeTrailingPathDelimiter(Root) + '*', faDirectory, Search) <> 0 then
      continue;
    try
      repeat
        if ((Search.Attr and faDirectory) <> 0) and
          (TopazLowerCase(Search.Name) = TopazLowerCase(AName)) and
          LoadPackage(ConcatPaths([Root, Search.Name, 'package.tpk'])) then begin
          Result := FindPackage(AName, APackage) > -1;
          if Result then
            exit;
        end;
      until FindNext(Search) <> 0;
    finally
      FindClose(Search);
    end;
  end;
end;

function TTopazInternalPackageManager.ExtractPackageSet(AFileName:
  TTopazSourceString): TTopazSourceString;
var
  Full, Cache, Bad: String;
  Marker: TStringList;
begin
  Full := ExpandFileName(AFileName);
  Cache := IncludeTrailingPathDelimiter(GetTempDir(False)) + 'topaz-package-sets' +
    PathDelim + Fnv1a(Full + '|' + IntToStr(FileAge(Full)));
  Result := Cache;

  if FileExists(Cache + PathDelim + '.complete') then
    exit;

  case TopazUnpackArchive(Full, Cache, Bad) of
    arUnreadable:
      raise ETopazRuntimeError.Create(recPackageSetInvalid, [AFileName]);
    arUnsafe:
      raise ETopazRuntimeError.Create(recPackageSetUnsafe, [AFileName, Bad]);
  end;

  Marker := TStringList.Create;
  try
    Marker.Add(Full);
    Marker.SaveToFile(Cache + PathDelim + '.complete');
  finally
    Marker.Free;
  end;
end;

procedure TTopazInternalPackageManager.LoadCompressedSet(AFileName:
  TTopazSourceString);
var
  Root: TTopazSourceString;
begin
  if DirectoryExists(AFileName) then
    Root := ExpandFileName(AFileName)
  else if FileExists(AFileName) then
    Root := ExtractPackageSet(AFileName)
  else
    raise ETopazRuntimeError.Create(recPackageSetNotFound, [AFileName]);

  SetLength(FSetRoots, Length(FSetRoots) + 1);
  FSetRoots[High(FSetRoots)] := Root;
  LoadPackagesIn(Root);
end;

end.
