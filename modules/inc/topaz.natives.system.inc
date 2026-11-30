{
  Core.IO and Core.OS natives.

  Included from topaz.bytecode.natives.pas. Every function reports failure through
  a return value (False, '' or -1) and records the reason in IO.LastError() instead
  of raising, so Topaz programs decide how to react.
}

procedure LangRegisterNative(const AModule, AName: UnicodeString; const ANames: array of UnicodeString;
  const ATypes: array of UnicodeString; const AReturn: UnicodeString); forward;
function LangPretty(const AUpper: UnicodeString): UnicodeString; forward;
function SysTypeLabel(AVM: TTopazXVirtualMachine; AType: TTopazXType): UnicodeString; forward;

var
  SysLastError: UnicodeString = '';
  SysProcesses: array of TProcess = nil;
  SysProcessOutput: array of UnicodeString = nil;

{$ifdef Windows}
function SysGetUserDefaultLocaleName(ALocale: PWideChar; ALength: LongInt): LongInt; stdcall;
  external 'kernel32.dll' name 'GetUserDefaultLocaleName';
{$endif}

{$ifdef Unix}
function fpSetEnv(name: PChar; value: PChar; overwrite: cint): cint; cdecl; external 'c' name 'setenv';
{$endif}

{ ---- shared helpers ---- }

function SysIntArg(const AArgs: TTopazXObjectArray; AIndex: SizeInt): Int64;
begin
  Result := TextInt(AArgs, AIndex);
end;

function SysStrings(AObject: TTopazXObject): TStringArray;
var
  Data: TTopazXTypeArrayData;
  I: SizeInt;
begin
  Result := nil;
  if not Assigned(AObject) or not (AObject.TypData is TTopazXTypeArrayData) then
    exit;
  Data := TTopazXTypeArrayData(AObject.TypData);
  SetLength(Result, Data.Size);
  for I := 0 to Data.Size - 1 do
    if Assigned(Data[I]) and Assigned(Data[I].Data) then
      Result[I] := UTF8Encode(UnicodeString(Data[I].Data))
    else
      Result[I] := '';
end;

function SysStringArray(AVM: TTopazVirtualMachineBase;
  const AItems: array of UnicodeString): TTopazXObject;
var
  VM: TTopazXVirtualMachine;
  Data: TTopazXTypeArrayData;
  I: SizeInt;
begin
  VM := TTopazXVirtualMachine(AVM);
  Result := TTopazXObject.New(VM, TTopazXType(VM.GetGlobalType(Hash('ARRAY(UNICODESTRING)'))));
  VM.GC.AddRoot(Result);
  try
    Data := TTopazXTypeArrayData(Result.TypData);
    for I := 0 to High(AItems) do
      Data.Add(TTopazXObject(VM.CreateObjectUnicode(AItems[I])));
  finally
    VM.GC.RemoveRoot(Result);
  end;
end;

function SysBool(AVM: TTopazVirtualMachineBase; AValue: Boolean): TTopazXObject; inline;
begin
  Result := TTopazXObject(TTopazXVirtualMachine(AVM).CreateObjectBoolean(AValue));
end;

function SysInt(AVM: TTopazVirtualMachineBase; AValue: Int64): TTopazXObject; inline;
begin
  Result := TTopazXObject(TTopazXVirtualMachine(AVM).CreateObjectLongInteger(AValue));
end;

function SysStr(AVM: TTopazVirtualMachineBase; const AValue: UnicodeString): TTopazXObject; inline;
begin
  Result := TTopazXObject(TTopazXVirtualMachine(AVM).CreateObjectUnicode(AValue));
end;

function SysPath(const AArgs: TTopazXObjectArray; AIndex: SizeInt): String;
begin
  Result := UTF8Encode(TextArg(AArgs, AIndex));
end;

procedure SysFail(const AMessage: String);
begin
  SysLastError := UnicodeString(AMessage);
end;

function SysReadFile(const APath: String; out AText: RawByteString): Boolean;
var
  Stream: TFileStream;
begin
  Result := False;
  AText := '';
  try
    Stream := TFileStream.Create(APath, fmOpenRead or fmShareDenyNone);
    try
      SetLength(AText, Stream.Size);
      if Stream.Size > 0 then
        Stream.ReadBuffer(AText[1], Stream.Size);
      Result := True;
    finally
      Stream.Free;
    end;
  except
    on E: Exception do SysFail(E.Message);
  end;
end;

function SysWriteFile(const APath: String; const AText: RawByteString; AAppend: Boolean): Boolean;
var
  Stream: TFileStream;
  Mode: Word;
begin
  Result := False;
  try
    Mode := fmCreate;
    if AAppend and FileExists(APath) then
      Mode := fmOpenWrite or fmShareDenyWrite;
    Stream := TFileStream.Create(APath, Mode);
    try
      if AAppend then
        Stream.Seek(0, soEnd);
      if Length(AText) > 0 then
        Stream.WriteBuffer(AText[1], Length(AText));
      Result := True;
    finally
      Stream.Free;
    end;
  except
    on E: Exception do SysFail(E.Message);
  end;
end;

{ ---- Core.IO ---- }

function IOReadText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Raw: RawByteString;
begin
  Result := True;
  if SysReadFile(SysPath(AArguments, 0), Raw) then begin
    if (Length(Raw) >= 3) and (Raw[1] = #$EF) and (Raw[2] = #$BB) and (Raw[3] = #$BF) then
      Delete(Raw, 1, 3);
    AResult := SysStr(AVM, UTF8Decode(Raw));
  end else
    AResult := SysStr(AVM, '');
end;

function IOWriteText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysBool(AVM, SysWriteFile(SysPath(AArguments, 0),
    RawByteString(UTF8Encode(TextArg(AArguments, 1))), False));
end;

function IOAppendText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysBool(AVM, SysWriteFile(SysPath(AArguments, 0),
    RawByteString(UTF8Encode(TextArg(AArguments, 1))), True));
end;

function IOExists(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Path: String;
begin
  Result := True;
  Path := SysPath(AArguments, 0);
  AResult := SysBool(AVM, FileExists(Path) or DirectoryExists(Path));
end;

function IOIsDir(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysBool(AVM, DirectoryExists(SysPath(AArguments, 0)));
end;

procedure SysList(const APath: String; AWantDirs: Boolean; var AItems: TStringList);
var
  Search: TSearchRec;
  IsDir: Boolean;
begin
  if FindFirst(IncludeTrailingPathDelimiter(APath) + '*', faAnyFile, Search) = 0 then begin
    try
      repeat
        if (Search.Name = '.') or (Search.Name = '..') then continue;
        IsDir := (Search.Attr and faDirectory) <> 0;
        if IsDir = AWantDirs then
          AItems.Add(Search.Name);
      until FindNext(Search) <> 0;
    finally
      SysUtils.FindClose(Search);
    end;
  end else
    SysFail('Cannot list ' + APath);
end;

function SysListResult(AVM: TTopazVirtualMachineBase; const APath: String;
  AWantDirs: Boolean): TTopazXObject;
var
  List: TStringList;
  Items: array of UnicodeString;
  I: SizeInt;
begin
  List := TStringList.Create;
  try
    List.CaseSensitive := False;
    SysList(APath, AWantDirs, List);
    List.Sort;
    SetLength(Items, List.Count);
    for I := 0 to List.Count - 1 do
      Items[I] := UTF8Decode(List[I]);
    Result := SysStringArray(AVM, Items);
  finally
    List.Free;
  end;
end;

function IOListFiles(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysListResult(AVM, SysPath(AArguments, 0), False);
end;

function IOListDirs(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysListResult(AVM, SysPath(AArguments, 0), True);
end;

function IOCreateDir(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Ok: Boolean;
begin
  Result := True;
  Ok := ForceDirectories(SysPath(AArguments, 0));
  if not Ok then SysFail('Cannot create ' + SysPath(AArguments, 0));
  AResult := SysBool(AVM, Ok);
end;

function IORemove(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Path: String;
  Ok: Boolean;
begin
  Result := True;
  Path := SysPath(AArguments, 0);
  if DirectoryExists(Path) then Ok := RemoveDir(Path)
  else Ok := SysUtils.DeleteFile(Path);
  if not Ok then SysFail('Cannot remove ' + Path);
  AResult := SysBool(AVM, Ok);
end;

function SysRemoveTree(const APath: String): Boolean;
var
  Search: TSearchRec;
  Full: String;
begin
  Result := True;
  if FindFirst(IncludeTrailingPathDelimiter(APath) + '*', faAnyFile, Search) = 0 then begin
    try
      repeat
        if (Search.Name = '.') or (Search.Name = '..') then continue;
        Full := IncludeTrailingPathDelimiter(APath) + Search.Name;
        if (Search.Attr and faDirectory) <> 0 then begin
          if (Search.Attr and faSymLink) <> 0 then
            Result := RemoveDir(Full) and Result
          else
            Result := SysRemoveTree(Full) and Result;
        end else
          Result := SysUtils.DeleteFile(Full) and Result;
      until FindNext(Search) <> 0;
    finally
      SysUtils.FindClose(Search);
    end;
  end;
  Result := RemoveDir(APath) and Result;
end;

function IORemoveTree(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Path: String;
  Ok: Boolean;
begin
  Result := True;
  Path := ExpandFileName(SysPath(AArguments, 0));
  { Refuse roots and very short paths: a typo must never wipe a drive. }
  if (Length(Path) < 4) or (ExtractFilePath(ExcludeTrailingPathDelimiter(Path)) = '') or
     (ExtractFilePath(ExcludeTrailingPathDelimiter(Path)) = ExcludeTrailingPathDelimiter(Path)) then begin
    SysFail('Refusing to remove ' + Path);
    AResult := SysBool(AVM, False);
    exit;
  end;
  Ok := (not DirectoryExists(Path)) or SysRemoveTree(Path);
  if not Ok then SysFail('Cannot remove ' + Path);
  AResult := SysBool(AVM, Ok);
end;

function IOMove(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Ok: Boolean;
begin
  Result := True;
  Ok := RenameFile(SysPath(AArguments, 0), SysPath(AArguments, 1));
  if not Ok then SysFail('Cannot move ' + SysPath(AArguments, 0));
  AResult := SysBool(AVM, Ok);
end;

function IOCopyFile(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Raw: RawByteString;
  Ok: Boolean;
begin
  Result := True;
  Ok := SysReadFile(SysPath(AArguments, 0), Raw) and SysWriteFile(SysPath(AArguments, 1), Raw, False);
  AResult := SysBool(AVM, Ok);
end;

function IOSize(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Search: TSearchRec;
  Size: Int64;
begin
  Result := True;
  Size := -1;
  if FindFirst(SysPath(AArguments, 0), faAnyFile, Search) = 0 then begin
    Size := Search.Size;
    SysUtils.FindClose(Search);
  end;
  AResult := SysInt(AVM, Size);
end;

function IOModified(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Age: LongInt;
begin
  Result := True;
  Age := FileAge(SysPath(AArguments, 0));
  if Age = -1 then
    AResult := SysInt(AVM, -1)
  else
    AResult := SysInt(AVM, DateTimeToUnix(FileDateToDateTime(Age), False));
end;

function IOLastError(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, SysLastError);
end;

function IOJoin(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Left, Right: String;
begin
  Result := True;
  Left := SysPath(AArguments, 0);
  Right := SysPath(AArguments, 1);
  if Left = '' then
    AResult := SysStr(AVM, UTF8Decode(Right))
  else if (Right <> '') and (Right[1] in ['/', '\']) then
    AResult := SysStr(AVM, UTF8Decode(Right))
  else
    AResult := SysStr(AVM, UTF8Decode(IncludeTrailingPathDelimiter(Left) + Right));
end;

function IODirName(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, UTF8Decode(ExcludeTrailingPathDelimiter(ExtractFilePath(SysPath(AArguments, 0)))));
end;

function IOFileName(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, UTF8Decode(ExtractFileName(SysPath(AArguments, 0))));
end;

function IOExtension(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, UTF8Decode(ExtractFileExt(SysPath(AArguments, 0))));
end;

function IOChangeExt(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Ext: String;
begin
  Result := True;
  Ext := SysPath(AArguments, 1);
  if (Ext <> '') and (Ext[1] <> '.') then Ext := '.' + Ext;
  AResult := SysStr(AVM, UTF8Decode(ChangeFileExt(SysPath(AArguments, 0), Ext)));
end;

function IOAbsolute(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, UTF8Decode(ExpandFileName(SysPath(AArguments, 0))));
end;

function IORelative(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, UTF8Decode(ExtractRelativePath(
    IncludeTrailingPathDelimiter(SysPath(AArguments, 1)), SysPath(AArguments, 0))));
end;

function IOSeparator(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, UnicodeString(DirectorySeparator));
end;

{ ---- Core.OS ---- }

function OSPlatform(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  {$if defined(Windows)}
  AResult := SysStr(AVM, 'windows');
  {$elseif defined(Darwin)}
  AResult := SysStr(AVM, 'macos');
  {$else}
  AResult := SysStr(AVM, 'linux');
  {$endif}
end;

function OSArch(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  {$if defined(CPUX86_64)}
  AResult := SysStr(AVM, 'x64');
  {$elseif defined(CPUAARCH64)}
  AResult := SysStr(AVM, 'arm64');
  {$elseif defined(CPUI386)}
  AResult := SysStr(AVM, 'x86');
  {$else}
  AResult := SysStr(AVM, 'unknown');
  {$endif}
end;

function OSEnv(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, UTF8Decode(SysUtils.GetEnvironmentVariable(SysPath(AArguments, 0))));
end;

function OSSetEnv(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  {$ifdef Windows}
  AResult := SysBool(AVM, SetEnvironmentVariableW(PWideChar(TextArg(AArguments, 0)), PWideChar(TextArg(AArguments, 1))));
  {$else}
  AResult := SysBool(AVM, fpSetEnv(PChar(SysPath(AArguments, 0)), PChar(SysPath(AArguments, 1)), 1) = 0);
  {$endif}
end;

function OSCwd(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, UTF8Decode(GetCurrentDir));
end;

function OSSetCwd(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysBool(AVM, SetCurrentDir(SysPath(AArguments, 0)));
end;

function OSHomeDir(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Path: String;
begin
  Result := True;
  {$ifdef Windows}
  Path := SysUtils.GetEnvironmentVariable('USERPROFILE');
  {$else}
  Path := SysUtils.GetEnvironmentVariable('HOME');
  {$endif}
  AResult := SysStr(AVM, UTF8Decode(Path));
end;

function OSTempDir(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, UTF8Decode(ExcludeTrailingPathDelimiter(GetTempDir(False))));
end;

function OSExePath(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, UTF8Decode(ParamStr(0)));
end;

function OSConfigDir(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Path: String;
begin
  Result := True;
  Path := ExcludeTrailingPathDelimiter(GetAppConfigDir(False));
  AResult := SysStr(AVM, UTF8Decode(Path));
end;

function OSLocale(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Name: String;
  {$ifdef Windows}
  Buffer: array[0..84] of WideChar;
  {$endif}
begin
  Result := True;
  Name := '';
  {$ifdef Windows}
  FillChar(Buffer, SizeOf(Buffer), 0);
  if SysGetUserDefaultLocaleName(@Buffer[0], Length(Buffer)) > 0 then
    Name := UTF8Encode(UnicodeString(PWideChar(@Buffer[0])));
  {$else}
  Name := SysUtils.GetEnvironmentVariable('LANG');
  if Pos('.', Name) > 0 then Name := Copy(Name, 1, Pos('.', Name) - 1);
  Name := StringReplace(Name, '_', '-', []);
  {$endif}
  if Name = '' then Name := 'en-US';
  AResult := SysStr(AVM, UTF8Decode(Name));
end;

function OSIsDarkMode(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Dark: Boolean;
  {$ifdef Windows}
  Reg: TRegistry;
  {$endif}
begin
  Result := True;
  Dark := False;
  {$ifdef Windows}
  Reg := TRegistry.Create(KEY_READ);
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if Reg.OpenKeyReadOnly('Software\Microsoft\Windows\CurrentVersion\Themes\Personalize') and
       Reg.ValueExists('AppsUseLightTheme') then
      Dark := Reg.ReadInteger('AppsUseLightTheme') = 0;
  except
    Dark := False;
  end;
  Reg.Free;
  {$endif}
  AResult := SysBool(AVM, Dark);
end;

function OSFind(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Found: String;
begin
  Result := True;
  Found := ExeSearch(SysPath(AArguments, 0), SysUtils.GetEnvironmentVariable('PATH'));
  {$ifdef Windows}
  if (Found = '') and (ExtractFileExt(SysPath(AArguments, 0)) = '') then
    Found := ExeSearch(SysPath(AArguments, 0) + '.exe', SysUtils.GetEnvironmentVariable('PATH'));
  {$endif}
  AResult := SysStr(AVM, UTF8Decode(Found));
end;

procedure SysConfigure(AProc: TProcess; const AExe: String; const AArgs: TStringArray; const ACwd: String);
var
  I: SizeInt;
begin
  AProc.Executable := AExe;
  for I := 0 to High(AArgs) do
    AProc.Parameters.Add(AArgs[I]);
  if ACwd <> '' then
    AProc.CurrentDirectory := ACwd;
  AProc.Options := [poUsePipes, poStderrToOutput, poNoConsole];
  AProc.ShowWindow := swoHIDE;
end;

function SysDrain(AProc: TProcess; var AOutput: UnicodeString): Boolean;
var
  Buffer: array[0..4095] of Byte;
  Count: LongInt;
  Chunk: RawByteString;
begin
  Result := False;
  while (AProc.Output <> nil) and (AProc.Output.NumBytesAvailable > 0) do begin
    Count := AProc.Output.Read(Buffer, SizeOf(Buffer));
    if Count <= 0 then break;
    SetString(Chunk, PChar(@Buffer[0]), Count);
    AOutput := AOutput + UTF8Decode(Chunk);
    Result := True;
  end;
end;

{ Execute(Exe, Args, Cwd) -> [exit code, output]; blocks until the process ends. }
function OSExecute(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Proc: TProcess;
  Output: UnicodeString;
begin
  Result := True;
  Output := '';
  Proc := TProcess.Create(nil);
  try
    try
      SysConfigure(Proc, SysPath(AArguments, 0), SysStrings(AArguments[1]), SysPath(AArguments, 2));
      Proc.Execute;
      while Proc.Running do begin
        if not SysDrain(Proc, Output) then
          Sleep(5);
      end;
      SysDrain(Proc, Output);
      AResult := SysStringArray(AVM, [UnicodeString(IntToStr(Proc.ExitStatus)), Output]);
    except
      on E: Exception do begin
        SysFail(E.Message);
        AResult := SysStringArray(AVM, ['-1', UTF8Decode(E.Message)]);
      end;
    end;
  finally
    Proc.Free;
  end;
end;

{ Start(Exe, Args, Cwd) -> handle >= 0, or -1. The process runs in the background;
  poll ReadOutput / IsRunning / ExitCode from a GUI timer. }
function OSStart(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Proc: TProcess;
  Slot, I: SizeInt;
begin
  Result := True;
  Proc := TProcess.Create(nil);
  try
    SysConfigure(Proc, SysPath(AArguments, 0), SysStrings(AArguments[1]), SysPath(AArguments, 2));
    Proc.Execute;
  except
    on E: Exception do begin
      SysFail(E.Message);
      Proc.Free;
      AResult := SysInt(AVM, -1);
      exit;
    end;
  end;
  Slot := -1;
  for I := 0 to High(SysProcesses) do
    if SysProcesses[I] = nil then begin
      Slot := I;
      break;
    end;
  if Slot < 0 then begin
    Slot := Length(SysProcesses);
    SetLength(SysProcesses, Slot + 1);
    SetLength(SysProcessOutput, Slot + 1);
  end;
  SysProcesses[Slot] := Proc;
  SysProcessOutput[Slot] := '';
  AResult := SysInt(AVM, Slot);
end;

function SysProcessAt(AArguments: TTopazXObjectArray): TProcess;
var
  Handle: Int64;
begin
  Handle := SysIntArg(AArguments, 0);
  if (Handle >= 0) and (Handle <= High(SysProcesses)) then
    Result := SysProcesses[Handle]
  else
    Result := nil;
end;

{ Returns output produced since the previous call. }
function OSReadOutput(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Proc: TProcess;
  Handle: Int64;
  Text: UnicodeString;
begin
  Result := True;
  Proc := SysProcessAt(AArguments);
  Text := '';
  if Assigned(Proc) then begin
    Handle := SysIntArg(AArguments, 0);
    SysDrain(Proc, SysProcessOutput[Handle]);
    Text := SysProcessOutput[Handle];
    SysProcessOutput[Handle] := '';
  end;
  AResult := SysStr(AVM, Text);
end;

function OSIsRunning(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Proc: TProcess;
begin
  Result := True;
  Proc := SysProcessAt(AArguments);
  AResult := SysBool(AVM, Assigned(Proc) and Proc.Running);
end;

function OSExitCode(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Proc: TProcess;
begin
  Result := True;
  Proc := SysProcessAt(AArguments);
  if Assigned(Proc) and not Proc.Running then
    AResult := SysInt(AVM, Proc.ExitStatus)
  else
    AResult := SysInt(AVM, -1);
end;

function OSKill(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Proc: TProcess;
begin
  Result := True;
  Proc := SysProcessAt(AArguments);
  if Assigned(Proc) and Proc.Running then
    Proc.Terminate(1);
  AResult := SysBool(AVM, Assigned(Proc));
end;

{ Frees the handle; a still-running process is terminated. }
function OSRelease(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Proc: TProcess;
  Handle: Int64;
begin
  Result := True;
  Proc := SysProcessAt(AArguments);
  if Assigned(Proc) then begin
    Handle := SysIntArg(AArguments, 0);
    if Proc.Running then Proc.Terminate(1);
    Proc.Free;
    SysProcesses[Handle] := nil;
    SysProcessOutput[Handle] := '';
  end;
  AResult := SysBool(AVM, Assigned(Proc));
end;

{ Arguments() -> script path followed by the script's own arguments (TopazArguments, interpreter options removed). }
function OSArguments(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Items: array of UnicodeString;
  I: SizeInt;
begin
  Result := True;
  SetLength(Items, Length(TopazArguments));
  for I := 0 to High(TopazArguments) do
    Items[I] := TopazArguments[I];
  AResult := SysStringArray(AVM, Items);
end;

{ ScriptPath() -> full path of the script being run (first TopazArguments entry), '' without a script. }
function OSScriptPath(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Path: UnicodeString;
begin
  Result := True;
  Path := '';
  if (Length(TopazArguments) > 0) and (TopazArguments[0] <> '') then
    Path := UTF8Decode(ExpandFileName(UTF8Encode(TopazArguments[0])));
  AResult := SysStr(AVM, Path);
end;

{ MemoryUsed() -> bytes currently allocated from the Free Pascal heap. }
function OSMemoryUsed(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysInt(AVM, GetHeapStatus.TotalAllocated);
end;

{ Collect() runs a full garbage collection of the running program. }
function OSCollect(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TTopazXVirtualMachine(AVM).GC.Collect;
  AResult := SysInt(AVM, GetHeapStatus.TotalAllocated);
end;

function OSOpenPath(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Path: UnicodeString;
begin
  Result := True;
  Path := TextArg(AArguments, 0);
  {$ifdef Windows}
  AResult := SysBool(AVM, (Path <> '') and (ShellExecuteW(0, 'open', PWideChar(Path), nil, nil, SW_SHOWNORMAL) > 32));
  {$else}
  AResult := SysBool(AVM, False);
  {$endif}
end;

function OSReveal(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Path: UnicodeString;
begin
  Result := True;
  Path := TextArg(AArguments, 0);
  {$ifdef Windows}
  AResult := SysBool(AVM, (Path <> '') and (ShellExecuteW(0, 'open', 'explorer.exe',
    PWideChar('/select,"' + Path + '"'), nil, SW_SHOWNORMAL) > 32));
  {$else}
  AResult := SysBool(AVM, False);
  {$endif}
end;

{ ---- registration ---- }

procedure RegisterSysModule(AVM: TTopazVirtualMachineBase; const AModule: UnicodeString;
  AIsIO: Boolean);
var
  VM: TTopazXVirtualMachine;
  Module: TTopazXModule;
  S, I, B, SA: TTopazXType;

  procedure Add(const AName: UnicodeString; ACode: TTopazXFunctionOverloadCodePtr;
    const ANames: array of UnicodeString; const ATypes: array of TTopazXType; AReturn: TTopazXType);
  var
    Proto: TTopazFunctionPrototype;
    Func: TTopazXFunction;
    Overload: TTopazXFunctionInbuiltOverload;
    K: SizeInt;
    Labels: array of UnicodeString;
  begin
    Proto := Default(TTopazFunctionPrototype);
    Proto.Flags := [fpfInbuilt];
    for K := 0 to High(ANames) do
      Proto.AddParam(ANames[K], TTopazFunctionPrototypeParamProperty.Create(ATypes[K], prfConst));
    Proto.ReturnXType := AReturn;
    Proto.UpdateHash;
    Labels := nil;
    SetLength(Labels, Length(ANames));
    for K := 0 to High(ANames) do
      Labels[K] := SysTypeLabel(VM, ATypes[K]);
    LangRegisterNative(AModule, LangPretty(AName), ANames, Labels, SysTypeLabel(VM, AReturn));
    Func := TTopazXFunction.Create(AName);
    Overload := TTopazXFunctionInbuiltOverload.Create(ACode, AName);
    Overload.Prototype := Proto;
    Func.Overloads.Add(Overload);
    Module.AddVariable(Func);
  end;

begin
  VM := TTopazXVirtualMachine(AVM);
  Module := VM.Modules[Hash(AModule)];
  S := VM.BasicTypeByKind(okUnicodeString);
  I := VM.BasicTypeByKind(okInt64);
  B := VM.BasicTypeByKind(okBoolean);
  SA := TTopazXType(VM.GetGlobalType(Hash('ARRAY(UNICODESTRING)')));

  if AIsIO then begin
    Add('READTEXT', @IOReadText, ['PATH'], [S], S);
    Add('WRITETEXT', @IOWriteText, ['PATH', 'TEXT'], [S, S], B);
    Add('APPENDTEXT', @IOAppendText, ['PATH', 'TEXT'], [S, S], B);
    Add('EXISTS', @IOExists, ['PATH'], [S], B);
    Add('ISDIR', @IOIsDir, ['PATH'], [S], B);
    Add('LISTFILES', @IOListFiles, ['PATH'], [S], SA);
    Add('LISTDIRS', @IOListDirs, ['PATH'], [S], SA);
    Add('CREATEDIR', @IOCreateDir, ['PATH'], [S], B);
    Add('REMOVE', @IORemove, ['PATH'], [S], B);
    Add('REMOVETREE', @IORemoveTree, ['PATH'], [S], B);
    Add('MOVE', @IOMove, ['FROM', 'TO'], [S, S], B);
    Add('COPYFILE', @IOCopyFile, ['FROM', 'TO'], [S, S], B);
    Add('SIZE', @IOSize, ['PATH'], [S], I);
    Add('MODIFIED', @IOModified, ['PATH'], [S], I);
    Add('LASTERROR', @IOLastError, [], [], S);
    Add('JOIN', @IOJoin, ['LEFT', 'RIGHT'], [S, S], S);
    Add('DIRNAME', @IODirName, ['PATH'], [S], S);
    Add('FILENAME', @IOFileName, ['PATH'], [S], S);
    Add('EXTENSION', @IOExtension, ['PATH'], [S], S);
    Add('CHANGEEXT', @IOChangeExt, ['PATH', 'EXT'], [S, S], S);
    Add('ABSOLUTE', @IOAbsolute, ['PATH'], [S], S);
    Add('RELATIVE', @IORelative, ['PATH', 'BASE'], [S, S], S);
    Add('SEPARATOR', @IOSeparator, [], [], S);
  end else begin
    Add('OSNAME', @OSPlatform, [], [], S);
    Add('ARCH', @OSArch, [], [], S);
    Add('ENV', @OSEnv, ['NAME'], [S], S);
    Add('SETENV', @OSSetEnv, ['NAME', 'VALUE'], [S, S], B);
    Add('CWD', @OSCwd, [], [], S);
    Add('SETCWD', @OSSetCwd, ['PATH'], [S], B);
    Add('HOMEDIR', @OSHomeDir, [], [], S);
    Add('TEMPDIR', @OSTempDir, [], [], S);
    Add('EXEPATH', @OSExePath, [], [], S);
    Add('CONFIGDIR', @OSConfigDir, [], [], S);
    Add('LOCALE', @OSLocale, [], [], S);
    Add('ISDARKMODE', @OSIsDarkMode, [], [], B);
    Add('FIND', @OSFind, ['NAME'], [S], S);
    Add('EXECUTE', @OSExecute, ['EXE', 'ARGS', 'CWD'], [S, SA, S], SA);
    Add('START', @OSStart, ['EXE', 'ARGS', 'CWD'], [S, SA, S], I);
    Add('READOUTPUT', @OSReadOutput, ['HANDLE'], [I], S);
    Add('ISRUNNING', @OSIsRunning, ['HANDLE'], [I], B);
    Add('EXITCODE', @OSExitCode, ['HANDLE'], [I], I);
    Add('KILL', @OSKill, ['HANDLE'], [I], B);
    Add('RELEASE', @OSRelease, ['HANDLE'], [I], B);
    Add('ARGUMENTS', @OSArguments, [], [], SA);
    Add('SCRIPTPATH', @OSScriptPath, [], [], S);
    Add('MEMORYUSED', @OSMemoryUsed, [], [], I);
    Add('COLLECT', @OSCollect, [], [], I);
    Add('OPENPATH', @OSOpenPath, ['PATH'], [S], B);
    Add('REVEAL', @OSReveal, ['PATH'], [S], B);
  end;
end;

procedure RegisterStdFiles(AVM: TTopazVirtualMachineBase);
begin
  RegisterSysModule(AVM, 'CORE.IO', True);
end;

procedure RegisterStdOS(AVM: TTopazVirtualMachineBase);
begin
  RegisterSysModule(AVM, 'CORE.OS', False);
end;
