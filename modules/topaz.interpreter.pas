{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Interpreter Core Module
}

unit Topaz.Interpreter;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}
{$inline on}

{$IF FPC_FULLVERSION >= 30101}
  {$DEFINE FPC_NEW_ARRAYS}
{$ENDIF}

interface

uses
  {$IFDEF WINDOWS}Windows{$ELSE}BaseUnix, Unix, ctypes{$ENDIF},
  Classes, SysUtils, Math, syncobjs, sha1, DynHashArray,
  Topaz.SourceUtils, Topaz.FastContainers, Topaz.Parser.Common,
  Topaz.ErrorCodes, Topaz.Lexer, Topaz.TopazAssembly;

type

  TTopazObjectKind = (
    okInstance := 0, okCallable,
    okPointer,
    okByte, okShortInt, okSmallInt, okWord, okLongInt, okLongWord, okInt64,
    okQWord,
    okSingle, okDouble, okCurrency,
    okBoolean,
    okChar, okWideChar,
    okAnsiString, okWideString, okRawByteString,
    okUnicodeString, okPChar, okPWideChar,
    okEnum, okRange, okRecord, okUnion, okArray, okMetaClass, okType,
    okNone
  );

  TTopazObject = class;
  TTopazTypeDefinition = class;
  TTopazInterpreter = class;
  TTopazContextGarbageCollector = class;

  { ETopazResolverError }

  ETopazResolverError = class(ETopazSourceError)
  public
    constructor Create(const AStart, AEnd: TTopazSourcePosition;
      const AMsg: TTopazSourceString; const ACode: TTopazSourceSize;
      const AInterpreter: TObject);
  end;

  { ETopazRuntimeError }

  ETopazRuntimeError = class(ETopazSourceError)
  private
    FCatchable: Boolean;
  public
    constructor Create(const AStart, AEnd: TTopazSourcePosition;
      const AMsg: TTopazSourceString; const ACode: TTopazSourceSize;
      const AInterpreter: TObject; ACatchable: Boolean = False);

    property Catchable: Boolean read FCatchable write FCatchable;
  end;

  { ETopazKeyboardInterrupt }

  ETopazKeyboardInterrupt = class(ETopazRuntimeError)
  public
    constructor Create;
  end;

  { TTopazNativeArray }

  TTopazNativeArray = packed record
  private
    FPtrArray: RawPointerArray;

    function GetElement(i: SizeInt): TTopazObject;
    procedure SetElement(i: SizeInt; AValue: TTopazObject);
  public
    Data: array of TTopazObject;
    DataKind: TTopazTypeDefinition;
  public
    constructor Create(const AKind: TTopazTypeDefinition; AData: array of TTopazObject);
    procedure Init(const AKind: TTopazTypeDefinition);
    procedure Finalize;
    procedure Add(const AObject: TTopazObject; const AAddRef: Boolean = false);
    procedure Insert(AID: SizeInt; const AObject: TTopazObject;
      const AAddRef: Boolean = false);
    procedure Remove(AID: SizeInt);
    procedure Delete(AFrom, ATo: SizeInt);
    function Size: SizeInt;
    procedure Resize(const ASize: SizeInt; const AInterpreter: TTopazInterpreter = nil;
      const ACollector: TTopazContextGarbageCollector = nil); // SetLength
    procedure AddRefs;
    procedure DecRefs;
    function GetPtr: Pointer;
    function GetRawPtr: Pointer;
    function AsString: UnicodeString;

    property Element[i: SizeInt]: TTopazObject read GetElement write SetElement; default; // internal
  public
    class operator = (a, b: TTopazNativeArray): Boolean;
  end;

  { TTopazNativeEnumElement }

  TTopazNativeEnumElement = packed record
  public
    Name: TTopazSourceString;
    Value: Int64;
  public
    constructor Create(const AName: TTopazSourceString; const AValue: Int64);

    class operator =(a, b: TTopazNativeEnumElement): Boolean; inline;
    class operator <(a, b: TTopazNativeEnumElement): Boolean; inline;
  end;

  PTopazNativeEnumElement = ^TTopazNativeEnumElement;
  TTopazNativeRangeValueType = (rvtInteger, rvtDouble, rvtChar, rvtString);

  { TTopazNativeRangeValue }

  TTopazNativeRangeValue = packed record
  public
    constructor Create(const AValue: Int64);
    constructor Create(const AValue: Double);
    constructor Create(const AValue: WideChar);
    constructor Create(const AValue: WideString);

    function GetPtr: Pointer;
    function AsString: WideString;
    procedure Ensure;

    class operator =(a, b:TTopazNativeRangeValue): Boolean;
    class operator <(a, b:TTopazNativeRangeValue): Boolean;
    class operator >(a, b:TTopazNativeRangeValue): Boolean;
    class operator -(a: TTopazNativeRangeValue): TTopazNativeRangeValue;
    class operator +(a, b: TTopazNativeRangeValue): TTopazNativeRangeValue;
    class operator -(a, b: TTopazNativeRangeValue): TTopazNativeRangeValue;
    class operator *(a, b: TTopazNativeRangeValue): TTopazNativeRangeValue;
    class operator /(a, b: TTopazNativeRangeValue): TTopazNativeRangeValue;
    class operator div(a, b: TTopazNativeRangeValue): TTopazNativeRangeValue;
    class operator mod(a, b: TTopazNativeRangeValue): TTopazNativeRangeValue;
    class operator **(a, b: TTopazNativeRangeValue): TTopazNativeRangeValue;
    class operator shl(a, b: TTopazNativeRangeValue): TTopazNativeRangeValue;
    class operator shr(a, b: TTopazNativeRangeValue): TTopazNativeRangeValue;
    class operator and(a, b: TTopazNativeRangeValue): TTopazNativeRangeValue;
    class operator or(a, b: TTopazNativeRangeValue): TTopazNativeRangeValue;
    class operator xor(a, b: TTopazNativeRangeValue): TTopazNativeRangeValue;
    class operator :=(a: TTopazNativeRangeValue): Int64;
    class operator :=(a: TTopazNativeRangeValue): Double;
    class operator :=(a: TTopazNativeRangeValue): WideChar;
    class operator :=(a: TTopazNativeRangeValue): WideString;
  public
    FSValue: WideString;
    FType: TTopazTypeDefinition;

    case Kind: TTopazNativeRangeValueType of
      rvtInteger: (FIValue: Int64);
      rvtDouble: (FDValue: Double);
      rvtChar: (FCValue: WideChar);
      rvtString: ();
  end;

  { TTopazNativePointer }

  TTopazNativePointer = packed class
  private
    FData: Pointer;
    FFreeable: Boolean;
    FSize: PtrUInt;
    FCustom: Boolean;
  public
    constructor Create;
    constructor Create(const AData: Pointer; const ASize: SizeInt);
    constructor CreateCustom(const AData: Pointer; const ASize: SizeInt);
    constructor Create(const APtr: TTopazNativePointer);
    destructor Destroy; override;

    procedure NewPtr(const ASize: SizeInt);
    procedure FreePtr;
    function SizePtr: PtrUInt; inline;
    procedure ResizePtr(const ANewSize: PtrUInt);
    function AddressPtr: PtrUInt; inline;
    procedure ChangeAddressPtr(const AAddr: PtrUInt);

    function Clone: TTopazNativePointer;
    function IsDefaultNil: Boolean; inline;
    function Compare(const APtr: TTopazNativePointer): TValueSign;

    property Data: Pointer read FData write FData;
    property Freeable: Boolean read FFreeable write FFreeable;
    property Custom: Boolean read FCustom;
  end;

const
  TOPAZNATIVEPTR_ALLOWED_TYPES = [okPointer..okRecord];

type

  { TTopazNativeRecordFieldType }

  TTopazNativeRecordFieldType = packed class
  public
    TypeDef: TTopazTypeDefinition;
    CustomTypeDef: Boolean;
    Offset, ArraySize, TypeSize: SizeInt; // ArraySize = 0 <=> not array

    constructor Create(ATypeDef: TTopazTypeDefinition; ACustomTypeDef: Boolean;
      AOffset, AArraySize, ATypeSize: SizeInt);
    destructor Destroy; override;
  end;

  TTopazNativeRecordFieldTypeMap = packed class(specialize TTopazClassHashMap<TTopazSourceString, TTopazNativeRecordFieldType, TTopazHashMapStringFunction>);

  { TTopazNativeRecordType }

  TTopazNativeRecordType = packed class
  private
    FFields: TTopazNativeRecordFieldTypeMap;
    FUnion: Boolean;
    FHash: UInt32;

    function GetRealSize: SizeInt;
  public
    constructor Create(const AUnion: Boolean);
    destructor Destroy; override;

    function Clone: TTopazNativeRecordType;
    procedure UpdateHash;

    property Fields: TTopazNativeRecordFieldTypeMap read FFields;
    property Union: Boolean read FUnion;
    property RealSize: SizeInt read GetRealSize;
    property Hash: UInt32 read FHash;
  end;

  { TTopazNativeRecord }

  TTopazNativeRecord = packed class
  private
    FCustom: Boolean;
    FData: Pointer;
    FDataSize: PtrUInt;
    FType: TTopazTypeDefinition;
  public
    constructor Create(const AType: TTopazTypeDefinition; const ACustom: Boolean);
    destructor Destroy; override;

    procedure ResetFields;
    procedure FinalizeFields;
    procedure Clear(const AFree: Boolean);

    function GetMember(const AName: TTopazSourceString): TTopazObject; overload;
    function GetMember(const AName: TTopazSourceString; out AMember: TTopazObject): Boolean; overload;
    procedure SetMember(const AName: TTopazSourceString; const AValue: TTopazObject);

    property Data: Pointer read FData;
    property DataSize: PtrUInt read FDataSize;
    property Typ: TTopazTypeDefinition read FType;
    property Custom: Boolean read FCustom;
  end;

  { TTopazNativeRecordFieldHolder }

  TTopazNativeRecordFieldHolder = class(TTopazAbstractHolder)
  private
    FArraySize: SizeInt;
    FData: Pointer;
    FType: TTopazTypeDefinition;
    FTypeSize: SizeInt;
  public
    constructor Create(AData: Pointer; AType: TTopazTypeDefinition;
      AArraySize, ATypeSize: SizeInt);

    property Data: Pointer read FData;
    property Typ: TTopazTypeDefinition read FType;
    property ArraySize: SizeInt read FArraySize;
    property TypeSize: SizeInt read FTypeSize;
  end;

  TTopazCallable = class;
  TTopazClass = class;
  TTopazClassInstance = class;

  { TTopazObjectData }

  PTopazObjectData = ^TTopazObjectData;
  TTopazObjectData = packed record
  public
    function Clone: TTopazObjectData;
    function GetPtr: Pointer; // raw pointer for external usage

    class operator :=(a: TTopazObjectData): Byte;
    class operator :=(a: TTopazObjectData): ShortInt;
    class operator :=(a: TTopazObjectData): SmallInt;
    class operator :=(a: TTopazObjectData): Word;
    class operator :=(a: TTopazObjectData): LongInt;
    class operator :=(a: TTopazObjectData): LongWord;
    class operator :=(a: TTopazObjectData): Int64;
    class operator :=(a: TTopazObjectData): QWord;
    class operator :=(a: TTopazObjectData): Single;
    class operator :=(a: TTopazObjectData): Double;
    class operator :=(a: TTopazObjectData): Currency;
    class operator :=(a: TTopazObjectData): Boolean;
    class operator :=(a: TTopazObjectData): Char;
    class operator :=(a: TTopazObjectData): WideChar;
    class operator :=(a: TTopazObjectData): AnsiString;
    class operator :=(a: TTopazObjectData): WideString;
    class operator :=(a: TTopazObjectData): RawByteString;
    class operator :=(a: TTopazObjectData): UnicodeString;
    class operator :=(a: TTopazObjectData): PChar;
    class operator :=(a: TTopazObjectData): PWideChar;
  public
    FAnsiString: AnsiString;
    FWideString: WideString;
    FRawByteString: RawByteString;
    FUnicodeString: UnicodeString;
    FArray: TTopazNativeArray;
    FRange: TTopazNativeRangeValue;

    case Kind: TTopazObjectKind of
      okInstance: (FInstance: TTopazClassInstance; FFreeInstance: Boolean);
      okCallable: (FCallable: TTopazCallable; FStandalone: Boolean);
      okPointer: (FPointer: TTopazNativePointer);
      okByte: (FByte: Byte);
      okShortInt: (FShortInt: ShortInt);
      okSmallInt: (FSmallInt: SmallInt);
      okWord: (FWord: Word);
      okLongInt: (FLongInt: LongInt);
      okLongWord: (FLongWord: LongWord);
      okInt64: (FInt64: Int64);
      okQWord: (FQWord: QWord);
      okSingle: (FSingle: Single);
      okDouble: (FDouble: Double);
      okCurrency: (FCurrency: Currency);
      okBoolean: (FBoolean: Boolean);
      okChar: (FChar: Char);
      okWideChar: (FWideChar: WideChar);
      okAnsiString: ();
      okWideString: ();
      okRawByteString: ();
      okUnicodeString: ();
      okPChar: (FPChar: PChar);
      okPWideChar: (FPWideChar: PWideChar);
      okEnum: (FEnumValue: Int64);
      okRange: ();
      okArray: ();
      okMetaClass: (FMetaClass: TTopazClass);
      okRecord: (FRecord: TTopazNativeRecord);
      okType: (FType: TTopazTypeDefinition);
      okNone: (FHolder: TObject; FFreeHolder: Boolean);
  end;

const
  TOPAZ_VALID_MARK: LongWord = $ABCDEFDC; // for GC and memory safety

type

  { TTopazObject }

  TTopazObject = class
  private
    FData: TTopazObjectData;
    FInterpreter: TTopazInterpreter;
    FRefCount, FSetCount: SizeInt;
    FTypeDef: TTopazTypeDefinition;
    FCustomDef, FIsVar, FIsLiteral: Boolean;
    FVarPtr: TObject;
    FValidMark: LongWord;

    function ManageOp(const AOperator: TTopazSourceString; const AObject: TTopazObject;
      var AResult: TTopazObject): Boolean;
    function ManageOpEx(const AOperator: TTopazSourceString; const AObject: TTopazObject;
      var AResult: TTopazObject): Boolean;
  protected class var
    FNil: TTopazObject;
    FNilPtr: TTopazNativePointer;
  public
    class function NilObject: TTopazObject; static; inline;
    class function NilPointer: TTopazNativePointer; static; inline;
  public
    constructor Create;
    constructor Create(const AInstance: TTopazClassInstance; const AFreeInstance: Boolean = true;
      const ATypeDef: TTopazTypeDefinition = nil);
    constructor Create(const ACallable: TTopazCallable; const AStandalone: Boolean);
    constructor Create(const APointer: TTopazNativePointer);
    constructor Create(const AByte: Byte);
    constructor Create(const AShortInt: ShortInt);
    constructor Create(const ASmallInt: SmallInt);
    constructor Create(const AWord: Word);
    constructor Create(const ALongInt: LongInt);
    constructor Create(const ALongWord: LongWord);
    constructor Create(const AInt64: Int64; const AIsEnum: Boolean = false;
      const ATypeDef: TTopazTypeDefinition = nil);
    constructor Create(const AQWord: QWord);
    constructor Create(const ASingle: Single);
    constructor Create(const ADouble: Double);
    constructor Create(const ACurrency: Currency);
    constructor Create(const ABoolean: Boolean);
    constructor Create(const AChar: Char);
    constructor Create(const AWideChar: WideChar);
    constructor Create(const AAnsiString: AnsiString);
    constructor Create(const AWideString: WideString);
    constructor Create(const ARawByteString: RawByteString);
    constructor Create(const AUnicodeString: UnicodeString);
    constructor Create(const APChar: PChar);
    constructor Create(const APWideChar: PWideChar);
    constructor Create(const AMetaClass: TTopazClass);
    constructor Create(const AArray: TTopazNativeArray);
    constructor Create(const ARange: TTopazNativeRangeValue);
    constructor Create(const ARecord: TTopazNativeRecord);
    constructor Create(const AType: TTopazTypeDefinition; const AIsCustom: Boolean);
    constructor CreateHolder(const AHolder: TObject; const AFree: Boolean = false);

    destructor Destroy; override;

    procedure IncRef;
    procedure DecRef;
    procedure IncSetRef;
    procedure DecSetRef;

    function IsNil: Boolean;
    function IsInstance: Boolean;
    function IsCallable: Boolean;
    function IsFloat: Boolean;
    function IsInteger: Boolean;
    function IsUnsignedInteger: Boolean;
    function IsSignedInteger: Boolean;
    function IsRangeInteger: Boolean;
    function IsRangeDouble: Boolean;
    function IsRangeNumber: Boolean;
    function IsNumber: Boolean;
    function IsString: Boolean;
    function IsBoolean: Boolean;
    function IsChar: Boolean;
    function IsCharOrString: Boolean;
    function IsPointer: Boolean;
    function IsEnum: Boolean;
    function IsRange: Boolean;
    function IsArray: Boolean;
    function IsMetaClass: Boolean;
    function IsType: Boolean;
    function IsHolder: Boolean;

    function DataType: TTopazObjectKind; inline;
    function TypeName: TTopazSourceString;
    function CreateTypeInfo: TTopazObject;
    function GetAttributes: TTopazObject;
    function IsNative: Boolean;
    function GetInstanceSize: SizeInt;
    function CanIncAndDec: Boolean;

    function Clone: TTopazObject; virtual;
    function IsConnected: Boolean; inline;
    function IsSmaller(AObject: TTopazObject; const AParams: array of Pointer): Boolean;

    function OpPlus: TTopazObject;
    function OpMinus: TTopazObject;
    function OpNot: TTopazObject;
    function OpAdd(const AObject: TTopazObject): TTopazObject;
    function OpSub(const AObject: TTopazObject): TTopazObject;
    function OpMul(const AObject: TTopazObject): TTopazObject;
    function OpIDiv(const AObject: TTopazObject): TTopazObject;
    function OpRDiv(const AObject: TTopazObject): TTopazObject;
    function OpMod(const AObject: TTopazObject): TTopazObject;
    function OpPower(const AObject: TTopazObject): TTopazObject;
    function OpShl(const AObject: TTopazObject): TTopazObject;
    function OpShr(const AObject: TTopazObject): TTopazObject;
    function OpCast(const AType: TTopazTypeDefinition): TTopazObject;
    function OpNotEqual(const AObject: TTopazObject): TTopazObject;
    function OpEqual(const AObject: TTopazObject): TTopazObject;
    function OpLess(const AObject: TTopazObject): TTopazObject;
    function OpLessEqual(const AObject: TTopazObject): TTopazObject;
    function OpGreater(const AObject: TTopazObject): TTopazObject;
    function OpGreaterEqual(const AObject: TTopazObject): TTopazObject;
    function OpDifference(const AObject: TTopazObject): TTopazObject;
    function OpIn(const AObject: TTopazObject): TTopazObject;
    function OpIs(const AObject: TTopazObject): TTopazObject;
    function OpAs(const AObject: TTopazObject): TTopazObject;
    function OpAnd(const AObject: TTopazObject): TTopazObject;
    function OpOr(const AObject: TTopazObject): TTopazObject;
    function OpXor(const AObject: TTopazObject): TTopazObject;
    procedure OpInc;
    procedure OpDec;

    procedure SetTypeDefinition(const ADef: TTopazTypeDefinition;
      const ACustom: Boolean; const AAdjust: Boolean = true);
    procedure AdjustValue(const AType: TTopazTypeDefinition);

    function AsString: UnicodeString;
    function AsBoolean: Boolean;
    function AsFloat: Double;
    function AsSignedInteger: Int64;
    function AsUnsignedInteger: QWord;
    function AsChar: WideChar;
    function AsCString: Pointer;

    function DataPtr: PTopazObjectData; inline;

    class function CreateDefault(const ATypeDef: TTopazTypeDefinition;
      const AInterpreter: TTopazInterpreter = nil): TTopazObject;

    property Interpreter: TTopazInterpreter read FInterpreter write FInterpreter;

    property Data: TTopazObjectData read FData write FData;
    property RefCount: SizeInt read FRefCount;
    property SetCount: SizeInt read FSetCount; // for gc assignments
    property TypeDefinition: TTopazTypeDefinition read FTypeDef write FTypeDef;
    property IsVar: Boolean read FIsVar write FIsVar;
    property VarPtr: TObject read FVarPtr write FVarPtr;
    property IsLiteral: Boolean read FIsLiteral write FIsLiteral;
    property HasCustomType: Boolean read FCustomDef;
  end;

  TTopazObjects = specialize TTopazObjectList<TTopazObject>;
  TTopazObjectArray = packed array of TTopazObject;
  TTopazObjectArrayList = class(specialize TTopazList<TTopazObject>);
  TTopazObjectArrayHelper = specialize TTopazArrayHelper<TTopazObject>;

  { TTopazObjectMap }

  TTopazObjectMap = class(specialize TTopazClassMap<TTopazSourceString, TTopazObject>);

  TTopazVariable = class;
  TTopazCallables = class;
  TTopazProperty = class;
  TTopazTypeExtension = class;
  TTopazNamespace = class;

  TTopazObjectElementKind = (oeVar, oeConst, oeType, oeFunctions, oeProperty,
    oeExtension, oeNamespace);

  { TTopazObjectElement }

  TTopazObjectElement = class(TObject)
  private
    FElementKind: TTopazObjectElementKind;
    FCallables: TTopazCallables;
    FIsLocal: Boolean;
  public
    HintDirectives: TTopazHintDirectives;
    HintDirectivesKinds: TTopazHintDirectiveKinds;
    Attributes: TTopazNativeArray;
  public
    constructor Create(const AKind: TTopazObjectElementKind);
    destructor Destroy; override;

    function AsVariable: TTopazVariable; inline;
    function AsConstant: TTopazVariable; inline;
    function AsType: TTopazTypeDefinition; inline;
    function AsFunctions: TTopazCallables; inline;
    function AsProperty: TTopazProperty; inline;
    function AsExtension: TTopazTypeExtension; inline;
    function AsNamespace: TTopazNamespace; inline;

    function IsVariable: Boolean; inline;
    function IsConstant: Boolean; inline;
    function IsType: Boolean; inline;
    function IsFunctions: Boolean; inline;
    function IsProperty: Boolean; inline;
    function IsExtension: Boolean; inline;
    function IsNamespace: Boolean; inline;

    property ElementKind: TTopazObjectElementKind read FElementKind;
    property IsLocal: Boolean read FIsLocal write FIsLocal;
  end;

  TTopazObjectElementsAliasMap = specialize TTopazHashMap<TTopazSourceString, Boolean, TTopazHashMapStringFunction>;

  { TTopazObjectElements }

  TTopazObjectElements = class(specialize TTopazClassHashMap<TTopazSourceString, TTopazObjectElement, TTopazHashMapStringFunction>)
  private
    FAliases: TTopazObjectElementsAliasMap;

    function GetAliases: TTopazObjectElementsAliasMap; inline;
    procedure AliasSafeRemove(var AElement: TTopazObjectElementsAliasMap.PTopazHashMapNode);
  protected
    procedure CloneProc(const AElement: TTopazObjectElement; out AValue: TTopazObjectElement);
    function FindDefaultProperty: TTopazProperty;
  public
    constructor Create;
    destructor Destroy; override;

    function HasAliases: Boolean; inline;

    property Aliases: TTopazObjectElementsAliasMap read GetAliases;
  end;

  TTopazObjectElementList = class(specialize TTopazList<TTopazObjectElement>);

  { TTopazSpecializedSimpleHolder }

  TTopazSpecializedSimpleHolder = class(specialize TTopazAnyHolder<TTopazSourceString>)
  public
    TypeNames: TTopazSourceTokenArray;
    BaseObj: TTopazObject;
  end;

  { TTopazNativeRange }

  TTopazNativeRange = packed record
  public
    constructor Create(const AIL, AIH: Int64);
    constructor Create(const ADL, ADH: Double);
    constructor Create(const ACL, ACH: WideChar);
    constructor Create(const ASL, ASH: WideString);

    function IsCompatibile(const AValue: TTopazNativeRangeValue): Boolean; overload;
    function IsCompatibile(const AValue: TTopazNativeRange): Boolean; overload;
    function IsCompatibile(const AValue: TTopazObject): Boolean; overload; // use if only types are compatibile
    function IsCompatibile(const ATypeDef: TTopazTypeDefinition): Boolean; overload;
  public
    FSLow, FSHigh: WideString;

    case Kind: TTopazNativeRangeValueType of
      rvtInteger: (FILow, FIHigh: Int64);
      rvtDouble: (FDLow, FDHigh: Double);
      rvtChar: (FCLow, FCHigh: WideChar);
      rvtString: ();
  end;

  { TTopazNativeEnum }

  TTopazNativeEnum = packed record
  private
    function ItemsCompare(const A, B: TTopazNativeEnumElement): TValueSign;
  public
    Items: array of TTopazNativeEnumElement;
  public
    function IsCompatibile(const AElement: TTopazNativeEnumElement): Boolean;

    procedure Add(const AElement: TTopazNativeEnumElement);
    function Get(const AValue: Int64): TTopazNativeEnumElement;
    function LastIndex: SizeInt; inline;
    function Ensure(const AValue: Int64): Int64; inline;
  end;

  TTopazVisibilityLevel = (vlPrivate, vlProtected, vlPublic);

  TTopazTypeDefinitionKind = (dkAlias, dkClass, dkPointer, dkBasic, dkArray,
    dkEnum, dkRange, dkMetaClass, dkAuto, dkRecord);

  { TTopazTypeDefinition }

  TTopazTypeDefinition = class(TTopazObjectElement)
  private
    FName: TTopazSourceString;
    FPartClass: TTopazClass;
    FPartEnum: TTopazNativeEnum;
    FPartType: TTopazTypeDefinition;
    FPartBasic: TTopazObjectKind;
    FPartRange: TTopazNativeRange;
    FPartRecord: TTopazNativeRecordType;
    FKind: TTopazTypeDefinitionKind;
    FTemporary: Boolean;
    FRefCount: SizeInt;
  public
    constructor CreateAlias(const AName: TTopazSourceString; const ATypeDef: TTopazTypeDefinition;
      const ATemp: Boolean = false);
    constructor CreateClass(const AName: TTopazSourceString; const AClass: TTopazClass;
      const ATemp: Boolean = false);
    constructor CreatePointer;
    constructor CreateBasic(const AName: TTopazSourceString; const ABasic: TTopazObjectKind;
      const ATemp: Boolean = false);
    constructor CreateArray(const AName: TTopazSourceString; const AArrayType: TTopazTypeDefinition;
      const ATemp: Boolean = false);
    constructor CreateMetaClass(const AName: TTopazSourceString; const AClassType: TTopazClass;
      const ATemp: Boolean = false);
    constructor CreateRange(const AName: TTopazSourceString; const ARange: TTopazNativeRange;
      const ATemp: Boolean = false);
    constructor CreateEnum(const AName: TTopazSourceString; const AEnum: TTopazNativeEnum;
      const ATemp: Boolean = false);
    constructor CreateRecord(const AName: TTopazSourceString; const ARecord: TTopazNativeRecordType;
      const ATemp: Boolean = false);
    constructor CreateAuto;
    destructor Destroy; override;

    function IsCompatibile(const ATypeDef: TTopazTypeDefinition): Boolean;
    function IsStrictCompatibile(const ATypeDef: TTopazTypeDefinition): Boolean;
    function IsCompatibileForExternal: Boolean;
    function IsCompatibileForRecord: Boolean;
    function WithoutAlias: TTopazTypeDefinition;
    function Clone: TTopazTypeDefinition;
    function GetDefaultValue: TTopazObject; inline;
    function IsSystem: Boolean; inline;
    function SizeForPointer: SizeInt;

    procedure IncRef;
    procedure DecRef;

    property PartClass: TTopazClass read FPartClass;
    property PartBasic: TTopazObjectKind read FPartBasic;
    property PartType: TTopazTypeDefinition read FPartType;
    property PartArray: TTopazTypeDefinition read FPartType;
    property PartMetaclass: TTopazClass read FPartClass;
    property PartRange: TTopazNativeRange read FPartRange;
    property PartEnum: TTopazNativeEnum read FPartEnum;
    property PartRecord: TTopazNativeRecordType read FPartRecord;

    property Name: TTopazSourceString read FName;
    property Kind: TTopazTypeDefinitionKind read FKind;
    property Temporary: Boolean read FTemporary write FTemporary;
  end;

  TTopazTypeDefinitionArray = array of TTopazTypeDefinition;
  TTopazTypeDefinitionArrayHelper = specialize TTopazArrayHelper<TTopazTypeDefinition>;

  { TTopazTypeDefinitionList }

  TTopazTypeDefinitionList = class(specialize TTopazList<TTopazTypeDefinition>)
  private class var
    FEmptyList: TTopazTypeDefinitionList;
  public
    constructor CreateTemp(const AObjects: TTopazObjects);

    class function EmptyList: TTopazTypeDefinitionList;
  end;

  { TTopazTypeDefinitions }

  TTopazTypeDefinitions = class(specialize TTopazClassMap<TTopazSourceString, TTopazTypeDefinition>)
  protected class var
    FDefs: TTopazTypeDefinitions;
  public
    constructor CreateTemp(const AObjects: TTopazObjects);
  protected
    procedure ResetDefaults;
  public
    class function IsDefault(const AName: TTopazSourceString): Boolean;
    class property Defaults: TTopazTypeDefinitions read FDefs;
  end;

  { TTopazTypeExtension }

  TTopazTypeExtension = class(TTopazObjectElement)
  private
    FElements: TTopazObjectElements;
    FName: TTopazSourceString;
    FTypeName: TTopazSourceString;
  public
    constructor Create(const AName, ATypeName: TTopazSourceString); virtual;
    destructor Destroy; override;

    property Name: TTopazSourceString read FName write FName;
    property TypeName: TTopazSourceString read FTypeName write FTypeName;
    property Elements: TTopazObjectElements read FElements;
  end;

  TTopazTypeExtensionArray = specialize TTopazArrayWrapper<TTopazTypeExtension>;

  { TTopazTypeExtensionsHolder }

  TTopazTypeExtensionsHolder = class(specialize TTopazAnyHolder<TTopazTypeExtensionArray>)
  private
    FBaseObject: TTopazObject;
    FElementName: TTopazSourceString;
  public
    constructor Create(const AData: TTopazTypeExtensionArray;
      const ABaseObject: TTopazObject; const AElementName: TTopazSourceString);

    property BaseObject: TTopazObject read FBaseObject write FBaseObject;
    property ElementName: TTopazSourceString read FElementName write FElementName;
  end;

  TTopazContext = class;

  { TTopazNamespace }

  TTopazNamespace = class(TTopazObjectElement)
  private
    FContext: TTopazContext;
    FName: TTopazSourceString;
    FPath: TTopazSourceString;
  public
    constructor Create(const AName, APath: TTopazSourceString; const AContext: TTopazContext);
    destructor Destroy; override;

    property Name: TTopazSourceString read FName write FName;
    property Path: TTopazSourceString read FPath write FPath;
    property Context: TTopazContext read FContext write FContext;
  end;

  TTopazNamespaces = specialize TTopazHashMap<TTopazSourceString, TTopazNamespace, TTopazHashMapStringFunction>;

  TTopazCallableKind = (ckFunction, ckClass);

  { ITopazCallable }

  ITopazCallable = interface
    function AsString: TTopazSourceString;
    function Name: TTopazSourceString;
    function ParamsCount: SizeInt;
    function RequiredParamsCount: SizeInt;
    function ParamsTypes(AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray; AThread: TThread): TTopazTypeDefinitionArray;
    function ParamsRefs: TBooleanArray;
    function ReturnType(AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition;
    function IsCompatibile(const ACallable: TTopazCallable;
      AInterpreter: TTopazInterpreter; AThread: TThread; const AStrict: Boolean): Boolean; overload;
    function IsCompatibile(const AParams, AGenerics: TTopazTypeDefinitionArray;
      const ARefs: array of Boolean; AInterpreter: TTopazInterpreter;
      AThread: TThread): Boolean; overload;

    function BindSelf(const AInstance: TTopazClassInstance): TTopazCallable; overload;
    function BindSelf(const AObject: TTopazObject): TTopazCallable; overload;
    function Invoke(var AInterpreter: TTopazInterpreter; AThread: TThread;
      AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition): TTopazObject;
  end;

  { TTopazCallable }

  TTopazCallable = class(TInterfacedObject, ITopazCallable)
  protected
    FKind: TTopazCallableKind;
    FCloned: Boolean;
    FBinded: Boolean;

    function IsCompatibile(const AParams: TTopazTypeDefinitionArray;
      const ARefs: array of Boolean; AInterpreter: TTopazInterpreter; AThread: TThread;
      AReadyRefs: TBooleanArray; AReadyTypes: TTopazTypeDefinitionArray): Boolean; overload;
    function IsStrictCompatibile(const AParams: TTopazTypeDefinitionArray;
      const ARefs: array of Boolean; AInterpreter: TTopazInterpreter; AThread: TThread;
      AReadyRefs: TBooleanArray; AReadyTypes: TTopazTypeDefinitionArray): Boolean; overload;
  public
    HintDirectives: TTopazHintDirectives;
    HintDirectivesKinds: TTopazHintDirectiveKinds;
    Attributes: TTopazNativeArray;

    constructor Create(const AKind: TTopazCallableKind = ckFunction);
    destructor Destroy; override;

    function Clone: TTopazCallable; virtual;

    function IsGeneric: Boolean; virtual;
    function IsAsync: Boolean; virtual;
    function IsVarArgs: Boolean; virtual;
    function IsStatic: Boolean; virtual;
    function IsAbstract: Boolean; virtual;
    function IsExternal: Boolean; virtual;
    function IsOperator: Boolean; virtual;
    function IsProcedure: Boolean; virtual;
    function IsLocal: Boolean; virtual;
    function IsConstructor: Boolean; virtual;

    function {%H-}AsString: TTopazSourceString; virtual; abstract;
    function {%H-}Name: TTopazSourceString; virtual; abstract;
    function {%H-}ParamsCount: SizeInt; virtual; abstract;
    function {%H-}RequiredParamsCount: SizeInt; virtual; abstract;
    function {%H-}ParamsTypes(AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray; AThread: TThread): TTopazTypeDefinitionArray; virtual; abstract;
    function {%H-}ParamsRefs: TBooleanArray; virtual; abstract;
    function {%H-}ReturnType(AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition; virtual; abstract;
    function RefCompatibile(ARefBase, ARefToCheck: Boolean): Boolean;
    function IsCompatibile(const ACallable: TTopazCallable; AInterpreter: TTopazInterpreter; AThread: TThread; const AStrict: Boolean): Boolean; overload; virtual;
    function IsCompatibile(const AParams, AGenerics: TTopazTypeDefinitionArray;
      const ARefs: array of Boolean; AInterpreter: TTopazInterpreter; AThread: TThread): Boolean; overload; virtual;
    function IsStrictCompatibile(const AParams, AGenerics: TTopazTypeDefinitionArray;
      const ARefs: array of Boolean; AInterpreter: TTopazInterpreter; AThread: TThread): Boolean; virtual;

    function {%H-}BindSelf(const AInstance: TTopazClassInstance): TTopazCallable; virtual; abstract; overload;
    function {%H-}BindSelf(const AObject: TTopazObject): TTopazCallable; virtual; abstract; overload;
    function {%H-}Invoke(var AInterpreter: TTopazInterpreter; AThread: TThread; AParams: array of TTopazObject;
      const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition): TTopazObject; virtual; abstract;

    property Kind: TTopazCallableKind read FKind;
    property Binded: Boolean read FBinded;
    property Cloned: Boolean read FCloned write FCloned;
  end;

  { TTopazCallables }

  TTopazCallables = class(specialize TTopazObjectList<TTopazCallable>)
  public
    function FindBest(const AParams, AGenerics: TTopazTypeDefinitionArray;
      const ARefs: array of Boolean; AInterpreter: TTopazInterpreter;
      AThread: TThread): TTopazCallable;
    function HasCallable(AName: TTopazSourceString): Boolean;
    function AddCallable(ACallable: TTopazCallable; AInterpreter: TTopazInterpreter;
      AThread: TThread): Boolean;
  end;

  { TTopazProperty }

  TTopazProperty = class(TTopazObjectElement)
  public
    Name: TTopazSourceString;
    Kind: TTopazClass;
    Getter, Setter: TTopazCallable;
    IsDefault: Boolean;
    ParamsCount: SizeInt;
  public
    constructor Create(const AName: TTopazSourceString; const AKind: TTopazClass;
      const AGetter, ASetter: TTopazCallable; const ADef: Boolean = false;
      const AParamsCount: SizeInt = 0);
    destructor Destroy; override;
  end;

  { TTopazProperties }

  TTopazProperties = class(specialize TTopazClassMap<TTopazSourceString, TTopazProperty>)
  public
    function FindDefault: TTopazProperty;
  end;

  { TTopazVariable }

  TTopazVariable = class(TTopazObjectElement)
  private
    FName: TTopazSourceString;
    FIsConst: Boolean;
    FValue: TTopazObject;
    FVisibility: TTopazVisibilityLevel;
  public
    constructor Create(const AName: TTopazSourceString;
      const AValue: TTopazObject = nil; const AConst: Boolean = false;
      const AVisibility: TTopazVisibilityLevel = vlPublic; AIncSetRef: Boolean = False);
    destructor Destroy; override;

    function Clone: TTopazVariable;

    property Name: TTopazSourceString read FName write FName;
    property Value: TTopazObject read FValue write FValue;
    property IsConst: Boolean read FIsConst write FIsConst;
    property Visibility: TTopazVisibilityLevel read FVisibility write FVisibility;
  end;

  { TTopazVariableMap }

  TTopazVariableMap = class(specialize TTopazClassMap<TTopazSourceString, TTopazVariable>)
  private
    procedure IncRefsForeach(const ANode: TTopazMapNodeFor);
    procedure DecRefsForeach(const ANode: TTopazMapNodeFor);
    procedure IncSetRefsForeach(const ANode: TTopazMapNodeFor);
    procedure DecSetRefsForeach(const ANode: TTopazMapNodeFor);
  public
    procedure CloneProc(const ANode: TTopazMapNodeFor; out AValue: TTopazVariable);

    procedure IncRefs;
    procedure DecRefs;
    procedure IncSetRefs;
    procedure DecSetRefs;
  end;

  { TTopazFunctionMap }

  TTopazFunctionMap = class(specialize TTopazClassMap<TTopazSourceString, TTopazCallable>);

  { TTopazFunctionListMap }

  TTopazFunctionListMap = class(specialize TTopazClassMap<TTopazSourceString, TTopazCallables>)
  protected
    function DefaultInsertValue: TTopazCallables; override;
  end;

  TTopazClasses = class;

  { TTopazClass }

  TTopazClass = class(TTopazCallable)
  private
    function GetDestructor: TTopazCallable;
  protected
    FNative: Boolean;
    FSealed: Boolean;
    FInterface: Boolean;
    FName: TTopazSourceString;
    FAncestor: TTopazClass;
    FInterfaces: TTopazClasses;
    FGenerics: TTopazTypeDefinitions;
    FElements: TTopazObjectElements;
  public
    constructor Create(const AName: TTopazSourceString; const
      AAncestor: TTopazClass; const ANative: Boolean = false);
    destructor Destroy; override;

    function Clone: TTopazClass; virtual; reintroduce;

    function DefaultProperty: TTopazProperty;

    function AsString: TTopazSourceString; override;
    function Name: TTopazSourceString; override;
    function ParamsCount: SizeInt; override;
    function RequiredParamsCount: SizeInt; override;
    function ParamsTypes(AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray; AThread: TThread): TTopazTypeDefinitionArray; override;
    function ParamsRefs: TBooleanArray; override;
    function ReturnType(AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition; override;

    function BindSelf(const AInstance: TTopazClassInstance): TTopazCallable;
      override; overload;
    function BindSelf(const AObject: TTopazObject): TTopazCallable; override;
      overload;
    function Invoke(var AInterpreter: TTopazInterpreter; AThread: TThread;
      AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition): TTopazObject; override;
    procedure InitFields(AInstance: TTopazClassInstance); virtual;
    procedure InitFieldsSetRefs(AInstance: TTopazClassInstance);

    function FindProperty(const AName: TTopazSourceString): TTopazProperty;
    function FindOperator(const AKind: TTopazSourceString; const AParams: array of TTopazTypeDefinition;
      const ARefs: array of Boolean; const AReturnType: TTopazTypeDefinition;
      AInterpreter: TTopazInterpreter; AThread: TThread): TTopazCallable;
    function FindFunction(const AName: TTopazSourceString; const AParams: array of TTopazTypeDefinition;
      const ARefs: array of Boolean; AInterpreter: TTopazInterpreter; AThread: TThread;
      const ALevel: TTopazVisibilityLevel = vlPublic): TTopazCallable;
    function GetMember(const AName: TTopazSourceString): TTopazObjectElement;
    function MemberExists(const AName: TTopazSourceString): Boolean;

    function IsCompatibile(AClass: TTopazClass): Boolean;

    property IsNative: Boolean read FNative write FNative;
    property IsSealed: Boolean read FSealed write FSealed;
    property IsInterface: Boolean read FInterface write FInterface;
    property ClassName: TTopazSourceString read FName write FName;
    property Ancestor: TTopazClass read FAncestor write FAncestor;
    property Interfaces: TTopazClasses read FInterfaces;
    property Generics: TTopazTypeDefinitions read FGenerics;
    property Elements: TTopazObjectElements read FElements; // fields, types etc.
    property &Destructor: TTopazCallable read GetDestructor;
  end;

  TTopazClasses = class(specialize TTopazList<TTopazClass>);

  { TTopazClassInstance }

  TTopazClassInstance = class
  private
    FInterpreter: TTopazInterpreter;
  protected
    FClassType: TTopazClass;
    FFields: TTopazVariableMap;
  public
    constructor Create(const AType: TTopazClass; const AInterpreter: TTopazInterpreter);
    destructor Destroy; override;

    function Clone: TTopazClassInstance;

    function GetPart(AName: TTopazSourceString; const AParams: array of TTopazObject;
      const ARefs: array of Boolean; const ALevel: TTopazVisibilityLevel = vlPublic;
      const AAcceptsAbstract: Boolean = false): TTopazObject;
    procedure SetPart(AName: TTopazSourceString; const AObject: TTopazObject;
      AParams: array of TTopazObject; ARefs: array of Boolean);
    function HasPart(AName: TTopazSourceString): Boolean;

    property Interpreter: TTopazInterpreter read FInterpreter write FInterpreter;
    property Fields: TTopazVariableMap read FFields;
  end;

  { TTopazFunction }

  TTopazFunction = class(TTopazCallable)
  private
    FDeclaration: TTopazStatement;
    FLinkedContext: TTopazContext;
    FOwner: TTopazObject;
    FContext: TTopazContext;
    FInstance: TTopazClassInstance;
    FGenerics: TTopazStringArrayWrapper;

    {%H-}constructor Create(const AKind: TTopazCallableKind=ckFunction);
  public
    constructor Create(const AOwner: TTopazObject; const ADecl: TTopazStatement;
      AContext: TTopazContext);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Name: TTopazSourceString; override;
    function ParamsCount: SizeInt; override;
    function RequiredParamsCount: SizeInt; override;
    function ParamsTypes(AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray; AThread: TThread): TTopazTypeDefinitionArray; override;
    function ParamsRefs: TBooleanArray; override;
    function ReturnType(AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition; override;

    function Clone: TTopazCallable; override;
    procedure SetupParams;

    function IsGeneric: Boolean; override;
    function IsAsync: Boolean; override;
    function IsVarArgs: Boolean; override;
    function IsStatic: Boolean; override;
    function IsAbstract: Boolean; override;
    function IsExternal: Boolean; override;
    function IsOperator: Boolean; override;
    function IsProcedure: Boolean; override;
    function IsLocal: Boolean; override;
    function IsConstructor: Boolean; override;

    function BindSelf(const AInstance: TTopazClassInstance): TTopazCallable;
      override; overload;
    function BindSelf(const AObject: TTopazObject): TTopazCallable; override;
      overload;
    function IsCompatibile(const ACallable: TTopazCallable;
      AInterpreter: TTopazInterpreter; AThread: TThread; const AStrict: Boolean
      ): Boolean; overload; override;
    function GenerateUniqueCode(AParams: array of TTopazObject;
      const ARefs: array of Boolean; const AGenerics: array of TTopazTypeDefinition): TTopazSourceString;
    function Invoke(var AInterpreter: TTopazInterpreter; AThread: TThread;
      AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition): TTopazObject; override;

    property Generics: TTopazStringArrayWrapper read FGenerics;
    property Owner: TTopazObject read FOwner;
    property Instance: TTopazClassInstance read FInstance;
    property LinkedContext: TTopazContext read FLinkedContext write FLinkedContext;
  end;

  TTopazNativeFunction = class;

  TTopazNativeFunctionProc = function(var AInterpreter: TTopazInterpreter;
    AThread: TThread; const AParams: array of TTopazObject;
    const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
    const AGenerics: array of TTopazTypeDefinition;
    const AFunction: TTopazNativeFunction): TTopazObject of object;

  TTopazNativeFunctionDirective = (fdGeneric, fdAsync, fdVarArgs, fdStatic,
    fdAbstract, fdExternal, fdOperator, fdProcedure, fdConstructor);
  TTopazNativeFunctionDirectives = set of TTopazNativeFunctionDirective;

  { TTopazNativeFunction }

  TTopazNativeFunction = class(TTopazFunction)
  private
    FCallThread: TThread;
    FProc: TTopazNativeFunctionProc;
    FName: TTopazSourceString;
  protected
    FDirectives: TTopazNativeFunctionDirectives;

    function NativeCall(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition): TTopazObject; virtual;
  public
    procedure ReportInvalidGenerics(const AInterpreter: TTopazInterpreter;
      AThread: TThread); inline;
    procedure ChangeVariable(AInterpreter: TTopazInterpreter;
      const AVariable, ANew: TTopazObject; const ANewIncRef: Boolean);
  public
    constructor Create(const AName: TTopazSourceString;
      const AProc: TTopazNativeFunctionProc = nil;
      const ADirectives: TTopazNativeFunctionDirectives = []);

    function IsGeneric: Boolean; override;
    function IsAsync: Boolean; override;
    function IsVarArgs: Boolean; override;
    function IsStatic: Boolean; override;
    function IsAbstract: Boolean; override;
    function IsExternal: Boolean; override;
    function IsOperator: Boolean; override;
    function IsProcedure: Boolean; override;
    function IsConstructor: Boolean; override;

    function Clone: TTopazCallable; override;
    procedure SetClonedProps(AFunc: TTopazNativeFunction);

    function Name: TTopazSourceString; override;

    function Invoke(var AInterpreter: TTopazInterpreter; AThread: TThread;
      AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition): TTopazObject; override;

    property CallThread: TThread read FCallThread write FCallThread;
  end;

  { TTopazSimpleNativeFunction }

  TTopazSimpleNativeFunction = class(TTopazNativeFunction)
  private
    FParamsCount, FRequiredParamsCount: SizeInt;
    FParamsTypes: TTopazTypeDefinitionArray;
    FParamsRefs: TBooleanArray;
    FReturnType: TTopazTypeDefinition;
  public
    constructor Create(const AName: TTopazSourceString;
      const AProc: TTopazNativeFunctionProc=nil;
      const ADirectives: TTopazNativeFunctionDirectives=[]);

    function ParamsCount: SizeInt; override;
    function RequiredParamsCount: SizeInt; override;
    function ParamsTypes(AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray; AThread: TThread): TTopazTypeDefinitionArray; override;
    function ParamsRefs: TBooleanArray; override;
    function ReturnType(AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition; override;

    function Clone: TTopazCallable; override;

    procedure SetParamsCount(const AValue: SizeInt);
    procedure SetRequiredParamsCount(const AValue: SizeInt);
    procedure SetParamsTypes(const AValue: array of TTopazTypeDefinition);
    procedure SetParamsRefs(const AValue: array of Boolean);
    procedure SetReturnType(const AValue: TTopazTypeDefinition);

    procedure SetFunctionBase(const AParamsCount, ARequiredParamsCount: SizeInt;
      const AParamsTypes: array of TTopazTypeDefinition; const AParamsRefs: array of Boolean;
      const AReturnType: TTopazTypeDefinition);
  end;

  { TTopazContextGarbageCollector } // for the unassigned values

  TTopazContextGarbageCollector = class(specialize TTopazHashMap<Pointer, TTopazObject, TTopazHashMapPointerFunction>)
  public class var
    GC_GLOBAL_LIMIT, GC_NORMAL_LIMIT: SizeInt;
  private
    FGlobalCollector, FParent: TTopazContextGarbageCollector;
    FLimit: SizeInt;
    FMarkFree: Boolean;

    procedure SetGlobalCollector(AValue: TTopazContextGarbageCollector);
    procedure SetLimit(AValue: SizeInt);
  public
    procedure FreeObject(var AValue: TTopazObject);
    procedure EjectObject(const AObject: TTopazObject); inline;
  public
    constructor Create(const AParent: TTopazContextGarbageCollector); reintroduce;
    destructor Destroy; override;

    procedure CollectObject(const AObject: TTopazObject);
    procedure UncollectObject(const AObject: TTopazObject);

    procedure Clear; reintroduce;

    property Limit: SizeInt read FLimit write SetLimit;
    property GlobalCollector: TTopazContextGarbageCollector read FGlobalCollector write SetGlobalCollector;
  end;

  { TTopazContext }

  TTopazContext = class
  private
    FCollector: TTopazContextGarbageCollector;
    FImported: Boolean;
    FLinkedContext: TTopazContext;
    FParent: TTopazContext;
    FElements: TTopazObjectElements;
    FReferences: TTopazObjectArrayList;

    function GetAliases: TTopazObjectElementsAliasMap; inline;
    function GetReferences: TTopazObjectArrayList; inline;
    procedure SetLinkedContext(AValue: TTopazContext);
  public
    constructor Create(const AParent: TTopazContext = nil; const AImported: Boolean = False);
    destructor Destroy; override;

    function Ancestor(const ALevelsUp: SizeInt): TTopazContext;
    function Clone: TTopazContext;
    procedure Clear;
    procedure Assign(const AContext: TTopazContext);
    function IsGlobal: Boolean;

    function FindVariable(const AName: TTopazSourceString; const ADepth: SizeInt): TTopazVariable;
    function FindConstant(const AName: TTopazSourceString; const ADepth: SizeInt): TTopazVariable;
    function FindType(const AName: TTopazSourceString; const ADepth: SizeInt): TTopazTypeDefinition;
    function FindFunction(const AName: TTopazSourceString; const ADepth: SizeInt): TTopazCallables;
    function FindProperty(const AName: TTopazSourceString; const ADepth: SizeInt): TTopazProperty;
    function FindElement(const AName: TTopazSourceString; const ADepth: SizeInt): TTopazObjectElement;
    function FindExtensions(ATypeName, AElementName: TTopazSourceString; const ATypeKind: TTopazTypeDefinitionKind; const ADepth: SizeInt): TTopazTypeExtensionArray;

    property Elements: TTopazObjectElements read FElements;
    property Collector: TTopazContextGarbageCollector read FCollector;
    property Imported: Boolean read FImported;
    property LinkedContext: TTopazContext read FLinkedContext write SetLinkedContext;
    property References: TTopazObjectArrayList read GetReferences;
    property Aliases: TTopazObjectElementsAliasMap read GetAliases;
  end;

  { TTopazParser }

  TTopazParser = class
  public type
    TTopazParserBinaryOperation = function: TTopazExpression of object;
  private
    FCurrent, FPrevious: TTopazSourceToken;
    FInterpreter: TTopazInterpreter;
    FLexer: TTopazSourceLexer;
    FHasError: Boolean;
    FLastDoc: TTopazSourceString;

    procedure Next;
    procedure SetInterpreter(AValue: TTopazInterpreter);
    procedure Skip;
    procedure UpdateLastDoc;
    function Match(AKinds: TTopazSourceTokenKinds; const AMove: Boolean = true): Boolean;
    function Check(const AKind: TTopazSourceTokenKind): Boolean; inline;
    procedure Expect(const AKind: TTopazSourceTokenKind);
    procedure CheckElementDirectives(AElement: TTopazAbstractElement; const AAttributes: Boolean = false;
      const AFunction: Boolean = false);
    procedure CheckNilCondition(const AExpr: TTopazExpression);

    function StmtBlock: TTopazStatements;
    function StmtDeclaration(const ASemicolon: Boolean = true): TTopazStatement;
    function StmtVarConst(const AIsConst: Boolean = false): TTopazStatement;
    function StmtFunc: TTopazStatement;
    function StmtType: TTopazStatement;
    function StmtExpression(const ASemicolon: Boolean = true): TTopazStatement;
    function StmtProperty: TTopazStatement;
    function StmtIf: TTopazStatement;
    function StmtFor: TTopazStatement;
    function StmtRepeat: TTopazStatement;
    function StmtWhile: TTopazStatement;
    function StmtExit: TTopazStatement;
    function StmtUse: TTopazStatement;
    function StmtWith: TTopazStatement;
    function StmtCase: TTopazStatement;
    function StmtAsm: TTopazStatement;

    function ElmtExpression(const AWithAsgn: Boolean = true; const ATypeDeclAsgn: Boolean = false; AArraySpreads: Boolean = False): TTopazExpression;
    function ElmtExpressions(const AWithAsgn: Boolean = true; const ATokensStop: TTopazSourceTokenKinds = []; AArraySpreads: Boolean = False): TTopazExpression;
    function ElmtRelational: TTopazExpression;
    function ElmtNilCoalescing: TTopazExpression;
    function ElmtComplex: TTopazExpression;
    function ElmtMultiOrCast: TTopazExpression;
    function ElmtPower: TTopazExpression;
    function ElmtUnary: TTopazExpression;
    function ElmtBinary(const AFirst, ASecond: TTopazParserBinaryOperation;
      const AKinds: TTopazSourceTokenKinds): TTopazExpression;
    function ElmtCall: TTopazExpression;
    function ElmtBasic: TTopazExpression;
    function ElmtEnhancedString: TTopazExpression;
    function ElmtDelegate(const AWithName: Boolean = false): TTopazExpression;
    function ElmtAttribute: TTopazExpression;
    function ElmtAttributes(AExistingList: TTopazExpression = nil): TTopazExpression;
    function ElmtSpecialize: TTopazExpression;
    function ElmtTypeDecl: TTopazExpression;
    function ElmtInline: TTopazExpression;
  public
    constructor Create;
    destructor Destroy; override;

    procedure Parse(const AFileName, ASource: TTopazSourceString;
      out AStatements: TTopazStatements);

    property Current: TTopazSourceToken read FCurrent;
    property Interpreter: TTopazInterpreter read FInterpreter write SetInterpreter;
    property HasError: Boolean read FHasError;
  end;

  TTopazResolverMap = specialize TTopazHashMap<TTopazSourceString, Boolean, TTopazHashMapStringFunction>;
  TTopazResolverList = specialize TTopazObjectList<TTopazResolverMap>;

  { TTopazResolver }

  TTopazResolver = class(TTopazVisitor)
  private
    FParser: TTopazParser;
    FScopes: TTopazResolverList;
    FLoops: SizeInt;
    FContext: TTopazContext;
    FClassStack: TTopazSourceStringArrayWrapper;
  protected
    procedure StartScope; inline;
    procedure EndScope; inline;
    function ResolveLocalElement(const AToken: TTopazSourceToken): SizeInt;
    procedure DeclareElement(const AToken: TTopazSourceToken);
    procedure DefineElement(const AToken: TTopazSourceToken);
  public
    constructor Create(const AParser: TTopazParser);
    destructor Destroy; override;

    procedure Visit(AStmt: TTopazStatement; const AKind: TTopazStatementKind; const AThread: TThread = nil); override; overload;
    function Visit(AExpr: TTopazExpression; const AKind: TTopazExpressionKind; const AThread: TThread = nil): Pointer; override; overload;

    procedure Resolve(const AStmts: TTopazStatements; const AThread: TThread); overload;
    procedure Resolve(const AStmt: TTopazStatement; const AThread: TThread); overload;
    procedure Resolve(const AExpr: TTopazExpression; const AThread: TThread); overload;

    property Parser: TTopazParser read FParser write FParser;
  end;

  TTopazHintDirectivesQueueItemText = specialize TTopazPairElement<TTopazSourceString, TTopazSourceString>;
  TTopazHintDirectivesQueueItem = specialize TTopazPairElement<TTopazHintDirectiveKind, TTopazHintDirectivesQueueItemText>;
  TTopazHintDirectivesQueue = specialize TTopazList<TTopazHintDirectivesQueueItem>;

  { TTopazAsyncCallData }

  TTopazAsyncCallData = packed record
  public
    Owner: Pointer;
    Context: TTopazContext;
    StartPos, EndPos: TTopazSourcePosition;
    Func: TTopazCallable;
    FuncExit: TTopazObject;
    CurrentClass: TTopazClass;
    HintsQueue: TTopazHintDirectivesQueue;
  public
    constructor Create(AOwner: Pointer; ACtx: TTopazContext;
      AStart, AEnd: TTopazSourcePosition);
    procedure Finalize;

    procedure AddHintToQueue(const AKind: TTopazHintDirectiveKind;
      const AName, AMsg: UnicodeString);

    class operator =(a, b: TTopazAsyncCallData): Boolean;
  end;

  TTopazAsyncCallStack = specialize TTopazMap<Pointer, TTopazAsyncCallData>;
  TTopazAsyncCallThreadPool = class;

  { TTopazAsyncCallThread }

  TTopazAsyncCallThread = class(TThread)
  private
    FInterpreter: TTopazInterpreter;
  public
    constructor Create(AInterpreter: TTopazInterpreter);
    destructor Destroy; override;

    procedure Execute; override;
    procedure Abort;
  end;

  TTopazAsyncCallThreads = class(specialize TTopazList<TTopazAsyncCallThread>);

  { TTopazAsyncCallThreadPool }

  TTopazAsyncCallThreadPool = class
  private
    FInterpreter: TTopazInterpreter;
    FThreads: TTopazAsyncCallThreads;
    FSize: SizeInt;
    FCS: TCriticalSection;
  public
    constructor Create(AInterpreter: TTopazInterpreter);
    destructor Destroy; override;

    procedure AbortAll;
    procedure Update;
    procedure Remove(AThread: TThread);
  end;

  TTopazStdOutProc = procedure(const AData: UnicodeString; const ALn: Boolean);
  TTopazStdErrProc = type TTopazStdOutProc;
  TTopazStdInProc = procedure(constref AData: Pointer; const AKind: TTopazObjectKind;
    const ALn: Boolean);
  TTopazHintReportProc = procedure(const AKind: TTopazHintDirectiveKind;
    const AName, AMsg: UnicodeString);

  { ITopazInterpreter }

  ITopazInterpreter = interface
    function GetCorePath: TTopazSourceString;
    function GetOnCustomHintReport: TTopazHintReportProc;
    function GetOnCustomStdErr: TTopazStdErrProc;
    function GetOnCustomStdIn: TTopazStdInProc;
    function GetOnCustomStdOut: TTopazStdOutProc;
    procedure SetCorePath(AValue: TTopazSourceString);
    procedure SetOnCustomHintReport(AValue: TTopazHintReportProc);
    procedure SetOnCustomStdErr(AValue: TTopazStdErrProc);
    procedure SetOnCustomStdIn(AValue: TTopazStdInProc);
    procedure SetOnCustomStdOut(AValue: TTopazStdOutProc);

    function Run(const AFileName, ACode: TTopazSourceString): Boolean;
    function RunFromFile(const AFileName: TTopazSourceString): Boolean;
    procedure ReportError(const AMsg: UnicodeString; const AToStdErr: Boolean = true);
    procedure SendKeyboardInterrupt;

    property CorePath: TTopazSourceString read GetCorePath write SetCorePath;

    property OnCustomStdOut: TTopazStdOutProc read GetOnCustomStdOut write SetOnCustomStdOut;
    property OnCustomStdIn: TTopazStdInProc read GetOnCustomStdIn write SetOnCustomStdIn;
    property OnCustomStdErr: TTopazStdErrProc read GetOnCustomStdErr write SetOnCustomStdErr;
    property OnCustomHintReport: TTopazHintReportProc read GetOnCustomHintReport write SetOnCustomHintReport;
  end;

  { TTopazInterpreter }

  TTopazInterpreter = class(TTopazVisitor, ITopazInterpreter)
  private
    FLexerData: TTopazSourceLexerData;
    FLocalFormatSettings: TFormatSettings;
    FOnCustomHintReport: TTopazHintReportProc;
    FOnCustomStdErr: TTopazStdErrProc;
    FOnCustomStdIn: TTopazStdInProc;
    FOnCustomStdOut: TTopazStdOutProc;
    FCS: TCriticalSection;
    FOutputExprStmt: Boolean;
    FStartPos, FEndPos: TTopazSourcePosition;
    FNativeContext, FGlobalContext, FContext: TTopazContext;
    FAsyncStack: TTopazAsyncCallStack;
    FAsyncPool: TTopazAsyncCallThreadPool;
    FFuncExit: TTopazObject;
    FFunc: TTopazCallable;
    FCurrentClass: TTopazClass;
    FHintsQueue: TTopazHintDirectivesQueue;
    FCorePath: TTopazSourceString;
    FAssembly: TTopazAssemblyVirtualMachine;
    FLoadedNamespaces: TTopazNamespaces;

    function GetCorePath: TTopazSourceString;
    function GetOnCustomHintReport: TTopazHintReportProc;
    function GetOnCustomStdErr: TTopazStdErrProc;
    function GetOnCustomStdIn: TTopazStdInProc;
    function GetOnCustomStdOut: TTopazStdOutProc;
    procedure SetCorePath(AValue: TTopazSourceString);
    procedure SetOnCustomHintReport(AValue: TTopazHintReportProc);
    procedure SetOnCustomStdErr(AValue: TTopazStdErrProc);
    procedure SetOnCustomStdIn(AValue: TTopazStdInProc);
    procedure SetOnCustomStdOut(AValue: TTopazStdOutProc);

    procedure FreeAsyncData(var AValue: TTopazAsyncCallData);
    function PerformAssignment(const AElement, AValue: TTopazObject;
      const AType: TTopazSourceToken; const AThread: TThread = nil): TTopazObject;
    procedure LexerMessage(AKind: TTopazHintDirectiveKind; AMessage: TTopazSourceString); inline;
  protected var
    FNilCondObj: TObject;
  protected
    procedure TASMSharedGetEvent(const AVM: TTopazAssemblyVirtualMachine;
      const AName: TTopazSourceString; const AThread: Pointer);
    procedure TASMSharedSetEvent(const AVM: TTopazAssemblyVirtualMachine;
      const AName: TTopazSourceString; const AThread: Pointer);

    procedure LoadNativeElements;
    procedure AbortAsyncCalls;
    function CreateNilConditional: TTopazObject;
    function IsNilConditional(const AObject: TTopazObject): Boolean; inline;
    procedure SetActiveAsyncContext(const AContext: TTopazContext;
      const AThread: TThread; const AFreeCurrent: Boolean);
    procedure SetActiveFunc(const AFunc: TTopazCallable; const AThread: TThread);
    procedure SetActiveFuncExit(const AExit: TTopazObject; const AThread: TThread);
    function AnalyzeObjectElement(AElement: TTopazObjectElement; AExpr: TTopazExpression;
      const AContext: TTopazContext): TTopazObject;

    procedure Execute(AStmt: TTopazStatement; const AThread: TThread = nil); overload;
    function Execute(AExpr: TTopazExpression; const AThread: TThread = nil): TTopazObject; overload;

    procedure CheckHints(AStmt: TTopazStatement; const AThread: TThread = nil); overload;
    procedure CheckHints(AExpr: TTopazExpression; const AThread: TThread = nil); overload;
    procedure CheckHints(AVarConst: TTopazVariable; const AThread: TThread = nil); overload;
    procedure CheckHints(AProp: TTopazProperty; const AThread: TThread = nil); overload;

    procedure VisitStmtExpression(AStmt: TTopazStatement; const AThread: TThread = nil);
    procedure VisitStmtBlock(AStmt: TTopazStatement; const AThread: TThread = nil);
    procedure VisitStmtProtectedBlock(AStmt: TTopazStatement; const AThread: TThread = nil);
    procedure VisitStmtTASMBlock(AStmt: TTopazStatement; const AThread: TThread = nil);
    procedure VisitStmtVarConstDecl(AStmt: TTopazStatement; const AThread: TThread = nil);
    procedure VisitStmtPack(AStmt: TTopazStatement; const AThread: TThread = nil);
    procedure VisitStmtIf(AStmt: TTopazStatement; const AThread: TThread = nil);
    procedure VisitStmtWhile(AStmt: TTopazStatement; const AThread: TThread = nil);
    procedure VisitStmtBreak(AStmt: TTopazStatement; const AThread: TThread = nil);
    procedure VisitStmtContinue(AStmt: TTopazStatement; const AThread: TThread = nil);
    procedure VisitStmtFunc(AStmt: TTopazStatement; const AThread: TThread = nil);
    procedure VisitStmtExit(AStmt: TTopazStatement; const AThread: TThread = nil);
    procedure VisitStmtProperty(AStmt: TTopazStatement; const AThread: TThread = nil);
    procedure VisitStmtUse(AStmt: TTopazStatement; const AThread: TThread = nil);
    procedure VisitStmtWith(AStmt: TTopazStatement; const AThread: TThread = nil);
    procedure VisitStmtCase(AStmt: TTopazStatement; const AThread: TThread = nil);
    procedure VisitStmtSimpleFor(AStmt: TTopazStatement; const AThread: TThread = nil);
    procedure VisitStmtForeach(AStmt: TTopazStatement; const AThread: TThread = nil);

    function VisitExprVarConst(AExpr: TTopazExpression; const AThread: TThread = nil): TTopazObject;
    function VisitExprLiteral(AExpr: TTopazExpression; const AThread: TThread = nil): TTopazObject;
    function VisitExprEnhancedString(AExpr: TTopazExpression; const AThread: TThread = nil): TTopazObject;
    function VisitExprUnary(AExpr: TTopazExpression; const AThread: TThread = nil): TTopazObject;
    function VisitExprBinary(AExpr: TTopazExpression; const AThread: TThread = nil): TTopazObject;
    function VisitExprRetrieve(AExpr: TTopazExpression; const AThread: TThread = nil): TTopazObject;
    function VisitExprCall(AExpr: TTopazExpression; const AThread: TThread = nil): TTopazObject;
    function VisitExprAssignment(AExpr: TTopazExpression; const AThread: TThread = nil): TTopazObject;
    function VisitExprComplexAssignment(AExpr: TTopazExpression; const AThread: TThread = nil): TTopazObject;
    function VisitExprTypeDecl(AExpr: TTopazExpression; const AThread: TThread = nil): TTopazObject;
    function VisitExprTypeDeclRange(AExpr: TTopazExpression; const AThread: TThread = nil): TTopazObject;
    function VisitExprTypeDeclArray(AExpr: TTopazExpression; const AThread: TThread = nil): TTopazObject;
    function VisitExprInlineIf(AExpr: TTopazExpression; const AThread: TThread = nil): TTopazObject;
    function VisitExprDelegate(AExpr: TTopazExpression; const AThread: TThread = nil): TTopazObject;
    function VisitExprList(AExpr: TTopazExpression; const AThread: TThread = nil): TTopazObject;
    function VisitExprSpecialize(AExpr: TTopazExpression; const AThread: TThread = nil): TTopazObject;
  public const
    TOPAZ_MAJOR = 1;
    TOPAZ_MINOR = 0;
    TOPAZ_RELEASE = 0;
    TOPAZ_FULL_VERSION = (TOPAZ_MAJOR * 100 + TOPAZ_MINOR) * 100 + TOPAZ_RELEASE;
    TOPAZ_BUILD_DATE = {$I %DATE%};
    TOPAZ_BUILD_TIME = {$I %TIME%};
    TOPAZ_TARGET_OS = {$I %FPCTargetOS%};
    TOPAZ_TARGET_CPU = {$I %FPCTargetCPU%};
  public
    FValidMark: LongWord;
  public
    constructor Create;
    destructor Destroy; override;

    function Run(const AFileName, ACode: TTopazSourceString): Boolean;
    function RunFromFile(const AFileName: TTopazSourceString): Boolean;

    function IsAsyncCalled: Boolean; inline;
    function AsyncContext(const AThread: TThread): TTopazContext;
    function AsyncData(const AThread: TThread): TTopazAsyncCallData;
    function AsyncFuncExit(const AThread: TThread): TTopazObject;
    function AsyncFunc(const AThread: TThread): TTopazCallable;

    procedure ReportError(const AMsg: UnicodeString; const AToStdErr: Boolean = true);
    procedure ReportHintDirective(const AKind: TTopazHintDirectiveKind;
      const AName, AMsg: UnicodeString);
    procedure AddHintToQueue(const AKind: TTopazHintDirectiveKind;
      const AName, AMsg: UnicodeString; const AThread: TThread = nil); inline;
    procedure Write(const AObject: TTopazObject; const ALn: Boolean = false);
    procedure Read(const AObject: TTopazObject; const ALn: Boolean = false);

    function CreateObject(const AObject: TTopazObject): TTopazObject; overload; inline;
    function CreateObject(const AObject: TTopazObject;
      const ATypeDef: TTopazTypeDefinition;
      const ACustomType: Boolean = False): TTopazObject; overload; inline;

    procedure Visit(AStmt: TTopazStatement; const AKind: TTopazStatementKind; const AThread: TThread = nil); override; overload;
    function Visit(AExpr: TTopazExpression; const AKind: TTopazExpressionKind; const AThread: TThread = nil): Pointer; override; overload;

    function FindVariable(const AName: TTopazSourceString; const ADepth: SizeInt; const AThread: TThread = nil): TTopazVariable;
    function FindConstant(const AName: TTopazSourceString; const ADepth: SizeInt; const AThread: TThread = nil): TTopazVariable;
    function FindType(const AName: TTopazSourceString; const ADepth: SizeInt; const AThread: TThread = nil): TTopazTypeDefinition;
    function FindFunction(const AName: TTopazSourceString; const ADepth: SizeInt; const AThread: TThread = nil): TTopazCallables;
    function FindProperty(const AName: TTopazSourceString; const ADepth: SizeInt; const AThread: TThread = nil): TTopazProperty;
    function FindExtensions(const ATypeName, AElementName: TTopazSourceString; const ATypeKind: TTopazTypeDefinitionKind; const ADepth: SizeInt; const AThread: TThread = nil): TTopazTypeExtensionArray;

    procedure RemoveElement(AName: TTopazSourceString; const AThread: TThread = nil;
      const ACustomContext: TTopazContext = nil);

    class procedure CheckKeyboardInterrupt;
    class procedure RaiseKeyboardInterrupt;
    procedure SendKeyboardInterrupt;

    procedure AddNativeVariable(const AName: TTopazSourceString;
      const AVariable: TTopazVariable);
    procedure AddNativeConstant(const AName: TTopazSourceString;
      const AConstant: TTopazVariable);
    procedure AddNativeFunction(const AName: TTopazSourceString;
      const AFunction: TTopazFunction);
    procedure AddNativeType(const AName: TTopazSourceString;
      const ADefinition: TTopazTypeDefinition);
    procedure AddNativeExtensionType(const AName: TTopazSourceString;
      const AExtension: TTopazTypeExtension);

    property NativeContext: TTopazContext read FNativeContext;

    property StartPos: TTopazSourcePosition read FStartPos write FStartPos;
    property EndPos: TTopazSourcePosition read FEndPos write FEndPos;
    property LocalFormatSettings: TFormatSettings read FLocalFormatSettings write FLocalFormatSettings;
    property OutputExprStmt: Boolean read FOutputExprStmt write FOutputExprStmt;
    property CorePath: TTopazSourceString read GetCorePath write SetCorePath;
    property Assembly: TTopazAssemblyVirtualMachine read FAssembly;
    property LexerData: TTopazSourceLexerData read FLexerData;

    property OnCustomStdOut: TTopazStdOutProc read GetOnCustomStdOut write SetOnCustomStdOut;
    property OnCustomStdIn: TTopazStdInProc read GetOnCustomStdIn write SetOnCustomStdIn;
    property OnCustomStdErr: TTopazStdErrProc read GetOnCustomStdErr write SetOnCustomStdErr;
    property OnCustomHintReport: TTopazHintReportProc read GetOnCustomHintReport write SetOnCustomHintReport;
  end;

  function TypeDefsArray(const AArray: array of TTopazTypeDefinition): TTopazTypeDefinitionArray; overload;
  function TypeDefsArray(const AArray: array of TTopazObject): TTopazTypeDefinitionArray; overload;
  function ObjectsArray(const AArray: array of TTopazObject): TTopazObjectArray; overload;
  function IsBuiltInType(const AName: TTopazSourceString): Boolean;
  function IsBuiltInTypeFast(const AName: TTopazSourceString): Boolean;
  function Max(const A, B: TTopazNativeRangeValue): TTopazNativeRangeValue; overload;
  function Min(const A, B: TTopazNativeRangeValue): TTopazNativeRangeValue; overload;
  function VisibilityCompatibile(const AWhat, AWhere: TTopazVisibilityLevel): Boolean; inline;
  function IsCtrlCPressed: Boolean; inline;

const
  TopazBuiltInExceptions: array[1..6] of ETopazExceptionClass = (
    ETopazException, ETopazSourceError, ETopazLexerError,
    ETopazRuntimeError, ETopazResolverError, ETopazKeyboardInterrupt
  );
  TopazBuiltInNames: array[1..3] of TTopazSourceString = (
    'SYSTEM', 'TTYPEINFO', 'SELF'
  );
  TOPAZ_DEFAULT_CORE_PATH = '.' + DirectorySeparator + 'core' + DirectorySeparator;

var
  IsInteractiveConsole: Boolean = false;
  IsProgramExitCalled: Boolean = false;

implementation

uses
  Topaz.Parser.Statements, Topaz.Parser.Expressions, Topaz.ExternalCalls,
  Topaz.NativeElements, Topaz.Console, dynlibs, DateUtils, LazFileUtils;

type
  TTopazSourceTokenArrayHelper = specialize TTopazArrayHelper<TTopazSourceToken>;

var
  CtrlCPressed: Boolean = false;
  BuildInTypes: TTopazStringList;

function TypeDefsArray(const AArray: array of TTopazTypeDefinition): TTopazTypeDefinitionArray;
var
  i: SizeInt;
begin
  Result := nil;
  SetLength(Result, Length(AArray));

  for i := Low(AArray) to High(AArray) do
    Result[i] := AArray[i];
end;

function TypeDefsArray(const AArray: array of TTopazObject): TTopazTypeDefinitionArray;
var
  i: SizeInt;
begin
  Result := nil;
  SetLength(Result, Length(AArray));

  for i := Low(AArray) to High(AArray) do
    Result[i] := AArray[i].TypeDefinition;
end;

function ObjectsArray(const AArray: array of TTopazObject): TTopazObjectArray;
var
  i: SizeInt;
begin
  Result := nil;
  SetLength(Result, Length(AArray));

  for i := Low(AArray) to High(AArray) do
    Result[i] := AArray[i];
end;

function CompareUStr(const A, B: UnicodeString): TValueSign;
begin
  Result := UnicodeCompareStr(A, B);
end;

procedure InitBuiltInTypes;
begin
  BuildInTypes := TTopazStringList.Create([
    'SYSTEM', 'TTYPEINFO', 'SELF',

    'ETOPAZEXCEPTION', 'ETOPAZSOURCEERROR', 'ETOPAZSOURCEEXPECTEDCHAR',
    'ETOPAZRUNTIMEERROR', 'ETOPAZRESOLVERERROR', 'ETOPAZKEYBOARDINTERRUPT',

    'POINTER', 'TINYINTEGER', 'TINYNATURAL', 'SMALLINTEGER', 'SMALLNATURAL', 'INTEGER', 'NATURAL',
    'LONGINTEGER', 'LONGNATURAL', 'SINGLE', 'DOUBLE', 'CURRENCY', 'BOOLEAN', 'CHAR',
    'WIDECHAR', 'ANSISTRING', 'WIDESTRING', 'RAWBYTESTRING', 'UNICODESTRING',
    'CSTRING', 'CWIDESTRING', 'DELEGATE',

    'STRING', 'IOSTRING', 'UNICODECHAR',

    'OBJECT', 'AUTO', 'EXCEPTION', 'ATTRIBUTE',

    'TCLASS',

    'TSTRINGARRAY', 'TCHARARRAY', 'TWIDECHARARRAY',
    'TTINYNATURALARRAY', 'TINTEGERARRAY', 'TDOUBLEARRAY', 'TATTRIBUTEARRAY',
    'TBYTES', 'TAUTOARRAY'
  ]);

  BuildInTypes.Sort(@CompareUStr);
end;

function IsBuiltInType(const AName: TTopazSourceString): Boolean; // the fastest version
begin
  Result := BuildInTypes.QuickFind(TopazUpperCase(AName), @CompareUStr) > 0;
end;

function IsBuiltInTypeFast(const AName: TTopazSourceString): Boolean;
begin
  Result := BuildInTypes.QuickFind(AName, @CompareUStr) > 0;
end;

function Max(const A, B: TTopazNativeRangeValue): TTopazNativeRangeValue;
begin
  if A > B then
    Result := A
  else
    Result := B;
end;

function Min(const A, B: TTopazNativeRangeValue): TTopazNativeRangeValue;
begin
  if A < B then
    Result := A
  else
    Result := B;
end;

function VisibilityCompatibile(const AWhat, AWhere: TTopazVisibilityLevel): Boolean;
begin
  Result := Ord(AWhat) >= Ord(AWhere);
end;

function IsCtrlCPressed: Boolean;
begin
  Result := CtrlCPressed;
end;

function EnsureRange(const AValue, AMin, AMax: WideString): WideString; overload;
begin
  if AValue < AMin then
    Result := AMin
  else if AValue > AMax then
    Result := AMax
  else
    Result := AValue;
end;

function EnsureRange(const AValue, AMin, AMax: WideChar): WideChar; overload;
begin
  if AValue < AMin then
    Result := AMin
  else if AValue > AMax then
    Result := AMax
  else
    Result := AValue;
end;

function EnsureRange(const AValue, AMin, AMax: Int64): Int64; overload;
begin
  if AValue < AMin then
    Result := AMin
  else if AValue > AMax then
    Result := AMax
  else
    Result := AValue;
end;

function EnsureRange(const AValue, AMin, AMax: Double): Double; overload;
begin
  if AValue < AMin then
    Result := AMin
  else if AValue > AMax then
    Result := AMax
  else
    Result := AValue;
end;

{ ETopazResolverError }

constructor ETopazResolverError.Create(const AStart,
  AEnd: TTopazSourcePosition; const AMsg: TTopazSourceString;
  const ACode: TTopazSourceSize; const AInterpreter: TObject);
begin
  FName := 'Resolver Error';

  inherited Create(AStart, AEnd, AMsg, ACode, AInterpreter);
end;

{ ETopazRuntimeError }

constructor ETopazRuntimeError.Create(const AStart, AEnd: TTopazSourcePosition;
  const AMsg: TTopazSourceString; const ACode: TTopazSourceSize;
  const AInterpreter: TObject; ACatchable: Boolean);
begin
  FName := 'Runtime Error';
  FCatchable := ACatchable;

  inherited Create(AStart, AEnd, AMsg, ACode, AInterpreter);
end;

{ ETopazKeyboardInterrupt }

constructor ETopazKeyboardInterrupt.Create;
begin
  inherited Create(TTopazSourcePosition.Empty, TTopazSourcePosition.Empty, TOPAZ_RS_SIGNAL_CTRL, TOPAZ_SIGNAL_CTRL, nil);

  FName := 'CTRL Handler';
end;

{ TTopazNativeArray }

function TTopazNativeArray.GetElement(i: SizeInt): TTopazObject;
begin
  Result := Data[i];
end;

procedure TTopazNativeArray.SetElement(i: SizeInt; AValue: TTopazObject);
begin
  Data[i] := AValue;
end;

constructor TTopazNativeArray.Create(const AKind: TTopazTypeDefinition;
  AData: array of TTopazObject);
var
  i: SizeInt;
begin
  SetLength(Data, Length(AData));
  DataKind := AKind;

  for i := 0 to Length(AData)-1 do
    Data[i] := AData[i];
end;

procedure TTopazNativeArray.Init(const AKind: TTopazTypeDefinition);
begin
  SetLength(Data, 0);
  DataKind := AKind;
end;

procedure TTopazNativeArray.Finalize;
begin
  DecRefs;
  SetLength(Data, 0);
end;

procedure TTopazNativeArray.Add(const AObject: TTopazObject;
  const AAddRef: Boolean);
begin
  SetLength(Data, Length(Data)+1);
  if AAddRef then begin
    AObject.IncRef;
    AObject.IncSetRef;
  end;
  Data[High(Data)] := AObject;
end;

procedure TTopazNativeArray.Insert(AID: SizeInt; const AObject: TTopazObject;
  const AAddRef: Boolean);
{$IFNDEF FPC_NEW_ARRAYS}
var
  s, t: SizeInt;
{$ENDIF}
begin
  if AID <= 0 then AID := 0
  else if AID >= Size then begin
    Add(AObject, AAddRef);
    exit;
  end;

  {$IFDEF FPC_NEW_ARRAYS}
  System.Insert(AObject, Data, AID);
  {$ELSE}
  s := Size;
  t := s - AID;
  SetLength(Data, s + 1);
  Finalize(Data[s]);
  if t > 0 then
    Move(Data[AID], Data[AID + 1], SizeOf(TTopazObject) * t);
  Initialize(Data[AID]);
  Data[AID] := AObject;
  {$ENDIF}

  if AAddRef then begin
    AObject.IncRef;
    AObject.IncSetRef;
  end;
end;

procedure TTopazNativeArray.Remove(AID: SizeInt);
{$IFNDEF FPC_NEW_ARRAYS}
var
  s, t: SizeInt;
{$ENDIF}
begin
  if (AID < 0) or (AID >= Size) then exit;

  if Assigned(Data[AID]) and (Data[AID].FValidMark = TOPAZ_VALID_MARK) then begin
    Data[AID].DecSetRef;
    Data[AID].DecRef;
  end;

  {$IFDEF FPC_NEW_ARRAYS}
  System.Delete(Data, AID, 1);
  {$ELSE}
  s := Size;
  t := s - AID;
  Data[AID] := nil;
  Finalize(Data[AID]);
  if t > 0 then
    Move(Data[AID + 1], Data[AID], SizeOf(TTopazObject) * t);
  Initialize(Data[s - 1]);
  SetLength(Data, s - 1);
  {$ENDIF}
end;

procedure TTopazNativeArray.Delete(AFrom, ATo: SizeInt);
var
  i, x: SizeInt;
begin
  if (AFrom < 0) or (AFrom >= Size) or (ATo < AFrom) then exit;
  if ATo >= Size then ATo := Size-1;
  if ATo - AFrom = 0 then begin
    Remove(AFrom);
    exit;
  end;

  for i := AFrom to ATo do begin
    if not Assigned(Data[i]) or (Data[i].FValidMark <> TOPAZ_VALID_MARK) or (Data[i].RefCount < 1) then continue;

    Data[i].DecSetRef;
    Data[i].DecRef;
  end;

  x := ATo - AFrom + 1;
  while x > 0 do begin
    Remove(AFrom);
    Dec(x);
  end;
end;

function TTopazNativeArray.Size: SizeInt;
begin
  Result := Length(Data);
end;

procedure TTopazNativeArray.Resize(const ASize: SizeInt;
  const AInterpreter: TTopazInterpreter;
  const ACollector: TTopazContextGarbageCollector);
var
  i, oldsize: SizeInt;
begin
  if ASize < 0 then exit;

  if ASize <= Size then begin
    for i := ASize to Size-1 do begin
      if not Assigned(Data[i]) or (Data[i].FValidMark <> TOPAZ_VALID_MARK) or (Data[i].RefCount < 1) then continue;

      Data[i].DecSetRef;
      Data[i].DecRef;
    end;

    SetLength(Data, ASize);
  end else begin
    oldsize := Size;
    SetLength(Data, ASize);

    for i := ASize-1 downto oldsize do begin
      if Assigned(AInterpreter) then
        Data[i] := AInterpreter.CreateObject(TTopazObject.CreateDefault(DataKind, AInterpreter))
      else
        Data[i] := TTopazObject.NilObject;

      if Assigned(ACollector) then
        ACollector.CollectObject(Data[i]);

      Data[i].IncRef;
      Data[i].IncSetRef;
    end;
  end;
end;

procedure TTopazNativeArray.AddRefs;
var
  i: SizeInt;
begin
  for i := 0 to Size-1 do begin
    Data[i].IncRef;
    Data[i].IncSetRef;
  end;
end;

procedure TTopazNativeArray.DecRefs;
var
  i: SizeInt;
begin
  for i := 0 to Size-1 do begin
    try
      if not Assigned(Data[i]) or (Data[i].FValidMark <> TOPAZ_VALID_MARK) or (Data[i].RefCount < 1) then continue;

      Data[i].DecSetRef;
      Data[i].DecRef;
    except
      continue;
    end;
  end;
end;

function TTopazNativeArray.GetPtr: Pointer;
begin
  if Size > 0 then
    Result := @Data[0]
  else
    Result := nil;
end;

function TTopazNativeArray.GetRawPtr: Pointer;
var
  i: SizeInt;
begin
  SetLength(FPtrArray, Length(Data));

  for i := 0 to Size-1 do
    FPtrArray[i] := Data[i].Data.GetPtr;

  Result := @FPtrArray[0];
end;

function TTopazNativeArray.AsString: UnicodeString;
var
  i: SizeInt;
begin
  Result := '[';

  for i := 0 to Size-1 do begin
    if Data[i].IsArray then begin
      if Data[i].Data.FArray.Data = Data then
        Result += '[...]'
      else
        Result += Data[i].Data.FArray.AsString();
    end else begin
      if Data[i].IsCharOrString then Result += #39;
      Result += Data[i].AsString;
      if Data[i].IsCharOrString then Result += #39;
    end;
    if i < Size-1 then Result += ', ';
  end;

  Result += ']';
end;

class operator TTopazNativeArray.=(a, b: TTopazNativeArray): Boolean;
begin
  Result := (a.Size = b.Size) and (a.AsString = b.AsString);
end;

{ TTopazNativeEnumElement }

constructor TTopazNativeEnumElement.Create(const AName: TTopazSourceString;
  const AValue: Int64);
begin
  Name := AName;
  Value := AValue;
end;

class operator TTopazNativeEnumElement.=(a, b: TTopazNativeEnumElement
  ): Boolean;
begin
  Result := a.Value = b.Value;
end;

class operator TTopazNativeEnumElement.<(a, b: TTopazNativeEnumElement
  ): Boolean;
begin
  Result := a.Value < b.Value;
end;

{ TTopazNativeRangeValue }

constructor TTopazNativeRangeValue.Create(const AValue: Int64);
begin
  Kind := rvtInteger;
  FIValue := AValue;
  FType := nil;
end;

constructor TTopazNativeRangeValue.Create(const AValue: Double);
begin
  Kind := rvtDouble;
  FDValue := AValue;
  FType := nil;
end;

constructor TTopazNativeRangeValue.Create(const AValue: WideChar);
begin
  Kind := rvtChar;
  FCValue := AValue;
  FType := nil;
end;

constructor TTopazNativeRangeValue.Create(const AValue: WideString);
begin
  Kind := rvtString;
  FSValue := AValue;
  FType := nil;
end;

function TTopazNativeRangeValue.GetPtr: Pointer;
begin
  case Kind of
    rvtInteger: Result := @FIValue;
    rvtDouble: Result := @FDValue;
    rvtChar: Result := @FCValue;
    rvtString: Result := @FSValue;
  end;
end;

function TTopazNativeRangeValue.AsString: WideString;
begin
  case Kind of
    rvtInteger: Result := {%H-}IntToStr(FIValue);
    rvtDouble: Result := {%H-}FloatToStr(FDValue);
    rvtChar: Result := FCValue;
    rvtString: Result := FSValue;
  end;
end;

procedure TTopazNativeRangeValue.Ensure;
begin
  if not Assigned(FType) then exit;

  case Kind of
    rvtInteger:
      if FIValue < FType.FPartRange.FILow then
        FIValue := FType.FPartRange.FILow
      else if FIValue > FType.FPartRange.FIHigh then
        FIValue := FType.FPartRange.FIHigh;
    rvtDouble:
      if FDValue < FType.FPartRange.FDLow then
        FDValue := FType.FPartRange.FDLow
      else if FDValue > FType.FPartRange.FDHigh then
        FDValue := FType.FPartRange.FDHigh;
    rvtChar:
      if FCValue < FType.FPartRange.FCLow then
        FCValue := FType.FPartRange.FCLow
      else if FCValue > FType.FPartRange.FCHigh then
        FCValue := FType.FPartRange.FCHigh;
    rvtString:
      if FSValue < FType.FPartRange.FSLow then
        FSValue := FType.FPartRange.FSLow
      else if FSValue > FType.FPartRange.FSHigh then
        FSValue := FType.FPartRange.FSHigh;
  end;
end;

class operator TTopazNativeRangeValue.=(a, b: TTopazNativeRangeValue): Boolean;
begin
  Result := a.Kind = b.Kind;

  if Result then case a.Kind of
    rvtInteger: Result := a.FIValue = b.FIValue;
    rvtDouble: Result := a.FDValue = b.FDValue;
    rvtChar: Result := a.FCValue = b.FCValue;
    rvtString: Result := a.FSValue = b.FSValue;
  end else if (a.Kind = rvtInteger) and (b.Kind = rvtDouble) then
    Result := a.FIValue = b.FDValue
  else if (a.Kind = rvtDouble) and (b.Kind = rvtInteger) then
    Result := a.FDValue = b.FIValue
  else if (a.Kind = rvtChar) and (b.Kind = rvtString) and (Length(b.FSValue) = 1) then
    Result := a.FCValue = b.FSValue
  else if (b.Kind = rvtChar) and (a.Kind = rvtString) and (Length(a.FSValue) = 1) then
    Result := a.FSValue = b.FCValue;
end;

class operator TTopazNativeRangeValue.<(a, b: TTopazNativeRangeValue): Boolean;
begin
  Result := a.Kind = b.Kind;

  if Result then case a.Kind of
    rvtInteger: Result := a.FIValue < b.FIValue;
    rvtDouble: Result := a.FDValue < b.FDValue;
    rvtChar: Result := a.FCValue < b.FCValue;
    rvtString: Result := a.FSValue < b.FSValue;
  end else if (a.Kind = rvtInteger) and (b.Kind = rvtDouble) then
    Result := a.FIValue < b.FDValue
  else if (a.Kind = rvtDouble) and (b.Kind = rvtInteger) then
    Result := a.FDValue < b.FIValue
  else if (a.Kind = rvtChar) and (b.Kind = rvtString) and (Length(b.FSValue) = 1) then
    Result := a.FCValue < b.FSValue
  else if (b.Kind = rvtChar) and (a.Kind = rvtString) and (Length(a.FSValue) = 1) then
    Result := a.FSValue < b.FCValue;
end;

class operator TTopazNativeRangeValue.>(a, b: TTopazNativeRangeValue): Boolean;
begin
  Result := a.Kind = b.Kind;

  if Result then case a.Kind of
    rvtInteger: Result := a.FIValue > b.FIValue;
    rvtDouble: Result := a.FDValue > b.FDValue;
    rvtChar: Result := a.FCValue > b.FCValue;
    rvtString: Result := a.FSValue > b.FSValue;
  end else if (a.Kind = rvtInteger) and (b.Kind = rvtDouble) then
    Result := a.FIValue > b.FDValue
  else if (a.Kind = rvtDouble) and (b.Kind = rvtInteger) then
    Result := a.FDValue > b.FIValue
  else if (a.Kind = rvtChar) and (b.Kind = rvtString) and (Length(b.FSValue) = 1) then
    Result := a.FCValue > b.FSValue
  else if (b.Kind = rvtChar) and (a.Kind = rvtString) and (Length(a.FSValue) = 1) then
    Result := a.FSValue > b.FCValue;
end;

class operator TTopazNativeRangeValue.-(a: TTopazNativeRangeValue
  ): TTopazNativeRangeValue;
begin
  case a.Kind of
    rvtInteger: Result := TTopazNativeRangeValue.Create(EnsureRange(Int64(-a.FIValue), a.FType.PartRange.FILow, a.FType.PartRange.FIHigh));
    rvtDouble: Result := TTopazNativeRangeValue.Create(EnsureRange(Double(-a.FDValue), a.FType.PartRange.FDLow, a.FType.PartRange.FDHigh));
    rvtChar: Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(#0), a.FType.PartRange.FCLow, a.FType.PartRange.FCHigh));
    rvtString: Result := TTopazNativeRangeValue.Create(EnsureRange(WideString(''), a.FType.PartRange.FSLow, a.FType.PartRange.FSHigh));
  end;

  Result.FType := a.FType;
  //Result.FType.IncRef;
end;

class operator TTopazNativeRangeValue.+(a, b: TTopazNativeRangeValue
  ): TTopazNativeRangeValue;
begin
  if a.Kind = b.Kind then case a.Kind of
    rvtInteger:
      Result := TTopazNativeRangeValue.Create(EnsureRange(a.FIValue + b.FIValue, a.FType.PartRange.FILow, a.FType.PartRange.FIHigh));
    rvtDouble:
      Result := TTopazNativeRangeValue.Create(EnsureRange(a.FDValue + b.FDValue, a.FType.PartRange.FDLow, a.FType.PartRange.FDHigh));
    rvtChar:
      Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(a.FCValue) + Ord(b.FCValue)), a.FType.PartRange.FCLow, a.FType.PartRange.FCHigh));
    rvtString:
      Result := TTopazNativeRangeValue.Create(EnsureRange(a.FSValue + b.FSValue, a.FType.PartRange.FSLow, a.FType.PartRange.FSHigh));
  end else if (a.Kind = rvtInteger) and (b.Kind = rvtDouble) then begin
    Result := TTopazNativeRangeValue.Create(EnsureRange(a.FIValue + b.FDValue, b.FType.PartRange.FDLow, b.FType.PartRange.FDHigh));
    Result.FType := b.FType;
  end else if (a.Kind = rvtDouble) and (b.Kind = rvtInteger) then
    Result := TTopazNativeRangeValue.Create(EnsureRange(a.FDValue + b.FIValue, a.FType.PartRange.FDLow, a.FType.PartRange.FDHigh))
  else if (a.Kind = rvtChar) and (b.Kind = rvtString) and (Length(b.FSValue) = 1) then
    Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(a.FCValue) + Ord(TopazCharAt(b.FSValue, 1))), a.FType.PartRange.FCLow, a.FType.PartRange.FCHigh))
  else if (b.Kind = rvtChar) and (a.Kind = rvtString) and (Length(a.FSValue) = 1) then begin
    Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(TopazCharAt(a.FSValue, 1)) + Ord(b.FCValue)), b.FType.PartRange.FCLow, b.FType.PartRange.FCHigh));
    Result.FType := b.FType;
  end else case a.Kind of
    rvtInteger: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FILow);
    rvtDouble: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FDLow);
    rvtChar: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FCLow);
    rvtString: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FSLow);
  end;

  if not Assigned(Result.FType) then
    Result.FType := a.FType;
  //Result.FType.IncRef;
end;

class operator TTopazNativeRangeValue.-(a, b: TTopazNativeRangeValue
  ): TTopazNativeRangeValue;
begin
  if a.Kind = b.Kind then case a.Kind of
    rvtInteger:
      Result := TTopazNativeRangeValue.Create(EnsureRange(a.FIValue - b.FIValue, a.FType.PartRange.FILow, a.FType.PartRange.FIHigh));
    rvtDouble:
      Result := TTopazNativeRangeValue.Create(EnsureRange(a.FDValue - b.FDValue, a.FType.PartRange.FDLow, a.FType.PartRange.FDHigh));
    rvtChar:
      Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(a.FCValue) - Ord(b.FCValue)), a.FType.PartRange.FCLow, a.FType.PartRange.FCHigh));
    rvtString:
      Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FSLow);
  end else if (a.Kind = rvtInteger) and (b.Kind = rvtDouble) then begin
    Result := TTopazNativeRangeValue.Create(EnsureRange(a.FIValue - b.FDValue, b.FType.PartRange.FDLow, b.FType.PartRange.FDHigh));
    Result.FType := b.FType;
  end else if (a.Kind = rvtDouble) and (b.Kind = rvtInteger) then
    Result := TTopazNativeRangeValue.Create(EnsureRange(a.FDValue - b.FIValue, a.FType.PartRange.FDLow, a.FType.PartRange.FDHigh))
  else if (a.Kind = rvtChar) and (b.Kind = rvtString) and (Length(b.FSValue) = 1) then
    Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(a.FCValue) - Ord(TopazCharAt(b.FSValue, 1))), a.FType.PartRange.FCLow, a.FType.PartRange.FCHigh))
  else if (b.Kind = rvtChar) and (a.Kind = rvtString) and (Length(a.FSValue) = 1) then begin
    Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(TopazCharAt(a.FSValue, 1)) - Ord(b.FCValue)), b.FType.PartRange.FCLow, b.FType.PartRange.FCHigh));
    Result.FType := b.FType;
  end else case a.Kind of
    rvtInteger: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FILow);
    rvtDouble: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FDLow);
    rvtChar: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FCLow);
    rvtString: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FSLow);
  end;

  if not Assigned(Result.FType) then
    Result.FType := a.FType;
  //Result.FType.IncRef;
end;

class operator TTopazNativeRangeValue.*(a, b: TTopazNativeRangeValue
  ): TTopazNativeRangeValue;
begin
  if a.Kind = b.Kind then case a.Kind of
    rvtInteger:
      Result := TTopazNativeRangeValue.Create(EnsureRange(a.FIValue * b.FIValue, a.FType.PartRange.FILow, a.FType.PartRange.FIHigh));
    rvtDouble:
      Result := TTopazNativeRangeValue.Create(EnsureRange(a.FDValue * b.FDValue, a.FType.PartRange.FDLow, a.FType.PartRange.FDHigh));
    rvtChar:
      Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(a.FCValue) * Ord(b.FCValue)), a.FType.PartRange.FCLow, a.FType.PartRange.FCHigh));
    rvtString:
      Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FSLow);
  end else if (a.Kind = rvtInteger) and (b.Kind = rvtDouble) then begin
    Result := TTopazNativeRangeValue.Create(EnsureRange(a.FIValue * b.FDValue, b.FType.PartRange.FDLow, b.FType.PartRange.FDHigh));
    Result.FType := b.FType;
  end else if (a.Kind = rvtDouble) and (b.Kind = rvtInteger) then
    Result := TTopazNativeRangeValue.Create(EnsureRange(a.FDValue * b.FIValue, a.FType.PartRange.FDLow, a.FType.PartRange.FDHigh))
  else if (a.Kind = rvtChar) and (b.Kind = rvtString) and (Length(b.FSValue) = 1) then
    Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(a.FCValue) * Ord(TopazCharAt(b.FSValue, 1))), a.FType.PartRange.FCLow, a.FType.PartRange.FCHigh))
  else if (b.Kind = rvtChar) and (a.Kind = rvtString) and (Length(a.FSValue) = 1) then begin
    Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(TopazCharAt(a.FSValue, 1)) * Ord(b.FCValue)), b.FType.PartRange.FCLow, b.FType.PartRange.FCHigh));
    Result.FType := b.FType;
  end else if (a.Kind in [rvtString, rvtChar]) and (b.Kind = rvtInteger) then
    Result := TTopazNativeRangeValue.Create(EnsureRange(a.AsString * b.FIValue, a.FType.PartRange.FSLow, a.FType.PartRange.FSHigh))
  else if (b.Kind in [rvtString, rvtChar]) and (a.Kind = rvtInteger) then begin
    Result := TTopazNativeRangeValue.Create(EnsureRange(b.AsString * a.FIValue, b.FType.PartRange.FSLow, b.FType.PartRange.FSHigh));
    Result.FType := b.FType;
  end else case a.Kind of
    rvtInteger: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FILow);
    rvtDouble: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FDLow);
    rvtChar: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FCLow);
    rvtString: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FSLow);
  end;

  if not Assigned(Result.FType) then
    Result.FType := a.FType;
  //Result.FType.IncRef;
end;

class operator TTopazNativeRangeValue./(a, b: TTopazNativeRangeValue
  ): TTopazNativeRangeValue;
begin
  if a.Kind = b.Kind then case a.Kind of
    rvtInteger:
      Result := TTopazNativeRangeValue.Create(EnsureRange(a.FIValue div b.FIValue, a.FType.PartRange.FILow, a.FType.PartRange.FIHigh));
    rvtDouble:
      Result := TTopazNativeRangeValue.Create(EnsureRange(a.FDValue / b.FDValue, a.FType.PartRange.FDLow, a.FType.PartRange.FDHigh));
    rvtChar:
      Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(a.FCValue) div Ord(b.FCValue)), a.FType.PartRange.FCLow, a.FType.PartRange.FCHigh));
    rvtString:
      Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FSLow);
  end else if (a.Kind = rvtInteger) and (b.Kind = rvtDouble) then begin
    Result := TTopazNativeRangeValue.Create(EnsureRange(a.FIValue / b.FDValue, b.FType.PartRange.FDLow, b.FType.PartRange.FDHigh));
    Result.FType := b.FType;
  end else if (a.Kind = rvtDouble) and (b.Kind = rvtInteger) then
    Result := TTopazNativeRangeValue.Create(EnsureRange(a.FDValue / b.FIValue, a.FType.PartRange.FDLow, a.FType.PartRange.FDHigh))
  else if (a.Kind = rvtChar) and (b.Kind = rvtString) and (Length(b.FSValue) = 1) then
    Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(a.FCValue) div Ord(TopazCharAt(b.FSValue, 1))), a.FType.PartRange.FCLow, a.FType.PartRange.FCHigh))
  else if (b.Kind = rvtChar) and (a.Kind = rvtString) and (Length(a.FSValue) = 1) then begin
    Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(TopazCharAt(a.FSValue, 1)) div Ord(b.FCValue)), b.FType.PartRange.FCLow, b.FType.PartRange.FCHigh));
    Result.FType := b.FType;
  end else case a.Kind of
    rvtInteger: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FILow);
    rvtDouble: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FDLow);
    rvtChar: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FCLow);
    rvtString: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FSLow);
  end;

  if not Assigned(Result.FType) then
    Result.FType := a.FType;
  //Result.FType.IncRef;
end;

class operator TTopazNativeRangeValue.div(a, b: TTopazNativeRangeValue
  ): TTopazNativeRangeValue;
begin
  if a.Kind = b.Kind then case a.Kind of
    rvtInteger:
      Result := TTopazNativeRangeValue.Create(EnsureRange(a.FIValue div b.FIValue, a.FType.PartRange.FILow, a.FType.PartRange.FIHigh));
    rvtDouble:
      Result := TTopazNativeRangeValue.Create(EnsureRange(Trunc(a.FDValue) div Trunc(b.FDValue), a.FType.PartRange.FDLow, a.FType.PartRange.FDHigh));
    rvtChar:
      Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(a.FCValue) div Ord(b.FCValue)), a.FType.PartRange.FCLow, a.FType.PartRange.FCHigh));
    rvtString:
      Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FSLow);
  end else if (a.Kind = rvtInteger) and (b.Kind = rvtDouble) then begin
    Result := TTopazNativeRangeValue.Create(EnsureRange(Trunc(a.FIValue / b.FDValue), b.FType.PartRange.FDLow, b.FType.PartRange.FDHigh));
    Result.FType := b.FType;
  end else if (a.Kind = rvtDouble) and (b.Kind = rvtInteger) then
    Result := TTopazNativeRangeValue.Create(EnsureRange(Trunc(a.FDValue / b.FIValue), a.FType.PartRange.FDLow, a.FType.PartRange.FDHigh))
  else if (a.Kind = rvtChar) and (b.Kind = rvtString) and (Length(b.FSValue) = 1) then
    Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(a.FCValue) div Ord(TopazCharAt(b.FSValue, 1))), a.FType.PartRange.FCLow, a.FType.PartRange.FCHigh))
  else if (b.Kind = rvtChar) and (a.Kind = rvtString) and (Length(a.FSValue) = 1) then begin
    Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(TopazCharAt(a.FSValue, 1)) div Ord(b.FCValue)), b.FType.PartRange.FCLow, b.FType.PartRange.FCHigh));
    Result.FType := b.FType;
  end else case a.Kind of
    rvtInteger: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FILow);
    rvtDouble: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FDLow);
    rvtChar: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FCLow);
    rvtString: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FSLow);
  end;

  if not Assigned(Result.FType) then
    Result.FType := a.FType;
  //Result.FType.IncRef;
end;

class operator TTopazNativeRangeValue.mod(a, b: TTopazNativeRangeValue
  ): TTopazNativeRangeValue;
begin
  if a.Kind = b.Kind then case a.Kind of
    rvtInteger:
      Result := TTopazNativeRangeValue.Create(EnsureRange(a.FIValue mod b.FIValue, a.FType.PartRange.FILow, a.FType.PartRange.FIHigh));
    rvtDouble:
      Result := TTopazNativeRangeValue.Create(EnsureRange(a.FDValue mod b.FDValue, a.FType.PartRange.FDLow, a.FType.PartRange.FDHigh));
    rvtChar:
      Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(a.FCValue) mod Ord(b.FCValue)), a.FType.PartRange.FCLow, a.FType.PartRange.FCHigh));
    rvtString:
      Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FSLow);
  end else if (a.Kind = rvtInteger) and (b.Kind = rvtDouble) then begin
    Result := TTopazNativeRangeValue.Create(EnsureRange(a.FIValue mod b.FDValue, b.FType.PartRange.FDLow, b.FType.PartRange.FDHigh));
    Result.FType := b.FType;
  end else if (a.Kind = rvtDouble) and (b.Kind = rvtInteger) then
    Result := TTopazNativeRangeValue.Create(EnsureRange(a.FDValue mod b.FIValue, a.FType.PartRange.FDLow, a.FType.PartRange.FDHigh))
  else if (a.Kind = rvtChar) and (b.Kind = rvtString) and (Length(b.FSValue) = 1) then
    Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(a.FCValue) mod Ord(TopazCharAt(b.FSValue, 1))), a.FType.PartRange.FCLow, a.FType.PartRange.FCHigh))
  else if (b.Kind = rvtChar) and (a.Kind = rvtString) and (Length(a.FSValue) = 1) then begin
    Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(TopazCharAt(a.FSValue, 1)) mod Ord(b.FCValue)), b.FType.PartRange.FCLow, b.FType.PartRange.FCHigh));
    Result.FType := b.FType;
  end else case a.Kind of
    rvtInteger: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FILow);
    rvtDouble: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FDLow);
    rvtChar: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FCLow);
    rvtString: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FSLow);
  end;

  if not Assigned(Result.FType) then
    Result.FType := a.FType;
  //Result.FType.IncRef;
end;

class operator TTopazNativeRangeValue.**(a, b: TTopazNativeRangeValue
  ): TTopazNativeRangeValue;
begin
  if a.Kind = b.Kind then case a.Kind of
    rvtInteger:
      Result := TTopazNativeRangeValue.Create(EnsureRange(a.FIValue ** b.FIValue, a.FType.PartRange.FILow, a.FType.PartRange.FIHigh));
    rvtDouble:
      Result := TTopazNativeRangeValue.Create(EnsureRange(a.FDValue ** b.FDValue, a.FType.PartRange.FDLow, a.FType.PartRange.FDHigh));
    rvtChar:
      Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(a.FCValue) ** Ord(b.FCValue)), a.FType.PartRange.FCLow, a.FType.PartRange.FCHigh));
    rvtString:
      Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FSLow);
  end else if (a.Kind = rvtInteger) and (b.Kind = rvtDouble) then begin
    Result := TTopazNativeRangeValue.Create(EnsureRange(a.FIValue ** b.FDValue, b.FType.PartRange.FDLow, b.FType.PartRange.FDHigh));
    Result.FType := b.FType;
  end else if (a.Kind = rvtDouble) and (b.Kind = rvtInteger) then
    Result := TTopazNativeRangeValue.Create(EnsureRange(a.FDValue ** b.FIValue, a.FType.PartRange.FDLow, a.FType.PartRange.FDHigh))
  else if (a.Kind = rvtChar) and (b.Kind = rvtString) and (Length(b.FSValue) = 1) then
    Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(a.FCValue) ** Ord(TopazCharAt(b.FSValue, 1))), a.FType.PartRange.FCLow, a.FType.PartRange.FCHigh))
  else if (b.Kind = rvtChar) and (a.Kind = rvtString) and (Length(a.FSValue) = 1) then begin
    Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(TopazCharAt(a.FSValue, 1)) ** Ord(b.FCValue)), b.FType.PartRange.FCLow, b.FType.PartRange.FCHigh));
    Result.FType := b.FType;
  end else case a.Kind of
    rvtInteger: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FILow);
    rvtDouble: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FDLow);
    rvtChar: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FCLow);
    rvtString: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FSLow);
  end;

  if not Assigned(Result.FType) then
    Result.FType := a.FType;
  //Result.FType.IncRef;
end;

class operator TTopazNativeRangeValue.shl(a, b: TTopazNativeRangeValue
  ): TTopazNativeRangeValue;
begin
  if a.Kind = b.Kind then case a.Kind of
    rvtInteger:
      Result := TTopazNativeRangeValue.Create(EnsureRange(a.FIValue shl b.FIValue, a.FType.PartRange.FILow, a.FType.PartRange.FIHigh));
    rvtDouble:
      Result := TTopazNativeRangeValue.Create(EnsureRange(a.FDValue shl b.FDValue, a.FType.PartRange.FDLow, a.FType.PartRange.FDHigh));
    rvtChar:
      Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(a.FCValue) shl Ord(b.FCValue)), a.FType.PartRange.FCLow, a.FType.PartRange.FCHigh));
    rvtString:
      Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FSLow);
  end else if (a.Kind = rvtInteger) and (b.Kind = rvtDouble) then begin
    Result := TTopazNativeRangeValue.Create(EnsureRange(a.FIValue shl b.FDValue, b.FType.PartRange.FDLow, b.FType.PartRange.FDHigh));
    Result.FType := b.FType;
  end else if (a.Kind = rvtDouble) and (b.Kind = rvtInteger) then
    Result := TTopazNativeRangeValue.Create(EnsureRange(a.FDValue shl b.FIValue, a.FType.PartRange.FDLow, a.FType.PartRange.FDHigh))
  else if (a.Kind = rvtChar) and (b.Kind = rvtString) and (Length(b.FSValue) = 1) then
    Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(a.FCValue) shl Ord(TopazCharAt(b.FSValue, 1))), a.FType.PartRange.FCLow, a.FType.PartRange.FCHigh))
  else if (b.Kind = rvtChar) and (a.Kind = rvtString) and (Length(a.FSValue) = 1) then begin
    Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(TopazCharAt(a.FSValue, 1)) shl Ord(b.FCValue)), b.FType.PartRange.FCLow, b.FType.PartRange.FCHigh));
    Result.FType := b.FType;
  end else case a.Kind of
    rvtInteger: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FILow);
    rvtDouble: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FDLow);
    rvtChar: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FCLow);
    rvtString: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FSLow);
  end;

  if not Assigned(Result.FType) then
    Result.FType := a.FType;
  //Result.FType.IncRef;
end;

class operator TTopazNativeRangeValue.shr(a, b: TTopazNativeRangeValue
  ): TTopazNativeRangeValue;
begin
  if a.Kind = b.Kind then case a.Kind of
    rvtInteger:
      Result := TTopazNativeRangeValue.Create(EnsureRange(a.FIValue shr b.FIValue, a.FType.PartRange.FILow, a.FType.PartRange.FIHigh));
    rvtDouble:
      Result := TTopazNativeRangeValue.Create(EnsureRange(a.FDValue shr b.FDValue, a.FType.PartRange.FDLow, a.FType.PartRange.FDHigh));
    rvtChar:
      Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(a.FCValue) shr Ord(b.FCValue)), a.FType.PartRange.FCLow, a.FType.PartRange.FCHigh));
    rvtString:
      Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FSLow);
  end else if (a.Kind = rvtInteger) and (b.Kind = rvtDouble) then begin
    Result := TTopazNativeRangeValue.Create(EnsureRange(a.FIValue shr b.FDValue, b.FType.PartRange.FDLow, b.FType.PartRange.FDHigh));
    Result.FType := b.FType;
  end else if (a.Kind = rvtDouble) and (b.Kind = rvtInteger) then
    Result := TTopazNativeRangeValue.Create(EnsureRange(a.FDValue shr b.FIValue, a.FType.PartRange.FDLow, a.FType.PartRange.FDHigh))
  else if (a.Kind = rvtChar) and (b.Kind = rvtString) and (Length(b.FSValue) = 1) then
    Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(a.FCValue) shr Ord(TopazCharAt(b.FSValue, 1))), a.FType.PartRange.FCLow, a.FType.PartRange.FCHigh))
  else if (b.Kind = rvtChar) and (a.Kind = rvtString) and (Length(a.FSValue) = 1) then begin
    Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(TopazCharAt(a.FSValue, 1)) shr Ord(b.FCValue)), b.FType.PartRange.FCLow, b.FType.PartRange.FCHigh));
    Result.FType := b.FType;
  end else case a.Kind of
    rvtInteger: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FILow);
    rvtDouble: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FDLow);
    rvtChar: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FCLow);
    rvtString: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FSLow);
  end;

  if not Assigned(Result.FType) then
    Result.FType := a.FType;
  //Result.FType.IncRef;
end;

class operator TTopazNativeRangeValue.and(a, b: TTopazNativeRangeValue
  ): TTopazNativeRangeValue;
begin
  if a.Kind = b.Kind then case a.Kind of
    rvtInteger:
      Result := TTopazNativeRangeValue.Create(EnsureRange(a.FIValue and b.FIValue, a.FType.PartRange.FILow, a.FType.PartRange.FIHigh));
    rvtDouble:
      Result := TTopazNativeRangeValue.Create(EnsureRange(a.FDValue and b.FDValue, a.FType.PartRange.FDLow, a.FType.PartRange.FDHigh));
    rvtChar:
      Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(a.FCValue) and Ord(b.FCValue)), a.FType.PartRange.FCLow, a.FType.PartRange.FCHigh));
    rvtString:
      Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FSLow);
  end else if (a.Kind = rvtInteger) and (b.Kind = rvtDouble) then begin
    Result := TTopazNativeRangeValue.Create(EnsureRange(a.FIValue and b.FDValue, b.FType.PartRange.FDLow, b.FType.PartRange.FDHigh));
    Result.FType := b.FType;
  end else if (a.Kind = rvtDouble) and (b.Kind = rvtInteger) then
    Result := TTopazNativeRangeValue.Create(EnsureRange(a.FDValue and b.FIValue, a.FType.PartRange.FDLow, a.FType.PartRange.FDHigh))
  else if (a.Kind = rvtChar) and (b.Kind = rvtString) and (Length(b.FSValue) = 1) then
    Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(a.FCValue) and Ord(TopazCharAt(b.FSValue, 1))), a.FType.PartRange.FCLow, a.FType.PartRange.FCHigh))
  else if (b.Kind = rvtChar) and (a.Kind = rvtString) and (Length(a.FSValue) = 1) then begin
    Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(TopazCharAt(a.FSValue, 1)) and Ord(b.FCValue)), b.FType.PartRange.FCLow, b.FType.PartRange.FCHigh));
    Result.FType := b.FType;
  end else case a.Kind of
    rvtInteger: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FILow);
    rvtDouble: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FDLow);
    rvtChar: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FCLow);
    rvtString: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FSLow);
  end;

  if not Assigned(Result.FType) then
    Result.FType := a.FType;
  //Result.FType.IncRef;
end;

class operator TTopazNativeRangeValue.or(a, b: TTopazNativeRangeValue
  ): TTopazNativeRangeValue;
begin
  if a.Kind = b.Kind then case a.Kind of
    rvtInteger:
      Result := TTopazNativeRangeValue.Create(EnsureRange(a.FIValue or b.FIValue, a.FType.PartRange.FILow, a.FType.PartRange.FIHigh));
    rvtDouble:
      Result := TTopazNativeRangeValue.Create(EnsureRange(a.FDValue or b.FDValue, a.FType.PartRange.FDLow, a.FType.PartRange.FDHigh));
    rvtChar:
      Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(a.FCValue) or Ord(b.FCValue)), a.FType.PartRange.FCLow, a.FType.PartRange.FCHigh));
    rvtString:
      Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FSLow);
  end else if (a.Kind = rvtInteger) and (b.Kind = rvtDouble) then begin
    Result := TTopazNativeRangeValue.Create(EnsureRange(a.FIValue or b.FDValue, b.FType.PartRange.FDLow, b.FType.PartRange.FDHigh));
    Result.FType := b.FType;
  end else if (a.Kind = rvtDouble) and (b.Kind = rvtInteger) then
    Result := TTopazNativeRangeValue.Create(EnsureRange(a.FDValue or b.FIValue, a.FType.PartRange.FDLow, a.FType.PartRange.FDHigh))
  else if (a.Kind = rvtChar) and (b.Kind = rvtString) and (Length(b.FSValue) = 1) then
    Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(a.FCValue) or Ord(TopazCharAt(b.FSValue, 1))), a.FType.PartRange.FCLow, a.FType.PartRange.FCHigh))
  else if (b.Kind = rvtChar) and (a.Kind = rvtString) and (Length(a.FSValue) = 1) then begin
    Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(TopazCharAt(a.FSValue, 1)) or Ord(b.FCValue)), b.FType.PartRange.FCLow, b.FType.PartRange.FCHigh));
    Result.FType := b.FType;
  end else case a.Kind of
    rvtInteger: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FILow);
    rvtDouble: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FDLow);
    rvtChar: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FCLow);
    rvtString: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FSLow);
  end;

  if not Assigned(Result.FType) then
    Result.FType := a.FType;
  //Result.FType.IncRef;
end;

class operator TTopazNativeRangeValue.xor(a, b: TTopazNativeRangeValue
  ): TTopazNativeRangeValue;
begin
  if a.Kind = b.Kind then case a.Kind of
    rvtInteger:
      Result := TTopazNativeRangeValue.Create(EnsureRange(a.FIValue xor b.FIValue, a.FType.PartRange.FILow, a.FType.PartRange.FIHigh));
    rvtDouble:
      Result := TTopazNativeRangeValue.Create(EnsureRange(a.FDValue xor b.FDValue, a.FType.PartRange.FDLow, a.FType.PartRange.FDHigh));
    rvtChar:
      Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(a.FCValue) xor Ord(b.FCValue)), a.FType.PartRange.FCLow, a.FType.PartRange.FCHigh));
    rvtString:
      Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FSLow);
  end else if (a.Kind = rvtInteger) and (b.Kind = rvtDouble) then begin
    Result := TTopazNativeRangeValue.Create(EnsureRange(a.FIValue xor b.FDValue, b.FType.PartRange.FDLow, b.FType.PartRange.FDHigh));
    Result.FType := b.FType;
  end else if (a.Kind = rvtDouble) and (b.Kind = rvtInteger) then
    Result := TTopazNativeRangeValue.Create(EnsureRange(a.FDValue xor b.FIValue, a.FType.PartRange.FDLow, a.FType.PartRange.FDHigh))
  else if (a.Kind = rvtChar) and (b.Kind = rvtString) and (Length(b.FSValue) = 1) then
    Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(a.FCValue) xor Ord(TopazCharAt(b.FSValue, 1))), a.FType.PartRange.FCLow, a.FType.PartRange.FCHigh))
  else if (b.Kind = rvtChar) and (a.Kind = rvtString) and (Length(a.FSValue) = 1) then begin
    Result := TTopazNativeRangeValue.Create(EnsureRange(WideChar(Ord(TopazCharAt(a.FSValue, 1)) xor Ord(b.FCValue)), b.FType.PartRange.FCLow, b.FType.PartRange.FCHigh));
    Result.FType := b.FType;
  end else case a.Kind of
    rvtInteger: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FILow);
    rvtDouble: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FDLow);
    rvtChar: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FCLow);
    rvtString: Result := TTopazNativeRangeValue.Create(a.FType.PartRange.FSLow);
  end;

  if not Assigned(Result.FType) then
    Result.FType := a.FType;
  //Result.FType.IncRef;
end;

class operator TTopazNativeRangeValue.:=(a: TTopazNativeRangeValue): Int64;
begin
  case a.Kind of
    rvtInteger: Result := a.FIValue;
    rvtDouble: Result := Trunc(a.FDValue);
    rvtChar: Result := Ord(a.FCValue);
    rvtString: Result := 0;
  end;
end;

class operator TTopazNativeRangeValue.:=(a: TTopazNativeRangeValue): Double;
begin
  case a.Kind of
    rvtInteger: Result := a.FIValue;
    rvtDouble: Result := a.FDValue;
    rvtChar: Result := Ord(a.FCValue);
    rvtString: Result := 0;
  end;
end;

class operator TTopazNativeRangeValue.:=(a: TTopazNativeRangeValue): WideChar;
begin
  case a.Kind of
    rvtInteger: Result := WideChar(a.FIValue);
    rvtDouble: Result := WideChar(Trunc(a.FDValue));
    rvtChar: Result := a.FCValue;
    rvtString: Result := TopazCharAt(a.FSValue, 1);
  end;
end;

class operator TTopazNativeRangeValue.:=(a: TTopazNativeRangeValue): WideString;
begin
  case a.Kind of
    rvtInteger: Result := WideChar(a.FIValue);
    rvtDouble: Result := WideChar(Trunc(a.FDValue));
    rvtChar: Result := a.FCValue;
    rvtString: Result := a.FSValue;
  end;
end;

{ TTopazNativePointer }

constructor TTopazNativePointer.Create;
begin
  FData := nil;
  FSize := 0;
  FFreeable := true;
  FCustom := false;
end;

constructor TTopazNativePointer.Create(const AData: Pointer;
  const ASize: SizeInt);
begin
  FData := AData;
  FSize := ASize;
  FFreeable := true;
  FCustom := false;
end;

constructor TTopazNativePointer.CreateCustom(const AData: Pointer;
  const ASize: SizeInt);
begin
  FData := AData;
  FSize := ASize;
  FFreeable := false;
  FCustom := true;
end;

constructor TTopazNativePointer.Create(const APtr: TTopazNativePointer);
begin
  FData := nil;
  FSize := 0;
  FFreeable := true;
  FCustom := false;

  if Assigned(APtr) then begin
    if APtr.FCustom then begin
      FData := APtr.FData;
      FSize := APtr.FSize;
      FFreeable := false;
      FCustom := true;
    end else if APtr.FSize > 0 then begin
      NewPtr(APtr.FSize);
      if FSize > 0 then
        Move(APtr.FData, FData, FSize);
    end;
  end;
end;

destructor TTopazNativePointer.Destroy;
begin
  FreePtr;

  inherited Destroy;
end;

procedure TTopazNativePointer.NewPtr(const ASize: SizeInt);
begin
  FreePtr;

  try
    FData := AllocMem(ASize);
    FSize := MemSize(FData);
  except
    on e: Exception do
      raise ETopazRuntimeError.Create(TTopazSourcePosition.Empty, TTopazSourcePosition.Empty, UnicodeFormat(TOPAZ_RS_RUNTIME_INVALID_PTR_ACTION, [ifthen(e.Message = '', '...', e.Message{%H-})]), TOPAZ_RUNTIME_INVALID_PTR_ACTION, nil);
  end;
end;

procedure TTopazNativePointer.FreePtr;
begin
  if FFreeable and Assigned(FData) then begin
    try
      if MemSize(FData) > 0 then
        FreeMem(FData);
    except
      on e: Exception do
        raise ETopazRuntimeError.Create(TTopazSourcePosition.Empty, TTopazSourcePosition.Empty, UnicodeFormat(TOPAZ_RS_RUNTIME_INVALID_PTR_ACTION, [ifthen(e.Message = '', '...', e.Message{%H-})]), TOPAZ_RUNTIME_INVALID_PTR_ACTION, nil);
    end;
  end;

  FData := nil;
  FSize := 0;
  FCustom := false;
end;

function TTopazNativePointer.SizePtr: PtrUInt;
begin
  Result := FSize;
end;

procedure TTopazNativePointer.ResizePtr(const ANewSize: PtrUInt);
begin
  if ANewSize < 1 then FreePtr else
  try
    ReAllocMem(FData, ANewSize);
    FSize := MemSize(FData);
  except
    on e: Exception do
      raise ETopazRuntimeError.Create(TTopazSourcePosition.Empty, TTopazSourcePosition.Empty, UnicodeFormat(TOPAZ_RS_RUNTIME_INVALID_PTR_ACTION, [ifthen(e.Message = '', '...', e.Message{%H-})]), TOPAZ_RUNTIME_INVALID_PTR_ACTION, nil);
  end;
end;

function TTopazNativePointer.AddressPtr: PtrUInt;
begin
  Result := PtrUInt(FData);
end;

procedure TTopazNativePointer.ChangeAddressPtr(const AAddr: PtrUInt);
begin
  FreePtr;

  try
    FSize := MemSize(Pointer(AAddr));
    FData := Pointer(AAddr);
    FCustom := true;
    FFreeable := false;
  except
    on e: Exception do
      raise ETopazRuntimeError.Create(TTopazSourcePosition.Empty, TTopazSourcePosition.Empty, UnicodeFormat(TOPAZ_RS_RUNTIME_INVALID_PTR_ACTION, [ifthen(e.Message = '', '...', e.Message{%H-})]), TOPAZ_RUNTIME_INVALID_PTR_ACTION, nil);
  end;
end;

function TTopazNativePointer.Clone: TTopazNativePointer;
begin
  Result := TTopazNativePointer.Create(self);
end;

function TTopazNativePointer.IsDefaultNil: Boolean;
begin
  Result := self = TTopazObject.NilPointer;
end;

function TTopazNativePointer.Compare(const APtr: TTopazNativePointer
  ): TValueSign;
begin
  if self.FData = APtr.FData then
    Result := 0
  else if self.FData < APtr.FData then
    Result := -1
  else Result := 1;
end;

{ TTopazNativeRecordFieldType }

constructor TTopazNativeRecordFieldType.Create(ATypeDef: TTopazTypeDefinition;
  ACustomTypeDef: Boolean; AOffset, AArraySize, ATypeSize: SizeInt);
begin
  inherited Create;

  TypeDef := ATypeDef;
  CustomTypeDef := ACustomTypeDef;
  Offset := AOffset;
  ArraySize := AArraySize;
  TypeSize := ATypeSize;
end;

destructor TTopazNativeRecordFieldType.Destroy;
begin
  if CustomTypeDef then
    TypeDef.Free;

  inherited Destroy;
end;

{ TTopazNativeRecordType }

function TTopazNativeRecordType.GetRealSize: SizeInt;
var
  it: TTopazNativeRecordFieldTypeMap.TTopazHashMapIterator;
begin
  Result := 0;

  it := FFields.First;
  while it.IsPresent do begin
    if it.Node^.Value.ArraySize > 0 then
      Result += it.Node^.Value.ArraySize * it.Node^.Value.TypeSize
    else
      Result += it.Node^.Value.TypeSize;

    it.Next;
  end;
end;

constructor TTopazNativeRecordType.Create(const AUnion: Boolean);
begin
  inherited Create;

  FFields := TTopazNativeRecordFieldTypeMap.Create();
  FUnion := AUnion;
  FHash := 0;
end;

destructor TTopazNativeRecordType.Destroy;
begin
  FFields.Free;

  inherited Destroy;
end;

function TTopazNativeRecordType.Clone: TTopazNativeRecordType;
begin
  Result := TTopazNativeRecordType.Create(FUnion);
  Result.FFields.Assign(FFields);
end;

procedure TTopazNativeRecordType.UpdateHash;
var
  it: TTopazNativeRecordFieldTypeMap.TTopazHashMapIterator;
  s: UnicodeString = '';
begin
  it := FFields.First;
  while it.IsPresent do begin
    s += it.Node^.Key + it.Node^.Value.TypeDef.Name;

    it.Next;
  end;

  FHash := TTopazHashMapStringFunction.Hash(s);
end;

{ TTopazNativeRecord }

constructor TTopazNativeRecord.Create(const AType: TTopazTypeDefinition;
  const ACustom: Boolean);
begin
  inherited Create;

  FData := nil;
  FType := AType;
  FCustom := ACustom;

  ResetFields;
end;

destructor TTopazNativeRecord.Destroy;
begin
  FinalizeFields;
  if FCustom then FType.Free;

  inherited Destroy;
end;

procedure TTopazNativeRecord.ResetFields;
begin
  if Assigned(FData) then
    FinalizeFields;

  FDataSize := FType.FPartRecord.RealSize;
  FData := AllocMem(FDataSize);

  Clear(False);
end;

procedure TTopazNativeRecord.FinalizeFields;
begin
  if not Assigned(FData) then exit;

  Clear(True);
  Freemem(FData, FDataSize);
end;

procedure TTopazNativeRecord.Clear(const AFree: Boolean);

  procedure ClearRecord(ARecord: Pointer; AType: TTopazTypeDefinition);
  var
    it: TTopazNativeRecordFieldTypeMap.TTopazHashMapIterator;
    i: SizeInt;
    t: TTopazTypeDefinition;
    p: Pointer;
  begin
    it := AType.FPartRecord.FFields.First;

    while it.IsPresent do begin
      t := it.Node^.Value.TypeDef.WithoutAlias;

      for i := 0 to it.Node^.Value.ArraySize - IfThen(it.Node^.Value.ArraySize < 1, 0, 1) do begin
        p := ARecord + it.Node^.Value.Offset + i * it.Node^.Value.TypeSize;

        case t.Kind of
          dkBasic:
            case t.PartBasic of
              okByte:
                Byte(p^) := 0;
              okShortInt:
                ShortInt(p^) := 0;
              okSmallInt:
                SmallInt(p^) := 0;
              okWord:
                Word(p^) := 0;
              okLongInt:
                LongInt(p^) := 0;
              okLongWord:
                LongWord(p^) := 0;
              okInt64:
                Int64(p^) := 0;
              okQWord:
                QWord(p^) := 0;
              okSingle:
                Single(p^) := 0;
              okDouble:
                Double(p^) := 0;
              okCurrency:
                Currency(p^) := 0;
              okBoolean:
                Boolean(p^) := False;
              okChar:
                Char(p^) := #0;
              okWideChar:
                WideChar(p^) := #0;
              okAnsiString:
                AnsiString(p^) := '';
              okWideString:
                WideString(p^) := '';
              okRawByteString:
                RawByteString(p^) := '';
              okUnicodeString:
                UnicodeString(p^) := '';
              okPChar: begin
                if PChar(p^) <> '' then
                  StrDispose(PChar(p^));
                if not AFree then
                  PChar(p^) := '';
              end;
              okPWideChar: begin
                if PWideChar(p^) <> '' then
                  StrDispose(PWideChar(p^));
                if not AFree then
                  PWideChar(p^) := '';
              end;
            end;
          dkRecord:
            ClearRecord(p, t);
          dkEnum:
            Int64(p^) := t.PartEnum.Items[0].Value;
          dkPointer:
            Pointer(p^) := nil;
          dkRange:
            case t.PartRange.Kind of
              rvtInteger: Int64(p^) := 0;
              rvtDouble: Double(p^) := 0;
              rvtChar: WideChar(p^) := #0;
              rvtString: WideString(p^) := '';
            end;
        end;
      end;

      it.Next;
    end;
  end;

begin
  ClearRecord(FData, FType);
end;

function TTopazNativeRecord.GetMember(const AName: TTopazSourceString
  ): TTopazObject;
begin
  Result := nil;
  GetMember(AName, Result);
end;

function TTopazNativeRecord.GetMember(const AName: TTopazSourceString; out
  AMember: TTopazObject): Boolean;
var
  f: TTopazNativeRecordFieldType;
begin
  AMember := nil;
  Result := FType.FPartRecord.Fields.FindOnly(AName, f);

  if not Result then exit;


end;

procedure TTopazNativeRecord.SetMember(const AName: TTopazSourceString;
  const AValue: TTopazObject);
begin

end;

{ TTopazNativeRecordFieldHolder }

constructor TTopazNativeRecordFieldHolder.Create(AData: Pointer;
  AType: TTopazTypeDefinition; AArraySize, ATypeSize: SizeInt);
begin
  inherited Create;

  FData := AData;
  FType := AType;
  FArraySize := AArraySize;
  FTypeSize := ATypeSize;
end;

{ TTopazObjectData }

function TTopazObjectData.Clone: TTopazObjectData;
begin
  Result := Self;

  case Kind of
    okInstance: begin
      Result.FInstance := FInstance; // chyba bez klonowania
      //Result.FInstance.IncRef;
    end;
    okCallable: begin
      Result.FCallable := FCallable.Clone;
      Result.FStandalone := true;
    end;
    okArray: begin //?
      Result.FArray := FArray;
      Result.FArray.AddRefs;
    end;
    okPChar: begin
      Result.FPChar := strnew(FPChar);
    end;
    okPWideChar: begin
      Result.FPWideChar := strnew(FPWideChar);
    end;
    okPointer:
      if Assigned(FPointer) then
        Result.FPointer := FPointer.Clone()
      else
        Result.FPointer := TTopazNativePointer.Create();
    //...
  end;
end;

function TTopazObjectData.GetPtr: Pointer;
begin
  case Kind of
    //okInstance: Result := FInstance;
    //okCallable: Result := FCallable;
    okPointer: Result := @FPointer.FData;
    okByte: Result := @FByte;
    okShortInt: Result := @FShortInt;
    okSmallInt: Result := @FSmallInt;
    okWord: Result := @FWord;
    okLongInt: Result := @FLongInt;
    okLongWord: Result := @FLongWord;
    okInt64: Result := @FInt64;
    okQWord: Result := @FQWord;
    okSingle: Result := @FSingle;
    okDouble: Result := @FDouble;
    okCurrency: Result := @FCurrency;
    okBoolean: Result := @FBoolean;
    okChar: Result := @FChar;
    okWideChar: Result := @FWideChar;
    okAnsiString: Result := @FAnsiString;
    okWideString: Result := @FWideString;
    okRawByteString: Result := @FRawByteString;
    okUnicodeString: Result := @FUnicodeString;
    okPChar: Result := @FPChar;
    okPWideChar: Result := @FPWideChar;
    okArray: Result := FArray.GetRawPtr();
    okEnum: Result := @FEnumValue;
    okRange: Result := FRange.GetPtr();
    okRecord: Result := @FRecord.FData;
    else Result := nil;
  end;
end;

class operator TTopazObjectData.:=(a: TTopazObjectData): Byte;
begin
  case a.Kind of
    okInstance: Result := {%H-}Byte(Pointer(a.FInstance));
    okCallable: Result := {%H-}Byte(Pointer(a.FCallable));
    okPointer: Result := {%H-}Byte(a.FPointer.Data);
    okByte: Result := a.FByte;
    okShortInt: Result := a.FShortInt;
    okSmallInt: Result := a.FSmallInt;
    okWord: Result := a.FWord;
    okLongInt: Result := a.FLongInt;
    okLongWord: Result := a.FLongWord;
    okInt64: Result := a.FInt64;
    okQWord: Result := a.FQWord;
    okSingle: Result := Trunc(a.FSingle);
    okDouble: Result := Trunc(a.FDouble);
    okCurrency: Result := Trunc(a.FCurrency);
    okBoolean: Result := Byte(a.FBoolean);
    okChar: Result := Ord(a.FChar);
    okWideChar: Result := Ord(a.FWideChar);
    okEnum: Result := a.FEnumValue;
    okRange: Result := Int64(a.FRange);
    else Result := 0;
  end;
end;

class operator TTopazObjectData.:=(a: TTopazObjectData): ShortInt;
begin
  case a.Kind of
    okInstance: Result := {%H-}ShortInt(Pointer(a.FInstance));
    okCallable: Result := {%H-}ShortInt(Pointer(a.FCallable));
    okPointer: Result := {%H-}ShortInt(a.FPointer.Data);
    okByte: Result := a.FByte;
    okShortInt: Result := a.FShortInt;
    okSmallInt: Result := a.FSmallInt;
    okWord: Result := a.FWord;
    okLongInt: Result := a.FLongInt;
    okLongWord: Result := a.FLongWord;
    okInt64: Result := a.FInt64;
    okQWord: Result := a.FQWord;
    okSingle: Result := Trunc(a.FSingle);
    okDouble: Result := Trunc(a.FDouble);
    okCurrency: Result := Trunc(a.FCurrency);
    okBoolean: Result := ShortInt(a.FBoolean);
    okChar: Result := Ord(a.FChar);
    okWideChar: Result := Ord(a.FWideChar);
    okEnum: Result := a.FEnumValue;
    okRange: Result := Int64(a.FRange);
    else Result := 0;
  end;
end;

class operator TTopazObjectData.:=(a: TTopazObjectData): SmallInt;
begin
  case a.Kind of
    okInstance: Result := {%H-}SmallInt(Pointer(a.FInstance));
    okCallable: Result := {%H-}SmallInt(Pointer(a.FCallable));
    okPointer: Result := {%H-}SmallInt(a.FPointer.Data);
    okByte: Result := a.FByte;
    okShortInt: Result := a.FShortInt;
    okSmallInt: Result := a.FSmallInt;
    okWord: Result := a.FWord;
    okLongInt: Result := a.FLongInt;
    okLongWord: Result := a.FLongWord;
    okInt64: Result := a.FInt64;
    okQWord: Result := a.FQWord;
    okSingle: Result := Trunc(a.FSingle);
    okDouble: Result := Trunc(a.FDouble);
    okCurrency: Result := Trunc(a.FCurrency);
    okBoolean: Result := SmallInt(a.FBoolean);
    okChar: Result := Ord(a.FChar);
    okWideChar: Result := Ord(a.FWideChar);
    okEnum: Result := a.FEnumValue;
    okRange: Result := Int64(a.FRange);
    else Result := 0;
  end;
end;

class operator TTopazObjectData.:=(a: TTopazObjectData): Word;
begin
  case a.Kind of
    okInstance: Result := {%H-}Word(Pointer(a.FInstance));
    okCallable: Result := {%H-}Word(Pointer(a.FCallable));
    okPointer: Result := {%H-}Word(a.FPointer.Data);
    okByte: Result := a.FByte;
    okShortInt: Result := a.FShortInt;
    okSmallInt: Result := a.FSmallInt;
    okWord: Result := a.FWord;
    okLongInt: Result := a.FLongInt;
    okLongWord: Result := a.FLongWord;
    okInt64: Result := a.FInt64;
    okQWord: Result := a.FQWord;
    okSingle: Result := Trunc(a.FSingle);
    okDouble: Result := Trunc(a.FDouble);
    okCurrency: Result := Trunc(a.FCurrency);
    okBoolean: Result := Word(a.FBoolean);
    okChar: Result := Ord(a.FChar);
    okWideChar: Result := Ord(a.FWideChar);
    okEnum: Result := a.FEnumValue;
    okRange: Result := Int64(a.FRange);
    else Result := 0;
  end;
end;

class operator TTopazObjectData.:=(a: TTopazObjectData): LongInt;
begin
  case a.Kind of
    okInstance: Result := {%H-}LongInt(Pointer(a.FInstance));
    okCallable: Result := {%H-}LongInt(Pointer(a.FCallable));
    okPointer: Result := {%H-}LongInt(a.FPointer.Data);
    okByte: Result := a.FByte;
    okShortInt: Result := a.FShortInt;
    okSmallInt: Result := a.FSmallInt;
    okWord: Result := a.FWord;
    okLongInt: Result := a.FLongInt;
    okLongWord: Result := a.FLongWord;
    okInt64: Result := a.FInt64;
    okQWord: Result := a.FQWord;
    okSingle: Result := Trunc(a.FSingle);
    okDouble: Result := Trunc(a.FDouble);
    okCurrency: Result := Trunc(a.FCurrency);
    okBoolean: Result := LongInt(a.FBoolean);
    okChar: Result := Ord(a.FChar);
    okWideChar: Result := Ord(a.FWideChar);
    okEnum: Result := a.FEnumValue;
    okRange: Result := Int64(a.FRange);
    else Result := 0;
  end;
end;

class operator TTopazObjectData.:=(a: TTopazObjectData): LongWord;
begin
  case a.Kind of
    okInstance: Result := {%H-}LongWord(Pointer(a.FInstance));
    okCallable: Result := {%H-}LongWord(Pointer(a.FCallable));
    okPointer: Result := {%H-}LongWord(a.FPointer.Data);
    okByte: Result := a.FByte;
    okShortInt: Result := a.FShortInt;
    okSmallInt: Result := a.FSmallInt;
    okWord: Result := a.FWord;
    okLongInt: Result := a.FLongInt;
    okLongWord: Result := a.FLongWord;
    okInt64: Result := a.FInt64;
    okQWord: Result := a.FQWord;
    okSingle: Result := Trunc(a.FSingle);
    okDouble: Result := Trunc(a.FDouble);
    okCurrency: Result := Trunc(a.FCurrency);
    okBoolean: Result := LongWord(a.FBoolean);
    okChar: Result := Ord(a.FChar);
    okWideChar: Result := Ord(a.FWideChar);
    okEnum: Result := a.FEnumValue;
    okRange: Result := Int64(a.FRange);
    else Result := 0;
  end;
end;

class operator TTopazObjectData.:=(a: TTopazObjectData): Int64;
begin
  case a.Kind of
    okInstance: Result := {%H-}Int64(Pointer(a.FInstance));
    okCallable: Result := {%H-}Int64(Pointer(a.FCallable));
    okPointer: Result := {%H-}Int64(a.FPointer);
    okByte: Result := a.FByte;
    okShortInt: Result := a.FShortInt;
    okSmallInt: Result := a.FSmallInt;
    okWord: Result := a.FWord;
    okLongInt: Result := a.FLongInt;
    okLongWord: Result := a.FLongWord;
    okInt64: Result := a.FInt64;
    okQWord: Result := a.FQWord;
    okSingle: Result := Trunc(a.FSingle);
    okDouble: Result := Trunc(a.FDouble);
    okCurrency: Result := Trunc(a.FCurrency);
    okBoolean: Result := Int64(a.FBoolean);
    okChar: Result := Ord(a.FChar);
    okWideChar: Result := Ord(a.FWideChar);
    okEnum: Result := a.FEnumValue;
    okRange: Result := Int64(a.FRange);
    else Result := 0;
  end;
end;

class operator TTopazObjectData.:=(a: TTopazObjectData): QWord;
begin
  case a.Kind of
    okInstance: Result := {%H-}QWord(Pointer(a.FInstance));
    okCallable: Result := {%H-}QWord(Pointer(a.FCallable));
    okPointer: Result := {%H-}QWord(a.FPointer);
    okByte: Result := a.FByte;
    okShortInt: Result := a.FShortInt;
    okSmallInt: Result := a.FSmallInt;
    okWord: Result := a.FWord;
    okLongInt: Result := a.FLongInt;
    okLongWord: Result := a.FLongWord;
    okInt64: Result := a.FInt64;
    okQWord: Result := a.FQWord;
    okSingle: Result := Trunc(a.FSingle);
    okDouble: Result := Trunc(a.FDouble);
    okCurrency: Result := Trunc(a.FCurrency);
    okBoolean: Result := QWord(a.FBoolean);
    okChar: Result := Ord(a.FChar);
    okWideChar: Result := Ord(a.FWideChar);
    okEnum: Result := a.FEnumValue;
    okRange: Result := Int64(a.FRange);
    else Result := 0;
  end;
end;

class operator TTopazObjectData.:=(a: TTopazObjectData): Single;
begin
  case a.Kind of
    okInstance: Result := {%H-}QWord(Pointer(a.FInstance));
    okCallable: Result := {%H-}QWord(Pointer(a.FCallable));
    okPointer: Result := {%H-}QWord(a.FPointer);
    okByte: Result := a.FByte;
    okShortInt: Result := a.FShortInt;
    okSmallInt: Result := a.FSmallInt;
    okWord: Result := a.FWord;
    okLongInt: Result := a.FLongInt;
    okLongWord: Result := a.FLongWord;
    okInt64: Result := a.FInt64;
    okQWord: Result := a.FQWord;
    okSingle: Result := a.FSingle;
    okDouble: Result := a.FDouble;
    okCurrency: Result := a.FCurrency;
    okBoolean: Result := QWord(a.FBoolean);
    okChar: Result := Ord(a.FChar);
    okWideChar: Result := Ord(a.FWideChar);
    okEnum: Result := a.FEnumValue;
    okRange: Result := Double(a.FRange);
    else Result := 0;
  end;
end;

class operator TTopazObjectData.:=(a: TTopazObjectData): Double;
begin
  case a.Kind of
    okInstance: Result := {%H-}QWord(Pointer(a.FInstance));
    okCallable: Result := {%H-}QWord(Pointer(a.FCallable));
    okPointer: Result := {%H-}QWord(a.FPointer);
    okByte: Result := a.FByte;
    okShortInt: Result := a.FShortInt;
    okSmallInt: Result := a.FSmallInt;
    okWord: Result := a.FWord;
    okLongInt: Result := a.FLongInt;
    okLongWord: Result := a.FLongWord;
    okInt64: Result := a.FInt64;
    okQWord: Result := a.FQWord;
    okSingle: Result := a.FSingle;
    okDouble: Result := a.FDouble;
    okCurrency: Result := a.FCurrency;
    okBoolean: Result := QWord(a.FBoolean);
    okChar: Result := Ord(a.FChar);
    okWideChar: Result := Ord(a.FWideChar);
    okEnum: Result := a.FEnumValue;
    okRange: Result := Double(a.FRange);
    else Result := 0;
  end;
end;

class operator TTopazObjectData.:=(a: TTopazObjectData): Currency;
begin
  case a.Kind of
    okInstance: Result := {%H-}QWord(Pointer(a.FInstance));
    okCallable: Result := {%H-}QWord(Pointer(a.FCallable));
    okPointer: Result := {%H-}QWord(a.FPointer);
    okByte: Result := a.FByte;
    okShortInt: Result := a.FShortInt;
    okSmallInt: Result := a.FSmallInt;
    okWord: Result := a.FWord;
    okLongInt: Result := a.FLongInt;
    okLongWord: Result := a.FLongWord;
    okInt64: Result := a.FInt64;
    okQWord: Result := a.FQWord;
    okSingle: Result := a.FSingle;
    okDouble: Result := a.FDouble;
    okCurrency: Result := a.FCurrency;
    okBoolean: Result := QWord(a.FBoolean);
    okChar: Result := Ord(a.FChar);
    okWideChar: Result := Ord(a.FWideChar);
    okEnum: Result := a.FEnumValue;
    okRange: Result := Double(a.FRange);
    else Result := 0;
  end;
end;

class operator TTopazObjectData.:=(a: TTopazObjectData): Boolean;
begin
  case a.Kind of
    okInstance: Result := a.FInstance <> nil;
    okCallable: Result := a.FCallable <> nil;
    okPointer: Result := a.FPointer <> nil;
    okByte: Result := a.FByte <> 0;
    okShortInt: Result := a.FShortInt <> 0;
    okSmallInt: Result := a.FSmallInt <> 0;
    okWord: Result := a.FWord <> 0;
    okLongInt: Result := a.FLongInt <> 0;
    okLongWord: Result := a.FLongWord <> 0;
    okInt64: Result := a.FInt64 <> 0;
    okQWord: Result := a.FQWord <> 0;
    okSingle: Result := a.FSingle <> 0;
    okDouble: Result := a.FDouble <> 0;
    okCurrency: Result := a.FCurrency <> 0;
    okBoolean: Result := a.FBoolean;
    okChar: Result := a.FChar <> #0;
    okWideChar: Result := a.FWideChar <> #0;
    okEnum: Result := a.FEnumValue <> 0;
    okRange: Result := Int64(a.FRange) <> 0;
    else Result := false;
  end;
end;

class operator TTopazObjectData.:=(a: TTopazObjectData): Char;
begin
  case a.Kind of
    okByte: Result := Char(a.FByte);
    okShortInt: Result := Char(a.FShortInt);
    okSmallInt: Result := Char(a.FSmallInt);
    okWord: Result := Char(a.FWord);
    okLongInt: Result := Char(a.FLongInt);
    okLongWord: Result := Char(a.FLongWord);
    okInt64: Result := Char(a.FInt64);
    okQWord: Result := Char(a.FQWord);
    okSingle: Result := Char(Trunc(a.FSingle));
    okDouble: Result := Char(Trunc(a.FDouble));
    okCurrency: Result := Char(Trunc(a.FCurrency));
    okBoolean: Result := Char(Ord(a.FBoolean));
    okChar: Result := a.FChar;
    okWideChar: Result := a.FWideChar;
    okAnsiString: Result := TopazCharAt(a.FAnsiString{%H-}, 1);
    okWideString: Result := TopazCharAt(a.FWideString, 1);
    okRawByteString: Result := TopazCharAt(a.FRawByteString{%H-}, 1);
    okUnicodeString: Result := TopazCharAt(a.FUnicodeString, 1);
    okPChar: Result := TopazCharAt(a.FPChar, 1);
    okPWideChar: Result := TopazCharAt(a.FPWideChar, 1);
    okEnum: Result := Char(a.FEnumValue);
    okRange: Result := WideChar(a.FRange);
    else Result := #0;
  end;
end;

class operator TTopazObjectData.:=(a: TTopazObjectData): WideChar;
begin
  case a.Kind of
    okByte: Result := WideChar(a.FByte);
    okShortInt: Result := WideChar(a.FShortInt);
    okSmallInt: Result := WideChar(a.FSmallInt);
    okWord: Result := WideChar(a.FWord);
    okLongInt: Result := WideChar(a.FLongInt);
    okLongWord: Result := WideChar(a.FLongWord);
    okInt64: Result := WideChar(a.FInt64);
    okQWord: Result := WideChar(a.FQWord);
    okSingle: Result := WideChar(Trunc(a.FSingle));
    okDouble: Result := WideChar(Trunc(a.FDouble));
    okCurrency: Result := WideChar(Trunc(a.FCurrency));
    okBoolean: Result := WideChar(Ord(a.FBoolean));
    okChar: Result := a.FChar;
    okWideChar: Result := a.FWideChar;
    okAnsiString: Result := TopazCharAt(a.FAnsiString{%H-}, 1);
    okWideString: Result := TopazCharAt(a.FWideString, 1);
    okRawByteString: Result := TopazCharAt(a.FRawByteString{%H-}, 1);
    okUnicodeString: Result := TopazCharAt(a.FUnicodeString, 1);
    okPChar: Result := TopazCharAt(a.FPChar, 1);
    okPWideChar: Result := TopazCharAt(a.FPWideChar, 1);
    okEnum: Result := WideChar(a.FEnumValue);
    okRange: Result := WideChar(a.FRange);
    else Result := #0;
  end;
end;

class operator TTopazObjectData.:=(a: TTopazObjectData): AnsiString;
begin
  case a.Kind of
    okChar: Result := a.FChar;
    okWideChar: Result := a{%H-}.FWideChar;
    okAnsiString: Result := a.FAnsiString;
    okWideString: Result := a{%H-}.FWideString;
    okRawByteString: Result := a.FRawByteString;
    okUnicodeString: Result := a{%H-}.FUnicodeString;
    okPChar: Result := a.FPChar;
    okPWideChar: Result := a.FPWideChar;
    okEnum: Result := AnsiString(a.FType.Name + '.' + a.FType.PartEnum.Get(a.FEnumValue).Name);
    okRange: Result := {%H-}WideString(a.FRange){%H-};
    else Result := '';
  end;
end;

class operator TTopazObjectData.:=(a: TTopazObjectData): WideString;
begin
  case a.Kind of
    okChar: Result := a{%H-}.FChar;
    okWideChar: Result := a.FWideChar;
    okAnsiString: Result := a{%H-}.FAnsiString;
    okWideString: Result := a.FWideString;
    okRawByteString: Result := a{%H-}.FRawByteString;
    okUnicodeString: Result := a.FUnicodeString;
    okPChar: Result := a.FPChar;
    okPWideChar: Result := a.FPWideChar;
    okEnum: Result := WideString(a.FType.Name + '.' + a.FType.PartEnum.Get(a.FEnumValue).Name);
    okRange: Result := WideString(a.FRange);
    else Result := '';
  end;
end;

class operator TTopazObjectData.:=(a: TTopazObjectData): RawByteString;
begin
  case a.Kind of
    okChar: Result := a.FChar;
    okWideChar: Result := a{%H-}.FWideChar;
    okAnsiString: Result := a.FAnsiString;
    okWideString: Result := a{%H-}.FWideString;
    okRawByteString: Result := a.FRawByteString;
    okUnicodeString: Result := a{%H-}.FUnicodeString;
    okPChar: Result := a.FPChar;
    okPWideChar: Result := a.FPWideChar;
    okEnum: Result := UTF8Encode(a.FType.Name + '.' + a.FType.PartEnum.Get(a.FEnumValue).Name);
    okRange: Result := {%H-}WideString(a.FRange){%H-};
    else Result := '';
  end;
end;

class operator TTopazObjectData.:=(a: TTopazObjectData): UnicodeString;
begin
  case a.Kind of
    okChar: Result := a{%H-}.FChar;
    okWideChar: Result := a.FWideChar;
    okAnsiString: Result := a{%H-}.FAnsiString;
    okWideString: Result := a.FWideString;
    okRawByteString: Result := a{%H-}.FRawByteString;
    okUnicodeString: Result := a.FUnicodeString;
    okPChar: Result := a.FPChar;
    okPWideChar: Result := a.FPWideChar;
    okEnum: Result := UnicodeString(a.FType.Name + '.' + a.FType.PartEnum.Get(a.FEnumValue).Name);
    okRange: Result := WideString(a.FRange);
    else Result := '';
  end;
end;

class operator TTopazObjectData.:=(a: TTopazObjectData): PChar;
var
  res: PChar = '';
begin
  case a.Kind of
    okChar: begin
      res := PChar(String(a.FChar + ''));
      Result := strnew(res);
    end;
    okWideChar: begin
      res := PChar(String(a.FWideChar + ''));
      Result := strnew(res);
    end;
    okAnsiString: begin
      res := PChar(a.FAnsiString);
      Result := strnew(res);
    end;
    okWideString: begin
      res := PChar(String(a.FWideString));
      Result := strnew(res);
    end;
    okRawByteString: begin
      res := PChar(String(a.FRawByteString));
      Result := strnew(res);
    end;
    okUnicodeString: begin
      res := PChar(String(a.FUnicodeString));
      Result := strnew(res);
    end;
    okPChar: Result := strnew(a.FPChar);
    okPWideChar: Result := strnew(PChar(AnsiString(WideString(a.FPWideChar))));
    okEnum: begin
      res := PChar(String(a.FType.Name + '.' + a.FType.PartEnum.Get(a.FEnumValue).Name));
      Result := strnew(res);
    end;
    okRange: Result := strnew(PChar(String(WideString(a.FRange))));
    else Result := strnew(res);
  end;
end;

class operator TTopazObjectData.:=(a: TTopazObjectData): PWideChar;
var
  res: PWideChar = '';
  pom: UnicodeString;
begin
  case a.Kind of
    okChar: begin
      res := PWideChar(WideString(a.FChar + ''));
      Result := strnew(res);
    end;
    okWideChar: begin
      res := PWideChar(WideString(a.FWideChar + ''));
      Result := strnew(res);
    end;
    okAnsiString: begin
      res := PWideChar(WideString(a.FAnsiString));
      Result := strnew(res);
    end;
    okWideString: begin
      res := PWideChar(a.FWideString);
      Result := strnew(res);
    end;
    okRawByteString: begin
      res := PWideChar(WideString(a.FRawByteString));
      Result := strnew(res);
    end;
    okUnicodeString: begin
      res := PWideChar(WideString(a.FUnicodeString));
      Result := strnew(res);
    end;
    okPChar: Result := strnew(PWideChar(WideString(AnsiString(a.FPChar))));
    okPWideChar: Result := strnew(a.FPWideChar);
    okEnum: begin
      res := PWideChar(WideString(a.FType.Name + '.' + a.FType.PartEnum.Get(a.FEnumValue).Name));
      Result := strnew(res);
    end;
    okRange: Result := strnew(PWideChar(WideString(a.FRange)));
    else Result := strnew(res);
  end;
end;

{ TTopazObject }

function TTopazObject.ManageOp(const AOperator: TTopazSourceString;
  const AObject: TTopazObject; var AResult: TTopazObject): Boolean;
var
  c: TTopazCallable;
begin
  Result := IsInstance;

  if Result then begin
    c := FData.FInstance.FClassType.FindOperator(TopazUpperCase(AOperator), [FTypeDef, AObject.FTypeDef], [false, false], FTypeDef, FInterpreter, nil);
    if Assigned(c) then
      AResult := c.Invoke(FInterpreter, nil, [self, AObject], [false, false], [], [])
    else
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, WideFormat(TOPAZ_RS_RUNTIME_BINARY_OPERATOR, [FTypeDef.Name, TopazLowerCase(AOperator), AObject.FTypeDef.Name]), TOPAZ_RUNTIME_OPERATOR_NOT_OVERLOADED, FInterpreter);
  end;
end;

function TTopazObject.ManageOpEx(const AOperator: TTopazSourceString;
  const AObject: TTopazObject; var AResult: TTopazObject): Boolean;
var
  obj1, obj2: TTopazObject;
  nis_res: Boolean = false;
  c: TTopazCallable;
begin
  Result := IsInstance;

  if Result then begin
    c := FData.FInstance.FClassType.FindOperator(TopazUpperCase(AOperator), [FTypeDef, AObject.FTypeDef], [false, false], FTypeDef, FInterpreter, nil);
    if Assigned(c) then
      AResult := c.Invoke(FInterpreter, nil, [self, AObject], [false, false], [], [])
    else begin
      c := FData.FInstance.FClassType.FindOperator(TopazUpperCase(AOperator), [AObject.FTypeDef, FTypeDef], [false, false], FTypeDef, FInterpreter, nil);
      if Assigned(c) then
        AResult := c.Invoke(FInterpreter, nil, [AObject, self], [false, false], [], [])
      else nis_res := true;
    end;
  end;

  if Result then exit;

  case TopazUpperCase(AOperator) of
    '=': begin
      //if ManageOp();
    end;
  end;
end;

class function TTopazObject.NilObject: TTopazObject;
begin
  Result := FNil;
end;

class function TTopazObject.NilPointer: TTopazNativePointer;
begin
  Result := FNilPtr;
end;

constructor TTopazObject.Create;
begin
  Create(NilPointer);
  FValidMark := TOPAZ_VALID_MARK;

  FTypeDef := TTopazTypeDefinitions.Defaults['POINTER'];
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const AInstance: TTopazClassInstance;
  const AFreeInstance: Boolean; const ATypeDef: TTopazTypeDefinition);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := ATypeDef;
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  FData.Kind := okInstance;
  FData.FInstance := AInstance;
  FData.FFreeInstance := AFreeInstance;
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const ACallable: TTopazCallable;
  const AStandalone: Boolean);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := TTopazTypeDefinitions.Defaults['DELEGATE'];
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  FData.Kind := okCallable;
  FData.FCallable := ACallable;
  FData.FStandalone := AStandalone;
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const APointer: TTopazNativePointer);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := TTopazTypeDefinitions.Defaults['POINTER'];
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  FData.Kind := okPointer;
  FData.FPointer := APointer;
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const AByte: Byte);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := TTopazTypeDefinitions.Defaults['TINYNATURAL'];
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  FData.Kind := okByte;
  FData.FByte := AByte;
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const AShortInt: ShortInt);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := TTopazTypeDefinitions.Defaults['TINYINTEGER'];
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  FData.Kind := okShortInt;
  FData.FShortInt := AShortInt;
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const ASmallInt: SmallInt);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := TTopazTypeDefinitions.Defaults['SMALLINTEGER'];
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  FData.Kind := okSmallInt;
  FData.FSmallInt := ASmallInt;
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const AWord: Word);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := TTopazTypeDefinitions.Defaults['SMALLNATURAL'];
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  FData.Kind := okWord;
  FData.FWord := AWord;
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const ALongInt: LongInt);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := TTopazTypeDefinitions.Defaults['INTEGER'];
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  FData.Kind := okLongInt;
  FData.FLongInt := ALongInt;
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const ALongWord: LongWord);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := TTopazTypeDefinitions.Defaults['NATURAL'];
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  FData.Kind := okLongWord;
  FData.FLongWord := ALongWord;
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const AInt64: Int64; const AIsEnum: Boolean;
  const ATypeDef: TTopazTypeDefinition);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := ATypeDef;
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  if AIsEnum then begin
    FData.Kind := okEnum;
    FData.FEnumValue := AInt64;
  end else begin
    FTypeDef := TTopazTypeDefinitions.Defaults['LONGINTEGER'];
    FData.Kind := okInt64;
    FData.FInt64 := AInt64;
  end;
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const AQWord: QWord);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := TTopazTypeDefinitions.Defaults['LONGNATURAL'];
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  FData.Kind := okQWord;
  FData.FQWord := AQWord;
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const ASingle: Single);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := TTopazTypeDefinitions.Defaults['SINGLE'];
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  FData.Kind := okSingle;
  FData.FSingle := ASingle;
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const ADouble: Double);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := TTopazTypeDefinitions.Defaults['DOUBLE'];
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  FData.Kind := okDouble;
  FData.FDouble := ADouble;
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const ACurrency: Currency);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := TTopazTypeDefinitions.Defaults['CURRENCY'];
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  FData.Kind := okCurrency;
  FData.FCurrency := ACurrency;
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const ABoolean: Boolean);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := TTopazTypeDefinitions.Defaults['BOOLEAN'];
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  FData.Kind := okBoolean;
  FData.FBoolean := ABoolean;
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const AChar: Char);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := TTopazTypeDefinitions.Defaults['CHAR'];
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  FData.Kind := okChar;
  FData.FChar := AChar;
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const AWideChar: WideChar);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := TTopazTypeDefinitions.Defaults['WIDECHAR'];
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  FData.Kind := okWideChar;
  FData.FWideChar := AWideChar;
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const AAnsiString: AnsiString);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := TTopazTypeDefinitions.Defaults['ANSISTRING'];
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  FData.Kind := okAnsiString;
  FData.FAnsiString := AAnsiString;
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const AWideString: WideString);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := TTopazTypeDefinitions.Defaults['WIDESTRING'];
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  FData.Kind := okWideString;
  FData.FWideString := AWideString;
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const ARawByteString: RawByteString);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := TTopazTypeDefinitions.Defaults['RAWBYTESTRING'];
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  FData.Kind := okRawByteString;
  FData.FRawByteString := ARawByteString;
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const AUnicodeString: UnicodeString);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := TTopazTypeDefinitions.Defaults['UNICODESTRING'];
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  FData.Kind := okUnicodeString;
  FData.FUnicodeString := AUnicodeString;
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const APChar: PChar);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := TTopazTypeDefinitions.Defaults['CSTRING'];
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  FData.Kind := okPChar;
  FData.FPChar := strnew(APChar);
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const APWideChar: PWideChar);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := TTopazTypeDefinitions.Defaults['CWIDESTRING'];
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  FData.Kind := okPWideChar;
  FData.FPWideChar := strnew(APWideChar);
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const AMetaClass: TTopazClass);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := nil;
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  FData.Kind := okMetaClass;
  FData.FMetaClass := AMetaClass; // nie zwalniamy pamięci w destruktorze dla zadeklarowanego wcześniej typu, bo jest zwalniana w definicji
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const AArray: TTopazNativeArray);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := nil;
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  FData.Kind := okArray;
  FData.FArray := AArray;
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const ARange: TTopazNativeRangeValue);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := ARange.FType;
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  FData.Kind := okRange;
  FData.FRange := ARange;
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const ARecord: TTopazNativeRecord);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;

  if ARecord.Custom then begin
    FTypeDef := ARecord.Typ.Clone;
    FCustomDef := true;
  end else begin
    FTypeDef := ARecord.Typ;
    FCustomDef := false;
  end;

  FData := Default(TTopazObjectData);
  FData.Kind := okRecord;
  FData.FRecord := ARecord;
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.Create(const AType: TTopazTypeDefinition;
  const AIsCustom: Boolean);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := AType;
  FCustomDef := AIsCustom;

  FData := Default(TTopazObjectData);
  FData.Kind := okType;
  FData.FType := FTypeDef;
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

constructor TTopazObject.CreateHolder(const AHolder: TObject;
  const AFree: Boolean);
begin
  inherited Create;
  FValidMark := TOPAZ_VALID_MARK;

  FRefCount := 1;
  FSetCount := 0;
  FTypeDef := TTopazTypeDefinitions.Defaults['POINTER'];
  FCustomDef := false;

  FData := Default(TTopazObjectData);
  FData.Kind := okNone;
  FData.FHolder := AHolder;
  FData.FFreeHolder := AFree;
  FIsVar := false;
  FVarPtr := nil;
  FIsLiteral := false;
end;

destructor TTopazObject.Destroy;
begin
  if FValidMark = TOPAZ_VALID_MARK then begin
    if Assigned(FData.FInstance) and (FData.Kind = okInstance) and FData.FFreeInstance then FData.FInstance.Free;
    if Assigned(FData.FCallable) and (FData.Kind = okCallable) and FData.FStandalone then FData.FCallable.Free;
    if Assigned(FTypeDef) and FCustomDef then FTypeDef.Free;
    if IsArray then Data.FArray.Finalize;
    if IsHolder and Assigned(FData.FHolder) and FData.FFreeHolder then FData.FHolder.Free;
    if FData.Kind = okPChar then StrDispose(FData.FPChar)
    else if FData.Kind = okPWideChar then StrDispose(FData.FPWideChar);
    if (FData.Kind = okPointer) and Assigned(FData.FPointer) and (FData.FPointer <> FNilPtr) then FData.FPointer.Free;
    if (FData.Kind = okRecord) and Assigned(FData.FRecord) then FData.FRecord.Free;
  end;

  inherited Destroy;
end;

procedure TTopazObject.IncRef;
begin
  InterlockedIncrement64(FRefCount);
end;

procedure TTopazObject.DecRef;
begin
  if InterLockedDecrement64(FRefCount) <= 0 then
    Free;
end;

procedure TTopazObject.IncSetRef;
begin
  if FRefCount < InterlockedIncrement64(FSetCount) then
    InterLockedExchange64(FRefCount, FSetCount);
end;

procedure TTopazObject.DecSetRef;
begin
  if InterlockedDecrement64(FSetCount) < 0 then
    InterLockedExchange64(FSetCount, 0);
end;

function TTopazObject.IsNil: Boolean;
begin
  Result := ((FData.Kind = okPointer) and (not Assigned(FData.FPointer) or (FData.FPointer.FSize < 1)))
    or ((FData.Kind = okInstance) and not Assigned(FData.FInstance))
    or ((FData.Kind = okCallable) and not Assigned(FData.FCallable));
end;

function TTopazObject.IsInstance: Boolean;
begin
  Result := FData.Kind = okInstance;
end;

function TTopazObject.IsCallable: Boolean;
begin
  Result := FData.Kind = okCallable;
end;

function TTopazObject.IsFloat: Boolean;
begin
  Result := FData.Kind in [okSingle, okDouble, okCurrency];
end;

function TTopazObject.IsInteger: Boolean;
begin
  Result := IsSignedInteger or IsUnsignedInteger;
end;

function TTopazObject.IsUnsignedInteger: Boolean;
begin
  Result := FData.Kind in [okByte, okWord, okLongWord, okQWord];
end;

function TTopazObject.IsSignedInteger: Boolean;
begin
  Result := FData.Kind in [okShortInt, okSmallInt, okLongInt, okInt64];
end;

function TTopazObject.IsRangeInteger: Boolean;
begin
  Result := (FData.Kind = okRange) and (FData.FRange.Kind = rvtInteger);
end;

function TTopazObject.IsRangeDouble: Boolean;
begin
  Result := (FData.Kind = okRange) and (FData.FRange.Kind = rvtDouble);
end;

function TTopazObject.IsRangeNumber: Boolean;
begin
  Result := IsRangeInteger or IsRangeDouble;
end;

function TTopazObject.IsNumber: Boolean;
begin
  Result := IsInteger or IsFloat;
end;

function TTopazObject.IsString: Boolean;
begin
  Result := FData.Kind in [okAnsiString, okWideString, okRawByteString,
    okUnicodeString, okPChar, okPWideChar];
end;

function TTopazObject.IsBoolean: Boolean;
begin
  Result := FData.Kind = okBoolean;
end;

function TTopazObject.IsChar: Boolean;
begin
  Result := FData.Kind in [okChar, okWideChar];
end;

function TTopazObject.IsCharOrString: Boolean;
begin
  Result := IsChar or IsString;
end;

function TTopazObject.IsPointer: Boolean;
begin
  Result := FData.Kind = okPointer;
end;

function TTopazObject.IsEnum: Boolean;
begin
  Result := FData.Kind = okEnum;
end;

function TTopazObject.IsRange: Boolean;
begin
  Result := FData.Kind = okRange;
end;

function TTopazObject.IsArray: Boolean;
begin
  Result := FData.Kind = okArray;
end;

function TTopazObject.IsMetaClass: Boolean;
begin
  Result := FData.Kind = okMetaClass;
end;

function TTopazObject.IsType: Boolean;
begin
  Result := FData.Kind = okType;
end;

function TTopazObject.IsHolder: Boolean;
begin
  Result := FData.Kind = okNone;
end;

function TTopazObject.DataType: TTopazObjectKind;
begin
  Result := FData.Kind;
end;

function TTopazObject.TypeName: TTopazSourceString;
begin
  case FData.Kind of
    okInstance: Result := FData.FInstance.FClassType.ClassName;
    okCallable: Result := 'DELEGATE';
    okPointer: Result := 'POINTER';
    okByte: Result := 'TINYNATURAL';
    okShortInt: Result := 'TINYINTEGER';
    okSmallInt: Result := 'SMALLINTEGER';
    okWord: Result := 'SMALLNATURAL';
    okLongInt: Result := 'INTEGER';
    okLongWord: Result := 'NATURAL';
    okInt64: Result := 'LONGINTEGER';
    okQWord: Result := 'LONGNATURAL';
    okSingle: Result := 'SINGLE';
    okDouble: Result := 'DOUBLE';
    okCurrency: Result := 'CURRENCY';
    okBoolean: Result := 'BOOLEAN';
    okChar: Result := 'CHAR';
    okWideChar: Result := 'WIDECHAR';
    okAnsiString: Result := 'ANSISTRING';
    okWideString: Result := 'WIDESTRING';
    okRawByteString: Result := 'RAWBYTESTRING';
    okUnicodeString: Result := 'UNICODESTRING';
    okPChar: Result := 'PCHAR';
    okPWideChar: Result := 'PWIDECHAR';
    okEnum: Result := 'ENUM';
    okRange: Result := 'RANGE';
    okArray: Result := 'ARRAY';
    okMetaClass: Result := FData.FMetaClass.Name;
    okType: Result := FData.FType.Name;
    else Result := 'INTERNAL';
  end;
end;

function TTopazObject.CreateTypeInfo: TTopazObject;
var
  rec: TTopazClassTTypeInfoRec;
  def: TTopazTypeDefinition;
begin
  Result := nil;

  if (IsInstance and (FData.FInstance.FClassType is TTopazClassTTypeInfo)) or not Assigned(FTypeDef) then
    raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_INVALID_TYPEINFO, TOPAZ_RUNTIME_INVALID_TYPEINFO, FInterpreter);

  rec := Default(TTopazClassTTypeInfoRec);
  rec.IsNative := IsNative;
  rec.TypeKind := Ord(FTypeDef.Kind);
  rec.ObjectKind := Ord(DataType);
  rec.Size := GetInstanceSize;
  rec.Name := FTypeDef.Name;
  rec.Attributes := FTypeDef.Attributes;
  rec.Attributes.AddRefs;
  rec.TypePtr := FTypeDef;

  def := TTopazTypeDefinition.CreateClass('TTYPEINFO', TTopazClassTTypeInfo.Create(rec));
  Result := TTopazObject.Create(TTopazClassInstance.Create(def.PartClass, FInterpreter));
  Result.SetTypeDefinition(def, true);
  Result.Interpreter := FInterpreter;
end;

function TTopazObject.GetAttributes: TTopazObject;
begin

end;

function TTopazObject.IsNative: Boolean;
begin
  case DataType of
    okByte..okPWideChar:
      Result := true;
    okInstance:
      if Assigned(FData.FInstance) then
        Result := FData.FInstance.FClassType.IsNative
      else if Assigned(FTypeDef) then
        Result := IsBuiltInType(FTypeDef.Name)
      else Result := false;
    okMetaClass:
      Result := FData.FMetaClass.IsNative;
    okType:
      Result := IsBuiltInType(FData.FType.Name);
    else if Assigned(FTypeDef) then
      Result := IsBuiltInType(FTypeDef.Name)
      else Result := false;
  end;
end;

function TTopazObject.GetInstanceSize: SizeInt;
begin
  case FData.Kind of
    okInstance, okCallable, okMetaClass, okType:
      Result := SizeOf(Pointer);
    okPointer:
      Result := SizeOf(FData.FPointer);
    okByte:
      Result := SizeOf(Byte);
    okShortInt:
      Result := SizeOf(ShortInt);
    okSmallInt:
      Result := SizeOf(SmallInt);
    okWord:
      Result := SizeOf(Word);
    okLongInt:
      Result := SizeOf(LongInt);
    okLongWord:
      Result := SizeOf(LongWord);
    okInt64:
      Result := SizeOf(Int64);
    okQWord:
      Result := SizeOf(QWord);
    okSingle:
      Result := SizeOf(Single);
    okDouble:
      Result := SizeOf(Double);
    okCurrency:
      Result := SizeOf(Currency);
    okBoolean:
      Result := SizeOf(Boolean);
    okChar:
      Result := SizeOf(Char);
    okWideChar:
      Result := SizeOf(WideChar);
    okAnsiString:
      Result := SizeOf(AnsiString);
    okWideString:
      Result := SizeOf(WideString);
    okRawByteString:
      Result := SizeOf(RawByteString);
    okUnicodeString:
      Result := SizeOf(UnicodeString);
    okPChar:
      Result := SizeOf(PChar);
    okPWideChar:
      Result := SizeOf(PWideChar);
    okEnum:
      Result := SizeOf(Int64);
    okRange:
      Result := SizeOf(FData.FRange);
    okArray:
      Result := SizeOf(FData.FArray);
    okRecord:
      Result := FData.FRecord.FDataSize;
    okNone:
      if Assigned(FData.FHolder) then
        Result := SizeOf(Pointer)
      else Result := 0;
    else Result := 0;
  end;
end;

function TTopazObject.CanIncAndDec: Boolean;
begin
  case DataType of
    okByte, okShortInt, okSmallInt, okWord, okLongInt, okLongWord,
    okInt64, okQWord, okChar, okWideChar, okSingle, okDouble, okCurrency: Result := true;
    okRange: Result := FData.FRange.Kind <> rvtString;
    else Result := false;
  end;
end;

function TTopazObject.Clone: TTopazObject;
begin
  Result := TTopazObject.Create;
  Result.FData := FData.Clone;
  Result.FInterpreter := FInterpreter;
  Result.SetTypeDefinition(FTypeDef, FCustomDef, false);
  FTypeDef.IncRef;
end;

function TTopazObject.IsConnected: Boolean;
begin
  Result := FSetCount > 0;
end;

function TTopazObject.IsSmaller(AObject: TTopazObject;
  const AParams: array of Pointer): Boolean;
var
  obj: TTopazObject;
  i: TTopazInterpreter;
begin
  Result := false;

  if Length(AParams) > 0 then begin
    i := TTopazInterpreter(AParams[0]);
    obj := TTopazObject(AParams[2]).Data.FCallable.Invoke(i, TThread(AParams[1]), [self, AObject], [false, false], [], []);
  end else
    obj := OpLess(AObject);

  try
    Result := obj.AsBoolean();
  finally
    obj.Free;
  end;
end;

function TTopazObject.OpPlus: TTopazObject;
var
  c: TTopazCallable;
begin
  if not (IsInteger or IsFloat or IsRange or IsInstance) then
    raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, WideFormat(TOPAZ_RS_RUNTIME_ILLEGAL_OPERATOR, [TypeName]), TOPAZ_RUNTIME_ILLEGAL_OPERATOR, FInterpreter);

  if IsInstance then begin
    c := FData.FInstance.FClassType.FindOperator('+', [FTypeDef], [false], FTypeDef, FInterpreter, nil);
    if Assigned(c) then
      Result := c.Invoke(FInterpreter, nil, [self], [false], [], [])
    else
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, WideFormat(TOPAZ_RS_RUNTIME_UNARY_OPERATOR, ['+', TypeName]), TOPAZ_RUNTIME_OPERATOR_NOT_OVERLOADED, FInterpreter);

    Result.Interpreter := FInterpreter;
    Result.SetTypeDefinition(FTypeDef, false);
  end else
    Result := self;
end;

function TTopazObject.OpMinus: TTopazObject;
var
  c: TTopazCallable;
begin
  if not (IsInteger or IsFloat or IsRange or IsInstance or IsEnum) then
    raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, WideFormat(TOPAZ_RS_RUNTIME_ILLEGAL_OPERATOR, [TypeName]), TOPAZ_RUNTIME_ILLEGAL_OPERATOR, FInterpreter);

  if IsInstance then begin
    c := FData.FInstance.FClassType.FindOperator('-', [FTypeDef], [false], FTypeDef, FInterpreter, nil);
    if Assigned(c) then
      Result := c.Invoke(FInterpreter, nil, [self], [false], [], [])
    else
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, WideFormat(TOPAZ_RS_RUNTIME_UNARY_OPERATOR, ['-', TypeName]), TOPAZ_RUNTIME_OPERATOR_NOT_OVERLOADED, FInterpreter);
  end else case DataType of
    okByte: Result := TTopazObject.Create(-FData.FByte);
    okShortInt: Result := TTopazObject.Create(-FData.FShortInt);
    okSmallInt: Result := TTopazObject.Create(-FData.FSmallInt);
    okWord: Result := TTopazObject.Create(-FData.FWord);
    okLongInt: Result := TTopazObject.Create(-FData.FLongInt);
    okLongWord: Result := TTopazObject.Create(-FData.FLongWord);
    okInt64: Result := TTopazObject.Create(-FData.FInt64);
    okQWord: Result := TTopazObject.Create(-FData.FQWord);
    okSingle: Result := TTopazObject.Create(-FData.FSingle);
    okDouble: Result := TTopazObject.Create(-FData.FDouble);
    okCurrency: Result := TTopazObject.Create(-FData.FCurrency);
    okEnum: Result := TTopazObject.Create(-FData.FEnumValue);
    okRange: Result := TTopazObject.Create(-FData.FRange);
  end;

  Result.Interpreter := FInterpreter;
  Result.SetTypeDefinition(FTypeDef, false);
end;

function TTopazObject.OpNot: TTopazObject;
var
  c: TTopazCallable;
begin
  if not (IsInteger or IsFloat or IsRange or IsInstance or IsEnum or IsBoolean) then
    raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, WideFormat(TOPAZ_RS_RUNTIME_ILLEGAL_OPERATOR, [TypeName]), TOPAZ_RUNTIME_ILLEGAL_OPERATOR, FInterpreter);

  if IsInstance then begin
    c := FData.FInstance.FClassType.FindOperator('NOT', [FTypeDef], [false], FTypeDef, FInterpreter, nil);
    if Assigned(c) then
      Result := c.Invoke(FInterpreter, nil, [self], [false], [], [])
    else
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, WideFormat(TOPAZ_RS_RUNTIME_UNARY_OPERATOR, ['not', TypeName]), TOPAZ_RUNTIME_OPERATOR_NOT_OVERLOADED, FInterpreter);
  end else case DataType of
    okByte: Result := TTopazObject.Create(not FData.FByte);
    okShortInt: Result := TTopazObject.Create(not FData.FShortInt);
    okSmallInt: Result := TTopazObject.Create(not FData.FSmallInt);
    okWord: Result := TTopazObject.Create(not FData.FWord);
    okLongInt: Result := TTopazObject.Create(not FData.FLongInt);
    okLongWord: Result := TTopazObject.Create(not FData.FLongWord);
    okInt64: Result := TTopazObject.Create(not FData.FInt64);
    okQWord: Result := TTopazObject.Create(not FData.FQWord);
    okSingle: Result := TTopazObject.Create(not FData.FSingle);
    okDouble: Result := TTopazObject.Create(not FData.FDouble);
    okCurrency: Result := TTopazObject.Create(not Double(FData.FCurrency));
    okEnum: Result := TTopazObject.Create(not FData.FEnumValue);
    okBoolean: Result := TTopazObject.Create(not FData.FBoolean);
  end;

  Result.Interpreter := FInterpreter;
  Result.SetTypeDefinition(FTypeDef, false);
end;
 {
function TTopazObject.OpAt: TTopazObject;
var
  p: PtrUInt = {%H-}PtrUInt(nil);
  d: QWord = 0;
  pk: TTopazObjectKind;
begin
  pk := DataType;

  case DataType of
    okInstance: if Assigned(FData.FInstance) then p := GetPointerCode(@FData.FInstance);
    okCallable: if Assigned(FData.FCallable) then p := GetPointerCode(@FData.FCallable);
    okPointer: if Assigned(FData.FPointer) then begin
      p := GetPointerCode(@FData.FPointer);
      //d := FData.FPtrDepth + 1;
      //pk := FData.FPtrKind;
    end;
    okByte: p := GetPointerCode(@FData.FByte);
    okShortInt: p := GetPointerCode(@FData.FShortInt);
    okSmallInt: p := GetPointerCode(@FData.FSmallInt);
    okWord: p := GetPointerCode(@FData.FWord);
    okLongInt: p := GetPointerCode(@FData.FLongInt);
    okLongWord: p := GetPointerCode(@FData.FLongWord);
    okInt64: p := GetPointerCode(@FData.FInt64);
    okQWord: p := GetPointerCode(@FData.FQWord);
    okSingle: p := GetPointerCode(@FData.FSingle);
    okDouble: p := GetPointerCode(@FData.FDouble);
    okCurrency: p := GetPointerCode(@FData.FCurrency);
    okBoolean: p := GetPointerCode(@FData.FBoolean);
    okChar: p := GetPointerCode(@FData.FChar);
    okWideChar: p := GetPointerCode(@FData.FWideChar);
    okAnsiString: p := GetPointerCode(@FData.FAnsiString);
    okWideString: p := GetPointerCode(@FData.FWideString);
    okRawByteString: p := GetPointerCode(@FData.FRawByteString);
    okUnicodeString: p := GetPointerCode(@FData.FUnicodeString);
    okPChar: if Length(FData.FPChar) > 0 then p := GetPointerCode(@FData.FPChar);
    okPWideChar: if Length(FData.FPWideChar) > 0 then p := GetPointerCode(@FData.FPWideChar);
    okArray: p := GetPointerCode(@FData.FArray);
    okEnum: p := GetPointerCode(@FData.FEnumValue);
    okMetaClass: p := GetPointerCode(@FData.FMetaClass);
  end;

  //Result := TTopazObject.Create({%H-}Pointer(p), pk, d);
  //Result.Interpreter := FInterpreter;
  //Result.SetTypeDefinition(TTopazTypeDefinition.CreatePointer('', FTypeDef, true), true);
end;    }

function TTopazObject.OpAdd(const AObject: TTopazObject): TTopazObject;
var
  obj: TTopazObject = nil;
  arr1, arr2, arr_res: TTopazNativeArray;
  i, x: SizeInt;
  r1, r2: TTopazNativeRangeValue;
  typ: TTopazTypeDefinition = nil;
  ctyp: Boolean = false;
begin
  Result := nil;

  if ManageOp('+', AObject, Result) then // nic
  else if IsNumber and AObject.IsNumber then begin
    if IsUnsignedInteger and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsUnsignedInteger + AObject.AsUnsignedInteger)
    else if IsUnsignedInteger and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsUnsignedInteger + AObject.AsSignedInteger)
    else if IsUnsignedInteger and AObject.IsFloat then
      Result := TTopazObject.Create(AsUnsignedInteger + AObject.AsFloat)
    else if IsSignedInteger and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsSignedInteger + AObject.AsSignedInteger)
    else if IsSignedInteger and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsSignedInteger + AObject.AsUnsignedInteger)
    else if IsSignedInteger and AObject.IsFloat then
      Result := TTopazObject.Create(AsSignedInteger + AObject.AsFloat)
    else if IsFloat and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsFloat + AObject.AsSignedInteger)
    else if IsFloat and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsFloat + AObject.AsUnsignedInteger)
    else
      Result := TTopazObject.Create(AsFloat + AObject.AsFloat);
  end else if IsBoolean or AObject.IsBoolean then begin
    Result := TTopazObject.Create(AsBoolean or AObject.AsBoolean);
  end else if IsEnum and AObject.IsEnum then begin
    if not TypeDefinition.IsCompatibile(AObject.TypeDefinition) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    x := FData.FEnumValue + AObject.FData.FEnumValue;
    if x > TypeDefinition.PartEnum.LastIndex then x := TypeDefinition.PartEnum.LastIndex;

    Result := TTopazObject.Create(x, true, TypeDefinition);
  end else if IsRange or AObject.IsRange then begin
    if IsRange and AObject.IsRange then begin
      r1 := FData.FRange;
      r2 := AObject.FData.FRange;
    end else if IsRange then begin
      obj := AObject;
      r1 := FData.FRange;
    end else begin
      obj := self;
      r1 := AObject.FData.FRange;
    end;

    if (Assigned(obj) and not r1.FType.IsCompatibile(obj.TypeDefinition)) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    if Assigned(obj) then begin
      case r1.Kind of
        rvtInteger:
          Result := TTopazObject.Create(r1.FIValue + obj.AsSignedInteger);
        rvtDouble:
          Result := TTopazObject.Create(r1.FDValue + obj.AsFloat);
        rvtChar:
          Result := TTopazObject.Create(r1.FCValue + obj.AsChar);
        rvtString:
          Result := TTopazObject.Create(r1.FSValue + obj.AsString);
      end;
    end else Result := TTopazObject.Create(r1 + r2);
  end else if IsCharOrString and AObject.IsCharOrString then begin
    Result := TTopazObject.Create(AsString + AObject.AsString);

    //if FCustomDef and Assigned(FTypeDef) then
    //  Result.SetTypeDefinition(FTypeDef.Clone, true)
    //else
    //  Result.SetTypeDefinition(FTypeDef, false);
  end else if IsArray or AObject.IsArray then begin
    if IsArray and AObject.IsArray then begin
      arr1 := Data.FArray;
      arr2 := AObject.Data.FArray;

      typ := TypeDefinition;
      if not typ.IsCompatibile(AObject.FTypeDef) then
        raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

      ctyp := FCustomDef;
    end else if IsArray then begin
      obj := AObject;
      arr1 := Data.FArray;

      typ := TypeDefinition;
      if not Data.FArray.DataKind.IsCompatibile(obj.FTypeDef) then
        raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

      ctyp := FCustomDef;
    end else begin
      obj := self;
      arr1 := AObject.Data.FArray;

      typ := AObject.TypeDefinition;
      if not AObject.Data.FArray.DataKind.IsCompatibile(Self.FTypeDef) then
        raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

      ctyp := AObject.FCustomDef;
    end;

    if (Assigned(obj) and not arr1.DataKind.IsCompatibile(obj.TypeDefinition)) or (not Assigned(obj) and not arr1.DataKind.IsCompatibile(arr2.DataKind)) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    arr_res.Init(arr1.DataKind);
    arr_res.DataKind.IncRef;
    for i := 0 to arr1.Size-1 do
      arr_res.Add(arr1[i], true);

    if Assigned(obj) then begin
      if not obj.TypeDefinition.IsStrictCompatibile(arr_res.DataKind) then
        obj := obj.OpCast(arr_res.DataKind);
      arr_res.Add(obj, true);
    end else begin
      for i := 0 to arr2.Size-1 do begin
        if not arr2[i].TypeDefinition.IsStrictCompatibile(arr_res.DataKind) then
          obj := arr2[i].OpCast(arr_res.DataKind)
        else
          obj := arr2[i];
        arr_res.Add(obj, true);
      end;
    end;

    Result := TTopazObject.Create(arr_res);
    if ctyp then typ := typ.Clone;
    Result.SetTypeDefinition(typ, ctyp);
  end else raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

  Result.Interpreter := FInterpreter;
end;

function TTopazObject.OpSub(const AObject: TTopazObject): TTopazObject;
var
  obj: TTopazObject = nil;
  r1, r2: TTopazNativeRangeValue;
  rev: Boolean = false;
  x: SizeInt;
begin
  Result := nil;

  if ManageOp('-', AObject, Result) then // nic
  else if IsNumber and AObject.IsNumber then begin
    if IsUnsignedInteger and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsUnsignedInteger - AObject.AsUnsignedInteger)
    else if IsUnsignedInteger and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsUnsignedInteger - AObject.AsSignedInteger)
    else if IsUnsignedInteger and AObject.IsFloat then
      Result := TTopazObject.Create(AsUnsignedInteger - AObject.AsFloat)
    else if IsSignedInteger and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsSignedInteger - AObject.AsSignedInteger)
    else if IsSignedInteger and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsSignedInteger - AObject.AsUnsignedInteger)
    else if IsSignedInteger and AObject.IsFloat then
      Result := TTopazObject.Create(AsSignedInteger - AObject.AsFloat)
    else if IsFloat and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsFloat - AObject.AsSignedInteger)
    else if IsFloat and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsFloat - AObject.AsUnsignedInteger)
    else
      Result := TTopazObject.Create(AsFloat - AObject.AsFloat);
  end else if IsBoolean or AObject.IsBoolean then begin
    Result := TTopazObject.Create(Boolean(math.ifthen(AsBoolean, 1, 0) - math.ifthen(AObject.AsBoolean, 1, 0)));
  end else if IsEnum and AObject.IsEnum then begin
    if not TypeDefinition.IsCompatibile(AObject.TypeDefinition) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    x := FData.FEnumValue - AObject.FData.FEnumValue;
    if x < 0 then x := 0;

    Result := TTopazObject.Create(x, true, TypeDefinition);
  end else if IsRange or AObject.IsRange then begin
    if IsRange and AObject.IsRange then begin
      r1 := FData.FRange;
      r2 := AObject.FData.FRange;
    end else if IsRange then begin
      obj := AObject;
      r1 := FData.FRange;
    end else begin
      obj := self;
      r1 := AObject.FData.FRange;
      rev := true;
    end;

    if (Assigned(obj) and not r1.FType.IsCompatibile(obj.TypeDefinition)) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    if Assigned(obj) then begin
      case r1.Kind of
        rvtInteger:
          if rev then
            Result := TTopazObject.Create(obj.AsSignedInteger - r1.FIValue)
          else
            Result := TTopazObject.Create(r1.FIValue - obj.AsSignedInteger);
        rvtDouble:
          if rev then
            Result := TTopazObject.Create(obj.AsFloat - r1.FDValue)
          else
            Result := TTopazObject.Create(r1.FDValue - obj.AsFloat);
        rvtChar:
          if rev then
            Result := TTopazObject.Create(WideChar(Ord(obj.AsChar) - Ord(r1.FCValue)))
          else
            Result := TTopazObject.Create(WideChar(Ord(r1.FCValue) - Ord(obj.AsChar)));
        rvtString:
          Result := TTopazObject.Create(WideString(''));
      end;
    end else Result := TTopazObject.Create(r1 - r2);
  end else raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

  Result.Interpreter := FInterpreter;
end;

function TTopazObject.OpMul(const AObject: TTopazObject): TTopazObject;
var
  obj: TTopazObject = nil;
  arr1, arr_res: TTopazNativeArray;
  i, x, j: SizeInt;
  r1, r2: TTopazNativeRangeValue;
  s, sx: UnicodeString;
  typ: TTopazTypeDefinition;
  ctyp: Boolean;
begin
  Result := nil;

  if ManageOp('*', AObject, Result) then // nic
  else if IsNumber and AObject.IsNumber then begin
    if IsUnsignedInteger and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsUnsignedInteger * AObject.AsUnsignedInteger)
    else if IsUnsignedInteger and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsUnsignedInteger * AObject.AsSignedInteger)
    else if IsUnsignedInteger and AObject.IsFloat then
      Result := TTopazObject.Create(AsUnsignedInteger * AObject.AsFloat)
    else if IsSignedInteger and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsSignedInteger * AObject.AsSignedInteger)
    else if IsSignedInteger and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsSignedInteger * AObject.AsUnsignedInteger)
    else if IsSignedInteger and AObject.IsFloat then
      Result := TTopazObject.Create(AsSignedInteger * AObject.AsFloat)
    else if IsFloat and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsFloat * AObject.AsSignedInteger)
    else if IsFloat and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsFloat * AObject.AsUnsignedInteger)
    else
      Result := TTopazObject.Create(AsFloat * AObject.AsFloat);
  end else if IsBoolean or AObject.IsBoolean then begin
    Result := TTopazObject.Create(AsBoolean and AObject.AsBoolean);
  end else if IsEnum and AObject.IsEnum then begin
    if not TypeDefinition.IsCompatibile(AObject.TypeDefinition) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    x := FData.FEnumValue * AObject.FData.FEnumValue;
    if x > TypeDefinition.PartEnum.LastIndex then
      x := TypeDefinition.PartEnum.LastIndex
    else if x < 0 then x := 0;

    Result := TTopazObject.Create(x, true, TypeDefinition);
  end else if IsRange or AObject.IsRange then begin
    if IsRange and AObject.IsRange then begin
      r1 := FData.FRange;
      r2 := AObject.FData.FRange;
    end else if IsRange then begin
      obj := AObject;
      r1 := FData.FRange;
    end else begin
      obj := self;
      r1 := AObject.FData.FRange;
    end;

    if Assigned(obj) and not (r1.FType.IsCompatibile(obj.TypeDefinition) or (obj.IsInteger and (r1.Kind in [rvtString, rvtChar])) or (obj.IsCharOrString and (r1.Kind = rvtInteger))) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    if Assigned(obj) then begin
      if obj.IsInteger and (r1.Kind in [rvtString, rvtChar]) then
        Result := TTopazObject.Create(obj.AsSignedInteger * r1.AsString)
      else if obj.IsCharOrString and (r1.Kind = rvtInteger) then
        Result := TTopazObject.Create(obj.AsString * r1.FIValue)
      else case r1.Kind of
        rvtInteger:
          Result := TTopazObject.Create(r1.FIValue * obj.AsSignedInteger);
        rvtDouble:
          Result := TTopazObject.Create(r1.FDValue * obj.AsFloat);
        rvtChar:
          Result := TTopazObject.Create(WideChar(Ord(r1.FCValue) * Ord(obj.AsChar)));
        rvtString:
          Result := TTopazObject.Create(WideString(''));
      end;
    end else Result := TTopazObject.Create(r1 * r2);
  end else if (IsCharOrString and AObject.IsInteger) or (IsInteger and AObject.IsCharOrString) then begin
    if IsCharOrString then begin
      sx := AsString;
      x := AObject.AsSignedInteger;
    end else begin
      sx := AObject.AsString;
      x := AsSignedInteger;
    end;

    s := '';
    if x > 0 then
      for i := 1 to x do s += sx;

    Result := TTopazObject.Create(s);
  end else if IsArray or AObject.IsArray then begin
    if IsArray then begin
      obj := AObject;
      arr1 := Data.FArray;
      typ := TypeDefinition;
      ctyp := FCustomDef;
    end else begin
      obj := self;
      arr1 := AObject.Data.FArray;
      typ := AObject.TypeDefinition;
      ctyp := AObject.FCustomDef;
    end;

    if not Assigned(obj) or (not obj.TypeDefinition.IsCompatibile(TTopazTypeDefinitions.Defaults['LONGINTEGER'])) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    arr_res.Init(arr1.DataKind);
    arr_res.DataKind.IncRef;
    x := obj.AsSignedInteger;
    for j := 0 to x-1 do
      for i := 0 to arr1.Size-1 do
        arr_res.Add(arr1[i], true);

    Result := TTopazObject.Create(arr_res);
    if ctyp then typ := typ.Clone;
    Result.SetTypeDefinition(typ, ctyp);
  end else raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

  Result.Interpreter := FInterpreter;
end;

function TTopazObject.OpIDiv(const AObject: TTopazObject): TTopazObject;
var
  obj: TTopazObject = nil;
  r1, r2: TTopazNativeRangeValue;
  rev: Boolean = false;
  x: SizeInt;
  val_u: QWord;
  val_l: Int64;
begin
  Result := nil;

  if ManageOp('div', AObject, Result) then // nic
  else if IsNumber and AObject.IsNumber then begin
    if IsUnsignedInteger and AObject.IsUnsignedInteger then
      val_u := (AsUnsignedInteger div AObject.AsUnsignedInteger)
    else if IsUnsignedInteger and AObject.IsSignedInteger then
      val_l := (AsUnsignedInteger div AObject.AsSignedInteger)
    else if IsUnsignedInteger and AObject.IsFloat then
      val_u := (AsUnsignedInteger div Trunc(AObject.AsFloat))
    else if IsSignedInteger and AObject.IsSignedInteger then
      val_l := (AsSignedInteger div AObject.AsSignedInteger)
    else if IsSignedInteger and AObject.IsUnsignedInteger then
      val_l := (AsSignedInteger div AObject.AsUnsignedInteger)
    else if IsSignedInteger and AObject.IsFloat then
      val_l := (AsSignedInteger div Trunc(AObject.AsFloat))
    else if IsFloat and AObject.IsSignedInteger then
      val_l := (Trunc(AsFloat) div AObject.AsSignedInteger)
    else if IsFloat and AObject.IsUnsignedInteger then
      val_u := (Trunc(AsFloat) div AObject.AsUnsignedInteger)
    else
      val_l := (Trunc(AsFloat) div Trunc(AObject.AsFloat));

    if IsSignedInteger or AObject.IsSignedInteger then
      Result := TTopazObject.Create(val_l)
    else
      Result := TTopazObject.Create(val_u);
  end else if IsEnum and AObject.IsEnum then begin
    if not TypeDefinition.IsCompatibile(AObject.TypeDefinition) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    x := FData.FEnumValue div AObject.FData.FEnumValue;
    if x < 0 then x := 0;

    Result := TTopazObject.Create(x, true, TypeDefinition);
  end else if IsRange or AObject.IsRange then begin
    if IsRange and AObject.IsRange then begin
      r1 := FData.FRange;
      r2 := AObject.FData.FRange;
    end else if IsRange then begin
      obj := AObject;
      r1 := FData.FRange;
    end else begin
      obj := self;
      r1 := AObject.FData.FRange;
      rev := true;
    end;

    if (Assigned(obj) and not r1.FType.IsCompatibile(obj.TypeDefinition)) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    if Assigned(obj) then begin
      case r1.Kind of
        rvtInteger: begin
          if rev then
            val_l := obj.AsSignedInteger div r1.FIValue
          else
            val_l := r1.FIValue div obj.AsSignedInteger;

          Result := TTopazObject.Create(val_l);
        end;
        rvtDouble: begin
          if rev then
            val_l := Trunc(obj.AsFloat) div Trunc(r1.FDValue)
          else
            val_l := Trunc(r1.FDValue) div Trunc(obj.AsFloat);

          Result := TTopazObject.Create(val_l);
        end;
        rvtChar: begin
          if rev then
            val_u := Ord(obj.AsChar) div Ord(r1.FCValue)
          else
            val_u := Ord(r1.FCValue) div Ord(obj.AsChar);

          Result := TTopazObject.Create(WideChar(val_u));
        end;
        rvtString:
          Result := TTopazObject.Create(WideString(''));
      end;
    end else begin
      r1 := r1 div r2;
      Result := TTopazObject.Create(r1);
    end;
  end else raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

  Result.Interpreter := FInterpreter;
end;

function TTopazObject.OpRDiv(const AObject: TTopazObject): TTopazObject;
var
  obj: TTopazObject = nil;
  r1, r2: TTopazNativeRangeValue;
  rev: Boolean = false;
  x: SizeInt;
  val: Double;
begin
  Result := nil;

  if ManageOp('/', AObject, Result) then // nic
  else if IsNumber and AObject.IsNumber then begin
    if IsUnsignedInteger and AObject.IsUnsignedInteger then
      val := (AsUnsignedInteger / AObject.AsUnsignedInteger)
    else if IsUnsignedInteger and AObject.IsSignedInteger then
      val := (AsUnsignedInteger / AObject.AsSignedInteger)
    else if IsUnsignedInteger and AObject.IsFloat then
      val := (AsUnsignedInteger / AObject.AsFloat)
    else if IsSignedInteger and AObject.IsSignedInteger then
      val := (AsSignedInteger / AObject.AsSignedInteger)
    else if IsSignedInteger and AObject.IsUnsignedInteger then
      val := (AsSignedInteger / AObject.AsUnsignedInteger)
    else if IsSignedInteger and AObject.IsFloat then
      val := (AsSignedInteger / AObject.AsFloat)
    else if IsFloat and AObject.IsSignedInteger then
      val := (AsFloat / AObject.AsSignedInteger)
    else if IsFloat and AObject.IsUnsignedInteger then
      val := (AsFloat / AObject.AsUnsignedInteger)
    else
      val := (AsFloat / AObject.AsFloat);

    Result := TTopazObject.Create(val);
  end else if IsEnum and AObject.IsEnum then begin
    if not TypeDefinition.IsCompatibile(AObject.TypeDefinition) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    x := Trunc(FData.FEnumValue / AObject.FData.FEnumValue);
    if x > TypeDefinition.PartEnum.LastIndex then
      x := TypeDefinition.PartEnum.LastIndex
    else if x < 0 then x := 0;

    Result := TTopazObject.Create(x, true, TypeDefinition);
  end else if IsRange or AObject.IsRange then begin
    if IsRange and AObject.IsRange then begin
      r1 := FData.FRange;
      r2 := AObject.FData.FRange;
    end else if IsRange then begin
      obj := AObject;
      r1 := FData.FRange;
    end else begin
      obj := self;
      r1 := AObject.FData.FRange;
      rev := true;
    end;

    if (Assigned(obj) and not r1.FType.IsCompatibile(obj.TypeDefinition)) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    if Assigned(obj) then begin
      case r1.Kind of
        rvtInteger: begin
          if rev then
            val := obj.AsSignedInteger / r1.FIValue
          else
            val := r1.FIValue / obj.AsSignedInteger;

          Result := TTopazObject.Create(val);
        end;
        rvtDouble: begin
          if rev then
            val := obj.AsFloat / r1.FDValue
          else
            val := r1.FDValue / obj.AsFloat;

          Result := TTopazObject.Create(val);
        end;
        rvtChar: begin
          if rev then
            val := Ord(obj.AsChar) / Ord(r1.FCValue)
          else
            val := Ord(r1.FCValue) / Ord(obj.AsChar);

          Result := TTopazObject.Create(WideChar(Trunc(val)));
        end;
        rvtString:
          Result := TTopazObject.Create(WideString(''));
      end;
    end else begin
      r1 := r1 / r2;
      Result := TTopazObject.Create(r1);
    end;
  end else raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

  Result.Interpreter := FInterpreter;
end;

function TTopazObject.OpMod(const AObject: TTopazObject): TTopazObject;
var
  obj: TTopazObject = nil;
  r1, r2: TTopazNativeRangeValue;
  rev: Boolean = false;
  x: SizeInt;
  val_u: QWord;
  val_l: Int64;
  val_d: Double;
begin
  Result := nil;

  if ManageOp('mod', AObject, Result) then // nic
  else if IsNumber and AObject.IsNumber then begin
    if IsUnsignedInteger and AObject.IsUnsignedInteger then
      val_u := (AsUnsignedInteger mod AObject.AsUnsignedInteger)
    else if IsUnsignedInteger and AObject.IsSignedInteger then
      val_l := (AsUnsignedInteger mod AObject.AsSignedInteger)
    else if IsUnsignedInteger and AObject.IsFloat then
      val_d := (AsUnsignedInteger mod AObject.AsFloat)
    else if IsSignedInteger and AObject.IsSignedInteger then
      val_l := (AsSignedInteger mod AObject.AsSignedInteger)
    else if IsSignedInteger and AObject.IsUnsignedInteger then
      val_l := (AsSignedInteger mod AObject.AsUnsignedInteger)
    else if IsSignedInteger and AObject.IsFloat then
      val_d := (AsSignedInteger mod AObject.AsFloat)
    else if IsFloat and AObject.IsSignedInteger then
      val_d := (AsFloat mod AObject.AsSignedInteger)
    else if IsFloat and AObject.IsUnsignedInteger then
      val_d := (AsFloat mod AObject.AsUnsignedInteger)
    else
      val_d := (AsFloat mod AObject.AsFloat);

    if IsFloat or AObject.IsFloat then
      Result := TTopazObject.Create(val_d)
    else if IsUnsignedInteger and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(val_u)
    else
      Result := TTopazObject.Create(val_l);
  end else if IsEnum and AObject.IsEnum then begin
    if not TypeDefinition.IsCompatibile(AObject.TypeDefinition) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    x := Trunc(FData.FEnumValue mod AObject.FData.FEnumValue);
    if x > TypeDefinition.PartEnum.LastIndex then
      x := TypeDefinition.PartEnum.LastIndex
    else if x < 0 then x := 0;

    Result := TTopazObject.Create(x, true, TypeDefinition);
  end else if IsRange or AObject.IsRange then begin
    if IsRange and AObject.IsRange then begin
      r1 := FData.FRange;
      r2 := AObject.FData.FRange;
    end else if IsRange then begin
      obj := AObject;
      r1 := FData.FRange;
    end else begin
      obj := self;
      r1 := AObject.FData.FRange;
      rev := true;
    end;

    if (Assigned(obj) and not r1.FType.IsCompatibile(obj.TypeDefinition)) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    if Assigned(obj) then begin
      case r1.Kind of
        rvtInteger: begin
          if rev then
            val_l := obj.AsSignedInteger mod r1.FIValue
          else
            val_l := r1.FIValue mod obj.AsSignedInteger;

          Result := TTopazObject.Create(val_l);
        end;
        rvtDouble: begin
          if rev then
            val_d := obj.AsFloat mod r1.FDValue
          else
            val_d := r1.FDValue mod obj.AsFloat;

          Result := TTopazObject.Create(val_d);
        end;
        rvtChar: begin
          if rev then
            val_u := Ord(obj.AsChar) mod Ord(r1.FCValue)
          else
            val_u := Ord(r1.FCValue) mod Ord(obj.AsChar);

          Result := TTopazObject.Create(WideChar(val_u));
        end;
        rvtString:
          Result := TTopazObject.Create(WideString(''));
      end;
    end else begin
      r1 := r1 mod r2;
      Result := TTopazObject.Create(r1);
    end;
  end else raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

  Result.Interpreter := FInterpreter;
end;

function TTopazObject.OpPower(const AObject: TTopazObject): TTopazObject;
var
  obj: TTopazObject = nil;
  r1, r2: TTopazNativeRangeValue;
  rev: Boolean = false;
  x: SizeInt;
  val_u: QWord;
  val_l: Int64;
  val_d: Double;
begin
  Result := nil;

  if ManageOp('**', AObject, Result) then // nic
  else if IsNumber and AObject.IsNumber then begin
    if IsUnsignedInteger and AObject.IsUnsignedInteger then
      val_u := (AsUnsignedInteger ** AObject.AsUnsignedInteger)
    else if IsUnsignedInteger and AObject.IsSignedInteger then begin
      if AObject.AsSignedInteger >= 0 then
        val_u := (AsUnsignedInteger ** QWord(AObject.AsSignedInteger))
      else
        val_l := (AsUnsignedInteger ** AObject.AsSignedInteger);
    end else if IsUnsignedInteger and AObject.IsFloat then
      val_d := (AsUnsignedInteger ** AObject.AsFloat)
    else if IsSignedInteger and AObject.IsSignedInteger then
      val_l := (AsSignedInteger ** AObject.AsSignedInteger)
    else if IsSignedInteger and AObject.IsUnsignedInteger then
      val_l := (AsSignedInteger ** AObject.AsUnsignedInteger)
    else if IsSignedInteger and AObject.IsFloat then
      val_d := (AsSignedInteger ** AObject.AsFloat)
    else if IsFloat and AObject.IsSignedInteger then
      val_d := (AsFloat ** AObject.AsSignedInteger)
    else if IsFloat and AObject.IsUnsignedInteger then
      val_d := (AsFloat ** AObject.AsUnsignedInteger)
    else
      val_d := (AsFloat ** AObject.AsFloat);

    if IsFloat or AObject.IsFloat then
      Result := TTopazObject.Create(val_d)
    else if IsUnsignedInteger and (AObject.IsUnsignedInteger or (AObject.IsSignedInteger and (AObject.AsSignedInteger >= 0))) then
      Result := TTopazObject.Create(val_u)
    else
      Result := TTopazObject.Create(val_l);
  end else if IsEnum and AObject.IsEnum then begin
    if not TypeDefinition.IsCompatibile(AObject.TypeDefinition) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    x := Trunc(FData.FEnumValue ** AObject.FData.FEnumValue);
    if x > TypeDefinition.PartEnum.LastIndex then
      x := TypeDefinition.PartEnum.LastIndex
    else if x < 0 then x := 0;

    Result := TTopazObject.Create(x, true, TypeDefinition);
  end else if IsRange or AObject.IsRange then begin
    if IsRange and AObject.IsRange then begin
      r1 := FData.FRange;
      r2 := AObject.FData.FRange;
    end else if IsRange then begin
      obj := AObject;
      r1 := FData.FRange;
    end else begin
      obj := self;
      r1 := AObject.FData.FRange;
      rev := true;
    end;

    if (Assigned(obj) and not r1.FType.IsCompatibile(obj.TypeDefinition)) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    if Assigned(obj) then begin
      case r1.Kind of
        rvtInteger: begin
          if rev then
            val_l := obj.AsSignedInteger ** r1.FIValue
          else
            val_l := r1.FIValue ** obj.AsSignedInteger;

          Result := TTopazObject.Create(val_l);
        end;
        rvtDouble: begin
          if rev then
            val_d := obj.AsFloat ** r1.FDValue
          else
            val_d := r1.FDValue ** obj.AsFloat;

          Result := TTopazObject.Create(val_d);
        end;
        rvtChar: begin
          if rev then
            val_u := Ord(obj.AsChar) ** Ord(r1.FCValue)
          else
            val_u := Ord(r1.FCValue) ** Ord(obj.AsChar);

          Result := TTopazObject.Create(WideChar(val_u));
        end;
        rvtString:
          Result := TTopazObject.Create(WideString(''));
      end;
    end else begin
      r1 := r1 ** r2;
      Result := TTopazObject.Create(r1);
    end;
  end else raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

  Result.Interpreter := FInterpreter;
end;

function TTopazObject.OpShl(const AObject: TTopazObject): TTopazObject;
var
  obj: TTopazObject = nil;
  r1, r2: TTopazNativeRangeValue;
  rev: Boolean = false;
  x: SizeInt;
  val_u: QWord;
  val_l: Int64;
  val_d: Double;
begin
  Result := nil;

  if ManageOp('shl', AObject, Result) then // nic
  else if IsNumber and AObject.IsNumber then begin
    if IsUnsignedInteger and AObject.IsUnsignedInteger then
      val_u := (AsUnsignedInteger shl AObject.AsUnsignedInteger)
    else if IsUnsignedInteger and AObject.IsSignedInteger then begin
      if AObject.AsSignedInteger >= 0 then
        val_u := (AsUnsignedInteger shl QWord(AObject.AsSignedInteger))
      else
        val_l := (AsUnsignedInteger shl AObject.AsSignedInteger);
    end else if IsUnsignedInteger and AObject.IsFloat then
      val_d := (AsUnsignedInteger shl AObject.AsFloat)
    else if IsSignedInteger and AObject.IsSignedInteger then
      val_l := (AsSignedInteger shl AObject.AsSignedInteger)
    else if IsSignedInteger and AObject.IsUnsignedInteger then
      val_l := (AsSignedInteger shl AObject.AsUnsignedInteger)
    else if IsSignedInteger and AObject.IsFloat then
      val_d := (AsSignedInteger shl AObject.AsFloat)
    else if IsFloat and AObject.IsSignedInteger then
      val_d := (AsFloat shl AObject.AsSignedInteger)
    else if IsFloat and AObject.IsUnsignedInteger then
      val_d := (AsFloat shl AObject.AsUnsignedInteger)
    else
      val_d := (AsFloat shl AObject.AsFloat);

    if IsFloat or AObject.IsFloat then
      Result := TTopazObject.Create(val_d)
    else if IsUnsignedInteger and (AObject.IsUnsignedInteger or (AObject.IsSignedInteger and (AObject.AsSignedInteger >= 0))) then
      Result := TTopazObject.Create(val_u)
    else
      Result := TTopazObject.Create(val_l);
  end else if IsEnum and AObject.IsEnum then begin
    if not TypeDefinition.IsCompatibile(AObject.TypeDefinition) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    x := Trunc(FData.FEnumValue shl AObject.FData.FEnumValue);
    if x > TypeDefinition.PartEnum.LastIndex then
      x := TypeDefinition.PartEnum.LastIndex
    else if x < 0 then x := 0;

    Result := TTopazObject.Create(x, true, TypeDefinition);
  end else if IsRange or AObject.IsRange then begin
    if IsRange and AObject.IsRange then begin
      r1 := FData.FRange;
      r2 := AObject.FData.FRange;
    end else if IsRange then begin
      obj := AObject;
      r1 := FData.FRange;
    end else begin
      obj := self;
      r1 := AObject.FData.FRange;
      rev := true;
    end;

    if (Assigned(obj) and not r1.FType.IsCompatibile(obj.TypeDefinition)) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    if Assigned(obj) then begin
      case r1.Kind of
        rvtInteger: begin
          if rev then
            val_l := obj.AsSignedInteger shl r1.FIValue
          else
            val_l := r1.FIValue shl obj.AsSignedInteger;

          Result := TTopazObject.Create(val_l);
        end;
        rvtDouble: begin
          if rev then
            val_d := obj.AsFloat shl r1.FDValue
          else
            val_d := r1.FDValue shl obj.AsFloat;

          Result := TTopazObject.Create(val_d);
        end;
        rvtChar: begin
          if rev then
            val_u := Ord(obj.AsChar) shl Ord(r1.FCValue)
          else
            val_u := Ord(r1.FCValue) shl Ord(obj.AsChar);

          Result := TTopazObject.Create(WideChar(val_u));
        end;
        rvtString:
          Result := TTopazObject.Create(WideString(''));
      end;
    end else begin
      r1 := r1 shl r2;
      Result := TTopazObject.Create(r1);
    end;
  end else raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

  Result.Interpreter := FInterpreter;
end;

function TTopazObject.OpShr(const AObject: TTopazObject): TTopazObject;
var
  obj: TTopazObject = nil;
  r1, r2: TTopazNativeRangeValue;
  rev: Boolean = false;
  x: SizeInt;
  val_u: QWord;
  val_l: Int64;
  val_d: Double;
begin
  Result := nil;

  if ManageOp('shr', AObject, Result) then // nic
  else if IsNumber and AObject.IsNumber then begin
    if IsUnsignedInteger and AObject.IsUnsignedInteger then
      val_u := (AsUnsignedInteger shr AObject.AsUnsignedInteger)
    else if IsUnsignedInteger and AObject.IsSignedInteger then begin
      if AObject.AsSignedInteger >= 0 then
        val_u := (AsUnsignedInteger shr QWord(AObject.AsSignedInteger))
      else
        val_l := (AsUnsignedInteger shr AObject.AsSignedInteger);
    end else if IsUnsignedInteger and AObject.IsFloat then
      val_d := (AsUnsignedInteger shr AObject.AsFloat)
    else if IsSignedInteger and AObject.IsSignedInteger then
      val_l := (AsSignedInteger shr AObject.AsSignedInteger)
    else if IsSignedInteger and AObject.IsUnsignedInteger then
      val_l := (AsSignedInteger shr AObject.AsUnsignedInteger)
    else if IsSignedInteger and AObject.IsFloat then
      val_d := (AsSignedInteger shr AObject.AsFloat)
    else if IsFloat and AObject.IsSignedInteger then
      val_d := (AsFloat shr AObject.AsSignedInteger)
    else if IsFloat and AObject.IsUnsignedInteger then
      val_d := (AsFloat shr AObject.AsUnsignedInteger)
    else
      val_d := (AsFloat shr AObject.AsFloat);

    if IsFloat or AObject.IsFloat then
      Result := TTopazObject.Create(val_d)
    else if IsUnsignedInteger and (AObject.IsUnsignedInteger or (AObject.IsSignedInteger and (AObject.AsSignedInteger >= 0))) then
      Result := TTopazObject.Create(val_u)
    else
      Result := TTopazObject.Create(val_l);
  end else if IsEnum and AObject.IsEnum then begin
    if not TypeDefinition.IsCompatibile(AObject.TypeDefinition) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    x := Trunc(FData.FEnumValue shr AObject.FData.FEnumValue);
    if x > TypeDefinition.PartEnum.LastIndex then
      x := TypeDefinition.PartEnum.LastIndex
    else if x < 0 then x := 0;

    Result := TTopazObject.Create(x, true, TypeDefinition);
  end else if IsRange or AObject.IsRange then begin
    if IsRange and AObject.IsRange then begin
      r1 := FData.FRange;
      r2 := AObject.FData.FRange;
    end else if IsRange then begin
      obj := AObject;
      r1 := FData.FRange;
    end else begin
      obj := self;
      r1 := AObject.FData.FRange;
      rev := true;
    end;

    if (Assigned(obj) and not r1.FType.IsCompatibile(obj.TypeDefinition)) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    if Assigned(obj) then begin
      case r1.Kind of
        rvtInteger: begin
          if rev then
            val_l := obj.AsSignedInteger shr r1.FIValue
          else
            val_l := r1.FIValue shr obj.AsSignedInteger;

          Result := TTopazObject.Create(val_l);
        end;
        rvtDouble: begin
          if rev then
            val_d := obj.AsFloat shr r1.FDValue
          else
            val_d := r1.FDValue shr obj.AsFloat;

          Result := TTopazObject.Create(val_d);
        end;
        rvtChar: begin
          if rev then
            val_u := Ord(obj.AsChar) shr Ord(r1.FCValue)
          else
            val_u := Ord(r1.FCValue) shr Ord(obj.AsChar);

          Result := TTopazObject.Create(WideChar(val_u));
        end;
        rvtString:
          Result := TTopazObject.Create(WideString(''));
      end;
    end else begin
      r1 := r1 shr r2;
      Result := TTopazObject.Create(r1);
    end;
  end else raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

  Result.Interpreter := FInterpreter;
end;

function TTopazObject.OpCast(const AType: TTopazTypeDefinition): TTopazObject;
begin
  Result := Clone;
  Result.SetTypeDefinition(AType, AType.Temporary);
end;

function TTopazObject.OpNotEqual(const AObject: TTopazObject): TTopazObject;
var
  obj: TTopazObject = nil;
  arr1, arr2: TTopazNativeArray;
  r1, r2: TTopazNativeRangeValue;
begin
  Result := nil;

  if ManageOpEx('<>', AObject, Result) then // nic
  else if IsNumber and AObject.IsNumber then begin
    if IsUnsignedInteger and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsUnsignedInteger <> AObject.AsUnsignedInteger)
    else if IsUnsignedInteger and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsUnsignedInteger <> AObject.AsSignedInteger)
    else if IsUnsignedInteger and AObject.IsFloat then
      Result := TTopazObject.Create(AsUnsignedInteger <> AObject.AsFloat)
    else if IsSignedInteger and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsSignedInteger <> AObject.AsSignedInteger)
    else if IsSignedInteger and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsSignedInteger <> AObject.AsUnsignedInteger)
    else if IsSignedInteger and AObject.IsFloat then
      Result := TTopazObject.Create(AsSignedInteger <> AObject.AsFloat)
    else if IsFloat and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsFloat <> AObject.AsSignedInteger)
    else if IsFloat and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsFloat <> AObject.AsUnsignedInteger)
    else
      Result := TTopazObject.Create(AsFloat <> AObject.AsFloat);
  end else if IsBoolean or AObject.IsBoolean then begin
    Result := TTopazObject.Create(AsBoolean <> AObject.AsBoolean);
  end else if IsEnum and AObject.IsEnum then begin
    if not TypeDefinition.IsCompatibile(AObject.TypeDefinition) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    Result := TTopazObject.Create(FData.FEnumValue <> AObject.FData.FEnumValue);
  end else if IsRange or AObject.IsRange then begin
    if IsRange and AObject.IsRange then begin
      r1 := FData.FRange;
      r2 := AObject.FData.FRange;
    end else if IsRange then begin
      obj := AObject;
      r1 := FData.FRange;
    end else begin
      obj := self;
      r1 := AObject.FData.FRange;
    end;

    if (Assigned(obj) and not r1.FType.IsCompatibile(obj.TypeDefinition)) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    if Assigned(obj) then begin
      case r1.Kind of
        rvtInteger:
          Result := TTopazObject.Create(r1.FIValue <> obj.AsSignedInteger);
        rvtDouble:
          Result := TTopazObject.Create(r1.FDValue <> obj.AsFloat);
        rvtChar:
          Result := TTopazObject.Create(r1.FCValue <> obj.AsChar);
        rvtString:
          Result := TTopazObject.Create(r1.FSValue <> obj.AsString);
      end;
    end else Result := TTopazObject.Create(r1 <> r2);
  end else if IsCharOrString and AObject.IsCharOrString then begin
    Result := TTopazObject.Create(AsString <> AObject.AsString);
  end else if IsArray and AObject.IsArray then begin
    arr1 := Data.FArray;
    arr2 := AObject.Data.FArray;

    Result := TTopazObject.Create(arr1 <> arr2);
  end else if IsPointer and AObject.IsPointer then begin
    Result := TTopazObject.Create(FData.FPointer.Compare(AObject.FData.FPointer) <> 0);
  end else raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

  Result.Interpreter := FInterpreter;
end;

function TTopazObject.OpEqual(const AObject: TTopazObject): TTopazObject;
var
  obj: TTopazObject = nil;
  arr1, arr2: TTopazNativeArray;
  r1, r2: TTopazNativeRangeValue;
begin
  Result := nil;

  if ManageOpEx('=', AObject, Result) then // nic
  else if IsNumber and AObject.IsNumber then begin
    if IsUnsignedInteger and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsUnsignedInteger = AObject.AsUnsignedInteger)
    else if IsUnsignedInteger and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsUnsignedInteger = AObject.AsSignedInteger)
    else if IsUnsignedInteger and AObject.IsFloat then
      Result := TTopazObject.Create(AsUnsignedInteger = AObject.AsFloat)
    else if IsSignedInteger and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsSignedInteger = AObject.AsSignedInteger)
    else if IsSignedInteger and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsSignedInteger = AObject.AsUnsignedInteger)
    else if IsSignedInteger and AObject.IsFloat then
      Result := TTopazObject.Create(AsSignedInteger = AObject.AsFloat)
    else if IsFloat and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsFloat = AObject.AsSignedInteger)
    else if IsFloat and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsFloat = AObject.AsUnsignedInteger)
    else
      Result := TTopazObject.Create(AsFloat = AObject.AsFloat);
  end else if IsBoolean or AObject.IsBoolean then begin
    Result := TTopazObject.Create(AsBoolean = AObject.AsBoolean);
  end else if IsEnum and AObject.IsEnum then begin
    if not TypeDefinition.IsCompatibile(AObject.TypeDefinition) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    Result := TTopazObject.Create(FData.FEnumValue = AObject.FData.FEnumValue);
  end else if IsRange or AObject.IsRange then begin
    if IsRange and AObject.IsRange then begin
      r1 := FData.FRange;
      r2 := AObject.FData.FRange;
    end else if IsRange then begin
      obj := AObject;
      r1 := FData.FRange;
    end else begin
      obj := self;
      r1 := AObject.FData.FRange;
    end;

    if (Assigned(obj) and not r1.FType.IsCompatibile(obj.TypeDefinition)) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    if Assigned(obj) then begin
      case r1.Kind of
        rvtInteger:
          Result := TTopazObject.Create(r1.FIValue = obj.AsSignedInteger);
        rvtDouble:
          Result := TTopazObject.Create(r1.FDValue = obj.AsFloat);
        rvtChar:
          Result := TTopazObject.Create(r1.FCValue = obj.AsChar);
        rvtString:
          Result := TTopazObject.Create(r1.FSValue = obj.AsString);
      end;
    end else Result := TTopazObject.Create(r1 = r2);
  end else if IsCharOrString and AObject.IsCharOrString then begin
    Result := TTopazObject.Create(AsString = AObject.AsString);
  end else if IsArray and AObject.IsArray then begin
    arr1 := Data.FArray;
    arr2 := AObject.Data.FArray;

    Result := TTopazObject.Create(arr1 = arr2);
  end else if IsPointer and AObject.IsPointer then begin
    Result := TTopazObject.Create(FData.FPointer.Compare(AObject.FData.FPointer) = 0);
  end else raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

  Result.Interpreter := FInterpreter;
end;

function TTopazObject.OpLess(const AObject: TTopazObject): TTopazObject;
var
  obj: TTopazObject = nil;
  arr1, arr2: TTopazNativeArray;
  r1, r2: TTopazNativeRangeValue;
begin
  Result := nil;

  if ManageOpEx('<', AObject, Result) then // nic
  else if IsNumber and AObject.IsNumber then begin
    if IsUnsignedInteger and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsUnsignedInteger < AObject.AsUnsignedInteger)
    else if IsUnsignedInteger and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsUnsignedInteger < AObject.AsSignedInteger)
    else if IsUnsignedInteger and AObject.IsFloat then
      Result := TTopazObject.Create(AsUnsignedInteger < AObject.AsFloat)
    else if IsSignedInteger and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsSignedInteger < AObject.AsSignedInteger)
    else if IsSignedInteger and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsSignedInteger < AObject.AsUnsignedInteger)
    else if IsSignedInteger and AObject.IsFloat then
      Result := TTopazObject.Create(AsSignedInteger < AObject.AsFloat)
    else if IsFloat and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsFloat < AObject.AsSignedInteger)
    else if IsFloat and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsFloat < AObject.AsUnsignedInteger)
    else
      Result := TTopazObject.Create(AsFloat < AObject.AsFloat);
  end else if IsBoolean or AObject.IsBoolean then begin
    Result := TTopazObject.Create(AsBoolean < AObject.AsBoolean);
  end else if IsEnum and AObject.IsEnum then begin
    if not TypeDefinition.IsCompatibile(AObject.TypeDefinition) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    Result := TTopazObject.Create(FData.FEnumValue < AObject.FData.FEnumValue);
  end else if IsRange or AObject.IsRange then begin
    if IsRange and AObject.IsRange then begin
      r1 := FData.FRange;
      r2 := AObject.FData.FRange;
    end else if IsRange then begin
      obj := AObject;
      r1 := FData.FRange;
    end else begin
      obj := self;
      r1 := AObject.FData.FRange;
    end;

    if (Assigned(obj) and not r1.FType.IsCompatibile(obj.TypeDefinition)) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    if Assigned(obj) then begin
      case r1.Kind of
        rvtInteger:
          Result := TTopazObject.Create(r1.FIValue < obj.AsSignedInteger);
        rvtDouble:
          Result := TTopazObject.Create(r1.FDValue < obj.AsFloat);
        rvtChar:
          Result := TTopazObject.Create(r1.FCValue < obj.AsChar);
        rvtString:
          Result := TTopazObject.Create(r1.FSValue < obj.AsString);
      end;
    end else Result := TTopazObject.Create(r1 < r2);
  end else if IsCharOrString and AObject.IsCharOrString then begin
    Result := TTopazObject.Create(AsString < AObject.AsString);
  end else if IsArray and AObject.IsArray then begin
    arr1 := Data.FArray;
    arr2 := AObject.Data.FArray;

    Result := TTopazObject.Create(arr1.Size < arr2.Size);
  end else if IsPointer and AObject.IsPointer then begin
    Result := TTopazObject.Create(FData.FPointer.Compare(AObject.FData.FPointer) = -1);
  end else raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

  Result.Interpreter := FInterpreter;
end;

function TTopazObject.OpLessEqual(const AObject: TTopazObject): TTopazObject;
var
  obj: TTopazObject = nil;
  arr1, arr2: TTopazNativeArray;
  r1, r2: TTopazNativeRangeValue;
begin
  Result := nil;

  if ManageOpEx('<=', AObject, Result) then // nic
  else if IsNumber and AObject.IsNumber then begin
    if IsUnsignedInteger and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsUnsignedInteger <= AObject.AsUnsignedInteger)
    else if IsUnsignedInteger and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsUnsignedInteger <= AObject.AsSignedInteger)
    else if IsUnsignedInteger and AObject.IsFloat then
      Result := TTopazObject.Create(AsUnsignedInteger <= AObject.AsFloat)
    else if IsSignedInteger and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsSignedInteger <= AObject.AsSignedInteger)
    else if IsSignedInteger and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsSignedInteger <= AObject.AsUnsignedInteger)
    else if IsSignedInteger and AObject.IsFloat then
      Result := TTopazObject.Create(AsSignedInteger <= AObject.AsFloat)
    else if IsFloat and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsFloat <= AObject.AsSignedInteger)
    else if IsFloat and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsFloat <= AObject.AsUnsignedInteger)
    else
      Result := TTopazObject.Create(AsFloat <= AObject.AsFloat);
  end else if IsBoolean or AObject.IsBoolean then begin
    Result := TTopazObject.Create(AsBoolean <= AObject.AsBoolean);
  end else if IsEnum and AObject.IsEnum then begin
    if not TypeDefinition.IsCompatibile(AObject.TypeDefinition) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    Result := TTopazObject.Create(FData.FEnumValue <= AObject.FData.FEnumValue);
  end else if IsRange or AObject.IsRange then begin
    if IsRange and AObject.IsRange then begin
      r1 := FData.FRange;
      r2 := AObject.FData.FRange;
    end else if IsRange then begin
      obj := AObject;
      r1 := FData.FRange;
    end else begin
      obj := self;
      r1 := AObject.FData.FRange;
    end;

    if (Assigned(obj) and not r1.FType.IsCompatibile(obj.TypeDefinition)) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    if Assigned(obj) then begin
      case r1.Kind of
        rvtInteger:
          Result := TTopazObject.Create(r1.FIValue <= obj.AsSignedInteger);
        rvtDouble:
          Result := TTopazObject.Create(r1.FDValue <= obj.AsFloat);
        rvtChar:
          Result := TTopazObject.Create(r1.FCValue <= obj.AsChar);
        rvtString:
          Result := TTopazObject.Create(r1.FSValue <= obj.AsString);
      end;
    end else Result := TTopazObject.Create((r1 < r2) or (r1 = r2));
  end else if IsCharOrString and AObject.IsCharOrString then begin
    Result := TTopazObject.Create(AsString <= AObject.AsString);
  end else if IsArray and AObject.IsArray then begin
    arr1 := Data.FArray;
    arr2 := AObject.Data.FArray;

    Result := TTopazObject.Create(arr1.Size <= arr2.Size);
  end else if IsPointer and AObject.IsPointer then begin
    Result := TTopazObject.Create((FData.FPointer.Compare(AObject.FData.FPointer) + 1) in [0, 1]);
  end else raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

  Result.Interpreter := FInterpreter;
end;

function TTopazObject.OpGreater(const AObject: TTopazObject): TTopazObject;
var
  obj: TTopazObject = nil;
  arr1, arr2: TTopazNativeArray;
  r1, r2: TTopazNativeRangeValue;
begin
  Result := nil;

  if ManageOpEx('>', AObject, Result) then // nic
  else if IsNumber and AObject.IsNumber then begin
    if IsUnsignedInteger and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsUnsignedInteger > AObject.AsUnsignedInteger)
    else if IsUnsignedInteger and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsUnsignedInteger > AObject.AsSignedInteger)
    else if IsUnsignedInteger and AObject.IsFloat then
      Result := TTopazObject.Create(AsUnsignedInteger > AObject.AsFloat)
    else if IsSignedInteger and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsSignedInteger > AObject.AsSignedInteger)
    else if IsSignedInteger and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsSignedInteger > AObject.AsUnsignedInteger)
    else if IsSignedInteger and AObject.IsFloat then
      Result := TTopazObject.Create(AsSignedInteger > AObject.AsFloat)
    else if IsFloat and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsFloat > AObject.AsSignedInteger)
    else if IsFloat and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsFloat > AObject.AsUnsignedInteger)
    else
      Result := TTopazObject.Create(AsFloat > AObject.AsFloat);
  end else if IsBoolean or AObject.IsBoolean then begin
    Result := TTopazObject.Create(AsBoolean > AObject.AsBoolean);
  end else if IsEnum and AObject.IsEnum then begin
    if not TypeDefinition.IsCompatibile(AObject.TypeDefinition) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    Result := TTopazObject.Create(FData.FEnumValue > AObject.FData.FEnumValue);
  end else if IsRange or AObject.IsRange then begin
    if IsRange and AObject.IsRange then begin
      r1 := FData.FRange;
      r2 := AObject.FData.FRange;
    end else if IsRange then begin
      obj := AObject;
      r1 := FData.FRange;
    end else begin
      obj := self;
      r1 := AObject.FData.FRange;
    end;

    if (Assigned(obj) and not r1.FType.IsCompatibile(obj.TypeDefinition)) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    if Assigned(obj) then begin
      case r1.Kind of
        rvtInteger:
          Result := TTopazObject.Create(r1.FIValue > obj.AsSignedInteger);
        rvtDouble:
          Result := TTopazObject.Create(r1.FDValue > obj.AsFloat);
        rvtChar:
          Result := TTopazObject.Create(r1.FCValue > obj.AsChar);
        rvtString:
          Result := TTopazObject.Create(r1.FSValue > obj.AsString);
      end;
    end else Result := TTopazObject.Create(r1 > r2);
  end else if IsCharOrString and AObject.IsCharOrString then begin
    Result := TTopazObject.Create(AsString > AObject.AsString);
  end else if IsArray and AObject.IsArray then begin
    arr1 := Data.FArray;
    arr2 := AObject.Data.FArray;

    Result := TTopazObject.Create(arr1.Size > arr2.Size);
  end else if IsPointer and AObject.IsPointer then begin
    Result := TTopazObject.Create(FData.FPointer.Compare(AObject.FData.FPointer) = 1);
  end else raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

  Result.Interpreter := FInterpreter;
end;

function TTopazObject.OpGreaterEqual(const AObject: TTopazObject): TTopazObject;
var
  obj: TTopazObject = nil;
  arr1, arr2: TTopazNativeArray;
  r1, r2: TTopazNativeRangeValue;
begin
  Result := nil;

  if ManageOpEx('>=', AObject, Result) then // nic
  else if IsNumber and AObject.IsNumber then begin
    if IsUnsignedInteger and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsUnsignedInteger >= AObject.AsUnsignedInteger)
    else if IsUnsignedInteger and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsUnsignedInteger >= AObject.AsSignedInteger)
    else if IsUnsignedInteger and AObject.IsFloat then
      Result := TTopazObject.Create(AsUnsignedInteger >= AObject.AsFloat)
    else if IsSignedInteger and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsSignedInteger >= AObject.AsSignedInteger)
    else if IsSignedInteger and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsSignedInteger >= AObject.AsUnsignedInteger)
    else if IsSignedInteger and AObject.IsFloat then
      Result := TTopazObject.Create(AsSignedInteger >= AObject.AsFloat)
    else if IsFloat and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsFloat >= AObject.AsSignedInteger)
    else if IsFloat and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsFloat >= AObject.AsUnsignedInteger)
    else
      Result := TTopazObject.Create(AsFloat >= AObject.AsFloat);
  end else if IsBoolean or AObject.IsBoolean then begin
    Result := TTopazObject.Create(AsBoolean >= AObject.AsBoolean);
  end else if IsEnum and AObject.IsEnum then begin
    if not TypeDefinition.IsCompatibile(AObject.TypeDefinition) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    Result := TTopazObject.Create(FData.FEnumValue >= AObject.FData.FEnumValue);
  end else if IsRange or AObject.IsRange then begin
    if IsRange and AObject.IsRange then begin
      r1 := FData.FRange;
      r2 := AObject.FData.FRange;
    end else if IsRange then begin
      obj := AObject;
      r1 := FData.FRange;
    end else begin
      obj := self;
      r1 := AObject.FData.FRange;
    end;

    if (Assigned(obj) and not r1.FType.IsCompatibile(obj.TypeDefinition)) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    if Assigned(obj) then begin
      case r1.Kind of
        rvtInteger:
          Result := TTopazObject.Create(r1.FIValue >= obj.AsSignedInteger);
        rvtDouble:
          Result := TTopazObject.Create(r1.FDValue >= obj.AsFloat);
        rvtChar:
          Result := TTopazObject.Create(r1.FCValue >= obj.AsChar);
        rvtString:
          Result := TTopazObject.Create(r1.FSValue >= obj.AsString);
      end;
    end else Result := TTopazObject.Create((r1 > r2) or (r1 = r2));
  end else if IsCharOrString and AObject.IsCharOrString then begin
    Result := TTopazObject.Create(AsString >= AObject.AsString);
  end else if IsArray and AObject.IsArray then begin
    arr1 := Data.FArray;
    arr2 := AObject.Data.FArray;

    Result := TTopazObject.Create(arr1.Size >= arr2.Size);
  end else if IsPointer and AObject.IsPointer then begin
    Result := TTopazObject.Create(FData.FPointer.Compare(AObject.FData.FPointer) in [0, 1]);
  end else raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

  Result.Interpreter := FInterpreter;
end;

function TTopazObject.OpDifference(const AObject: TTopazObject): TTopazObject;
begin
  if not IsInstance then exit(TTopazObject.Create);


end;

function TTopazObject.OpIn(const AObject: TTopazObject): TTopazObject;
var
  typ: TTopazTypeDefinition;
  res: Boolean = false;
  i: SizeInt;
  obj: TTopazObject;
begin
  Result := nil;

  if not Assigned(AObject) then
    raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_ILLEGAL_OPERATION, TOPAZ_RUNTIME_ILLEGAL_OPERATION, FInterpreter);

  typ := AObject.TypeDefinition.WithoutAlias;

  if AObject.IsArray then begin
    for i := 0 to AObject.FData.FArray.Size-1 do begin
      try
        obj := OpEqual(AObject.FData.FArray[i]);
        try
          res := obj.AsBoolean();
          if res then break;
        finally
          obj.Free;
        end;
      except
        res := false;
        break;
      end;
    end;
    Result := TTopazObject.Create(res);
  end else if AObject.IsType and (typ.Kind = dkRange) then begin
    if IsInstance or typ.PartRange.IsCompatibile(TypeDefinition) then begin
      res := typ.PartRange.IsCompatibile(self);
      Result := TTopazObject.Create(res);
    end else if IsRange then begin
      res := typ.PartRange.IsCompatibile(FData.FRange);
      Result := TTopazObject.Create(res);
    end;
  end else if IsInstance or AObject.IsInstance then begin
    // todo
  end;

  if not Assigned(Result) then
    raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

  Result.Interpreter := FInterpreter;
end;

function TTopazObject.OpIs(const AObject: TTopazObject): TTopazObject;
var
  c: Boolean = false;
begin
  Result := nil;

  if not Assigned(AObject) then
    raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_ILLEGAL_OPERATION, TOPAZ_RUNTIME_ILLEGAL_OPERATION, FInterpreter);

  if IsType and AObject.IsType then
    c := Data.FType.IsCompatibile(AObject.Data.FType)
  else if IsType and not AObject.IsType then
    c := Data.FType.IsCompatibile(AObject.TypeDefinition)
  else if not IsType and AObject.IsType then
    c := AObject.Data.FType.IsCompatibile(TypeDefinition)
  else if IsInstance and AObject.IsInstance then
    c := Data.FInstance = AObject.Data.FInstance
  else
    c := TypeDefinition.IsCompatibile(AObject.TypeDefinition);

  Result := TTopazObject.Create(c);
  Result.Interpreter := FInterpreter;
end;

function TTopazObject.OpAs(const AObject: TTopazObject): TTopazObject;
begin
  Result := OpCast(AObject.TypeDefinition);
end;

function TTopazObject.OpAnd(const AObject: TTopazObject): TTopazObject;
var
  obj: TTopazObject = nil;
  r1, r2: TTopazNativeRangeValue;
  rev: Boolean = false;
begin
  Result := nil;

  if ManageOp('AND', AObject, Result) then // nic
  else if IsNumber and AObject.IsNumber then begin
    if IsUnsignedInteger and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsUnsignedInteger and AObject.AsUnsignedInteger)
    else if IsUnsignedInteger and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsUnsignedInteger and AObject.AsSignedInteger)
    else if IsUnsignedInteger and AObject.IsFloat then
      Result := TTopazObject.Create(AsUnsignedInteger and AObject.AsFloat)
    else if IsSignedInteger and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsSignedInteger and AObject.AsSignedInteger)
    else if IsSignedInteger and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsSignedInteger and AObject.AsUnsignedInteger)
    else if IsSignedInteger and AObject.IsFloat then
      Result := TTopazObject.Create(AsSignedInteger and AObject.AsFloat)
    else if IsFloat and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsFloat and AObject.AsSignedInteger)
    else if IsFloat and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsFloat and AObject.AsUnsignedInteger)
    else
      Result := TTopazObject.Create(AsFloat and AObject.AsFloat);
  end else if IsBoolean or AObject.IsBoolean then begin
    Result := TTopazObject.Create(AsBoolean and AObject.AsBoolean);
  end else if IsEnum and AObject.IsEnum then begin
    if not TypeDefinition.IsCompatibile(AObject.TypeDefinition) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    Result := TTopazObject.Create(FData.FEnumValue and AObject.FData.FEnumValue, true, TypeDefinition);
  end else if IsRange or AObject.IsRange then begin
    if IsRange and AObject.IsRange then begin
      r1 := FData.FRange;
      r2 := AObject.FData.FRange;
    end else if IsRange then begin
      obj := AObject;
      r1 := FData.FRange;
    end else begin
      obj := self;
      r1 := AObject.FData.FRange;
      rev := true;
    end;

    if (Assigned(obj) and not r1.FType.IsCompatibile(obj.TypeDefinition)) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    if Assigned(obj) then begin
      case r1.Kind of
        rvtInteger:
          if rev then
            Result := TTopazObject.Create(obj.AsSignedInteger and r1.FIValue)
          else
            Result := TTopazObject.Create(r1.FIValue and obj.AsSignedInteger);
        rvtDouble:
          if rev then
            Result := TTopazObject.Create(obj.AsFloat and r1.FDValue)
          else
            Result := TTopazObject.Create(r1.FDValue and obj.AsFloat);
        rvtChar:
          if rev then
            Result := TTopazObject.Create(WideChar(Ord(obj.AsChar) and Ord(r1.FCValue)))
          else
            Result := TTopazObject.Create(WideChar(Ord(r1.FCValue) and Ord(obj.AsChar)));
        rvtString:
          Result := TTopazObject.Create(WideString(''));
      end;
    end else Result := TTopazObject.Create(r1 and r2);
  end else raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

  Result.Interpreter := FInterpreter;
end;

function TTopazObject.OpOr(const AObject: TTopazObject): TTopazObject;
var
  obj: TTopazObject = nil;
  r1, r2: TTopazNativeRangeValue;
  rev: Boolean = false;
begin
  Result := nil;

  if ManageOp('OR', AObject, Result) then // nic
  else if IsNumber and AObject.IsNumber then begin
    if IsUnsignedInteger and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsUnsignedInteger or AObject.AsUnsignedInteger)
    else if IsUnsignedInteger and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsUnsignedInteger or AObject.AsSignedInteger)
    else if IsUnsignedInteger and AObject.IsFloat then
      Result := TTopazObject.Create(AsUnsignedInteger or AObject.AsFloat)
    else if IsSignedInteger and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsSignedInteger or AObject.AsSignedInteger)
    else if IsSignedInteger and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsSignedInteger or AObject.AsUnsignedInteger)
    else if IsSignedInteger and AObject.IsFloat then
      Result := TTopazObject.Create(AsSignedInteger or AObject.AsFloat)
    else if IsFloat and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsFloat or AObject.AsSignedInteger)
    else if IsFloat and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsFloat or AObject.AsUnsignedInteger)
    else
      Result := TTopazObject.Create(AsFloat or AObject.AsFloat);
  end else if IsBoolean or AObject.IsBoolean then begin
    Result := TTopazObject.Create(AsBoolean or AObject.AsBoolean);
  end else if IsEnum and AObject.IsEnum then begin
    if not TypeDefinition.IsCompatibile(AObject.TypeDefinition) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    Result := TTopazObject.Create(FData.FEnumValue or AObject.FData.FEnumValue, true, TypeDefinition);
  end else if IsRange or AObject.IsRange then begin
    if IsRange and AObject.IsRange then begin
      r1 := FData.FRange;
      r2 := AObject.FData.FRange;
    end else if IsRange then begin
      obj := AObject;
      r1 := FData.FRange;
    end else begin
      obj := self;
      r1 := AObject.FData.FRange;
      rev := true;
    end;

    if (Assigned(obj) and not r1.FType.IsCompatibile(obj.TypeDefinition)) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    if Assigned(obj) then begin
      case r1.Kind of
        rvtInteger:
          if rev then
            Result := TTopazObject.Create(obj.AsSignedInteger or r1.FIValue)
          else
            Result := TTopazObject.Create(r1.FIValue or obj.AsSignedInteger);
        rvtDouble:
          if rev then
            Result := TTopazObject.Create(obj.AsFloat or r1.FDValue)
          else
            Result := TTopazObject.Create(r1.FDValue or obj.AsFloat);
        rvtChar:
          if rev then
            Result := TTopazObject.Create(WideChar(Ord(obj.AsChar) or Ord(r1.FCValue)))
          else
            Result := TTopazObject.Create(WideChar(Ord(r1.FCValue) or Ord(obj.AsChar)));
        rvtString:
          Result := TTopazObject.Create(WideString(''));
      end;
    end else Result := TTopazObject.Create(r1 or r2);
  end else raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

  Result.Interpreter := FInterpreter;
end;

function TTopazObject.OpXor(const AObject: TTopazObject): TTopazObject;
var
  obj: TTopazObject = nil;
  r1, r2: TTopazNativeRangeValue;
  rev: Boolean = false;
begin
  Result := nil;

  if ManageOp('OR', AObject, Result) then // nic
  else if IsNumber and AObject.IsNumber then begin
    if IsUnsignedInteger and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsUnsignedInteger xor AObject.AsUnsignedInteger)
    else if IsUnsignedInteger and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsUnsignedInteger xor AObject.AsSignedInteger)
    else if IsUnsignedInteger and AObject.IsFloat then
      Result := TTopazObject.Create(AsUnsignedInteger xor AObject.AsFloat)
    else if IsSignedInteger and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsSignedInteger xor AObject.AsSignedInteger)
    else if IsSignedInteger and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsSignedInteger xor AObject.AsUnsignedInteger)
    else if IsSignedInteger and AObject.IsFloat then
      Result := TTopazObject.Create(AsSignedInteger xor AObject.AsFloat)
    else if IsFloat and AObject.IsSignedInteger then
      Result := TTopazObject.Create(AsFloat xor AObject.AsSignedInteger)
    else if IsFloat and AObject.IsUnsignedInteger then
      Result := TTopazObject.Create(AsFloat xor AObject.AsUnsignedInteger)
    else
      Result := TTopazObject.Create(AsFloat xor AObject.AsFloat);
  end else if IsBoolean or AObject.IsBoolean then begin
    Result := TTopazObject.Create(AsBoolean xor AObject.AsBoolean);
  end else if IsEnum and AObject.IsEnum then begin
    if not TypeDefinition.IsCompatibile(AObject.TypeDefinition) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    Result := TTopazObject.Create(FData.FEnumValue xor AObject.FData.FEnumValue, true, TypeDefinition);
  end else if IsRange or AObject.IsRange then begin
    if IsRange and AObject.IsRange then begin
      r1 := FData.FRange;
      r2 := AObject.FData.FRange;
    end else if IsRange then begin
      obj := AObject;
      r1 := FData.FRange;
    end else begin
      obj := self;
      r1 := AObject.FData.FRange;
      rev := true;
    end;

    if (Assigned(obj) and not r1.FType.IsCompatibile(obj.TypeDefinition)) then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

    if Assigned(obj) then begin
      case r1.Kind of
        rvtInteger:
          if rev then
            Result := TTopazObject.Create(obj.AsSignedInteger xor r1.FIValue)
          else
            Result := TTopazObject.Create(r1.FIValue xor obj.AsSignedInteger);
        rvtDouble:
          if rev then
            Result := TTopazObject.Create(obj.AsFloat xor r1.FDValue)
          else
            Result := TTopazObject.Create(r1.FDValue xor obj.AsFloat);
        rvtChar:
          if rev then
            Result := TTopazObject.Create(WideChar(Ord(obj.AsChar) xor Ord(r1.FCValue)))
          else
            Result := TTopazObject.Create(WideChar(Ord(r1.FCValue) xor Ord(obj.AsChar)));
        rvtString:
          Result := TTopazObject.Create(WideString(''));
      end;
    end else Result := TTopazObject.Create(r1 xor r2);
  end else raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, FInterpreter);

  Result.Interpreter := FInterpreter;
end;

procedure TTopazObject.OpInc;
begin
  case DataType of
    okByte: Inc(FData.FByte);
    okShortInt: Inc(FData.FShortInt);
    okSmallInt: Inc(FData.FSmallInt);
    okWord: Inc(FData.FWord);
    okLongInt: Inc(FData.FLongInt);
    okLongWord: Inc(FData.FLongWord);
    okInt64: Inc(FData.FInt64);
    okQWord: Inc(FData.FQWord);
    okChar: Inc(FData.FChar);
    okWideChar: Inc(FData.FWideChar);
    okSingle: FData.FSingle += 1;
    okDouble: FData.FDouble += 1;
    okCurrency: FData.FCurrency += 1;
    okRange: begin
      case FData.FRange.Kind of
        rvtInteger: Inc(FData.FRange.FIValue);
        rvtDouble: FData.FRange.FDValue += 1;
        rvtChar: Inc(FData.FRange.FCValue);
        else raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_INVALID_INC, TOPAZ_RUNTIME_INVALID_INC, FInterpreter);
      end;
    end;
    else raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_INVALID_INC, TOPAZ_RUNTIME_INVALID_INC, FInterpreter);
  end;
end;

procedure TTopazObject.OpDec;
begin
  case DataType of
    okByte: Dec(FData.FByte);
    okShortInt: Dec(FData.FShortInt);
    okSmallInt: Dec(FData.FSmallInt);
    okWord: Dec(FData.FWord);
    okLongInt: Dec(FData.FLongInt);
    okLongWord: Dec(FData.FLongWord);
    okInt64: Dec(FData.FInt64);
    okQWord: Dec(FData.FQWord);
    okChar: Dec(FData.FChar);
    okWideChar: Dec(FData.FWideChar);
    okSingle: FData.FSingle -= 1;
    okDouble: FData.FDouble -= 1;
    okCurrency: FData.FCurrency -= 1;
    okRange: begin
      case FData.FRange.Kind of
        rvtInteger: Dec(FData.FRange.FIValue);
        rvtDouble: FData.FRange.FDValue -= 1;
        rvtChar: Dec(FData.FRange.FCValue);
        else raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_INVALID_DEC, TOPAZ_RUNTIME_INVALID_DEC, FInterpreter);
      end;
    end;
    else raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_INVALID_DEC, TOPAZ_RUNTIME_INVALID_DEC, FInterpreter);
  end;
end;

procedure TTopazObject.SetTypeDefinition(const ADef: TTopazTypeDefinition;
  const ACustom: Boolean; const AAdjust: Boolean);
begin
  if ADef = FTypeDef then begin
    if FCustomDef <> ACustom then FCustomDef := ACustom;
    exit;
  end;
  if Assigned(FTypeDef) and FCustomDef then FTypeDef.DecRef;

  if Assigned(ADef) then begin
    FCustomDef := ACustom;

    if AAdjust and Assigned(FTypeDef) then
      AdjustValue(ADef);

    FTypeDef := ADef;

    if ACustom then
      FTypeDef.Temporary := true;
  end else begin
    FCustomDef := false;
    FTypeDef := nil;
  end;
end;

procedure TTopazObject.AdjustValue(const AType: TTopazTypeDefinition);
var
  ta, ts: TTopazTypeDefinition;
  dispchr: PChar = nil;
  dispwchr: PWideChar = nil;
  i: SizeInt;
  tab: TTopazNativeArray;
  obj: TTopazObject;
begin
  if not Assigned(FTypeDef) or not Assigned(AType) then exit;

  ta := AType.WithoutAlias;
  ts := FTypeDef.WithoutAlias;

  if (FData.Kind = okPChar) and (StrLen(FData.FPChar) > 0) then
    dispchr := FData.FPChar
  else if (FData.Kind = okPWideChar) and (StrLen(FData.FPWideChar) > 0) then
    dispwchr := FData.FPWideChar;

  case ta.Kind of
    dkBasic, dkEnum: begin
      case ta.PartBasic of
        okByte: FData.FByte := FData;
        okShortInt: FData.FShortInt := FData;
        okSmallInt: FData.FSmallInt := FData;
        okWord: FData.FWord := FData;
        okLongInt: FData.FLongInt := FData;
        okLongWord: FData.FLongWord := FData;
        okInt64: FData.FInt64 := FData;
        okQWord: FData.FQWord := FData;
        okBoolean: FData.FBoolean := FData;
        okChar: FData.FChar := FData;
        okWideChar: FData.FWideChar := FData;
        okAnsiString: FData.FAnsiString := FData;
        okWideString: FData.FWideString := FData;
        okRawByteString: FData.FRawByteString := FData;
        okUnicodeString: FData.FUnicodeString := FData;
        okPChar: FData.FPChar := FData;
        okPWideChar: FData.FPWideChar := FData;
        okSingle: FData.FSingle := FData;
        okDouble: FData.FDouble := FData;
        okCurrency: FData.FCurrency := FData;
        okEnum: FData.FEnumValue := FData;
      end;

      if dispchr <> nil then
        StrDispose(dispchr);
      if dispwchr <> nil then
        StrDispose(dispwchr);

      FData.Kind := ta.PartBasic;
    end;
    dkRange: begin
      case ta.PartRange.Kind of
        rvtInteger: FData.FRange := TTopazNativeRangeValue.Create(EnsureRange(AsSignedInteger, ta.PartRange.FILow, ta.PartRange.FIHigh));
        rvtDouble: FData.FRange := TTopazNativeRangeValue.Create(EnsureRange(AsFloat, ta.PartRange.FDLow, ta.PartRange.FDHigh));
        rvtChar: FData.FRange := TTopazNativeRangeValue.Create(EnsureRange(AsChar, ta.PartRange.FCLow, ta.PartRange.FCHigh));
        rvtString: FData.FRange := TTopazNativeRangeValue.Create(EnsureRange(AsString, ta.PartRange.FSLow, ta.PartRange.FSHigh));
      end;

      FData.Kind := okRange;
      FData.FRange.Kind := ta.PartRange.Kind;
      FData.FRange.FType := AType;
    end;
    dkArray: begin
      if ts.Kind <> dkArray then
        raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, UnicodeFormat(TOPAZ_RS_RUNTIME_INVALID_TYPECAST, [FTypeDef.Name, AType.Name]), TOPAZ_RUNTIME_INVALID_TYPECAST, FInterpreter);

      tab.Init(ts.PartArray);

      try
        for i := 0 to FData.FArray.Size-1 do begin
          obj := FData.FArray[i].OpCast(ts.PartArray);
          tab.Add(obj, true);
        end;
      except
        tab.Resize(0, Interpreter);
        raise;
      end;

      FData.FArray.Finalize;
      FData.FArray := tab;
    end;
    // todo cast instance (incref?)
    //else begin
    //  if Assigned(FInterpreter) then
    //    raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, UnicodeFormat(TOPAZ_RS_RUNTIME_INVALID_TYPECAST, [FTypeDef.Name, AType.Name]), TOPAZ_RUNTIME_INVALID_TYPECAST, FInterpreter)
    //  else
    //    raise ETopazRuntimeError.Create(TTopazSourcePosition.Empty, TTopazSourcePosition.Empty, UnicodeFormat(TOPAZ_RS_RUNTIME_INVALID_TYPECAST, [FTypeDef.Name, AType.Name]), TOPAZ_RUNTIME_INVALID_TYPECAST, nil);
    //end;
  end;
end;

function TTopazObject.AsString: UnicodeString;
var
  obj: TTopazObject;
begin
  case DataType of
    okInstance: begin
      try
        obj := OpCast(TTopazTypeDefinitions.Defaults['IOSTRING']);
        Result := obj.AsString;
        obj.Free;
      except
        on e: exception do begin
          if Assigned(obj) then obj.Free;
          Result := '$' {%H-}+ hexStr(FData.FInstance);
        end;
      end;
    end;
    okCallable: Result := '<callable "' + FData.FCallable.Name + '">';
    okPointer: Result := IfThen(Assigned(FData.FPointer), '$' + hexStr(FData.FPointer){%H-}, 'nil');
    okByte: Result := {%H-}IntToStr(FData.FByte);
    okShortInt: Result := {%H-}IntToStr(FData.FShortInt);
    okSmallInt: Result := {%H-}IntToStr(FData.FSmallInt);
    okWord: Result := {%H-}IntToStr(FData.FWord);
    okLongInt: Result := {%H-}IntToStr(FData.FLongInt);
    okLongWord: Result := {%H-}IntToStr(FData.FLongWord);
    okInt64: Result := {%H-}IntToStr(FData.FInt64);
    okQWord: Result := {%H-}IntToStr(FData.FQWord);
    okBoolean: Result := IfThen(FData.FBoolean, 'True', 'False');
    okChar: Result := FData{%H-}.FChar;
    okWideChar: Result := FData.FWideChar;
    okAnsiString: Result := FData{%H-}.FAnsiString;
    okWideString: Result := FData.FWideString;
    okRawByteString: Result := UTF8Decode(FData.FRawByteString);
    okUnicodeString: Result := FData.FUnicodeString;
    okPChar: Result := FData.FPChar;
    okPWideChar: Result := FData.FPWideChar;
    okSingle: Result := {%H-}FloatToStr(FData.FSingle, FInterpreter.LocalFormatSettings);
    okDouble: Result := {%H-}FloatToStr(FData.FDouble, FInterpreter.LocalFormatSettings);
    okCurrency: Result := {%H-}FloatToStr(FData.FCurrency, FInterpreter.LocalFormatSettings);
    okMetaClass: Result := FData.FMetaClass.Name;
    okRange: begin
      case FData.FRange.Kind of
        rvtInteger: Result := {%H-}IntToStr(FData.FRange.FIValue);
        rvtDouble: Result := {%H-}FloatToStr(FData.FRange.FDValue, FInterpreter.LocalFormatSettings);
        rvtChar: Result := FData.FRange{%H-}.FCValue;
        rvtString: Result := FData.FRange{%H-}.FSValue;
      end;
    end;
    okEnum: Result := {%H-}IntToStr(FData.FEnumValue);
    okArray: Result := FData.FArray.AsString;
    okType: Result := '<type "' + FData.FType.Name + '">';
    else if IsHolder then
      Result := TTopazSourceString('<holder "' + FData.FHolder.UnitName + '.' + FData.FHolder.ClassName + '">')
    else
      Result := '';
  end;
end;

function TTopazObject.AsBoolean: Boolean;
var
  obj: TTopazObject;
begin
  case DataType of
    okInstance: begin
      try
        obj := OpCast(TTopazTypeDefinitions.Defaults['BOOLEAN']);
        Result := obj.FData.FBoolean;
        obj.Free;
      except
        on e: exception do begin
          if Assigned(obj) then obj.Free;
          Result := Assigned(FData.FInstance);
        end;
      end;
    end;
    okCallable: Result := Assigned(FData.FCallable);
    okPointer: Result := Assigned(FData.FPointer);
    okByte: Result := FData.FByte <> 0;
    okShortInt: Result := FData.FShortInt <> 0;
    okSmallInt: Result := FData.FSmallInt <> 0;
    okWord: Result := FData.FWord <> 0;
    okLongInt: Result := FData.FLongInt <> 0;
    okLongWord: Result := FData.FLongWord <> 0;
    okInt64: Result := FData.FInt64 <> 0;
    okQWord: Result := FData.FQWord <> 0;
    okBoolean: Result := FData.FBoolean;
    okChar: Result := FData.FChar <> #0;
    okWideChar: Result := FData.FWideChar <> #0;
    okAnsiString: Result := Length(FData.FAnsiString) > 0;
    okWideString: Result := Length(FData.FWideString) > 0;
    okRawByteString: Result := Length(FData.FRawByteString) > 0;
    okUnicodeString: Result := Length(FData.FUnicodeString) > 0;
    okPChar: Result := Length(FData.FPChar) > 0;
    okPWideChar: Result := Length(FData.FPWideChar) > 0;
    okSingle: Result := FData.FSingle <> 0;
    okDouble: Result := FData.FDouble <> 0;
    okCurrency: Result := FData.FCurrency <> 0;
    okMetaClass: Result := true;
    okRange: begin
      case FData.FRange.Kind of
        rvtInteger: Result := FData.FRange.FIValue <> 0;
        rvtDouble: Result := FData.FRange.FDValue <> 0;
        rvtChar: Result := FData.FRange.FCValue <> #0;
        rvtString: Result := Length(FData.FRange.FSValue) > 0;
      end;
    end;
    okEnum: Result := FData.FEnumValue <> 0;
    okArray: Result := FData.FArray.Size > 0;
    else Result := false;
  end;
end;

function TTopazObject.AsFloat: Double;
var
  obj: TTopazObject;
begin
  case DataType of
    okInstance: begin
      try
        obj := OpCast(TTopazTypeDefinitions.Defaults['DOUBLE']);
        Result := obj.FData.FDouble;
        obj.Free;
      except
        on e: exception do begin
          if Assigned(obj) then obj.Free;
          Result := Double(FData.FInstance);
        end;
      end;
    end;
    okCallable: Result := Double(FData.FCallable);
    okPointer: Result := Double(FData.FPointer);
    okByte: Result := FData.FByte;
    okShortInt: Result := FData.FShortInt;
    okSmallInt: Result := FData.FSmallInt;
    okWord: Result := FData.FWord;
    okLongInt: Result := FData.FLongInt;
    okLongWord: Result := FData.FLongWord;
    okInt64: Result := FData.FInt64;
    okQWord: Result := FData.FQWord;
    okBoolean: Result := math.ifthen(FData.FBoolean, 1, 0);
    okChar: Result := Ord(FData.FChar);
    okWideChar: Result := Ord(FData.FWideChar);
    okAnsiString: Result := Length(FData.FAnsiString);
    okWideString: Result := Length(FData.FWideString);
    okRawByteString: Result := Length(FData.FRawByteString);
    okUnicodeString: Result := Length(FData.FUnicodeString);
    okPChar: Result := Length(FData.FPChar);
    okPWideChar: Result := Length(FData.FPWideChar);
    okSingle: Result := FData.FSingle;
    okDouble: Result := FData.FDouble;
    okCurrency: Result := FData.FCurrency;
    okMetaClass: Result := 0;
    okRange: begin
      case FData.FRange.Kind of
        rvtInteger: Result := FData.FRange.FIValue;
        rvtDouble: Result := FData.FRange.FDValue;
        rvtChar: Result := Ord(FData.FRange.FCValue);
        rvtString: Result := Length(FData.FRange.FSValue);
      end;
    end;
    okEnum: Result := FData.FEnumValue;
    okArray: Result := FData.FArray.Size;
    else Result := 0;
  end;
end;

function TTopazObject.AsSignedInteger: Int64;
var
  obj: TTopazObject;
begin
  case DataType of
    okInstance: begin
      try
        obj := OpCast(TTopazTypeDefinitions.Defaults['LONGINTEGER']);
        Result := obj.FData.FInt64;
        obj.Free;
      except
        on e: exception do begin
          if Assigned(obj) then obj.Free;
          Result := Int64(FData.FInstance);
        end;
      end;
    end;
    okCallable: Result := Int64(FData.FCallable);
    okPointer: Result := {%H-}Int64(FData.FPointer);
    okByte: Result := FData.FByte;
    okShortInt: Result := FData.FShortInt;
    okSmallInt: Result := FData.FSmallInt;
    okWord: Result := FData.FWord;
    okLongInt: Result := FData.FLongInt;
    okLongWord: Result := FData.FLongWord;
    okInt64: Result := FData.FInt64;
    okQWord: Result := FData.FQWord;
    okBoolean: Result := math.ifthen(FData.FBoolean, 1, 0);
    okChar: Result := Ord(FData.FChar);
    okWideChar: Result := Ord(FData.FWideChar);
    okAnsiString: Result := Length(FData.FAnsiString);
    okWideString: Result := Length(FData.FWideString);
    okRawByteString: Result := Length(FData.FRawByteString);
    okUnicodeString: Result := Length(FData.FUnicodeString);
    okPChar: Result := Length(FData.FPChar);
    okPWideChar: Result := Length(FData.FPWideChar);
    okSingle: Result := trunc(FData.FSingle);
    okDouble: Result := trunc(FData.FDouble);
    okCurrency: Result := trunc(FData.FCurrency);
    okMetaClass: Result := 0;
    okRange: begin
      case FData.FRange.Kind of
        rvtInteger: Result := FData.FRange.FIValue;
        rvtDouble: Result := trunc(FData.FRange.FDValue);
        rvtChar: Result := Ord(FData.FRange.FCValue);
        rvtString: Result := Length(FData.FRange.FSValue);
      end;
    end;
    okEnum: Result := FData.FEnumValue;
    okArray: Result := FData.FArray.Size;
    else Result := 0;
  end;
end;

function TTopazObject.AsUnsignedInteger: QWord;
var
  obj: TTopazObject;
begin
  case DataType of
    okInstance: begin
      try
        obj := OpCast(TTopazTypeDefinitions.Defaults['LONGNATURAL']);
        Result := obj.FData.FQWord;
        obj.Free;
      except
        on e: exception do begin
          if Assigned(obj) then obj.Free;
          Result := QWord(FData.FInstance);
        end;
      end;
    end;
    okCallable: Result := QWord(FData.FCallable);
    okPointer: Result := {%H-}QWord(FData.FPointer);
    okByte: Result := FData.FByte;
    okShortInt: Result := FData.FShortInt;
    okSmallInt: Result := FData.FSmallInt;
    okWord: Result := FData.FWord;
    okLongInt: Result := FData.FLongInt;
    okLongWord: Result := FData.FLongWord;
    okInt64: Result := FData.FInt64;
    okQWord: Result := FData.FQWord;
    okBoolean: Result := math.ifthen(FData.FBoolean, 1, 0);
    okChar: Result := Ord(FData.FChar);
    okWideChar: Result := Ord(FData.FWideChar);
    okAnsiString: Result := Length(FData.FAnsiString);
    okWideString: Result := Length(FData.FWideString);
    okRawByteString: Result := Length(FData.FRawByteString);
    okUnicodeString: Result := Length(FData.FUnicodeString);
    okPChar: Result := Length(FData.FPChar);
    okPWideChar: Result := Length(FData.FPWideChar);
    okSingle: Result := trunc(FData.FSingle);
    okDouble: Result := trunc(FData.FDouble);
    okCurrency: Result := trunc(FData.FCurrency);
    okMetaClass: Result := 0;
    okRange: begin
      case FData.FRange.Kind of
        rvtInteger: Result := FData.FRange.FIValue;
        rvtDouble: Result := trunc(FData.FRange.FDValue);
        rvtChar: Result := Ord(FData.FRange.FCValue);
        rvtString: Result := Length(FData.FRange.FSValue);
      end;
    end;
    okEnum: Result := FData.FEnumValue;
    okArray: Result := FData.FArray.Size;
    else Result := 0;
  end;
end;

function TTopazObject.AsChar: WideChar;
var
  obj: TTopazObject;
begin
  case DataType of
    okInstance: begin
      try
        obj := OpCast(TTopazTypeDefinitions.Defaults['WIDECHAR']);
        Result := obj.FData.FWideChar;
        obj.Free;
      except
        on e: exception do begin
          if Assigned(obj) then obj.Free;
          Result := WideChar(QWord(FData.FInstance));
        end;
      end;
    end;
    okCallable: Result := WideChar(QWord(FData.FCallable));
    okPointer: Result := WideChar({%H-}QWord(FData.FPointer));
    okByte: Result := WideChar(FData.FByte);
    okShortInt: Result := WideChar(FData.FShortInt);
    okSmallInt: Result := WideChar(FData.FSmallInt);
    okWord: Result := WideChar(FData.FWord);
    okLongInt: Result := WideChar(FData.FLongInt);
    okLongWord: Result := WideChar(FData.FLongWord);
    okInt64: Result := WideChar(FData.FInt64);
    okQWord: Result := WideChar(FData.FQWord);
    okBoolean: if FData.FBoolean then Result := WideChar(true) else Result := #0;
    okChar: Result := WideChar(Ord(FData.FChar));
    okWideChar: Result := WideChar(Ord(FData.FWideChar));
    okAnsiString: Result := WideChar(Length(FData.FAnsiString));
    okWideString: Result := WideChar(Length(FData.FWideString));
    okRawByteString: Result := WideChar(Length(FData.FRawByteString));
    okUnicodeString: Result := WideChar(Length(FData.FUnicodeString));
    okPChar: Result := WideChar(Length(FData.FPChar));
    okPWideChar: Result := WideChar(Length(FData.FPWideChar));
    okSingle: Result := WideChar(trunc(FData.FSingle));
    okDouble: Result := WideChar(trunc(FData.FDouble));
    okCurrency: Result := WideChar(trunc(FData.FCurrency));
    okMetaClass: Result := #0;
    okRange: begin
      case FData.FRange.Kind of
        rvtInteger: Result := WideChar(FData.FRange.FIValue);
        rvtDouble: Result := WideChar(trunc(FData.FRange.FDValue));
        rvtChar: Result := FData.FRange.FCValue;
        rvtString: Result := WideChar(Length(FData.FRange.FSValue));
      end;
    end;
    okEnum: Result := WideChar(FData.FEnumValue);
    okArray: Result := WideChar(FData.FArray.Size);
    else Result := #0;
  end;
end;

function TTopazObject.AsCString: Pointer;
begin
  case DataType of
    okPChar: Result := FData.FPChar;
    okPWideChar: Result := FData.FPWideChar;
    else Result := PWideChar(AsString());
  end;
end;

function TTopazObject.DataPtr: PTopazObjectData;
begin
  Result := @FData;
end;

class function TTopazObject.CreateDefault(const ATypeDef: TTopazTypeDefinition;
  const AInterpreter: TTopazInterpreter): TTopazObject;

  function IObj(obj: TTopazObject): TTopazObject;
  begin
    if Assigned(AInterpreter) then
      Result := AInterpreter.CreateObject(obj)
    else
      Result := obj;
  end;

var
  td: TTopazTypeDefinition;
  r: TTopazNativeRangeValue;
  tab: TTopazNativeArray;
begin
  td := ATypeDef.WithoutAlias;

  case td.Kind of
    dkClass, dkAuto: begin
      Result := IObj(TTopazObject.Create);
      Result.SetTypeDefinition(td, td.FTemporary);
    end;
    dkPointer: begin
      Result := IObj(TTopazObject.Create(TTopazNativePointer.Create));
      Result.SetTypeDefinition(td, td.FTemporary);
    end;
    dkArray: begin
      tab.Init(td.PartArray);
      Result := IObj(TTopazObject.Create(tab));
      Result.SetTypeDefinition(ATypeDef, ATypeDef.Temporary, false);
    end;
    dkMetaClass:
      Result := IObj(TTopazObject.Create(td.PartClass));
    dkEnum:
      Result := IObj(TTopazObject.Create(td.PartEnum.Get(0).Value, true, td));
    dkRange: begin
      case td.PartRange.Kind of
        rvtChar: r := TTopazNativeRangeValue.Create(td.PartRange.FCLow);
        rvtString: r := TTopazNativeRangeValue.Create(td.PartRange.FSLow);
        rvtInteger: r := TTopazNativeRangeValue.Create(td.PartRange.FILow);
        rvtDouble: r := TTopazNativeRangeValue.Create(td.PartRange.FDLow);
      end;
      r.FType := td;
      Result := IObj(TTopazObject.Create(r));
      Result.SetTypeDefinition(td, ATypeDef.Temporary);
    end;
    dkBasic:
      case td.FPartBasic of
        okByte: Result := IObj(TTopazObject.Create(Byte(0)));
        okShortInt: Result := IObj(TTopazObject.Create(ShortInt(0)));
        okSmallInt: Result := IObj(TTopazObject.Create(SmallInt(0)));
        okWord: Result := IObj(TTopazObject.Create(Word(0)));
        okLongInt: Result := IObj(TTopazObject.Create(LongInt(0)));
        okLongWord: Result := IObj(TTopazObject.Create(LongWord(0)));
        okInt64: Result := IObj(TTopazObject.Create(Int64(0)));
        okQWord: Result := IObj(TTopazObject.Create(QWord(0)));
        okBoolean: Result := IObj(TTopazObject.Create(false));
        okChar: Result := IObj(TTopazObject.Create(Char(#0)));
        okWideChar: Result := IObj(TTopazObject.Create(WideChar(#0)));
        okAnsiString: Result := IObj(TTopazObject.Create(AnsiString('')));
        okWideString: Result := IObj(TTopazObject.Create(WideString('')));
        okRawByteString: Result := IObj(TTopazObject.Create(RawByteString('')));
        okUnicodeString: Result := IObj(TTopazObject.Create(UnicodeString('')));
        okPChar: Result := IObj(TTopazObject.Create(PChar('')));
        okPWideChar: Result := IObj(TTopazObject.Create(PWideChar('')));
        okSingle: Result := IObj(TTopazObject.Create(Single(0)));
        okDouble: Result := IObj(TTopazObject.Create(Double(0)));
        okCurrency: Result := IObj(TTopazObject.Create(Currency(0)));
        else begin
          Result := IObj(TTopazObject.Create);
          Result.SetTypeDefinition(td, td.FTemporary);
        end;
      end;
  end;
end;

{ TTopazObjectElement }

constructor TTopazObjectElement.Create(const AKind: TTopazObjectElementKind
  );
begin
  inherited Create;

  HintDirectives := DefTopazHintDirectives;
  HintDirectivesKinds := [];
  Attributes.Init(TTopazTypeDefinitions.Defaults['TCUSTOMATTRIBUTE']);

  FElementKind := AKind;
  FIsLocal := false;

  if FElementKind = oeFunctions then
    FCallables := TTopazCallables.Create
  else
    FCallables := nil;
end;

destructor TTopazObjectElement.Destroy;
begin
  if Assigned(FCallables) then
    FCallables.Free;

  inherited Destroy;
end;

function TTopazObjectElement.AsVariable: TTopazVariable;
begin
  Result := self as TTopazVariable;
end;

function TTopazObjectElement.AsConstant: TTopazVariable;
begin
  Result := self as TTopazVariable;
end;

function TTopazObjectElement.AsType: TTopazTypeDefinition;
begin
  Result := self as TTopazTypeDefinition;
end;

function TTopazObjectElement.AsFunctions: TTopazCallables;
begin
  Result := FCallables;
end;

function TTopazObjectElement.AsProperty: TTopazProperty;
begin
  Result := self as TTopazProperty;
end;

function TTopazObjectElement.AsExtension: TTopazTypeExtension;
begin
  Result := self as TTopazTypeExtension;
end;

function TTopazObjectElement.AsNamespace: TTopazNamespace;
begin
  Result := self as TTopazNamespace;
end;

function TTopazObjectElement.IsVariable: Boolean;
begin
  Result := FElementKind = oeVar;
end;

function TTopazObjectElement.IsConstant: Boolean;
begin
  Result := FElementKind = oeConst;
end;

function TTopazObjectElement.IsType: Boolean;
begin
  Result := FElementKind = oeType;
end;

function TTopazObjectElement.IsFunctions: Boolean;
begin
  Result := FElementKind = oeFunctions;
end;

function TTopazObjectElement.IsProperty: Boolean;
begin
  Result := FElementKind = oeProperty;
end;

function TTopazObjectElement.IsExtension: Boolean;
begin
  Result := FElementKind = oeExtension;
end;

function TTopazObjectElement.IsNamespace: Boolean;
begin
  Result := FElementKind = oeNamespace;
end;

{ TTopazObjectElements }

function TTopazObjectElements.GetAliases: TTopazObjectElementsAliasMap;
begin
  if not Assigned(FAliases) then
    FAliases := TTopazObjectElementsAliasMap.Create();

  Result := FAliases;
end;

procedure TTopazObjectElements.AliasSafeRemove(
  var AElement: TTopazObjectElementsAliasMap.PTopazHashMapNode);
begin
  if AElement^.Value then
    Self.Eject(AElement^.Key);
end;

procedure TTopazObjectElements.CloneProc(const AElement: TTopazObjectElement;
  out AValue: TTopazObjectElement);
begin
  case AElement.ElementKind of
    oeVar: AValue := AElement.AsVariable.Clone;
    oeConst: AValue := AElement.AsConstant.Clone;
    oeType: AValue := AElement.AsType.Clone;
    //oeFunctions: AElement.AsFunctions.Clone;
    //oeProperty: AElement.AsProperty.Clone;
  end;
end;

function TTopazObjectElements.FindDefaultProperty: TTopazProperty;
begin
  Result := nil;
end;

constructor TTopazObjectElements.Create;
begin
  inherited Create;

  FAliases := nil;
end;

destructor TTopazObjectElements.Destroy;
begin
  if Assigned(FAliases) then begin
    FAliases.Foreach(@AliasSafeRemove);
    FAliases.Free;
  end;

  inherited Destroy;
end;

function TTopazObjectElements.HasAliases: Boolean;
begin
  Result := Assigned(FAliases);
end;

{ TTopazNativeRange }

constructor TTopazNativeRange.Create(const AIL, AIH: Int64);
begin
  Kind := rvtInteger;
  FILow := AIL;
  FIHigh := AIH;
end;

constructor TTopazNativeRange.Create(const ADL, ADH: Double);
begin
  Kind := rvtDouble;
  FDLow := ADL;
  FDHigh := ADH;
end;

constructor TTopazNativeRange.Create(const ACL, ACH: WideChar);
begin
  Kind := rvtChar;
  FCLow := ACL;
  FCHigh := ACH;
end;

constructor TTopazNativeRange.Create(const ASL, ASH: WideString);
begin
  Kind := rvtString;
  FSLow := ASL;
  FSHigh := ASH;
end;

function TTopazNativeRange.IsCompatibile(const AValue: TTopazNativeRangeValue
  ): Boolean;
begin
  Result := AValue.Kind = Kind;

  if Result then case Kind of
    rvtInteger: Result := (AValue.FIValue >= FILow) and (AValue.FIValue <= FIHigh);
    rvtDouble: Result := (AValue.FDValue >= FDLow) and (AValue.FDValue <= FDHigh);
    rvtChar: Result := (AValue.FCValue >= FCLow) and (AValue.FCValue <= FCHigh);
    rvtString: Result := (AValue.FSValue >= FSLow) and (AValue.FSValue <= FSHigh);
  end else if (Kind = rvtDouble) and (AValue.Kind = rvtInteger) then
    Result := (AValue.FIValue >= FDLow) and (AValue.FIValue <= FDHigh)
  else if (Kind = rvtString) and (AValue.Kind = rvtChar) then
    Result := (AValue.FCValue >= FSLow) and (AValue.FCValue <= FSHigh);
end;

function TTopazNativeRange.IsCompatibile(const AValue: TTopazNativeRange
  ): Boolean;
begin
  Result := Kind = AValue.Kind;

  if Result then case Kind of
    rvtInteger: Result := (FILow <= AValue.FILow) and (FIHigh >= AValue.FIHigh);
    rvtDouble: Result := (FDLow <= AValue.FDLow) and (FDHigh >= AValue.FDHigh);
    rvtChar: Result := (FCLow <= AValue.FCLow) and (FCHigh >= AValue.FCHigh);
    rvtString: Result := (FSLow <= AValue.FSLow) and (FSHigh >= AValue.FSHigh);
  end else if (Kind = rvtDouble) and (AValue.Kind = rvtInteger) then
    Result := (FDLow <= AValue.FILow) and (FDHigh >= AValue.FIHigh)
  else if (Kind = rvtString) and (AValue.Kind = rvtChar) then
    Result := (FSLow <= AValue.FCLow) and (FSHigh >= AValue.FCHigh);
end;

function TTopazNativeRange.IsCompatibile(const AValue: TTopazObject): Boolean;
var
  vi: Int64;
  vd: Double;
  vc: WideChar;
  vs: WideString;
begin
  Result := false;

  case Kind of
    rvtInteger: begin
      vi := AValue.AsSignedInteger;
      Result := (vi >= FILow) and (vi <= FIHigh);
    end;
    rvtDouble: begin
      vd := AValue.AsFloat;
      Result := (vd >= FDLow) and (vd <= FDHigh);
    end;
    rvtChar: begin
      vc := AValue.AsChar;
      Result := (vc >= FCLow) and (vc <= FCHigh);
    end;
    rvtString: begin
      vs := AValue.AsString;
      Result := (vs >= FSLow) and (vs <= FSHigh);
    end;
  end;
end;

function TTopazNativeRange.IsCompatibile(const ATypeDef: TTopazTypeDefinition
  ): Boolean;
begin
  case Kind of
    rvtInteger: Result := TTopazTypeDefinitions.Defaults['LONGINTEGER'].IsCompatibile(ATypeDef);
    rvtDouble: Result := TTopazTypeDefinitions.Defaults['DOUBLE'].IsCompatibile(ATypeDef);
    rvtChar: Result := TTopazTypeDefinitions.Defaults['WIDECHAR'].IsCompatibile(ATypeDef);
    rvtString: Result := TTopazTypeDefinitions.Defaults['WIDESTRING'].IsCompatibile(ATypeDef);
  end;
end;

{ TTopazNativeEnum }

function TTopazNativeEnum.ItemsCompare(const A, B: TTopazNativeEnumElement
  ): TValueSign;
begin
  if A.Value > B.Value then
    Result := 1
  else if A.Value < B.Value then
    Result := -1
  else
    Result := 0;
end;

function TTopazNativeEnum.IsCompatibile(const AElement: TTopazNativeEnumElement
  ): Boolean;
begin
  Result := Get(AElement.Value).Name = AElement.Name;
end;

procedure TTopazNativeEnum.Add(const AElement: TTopazNativeEnumElement);
type
  elements = specialize TTopazList<TTopazNativeEnumElement>;
var
  it: elements;
  el: TTopazNativeEnumElement;
begin
  el := Get(AElement.Value);
  if el <> Default(TTopazNativeEnumElement) then exit;

  it := elements.Create(Items);
  try
    it.Add(AElement);

    {$IF FPC_FULLVERSION >= 30200}
    it.Sort(@ItemsCompare);
    {$ELSE}
    it.Sort(elements.TTopazListCompareGlobal(@ItemsCompare));
    {$ENDIF}

    SetLength(Items, 0);
    Items := it.ArrayCopy;
  finally
    it.Free;
  end;
end;

function TTopazNativeEnum.Get(const AValue: Int64): TTopazNativeEnumElement;
var
  l, r, m: SizeInt;
begin
  Result := Default(TTopazNativeEnumElement);
  l := Low(Items);
  r := High(Items);

  while l <= r do begin
    m := l + (r - l) div 2;

    if Items[m].Value = AValue then
      exit(Items[m]);

    if Items[m].Value < AValue then
      l := m + 1
    else
      r := m - 1;
  end;
end;

function TTopazNativeEnum.LastIndex: SizeInt;
begin
  Result := High(Items);
end;

function TTopazNativeEnum.Ensure(const AValue: Int64): Int64;
begin
  if AValue < 0 then
    Result := 0
  else if AValue > High(Items) then
    Result := High(Items)
  else
    Result := AValue;
end;

{ TTopazTypeDefinition }

constructor TTopazTypeDefinition.CreateAlias(const AName: TTopazSourceString;
  const ATypeDef: TTopazTypeDefinition; const ATemp: Boolean);
begin
  inherited Create(oeType);

  FName := AName;
  FKind := dkAlias;
  FPartType := ATypeDef;
  FTemporary := ATemp;
  FRefCount := 1;
end;

constructor TTopazTypeDefinition.CreateClass(const AName: TTopazSourceString;
  const AClass: TTopazClass; const ATemp: Boolean);
begin
  inherited Create(oeType);

  FName := AName;
  FKind := dkClass;
  FPartClass := AClass;
  FTemporary := ATemp;
  FRefCount := 1;
end;

constructor TTopazTypeDefinition.CreatePointer;
begin
  inherited Create(oeType);

  FName := 'POINTER';
  FKind := dkPointer;
  FTemporary := false;
  FRefCount := 1;
end;

constructor TTopazTypeDefinition.CreateBasic(const AName: TTopazSourceString;
  const ABasic: TTopazObjectKind; const ATemp: Boolean);
begin
  inherited Create(oeType);

  FName := AName;
  FKind := dkBasic;
  FPartBasic := ABasic;
  FTemporary := ATemp;
  FRefCount := 1;
end;

constructor TTopazTypeDefinition.CreateArray(const AName: TTopazSourceString;
  const AArrayType: TTopazTypeDefinition; const ATemp: Boolean);
begin
  inherited Create(oeType);

  FName := AName;
  FKind := dkArray;
  FPartType := AArrayType;
  FTemporary := ATemp;
  FRefCount := 1;
end;

constructor TTopazTypeDefinition.CreateMetaClass(
  const AName: TTopazSourceString; const AClassType: TTopazClass;
  const ATemp: Boolean);
begin
  inherited Create(oeType);

  FName := AName;
  FKind := dkMetaClass;
  FPartClass := AClassType;
  FTemporary := ATemp;
  FRefCount := 1;
end;

constructor TTopazTypeDefinition.CreateRange(const AName: TTopazSourceString;
  const ARange: TTopazNativeRange; const ATemp: Boolean);
begin
  inherited Create(oeType);

  FName := AName;
  FKind := dkRange;
  FPartRange := ARange;
  FTemporary := ATemp;
  FRefCount := 1;
end;

constructor TTopazTypeDefinition.CreateEnum(const AName: TTopazSourceString;
  const AEnum: TTopazNativeEnum; const ATemp: Boolean);
begin
  inherited Create(oeType);

  FName := AName;
  FKind := dkEnum;
  FPartEnum := AEnum;
  FTemporary := ATemp;
  FRefCount := 1;
end;

constructor TTopazTypeDefinition.CreateRecord(const AName: TTopazSourceString;
  const ARecord: TTopazNativeRecordType; const ATemp: Boolean);
begin
  inherited Create(oeType);

  FName := AName;
  FKind := dkRecord;
  FPartRecord := ARecord;
  FTemporary := ATemp;
  FRefCount := 1;
end;

constructor TTopazTypeDefinition.CreateAuto;
begin
  inherited Create(oeType);

  FName := 'AUTO';
  FKind := dkAuto;
  FTemporary := false;
  FRefCount := 1;
end;

destructor TTopazTypeDefinition.Destroy;
begin
  if (FKind in [dkClass, dkMetaClass]) and Assigned(FPartClass) {and not FTemporary} then FPartClass.Free
  //else if Assigned(FPartPointer) and FTemporary then FPartPointer.DecRef
  else if (FKind = dkRecord) and Assigned(FPartRecord) then FPartRecord.Free;

  Attributes.Resize(0);

  inherited Destroy;
end;

function TTopazTypeDefinition.IsCompatibile(const ATypeDef: TTopazTypeDefinition
  ): Boolean;
var
  t1, t2: TTopazTypeDefinition;
begin
  Result := false;
  if not Assigned(ATypeDef) then exit;
  t1 := self.WithoutAlias;
  t2 := ATypeDef.WithoutAlias;

  if (t1.Kind = dkAuto) or (t2.Kind = dkAuto) then exit(true);

  if t1.Kind = t2.Kind then begin
    case t1.Kind of
      dkMetaClass, dkClass:
        Result := t1.FPartClass.IsCompatibile(t2.FPartClass);
      dkArray:
        Result := t1.FPartType.IsCompatibile(t2.FPartType);
      dkBasic:
        case t1.FPartBasic of
          okByte..okQWord:
            Result := t2.FPartBasic in [okByte..okQWord];  // int => int
          okSingle..okCurrency:
            Result := t2.FPartBasic in [okByte..okCurrency]; // float => float or int
          okChar, okWideChar:
            Result := t2.FPartBasic in [okChar, okWideChar];
          okAnsiString..okPWideChar:
            Result := t2.FPartBasic in [okChar..okPWideChar];
          else Result := t2.FPartBasic = t1.FPartBasic;
        end;
      dkEnum:
        Result := t1.Name = t2.Name;
      dkRange:
        Result := t1.FPartRange.IsCompatibile(t2.FPartRange);
      dkRecord:
        Result := t1.FPartRecord.Hash = t2.FPartRecord.Hash;
    end;
  end else if t1.Kind = dkRange then
    Result := t1.FPartRange.IsCompatibile(t2)
  else if t2.Kind = dkRange then
    Result := t2.FPartRange.IsCompatibile(t1)
  else Result := ((t1.Kind = dkPointer) and (t2.Kind = dkBasic) and
    (t2.FPartBasic in [okByte..okQWord]));
end;

function TTopazTypeDefinition.IsStrictCompatibile(
  const ATypeDef: TTopazTypeDefinition): Boolean;
var
  t1, t2: TTopazTypeDefinition;
begin
  if not Assigned(ATypeDef) then exit(false);
  Result := (ATypeDef.Name = Name) and (ATypeDef.Kind = Kind);

  if not Result then begin
    t1 := self.WithoutAlias;
    t2 := ATypeDef.WithoutAlias;

    if (t1.Kind = dkAuto) or (t2.Kind = dkAuto) then exit(true);

    if (t1 <> self) or (t2 <> ATypeDef) then
      Result := (t1.Kind = t2.Kind) and t1.IsStrictCompatibile(t2);
  end;
end;

function TTopazTypeDefinition.IsCompatibileForExternal: Boolean;
begin
  Result := WithoutAlias.FKind in [dkPointer, dkBasic, dkArray, dkEnum, dkRange, dkRecord];
end;

function TTopazTypeDefinition.IsCompatibileForRecord: Boolean;
begin
  Result := WithoutAlias.FKind in [dkPointer, dkBasic, dkEnum, dkRange, dkRecord];
end;

function TTopazTypeDefinition.WithoutAlias: TTopazTypeDefinition;
begin
  Result := self;
  while Result.Kind = dkAlias do Result := Result.PartType;
end;

function TTopazTypeDefinition.Clone: TTopazTypeDefinition;
begin
  Result := TTopazTypeDefinition.Create(oeType);
  Result.FTemporary := true;
  Result.FKind := FKind;
  Result.FName := FName;
  Result.FPartBasic := FPartBasic;
  if Assigned(Result.FPartClass) then
    Result.FPartClass := FPartClass.Clone
  else
    Result.FPartClass := nil;
  if Assigned(FPartType) then
    Result.FPartType := FPartType.Clone
  else
    Result.FPartType := nil;
  if Assigned(FPartRecord) then
    Result.FPartRecord := FPartRecord.Clone
  else
    Result.FPartRecord := nil;

  Result.FPartRange := FPartRange;
end;

function TTopazTypeDefinition.GetDefaultValue: TTopazObject;
begin
  Result := TTopazObject.CreateDefault(self);
end;

function TTopazTypeDefinition.IsSystem: Boolean;
begin
  Result := Pos(FName, 'SYSTEM') > 0;
end;

function TTopazTypeDefinition.SizeForPointer: SizeInt;
var
  typ: TTopazTypeDefinition;
begin
  Result := -1;

  typ := WithoutAlias;
  case typ.FKind of
    dkPointer:
      Result := SizeOf(Pointer);
    dkEnum:
      Result := SizeOf(Int64);
    dkRecord:
      Result := typ.FPartRecord.RealSize;
    dkRange:
      case typ.FPartRange.Kind of
        rvtInteger: Result := SizeOf(Int64);
        rvtDouble: Result := SizeOf(Double);
        rvtChar: Result := SizeOf(WideChar);
        rvtString: Result := SizeOf(WideString);
      end;
    dkBasic:
      case typ.FPartBasic of
        okByte:
          Result := SizeOf(Byte);
        okShortInt:
          Result := SizeOf(ShortInt);
        okSmallInt:
          Result := SizeOf(SmallInt);
        okWord:
          Result := SizeOf(Word);
        okLongInt:
          Result := SizeOf(LongInt);
        okLongWord:
          Result := SizeOf(LongWord);
        okInt64:
          Result := SizeOf(Int64);
        okQWord:
          Result := SizeOf(QWord);
        okSingle:
          Result := SizeOf(Single);
        okDouble:
          Result := SizeOf(Double);
        okCurrency:
          Result := SizeOf(Currency);
        okBoolean:
          Result := SizeOf(Boolean);
        okChar:
          Result := SizeOf(Char);
        okWideChar:
          Result := SizeOf(WideChar);
        okAnsiString:
          Result := SizeOf(AnsiString);
        okWideString:
          Result := SizeOf(WideString);
        okRawByteString:
          Result := SizeOf(RawByteString);
        okUnicodeString:
          Result := SizeOf(UnicodeString);
        okPChar:
          Result := SizeOf(PChar);
        okPWideChar:
          Result := SizeOf(PWideChar);
      end;
  end;
end;

procedure TTopazTypeDefinition.IncRef;
begin
  InterlockedIncrement64(FRefCount);
end;

procedure TTopazTypeDefinition.DecRef;
begin
  if InterLockedDecrement64(FRefCount) <= 0 then Free;
end;

{ TTopazTypeDefinitionList }

constructor TTopazTypeDefinitionList.CreateTemp(const AObjects: TTopazObjects);
var
  i: SizeInt;
begin
  inherited Create;

  FOnElementFree := nil;
  for i := 0 to AObjects.Size-1 do
    Add(AObjects[i].TypeDefinition);
end;

class function TTopazTypeDefinitionList.EmptyList: TTopazTypeDefinitionList;
begin
  Result := FEmptyList;
end;

{ TTopazTypeDefinitions }

constructor TTopazTypeDefinitions.CreateTemp(const AObjects: TTopazObjects);
var
  i: SizeInt;
begin
  inherited Create;

  for i := 0 to AObjects.Size-1 do
    Self[AObjects[i].TypeDefinition.Name] := AObjects[i].TypeDefinition;
end;

procedure TTopazTypeDefinitions.ResetDefaults;
begin
  Clear;

  // basic types
  Self['POINTER'] := TTopazTypeDefinition.CreatePointer;
  Self['TINYINTEGER'] := TTopazTypeDefinition.CreateBasic('TINYINTEGER', okShortInt);
  Self['TINYNATURAL'] := TTopazTypeDefinition.CreateBasic('TINYNATURAL', okByte);
  Self['SMALLINTEGER'] := TTopazTypeDefinition.CreateBasic('SMALLINTEGER', okSmallInt);
  Self['SMALLNATURAL'] := TTopazTypeDefinition.CreateBasic('SMALLNATURAL', okWord);
  Self['INTEGER'] := TTopazTypeDefinition.CreateBasic('INTEGER', okLongInt);
  Self['NATURAL'] := TTopazTypeDefinition.CreateBasic('NATURAL', okLongWord);
  Self['LONGINTEGER'] := TTopazTypeDefinition.CreateBasic('LONGINTEGER', okInt64);
  Self['LONGNATURAL'] := TTopazTypeDefinition.CreateBasic('LONGNATURAL', okQWord);
  Self['SINGLE'] := TTopazTypeDefinition.CreateBasic('SINGLE', okSingle);
  Self['DOUBLE'] := TTopazTypeDefinition.CreateBasic('DOUBLE', okDouble);
  Self['CURRENCY'] := TTopazTypeDefinition.CreateBasic('CURRENCY', okCurrency);
  Self['BOOLEAN'] := TTopazTypeDefinition.CreateBasic('BOOLEAN', okBoolean);
  Self['CHAR'] := TTopazTypeDefinition.CreateBasic('CHAR', okChar);
  Self['WIDECHAR'] := TTopazTypeDefinition.CreateBasic('WIDECHAR', okWideChar);
  Self['ANSISTRING'] := TTopazTypeDefinition.CreateBasic('ANSISTRING', okAnsiString);
  Self['WIDESTRING'] := TTopazTypeDefinition.CreateBasic('WIDESTRING', okWideString);
  Self['RAWBYTESTRING'] := TTopazTypeDefinition.CreateBasic('RAWBYTESTRING', okRawByteString);
  Self['UNICODESTRING'] := TTopazTypeDefinition.CreateBasic('UNICODESTRING', okUnicodeString);
  Self['CSTRING'] := TTopazTypeDefinition.CreateBasic('CSTRING', okPChar);
  Self['CWIDESTRING'] := TTopazTypeDefinition.CreateBasic('CWIDESTRING', okPWideChar);
  Self['DELEGATE'] := TTopazTypeDefinition.CreateBasic('DELEGATE', okCallable);

  // aliases
  Self['STRING'] := TTopazTypeDefinition.CreateAlias('STRING', Self['ANSISTRING']);
  Self['IOSTRING'] := TTopazTypeDefinition.CreateAlias('IOSTRING', Self['UNICODESTRING']);
  Self['UNICODECHAR'] := TTopazTypeDefinition.CreateAlias('UNICODECHAR', Self['WIDECHAR']);

  // classes
  Self['OBJECT'] := TTopazTypeDefinition.CreateClass('OBJECT', TTopazClassObject.Create);
  Self['AUTO'] := TTopazTypeDefinition.CreateAuto;
  Self['EXCEPTION'] := TTopazTypeDefinition.CreateClass('EXCEPTION', TTopazClassException.Create);
  Self['ATTRIBUTE'] := TTopazTypeDefinition.CreateClass('ATTRIBUTE', TTopazClassTCustomAttribute.Create);

  // metaclasses
  Self['TCLASS'] := TTopazTypeDefinition.CreateMetaClass('TCLASS', TTopazClassObject.Create);

  // arrays
  Self['TSTRINGARRAY'] := TTopazTypeDefinition.CreateArray('TSTRINGARRAY', Self['STRING']);
  Self['TCHARARRAY'] := TTopazTypeDefinition.CreateArray('TCHARARRAY', Self['CHAR']);
  Self['TWIDECHARARRAY'] := TTopazTypeDefinition.CreateArray('TWIDECHARARRAY', Self['WIDECHAR']);
  Self['TTINYNATURALARRAY'] := TTopazTypeDefinition.CreateArray('TTINYNATURALARRAY', Self['TINYNATURAL']);
  Self['TINTEGERARRAY'] := TTopazTypeDefinition.CreateArray('TINTEGERARRAY', Self['INTEGER']);
  Self['TDOUBLEARRAY'] := TTopazTypeDefinition.CreateArray('TDOUBLEARRAY', Self['DOUBLE']);
  Self['TATTRIBUTEARRAY'] := TTopazTypeDefinition.CreateArray('TATTRIBUTEARRAY', Self['TCUSTOMATTRIBUTE']);
  Self['TBYTES'] := TTopazTypeDefinition.CreateArray('TBYTES', Self['TINYNATURAL']);
  Self['TAUTOARRAY'] := TTopazTypeDefinition.CreateArray('TAUTOARRAY', Self['AUTO']);
end;

class function TTopazTypeDefinitions.IsDefault(const AName: TTopazSourceString
  ): Boolean;
var
  x: TTopazTypeDefinition;
begin
  Result := FDefs.FindOnly(AName, x);
end;

{ TTopazTypeExtension }

constructor TTopazTypeExtension.Create(const AName,
  ATypeName: TTopazSourceString);
begin
  inherited Create(oeExtension);

  FName := AName;
  FTypeName := ATypeName;
  FElements := TTopazObjectElements.Create;
end;

destructor TTopazTypeExtension.Destroy;
begin
  FElements.Free;

  inherited Destroy;
end;

{ TTopazTypeExtensionsHolder }

constructor TTopazTypeExtensionsHolder.Create(
  const AData: TTopazTypeExtensionArray; const ABaseObject: TTopazObject;
  const AElementName: TTopazSourceString);
begin
  inherited Create(AData);

  FBaseObject := ABaseObject;
  FElementName := AElementName;
end;

{ TTopazNamespace }

constructor TTopazNamespace.Create(const AName, APath: TTopazSourceString;
  const AContext: TTopazContext);
begin
  inherited Create(oeNamespace);

  FName := TopazUpperCase(AName);
  FPath := APath;
  FContext := AContext;
end;

destructor TTopazNamespace.Destroy;
begin
  if Assigned(FContext) and FContext.Imported then
    FContext.Free;

  inherited Destroy;
end;

{ TTopazCallable }

function TTopazCallable.IsCompatibile(const AParams: TTopazTypeDefinitionArray;
  const ARefs: array of Boolean; AInterpreter: TTopazInterpreter;
  AThread: TThread; AReadyRefs: TBooleanArray;
  AReadyTypes: TTopazTypeDefinitionArray): Boolean;
var
  prefs: TBooleanArray absolute AReadyRefs;
  pdefs: TTopazTypeDefinitionArray absolute AReadyTypes;
  vargc: boolean;
  i: SizeInt;
begin
  try
    vargc := not (not self.IsVarArgs and ((Length(AParams) < RequiredParamsCount) or (Length(AParams) > ParamsCount)));
    Result := (Length(AParams) >= Length(pdefs)) or vargc;

    for i := 0 to Length(AParams)-1 do begin
      if not Result then break;

      if i >= Length(pdefs) then begin
        if not vargc then begin
          Result := false;
          break;
        end else Result := true;
      end else
        Result := (AParams[i].IsCompatibile(pdefs[i]) or pdefs[i].IsCompatibile(AParams[i])) and RefCompatibile(prefs[i], ARefs[i]);
    end;
  except
    on Exception do Result := false;
  end;
end;

function TTopazCallable.IsStrictCompatibile(
  const AParams: TTopazTypeDefinitionArray; const ARefs: array of Boolean;
  AInterpreter: TTopazInterpreter; AThread: TThread; AReadyRefs: TBooleanArray;
  AReadyTypes: TTopazTypeDefinitionArray): Boolean;
var
  prefs: TBooleanArray absolute AReadyRefs;
  pdefs: TTopazTypeDefinitionArray absolute AReadyTypes;
  vargc: boolean;
  i: SizeInt;
begin
  try
    vargc := not (not self.IsVarArgs and ((Length(AParams) < RequiredParamsCount) or (Length(AParams) > ParamsCount)));
    Result := (Length(AParams) >= Length(pdefs)) or vargc;

    for i := 0 to Length(AParams)-1 do begin
      if not Result then break;

      if i >= Length(pdefs) then begin
        if not vargc then begin
          Result := false;
          break;
        end else Result := true;
      end else
        Result := (AParams[i].IsStrictCompatibile(pdefs[i]) or pdefs[i].IsStrictCompatibile(AParams[i])) and RefCompatibile(prefs[i], ARefs[i]);
    end;
  except
    on Exception do Result := false;
  end;
end;

constructor TTopazCallable.Create(const AKind: TTopazCallableKind);
begin
  inherited Create;

  FKind := AKind;
  HintDirectives := DefTopazHintDirectives;
  HintDirectivesKinds := [];
  Attributes.Init(TTopazTypeDefinitions.Defaults['TCUSTOMATTRIBUTE']);
  FCloned := false;
  FBinded := false;
end;

destructor TTopazCallable.Destroy;
begin
  Attributes.Resize(0);

  inherited Destroy;
end;

function TTopazCallable.Clone: TTopazCallable;
begin
  Result := TTopazCallable.Create(FKind){%H-};
  Result.HintDirectives := HintDirectives;
  Result.HintDirectivesKinds := HintDirectivesKinds;
  Result.FCloned := true;
end;

function TTopazCallable.IsGeneric: Boolean;
begin
  Result := false;
end;

function TTopazCallable.IsAsync: Boolean;
begin
  Result := false;
end;

function TTopazCallable.IsVarArgs: Boolean;
begin
  Result := false;
end;

function TTopazCallable.IsStatic: Boolean;
begin
  Result := false;
end;

function TTopazCallable.IsAbstract: Boolean;
begin
  Result := false;
end;

function TTopazCallable.IsExternal: Boolean;
begin
  Result := false;
end;

function TTopazCallable.IsOperator: Boolean;
begin
  Result := false;
end;

function TTopazCallable.IsProcedure: Boolean;
begin
  Result := false;
end;

function TTopazCallable.IsLocal: Boolean;
begin
  Result := false;
end;

function TTopazCallable.IsConstructor: Boolean;
begin
  Result := false;
end;

function TTopazCallable.RefCompatibile(ARefBase, ARefToCheck: Boolean): Boolean;
begin
  if ARefBase then
    Result := ARefToCheck
  else
    Result := true;
end;

function TTopazCallable.IsCompatibile(const ACallable: TTopazCallable;
  AInterpreter: TTopazInterpreter; AThread: TThread; const AStrict: Boolean
  ): Boolean;
var
  prefs_this, prefs_other: TBooleanArray;
  pdefs_this, pdefs_other: TTopazTypeDefinitionArray;
begin
  try
    prefs_this := ParamsRefs;
    prefs_other := ACallable.ParamsRefs;
    pdefs_this := ParamsTypes(AInterpreter, [], AThread);
    pdefs_other := ACallable.ParamsTypes(AInterpreter, [], AThread);

    if AStrict then
      Result := IsStrictCompatibile(pdefs_other, prefs_other, AInterpreter, AThread, prefs_this, pdefs_this)
    else
      Result := IsCompatibile(pdefs_other, prefs_other, AInterpreter, AThread, prefs_this, pdefs_this);
  except
    on Exception do Result := false;
  end;
end;

function TTopazCallable.IsCompatibile(const AParams,
  AGenerics: TTopazTypeDefinitionArray; const ARefs: array of Boolean;
  AInterpreter: TTopazInterpreter; AThread: TThread): Boolean;
var
  prefs: TBooleanArray;
  pdefs: TTopazTypeDefinitionArray;
begin
  try
    prefs := ParamsRefs;
    pdefs := ParamsTypes(AInterpreter, AGenerics, AThread);
    Result := IsCompatibile(AParams, ARefs, AInterpreter, AThread, prefs, pdefs);
  except
    on Exception do Result := false;
  end;
end;

function TTopazCallable.IsStrictCompatibile(const AParams,
  AGenerics: TTopazTypeDefinitionArray; const ARefs: array of Boolean;
  AInterpreter: TTopazInterpreter; AThread: TThread): Boolean;
var
  prefs: TBooleanArray;
  pdefs: TTopazTypeDefinitionArray;
begin
  try
    prefs := ParamsRefs;
    pdefs := ParamsTypes(AInterpreter, AGenerics, AThread);
    Result := IsStrictCompatibile(AParams, ARefs, AInterpreter, AThread, prefs, pdefs);
  except
    on Exception do Result := false;
  end;
end;

{ TTopazCallables }

function TTopazCallables.FindBest(const AParams,
  AGenerics: TTopazTypeDefinitionArray; const ARefs: array of Boolean;
  AInterpreter: TTopazInterpreter; AThread: TThread): TTopazCallable;
var
  i: SizeInt;
begin
  Result := nil;

  try
    for i := Count-1 downto 0 do begin
      if Item[i].IsStrictCompatibile(AParams, AGenerics, ARefs, AInterpreter, AThread) then
        exit(Item[i])
      else if Item[i].IsCompatibile(AParams, AGenerics, ARefs, AInterpreter, AThread) then
        Result := Item[i];
    end;
  except
    on Exception do begin
      Result := nil;
      raise;
    end;
  end;
end;

function TTopazCallables.HasCallable(AName: TTopazSourceString): Boolean;
var
  i: SizeInt;
begin
  Result := false;

  for i := 0 to Count-1 do
    if Item[i].Name = AName then
      exit(true);
end;

function TTopazCallables.AddCallable(ACallable: TTopazCallable;
  AInterpreter: TTopazInterpreter; AThread: TThread): Boolean;
var
  func: TTopazFunction absolute ACallable;
  i: SizeInt;
begin
  Result := false;

  if not (ACallable is TTopazFunction) then begin
    Add(ACallable);
    exit(true);
  end;

  for i := Count-1 downto 0 do begin
    if func.IsCompatibile(Item[i], AInterpreter, AThread, true) then begin
      if Item[i].IsAbstract then begin
        Item[i].Free;
        Item[i] := func;
        Result := true;
      end;
      exit;
    end;
  end;

  Add(ACallable);
  Result := true;
end;

{ TTopazProperty }

constructor TTopazProperty.Create(const AName: TTopazSourceString;
  const AKind: TTopazClass; const AGetter, ASetter: TTopazCallable;
  const ADef: Boolean; const AParamsCount: SizeInt);
begin
  inherited Create(oeProperty);

  Name := AName;
  Kind := AKind;
  Getter := AGetter;
  Setter := ASetter;
  IsDefault := ADef;
  ParamsCount := AParamsCount;
  HintDirectives := DefTopazHintDirectives;
  HintDirectivesKinds := [];
end;

destructor TTopazProperty.Destroy;
begin
  if Assigned(Getter) then Getter.Free;
  if Assigned(Setter) then Setter.Free;
  Attributes.Resize(0);

  inherited Destroy;
end;

{ TTopazProperties }

function TTopazProperties.FindDefault: TTopazProperty;
var
  prop: TTopazProperty absolute Result;

  procedure RecursiveFind(const ANode: TTopazMapNodeFor);
  begin
    if not Assigned(ANode) or Assigned(prop) then exit;

    if ANode.Pair.Value.IsDefault then begin
      prop := ANode.Pair.Value;
      exit;
    end;

    if not Assigned(prop) then
      RecursiveFind(ANode.Left);
    if not Assigned(prop) then
      RecursiveFind(ANode.Right);
  end;

begin
  Result := nil;
  RecursiveFind(Root);
end;

{ TTopazVariable }

constructor TTopazVariable.Create(const AName: TTopazSourceString;
  const AValue: TTopazObject; const AConst: Boolean;
  const AVisibility: TTopazVisibilityLevel; AIncSetRef: Boolean);
begin
  if AConst then
    inherited Create(oeConst)
  else
    inherited Create(oeVar);

  FName := AName;
  FValue := AValue;
  FIsConst := AConst;
  FVisibility := AVisibility;

  HintDirectives := DefTopazHintDirectives;
  HintDirectivesKinds := [];

  if Assigned(FValue) and AIncSetRef then
    FValue.IncSetRef;
end;

destructor TTopazVariable.Destroy;
begin
  if Assigned(FValue) and (FValue.FValidMark = TOPAZ_VALID_MARK) and (FValue.RefCount > 0) and (FValue.SetCount > 0) then begin
    try
      FValue.DecSetRef;
      FValue.DecRef;
    except
      //.
    end;
  end;

  inherited Destroy;
end;

function TTopazVariable.Clone: TTopazVariable;
begin
  Result := TTopazVariable.Create(FName, FValue, FIsConst, FVisibility);

  if Assigned(FValue) then begin
    FValue.IncSetRef;
    FValue.IncRef;
  end;

  Result.HintDirectives := HintDirectives;
  Result.HintDirectivesKinds := HintDirectivesKinds;
end;

{ TTopazVariableMap }

procedure TTopazVariableMap.IncRefsForeach(const ANode: TTopazMapNodeFor);
begin
  ANode.Pair.Value.Value.IncRef;
end;

procedure TTopazVariableMap.DecRefsForeach(const ANode: TTopazMapNodeFor);
begin
  ANode.Pair.Value.Value.DecRef;
end;

procedure TTopazVariableMap.IncSetRefsForeach(const ANode: TTopazMapNodeFor);
begin
  ANode.Pair.Value.Value.IncSetRef;
end;

procedure TTopazVariableMap.DecSetRefsForeach(const ANode: TTopazMapNodeFor);
begin
  ANode.Pair.Value.Value.DecSetRef;
end;

procedure TTopazVariableMap.CloneProc(const ANode: TTopazMapNodeFor; out
  AValue: TTopazVariable);
begin
  AValue := ANode.Pair.Value.Clone;
end;

procedure TTopazVariableMap.IncRefs;
begin
  Foreach(@IncRefsForeach);
end;

procedure TTopazVariableMap.DecRefs;
begin
  Foreach(@DecRefsForeach);
end;

procedure TTopazVariableMap.IncSetRefs;
begin
  Foreach(@IncSetRefsForeach);
end;

procedure TTopazVariableMap.DecSetRefs;
begin
  Foreach(@DecSetRefsForeach);
end;

{ TTopazFunctionListMap }

function TTopazFunctionListMap.DefaultInsertValue: TTopazCallables;
begin
  Result := TTopazCallables.Create;
end;

{ TTopazClass }

function TTopazClass.GetDestructor: TTopazCallable;
var
  c: TTopazObjectElement;
begin
  c := FElements.Find('DESTROY');

  if not Assigned(c) or not c.IsFunctions or c.AsFunctions.Empty then
    Result := nil
  else
    Result := c.AsFunctions.Item[0];
end;

constructor TTopazClass.Create(const AName: TTopazSourceString;
  const AAncestor: TTopazClass; const ANative: Boolean);
begin
  inherited Create(ckClass);

  FName := AName;
  FAncestor := AAncestor;
  FNative := ANative;
  FSealed := false;

  FInterfaces := TTopazClasses.Create;
  FGenerics := TTopazTypeDefinitions.Create; // map of aliases
  FElements := TTopazObjectElements.Create;
end;

destructor TTopazClass.Destroy;
begin
  //if Assigned(FAncestor) then FAncestor.Free;

  FInterfaces.Free;
  FGenerics.Free;
  FElements.Free;

  inherited Destroy;
end;

function TTopazClass.Clone: TTopazClass;
begin                                 // ancestor clone?
  Result := TTopazClass.Create(FName, FAncestor, FNative);
  //...
  raise Exception.Create('not implemented');
end;

function TTopazClass.DefaultProperty: TTopazProperty;
var
  p: TTopazClass;
  prop: TTopazProperty;
begin
  Result := nil;
  p := self;

  repeat
    prop := p.FElements.FindDefaultProperty();

    if Assigned(prop) then
      exit(prop);

    p := p.FAncestor;
  until not Assigned(p);
end;

function TTopazClass.AsString: TTopazSourceString;
begin
  Result := '<class "' + FName + '">';
end;

function TTopazClass.Name: TTopazSourceString;
begin
  Result := FName;
end;

function TTopazClass.ParamsCount: SizeInt;
begin
  Result := 0;
end;

function TTopazClass.RequiredParamsCount: SizeInt;
begin
  Result := 0;
end;

function TTopazClass.ParamsTypes(AInterpreter: TTopazInterpreter;
  AGenerics: TTopazTypeDefinitionArray; AThread: TThread
  ): TTopazTypeDefinitionArray;
begin
  Result := nil;
end;

function TTopazClass.ParamsRefs: TBooleanArray;
begin
  Result := nil;
end;

function TTopazClass.ReturnType(AInterpreter: TTopazInterpreter;
  AThread: TThread): TTopazTypeDefinition;
begin
  Result := TTopazTypeDefinitions.Defaults['TCLASS'];
end;

function TTopazClass.BindSelf(const AInstance: TTopazClassInstance
  ): TTopazCallable;
begin
  Result := self;
end;

function TTopazClass.BindSelf(const AObject: TTopazObject): TTopazCallable;
begin
  Result := self;
end;

function TTopazClass.Invoke(var AInterpreter: TTopazInterpreter;
  AThread: TThread; AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition): TTopazObject;
begin
  Result := nil;
  raise ETopazRuntimeError.Create(AInterpreter.StartPos, AInterpreter.EndPos, TOPAZ_RS_RUNTIME_INVALID_CALL, TOPAZ_RUNTIME_INVALID_CALL, AInterpreter);
end;

procedure TTopazClass.InitFields(AInstance: TTopazClassInstance);
begin
  //
end;

procedure TTopazClass.InitFieldsSetRefs(AInstance: TTopazClassInstance);
begin
  AInstance.FFields.IncSetRefs;
end;

function TTopazClass.FindProperty(const AName: TTopazSourceString
  ): TTopazProperty;
var
  p: TTopazClass;
  el: TTopazObjectElement;
begin
  Result := nil;
  p := self;

  repeat
    if p.FElements.FindOnly(AName, el) and el.IsProperty then
      exit(el.AsProperty);

    if Assigned(p.FAncestor) then
      p := p.FAncestor
    else
      p := nil;
  until not Assigned(p);
end;

function TTopazClass.FindOperator(const AKind: TTopazSourceString;
  const AParams: array of TTopazTypeDefinition; const ARefs: array of Boolean;
  const AReturnType: TTopazTypeDefinition; AInterpreter: TTopazInterpreter;
  AThread: TThread): TTopazCallable;
var
  i: SizeInt;
  funcs: TTopazCallables;
  p: TTopazClass;
  el: TTopazObjectElement;
begin
  Result := nil;
  p := self;

  repeat
    if p.FElements.FindOnly(AKind, el) and el.IsFunctions then
      funcs := el.AsFunctions;
      for i := funcs.Count-1 downto 0 do begin
        if funcs[i].ReturnType(AInterpreter, AThread).IsStrictCompatibile(AReturnType) and funcs[i].IsStrictCompatibile(TypeDefsArray(AParams), nil, ARefs, AInterpreter, AThread) then
          exit(funcs[i]);
        if not Assigned(Result) and funcs[i].ReturnType(AInterpreter, AThread).IsCompatibile(AReturnType) and funcs[i].IsCompatibile(TypeDefsArray(AParams), nil, ARefs, AInterpreter, AThread) then
          Result := funcs[i];
      end;

    if Assigned(p.FAncestor) then
      p := p.FAncestor
    else
      p := nil;
  until not Assigned(p);
end;

function TTopazClass.FindFunction(const AName: TTopazSourceString;
  const AParams: array of TTopazTypeDefinition; const ARefs: array of Boolean;
  AInterpreter: TTopazInterpreter; AThread: TThread;
  const ALevel: TTopazVisibilityLevel): TTopazCallable;
var
  funcs: TTopazCallables;
  i: SizeInt;
  p: TTopazClass;
  lvl: TTopazVisibilityLevel;
  el: TTopazObjectElement;
begin
  Result := nil;
  p := self;
  lvl := ALevel;

  repeat
    if p.FElements.FindOnly(AName, el) and el.IsFunctions then begin
      funcs := el.AsFunctions;
      for i := funcs.Count-1 downto 0 do begin // od ostatnich do najstarszych
        if funcs[i].IsStrictCompatibile(TypeDefsArray(AParams), nil, ARefs, AInterpreter, AThread) then exit(funcs[i]); // exactly the same
        if not Assigned(Result) and funcs[i].IsCompatibile(TypeDefsArray(AParams), nil, ARefs, AInterpreter, AThread) then Result := funcs[i];
      end;
    end;

    if lvl = vlPrivate then
      lvl := vlProtected; // prywatne metody dostępne są tylko dla danej klasy

    if Assigned(p.FAncestor) then
      p := p.FAncestor
    else
      p := nil;
  until not Assigned(p);
end;

function TTopazClass.GetMember(const AName: TTopazSourceString
  ): TTopazObjectElement;
var
  p: TTopazClass;
begin
  Result := nil;
  p := self;

  repeat
    if p.FElements.FindOnly(AName, Result) then exit;

    if Assigned(p.FAncestor) then
      p := p.FAncestor
    else
      p := nil;
  until not Assigned(p);
end;

function TTopazClass.MemberExists(const AName: TTopazSourceString): Boolean;
begin
  Result := Assigned(GetMember(AName));
end;

function TTopazClass.IsCompatibile(AClass: TTopazClass): Boolean;
var
  p: TTopazClass;
begin
  Result := false;
  if not Assigned(AClass) then exit;
  if self = AClass then exit(true);
  p := self;

  repeat
    if p = AClass then exit(true);

    if Assigned(p.FAncestor) then
      p := p.FAncestor
    else
      p := nil;
  until not Assigned(p);

  p := AClass;

  repeat
    if p = self then exit(true);

    if Assigned(p.FAncestor) then
      p := p.FAncestor
    else
      p := nil;
  until not Assigned(p);
end;

{ TTopazClassInstance }

constructor TTopazClassInstance.Create(const AType: TTopazClass;
  const AInterpreter: TTopazInterpreter);
begin
  inherited Create;

  FClassType := AType;
  FFields := TTopazVariableMap.Create;
  FClassType.InitFields(self);
  FClassType.InitFieldsSetRefs(self);
  FInterpreter := AInterpreter;
end;

destructor TTopazClassInstance.Destroy;
var
  p: TTopazClass;
  c: TTopazCallable; // chyba niech zostanie klasa a nie interfejs
begin
  p := FClassType;

  repeat
    c := p.&Destructor;

    if Assigned(c) then begin
      c := c.BindSelf(self);
      c.Invoke(FInterpreter, nil, [], [], [], []).DecRef;
    end;

    if Assigned(p.FAncestor) then
      p := p.FAncestor
    else
      p := nil;
  until not Assigned(p);

  FFields.Free;

  inherited Destroy;
end;

function TTopazClassInstance.Clone: TTopazClassInstance;
begin

end;

function TTopazClassInstance.GetPart(AName: TTopazSourceString;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const ALevel: TTopazVisibilityLevel; const AAcceptsAbstract: Boolean
  ): TTopazObject;
var
  prop: TTopazProperty;
  func: TTopazCallable;
  funcs: TTopazCallables;
  field: TTopazVariable;
  el: TTopazObjectElement;
begin
  Result := nil;
  AName := TopazUpperCase(AName);

  prop := FClassType.FindProperty(AName);
  if Assigned(prop) then
    if Assigned(prop.Getter) then
      exit(FInterpreter.CreateObject(TTopazObject.Create(prop.Getter.BindSelf(self), true)))
    else
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_NO_PROPERTY_ACCESS, TOPAZ_RUNTIME_NO_PROPERTY_ACCESS, FInterpreter);

  if FFields.FindOnly(AName, field) then
    exit(field.Value);

  func := FClassType.FindFunction(AName, TypeDefsArray(AParams), ARefs, FInterpreter, nil, ALevel);
  if Assigned(func) then
    exit(FInterpreter.CreateObject(TTopazObject.Create(func.BindSelf(self), true)));

  el := FClassType.FElements.Find(AName);
  if Assigned(el) then case el.ElementKind of
    oeType: exit(FInterpreter.CreateObject(TTopazObject.Create(el.AsType, false)));
    oeFunctions: exit(FInterpreter.CreateObject(TTopazObject.CreateHolder(el.FCallables)));
  end;

  if not AAcceptsAbstract then
    raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_SOURCE_ILLEGAL_EXPRESSION, TOPAZ_SOURCE_ILLEGAL_EXPRESSION, FInterpreter);
end;

procedure TTopazClassInstance.SetPart(AName: TTopazSourceString;
  const AObject: TTopazObject; AParams: array of TTopazObject;
  ARefs: array of Boolean);
var
  field: TTopazVariable;
  prop: TTopazProperty;
  obj: TTopazObject = nil;
begin
  AName := TopazUpperCase(AName);

  if FFields.FindOnly(AName, field) then begin
    if Assigned(field.Value) and (field.Value <> AObject) then field.Value.DecRef;
    if not field.IsConst and (field.Value.TypeDefinition.IsCompatibile(AObject.TypeDefinition)) then
      field.Value := AObject
    else if field.IsConst then
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_RUNTIME_CONST_ASSIGNMENT, TOPAZ_RUNTIME_CONST_ASSIGNMENT, FInterpreter)
    else field.Value := AObject.OpCast(field.Value.TypeDefinition);
  end else begin
    prop := FClassType.FindProperty(AName);
    if Assigned(prop) and Assigned(prop.Setter) then begin
      obj := prop.Setter.Invoke(FInterpreter, nil, TTopazObjectArrayHelper.Convert(AParams, 0, [AObject]), TTopazBooleanArrayHelper.Convert(ARefs, 0, [false]), [], []);
      if Assigned(obj) then obj.DecRef;
    end else
      raise ETopazRuntimeError.Create(FInterpreter.StartPos, FInterpreter.EndPos, TOPAZ_RS_SOURCE_ILLEGAL_ASSIGNMENT, TOPAZ_SOURCE_INVALID_ASSIGNMENT, FInterpreter);
  end;
end;

function TTopazClassInstance.HasPart(AName: TTopazSourceString): Boolean;
begin
  Result := FClassType.MemberExists(TopazUpperCase(AName));
end;

{ TTopazFunction }

constructor TTopazFunction.Create(const AKind: TTopazCallableKind);
begin
  inherited Create(AKind);
end;

constructor TTopazFunction.Create(const AOwner: TTopazObject;
  const ADecl: TTopazStatement; AContext: TTopazContext);
begin
  inherited Create(ckFunction);

  FOwner := AOwner;
  FDeclaration := ADecl;
  FContext := TTopazContext.Create(AContext);
  FLinkedContext := nil;
  FInstance := nil;
  FGenerics.Reset;

  SetupParams;

  if Assigned(FDeclaration) then begin
    Attributes.Init(TTopazTypeDefinitions.Defaults['TCUSTOMATTRIBUTE']);
    HintDirectives := FDeclaration.HintDirectives;
    HintDirectivesKinds := FDeclaration.HintDirectivesKinds;
  end;
end;

destructor TTopazFunction.Destroy;
begin
  if not FCloned and Assigned(FDeclaration) then FDeclaration.Free;
  if {not FCloned and} Assigned(FContext) then begin
    if FBinded and Assigned(FContext.FParent) then FContext.FParent.Free;
    FContext.Free;
  end;
  Attributes.Finalize;

  inherited Destroy;
end;

function TTopazFunction.AsString: TTopazSourceString;
begin
  Result := Name;
end;

function TTopazFunction.Name: TTopazSourceString;
begin
  if Assigned(FDeclaration) then
    Result := TTopazFuncDeclStatement(FDeclaration).Name.Term
  else
    Result := '';
end;

function TTopazFunction.ParamsCount: SizeInt;
begin
  if Assigned(FDeclaration) then
    Result := TTopazFuncDeclStatement(FDeclaration).Params.Count
  else
    Result := 0;
end;

function TTopazFunction.RequiredParamsCount: SizeInt;
var
  fs: TTopazFuncDeclStatement;
  i: SizeInt;
begin
  Result := 0;

  if Assigned(FDeclaration) then begin
    fs := TTopazFuncDeclStatement(FDeclaration);

    for i := 0 to fs.Params.Count-1 do
      if not Assigned(fs.Params[i].DefValue) then Result += 1
      else break;
  end;
end;

function TTopazFunction.ParamsTypes(AInterpreter: TTopazInterpreter;
  AGenerics: TTopazTypeDefinitionArray; AThread: TThread
  ): TTopazTypeDefinitionArray;
var
  fs: TTopazFuncDeclStatement;
  i, j: SizeInt;
  n: TTopazSourceString;
  obj: TTopazObject;
begin
  Result := nil;
  SetLength(Result, 0);

  if Assigned(FDeclaration) then begin
    fs := TTopazFuncDeclStatement(FDeclaration);
    SetLength(Result, fs.Params.Count);

    for i := 0 to fs.Params.Count-1 do begin
      Result[i] := nil;

      if (fs.GenericSpecs.Count > 0) and (fs.Params[i].Typ is TTopazTypeDeclExpression) then begin
        n := TopazUpperCase(TTopazTypeDeclExpression(fs.Params[i].Typ).Identifier.Term);

        for j := 0 to fs.GenericSpecs.Count-1 do begin
          if fs.GenericSpecs[j].Term = n then begin
            if j >= Length(AGenerics) then
              Result[i] := TTopazTypeDefinitions.Defaults['AUTO']
            else
              Result[i] := AGenerics[j];
            break;
          end;
        end;

        if Assigned(Result[i]) then
          continue;
      end;

      obj := AInterpreter.Execute(fs.Params[i].Typ, AThread);
      FContext.Collector.CollectObject(obj);

      if not obj.IsType then begin
        if Assigned(fs.Params[i].Typ) then
          raise ETopazRuntimeError.Create(fs.Params[i].Typ.StartPos, fs.Params[i].Typ.EndPos, TOPAZ_RS_RUNTIME_INVALID_TYPE, TOPAZ_RUNTIME_INVALID_TYPE, AInterpreter)
        else
          raise ETopazRuntimeError.Create(fs.StartPos, fs.EndPos, TOPAZ_RS_RUNTIME_INVALID_TYPE, TOPAZ_RUNTIME_INVALID_TYPE, AInterpreter);
      end;

      Result[i] := obj.Data.FType;
    end;
  end;
end;

function TTopazFunction.ParamsRefs: TBooleanArray;
var
  fs: TTopazFuncDeclStatement;
  i: SizeInt;
begin
  Result := nil;

  if Assigned(FDeclaration) then begin
    fs := TTopazFuncDeclStatement(FDeclaration);
    SetLength(Result, fs.Params.Count);

    for i := 0 to fs.Params.Count-1 do
      Result[i] := fs.Params[i].ByRef;
  end else
    SetLength(Result, 0);
end;

function TTopazFunction.ReturnType(AInterpreter: TTopazInterpreter;
  AThread: TThread): TTopazTypeDefinition;
var
  fs: TTopazFuncDeclStatement;
  obj: TTopazObject;
begin
  Result := nil;

  if Assigned(FDeclaration) then begin
    fs := TTopazFuncDeclStatement(FDeclaration);

    obj := AInterpreter.Execute(fs.Returns, AThread);

    if not obj.IsType then begin
      if Assigned(fs.Returns) then
        raise ETopazRuntimeError.Create(fs.Returns.StartPos, fs.Returns.EndPos, TOPAZ_RS_RUNTIME_INVALID_TYPE, TOPAZ_RUNTIME_INVALID_TYPE, AInterpreter)
      else
        raise ETopazRuntimeError.Create(fs.StartPos, fs.EndPos, TOPAZ_RS_RUNTIME_INVALID_TYPE, TOPAZ_RUNTIME_INVALID_TYPE, AInterpreter);
    end;

    Result := obj.Data.FType;
  end;
end;

function TTopazFunction.Clone: TTopazCallable;
begin
  Result := TTopazFunction.Create(FOwner, {SafeClone}(FDeclaration), FContext.FParent);
  TTopazFunction(Result).LinkedContext := FLinkedContext;

  Result.HintDirectives := HintDirectives;
  Result.HintDirectivesKinds := HintDirectivesKinds;
  Result.FCloned := true;
end;

procedure TTopazFunction.SetupParams;
var
  i: SizeInt;
  fd: TTopazFuncDeclStatement;
begin
  if not Assigned(FDeclaration) then exit;
  fd := FDeclaration as TTopazFuncDeclStatement;

  FContext.Elements.Clear;

  for i := 0 to fd.Params.Count-1 do begin

  end;
end;

function TTopazFunction.IsGeneric: Boolean;
begin
  Result := Assigned(FDeclaration) and (TTopazFuncDeclStatement(FDeclaration).Typ = fdtGeneric);
end;

function TTopazFunction.IsAsync: Boolean;
begin
  Result := Assigned(FDeclaration) and TTopazFuncDeclStatement(FDeclaration).IsAsync;
end;

function TTopazFunction.IsVarArgs: Boolean;
begin
  Result := Assigned(FDeclaration) and TTopazFuncDeclStatement(FDeclaration).IsVarArgs;
end;

function TTopazFunction.IsStatic: Boolean;
begin
  Result := Assigned(FDeclaration) and TTopazFuncDeclStatement(FDeclaration).IsStatic;
end;

function TTopazFunction.IsAbstract: Boolean;
begin
  Result := Assigned(FDeclaration) and TTopazFuncDeclStatement(FDeclaration).IsAbstract;
end;

function TTopazFunction.IsExternal: Boolean;
begin
  Result := Assigned(FDeclaration) and TTopazFuncDeclStatement(FDeclaration).IsExternal;
end;

function TTopazFunction.IsOperator: Boolean;
begin
  Result := Assigned(FDeclaration) and (TTopazFuncDeclStatement(FDeclaration).Typ = fdtOperator);
end;

function TTopazFunction.IsProcedure: Boolean;
begin
  Result := Assigned(FDeclaration) and (TTopazFuncDeclStatement(FDeclaration).Typ in [fdtProcedure, fdtDestructor]);
end;

function TTopazFunction.IsLocal: Boolean;
begin
  Result := Assigned(FDeclaration) and TTopazFuncDeclStatement(FDeclaration).IsLocal;
end;

function TTopazFunction.IsConstructor: Boolean;
begin
  Result := Assigned(FDeclaration) and (TTopazFuncDeclStatement(FDeclaration).Typ = fdtConstructor);
end;

function TTopazFunction.BindSelf(const AInstance: TTopazClassInstance
  ): TTopazCallable;
begin
  Result := Clone;
  if not IsStatic then
    TTopazFunction(Result).FInstance := AInstance;
  Result.FBinded := true;
end;

function TTopazFunction.BindSelf(const AObject: TTopazObject): TTopazCallable;
begin
  Result := Clone;
  if not IsStatic then
    TTopazFunction(Result).FOwner := AObject;
  Result.FBinded := true;
end;

function TTopazFunction.IsCompatibile(const ACallable: TTopazCallable;
  AInterpreter: TTopazInterpreter; AThread: TThread; const AStrict: Boolean
  ): Boolean;
begin
  Result := inherited IsCompatibile(ACallable, AInterpreter, AThread, AStrict);
end;

function TTopazFunction.GenerateUniqueCode(AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AGenerics: array of TTopazTypeDefinition
  ): TTopazSourceString;
var
  i: SizeInt;
begin
  Result := Name + {%H-}IntToStr(Length(AParams));
  for i := 0 to Length(AParams) do
    Result += AParams[i].AsString;
  Result += {%H-}IntToStr(Length(ARefs));
  for i := 0 to Length(ARefs) do
    Result += {%H-}BoolToStr(ARefs[i]);
  Result += {%H-}IntToStr(Length(AGenerics));
  for i := 0 to Length(AGenerics) do
    Result += AGenerics[i].Name;

  Result := {%H-}SHA1Print(SHA1String(Result{%H-}));
end;

function TTopazFunction.Invoke(var AInterpreter: TTopazInterpreter;
  AThread: TThread; AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition): TTopazObject;
var
  i, reqpc: SizeInt;
  fs: TTopazFuncDeclStatement;
  libh: TLibHandle;
  dll_func, dll_name, var_name: UnicodeString;
  obj, cobj: TTopazObject;
  faddr: Pointer = nil;
  idfunc: DWord;
  excall_err: TTopazSourceString;
  fargs: TTopazObjectArray = nil;
  typ: TTopazTypeDefinition;
  rtyp: TTopazObjectKind = okNone;
  rtypr: TTopazNativeRangeValueType = rvtInteger;
  byref_vars: array of TTopazVariable = nil;
  byref_names: array of UnicodeString = nil;
  cs: TCriticalSection;
  ctx, actx: TTopazContext;
  prevcall: TTopazCallable;
  v_varargs, v_result: TTopazVariable;
begin
  Result := nil;
  fs := FDeclaration as TTopazFuncDeclStatement;
  reqpc := RequiredParamsCount;
  SetLength(byref_vars, 0);
  SetLength(byref_names, 0);

  ctx := TTopazContext.Create(FContext);
  try
    ctx.LinkedContext := FLinkedContext;

    if IsAbstract then
      raise ETopazRuntimeError.Create(AInterpreter.StartPos, AInterpreter.EndPos, TOPAZ_RS_RUNTIME_ABSTRACT_CALLED, TOPAZ_RUNTIME_ABSTRACT_CALLED, AInterpreter);

    if not IsVarArgs and ((Length(AParams) < reqpc) or (Length(AParams) > ParamsCount)) then
      raise ETopazRuntimeError.Create(fs.StartPos, fs.EndPos, TOPAZ_RS_RUNTIME_INVALID_PARAM_COUNT, TOPAZ_RUNTIME_INVALID_PARAM_COUNT, AInterpreter);

    if not IsStatic then begin
      if Assigned(FInstance) then begin
        obj := FInstance.FInterpreter.CreateObject(TTopazObject.Create(FInstance, false));
        ctx.FElements['SELF'] := TTopazVariable.Create('SELF', obj, true);
        obj.IncSetRef;
      end else if Assigned(FOwner) then begin
        ctx.FElements['SELF'] := TTopazVariable.Create('SELF', FOwner, true);
        FOwner.IncRef;
        FOwner.IncSetRef;
      end;
    end;

    if IsVarArgs then begin
      v_varargs := TTopazVariable.Create('VARARGS', AInterpreter.CreateObject(TTopazTypeDefinitions.Defaults['TAUTOARRAY'].GetDefaultValue), true);
      ctx.FElements['VARARGS'] := v_varargs;
      v_varargs.Value.IncSetRef;
    end else v_varargs := nil;

    if IsGeneric then begin
      if Length(AGenerics) > fs.GenericSpecs.Count then
        raise ETopazRuntimeError.Create(fs.StartPos, fs.EndPos, TOPAZ_RS_RUNTIME_INVALID_GENERIC_SPEC, TOPAZ_RUNTIME_INVALID_GENERIC_SPEC, AInterpreter);

      for i := 0 to fs.GenericSpecs.Count-1 do begin
        var_name := TopazUpperCase(fs.GenericSpecs[i].Term);

        if i < Length(AGenerics) then
          ctx.FElements[var_name] := AGenerics[i]
        else
          ctx.FElements[var_name] := TTopazTypeDefinitions.Defaults['AUTO'];

        ctx.Aliases[var_name] := true;
      end;
    end;

    SetLength(fargs, fs.Params.Count);
    for i := 0 to fs.Params.Size-1 do begin
      if fs.Params[i].ByRef and ((i >= reqpc) or (not AParams[i].IsVar)) then
        raise ETopazRuntimeError.Create(fs.Params[i].Name.StartPos, fs.Params[i].Name.EndPos, UnicodeFormat(TOPAZ_RS_RUNTIME_INVALID_PARAM_BYREF, [i+1]), TOPAZ_RUNTIME_INVALID_PARAM_BYREF, AInterpreter);

      actx := AInterpreter.AsyncContext(AThread);
      AInterpreter.SetActiveAsyncContext(ctx, AThread, false);
      try
        obj := AInterpreter.Execute(fs.Params[i].Typ, AThread);
        ctx.Collector.CollectObject(obj);
      finally
        AInterpreter.SetActiveAsyncContext(actx, AThread, false);
      end;

      if not obj.IsType then
        raise ETopazRuntimeError.Create(fs.Params[i].Typ.StartPos, fs.Params[i].Typ.EndPos, TOPAZ_RS_SOURCE_INVALID_TYPE_DECL, TOPAZ_SOURCE_INVALID_TYPE_DECL, AInterpreter);

      if IsExternal and not obj.Data.FType.IsCompatibileForExternal then
        raise ETopazRuntimeError.Create(fs.Params[i].Typ.StartPos, fs.Params[i].Typ.EndPos, TOPAZ_RS_RUNTIME_DLL_DEF_COMPLEX_TYPE_ERROR, TOPAZ_RUNTIME_DLL_DEF_COMPLEX_TYPE_ERROR, AInterpreter);

      if fs.Params[i].ByRef then begin
        if not obj.Data.FType.IsStrictCompatibile(AParams[i].TypeDefinition) then
          raise ETopazRuntimeError.Create(fs.Params[i].Typ.StartPos, fs.Params[i].Typ.EndPos, TOPAZ_RS_RUNTIME_INVALID_PARAM_BYREF_TYPE, TOPAZ_RUNTIME_INVALID_PARAM_BYREF_TYPE, AInterpreter);

        SetLength(byref_vars, Length(byref_vars)+1);
        byref_vars[High(byref_vars)] := AVarRefs[i];
        SetLength(byref_names, Length(byref_vars));
        byref_names[High(byref_names)] := TopazUpperCase(fs.Params[i].Name.Term);
      end;

      if (i < Length(AParams)) and not obj.Data.FType.IsCompatibile(AParams[i].TypeDefinition) then begin  /// .
        try
          cobj := AParams[i].OpCast(obj.Data.FType);
          if not obj.Data.FType.IsCompatibile(cobj.TypeDefinition) then begin
            if Assigned(cobj) then cobj.Free;
            raise Exception.Create('');
          end;
          ctx.Collector.CollectObject(cobj);
          AParams[i] := cobj;
        except
          raise ETopazRuntimeError.Create(fs.Params[i].Typ.StartPos, fs.Params[i].Typ.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, AInterpreter);
        end;
      end;

      if (i < reqpc) or (i < Length(AParams)) then begin
        if not (fs.Params[i].ByRef and (AParams[i].DataType in [okInstance, okCallable, okPointer])) then begin
          fargs[i] := AParams[i].Clone;
          fargs[i].IncRef;
          ctx.Collector.CollectObject(fargs[i]);
        end else
          fargs[i] := AParams[i];

        if obj.FCustomDef then
          fargs[i].SetTypeDefinition(obj.Data.FType.Clone, true)
        else
          fargs[i].SetTypeDefinition(obj.Data.FType, false);
      end else begin
        if Assigned(fs.Params[i].DefValue) then begin
          fargs[i] := AInterpreter.Execute(fs.Params[i].DefValue, AThread);
          fargs[i].IncRef; // ważne!
        end else begin
          fargs[i] := obj.Data.FType.GetDefaultValue;
          fargs[i].IncRef;
          ctx.Collector.CollectObject(fargs[i]);
        end;

        if obj.FCustomDef then
          fargs[i].SetTypeDefinition(obj.Data.FType.Clone, true)
        else
          fargs[i].SetTypeDefinition(obj.Data.FType, false);
      end;

      if not IsExternal then begin
        var_name := TopazUpperCase(fs.Params[i].Name.Term);
        ctx.FElements[var_name] := TTopazVariable.Create(var_name, fargs[i], fs.Params[i].IsConst);
        TTopazVariable(ctx.FElements[var_name]).Value.IncSetRef;
      end;
    end;

    if IsVarArgs and (fs.Params.Size < Length(AParams)) then begin
      if IsExternal then
        SetLength(fargs, Length(AParams));

      for i := fs.Params.Size to High(AParams) do begin
        v_varargs.Value.FData.FArray.Add(AParams[i], true);

        if IsExternal then
          fargs[i] := AParams[i];
      end;
    end;

    if not IsProcedure then begin
      typ := ReturnType(AInterpreter, AThread);

      if IsExternal and not typ.IsCompatibileForExternal then
        raise ETopazRuntimeError.Create(fs.Returns.StartPos, fs.Returns.EndPos, TOPAZ_RS_RUNTIME_DLL_DEF_COMPLEX_TYPE_ERROR, TOPAZ_RUNTIME_DLL_DEF_COMPLEX_TYPE_ERROR, AInterpreter);

      obj := nil;
      try
        obj := typ.GetDefaultValue();
      except
        if Assigned(obj) then FreeAndNil(obj);
        raise;
      end;
      v_result := TTopazVariable.Create('RESULT', AInterpreter.CreateObject(obj), false);
      ctx.FElements['RESULT'] := v_result;
      v_result.Value.IncSetRef;

      if IsExternal then begin
        rtyp := v_result.Value.DataType;
        typ := typ.WithoutAlias;
        if typ.Kind = dkRange then rtypr := typ.PartRange.Kind;
      end;
    end else v_result := nil;

    if IsExternal then begin
      if Assigned(fs.ExternalDLL) then begin
        obj := AInterpreter.Execute(fs.ExternalDLL);
        dll_name := obj.AsString;
      end else raise ETopazRuntimeError.Create(fs.ExternalDLL.StartPos, fs.ExternalDLL.EndPos, TOPAZ_RS_RUNTIME_DLL_DEF_ERROR, TOPAZ_RUNTIME_DLL_DEF_ERROR, AInterpreter);
      if Assigned(fs.ExternalName) then begin
        obj := AInterpreter.Execute(fs.ExternalName);
        dll_func := obj.AsString;
      end else dll_func := Name;

      libh := SafeLoadLibrary(dll_name);
      if libh = NilHandle then
        raise ETopazRuntimeError.Create(fs.ExternalDLL.StartPos, fs.ExternalDLL.EndPos, TOPAZ_RS_RUNTIME_DLL_DEF_ERROR, TOPAZ_RUNTIME_DLL_DEF_ERROR, AInterpreter);
      try
        faddr := GetProcedureAddress(libh, AnsiString(dll_func));
        if not Assigned(faddr) and TryStrToDWord(AnsiString(dll_func), idfunc) then
          faddr := GetProcedureAddress(libh, idfunc);
        if not Assigned(faddr) then
          raise ETopazRuntimeError.Create(fs.StartPos, fs.EndPos, TOPAZ_RS_RUNTIME_DLL_DEF_ERROR, TOPAZ_RUNTIME_DLL_DEF_ERROR, AInterpreter);

        if not CallExternalFunction(faddr, fargs, ARefs, obj, excall_err, rtyp, rtypr) then
          raise ETopazRuntimeError.Create(fs.StartPos, fs.EndPos, UnicodeFormat(TOPAZ_RS_RUNTIME_DLL_INVOKE_ERROR, [excall_err]), TOPAZ_RUNTIME_DLL_INVOKE_ERROR, AInterpreter);

        if Assigned(obj) then begin
          if Assigned(Result) then
            Result.Free;
          Result := AInterpreter.CreateObject(obj);
        end else if not IsProcedure then
          Result := AInterpreter.CreateObject(typ.GetDefaultValue)
        else
          Result := AInterpreter.CreateObject(TTopazObject.Create());
      finally
        FreeLibrary(libh);
      end;
    end else begin
      actx := AInterpreter.AsyncContext(AThread);
      prevcall := AInterpreter.AsyncFunc(AThread);
      AInterpreter.SetActiveAsyncContext(ctx, AThread, false);
      AInterpreter.SetActiveFunc(self, AThread);
      AInterpreter.SetActiveFuncExit(nil, AThread);
      try
        if Assigned(fs.Base) and Assigned(fs.Body) then
        for i := 0 to fs.Body.Count-1 do begin
          AInterpreter.Execute(fs.Body[i], AThread);
          if Assigned(AInterpreter.AsyncFuncExit(AThread)) then break;
        end;
      finally
        AInterpreter.SetActiveFunc(prevcall, AThread);
        AInterpreter.SetActiveAsyncContext(actx, AThread, false);
      end;

      if not IsProcedure then begin
        if Assigned(AInterpreter.AsyncFuncExit(AThread)) then begin
          Result := AInterpreter.AsyncFuncExit(AThread);
          // remove asyncdata?
        end else begin
          Result := v_result.Value;
          Result.IncRef;
          ctx.FElements.Remove('RESULT');
        end;
      end else Result := AInterpreter.CreateObject(TTopazObject.Create(TTopazObject.NilPointer));

      AInterpreter.SetActiveFuncExit(nil, AThread);

      Result.AdjustValue(Result.FTypeDef);
      ctx.Collector.UncollectObject(Result);
    end;

    for i := Low(byref_names) to High(byref_names) do begin
      obj := TTopazVariable(ctx.FElements[byref_names[i]]).Value;
      if byref_vars[i].Value = obj then continue;

      cs := TCriticalSection.Create;
      try
        cs.Acquire;

        byref_vars[i].Value.DecSetRef;
        if not byref_vars[i].Value.IsConnected and (byref_vars[i].Value.RefCount > 1) then
          ctx.Collector.CollectObject(byref_vars[i].Value);
        byref_vars[i].Value.DecRef;
        byref_vars[i].Value := obj;
        obj.IncRef;
        obj.IncSetRef;
      finally
        cs.Release;
        cs.Free;
      end;
    end;
  finally
    ctx.Free;
    //ctx.Clear;
  end;
end;

{ TTopazNativeFunction }

procedure TTopazNativeFunction.SetClonedProps(AFunc: TTopazNativeFunction);
begin
  HintDirectives := AFunc.HintDirectives;
  HintDirectivesKinds := AFunc.HintDirectivesKinds;
  Cloned := true;
end;

function TTopazNativeFunction.NativeCall(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition): TTopazObject;
begin
  Result := AInterpreter.CreateObject(TTopazObject.Create);
end;

procedure TTopazNativeFunction.ReportInvalidGenerics(
  const AInterpreter: TTopazInterpreter; AThread: TThread);
begin
  raise ETopazRuntimeError.Create(AInterpreter.AsyncData(AThread).StartPos, AInterpreter.AsyncData(AThread).EndPos, TOPAZ_RS_RUNTIME_INVALID_GENERIC_SPEC, TOPAZ_RUNTIME_INVALID_GENERIC_SPEC, AInterpreter);
end;

procedure TTopazNativeFunction.ChangeVariable(AInterpreter: TTopazInterpreter;
  const AVariable, ANew: TTopazObject; const ANewIncRef: Boolean);
var
  v: TTopazVariable;
begin
  v := TTopazVariable(AVariable.VarPtr);  // todo varptr

  v.Value.DecSetRef;

  if not v.Value.IsConnected and (v.Value.RefCount > 1) then
    AInterpreter.AsyncContext(FCallThread).Collector.CollectObject(v.Value);

  v.Value.DecRef;
  v.Value := ANew;

  if ANewIncRef then ANew.IncRef;
  ANew.IncSetRef;
end;

constructor TTopazNativeFunction.Create(const AName: TTopazSourceString;
  const AProc: TTopazNativeFunctionProc;
  const ADirectives: TTopazNativeFunctionDirectives);
begin
  inherited Create(ckFunction);

  FName := AName;
  FProc := AProc;
  FDirectives := ADirectives;
  FCallThread := nil;
end;

function TTopazNativeFunction.IsGeneric: Boolean;
begin
  Result := fdGeneric in FDirectives;
end;

function TTopazNativeFunction.IsAsync: Boolean;
begin
  Result := fdAsync in FDirectives;
end;

function TTopazNativeFunction.IsVarArgs: Boolean;
begin
  Result := fdVarArgs in FDirectives;
end;

function TTopazNativeFunction.IsStatic: Boolean;
begin
  Result := fdStatic in FDirectives;
end;

function TTopazNativeFunction.IsAbstract: Boolean;
begin
  Result := fdAbstract in FDirectives;
end;

function TTopazNativeFunction.IsExternal: Boolean;
begin
  Result := fdExternal in FDirectives;
end;

function TTopazNativeFunction.IsOperator: Boolean;
begin
  Result := fdOperator in FDirectives;
end;

function TTopazNativeFunction.IsProcedure: Boolean;
begin
  Result := fdProcedure in FDirectives;
end;

function TTopazNativeFunction.IsConstructor: Boolean;
begin
  Result := fdConstructor in FDirectives;
end;

function TTopazNativeFunction.Clone: TTopazCallable;
begin
  Result := TTopazNativeFunction.Create(FName, FProc);
  TTopazNativeFunction(Result).FDirectives := FDirectives;
  TTopazNativeFunction(Result).SetClonedProps(self);
end;

function TTopazNativeFunction.Name: TTopazSourceString;
begin
  Result := FName;
end;

function TTopazNativeFunction.Invoke(var AInterpreter: TTopazInterpreter;
  AThread: TThread; AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition): TTopazObject;
begin
  Result := nil;

  if not IsCompatibile(TypeDefsArray(AParams), TypeDefsArray(AGenerics), ARefs, AInterpreter, AThread) then
    raise ETopazRuntimeError.Create(AInterpreter.StartPos, AInterpreter.EndPos, TOPAZ_RS_RUNTIME_INVALID_CALL, TOPAZ_RUNTIME_INVALID_CALL, AInterpreter);

  if IsAbstract then
    raise ETopazRuntimeError.Create(AInterpreter.StartPos, AInterpreter.EndPos, TOPAZ_RS_RUNTIME_ABSTRACT_CALLED, TOPAZ_RUNTIME_ABSTRACT_CALLED, AInterpreter);

  FCallThread := AThread;

  if Assigned(FProc) then
    Result := FProc(AInterpreter, AThread, AParams, ARefs, AVarRefs, AGenerics, self)
  else
    Result := NativeCall(AInterpreter, AThread, AParams, ARefs, AVarRefs, AGenerics);
end;

{ TTopazSimpleNativeFunction }

constructor TTopazSimpleNativeFunction.Create(const AName: TTopazSourceString;
  const AProc: TTopazNativeFunctionProc;
  const ADirectives: TTopazNativeFunctionDirectives);
begin
  inherited Create(AName, AProc, ADirectives);

  FParamsCount := 0;
  FRequiredParamsCount := 0;
  FParamsTypes := nil;
  FParamsRefs := nil;
  FReturnType := TTopazTypeDefinitions.Defaults['AUTO'];
end;

function TTopazSimpleNativeFunction.ParamsCount: SizeInt;
begin
  Result := FParamsCount;
end;

function TTopazSimpleNativeFunction.RequiredParamsCount: SizeInt;
begin
  Result := FRequiredParamsCount;
end;

function TTopazSimpleNativeFunction.ParamsTypes(
  AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray;
  AThread: TThread): TTopazTypeDefinitionArray;
begin
  Result := FParamsTypes;
end;

function TTopazSimpleNativeFunction.ParamsRefs: TBooleanArray;
begin
  Result := FParamsRefs;
end;

function TTopazSimpleNativeFunction.ReturnType(AInterpreter: TTopazInterpreter;
  AThread: TThread): TTopazTypeDefinition;
begin
  Result := FReturnType;
end;

function TTopazSimpleNativeFunction.Clone: TTopazCallable;
begin
  Result := TTopazSimpleNativeFunction.Create(FName, FProc, FDirectives);
  TTopazSimpleNativeFunction(Result).SetClonedProps(self);

  TTopazSimpleNativeFunction(Result).FParamsCount := FParamsCount;
  TTopazSimpleNativeFunction(Result).FRequiredParamsCount := FRequiredParamsCount;
  TTopazSimpleNativeFunction(Result).FParamsTypes := FParamsTypes;
  TTopazSimpleNativeFunction(Result).FParamsRefs := FParamsRefs;
  TTopazSimpleNativeFunction(Result).FReturnType := FReturnType;
end;

procedure TTopazSimpleNativeFunction.SetParamsCount(const AValue: SizeInt);
begin
  FParamsCount := AValue;
end;

procedure TTopazSimpleNativeFunction.SetRequiredParamsCount(
  const AValue: SizeInt);
begin
  FRequiredParamsCount := AValue;
end;

procedure TTopazSimpleNativeFunction.SetParamsTypes(
  const AValue: array of TTopazTypeDefinition);
begin
  FParamsTypes := TypeDefsArray(AValue);
end;

procedure TTopazSimpleNativeFunction.SetParamsRefs(
  const AValue: array of Boolean);
begin
  FParamsRefs := TTopazBooleanArrayHelper.Convert(AValue, 0, []);
end;

procedure TTopazSimpleNativeFunction.SetReturnType(
  const AValue: TTopazTypeDefinition);
begin
  FReturnType := AValue;
end;

procedure TTopazSimpleNativeFunction.SetFunctionBase(const AParamsCount,
  ARequiredParamsCount: SizeInt;
  const AParamsTypes: array of TTopazTypeDefinition;
  const AParamsRefs: array of Boolean; const AReturnType: TTopazTypeDefinition);
begin
  SetParamsCount(AParamsCount);
  SetRequiredParamsCount(ARequiredParamsCount);
  SetParamsTypes(AParamsTypes);
  SetParamsRefs(AParamsRefs);
  SetReturnType(AReturnType);
end;

{ TTopazContextGarbageCollector }

procedure TTopazContextGarbageCollector.SetLimit(AValue: SizeInt);
begin
  if (FLimit = AValue) or (AValue < 8) or (AValue > MaxListSize) then exit;
  FLimit := AValue;
end;

procedure TTopazContextGarbageCollector.SetGlobalCollector(
  AValue: TTopazContextGarbageCollector);
begin
  if (FGlobalCollector = AValue) or (FGlobalCollector = Self) then exit;
  FGlobalCollector := AValue;
end;

procedure TTopazContextGarbageCollector.FreeObject(var AValue: TTopazObject);
begin
  try
    if not Assigned(AValue) or (AValue.FValidMark <> TOPAZ_VALID_MARK) or AValue.IsLiteral or (AValue.RefCount < 1) or (AValue.SetCount < 0) then exit;

    if AValue.IsConnected then begin
      InterLockedExchange64(AValue.FRefCount, AValue.FSetCount);
      exit;
    end;

    if AValue.RefCount > 1 then begin
      if Assigned(FParent) then
        FParent.UncollectObject(AValue);

      if Assigned(FGlobalCollector) then
        FGlobalCollector.CollectObject(AValue)
      else FreeAndNil(AValue);
    end else begin
      if Assigned(FGlobalCollector) then begin
        FGlobalCollector.CollectObject(AValue)
      end else
        if FMarkFree then FreeAndNil(AValue)
        else AValue.DecRef;
    end;
  except
    //.
  end;
end;

procedure TTopazContextGarbageCollector.EjectObject(const AObject: TTopazObject
  );
begin
  Eject(AObject);
end;

constructor TTopazContextGarbageCollector.Create(
  const AParent: TTopazContextGarbageCollector);
begin
  inherited Create(@FreeObject);

  FLimit := GC_NORMAL_LIMIT;
  FGlobalCollector := nil;
  FParent := AParent;
  FMarkFree := false;
end;

destructor TTopazContextGarbageCollector.Destroy;
begin
  FMarkFree := true;

  inherited Destroy;
end;

procedure TTopazContextGarbageCollector.CollectObject(const AObject: TTopazObject);
var
  cs: TCriticalSection;
begin
  if not Assigned(AObject) or AObject.IsLiteral or FindOnly(AObject) then exit;

  if AObject.IsConnected then begin
    InterLockedExchange64(AObject.FRefCount, AObject.FSetCount);
    exit;
  end;

  if Count = FLimit then Clear;

  cs := TCriticalSection.Create;
  try
    cs.Acquire;

    Insert(AObject, AObject);
  finally
    cs.Release;
    cs.Free;
  end;
end;

procedure TTopazContextGarbageCollector.UncollectObject(
  const AObject: TTopazObject);
var
  cs: TCriticalSection;
begin
  if not Assigned(AObject) then exit;

  if Assigned(FParent) then
    FParent.UncollectObject(AObject); // make sure that object will be removed everywhere

  if Assigned(FGlobalCollector) then
    FGlobalCollector.UncollectObject(AObject);

  if not FindOnly(AObject) then exit;

  cs := TCriticalSection.Create;
  try
    cs.Acquire;

    EjectObject(AObject);
  finally
    cs.Release;
    cs.Free;
  end;
end;

procedure TTopazContextGarbageCollector.Clear;
var
  it, pit: TTopazHashMapIterator;
  pcount: SizeInt;
begin
  if Empty then exit;

  if FMarkFree or not Assigned(FGlobalCollector) then
    inherited Clear
  else begin
    pit := Last;
    it := First;
    pcount := Count;

    while it.IsPresent do begin
      if (it.Node^.Value.FValidMark <> TOPAZ_VALID_MARK) or it.Node^.Value.IsConnected or (it.Node^.Value.RefCount = 1) then begin
        if (it.Node^.Value.FValidMark = TOPAZ_VALID_MARK) and it.Node^.Value.IsConnected then
          EjectObject(it.Node^.Value)
        else
          Remove(it.Node^.Value);

        if pit.IsLast then
          it := First
        else
          it := pit.Inc;
      end else begin
        FGlobalCollector.CollectObject(it.Node^.Value);
        pit := it;
        it.Next;
      end;
    end;

    if (pcount = Count) and (pcount = Limit) then
      inherited Clear;
  end;
end;

{ TTopazContext }

function TTopazContext.GetReferences: TTopazObjectArrayList;
begin
  if not Assigned(FReferences) then
    FReferences := TTopazObjectArrayList.Create();

  Result := FReferences;
end;

procedure TTopazContext.SetLinkedContext(AValue: TTopazContext);
begin
  if (FLinkedContext = AValue) or (FLinkedContext = Self) then exit;

  FLinkedContext := AValue;
end;

function TTopazContext.GetAliases: TTopazObjectElementsAliasMap;
begin
  Result := FElements.Aliases;
end;

constructor TTopazContext.Create(const AParent: TTopazContext;
  const AImported: Boolean);
var
  gc: TTopazContextGarbageCollector = nil;
begin
  inherited Create;

  FElements := TTopazObjectElements.Create;
  FReferences := nil;

  if Assigned(AParent) then gc := AParent.FCollector;
  FCollector := TTopazContextGarbageCollector.Create(gc);

  FParent := AParent;
  FImported := AImported;
  FLinkedContext := nil;
end;

destructor TTopazContext.Destroy;
begin
  if Assigned(FReferences) then FReferences.Free;

  FElements.Free;
  FCollector.Free;

  inherited Destroy;
end;

function TTopazContext.Ancestor(const ALevelsUp: SizeInt): TTopazContext;
var
  i: SizeInt;
begin
  Result := self;

  for i := 0 to ALevelsUp-1 do begin
    if not Assigned(Result.FParent) then exit(nil);

    Result := Result.FParent;
  end;
end;

function TTopazContext.Clone: TTopazContext;
begin
  Result := TTopazContext.Create(FParent, FImported);
  Result.FParent := self;
  Result.FLinkedContext := FLinkedContext;

  Result.FElements.CloneFrom(FElements, @FElements.CloneProc);
end;

procedure TTopazContext.Clear;
begin
  FElements.Clear;
  FCollector.Clear;
end;

procedure TTopazContext.Assign(const AContext: TTopazContext);
begin
  FElements.Assign(AContext.FElements);
end;

function TTopazContext.IsGlobal: Boolean;
begin
  Result := FCollector.FLimit = TTopazContextGarbageCollector.GC_GLOBAL_LIMIT;
end;

function TTopazContext.FindVariable(const AName: TTopazSourceString;
  const ADepth: SizeInt): TTopazVariable;
var
  ctx: TTopazContext;
  e: TTopazObjectElement;
begin
  if Assigned(FLinkedContext) then begin
    Result := FLinkedContext.FindVariable(AName, ADepth);
    if Assigned(Result) then exit;
  end else Result := nil;

  if ADepth > 0 then begin
    ctx := Ancestor(ADepth);
    if not Assigned(ctx) then ctx := self;
  end else ctx := self;

  if not FElements.FindOnly(TopazUpperCase(AName), e) or not e.IsVariable then begin
    if not Assigned(FParent) then Result := nil
    else Result := FParent.FindVariable(AName, -1);
  end else Result := e.AsVariable;
end;

function TTopazContext.FindConstant(const AName: TTopazSourceString;
  const ADepth: SizeInt): TTopazVariable;
var
  ctx: TTopazContext;
  e: TTopazObjectElement;
begin
  if Assigned(FLinkedContext) then begin
    Result := FLinkedContext.FindConstant(AName, ADepth);
    if Assigned(Result) then exit;
  end else Result := nil;

  if ADepth > 0 then begin
    ctx := Ancestor(ADepth);
    if not Assigned(ctx) then ctx := self;
  end else ctx := self;

  if not FElements.FindOnly(TopazUpperCase(AName), e) or not e.IsConstant then begin
    if not Assigned(FParent) then Result := nil
    else Result := FParent.FindConstant(AName, -1);
  end else Result := e.AsConstant;
end;

function TTopazContext.FindType(const AName: TTopazSourceString;
  const ADepth: SizeInt): TTopazTypeDefinition;
var
  ctx: TTopazContext;
  e: TTopazObjectElement;
begin
  Result := nil;
  if TTopazTypeDefinitions.Defaults.FindOnly(TopazUpperCase(AName), Result) then exit;

  if Assigned(FLinkedContext) then begin
    Result := FLinkedContext.FindType(AName, ADepth);
    if Assigned(Result) then exit;
  end;

  if ADepth > 0 then begin
    ctx := Ancestor(ADepth);
    if not Assigned(ctx) then ctx := self;
  end else ctx := self;

  if not FElements.FindOnly(TopazUpperCase(AName), e) or not e.IsType then begin
    if not Assigned(FParent) then Result := nil
    else Result := FParent.FindType(AName, -1);
  end else Result := e.AsType;
end;

function TTopazContext.FindFunction(const AName: TTopazSourceString;
  const ADepth: SizeInt): TTopazCallables;
var
  ctx: TTopazContext;
  e: TTopazObjectElement;
begin
  if Assigned(FLinkedContext) then begin
    Result := FLinkedContext.FindFunction(AName, ADepth);
    if Assigned(Result) then exit;
  end else Result := nil;

  if ADepth > 0 then begin
    ctx := Ancestor(ADepth);
    if not Assigned(ctx) then ctx := self;
  end else ctx := self;

  if not FElements.FindOnly(TopazUpperCase(AName), e) or not e.IsFunctions then begin
    if not Assigned(FParent) then Result := nil
    else Result := FParent.FindFunction(AName, -1);
  end else Result := e.AsFunctions;
end;

function TTopazContext.FindProperty(const AName: TTopazSourceString;
  const ADepth: SizeInt): TTopazProperty;
var
  ctx: TTopazContext;
  e: TTopazObjectElement;
begin
  if Assigned(FLinkedContext) then begin
    Result := FLinkedContext.FindProperty(AName, ADepth);
    if Assigned(Result) then exit;
  end else Result := nil;

  if ADepth > 0 then begin
    ctx := Ancestor(ADepth);
    if not Assigned(ctx) then ctx := self;
  end else ctx := self;

  if not FElements.FindOnly(TopazUpperCase(AName), e) or not e.IsProperty then begin
    if not Assigned(FParent) then Result := nil
    else Result := FParent.FindProperty(AName, -1);
  end else Result := e.AsProperty;
end;

function TTopazContext.FindElement(const AName: TTopazSourceString;
  const ADepth: SizeInt): TTopazObjectElement;
var
  ctx: TTopazContext;
begin
  if Assigned(FLinkedContext) then begin
    Result := FLinkedContext.FindElement(AName, ADepth);
    if Assigned(Result) then exit;
  end else Result := nil;

  if ADepth > 0 then begin
    ctx := Ancestor(ADepth);
    if not Assigned(ctx) then ctx := self;
  end else ctx := self;

  if not FElements.FindOnly(TopazUpperCase(AName), Result) then begin
    if not Assigned(FParent) then Result := nil
    else Result := FParent.FindElement(AName, -1);
  end;
end;

function TTopazContext.FindExtensions(ATypeName,
  AElementName: TTopazSourceString; const ATypeKind: TTopazTypeDefinitionKind;
  const ADepth: SizeInt): TTopazTypeExtensionArray;
var
  ctx: TTopazContext;
  it: TTopazObjectElements.TTopazHashMapIterator;
  tab: TTopazTypeExtensionArray absolute Result;
  el: TTopazObjectElement;
begin
  tab.Reset;

  if Assigned(FLinkedContext) then
    tab := FLinkedContext.FindExtensions(ATypeName, AElementName, ATypeKind, ADepth);

  if ADepth > 0 then begin
    ctx := Ancestor(ADepth);
    if not Assigned(ctx) then ctx := self;
  end else ctx := self;

  ATypeName := TopazUpperCase(ATypeName);
  AElementName := TopazUpperCase(AElementName);

  it := FElements.First;
  while it.IsPresent do begin
    if it.Node^.Value.IsExtension and (it.Node^.Value.AsExtension.TypeName = ATypeName)
    and it.Node^.Value.AsExtension.Elements.FindOnly(AElementName) then
      tab.Add(it.Node^.Value.AsExtension);

    it.Next;
  end;

  if Assigned(FParent) then
    tab.Modify(0, FParent.FindExtensions(ATypeName, AElementName, ATypeKind, -1).Data);

  case ATypeKind of
    dkArray:
      if FElements.FindOnly('!ARRAYEXTENSION', el) then
        tab.Add(el.AsExtension);
  end;
end;

{ TTopazParser }

procedure TTopazParser.Next;
begin
  //if not FLexer.TokensAvailable then exit;

  FPrevious := FCurrent;
  FCurrent := FLexer.NextToken;
end;

procedure TTopazParser.SetInterpreter(AValue: TTopazInterpreter);
begin
  if FInterpreter = AValue then exit;

  FInterpreter := AValue;

  if Assigned(AValue) then
    FLexer.Data := FInterpreter.LexerData
  else
    FLexer.Data := nil;
end;

procedure TTopazParser.Skip;
begin
  while not Match([stkEOF, stkNone], false) do begin
    Next;

    if Match([stkSemicolon]) or Match([stkVar, stkConst, stkType, stkExit,
      stkFunction, stkProcedure, stkProperty, stkOperator, stkClass, stkIf,
      stkFor, stkWhile, stkRepeat, stkUntil, stkCase, stkWith, stkSpecialize,
      stkInline, stkBreak, stkContinue, stkAsm, stkProtected, stkDocComment],
      false) then break;
  end;
end;

procedure TTopazParser.UpdateLastDoc;
begin
  if FCurrent.Kind = stkDocComment then begin
    FLastDoc := FCurrent.Term;
    Next;
  end;
end;

function TTopazParser.Match(AKinds: TTopazSourceTokenKinds; const AMove: Boolean
  ): Boolean;
begin
  Result := false;
  UpdateLastDoc;

  if FCurrent.Kind in AKinds then begin
    if AMove then Next;
    exit(true);
  end;
end;

function TTopazParser.Check(const AKind: TTopazSourceTokenKind): Boolean;
begin
  UpdateLastDoc;

  Result := FCurrent.Kind = AKind;
end;

procedure TTopazParser.Expect(const AKind: TTopazSourceTokenKind);
begin
  UpdateLastDoc;

  if not Check(AKind) then
    raise ETopazSourceError.Create(FCurrent.StartPos, FCurrent.EndPos, WideFormat(TOPAZ_RS_SOURCE_EXPECTED, [TTopazSourceString(AKind), TTopazSourceString(FCurrent.Kind)]), TOPAZ_SOURCE_EXPECTED, FInterpreter);

  Next;
end;

procedure TTopazParser.CheckElementDirectives(AElement: TTopazAbstractElement;
  const AAttributes: Boolean; const AFunction: Boolean);
var
  m: TTopazSourceString;
  k_hd: TTopazHintDirectiveKind;
  pos: TTopazSourcePosition;
  i: SizeInt;
  s: TTopazPackStatement absolute AElement;
  ds: TTopazDelegateExpression absolute AElement;
begin
  while Match(TopazSourceTokenDirectives, false) do begin
    pos := FCurrent.StartPos;

    if FCurrent.Kind in TopazSourceTokenHintDirectives then begin
      case FCurrent.Kind of
        stkDeprecated: k_hd := hdDeprecated;
        stkExperimental: k_hd := hdExperimental;
        stkUnimplemented: k_hd := hdUnimplemented;
        stkPlatform: k_hd := hdPlatform;
        stkMessage: k_hd := hdMessage;
      end;

      Next;
      m := '';

      if Check(stkString) then begin
        m := FCurrent.Term;
        Next;
      end;

      if k_hd in AElement.HintDirectivesKinds then
        raise ETopazSourceError.Create(pos, FCurrent.EndPos, UnicodeFormat(TOPAZ_RS_SOURCE_DIRECTIVE_EXISTS, [TopazHintDirectiveToString[k_hd]]), TOPAZ_SOURCE_DIRECTIVE_EXISTS, FInterpreter);

      AElement.HintDirectivesKinds := AElement.HintDirectivesKinds + [k_hd];
      AElement.HintDirectives[k_hd] := m;
    end else if FCurrent.Kind in TopazSourceTokenAnyDirectives then begin
      case FCurrent.Kind of
        stkPrivate: begin
          if AElement.IsLocal then
            raise ETopazSourceError.Create(pos, FCurrent.EndPos, UnicodeFormat(TOPAZ_RS_SOURCE_DIRECTIVE_EXISTS, ['private']), TOPAZ_SOURCE_DIRECTIVE_EXISTS, FInterpreter)
          else
            AElement.IsLocal := true;
        end;
        stkStatic: begin
          if AElement.IsStatic then
            raise ETopazSourceError.Create(pos, FCurrent.EndPos, UnicodeFormat(TOPAZ_RS_SOURCE_DIRECTIVE_EXISTS, ['static']), TOPAZ_SOURCE_DIRECTIVE_EXISTS, FInterpreter)
          else
            AElement.IsStatic := true;
        end;
      end;

      Next;
    end else if FCurrent.Kind = stkAttribute then begin
      if AAttributes and (AFunction or ((AElement is TTopazStatement) and (TTopazStatement(AElement).Kind in [skVarConstDecl, skFuncDecl, skPropertyDecl, skClassDecl, skRecordDecl, skUnionDecl, skSetDecl, skEnumDecl]))) then begin
        if Assigned(AElement.Attributes) then
          ElmtAttributes(AElement.Attributes)
        else
          AElement.Attributes := ElmtAttributes;
      end else raise ETopazSourceError.Create(pos, FCurrent.EndPos, TOPAZ_RS_SOURCE_ILLEGAL_EXPRESSION, TOPAZ_SOURCE_ILLEGAL_EXPRESSION, FInterpreter);
    end else if FCurrent.Kind in TopazSourceTokenFuncDirectives then begin
      case FCurrent.Kind of
        stkVarArgs: begin
          if ds.IsVarArgs then
            raise ETopazSourceError.Create(pos, FCurrent.EndPos, UnicodeFormat(TOPAZ_RS_SOURCE_DIRECTIVE_EXISTS, ['varargs']), TOPAZ_SOURCE_DIRECTIVE_EXISTS, FInterpreter)
          else
            ds.IsVarArgs := true;
        end;
        stkAsync: begin
          if ds.IsAsync then
            raise ETopazSourceError.Create(pos, FCurrent.EndPos, UnicodeFormat(TOPAZ_RS_SOURCE_DIRECTIVE_EXISTS, ['async']), TOPAZ_SOURCE_DIRECTIVE_EXISTS, FInterpreter)
          else
            ds.IsAsync := true;
        end;
        stkAbstract:
          if ds.Typ in [fdtOperator, fdtConstructor, fdtDestructor] then
            raise ETopazSourceError.Create(FPrevious.StartPos, FPrevious.EndPos, UnicodeFormat(TOPAZ_RS_SOURCE_INVALID_DIRECTIVE_FOR_FUNC, ['abstract', TopazFuncTypeStrings[ds.Typ]]), TOPAZ_SOURCE_INVALID_DIRECTIVE_FOR_FUNC, FInterpreter)
          else ds.IsAbstract := true;
      end;

      Next;
    end;

    if Check(stkRoundRight) then break;
    Expect(stkSemicolon);
  end;

  if AElement is TTopazPackStatement then begin
    for i := 0 to s.Statements.Count-1 do begin
      s.Statements[i].HintDirectivesKinds := AElement.HintDirectivesKinds;
      s.Statements[i].HintDirectives := AElement.HintDirectives;
      s.Statements[i].IsLocal := AElement.IsLocal;
      s.Statements[i].IsStatic := AElement.IsStatic;
    end;
  end;
end;

procedure TTopazParser.CheckNilCondition(const AExpr: TTopazExpression);
begin
  if Assigned(AExpr) and Match([stkNilConditional]) then
    AExpr.UnderNilCondition := true;
end;

function TTopazParser.StmtBlock: TTopazStatements;
var
  ds: TTopazStatement;
begin
  Result := TTopazStatements.Create;

  try
    while not (FCurrent.Kind in [stkEOF, stkEnd]) do begin
      ds := StmtDeclaration(true);
      if Assigned(ds) and not (not IsInteractiveConsole and (ds.Kind = skExpression) and (TTopazExpressionStatement(ds).Expression.Kind in TopazDummyExpressionStatements)) then  // some expression statements are useless so we don't add them to the AST in non-interactive mode
        Result.Add(ds);
    end;

    Expect(stkEnd);
  except
    FreeAndNil(Result);
    raise;
  end;
end;

function TTopazParser.StmtDeclaration(const ASemicolon: Boolean
  ): TTopazStatement;
var
  s: TTopazStatements;
  tok: TTopazSourceToken;
  expr, exitexpr: TTopazExpression;
  bet: TTopazBreakExitType;
  i: SizeInt;
begin
  Result := nil;

  try
    case FCurrent.Kind of
      stkSemicolon: Next; // ignore extra semicolons
      stkBegin: begin
        Next;
        try
          s := StmtBlock();
        except
          on ex: Exception do begin
            FreeAndNil(s);
            raise;
          end;
        end;
        Result := TTopazBlockStatement.Create(s);
        if ASemicolon then Expect(stkSemicolon);
      end;
      stkProtected: begin
        Next;
        Expect(stkBegin);
        try
          s := StmtBlock();
        except
          on ex: Exception do begin
            FreeAndNil(s);
            raise;
          end;
        end;
        Result := TTopazProtectedBlockStatement.Create(s);
        if ASemicolon then Expect(stkSemicolon);
      end;
      stkType: begin
        Next;
        Result := StmtType();
      end;
      stkVar: begin
        Next;
        Result := StmtVarConst();
      end;
      stkConst: begin
        Next;
        Result := StmtVarConst(true);
      end;
      stkProperty: begin
        Next;
        Result := StmtProperty();
      end;
      stkFunction, stkProcedure, stkOperator, stkGeneric: begin
        if FLexer.PeekToken.Kind in ([stkIdentifier] + TopazOverloadableOperators) then begin
          Next;
          Result := StmtFunc();
        end else begin
          expr := ElmtExpression();
          Result := TTopazExpressionStatement.Create(expr);
          Expect(stkSemicolon);
        end;
      end;
      stkIf: begin
        Next;
        Result := StmtIf();
      end;
      stkWhile: begin
        Next;
        Result := StmtWhile();
      end;
      stkContinue: begin
        tok := FCurrent;
        Next;

        if Check(stkSemicolon) then begin
          Expect(stkSemicolon);
          Result := TTopazContinueStatement.Create(tok, nil);
        end else begin
          Expect(stkOn);
          expr := ElmtExpression(false);
          if not Check(stkSemicolon) then expr.Free;
          Expect(stkSemicolon);

          Result := TTopazContinueStatement.Create(tok, expr);
        end;
      end;
      stkBreak: begin
        tok := FCurrent;
        Next;

        if Check(stkSemicolon) then begin
          Expect(stkSemicolon);
          Result := TTopazBreakStatement.Create(tok, nil, nil, betDefault)
        end else begin
          exitexpr := nil;
          expr := nil;

          if Check(stkRoundLeft) then begin
            Expect(stkRoundLeft);

            if Check(stkExit) then begin
              Expect(stkExit);
              bet := betAll;
            end else begin
              bet := betParam;
              exitexpr := ElmtExpression(false);
            end;

            if not Check(stkRoundRight) and Assigned(exitexpr) then exitexpr.Free;
            Expect(stkRoundRight);

            if not Check(stkSemicolon) and Assigned(exitexpr) then exitexpr.Free;
          end;

          if Check(stkOn) then begin
            Expect(stkOn);
            expr := ElmtExpression(false);

            if not Check(stkSemicolon) then begin
              if Assigned(exitexpr) then expr.Free;
              expr.Free;
            end;
          end;

          Expect(stkSemicolon);

          Result := TTopazBreakStatement.Create(tok, expr, exitexpr, bet);
        end;
      end;
      stkAsm: begin
        Next;
        Result := StmtAsm();
      end;
      stkExit: begin
        Next;
        Result := StmtExit();
      end;
      stkUse: begin
        Next;
        Result := StmtUse();
      end;
      stkWith: begin
        Next;
        Result := StmtWith();
      end;
      stkCase: begin
        Next;
        Result := StmtCase();
      end;
      stkFor: begin
        Next;
        Result := StmtFor();
      end;
      stkRepeat: begin
        Next;
        Result := StmtRepeat();
      end;

      stkNone: FCurrent.Kind := stkEOF;
      else Result := StmtExpression(ASemicolon);
    end;
  except
    on e: Exception do begin
      if Assigned(Result) then Result.Free;
      Result := nil;

      FHasError := true;
      FCurrent := TTopazSourceToken.Create(stkEOF, 'EOF', TTopazSourcePosition.Empty, TTopazSourcePosition.Empty);
      FLastDoc := '';

      raise;
    end;
  end;

  if (Length(FLastDoc) > 0) and Assigned(Result) then begin
    Result.Doc := FLastDoc;

    if Result.Kind = skPack then
      for i := 0 to TTopazPackStatement(Result).Statements.Count-1 do
        TTopazPackStatement(Result).Statements[i].Doc := FLastDoc;

    FLastDoc := '';
  end;
end;

function TTopazParser.StmtVarConst(const AIsConst: Boolean): TTopazStatement;
var
  s: array of TTopazStatement = nil;
  n: TTopazSourceTokenArray = nil;
  t, pt: TTopazExpression;
  typed: boolean = false;
  i: SizeInt;
  v, pv: TTopazExpression;
  pos: TTopazSourcePosition;
begin
  SetLength(s, 0);
  SetLength(n, 0);

  pos := FPrevious.StartPos;

  repeat
    Expect(stkIdentifier);

    SetLength(n, Length(n)+1);
    n[High(n)] := FPrevious;

    if Check(stkColon) then break;
  until not Match([stkComma]);

  if Match([stkColon]) then begin
    t := ElmtTypeDecl;
    typed := true;
  end else t := nil;

  if (AIsConst or not typed) and not Match([stkAssign], false) then begin
    if Assigned(t) then t.Free;
    Expect(stkAssign);
  end;

  if Match([stkAssign]) then
    v := ElmtExpression(false)
  else
    v := nil;

  try
    for i := Low(n) to High(n) do begin
      SetLength(s, Length(s)+1);
      if not Assigned(t) then pt := nil
      else pt := t.Clone;
      if not Assigned(v) then pv := nil
      else pv := v.Clone;

      s[High(s)] := TTopazVarConstDeclStatement.Create(n[i], pt, pv, AIsConst);
    end;
  finally
    if Assigned(v) then v.Free;
    if Assigned(t) then t.Free;
  end;

  if Length(s) = 1 then
    Result := s[0]
  else
    Result := TTopazPackStatement.Create(TTopazStatements.Create(s));

  if not Check(stkSemicolon) then Result.Free;
  Expect(stkSemicolon);

  Result.StartPos := pos;
  Result.EndPos := FPrevious.EndPos;

  CheckElementDirectives(Result);
end;

function TTopazParser.StmtFunc: TTopazStatement;
var
  expr: TTopazDelegateExpression;
  name: TTopazSourceToken;
begin
  Result := nil;
  name := FCurrent;

  if IsBuiltInType(name.Term) then
    raise ETopazSourceError.Create(name.StartPos, name.EndPos, TOPAZ_RS_SOURCE_BUILTIN_NAMES_RESERVED, TOPAZ_SOURCE_BUILTIN_NAMES_RESERVED, FInterpreter);

  expr := ElmtDelegate(true) as TTopazDelegateExpression;
  Result := TTopazFuncDeclStatement.Create(name, expr);

  if expr.IsAbstract then exit;
  if not Check(stkSemicolon) then FreeAndNil(Result);
  Expect(stkSemicolon);
end;

function TTopazParser.StmtType: TTopazStatement;
begin
  raise Exception.Create('to do');
end;

function TTopazParser.StmtExpression(const ASemicolon: Boolean
  ): TTopazStatement;
var
  expr: TTopazExpression;
begin
  expr := ElmtExpression();
  Result := TTopazExpressionStatement.Create(expr);

  if not ASemicolon then exit;
  if not Check(stkSemicolon) then FreeAndNil(Result);
  Expect(stkSemicolon);
  CheckElementDirectives(Result);
end;

function TTopazParser.StmtProperty: TTopazStatement;
var
  t: TTopazSourceToken;
  r: TTopazPropertyDeclStatement absolute Result;
  tab: TTopazSourceTokenArray = nil;
  i: SizeInt;

  procedure CheckFunc(const AFunc: TTopazDelegateExpression; const AIsGetter: Boolean);
  begin
    //if
  end;

begin
  Result := nil;
  Match([stkIdentifier]);
  r := TTopazPropertyDeclStatement.Create(FPrevious, Default(TTopazSourceToken));

  if Match([stkSquareLeft]) then begin
    repeat
      Match([stkConst]);
      SetLength(tab, 0);

      repeat
        Expect(stkIdentifier);
        SetLength(tab, Length(tab)+1);
        tab[High(tab)] := FPrevious;

        if Check(stkColon) then break;
      until not Match([stkComma]);

      Expect(stkColon);
      Expect(stkIdentifier);

      for i := Low(tab) to High(tab) do
        r.Params.Add(TTopazSourceTokenPair.Create(tab[i], FPrevious));
    until not Match([stkSemicolon]);

    Expect(stkSquareRight);
  end;

  Expect(stkColon);
  Expect(stkIdentifier);
  r.Typ := FPrevious;

  if Match([stkRead]) then begin
    Expect(stkRoundLeft);
    r.ReadFunc := ElmtDelegate();
    //CheckFunc(r.ReadFunc, true);
    Expect(stkRoundRight);
  end;

  if Match([stkWrite]) then begin
    Expect(stkRoundLeft);
    r.WriteFunc := ElmtDelegate();
    //CheckFunc(r.WriteFunc, false);
    Expect(stkRoundRight);
  end;

  if Check(stkSquareLeft) then
    r.Attributes := ElmtAttributes();

  Expect(stkSemicolon);

  CheckElementDirectives(r);
end;

function TTopazParser.StmtIf: TTopazStatement;
var
  expr: TTopazExpression;
  btrue, belse: TTopazStatement;
begin
  expr := ElmtExpression();

  if not Check(stkThen) then expr.Free;
  Expect(stkThen);

  btrue := StmtDeclaration(false);

  if Check(stkElse) then begin
    Expect(stkElse);
    belse := StmtDeclaration();
  end else begin
    if not Check(stkSemicolon) and (btrue is TTopazExpressionStatement) then begin
      expr.Free;
      btrue.Free;
      Expect(stkSemicolon);
    end;

    belse := nil;
  end;

  Result := TTopazIfStatement.Create(expr, btrue, belse);
end;

function TTopazParser.StmtFor: TTopazStatement;
var
  spos: TTopazSourcePosition;
  cnt: TTopazSourceToken;
  cntcust: Boolean = false;
  cnttyp, cntinit, cntfin: TTopazExpression;
  cntdown: Boolean = false;
  body: TTopazStatement = nil;
  s: TTopazStatements;
begin
  spos := FPrevious.StartPos;
  cnttyp := nil;
  cntinit := nil;
  cntfin := nil;

  if Check(stkRoundLeft) then begin
    Expect(stkRoundLeft);

    raise Exception.Create('to do');

    Expect(stkRoundRight);
  end else begin
    if Check(stkVar) then begin
      Expect(stkVar);
      cntcust := true;
    end;

    Expect(stkIdentifier);
    cnt := FPrevious;

    try
      if Check(stkColon) then begin
        if not cntcust then
          Expect(stkAssign);

        Expect(stkColon);
        cnttyp := ElmtExpression(false);
      end else cnttyp := nil;

      if Check(stkAssign) then begin
        Expect(stkAssign);

        cntinit := ElmtExpression(false);

        cntdown := Check(stkDownto);
        if cntdown then
          Expect(stkDownto)
        else
          Expect(stkTo);

        cntfin := ElmtExpression(false);

        Result := TTopazSimpleForStatement.Create;
        with Result as TTopazSimpleForStatement do begin
          CustomCounter := cntcust;
          Counter := cnt;
          CounterType := cnttyp;
          IsDownto := cntdown;
          InitValue := cntinit;
          FinalValue := cntfin;
        end;
      end else begin
        raise Exception.Create('to do');
      end;
    except
      if Assigned(cnttyp) then cnttyp.Free;
      if Assigned(cntinit) then cntinit.Free;
      if Assigned(cntfin) then cntfin.Free;

      raise;
    end;
  end;

  Expect(stkDo);

  if not Check(stkSemicolon) then
    body := StmtDeclaration()
  else begin
    Expect(stkSemicolon);
    Result.EndPos := FPrevious.EndPos;
  end;

  if not Assigned(body) then
    body := TTopazBlockStatement.Create(TTopazStatements.Create)
  else if not (body is TTopazBlockStatement) then begin
    s := TTopazStatements.Create;
    s.Add(body);
    body := TTopazBlockStatement.Create(s);
  end;

  TTopazCustomForStatement(Result).Body := body;
  Result.StartPos := spos;

  if TTopazBlockStatement(body).Statements.Empty then
    Result.EndPos := FPrevious.EndPos
  else
    Result.EndPos := TTopazBlockStatement(body).Statements.Last.EndPos;
end;

function TTopazParser.StmtRepeat: TTopazStatement;
begin
  raise Exception.Create('to do');
end;

function TTopazParser.StmtWhile: TTopazStatement;
var
  spos: TTopazSourcePosition;
  expr: TTopazExpression;
  body: TTopazStatement = nil;
  s: TTopazStatements;
begin
  spos := FPrevious.StartPos;
  expr := ElmtExpression();

  if not Check(stkDo) then expr.Free;
  Expect(stkDo);

  if not Check(stkSemicolon) then begin
    try
      body := StmtDeclaration();
    except
      on Exception do begin
        expr.Free;
        raise;
      end;
    end;
  end else Expect(stkSemicolon);

  if not Assigned(body) then
    body := TTopazBlockStatement.Create(TTopazStatements.Create)
  else if not (body is TTopazBlockStatement) then begin
    s := TTopazStatements.Create;
    s.Add(body);
    body := TTopazBlockStatement.Create(s);
  end;

  Result := TTopazWhileStatement.Create(expr, body);
  Result.StartPos := spos;

  if TTopazBlockStatement(body).Statements.Empty then
    Result.EndPos := FPrevious.EndPos
  else
    Result.EndPos := TTopazBlockStatement(body).Statements.Last.EndPos;
end;

function TTopazParser.StmtExit: TTopazStatement;
var
  code: TTopazExpression = nil;
  pos: TTopazSourcePosition;
begin
  Result := nil;
  pos := FPrevious.StartPos;

  if not Check(stkSemicolon) then
    code := ElmtExpression(false);

  if not Check(stkSemicolon) and Assigned(code) then
    FreeAndNil(code);

  Expect(stkSemicolon);

  Result := TTopazExitStatement.Create(code);
  Result.SetPos(pos, FPrevious.EndPos);
end;

function TTopazParser.StmtUse: TTopazStatement;
var
  part: TTopazUseStatementPart;
  c: UnicodeChar;
  n, a: TTopazSourceToken;
begin
  Result := TTopazUseStatement.Create;
  Result.SetPos(FPrevious.StartPos, FPrevious.EndPos);

  try
    repeat
      Expect(stkIdentifier);
      if IsBuiltInType(FPrevious.Term) then
        raise ETopazSourceError.Create(FPrevious.StartPos, FPrevious.EndPos, TOPAZ_RS_SOURCE_BUILTIN_NAMES_RESERVED, TOPAZ_SOURCE_BUILTIN_NAMES_RESERVED, FInterpreter);

      part := TTopazUseStatement(Result).AddPart;

      part.Namespace.Add(FPrevious);
      while Match([stkDot]) do begin
        Expect(stkIdentifier);
        if IsBuiltInType(FPrevious.Term) then
          raise ETopazSourceError.Create(FPrevious.StartPos, FPrevious.EndPos, TOPAZ_RS_SOURCE_BUILTIN_NAMES_RESERVED, TOPAZ_SOURCE_BUILTIN_NAMES_RESERVED, FInterpreter);
        part.Namespace.Add(FPrevious);
      end;

      if Match([stkRoundLeft]) then begin
        if Match([stkAsterisk]) then
          part.Elements.Add(TTopazSourceTokenPair.Create(FPrevious, FPrevious))
        else repeat
          Expect(stkIdentifier);
          n := FPrevious;

          if Match([stkAs]) then begin
            Expect(stkIdentifier);
            a := FPrevious;
          end else a := Default(TTopazSourceToken);

          if IsBuiltInType(a.Term) then
            raise ETopazSourceError.Create(a.StartPos, a.EndPos, TOPAZ_RS_SOURCE_BUILTIN_NAMES_RESERVED, TOPAZ_SOURCE_BUILTIN_NAMES_RESERVED, FInterpreter);
          if IsBuiltInType(n.Term) then
            raise ETopazSourceError.Create(n.StartPos, n.EndPos, TOPAZ_RS_SOURCE_BUILTIN_NAMES_RESERVED, TOPAZ_SOURCE_BUILTIN_NAMES_RESERVED, FInterpreter);

          part.Elements.Add(TTopazSourceTokenPair.Create(n, a));
        until not Match([stkComma]);

        Expect(stkRoundRight);
      end else if Match([stkAs]) then begin
        Expect(stkIdentifier);
        if IsBuiltInType(FPrevious.Term) then
          raise ETopazSourceError.Create(FPrevious.StartPos, FPrevious.EndPos, TOPAZ_RS_SOURCE_BUILTIN_NAMES_RESERVED, TOPAZ_SOURCE_BUILTIN_NAMES_RESERVED, FInterpreter);
        part.NamespaceAlias := TopazUpperCase(FPrevious.Term);
      end;

      if Match([stkIn]) then begin
        Match([stkString]);
        part.Path := FPrevious.Term;

        for c in ['\', '/'] do
          UnicodeStringReplace(FPrevious.Term, c, DirectorySeparator, [rfReplaceAll]);
      end;
    until not Match([stkComma]);

    Expect(stkSemicolon);

    Result.EndPos := FPrevious.EndPos;

    CheckElementDirectives(Result);
  except
    on e: Exception do begin
      FreeAndNil(Result);
      raise;
    end;
  end;
end;

function TTopazParser.StmtWith: TTopazStatement;
var
  refs: TTopazPackExpression = nil;
  body: TTopazStatement = nil;
  spos: TTopazSourcePosition;
begin
  Result := nil;

  try
    spos := FCurrent.StartPos;
    refs := ElmtExpressions() as TTopazPackExpression;

    Expect(stkDo);

    body := StmtDeclaration(true);

    Result := TTopazWithStatement.Create(refs, body);
    Result.SetPos(spos, FCurrent.EndPos);
  except
    if Assigned(Result) then
      FreeAndNil(Result)
    else begin
      if Assigned(refs) then
        FreeAndNil(refs);
      if Assigned(body) then
        FreeAndNil(body);
    end;

    raise;
  end;
end;

function TTopazParser.StmtCase: TTopazStatement;
var
  cs: TTopazCaseStatement absolute Result;
  expr: TTopazExpression;
  stmt: TTopazStatement;
begin
  Result := TTopazCaseStatement.Create;
  Result.SetPos(FPrevious.StartPos, FPrevious.EndPos);

  try
    cs.Value := ElmtExpression(false);

    Expect(stkOf);

    while not Match([stkEnd]) and not Assigned(cs.DefaultCase) do begin
      if Match([stkElse]) then begin
        if Match([stkSemicolon]) then stmt := nil
        else stmt := StmtDeclaration();
        cs.DefaultCase := TTopazCaseStatementPart.Create(nil, stmt);
      end else begin
        expr := ElmtExpressions(false, []);

        //for expr

        Expect(stkColon);
        if Match([stkSemicolon]) then stmt := nil
        else stmt := StmtDeclaration();
        cs.Cases.Add(TTopazCaseStatementPart.Create(expr, stmt));
        expr := nil;
      end;
      stmt := nil;
    end;

    Expect(stkSemicolon);
    Result.EndPos := FPrevious.EndPos;
  except
    if Assigned(Result) then
      FreeAndNil(Result);
    if Assigned(expr) then
      expr.Free;
    if Assigned(stmt) then
      stmt.Free;

    raise;
  end;
end;

function TTopazParser.StmtAsm: TTopazStatement;
var
  expr: TTopazExpression = nil;
  instr: TTopazAssemblyInstructions = nil;
  pos: TTopazSourcePosition;
  tval: TTopazSourceToken;
  ik: TTopazAssemblyInstructionKind;
begin
  Result := nil;
  pos := FCurrent.StartPos;

  if Check(stkArrow) then begin
    Expect(stkArrow);
    Expect(stkExternal);
    Expect(stkIn);

    expr := ElmtExpression(false);
    if not Check(stkSemicolon) then
      FreeAndNil(expr);

    Expect(stkSemicolon);
    Result := TTopazAssemblyStatement.Create(expr);
    Result.SetPos(pos, expr.EndPos);
  end else begin
    instr := TTopazAssemblyInstructions.Create;
    Result := TTopazAssemblyStatement.Create(instr);

    try
      while not (FCurrent.Kind in [stkEOF, stkEnd]) do begin
        Next;

        case TopazUpperCase(FPrevious.Term) of
          'CALC': begin
            Expect(stkDot);
            Next;

            case TopazUpperCase(FPrevious.Term) of
              'ADD': instr.Add(TTopazAssemblyInstructionCalc.Create(aikAdd));
              'SUB': instr.Add(TTopazAssemblyInstructionCalc.Create(aikSub));
              'MUL': instr.Add(TTopazAssemblyInstructionCalc.Create(aikMul));
              'DIV': instr.Add(TTopazAssemblyInstructionCalc.Create(aikDiv));
              'MOD': instr.Add(TTopazAssemblyInstructionCalc.Create(aikMod));
              'SHR': instr.Add(TTopazAssemblyInstructionCalc.Create(aikShr));
              'SHL': instr.Add(TTopazAssemblyInstructionCalc.Create(aikShl));
              'POW': instr.Add(TTopazAssemblyInstructionCalc.Create(aikPow));
              'AND': instr.Add(TTopazAssemblyInstructionCalc.Create(aikAnd));
              'OR': instr.Add(TTopazAssemblyInstructionCalc.Create(aikOr));
              'XOR': instr.Add(TTopazAssemblyInstructionCalc.Create(aikXor));
              'INC': instr.Add(TTopazAssemblyInstructionCalc.Create(aikInc));
              'DEC': instr.Add(TTopazAssemblyInstructionCalc.Create(aikDec));
              'NEG': instr.Add(TTopazAssemblyInstructionCalc.Create(aikNeg));
              'MIN': instr.Add(TTopazAssemblyInstructionCalc.Create(aikMin));
              'MAX': instr.Add(TTopazAssemblyInstructionCalc.Create(aikMax));
              'FLOOR': instr.Add(TTopazAssemblyInstructionCalc.Create(aikFloor));
              'CEIL': instr.Add(TTopazAssemblyInstructionCalc.Create(aikCeil));
              'TRUNC': instr.Add(TTopazAssemblyInstructionCalc.Create(aikTrunc));
              'ABS': instr.Add(TTopazAssemblyInstructionCalc.Create(aikAbs));
              'SGN': instr.Add(TTopazAssemblyInstructionCalc.Create(aikSgn));
              'POPCNT': instr.Add(TTopazAssemblyInstructionCalc.Create(aikPopcnt));
              else raise ETopazSourceError.Create(FPrevious.StartPos, FPrevious.EndPos, TOPAZ_RS_RUNTIME_INVALID_ASM_INSTRUCTION, TOPAZ_RUNTIME_INVALID_ASM_INSTRUCTION, FInterpreter);
            end;
          end;
          'VAR': begin
            Expect(stkDot);
            Expect(stkIdentifier);

            case TopazUpperCase(FPrevious.Term) of
              'SET': begin
                Expect(stkIdentifier);
                instr.Add(TTopazAssemblyInstructionVarSet.Create(FPrevious.Term));
              end;
              'POP': begin
                Expect(stkIdentifier);
                instr.Add(TTopazAssemblyInstructionVarPop.Create(FPrevious.Term));
              end;
              'CLEAR': instr.Add(TTopazAssemblyInstructionVarClear.Create);
              'I32', 'I64', 'U32', 'U64', 'F32', 'F64', 'CHR', 'WCHR', 'BOOL': begin
                case TopazUpperCase(FPrevious.Term) of
                  'I32': ik := aikI32;
                  'I64': ik := aikI64;
                  'U32': ik := aikU32;
                  'U64': ik := aikU64;
                  'F32': ik := aikF32;
                  'F64': ik := aikF64;
                  'CHR': ik := aikChr;
                  'WCHR': ik := aikWchr;
                  'BOOL': ik := aikBool;
                end;

                Expect(stkIdentifier);
                instr.Add(TTopazAssemblyInstructionVarDecl.Create(ik, FPrevious.Term));
              end;
              else raise ETopazSourceError.Create(FPrevious.StartPos, FPrevious.EndPos, TOPAZ_RS_RUNTIME_INVALID_ASM_INSTRUCTION, TOPAZ_RUNTIME_INVALID_ASM_INSTRUCTION, FInterpreter);
            end;
          end;
          'SHARED': begin
            Expect(stkDot);
            Expect(stkIdentifier);
            tval := FPrevious;
            Expect(stkIdentifier);

            case TopazUpperCase(tval.Term) of
              'GET': instr.Add(TTopazAssemblyInstructionSharedGet.Create(FPrevious.Term));
              'SET': instr.Add(TTopazAssemblyInstructionSharedSet.Create(FPrevious.Term));
              else raise ETopazSourceError.Create(FPrevious.StartPos, FPrevious.EndPos, TOPAZ_RS_RUNTIME_INVALID_ASM_INSTRUCTION, TOPAZ_RUNTIME_INVALID_ASM_INSTRUCTION, FInterpreter);
            end;
          end;

          else raise ETopazSourceError.Create(FPrevious.StartPos, FPrevious.EndPos, TOPAZ_RS_RUNTIME_INVALID_ASM_INSTRUCTION, TOPAZ_RUNTIME_INVALID_ASM_INSTRUCTION, FInterpreter);
        end;
      end;

      Expect(stkEnd);
      //Expect(stkSemicolon);

      Result.SetPos(pos, FPrevious.EndPos);
    except
      on e: Exception do begin
        if Assigned(Result) then
          FreeAndNil(Result);

        raise;
      end;
    end;
  end;
end;

function TTopazParser.ElmtExpression(const AWithAsgn: Boolean;
  const ATypeDeclAsgn: Boolean; AArraySpreads: Boolean): TTopazExpression;
var
  t: TTopazSourceToken;
  e, pom: TTopazExpression;
begin
  Result := nil;

  if AArraySpreads and Check(stkRangeDots) then begin
    Expect(stkRangeDots);
    Expect(stkIdentifier);
    exit(TTopazArraySpreadExpression.Create(FPrevious));
  end;

  try
    if ATypeDeclAsgn then
      Result := ElmtNilCoalescing
    else
      Result := ElmtRelational;
  except
    if Assigned(Result) then
      Result.Free;

    Result := nil;

    raise;
  end;

  if AWithAsgn and Match([stkAssign, stkPlusEqual, stkMinusEqual, stkAsteriskEqual, stkDivEqual]) then begin
    t := FPrevious;
    e := ElmtExpression(AWithAsgn);

    if Result.Kind = ekVarConst then begin
      pom := Result;
      try
        Result := TTopazAssignmentExpression.Create(TTopazVarConstExpression(Result).Identifier, t, e);
      finally
        pom.Free;
      end;
    end else if Assigned(e) then begin //// poprawić na Result.Kind in []
      Result := TTopazComplexAssignmentExpression.Create(Result, e, t);
    end else begin
      if Assigned(e) then FreeAndNil(e);
      if Assigned(Result) then FreeAndNil(Result);

      raise ETopazSourceError.Create(FCurrent.StartPos, FCurrent.EndPos, TOPAZ_RS_SOURCE_ILLEGAL_ASSIGNMENT, TOPAZ_SOURCE_INVALID_ASSIGNMENT, FInterpreter);
    end;
  end;

  if not (Result.Kind in [ekAssignment, ekComplexAssignment]) and not ATypeDeclAsgn and Match([stkRangeDots]) then begin
    e := ElmtExpression(false, true);
    Result := TTopazTypeDeclRangeExpression.Create(Result, e);
  end;
end;

function TTopazParser.ElmtExpressions(const AWithAsgn: Boolean;
  const ATokensStop: TTopazSourceTokenKinds; AArraySpreads: Boolean
  ): TTopazExpression;
var
  p: array of TTopazExpression = nil;
  spos: TTopazSourcePosition;
  i: SizeInt;
begin
  Result := nil;
  SetLength(p, 0);
  spos := FCurrent.StartPos;

  try
    if not Match(ATokensStop, false) then
    repeat
      SetLength(p, Length(p)+1);
      p[High(p)] := nil;
      p[High(p)] := ElmtExpression(AWithAsgn, false, true);
    until not Match([stkComma]);
  except
    for i := Low(p) to High(p) do
      if Assigned(p[i]) then
        p[i].Free;

    raise;
  end;

  Result := TTopazPackExpression.Create;
  TTopazPackExpression(Result).Elements.SetArray(p);
  Result.SetPos(spos, FPrevious.EndPos);
end;

function TTopazParser.ElmtRelational: TTopazExpression;
begin
  Result := ElmtBinary(@ElmtNilCoalescing, @ElmtNilCoalescing, [stkEqual, stkNotEqual,
    stkLess, stkLessEqual, stkGreater, stkGreaterEqual, stkIn,
    stkIs]);
end;

function TTopazParser.ElmtNilCoalescing: TTopazExpression;
begin
  Result := ElmtBinary(@ElmtComplex, @ElmtComplex, [stkNilCoalescing]);
end;

function TTopazParser.ElmtComplex: TTopazExpression;
begin
  Result := ElmtBinary(@ElmtMultiOrCast, @ElmtMultiOrCast, [stkPlus, stkMinus,
    stkOr, stkXor]);
end;

function TTopazParser.ElmtMultiOrCast: TTopazExpression;
begin
  Result := ElmtBinary(@ElmtPower, @ElmtPower, [stkAsterisk, stkAnd, stkDivI,
    stkDivR, stkMod, stkShl, stkShr, stkDifference, stkAs]);
end;

function TTopazParser.ElmtPower: TTopazExpression;
begin
  Result := ElmtBinary(@ElmtUnary, @ElmtUnary, [stkPower]);
end;

function TTopazParser.ElmtUnary: TTopazExpression;
var
  op: TTopazSourceToken;
begin
  if Match([stkNot, stkPlus, stkMinus]) then begin
    op := FPrevious;
    Result := ElmtUnary();
    Result := TTopazUnaryExpression.Create(Result, op);
  end else Result := ElmtCall();
end;

function TTopazParser.ElmtBinary(const AFirst,
  ASecond: TTopazParserBinaryOperation; const AKinds: TTopazSourceTokenKinds
  ): TTopazExpression;
var
  op: TTopazSourceToken;
  bin: TTopazBinaryExpression absolute Result;
  expr: TTopazExpression = nil;
  objl, objr, objw: TTopazObject;
begin
  Result := AFirst();

  while Match(AKinds) do begin
    op := FPrevious;

    try
      expr := ASecond();
    except
      if Assigned(expr) then
        expr.Free;
      if Assigned(Result) then
        Result.Free;

      Result := nil;
      raise;
    end;

    Result := TTopazBinaryExpression.Create(Result, expr, op);

    // constant evaluation while parsing (optimization)
    if (bin.Left.Kind = ekLiteral) and (bin.Right.Kind = ekLiteral) then begin
      objl := TTopazObject(TTopazLiteralExpression(bin.Left).ObjectPtr);
      objr := TTopazObject(TTopazLiteralExpression(bin.Right).ObjectPtr);
      objw := nil;

      try
        case op.Kind of
          stkPlus: objw := objl.OpAdd(objr);
          stkMinus: objw := objl.OpSub(objr);
          stkAsterisk: objw := objl.OpMul(objr);
          stkDivI: objw := objl.OpIDiv(objr);
          stkDivR: objw := objl.OpRDiv(objr);
          stkMod: objw := objl.OpMod(objr);
          stkPower: objw := objl.OpPower(objr);
          stkShl: objw := objl.OpShl(objr);
          stkShr: objw := objl.OpShr(objr);
          stkNotEqual: objw := objl.OpNotEqual(objr);
          stkEqual: objw := objl.OpEqual(objr);
          stkLess: objw := objl.OpLess(objr);
          stkLessEqual: objw := objl.OpLessEqual(objr);
          stkGreater: objw := objl.OpGreater(objr);
          stkGreaterEqual: objw := objl.OpGreaterEqual(objr);
          stkDifference: objw := objl.OpDifference(objr);
          stkIn: objw := objl.OpIn(objr);
          stkIs: objw := objl.OpIs(objr);
          stkAs: objw := objl.OpAs(objr);
          stkAnd: objw := objl.OpAnd(objr);
          stkOr: objw := objl.OpOr(objr);
          stkXor: objw := objl.OpXor(objr);
          else raise Exception.Create('');
        end;
      except
        if Assigned(objw) then
          FreeAndNil(objw);
      end;

      if Assigned(objw) then begin
        expr := Result;
        Result := TTopazLiteralExpression.Create(TTopazSourceToken.Create(op.Kind, objw.AsString, bin.Left.StartPos, bin.Right.EndPos), objw);
        expr.Free;
        expr := nil;
      end;
    end;
  end;
end;

function TTopazParser.ElmtCall: TTopazExpression;
var
  p: TTopazSourceTokenKind;
  args: TTopazExpression;
begin
  Result := ElmtBasic;

  try
    while true do begin
      CheckNilCondition(Result);

      if Match([stkRoundLeft, stkSquareLeft]) then begin
        if FPrevious.Kind = stkRoundLeft then
          p := stkRoundRight
        else
          p := stkSquareRight;

        args := ElmtExpressions(false, [p]);

        if p = stkSquareRight then
          Result := TTopazRetrieveExpression.Create(rkBrackets, Result, args)
        else
          Result := TTopazCallExpression.Create(Result, args);

        CheckNilCondition(Result);

        if not Check(p) and Assigned(Result) then Result.Free;
        Expect(p);
      end else if Match([stkDot]) then begin
        if Match([stkRead, stkWrite], false) then
          FCurrent.Kind := stkIdentifier;

        CheckNilCondition(Result);

        if Check(stkSpecialize) then begin
          args := ElmtSpecialize();
          Result := TTopazRetrieveExpression.Create(rkDot, Result);
          TTopazRetrieveExpression(Result).Specialized := args;
        end else begin
          if not Match([stkType, stkAttribute]) then begin
            if not Check(stkIdentifier) and Assigned(Result) then
              Result.Free;
            Expect(stkIdentifier);
          end;

          Result := TTopazRetrieveExpression.Create(rkDot, Result, FPrevious);
        end;
      end else break;
    end;
  except
    on e: Exception do begin
      FreeAndNil(Result);
      raise;
    end;
  end;
end;

function TTopazParser.ElmtBasic: TTopazExpression;
var
  a: TTopazSourceToken;
  e: TTopazExpression;
  vi: QWord;
begin
  Result := nil;

  if Match([stkString]) then begin
    a := FPrevious;
    Result := TTopazLiteralExpression.Create(a, FInterpreter.CreateObject(TTopazObject.Create(UnicodeString(a.Term))));
  end else if Match([stkChar]) then begin
    a := FPrevious;
    try
      vi := StrToQWord(a.Term{%H-});
    except
      on e: Exception do
        raise ETopazSourceError.Create(FCurrent.StartPos, FCurrent.EndPos, UnicodeFormat(TOPAZ_RS_SOURCE_INVALID_NUMBER, [a.Term]), TOPAZ_SOURCE_INVALID_NUMBER, FInterpreter);
    end;
    if vi > 255 then
      Result := TTopazLiteralExpression.Create(a, FInterpreter.CreateObject(TTopazObject.Create(WideChar(vi))))
    else
      Result := TTopazLiteralExpression.Create(a, FInterpreter.CreateObject(TTopazObject.Create(Char(vi))));
  end else if Match([stkTrue, stkFalse]) then begin
    a := FPrevious;
    Result := TTopazLiteralExpression.Create(a, FInterpreter.CreateObject(TTopazObject.Create(a.Kind = stkTrue)));
  end else if Match([stkInteger]) then begin
    a := FPrevious;
    try
      vi := StrToQWord(a.Term{%H-});
    except
      on e: Exception do
        raise ETopazSourceError.Create(FCurrent.StartPos, FCurrent.EndPos, UnicodeFormat(TOPAZ_RS_SOURCE_INVALID_NUMBER, [a.Term]), TOPAZ_SOURCE_INVALID_NUMBER, FInterpreter);
    end;
    if vi < 2147483648 then
      Result := TTopazLiteralExpression.Create(a, FInterpreter.CreateObject(TTopazObject.Create(LongInt(vi))))
    else if vi < 9223372036854775808 then
      Result := TTopazLiteralExpression.Create(a, FInterpreter.CreateObject(TTopazObject.Create(Int64(vi))))
    else Result := TTopazLiteralExpression.Create(a, FInterpreter.CreateObject(TTopazObject.Create(vi)));
  end else if Match([stkFloat]) then begin
    a := FPrevious;
    Result := TTopazLiteralExpression.Create(a, FInterpreter.CreateObject(TTopazObject.Create(Double(StrToFloat(a.Term{%H-}, TopazConvertFormatSettings)))));
  end else if Match([stkNil]) then begin
    Result := TTopazLiteralExpression.Create(FPrevious, FInterpreter.CreateObject(TTopazObject.Create));
  end else if Match([stkIdentifier, stkResult, stkVarArgs, stkType]) then begin
    Result := TTopazVarConstExpression.Create(FPrevious, true);
  end else if Match([stkRoundLeft]) then begin
    e := ElmtExpression();
    Expect(stkRoundRight);
    Result := e;
  end else if Match([stkSelf]) then begin
    Result := TTopazSelfExpression.Create(FPrevious);
  end else if Match([stkInherited]) then begin
    a := FPrevious;
    Expect(stkIdentifier);
    Result := TTopazInheritedExpression.Create(a, FPrevious);
  end else if Match([stkSquareLeft]) then begin
    a := FPrevious;
    Result := ElmtExpressions(false, [stkSquareRight]);
    if not Check(stkSquareRight) then
      FreeAndNil(Result);
    Expect(stkSquareRight);
    Result := TTopazListExpression.Create(a, FPrevious, Result);
  end else if Match([stkFunction, stkProcedure, stkGeneric]) then begin
    Result := ElmtDelegate();
  end else if Check(stkSpecialize) then begin
    Result := ElmtSpecialize();
  end else if Check(stkInline) then begin
    Result := ElmtInline();
  end else if Check(stkEnhancedString) then begin
    Result := ElmtEnhancedString();
  end else raise ETopazSourceError.Create(FCurrent.StartPos, FCurrent.EndPos, TOPAZ_RS_SOURCE_ILLEGAL_EXPRESSION, TOPAZ_SOURCE_ILLEGAL_EXPRESSION, FInterpreter);

  CheckNilCondition(Result);
end;

function TTopazParser.ElmtEnhancedString: TTopazExpression;
var
  es: TTopazEnhancedStringExpression absolute Result;
  expr: TTopazExpression;
begin
  Result := nil;
  Expect(stkEnhancedString);
  Result := TTopazEnhancedStringExpression.Create;
  es.Elements.Add(TTopazLiteralExpression.Create(FPrevious, FInterpreter.CreateObject(TTopazObject.Create(UnicodeString(FPrevious.Term)))));

  try
    while Match([stkEnhancedString, stkInterpolationStart]) do begin
      if FPrevious.Kind = stkEnhancedString then
        es.Elements.Add(TTopazLiteralExpression.Create(FPrevious, FInterpreter.CreateObject(TTopazObject.Create(UnicodeString(FPrevious.Term)))))
      else begin
        expr := ElmtExpression(false);
        es.Elements.Add(expr);
        Expect(stkInterpolationEnd);
      end;
    end;
  except
    on Exception do begin
      FreeAndNil(Result);
      raise;
    end;
  end;
end;

function TTopazParser.ElmtDelegate(const AWithName: Boolean): TTopazExpression;
var
  an: TTopazDelegateExpression absolute Result;
  ft: TTopazFuncType;
  isconst, isref, hasdef, gendirs, islambda: boolean;
  names: TTopazSourceTokenArray = nil;
  exprtyp, exprdef, exprtypc, exprdefc: TTopazExpression;
  st: TTopazStatement;
  i, j: SizeInt;
  dirhint: TTopazHintDirectiveKind;
  tok: TTopazSourceToken;
begin
  case FPrevious.Kind of
    stkFunction: ft := fdtFunction;
    stkProcedure: ft := fdtProcedure;
    stkOperator: ft := fdtOperator;
    stkConstructor: ft := fdtConstructor;
    stkDestructor: ft := fdtDestructor;
    stkGeneric: ft := fdtGeneric;
  end;

  Result := TTopazDelegateExpression.Create(ft);

  try
    case ft of
      fdtFunction, fdtProcedure, fdtGeneric:
        if AWithName then Expect(stkIdentifier);
      fdtOperator:
        if not Match(TopazOverloadableOperators) then Expect(stkOperator);
      fdtConstructor, fdtDestructor:
        Expect(stkIdentifier);
    end;

    if (ft = fdtGeneric) and Check(stkLess) then begin
      Expect(stkLess);
      repeat
        Expect(stkIdentifier);
        FPrevious.Term := TopazUpperCase(FPrevious.Term);

        if IsBuiltInType(FPrevious.Term) then
          raise ETopazSourceError.Create(FPrevious.StartPos, FPrevious.EndPos, TOPAZ_RS_SOURCE_BUILTIN_NAMES_RESERVED, TOPAZ_SOURCE_BUILTIN_NAMES_RESERVED, FInterpreter);
        if an.GenericSpecs.Find(FPrevious) > -1 then
          raise ETopazSourceError.Create(FPrevious.StartPos, FPrevious.EndPos, UnicodeFormat(TOPAZ_RS_SOURCE_DUPLICATE_IDENT, [FPrevious.Term]), TOPAZ_SOURCE_DUPLICATE_IDENT, FInterpreter);

        an.GenericSpecs.Add(FPrevious);
      until not Match([stkComma]);
      Expect(stkGreater);
    end;

    Expect(stkRoundLeft);
    hasdef := false;
    while not Check(stkRoundRight) do begin
      isconst := false;
      isref := false;
      if Check(stkConst) then begin
        isconst := true;
        Expect(stkConst);
      end else if Check(stkVar) then begin
        isref := true;
        Expect(stkVar);
      end;
      SetLength(names, 0);

      repeat
        Expect(stkIdentifier);
        FPrevious.Term := TopazUpperCase(FPrevious.Term);

        if IsBuiltInType(FPrevious.Term) then
          raise ETopazSourceError.Create(FPrevious.StartPos, FPrevious.EndPos, TOPAZ_RS_SOURCE_BUILTIN_NAMES_RESERVED, TOPAZ_SOURCE_BUILTIN_NAMES_RESERVED, FInterpreter);
        if TTopazSourceTokenArrayHelper.FindElement(names, FPrevious) > -1 then
          raise ETopazSourceError.Create(FPrevious.StartPos, FPrevious.EndPos, UnicodeFormat(TOPAZ_RS_SOURCE_DUPLICATE_IDENT, [FPrevious.Term]), TOPAZ_SOURCE_DUPLICATE_IDENT, FInterpreter);

        for j := 0 to an.Params.Count-1 do begin
          if an.Params[j].Name = FPrevious then
            raise ETopazSourceError.Create(FPrevious.StartPos, FPrevious.EndPos, UnicodeFormat(TOPAZ_RS_SOURCE_DUPLICATE_IDENT, [FPrevious.Term]), TOPAZ_SOURCE_DUPLICATE_IDENT, FInterpreter);
        end;

        SetLength(names, Length(names)+1);
        names[High(names)] := FPrevious;
        if Check(stkComma) then Expect(stkComma);
      until Match([stkColon]);

      exprtyp := ElmtTypeDecl;
      exprdef := nil;
      if Check(stkAssign) or hasdef then begin
        try
          Match([stkAssign]);
          hasdef := true;
          exprdef := ElmtExpression(false);
        except
          on Exception do begin
            exprtyp.Free;
            raise;
          end;
        end;
      end;

      try
        for i := Low(names) to High(names) do begin
          if Assigned(exprtyp) then exprtypc := exprtyp.Clone else exprtypc := nil;
          if Assigned(exprdef) then exprdefc := exprdef.Clone else exprdefc := nil;
          an.Params.Add(TTopazFuncParamDecl.Create(names[i], exprtypc, exprdefc, isref, isconst));
        end;

        if Assigned(exprdef) then exprdef.Free;
        if Assigned(exprtyp) then exprtyp.Free;
      except
        on Exception do begin
          if Assigned(exprdef) then exprdef.Free;
          if Assigned(exprtyp) then exprtyp.Free;
          raise;
        end;
      end;

      if not Check(stkRoundRight) then
        Expect(stkSemicolon);
    end;
    Expect(stkRoundRight);

    if ft in [fdtFunction, fdtOperator] then begin
      Expect(stkColon);
      an.Returns := ElmtExpression(false);
    end else if ft = fdtGeneric then begin
      tok := FPrevious;
      tok.Kind := stkIdentifier;
      tok.Term := 'AUTO';
      an.Returns := TTopazVarConstExpression.Create(tok, true);
    end;

    islambda := false;
    if not Check(stkArrow) then begin
      gendirs := (ft = fdtGeneric) and Match([stkRoundLeft]);
      if not gendirs then Expect(stkSemicolon);

      CheckElementDirectives(Result, true, true);

      if gendirs then Match([stkRoundRight]);

      if Match([stkArrow]) then islambda := true;
    end else begin
      islambda := true;
      Expect(stkArrow);
    end;

    if islambda and Check(stkExternal) then begin
      Expect(stkExternal);

      if not Check(stkIn) or not AWithName then
        an.ExternalName := ElmtExpression(false);

      Expect(stkIn);
      an.ExternalDLL := ElmtExpression(false);
      an.IsExternal := true;
    end else if islambda and (ft in [fdtFunction, fdtProcedure, fdtGeneric, fdtOperator]) then begin
      if an.IsAbstract then
        raise ETopazSourceError.Create(an.StartPos, an.EndPos, TOPAZ_RS_SOURCE_ABSTRACT_HAS_BODY, TOPAZ_SOURCE_ABSTRACT_HAS_BODY, FInterpreter)
      else if (ft = fdtGeneric) and Check(stkBegin) then begin
        Expect(stkBegin);
        an.Body := StmtBlock();
      end else begin
        an.Body := TTopazStatements.Create;
        if ft = fdtFunction then begin
          tok := FPrevious;
          exprdefc := ElmtExpression();
          an.Body.Add(TTopazExpressionStatement.Create(TTopazAssignmentExpression.Create(TTopazSourceToken.Create(stkIdentifier, 'RESULT', tok.StartPos, tok.EndPos), TTopazSourceToken.Create(stkAssign, ':=', tok.StartPos, tok.EndPos), exprdefc)));
        end else begin
          st := StmtExpression(false);
          an.Body.Add(st);
        end;
      end;
    end else if Check(stkBegin) then begin
      Expect(stkBegin);

      if an.IsAbstract then
        raise ETopazSourceError.Create(FPrevious.StartPos, FPrevious.EndPos, TOPAZ_RS_SOURCE_ABSTRACT_HAS_BODY, TOPAZ_SOURCE_ABSTRACT_HAS_BODY, FInterpreter);

      an.Body := StmtBlock();
    end;

    if an.IsAbstract and Assigned(an.Body) and not an.Body.Empty then
      raise ETopazSourceError.Create(an.Body.First.StartPos, an.Body.Last.EndPos, TOPAZ_RS_SOURCE_ABSTRACT_HAS_BODY, TOPAZ_SOURCE_ABSTRACT_HAS_BODY, FInterpreter);
  except
    if Assigned(Result) then
      FreeAndNil(Result);

    raise;
  end;
end;

function TTopazParser.ElmtAttribute: TTopazExpression;
var
  t: TTopazSourceToken;
  args: TTopazExpression = nil;
begin
  Expect(stkIdentifier);
  t := FPrevious;
  t.Term := 'CREATE';
  Result := TTopazRetrieveExpression.Create(rkDot, TTopazVarConstExpression.Create(FPrevious, true), t);

  if Match([stkRoundLeft]) then begin
    if not Match([stkRoundRight]) then begin
      args := ElmtExpressions(false);
      Expect(stkRoundRight);
    end;
  end;

  Result := TTopazCallExpression.Create(Result, args);
end;

function TTopazParser.ElmtAttributes(AExistingList: TTopazExpression
  ): TTopazExpression;
var
  p: array of TTopazExpression = nil;
  spos: TTopazSourceToken;
begin
  Expect(stkAttribute);
  Expect(stkRoundLeft);
  spos := FPrevious;
  SetLength(p, 0);

  repeat
    SetLength(p, Length(p)+1);
    p[High(p)] := ElmtAttribute;
  until not Match([stkComma]);

  Expect(stkRoundRight);

  if Assigned(AExistingList) then begin
    Result := AExistingList;
    TTopazListExpression(Result).RightBracket := FPrevious;
    TTopazPackExpression(TTopazListExpression(Result).Elements).Elements.Append(p);
  end else begin
    Result := TTopazPackExpression.Create;
    TTopazPackExpression(Result).Elements.SetArray(p);
    Result := TTopazListExpression.Create(spos, FPrevious, Result);
  end;
end;

function TTopazParser.ElmtSpecialize: TTopazExpression;
var
  id, spos: TTopazSourceToken;
  tab: TTopazSourceTokenArray = nil;
  spec: TTopazSpecializeExpression absolute Result;
begin
  Result := nil;
  Expect(stkSpecialize);
  spos := FPrevious;
  Expect(stkIdentifier);
  id := FPrevious;

  Expect(stkLess);
  SetLength(tab, 0);
  repeat
    Expect(stkIdentifier);
    SetLength(tab, Length(tab)+1);
    tab[High(tab)] := FPrevious;

    if Check(stkGreater) then break;
  until not Match([stkComma]);
  Expect(stkGreater);

  Result := TTopazSpecializeExpression.Create(id);
  spec.Types.SetArray(tab);
  spec.SetPos(spos.StartPos, FPrevious.EndPos);
end;

function TTopazParser.ElmtTypeDecl: TTopazExpression;
var
  td: TTopazTypeDeclExpression;
  exf, ext: TTopazExpression;
begin
  Result := nil;
  exf := nil;
  ext := nil;

  case FCurrent.Kind of
    stkIdentifier, stkDelegate: begin
      Next;
      Result := TTopazTypeDeclExpression.Create(FPrevious);
    end;
    stkSpecialize: Result := ElmtSpecialize;
    stkArray: begin
      Next;
      Expect(stkOf);
      Expect(stkIdentifier);
      td := TTopazTypeDeclExpression.Create(FPrevious);
      Result := TTopazTypeDeclArrayExpression.Create(td);
    end;
    else begin
      try
        exf := ElmtExpression(false, true);
        Expect(stkRangeDots);
        ext := ElmtExpression(false, true);
        Result := TTopazTypeDeclRangeExpression.Create(exf, ext);
      except
        on e: exception do begin
          if Assigned(exf) then exf.Free;
          if Assigned(ext) then ext.Free;

          raise ETopazSourceError.Create(FCurrent.StartPos, FCurrent.EndPos, TOPAZ_RS_SOURCE_INVALID_TYPE_DECL, TOPAZ_SOURCE_INVALID_TYPE_DECL, FInterpreter);
        end;
      end;
    end;
  end;
end;

function TTopazParser.ElmtInline: TTopazExpression;
var
  ex1, ex2, ex3: TTopazExpression;
begin
  Result := nil;
  Expect(stkInline);

  if Check(stkIf) then begin
    Expect(stkIf);
    ex1 := ElmtExpression(false);
    Expect(stkThen);
    ex2 := ElmtExpression(true);
    Expect(stkElse);
    ex3 := ElmtExpression(true);

    Result := TTopazInlineIfExpression.Create(ex1, ex2, ex3);
  end else raise ETopazSourceError.Create(FCurrent.StartPos, FCurrent.EndPos, TOPAZ_RS_RUNTIME_INVALID_INLINE, TOPAZ_RUNTIME_INVALID_INLINE, FInterpreter);
end;

constructor TTopazParser.Create;
begin
  inherited Create;

  FLexer := TTopazSourceLexer.Create;
  FHasError := false;
end;

destructor TTopazParser.Destroy;
begin
  FLexer.Free;

  inherited Destroy;
end;

procedure TTopazParser.Parse(const AFileName, ASource: TTopazSourceString; out
  AStatements: TTopazStatements);
var
  s: TTopazStatement;
begin
  try
    AStatements := TTopazStatements.Create;

    SetInterpreter(FInterpreter);

    FLexer.Load(AFileName, ASource);
    FCurrent := TTopazSourceToken.Create(stkEOF, 'EOF', TTopazSourcePosition.Empty, TTopazSourcePosition.Empty);
    FLastDoc := '';
    Next;

    while not Check(stkEOF) do begin
      try
        s := StmtDeclaration(true);
      except
        on es: ETopazSourceError do begin
          if not Assigned(es.Interpreter) then
            FInterpreter.ReportError(es.ToString);

          FHasError := true;
          break;
        end;
        on e: Exception do begin
          FInterpreter.ReportError(WideFormat(TOPAZ_RS_ERROR_MSG_NATIVE, [e.ClassName, e.ToString]));
          FHasError := true;
          break;
        end;
      end;

      if Assigned(s) then AStatements.Add(s) else break;
    end;
  except
    on es: ETopazSourceError do begin
      if not Assigned(es.Interpreter) then
        FInterpreter.ReportError(es.ToString);

      FHasError := true;
    end;
    on e: Exception do begin
      FInterpreter.ReportError(WideFormat(TOPAZ_RS_ERROR_MSG_NATIVE, [e.ClassName, e.ToString]));
      FHasError := true;
    end;
  end;
end;

{ TTopazResolver }

procedure TTopazResolver.StartScope;
begin
  FScopes.Add(TTopazResolverMap.Create());
end;

procedure TTopazResolver.EndScope;
begin
  FScopes.Pop.Free;
end;

function TTopazResolver.ResolveLocalElement(const AToken: TTopazSourceToken
  ): SizeInt;
var
  ec, lvl: SizeInt;
begin
  Result := -1;
  ec := FScopes.Count;

  for lvl := ec-1 downto 0 do begin
    if FScopes[lvl].FindOnly(TopazUpperCase(AToken.Term)) then
      exit(ec - lvl - 1);
  end;
end;

procedure TTopazResolver.DeclareElement(const AToken: TTopazSourceToken);
begin
  if FScopes.Empty then exit;

  FScopes.Last[TopazUpperCase(AToken.Term)] := false;
end;

procedure TTopazResolver.DefineElement(const AToken: TTopazSourceToken);
begin
  if FScopes.Empty then exit;

  FScopes.Last[TopazUpperCase(AToken.Term)] := true;
end;

constructor TTopazResolver.Create(const AParser: TTopazParser);
begin
  inherited Create;

  FParser := AParser;
  FScopes := TTopazResolverList.Create;
  FLoops := 0;
  FContext := AParser.Interpreter.FGlobalContext;
  FClassStack.Reset;
end;

destructor TTopazResolver.Destroy;
begin
  FScopes.Free;

  inherited Destroy;
end;

procedure TTopazResolver.Visit(AStmt: TTopazStatement;
  const AKind: TTopazStatementKind; const AThread: TThread);
var
  ctx: TTopazContext;
  i: SizeInt;
begin
  if not Assigned(AStmt) then exit;

  case AKind of
    skExpression:
      Resolve(TTopazExpressionStatement(AStmt).Expression, AThread);
    skBlock, skProtected: begin
      StartScope;
      TTopazBlockStatement(AStmt).Context := TTopazContext.Create(FContext);
      ctx := FContext;
      FContext := TTopazBlockStatement(AStmt).Context as TTopazContext;
      Resolve(TTopazBlockStatement(AStmt).Statements, AThread);
      FContext := ctx;
      EndScope;
    end;
    skVarConstDecl: begin
      DeclareElement(TTopazVarConstDeclStatement(AStmt).Name);
      if Assigned(TTopazVarConstDeclStatement(AStmt).Expression) then
        Resolve(TTopazVarConstDeclStatement(AStmt).Expression, AThread);
      DefineElement(TTopazVarConstDeclStatement(AStmt).Name);
    end;
    skPack:
      Resolve(TTopazPackStatement(AStmt).Statements, AThread);
    skIf: begin
      Resolve(TTopazIfStatement(AStmt).Condition, AThread);
      Resolve(TTopazIfStatement(AStmt).TrueBranch, AThread);
      Resolve(TTopazIfStatement(AStmt).ElseBranch, AThread);
    end;
    skWhile: begin
      Inc(FLoops);
      Resolve(TTopazWhileStatement(AStmt).Condition, AThread);
      Resolve(TTopazWhileStatement(AStmt).Body, AThread);
      Dec(FLoops);
    end;
    skForSimple: begin
      Inc(FLoops);
      Resolve(TTopazSimpleForStatement(AStmt).Body, AThread);
      Resolve(TTopazSimpleForStatement(AStmt).CounterType, AThread);
      Resolve(TTopazSimpleForStatement(AStmt).InitValue, AThread);
      Resolve(TTopazSimpleForStatement(AStmt).FinalValue, AThread);
      if TTopazSimpleForStatement(AStmt).CustomCounter then
        DeclareElement(TTopazSimpleForStatement(AStmt).Counter);
      Dec(FLoops);
    end;
    skForeach: begin
      Inc(FLoops);
      Resolve(TTopazForeachStatement(AStmt).Collection, AThread);
      Resolve(TTopazForeachStatement(AStmt).Body, AThread);
      Resolve(TTopazForeachStatement(AStmt).CounterType, AThread);
      if TTopazForeachStatement(AStmt).CustomCounter then
        DeclareElement(TTopazForeachStatement(AStmt).Counter);
      Dec(FLoops);
    end;
    skBreak, skContinue: begin
      if FLoops <= 0 then
        raise ETopazResolverError.Create(AStmt.StartPos, AStmt.EndPos, UnicodeFormat(TOPAZ_RS_RESOLVER_OUTSIDE_LOOP, [IfThen(AStmt.Kind = skBreak, 'BREAK', 'CONTINUE')]), TOPAZ_RESOLVER_OUTSIDE_LOOP, FParser.FInterpreter);

      Resolve(TTopazLoopControlStatement(AStmt).Condition, AThread);

      if AKind = skBreak then begin
        TTopazBreakStatement(AStmt).LoopDepth := FLoops;
        Resolve(TTopazBreakStatement(AStmt).ExitParam, AThread);
      end;
    end;
    skAsm: begin
      if TTopazAssemblyStatement(AStmt).IsExternal then
        Resolve(TTopazAssemblyStatement(AStmt).FileName, AThread);
    end;
    skFuncDecl:
      Resolve(TTopazFuncDeclStatement(AStmt).Base, AThread);
    skExit:
      Resolve(TTopazExitStatement(AStmt).CodeExpression, AThread);
    skWith: begin
      Resolve(TTopazWithStatement(AStmt).Elements, AThread);
      Resolve(TTopazWithStatement(AStmt).Body, AThread);
    end;
    skCase: begin
      Resolve(TTopazCaseStatement(AStmt).Value, AThread);

      if Assigned(TTopazCaseStatement(AStmt).DefaultCase) then begin
        Resolve(TTopazCaseStatement(AStmt).DefaultCase.Conditions, AThread);
        Resolve(TTopazCaseStatement(AStmt).DefaultCase.Statement, AThread);
      end;

      for i := 0 to TTopazCaseStatement(AStmt).Cases.Count-1 do begin
        Resolve(TTopazCaseStatement(AStmt).Cases[i].Conditions, AThread);
        Resolve(TTopazCaseStatement(AStmt).Cases[i].Statement, AThread);
      end;
    end;

  end;

  AStmt.ClassStack.Assign(FClassStack);
end;

function TTopazResolver.Visit(AExpr: TTopazExpression;
  const AKind: TTopazExpressionKind; const AThread: TThread): Pointer;
var
  sc: TTopazResolverMap;
  v: Boolean;
  i: SizeInt;
begin
  Result := nil;
  if not Assigned(AExpr) then exit;

  case AKind of
    ekVarConst: begin
      if not FScopes.Empty then begin
        sc := FScopes.Last;

        if sc.FindOnly(TopazUpperCase(TTopazVarConstExpression(AExpr).Identifier.Term), v) and not v then
          raise ETopazResolverError.Create(AExpr.StartPos, AExpr.EndPos, TOPAZ_RS_RESOLVER_INIT_ITSELF, TOPAZ_RESOLVER_INIT_ITSELF, FParser.FInterpreter);
      end;

      AExpr.Resolve(ResolveLocalElement(TTopazVarConstExpression(AExpr).Identifier));
    end;
    ekUnary:
      Resolve(TTopazUnaryExpression(AExpr).Operand, AThread);
    ekBinary: begin
      Resolve(TTopazBinaryExpression(AExpr).Left, AThread);
      Resolve(TTopazBinaryExpression(AExpr).Right, AThread);
    end;
    ekRetrieve: begin
      Resolve(TTopazRetrieveExpression(AExpr).Element, AThread);
      Resolve(TTopazRetrieveExpression(AExpr).Arguments, AThread);
      AExpr.Resolve(ResolveLocalElement(TTopazRetrieveExpression(AExpr).Identifier));
    end;
    ekPack: begin
      for i := 0 to TTopazPackExpression(AExpr).Elements.Count-1 do
        Resolve(TTopazPackExpression(AExpr).Elements[i], AThread);
    end;
    ekCall: begin
      Resolve(TTopazCallExpression(AExpr).Callee, AThread);
      Resolve(TTopazCallExpression(AExpr).Arguments, AThread);
    end;
    ekAssignment: begin
      Resolve(TTopazAssignmentExpression(AExpr).Value, AThread);
      AExpr.Resolve(ResolveLocalElement(TTopazAssignmentExpression(AExpr).Identifier));
    end;
    ekComplexAssignment: begin
      Resolve(TTopazComplexAssignmentExpression(AExpr).Element, AThread);
      Resolve(TTopazComplexAssignmentExpression(AExpr).Value, AThread);
    end;
    ekTypeDecl:
      AExpr.Resolve(ResolveLocalElement(TTopazTypeDeclExpression(AExpr).Identifier));
    ekTypeDeclRange: begin
      Resolve(TTopazTypeDeclRangeExpression(AExpr).FromValue, AThread);
      Resolve(TTopazTypeDeclRangeExpression(AExpr).ToValue, AThread);
    end;
    ekTypeDeclArray:
      Resolve(TTopazTypeDeclArrayExpression(AExpr).ArrayType, AThread);
    ekInlineIf: begin
      Resolve(TTopazInlineIfExpression(AExpr).Condition, AThread);
      Resolve(TTopazInlineIfExpression(AExpr).TrueExpr, AThread);
      Resolve(TTopazInlineIfExpression(AExpr).FalseExpr, AThread);
    end;
    ekDelegate: begin
      Resolve(TTopazDelegateExpression(AExpr).Body, AThread);
      Resolve(TTopazDelegateExpression(AExpr).ExternalDLL, AThread);
      Resolve(TTopazDelegateExpression(AExpr).ExternalName, AThread);
      Resolve(TTopazDelegateExpression(AExpr).Returns, AThread);
    end;

    // nic: ekLiteral
  end;

  AExpr.ClassStack.Assign(FClassStack);
end;

procedure TTopazResolver.Resolve(const AStmts: TTopazStatements;
  const AThread: TThread);
var
  i: SizeInt;
begin
  if Assigned(AStmts) then
    for i := 0 to AStmts.Size-1 do
      Resolve(AStmts[i], AThread);
end;

procedure TTopazResolver.Resolve(const AStmt: TTopazStatement;
  const AThread: TThread);
begin
  if Assigned(AStmt) then
    AStmt.Accept(self, AThread);
end;

procedure TTopazResolver.Resolve(const AExpr: TTopazExpression;
  const AThread: TThread);
begin
  if Assigned(AExpr) then
    AExpr.Accept(self, AThread);
end;

{ TTopazAsyncCallData }

constructor TTopazAsyncCallData.Create(AOwner: Pointer; ACtx: TTopazContext;
  AStart, AEnd: TTopazSourcePosition);
begin
  FuncExit := nil;
  Func := nil;

  HintsQueue := TTopazHintDirectivesQueue.Create();

  Owner := AOwner;
  Context := ACtx;
  StartPos := AStart;
  EndPos := AEnd;
end;

procedure TTopazAsyncCallData.Finalize;
begin
  HintsQueue.Free;
  if Assigned(FuncExit) then FuncExit.DecRef;
end;

procedure TTopazAsyncCallData.AddHintToQueue(
  const AKind: TTopazHintDirectiveKind; const AName, AMsg: UnicodeString);
begin
  HintsQueue.Add(TTopazHintDirectivesQueueItem.Create(AKind,
    TTopazHintDirectivesQueueItemText.Create(AName, AMsg)));
end;

class operator TTopazAsyncCallData.=(a, b: TTopazAsyncCallData): Boolean;
begin
  Result := a.Owner = b.Owner;
end;

{ TTopazAsyncCallThread }

constructor TTopazAsyncCallThread.Create(AInterpreter: TTopazInterpreter);
begin
  inherited Create(true);

  FInterpreter := AInterpreter;
end;

destructor TTopazAsyncCallThread.Destroy;
begin
  inherited Destroy;
end;

procedure TTopazAsyncCallThread.Execute;
begin

end;

procedure TTopazAsyncCallThread.Abort;
begin
  Suspended := true;
  Terminate;
end;

{ TTopazAsyncCallThreadPool }

constructor TTopazAsyncCallThreadPool.Create(AInterpreter: TTopazInterpreter);
begin
  inherited Create;

  FInterpreter := AInterpreter;

  FThreads := TTopazAsyncCallThreads.Create();
  FSize := TThread.ProcessorCount;
  FCS := TCriticalSection.Create;
end;

destructor TTopazAsyncCallThreadPool.Destroy;
begin
  FThreads.Free;
  FCS.Free;

  inherited Destroy;
end;

procedure TTopazAsyncCallThreadPool.AbortAll;
var
  i: SizeInt;
begin
  for i := 0 to FThreads.Count-1 do
    FThreads[i].Abort;
end;

procedure TTopazAsyncCallThreadPool.Update;
var
  i: SizeInt;
begin
  FCS.Enter;
  try
    for i := 0 to FThreads.Count-1 do
      FThreads[i].Suspended := i >= FSize;
  finally
    FCS.Leave;
  end;
end;

procedure TTopazAsyncCallThreadPool.Remove(AThread: TThread);
begin
  //FThreads.Remove(AThread);
end;

{ TTopazInterpreter }

function TTopazInterpreter.GetOnCustomHintReport: TTopazHintReportProc;
begin
  Result := FOnCustomHintReport;
end;

function TTopazInterpreter.GetCorePath: TTopazSourceString;
begin
  Result := FCorePath;
end;

function TTopazInterpreter.GetOnCustomStdErr: TTopazStdErrProc;
begin
  Result := FOnCustomStdErr;
end;

function TTopazInterpreter.GetOnCustomStdIn: TTopazStdInProc;
begin
  Result := FOnCustomStdIn;
end;

function TTopazInterpreter.GetOnCustomStdOut: TTopazStdOutProc;
begin
  Result := FOnCustomStdOut;
end;

procedure TTopazInterpreter.SetCorePath(AValue: TTopazSourceString);
begin
  FCorePath := AValue;
end;

procedure TTopazInterpreter.SetOnCustomHintReport(AValue: TTopazHintReportProc);
begin
  FOnCustomHintReport := AValue;
end;

procedure TTopazInterpreter.SetOnCustomStdErr(AValue: TTopazStdErrProc);
begin
  FOnCustomStdErr := AValue;
end;

procedure TTopazInterpreter.SetOnCustomStdIn(AValue: TTopazStdInProc);
begin
  FOnCustomStdIn := AValue;
end;

procedure TTopazInterpreter.SetOnCustomStdOut(AValue: TTopazStdOutProc);
begin
  FOnCustomStdOut := AValue;
end;

procedure TTopazInterpreter.FreeAsyncData(var AValue: TTopazAsyncCallData);
begin
  AValue.Finalize;
end;

function TTopazInterpreter.PerformAssignment(const AElement,
  AValue: TTopazObject; const AType: TTopazSourceToken; const AThread: TThread
  ): TTopazObject;
var
  d: TTopazAsyncCallData;
begin
  case AType.Kind of
    stkPlusEqual:
      Result := AElement.OpAdd(AValue);
    stkMinusEqual:
      Result := AElement.OpSub(AValue);
    stkAsteriskEqual:
      Result := AElement.OpMul(AValue);
    stkDivEqual:
      Result := AElement.OpRDiv(AValue);
    stkAssign:
      Result := AValue;
    else begin
      d := AsyncData(AThread);
      raise ETopazRuntimeError.Create(d.StartPos, d.EndPos, TOPAZ_RS_RUNTIME_ILLEGAL_OPERATION, TOPAZ_RUNTIME_ILLEGAL_OPERATION, self);
    end;
  end;

  if AType.Kind <> stkAssign then
    AsyncContext(AThread).Collector.CollectObject(Result);
end;

procedure TTopazInterpreter.LexerMessage(AKind: TTopazHintDirectiveKind;
  AMessage: TTopazSourceString);
begin
  AddHintToQueue(AKind, '', AMessage);
end;

procedure TTopazInterpreter.TASMSharedGetEvent(
  const AVM: TTopazAssemblyVirtualMachine; const AName: TTopazSourceString;
  const AThread: Pointer);
var
  ctx: TTopazContext;
  v: TTopazVariable;
  c: TTopazAssemblyConstant;
begin
  ctx := AsyncContext(TThread(AThread));

  v := ctx.FindConstant(AName, -1);
  if not Assigned(v) then begin
    v := ctx.FindVariable(AName, -1);
    if not Assigned(v) then
      raise ETopazAssemblyHalt.Create;
  end;

  case v.Value.DataType of
    okPointer: begin
      c := TTopazAssemblyConstant.EmptyConstant(aikU64);
      c.Fu64 := GetPointerCode(v.Value.Data.FPointer);
    end;
    okByte: begin
      c := TTopazAssemblyConstant.EmptyConstant(aikU32);
      c.Fu32 := v.Value.Data.FByte;
    end;
    okShortInt: begin
      c := TTopazAssemblyConstant.EmptyConstant(aikI32);
      c.Fi32 := v.Value.Data.FShortInt;
    end;
    okSmallInt: begin
      c := TTopazAssemblyConstant.EmptyConstant(aikI32);
      c.Fi32 := v.Value.Data.FSmallInt;
    end;
    okWord: begin
      c := TTopazAssemblyConstant.EmptyConstant(aikU32);
      c.Fu32 := v.Value.Data.FWord;
    end;
    okLongInt: begin
      c := TTopazAssemblyConstant.EmptyConstant(aikI32);
      c.Fi32 := v.Value.Data.FLongInt;
    end;
    okLongWord: begin
      c := TTopazAssemblyConstant.EmptyConstant(aikU32);
      c.Fu32 := v.Value.Data.FLongWord;
    end;
    okInt64: begin
      c := TTopazAssemblyConstant.EmptyConstant(aikI64);
      c.Fi64 := v.Value.Data.FInt64;
    end;
    okQWord: begin
      c := TTopazAssemblyConstant.EmptyConstant(aikU64);
      c.Fu64 := v.Value.Data.FQWord;
    end;
    okSingle: begin
      c := TTopazAssemblyConstant.EmptyConstant(aikF32);
      c.Ff32 := v.Value.Data.FSingle;
    end;
    okDouble: begin
      c := TTopazAssemblyConstant.EmptyConstant(aikF64);
      c.Ff64 := v.Value.Data.FDouble;
    end;
    okCurrency: begin
      c := TTopazAssemblyConstant.EmptyConstant(aikF32);
      c.Ff32 := v.Value.Data.FCurrency;
    end;
    okBoolean: begin
      c := TTopazAssemblyConstant.EmptyConstant(aikBool);
      c.Fbool := v.Value.Data.FBoolean;
    end;
    okChar: begin
      c := TTopazAssemblyConstant.EmptyConstant(aikChr);
      c.Fchr := v.Value.Data.FChar;
    end;
    okWideChar: begin
      c := TTopazAssemblyConstant.EmptyConstant(aikWchr);
      c.Fwchr := v.Value.Data.FWideChar;
    end;
    okEnum: begin
      c := TTopazAssemblyConstant.EmptyConstant(aikI64);
      c.Fi64 := v.Value.Data.FEnumValue;
    end;
    okRange: case v.Value.Data.FRange.Kind of
      rvtInteger: begin
        c := TTopazAssemblyConstant.EmptyConstant(aikI64);
        c.Fi64 := v.Value.Data.FRange.FIValue;
      end;
      rvtDouble: begin
        c := TTopazAssemblyConstant.EmptyConstant(aikF64);
        c.Ff64 := v.Value.Data.FRange.FDValue;
      end;
      rvtChar: begin
        c := TTopazAssemblyConstant.EmptyConstant(aikWchr);
        c.Fwchr := v.Value.Data.FRange.FCValue;
      end;
      else raise ETopazAssemblyHalt.Create;
    end;
    else raise ETopazAssemblyHalt.Create;
  end;

  AVM.Stack.Add(c);
end;

procedure TTopazInterpreter.TASMSharedSetEvent(
  const AVM: TTopazAssemblyVirtualMachine; const AName: TTopazSourceString;
  const AThread: Pointer);
var
  ctx: TTopazContext;
  c: TTopazAssemblyConstant;
  v: TTopazVariable;
  obj: TTopazObject;
begin
  if not AVM.Variables.FindOnly(AName, c) or IsBuiltInType(AName) then
    raise ETopazAssemblyHalt.Create;

  if not (c.Kind in [aikI32..aikBool]) then
    raise ETopazAssemblyHalt.Create;

  ctx := AsyncContext(TThread(AThread));
  v := ctx.FindVariable(AName, -1);

  if not Assigned(v) and ctx.Elements.FindOnly(AName) then
    raise ETopazAssemblyHalt.Create;

  if Assigned(v) then begin
    v.Value.DecSetRef;
    if not v.Value.IsConnected and (v.Value.RefCount > 1) then
      ctx.Collector.CollectObject(v.Value);
    v.Value.DecRef;
  end;

  case c.Kind of
    aikI32: obj := CreateObject(TTopazObject.Create(c.Fi32));
    aikI64: obj := CreateObject(TTopazObject.Create(c.Fi64));
    aikU32: obj := CreateObject(TTopazObject.Create(c.Fu32));
    aikU64: obj := CreateObject(TTopazObject.Create(c.Fu64));
    aikF32: obj := CreateObject(TTopazObject.Create(c.Ff32));
    aikF64: obj := CreateObject(TTopazObject.Create(c.Ff64));
    aikChr: obj := CreateObject(TTopazObject.Create(c.Fchr));
    aikWchr: obj := CreateObject(TTopazObject.Create(c.Fwchr));
    aikBool: obj := CreateObject(TTopazObject.Create(c.Fbool));
  end;

  obj.IncSetRef;

  if not Assigned(v) then begin
    v := TTopazVariable.Create(AName, obj);
    ctx.Elements.Insert(AName, v);
    AsyncContext(TThread(AThread)).Elements[TopazUpperCase(AName)] := v;
  end;

  v.Value := obj;
end;

procedure TTopazInterpreter.LoadNativeElements;
var
  def: TTopazTypeDefinition;
begin
  // System
  def := TTopazTypeDefinition.CreateClass('SYSTEM', TTopazClassSystem.Create, true);
  AddNativeConstant('SYSTEM', TTopazVariable.Create('SYSTEM', CreateObject(TTopazObject.Create(TTopazClassInstance.Create(def.PartClass, self)), def, true), true));

  // Extensions
  AddNativeExtensionType('!POINTEREXTENSION', TTopazPointerExtension.Create('!POINTEREXTENSION', 'POINTER'));

  AddNativeExtensionType('!ARRAYEXTENSION', TTopazArrayExtension.Create('!ARRAYEXTENSION', 'ARRAY'));
  AddNativeExtensionType('!DELEGATEEXTENSION',TTopazDelegateExtension.Create('!DELEGATEEXTENSION', 'DELEGATE'));

  AddNativeExtensionType('!BOOLEANEXTENSION', TTopazBooleanExtension.Create('!BOOLEANEXTENSION', 'BOOLEAN'));

  AddNativeExtensionType('!TINYNATURALEXTENSION', TTopazExtensionForTinyNatural.Create('!TINYNATURALEXTENSION', 'TINYNATURAL'));
  AddNativeExtensionType('!TINYINTEGEREXTENSION', TTopazExtensionForTinyInteger.Create('!TINYINTEGEREXTENSION', 'TINYINTEGER'));
  AddNativeExtensionType('!SMALLINTEGEREXTENSION', TTopazExtensionForSmallInteger.Create('!SMALLEXTENSION', 'SMALLINTEGER'));
  AddNativeExtensionType('!SMALLNATURALEXTENSION', TTopazExtensionForSmallNatural.Create('!SMALLNATURALEXTENSION', 'SMALLNATURAL'));
  AddNativeExtensionType('!INTEGEREXTENSION', TTopazExtensionForInteger.Create('!INTEGEREXTENSION', 'INTEGER'));
  AddNativeExtensionType('!NATURALEXTENSION', TTopazExtensionForNatural.Create('!NATURALEXTENSION', 'NATURAL'));
  AddNativeExtensionType('!LONGINTEGEREXTENSION', TTopazExtensionForLongInteger.Create('!LONGINTEGEREXTENSION', 'LONGINTEGER'));
  AddNativeExtensionType('!LONGNATURALEXTENSION', TTopazExtensionForLongNatural.Create('!LONGNATURALEXTENSION', 'LONGNATURAL'));

  AddNativeExtensionType('!SINGLEEXTENSION', TTopazExtensionForSingle.Create('!SINGLEEXTENSION', 'SINGLE'));
  AddNativeExtensionType('!DOUBLEEXTENSION', TTopazExtensionForDouble.Create('!DOUBLEEXTENSION', 'DOUBLE'));
  AddNativeExtensionType('!CURRENCYEXTENSION', TTopazExtensionForCurrency.Create('!CURRENCYEXTENSION', 'CURRENCY'));

  AddNativeExtensionType('!CHAREXTENSION', TTopazExtensionForChar.Create('!CHAREXTENSION', 'CHAR'));
  AddNativeExtensionType('!WIDECHAREXTENSION', TTopazExtensionForWideChar.Create('!WIDECHAREXTENSION', 'WIDECHAR'));
  AddNativeExtensionType('!UNICODECHAREXTENSION', TTopazExtensionForWideChar.Create('!UNICODECHAREXTENSION', 'UNICODECHAR'));

  AddNativeExtensionType('!CSTRINGEXTENSION', TTopazExtensionForCString.Create('!CSTRINGEXTENSION', 'CSTRING'));
  AddNativeExtensionType('!CWIDESTRINGEXTENSION', TTopazExtensionForCWideString.Create('!CWIDESTRINGEXTENSION', 'CWIDESTRING'));

  AddNativeExtensionType('!ANSISTRINGEXTENSION', TTopazExtensionForAnsiString.Create('!ANSISTRINGEXTENSION', 'ANSISTRING'));
  AddNativeExtensionType('!WIDESTRINGEXTENSION', TTopazExtensionForWideString.Create('!WIDESTRINGEXTENSION', 'WIDESTRING'));
  AddNativeExtensionType('!RAWBYTESTRINGEXTENSION', TTopazExtensionForRawByteString.Create('!RAWBYTESTRINGEXTENSION', 'RAWBYTESTRING'));
  AddNativeExtensionType('!UNICODESTRINGEXTENSION', TTopazExtensionForUnicodeString.Create('!UNICODESTRINGEXTENSION', 'UNICODESTRING'));
  AddNativeExtensionType('!STRINGEXTENSION', TTopazExtensionForAnsiString.Create('!STRINGEXTENSION', 'STRING'));
  AddNativeExtensionType('!IOSTRINGEXTENSION', TTopazExtensionForUnicodeString.Create('!IOSTRINGEXTENSION', 'IOSTRING'));
end;

procedure TTopazInterpreter.AbortAsyncCalls;
begin
  FAsyncPool.AbortAll;
end;

function TTopazInterpreter.CreateNilConditional: TTopazObject;
begin
  Result := CreateObject(TTopazObject.CreateHolder(FNilCondObj));
end;

function TTopazInterpreter.IsNilConditional(const AObject: TTopazObject
  ): Boolean;
begin
  Result := Assigned(AObject) and AObject.IsHolder and (AObject.Data.FHolder = FNilCondObj);
end;

procedure TTopazInterpreter.SetActiveAsyncContext(
  const AContext: TTopazContext; const AThread: TThread;
  const AFreeCurrent: Boolean);
var
  acd: TTopazAsyncCallData;
  ctx: TTopazContext;
begin
  if not Assigned(AThread) then begin
    if FContext = AContext then exit;
    ctx := FContext;
    FContext := AContext;
  end else begin
    acd := FAsyncStack[AThread];
    if acd.Context = AContext then exit;
    ctx := acd.Context;
    acd.Context := AContext;
    FAsyncStack[AThread] := acd;
  end;

  if AFreeCurrent then begin
    //ctx.EjectExistingElements(AContext);
    ctx.Free;
  end;
end;

procedure TTopazInterpreter.SetActiveFunc(const AFunc: TTopazCallable;
  const AThread: TThread);
var
  acd: TTopazAsyncCallData;
begin
  if Assigned(AThread) then begin
    acd := FAsyncStack[AThread];
    acd.Func := AFunc;
    FAsyncStack[AThread] := acd;
  end else
    FFunc := AFunc;
end;

procedure TTopazInterpreter.SetActiveFuncExit(const AExit: TTopazObject;
  const AThread: TThread);
var
  acd: TTopazAsyncCallData;
begin
  if Assigned(AThread) then begin
    acd := FAsyncStack[AThread];
    acd.FuncExit := AExit;
    FAsyncStack[AThread] := acd;
  end else
    FFuncExit := AExit;
end;

function TTopazInterpreter.AnalyzeObjectElement(AElement: TTopazObjectElement;
  AExpr: TTopazExpression; const AContext: TTopazContext): TTopazObject;
begin
  Result := nil;

  case AElement.ElementKind of
    oeVar: begin
      TTopazVariable(AElement).Value.IsVar := true;
      TTopazVariable(AElement).Value.FVarPtr := TTopazVariable(AElement);
      Result := TTopazVariable(AElement).Value;
      CheckHints(TTopazVariable(AElement));
    end;
    oeConst: begin
      Result := TTopazVariable(AElement).Value;
      CheckHints(TTopazVariable(AElement));
    end;
    oeType: begin
      Result := CreateObject(TTopazObject.Create(TTopazTypeDefinition(AElement), false));
      AContext.Collector.CollectObject(Result);
    end;
    oeFunctions: begin
      Result := CreateObject(TTopazObject.CreateHolder(AElement.AsFunctions));
      AContext.Collector.CollectObject(Result);
    end;
    oeProperty: begin
      if not Assigned(TTopazProperty(AElement).Getter) then begin
        if not AExpr.UnderNilCondition then
          raise ETopazRuntimeError.Create(AExpr.StartPos, AExpr.EndPos, TOPAZ_RS_RUNTIME_NO_PROPERTY_ACCESS, TOPAZ_RUNTIME_NO_PROPERTY_ACCESS, self);

        Result := CreateNilConditional;
        AContext.Collector.CollectObject(Result);
      end else begin
        Result := CreateObject(TTopazObject.CreateHolder(AElement));
        AContext.Collector.CollectObject(Result);
        CheckHints(TTopazProperty(AElement));
      end;
    end;
    oeNamespace: begin
      Result := CreateObject(TTopazObject.CreateHolder(AElement.AsNamespace));
      AContext.Collector.CollectObject(Result);
    end;
  end;
end;

procedure TTopazInterpreter.Execute(AStmt: TTopazStatement;
  const AThread: TThread);
begin
  if not Assigned(AStmt) then exit;

  FStartPos := AStmt.StartPos;
  FEndPos := AStmt.EndPos;
  AStmt.Accept(Self, AThread);
end;

function TTopazInterpreter.Execute(AExpr: TTopazExpression;
  const AThread: TThread): TTopazObject;
begin
  if not Assigned(AExpr) then exit;

  FStartPos := AExpr.StartPos;
  FEndPos := AExpr.EndPos;
  Result := TTopazObject(AExpr.Accept(Self, AThread));
end;

procedure TTopazInterpreter.CheckHints(AStmt: TTopazStatement;
  const AThread: TThread);
var
  d: TTopazHintDirectiveKind;
begin
  if not Assigned(AStmt) then exit;

  for d in AStmt.HintDirectivesKinds do
    AddHintToQueue(d, AStmt.AsString, AStmt.HintDirectives[d], AThread);
end;

procedure TTopazInterpreter.CheckHints(AExpr: TTopazExpression;
  const AThread: TThread);
var
  d: TTopazHintDirectiveKind;
begin
  if not Assigned(AExpr) then exit;

  for d in AExpr.HintDirectivesKinds do
    AddHintToQueue(d, AExpr.AsString, AExpr.HintDirectives[d], AThread);
end;

procedure TTopazInterpreter.CheckHints(AVarConst: TTopazVariable;
  const AThread: TThread);
var
  d: TTopazHintDirectiveKind;
begin
  for d in AVarConst.HintDirectivesKinds do
    AddHintToQueue(d, AVarConst.Name, AVarConst.HintDirectives[d], AThread);
end;

procedure TTopazInterpreter.CheckHints(AProp: TTopazProperty;
  const AThread: TThread);
var
  d: TTopazHintDirectiveKind;
begin
  for d in AProp.HintDirectivesKinds do
    AddHintToQueue(d, AProp.Name, AProp.HintDirectives[d], AThread);
end;

procedure TTopazInterpreter.VisitStmtExpression(AStmt: TTopazStatement;
  const AThread: TThread);
var
  s: TTopazExpressionStatement absolute AStmt;
  obj, q: TTopazObject;
begin
  obj := Execute(s.Expression, AThread);

  if Assigned(obj) and not (obj.IsConnected or obj.IsLiteral) then
    FContext.Collector.CollectObject(obj);

  if FOutputExprStmt and Assigned(obj) and not (((s.Expression is TTopazCallExpression) and obj.IsNil)
  or (s.Expression is TTopazAssignmentExpression) or (s.Expression is TTopazComplexAssignmentExpression)
  or obj.IsHolder) then begin
    q := TTopazObject.Create(#39);
    try
      if obj.IsCharOrString then Self.Write(q);
      Self.Write(obj);
      if obj.IsCharOrString then Self.Write(q);
      Self.Write(nil, true);
    finally
      q.Free;
    end;
  end;
end;

procedure TTopazInterpreter.VisitStmtBlock(AStmt: TTopazStatement;
  const AThread: TThread);
var
  ctx: TTopazContext;
  s: TTopazBlockStatement absolute AStmt;
  i: SizeInt;
begin
  ctx := AsyncContext(AThread);

  SetActiveAsyncContext(s.Context as TTopazContext, AThread, false);
  try
    for i := 0 to s.Statements.Size-1 do begin
      Execute(s.Statements[i], AThread);
      if Assigned(AsyncFuncExit(AThread)) then break;
    end;
    AsyncContext(AThread).Collector.Clear;
  finally
    SetActiveAsyncContext(ctx, AThread, false);
  end;
end;

procedure TTopazInterpreter.VisitStmtProtectedBlock(AStmt: TTopazStatement;
  const AThread: TThread);
var
  ctx: TTopazContext;
  s: TTopazProtectedBlockStatement absolute AStmt;
  i: SizeInt;
begin
  ctx := AsyncContext(AThread);

  SetActiveAsyncContext(s.Context as TTopazContext, AThread, false);
  try
    if FCS.TryEnter then begin
      try
        for i := 0 to s.Statements.Size-1 do begin
          Execute(s.Statements[i], AThread);
          if Assigned(AsyncFuncExit(AThread)) then break;
        end;
      finally
        FCS.Leave;
      end;
    end else raise ETopazRuntimeError.Create(s.StartPos, s.EndPos, TOPAZ_RS_RUNTIME_NOT_ENTER_CS, TOPAZ_RUNTIME_NOT_ENTER_CS, self);

    AsyncContext(AThread).Collector.Clear;
  finally
    SetActiveAsyncContext(ctx, AThread, false);
  end;
end;

procedure TTopazInterpreter.VisitStmtTASMBlock(AStmt: TTopazStatement;
  const AThread: TThread);
var
  a: TTopazAssemblyStatement absolute AStmt;
  id: SizeInt;
  obj: TTopazObject;
  s: UnicodeString;
begin
  if a.IsExternal then begin
    obj := Execute(a.FileName);
    s := obj.AsString;
    FAssembly.ExecuteFromFile(s, AThread);
  end else begin
    if not FAssembly.Execute(a.Instructions, id, AThread) then
      raise ETopazAssemblyInvalidInstruction.Create(id);
  end;
end;

procedure TTopazInterpreter.VisitStmtVarConstDecl(AStmt: TTopazStatement;
  const AThread: TThread);
var
  decl: TTopazVarConstDeclStatement absolute AStmt;
  val, typobj: TTopazObject;
  typ: TTopazTypeDefinition;
  n: TTopazSourceString;
  ctx: TTopazContext;
  nvar: TTopazVariable;
  cust: Boolean = false;
begin
  if AsyncContext(AThread).Elements.FindOnly(TopazUpperCase(decl.Name.Term)) then
    raise ETopazRuntimeError.Create(decl.StartPos, decl.EndPos, UnicodeFormat(TOPAZ_RS_SOURCE_ELEMENT_EXISTS, [decl.Name.Term]), TOPAZ_SOURCE_ELEMENT_EXISTS, self);

  if IsBuiltInType(decl.Name.Term) then
    raise ETopazRuntimeError.Create(decl.StartPos, decl.EndPos, UnicodeFormat(TOPAZ_RS_RUNTIME_INBUILT_ILLEGAL_MODIFY, [decl.Name.Term]), TOPAZ_RUNTIME_INBUILT_ILLEGAL_MODIFY, self);

  if not Assigned(decl.Expression) and (not Assigned(decl.Typ) or decl.IsConst) then
    if decl.IsConst then
      raise ETopazSourceError.Create(decl.StartPos, decl.EndPos, TOPAZ_RS_SOURCE_INVALID_CONST_DECL, TOPAZ_SOURCE_INVALID_CONST_DECL, self)
    else
      raise ETopazSourceError.Create(decl.StartPos, decl.EndPos, TOPAZ_RS_SOURCE_INVALID_VAR_DECL, TOPAZ_SOURCE_INVALID_VAR_DECL, self);

  if Assigned(decl.Expression) then begin
    val := Execute(decl.Expression, AThread);

    if val.IsHolder or val.TypeDefinition.IsSystem or (val.IsInstance and (val.FData.FInstance.FClassType is TTopazClassTTypeInfo)) then begin
      val.Free;
      val := nil;
      raise ETopazRuntimeError.Create(decl.Expression.StartPos, decl.Expression.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, self);
    end;
  end else
    val := nil;

  if Assigned(decl.Typ) then begin
    typobj := Execute(decl.Typ, AThread);

    try
      if not typobj.IsType then
        raise ETopazRuntimeError.Create(decl.StartPos, decl.EndPos, TOPAZ_RS_RUNTIME_INVALID_TYPE, TOPAZ_RUNTIME_INVALID_TYPE, self);

      typ := typobj.Data.FType;
      if typobj.FCustomDef then cust := true;

      if not Assigned(val) then begin
        val := CreateObject(typ.GetDefaultValue());
      end else if not typ.IsCompatibile(val.TypeDefinition) and not ((typ.Kind = dkBasic) and (typ.FPartBasic = okCallable) and val.IsNil) then begin
        try
          val := val.OpCast(typ);
          if not typ.IsCompatibile(val.TypeDefinition) then begin
            if Assigned(val) then val.Free;
            raise Exception.Create('');
          end;
        except
          raise ETopazRuntimeError.Create(decl.StartPos, decl.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, self);
        end;
      end;

      AsyncContext(AThread).Collector.CollectObject(val);
      AsyncContext(AThread).Collector.UncollectObject(typobj);
      if cust then begin
        typobj.FTypeDef := nil;
        typobj.FData.FType := nil;
        typobj.FCustomDef := false;
      end;
    finally
      typobj.Free;
    end;
  end else typ := val.TypeDefinition;

  if val.IsLiteral then
    val := val.Clone;

  n := TopazUpperCase(decl.Name.Term);
  val.SetTypeDefinition(typ, cust);

  AsyncContext(AThread).Collector.UncollectObject(val); // now var is the owner

  if decl.IsStatic then // static var/const
    ctx := FGlobalContext
  else
    ctx := AsyncContext(AThread);
                                                       // ???
  nvar := TTopazVariable.Create(n, val, decl.IsConst, vlPublic, true);
  nvar.HintDirectives := decl.HintDirectives;
  nvar.HintDirectivesKinds := decl.HintDirectivesKinds;
  nvar.IsLocal := decl.IsLocal;

  InterlockedExchange64(val.FRefCount, val.FSetCount);

  try
    RemoveElement(n, AThread, ctx); // uniqueness
    ctx.Elements[n] := nvar;
  except
    FreeAndNil(nvar);
    raise;
  end;
end;

procedure TTopazInterpreter.VisitStmtPack(AStmt: TTopazStatement;
  const AThread: TThread);
var
  s: TTopazPackStatement;
  i: SizeInt;
begin
  s := AStmt as TTopazPackStatement;
  for i := 0 to s.Statements.Count-1 do
    Execute(s.Statements[i], AThread);
end;

procedure TTopazInterpreter.VisitStmtIf(AStmt: TTopazStatement;
  const AThread: TThread);
var
  iif: TTopazIfStatement absolute AStmt;
  c: TTopazObject;
begin
  c := Execute(iif.Condition, AThread);

  if c.AsBoolean then
    Execute(iif.TrueBranch, AThread)
  else if Assigned(iif.ElseBranch) then
    Execute(iif.ElseBranch, AThread);
end;

procedure TTopazInterpreter.VisitStmtWhile(AStmt: TTopazStatement;
  const AThread: TThread);
var
  w: TTopazWhileStatement absolute AStmt;
  obj: TTopazObject;
  isc: Boolean = false;
begin
  obj := Execute(w.Condition, AThread);

  while Assigned(obj) and obj.AsBoolean do begin
    try
      Execute(w.Body, AThread);
    except
      on ETopazBreakControl do break;
      on ebp: ETopazBreakWithParamControl do begin
        if ebp.LoopsLeft < 2 then break;
        raise ETopazBreakWithParamControl.Create(ebp.Message, ebp.LoopsLeft - 1);
      end;
      on ETopazContinueControl do isc := true;
      on ETopazRuntimeError do raise;
      on ETopazSourceError do raise;
      on ETopazException do raise;
      on Exception do raise;
    end;

    obj := Execute(w.Condition, AThread);

    if isc then begin
      isc := false;
      continue;
    end;

    if Assigned(AsyncFuncExit(AThread)) then break;
  end;

  AsyncContext(AThread).Collector.Clear;
end;

procedure TTopazInterpreter.VisitStmtBreak(AStmt: TTopazStatement;
  const AThread: TThread);
var
  b: TTopazBreakStatement absolute AStmt;
  obj: TTopazObject;
  v: SizeInt;
begin
  if Assigned(b.Condition) then begin
    obj := Execute(b.Condition, AThread);
    if Assigned(obj) and not obj.AsBoolean then exit;
  end;

  case b.ExitType of
    betDefault: raise ETopazBreakControl.Create('BREAK');
    betAll: raise ETopazBreakWithParamControl.Create('BREAK ALL', b.LoopDepth);
    betParam: begin
      obj := Execute(b.ExitParam, AThread);

      if not TTopazTypeDefinitions.Defaults['LONGINTEGER'].IsStrictCompatibile(obj.TypeDefinition) then
        raise ETopazRuntimeError.Create(b.StartPos, b.ExitParam.EndPos, UnicodeFormat(TOPAZ_RS_SOURCE_EXPECTED, ['LONGINTEGER', obj.TypeDefinition.Name]), TOPAZ_SOURCE_EXPECTED, self);

      v := obj.AsSignedInteger;

      if (v < 1) or (v > b.LoopDepth) then
        raise ETopazRuntimeError.Create(b.StartPos, b.ExitParam.EndPos, UnicodeFormat(TOPAZ_RS_RUNTIME_INVALID_BREAK_PARAM, [v.ToString]), TOPAZ_RUNTIME_INVALID_BREAK_PARAM, self);

      raise ETopazBreakWithParamControl.Create('BREAK WITH PARAM', v);
    end;
  end;
end;

procedure TTopazInterpreter.VisitStmtContinue(AStmt: TTopazStatement;
  const AThread: TThread);
var
  c: TTopazContinueStatement absolute AStmt;
  obj: TTopazObject;
begin
  if Assigned(c.Condition) then begin
    obj := Execute(c.Condition, AThread);
    if Assigned(obj) and not obj.AsBoolean then exit;
  end;

  raise ETopazContinueControl.Create('CONTINUE');
end;

procedure TTopazInterpreter.VisitStmtFunc(AStmt: TTopazStatement;
  const AThread: TThread);
var
  fs: TTopazFuncDeclStatement absolute AStmt;
  cb: TTopazCallables;
  fn: TTopazFunction;
  el: TTopazObjectElement;
begin
  cb := AsyncContext(AThread).FindFunction(fs.Name.Term, 0);
  fn := TTopazFunction.Create(nil, fs.Clone, AsyncContext(AThread));
  // ogarnąć Attributes
  try
    if Assigned(cb) then begin
      if not cb.AddCallable(fn, self, AThread) then
        raise ETopazRuntimeError.Create(fs.StartPos, fs.EndPos, UnicodeFormat(TOPAZ_RS_SOURCE_ELEMENT_EXISTS, [fs.Name.Term]), TOPAZ_SOURCE_ELEMENT_EXISTS, self);
    end else begin
      el := TTopazObjectElement.Create(oeFunctions);
      el.AsFunctions.Add(fn);
      AsyncContext(AThread).FElements.Insert(TopazUpperCase(fs.Name.Term), el);
    end;
  except
    on Exception do begin
      fn.Free;
      raise;
    end;
  end;
end;

procedure TTopazInterpreter.VisitStmtExit(AStmt: TTopazStatement;
  const AThread: TThread);
var
  ex: TTopazExitStatement absolute AStmt;
  obj: TTopazObject = nil;
  code: LongInt = 0;
begin
  if Assigned(ex.CodeExpression) then begin
    obj := Execute(ex.CodeExpression, AThread);
    AsyncContext(AThread).Collector.CollectObject(obj);

    if not Assigned(AsyncFunc(AThread)) then begin
      if not TTopazTypeDefinitions.Defaults['INTEGER'].IsCompatibile(obj.TypeDefinition) then
        raise ETopazRuntimeError.Create(ex.StartPos, ex.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, self)
      else
        code := obj.AsSignedInteger;

      raise ETopazProgramExit.Create(code);
    end else SetActiveFuncExit(obj, AThread);
  end else if Assigned(AsyncFunc(AThread)) then begin
    obj := CreateObject(TTopazObject.Create);
    AsyncContext(AThread).Collector.CollectObject(obj);
    SetActiveFuncExit(obj, AThread);
  end else raise ETopazProgramExit.Create(code);
end;

procedure TTopazInterpreter.VisitStmtProperty(AStmt: TTopazStatement;
  const AThread: TThread);
var
  prop: TTopazPropertyDeclStatement absolute AStmt;
begin
  raise Exception.Create('to do');
end;

procedure TTopazInterpreter.VisitStmtUse(AStmt: TTopazStatement;
  const AThread: TThread);
var
  use: TTopazUseStatement absolute AStmt;
  part: TTopazUseStatementPart;
  i, j: SizeInt;
  path, filename, spath, code, fname: TTopazSourceString;
  v: TTopazVariable;
  ctx, gctx, cctx: TTopazContext;
  p: TTopazParser;
  r: TTopazResolver;
  stmts: TTopazStatements = nil;
  oe, foe, toe, poe: TTopazObjectElement;
  it: TTopazObjectElements.TTopazHashMapIterator;

  procedure ImportElement(AName, AAlias: TTopazSourceString; AMustBePublic: Boolean);
  var
    elexp, elx: TTopazObjectElement;
    func: TTopazCallable;
    ename: TTopazSourceString;
    i: SizeInt;
  begin
    ename := IfThen(AAlias <> '', AAlias, AName);

    if not oe.AsNamespace.Context.Elements.FindOnly(AName, elexp) or (AMustBePublic and elexp.IsLocal) then
      raise ETopazRuntimeError.Create(AsyncData(AThread).StartPos, AsyncData(AThread).EndPos, UnicodeFormat(TOPAZ_RS_RUNTIME_IDENT_NOT_FOUND, [AName]), TOPAZ_RUNTIME_IDENT_NOT_FOUND, self);

    if elexp.IsLocal then exit;

    RemoveElement(ename, AThread, ctx);

    case elexp.ElementKind of
      oeVar, oeConst: begin
        elx := TTopazVariable.Create(ename, elexp.AsVariable.Value, elexp.IsConstant, elexp.AsVariable.Visibility);
        TTopazVariable(elx).Value.IncRef;
        TTopazVariable(elx).Value.IncSetRef;
        ctx.Elements[ename] := elx;
      end;
      oeType: ;
      oeFunctions: begin
        if not ctx.Elements.FindOnly(ename) then
          ctx.Elements[ename] := TTopazObjectElement.Create(oeFunctions);

        elx := ctx.Elements[ename];
        for i := elexp.AsFunctions.Count-1 downto 0 do begin
          if elexp.AsFunctions[i].IsLocal then continue;

          func := elexp.AsFunctions[i].Clone;

          if not elx.AsFunctions.AddCallable(func, self, AThread) then begin
            func.Free;
            raise Exception.Create('');
          end;

          TTopazFunction(func).LinkedContext := oe.AsNamespace.Context;
        end;
      end;
      oeProperty: ;
      oeExtension: ;
      oeNamespace:
        if elexp.AsNamespace.Path <> oe.AsNamespace.Path then
          ; // TODO CLONE??
      else raise Exception.Create('');
    end;
  end;

begin
  for i := 0 to use.Parts.Count-1 do begin
    part := use.Parts[i];

    filename := '';
    for j := 0 to part.Namespace.Count-1 do
      filename += part.Namespace[j].Term + '.';
    filename += 'tpz';

    path := part.Path;
    v := FGlobalContext.FindConstant('SELF', -1);
    if Assigned(v) then begin
      spath := v.Value.AsString;
      if TopazUpperCase(spath) = 'MAIN' then
        spath := '';
    end else spath := '';
    spath := ConcatPaths([spath, path]);

    if not FileExists(spath + filename) then begin
      spath := FNativeContext.Elements['SYSTEM'].AsConstant.Value.Data.FInstance.Fields['PATH'].Value.Data.FUnicodeString;
      spath := ConcatPaths([spath, path]);

      if not FileExists(spath + filename) then
        spath := ConcatPaths([CorePath, path]);
    end;

    if not FileExists(spath + filename) then
      raise ETopazRuntimeError.Create(part.Namespace.First.StartPos, part.Namespace.Last.EndPos, UnicodeFormat(TOPAZ_RS_RUNTIME_MODULE_NOT_FOUND, [ExtractFileNameWithoutExt(filename{%H-})]), TOPAZ_RUNTIME_MODULE_NOT_FOUND, self);

    oe := nil;
    if FGlobalContext.Elements.FindOnly(TopazUpperCase(part.Namespace[0].Term), oe) and oe.IsNamespace then begin
      for j := 1 to part.Namespace.Count-1 do begin
        if not oe.AsNamespace.Context.Elements.FindOnly(TopazUpperCase(part.Namespace[j].Term), oe) or not oe.IsNamespace then begin
          oe := nil;
          break;
        end;
      end;
    end else oe := nil;

    if not Assigned(oe) and (part.NamespaceAlias <> '') then
      if FGlobalContext.Elements.FindOnly(TopazUpperCase(part.Namespace[0].Term), oe) then
        if not oe.IsNamespace then begin
          RemoveElement(TopazUpperCase(part.Namespace[0].Term), AThread, FGlobalContext);
          oe := nil;
        end;

    if not Assigned(oe) then
      oe := FLoadedNamespaces.Find(TopazUpperCase(spath + filename));

    try
      if not Assigned(oe) or (oe.AsNamespace.Path = '') then begin
        with TStringList.Create do try
          LoadFromFile(String(spath + filename));
          code := TTopazSourceString(Text);
        finally
          Free;
        end;

        try
          p := TTopazParser.Create;
          try
            p.Interpreter := Self;
            p.Parse(ExtractFileNameWithoutExt(filename{%H-}){%H-}, code, stmts);

            r := TTopazResolver.Create(p);
            try
              r.Resolve(stmts, nil);
            finally
              r.Free;
            end;
          finally
            p.Free;
          end;

          try
            foe := nil;
            if Assigned(oe) then
              oe.AsNamespace.Path := spath + filename
            else if part.NamespaceAlias <> '' then begin
              oe := TTopazNamespace.Create(TopazUpperCase(part.NamespaceAlias), spath + filename, TTopazContext.Create(FNativeContext, true));
              foe := oe;
            end else begin
              oe := TTopazNamespace.Create(TopazUpperCase(part.Namespace[0].Term), '', TTopazContext.Create(FNativeContext, true));
              foe := oe;
              poe := oe;
              for j := 1 to part.Namespace.Count-1 do begin
                if oe.AsNamespace.Context.Elements.FindOnly(TopazUpperCase(part.Namespace[j].Term), toe) then begin
                  if not toe.IsNamespace then begin
                    RemoveElement(TopazUpperCase(part.Namespace[j].Term), AThread, oe.AsNamespace.Context);
                    oe := nil;
                  end else oe := toe;
                end else oe := nil;

                if not Assigned(oe) then
                  oe := TTopazNamespace.Create(TopazUpperCase(part.Namespace[j].Term), '', TTopazContext.Create(FNativeContext, true));

                poe.AsNamespace.Context.Elements[oe.AsNamespace.Name] := oe;
                poe := oe;
              end;
              oe.AsNamespace.Path := spath + filename;
            end;

            if Assigned(foe) or oe.AsNamespace.Context.Elements.Empty then begin
              gctx := FGlobalContext;
              cctx := AsyncContext(AThread);
              try
                FGlobalContext := oe.AsNamespace.Context;
                SetActiveAsyncContext(oe.AsNamespace.Context, AThread, false);

                toe := FGlobalContext.FindConstant('SELF', -1);
                if not Assigned(toe) then begin
                  FGlobalContext.Elements['SELF'] := TTopazVariable.Create('SELF', CreateObject(TTopazObject.Create(oe.AsNamespace.Path)), true, vlPrivate, true);
                end else begin
                  with toe.AsConstant.Value do begin
                    DecSetRef;
                    DecRef;
                  end;
                  toe.AsConstant.Value := CreateObject(TTopazObject.Create(oe.AsNamespace.Path));
                  toe.AsConstant.Value.IncSetRef;
                end;

                for j := 0 to stmts.Count-1 do
                  Execute(stmts[j]);
              finally
                FGlobalContext := gctx;
                SetActiveAsyncContext(cctx, AThread, false);
              end;
            end;

            if Assigned(foe) then begin
              if part.NamespaceAlias <> '' then
                fname := TopazUpperCase(part.NamespaceAlias)
              else
                fname := TopazUpperCase(part.Namespace[0].Term);

              if Assigned(gctx.Elements[fname]) then
                if gctx.Elements[fname].IsNamespace then
                  gctx.Elements[fname].Free
                else raise Exception.Create('');

              RemoveElement(fname, AThread, gctx);
              gctx.Elements[fname] := foe;
              FLoadedNamespaces[TopazUpperCase(spath + filename)] := oe.AsNamespace;
            end;
          except
            if gctx.Elements.Find(fname) <> oe then
              oe.Free;
            oe := nil;
            raise;
          end;
        finally
          stmts.Free;
          stmts := nil;
        end;
      end;

      if use.IsStatic then
        ctx := FGlobalContext
      else
        ctx := AsyncContext(AThread);

      if (part.Elements.Count = 1) and (part.Elements[0].Key.Kind = stkAsterisk) then begin
        it := oe.AsNamespace.Context.Elements.First;

        while it.IsPresent do begin
          ImportElement(it.Node^.Key, '', false);
          it.Next;
        end;
      end else for j := 0 to part.Elements.Count-1 do
        ImportElement(TopazUpperCase(part.Elements[j].Key.Term), TopazUpperCase(part.Elements[j].Value.Term), true);
    except
      raise ETopazRuntimeError.Create(part.Namespace.First.StartPos, part.Namespace.Last.EndPos, UnicodeFormat(TOPAZ_RS_RUNTIME_MODULE_INVALID, [ExtractFileNameWithoutExt(filename{%H-})]), TOPAZ_RUNTIME_MODULE_INVALID, self);
    end;
  end;
end;

procedure TTopazInterpreter.VisitStmtWith(AStmt: TTopazStatement;
  const AThread: TThread);
var
  w: TTopazWithStatement absolute AStmt;
  list: TTopazPackExpression;
  ctx, ctxw, ctxp: TTopazContext;
  i: SizeInt;
  obj: TTopazObject;
begin
  ctx := AsyncContext(AThread);
  ctxw := TTopazContext.Create(ctx);

  list := w.Elements as TTopazPackExpression;

  for i := list.Elements.Count-1 downto 0 do begin
    obj := Execute(list.Elements[i], AThread);
    AsyncContext(AThread).Collector.EjectObject(obj);
    ctxw.Collector.CollectObject(obj);
    ctxw.References.Add(obj);
  end;

  ctxp := ctxw.FParent;
  while Assigned(ctxp) do begin
    for i := 0 to ctxp.References.Count-1 do
      ctxw.References.Add(ctxp.References[i]);
    ctxp := ctxp.FParent;
  end;

  SetActiveAsyncContext(ctxw, AThread, false);
  try
    if w.Body.Kind in [skBlock, skProtected] then begin
      for i := 0 to TTopazBlockStatement(w.Body).Statements.Count-1 do
        Execute(TTopazBlockStatement(w.Body).Statements[i], AThread);
    end else Execute(w.Body, AThread);

    AsyncContext(AThread).Collector.Clear;
  finally
    SetActiveAsyncContext(ctx, AThread, true);
  end;
end;

procedure TTopazInterpreter.VisitStmtCase(AStmt: TTopazStatement;
  const AThread: TThread);
var
  cas: TTopazCaseStatement absolute AStmt;
  i, j: SizeInt;
  v, cond, cres: TTopazObject;
  ctx, pctx: TTopazContext;
  finished: Boolean = false;
  conds: TTopazPackExpression;
begin
  pctx := AsyncContext(AThread);

  SetActiveAsyncContext(TTopazContext.Create(pctx), AThread, false);
  try
    ctx := AsyncContext(AThread);

    v := Execute(cas.Value, AThread);
    v.IncRef;
    ctx.Collector.CollectObject(v);

    for i := 0 to cas.Cases.Count-1 do begin
      conds := cas.Cases[i].Conditions as TTopazPackExpression;

      for j := 0 to conds.Elements.Count-1 do begin
        cond := Execute(conds.Elements[j], AThread);
        cond.IncRef;
        ctx.Collector.CollectObject(cond);

        if cond.IsArray or (cond.IsType and (cond.TypeDefinition.WithoutAlias.Kind = dkRange)) then
          cres := v.OpIn(cond)
        else
          cres := v.OpEqual(cond);

        ctx.Collector.UncollectObject(cres);

        finished := cres.AsBoolean;
        FreeAndNil(cres);

        if finished then begin
          Execute(cas.Cases[i].Statement, AThread);
          break;
        end;
      end;

      if finished then break;
    end;

    v.DecRef;

    if not finished and Assigned(cas.DefaultCase) and Assigned(cas.DefaultCase.Statement) then
      Execute(cas.DefaultCase.Statement, AThread);
  finally
    SetActiveAsyncContext(pctx, AThread, true);
  end;
end;

procedure TTopazInterpreter.VisitStmtSimpleFor(AStmt: TTopazStatement;
  const AThread: TThread);
var
  f: TTopazSimpleForStatement absolute AStmt;
  obj, initval, endval: TTopazObject;
  isc: Boolean = false;
  pctx: TTopazContext;
  cntvar: TTopazVariable;
begin
  pctx := AsyncContext(AThread);
  SetActiveAsyncContext(TTopazContext.Create(pctx), AThread, false);
  obj := nil;

  try
    initval := Execute(f.InitValue, AThread);
    initval.IncRef;

    if f.CustomCounter then begin
      cntvar := TTopazVariable.Create(TopazUpperCase(f.Counter.Term), initval, false, vlPublic, true);
      AsyncContext(AThread).Elements[cntvar.Name] := cntvar;
    end else begin
      cntvar := AsyncContext(AThread).FindVariable(f.Counter.Term, -1);

      if not Assigned(cntvar) then
        raise ETopazRuntimeError.Create(f.Counter.StartPos, f.Counter.EndPos, UnicodeFormat(TOPAZ_RS_RUNTIME_IDENT_NOT_FOUND, [f.Counter.Term]), TOPAZ_RUNTIME_IDENT_NOT_FOUND, self);

      initval.AdjustValue(cntvar.Value.TypeDefinition);

      cntvar.Value.DecSetRef;
      if not cntvar.Value.IsConnected and (cntvar.Value.RefCount > 1) then
        AsyncContext(AThread).Collector.CollectObject(cntvar.Value);
      cntvar.Value.DecRef;

      cntvar.Value := initval;
      cntvar.Value.IncSetRef;
    end;

    if not cntvar.Value.CanIncAndDec then
      raise ETopazRuntimeError.Create(f.Counter.StartPos, f.Counter.EndPos, UnicodeFormat(TOPAZ_RS_RUNTIME_ILLEGAL_QUALIFIER, [cntvar.Name]), TOPAZ_RUNTIME_ILLEGAL_QUALIFIER, Self);

    endval := Execute(f.FinalValue);
    endval.IncRef;

    if not endval.CanIncAndDec then
      raise ETopazRuntimeError.Create(f.FinalValue.StartPos, f.FinalValue.EndPos, UnicodeFormat(TOPAZ_RS_RUNTIME_ILLEGAL_QUALIFIER, [endval.AsString()]), TOPAZ_RUNTIME_ILLEGAL_QUALIFIER, Self);

    if f.IsDownto then
      obj := cntvar.Value.OpGreaterEqual(endval)
    else
      obj := cntvar.Value.OpLessEqual(endval);

    while Assigned(obj) do begin
      if not obj.AsBoolean then begin
        FreeAndNil(obj);
        break;
      end else FreeAndNil(obj);

      try
        TTopazContext(TTopazBlockStatement(f.Body).Context).FParent := AsyncContext(AThread);
        Execute(f.Body, AThread);
      except
        on ETopazBreakControl do break;
        on ebp: ETopazBreakWithParamControl do begin
          if ebp.LoopsLeft < 2 then break;
          raise ETopazBreakWithParamControl.Create(ebp.Message, ebp.LoopsLeft - 1);
        end;
        on ETopazContinueControl do isc := true;
        on ETopazRuntimeError do raise;
        on ETopazSourceError do raise;
        on ETopazException do raise;
        on Exception do raise;
      end;

      if (f.IsDownto and (cntvar.Value.AsFloat() - 1 < endval.AsFloat()))
        or (not f.IsDownto and (cntvar.Value.AsFloat() + 1 > endval.AsFloat())) then break;

      if f.IsDownto then begin
        cntvar.Value.OpDec;
        obj := cntvar.Value.OpGreaterEqual(endval);
      end else begin
        cntvar.Value.OpInc;
        obj := cntvar.Value.OpLessEqual(endval);
      end;

      if isc then begin
        isc := false;
        continue;
      end;

      if Assigned(AsyncFuncExit(AThread)) then break;
    end;
  finally
    if Assigned(obj) then
      FreeAndNil(obj);

    SetActiveAsyncContext(pctx, AThread, true);
  end;
end;

procedure TTopazInterpreter.VisitStmtForeach(AStmt: TTopazStatement;
  const AThread: TThread);
begin
  // find enumerator... (global, class, ext)
  //
end;

function TTopazInterpreter.VisitExprVarConst(AExpr: TTopazExpression;
  const AThread: TThread): TTopazObject;
var
  expr: TTopazVarConstExpression absolute AExpr;
  el: TTopazObjectElement;
  typ: TTopazTypeDefinition;
  ctx: TTopazContext;
  i: SizeInt;
  n: TTopazSourceString;
  obj: TTopazObject;
  ext: TTopazTypeExtensionArray;
begin
  Result := nil;
  ctx := AsyncContext(AThread);
  n := TopazUpperCase(expr.Identifier.Term);
  el := ctx.FindElement(n, expr.Depth);

  if Assigned(el) and not (el.IsExtension) then
    Result := AnalyzeObjectElement(el, expr, ctx)
  else if TTopazTypeDefinitions.Defaults.FindOnly(n, typ) then begin
    Result := CreateObject(TTopazObject.Create(typ, false));
    ctx.Collector.CollectObject(Result);
  end else for i := ctx.References.Count-1 downto 0 do begin
    obj := ctx.References[i];

    case obj.DataType of
      okInstance:
        if Assigned(obj.Data.FInstance) then begin // check visibility
          Result := obj.Data.FInstance.GetPart(n, [], [], vlPublic, true);
          ctx.Collector.CollectObject(Result);
        end;
      okNone:
        if obj.IsHolder then begin
          if (obj.Data.FHolder is TTopazNamespace) and (TTopazNamespace(obj.Data.FHolder).Context.Elements.FindOnly(n, el)) then
            Result := AnalyzeObjectElement(el, expr, ctx);
        end;
    end;

    if not Assigned(Result) and Assigned(obj.TypeDefinition) then begin
      ext := ctx.FindExtensions(obj.TypeDefinition.Name, n, obj.TypeDefinition.Kind, expr.Depth);

      if not ext.Empty then
        Result := CreateObject(TTopazObject.CreateHolder(TTopazTypeExtensionsHolder.Create(ext, obj, n), true));
    end;
  end;

  if not Assigned(Result) then
    raise ETopazRuntimeError.Create(expr.StartPos, expr.EndPos, UnicodeFormat(TOPAZ_RS_RUNTIME_IDENT_NOT_FOUND, [expr.Identifier.Term]), TOPAZ_RUNTIME_IDENT_NOT_FOUND, self);
end;

function TTopazInterpreter.VisitExprLiteral(AExpr: TTopazExpression;
  const AThread: TThread): TTopazObject;
var
  expr: TTopazLiteralExpression absolute AExpr;
begin
  Result := TTopazObject(expr.ObjectPtr).Clone;
  Result.IsLiteral := false;
  AsyncContext(AThread).Collector.CollectObject(Result);
end;

function TTopazInterpreter.VisitExprEnhancedString(AExpr: TTopazExpression;
  const AThread: TThread): TTopazObject;
var
  expr: TTopazEnhancedStringExpression absolute AExpr;
  str: UnicodeString = '';
  obj: TTopazObject;
  i: SizeInt;
begin
  Result := nil;

  for i := 0 to expr.Elements.Count-1 do begin
    if expr.Elements[i].Kind = ekLiteral then
      str += TTopazObject(TTopazLiteralExpression(expr.Elements[i]).ObjectPtr).AsString()
    else begin
      obj := Execute(expr.Elements[i], AThread);
      AsyncContext(AThread).Collector.CollectObject(obj);
      str += obj.AsString();
    end;
  end;

  if Length(str) = 0 then
    Result := CreateObject(TTopazObject.Create(UnicodeChar(#0)), TTopazTypeDefinitions.Defaults['UNICODECHAR'])
  else if Length(str) = 1 then
    Result := CreateObject(TTopazObject.Create(UnicodeChar(str[1])), TTopazTypeDefinitions.Defaults['UNICODECHAR'])
  else
    Result := CreateObject(TTopazObject.Create(str));

  AsyncContext(AThread).Collector.CollectObject(Result);
end;

function TTopazInterpreter.VisitExprUnary(AExpr: TTopazExpression;
  const AThread: TThread): TTopazObject;
var
  u: TTopazUnaryExpression absolute AExpr;
  obj: TTopazObject;
begin
  Result := nil;

  if (u.Operation.Kind in [stkAt, stkCaret]) and not (u.Operand is TTopazVarConstExpression) then
    raise ETopazRuntimeError.Create(u.StartPos, u.EndPos, TOPAZ_RS_SOURCE_ILLEGAL_EXPRESSION, TOPAZ_SOURCE_ILLEGAL_EXPRESSION, self);

  obj := Execute(u.Operand, AThread);
  if IsNilConditional(obj) then exit(obj);

  case u.Operation.Kind of
    stkPlus: Result := obj.OpPlus;
    stkMinus: Result := obj.OpMinus;
    stkNot: Result := obj.OpNot;
    else raise ETopazRuntimeError.Create(u.StartPos, u.EndPos, TOPAZ_RS_SOURCE_ILLEGAL_EXPRESSION, TOPAZ_SOURCE_ILLEGAL_EXPRESSION, self);
  end;

  AsyncContext(AThread).Collector.CollectObject(Result);
end;

function TTopazInterpreter.VisitExprBinary(AExpr: TTopazExpression;
  const AThread: TThread): TTopazObject;
var
  b: TTopazBinaryExpression absolute AExpr;
  objl, objr: TTopazObject;
begin
  objl := Execute(b.Left, AThread);

  if not IsNilConditional(objl) then begin
    // optymalizacja jak we Free Pascalu: short-circuit evaluation
    if (b.Operation.Kind = stkAnd) and objl.TypeDefinition.IsCompatibile(TTopazTypeDefinitions.Defaults['BOOLEAN']) and not objl.AsBoolean then exit(objl);
    if (b.Operation.Kind = stkOr) and objl.TypeDefinition.IsCompatibile(TTopazTypeDefinitions.Defaults['BOOLEAN']) and objl.AsBoolean then exit(objl);
    // x ?? y operator
    if (b.Operation.Kind = stkNilCoalescing) and not objl.IsNil then exit(objl);
  end;

  objr := Execute(b.Right, AThread);
  if IsNilConditional(objr) then exit(objr);

  case b.Operation.Kind of
    stkPlus: Result := objl.OpAdd(objr);
    stkMinus: Result := objl.OpSub(objr);
    stkAsterisk: Result := objl.OpMul(objr);
    stkDivI: Result := objl.OpIDiv(objr);
    stkDivR: Result := objl.OpRDiv(objr);
    stkMod: Result := objl.OpMod(objr);
    stkPower: Result := objl.OpPower(objr);
    stkShl: Result := objl.OpShl(objr);
    stkShr: Result := objl.OpShr(objr);
    stkNotEqual: Result := objl.OpNotEqual(objr);
    stkEqual: Result := objl.OpEqual(objr);
    stkLess: Result := objl.OpLess(objr);
    stkLessEqual: Result := objl.OpLessEqual(objr);
    stkGreater: Result := objl.OpGreater(objr);
    stkGreaterEqual: Result := objl.OpGreaterEqual(objr);
    stkDifference: Result := objl.OpDifference(objr);
    stkIn: Result := objl.OpIn(objr);
    stkIs: Result := objl.OpIs(objr);
    stkAs: Result := objl.OpAs(objr);
    stkAnd: Result := objl.OpAnd(objr);
    stkOr: Result := objl.OpOr(objr);
    stkXor: Result := objl.OpXor(objr);
    stkNilCoalescing: Result := objr;
  end;

  AsyncContext(AThread).Collector.CollectObject(Result);
end;

function TTopazInterpreter.VisitExprRetrieve(AExpr: TTopazExpression;
  const AThread: TThread): TTopazObject;
var
  r: TTopazRetrieveExpression absolute AExpr;
  n: TTopazSourceString;
  el, spec, id: TTopazObject;
  field: TTopazVariable;
  ext: TTopazTypeExtensionArray;
  specshold: TTopazSpecializedSimpleHolder;
  namesp: TTopazNamespace;
  oel: TTopazObjectElement;
  typ: TTopazTypeDefinition;

  // el.specialize n
  procedure AnalyzeSpecialize;
  var
    specexpr: TTopazSpecializeExpression;
    clsp: TTopazObjectElement;
  begin
    specexpr := TTopazSpecializeExpression(r.Specialized);

    if Assigned(el) then begin
      typ := el.TypeDefinition.WithoutAlias;

      if (typ.Kind in [dkClass, dkMetaClass]) and (typ.PartClass.FElements.FindOnly(n, clsp)) then begin
        //specexpr.ClassStack.Data;    // CheckVisibility(AClasses: TTopazSourceStringArray...)
      end;
    end else ;
  end;

begin
  Result := nil;

  el := Execute(r.Element, AThread);
  AsyncContext(AThread).Collector.CollectObject(el);
  if Assigned(r.Specialized) then
    spec := Execute(r.Specialized, AThread)
  else
    spec := nil;
  n := TopazUpperCase(r.Identifier.Term);

  if IsNilConditional(el) then exit(el);

  if r.RKind = rkDot then begin
    if r.Identifier.Kind = stkType then begin
      Result := el.CreateTypeInfo;
      AsyncContext(AThread).Collector.CollectObject(Result);
    end else if r.Identifier.Kind = stkAttribute then begin
      Result := el.GetAttributes;
      AsyncContext(AThread).Collector.CollectObject(Result);
    end else if Assigned(r.Specialized) then begin
      specshold := TTopazSpecializedSimpleHolder.Create(TTopazSpecializeExpression(r.Specialized).Name.Term);
      specshold.TypeNames := TTopazSpecializeExpression(r.Specialized).Types.ArrayCopy;
      specshold.BaseObj := el;

      Result := CreateObject(TTopazObject.CreateHolder(specshold, true));
      AsyncContext(AThread).Collector.CollectObject(Result);
    end else if el.IsHolder and (el.Data.FHolder is TTopazNamespace) then begin
      namesp := TTopazNamespace(el.Data.FHolder);
      oel := namesp.Context.FindElement(n, -1);

      if not Assigned(oel) then
        raise ETopazRuntimeError.Create(r.StartPos, r.EndPos, UnicodeFormat(TOPAZ_RS_RUNTIME_ILLEGAL_QUALIFIER, [n]), TOPAZ_RUNTIME_ILLEGAL_QUALIFIER, self);

      Result := AnalyzeObjectElement(oel, AExpr, AsyncContext(AThread));
    end else case el.DataType of
      okInstance: begin
        if el.Data.FInstance.FFields.FindOnly(n, field) then // TODO: spr. widoczność
          Result := field.Value
        else begin
          if not el.Data.FInstance.HasPart(n) then
            raise ETopazRuntimeError.Create(r.StartPos, r.EndPos, UnicodeFormat(TOPAZ_RS_RUNTIME_ILLEGAL_QUALIFIER, [n]), TOPAZ_RUNTIME_ILLEGAL_QUALIFIER, self);

          Result := CreateObject(TTopazObject.CreateHolder(el.Data.FInstance));
          Result.FData.FUnicodeString := n;
          AsyncContext(AThread).Collector.CollectObject(Result);
        end;
      end;
      okType: begin
        typ := el.Data.FType.WithoutAlias;

        if typ.Kind in [dkClass, dkMetaClass] then begin
          if not typ.PartClass.MemberExists(n) then
            raise ETopazRuntimeError.Create(r.StartPos, r.EndPos, UnicodeFormat(TOPAZ_RS_RUNTIME_ILLEGAL_QUALIFIER, [n]), TOPAZ_RUNTIME_ILLEGAL_QUALIFIER, self);

          Result := CreateObject(TTopazObject.CreateHolder(typ));
          Result.FData.FUnicodeString := n;
          Result.FData.FAnsiString := '@';
          AsyncContext(AThread).Collector.CollectObject(Result);
        end;
      end;
    end;

    if not Assigned(Result) then begin
      ext := AsyncContext(AThread).FindExtensions(el.TypeDefinition.Name, n, el.TypeDefinition.Kind, r.Depth);

      if not ext.Empty then
        Result := CreateObject(TTopazObject.CreateHolder(TTopazTypeExtensionsHolder.Create(ext, el, n), true))
      else
        raise ETopazRuntimeError.Create(r.StartPos, r.EndPos, UnicodeFormat(TOPAZ_RS_RUNTIME_ILLEGAL_QUALIFIER, [n]), TOPAZ_RUNTIME_ILLEGAL_QUALIFIER, self);

      AsyncContext(AThread).Collector.CollectObject(Result);
    end;
  end else if (el.IsHolder and (el.Data.FHolder is TTopazProperty)) or (el.IsArray) then begin
    //if r.Arguments is ttopaz;
    id := Execute(r.Arguments, AThread);

    //if not Assigned(id) or (id.);
  end else raise ETopazRuntimeError.Create(r.StartPos, r.EndPos, UnicodeFormat(TOPAZ_RS_RUNTIME_ILLEGAL_QUALIFIER, [n]), TOPAZ_RUNTIME_ILLEGAL_QUALIFIER, self);
end;

function TTopazInterpreter.VisitExprCall(AExpr: TTopazExpression;
  const AThread: TThread): TTopazObject;
var
  c: TTopazCallExpression absolute AExpr;
  cobj, obj, objx: TTopazObject;
  args: TTopazObjectArray = nil;
  eargs: TTopazPackExpression;
  i: SizeInt;
  func: TTopazCallable = nil;
  refs: TBooleanArray = nil;
  varrefs: array of TTopazVariable = nil;
  gens: TTopazTypeDefinitionArray = nil;
  inst: TTopazClassInstance;
  funcs: TTopazCallables;
  exthold: TTopazTypeExtensionsHolder;
  specshold: TTopazSpecializedSimpleHolder;
  oel: TTopazObjectElement;
  objcls: TTopazClass = nil;
  typ: TTopazTypeDefinition = nil;
  initcall: Boolean = False;
  ext: TTopazTypeExtensionArray;

  procedure AnalyzeSpecializedCall;
  begin

  end;

begin
  Result := nil;
  SetLength(gens, 0);
  cobj := Execute(c.Callee, AThread);

  if cobj.IsHolder then
    AsyncContext(AThread).Collector.CollectObject(cobj);

  if IsNilConditional(cobj) then exit(cobj);

  eargs := c.Arguments as TTopazPackExpression;
  SetLength(refs, eargs.Elements.Count);
  SetLength(args, Length(refs));
  SetLength(varrefs, Length(refs));

  for i := 0 to eargs.Elements.Count-1 do begin
    args[i] := nil;
    obj := Execute(eargs.Elements[i]);
    obj.IncRef;
    AsyncContext(AThread).Collector.CollectObject(obj);

    FCS.Enter;
    try
      args[i] := obj;
      refs[i] := obj.IsVar;
      varrefs[i] := TTopazVariable(obj.VarPtr);
    finally
      FCS.Leave;
    end;
  end;

  if cobj.IsType then begin
    if Length(args) <> 1 then
      raise ETopazRuntimeError.Create(c.StartPos, c.EndPos, TOPAZ_RS_RUNTIME_INVALID_TYPECAST_PARAMS, TOPAZ_RUNTIME_INVALID_TYPECAST_PARAMS, self);

    Result := args[i].OpCast(cobj.Data.FType);
    AsyncContext(AThread).Collector.CollectObject(Result);

    exit;
  end else if cobj.IsHolder then begin
    if cobj.Data.FHolder is TTopazCallables then begin
      funcs := cobj.Data.FHolder as TTopazCallables;
      func := funcs.FindBest(TypeDefsArray(args), nil, refs, self, AThread);
    end else if cobj.Data.FHolder is TTopazClassInstance then begin
      inst := cobj.Data.FHolder as TTopazClassInstance;
      objx := inst.GetPart(cobj.Data.FUnicodeString, args, refs, vlPublic{???}, c.UnderNilCondition);

      if Assigned(objx) then begin
        AsyncContext(AThread).Collector.CollectObject(objx);
        func := objx.Data.FCallable;
        objcls := inst.FClassType;
      end;
    end else if cobj.Data.FHolder is TTopazTypeDefinition then begin
      typ := cobj.Data.FHolder as TTopazTypeDefinition;
      oel := typ.PartClass.GetMember(cobj.Data.FUnicodeString); // visibility?
      objcls := typ.PartClass;
      initcall := cobj.Data.FAnsiString = '@';

      case oel.ElementKind of
        oeFunctions:
          func := oel.AsFunctions.FindBest(TypeDefsArray(args), nil, refs, self, AThread);
        oeVar, oeConst:
          if oel.AsVariable.Value.IsCallable then
            func := oel.AsVariable.Value.Data.FCallable;
      end;
    end else if cobj.Data.FHolder is TTopazProperty then begin

    end else if cobj.Data.FHolder is TTopazSpecializedSimpleHolder then begin
      specshold := cobj.Data.FHolder as TTopazSpecializedSimpleHolder;

      SetLength(gens, Length(specshold.TypeNames));
      for i := Low(gens) to High(gens) do begin
        gens[i] := AsyncContext(AThread).FindType(specshold.TypeNames[i].Term, c.Depth);

        if not Assigned(gens[i]) then
          raise ETopazRuntimeError.Create(c.StartPos, c.EndPos, UnicodeFormat(TOPAZ_RS_RUNTIME_IDENT_NOT_FOUND, [specshold.TypeNames[i].Term]), TOPAZ_RUNTIME_IDENT_NOT_FOUND, self);
      end;

      if Assigned(specshold.BaseObj) then begin
        if specshold.BaseObj.IsInstance and Assigned(specshold.BaseObj.Data.FInstance) then
          //func := specshold.BaseObj.Data.FInstance.FClassType.FindFunction(specshold.Data, TypeDefsArray(args), gens, refs, self, AThread);

        if not Assigned(func) then begin
          ext := AsyncContext(AThread).FindExtensions(specshold.BaseObj.TypeDefinition.Name, specshold.Data, specshold.BaseObj.TypeDefinition.Kind, -1);

        end;
      end else begin
        funcs := AsyncContext(AThread).FindFunction(specshold.Data, c.Depth);
        func := funcs.FindBest(TypeDefsArray(args), gens, refs, self, AThread);
      end;
    end else if cobj.Data.FHolder is TTopazTypeExtensionsHolder then begin
      exthold := cobj.Data.FHolder as TTopazTypeExtensionsHolder;

      for i := 0 to exthold.Data.Size-1 do begin
        oel := exthold.Data.Data[i].Elements.Find(exthold.ElementName);
        if not oel.IsFunctions then continue;
        func := oel.AsFunctions.FindBest(TypeDefsArray(args), nil, refs, self, AThread);
        if Assigned(func) and func.IsStrictCompatibile(TypeDefsArray(args), nil, refs, self, AThread) then break;
      end;

      if Assigned(func) then begin
        if not func.IsStatic and exthold.BaseObject.IsType then
          raise ETopazRuntimeError.Create(c.StartPos, c.EndPos, TOPAZ_RS_RUNTIME_TYPE_STATIC_ONLY, TOPAZ_RUNTIME_TYPE_STATIC_ONLY, self);

        objx := CreateObject(TTopazObject.Create(func.BindSelf(exthold.BaseObject), true));
        AsyncContext(AThread).Collector.CollectObject(objx);
        func := objx.Data.FCallable;
      end;
    end;
  end else if cobj.IsCallable then
    func := cobj.Data.FCallable;

  if not Assigned(func) then
    raise ETopazRuntimeError.Create(c.StartPos, c.EndPos, TOPAZ_RS_RUNTIME_INVALID_CALL, TOPAZ_RUNTIME_INVALID_CALL, self);

  initcall := initcall and func.IsConstructor; // ogarnąć metaklasy

  if initcall then begin
    typ := AsyncContext(AThread).FindType(objcls.Name, -1);
    i := IfThen(Assigned(typ), 0, 1);
    if not Assigned(typ) then
      typ := TTopazTypeDefinition.CreateClass(objcls.Name, objcls, true);

    Result := TTopazObject.Create(TTopazClassInstance.Create(objcls, self), true, typ);
    Result.FCustomDef := i <> 0;

    AsyncContext(AThread).Collector.CollectObject(Result);
  end;

  if not func.IsAsync then begin
    obj := func.Invoke(self, AThread, args, refs, varrefs, gens);

    if not initcall then
      Result := obj;

    AsyncContext(AThread).Collector.CollectObject(obj);
  end else begin
    Result := TTopazObject.Create;
    AsyncContext(AThread).Collector.CollectObject(Result);

    //...
  end;
end;

function TTopazInterpreter.VisitExprAssignment(AExpr: TTopazExpression;
  const AThread: TThread): TTopazObject;
var
  a: TTopazAssignmentExpression absolute AExpr;
  obj, xobj: TTopazObject;
  prop: TTopazProperty;
  v: TTopazVariable;
  ctx: TTopazContext;
begin
  Result := nil;

  if IsBuiltInType(a.Identifier.Term) then
    raise ETopazRuntimeError.Create(a.StartPos, a.EndPos, UnicodeFormat(TOPAZ_RS_RUNTIME_INBUILT_ILLEGAL_MODIFY, [a.Identifier.Term]), TOPAZ_RUNTIME_INBUILT_ILLEGAL_MODIFY, self);

  ctx := AsyncContext(AThread);
  v := ctx.FindVariable(a.Identifier.Term, a.Depth);

  if not Assigned(v) then begin
    prop := ctx.FindProperty(a.Identifier.Term, a.Depth);

    if Assigned(prop) then begin
      if Assigned(prop.Setter) and (prop.ParamsCount < 1) then begin
        obj := Execute(a.Value, AThread);

        if obj.IsHolder or obj.TypeDefinition.IsSystem then
          raise ETopazRuntimeError.Create(a.Value.StartPos, a.Value.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, self);

        if obj.IsLiteral then
          obj := obj.Clone;

        if IsNilConditional(obj) then exit(obj);

        xobj := prop.Setter.Invoke(self, AThread, [obj], [obj.IsVar], [TTopazVariable(obj.VarPtr)], []);
        if Assigned(xobj) then xobj.DecRef;
        Result := prop.Getter.Invoke(self, AThread, [], [], [], []);

        if not Result.IsConnected then
          ctx.Collector.CollectObject(Result);
      end else raise ETopazRuntimeError.Create(a.StartPos, a.EndPos, TOPAZ_RS_RUNTIME_NO_PROPERTY_ACCESS, TOPAZ_RUNTIME_NO_PROPERTY_ACCESS, self);
    end else raise ETopazRuntimeError.Create(a.StartPos, a.EndPos, UnicodeFormat(TOPAZ_RS_RUNTIME_VAR_NOT_FOUND, [a.Identifier.Term]), TOPAZ_RUNTIME_VAR_NOT_FOUND, self);
  end else begin // var
    obj := Execute(a.Value, AThread);

    if obj.IsHolder and (obj.FData.FHolder is TTopazCallables) then
      raise ETopazRuntimeError.Create(a.Value.StartPos, a.Value.EndPos, TOPAZ_RS_RUNTIME_DETERMINE_FUNC, TOPAZ_RUNTIME_DETERMINE_FUNC, self);

    if obj.IsHolder or obj.TypeDefinition.IsSystem then
      raise ETopazRuntimeError.Create(a.Value.StartPos, a.Value.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, self);

    if obj.IsLiteral then begin
      obj := obj.Clone;
      ctx.Collector.CollectObject(obj);
    end;

    if IsNilConditional(obj) then exit(obj);

    if (obj <> v.Value) or (a.Operation.Kind <> stkAssign) then begin
      obj := PerformAssignment(v.Value, obj, a.Operation, AThread);

      if obj <> v.Value then
        if not v.Value.TypeDefinition.IsCompatibile(obj.TypeDefinition) and not (v.Value.IsCallable and obj.IsNil) then begin
          try
            obj := obj.OpCast(v.Value.TypeDefinition);
            if not v.Value.TypeDefinition.IsCompatibile(obj.TypeDefinition) then begin
              if Assigned(obj) then obj.Free;
              raise Exception.Create('');
            end;
            ctx.Collector.CollectObject(obj);
          except
            raise ETopazRuntimeError.Create(a.StartPos, a.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, self);
          end;
        end else if v.Value.FCustomDef then
          obj.SetTypeDefinition(v.Value.TypeDefinition.Clone, true)
        else
          obj.SetTypeDefinition(v.Value.TypeDefinition, false);

      v.Value.DecSetRef;

      if (v.Value.RefCount > 1) and not v.Value.IsConnected then
        ctx.Collector.CollectObject(v.Value)
      else
        ctx.Collector.UncollectObject(v.Value);

      v.Value.DecRef;

      obj.IncSetRef;
      ctx.Collector.UncollectObject(obj);
      v.Value := obj;
      Result := obj;
    end;
  end;
end;

function TTopazInterpreter.VisitExprComplexAssignment(AExpr: TTopazExpression;
  const AThread: TThread): TTopazObject;
var
  casgn: TTopazComplexAssignmentExpression absolute AExpr;
  v: TTopazVariable = nil;
  el, val: TTopazObject;
begin
  Result := nil;

  if (casgn.Element.Kind = ekRetrieve) and (TTopazRetrieveExpression(casgn.Element).RKind = rkBrackets) then begin
    // array[]/prop[]
  end else if (casgn.Element.Kind = ekUnary) and (TTopazUnaryExpression(casgn.Element).Operation.Kind = stkCaret) then begin
    // ptr^ := a <=> ptr.SetValue(a)
  end else begin
    el := Execute(casgn.Element, AThread);
    AsyncContext(AThread).Collector.CollectObject(el);

    if not Assigned(el) or not el.IsVar then
      raise ETopazRuntimeError.Create(casgn.Element.StartPos, casgn.Element.EndPos, UnicodeFormat(TOPAZ_RS_RUNTIME_VAR_NOT_FOUND, ['TODO']), TOPAZ_RUNTIME_VAR_NOT_FOUND, self)
    else
      v := TTopazVariable(el.VarPtr);

    val := Execute(casgn.Element, AThread);
    AsyncContext(AThread).Collector.CollectObject(val);

    //if obj.IsHolder and (obj.FData.FHolder is TTopazCallables) then
    //  raise ETopazRuntimeError.Create(a.Value.StartPos, a.Value.EndPos, TOPAZ_RS_RUNTIME_DETERMINE_FUNC, TOPAZ_RUNTIME_DETERMINE_FUNC, self);
    //
    //if el.IsHolder or el.TypeDefinition.IsSystem or not el.TypeDefinition.IsCompatibile(val.TypeDefinition) then
    //  raise ETopazRuntimeError.Create(a.Value.StartPos, a.Value.EndPos, TOPAZ_RS_RUNTIME_TYPES_INCOMPATIBILE, TOPAZ_RUNTIME_TYPES_INCOMPATIBILE, self);

    //..........
  end;
end;

function TTopazInterpreter.VisitExprTypeDecl(AExpr: TTopazExpression;
  const AThread: TThread): TTopazObject;
var
  expr: TTopazTypeDeclExpression absolute AExpr;
  typ: TTopazTypeDefinition;
begin
  Result := nil;
  typ := AsyncContext(AThread).FindType(expr.Identifier.Term, expr.Depth);

  if not Assigned(typ) then
    raise ETopazRuntimeError.Create(expr.StartPos, expr.EndPos, UnicodeFormat(TOPAZ_RS_RUNTIME_IDENT_NOT_FOUND, [expr.Identifier.Term]), TOPAZ_RUNTIME_IDENT_NOT_FOUND, self);

  Result := CreateObject(TTopazObject.Create(typ, false));
  AsyncContext(AThread).Collector.CollectObject(Result);
end;

function TTopazInterpreter.VisitExprTypeDeclRange(AExpr: TTopazExpression;
  const AThread: TThread): TTopazObject;
var
  r: TTopazTypeDeclRangeExpression absolute AExpr;
  rf, rt: TTopazObject;
begin
  Result := nil;
  rf := Execute(r.FromValue, AThread);
  rt := Execute(r.ToValue, AThread);

  if (not Assigned(rf) or not Assigned(rt)) or not (rf.TypeDefinition.IsCompatibile(rt.TypeDefinition)
    or rt.TypeDefinition.IsCompatibile(rf.TypeDefinition)) then
      raise ETopazRuntimeError.Create(r.StartPos, r.EndPos, TOPAZ_RS_SOURCE_INVALID_TYPE_DECL, TOPAZ_SOURCE_INVALID_TYPE_DECL, self);

  if (rf.IsInteger and rt.IsInteger) and (rf.AsSignedInteger <= rt.AsSignedInteger) then
    Result := CreateObject(TTopazObject.Create(TTopazTypeDefinition.CreateRange('', TTopazNativeRange.Create(rf.AsSignedInteger, rt.AsSignedInteger)), true))
  else if (rf.IsNumber and rt.IsNumber) and (rf.AsFloat <= rt.AsFloat) then
    Result := CreateObject(TTopazObject.Create(TTopazTypeDefinition.CreateRange('', TTopazNativeRange.Create(rf.AsFloat, rt.AsFloat)), true))
  else if (rf.IsChar and rt.IsChar) and (Ord(rf.AsChar) <= Ord(rt.AsChar)) then
    Result := CreateObject(TTopazObject.Create(TTopazTypeDefinition.CreateRange('', TTopazNativeRange.Create(rf.AsChar, rt.AsChar)), true))
  else if (rf.IsCharOrString and rt.IsCharOrString) and (rf.AsString <= rt.AsString) then
    Result := CreateObject(TTopazObject.Create(TTopazTypeDefinition.CreateRange('', TTopazNativeRange.Create(rf.AsString, rt.AsString)), true))
  else raise ETopazRuntimeError.Create(r.StartPos, r.EndPos, TOPAZ_RS_RUNTIME_INVALID_RANGE, TOPAZ_RUNTIME_INVALID_RANGE, self);

  AsyncContext(AThread).Collector.CollectObject(Result);
end;

function TTopazInterpreter.VisitExprTypeDeclArray(AExpr: TTopazExpression;
  const AThread: TThread): TTopazObject;
var
  a: TTopazTypeDeclArrayExpression absolute AExpr;
  at: TTopazTypeDeclExpression;
  typ: TTopazTypeDefinition;
begin
  Result := nil;
  at := TTopazTypeDeclExpression(a.ArrayType);
  typ := AsyncContext(AThread).FindType(TopazUpperCase(at.Identifier.Term), a.Depth);

  if not Assigned(typ) then
    raise ETopazRuntimeError.Create(at.StartPos, at.EndPos, UnicodeFormat(TOPAZ_RS_RUNTIME_IDENT_NOT_FOUND, [at.Identifier.Term]), TOPAZ_RUNTIME_IDENT_NOT_FOUND, self);

  Result := CreateObject(TTopazObject.Create(TTopazTypeDefinition.CreateArray('', typ), true));
  AsyncContext(AThread).Collector.CollectObject(Result);
end;

function TTopazInterpreter.VisitExprInlineIf(AExpr: TTopazExpression;
  const AThread: TThread): TTopazObject;
var
  iif: TTopazInlineIfExpression absolute AExpr;
  c: TTopazObject;
begin
  Result := nil;
  c := Execute(iif.Condition, AThread);

  if c.AsBoolean then
    Result := Execute(iif.TrueExpr, AThread)
  else
    Result := Execute(iif.FalseExpr, AThread);
end;

function TTopazInterpreter.VisitExprDelegate(AExpr: TTopazExpression;
  const AThread: TThread): TTopazObject;
var
  an: TTopazDelegateExpression absolute AExpr;
begin
  Result := CreateObject(TTopazObject.Create(TTopazFunction.Create(nil, TTopazFuncDeclStatement.Create(Default(TTopazSourceToken), an.Clone), AsyncContext(AThread)), true));
  AsyncContext(AThread).Collector.CollectObject(Result);
end;

function TTopazInterpreter.VisitExprList(AExpr: TTopazExpression;
  const AThread: TThread): TTopazObject;
var
  list: TTopazListExpression absolute AExpr;
  plist: TTopazPackExpression;
  tab: TTopazNativeArray;
  i, j: SizeInt;
  obj: TTopazObject;
  el: TTopazObjectElement;
  sexp: TTopazArraySpreadExpression;
begin
  plist := list.Elements as TTopazPackExpression;
  Result := nil;

  tab.Init(TTopazTypeDefinitions.Defaults['AUTO']);

  if not plist.Elements.Empty then begin
    for i := 0 to plist.Elements.Count-1 do begin
      if plist.Elements[i] is TTopazArraySpreadExpression then begin
        sexp := TTopazArraySpreadExpression(plist.Elements[i]);
        el := AsyncContext(AThread).FindElement(sexp.ArrayName.Term, -1);

        if not Assigned(el) or not (el.ElementKind in [oeVar, oeConst]) or not el.AsVariable.Value.IsArray then
          raise ETopazRuntimeError.Create(plist.Elements[i].StartPos, plist.Elements[i].EndPos, UnicodeFormat(TOPAZ_RS_RUNTIME_IDENT_NOT_FOUND, [sexp.ArrayName.Term]), TOPAZ_RUNTIME_IDENT_NOT_FOUND, self);

        for j := 0 to el.AsVariable.Value.Data.FArray.Size-1 do
          tab.Add(el.AsVariable.Value.Data.FArray[j], true);
      end else begin
        obj := Execute(plist.Elements[i], AThread);
        tab.Add(obj, true);
      end;
    end;
  end;

  Result := CreateObject(TTopazObject.Create(tab));
  Result.FTypeDef := TTopazTypeDefinitions.Defaults['TAUTOARRAY'];
  AsyncContext(AThread).Collector.CollectObject(Result);
end;

function TTopazInterpreter.VisitExprSpecialize(AExpr: TTopazExpression;
  const AThread: TThread): TTopazObject;
var
  spec: TTopazSpecializeExpression absolute AExpr;
  hold: TTopazSpecializedSimpleHolder;
begin
  hold := TTopazSpecializedSimpleHolder.Create(TopazUpperCase(spec.Name.Term));
  hold.TypeNames := spec.Types.ArrayCopy;
  Result := CreateObject(TTopazObject.CreateHolder(hold, true));
  AsyncContext(AThread).Collector.CollectObject(Result);
end;

constructor TTopazInterpreter.Create;
begin
  inherited Create;

  FValidMark := TOPAZ_VALID_MARK;

  FCS := TCriticalSection.Create;
  FLocalFormatSettings := DefaultFormatSettings;
  FOutputExprStmt := false;
  FNilCondObj := TObject.Create;
  FCorePath := TOPAZ_DEFAULT_CORE_PATH;
  FLexerData := TTopazSourceLexerData.Create(@LexerMessage);

  FAssembly := TTopazAssemblyVirtualMachine.Create;
  FAssembly.OnSharedGet := @TASMSharedGetEvent;
  FAssembly.OnSharedSet := @TASMSharedSetEvent;

  FAsyncStack := TTopazAsyncCallStack.Create(@FreeAsyncData);
  FAsyncPool := TTopazAsyncCallThreadPool.Create(self);
  FHintsQueue := TTopazHintDirectivesQueue.Create();

  FLoadedNamespaces := TTopazNamespaces.Create;

  FOnCustomStdIn := nil;
  FOnCustomStdOut := nil;
  FOnCustomStdErr := nil;
  FOnCustomHintReport := nil;

  FNativeContext := TTopazContext.Create();
  FContext := TTopazContext.Create(FNativeContext);
  FGlobalContext := FContext;
  FGlobalContext.Collector.SetLimit(TTopazContextGarbageCollector.GC_GLOBAL_LIMIT);
  FGlobalContext.Elements['SELF'] := TTopazVariable.Create('SELF', CreateObject(TTopazObject.Create(UnicodeString('MAIN'))), true, vlPublic, true);

  LoadNativeElements;
end;

destructor TTopazInterpreter.Destroy;
begin
  FLoadedNamespaces.Free;
  FAssembly.Free;

  AbortAsyncCalls;
  FAsyncPool.Free;
  FAsyncStack.Free;
  FHintsQueue.Free;

  FLexerData.Free;
  FCS.Free;

  FNilCondObj.Free;

  if FGlobalContext = FContext then
    FGlobalContext.Free
  else begin
    FGlobalContext.Free;
    FContext.Free;
  end;
  FNativeContext.Free;

  inherited Destroy;
end;

function TTopazInterpreter.Run(const AFileName, ACode: TTopazSourceString
  ): Boolean;
var
  p: TTopazParser;
  r: TTopazResolver;
  stmts: TTopazStatements = nil;
  i, j: SizeInt;
  has_error: Boolean = false;
begin
  try
    AbortAsyncCalls;

    try
      p := TTopazParser.Create;
      try
        p.Interpreter := Self;
        p.Parse(AFileName, ACode, stmts);
        has_error := p.HasError;

        r := TTopazResolver.Create(p);
        try
          r.Resolve(stmts, nil);
        finally
          r.Free;
        end;
      finally
        p.Free;
      end;
    except
      on es: ETopazSourceError do begin
        has_error := true;
        if not Assigned(es.Interpreter) then
          ReportError(es.ToString);
      end;
      on e: Exception do begin
        has_error := true;
        ReportError(WideFormat(TOPAZ_RS_ERROR_MSG_NATIVE, [e.ClassName, e.Message]));
      end;
    end;

    if not has_error then
    try
      try
        FFunc := nil;
        FFuncExit := nil;
        FAsyncStack.Clear;
        FCurrentClass := nil;

        for i := 0 to stmts.Count-1 do begin
          Execute(stmts[i]);

          for j := FHintsQueue.Count-1 downto 0 do
            with FHintsQueue.Pop do
              ReportHintDirective(Key, Value.Key, Value.Value);
        end;
      finally
        if Assigned(stmts) then
          stmts.Free;
        stmts := nil;
      end;
    except
      on ex: ETopazProgramExit do begin
        ExitCode := ex.Code;
        IsProgramExitCalled := true;
      end;
      on es: ETopazSourceError do begin
        if not Assigned(es.Interpreter) then
          ReportError(es.ToString);

        ExitCode := es.Code;
        IsProgramExitCalled := true;
      end;
      on e: Exception do begin
        ReportError(WideFormat(TOPAZ_RS_ERROR_MSG_NATIVE, [e.ClassName, e.Message]));

        ExitCode := -1;
        IsProgramExitCalled := true;
      end;
    end;

    FHintsQueue.Clear;

    if Assigned(stmts) then
      stmts.Free;
  except
    on Exception do has_error := true;
  end;

  Result := not has_error;
end;

function TTopazInterpreter.RunFromFile(const AFileName: TTopazSourceString
  ): Boolean;
var
  ss: TStringStream;
begin
  Result := true;

  try
    ss := TStringStream.Create;
    try
      ss.LoadFromFile(String(AFileName));
      Result := Run(AFileName, ss.UnicodeDataString);
    finally
      ss.Free;
    end;
  except
    on e: Exception do begin
      Result := false;
      ReportError(WideFormat(TOPAZ_RS_ERROR_MSG_NATIVE, [e.ClassName, e.Message]));
    end;
  end;
end;

function TTopazInterpreter.IsAsyncCalled: Boolean;
begin
  Result := FAsyncStack.Count > 0;
end;

function TTopazInterpreter.AsyncContext(const AThread: TThread): TTopazContext;
begin
  if not Assigned(AThread) then
    Result := FContext
  else
    Result := FAsyncStack[AThread].Context;
end;

function TTopazInterpreter.AsyncData(const AThread: TThread
  ): TTopazAsyncCallData;
begin
  if Assigned(AThread) then
    Result := FAsyncStack[AThread]
  else with Result do begin
    Owner := nil;
    Context := FContext;
    StartPos := FStartPos;
    EndPos := FEndPos;
    Func := FFunc;
    FuncExit := FFuncExit;
    CurrentClass := FCurrentClass;
    HintsQueue := FHintsQueue;
  end;
end;

function TTopazInterpreter.AsyncFuncExit(const AThread: TThread): TTopazObject;
begin
  if Assigned(AThread) then
    Result := FAsyncStack[AThread].FuncExit
  else
    Result := FFuncExit;
end;

function TTopazInterpreter.AsyncFunc(const AThread: TThread): TTopazCallable;
begin
  if Assigned(AThread) then
    Result := FAsyncStack[AThread].Func
  else
    Result := FFunc;
end;

procedure TTopazInterpreter.ReportError(const AMsg: UnicodeString;
  const AToStdErr: Boolean);
begin
  if Length(AMsg) < 1 then exit;

  if Assigned(FOnCustomStdErr) then
    FOnCustomStdErr(AMsg, true)
  else if AToStdErr then begin
    TTopazConsole.ErrorTextColor := ccRed;
    System.WriteLn(StdErr, AMsg);
    TTopazConsole.ResetColors(tcsError);
  end else begin
    TTopazConsole.OutputTextColor := ccGray;
    System.WriteLn(StdOut, AMsg);
    TTopazConsole.ResetColors();
  end;
end;

procedure TTopazInterpreter.ReportHintDirective(
  const AKind: TTopazHintDirectiveKind; const AName, AMsg: UnicodeString);
var
  m: UnicodeString;
begin
  if (AKind = hdMessage) and (Length(AMsg) < 1) then exit;

  if Assigned(FOnCustomHintReport) then
    FOnCustomHintReport(AKind, AName, AMsg)
  else if IsInteractiveConsole then begin
    case AKind of
      hdDeprecated: m := TOPAZ_RS_HINT_DEPRECATED;
      hdExperimental: m := TOPAZ_RS_HINT_EXPERIMENTAL;
      hdUnimplemented: m := TOPAZ_RS_HINT_UNIMPLEMENTED;
      hdPlatform: m := TOPAZ_RS_HINT_PLATFORM;
      hdMessage: m := TOPAZ_RS_HINT_MESSAGE;
      hdWarning: m := TOPAZ_RS_HINT_WARNING;
    end;

    try
      m := UnicodeFormat(m, [AName]);
      if Length(AMsg) > 0 then
        m += ': ' + AMsg
      else
        m += '.';

      TTopazConsole.ErrorTextColor := ccCyan;
      System.WriteLn(StdErr, m);
      TTopazConsole.ResetColors(tcsError);
    except
      on e: exception do CheckKeyboardInterrupt;
    end;
  end;
end;

procedure TTopazInterpreter.AddHintToQueue(
  const AKind: TTopazHintDirectiveKind; const AName, AMsg: UnicodeString;
  const AThread: TThread);
begin
  if Assigned(AThread) then
    FAsyncStack[AThread].AddHintToQueue(AKind, AName, AMsg)
  else
    FHintsQueue.Add(TTopazHintDirectivesQueueItem.Create(AKind,
      TTopazHintDirectivesQueueItemText.Create(AName, AMsg)));
end;

procedure TTopazInterpreter.Write(const AObject: TTopazObject;
  const ALn: Boolean);
var
  d: UnicodeString = '';
begin
  if not Assigned(AObject) then begin
    if ALn then System.WriteLn(StdOut);
    exit;
  end;

  try
    d := AObject.AsString();
    if Length(d) = 0 then exit;

    FCS.Enter;
    try
      if Assigned(FOnCustomStdOut) then
        FOnCustomStdOut(d, ALn)
      else if ALn then
        System.WriteLn(StdOut, d)
      else
        System.Write(StdOut, d);
    finally
      FCS.Leave;
    end;
  except
    on es: ETopazSourceError do begin
      if not Assigned(es.Interpreter) then
        ReportError(es.ToString);
    end;
    on e: Exception do begin
      ReportError(WideFormat(TOPAZ_RS_ERROR_MSG_NATIVE, [e.ClassName, e.Message]));
    end;
  end;
end;

procedure TTopazInterpreter.Read(const AObject: TTopazObject; const ALn: Boolean
  );
begin
  if not Assigned(AObject) then exit;

  try
    if Assigned(FOnCustomStdIn) then
      FOnCustomStdIn(AObject.Data.GetPtr, AObject.DataType, ALn)
    else case AObject.FData.Kind of
      okByte: if ALn then System.ReadLn(AObject.FData.FByte) else System.Read(AObject.FData.FByte);
      okShortInt: if ALn then System.ReadLn(AObject.FData.FShortInt) else System.Read(AObject.FData.FShortInt);
      okSmallInt: if ALn then System.ReadLn(AObject.FData.FSmallInt) else System.Read(AObject.FData.FSmallInt);
      okWord: if ALn then System.ReadLn(AObject.FData.FWord) else System.Read(AObject.FData.FWord);
      okLongInt: if ALn then System.ReadLn(AObject.FData.FLongInt) else System.Read(AObject.FData.FLongInt);
      okLongWord: if ALn then System.ReadLn(AObject.FData.FLongWord) else System.Read(AObject.FData.FLongWord);
      okInt64: if ALn then System.ReadLn(AObject.FData.FInt64) else System.Read(AObject.FData.FInt64);
      okQWord: if ALn then System.ReadLn(AObject.FData.FQWord) else System.Read(AObject.FData.FQWord);
      okSingle: if ALn then System.ReadLn(AObject.FData.FSingle) else System.Read(AObject.FData.FSingle);
      okDouble: if ALn then System.ReadLn(AObject.FData.FDouble) else System.Read(AObject.FData.FDouble);
      okCurrency: if ALn then System.ReadLn(AObject.FData.FCurrency) else System.Read(AObject.FData.FCurrency);
      okChar: if ALn then System.ReadLn(AObject.FData.FChar) else System.Read(AObject.FData.FChar);
      okWideChar: if ALn then System.ReadLn(AObject.FData.FWideChar) else System.Read(AObject.FData.FWideChar);
      okAnsiString: if ALn then System.ReadLn(AObject.FData.FAnsiString) else System.Read(AObject.FData.FAnsiString);
      okWideString: if ALn then System.ReadLn(AObject.FData.FWideString) else System.Read(AObject.FData.FWideString);
      okRawByteString: if ALn then System.ReadLn(AObject.FData.FRawByteString) else System.Read(AObject.FData.FRawByteString);
      okUnicodeString: if ALn then System.ReadLn(AObject.FData.FUnicodeString) else System.Read(AObject.FData.FUnicodeString);
      okEnum: begin
        if ALn then System.ReadLn(AObject.FData.FEnumValue) else System.Read(AObject.FData.FEnumValue);
        AObject.FData.FEnumValue := AObject.TypeDefinition.PartEnum.Ensure(AObject.FData.FEnumValue);
      end;
      okRange: begin
        case AObject.FData.FRange.Kind of
          rvtInteger: begin
            if ALn then System.ReadLn(AObject.FData.FRange.FIValue) else System.Read(AObject.FData.FRange.FIValue);
            AObject.FData.FRange.FIValue := EnsureRange(AObject.FData.FRange.FIValue, AObject.FData.FRange.FType.FPartRange.FILow, AObject.FData.FRange.FType.FPartRange.FIHigh);
          end;
          rvtDouble: begin
            if ALn then System.ReadLn(AObject.FData.FRange.FDValue) else System.Read(AObject.FData.FRange.FDValue);
            AObject.FData.FRange.FDValue := EnsureRange(AObject.FData.FRange.FDValue, AObject.FData.FRange.FType.FPartRange.FDLow, AObject.FData.FRange.FType.FPartRange.FDHigh);
          end;
          rvtChar: begin
            if ALn then System.ReadLn(AObject.FData.FRange.FCValue) else System.Read(AObject.FData.FRange.FCValue);
            AObject.FData.FRange.FCValue := EnsureRange(AObject.FData.FRange.FCValue, AObject.FData.FRange.FType.FPartRange.FCLow, AObject.FData.FRange.FType.FPartRange.FCHigh);
          end;
          rvtString: begin
            if ALn then System.ReadLn(AObject.FData.FRange.FSValue) else System.Read(AObject.FData.FRange.FSValue);
            AObject.FData.FRange.FSValue := EnsureRange(AObject.FData.FRange.FSValue, AObject.FData.FRange.FType.FPartRange.FSLow, AObject.FData.FRange.FType.FPartRange.FSHigh);
          end;
        end;
      end;
      // wpw reszta powinna być ogarnęta w natywnej funkcji Read (np. w niej przeciążenie jakiegoś operatora)
    end;
  except
    on e: exception do
      if IsCtrlCPressed then
        RaiseKeyboardInterrupt
      else
        raise ETopazRuntimeError.Create(TTopazSourcePosition.Empty, TTopazSourcePosition.Empty, TOPAZ_RS_RUNTIME_INVALID_INPUT, TOPAZ_RUNTIME_INVALID_INPUT, self);
  end;
end;

function TTopazInterpreter.CreateObject(const AObject: TTopazObject
  ): TTopazObject;
begin
  Result := AObject;
  Result.Interpreter := self;
end;

function TTopazInterpreter.CreateObject(const AObject: TTopazObject;
  const ATypeDef: TTopazTypeDefinition; const ACustomType: Boolean
  ): TTopazObject;
begin
  Result := CreateObject(AObject);
  Result.SetTypeDefinition(ATypeDef, ACustomType);
end;

procedure TTopazInterpreter.Visit(AStmt: TTopazStatement;
  const AKind: TTopazStatementKind; const AThread: TThread);
begin
  CheckKeyboardInterrupt;

  case AKind of
    skExpression: VisitStmtExpression(AStmt, AThread);
    skBlock: VisitStmtBlock(AStmt, AThread);
    skProtected: VisitStmtProtectedBlock(AStmt, AThread);
    skVarConstDecl: VisitStmtVarConstDecl(AStmt, AThread);
    skPack: VisitStmtPack(AStmt, AThread);
    skIf: VisitStmtIf(AStmt, AThread);
    skWhile: VisitStmtWhile(AStmt, AThread);
    skBreak: VisitStmtBreak(AStmt, AThread);
    skContinue: VisitStmtContinue(AStmt, AThread);
    skAsm: VisitStmtTASMBlock(AStmt, AThread);
    skFuncDecl: VisitStmtFunc(AStmt, AThread);
    skExit: VisitStmtExit(AStmt, AThread);
    skPropertyDecl: VisitStmtProperty(AStmt, AThread);
    skUse: VisitStmtUse(AStmt, AThread);
    skWith: VisitStmtWith(AStmt, AThread);
    skCase: VisitStmtCase(AStmt, AThread);
    skForSimple: VisitStmtSimpleFor(AStmt, AThread);
    skForeach: VisitStmtForeach(AStmt, AThread);

  end;

  CheckHints(AStmt);
end;

function TTopazInterpreter.Visit(AExpr: TTopazExpression;
  const AKind: TTopazExpressionKind; const AThread: TThread): Pointer;
begin
  Result := nil;
  CheckKeyboardInterrupt;

  case AKind of
    ekVarConst: Result := VisitExprVarConst(AExpr, AThread);
    ekLiteral: Result := VisitExprLiteral(AExpr, AThread);
    ekEnhancedString: Result := VisitExprEnhancedString(AExpr, AThread);
    ekTypeDecl: Result := VisitExprTypeDecl(AExpr, AThread);
    ekTypeDeclRange: Result := VisitExprTypeDeclRange(AExpr, AThread);
    ekTypeDeclArray: Result := VisitExprTypeDeclArray(AExpr, AThread);
    ekUnary: Result := VisitExprUnary(AExpr, AThread);
    ekBinary: Result := VisitExprBinary(AExpr, AThread);
    ekRetrieve: Result := VisitExprRetrieve(AExpr, AThread);
    ekCall: Result := VisitExprCall(AExpr, AThread);
    ekAssignment: Result := VisitExprAssignment(AExpr, AThread);
    ekComplexAssignment: Result := VisitExprComplexAssignment(AExpr, AThread);
    ekInlineIf: Result := VisitExprInlineIf(AExpr, AThread);
    ekDelegate: Result := VisitExprDelegate(AExpr, AThread);
    ekList: Result := VisitExprList(AExpr, AThread);
    ekSpecialize: Result := VisitExprSpecialize(AExpr, AThread);

  end;

  CheckHints(AExpr);
end;

function TTopazInterpreter.FindVariable(const AName: TTopazSourceString;
  const ADepth: SizeInt; const AThread: TThread): TTopazVariable;
begin
  Result := AsyncContext(AThread).FindVariable(AName, ADepth);
end;

function TTopazInterpreter.FindConstant(const AName: TTopazSourceString;
  const ADepth: SizeInt; const AThread: TThread): TTopazVariable;
begin
  Result := AsyncContext(AThread).FindConstant(AName, ADepth);
end;

function TTopazInterpreter.FindType(const AName: TTopazSourceString;
  const ADepth: SizeInt; const AThread: TThread): TTopazTypeDefinition;
begin
  Result := AsyncContext(AThread).FindType(AName, ADepth);
end;

function TTopazInterpreter.FindFunction(const AName: TTopazSourceString;
  const ADepth: SizeInt; const AThread: TThread): TTopazCallables;
begin
  Result := AsyncContext(AThread).FindFunction(AName, ADepth);
end;

function TTopazInterpreter.FindProperty(const AName: TTopazSourceString;
  const ADepth: SizeInt; const AThread: TThread): TTopazProperty;
begin
  Result := AsyncContext(AThread).FindProperty(AName, ADepth);
end;

function TTopazInterpreter.FindExtensions(const ATypeName,
  AElementName: TTopazSourceString; const ATypeKind: TTopazTypeDefinitionKind;
  const ADepth: SizeInt; const AThread: TThread): TTopazTypeExtensionArray;
begin
  Result := AsyncContext(AThread).FindExtensions(ATypeName, AElementName, ATypeKind, ADepth);
end;

procedure TTopazInterpreter.RemoveElement(AName: TTopazSourceString;
  const AThread: TThread; const ACustomContext: TTopazContext);
var
  el: TTopazObjectElement = nil;
  ctx: TTopazContext;
  als: Boolean = False;
begin
  if Assigned(ACustomContext) then
    ctx := ACustomContext
  else
    ctx := AsyncContext(AThread);

  AName := TopazUpperCase(AName);

  if not ctx.Elements.FindOnly(AName, el) or not Assigned(el) then exit;

  if ctx.FElements.HasAliases() and ctx.Aliases.FindOnly(AName, als) and als then
    raise ETopazRuntimeError.Create(AsyncData(AThread).StartPos, AsyncData(AThread).EndPos, TOPAZ_RS_RUNTIME_IMMUTABLE_ALIASES, TOPAZ_RUNTIME_IMMUTABLE_ALIASES, self);

  case el.ElementKind of
    oeType: ; // ...
    oeFunctions: exit;
    oeNamespace:
      raise ETopazRuntimeError.Create(AsyncData(AThread).StartPos, AsyncData(AThread).EndPos, TOPAZ_RS_RUNTIME_MODULE_NAMESPACE_REMOVE, TOPAZ_RUNTIME_MODULE_NAMESPACE_REMOVE, self);
  end;

  ctx.Elements.Remove(AName);
end;

class procedure TTopazInterpreter.CheckKeyboardInterrupt;
begin
  if IsCtrlCPressed then
    RaiseKeyboardInterrupt;
end;

class procedure TTopazInterpreter.RaiseKeyboardInterrupt;
begin
  CtrlCPressed := false;

  raise ETopazKeyboardInterrupt.Create;
end;

procedure TTopazInterpreter.SendKeyboardInterrupt;
begin
  RaiseKeyboardInterrupt;
end;

procedure TTopazInterpreter.AddNativeVariable(const AName: TTopazSourceString;
  const AVariable: TTopazVariable);
begin
  FNativeContext.Elements[TopazUpperCase(AName)] := AVariable;
  AVariable.Value.IncSetRef;
end;

procedure TTopazInterpreter.AddNativeConstant(const AName: TTopazSourceString;
  const AConstant: TTopazVariable);
begin
  FNativeContext.Elements[TopazUpperCase(AName)] := AConstant;
  AConstant.Value.IncSetRef;
end;

procedure TTopazInterpreter.AddNativeFunction(const AName: TTopazSourceString;
  const AFunction: TTopazFunction);
begin
  FNativeContext.Elements[TopazUpperCase(AName)].AsFunctions.Add(AFunction);
end;

procedure TTopazInterpreter.AddNativeType(const AName: TTopazSourceString;
  const ADefinition: TTopazTypeDefinition);
begin
  FNativeContext.Elements[TopazUpperCase(AName)] := ADefinition;
end;

procedure TTopazInterpreter.AddNativeExtensionType(const AName: TTopazSourceString;
  const AExtension: TTopazTypeExtension);
begin
  FNativeContext.Elements[TopazUpperCase(AName)] := AExtension;
end;



procedure CtrlHandlerEvent;
begin
  CtrlCPressed := true;
end;

{$IFDEF WINDOWS}

function CtrlHandler(_para1: DWORD): WINBOOL; stdcall;
begin
  Result := false;

  if _para1 in [CTRL_C_EVENT, CTRL_BREAK_EVENT] then begin
    Result := true;
    CtrlHandlerEvent;
  end;
end;

{$ELSE}

function CtrlHandler(sig: cint): cint; cdecl;
begin
  if sig = SIGINT then
    CtrlHandlerEvent;
end;

{$ENDIF}

procedure SetCtrlHandler;
{$IFNDEF WINDOWS}
var
  soa, sna: SigActionRec;
{$ENDIF}
begin
{$IFDEF WINDOWS}
  SetConsoleCtrlHandler(@CtrlHandler, true);
{$ELSE}
  sna.sa_handler := SigActionHandler(@CtrlHandler);
  FillChar(sna.sa_mask, sizeof(sna.sa_mask), #0);
  sna.sa_flags := SA_ONESHOT;
  sna.sa_restorer := nil;
  fpSigAction(SIGINT, @sna, @soa);
{$ENDIF}
end;

initialization
  SetExceptionMask(GetExceptionMask + [exZeroDivide, exOverflow, exUnderflow,
    exPrecision, exInvalidOp]);
  SetPrecisionMode(pmDouble);
  Randomize;

  SetCtrlHandler;

  ReturnNilIfGrowHeapFails := true;

  InitBuiltInTypes;

  TTopazTypeDefinitions.FDefs := TTopazTypeDefinitions.Create;
  TTopazTypeDefinitions.FDefs.ResetDefaults;

  TTopazObject.FNilPtr := TTopazNativePointer.Create;
  TTopazObject.FNil := TTopazObject.Create;

  TTopazTypeDefinitionList.FEmptyList := TTopazTypeDefinitionList.Create;

  TTopazContextGarbageCollector.GC_GLOBAL_LIMIT := MaxListSize div TTopazObject.InstanceSize;
  TTopazContextGarbageCollector.GC_NORMAL_LIMIT := TTopazContextGarbageCollector.GC_GLOBAL_LIMIT div 1024;

finalization
  TTopazObject.FNil.Free;
  TTopazObject.FNilPtr.Free;

  TTopazTypeDefinitions.FDefs.Free;
  TTopazTypeDefinitionList.FEmptyList.Free;

  BuildInTypes.Free;

end.

