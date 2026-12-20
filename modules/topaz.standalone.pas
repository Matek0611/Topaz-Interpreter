unit Topaz.Standalone;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes;

type
  ETopazStandalone = class(Exception);

function TopazStandaloneUnpack(out AMainFile, APackagesDir, AOptimization, AAppName: String): Boolean;
function TopazStandaloneBuild(const AInput, AOutput, APackagesDir, AStub, ATarget: String): String;

implementation

uses
  Zipper, {$ifdef Unix}BaseUnix,{$endif} Topaz.Packages, Topaz.AppIcon;

const
  PayloadMagic: array[0..7] of AnsiChar = 'TPZSTDA1';
  PayloadName = 'app.tpzapp';
  ManifestName = 'app.ini';

{$ifdef Darwin}
function _NSGetExecutablePath(ABuffer: PAnsiChar; var ASize: Cardinal): LongInt; cdecl; external;
{$endif}

function ExecutableFile: String;
{$ifdef Darwin}
var
  Buffer: array[0..4095] of AnsiChar;
  Size: Cardinal;
{$endif}
begin
  Result := ParamStr(0);
  {$ifdef Darwin}
  Size := SizeOf(Buffer);
  if _NSGetExecutablePath(@Buffer[0], Size) = 0 then
    Result := PAnsiChar(@Buffer[0]);
  {$endif}
  {$ifdef Linux}
  Result := FpReadLink('/proc/self/exe');
  {$endif}
  Result := ExpandFileName(Result);
end;

function SecurityEntry(AStream: TStream): Int64;
var
  Signature, Kind: Word;
  Header: LongWord;
begin
  Result := -1;
  if AStream.Size < 512 then
    exit;
  Signature := 0;
  Kind := 0;
  Header := 0;
  AStream.Position := 0;
  AStream.ReadBuffer(Signature, 2);
  if LEtoN(Signature) <> $5A4D then
    exit;
  AStream.Position := $3C;
  AStream.ReadBuffer(Header, 4);
  Header := LEtoN(Header);
  if Int64(Header) + 200 > AStream.Size then
    exit;
  AStream.Position := Header + 24;
  AStream.ReadBuffer(Kind, 2);
  if LEtoN(Kind) = $20B then
    Result := Int64(Header) + 24 + 112 + 32
  else
    Result := Int64(Header) + 24 + 96 + 32;
end;

function CertificateStart(AStream: TStream): Int64;
var
  Entry: Int64;
  Offset: LongWord;
begin
  Result := AStream.Size;
  Entry := SecurityEntry(AStream);
  if Entry < 0 then
    exit;
  Offset := 0;
  AStream.Position := Entry;
  AStream.ReadBuffer(Offset, 4);
  Offset := LEtoN(Offset);
  if (Offset > 0) and (Offset < AStream.Size) then
    Result := Offset;
end;

function FindPayload(AStream: TStream; out AStart, ASize: Int64): Boolean;
var
  Magic: array[0..7] of AnsiChar;
  Size, Finish: Int64;
  Padding: Integer;
begin
  Result := False;
  AStart := 0;
  ASize := 0;
  Finish := CertificateStart(AStream);
  for Padding := 0 to 7 do begin
    if Finish - Padding < 16 then
      exit;
    AStream.Position := Finish - Padding - 16;
    Size := 0;
    AStream.ReadBuffer(Size, 8);
    AStream.ReadBuffer(Magic, 8);
    if CompareMem(@Magic, @PayloadMagic, 8) then begin
      Size := LEtoN(Size);
      if (Size <= 0) or (Size > Finish - Padding - 16) then
        exit;
      ASize := Size;
      AStart := Finish - Padding - 16 - Size;
      exit(True);
    end;
  end;
end;

function HashStream(AStream: TStream): String;
var
  Buffer: array[0..65535] of Byte;
  H: QWord;
  Count, I: LongInt;
begin
  H := QWord($CBF29CE484222325);
  AStream.Position := 0;
  repeat
    Count := AStream.Read(Buffer, SizeOf(Buffer));
    for I := 0 to Count - 1 do
      H := (H xor Buffer[I]) * QWord($100000001B3);
  until Count <= 0;
  Result := LowerCase(IntToHex(H, 16));
end;

function CacheRoot: String;
begin
  {$ifdef Windows}
  Result := GetEnvironmentVariable('LOCALAPPDATA');
  if Result = '' then
    Result := GetTempDir(False);
  Result := IncludeTrailingPathDelimiter(Result) + 'Topaz\apps\';
  {$else}
  Result := IncludeTrailingPathDelimiter(GetUserDir) + '.cache/topaz/apps/';
  {$endif}
end;

{$ifdef Unix}
procedure MakeReadable(const AFolder: String);
var
  SRec: TSearchRec;
  Path: String;
begin
  if FindFirst(IncludeTrailingPathDelimiter(AFolder) + '*', faAnyFile, SRec) <> 0 then
    exit;
  try
    repeat
      if (SRec.Name = '.') or (SRec.Name = '..') then
        continue;
      Path := IncludeTrailingPathDelimiter(AFolder) + SRec.Name;
      if (SRec.Attr and faDirectory) <> 0 then begin
        FpChmod(Path, &755);
        MakeReadable(Path);
      end else
        FpChmod(Path, &644);
    until FindNext(SRec) <> 0;
  finally
    FindClose(SRec);
  end;
end;
{$endif}

function TopazStandaloneUnpack(out AMainFile, APackagesDir, AOptimization, AAppName: String): Boolean;
var
  Source: TFileStream;
  Payload: TMemoryStream;
  Start, Count: Int64;
  Folder, Archive, Bad, Sidecar: String;
  Manifest: TStringList;
begin
  Result := False;
  AMainFile := '';
  APackagesDir := '';
  AOptimization := '';
  AAppName := '';
  Payload := TMemoryStream.Create;
  try
    try
      Source := TFileStream.Create(ExecutableFile, fmOpenRead or fmShareDenyNone);
      try
        if FindPayload(Source, Start, Count) then begin
          Source.Position := Start;
          Payload.CopyFrom(Source, Count);
        end;
      finally
        Source.Free;
      end;
      {$ifdef Darwin}
      Sidecar := ExtractFilePath(ExecutableFile) + '../Resources/' + PayloadName;
      if (Payload.Size = 0) and FileExists(Sidecar) then
        Payload.LoadFromFile(Sidecar);
      {$endif}
    except
      on E: EStreamError do
        exit;
    end;
    if Payload.Size = 0 then
      exit;

    Folder := CacheRoot + HashStream(Payload);
    if not FileExists(Folder + PathDelim + '.complete') then begin
      if not ForceDirectories(Folder) then
        raise ETopazStandalone.CreateFmt('Cannot create the folder "%s".', [Folder]);
      Archive := Folder + PathDelim + 'payload.zip';
      Payload.SaveToFile(Archive);
      if TopazUnpackArchive(Archive, Folder, Bad) <> arOk then
        raise ETopazStandalone.Create('The program inside this executable is damaged.');
      DeleteFile(Archive);
      {$ifdef Unix}
      MakeReadable(Folder);
      {$endif}
      FileClose(FileCreate(Folder + PathDelim + '.complete'));
    end;
  finally
    Payload.Free;
  end;

  Manifest := TStringList.Create;
  try
    Manifest.LoadFromFile(Folder + PathDelim + ManifestName);
    AMainFile := Folder + PathDelim + 'app' + PathDelim +
      StringReplace(Manifest.Values['main'], '/', PathDelim, [rfReplaceAll]);
    AOptimization := Manifest.Values['optimization'];
    AAppName := Manifest.Values['name'];
  finally
    Manifest.Free;
  end;
  APackagesDir := Folder + PathDelim + 'packages' + PathDelim;
  Result := True;
end;

function IsIdentifierChar(AChar: Char): Boolean;
begin
  Result := AChar in ['A'..'Z', 'a'..'z', '0'..'9', '_', #128..#255];
end;

function StripCode(const AText: String): String;
var
  I, N: SizeInt;
  Quote: Char;
begin
  Result := AText;
  N := Length(Result);
  I := 1;
  while I <= N do begin
    if (Result[I] = '/') and (I < N) and (Result[I + 1] = '/') then
      while (I <= N) and (Result[I] <> #10) do begin
        Result[I] := ' ';
        Inc(I);
      end
    else if (Result[I] = '/') and (I < N) and (Result[I + 1] = '*') then begin
      while (I <= N) and not ((Result[I] = '*') and (I < N) and (Result[I + 1] = '/')) do begin
        Result[I] := ' ';
        Inc(I);
      end;
      if I < N then begin
        Result[I] := ' ';
        Result[I + 1] := ' ';
        Inc(I, 2);
      end;
    end else if Result[I] = '{' then begin
      if (I < N) and (Result[I + 1] = '*') then
        while (I <= N) and (Result[I] <> '}') do begin
          Result[I] := ' ';
          Inc(I);
        end
      else
        Inc(I);
    end else if Result[I] in ['''', '"'] then begin
      Quote := Result[I];
      Inc(I);
      while (I <= N) and (Result[I] <> Quote) and (Result[I] <> #10) do
        Inc(I);
      Inc(I);
    end else
      Inc(I);
  end;
end;

function NativePath(const APath: String): String;
begin
  Result := StringReplace(APath, '\', PathDelim, [rfReplaceAll]);
  Result := StringReplace(Result, '/', PathDelim, [rfReplaceAll]);
end;

procedure CollectUses(const AFile: String; AModules, APackages, ALocations: TStrings);
var
  Text, Word, Name, Location, Folder: String;
  Source: TStringList;
  I, N, From: SizeInt;
  Local: Boolean;

  procedure SkipBlank;
  begin
    while (I <= N) and (Text[I] in [#1..#32]) do
      Inc(I);
  end;

  function ReadName: String;
  var
    From: SizeInt;
  begin
    SkipBlank;
    From := I;
    while (I <= N) and (IsIdentifierChar(Text[I]) or (Text[I] = '.')) do
      Inc(I);
    Result := Copy(Text, From, I - From);
  end;

begin
  Source := TStringList.Create;
  try
    Source.LoadFromFile(AFile);
    Text := StripCode(Source.Text);
  finally
    Source.Free;
  end;
  N := Length(Text);
  I := 1;
  while I <= N do begin
    if not IsIdentifierChar(Text[I]) then begin
      Inc(I);
      continue;
    end;
    Word := LowerCase(ReadName);
    if Word <> 'use' then
      continue;
    Name := ReadName;
    Local := SameText(Name, 'module');
    if Local or SameText(Name, 'package') then
      Name := ReadName;
    if Name = '' then
      continue;
    if Local then
      AModules.Add(Name)
    else if Pos('.', Name) > 0 then
      APackages.Add(Copy(Name, 1, Pos('.', Name) - 1))
    else
      APackages.Add(Name);
    if Local or (Pos('.', Name) > 0) then
      continue;
    SkipBlank;
    From := I;
    if LowerCase(ReadName) <> 'in' then begin
      I := From;
      continue;
    end;
    SkipBlank;
    if (I > N) or (Text[I] <> '''') then
      continue;
    Inc(I);
    From := I;
    while (I <= N) and (Text[I] <> '''') do
      Inc(I);
    Location := NativePath(Copy(Text, From, I - From));
    Inc(I);
    Folder := ExpandFileName(IncludeTrailingPathDelimiter(Location) + Name);
    if (Location <> '') and (Location[1] = '.') then
      Folder := ExpandFileName(ExtractFilePath(AFile) + IncludeTrailingPathDelimiter(Location) + Name);
    if FileExists(Folder + PathDelim + 'package.tpk') then
      ALocations.Values[Name] := Folder;
  end;
end;

procedure ReadManifest(const AFile: String; out AName: String; ARequires: TStrings);
var
  Source: TStringList;
  Text, Line: String;
  Parts: TStringArray;
  I, At: SizeInt;
begin
  AName := '';
  Source := TStringList.Create;
  try
    Source.LoadFromFile(AFile);
    Text := StripCode(Source.Text);
  finally
    Source.Free;
  end;
  Parts := Text.Split([';']);
  for I := 0 to High(Parts) do begin
    Line := Trim(Parts[I]);
    if SameText(Copy(Line, 1, 8), 'package ') then
      AName := Trim(Copy(Line, 9, MaxInt))
    else if SameText(Copy(Line, 1, 8), 'requires') then begin
      At := Pos('''', Line);
      while At > 0 do begin
        Delete(Line, 1, At);
        At := Pos('''', Line);
        if At = 0 then
          break;
        if (ARequires <> nil) and (At > 1) and (Line[1] in ['A'..'Z', 'a'..'z', '_']) then
          ARequires.Add(Copy(Line, 1, At - 1));
        Delete(Line, 1, At);
        At := Pos('''', Line);
      end;
    end;
  end;
end;

procedure AddFolder(AZip: TZipper; const AFolder, APrefix: String);
var
  SRec: TSearchRec;
begin
  if FindFirst(IncludeTrailingPathDelimiter(AFolder) + '*', faAnyFile, SRec) <> 0 then
    exit;
  try
    repeat
      if (SRec.Name = '') or (SRec.Name[1] = '.') then
        continue;
      if (SRec.Attr and faDirectory) <> 0 then
        AddFolder(AZip, IncludeTrailingPathDelimiter(AFolder) + SRec.Name, APrefix + SRec.Name + '/')
      else
        AZip.Entries.AddFileEntry(IncludeTrailingPathDelimiter(AFolder) + SRec.Name, APrefix + SRec.Name);
    until FindNext(SRec) <> 0;
  finally
    FindClose(SRec);
  end;
end;

function RelativeName(const ARoot, AFile: String): String;
begin
  if not SameFileName(Copy(AFile, 1, Length(ARoot)), ARoot) then
    raise ETopazStandalone.CreateFmt('"%s" is outside the project folder "%s".', [AFile, ARoot]);
  Result := StringReplace(Copy(AFile, Length(ARoot) + 1, MaxInt), PathDelim, '/', [rfReplaceAll]);
end;

procedure PackProgram(const ARoot, AMain, AOptimization, AAppName: String; AInclude, AExtraPackages: TStrings;
  const APackagesDir: String; APayload: TStream);
var
  Zip: TZipper;
  Files, Modules, Used, Folders, Required, Located: TStringList;
  Manifest: TStringStream;
  SRec: TSearchRec;
  Packages, Folder, Name, Candidate: String;
  I, J: SizeInt;

  procedure AddSource(const AFile: String);
  begin
    if Files.IndexOf(AFile) < 0 then
      Files.Add(AFile);
  end;

  procedure ScanFolder(const APath: String);
  var
    Item: TSearchRec;
    Ext: String;
  begin
    if FindFirst(APath + '*', faAnyFile, Item) <> 0 then
      exit;
    try
      repeat
        if (Item.Name = '.') or (Item.Name = '..') then
          continue;
        if (Item.Attr and faDirectory) <> 0 then
          ScanFolder(APath + Item.Name + PathDelim)
        else begin
          Ext := LowerCase(ExtractFileExt(Item.Name));
          if (Ext = '.tpz') or (Ext = '.tpzw') then
            CollectUses(APath + Item.Name, Modules, Used, Located);
        end;
      until FindNext(Item) <> 0;
    finally
      FindClose(Item);
    end;
  end;

begin
  Files := TStringList.Create;
  Modules := TStringList.Create;
  Used := TStringList.Create;
  Folders := TStringList.Create;
  Required := TStringList.Create;
  Located := TStringList.Create;
  Zip := TZipper.Create;
  Manifest := nil;
  try
    Used.CaseSensitive := False;
    AddSource(AMain);
    I := 0;
    while I < Files.Count do begin
      Modules.Clear;
      CollectUses(Files[I], Modules, Used, Located);
      for J := 0 to Modules.Count - 1 do begin
        Candidate := ExtractFilePath(Files[I]) + Modules[J] + '.tpz';
        if FileExists(Candidate) then
          AddSource(Candidate);
      end;
      Inc(I);
    end;

    for I := 0 to AInclude.Count - 1 do begin
      Candidate := ExpandFileName(ARoot + AInclude[I]);
      if DirectoryExists(Candidate) then begin
        AddFolder(Zip, Candidate, 'app/' + RelativeName(ARoot, IncludeTrailingPathDelimiter(Candidate)));
        ScanFolder(IncludeTrailingPathDelimiter(Candidate));
      end else if FileExists(Candidate) then
        AddSource(Candidate)
      else
        raise ETopazStandalone.CreateFmt('The included file "%s" does not exist.', [Candidate]);
    end;

    for I := 0 to Files.Count - 1 do begin
      Name := 'app/' + RelativeName(ARoot, Files[I]);
      J := Zip.Entries.Count - 1;
      while (J >= 0) and (Zip.Entries[J].ArchiveFileName <> Name) do
        Dec(J);
      if J < 0 then
        Zip.Entries.AddFileEntry(Files[I], Name);
    end;

    Packages := IncludeTrailingPathDelimiter(APackagesDir);
    if (APackagesDir <> '') and (FindFirst(Packages + '*', faDirectory, SRec) = 0) then
    try
      repeat
        Folder := Packages + SRec.Name;
        if (SRec.Name[1] <> '.') and FileExists(Folder + PathDelim + 'package.tpk') then begin
          ReadManifest(Folder + PathDelim + 'package.tpk', Name, nil);
          if Name = '' then
            Name := SRec.Name;
          Folders.Values[Name] := Folder;
        end;
      until FindNext(SRec) <> 0;
    finally
      FindClose(SRec);
    end;

    Used.AddStrings(AExtraPackages);

    I := 0;
    while I < Used.Count do begin
      Folder := Located.Values[Used[I]];
      if Folder = '' then
        Folder := Folders.Values[Used[I]];
      if Folder <> '' then begin
        AddFolder(Zip, Folder, 'packages/' + ExtractFileName(Folder) + '/');
        Required.Clear;
        ReadManifest(Folder + PathDelim + 'package.tpk', Name, Required);
        ScanFolder(Folder + PathDelim);
        for J := 0 to Required.Count - 1 do
          if Used.IndexOf(Required[J]) < 0 then
            Used.Add(Required[J]);
        J := I + 1;
        while J < Used.Count do
          if Used.IndexOf(Used[J]) < J then
            Used.Delete(J)
          else
            Inc(J);
      end;
      Inc(I);
    end;

    Manifest := TStringStream.Create('main=' + RelativeName(ARoot, AMain) + LineEnding +
      'optimization=' + AOptimization + LineEnding + 'name=' + AAppName + LineEnding);
    Zip.Entries.AddFileEntry(Manifest, ManifestName);
    Zip.SaveToStream(APayload);
  finally
    Zip.Free;
    Manifest.Free;
    Required.Free;
    Located.Free;
    Folders.Free;
    Used.Free;
    Modules.Free;
    Files.Free;
  end;
end;

procedure WriteStub(const AStub: String; ATarget: TStream);
var
  Source: TFileStream;
  Start, Count, Entry, Keep: Int64;
  Empty: QWord;
  Signed: Boolean;
begin
  Source := TFileStream.Create(AStub, fmOpenRead or fmShareDenyNone);
  try
    Keep := CertificateStart(Source);
    Signed := Keep < Source.Size;
    if FindPayload(Source, Start, Count) then
      Keep := Start;
    Entry := SecurityEntry(Source);
    Source.Position := 0;
    ATarget.CopyFrom(Source, Keep);
    if Signed and (Entry >= 0) then begin
      Empty := 0;
      ATarget.Position := Entry;
      ATarget.WriteBuffer(Empty, 8);
      ATarget.Position := ATarget.Size;
    end;
  finally
    Source.Free;
  end;
end;

procedure MakeExecutable(const AFile: String);
begin
  {$ifdef Unix}
  FpChmod(AFile, &755);
  {$endif}
end;

procedure HideConsole(AImage: TStream);
var
  Signature: Word;
  Header: LongWord;
  Subsystem: Word;
begin
  Signature := 0;
  AImage.Position := 0;
  AImage.ReadBuffer(Signature, 2);
  if LEtoN(Signature) <> $5A4D then
    exit;
  Header := 0;
  AImage.Position := $3C;
  AImage.ReadBuffer(Header, 4);
  Subsystem := NtoLE(Word(2));
  AImage.Position := LEtoN(Header) + 24 + 68;
  AImage.WriteBuffer(Subsystem, 2);
end;

procedure AppendPayload(AImage: TStream; APayload: TMemoryStream);
var
  Size: Int64;
begin
  AImage.Position := AImage.Size;
  APayload.Position := 0;
  AImage.CopyFrom(APayload, APayload.Size);
  Size := NtoLE(Int64(APayload.Size));
  AImage.WriteBuffer(Size, 8);
  AImage.WriteBuffer(PayloadMagic, 8);
end;

function Enabled(ADetails: TStrings; const AKey: String): Boolean;
begin
  Result := SameText(ADetails.Values[AKey], 'true');
end;

function EnabledByDefault(ADetails: TStrings; const AKey: String): Boolean;
begin
  Result := not SameText(ADetails.Values[AKey], 'false');
end;

procedure ApplyDefaults(ADetails: TStrings);

  procedure Fill(const AKey, AValue: String);
  begin
    if ADetails.Values[AKey] = '' then
      ADetails.Values[AKey] := AValue;
  end;

begin
  Fill('version', '1.0.0');
  Fill('build-number', '1');
  Fill('mac-category', 'public.app-category.utilities');
  Fill('linux-categories', 'Utility;');
end;

function XmlText(const AText: String): String;
begin
  Result := StringReplace(AText, '&', '&amp;', [rfReplaceAll]);
  Result := StringReplace(Result, '<', '&lt;', [rfReplaceAll]);
  Result := StringReplace(Result, '>', '&gt;', [rfReplaceAll]);
end;

procedure RunTool(const AProgram: String; const AArguments: array of String);
var
  Code: Integer;
begin
  try
    Code := ExecuteProcess(AProgram, AArguments);
  except
    on E: EOSError do
      raise ETopazStandalone.CreateFmt('Cannot start "%s": %s', [AProgram, E.Message]);
  end;
  if Code <> 0 then
    raise ETopazStandalone.CreateFmt('"%s" failed with code %d.', [AProgram, Code]);
end;

procedure SignCommand(const ACommand, AFile: String);
begin
  {$ifdef Windows}
  RunTool(GetEnvironmentVariable('COMSPEC'), ['/c', StringReplace(ACommand, '{file}', '"' + AFile + '"', [rfReplaceAll])]);
  {$else}
  RunTool('/bin/sh', ['-c', StringReplace(ACommand, '{file}', '"$0"', [rfReplaceAll]), AFile]);
  {$endif}
end;

procedure WriteTextFile(const AFile, AText: String);
var
  Target: TFileStream;
begin
  Target := TFileStream.Create(AFile, fmCreate);
  try
    if AText <> '' then
      Target.WriteBuffer(AText[1], Length(AText));
  finally
    Target.Free;
  end;
end;

procedure WriteDesktopEntry(const AResult, AName: String; AImages: TTopazIconImages; ADetails: TStrings);
var
  Picture, FileName, Script, Extra: String;

  procedure AddEntry(const AKey, AValue: String);
  var
    Safe: String;
  begin
    if AValue = '' then
      exit;
    Safe := StringReplace(AValue, '\', '\\', [rfReplaceAll]);
    Safe := StringReplace(Safe, '$', '\$', [rfReplaceAll]);
    Safe := StringReplace(Safe, '`', '\`', [rfReplaceAll]);
    Extra := Extra + AKey + '=' + Safe + #10;
  end;

begin
  Extra := '';
  AddEntry('GenericName', ADetails.Values['linux-generic-name']);
  AddEntry('Comment', ADetails.Values['description']);
  AddEntry('Categories', ADetails.Values['linux-categories']);
  AddEntry('Keywords', ADetails.Values['linux-keywords']);
  AddEntry('MimeType', ADetails.Values['linux-mime-types']);
  AddEntry('StartupWMClass', ADetails.Values['linux-wm-class']);
  if EnabledByDefault(ADetails, 'linux-startup-notify') then
    AddEntry('StartupNotify', 'true');
  FileName := ExtractFileName(AResult);
  Picture := TopazLargestPng(AImages);
  if Picture <> '' then
    WriteTextFile(AResult + '.png', Picture);
  Script := '#!/bin/sh'#10 +
    'here=$(cd "$(dirname "$0")" && pwd)'#10 +
    'apps="${XDG_DATA_HOME:-$HOME/.local/share}/applications"'#10 +
    'mkdir -p "$apps"'#10 +
    'cat > "$apps/' + FileName + '.desktop" <<END'#10 +
    '[Desktop Entry]'#10 +
    'Type=Application'#10 +
    'Name=' + AName + #10 +
    'Exec="$here/' + FileName + '"'#10 +
    'Icon=$here/' + FileName + '.png'#10 +
    'Terminal=' + BoolToStr(Enabled(ADetails, 'linux-terminal'), 'true', 'false') + #10 +
    Extra +
    'END'#10;
  if Enabled(ADetails, 'linux-autostart') then
    Script := Script + 'mkdir -p "${XDG_CONFIG_HOME:-$HOME/.config}/autostart"'#10 +
      'cp "$apps/' + FileName + '.desktop" "${XDG_CONFIG_HOME:-$HOME/.config}/autostart/"'#10;
  WriteTextFile(AResult + '-install.sh', Script);
  MakeExecutable(AResult + '-install.sh');
end;

procedure CopyTree(const ASource, ATarget: String);
var
  SRec: TSearchRec;
  Input, Output: TFileStream;
begin
  if DirectoryExists(ASource) then begin
    if not ForceDirectories(ATarget) then
      raise ETopazStandalone.CreateFmt('Cannot create the folder "%s".', [ATarget]);
    if FindFirst(IncludeTrailingPathDelimiter(ASource) + '*', faAnyFile, SRec) = 0 then
    try
      repeat
        if (SRec.Name <> '.') and (SRec.Name <> '..') then
          CopyTree(IncludeTrailingPathDelimiter(ASource) + SRec.Name,
            IncludeTrailingPathDelimiter(ATarget) + SRec.Name);
      until FindNext(SRec) <> 0;
    finally
      FindClose(SRec);
    end;
    exit;
  end;
  Input := TFileStream.Create(ASource, fmOpenRead or fmShareDenyNone);
  try
    Output := TFileStream.Create(ATarget, fmCreate);
    try
      if Input.Size > 0 then
        Output.CopyFrom(Input, Input.Size);
    finally
      Output.Free;
    end;
  finally
    Input.Free;
  end;
end;

procedure RunInFolder(const ACommand, AFolder: String);
var
  Previous: String;
begin
  Previous := GetCurrentDir;
  SetCurrentDir(AFolder);
  try
    {$ifdef Windows}
    RunTool(GetEnvironmentVariable('COMSPEC'), ['/c', ACommand]);
    {$else}
    RunTool('/bin/sh', ['-c', ACommand]);
    {$endif}
  finally
    SetCurrentDir(Previous);
  end;
end;

function WindowsVersion(ADetails: TStrings; const AName: String): AnsiString;
var
  Texts: TStringList;
  Version, Product: String;
begin
  Result := '';
  if (ADetails.Values['version'] + ADetails.Values['company'] + ADetails.Values['description'] +
    ADetails.Values['copyright'] + ADetails.Values['win-product-name'] + ADetails.Values['win-file-version'] +
    ADetails.Values['win-trademarks']) = '' then
    exit;
  Version := ADetails.Values['win-file-version'];
  if Version = '' then
    Version := ADetails.Values['version'];
  if Version = '' then
    Version := '1.0';
  Product := ADetails.Values['win-product-name'];
  if Product = '' then
    Product := AName;
  Texts := TStringList.Create;
  try
    Texts.Values['CompanyName'] := ADetails.Values['company'];
    if ADetails.Values['description'] <> '' then
      Texts.Values['FileDescription'] := ADetails.Values['description']
    else
      Texts.Values['FileDescription'] := Product;
    Texts.Values['FileVersion'] := Version;
    Texts.Values['InternalName'] := AName;
    Texts.Values['LegalCopyright'] := ADetails.Values['copyright'];
    Texts.Values['LegalTrademarks'] := ADetails.Values['win-trademarks'];
    Texts.Values['OriginalFilename'] := AName + '.exe';
    Texts.Values['ProductName'] := Product;
    if ADetails.Values['version'] <> '' then
      Texts.Values['ProductVersion'] := ADetails.Values['version']
    else
      Texts.Values['ProductVersion'] := Version;
    Result := TopazVersionResource(Version, StrToIntDef(ADetails.Values['build-number'], 0), Texts);
  finally
    Texts.Free;
  end;
end;

function WindowsManifest(ADetails: TStrings): AnsiString;
var
  Level, Dpi, Settings: String;
begin
  Result := '';
  Level := LowerCase(ADetails.Values['win-execution-level']);
  Dpi := LowerCase(ADetails.Values['win-dpi']);
  if (Level <> 'highestavailable') and (Level <> 'requireadministrator') then
    Level := 'asInvoker'
  else if Level = 'highestavailable' then
    Level := 'highestAvailable'
  else
    Level := 'requireAdministrator';
  Settings := '';
  if (Dpi = '') or (Dpi = 'permonitor') then
    Settings := '<dpiAware xmlns="http://schemas.microsoft.com/SMI/2005/WindowsSettings">true/pm</dpiAware>' +
      '<dpiAwareness xmlns="http://schemas.microsoft.com/SMI/2016/WindowsSettings">PerMonitorV2,PerMonitor</dpiAwareness>'
  else if Dpi = 'system' then
    Settings := '<dpiAware xmlns="http://schemas.microsoft.com/SMI/2005/WindowsSettings">true</dpiAware>';
  if EnabledByDefault(ADetails, 'win-long-paths') then
    Settings := Settings + '<longPathAware xmlns="http://schemas.microsoft.com/SMI/2016/WindowsSettings">true</longPathAware>';
  if EnabledByDefault(ADetails, 'win-utf8') then
    Settings := Settings + '<activeCodePage xmlns="http://schemas.microsoft.com/SMI/2019/WindowsSettings">UTF-8</activeCodePage>';
  Result := '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>' +
    '<assembly xmlns="urn:schemas-microsoft-com:asm.v1" manifestVersion="1.0">' +
    '<dependency><dependentAssembly><assemblyIdentity type="win32" name="Microsoft.Windows.Common-Controls" ' +
    'version="6.0.0.0" processorArchitecture="*" publicKeyToken="6595b64144ccf1df" language="*"/>' +
    '</dependentAssembly></dependency>' +
    '<compatibility xmlns="urn:schemas-microsoft-com:compatibility.v1"><application>' +
    '<supportedOS Id="{8e0f7a12-bfb3-4fe8-b9a5-48fd50a15a9a}"/></application></compatibility>' +
    '<trustInfo xmlns="urn:schemas-microsoft-com:asm.v3"><security><requestedPrivileges>' +
    '<requestedExecutionLevel level="' + Level + '" uiAccess="false"/>' +
    '</requestedPrivileges></security></trustInfo>';
  if Settings <> '' then
    Result := Result + '<application xmlns="urn:schemas-microsoft-com:asm.v3"><windowsSettings>' +
      Settings + '</windowsSettings></application>';
  Result := Result + '</assembly>';
end;

procedure WriteBundle(const ABundle, AName, AStub: String; APayload: TMemoryStream; ADetails: TStrings);
var
  Contents, Binary, Identifier, Extension: String;
  Image: TFileStream;
  Info: TStringList;
  {$ifdef Darwin}
  Arguments: array of String;
  {$endif}

  procedure AddText(const ADetail, AKey: String);
  begin
    if ADetails.Values[ADetail] <> '' then
      Info.Add('<key>' + AKey + '</key><string>' + XmlText(ADetails.Values[ADetail]) + '</string>');
  end;

begin
  Contents := ABundle + '/Contents/';
  if not ForceDirectories(Contents + 'MacOS') or not ForceDirectories(Contents + 'Resources') then
    raise ETopazStandalone.CreateFmt('Cannot create the folder "%s".', [ABundle]);
  Binary := Contents + 'MacOS/' + AName;
  DeleteFile(Binary);
  Image := TFileStream.Create(Binary, fmCreate);
  try
    WriteStub(AStub, Image);
  finally
    Image.Free;
  end;
  MakeExecutable(Binary);
  APayload.SaveToFile(Contents + 'Resources/' + PayloadName);
  Info := TStringList.Create;
  try
    Info.Add('<?xml version="1.0" encoding="UTF-8"?>');
    Info.Add('<plist version="1.0"><dict>');
    Info.Add('<key>CFBundleExecutable</key><string>' + XmlText(AName) + '</string>');
    Info.Add('<key>CFBundleName</key><string>' + XmlText(AName) + '</string>');
    Identifier := ADetails.Values['identifier'];
    if Identifier = '' then
      Identifier := 'dev.topaz.app.' + StringReplace(AName, ' ', '-', [rfReplaceAll]);
    Info.Add('<key>CFBundleIdentifier</key><string>' + XmlText(Identifier) + '</string>');
    AddText('version', 'CFBundleShortVersionString');
    if ADetails.Values['build-number'] <> '' then
      AddText('build-number', 'CFBundleVersion')
    else
      AddText('version', 'CFBundleVersion');
    if ADetails.Values['copyright'] <> '' then
      Info.Add('<key>NSHumanReadableCopyright</key><string>' + XmlText(ADetails.Values['copyright']) + '</string>');
    AddText('mac-display-name', 'CFBundleDisplayName');
    AddText('description', 'CFBundleGetInfoString');
    AddText('mac-minimum-system', 'LSMinimumSystemVersion');
    AddText('mac-category', 'LSApplicationCategoryType');
    AddText('mac-camera-usage', 'NSCameraUsageDescription');
    AddText('mac-microphone-usage', 'NSMicrophoneUsageDescription');
    if Enabled(ADetails, 'mac-agent') then
      Info.Add('<key>LSUIElement</key><true/>');
    if Enabled(ADetails, 'mac-single-instance') then
      Info.Add('<key>LSMultipleInstancesProhibited</key><true/>');
    if Enabled(ADetails, 'mac-light-only') then
      Info.Add('<key>NSRequiresAquaSystemAppearance</key><true/>');
    if ADetails.Values['mac-url-scheme'] <> '' then
      Info.Add('<key>CFBundleURLTypes</key><array><dict><key>CFBundleURLName</key><string>' +
        XmlText(Identifier) + '</string><key>CFBundleURLSchemes</key><array><string>' +
        XmlText(ADetails.Values['mac-url-scheme']) + '</string></array></dict></array>');
    if ADetails.Values['mac-document-extensions'] <> '' then begin
      Info.Add('<key>CFBundleDocumentTypes</key><array><dict>');
      Info.Add('<key>CFBundleTypeName</key><string>' + XmlText(AName) + '</string>');
      Info.Add('<key>CFBundleTypeRole</key><string>Editor</string>');
      Info.Add('<key>CFBundleTypeExtensions</key><array>');
      for Extension in ADetails.Values['mac-document-extensions'].Split([',']) do
        if Trim(Extension) <> '' then
          Info.Add('<string>' + XmlText(Trim(Extension).TrimLeft(['.'])) + '</string>');
      Info.Add('</array></dict></array>');
    end;
    if ADetails.Values['icon'] <> '' then begin
      TopazWriteIcns(TopazLoadIcon(ADetails.Values['icon']), Contents + 'Resources/app.icns');
      Info.Add('<key>CFBundleIconFile</key><string>app.icns</string>');
    end;
    Info.Add('<key>CFBundlePackageType</key><string>APPL</string>');
    if Enabled(ADetails, 'mac-low-resolution') then
      Info.Add('<key>NSHighResolutionCapable</key><false/>')
    else
      Info.Add('<key>NSHighResolutionCapable</key><true/>');
    Info.Add('</dict></plist>');
    Info.SaveToFile(Contents + 'Info.plist');
  finally
    Info.Free;
  end;
  {$ifdef Darwin}
  Identifier := ADetails.Values['sign'];
  if Identifier = '' then
    Identifier := '-';
  Arguments := ['--force', '--deep', '-s', Identifier];
  if Enabled(ADetails, 'mac-hardened-runtime') then
    Arguments := Concat(Arguments, ['--options', 'runtime']);
  if ADetails.Values['mac-entitlements'] <> '' then
    Arguments := Concat(Arguments, ['--entitlements', ADetails.Values['mac-entitlements']]);
  Arguments := Concat(Arguments, [ABundle]);
  RunTool('/usr/bin/codesign', Arguments);
  {$endif}
end;

function HostTarget: String;
begin
  {$if defined(Windows)}
  Result := 'windows';
  {$elseif defined(Darwin)}
  Result := 'macos';
  {$else}
  Result := 'linux';
  {$endif}
end;

function ImageTarget(AImage: TStream): String;
var
  Magic: array[0..3] of Byte;
begin
  Result := '';
  if AImage.Size < 4 then
    exit;
  AImage.Position := 0;
  AImage.ReadBuffer(Magic, 4);
  if (Magic[0] = $4D) and (Magic[1] = $5A) then
    Result := 'windows'
  else if (Magic[0] = $7F) and (Magic[1] = $45) and (Magic[2] = $4C) and (Magic[3] = $46) then
    Result := 'linux'
  else if ((Magic[0] in [$CF, $CE]) and (Magic[1] = $FA) and (Magic[2] = $ED) and (Magic[3] = $FE)) or
    ((Magic[0] = $CA) and (Magic[1] = $FE) and (Magic[2] = $BA) and (Magic[3] = $BE)) then
    Result := 'macos';
end;

function FindStub(const ATarget: String): String;
var
  Name, Folders, Folder: String;
begin
  if (ATarget = '') or (ATarget = HostTarget) then
    exit(ExecutableFile);
  if (ATarget <> 'windows') and (ATarget <> 'linux') and (ATarget <> 'macos') then
    raise ETopazStandalone.CreateFmt('Unknown target "%s"; use windows, linux or macos.', [ATarget]);
  Name := 'topaz';
  if ATarget = 'windows' then
    Name := 'topaz.exe';
  Folders := GetEnvironmentVariable('TOPAZ_STUBS');
  if Folders <> '' then
    Folders := Folders + PathSeparator;
  Folder := ExtractFilePath(ExecutableFile);
  Folders := Folders + Folder + 'stubs' + PathSeparator + Folder + '..' + PathDelim + 'stubs';
  for Folder in Folders.Split([PathSeparator]) do begin
    Result := ExpandFileName(IncludeTrailingPathDelimiter(Folder) + ATarget + PathDelim + Name);
    if FileExists(Result) then
      exit;
  end;
  raise ETopazStandalone.CreateFmt('No interpreter for %s. Put a %s build of Topaz at "%s".',
    [ATarget, ATarget, ExpandFileName(ExtractFilePath(ExecutableFile) + '..' + PathDelim + 'stubs' +
    PathDelim + ATarget + PathDelim + Name)]);
end;

function TopazStandaloneBuild(const AInput, AOutput, APackagesDir, AStub, ATarget: String): String;
var
  Input, Root, Main, Name, Kind, Stub, Line, Value, Optimization, Target, Platform, Display: String;
  Project, Include, Packages, Details: TStringList;
  Payload, Image: TMemoryStream;
  Windowed: Boolean;
  Images: TTopazIconImages;
  Copies: TStringList;
  Key, Source: String;
  I, At: SizeInt;
begin
  Input := ExpandFileName(AInput);
  if not FileExists(Input) then
    raise ETopazStandalone.CreateFmt('"%s" does not exist.', [Input]);
  Root := ExtractFilePath(Input);
  Main := Input;
  Name := ChangeFileExt(ExtractFileName(Input), '');
  Kind := 'console';
  Result := '';
  Target := LowerCase(ATarget);

  Optimization := '';
  Include := TStringList.Create;
  Packages := TStringList.Create;
  Details := TStringList.Create;
  Payload := TMemoryStream.Create;
  Image := TMemoryStream.Create;
  Copies := TStringList.Create;
  try
    if SameText(ExtractFileExt(Input), '.tpzproj') then begin
      Main := '';
      Project := TStringList.Create;
      try
        Project.LoadFromFile(Input);
        for I := 0 to Project.Count - 1 do begin
          Line := Trim(Project[I]);
          At := Pos('=', Line);
          if (At = 0) or (Line[1] = '#') then
            continue;
          Value := Trim(Copy(Line, At + 1, MaxInt));
          Line := Trim(Line);
          case LowerCase(Trim(Copy(Line, 1, At - 1))) of
            'optimization': Optimization := Value;
            'package': if Value <> '' then Packages.Add(Value);
            'version', 'identifier', 'copyright', 'sign', 'sign-command', 'build-number', 'description',
            'company', 'prebuild-command':
              Details.Values[LowerCase(Trim(Copy(Line, 1, At - 1)))] := Value;
            'copy': if Value <> '' then Copies.Add(NativePath(Value));
            'icon': if Value <> '' then Details.Values['icon'] := ExpandFileName(Root + NativePath(Value));
            'target': if (Target = '') and not SameText(Value, 'current') then Target := LowerCase(Value);
            'name': Name := Trim(Copy(Line, At + 1, MaxInt));
            'kind': Kind := LowerCase(Trim(Copy(Line, At + 1, MaxInt)));
            'main': Main := ExpandFileName(Root + NativePath(Value));
            'output': if Value <> '' then
              Result := ExpandFileName(Root + NativePath(Value));
            'include': Include.Add(NativePath(Value));
          else
            Key := LowerCase(Trim(Copy(Line, 1, At - 1)));
            if (Pos('mac-', Key) = 1) or (Pos('win-', Key) = 1) or (Pos('linux-', Key) = 1) then
              Details.Values[Key] := Value;
          end;
        end;
      finally
        Project.Free;
      end;
      if (Main = '') or not FileExists(Main) then
        raise ETopazStandalone.CreateFmt('The project "%s" has no main file.', [Input]);
      if Kind = 'package' then
        raise ETopazStandalone.Create('A package cannot be built into an executable.');
      if Result = '' then
        Result := Root + 'build' + PathDelim + Name;
      if (Target <> '') and (Target <> HostTarget) then
        Result := ExtractFilePath(Result) + Target + PathDelim + ExtractFileName(Result);
    end;
    if AOutput <> '' then
      Result := ExpandFileName(AOutput);
    if Result = '' then
      Result := Root + Name;

    ApplyDefaults(Details);
    if Details.Values['mac-entitlements'] <> '' then
      Details.Values['mac-entitlements'] := ExpandFileName(Root + NativePath(Details.Values['mac-entitlements']));
    if Details.Values['prebuild-command'] <> '' then
      RunInFolder(Details.Values['prebuild-command'], Root);

    Stub := AStub;
    if Stub = '' then
      Stub := FindStub(Target);
    if not FileExists(Stub) then
      raise ETopazStandalone.CreateFmt('"%s" does not exist.', [Stub]);

    Images := nil;
    if Details.Values['icon'] <> '' then
      Images := TopazLoadIcon(Details.Values['icon']);

    Display := Name;
    if SameText(Kind, 'gui') then begin
      if (Target = 'macos') or ((Target = '') and (HostTarget = 'macos')) then
        Display := Details.Values['mac-display-name']
      else if (Target = 'windows') or ((Target = '') and (HostTarget = 'windows')) then
        Display := Details.Values['win-product-name'];
      if Display = '' then
        Display := Name;
    end;
    PackProgram(Root, Main, Optimization, Display, Include, Packages, APackagesDir, Payload);

    WriteStub(Stub, Image);
    Platform := ImageTarget(Image);
    if Platform = '' then
      raise ETopazStandalone.CreateFmt('"%s" is not an executable.', [Stub]);
    Windowed := Kind = 'gui';
    if (Platform = 'windows') and not SameText(ExtractFileExt(Result), '.exe') then
      Result := Result + '.exe';

    if not ForceDirectories(ExtractFilePath(Result)) then
      raise ETopazStandalone.CreateFmt('Cannot create the folder "%s".', [ExtractFilePath(Result)]);

    if Windowed and (Platform = 'macos') then begin
      if not SameText(ExtractFileExt(Result), '.app') then
        Result := Result + '.app';
      WriteBundle(Result, ChangeFileExt(ExtractFileName(Result), ''), Stub, Payload, Details);
    end else begin
      if Platform = 'windows' then begin
        TopazSetExeResources(Image, Images, WindowsVersion(Details, Name), WindowsManifest(Details));
        if Windowed and not Enabled(Details, 'win-console') then
          HideConsole(Image);
      end;
      AppendPayload(Image, Payload);
      DeleteFile(Result);
      Image.SaveToFile(Result);
      MakeExecutable(Result);
      if Windowed and (Platform = 'linux') then
        WriteDesktopEntry(Result, Name, Images, Details);
    end;
    for I := 0 to Copies.Count - 1 do begin
      Source := ExpandFileName(Root + ExcludeTrailingPathDelimiter(Copies[I]));
      if not FileExists(Source) and not DirectoryExists(Source) then
        raise ETopazStandalone.CreateFmt('The included file "%s" does not exist.', [Source]);
      CopyTree(Source, ExtractFilePath(Result) + ExtractFileName(Source));
    end;
    if (Platform = 'windows') and (Details.Values['win-sign-command'] <> '') then
      SignCommand(Details.Values['win-sign-command'], Result);
    if Details.Values['sign-command'] <> '' then
      SignCommand(Details.Values['sign-command'], Result);
  finally
    Image.Free;
    Payload.Free;
    Include.Free;
    Packages.Free;
    Details.Free;
    Copies.Free;
  end;
end;

end.
