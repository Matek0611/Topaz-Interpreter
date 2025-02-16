program topazcide;

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}
  cthreads,
  {$ENDIF}
  {$IFDEF HASAMIGA}
  athreads,
  {$ENDIF}
  Interfaces, // this includes the LCL widgetset
  Forms, UnitMain, CIDE.TopazHighlighter, CIDE.Utils,
  CIDE.Markups, CIDE.CodeHints, CIDE.Files, CIDE.FormDesigner;

{$R *.res}

begin
  RequireDerivedFormResource := True;
  Application.Title := 'Topaz Compact IDE';
  Application.MainFormOnTaskBar := True;
  Application.Scaled := True;
  Application.Initialize;
  Application.CreateForm(TMainForm, MainForm);
  Application.Run;
end.

