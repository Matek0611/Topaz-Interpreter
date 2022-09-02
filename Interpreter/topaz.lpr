program topaz;

{$codepage utf8}
{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}{$IFDEF UseCThreads}
  cthreads,
  {$ENDIF}{$ENDIF}
  Crt, Classes, sysutils, Topaz.SourceUtils, Topaz.Interpreter, Topaz.ErrorCodes;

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
        Interpreter.OutputExprStmt := true;
        //Interpreter.Run('<stdio>', 'System.WriteLine(System.Version + System.Ln);');

        while true do begin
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

          Interpreter.Run('<stdio>', UserCode);
        end;
      end;
    finally
      FreeAndNil(Interpreter);
    end;
  except
    on e: exception do begin
      TextColor(Red);
      if e is ETopazSourceError then
        WriteLn(ETopazSourceError(e).ToString)
      else
        WriteLn(WideFormat(TOPAZ_RS_ERROR_MSG_NATIVE, [e.ClassName, e.ToString]));
      TextColor(LightGray);
    end;
  end;

end.

