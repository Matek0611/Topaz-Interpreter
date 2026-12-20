{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

const
  SysTerminalBase = 1000000;

type
  TSysTerminal = record
    Used: Boolean;
    Master: LongInt;
    Pid: LongInt;
    Running: Boolean;
    ExitStatus: LongInt;
    Pending: RawByteString;
    {$ifdef Windows}
    Console: Pointer;
    Process: THandle;
    Input: THandle;
    Output: THandle;
    {$endif}
  end;

var
  SysTerminals: array of TSysTerminal = nil;

{$ifdef Unix}
const
  {$ifdef Darwin}
  SysTiocSetWinSize = $80087467;
  SysTiocSetControlling = $20007461;
  SysOpenNoControl = $20000;
  {$else}
  SysTiocSetWinSize = $5414;
  SysTiocSetControlling = $540E;
  SysOpenNoControl = $100;
  {$endif}

type
  TSysWinSize = record
    Rows, Cols, Width, Height: Word;
  end;

function sys_posix_openpt(flags: cint): cint; cdecl; external 'c' name 'posix_openpt';
function sys_grantpt(fd: cint): cint; cdecl; external 'c' name 'grantpt';
function sys_unlockpt(fd: cint): cint; cdecl; external 'c' name 'unlockpt';
function sys_ptsname(fd: cint): PAnsiChar; cdecl; external 'c' name 'ptsname';

function SysSetWindowSize(AFd: LongInt; ACols, ARows: Int64): Boolean;
var
  Size: TSysWinSize;
begin
  if ACols < 1 then
    ACols := 80;
  if ARows < 1 then
    ARows := 24;
  Size.Rows := ARows;
  Size.Cols := ACols;
  Size.Width := 0;
  Size.Height := 0;
  Result := FpIOCtl(AFd, SysTiocSetWinSize, @Size) = 0;
end;

function SysTerminalEnvironment: TStringArray;
var
  I, Count: Integer;
  Item, Name: String;
begin
  Result := nil;
  Count := 0;
  SetLength(Result, GetEnvironmentVariableCount + 3);
  for I := 1 to GetEnvironmentVariableCount do begin
    Item := GetEnvironmentString(I);
    Name := Copy(Item, 1, Pos('=', Item) - 1);
    if (Name = '') or (Name = 'TERM') or (Name = 'COLORTERM') or (Name = 'COLUMNS') or (Name = 'LINES') then
      continue;
    Result[Count] := Item;
    Inc(Count);
  end;
  Result[Count] := 'TERM=xterm-256color';
  Inc(Count);
  Result[Count] := 'COLORTERM=truecolor';
  Inc(Count);
  if (SysUtils.GetEnvironmentVariable('LANG') = '') and (SysUtils.GetEnvironmentVariable('LC_ALL') = '') then begin
    Result[Count] := 'LANG=en_US.UTF-8';
    Inc(Count);
  end;
  SetLength(Result, Count);
end;

function SysTerminalSpawn(const AExe: String; const AArgs: TStringArray; const ACwd: String;
  ACols, ARows: Int64; out AMaster, APid: LongInt): Boolean;
var
  Args, Env: TStringArray;
  ArgPointers, EnvPointers: array of PAnsiChar;
  SlaveName: String;
  Name: PAnsiChar;
  I, Slave, Pid: LongInt;
  Ready: TFilDes;
  Signal: Byte;
begin
  Result := False;
  AMaster := -1;
  APid := -1;
  if not FileExists(AExe) then begin
    SysFail('Executable not found: ' + AExe);
    exit;
  end;
  AMaster := sys_posix_openpt(O_RDWR or SysOpenNoControl);
  if AMaster < 0 then begin
    SysFail('Cannot open a pseudo-terminal.');
    exit;
  end;
  Name := nil;
  if (sys_grantpt(AMaster) = 0) and (sys_unlockpt(AMaster) = 0) then
    Name := sys_ptsname(AMaster);
  if Name = nil then begin
    FpClose(AMaster);
    AMaster := -1;
    SysFail('Cannot set up a pseudo-terminal.');
    exit;
  end;
  SlaveName := StrPas(Name);

  SetLength(Args, Length(AArgs) + 1);
  Args[0] := AExe;
  for I := 0 to High(AArgs) do
    Args[I + 1] := AArgs[I];
  SetLength(ArgPointers, Length(Args) + 1);
  for I := 0 to High(Args) do
    ArgPointers[I] := PAnsiChar(Args[I]);
  ArgPointers[Length(Args)] := nil;
  Env := SysTerminalEnvironment;
  SetLength(EnvPointers, Length(Env) + 1);
  for I := 0 to High(Env) do
    EnvPointers[I] := PAnsiChar(Env[I]);
  EnvPointers[Length(Env)] := nil;

  // The child closes this pipe once it holds the terminal; until then macOS refuses to resize it.
  if FpPipe(Ready) <> 0 then begin
    FpClose(AMaster);
    AMaster := -1;
    SysFail('Cannot set up a pseudo-terminal.');
    exit;
  end;

  Pid := FpFork;
  if Pid = 0 then begin
    FpSetSid;
    Slave := FpOpen(PAnsiChar(SlaveName), O_RDWR);
    if Slave < 0 then
      FpExit(127);
    FpIOCtl(Slave, SysTiocSetControlling, nil);
    SysSetWindowSize(Slave, ACols, ARows);
    FpDup2(Slave, 0);
    FpDup2(Slave, 1);
    FpDup2(Slave, 2);
    for I := 3 to 1023 do
      FpClose(I);
    if ACwd <> '' then
      FpChdir(PAnsiChar(ACwd));
    FpExecve(PAnsiChar(Args[0]), @ArgPointers[0], @EnvPointers[0]);
    FpExit(127);
  end;

  FpClose(Ready[1]);
  if Pid > 0 then
    while (FpRead(Ready[0], Signal, 1) < 0) and (FpGetErrNo = ESysEINTR) do;
  FpClose(Ready[0]);

  if Pid < 0 then begin
    FpClose(AMaster);
    AMaster := -1;
    SysFail('Cannot start the process.');
    exit;
  end;
  APid := Pid;
  FpFcntl(AMaster, F_SETFL, FpFcntl(AMaster, F_GETFL) or O_NONBLOCK);
  FpFcntl(AMaster, F_SETFD, 1);
  Result := True;
end;
{$endif}

{$ifdef Windows}
const
  SysExtendedStartupInfo = $00080000;
  SysUnicodeEnvironment = $00000400;
  SysPseudoConsoleAttribute = $00020016;
  SysStdSlots: array[0..2] of DWORD = (STD_INPUT_HANDLE, STD_OUTPUT_HANDLE, STD_ERROR_HANDLE);

type
  TSysCreatePseudoConsole = function(ASize: DWORD; AInput, AOutput: THandle; AFlags: DWORD;
    out AConsole: Pointer): HRESULT; stdcall;
  TSysResizePseudoConsole = function(AConsole: Pointer; ASize: DWORD): HRESULT; stdcall;
  TSysClosePseudoConsole = procedure(AConsole: Pointer); stdcall;

  TSysStartupInfoEx = record
    Info: TStartupInfoW;
    Attributes: Pointer;
  end;

function SysInitAttributeList(AList: Pointer; ACount, AFlags: DWORD; var ASize: PtrUInt): LongBool; stdcall;
  external 'kernel32.dll' name 'InitializeProcThreadAttributeList';
function SysUpdateAttribute(AList: Pointer; AFlags: DWORD; AAttribute: PtrUInt; AValue: Pointer;
  ASize: PtrUInt; APrevious, AReturned: Pointer): LongBool; stdcall;
  external 'kernel32.dll' name 'UpdateProcThreadAttribute';
procedure SysDeleteAttributeList(AList: Pointer); stdcall;
  external 'kernel32.dll' name 'DeleteProcThreadAttributeList';
function SysCreateProcessW(AApplication, ACommandLine: PWideChar; AProcessAttributes, AThreadAttributes: Pointer;
  AInherit: LongBool; AFlags: DWORD; AEnvironment: Pointer; ADirectory: PWideChar;
  AStartupInfo, AProcessInformation: Pointer): LongBool; stdcall; external 'kernel32.dll' name 'CreateProcessW';

var
  SysCreateConsole: TSysCreatePseudoConsole = nil;
  SysResizeConsole: TSysResizePseudoConsole = nil;
  SysCloseConsole: TSysClosePseudoConsole = nil;

function SysConsoleAvailable: Boolean;
var
  Kernel: HMODULE;
begin
  if not Assigned(SysCreateConsole) then begin
    Kernel := GetModuleHandle('kernel32.dll');
    Pointer(SysCreateConsole) := GetProcAddress(Kernel, 'CreatePseudoConsole');
    Pointer(SysResizeConsole) := GetProcAddress(Kernel, 'ResizePseudoConsole');
    Pointer(SysCloseConsole) := GetProcAddress(Kernel, 'ClosePseudoConsole');
  end;
  Result := Assigned(SysCreateConsole) and Assigned(SysResizeConsole) and Assigned(SysCloseConsole);
end;

function SysConsoleSize(ACols, ARows: Int64): DWORD;
begin
  if (ACols < 1) or (ACols > 1000) then
    ACols := 80;
  if (ARows < 1) or (ARows > 1000) then
    ARows := 24;
  Result := DWORD(ACols) or (DWORD(ARows) shl 16);
end;

function SysQuoteArgument(const AText: UnicodeString): UnicodeString;
var
  I, Slashes, J: SizeInt;
begin
  if (AText <> '') and (Pos(' ', AText) = 0) and (Pos(#9, AText) = 0) and (Pos('"', AText) = 0) then
    exit(AText);
  Result := '"';
  Slashes := 0;
  for I := 1 to Length(AText) do begin
    if AText[I] = '\' then begin
      Inc(Slashes);
      continue;
    end;
    if AText[I] = '"' then
      Slashes := Slashes * 2 + 1;
    for J := 1 to Slashes do
      Result := Result + '\';
    Slashes := 0;
    Result := Result + AText[I];
  end;
  for J := 1 to Slashes * 2 do
    Result := Result + '\';
  Result := Result + '"';
end;

function SysConsoleSpawn(const AExe: String; const AArgs: TStringArray; const ACwd: String;
  ACols, ARows: Int64; var ATerminal: TSysTerminal): Boolean;
var
  InputRead, InputWrite, OutputRead, OutputWrite: THandle;
  Startup: TSysStartupInfoEx;
  Info: TProcessInformation;
  CommandLine, Folder: UnicodeString;
  FolderPointer: PWideChar;
  Size: PtrUInt;
  Console: Pointer;
  I: SizeInt;
  Started: Boolean;
  Saved: array[0..2] of THandle;
  Slot: Integer;
begin
  Result := False;
  InputRead := 0;
  InputWrite := 0;
  OutputRead := 0;
  OutputWrite := 0;
  Console := nil;
  if not CreatePipe(InputRead, InputWrite, nil, 0) then
    exit;
  if not CreatePipe(OutputRead, OutputWrite, nil, 0) then begin
    CloseHandle(InputRead);
    CloseHandle(InputWrite);
    exit;
  end;
  Started := False;
  if SysCreateConsole(SysConsoleSize(ACols, ARows), InputRead, OutputWrite, 0, Console) = 0 then begin
    FillChar(Startup, SizeOf(Startup), 0);
    Startup.Info.cb := SizeOf(Startup);
    Size := 0;
    SysInitAttributeList(nil, 1, 0, Size);
    GetMem(Startup.Attributes, Size);
    if SysInitAttributeList(Startup.Attributes, 1, 0, Size) then begin
      if SysUpdateAttribute(Startup.Attributes, 0, SysPseudoConsoleAttribute, Console, SizeOf(Pointer), nil, nil) then begin
        CommandLine := SysQuoteArgument(UTF8Decode(AExe));
        for I := 0 to High(AArgs) do
          CommandLine := CommandLine + ' ' + SysQuoteArgument(UTF8Decode(AArgs[I]));
        UniqueString(CommandLine);
        Folder := UTF8Decode(ACwd);
        FolderPointer := nil;
        if Folder <> '' then
          FolderPointer := PWideChar(Folder);
        FillChar(Info, SizeOf(Info), 0);
        for Slot := 0 to 2 do begin
          Saved[Slot] := GetStdHandle(SysStdSlots[Slot]);
          SetStdHandle(SysStdSlots[Slot], 0);
        end;
        try
          Started := SysCreateProcessW(nil, PWideChar(CommandLine), nil, nil, False,
            SysExtendedStartupInfo or SysUnicodeEnvironment, nil, FolderPointer, @Startup, @Info);
        finally
          for Slot := 0 to 2 do
            SetStdHandle(SysStdSlots[Slot], Saved[Slot]);
        end;
      end;
      SysDeleteAttributeList(Startup.Attributes);
    end;
    FreeMem(Startup.Attributes);
  end;
  CloseHandle(InputRead);
  CloseHandle(OutputWrite);
  if not Started then begin
    CloseHandle(InputWrite);
    CloseHandle(OutputRead);
    if Assigned(Console) then
      SysCloseConsole(Console);
    SysFail('Cannot start the process in a pseudo-console.');
    exit;
  end;
  CloseHandle(Info.hThread);
  ATerminal.Console := Console;
  ATerminal.Process := Info.hProcess;
  ATerminal.Input := InputWrite;
  ATerminal.Output := OutputRead;
  Result := True;
end;
{$endif}

procedure SysTerminalPoll(AIndex: SizeInt);
{$ifdef Unix}
var
  Status: cint;
begin
  if not SysTerminals[AIndex].Running then
    exit;
  Status := 0;
  if FpWaitPid(SysTerminals[AIndex].Pid, @Status, WNOHANG) <> SysTerminals[AIndex].Pid then
    exit;
  SysTerminals[AIndex].Running := False;
  if wifexited(Status) then
    SysTerminals[AIndex].ExitStatus := wexitStatus(Status)
  else
    SysTerminals[AIndex].ExitStatus := 128 + wtermsig(Status);
end;
{$else}
var
  Code: DWORD;
begin
  if not SysTerminals[AIndex].Running then
    exit;
  if WaitForSingleObject(SysTerminals[AIndex].Process, 0) <> WAIT_OBJECT_0 then
    exit;
  SysTerminals[AIndex].Running := False;
  Code := 0;
  if GetExitCodeProcess(SysTerminals[AIndex].Process, Code) then
    SysTerminals[AIndex].ExitStatus := LongInt(Code);
end;
{$endif}

function SysTerminalIndex(AArguments: TTopazXObjectArray): SizeInt;
var
  Handle: Int64;
begin
  Handle := SysIntArg(AArguments, 0) - SysTerminalBase;
  if (Handle >= 0) and (Handle <= High(SysTerminals)) and SysTerminals[Handle].Used then
    Result := Handle
  else
    Result := -1;
end;

function SysTerminalRead(AIndex: SizeInt): UnicodeString;
var
  Buffer: array[0..8191] of Byte;
  Chunk, Data: RawByteString;
  Total, Cut, I, Need: SizeInt;
{$ifdef Unix}
  Count: LongInt;
{$else}
  Count, Available: DWORD;
{$endif}
begin
  Data := SysTerminals[AIndex].Pending;
  Total := 0;
  while Total < 65536 do begin
    {$ifdef Unix}
    Count := FpRead(SysTerminals[AIndex].Master, Buffer, SizeOf(Buffer));
    if Count <= 0 then
      break;
    {$else}
    Available := 0;
    if not PeekNamedPipe(SysTerminals[AIndex].Output, nil, 0, nil, @Available, nil) or (Available = 0) then
      break;
    if Available > SizeOf(Buffer) then
      Available := SizeOf(Buffer);
    Count := 0;
    if not ReadFile(SysTerminals[AIndex].Output, Buffer, Available, Count, nil) or (Count = 0) then
      break;
    {$endif}
    SetString(Chunk, PAnsiChar(@Buffer[0]), Count);
    Data := Data + Chunk;
    Inc(Total, Count);
  end;
  Cut := Length(Data);
  I := Cut;
  while (I > 0) and (Cut - I < 3) and (Ord(Data[I]) and $C0 = $80) do
    Dec(I);
  if (I > 0) and (Ord(Data[I]) >= $C0) then begin
    if Ord(Data[I]) >= $F0 then
      Need := 4
    else if Ord(Data[I]) >= $E0 then
      Need := 3
    else
      Need := 2;
    if Cut - I + 1 < Need then
      Cut := I - 1;
  end;
  SysTerminals[AIndex].Pending := Copy(Data, Cut + 1, Length(Data) - Cut);
  SetLength(Data, Cut);
  Result := TopazUTF8Decode(Data);
end;

function SysTerminalWrite(AIndex: SizeInt; const AData: RawByteString): Boolean;
{$ifdef Unix}
var
  Done, Count, Tries: LongInt;
begin
  SysTerminalPoll(AIndex);
  if not SysTerminals[AIndex].Running then
    exit(False);
  Done := 0;
  Tries := 0;
  while (Done < Length(AData)) and (Tries < 200) do begin
    Count := FpWrite(SysTerminals[AIndex].Master, AData[Done + 1], Length(AData) - Done);
    if Count > 0 then
      Inc(Done, Count)
    else begin
      Inc(Tries);
      Sleep(1);
    end;
  end;
  Result := Done = Length(AData);
end;
{$else}
var
  Count: DWORD;
begin
  SysTerminalPoll(AIndex);
  if not SysTerminals[AIndex].Running then
    exit(False);
  if AData = '' then
    exit(True);
  Count := 0;
  Result := WriteFile(SysTerminals[AIndex].Input, AData[1], Length(AData), Count, nil) and (Count = DWORD(Length(AData)));
end;
{$endif}

procedure SysTerminalStop(AIndex: SizeInt);
begin
  {$ifdef Unix}
  SysTerminalPoll(AIndex);
  if SysTerminals[AIndex].Running then begin
    FpKill(-SysTerminals[AIndex].Pid, SIGKILL);
    FpKill(SysTerminals[AIndex].Pid, SIGKILL);
  end;
  {$else}
  SysTerminalPoll(AIndex);
  if SysTerminals[AIndex].Running then
    TerminateProcess(SysTerminals[AIndex].Process, 1);
  {$endif}
end;

procedure SysTerminalFree(AIndex: SizeInt);
{$ifdef Unix}
var
  Status: cint;
{$endif}
begin
  {$ifdef Unix}
  SysTerminalStop(AIndex);
  if SysTerminals[AIndex].Running then begin
    Status := 0;
    FpWaitPid(SysTerminals[AIndex].Pid, @Status, 0);
  end;
  FpClose(SysTerminals[AIndex].Master);
  {$else}
  SysTerminalStop(AIndex);
  CloseHandle(SysTerminals[AIndex].Input);
  CloseHandle(SysTerminals[AIndex].Output);
  SysCloseConsole(SysTerminals[AIndex].Console);
  CloseHandle(SysTerminals[AIndex].Process);
  {$endif}
  SysTerminals[AIndex].Used := False;
  SysTerminals[AIndex].Running := False;
  SysTerminals[AIndex].Pending := '';
end;

function SysTerminalSlot: SizeInt;
var
  I: SizeInt;
begin
  for I := 0 to High(SysTerminals) do
    if not SysTerminals[I].Used then
      exit(I);
  Result := Length(SysTerminals);
  SetLength(SysTerminals, Result + 1);
end;

function OSStartTerminal(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Terminal: TSysTerminal;
  Slot: SizeInt;
begin
  Result := True;
  Terminal := Default(TSysTerminal);
  {$ifdef Unix}
  if not SysTerminalSpawn(SysPath(AArguments, 0), SysStrings(AArguments[1]), SysPath(AArguments, 2),
    SysIntArg(AArguments, 3), SysIntArg(AArguments, 4), Terminal.Master, Terminal.Pid) then begin
    AResult := SysInt(AVM, -1);
    exit;
  end;
  {$else}
  if not SysConsoleAvailable then begin
    Result := OSStart(AVM, AArguments, AResult);
    exit;
  end;
  if not SysConsoleSpawn(SysPath(AArguments, 0), SysStrings(AArguments[1]), SysPath(AArguments, 2),
    SysIntArg(AArguments, 3), SysIntArg(AArguments, 4), Terminal) then begin
    AResult := SysInt(AVM, -1);
    exit;
  end;
  {$endif}
  Terminal.Used := True;
  Terminal.Running := True;
  Terminal.ExitStatus := -1;
  Slot := SysTerminalSlot;
  SysTerminals[Slot] := Terminal;
  AResult := SysInt(AVM, SysTerminalBase + Slot);
end;

function OSResizeTerminal(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Index: SizeInt;
  Done: Boolean;
begin
  Result := True;
  Done := False;
  Index := SysTerminalIndex(AArguments);
  {$ifdef Unix}
  if Index >= 0 then
    Done := SysSetWindowSize(SysTerminals[Index].Master, SysIntArg(AArguments, 1), SysIntArg(AArguments, 2));
  {$else}
  if Index >= 0 then
    Done := SysResizeConsole(SysTerminals[Index].Console,
      SysConsoleSize(SysIntArg(AArguments, 1), SysIntArg(AArguments, 2))) = 0;
  {$endif}
  AResult := SysBool(AVM, Done);
end;

function OSHasTerminal(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysBool(AVM, {$ifdef Unix}True{$else}SysConsoleAvailable{$endif});
end;
