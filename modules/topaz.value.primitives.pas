{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

unit Topaz.Value.Primitives;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  SysUtils, Math, Topaz.ErrorMessages;

type

  { TTopazRoundingMode }

  TTopazRoundingMode = (trmToEven, trmAwayFromZero, trmTowardZero,
    trmFloor, trmCeiling);

  { TTopazDecimal }

  TTopazDecimal = record
    Coefficient: Int64;
    Precision: Byte;
    Scale: Byte;
    class function Parse(const AText: string; APrecision, AScale: Byte;
      ARounding: TTopazRoundingMode): TTopazDecimal; static;
    function ToString: string;
    function Add(const AValue: TTopazDecimal;
      ARounding: TTopazRoundingMode): TTopazDecimal;
    function Subtract(const AValue: TTopazDecimal;
      ARounding: TTopazRoundingMode): TTopazDecimal;
    function Multiply(const AValue: TTopazDecimal;
      ARounding: TTopazRoundingMode): TTopazDecimal;
    function Divide(const AValue: TTopazDecimal;
      ARounding: TTopazRoundingMode): TTopazDecimal;
  end;

  { TTopazDate }

  TTopazDate = record
    Year: Word;
    Month: Word;
    Day: Word;
    class function Create(AYear, AMonth, ADay: Integer): TTopazDate; static;
    function AddDays(ADays: Int64): TTopazDate;
    function AddMonths(AMonths: Int64; AClamp: Boolean): TTopazDate;
    function AddYears(AYears: Int64; AClamp: Boolean): TTopazDate;
    function DayNumber: Int64;
    function ToString: string;
    function Format(const APattern: UnicodeString): UnicodeString;
  end;

  { TTopazTime }

  TTopazTime = record
    Hour: Byte;
    Minute: Byte;
    Second: Byte;
    Nanosecond: LongWord;
    class function Create(AHour, AMinute, ASecond: Integer;
      ANanosecond: Int64): TTopazTime; static;
    function NanosecondsSinceMidnight: Int64;
    function AddNanoseconds(ANanoseconds: Int64): TTopazTime;
    function SubtractNanoseconds(ANanoseconds: Int64): TTopazTime;
    function ToString: string;
    function Format(const APattern: UnicodeString): UnicodeString;
  end;

  { TTopazDateTime }

  TTopazDateTime = record
    Date: TTopazDate;
    Time: TTopazTime;
    class function Create(AYear, AMonth, ADay, AHour, AMinute, ASecond: Integer;
      ANanosecond: Int64): TTopazDateTime; static;
    function AddDays(ADays: Int64): TTopazDateTime;
    function AddNanoseconds(ANanoseconds: Int64): TTopazDateTime;
    function SubtractNanoseconds(ANanoseconds: Int64): TTopazDateTime;
    function DifferenceNanoseconds(const AOther: TTopazDateTime): Int64;
    function ToString: string;
    function Format(const APattern: UnicodeString): UnicodeString;
  end;

function TopazPow10(AExponent: Byte): Int64;
function TopazRoundQuotient(ANumerator, ADenominator: Int64;
  ARounding: TTopazRoundingMode): Int64;
function TopazIsLeapYear(AYear: Integer): Boolean;
function TopazDaysInMonth(AYear, AMonth: Integer): Integer;
function TopazDateFromDayNumber(ADayNumber: Int64): TTopazDate;
function TopazCheckedAdd(A, B: Int64): Int64;
function TopazCheckedSubtract(A, B: Int64): Int64;
function TopazCheckedMultiply(A, B: Int64): Int64;

implementation

const
  NanosecondsPerSecond = Int64(1000000000);
  NanosecondsPerMinute = Int64(60) * NanosecondsPerSecond;
  NanosecondsPerHour = Int64(60) * NanosecondsPerMinute;
  NanosecondsPerDay = Int64(24) * NanosecondsPerHour;

function FormatTemporal(const ADate: TTopazDate; const ATime: TTopazTime;
  AHasDate, AHasTime: Boolean; const APattern: UnicodeString): UnicodeString;
const
  MonthNames: array[1..12] of UnicodeString = ('January', 'February', 'March',
    'April', 'May', 'June', 'July', 'August', 'September', 'October',
    'November', 'December');
  DayNames: array[0..6] of UnicodeString = ('Monday', 'Tuesday', 'Wednesday',
    'Thursday', 'Friday', 'Saturday', 'Sunday');
var
  I, Start, Count: SizeInt;
  Token: WideChar;
  Text: UnicodeString;
  Closed: Boolean;

  function Number(AValue: LongWord; AWidth: SizeInt): UnicodeString;
  begin
    Result := UnicodeString(IntToStr(AValue));
    if Length(Result) < AWidth then
      Result := UnicodeString(StringOfChar('0', AWidth - Length(Result))) + Result;
  end;

  procedure CheckToken(AAvailable: Boolean; AMaxWidth: SizeInt);
  begin
    if not AAvailable then
      raise EArgumentException.Create(
          TopazMessage(tmFormatTokenRequiresUnavailableFields, [UTF8Encode(Copy(APattern, Start, Count))]));
    if Count > AMaxWidth then
      raise EArgumentException.Create(
          TopazMessage(tmUnsupportedTemporalFormatTokenWidth, [UTF8Encode(Copy(APattern, Start, Count))]));
  end;

begin
  if AHasDate then
    TTopazDate.Create(ADate.Year, ADate.Month, ADate.Day);
  if AHasTime then
    TTopazTime.Create(ATime.Hour, ATime.Minute, ATime.Second, ATime.Nanosecond);

  Result := '';
  I := 1;
  while I <= Length(APattern) do begin
    Token := APattern[I];
    if Token = '''' then begin
      Inc(I);
      if (I <= Length(APattern)) and (APattern[I] = '''') then begin
        Result := Result + '''';
        Inc(I);
        continue;
      end;

      Closed := False;
      while I <= Length(APattern) do begin
        if APattern[I] = '''' then begin
          Inc(I);
          if (I > Length(APattern)) or (APattern[I] <> '''') then begin
            Closed := True;
            break;
          end;
        end;
        Result := Result + APattern[I];
        Inc(I);
      end;
      if not Closed then
        raise EArgumentException.Create(
            TopazMessage(tmUnterminatedQuotedTemporalFormatLiteral));
      continue;
    end;

    if ((Token < 'A') or (Token > 'Z')) and
      ((Token < 'a') or (Token > 'z')) then begin
      case Token of
        '[', ']', '{', '}', '#':
          raise EArgumentException.Create(
              TopazMessage(tmUnsupportedReservedTemporalFormatCharacter));
      end;
      Result := Result + Token;
      Inc(I);
      continue;
    end;

    Start := I;
    repeat
      Inc(I);
    until (I > Length(APattern)) or (APattern[I] <> Token);
    Count := I - Start;
    case Token of
      'y', 'u': begin
        CheckToken(AHasDate, 4);
        if Count = 2 then
          Text := Number(ADate.Year mod 100, 2)
        else
          Text := Number(ADate.Year, Count);
      end;
      'M': begin
        CheckToken(AHasDate, 4);
        if Count <= 2 then
          Text := Number(ADate.Month, Count)
        else if Count = 3 then
          Text := Copy(MonthNames[ADate.Month], 1, 3)
        else
          Text := MonthNames[ADate.Month];
      end;
      'd': begin
        CheckToken(AHasDate, 2);
        Text := Number(ADate.Day, Count);
      end;
      'E': begin
        CheckToken(AHasDate, 4);
        Text := DayNames[ADate.DayNumber mod 7];
        if Count < 4 then
          Text := Copy(Text, 1, 3);
      end;
      'H', 'h': begin
        CheckToken(AHasTime, 2);
        if Token = 'H' then
          Text := Number(ATime.Hour, Count)
        else if ATime.Hour mod 12 = 0 then
          Text := Number(12, Count)
        else
          Text := Number(ATime.Hour mod 12, Count);
      end;
      'm': begin
        CheckToken(AHasTime, 2);
        Text := Number(ATime.Minute, Count);
      end;
      's': begin
        CheckToken(AHasTime, 2);
        Text := Number(ATime.Second, Count);
      end;
      'S': begin
        CheckToken(AHasTime, 9);
        Text := Copy(Number(ATime.Nanosecond, 9), 1, Count);
      end;
      'a': begin
        CheckToken(AHasTime, 1);
        if ATime.Hour < 12 then
          Text := 'AM'
        else
          Text := 'PM';
      end;
    else
      raise EArgumentException.Create(
          TopazMessage(tmUnsupportedTemporalFormatToken, [UTF8Encode(Copy(APattern, Start, Count))]));
    end;
    Result := Result + Text;
  end;
end;

function TopazPow10(AExponent: Byte): Int64;
var
  I: Integer;
begin
  if AExponent > 18 then
    raise ERangeError.Create(TopazMessage(tmDecimalScaleMustBeBetween0And));
  Result := 1;
  for I := 1 to AExponent do
    Result := Result * 10;
end;

function TopazCheckedAdd(A, B: Int64): Int64;
begin
  if ((B > 0) and (A > High(Int64) - B)) or
    ((B < 0) and (A < Low(Int64) - B)) then
    raise ERangeError.Create(TopazMessage(tmSigned64BitOverflow));
  Result := A + B;
end;

function TopazCheckedSubtract(A, B: Int64): Int64;
begin
  if ((B > 0) and (A < Low(Int64) + B)) or
    ((B < 0) and (A > High(Int64) + B)) then
    raise ERangeError.Create(TopazMessage(tmSigned64BitOverflow));
  Result := A - B;
end;

function TopazCheckedMultiply(A, B: Int64): Int64;
begin
  if (A = 0) or (B = 0) then
    exit(0);
  if ((A = -1) and (B = Low(Int64))) or
    ((B = -1) and (A = Low(Int64))) then
    raise ERangeError.Create(TopazMessage(tmSigned64BitOverflow));
  if A > 0 then begin
    if (B > 0) and (A > High(Int64) div B) then
      raise ERangeError.Create(TopazMessage(tmSigned64BitOverflow));
    if (B < 0) and (B < Low(Int64) div A) then
      raise ERangeError.Create(TopazMessage(tmSigned64BitOverflow));
  end else begin
    if (B > 0) and (A < Low(Int64) div B) then
      raise ERangeError.Create(TopazMessage(tmSigned64BitOverflow));
    if (B < 0) and (A < High(Int64) div B) then
      raise ERangeError.Create(TopazMessage(tmSigned64BitOverflow));
  end;
  Result := A * B;
end;

function DecimalMagnitude(AValue: Int64): UInt64;
begin
  if AValue < 0 then
    Result := UInt64(-(AValue + 1)) + 1
  else
    Result := UInt64(AValue);
end;

function DecimalAbsText(AValue: Int64): string;
begin
  Result := UIntToStr(DecimalMagnitude(AValue));
end;

function DecimalNormalize(const AValue: string): string;
var
  I: SizeInt;
begin
  I := 1;
  while (I < Length(AValue)) and (AValue[I] = '0') do
    Inc(I);
  Result := Copy(AValue, I, Length(AValue) - I + 1);
end;

function DecimalCompare(const A, B: string): Integer;
var
  LeftValue, RightValue: string;
begin
  LeftValue := DecimalNormalize(A);
  RightValue := DecimalNormalize(B);
  if Length(LeftValue) < Length(RightValue) then
    exit(-1);
  if Length(LeftValue) > Length(RightValue) then
    exit(1);
  if LeftValue < RightValue then
    Result := -1
  else if LeftValue > RightValue then
    Result := 1
  else
    Result := 0;
end;

function MultiplyDecimalString(const AValue: string; AMultiplier: SizeInt): string;
var
  I, Carry, Value: SizeInt;
begin
  if AMultiplier = 0 then
    exit('0');
  SetLength(Result, Length(AValue) + 1);
  Carry := 0;
  for I := Length(AValue) downto 1 do begin
    Value := (Ord(AValue[I]) - Ord('0')) * AMultiplier + Carry;
    Result[I + 1] := Chr(Ord('0') + Value mod 10);
    Carry := Value div 10;
  end;
  Result[1] := Chr(Ord('0') + Carry);
  Result := DecimalNormalize(Result);
end;

function MultiplyDecimalStrings(const A, B: string): string;
var
  Digits: array of Integer;
  I, J: SizeInt;
begin
  SetLength(Digits, Length(A) + Length(B) + 1);
  for I := Length(A) downto 1 do
    for J := Length(B) downto 1 do
      Inc(Digits[I + J], (Ord(A[I]) - Ord('0')) * (Ord(B[J]) - Ord('0')));
  for I := High(Digits) downto 2 do begin
    Inc(Digits[I - 1], Digits[I] div 10);
    Digits[I] := Digits[I] mod 10;
  end;
  SetLength(Result, High(Digits));
  for I := 1 to High(Digits) do
    Result[I] := Chr(Ord('0') + Digits[I]);
  Result := DecimalNormalize(Result);
end;

function DecimalSubtractText(const A, B: string): string;
var
  I, Borrow, DigitA, DigitB, Value: Integer;
begin
  if DecimalCompare(A, B) < 0 then
    raise ERangeError.Create(TopazMessage(tmInternalDecimalSubtractionUnderflow));
  SetLength(Result, Length(A));
  Borrow := 0;
  for I := Length(A) downto 1 do begin
    DigitA := Ord(A[I]) - Ord('0') - Borrow;
    if I > Length(A) - Length(B) then
      DigitB := Ord(B[I - (Length(A) - Length(B))]) - Ord('0')
    else
      DigitB := 0;
    Value := DigitA - DigitB;
    Borrow := 0;
    if Value < 0 then begin
      Inc(Value, 10);
      Borrow := 1;
    end;
    Result[I] := Chr(Ord('0') + Value);
  end;
  Result := DecimalNormalize(Result);
end;

procedure DecimalDivMod(const ANumerator, ADenominator: string;
  out AQuotient, ARemainder: string);
var
  I, Digit, Multiplier: SizeInt;
begin
  if DecimalCompare(ADenominator, '0') = 0 then
    raise EDivByZero.Create(TopazMessage(tmDivisionByZero2));
  AQuotient := '';
  ARemainder := '0';
  for I := 1 to Length(ANumerator) do begin
    ARemainder := DecimalNormalize(ARemainder + ANumerator[I]);
    Digit := 0;
    for Multiplier := 1 to 9 do begin
      if DecimalCompare(ARemainder,
        MultiplyDecimalString(ADenominator, Multiplier)) < 0 then
        break;
      Digit := Multiplier;
    end;
    if Digit > 0 then
      ARemainder := DecimalSubtractText(ARemainder,
        MultiplyDecimalString(ADenominator, Digit));
    AQuotient := AQuotient + Chr(Ord('0') + Digit);
  end;
  AQuotient := DecimalNormalize(AQuotient);
end;

function DecimalRoundText(const ANumerator, ADenominator: string;
  ANegative: Boolean; ARounding: TTopazRoundingMode): Int64;
var
  Quotient, RemainderValue: string;
  Comparison: Integer;
  RoundUp: Boolean;
  Limit: string;
  Magnitude: UInt64;
begin
  DecimalDivMod(ANumerator, ADenominator, Quotient, RemainderValue);
  RoundUp := False;
  if RemainderValue <> '0' then
    case ARounding of
      trmAwayFromZero:
        RoundUp := True;
      trmFloor:
        RoundUp := ANegative;
      trmCeiling:
        RoundUp := not ANegative;
      trmToEven: begin
        Comparison := DecimalCompare(
          MultiplyDecimalString(RemainderValue, 2), ADenominator);
        RoundUp := (Comparison > 0) or
          ((Comparison = 0) and
          ((Ord(Quotient[Length(Quotient)]) - Ord('0')) mod 2 <> 0));
      end;
    end;
  if RoundUp then begin
    if DecimalCompare(Quotient, '9223372036854775808') >= 0 then
      raise ERangeError.Create(TopazMessage(tmSigned64BitOverflow));
    Magnitude := StrToQWord(Quotient) + 1;
    Quotient := UIntToStr(Magnitude);
  end;
  if ANegative then
    Limit := '9223372036854775808'
  else
    Limit := '9223372036854775807';
  if DecimalCompare(Quotient, Limit) > 0 then
    raise ERangeError.Create(TopazMessage(tmSigned64BitOverflow));
  Magnitude := StrToQWord(Quotient);
  if ANegative then begin
    if Magnitude = UInt64(High(Int64)) + 1 then
      Result := Low(Int64)
    else
      Result := -Int64(Magnitude);
  end else
    Result := Int64(Magnitude);
end;

function TopazRoundQuotient(ANumerator, ADenominator: Int64;
  ARounding: TTopazRoundingMode): Int64;
begin
  if ADenominator = 0 then
    raise EDivByZero.Create(TopazMessage(tmDivisionByZero2));
  Result := DecimalRoundText(DecimalAbsText(ANumerator),
    DecimalAbsText(ADenominator),
    (ANumerator < 0) xor (ADenominator < 0), ARounding);
end;

function DecimalResult(ACoefficient: Int64; APrecision, AScale: Byte): TTopazDecimal;
var
  Limit: Int64;
begin
  if (APrecision < 1) or (APrecision > 18) or (AScale > APrecision) then
    raise ERangeError.Create(TopazMessage(tmDecimalPrecisionMustBe118And));
  Limit := TopazPow10(APrecision) - 1;
  if (ACoefficient > Limit) or (ACoefficient < -Limit) then
    raise ERangeError.Create(TopazMessage(tmDecimalPrecisionOverflow));
  Result.Coefficient := ACoefficient;
  Result.Precision := APrecision;
  Result.Scale := AScale;
end;

function DecimalAddText(const A, B: string): string;
var
  I, J, Digit, Carry: Integer;
begin
  I := Length(A);
  J := Length(B);
  Carry := 0;
  Result := '';

  while (I > 0) or (J > 0) or (Carry > 0) do begin
    Digit := Carry;
    if I > 0 then begin
      Inc(Digit, Ord(A[I]) - Ord('0'));
      Dec(I);
    end;
    if J > 0 then begin
      Inc(Digit, Ord(B[J]) - Ord('0'));
      Dec(J);
    end;
    Result := Chr(Ord('0') + Digit mod 10) + Result;
    Carry := Digit div 10;
  end;
  Result := DecimalNormalize(Result);
end;

function DecimalSum(const A, B: TTopazDecimal; ASubtract: Boolean;
  ARounding: TTopazRoundingMode): TTopazDecimal;
var
  CommonScale: Byte;
  Left, Right, Numerator, Denominator: string;
  LeftNegative, RightNegative, Negative: Boolean;
begin
  CommonScale := Max(A.Scale, B.Scale);
  Left := DecimalAbsText(A.Coefficient) + StringOfChar('0', CommonScale - A.Scale);
  Right := DecimalAbsText(B.Coefficient) + StringOfChar('0', CommonScale - B.Scale);
  LeftNegative := A.Coefficient < 0;
  RightNegative := (B.Coefficient < 0) xor ASubtract;

  if LeftNegative = RightNegative then begin
    Numerator := DecimalAddText(Left, Right);
    Negative := LeftNegative;
  end else if DecimalCompare(Left, Right) >= 0 then begin
    Numerator := DecimalSubtractText(Left, Right);
    Negative := LeftNegative;
  end else begin
    Numerator := DecimalSubtractText(Right, Left);
    Negative := RightNegative;
  end;

  Denominator := '1' + StringOfChar('0', CommonScale - A.Scale);
  Result := DecimalResult(DecimalRoundText(Numerator, Denominator,
    Negative, ARounding), A.Precision, A.Scale);
end;

class function TTopazDecimal.Parse(const AText: string; APrecision,
  AScale: Byte; ARounding: TTopazRoundingMode): TTopazDecimal;
var
  Text: string;
  Negative: Boolean;
  DotFound: Boolean;
  I, Digits, SourceScale: Integer;
  Value: Int64;
  CoefficientText, Denominator: string;
begin
  if (APrecision < 1) or (APrecision > 18) or (AScale > APrecision) then
    raise ERangeError.Create(TopazMessage(tmDecimalPrecisionMustBe118And));
  Text := Trim(AText);
  if Text = '' then
    raise EConvertError.Create(TopazMessage(tmEmptyDecimalValue));
  I := 1;
  Negative := False;
  if Text[I] in ['+', '-'] then begin
    Negative := Text[I] = '-';
    Inc(I);
  end;
  if I > Length(Text) then
    raise EConvertError.Create(TopazMessage(tmInvalidDecimalValue));
  DotFound := False;
  Digits := 0;
  SourceScale := 0;
  CoefficientText := '';
  for I := I to Length(Text) do begin
    if Text[I] = '.' then begin
      if DotFound then
        raise EConvertError.Create(TopazMessage(tmInvalidDecimalValue));
      DotFound := True;
      continue;
    end;
    if not (Text[I] in ['0'..'9']) then
      raise EConvertError.Create(TopazMessage(tmInvalidDecimalValue));
    CoefficientText := CoefficientText + Text[I];
    Inc(Digits);
    if DotFound then
      Inc(SourceScale);
  end;
  if Digits = 0 then
    raise EConvertError.Create(TopazMessage(tmInvalidDecimalValue));
  Denominator := '1';
  if SourceScale > AScale then
    Denominator := Denominator + StringOfChar('0', SourceScale - AScale)
  else if SourceScale < AScale then
    CoefficientText := CoefficientText + StringOfChar('0', AScale - SourceScale);
  Value := DecimalRoundText(CoefficientText, Denominator, Negative, ARounding);
  Result := DecimalResult(Value, APrecision, AScale);
end;

function TTopazDecimal.ToString: string;
var
  Digits: string;
  Negative: Boolean;
begin
  Negative := Coefficient < 0;
  if Coefficient = Low(Int64) then
    Digits := '9223372036854775808'
  else
    Digits := IntToStr(Abs(Coefficient));
  if Scale > 0 then begin
    while Length(Digits) <= Scale do
      Digits := '0' + Digits;
    Insert('.', Digits, Length(Digits) - Scale + 1);
  end;
  if Negative then
    Digits := '-' + Digits;
  Result := Digits;
end;

function TTopazDecimal.Add(const AValue: TTopazDecimal;
  ARounding: TTopazRoundingMode): TTopazDecimal;
begin
  Result := DecimalSum(Self, AValue, False, ARounding);
end;

function TTopazDecimal.Subtract(const AValue: TTopazDecimal;
  ARounding: TTopazRoundingMode): TTopazDecimal;
begin
  Result := DecimalSum(Self, AValue, True, ARounding);
end;

function TTopazDecimal.Multiply(const AValue: TTopazDecimal;
  ARounding: TTopazRoundingMode): TTopazDecimal;
var
  Product: string;
begin
  Product := MultiplyDecimalStrings(DecimalAbsText(Coefficient),
    DecimalAbsText(AValue.Coefficient));
  Result := DecimalResult(DecimalRoundText(Product,
    IntToStr(TopazPow10(AValue.Scale)),
    (Coefficient < 0) xor (AValue.Coefficient < 0), ARounding),
    Precision, Scale);
end;

function TTopazDecimal.Divide(const AValue: TTopazDecimal;
  ARounding: TTopazRoundingMode): TTopazDecimal;
var
  Numerator: string;
begin
  if AValue.Coefficient = 0 then
    raise EDivByZero.Create(TopazMessage(tmDecimalDivisionByZero));
  Numerator := DecimalAbsText(Coefficient) + StringOfChar('0', AValue.Scale);
  Result := DecimalResult(DecimalRoundText(Numerator,
    DecimalAbsText(AValue.Coefficient),
    (Coefficient < 0) xor (AValue.Coefficient < 0), ARounding),
    Precision, Scale);
end;

function TopazIsLeapYear(AYear: Integer): Boolean;
begin
  Result := (AYear mod 4 = 0) and ((AYear mod 100 <> 0) or (AYear mod 400 = 0));
end;

function TopazDaysInMonth(AYear, AMonth: Integer): Integer;
const
  MonthDays: array[1..12] of Byte = (31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31);
begin
  if (AYear < 1) or (AYear > 9999) then
    raise ERangeError.Create(TopazMessage(tmDateYearMustBeBetween1And));
  if (AMonth < 1) or (AMonth > 12) then
    raise ERangeError.Create(TopazMessage(tmDateMonthMustBeBetween1And));
  Result := MonthDays[AMonth];
  if (AMonth = 2) and TopazIsLeapYear(AYear) then
    Inc(Result);
end;

class function TTopazDate.Create(AYear, AMonth, ADay: Integer): TTopazDate;
begin
  if (AYear < 1) or (AYear > 9999) then
    raise ERangeError.Create(TopazMessage(tmDateYearMustBeBetween1And));
  if (ADay < 1) or (ADay > TopazDaysInMonth(AYear, AMonth)) then
    raise ERangeError.Create(TopazMessage(tmInvalidGregorianDate));
  Result.Year := AYear;
  Result.Month := AMonth;
  Result.Day := ADay;
end;

function TTopazDate.DayNumber: Int64;
var
  Y, M: Integer;
begin
  Y := Year - 1;
  M := Month;
  Result := Int64(365) * Y + Y div 4 - Y div 100 + Y div 400;
  case M of
    1: ;
    2: Inc(Result, 31);
    3: Inc(Result, 59);
    4: Inc(Result, 90);
    5: Inc(Result, 120);
    6: Inc(Result, 151);
    7: Inc(Result, 181);
    8: Inc(Result, 212);
    9: Inc(Result, 243);
    10: Inc(Result, 273);
    11: Inc(Result, 304);
    12: Inc(Result, 334);
  end;
  if (Month > 2) and TopazIsLeapYear(Year) then
    Inc(Result);
  Inc(Result, Day - 1);
end;

function TopazDateFromDayNumber(ADayNumber: Int64): TTopazDate;
var
  Era, DayOfEra, YearOfEra, DayOfYear, MonthPrime: Int64;
  Y, M, D: Integer;
  AdjustedDay: Int64;
begin
  if (ADayNumber < 0) or (ADayNumber > 3652058) then
    raise ERangeError.Create(TopazMessage(tmDateArithmeticOutsideSupportedYears19999));
  AdjustedDay := ADayNumber + 306;
  Era := AdjustedDay div 146097;
  DayOfEra := AdjustedDay - Era * 146097;
  YearOfEra := (DayOfEra - DayOfEra div 1460 + DayOfEra div 36524 -
    DayOfEra div 146096) div 365;
  Y := Integer(YearOfEra + Era * 400);
  DayOfYear := DayOfEra - (365 * YearOfEra + YearOfEra div 4 -
    YearOfEra div 100);
  MonthPrime := (5 * DayOfYear + 2) div 153;
  D := Integer(DayOfYear - (153 * MonthPrime + 2) div 5 + 1);
  if MonthPrime < 10 then
    M := Integer(MonthPrime + 3)
  else begin
    M := Integer(MonthPrime - 9);
    Inc(Y);
  end;
  if (Y < 1) or (Y > 9999) then
    raise ERangeError.Create(TopazMessage(tmDateArithmeticOutsideSupportedYears19999));
  Result := TTopazDate.Create(Y, M, D);
end;

function TTopazDate.AddDays(ADays: Int64): TTopazDate;
begin
  Result := TopazDateFromDayNumber(TopazCheckedAdd(DayNumber, ADays));
end;

function TTopazDate.AddMonths(AMonths: Int64; AClamp: Boolean): TTopazDate;
var
  MonthIndex: Int64;
  Y, M, D: Integer;
begin
  MonthIndex := TopazCheckedAdd((Int64(Year) - 1) * 12 + Month - 1, AMonths);
  if (MonthIndex < 0) or (MonthIndex >= 9999 * 12) then
    raise ERangeError.Create(TopazMessage(tmDateArithmeticOutsideSupportedYears19999));
  Y := Integer(MonthIndex div 12) + 1;
  M := Integer(MonthIndex mod 12) + 1;
  D := Day;
  if D > TopazDaysInMonth(Y, M) then begin
    if not AClamp then
      raise ERangeError.Create(TopazMessage(tmTargetMonthDoesNotContainTheSource));
    D := TopazDaysInMonth(Y, M);
  end;
  Result := TTopazDate.Create(Y, M, D);
end;

function TTopazDate.AddYears(AYears: Int64; AClamp: Boolean): TTopazDate;
var
  TargetYear: Int64;
  TargetDay: Integer;
begin
  TargetYear := TopazCheckedAdd(Year, AYears);
  if (TargetYear < 1) or (TargetYear > 9999) then
    raise ERangeError.Create(TopazMessage(tmDateArithmeticOutsideSupportedYears19999));
  TargetDay := Day;
  if TargetDay > TopazDaysInMonth(TargetYear, Month) then begin
    if not AClamp then
      raise ERangeError.Create(TopazMessage(tmTargetYearDoesNotContainTheSource));
    TargetDay := TopazDaysInMonth(TargetYear, Month);
  end;
  Result := TTopazDate.Create(TargetYear, Month, TargetDay);
end;

function TTopazDate.ToString: string;
begin
  Result := SysUtils.Format('%.4d-%.2d-%.2d', [Year, Month, Day]);
end;

function TTopazDate.Format(const APattern: UnicodeString): UnicodeString;
begin
  Result := FormatTemporal(Self, Default(TTopazTime), True, False, APattern);
end;

class function TTopazTime.Create(AHour, AMinute, ASecond: Integer;
  ANanosecond: Int64): TTopazTime;
begin
  if (AHour < 0) or (AHour > 23) then
    raise ERangeError.Create(TopazMessage(tmTimeHourMustBeBetween0And));
  if (AMinute < 0) or (AMinute > 59) then
    raise ERangeError.Create(TopazMessage(tmTimeMinuteMustBeBetween0And));
  if (ASecond < 0) or (ASecond > 59) then
    raise ERangeError.Create(TopazMessage(tmLeapSecondsAreNotSupported));
  if (ANanosecond < 0) or (ANanosecond >= NanosecondsPerSecond) then
    raise ERangeError.Create(TopazMessage(tmNanosecondsMustBeBetween0And999999999));
  Result.Hour := AHour;
  Result.Minute := AMinute;
  Result.Second := ASecond;
  Result.Nanosecond := ANanosecond;
end;

function TTopazTime.NanosecondsSinceMidnight: Int64;
begin
  Result := Int64(Hour) * NanosecondsPerHour +
    Int64(Minute) * NanosecondsPerMinute +
    Int64(Second) * NanosecondsPerSecond + Nanosecond;
end;

function ShiftTime(const ATime: TTopazTime; ANanoseconds: Int64;
  ASubtract: Boolean; out ADays: Int64): TTopazTime;
var
  Remainder, Value: Int64;
begin
  // Split first so subtraction never needs to negate the minimum Int64.
  ADays := ANanoseconds div NanosecondsPerDay;
  Remainder := ANanoseconds mod NanosecondsPerDay;
  if ASubtract then begin
    ADays := -ADays;
    Remainder := -Remainder;
  end;
  Value := ATime.NanosecondsSinceMidnight + Remainder;
  if Value < 0 then begin
    Dec(ADays);
    Inc(Value, NanosecondsPerDay);
  end else if Value >= NanosecondsPerDay then begin
    Inc(ADays);
    Dec(Value, NanosecondsPerDay);
  end;

  Result := TTopazTime.Create(Value div NanosecondsPerHour,
    (Value div NanosecondsPerMinute) mod 60,
    (Value div NanosecondsPerSecond) mod 60, Value mod NanosecondsPerSecond);
end;

function TTopazTime.AddNanoseconds(ANanoseconds: Int64): TTopazTime;
var
  Days: Int64;
begin
  Result := ShiftTime(Self, ANanoseconds, False, Days);
end;

function TTopazTime.SubtractNanoseconds(ANanoseconds: Int64): TTopazTime;
var
  Days: Int64;
begin
  Result := ShiftTime(Self, ANanoseconds, True, Days);
end;

function TTopazTime.ToString: string;
begin
  Result := SysUtils.Format('%.2d:%.2d:%.2d.%.9d',
    [Hour, Minute, Second, Nanosecond]);
end;

function TTopazTime.Format(const APattern: UnicodeString): UnicodeString;
begin
  Result := FormatTemporal(Default(TTopazDate), Self, False, True, APattern);
end;

class function TTopazDateTime.Create(AYear, AMonth, ADay, AHour,
  AMinute, ASecond: Integer; ANanosecond: Int64): TTopazDateTime;
begin
  Result.Date := TTopazDate.Create(AYear, AMonth, ADay);
  Result.Time := TTopazTime.Create(AHour, AMinute, ASecond, ANanosecond);
end;

function TTopazDateTime.AddDays(ADays: Int64): TTopazDateTime;
begin
  Result.Date := Date.AddDays(ADays);
  Result.Time := Time;
end;

function TTopazDateTime.AddNanoseconds(ANanoseconds: Int64): TTopazDateTime;
var
  Days: Int64;
begin
  Result.Time := ShiftTime(Time, ANanoseconds, False, Days);
  Result.Date := Date.AddDays(Days);
end;

function TTopazDateTime.SubtractNanoseconds(ANanoseconds: Int64): TTopazDateTime;
var
  Days: Int64;
begin
  Result.Time := ShiftTime(Time, ANanoseconds, True, Days);
  Result.Date := Date.AddDays(Days);
end;

function TTopazDateTime.DifferenceNanoseconds(const AOther: TTopazDateTime): Int64;
var
  Days, Nanos: Int64;
begin
  Days := Date.DayNumber - AOther.Date.DayNumber;
  Nanos := Time.NanosecondsSinceMidnight - AOther.Time.NanosecondsSinceMidnight;
  // Align signs before multiplying days to avoid a spurious intermediate overflow.
  if (Days > 0) and (Nanos < 0) then begin
    Dec(Days);
    Inc(Nanos, NanosecondsPerDay);
  end else if (Days < 0) and (Nanos > 0) then begin
    Inc(Days);
    Dec(Nanos, NanosecondsPerDay);
  end;
  Result := TopazCheckedAdd(TopazCheckedMultiply(Days, NanosecondsPerDay), Nanos);
end;

function TTopazDateTime.ToString: string;
begin
  Result := Date.ToString + 'T' + Time.ToString;
end;

function TTopazDateTime.Format(const APattern: UnicodeString): UnicodeString;
begin
  Result := FormatTemporal(Date, Time, True, True, APattern);
end;

end.
