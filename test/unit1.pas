unit Unit1;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, math, fgl,
  typinfo;

type

  { TForm1 }

  TForm1 = class(TForm)
    Button1: TButton;
    procedure Button1Click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
  private

  public

  end;

var
  Form1: TForm1;

implementation

{$R *.lfm}

uses Topaz.FastContainers;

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
end;

procedure TForm1.Button1Click(Sender: TObject);
var
  p: PChar = 'x';
begin
  //ShowMessage(l['test'].ToString);
  //l.Remove('test');
  ShowMessage(PtrUInt(p).ToHexString);
end;

end.

