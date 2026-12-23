{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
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
      Data.Add(NewText(VM, AItems[I]));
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
  Result := TTopazXObject(NewInteger(AVM, AValue));
end;

function SysStr(AVM: TTopazVirtualMachineBase; const AValue: UnicodeString): TTopazXObject; inline;
begin
  Result := NewText(AVM, AValue);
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
    on E: Exception do
      SysFail(E.Message);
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
    on E: Exception do
      SysFail(E.Message);
  end;
end;

function IOReadText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Raw: RawByteString;
begin
  Result := True;
  if SysReadFile(SysPath(AArguments, 0), Raw) then begin
    if (Length(Raw) >= 3) and (Raw[1] = #$EF) and (Raw[2] = #$BB) and (Raw[3] = #$BF) then
      Delete(Raw, 1, 3);
    AResult := SysStr(AVM, TopazUTF8Decode(Raw));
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
        if (Search.Name = '.') or (Search.Name = '..') then
          continue;
        IsDir := (Search.Attr and faDirectory) <> 0;
        if IsDir = AWantDirs then
          AItems.Add(Search.Name);
      until FindNext(Search) <> 0;
    finally
      SysUtils.FindClose(Search);
    end;
  end else
    SysFail(TopazMessage(tmCannotList, [APath]));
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
      Items[I] := TopazUTF8Decode(List[I]);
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
  if not Ok then
    SysFail(TopazMessage(tmCannotCreate, [SysPath(AArguments, 0)]));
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
  if DirectoryExists(Path) then
    Ok := RemoveDir(Path)
  else
    Ok := SysUtils.DeleteFile(Path);
  if not Ok then
    SysFail(TopazMessage(tmCannotRemove, [Path]));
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
        if (Search.Name = '.') or (Search.Name = '..') then
          continue;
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
  if (Length(Path) < 4) or (ExtractFilePath(ExcludeTrailingPathDelimiter(Path)) = '') or
     (ExtractFilePath(ExcludeTrailingPathDelimiter(Path)) = ExcludeTrailingPathDelimiter(Path)) then begin
    SysFail(TopazMessage(tmRefusingToRemove, [Path]));
    AResult := SysBool(AVM, False);
    exit;
  end;
  Ok := (not DirectoryExists(Path)) or SysRemoveTree(Path);
  if not Ok then
    SysFail(TopazMessage(tmCannotRemove, [Path]));
  AResult := SysBool(AVM, Ok);
end;

function IOMove(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Ok: Boolean;
begin
  Result := True;
  Ok := RenameFile(SysPath(AArguments, 0), SysPath(AArguments, 1));
  if not Ok then
    SysFail(TopazMessage(tmCannotMove, [SysPath(AArguments, 0)]));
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

function IOZip(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Ok: Boolean;
begin
  Result := True;
  Ok := TopazPackDirectory(SysPath(AArguments, 0), SysPath(AArguments, 1), SysPath(AArguments, 2));
  if not Ok then
    SysFail(TopazMessage(tmCannotZip, [SysPath(AArguments, 1)]));
  AResult := SysBool(AVM, Ok);
end;

function IOUnzip(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Bad: String;
  Ok: Boolean;
begin
  Result := True;
  Ok := TopazUnpackArchive(SysPath(AArguments, 0), SysPath(AArguments, 1), Bad) = arOk;
  if not Ok then
    SysFail(TopazMessage(tmCannotUnzip, [SysPath(AArguments, 0)]));
  AResult := SysBool(AVM, Ok);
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
    AResult := SysStr(AVM, TopazUTF8Decode(Right))
  else if (Right <> '') and (Right[1] in ['/', '\']) then
    AResult := SysStr(AVM, TopazUTF8Decode(Right))
  else
    AResult := SysStr(AVM, TopazUTF8Decode(IncludeTrailingPathDelimiter(Left) + Right));
end;

function IODirName(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, TopazUTF8Decode(ExcludeTrailingPathDelimiter(ExtractFilePath(SysPath(AArguments, 0)))));
end;

function IOFileName(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, TopazUTF8Decode(ExtractFileName(SysPath(AArguments, 0))));
end;

function IOExtension(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, TopazUTF8Decode(ExtractFileExt(SysPath(AArguments, 0))));
end;

function IOChangeExt(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Ext: String;
begin
  Result := True;
  Ext := SysPath(AArguments, 1);
  if (Ext <> '') and (Ext[1] <> '.') then
    Ext := '.' + Ext;
  AResult := SysStr(AVM, TopazUTF8Decode(ChangeFileExt(SysPath(AArguments, 0), Ext)));
end;

function IOAbsolute(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, TopazUTF8Decode(ExpandFileName(SysPath(AArguments, 0))));
end;

function IORelative(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, TopazUTF8Decode(ExtractRelativePath(
    IncludeTrailingPathDelimiter(SysPath(AArguments, 1)), SysPath(AArguments, 0))));
end;

function IOSeparator(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, UnicodeString(DirectorySeparator));
end;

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
  AResult := SysStr(AVM, TopazUTF8Decode(SysUtils.GetEnvironmentVariable(SysPath(AArguments, 0))));
end;

function OSSetEnv(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  {$ifdef Windows}
  AResult := SysBool(AVM, SetEnvironmentVariableW(PWideChar(TextArg(AArguments, 0)),
    PWideChar(TextArg(AArguments, 1))));
  {$else}
  AResult := SysBool(AVM, fpSetEnv(PChar(SysPath(AArguments, 0)), PChar(SysPath(AArguments, 1)), 1) = 0);
  {$endif}
end;

function OSCwd(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, TopazUTF8Decode(GetCurrentDir));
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
  AResult := SysStr(AVM, TopazUTF8Decode(Path));
end;

function OSTempDir(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, TopazUTF8Decode(ExcludeTrailingPathDelimiter(GetTempDir(False))));
end;

function OSExePath(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, TopazUTF8Decode(TOPAZ_EXECUTABLE_PATH));
end;

function OSConfigDir(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Path: String;
begin
  Result := True;
  Path := ExcludeTrailingPathDelimiter(GetAppConfigDir(False));
  AResult := SysStr(AVM, TopazUTF8Decode(Path));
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
  if Pos('.', Name) > 0 then
    Name := Copy(Name, 1, Pos('.', Name) - 1);
  Name := StringReplace(Name, '_', '-', []);
  {$endif}
  if Name = '' then
    Name := 'en-US';
  AResult := SysStr(AVM, TopazUTF8Decode(Name));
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
  AResult := SysStr(AVM, TopazUTF8Decode(Found));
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
    if Count <= 0 then
      break;
    SetString(Chunk, PChar(@Buffer[0]), Count);
    AOutput := AOutput + TopazUTF8Decode(Chunk);
    Result := True;
  end;
end;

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
        AResult := SysStringArray(AVM, ['-1', TopazUTF8Decode(E.Message)]);
      end;
    end;
  finally
    Proc.Free;
  end;
end;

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

{$i topaz.natives.terminal.inc}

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

function OSReadOutput(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Proc: TProcess;
  Handle: Int64;
  Text: UnicodeString;
begin
  Result := True;
  if SysTerminalIndex(AArguments) >= 0 then begin
    AResult := SysStr(AVM, SysTerminalRead(SysTerminalIndex(AArguments)));
    exit;
  end;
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
  if SysTerminalIndex(AArguments) >= 0 then begin
    SysTerminalPoll(SysTerminalIndex(AArguments));
    AResult := SysBool(AVM, SysTerminals[SysTerminalIndex(AArguments)].Running);
    exit;
  end;
  Proc := SysProcessAt(AArguments);
  AResult := SysBool(AVM, Assigned(Proc) and Proc.Running);
end;

function OSExitCode(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Proc: TProcess;
begin
  Result := True;
  if SysTerminalIndex(AArguments) >= 0 then begin
    SysTerminalPoll(SysTerminalIndex(AArguments));
    AResult := SysInt(AVM, SysTerminals[SysTerminalIndex(AArguments)].ExitStatus);
    exit;
  end;
  Proc := SysProcessAt(AArguments);
  if Assigned(Proc) and not Proc.Running then
    AResult := SysInt(AVM, Proc.ExitStatus)
  else
    AResult := SysInt(AVM, -1);
end;

function OSWriteInput(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Proc: TProcess;
  Data: String;
begin
  Result := True;
  if SysTerminalIndex(AArguments) >= 0 then begin
    AResult := SysBool(AVM, SysTerminalWrite(SysTerminalIndex(AArguments), UTF8Encode(UnicodeString(SysPath(AArguments, 1)))));
    exit;
  end;
  Proc := SysProcessAt(AArguments);
  if Assigned(Proc) and Proc.Running and (Proc.Input <> nil) then begin
    Data := SysPath(AArguments, 1);
    if Data <> '' then
      Proc.Input.Write(Data[1], Length(Data));
    AResult := SysBool(AVM, True);
  end else
    AResult := SysBool(AVM, False);
end;

function OSKill(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Proc: TProcess;
begin
  Result := True;
  if SysTerminalIndex(AArguments) >= 0 then begin
    SysTerminalStop(SysTerminalIndex(AArguments));
    AResult := SysBool(AVM, True);
    exit;
  end;
  Proc := SysProcessAt(AArguments);
  if Assigned(Proc) and Proc.Running then
    Proc.Terminate(1);
  AResult := SysBool(AVM, Assigned(Proc));
end;

function OSRelease(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Proc: TProcess;
  Handle: Int64;
begin
  Result := True;
  if SysTerminalIndex(AArguments) >= 0 then begin
    SysTerminalFree(SysTerminalIndex(AArguments));
    AResult := SysBool(AVM, True);
    exit;
  end;
  Proc := SysProcessAt(AArguments);
  if Assigned(Proc) then begin
    Handle := SysIntArg(AArguments, 0);
    if Proc.Running then
      Proc.Terminate(1);
    Proc.Free;
    SysProcesses[Handle] := nil;
    SysProcessOutput[Handle] := '';
  end;
  AResult := SysBool(AVM, Assigned(Proc));
end;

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

function OSPackagesDir(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, ExcludeTrailingPathDelimiter(UnicodeString(TTopazXVirtualMachine(AVM).Packages.Path)));
end;

function OSPackageInfo(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Pkg: TTopazPackage;
  Raw: RawByteString;
  Path: String;
  Needs, Words: UnicodeString;
  I: SizeInt;
begin
  Result := True;
  Path := SysPath(AArguments, 0);
  Pkg := nil;
  try
    if not (SysReadFile(Path, Raw) and TTopazPackage.Load(UnicodeString(Path), TopazUTF8Decode(Raw), Pkg)) then begin
      SysFail(TopazMessage(tmInvalidPackageManifest, [Path]));
      AResult := SysStringArray(AVM, []);
      exit;
    end;
    Needs := '';
    for I := 0 to Pkg.Requires.Size - 1 do begin
      if I > 0 then
        Needs += ',';
      Needs += Pkg.Requires[I].Name + TopazRequirementText(Pkg.Requires[I].Requirement) +
        Pkg.Requires[I].Version.ToString;
    end;
    Words := '';
    for I := 0 to Pkg.Keywords.Size - 1 do begin
      if I > 0 then
        Words += ',';
      Words += Pkg.Keywords[I];
    end;
    AResult := SysStringArray(AVM, [Pkg.Name, Pkg.Version.ToString, Pkg.Description,
      Pkg.Category, Words, Needs]);
  except
    on E: Exception do begin
      SysFail(TopazMessage(tmInvalidPackageManifest, [Path]));
      AResult := SysStringArray(AVM, []);
    end;
  end;
  Pkg.Free;
end;

function OSScriptPath(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Path: UnicodeString;
begin
  Result := True;
  Path := '';
  if (Length(TopazArguments) > 0) and (TopazArguments[0] <> '') then
    Path := TopazUTF8Decode(ExpandFileName(UTF8Encode(TopazArguments[0])));
  AResult := SysStr(AVM, Path);
end;

function OSMemoryUsed(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysInt(AVM, GetHeapStatus.TotalAllocated);
end;

function OSCollect(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TTopazXVirtualMachine(AVM).GC.Collect;
  TTopazXVirtualMachine(AVM).RunPendingDestructors;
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
  AResult := SysBool(AVM, (Path <> '') and (ShellExecuteW(0, 'open', PWideChar(Path), nil, nil,
    SW_SHOWNORMAL) > 32));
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
    Add('ZIP', @IOZip, ['PATH', 'ARCHIVE', 'PREFIX'], [S, S, S], B);
    Add('UNZIP', @IOUnzip, ['ARCHIVE', 'PATH'], [S, S], B);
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
    Add('STARTTERMINAL', @OSStartTerminal, ['EXE', 'ARGS', 'CWD', 'COLS', 'ROWS'], [S, SA, S, I, I], I);
    Add('RESIZETERMINAL', @OSResizeTerminal, ['HANDLE', 'COLS', 'ROWS'], [I, I, I], B);
    Add('HASTERMINAL', @OSHasTerminal, [], [], B);
    Add('READOUTPUT', @OSReadOutput, ['HANDLE'], [I], S);
    Add('WRITEINPUT', @OSWriteInput, ['HANDLE', 'TEXT'], [I, S], B);
    Add('ISRUNNING', @OSIsRunning, ['HANDLE'], [I], B);
    Add('EXITCODE', @OSExitCode, ['HANDLE'], [I], I);
    Add('KILL', @OSKill, ['HANDLE'], [I], B);
    Add('RELEASE', @OSRelease, ['HANDLE'], [I], B);
    Add('ARGUMENTS', @OSArguments, [], [], SA);
    Add('SCRIPTPATH', @OSScriptPath, [], [], S);
    Add('PACKAGESDIR', @OSPackagesDir, [], [], S);
    Add('PACKAGEINFO', @OSPackageInfo, ['PATH'], [S], SA);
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

function XDefer(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TThread.Yield;
end;

function XSleep(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Depth: SizeInt;
  Task: TTopazAsyncTask;
begin
  Result := True;
  Depth := TTopazXVirtualMachine(AVM).BeginBlocking;
  try
    Task := CurrentAsyncTask;
    if Assigned(Task) then
      Task.BeginBlockingWait;
    try
      TThread.Sleep(UInt32(AArguments[0].Data^));
    finally
      if Assigned(Task) then
        Task.EndBlockingWait;
    end;
  finally
    TTopazXVirtualMachine(AVM).EndBlocking(Depth);
  end;
end;

{$if defined(Windows)}
var
  TicksFrequency: Int64 = 0;
  TicksBase: QWord = 0;
  TicksCounterBase: Int64 = 0;

function TopazPreciseTicks: QWord;
var
  Counter: Int64;
begin
  if TicksFrequency = 0 then begin
    if not QueryPerformanceFrequency(TicksFrequency) or (TicksFrequency <= 0) then begin
      TicksFrequency := -1;
    end else begin
      QueryPerformanceCounter(TicksCounterBase);
      TicksBase := GetTickCount64;
    end;
  end;
  if TicksFrequency < 0 then
    exit(GetTickCount64);
  QueryPerformanceCounter(Counter);
  Result := TicksBase + QWord(((Counter - TicksCounterBase) * 1000) div TicksFrequency);
end;
{$endif}

function XTicks(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject.New(TTopazXVirtualMachine(AVM), TTopazXType(AVM.GetGlobalType(TopazInbuiltBasicHashes[{$ifdef CPU64}okQWord{$else}okLongWord{$endif}])));
  {$if defined(Windows)}
  {$ifdef CPU64}QWord{$else}LongWord{$endif}(AResult.Data^) := {$ifdef CPU64}TopazPreciseTicks{$else}LongWord(TopazPreciseTicks){$endif};
  {$else}
  {$ifdef CPU64}QWord{$else}LongWord{$endif}(AResult.Data^) := {$ifdef CPU64}GetTickCount64{$else}GetTickCount{$endif};
  {$endif}
end;

{$if defined(Windows)}

var
  OSTimeFrequency: Int64 = 0;

function OSMonoTime: Int64; inline;
var
  Counter: Int64 = 0;
begin
  QueryPerformanceCounter(Counter);
  Result := (Counter div OSTimeFrequency) * 1000000000 +
    ((Counter mod OSTimeFrequency) * 1000000000) div OSTimeFrequency;
end;

{$elseif defined(Darwin)}

type
  mach_timebase_info_data_t = record
    numer: UInt32;
    denom: UInt32;
  end;

function mach_timebase_info(out info: mach_timebase_info_data_t): cint; cdecl; external 'c';
function mach_absolute_time: UInt64; cdecl; external 'c';

function OSMonoTime: Int64;
var
  info: mach_timebase_info_data_t;
begin
  mach_timebase_info(info);
  Result := Int64(mach_absolute_time * info.numer div info.denom);
end;

{$elseif defined(UNIX)}

const
  CLOCK_MONOTONIC = {$ifdef Darwin}6{$else}1{$endif};

function clock_gettime(clk_id: LongInt; tp: ptimespec): LongInt; cdecl; external 'c';

function OSMonoTime: Int64; inline;
var
  ts: timespec;
begin
  clock_gettime(CLOCK_MONOTONIC, @ts);
  Result := ts.tv_sec * 1000000000 + ts.tv_nsec;
end;

{$else}

function OSMonoTime: Int64; inline;
begin
  Result := GetTickCount64;
end;

{$endif}

function XMonoTime(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject.New(TTopazXVirtualMachine(AVM), TTopazXType(
    AVM.GetGlobalType(TopazInbuiltBasicHashes[okInt64])));
  Int64(AResult.Data^) := OSMonoTime;
end;

threadvar
  XMonoTimerValue: Int64;

function XResetMonoTimer(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  XMonoTimerValue := OSMonoTime;
end;

function XCheckMonoTimer(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject.New(TTopazXVirtualMachine(AVM), TTopazXType(
    AVM.GetGlobalType(TopazInbuiltBasicHashes[okInt64])));
  Int64(AResult.Data^) := OSMonoTime - XMonoTimerValue;
end;

procedure RegisterStdSystem(AVM: TTopazVirtualMachineBase);
var
  vm: TTopazXVirtualMachine absolute AVM;
  sysm: TTopazXModule;
  typ: TTopazXType;
  grec: TTopazXTypeRecord;
  fvar: TTopazXFunction;
  fov: TTopazXFunctionOverload;
  fproto: TTopazFunctionPrototype;

  procedure AddHandleType; inline;
  begin
    typ := {$ifdef Windows}TTopazXTypeNatural{$else}TTopazXTypeInteger{$endif}.Create({$ifdef CPU64}tnsLong{$else}tnsNormal{$endif});
    typ.CustomName := 'HANDLE';
    sysm.AddType(typ);
  end;

  procedure AddUUIDType; inline;
  begin
    grec := TTopazXTypeRecord.Create('UUID', True);
    grec.AddField(TTopazXTypeRecordField.Create(Hash('RAW'), vm.GlobalTypes[TopazInbuiltBasicHashes[okByte]],
      16));
    grec.AddField(TTopazXTypeRecordField.Create(Hash('DATA'), [
      TTopazXTypeRecordField.Create(Hash('DATA1'), vm.GlobalTypes[TopazInbuiltBasicHashes[okLongWord]]),
      TTopazXTypeRecordField.Create(Hash('DATA2'), vm.GlobalTypes[TopazInbuiltBasicHashes[okWord]]),
      TTopazXTypeRecordField.Create(Hash('DATA3'), vm.GlobalTypes[TopazInbuiltBasicHashes[okWord]]),
      TTopazXTypeRecordField.Create(Hash('DATA4'), vm.GlobalTypes[TopazInbuiltBasicHashes[okByte]], 8)
    ], False));
    grec.AddField(TTopazXTypeRecordField.Create(Hash('RFC4122'), [
      TTopazXTypeRecordField.Create(Hash('TIME_LOW'), vm.GlobalTypes[TopazInbuiltBasicHashes[okLongWord]]),
      TTopazXTypeRecordField.Create(Hash('TIME_MID'), vm.GlobalTypes[TopazInbuiltBasicHashes[okWord]]),
      TTopazXTypeRecordField.Create(Hash('TIME_HI_AND_VERSION'), vm.GlobalTypes[
      TopazInbuiltBasicHashes[okWord]]), TTopazXTypeRecordField.Create(Hash('CLOCK_SEQ_HI_AND_RESERVED'),
      vm.GlobalTypes[TopazInbuiltBasicHashes[okByte]]), TTopazXTypeRecordField.Create(Hash('CLOCK_SEQ_LOW'),
      vm.GlobalTypes[TopazInbuiltBasicHashes[okByte]]), TTopazXTypeRecordField.Create(Hash('NODE'),
      vm.GlobalTypes[TopazInbuiltBasicHashes[okByte]], 6)
    ], False));
    sysm.AddType(grec);
  end;

  procedure AddThreadFuncs; inline;
  begin
    fvar := TTopazXFunction.Create('DEFER');
    fov := TTopazXFunctionInbuiltOverload.Create(@XDefer);
    fproto := Default(TTopazFunctionPrototype);
    fproto.Flags := [fpfInbuilt];
    fov.Prototype := fproto;
    fvar.Overloads.Add(fov);
    sysm.AddVariable(fvar);

    fvar := TTopazXFunction.Create('TICKS');
    fov := TTopazXFunctionInbuiltOverload.Create(@XTicks);
    fproto.ReturnXType := vm.GlobalTypes[TopazInbuiltBasicHashes[{$ifdef CPU64}okQWord{$else}okLongWord{$endif}]];
    fov.Prototype := fproto;
    fvar.Overloads.Add(fov);
    sysm.AddVariable(fvar);

    fvar := TTopazXFunction.Create('SLEEP');
    fov := TTopazXFunctionInbuiltOverload.Create(@XSleep);
    fproto.ReturnXType := nil;
    fproto.AddParam('DURATION', TTopazFunctionPrototypeParamProperty.Create(
      vm.GlobalTypes[TopazInbuiltBasicHashes[okLongWord]], prfConst));
    fov.Prototype := fproto;
    fvar.Overloads.Add(fov);
    sysm.AddVariable(fvar);
  end;

  procedure AddTimeFuncs; inline;
  begin
    fproto := Default(TTopazFunctionPrototype);
    fproto.Flags := [fpfInbuilt];

    fvar := TTopazXFunction.Create('RESETMONOTIMER');
    fov := TTopazXFunctionInbuiltOverload.Create(@XResetMonoTimer);
    fov.Prototype := fproto;
    fvar.Overloads.Add(fov);
    sysm.AddVariable(fvar);

    fvar := TTopazXFunction.Create('MONOTIME');
    fov := TTopazXFunctionInbuiltOverload.Create(@XMonoTime);
    fproto.ReturnXType := vm.GlobalTypes[TopazInbuiltBasicHashes[okInt64]];
    fov.Prototype := fproto;
    fvar.Overloads.Add(fov);
    sysm.AddVariable(fvar);

    fvar := TTopazXFunction.Create('CHECKMONOTIMER');
    fov := TTopazXFunctionInbuiltOverload.Create(@XCheckMonoTimer);
    fov.Prototype := fproto;
    fvar.Overloads.Add(fov);
    sysm.AddVariable(fvar);
  end;

begin
  sysm := vm.Modules[Hash('SYSTEM')];

  AddHandleType;
  AddUUIDType;

  AddThreadFuncs;
  AddTimeFuncs;
end;
