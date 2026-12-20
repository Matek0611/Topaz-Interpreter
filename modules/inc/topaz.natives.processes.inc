{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type

  { TProcessEnvironmentEntry }

  TProcessEnvironmentEntry = record
    Name, Value: UnicodeString;
  end;

  { TProcessEnvironmentEntries }

  TProcessEnvironmentEntries = array of TProcessEnvironmentEntry;

  { TProcessUnicodeArray }

  TProcessUnicodeArray = array of UnicodeString;

  { TProcessComponentData }

  TProcessComponentData = class(TTopazXObjectTypData)
  public
    Current, Closed, Started, Finished: Boolean;
    Entries: TProcessEnvironmentEntries;
    Executable, Directory: UnicodeString;
    Arguments: TProcessUnicodeArray;
    Proc: TProcess;
    OutputBytes, ErrorBytes: RawByteString;
    ExitCode: Int64;
    destructor Destroy; override;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TProcessComponentType }

  TProcessComponentType = class(TTopazXTypeComponent)
  private
    FGetter, FSetter: TTopazXFunctionOverload;
  public
    constructor Create(AVM: TTopazXVirtualMachine; const AName: UnicodeString); reintroduce;
    destructor Destroy; override;
    procedure Setup; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function DefaultValue: TTopazXObject; override;
    function GetPropertyIndexer(ABase: TTopazXObject; AGetter: Boolean): TTopazXFunctionOverload; override;
  end;

{$ifdef Unix}
function ProcessUnsetEnv(AName: PChar): cint; cdecl; external 'c' name 'unsetenv';
{$endif}

procedure ProcessCloseData(AData: TProcessComponentData);
begin
  if Assigned(AData.Proc) then begin
    if AData.Proc.Running then begin
      if not AData.Proc.Terminate(1) then
        raise EInvalidOperation.Create(TopazMessage(tmUnableToTerminateProcess));
      AData.Proc.WaitOnExit;
    end;
    FreeAndNil(AData.Proc);
  end;
  AData.Closed := True;
end;

{ TProcessComponentData }

destructor TProcessComponentData.Destroy;
begin
  try
    ProcessCloseData(Self);
  except
    FreeAndNil(Proc);
  end;
  inherited Destroy;
end;

function TProcessComponentData.Clone(ANewHost: TTopazXObject): TTopazXObjectTypData;
var
  D: TProcessComponentData;
begin
  if Assigned(Proc) then
    raise EInvalidOperation.Create(TopazMessage(tmAStartedProcessCannotBeCloned));
  D := TProcessComponentData.Create(ANewHost);
  D.Current := Current;
  D.Closed := Closed;
  D.Started := Started;
  D.Finished := Finished;
  D.Entries := Copy(Entries, 0, Length(Entries));
  D.Executable := Executable;
  D.Directory := Directory;
  D.Arguments := Copy(Arguments, 0, Length(Arguments));
  D.OutputBytes := OutputBytes;
  D.ErrorBytes := ErrorBytes;
  D.ExitCode := ExitCode;
  Result := D;
end;

function ProcessEnvironmentIndex(const AEntries: TProcessEnvironmentEntries;
  const AName: UnicodeString): SizeInt;
begin
  for Result := 0 to High(AEntries) do
    {$ifdef Windows}
    if TopazUpperCase(AEntries[Result].Name) = TopazUpperCase(AName) then
      exit;
    {$else}
    if AEntries[Result].Name = AName then
      exit;
    {$endif}
  Result := -1;
end;

procedure ProcessEnvironmentPut(var AEntries: TProcessEnvironmentEntries;
  const AName, AValue: UnicodeString);
var I: SizeInt;
begin
  I := ProcessEnvironmentIndex(AEntries, AName);
  if I < 0 then begin
    I := Length(AEntries);
    SetLength(AEntries, I + 1);
  end;
  AEntries[I].Name := AName;
  AEntries[I].Value := AValue;
end;

function ProcessHostEnvironment: TProcessEnvironmentEntries;
var
  Entry, Name: UnicodeString;
  I, P: SizeInt;
  {$ifdef Windows}
  Block, Cursor: PWideChar;
  {$endif}
begin
  Result := nil;
  {$ifdef Windows}
  Block := GetEnvironmentStringsW;
  if Block = nil then
    raise EInvalidOperation.Create(TopazMessage(tmUnableToEnumerateEnvironment));
  try
    Cursor := Block;
    while Cursor^ <> #0 do begin
      Entry := UnicodeString(Cursor);
      Inc(Cursor, Length(Entry) + 1);
      P := Pos('=', Entry);
      if P <= 1 then
        continue;
      Name := Copy(Entry, 1, P - 1);
      ProcessEnvironmentPut(Result, Name, Copy(Entry, P + 1, MaxInt));
    end;
  finally
    FreeEnvironmentStringsW(Block);
  end;
  {$else}
  for I := 1 to GetEnvironmentVariableCount do begin
    Entry := TopazUTF8Decode(GetEnvironmentString(I));
    P := Pos('=', Entry);
    if P <= 1 then
      continue;
    Name := Copy(Entry, 1, P - 1);
    ProcessEnvironmentPut(Result, Name, Copy(Entry, P + 1, MaxInt));
  end;
  {$endif}
end;

function ProcessEntries(AData: TProcessComponentData): TProcessEnvironmentEntries;
begin
  if AData.Current then
    Result := ProcessHostEnvironment
  else
    Result := Copy(AData.Entries, 0, Length(AData.Entries));
end;

procedure ProcessValidateName(AVM: TTopazVirtualMachineBase; const AName: UnicodeString);
begin
  if (AName = '') or (Pos('=', AName) > 0) or (Pos(#0, AName) > 0) then
    RaiseAssertionFailure(AVM, TopazMessage(tmEnvironmentNameIsInvalid));
end;

function ProcessEnvironmentCurrent(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  TProcessComponentData(AArguments[0].TypData).Current := True;
  AResult := AArguments[0];
  Result := True;
end;

function ProcessEnvironmentSnapshot(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := TTopazXObject.New(TTopazXVirtualMachine(AVM), AArguments[0].Typ);
  TProcessComponentData(AResult.TypData).Entries := ProcessEntries(
    TProcessComponentData(AArguments[0].TypData));
  Result := True;
end;

function ProcessEnvironmentGet(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  E: TProcessEnvironmentEntries;
  Name: UnicodeString;
  I: SizeInt;
begin
  Name := TextArg(AArguments, 1);
  ProcessValidateName(AVM, Name);
  E := ProcessEntries(TProcessComponentData(AArguments[0].TypData));
  I := ProcessEnvironmentIndex(E, Name);
  if I < 0 then
    RaiseAssertionFailure(AVM, TopazMessage(tmEnvironmentVariableIsMissing, [Name]));
  AResult := SysStr(AVM, E[I].Value);
  Result := True;
end;

function ProcessEnvironmentSet(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  D: TProcessComponentData;
  Name, Value: UnicodeString;
  {$ifdef Unix}
  N, V: UTF8String;
  {$endif}
begin
  D := TProcessComponentData(AArguments[0].TypData);
  Name := TextArg(AArguments, 1);
  Value := TextArg(AArguments, 2);
  ProcessValidateName(AVM, Name);
  if Pos(#0, Value) > 0 then
    RaiseAssertionFailure(AVM, TopazMessage(tmEnvironmentValueContainsNUL));
  if D.Current then begin
    {$ifdef Windows}
    if not SetEnvironmentVariableW(PWideChar(Name), PWideChar(Value)) then
      RaiseAssertionFailure(AVM, TopazMessage(tmUnableToSetEnvironmentVariable));
    {$else}
    N := UTF8Encode(Name);
    V := UTF8Encode(Value);
    if fpSetEnv(PChar(N), PChar(V), 1) <> 0 then
      RaiseAssertionFailure(AVM, TopazMessage(tmUnableToSetEnvironmentVariable));
    {$endif}
  end else
    ProcessEnvironmentPut(D.Entries, Name, Value);
  Result := True;
end;

function ProcessEnvironmentContains(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Name: UnicodeString;
begin
  Name := TextArg(AArguments, 1);
  ProcessValidateName(AVM, Name);
  AResult := SysBool(AVM, ProcessEnvironmentIndex(ProcessEntries(TProcessComponentData(
    AArguments[0].TypData)), Name) >= 0);
  Result := True;
end;

function ProcessEnvironmentRemove(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  D: TProcessComponentData;
  Name: UnicodeString;
  I, J: SizeInt;
  {$ifdef Unix} N: UTF8String; {$endif}
begin
  D := TProcessComponentData(AArguments[0].TypData);
  Name := TextArg(AArguments, 1);
  ProcessValidateName(AVM, Name);
  I := ProcessEnvironmentIndex(ProcessEntries(D), Name);
  if I >= 0 then begin
    if D.Current then begin
      {$ifdef Windows}
      if not SetEnvironmentVariableW(PWideChar(Name), nil) then
        RaiseAssertionFailure(AVM, TopazMessage(tmUnableToRemoveEnvironmentVariable));
      {$else}
      N := UTF8Encode(Name);
      if ProcessUnsetEnv(PChar(N)) <> 0 then
        RaiseAssertionFailure(AVM, TopazMessage(tmUnableToRemoveEnvironmentVariable));
      {$endif}
    end else begin
      for J := I to High(D.Entries) - 1 do
        D.Entries[J] := D.Entries[J + 1];
      SetLength(D.Entries, Length(D.Entries) - 1);
    end;
  end;
  AResult := SysBool(AVM, I >= 0);
  Result := True;
end;

function ProcessEnvironmentKeys(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var E: TProcessEnvironmentEntries; Keys: TProcessUnicodeArray; I: SizeInt;
begin
  E := ProcessEntries(TProcessComponentData(AArguments[0].TypData));
  SetLength(Keys, Length(E));
  for I := 0 to High(E) do
    Keys[I] := E[I].Name;
  AResult := SysStringArray(AVM, Keys);
  Result := True;
end;

function ProcessCreate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var D: TProcessComponentData;
begin
  D := TProcessComponentData(AArguments[0].TypData);
  D.Executable := TextArg(AArguments, 1);
  D.Entries := ProcessHostEnvironment;
  AResult := AArguments[0];
  Result := True;
end;

procedure ProcessRequireConfig(AVM: TTopazVirtualMachineBase; D: TProcessComponentData);
begin
  if D.Closed or D.Started then
    RaiseAssertionFailure(AVM, TopazMessage(tmProcessIsClosedOrAlreadyStarted));
end;

function ProcessSetEnvironment(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var D: TProcessComponentData;
begin
  D := TProcessComponentData(AArguments[0].TypData);
  ProcessRequireConfig(AVM, D);
  D.Entries := ProcessEntries(TProcessComponentData(AArguments[1].TypData));
  Result := True;
end;

function ProcessGetEnvironment(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var VM: TTopazXVirtualMachine;
begin
  VM := TTopazXVirtualMachine(AVM);
  AResult := TTopazXObject.New(VM, VM.Modules[Hash('CORE.OS')].Types[Hash('ENVIRONMENT')]);
  TProcessComponentData(AResult.TypData).Entries := Copy(TProcessComponentData(AArguments[0].TypData).Entries,
    0, Length(TProcessComponentData(AArguments[0].TypData).Entries));
  Result := True;
end;

function ProcessSetArguments(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var D: TProcessComponentData; S: TStringArray; I: SizeInt;
begin
  D := TProcessComponentData(AArguments[0].TypData);
  ProcessRequireConfig(AVM, D);
  S := SysStrings(AArguments[1]);
  SetLength(D.Arguments, Length(S));
  for I := 0 to High(S) do begin
    D.Arguments[I] := TopazUTF8Decode(S[I]);
    if Pos(#0, D.Arguments[I]) > 0 then
      RaiseAssertionFailure(AVM, TopazMessage(tmProcessArgumentContainsNUL));
  end;
  Result := True;
end;

function ProcessGetArguments(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SysStringArray(AVM, TProcessComponentData(AArguments[0].TypData).Arguments);
  Result := True;
end;

function ProcessSetDirectory(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var D: TProcessComponentData; S: UnicodeString;
begin
  D := TProcessComponentData(AArguments[0].TypData);
  ProcessRequireConfig(AVM, D);
  S := TextArg(AArguments, 1);
  if Pos(#0, S) > 0 then
    RaiseAssertionFailure(AVM, TopazMessage(tmWorkingDirectoryContainsNUL));
  D.Directory := S;
  Result := True;
end;

function ProcessGetDirectory(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SysStr(AVM, TProcessComponentData(AArguments[0].TypData).Directory);
  Result := True;
end;

function ProcessStart(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var D: TProcessComponentData; I: SizeInt;
begin
  D := TProcessComponentData(AArguments[0].TypData);
  ProcessRequireConfig(AVM, D);
  if (D.Executable = '') or (Pos(#0, D.Executable) > 0) then
    RaiseAssertionFailure(AVM, TopazMessage(tmProcessExecutableIsInvalid));
  D.Proc := TProcess.Create(nil);
  try
    D.Proc.Executable := UTF8Encode(D.Executable);
    D.Proc.CurrentDirectory := UTF8Encode(D.Directory);
    for I := 0 to High(D.Arguments) do
      D.Proc.Parameters.Add(UTF8Encode(D.Arguments[I]));
    for I := 0 to High(D.Entries) do
      D.Proc.Environment.Add(UTF8Encode(D.Entries[I].Name + '=' + D.Entries[I].Value));
    if Length(D.Entries) = 0 then
      D.Proc.Environment.Add('');
    D.Proc.Options := [poUsePipes, poNoConsole];
    D.Proc.ShowWindow := swoHIDE;
    D.Proc.Execute;
    D.Proc.CloseInput;
    D.Started := True;
  except
    on E: Exception do begin
      FreeAndNil(D.Proc);
      RaiseAssertionFailure(AVM, 
          TopazMessage(tmUnableToStartProcess, [UnicodeString(E.Message)]));
    end;
  end;
  Result := True;
end;

procedure ProcessDrain(D: TProcessComponentData);
var Buffer: array[0..8191] of Byte; N: LongInt; Chunk: RawByteString;
begin
  while D.Proc.Output.NumBytesAvailable > 0 do begin
    N := D.Proc.Output.Read(Buffer, Min(SizeOf(Buffer), D.Proc.Output.NumBytesAvailable));
    if N <= 0 then
      break;
    SetString(Chunk, PAnsiChar(@Buffer[0]), N);
    D.OutputBytes := D.OutputBytes + Chunk;
  end;
  while D.Proc.Stderr.NumBytesAvailable > 0 do begin
    N := D.Proc.Stderr.Read(Buffer, Min(SizeOf(Buffer), D.Proc.Stderr.NumBytesAvailable));
    if N <= 0 then
      break;
    SetString(Chunk, PAnsiChar(@Buffer[0]), N);
    D.ErrorBytes := D.ErrorBytes + Chunk;
  end;
end;

function ProcessWait(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var D, R: TProcessComponentData; VM: TTopazXVirtualMachine;
begin
  D := TProcessComponentData(AArguments[0].TypData);
  if D.Closed or not D.Started then
    RaiseAssertionFailure(AVM, TopazMessage(tmProcessIsNotRunningOrHasBeen));
  if not D.Finished then begin
    try
      while D.Proc.Running do begin
        ProcessDrain(D);
        Sleep(1);
      end;
      ProcessDrain(D);
      D.Proc.WaitOnExit;
      D.ExitCode := D.Proc.ExitStatus;
      D.Finished := True;
    except
      on E: Exception do
        RaiseAssertionFailure(AVM, 
            TopazMessage(tmUnableToWaitForProcess, [UnicodeString(E.Message)]));
    end;
  end;
  VM := TTopazXVirtualMachine(AVM);
  AResult := TTopazXObject.New(VM, VM.Modules[Hash('CORE.OS')].Types[Hash('PROCESSRESULT')]);
  R := TProcessComponentData(AResult.TypData);
  R.Finished := True;
  R.ExitCode := D.ExitCode;
  R.OutputBytes := D.OutputBytes;
  R.ErrorBytes := D.ErrorBytes;
  Result := True;
end;

function ProcessIsRunning(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var D: TProcessComponentData;
begin
  D := TProcessComponentData(AArguments[0].TypData);
  if D.Closed then
    RaiseAssertionFailure(AVM, TopazMessage(tmProcessIsClosed));
  if Assigned(D.Proc) and not D.Finished then
    ProcessDrain(D);
  AResult := SysBool(AVM, Assigned(D.Proc) and not D.Finished and D.Proc.Running);
  Result := True;
end;

function ProcessClose(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  try
    ProcessCloseData(TProcessComponentData(AArguments[0].TypData));
  except
    on E: Exception do
      RaiseAssertionFailure(AVM, 
          TopazMessage(tmUnableToCloseProcess, [UnicodeString(E.Message)]));
  end;
  Result := True;
end;

function ProcessResultExitCode(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var D: TProcessComponentData;
begin
  D := TProcessComponentData(AArguments[0].TypData);
  if not D.Finished then
    RaiseAssertionFailure(AVM, TopazMessage(tmProcessResultIsUninitialized));
  AResult := SysInt(AVM, D.ExitCode);
  Result := True;
end;

function ProcessResultOutput(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var D: TProcessComponentData;
begin
  D := TProcessComponentData(AArguments[0].TypData);
  if not D.Finished then
    RaiseAssertionFailure(AVM, TopazMessage(tmProcessResultIsUninitialized));
  AResult := SysStr(AVM, TopazUTF8Decode(D.OutputBytes));
  Result := True;
end;

function ProcessResultError(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var D: TProcessComponentData;
begin
  D := TProcessComponentData(AArguments[0].TypData);
  if not D.Finished then
    RaiseAssertionFailure(AVM, TopazMessage(tmProcessResultIsUninitialized));
  AResult := SysStr(AVM, TopazUTF8Decode(D.ErrorBytes));
  Result := True;
end;

{ TProcessComponentType }

constructor TProcessComponentType.Create(AVM: TTopazXVirtualMachine; const AName: UnicodeString);
begin
  inherited Create;
  FVM := AVM;
  FCustomName := TopazUpperCase(AName);
  SourceName := AName;
end;

destructor TProcessComponentType.Destroy;
begin
  FGetter.Free;
  FSetter.Free;
  inherited Destroy;
end;

procedure TProcessComponentType.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);
  AObject.TypData := TProcessComponentData.Create(AObject);
end;

procedure TProcessComponentType.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;
  inherited FinalizeObject(AObject);
end;

function TProcessComponentType.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

function TProcessComponentType.GetPropertyIndexer(ABase: TTopazXObject; AGetter: Boolean):
  TTopazXFunctionOverload;
begin
  if AGetter then
    Result := FGetter
  else
    Result := FSetter;
end;

procedure TProcessComponentType.Setup;
var
  S, B, I, A, E, R: TTopazXType;
  Proto: TTopazFunctionPrototype;
begin
  inherited Setup;
  S := VM.BasicTypeByKind(okUnicodeString);
  B := VM.BasicTypeByKind(okBoolean);
  I := VM.BasicTypeByKind(okInt64);
  A := TTopazXType(VM.GetGlobalType(Hash('ARRAY(UNICODESTRING)')));
  E := VM.Modules[Hash('CORE.OS')].Types[Hash('ENVIRONMENT')];
  R := VM.Modules[Hash('CORE.OS')].Types[Hash('PROCESSRESULT')];
  if SourceName = 'Environment' then begin
    NativeMethod(Self, 'Current', @ProcessEnvironmentCurrent, Self, [], [], 0, True);
    NativeMethod(Self, 'Snapshot', @ProcessEnvironmentSnapshot, Self, [], []);
    NativeMethod(Self, 'Contains', @ProcessEnvironmentContains, B, ['Name'], [S]);
    NativeMethod(Self, 'Remove', @ProcessEnvironmentRemove, B, ['Name'], [S]);
    NativeMethod(Self, 'Keys', @ProcessEnvironmentKeys, A, [], []);
    Proto := Default(TTopazFunctionPrototype);
    Proto.Flags := [fpfInbuilt, fpfMethod];
    Proto.ReturnXType := S;
    Proto.AddParam('INDEX', TTopazFunctionPrototypeParamProperty.Create(S, prfConst));
    Proto.UpdateHash;
    FGetter := TTopazXFunctionInbuiltOverload.Create(@ProcessEnvironmentGet, 'Environment[Index]');
    FGetter.Prototype := Proto;
    Proto.ReturnXType := nil;
    Proto.AddParam('VALUE', TTopazFunctionPrototypeParamProperty.Create(S, prfConst));
    Proto.UpdateHash;
    FSetter := TTopazXFunctionInbuiltOverload.Create(@ProcessEnvironmentSet, 'Environment[Index, Value]');
    FSetter.Prototype := Proto;
  end else if SourceName = 'Process' then begin
    NativeMethod(Self, 'Create', @ProcessCreate, Self, ['Executable'], [S], 0, True);
    NativeProperty(VM, Self, 'Environment', E, @ProcessGetEnvironment, @ProcessSetEnvironment);
    NativeProperty(VM, Self, 'Arguments', A, @ProcessGetArguments, @ProcessSetArguments);
    NativeProperty(VM, Self, 'WorkingDirectory', S, @ProcessGetDirectory, @ProcessSetDirectory);
    NativeProperty(VM, Self, 'Running', B, @ProcessIsRunning, nil);
    NativeMethod(Self, 'Start', @ProcessStart, nil, [], []);
    NativeMethod(Self, 'Wait', @ProcessWait, R, [], []);
    NativeMethod(Self, 'Close', @ProcessClose, nil, [], []);
  end else begin
    NativeProperty(VM, Self, 'ExitCode', I, @ProcessResultExitCode, nil);
    NativeProperty(VM, Self, 'Output', S, @ProcessResultOutput, nil);
    NativeProperty(VM, Self, 'ErrorOutput', S, @ProcessResultError, nil);
  end;
end;

procedure RegisterProcessComponents(AVM: TTopazVirtualMachineBase);
const Names: array[0..2] of UnicodeString = ('Environment', 'Process', 'ProcessResult');
var VM: TTopazXVirtualMachine; M: TTopazXModule; Types: array[0..2] of TProcessComponentType; I: SizeInt;
begin
  VM := TTopazXVirtualMachine(AVM);
  M := VM.Modules[Hash('CORE.OS')];
  for I := Low(Names) to High(Names) do begin
    Types[I] := TProcessComponentType.Create(VM, Names[I]);
    M.AddType(Types[I]);
  end;
  for I := Low(Types) to High(Types) do
    Types[I].Setup;
end;
