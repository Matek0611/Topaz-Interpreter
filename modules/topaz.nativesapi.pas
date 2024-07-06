{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Native Helper API
}

unit Topaz.NativesAPI;

{$mode objfpc}{$H+}

interface

uses
  {$ifdef Windows}Windows,{$endif}
  Classes, SysUtils, Character, FileUtil, Math;

var
  TOPAZ_DEFAULT_PACKAGES_PATH: UnicodeString = 'packages' + DirectorySeparator;

  TerminalVirtualProcessing: Boolean = {$ifdef Windows}false{$else}true{$endif};
  TopazArguments: array of UnicodeString;

const
  TOPAZ_MAJOR = 2024;
  TOPAZ_MINOR = 1;
  TOPAZ_FULL_VERSION = TOPAZ_MAJOR * 10000 + TOPAZ_MINOR;
  TOPAZ_BUILD_DATE = {$I %DATE%};
  TOPAZ_BUILD_TIME = {$I %TIME%};
  TOPAZ_TARGET_OS = {$I %FPCTargetOS%};
  TOPAZ_TARGET_CPU = {$I %FPCTargetCPU%};

  ESC_CHAR = #27;
  AEC_START = ESC_CHAR + '[';
  AEC_END = 'm';
  AEC_RESET = ESC_CHAR + '[0m';

  function TopazVersionText: UnicodeString;
  function TopazHelpText: UnicodeString;

  function ConsoleReadChar: UnicodeChar;
  function ConsoleReadLine: UnicodeString;
  function ConsoleRead: UnicodeString;
  procedure ConsoleWrite(AText: UnicodeString; AStyle: UnicodeString = '');
  procedure ConsoleWriteLine(AText: UnicodeString; AStyle: UnicodeString = ''); inline;
  procedure ConsoleError(AText: UnicodeString; AStyle: UnicodeString = '');
  procedure ConsoleErrorLine(AText: UnicodeString; AStyle: UnicodeString = ''); inline;
  function ConsoleCheckResetStyles: UnicodeString; inline;
  function ConsoleCheckStyles(AStyle: UnicodeString): UnicodeString; inline;
  function ConsoleRGB(ARed, AGreen, ABlue: Byte; ABackground: Boolean = false): UnicodeString;

  function ResolvePath(ACurrent, ANew: UnicodeString): UnicodeString;

implementation

uses Topaz.ErrorCodes, Topaz.SourceUtils;

function TopazVersionText: UnicodeString;
begin
  Result := ConsoleCheckResetStyles + ConsoleRGB(255, 255, 255, true) +
    ConsoleRGB(255, 124, 0) + 'T' +
    ConsoleRGB(255, 45, 32) + 'o' +
    ConsoleRGB(255, 19, 76) + 'p' +
    ConsoleRGB(159, 19, 78) + 'a' +
    ConsoleRGB(78, 5, 155) + 'z' +
    UnicodeFormat(' %d.%d', [TOPAZ_MAJOR, TOPAZ_MINOR]) + ConsoleCheckResetStyles + ' ' + LineEnding +
    '(' + TOPAZ_BUILD_DATE + ', ' + TOPAZ_BUILD_TIME + ') ' +
    '[' + TOPAZ_TARGET_OS + '/' + TOPAZ_TARGET_CPU + ']' + LineEnding +
    UnicodeFormat('Copyright (c) 2022-%d Marcin Stefanowicz et al.', [CurrentYear]) + LineEnding;
end;

function TopazHelpText: UnicodeString;
begin

end;

function ConsoleReadChar: UnicodeChar;
{$ifdef Windows}
var
  nread: DWORD = 0;
{$endif}
begin
  Result := #0;

  try
  {$ifdef Windows}
    ReadConsoleW(GetStdHandle(STD_INPUT_HANDLE), @Result, 1, nread, nil);
  {$else}
    Read(Result);
  {$endif}
  except
    Result := #0;

    {$ifndef Windows}
    raise ETopazRuntimeError.Create(recKeyboardInterrupt, []);
    {$endif}
  end;

  {$ifdef Windows}
  if (nread = 0) and (Result in [#0..#6]) then
    raise ETopazRuntimeError.Create(recKeyboardInterrupt, []);
  {$endif}
end;

function ConsoleReadLine: UnicodeString;
{$ifdef Windows}
var
  c: UnicodeChar;
  nread: DWORD = 0;
{$endif}
begin
  Result := '';

  try
  {$ifdef Windows}
    while ReadConsoleW(GetStdHandle(STD_INPUT_HANDLE), @c, 1, nread, nil) do begin
      case c of
        #0..#6, #10: break;
        #13: begin
          ReadConsoleW(GetStdHandle(STD_INPUT_HANDLE), @c, 1, nread, nil); // avoid #13#10 sequence
          break;
        end;
      end;

      Result += c;
    end;
  {$else}
    ReadLn(Result);
  {$endif}
  except
    Result := '';

    {$ifndef Windows}
    raise ETopazRuntimeError.Create(recKeyboardInterrupt, []);
    {$endif}
  end;

  {$ifdef Windows}
  if (nread = 0) and (c in [#0..#6]) and (Result = '') then
    raise ETopazRuntimeError.Create(recKeyboardInterrupt, []);
  {$endif}
end;

function ConsoleRead: UnicodeString;
{$ifdef Windows}
var
  c: UnicodeChar = #10;
  nread: DWORD = 0;
{$endif}
begin
  Result := '';

  try
  {$ifdef Windows}
    ReadConsoleW(GetStdHandle(STD_INPUT_HANDLE), @c, 1, nread, nil);
    while TCharacter.IsWhiteSpace(c) and (c <> #0) do
      ReadConsoleW(GetStdHandle(STD_INPUT_HANDLE), @c, 1, nread, nil);

    while c <> #0 do begin
      if TCharacter.IsWhiteSpace(c) then
        break;

      case c of
        #0..#6, #10: break;
        #13: begin
          ReadConsoleW(GetStdHandle(STD_INPUT_HANDLE), @c, 1, nread, nil); // avoid #13#10 sequence
          break;
        end;
      end;

      Result += c;
      ReadConsoleW(GetStdHandle(STD_INPUT_HANDLE), @c, 1, nread, nil);
    end;
  {$else}
    Read(Result);
  {$endif}
  except
    Result := '';

    {$ifndef Windows}
    raise ETopazRuntimeError.Create(recKeyboardInterrupt, []);
    {$endif}
  end;

  {$ifdef Windows}
  if (nread = 0) and (c in [#0..#6]) and (Result = '') then
    raise ETopazRuntimeError.Create(recKeyboardInterrupt, []);
  {$endif}
end;

procedure ConsoleWrite(AText: UnicodeString; AStyle: UnicodeString);
begin
  try
    Write(ConsoleCheckStyles(AStyle), AText, ConsoleCheckResetStyles);
  except
  end;
end;

procedure ConsoleWriteLine(AText: UnicodeString; AStyle: UnicodeString);
begin
  ConsoleWrite(AText + LineEnding, AStyle);
end;

procedure ConsoleError(AText: UnicodeString; AStyle: UnicodeString);
begin
  try
    Write(StdErr, ConsoleCheckStyles(AStyle), AText, ConsoleCheckResetStyles);
  except
  end;
end;

procedure ConsoleErrorLine(AText: UnicodeString; AStyle: UnicodeString);
begin
  ConsoleError(AText + LineEnding, AStyle);
end;

function ConsoleCheckResetStyles: UnicodeString;
begin
  Result := '';

  if TerminalVirtualProcessing then
    Result := AEC_RESET;
end;

function ConsoleCheckStyles(AStyle: UnicodeString): UnicodeString;
begin
  Result := '';

  if TerminalVirtualProcessing then
    Result := AStyle;
end;

function ConsoleRGB(ARed, AGreen, ABlue: Byte; ABackground: Boolean
  ): UnicodeString;
begin
  if not TerminalVirtualProcessing then
    exit('');

  Result := UnicodeFormat(AEC_START + '%d8;2;%d;%d;%dm', [IfThen(ABackground, 4, 3), ARed, AGreen, ABlue]);
end;

function ResolvePath(ACurrent, ANew: UnicodeString): UnicodeString;
begin
  Result := '';


end;

procedure SetupVirtualTerminalMode;
{$ifdef Windows}
var
  lwMode: DWORD;
{$endif}
begin
  {$ifdef Windows}
  if GetConsoleMode(GetStdHandle(STD_OUTPUT_HANDLE), @lwMode) then begin
    lwMode := lwMode or ENABLE_VIRTUAL_TERMINAL_PROCESSING;
    TerminalVirtualProcessing := SetConsoleMode(GetStdHandle(STD_OUTPUT_HANDLE), lwMode);
  end;

  if TerminalVirtualProcessing and GetConsoleMode(GetStdHandle(STD_ERROR_HANDLE), @lwMode) then begin
    lwMode := lwMode or ENABLE_VIRTUAL_TERMINAL_PROCESSING;
    SetConsoleMode(GetStdHandle(STD_ERROR_HANDLE), lwMode);
  end;
  {$endif}
end;

procedure SetupArguments;
var
  i, j: SizeInt;
  p: String;
begin
  SetLength(TopazArguments, 1);
  TopazArguments[0] := '';

  i := 1;
  while i < ParamCount do begin
    p := ParamStr(i);

    if p[1] <> '-' then
      break;

    if LowerCase(p[2]) in ['v', 'p', 'l'] then // interpreter opts with an arg
      Inc(i);

    Inc(i);
  end;

  if i > ParamCount then exit;

  SetLength(TopazArguments, ParamCount - i + 1);
  for j := i to ParamCount do
    TopazArguments[j - i] := {%H-}ParamStr(j);
end;

initialization
  TOPAZ_DEFAULT_PACKAGES_PATH := {%H-}ProgramDirectory + TOPAZ_DEFAULT_PACKAGES_PATH;

  SetupVirtualTerminalMode;
  SetupArguments;

end.

