{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Console Helper
}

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
    ccBlack = 30, ccDarkRed, ccDarkGreen, ccDarkYellow, ccDarkBlue, ccDarkMagenta,
    ccDarkCyan, ccGray, ccDarkGray = 90, ccRed, ccGreen, ccYellow, ccBlue,
    ccMagenta, ccCyan, ccWhite
  {$ENDIF}
  );

  { TTopazConsole }

  TTopazConsole = class sealed
  private
    class var FErrorBackgroundColor: TTopazConsoleColor;
    class var FErrorTextColor: TTopazConsoleColor;
    class var FOutputBackgroundColor: TTopazConsoleColor;
    class var FOutputTextColor: TTopazConsoleColor;
    class var VirtualProcessing: Boolean;

    class procedure SetErrorBackgroundColor(AValue: TTopazConsoleColor); static;
    class procedure SetErrorTextColor(AValue: TTopazConsoleColor); static;
    class procedure SetOutputBackgroundColor(AValue: TTopazConsoleColor); static;
    class procedure SetOutputTextColor(AValue: TTopazConsoleColor); static;

    class procedure UpdateAttributes(const AStream: TTopazConsoleStream);
  public
    class function GetStreamHandle(const AStream: TTopazConsoleStream): {$IFDEF WINDOWS}HANDLE{$ELSE}PText{$ENDIF};
    class procedure ResetColors(const AStream: TTopazConsoleStream = tcsOutput); static;

    class procedure WriteFormattedText(AText, AStyle: UnicodeString);
    class function WindowSize: TSize;

    class property OutputTextColor: TTopazConsoleColor read FOutputTextColor write SetOutputTextColor;
    class property ErrorTextColor: TTopazConsoleColor read FErrorTextColor write SetErrorTextColor;
    class property OutputBackgroundColor: TTopazConsoleColor read FOutputBackgroundColor write SetOutputBackgroundColor;
    class property ErrorBackgroundColor: TTopazConsoleColor read FErrorBackgroundColor write SetErrorBackgroundColor;
  end;

implementation

uses Topaz.NativesAPI;

{$IFDEF WINDOWS}

var
  StdConsoleAttr: Word = 0;
  CurrentOutConsoleAttr, CurrentErrConsoleAttr: Word;

procedure InitWindowsConsoleProps;
var
  info: TConsoleScreenBufferInfo;
  lwMode: DWORD;
begin
  info.wAttributes := 0;
  FillChar(info, SizeOf(info), 0);

  if GetConsoleScreenBufferInfo(TTopazConsole.GetStreamHandle(tcsOutput), info) then
    StdConsoleAttr := info.wAttributes
  else
    StdConsoleAttr := Ord(ccGray);

  CurrentOutConsoleAttr := StdConsoleAttr;
  CurrentErrConsoleAttr := StdConsoleAttr;

  TTopazConsole.VirtualProcessing := false;
  if GetConsoleMode(TTopazConsole.GetStreamHandle(tcsOutput), @lwMode) then begin
    lwMode := lwMode or ENABLE_VIRTUAL_TERMINAL_PROCESSING;
    TTopazConsole.VirtualProcessing := SetConsoleMode(TTopazConsole.GetStreamHandle(tcsOutput), lwMode);
  end;
end;

{$ENDIF}

{ TTopazConsole }

class procedure TTopazConsole.SetErrorBackgroundColor(AValue: TTopazConsoleColor
  ); static;
begin
  if AValue = FErrorBackgroundColor then exit;

  FErrorBackgroundColor := AValue;
  UpdateAttributes(tcsError);
end;

class procedure TTopazConsole.SetErrorTextColor(AValue: TTopazConsoleColor);
  static;
begin
  if AValue = FErrorTextColor then exit;

  FErrorTextColor := AValue;
  UpdateAttributes(tcsError);
end;

class procedure TTopazConsole.SetOutputBackgroundColor(
  AValue: TTopazConsoleColor); static;
begin
  if AValue = FOutputBackgroundColor then exit;

  FOutputBackgroundColor := AValue;
  UpdateAttributes(tcsOutput);
end;

class procedure TTopazConsole.SetOutputTextColor(AValue: TTopazConsoleColor);
  static;
begin
  if AValue = FOutputTextColor then exit;

  FOutputTextColor := AValue;
  UpdateAttributes(tcsOutput);
end;

class procedure TTopazConsole.UpdateAttributes(
  const AStream: TTopazConsoleStream);
var
  TextColor, BgColor: Byte;
begin
  if AStream = tcsInput then exit;

  if AStream = tcsOutput then begin
    TextColor := Ord(OutputTextColor);
    BgColor := Ord(OutputBackgroundColor) {$IFDEF UNIX}+ 10{$ENDIF};
  end else begin
    TextColor := Ord(ErrorTextColor);
    BgColor := Ord(ErrorBackgroundColor) {$IFDEF UNIX}+ 10{$ENDIF};
  end;

  {$IFDEF WINDOWS}
  if AStream = tcsOutput then begin
    CurrentOutConsoleAttr := (CurrentOutConsoleAttr and $F0) or (TextColor and $0F);
    CurrentOutConsoleAttr := (CurrentOutConsoleAttr and $0F) or Word((BgColor shl 4) and $F0);
  end else begin
    CurrentErrConsoleAttr := (CurrentErrConsoleAttr and $F0) or (TextColor and $0F);
    CurrentErrConsoleAttr := (CurrentErrConsoleAttr and $0F) or Word((BgColor shl 4) and $F0);
  end;

  SetConsoleTextAttribute(GetStreamHandle(AStream), IfThen(AStream = tcsOutput, CurrentOutConsoleAttr, CurrentErrConsoleAttr));
  {$ELSE}
  Write(GetStreamHandle(AStream)^, AEC_START, 0, ';', TextColor, ';', BgColor, 'm');
  {$ENDIF}
end;

class function TTopazConsole.GetStreamHandle(const AStream: TTopazConsoleStream
  ): {$IFDEF WINDOWS}HANDLE{$ELSE}PText{$ENDIF};
begin
  {$IFDEF WINDOWS}
  case AStream of
    tcsInput: Result := GetStdHandle(STD_INPUT_HANDLE);
    tcsOutput: Result := GetStdHandle(STD_OUTPUT_HANDLE);
    tcsError: Result := GetStdHandle(STD_ERROR_HANDLE);
  end;
  {$ELSE}
  case AStream of
    tcsInput: Result := @Input;
    tcsOutput: Result := @Output;
    tcsError: Result := @ErrOutput;
  end;
  {$ENDIF}
end;

class procedure TTopazConsole.ResetColors(const AStream: TTopazConsoleStream);
begin
  if AStream = tcsInput then exit;

  {$IFDEF WINDOWS}
  if AStream = tcsOutput then CurrentOutConsoleAttr := StdConsoleAttr
  else CurrentErrConsoleAttr := StdConsoleAttr;

  if AStream = tcsOutput then begin
    FOutputTextColor := TTopazConsoleColor(StdConsoleAttr and $0F);
    FOutputBackgroundColor := TTopazConsoleColor((StdConsoleAttr shr 4) and $0F);
  end else begin
    FErrorTextColor := TTopazConsoleColor(StdConsoleAttr and $0F);
    FErrorBackgroundColor := TTopazConsoleColor((StdConsoleAttr shr 4) and $0F);
  end;
  {$ELSE}
  Write(GetStreamHandle(AStream)^, AEC_RESET);

  if AStream = tcsOutput then begin
    FOutputTextColor := ccWhite;
    FOutputBackgroundColor := ccBlack;
  end else begin
    FErrorTextColor := ccWhite;
    FErrorBackgroundColor := ccBlack;
  end;
  {$ENDIF}

  UpdateAttributes(AStream);
end;

class procedure TTopazConsole.WriteFormattedText(AText, AStyle: UnicodeString);
begin
  if VirtualProcessing then
    ConsoleWrite(AStyle);

  ConsoleWrite(AText);

  if VirtualProcessing then
    UpdateAttributes(tcsOutput);
end;

class function TTopazConsole.WindowSize: TSize;
begin

end;

initialization
  {$IFDEF WINDOWS}
  InitWindowsConsoleProps;
  {$ELSE}
  TTopazConsole.VirtualProcessing := true;
  {$ENDIF}

  TTopazConsole.ResetColors(tcsOutput);
  TTopazConsole.ResetColors(tcsError);

end.

