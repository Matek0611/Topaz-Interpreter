unit Unit1;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, iostream,
  LazUTF8;

type

  { TForm1 }

  TForm1 = class(TForm)
    Button1: TButton;
    procedure Button1Click(Sender: TObject);
  private

  public

  end;

var
  Form1: TForm1;

implementation

{$R *.lfm}

{ TForm1 }

procedure TForm1.Button1Click(Sender: TObject);
var
  s: TIOStream;
  x: widestring = 'teścik';
  d: rawbytestring;
begin
  //s := TIOStream.Create(iosOutPut);
  //try
  //  d := UTF8Encode(x);
  //
  //  s.Write(d[1], Length(d));
  //finally
  //  s.Free;
  //end;

  //WriteLn(UTF8Encode(x));
end;

end.

