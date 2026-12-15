{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type

  { TTopazValueData }

  TTopazValueData = class(TTopazXObjectTypData)
  public
    Number: Int64;
    Decimal: TTopazDecimal;
    Date: TTopazDate;
    Time: TTopazTime;
    DateTime: TTopazDateTime;
    Valid: Boolean;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TTopazValueType }

  TTopazValueType = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine; const AName: UnicodeString); reintroduce;
    procedure Setup; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function DefaultValue: TTopazXObject; override;
    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    function Cast(AObject: TTopazXObject; AType: TTopazXType;
      out ACasted: TTopazXObject): Boolean; override;
    function Compare(AThisTyped, AAnother: TTopazXObject): TValueRelationship; override;
    function ObjectHash(AObject: TTopazXObject): UInt64; override;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray): UnicodeString; override;
  end;

{ TTopazValueData }

function TTopazValueData.Clone(ANewHost: TTopazXObject): TTopazXObjectTypData;
var
  D: TTopazValueData;
begin
  D := TTopazValueData.Create(ANewHost);
  D.Number := Number;
  D.Decimal := Decimal;
  D.Date := Date;
  D.Time := Time;
  D.DateTime := DateTime;
  D.Valid := Valid;
  Result := D;
end;

function ValueData(AObject: TTopazXObject): TTopazValueData;
begin
  if not Assigned(AObject) or not (AObject.TypData is TTopazValueData) then
    raise EArgumentException.Create(TopazMessage(tmExpectedAValueComponent));
  Result := TTopazValueData(AObject.TypData);
  if not Result.Valid then
    raise EInvalidOperation.Create(TopazMessage(tmValueHasNotBeenInitialized));
end;

function ValueInteger(const AArguments: TTopazXObjectArray; AIndex: SizeInt;
  AMin, AMax: Int64): Integer;
var
  N: Int64;
begin
  N := SysIntArg(AArguments, AIndex);
  if (N < AMin) or (N > AMax) then
    raise ERangeError.Create(TopazMessage(tmValueArgumentOutOfRange));
  Result := Integer(N);
end;

function ValueRounding(const AText: UnicodeString): TTopazRoundingMode;
var
  S: UnicodeString;
begin
  S := TopazUpperCase(AText);
  if S = 'TOEVEN' then
    Result := trmToEven
  else if S = 'AWAYFROMZERO' then
    Result := trmAwayFromZero
  else if S = 'TOWARDZERO' then
    Result := trmTowardZero
  else if S = 'FLOOR' then
    Result := trmFloor
  else if S = 'CEILING' then
    Result := trmCeiling
  else
    raise EArgumentException.Create(TopazMessage(tmUnknownDecimalRoundingMode));
end;

function ValueNewDecimal(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  D: TTopazValueData;
begin
  D := TTopazValueData(AArguments[0].TypData);
  D.Decimal := TTopazDecimal.Parse(UTF8Encode(TextArg(AArguments, 1)),
    ValueInteger(AArguments, 2, 1, 18), ValueInteger(AArguments, 3, 0, 18),
    ValueRounding(TextArg(AArguments, 4)));
  D.Valid := True;
  AResult := AArguments[0];
  Result := True;
end;

function ValueNewNumber(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  D: TTopazValueData;
begin
  D := TTopazValueData(AArguments[0].TypData);
  D.Number := SysIntArg(AArguments, 1);
  D.Valid := True;
  AResult := AArguments[0];
  Result := True;
end;

function ValueNewDate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  D: TTopazValueData;
begin
  D := TTopazValueData(AArguments[0].TypData);
  D.Date := TTopazDate.Create(ValueInteger(AArguments, 1, 1, 9999),
    ValueInteger(AArguments, 2, 1, 12), ValueInteger(AArguments, 3, 1, 31));
  D.Valid := True;
  AResult := AArguments[0];
  Result := True;
end;

function ValueNewTime(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  D: TTopazValueData;
begin
  D := TTopazValueData(AArguments[0].TypData);
  D.Time := TTopazTime.Create(ValueInteger(AArguments, 1, 0, 23),
    ValueInteger(AArguments, 2, 0, 59), ValueInteger(AArguments, 3, 0, 59),
    SysIntArg(AArguments, 4));
  D.Valid := True;
  AResult := AArguments[0];
  Result := True;
end;

function ValueNewDateTime(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  D: TTopazValueData;
begin
  D := TTopazValueData(AArguments[0].TypData);
  D.DateTime := TTopazDateTime.Create(ValueInteger(AArguments, 1, 1, 9999),
    ValueInteger(AArguments, 2, 1, 12), ValueInteger(AArguments, 3, 1, 31),
    ValueInteger(AArguments, 4, 0, 23), ValueInteger(AArguments, 5, 0, 59),
    ValueInteger(AArguments, 6, 0, 59), SysIntArg(AArguments, 7));
  D.Valid := True;
  AResult := AArguments[0];
  Result := True;
end;

function ValueNewDateTimeParts(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  D: TTopazValueData;
begin
  D := TTopazValueData(AArguments[0].TypData);
  D.DateTime.Date := ValueData(AArguments[1]).Date;
  D.DateTime.Time := ValueData(AArguments[2]).Time;
  D.Valid := True;
  AResult := AArguments[0];
  Result := True;
end;

{ Reads a value as text: calendar values as ISO text, the others as numbers. }
function ValueAsText(AObject: TTopazXObject): UnicodeString;
var
  D: TTopazValueData;
  S: string;
begin
  D := ValueData(AObject);
  case AObject.Typ.SourceName of
    'Decimal': S := D.Decimal.ToString;
    'Date': S := D.Date.ToString;
    'Time': S := D.Time.ToString;
    'DateTime': S := D.DateTime.ToString;
  else
    S := IntToStr(D.Number);
  end;
  Result := UnicodeString(S);
end;

{ Instant.Now: nanoseconds since 1970-01-01 in UTC, with millisecond precision. }
function ValueInstantNow(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  D: TTopazValueData;
begin
  D := TTopazValueData(AArguments[0].TypData);
  D.Number := Round((LocalTimeToUniversal(SysUtils.Now) - EncodeDate(1970, 1, 1)) * 86400000) *
    Int64(1000000);
  D.Valid := True;
  AResult := AArguments[0];
  Result := True;
end;

function ValueNow(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  D: TTopazValueData;
  Moment: TDateTime;
  Year, Month, Day, Hour, Minute, Second, Millisecond: Word;
begin
  Moment := SysUtils.Now;
  DecodeDate(Moment, Year, Month, Day);
  DecodeTime(Moment, Hour, Minute, Second, Millisecond);
  D := TTopazValueData(AArguments[0].TypData);
  case AArguments[0].Typ.SourceName of
    'Date': D.Date := TTopazDate.Create(Year, Month, Day);
    'Time': D.Time := TTopazTime.Create(Hour, Minute, Second, Int64(Millisecond) * 1000000);
    'DateTime': D.DateTime := TTopazDateTime.Create(Year, Month, Day,
      Hour, Minute, Second, Int64(Millisecond) * 1000000);
  else
    raise EArgumentException.Create(TopazMessage(tmACurrentCalendarValueRequiresDateTime));
  end;
  D.Valid := True;
  AResult := AArguments[0];
  Result := True;
end;

function ValueDateTimePart(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject;
  const APart: UnicodeString): Boolean;
var
  Target: TTopazXType;
begin
  Target := TTopazXVirtualMachine(AVM).Modules[Hash('CORE.DATETIME')].Types[Hash(APart)];
  if not AArguments[0].PerformCast(Target, AResult) then
    raise EArgumentException.Create(TopazMessage(tmDateAndTimeExtractionRequiresDateTime));
  Result := True;
end;

function ValueGetDate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := ValueDateTimePart(AVM, AArguments, AResult, 'DATE');
end;

function ValueGetTime(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := ValueDateTimePart(AVM, AArguments, AResult, 'TIME');
end;

function ValueText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SysStr(AVM, ValueAsText(AArguments[0]));
  Result := True;
end;

function ValueNanos(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := SysInt(AVM, ValueData(AArguments[0]).Number);
  Result := True;
end;

function ValueFormat(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  D: TTopazValueData;
  Pattern, Text: UnicodeString;
begin
  D := ValueData(AArguments[0]);
  Pattern := TextArg(AArguments, 1);
  case AArguments[0].Typ.SourceName of
    'Date': Text := D.Date.Format(Pattern);
    'Time': Text := D.Time.Format(Pattern);
    'DateTime': Text := D.DateTime.Format(Pattern);
  else
    raise EArgumentException.Create(TopazMessage(tmFormattingRequiresACalendarDateOrTime));
  end;
  AResult := SysStr(AVM, Text);
  Result := True;
end;

function ValueResult(AVM: TTopazVirtualMachineBase; AType: TTopazXType): TTopazXObject;
begin
  Result := TTopazXObject.New(TTopazXVirtualMachine(AVM), AType);
  TTopazValueData(Result.TypData).Valid := True;
end;

function ValueDecimalAdd(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  V: TTopazDecimal;
begin
  V := ValueData(AArguments[0]).Decimal.Add(ValueData(AArguments[1]).Decimal,
    ValueRounding(TextArg(AArguments, 2)));
  AResult := ValueResult(AVM, AArguments[0].Typ);
  TTopazValueData(AResult.TypData).Decimal := V;
  Result := True;
end;

function ValueDecimalSubtract(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  V: TTopazDecimal;
begin
  V := ValueData(AArguments[0]).Decimal.Subtract(ValueData(AArguments[1]).Decimal,
    ValueRounding(TextArg(AArguments, 2)));
  AResult := ValueResult(AVM, AArguments[0].Typ);
  TTopazValueData(AResult.TypData).Decimal := V;
  Result := True;
end;

function ValueDecimalMultiply(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  V: TTopazDecimal;
begin
  V := ValueData(AArguments[0]).Decimal.Multiply(ValueData(AArguments[1]).Decimal,
    ValueRounding(TextArg(AArguments, 2)));
  AResult := ValueResult(AVM, AArguments[0].Typ);
  TTopazValueData(AResult.TypData).Decimal := V;
  Result := True;
end;

function ValueDecimalDivide(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  V: TTopazDecimal;
begin
  V := ValueData(AArguments[0]).Decimal.Divide(ValueData(AArguments[1]).Decimal,
    ValueRounding(TextArg(AArguments, 2)));
  AResult := ValueResult(AVM, AArguments[0].Typ);
  TTopazValueData(AResult.TypData).Decimal := V;
  Result := True;
end;

function ValueNumberAdd(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  N: Int64;
begin
  N := TopazCheckedAdd(ValueData(AArguments[0]).Number, ValueData(AArguments[1]).Number);
  AResult := ValueResult(AVM, AArguments[0].Typ);
  TTopazValueData(AResult.TypData).Number := N;
  Result := True;
end;

function ValueNumberSubtract(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  A, B, N: Int64;
begin
  A := ValueData(AArguments[0]).Number;
  B := ValueData(AArguments[1]).Number;
  N := TopazCheckedSubtract(A, B);
  if AArguments[0].Typ.SourceName = 'Instant' then
    AResult := ValueResult(AVM, TTopazXVirtualMachine(AVM).Modules[Hash('CORE.DATETIME')].Types[
      Hash('DURATION')])
  else
    AResult := ValueResult(AVM, AArguments[0].Typ);
  TTopazValueData(AResult.TypData).Number := N;
  Result := True;
end;

function ValueDateAddDays(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  D: TTopazDate;
  Moment: TTopazDateTime;
begin
  if AArguments[0].Typ.SourceName = 'Date' then begin
    D := ValueData(AArguments[0]).Date.AddDays(SysIntArg(AArguments, 1));
    AResult := ValueResult(AVM, AArguments[0].Typ);
    TTopazValueData(AResult.TypData).Date := D;
  end else begin
    Moment := ValueData(AArguments[0]).DateTime.AddDays(SysIntArg(AArguments, 1));
    AResult := ValueResult(AVM, AArguments[0].Typ);
    TTopazValueData(AResult.TypData).DateTime := Moment;
  end;
  Result := True;
end;

function ValueDateAddMonths(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  D: TTopazDate;
begin
  D := ValueData(AArguments[0]).Date.AddMonths(SysIntArg(AArguments, 1),
    Boolean(AArguments[2].Data^));
  AResult := ValueResult(AVM, AArguments[0].Typ);
  TTopazValueData(AResult.TypData).Date := D;
  Result := True;
end;

function ValueDateAddYears(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  D: TTopazDate;
begin
  D := ValueData(AArguments[0]).Date.AddYears(SysIntArg(AArguments, 1),
    Boolean(AArguments[2].Data^));
  AResult := ValueResult(AVM, AArguments[0].Typ);
  TTopazValueData(AResult.TypData).Date := D;
  Result := True;
end;

function ValueArithmetic(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject;
  ASubtract: Boolean): Boolean;
var
  VM: TTopazXVirtualMachine;
  LeftType, RightType, DurationType: TTopazXType;
  Left, Right: TTopazValueData;
  Offset, Number: Int64;
  Natural: QWord;
  Day: TTopazDate;
  Clock: TTopazTime;
  Moment: TTopazDateTime;
begin
  VM := TTopazXVirtualMachine(AVM);
  LeftType := AArguments[0].TargetType.WithoutAlias;
  RightType := AArguments[1].TargetType.WithoutAlias;
  DurationType := VM.Modules[Hash('CORE.DATETIME')].Types[Hash('DURATION')];
  Left := ValueData(AArguments[0]);
  if ASubtract and (RightType = LeftType) and (LeftType.SourceName <> 'Duration') then begin
    Right := ValueData(AArguments[1]);
    case LeftType.SourceName of
      'Date': begin
        AResult := SysInt(AVM, Left.Date.DayNumber - Right.Date.DayNumber);
        exit(True);
      end;
      'Time': Number := Left.Time.NanosecondsSinceMidnight - Right.Time.NanosecondsSinceMidnight;
      'DateTime': Number := Left.DateTime.DifferenceNanoseconds(Right.DateTime);
      'Instant': Number := TopazCheckedSubtract(Left.Number, Right.Number);
    else
      raise EArgumentException.Create(TopazMessage(tmUnsupportedTemporalSubtraction));
    end;
    AResult := ValueResult(AVM, DurationType);
    TTopazValueData(AResult.TypData).Number := Number;
    exit(True);
  end;

  if LeftType.SourceName = 'Date' then begin
    if RightType is TTopazXTypeInteger then
      Offset := TTopazXTypeInteger(RightType).AsLongInteger(AArguments[1])
    else if RightType is TTopazXTypeNatural then begin
      Natural := TTopazXTypeNatural(RightType).AsLongNatural(AArguments[1]);
      if Natural > QWord(High(Int64)) then
        raise ERangeError.Create(TopazMessage(tmDateDayOffsetExceedsSigned64Bit));
      Offset := Int64(Natural);
    end else
      raise EArgumentException.Create(
          TopazMessage(tmDateArithmeticRequiresIntegerDaysOrDate));

    if ASubtract then
      Day := TopazDateFromDayNumber(TopazCheckedSubtract(Left.Date.DayNumber, Offset))
    else
      Day := Left.Date.AddDays(Offset);
    AResult := ValueResult(AVM, LeftType);
    TTopazValueData(AResult.TypData).Date := Day;
    exit(True);
  end;

  if RightType <> DurationType then
    raise EArgumentException.Create(
      TopazMessage(tmTemporalArithmeticRequiresDurationOrSubtractionOf));
  Right := ValueData(AArguments[1]);
  case LeftType.SourceName of
    'Time': begin
      if ASubtract then
        Clock := Left.Time.SubtractNanoseconds(Right.Number)
      else
        Clock := Left.Time.AddNanoseconds(Right.Number);
      AResult := ValueResult(AVM, LeftType);
      TTopazValueData(AResult.TypData).Time := Clock;
    end;
    'DateTime': begin
      if ASubtract then
        Moment := Left.DateTime.SubtractNanoseconds(Right.Number)
      else
        Moment := Left.DateTime.AddNanoseconds(Right.Number);
      AResult := ValueResult(AVM, LeftType);
      TTopazValueData(AResult.TypData).DateTime := Moment;
    end;
    'Instant', 'Duration': begin
      if ASubtract then
        Number := TopazCheckedSubtract(Left.Number, Right.Number)
      else
        Number := TopazCheckedAdd(Left.Number, Right.Number);
      AResult := ValueResult(AVM, LeftType);
      TTopazValueData(AResult.TypData).Number := Number;
    end;
  else
    raise EArgumentException.Create(TopazMessage(tmUnsupportedTemporalArithmeticType));
  end;
  Result := True;
end;

function ValueAdd(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := ValueArithmetic(AVM, AArguments, AResult, False);
end;

function ValueSubtract(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := ValueArithmetic(AVM, AArguments, AResult, True);
end;

function ValueComparison(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject;
  AOperator: TTopazSourceTokenKind): Boolean;
var
  Order: TValueRelationship;
  Answer: Boolean;
begin
  Order := AArguments[0].Compare(AArguments[1]);
  case AOperator of
    stkEqual: Answer := Order = 0;
    stkNotEqual: Answer := Order <> 0;
    stkLess: Answer := Order < 0;
    stkLessEqual: Answer := Order <= 0;
    stkGreater: Answer := Order > 0;
    stkGreaterEqual: Answer := Order >= 0;
  else
    raise EArgumentException.Create(TopazMessage(tmUnsupportedCalendarComparisonOperator));
  end;
  AResult := SysBool(AVM, Answer);
  Result := True;
end;

function ValueEqual(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := ValueComparison(AVM, AArguments, AResult, stkEqual);
end;

function ValueNotEqual(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := ValueComparison(AVM, AArguments, AResult, stkNotEqual);
end;

function ValueLess(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := ValueComparison(AVM, AArguments, AResult, stkLess);
end;

function ValueLessEqual(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := ValueComparison(AVM, AArguments, AResult, stkLessEqual);
end;

function ValueGreater(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := ValueComparison(AVM, AArguments, AResult, stkGreater);
end;

function ValueGreaterEqual(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := ValueComparison(AVM, AArguments, AResult, stkGreaterEqual);
end;

{ TTopazValueType }

constructor TTopazValueType.Create(AVM: TTopazXVirtualMachine; const AName: UnicodeString);
begin
  inherited Create;
  FVM := AVM;
  FCustomName := TopazUpperCase(AName);
  FSourceName := AName;
end;

procedure TTopazValueType.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);
  AObject.TypData := TTopazValueData.Create(AObject);
end;

procedure TTopazValueType.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;
  inherited FinalizeObject(AObject);
end;

function TTopazValueType.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

function TTopazValueType.CompatibileWith(const AType: TTopazXType):
  TTopazXTypeCompabilityLevel;
var
  Target: TTopazXType;
begin
  Target := AType.WithoutAlias;
  if (SourceName = 'DateTime') and (Target is TTopazValueType) and
    ((Target.SourceName = 'Date') or (Target.SourceName = 'Time')) then
    exit(tclSimilar);

  Result := inherited CompatibileWith(Target);
end;

function TTopazValueType.AsString(AObject: TTopazXObject;
  var ASeen: TTopazXObjectArray): UnicodeString;
begin
  Result := ValueAsText(AObject);
end;

function TTopazValueType.Cast(AObject: TTopazXObject; AType: TTopazXType;
  out ACasted: TTopazXObject): Boolean;
var
  Source: TTopazValueData;
begin
  AType := AType.WithoutAlias;
  if AType is TTopazXTypeString then begin
    ACasted := SysStr(VM, ValueAsText(AObject));
    exit(True);
  end;
  if (SourceName <> 'DateTime') or not (AType is TTopazValueType) or
    ((AType.SourceName <> 'Date') and (AType.SourceName <> 'Time')) then
    exit(inherited Cast(AObject, AType, ACasted));

  Source := ValueData(AObject);
  ACasted := ValueResult(VM, AType);
  if AType.SourceName = 'Date' then
    TTopazValueData(ACasted.TypData).Date := Source.DateTime.Date
  else
    TTopazValueData(ACasted.TypData).Time := Source.DateTime.Time;
  Result := True;
end;

function TTopazValueType.Compare(AThisTyped, AAnother: TTopazXObject):
  TValueRelationship;
var
  Left, Right: TTopazValueData;
begin
  if (SourceName <> 'Date') and (SourceName <> 'Time') and
    (SourceName <> 'DateTime') then
    exit(inherited Compare(AThisTyped, AAnother));
  if not Assigned(AAnother) or (AAnother.TargetType.WithoutAlias <> Self) then
    raise EArgumentException.Create(
      TopazMessage(tmCalendarComparisonsRequireMatchingTypesExtractDate));

  Left := ValueData(AThisTyped);
  Right := ValueData(AAnother);
  case SourceName of
    'Date': Result := Math.CompareValue(Left.Date.DayNumber, Right.Date.DayNumber);
    'Time': Result := Math.CompareValue(Left.Time.NanosecondsSinceMidnight,
      Right.Time.NanosecondsSinceMidnight);
  else begin
    Result := Math.CompareValue(Left.DateTime.Date.DayNumber, Right.DateTime.Date.DayNumber);
    if Result = 0 then
      Result := Math.CompareValue(Left.DateTime.Time.NanosecondsSinceMidnight,
        Right.DateTime.Time.NanosecondsSinceMidnight);
  end;
  end;
end;

function TTopazValueType.ObjectHash(AObject: TTopazXObject): UInt64;
var
  D: TTopazValueData;
  Text: string;
begin
  if (SourceName <> 'Date') and (SourceName <> 'Time') and
    (SourceName <> 'DateTime') then
    exit(inherited ObjectHash(AObject));

  D := ValueData(AObject);
  case SourceName of
    'Date': Text := D.Date.ToString;
    'Time': Text := D.Time.ToString;
  else
    Text := D.DateTime.ToString;
  end;
  Result := Hash(SourceName + ':' + UnicodeString(Text));
end;

procedure TTopazValueType.Setup;
var
  S, I, B, DurationType, DateType, TimeType: TTopazXType;

  procedure OperatorMethod(AOperator: TTopazSourceTokenKind;
    ACode: TTopazXFunctionOverloadCodePtr; AReturn: TTopazXType);
  var
    Proto: TTopazFunctionPrototype;
    Overload: TTopazXFunctionInbuiltOverload;
    List: TTopazXFunctionOverloads;
  begin
    Proto := TTopazFunctionPrototype.Create([fpfInbuilt, fpfPublic], AReturn);
    Proto.AddParam('Left', TTopazFunctionPrototypeParamProperty.Create(Self, prfConst));
    Proto.AddParam('Right', TTopazFunctionPrototypeParamProperty.Create(
      VM.BasicTypeByKind(okAuto), prfConst));
    Proto.UpdateHash;
    Overload := TTopazXFunctionInbuiltOverload.Create(ACode, 'TemporalOperator');
    Overload.Prototype := Proto;
    List := TTopazXFunctionOverloads.Create;
    List.Add(Overload);
    Operators[AOperator] := List;
  end;

begin
  inherited Setup;
  S := VM.BasicTypeByKind(okUnicodeString);
  I := VM.BasicTypeByKind(okInt64);
  B := VM.BasicTypeByKind(okBoolean);
  DurationType := VM.Modules[Hash('CORE.DATETIME')].Types[Hash('DURATION')];
  DateType := VM.Modules[Hash('CORE.DATETIME')].Types[Hash('DATE')];
  TimeType := VM.Modules[Hash('CORE.DATETIME')].Types[Hash('TIME')];
  NativeMethod(Self, 'ToString', @ValueText, S, [], []);
  if (SourceName = 'Date') or (SourceName = 'Time') or
    (SourceName = 'DateTime') then begin
    NativeMethod(Self, 'Format', @ValueFormat, S, ['Pattern'], [S]);
    OperatorMethod(stkEqual, @ValueEqual, B);
    OperatorMethod(stkNotEqual, @ValueNotEqual, B);
    OperatorMethod(stkDifference, @ValueNotEqual, B);
    OperatorMethod(stkLess, @ValueLess, B);
    OperatorMethod(stkLessEqual, @ValueLessEqual, B);
    OperatorMethod(stkGreater, @ValueGreater, B);
    OperatorMethod(stkGreaterEqual, @ValueGreaterEqual, B);
  end;
  if (SourceName = 'Date') or (SourceName = 'Time') or
    (SourceName = 'DateTime') or (SourceName = 'Instant') or
    (SourceName = 'Duration') then begin
    OperatorMethod(stkPlus, @ValueAdd, VM.BasicTypeByKind(okAuto));
    OperatorMethod(stkMinus, @ValueSubtract, VM.BasicTypeByKind(okAuto));
  end;
  if SourceName = 'Decimal' then begin
    NativeMethod(Self, 'New', @ValueNewDecimal, Self,
      ['Text', 'Precision', 'Scale', 'Rounding'], [S, I, I, S], 0, True);
    NativeMethod(Self, 'Add', @ValueDecimalAdd, Self, ['Other', 'Rounding'], [Self, S]);
    NativeMethod(Self, 'Subtract', @ValueDecimalSubtract, Self, ['Other', 'Rounding'], [Self, S]);
    NativeMethod(Self, 'Multiply', @ValueDecimalMultiply, Self, ['Other', 'Rounding'], [Self, S]);
    NativeMethod(Self, 'Divide', @ValueDecimalDivide, Self, ['Other', 'Rounding'], [Self, S]);
  end else if (SourceName = 'Duration') or (SourceName = 'Instant') then begin
    NativeMethod(Self, 'New', @ValueNewNumber, Self, ['Nanoseconds'], [I], 0, True);
    if SourceName <> 'Duration' then
      NativeMethod(Self, 'Now', @ValueInstantNow, Self, [], [], 0, True);
    NativeMethod(Self, 'Nanoseconds', @ValueNanos, I, [], []);
    NativeMethod(Self, 'Add', @ValueNumberAdd, Self, ['Duration'], [DurationType]);
    NativeMethod(Self, 'Subtract', @ValueNumberSubtract, DurationType, ['Other'], [Self]);
  end else if SourceName = 'Date' then begin
    NativeMethod(Self, 'Today', @ValueNow, Self, [], [], 0, True);
    NativeMethod(Self, 'New', @ValueNewDate, Self, ['Year', 'Month', 'Day'], [I, I, I], 0, True);
    NativeMethod(Self, 'AddDays', @ValueDateAddDays, Self, ['Days'], [I]);
    NativeMethod(Self, 'AddMonths', @ValueDateAddMonths, Self, ['Months', 'Clamp'], [I, B]);
    NativeMethod(Self, 'AddYears', @ValueDateAddYears, Self, ['Years', 'Clamp'], [I, B]);
  end else if SourceName = 'Time' then begin
    NativeMethod(Self, 'Now', @ValueNow, Self, [], [], 0, True);
    NativeMethod(Self, 'New', @ValueNewTime, Self,
      ['Hour', 'Minute', 'Second', 'Nanosecond'], [I, I, I, I], 0, True);
  end else if SourceName = 'DateTime' then begin
    NativeMethod(Self, 'Now', @ValueNow, Self, [], [], 0, True);
    NativeMethod(Self, 'New', @ValueNewDateTime, Self,
      ['Year', 'Month', 'Day', 'Hour', 'Minute', 'Second', 'Nanosecond'],
      [I, I, I, I, I, I, I], 0, True);
    NativeMethod(Self, 'New', @ValueNewDateTimeParts, Self,
      ['Date', 'Time'], [DateType, TimeType], 0, True);
    NativeProperty(VM, Self, 'Date', DateType, @ValueGetDate, nil);
    NativeProperty(VM, Self, 'Time', TimeType, @ValueGetTime, nil);
    NativeMethod(Self, 'AddDays', @ValueDateAddDays, Self, ['Days'], [I]);
  end;
end;

procedure RegisterValueComponents(AVM: TTopazVirtualMachineBase);
const
  Names: array[0..5] of UnicodeString = ('Decimal', 'Duration', 'Instant',
    'Date', 'Time', 'DateTime');
var
  VM: TTopazXVirtualMachine absolute AVM;
  Types: array[0..5] of TTopazValueType;
  I: SizeInt;
begin
  for I := Low(Names) to High(Names) do begin
    Types[I] := TTopazValueType.Create(VM, Names[I]);
    if I = 0 then
      VM.Modules[Hash('CORE.TYPES')].AddType(Types[I])
    else
      VM.Modules[Hash('CORE.DATETIME')].AddType(Types[I]);
  end;
  for I := Low(Types) to High(Types) do
    Types[I].Setup;
end;
