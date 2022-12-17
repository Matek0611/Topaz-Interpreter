unit UnitMain;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ActnList, ATSynEdit,
  ec_SyntAnal, ec_proc_lexer, ATSynEdit_Adapter_EControl;

type

  { TMainForm }

  TMainForm = class(TForm)
    MainSynEdit: TATSynEdit;
    MainActionList: TActionList;
    procedure FormActivate(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private

  public
    SynManager: TecSyntaxManager;
    SynAdapter: TATAdapterEControl;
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
  SetupScrollBar(MainSynEdit.ScrollbarHorz, true);
  SetupScrollBar(MainSynEdit.ScrollbarVert, true);
  SetupColorsDarkTheme(MainSynEdit.Colors);

  if Screen.Fonts.IndexOf('Cascadia Code') > -1 then
    MainSynEdit.Font.Name := 'Cascadia Code'
  else
    MainSynEdit.Font.Name := 'Consolas';

  SynManager := TecSyntaxManager.Create(self);
  SetupTopazAnalyzer(SynManager.AddAnalyzer);

  SynAdapter := TATAdapterEControl.Create(self);
  MainSynEdit.AdapterForHilite := SynAdapter;
  SynAdapter.DynamicHiliteEnabled := true;
  //SynAdapter.OnParseBegin := @AdapterParseBegin;
  //SynAdapter.OnParseDone := @AdapterParseDone;
  SynAdapter.Lexer := SynManager.FindAnalyzer('Topaz');
  SynAdapter.AddEditor(MainSynEdit);
  MainSynEdit.DoEventChange(0);
  MainSynEdit.Update;

  //MainSynEdit.Strings.LoadFromFile('..\core\System.Math.tpz');

  UpdateActions;
end;

end.

