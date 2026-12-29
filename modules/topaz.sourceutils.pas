{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Source Positions And Tokens
}

unit Topaz.SourceUtils;

{$codepage utf8}
{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, typinfo, math, Variants, Topaz.ErrorCodes,
  Topaz.ByteCode.Types, Topaz.ErrorMessages;

type

  TTopazSourceString = UnicodeString;
  PTopazSourceString = ^TTopazSourceString;
  TTopazSourceChar = UnicodeChar;
  TTopazSourceSize = SizeInt;
  TTopazSourceCoord = Integer;
  PRawByteString = ^RawByteString;
  RawPointerArray = array of Pointer;
  TBooleanArray = packed array of Boolean;
  PBooleanArray = ^TBooleanArray;
  TByteArray = packed array of Byte;
  TTopazXRuntimeCode = TTopazVirtualByteCode;
  TTopazJITCode = TByteArray;
  TVarRecArray = array of TVarRec;
  TVariantArray = array of Variant;
  TInt32Array = array of Int32;
  TSizeIntArray = array of SizeInt;

  TTopazSourceStringArray = packed array of TTopazSourceString;
  TTopazDefaultSourceStringArray = array of TTopazSourceString;

type

  { TTopazSourcePosition }

  TTopazSourcePosition = packed record
  public
    FileName, FileSource: TTopazSourceString;
    Index: TTopazSourceSize;
    Line, Column: TTopazSourceCoord;
  public
    constructor Create(ASource: TTopazSourceString; AName: TTopazSourceString = '';
      AIndex: TTopazSourceSize = 0; ALine: TTopazSourceCoord = 1;
      AColumn: TTopazSourceCoord = 0);

    procedure Next(const AChar: TTopazSourceChar = #0);
    procedure Previous(const AChar: TTopazSourceChar = #0);
    function RealIndex: TTopazSourceSize; inline;

    class operator =(a, b: TTopazSourcePosition): Boolean;
    class function Empty: TTopazSourcePosition; static;
  end;

  { TTopazXRuntimeChunk }

  TTopazXRuntimeChunk = record
  public
    Code: TTopazXRuntimeCode;
    Position: TTopazSourcePosition;
    ModuleID: UInt32;
  public
    constructor Create(ACode: TTopazXRuntimeCode; APosition: TTopazSourcePosition;
      AModuleID: UInt32 = 0);

    function IsRunnable: Boolean; inline;

    class function Empty: TTopazXRuntimeChunk; static;
  end;

  { ETopazException }

  ETopazException = class(Exception);
  ETopazExceptionClass = class of ETopazException;

  { TTopazExceptionInfo }

  TTopazExceptionInfo = record
  public
    Occured: Boolean;
    Message: TTopazSourceString;
    Code: Int64;
    Kind: ETopazExceptionClass;
  public
    procedure Clear;
  end;

  { ETopazError }

  ETopazError = class(ETopazException)
  protected
    FCatchable: Boolean;
    FCode: TTopazSourceSize;
    FCodeParams: TVariantArray;
  public
    constructor Create(const ACode: TTopazSourceSize;
      ACodeParams: array of Variant; ACatchable: Boolean = false);
    destructor Destroy; override;

    function ToString: TTopazSourceString; reintroduce; virtual;

    property Code: TTopazSourceSize read FCode;
    property CodeParams: TVariantArray read FCodeParams;
    property Catchable: Boolean read FCatchable;
  end;

  { ETopazSyntaxError }

  ETopazSyntaxError = class(ETopazError)
  private
    FEndPos: TTopazSourcePosition;
    FStartPos: TTopazSourcePosition;
  public
    constructor Create(const AStart, AEnd: TTopazSourcePosition;
      const ACode: TTopazSyntaxErrorCode; ACodeParams: array of Variant);
    destructor Destroy; override;

    function ToString: TTopazSourceString; override;

    property StartPos: TTopazSourcePosition read FStartPos write FStartPos;
    property EndPos: TTopazSourcePosition read FEndPos write FEndPos;
  end;

  { ETopazRuntimeError }

  ETopazRuntimeError = class(ETopazError)
  private
    FDocPos: TTopazSourcePosition;
    FDocPosInferred: Boolean;
  public
    constructor Create(const ACode: TTopazRuntimeErrorCode;
      ACodeParams: array of Variant); overload;
    constructor Create(const ACode: TTopazRuntimeErrorCode;
      ACodeParams: array of Variant; ADocPos: TTopazSourcePosition); overload;
    constructor Create(const ACode: TTopazRuntimeErrorCode;
      ACodeParams: array of Variant; ADocPos: TTopazSourcePosition;
      ACatchable: Boolean); overload;
    destructor Destroy; override;

    function ToString: TTopazSourceString; override;

    property DocPos: TTopazSourcePosition read FDocPos write FDocPos;
    property DocPosInferred: Boolean read FDocPosInferred write FDocPosInferred;
  end;

  { ETopazExit }

  ETopazExit = class(ETopazException)
  private
    FCode: LongInt;
  public
    constructor Create(const ACode: LongInt);

    property Code: LongInt read FCode;
  end;

  TTopazSourceTokenKind = (
      stkNone = 0,
      stkBegin, stkEnd,
      stkPlus, stkMinus, stkAsterisk, stkDivI, stkDivR, stkMod, stkPower,
      stkAt, stkCaret,
      stkShl, stkShr,
      stkRoundLeft, stkRoundRight, stkSquareLeft, stkSquareRight,
      stkCurlyLeft, stkCurlyRight, stkMapSquareLeft,
      stkDot, stkComma, stkColon, stkSemicolon, stkAssign,
      stkPlusEqual, stkMinusEqual, stkAsteriskEqual, stkDivEqual,
      stkShlEqual, stkShrEqual, stkPowEqual,
      stkNot, stkNotEqual, stkEqual, stkLess, stkGreater, stkLessEqual,
      stkGreaterEqual, stkDifference, stkIn, stkIs,
      stkAnd, stkOr, stkXor,
      stkArrow, stkRangeDots,
      stkIf, stkThen, stkFor, stkWhile, stkBreak, stkContinue,
      stkDo, stkOf, stkArray, stkMap, stkRepeat, stkUntil, stkElse, stkCase,
      stkString, stkInteger, stkFloat, stkChar, stkIdentifier, stkType,
      stkEnhancedString, stkInterpolationStart, stkInterpolationEnd,
      stkNil, stkTrue, stkFalse, stkAs,
      stkVar, stkConst, stkRef,
      stkFeature, stkComponent, stkSelf, stkVia,
      stkResult, stkExit, stkYield,
      stkFunction, stkMethod, stkConstructor, stkDestructor,
      stkOperator, stkGenerator, stkEvent,
      stkRecord, stkUnion, stkTask, stkProperty, stkGet, stkSet, stkAttribute,
      stkPrivate, stkPublic, stkStatic,
      stkDeprecated, stkExperimental, stkUnimplemented, stkPlatform, stkMessage,
      stkComment, stkDocComment, stkBreakpoint,
      stkUse, stkModule, stkPackage,
      stkRaise, stkTry, stkFinally, stkExcept, stkAsm,
      stkVarArgs, stkMapArgs, stkAsync, stkAbstract, stkExternal,
      stkInline, stkSynchronized,
      stkNilConditional, stkNilCoalescing,
      stkEOF
    );
  TTopazSourceTokenKinds = set of TTopazSourceTokenKind;

  { TTopazSourceToken }

  TTopazSourceToken = packed record
  public
    Kind: TTopazSourceTokenKind;
    StartPos, EndPos: TTopazSourcePosition;
    Term: TTopazSourceString;
  public
    constructor Create(AKind: TTopazSourceTokenKind; ATerm: TTopazSourceString;
      AStart, AEnd: TTopazSourcePosition);

    function IsDefault: Boolean;

    class operator =(a, b: TTopazSourceToken): Boolean;
    class operator <(a, b: TTopazSourceToken): Boolean;
    class operator >(a, b: TTopazSourceToken): Boolean;
    class operator :=(a: TTopazSourceToken): TTopazSourceString;
  end;

  TTopazSourceTokenArray = packed array of TTopazSourceToken;

  TTopazArrayHashFunc = function (AIndex: SizeInt): UInt32 of object;

const
  TopazOverloadableOperators = [stkPlus, stkMinus, stkAsterisk, stkDivI, stkDivR,
    stkMod, stkPower, stkShl, stkShr, stkAssign, stkNot, stkNotEqual, stkEqual,
    stkLess, stkGreater, stkLessEqual, stkGreaterEqual, stkDifference, stkIn,
    stkAnd, stkOr, stkXor];
  TopazShortAssignments = [stkPlusEqual, stkMinusEqual, stkAsteriskEqual,
    stkDivEqual, stkShlEqual, stkShrEqual, stkPowEqual];

  TopazSourceTokenAnyDirectives = [stkPrivate, stkStatic, stkAttribute];
  TopazSourceTokenFuncDirectives = [stkVarArgs, stkMapArgs, stkAsync,
    stkAbstract, stkExternal];
  TopazSourceTokenHintDirectives = [stkDeprecated, stkExperimental,
    stkUnimplemented, stkPlatform, stkMessage];
  TopazSourceTokenAnyFuncDirectives = TopazSourceTokenAnyDirectives +
    TopazSourceTokenFuncDirectives + TopazSourceTokenHintDirectives;
  TopazSourceTokenDirectives = TopazSourceTokenAnyDirectives +
    TopazSourceTokenFuncDirectives + TopazSourceTokenHintDirectives;

type

  TTopazObjectKind = (
    okNone := 0,
    okReference,
    okFeature, okInstance,
    okFunctionOverloads, okEvent, okProperty,
    okPointer,
    okByte, okWord, okLongWord, okQWord,
    okShortInt, okSmallInt, okLongInt, okInt64,
    okSingle, okDouble, okCurrency,
    okBoolean,
    okChar, okWideChar,
    okAnsiString, okWideString, okRawByteString,
    okUnicodeString, okPChar, okPWideChar,
    okEnum, okRange,
    okRecord, okUnion,
    okArray, okMap,
    okAttribute,
    okType, okMetaType,
    okTask, okAuto,
    okModule, okGenerator
  );

const
  TopazInternalObjectKinds = [okNone, okReference, okModule, okAttribute];

  operator := (t: TTopazSourceTokenKind): TTopazSourceString;
  operator * (a: TTopazSourceString; b: SizeInt): TTopazSourceString;
  operator * (b: SizeInt; a: TTopazSourceString): TTopazSourceString;
  operator * (a: AnsiString; b: SizeInt): AnsiString;
  operator * (b: SizeInt; a: AnsiString): AnsiString;
  operator ** (a, b: QWord): QWord;
  operator ** (b, e: Double): Double; inline;
  operator div (a, b: Double): Double; inline;
  operator div (a: Int64; b: Double): Double; inline;
  operator div (a: Double; b: Int64): Double; inline;
  operator mod (a, b: Double): Double; inline;
  operator mod (a: Int64; b: Double): Double; inline;
  operator mod (a: Double; b: Int64): Double; inline;
  operator shl (a, b: Double): Double; inline;
  operator shl (a: Int64; b: Double): Double; inline;
  operator shl (a: Double; b: Int64): Double; inline;
  operator shr (a, b: Double): Double; inline;
  operator shr (a: Int64; b: Double): Double; inline;
  operator shr (a: Double; b: Int64): Double; inline;
  operator and (a, b: Double): Double;
  operator and (a: Int64; b: Double): Double; inline;
  operator and (a: Double; b: Int64): Double; inline;
  operator or (a, b: Double): Double;
  operator or (a: Int64; b: Double): Double; inline;
  operator or (a: Double; b: Int64): Double; inline;
  operator xor (a, b: Double): Double;
  operator xor (a: Int64; b: Double): Double; inline;
  operator xor (a: Double; b: Int64): Double; inline;
  operator not (a: Double): Double; inline;
  operator not (a: Single): Single; inline;

  function Min(a, b: QWord): QWord; overload;
  function Max(a, b: QWord): QWord; overload;

  function GetPointerCode(p: Pointer): PtrUInt; inline;
  function CastDoubleToSingle(v: Double): Single; inline;
  function IfThen(const c: Boolean; const t, f: TTopazSourceString): TTopazSourceString; overload;
  function TopazUpperCase(const s: TTopazSourceString): TTopazSourceString;
  function TopazSameName(const A, B: TTopazSourceString): Boolean;
  function TopazLowerCase(const s: TTopazSourceString): TTopazSourceString;
  function TopazCharAt(const s: TTopazSourceString; const APos: SizeInt): TTopazSourceChar;
  function UnicodeEnds(const AText: UnicodeString; const AEndings: array of UnicodeString): Boolean;
  function UnicodeStarts(const AText: UnicodeString; const AStarts: array of UnicodeString): Boolean;
  function UnicodeCompareSign(const AFirst, ASecond: UnicodeString): TValueRelationship;
  function VariantArrayOfConst(AArray: TVariantArray): TVarRecArray;
  function TextHas(const AText: UnicodeString; const AFragments: array of UnicodeString): Boolean;
  function TokenKindToVI(const ATokenKind: TTopazSourceTokenKind; const AIsBinary: Boolean = False): TTopazXVirtualInstruction;
  function VIToTokenKind(const AVI: TTopazXVirtualInstruction): TTopazSourceTokenKind;

  function BuildPerfectHashTable(const AHashes: TTopazArrayHashFunc;
    out AMultiplier: UInt32; out AMask: UInt32): TInt32Array;

  generic procedure Swap<T>(var A, B: T); overload;

const
  TopazConvertFormatSettings: TFormatSettings = (
    CurrencyFormat: 1;
    NegCurrFormat: 5;
    ThousandSeparator: ',';
    DecimalSeparator: '.';
    CurrencyDecimals: 2;
    DateSeparator: '-';
    TimeSeparator: ':';
    ListSeparator: ',';
    CurrencyString: '$';
    ShortDateFormat: 'd/m/y';
    LongDateFormat: 'dd" "mmmm" "yyyy';
    TimeAMString: 'AM';
    TimePMString: 'PM';
    ShortTimeFormat: 'hh:nn';
    LongTimeFormat: 'hh:nn:ss';
    ShortMonthNames: ('Jan','Feb','Mar','Apr','May','Jun',
                      'Jul','Aug','Sep','Oct','Nov','Dec');
    LongMonthNames: ('January','February','March','April','May','June',
                     'July','August','September','October','November','December');
    ShortDayNames: ('Sun','Mon','Tue','Wed','Thu','Fri','Sat');
    LongDayNames:  ('Sunday','Monday','Tuesday','Wednesday','Thursday','Friday','Saturday');
    TwoDigitYearCenturyWindow: 50;
  );

var
  TopazVMFormatSettings: TFormatSettings;
  TopazFriendlyDiagnostics: Boolean;

function TopazWithRuntimePosition(const AMessage: TTopazSourceString;
  const APos: TTopazSourcePosition): TTopazSourceString;

implementation

uses LazUTF8, LazUTF16, Topaz.NativesAPI;

operator :=(t: TTopazSourceTokenKind): TTopazSourceString;
begin
  case t of
    stkRoundLeft: Result := '(';
    stkRoundRight: Result := ')';
    stkSquareLeft, stkMapSquareLeft: Result := '[';
    stkSquareRight: Result := ']';
    stkCurlyLeft: Result := '{';
    stkCurlyRight: Result := '}';
    stkDot: Result := '.';
    stkComma: Result := ',';
    stkColon: Result := ':';
    stkSemicolon: Result := ';';
    stkAssign: Result := ':=';
    stkEqual: Result := '=';
    stkEOF: Result := 'end of file';
  else
    Result := TTopazSourceString(GetEnumName(TypeInfo(TTopazSourceTokenKind), Ord(t)));
    Result := LowerCase(Copy(Result, 4, Length(Result)));
  end;
end;

operator *(a: TTopazSourceString; b: SizeInt): TTopazSourceString;
var
  i: SizeInt;
begin
  Result := '';

  for i := 1 to b do
    Result += a;
end;

operator *(b: SizeInt; a: TTopazSourceString): TTopazSourceString;
begin
  Result := a * b;
end;

operator *(a: AnsiString; b: SizeInt): AnsiString;
var
  i: SizeInt;
begin
  Result := '';

  for i := 1 to b do
    Result += a;
end;

operator *(b: SizeInt; a: AnsiString): AnsiString;
begin
  Result := a * b;
end;

operator ** (a, b: QWord): QWord;
begin
  Result := 1;

  while b > 0 do begin
    if b and 1 > 0 then Result *= a;
    b := b >> 1;
    a *= a;
  end;
end;

operator ** (b, e: Double): Double; inline;
begin
  if (b = 0) and (e = 0) then
    Result := NaN
  else
    Result := power(b, e);
end;

operator div(a, b: Double): Double;
begin
  Result := Trunc(a / b);
end;

operator div(a: Int64; b: Double): Double;
begin
  Result := Double(a) div b;
end;

operator div(a: Double; b: Int64): Double;
begin
  Result := a div Double(b);
end;

operator mod(a, b: Double): Double;
begin
  Result := a - trunc(a / b) * b;
end;

operator mod(a: Int64; b: Double): Double;
begin
  Result := Double(a) mod b;
end;

operator mod(a: Double; b: Int64): Double;
begin
  Result := a mod Double(b);
end;

operator shl(a, b: Double): Double;
begin
  Result := a * (2 ** b);
end;

operator shl(a: Int64; b: Double): Double;
begin
  Result := Double(a) shl b;
end;

operator shl(a: Double; b: Int64): Double;
begin
  Result := a shl Double(b);
end;

operator shr(a, b: Double): Double;
begin
  Result := a / (2 ** b);
end;

operator shr(a: Int64; b: Double): Double;
begin
  Result := Double(a) shr b;
end;

operator shr(a: Double; b: Int64): Double;
begin
  Result := a shr Double(b);
end;

operator and(a, b: Double): Double;
begin
  TDoubleRec(Result).Data := TDoubleRec(a).Data and TDoubleRec(b).Data;
end;

operator and(a: Int64; b: Double): Double;
begin
  Result := Double(a) and b;
end;

operator and(a: Double; b: Int64): Double;
begin
  Result := a and Double(b);
end;

operator or(a, b: Double): Double;
begin
  TDoubleRec(Result).Data := TDoubleRec(a).Data or TDoubleRec(b).Data;
end;

operator or(a: Int64; b: Double): Double;
begin
  Result := Double(a) or b;
end;

operator or(a: Double; b: Int64): Double;
begin
  Result := a or Double(b);
end;

operator xor(a, b: Double): Double;
begin
  TDoubleRec(Result).Data := TDoubleRec(a).Data xor TDoubleRec(b).Data;
end;

operator xor(a: Int64; b: Double): Double;
begin
  Result := Double(a) xor b;
end;

operator xor(a: Double; b: Int64): Double;
begin
  Result := a xor Double(b);
end;

operator not(a: Double): Double;
begin
  TDoubleRec(Result).Data := not TDoubleRec(a).Data;
end;

operator not(a: Single): Single;
begin
  TSingleRec(Result).Data := not TSingleRec(a).Data;
end;

function Min(a, b: QWord): QWord;
begin
  if a < b then
    Result := a
  else
    Result := b;
end;

function Max(a, b: QWord): QWord;
begin
  if a > b then
    Result := a
  else
    Result := b;
end;

function GetPointerCode(p: Pointer): PtrUInt;
begin
  Result := {%H-}PtrUInt(p);
end;

function CastDoubleToSingle(v: Double): Single;
begin
  Result := Single(v);
end;

function IfThen(const c: Boolean; const t, f: TTopazSourceString
  ): TTopazSourceString;
begin
  if c then Result := t else Result := f;
end;

function TopazSameName(const A, B: TTopazSourceString): Boolean;
var
  I: SizeInt;
  X, Y: Word;
begin
  if A = B then
    exit(True);
  if Length(A) = Length(B) then begin
    for I := 1 to Length(A) do begin
      X := Ord(A[I]);
      Y := Ord(B[I]);
      if (X > 127) or (Y > 127) then
        exit(TopazUpperCase(A) = TopazUpperCase(B));
      if (X >= 97) and (X <= 122) then
        Dec(X, 32);
      if (Y >= 97) and (Y <= 122) then
        Dec(Y, 32);
      if X <> Y then
        exit(False);
    end;
    exit(True);
  end;
  for I := 1 to Length(A) do
    if Ord(A[I]) > 127 then
      exit(TopazUpperCase(A) = TopazUpperCase(B));
  for I := 1 to Length(B) do
    if Ord(B[I]) > 127 then
      exit(TopazUpperCase(A) = TopazUpperCase(B));
  Result := False;
end;

function TopazUpperCase(const s: TTopazSourceString): TTopazSourceString;
begin
  Result := {%H-}UTF8UpperCase(s{%H-});
end;

function TopazLowerCase(const s: TTopazSourceString): TTopazSourceString;
begin
  Result := {%H-}UTF8LowerCase(s{%H-});
end;

function TopazCharAt(const s: TTopazSourceString; const APos: SizeInt
  ): TTopazSourceChar;
begin
  if Length(s) < 1 then
    Result := #0
  else
    Result := TTopazSourceString({%H-}UTF8Copy(s{%H-}, APos, 1))[1];
end;

function UnicodeEnds(const AText: UnicodeString; const AEndings: array of UnicodeString): Boolean;
var
  i: SizeInt;
begin
  Result := false;

  for i := Low(AEndings) to High(AEndings) do begin
    if Copy(AText, Length(AText)-Length(AEndings[i])+1, Length(AEndings[i])) = AEndings[i] then exit(true);
  end;
end;

function UnicodeStarts(const AText: UnicodeString; const AStarts: array of UnicodeString): Boolean;
var
  i: SizeInt;
begin
  Result := false;

  for i := Low(AStarts) to High(AStarts) do begin
    if Copy(AText, 1, Length(AStarts[i])-1) = AStarts[i] then exit(true);
  end;
end;

function UnicodeCompareSign(const AFirst, ASecond: UnicodeString):
  TValueRelationship;
begin
  Result := Sign(UnicodeCompareStr(AFirst, ASecond));
  if (Result = 0) and (AFirst <> ASecond) then
    if AFirst < ASecond then
      Result := -1
    else
      Result := 1;
end;

function VariantArrayOfConst(AArray: TVariantArray): TVarRecArray;
var
  i: SizeInt;
begin
  Result := nil;
  SetLength(Result, Length(AArray));

  for i := Low(Result) to High(Result) do begin
    Result[i].VType := vtVariant;
    Result[i].VVariant := @AArray[i];
  end;
end;

function TextHas(const AText: UnicodeString; const AFragments: array of UnicodeString): Boolean;
var
  i: SizeInt;
begin
  Result := false;

  for i := Low(AFragments) to High(AFragments) do
    if Pos(AFragments[i], AText) > 0 then
      exit(True);
end;

function TokenKindToVI(const ATokenKind: TTopazSourceTokenKind; const AIsBinary
  : Boolean): TTopazXVirtualInstruction;
begin
  case ATokenKind of
    stkPlus, stkPlusEqual:
      if AIsBinary then
        Result := viAdd
      else
        Result := viPlus;
    stkMinus, stkMinusEqual:
      if AIsBinary then
        Result := viSub
      else
        Result := viMinus;
    stkAsterisk, stkAsteriskEqual:
      Result := viMul;
    stkDivI:
      Result := viDiv;
    stkDivR, stkDivEqual:
      Result := viFDiv;
    stkMod:
      Result := viMod;
    stkPower, stkPowEqual:
      Result := viPow;
    stkShl, stkShlEqual:
      Result := viShl;
    stkShr, stkShrEqual:
      Result := viShr;
    stkNot:
      Result := viNot;
    stkNotEqual:
      Result := viNEq;
    stkEqual:
      Result := viEq;
    stkLess:
      Result := viLt;
    stkGreater:
      Result := viGt;
    stkLessEqual:
      Result := viLEq;
    stkGreaterEqual:
      Result := viGEq;
    stkDifference:
      Result := viDiff;
    stkIn:
      Result := viIn;
    stkIs:
      Result := viIs;
    stkAnd:
      Result := viAnd;
    stkOr:
      Result := viOr;
    stkXor:
      Result := viXor;
    stkAs:
      Result := viAs;
    stkNilCoalescing:
      Result := viNilC;
    else Result := viNop;
  end;
end;

function VIToTokenKind(const AVI: TTopazXVirtualInstruction
  ): TTopazSourceTokenKind;
begin
  case AVI of
    viPlus, viAdd:
      Result := stkPlus;
    viMinus, viSub:
      Result := stkMinus;
    viMul:
      Result := stkAsterisk;
    viDiv:
      Result := stkDivI;
    viFDiv:
      Result := stkDivR;
    viMod:
      Result := stkMod;
    viPow:
      Result := stkPower;
    viShl:
      Result := stkShl;
    viShr:
      Result := stkShr;
    viNot:
      Result := stkNot;
    viNEq:
      Result := stkNotEqual;
    viEq:
      Result := stkEqual;
    viLt:
      Result := stkLess;
    viGt:
      Result := stkGreater;
    viLEq:
      Result := stkLessEqual;
    viGEq:
      Result := stkGreaterEqual;
    viDiff:
      Result := stkDifference;
    viIn:
      Result := stkIn;
    viIs:
      Result := stkIs;
    viAnd:
      Result := stkAnd;
    viOr:
      Result := stkOr;
    viXor:
      Result := stkXor;
    viAs:
      Result := stkAs;
    else Result := stkNone;
  end;
end;

function BuildPerfectHashTable(const AHashes: TTopazArrayHashFunc; out
  AMultiplier: UInt32; out AMask: UInt32): TInt32Array;
var
  Count, M, Slot, i, Attempts: Cardinal;
  Collision: Boolean;
  A: UInt32;
  UsedSlots: array of Boolean = nil;
begin
  Result := nil;

  if not Assigned(AHashes) then
    exit;

  Count := AHashes(-1);
  if Count = 0 then begin
    AMultiplier := 0;
    AMask := 0;
    exit;
  end;

  M := 4;
  while M < (Count * 1.5) do
    M := M shl 1;

  A := $811C9DC5; // FNV-1a const
  Attempts := 0;

  while True do begin
    AMask := M - 1;
    SetLength(UsedSlots, M);
    FillChar(UsedSlots[0], M * SizeOf(Boolean), 0);
    Collision := False;

    for i := 0 to Count - 1 do begin
      Slot := (AHashes(i) * A) and AMask;

      if UsedSlots[Slot] then begin
        Collision := True;
        break;
      end;

      UsedSlots[Slot] := True;
    end;

    if not Collision then begin
      AMultiplier := A;

      SetLength(Result, M);
      FillChar(Result[0], M * SizeOf(Int32), $FF);

      for i := 0 to Count - 1 do begin
        Slot := (AHashes(i) * A) and AMask;
        Result[Slot] := i;
      end;

      exit;
    end;

    A := UInt32(UInt64(A) + $9E3779B9); // Knuth's multiplicative hashing const
    Inc(Attempts);

    if Attempts > 16 then begin
      M := M shl 1;
      Attempts := 0;
    end;
  end;
end;

generic procedure Swap<T>(var A, B: T);
var
  tmp: T;
begin
  tmp := A;
  A := B;
  B := tmp;
end;

{ TTopazSourcePosition }

constructor TTopazSourcePosition.Create(ASource: TTopazSourceString;
  AName: TTopazSourceString; AIndex: TTopazSourceSize;
  ALine: TTopazSourceCoord; AColumn: TTopazSourceCoord);
begin
  FileSource := ASource;
  FileName := AName;

  Index := AIndex;
  Line := ALine;
  Column := AColumn;
end;

procedure TTopazSourcePosition.Next(const AChar: TTopazSourceChar);
begin
  Inc(Index);
  Inc(Column);

  if AChar in [#10, #13] then begin
    if (AChar = #13) or (Index < 3) or (Index - 2 > Length(FileSource)) or
      (FileSource[Index - 2] <> #13) then Inc(Line);
    Column := 1;
  end;
end;

procedure TTopazSourcePosition.Previous(const AChar: TTopazSourceChar);
begin

end;

function TTopazSourcePosition.RealIndex: TTopazSourceSize;
begin
  Result := Max(0, Index);
end;

class operator TTopazSourcePosition.=(a, b: TTopazSourcePosition): Boolean;
begin
  Result := (a.FileSource = b.FileSource) and (a.FileName = b.FileName) and
    (a.Index = b.Index) and (a.Line = b.Line) and (a.Column = b.Column);
end;

class function TTopazSourcePosition.Empty: TTopazSourcePosition;
begin
  Result := TTopazSourcePosition.Create('');
end;

{ TTopazXRuntimeChunk }

constructor TTopazXRuntimeChunk.Create(ACode: TTopazXRuntimeCode;
  APosition: TTopazSourcePosition; AModuleID: UInt32);
begin
  Code := ACode;
  Position := APosition;
  ModuleID := AModuleID;
end;

function TTopazXRuntimeChunk.IsRunnable: Boolean;
begin
  Result := Assigned(Code);
end;

class function TTopazXRuntimeChunk.Empty: TTopazXRuntimeChunk;
begin
  Result := TTopazXRuntimeChunk.Create(nil, TTopazSourcePosition.Empty);
end;

{ TTopazExceptionInfo }

procedure TTopazExceptionInfo.Clear;
begin
  Occured := false;
  Message := '';
  Code := 0;
  Kind := ETopazException;
end;

{ ETopazError }
                         
constructor ETopazError.Create(const ACode: TTopazSourceSize;
  ACodeParams: array of Variant; ACatchable: Boolean);
var
  i: SizeInt;
begin
  inherited Create('Topaz Error');

  FCatchable := ACatchable;
  FCode := ACode;

  SetLength(FCodeParams, Length(ACodeParams));
  for i := Low(ACodeParams) to High(ACodeParams) do
    FCodeParams[i] := ACodeParams[i];
end;

destructor ETopazError.Destroy;
var
  i: SizeInt;
begin
  for i := Low(FCodeParams) to High(FCodeParams) do
    VarClear(FCodeParams[i]);

  inherited Destroy;
end;

function ETopazError.ToString: TTopazSourceString;
begin
  Result := 'Undefined Topaz Error (' + IntToStr(FCode) {%H-}+ ')';
end;

function DiagnosticSourceLine(const ASource: TTopazSourceString;
  ALine: TTopazSourceCoord): TTopazSourceString;
var
  I, CurrentLine, LineStart: SizeInt;
begin
  Result := '';
  if (ALine < 1) or (ASource = '') then
    exit;

  CurrentLine := 1;
  LineStart := 1;
  I := 1;
  while I <= Length(ASource) do begin
    if (ASource[I] = #10) or (ASource[I] = #13) then begin
      if CurrentLine = ALine then begin
        Result := Copy(ASource, LineStart, I - LineStart);
        Exit;
      end;

      if (ASource[I] = #13) and (I < Length(ASource)) and
        (ASource[I + 1] = #10) then
        Inc(I);
      Inc(CurrentLine);
      LineStart := I + 1;
    end;
    Inc(I);
  end;

  if CurrentLine = ALine then
    Result := Copy(ASource, LineStart, MaxInt);
end;

function NormalizeDiagnosticPosition(
  const APosition: TTopazSourcePosition): TTopazSourcePosition;
var
  I, CurrentLine, CurrentColumn, LastLine, LastColumn: SizeInt;
begin
  Result := APosition;
  if Trim(DiagnosticSourceLine(APosition.FileSource, APosition.Line)) <> '' then
    Exit;

  CurrentLine := 1;
  CurrentColumn := 1;
  LastLine := 0;
  LastColumn := 0;
  I := 1;
  while I <= Length(APosition.FileSource) do begin
    if APosition.FileSource[I] in [#10, #13] then begin
      if (APosition.FileSource[I] = #13) and
        (I < Length(APosition.FileSource)) and
        (APosition.FileSource[I + 1] = #10) then
        Inc(I);
      Inc(CurrentLine);
      CurrentColumn := 1;
    end else begin
      if not (APosition.FileSource[I] in [' ', #9]) then begin
        LastLine := CurrentLine;
        LastColumn := CurrentColumn;
      end;
      Inc(CurrentColumn);
    end;
    Inc(I);
  end;

  if (LastLine > 0) and (LastLine <= APosition.Line) then begin
    Result.Line := LastLine;
    Result.Column := LastColumn + 1;
  end;
end;

function ExpandDiagnosticTabs(const AText: TTopazSourceString;
  AColumn: SizeInt; out AExpandedColumn: SizeInt): TTopazSourceString;
var
  I, Spaces, SourceColumn, ExpandedLength: SizeInt;
begin
  Result := '';
  AExpandedColumn := 0;
  SourceColumn := 1;
  ExpandedLength := 0;

  for I := 1 to Length(AText) do begin
    if AText[I] = #9 then begin
      Spaces := 4 - (ExpandedLength mod 4);
      Result += StringOfChar(' ', Spaces);
      Inc(ExpandedLength, Spaces);
    end else begin
      Result += AText[I];
      Inc(ExpandedLength);
    end;
    if SourceColumn < AColumn then
      AExpandedColumn := ExpandedLength;
    Inc(SourceColumn);
  end;
end;

function FormatDiagnosticSource(const AStart, AEnd: TTopazSourcePosition):
  TTopazSourceString;
var
  SourceLine, ExpandedLine, Gutter, Underline: TTopazSourceString;
  ExpandedColumn, EndColumn, UnderlineLength, I: SizeInt;
begin
  Result := '';
  if (AStart.Line < 1) or (AStart.Column < 1) or
    (AStart.FileSource = '') then
    Exit;

  SourceLine := DiagnosticSourceLine(AStart.FileSource, AStart.Line);
  ExpandedLine := ExpandDiagnosticTabs(SourceLine, AStart.Column,
    ExpandedColumn);
  ExpandDiagnosticTabs(SourceLine, AEnd.Column, EndColumn);
  UnderlineLength := 1;
  if (AEnd.Line = AStart.Line) and (EndColumn > ExpandedColumn) then
    UnderlineLength := EndColumn - ExpandedColumn;
  UnderlineLength := Min(UnderlineLength,
    Max(1, Length(ExpandedLine) - ExpandedColumn));
  Underline := '^';
  for I := 2 to UnderlineLength do
    Underline += '~';

  Gutter := IntToStr(AStart.Line);
  Result := LineEnding + StringOfChar(' ', Length(Gutter) + 2) + '|' +
    LineEnding +
    ' ' + Gutter + ' | ' + ExpandedLine + LineEnding +
    StringOfChar(' ', Length(Gutter) + 2) + '| ' +
    StringOfChar(' ', ExpandedColumn) + Underline;
end;

{ ETopazSyntaxError }

constructor ETopazSyntaxError.Create(const AStart, AEnd: TTopazSourcePosition;
  const ACode: TTopazSyntaxErrorCode; ACodeParams: array of Variant);
begin
  inherited Create(Ord(ACode), ACodeParams, True);

  FStartPos := AStart;
  FEndPos := AEnd;
end;

destructor ETopazSyntaxError.Destroy;
begin
  Finalize(FStartPos);
  Finalize(FEndPos);

  inherited Destroy;
end;

function ETopazSyntaxError.ToString: TTopazSourceString;
var
  DiagnosticStart, DiagnosticEnd: TTopazSourcePosition;
begin
  Result := UnicodeFormat(TopazSyntaxErrorNames[TTopazSyntaxErrorCode(FCode)],
    VariantArrayOfConst(FCodeParams), TopazConvertFormatSettings);
  if (TTopazSyntaxErrorCode(FCode) = secCustom) and TopazHasMessageCode(Result) then
    Result := TopazErrorWord + ' ' + Result
  else
    Result := UnicodeFormat(TopazSyntaxErrorName, [FCode]) + ': ' + Result;
  if (FStartPos <> TTopazSourcePosition.Empty) and
    (FEndPos <> TTopazSourcePosition.Empty) then begin
    if not TopazFriendlyDiagnostics then
      Exit(UnicodeFormat(TopazErrorPositionDescription,
        [FStartPos.FileName, FStartPos.Line, FStartPos.Column]) + Result);

    DiagnosticStart := NormalizeDiagnosticPosition(FStartPos);
    DiagnosticEnd := FEndPos;
    if (DiagnosticStart.Line <> FStartPos.Line) or
      (DiagnosticStart.Column <> FStartPos.Column) then
      DiagnosticEnd := DiagnosticStart;
    Result += LineEnding + '  --> ' +
      IfThen(DiagnosticStart.FileName <> '', DiagnosticStart.FileName, '<source>') +
      UnicodeFormat(':%d:%d', [DiagnosticStart.Line, DiagnosticStart.Column]) +
      FormatDiagnosticSource(DiagnosticStart, DiagnosticEnd);
  end;
end;

{ ETopazRuntimeError }

constructor ETopazRuntimeError.Create(const ACode: TTopazRuntimeErrorCode;
  ACodeParams: array of Variant);
begin
  inherited Create(Ord(ACode), ACodeParams, True);

  FDocPos := TTopazSourcePosition.Empty;
end;

constructor ETopazRuntimeError.Create(const ACode: TTopazRuntimeErrorCode;
  ACodeParams: array of Variant; ADocPos: TTopazSourcePosition);
begin
  inherited Create(Ord(ACode), ACodeParams, True);

  FDocPos := ADocPos;
end;

constructor ETopazRuntimeError.Create(const ACode: TTopazRuntimeErrorCode;
  ACodeParams: array of Variant; ADocPos: TTopazSourcePosition;
  ACatchable: Boolean);
begin
  inherited Create(Ord(ACode), ACodeParams, ACatchable);
  FDocPos := ADocPos;
end;

destructor ETopazRuntimeError.Destroy;
begin
  if Code = Ord(recKeyboardInterrupt) then
    CancelKeyboardInterrupt;

  inherited Destroy;
end;

function TopazWithRuntimePosition(const AMessage: TTopazSourceString;
  const APos: TTopazSourcePosition): TTopazSourceString;
var
  DiagnosticPos: TTopazSourcePosition;
begin
  Result := AMessage;
  if (APos = TTopazSourcePosition.Empty) or (APos.Line <= 0) then
    exit;

  if not TopazFriendlyDiagnostics then
    exit(UnicodeFormat(TopazErrorPositionDescription,
      [APos.FileName, APos.Line, APos.Column]) + AMessage);

  DiagnosticPos := NormalizeDiagnosticPosition(APos);
  Result += LineEnding + '  --> ' +
    IfThen(DiagnosticPos.FileName <> '', DiagnosticPos.FileName, '<source>') +
    UnicodeFormat(':%d:%d', [DiagnosticPos.Line, DiagnosticPos.Column]) +
    FormatDiagnosticSource(DiagnosticPos, DiagnosticPos);
end;

function ETopazRuntimeError.ToString: TTopazSourceString;
begin
  Result := UnicodeFormat(TopazRuntimeErrorName, [FCode]) + ': ' +
    UnicodeFormat(TopazRuntimeErrorNames[TTopazRuntimeErrorCode(FCode)],
      VariantArrayOfConst(FCodeParams), TopazConvertFormatSettings);
  if (TTopazRuntimeErrorCode(FCode) = recInvalidOperation) and
    (Length(FCodeParams) > 0) then
    Result += ' ' + UnicodeString(FCodeParams[0]);
  Result := TopazWithRuntimePosition(Result, FDocPos);
end;

{ ETopazExit }

constructor ETopazExit.Create(const ACode: LongInt);
begin
  inherited Create('Topaz Exit');

  FCode := ACode;
end;

{ TTopazSourceToken }

constructor TTopazSourceToken.Create(AKind: TTopazSourceTokenKind;
  ATerm: TTopazSourceString; AStart, AEnd: TTopazSourcePosition);
begin
  Kind := AKind;
  Term := ATerm;

  StartPos := TTopazSourcePosition.Empty;
  EndPos := TTopazSourcePosition.Empty;
  if AStart.Index > 0 then begin
    StartPos := AStart;
    EndPos := AStart;
    EndPos.Next();
  end;
  if AEnd.Index > 0 then EndPos := AEnd;
end;

function TTopazSourceToken.IsDefault: Boolean;
begin
  Result := self = Default(TTopazSourceToken);
end;

class operator TTopazSourceToken.=(a, b: TTopazSourceToken): Boolean;
begin
  Result := (a.Kind = b.Kind) and (a.Term = b.Term);
end;

class operator TTopazSourceToken.<(a, b: TTopazSourceToken): Boolean;
begin
  if a.Kind <> b.Kind then
    Result := a.Kind < b.Kind
  else if a.Term <> b.Term then
    Result := b.Term < a.Term
  else Result := a.StartPos.Index < b.StartPos.Index;
end;

class operator TTopazSourceToken.>(a, b: TTopazSourceToken): Boolean;
begin
  if a.Kind <> b.Kind then
    Result := a.Kind > b.Kind
  else if a.Term <> b.Term then
    Result := b.Term > a.Term
  else Result := a.StartPos.Index > b.StartPos.Index;
end;

class operator TTopazSourceToken.:=(a: TTopazSourceToken): TTopazSourceString;
begin
  Result := 'Token(' + TTopazSourceString(a.Kind) + ', "' + a.Term + '")';
end;

initialization
  TopazFriendlyDiagnostics := True;

end.
