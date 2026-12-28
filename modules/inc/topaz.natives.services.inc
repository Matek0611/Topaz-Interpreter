{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type

  { TTopazRandomGeneratorData }

  TTopazRandomGeneratorData = class(TTopazXObjectTypData)
  public
    State: array[0..3] of QWord;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TTopazLogField }

  TTopazLogField = record
    Key: UnicodeString;
    Value: TTopazXObject;
  end;

  { TTopazLogFields }

  TTopazLogFields = array of TTopazLogField;

  { TTopazLogObjects }

  TTopazLogObjects = array of TTopazXObject;

  { TTopazLogStrings }

  TTopazLogStrings = array of UnicodeString;

  { TTopazLogSinkKind }

  TTopazLogSinkKind = (tlskConsole, tlskFile, tlskMemory);

  { TTopazLogFormatKind }

  TTopazLogFormatKind = (tlfkText, tlfkJson);

  { TTopazLoggerData }

  TTopazLoggerData = class(TTopazXObjectTypData)
  public
    MinimumLevel: Integer;
    Fields: TTopazLogFields;
    RedactedKeys: TTopazLogStrings;
    Sinks: TTopazLogObjects;
    Formatter: TTopazXObject;
    Clock: TTopazXObject;
    Lock: TCriticalSection;
    constructor Create(AObject: TTopazXObject); override;
    destructor Destroy; override;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TTopazLogSinkData }

  TTopazLogSinkData = class(TTopazXObjectTypData)
  public
    Kind: TTopazLogSinkKind;
    Path: UnicodeString;
    Lines: TTopazLogStrings;
    Lock: TCriticalSection;
    constructor Create(AObject: TTopazXObject); override;
    destructor Destroy; override;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TTopazLogFormatterData }

  TTopazLogFormatterData = class(TTopazXObjectTypData)
  public
    Kind: TTopazLogFormatKind;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TTopazClockData }

  TTopazClockData = class(TTopazXObjectTypData)
  public
    Fixed: Boolean;
    Milliseconds: Int64;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TTopazXTypeRandomGenerator }

  TTopazXTypeRandomGenerator = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;
    procedure Setup; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function DefaultValue: TTopazXObject; override;
  end;

  { TTopazXTypeLogger }

  TTopazXTypeLogger = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;
    procedure Setup; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function DefaultValue: TTopazXObject; override;
  end;

  { TTopazXTypeLogSink }

  TTopazXTypeLogSink = class(TTopazXTypeComponent)
  private
    FSinkKind: TTopazLogSinkKind;
  public
    constructor Create(AVM: TTopazXVirtualMachine; ASinkKind: TTopazLogSinkKind;
      const AName: UnicodeString); reintroduce;
    procedure Setup; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function DefaultValue: TTopazXObject; override;
  end;

  { TTopazXTypeLogFormatter }

  TTopazXTypeLogFormatter = class(TTopazXTypeComponent)
  private
    FFormatKind: TTopazLogFormatKind;
  public
    constructor Create(AVM: TTopazXVirtualMachine; AFormatKind: TTopazLogFormatKind;
      const AName: UnicodeString); reintroduce;
    procedure Setup; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function DefaultValue: TTopazXObject; override;
  end;

  { TTopazXTypeClock }

  TTopazXTypeClock = class(TTopazXTypeComponent)
  private
    FFixed: Boolean;
  public
    constructor Create(AVM: TTopazXVirtualMachine; AFixed: Boolean;
      const AName: UnicodeString); reintroduce;
    procedure Setup; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function DefaultValue: TTopazXObject; override;
  end;

function TopazObjectToJSON(AObject: TTopazXObject; ADepth: SizeInt = 0): TJSONData; forward;

var
  TopazSystemLogger: TTopazXObject = nil;
  TopazSystemLoggerVM: TTopazVirtualMachineBase = nil;

{$ifdef Windows}
function BCryptGenRandom(AAlgorithm: Pointer; ABuffer: PByte; ACount: LongWord;
  AFlags: LongWord): LongInt; stdcall; external 'bcrypt.dll' name 'BCryptGenRandom';
{$endif}

{$push}
{$Q-}
{$R-}
function TopazRotateLeft(AValue: QWord; AShift: Byte): QWord; inline;
begin
  Result := (AValue shl AShift) or (AValue shr (64 - AShift));
end;

procedure TopazSeedGenerator(AData: TTopazRandomGeneratorData; ASeed: QWord);
var
  I: SizeInt;
begin
  for I := 0 to 3 do begin
    Inc(ASeed, QWord($9E3779B97F4A7C15));
    AData.State[I] := ASeed;
    AData.State[I] := (AData.State[I] xor (AData.State[I] shr 30)) *
      QWord($BF58476D1CE4E5B9);
    AData.State[I] := (AData.State[I] xor (AData.State[I] shr 27)) *
      QWord($94D049BB133111EB);
    AData.State[I] := AData.State[I] xor (AData.State[I] shr 31);
  end;
end;

function TopazNextRandom(AData: TTopazRandomGeneratorData): QWord;
var
  T: QWord;
begin
  Result := TopazRotateLeft(AData.State[1] * 5, 7) * 9;
  T := AData.State[1] shl 17;
  AData.State[2] := AData.State[2] xor AData.State[0];
  AData.State[3] := AData.State[3] xor AData.State[1];
  AData.State[1] := AData.State[1] xor AData.State[2];
  AData.State[0] := AData.State[0] xor AData.State[3];
  AData.State[2] := AData.State[2] xor T;
  AData.State[3] := TopazRotateLeft(AData.State[3], 45);
end;

function TopazRandomBounded(AData: TTopazRandomGeneratorData; ASpan: QWord): QWord;
var
  Threshold: QWord;
begin
  if ASpan = 0 then begin
    Result := TopazNextRandom(AData);
    exit;
  end;
  Threshold := (QWord(0) - ASpan) mod ASpan;
  repeat
    Result := TopazNextRandom(AData);
  until Result >= Threshold;
  Result := Result mod ASpan;
end;
{$pop}

function TopazLogLevel(const ALevel: UnicodeString): Integer;
begin
  if SameText(ALevel, 'Trace') then
    Result := 0
  else if SameText(ALevel, 'Debug') then
    Result := 1
  else if SameText(ALevel, 'Info') then
    Result := 2
  else if SameText(ALevel, 'Warn') then
    Result := 3
  else if SameText(ALevel, 'Error') then
    Result := 4
  else if SameText(ALevel, 'Fatal') then
    Result := 5
  else
    raise EArgumentException.Create(TopazMessage(tmUnknownLogLevel, [UTF8Encode(ALevel)]));
end;

function TopazLogLevelName(ALevel: Integer): UnicodeString;
const
  Names: array[0..5] of UnicodeString =
    ('Trace', 'Debug', 'Info', 'Warn', 'Error', 'Fatal');
begin
  Result := Names[ALevel];
end;

function TopazIsRedacted(const AKey: UnicodeString;
  const ARedactedKeys: TTopazLogStrings): Boolean;
var
  I: SizeInt;
begin
  for I := 0 to High(ARedactedKeys) do
    if ARedactedKeys[I] = AKey then begin
      Result := True;
      exit;
    end;
  Result := False;
end;

function TopazValueAsJsonText(AObject: TTopazXObject): UnicodeString;
var
  Json: TJSONData;
begin
  Json := TopazObjectToJSON(AObject);
  try
    Result := TopazUTF8Decode(Json.AsJSON);
  finally
    Json.Free;
  end;
end;

function TopazObjectToJSON(AObject: TTopazXObject; ADepth: SizeInt): TJSONData;
var
  Data: TTopazXTypeArrayData;
  Map: TTopazXTypeMapData;
  Obj: TJSONObject;
  Arr: TJSONArray;
  I: SizeInt;
  Value: TTopazXObject;
begin
  if ADepth > 32 then
    raise EArgumentException.Create(
        TopazMessage(tmStructuredLogValuesExceedMaximumJSONDepth));
  if (AObject = nil) then begin
    Result := TJSONNull.Create;
    exit;
  end;
  case AObject.TargetType.Kind of
    okUnicodeString: Result := TJSONString.Create(UnicodeString(AObject.Data));
    okBoolean: Result := TJSONBoolean.Create(TTopazXTypeBoolean(AObject.TargetType).AsBoolean(AObject));
    okLongInt, okInt64:
      Result := TJSONInt64Number.Create(TTopazXTypeInteger(AObject.TargetType).AsLongInteger(AObject));
    okByte:
      Result := TJSONInt64Number.Create(TTopazXTypeInteger(AObject.TargetType).AsLongInteger(AObject));
    okQWord:
      Result := TJSONQWordNumber.Create(
        TTopazXTypeNatural(AObject.TargetType).AsLongNatural(AObject));
    okDouble:
      begin
        if IsNan(PDouble(AObject.Data)^) or IsInfinite(PDouble(AObject.Data)^) then
          raise EArgumentException.Create(
              TopazMessage(tmNonFiniteFloatingPointValuesAreNot));
        Result := TJSONFloatNumber.Create(PDouble(AObject.Data)^);
      end;
    else begin
      if AObject.TypData is TTopazXTypeArrayData then begin
        Data := TTopazXTypeArrayData(AObject.TypData);
        Arr := TJSONArray.Create;
        try
          for I := 0 to Data.Size - 1 do
            Arr.Add(TopazObjectToJSON(Data[I], ADepth + 1));
        except
          Arr.Free;
          raise;
        end;
        Result := Arr;
      end else if AObject.TypData is TTopazXTypeMapData then begin
        Map := TTopazXTypeMapData(AObject.TypData);
        Obj := TJSONObject.Create;
        try
          for I := 0 to High(Map.Entries) do
            if Map.Entries[I].Key <> nil then begin
              Value := Map.Entries[I].Value;
              Obj.Add(UnicodeString(Map.Entries[I].Key.Data),
                TopazObjectToJSON(Value, ADepth + 1));
            end;
        except
          Obj.Free;
          raise;
        end;
        Result := Obj;
      end else
        raise EArgumentException.Create(
            TopazMessage(tmUnsupportedStructuredLogValueType, [UTF8Encode(AObject.Typ.Name)]));
    end;
  end;
end;

function TopazNewObject(AVM: TTopazXVirtualMachine; AType: TTopazXType): TTopazXObject;
begin
  Result := TTopazXObject.New(AVM, AType);
  Result.Collector := AVM.GC;
end;

procedure TopazAppendField(var AFields: TTopazLogFields; const AKey: UnicodeString;
  AValue: TTopazXObject);
var
  I: SizeInt;
begin
  for I := 0 to High(AFields) do
    if AFields[I].Key = AKey then begin
      AFields[I].Value := AValue;
      exit;
    end;
  I := Length(AFields);
  SetLength(AFields, I + 1);
  AFields[I].Key := AKey;
  AFields[I].Value := AValue;
end;

procedure TopazLoggerAddSink(AData: TTopazLoggerData; ASink: TTopazXObject);
var
  I: SizeInt;
begin
  if not (ASink.TypData is TTopazLogSinkData) then
    raise EArgumentException.Create(TopazMessage(tmLoggerAddSinkExpectsALoggingSink));
  AData.Lock.Acquire;
  try
    for I := 0 to High(AData.Sinks) do
      if AData.Sinks[I] = ASink then
        exit;
    I := Length(AData.Sinks);
    SetLength(AData.Sinks, I + 1);
    AData.Sinks[I] := ASink;
    AData.Host.AddChild(ASink);
  finally
    AData.Lock.Release;
  end;
end;

function TopazClockMilliseconds(AClock: TTopazXObject): Int64;
begin
  if (AClock <> nil) and (AClock.TypData is TTopazClockData) and
    TTopazClockData(AClock.TypData).Fixed then
    Result := TTopazClockData(AClock.TypData).Milliseconds
  else
    Result := DateTimeToUnix(Now, False) * 1000 +
      MilliSecondOf(Now);
end;

function LoggerRedact(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TTopazLoggerData;
  I: SizeInt;
  Key: UnicodeString;
begin
  Data := TTopazLoggerData(AArguments[0].TypData);
  Key := UnicodeString(AArguments[1].Data);
  if Key = '' then
    raise EArgumentException.Create(TopazMessage(tmRedactionKeyMustNotBeEmpty));
  Data.Lock.Acquire;
  try
    for I := 0 to High(Data.RedactedKeys) do
      if Data.RedactedKeys[I] = Key then begin
        Result := True;
        exit;
      end;
    I := Length(Data.RedactedKeys);
    SetLength(Data.RedactedKeys, I + 1);
    Data.RedactedKeys[I] := Key;
  finally
    Data.Lock.Release;
  end;
  Result := True;
end;

function TopazLogRecordJSON(AMilliseconds: Int64; const ALevel, AMessage: UnicodeString;
  const AFields: TTopazLogFields; const ARedactedKeys: TTopazLogStrings;
  AExtraFields: TTopazXObject): UnicodeString;
var
  Obj, FieldObj: TJSONObject;
  Map: TTopazXTypeMapData;
  I: SizeInt;
begin
  Obj := TJSONObject.Create;
  try
    Obj.Add('timestamp', TJSONInt64Number.Create(AMilliseconds));
    Obj.Add('level', TJSONString.Create(ALevel));
    Obj.Add('message', TJSONString.Create(AMessage));
    FieldObj := TJSONObject.Create;
    try
      for I := 0 to High(AFields) do
        if not TopazIsRedacted(AFields[I].Key, ARedactedKeys) then
          FieldObj.Add(AFields[I].Key, TopazObjectToJSON(AFields[I].Value));
      if (AExtraFields <> nil) then begin
        if not (AExtraFields.TypData is TTopazXTypeMapData) then
          raise EArgumentException.Create(
              TopazMessage(tmLogFieldsExpectsAMapOfStructuredFields));
        Map := TTopazXTypeMapData(AExtraFields.TypData);
        for I := 0 to High(Map.Entries) do
          if Map.Entries[I].Key <> nil then begin
            if Map.Entries[I].Key.TargetType.Kind <> okUnicodeString then
              raise EArgumentException.Create(
                  TopazMessage(tmStructuredLogMapsMustUseStringKeys));
            if TopazIsRedacted(UnicodeString(Map.Entries[I].Key.Data), ARedactedKeys) then
              continue;
            if FieldObj.IndexOfName(UnicodeString(Map.Entries[I].Key.Data)) >= 0 then
              FieldObj.Delete(FieldObj.IndexOfName(UnicodeString(Map.Entries[I].Key.Data)));
            FieldObj.Add(UnicodeString(Map.Entries[I].Key.Data),
              TopazObjectToJSON(Map.Entries[I].Value));
          end;
      end;
      Obj.Add('fields', FieldObj);
      FieldObj := nil;
    finally
      FieldObj.Free;
    end;
    Result := TopazUTF8Decode(Obj.AsJSON);
  finally
    Obj.Free;
  end;
end;

function TopazLogRecordText(AMilliseconds: Int64; const ALevel, AMessage: UnicodeString;
  const AFields: TTopazLogFields; const ARedactedKeys: TTopazLogStrings;
  AExtraFields: TTopazXObject): UnicodeString;
var
  Stamp: TDateTime;
  Level: UnicodeString;
  I, J: SizeInt;
  Map: TTopazXTypeMapData;
  Value: TTopazXObject;
  Key: UnicodeString;
  HasOverride: Boolean;
begin
  Stamp := UnixToDateTime(AMilliseconds div 1000, False);
  Level := TopazUpperCase(ALevel);
  while Length(Level) < 5 do
    Level := Level + ' ';
  Result := UnicodeString(FormatDateTime('yyyy"-"mm"-"dd hh":"nn":"ss', Stamp) +
    '.' + Format('%.3d', [AMilliseconds mod 1000])) + ' ' + Level + ' ' + AMessage;
  for I := 0 to High(AFields) do begin
    if TopazIsRedacted(AFields[I].Key, ARedactedKeys) then
      continue;
    HasOverride := False;
    if (AExtraFields <> nil) and (AExtraFields.TypData is TTopazXTypeMapData) then begin
      Map := TTopazXTypeMapData(AExtraFields.TypData);
      for J := 0 to High(Map.Entries) do
        if (Map.Entries[J].Key <> nil) and
          (UnicodeString(Map.Entries[J].Key.Data) = AFields[I].Key) then begin
          HasOverride := True;
          break;
        end;
    end;
    if HasOverride then
      continue;
    Result := Result + ' ' + AFields[I].Key + '=' +
      TopazValueAsJsonText(AFields[I].Value);
  end;
  if AExtraFields = nil then
    exit;
  if not (AExtraFields.TypData is TTopazXTypeMapData) then
    raise EArgumentException.Create(TopazMessage(tmLogFieldsExpectsAMapOfStructuredFields));
  Map := TTopazXTypeMapData(AExtraFields.TypData);
  for I := 0 to High(Map.Entries) do
    if Map.Entries[I].Key <> nil then begin
      if Map.Entries[I].Key.Typ.Kind <> okUnicodeString then
        raise EArgumentException.Create(TopazMessage(tmStructuredLogMapsMustUseStringKeys));
      Value := Map.Entries[I].Value;
      Key := UnicodeString(Map.Entries[I].Key.Data);
      if TopazIsRedacted(Key, ARedactedKeys) then
        continue;
      Result := Result + ' ' + Key + '=' +
        TopazValueAsJsonText(Value);
    end;
end;

procedure TopazWriteSink(ASink: TTopazLogSinkData; const ALine: UnicodeString);
var
  Stream: TFileStream;
  Bytes: RawByteString;
  I: SizeInt;
begin
  ASink.Lock.Acquire;
  try
    case ASink.Kind of
      tlskConsole: ConsoleWriteLine(ALine);
      tlskMemory: begin
        I := Length(ASink.Lines);
        SetLength(ASink.Lines, I + 1);
        ASink.Lines[I] := ALine;
      end;
      tlskFile: begin
        Bytes := UTF8Encode(ALine + LineEnding);
        if FileExists(UTF8Encode(ASink.Path)) then
          Stream := TFileStream.Create(UTF8Encode(ASink.Path), fmOpenReadWrite or fmShareDenyNone)
        else
          Stream := TFileStream.Create(UTF8Encode(ASink.Path), fmCreate or fmShareDenyNone);
        try
          Stream.Seek(0, soEnd);
          if Length(Bytes) > 0 then
            Stream.WriteBuffer(Bytes[1], Length(Bytes));
        finally
          Stream.Free;
        end;
      end;
    end;
  finally
    ASink.Lock.Release;
  end;
end;

function RandomGeneratorNew(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  TopazSeedGenerator(TTopazRandomGeneratorData(AArguments[0].TypData),
    QWord(TTopazXTypeInteger(AArguments[1].TargetType).AsLongInteger(AArguments[1])));
  AResult := AArguments[0];
  Result := True;
end;

function RandomGeneratorNext(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := TTopazXObject(NewNatural(AVM, 
    TopazNextRandom(TTopazRandomGeneratorData(AArguments[0].TypData))));
  Result := True;
end;

function RandomGeneratorClone(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
  GeneratorType: TTopazXType;
  I: SizeInt;
begin
  VM := TTopazXVirtualMachine(AVM);
  GeneratorType := TTopazXType(VM.Modules[Hash('CORE.RANDOM')].Types[Hash('RANDOMGENERATOR')]);
  AResult := TopazNewObject(VM, GeneratorType);
  VM.GC.AddRoot(AResult);
  try
    for I := 0 to 3 do
      TTopazRandomGeneratorData(AResult.TypData).State[I] :=
        TTopazRandomGeneratorData(AArguments[0].TypData).State[I];
  finally
    VM.GC.RemoveRoot(AResult);
  end;
  Result := True;
end;

{$push}{$Q-}{$R-}
function RandomGeneratorNextInt(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  MinValue, MaxValue: Int64;
  Span, Offset: QWord;
begin
  MinValue := TTopazXTypeInteger(AArguments[1].TargetType).AsLongInteger(AArguments[1]);
  MaxValue := TTopazXTypeInteger(AArguments[2].TargetType).AsLongInteger(AArguments[2]);
  if MinValue > MaxValue then
    raise EArgumentException.Create(TopazMessage(tmNextIntMinimumMustNotExceedMaximum));
  Span := QWord(MaxValue) - QWord(MinValue) + 1;
  Offset := TopazRandomBounded(TTopazRandomGeneratorData(AArguments[0].TypData), Span);
  AResult := SysInt(AVM, Int64(QWord(MinValue) + Offset));
  Result := True;
end;
{$pop}

function RandomGeneratorNextFloat(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Value: Double;
begin
  Value := Double(TopazNextRandom(TTopazRandomGeneratorData(AArguments[0].TypData)) shr 11) *
    (1.0 / 9007199254740992.0);
  AResult := TTopazXObject(NewDouble(AVM, Value));
  Result := True;
end;

function RandomGeneratorBetween(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  MinValue, MaxValue, Value: Double;
begin
  MinValue := PDouble(AArguments[1].Data)^;
  MaxValue := PDouble(AArguments[2].Data)^;
  if IsNan(MinValue) or IsNan(MaxValue) or
    IsInfinite(MinValue) or IsInfinite(MaxValue) or (MinValue >= MaxValue) then
    raise EArgumentException.Create(
        TopazMessage(tmFloatIntervalMustHaveFiniteStrictlyIncreasing));
  Value := Double(TopazNextRandom(TTopazRandomGeneratorData(AArguments[0].TypData)) shr 11) /
    9007199254740992.0;
  Value := MinValue * (1.0 - Value) + MaxValue * Value;
  if (Value >= MaxValue) and (MinValue < MaxValue) then
    Value := MinValue;
  AResult := TTopazXObject(NewDouble(AVM, Value));
  Result := True;
end;

function RandomGeneratorFill(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TTopazXTypeArrayData;
  VM: TTopazXVirtualMachine;
  I: SizeInt;
begin
  if not (AArguments[1].TypData is TTopazXTypeArrayData) then
    raise EArgumentException.Create(TopazMessage(tmFillExpectsABytesArray));
  Data := TTopazXTypeArrayData(AArguments[1].TypData);
  VM := TTopazXVirtualMachine(AVM);
  for I := 0 to Data.Size - 1 do
    Data[I] := TTopazXObject(VM.CreateObjectTinyNatural(Byte(TopazNextRandom(
      TTopazRandomGeneratorData(AArguments[0].TypData)) shr 56)));
  AResult := AArguments[1];
  Result := True;
end;

function RandomGeneratorShuffle(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TTopazXTypeArrayData;
  I, J: SizeInt;
  Swap: TTopazXObject;
begin
  if not (AArguments[1].TypData is TTopazXTypeArrayData) then
    raise EArgumentException.Create(TopazMessage(tmShuffleExpectsAnArray));
  Data := TTopazXTypeArrayData(AArguments[1].TypData);
  for I := Data.Size - 1 downto 1 do begin
    J := SizeInt(TopazRandomBounded(TTopazRandomGeneratorData(AArguments[0].TypData), QWord(I + 1)));
    Swap := Data[I];
    Data[I] := Data[J];
    Data[J] := Swap;
  end;
  AResult := AArguments[1];
  Result := True;
end;

function RandomGeneratorChoice(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TTopazXTypeArrayData;
  I: SizeInt;
begin
  if not (AArguments[1].TypData is TTopazXTypeArrayData) then
    raise EArgumentException.Create(TopazMessage(tmChoiceExpectsAnArray));
  Data := TTopazXTypeArrayData(AArguments[1].TypData);
  if Data.Size = 0 then
    raise EArgumentException.Create(TopazMessage(tmChoiceCannotSelectFromAnEmptyArray));
  I := SizeInt(TopazRandomBounded(TTopazRandomGeneratorData(AArguments[0].TypData), QWord(Data.Size)));
  AResult := Data[I];
  Result := True;
end;

function LoggerNew(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := AArguments[0];
  Result := True;
end;

function LoggerAddSink(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  TopazLoggerAddSink(TTopazLoggerData(AArguments[0].TypData), AArguments[1]);
  Result := True;
end;

function LoggerSetFormatter(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TTopazLoggerData;
begin
  if not (AArguments[1].TypData is TTopazLogFormatterData) then
    raise EArgumentException.Create(TopazMessage(tmSetFormatterExpectsAFormatterComponent));
  Data := TTopazLoggerData(AArguments[0].TypData);
  Data.Lock.Acquire;
  try
    Data.Host.RemoveChild(Data.Formatter);
    Data.Formatter := AArguments[1];
    Data.Host.AddChild(Data.Formatter);
  finally
    Data.Lock.Release;
  end;
  Result := True;
end;

function LoggerSetClock(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TTopazLoggerData;
begin
  if not (AArguments[1].TypData is TTopazClockData) then
    raise EArgumentException.Create(TopazMessage(tmSetClockExpectsAClockComponent));
  Data := TTopazLoggerData(AArguments[0].TypData);
  Data.Lock.Acquire;
  try
    Data.Host.RemoveChild(Data.Clock);
    Data.Clock := AArguments[1];
    Data.Host.AddChild(Data.Clock);
  finally
    Data.Lock.Release;
  end;
  Result := True;
end;

function LoggerGetMinimumLevel(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TTopazLoggerData;
  MinimumLevel: Integer;
begin
  Data := TTopazLoggerData(AArguments[0].TypData);
  Data.Lock.Acquire;
  try
    MinimumLevel := Data.MinimumLevel;
  finally
    Data.Lock.Release;
  end;
  AResult := SysStr(AVM, TopazLogLevelName(MinimumLevel));
  Result := True;
end;

function LoggerSetMinimumLevel(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  with TTopazLoggerData(AArguments[0].TypData) do begin
    Lock.Acquire;
    try
      MinimumLevel := TopazLogLevel(UnicodeString(AArguments[1].Data));
    finally
      Lock.Release;
    end;
  end;
  Result := True;
end;

function LoggerWithField(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
  LoggerType: TTopazXType;
  ParentData, ChildData: TTopazLoggerData;
  I: SizeInt;
begin
  VM := TTopazXVirtualMachine(AVM);
  LoggerType := TTopazXType(VM.Modules[Hash('CORE.LOGGING')].Types[Hash('LOGGER')]);
  AResult := TopazNewObject(VM, LoggerType);
  VM.GC.AddRoot(AResult);
  try
    ParentData := TTopazLoggerData(AArguments[0].TypData);
    ParentData.Lock.Acquire;
    try
      ChildData := TTopazLoggerData(AResult.TypData);
      ChildData.MinimumLevel := ParentData.MinimumLevel;
      ChildData.RedactedKeys := Copy(ParentData.RedactedKeys);
      ChildData.Formatter := ParentData.Formatter;
      ChildData.Clock := ParentData.Clock;
      if ChildData.Formatter <> nil then
        AResult.AddChild(ChildData.Formatter);
      if ChildData.Clock <> nil then
        AResult.AddChild(ChildData.Clock);
      for I := 0 to High(ParentData.Sinks) do
        TopazLoggerAddSink(ChildData, ParentData.Sinks[I]);
      for I := 0 to High(ParentData.Fields) do begin
        TopazAppendField(ChildData.Fields, ParentData.Fields[I].Key, ParentData.Fields[I].Value);
        AResult.AddChild(ParentData.Fields[I].Value);
      end;
      TopazAppendField(ChildData.Fields, UnicodeString(AArguments[1].Data), AArguments[2]);
      AResult.AddChild(AArguments[2]);
    finally
      ParentData.Lock.Release;
    end;
  finally
    VM.GC.RemoveRoot(AResult);
  end;
  Result := True;
end;

procedure LoggerWrite(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  const ALevel, AMessage: UnicodeString; AExtraFields: TTopazXObject);
var
  Data: TTopazLoggerData;
  Level: Integer;
  Line: UnicodeString;
  I: SizeInt;
  Milliseconds: Int64;
  IsJson: Boolean;
begin
  Level := TopazLogLevel(ALevel);
  Data := TTopazLoggerData(AArguments[0].TypData);
  Data.Lock.Acquire;
  try
    if Level < Data.MinimumLevel then
      exit;
    Milliseconds := TopazClockMilliseconds(Data.Clock);
    IsJson := (Data.Formatter <> nil) and
      (Data.Formatter.TypData is TTopazLogFormatterData) and
      (TTopazLogFormatterData(Data.Formatter.TypData).Kind = tlfkJson);
    if IsJson then
      Line := TopazLogRecordJSON(Milliseconds, TopazLogLevelName(Level),
        AMessage, Data.Fields, Data.RedactedKeys, AExtraFields)
    else
      Line := TopazLogRecordText(Milliseconds, TopazLogLevelName(Level),
        AMessage, Data.Fields, Data.RedactedKeys, AExtraFields);
    for I := 0 to High(Data.Sinks) do
      TopazWriteSink(TTopazLogSinkData(Data.Sinks[I].TypData), Line);
  finally
    Data.Lock.Release;
  end;
end;

function LoggerLog(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  LoggerWrite(AVM, AArguments, UnicodeString(AArguments[1].Data),
    UnicodeString(AArguments[2].Data), nil);
  Result := True;
end;

function LoggerLogFields(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  LoggerWrite(AVM, AArguments, UnicodeString(AArguments[1].Data),
    UnicodeString(AArguments[2].Data), AArguments[3]);
  Result := True;
end;

function LoggerTrace(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  LoggerWrite(AVM, AArguments, 'Trace', UnicodeString(AArguments[1].Data), nil);
  Result := True;
end;

function LoggerDebug(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  LoggerWrite(AVM, AArguments, 'Debug', UnicodeString(AArguments[1].Data), nil);
  Result := True;
end;

function LoggerInfo(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  LoggerWrite(AVM, AArguments, 'Info', UnicodeString(AArguments[1].Data), nil);
  Result := True;
end;

function LoggerWarn(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  LoggerWrite(AVM, AArguments, 'Warn', UnicodeString(AArguments[1].Data), nil);
  Result := True;
end;

function LoggerError(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  LoggerWrite(AVM, AArguments, 'Error', UnicodeString(AArguments[1].Data), nil);
  Result := True;
end;

function LoggerFatal(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  LoggerWrite(AVM, AArguments, 'Fatal', UnicodeString(AArguments[1].Data), nil);
  Result := True;
end;

function LoggerInfoFields(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  LoggerWrite(AVM, AArguments, 'Info', UnicodeString(AArguments[1].Data), AArguments[2]);
  Result := True;
end;

procedure SystemMessageToTopaz(const ALevel, AMessage: UnicodeString);
var
  Arguments: TTopazXObjectArray;
  Message: UnicodeString;
  Prefix: UnicodeString;
begin
  Message := AMessage;
  for Prefix in ['Warning: ', 'Error: ', 'error: '] do
    if Copy(Message, 1, Length(Prefix)) = Prefix then
      Delete(Message, 1, Length(Prefix));
  Message := '[system] ' + Message;
  if Assigned(TopazSystemLogger) then begin
    Arguments := nil;
    SetLength(Arguments, 1);
    Arguments[0] := TopazSystemLogger;
    LoggerWrite(TopazSystemLoggerVM, Arguments, ALevel, Message, nil);
  end else
    TopazSystemLogRaw(TopazLogRecordText(TopazClockMilliseconds(nil),
      TopazLogLevelName(TopazLogLevel(ALevel)), Message, nil, nil, nil));
end;

function LoggerCaptureSystemMessages(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Root: TTopazXObject;
begin
  Root := TTopazXVirtualMachine(AVM).Modules[Hash('CORE.LOGGING')].ModuleObject;
  Root.AddChild(AArguments[0]);
  TopazSystemLogger := AArguments[0];
  TopazSystemLoggerVM := AVM;
  TopazSystemLogSink := @SystemMessageToTopaz;
  TopazSystemLogStart(True);
  Result := True;
end;

function LogSinkNew(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  if TTopazLogSinkData(AArguments[0].TypData).Kind = tlskFile then
    TTopazLogSinkData(AArguments[0].TypData).Path := UnicodeString(AArguments[1].Data);
  AResult := AArguments[0];
  Result := True;
end;

function LogSinkGetCount(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TTopazLogSinkData;
  Count: SizeInt;
begin
  Data := TTopazLogSinkData(AArguments[0].TypData);
  Data.Lock.Acquire;
  try
    Count := Length(Data.Lines);
  finally
    Data.Lock.Release;
  end;
  AResult := SysInt(AVM, Count);
  Result := True;
end;

function LogSinkGetLine(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TTopazLogSinkData;
  Index: Int64;
begin
  Data := TTopazLogSinkData(AArguments[0].TypData);
  Index := TTopazXTypeInteger(AArguments[1].TargetType).AsLongInteger(AArguments[1]);
  Data.Lock.Acquire;
  try
    if (Index < 0) or (Index >= Length(Data.Lines)) then
      raise EArgumentOutOfRangeException.Create(TopazMessage(tmMemorySinkLineIndexIsOutOf));
    AResult := SysStr(AVM, Data.Lines[Index]);
  finally
    Data.Lock.Release;
  end;
  Result := True;
end;

function LogSinkClear(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  TTopazLogSinkData(AArguments[0].TypData).Lock.Acquire;
  try
    SetLength(TTopazLogSinkData(AArguments[0].TypData).Lines, 0);
  finally
    TTopazLogSinkData(AArguments[0].TypData).Lock.Release;
  end;
  Result := True;
end;

function ClockNew(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  TTopazClockData(AArguments[0].TypData).Milliseconds :=
    TTopazXTypeInteger(AArguments[1].TargetType).AsLongInteger(AArguments[1]);
  AResult := AArguments[0];
  Result := True;
end;

function ClockNow(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SysInt(AVM, TopazClockMilliseconds(AArguments[0]));
  Result := True;
end;

function RandomBytes(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Count: Int64;
  Bytes: array of Byte;
  Data: TTopazXTypeArrayData;
  VM: TTopazXVirtualMachine;
  I: SizeInt;
  Stream: TFileStream;
  Status: LongInt;
begin
  Count := TTopazXTypeInteger(AArguments[0].TargetType).AsLongInteger(AArguments[0]);
  if (Count < 0) or (Count > High(SizeInt)) then
    raise EArgumentException.Create(
        TopazMessage(tmRandomBytesCountIsOutsideSupportedRange));
  {$ifdef Windows}
  if QWord(Count) > High(LongWord) then
    raise EArgumentException.Create(
        TopazMessage(tmRandomBytesCountExceedsTheWindowsEntropyProvider));
  {$endif}
  SetLength(Bytes, SizeInt(Count));
  if Length(Bytes) > 0 then begin
    {$if defined(Windows)}
    Status := BCryptGenRandom(nil, @Bytes[0], Length(Bytes), $00000002);
    if Status < 0 then
      raise EInOutError.Create(
          TopazMessage(tmBCryptGenRandomFailedWithStatus, [Status]));
    {$elseif defined(Unix)}
    Stream := TFileStream.Create('/dev/urandom', fmOpenRead or fmShareDenyNone);
    try
      Stream.ReadBuffer(Bytes[0], Length(Bytes));
    finally
      Stream.Free;
    end;
    {$else}
    raise EInOutError.Create(TopazMessage(tmNoOperatingSystemSecureEntropyProviderIs));
    {$endif}
  end;
  VM := TTopazXVirtualMachine(AVM);
  AResult := TopazNewObject(VM, TTopazXType(VM.GetGlobalType(Hash('BYTES'))));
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

{ TTopazRandomGeneratorData }

function TTopazRandomGeneratorData.Clone(
  ANewHost: TTopazXObject): TTopazXObjectTypData;
var
  I: SizeInt;
begin
  Result := TTopazRandomGeneratorData.Create(ANewHost);
  for I := 0 to 3 do
    TTopazRandomGeneratorData(Result).State[I] := State[I];
end;

{ TTopazLoggerData }

constructor TTopazLoggerData.Create(AObject: TTopazXObject);
begin
  inherited Create(AObject);
  MinimumLevel := 0;
  Lock := TCriticalSection.Create;
end;

destructor TTopazLoggerData.Destroy;
begin
  Lock.Free;
  inherited Destroy;
end;

function TTopazLoggerData.Clone(ANewHost: TTopazXObject): TTopazXObjectTypData;
var
  I: SizeInt;
begin
  Result := TTopazLoggerData.Create(ANewHost);
  TTopazLoggerData(Result).MinimumLevel := MinimumLevel;
  TTopazLoggerData(Result).Fields := Copy(Fields);
  TTopazLoggerData(Result).RedactedKeys := Copy(RedactedKeys);
  TTopazLoggerData(Result).Sinks := Copy(Sinks);
  TTopazLoggerData(Result).Formatter := Formatter;
  TTopazLoggerData(Result).Clock := Clock;
  if Formatter <> nil then
    ANewHost.AddChild(Formatter);
  if Clock <> nil then
    ANewHost.AddChild(Clock);
  for I := 0 to High(Sinks) do
    ANewHost.AddChild(Sinks[I]);
  for I := 0 to High(Fields) do
    ANewHost.AddChild(Fields[I].Value);
end;

{ TTopazLogSinkData }

constructor TTopazLogSinkData.Create(AObject: TTopazXObject);
begin
  inherited Create(AObject);
  Lock := TCriticalSection.Create;
  Lines := nil;
  Path := '';
end;

destructor TTopazLogSinkData.Destroy;
begin
  Lock.Free;
  inherited Destroy;
end;

function TTopazLogSinkData.Clone(ANewHost: TTopazXObject): TTopazXObjectTypData;
var
  I: SizeInt;
begin
  Result := TTopazLogSinkData.Create(ANewHost);
  TTopazLogSinkData(Result).Kind := Kind;
  TTopazLogSinkData(Result).Path := Path;
  TTopazLogSinkData(Result).Lines := Copy(Lines);
  for I := 0 to High(Lines) do
    TTopazLogSinkData(Result).Lines[I] := Lines[I];
end;

{ TTopazLogFormatterData }

function TTopazLogFormatterData.Clone(
  ANewHost: TTopazXObject): TTopazXObjectTypData;
begin
  Result := TTopazLogFormatterData.Create(ANewHost);
  TTopazLogFormatterData(Result).Kind := Kind;
end;

{ TTopazClockData }

function TTopazClockData.Clone(ANewHost: TTopazXObject): TTopazXObjectTypData;
begin
  Result := TTopazClockData.Create(ANewHost);
  TTopazClockData(Result).Fixed := Fixed;
  TTopazClockData(Result).Milliseconds := Milliseconds;
end;

{ TTopazXTypeRandomGenerator }

constructor TTopazXTypeRandomGenerator.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;
  FVM := AVM;
  FCustomName := 'RANDOMGENERATOR';
  FSourceName := 'RandomGenerator';
  DocComment := 'Seeded xoshiro256** generator with independent state.';
end;

procedure TTopazXTypeRandomGenerator.Setup;
var
  IntegerType, DoubleType, AutoType: TTopazXType;
begin
  inherited Setup;
  IntegerType := VM.BasicTypeByKind(okInt64);
  DoubleType := VM.BasicTypeByKind(okDouble);
  AutoType := VM.BasicTypeByKind(okAuto);
  NativeMethod(Self, 'New', @RandomGeneratorNew, Self, ['Seed'], [IntegerType], 0, True);
  NativeMethod(Self, 'NextUInt64', @RandomGeneratorNext, VM.BasicTypeByKind(okQWord), [], []);
  NativeMethod(Self, 'Clone', @RandomGeneratorClone, Self, [], []);
  NativeMethod(Self, 'NextInt', @RandomGeneratorNextInt, IntegerType,
    ['Minimum', 'Maximum'], [IntegerType, IntegerType]);
  NativeMethod(Self, 'NextFloat', @RandomGeneratorNextFloat, DoubleType, [], []);
  NativeMethod(Self, 'FloatBetween', @RandomGeneratorBetween, DoubleType,
    ['Minimum', 'Maximum'], [DoubleType, DoubleType]);
  NativeMethod(Self, 'Fill', @RandomGeneratorFill, TTopazXType(VM.GetGlobalType(Hash('BYTES'))),
    ['Bytes'], [TTopazXType(VM.GetGlobalType(Hash('BYTES')))]);
  NativeMethod(Self, 'Shuffle', @RandomGeneratorShuffle, AutoType, ['Items'], [AutoType]);
  NativeMethod(Self, 'Choice', @RandomGeneratorChoice, AutoType, ['Items'], [AutoType]);
end;

procedure TTopazXTypeRandomGenerator.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);
  AObject.TypData := TTopazRandomGeneratorData.Create(AObject);
  TopazSeedGenerator(TTopazRandomGeneratorData(AObject.TypData), 0);
end;

procedure TTopazXTypeRandomGenerator.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;
  inherited FinalizeObject(AObject);
end;

function TTopazXTypeRandomGenerator.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

{ TTopazXTypeLogger }

constructor TTopazXTypeLogger.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;
  FVM := AVM;
  FCustomName := 'LOGGER';
  FSourceName := 'Logger';
  DocComment := 'Structured logger with composable sinks, formatter and clock.';
end;

procedure TTopazXTypeLogger.Setup;
var
  StringType, AutoType, IntegerType: TTopazXType;
begin
  inherited Setup;
  StringType := VM.BasicTypeByKind(okUnicodeString);
  AutoType := VM.BasicTypeByKind(okAuto);
  IntegerType := VM.BasicTypeByKind(okInt64);
  NativeMethod(Self, 'New', @LoggerNew, Self, [], [], 0, True);
  NativeMethod(Self, 'AddSink', @LoggerAddSink, nil, ['Sink'], [AutoType]);
  NativeMethod(Self, 'SetFormatter', @LoggerSetFormatter, nil, ['Formatter'], [AutoType]);
  NativeMethod(Self, 'SetClock', @LoggerSetClock, nil, ['Clock'], [AutoType]);
  NativeProperty(VM, Self, 'MinimumLevel', StringType,
    @LoggerGetMinimumLevel, @LoggerSetMinimumLevel);
  NativeMethod(Self, 'WithField', @LoggerWithField, Self,
    ['Key', 'Value'], [StringType, AutoType]);
  NativeMethod(Self, 'Log', @LoggerLog, nil, ['Level', 'Message'], [StringType, StringType]);
  NativeMethod(Self, 'LogFields', @LoggerLogFields, nil,
    ['Level', 'Message', 'Fields'], [StringType, StringType, AutoType]);
  NativeMethod(Self, 'Trace', @LoggerTrace, nil, ['Message'], [StringType]);
  NativeMethod(Self, 'Debug', @LoggerDebug, nil, ['Message'], [StringType]);
  NativeMethod(Self, 'Info', @LoggerInfo, nil, ['Message'], [StringType]);
  NativeMethod(Self, 'Warn', @LoggerWarn, nil, ['Message'], [StringType]);
  NativeMethod(Self, 'Error', @LoggerError, nil, ['Message'], [StringType]);
  NativeMethod(Self, 'Fatal', @LoggerFatal, nil, ['Message'], [StringType]);
  NativeMethod(Self, 'InfoFields', @LoggerInfoFields, nil,
    ['Message', 'Fields'], [StringType, AutoType]);
  NativeMethod(Self, 'Redact', @LoggerRedact, nil, ['Key'], [StringType]);
  NativeMethod(Self, 'CaptureSystemMessages', @LoggerCaptureSystemMessages, nil, [], []);
end;

procedure TTopazXTypeLogger.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);
  AObject.TypData := TTopazLoggerData.Create(AObject);
end;

procedure TTopazXTypeLogger.FinalizeObject(AObject: TTopazXObject);
begin
  if AObject = TopazSystemLogger then begin
    TopazSystemLogger := nil;
    TopazSystemLoggerVM := nil;
  end;
  AObject.TypData.Free;
  AObject.TypData := nil;
  inherited FinalizeObject(AObject);
end;

function TTopazXTypeLogger.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

{ TTopazXTypeLogSink }

constructor TTopazXTypeLogSink.Create(AVM: TTopazXVirtualMachine;
  ASinkKind: TTopazLogSinkKind; const AName: UnicodeString);
begin
  inherited Create;
  FVM := AVM;
  FCustomName := TopazUpperCase(AName);
  FSourceName := AName;
  FSinkKind := ASinkKind;
end;

procedure TTopazXTypeLogSink.Setup;
var
  StringType, IntegerType: TTopazXType;
begin
  inherited Setup;
  StringType := VM.BasicTypeByKind(okUnicodeString);
  IntegerType := VM.BasicTypeByKind(okInt64);
  if FSinkKind = tlskFile then
    NativeMethod(Self, 'New', @LogSinkNew, Self, ['Path'], [StringType], 0, True)
  else
    NativeMethod(Self, 'New', @LogSinkNew, Self, [], [], 0, True);
  if FSinkKind = tlskMemory then begin
    NativeProperty(VM, Self, 'Count', IntegerType, @LogSinkGetCount, nil);
    NativeMethod(Self, 'Line', @LogSinkGetLine, StringType, ['Index'], [IntegerType]);
    NativeMethod(Self, 'Clear', @LogSinkClear, nil, [], []);
  end;
end;

procedure TTopazXTypeLogSink.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);
  AObject.TypData := TTopazLogSinkData.Create(AObject);
  TTopazLogSinkData(AObject.TypData).Kind := FSinkKind;
end;

procedure TTopazXTypeLogSink.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;
  inherited FinalizeObject(AObject);
end;

function TTopazXTypeLogSink.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

{ TTopazXTypeLogFormatter }

constructor TTopazXTypeLogFormatter.Create(AVM: TTopazXVirtualMachine;
  AFormatKind: TTopazLogFormatKind; const AName: UnicodeString);
begin
  inherited Create;
  FVM := AVM;
  FCustomName := TopazUpperCase(AName);
  FSourceName := AName;
  FFormatKind := AFormatKind;
end;

procedure TTopazXTypeLogFormatter.Setup;
begin
  inherited Setup;
  NativeMethod(Self, 'New', @LoggerNew, Self, [], [], 0, True);
end;

procedure TTopazXTypeLogFormatter.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);
  AObject.TypData := TTopazLogFormatterData.Create(AObject);
  TTopazLogFormatterData(AObject.TypData).Kind := FFormatKind;
end;

procedure TTopazXTypeLogFormatter.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;
  inherited FinalizeObject(AObject);
end;

function TTopazXTypeLogFormatter.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

{ TTopazXTypeClock }

constructor TTopazXTypeClock.Create(AVM: TTopazXVirtualMachine;
  AFixed: Boolean; const AName: UnicodeString);
begin
  inherited Create;
  FVM := AVM;
  FCustomName := TopazUpperCase(AName);
  FSourceName := AName;
  FFixed := AFixed;
end;

procedure TTopazXTypeClock.Setup;
var
  IntegerType: TTopazXType;
begin
  inherited Setup;
  IntegerType := VM.BasicTypeByKind(okInt64);
  if FFixed then
    NativeMethod(Self, 'New', @ClockNew, Self, ['Milliseconds'], [IntegerType], 0, True)
  else
    NativeMethod(Self, 'New', @LoggerNew, Self, [], [], 0, True);
  NativeMethod(Self, 'Now', @ClockNow, IntegerType, [], []);
end;

procedure TTopazXTypeClock.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);
  AObject.TypData := TTopazClockData.Create(AObject);
  TTopazClockData(AObject.TypData).Fixed := FFixed;
end;

procedure TTopazXTypeClock.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;
  inherited FinalizeObject(AObject);
end;

function TTopazXTypeClock.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

procedure RegisterServiceComponents(AVM: TTopazVirtualMachineBase);
var
  VM: TTopazXVirtualMachine absolute AVM;
  Typ: TTopazXType;
begin
  Typ := TTopazXTypeRandomGenerator.Create(VM);
  Typ.Setup;
  VM.Modules[Hash('CORE.RANDOM')].AddType(Typ);

  TopazSystemLogSink := @SystemMessageToTopaz;
  Typ := TTopazXTypeLogger.Create(VM);
  Typ.Setup;
  VM.Modules[Hash('CORE.LOGGING')].AddType(Typ);
  Typ := TTopazXTypeLogSink.Create(VM, tlskConsole, 'ConsoleSink');
  Typ.Setup;
  VM.Modules[Hash('CORE.LOGGING')].AddType(Typ);
  Typ := TTopazXTypeLogSink.Create(VM, tlskFile, 'FileSink');
  Typ.Setup;
  VM.Modules[Hash('CORE.LOGGING')].AddType(Typ);
  Typ := TTopazXTypeLogSink.Create(VM, tlskMemory, 'MemorySink');
  Typ.Setup;
  VM.Modules[Hash('CORE.LOGGING')].AddType(Typ);
  Typ := TTopazXTypeLogFormatter.Create(VM, tlfkText, 'TextFormatter');
  Typ.Setup;
  VM.Modules[Hash('CORE.LOGGING')].AddType(Typ);
  Typ := TTopazXTypeLogFormatter.Create(VM, tlfkJson, 'JsonFormatter');
  Typ.Setup;
  VM.Modules[Hash('CORE.LOGGING')].AddType(Typ);
  Typ := TTopazXTypeClock.Create(VM, False, 'SystemClock');
  Typ.Setup;
  VM.Modules[Hash('CORE.LOGGING')].AddType(Typ);
  Typ := TTopazXTypeClock.Create(VM, True, 'FixedClock');
  Typ.Setup;
  VM.Modules[Hash('CORE.LOGGING')].AddType(Typ);

  SysAddFunc(AVM, 'CORE.CRYPTO', 'RandomBytes', @RandomBytes,
    ['Count'], [VM.BasicTypeByKind(okInt64)],
    TTopazXType(VM.GetGlobalType(Hash('BYTES'))));
end;

