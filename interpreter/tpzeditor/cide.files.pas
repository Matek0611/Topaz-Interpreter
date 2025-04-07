unit CIDE.Files;

{$mode ObjFPC}{$H+}{$Q-}{$R-}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, Clipbrd, attabs, DateUtils, Dialogs, SynEdit,
  Topaz.FastContainers;

type

  PCIDELoadedFile = ^TCIDELoadedFile;

  { TCIDELoadedFile }

  TCIDELoadedFile = class
  public
    Name, Path, Source: UnicodeString;
    DateSaved: TDateTime;
    Modified: Boolean;
    LastCaret: TPoint;
  public
    constructor Create(AName, APath: UnicodeString);

    function Save: Boolean;

    function Equals(Obj: TObject): boolean; override;
  end;

  TCIDELoadedFiles = class(specialize TTopazObjectList<TCIDELoadedFile>);

  { TCIDEFileManager }

  TCIDEFileManager = class
  private
    FInternalCounter: UInt64;
    FFiles: TCIDELoadedFiles;
    FSynEdit: TSynEdit;
    FTabs: TATTabs;
  public
    constructor Create;
    destructor Destroy; override;

    procedure LoadEmpty;
    procedure LoadFromText(ACode: UnicodeString; AFileName: UnicodeString = '');
    procedure LoadFromClipboard;
    procedure LoadFromFile(AFileName: UnicodeString);
    procedure LoadFromDialog;

    procedure Remove(AIndex: SizeInt; AFileOnly: Boolean = true);
    procedure ResetCounter;

    function GetLoadedFileIndex(AFileName: UnicodeString): SizeInt;
    function HasLoadedFile(AFileName: UnicodeString): Boolean;

    property Tabs: TATTabs read FTabs write FTabs;
    property SynEdit: TSynEdit read FSynEdit write FSynEdit;
    property Counter: UInt64 read FInternalCounter;
    property Files: TCIDELoadedFiles read FFiles;
  end;

var
  GlobalFileManager: TCIDEFileManager = nil;

resourcestring
  DIALOG_FILTER_TPZ = 'Topaz Source File|*.tpz';
  DIALOG_FILTER_TWB = 'Topaz Window Bundle|*.twb';

  DIALOG_LOAD_CAPTION = 'Load Source Code';
  DIALOG_SAVE_CAPTION = 'Save Source Code';

  FILE_UNTITLED = 'Untitled Source (%d)';
  BUNDLE_UNTITLED = 'Untitled Bundle (%d)';

implementation

{ TCIDELoadedFile }

constructor TCIDELoadedFile.Create(AName, APath: UnicodeString);
begin
  Name := AName;
  Path := APath;
  DateSaved := 0;
  Modified := (APath = '') or not FileExists(APath);
  LastCaret := TPoint.Zero;
end;

function TCIDELoadedFile.Save: Boolean;
begin

end;

function TCIDELoadedFile.Equals(Obj: TObject): boolean;
var
  lobj: TCIDELoadedFile absolute Obj;
begin
  Result := Obj is TCIDELoadedFile;

  if Result then begin
    Result := Path = lobj.Path;

    if Path = lobj.Path then
      Result := Name = lobj.Name;
  end;
end;

{ TCIDEFileManager }

constructor TCIDEFileManager.Create;
begin
  inherited Create;

  FFiles := TCIDELoadedFiles.Create();
  FTabs := nil;
  FSynEdit := nil;
  FInternalCounter := 1;
end;

destructor TCIDEFileManager.Destroy;
begin
  FFiles.Free;

  inherited Destroy;
end;

procedure TCIDEFileManager.LoadEmpty;
begin
  LoadFromText('');
end;

procedure TCIDEFileManager.LoadFromText(ACode: UnicodeString; AFileName:
  UnicodeString);
var
  name: UnicodeString;
  f: TCIDELoadedFile;
begin
  if GetLoadedFileIndex(AFileName) > -1 then exit;

  if AFileName = '' then begin
    name := {%H-}Format(FILE_UNTITLED, [FInternalCounter]);
    Inc(FInternalCounter);
  end else name := ExtractFileName(AFileName);

  f := TCIDELoadedFile.Create(name, AFileName);
  FFiles.Add(f);
  f.Source := ACode;
  f.Path := AFileName;

  if FileExists(AFileName) then
    f.DateSaved := Now;

  FTabs.AddTab(FTabs.TabCount, f.Name{%H-}, f);
  FTabs.TabIndex := FTabs.TabCount - 1;
end;

procedure TCIDEFileManager.LoadFromClipboard;
begin
  LoadFromText(Clipboard.AsText{%H-});
end;

procedure TCIDEFileManager.LoadFromFile(AFileName: UnicodeString);
var
  ss: TStringStream;
begin
  if not FileExists(AFileName) then
    exit;

  ss := TStringStream.Create;
  try
    ss.LoadFromFile(AFileName{%H-});
    LoadFromText(ss.UnicodeDataString, AFileName);
  finally
    ss.Free;
  end;
end;

procedure TCIDEFileManager.LoadFromDialog;
begin
  with TOpenDialog.Create(nil) do
  try
    Title := DIALOG_LOAD_CAPTION;
    DefaultExt := '.tpz';
    Filter := DIALOG_FILTER_TPZ + '|' + DIALOG_FILTER_TWB;

    if Execute then
      LoadFromFile(FileName{%H-});
  finally
    Free;
  end;
end;

procedure TCIDEFileManager.Remove(AIndex: SizeInt; AFileOnly: Boolean);
var
  data: TCIDELoadedFiles.TTopazListOfT;
begin
  data := FFiles.Data;

  if (AIndex < 0) or (AIndex >= Length(data)) then
    exit;

  Delete(data, AIndex, 1);

  if AFileOnly then exit;

  FTabs.DeleteTab(AIndex, false, false);

  if Length(data) < 1 then begin
    ResetCounter;
    LoadEmpty;
  end;
end;

procedure TCIDEFileManager.ResetCounter;
begin
  FInternalCounter := 1;
end;

function TCIDEFileManager.GetLoadedFileIndex(AFileName: UnicodeString): SizeInt;
var
  i: SizeInt;
begin
  Result := -1;

  if Trim(AFileName) = '' then
    exit;

  for i := 0 to FFiles.Count-1 do
    if FFiles[i].Path = AFileName then
      exit(i);
end;

function TCIDEFileManager.HasLoadedFile(AFileName: UnicodeString): Boolean;
begin
  Result := GetLoadedFileIndex(AFileName) > -1;
end;

initialization
  GlobalFileManager := TCIDEFileManager.Create;

finalization
  GlobalFileManager.Free;

end.

