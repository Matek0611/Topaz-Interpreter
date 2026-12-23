{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Native Helper API
}

unit Topaz.NativesAPI;

{$mode objfpc}{$H+}
{$codepage utf8}
{$modeswitch advancedrecords}

interface

uses
  {$ifdef Windows}Windows,{$else}BaseUnix, Unix, ctypes,{$endif}
  Classes, SysUtils, Character, FileUtil, Math, fpjson, jsonparser,
  Topaz.SourceUtils;

type

  TTopazConsoleTableColumnAlignment = (tcaLeft, tcaCenter, tcaRight);

  { TTopazConsoleTableCell }

  TTopazConsoleTableCell = record
  public
    Content: UnicodeString;
  public
    constructor Create(AContent: UnicodeString);

    function GetLines(const AAlignment: TTopazConsoleTableColumnAlignment;
      AMaxWidth: SizeInt = 15): TTopazSourceStringArray;
  end;

  { TTopazConsoleTableColumn }

  TTopazConsoleTableColumn = record
  public
    Name: TTopazConsoleTableCell;
    Width: SizeInt;
    Alignment: TTopazConsoleTableColumnAlignment;
  public
    constructor Create(AName: UnicodeString; AWidth: SizeInt = 15;
      AAlignment: TTopazConsoleTableColumnAlignment = tcaLeft);
  end;

  { TTopazConsoleTable }

  TTopazConsoleTable = record
  public
    Columns: array of TTopazConsoleTableColumn;
    FirstRowIsHeader: Boolean;
  private
    Rows: array of array of TTopazConsoleTableCell;
  public
    constructor Create(AFirstRowIsHeader: Boolean);

    procedure AddColumn(AName: UnicodeString; AWidth: SizeInt = 15;
      AAlignment: TTopazConsoleTableColumnAlignment = tcaLeft);
    procedure AddRow(ACells: array of UnicodeString);

    function AsText: UnicodeString;
  end;

  TTopazConsoleColorLevel = (cclNone, ccl16, ccl256, cclTrueColor);

  TTopazConsoleReadCharEvent = function: UnicodeChar of object;
  TTopazConsoleWriteEvent = procedure(const AText: UnicodeString) of object;

var
  TOPAZ_DEFAULT_PACKAGES_PATH: UnicodeString = '../packages' + DirectorySeparator;
  TOPAZ_EXECUTABLE_PATH: String = '';

  TerminalVirtualProcessing: Boolean = {$ifdef Windows}false{$else}true{$endif};
  TopazArguments: array of UnicodeString;

  TopazHashSeed: array[0..1] of UInt64;

threadvar
  TopazConsoleReadCharHandler: TTopazConsoleReadCharEvent;
  TopazConsoleWriteHandler: TTopazConsoleWriteEvent;
  TopazConsoleErrorHandler: TTopazConsoleWriteEvent;

const
  TOPAZ_MAJOR = 2026;
  TOPAZ_MINOR = 1;
  TOPAZ_FULL_VERSION = TOPAZ_MAJOR * 10000 + TOPAZ_MINOR;
  TOPAZ_BUILD_DATE = {$I %DATE%};
  TOPAZ_BUILD_TIME = {$I %TIME%};
  TOPAZ_TARGET_OS = {$I %FPCTargetOS%};
  TOPAZ_TARGET_CPU = {$I %FPCTargetCPU%};
  TOPAZ_AUTHORS = 'Marcin Stefanowicz';
  TOPAZ_CONSOLE_IO_NAME = 'script';
  TOPAZ_CONSOLE_ARG_NAME = 'string script';

  ESC_CHAR = #27;
  AEC_START = ESC_CHAR + '[';
  ESC = ESC_CHAR;
  CSI = AEC_START;
  AEC_END = 'm';
  AEC_RESET = CSI + '0m';
  AEC_RESET_CURSOR = CSI + 'H';
  AEC_HIDE_CURSOR = CSI + '?25l';
  AEC_SHOW_CURSOR = CSI + '?25h';
  AEC_CLEAR_SCREEN = CSI + '2J';
  AEC_CLEAR_SCROLLBACK = CSI + '3J';
  AEC_ALTERNATE_BUFFER = CSI + '?1049';
  AEC_ALTERNATE_BUFFER_ON = AEC_ALTERNATE_BUFFER + 'h';
  AEC_ALTERNATE_BUFFER_OFF = AEC_ALTERNATE_BUFFER + 'l';
  AEC_EVENTS = CSI + '?1000h' + CSI + '?1002h' + CSI + '?1003h' + CSI + '?1006h';
  AEC_EVENTS_NONE = CSI + '?1000l' + CSI + '?1002l' + CSI + '?1003l' + CSI + '?1006l';
  AEC_BOLD = AEC_START + '1' + AEC_END;
  AEC_ITALIC = AEC_START + '3' + AEC_END;
  AEC_UNDERLINE = AEC_START + '4' + AEC_END;
  AEC_CROSSED = AEC_START + '9' + AEC_END;

  CONSOLE_TABLE_MIN_SIZE = 3;
  CONSOLE_TABLE_HEADER_TOP_LEFT = #$250F;
  CONSOLE_TABLE_HEADER_TOP_RIGHT = #$2513;
  CONSOLE_TABLE_HEADER_TOP_MIDDLE = #$2533;
  CONSOLE_TABLE_HEADER_BOTTOM_LEFT = #$2521;
  CONSOLE_TABLE_HEADER_BOTTOM_RIGHT = #$2529;
  CONSOLE_TABLE_HEADER_BOTTOM_MIDDLE = #$2547;
  CONSOLE_TABLE_HEADER_VERT = #$2503;
  CONSOLE_TABLE_HEADER_HORZ = #$2501;
  CONSOLE_TABLE_TOP_LEFT = #$250C;
  CONSOLE_TABLE_TOP_RIGHT = #$2510;
  CONSOLE_TABLE_TOP_MIDDLE = #$252C;
  CONSOLE_TABLE_CELL_VERT = #$2502;
  CONSOLE_TABLE_CELL_HORZ = #$2500;
  CONSOLE_TABLE_CELL_LEFT = #$251C;
  CONSOLE_TABLE_CELL_RIGHT = #$2524;
  CONSOLE_TABLE_CELL_MIDDLE = #$253C;
  CONSOLE_TABLE_FOOTER_LEFT = #$2514;
  CONSOLE_TABLE_FOOTER_RIGHT = #$2518;
  CONSOLE_TABLE_FOOTER_MIDDLE = #$2534;

  scMeta = $1000;

  function TopazVersionText: UnicodeString;
  function TopazHelpText: UnicodeString;

  function IsNativeTopazSupported: Boolean;

  function KeyboardInterrupted: Boolean; inline;
  procedure CancelKeyboardInterrupt;

  function TopazGetJSON(const AText: String): TJSONData;
function TopazUTF8Decode(const AText: RawByteString): UnicodeString;

function ConsoleReadChar: UnicodeChar;
  function ConsoleReadLine: UnicodeString;
  function ConsoleRead: UnicodeString;
  function ConsoleReadRawLine: UnicodeString;
  function ConsoleReadBuffer(var ABuffer: array of UnicodeChar): Boolean;
  function ConsoleReadBlockRaw(const ASize: SizeInt): RawByteString;
  function ConsoleReadBlock(const ASize: SizeInt): UnicodeString;

  procedure ConsoleWrite(AText: UnicodeString; AStyle: UnicodeString = '');
  procedure ConsoleWriteLine(AText: UnicodeString; AStyle: UnicodeString = ''); inline;
  function ConsoleWriteRaw(AText: AnsiString): SizeInt; overload;
  function ConsoleWriteRaw(AText: UnicodeString): SizeInt; overload;
  procedure ConsoleFlushFast;
  procedure ConsoleWriteFast(AText: UnicodeString);
  procedure ConsoleError(AText: UnicodeString; AStyle: UnicodeString = '');
  procedure ConsoleErrorLine(AText: UnicodeString; AStyle: UnicodeString = ''); inline;
  function ConsoleResetStyles: UnicodeString; inline;
  function ConsoleCheckStyles(AStyle: UnicodeString): UnicodeString; inline;
  function ConsoleStripStyles(AText: UnicodeString): UnicodeString;
  function ConsoleRGB(ARed, AGreen, ABlue: Byte; ABackground: Boolean = false): UnicodeString; inline;
  function ConsoleAEC(AAEC: UnicodeString): UnicodeString; inline;

  function TopazHash(const AValue: Pointer; const ASize: SizeUInt): UInt64; inline;

  function HasEnvVar(AName: UnicodeString): Boolean; inline;
  function EnvVar(AName: UnicodeString): UnicodeString; inline;

  function ShortcutAsText(const AShortCut: TShortCut): UnicodeString;
  function KeyToShortcut(const AKey: Word; const AShift: TShiftState): TShortCut;

  function SystemConsoleColorLevel: TTopazConsoleColorLevel; inline;

function TopazProgramFile(const APath: UnicodeString): UnicodeString;

implementation

uses Topaz.ErrorCodes;

{$ifndef Windows}
procedure setlocale(cat: integer; p: pchar); cdecl; external 'libc';

const
  LC_ALL = 6;
{$endif}

var
  KeyboardInterrupt: Boolean = false;
  ConsoleReadPendingBytes: RawByteString = '';
  ConsoleRedirectedInputText: UnicodeString = '';
  ConsolePushedByte: Integer = -1;

{ TTopazConsoleTableCell }

constructor TTopazConsoleTableCell.Create(AContent: UnicodeString);
begin
  if AContent = '' then
    Content := ' '
  else
    Content := AContent;
end;

function TTopazConsoleTableCell.GetLines(
  const AAlignment: TTopazConsoleTableColumnAlignment; AMaxWidth: SizeInt
  ): TTopazSourceStringArray;
var
  i: SizeInt = 1;
  linetxt: UnicodeString = '';
  linesize: SizeInt = 0;

  function SkipAEC: Boolean; inline;
  begin
    if (Content[i] <> ESC_CHAR) or ((i+1 <= Length(Content)) and (Content[i+1] <> '[')) then
      exit(false);

    Result := true;

    Inc(i, 2);
    linetxt += AEC_START;

    while i <= Length(Content) do begin
      linetxt += Content[i];

      if Content[i] = AEC_END then begin
        Inc(i);
        break;
      end;

      Inc(i);
    end;
  end;

  procedure AddLine(ANextChar: UnicodeChar = #0); inline;
  var
    pd, j: SizeInt;
    nline: UnicodeString = '';
  begin
    if (ANextChar <> #0) and not TCharacter.IsWhiteSpace(linetxt[linesize]) and not TCharacter.IsWhiteSpace(ANextChar) then begin
      for j := linesize downto 1 do begin
        if TCharacter.IsWhiteSpace(linetxt[j]) then begin
          nline := Copy(linetxt, j+1, Length(linetxt));
          linetxt := Copy(linetxt, 1, j-1);
          linesize := Length(linetxt);
          break;
        end;
      end;
    end;

    pd := AMaxWidth - linesize;

    if AAlignment = tcaCenter then
      pd := pd div 2;

    SetLength(Result, Length(Result) + 1);

    case AAlignment of
      tcaLeft : Result[High(Result)] := linetxt + (pd * ' ');
      tcaCenter: Result[High(Result)] := (pd * ' ') + linetxt + ((pd + IfThen((AMaxWidth - linesize) mod 2 <> 0, 1, 0)) * ' ');
      tcaRight: Result[High(Result)] := (pd * ' ') + linetxt;
    end;

    Result[High(Result)] := ConsoleResetStyles + Result[High(Result)] + ConsoleResetStyles;

    linetxt := nline;
    linesize := Length(nline);
  end;

begin
  Result := nil;
  SetLength(Result, 0);

  while i <= Length(Content) do begin
    if SkipAEC then
      continue;

    if Content[i] in [#10, #13] then begin
      if ((Content[i] = #13) and (DefaultTextLineBreakStyle = tlbsCR))
        or ((Content[i] = #10) and (DefaultTextLineBreakStyle <> tlbsCR)) then
          AddLine(Content[i+1]);

      Inc(i);
      continue;
    end;

    if (linesize = 0) and TCharacter.IsWhiteSpace(Content[i]) then begin
      Inc(i);
      continue;
    end;

    linetxt += Content[i];
    Inc(linesize);
    Inc(i);

    if linesize = AMaxWidth then
      AddLine(Content[i]);
  end;

  if linetxt <> '' then
    AddLine;
end;

{ TTopazConsoleTableColumn }

constructor TTopazConsoleTableColumn.Create(AName: UnicodeString;
  AWidth: SizeInt; AAlignment: TTopazConsoleTableColumnAlignment);
begin
  Name := TTopazConsoleTableCell.Create(AName);
  Width := Max(AWidth, CONSOLE_TABLE_MIN_SIZE);
  Alignment := AAlignment;
end;

{ TTopazConsoleTable }

constructor TTopazConsoleTable.Create(AFirstRowIsHeader: Boolean);
begin
  Columns := nil;
  Rows := nil;
  FirstRowIsHeader := AFirstRowIsHeader;

  SetLength(Rows, 1);
end;

procedure TTopazConsoleTable.AddColumn(AName: UnicodeString; AWidth: SizeInt;
  AAlignment: TTopazConsoleTableColumnAlignment);
begin
  SetLength(Columns, Length(Columns) + 1);
  SetLength(Rows[0], Length(Columns));

  Columns[High(Columns)] := TTopazConsoleTableColumn.Create(AName, AWidth, AAlignment);
  Rows[0, High(Columns)] := Columns[High(Columns)].Name;
end;

procedure TTopazConsoleTable.AddRow(ACells: array of UnicodeString);
var
  i: SizeInt;
begin
  SetLength(Rows, Length(Rows) + 1);
  SetLength(Rows[High(Rows)], Length(ACells));

  for i := Low(ACells) to High(ACells) do
    Rows[High(Rows), i] := TTopazConsoleTableCell.Create(ACells[i]);
end;

function TTopazConsoleTable.AsText: UnicodeString;
var
  fullwidth, i: SizeInt;

  function DrawLine(ALine, ALeft, AMiddle, ARight: UnicodeString): UnicodeString; inline;
  var
    j: SizeInt;
  begin
    Result := ALeft;

    for j := Low(Columns) to High(Columns) do begin
      Result += (Columns[j].Width + 2) * ALine;

      if j < High(Columns) then
        Result += AMiddle;
    end;

    Result += ARight + LineEnding;
  end;

  function DrawRow(AIndex: SizeInt; ASeparator: UnicodeString): UnicodeString; inline;
  var
    j, k, oldsize: SizeInt;
    rowlines: array of TTopazSourceStringArray = nil;
    maxlines: SizeInt = 0;
  begin
    Result := '';
    SetLength(rowlines, Length(Columns));

    if (AIndex < 0) or (AIndex >= Length(Rows)) then
      exit;

    for j := Low(Rows[AIndex]) to High(Rows[AIndex]) do begin
      rowlines[j] := Rows[AIndex, j].GetLines(Columns[j].Alignment, Columns[j].Width);
      maxlines := Max(maxlines, Length(rowlines[j]));
    end;

    for j := Low(rowlines) to High(rowlines) do begin
      oldsize := Length(rowlines[j]);

      if oldsize >= maxlines then
        continue;

      SetLength(rowlines[j], maxlines);

      for k := oldsize to maxlines-1 do
        rowlines[j, k] := Columns[j].Width {%H-}* ' ';
    end;

    for j := 0 to maxlines-1 do begin
      Result += ASeparator;

      for k := Low(Columns) to High(Columns) do begin
        Result += ' ' + rowlines[k, j] + ' ';

        if k < High(Columns) then
          Result += ASeparator;
      end;

      Result += ASeparator + LineEnding;
    end;
  end;

begin
  Result := '';

  if ((Length(Rows) = 0) and (Length(Columns) = 0)) or (Length(Columns) = 0) then
    exit;

  fullwidth := 4 + 3 * (Length(Columns) - 1);
  for i := Low(Columns) to High(Columns) do
    fullwidth += Columns[i].Width;

  if FirstRowIsHeader then
    Result += DrawLine(CONSOLE_TABLE_HEADER_HORZ, CONSOLE_TABLE_HEADER_TOP_LEFT, CONSOLE_TABLE_HEADER_TOP_MIDDLE, CONSOLE_TABLE_HEADER_TOP_RIGHT)
  else
    Result += DrawLine(CONSOLE_TABLE_CELL_HORZ, CONSOLE_TABLE_TOP_LEFT, CONSOLE_TABLE_TOP_MIDDLE, CONSOLE_TABLE_TOP_RIGHT);

  if FirstRowIsHeader then begin
    Result += DrawRow(0, IfThen(FirstRowIsHeader, CONSOLE_TABLE_HEADER_VERT, CONSOLE_TABLE_CELL_VERT));
    Result += DrawLine(CONSOLE_TABLE_HEADER_HORZ, CONSOLE_TABLE_HEADER_BOTTOM_LEFT, CONSOLE_TABLE_HEADER_BOTTOM_MIDDLE, CONSOLE_TABLE_HEADER_BOTTOM_RIGHT);
  end;

  for i := 1 to High(Rows) do begin
    Result += DrawRow(i, CONSOLE_TABLE_CELL_VERT);

    if i < High(Rows) then
      Result += DrawLine(CONSOLE_TABLE_CELL_HORZ, CONSOLE_TABLE_CELL_LEFT, CONSOLE_TABLE_CELL_MIDDLE, CONSOLE_TABLE_CELL_RIGHT);
  end;

  Result += DrawLine(CONSOLE_TABLE_CELL_HORZ, CONSOLE_TABLE_FOOTER_LEFT, CONSOLE_TABLE_FOOTER_MIDDLE, CONSOLE_TABLE_FOOTER_RIGHT);
end;


function TopazVersionText: UnicodeString;
begin
  Result := ConsoleResetStyles + ConsoleRGB(255, 255, 255, true) +
    ConsoleRGB(255, 124, 0) + 'T' +
    ConsoleRGB(255, 45, 32) + 'o' +
    ConsoleRGB(255, 19, 76) + 'p' +
    ConsoleRGB(159, 19, 78) + 'a' +
    ConsoleRGB(78, 5, 155) + 'z' +
    UnicodeFormat(' %d.%d', [TOPAZ_MAJOR, TOPAZ_MINOR]) + ConsoleResetStyles + ' ' + LineEnding +
    '(' + TOPAZ_BUILD_DATE + ', ' + TOPAZ_BUILD_TIME + ') ' +
    '[' + TOPAZ_TARGET_OS + '/' + TOPAZ_TARGET_CPU + ']' + LineEnding +
    UnicodeFormat('Copyright (c) 2022-%d Marcin Stefanowicz et al.', [CurrentYear]) + LineEnding;
end;

function TopazHelpText: UnicodeString;
var
  table: TTopazConsoleTable;
begin
  Result := ConsoleResetStyles + ConsoleRGB(255, 124, 0) +
    TopazHelpInfo[0] + ConsoleResetStyles + LineEnding +
    '  topaz ' + TopazHelpInfo[1] + ConsoleResetStyles + LineEnding + LineEnding;

  table := TTopazConsoleTable.Create(true);

  table.AddColumn(ConsoleAEC(AEC_BOLD) + TopazHelpInfo[3], 20);
  table.AddColumn(ConsoleAEC(AEC_BOLD) + TopazHelpInfo[4], 15, tcaCenter);
  table.AddColumn(ConsoleAEC(AEC_BOLD) + TopazHelpInfo[5], 30);

  table.AddRow([ConsoleAEC(AEC_ITALIC) + '-?' + LineEnding + ConsoleAEC(AEC_ITALIC) + '-h' + LineEnding + ConsoleAEC(AEC_ITALIC) + '--help', '-', TopazHelpInfo[6]]);
  table.AddRow([ConsoleAEC(AEC_ITALIC) + '-i' + LineEnding + ConsoleAEC(AEC_ITALIC) + '--interactive', '-', TopazHelpInfo[7]]);
  table.AddRow([ConsoleAEC(AEC_ITALIC) + '-l' + LineEnding + ConsoleAEC(AEC_ITALIC) + '--language', TopazHelpInfo[8], TopazHelpInfo[9]]);
  table.AddRow([ConsoleAEC(AEC_ITALIC) + '-p' + LineEnding + ConsoleAEC(AEC_ITALIC) + '--packages', TopazHelpInfo[10], TopazHelpInfo[11]]);
  table.AddRow([ConsoleAEC(AEC_ITALIC) + '--package-set', TopazHelpInfo[28], TopazHelpInfo[29]]);
  table.AddRow([ConsoleAEC(AEC_ITALIC) + '-v' + LineEnding + ConsoleAEC(AEC_ITALIC) + '--verbosity', TopazHelpInfo[12], TopazHelpInfo[13]]);
  table.AddRow([ConsoleAEC(AEC_ITALIC) + '--virtual-terminal', '-', TopazHelpInfo[14]]);
  table.AddRow([ConsoleAEC(AEC_ITALIC) + '--tui', '-', TopazHelpInfo[15]]);
  table.AddRow([ConsoleAEC(AEC_ITALIC) + '--export-translations', TopazHelpInfo[19], TopazHelpInfo[27]]);
  table.AddRow([ConsoleAEC(AEC_ITALIC) + '-c' + LineEnding + ConsoleAEC(AEC_ITALIC) + '--code', TopazHelpInfo[16], TopazHelpInfo[17]]);
  table.AddRow([ConsoleAEC(AEC_ITALIC) + '-m' + LineEnding + ConsoleAEC(AEC_ITALIC) + '--module', TopazHelpInfo[21], TopazHelpInfo[22]]);
  table.AddRow([ConsoleAEC(AEC_ITALIC) + '-w' + LineEnding + ConsoleAEC(AEC_ITALIC) + '--version', '-', TopazHelpInfo[18]]);
  table.AddRow([ConsoleAEC(AEC_ITALIC) + '-d' + LineEnding + ConsoleAEC(AEC_ITALIC) + '--disassemble', TopazHelpInfo[19] + '*', TopazHelpInfo[20]]);
  table.AddRow([ConsoleAEC(AEC_ITALIC) + '-O' + LineEnding + ConsoleAEC(AEC_ITALIC) + '--optimization-level', TopazHelpInfo[23], TopazHelpInfo[24]]);
  table.AddRow([ConsoleAEC(AEC_ITALIC) + '--friendly-errors', TopazHelpInfo[26], TopazHelpInfo[25]]);

  Result += ConsoleRGB(255, 124, 0) + TopazHelpInfo[2] + ConsoleResetStyles + LineEnding + table.AsText;
end;

function IsNativeTopazSupported: Boolean;
begin
  Result :=
    {$if defined(CPU64) and (defined(CPUAARCH64) or defined(CPUX86_64))}
      True
    {$else}
      False
    {$endif};
end;

function KeyboardInterrupted: Boolean;
begin
  Result := KeyboardInterrupt;
end;

procedure CancelKeyboardInterrupt;
begin
  KeyboardInterrupt := false;
end;

{$ifdef Windows}
function IsConsoleHandle(AHandle: THandle): Boolean;
var
  Mode: DWORD;
begin
  Result := GetConsoleMode(AHandle, Mode);
end;
{$endif}

function ReadStdInByte(out AByte: Byte): Boolean;
{$ifdef Windows}
var
  ReadCount: DWORD = 0;
{$endif}
begin
  if ConsolePushedByte >= 0 then begin
    AByte := ConsolePushedByte;
    ConsolePushedByte := -1;
    exit(True);
  end;

  AByte := 0;
  {$ifdef Windows}
  Result := ReadFile(GetStdHandle(STD_INPUT_HANDLE), AByte, 1, ReadCount, nil) and (ReadCount = 1);
  {$else}
  Result := fpRead(StdInputHandle, AByte, 1) = 1;
  {$endif}
end;

function ReadStdInChar(out AChar: UnicodeChar): Boolean;
const
  Replacement = UnicodeChar($FFFD);
var
  Lead, Next, Low, High: Byte;
  CodePoint: Cardinal;
  Remaining: Integer;
begin
  if ConsoleRedirectedInputText <> '' then begin
    AChar := ConsoleRedirectedInputText[1];
    Delete(ConsoleRedirectedInputText, 1, 1);
    exit(True);
  end;

  AChar := #0;
  if not ReadStdInByte(Lead) then
    exit(False);
  Result := True;

  Low := $80;
  High := $BF;
  case Lead of
    $00..$7F: begin
      AChar := UnicodeChar(Lead);
      exit;
    end;
    $C2..$DF: begin
      Remaining := 1;
      CodePoint := Lead and $1F;
    end;
    $E0..$EF: begin
      Remaining := 2;
      CodePoint := Lead and $0F;
      if Lead = $E0 then
        Low := $A0;
      if Lead = $ED then
        High := $9F;
    end;
    $F0..$F4: begin
      Remaining := 3;
      CodePoint := Lead and $07;
      if Lead = $F0 then
        Low := $90;
      if Lead = $F4 then
        High := $8F;
    end;
  else
    AChar := Replacement;
    exit;
  end;

  while Remaining > 0 do begin
    if not ReadStdInByte(Next) then begin
      AChar := Replacement;
      exit;
    end;
    if (Next < Low) or (Next > High) then begin
      ConsolePushedByte := Next;
      AChar := Replacement;
      exit;
    end;
    CodePoint := (CodePoint shl 6) or (Next and $3F);
    Low := $80;
    High := $BF;
    Dec(Remaining);
  end;

  if CodePoint < $10000 then
    AChar := UnicodeChar(CodePoint)
  else begin
    Dec(CodePoint, $10000);
    AChar := UnicodeChar($D800 or (CodePoint shr 10));
    ConsoleRedirectedInputText := UnicodeChar($DC00 or (CodePoint and $3FF));
  end;
end;

function ConsoleReadChar: UnicodeChar;
{$ifdef Windows}
var
  nread: DWORD = 0;
{$endif}
begin
  if Assigned(TopazConsoleReadCharHandler) then
    exit(TopazConsoleReadCharHandler());

  Result := #0;
  ConsoleFlushFast;

  try
  {$ifdef Windows}
    if not IsConsoleHandle(GetStdHandle(STD_INPUT_HANDLE)) then begin
      if not ReadStdInChar(Result) then
        raise ETopazRuntimeError.Create(recKeyboardInterrupt, []);
      exit;
    end;
    ReadConsoleW(GetStdHandle(STD_INPUT_HANDLE), @Result, 1, nread, nil);
  {$else}
    if not ReadStdInChar(Result) then
      raise ETopazRuntimeError.Create(recKeyboardInterrupt, []);
  {$endif}
  except
    Result := #0;

    {$ifndef Windows}
    raise;
    {$endif}
  end;

  {$ifdef Windows}
  if (nread = 0) and (Result in [#0..#6]) then
    raise ETopazRuntimeError.Create(recKeyboardInterrupt, []);
  {$endif}
end;

function ConsoleReadLine: UnicodeString;
var
  c: UnicodeChar;
{$ifdef Windows}
  nread: DWORD = 0;
{$endif}
begin
  Result := '';

  ConsoleFlushFast;
  if Assigned(TopazConsoleReadCharHandler) then begin
    while True do begin
      c := TopazConsoleReadCharHandler();
      if c in [#0, #10, #13] then
        break;
      Result += c;
    end;
    exit;
  end;

  try
  {$ifdef Windows}
    if not IsConsoleHandle(GetStdHandle(STD_INPUT_HANDLE)) then begin
      while ReadStdInChar(c) do begin
        if c in [#0..#6, #10] then
          break;
        if c = #13 then
          continue;
        Result += c;
      end;
      exit;
    end;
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
    while True do begin
      if not ReadStdInChar(c) then begin
        if Result = '' then
          raise ETopazRuntimeError.Create(recKeyboardInterrupt, []);
        break;
      end;

      if c in [#0..#6, #10, #13] then
        break;

      Result += c;
    end;
  {$endif}
  except
    Result := '';

    {$ifndef Windows}
    raise;
    {$endif}
  end;

  {$ifdef Windows}
  if (nread = 0) and (c in [#0..#6]) and (Result = '') then
    raise ETopazRuntimeError.Create(recKeyboardInterrupt, []);
  {$endif}
end;

function ConsoleRead: UnicodeString;
var
  c: UnicodeChar = #10;
{$ifdef Windows}
  nread: DWORD = 0;
{$endif}
begin
  Result := '';
  if Assigned(TopazConsoleReadCharHandler) then begin
    repeat
      c := TopazConsoleReadCharHandler();
    until (c = #0) or not TCharacter.IsWhiteSpace(c);
    while (c <> #0) and not TCharacter.IsWhiteSpace(c) do begin
      Result += c;
      c := TopazConsoleReadCharHandler();
    end;
    exit;
  end;

  try
  {$ifdef Windows}
    if not IsConsoleHandle(GetStdHandle(STD_INPUT_HANDLE)) then begin
      c := ConsoleReadChar;
      while TCharacter.IsWhiteSpace(c) and (c <> #0) and
        not KeyboardInterrupted do
        c := ConsoleReadChar;
      while (c <> #0) and not TCharacter.IsWhiteSpace(c) and
        not KeyboardInterrupted do begin
        Result += c;
        c := ConsoleReadChar;
      end;
      exit;
    end;
    ReadConsoleW(GetStdHandle(STD_INPUT_HANDLE), @c, 1, nread, nil);
    while TCharacter.IsWhiteSpace(c) and (c <> #0) and not KeyboardInterrupted do
      ReadConsoleW(GetStdHandle(STD_INPUT_HANDLE), @c, 1, nread, nil);

    while (c <> #0) and not KeyboardInterrupted do begin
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
    while True do begin
      if not ReadStdInChar(c) then begin
        if Result = '' then
          raise ETopazRuntimeError.Create(recKeyboardInterrupt, []);
        break;
      end;

      if (c in [#0..#6, #10, #13]) or TCharacter.IsWhiteSpace(c) then
        break;

      Result += c;
    end;
  {$endif}
  except
    Result := '';

    {$ifndef Windows}
    raise;
    {$endif}
  end;

  {$ifdef Windows}
  if ((nread = 0) and (c in [#0..#6]) and (Result = '')) or KeyboardInterrupted then
    raise ETopazRuntimeError.Create(recKeyboardInterrupt, []);
  {$endif}
end;

function ConsoleReadRawLine: UnicodeString;
var
  B: Byte;
  S: RawByteString;
  ReadNow: Integer;
  {$ifdef Windows}
  Count: DWORD;
  {$endif}
begin
  if Assigned(TopazConsoleReadCharHandler) then
    exit(ConsoleReadLine);

  S := '';

  while True do begin
    {$ifdef Windows}
    if not ReadFile(GetStdHandle(STD_INPUT_HANDLE), B, 1, Count, nil) or (Count = 0) then
      break;
    {$else}
    ReadNow := fpRead(0, @B, 1);

    if ReadNow <= 0 then
      break;
    {$endif}

    if B = 10 then
      break;

    if B = 13 then
      continue;

    S += AnsiChar(B);
  end;

  Result := TopazUTF8Decode(S);
end;

function ConsoleReadBuffer(var ABuffer: array of UnicodeChar): Boolean;
var
  ByteBuf: array[0..255] of Byte;
  InputBytes: RawByteString;
  BytesRead: Integer;
  i, o, PendingStart, PreviousLength: Integer;
  b: Byte;
  CodePoint: Cardinal;
{$ifdef Windows}
  ReadCount: DWORD = 0;
{$endif}
begin
  Result := False;
  if Length(ABuffer) = 0 then
    exit;

  FillChar(ABuffer[0], Length(ABuffer) * SizeOf(ABuffer[0]), 0);

  if Assigned(TopazConsoleReadCharHandler) then begin
    for i := 0 to High(ABuffer) do begin
      ABuffer[i] := TopazConsoleReadCharHandler();
      if ABuffer[i] = #0 then
        break;
      Result := True;
      if ABuffer[i] in [#10, #13] then
        break;
    end;
    exit;
  end;

  {$ifdef Windows}
  if not ReadFile(GetStdHandle(STD_INPUT_HANDLE), ByteBuf, Length(ByteBuf), ReadCount, nil) then
    exit;
  BytesRead := ReadCount;
  {$else}
  BytesRead := fpRead(StdInputHandle, @ByteBuf[0], Length(ByteBuf));
  if BytesRead <= 0 then
    exit;
  {$endif}

  InputBytes := ConsoleReadPendingBytes;
  ConsoleReadPendingBytes := '';
  PreviousLength := Length(InputBytes);
  SetLength(InputBytes, PreviousLength + BytesRead);
  if BytesRead > 0 then
    Move(ByteBuf[0], InputBytes[PreviousLength + 1], BytesRead);
  i := 1;
  o := 0;
  PendingStart := 0;

  while (i <= Length(InputBytes)) and (o < Length(ABuffer)) do begin
    b := Ord(InputBytes[i]);

    if b < $80 then begin
      ABuffer[o] := UnicodeChar(b);
      Inc(i);
      Inc(o);
      continue;
    end;

    if (b >= $C2) and (b <= $DF) then begin
      if i + 1 > Length(InputBytes) then begin
        PendingStart := i;
        break;
      end;
      if (Ord(InputBytes[i + 1]) and $C0) <> $80 then begin
        Inc(i);
        continue;
      end;

      CodePoint := ((b and $1F) shl 6) or
        (Ord(InputBytes[i + 1]) and $3F);

      ABuffer[o] := UnicodeChar(CodePoint);
      Inc(i, 2);
      Inc(o);
      continue;
    end;

    if (b >= $E0) and (b <= $EF) then begin
      if i + 2 > Length(InputBytes) then begin
        PendingStart := i;
        break;
      end;
      if ((Ord(InputBytes[i + 1]) and $C0) <> $80) or
        ((Ord(InputBytes[i + 2]) and $C0) <> $80) then begin
        Inc(i);
        continue;
      end;

      CodePoint := ((b and $0F) shl 12) or
        ((Ord(InputBytes[i + 1]) and $3F) shl 6) or
        (Ord(InputBytes[i + 2]) and $3F);
      if ((b = $E0) and (Ord(InputBytes[i + 1]) < $A0)) or
        ((b = $ED) and (Ord(InputBytes[i + 1]) >= $A0)) then begin
        Inc(i);
        continue;
      end;

      ABuffer[o] := UnicodeChar(CodePoint);
      Inc(i, 3);
      Inc(o);
      continue;
    end;

    if (b >= $F0) and (b <= $F4) then begin
      if i + 3 > Length(InputBytes) then begin
        PendingStart := i;
        break;
      end;
      if ((Ord(InputBytes[i + 1]) and $C0) <> $80) or
        ((Ord(InputBytes[i + 2]) and $C0) <> $80) or
        ((Ord(InputBytes[i + 3]) and $C0) <> $80) then begin
        Inc(i);
        continue;
      end;

      CodePoint := ((b and $07) shl 18) or
        ((Ord(InputBytes[i + 1]) and $3F) shl 12) or
        ((Ord(InputBytes[i + 2]) and $3F) shl 6) or
        (Ord(InputBytes[i + 3]) and $3F);
      if ((b = $F0) and (Ord(InputBytes[i + 1]) < $90)) or
        ((b = $F4) and (Ord(InputBytes[i + 1]) > $8F)) then begin
        Inc(i);
        continue;
      end;

      Dec(CodePoint, $10000);

      if o + 1 >= Length(ABuffer) then begin
        PendingStart := i;
        break;
      end;

      ABuffer[o] :=
        UnicodeChar($D800 or (CodePoint shr 10));
      ABuffer[o+1] :=
        UnicodeChar($DC00 or (CodePoint and $3FF));

      Inc(i, 4);
      Inc(o, 2);
      continue;
    end;

    Inc(i);
  end;

  if (PendingStart = 0) and (i <= Length(InputBytes)) then
    PendingStart := i;
  if PendingStart > 0 then
    ConsoleReadPendingBytes := Copy(InputBytes, PendingStart, MaxInt);

  if o < Length(ABuffer) then
    ABuffer[o] := #0;

  Result := o > 0;
end;

function ConsoleReadBlockRaw(const ASize: SizeInt): RawByteString;
var
  ByteBuf: array of Byte = nil;
  TotalRead: SizeInt;
  ReadNow: SizeInt;
  CharBytes: UTF8String;
  C: UnicodeChar;
{$ifdef Windows}
  TmpRead: DWORD;
  Handle: THandle;
{$endif}
begin
  Result := '';

  if ASize <= 0 then
    exit;

  if Assigned(TopazConsoleReadCharHandler) then begin
    while Length(Result) < ASize do begin
      C := TopazConsoleReadCharHandler();
      if C = #0 then
        break;
      CharBytes := UTF8Encode(UnicodeString(C));
      Result += CharBytes;
    end;
    exit;
  end;

  SetLength(ByteBuf, ASize);

  TotalRead := 0;

  {$ifdef Windows}
  Handle := GetStdHandle(STD_INPUT_HANDLE);

  while TotalRead < ASize do begin
    if not ReadFile(Handle, ByteBuf[TotalRead], ASize - TotalRead, TmpRead, nil) then
      break;

    if TmpRead = 0 then
      break;

    Inc(TotalRead, TmpRead);
  end;
  {$else}
  while TotalRead < ASize do begin
    ReadNow := fpRead(StdInputHandle, @ByteBuf[TotalRead], ASize - TotalRead);

    if ReadNow <= 0 then
      break;

    Inc(TotalRead, ReadNow);
  end;
  {$endif}

  if TotalRead > 0 then
    Result := PAnsiChar(@ByteBuf[0]);
end;

function ConsoleReadBlock(const ASize: SizeInt): UnicodeString;
begin
  Result := TopazUTF8Decode(ConsoleReadBlockRaw(ASize));
end;

procedure ConsoleWrite(AText: UnicodeString; AStyle: UnicodeString);
{$ifdef Windows}
var
  str: WideString;
  Utf8: UTF8String;
  written: DWORD;
  OutputHandle: THandle;
  ConsoleMode: DWORD;
{$endif}
begin
  if Assigned(TopazConsoleWriteHandler) then begin
    TopazConsoleWriteHandler(ConsoleCheckStyles(AStyle) + AText +
      ConsoleResetStyles);
    exit;
  end;

  try
    {$if defined(Windows)}
    str := ConsoleCheckStyles(AStyle) + AText + ConsoleResetStyles;
    OutputHandle := GetStdHandle(STD_OUTPUT_HANDLE);
    if GetConsoleMode(OutputHandle, ConsoleMode) then
      WriteConsoleW(OutputHandle, PWideChar(str), Length(str), written{%H-}, nil)
    else begin
      Utf8 := UTF8Encode(str);
      if Length(Utf8) > 0 then
        WriteFile(OutputHandle, Utf8[1], Length(Utf8), written{%H-}, nil);
    end;
    {$else}
    Write(ConsoleCheckStyles(AStyle), AText, ConsoleResetStyles);
    {$endif}
  except
  end;
end;

procedure ConsoleWriteLine(AText: UnicodeString; AStyle: UnicodeString);
begin
  ConsoleWrite(AText + LineEnding, AStyle);
end;

function ConsoleWriteRaw(AText: AnsiString): SizeInt;
var
  Utf8: RawByteString;
{$ifdef Windows}
  Count: DWORD;
{$endif}
begin
  Result := 0;

  if AText = '' then
    exit;

  if Assigned(TopazConsoleWriteHandler) then begin
    TopazConsoleWriteHandler(TopazUTF8Decode(AText));
    exit(Length(AText));
  end;

  Utf8 := AText;

  {$ifdef Windows}
  WriteFile(GetStdHandle(STD_OUTPUT_HANDLE), PAnsiChar(Utf8)^, Length(Utf8), Count, nil);
  Result := Count;
  {$else}
  Result := fpWrite(StdOutputHandle, PAnsiChar(Utf8), Length(Utf8));
  {$endif}
end;

function ConsoleWriteRaw(AText: UnicodeString): SizeInt;
var
  Utf8: RawByteString;
{$ifdef Windows}
  Count: DWORD;
{$endif}
begin
  Result := 0;

  if AText = '' then
    exit;

  if Assigned(TopazConsoleWriteHandler) then begin
    TopazConsoleWriteHandler(AText);
    exit(Length(UTF8Encode(AText)));
  end;

  Utf8 := UTF8Encode(AText);

  {$ifdef Windows}
  WriteFile(GetStdHandle(STD_OUTPUT_HANDLE), PAnsiChar(Utf8)^, Length(Utf8), Count, nil);
  Result := Count;
  {$else}
  Result := fpWrite(StdOutputHandle, PAnsiChar(Utf8), Length(Utf8));
  {$endif}
end;

const
  FastMaxBuf = High(UInt16);

threadvar
  FastConsoleBuf: array[0..FastMaxBuf-1] of WideChar;
  FastBufIndex: Integer;

procedure ConsoleFlushFast;
var
  s: UnicodeString;
{$ifdef Windows}
  mwritten: DWORD;
  Utf8: UTF8String;
  OutputHandle: THandle;
  ConsoleMode: DWORD;
{$endif}
begin
  if FastBufIndex = 0 then
    exit;

  SetLength(s, FastBufIndex);
  Move(FastConsoleBuf[0], s[1], FastBufIndex * SizeOf(WideChar));
  if Assigned(TopazConsoleWriteHandler) then begin
    FastBufIndex := 0;
    TopazConsoleWriteHandler(s);
    exit;
  end;
  {$ifdef Windows}
  OutputHandle := GetStdHandle(STD_OUTPUT_HANDLE);
  if GetConsoleMode(OutputHandle, ConsoleMode) then
    WriteConsoleW(OutputHandle, @FastConsoleBuf[0], FastBufIndex, mwritten{%H-}, nil)
  else begin
    Utf8 := UTF8Encode(s);
    if Length(Utf8) > 0 then
      WriteFile(OutputHandle, Utf8[1], Length(Utf8), mwritten{%H-}, nil);
  end;
  {$else}
  SetLength(s, FastBufIndex);
  Move(FastConsoleBuf[0], s[1], FastBufIndex * SizeOf(WideChar));
  Write(s);
  Flush(Output);
  {$endif}

  FastBufIndex := 0;
end;

procedure ConsoleWriteFast(AText: UnicodeString);
var
  Len: SizeInt;
begin
  Len := Length(AText);
  if Len = 0 then Exit;

  if Assigned(TopazConsoleWriteHandler) then begin
    TopazConsoleWriteHandler(AText);
    exit;
  end;

  if Len > FastMaxBuf - FastBufIndex then
    ConsoleFlushFast;

  Move(Pointer(AText)^, FastConsoleBuf[FastBufIndex], Len * SizeOf(WideChar));
  Inc(FastBufIndex, Len);
end;

procedure ConsoleError(AText: UnicodeString; AStyle: UnicodeString);
{$ifdef Windows}
var
  str: WideString;
  Utf8: UTF8String;
  written: DWORD;
  ErrorHandle: THandle;
  ConsoleMode: DWORD;
{$endif}
begin
  if Assigned(TopazConsoleErrorHandler) then begin
    TopazConsoleErrorHandler(ConsoleCheckStyles(AStyle) + AText +
      ConsoleResetStyles);
    exit;
  end;

  if Assigned(TopazConsoleWriteHandler) then begin
    TopazConsoleWriteHandler(ConsoleCheckStyles(AStyle) + AText +
      ConsoleResetStyles);
    exit;
  end;

  try
    {$ifdef Windows}
    str := ConsoleCheckStyles(AStyle) + AText + ConsoleResetStyles;
    ErrorHandle := GetStdHandle(STD_ERROR_HANDLE);
    if GetConsoleMode(ErrorHandle, ConsoleMode) then
      WriteConsoleW(ErrorHandle, PWideChar(str), Length(str), written{%H-}, nil)
    else begin
      Utf8 := UTF8Encode(str);
      if Length(Utf8) > 0 then
        WriteFile(ErrorHandle, Utf8[1], Length(Utf8), written{%H-}, nil);
    end;
    {$else}
    Write(StdErr, ConsoleCheckStyles(AStyle), AText, ConsoleResetStyles);
    {$endif}
  except
  end;
end;

procedure ConsoleErrorLine(AText: UnicodeString; AStyle: UnicodeString);
begin
  ConsoleError(AText + LineEnding, AStyle);
end;

function ConsoleResetStyles: UnicodeString;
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

function ConsoleStripStyles(AText: UnicodeString): UnicodeString;
var
  i: SizeInt = 1;
begin
  Result := '';

  while i <= Length(AText) do begin
    if (AText[i] = ESC_CHAR) and (i+1 <= Length(AText)) and (AText[i+1] = '[') then begin
      Inc(i, 2);

      while i <= Length(AText) do begin
        Inc(i);

        if AText[i-1] = AEC_END then
          break;
      end;
    end else begin
      Result += AText[i];
      Inc(i);
    end;
  end;
end;

function ConsoleRGB(ARed, AGreen, ABlue: Byte; ABackground: Boolean
  ): UnicodeString;
begin
  if not TerminalVirtualProcessing or (SystemConsoleColorLevel < cclTrueColor) then
    exit('');

  Result := UnicodeFormat(AEC_START + '%d8;2;%d;%d;%dm', [IfThen(ABackground, 4, 3), ARed, AGreen, ABlue]);
end;

function ConsoleAEC(AAEC: UnicodeString): UnicodeString;
begin
  if not TerminalVirtualProcessing then
    exit('');

  Result := AAEC;
end;

function TopazHash(const AValue: Pointer; const ASize: SizeUInt): UInt64;
type
  TIntValue = packed record
    case Byte of
      0: (v64: UInt64);
      1: (v8: array[0..7] of Byte);
  end;

  function RotL64(v: UInt64; n: Byte): UInt64; inline;
  begin
    Result := (v shl n) or (v shr (64 - n));
  end;

  {$push}
  {$Q-} // SipHash rounds require modulo-2^64 arithmetic.
  procedure SipRound(var v0, v1, v2, v3: UInt64); inline;
  begin
    v0 += v1;
    v1 := RotL64(v1, 13) xor v0;
    v0 := RotL64(v0, 32);

    v2 += v3;
    v3 := RotL64(v3, 16) xor v2;

    v2 += v1;
    v1 := RotL64(v1, 17) xor v2;
    v2 := RotL64(v2, 32);

    v0 += v3;
    v3 := RotL64(v3, 21) xor v0;
  end;
  {$pop}

  procedure SipCompress2(var v0, v1, v2, v3: UInt64; m: UInt64); inline;
  begin
    v3 := v3 xor m;
    SipRound(v0, v1, v2, v3);
    SipRound(v0, v1, v2, v3);
    v0 := v0 xor m;
  end;

  function Get64LE(d: Pointer; x: SizeUInt): UInt64; inline;
  var
    i: Byte;
    p: PByte;
  begin
    p := PByte(d) + x * 8;
    Result := 0;

    for i := 0 to 7 do
      Result := Result or (UInt64(p[i]) shl (i * 8));
  end;

  procedure Put64LE(v: UInt64; out r: UInt64); inline;
  var
    i: Byte;
  begin
    for i := 0 to 7 do
      TIntValue(r).v8[i] := Byte(v shr (i * 8));
  end;

  function GetOct(AOffset: SizeInt): UInt8; inline;
  begin
    Result := PByte(AValue)[AOffset];
  end;

  function SipLast: UInt64; inline;
  var
    i, Rem: SizeUInt;
  begin
    Result := 0;
    Rem := ASize mod 8;

    if Rem > 0 then
      for i := 0 to Rem - 1 do
        Result := Result or (UInt64(GetOct((ASize div 8) * 8 + i)) shl (i * 8));

    Result := Result or (UInt64(ASize and $FF) shl 56);
  end;

  procedure SipHash2_4(const key: array of UInt64; out res: UInt64);
  var
    key0, key1, v0, v1, v2, v3: UInt64;
    i, fblocks: SizeUInt;
  begin
    key0 := Get64LE(@key[0], 0);
    key1 := Get64LE(@key[0], 1);

    v0 := key0 xor $736F6D6570736575;
    v1 := key1 xor $646F72616E646F6D;
    v2 := key0 xor $6C7967656E657261;
    v3 := key1 xor $7465646279746573;

    fblocks := ASize div 8;
    if fblocks > 0 then
      for i := 0 to fblocks - 1 do
        SipCompress2(v0, v1, v2, v3, Get64LE(AValue, i));

    SipCompress2(v0, v1, v2, v3, SipLast);
    v2 := v2 xor $FF;

    SipRound(v0, v1, v2, v3);
    SipRound(v0, v1, v2, v3);
    SipRound(v0, v1, v2, v3);
    SipRound(v0, v1, v2, v3);

    Put64LE(v0 xor v1 xor v2 xor v3, res);
  end;

begin
  Result := 0;
  SipHash2_4(TopazHashSeed, Result);
end;

function HasEnvVar(AName: UnicodeString): Boolean;
begin
  Result := GetEnvironmentVariable(AName) <> '';
end;

function EnvVar(AName: UnicodeString): UnicodeString;
begin
  Result := GetEnvironmentVariable(AName);
end;

function ShortcutAsText(const AShortCut: TShortCut): UnicodeString;

  function InsertAdd: UnicodeString;
  begin
    {$ifndef Darwin}
    if ShortcutAsText <> '' then
      Result := '+'
    else
    {$endif}
      Result := '';
  end;

var
  Key: Byte;
begin
  Result := '';

  if AShortCut = 0 then
    exit;

  if (AShortCut and scShift) <> 0 then
    Result += {$ifdef Darwin}#$21E7{$else}'Shift'{$endif};
  if (AShortCut and scCtrl) <> 0 then
    Result += {$ifdef Darwin}#$2303{$else}InsertAdd + 'Ctrl'{$endif};
  if (AShortCut and scAlt) <> 0 then
    Result += {$ifdef Darwin}#$2325{$else}InsertAdd + 'Alt'{$endif};
  if (AShortCut and scMeta) <> 0 then
    Result += {$ifdef Darwin}#$2318{$else}InsertAdd + #$229E{$endif};

  Key := AShortCut and $FF;
  Result += InsertAdd;

  case Key of
    Ord('A')..Ord('Z'):
      Result += WideChar(Key);
    Ord('0')..Ord('9'):
      Result += WideChar(Key);
    $70..$87:
      Result += 'F' {%H-}+ IntToStr(Key - $70 + 1);
    $0D:
      Result += #$21B5;
    $20:
      Result += #$2423;
    $09:
      Result += #$21B9;
    $1B:
      Result += #$238B;
    $08:
      Result += #$232B;
    $2E:
      Result += #$2421;
    $26:
      Result += #$2191;
    $28:
      Result += #$2193;
    $25:
      Result += #$2190;
    $27:
      Result += #$2192;
    $2D:
      Result += 'Ins';
    $24:
      Result += #$212F;
    $23:
      Result += #$21F2;
    $21:
      Result += 'PgUp';
    $22:
      Result += 'PgDn';
    else
      Result += WideChar(Key);
  end;
end;

function KeyToShortcut(const AKey: Word; const AShift: TShiftState): TShortCut;
begin
  if (AKey and $FF00) <> 0 then
    exit(0);

  Result := AKey;

  if ssShift in AShift then
    Inc(Result, scShift);
  if ssCtrl in AShift then
    Inc(Result, scCtrl);
  if ssAlt in AShift then
    Inc(Result, scAlt);
  if ssMeta in AShift then
    Inc(Result, scMeta);
end;

var
  SysConsoleColLvl: TTopazConsoleColorLevel = cclNone;

function SystemConsoleColorLevel: TTopazConsoleColorLevel;
begin
  Result := SysConsoleColLvl;
end;

function DetermineSystemColorLevel: TTopazConsoleColorLevel;
var
  TermVersion: LongInt;
begin
  Result := cclNone;

  if (EnvVar('TERM') = 'dumb') then
    exit;

  if (HasEnvVar('TF_BUILD') and HasEnvVar('AGENT_NAME')) then
    exit(ccl16);

  {$ifdef Windows}
  if (Win32MajorVersion >= 10) and (Win32BuildNumber >= 10586) then begin
    if Win32BuildNumber >= 14931 then
      exit(cclTrueColor)
    else
      exit(ccl256);
  end else exit(ccl16);
  {$endif}

  if HasEnvVar('CI') then
    case EnvVar('CI') of
      'TRAVIS', 'APPVEYOR', 'GITLAB_CI', 'BUILDKITE', 'DRONE':
        exit(ccl16);
      'GITHUB_ACTIONS', 'GITEA_ACTIONS', 'CIRCLECI':
        exit(cclTrueColor);
      else exit;
    end;

  if (EnvVar('COLORTERM') = 'truecolor') or (EnvVar('TERM') = 'xterm-kitty') then
    exit(cclTrueColor);

  if HasEnvVar('TERM_PROGRAM') then
    case EnvVar('TERM_PROGRAM') of
      'Apple_Terminal':
        exit(ccl256);
      'iTerm.app': begin
        if TryStrToInt(String(EnvVar('TERM_PROGRAM_VERSION')).Split('.')[0], TermVersion) then
          if TermVersion >= 3 then
            exit(cclTrueColor)
          else
            exit(ccl256);
      end;
    end;

  if Pos('-256', EnvVar('TERM')) > 0 then
    exit(ccl256);

  if HasEnvVar('COLORTERM') or TextHas(EnvVar('TERM'), ['screen', 'xterm', 'vt100', 'vt220', 'rxvt', 'color', 'ansi', 'cygwin', 'linux']) then
    exit(ccl16);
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

function TopazProgramFile(const APath: UnicodeString): UnicodeString;
var
  Root, Candidate: UnicodeString;

  function Exists(const AName: UnicodeString): Boolean;
  begin
    Result := FileExists(UTF8Encode(AName)) or DirectoryExists(UTF8Encode(AName));
  end;

begin
  Result := APath;
  if APath = '' then
    exit;

  if not Exists(Result) and (ExtractFileDrive(UTF8Encode(APath)) = '') and
    (APath[1] <> '/') and (APath[1] <> '\') then begin
    Root := ProgramDirectory + '..' + DirectorySeparator;
    Candidate := Root + APath;
    if not Exists(Candidate) then
      Candidate := Root + 'tools' + DirectorySeparator + APath;
    if Exists(Candidate) then
      Result := UnicodeString(ExpandFileName(UTF8Encode(Candidate)));
  end;

  if DirectoryExists(UTF8Encode(Result)) then
    Result := UnicodeString(IncludeTrailingPathDelimiter(AnsiString(UTF8Encode(Result)))) + 'main.tpz';
end;

procedure SetupArguments;
var
  i, j: SizeInt;
  p, OptionName, Module: AnsiString;
begin
  Module := '';
  SetLength(TopazArguments, 1);
  TopazArguments[0] := '';

  i := 1;
  while i < ParamCount do begin
    p := ParamStr(i);

    if p[1] <> '-' then
      break;

    if Length(p) > 1 then
      if p[2] = '-' then begin
        OptionName := LowerCase(Copy(p, 3, MaxInt));
        if Pos('=', OptionName) > 0 then
          Delete(OptionName, Pos('=', OptionName), MaxInt);
        if OptionName = 'module' then begin
          if Pos('=', p) > 0 then Module := Copy(p, Pos('=', p) + 1, MaxInt)
          else Module := {%H-}ParamStr(i + 1);
        end;
        if (Pos('=', p) = 0) and
          ((OptionName = 'verbosity') or (OptionName = 'packages') or
           (OptionName = 'package-set') or
           (OptionName = 'language') or (OptionName = 'code') or
           (OptionName = 'disassemble') or (OptionName = 'module') or
           (OptionName = 'optimization-level')) then
          Inc(i);
      end else if (LowerCase(p[2]) in ['v', 'p', 'l', 'c', 'd', 'm']) or
        ((Length(p) = 2) and (LowerCase(p[2]) = 'o')) then begin
        if LowerCase(p[2]) = 'm' then Module := {%H-}ParamStr(i + 1);
        Inc(i);
      end;

    Inc(i);
  end;

  if (i = ParamCount) and (LowerCase(Copy(ParamStr(i), 1, 9)) = '--module=') then begin
    Module := Copy(ParamStr(i), 10, MaxInt);
    Inc(i);
  end;

  if i <= ParamCount then begin
    SetLength(TopazArguments, ParamCount - i + 1);
    for j := i to ParamCount do
      TopazArguments[j - i] := {%H-}ParamStr(j);
  end;

  if Module <> '' then begin
    if (Length(TopazArguments) = 1) and (TopazArguments[0] = '') then
      TopazArguments[0] := {%H-}Module
    else
      Insert(UnicodeString(Module), TopazArguments, 0);
  end;

  TopazArguments[0] := TopazProgramFile(TopazArguments[0]);
end;

{$ifndef Unix}

{$ifdef Windows}
function CancelSynchronousIo(hThread: THandle): BOOL; stdcall; external kernel32;
{$endif}

function TopazBreakHandler(ACtrlBreak: Boolean): Boolean;
begin
  if KeyboardInterrupt then
    exit(false);

  KeyboardInterrupt := True;
  Result := True;

  {$ifdef Windows}
  CancelSynchronousIo(GetCurrentThread);
  {$endif}
end;
{$else}
procedure TopazBreakHandler(signum: Integer); cdecl;
begin
  KeyboardInterrupt := True;
end;
{$endif}

function TopazUTF8Decode(const AText: RawByteString): UnicodeString;
var
  I, Start: SizeInt;
  Found: Boolean;
begin
  Result := '';
  Found := False;
  Start := 1;
  I := 1;
  while I <= Length(AText) - 2 do begin
    if (Ord(AText[I]) = $EF) and (Ord(AText[I + 1]) = $BF) and (Ord(AText[I + 2]) in [$BE, $BF]) then begin
      Result := Result + System.UTF8Decode(Copy(AText, Start, I - Start)) +
        UnicodeChar($FF40 + Ord(AText[I + 2]));
      Found := True;
      Inc(I, 3);
      Start := I;
    end else
      Inc(I);
  end;
  if Found then
    Result := Result + System.UTF8Decode(Copy(AText, Start, Length(AText)))
  else
    Result := System.UTF8Decode(AText);
end;

function ReadUnicodeEscape(const AText: String; AIndex: SizeInt; out AValue: Cardinal): Boolean;
var
  I: SizeInt;
  Digit: Cardinal;
begin
  Result := False;
  AValue := 0;
  if (AIndex + 5 > Length(AText)) or (AText[AIndex] <> '\') or (AText[AIndex + 1] <> 'u') then
    exit;
  for I := AIndex + 2 to AIndex + 5 do begin
    case AText[I] of
      '0'..'9': Digit := Ord(AText[I]) - Ord('0');
      'a'..'f': Digit := Ord(AText[I]) - Ord('a') + 10;
      'A'..'F': Digit := Ord(AText[I]) - Ord('A') + 10;
    else
      exit;
    end;
    AValue := AValue * 16 + Digit;
  end;
  Result := True;
end;

function DecodeUnicodeEscapes(const AText: String): String;
var
  I, O: SizeInt;
  Value, LowValue: Cardinal;

  procedure Put(AByte: Cardinal); inline;
  begin
    Inc(O);
    Result[O] := AnsiChar(AByte);
  end;

begin
  SetLength(Result, Length(AText));
  I := 1;
  O := 0;
  while I <= Length(AText) do begin
    if (AText[I] <> '\') or (I = Length(AText)) then begin
      Put(Ord(AText[I]));
      Inc(I);
      continue;
    end;

    if (not ReadUnicodeEscape(AText, I, Value)) or (Value < $80) then begin
      Put(Ord(AText[I]));
      Put(Ord(AText[I + 1]));
      Inc(I, 2);
      continue;
    end;

    Inc(I, 6);
    if (Value >= $DC00) and (Value <= $DFFF) then
      raise EJSON.Create('Unpaired low surrogate in JSON string.');
    if (Value >= $D800) and (Value <= $DBFF) then begin
      if (not ReadUnicodeEscape(AText, I, LowValue)) or (LowValue < $DC00) or (LowValue > $DFFF) then
        raise EJSON.Create('Unpaired high surrogate in JSON string.');
      Value := $10000 + ((Value - $D800) shl 10) + (LowValue - $DC00);
      Inc(I, 6);
    end;

    if Value < $800 then
      Put($C0 or (Value shr 6))
    else begin
      if Value < $10000 then
        Put($E0 or (Value shr 12))
      else begin
        Put($F0 or (Value shr 18));
        Put($80 or ((Value shr 12) and $3F));
      end;
      Put($80 or ((Value shr 6) and $3F));
    end;
    Put($80 or (Value and $3F));
  end;
  SetLength(Result, O);
  SetCodePage(RawByteString(Result), StringCodePage(AText), False);
end;

function TopazGetJSON(const AText: String): TJSONData;
begin
  if Pos('\u', AText) = 0 then
    Result := GetJSON(AText)
  else
    Result := GetJSON(DecodeUnicodeEscapes(AText));
end;

initialization
  {$ifdef Windows}
  SysSetCtrlBreakHandler(@TopazBreakHandler);
  {$else}
  setlocale(LC_ALL, PChar(''));
  SetMultiByteConversionCodePage(CP_UTF8);
  SetMultiByteRTLFileSystemCodePage(CP_UTF8);
  SetTextCodePage(Output, CP_UTF8);
  SetTextCodePage(ErrOutput, CP_UTF8);
  SetTextCodePage(StdOut, CP_UTF8);
  SetTextCodePage(StdErr, CP_UTF8);
  FpSignal(SIGINT, @TopazBreakHandler);
  {$endif}

  TOPAZ_DEFAULT_PACKAGES_PATH := {%H-}ProgramDirectory + TOPAZ_DEFAULT_PACKAGES_PATH;
  TOPAZ_EXECUTABLE_PATH := ParamStr(0);
  if ExtractFilePath(TOPAZ_EXECUTABLE_PATH) <> '' then
    TOPAZ_EXECUTABLE_PATH := ExpandFileName(TOPAZ_EXECUTABLE_PATH);

  SetupVirtualTerminalMode;
  SetupArguments;

  AddExitProc(@ConsoleFlushFast);

  Randomize;
  TopazHashSeed[0] := Random(High(Int64));
  TopazHashSeed[1] := Random(High(Int64));

  SysConsoleColLvl := DetermineSystemColorLevel;
  TerminalVirtualProcessing := SysConsoleColLvl > ccl16;

finalization
  TopazArguments := nil;
end.
