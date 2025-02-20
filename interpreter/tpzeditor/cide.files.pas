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

  TCIDELoadedFile = record
  public
    Name, Path: UnicodeString;
    DateSaved: TDateTime;
    Modified: Boolean;
  public
    constructor Create(AName, APath: UnicodeString);

    function Save: Boolean;

    class operator =(a, b: TCIDELoadedFile): Boolean;
  end;

  TCIDELoadedFiles = class(specialize TTopazList<TCIDELoadedFile>);

  { TCIDEFileManager }

  TCIDEFileManager = class
  private
    FFiles: TCIDELoadedFiles;
    FSynEdit: TSynEdit;
    FTabs: TATTabs;
  public
    constructor Create;
    destructor Destroy; override;

    procedure LoadFromText(ACode: UnicodeString; AFileName: UnicodeString = '');
    procedure LoadFromClipboard;
    procedure LoadFromFile(AFileName: UnicodeString);
    procedure LoadFromDialog;

    procedure Remove(AIndex: SizeInt);

    function GetLoadedFileIndex(AFileName: UnicodeString): SizeInt;
    function HasLoadedFile(AFileName: UnicodeString): Boolean;

    property Tabs: TATTabs read FTabs write FTabs;
    property SynEdit: TSynEdit read FSynEdit write FSynEdit;
  end;

var
  GlobalFileManager: TCIDEFileManager = nil;

resourcestring
  DIALOG_FILTER_TPZ = 'Topaz Source File|*.tpz';
  DIALOG_FILTER_TWB = 'Topaz Window Bundle|*.twb';

  DIALOG_LOAD_CAPTION = 'Load Source Code';
  DIALOG_SAVE_CAPTION = 'Save Source Code';

implementation

{ TCIDELoadedFile }

constructor TCIDELoadedFile.Create(AName, APath: UnicodeString);
begin
  Name := AName;
  Path := APath;
  DateSaved := 0;
  Modified := (APath = '') or not FileExists(APath);
end;

function TCIDELoadedFile.Save: Boolean;
begin

end;

class operator TCIDELoadedFile.=(a, b: TCIDELoadedFile): Boolean;
begin
  Result := a.Path = b.Path;

  if a.Path = b.Path then
    Result := (a.Name = b.Name) and (a.DateSaved = b.DateSaved);
end;

{ TCIDEFileManager }

constructor TCIDEFileManager.Create;
begin
  inherited Create;

  FFiles := TCIDELoadedFiles.Create();
  FTabs := nil;
  FSynEdit := nil;
end;

destructor TCIDEFileManager.Destroy;
begin
  FFiles.Free;

  inherited Destroy;
end;

procedure TCIDEFileManager.LoadFromText(ACode: UnicodeString; AFileName:
  UnicodeString);
begin
  //MainForm.MainTabs.AddTab();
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

end;

procedure TCIDEFileManager.Remove(AIndex: SizeInt);
var
  data: TCIDELoadedFiles.TTopazListOfT;
begin
  data := FFiles.Data;

  if (AIndex < 0) or (AIndex >= Length(data)) then
    exit;

  Delete(data, AIndex, 1);
  FTabs.DeleteTab(AIndex, false, false);

  if Length(data) < 1 then
    LoadFromText('');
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

