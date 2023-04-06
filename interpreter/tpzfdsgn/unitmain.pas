unit unitmain;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, topaz.designer;

type

  { TMainForm }

  TMainForm = class(TForm)
    MainScrollBox: TScrollBox;
    procedure FormActivate(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private

  public
    FManager: TTopazDesignerManager;
  end;

var
  MainForm: TMainForm;

implementation

{$R *.lfm}

{ TMainForm }

procedure TMainForm.FormCreate(Sender: TObject);
begin
  FManager := TTopazDesignerManager.Create(self, MainScrollBox);
end;

procedure TMainForm.FormActivate(Sender: TObject);
begin

end;

end.

