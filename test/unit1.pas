unit Unit1;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls,
  math, fgl, typinfo, character, LazUTF8, gvector;

type

  { TForm1 }

  TForm1 = class(TForm)
    Button1: TButton;
    Memo1: TMemo;
    Memo2: TMemo;
    Panel1: TPanel;
    Splitter1: TSplitter;
    procedure Button1Click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
  private
    procedure ThreadTest1;
    procedure ThreadTest1Terminate(Sender: TObject);
  public
    tc1: TThread;
  end;

var
  Form1: TForm1;

implementation

{$R *.lfm}

uses Topaz.FastContainers, Topaz.Lexer, Topaz.Interpreter, Topaz.SourceUtils;

var l: TTopazDictionaryTest;

{ TForm1 }

procedure TForm1.FormCreate(Sender: TObject);
begin
  l := TTopazDictionaryTest.Create();
  l['a'] := 45;
  l['test'] := 3;
  l['tc'] := 2;
end;

procedure TForm1.FormDestroy(Sender: TObject);
begin
  l.Free;
  if Assigned(tc1) then tc1.Free;
end;

procedure TForm1.ThreadTest1;
var
  lx: TTopazSourceLexer;
begin
  lx := TTopazSourceLexer.Create('', Memo1.Lines.Text);
  try
    Memo2.Lines.Clear;

    while lx.TokensAvailable do
      Memo2.Lines.Add(TTopazSourceString(lx.NextToken));
  finally
    lx.Free;
  end;
end;

procedure TForm1.ThreadTest1Terminate(Sender: TObject);
begin
  tc1 := nil;
end;

procedure TForm1.Button1Click(Sender: TObject);
begin
  //ThreadTest1;
  if tc1 = nil then
    tc1 := TThread.ExecuteInThread(@ThreadTest1, @ThreadTest1Terminate);
end;

end.

