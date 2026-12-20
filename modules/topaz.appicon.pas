unit Topaz.AppIcon;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes;

type
  ETopazAppIcon = class(Exception);

  TTopazIconImage = record
    Size: Integer;
    Data: AnsiString;
  end;
  TTopazIconImages = array of TTopazIconImage;

function TopazLoadIcon(const AFile: String): TTopazIconImages;
function TopazLargestPng(const AImages: TTopazIconImages): AnsiString;
procedure TopazWriteIcns(const AImages: TTopazIconImages; const AFile: String);
procedure TopazSetExeIcon(AImage: TMemoryStream; const AImages: TTopazIconImages);
procedure TopazSetExeResources(AImage: TMemoryStream; const AImages: TTopazIconImages;
  const AVersion, AManifest: AnsiString);
function TopazVersionResource(const AFileVersion: String; ABuild: Integer; AStrings: TStrings): AnsiString;

implementation

const
  PngSignature = #137'PNG'#13#10#26#10;
  RtIcon = 3;
  RtGroupIcon = 14;
  RtVersion = 16;
  RtManifest = 24;
  EnglishLanguage = 1033;

type
  TResource = record
    TypeName, Name: UnicodeString;
    TypeId, Id, Language, CodePage: LongWord;
    Data: AnsiString;
  end;
  TResources = array of TResource;

  TSection = packed record
    Name: array[0..7] of AnsiChar;
    VirtualSize, VirtualAddress, RawSize, RawPointer, Relocations, LineNumbers: LongWord;
    RelocationCount, LineCount: Word;
    Flags: LongWord;
  end;

function IsPng(const AData: AnsiString): Boolean;
begin
  Result := Copy(AData, 1, 8) = PngSignature;
end;

function BigLong(const AData: AnsiString; AAt: SizeInt): LongWord;
begin
  Result := (LongWord(Ord(AData[AAt])) shl 24) or (LongWord(Ord(AData[AAt + 1])) shl 16) or
    (LongWord(Ord(AData[AAt + 2])) shl 8) or LongWord(Ord(AData[AAt + 3]));
end;

function LittleWord(const AData: AnsiString; AAt: SizeInt): Word;
begin
  Result := Ord(AData[AAt]) or (Ord(AData[AAt + 1]) shl 8);
end;

function LittleLong(const AData: AnsiString; AAt: SizeInt): LongWord;
begin
  Result := LittleWord(AData, AAt) or (LongWord(LittleWord(AData, AAt + 2)) shl 16);
end;

function WordText(AValue: Word): AnsiString;
begin
  Result := AnsiChar(AValue and $FF) + AnsiChar(AValue shr 8);
end;

function LongText(AValue: LongWord): AnsiString;
begin
  Result := WordText(AValue and $FFFF) + WordText(AValue shr 16);
end;

function BigText(AValue: LongWord): AnsiString;
begin
  Result := AnsiChar(AValue shr 24) + AnsiChar((AValue shr 16) and $FF) +
    AnsiChar((AValue shr 8) and $FF) + AnsiChar(AValue and $FF);
end;

procedure AddImage(var AImages: TTopazIconImages; ASize: Integer; const AData: AnsiString);
begin
  SetLength(AImages, Length(AImages) + 1);
  AImages[High(AImages)].Size := ASize;
  AImages[High(AImages)].Data := AData;
end;

function TopazLoadIcon(const AFile: String): TTopazIconImages;
var
  Source: TFileStream;
  Data, Part: AnsiString;
  I, Count, Size: Integer;
  At, Length32, Offset: LongWord;
begin
  Result := nil;
  if not FileExists(AFile) then
    raise ETopazAppIcon.CreateFmt('The icon "%s" does not exist.', [AFile]);
  Source := TFileStream.Create(AFile, fmOpenRead or fmShareDenyWrite);
  try
    SetLength(Data, Source.Size);
    if Data <> '' then
      Source.ReadBuffer(Data[1], Length(Data));
  finally
    Source.Free;
  end;

  if IsPng(Data) and (Length(Data) >= 24) then
    AddImage(Result, BigLong(Data, 17), Data)
  else if (Copy(Data, 1, 4) = 'icns') then begin
    At := 9;
    while At + 7 <= LongWord(Length(Data)) do begin
      Length32 := BigLong(Data, At + 4);
      if (Length32 < 8) or (At + Length32 - 1 > LongWord(Length(Data))) then
        break;
      Part := Copy(Data, At + 8, Length32 - 8);
      if IsPng(Part) and (Length(Part) >= 24) then
        AddImage(Result, BigLong(Part, 17), Part);
      Inc(At, Length32);
    end;
  end else if Copy(Data, 1, 4) = #0#0#1#0 then begin
    Count := LittleWord(Data, 5);
    for I := 0 to Count - 1 do begin
      At := 7 + I * 16;
      if At + 15 > LongWord(Length(Data)) then
        break;
      Size := Ord(Data[At]);
      if Size = 0 then
        Size := 256;
      Length32 := LittleLong(Data, At + 8);
      Offset := LittleLong(Data, At + 12);
      if Offset + Length32 <= LongWord(Length(Data)) then
        AddImage(Result, Size, Copy(Data, Offset + 1, Length32));
    end;
  end;

  if Length(Result) = 0 then
    raise ETopazAppIcon.CreateFmt('"%s" is not a PNG, ICO or ICNS icon.', [AFile]);
end;

function TopazLargestPng(const AImages: TTopazIconImages): AnsiString;
var
  I, Best: Integer;
begin
  Result := '';
  Best := 0;
  for I := 0 to High(AImages) do
    if IsPng(AImages[I].Data) and (AImages[I].Size > Best) then begin
      Best := AImages[I].Size;
      Result := AImages[I].Data;
    end;
end;

procedure TopazWriteIcns(const AImages: TTopazIconImages; const AFile: String);
var
  Body, Kind: AnsiString;
  I: Integer;
  Target: TFileStream;
begin
  Body := '';
  for I := 0 to High(AImages) do begin
    if not IsPng(AImages[I].Data) then
      continue;
    case AImages[I].Size of
      16: Kind := 'icp4';
      32: Kind := 'ic11';
      64: Kind := 'ic12';
      128: Kind := 'ic07';
      256: Kind := 'ic08';
      1024: Kind := 'ic10';
    else
      Kind := 'ic09';
    end;
    Body := Body + Kind + BigText(Length(AImages[I].Data) + 8) + AImages[I].Data;
  end;
  if Body = '' then
    raise ETopazAppIcon.Create('A macOS icon needs a PNG image.');
  Body := 'icns' + BigText(Length(Body) + 8) + Body;
  Target := TFileStream.Create(AFile, fmCreate);
  try
    Target.WriteBuffer(Body[1], Length(Body));
  finally
    Target.Free;
  end;
end;

function ReadText(AImage: TStream; AAt: Int64; ACount: LongWord): AnsiString;
begin
  if (AAt < 0) or (AAt + ACount > AImage.Size) then
    raise ETopazAppIcon.Create('The resources of the Windows executable are damaged.');
  SetLength(Result, ACount);
  AImage.Position := AAt;
  if ACount > 0 then
    AImage.ReadBuffer(Result[1], ACount);
end;

function ReadWordAt(AImage: TStream; AAt: Int64): Word;
begin
  Result := LittleWord(ReadText(AImage, AAt, 2), 1);
end;

function ReadLongAt(AImage: TStream; AAt: Int64): LongWord;
begin
  Result := LittleLong(ReadText(AImage, AAt, 4), 1);
end;

procedure WriteLongAt(AImage: TStream; AAt: Int64; AValue: LongWord);
var
  Text: AnsiString;
begin
  Text := LongText(AValue);
  AImage.Position := AAt;
  AImage.WriteBuffer(Text[1], 4);
end;

procedure ReadTree(AImage: TStream; ABase: Int64; ATreeRva, ARawDelta: Int64; AOffset: LongWord;
  ALevel: Integer; var ACurrent: TResource; var AList: TResources);
var
  Count, I, J, Len: Integer;
  Entry, NameField, Target: LongWord;
  Name: UnicodeString;
  Id, DataAt: LongWord;
begin
  if ALevel > 2 then
    exit;
  Count := ReadWordAt(AImage, ABase + AOffset + 12) + ReadWordAt(AImage, ABase + AOffset + 14);
  for I := 0 to Count - 1 do begin
    Entry := AOffset + 16 + I * 8;
    NameField := ReadLongAt(AImage, ABase + Entry);
    Target := ReadLongAt(AImage, ABase + Entry + 4);
    Name := '';
    Id := 0;
    if NameField and $80000000 <> 0 then begin
      Len := ReadWordAt(AImage, ABase + (NameField and $7FFFFFFF));
      SetLength(Name, Len);
      for J := 1 to Len do
        Name[J] := WideChar(ReadWordAt(AImage, ABase + (NameField and $7FFFFFFF) + J * 2));
    end else
      Id := NameField;
    case ALevel of
      0: begin
        ACurrent.TypeName := Name;
        ACurrent.TypeId := Id;
      end;
      1: begin
        ACurrent.Name := Name;
        ACurrent.Id := Id;
      end;
      2: ACurrent.Language := Id;
    end;
    if Target and $80000000 <> 0 then
      ReadTree(AImage, ABase, ATreeRva, ARawDelta, Target and $7FFFFFFF, ALevel + 1, ACurrent, AList)
    else begin
      DataAt := ReadLongAt(AImage, ABase + Target);
      ACurrent.Data := ReadText(AImage, Int64(DataAt) - ARawDelta, ReadLongAt(AImage, ABase + Target + 4));
      ACurrent.CodePage := ReadLongAt(AImage, ABase + Target + 8);
      SetLength(AList, Length(AList) + 1);
      AList[High(AList)] := ACurrent;
    end;
  end;
end;

function CompareKey(const AName: UnicodeString; AId: LongWord; const BName: UnicodeString; BId: LongWord): Integer;
begin
  if (AName <> '') and (BName = '') then
    exit(-1);
  if (AName = '') and (BName <> '') then
    exit(1);
  if AName <> '' then
    exit(UnicodeCompareStr(UnicodeUpperCase(AName), UnicodeUpperCase(BName)));
  if AId < BId then
    exit(-1);
  if AId > BId then
    exit(1);
  Result := 0;
end;

function CompareResource(const A, B: TResource): Integer;
begin
  Result := CompareKey(A.TypeName, A.TypeId, B.TypeName, B.TypeId);
  if Result = 0 then
    Result := CompareKey(A.Name, A.Id, B.Name, B.Id);
  if Result = 0 then
    Result := CompareKey('', A.Language, '', B.Language);
end;

procedure SortResources(var AList: TResources);
var
  I, J: Integer;
  Item: TResource;
begin
  for I := 1 to High(AList) do begin
    Item := AList[I];
    J := I - 1;
    while (J >= 0) and (CompareResource(AList[J], Item) > 0) do begin
      AList[J + 1] := AList[J];
      Dec(J);
    end;
    AList[J + 1] := Item;
  end;
end;

function BuildSection(const AList: TResources; ARva: LongWord): AnsiString;
var
  Types, Names: array of Integer;
  TypeDirs, NameDirs: array of LongWord;
  I, J, N, T, DataEntries, Strings, DataAt: Integer;
  Output: AnsiString;
  StringPool: AnsiString;
  Offset: LongWord;

  function SameType(A, B: Integer): Boolean;
  begin
    Result := CompareKey(AList[A].TypeName, AList[A].TypeId, AList[B].TypeName, AList[B].TypeId) = 0;
  end;

  function SameName(A, B: Integer): Boolean;
  begin
    Result := SameType(A, B) and (CompareKey(AList[A].Name, AList[A].Id, AList[B].Name, AList[B].Id) = 0);
  end;

  function KeyField(const AName: UnicodeString; AId: LongWord): LongWord;
  var
    K: Integer;
  begin
    if AName = '' then
      exit(AId);
    Result := $80000000 or LongWord(Strings + Length(StringPool));
    StringPool := StringPool + WordText(Length(AName));
    for K := 1 to Length(AName) do
      StringPool := StringPool + WordText(Ord(AName[K]));
  end;

  function Header(ANamed, AIds: Integer): AnsiString;
  begin
    Result := LongText(0) + LongText(0) + LongText(0) + WordText(ANamed) + WordText(AIds);
  end;

var
  Root, TypeText, NameText, Entries, Blobs: AnsiString;
  Named, Ids, TypeEnd, NameEnd: Integer;
begin
  Types := nil;
  Names := nil;
  for I := 0 to High(AList) do begin
    if (I = 0) or not SameType(I, I - 1) then begin
      SetLength(Types, Length(Types) + 1);
      Types[High(Types)] := I;
    end;
    if (I = 0) or not SameName(I, I - 1) then begin
      SetLength(Names, Length(Names) + 1);
      Names[High(Names)] := I;
    end;
  end;

  Offset := 16 + 8 * Length(Types);
  SetLength(TypeDirs, Length(Types));
  for T := 0 to High(Types) do begin
    TypeDirs[T] := Offset;
    Inc(Offset, 16);
    for N := 0 to High(Names) do
      if SameType(Names[N], Types[T]) then
        Inc(Offset, 8);
  end;
  SetLength(NameDirs, Length(Names));
  for N := 0 to High(Names) do begin
    NameDirs[N] := Offset;
    Inc(Offset, 16);
    for I := 0 to High(AList) do
      if SameName(I, Names[N]) then
        Inc(Offset, 8);
  end;
  DataEntries := Offset;
  Strings := DataEntries + 16 * Length(AList);

  StringPool := '';
  Named := 0;
  Ids := 0;
  Root := '';
  for T := 0 to High(Types) do begin
    if AList[Types[T]].TypeName <> '' then
      Inc(Named)
    else
      Inc(Ids);
    Root := Root + LongText(KeyField(AList[Types[T]].TypeName, AList[Types[T]].TypeId)) +
      LongText($80000000 or TypeDirs[T]);
  end;
  Root := Header(Named, Ids) + Root;

  TypeText := '';
  for T := 0 to High(Types) do begin
    Named := 0;
    Ids := 0;
    Entries := '';
    for N := 0 to High(Names) do
      if SameType(Names[N], Types[T]) then begin
        if AList[Names[N]].Name <> '' then
          Inc(Named)
        else
          Inc(Ids);
        Entries := Entries + LongText(KeyField(AList[Names[N]].Name, AList[Names[N]].Id)) +
          LongText($80000000 or NameDirs[N]);
      end;
    TypeText := TypeText + Header(Named, Ids) + Entries;
  end;

  NameText := '';
  for N := 0 to High(Names) do begin
    Ids := 0;
    Entries := '';
    for I := 0 to High(AList) do
      if SameName(I, Names[N]) then begin
        Inc(Ids);
        Entries := Entries + LongText(AList[I].Language) + LongText(DataEntries + 16 * I);
      end;
    NameText := NameText + Header(0, Ids) + Entries;
  end;

  while (Strings + Length(StringPool)) mod 8 <> 0 do
    StringPool := StringPool + #0;
  DataAt := Strings + Length(StringPool);
  Entries := '';
  Blobs := '';
  for J := 0 to High(AList) do begin
    Entries := Entries + LongText(ARva + LongWord(DataAt + Length(Blobs))) + LongText(Length(AList[J].Data)) +
      LongText(AList[J].CodePage) + LongText(0);
    Blobs := Blobs + AList[J].Data;
    while Length(Blobs) mod 8 <> 0 do
      Blobs := Blobs + #0;
  end;
  Output := Root + TypeText + NameText + Entries + StringPool + Blobs;
  Result := Output;
end;

function AlignUp(AValue, AStep: Int64): Int64;
begin
  if AStep <= 0 then
    exit(AValue);
  Result := (AValue + AStep - 1) div AStep * AStep;
end;

function WideText(const AText: String): AnsiString;
var
  Wide: UnicodeString;
  I: SizeInt;
begin
  Wide := UTF8Decode(AText);
  Result := '';
  for I := 1 to Length(Wide) do
    Result := Result + WordText(Ord(Wide[I]));
  Result := Result + WordText(0);
end;

function PadFour(const AData: AnsiString): AnsiString;
begin
  Result := AData;
  while Length(Result) mod 4 <> 0 do
    Result := Result + #0;
end;

function VersionBlock(const AKey: String; const AValue: AnsiString; AValueLength, AType: Word;
  const AChildren: AnsiString): AnsiString;
var
  Head: AnsiString;
begin
  Head := PadFour(WordText(0) + WordText(AValueLength) + WordText(AType) + WideText(AKey));
  Result := Head + AValue;
  if AChildren <> '' then
    Result := PadFour(Result) + AChildren;
  Result[1] := AnsiChar(Length(Result) and $FF);
  Result[2] := AnsiChar(Length(Result) shr 8);
end;

function TopazVersionResource(const AFileVersion: String; ABuild: Integer; AStrings: TStrings): AnsiString;
var
  Parts: TStringArray;
  Numbers: array[0..3] of Word;
  Fixed, Entries, Name, Value, Table, Translation: AnsiString;
  High32, Low32: LongWord;
  I: Integer;
begin
  Parts := AFileVersion.Split(['.']);
  for I := 0 to 3 do
    if I <= System.High(Parts) then
      Numbers[I] := StrToIntDef(Trim(Parts[I]), 0)
    else
      Numbers[I] := 0;
  if (Length(Parts) < 4) and (ABuild > 0) then
    Numbers[3] := ABuild;
  High32 := (LongWord(Numbers[0]) shl 16) or Numbers[1];
  Low32 := (LongWord(Numbers[2]) shl 16) or Numbers[3];
  Fixed := LongText($FEEF04BD) + LongText($00010000) + LongText(High32) + LongText(Low32) +
    LongText(High32) + LongText(Low32) + LongText($3F) + LongText(0) + LongText($40004) +
    LongText(1) + LongText(0) + LongText(0) + LongText(0);
  Entries := '';
  for I := 0 to AStrings.Count - 1 do begin
    Name := AStrings.Names[I];
    Value := AStrings.ValueFromIndex[I];
    if Value = '' then
      continue;
    Entries := PadFour(Entries) + VersionBlock(Name, WideText(Value),
      Length(WideText(Value)) div 2, 1, '');
  end;
  Table := VersionBlock('040904B0', '', 0, 1, Entries);
  Translation := VersionBlock('Translation', WordText($0409) + WordText($04B0), 4, 0, '');
  Result := VersionBlock('VS_VERSION_INFO', Fixed, Length(Fixed), 0,
    PadFour(VersionBlock('StringFileInfo', '', 0, 1, Table)) +
    VersionBlock('VarFileInfo', '', 0, 1, Translation));
end;

procedure TopazSetExeIcon(AImage: TMemoryStream; const AImages: TTopazIconImages);
begin
  TopazSetExeResources(AImage, AImages, '', '');
end;

procedure TopazSetExeResources(AImage: TMemoryStream; const AImages: TTopazIconImages;
  const AVersion, AManifest: AnsiString);
var
  Header, Optional, Directories, Table, I, Count, Resource, Size, Shift: Int64;
  Sections: array of TSection;
  Section: TSection;
  SectionAlign, FileAlign, Rva, HeaderEnd, RawAt, ResourceRva: LongWord;
  List, Kept: TResources;
  Current: TResource;
  Group, Body, Padding: AnsiString;
  Found: Boolean;
  procedure Keep(const AResource: TResource);
  begin
    SetLength(Kept, Length(Kept) + 1);
    Kept[High(Kept)] := AResource;
  end;

  function Replaced(const AResource: TResource): Boolean;
  begin
    Result := (AResource.TypeName = '') and
      (((Length(AImages) > 0) and ((AResource.TypeId = RtIcon) or (AResource.TypeId = RtGroupIcon))) or
       ((AVersion <> '') and (AResource.TypeId = RtVersion)) or
       ((AManifest <> '') and (AResource.TypeId = RtManifest)));
  end;

begin
  if (Length(AImages) = 0) and (AVersion = '') and (AManifest = '') then
    exit;
  if (AImage.Size < 64) or (ReadWordAt(AImage, 0) <> $5A4D) then
    raise ETopazAppIcon.Create('The interpreter is not a Windows executable.');
  Header := ReadLongAt(AImage, $3C);
  Count := ReadWordAt(AImage, Header + 6);
  Size := ReadWordAt(AImage, Header + 20);
  Optional := Header + 24;
  if ReadWordAt(AImage, Optional) = $20B then
    Directories := Optional + 112
  else
    Directories := Optional + 96;
  SectionAlign := ReadLongAt(AImage, Optional + 32);
  FileAlign := ReadLongAt(AImage, Optional + 36);
  Table := Optional + Size;

  SetLength(Sections, Count);
  for I := 0 to Count - 1 do begin
    AImage.Position := Table + I * SizeOf(TSection);
    AImage.ReadBuffer(Sections[I], SizeOf(TSection));
  end;

  List := nil;
  ResourceRva := ReadLongAt(AImage, Directories + 16);
  if ResourceRva <> 0 then
    for I := 0 to Count - 1 do
      if (ResourceRva >= LEtoN(Sections[I].VirtualAddress)) and
        (ResourceRva < LEtoN(Sections[I].VirtualAddress) + LEtoN(Sections[I].RawSize)) then begin
        Shift := Int64(LEtoN(Sections[I].VirtualAddress)) - LEtoN(Sections[I].RawPointer);
        Resource := Int64(ResourceRva) - Shift;
        Current := Default(TResource);
        ReadTree(AImage, Resource, ResourceRva, Shift, 0, 0, Current, List);
        break;
      end;

  Kept := nil;
  Found := False;
  for I := 0 to High(List) do
    if not Replaced(List[I]) then
      Keep(List[I]);
  if AVersion <> '' then begin
    Current := Default(TResource);
    Current.TypeId := RtVersion;
    Current.Id := 1;
    Current.Language := EnglishLanguage;
    Current.Data := AVersion;
    Keep(Current);
  end;
  if AManifest <> '' then begin
    Current := Default(TResource);
    Current.TypeId := RtManifest;
    Current.Id := 1;
    Current.Language := EnglishLanguage;
    Current.Data := AManifest;
    Keep(Current);
  end;

  Group := WordText(0) + WordText(1) + WordText(Length(AImages));
  for I := 0 to High(AImages) do begin
    Current := Default(TResource);
    Current.TypeId := RtIcon;
    Current.Id := I + 1;
    Current.Data := AImages[I].Data;
    SetLength(Kept, Length(Kept) + 1);
    Kept[High(Kept)] := Current;
    Group := Group + AnsiChar(AImages[I].Size mod 256) + AnsiChar(AImages[I].Size mod 256) + #0#0 +
      WordText(1) + WordText(32) + LongText(Length(AImages[I].Data)) + WordText(I + 1);
  end;
  Current := Default(TResource);
  Current.TypeId := RtGroupIcon;
  Current.Name := 'MAINICON';
  Current.Data := Group;
  if Length(AImages) > 0 then
    Keep(Current);
  SortResources(Kept);

  Rva := 0;
  HeaderEnd := ReadLongAt(AImage, Optional + 60);
  for I := 0 to Count - 1 do
    if LEtoN(Sections[I].VirtualAddress) + LEtoN(Sections[I].VirtualSize) > Rva then
      Rva := LEtoN(Sections[I].VirtualAddress) + LEtoN(Sections[I].VirtualSize);
  Rva := AlignUp(Rva, SectionAlign);
  if Table + (Count + 1) * SizeOf(TSection) > HeaderEnd then
    raise ETopazAppIcon.Create('The executable has no room for an icon section.');

  Body := BuildSection(Kept, Rva);
  RawAt := AlignUp(AImage.Size, FileAlign);
  Padding := StringOfChar(#0, RawAt - AImage.Size);
  AImage.Position := AImage.Size;
  if Padding <> '' then
    AImage.WriteBuffer(Padding[1], Length(Padding));
  AImage.WriteBuffer(Body[1], Length(Body));
  Padding := StringOfChar(#0, AlignUp(Length(Body), FileAlign) - Length(Body));
  if Padding <> '' then
    AImage.WriteBuffer(Padding[1], Length(Padding));

  Section := Default(TSection);
  Section.Name := '.rsrc2';
  Section.VirtualSize := NtoLE(LongWord(Length(Body)));
  Section.VirtualAddress := NtoLE(Rva);
  Section.RawSize := NtoLE(LongWord(AlignUp(Length(Body), FileAlign)));
  Section.RawPointer := NtoLE(RawAt);
  Section.Flags := NtoLE(LongWord($40000040));
  AImage.Position := Table + Count * SizeOf(TSection);
  AImage.WriteBuffer(Section, SizeOf(TSection));

  Count := Count + 1;
  AImage.Position := Header + 6;
  AImage.WriteWord(NtoLE(Word(Count)));
  WriteLongAt(AImage, Optional + 56, AlignUp(Int64(Rva) + Length(Body), SectionAlign));
  WriteLongAt(AImage, Optional + 64, 0);
  WriteLongAt(AImage, Directories + 16, Rva);
  WriteLongAt(AImage, Directories + 20, Length(Body));
end;

end.
