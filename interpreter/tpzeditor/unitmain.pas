unit UnitMain;

{$mode objfpc}{$H+}
{$inline on}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, ComCtrls,
  ActnList, SynEdit, SynPluginSyncroEdit, SynCompletion,
  SynEditMarkupFoldColoring, CIDE.TopazHighlighter;

type

  { TMainForm }

  TMainForm = class(TForm)
    acTheme: TAction;
    MainActionList: TActionList;
    MainEditor: TSynEdit;
    MainSynCompletion: TSynCompletion;
    MainSynPluginSyncroEdit: TSynPluginSyncroEdit;
    MainToolBar: TToolBar;

    procedure acThemeExecute(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private

  public
    procedure UpdateTheme;
    function Highlighter: TTopazSyntaxHighlighter;
  end;

var
  MainForm: TMainForm;

implementation

{$R *.lfm}

{ TMainForm }

procedure TMainForm.FormCreate(Sender: TObject);
begin
  Caption := Application.Title;

  MainEditor.Lines.LoadFromFile('core/Topaz.Core.Random.tpz');
  //MainEditor.DoubleBuffered := true;
  MainEditor.Highlighter := TTopazSyntaxHighlighter.Create(self);
  MainEditor.MarkupManager.AddMarkUp(TSynEditMarkupFoldColors.Create(MainEditor));

  UpdateTheme;
end;

procedure TMainForm.acThemeExecute(Sender: TObject);
begin
  acTheme.Checked := not acTheme.Checked;
  Highlighter.ChangeColorTheme(acTheme.Checked);
  UpdateTheme;
end;

procedure TMainForm.UpdateTheme;
begin
  MainEditor.Color := Highlighter.BgColor;
  MainEditor.Font.Color := Highlighter.IdentifierAttr.Foreground;

  MainEditor.Gutter.Color := MainEditor.Color;
  MainEditor.Gutter.CodeFoldPart().MarkupInfo.Foreground := MainEditor.Font.Color;
end;

function TMainForm.Highlighter: TTopazSyntaxHighlighter;
begin
  Result := MainEditor.Highlighter as TTopazSyntaxHighlighter;
end;

end.

