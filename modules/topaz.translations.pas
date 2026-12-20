{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Translations loaded from gettext PO files
}

unit Topaz.Translations;

{$codepage utf8}
{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Generics.Collections;

type

  TTopazTextVisitor = procedure(const AKey: UnicodeString; var AText: UnicodeString) of object;

function TopazLoadTranslation(const AFileName: UnicodeString): Boolean;
procedure TopazClearTranslation;
function TopazTranslationLoaded: Boolean;
function TopazTranslationLanguage: UnicodeString;
function TopazDefaultUILanguage: UnicodeString;
function TopazFindTranslationFile(const AName: UnicodeString): UnicodeString;
function TopazTranslated(const AKey, AText: UnicodeString): UnicodeString;
function TopazPOEntry(const AContext, AText, ATranslation: UnicodeString): UnicodeString;
function TopazPOHeader(const ALanguage: UnicodeString): UnicodeString;

implementation

uses Topaz.NativesAPI;

type

  TTopazTranslationMap = specialize TDictionary<UnicodeString, UnicodeString>;

var
  Translations: TTopazTranslationMap = nil;
  Language: UnicodeString = '';

function FormatSignature(const AText: UnicodeString; out AValid: Boolean): UnicodeString;
var
  I, N, Next, Explicit: Integer;
  Items: TStringList;

  function Digits: Integer;
  begin
    Result := -1;
    while (I <= N) and (AText[I] >= '0') and (AText[I] <= '9') do begin
      if Result < 0 then
        Result := 0;
      Result := Result * 10 + Ord(AText[I]) - Ord('0');
      Inc(I);
    end;
    if (Result < 0) and (I <= N) and (AText[I] = '*') then
      Inc(I);
  end;

var
  Value: Integer;
begin
  AValid := True;
  Result := '';
  N := Length(AText);
  I := 1;
  Next := 0;
  Items := TStringList.Create;
  try
    Items.Sorted := True;
    Items.Duplicates := dupIgnore;
    while I <= N do begin
      if (AText[I] = '{') and (I + 2 <= N) and (AText[I + 2] = '}') and
        (AText[I + 1] >= '0') and (AText[I + 1] <= '9') then begin
        Items.Add('{' + Char(Ord(AText[I + 1])));
        Inc(I, 3);
        continue;
      end;
      if AText[I] <> '%' then begin
        Inc(I);
        continue;
      end;
      Inc(I);
      if (I <= N) and (AText[I] = '%') then begin
        Inc(I);
        continue;
      end;
      Explicit := -1;
      Value := Digits;
      if (I <= N) and (AText[I] = ':') then begin
        Explicit := Value;
        Inc(I);
      end;
      if (I <= N) and (AText[I] = '-') then
        Inc(I);
      Digits;
      if (I <= N) and (AText[I] = '.') then begin
        Inc(I);
        Digits;
      end;
      if (I > N) or (Pos(UnicodeString(LowerCase(String(AText[I]))), 'duxsfegnmp') = 0) then begin
        AValid := False;
        continue;
      end;
      if Explicit >= 0 then
        Next := Explicit;
      Items.Add(Format('%%%.3d', [Next]) + LowerCase(String(AText[I])));
      Inc(Next);
      Inc(I);
    end;
    Result := UnicodeString(Items.CommaText);
  finally
    Items.Free;
  end;
end;

function Compatible(const AText, ATranslation: UnicodeString): Boolean;
var
  Source, Target: UnicodeString;
  SourceValid, TargetValid: Boolean;
begin
  Source := FormatSignature(AText, SourceValid);
  Target := FormatSignature(ATranslation, TargetValid);
  Result := (Source = Target) and ((Source = '') or TargetValid or not SourceValid);
end;

function Unquote(const ALine: UnicodeString): UnicodeString;
var
  I, First, Last: Integer;
begin
  Result := '';
  First := Pos('"', ALine);
  Last := Length(ALine);
  while (Last > First) and (ALine[Last] <> '"') do
    Dec(Last);
  if (First = 0) or (Last <= First) then
    exit;

  I := First + 1;
  while I < Last do begin
    if (ALine[I] = '\') and (I + 1 < Last) then begin
      Inc(I);
      case ALine[I] of
        'n': Result := Result + #10;
        'r': Result := Result + #13;
        't': Result := Result + #9;
      else
        Result := Result + ALine[I];
      end;
    end else
      Result := Result + ALine[I];
    Inc(I);
  end;
end;

function HeaderLanguage(const AHeader: UnicodeString): UnicodeString;
var
  P: SizeInt;
begin
  Result := '';
  P := Pos('Language:', AHeader);
  if P = 0 then
    exit;
  Result := Copy(AHeader, P + Length('Language:'), Length(AHeader));
  P := Pos(#10, Result);
  if P > 0 then
    Delete(Result, P, Length(Result));
  Result := Trim(Result);
end;

function NormalizeCode(const ACode: UnicodeString): UnicodeString;
var
  I: Integer;
begin
  Result := UnicodeString(LowerCase(String(Trim(ACode))));
  for I := 1 to Length(Result) do
    if Result[I] = '_' then
      Result[I] := '-';
end;

function TopazLoadTranslation(const AFileName: UnicodeString): Boolean;
var
  Stream: TFileStream;
  Raw: RawByteString;
  Lines: TStringList;
  Context, Id, Text, Line: UnicodeString;
  Target: Integer;
  I: Integer;
  Fuzzy, HasId: Boolean;

  procedure Commit;
  var
    Key: UnicodeString;
  begin
    if HasId then begin
      if (Id = '') and (Context = '') then
        Language := NormalizeCode(HeaderLanguage(Text))
      else if (not Fuzzy) and (Text <> '') and Compatible(Id, Text) then begin
        if Context <> '' then
          Key := Context
        else
          Key := Id;
        Translations.AddOrSetValue(Key, Text);
      end;
    end;
    Context := '';
    Id := '';
    Text := '';
    Target := 0;
    Fuzzy := False;
    HasId := False;
  end;

begin
  Result := False;
  TopazClearTranslation;
  if not FileExists(AFileName) then
    exit;

  try
    Stream := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
    try
      SetLength(Raw, Stream.Size);
      if Stream.Size > 0 then
        Stream.ReadBuffer(Raw[1], Length(Raw));
    finally
      Stream.Free;
    end;
  except
    on EStreamError do
      exit;
  end;

  if Copy(Raw, 1, 3) = #$EF#$BB#$BF then
    Delete(Raw, 1, 3);

  Translations := TTopazTranslationMap.Create;
  Lines := TStringList.Create;
  try
    Lines.Text := Raw;
    Context := '';
    Id := '';
    Text := '';
    Target := 0;
    Fuzzy := False;
    HasId := False;
    for I := 0 to Lines.Count - 1 do begin
      Line := Trim(TopazUTF8Decode(Lines[I]));
      if Line = '' then
        Commit
      else if Line[1] = '#' then begin
        if Target = 3 then
          Commit;
        if (Copy(Line, 1, 2) = '#,') and (Pos('fuzzy', Line) > 0) then
          Fuzzy := True;
      end else if Copy(Line, 1, 8) = 'msgctxt ' then begin
        if Target = 3 then
          Commit;
        Context := Unquote(Line);
        Target := 1;
      end else if Copy(Line, 1, 6) = 'msgid ' then begin
        if Target = 3 then
          Commit;
        Id := Unquote(Line);
        HasId := True;
        Target := 2;
      end else if Copy(Line, 1, 7) = 'msgstr ' then begin
        Text := Unquote(Line);
        Target := 3;
      end else if Line[1] = '"' then
        case Target of
          1: Context := Context + Unquote(Line);
          2: Id := Id + Unquote(Line);
          3: Text := Text + Unquote(Line);
        end;
    end;
    Commit;
  finally
    Lines.Free;
  end;

  if Language = '' then
    Language := NormalizeCode(UnicodeString(Copy(ExtractFileExt(ChangeFileExt(String(AFileName), '')), 2, MaxInt)));
  if Language = '' then
    Language := 'custom';
  Result := True;
end;

procedure TopazClearTranslation;
begin
  FreeAndNil(Translations);
  Language := '';
end;

function TopazTranslationLoaded: Boolean;
begin
  Result := Assigned(Translations);
end;

function TopazTranslationLanguage: UnicodeString;
begin
  Result := Language;
end;

function TopazDefaultUILanguage: UnicodeString;
var
  I: Integer;
begin
  if Language = '' then
    exit('en');
  Result := Language;
  for I := 1 to Length(Result) do
    if not (((Result[I] >= 'a') and (Result[I] <= 'z')) or ((Result[I] >= '0') and (Result[I] <= '9')) or
      (Result[I] = '-')) then
      exit('en');
end;

function TopazFindTranslationFile(const AName: UnicodeString): UnicodeString;
var
  Base, Short, Candidate: UnicodeString;
  Folders: array[0..1] of UnicodeString;
  Codes: array[0..1] of UnicodeString;
  P: SizeInt;
  Folder, Code: UnicodeString;
begin
  Result := '';
  if AName = '' then
    exit;
  if SameText(ExtractFileExt(String(AName)), '.po') then begin
    if FileExists(AName) then
      Result := AName;
    exit;
  end;

  for P := 1 to Length(AName) do
    if (AName[P] = '/') or (AName[P] = '\') or (AName[P] = ':') then
      exit;

  Base := UnicodeString(ExtractFilePath(ParamStr(0)));
  Folders[0] := Base + 'lang' + PathDelim;
  Folders[1] := Base + '..' + PathDelim + 'lang' + PathDelim;
  Short := AName;
  for P := 1 to Length(Short) do
    if (Short[P] = '-') or (Short[P] = '_') then begin
      SetLength(Short, P - 1);
      break;
    end;
  Codes[0] := AName;
  Codes[1] := Short;

  for Code in Codes do
    for Folder in Folders do begin
      Candidate := Folder + 'topaz.' + Code + '.po';
      if FileExists(Candidate) then
        exit(Candidate);
    end;
end;

function TopazTranslated(const AKey, AText: UnicodeString): UnicodeString;
begin
  if (not Assigned(Translations)) or (not Translations.TryGetValue(AKey, Result)) or
    (not Compatible(AText, Result)) then
      Result := AText;
end;

function Quote(const AText: UnicodeString): UnicodeString;
var
  C: WideChar;
begin
  Result := '"';
  for C in AText do
    case C of
      '"': Result := Result + '\"';
      '\': Result := Result + '\\';
      #10: Result := Result + '\n';
      #13: Result := Result + '\r';
      #9: Result := Result + '\t';
    else
      Result := Result + C;
    end;
  Result := Result + '"';
end;

function TopazPOEntry(const AContext, AText, ATranslation: UnicodeString): UnicodeString;
begin
  Result := 'msgctxt ' + Quote(AContext) + #10 +
    'msgid ' + Quote(AText) + #10 +
    'msgstr ' + Quote(ATranslation) + #10 + #10;
end;

function TopazPOHeader(const ALanguage: UnicodeString): UnicodeString;
begin
  Result := 'msgid ""' + #10 +
    'msgstr ""' + #10 +
    Quote('Language: ' + ALanguage + #10) + #10 +
    Quote('MIME-Version: 1.0' + #10) + #10 +
    Quote('Content-Type: text/plain; charset=UTF-8' + #10) + #10 +
    Quote('Content-Transfer-Encoding: 8bit' + #10) + #10 + #10;
end;

finalization
  TopazClearTranslation;

end.
