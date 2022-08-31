program topaz;

{$codepage utf8}
{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}{$IFDEF UseCThreads}
  cthreads,
  {$ENDIF}{$ENDIF}
  Classes, sysutils, Topaz.SourceUtils, Topaz.Interpreter;

var
  Interpreter: TTopazInterpreter;
  UserCode, UserInput: TTopazSourceString;

{$R *.res}

function UnicodeEnds(const AText: UnicodeString; const AEndings: array of UnicodeString): Boolean;
var
  i: SizeInt;
begin
  Result := false;

  for i := Low(AEndings) to High(AEndings) do begin
    if Copy(AText, Length(AText)-Length(AEndings[i])+1, Length(AEndings[i])) = AEndings[i] then exit(true);
  end;
end;

begin

  Interpreter := TTopazInterpreter.Create;
  try
    UserInput := Interpreter.NativeContext.Consts['SYSTEM'].Data.FInstance.Fields['ARGV'].Value.Data.FArray.Data[0].AsString;

    if FileExists(UserInput) then begin // normal mode
      with TStringList.Create do try
        LoadFromFile(String(UserInput));
        UserCode := TTopazSourceString(Text);
      finally
        Free;
      end;

      Interpreter.Run(UserInput, UserCode);
    end else begin // interactive mode
      Interpreter.Run('<stdio>', 'System.WriteLine(System.Version + ''\n'');');
      EOF;

      while not EOF do begin
        try
          Write(':: ');
          ReadLn(UserInput);
          UserInput := Trim(UserInput);
          UserCode := UserInput;

          while (UserInput <> '') and UnicodeEnds(LowerCase(UserInput), [';', 'end', 'end;', 'begin', '{', '}']) do begin
            Write('...  ');
            ReadLn(UserInput);
            UserInput := Trim(UserInput);
            UserCode += LineEnding + UserInput;
          end;
        except
          on e: exception do
            Interpreter.ReportError(e.Message);
        end;
      end;
    end;
  finally
    Interpreter.Free;
  end;

end.

