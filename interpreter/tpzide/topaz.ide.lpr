program topaz.ide;

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}{$IFDEF UseCThreads}
  cthreads,
  {$ENDIF}{$ENDIF}
  Interfaces, // this includes the LCL widgetset
  Forms, cmdbox, UnitMain, TopazIDE.Settings, TopazIDE.EditorElements;

{$R *.res}

begin
  RequireDerivedFormResource:=false;//True;
  Application.Title:='Topaz IDE';
  Application.Scaled:=True;
  Application.Initialize;
  Application.CreateForm(TMainForm, MainForm);
  Application.Run;
end.

