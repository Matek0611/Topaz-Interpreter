{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Interpreter Main Program
}

program topaz;

{$mode objfpc}{$H+}
{$codepage utf8}
{$macro on}

{$DEFINE DEBUG}

uses
  {$IFDEF UNIX}{$IFDEF UseCThreads}
  cthreads,
  {$ENDIF}{$ENDIF}
  {$IFDEF WINDOWS}
  Windows,
  {$ENDIF}
  Classes, SysUtils, CustApp, Math,
  Topaz.SourceUtils, Topaz.Interpreter, Topaz.ErrorCodes, Topaz.Console;

{$R *.res}

type

  { TTopazApplication }

  TTopazApplication = class(TCustomApplication)
  protected
    WelcomeShown: Boolean;
    Interpreter: TTopazInterpreter;
    UserCode, UserInput: TTopazSourceString;
    NestedCount, Comment: SizeInt;
    ASMActive: Boolean;

    procedure DoRun; override;
  public
    constructor Create(TheOwner: TComponent); override;
    destructor Destroy; override;

    procedure HandleException(Sender: TObject); override;
    procedure ShowException(E: Exception); override;
  end;

function UnicodeEnds(const AText: UnicodeString; const AEndings: array of UnicodeString): Boolean;
var
  i: SizeInt;
begin
  Result := false;

  for i := Low(AEndings) to High(AEndings) do begin
    if Copy(AText, Length(AText)-Length(AEndings[i])+1, Length(AEndings[i])) = AEndings[i] then exit(true);
  end;
end;

function UnicodeStarts(const AText: UnicodeString; const AStarts: array of UnicodeString): Boolean;
var
  i: SizeInt;
begin
  Result := false;

  for i := Low(AStarts) to High(AStarts) do begin
    if Copy(AText, 1, Length(AStarts[i])-1) = AStarts[i] then exit(true);
  end;
end;

{ TTopazApplication }

procedure TTopazApplication.DoRun;
var
  i: SizeInt;
begin
  IsConsole := true;
  UserInput := Interpreter.NativeContext.Elements['SYSTEM'].AsConstant.Value.Data.FInstance.Fields['ARGV'].Value.Data.FArray.Data[0].AsString;

  if FileExists(UserInput) then begin // normal mode
    with TStringList.Create do try
      LoadFromFile(String(UserInput));
      UserCode := TTopazSourceString(Text);
    finally
      Free;
    end;

    Interpreter.Run(UserInput, UserCode);
  end else begin // interactive mode
    if not WelcomeShown then begin
      WelcomeShown := true;

      IsInteractiveConsole := true;
      Interpreter.OutputExprStmt := true;
      TTopazConsole.OutputTextColor := ccWhite;
      Interpreter.Run(TOPAZ_CONSOLE_IO_NAME, 'System.WriteLine(System.Version + System.NewLine);');
      TTopazConsole.ResetColors();
    end;

    while not Terminated do begin
      if IsProgramExitCalled then break;
      Interpreter.CheckKeyboardInterrupt;
      if Interpreter.IsAsyncCalled then continue;

      TTopazConsole.OutputTextColor := ccGreen;
      Write('>>> ');
      TTopazConsole.ResetColors();
      ReadLn(UserInput);

      Interpreter.CheckKeyboardInterrupt;

      UserInput := Trim(UserInput);
      UserCode := UserInput;
      NestedCount := Math.IfThen(UnicodeEnds(LowerCase(UserInput), ['begin', 'asm']), 1, 0);
      ASMActive := UnicodeEnds(LowerCase(UserInput), ['asm']);
      Comment := Math.IfThen(UnicodeEnds(LowerCase(UserInput), ['{']), 1, 0);

      while ((UserInput <> '') and (NestedCount > 0) and UnicodeEnds(LowerCase(UserInput), [IfThen(ASMActive, '', ';'), 'end', 'end;', 'begin', 'asm', '{', '}'])) or (Comment > 0) do begin
        TTopazConsole.OutputTextColor := ccDarkGreen;
        Write('... ');
        TTopazConsole.ResetColors();
        for i := 0 to NestedCount-1 do
          Write('  ');

        ReadLn(UserInput);

        UserInput := Trim(UserInput);
        UserCode += LineEnding + UserInput;

        if UnicodeEnds(LowerCase(UserInput), ['}']) then
          Dec(Comment)
        else if UnicodeEnds(LowerCase(UserInput), ['{']) then
          Inc(Comment)
        else if UnicodeEnds(LowerCase(UserInput), ['end', 'end;']) then begin
          Dec(NestedCount);
          if ASMActive then ASMActive := false;
        end else if UnicodeEnds(LowerCase(UserInput), ['asm']) then begin
          if not ASMActive then Inc(NestedCount) else
            raise ETopazException.Create(TOPAZ_RS_RUNTIME_INVALID_ASM_INSTRUCTION{%H-});
          ASMActive := true;
        end else if UnicodeEnds(LowerCase(UserInput), ['begin']) then
          Inc(NestedCount);
      end;

      Interpreter.CheckKeyboardInterrupt;
      Interpreter.Run(TOPAZ_CONSOLE_IO_NAME, UserCode);
    end;
  end;

  Terminate;
end;

constructor TTopazApplication.Create(TheOwner: TComponent);
begin
  inherited Create(TheOwner);

  StopOnException := false;
  WelcomeShown := false;

  Interpreter := TTopazInterpreter.Create;
end;

destructor TTopazApplication.Destroy;
begin
  Interpreter.Free;

  inherited Destroy;
end;

procedure TTopazApplication.HandleException(Sender: TObject);
var
  Buf: ShortString;
begin
  if not (ExceptObject is Exception) then begin
    TTopazConsole.ErrorTextColor := ccRed;
    SetLength(Buf, ExceptionErrorMessage(ExceptObject, ExceptAddr, @Buf[1], 255));
    WriteLn(StdErr, WideFormat(TOPAZ_RS_ERROR_MSG_NATIVE, [ExceptObject.ClassName, Buf]));
    TTopazConsole.ResetColors(tcsError);
  end else
    inherited HandleException(Sender);
end;

procedure TTopazApplication.ShowException(E: Exception);
begin
  TTopazConsole.ErrorTextColor := ccRed;
  if (E is ETopazSourceError) and not Assigned(ETopazSourceError(E).Interpreter) then
    WriteLn(StdErr, ETopazSourceError(E).ToString)
  else
    WriteLn(StdErr, WideFormat(TOPAZ_RS_ERROR_MSG_NATIVE, [E.ClassName, E.Message]));
  TTopazConsole.ResetColors(tcsError);
end;

var
  Application: TTopazApplication;
  {$IFDEF WINDOWS} OldConsoleEncoding: TSystemCodePage; {$ENDIF}

begin
  {$IFDEF DEBUG}
  if FileExists('heapinfo.txt') then
    DeleteFile('heapinfo.txt');
  SetHeapTraceOutput('heapinfo.txt');
  {$ENDIF}

  {$IFDEF WINDOWS}
  SetConsoleTitle(PChar('Topaz ' + '%d.%d.%d'.Format([TTopazInterpreter.TOPAZ_MAJOR, TTopazInterpreter.TOPAZ_MINOR, TTopazInterpreter.TOPAZ_RELEASE])));

  OldConsoleEncoding := GetConsoleOutputCP;
  SetConsoleOutputCP(CP_UTF16);
  {$ENDIF}

  TranslateErrorsRes('PL');

  Application := TTopazApplication.Create(nil);
  try
    Application.Title := 'Topaz';
    Application.Run;
  finally
    Application.Free;
  end;

  {$IFDEF WINDOWS}
  SetConsoleOutputCP(OldConsoleEncoding);
  {$ENDIF}

  {$IFDEF DEBUG}
  //ReadLn;
  {$ENDIF}
end.

