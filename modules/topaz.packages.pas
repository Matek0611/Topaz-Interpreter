{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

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

  { TTopazInternalPackageManager }

  TTopazInternalPackageManager = class
  private
    FPath: TTopazSourceString;
    FPackages: TTopazPackages;
  protected
    function FindPackage(AName: TTopazSourceString; out APackage: TTopazPackage): SizeInt;
    procedure LoadPackageSource(AFileName, ASourceCode: UnicodeString);
  public
    constructor Create;
    destructor Destroy; override;

    procedure AddPackage(APackage: TTopazPackage);
    procedure RemovePackage(AName: TTopazSourceString);
    function GetPackage(AName: TTopazSourceString; out APackage: TTopazPackage): Boolean;
    function LoadPackage(AFileName: TTopazSourceString): Boolean;
    procedure UpdatePackages;
    function Check(APackage: TTopazPackage): Boolean;

    function LoadModuleSource(APackageName, AModuleName: TTopazSourceString;
      out ASourceCode: TTopazSourceString): Boolean;
    procedure LoadCompressedSet(AFileName: TTopazSourceString);

    property Path: TTopazSourceString read FPath write FPath;
  end;

implementation

uses Zipper, Topaz.ErrorCodes, Topaz.Lexer, Topaz.NativesAPI;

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
  ma := CompareValue(Major, AMajor);
  mi := CompareValue(Minor, AMinor);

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
  lex: TTopazSourceLexer;
  lexdata: TTopazSourceLexerData;
  token: TTopazSourceToken;
  lparts: UInt8 = 0;

  function KindsToString(AKinds: TTopazSourceTokenKinds): TTopazSourceString; inline;
  var
    stk: TTopazSourceTokenKind;
  begin
    Result := '';

    for stk in AKinds do
      Result += TTopazSourceString(stk) + '|';

    if Result[High(Result)] = '|' then
      Delete(Result, High(Result), 1);
  end;

  procedure NextToken; inline;
  begin
    token := lex.NextToken;

    while token.Kind = stkDocComment do
      token := lex.NextToken;
  end;

  function CheckToken(AKinds: TTopazSourceTokenKinds): Boolean; inline;
  begin
    Result := token.Kind in AKinds;
  end;

  procedure ExpectToken(AKinds: TTopazSourceTokenKinds); inline;
  begin
    if not CheckToken(AKinds) then
      raise ETopazSyntaxError.Create(token.StartPos, token.EndPos, secExpected, [KindsToString(AKinds), TTopazSourceString(token.Kind)]);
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
    if token.Kind = stkChar then
      Result := WideChar(StrToIntDef(token.Term{%H-}, 0))
    else
      Result := token.Term;
    NextToken;

    while CheckToken([stkPlus]) do begin
      NextToken;
      ExpectToken([stkChar, stkString, stkEnhancedString]);
      if token.Kind = stkChar then
        Result += WideChar(StrToIntDef(token.Term{%H-}, 0))
      else
        Result += token.Term;
      NextToken;
    end;
  end;

  procedure DeclaredItemCheck(const AID: UInt8; AName: TTopazSourceString);
  begin
    if (lparts and AID) = AID then
      raise ETopazSyntaxError.Create(token.StartPos, token.EndPos, secDuplicateIdentifier, [AName]);

    NextToken;
  end;

  procedure AnalyzeVersion; inline;
  begin
    DeclaredItemCheck(1, 'version');
    SkipAssign;

    if not APackage.FVersion.Change(AnsiString(GetString)) then
      raise ETopazSyntaxError.Create(token.StartPos, token.EndPos, secIllegalExpression, []);
  end;

  procedure AnalyzeCompatibility; inline;
  var
    rver: TStringArray;
  begin
    DeclaredItemCheck(2, 'compatibility');

    ExpectToken([stkLess, stkLessEqual, stkGreater, stkGreaterEqual, stkEqual, stkNotEqual, stkAssign]);
    case token.Kind of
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

    rver := AnsiString(GetString).Split(['.']);

    if Length(rver) <> 2 then
      raise ETopazSyntaxError.Create(token.StartPos, token.EndPos, secIllegalExpression, []);

    APackage.FCompatibility.Major := StrToUIntDef(rver[0], 0);
    APackage.FCompatibility.Minor := StrToUIntDef(rver[1], 0);
  end;

  procedure AnalyzeAuthors; inline;
  var
    p: TTopazStringPair;
  begin
    DeclaredItemCheck(3, 'authors');
    SkipAssign;

    while lex.TokensAvailable and not CheckToken([stkSemicolon]) do begin
      p.Key := Trim(GetString);
      p.Value := '';

      if CheckToken([stkRoundLeft]) then begin
        NextToken;
        p.Value := Trim(GetString);
        ExpectToken([stkRoundRight]);
        NextToken;
      end;

      APackage.Authors.Add(p);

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
    txt, fn: UnicodeString;
    ss: TStringStream;
  begin
    DeclaredItemCheck(5, 'readme');
    SkipAssign;

    txt := GetString;
    fn := APackage.GetFullPath(txt);

    if FileExists(fn) then begin
      ss := TStringStream.Create(fn);
      try
        ss.LoadFromFile(fn{%H-});
        txt := ss.UnicodeDataString;
      finally
        ss.Free;
      end;
    end;

    APackage.Readme := txt;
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

    while lex.TokensAvailable and not CheckToken([stkSemicolon]) do begin
      APackage.Keywords.Add(LowerCase(Trim(GetString)));

      if CheckToken([stkComma]) then
        NextToken;
    end;

    SortAndRemoveDuplicates(APackage.FKeywords);
  end;

  procedure AnalyzeRequires; inline;
  var
    dep: TTopazPackageDependency;
  begin
    DeclaredItemCheck(8, 'requires');
    SkipAssign;

    repeat
      dep.Reset;
      dep.Name := LowerCase(Trim(GetString));

      if CheckToken([stkLess, stkLessEqual, stkGreater, stkGreaterEqual, stkEqual, stkNotEqual, stkAssign]) then begin
        case token.Kind of
          stkLess:
            dep.Requirement := drOlder;
          stkLessEqual:
            dep.Requirement := drOlderEqual;
          stkGreater:
            dep.Requirement := drNewer;
          stkGreaterEqual:
            dep.Requirement := drNewerEqual;
          stkEqual:
            dep.Requirement := drEqual;
          stkNotEqual:
            dep.Requirement := drNotEqual;
        end;
        dep.Version := TTopazPackageVersion.Create(AnsiString(GetString));
      end;

      APackage.Requires.Add(dep);
    until not CheckToken([stkComma]);

    if CheckToken([stkComma]) then
      NextToken;
  end;

  procedure AnalyzeContains; inline;
  begin
    DeclaredItemCheck(9, 'contains');
    SkipAssign;

    while lex.TokensAvailable and not CheckToken([stkSemicolon]) do begin
      APackage.Contains.Add(APackage.GetFullPath(Trim(GetString)));

      if CheckToken([stkComma]) then
        NextToken;
    end;

    SortAndRemoveDuplicates(APackage.FContains);
  end;

begin
  Result := false;
  APackage := nil;

  try
    lexdata := TTopazSourceLexerData.Create(nil);
    lex := TTopazSourceLexer.Create(AFileName, ASourceCode);
    try
      lex.Data := lexdata;

      NextToken;
      ExpectToken([stkPackage]);

      NextToken;
      ExpectToken([stkIdentifier]);

      APackage := TTopazPackage.Create(token.Term, ExtractFilePath(AFileName));

      NextToken;
      SkipSemicolon;

      while lex.TokensAvailable and not CheckToken([stkNone, stkEOF]) do begin
        if CheckToken([stkEnd]) then begin
          NextToken;
          ExpectToken([stkDot]);
          break;
        end else begin
          ExpectToken([stkIdentifier]);
          case TopazLowerCase(token.Term) of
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
            else raise ETopazSyntaxError.Create(token.StartPos, token.EndPos, secInvalidAssignment, []);
          end;
          SkipSemicolon;
        end;
      end;
    finally
      lex.Free;
      lexdata.Free;
    end;

    if APackage.Contains.Size = 0 then
      APackage.Contains.Add(APackage.GetFullPath('.'));

    Result := true;
  except
    if Assigned(APackage) then
      FreeAndNil(APackage);
  end;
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
  lpkg, cpkg: TTopazPackage;
begin
  try
    if not TTopazPackage.Load(AFileName, ASourceCode, lpkg) then
      raise ETopazRuntimeError.Create(recInvalidPackageSource, []);

    if FindPackage(lpkg.Name, cpkg) > -1 then
      raise ETopazRuntimeError.Create(recPackageLoaded, [lpkg.Name]);

    if not Check(lpkg) then
      raise ETopazRuntimeError.Create(recIncompatibilePackage, [lpkg.Name, lpkg.Version.ToString]);

    AddPackage(lpkg);
  except
    if Assigned(lpkg) then
      FreeAndNil(lpkg);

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
  pkg: TTopazPackage;
begin
  if not Assigned(APackage) or GetPackage(APackage.Name, pkg) then
    exit;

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

  if not Result then
    exit;

  try
    ss := TStringStream.Create('');
    try
      ss.LoadFromFile(AFileName{%H-});
      LoadPackageSource(AFileName, ss.UnicodeDataString);
    finally
      ss.Free;
    end;
  except
    exit(false);
  end;
end;

procedure TTopazInternalPackageManager.UpdatePackages;
var
  srec: TSearchRec;
  pth, dpath: UnicodeString;
begin
  pth := IncludeTrailingPathDelimiter(FPath);

  if FindFirst(AnsiString(pth) + '*', faDirectory, srec) <> 0 then
    exit;

  try
    repeat
      dpath := {%H-}ExpandFileName(ConcatPaths([pth, srec{%H-}.Name, 'package.tpk']));

      if FileExists(dpath) and not ((srec{%H-}.Name = '.') or (srec{%H-}.Name = '..')) then
        LoadPackage(dpath);
    until FindNext(srec) <> 0;
  finally
    FindClose(srec);
  end;
end;

function TTopazInternalPackageManager.Check(APackage: TTopazPackage): Boolean;
var
  i: SizeInt;
  pkg: TTopazPackage;
  cmp: TValueRelationship;
begin
  Result := false;

  if not Assigned(APackage) then
    exit;

  Result := APackage.Compatibility.IsCompatibileWith(TOPAZ_MAJOR, TOPAZ_MINOR);

  if not Result then
    exit;

  for i := 0 to APackage.Requires.Size-1 do
    if FindPackage(APackage.Requires[i].Name, pkg) > -1 then begin
      cmp := APackage.Requires[i].Version.Compare(APackage.Version);

      case APackage.Requires[i].Requirement of
        drOlder:
          Result := cmp = -1;
        drOlderEqual:
          Result := cmp <= 0;
        drNewer:
          Result := cmp = 1;
        drNewerEqual:
          Result := cmp >= 0;
        drEqual:
          Result := cmp = 0;
        drNotEqual:
          Result := cmp <> 0;
      end;

      if not Result then
        exit;
    end else exit(False);
end;

function TTopazInternalPackageManager.LoadModuleSource(APackageName, AModuleName
  : TTopazSourceString; out ASourceCode: TTopazSourceString): Boolean;
var
  i: SizeInt;
  pkg: TTopazPackage = nil;
  pth: String;
  paths: array of String = nil;
  srec: TSearchRec;
  ss: TStringStream = nil;

  procedure PushPath(APath: String);
  begin
    SetLength(paths, Length(paths) + 1);
    paths[High(paths)] := APath;
  end;

  function PopPath: String;
  begin
    Result := paths[High(paths)];
    Delete(paths, High(paths), 1);
  end;

begin
  Result := False;
  ASourceCode := '';

  if FindPackage(APackageName, pkg) < 0 then
    exit;

  for i := pkg.Contains.Size - 1 downto 0 do
    PushPath(String(pkg.Contains[i]));

  while Length(paths) > 0 do begin
    pth := PopPath;

    if FindFirst(pth + '*.*', faAnyFile, srec) = 0 then
    try
      repeat
        if (srec.Name = '.') or (srec.Name = '..') then
          continue;

        if (srec.Attr and faDirectory) <> 0 then
          PushPath(pth + srec.Name + PathDelim)
        else if TopazLowerCase(ExtractFileName(UnicodeString(pth) + srec{%H-}.Name)) = TopazLowerCase(AModuleName + '.tpz') then begin
          ss := TStringStream.Create('');
          try
            ss.LoadFromFile(ExtractFileName(pth + srec.Name));
            ASourceCode := ss.UnicodeDataString;
            Result := True;
          except
            on e: Exception do begin
              Result := False;
              ASourceCode := '';
              break;
            end;
          end;
        end;
      until FindNext(srec) <> 0;
    finally
      FindClose(srec);

      if Assigned(ss) then
        FreeAndNil(ss);
    end;

    if Result then
      exit;
  end;
end;

procedure TTopazInternalPackageManager.LoadCompressedSet(AFileName:
  TTopazSourceString);
begin
  if not FileExists(AFileName) then
    exit;


end;

end.

