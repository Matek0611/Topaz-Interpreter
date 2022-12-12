unit UnitMain;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ActnList, ATSynEdit;

type

  { TMainForm }

  TMainForm = class(TForm)
    MainSynEdit: TATSynEdit;
    MainActionList: TActionList;
    procedure FormActivate(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private

  public

  end;

var
  MainForm: TMainForm;

implementation

uses TopazIDE.Settings;

{$R *.lfm}

{ TMainForm }

procedure TMainForm.FormActivate(Sender: TObject);
begin
  SetupFormTitleBar(self);
end;

procedure TMainForm.FormCreate(Sender: TObject);
begin
  SetupScrollBar(MainSynEdit.ScrollbarHorz);
  SetupScrollBar(MainSynEdit.ScrollbarVert);
end;

end.

