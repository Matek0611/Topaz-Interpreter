unit Topaz.Console;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math,
  {$IFDEF MSWINDOWS} Windows {$ENDIF} {$IFDEF UNIX} BaseUnix {$ENDIF};

const
  ESC_CHAR = #27;
  AEC_START = ESC_CHAR + '[';
  AEC_RESET = ESC_CHAR + '[0m';

type

  TTopazConsoleStream = (tcsInput = 0, tcsOutput, tcsError);

  TTopazConsoleColor = (
  {$IFDEF WINDOWS}
    ccBlack = 0, ccDarkBlue, ccDarkGreen, ccDarkCyan, ccDarkRed, ccDarkMagenta,
    ccDarkYellow, ccGray, ccDarkGray, ccBlue, ccGreen, ccCyan, ccRed, ccMagenta,
    ccYellow, ccWhite
  {$ELSE}

  {$ENDIF}
  );

  { TTopazConsole }

  TTopazConsole = class sealed
  private
    class function GetErrorTextColor: TTopazConsoleColor; static;
    class function GetOutputTextColor: TTopazConsoleColor; static;
    class function GetStreamHandle(const AStream: TTopazConsoleStream): {$IFDEF WINDOWS}DWord{$ELSE}Text{$ENDIF}; inline;
    class procedure SetErrorBackgroundColor(AValue: TTopazConsoleColor); static;
    class procedure SetErrorTextColor(AValue: TTopazConsoleColor); static;
    class procedure SetOutputBackgroundColor(AValue: TTopazConsoleColor); static;
    class procedure SetOutputTextColor(AValue: TTopazConsoleColor); static;
  public
    class procedure ResetColors(const AStream: TTopazConsoleStream = tcsOutput); static;

    class property OutputTextColor: TTopazConsoleColor read GetOutputTextColor write SetOutputTextColor;
    class property ErrorTextColor: TTopazConsoleColor read GetErrorTextColor write SetErrorTextColor;
    class property OutputBackgroundColor: TTopazConsoleColor read GetOutputTextColor write SetOutputBackgroundColor;
    class property ErrorBackgroundColor: TTopazConsoleColor read GetErrorTextColor write SetErrorBackgroundColor;
  end;

implementation

{$IFDEF WINDOWS}

var
  StdConsoleAttr: Word = 0;
  CurrentOutConsoleAttr, CurrentErrConsoleAttr: Word;

procedure InitWindowsConsoleProps;
var
  info: TConsoleScreenBufferInfo;
begin
  info.wAttributes := 0;
  FillChar(info, SizeOf(info), 0);

  if GetConsoleScreenBufferInfo(STD_OUTPUT_HANDLE, info) then
    StdConsoleAttr := info.wAttributes;

  CurrentOutConsoleAttr := StdConsoleAttr;
  CurrentErrConsoleAttr := StdConsoleAttr;
end;

{$ENDIF}

{ TTopazConsole }

class function TTopazConsole.GetErrorTextColor: TTopazConsoleColor; static;
begin

end;

class function TTopazConsole.GetOutputTextColor: TTopazConsoleColor; static;
begin

end;

class function TTopazConsole.GetStreamHandle(const AStream: TTopazConsoleStream
  ): {$IFDEF WINDOWS}DWord{$ELSE}Text{$ENDIF};
begin
  {$IFDEF WINDOWS}
  case AStream of
    tcsInput: Result := STD_INPUT_HANDLE;
    tcsOutput: Result := STD_OUTPUT_HANDLE;
    tcsError: Result := STD_ERROR_HANDLE;
  end;
  {$ELSE}
  case AStream of
    tcsInput: Result := Input;
    tcsOutput: Result := Output;
    tcsError: Result := ErrOutput;
  end;
  {$ENDIF}
end;

class procedure TTopazConsole.SetErrorBackgroundColor(AValue: TTopazConsoleColor
  ); static;
begin

end;

class procedure TTopazConsole.SetErrorTextColor(AValue: TTopazConsoleColor);
  static;
begin

end;

class procedure TTopazConsole.SetOutputBackgroundColor(
  AValue: TTopazConsoleColor); static;
begin

end;

class procedure TTopazConsole.SetOutputTextColor(AValue: TTopazConsoleColor);
  static;
begin

end;

class procedure TTopazConsole.ResetColors(const AStream: TTopazConsoleStream);
begin
  if AStream = tcsInput then exit;

  {$IFDEF WINDOWS}
  if AStream = tcsOutput then CurrentOutConsoleAttr := StdConsoleAttr
  else CurrentErrConsoleAttr := StdConsoleAttr;

  SetConsoleTextAttribute(GetStreamHandle(AStream), StdConsoleAttr);
  {$ELSE}
  Write(GetStreamHandle(AStream), AEC_RESET);
  {$ENDIF}
end;

initialization
  {$IFDEF WINDOWS}
  InitWindowsConsoleProps;
  {$ENDIF}

end.

