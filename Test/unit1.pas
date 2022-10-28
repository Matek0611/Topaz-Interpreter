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

type
  TTopazMapTest = specialize TTopazClassMap<string, TObject>;
  TTopazListTest = specialize TTopazObjectList<TObject>;

var
  m: TTopazMapTest;
  l: TTopazListTest;
  m1: TTopazFunctionListMap;

{ TForm1 }

procedure TForm1.FormCreate(Sender: TObject);
begin
  m1 := TTopazFunctionListMap.Create;
  m1['test'].Add(TTopazCallable.Create());

  l := TTopazListTest.Create();
  l.Add(TObject.Create);
  l.Add(TObject.Create);
  //l.Add(TTopazClassSystem.Create);

  m := TTopazMapTest.Create();
  m['a'] := TObject.Create;//45;
  m['test'] := TObject.Create;//3;
  m['tc'] := TObject.Create;//2;
  m['l'] := l;
end;

procedure TForm1.FormDestroy(Sender: TObject);
begin
  m.Free;
  m1.Free;
  //l.Free;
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

