unit CIDE.Files;

{$mode ObjFPC}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, Clipbrd, attabs, DateUtils, Dialogs, Topaz.FastContainers;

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
  public
    constructor Create;
    destructor Destroy; override;

    procedure LoadFromText(ACode: UnicodeString);
    procedure LoadFromClipboard;
    procedure LoadFromFile(AFileName: UnicodeString);

    procedure Remove(AIndex: SizeInt);
  end;

var
  GlobalFileManager: TCIDEFileManager = nil;

implementation

uses UnitMain;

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
end;

destructor TCIDEFileManager.Destroy;
begin
  FFiles.Free;

  inherited Destroy;
end;

procedure TCIDEFileManager.LoadFromText(ACode: UnicodeString);
begin
  //MainForm.MainTabs.AddTab();
end;

procedure TCIDEFileManager.LoadFromClipboard;
begin
  LoadFromText(Clipboard.AsText{%H-});
end;

procedure TCIDEFileManager.LoadFromFile(AFileName: UnicodeString);
begin

end;

procedure TCIDEFileManager.Remove(AIndex: SizeInt);
var
  data: TCIDELoadedFiles.TTopazListOfT;
begin


  data := FFiles.Data;
  Delete(data, AIndex, 1);
end;

initialization
  GlobalFileManager := TCIDEFileManager.Create;

finalization
  GlobalFileManager.Free;

end.

