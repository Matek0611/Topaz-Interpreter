{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type

  { TTopazNativeStreamData }

  TTopazNativeStreamData = class(TTopazXObjectTypData)
  public
    Handle: TTopazStreamHandle;
    destructor Destroy; override;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TTopazNativeTextData }

  TTopazNativeTextData = class(TTopazXObjectTypData)
  public
    Handle: TTopazStreamHandle;
    LeaveOpen: Boolean;
    destructor Destroy; override;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TTopazNativeDialectData }

  TTopazNativeDialectData = class(TTopazXObjectTypData)
  public
    Delimiter, Quote, Escape: System.WideChar;
    NewLine: UnicodeString;
    HasHeader: Boolean;
    MaxFieldLength, MaxRecordLength: SizeInt;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TTopazNativeCsvReaderData }

  TTopazNativeCsvReaderData = class(TTopazXObjectTypData)
  public
    Handle: TTopazStreamHandle;
    LeaveOpen: Boolean;
    Delimiter, Quote, Escape: System.WideChar;
    NewLine: UnicodeString;
    MaxFieldLength, MaxRecordLength: SizeInt;
    Parser: TTopazCsvReader;
    RowNumber: Int64;
    Header: TTopazCsvFields;
    Current: TTopazCsvFields;
    HasRow: Boolean;
    destructor Destroy; override;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TTopazNativeCsvWriterData }

  TTopazNativeCsvWriterData = class(TTopazXObjectTypData)
  public
    Handle: TTopazStreamHandle;
    LeaveOpen: Boolean;
    Delimiter, Quote, Escape: System.WideChar;
    NewLine: UnicodeString;
    MaxFieldLength, MaxRecordLength: SizeInt;
    Writer: TTopazCsvWriter;
    destructor Destroy; override;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TTopazNativeRowData }

  TTopazNativeRowData = class(TTopazXObjectTypData)
  public
    Fields: TTopazCsvFields;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TTopazXTypeNativeMemoryStream }

  TTopazXTypeNativeMemoryStream = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;
    procedure Setup; override;
    function DefaultValue: TTopazXObject; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
  end;

  { TTopazXTypeNativeFileStream }

  TTopazXTypeNativeFileStream = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;
    procedure Setup; override;
    function DefaultValue: TTopazXObject; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
  end;

  { TTopazXTypeNativeTextReader }

  TTopazXTypeNativeTextReader = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;
    procedure Setup; override;
    function DefaultValue: TTopazXObject; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
  end;

  { TTopazXTypeNativeTextWriter }

  TTopazXTypeNativeTextWriter = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;
    procedure Setup; override;
    function DefaultValue: TTopazXObject; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
  end;

  { TTopazXTypeNativeCsv }

  TTopazXTypeNativeCsv = class(TTopazXTypeComponent)
  private
    FGetter: TTopazXFunctionOverload;
  public
    constructor Create(AVM: TTopazXVirtualMachine;
      const AName: UnicodeString); reintroduce;
    destructor Destroy; override;
    procedure Setup; override;
    function DefaultValue: TTopazXObject; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function GetPropertyIndexer(ABase: TTopazXObject;
      AGetter: Boolean): TTopazXFunctionOverload; override;
  end;

function StreamMemory_New(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;
function StreamMemory_FromText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;
function StreamMemory_ToText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;
function Stream_OpenFile(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;
function Stream_Close(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;
function Stream_ReadText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;
function Stream_WriteText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;
function Stream_GetLength(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;
function Stream_GetPosition(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;
function Stream_SetPosition(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;
function Stream_Flush(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;
function TextReader_New(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;
function TextReaderLines(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;
function TextReader_ReadLine(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;
function TextReader_ReadAll(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;
function TextWriter_New(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;
function Stream_ReadBytes(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;
function Stream_WriteBytes(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;
function Stream_EndOfStream(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;

{ TTopazNativeStreamData }

destructor TTopazNativeStreamData.Destroy;
begin
  if Assigned(Handle) then
    Handle.ReleaseReference;
  inherited Destroy;
end;

function TTopazNativeStreamData.Clone(
  ANewHost: TTopazXObject): TTopazXObjectTypData;
var
  Data: TTopazNativeStreamData;
begin
  Data := TTopazNativeStreamData.Create(ANewHost);
  Data.Handle := Handle;
  if Assigned(Data.Handle) then
    Data.Handle.AddReference;
  Result := Data;
end;

{ TTopazNativeTextData }

destructor TTopazNativeTextData.Destroy;
begin
  if Assigned(Handle) then begin
    if not LeaveOpen then
      Handle.Close;
    Handle.ReleaseReference;
  end;
  inherited Destroy;
end;

function TTopazNativeTextData.Clone(
  ANewHost: TTopazXObject): TTopazXObjectTypData;
var
  Data: TTopazNativeTextData;
begin
  Data := TTopazNativeTextData.Create(ANewHost);
  Data.Handle := Handle;
  Data.LeaveOpen := True;
  if Assigned(Data.Handle) then
    Data.Handle.AddReference;
  Result := Data;
end;

{ TTopazNativeDialectData }

function TTopazNativeDialectData.Clone(
  ANewHost: TTopazXObject): TTopazXObjectTypData;
var
  Data: TTopazNativeDialectData;
begin
  Data := TTopazNativeDialectData.Create(ANewHost);
  Data.Delimiter := Delimiter;
  Data.Quote := Quote;
  Data.Escape := Escape;
  Data.NewLine := NewLine;
  Data.HasHeader := HasHeader;
  Data.MaxFieldLength := MaxFieldLength;
  Data.MaxRecordLength := MaxRecordLength;
  Result := Data;
end;

{ TTopazNativeCsvReaderData }

destructor TTopazNativeCsvReaderData.Destroy;
begin
  FreeAndNil(Parser);
  if Assigned(Handle) then begin
    if not LeaveOpen then
      Handle.Close;
    Handle.ReleaseReference;
  end;
  inherited Destroy;
end;

function TTopazNativeCsvReaderData.Clone(
  ANewHost: TTopazXObject): TTopazXObjectTypData;
var
  Data: TTopazNativeCsvReaderData;
  Dialect: TTopazCsvDialect;
begin
  Data := TTopazNativeCsvReaderData.Create(ANewHost);
  Data.Handle := Handle;
  Data.LeaveOpen := True;
  Data.Delimiter := Delimiter;
  Data.Quote := Quote;
  Data.Escape := Escape;
  Data.NewLine := NewLine;
  Data.MaxFieldLength := MaxFieldLength;
  Data.MaxRecordLength := MaxRecordLength;
  Data.RowNumber := RowNumber;
  Data.Header := Copy(Header, 0, Length(Header));
  Data.Current := Copy(Current, 0, Length(Current));
  Data.HasRow := HasRow;
  if Assigned(Data.Handle) then begin
    Data.Handle.AddReference;
    Dialect := TTopazCsvDialect.Standard;
    Dialect.Delimiter := AnsiChar(Data.Delimiter);
    Dialect.Quote := AnsiChar(Data.Quote);
    Dialect.Escape := AnsiChar(Data.Escape);
    Dialect.NewLine := UTF8Encode(Data.NewLine);
    Dialect.MaxFieldLength := Data.MaxFieldLength;
    Dialect.MaxRecordLength := Data.MaxRecordLength;
    Data.Parser := TTopazCsvReader.Create(Data.Handle, Dialect);
  end;
  Result := Data;
end;

{ TTopazNativeCsvWriterData }

destructor TTopazNativeCsvWriterData.Destroy;
begin
  FreeAndNil(Writer);
  if Assigned(Handle) then begin
    if not LeaveOpen then
      Handle.Close;
    Handle.ReleaseReference;
  end;
  inherited Destroy;
end;

function TTopazNativeCsvWriterData.Clone(
  ANewHost: TTopazXObject): TTopazXObjectTypData;
var
  Data: TTopazNativeCsvWriterData;
  Dialect: TTopazCsvDialect;
begin
  Data := TTopazNativeCsvWriterData.Create(ANewHost);
  Data.Handle := Handle;
  Data.LeaveOpen := True;
  Data.Delimiter := Delimiter;
  Data.Quote := Quote;
  Data.Escape := Escape;
  Data.NewLine := NewLine;
  Data.MaxFieldLength := MaxFieldLength;
  Data.MaxRecordLength := MaxRecordLength;
  if Assigned(Data.Handle) then begin
    Data.Handle.AddReference;
    Dialect := TTopazCsvDialect.Standard;
    Dialect.Delimiter := AnsiChar(Data.Delimiter);
    Dialect.Quote := AnsiChar(Data.Quote);
    Dialect.Escape := AnsiChar(Data.Escape);
    Dialect.NewLine := UTF8Encode(Data.NewLine);
    Dialect.MaxFieldLength := Data.MaxFieldLength;
    Dialect.MaxRecordLength := Data.MaxRecordLength;
    Data.Writer := TTopazCsvWriter.Create(Data.Handle, Dialect);
  end;
  Result := Data;
end;

{ TTopazNativeRowData }

function TTopazNativeRowData.Clone(ANewHost: TTopazXObject): TTopazXObjectTypData;
var
  Data: TTopazNativeRowData;
begin
  Data := TTopazNativeRowData.Create(ANewHost);
  Data.Fields := Copy(Fields, 0, Length(Fields));
  Result := Data;
end;

{ TTopazXTypeNativeMemoryStream }

constructor TTopazXTypeNativeMemoryStream.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;
  FVM := AVM;
  FCustomName := 'MEMORYSTREAM';
  FSourceName := 'MemoryStream';
end;

procedure TTopazXTypeNativeMemoryStream.Setup;
var
  S, I: TTopazXType;
begin
  inherited Setup;
  S := VM.BasicTypeByKind(okUnicodeString);
  I := VM.BasicTypeByKind(okInt64);
  NativeMethod(Self, 'New', @StreamMemory_New, Self, [], [], 0, True);
  NativeMethod(Self, 'FromText', @StreamMemory_FromText, Self, ['Text'], [S], 0, True);
  NativeMethod(Self, 'ToText', @StreamMemory_ToText, S, [], []);
  NativeMethod(Self, 'ReadText', @Stream_ReadText, S, [], []);
  NativeMethod(Self, 'ReadText', @Stream_ReadText, S, ['Count'], [I]);
  NativeMethod(Self, 'WriteText', @Stream_WriteText, I, ['Text'], [S]);
  NativeMethod(Self, 'Read', @Stream_ReadBytes,
    TTopazXType(VM.GetGlobalType(Hash('BYTES'))), ['Count'], [I]);
  NativeMethod(Self, 'Write', @Stream_WriteBytes, I, ['Bytes'],
    [TTopazXType(VM.GetGlobalType(Hash('BYTES')))]);
  NativeMethod(Self, 'Seek', @Stream_SetPosition, I, ['Position'], [I]);
  NativeMethod(Self, 'Flush', @Stream_Flush, nil, [], []);
  NativeMethod(Self, 'Close', @Stream_Close, nil, [], []);
  NativeProperty(VM, Self, 'Length', I, @Stream_GetLength, nil);
  NativeProperty(VM, Self, 'Position', I, @Stream_GetPosition, nil);
end;

function TTopazXTypeNativeMemoryStream.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

procedure TTopazXTypeNativeMemoryStream.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);
  AObject.TypData := TTopazNativeStreamData.Create(AObject);
end;

procedure TTopazXTypeNativeMemoryStream.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;
  inherited FinalizeObject(AObject);
end;

{ TTopazXTypeNativeFileStream }

constructor TTopazXTypeNativeFileStream.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;
  FVM := AVM;
  FCustomName := 'FILESTREAM';
  FSourceName := 'FileStream';
end;

procedure TTopazXTypeNativeFileStream.Setup;
var
  S, I: TTopazXType;
begin
  inherited Setup;
  S := VM.BasicTypeByKind(okUnicodeString);
  I := VM.BasicTypeByKind(okInt64);
  NativeMethod(Self, 'New', @Stream_OpenFile, Self, ['Path', 'Mode'], [S, S], 1, True);
  NativeMethod(Self, 'ReadText', @Stream_ReadText, S, [], []);
  NativeMethod(Self, 'ReadText', @Stream_ReadText, S, ['Count'], [I]);
  NativeMethod(Self, 'WriteText', @Stream_WriteText, I, ['Text'], [S]);
  NativeMethod(Self, 'Read', @Stream_ReadBytes,
    TTopazXType(VM.GetGlobalType(Hash('BYTES'))), ['Count'], [I]);
  NativeMethod(Self, 'Write', @Stream_WriteBytes, I, ['Bytes'],
    [TTopazXType(VM.GetGlobalType(Hash('BYTES')))]);
  NativeMethod(Self, 'Seek', @Stream_SetPosition, I, ['Position'], [I]);
  NativeMethod(Self, 'Flush', @Stream_Flush, nil, [], []);
  NativeMethod(Self, 'Close', @Stream_Close, nil, [], []);
  NativeProperty(VM, Self, 'Length', I, @Stream_GetLength, nil);
  NativeProperty(VM, Self, 'Position', I, @Stream_GetPosition, nil);
end;

function TTopazXTypeNativeFileStream.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

procedure TTopazXTypeNativeFileStream.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);
  AObject.TypData := TTopazNativeStreamData.Create(AObject);
end;

procedure TTopazXTypeNativeFileStream.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;
  inherited FinalizeObject(AObject);
end;

{ TTopazXTypeNativeTextReader }

constructor TTopazXTypeNativeTextReader.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;
  FVM := AVM;
  FCustomName := 'TEXTREADER';
  FSourceName := 'TextReader';
end;

procedure TTopazXTypeNativeTextReader.Setup;
var
  S, B, I, Auto: TTopazXType;
begin
  inherited Setup;
  S := VM.BasicTypeByKind(okUnicodeString);
  B := VM.BasicTypeByKind(okBoolean);
  I := VM.BasicTypeByKind(okInt64);
  Auto := VM.BasicTypeByKind(okAuto);
  NativeMethod(Self, 'New', @TextReader_New, Self,
    ['Stream', 'LeaveOpen'], [Auto, B], 1, True);
  NativeMethod(Self, 'ReadLine', @TextReader_ReadLine, S, [], []);
  NativeMethod(Self, 'ReadAll', @TextReader_ReadAll, S, [], []);
  NativeMethod(Self, 'Lines', @TextReaderLines, Auto, [], []);
  NativeMethod(Self, 'Lines', @TextReaderLines, Auto, ['LeaveOpen'], [B]);
  NativeMethod(Self, 'ReadText', @Stream_ReadText, S, ['Count'], [I]);
  NativeMethod(Self, 'Close', @Stream_Close, nil, [], []);
  NativeProperty(VM, Self, 'Position', I, @Stream_GetPosition, nil);
  NativeProperty(VM, Self, 'EndOfStream', B, @Stream_EndOfStream, nil);
end;

function TTopazXTypeNativeTextReader.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

procedure TTopazXTypeNativeTextReader.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);
  AObject.TypData := TTopazNativeTextData.Create(AObject);
end;

procedure TTopazXTypeNativeTextReader.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;
  inherited FinalizeObject(AObject);
end;

{ TTopazXTypeNativeTextWriter }

constructor TTopazXTypeNativeTextWriter.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;
  FVM := AVM;
  FCustomName := 'TEXTWRITER';
  FSourceName := 'TextWriter';
end;

procedure TTopazXTypeNativeTextWriter.Setup;
var
  S, B, I, Auto: TTopazXType;
begin
  inherited Setup;
  S := VM.BasicTypeByKind(okUnicodeString);
  B := VM.BasicTypeByKind(okBoolean);
  I := VM.BasicTypeByKind(okInt64);
  Auto := VM.BasicTypeByKind(okAuto);
  NativeMethod(Self, 'New', @TextWriter_New, Self,
    ['Stream', 'LeaveOpen'], [Auto, B], 1, True);
  NativeMethod(Self, 'WriteText', @Stream_WriteText, I, ['Text'], [S]);
  NativeMethod(Self, 'Flush', @Stream_Flush, nil, [], []);
  NativeMethod(Self, 'Close', @Stream_Close, nil, [], []);
end;

function TTopazXTypeNativeTextWriter.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

procedure TTopazXTypeNativeTextWriter.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);
  AObject.TypData := TTopazNativeTextData.Create(AObject);
end;

procedure TTopazXTypeNativeTextWriter.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;
  inherited FinalizeObject(AObject);
end;

function StreamHandle(AVM: TTopazVirtualMachineBase; AObject: TTopazXObject): TTopazStreamHandle;
begin
  Result := nil;
  if Assigned(AObject) and (AObject.TypData is TTopazNativeStreamData) then
    Result := TTopazNativeStreamData(AObject.TypData).Handle
  else if Assigned(AObject) and (AObject.TypData is TTopazNativeTextData) then
    Result := TTopazNativeTextData(AObject.TypData).Handle;
  if (Result = nil) or Result.Closed then
    RaiseAssertionFailure(AVM, TopazMessage(tmStreamIsClosedOrUninitialized));
end;

procedure StreamError(AVM: TTopazVirtualMachineBase; E: Exception);
begin
  RaiseAssertionFailure(AVM, TopazMessage(tmStream, [UnicodeString(E.Message)]));
end;

function StreamMemory_New(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Data: TTopazNativeStreamData;
begin
  Data := TTopazNativeStreamData(AArguments[0].TypData);
  if Assigned(Data.Handle) then
    Data.Handle.ReleaseReference;
  Data.Handle := TTopazStreamHandle.Create(TMemoryStream.Create);
  AResult := AArguments[0];
  Result := True;
end;

function StreamMemory_FromText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Bytes: RawByteString; H: TTopazStreamHandle;
begin
  StreamMemory_New(AVM, AArguments, AResult);
  H := StreamHandle(AVM, AArguments[0]);
  Bytes := UTF8Encode(TextArg(AArguments, 1));
  if Length(Bytes) > 0 then
    H.WriteBytes(Bytes[1], Length(Bytes));
  H.Stream.Position := 0;
  Result := True;
end;

function StreamMemory_ToText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var H: TTopazStreamHandle; P: Int64; Text: UnicodeString;
begin
  H := StreamHandle(AVM, AArguments[0]);
  try
    P := H.Stream.Position;
    try
      H.Stream.Position := 0;
      Text := H.ReadText(0, True);
    finally
      H.Stream.Position := P;
    end;
    AResult := SysStr(AVM, Text);
  except
    on E: Exception do
      StreamError(AVM, E);
    end;
  Result := True;
end;

function Stream_OpenFile(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Mode, Path: UnicodeString; Flags: Word; S: TFileStream; Data: TTopazNativeStreamData;
begin
  Path := TextArg(AArguments, 1);
  Mode := LowerCase(TextArg(AArguments, 2));
  if (Mode = '') or (Mode = 'read') then
    Flags := fmOpenRead or fmShareDenyNone
  else if Mode = 'write' then
    Flags := fmCreate
  else if Mode = 'readwrite' then
    Flags := fmOpenReadWrite or fmShareDenyNone
  else if Mode = 'append' then begin
    if FileExists(UTF8Encode(Path)) then
      Flags := fmOpenReadWrite or fmShareDenyNone
    else
      Flags := fmCreate;
  end else begin
    RaiseAssertionFailure(AVM, 
        TopazMessage(tmFileStreamExpectedReadWriteReadwriteOrAppend));
    Exit(False);
  end;
  try
    S := TFileStream.Create(UTF8Encode(Path), Flags);
    if Mode = 'append' then
      S.Position := S.Size;
    Data := TTopazNativeStreamData(AArguments[0].TypData);
    if Assigned(Data.Handle) then
      Data.Handle.ReleaseReference;
    Data.Handle := TTopazStreamHandle.Create(S);
  except
    on E: Exception do
      StreamError(AVM, E);
    end;
  AResult := AArguments[0];
  Result := True;
end;

function Stream_Close(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var H: TTopazStreamHandle; Data: TTopazNativeTextData;
begin
  if AArguments[0].TypData is TTopazNativeStreamData then begin
    H := TTopazNativeStreamData(AArguments[0].TypData).Handle;
    if Assigned(H) then
      H.Close;
  end else begin
    Data := TTopazNativeTextData(AArguments[0].TypData);
    H := Data.Handle;
    if Assigned(H) then begin
      if not Data.LeaveOpen then
        H.Close;
      Data.Handle := nil;
      H.ReleaseReference;
    end;
  end;
  Result := True;
end;

function Stream_ReadText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var H: TTopazStreamHandle; Count: SizeInt;
begin
  H := StreamHandle(AVM, AArguments[0]);
  Count := 0;
  if Length(AArguments) > 1 then
    Count := SysIntArg(AArguments, 1);
  try
    AResult := SysStr(AVM, H.ReadText(Count, Length(AArguments) = 1));
  except
    on E: Exception do
      StreamError(AVM, E);
    end;
  Result := True;
end;

function Stream_WriteText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var H: TTopazStreamHandle; Bytes: RawByteString;
begin
  H := StreamHandle(AVM, AArguments[0]);
  Bytes := UTF8Encode(TextArg(AArguments, 1));
  try
    if Length(Bytes) > 0 then
      H.WriteBytes(Bytes[1], Length(Bytes));
    AResult := SysInt(AVM, Length(Bytes));
  except
    on E: Exception do
      StreamError(AVM, E);
    end;
  Result := True;
end;

function Stream_GetLength(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SysInt(AVM, StreamHandle(AVM, AArguments[0]).Stream.Size);
  Result := True;
end;

function Stream_GetPosition(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SysInt(AVM, StreamHandle(AVM, AArguments[0]).Stream.Position);
  Result := True;
end;

function Stream_SetPosition(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var H: TTopazStreamHandle; P: Int64;
begin
  H := StreamHandle(AVM, AArguments[0]);
  P := SysIntArg(AArguments, 1);
  if P < 0 then
    RaiseAssertionFailure(AVM, TopazMessage(tmStreamPositionCannotBeNegative));
  try
    H.Stream.Position := P;
    AResult := SysInt(AVM, H.Stream.Position);
  except
    on E: Exception do
      StreamError(AVM, E);
    end;
  Result := True;
end;

function Stream_Flush(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  StreamHandle(AVM, AArguments[0]);
  Result := True;
end;

function TextReader_New(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var H: TTopazStreamHandle; Data: TTopazNativeTextData;
begin
  H := StreamHandle(AVM, AArguments[1]);
  Data := TTopazNativeTextData(AArguments[0].TypData);
  if Assigned(Data.Handle) then
    Data.Handle.ReleaseReference;
  H.AddReference;
  Data.Handle := H;
  Data.LeaveOpen := TTopazXTypeBoolean(AArguments[2].TargetType).AsBoolean(AArguments[2]);
  AResult := AArguments[0];
  Result := True;
end;

function TextWriter_New(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := TextReader_New(AVM, AArguments, AResult);
end;

function TextReader_ReadLine(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var H: TTopazStreamHandle; Line: UnicodeString;
begin
  H := StreamHandle(AVM, AArguments[0]);
  try
    if not H.ReadLine(Line) then
      RaiseAssertionFailure(AVM, TopazMessage(tmTextReaderHasReachedTheEndOfThe));
    AResult := SysStr(AVM, Line);
  except
    on E: Exception do
      StreamError(AVM, E);
    end;
  Result := True;
end;

function TextReader_ReadAll(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := Stream_ReadText(AVM, AArguments, AResult);
end;

function Stream_EndOfStream(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Handle: TTopazStreamHandle;
begin
  Handle := StreamHandle(AVM, AArguments[0]);
  AResult := SysBool(AVM, Handle.Stream.Position >= Handle.Stream.Size);
  Result := True;
end;

function Stream_ReadBytes(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  Handle: TTopazStreamHandle;
  Bytes: array of Byte;
  Count, I: SizeInt;
  Data: TTopazXTypeArrayData;
begin
  Handle := StreamHandle(AVM, AArguments[0]);
  Count := SysIntArg(AArguments, 1);
  if Count < 0 then
    RaiseAssertionFailure(AVM, TopazMessage(tmReadCountCannotBeNegative));
  Count := Min(Count, Max(Int64(0), Handle.Stream.Size - Handle.Stream.Position));
  SetLength(Bytes, Count);
  if Count > 0 then
    SetLength(Bytes, Handle.Stream.Read(Bytes[0], Count));

  AResult := TTopazXObject.New(VM, TTopazXType(VM.GetGlobalType(Hash('BYTES'))));
  VM.GC.AddRoot(AResult);
  try
    Data := TTopazXTypeArrayData(AResult.TypData);
    for I := 0 to High(Bytes) do
      Data.Add(TTopazXObject(VM.CreateObjectTinyNatural(Bytes[I])));
  finally
    VM.GC.RemoveRoot(AResult);
  end;
  Result := True;
end;

function Stream_WriteBytes(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Handle: TTopazStreamHandle;
  Data: TTopazXTypeArrayData;
  Bytes: array of Byte;
  I: SizeInt;
begin
  Handle := StreamHandle(AVM, AArguments[0]);
  Data := TTopazXTypeArrayData(AArguments[1].TypData);
  SetLength(Bytes, Data.Size);
  for I := 0 to High(Bytes) do
    Bytes[I] := TTopazXTypeNatural(Data[I].TargetType).AsLongNatural(Data[I]);
  if Length(Bytes) > 0 then
    Handle.WriteBytes(Bytes[0], Length(Bytes));
  AResult := SysInt(AVM, Length(Bytes));
  Result := True;
end;

function CsvDialect(AObject: TTopazXObject): TTopazCsvDialect;
var
  Data: TTopazNativeDialectData;
begin
  if not (AObject.TypData is TTopazNativeDialectData) then
    raise EArgumentException.Create(TopazMessage(tmExpectedACsvDialect));
  Data := TTopazNativeDialectData(AObject.TypData);
  Result := TTopazCsvDialect.Standard;
  Result.Delimiter := AnsiChar(Data.Delimiter);
  Result.Quote := AnsiChar(Data.Quote);
  Result.Escape := AnsiChar(Data.Escape);
  Result.NewLine := UTF8Encode(Data.NewLine);
  Result.HasHeader := Data.HasHeader;
  Result.MaxFieldLength := Data.MaxFieldLength;
  Result.MaxRecordLength := Data.MaxRecordLength;
  Result.Validate;
end;

function CsvDialectGet(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject;
  const AName: UnicodeString): Boolean;
var
  Data: TTopazNativeDialectData;
  Name: UnicodeString;
begin
  Data := TTopazNativeDialectData(AArguments[0].TypData);
  Name := AName;
  case Name of
    'GETDELIMITER': AResult := SysStr(AVM, Data.Delimiter);
    'GETQUOTE': AResult := SysStr(AVM, Data.Quote);
    'GETESCAPE': AResult := SysStr(AVM, Data.Escape);
    'GETNEWLINE': AResult := SysStr(AVM, Data.NewLine);
    'GETHASHEADER': AResult := SysBool(AVM, Data.HasHeader);
    'GETMAXFIELDLENGTH': AResult := SysInt(AVM, Data.MaxFieldLength);
    'GETMAXRECORDLENGTH': AResult := SysInt(AVM, Data.MaxRecordLength);
  else
    raise EInvalidOperation.Create(TopazMessage(tmUnknownCSVDialectProperty));
  end;
  Result := True;
end;

function CsvDialectSet(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject;
  const AName: UnicodeString): Boolean;
var
  Data: TTopazNativeDialectData;
  Name, Text: UnicodeString;
  Count: Int64;
begin
  Data := TTopazNativeDialectData(AArguments[0].TypData);
  Name := AName;
  if Name = 'SETHASHEADER' then
    Data.HasHeader := TTopazXTypeBoolean(AArguments[1].TargetType).AsBoolean(AArguments[1])
  else if (Name = 'SETMAXFIELDLENGTH') or (Name = 'SETMAXRECORDLENGTH') then begin
    Count := SysIntArg(AArguments, 1);
    if Count < 1 then
      RaiseAssertionFailure(AVM, TopazMessage(tmCSVSizeLimitsMustBePositive));
    if Name = 'SETMAXFIELDLENGTH' then
      Data.MaxFieldLength := Count
    else
      Data.MaxRecordLength := Count;
  end else begin
    Text := TextArg(AArguments, 1);
    if Name = 'SETNEWLINE' then begin
      if (Text <> #10) and (Text <> #13) and (Text <> #13#10) then
        RaiseAssertionFailure(AVM, TopazMessage(tmCSVNewlineMustBeLFCROr));
      Data.NewLine := Text;
    end else begin
      if (Length(Text) <> 1) or (Ord(Text[1]) < 1) or
        (Ord(Text[1]) > 127) or (Text[1] in [#10, #13]) then
        RaiseAssertionFailure(AVM, TopazMessage(tmCSVSyntaxCharactersMustBeSingleNon));
      case Name of
        'SETDELIMITER': Data.Delimiter := Text[1];
        'SETQUOTE': Data.Quote := Text[1];
        'SETESCAPE': Data.Escape := Text[1];
      else
        raise EInvalidOperation.Create(TopazMessage(tmUnknownCSVDialectProperty));
      end;
    end;
  end;
  Result := True;
end;

function CsvGetDelimiter(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := CsvDialectGet(AVM, AArguments, AResult, 'GETDELIMITER');
end;

function CsvSetDelimiter(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := CsvDialectSet(AVM, AArguments, AResult, 'SETDELIMITER');
end;

function CsvGetQuote(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := CsvDialectGet(AVM, AArguments, AResult, 'GETQUOTE');
end;

function CsvSetQuote(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := CsvDialectSet(AVM, AArguments, AResult, 'SETQUOTE');
end;

function CsvGetEscape(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := CsvDialectGet(AVM, AArguments, AResult, 'GETESCAPE');
end;

function CsvSetEscape(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := CsvDialectSet(AVM, AArguments, AResult, 'SETESCAPE');
end;

function CsvGetNewLine(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := CsvDialectGet(AVM, AArguments, AResult, 'GETNEWLINE');
end;

function CsvSetNewLine(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := CsvDialectSet(AVM, AArguments, AResult, 'SETNEWLINE');
end;

function CsvGetHasHeader(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := CsvDialectGet(AVM, AArguments, AResult, 'GETHASHEADER');
end;

function CsvSetHasHeader(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := CsvDialectSet(AVM, AArguments, AResult, 'SETHASHEADER');
end;

function CsvGetMaxFieldLength(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := CsvDialectGet(AVM, AArguments, AResult, 'GETMAXFIELDLENGTH');
end;

function CsvSetMaxFieldLength(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := CsvDialectSet(AVM, AArguments, AResult, 'SETMAXFIELDLENGTH');
end;

function CsvGetMaxRecordLength(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := CsvDialectGet(AVM, AArguments, AResult, 'GETMAXRECORDLENGTH');
end;

function CsvSetMaxRecordLength(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := CsvDialectSet(AVM, AArguments, AResult, 'SETMAXRECORDLENGTH');
end;

function CsvNew(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Handle: TTopazStreamHandle;
  Dialect: TTopazCsvDialect;
  Reader: TTopazNativeCsvReaderData;
  Writer: TTopazNativeCsvWriterData;
  I, J: SizeInt;
  LeaveOpen: Boolean;
begin
  if Length(AArguments) > 1 then begin
    Handle := StreamHandle(AVM, AArguments[1]);
    Dialect := CsvDialect(AArguments[2]);
    LeaveOpen := TTopazXTypeBoolean(AArguments[3].TargetType).AsBoolean(AArguments[3]);
    if AArguments[0].TypData is TTopazNativeCsvReaderData then begin
      Reader := TTopazNativeCsvReaderData(AArguments[0].TypData);
      Reader.Parser := TTopazCsvReader.Create(Handle, Dialect);
      Handle.AddReference;
      Reader.Handle := Handle;
      Reader.LeaveOpen := LeaveOpen;
      Reader.Delimiter := System.WideChar(Dialect.Delimiter);
      Reader.Quote := System.WideChar(Dialect.Quote);
      Reader.Escape := System.WideChar(Dialect.Escape);
      Reader.NewLine := TopazUTF8Decode(Dialect.NewLine);
      Reader.MaxFieldLength := Dialect.MaxFieldLength;
      Reader.MaxRecordLength := Dialect.MaxRecordLength;
      if Dialect.HasHeader then begin
        Reader.Parser.ReadRow(Reader.Header);
        for I := 0 to High(Reader.Header) do
          for J := 0 to I - 1 do
            if Reader.Header[I] = Reader.Header[J] then
              RaiseAssertionFailure(AVM, 
                  TopazMessage(tmDuplicateCSVHeader, [Reader.Header[I]]));
      end;
    end else begin
      Writer := TTopazNativeCsvWriterData(AArguments[0].TypData);
      Writer.Writer := TTopazCsvWriter.Create(Handle, Dialect);
      Handle.AddReference;
      Writer.Handle := Handle;
      Writer.LeaveOpen := LeaveOpen;
      Writer.Delimiter := System.WideChar(Dialect.Delimiter);
      Writer.Quote := System.WideChar(Dialect.Quote);
      Writer.Escape := System.WideChar(Dialect.Escape);
      Writer.NewLine := TopazUTF8Decode(Dialect.NewLine);
      Writer.MaxFieldLength := Dialect.MaxFieldLength;
      Writer.MaxRecordLength := Dialect.MaxRecordLength;
    end;
  end;
  AResult := AArguments[0];
  Result := True;
end;

function CsvReadRow(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Data: TTopazNativeCsvReaderData;
begin
  Data := TTopazNativeCsvReaderData(AArguments[0].TypData);
  if (Data.Handle = nil) or Data.Handle.Closed then
    RaiseAssertionFailure(AVM, TopazMessage(tmCSVReaderIsClosedOrUninitialized));
  Data.HasRow := Data.Parser.ReadRow(Data.Current);
  Data.RowNumber := Data.Parser.RowNumber;
  AResult := SysBool(AVM, Data.HasRow);
  Result := True;
end;

function CsvCurrentRow(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  Data: TTopazNativeCsvReaderData;
begin
  Data := TTopazNativeCsvReaderData(AArguments[0].TypData);
  if not Data.HasRow then
    RaiseAssertionFailure(AVM, TopazMessage(tmCSVReaderHasNoCurrentRow));
  AResult := TTopazXObject.New(VM, VM.Modules[Hash('CORE.CSV')].Types[Hash('ROW')]);
  TTopazNativeRowData(AResult.TypData).Fields := Copy(Data.Current);
  Result := True;
end;

function CsvRowFields(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  if AArguments[0].TypData is TTopazNativeRowData then
    AResult := SysStringArray(AVM, TTopazNativeRowData(AArguments[0].TypData).Fields)
  else
    AResult := SysStringArray(AVM, TTopazNativeCsvReaderData(AArguments[0].TypData).Header);
  Result := True;
end;

function CsvRowCount(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  AResult := SysInt(AVM, Length(TTopazNativeRowData(AArguments[0].TypData).Fields));
  Result := True;
end;

function CsvRowIndex(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Data: TTopazNativeRowData;
  Index: Int64;
begin
  Data := TTopazNativeRowData(AArguments[0].TypData);
  Index := SysIntArg(AArguments, 1);
  if (Index < 0) or (Index >= Length(Data.Fields)) then
    RaiseAssertionFailure(AVM, TopazMessage(tmCSVColumnIndexIsOutOfRange));
  AResult := SysStr(AVM, Data.Fields[Index]);
  Result := True;
end;

function CsvWriteRow(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Data: TTopazNativeCsvWriterData;
  Fields: TTopazCsvFields;
  ArrayData: TTopazXTypeArrayData;
  I: SizeInt;
begin
  Data := TTopazNativeCsvWriterData(AArguments[0].TypData);
  if (Data.Handle = nil) or Data.Handle.Closed then
    RaiseAssertionFailure(AVM, TopazMessage(tmCSVWriterIsClosedOrUninitialized));
  if AArguments[1].TypData is TTopazNativeRowData then
    Fields := TTopazNativeRowData(AArguments[1].TypData).Fields
  else begin
    if not (AArguments[1].TypData is TTopazXTypeArrayData) then
      RaiseAssertionFailure(AVM, TopazMessage(tmWriteRowExpectsARowOrAnArray));
    ArrayData := TTopazXTypeArrayData(AArguments[1].TypData);
    SetLength(Fields, ArrayData.Size);
    for I := 0 to High(Fields) do begin
      if ArrayData[I].TargetType.Kind <> okUnicodeString then
        RaiseAssertionFailure(AVM, TopazMessage(tmCSVFieldsMustBeStrings));
      Fields[I] := UnicodeString(ArrayData[I].Data);
    end;
  end;
  Data.Writer.WriteRow(Fields,
    TTopazXTypeBoolean(AArguments[2].TargetType).AsBoolean(AArguments[2]));
  Result := True;
end;

function CsvClose(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Reader: TTopazNativeCsvReaderData;
  Writer: TTopazNativeCsvWriterData;
begin
  if AArguments[0].TypData is TTopazNativeCsvReaderData then begin
    Reader := TTopazNativeCsvReaderData(AArguments[0].TypData);
    FreeAndNil(Reader.Parser);
    Reader.HasRow := False;
    if Reader.Handle <> nil then begin
      if not Reader.LeaveOpen then
        Reader.Handle.Close;
      Reader.Handle.ReleaseReference;
      Reader.Handle := nil;
    end;
  end else begin
    Writer := TTopazNativeCsvWriterData(AArguments[0].TypData);
    FreeAndNil(Writer.Writer);
    if Writer.Handle <> nil then begin
      if not Writer.LeaveOpen then
        Writer.Handle.Close;
      Writer.Handle.ReleaseReference;
      Writer.Handle := nil;
    end;
  end;
  Result := True;
end;

{ TTopazXTypeNativeCsv }

constructor TTopazXTypeNativeCsv.Create(AVM: TTopazXVirtualMachine;
  const AName: UnicodeString);
begin
  inherited Create;

  FVM := AVM;
  FCustomName := TopazUpperCase(AName);
  FSourceName := AName;
end;

destructor TTopazXTypeNativeCsv.Destroy;
begin
  FGetter.Free;

  inherited Destroy;
end;

procedure TTopazXTypeNativeCsv.InitializeObject(AObject: TTopazXObject);
var
  Data: TTopazNativeDialectData;
  Dialect: TTopazCsvDialect;
begin
  inherited InitializeObject(AObject);

  case SourceName of
    'Dialect': begin
      Data := TTopazNativeDialectData.Create(AObject);
      AObject.TypData := Data;
      Dialect := TTopazCsvDialect.Standard;
      Data.Delimiter := System.WideChar(Dialect.Delimiter);
      Data.Quote := System.WideChar(Dialect.Quote);
      Data.Escape := System.WideChar(Dialect.Escape);
      Data.NewLine := TopazUTF8Decode(Dialect.NewLine);
      Data.MaxFieldLength := Dialect.MaxFieldLength;
      Data.MaxRecordLength := Dialect.MaxRecordLength;
    end;
    'Row': AObject.TypData := TTopazNativeRowData.Create(AObject);
    'Reader': AObject.TypData := TTopazNativeCsvReaderData.Create(AObject);
    'Writer': AObject.TypData := TTopazNativeCsvWriterData.Create(AObject);
  end;
end;

procedure TTopazXTypeNativeCsv.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;

  inherited FinalizeObject(AObject);
end;

function TTopazXTypeNativeCsv.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

function TTopazXTypeNativeCsv.GetPropertyIndexer(ABase: TTopazXObject;
  AGetter: Boolean): TTopazXFunctionOverload;
begin
  Result := nil;
  if AGetter then
    Result := FGetter;
end;

procedure TTopazXTypeNativeCsv.Setup;
var
  S, B, I, A, Strings, Dialect, Row: TTopazXType;
  Proto: TTopazFunctionPrototype;
begin
  inherited Setup;

  S := VM.BasicTypeByKind(okUnicodeString);
  B := VM.BasicTypeByKind(okBoolean);
  I := VM.BasicTypeByKind(okInt64);
  A := VM.BasicTypeByKind(okAuto);
  Strings := TTopazXType(VM.GetGlobalType(Hash('ARRAY(UNICODESTRING)')));
  Dialect := VM.Modules[Hash('CORE.CSV')].Types[Hash('DIALECT')];
  Row := VM.Modules[Hash('CORE.CSV')].Types[Hash('ROW')];

  case SourceName of
    'Dialect': begin
      NativeMethod(Self, 'New', @CsvNew, Self, [], [], 0, True);
      NativeProperty(VM, Self, 'Delimiter', S, @CsvGetDelimiter, @CsvSetDelimiter);
      NativeProperty(VM, Self, 'Quote', S, @CsvGetQuote, @CsvSetQuote);
      NativeProperty(VM, Self, 'Escape', S, @CsvGetEscape, @CsvSetEscape);
      NativeProperty(VM, Self, 'NewLine', S, @CsvGetNewLine, @CsvSetNewLine);
      NativeProperty(VM, Self, 'HasHeader', B, @CsvGetHasHeader, @CsvSetHasHeader);
      NativeProperty(VM, Self, 'MaxFieldLength', I, @CsvGetMaxFieldLength, @CsvSetMaxFieldLength);
      NativeProperty(VM, Self, 'MaxRecordLength', I, @CsvGetMaxRecordLength, @CsvSetMaxRecordLength);
    end;
    'Row': begin
      NativeProperty(VM, Self, 'Count', I, @CsvRowCount, nil);
      NativeProperty(VM, Self, 'Fields', Strings, @CsvRowFields, nil);
      Proto := TTopazFunctionPrototype.Create([fpfMethod, fpfPublic, fpfInbuilt], S,
        'Index', TTopazFunctionPrototypeParamProperty.Create(I, prfConst));
      FGetter := TTopazXFunctionInbuiltOverload.Create('Row[Index]', @CsvRowIndex, Proto);
    end;
    'Reader': begin
      NativeMethod(Self, 'New', @CsvNew, Self,
        ['Stream', 'Dialect', 'LeaveOpen'], [A, Dialect, B], 1, True);
      NativeMethod(Self, 'ReadRow', @CsvReadRow, B, [], []);
      NativeProperty(VM, Self, 'Row', Row, @CsvCurrentRow, nil);
      NativeProperty(VM, Self, 'Header', Strings, @CsvRowFields, nil);
      NativeMethod(Self, 'Close', @CsvClose, nil, [], []);
    end;
    'Writer': begin
      NativeMethod(Self, 'New', @CsvNew, Self,
        ['Stream', 'Dialect', 'LeaveOpen'], [A, Dialect, B], 1, True);
      NativeMethod(Self, 'WriteRow', @CsvWriteRow, nil,
        ['Fields', 'MitigateFormula'], [A, B], 1);
      NativeMethod(Self, 'Close', @CsvClose, nil, [], []);
    end;
  end;
end;

procedure RegisterStreamComponents(AVM: TTopazVirtualMachineBase);
const
  CsvNames: array[0..3] of UnicodeString = ('Dialect', 'Row', 'Reader', 'Writer');
var
  VM: TTopazXVirtualMachine absolute AVM;
  Types: array[0..7] of TTopazXTypeComponent;
  I: SizeInt;
begin
  Types[0] := TTopazXTypeNativeMemoryStream.Create(VM);
  Types[1] := TTopazXTypeNativeFileStream.Create(VM);
  Types[2] := TTopazXTypeNativeTextReader.Create(VM);
  Types[3] := TTopazXTypeNativeTextWriter.Create(VM);
  for I := 0 to 3 do begin
    VM.Modules[Hash('CORE.STREAMS')].AddType(Types[I]);
    Types[I + 4] := TTopazXTypeNativeCsv.Create(VM, CsvNames[I]);
    VM.Modules[Hash('CORE.CSV')].AddType(Types[I + 4]);
  end;
  for I := Low(Types) to High(Types) do
    Types[I].Setup;
end;
function XPrint(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  I: SizeInt;
  Txt: UnicodeString = '';
  Seen: TTopazXObjectArray = nil;
begin
  Result := True;

  for I := Low(AArguments) to High(AArguments) do
    Txt += AArguments[I].AsString(Seen);

  ConsoleWriteFast(Txt);
end;

function XPrintLine(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  I: SizeInt;
  Txt: UnicodeString = '';
  Seen: TTopazXObjectArray = nil;
begin
  Result := True;

  for I := Low(AArguments) to High(AArguments) do
    Txt += AArguments[I].AsString(Seen);

  ConsoleWriteFast(Txt + LineEnding);
end;

function XScan(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  C: System.WideChar = #0;
begin
  Result := True;

  try
    C := ConsoleReadChar;
  except
    Result := False;
    raise;
  end;

  AResult := TTopazXObject(AVM.CreateObjectWideChar(C));
end;

function XScanLine(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Txt: UnicodeString = '';
begin
  Result := True;

  try
    Txt := ConsoleReadLine;
  except
    Result := False;
    raise;
  end;

  AResult := NewText(AVM, Txt);
end;

procedure RegisterStdIO(AVM: TTopazVirtualMachineBase);
var
  vm: TTopazXVirtualMachine absolute AVM;
  fvar: TTopazXFunction;
  fov: TTopazXFunctionOverload;
  fproto: TTopazFunctionPrototype;

  procedure AddPrintFuncs; inline;
  begin
    fvar := TTopazXFunction.Create('PRINT');
    fov := TTopazXFunctionInbuiltOverload.Create(@XPrint);
    fproto := Default(TTopazFunctionPrototype);
    fproto.Flags := [fpfInbuilt, fpfVariadic];
    fov.Prototype := fproto;
    fvar.Overloads.Add(fov);
    vm.AddGlobalVariable(fvar);

    fvar := TTopazXFunction.Create('PRINTLINE');
    fov := TTopazXFunctionInbuiltOverload.Create(@XPrintLine);
    fov.Prototype := fproto;
    fvar.Overloads.Add(fov);
    vm.AddGlobalVariable(fvar);
  end;

  procedure AddScanFuncs; inline;
  begin
    fvar := TTopazXFunction.Create('SCAN');
    fov := TTopazXFunctionInbuiltOverload.Create(@XScan);
    fproto := Default(TTopazFunctionPrototype);
    fproto.Flags := [fpfInbuilt];
    fproto.ReturnXType := vm.GetGlobalType(TopazInbuiltBasicHashes[okWideChar]);
    fov.Prototype := fproto;
    fvar.Overloads.Add(fov);
    vm.AddGlobalVariable(fvar);

    fvar := TTopazXFunction.Create('SCANLINE');
    fov := TTopazXFunctionInbuiltOverload.Create(@XScanLine);
    fproto.ReturnXType := vm.GetGlobalType(TopazInbuiltBasicHashes[okUnicodeString]);
    fov.Prototype := fproto;
    fvar.Overloads.Add(fov);
    vm.AddGlobalVariable(fvar);
  end;

begin
  if not Assigned(vm) then
    exit;

  AddPrintFuncs;
  AddScanFuncs;
end;
