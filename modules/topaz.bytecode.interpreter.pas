unit Topaz.ByteCode.Interpreter;

{$mode objfpc}{$H+}

interface

uses
  {$IFDEF WINDOWS}Windows{$ELSE}BaseUnix, Unix, ctypes{$ENDIF},
  Classes, SysUtils, Math, syncobjs,
  Topaz.SourceUtils, Topaz.FastContainers, Topaz.Parser.Common,
  Topaz.ErrorCodes, Topaz.Lexer, Topaz.TopazAssembly, Topaz.Interpreter;

type

  TTopazXObject = class;

  { TTopazXType }

  TTopazXType = class
  protected
    FKind: TTopazObjectKind;
  public
    constructor Create;

    function DefaultValue: TTopazXObject; virtual;
    function CompatibileWith(const AType: TTopazXType; const ACheckClass: Boolean = true): Boolean; virtual;
    procedure InitializeObject(AObject: TTopazXObject); virtual;
    procedure FinalizeObject(AObject: TTopazXObject); virtual;
    function Name: TTopazSourceString; virtual;
    function NameHash: UInt32;
    function TypeSize: SizeInt; virtual;

    property Kind: TTopazObjectKind read FKind;
  end;

  TTopazXTypeNaturalSize = (tnsTiny, tnsSmall, tnsNormal, tnsLong);
  TTopazXTypeIntegerSize = TTopazXTypeNaturalSize;

  { TTopazXTypeNatural }

  TTopazXTypeNatural = class(TTopazXType)
  private
    FSize: TTopazXTypeNaturalSize;
  public
    constructor Create(const ASize: TTopazXTypeNaturalSize);

    function CreateObjectTiny(const AValue: Byte): TTopazXObject;
    function CreateObjectSmall(const AValue: Word): TTopazXObject;
    function CreateObjectNormal(const AValue: LongWord): TTopazXObject;
    function CreateObjectLong(const AValue: QWord): TTopazXObject;

    procedure UpdateValueTiny(AObject: TTopazXObject; const AValue: Byte); inline;
    procedure UpdateValueSmall(AObject: TTopazXObject; const AValue: Word); inline;
    procedure UpdateValueNormal(AObject: TTopazXObject; const AValue: LongWord); inline;
    procedure UpdateValueLong(AObject: TTopazXObject; const AValue: QWord); inline;

    function CompatibileWith(const AType: TTopazXType; const ACheckClass: Boolean = true): Boolean; override;
    function Name: TTopazSourceString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function TypeSize: SizeInt; override;

    property Size: TTopazXTypeNaturalSize read FSize;
  end;

  { TTopazXTypeInteger }

  TTopazXTypeInteger = class(TTopazXType)
  private
    FSize: TTopazXTypeIntegerSize;
  public
    constructor Create(const ASize: TTopazXTypeIntegerSize);

    function CreateObjectTiny(const AValue: ShortInt): TTopazXObject;
    function CreateObjectSmall(const AValue: SmallInt): TTopazXObject;
    function CreateObjectNormal(const AValue: LongInt): TTopazXObject;
    function CreateObjectLong(const AValue: Int64): TTopazXObject;

    procedure UpdateValueTiny(AObject: TTopazXObject; const AValue: ShortInt); inline;
    procedure UpdateValueSmall(AObject: TTopazXObject; const AValue: SmallInt); inline;
    procedure UpdateValueNormal(AObject: TTopazXObject; const AValue: LongInt); inline;
    procedure UpdateValueLong(AObject: TTopazXObject; const AValue: Int64); inline;

    function CompatibileWith(const AType: TTopazXType; const ACheckClass: Boolean = true): Boolean; override;
    function Name: TTopazSourceString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function TypeSize: SizeInt; override;

    property Size: TTopazXTypeIntegerSize read FSize;
  end;

  TTopazXTypeFloatSize = (tfsSingle, tfsDouble, tfsCurrency);

  { TTopazXTypeFloat }

  TTopazXTypeFloat = class(TTopazXType)
  private
    FSize: TTopazXTypeFloatSize;
  public
    constructor Create(const ASize: TTopazXTypeFloatSize);

    function CreateObjectSingle(const AValue: Single): TTopazXObject;
    function CreateObjectDouble(const AValue: Double): TTopazXObject;
    function CreateObjectCurrency(const AValue: Currency): TTopazXObject;

    procedure UpdateValueSingle(AObject: TTopazXObject; const AValue: Single); inline;
    procedure UpdateValueDouble(AObject: TTopazXObject; const AValue: Double); inline;
    procedure UpdateValueCurrency(AObject: TTopazXObject; const AValue: Currency); inline;

    function CompatibileWith(const AType: TTopazXType; const ACheckClass: Boolean = true): Boolean; override;
    function Name: TTopazSourceString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function TypeSize: SizeInt; override;

    property Size: TTopazXTypeFloatSize read FSize;
  end;

  { TTopazXTypeBoolean }

  TTopazXTypeBoolean = class(TTopazXType)
  public
    constructor Create;

    function CreateObject(const AValue: Boolean): TTopazXObject;

    procedure UpdateValue(AObject: TTopazXObject; const AValue: Boolean); inline;

    function CompatibileWith(const AType: TTopazXType; const ACheckClass: Boolean = true): Boolean; override;
    function Name: TTopazSourceString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function TypeSize: SizeInt; override;
  end;

  { TTopazXTypeChar }

  TTopazXTypeChar = class(TTopazXType)
  private
    FWide: Boolean;
  public
    constructor Create(const AWide: Boolean);

    function CreateObjectChar(const AValue: Char): TTopazXObject;
    function CreateObjectWideChar(const AValue: WideChar): TTopazXObject;

    procedure UpdateValueChar(AObject: TTopazXObject; const AValue: Char); inline;
    procedure UpdateValueWideChar(AObject: TTopazXObject; const AValue: WideChar); inline;

    function CompatibileWith(const AType: TTopazXType; const ACheckClass: Boolean = true): Boolean; override;
    function Name: TTopazSourceString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function TypeSize: SizeInt; override;

    property Wide: Boolean read FWide;
  end;

  { TTopazXTypeCString }

  TTopazXTypeCString = class(TTopazXType)
  private
    FWide: Boolean;
  public
    constructor Create(const AWide: Boolean);

    function CreateObjectCString(const AValue: PChar): TTopazXObject;
    function CreateObjectCWideString(const AValue: PWideChar): TTopazXObject;

    procedure UpdateValueCString(AObject: TTopazXObject; const AValue: PChar); inline;
    procedure UpdateValueCWideString(AObject: TTopazXObject; const AValue: PWideChar); inline;

    function CompatibileWith(const AType: TTopazXType; const ACheckClass: Boolean = true): Boolean; override;
    function Name: TTopazSourceString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function TypeSize: SizeInt; override;

    property Wide: Boolean read FWide;
  end;

  TTopazXTypeStringCoding = (tscAnsi, tscWide, tscRaw, tscUnicode, tscCustom);

  { TTopazXTypeString }

  TTopazXTypeString = class(TTopazXType)
  private
    FCoding: TTopazXTypeStringCoding;
    FCustomCode: TSystemCodePage;
  public
    constructor Create(const ACoding: TTopazXTypeStringCoding); overload;
    constructor Create(const ACustomCode: TSystemCodePage); overload;

    function CreateObjectAnsi(const AValue: AnsiString): TTopazXObject;
    function CreateObjectWide(const AValue: WideString): TTopazXObject;
    function CreateObjectRaw(const AValue: RawByteString): TTopazXObject;
    function CreateObjectUnicode(const AValue: UnicodeString): TTopazXObject;
    function CreateObjectCustom(const AValue: RawByteString): TTopazXObject;

    procedure UpdateValueAnsi(AObject: TTopazXObject; const AValue: AnsiString); inline;
    procedure UpdateValueWide(AObject: TTopazXObject; const AValue: WideString); inline;
    procedure UpdateValueRaw(AObject: TTopazXObject; const AValue: RawByteString); inline;
    procedure UpdateValueUnicode(AObject: TTopazXObject; const AValue: UnicodeString); inline;
    procedure UpdateValueCustom(AObject: TTopazXObject; const AValue: RawByteString); inline;

    function CompatibileWith(const AType: TTopazXType; const ACheckClass: Boolean = true): Boolean; override;
    function Name: TTopazSourceString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function TypeSize: SizeInt; override;

    property Coding: TTopazXTypeStringCoding read FCoding;
    property CustomCode: TSystemCodePage read FCustomCode;
  end;

  { TTopazXTypeArray }

  TTopazXTypeArray = class(TTopazXType)
  private
    FArrayType: TTopazXType;
  public
    constructor Create(AArrayType: TTopazXType);

    function CompatibileWith(const AType: TTopazXType; const ACheckClass: Boolean = true): Boolean; override;
    function Name: TTopazSourceString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function TypeSize: SizeInt; override;

    property ArrayType: TTopazXType read FArrayType;
  end;

  { TTopazXTypePointer }

  TTopazXTypePointer = class(TTopazXType)
  public
    constructor Create;

    function CompatibileWith(const AType: TTopazXType; const ACheckClass: Boolean = true): Boolean; override;
    function Name: TTopazSourceString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function TypeSize: SizeInt; override;
  end;

  { TTopazXTypeDelegate }

  TTopazXTypeDelegate = class(TTopazXType)
  public
    constructor Create;

    function CompatibileWith(const AType: TTopazXType; const ACheckClass: Boolean = true): Boolean; override;
    function Name: TTopazSourceString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function TypeSize: SizeInt; override;
  end;

  { TTopazXObject }

  TTopazXObject = class
  protected
    FData: Pointer;
    FTyp: TTopazXType;
    FTypData: Pointer;
  public
    constructor Create(ATyp: TTopazXType);
    destructor Destroy; override;

    procedure PerformUnaryOperation(const AOperand: TTopazSourceTokenKind;
      out AOptionalResult: TTopazXObject);
    procedure PerformBinaryOperation(AOther: TTopazXObject;
      const AOperand: TTopazSourceTokenKind;
      out AOptionalResult: TTopazXObject);

    property Data: Pointer read FData;
    property Typ: TTopazXType read FTyp;
    property TypData: Pointer read FTypData;
  end;

implementation

{ TTopazXType }

constructor TTopazXType.Create;
begin
  inherited Create;

  FKind := okNone;
end;

function TTopazXType.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
end;

function TTopazXType.CompatibileWith(const AType: TTopazXType;
  const ACheckClass: Boolean): Boolean;
begin
  Result := false;
end;

procedure TTopazXType.InitializeObject(AObject: TTopazXObject);
begin
  //
end;

procedure TTopazXType.FinalizeObject(AObject: TTopazXObject);
begin
  //
end;

function TTopazXType.Name: TTopazSourceString;
begin
  Result := '';
end;

function TTopazXType.NameHash: UInt32;
begin
  Result := TTopazHashMapStringFunction.Hash(Name);
end;

function TTopazXType.TypeSize: SizeInt;
begin
  Result := 0;
end;

{ TTopazXTypeNatural }

constructor TTopazXTypeNatural.Create(const ASize: TTopazXTypeNaturalSize);
begin
  inherited Create;

  FSize := ASize;

  case ASize of
    tnsTiny:
      FKind := okByte;
    tnsSmall:
      FKind := okWord;
    tnsNormal:
      FKind := okLongWord;
    tnsLong:
      FKind := okQWord;
  end;
end;

function TTopazXTypeNatural.CreateObjectTiny(const AValue: Byte): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueTiny(Result, AValue);
end;

function TTopazXTypeNatural.CreateObjectSmall(const AValue: Word
  ): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueSmall(Result, AValue);
end;

function TTopazXTypeNatural.CreateObjectNormal(const AValue: LongWord
  ): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueNormal(Result, AValue);
end;

function TTopazXTypeNatural.CreateObjectLong(const AValue: QWord
  ): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueLong(Result, AValue);
end;

procedure TTopazXTypeNatural.UpdateValueTiny(AObject: TTopazXObject;
  const AValue: Byte);
begin
  PByte(AObject.FData)^ := AValue;
end;

procedure TTopazXTypeNatural.UpdateValueSmall(AObject: TTopazXObject;
  const AValue: Word);
begin
  PWord(AObject.FData)^ := AValue;
end;

procedure TTopazXTypeNatural.UpdateValueNormal(AObject: TTopazXObject;
  const AValue: LongWord);
begin
  PLongWord(AObject.FData)^ := AValue;
end;

procedure TTopazXTypeNatural.UpdateValueLong(AObject: TTopazXObject;
  const AValue: QWord);
begin
  PQWord(AObject.FData)^ := AValue;
end;

function TTopazXTypeNatural.CompatibileWith(const AType: TTopazXType;
  const ACheckClass: Boolean): Boolean;
begin
  Result := inherited CompatibileWith(AType);
end;

function TTopazXTypeNatural.Name: TTopazSourceString;
begin
  case FSize of
    tnsTiny:
      Result := 'TINYNATURAL';
    tnsSmall:
      Result := 'SMALLNATURAL';
    tnsNormal:
      Result := 'NATURAL';
    tnsLong:
      Result := 'LONGNATURAL';
  end;
end;

procedure TTopazXTypeNatural.InitializeObject(AObject: TTopazXObject);
var
  ptr: packed record
    case TTopazXTypeNaturalSize of
      tnsTiny: (ptrT: ^Byte);
      tnsSmall: (ptrS: ^Word);
      tnsNormal: (ptrN: ^LongWord);
      tnsLong: (ptrL: ^QWord);
  end;
begin
  case FSize of
    tnsTiny: begin
      New(ptr.ptrT);
      ptr.ptrT^ := 0;
      AObject.FData := ptr.ptrT;
    end;
    tnsSmall: begin
      New(ptr.ptrS);
      ptr.ptrS^ := 0;
      AObject.FData := ptr.ptrS;
    end;
    tnsNormal: begin
      New(ptr.ptrN);
      ptr.ptrN^ := 0;
      AObject.FData := ptr.ptrN;
    end;
    tnsLong: begin
      New(ptr.ptrL);
      ptr.ptrL^ := 0;
      AObject.FData := ptr.ptrL;
    end;
  end;
end;

procedure TTopazXTypeNatural.FinalizeObject(AObject: TTopazXObject);
var
  ptr: packed record
    case TTopazXTypeNaturalSize of
      tnsTiny: (ptrT: ^Byte);
      tnsSmall: (ptrS: ^Word);
      tnsNormal: (ptrN: ^LongWord);
      tnsLong: (ptrL: ^QWord);
  end;
begin
  case FSize of
    tnsTiny: begin
      ptr.ptrT := AObject.FData;
      Dispose(ptr.ptrT);
    end;
    tnsSmall: begin
      ptr.ptrS := AObject.FData;
      Dispose(ptr.ptrS);
    end;
    tnsNormal: begin
      ptr.ptrN := AObject.FData;
      Dispose(ptr.ptrN);
    end;
    tnsLong: begin
      ptr.ptrL := AObject.FData;
      Dispose(ptr.ptrL);
    end;
  end;

  AObject.FData := nil;
end;

function TTopazXTypeNatural.TypeSize: SizeInt;
begin
  case FSize of
    tnsTiny:
      Result := SizeOf(Byte);
    tnsSmall:
      Result := SizeOf(Word);
    tnsNormal:
      Result := SizeOf(LongWord);
    tnsLong:
      Result := SizeOf(QWord);
  end;
end;

{ TTopazXTypeInteger }

constructor TTopazXTypeInteger.Create(const ASize: TTopazXTypeIntegerSize);
begin
  inherited Create;

  FSize := ASize;

  case ASize of
    tnsTiny:
      FKind := okShortInt;
    tnsSmall:
      FKind := okSmallInt;
    tnsNormal:
      FKind := okLongInt;
    tnsLong:
      FKind := okInt64;
  end;
end;

function TTopazXTypeInteger.CreateObjectTiny(const AValue: ShortInt
  ): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueTiny(Result, AValue);
end;

function TTopazXTypeInteger.CreateObjectSmall(const AValue: SmallInt
  ): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueSmall(Result, AValue);
end;

function TTopazXTypeInteger.CreateObjectNormal(const AValue: LongInt
  ): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueNormal(Result, AValue);
end;

function TTopazXTypeInteger.CreateObjectLong(const AValue: Int64
  ): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueLong(Result, AValue);
end;

procedure TTopazXTypeInteger.UpdateValueTiny(AObject: TTopazXObject;
  const AValue: ShortInt);
begin
  PShortInt(AObject.FData)^ := AValue;
end;

procedure TTopazXTypeInteger.UpdateValueSmall(AObject: TTopazXObject;
  const AValue: SmallInt);
begin
  PSmallInt(AObject.FData)^ := AValue;
end;

procedure TTopazXTypeInteger.UpdateValueNormal(AObject: TTopazXObject;
  const AValue: LongInt);
begin
  PLongint(AObject.FData)^ := AValue;
end;

procedure TTopazXTypeInteger.UpdateValueLong(AObject: TTopazXObject;
  const AValue: Int64);
begin
  PInt64(AObject.FData)^ := AValue;
end;

function TTopazXTypeInteger.CompatibileWith(const AType: TTopazXType;
  const ACheckClass: Boolean): Boolean;
begin
  Result := inherited CompatibileWith(AType, ACheckClass);
end;

function TTopazXTypeInteger.Name: TTopazSourceString;
begin
  case FSize of
    tnsTiny:
      Result := 'TINYINTEGER';
    tnsSmall:
      Result := 'SMALLINTEGER';
    tnsNormal:
      Result := 'INTEGER';
    tnsLong:
      Result := 'LONGINTEGER';
  end;
end;

procedure TTopazXTypeInteger.InitializeObject(AObject: TTopazXObject);
var
  ptr: packed record
    case TTopazXTypeNaturalSize of
      tnsTiny: (ptrT: ^ShortInt);
      tnsSmall: (ptrS: ^SmallInt);
      tnsNormal: (ptrN: ^LongInt);
      tnsLong: (ptrL: ^Int64);
  end;
begin
  case FSize of
    tnsTiny: begin
      New(ptr.ptrT);
      ptr.ptrT^ := 0;
      AObject.FData := ptr.ptrT;
    end;
    tnsSmall: begin
      New(ptr.ptrS);
      ptr.ptrS^ := 0;
      AObject.FData := ptr.ptrS;
    end;
    tnsNormal: begin
      New(ptr.ptrN);
      ptr.ptrN^ := 0;
      AObject.FData := ptr.ptrN;
    end;
    tnsLong: begin
      New(ptr.ptrL);
      ptr.ptrL^ := 0;
      AObject.FData := ptr.ptrL;
    end;
  end;
end;

procedure TTopazXTypeInteger.FinalizeObject(AObject: TTopazXObject);
var
  ptr: packed record
    case TTopazXTypeNaturalSize of
      tnsTiny: (ptrT: ^ShortInt);
      tnsSmall: (ptrS: ^SmallInt);
      tnsNormal: (ptrN: ^LongInt);
      tnsLong: (ptrL: ^Int64);
  end;
begin
  case FSize of
    tnsTiny: begin
      ptr.ptrT := AObject.FData;
      Dispose(ptr.ptrT);
    end;
    tnsSmall: begin
      ptr.ptrS := AObject.FData;
      Dispose(ptr.ptrS);
    end;
    tnsNormal: begin
      ptr.ptrN := AObject.FData;
      Dispose(ptr.ptrN);
    end;
    tnsLong: begin
      ptr.ptrL := AObject.FData;
      Dispose(ptr.ptrL);
    end;
  end;

  AObject.FData := nil;
end;

function TTopazXTypeInteger.TypeSize: SizeInt;
begin
  case FSize of
    tnsTiny:
      Result := SizeOf(ShortInt);
    tnsSmall:
      Result := SizeOf(SmallInt);
    tnsNormal:
      Result := SizeOf(LongInt);
    tnsLong:
      Result := SizeOf(Int64);
  end;
end;

{ TTopazXTypeFloat }

constructor TTopazXTypeFloat.Create(const ASize: TTopazXTypeFloatSize);
begin
  inherited Create;

  FSize := ASize;

  case ASize of
    tfsSingle:
      FKind := okSingle;
    tfsDouble:
      FKind := okDouble;
    tfsCurrency:
      FKind := okCurrency;
  end;
end;

function TTopazXTypeFloat.CreateObjectSingle(const AValue: Single
  ): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueSingle(Result, AValue);
end;

function TTopazXTypeFloat.CreateObjectDouble(const AValue: Double
  ): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueDouble(Result, AValue);
end;

function TTopazXTypeFloat.CreateObjectCurrency(const AValue: Currency
  ): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueCurrency(Result, AValue);
end;

procedure TTopazXTypeFloat.UpdateValueSingle(AObject: TTopazXObject;
  const AValue: Single);
begin
  PSingle(AObject.FData)^ := AValue;
end;

procedure TTopazXTypeFloat.UpdateValueDouble(AObject: TTopazXObject;
  const AValue: Double);
begin
  PDouble(AObject.FData)^ := AValue;
end;

procedure TTopazXTypeFloat.UpdateValueCurrency(AObject: TTopazXObject;
  const AValue: Currency);
begin
  PCurrency(AObject.FData)^ := AValue;
end;

function TTopazXTypeFloat.CompatibileWith(const AType: TTopazXType;
  const ACheckClass: Boolean): Boolean;
begin
  Result := inherited CompatibileWith(AType, ACheckClass);
end;

function TTopazXTypeFloat.Name: TTopazSourceString;
begin
  case FSize of
    tfsSingle:
      Result := 'SINGLE';
    tfsDouble:
      Result := 'DOUBLE';
    tfsCurrency:
      Result := 'CURRENCY';
  end;
end;

procedure TTopazXTypeFloat.InitializeObject(AObject: TTopazXObject);
var
  ptr: packed record
    case TTopazXTypeNaturalSize of
      tfsSingle: (ptrS: ^Single);
      tfsDouble: (ptrD: ^Double);
      tfsCurrency: (ptrC: ^Currency);
  end;
begin
  case FSize of
    tfsSingle: begin
      New(ptr.ptrS);
      ptr.ptrS^ := 0;
      AObject.FData := ptr.ptrS;
    end;
    tfsDouble: begin
      New(ptr.ptrD);
      ptr.ptrD^ := 0;
      AObject.FData := ptr.ptrD;
    end;
    tfsCurrency: begin
      New(ptr.ptrC);
      ptr.ptrC^ := 0;
      AObject.FData := ptr.ptrC;
    end;
  end;
end;

procedure TTopazXTypeFloat.FinalizeObject(AObject: TTopazXObject);
var
  ptr: packed record
    case TTopazXTypeNaturalSize of
      tfsSingle: (ptrS: ^Single);
      tfsDouble: (ptrD: ^Double);
      tfsCurrency: (ptrC: ^Currency);
  end;
begin
  case FSize of
    tfsSingle: begin
      ptr.ptrS := AObject.FData;
      Dispose(ptr.ptrS);
    end;
    tfsDouble: begin
      ptr.ptrD := AObject.FData;
      Dispose(ptr.ptrD);
    end;
    tfsCurrency: begin
      ptr.ptrC := AObject.FData;
      Dispose(ptr.ptrC);
    end;
  end;

  AObject.FData := nil;
end;

function TTopazXTypeFloat.TypeSize: SizeInt;
begin
  case FSize of
    tfsSingle:
      Result := SizeOf(Single);
    tfsDouble:
      Result := SizeOf(Double);
    tfsCurrency:
      Result := SizeOf(Currency);
  end;
end;

{ TTopazXTypeBoolean }

constructor TTopazXTypeBoolean.Create;
begin
  inherited Create;

  FKind := okBoolean;
end;

function TTopazXTypeBoolean.CreateObject(const AValue: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValue(Result, AValue);
end;

procedure TTopazXTypeBoolean.UpdateValue(AObject: TTopazXObject;
  const AValue: Boolean);
begin
  PBoolean(AObject.FData)^ := AValue;
end;

function TTopazXTypeBoolean.CompatibileWith(const AType: TTopazXType;
  const ACheckClass: Boolean): Boolean;
begin
  Result := inherited CompatibileWith(AType, ACheckClass);
end;

function TTopazXTypeBoolean.Name: TTopazSourceString;
begin
  Result := 'BOOLEAN';
end;

procedure TTopazXTypeBoolean.InitializeObject(AObject: TTopazXObject);
var
  ptr: ^Boolean;
begin
  New(ptr);
  ptr^ := false;
  AObject.FData := ptr;
end;

procedure TTopazXTypeBoolean.FinalizeObject(AObject: TTopazXObject);
var
  ptr: ^Boolean;
begin
  ptr := AObject.FData;
  Dispose(ptr);
  AObject.FData := nil;
end;

function TTopazXTypeBoolean.TypeSize: SizeInt;
begin
  Result := SizeOf(Boolean);
end;

{ TTopazXTypeChar }

constructor TTopazXTypeChar.Create(const AWide: Boolean);
begin
  inherited Create;

  FWide := AWide;

  if AWide then
    FKind := okWideChar
  else
    FKind := okChar;
end;

function TTopazXTypeChar.CreateObjectChar(const AValue: Char): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueChar(Result, AValue);
end;

function TTopazXTypeChar.CreateObjectWideChar(const AValue: WideChar
  ): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueWideChar(Result, AValue);
end;

procedure TTopazXTypeChar.UpdateValueChar(AObject: TTopazXObject;
  const AValue: Char);
begin
  PChar(AObject.FData)^ := AValue;
end;

procedure TTopazXTypeChar.UpdateValueWideChar(AObject: TTopazXObject;
  const AValue: WideChar);
begin
  PWideChar(AObject.FData)^ := AValue;
end;

function TTopazXTypeChar.CompatibileWith(const AType: TTopazXType;
  const ACheckClass: Boolean): Boolean;
begin
  Result := inherited CompatibileWith(AType, ACheckClass);
end;

function TTopazXTypeChar.Name: TTopazSourceString;
begin
  Result := IfThen(FWide, 'WIDECHAR', 'CHAR');
end;

procedure TTopazXTypeChar.InitializeObject(AObject: TTopazXObject);
var
  ptr: packed record
    case Boolean of
      false: (ptrC: ^Char);
      true: (ptrW: ^WideChar);
  end;
begin
  case FWide of
    false: begin
      New(ptr.ptrC);
      ptr.ptrC^ := #0;
      AObject.FData := ptr.ptrC;
    end;
    true: begin
      New(ptr.ptrW);
      ptr.ptrW^ := #0;
      AObject.FData := ptr.ptrW;
    end;
  end;
end;

procedure TTopazXTypeChar.FinalizeObject(AObject: TTopazXObject);
var
  ptr: packed record
    case Boolean of
      false: (ptrC: ^Char);
      true: (ptrW: ^WideChar);
  end;
begin
  case FWide of
    false: begin
      ptr.ptrC := AObject.FData;
      Dispose(ptr.ptrC);
    end;
    true: begin
      ptr.ptrW := AObject.FData;
      Dispose(ptr.ptrW);
    end;
  end;

  AObject.FData := nil;
end;

function TTopazXTypeChar.TypeSize: SizeInt;
begin
  Result := IfThen(FWide, SizeOf(WideChar), SizeOf(Char));
end;

{ TTopazXTypeCString }

constructor TTopazXTypeCString.Create(const AWide: Boolean);
begin
  inherited Create;

  FWide := AWide;

  if AWide then
    FKind := okPWideChar
  else
    FKind := okPChar;
end;

function TTopazXTypeCString.CreateObjectCString(const AValue: PChar
  ): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueCString(Result, AValue);
end;

function TTopazXTypeCString.CreateObjectCWideString(const AValue: PWideChar
  ): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueCWideString(Result, AValue);
end;

procedure TTopazXTypeCString.UpdateValueCString(AObject: TTopazXObject;
  const AValue: PChar);
begin
  FinalizeObject(AObject);
  AObject.FData := strnew(AValue);
end;

procedure TTopazXTypeCString.UpdateValueCWideString(AObject: TTopazXObject;
  const AValue: PWideChar);
begin
  FinalizeObject(AObject);
  AObject.FData := strnew(AValue);
end;

function TTopazXTypeCString.CompatibileWith(const AType: TTopazXType;
  const ACheckClass: Boolean): Boolean;
begin
  Result := inherited CompatibileWith(AType, ACheckClass);
end;

function TTopazXTypeCString.Name: TTopazSourceString;
begin
  Result := IfThen(FWide, 'CWIDESTRING', 'CSTRING');
end;

procedure TTopazXTypeCString.InitializeObject(AObject: TTopazXObject);
begin
  AObject.FData := nil;
end;

procedure TTopazXTypeCString.FinalizeObject(AObject: TTopazXObject);
var
  ptr: packed record
    case Boolean of
      false: (ptrS: PChar);
      true: (ptrW: PWideChar);
  end;
begin
  if not Assigned(AObject.FData) then exit;

  case FWide of
    false: begin
      ptr.ptrS := AObject.FData;
      StrDispose(ptr.ptrS);
    end;
    true: begin
      ptr.ptrW := AObject.FData;
      StrDispose(ptr.ptrW);
    end;
  end;

  AObject.FData := nil;
end;

function TTopazXTypeCString.TypeSize: SizeInt;
begin
  Result := SizeOf(Pointer);
end;

{ TTopazXTypeString }

constructor TTopazXTypeString.Create(const ACoding: TTopazXTypeStringCoding);
begin
  inherited Create;

  FCoding := ACoding;
  FCustomCode := 0;

  case ACoding of
    tscAnsi:
      FKind := okAnsiString;
    tscWide:
      FKind := okWideString;
    tscRaw, tscCustom:
      FKind := okRawByteString;
    tscUnicode:
      FKind := okUnicodeString;
  end;
end;

constructor TTopazXTypeString.Create(const ACustomCode: TSystemCodePage);
begin
  inherited Create;

  FKind := okRawByteString;

  FCoding := tscRaw;
  FCustomCode := ACustomCode;
end;

function TTopazXTypeString.CreateObjectAnsi(const AValue: AnsiString
  ): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueAnsi(Result, AValue);
end;

function TTopazXTypeString.CreateObjectWide(const AValue: WideString
  ): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueWide(Result, AValue);
end;

function TTopazXTypeString.CreateObjectRaw(const AValue: RawByteString
  ): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueRaw(Result, AValue);
end;

function TTopazXTypeString.CreateObjectUnicode(const AValue: UnicodeString
  ): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueUnicode(Result, AValue);
end;

function TTopazXTypeString.CreateObjectCustom(const AValue: RawByteString
  ): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueCustom(Result, AValue);
end;

procedure TTopazXTypeString.UpdateValueAnsi(AObject: TTopazXObject;
  const AValue: AnsiString);
begin
  AnsiString(AObject.FData) := AValue;
end;

procedure TTopazXTypeString.UpdateValueWide(AObject: TTopazXObject;
  const AValue: WideString);
begin
  WideString(AObject.FData) := AValue;
end;

procedure TTopazXTypeString.UpdateValueRaw(AObject: TTopazXObject;
  const AValue: RawByteString);
begin
  RawByteString(AObject.FData) := AValue;
end;

procedure TTopazXTypeString.UpdateValueUnicode(AObject: TTopazXObject;
  const AValue: UnicodeString);
begin
  UnicodeString(AObject.FData) := AValue;
end;

procedure TTopazXTypeString.UpdateValueCustom(AObject: TTopazXObject;
  const AValue: RawByteString);
begin
  RawByteString(AObject.FData) := AValue;
  SetCodePage(RawByteString(AObject.FData), FCustomCode);
end;

function TTopazXTypeString.CompatibileWith(const AType: TTopazXType;
  const ACheckClass: Boolean): Boolean;
begin
  Result := inherited CompatibileWith(AType, ACheckClass);
end;

function TTopazXTypeString.Name: TTopazSourceString;
begin
  case FCoding of
    tscAnsi:
      Result := 'ANSISTRING';
    tscWide:
      Result := 'WIDESTRING';
    tscRaw:
      Result := 'RAWBYTESTRING';
    tscUnicode:
      Result := 'UNICODESTRING';
    tscCustom:
      Result := 'STRING(' + IntToHex(FCustomCode) {%H-}+ ')';
  end;
end;

procedure TTopazXTypeString.InitializeObject(AObject: TTopazXObject);
begin
  case FCoding of
    tscAnsi:
      AnsiString(AObject.FData) := '';
    tscWide:
      WideString(AObject.FData) := '';
    tscRaw, tscCustom:
      RawByteString(AObject.FData) := '';
    tscUnicode:
      UnicodeString(AObject.FData) := '';
  end;
end;

procedure TTopazXTypeString.FinalizeObject(AObject: TTopazXObject);
begin
  InitializeObject(AObject);
  AObject.FData := nil;
end;

function TTopazXTypeString.TypeSize: SizeInt;
begin
  Result := SizeOf(Pointer);
end;

{ TTopazXTypeArray }

constructor TTopazXTypeArray.Create(AArrayType: TTopazXType);
begin
  inherited Create;

  FKind := okArray;

  FArrayType := AArrayType;
end;

function TTopazXTypeArray.CompatibileWith(const AType: TTopazXType;
  const ACheckClass: Boolean): Boolean;
begin
  Result := inherited CompatibileWith(AType, ACheckClass);
end;

function TTopazXTypeArray.Name: TTopazSourceString;
begin
  Result := 'ARRAY OF ' + FArrayType.Name;
end;

procedure TTopazXTypeArray.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);
end;

procedure TTopazXTypeArray.FinalizeObject(AObject: TTopazXObject);
begin
  inherited FinalizeObject(AObject);
end;

function TTopazXTypeArray.TypeSize: SizeInt;
begin
  Result := SizeOf(Pointer);
end;

{ TTopazXTypePointer }

constructor TTopazXTypePointer.Create;
begin
  inherited Create;

  FKind := okPointer;
end;

function TTopazXTypePointer.CompatibileWith(const AType: TTopazXType;
  const ACheckClass: Boolean): Boolean;
begin
  Result := inherited CompatibileWith(AType, ACheckClass);
end;

function TTopazXTypePointer.Name: TTopazSourceString;
begin
  Result := 'POINTER';
end;

procedure TTopazXTypePointer.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);
end;

procedure TTopazXTypePointer.FinalizeObject(AObject: TTopazXObject);
begin
  inherited FinalizeObject(AObject);
end;

function TTopazXTypePointer.TypeSize: SizeInt;
begin
  Result := SizeOf(Pointer);
end;

{ TTopazXTypeDelegate }

constructor TTopazXTypeDelegate.Create;
begin
  inherited Create;

  FKind := okCallable;
end;

function TTopazXTypeDelegate.CompatibileWith(const AType: TTopazXType;
  const ACheckClass: Boolean): Boolean;
begin
  Result := inherited CompatibileWith(AType, ACheckClass);
end;

function TTopazXTypeDelegate.Name: TTopazSourceString;
begin
  Result := 'DELEGATE';
end;

procedure TTopazXTypeDelegate.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);
end;

procedure TTopazXTypeDelegate.FinalizeObject(AObject: TTopazXObject);
begin
  inherited FinalizeObject(AObject);
end;

function TTopazXTypeDelegate.TypeSize: SizeInt;
begin
  Result := SizeOf(Pointer);
end;

{ TTopazXObject }

constructor TTopazXObject.Create(ATyp: TTopazXType);
begin
  inherited Create;

  FData := nil;
  FTyp := ATyp;
  FTypData := nil;

  if Assigned(FTyp) then
    FTyp.InitializeObject(Self);
end;

destructor TTopazXObject.Destroy;
begin
  if Assigned(FTyp) then
    FTyp.FinalizeObject(Self);

  inherited Destroy;
end;

procedure TTopazXObject.PerformUnaryOperation(
  const AOperand: TTopazSourceTokenKind; out AOptionalResult: TTopazXObject);
begin
  AOptionalResult := nil;


end;

procedure TTopazXObject.PerformBinaryOperation(AOther: TTopazXObject;
  const AOperand: TTopazSourceTokenKind; out AOptionalResult: TTopazXObject);
begin
  AOptionalResult := nil;


end;

end.

