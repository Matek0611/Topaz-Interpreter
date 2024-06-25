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
  Classes, SysUtils, Character;

const
  TOPAZ_DEFAULT_CORE_PATH = '.' + DirectorySeparator + 'core' + DirectorySeparator;

  TOPAZ_MAJOR = 1;
  TOPAZ_MINOR = 0;
  TOPAZ_RELEASE = 0;
  TOPAZ_FULL_VERSION = (TOPAZ_MAJOR * 100 + TOPAZ_MINOR) * 100 + TOPAZ_RELEASE;
  TOPAZ_BUILD_DATE = {$I %DATE%};
  TOPAZ_BUILD_TIME = {$I %TIME%};
  TOPAZ_TARGET_OS = {$I %FPCTargetOS%};
  TOPAZ_TARGET_CPU = {$I %FPCTargetCPU%};

  function ConsoleReadChar: UnicodeChar;
  function ConsoleReadLine: UnicodeString;
  function ConsoleRead: UnicodeString;
  procedure ConsoleWrite(AText: UnicodeString);
  procedure ConsoleWriteLine(AText: UnicodeString); inline;
  procedure ConsoleError(AText: UnicodeString);
  procedure ConsoleErrorLine(AText: UnicodeString); inline;

implementation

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
  end;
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
        #0, #10: break;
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
  end;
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
        #0, #10: break;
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
  end;
end;

procedure ConsoleWrite(AText: UnicodeString);
begin
  try
    Write(AText);
  except
  end;
end;

procedure ConsoleWriteLine(AText: UnicodeString);
begin
  ConsoleWrite(AText + LineEnding);
end;

procedure ConsoleError(AText: UnicodeString);
begin
  try
    Write(StdErr, AText);
  except
  end;
end;

procedure ConsoleErrorLine(AText: UnicodeString);
begin
  ConsoleError(AText + LineEnding);
end;

end.

