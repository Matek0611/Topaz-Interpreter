{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Byte Code Interpreter Utils
}

unit Topaz.ByteCode.Interpreter;

{$mode objfpc}{$H+}{$Q-}{$R-}
{$modeswitch advancedrecords}
{$modeswitch nestedprocvars}
{$optimization orderfields on}
{$align 1}
{$WARN 4104 off : Implicit string type conversion from "$1" to "$2"}
{$WARN 4105 off : Implicit string type conversion with potential data loss from "$1" to "$2"}
{$WARN 6058 off : Call to subroutine "$1" marked as inline is not inlined}

interface

uses
  {$IFDEF WINDOWS}Windows{$ELSE}BaseUnix, Unix, ctypes{$ENDIF},
  Classes, SysUtils, Math, syncobjs,
  Topaz.SourceUtils, Topaz.FastContainers, Topaz.Parser.Common,
  Topaz.Parser.Statements, Topaz.Parser.Expressions, Topaz.ByteCode.GC,
  Topaz.ErrorCodes, Topaz.Lexer, Topaz.Packages, Topaz.ByteCode.Types;

type

  TTopazXObject = class;
  TTopazXObjectArray = array of TTopazXObject;

  TTopazXFunctionOverload = class;
  TTopazXFunctionOverloads = class;

  TTopazXModule = class;

  TTopazXVirtualMachine = class;

  { TTopazXAtom }

  TTopazXAtom = class
  private
    FDocComment: TTopazSourceString;
  public
    constructor Create; virtual;

    property DocComment: TTopazSourceString read FDocComment write FDocComment;
  end;

  TTopazXAtomClass = class of TTopazXAtom;

  { TTopazXDetailedAtom }

  TTopazXDetailedAtom = class(TTopazXAtom)
  private
    FAttributes: TTopazXObjectArray;
    FHintDirectives: TTopazHintDirectives;
    FHintDirectivesKinds: TTopazHintDirectiveKinds;
  public
    constructor Create; override;
    destructor Destroy; override;

    procedure AddAttribute(AAttributeObject: TTopazXObject); inline;

    property HintDirectives: TTopazHintDirectives read FHintDirectives write FHintDirectives;
    property HintDirectivesKinds: TTopazHintDirectiveKinds read FHintDirectivesKinds write FHintDirectivesKinds;
    property Attributes: TTopazXObjectArray read FAttributes;
  end;

  { TTopazXObjectTypData }

  TTopazXObjectTypData = class
  private
    FHost: TTopazXObject;
  public
    constructor Create(AObject: TTopazXObject); virtual;

    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; virtual;

    property Host: TTopazXObject read FHost;
  end;

  TTopazXObjectTypDataClassOf = class of TTopazXObjectTypData;

  TTopazXTypeCompabilityLevel = (tclDifferent, tclSimilar, tclExact);

  TTopazXTypeMembers = class(specialize TTopazHashMap<UInt32, TTopazXObject, TTopazHashMapUInt32Function>);
  TTopazXTypeExtensions = class(specialize TTopazClassHashMap<UInt32, TTopazXFunctionOverloads, TTopazHashMapUInt32Function>);

  { TTopazXType }

  TTopazXType = class(TTopazXDetailedAtom)
  protected
    FCustomName: TTopazSourceString;
    FKind: TTopazObjectKind;
    FVM: TTopazXVirtualMachine;
    FDefaultValue: TTopazXObject;
    FMembers: TTopazXTypeMembers;
    FExtensions: TTopazXTypeExtensions;

    procedure MemberFree(var AElement: TTopazXObject);
  public
    constructor Create; override;
    destructor Destroy; override;

    procedure Setup; virtual;

    function DefaultValue: TTopazXObject; virtual;
    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; virtual;
    procedure InitializeObject(AObject: TTopazXObject); virtual;
    procedure FinalizeObject(AObject: TTopazXObject); virtual;
    function CopyData(AObject: TTopazXObject): Pointer; virtual;
    procedure Assign(AFrom: Pointer; ATo, APrev: TTopazXObject); virtual;
    function GetExternalPointer(AObject: TTopazXObject; out AFree: Boolean): Pointer; virtual;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray): UnicodeString; virtual;
    function Name: TTopazSourceString; virtual;
    function NameHash: UInt32;
    function TypeSize: SizeInt; virtual;
    function Cast(AObject: TTopazXObject; AType: TTopazXType; out ACasted: TTopazXObject): Boolean; virtual;
    function IsAuto: Boolean; virtual;
    function ObjectHash(AObject: TTopazXObject): UInt64; virtual;
    function Compare(AThisTyped, AAnother: TTopazXObject): TValueRelationship; virtual;
    function CurrentKind: TTopazObjectKind; virtual;
    function GetMember(ABase: TTopazXObject; const ANameHash: UInt32): TTopazXObject; virtual;
    function GetPropertyIndexer(AGetter: Boolean): TTopazXFunctionOverload; virtual;
    function WithoutRef(AObject: TTopazXObject): TTopazXType; virtual;
    function WithoutAlias: TTopazXType; virtual;

    property Kind: TTopazObjectKind read FKind;
    property CustomName: TTopazSourceString read FCustomName write FCustomName;
    property VM: TTopazXVirtualMachine read FVM;
    property Extensions: TTopazXTypeExtensions read FExtensions;
  end;

  TTopazXTypeClassOf = class of TTopazXType;

  TTopazXTypes = class(specialize TTopazXClassIdentifiersMap<TTopazXType>);

  { TTopazXTypeAlias }

  TTopazXTypeAlias = class(TTopazXType)
  private
    FBaseType: TTopazXType;
  public
    constructor Create(AName: TTopazSourceString; ABaseType: TTopazXType); reintroduce;

    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function CopyData(AObject: TTopazXObject): Pointer; override;
    procedure Assign(AFrom: Pointer; ATo, APrev: TTopazXObject); override;
    function GetExternalPointer(AObject: TTopazXObject; out AFree: Boolean): Pointer; override;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray): UnicodeString; override;
    function TypeSize: SizeInt; override;
    function Cast(AObject: TTopazXObject; AType: TTopazXType; out ACasted: TTopazXObject): Boolean; override;
    function IsAuto: Boolean; override;
    function Compare(AThisTyped, AAnother: TTopazXObject): TValueRelationship; override;
    function CurrentKind: TTopazObjectKind; override;
    function GetMember(ABase: TTopazXObject; const ANameHash: UInt32): TTopazXObject; override;
    function WithoutAlias: TTopazXType; override;

    property BaseType: TTopazXType read FBaseType;
  end;

  { TTopazXTypeAutoData }

  TTopazXTypeAutoData = class(TTopazXObjectTypData)
  private
    FType: TTopazXType;
    FTypeData: TTopazXObjectTypData;
  public
    constructor Create(AObject: TTopazXObject); override;

    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;

    function IsValid: Boolean;

    property Typ: TTopazXType read FType write FType;
    property TypeData: TTopazXObjectTypData read FTypeData write FTypeData;
  end;

  { TTopazXTypeAuto }

  TTopazXTypeAuto = class(TTopazXType)
  public
    constructor Create; override;

    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    function CopyData(AObject: TTopazXObject): Pointer; override;
    procedure Assign(AFrom: Pointer; ATo, APrev: TTopazXObject); override;
    function GetExternalPointer(AObject: TTopazXObject; out AFree: Boolean
      ): Pointer; override;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray): UnicodeString; override;
    function Name: TTopazSourceString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function TypeSize: SizeInt; override;
    function Cast(AObject: TTopazXObject; AType: TTopazXType; out
      ACasted: TTopazXObject): Boolean; override;
    function ObjectHash(AObject: TTopazXObject): UInt64; override;
    function Compare(AThisTyped, AAnother: TTopazXObject): TValueRelationship;
      override;
    function GetMember(ABase: TTopazXObject; const ANameHash: UInt32
      ): TTopazXObject; override;
  end;

  { TTopazXTypeAtomReference }

  TTopazXTypeAtomReference = class(TTopazXType)
  public
    constructor Create; override;

    procedure Assign(AFrom: Pointer; ATo, APrev: TTopazXObject); override;
    function Name: TTopazSourceString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function TypeSize: SizeInt; override;
    function Cast(AObject: TTopazXObject; AType: TTopazXType; out ACasted:
      TTopazXObject): Boolean; override;
    function WithoutRef(AObject: TTopazXObject): TTopazXType; override;
  end;

  { TTopazXTypeModule }

  TTopazXTypeModule = class(TTopazXType)
  private
    class var FGlobal: TTopazXTypeModule;
  public
    constructor Create; override;

    function CreateModuleObject(AModule: TTopazXModule): TTopazXObject;

    procedure Assign(AFrom: Pointer; ATo, APrev: TTopazXObject); override;
    function GetExternalPointer(AObject: TTopazXObject; out AFree: Boolean
      ): Pointer; override;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray): UnicodeString; override;
    function Name: TTopazSourceString; override;
    function TypeSize: SizeInt; override;
    function GetMember(ABase: TTopazXObject; const ANameHash: UInt32): TTopazXObject; override;

    class property Global: TTopazXTypeModule read FGlobal;
  end;

  TTopazXTypeNaturalSize = (tnsTiny, tnsSmall, tnsNormal, tnsLong);
  TTopazXTypeIntegerSize = TTopazXTypeNaturalSize;

  { TTopazXTypeNatural }

  TTopazXTypeNatural = class(TTopazXType)
  public type
    TPtrType = packed record
      case TTopazXTypeNaturalSize of
        tnsTiny: (ptrT: ^Byte);
        tnsSmall: (ptrS: ^Word);
        tnsNormal: (ptrN: ^LongWord);
        tnsLong: (ptrL: ^QWord);
    end;
  private
    FSize: TTopazXTypeNaturalSize;
  public
    constructor Create(const ASize: TTopazXTypeNaturalSize); reintroduce;

    function CreateObjectTiny(const AValue: Byte; AIsLiteral: Boolean = false): TTopazXObject;
    function CreateObjectSmall(const AValue: Word; AIsLiteral: Boolean = false): TTopazXObject;
    function CreateObjectNormal(const AValue: LongWord; AIsLiteral: Boolean = false): TTopazXObject;
    function CreateObjectLong(const AValue: QWord; AIsLiteral: Boolean = false): TTopazXObject;

    procedure UpdateValueTiny(AObject: TTopazXObject; const AValue: Byte); inline;
    procedure UpdateValueSmall(AObject: TTopazXObject; const AValue: Word); inline;
    procedure UpdateValueNormal(AObject: TTopazXObject; const AValue: LongWord); inline;
    procedure UpdateValueLong(AObject: TTopazXObject; const AValue: QWord); inline;

    function AsLongNatural(AObject: TTopazXObject): QWord; inline;

    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    function CopyData(AObject: TTopazXObject): Pointer; override;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray): UnicodeString; override;
    function Name: TTopazSourceString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function TypeSize: SizeInt; override;
    function Cast(AObject: TTopazXObject; AType: TTopazXType; out
      ACasted: TTopazXObject): Boolean; override;
    function Compare(AThisTyped, AAnother: TTopazXObject): TValueRelationship; override;

    property Size: TTopazXTypeNaturalSize read FSize;
  end;

  { TTopazXTypeInteger }

  TTopazXTypeInteger = class(TTopazXType)
  public type
    TPtrType = packed record
      case TTopazXTypeIntegerSize of
        tnsTiny: (ptrT: ^ShortInt);
        tnsSmall: (ptrS: ^SmallInt);
        tnsNormal: (ptrN: ^LongInt);
        tnsLong: (ptrL: ^Int64);
    end;
  private
    FSize: TTopazXTypeIntegerSize;
  public
    constructor Create(const ASize: TTopazXTypeIntegerSize); reintroduce;

    function CreateObjectTiny(const AValue: ShortInt; AIsLiteral: Boolean = false): TTopazXObject;
    function CreateObjectSmall(const AValue: SmallInt; AIsLiteral: Boolean = false): TTopazXObject;
    function CreateObjectNormal(const AValue: LongInt; AIsLiteral: Boolean = false): TTopazXObject;
    function CreateObjectLong(const AValue: Int64; AIsLiteral: Boolean = false): TTopazXObject;

    procedure UpdateValueTiny(AObject: TTopazXObject; const AValue: ShortInt); inline;
    procedure UpdateValueSmall(AObject: TTopazXObject; const AValue: SmallInt); inline;
    procedure UpdateValueNormal(AObject: TTopazXObject; const AValue: LongInt); inline;
    procedure UpdateValueLong(AObject: TTopazXObject; const AValue: Int64); inline;

    function AsLongInteger(AObject: TTopazXObject): Int64; inline;

    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    function CopyData(AObject: TTopazXObject): Pointer; override;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray): UnicodeString; override;
    function Name: TTopazSourceString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function TypeSize: SizeInt; override;
    function Cast(AObject: TTopazXObject; AType: TTopazXType; out
      ACasted: TTopazXObject): Boolean; override;
    function Compare(AThisTyped, AAnother: TTopazXObject): TValueRelationship; override;

    property Size: TTopazXTypeIntegerSize read FSize;
  end;

  TTopazXTypeFloatSize = (tfsSingle, tfsDouble, tfsCurrency);

  { TTopazXTypeFloat }

  TTopazXTypeFloat = class(TTopazXType)
  public type
    TPtrType = packed record
      case TTopazXTypeNaturalSize of
        tfsSingle: (ptrS: ^Single);
        tfsDouble: (ptrD: ^Double);
        tfsCurrency: (ptrC: ^Currency);
    end;
  private
    FSize: TTopazXTypeFloatSize;
  public
    constructor Create(const ASize: TTopazXTypeFloatSize); reintroduce;

    function CreateObjectSingle(const AValue: Single; AIsLiteral: Boolean = false): TTopazXObject;
    function CreateObjectDouble(const AValue: Double; AIsLiteral: Boolean = false): TTopazXObject;
    function CreateObjectCurrency(const AValue: Currency; AIsLiteral: Boolean = false): TTopazXObject;

    procedure UpdateValueSingle(AObject: TTopazXObject; const AValue: Single); inline;
    procedure UpdateValueDouble(AObject: TTopazXObject; const AValue: Double); inline;
    procedure UpdateValueCurrency(AObject: TTopazXObject; const AValue: Currency); inline;

    function AsDouble(AObject: TTopazXObject): Double; inline;

    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    function CopyData(AObject: TTopazXObject): Pointer; override;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray): UnicodeString; override;
    function Name: TTopazSourceString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function TypeSize: SizeInt; override;
    function Cast(AObject: TTopazXObject; AType: TTopazXType; out
      ACasted: TTopazXObject): Boolean; override;
    function Compare(AThisTyped, AAnother: TTopazXObject): TValueRelationship; override;

    property Size: TTopazXTypeFloatSize read FSize;
  end;

  { TTopazXTypeBoolean }

  TTopazXTypeBoolean = class(TTopazXType)
  public
    constructor Create; override;

    function CreateObject(const AValue: Boolean; AIsLiteral: Boolean = false): TTopazXObject;

    procedure UpdateValue(AObject: TTopazXObject; const AValue: Boolean); inline;

    function AsBoolean(AObject: TTopazXObject): Boolean; inline;

    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    function CopyData(AObject: TTopazXObject): Pointer; override;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray): UnicodeString; override;
    function Name: TTopazSourceString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function TypeSize: SizeInt; override;
    function Cast(AObject: TTopazXObject; AType: TTopazXType; out
      ACasted: TTopazXObject): Boolean; override;
    function Compare(AThisTyped, AAnother: TTopazXObject): TValueRelationship; override;
  end;

  { TTopazXTypeChar }

  TTopazXTypeChar = class(TTopazXType)
  public type
    TPtrType = packed record
      case Boolean of
        false: (ptrC: ^Char);
        true: (ptrW: ^WideChar);
    end;
  private
    FWide: Boolean;
  public
    constructor Create(const AWide: Boolean); reintroduce;

    function CreateObjectChar(const AValue: Char; AIsLiteral: Boolean = false): TTopazXObject;
    function CreateObjectWideChar(const AValue: WideChar; AIsLiteral: Boolean = false): TTopazXObject;

    procedure UpdateValueChar(AObject: TTopazXObject; const AValue: Char); inline;
    procedure UpdateValueWideChar(AObject: TTopazXObject; const AValue: WideChar); inline;

    function AsChar(AObject: TTopazXObject): WideChar; inline;

    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    function CopyData(AObject: TTopazXObject): Pointer; override;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray): UnicodeString; override;
    function Name: TTopazSourceString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function TypeSize: SizeInt; override;
    function Cast(AObject: TTopazXObject; AType: TTopazXType; out
      ACasted: TTopazXObject): Boolean; override;
    function Compare(AThisTyped, AAnother: TTopazXObject): TValueRelationship; override;

    property Wide: Boolean read FWide;
  end;

  { TTopazXTypeCString }

  TTopazXTypeCString = class(TTopazXType)
  public type
    TPtrType = packed record
      case Boolean of
        false: (ptrS: PChar);
        true: (ptrW: PWideChar);
    end;
  public const
    EMPTY_PCHAR: array[0..0] of Char = #0;
    EMPTY_PWIDECHAR: array[0..0] of WideChar = #0;
  private
    FWide: Boolean;
  public
    constructor Create(const AWide: Boolean); reintroduce;

    function CreateObjectCString(const AValue: PChar; AIsLiteral: Boolean = false): TTopazXObject;
    function CreateObjectCWideString(const AValue: PWideChar; AIsLiteral: Boolean = false): TTopazXObject;

    procedure UpdateValueCString(AObject: TTopazXObject; const AValue: PChar); inline;
    procedure UpdateValueCWideString(AObject: TTopazXObject; const AValue: PWideChar); inline;

    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    function CopyData(AObject: TTopazXObject): Pointer; override;
    function GetExternalPointer(AObject: TTopazXObject; out AFree: Boolean): Pointer; override;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray): UnicodeString; override;
    function Name: TTopazSourceString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function TypeSize: SizeInt; override;
    function Cast(AObject: TTopazXObject; AType: TTopazXType; out
      ACasted: TTopazXObject): Boolean; override;
    function ObjectHash(AObject: TTopazXObject): UInt64; override;
    function Compare(AThisTyped, AAnother: TTopazXObject): TValueRelationship; override;

    property Wide: Boolean read FWide;
  end;

  TTopazXTypeStringCoding = (tscAnsi, tscWide, tscRaw, tscUnicode, tscCustom);

  { TTopazXTypeString }

  TTopazXTypeString = class(TTopazXType)
  private
    FCoding: TTopazXTypeStringCoding;
    FCustomCode: TSystemCodePage;
  public
    constructor Create(const ACoding: TTopazXTypeStringCoding; ACustomName: TTopazSourceString=''); overload;
    constructor Create(const ACustomCode: TSystemCodePage; ACustomName: TTopazSourceString); overload;

    function CreateObjectAnsi(const AValue: AnsiString; AIsLiteral: Boolean = false): TTopazXObject;
    function CreateObjectWide(const AValue: WideString; AIsLiteral: Boolean = false): TTopazXObject;
    function CreateObjectRaw(const AValue: RawByteString; AIsLiteral: Boolean = false): TTopazXObject;
    function CreateObjectUnicode(const AValue: UnicodeString; AIsLiteral: Boolean = false): TTopazXObject;
    function CreateObjectCustom(const AValue: RawByteString; AIsLiteral: Boolean = false): TTopazXObject;

    procedure UpdateValueAnsi(AObject: TTopazXObject; const AValue: AnsiString); inline;
    procedure UpdateValueWide(AObject: TTopazXObject; const AValue: WideString); inline;
    procedure UpdateValueRaw(AObject: TTopazXObject; const AValue: RawByteString); inline;
    procedure UpdateValueUnicode(AObject: TTopazXObject; const AValue: UnicodeString); inline;
    procedure UpdateValueCustom(AObject: TTopazXObject; const AValue: RawByteString); inline;

    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    function CopyData(AObject: TTopazXObject): Pointer; override;
    procedure Assign(AFrom: Pointer; ATo, APrev: TTopazXObject); override; // AFrom = Pointer To String
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray): UnicodeString; override;
    function Name: TTopazSourceString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function TypeSize: SizeInt; override;
    function Cast(AObject: TTopazXObject; AType: TTopazXType; out
      ACasted: TTopazXObject): Boolean; override;
    function ObjectHash(AObject: TTopazXObject): UInt64; override;
    function Compare(AThisTyped, AAnother: TTopazXObject): TValueRelationship; override;

    property Coding: TTopazXTypeStringCoding read FCoding;
    property CustomCode: TSystemCodePage read FCustomCode;
  end;

  { TTopazXTypeCustomRange }

  generic TTopazXTypeCustomRange<T> = class(TTopazXType)
  protected type
    PType = ^T;
  private
    FValueFrom: T;
    FValueTo: T;
  protected
    FValuesKind: TTopazObjectKind;

    procedure DoUpdateValue(AObject: TTopazXObject; const AValue: T); virtual;
  public
    constructor Create(const AFrom, ATo: T; ACustomName: TTopazSourceString = ''); reintroduce; virtual;

    function CreateObject(const AValue: T; AIsLiteral: Boolean = false): TTopazXObject;

    function CheckValue(AValue: T): T; inline;
    procedure UpdateValue(AObject: TTopazXObject; const AValue: T); inline;
    function Name: TTopazSourceString; override;
    function TypeSize: SizeInt; override;
    function CurrentKind: TTopazObjectKind; override;

    function AsValue(AObject: TTopazXObject): T; inline;

    property ValueFrom: T read FValueFrom;
    property ValueTo: T read FValueTo;
    property ValuesKind: TTopazObjectKind read FValuesKind;
  end;

  { TTopazXTypeCustomSimpleRange }

  generic TTopazXTypeCustomSimpleRange<T> = class(specialize TTopazXTypeCustomRange<T>)
  protected
    procedure DoUpdateValue(AObject: TTopazXObject; const AValue: T); override;
  public
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function CopyData(AObject: TTopazXObject): Pointer; override;
  end;

  { TTopazXTypeIntegerRange }

  TTopazXTypeIntegerRange = class(specialize TTopazXTypeCustomSimpleRange<Int64>)
  public
    constructor Create(const AFrom, ATo: Int64; ACustomName: TTopazSourceString=''); override;

    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    function Name: TTopazSourceString; override;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray): UnicodeString; override;
    function Cast(AObject: TTopazXObject; AType: TTopazXType; out
      ACasted: TTopazXObject): Boolean; override;
    function Compare(AThisTyped, AAnother: TTopazXObject): TValueRelationship; override;
  end;

  { TTopazXTypeFloatRange }

  TTopazXTypeFloatRange = class(specialize TTopazXTypeCustomSimpleRange<Double>)
  public
    constructor Create(const AFrom, ATo: Double; ACustomName: TTopazSourceString=''); override;

    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    function Name: TTopazSourceString; override;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray): UnicodeString; override;
    function Cast(AObject: TTopazXObject; AType: TTopazXType; out
      ACasted: TTopazXObject): Boolean; override;
    function Compare(AThisTyped, AAnother: TTopazXObject): TValueRelationship; override;
  end;

  { TTopazXTypeCharRange }

  TTopazXTypeCharRange = class(specialize TTopazXTypeCustomSimpleRange<WideChar>)
  public
    constructor Create(const AFrom, ATo: WideChar; ACustomName: TTopazSourceString=''); override;

    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    function Name: TTopazSourceString; override;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray): UnicodeString; override;
    function Cast(AObject: TTopazXObject; AType: TTopazXType; out
      ACasted: TTopazXObject): Boolean; override;
    function Compare(AThisTyped, AAnother: TTopazXObject): TValueRelationship; override;
  end;

  { TTopazXTypeStringRange }

  TTopazXTypeStringRange = class(specialize TTopazXTypeCustomRange<UnicodeString>)
  protected
    procedure DoUpdateValue(AObject: TTopazXObject; const AValue: UnicodeString); override;
  public
    constructor Create(const AFrom, ATo: UnicodeString; ACustomName: TTopazSourceString=''); override;

    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    function Name: TTopazSourceString; override;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray): UnicodeString; override;
    function CopyData(AObject: TTopazXObject): Pointer; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function Cast(AObject: TTopazXObject; AType: TTopazXType; out
      ACasted: TTopazXObject): Boolean; override;
    function ObjectHash(AObject: TTopazXObject): UInt64; override;
    function Compare(AThisTyped, AAnother: TTopazXObject): TValueRelationship; override;
  end;

  { TTopazXTypeEnumElement }

  TTopazXTypeEnumElement = packed record
  public
    NameHash: UInt32;
    Value: Int64;
  public
    constructor Create(const AValue: Int64; const ANameHash: UInt32 = 0);
    class operator = (A, B: TTopazXTypeEnumElement): Boolean;
    function IsSmaller(A: TTopazXTypeEnumElement; const AParams: array of Pointer): Boolean;
  end;

  { TTopazXTypeEnumElements }

  TTopazXTypeEnumElements = class(specialize TTopazList<TTopazXTypeEnumElement>)
  private
    FHashCache: UInt64;

    function CompareElements(const A, B: TTopazXTypeEnumElement): TValueSign;
  public
    procedure Add(const AItem: TTopazXTypeEnumElement); override;
    function FindByValue(const AValue: Int64; out ANameHash: UInt32): Boolean;
    function FindByName(const ANameHash: UInt32; out AValue: Int64): Boolean;

    property HashCache: UInt64 read FHashCache;
  end;

  { TTopazXTypeEnum }

  TTopazXTypeEnum = class(TTopazXType)
  private
    FElements: TTopazXTypeEnumElements;
  public
    constructor Create(const AName: TTopazSourceString); reintroduce;
    destructor Destroy; override;

    function CreateObject(const AValue: Int64; AIsLiteral: Boolean = false): TTopazXObject;

    function CheckValue(AValue: Int64): Int64; inline;
    procedure UpdateValue(AObject: TTopazXObject; AValue: Int64); inline;

    function AsValue(AObject: TTopazXObject): Int64; inline;

    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    function CopyData(AObject: TTopazXObject): Pointer; override;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray): UnicodeString; override;
    function Name: TTopazSourceString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function TypeSize: SizeInt; override;
    function Cast(AObject: TTopazXObject; AType: TTopazXType; out
      ACasted: TTopazXObject): Boolean; override;
    function ObjectHash(AObject: TTopazXObject): UInt64; override;
    function Compare(AThisTyped, AAnother: TTopazXObject): TValueRelationship; override;
    function CurrentKind: TTopazObjectKind; override;

    property Elements: TTopazXTypeEnumElements read FElements;
  end;

  { TTopazXTypeArrayData }

  TTopazXTypeArrayData = class(TTopazXObjectTypData)
  private
    FArray: array of TTopazXObject;

    function GetElement(AID: SizeInt): TTopazXObject;
    function GetSize: SizeInt;
    procedure SetElement(AID: SizeInt; const AValue: TTopazXObject);
  public
    constructor Create(AObject: TTopazXObject); override;
    destructor Destroy; override;

    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
    function ExternalPointer: Pointer;

    procedure Add(AObject: TTopazXObject);
    procedure Insert(AID: SizeInt; AObject: TTopazXObject);
    procedure Remove(AID: SizeInt);
    procedure Delete(AFrom, ATo: SizeInt);
    procedure Resize(ASize: SizeInt);
    procedure Clear; inline;

    function AsString(var ASeen: TTopazXObjectArray): UnicodeString;

    property Size: SizeInt read GetSize;
    property Element[AID: SizeInt]: TTopazXObject read GetElement write SetElement; default;
  end;

  { TTopazXTypeArray }

  TTopazXTypeArray = class(TTopazXType)
  private
    FArrayType: TTopazXType;
    FGetter: TTopazXFunctionOverload;
    FSetter: TTopazXFunctionOverload;
  public
    constructor Create(AArrayType: TTopazXType); reintroduce;
    destructor Destroy; override;

    procedure Setup; override;

    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray): UnicodeString; override;
    function Name: TTopazSourceString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function GetExternalPointer(AObject: TTopazXObject; out AFree: Boolean): Pointer; override;
    function TypeSize: SizeInt; override;
    function Cast(AObject: TTopazXObject; AType: TTopazXType; out
      ACasted: TTopazXObject): Boolean; override;
    function ObjectHash(AObject: TTopazXObject): UInt64; override;
    function GetPropertyIndexer(AGetter: Boolean): TTopazXFunctionOverload;
      override;

    procedure SetObjectItems(AObject: TTopazXObject; AItems: TTopazXObjectArray);

    property ArrayType: TTopazXType read FArrayType;
  end;

  { TTopazXTypeMapDataEntry }

  TTopazXTypeMapDataEntry = packed record
  public
    Key, Value: TTopazXObject;
    Distance: SizeInt;
  public
    procedure Connect; inline;
    procedure Disconnect; inline;
  end;

  TTopazXTypeMapDataEntries = array of TTopazXTypeMapDataEntry;

  { TTopazXTypeMapData }

  TTopazXTypeMapData = class(TTopazXObjectTypData)
  private
    FCapacity: SizeInt;
    FLength: SizeInt;
    FEntries: TTopazXTypeMapDataEntries;

    function GetIndex(AObject: TTopazXObject): SizeInt; inline;
    function GetElement(const AKey: TTopazXObject): TTopazXObject;
    procedure SetElement(const AKey: TTopazXObject; AValue: TTopazXObject);
  public
    constructor Create(AObject: TTopazXObject); override;
    destructor Destroy; override;

    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;

    procedure Clear;
    procedure Resize; inline;
    procedure Remove(AKey: TTopazXObject);

    function AsString(var ASeen: TTopazXObjectArray): UnicodeString;

    property Element[const AKey: TTopazXObject]: TTopazXObject read GetElement write SetElement; default;
    property Length: SizeInt read FLength;
    property Size: SizeInt read FLength;
  end;

  { TTopazXTypeMap }

  TTopazXTypeMap = class(TTopazXType)
  private
    FKeyType: TTopazXType;
    FValueType: TTopazXType;
    FGetter: TTopazXFunctionOverload;
    FSetter: TTopazXFunctionOverload;
  public
    constructor Create(AKeyType, AValueType: TTopazXType); reintroduce;
    destructor Destroy; override;

    procedure Setup; override;

    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray): UnicodeString; override;
    function Name: TTopazSourceString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function GetExternalPointer(AObject: TTopazXObject; out AFree: Boolean): Pointer; override;
    function TypeSize: SizeInt; override;
    function ObjectHash(AObject: TTopazXObject): UInt64; override;
    function GetPropertyIndexer(AGetter: Boolean): TTopazXFunctionOverload;
      override;

    procedure SetObjectItems(AObject: TTopazXObject; AItems: TTopazXObjectArray);

    property KeyType: TTopazXType read FKeyType;
    property ValueType: TTopazXType read FValueType;
  end;

  { TTopazXTypePointer }

  TTopazXTypePointer = class(TTopazXType)
  public
    constructor Create; override;

    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    function CopyData(AObject: TTopazXObject): Pointer; override;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray): UnicodeString; override;
    function Name: TTopazSourceString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function TypeSize: SizeInt; override;
  end;

  { TTopazXTypeDelegateParam }

  TTopazXTypeDelegateParam = packed record
  public
    Name: UInt32;
    XType: TTopazXType;
  public
    constructor Create(AName: UInt32; AType: TTopazXType);
    class operator =(a, b: TTopazXTypeDelegateParam): Boolean; inline;
  end;

  { TTopazXTypeDelegateParams }

  TTopazXTypeDelegateParams = class(specialize TTopazList<TTopazXTypeDelegateParam>)
  public
    function CompatibileWith(AParams: TTopazXTypeDelegateParams): Boolean;
    function StartCode: TTopazXRuntimeCode;
  end;

  { TTopazXTypeDelegate }

  TTopazXTypeDelegate = class(TTopazXType)
  private
    FParams: TTopazXTypeDelegateParams;
    FReturns: TTopazXType;
  public
    constructor Create; override;
    destructor Destroy; override;

    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    function CopyData(AObject: TTopazXObject): Pointer; override;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray): UnicodeString; override;
    function Name: TTopazSourceString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function TypeSize: SizeInt; override;

    property Params: TTopazXTypeDelegateParams read FParams;
    property Returns: TTopazXType read FReturns write FReturns;
  end;

  PTopazXTypeRecordField = ^TTopazXTypeRecordField;

  { TTopazXTypeRecordField }

  TTopazXTypeRecordField = packed record
  public
    NameHash: UInt32;
    Offset: SizeUInt;
  public
    constructor Create(ANameHash: UInt32; AType: TTopazXType; ASize: SizeInt = 1);
    constructor Create(ANameHash: UInt32; AFields: array of TTopazXTypeRecordField);

    procedure Finalize;
    function FullSize: SizeInt;
  public
    case IsAnonymous: Boolean of
      False: (XType: TTopazXType; Size: SizeInt);
      True: (Fields: PTopazXTypeRecordField);
  end;

  TTopazXTypeRecordFieldList = array of TTopazXTypeRecordField;

  { TTopazXTypeRecord }

  TTopazXTypeRecord = class(TTopazXType)
  private
    FFields: TTopazXTypeRecordFieldList;
  public
    constructor Create(AName: UnicodeString; AIsUnion: Boolean); reintroduce;
    destructor Destroy; override;

    function IsUnion: Boolean;
    procedure AddField(AField: TTopazXTypeRecordField);

    function CopyData(AObject: TTopazXObject): Pointer; override;
    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray):
      UnicodeString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function TypeSize: SizeInt; override;

    property Fields: TTopazXTypeRecordFieldList read FFields;
  end;

  TTopazXFunctionPrototypes = class;

  { TTopazXTypeInterface }

  TTopazXTypeInterface = class(TTopazXType)
  private
    FMethodPrototypes: TTopazMethodTable;
    FParent: TTopazXTypeInterface;
    FIID: TGUID;
  public
    constructor Create(AIID: TGUID; AParent: TTopazXTypeInterface = nil); reintroduce;
    destructor Destroy; override;

    procedure AddMethodProrotype(AName: UnicodeString; AProto: PTopazFunctionPrototype);

    property Parent: TTopazXTypeInterface read FParent;
    property IID: TGUID read FIID;
    property MethodPrototypes: TTopazMethodTable read FMethodPrototypes;
  end;

  { TTopazXTypeClass }

  TTopazXTypeClass = class(TTopazXType)
  private
    FVMT: TTopazVMT;

    function GetVMT: PTopazVMT;
  public
    constructor Create(constref AVMT: TTopazVMT); reintroduce;

    property VMT: PTopazVMT read GetVMT;
  end;

  { TTopazXTypeMetaClass }

  TTopazXTypeMetaClass = class(TTopazXType)
  private
    FOfClass: TTopazXTypeClass;
  public
    constructor Create(const AOfClass: TTopazXTypeClass); reintroduce;

    property OfClass: TTopazXTypeClass read FOfClass;
  end;

  { TTopazXObject }

  TTopazXObject = class(TTopazXManagedObject)
  private
    function GetTargetType: TTopazXType;
    function GetTypData: TTopazXObjectTypData;
    procedure SetTypData(AValue: TTopazXObjectTypData);
  protected
    FData: Pointer;
    FTyp: TTopazXType;
    FTypData: TTopazXObjectTypData;
  public
    constructor Create(ATyp: TTopazXType; AIsLiteral: Boolean = false);
    destructor Destroy; override;

    function CopyData: Pointer; inline;
    function CopyTypData(AObject: TTopazXObject): TTopazXObjectTypData; inline;
    procedure Assign(AFrom: Pointer; AType: TTopazXType); // only literals
    function RawClone: TTopazXManagedObject; override;
    function Clone: TTopazXObject;
    function AsString(var ASeen: TTopazXObjectArray): UnicodeString;
    function LiteralHash: UInt32; override;
    function ObjectKind: TTopazObjectKind; override;
    function CoreObjectKind: TTopazObjectKind;

    function Compare(A: TTopazXManagedObject): TValueRelationship; override; overload;
    function Compare(A: TTopazXObject): TValueRelationship; overload;

    function PerformCast(AType: TTopazXType; out AResult: TTopazXObject): Boolean; inline;
    function PerformUnaryOperationEx(const AOperator: TTopazSourceTokenKind):
      TTopazXManagedObject; override; overload;
    function PerformBinaryOperationEx(AOther: TTopazXManagedObject; const AOperator:
      TTopazSourceTokenKind): TTopazXManagedObject; override; overload;
    procedure PerformUnaryOperation(const AOperator: TTopazSourceTokenKind;
      out AResult: TTopazXObject); overload;
    procedure PerformBinaryOperation(AOther: TTopazXObject;
      const AOperator: TTopazSourceTokenKind;
      out AResult: TTopazXObject); overload;

    property Data: Pointer read FData;
    property Typ: TTopazXType read FTyp;
    property TargetType: TTopazXType read GetTargetType;
    property TypData: TTopazXObjectTypData read GetTypData write SetTypData;
  end;

  TTopazXAnyVariableKind = (vkAny, vkVariable, vkConstant, vkFunction, vkGeneric);

  { TTopazXAnyVariable }

  TTopazXAnyVariable = class(TTopazXDetailedAtom)
  protected
    FName: TTopazSourceString;
    FKind: TTopazXAnyVariableKind;
  public
    constructor Create; override;

    function NameHash: UInt32; inline;
    function Assign(AObject: TTopazXObject): Boolean; virtual;

    property Name: TTopazSourceString read FName;
    property Kind: TTopazXAnyVariableKind read FKind;
  end;

  { TTopazXVariable }

  TTopazXVariable = class(TTopazXAnyVariable)
  private
    FTyp: TTopazXType;
    FValue: TTopazXObject;
  protected
    procedure SetValue(const AValue: TTopazXObject); virtual;
    function GetDefaultValue: TTopazXObject; virtual;
  public
    constructor Create(AName: TTopazSourceString; ATyp: TTopazXType;
      ADefaultValue: TTopazXObject = nil); reintroduce;
    destructor Destroy; override;

    function Assign(AObject: TTopazXObject): Boolean; override;

    property Typ: TTopazXType read FTyp;
    property Value: TTopazXObject read FValue write SetValue;
  end;

  { TTopazXConstant }

  TTopazXConstant = class(TTopazXVariable)
  private
    FInitialized: Boolean;
  public
    constructor Create(AName: TTopazSourceString; ATyp: TTopazXType;
      ADefaultValue: TTopazXObject=nil); reintroduce;

    function Assign(AObject: TTopazXObject): Boolean; override;

    property Initialized: Boolean read FInitialized;
  end;

  { TTopazXVarConstMap }

  TTopazXVarConstMap = class(specialize TTopazXClassIdentifiersMap<TTopazXAnyVariable>)
  public
    procedure AddVariable(AName: TTopazSourceString; ATyp: TTopazXType;
      ADefaultValue: TTopazXObject = nil); inline;
    procedure AddConstant(AName: TTopazSourceString; ATyp: TTopazXType;
      AValue: TTopazXObject); inline;
  end;

  { TTopazXRefsMap }

  TTopazXRefsMap = class(specialize TTopazXIdentifiersMap<TTopazXAnyVariable>)
  public
    procedure AddRefVar(AName: UInt32; ARef: TTopazXVariable); inline;
  end;

  { TTopazXRegisters }
  {
    R0..Rn (n = 8 by default) - Topaz objects stored in registers
    A - arguments stack (default capacity = 16)
    C - condition for checking boolean values
  }

  TTopazXRegisters = class
  public type

    { TRegisterList }

    TRegisterList = class(specialize TTopazObjectList<TTopazXObject>)
    protected
      procedure ElementFree(var AElement: TTopazXObject); override;
    public
      constructor Create; overload;
    end;

    { TArgumentsStack }

    TArgumentsStack = class(TRegisterList)
    protected
      FCurrentSize, FCapacity: SizeInt;
    public
      constructor Create; overload;

      procedure Push(AArgument: TTopazXObject);
      procedure Release(const ASize: SizeInt; var AArgs: TTopazXObjectArray);
    end;
  private
    FC: Boolean;
    FR: TRegisterList;
    FA: TArgumentsStack;

    function GetR(const AIndex: UInt32): TTopazXObject; inline;
    procedure SetR(const AIndex: UInt32; AValue: TTopazXObject); inline;
  public
    constructor Create;
    destructor Destroy; override;

    property C: Boolean read FC write FC;
    property R[const AIndex: UInt32]: TTopazXObject read GetR write SetR; default;
    property A: TArgumentsStack read FA;
  end;

  TTopazXStackFrame = class;

  TTopazXChunkState = (csInitial, csRunning, csSuspended, csFinished);

  { TTopazXChunk }

  TTopazXChunk = class
  private
    FCallerCode: TTopazXVirtualCode;
    FFrame: TTopazXStackFrame;
    FRefs: TTopazXRefsMap;
    FRegisters: TTopazXRegisters;
    FRuntimeCode: TTopazXRuntimeCode;
    FRuntimePos: TTopazSourceSize;
    FSourcePos: TTopazSourcePosition;
    FState: TTopazXChunkState;
    FVariables: TTopazXVarConstMap;
  public
    constructor Create;
    destructor Destroy; override;

    property State: TTopazXChunkState read FState write FState;
    property SourcePos: TTopazSourcePosition read FSourcePos write FSourcePos;
    property RuntimeCode: TTopazXRuntimeCode read FRuntimeCode write FRuntimeCode;
    property RuntimePos: TTopazSourceSize read FRuntimePos write FRuntimePos;
    property Variables: TTopazXVarConstMap read FVariables;
    property Refs: TTopazXRefsMap read FRefs;
    property Registers: TTopazXRegisters read FRegisters;
    property Frame: TTopazXStackFrame read FFrame write FFrame;
    property CallerCode: TTopazXVirtualCode read FCallerCode write FCallerCode;
  end;

  { TTopazXFunctionPrototypes }

  TTopazXFunctionPrototypes = class(specialize TTopazList<TTopazFunctionPrototype>);

  TTopazXFunctionOverloadCompability = (focNo, focPartial, focExact);
  TTopazXFunctionOverloadCodePtr = function (AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;

  { TTopazXFunctionOverload }

  TTopazXFunctionOverload = class(TTopazXDetailedAtom)
  private
    FPrototype: TTopazFunctionPrototype;
  public
    constructor Create; override;
    destructor Destroy; override;

    function CheckCompatibilityWith(AArguments: TTopazXObjectArray): TTopazXFunctionOverloadCompability;

    property Prototype: TTopazFunctionPrototype read FPrototype write FPrototype;
  end;

  { TTopazXFunctionDefaultOverload }

  TTopazXFunctionDefaultOverload = class(TTopazXFunctionOverload)
  private
    FRuntimeCode: TTopazXRuntimeCode;
  public
    constructor Create(ACode: TTopazXRuntimeCode); reintroduce;

    property RuntimeCode: TTopazXRuntimeCode read FRuntimeCode;
  end;

  { TTopazXFunctionInbuiltOverload }

  TTopazXFunctionInbuiltOverload = class(TTopazXFunctionOverload)
  private
    FName: TTopazSourceString;
    FCodePtr: TTopazXFunctionOverloadCodePtr;
  public
    constructor Create(ACodePtr: TTopazXFunctionOverloadCodePtr;
      AName: TTopazSourceString = 'INBUILT FUNCTION'); reintroduce;

    property CodePtr: TTopazXFunctionOverloadCodePtr read FCodePtr;
    property Name: TTopazSourceString read FName write FName;
  end;

  { TTopazXFunctionExternalOverload }

  TTopazXFunctionExternalOverload = class(TTopazXFunctionOverload)
  private
    FCallingConvention: Byte;
    FDelayed: Boolean;
    FLibName: TTopazSourceString;
    FFuncName: TTopazSourceString;
    FFuncHandle: Pointer;

    function GetExtHandle: Pointer;
    procedure UpdateExtHandle;
  public
    constructor Create(AFunc, ALib: TTopazSourceString; ADelayed: Boolean;
      ACC: Byte = 0); reintroduce;

    property FuncName: TTopazSourceString read FFuncName;
    property LibName: TTopazSourceString read FLibName;
    property Delayed: Boolean read FDelayed;
    property CallingConvention: Byte read FCallingConvention;
    property ExtHandle: Pointer read GetExtHandle;
  end;

  { TTopazXFunctionGeneratorOverload }

  TTopazXFunctionGeneratorOverload = class(TTopazXFunctionOverload)

  end;

  { TTopazXFunctionOverloads }

  TTopazXFunctionOverloads = class(specialize TTopazObjectList<TTopazXFunctionOverload>)
  private
    function IsOverloadSmaller(const A, B: TTopazXFunctionOverload; const AParams: array of Pointer): Boolean;
  public
    procedure UpdateOrder;
    function Get(AHash: UInt64): TTopazXFunctionOverload; overload;
    function Get(AArguments: TTopazXObjectArray): TTopazXFunctionOverload; overload;
  end;

  { TTopazXFunction }

  TTopazXFunction = class(TTopazXAnyVariable)
  private
    FOverloads: TTopazXFunctionOverloads;
  public
    constructor Create(AName: TTopazSourceString); reintroduce;
    destructor Destroy; override;

    property Overloads: TTopazXFunctionOverloads read FOverloads;
  end;

  { TTopazXStackFrame }

  TTopazXStackFrame = class
  private
    FChunk: TTopazXChunk;
    FParent: TTopazXStackFrame;
    FVM: TTopazXVirtualMachine;
  public
    constructor Create(AVM: TTopazXVirtualMachine; AParent: TTopazXStackFrame;
      AChunk: TTopazXChunk);
    constructor Create(AVM: TTopazXVirtualMachine; AParent: TTopazXStackFrame);
    destructor Destroy; override;

    property VM: TTopazXVirtualMachine read FVM;
    property Parent: TTopazXStackFrame read FParent;
    property Chunk: TTopazXChunk read FChunk;
  end;

  TTopazXStackFrames = class(specialize TTopazObjectList<TTopazXStackFrame>);

  { TTopazXModule }

  TTopazXModule = class
  private
    FAliasHash: UInt32;
    FFrames: TTopazXStackFrames;
    FID: SizeInt;
    FLocation: TTopazSourceString;
    FModuleObject: TTopazXObject;
    FTypes: TTopazXTypes;
    FVM: TTopazXVirtualMachine;
  public
    constructor Create(AVM: TTopazXVirtualMachine; ALocation, AAliasName: TTopazSourceString);
    destructor Destroy; override;

    procedure ResetFrames;

    procedure AddType(AType: TTopazXType);
    procedure AddVariable(AVariable: TTopazXAnyVariable);

    property ID: SizeInt read FID;
    property VM: TTopazXVirtualMachine read FVM;
    property Frames: TTopazXStackFrames read FFrames;
    property Location: TTopazSourceString read FLocation;
    property AliasHash: UInt32 read FAliasHash;
    property Types: TTopazXTypes read FTypes;
    property ModuleObject: TTopazXObject read FModuleObject;
  end;

  TTopazXModules = class(specialize TTopazXClassIdentifiersMap<TTopazXModule>);

  TTopazXNamespaces = class;

  { TTopazXNamespace }

  TTopazXNamespace = class
  private
    FModule: TTopazXModule;
    FNameHash: UInt32;
    FNamespaces: TTopazXNamespaces;
  public
    constructor Create(ANameHash: UInt32; AModule: TTopazXModule = nil);
    destructor Destroy; override;

    property NameHash: UInt32 read FNameHash;
    property Module: TTopazXModule read FModule write FModule;
    property Namespaces: TTopazXNamespaces read FNamespaces;
  end;

  TTopazXNamespaces = class(specialize TTopazXClassIdentifiersMap<TTopazXNamespace>);

  TTopazXVirtualMachineVerbosity = (vmvSilent, vmvModerate, vmvLoud);

  TTopazXVirtualMachineWarning = procedure(AKind: TTopazWarningCode;
    AFileName, AMsg: UnicodeString; APos: TTopazSourcePosition);
  TTopazXVirtualMachineByteCodeEmitted = procedure(AByteCode: TTopazXRuntimeCode;
    var ARun: Boolean);
  TTopazXVirtualMachineBreakpoint = procedure(const AVirtualCode: TTopazXVirtualCode;
    AChunk: TTopazXChunk);

  { TTopazXVirtualMachine }

  TTopazXVirtualMachine = class(TTopazVirtualMachineBase)
  private
    FGC: TTopazXGarbageCollector;
    FGlobalTypes: TTopazXTypes;
    FGlobalVarConst: TTopazXVarConstMap;
    FLastError: TTopazExceptionInfo;
    FModules: TTopazXModules;
    FNamespaces: TTopazXNamespaces;
    FOnBreakpoint: TTopazXVirtualMachineBreakpoint;
    FOnByteCodeEmitted: TTopazXVirtualMachineByteCodeEmitted;
    FOnWarning: TTopazXVirtualMachineWarning;
    FPackages: TTopazInternalPackageManager;
    FPreprocessor: TTopazSourceLexerData;
    FCS: TCriticalSection;
    FVerbosity: TTopazXVirtualMachineVerbosity;
  protected
    procedure InitSystem; inline;
    procedure InitGlobals; inline;
    procedure InitLiterals; //inline;

    procedure RunByteCode(ACode: TTopazXRuntimeCode; const AFileName: TTopazSourceString;
      const ASource: TTopazSourceString; AEmitter: TObject);
    procedure ReportHints(ATypes: TTopazHintDirectiveKinds; AElement, AFileName: TTopazSourceString;
      constref AMsgs: TTopazHintDirectives; APos: TTopazSourcePosition);
    procedure ReportHint(AType: TTopazHintDirectiveKind;
      AElement, AFileName, AMsg: TTopazSourceString; APos: TTopazSourcePosition);
  public
    constructor Create; override;
    destructor Destroy; override;

    function Run(const AFileName, ACode: TTopazSourceString): Boolean;
    function RunFromFile(const AFileName: TTopazSourceString): Boolean;

    procedure AddGlobalType(AType: TTopazXType);
    procedure AddGlobalVariable(AVarConst: TTopazXAnyVariable);
    function AddAliasType(AName: UnicodeString; ATypeID: UInt32;
      AModuleID: UInt32 = 0): Boolean; override;
    function AddArrayType(AName: UnicodeString; ATypeID: UInt32;
      AModuleID: UInt32 = 0): Boolean; override;
    function AddMapType(AName: UnicodeString; AKeysID, AValuesID: UInt32;
      AModuleID: UInt32 = 0): Boolean; override;

    function HasGlobalType(AID: UInt32): Boolean; override;
    function HasType(AModuleID, ATypeID: UInt32): Boolean; override;
    function GetGlobalType(AID: UInt32): Pointer; override;
    function GetType(AModuleID, AID: UInt32): Pointer; override;
    function GetTypeKind(APtr: Pointer): Byte; override;
    function GetLiteralEx(AValue: Pointer): Pointer; override;
    function GetPreprocessorEx: Pointer; override;
    function GetObjectDataPtr(AObject: Pointer): Pointer; override;

    function CreateObjectUnicode(AText: UnicodeString): Pointer; override;
    function CreateObjectChar(AChar: Char): Pointer; override;
    function CreateObjectWideChar(AChar: WideChar): Pointer; override;
    function CreateObjectInteger(ANumber: LongInt): Pointer; override;
    function CreateObjectLongInteger(ANumber: Int64): Pointer; override;
    function CreateObjectLongNatural(ANumber: QWord): Pointer; override;
    function CreateObjectFloat(ANumber: Double): Pointer; override;
    function CreateObjectBoolean(AValue: Boolean): Pointer; override;

    function BasicTypeByKind(AKind: TTopazObjectKind): TTopazXType; inline;
    procedure SendWarning(AKind: TTopazWarningCode; AFileName, AMsg: UnicodeString;
      APos: TTopazSourcePosition);

    property GlobalVarConst: TTopazXVarConstMap read FGlobalVarConst;
    property GlobalTypes: TTopazXTypes read FGlobalTypes;
    property Modules: TTopazXModules read FModules;
    property Namespaces: TTopazXNamespaces read FNamespaces;
    property Preprocessor: TTopazSourceLexerData read FPreprocessor;
    property LastError: TTopazExceptionInfo read FLastError;
    property Verbosity: TTopazXVirtualMachineVerbosity read FVerbosity write FVerbosity;
    property Packages: TTopazInternalPackageManager read FPackages;
    property GC: TTopazXGarbageCollector read FGC;
    property OnWarning: TTopazXVirtualMachineWarning read FOnWarning write FOnWarning;
    property OnByteCodeEmitted: TTopazXVirtualMachineByteCodeEmitted read FOnByteCodeEmitted write FOnByteCodeEmitted;
    property OnBreakpoint: TTopazXVirtualMachineBreakpoint read FOnBreakpoint write FOnBreakpoint;
    end;

const
  SOURCE_FILE_READ_ERROR = '!SourceFile';
  E_INVALIDARG = HRESULT($80070057);

implementation

uses Topaz.NativesAPI, Topaz.ByteCode.Natives, Topaz.ByteCode.Emitter,
  Topaz.ByteCode.Operators, Topaz.Externals.Libraries, Topaz.Externals.Calls;

var
  DefaultAutoType: TTopazXType = nil;

function AddRefProc(this: Pointer): LongInt; {$IFNDEF WINDOWS}cdecl{$ELSE}stdcall{$ENDIF};
var
  xobj: TTopazXManagedObject absolute this;
begin
  if not Assigned(this) then
    exit;

  xobj.Connect;
  Result := xobj.Connections;
end;

function ReleaseProc(this: Pointer): LongInt; {$IFNDEF WINDOWS}cdecl{$ELSE}stdcall{$ENDIF};
var
  xobj: TTopazXManagedObject absolute this;
begin
  if not Assigned(this) then
    exit;

  Result := Max(0, xobj.Connections - 1);
  xobj.Disconnect;
end;

function QueryInterfaceProc(this: Pointer; {$IFDEF FPC_HAS_CONSTREF}constref{$ELSE}const{$ENDIF} iid: TGuid; out obj): LongInt;{$IFNDEF WINDOWS}cdecl{$ELSE}stdcall{$ENDIF};
var
  xobj: TTopazXManagedObject absolute this;
begin
  Pointer(obj) := nil;

  if not Assigned(this) then
    Result := LongInt(E_INVALIDARG)
  else if not xobj.Supports(iid) then
    Result := LongInt(E_NOINTERFACE)
  else begin
    Result := S_OK;
    Pointer(obj) := this;
    AddRefProc(this);
  end;
end;

function IsObjectSeen(AObject: TTopazXObject; ASeen: TTopazXObjectArray): Boolean;
var
  i: SizeInt;
begin
  Result := False;

  for i := Low(ASeen) to High(ASeen) do
    if ASeen[i] = AObject then
      exit(True);
end;

{ TTopazXAtom }

constructor TTopazXAtom.Create;
begin
  inherited Create;

  FDocComment := '';
end;

{ TTopazXDetailedAtom }

constructor TTopazXDetailedAtom.Create;
begin
  inherited Create;

  FHintDirectives := DefTopazHintDirectives;
  FHintDirectivesKinds := [];
  FAttributes := nil;
end;

destructor TTopazXDetailedAtom.Destroy;
var
  i: SizeInt;
begin
  for i := Low(FAttributes) to High(FAttributes) do
    FAttributes[i].Free;

  inherited Destroy;
end;

procedure TTopazXDetailedAtom.AddAttribute(AAttributeObject: TTopazXObject);
begin
  if not Assigned(AAttributeObject) then exit;

  SetLength(FAttributes, Length(FAttributes) + 1);
  FAttributes[High(FAttributes)] := AAttributeObject;
end;

{ TTopazXObjectTypData }

constructor TTopazXObjectTypData.Create(AObject: TTopazXObject);
begin
  inherited Create;

  FHost := AObject;
end;

function TTopazXObjectTypData.Clone(ANewHost: TTopazXObject
  ): TTopazXObjectTypData;
begin
  Result := TTopazXObjectTypData.Create(ANewHost);
end;

{ TTopazXType }

procedure TTopazXType.MemberFree(var AElement: TTopazXObject);
begin
  if not Assigned(FVM) and Assigned(AElement) then
    AElement.Free;
end;

constructor TTopazXType.Create;
begin
  inherited Create;

  FKind := okNone;
  FVM := nil;
  FCustomName := '';
  FDefaultValue := nil;
  FMembers := TTopazXTypeMembers.Create(@MemberFree);
  FExtensions := TTopazXTypeExtensions.Create;
end;

destructor TTopazXType.Destroy;
begin
  if not Assigned(FVM) and Assigned(FDefaultValue) then
    FDefaultValue.Free;

  FMembers.Free;
  FExtensions.Free;

  inherited Destroy;
end;

procedure TTopazXType.Setup;
begin
  //
end;

function TTopazXType.DefaultValue: TTopazXObject;
begin
  if not Assigned(FDefaultValue) then begin
    FDefaultValue := TTopazXObject.Create(Self);
    FDefaultValue.Connect;
  end;

  if Assigned(FVM) and not FDefaultValue.IsManaged then
    FVM.GC.Add(FDefaultValue);

  Result := FDefaultValue;
end;

function TTopazXType.CompatibileWith(const AType: TTopazXType):
  TTopazXTypeCompabilityLevel;
begin
  Result := tclDifferent;
end;

procedure TTopazXType.InitializeObject(AObject: TTopazXObject);
begin
  //
end;

procedure TTopazXType.FinalizeObject(AObject: TTopazXObject);
begin
  //
end;

function TTopazXType.CopyData(AObject: TTopazXObject): Pointer;
begin
  Result := nil;
end;

procedure TTopazXType.Assign(AFrom: Pointer; ATo, APrev: TTopazXObject);
begin
  if not Assigned(ATo) then exit;

  Move(AFrom^, ATo.FData^, TypeSize);
end;

function TTopazXType.GetExternalPointer(AObject: TTopazXObject; out
  AFree: Boolean): Pointer;
begin
  Result := AObject.FData;
  AFree := false;
end;

function TTopazXType.AsString(AObject: TTopazXObject; var ASeen:
  TTopazXObjectArray): UnicodeString;
begin
  Result := '';
end;

function TTopazXType.Name: TTopazSourceString;
begin
  Result := FCustomName;
end;

function TTopazXType.NameHash: UInt32;
begin
  Result := Hash(Name);
end;

function TTopazXType.TypeSize: SizeInt;
begin
  Result := 0;
end;

function TTopazXType.Cast(AObject: TTopazXObject; AType: TTopazXType; out
  ACasted: TTopazXObject): Boolean;
begin
  Result := false;
  ACasted := nil;
end;

function TTopazXType.IsAuto: Boolean;
begin
  Result := FKind = okAuto;
end;

function TTopazXType.ObjectHash(AObject: TTopazXObject): UInt64;
begin
  Result := TopazHash(AObject.FData, TypeSize);
end;

function TTopazXType.Compare(AThisTyped, AAnother: TTopazXObject): TValueRelationship;
begin
  Result := -1;
end;

function TTopazXType.CurrentKind: TTopazObjectKind;
begin
  Result := FKind;
end;

function TTopazXType.GetMember(ABase: TTopazXObject; const ANameHash: UInt32):
  TTopazXObject;
begin
  Result := nil;
  FMembers.FindOnly(ANameHash, Result);
end;

function TTopazXType.GetPropertyIndexer(AGetter: Boolean):
  TTopazXFunctionOverload;
begin
  Result := nil;
end;

function TTopazXType.WithoutRef(AObject: TTopazXObject): TTopazXType;
begin
  Result := AObject.Typ;
end;

function TTopazXType.WithoutAlias: TTopazXType;
begin
  Result := Self;
end;

{ TTopazXTypeAlias }

constructor TTopazXTypeAlias.Create(AName: TTopazSourceString; ABaseType:
  TTopazXType);
begin
  inherited Create;

  FCustomName := TopazUpperCase(AName);
  FBaseType := ABaseType;
end;

function TTopazXTypeAlias.CompatibileWith(const AType: TTopazXType):
  TTopazXTypeCompabilityLevel;
begin
  Result := FBaseType.CompatibileWith(AType);
end;

procedure TTopazXTypeAlias.InitializeObject(AObject: TTopazXObject);
begin
  FBaseType.InitializeObject(AObject);
end;

procedure TTopazXTypeAlias.FinalizeObject(AObject: TTopazXObject);
begin
  FBaseType.FinalizeObject(AObject);
end;

function TTopazXTypeAlias.CopyData(AObject: TTopazXObject): Pointer;
begin
  Result := FBaseType.CopyData(AObject);
end;

procedure TTopazXTypeAlias.Assign(AFrom: Pointer; ATo, APrev: TTopazXObject);
begin
  FBaseType.Assign(AFrom, ATo, APrev);
end;

function TTopazXTypeAlias.GetExternalPointer(AObject: TTopazXObject; out AFree:
  Boolean): Pointer;
begin
  Result := FBaseType.GetExternalPointer(AObject, AFree);
end;

function TTopazXTypeAlias.AsString(AObject: TTopazXObject; var ASeen:
  TTopazXObjectArray): UnicodeString;
begin
  Result := FBaseType.AsString(AObject, ASeen);
end;

function TTopazXTypeAlias.TypeSize: SizeInt;
begin
  Result := FBaseType.TypeSize;
end;

function TTopazXTypeAlias.Cast(AObject: TTopazXObject; AType: TTopazXType; out
  ACasted: TTopazXObject): Boolean;
begin
  Result := FBaseType.Cast(AObject, AType, ACasted);

  if Result and Assigned(ACasted) then
    ACasted.FTyp := Self;
end;

function TTopazXTypeAlias.IsAuto: Boolean;
begin
  Result := FBaseType.IsAuto;
end;

function TTopazXTypeAlias.Compare(AThisTyped, AAnother: TTopazXObject):
  TValueRelationship;
begin
  Result := FBaseType.Compare(AThisTyped, AAnother);
end;

function TTopazXTypeAlias.CurrentKind: TTopazObjectKind;
begin
  Result := FBaseType.CurrentKind;
end;

function TTopazXTypeAlias.GetMember(ABase: TTopazXObject; const ANameHash:
  UInt32): TTopazXObject;
begin
  Result := FBaseType.GetMember(ABase, ANameHash);
end;

function TTopazXTypeAlias.WithoutAlias: TTopazXType;
begin
  Result := FBaseType.WithoutAlias;
end;

{ TTopazXTypeAutoData }

constructor TTopazXTypeAutoData.Create(AObject: TTopazXObject);
begin
  inherited Create(AObject);

  FType := DefaultAutoType;
  FTypeData := nil;
end;

function TTopazXTypeAutoData.Clone(ANewHost: TTopazXObject
  ): TTopazXObjectTypData;
begin
  Result := TTopazXTypeAutoData.Create(ANewHost);
  if not IsValid then exit;

  with Result as TTopazXTypeAutoData do begin
    FType := Self.FType;
    FTypeData := Self.FTypeData.Clone(ANewHost);
  end;
end;

function TTopazXTypeAutoData.IsValid: Boolean;
begin
  Result := Assigned(FType);
end;

{ TTopazXTypeAuto }

constructor TTopazXTypeAuto.Create;
begin
  inherited Create;

  FKind := okAuto;
end;

function TTopazXTypeAuto.CompatibileWith(const AType: TTopazXType):
  TTopazXTypeCompabilityLevel;
begin
  if AType.Kind = okAuto then
    Result := tclExact
  else
    Result := tclSimilar;
end;

function TTopazXTypeAuto.CopyData(AObject: TTopazXObject): Pointer;
begin
  if not Assigned(TTopazXTypeAutoData(AObject.FTypData).Typ) then
    exit(nil);

  Result := TTopazXTypeAutoData(AObject.FTypData).Typ.CopyData(AObject);
end;

procedure TTopazXTypeAuto.Assign(AFrom: Pointer; ATo, APrev: TTopazXObject);
begin
  if not Assigned(TTopazXTypeAutoData(APrev.FTypData).Typ) then
    exit;

  inherited Assign(AFrom, ATo, APrev);
end;

function TTopazXTypeAuto.GetExternalPointer(AObject: TTopazXObject; out
  AFree: Boolean): Pointer;
begin
  AFree := false;
  Result := nil;

  if not Assigned(TTopazXTypeAutoData(AObject.FTypData).Typ) then
    exit;

  Result := TTopazXTypeAutoData(AObject.FTypData).Typ.GetExternalPointer(AObject, AFree);
end;

function TTopazXTypeAuto.AsString(AObject: TTopazXObject; var ASeen:
  TTopazXObjectArray): UnicodeString;
begin
  if not Assigned(AObject.FData) then
    exit('');

  Result := TTopazXTypeAutoData(AObject.FTypData).FType.AsString(AObject, ASeen);
end;

function TTopazXTypeAuto.Name: TTopazSourceString;
begin
  Result := inherited Name;

  if Result = '' then
    Result := 'AUTO';
end;

procedure TTopazXTypeAuto.InitializeObject(AObject: TTopazXObject);
begin
  AObject.FTypData := TTopazXTypeAutoData.Create(AObject);
  TTopazXTypeAutoData(AObject.FTypData).FType.InitializeObject(AObject);
end;

procedure TTopazXTypeAuto.FinalizeObject(AObject: TTopazXObject);
begin
  TTopazXTypeAutoData(AObject.FTypData).FType.FinalizeObject(AObject);
  TTopazXTypeAutoData(AObject.FTypData).Free;
end;

function TTopazXTypeAuto.TypeSize: SizeInt;
begin
  Result := 0;
end;

function TTopazXTypeAuto.Cast(AObject: TTopazXObject; AType: TTopazXType; out
  ACasted: TTopazXObject): Boolean;
begin
  ACasted := nil;

  if not Assigned(TTopazXTypeAutoData(AObject.FTypData).Typ) then
    exit(false);

  Result := TTopazXTypeAutoData(AObject.FTypData).Typ.Cast(AObject, AType, ACasted);
end;

function TTopazXTypeAuto.ObjectHash(AObject: TTopazXObject): UInt64;
begin
  if not Assigned(TTopazXTypeAutoData(AObject.FTypData).Typ) then
    exit(0);

  Result := TTopazXTypeAutoData(AObject.FTypData).Typ.ObjectHash(AObject);
end;

function TTopazXTypeAuto.Compare(AThisTyped, AAnother: TTopazXObject):
  TValueRelationship;
begin
  Result := inherited Compare(AThisTyped, AAnother);

  if not Assigned(TTopazXTypeAutoData(AThisTyped.FTypData).Typ) then
    exit;

  Result := TTopazXTypeAutoData(AThisTyped.FTypData).Typ.Compare(AThisTyped, AAnother);
end;

function TTopazXTypeAuto.GetMember(ABase: TTopazXObject; const ANameHash: UInt32
  ): TTopazXObject;
begin
  Result := inherited GetMember(ABase, ANameHash);

  if not Assigned(TTopazXTypeAutoData(ABase.FTypData).Typ) then
    exit;

  Result := TTopazXTypeAutoData(ABase.FTypData).Typ.GetMember(ABase, ANameHash);
end;

{ TTopazXTypeAtomReference }

constructor TTopazXTypeAtomReference.Create;
begin
  inherited Create;

  FKind := okReference;
end;

procedure TTopazXTypeAtomReference.Assign(AFrom: Pointer; ATo,
  APrev: TTopazXObject);
begin
  //
end;

function TTopazXTypeAtomReference.Name: TTopazSourceString;
begin
  Result := 'REFERENCE';
end;

procedure TTopazXTypeAtomReference.InitializeObject(AObject: TTopazXObject);
begin
  AObject.FData := nil;
end;

procedure TTopazXTypeAtomReference.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.FData := nil;
end;

function TTopazXTypeAtomReference.TypeSize: SizeInt;
begin
  Result := SizeOf(Pointer);
end;

function TTopazXTypeAtomReference.Cast(AObject: TTopazXObject; AType:
  TTopazXType; out ACasted: TTopazXObject): Boolean;
begin
  Result := inherited Cast(AObject, AType, ACasted);
end;

function TTopazXTypeAtomReference.WithoutRef(AObject: TTopazXObject):
  TTopazXType;
begin
  Result := TTopazXVariable(AObject.FData).Typ;
end;

{ TTopazXTypeModule }

constructor TTopazXTypeModule.Create;
begin
  inherited Create;

  FKind := okModule;
end;

function TTopazXTypeModule.CreateModuleObject(AModule: TTopazXModule):
  TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  Result.FData := AModule;
  Result.IsLiteral := False;
end;

procedure TTopazXTypeModule.Assign(AFrom: Pointer; ATo, APrev: TTopazXObject);
begin
  //
end;

function TTopazXTypeModule.GetExternalPointer(AObject: TTopazXObject; out AFree
  : Boolean): Pointer;
begin
  Result := nil;
  AFree := False;
end;

function TTopazXTypeModule.AsString(AObject: TTopazXObject; var ASeen:
  TTopazXObjectArray): UnicodeString;
begin
  Result := 'module(' + TTopazXModule(AObject.FData).Location + ')';
end;

function TTopazXTypeModule.Name: TTopazSourceString;
begin
  Result := inherited Name;

  if Result = '' then
    Result := 'MODULE';
end;

function TTopazXTypeModule.TypeSize: SizeInt;
begin
  Result := SizeOf(Pointer);
end;

function TTopazXTypeModule.GetMember(ABase: TTopazXObject; const ANameHash:
  UInt32): TTopazXObject;
var
  v: TTopazXAnyVariable;
begin
  if TTopazXModule(ABase.FData).FFrames[0].Chunk.Variables.FindOnly(ANameHash, v) and (v.Kind = vkConstant) and (TTopazXConstant(v).FValue.FTyp.Kind = okModule) then
    Result := TTopazXConstant(v).FValue
  else
    Result := nil;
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

function TTopazXTypeNatural.CreateObjectTiny(const AValue: Byte;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueTiny(Result, AValue);
  Result.FIsLiteral := AIsLiteral;
end;

function TTopazXTypeNatural.CreateObjectSmall(const AValue: Word;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueSmall(Result, AValue);
  Result.FIsLiteral := AIsLiteral;
end;

function TTopazXTypeNatural.CreateObjectNormal(const AValue: LongWord;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueNormal(Result, AValue);
  Result.FIsLiteral := AIsLiteral;
end;

function TTopazXTypeNatural.CreateObjectLong(const AValue: QWord;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueLong(Result, AValue);
  Result.FIsLiteral := AIsLiteral;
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

function TTopazXTypeNatural.AsLongNatural(AObject: TTopazXObject): QWord;
begin
  case FSize of
    tnsTiny:
      Result := PByte(AObject.FData)^;
    tnsSmall:
      Result := PWord(AObject.FData)^;
    tnsNormal:
      Result := PLongWord(AObject.FData)^;
    tnsLong:
      Result := PQWord(AObject.FData)^;
  end;
end;

function TTopazXTypeNatural.CompatibileWith(const AType: TTopazXType):
  TTopazXTypeCompabilityLevel;
begin
  if Kind = AType.Kind then
    Result := tclExact
  else if AType.Kind in [okByte..okCurrency] then
    Result := tclSimilar
  else Result := tclDifferent;
end;

function TTopazXTypeNatural.CopyData(AObject: TTopazXObject): Pointer;
var
  ptr: TPtrType;
begin
  Result := nil;
  if not Assigned(AObject.FData) then exit;

  case FSize of
    tnsTiny: begin
      New(ptr.ptrT);
      ptr.ptrT^ := PByte(AObject.FData)^;
      Result := ptr.ptrT;
    end;
    tnsSmall: begin
      New(ptr.ptrS);
      ptr.ptrS^ := PWord(AObject.FData)^;
      Result := ptr.ptrS;
    end;
    tnsNormal: begin
      New(ptr.ptrN);
      ptr.ptrN^ := PLongWord(AObject.FData)^;
      Result := ptr.ptrN;
    end;
    tnsLong: begin
      New(ptr.ptrL);
      ptr.ptrL^ := PQWord(AObject.FData)^;
      Result := ptr.ptrL;
    end;
  end;
end;

function TTopazXTypeNatural.AsString(AObject: TTopazXObject; var ASeen:
  TTopazXObjectArray): UnicodeString;
begin
  case FSize of
    tnsTiny:
      Result := {%H-}IntToStr(PByte(AObject.FData)^);
    tnsSmall:
      Result := {%H-}IntToStr(PWord(AObject.FData)^);
    tnsNormal:
      Result := {%H-}IntToStr(PLongWord(AObject.FData)^);
    tnsLong:
      Result := {%H-}IntToStr(PQWord(AObject.FData)^);
  end;
end;

function TTopazXTypeNatural.Name: TTopazSourceString;
begin
  Result := inherited Name;

  if Result = '' then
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
  ptr: TPtrType;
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
  ptr: TPtrType;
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

function TTopazXTypeNatural.Cast(AObject: TTopazXObject; AType: TTopazXType;
  out ACasted: TTopazXObject): Boolean;

  procedure DoCancel; inline;
  begin
    ACasted.Free;
    ACasted := nil;
    Result := false;
  end;

var
  v: QWord;
begin
  Result := true;
  ACasted := TTopazXObject.Create(AType);
  v := AsLongNatural(AObject);

  case AType.Kind of
    okByte:
      TTopazXTypeNatural(AType).UpdateValueTiny(ACasted, v);
    okWord:
      TTopazXTypeNatural(AType).UpdateValueSmall(ACasted, v);
    okLongWord:
      TTopazXTypeNatural(AType).UpdateValueNormal(ACasted, v);
    okQWord:
      TTopazXTypeNatural(AType).UpdateValueLong(ACasted, v);
    okShortInt:
      TTopazXTypeInteger(AType).UpdateValueTiny(ACasted, v);
    okSmallInt:
      TTopazXTypeInteger(AType).UpdateValueSmall(ACasted, v);
    okLongInt:
      TTopazXTypeInteger(AType).UpdateValueNormal(ACasted, v);
    okInt64:
      TTopazXTypeInteger(AType).UpdateValueLong(ACasted, v);
    okSingle:
      TTopazXTypeFloat(AType).UpdateValueSingle(ACasted, v);
    okDouble:
      TTopazXTypeFloat(AType).UpdateValueDouble(ACasted, v);
    okCurrency:
      TTopazXTypeFloat(AType).UpdateValueCurrency(ACasted, v);
    okBoolean:
      TTopazXTypeBoolean(AType).UpdateValue(ACasted, v <> 0);
    okChar:
      TTopazXTypeChar(AType).UpdateValueChar(ACasted, Char(v));
    okWideChar:
      TTopazXTypeChar(AType).UpdateValueWideChar(ACasted, WideChar(v));
    okEnum:
      TTopazXTypeEnum(AType).UpdateValue(ACasted, v);
    okRange: begin
      if AType is TTopazXTypeIntegerRange then
        TTopazXTypeIntegerRange(AType).UpdateValue(ACasted, v)
      else if AType is TTopazXTypeFloatRange then
        TTopazXTypeFloatRange(AType).UpdateValue(ACasted, v)
      else if AType is TTopazXTypeCharRange then
        TTopazXTypeCharRange(AType).UpdateValue(ACasted, WideChar(v))
      else if AType is TTopazXTypeStringRange then
        TTopazXTypeStringRange(AType).UpdateValue(ACasted, IntToStr(v){%H-})
      else DoCancel;
    end;
    okAnsiString:
      TTopazXTypeString(AType).UpdateValueAnsi(ACasted, IntToStr(v));
    okWideString:
      TTopazXTypeString(AType).UpdateValueWide(ACasted, IntToStr(v){%H-});
    okRawByteString:
      if TTopazXTypeString(AType).Coding = tscCustom then
        TTopazXTypeString(AType).UpdateValueCustom(ACasted, IntToStr(v))
      else
        TTopazXTypeString(AType).UpdateValueRaw(ACasted, IntToStr(v));
    okUnicodeString:
      TTopazXTypeString(AType).UpdateValueUnicode(ACasted, IntToStr(v){%H-});
    okPChar:
      TTopazXTypeCString(AType).UpdateValueCString(ACasted, PChar(IntToStr(v)));
    okPWideChar:
      TTopazXTypeCString(AType).UpdateValueCWideString(ACasted, PWideChar(IntToStr(v)));
    else DoCancel;
  end;
end;

function TTopazXTypeNatural.Compare(AThisTyped, AAnother: TTopazXObject
  ): TValueRelationship;
begin
  case AAnother.TargetType.Kind of
    okByte, okWord, okLongWord, okQWord:
      Result := CompareValue(AsLongNatural(AThisTyped), TTopazXTypeNatural(AAnother.TargetType).AsLongNatural(AAnother));
    okShortInt, okSmallInt, okLongInt, okInt64:
      Result := CompareValue(Int64(AsLongNatural(AThisTyped)), TTopazXTypeInteger(AAnother.TargetType).AsLongInteger(AAnother));
    okSingle, okDouble, okCurrency:
      Result := CompareValue(AsLongNatural(AThisTyped), TTopazXTypeFloat(AAnother.TargetType).AsDouble(AAnother));
    okBoolean:
      Result := CompareValue(AsLongNatural(AThisTyped), Ord(TTopazXTypeBoolean(AAnother.TargetType).AsBoolean(AAnother)));
    okChar, okWideChar:
      Result := CompareValue(AsLongNatural(AThisTyped), Ord(TTopazXTypeChar(AAnother.TargetType).AsChar(AAnother)));
    okEnum:
      Result := CompareValue(Int64(AsLongNatural(AThisTyped)), TTopazXTypeEnum(AAnother.TargetType).AsValue(AAnother));
    okRange: begin
      if AAnother.TargetType is TTopazXTypeIntegerRange then
        Result := CompareValue(Int64(AsLongNatural(AThisTyped)), TTopazXTypeIntegerRange(AAnother.TargetType).AsValue(AAnother))
      else if AAnother.TargetType is TTopazXTypeFloatRange then
        Result := CompareValue(AsLongNatural(AThisTyped), TTopazXTypeFloatRange(AAnother.TargetType).AsValue(AAnother))
      else if AAnother.TargetType is TTopazXTypeCharRange then
        Result := CompareValue(AsLongNatural(AThisTyped), Ord(TTopazXTypeCharRange(AAnother.TargetType).AsValue(AAnother)))
      else Result := -1;
    end;
    else Result := -1;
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

function TTopazXTypeInteger.CreateObjectTiny(const AValue: ShortInt;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueTiny(Result, AValue);
end;

function TTopazXTypeInteger.CreateObjectSmall(const AValue: SmallInt;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueSmall(Result, AValue);
  Result.FIsLiteral := AIsLiteral;
end;

function TTopazXTypeInteger.CreateObjectNormal(const AValue: LongInt;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueNormal(Result, AValue);
  Result.FIsLiteral := AIsLiteral;
end;

function TTopazXTypeInteger.CreateObjectLong(const AValue: Int64;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueLong(Result, AValue);
  Result.FIsLiteral := AIsLiteral;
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

function TTopazXTypeInteger.AsLongInteger(AObject: TTopazXObject): Int64;
begin
  case FSize of
    tnsTiny:
      Result := PShortInt(AObject.FData)^;
    tnsSmall:
      Result := PSmallInt(AObject.FData)^;
    tnsNormal:
      Result := PLongint(AObject.FData)^;
    tnsLong:
      Result := PInt64(AObject.FData)^;
  end;
end;

function TTopazXTypeInteger.CompatibileWith(const AType: TTopazXType):
  TTopazXTypeCompabilityLevel;
begin
  if Kind = AType.Kind then
    Result := tclExact
  else if AType.Kind in [okByte..okCurrency] then
    Result := tclSimilar
  else Result := tclDifferent;
end;

function TTopazXTypeInteger.CopyData(AObject: TTopazXObject): Pointer;
var
  ptr: TPtrType;
begin
  Result := nil;
  if not Assigned(AObject.FData) then exit;

  case FSize of
    tnsTiny: begin
      New(ptr.ptrT);
      ptr.ptrT^ := PShortInt(AObject.FData)^;
      Result := ptr.ptrT;
    end;
    tnsSmall: begin
      New(ptr.ptrS);
      ptr.ptrS^ := PSmallInt(AObject.FData)^;
      Result := ptr.ptrS;
    end;
    tnsNormal: begin
      New(ptr.ptrN);
      ptr.ptrN^ := PLongint(AObject.FData)^;
      Result := ptr.ptrN;
    end;
    tnsLong: begin
      New(ptr.ptrL);
      ptr.ptrL^ := PInt64(AObject.FData)^;
      Result := ptr.ptrL;
    end;
  end;
end;

function TTopazXTypeInteger.AsString(AObject: TTopazXObject; var ASeen:
  TTopazXObjectArray): UnicodeString;
begin
  case FSize of
    tnsTiny:
      Result := {%H-}IntToStr(PShortInt(AObject.FData)^);
    tnsSmall:
      Result := {%H-}IntToStr(PSmallInt(AObject.FData)^);
    tnsNormal:
      Result := {%H-}IntToStr(PLongint(AObject.FData)^);
    tnsLong:
      Result := {%H-}IntToStr(PInt64(AObject.FData)^);
  end;
end;

function TTopazXTypeInteger.Name: TTopazSourceString;
begin
  Result := inherited Name;

  if Result = '' then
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
  ptr: TPtrType;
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
  ptr: TPtrType;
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

function TTopazXTypeInteger.Cast(AObject: TTopazXObject; AType: TTopazXType;
  out ACasted: TTopazXObject): Boolean;

  procedure DoCancel; inline;
  begin
    ACasted.Free;
    ACasted := nil;
    Result := false;
  end;

var
  v: Int64;
begin
  Result := true;
  ACasted := TTopazXObject.Create(AType);
  v := AsLongInteger(AObject);

  case AType.Kind of
    okByte:
      TTopazXTypeNatural(AType).UpdateValueTiny(ACasted, v);
    okWord:
      TTopazXTypeNatural(AType).UpdateValueSmall(ACasted, v);
    okLongWord:
      TTopazXTypeNatural(AType).UpdateValueNormal(ACasted, v);
    okQWord:
      TTopazXTypeNatural(AType).UpdateValueLong(ACasted, v);
    okShortInt:
      TTopazXTypeInteger(AType).UpdateValueTiny(ACasted, v);
    okSmallInt:
      TTopazXTypeInteger(AType).UpdateValueSmall(ACasted, v);
    okLongInt:
      TTopazXTypeInteger(AType).UpdateValueNormal(ACasted, v);
    okInt64:
      TTopazXTypeInteger(AType).UpdateValueLong(ACasted, v);
    okSingle:
      TTopazXTypeFloat(AType).UpdateValueSingle(ACasted, v);
    okDouble:
      TTopazXTypeFloat(AType).UpdateValueDouble(ACasted, v);
    okCurrency:
      TTopazXTypeFloat(AType).UpdateValueCurrency(ACasted, v);
    okBoolean:
      TTopazXTypeBoolean(AType).UpdateValue(ACasted, v <> 0);
    okChar:
      TTopazXTypeChar(AType).UpdateValueChar(ACasted, Char(v));
    okWideChar:
      TTopazXTypeChar(AType).UpdateValueWideChar(ACasted, WideChar(v));
    okEnum:
      TTopazXTypeEnum(AType).UpdateValue(ACasted, v);
    okRange: begin
      if AType is TTopazXTypeIntegerRange then
        TTopazXTypeIntegerRange(AType).UpdateValue(ACasted, v)
      else if AType is TTopazXTypeFloatRange then
        TTopazXTypeFloatRange(AType).UpdateValue(ACasted, v)
      else if AType is TTopazXTypeCharRange then
        TTopazXTypeCharRange(AType).UpdateValue(ACasted, WideChar(v))
      else if AType is TTopazXTypeStringRange then
        TTopazXTypeStringRange(AType).UpdateValue(ACasted, IntToStr(v){%H-})
      else DoCancel;
    end;
    okAnsiString:
      TTopazXTypeString(AType).UpdateValueAnsi(ACasted, IntToStr(v));
    okWideString:
      TTopazXTypeString(AType).UpdateValueWide(ACasted, IntToStr(v){%H-});
    okRawByteString:
      if TTopazXTypeString(AType).Coding = tscCustom then
        TTopazXTypeString(AType).UpdateValueCustom(ACasted, IntToStr(v))
      else
        TTopazXTypeString(AType).UpdateValueRaw(ACasted, IntToStr(v));
    okUnicodeString:
      TTopazXTypeString(AType).UpdateValueUnicode(ACasted, IntToStr(v){%H-});
    okPChar:
      TTopazXTypeCString(AType).UpdateValueCString(ACasted, PChar(IntToStr(v)));
    okPWideChar:
      TTopazXTypeCString(AType).UpdateValueCWideString(ACasted, PWideChar(IntToStr(v)));
    else DoCancel;
  end;
end;

function TTopazXTypeInteger.Compare(AThisTyped, AAnother: TTopazXObject
  ): TValueRelationship;
begin
  case AAnother.TargetType.Kind of
    okByte, okWord, okLongWord, okQWord:
      Result := CompareValue(AsLongInteger(AThisTyped), Int64(TTopazXTypeNatural(AAnother.TargetType).AsLongNatural(AAnother)));
    okShortInt, okSmallInt, okLongInt, okInt64:
      Result := CompareValue(AsLongInteger(AThisTyped), TTopazXTypeInteger(AAnother.TargetType).AsLongInteger(AAnother));
    okSingle, okDouble, okCurrency:
      Result := CompareValue(AsLongInteger(AThisTyped), TTopazXTypeFloat(AAnother.TargetType).AsDouble(AAnother));
    okBoolean:
      Result := CompareValue(AsLongInteger(AThisTyped), Ord(TTopazXTypeBoolean(AAnother.TargetType).AsBoolean(AAnother)));
    okChar, okWideChar:
      Result := CompareValue(AsLongInteger(AThisTyped), Ord(TTopazXTypeChar(AAnother.TargetType).AsChar(AAnother)));
    okEnum:
      Result := CompareValue(AsLongInteger(AThisTyped), TTopazXTypeEnum(AAnother.TargetType).AsValue(AAnother));
    okRange: begin
      if AAnother.TargetType is TTopazXTypeIntegerRange then
        Result := CompareValue(AsLongInteger(AThisTyped), TTopazXTypeIntegerRange(AAnother.TargetType).AsValue(AAnother))
      else if AAnother.TargetType is TTopazXTypeFloatRange then
        Result := CompareValue(AsLongInteger(AThisTyped), TTopazXTypeFloatRange(AAnother.TargetType).AsValue(AAnother))
      else if AAnother.TargetType is TTopazXTypeCharRange then
        Result := CompareValue(AsLongInteger(AThisTyped), Ord(TTopazXTypeCharRange(AAnother.TargetType).AsValue(AAnother)))
      else Result := -1;
    end;
    else Result := -1;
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

function TTopazXTypeFloat.CreateObjectSingle(const AValue: Single;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueSingle(Result, AValue);
  Result.FIsLiteral := AIsLiteral;
end;

function TTopazXTypeFloat.CreateObjectDouble(const AValue: Double;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueDouble(Result, AValue);
  Result.FIsLiteral := AIsLiteral;
end;

function TTopazXTypeFloat.CreateObjectCurrency(const AValue: Currency;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueCurrency(Result, AValue);
  Result.FIsLiteral := AIsLiteral;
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

function TTopazXTypeFloat.AsDouble(AObject: TTopazXObject): Double;
begin
  case FSize of
    tfsSingle:
      Result := PSingle(AObject.FData)^;
    tfsDouble:
      Result := PDouble(AObject.FData)^;
    tfsCurrency:
      Result := PCurrency(AObject.FData)^;
  end;
end;

function TTopazXTypeFloat.CompatibileWith(const AType: TTopazXType):
  TTopazXTypeCompabilityLevel;
begin
  if Kind = AType.Kind then
    Result := tclExact
  else if AType.Kind in [okSingle..okCurrency] then
    Result := tclSimilar
  else Result := tclDifferent;
end;

function TTopazXTypeFloat.CopyData(AObject: TTopazXObject): Pointer;
var
  ptr: TPtrType;
begin
  Result := nil;
  if not Assigned(AObject.FData) then exit;

  case FSize of
    tfsSingle: begin
      New(ptr.ptrS);
      ptr.ptrS^ := PSingle(AObject.FData)^;
      Result := ptr.ptrS;
    end;
    tfsDouble: begin
      New(ptr.ptrD);
      ptr.ptrD^ := PDouble(AObject.FData)^;
      Result := ptr.ptrD;
    end;
    tfsCurrency: begin
      New(ptr.ptrC);
      ptr.ptrC^ := PCurrency(AObject.FData)^;
      Result := ptr.ptrC;
    end;
  end;
end;

function TTopazXTypeFloat.AsString(AObject: TTopazXObject; var ASeen:
  TTopazXObjectArray): UnicodeString;
begin
  case FSize of
    tfsSingle:
      Result := {%H-}FloatToStr(PSingle(AObject.FData)^, TopazConvertFormatSettings);
    tfsDouble:
      Result := {%H-}FloatToStr(PDouble(AObject.FData)^, TopazConvertFormatSettings);
    tfsCurrency:
      Result := {%H-}FloatToStr(PCurrency(AObject.FData)^, TopazConvertFormatSettings);
  end;
end;

function TTopazXTypeFloat.Name: TTopazSourceString;
begin
  Result := inherited Name;

  if Result = '' then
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
  ptr: TPtrType;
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
  ptr: TPtrType;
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

function TTopazXTypeFloat.Cast(AObject: TTopazXObject; AType: TTopazXType; out
  ACasted: TTopazXObject): Boolean;

  procedure DoCancel; inline;
  begin
    ACasted.Free;
    ACasted := nil;
    Result := false;
  end;

var
  v: Double;
begin
  Result := true;
  ACasted := TTopazXObject.Create(AType);
  v := AsDouble(AObject);

  case AType.Kind of
    okByte:
      TTopazXTypeNatural(AType).UpdateValueTiny(ACasted, Trunc(v));
    okWord:
      TTopazXTypeNatural(AType).UpdateValueSmall(ACasted, Trunc(v));
    okLongWord:
      TTopazXTypeNatural(AType).UpdateValueNormal(ACasted, Trunc(v));
    okQWord:
      TTopazXTypeNatural(AType).UpdateValueLong(ACasted, Trunc(v));
    okShortInt:
      TTopazXTypeInteger(AType).UpdateValueTiny(ACasted, Trunc(v));
    okSmallInt:
      TTopazXTypeInteger(AType).UpdateValueSmall(ACasted, Trunc(v));
    okLongInt:
      TTopazXTypeInteger(AType).UpdateValueNormal(ACasted, Trunc(v));
    okInt64:
      TTopazXTypeInteger(AType).UpdateValueLong(ACasted, Trunc(v));
    okSingle:
      TTopazXTypeFloat(AType).UpdateValueSingle(ACasted, v);
    okDouble:
      TTopazXTypeFloat(AType).UpdateValueDouble(ACasted, v);
    okCurrency:
      TTopazXTypeFloat(AType).UpdateValueCurrency(ACasted, v);
    okBoolean:
      TTopazXTypeBoolean(AType).UpdateValue(ACasted, v <> 0);
    okChar:
      TTopazXTypeChar(AType).UpdateValueChar(ACasted, Char(Trunc(v)));
    okWideChar:
      TTopazXTypeChar(AType).UpdateValueWideChar(ACasted, WideChar(Trunc(v)));
    okEnum:
      TTopazXTypeEnum(AType).UpdateValue(ACasted, Trunc(v));
    okRange: begin
      if AType is TTopazXTypeIntegerRange then
        TTopazXTypeIntegerRange(AType).UpdateValue(ACasted, Trunc(v))
      else if AType is TTopazXTypeFloatRange then
        TTopazXTypeFloatRange(AType).UpdateValue(ACasted, v)
      else if AType is TTopazXTypeCharRange then
        TTopazXTypeCharRange(AType).UpdateValue(ACasted, WideChar(Trunc(v)))
      else if AType is TTopazXTypeStringRange then
        TTopazXTypeStringRange(AType).UpdateValue(ACasted, FloatToStr(v, TopazConvertFormatSettings){%H-})
      else DoCancel;
    end;
    okAnsiString:
      TTopazXTypeString(AType).UpdateValueAnsi(ACasted, FloatToStr(v, TopazConvertFormatSettings));
    okWideString:
      TTopazXTypeString(AType).UpdateValueWide(ACasted, FloatToStr(v, TopazConvertFormatSettings){%H-});
    okRawByteString:
      if TTopazXTypeString(AType).Coding = tscCustom then
        TTopazXTypeString(AType).UpdateValueCustom(ACasted, FloatToStr(v, TopazConvertFormatSettings))
      else
        TTopazXTypeString(AType).UpdateValueRaw(ACasted, FloatToStr(v, TopazConvertFormatSettings));
    okUnicodeString:
      TTopazXTypeString(AType).UpdateValueUnicode(ACasted, FloatToStr(v, TopazConvertFormatSettings){%H-});
    okPChar:
      TTopazXTypeCString(AType).UpdateValueCString(ACasted, PChar(FloatToStr(v, TopazConvertFormatSettings)));
    okPWideChar:
      TTopazXTypeCString(AType).UpdateValueCWideString(ACasted, PWideChar(FloatToStr(v, TopazConvertFormatSettings)));
    else DoCancel;
  end;
end;

function TTopazXTypeFloat.Compare(AThisTyped, AAnother: TTopazXObject
  ): TValueRelationship;
begin
  case AAnother.TargetType.Kind of
    okByte, okWord, okLongWord, okQWord:
      Result := CompareValue(AsDouble(AThisTyped), TTopazXTypeNatural(AAnother.TargetType).AsLongNatural(AAnother));
    okShortInt, okSmallInt, okLongInt, okInt64:
      Result := CompareValue(AsDouble(AThisTyped), TTopazXTypeInteger(AAnother.TargetType).AsLongInteger(AAnother));
    okSingle, okDouble, okCurrency:
      Result := CompareValue(AsDouble(AThisTyped), TTopazXTypeFloat(AAnother.TargetType).AsDouble(AAnother));
    okBoolean:
      Result := CompareValue(AsDouble(AThisTyped), Ord(TTopazXTypeBoolean(AAnother.TargetType).AsBoolean(AAnother)));
    okChar, okWideChar:
      Result := CompareValue(AsDouble(AThisTyped), Ord(TTopazXTypeChar(AAnother.TargetType).AsChar(AAnother)));
    okEnum:
      Result := CompareValue(AsDouble(AThisTyped), TTopazXTypeEnum(AAnother.TargetType).AsValue(AAnother));
    okRange: begin
      if AAnother.TargetType is TTopazXTypeIntegerRange then
        Result := CompareValue(AsDouble(AThisTyped), TTopazXTypeIntegerRange(AAnother.TargetType).AsValue(AAnother))
      else if AAnother.TargetType is TTopazXTypeFloatRange then
        Result := CompareValue(AsDouble(AThisTyped), TTopazXTypeFloatRange(AAnother.TargetType).AsValue(AAnother))
      else if AAnother.TargetType is TTopazXTypeCharRange then
        Result := CompareValue(AsDouble(AThisTyped), Ord(TTopazXTypeCharRange(AAnother.TargetType).AsValue(AAnother)))
      else Result := -1;
    end;
    else Result := -1;
  end;
end;

{ TTopazXTypeBoolean }

constructor TTopazXTypeBoolean.Create;
begin
  inherited Create;

  FKind := okBoolean;
end;

function TTopazXTypeBoolean.CreateObject(const AValue: Boolean;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValue(Result, AValue);
  Result.FIsLiteral := AIsLiteral;
end;

procedure TTopazXTypeBoolean.UpdateValue(AObject: TTopazXObject;
  const AValue: Boolean);
begin
  PBoolean(AObject.FData)^ := AValue;
end;

function TTopazXTypeBoolean.AsBoolean(AObject: TTopazXObject): Boolean;
begin
  Result := PBoolean(AObject.FData)^;
end;

function TTopazXTypeBoolean.CompatibileWith(const AType: TTopazXType):
  TTopazXTypeCompabilityLevel;
begin
  if Kind = AType.Kind then
    Result := tclExact
  else Result := tclDifferent;
end;

function TTopazXTypeBoolean.CopyData(AObject: TTopazXObject): Pointer;
var
  ptr: ^Boolean absolute Result;
begin
  ptr := nil;
  if not Assigned(AObject.FData) then exit;

  New(ptr);
  ptr^ := PBoolean(AObject.FData)^;
end;

function TTopazXTypeBoolean.AsString(AObject: TTopazXObject; var ASeen:
  TTopazXObjectArray): UnicodeString;
begin
  Result := IfThen(PBoolean(AObject.FData)^, 'true', 'false');
end;

function TTopazXTypeBoolean.Name: TTopazSourceString;
begin
  Result := inherited Name;

  if Result = '' then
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

function TTopazXTypeBoolean.Cast(AObject: TTopazXObject; AType: TTopazXType;
  out ACasted: TTopazXObject): Boolean;

  procedure DoCancel; inline;
  begin
    ACasted.Free;
    ACasted := nil;
    Result := false;
  end;

var
  v: Integer;
begin
  Result := true;
  ACasted := TTopazXObject.Create(AType);
  v := Ord(AsBoolean(AObject));

  case AType.Kind of
    okByte:
      TTopazXTypeNatural(AType).UpdateValueTiny(ACasted, v);
    okWord:
      TTopazXTypeNatural(AType).UpdateValueSmall(ACasted, v);
    okLongWord:
      TTopazXTypeNatural(AType).UpdateValueNormal(ACasted, v);
    okQWord:
      TTopazXTypeNatural(AType).UpdateValueLong(ACasted, v);
    okShortInt:
      TTopazXTypeInteger(AType).UpdateValueTiny(ACasted, v);
    okSmallInt:
      TTopazXTypeInteger(AType).UpdateValueSmall(ACasted, v);
    okLongInt:
      TTopazXTypeInteger(AType).UpdateValueNormal(ACasted, v);
    okInt64:
      TTopazXTypeInteger(AType).UpdateValueLong(ACasted, v);
    okSingle:
      TTopazXTypeFloat(AType).UpdateValueSingle(ACasted, v);
    okDouble:
      TTopazXTypeFloat(AType).UpdateValueDouble(ACasted, v);
    okCurrency:
      TTopazXTypeFloat(AType).UpdateValueCurrency(ACasted, v);
    okBoolean:
      TTopazXTypeBoolean(AType).UpdateValue(ACasted, v <> 0);
    okChar:
      TTopazXTypeChar(AType).UpdateValueChar(ACasted, Char(v));
    okWideChar:
      TTopazXTypeChar(AType).UpdateValueWideChar(ACasted, WideChar(v));
    okEnum:
      TTopazXTypeEnum(AType).UpdateValue(ACasted, v);
    okRange: begin
      if AType is TTopazXTypeIntegerRange then
        TTopazXTypeIntegerRange(AType).UpdateValue(ACasted, v)
      else if AType is TTopazXTypeFloatRange then
        TTopazXTypeFloatRange(AType).UpdateValue(ACasted, v)
      else if AType is TTopazXTypeCharRange then
        TTopazXTypeCharRange(AType).UpdateValue(ACasted, WideChar(v))
      else if AType is TTopazXTypeStringRange then
        TTopazXTypeStringRange(AType).UpdateValue(ACasted, IntToStr(v){%H-})
      else DoCancel;
    end;
    okAnsiString:
      TTopazXTypeString(AType).UpdateValueAnsi(ACasted, IntToStr(v));
    okWideString:
      TTopazXTypeString(AType).UpdateValueWide(ACasted, IntToStr(v){%H-});
    okRawByteString:
      if TTopazXTypeString(AType).Coding = tscCustom then
        TTopazXTypeString(AType).UpdateValueCustom(ACasted, IntToStr(v))
      else
        TTopazXTypeString(AType).UpdateValueRaw(ACasted, IntToStr(v));
    okUnicodeString:
      TTopazXTypeString(AType).UpdateValueUnicode(ACasted, IntToStr(v){%H-});
    okPChar:
      TTopazXTypeCString(AType).UpdateValueCString(ACasted, PChar(IntToStr(v)));
    okPWideChar:
      TTopazXTypeCString(AType).UpdateValueCWideString(ACasted, PWideChar(IntToStr(v)));
    else DoCancel;
  end;
end;

function TTopazXTypeBoolean.Compare(AThisTyped, AAnother: TTopazXObject
  ): TValueRelationship;
begin
  case AAnother.TargetType.Kind of
    okByte, okWord, okLongWord, okQWord:
      Result := CompareValue(Ord(AsBoolean(AThisTyped)), Int64(TTopazXTypeNatural(AAnother.TargetType).AsLongNatural(AAnother)));
    okShortInt, okSmallInt, okLongInt, okInt64:
      Result := CompareValue(Ord(AsBoolean(AThisTyped)), TTopazXTypeInteger(AAnother.TargetType).AsLongInteger(AAnother));
    okSingle, okDouble, okCurrency:
      Result := CompareValue(Ord(AsBoolean(AThisTyped)), TTopazXTypeFloat(AAnother.TargetType).AsDouble(AAnother));
    okBoolean:
      Result := CompareValue(Ord(AsBoolean(AThisTyped)), Ord(TTopazXTypeBoolean(AAnother.TargetType).AsBoolean(AAnother)));
    okChar, okWideChar:
      Result := CompareValue(Ord(AsBoolean(AThisTyped)), Ord(TTopazXTypeChar(AAnother.TargetType).AsChar(AAnother)));
    okEnum:
      Result := CompareValue(Ord(AsBoolean(AThisTyped)), TTopazXTypeEnum(AAnother.TargetType).AsValue(AAnother));
    okRange: begin
      if AAnother.TargetType is TTopazXTypeIntegerRange then
        Result := CompareValue(Ord(AsBoolean(AThisTyped)), TTopazXTypeIntegerRange(AAnother.TargetType).AsValue(AAnother))
      else if AAnother.TargetType is TTopazXTypeFloatRange then
        Result := CompareValue(Ord(AsBoolean(AThisTyped)), TTopazXTypeFloatRange(AAnother.TargetType).AsValue(AAnother))
      else if AAnother.TargetType is TTopazXTypeCharRange then
        Result := CompareValue(Ord(AsBoolean(AThisTyped)), Ord(TTopazXTypeCharRange(AAnother.TargetType).AsValue(AAnother)))
      else Result := -1;
    end;
    else Result := -1;
  end;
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

function TTopazXTypeChar.CreateObjectChar(const AValue: Char;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueChar(Result, AValue);
  Result.FIsLiteral := AIsLiteral;
end;

function TTopazXTypeChar.CreateObjectWideChar(const AValue: WideChar;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueWideChar(Result, AValue);
  Result.FIsLiteral := AIsLiteral;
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

function TTopazXTypeChar.AsChar(AObject: TTopazXObject): WideChar;
begin
  case FWide of
    false:
      Result := PChar(AObject.FData)^;
    true:
      Result := PWideChar(AObject.FData)^;
  end;
end;

function TTopazXTypeChar.CompatibileWith(const AType: TTopazXType):
  TTopazXTypeCompabilityLevel;
begin
  if Kind = AType.Kind then
    Result := tclExact
  else if AType.Kind in [okChar..okPWideChar] then
    Result := tclSimilar
  else Result := tclDifferent;
end;

function TTopazXTypeChar.CopyData(AObject: TTopazXObject): Pointer;
var
  ptr: TPtrType;
begin
  Result := nil;
  if not Assigned(AObject.FData) then exit;

  case FWide of
    false: begin
      New(ptr.ptrC);
      ptr.ptrC^ := PChar(AObject.FData)^;
      Result := ptr.ptrC;
    end;
    true: begin
      New(ptr.ptrW);
      ptr.ptrW^ := PWideChar(AObject.FData)^;
      Result := ptr.ptrW;
    end;
  end;
end;

function TTopazXTypeChar.AsString(AObject: TTopazXObject; var ASeen:
  TTopazXObjectArray): UnicodeString;
begin
  Result := IfThen(FWide, PWideChar(AObject.FData)^, PChar(AObject.FData)^{%H-});
end;

function TTopazXTypeChar.Name: TTopazSourceString;
begin
  Result := inherited Name;

  if Result = '' then
    Result := IfThen(FWide, 'WIDECHAR', 'CHAR');
end;

procedure TTopazXTypeChar.InitializeObject(AObject: TTopazXObject);
var
  ptr: TPtrType;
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
  ptr: TPtrType;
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

function TTopazXTypeChar.Cast(AObject: TTopazXObject; AType: TTopazXType; out
  ACasted: TTopazXObject): Boolean;

  procedure DoCancel; inline;
  begin
    ACasted.Free;
    ACasted := nil;
    Result := false;
  end;

var
  v: WideChar;
begin
  Result := true;
  ACasted := TTopazXObject.Create(AType);
  v := AsChar(AObject);

  case AType.Kind of
    okByte:
      TTopazXTypeNatural(AType).UpdateValueTiny(ACasted, Ord(v));
    okWord:
      TTopazXTypeNatural(AType).UpdateValueSmall(ACasted, Ord(v));
    okLongWord:
      TTopazXTypeNatural(AType).UpdateValueNormal(ACasted, Ord(v));
    okQWord:
      TTopazXTypeNatural(AType).UpdateValueLong(ACasted, Ord(v));
    okShortInt:
      TTopazXTypeInteger(AType).UpdateValueTiny(ACasted, Ord(v));
    okSmallInt:
      TTopazXTypeInteger(AType).UpdateValueSmall(ACasted, Ord(v));
    okLongInt:
      TTopazXTypeInteger(AType).UpdateValueNormal(ACasted, Ord(v));
    okInt64:
      TTopazXTypeInteger(AType).UpdateValueLong(ACasted, Ord(v));
    okSingle:
      TTopazXTypeFloat(AType).UpdateValueSingle(ACasted, Ord(v));
    okDouble:
      TTopazXTypeFloat(AType).UpdateValueDouble(ACasted, Ord(v));
    okCurrency:
      TTopazXTypeFloat(AType).UpdateValueCurrency(ACasted, Ord(v));
    okBoolean:
      TTopazXTypeBoolean(AType).UpdateValue(ACasted, v <> #0);
    okChar:
      TTopazXTypeChar(AType).UpdateValueChar(ACasted, v);
    okWideChar:
      TTopazXTypeChar(AType).UpdateValueWideChar(ACasted, v);
    okEnum:
      TTopazXTypeEnum(AType).UpdateValue(ACasted, Ord(v));
    okRange: begin
      if AType is TTopazXTypeIntegerRange then
        TTopazXTypeIntegerRange(AType).UpdateValue(ACasted, Ord(v))
      else if AType is TTopazXTypeFloatRange then
        TTopazXTypeFloatRange(AType).UpdateValue(ACasted, Ord(v))
      else if AType is TTopazXTypeCharRange then
        TTopazXTypeCharRange(AType).UpdateValue(ACasted, v)
      else if AType is TTopazXTypeStringRange then
        TTopazXTypeStringRange(AType).UpdateValue(ACasted, v)
      else DoCancel;
    end;
    okAnsiString:
      TTopazXTypeString(AType).UpdateValueAnsi(ACasted, v{%H-});
    okWideString:
      TTopazXTypeString(AType).UpdateValueWide(ACasted, v);
    okRawByteString:
      if TTopazXTypeString(AType).Coding = tscCustom then
        TTopazXTypeString(AType).UpdateValueCustom(ACasted, v{%H-})
      else
        TTopazXTypeString(AType).UpdateValueRaw(ACasted, v{%H-});
    okUnicodeString:
      TTopazXTypeString(AType).UpdateValueUnicode(ACasted, v);
    okPChar:
      TTopazXTypeCString(AType).UpdateValueCString(ACasted, PChar(v + ''));
    okPWideChar:
      TTopazXTypeCString(AType).UpdateValueCWideString(ACasted, PWideChar(v + ''));
    else DoCancel;
  end;
end;

function TTopazXTypeChar.Compare(AThisTyped, AAnother: TTopazXObject
  ): TValueRelationship;
var
  seen: TTopazXObjectArray = nil;
begin
  case AAnother.TargetType.Kind of
    okByte, okWord, okLongWord, okQWord:
      Result := CompareValue(Ord(AsChar(AThisTyped)), Int64(TTopazXTypeNatural(AAnother.TargetType).AsLongNatural(AAnother)));
    okShortInt, okSmallInt, okLongInt, okInt64:
      Result := CompareValue(Ord(AsChar(AThisTyped)), TTopazXTypeInteger(AAnother.TargetType).AsLongInteger(AAnother));
    okSingle, okDouble, okCurrency:
      Result := CompareValue(Ord(AsChar(AThisTyped)), TTopazXTypeFloat(AAnother.TargetType).AsDouble(AAnother));
    okBoolean:
      Result := CompareValue(Ord(AsChar(AThisTyped)), Ord(TTopazXTypeBoolean(AAnother.TargetType).AsBoolean(AAnother)));
    okChar, okWideChar:
      Result := CompareValue(Ord(AsChar(AThisTyped)), Ord(TTopazXTypeChar(AAnother.TargetType).AsChar(AAnother)));
    okEnum:
      Result := CompareValue(Ord(AsChar(AThisTyped)), TTopazXTypeEnum(AAnother.TargetType).AsValue(AAnother));
    okRange: begin
      if AAnother.TargetType is TTopazXTypeIntegerRange then
        Result := CompareValue(Ord(AsChar(AThisTyped)), TTopazXTypeIntegerRange(AAnother.TargetType).AsValue(AAnother))
      else if AAnother.TargetType is TTopazXTypeFloatRange then
        Result := CompareValue(Ord(AsChar(AThisTyped)), TTopazXTypeFloatRange(AAnother.TargetType).AsValue(AAnother))
      else if AAnother.TargetType is TTopazXTypeCharRange then
        Result := CompareValue(Ord(AsChar(AThisTyped)), Ord(TTopazXTypeCharRange(AAnother.TargetType).AsValue(AAnother)))
      else Result := UnicodeCompareSign(AsString(AThisTyped, seen), AAnother.TargetType.AsString(AAnother, seen));
    end;
    okAnsiString, okWideString, okRawByteString, okUnicodeString, okPChar, okPWideChar:
      Result := UnicodeCompareSign(AsString(AThisTyped, seen), AAnother.TargetType.AsString(AAnother, seen));
    else Result := -1;
  end;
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

function TTopazXTypeCString.CreateObjectCString(const AValue: PChar;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueCString(Result, AValue);
  Result.FIsLiteral := AIsLiteral;
end;

function TTopazXTypeCString.CreateObjectCWideString(const AValue: PWideChar;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueCWideString(Result, AValue);
  Result.FIsLiteral := AIsLiteral;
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

function TTopazXTypeCString.CompatibileWith(const AType: TTopazXType):
  TTopazXTypeCompabilityLevel;
begin
  if Kind = AType.Kind then
    Result := tclExact
  else if AType.Kind in [okAnsiString..okPWideChar] then
    Result := tclSimilar
  else Result := tclDifferent;
end;

function TTopazXTypeCString.CopyData(AObject: TTopazXObject): Pointer;
var
  ptr: TPtrType;
begin
  Result := nil;
  if not Assigned(AObject.FData) then exit;

  case FWide of
    false: begin
      ptr.ptrS := AObject.FData;
      Result := strnew(ptr.ptrS);
    end;
    true: begin
      ptr.ptrW := AObject.FData;
      Result := strnew(ptr.ptrW);
    end;
  end;
end;

function TTopazXTypeCString.GetExternalPointer(AObject: TTopazXObject; out AFree
  : Boolean): Pointer;
begin
  AFree := False;

  if Assigned(AObject.FData) and (strlen(AObject.FData) > 0) then
    Result := AObject.FData
  else if FWide then
    Result := @EMPTY_PWIDECHAR[0]
  else
    Result := @EMPTY_PCHAR[0];
end;

function TTopazXTypeCString.AsString(AObject: TTopazXObject; var ASeen:
  TTopazXObjectArray): UnicodeString;
begin
  if FWide then
    Result := PWideChar(AObject.FData)
  else
    Result := PChar(AObject.FData);
end;

function TTopazXTypeCString.Name: TTopazSourceString;
begin
  Result := inherited Name;

  if Result = '' then
    Result := IfThen(FWide, 'CWIDESTRING', 'CSTRING');
end;

procedure TTopazXTypeCString.InitializeObject(AObject: TTopazXObject);
begin
  AObject.FData := nil;
end;

procedure TTopazXTypeCString.FinalizeObject(AObject: TTopazXObject);
var
  ptr: TPtrType;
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

function TTopazXTypeCString.Cast(AObject: TTopazXObject; AType: TTopazXType;
  out ACasted: TTopazXObject): Boolean;

  procedure DoCancel; inline;
  begin
    ACasted.Free;
    ACasted := nil;
    Result := false;
  end;

var
  v: UnicodeString;
  seen: TTopazXObjectArray = nil;
begin
  Result := true;
  ACasted := TTopazXObject.Create(AType);
  v := AsString(AObject, seen);

  case AType.Kind of
    okByte:
      TTopazXTypeNatural(AType).UpdateValueTiny(ACasted, StrToUInt64Def(v{%H-}, 0));
    okWord:
      TTopazXTypeNatural(AType).UpdateValueSmall(ACasted, StrToUInt64Def(v{%H-}, 0));
    okLongWord:
      TTopazXTypeNatural(AType).UpdateValueNormal(ACasted, StrToUInt64Def(v{%H-}, 0));
    okQWord:
      TTopazXTypeNatural(AType).UpdateValueLong(ACasted, StrToUInt64Def(v{%H-}, 0));
    okShortInt:
      TTopazXTypeInteger(AType).UpdateValueTiny(ACasted, StrToInt64Def(v{%H-}, 0));
    okSmallInt:
      TTopazXTypeInteger(AType).UpdateValueSmall(ACasted, StrToInt64Def(v{%H-}, 0));
    okLongInt:
      TTopazXTypeInteger(AType).UpdateValueNormal(ACasted, StrToInt64Def(v{%H-}, 0));
    okInt64:
      TTopazXTypeInteger(AType).UpdateValueLong(ACasted, StrToInt64Def(v{%H-}, 0));
    okSingle:
      TTopazXTypeFloat(AType).UpdateValueSingle(ACasted, StrToFloatDef(v{%H-}, 0, TopazVMFormatSettings));
    okDouble:
      TTopazXTypeFloat(AType).UpdateValueDouble(ACasted, StrToFloatDef(v{%H-}, 0, TopazVMFormatSettings));
    okCurrency:
      TTopazXTypeFloat(AType).UpdateValueCurrency(ACasted, StrToFloatDef(v{%H-}, 0, TopazVMFormatSettings));
    okBoolean:
      TTopazXTypeBoolean(AType).UpdateValue(ACasted, v <> '');
    okChar:
      TTopazXTypeChar(AType).UpdateValueChar(ACasted, TopazCharAt(v, 1));
    okWideChar:
      TTopazXTypeChar(AType).UpdateValueWideChar(ACasted, TopazCharAt(v, 1));
    okEnum:
      TTopazXTypeEnum(AType).UpdateValue(ACasted, StrToInt64Def(v{%H-}, 0));
    okRange: begin
      if AType is TTopazXTypeIntegerRange then
        TTopazXTypeIntegerRange(AType).UpdateValue(ACasted, StrToInt64Def(v{%H-}, 0))
      else if AType is TTopazXTypeFloatRange then
        TTopazXTypeFloatRange(AType).UpdateValue(ACasted, StrToFloatDef(v{%H-}, 0, TopazVMFormatSettings))
      else if AType is TTopazXTypeCharRange then
        TTopazXTypeCharRange(AType).UpdateValue(ACasted, TopazCharAt(v, 1))
      else if AType is TTopazXTypeStringRange then
        TTopazXTypeStringRange(AType).UpdateValue(ACasted, v)
      else DoCancel;
    end;
    okAnsiString:
      TTopazXTypeString(AType).UpdateValueAnsi(ACasted, v{%H-});
    okWideString:
      TTopazXTypeString(AType).UpdateValueWide(ACasted, v);
    okRawByteString:
      if TTopazXTypeString(AType).Coding = tscCustom then
        TTopazXTypeString(AType).UpdateValueCustom(ACasted, v{%H-})
      else
        TTopazXTypeString(AType).UpdateValueRaw(ACasted, v{%H-});
    okUnicodeString:
      TTopazXTypeString(AType).UpdateValueUnicode(ACasted, v);
    okPChar:
      TTopazXTypeCString(AType).UpdateValueCString(ACasted, PChar(AnsiString(v)));
    okPWideChar:
      TTopazXTypeCString(AType).UpdateValueCWideString(ACasted, PWideChar(v));
    else DoCancel;
  end;
end;

function TTopazXTypeCString.ObjectHash(AObject: TTopazXObject): UInt64;
begin
  Result := TopazHash(AObject.FData, strlen(PChar(AObject.FData)));
end;

function TTopazXTypeCString.Compare(AThisTyped, AAnother: TTopazXObject
  ): TValueRelationship;
var
  seen: TTopazXObjectArray = nil;
begin
  case AAnother.TargetType.Kind of
    okChar, okWideChar:
      Result := UnicodeCompareSign(AsString(AThisTyped, seen), TTopazXTypeChar(AAnother.TargetType).AsChar(AAnother));
    okRange: begin
      if AAnother.TargetType is TTopazXTypeStringRange then
        Result := UnicodeCompareSign(AsString(AThisTyped, seen), AAnother.TargetType.AsString(AAnother, seen))
      else if AAnother.TargetType is TTopazXTypeCharRange then
        Result := UnicodeCompareSign(AsString(AThisTyped, seen), TTopazXTypeCharRange(AAnother.TargetType).AsValue(AAnother))
      else Result := -1;
    end;
    okAnsiString, okWideString, okRawByteString, okUnicodeString, okPChar, okPWideChar:
      Result := UnicodeCompareSign(AsString(AThisTyped, seen), AAnother.TargetType.AsString(AAnother, seen));
    else Result := -1;
  end;
end;

{ TTopazXTypeString }

constructor TTopazXTypeString.Create(const ACoding: TTopazXTypeStringCoding;
  ACustomName: TTopazSourceString);
begin
  inherited Create;

  FCoding := ACoding;
  FCustomName := ACustomName;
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

constructor TTopazXTypeString.Create(const ACustomCode: TSystemCodePage;
  ACustomName: TTopazSourceString);
begin
  inherited Create;

  FKind := okRawByteString;

  FCoding := tscRaw;
  FCustomCode := ACustomCode;
  FCustomName := TopazUpperCase(ACustomName);
end;

function TTopazXTypeString.CreateObjectAnsi(const AValue: AnsiString;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueAnsi(Result, AValue);
  Result.FIsLiteral := AIsLiteral;
end;

function TTopazXTypeString.CreateObjectWide(const AValue: WideString;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueWide(Result, AValue);
  Result.FIsLiteral := AIsLiteral;
end;

function TTopazXTypeString.CreateObjectRaw(const AValue: RawByteString;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueRaw(Result, AValue);
  Result.FIsLiteral := AIsLiteral;
end;

function TTopazXTypeString.CreateObjectUnicode(const AValue: UnicodeString;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueUnicode(Result, AValue);
  Result.FIsLiteral := AIsLiteral;
end;

function TTopazXTypeString.CreateObjectCustom(const AValue: RawByteString;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValueCustom(Result, AValue);
  Result.FIsLiteral := AIsLiteral;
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

function TTopazXTypeString.CompatibileWith(const AType: TTopazXType):
  TTopazXTypeCompabilityLevel;
begin
  if Kind = AType.Kind then
    Result := tclExact
  else if AType.Kind in [okAnsiString..okPWideChar] then
    Result := tclSimilar
  else Result := tclDifferent;
end;

function TTopazXTypeString.CopyData(AObject: TTopazXObject): Pointer;
begin
  Result := nil;

  case FCoding of
    tscAnsi:
      AnsiString(Result) := AnsiString(AObject.FData);
    tscWide:
      WideString(Result) := WideString(AObject.FData);
    tscRaw, tscCustom:
      RawByteString(Result) := RawByteString(AObject.FData);
    tscUnicode:
      UnicodeString(Result) := UnicodeString(AObject.FData);
  end;
end;

procedure TTopazXTypeString.Assign(AFrom: Pointer; ATo, APrev: TTopazXObject);
begin
  if not Assigned(ATo) then exit;

  case FCoding of
    tscAnsi:
      UpdateValueAnsi(ATo, PAnsiString(AFrom)^);
    tscWide:
      UpdateValueWide(ATo, PWideString(AFrom)^);
    tscRaw:
      UpdateValueRaw(ATo, PRawByteString(AFrom)^);
    tscUnicode:
      UpdateValueUnicode(ATo, PUnicodeString(AFrom)^);
    tscCustom:
      UpdateValueCustom(ATo, PRawByteString(AFrom)^);
  end;
end;

function TTopazXTypeString.AsString(AObject: TTopazXObject; var ASeen:
  TTopazXObjectArray): UnicodeString;
begin
  case FCoding of
    tscAnsi:
      Result := {%H-}AnsiString(AObject.FData);
    tscWide:
      Result := WideString(AObject.FData);
    tscRaw, tscCustom:
      Result := {%H-}RawByteString(AObject.FData);
    tscUnicode:
      Result := UnicodeString(AObject.FData);
  end;
end;

function TTopazXTypeString.Name: TTopazSourceString;
begin
  Result := inherited Name;

  if Result = '' then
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

function TTopazXTypeString.Cast(AObject: TTopazXObject; AType: TTopazXType; out
  ACasted: TTopazXObject): Boolean;

  procedure DoCancel; inline;
  begin
    ACasted.Free;
    ACasted := nil;
    Result := false;
  end;

var
  v: UnicodeString;
  seen: TTopazXObjectArray = nil;
begin
  Result := true;
  ACasted := TTopazXObject.Create(AType);
  v := AsString(AObject, seen);

  case AType.Kind of
    okByte:
      TTopazXTypeNatural(AType).UpdateValueTiny(ACasted, StrToUInt64Def(v{%H-}, 0));
    okWord:
      TTopazXTypeNatural(AType).UpdateValueSmall(ACasted, StrToUInt64Def(v{%H-}, 0));
    okLongWord:
      TTopazXTypeNatural(AType).UpdateValueNormal(ACasted, StrToUInt64Def(v{%H-}, 0));
    okQWord:
      TTopazXTypeNatural(AType).UpdateValueLong(ACasted, StrToUInt64Def(v{%H-}, 0));
    okShortInt:
      TTopazXTypeInteger(AType).UpdateValueTiny(ACasted, StrToInt64Def(v{%H-}, 0));
    okSmallInt:
      TTopazXTypeInteger(AType).UpdateValueSmall(ACasted, StrToInt64Def(v{%H-}, 0));
    okLongInt:
      TTopazXTypeInteger(AType).UpdateValueNormal(ACasted, StrToInt64Def(v{%H-}, 0));
    okInt64:
      TTopazXTypeInteger(AType).UpdateValueLong(ACasted, StrToInt64Def(v{%H-}, 0));
    okSingle:
      TTopazXTypeFloat(AType).UpdateValueSingle(ACasted, StrToFloatDef(v{%H-}, 0, TopazVMFormatSettings));
    okDouble:
      TTopazXTypeFloat(AType).UpdateValueDouble(ACasted, StrToFloatDef(v{%H-}, 0, TopazVMFormatSettings));
    okCurrency:
      TTopazXTypeFloat(AType).UpdateValueCurrency(ACasted, StrToFloatDef(v{%H-}, 0, TopazVMFormatSettings));
    okBoolean:
      TTopazXTypeBoolean(AType).UpdateValue(ACasted, v <> '');
    okChar:
      TTopazXTypeChar(AType).UpdateValueChar(ACasted, TopazCharAt(v, 1));
    okWideChar:
      TTopazXTypeChar(AType).UpdateValueWideChar(ACasted, TopazCharAt(v, 1));
    okEnum:
      TTopazXTypeEnum(AType).UpdateValue(ACasted, StrToInt64Def(v{%H-}, 0));
    okRange: begin
      if AType is TTopazXTypeIntegerRange then
        TTopazXTypeIntegerRange(AType).UpdateValue(ACasted, StrToInt64Def(v{%H-}, 0))
      else if AType is TTopazXTypeFloatRange then
        TTopazXTypeFloatRange(AType).UpdateValue(ACasted, StrToFloatDef(v{%H-}, 0, TopazVMFormatSettings))
      else if AType is TTopazXTypeCharRange then
        TTopazXTypeCharRange(AType).UpdateValue(ACasted, TopazCharAt(v, 1))
      else if AType is TTopazXTypeStringRange then
        TTopazXTypeStringRange(AType).UpdateValue(ACasted, v)
      else DoCancel;
    end;
    okAnsiString:
      TTopazXTypeString(AType).UpdateValueAnsi(ACasted, v{%H-});
    okWideString:
      TTopazXTypeString(AType).UpdateValueWide(ACasted, v);
    okRawByteString:
      if TTopazXTypeString(AType).Coding = tscCustom then
        TTopazXTypeString(AType).UpdateValueCustom(ACasted, v{%H-})
      else
        TTopazXTypeString(AType).UpdateValueRaw(ACasted, v{%H-});
    okUnicodeString:
      TTopazXTypeString(AType).UpdateValueUnicode(ACasted, v);
    okPChar:
      TTopazXTypeCString(AType).UpdateValueCString(ACasted, PChar(AnsiString(v)));
    okPWideChar:
      TTopazXTypeCString(AType).UpdateValueCWideString(ACasted, PWideChar(v));
    else DoCancel;
  end;
end;

function TTopazXTypeString.ObjectHash(AObject: TTopazXObject): UInt64;
var
  seen: TTopazXObjectArray = nil;
begin
  Result := TopazHash(AObject.FData, ByteLength(AsString(AObject, seen)));
end;

function TTopazXTypeString.Compare(AThisTyped, AAnother: TTopazXObject
  ): TValueRelationship;
var
  seen: TTopazXObjectArray = nil;
begin
  case AAnother.TargetType.Kind of
    okChar, okWideChar:
      Result := UnicodeCompareSign(AsString(AThisTyped, seen), TTopazXTypeChar(AAnother.TargetType).AsChar(AAnother));
    okRange: begin
      if AAnother.TargetType is TTopazXTypeStringRange then
        Result := UnicodeCompareSign(AsString(AThisTyped, seen), AAnother.TargetType.AsString(AAnother, seen))
      else if AAnother.TargetType is TTopazXTypeCharRange then
        Result := UnicodeCompareSign(AsString(AThisTyped, seen), TTopazXTypeCharRange(AAnother.TargetType).AsValue(AAnother))
      else Result := -1;
    end;
    okAnsiString, okWideString, okRawByteString, okUnicodeString, okPChar, okPWideChar:
      Result := UnicodeCompareSign(AsString(AThisTyped, seen), AAnother.TargetType.AsString(AAnother, seen));
    else Result := -1;
  end;
end;

{ TTopazXTypeCustomRange }

procedure TTopazXTypeCustomRange.DoUpdateValue(AObject: TTopazXObject;
  const AValue: T);
begin
  //
end;

constructor TTopazXTypeCustomRange.Create(const AFrom, ATo: T;
  ACustomName: TTopazSourceString);
begin
  inherited Create;

  FKind := okRange;

  FValueFrom := AFrom;
  FValueTo := ATo;
  FCustomName := TopazUpperCase(ACustomName);
end;

function TTopazXTypeCustomRange.CreateObject(const AValue: T;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValue(Result, AValue);
  Result.FIsLiteral := AIsLiteral;
end;

function TTopazXTypeCustomRange.CheckValue(AValue: T): T;
begin
  if AValue < FValueFrom then
    Result := FValueFrom
  else if AValue > FValueTo then
    Result := FValueTo
  else Result := AValue;
end;

procedure TTopazXTypeCustomRange.UpdateValue(AObject: TTopazXObject;
  const AValue: T);
begin
  DoUpdateValue(AObject, CheckValue(AValue));
end;

function TTopazXTypeCustomRange.Name: TTopazSourceString;
begin
  Result := FCustomName;
end;

function TTopazXTypeCustomRange.TypeSize: SizeInt;
begin
  Result := SizeOf(T);
end;

function TTopazXTypeCustomRange.CurrentKind: TTopazObjectKind;
begin
  Result := FValuesKind;
end;

function TTopazXTypeCustomRange.AsValue(AObject: TTopazXObject): T;
begin
  Result := PType(AObject.FData)^;
end;

{ TTopazXTypeCustomSimpleRange }

procedure TTopazXTypeCustomSimpleRange.DoUpdateValue(AObject: TTopazXObject;
  const AValue: T);
begin
  PType(AObject.FData)^ := AValue;
end;

procedure TTopazXTypeCustomSimpleRange.InitializeObject(AObject: TTopazXObject);
var
  ptr: PType;
begin
  New(ptr);
  ptr^ := T(0);
  AObject.FData := ptr;
end;

procedure TTopazXTypeCustomSimpleRange.FinalizeObject(AObject: TTopazXObject);
var
  ptr: PType;
begin
  ptr := AObject.FData;
  Dispose(ptr);
  AObject.FData := nil;
end;

function TTopazXTypeCustomSimpleRange.CopyData(AObject: TTopazXObject): Pointer;
var
  ptr: PType absolute Result;
begin
  ptr := nil;
  if not Assigned(AObject.FData) then exit;

  New(ptr);
  ptr^ := PType(AObject.FData)^;
end;

{ TTopazXTypeIntegerRange }

constructor TTopazXTypeIntegerRange.Create(const AFrom, ATo: Int64;
  ACustomName: TTopazSourceString);
begin
  inherited Create(AFrom, ATo, ACustomName);

  FValuesKind := okInt64;
end;

function TTopazXTypeIntegerRange.CompatibileWith(const AType: TTopazXType):
  TTopazXTypeCompabilityLevel;
begin
  if Kind = AType.Kind then
    Result := tclExact
  else if AType.Kind in [okByte..okCurrency] then
    Result := tclSimilar
  else Result := tclDifferent;
end;

function TTopazXTypeIntegerRange.Name: TTopazSourceString;
begin
  if FCustomName <> '' then exit;
  Result := 'RANGE($' + IntToHex(FValueFrom) + ', $' + IntToHex(FValueTo) {%H-}+ ')';
end;

function TTopazXTypeIntegerRange.AsString(AObject: TTopazXObject; var ASeen:
  TTopazXObjectArray): UnicodeString;
begin
  Result := {%H-}IntToStr(PInt64(AObject.FData)^);
end;

function TTopazXTypeIntegerRange.Cast(AObject: TTopazXObject;
  AType: TTopazXType; out ACasted: TTopazXObject): Boolean;

  procedure DoCancel; inline;
  begin
    ACasted.Free;
    ACasted := nil;
    Result := false;
  end;

var
  v: Int64;
begin
  Result := true;
  ACasted := TTopazXObject.Create(AType);
  v := AsValue(AObject);

  case AType.Kind of
    okByte:
      TTopazXTypeNatural(AType).UpdateValueTiny(ACasted, v);
    okWord:
      TTopazXTypeNatural(AType).UpdateValueSmall(ACasted, v);
    okLongWord:
      TTopazXTypeNatural(AType).UpdateValueNormal(ACasted, v);
    okQWord:
      TTopazXTypeNatural(AType).UpdateValueLong(ACasted, v);
    okShortInt:
      TTopazXTypeInteger(AType).UpdateValueTiny(ACasted, v);
    okSmallInt:
      TTopazXTypeInteger(AType).UpdateValueSmall(ACasted, v);
    okLongInt:
      TTopazXTypeInteger(AType).UpdateValueNormal(ACasted, v);
    okInt64:
      TTopazXTypeInteger(AType).UpdateValueLong(ACasted, v);
    okSingle:
      TTopazXTypeFloat(AType).UpdateValueSingle(ACasted, v);
    okDouble:
      TTopazXTypeFloat(AType).UpdateValueDouble(ACasted, v);
    okCurrency:
      TTopazXTypeFloat(AType).UpdateValueCurrency(ACasted, v);
    okBoolean:
      TTopazXTypeBoolean(AType).UpdateValue(ACasted, v <> 0);
    okChar:
      TTopazXTypeChar(AType).UpdateValueChar(ACasted, Char(v));
    okWideChar:
      TTopazXTypeChar(AType).UpdateValueWideChar(ACasted, WideChar(v));
    okEnum:
      TTopazXTypeEnum(AType).UpdateValue(ACasted, v);
    okRange: begin
      if AType is TTopazXTypeIntegerRange then
        TTopazXTypeIntegerRange(AType).UpdateValue(ACasted, v)
      else if AType is TTopazXTypeFloatRange then
        TTopazXTypeFloatRange(AType).UpdateValue(ACasted, v)
      else if AType is TTopazXTypeCharRange then
        TTopazXTypeCharRange(AType).UpdateValue(ACasted, WideChar(v))
      else if AType is TTopazXTypeStringRange then
        TTopazXTypeStringRange(AType).UpdateValue(ACasted, IntToStr(v){%H-})
      else DoCancel;
    end;
    okAnsiString:
      TTopazXTypeString(AType).UpdateValueAnsi(ACasted, IntToStr(v));
    okWideString:
      TTopazXTypeString(AType).UpdateValueWide(ACasted, IntToStr(v){%H-});
    okRawByteString:
      if TTopazXTypeString(AType).Coding = tscCustom then
        TTopazXTypeString(AType).UpdateValueCustom(ACasted, IntToStr(v))
      else
        TTopazXTypeString(AType).UpdateValueRaw(ACasted, IntToStr(v));
    okUnicodeString:
      TTopazXTypeString(AType).UpdateValueUnicode(ACasted, IntToStr(v){%H-});
    okPChar:
      TTopazXTypeCString(AType).UpdateValueCString(ACasted, PChar(IntToStr(v)));
    okPWideChar:
      TTopazXTypeCString(AType).UpdateValueCWideString(ACasted, PWideChar(IntToStr(v)));
    else DoCancel;
  end;
end;

function TTopazXTypeIntegerRange.Compare(AThisTyped, AAnother: TTopazXObject
  ): TValueRelationship;
begin
  case AAnother.TargetType.Kind of
    okByte, okWord, okLongWord, okQWord:
      Result := CompareValue(AsValue(AThisTyped), Int64(TTopazXTypeNatural(AAnother.TargetType).AsLongNatural(AAnother)));
    okShortInt, okSmallInt, okLongInt, okInt64:
      Result := CompareValue(AsValue(AThisTyped), TTopazXTypeInteger(AAnother.TargetType).AsLongInteger(AAnother));
    okSingle, okDouble, okCurrency:
      Result := CompareValue(AsValue(AThisTyped), TTopazXTypeFloat(AAnother.TargetType).AsDouble(AAnother));
    okBoolean:
      Result := CompareValue(AsValue(AThisTyped), Ord(TTopazXTypeBoolean(AAnother.TargetType).AsBoolean(AAnother)));
    okChar, okWideChar:
      Result := CompareValue(AsValue(AThisTyped), Ord(TTopazXTypeChar(AAnother.TargetType).AsChar(AAnother)));
    okEnum:
      Result := CompareValue(AsValue(AThisTyped), TTopazXTypeEnum(AAnother.TargetType).AsValue(AAnother));
    okRange: begin
      if AAnother.TargetType is TTopazXTypeIntegerRange then
        Result := CompareValue(AsValue(AThisTyped), TTopazXTypeIntegerRange(AAnother.TargetType).AsValue(AAnother))
      else if AAnother.TargetType is TTopazXTypeFloatRange then
        Result := CompareValue(AsValue(AThisTyped), TTopazXTypeFloatRange(AAnother.TargetType).AsValue(AAnother))
      else if AAnother.TargetType is TTopazXTypeCharRange then
        Result := CompareValue(AsValue(AThisTyped), Ord(TTopazXTypeCharRange(AAnother.TargetType).AsValue(AAnother)))
      else Result := -1;
    end;
    else Result := -1;
  end;
end;

{ TTopazXTypeFloatRange }

constructor TTopazXTypeFloatRange.Create(const AFrom, ATo: Double;
  ACustomName: TTopazSourceString);
begin
  inherited Create(AFrom, ATo, ACustomName);

  FValuesKind := okDouble;
end;

function TTopazXTypeFloatRange.CompatibileWith(const AType: TTopazXType):
  TTopazXTypeCompabilityLevel;
begin
  if Kind = AType.Kind then
    Result := tclExact
  else if AType.Kind in [okSingle..okCurrency] then
    Result := tclSimilar
  else Result := tclDifferent;
end;

function TTopazXTypeFloatRange.Name: TTopazSourceString;
begin
  if FCustomName <> '' then exit;
  Result := 'RANGE(' + FloatToStr(FValueFrom, TopazConvertFormatSettings) + ', ' + FloatToStr(FValueTo, TopazConvertFormatSettings) {%H-}+ ')';
end;

function TTopazXTypeFloatRange.AsString(AObject: TTopazXObject; var ASeen:
  TTopazXObjectArray): UnicodeString;
begin
  Result := {%H-}FloatToStr(PDouble(AObject.FData)^, TopazVMFormatSettings);
end;

function TTopazXTypeFloatRange.Cast(AObject: TTopazXObject; AType: TTopazXType;
  out ACasted: TTopazXObject): Boolean;

  procedure DoCancel; inline;
  begin
    ACasted.Free;
    ACasted := nil;
    Result := false;
  end;

var
  v: Double;
begin
  Result := true;
  ACasted := TTopazXObject.Create(AType);
  v := AsValue(AObject);

  case AType.Kind of
    okByte:
      TTopazXTypeNatural(AType).UpdateValueTiny(ACasted, Trunc(v));
    okWord:
      TTopazXTypeNatural(AType).UpdateValueSmall(ACasted, Trunc(v));
    okLongWord:
      TTopazXTypeNatural(AType).UpdateValueNormal(ACasted, Trunc(v));
    okQWord:
      TTopazXTypeNatural(AType).UpdateValueLong(ACasted, Trunc(v));
    okShortInt:
      TTopazXTypeInteger(AType).UpdateValueTiny(ACasted, Trunc(v));
    okSmallInt:
      TTopazXTypeInteger(AType).UpdateValueSmall(ACasted, Trunc(v));
    okLongInt:
      TTopazXTypeInteger(AType).UpdateValueNormal(ACasted, Trunc(v));
    okInt64:
      TTopazXTypeInteger(AType).UpdateValueLong(ACasted, Trunc(v));
    okSingle:
      TTopazXTypeFloat(AType).UpdateValueSingle(ACasted, v);
    okDouble:
      TTopazXTypeFloat(AType).UpdateValueDouble(ACasted, v);
    okCurrency:
      TTopazXTypeFloat(AType).UpdateValueCurrency(ACasted, v);
    okBoolean:
      TTopazXTypeBoolean(AType).UpdateValue(ACasted, v <> 0);
    okChar:
      TTopazXTypeChar(AType).UpdateValueChar(ACasted, Char(Trunc(v)));
    okWideChar:
      TTopazXTypeChar(AType).UpdateValueWideChar(ACasted, WideChar(Trunc(v)));
    okEnum:
      TTopazXTypeEnum(AType).UpdateValue(ACasted, Trunc(v));
    okRange: begin
      if AType is TTopazXTypeIntegerRange then
        TTopazXTypeIntegerRange(AType).UpdateValue(ACasted, Trunc(v))
      else if AType is TTopazXTypeFloatRange then
        TTopazXTypeFloatRange(AType).UpdateValue(ACasted, v)
      else if AType is TTopazXTypeCharRange then
        TTopazXTypeCharRange(AType).UpdateValue(ACasted, WideChar(Trunc(v)))
      else if AType is TTopazXTypeStringRange then
        TTopazXTypeStringRange(AType).UpdateValue(ACasted, FloatToStr(v, TopazConvertFormatSettings){%H-})
      else DoCancel;
    end;
    okAnsiString:
      TTopazXTypeString(AType).UpdateValueAnsi(ACasted, FloatToStr(v, TopazConvertFormatSettings));
    okWideString:
      TTopazXTypeString(AType).UpdateValueWide(ACasted, FloatToStr(v, TopazConvertFormatSettings){%H-});
    okRawByteString:
      if TTopazXTypeString(AType).Coding = tscCustom then
        TTopazXTypeString(AType).UpdateValueCustom(ACasted, FloatToStr(v, TopazConvertFormatSettings))
      else
        TTopazXTypeString(AType).UpdateValueRaw(ACasted, FloatToStr(v, TopazConvertFormatSettings));
    okUnicodeString:
      TTopazXTypeString(AType).UpdateValueUnicode(ACasted, FloatToStr(v, TopazConvertFormatSettings){%H-});
    okPChar:
      TTopazXTypeCString(AType).UpdateValueCString(ACasted, PChar(FloatToStr(v, TopazConvertFormatSettings)));
    okPWideChar:
      TTopazXTypeCString(AType).UpdateValueCWideString(ACasted, PWideChar(FloatToStr(v, TopazConvertFormatSettings)));
    else DoCancel;
  end;
end;

function TTopazXTypeFloatRange.Compare(AThisTyped, AAnother: TTopazXObject
  ): TValueRelationship;
begin
  case AAnother.TargetType.Kind of
    okByte, okWord, okLongWord, okQWord:
      Result := CompareValue(AsValue(AThisTyped), TTopazXTypeNatural(AAnother.TargetType).AsLongNatural(AAnother));
    okShortInt, okSmallInt, okLongInt, okInt64:
      Result := CompareValue(AsValue(AThisTyped), TTopazXTypeInteger(AAnother.TargetType).AsLongInteger(AAnother));
    okSingle, okDouble, okCurrency:
      Result := CompareValue(AsValue(AThisTyped), TTopazXTypeFloat(AAnother.TargetType).AsDouble(AAnother));
    okBoolean:
      Result := CompareValue(AsValue(AThisTyped), Ord(TTopazXTypeBoolean(AAnother.TargetType).AsBoolean(AAnother)));
    okChar, okWideChar:
      Result := CompareValue(AsValue(AThisTyped), Ord(TTopazXTypeChar(AAnother.TargetType).AsChar(AAnother)));
    okEnum:
      Result := CompareValue(AsValue(AThisTyped), TTopazXTypeEnum(AAnother.TargetType).AsValue(AAnother));
    okRange: begin
      if AAnother.TargetType is TTopazXTypeIntegerRange then
        Result := CompareValue(AsValue(AThisTyped), TTopazXTypeIntegerRange(AAnother.TargetType).AsValue(AAnother))
      else if AAnother.TargetType is TTopazXTypeFloatRange then
        Result := CompareValue(AsValue(AThisTyped), TTopazXTypeFloatRange(AAnother.TargetType).AsValue(AAnother))
      else if AAnother.TargetType is TTopazXTypeCharRange then
        Result := CompareValue(AsValue(AThisTyped), Ord(TTopazXTypeCharRange(AAnother.TargetType).AsValue(AAnother)))
      else Result := -1;
    end;
    else Result := -1;
  end;
end;

{ TTopazXTypeCharRange }

constructor TTopazXTypeCharRange.Create(const AFrom, ATo: WideChar;
  ACustomName: TTopazSourceString);
begin
  inherited Create(AFrom, ATo, ACustomName);

  FValuesKind := okWideChar;
end;

function TTopazXTypeCharRange.CompatibileWith(const AType: TTopazXType):
  TTopazXTypeCompabilityLevel;
begin
  if Kind = AType.Kind then
    Result := tclExact
  else if AType.Kind in [okChar..okPWideChar] then
    Result := tclSimilar
  else Result := tclDifferent;
end;

function TTopazXTypeCharRange.Name: TTopazSourceString;
begin
  if FCustomName <> '' then exit;
  Result := 'RANGE(#' + IntToStr(Ord(FValueFrom)) + ', #' + IntToStr(Ord(FValueTo)) {%H-}+ ')';
end;

function TTopazXTypeCharRange.AsString(AObject: TTopazXObject; var ASeen:
  TTopazXObjectArray): UnicodeString;
begin
  Result := PWideChar(AObject.FData)^;
end;

function TTopazXTypeCharRange.Cast(AObject: TTopazXObject; AType: TTopazXType;
  out ACasted: TTopazXObject): Boolean;

  procedure DoCancel; inline;
  begin
    ACasted.Free;
    ACasted := nil;
    Result := false;
  end;

var
  v: WideChar;
begin
  Result := true;
  ACasted := TTopazXObject.Create(AType);
  v := AsValue(AObject);

  case AType.Kind of
    okByte:
      TTopazXTypeNatural(AType).UpdateValueTiny(ACasted, Ord(v));
    okWord:
      TTopazXTypeNatural(AType).UpdateValueSmall(ACasted, Ord(v));
    okLongWord:
      TTopazXTypeNatural(AType).UpdateValueNormal(ACasted, Ord(v));
    okQWord:
      TTopazXTypeNatural(AType).UpdateValueLong(ACasted, Ord(v));
    okShortInt:
      TTopazXTypeInteger(AType).UpdateValueTiny(ACasted, Ord(v));
    okSmallInt:
      TTopazXTypeInteger(AType).UpdateValueSmall(ACasted, Ord(v));
    okLongInt:
      TTopazXTypeInteger(AType).UpdateValueNormal(ACasted, Ord(v));
    okInt64:
      TTopazXTypeInteger(AType).UpdateValueLong(ACasted, Ord(v));
    okSingle:
      TTopazXTypeFloat(AType).UpdateValueSingle(ACasted, Ord(v));
    okDouble:
      TTopazXTypeFloat(AType).UpdateValueDouble(ACasted, Ord(v));
    okCurrency:
      TTopazXTypeFloat(AType).UpdateValueCurrency(ACasted, Ord(v));
    okBoolean:
      TTopazXTypeBoolean(AType).UpdateValue(ACasted, v <> #0);
    okChar:
      TTopazXTypeChar(AType).UpdateValueChar(ACasted, v);
    okWideChar:
      TTopazXTypeChar(AType).UpdateValueWideChar(ACasted, v);
    okEnum:
      TTopazXTypeEnum(AType).UpdateValue(ACasted, Ord(v));
    okRange: begin
      if AType is TTopazXTypeIntegerRange then
        TTopazXTypeIntegerRange(AType).UpdateValue(ACasted, Ord(v))
      else if AType is TTopazXTypeFloatRange then
        TTopazXTypeFloatRange(AType).UpdateValue(ACasted, Ord(v))
      else if AType is TTopazXTypeCharRange then
        TTopazXTypeCharRange(AType).UpdateValue(ACasted, v)
      else if AType is TTopazXTypeStringRange then
        TTopazXTypeStringRange(AType).UpdateValue(ACasted, v)
      else DoCancel;
    end;
    okAnsiString:
      TTopazXTypeString(AType).UpdateValueAnsi(ACasted, v{%H-});
    okWideString:
      TTopazXTypeString(AType).UpdateValueWide(ACasted, v);
    okRawByteString:
      if TTopazXTypeString(AType).Coding = tscCustom then
        TTopazXTypeString(AType).UpdateValueCustom(ACasted, v{%H-})
      else
        TTopazXTypeString(AType).UpdateValueRaw(ACasted, v{%H-});
    okUnicodeString:
      TTopazXTypeString(AType).UpdateValueUnicode(ACasted, v);
    okPChar:
      TTopazXTypeCString(AType).UpdateValueCString(ACasted, PChar(v + ''));
    okPWideChar:
      TTopazXTypeCString(AType).UpdateValueCWideString(ACasted, PWideChar(v + ''));
    else DoCancel;
  end;
end;

function TTopazXTypeCharRange.Compare(AThisTyped, AAnother: TTopazXObject
  ): TValueRelationship;
var
  seen: TTopazXObjectArray = nil;
begin
  case AAnother.TargetType.Kind of
    okByte, okWord, okLongWord, okQWord:
      Result := CompareValue(Ord(AsValue(AThisTyped)), Int64(TTopazXTypeNatural(AAnother.TargetType).AsLongNatural(AAnother)));
    okShortInt, okSmallInt, okLongInt, okInt64:
      Result := CompareValue(Ord(AsValue(AThisTyped)), TTopazXTypeInteger(AAnother.TargetType).AsLongInteger(AAnother));
    okSingle, okDouble, okCurrency:
      Result := CompareValue(Ord(AsValue(AThisTyped)), TTopazXTypeFloat(AAnother.TargetType).AsDouble(AAnother));
    okBoolean:
      Result := CompareValue(Ord(AsValue(AThisTyped)), Ord(TTopazXTypeBoolean(AAnother.TargetType).AsBoolean(AAnother)));
    okChar, okWideChar:
      Result := CompareValue(Ord(AsValue(AThisTyped)), Ord(TTopazXTypeChar(AAnother.TargetType).AsChar(AAnother)));
    okEnum:
      Result := CompareValue(Ord(AsValue(AThisTyped)), TTopazXTypeEnum(AAnother.TargetType).AsValue(AAnother));
    okRange: begin
      if AAnother.TargetType is TTopazXTypeIntegerRange then
        Result := CompareValue(Ord(AsValue(AThisTyped)), TTopazXTypeIntegerRange(AAnother.TargetType).AsValue(AAnother))
      else if AAnother.TargetType is TTopazXTypeFloatRange then
        Result := CompareValue(Ord(AsValue(AThisTyped)), TTopazXTypeFloatRange(AAnother.TargetType).AsValue(AAnother))
      else if AAnother.TargetType is TTopazXTypeCharRange then
        Result := CompareValue(Ord(AsValue(AThisTyped)), Ord(TTopazXTypeCharRange(AAnother.TargetType).AsValue(AAnother)))
      else Result := UnicodeCompareSign(AsString(AThisTyped, seen), AAnother.TargetType.AsString(AAnother, seen));
    end;
    okAnsiString, okWideString, okRawByteString, okUnicodeString, okPChar, okPWideChar:
      Result := UnicodeCompareSign(AsString(AThisTyped, seen), AAnother.TargetType.AsString(AAnother, seen));
    else Result := -1;
  end;
end;

{ TTopazXTypeStringRange }

procedure TTopazXTypeStringRange.DoUpdateValue(AObject: TTopazXObject;
  const AValue: UnicodeString);
begin
  UnicodeString(AObject.FData) := AValue;
end;

constructor TTopazXTypeStringRange.Create(const AFrom, ATo: UnicodeString;
  ACustomName: TTopazSourceString);
begin
  inherited Create(AFrom, ATo, ACustomName);

  FValuesKind := okUnicodeString;
end;

function TTopazXTypeStringRange.CompatibileWith(const AType: TTopazXType):
  TTopazXTypeCompabilityLevel;
begin
  if Kind = AType.Kind then
    Result := tclExact
  else if AType.Kind in [okAnsiString..okPWideChar] then
    Result := tclSimilar
  else Result := tclDifferent;
end;

function TTopazXTypeStringRange.Name: TTopazSourceString;
begin
  if FCustomName <> '' then exit;
  Result := 'RANGE("' + FValueFrom + '", "' + FValueTo + '")';
end;

function TTopazXTypeStringRange.AsString(AObject: TTopazXObject; var ASeen:
  TTopazXObjectArray): UnicodeString;
begin
  Result := UnicodeString(AObject.FData);
end;

function TTopazXTypeStringRange.CopyData(AObject: TTopazXObject): Pointer;
begin
  Result := nil;
  UnicodeString(Result) := UnicodeString(AObject.FData);
end;

procedure TTopazXTypeStringRange.InitializeObject(AObject: TTopazXObject);
begin
  UnicodeString(AObject.FData) := '';
end;

procedure TTopazXTypeStringRange.FinalizeObject(AObject: TTopazXObject);
begin
  UnicodeString(AObject.FData) := '';
end;

function TTopazXTypeStringRange.Cast(AObject: TTopazXObject;
  AType: TTopazXType; out ACasted: TTopazXObject): Boolean;

  procedure DoCancel; inline;
  begin
    ACasted.Free;
    ACasted := nil;
    Result := false;
  end;

var
  v: UnicodeString;
  seen: TTopazXObjectArray = nil;
begin
  Result := true;
  ACasted := TTopazXObject.Create(AType);
  v := AsString(AObject, seen);

  case AType.Kind of
    okByte:
      TTopazXTypeNatural(AType).UpdateValueTiny(ACasted, StrToUInt64Def(v{%H-}, 0));
    okWord:
      TTopazXTypeNatural(AType).UpdateValueSmall(ACasted, StrToUInt64Def(v{%H-}, 0));
    okLongWord:
      TTopazXTypeNatural(AType).UpdateValueNormal(ACasted, StrToUInt64Def(v{%H-}, 0));
    okQWord:
      TTopazXTypeNatural(AType).UpdateValueLong(ACasted, StrToUInt64Def(v{%H-}, 0));
    okShortInt:
      TTopazXTypeInteger(AType).UpdateValueTiny(ACasted, StrToInt64Def(v{%H-}, 0));
    okSmallInt:
      TTopazXTypeInteger(AType).UpdateValueSmall(ACasted, StrToInt64Def(v{%H-}, 0));
    okLongInt:
      TTopazXTypeInteger(AType).UpdateValueNormal(ACasted, StrToInt64Def(v{%H-}, 0));
    okInt64:
      TTopazXTypeInteger(AType).UpdateValueLong(ACasted, StrToInt64Def(v{%H-}, 0));
    okSingle:
      TTopazXTypeFloat(AType).UpdateValueSingle(ACasted, StrToFloatDef(v{%H-}, 0, TopazVMFormatSettings));
    okDouble:
      TTopazXTypeFloat(AType).UpdateValueDouble(ACasted, StrToFloatDef(v{%H-}, 0, TopazVMFormatSettings));
    okCurrency:
      TTopazXTypeFloat(AType).UpdateValueCurrency(ACasted, StrToFloatDef(v{%H-}, 0, TopazVMFormatSettings));
    okBoolean:
      TTopazXTypeBoolean(AType).UpdateValue(ACasted, v <> '');
    okChar:
      TTopazXTypeChar(AType).UpdateValueChar(ACasted, TopazCharAt(v, 1));
    okWideChar:
      TTopazXTypeChar(AType).UpdateValueWideChar(ACasted, TopazCharAt(v, 1));
    okEnum:
      TTopazXTypeEnum(AType).UpdateValue(ACasted, StrToInt64Def(v{%H-}, 0));
    okRange: begin
      if AType is TTopazXTypeIntegerRange then
        TTopazXTypeIntegerRange(AType).UpdateValue(ACasted, StrToInt64Def(v{%H-}, 0))
      else if AType is TTopazXTypeFloatRange then
        TTopazXTypeFloatRange(AType).UpdateValue(ACasted, StrToFloatDef(v{%H-}, 0, TopazVMFormatSettings))
      else if AType is TTopazXTypeCharRange then
        TTopazXTypeCharRange(AType).UpdateValue(ACasted, TopazCharAt(v, 1))
      else if AType is TTopazXTypeStringRange then
        TTopazXTypeStringRange(AType).UpdateValue(ACasted, v)
      else DoCancel;
    end;
    okAnsiString:
      TTopazXTypeString(AType).UpdateValueAnsi(ACasted, v{%H-});
    okWideString:
      TTopazXTypeString(AType).UpdateValueWide(ACasted, v);
    okRawByteString:
      if TTopazXTypeString(AType).Coding = tscCustom then
        TTopazXTypeString(AType).UpdateValueCustom(ACasted, v{%H-})
      else
        TTopazXTypeString(AType).UpdateValueRaw(ACasted, v{%H-});
    okUnicodeString:
      TTopazXTypeString(AType).UpdateValueUnicode(ACasted, v);
    okPChar:
      TTopazXTypeCString(AType).UpdateValueCString(ACasted, PChar(AnsiString(v)));
    okPWideChar:
      TTopazXTypeCString(AType).UpdateValueCWideString(ACasted, PWideChar(v));
    else DoCancel;
  end;
end;

function TTopazXTypeStringRange.ObjectHash(AObject: TTopazXObject): UInt64;
begin
  Result := TopazHash(AObject.FData, ByteLength(AsValue(AObject)));
end;

function TTopazXTypeStringRange.Compare(AThisTyped, AAnother: TTopazXObject
  ): TValueRelationship;
var
  seen: TTopazXObjectArray = nil;
begin
  case AAnother.TargetType.Kind of
    okChar, okWideChar:
      Result := UnicodeCompareSign(AsString(AThisTyped, seen), TTopazXTypeChar(AAnother.TargetType).AsChar(AAnother));
    okRange: begin
      if AAnother.TargetType is TTopazXTypeStringRange then
        Result := UnicodeCompareSign(AsString(AThisTyped, seen), AAnother.TargetType.AsString(AAnother, seen))
      else if AAnother.TargetType is TTopazXTypeCharRange then
        Result := UnicodeCompareSign(AsString(AThisTyped, seen), TTopazXTypeCharRange(AAnother.TargetType).AsValue(AAnother))
      else Result := -1;
    end;
    okAnsiString, okWideString, okRawByteString, okUnicodeString, okPChar, okPWideChar:
      Result := UnicodeCompareSign(AsString(AThisTyped, seen), AAnother.TargetType.AsString(AAnother, seen));
    else Result := -1;
  end;
end;

{ TTopazXTypeEnumElement }

constructor TTopazXTypeEnumElement.Create(const AValue: Int64;
  const ANameHash: UInt32);
begin
  NameHash := ANameHash;
  Value := AValue;
end;

class operator TTopazXTypeEnumElement.=(A, B: TTopazXTypeEnumElement): Boolean;
begin
  Result := A.Value = B.Value;
end;

function TTopazXTypeEnumElement.IsSmaller(A: TTopazXTypeEnumElement;
  const AParams: array of Pointer): Boolean;
begin
  Result := Self.Value < A.Value;
end;

{ TTopazXTypeEnumElements }

function TTopazXTypeEnumElements.CompareElements(const A,
  B: TTopazXTypeEnumElement): TValueSign;
begin
  if A.Value < B.Value then
    Result := -1
  else if A.Value > B.Value then
    Result := 1
  else Result := 0;
end;

procedure TTopazXTypeEnumElements.Add(const AItem: TTopazXTypeEnumElement);
begin
  inherited Add(AItem);

  TTopazArraySorter.specialize Sort<TTopazXTypeEnumElement>(FArray, []);
  FHashCache := TopazHash(@FArray[0], Length(FArray) * SizeOf(FArray[0]));
end;

function TTopazXTypeEnumElements.FindByValue(const AValue: Int64; out
  ANameHash: UInt32): Boolean;
var
  id: SizeInt;
begin
  id := QuickFind(TTopazXTypeEnumElement.Create(AValue), @CompareElements);
  Result := id > 0;

  if Result then
    ANameHash := FArray[id].NameHash;
end;

function TTopazXTypeEnumElements.FindByName(const ANameHash: UInt32; out
  AValue: Int64): Boolean;
var
  id: SizeInt;
begin
  Result := false;

  for id := Low(FArray) to High(FArray) do
    if FArray[id].NameHash = ANameHash then begin
      AValue := FArray[id].Value;
      exit(true);
    end;
end;

{ TTopazXTypeEnum }

constructor TTopazXTypeEnum.Create(const AName: TTopazSourceString);
begin
  inherited Create;

  FKind := okEnum;

  FElements := TTopazXTypeEnumElements.Create();
  FCustomName := TopazUpperCase(AName);
end;

destructor TTopazXTypeEnum.Destroy;
begin
  FElements.Free;

  inherited Destroy;
end;

function TTopazXTypeEnum.CreateObject(const AValue: Int64; AIsLiteral: Boolean
  ): TTopazXObject;
begin
  Result := TTopazXObject.Create(Self);
  UpdateValue(Result, AValue);
  Result.FIsLiteral := AIsLiteral;
end;

function TTopazXTypeEnum.CheckValue(AValue: Int64): Int64;
var
  dummy: UInt32;
begin
  Result := AValue;

  if not FElements.FindByValue(AValue, dummy) then
    Result := FElements.Item[0].Value;
end;

procedure TTopazXTypeEnum.UpdateValue(AObject: TTopazXObject;
  AValue: Int64);
begin
  AValue := CheckValue(AValue);
  PInt64(AObject.FData)^ := AValue;
end;

function TTopazXTypeEnum.AsValue(AObject: TTopazXObject): Int64;
begin
  Result := PInt64(AObject.FData)^;
end;

function TTopazXTypeEnum.CompatibileWith(const AType: TTopazXType):
  TTopazXTypeCompabilityLevel;
begin
  if (AType.Kind = okEnum) and (Elements.HashCache = TTopazXTypeEnum(AType).Elements.HashCache) then
    Result := tclExact
  else Result := tclDifferent;
end;

function TTopazXTypeEnum.CopyData(AObject: TTopazXObject): Pointer;
var
  ptr: PInt64 absolute Result;
begin
  ptr := nil;
  if not Assigned(AObject.FData) then exit;

  New(ptr);
  ptr^ := PInt64(AObject.FData)^;
end;

function TTopazXTypeEnum.AsString(AObject: TTopazXObject; var ASeen:
  TTopazXObjectArray): UnicodeString;
begin
  Result := {%H-}IntToStr(PInt64(AObject.FData)^);
end;

function TTopazXTypeEnum.Name: TTopazSourceString;
begin
  Result := FCustomName;
end;

procedure TTopazXTypeEnum.InitializeObject(AObject: TTopazXObject);
var
  ptr: PInt64;
begin
  New(ptr);
  AObject.FData := ptr;
  ptr^ := FElements.Item[0].Value;
end;

procedure TTopazXTypeEnum.FinalizeObject(AObject: TTopazXObject);
var
  ptr: PInt64;
begin
  ptr := AObject.FData;
  Dispose(ptr);
  AObject.FData := nil;
end;

function TTopazXTypeEnum.TypeSize: SizeInt;
begin
  Result := SizeOf(Int64);
end;

function TTopazXTypeEnum.Cast(AObject: TTopazXObject; AType: TTopazXType; out
  ACasted: TTopazXObject): Boolean;

  procedure DoCancel; inline;
  begin
    ACasted.Free;
    ACasted := nil;
    Result := false;
  end;

var
  v: Int64;
begin
  Result := true;
  ACasted := TTopazXObject.Create(AType);
  v := AsValue(AObject);

  case AType.Kind of
    okByte:
      TTopazXTypeNatural(AType).UpdateValueTiny(ACasted, v);
    okWord:
      TTopazXTypeNatural(AType).UpdateValueSmall(ACasted, v);
    okLongWord:
      TTopazXTypeNatural(AType).UpdateValueNormal(ACasted, v);
    okQWord:
      TTopazXTypeNatural(AType).UpdateValueLong(ACasted, v);
    okShortInt:
      TTopazXTypeInteger(AType).UpdateValueTiny(ACasted, v);
    okSmallInt:
      TTopazXTypeInteger(AType).UpdateValueSmall(ACasted, v);
    okLongInt:
      TTopazXTypeInteger(AType).UpdateValueNormal(ACasted, v);
    okInt64:
      TTopazXTypeInteger(AType).UpdateValueLong(ACasted, v);
    okSingle:
      TTopazXTypeFloat(AType).UpdateValueSingle(ACasted, v);
    okDouble:
      TTopazXTypeFloat(AType).UpdateValueDouble(ACasted, v);
    okCurrency:
      TTopazXTypeFloat(AType).UpdateValueCurrency(ACasted, v);
    okBoolean:
      TTopazXTypeBoolean(AType).UpdateValue(ACasted, v <> 0);
    okChar:
      TTopazXTypeChar(AType).UpdateValueChar(ACasted, Char(v));
    okWideChar:
      TTopazXTypeChar(AType).UpdateValueWideChar(ACasted, WideChar(v));
    okEnum:
      TTopazXTypeEnum(AType).UpdateValue(ACasted, v);
    okRange: begin
      if AType is TTopazXTypeIntegerRange then
        TTopazXTypeIntegerRange(AType).UpdateValue(ACasted, v)
      else if AType is TTopazXTypeFloatRange then
        TTopazXTypeFloatRange(AType).UpdateValue(ACasted, v)
      else if AType is TTopazXTypeCharRange then
        TTopazXTypeCharRange(AType).UpdateValue(ACasted, WideChar(v))
      else if AType is TTopazXTypeStringRange then
        TTopazXTypeStringRange(AType).UpdateValue(ACasted, IntToStr(v){%H-})
      else DoCancel;
    end;
    okAnsiString:
      TTopazXTypeString(AType).UpdateValueAnsi(ACasted, IntToStr(v));
    okWideString:
      TTopazXTypeString(AType).UpdateValueWide(ACasted, IntToStr(v){%H-});
    okRawByteString:
      if TTopazXTypeString(AType).Coding = tscCustom then
        TTopazXTypeString(AType).UpdateValueCustom(ACasted, IntToStr(v))
      else
        TTopazXTypeString(AType).UpdateValueRaw(ACasted, IntToStr(v));
    okUnicodeString:
      TTopazXTypeString(AType).UpdateValueUnicode(ACasted, IntToStr(v){%H-});
    okPChar:
      TTopazXTypeCString(AType).UpdateValueCString(ACasted, PChar(IntToStr(v)));
    okPWideChar:
      TTopazXTypeCString(AType).UpdateValueCWideString(ACasted, PWideChar(IntToStr(v)));
    else DoCancel;
  end;
end;

function TTopazXTypeEnum.ObjectHash(AObject: TTopazXObject): UInt64;
begin
  Result := TopazHash(AObject.FData, SizeOf(Int64));
end;

function TTopazXTypeEnum.Compare(AThisTyped, AAnother: TTopazXObject
  ): TValueRelationship;
begin
  case AAnother.TargetType.Kind of
    okByte, okWord, okLongWord, okQWord:
      Result := CompareValue(AsValue(AThisTyped), Int64(TTopazXTypeNatural(AAnother.TargetType).AsLongNatural(AAnother)));
    okShortInt, okSmallInt, okLongInt, okInt64:
      Result := CompareValue(AsValue(AThisTyped), TTopazXTypeInteger(AAnother.TargetType).AsLongInteger(AAnother));
    okSingle, okDouble, okCurrency:
      Result := CompareValue(AsValue(AThisTyped), TTopazXTypeFloat(AAnother.TargetType).AsDouble(AAnother));
    okBoolean:
      Result := CompareValue(AsValue(AThisTyped), Ord(TTopazXTypeBoolean(AAnother.TargetType).AsBoolean(AAnother)));
    okChar, okWideChar:
      Result := CompareValue(AsValue(AThisTyped), Ord(TTopazXTypeChar(AAnother.TargetType).AsChar(AAnother)));
    okEnum:
      Result := CompareValue(AsValue(AThisTyped), TTopazXTypeEnum(AAnother.TargetType).AsValue(AAnother));
    okRange: begin
      if AAnother.TargetType is TTopazXTypeIntegerRange then
        Result := CompareValue(AsValue(AThisTyped), TTopazXTypeIntegerRange(AAnother.TargetType).AsValue(AAnother))
      else if AAnother.TargetType is TTopazXTypeFloatRange then
        Result := CompareValue(AsValue(AThisTyped), TTopazXTypeFloatRange(AAnother.TargetType).AsValue(AAnother))
      else if AAnother.TargetType is TTopazXTypeCharRange then
        Result := CompareValue(AsValue(AThisTyped), Ord(TTopazXTypeCharRange(AAnother.TargetType).AsValue(AAnother)))
      else Result := -1;
    end;
    else Result := -1;
  end;
end;

function TTopazXTypeEnum.CurrentKind: TTopazObjectKind;
begin
  Result := okInt64;
end;

{ TTopazXTypeArrayData }

function TTopazXTypeArrayData.GetElement(AID: SizeInt): TTopazXObject;
begin
  if (AID < 0) or (AID >= Length(FArray)) then
    Result := nil
  else
    Result := FArray[AID];
end;

function TTopazXTypeArrayData.GetSize: SizeInt;
begin
  Result := Length(FArray);
end;

procedure TTopazXTypeArrayData.SetElement(AID: SizeInt;
  const AValue: TTopazXObject);
begin
  if (AID < 0) or (AID >= Length(FArray)) then exit;

  FArray[AID].Disconnect;
  FArray[AID] := AValue;
  FArray[AID].Connect;
end;

constructor TTopazXTypeArrayData.Create(AObject: TTopazXObject);
begin
  inherited Create(AObject);

  FArray := nil;
  AObject.FData := @FArray;
end;

destructor TTopazXTypeArrayData.Destroy;
begin
  Clear;
  FHost.FData := nil;

  inherited Destroy;
end;

function TTopazXTypeArrayData.Clone(ANewHost: TTopazXObject
  ): TTopazXObjectTypData;
var
  dat: TTopazXTypeArrayData absolute Result;
  i: SizeInt;
begin
  Result := TTopazXTypeArrayData.Create(ANewHost);

  for i := 0 to Length(FArray) - 1 do
    dat.Add(FArray[i]);
end;

function TTopazXTypeArrayData.ExternalPointer: Pointer;
var
  tsize, i: SizeInt;
  ptr: Pointer;
begin
  tsize := TTopazXTypeArray(FHost.FTyp).ArrayType.TypeSize;
  GetMem(Result, tsize * Length(FArray));

  if not Assigned(Result) then
    exit;

  for i := 0 to Length(FArray) - 1 do begin
    ptr := Result + i * tsize;
    Move(FArray[i].FData^, ptr, tsize);
  end;
end;

procedure TTopazXTypeArrayData.Add(AObject: TTopazXObject);
begin
  SetLength(FArray, Length(FArray) + 1);
  FArray[High(FArray)] := AObject;
  AObject.Connect;
end;

procedure TTopazXTypeArrayData.Insert(AID: SizeInt; AObject: TTopazXObject);
begin
  System.Insert(AObject, FArray, AID);
  AObject.Connect;
end;

procedure TTopazXTypeArrayData.Remove(AID: SizeInt);
begin
  if (AID < 0) or (AID >= Length(FArray)) then exit;

  FArray[AID].Disconnect;
  System.Delete(FArray, AID, 1);
end;

procedure TTopazXTypeArrayData.Delete(AFrom, ATo: SizeInt);
var
  i: SizeInt;
begin
  if (AFrom < 0) or (AFrom >= Size) or (ATo < AFrom) then exit;
  if ATo >= Size then
    ATo := Length(FArray) - 1;
  if ATo - AFrom = 0 then begin
    Remove(AFrom);
    exit;
  end;

  for i := AFrom to ATo do
    FArray[i].Disconnect;

  System.Delete(FArray, AFrom, ATo - AFrom + 1);
end;

procedure TTopazXTypeArrayData.Resize(ASize: SizeInt);
var
  old, i: SizeInt;
  obj: TTopazXObject;
begin
  if ASize < 0 then exit;

  if ASize <= Length(FArray) then begin
    for i := ASize to Length(FArray) - 1 do
      FArray[i].Disconnect;

    SetLength(FArray, ASize);
  end else begin
    old := Length(FArray);
    SetLength(FArray, ASize);
    obj := FHost.FTyp.DefaultValue;
    obj.Connect;

    for i := old to ASize - 1 do begin
      FArray[i] := obj;
      obj.Connect;
    end;
  end;
end;

procedure TTopazXTypeArrayData.Clear;
begin
  Resize(0);
end;

function TTopazXTypeArrayData.AsString(var ASeen: TTopazXObjectArray):
  UnicodeString;
var
  i: SizeInt;
begin
  if IsObjectSeen(FHost, ASeen) then
    exit('[...]');

  SetLength(ASeen, Length(ASeen) + 1);
  ASeen[High(ASeen)] := FHost;

  Result := '[';

  for i := Low(FArray) to High(FArray) do begin
    if FArray[i].CoreObjectKind in [okChar..okPWideChar] then
      Result += '`';
    Result += FArray[i].AsString(ASeen);
    if FArray[i].CoreObjectKind in [okChar..okPWideChar] then
      Result += '`';

    if i < High(FArray) then
      Result += ', ';
  end;

  Result += ']';

  for i := Low(ASeen) to High(ASeen) do begin
    System.Delete(ASeen, i, 1);
    break;
  end;
end;

{ TTopazXTypeArray }

constructor TTopazXTypeArray.Create(AArrayType: TTopazXType);
begin
  inherited Create;

  FKind := okArray;

  FArrayType := AArrayType;
  FGetter := nil;
  FSetter := nil;
end;

destructor TTopazXTypeArray.Destroy;
begin
  if Assigned(FGetter) then
    FGetter.Free;
  if Assigned(FSetter) then
    FSetter.Free;

  inherited Destroy;
end;

function ArrayGetter(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  arrobj, idobj, obj: TTopazXObject;
  idtyp: TTopazXTypeInteger;
  dim, id: SizeInt;
begin
  Result := False;
  AResult := nil;

  if Length(AArguments) < 2 then
    exit;

  arrobj := AArguments[0];
  idtyp := TTopazXTypeInteger(AVM.GetGlobalType(TopazInbuiltBasicHashes[okInt64]));

  for dim := 1 to High(AArguments) do begin
    idobj := AArguments[dim];

    if idobj.Typ.CompatibileWith(idtyp) <> tclExact then
      if idobj.PerformCast(idtyp, obj) then begin
        idobj := obj;
        TTopazXVirtualMachine(AVM).GC.Add(idobj);
      end else exit;

    id := PInt64(idobj.FData)^;
    if id < 0 then
      id := TTopazXTypeArrayData(arrobj.TypData).Size - Abs(id);

    obj := TTopazXTypeArrayData(arrobj.TypData).GetElement(id);
    if not Assigned(obj) or ((dim < High(AArguments)) and (obj.Typ.CurrentKind <> okArray)) then
      exit;

    if dim < High(AArguments) then
      arrobj := obj
    else
      AResult := obj;
  end;

  Result := Assigned(AResult);
end;

function ArraySetter(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := False;
  // todo
end;

procedure TTopazXTypeArray.Setup;
var
  fproto: TTopazFunctionPrototype;
begin
  fproto.ReturnXType := FArrayType;
  fproto.Flags := [fpfInbuilt, fpfMethod, fpfVariadic];
  fproto.AddParam('SELF', TTopazFunctionPrototypeParamProperty.Create(Self, prfConst));
  fproto.AddParam('INDEX', TTopazFunctionPrototypeParamProperty.Create(FVM.GetGlobalType(TopazInbuiltBasicHashes[okInt64]), prfConst));
  fproto.UpdateHash;

  FGetter := TTopazXFunctionInbuiltOverload.Create(@ArrayGetter, Name + '[INDEX...]');
  FGetter.Prototype := fproto;

  FSetter := TTopazXFunctionInbuiltOverload.Create(@ArraySetter, Name + '(INDEX..., VALUE)');
  fproto.AddParam('VALUE', TTopazFunctionPrototypeParamProperty.Create(FArrayType, prfConst));
  fproto.ReturnXType := nil;
  fproto.UpdateHash;
  FSetter.Prototype := fproto;
end;

function TTopazXTypeArray.CompatibileWith(const AType: TTopazXType):
  TTopazXTypeCompabilityLevel;
begin
  if (Kind = AType.Kind) and (FArrayType.CompatibileWith(TTopazXTypeArray(AType).FArrayType) = tclExact) then
    Result := tclExact
  else Result := tclDifferent;
end;

function TTopazXTypeArray.AsString(AObject: TTopazXObject; var ASeen:
  TTopazXObjectArray): UnicodeString;
begin
  Result := TTopazXTypeArrayData(AObject.TypData).AsString(ASeen);
end;

function TTopazXTypeArray.Name: TTopazSourceString;
begin
  Result := inherited Name;

  if Result = '' then
    Result := 'ARRAY(' + FArrayType.Name + ')';
end;

procedure TTopazXTypeArray.InitializeObject(AObject: TTopazXObject);
begin
  AObject.TypData := TTopazXTypeArrayData.Create(AObject);
end;

procedure TTopazXTypeArray.FinalizeObject(AObject: TTopazXObject);
begin
  TTopazXTypeArrayData(AObject.TypData).Free;
end;

function TTopazXTypeArray.GetExternalPointer(AObject: TTopazXObject; out
  AFree: Boolean): Pointer;
begin
  Result := TTopazXTypeArrayData(AObject.TypData).ExternalPointer;
  AFree := true;
end;

function TTopazXTypeArray.TypeSize: SizeInt;
begin
  Result := SizeOf(Pointer);
end;

function TTopazXTypeArray.Cast(AObject: TTopazXObject; AType: TTopazXType; out
  ACasted: TTopazXObject): Boolean;
var
  i: SizeInt;
  sarrd, carrd: TTopazXTypeArrayData;
  obj: TTopazXObject;
begin
  Result := AType.Kind = okArray;
  ACasted := nil;

  if not Result then
    exit;

  ACasted := TTopazXObject.Create(AType);
  sarrd := TTopazXTypeArrayData(AObject.FTypData);
  carrd := TTopazXTypeArrayData(ACasted.FTypData);

  for i := 0 to sarrd.Size-1 do begin
    if sarrd[i].Typ.CompatibileWith(TTopazXTypeArray(AType).FArrayType) <> tclExact then begin
      if not sarrd[i].PerformCast(TTopazXTypeArray(AType).FArrayType, obj) then
        obj := DefaultValue;
    end else obj := sarrd[i];

    carrd.Add(obj);
    FVM.GC.Add(obj);
  end;
end;

function TTopazXTypeArray.ObjectHash(AObject: TTopazXObject): UInt64;
begin
  Result := TopazHash(AObject.FData, SizeOf(TTopazXObject) * TTopazXTypeArrayData(AObject.TypData).Size);
end;

function TTopazXTypeArray.GetPropertyIndexer(AGetter: Boolean
  ): TTopazXFunctionOverload;
begin
  case AGetter of
    False:
      Result := FSetter;
    True:
      Result := FGetter;
  end;
end;

procedure TTopazXTypeArray.SetObjectItems(AObject: TTopazXObject;
  AItems: TTopazXObjectArray);
var
  arrd: TTopazXTypeArrayData;
  obj: TTopazXObject;
  i: SizeInt;
begin
  if not Assigned(AObject) or (Length(AItems) < 1) then
    exit;

  arrd := TTopazXTypeArrayData(AObject.TypData);
  arrd.Resize(Length(AItems));

  for i := 0 to High(AItems) do begin
    if AItems[i].Typ.CompatibileWith(FArrayType) <> tclExact then begin
      if not AItems[i].PerformCast(FArrayType, obj) then begin
        obj := DefaultValue;
        AItems[i].Disconnect;
      end
    end else obj := AItems[i];

    arrd.SetElement(i, obj);
  end;
end;

{ TTopazXTypeMapDataEntry }

procedure TTopazXTypeMapDataEntry.Connect;
begin
  if Assigned(Key) then
    Key.Connect;
  if Assigned(Value) then
    Value.Connect;
end;

procedure TTopazXTypeMapDataEntry.Disconnect;
begin
  if Assigned(Key) then
    Key.Disconnect;
  if Assigned(Value) then
    Value.Disconnect;

  Key := nil;
  Value := nil;
end;

{ TTopazXTypeMapData }

function TTopazXTypeMapData.GetIndex(AObject: TTopazXObject): SizeInt;
begin
  if not Assigned(AObject) then
    Result := -1
  else
    Result := AObject.Typ.ObjectHash(AObject) and (FCapacity - 1);
end;

function TTopazXTypeMapData.GetElement(const AKey: TTopazXObject): TTopazXObject;
var
  id, dist: SizeInt;
begin
  Result := nil;
  id := GetIndex(AKey);
  dist := 0;

  if id < 0 then
    exit;

  while Assigned(FEntries[id].Key) do begin
    if (FEntries[id].Distance < dist) then
      exit(nil);

    if FEntries[id].Key.Compare(AKey) = 0 then
      exit(FEntries[id].Value);

    id := (id + 1) and (FCapacity - 1);
    Inc(dist);
  end;
end;

procedure TTopazXTypeMapData.SetElement(const AKey: TTopazXObject; AValue:
  TTopazXObject);
var
  id: SizeInt;
  cure, tmpe: TTopazXTypeMapDataEntry;
begin
  if not Assigned(AKey) or not Assigned(AValue) then
    exit;

  if (FLength * 100 div FCapacity) >= 85 then
    Resize;

  id := GetIndex(AKey);

  with cure do begin
    Key := AKey;
    Value := AValue;
    Distance := 0;
    Connect;
  end;

  while cure.Distance < FCapacity do begin
    if not Assigned(FEntries[id].Key) then begin
      FEntries[id] := cure;
      Inc(FLength);
      exit;
    end;

    if FEntries[id].Key.Compare(AKey) = 0 then begin
      FEntries[id].Value.Disconnect;
      FEntries[id].Value := AValue;
      exit;
    end;

    if FEntries[id].Distance < cure.Distance then begin
      tmpe := FEntries[id];
      FEntries[id] := cure;
      cure := tmpe;
    end;

    id := (id + 1) and (FCapacity - 1);
    Inc(cure.Distance);
  end;
end;

constructor TTopazXTypeMapData.Create(AObject: TTopazXObject);
begin
  inherited Create(AObject);

  FCapacity := 16;
  FLength := 0;
  SetLength(FEntries, FCapacity);

  AObject.FData := @FEntries;
end;

destructor TTopazXTypeMapData.Destroy;
begin
  Clear;
  FHost.FData := nil;

  inherited Destroy;
end;

function TTopazXTypeMapData.Clone(ANewHost: TTopazXObject): TTopazXObjectTypData;
var
  dat: TTopazXTypeMapData absolute Result;
  i: SizeInt;
begin
  Result := TTopazXTypeMapData.Create(ANewHost);

  for i := 0 to System.Length(FEntries) - 1 do
    if Assigned(FEntries[i].Key) then
      dat[FEntries[i].Key] := FEntries[i].Value;
end;

procedure TTopazXTypeMapData.Clear;
var
  i: SizeInt;
begin
  for i := 0 to High(FEntries) do begin
    if Assigned(FEntries[i].Key) then
      FEntries[i].Disconnect;

    FEntries[i].Key := nil;
    FEntries[i].Value := nil;
    FEntries[i].Distance := 0;
  end;

  FLength := 0;
end;

procedure TTopazXTypeMapData.Resize;
var
  i, id: SizeInt;
  e, tmp: TTopazXTypeMapDataEntry;
  oldentries: TTopazXTypeMapDataEntries;
begin
  oldentries := FEntries;
  FCapacity *= 2;
  SetLength(FEntries, FCapacity);
  FillChar(FEntries[0], FCapacity * SizeOf(TTopazXTypeMapDataEntry), 0);
  FLength := 0;

  for i := 0 to High(oldentries) do begin
    if not Assigned(oldentries[i].Key) then
      continue;

    e := oldentries[i];
    id := GetIndex(e.Key);
    e.Distance := 0;

    while e.Distance < FCapacity do begin
      if not Assigned(FEntries[id].Key) then begin
        FEntries[id] := e;
        Inc(FLength);
        break;
      end;

      if FEntries[id].Distance < e.Distance then begin
        tmp := FEntries[id];
        FEntries[id] := e;
        e := tmp;
      end;

      id := (id + 1) and (FCapacity - 1);
      Inc(e.Distance);
    end;
  end;
end;

procedure TTopazXTypeMapData.Remove(AKey: TTopazXObject);
var
  id, next: SizeInt;
begin
  id := GetIndex(AKey);

  if id < 0 then
    exit;

  while Assigned(FEntries[id].Key) do begin
    if FEntries[id].Key.Compare(AKey) = 0 then begin
      FEntries[id].Disconnect;
      FEntries[id].Key := nil;
      FEntries[id].Value := nil;
      FEntries[id].Distance := 0;
      Dec(FLength);

      next := (id + 1) and (FCapacity - 1);
      while Assigned(FEntries[next].Key) and (FEntries[next].Distance > 0) do begin
        FEntries[id] := FEntries[next];
        Dec(FEntries[id].Distance);
        FEntries[next].Key := nil;
        FEntries[next].Value := nil;
        FEntries[next].Distance := 0;

        id := next;
        next := (id + 1) and (FCapacity - 1);
      end;

      exit;
    end;

    id := (id + 1) and (FCapacity - 1);
  end;
end;

function TTopazXTypeMapData.AsString(var ASeen: TTopazXObjectArray):
  UnicodeString;
var
  i: SizeInt;
  pi: SizeInt = 0;
begin
  if IsObjectSeen(FHost, ASeen) then
    exit('#[...]');

  SetLength(ASeen, System.Length(ASeen) + 1);
  ASeen[High(ASeen)] := FHost;

  Result := '#[';

  for i := 0 to System.Length(FEntries) - 1 do begin
    if not Assigned(FEntries[i].Key) or not Assigned(FEntries[i].Value) then
      continue;

    if FEntries[i].Key.CoreObjectKind in [okChar..okPWideChar] then
      Result += '`';
    Result += FEntries[i].Key.AsString(ASeen);
    if FEntries[i].Key.CoreObjectKind in [okChar..okPWideChar] then
      Result += '`';

    Result += ': ';

    if FEntries[i].Value.CoreObjectKind in [okChar..okPWideChar] then
      Result += '`';
    Result += FEntries[i].Value.AsString(ASeen);
    if FEntries[i].Value.CoreObjectKind in [okChar..okPWideChar] then
      Result += '`';

    pi += 1;

    if pi < FLength then
      Result += ', ';
  end;

  Result += ']';

  for i := Low(ASeen) to High(ASeen) do begin
    Delete(ASeen, i, 1);
    break;
  end;
end;

{ TTopazXTypeMap }

constructor TTopazXTypeMap.Create(AKeyType, AValueType: TTopazXType);
begin
  inherited Create;

  FKind := okMap;

  FKeyType := AKeyType;
  FValueType := AValueType;
end;

destructor TTopazXTypeMap.Destroy;
begin
  if Assigned(FGetter) then
    FGetter.Free;
  if Assigned(FSetter) then
    FSetter.Free;

  inherited Destroy;
end;

function MapGetter(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  mapobj, idobj, obj: TTopazXObject;
  idtyp: TTopazXType;
begin
  Result := False;
  AResult := nil;

  if Length(AArguments) <> 2 then
    exit;

  mapobj := AArguments[0];
  idtyp := TTopazXTypeMap(mapobj.Typ).KeyType;
  idobj := AArguments[1];

  if idobj.Typ.CompatibileWith(idtyp) <> tclExact then
    if idobj.PerformCast(idtyp, obj) then begin
      idobj := obj;
      TTopazXVirtualMachine(AVM).GC.Add(idobj);
    end else exit;

  AResult := TTopazXTypeMapData(mapobj.TypData).GetElement(idobj);
  if not Assigned(AResult) then
    exit;

  Result := Assigned(AResult);
end;

function MapSetter(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := False;
  // todo
end;

procedure TTopazXTypeMap.Setup;
var
  fproto: TTopazFunctionPrototype;
begin
  fproto.ReturnXType := FValueType;
  fproto.Flags := [fpfInbuilt, fpfMethod];
  fproto.AddParam('SELF', TTopazFunctionPrototypeParamProperty.Create(Self, prfConst));
  fproto.AddParam('INDEX', TTopazFunctionPrototypeParamProperty.Create(FKeyType, prfConst));
  fproto.UpdateHash;

  FGetter := TTopazXFunctionInbuiltOverload.Create(@MapGetter, Name + '[INDEX]');
  FGetter.Prototype := fproto;

  FSetter := TTopazXFunctionInbuiltOverload.Create(@MapSetter, Name + '(INDEX, VALUE)');
  fproto.AddParam('VALUE', TTopazFunctionPrototypeParamProperty.Create(FValueType, prfConst));
  fproto.ReturnXType := nil;
  fproto.UpdateHash;
  FSetter.Prototype := fproto;
end;

function TTopazXTypeMap.CompatibileWith(const AType: TTopazXType):
  TTopazXTypeCompabilityLevel;
begin
  if (Kind = AType.Kind) and (FKeyType.CompatibileWith(TTopazXTypeMap(AType).FKeyType) = tclExact)
  and (FValueType.CompatibileWith(TTopazXTypeMap(AType).FValueType) = tclExact) then
    Result := tclExact
  else Result := tclDifferent;
end;

function TTopazXTypeMap.AsString(AObject: TTopazXObject; var ASeen:
  TTopazXObjectArray): UnicodeString;
begin
  Result := TTopazXTypeMapData(AObject.TypData).AsString(ASeen);
end;

function TTopazXTypeMap.Name: TTopazSourceString;
begin
  Result := inherited Name;

  if Result = '' then
    Result := 'MAP(' + FKeyType.Name + ', ' + FValueType.Name + ')';
end;

procedure TTopazXTypeMap.InitializeObject(AObject: TTopazXObject);
begin
  AObject.TypData := TTopazXTypeMapData.Create(AObject);
end;

procedure TTopazXTypeMap.FinalizeObject(AObject: TTopazXObject);
begin
  TTopazXTypeMapData(AObject.TypData).Free;
end;

function TTopazXTypeMap.GetExternalPointer(AObject: TTopazXObject; out AFree:
  Boolean): Pointer;
begin
  Result := AObject.FData;
  AFree := False;
end;

function TTopazXTypeMap.TypeSize: SizeInt;
begin
  Result := SizeOf(Pointer);
end;

function TTopazXTypeMap.ObjectHash(AObject: TTopazXObject): UInt64;
begin
  Result := TopazHash(AObject.FData, SizeOf(TTopazXTypeMapDataEntry) * TTopazXTypeMapData(AObject.TypData).Length);
end;

function TTopazXTypeMap.GetPropertyIndexer(AGetter: Boolean
  ): TTopazXFunctionOverload;
begin
  case AGetter of
    False:
      Result := FSetter;
    True:
      Result := FGetter;
  end;
end;

procedure TTopazXTypeMap.SetObjectItems(AObject: TTopazXObject;
  AItems: TTopazXObjectArray);
var
  mapd: TTopazXTypeMapData;
  i: SizeInt = 0;
  obj, objk, objv: TTopazXObject;
begin
  if not Assigned(AObject) or (Length(AItems) < 1) or (Length(AItems) mod 2 <> 0) then
    exit;

  mapd := TTopazXTypeMapData(AObject.TypData);

  while i < Length(AItems) do begin
    objk := AItems[i];
    objv := AItems[i + 1];

    if objk.Typ.CompatibileWith(FKeyType) <> tclExact then begin
      if objk.PerformCast(FKeyType, obj) then
        objk := obj
      else
        objk := FKeyType.DefaultValue;

      AItems[i].Disconnect;
    end;

    if objv.Typ.CompatibileWith(FValueType) <> tclExact then begin
      if objv.PerformCast(FValueType, obj) then
        objv := obj
      else
        objv := FValueType.DefaultValue;

      AItems[i + 1].Disconnect;
    end;

    mapd.SetElement(objk, objv);
    i += 2;
  end;
end;

{ TTopazXTypePointer }

constructor TTopazXTypePointer.Create;
begin
  inherited Create;

  FKind := okPointer;
end;

function TTopazXTypePointer.CompatibileWith(const AType: TTopazXType):
  TTopazXTypeCompabilityLevel;
begin
  if Kind = AType.Kind then
    Result := tclExact
  else Result := tclDifferent;
end;

function TTopazXTypePointer.CopyData(AObject: TTopazXObject): Pointer;
begin
  Result:=inherited CopyData(AObject);
end;

function TTopazXTypePointer.AsString(AObject: TTopazXObject; var ASeen:
  TTopazXObjectArray): UnicodeString;
begin
  Result := inherited AsString(AObject, ASeen);
end;

function TTopazXTypePointer.Name: TTopazSourceString;
begin
  Result := inherited Name;

  if Result = '' then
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

{ TTopazXTypeDelegateParam }

constructor TTopazXTypeDelegateParam.Create(AName: UInt32; AType: TTopazXType);
begin
  Name := AName;
  XType := AType;
end;

class operator TTopazXTypeDelegateParam.=(a, b: TTopazXTypeDelegateParam
  ): Boolean;
begin
  Result := (a.Name = b.Name) and (a.XType = b.XType);
end;

{ TTopazXTypeDelegateParams }

function TTopazXTypeDelegateParams.CompatibileWith(
  AParams: TTopazXTypeDelegateParams): Boolean;
var
  i: SizeInt;
begin
  Result := Size = AParams.Size;
  if not Result then exit;

  for i := 0 to Size-1 do
    if Item[i] <> AParams[i] then
      exit(false);
end;

function TTopazXTypeDelegateParams.StartCode: TTopazXRuntimeCode;
var
  i: SizeUInt;
begin
  Result := nil;

  for i := Low(FArray) to High(FArray) do begin
    SetLength(Result, Length(Result) + 1);
    //Result[High(Result)] := Ord(specialize IfThen<TTopazXVirtualCode>(FArray[i].XType.Kind = okReference, vcRef, vcConst));

    if FArray[i].XType.Kind = okReference then begin
      //SetLength(Result, Length(Result) + SizeOf(PtrUInt));
      //Move(, Result[Length(Result) - 1 - SizeOf(PtrUInt)]); //.....
    end else begin

    end;
  end;
end;

{ TTopazXTypeDelegate }

constructor TTopazXTypeDelegate.Create;
begin
  inherited Create;

  FKind := okDelegate;

  FParams := TTopazXTypeDelegateParams.Create();
end;

destructor TTopazXTypeDelegate.Destroy;
begin
  FParams.Free;

  inherited Destroy;
end;

function TTopazXTypeDelegate.CompatibileWith(const AType: TTopazXType):
  TTopazXTypeCompabilityLevel;
var
  typ: TTopazXTypeDelegate absolute AType;
begin
  if (Kind = AType.Kind) and (Params.CompatibileWith(typ.Params)) then
    Result := tclExact
  else Result := tclDifferent;
end;

function TTopazXTypeDelegate.CopyData(AObject: TTopazXObject): Pointer;
begin
  Result := inherited CopyData(AObject);
end;

function TTopazXTypeDelegate.AsString(AObject: TTopazXObject; var ASeen:
  TTopazXObjectArray): UnicodeString;
begin
  Result := inherited AsString(AObject, ASeen);
end;

function TTopazXTypeDelegate.Name: TTopazSourceString;
begin
  Result := inherited Name;

  if Result = '' then
    Result := 'DELEGATE';
end;

procedure TTopazXTypeDelegate.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);

  AObject.FData := nil;
end;

procedure TTopazXTypeDelegate.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.FData := nil;

  inherited FinalizeObject(AObject);
end;

function TTopazXTypeDelegate.TypeSize: SizeInt;
begin
  Result := SizeOf(Pointer);
end;

{ TTopazXTypeRecordField }

constructor TTopazXTypeRecordField.Create(ANameHash: UInt32; AType: TTopazXType;
  ASize: SizeInt);
begin
  IsAnonymous := False;
  NameHash := ANameHash;
  XType := AType;
  Size := ASize;
  Offset := 0;
end;

constructor TTopazXTypeRecordField.Create(ANameHash: UInt32; AFields: array of
  TTopazXTypeRecordField);
var
  i: SizeInt;
begin
  IsAnonymous := True;
  NameHash := ANameHash;
  Offset := 0;
  Size := Length(AFields);

  if Size > 0 then
    Fields := AllocMem(Size * SizeOf(TTopazXTypeRecordField))
  else
    Fields := nil;

  for i := 0 to Length(AFields) - 1 do
    Fields[i] := AFields[i];
end;

procedure TTopazXTypeRecordField.Finalize;
begin
  if not IsAnonymous then
    exit;

  if Size > 0 then
    FreeMem(Fields);

  Size := 0;
end;

function TTopazXTypeRecordField.FullSize: SizeInt;
var
  i: SizeInt;
begin
  Result := 0;

  if IsAnonymous then
    for i := 0 to Size - 1 do
      Result += Fields[i].FullSize
  else
    Result := XType.TypeSize * Size;
end;

{ TTopazXTypeRecord }

constructor TTopazXTypeRecord.Create(AName: UnicodeString; AIsUnion: Boolean);
begin
  inherited Create;

  if AIsUnion then
    FKind := okUnion
  else
    FKind := okRecord;

  FCustomName := TopazUpperCase(AName);
  FFields := nil;
end;

destructor TTopazXTypeRecord.Destroy;
var
  i: SizeInt;
begin
  for i := Low(FFields) to High(FFields) do
    FFields[i].Finalize;

  inherited Destroy;
end;

function TTopazXTypeRecord.IsUnion: Boolean;
begin
  Result := FKind = okUnion;
end;

procedure TTopazXTypeRecord.AddField(AField: TTopazXTypeRecordField);
begin
  SetLength(FFields, Length(FFields) + 1);
  FFields[High(FFields)] := AField;

  if (FKind = okRecord) and (Length(FFields) > 1) then
    FFields[High(FFields)].Offset := FFields[High(FFields) - 1].Offset + FFields[High(FFields) - 1].FullSize;
end;

function TTopazXTypeRecord.CopyData(AObject: TTopazXObject): Pointer;
begin
  Result := inherited CopyData(AObject);
end;

function TTopazXTypeRecord.CompatibileWith(const AType: TTopazXType):
  TTopazXTypeCompabilityLevel;
begin
  if (FKind = AType.FKind) and (FCustomName = AType.FCustomName) and (TypeSize = AType.TypeSize) then
    Result := tclExact
  else
    Result := tclDifferent;
end;

function TTopazXTypeRecord.AsString(AObject: TTopazXObject; var ASeen:
  TTopazXObjectArray): UnicodeString;
begin
  Result := inherited AsString(AObject, ASeen);
end;

procedure TTopazXTypeRecord.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);

  AObject.FData := AllocMem(TypeSize);
end;

procedure TTopazXTypeRecord.FinalizeObject(AObject: TTopazXObject);
begin
  FreeMemAndNil(AObject.FData);

  inherited FinalizeObject(AObject);
end;

function TTopazXTypeRecord.TypeSize: SizeInt;
var
  i: Integer;
begin
  Result := 0;

  if Length(FFields) < 1 then
    exit;

  if FKind = okRecord then
    exit(FFields[High(FFields)].Offset + FFields[High(FFields)].FullSize);

  for i := Low(FFields) to High(FFields) do
    Result := Max(Result, FFields[i].FullSize);
end;

{ TTopazXTypeInterface }

constructor TTopazXTypeInterface.Create(AIID: TGUID;
  AParent: TTopazXTypeInterface);
begin
  inherited Create;

  FKind := okInstance;

  FParent := AParent;
  FIID := AIID;
  FMethodPrototypes := nil;
end;

destructor TTopazXTypeInterface.Destroy;
begin
  //FMethodPrototypes.Free;

  inherited Destroy;
end;

procedure TTopazXTypeInterface.AddMethodProrotype(AName: UnicodeString; AProto:
  PTopazFunctionPrototype);
begin
  AName := TopazUpperCase(AName);

end;

{ TTopazXTypeClass }

function TTopazXTypeClass.GetVMT: PTopazVMT;
begin
  Result := @FVMT;
end;

constructor TTopazXTypeClass.Create(constref AVMT: TTopazVMT);
var
  fproto: TTopazFunctionPrototype;
begin
  inherited Create;

  FKind := okInstance;

  FVMT := AVMT;

  with FVMT.Methods.CodePtr do begin
    QueryInterface := @QueryInterfaceProc;
    AddRef := @AddRefProc;
    Release := @ReleaseProc;
  end;

  //fproto. ...
  fproto.UpdateHash;
  with FVMT.Interfaces[0].RTTI[0] do begin
    Create('QUERYINTERFACE');
    AddOverload(FVM.FunctionPrototype[fproto.HashCache], FVMT.Methods.CodePtr.QueryInterface);
  end;
  //...
end;

{ TTopazXTypeMetaClass }

constructor TTopazXTypeMetaClass.Create(const AOfClass: TTopazXTypeClass);
begin
  inherited Create;

  FKind := okMetaClass;

  FOfClass := AOfClass;
end;

{ TTopazXObject }

function TTopazXObject.GetTargetType: TTopazXType;
begin
  Result := FTyp.WithoutAlias;

  if Result.IsAuto and Assigned(FTypData) then
    Result := TTopazXTypeAutoData(FTypData).FType.WithoutAlias;
end;

function TTopazXObject.GetTypData: TTopazXObjectTypData;
begin
  if FTyp.IsAuto and Assigned(FTypData) then
    Result := TTopazXTypeAutoData(FTypData).TypeData
  else
    Result := FTypData;
end;

procedure TTopazXObject.SetTypData(AValue: TTopazXObjectTypData);
begin
  if FTyp.IsAuto and Assigned(FTypData) then
    TTopazXTypeAutoData(FTypData).TypeData := AValue
  else
    FTypData := AValue;
end;

constructor TTopazXObject.Create(ATyp: TTopazXType; AIsLiteral: Boolean);
begin
  inherited Create;

  FData := nil;
  FTyp := ATyp;
  FTypData := nil;
  FIsLiteral := AIsLiteral;

  if Assigned(FTyp) then
    FTyp.InitializeObject(Self);
end;

destructor TTopazXObject.Destroy;
begin
  if Assigned(FTyp) then
    FTyp.FinalizeObject(Self);

  inherited Destroy;
end;

function TTopazXObject.CopyData: Pointer;
begin
  Result := nil;
  if not Assigned(FTyp) then exit;

  Result := FTyp.CopyData(Self);
end;

function TTopazXObject.CopyTypData(AObject: TTopazXObject
  ): TTopazXObjectTypData;
begin
  Result := nil;
  if not Assigned(FTypData) then exit;

  Result := FTypData.Clone(AObject);
end;

procedure TTopazXObject.Assign(AFrom: Pointer; AType: TTopazXType);
begin
  FTyp.Assign(AFrom, Self, nil);
end;

function TTopazXObject.RawClone: TTopazXManagedObject;
begin
  Result := Clone();
end;

function TTopazXObject.Clone: TTopazXObject;
begin
  Result := TTopazXObject.Create(nil); // avoid init
  Result.FTyp := FTyp;
  Result.FData := CopyData();
  Result.FTypData := CopyTypData(Result);
  Result.FIsLiteral := FIsLiteral;
end;

function TTopazXObject.AsString(var ASeen: TTopazXObjectArray): UnicodeString;
begin
  Result := '';
  if not Assigned(FTyp) then exit;

  Result := FTyp.AsString(Self, ASeen);
end;

function TTopazXObject.LiteralHash: UInt32;
begin
  Result := inherited LiteralHash;

  if FIsLiteral and Assigned(FTyp) then
    Result := FTyp.ObjectHash(Self);
end;

function TTopazXObject.ObjectKind: TTopazObjectKind;
begin
  Result := inherited ObjectKind;

  if Assigned(FTyp) then
    Result := FTyp.Kind;
end;

function TTopazXObject.CoreObjectKind: TTopazObjectKind;
begin
  Result := ObjectKind;

  if Assigned(FTyp) and FTyp.IsAuto then
    Result := TTopazXTypeAutoData(FTypData).Typ.Kind;
end;

function TTopazXObject.Compare(A: TTopazXManagedObject): TValueRelationship;
begin
  Result := Compare(TTopazXObject(A));
end;

function TTopazXObject.Compare(A: TTopazXObject): TValueRelationship;
begin
  if not Assigned(A) or not Assigned(FTyp) or not Assigned(A.FTyp) then
    Result := -1
  else
    Result := FTyp.Compare(Self, A);
end;

function TTopazXObject.PerformCast(AType: TTopazXType; out
  AResult: TTopazXObject): Boolean;
begin
  Result := False;

  if AType.IsAuto then begin
    AResult := TTopazXObject.Create(AType);
    if FTyp.Kind = okInstance then begin
      // todo
    end else begin
      if TTopazXTypeAutoData(AResult.FTypData).FType.Kind = okInstance then
        ; // todo: inst -> dec ref
      TTopazXTypeAutoData(AResult.FTypData).FType.FinalizeObject(AResult);
      AResult.FData := CopyData; // todo: inst -> inc ref
      TTopazXTypeAutoData(AResult.FTypData).FType := FTyp;
      TTopazXTypeAutoData(AResult.FTypData).FTypeData := CopyTypData(AResult);
    end;

    AResult.Connect;
    AType.FVM.GC.Add(AResult);
    Result := True;
  end else
    Result := FTyp.Cast(Self, AType, AResult);
end;

function TTopazXObject.PerformUnaryOperationEx(const AOperator:
  TTopazSourceTokenKind): TTopazXManagedObject;
var
  obj: TTopazXObject;
begin
  PerformUnaryOperation(AOperator, obj);
  Result := obj;
end;

function TTopazXObject.PerformBinaryOperationEx(AOther: TTopazXManagedObject;
  const AOperator: TTopazSourceTokenKind): TTopazXManagedObject;
var
  obj: TTopazXObject;
begin
  PerformBinaryOperation(TTopazXObject(AOther), AOperator, obj);
  Result := obj;
end;

procedure TTopazXObject.PerformUnaryOperation(
  const AOperator: TTopazSourceTokenKind; out AResult: TTopazXObject);
var
  kind: TTopazObjectKind;
begin
  AResult := nil;
  kind := FTyp.CurrentKind;

  if TopazInbuiltOperators.Results[AOperator, kind, okNone] = okNone then
    exit;

  AResult := TTopazXObject.Create(FTyp.FVM.BasicTypeByKind(TopazInbuiltOperators.Results[AOperator, kind, okNone]));
  TopazInbuiltOperators.Procs[AOperator, kind, okNone]([FData], AResult.FData);
end;

procedure TTopazXObject.PerformBinaryOperation(AOther: TTopazXObject;
  const AOperator: TTopazSourceTokenKind; out AResult: TTopazXObject);
var
  lkind, rkind: TTopazObjectKind;
begin
  AResult := nil;
  lkind := FTyp.CurrentKind;
  rkind := AOther.FTyp.CurrentKind;

  if TopazInbuiltOperators.Results[AOperator, lkind, rkind] = okNone then
    exit;

  AResult := TTopazXObject.Create(FTyp.FVM.BasicTypeByKind(TopazInbuiltOperators.Results[AOperator, lkind, rkind]));
  TopazInbuiltOperators.Procs[AOperator, lkind, rkind]([FData, AOther.FData], AResult.FData);
end;

{ TTopazXAnyVariable }

constructor TTopazXAnyVariable.Create;
begin
  inherited Create;

  FName := '';
  FKind := vkAny;
end;

function TTopazXAnyVariable.NameHash: UInt32;
begin
  Result := Hash(FName);
end;

function TTopazXAnyVariable.Assign(AObject: TTopazXObject): Boolean;
begin
  Result := false;
end;

{ TTopazXVariable }

procedure TTopazXVariable.SetValue(const AValue: TTopazXObject);
begin
  if FValue = AValue then exit;

  if Assigned(FValue) then
    FValue.Disconnect;

  FValue := AValue;
  FValue.Connect;

  if FValue.IsCollectable then
    FTyp.FVM.FGC.Add(FValue);
end;

function TTopazXVariable.GetDefaultValue: TTopazXObject;
begin
  Result := FTyp.DefaultValue;
end;

constructor TTopazXVariable.Create(AName: TTopazSourceString;
  ATyp: TTopazXType; ADefaultValue: TTopazXObject);
begin
  inherited Create;

  FName := AName;
  FKind := vkVariable;
  FTyp := ATyp;

  FValue := nil;

  if not Assigned(ADefaultValue) then
    Assign(GetDefaultValue)
  else
    Assign(ADefaultValue);
end;

destructor TTopazXVariable.Destroy;
begin
  if Assigned(FValue) then
    FValue.Disconnect;

  inherited Destroy;
end;

function TTopazXVariable.Assign(AObject: TTopazXObject): Boolean;
var
  casted: TTopazXObject;
begin
  Result := FTyp = AObject.Typ;

  if Result then
    Value := AObject
  else if AObject.PerformCast(FTyp, casted) then begin
    Result := true;
    Value := casted;
  end;
end;

{ TTopazXConstant }

constructor TTopazXConstant.Create(AName: TTopazSourceString;
  ATyp: TTopazXType; ADefaultValue: TTopazXObject);
begin
  inherited Create(AName, ATyp, ADefaultValue);

  FKind := vkConstant;
  FInitialized := Assigned(ADefaultValue);
end;

function TTopazXConstant.Assign(AObject: TTopazXObject): Boolean;
begin
  if FInitialized then
    exit(false);

  Result := inherited Assign(AObject);
  FInitialized := Result;
end;

{ TTopazXVarConstMap }

procedure TTopazXVarConstMap.AddVariable(AName: TTopazSourceString;
  ATyp: TTopazXType; ADefaultValue: TTopazXObject);
var
  v: TTopazXVariable;
begin
  v := TTopazXVariable.Create(AName, ATyp, ADefaultValue);
  Self[v.NameHash] := v;
end;

procedure TTopazXVarConstMap.AddConstant(AName: TTopazSourceString;
  ATyp: TTopazXType; AValue: TTopazXObject);
var
  v: TTopazXConstant;
begin
  v := TTopazXConstant.Create(AName, ATyp, AValue);
  Self[v.NameHash] := v;
end;

{ TTopazXRefsMap }

procedure TTopazXRefsMap.AddRefVar(AName: UInt32; ARef: TTopazXVariable);
begin
  Self[AName] := ARef;
end;

{ TTopazXRegisters }

function TTopazXRegisters.GetR(const AIndex: UInt32): TTopazXObject;
begin
  if AIndex >= FR.Count then
    exit(nil);

  Result := FR[AIndex];
end;

procedure TTopazXRegisters.SetR(const AIndex: UInt32; AValue: TTopazXObject);
var
  obj: TTopazXObject;
begin
  if AIndex >= MAX_REGISTERS_COUNT then
    exit;

  if AIndex >= FR.Count then
    FR.Resize(AIndex + 1, nil)
  else if Assigned(FR[AIndex]) then begin
    obj := FR[AIndex];
    FR.ElementFree(obj);
  end;

  FR[AIndex] := AValue;

  if Assigned(FR[AIndex]) and FR[AIndex].IsManaged then
    FR[AIndex].Connect;
end;

constructor TTopazXRegisters.Create;
begin
  inherited Create;

  FC := False;
  FR := TRegisterList.Create;
  FA := TArgumentsStack.Create;
end;

destructor TTopazXRegisters.Destroy;
begin
  FR.Free;
  FA.Free;

  inherited Destroy;
end;

{ TTopazXRegisters.TRegisterList }

procedure TTopazXRegisters.TRegisterList.ElementFree(var AElement: TTopazXObject
  );
begin
  if not Assigned(AElement) or not AElement.IsCollectable then
    exit;

  if AElement.IsManaged then
    AElement.Disconnect
  else
    FreeAndNil(AElement);
end;

constructor TTopazXRegisters.TRegisterList.Create;
begin
  inherited Create(TTopazListOfT.Create(nil, nil, nil, nil, nil, nil, nil, nil));
end;

{ TTopazXRegisters.TArgumentsStack }

constructor TTopazXRegisters.TArgumentsStack.Create;
begin
  inherited Create(TTopazListOfT.Create(nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil));

  FCurrentSize := 0;
end;

procedure TTopazXRegisters.TArgumentsStack.Push(AArgument: TTopazXObject);
var
  cap: array of TTopazXObject = nil;
begin
  if FCurrentSize >= Size then begin
    if Size * 2 > MAX_ARGUMENT_REGISTERS_COUNT then
      raise ETopazRuntimeError.Create(recArgumentStackOverflow, []);

    SetLength(cap, Size);
    Append(cap);
  end;

  Item[FCurrentSize] := AArgument;
  Inc(FCurrentSize);
  AArgument.Connect;
end;

procedure TTopazXRegisters.TArgumentsStack.Release(const ASize: SizeInt;
  var AArgs: TTopazXObjectArray);
var
  i: SizeInt;
begin
  if ASize > FCurrentSize then
    raise ETopazRuntimeError.Create(recArgumentStackOverflow, []);

  SetLength(AArgs, ASize);

  for i := 0 to ASize - 1 do begin
    AArgs[ASize - 1 - i] := FArray[FCurrentSize - 1 - i];
    FArray[FCurrentSize - 1 - i] := nil;
  end;

  FCurrentSize -= ASize;
end;

{ TTopazXChunk }

constructor TTopazXChunk.Create;
begin
  inherited Create;

  FState := csInitial;

  FSourcePos := TTopazSourcePosition.Empty;
  FRuntimeCode := nil;
  FRuntimePos := 0;

  FVariables := TTopazXVarConstMap.Create;
  FRefs := TTopazXRefsMap.Create();
  FRegisters := TTopazXRegisters.Create;

  FFrame := nil;

  FCallerCode.Reset;
end;

destructor TTopazXChunk.Destroy;
begin
  FVariables.Free;
  FRefs.Free;
  FRegisters.Free;

  inherited Destroy;
end;

{ TTopazXFunctionOverload }

constructor TTopazXFunctionOverload.Create;
begin
  inherited Create;

  FPrototype := Default(TTopazFunctionPrototype);
end;

destructor TTopazXFunctionOverload.Destroy;
begin

  inherited Destroy;
end;

function TTopazXFunctionOverload.CheckCompatibilityWith(AArguments:
  TTopazXObjectArray): TTopazXFunctionOverloadCompability;
const
  lvltocomp: array[TTopazXTypeCompabilityLevel] of TTopazXFunctionOverloadCompability = (
    focNo, focPartial, focExact
  );
var
  i: SizeInt;
  pclvl: TTopazXTypeCompabilityLevel = tclExact;
begin
  Result := focNo;

  for i := 0 to Min(High(AArguments), High(FPrototype.Params.Properties)) do
  case AArguments[i].Typ.WithoutRef(AArguments[i]).CompatibileWith(TTopazXType(FPrototype.Params.Properties[i].XType)) of
    tclDifferent:
      exit;
    tclSimilar:
      if FPrototype.Params.Properties[i].RefType = prfRef then
        exit
      else
        pclvl := tclSimilar;
  end;

  if (Length(AArguments) > Length(FPrototype.Params.Properties)) and (FPrototype.Flags * [fpfVariadic, fpfMappedArgs] = []) then
    exit;

  Result := lvltocomp[pclvl];
end;

{ TTopazXFunctionDefaultOverload }

constructor TTopazXFunctionDefaultOverload.Create(ACode: TTopazXRuntimeCode);
begin
  inherited Create;

  FRuntimeCode := ACode;
end;

{ TTopazXFunctionInbuiltOverload }

constructor TTopazXFunctionInbuiltOverload.Create(
  ACodePtr: TTopazXFunctionOverloadCodePtr; AName: TTopazSourceString);
begin
  inherited Create;

  FCodePtr := ACodePtr;
  FName := AName;
end;

{ TTopazXFunctionExternalOverload }

function TTopazXFunctionExternalOverload.GetExtHandle: Pointer;
begin
  if not Assigned(FFuncHandle) and FDelayed then
    UpdateExtHandle;

  Result := FFuncHandle;
end;

procedure TTopazXFunctionExternalOverload.UpdateExtHandle;
begin
  FFuncHandle := ExternalLibraryManager.FindFunction(FLibName, FFuncName);
end;

constructor TTopazXFunctionExternalOverload.Create(AFunc, ALib:
  TTopazSourceString; ADelayed: Boolean; ACC: Byte);
begin
  inherited Create;

  FFuncName := AFunc;
  FLibName := ALib;
  FDelayed := ADelayed;
  FFuncHandle := nil;
  FCallingConvention := ACC;

  if not FDelayed then
    UpdateExtHandle;
end;

{ TTopazXFunctionOverloads }

function TTopazXFunctionOverloads.IsOverloadSmaller(const A,
  B: TTopazXFunctionOverload; const AParams: array of Pointer): Boolean;
begin
  Result := A.FPrototype.CompareHashCache < B.FPrototype.CompareHashCache;
end;

procedure TTopazXFunctionOverloads.UpdateOrder;
begin
  TTopazArraySorter.specialize Sort<TTopazXFunctionOverload>(FArray, @IsOverloadSmaller, []);
end;

function TTopazXFunctionOverloads.Get(AHash: UInt64): TTopazXFunctionOverload;
var
  l, r, s: SizeInt;
begin
  Result := nil;

  l := 0;
  r := Size - 1;

  while l <= r do begin
    s := Floor64((l + r) / 2);

    case Sign(Double(AHash) - FArray[s].FPrototype.CompareHashCache) of
      -1: l := s + 1;
      0: exit(FArray[s]);
      1: r := s - 1;
    end;
  end;
end;

function TTopazXFunctionOverloads.Get(AArguments: TTopazXObjectArray):
  TTopazXFunctionOverload;
var
  i: SizeInt;
begin
  Result := nil;

  for i := 0 to Count-1 do
  case Item[i].CheckCompatibilityWith(AArguments) of
    focPartial:
      Result := Item[i];
    focExact:
      exit(Item[i]);
  end;
end;

{ TTopazXFunction }

constructor TTopazXFunction.Create(AName: TTopazSourceString);
begin
  inherited Create;

  FKind := vkFunction;
  FName := TopazUpperCase(AName);
  FOverloads := TTopazXFunctionOverloads.Create();
end;

destructor TTopazXFunction.Destroy;
begin
  FOverloads.Free;

  inherited Destroy;
end;

{ TTopazXStackFrame }

constructor TTopazXStackFrame.Create(AVM: TTopazXVirtualMachine;
  AParent: TTopazXStackFrame; AChunk: TTopazXChunk);
begin
  inherited Create;

  FVM := AVM;
  FParent := AParent;
  FChunk := AChunk;
end;

constructor TTopazXStackFrame.Create(AVM: TTopazXVirtualMachine;
  AParent: TTopazXStackFrame);
begin
  inherited Create;

  FVM := AVM;
  FParent := AParent;
  FChunk := TTopazXChunk.Create;
end;

destructor TTopazXStackFrame.Destroy;
begin
  if Assigned(FChunk) then
    FChunk.Free;

  inherited Destroy;
end;

{ TTopazXModule }

constructor TTopazXModule.Create(AVM: TTopazXVirtualMachine; ALocation,
  AAliasName: TTopazSourceString);
begin
  inherited Create;

  FVM := AVM;
  FID := Hash(ALocation);
  FLocation := ALocation;
  FAliasHash := Hash(AAliasName);
  FTypes := TTopazXTypes.Create;

  FFrames := TTopazXStackFrames.Create;
  ResetFrames;

  FModuleObject := TTopazXTypeModule.Global.CreateModuleObject(Self);
  FModuleObject.Connect;
end;

destructor TTopazXModule.Destroy;
begin
  if FModuleObject.IsManaged then
    FModuleObject.Collector.Remove(FModuleObject)
  else
    FModuleObject.Free;

  FFrames.Free;
  FTypes.Free;

  inherited Destroy;
end;

procedure TTopazXModule.ResetFrames;
begin
  FFrames.Clear;
  FFrames.Add(TTopazXStackFrame.Create(FVM, nil));
end;

procedure TTopazXModule.AddType(AType: TTopazXType);
begin
  if not Assigned(AType) or FTypes.FindOnly(AType.NameHash) then
    exit;

  FTypes[AType.NameHash] := AType;
end;

procedure TTopazXModule.AddVariable(AVariable: TTopazXAnyVariable);
begin
  if not Assigned(AVariable) or (FFrames.Count < 1) or FFrames[0].Chunk.Variables.FindOnly(AVariable.NameHash) then
    exit;

  FFrames[0].Chunk.Variables[AVariable.NameHash] := AVariable;
end;

{ TTopazXNamespace }

constructor TTopazXNamespace.Create(ANameHash: UInt32; AModule: TTopazXModule);
begin
  inherited Create;

  FNamespaces := TTopazXNamespaces.Create;

  FNameHash := ANameHash;
  FModule := AModule;
end;

destructor TTopazXNamespace.Destroy;
begin
  FNamespaces.Free;

  inherited Destroy;
end;


{ TTopazXVirtualMachine }

procedure TTopazXVirtualMachine.InitSystem;
begin
  Modules[Hash('SYSTEM')] := TTopazXModule.Create(Self, '', 'SYSTEM');
  RegisterStdSystem(Self);
end;

procedure TTopazXVirtualMachine.InitGlobals;
begin
  // built-in atomic types
  AddGlobalType(TTopazXTypeAuto.Create);
  AddGlobalType(TTopazXTypeNatural.Create(tnsTiny));
  AddGlobalType(TTopazXTypeNatural.Create(tnsSmall));
  AddGlobalType(TTopazXTypeNatural.Create(tnsNormal));
  AddGlobalType(TTopazXTypeNatural.Create(tnsLong));
  AddGlobalType(TTopazXTypeInteger.Create(tnsTiny));
  AddGlobalType(TTopazXTypeInteger.Create(tnsSmall));
  AddGlobalType(TTopazXTypeInteger.Create(tnsNormal));
  AddGlobalType(TTopazXTypeInteger.Create(tnsLong));
  AddGlobalType(TTopazXTypeFloat.Create(tfsSingle));
  AddGlobalType(TTopazXTypeFloat.Create(tfsDouble));
  AddGlobalType(TTopazXTypeFloat.Create(tfsCurrency));
  AddGlobalType(TTopazXTypeBoolean.Create);
  AddGlobalType(TTopazXTypeChar.Create(false));
  AddGlobalType(TTopazXTypeChar.Create(true));
  AddGlobalType(TTopazXTypeCString.Create(false));
  AddGlobalType(TTopazXTypeCString.Create(true));
  AddGlobalType(TTopazXTypeString.Create(tscAnsi));
  AddGlobalType(TTopazXTypeString.Create(tscWide));
  AddGlobalType(TTopazXTypeString.Create(tscUnicode));
  AddGlobalType(TTopazXTypeString.Create(tscRaw));
  AddGlobalType(TTopazXTypePointer.Create);
  AddGlobalType(TTopazXTypeAtomReference.Create);

  // modules
  InitSystem;

  // var/const/funcs etc.
  RegisterStdTypes(Self);
  RegisterStdIO(Self);

  // aliases
  AddGlobalType(TTopazXTypeString.Create(tscUnicode, 'STRING'));
end;

procedure TTopazXVirtualMachine.InitLiterals;
var
  i: SizeInt;
begin
  with FGC do begin
    Add(TTopazXTypeBoolean(FGlobalTypes[TopazInbuiltBasicHashes[okBoolean]]).CreateObject(false, true));
    Add(TTopazXTypeBoolean(FGlobalTypes[TopazInbuiltBasicHashes[okBoolean]]).CreateObject(true, true));
    //Add(TTopazXTypePointer(FGlobalTypes[TopazInbuiltBasicHashes[okPointer]]).CreateObject(nil));

    for i := 0 to 255 do
      Add(TTopazXTypeNatural(FGlobalTypes[TopazInbuiltBasicHashes[okByte]]).CreateObjectTiny(i, true));
  end;
end;

procedure TTopazXVirtualMachine.RunByteCode(ACode: TTopazXRuntimeCode;
  const AFileName: TTopazSourceString; const ASource: TTopazSourceString;
  AEmitter: TObject);
label
  tpz_error_jmp;
var
  em: TTopazXEmitter absolute AEmitter;
  pos: SizeInt = 0;
  curmodule: UInt32;
  lmodules: array of UInt32 = nil;
  curstackframe: SizeInt = 0;
  cs: Boolean = false;
  tries: array of packed record
    sframe: SizeInt;
    finjmp, exjmp, endjmp: SizeInt;
  end = nil;

  procedure DoRaiseTopazException(const ACode: TTopazRuntimeErrorCode;
    ACodeParams: array of Variant);
  begin
    raise ETopazRuntimeError.Create(ACode, ACodeParams, Modules[curmodule].Frames[curstackframe].Chunk.SourcePos);
  end;

  procedure DoRaiseTopazCatchableException(const AObject: TTopazXObject);
  begin


    //goto tpz_error_jmp;
  end;

  function GetVarConst(const AID: UInt32): TTopazXAnyVariable; inline;
  var
    i: SizeInt;
  begin
    Result := nil;

    for i := curstackframe downto 0 do
      if Modules[curmodule].Frames[i].Chunk.Variables.FindOnly(AID, Result)
        or Modules[curmodule].Frames[i].Chunk.Refs.FindOnly(AID, Result) then
          break;

    if not Assigned(Result) then
      GlobalVarConst.FindOnly(AID, Result);

    if not Assigned(Result) then
      DoRaiseTopazException(recUnknownIdentifier, [em.GetName(AID)]);

    if Result.HintDirectivesKinds <> [] then
      ReportHints(Result.HintDirectivesKinds, Result.Name, AFileName, Result.FHintDirectives, Modules[curmodule].Frames[curstackframe].Chunk.SourcePos);
  end;

  function GetXType(AID: UInt32): TTopazXType;
  var
    i: SizeInt;
  begin
    Result := nil;

    if Modules[curmodule].Types.FindOnly(AID, Result) then
      exit;

    for i := High(lmodules) downto Low(lmodules) do
      if Modules[lmodules[i]].Types.FindOnly(AID, Result) then
        exit;

    FGlobalTypes.FindOnly(AID, Result);
  end;

  function GetXObject(AID: UInt32; AMode: TTopazXVirtualInstructionMode; out AMutable: Boolean): TTopazXObject; {inline;} overload;
  var
    v: TTopazXAnyVariable;
  begin
    Result := nil;
    AMutable := True;

    case AMode of
      rmRegister:
        Result := Modules[curmodule].Frames[curstackframe].Chunk.Registers[AID];
      rmReference: begin
        v := GetVarConst(AID);
        AMutable := v.Kind = vkVariable;
        Result := TTopazXVariable(v).Value;
      end;
    end;

    if not Assigned(Result) then
      DoRaiseTopazException(recInvalidObject, []);
  end;

  function GetXObject(AID: UInt32; AMode: TTopazXVirtualInstructionMode): TTopazXObject; inline; overload;
  var
    dummy: Boolean;
  begin
    Result := GetXObject(AID, AMode, dummy);
  end;

  procedure SetXObject(ADestID: UInt32; AMode: TTopazXVirtualInstructionMode; AValue: TTopazXObject); inline;
  var
    v: TTopazXAnyVariable;
  begin
    case AMode of
      rmReference: begin
        v := GetVarConst(ADestID);

        if (v.Kind in [vkVariable, vkConstant]) and (TTopazXVariable(v).Typ.Kind = okInstance) then
          ; ///

        if not v.Assign(AValue) then
        case v.Kind of
          vkVariable:
            DoRaiseTopazException(recIncompatibileTypes, [TTopazXVariable(v).Typ.Name, AValue.Typ.Name]);
          vkConstant:
            if TTopazXConstant(v).Initialized then
              DoRaiseTopazException(recConstantAssigned, [v.Name])
            else
              DoRaiseTopazException(recIncompatibileTypes, [TTopazXConstant(v).Typ.Name, AValue.Typ.Name]);
          else DoRaiseTopazException(recIncompatibileTypes, [v.Name, AValue.Typ.Name]);
        end;
      end;
      rmRegister:
        Modules[curmodule].Frames[curstackframe].Chunk.Registers[ADestID] := AValue;
      else DoRaiseTopazException(recInvalidObject, []);
    end;
  end;

  procedure StoreXObjectAsArgument(AStore: Boolean; AObject: TTopazXObject); inline;
  begin
    if AStore then
      Modules[curmodule].Frames[curstackframe].Chunk.Registers.A.Push(AObject);
  end;

  procedure FindFunction(AID: UInt32; constref AArgs: TTopazXObjectArray; out AFuncOverload: TTopazXFunctionOverload);
  var
    i: SizeInt;
    varobj: TTopazXAnyVariable;
    chunk: TTopazXChunk;
  begin
    AFuncOverload := nil;

    for i := curstackframe downto 0 do begin
      chunk := Modules[curmodule].Frames[i].Chunk;

      if chunk.Variables.FindOnly(AID, varobj) and (varobj.Kind = vkFunction) then
        AFuncOverload := TTopazXFunction(varobj).Overloads.Get(AArgs);

      if not Assigned(AFuncOverload) and chunk.Refs.FindOnly(AID, varobj) and (varobj.Kind = vkFunction) then
        AFuncOverload := TTopazXFunction(varobj).Overloads.Get(AArgs);

      if Assigned(AFuncOverload) then
        exit;
    end;

    if FGlobalVarConst.FindOnly(AID, varobj) and (varobj.Kind = vkFunction) then
      AFuncOverload := TTopazXFunction(varobj).Overloads.Get(AArgs);
  end;

  procedure UpdatePos; inline;
  begin
    Modules[curmodule].Frames[curstackframe].Chunk.RuntimePos := pos;
  end;

  procedure DoPos; inline;
  begin
    Modules[curmodule].Frames[curstackframe].Chunk.SourcePos :=
      TTopazSourcePosition.Create(ASource, AFileName, 0, ACode[pos].Source.First, ACode[pos].Source.Second);
  end;

  procedure DoDoc; inline;
  var
    v: TTopazXAnyVariable;
    d: PTopazSourceString = nil;
  begin
    v := GetVarConst(ACode[pos].Destination);
    d := {%H-}Pointer(ACode[pos].Source.Immediate);

    if Assigned(d) then
      v.DocComment := Copy(d^, 1, Length(d^));
  end;

  procedure DoStore; inline;
  var
    obj: TTopazXObject;
  begin
    obj := TTopazXObject(ACode[pos].Source.Immediate);
    Modules[curmodule].Frames[curstackframe].Chunk.Registers[ACode[pos].Destination] := obj;
    StoreXObjectAsArgument(ACode[pos].StoredAsArgument, obj);
  end;

  procedure DoMove; inline;
  var
    obj: TTopazXObject;
  begin
    obj := GetXObject(ACode[pos].Source.First, ACode[pos].Modes[msFirstSource]);
    SetXObject(ACode[pos].Destination, ACode[pos].Modes[msDestination], obj);
    StoreXObjectAsArgument(ACode[pos].StoredAsArgument, obj);
  end;

  procedure DoOpu; inline;
  var
    op: TTopazSourceTokenKind = stkNone;
    obj, objr: TTopazXObject;
  begin
    op := VIToTokenKind(ACode[pos].Instruction);
    obj := GetXObject(ACode[pos].Source.First, ACode[pos].Modes[msFirstSource]);

    if obj.Typ.Kind = okInstance then begin
      ///
    end else obj.PerformUnaryOperation(op, objr);

    if not Assigned(objr) then
      DoRaiseTopazException(recInvalidUnary, [TTopazSourceString(op), obj.Typ.Name]);

    FGC.Add(objr);
    SetXObject(ACode[pos].Destination, ACode[pos].Modes[msDestination], objr);
    StoreXObjectAsArgument(ACode[pos].StoredAsArgument, objr);
  end;

  procedure DoOpb; inline;
  var
    op: TTopazSourceTokenKind = stkNone;
    obj1, obj2, objr: TTopazXObject;
  begin
    op := VIToTokenKind(ACode[pos].Instruction);
    obj1 := GetXObject(ACode[pos].Source.First, ACode[pos].Modes[msFirstSource]);
    obj2 := GetXObject(ACode[pos].Source.Second, ACode[pos].Modes[msSecondSource]);

    if [obj1.Typ.Kind, obj2.Typ.Kind] * [okInstance] <> [] then begin
      ///
    end else obj1.PerformBinaryOperation(obj2, op, objr);

    if not Assigned(objr) then
      DoRaiseTopazException(recInvalidBinary, [obj1.Typ.Name, TTopazSourceString(op), obj2.Typ.Name]);

    FGC.Add(objr);
    SetXObject(ACode[pos].Destination, ACode[pos].Modes[msDestination], objr);
    StoreXObjectAsArgument(ACode[pos].StoredAsArgument, objr);
  end;

  procedure DoVarConst(isconst: Boolean); inline;
  var
    v: TTopazXAnyVariable;
    pname: PTopazSourceString = nil;
    name: TTopazSourceString = '';
    hname: UInt32;
    typ: UInt32 = 0;
  begin
    pname := {%H-}PTopazSourceString(ACode[pos].Source.Immediate);
    name := Copy(pname^, 1, Length(pname^));
    hname := Hash(TopazUpperCase(name));

    if Modules[curmodule].Frames[curstackframe].Chunk.Variables.FindOnly(hname, v)
      or Modules[curmodule].Frames[curstackframe].Chunk.Refs.FindOnly(hname, v) then
        DoRaiseTopazException(recExistingElement, [name]);

    typ := ACode[pos].Destination;

    if isconst then
      v := TTopazXConstant.Create(name, GetXType(typ))
    else
      v := TTopazXVariable.Create(name, GetXType(typ));

    Modules[curmodule].Frames[curstackframe].Chunk.Variables[hname] := v;
  end;

  procedure DoAutoVarConst(isconst: Boolean); inline;
  var
    v: TTopazXAnyVariable;
    obj: TTopazXObject;
    pname: PTopazSourceString = nil;
    name: TTopazSourceString = '';
    hname: UInt32;
    typ: TTopazXType;
  begin
    pname := {%H-}PTopazSourceString(ACode[pos].Source.Immediate);
    name := Copy(pname^, 1, Length(pname^));
    hname := Hash(TopazUpperCase(name));

    if Modules[curmodule].Frames[curstackframe].Chunk.Variables.FindOnly(hname, v)
      or Modules[curmodule].Frames[curstackframe].Chunk.Refs.FindOnly(hname, v) then
        DoRaiseTopazException(recExistingElement, [name]);

    obj := GetXObject(ACode[pos].Destination, ACode[pos].Modes[msDestination]);
    typ := obj.Typ;

    if typ.Kind in TopazInternalObjectKinds then
      DoRaiseTopazException(recInvalidOperation, []);

    if isconst then
      v := TTopazXConstant.Create(name, typ, obj)
    else
      v := TTopazXVariable.Create(name, typ, obj);

    Modules[curmodule].Frames[curstackframe].Chunk.Variables[hname] := v;
  end;

  procedure DoPushsf; inline;
  var
    sf: TTopazXStackFrame;
  begin
    Modules[curmodule].Frames[curstackframe].Chunk.RuntimePos := ACode[pos].Destination;

    sf := TTopazXStackFrame.Create(Self, Modules[curmodule].Frames[curstackframe]);
    sf.Chunk.State := csRunning;
    Modules[curmodule].Frames.Add(sf);
    Inc(curstackframe);

    sf.Chunk.SourcePos := Modules[curmodule].Frames[curstackframe - 1].Chunk.SourcePos;
    sf.Chunk.RuntimeCode := ACode;
  end;

  procedure DoPopsf; inline;
  begin
    Dec(curstackframe);
    Modules[curmodule].Frames.PopBack;
    ACode := Modules[curmodule].Frames[curstackframe].Chunk.RuntimeCode;
    pos := Modules[curmodule].Frames[curstackframe].Chunk.RuntimePos;
  end;

  procedure DoCse; inline;
  begin
    if FCS.TryEnter then
      cs := true
    else
      DoRaiseTopazException(recEnterCS, []);
  end;

  procedure DoCsl; inline;
  begin
    if cs then
      FCS.Leave;

    cs := false;
  end;

  procedure DoStopc; inline;
  var
    obj, objc: TTopazXObject;
    ecode: LongInt = 0;
  begin
    obj := GetXObject(ACode[pos].Destination, ACode[pos].Modes[msDestination]);

    if not Assigned(obj) then
      DoRaiseTopazException(recInvalidObject, []);

    if obj.Typ.Kind = okLongInt then
      ecode := PLongint(obj.FData)^
    else if obj.Typ.Kind = okInstance then begin
      ///
    end else if obj.PerformCast(FGlobalTypes[TopazInbuiltBasicHashes[okLongInt]], objc) then begin
      ecode := PLongint(objc.FData)^;
      objc.Free;
    end;

    raise ETopazExit.Create(ecode);
  end;

  procedure DoStop; inline;
  begin
    if ACode[pos].Modes[msDestination] <> rmNone then
      DoStopc
    else
      raise ETopazExit.Create(0);
  end;

  procedure DoExit; inline;
  var
    obj: TTopazXObject = nil;
    prevcode: TTopazXVirtualCode;
    v: TTopazXAnyVariable;
  begin
    if curstackframe = 0 then begin
      DoStop;
      exit;
    end;

    prevcode := Modules[curmodule].Frames[curstackframe].Chunk.CallerCode;

    if Modules[curmodule].Frames[curstackframe].Chunk.Variables.FindOnly(TopazBasicHashResult, v) then begin
      obj := TTopazXVariable(v).Value;
      obj.Connect;
    end;

    DoPopsf;

    if Assigned(obj) then begin
      SetXObject(prevcode.Destination, prevcode.Modes[msDestination], obj);
      StoreXObjectAsArgument(prevcode.StoredAsArgument, obj);
    end;
  end;

  procedure DoTest; inline;
  var
    obj, objc: TTopazXObject;
    res: Boolean = False;
  begin
    obj := GetXObject(ACode[pos].Source.First, ACode[pos].Modes[msFirstSource]);

    if Assigned(obj) then
    case obj.Typ.Kind of
      okInstance:
        ; ///
      okBoolean:
        res := PBoolean(obj.Data)^;
      else if obj.PerformCast(FGlobalTypes[TopazInbuiltBasicHashes[okBoolean]], objc) then begin
        res := PBoolean(objc.Data)^;
        objc.Free;
      end;
    end;

    Modules[curmodule].Frames[curstackframe].Chunk.Registers.C := res;
  end;

  procedure DoJump; inline;
  begin
    pos := ACode[pos].Source.Immediate - 1;
    UpdatePos;
  end;

  procedure DoJumpf; inline;
  begin
    if Modules[curmodule].Frames[curstackframe].Chunk.Registers.C then
      exit;

    DoJump;
  end;

  procedure DoJumpt; inline;
  begin
    if not Modules[curmodule].Frames[curstackframe].Chunk.Registers.C then
      exit;

    DoJump;
  end;

  procedure DoRef; inline;
  begin

  end;

  procedure DoCall;
  var
    args: TTopazXObjectArray = nil;
    funcovld: TTopazXFunctionOverload = nil;

    procedure AdjustArgsTypes; inline;
    var
      i: SizeInt;
      obj: TTopazXObject = nil;
    begin
      for i := Low(args) to Min(High(args), High(funcovld.Prototype.Params.Properties)) do begin
        if (args[i].ObjectKind = okReference) or (Pointer(args[i].Typ) = funcovld.Prototype.Params.Properties[i].XType) then
          continue;

        if not args[i].PerformCast(TTopazXType(funcovld.Prototype.Params.Properties[i].XType), obj) then
          DoRaiseTopazException(recIncompatibileTypes, [args[i].Typ.Name, TTopazXType(funcovld.Prototype.Params.Properties[i].XType).Name]);

        FGC.Add(obj);
        obj.Connect;
        args[i].Disconnect;
        args[i] := obj;
      end;
    end;

    procedure AddDefaultArgs; inline;
    var
      i, len: SizeInt;
    begin
      len := Length(args);
      for i := High(funcovld.Prototype.Params.Properties) downto len do begin
        if not Assigned(funcovld.Prototype.Params.Properties[i].DefaultValue) then
          exit;

        Insert(funcovld.Prototype.Params.Properties[i].DefaultValue, args, Length(args));
      end;
    end;

    procedure DoCallInbuiltFunc; inline;
    var
      fn: TTopazXFunctionInbuiltOverload absolute funcovld;
      obj: TTopazXObject = nil;
    begin
      if not Assigned(fn.CodePtr) or not fn.CodePtr(Self, args, obj) then
        DoRaiseTopazException(recFunctionCallInside, [fn.Name]);

      if not Assigned(fn.Prototype.ReturnXType) then
        exit;

      SetXObject(ACode[pos].Destination, ACode[pos].Modes[msDestination], obj);
      StoreXObjectAsArgument(ACode[pos].StoredAsArgument, obj);
    end;

    procedure DoCallExternalFunc; //inline;
    var
      i: SizeInt;
      fn: TTopazXFunctionExternalOverload absolute funcovld;
      extinfo: TTopazExternalFunctionInfo;
      callres: TTopazExternalFunctionCallResult;
      freeval: Boolean;
      obj: TTopazXObject;
    begin
      extinfo.Address := fn.ExtHandle;

      if not Assigned(extinfo.Address) then
        DoRaiseTopazException(recFunctionCallInside, [fn.FuncName]);

      extinfo.CallingConvention := TTopazExternalCallingConvention(fn.CallingConvention);
      extinfo.VariadicStart := Length(fn.Prototype.Params.Properties);
      SetLength(extinfo.Parameters, Length(args));
      AdjustArgsTypes;

      for i := Low(args) to High(args) do
        with extinfo.Parameters[i] do begin
          Flags := 0;
          Size := args[i].Typ.TypeSize;
          Kind := args[i].Typ.Kind;

          if args[i].Typ.Kind = okReference then begin
            Flags := Flags or tefpByRef;
            Value := @args[i].FData;
          end else begin
            Value := args[i].Typ.GetExternalPointer(args[i], freeval);
            if freeval then
              Flags := Flags or tefpFree;
          end;
        end;

      callres := CallExternalFunction(extinfo);

      if not callres.Success then
        DoRaiseTopazException(recFunctionCall, [fn.FuncName, callres.ExceptionCode, callres.ExceptionDetails]);

      if not Assigned(fn.Prototype.ReturnXType) then
        exit;

      obj := TTopazXObject.Create(TTopazXType(fn.Prototype.ReturnXType));

      case TTopazXType(fn.Prototype.ReturnXType).Kind of
        okSingle:
          Single(obj.FData^) := Double(extinfo.Returns[1]);
        okDouble:
          Double(obj.FData^) := Double(extinfo.Returns[1]);
        okCurrency:
          Currency(obj.FData^) := Double(extinfo.Returns[1]);
        okRecord:
          ; // todo
        okRange:
          ;
        else case obj.Typ.TypeSize of
          1: UInt8(obj.FData^) := {%H-}UInt8(extinfo.Returns[0]);
          2: UInt16(obj.FData^) := {%H-}UInt16(extinfo.Returns[0]);
          4: UInt32(obj.FData^) := {%H-}UInt32(extinfo.Returns[0]);
          8: UInt64(obj.FData^) := {%H-}UInt64(extinfo.Returns[0]);
        end;
      end;

      SetXObject(ACode[pos].Destination, ACode[pos].Modes[msDestination], obj);
      StoreXObjectAsArgument(ACode[pos].StoredAsArgument, obj);
    end;

    procedure DoCallNormalFunc;
    var
      i: SizeInt;
      fn: TTopazXFunctionDefaultOverload absolute funcovld;
      v: TTopazXAnyVariable;
      hname: UInt32;
      sf: TTopazXStackFrame;
    begin
      //if fpfAsync in funcovld.Prototype.Flags then ;

      Modules[curmodule].Frames[curstackframe].Chunk.RuntimePos := pos + 1;
      sf := TTopazXStackFrame.Create(Self, Modules[curmodule].Frames[curstackframe]);
      sf.Chunk.State := csRunning;
      Modules[curmodule].Frames.Add(sf);
      Inc(curstackframe);
      sf.Chunk.SourcePos := Modules[curmodule].Frames[curstackframe - 1].Chunk.SourcePos;
      sf.Chunk.RuntimeCode := fn.RuntimeCode;
      sf.Chunk.CallerCode := ACode[pos];
      ACode := fn.RuntimeCode;
      pos := -1;

      for i := 0 to Length(fn.Prototype.Params.Properties) - 1 do begin
        hname := Hash(fn.Prototype.Params.Names[i]);

        case fn.Prototype.Params.Properties[i].RefType of
          prfDefault: begin
            v := TTopazXVariable.Create(
              fn.Prototype.Params.Names[i],
              TTopazXType(fn.Prototype.Params.Properties[i].XType),
              TTopazXObject(fn.Prototype.Params.Properties[i].DefaultValue)
            );
            Modules[curmodule].Frames[curstackframe].Chunk.Variables[hname] := v;

            if Length(args) >= Length(fn.Prototype.Params.Properties) then
              v.Assign(args[i]);
          end;
          prfConst: begin
            v := TTopazXConstant.Create(
              fn.Prototype.Params.Names[i],
              TTopazXType(fn.Prototype.Params.Properties[i].XType),
              TTopazXObject(fn.Prototype.Params.Properties[i].DefaultValue)
            );
            Modules[curmodule].Frames[curstackframe].Chunk.Variables[hname] := v;
            TTopazXConstant(v).FInitialized := False;

            if Length(args) >= Length(fn.Prototype.Params.Properties) then
              v.Assign(args[i]);
          end;
          prfRef: begin
            Modules[curmodule].Frames[curstackframe].Chunk.Refs.AddRefVar(
              hname,
              TTopazXVariable(args[i].Data)
            );
            Modules[curmodule].Frames[curstackframe].Chunk.Refs[hname].Assign(args[i]);
          end;
        end;
      end;

      if (Length(fn.Prototype.Params.Properties) < Length(args)) and (fpfVariadic in fn.Prototype.Flags) then begin

        if fpfMappedArgs in fn.Prototype.Flags then begin
          // last arg as map?
        end;
      end;
    end;

  var
    obj: TTopazXObject = nil;
    typptr: Pointer = nil;
  begin
    Modules[curmodule].Frames[curstackframe].Chunk.Registers.A.Release(ACode[pos].Source.Second, args);

    case ACode[pos].Modes[msFirstSource] of
      rmReference: begin
        typptr := GetType(curmodule, ACode[pos].Source.First);

        if Assigned(typptr) then begin
          if (ACode[pos].Instruction = viMapCall) or (Length(args) <> 1) or not args[0].PerformCast(TTopazXType(typptr), obj) then
            DoRaiseTopazException(recInvalidTypeCast, [TTopazXType(typptr).Name]);

          SetXObject(ACode[pos].Destination, ACode[pos].Modes[msDestination], obj);
          StoreXObjectAsArgument(ACode[pos].StoredAsArgument, obj);
          exit;
        end else if ACode[pos].Instruction = viMapCall then
          funcovld := GetXObject(ACode[pos].Source.First, ACode[pos].Modes[msFirstSource]).Typ.GetPropertyIndexer(True)
        else FindFunction(ACode[pos].Source.First, args, funcovld);
      end;
      rmRegister: begin
        obj := GetXObject(ACode[pos].Source.First, ACode[pos].Modes[msFirstSource]);

        if ACode[pos].Instruction = viMapCall then
          funcovld := obj.Typ.GetPropertyIndexer(True)
        else
          funcovld := TTopazXFunctionOverloads(obj.FData).Get(args);
      end;
    end;

    if not Assigned(funcovld) then
      DoRaiseTopazException(recInvalidFunctionCall, []);

    AddDefaultArgs;

    if fpfInbuilt in funcovld.Prototype.Flags then
      DoCallInbuiltFunc
    else if fpfExternal in funcovld.Prototype.Flags then
      DoCallExternalFunc
    else DoCallNormalFunc;
  end;

  procedure DoFuncDecl;
  var
    varfunc: TTopazXAnyVariable = nil;
    funcs: TTopazXFunction absolute varfunc;
    funcovld: TTopazXFunctionOverload = nil;
    pname: PTopazSourceString = nil;
    proto: TTopazFunctionPrototype;
  begin
    if not Modules[curmodule].Frames[curstackframe].Chunk.Variables.FindOnly(ACode[pos].Destination, varfunc) then begin
      varfunc := TTopazXFunction.Create(em.GetName(ACode[pos].Destination));
      Modules[curmodule].Frames[curstackframe].Chunk.Variables[ACode[pos].Destination] := varfunc;
    end;

    proto := FunctionPrototype[ACode[pos].Source.Immediate]^;

    if Assigned(funcs.Overloads.Get(proto.CompareHashCache)) then
      DoRaiseTopazException(recExistingElement, [funcs.Name + ACode{%H-}[pos].Source.Immediate.ToString()]);

    Inc(pos);
    UpdatePos;

    case ACode[pos].Instruction of
      viFuncImpl: begin
        funcovld := TTopazXFunctionDefaultOverload.Create(Copy(ACode, pos + 1, ACode[pos].Source.Immediate));
        pos += ACode[pos].Source.Immediate;
        UpdatePos;
      end;
      viFuncExt:
        funcovld := TTopazXFunctionExternalOverload.Create(
          em.GetName(ACode[pos].Source.Second),
          em.GetName(ACode[pos].Source.First),
          (ACode[pos].Destination and 1) <> 0,
          (ACode[pos].Destination >> 1) and $FF
        );
      else DoRaiseTopazException(recInvalidOperation, []);
    end;

    funcovld.Prototype := proto;

    if (pos < Length(ACode)) and (ACode[pos + 1].Instruction in [viFuncHint, viFuncAttr]) then begin
      Inc(pos);
      while ACode[pos].Instruction in [viFuncHint, viFuncAttr] do begin
        Inc(pos);
        case ACode[pos].Instruction of
          viFuncHint: begin
            funcovld.FHintDirectivesKinds += [TTopazHintDirectiveKind(ACode[pos].Destination)];
            pname := {%H-}PTopazSourceString(ACode[pos].Source.Immediate);
            funcovld.FHintDirectives[TTopazHintDirectiveKind(ACode[pos].Destination)] := Copy(pname^, 1, Length(pname^));
          end;
          viFuncAttr: ;
        end;
      end;
    end;

    funcs.Overloads.Add(funcovld);
  end;

  procedure DoMemb;
  var
    tname: TTopazSourceString;
    obj: TTopazXObject;
  begin
    obj := GetXObject(ACode[pos].Source.First, ACode[pos].Modes[msFirstSource]);
    tname := obj.Typ.Name;
    obj := obj.Typ.GetMember(obj, ACode[pos].Source.Second);

    if not Assigned(obj) then
      ; // todo: extension -> new obj of overloads if tname exists

    if not Assigned(obj) then
      DoRaiseTopazException(recInvalidMember, [tname, em.GetName(ACode[pos].Source.Second)]);

    SetXObject(ACode[pos].Destination, ACode[pos].Modes[msDestination], obj);
    StoreXObjectAsArgument(ACode[pos].StoredAsArgument, obj);
  end;

  procedure DoNewArray;
  var
    args: TTopazXObjectArray = nil;
    typ: TTopazXType;
    i: SizeInt;
    name: UnicodeString;
    hname: UInt32;
    obj: TTopazXObject;
  begin
    Modules[curmodule].Frames[curstackframe].Chunk.Registers.A.Release(ACode[pos].Source.First, args);

    if Length(args) < 1 then
      typ := GlobalTypes[TopazInbuiltBasicHashes[okAuto]]
    else begin
      typ := args[0].FTyp;

      for i := 1 to High(args) do
      case args[i].FTyp.CompatibileWith(typ) of
        tclSimilar: begin
          if args[i].PerformCast(typ, obj) then begin
            obj.Connect;
            FGC.Add(obj);
            args[i].Disconnect;
            args[i] := obj;
          end else DoRaiseTopazException(recIncompatibileTypes, [args[i].Typ.Name, typ.Name]);
        end;
        tclDifferent: begin
          typ := GlobalTypes[TopazInbuiltBasicHashes[okAuto]];
          break;
        end;
      end;
    end;

    name := 'ARRAY(' + typ.Name + ')';
    hname := Hash(name);
    AddArrayType(name, typ.NameHash, curmodule);
    typ := GetXType(hname);
    obj := TTopazXObject.Create(typ);
    FGC.Add(obj);
    TTopazXTypeArray(typ).SetObjectItems(obj, args);
    SetXObject(ACode[pos].Destination, ACode[pos].Modes[msDestination], obj);
    StoreXObjectAsArgument(ACode[pos].StoredAsArgument, obj);
  end;

  procedure DoNewMap;
  var
    args: TTopazXObjectArray = nil;
    obj: TTopazXObject;
  begin
    if ACode[pos].Source.First mod 2 <> 0 then
      DoRaiseTopazException(recInvalidOperation, []);

    Modules[curmodule].Frames[curstackframe].Chunk.Registers.A.Release(ACode[pos].Source.First, args);

    obj := TTopazXObject.Create(GetXType(TopazBasicHashAutoMap));
    FGC.Add(obj);
    TTopazXTypeMap(obj.Typ).SetObjectItems(obj, args);
    SetXObject(ACode[pos].Destination, ACode[pos].Modes[msDestination], obj);
    StoreXObjectAsArgument(ACode[pos].StoredAsArgument, obj);
  end;

begin
  curmodule := Hash(AFileName);

  if not Modules.FindOnly(curmodule) then
    Modules[curmodule] := TTopazXModule.Create(Self, AFileName, '');

  Modules[curmodule].Frames[curstackframe].Chunk.RuntimeCode := ACode;
  Modules[curmodule].Frames[curstackframe].Chunk.RuntimePos := 0;

  Insert(Hash('SYSTEM'), lmodules, Length(lmodules));

  try
    while pos < Length(ACode) do begin
      if KeyboardInterrupted then begin
        CancelKeyboardInterrupt;
        DoRaiseTopazException(recKeyboardInterrupt, []);
      end else if not InRange(ACode[pos].CodeBytes[0], Ord(Low(TTopazXVirtualInstruction)), Ord(High(TTopazXVirtualInstruction))) then
        DoRaiseTopazException(recInvalidOperation, [Ord(ACode[pos].Instruction)])
      else if ACode[pos].HasBreakpoint and Assigned(FOnBreakpoint) then
        FOnBreakpoint(ACode[pos], Modules[curmodule].Frames[curstackframe].Chunk);

      case ACode[pos].Instruction of
        viNop: ;
        viPos:
          DoPos;
        viDoc:
          DoDoc;
        viStore:
          DoStore;
        viMov:
          DoMove;
        viPlus, viMinus, viNot:
          DoOpu;
        viAdd..viShr:
          DoOpb;
        viVar:
          DoVarConst(false);
        viConst:
          DoVarConst(true);
        viAutoVar:
          DoAutoVarConst(false);
        viAutoConst:
          DoAutoVarConst(true);
        viPushSF:
          DoPushsf;
        viPopSF:
          DoPopsf;
        viCSe:
          DoCse;
        viCSl:
          DoCsl;
        viStop:
          DoStop;
        viExit:
          DoExit;
        viTest:
          DoTest;
        viJump:
          DoJump;
        viJumpF:
          DoJumpf;
        viJumpT:
          DoJumpt;
        viRef:
          DoRef;
        viCall, viMapCall:
          DoCall;
        viFuncDecl:
          DoFuncDecl;
        viMemb:
          DoMemb;
        viNewArray:
          DoNewArray;
        viNewMap:
          DoNewMap;

      end;

      Inc(pos);
      UpdatePos;
    end;
  finally
    DoCsl;

    while Modules[curmodule].Frames.Size > 1 do
      Modules[curmodule].Frames.PopBack;
  end;
end;

procedure TTopazXVirtualMachine.ReportHints(ATypes: TTopazHintDirectiveKinds;
  AElement, AFileName: TTopazSourceString; constref
  AMsgs: TTopazHintDirectives; APos: TTopazSourcePosition);
var
  d: TTopazHintDirectiveKind;
begin
  if FVerbosity <> vmvLoud then exit;

  for d in ATypes do
    ReportHint(d, AElement, AFileName, AMsgs[d], APos);
end;

procedure TTopazXVirtualMachine.ReportHint(AType: TTopazHintDirectiveKind;
  AElement, AFileName, AMsg: TTopazSourceString; APos: TTopazSourcePosition);
var
  title: TTopazSourceString;
begin
  title := UnicodeFormat(TopazHintDirectivesMessages[AType], [AElement]);

  if AMsg <> '' then
    AMsg := title + ': ' + AMsg
  else
    AMsg := title;

  if AMsg[High(AMsg)] <> '.' then
    AMsg += '.';

  SendWarning(wcNotification, AFileName, AMsg, APos);
end;

constructor TTopazXVirtualMachine.Create;
begin
  inherited Create;

  FGlobalVarConst := TTopazXVarConstMap.Create;
  FGlobalTypes := TTopazXTypes.Create;
  FModules := TTopazXModules.Create;
  FNamespaces := TTopazXNamespaces.Create;
  FPackages := TTopazInternalPackageManager.Create;
  FPreprocessor := TTopazSourceLexerData.Create(nil);
  FCS := TCriticalSection.Create;
  FGC := TTopazXGarbageCollector.Create;
  FOnWarning := nil;
  FOnByteCodeEmitted := nil;


  FLastError.Clear;
  FVerbosity := vmvModerate;

  InitGlobals;
  InitLiterals;
end;

destructor TTopazXVirtualMachine.Destroy;
begin
  FPreprocessor.Free;
  FGC.Free;
  FModules.Free;
  FNamespaces.Free;
  FPackages.Free;
  FGlobalVarConst.Free;

  FGlobalTypes.Free;
  FCS.Free;

  inherited Destroy;
end;

function TTopazXVirtualMachine.Run(const AFileName, ACode: TTopazSourceString
  ): Boolean;
var
  parser: TTopazXParser;
  emitter: TTopazXEmitter;
  statements: TTopazStatements = nil;
  bc: TTopazXRuntimeCode = nil;
  i: SizeInt;
  runnable: Boolean = True;
begin
  Result := true;
  FLastError.Clear;

  if Trim(ACode) = '' then
    exit;

  try
    try
      parser := TTopazXParser.Create(Self);
      try
        parser.Parse(AFileName, ACode, statements, FLastError);
      finally
        parser.Free;
      end;

      if FLastError.Occured then
        exit(false);

      emitter := TTopazXEmitter.Create(Self);
      try
        for i := 0 to statements.Count-1 do begin
          SetLength(bc, 0);
          emitter.Emit(statements[i], bc);

          if Assigned(FOnByteCodeEmitted) then
            FOnByteCodeEmitted(bc, runnable);

          if runnable then
            RunByteCode(bc, AFileName, ACode, emitter);
        end;
      finally
        emitter.Free;
      end;
    finally
      if Assigned(statements) then
        statements.Free;
    end;
  except
    on E: ETopazExit do begin
      Result := false;
      FLastError.Occured := true;
      FLastError.Message := E{%H-}.ToString;
      FLastError.Code := E.Code;
      FLastError.Kind := ETopazExit;
    end;
    on E: ETopazError do begin
      Result := false;
      FLastError.Occured := true;
      FLastError.Message := E.ToString;
      FLastError.Code := E.Code;
      FLastError.Kind := ETopazExceptionClass(E.ClassType);
    end;
    on E: EAccessViolation do begin
      Result := false;
      FLastError.Occured := true;
      FLastError.Message := TopazRuntimeErrorNames[recAccessViolation];
      FLastError.Code := Ord(recAccessViolation);
      FLastError.Kind := ETopazRuntimeError;
    end;
    on E: Exception do begin
      Result := false;
      FLastError.Occured := true;
      FLastError.Message := TopazOtherErrorName + ': ' + e{%H-}.ToString;
      FLastError.Code := -1;
      FLastError.Kind := ETopazException;
    end;
  end;
end;

function TTopazXVirtualMachine.RunFromFile(const AFileName: TTopazSourceString
  ): Boolean;
var
  ss: TStringStream;
  ucode: UnicodeString;
begin
  Result := true;
  FLastError.Clear;

  try
    ss := TStringStream.Create;
    try
      ss.LoadFromFile(String(AFileName));
      ucode := ss.UnicodeDataString;
    finally
      ss.Free;
    end;
  except
    Result := false;
    FLastError.Occured := true;
    FLastError.Message := SOURCE_FILE_READ_ERROR;
    FLastError.Code := -2;
    FLastError.Kind := ETopazException;
    exit;
  end;

  Result := Run(AFileName, ucode);
end;

procedure TTopazXVirtualMachine.AddGlobalType(AType: TTopazXType);
var
  nhash: UInt32;
begin
  if not Assigned(AType) then exit;

  nhash := AType.NameHash;

  if FGlobalTypes.FindOnly(nhash) then
    exit;

  FGlobalTypes[nhash] := AType;
  AType.FVM := Self;
  AType.Setup;
end;

procedure TTopazXVirtualMachine.AddGlobalVariable(AVarConst: TTopazXAnyVariable);
var
  nhash: UInt32;
begin
  if not Assigned(AVarConst) then exit;

  nhash := AVarConst.NameHash;

  if FGlobalVarConst.FindOnly(nhash) then
    exit;

  FGlobalVarConst[nhash] := AVarConst;
end;

function TTopazXVirtualMachine.AddAliasType(AName: UnicodeString; ATypeID:
  UInt32; AModuleID: UInt32): Boolean;
var
  tmod: TTopazXModule;
  typ, restyp: TTopazXType;
  hname: UInt32;
begin
  Result := false;
  typ := TTopazXType(GetType(AModuleID, ATypeID));

  if not Assigned(typ) or (AName = '') then
    exit;

  AName := TopazUpperCase(AName);
  hname := Hash(AName);

  if HasType(AModuleID, hname) or HasGlobalType(hname) then
    exit;

  restyp := TTopazXTypeAlias.Create(AName, typ);
  restyp.FVM := Self;
  restyp.Setup;

  if FModules.FindOnly(AModuleID, tmod) then
    tmod.AddType(restyp)
  else
    FGlobalTypes[hname] := restyp;

  Result := true;
end;

function TTopazXVirtualMachine.AddArrayType(AName: UnicodeString;
  ATypeID: UInt32; AModuleID: UInt32): Boolean;
var
  tmod: TTopazXModule;
  typ, restyp: TTopazXType;
  tname: UnicodeString;
  hname: UInt32;
begin
  Result := false;
  typ := TTopazXType(GetType(AModuleID, ATypeID));

  if not Assigned(typ) then
    exit;

  if AName = '' then
    tname := 'ARRAY(' + typ.Name + ')'
  else
    tname := AName;
  hname := Hash(tname);

  if HasType(AModuleID, hname) or HasGlobalType(hname) then
    exit;

  restyp := TTopazXTypeArray.Create(typ);
  restyp.FVM := Self;
  restyp.Setup;

  if FModules.FindOnly(AModuleID, tmod) then
    tmod.AddType(restyp)
  else
    FGlobalTypes[hname] := restyp;

  Result := true;
end;

function TTopazXVirtualMachine.AddMapType(AName: UnicodeString; AKeysID,
  AValuesID: UInt32; AModuleID: UInt32): Boolean;
var
  tmod: TTopazXModule;
  ktyp, vtyp, restyp: TTopazXType;
  tname: UnicodeString;
  hname: UInt32;
begin
  Result := false;
  ktyp := TTopazXType(GetType(AModuleID, AKeysID));
  vtyp := TTopazXType(GetType(AModuleID, AValuesID));

  if not Assigned(ktyp) or not Assigned(vtyp) then
    exit;

  if AName = '' then
    tname := 'MAP(' + ktyp.Name + ', ' + vtyp.Name + ')'
  else
    tname := AName;
  hname := Hash(tname);

  if HasType(AModuleID, hname) or HasGlobalType(hname) then
    exit;

  restyp := TTopazXTypeMap.Create(ktyp, vtyp);
  restyp.FVM := Self;
  restyp.Setup;

  if FModules.FindOnly(AModuleID, tmod) then
    tmod.AddType(restyp)
  else
    FGlobalTypes[hname] := restyp;

  Result := true;
end;

function TTopazXVirtualMachine.HasGlobalType(AID: UInt32): Boolean;
begin
  Result := GlobalTypes.FindOnly(AID);
end;

function TTopazXVirtualMachine.HasType(AModuleID, ATypeID: UInt32): Boolean;
var
  m: TTopazXModule;
begin
  Result := FModules.FindOnly(AModuleID, m) and m.Types.FindOnly(ATypeID);
end;

function TTopazXVirtualMachine.GetGlobalType(AID: UInt32): Pointer;
begin
  Result := FGlobalTypes.Find(AID);
end;

function TTopazXVirtualMachine.GetType(AModuleID, AID: UInt32): Pointer;
var
  m: TTopazXModule;
begin
  Result := nil;

  if FModules.FindOnly(AModuleID, m) then
    Result := m.Types.Find(AID);

  if not Assigned(Result) then
    Result := GetGlobalType(AID);
end;

function TTopazXVirtualMachine.GetTypeKind(APtr: Pointer): Byte;
begin
  Result := inherited GetTypeKind(APtr);

  if Assigned(APtr) then
    Result := Ord(TTopazXType(APtr).CurrentKind);
end;

function TTopazXVirtualMachine.GetLiteralEx(AValue: Pointer): Pointer;
begin
  Result := FGC.GetLiteral(TTopazXLiteralExpression(AValue));
end;

function TTopazXVirtualMachine.GetPreprocessorEx: Pointer;
begin
  Result := FPreprocessor;
end;

function TTopazXVirtualMachine.GetObjectDataPtr(AObject: Pointer): Pointer;
begin
  Result := nil;

  if not Assigned(AObject) then
    exit;

  Result := TTopazXObject(AObject).Data;
end;

function TTopazXVirtualMachine.CreateObjectUnicode(AText: UnicodeString):
  Pointer;
begin
  Result := TTopazXTypeString(BasicTypeByKind(okUnicodeString)).CreateObjectUnicode(AText, True);
end;

function TTopazXVirtualMachine.CreateObjectChar(AChar: Char): Pointer;
begin
  Result := TTopazXTypeChar(BasicTypeByKind(okChar)).CreateObjectChar(AChar, True);
end;

function TTopazXVirtualMachine.CreateObjectWideChar(AChar: WideChar): Pointer;
begin
  Result := TTopazXTypeChar(BasicTypeByKind(okWideChar)).CreateObjectWideChar(AChar, True);
end;

function TTopazXVirtualMachine.CreateObjectInteger(ANumber: LongInt): Pointer;
begin
  Result := TTopazXTypeInteger(BasicTypeByKind(okLongInt)).CreateObjectNormal(ANumber, True);
end;

function TTopazXVirtualMachine.CreateObjectLongInteger(ANumber: Int64): Pointer;
begin
  Result := TTopazXTypeInteger(BasicTypeByKind(okInt64)).CreateObjectLong(ANumber, True);
end;

function TTopazXVirtualMachine.CreateObjectLongNatural(ANumber: QWord): Pointer;
begin
  Result := TTopazXTypeNatural(BasicTypeByKind(okQWord)).CreateObjectLong(ANumber, True);
end;

function TTopazXVirtualMachine.CreateObjectFloat(ANumber: Double): Pointer;
begin
  Result := TTopazXTypeFloat(BasicTypeByKind(okDouble)).CreateObjectDouble(ANumber, True);
end;

function TTopazXVirtualMachine.CreateObjectBoolean(AValue: Boolean): Pointer;
begin
  Result := TTopazXTypeBoolean(BasicTypeByKind(okBoolean)).CreateObject(AValue, True);
end;

function TTopazXVirtualMachine.BasicTypeByKind(AKind: TTopazObjectKind
  ): TTopazXType;
begin
  Result := GlobalTypes[TopazInbuiltBasicHashes[AKind]];
end;

procedure TTopazXVirtualMachine.SendWarning(AKind: TTopazWarningCode;
  AFileName, AMsg: UnicodeString; APos: TTopazSourcePosition);
begin
  if FVerbosity <> vmvLoud then exit;

  if Assigned(FOnWarning) then
    FOnWarning(AKind, AFileName, AMsg, APos);
end;

initialization
  SetExceptionMask(GetExceptionMask + [exZeroDivide, exOverflow, exUnderflow,
    exPrecision, exInvalidOp]);
  SetPrecisionMode(pmDouble);

  DefaultAutoType := TTopazXTypeInteger.Create(tnsNormal);
  TTopazXTypeModule.FGlobal := TTopazXTypeModule.Create;

finalization
  DefaultAutoType.Free;
  TTopazXTypeModule.FGlobal.Free;

end.

