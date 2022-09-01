program topaz;

{$codepage utf8}
{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}{$IFDEF UseCThreads}
  cthreads,
  {$ENDIF}{$ENDIF}
  Crt, Classes, sysutils, Topaz.SourceUtils, Topaz.Interpreter;

var
  Interpreter: TTopazInterpreter;
  UserCode, UserInput: TTopazSourceString;
  IsInteractive: Boolean = false;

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
  CheckBreak := true;

  try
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
        IsInteractive := true;
        Interpreter.Run('<stdio>', 'System.WriteLine(System.Version + System.Ln);');

        while True do begin
          try
            TextColor(Green);
            Write('>>> ');
            TextColor(LightGray);
            ReadLn(UserInput);
            UserInput := Trim(UserInput);
            UserCode := UserInput;

            while (UserInput <> '') and UnicodeEnds(LowerCase(UserInput), [';', 'end', 'end;', 'begin', '{', '}', 'then', 'do']) do begin
              TextColor(LightGreen);
              Write('...   ');
              TextColor(LightGray);
              ReadLn(UserInput);
              UserInput := Trim(UserInput);
              UserCode += LineEnding + UserInput;
            end;
          except
            on e: exception do begin
              TextColor(Red);
              Interpreter.ReportError(e.Message, false);
              TextColor(LightGray);
            end;
          end;
        end;
      end;
    finally
      FreeAndNil(Interpreter);
    end;
  except
    on e: exception do begin
      if Assigned(Interpreter) and IsInteractive then begin
        TextColor(Red);
        Interpreter.ReportError(e.Message, false);
        FreeAndNil(Interpreter);
        TextColor(LightGray);
      end else
        WriteLn(StdErr, e.Message);
    end;
  end;

end.

