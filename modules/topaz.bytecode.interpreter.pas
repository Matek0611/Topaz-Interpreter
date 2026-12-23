{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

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
  Topaz.ErrorCodes, Topaz.Lexer, Topaz.Packages, Topaz.ByteCode.Types,
  Topaz.Threading, Topaz.NativesAPI, Topaz.GPU, Topaz.ErrorMessages;

type

  TTopazXObject = class;
  TTopazXTypeComponent = class;
  TTopazXGeneratorState = class;
  TTopazXStaticObject = class;
  TTopazXObjectArray = array of TTopazXObject;
  PTopazXObjectArray = ^TTopazXObjectArray;

  ETopazRaisedException = class(ETopazError)
  private
    FExceptionObject: TTopazXObject;
    FExceptionMessage: TTopazSourceString;
    FDocPos: TTopazSourcePosition;
  public
    constructor Create(AExceptionObject: TTopazXObject;
      const AExceptionMessage: TTopazSourceString);
    function ToString: TTopazSourceString; override;

    property ExceptionObject: TTopazXObject read FExceptionObject;
    property DocPos: TTopazSourcePosition read FDocPos write FDocPos;
  end;

  ETopazTaskFailure = class(ETopazError)
  private
    FFailureMessage: TTopazSourceString;
  public
    constructor Create(const AMessage: TTopazSourceString);
    function ToString: TTopazSourceString; override;
  end;

  TTopazXFunctionOverload = class;
  TTopazXFunctionOverloads = class;
  TTopazXFunction = class;
  TTopazXExternalCallbackContext = class;

  TTopazXModule = class;

  TTopazXVirtualMachine = class;

  { TTopazXAtom }

  TTopazXAtom = class(TTopazXManagedObject)
  private
    FDocComment: TTopazSourceString;
  public
    constructor Create; override;

    property DocComment: TTopazSourceString read FDocComment write FDocComment;
  end;

  TTopazXAtomClass = class of TTopazXAtom;

  { TTopazXDetailedAtom }

  TTopazXDetailedAtom = class(TTopazXAtom)
  private
    FAttributes: TTopazXObjectArray;
    FHintDirectives: TTopazHintDirectives;
    FHintDirectivesKinds: TTopazHintDirectiveKinds;
    FBorrowedAttributes: Boolean;
  public
    constructor Create; override;
    destructor Destroy; override;

    procedure AddAttribute(AAttributeObject: TTopazXObject); inline;
    procedure BorrowAttributesFrom(ASource: TTopazXDetailedAtom);
    procedure SetHint(AKind: TTopazHintDirectiveKind; const AMessage: TTopazSourceString);
    procedure CopyHintsTo(ATarget: TTopazXDetailedAtom);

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

  { TTopazHashMapSourceTokenKindFunction }

  TTopazHashMapSourceTokenKindFunction = packed class(specialize TTopazHashMapAbstractFunction<TTopazSourceTokenKind>)
  public
    class function Hash(AValue: TTopazSourceTokenKind): UInt32; override;
  end;

  TTopazXTypeMembers = class(specialize TTopazHashMap<UInt32, TTopazXObject, TTopazHashMapUInt32Function>);
  TTopazXTypeExtensions = class(specialize TTopazClassHashMap<UInt32, TTopazXStaticObject, TTopazHashMapUInt32Function>);
  TTopazXTypeOperators = class(specialize TTopazClassHashMap<TTopazSourceTokenKind, TTopazXFunctionOverloads, TTopazHashMapSourceTokenKindFunction>);

  TTopazXOperatorCacheEntry = record
    &Operator: TTopazSourceTokenKind;
    Overloads: TTopazXFunctionOverloads;
    Count: SizeInt;
    Left, Right: Pointer;
    Overload: TTopazXFunctionOverload;
  end;

  { TTopazXType }

  TTopazXType = class(TTopazXDetailedAtom)
  protected
    FOperatorCache: array[0..7] of TTopazXOperatorCacheEntry;
    FCustomName: TTopazSourceString;
    FSourceName: TTopazSourceString;
    FKind: TTopazObjectKind;
    FVM: TTopazXVirtualMachine;
    FDefaultValue: TTopazXObject;
    FTypeObject: TTopazXObject;
    FMembers: TTopazXTypeMembers;
    FExtensions: TTopazXTypeExtensions;
    FOwnedExtensions: array of TTopazXManagedObject;
    FOperators: TTopazXTypeOperators;

    procedure MemberFree(var AElement: TTopazXObject);
    function GetTypeObject: TTopazXObject;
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
    function Compare(AThisTyped, AAnother: TTopazXObject): TValueRelationship; reintroduce; virtual;
    function CurrentKind: TTopazObjectKind; virtual;
    function GetMember(ABase: TTopazXObject; const ANameHash: UInt32; AState: Pointer): TTopazXObject; virtual;
    function GetSelfMember(ABase: TTopazXObject; const ANameHash: UInt32; AState: Pointer): TTopazXObject; virtual;
    function GetPropertyIndexer(ABase: TTopazXObject; AGetter: Boolean): TTopazXFunctionOverload; virtual;
    function SetMember(ABase: TTopazXObject; const ANameHash: UInt32; AValue: TTopazXObject; AState: Pointer): Boolean; virtual;
    function WithoutRef(AObject: TTopazXObject): TTopazXType; virtual;
    function WithoutAlias: TTopazXType; virtual;
    function IsDeclarable: Boolean; virtual;
    function IsArgumentStoreable: Boolean; virtual;
    function FindOperatorOverload(AOperator: TTopazSourceTokenKind;
      AArgs: TTopazXObjectArray): TTopazXFunctionOverload;

    property Kind: TTopazObjectKind read FKind;
    property CustomName: TTopazSourceString read FCustomName write FCustomName;
    property SourceName: TTopazSourceString read FSourceName write FSourceName;
    property VM: TTopazXVirtualMachine read FVM write FVM;
    property TypeObject: TTopazXObject read GetTypeObject;
    property Extensions: TTopazXTypeExtensions read FExtensions;
    procedure OwnExtension(AObject: TTopazXManagedObject);
    property Operators: TTopazXTypeOperators read FOperators;
  end;

  TTopazXTypeClassOf = class of TTopazXType;

  TTopazXTypes = class(specialize TTopazXClassIdentifiersMap<TTopazXType>);

  { TTopazXTypeHolder }

  TTopazXTypeHolder = class(TTopazXType)
  public
    constructor Create; override;

    function CopyData(AObject: TTopazXObject): Pointer; override;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray
      ): UnicodeString; override;
    function Name: TTopazSourceString; override;
    function TypeSize: SizeInt; override;
    function GetMember(ABase: TTopazXObject; const ANameHash: UInt32;
      AState: Pointer): TTopazXObject; override;
    function GetSelfMember(ABase: TTopazXObject; const ANameHash: UInt32;
      AState: Pointer): TTopazXObject; override;
    function GetPropertyIndexer(ABase: TTopazXObject; AGetter: Boolean
      ): TTopazXFunctionOverload; override;
    function SetMember(ABase: TTopazXObject; const ANameHash: UInt32;
      AValue: TTopazXObject; AState: Pointer): Boolean; override;
  end;

  { TTopazXTypeAlias }

  TTopazXTypeAlias = class(TTopazXType)
  private
    FBaseType: TTopazXType;
  public
    constructor Create(AName: TTopazSourceString; ABaseType: TTopazXType); reintroduce;

    function DefaultValue: TTopazXObject; override;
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
    function ObjectHash(AObject: TTopazXObject): UInt64; override;
    function Compare(AThisTyped, AAnother: TTopazXObject): TValueRelationship; override;
    function CurrentKind: TTopazObjectKind; override;
    function GetMember(ABase: TTopazXObject; const ANameHash: UInt32; AState: Pointer): TTopazXObject; override;
    function GetSelfMember(ABase: TTopazXObject; const ANameHash: UInt32;
      AState: Pointer): TTopazXObject; override;
    function GetPropertyIndexer(ABase: TTopazXObject; AGetter: Boolean): TTopazXFunctionOverload;
      override;
    function SetMember(ABase: TTopazXObject; const ANameHash: UInt32;
      AValue: TTopazXObject; AState: Pointer): Boolean; override;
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
    function GetMember(ABase: TTopazXObject; const ANameHash: UInt32;
      AState: Pointer): TTopazXObject; override;
    function GetSelfMember(ABase: TTopazXObject; const ANameHash: UInt32;
      AState: Pointer): TTopazXObject; override;
    function GetPropertyIndexer(ABase: TTopazXObject; AGetter: Boolean): TTopazXFunctionOverload;
      override;
    function SetMember(ABase: TTopazXObject; const ANameHash: UInt32;
      AValue: TTopazXObject; AState: Pointer): Boolean; override;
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
    function IsDeclarable: Boolean; override;
  end;

  { TTopazXTypeModule }

  TTopazXTypeModule = class(TTopazXType)
  public
    constructor Create; override;

    function CreateModuleObject(AModule: TTopazXModule): TTopazXObject;

    procedure Assign(AFrom: Pointer; ATo, APrev: TTopazXObject); override;
    function GetExternalPointer(AObject: TTopazXObject; out AFree: Boolean
      ): Pointer; override;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray): UnicodeString; override;
    function Name: TTopazSourceString; override;
    function TypeSize: SizeInt; override;
    function GetMember(ABase: TTopazXObject; const ANameHash: UInt32; AState: Pointer): TTopazXObject; override;
    function IsArgumentStoreable: Boolean; override;
  end;

  { TTopazXTypeTask }

  TTopazXTypeTask = class(TTopazXType)
  private
    FReturnType: TTopazXType;
    FWaitFunction: TTopazXFunction;
    FCancelFunction: TTopazXFunction;
  public
    constructor Create(AReturnType: TTopazXType); reintroduce;
    destructor Destroy; override;

    procedure Setup; override;
    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    function GetExternalPointer(AObject: TTopazXObject; out AFree: Boolean
      ): Pointer; override;
    function Name: TTopazSourceString; override;
    function TypeSize: SizeInt; override;
    function GetMember(ABase: TTopazXObject; const ANameHash: UInt32;
      AState: Pointer): TTopazXObject; override;

    property ReturnType: TTopazXType read FReturnType;
  end;

  TTopazXTypeGeneratorData = class(TTopazXObjectTypData)
  private
    FState: TTopazXGeneratorState;
  public
    destructor Destroy; override;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;

    procedure SetState(AState: TTopazXGeneratorState);
    property State: TTopazXGeneratorState read FState;
  end;

  TTopazXTypeGenerator = class(TTopazXType)
  public
    constructor Create; override;

    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function Name: TTopazSourceString; override;
    function TypeSize: SizeInt; override;
  end;

  { TTopazXTypeAttributeDataItem }

  TTopazXTypeAttributeDataItem = record
  public
    Name: UnicodeString;
    NameHash: UInt32;
    Value: TTopazXObject;
  public
    constructor Create(AName: UnicodeString; AValue: TTopazXObject);
  end;

  TTopazXAttributeInitializer = record
    FieldIndex: SizeInt;
    PropertyHash: UInt32;
    Value: TTopazXObject;
  end;
  TTopazXAttributeInitializers = array of TTopazXAttributeInitializer;

  { TTopazXTypeAttributeData }

  TTopazXTypeAttributeData = class(TTopazXObjectTypData)
  private
    FData: array of TTopazXTypeAttributeDataItem;
    FInitializers: TTopazXAttributeInitializers;
  public
    constructor Create(AObject: TTopazXObject); override;
    constructor CreateCopy(AObject: TTopazXObject;
      ASource: TTopazXTypeAttributeData);
    destructor Destroy; override;

    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
    procedure SetField(AIndex: SizeInt; AValue: TTopazXObject);
    function GetField(AIndex: SizeInt): TTopazXObject;
    procedure AddInitializer(AFieldIndex: SizeInt; APropertyHash: UInt32;
      AValue: TTopazXObject);
    property Initializers: TTopazXAttributeInitializers read FInitializers;
  end;

  { TTopazXTypeAttribute }

  TTopazXAttributeField = record
    Name: TTopazSourceString;
    NameHash: UInt32;
    FieldType: TTopazXType;
    DefaultValue: TTopazXObject;
  end;
  TTopazXAttributeFields = array of TTopazXAttributeField;

  TTopazXAttributeProperty = record
    Name: TTopazSourceString;
    NameHash: UInt32;
    Getter, Setter: TTopazXFunctionOverload;
  end;
  TTopazXAttributeProperties = array of TTopazXAttributeProperty;

  TTopazXTypeAttribute = class(TTopazXType)
  private
    FTargets: TTopazElementAttributeTargets;
    FRepeatable: Boolean;
    FFields: TTopazXAttributeFields;
    FProperties: TTopazXAttributeProperties;
    FDefaultField: SizeInt;
  public
    constructor Create; override;
    destructor Destroy; override;

    procedure AddField(const AName: TTopazSourceString; AType: TTopazXType;
      ADefaultValue: TTopazXObject);
    procedure AddProperty(const AName: TTopazSourceString;
      AGetter, ASetter: TTopazXFunctionOverload);
    function HasProperty(ANameHash: UInt32): Boolean;
    function PropertySetter(ANameHash: UInt32): TTopazXFunctionOverload;
    function CloneAttribute(AObject: TTopazXObject): TTopazXObject;
    function CopyData(AObject: TTopazXObject): Pointer; override;
    procedure Assign(AFrom: Pointer; ATo, APrev: TTopazXObject); override;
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
    function GetMember(ABase: TTopazXObject; const ANameHash: UInt32;
      AState: Pointer): TTopazXObject; override;
    function SetMember(ABase: TTopazXObject; const ANameHash: UInt32;
      AValue: TTopazXObject; AState: Pointer): Boolean; override;
    function IsDeclarable: Boolean; override;

    property Targets: TTopazElementAttributeTargets read FTargets write FTargets;
    property Repeatable: Boolean read FRepeatable write FRepeatable;
    property Fields: TTopazXAttributeFields read FFields;
    property DefaultField: SizeInt read FDefaultField;
  end;

  { TTopazXTypeProperty }

  TTopazXTypeProperty = class(TTopazXType)
  public
    constructor Create; reintroduce;

    function DefaultValue: TTopazXObject; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;

    function IsDeclarable: Boolean; override;

    procedure SetFuncs(ASelf: TTopazXObject; AGetter, ASetter: TTopazXFunctionOverload);
    function GetValue(AProperty, ASelf: TTopazXObject; AState: Pointer): TTopazXObject;
    procedure SetValue(ASelf: TTopazXObject; AValue: TTopazXObject; AState: Pointer);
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

    function CreateObject(const AValue: Boolean; AIsLiteral: Boolean = False): TTopazXObject;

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
    FNames: array of UnicodeString;
    FNameHashes: array of UInt32;
  public
    constructor Create(const AName: TTopazSourceString); reintroduce;
    destructor Destroy; override;

    procedure AddValue(const AName: UnicodeString; AValue: Int64);
    function NameCount: SizeInt;
    function NameAt(AIndex: SizeInt): UnicodeString;
    function NameOfValue(AValue: Int64; out AName: UnicodeString): Boolean;
    function ValueOfName(const AName: UnicodeString; out AValue: Int64): Boolean;
    function GetMember(ABase: TTopazXObject; const ANameHash: UInt32; AState: Pointer): TTopazXObject; override;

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

  TTopazDenseArray = array of Int64;

  { TTopazXTypeArrayData }

  TTopazXTypeArrayData = class(TTopazXObjectTypData)
  private
    FArray: array of TTopazXObject;
    FFrozen: Boolean;
    FBackingRecord: TTopazXObject;
    FBackingAddress: PByte;
    FBackingType: TTopazXType;
    FDense: TTopazDenseArray;
    FDenseCount: SizeInt;
    FIsDense: Boolean;
    procedure Materialize;
    procedure Unpack; inline;
    class procedure PublishNativeLayout; static;
    procedure CheckMutable;
    procedure CheckResizable;
    procedure WriteBacking(AID: SizeInt; AValue: TTopazXObject);
    procedure RefreshBacking(AID: SizeInt);

    function GetElement(AID: SizeInt): TTopazXObject;
    function GetSize: SizeInt;
    procedure SetElement(AID: SizeInt; const AValue: TTopazXObject);
  public
    constructor Create(AObject: TTopazXObject); override;
    destructor Destroy; override;

    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
    function ExternalPointer: Pointer;
    procedure Bind(ARecord: TTopazXObject; AAddress: PByte;
      AElementType: TTopazXType; ACount: SizeInt);

    procedure Add(AObject: TTopazXObject);
    function CanAppendValue: Boolean;
    procedure AppendValue(ABits: Int64);
    function TryCopyTo(ADest: PByte; AKind: TTopazObjectKind): Boolean;
    function TryLoadFrom(ASource: PByte; ACount: SizeInt): Boolean;
    function TryReadDense(AIndex: Int64; out ABits: Int64): Boolean;
    procedure Truncate(ASize: SizeInt);
    procedure Insert(AID: SizeInt; AObject: TTopazXObject);
    procedure Remove(AID: SizeInt);
    procedure Delete(AFrom, ATo: SizeInt);
    procedure Resize(ASize: SizeInt);
    procedure Clear; inline;

    function AsString(var ASeen: TTopazXObjectArray): UnicodeString;

    property Size: SizeInt read GetSize;
    property Element[AID: SizeInt]: TTopazXObject read GetElement write SetElement; default;
    property Frozen: Boolean read FFrozen write FFrozen;
  end;

  { TTopazXTypeArray }

  TTopazXTypeArray = class(TTopazXType)
  private
    FArrayType: TTopazXType;
    FCompositionType: TTopazXTypeComponent;
    FGetter: TTopazXFunctionOverload;
    FSetter: TTopazXFunctionOverload;
    FResizeFunction, FFillFunction, FGetFunction, FClearFunction,
    FAddFunction, FInsertFunction, FRemoveFunction, FDeleteFunction,
    FSizeFunction: TTopazXFunction;

    function GetCompositionType: TTopazXTypeComponent;
  public
    constructor Create(AArrayType: TTopazXType); reintroduce;
    destructor Destroy; override;

    procedure Setup; override;

    function DefaultValue: TTopazXObject; override;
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
    function GetMember(ABase: TTopazXObject; const ANameHash: UInt32;
      AState: Pointer): TTopazXObject; override;
    function GetPropertyIndexer(ABase: TTopazXObject; AGetter: Boolean): TTopazXFunctionOverload;
      override;

    procedure SetObjectItems(AObject: TTopazXObject; AItems: TTopazXObjectArray);

    property ArrayType: TTopazXType read FArrayType;
    property CompositionType: TTopazXTypeComponent read GetCompositionType;
  end;

  { TTopazXTypeMapDataEntry }

  TTopazXTypeMapDataEntry = packed record
  public
    Key, Value: TTopazXObject;
    Distance: SizeInt;
    ChildHint: SizeInt;
  public
    procedure Connect(AHost: TTopazXObject); inline;
    procedure Disconnect(AHost: TTopazXObject); inline;
  end;

  TTopazXTypeMapDataEntries = array of TTopazXTypeMapDataEntry;

  { TTopazXTypeMapData }

  TTopazXTypeMapData = class(TTopazXObjectTypData)
  private
    FCapacity: SizeInt;
    FFrozen: Boolean;
    FLength: SizeInt;
    FEntries: TTopazXTypeMapDataEntries;
    FAutoKeys: Boolean;

    function GetIndex(AObject: TTopazXObject): SizeInt;
    function AutoKeyHash(AObject: TTopazXObject): UInt64;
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
    property Frozen: Boolean read FFrozen write FFrozen;
    property Entries: TTopazXTypeMapDataEntries read FEntries;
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

    function DefaultValue: TTopazXObject; override;
    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    function Cast(AObject: TTopazXObject; AType: TTopazXType; out
      ACasted: TTopazXObject): Boolean; override;
    function IsUntyped: Boolean;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray): UnicodeString; override;
    function Name: TTopazSourceString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function GetExternalPointer(AObject: TTopazXObject; out AFree: Boolean): Pointer; override;
    function TypeSize: SizeInt; override;
    function ObjectHash(AObject: TTopazXObject): UInt64; override;
    function GetPropertyIndexer(ABase: TTopazXObject; AGetter: Boolean): TTopazXFunctionOverload;
      override;

    procedure SetObjectItems(AObject: TTopazXObject; AItems: TTopazXObjectArray);

    property KeyType: TTopazXType read FKeyType;
    property ValueType: TTopazXType read FValueType;
  end;

  { TTopazXTypePointer }

  TTopazXTypePointer = class(TTopazXType)
  public
    constructor Create; override;

    function DefaultValue: TTopazXObject; override;
    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    function CopyData(AObject: TTopazXObject): Pointer; override;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray): UnicodeString; override;
    function Name: TTopazSourceString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function TypeSize: SizeInt; override;
  end;

  { TTopazXTypeFunctionOverloads }

  TTopazXTypeFunctionOverloads = class(TTopazXType)
  public
    constructor Create; override;

    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray): UnicodeString; override;
    function Name: TTopazSourceString; override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function TypeSize: SizeInt; override;
    function IsDeclarable: Boolean; override;
    function Cast(AObject: TTopazXObject; AType: TTopazXType;
      out ACasted: TTopazXObject): Boolean; override;

    function CreateObject(const AOverloads: TTopazXFunctionOverloads): TTopazXObject;
  end;

  { TTopazXTypeEventItem }

  TTopazXTypeEventItem = record
  public
    Func: TTopazXFunctionOverload;
    Anonymous: Boolean;
  public
    constructor Create(AFunc: TTopazXFunctionOverload; AAnonymous: Boolean);

    class operator = (A, B: TTopazXTypeEventItem): Boolean;
  end;

  { TTopazXTypeEventList }

  TTopazXTypeEventList = class(specialize TTopazList<TTopazXTypeEventItem>)
  protected
    procedure ElementFree(var AElement: TTopazXTypeEventItem);
  public
    constructor Create; reintroduce;
  end;

  { TTopazXTypeEvent }

  TTopazXTypeEvent = class(TTopazXType)
  private
    FPrototype: TTopazFunctionPrototype;
  public
    constructor Create(APrototype: TTopazFunctionPrototype); reintroduce;

    procedure Setup; override;

    function DefaultValue: TTopazXObject; override;
    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function GetExternalPointer(AObject: TTopazXObject; out AFree: Boolean): Pointer; override;
    function TypeSize: SizeInt; override;
    function Name: TTopazSourceString; override;

    procedure Invoke(AObject: TTopazXObject; AState: Pointer;
      AArgs: TTopazXObjectArray);
    function IsCompatibile(AArgs: TTopazXObjectArray): Boolean;
    function Add(AObject, AFuncs: TTopazXObject): Boolean;
    procedure Remove(AObject, AFuncs: TTopazXObject);

    property Prototype: TTopazFunctionPrototype read FPrototype;
  end;

  TTopazXTypeRecordField = class;
  TTopazXTypeRecordFieldList = array of TTopazXTypeRecordField;

  { TTopazXTypeRecordReferenceTypData }

  TTopazXTypeRecordReferenceTypData = class(TTopazXObjectTypData)
  private
    FField: TTopazXTypeRecordField;
  public
    property Field: TTopazXTypeRecordField read FField write FField;
  end;

  { TTopazXTypeRecordData }

  TTopazXTypeRecordData = class(TTopazXObjectTypData)
  private
    FReferences: SizeInt;
    FManagedData: array of TTopazXTypeRecordData;
    FViewData: array of TTopazXTypeRecordData;
  public
    ActiveField: SizeInt;
    OwnsStorage: Boolean;
    Destructed: Boolean;
    ManagedFields: TTopazXObjectArray;
    NestedViews: TTopazXObjectArray;

    constructor Create(AObject: TTopazXObject); override;
    destructor Destroy; override;
    procedure Release;
    procedure SetManagedData(AIndex: SizeInt; AData: TTopazXTypeRecordData);
    procedure SetViewData(AIndex: SizeInt; AData: TTopazXTypeRecordData);
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TTopazXTypeRecordField }

  TTopazXTypeRecord = class;

  TTopazXTypeRecordField = class
  public
    constructor Create(ANameHash: UInt32; AType: TTopazXType; ASize: SizeInt = 1;
      AOffset: SizeUInt = 0); overload;
    constructor Create(ANameHash: UInt32; AFields: TTopazXTypeRecordFieldList;
      AIsUnion: Boolean; AOffset: SizeUInt = 0); overload;
    destructor Destroy; override;

    function FullSize: SizeInt;
  public
    NameHash: UInt32;
    Offset: SizeUInt;
    XType: TTopazXType;
    Size: SizeInt;
    SubFields: TTopazXTypeRecordFieldList;
    SubIsUnion: Boolean;
    NestedType: TTopazXTypeRecord;
    ArrayViewType: TTopazXType;
  end;

  { TTopazXTypeRecord }

  TTopazXTypeRecord = class(TTopazXType)
  private
    FFields: TTopazXTypeRecordFieldList;
    FConstructorCode: TTopazVirtualByteCode;
    FDestructorCode: TTopazVirtualByteCode;
    FLayoutSize: SizeUInt;
    FLayoutAlignment: SizeUInt;
    FModuleID: UInt32;

    function CompareFields(const A, B: TTopazXTypeRecordField; const AParams: array of Pointer): Boolean;
  public
    constructor Create(AName: UnicodeString; AIsUnion: Boolean); reintroduce;
    destructor Destroy; override;

    procedure Setup; override;
    procedure CopyRecordMemory(ASource, ADestination: Pointer;
      AActiveField: SizeInt = -1;
      ASourceData: TTopazXTypeRecordData = nil);
    procedure ClearRecordMemory(AData: Pointer; AActiveField: SizeInt = -1;
      ARecordData: TTopazXTypeRecordData = nil);

    function DefaultValue: TTopazXObject; override;
    procedure Construct(AObject: TTopazXObject);
    procedure Destruct(AObject: TTopazXObject);
    function NeedsConstruction: Boolean;
    procedure ConstructMembers(AObject: TTopazXObject);
    function CopyValue(AObject: TTopazXObject): TTopazXObject;
    function IsUnion: Boolean;
    procedure AddField(AField: TTopazXTypeRecordField);
    function ExternalFloatMask: Byte;
    function GetHFAInfo(out AElementSize, AElementCount: Byte): Boolean;

    function CopyData(AObject: TTopazXObject): Pointer; override;
    procedure Assign(AFrom: Pointer; ATo, APrev: TTopazXObject); override;
    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray):
      UnicodeString; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function TypeSize: SizeInt; override;
    function Cast(AObject: TTopazXObject; AType: TTopazXType; out ACasted:
      TTopazXObject): Boolean; override;
    function GetMember(ABase: TTopazXObject; const ANameHash: UInt32;
      AState: Pointer): TTopazXObject; override;
    function SetMember(ABase: TTopazXObject; const ANameHash: UInt32;
      AValue: TTopazXObject; AState: Pointer): Boolean; override;

    property Fields: TTopazXTypeRecordFieldList read FFields;
    property ConstructorCode: TTopazVirtualByteCode read FConstructorCode write FConstructorCode;
    property ModuleID: UInt32 read FModuleID write FModuleID;
    property DestructorCode: TTopazVirtualByteCode read FDestructorCode write FDestructorCode;
  end;

  { TTopazXMethods }

  TTopazXMethods = class(specialize TTopazObjectList<TTopazXFunction>) // unique names only
  private
    FA: UInt32;
    FM: UInt32;
    FHashTable: TInt32Array;
    FDirty: Boolean;

    function GetHash(AIndex: SizeInt): UInt32;
    function GetM: UInt32;
    function GetA: UInt32;
    procedure Rebuild;
  public
    procedure Refresh;

    procedure AddMethod(AMethod: TTopazXFunction; ARefresh: Boolean = True); inline;
    function GetMethodIndex(ANameHash: UInt32): SizeInt; inline;

    property M: UInt32 read GetM;
    property A: UInt32 read GetA;
  end;

  { TTopazXTypeFeatureUsingField }

  TTopazXTypeFeatureUsingField = record
  public
    Name: TTopazSourceString;
    NameHash: UInt32;
    XType: TTopazXType;
  public
    constructor Create(AName: TTopazSourceString; AType: TTopazXType);

    class operator = (A, B: TTopazXTypeFeatureUsingField): Boolean;
  end;

  TTopazXTypeFeatureUsingFields = class(specialize TTopazList<TTopazXTypeFeatureUsingField>);

  { TTopazXTypeFeature }

  TTopazXFeatureProperty = record
    Name: TTopazSourceString;
    NameHash: UInt32;
    Getter, Setter: TTopazXFunctionOverload;
    Metadata: TTopazXDetailedAtom;
  end;

  TTopazXTypeFeature = class(TTopazXType)
  private
    FMethods: TTopazXMethods;
    FUsingFields: TTopazXTypeFeatureUsingFields;
    FProperties: array of TTopazXFeatureProperty;
  public
    constructor Create; override;
    destructor Destroy; override;

    procedure AddProperty(const AName: TTopazSourceString; AGetter, ASetter: TTopazXFunctionOverload;
      AMetadata: TTopazXDetailedAtom);
    function PropertyCount: SizeInt;
    function PropertyAt(AIndex: SizeInt): TTopazXFeatureProperty;

    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    function IsDeclarable: Boolean; override;

    property Methods: TTopazXMethods read FMethods;
    property UsingFields: TTopazXTypeFeatureUsingFields read FUsingFields;
  end;

  TTopazXTypeFeatures = class(specialize TTopazList<TTopazXTypeFeature>);

  { TTopazXTypeComponentField }

  TTopazXTypeComponentField = record
  public
    Name: TTopazSourceString;
    NameHash: UInt32;
    XType: TTopazXType;
    IsPublic: Boolean;
    Getter, Setter: TTopazXFunctionOverload;
    Metadata: TTopazXDetailedAtom;
    SourceName: TTopazSourceString;
  public
    constructor Create(AName: TTopazSourceString; AType: TTopazXType;
      AIsPublic: Boolean; AGetter, ASetter: TTopazXFunctionOverload);
  end;

  { TTopazXTypeComponentFields }

  TTopazXTypeComponentFields = record
  private
    FHashTable: TInt32Array;
    FDirty: Boolean;

    function GetHash(AIndex: SizeInt): UInt32;
    procedure Rebuild;
  public
    M, A: UInt32;
    Elements: array of TTopazXTypeComponentField;
  public
    procedure Init;
    procedure Done;

    procedure Refresh;

    procedure AddField(AField: TTopazXTypeComponentField; ARefresh: Boolean = True); inline;
    function GetFieldIndex(ANameHash: UInt32): SizeInt; inline;
  end;

  { TTopazXFeaturedMethods }

  TTopazXFeaturedMethods = class(TTopazXMethods)
  protected
    procedure ElementFree(var AElement: TTopazXFunction); override;
  end;

  { TTopazXTypeComponent }

  TTopazXTypeComponent = class(TTopazXType)
  private
    FDefaultConstructor: TTopazXRuntimeChunk;
    FViaHashes: array of UInt32;
    FViaFeatures: array of TTopazXTypeFeature;
    FDefaultDestructor: TTopazXRuntimeChunk;
    FFields: TTopazXTypeComponentFields;
    FMethods: TTopazXFeaturedMethods;
    FFeatures: TTopazXTypeFeatures;
    FStatics: TTopazXTypeComponentFields;
    FStaticValues: TTopazXObjectArray;
    FStaticRoot: TTopazXCollectableObject;

    function StaticMethod(ANameHash: UInt32; APublicOnly: Boolean): TTopazXObject;
  public
    constructor Create; override;
    destructor Destroy; override;

    function AddField(AField: TTopazXTypeComponentField): Boolean;
    procedure AddStatic(AField: TTopazXTypeComponentField);
    function IsPrivateData(ANameHash: UInt32): Boolean;
    function GetStatic(ANameHash: UInt32; APublicOnly: Boolean; AState: Pointer): TTopazXObject;
    function SetStatic(ANameHash: UInt32; AValue: TTopazXObject; AState: Pointer): Boolean;
    function AddFeature(AFeature: TTopazXTypeFeature): Boolean;
    procedure AddMethodVia(ANameHash: UInt32; AFeature: TTopazXTypeFeature);
    function FindViaFeature(ANameHash: UInt32): TTopazXTypeFeature;
    function GetFeatureMember(AFeatureHash, ANameHash: UInt32): TTopazXObject;

    function DefaultValue: TTopazXObject; override;
    function CompatibileWith(const AType: TTopazXType): TTopazXTypeCompabilityLevel; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function CopyData(AObject: TTopazXObject): Pointer; override;
    procedure Assign(AFrom: Pointer; ATo, APrev: TTopazXObject); override;
    function GetExternalPointer(AObject: TTopazXObject; out AFree: Boolean): Pointer; override;
    function AsString(AObject: TTopazXObject; var ASeen: TTopazXObjectArray): UnicodeString; override;
    function TypeSize: SizeInt; override;
    function Cast(AObject: TTopazXObject; AType: TTopazXType; out ACasted: TTopazXObject): Boolean; override;
    function ObjectHash(AObject: TTopazXObject): UInt64; override;
    function Compare(AThisTyped, AAnother: TTopazXObject): TValueRelationship; override;
    function GetMember(ABase: TTopazXObject; const ANameHash: UInt32;
      AState: Pointer): TTopazXObject; override;
    function GetSelfMember(ABase: TTopazXObject; const ANameHash: UInt32;
      AState: Pointer): TTopazXObject; override;
    function GetPropertyIndexer(ABase: TTopazXObject; AGetter: Boolean): TTopazXFunctionOverload;
      override;
    function SetMember(ABase: TTopazXObject; const ANameHash: UInt32;
      AValue: TTopazXObject; AState: Pointer): Boolean; override;

    function Supports(AIID: TGuid): Boolean; overload; override;

    property DefaultConstructor: TTopazXRuntimeChunk read FDefaultConstructor write FDefaultConstructor;
    property DefaultDestructor: TTopazXRuntimeChunk read FDefaultDestructor write FDefaultDestructor;
    property Methods: TTopazXFeaturedMethods read FMethods;
    property Fields: TTopazXTypeComponentFields read FFields;
    property Features: TTopazXTypeFeatures read FFeatures;
  end;

  { TTopazXTypeMetaType }

  TTopazXTypeMetaType = class(TTopazXType)
  private
    FOfType: TTopazXType;
  public
    constructor Create(const AOfType: TTopazXType); reintroduce;

    property OfType: TTopazXType read FOfType;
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

    class function NewObject(ATyp: TTopazXType; AIsLiteral: Boolean = False): TTopazXObject; virtual;
  public
    constructor Create(ATyp: TTopazXType; AIsLiteral: Boolean = False); reintroduce;
    destructor Destroy; override;

    procedure Recreate(ATyp: TTopazXType; AIsLiteral: Boolean = False);
    procedure Kill; override;
    class function New(AVM: TTopazXVirtualMachine; ATyp: TTopazXType;
      AIsLiteral: Boolean = False): TTopazXObject;

    function CopyData: Pointer; inline;
    function CopyTypData(AObject: TTopazXObject): TTopazXObjectTypData; inline;
    procedure Assign(AFrom: Pointer; AType: TTopazXType); // only literals
    function RawClone: TTopazXManagedObject; override;
    function Clone: TTopazXObject;
    function AsString(var ASeen: TTopazXObjectArray): UnicodeString;
    function LiteralHash: UInt32; override;
    function ObjectKind: TTopazObjectKind; override;
    function CoreObjectKind: TTopazObjectKind;
    function IsNil: Boolean; inline;
    function IsCollectionEnabled: Boolean; override;
    function IsRecyclable: Boolean; override;
    function IsArgumentStoreable: Boolean;

    function Compare(A: TTopazXManagedObject): TValueRelationship; override; overload;
    function Compare(A: TTopazXObject): TValueRelationship; overload;

    function PerformCast(AType: TTopazXType; out AResult: TTopazXObject): Boolean; inline;
    function PerformUnaryOperationEx(const AOperator: TTopazSourceTokenKind):
      TTopazXManagedObject; override; overload;
    function PerformBinaryOperationEx(AOther: TTopazXManagedObject; const AOperator:
      TTopazSourceTokenKind): TTopazXManagedObject; override; overload;
    procedure PerformUnaryOperation(const AOperator: TTopazSourceTokenKind;
      var AResult: TTopazXObject); overload;
    procedure PerformBinaryOperation(AOther: TTopazXObject;
      const AOperator: TTopazSourceTokenKind;
      var AResult: TTopazXObject); overload;

    function Supports(AIID: TGuid): Boolean; override;

    property Data: Pointer read FData write FData;
    property Typ: TTopazXType read FTyp;
    property TargetType: TTopazXType read GetTargetType;
    property TypData: TTopazXObjectTypData read GetTypData write SetTypData;
  end;

  PTopazXObject = ^TTopazXObject;

  { TTopazXStaticObject }

  TTopazXStaticObject = class(TTopazXObject)
  public
    function IsCollectionEnabled: Boolean; override;
    function IsRecyclable: Boolean; override;
  end;

  TTopazXStaticAttributeObject = class(TTopazXStaticObject)
  public
    procedure Kill; override;
  end;

  TTopazXAnyVariableKind = (vkAny, vkVariable, vkConstant, vkFunction);

  { TTopazXAnyVariable }

  TTopazXAnyVariable = class(TTopazXDetailedAtom)
  protected
    FName: TTopazSourceString;
    FNameHash: UInt32;
    FKind: TTopazXAnyVariableKind;
  public
    constructor Create; override;

    function NameHash: UInt32; inline;
    function Assign(AObject: TTopazXObject): Boolean; virtual;

    function IsCollectionEnabled: Boolean; override;

    property Name: TTopazSourceString read FName;
    property Kind: TTopazXAnyVariableKind read FKind;
  end;

  { TTopazXVariable }

  TTopazXVariable = class(TTopazXAnyVariable)
  private
    FTyp: TTopazXType;
    FValue: TTopazXObject;
    FExclusive: Boolean;
    FOwned: TTopazXObject;
    FOwnedClean: Boolean;
    function GetValue: TTopazXObject;
  protected
    procedure SetValue(const AValue: TTopazXObject); virtual;
    function GetDefaultValue: TTopazXObject; virtual;
  public
    constructor Create(AName: TTopazSourceString; ATyp: TTopazXType;
      ADefaultValue: TTopazXObject = nil); reintroduce;
    destructor Destroy; override;

    function Assign(AObject: TTopazXObject): Boolean; override;
    procedure RebindValue(AObject: TTopazXObject);
    procedure ResetToDefault;
    procedure ClearValue;
    procedure ScanExtraChildren(AGC: TTopazXGarbageCollector); override;

    property Typ: TTopazXType read FTyp;
    property Value: TTopazXObject read GetValue write SetValue;
  end;

  { TTopazXConstant }

  TTopazXConstant = class(TTopazXVariable)
  private
    FInitialized: Boolean;
  public
    constructor Create(AName: TTopazSourceString; ATyp: TTopazXType;
      ADefaultValue: TTopazXObject = nil); reintroduce;

    function Assign(AObject: TTopazXObject): Boolean; override;

    property Initialized: Boolean read FInitialized;
  end;

  { TTopazXVarConstMap }

  TTopazXVarConstMap = class(specialize TTopazXIdentifiersMap<TTopazXAnyVariable>)
  private
    FVM: TTopazXVirtualMachine;
    FObject: TTopazXManagedObject;
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;
    destructor Destroy; override;

    procedure AddAnyVariable(AAnyVar: TTopazXAnyVariable);
    procedure AddVariable(AName: TTopazSourceString; ATyp: TTopazXType;
      ADefaultValue: TTopazXObject = nil); inline;
    procedure AddConstant(AName: TTopazSourceString; ATyp: TTopazXType;
      AValue: TTopazXObject); inline;
  end;

  TTopazXImportedVariables = specialize TTopazXIdentifiersMap<TTopazXAnyVariable>;
  TTopazXImportedTypes = specialize TTopazXIdentifiersMap<TTopazXType>;

  { TTopazXRegisters }
  {
    R0..Rn (n = 2^8 by default per function) - Topaz values stored in registers
    Integer values may be held unboxed until an object value is required.
    A - arguments stack (default capacity = 256)
    C - condition for checking boolean values
  }

  TTopazXRegisters = class(TTopazXManagedObject)
  public type

    { TRegisterList }

    TRegisterList = class(specialize TTopazList<TTopazXObject>);

    { TArgumentsStack }

    TArgumentsStack = class(TRegisterList)
    protected
      FRegisters: TTopazXRegisters;
      FCurrentSize, FCapacity: SizeInt;
    public
      constructor Create(AParent: TTopazXRegisters); overload;

      procedure Push(AArgument: TTopazXObject);
      procedure Release(const ASize: SizeInt; var AArgs: TTopazXObjectArray);
      function Depth: SizeInt; inline;
      function Top(AOffset: SizeInt): TTopazXObject;
      procedure Discard(ACount: SizeInt);
    end;

  private
    FC: Boolean;
    FR: TRegisterList;
    FA: TArgumentsStack;
    FUnboxedIntegerValues: array of QWord;
    FUnboxedIntegerKinds: array of TTopazObjectKind;

    function GetR(const AIndex: UInt64): TTopazXObject; inline;
    procedure SetR(const AIndex: UInt64; AValue: TTopazXObject); inline;
  public
    constructor Create; override;
    destructor Destroy; override;

    function TryGetInteger(const AIndex: UInt64; out AKind: TTopazObjectKind;
      out AValue: QWord): Boolean; inline;
    function TryGetUnboxedInteger(const AIndex: UInt64;
      out AKind: TTopazObjectKind; out AValue: QWord): Boolean; inline;
    function TryGetUnboxedBoolean(const AIndex: UInt64;
      out AValue: Boolean): Boolean; inline;
    procedure SetUnboxedInteger(const AIndex: UInt64; AKind: TTopazObjectKind;
      const AValue: QWord);
    function IsCollectionEnabled: Boolean; override;
    procedure ScanExtraChildren(AGC: TTopazXGarbageCollector); override;

    property C: Boolean read FC write FC;
    property R[const AIndex: UInt64]: TTopazXObject read GetR write SetR; default;
    property A: TArgumentsStack read FA;
  end;

  TTopazXStackFrame = class;
  TTopazXChunk = class;
  TTopazXChunkLocals = class;

  { TTopazXChunkLocal }

  TTopazXChunkLocal = record
  public
    Variable: TTopazXAnyVariable;
    Imported: Boolean;
  public
    constructor Create(AVariable: TTopazXAnyVariable; AImported: Boolean);

    procedure Clear(ALocals: TTopazXChunkLocals);
  end;

  { TTopazXChunkLocals }

  TTopazXChunkLocals = class(TTopazXManagedObject)
  public
    L: array of TTopazXChunkLocal;
    LSize: SizeInt;
    TracksLookup: Boolean;
  public
    constructor Create(AChunk: TTopazXChunk); reintroduce;
    destructor Destroy; override;

    procedure UpdateCapacity(AValue: SizeInt);

    procedure AddLocal(ALocal: TTopazXChunkLocal);
    procedure DeclareLocal(ALocal: TTopazXChunkLocal);
    function GetLocal(const AID: UInt32): TTopazXChunkLocal;
    procedure SetLocal(const AID: UInt32; AValue: TTopazXChunkLocal);

    function Find(const ANameHash: UInt32; out ALocalVar: TTopazXAnyVariable): Boolean;

    function ResultVariable: TTopazXAnyVariable;
    function VarArgsConst: TTopazXAnyVariable;
    function MapArgsConst: TTopazXAnyVariable;

    function IsCollectionEnabled: Boolean; override;

    property Local[const AID: UInt32]: TTopazXChunkLocal read GetLocal write SetLocal; default;
  end;

  TTopazXChunkState = (csInitial, csRunning, csSuspended, csFinished);

  { TTopazXChunk }

  TTopazXChunk = class(TTopazXManagedObject)
  private
    FCallerCode: TTopazXVirtualCode;
    FFrame: TTopazXStackFrame;
    FLocals: TTopazXChunkLocals;
    FRegistersOffset: SizeInt;
    FRuntimeCode: TTopazXRuntimeCode;
    FRuntimePos: TTopazSourceSize;
    FSourcePos: TTopazSourcePosition;
    FState: TTopazXChunkState;
  protected
    procedure SetCollector(AValue: TTopazXGarbageCollector); override;
  public
    constructor Create(const ARegistersOffset, ALocalsCount: SizeInt); reintroduce;
    destructor Destroy; override;

    function IsCollectionEnabled: Boolean; override;

    property State: TTopazXChunkState read FState write FState;
    property SourcePos: TTopazSourcePosition read FSourcePos write FSourcePos;
    property RuntimeCode: TTopazXRuntimeCode read FRuntimeCode write FRuntimeCode;
    property RuntimePos: TTopazSourceSize read FRuntimePos write FRuntimePos;
    property Frame: TTopazXStackFrame read FFrame write FFrame;
    property CallerCode: TTopazXVirtualCode read FCallerCode write FCallerCode;
    property RegistersOffset: SizeInt read FRegistersOffset write FRegistersOffset;
    property Locals: TTopazXChunkLocals read FLocals;
  end;

  TTopazXFunctionOverloadCompability = (focNo, focPartial, focExact);
  TTopazXFunctionOverloadCodePtr = function (AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;

  { TTopazXFunctionOverload }

  TTopazXFunctionOverload = class(TTopazXDetailedAtom)
  private
    FPrototype: TTopazFunctionPrototype;
    FInternalCode: UnicodeString;
    FHook: TTopazXObject;
    FHookBypass: Boolean;
  public
    constructor Create; override;
    destructor Destroy; override;

    function CheckCompatibilityWith(AArguments: TTopazXObjectArray;
      AStrict: Boolean = False): TTopazXFunctionOverloadCompability;

    function Clone: TTopazXFunctionOverload; virtual;

    property Prototype: TTopazFunctionPrototype read FPrototype write FPrototype;
    property InternalCode: UnicodeString read FInternalCode write FInternalCode;
    property Hook: TTopazXObject read FHook write FHook;
    property HookBypass: Boolean read FHookBypass write FHookBypass;
  end;

  { TTopazXFunctionDefaultOverload }

  TTopazXFunctionDefaultOverload = class(TTopazXFunctionOverload)
  private
    FRuntimeCode: TTopazXRuntimeCode;
    FClosureFrame: TTopazXStackFrame;
    FModuleID: UInt32;
    FSimpleState: ShortInt;
    FCPUAddress: Pointer;
    FCPUAuto: Boolean;
    FPoolState: ShortInt;
  public
    constructor Create(ACode: TTopazXRuntimeCode; AModuleID: UInt32 = 0); reintroduce;

    function IsSimpleCall(AArgCount: SizeInt): Boolean;
    function IsPoolableCall(AArgCount: SizeInt): Boolean;
    procedure InstallHook(AHook: TTopazXObject);

    function Clone: TTopazXFunctionOverload; override;
    procedure RetainClosureFrames(AHost: TTopazXObject);

    property RuntimeCode: TTopazXRuntimeCode read FRuntimeCode;
    property ClosureFrame: TTopazXStackFrame read FClosureFrame write FClosureFrame;
    property ModuleID: UInt32 read FModuleID;
  end;

  { TTopazXFunctionInbuiltOverload }

  TTopazXFunctionInbuiltOverload = class(TTopazXFunctionOverload)
  private
    FName: TTopazSourceString;
    FCodePtr: TTopazXFunctionOverloadCodePtr;
    FStrictArity: Boolean;
  public
    constructor Create(ACodePtr: TTopazXFunctionOverloadCodePtr;
      AName: TTopazSourceString = 'INBUILT FUNCTION'); reintroduce;
    constructor Create(AName: TTopazSourceString;
      ACodePtr: TTopazXFunctionOverloadCodePtr;
      AProto: TTopazFunctionPrototype);

    function Clone: TTopazXFunctionOverload; override;

    property CodePtr: TTopazXFunctionOverloadCodePtr read FCodePtr;
    property StrictArity: Boolean read FStrictArity write FStrictArity;
    property Name: TTopazSourceString read FName write FName;
  end;

  TTopazXFunctionCallbackFactoryOverload = class(TTopazXFunctionInbuiltOverload)
  private
    FReturnType: TTopazXType;
    FArgumentTypes: array of TTopazXType;
  public
    constructor Create(AReturnType: TTopazXType;
      const AArgumentTypes: array of TTopazXType);
    function Clone: TTopazXFunctionOverload; override;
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
  protected
    procedure UpdateExtHandle; virtual;
  public
    constructor Create(AFunc, ALib: TTopazSourceString; ADelayed: Boolean;
      ACC: Byte = 0); reintroduce;

    function Clone: TTopazXFunctionOverload; override;

    property FuncName: TTopazSourceString read FFuncName;
    property LibName: TTopazSourceString read FLibName;
    property Delayed: Boolean read FDelayed;
    property CallingConvention: Byte read FCallingConvention;
    property ExtHandle: Pointer read GetExtHandle;
  end;

  { TTopazXFunctionNativeOverload }

  TTopazXFunctionNativeOverload = class(TTopazXFunctionExternalOverload)
  protected
    procedure UpdateExtHandle; override;
  public
    constructor Create(AName: TTopazSourceString; AAddress: Pointer); reintroduce;

    function Clone: TTopazXFunctionOverload; override;
  end;

  TTopazXFunctionCallbackPointerOverload = class(TTopazXFunctionNativeOverload)
  private
    FCallback: TTopazXExternalCallbackContext;
  public
    constructor Create(AAddress: Pointer;
      ACallback: TTopazXExternalCallbackContext);
    function Clone: TTopazXFunctionOverload; override;

    property Callback: TTopazXExternalCallbackContext read FCallback;
  end;

  { TTopazXFunctionGeneratorOverload }

  TTopazXFunctionGeneratorOverload = class(TTopazXFunctionDefaultOverload)
  public
    function Clone: TTopazXFunctionOverload; override;
  end;

  { TTopazXFunctionOverloads }

  TTopazXFunctionOverloads = class(specialize TTopazObjectList<TTopazXFunctionOverload>)
  private
    function IsOverloadSmaller(const A, B: TTopazXFunctionOverload; const AParams: array of Pointer): Boolean;
  public
    procedure UpdateOrder;
    function Get(AHash: UInt64): TTopazXFunctionOverload; overload;
    function Get(AArguments: TTopazXObjectArray; AStrict: Boolean = False): TTopazXFunctionOverload; overload;
  end;

  { TTopazXFunction }

  TTopazXFunction = class(TTopazXAnyVariable)
  private
    FOverloads: TTopazXFunctionOverloads;
    FOverloadsObject: TTopazXObject;
  public
    constructor Create(AName: TTopazSourceString); reintroduce;
    destructor Destroy; override;

    function OverloadsObject(const AVM: TTopazXVirtualMachine): TTopazXObject;

    property Overloads: TTopazXFunctionOverloads read FOverloads;
  end;

  { TTopazXStackFrame }

  TTopazXStackFrame = class(TTopazXManagedObject)
  private
    FChunk: TTopazXChunk;
    FImportedGlobals: TTopazXImportedVariables;
    FImportedTypes: TTopazXImportedTypes;
    FIsMain: Boolean;
    FIsFunction: Boolean;
    FIsClosure: Boolean;
    FModuleID: UInt32;
    FParent: TTopazXStackFrame;
    FVM: TTopazXVirtualMachine;
    FFrameSerial: UInt32;
  public
    PooledCode: Pointer;
    BaseLocals: SizeInt;
    Captured: Boolean;
    Pinned: Boolean;
    procedure PinChain;
    constructor Create(AVM: TTopazXVirtualMachine; AParent: TTopazXStackFrame;
      AChunk: TTopazXChunk);
    constructor Create(AVM: TTopazXVirtualMachine; AParent: TTopazXStackFrame);
    destructor Destroy; override;

    procedure SetIsMain(AValue: Boolean);
    procedure Rebind(AParent: TTopazXStackFrame);
    procedure EnsureImportedGlobals;
    procedure EnsureImportedTypes;
    procedure SetCollector(AValue: TTopazXGarbageCollector); override;
    function IsCollectionEnabled: Boolean; override;

    property VM: TTopazXVirtualMachine read FVM;
    property Parent: TTopazXStackFrame read FParent;
    property Chunk: TTopazXChunk read FChunk;
    property ImportedGlobals: TTopazXImportedVariables read FImportedGlobals;
    property ImportedTypes: TTopazXImportedTypes read FImportedTypes;
    property IsMain: Boolean read FIsMain write SetIsMain;
    property IsFunction: Boolean read FIsFunction write FIsFunction;
    property IsClosure: Boolean read FIsClosure write FIsClosure;
    property ModuleID: UInt32 read FModuleID write FModuleID;
    property FrameSerial: UInt32 read FFrameSerial write FFrameSerial;
  end;

  { TTopazXStackFrames }

  TTopazXStackFrames = class(TTopazXManagedObject)
  private
    function GetFrame(const AItemID: SizeInt): TTopazXStackFrame;
    procedure SetFrame(const AItemID: SizeInt; AValue: TTopazXStackFrame);
  public
    function IsCollectionEnabled: Boolean; override;

    function Count: SizeInt; inline;

    procedure Add(AValue: TTopazXStackFrame);
    procedure Pop;

    property Frame[const AItemID: SizeInt]: TTopazXStackFrame read GetFrame write SetFrame; default;
  end;

  { TTopazXFramePool }

  TTopazXFramePool = class(TTopazXManagedObject)
  private
    FItems: array of TTopazXStackFrame;
    FCount: SizeInt;
  public
    function IsCollectionEnabled: Boolean; override;

    function Take(ACode: Pointer): TTopazXStackFrame;
    function Give(AFrame: TTopazXStackFrame): Boolean;

    property Count: SizeInt read FCount;
  end;

  { TTopazXModule }

  TTopazXModule = class
  private
    FAliasHash: UInt32;
    FMainFrame: TTopazXStackFrame;
    FID: SizeInt;
    FLocation: TTopazSourceString;
    FModuleObject: TTopazXObject;
    FGlobals: TTopazXVarConstMap;
    FImportedGlobals: TTopazXImportedVariables;
    FImportedTypes: TTopazXImportedTypes;
    FTypes: TTopazXTypes;
    FVM: TTopazXVirtualMachine;
  public
    constructor Create(AVM: TTopazXVirtualMachine; ALocation, AAliasName: TTopazSourceString);
    destructor Destroy; override;

    procedure AddType(AType: TTopazXType);
    procedure AddVariable(AVariable: TTopazXAnyVariable);

    procedure BeforeDestruction; override;

    property ID: SizeInt read FID;
    property VM: TTopazXVirtualMachine read FVM;
    property MainFrame: TTopazXStackFrame read FMainFrame;
    property Location: TTopazSourceString read FLocation;
    property AliasHash: UInt32 read FAliasHash;
    property Types: TTopazXTypes read FTypes;
    property Globals: TTopazXVarConstMap read FGlobals;
    property ImportedGlobals: TTopazXImportedVariables read FImportedGlobals;
    property ImportedTypes: TTopazXImportedTypes read FImportedTypes;
    property ModuleObject: TTopazXObject read FModuleObject;
  end;

  { TTopazXModules }

  TTopazXModules = class(specialize TTopazXClassIdentifiersMap<TTopazXModule>)
  public
    procedure BeforeDestruction; override;
  end;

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

  { TTopazXNamespaces }

  TTopazXNamespaces = class(specialize TTopazXClassIdentifiersMap<TTopazXNamespace>)
  public
    function EnsureNamespace(AVM: TTopazXVirtualMachine;
      ANamespace: array of UnicodeString; AID: SizeInt = 0;
      ACurrentNamespace: UnicodeString = ''): TTopazXNamespace;
  end;

  { TTopazXVirtualMachineRunState }

  TTopazXVirtualMachineRunState = record
  public
    FileName: TTopazSourceString;
    SourceCode: TTopazSourceString;
    Code: TTopazXRuntimeCode;
    Emmiter: TObject;
    Position: SizeInt;
    Registers: TTopazXRegisters;
    CurrentModule: UInt32;
    LoadedModules: array of UInt32;
    StackFrames: TTopazXStackFrames;
    FramePool: TTopazXFramePool;
    CurentStackFrame: SizeInt;
    GeneratorStackFrame: SizeInt;
    CSDepth: SizeInt;
    GC: TTopazXGarbageCollector;
    IsAsync: Boolean;
    AsyncTask: TTopazAsyncTask;
    IsGenerator: Boolean;
    GeneratorYielded: Boolean;
    GeneratorFinished: Boolean;
    GeneratorValue: TTopazXObject;
    ExceptionObject: TTopazXObject;
    ExceptionPending: Boolean;
    PendingExceptionObject: TTopazXObject;
    PendingException: Boolean;
    ControlTransferred: Boolean;
    Tries: array of record
      StackFrame: SizeInt;
      FinJmp, ExJmp, EndJmp: SizeInt;
      Handling: Boolean;
      Code: TTopazXRuntimeCode;
    end;
  public
    constructor Create(AFileName, ASourceCode: TTopazSourceString;
      ACode: TTopazXRuntimeCode; AEmitter: TObject;
      AGC: TTopazXGarbageCollector);

    procedure Finalize;

    function ActiveStackFrame: TTopazXStackFrame; inline;
  end;

  { TTopazXGeneratorState }

  TTopazXGeneratorState = class(TTopazXManagedObject)
  private
    FRunState: TTopazXVirtualMachineRunState;
    FInitialized: Boolean;
    FNative: Pointer;
    FNativeBuffer: PInt64;
    FNativeCount: Int64;
    FNativeKind: TTopazObjectKind;
  public
    procedure UseNative(AAddress: Pointer; AKind: TTopazObjectKind;
      const AParams: array of Int64);
    constructor Create; override;
    destructor Destroy; override;
    function IsCollectionEnabled: Boolean; override;
    procedure BeginSlice;
    procedure EndSlice;

    procedure Initialize(AFileName, ASource: TTopazSourceString;
      ACode: TTopazXRuntimeCode; AEmitter: TObject;
      AGC: TTopazXGarbageCollector; ACurrentModule: UInt32;
      AStackFrames: TTopazXStackFrames; AFrame: TTopazXStackFrame);

    function RunStatePointer: Pointer; inline;

    property RunState: TTopazXVirtualMachineRunState read FRunState write FRunState;
  end;

  PTopazXVirtualMachineRunState = ^TTopazXVirtualMachineRunState;

  TTopazXExternalCallbackFrame = packed record
    IntegerRegisters: array[0..7] of QWord;
    FloatRegisters: array[0..7] of QWord;
  end;
  PTopazXExternalCallbackFrame = ^TTopazXExternalCallbackFrame;

  TTopazXExternalCallbackVariable = class(TTopazXVariable)
  private
    FAddress: Pointer;
  protected
    procedure SetValue(const AValue: TTopazXObject); override;
  public
    constructor Create(AAddress: Pointer; ATyp: TTopazXType;
      ADefaultValue: TTopazXObject);
    procedure Detach;
  end;

  TTopazXCallbackHolder = class(TTopazXCollectableObject)
  private
    FContext: TTopazXExternalCallbackContext;
  public
    destructor Destroy; override;
  end;

  TTopazXExternalCallbackContext = class
  private
    FVM: TTopazXVirtualMachine;
    FCallback: TTopazXObject;
    FCallbackOverload: TTopazXFunctionOverload;
    FEventType: TTopazXTypeEvent;
    FReturnType: TTopazXType;
    FArgumentTypes: array of TTopazXType;
    FArgumentRefs: array of Boolean;
    FModuleID: UInt32;
    FFileName, FSourceCode: TTopazSourceString;
    FAddress: Pointer;
    FError: UnicodeString;
    FErrorLock: TCriticalSection;
    FHolder: TTopazXCallbackHolder;
    FPins: SizeInt;
    FOverloads: TTopazXFunctionOverloads;
  public
    constructor Create(AVM: TTopazXVirtualMachine; AEvent: TTopazXObject;
      AReturnType: TTopazXType;
      const AArgumentTypes: array of TTopazXType;
      AModuleID: UInt32; const AFileName, ASourceCode: TTopazSourceString);
    destructor Destroy; override;

    function Invoke(AFrame: Pointer): PtrUInt;
    procedure RecordError(const AMessage: UnicodeString);
    procedure ClearError;
    function GetError: UnicodeString;
    procedure HolderCollected;
    function Pin: Boolean;
    procedure Unpin;

    property Address: Pointer read FAddress;
  end;

  { TTopazXHostCallback }

  TTopazXHostCallback = class
  private
    FVM: TTopazXVirtualMachine;
    FRoots: TTopazXCollectableObject;
    FFunction: TTopazXObject;
    FSender: TTopazXObject;
    FSelf: TTopazXObject;
    FModuleID: UInt32;
    FFileName, FSourceCode: TTopazSourceString;
  public
    ReturnNumber: Double;
    HasReturnNumber: Boolean;
    HasReturnBoolean: Boolean;

    procedure DetachVM;
    constructor Create(AVM: TTopazXVirtualMachine; AFunction, ASender: TTopazXObject);
    destructor Destroy; override;

    function Call(const AArgs: array of TTopazXObject; out AHandled: Boolean): Boolean;

    property VM: TTopazXVirtualMachine read FVM;
    property Sender: TTopazXObject read FSender;
    property SelfObject: TTopazXObject read FSelf write FSelf;
  end;

  TTopazXVirtualMachineVerbosity = (vmvSilent, vmvModerate, vmvLoud);

  TTopazXVirtualMachineWarning = procedure(AKind: TTopazWarningCode;
    AFileName, AMsg: UnicodeString; APos: TTopazSourcePosition);
  TTopazXVirtualMachineByteCodeEmitted = procedure(AByteCode: TTopazXRuntimeCode;
    var ARun: Boolean);
  TTopazXVirtualMachineBreakpoint = procedure(AState: PTopazXVirtualMachineRunState);

  { TTopazXVirtualMachine }

  TTopazXVirtualMachine = class(TTopazVirtualMachineBase)
  private
    FShuttingDown: Boolean;
    FRunningDestructors: Boolean;

    FGC: TTopazXGarbageCollector;
    FGlobalTypes: TTopazXTypes;
    FBasicTypes: array[TTopazObjectKind] of TTopazXType;
    FGlobalVarConst: TTopazXVarConstMap;
    FRuntimeExceptionType: TTopazXTypeComponent;
    FLastError: TTopazExceptionInfo;
    FModules: TTopazXModules;
    FNamespaces: TTopazXNamespaces;
    FOnBreakpoint: TTopazXVirtualMachineBreakpoint;
    FOnByteCodeEmitted: TTopazXVirtualMachineByteCodeEmitted;
    FOnWarning: TTopazXVirtualMachineWarning;
    FPackages: TTopazInternalPackageManager;
    FExternalLibrariesRegistered: Boolean;
    FPreprocessor: TTopazSourceLexerData;
    FEmitter: TObject;
    FCS, FICS: TCriticalSection;
    FVerbosity: TTopazXVirtualMachineVerbosity;
    FMainThreadRunState: PTopazXVirtualMachineRunState;
    FFastCalls: Boolean;
    FPoolVerify: Boolean;
    FSmallInts: array[0..1279] of TTopazXObject;
    FSmallIntHolder: TTopazXCollectableObject;
    FPoolGives: SizeInt;
    FAsyncPool: TTopazAsyncPool;
    FAsyncCallCount: UInt64;
    FCallbackContexts: array of TTopazXExternalCallbackContext;
    FCallbackFactories: array of TTopazXFunctionOverloads;
    FCallbackObjects: array of TTopazXStaticObject;
    FDeadCallbacks: array of TTopazXExternalCallbackContext;
    FAsyncConsoleReadHandler: TTopazConsoleReadCharEvent;
    FAsyncConsoleWriteHandler, FAsyncConsoleErrorHandler: TTopazConsoleWriteEvent;
    FExecutionControlLock: TCriticalSection;
    FExecutionControlEvent: TEvent;
    FExecutionPaused, FExecutionStopped: Boolean;

    function FindCallback(AAddress: Pointer; out AIndex: SizeInt): Boolean;
    procedure AddCallback(ACallback: TTopazXExternalCallbackContext);
    procedure ReclaimCallbacks;
    procedure KeepCallback(ACallback: TTopazXExternalCallbackContext);
    procedure KeepCallbackAt(AData: Pointer; ASize: SizeInt);
    procedure KeepReferencedCallbacks(AObject: TTopazXManagedObject);
    procedure SetOptimizationLevel(AValue: TTopazOptimizationLevel);
    procedure CheckExecutionControl;
    procedure CheckGarbageCollection;
    procedure EnterInstructionLock;
    procedure LeaveInstructionLock;
    function SuspendInstructionLock: SizeInt;
    procedure ResumeInstructionLock(ALockDepth: SizeInt);
  protected
    procedure InternalUpdatePosition(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure InternalRaiseTopazException(var AState: TTopazXVirtualMachineRunState;
      const ACode: TTopazRuntimeErrorCode; ACodeParams: array of Variant); virtual;
    procedure InternalRaiseAsyncTaskCancelled;
    procedure InternalRaiseTopazCatchableException(var AState: TTopazXVirtualMachineRunState;
      const AObject: TTopazXObject);
    procedure SetPendingException(var AState: TTopazXVirtualMachineRunState;
      AObject: TTopazXObject);
    procedure ClearPendingException(var AState: TTopazXVirtualMachineRunState);
    function CreateRuntimeExceptionObject(const AMessage: TTopazSourceString): TTopazXObject;
    function GetExceptionMessage(AObject: TTopazXObject): TTopazSourceString;
    procedure SetRunStateException(var AState: TTopazXVirtualMachineRunState;
      AObject: TTopazXObject);
    function DispatchException(var AState: TTopazXVirtualMachineRunState;
      AObject: TTopazXObject): Boolean;
    function HandleRuntimeException(var AState: TTopazXVirtualMachineRunState;
      E: Exception): Boolean;
    function InternalGetVarConst(var AState: TTopazXVirtualMachineRunState;
      AID: UInt32; ARaise: Boolean = True): TTopazXAnyVariable;
    function InternalGetLocal(var AState: TTopazXVirtualMachineRunState;
      AID: UInt32): TTopazXAnyVariable;
    function InternalGetXType(var AState: TTopazXVirtualMachineRunState;
      AID: UInt32): TTopazXType;
    function InternalGetXTypeObject(var AState: TTopazXVirtualMachineRunState;
      AID: UInt32): TTopazXObject;
    function InternalGetXObject(var AState: TTopazXVirtualMachineRunState;
      AID: UInt32; AMode: TTopazXVirtualInstructionMode;
      AShare: Boolean = True): TTopazXObject;
    function TryReadFastOperand(var AState: TTopazXVirtualMachineRunState;
      AID: UInt32; AMode: TTopazXVirtualInstructionMode;
      out AKind: TTopazObjectKind; out AValue: QWord): Boolean;
    function TryFastStringAppend(var AState: TTopazXVirtualMachineRunState;
      const ACode: TTopazXVirtualCode): Boolean;
    procedure RecycleFrame(var AState: TTopazXVirtualMachineRunState;
      AFrame: TTopazXStackFrame);
    function FastLocalVariable(var AState: TTopazXVirtualMachineRunState;
      AID: UInt32): TTopazXAnyVariable; inline;
    function TryFusedStoreArith(var AState: TTopazXVirtualMachineRunState;
      APosition: SizeInt): Boolean;
    function TryFusedArrayAdd(var AState: TTopazXVirtualMachineRunState;
      APosition: SizeInt): Boolean;
    function TryFusedIndexGet(var AState: TTopazXVirtualMachineRunState;
      APosition: SizeInt): Boolean;
    function SmallIntObject(AValue: LongInt): TTopazXObject;
    function StoreFastResult(var AState: TTopazXVirtualMachineRunState;
      const ACode: TTopazXVirtualCode; AKind: TTopazObjectKind;
      ABits: QWord): Boolean;
    function TryFastStringOperation(var AState: TTopazXVirtualMachineRunState;
      const ACode: TTopazXVirtualCode): Boolean;
    function TryFastArith(var AState: TTopazXVirtualMachineRunState;
      const ACode: TTopazXVirtualCode): Boolean;
    function TryStoreUnboxedToVariable(var AState: TTopazXVirtualMachineRunState;
      ADestID: UInt32; AMode: TTopazXVirtualInstructionMode;
      AKind: TTopazObjectKind; AValue: QWord): Boolean;
    procedure InternalSetXObject(var AState: TTopazXVirtualMachineRunState;
      ADestID: UInt32; AMode: TTopazXVirtualInstructionMode;
      AValue: TTopazXObject);
    procedure InternalStoreXObjectAsArgument(var AState: TTopazXVirtualMachineRunState;
      AStore: Boolean; AObject: TTopazXObject);
    procedure InternalFindFunction(var AState: TTopazXVirtualMachineRunState;
      AID: UInt32; constref AArgs: TTopazXObjectArray;
      out AFuncOverload: TTopazXFunctionOverload);
    procedure InternalInvokeAsyncFunction(const ATask: TTopazAsyncTask;
      out AResult: TObject); virtual;
    procedure InternalCleanupAsyncFunction(const ATask: TTopazAsyncTask);
    function InternalCallOverload(var AState: TTopazXVirtualMachineRunState;
      AOverload: TTopazXFunctionOverload; AArgs: TTopazXObjectArray;
      AWaitForResult: Boolean = True;
      AStoreAsArgument: Boolean = True): TTopazXObject;

    procedure PerformNOP(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformPOS(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformDOC(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformSTORE(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformMOV(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformTEST(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformTESTNIL(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformTESTSHORTCIRCUIT(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformVARCONST(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformAUTOVARCONST(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformOPU(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformOPBIN(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformNILC(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformREF(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformMEMB(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformSELFMEMB(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformVIAMEMB(var AState: TTopazXVirtualMachineRunState); virtual;
    function TryFastSetIndex(var AState: TTopazXVirtualMachineRunState;
      ABase: TTopazXObject): Boolean;
    procedure PerformSETIDX(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformSETMEMB(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformNEWARRAY(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformNEWMAP(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformNEWMAPARGS(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformNEWEVENT(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformEVENTIMPL(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformUSE(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformLENGTH(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformITERATORLENGTH(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformCOLLECTIONGET(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformITERATORNEXT(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure RunGeneratorSlice(var AState: TTopazXVirtualMachineRunState);
    procedure PrepareNativeGenerator(AGenerator: TTopazXGeneratorState;
      AOverload: TTopazXFunctionOverload; const AArgs: TTopazXObjectArray);
    function TryNativeGeneratorNext(var AState: TTopazXVirtualMachineRunState;
      AGenerator: TTopazXGeneratorState): Boolean;
    function ScopeKey(var AState: TTopazXVirtualMachineRunState): Pointer; inline;
    procedure RecycleScope(var AState: TTopazXVirtualMachineRunState;
      AFrame: TTopazXStackFrame);
    procedure PerformPUSHSF(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformPOPSF(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformDROPSF(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformCSE(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformCSL(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformJUMP(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformJUMPF(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformJUMPT(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformJUMPNIL(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure UnwindFunctionScopes(var AState: TTopazXVirtualMachineRunState);
    procedure PerformSTOP(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformEXIT(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformRETURN(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformYIELD(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformTRYENTER(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformTRYLEAVE(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformCATCHTEST(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformCATCH(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformRETHROW(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformRAISE(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformCALL(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformLOOPNATIVE(var AState: TTopazXVirtualMachineRunState); virtual;
    function TryDirectNativeCall(var AState: TTopazXVirtualMachineRunState;
      AOverload: TTopazXFunctionOverload; const AArgs: TTopazXObjectArray): Boolean;
    procedure PerformFUNCDECL(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformFUNCIMPL(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformFUNCADDR(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformFUNCEXT(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformFUNCHINT(var AState: TTopazXVirtualMachineRunState); virtual;
    procedure PerformFUNCATTR(var AState: TTopazXVirtualMachineRunState); virtual;
  public type
    TTopazXVirtualMachineInstructionMethod = procedure(var AState: TTopazXVirtualMachineRunState) of object;
  protected
    InstructionMethods: array[TTopazXVirtualInstruction] of TTopazXVirtualMachineInstructionMethod;
  protected
    procedure InitInstructionMethods; virtual;
    procedure InitSystem; //inline;
    procedure InitCoreModules; //inline;
    procedure InitGlobals; //inline;
    procedure InitLiterals; //inline;

    procedure RunCode(ACode: TTopazXRuntimeCode; const AFileName, ASource: TTopazSourceString;
      AEmitter: TObject; AIsMain: Boolean = False; ASF: TTopazXStackFrame = nil;
      AIsAsync: Boolean = False; AAsyncTask: TTopazAsyncTask = nil;
      AModuleID: UInt32 = 0);
    procedure RunChunk(const AChunk: TTopazXRuntimeChunk; ASelf: TTopazXObject = nil);
    procedure ReportHints(ATypes: TTopazHintDirectiveKinds; AElement, AFileName: TTopazSourceString;
      constref AMsgs: TTopazHintDirectives; APos: TTopazSourcePosition);
    procedure ReportHint(AType: TTopazHintDirectiveKind;
      AElement, AFileName, AMsg: TTopazSourceString; APos: TTopazSourcePosition);
    procedure LoadModule(ANamespace: array of UnicodeString; AFile, ASrc: UnicodeString);
    procedure DestructLiveRecords;
    function NeedsDestructor(AObject: TTopazXManagedObject): Boolean;
    procedure RunDestructor(AObject: TTopazXObject);
  public
    constructor Create; override;
    destructor Destroy; override;

    function BeginBlocking: SizeInt;
    procedure EndBlocking(ADepth: SizeInt);
    function Run(const AFileName, ACode: TTopazSourceString): Boolean;
    function RunFromFile(const AFileName: TTopazSourceString): Boolean;

    procedure AddGlobalType(AType: TTopazXType);
    procedure AddGlobalVariable(AVarConst: TTopazXAnyVariable);
    function AddEnumType(AName: UnicodeString; const ANames: array of UnicodeString;
      const AValues: array of Int64; AModuleID: UInt32 = 0): Boolean; override;
    function AddAliasType(AName: UnicodeString; ATypeID: UInt32;
      AModuleID: UInt32 = 0): Boolean; override;
    function AddArrayType(AName: UnicodeString; ATypeID: UInt32;
      AModuleID: UInt32 = 0): Boolean; override;
    function AddArrayTypeOf(AElement: TTopazXType; const AName: UnicodeString;
      AModuleID: UInt32): Boolean;
    function RangeNameFree(const AName: UnicodeString; AModuleID: UInt32): Boolean;
    procedure RegisterRangeType(AType: TTopazXType; const AName: UnicodeString;
      AModuleID: UInt32);
    function AddIntegerRange(AName: UnicodeString; AFrom, ATo: Int64;
      AModuleID: UInt32 = 0): Boolean; override;
    function AddFloatRange(AName: UnicodeString; AFrom, ATo: Double;
      AModuleID: UInt32 = 0): Boolean; override;
    function AddCharRange(AName: UnicodeString; AFrom, ATo: WideChar;
      AModuleID: UInt32 = 0): Boolean; override;
    function AddStringRange(AName: UnicodeString; const AFrom, ATo: UnicodeString;
      AModuleID: UInt32 = 0): Boolean; override;
    function AddMapType(AName: UnicodeString; AKeysID, AValuesID: UInt32;
      AModuleID: UInt32 = 0): Boolean; override;
    function AddTaskType(AName: UnicodeString; ATypeID: UInt32;
      AModuleID: UInt32 = 0): Boolean; override;
    function AddRecordType(AName: UnicodeString; AUnion: Boolean; AFields: array of
      Pointer; AInit, AFinal: TTopazVirtualByteCode; AModuleID: UInt32 = 0):
      Boolean; override;
    function AddEventType(AName: UnicodeString;
      AProto: TTopazFunctionPrototype; AModuleID: UInt32 = 0): Boolean;
      override;

    function HasGlobalType(AID: UInt32): Boolean; override;
    function HasType(AModuleID, ATypeID: UInt32): Boolean; override;
    function GetGlobalType(AID: UInt32): Pointer; override;
    function GetType(AModuleID, AID: UInt32): Pointer; override;
    function GetTypeKind(APtr: Pointer): Byte; override;
    function GetTypeSize(APtr: Pointer): SizeInt; override;
    function GetLiteralEx(AValue: Pointer): Pointer; override;
    function GetPreprocessorEx: Pointer; override;
    function GetObjectDataPtr(AObject: Pointer): Pointer; override;
    function GetObjectKind(AObject: Pointer): Byte; override;
    function IsTypeDeclarable(AType: TObject): Boolean; override;

    function CreateObjectUnicode(AText: UnicodeString): Pointer; override;
    function CreateObjectChar(AChar: Char): Pointer; override;
    function CreateObjectWideChar(AChar: WideChar): Pointer; override;
    function CreateObjectInteger(ANumber: LongInt): Pointer; override;
    function CreateObjectLongInteger(ANumber: Int64): Pointer; override;
    function CreateObjectTinyNatural(ANumber: Byte): Pointer; override;
    function CreateObjectLongNatural(ANumber: QWord): Pointer; override;
    function CreateObjectFloat(ANumber: Double): Pointer; override;
    function CreateObjectBoolean(AValue: Boolean): Pointer; override;
    function CreateObjectDouble(AValue: Double): Pointer; override;
    function CreateRecordField(AName: UnicodeString; AType: Pointer; ASize:
      SizeInt): Pointer; override; overload;
    function CreateRecordField(AName: UnicodeString; ASubFields: array of
      Pointer): Pointer; override; overload;
    function CreateRecordField(AName: UnicodeString; ASubFields: array of
      Pointer; AIsUnion: Boolean): Pointer; override; overload;

    procedure HandleBreakpoint(AState: Pointer); override;
    procedure StartDebugging(AState: PTopazXVirtualMachineRunState);

    procedure PauseExecution;
    procedure ResumeExecution;
    procedure StopExecution;
    function BasicTypeByKind(AKind: TTopazObjectKind): TTopazXType; inline;
    function InitializeAttribute(AObject, ATemplate: TTopazXObject): Boolean;
    function CallAccessor(AOverload: TTopazXFunctionOverload; AArgs: TTopazXObjectArray): TTopazXObject;
    function TryCallCallback(AOverload: TTopazXFunctionOverload;
      AArgs: TTopazXObjectArray; out AResult: TTopazXObject): Boolean;
    procedure CheckNativeExecution;
    function NativeExecutionActive: Boolean;
    procedure SendWarning(AKind: TTopazWarningCode; AFileName, AMsg: UnicodeString;
      APos: TTopazSourcePosition);
    function IsAsyncCodeRunning: Boolean; inline;

    function ImportPackage(AName, APath: UnicodeString): Boolean; override;
    function ImportModuleFromPackage(ANamespace: array of UnicodeString): Boolean; override;
    function ImportModuleFromFile(ANamespace: array of UnicodeString;
      APath: UnicodeString; AModuleID: UInt32 = 0): Boolean; override;
    function ImportModuleNames(ANamespace: array of UnicodeString;
      ANames, AAliases: array of UInt32; AImportScope, AEmitter: TObject;
      AImportAll: Boolean): Boolean; override;

    property GlobalVarConst: TTopazXVarConstMap read FGlobalVarConst;
    property GlobalTypes: TTopazXTypes read FGlobalTypes;
    procedure CollectWhenIdle;
    procedure RunPendingDestructors;

    property Modules: TTopazXModules read FModules;
    property Namespaces: TTopazXNamespaces read FNamespaces;
    property Preprocessor: TTopazSourceLexerData read FPreprocessor;
    property LastError: TTopazExceptionInfo read FLastError;
    property Verbosity: TTopazXVirtualMachineVerbosity read FVerbosity write FVerbosity;
    property Packages: TTopazInternalPackageManager read FPackages;
    property GC: TTopazXGarbageCollector read FGC;
    property OptimizationLevel: TTopazOptimizationLevel read FOptimizationLevel write SetOptimizationLevel;
    property FastCalls: Boolean read FFastCalls write FFastCalls;
    property PoolVerify: Boolean read FPoolVerify write FPoolVerify;

    property OnWarning: TTopazXVirtualMachineWarning read FOnWarning write FOnWarning;
    property OnByteCodeEmitted: TTopazXVirtualMachineByteCodeEmitted read FOnByteCodeEmitted write FOnByteCodeEmitted;
    property OnBreakpoint: TTopazXVirtualMachineBreakpoint read FOnBreakpoint write FOnBreakpoint;
  end;

  { TTopazXVirtualMachineDebugState }

  TTopazXVirtualMachineDebugState = class
  private
    FVM: TTopazXVirtualMachine;
    FState: PTopazXVirtualMachineRunState;
  public
    constructor Create(AVM: TTopazXVirtualMachine;
      AState: PTopazXVirtualMachineRunState);

    procedure ExecuteDebugger;
  end;

const
  E_INVALIDARG = HRESULT($80070057);

var
  TopazVMShutdown: procedure(AVM: TObject) = nil;

implementation

uses Topaz.ByteCode.Natives, Topaz.ByteCode.Emitter,
  Topaz.ByteCode.Operators, Topaz.Externals.Libraries, Topaz.Externals.Calls,
  Topaz.UI, Topaz.JIT;


type
  PTopazXInstructionLockState = ^TTopazXInstructionLockState;
  TTopazXInstructionLockState = record
    VM: TTopazXVirtualMachine;
    Depth: SizeInt;
    Next: PTopazXInstructionLockState;
  end;

  TTopazXLookupCacheEntry = record
    VM: Pointer;
    Frame: Pointer;
    ID: UInt32;
    Module: UInt32;
    Version: UInt32;
    Serial: UInt32;
    Extra: SizeInt;
    Value: TObject;
  end;

const
  LOOKUP_CACHE_SIZE = 256;
  CALL_SITE_CACHE_SIZE = 1024;
  CALL_SITE_MAX_ARGS = 4;
  FRAME_POOL_CAPACITY = 64;
  SMALL_INT_MIN = -256;
  SMALL_INT_MAX = 1023;
  SMALL_INT_COUNT = SMALL_INT_MAX - SMALL_INT_MIN + 1;
  FRAME_POOL_SCAN = 4;

type
  TTopazXCallSiteEntry = record
    VM: Pointer;
    CodeBase: Pointer;
    Position: SizeInt;
    Module: UInt32;
    FrameModule: UInt32;
    Version: UInt32;
    ArgCount: SizeInt;
    Overload: TTopazXFunctionOverload;
    CallCode: TTopazXVirtualCode;
    ArgTypes: array[0..CALL_SITE_MAX_ARGS - 1] of Pointer;
  end;

var
  DefaultAutoType: TTopazXType = nil;
  ExternalCallbackJITLock: TCriticalSection = nil;
  TopazXHashWait, TopazXHashCancel, TopazXHashStatus, TopazXHashIsDone,
    TopazXHashError, TopazXHashErrorCode, TopazXHashResult, TopazXHashSystem,
    TopazXHashMessage, TopazXHashException, TopazXHashLength,
    TopazXHashCount, TopazXHashResize, TopazXHashFill, TopazXHashGet,
    TopazXHashClear, TopazXHashAdd, TopazXHashInsert, TopazXHashRemove,
    TopazXHashDelete, TopazXHashSize, TopazXHashSelf: UInt32;

threadvar
    TopazInbuiltRunState: PTopazXVirtualMachineRunState;
    TopazInbuiltOverload: TTopazXFunctionInbuiltOverload;
    TopazInstructionLockStates: PTopazXInstructionLockState;
    VarLookupCache, TypeLookupCache:
      array[0..LOOKUP_CACHE_SIZE - 1] of TTopazXLookupCacheEntry;
    CallSiteCache: array[0..CALL_SITE_CACHE_SIZE - 1] of TTopazXCallSiteEntry;

procedure RemoveInstructionLockState(AVM: TTopazXVirtualMachine);
var
  State, Previous: PTopazXInstructionLockState;
begin
  Previous := nil;
  State := TopazInstructionLockStates;
  while Assigned(State) do begin
    if State^.VM = AVM then begin
      if State^.Depth <> 0 then
        raise Exception.Create(TopazMessage(tmCannotRemoveAnActiveVMInstructionLock));
      if Assigned(Previous) then
        Previous^.Next := State^.Next
      else
        TopazInstructionLockStates := State^.Next;
      Dispose(State);
      exit;
    end;
    Previous := State;
    State := State^.Next;
  end;
end;

function CreateExternalCallback(AVM: TTopazVirtualMachineBase;
    AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean; forward;
function CreateExternalCallbackType(AVM: TTopazVirtualMachineBase;
    AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean; forward;

function AddRefProc(this: Pointer): LongInt; {$IFNDEF WINDOWS}cdecl{$ELSE}stdcall{$ENDIF};
var
  xobj: TTopazXObject absolute this;
begin
  if not Assigned(this) or (xobj.CoreObjectKind <> okInstance) then
    exit;

  //PTopazInstance(xobj.Data)^.Connect;
  //Result := PTopazInstance(xobj.Data)^.Connections;
end;

function ReleaseProc(this: Pointer): LongInt; {$IFNDEF WINDOWS}cdecl{$ELSE}stdcall{$ENDIF};
var
  xobj: TTopazXObject absolute this;
begin
  if not Assigned(this) or (xobj.CoreObjectKind <> okInstance) then
    exit;

  //if PTopazInstance(xobj.Data)^.Connections < 2 then
  //  exit;
  //
  //PTopazInstance(xobj.Data)^.Disconnect;
  //Result := PTopazInstance(xobj.Data)^.Connections;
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
  if not FBorrowedAttributes then
    for i := Low(FAttributes) to High(FAttributes) do
      FAttributes[i].Free;

  inherited Destroy;
end;

procedure TTopazXDetailedAtom.BorrowAttributesFrom(ASource: TTopazXDetailedAtom);
begin
  FAttributes := Copy(ASource.FAttributes);
  FBorrowedAttributes := True;
end;

procedure TTopazXDetailedAtom.AddAttribute(AAttributeObject: TTopazXObject);
begin
  if not Assigned(AAttributeObject) then exit;

  SetLength(FAttributes, Length(FAttributes) + 1);
  FAttributes[High(FAttributes)] := AAttributeObject;
end;

procedure TTopazXDetailedAtom.SetHint(AKind: TTopazHintDirectiveKind;
  const AMessage: TTopazSourceString);
begin
  Include(FHintDirectivesKinds, AKind);
  FHintDirectives[AKind] := AMessage;
end;

procedure TTopazXDetailedAtom.CopyHintsTo(ATarget: TTopazXDetailedAtom);
var
  I: SizeInt;
begin
  ATarget.FHintDirectivesKinds := FHintDirectivesKinds;
  ATarget.FHintDirectives := FHintDirectives;
  for I := Low(FAttributes) to High(FAttributes) do
    ATarget.AddAttribute(TTopazXTypeAttribute(FAttributes[I].Typ).CloneAttribute(
      FAttributes[I]));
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

{ TTopazHashMapSourceTokenKindFunction }

class function TTopazHashMapSourceTokenKindFunction.Hash(
  AValue: TTopazSourceTokenKind): UInt32;
begin
  Result := TTopazHashMapUInt32Function.Hash(Ord(AValue));
end;

{ TTopazXType }

procedure TTopazXType.MemberFree(var AElement: TTopazXObject);
begin
  if Assigned(AElement) then
    AElement.Free;
end;

function TTopazXType.GetTypeObject: TTopazXObject;

  procedure InitTypeObject;
  begin
    FTypeObject := TTopazXStaticObject.Create(FVM.BasicTypeByKind(okType));
    FTypeObject.FData := Self;
  end;

begin
  if not Assigned(FTypeObject) then
    InitTypeObject;

  Result := FTypeObject;
end;

constructor TTopazXType.Create;
begin
  inherited Create;

  FKind := okNone;
  FVM := nil;
  FCustomName := '';
  FDefaultValue := nil;
  FTypeObject := nil;
  FMembers := TTopazXTypeMembers.Create(@MemberFree);
  FExtensions := TTopazXTypeExtensions.Create;
  FOperators := TTopazXTypeOperators.Create;
end;

procedure TTopazXType.OwnExtension(AObject: TTopazXManagedObject);
begin
  SetLength(FOwnedExtensions, Length(FOwnedExtensions) + 1);
  FOwnedExtensions[High(FOwnedExtensions)] := AObject;
end;

destructor TTopazXType.Destroy;
var
  I: SizeInt;
begin
  if Assigned(FDefaultValue) and not FDefaultValue.IsCollectionEnabled then
    FDefaultValue.Free;

  if Assigned(FTypeObject) then begin
    FTypeObject.FData := nil;
    FTypeObject.FTyp := nil;
    FTypeObject.Free;
  end;

  FMembers.Free;
  for I := 0 to High(FOwnedExtensions) do begin
    TTopazXStaticObject(FOwnedExtensions[I]).FData := nil;
    TTopazXStaticObject(FOwnedExtensions[I]).FTyp := nil;
  end;
  FExtensions.Free;
  FOperators.Free;

  inherited Destroy;
end;

procedure TTopazXType.Setup;
begin
  //
end;

function TTopazXType.DefaultValue: TTopazXObject;
begin
  // todo fix and optimize later
  if not Assigned(FDefaultValue) then
    FDefaultValue := TTopazXStaticObject.Create(Self, False);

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
  AFree := False;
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

function TTopazXType.GetMember(ABase: TTopazXObject; const ANameHash: UInt32;
  AState: Pointer): TTopazXObject;
begin
  Result := nil;
  FMembers.FindOnly(ANameHash, Result);
end;

function TTopazXType.GetSelfMember(ABase: TTopazXObject;
  const ANameHash: UInt32; AState: Pointer): TTopazXObject;
begin
  Result := GetMember(ABase, ANameHash, AState);
end;

function TTopazXType.GetPropertyIndexer(ABase: TTopazXObject; AGetter: Boolean)
  : TTopazXFunctionOverload;
begin
  Result := nil;
end;

function TTopazXType.SetMember(ABase: TTopazXObject; const ANameHash: UInt32;
  AValue: TTopazXObject; AState: Pointer): Boolean;
begin
  Result := False;
end;

function TTopazXType.WithoutRef(AObject: TTopazXObject): TTopazXType;
begin
  Result := AObject.Typ;
end;

function TTopazXType.WithoutAlias: TTopazXType;
begin
  Result := Self;
end;

function TTopazXType.IsDeclarable: Boolean;
begin
  Result := True;
end;

function TTopazXType.IsArgumentStoreable: Boolean;
begin
  Result := True;
end;

function TTopazXType.FindOperatorOverload(AOperator: TTopazSourceTokenKind;
  AArgs: TTopazXObjectArray): TTopazXFunctionOverload;
var
  OvList: TTopazXFunctionOverloads = nil;
  LeftType, RightType: TTopazXType;
  Cacheable: Boolean;
  Entry: ^TTopazXOperatorCacheEntry;
begin
  Result := nil;
  if not FOperators.FindOnly(AOperator, OvList) then
    exit;

  Cacheable := Length(AArgs) = 2;
  if Cacheable then begin
    LeftType := AArgs[0].Typ;
    RightType := AArgs[1].Typ;
    Cacheable := (LeftType.WithoutRef(AArgs[0]) = LeftType) and
      (RightType.WithoutRef(AArgs[1]) = RightType) and
      (LeftType.Kind <> okFunctionOverloads) and
      (RightType.Kind <> okFunctionOverloads);
  end;

  if not Cacheable then
    exit(OvList.Get(AArgs, True));

  Entry := @FOperatorCache[(Ord(AOperator) xor (PtrUInt(LeftType) shr 4) xor
    (PtrUInt(RightType) shr 6)) and High(FOperatorCache)];
  if (Entry^.&Operator = AOperator) and (Entry^.Overloads = OvList) and
     (Entry^.Count = OvList.Count) and (Entry^.Left = Pointer(LeftType)) and
     (Entry^.Right = Pointer(RightType)) then
    exit(Entry^.Overload);

  Result := OvList.Get(AArgs, True);
  Entry^.&Operator := AOperator;
  Entry^.Overloads := OvList;
  Entry^.Count := OvList.Count;
  Entry^.Left := Pointer(LeftType);
  Entry^.Right := Pointer(RightType);
  Entry^.Overload := Result;
end;

{ TTopazXTypeHolder }

constructor TTopazXTypeHolder.Create;
begin
  inherited Create;

  FKind := okType;
end;

function TTopazXTypeHolder.CopyData(AObject: TTopazXObject): Pointer;
begin
  Result := AObject.Data;
end;

function TTopazXTypeHolder.AsString(AObject: TTopazXObject;
  var ASeen: TTopazXObjectArray): UnicodeString;
begin
  Result := '';

  if Assigned(AObject) and Assigned(AObject.Data) then
    Result := TTopazXType(AObject.Data).Name;
end;

function TTopazXTypeHolder.Name: TTopazSourceString;
begin
  Result := 'TYPE';
end;

function TTopazXTypeHolder.TypeSize: SizeInt;
begin
  Result := SizeOf(Pointer);
end;

function TTopazXTypeHolder.GetMember(ABase: TTopazXObject;
  const ANameHash: UInt32; AState: Pointer): TTopazXObject;
var
  StaticResult: TTopazXStaticObject absolute Result;
begin
  Result := nil;

  if Assigned(ABase) and Assigned(ABase.Data) then begin
    Result := TTopazXType(ABase.Data).GetMember(nil, ANameHash, AState);

    if not Assigned(Result) then
      TTopazXType(ABase.Data).Extensions.FindOnly(ANameHash, StaticResult);
  end;
end;

function TTopazXTypeHolder.GetSelfMember(ABase: TTopazXObject;
  const ANameHash: UInt32; AState: Pointer): TTopazXObject;
var
  Target: TTopazXType;
begin
  Result := nil;

  if not Assigned(ABase) or not Assigned(ABase.Data) then
    exit;

  Target := TTopazXType(ABase.Data).WithoutAlias;

  if Target is TTopazXTypeComponent then
    Result := TTopazXTypeComponent(Target).GetStatic(ANameHash, False, AState);
end;

function TTopazXTypeHolder.GetPropertyIndexer(ABase: TTopazXObject;
  AGetter: Boolean): TTopazXFunctionOverload;
begin
  Result := nil;
end;

function TTopazXTypeHolder.SetMember(ABase: TTopazXObject;
  const ANameHash: UInt32; AValue: TTopazXObject; AState: Pointer): Boolean;
var
  Target: TTopazXType;
begin
  Result := False;

  if not Assigned(ABase) or not Assigned(ABase.Data) then
    exit;

  Target := TTopazXType(ABase.Data).WithoutAlias;

  if Target is TTopazXTypeComponent then
    Result := TTopazXTypeComponent(Target).SetStatic(ANameHash, AValue, AState);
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
  Result := FBaseType.CompatibileWith(AType.WithoutAlias);
end;

function TTopazXTypeAlias.DefaultValue: TTopazXObject;
var
  Base: TTopazXType;
begin
  Base := WithoutAlias;
  if (Base is TTopazXTypeArray) or (Base is TTopazXTypeMap) then
    Result := TTopazXObject.New(Base.VM, Self)
  else
    Result := Base.DefaultValue;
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
end;

function TTopazXTypeAlias.IsAuto: Boolean;
begin
  Result := FBaseType.IsAuto;
end;

function TTopazXTypeAlias.ObjectHash(AObject: TTopazXObject): UInt64;
begin
  Result := FBaseType.ObjectHash(AObject);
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

function TTopazXTypeAlias.GetMember(ABase: TTopazXObject;
  const ANameHash: UInt32; AState: Pointer): TTopazXObject;
begin
  Result := FBaseType.GetMember(ABase, ANameHash, AState);
end;

function TTopazXTypeAlias.GetSelfMember(ABase: TTopazXObject;
  const ANameHash: UInt32; AState: Pointer): TTopazXObject;
begin
  Result := FBaseType.GetSelfMember(ABase, ANameHash, AState);
end;

function TTopazXTypeAlias.GetPropertyIndexer(ABase: TTopazXObject; AGetter:
  Boolean): TTopazXFunctionOverload;
begin
  Result := FBaseType.GetPropertyIndexer(ABase, AGetter);
end;

function TTopazXTypeAlias.SetMember(ABase: TTopazXObject;
  const ANameHash: UInt32; AValue: TTopazXObject; AState: Pointer): Boolean;
begin
  Result := FBaseType.SetMember(ABase, ANameHash, AValue, AState);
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
    if Assigned(Self.FTypeData) then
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

function TTopazXTypeAuto.GetMember(ABase: TTopazXObject;
  const ANameHash: UInt32; AState: Pointer): TTopazXObject;
begin
  Result := inherited GetMember(ABase, ANameHash, AState);

  if not Assigned(TTopazXTypeAutoData(ABase.FTypData).Typ) then
    exit;

  Result := TTopazXTypeAutoData(ABase.FTypData).Typ.GetMember(ABase, ANameHash, AState);
end;

function TTopazXTypeAuto.GetSelfMember(ABase: TTopazXObject;
  const ANameHash: UInt32; AState: Pointer): TTopazXObject;
begin
  Result := inherited GetSelfMember(ABase, ANameHash, AState);

  if not Assigned(TTopazXTypeAutoData(ABase.FTypData).Typ) then
    exit;

  Result := TTopazXTypeAutoData(ABase.FTypData).Typ.GetSelfMember(ABase, ANameHash, AState);
end;

function TTopazXTypeAuto.GetPropertyIndexer(ABase: TTopazXObject; AGetter:
  Boolean): TTopazXFunctionOverload;
begin
  Result := inherited GetPropertyIndexer(ABase, AGetter);

  if not Assigned(TTopazXTypeAutoData(ABase.FTypData).Typ) then
    exit;

  Result := TTopazXTypeAutoData(ABase.FTypData).Typ.GetPropertyIndexer(ABase, AGetter);
end;

function TTopazXTypeAuto.SetMember(ABase: TTopazXObject;
  const ANameHash: UInt32; AValue: TTopazXObject; AState: Pointer): Boolean;
begin
  Result := inherited SetMember(ABase, ANameHash, AValue, AState);

  if not Assigned(TTopazXTypeAutoData(ABase.FTypData).Typ) then
    exit;

  Result := TTopazXTypeAutoData(ABase.FTypData).Typ.SetMember(ABase, ANameHash, AValue, AState);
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
  Result := False;
end;

function TTopazXTypeAtomReference.WithoutRef(AObject: TTopazXObject):
  TTopazXType;
begin
  Result := TTopazXVariable(AObject.FData).Typ;
end;

function TTopazXTypeAtomReference.IsDeclarable: Boolean;
begin
  Result := False;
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
  Result := TTopazXStaticObject.Create(Self);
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

function TTopazXTypeModule.GetMember(ABase: TTopazXObject;
  const ANameHash: UInt32; AState: Pointer): TTopazXObject;
var
  v: TTopazXAnyVariable;
  t: TTopazXType;
begin
  if TTopazXModule(ABase.FData).Globals.FindOnly(ANameHash, v) then
    if v.Kind in [vkVariable, vkConstant] then
      Result := TTopazXVariable(v).Value
    else
      Result := TTopazXFunction(v).OverloadsObject(TTopazXModule(ABase.FData).VM)
  else if TTopazXModule(ABase.FData).FTypes.FindOnly(ANameHash, t) then
    Result := t.TypeObject
  else
    Result := inherited GetMember(ABase, ANameHash, AState);
end;

function TTopazXTypeModule.IsArgumentStoreable: Boolean;
begin
  Result := False;
end;

{ TTopazXTypeTask }

function GetTask(AArguments: TTopazXObjectArray): TTopazAsyncTask;
var
  Typ: TTopazXType;
begin
  Result := nil;
  if (Length(AArguments) = 0) or not Assigned(AArguments[0]) then
    exit;

  Typ := AArguments[0].Typ;
  if AArguments[0].FTypData is TTopazXTypeAutoData then
    Typ := TTopazXTypeAutoData(AArguments[0].FTypData).Typ;
  if Assigned(Typ) and (Typ.WithoutAlias.Kind = okTask) then
    Result := TTopazAsyncTask(AArguments[0].FData);
end;

function WaitForTaskResult(AVM: TTopazXVirtualMachine;
  ATask: TTopazAsyncTask): TTopazXObject;
var
  TaskError: TObject;
  LockDepth: SizeInt;
  CallerTask: TTopazAsyncTask;
begin
  Result := nil;
  if not Assigned(ATask) then
    raise ETopazRuntimeError.Create(recInvalidObject, []);

  // the awaited task needs the instruction lock to make progress
  LockDepth := AVM.SuspendInstructionLock;
  try
    CallerTask := CurrentAsyncTask;
    if not Assigned(CallerTask) then
      ATask.Future.Await
    else begin
      if CallerTask = ATask then
        raise ETopazTaskFailure.Create(TopazMessage(tmATaskCannotWaitForItself));
      if not ATask.Future.IsDone then begin
        CallerTask.BeginBlockingWait;
        try
          while not ATask.Future.WaitFor(10) do
            if CallerTask.CancellationRequested then
              raise ETopazTaskFailure.Create(TopazMessage(tmTaskWasCancelled));
        finally
          CallerTask.EndBlockingWait;
        end;
      end;
    end;
  finally
    AVM.ResumeInstructionLock(LockDepth);
  end;
  case ATask.Future.Status of
    afsDone:
      Result := TTopazXObject(ATask.Future.ResultObject);
    afsCanceled:
      raise ETopazTaskFailure.Create(TopazMessage(tmTaskWasCancelled));
    afsFaulted: begin
      TaskError := ATask.Future.ExceptionObject;
      if TaskError is TTopazAsyncTaskError then
        raise ETopazTaskFailure.Create(
          TTopazAsyncTaskError(TaskError).Message);
      if TaskError is Exception then
        raise ETopazTaskFailure.Create(Exception(TaskError).Message);
      raise ETopazTaskFailure.Create(TopazMessage(tmTaskFailedWithAnUnknownError));
    end;
    else
      raise ETopazRuntimeError.Create(recInvalidOperation, []);
  end;
end;

function TaskWait(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  Result := False;
  AResult := nil;
  if (Length(AArguments) <> 1) or not Assigned(GetTask(AArguments)) then
    exit;
  AResult := WaitForTaskResult(TTopazXVirtualMachine(AVM), GetTask(AArguments));
  Result := True;
end;

function TaskCancel(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Task: TTopazAsyncTask;
begin
  Result := False;
  AResult := nil;
  if (Length(AArguments) <> 1) or not Assigned(GetTask(AArguments)) then
    exit;
  Task := GetTask(AArguments);
  AResult := TTopazXTypeBoolean(TTopazXVirtualMachine(AVM).GetGlobalType(
    TopazInbuiltBasicHashes[okBoolean])).CreateObject(Task.Cancel);
  Result := True;
end;

constructor TTopazXTypeTask.Create(AReturnType: TTopazXType);
begin
  inherited Create;

  FKind := okTask;
  FReturnType := AReturnType;
  FWaitFunction := nil;
  FCancelFunction := nil;
end;

destructor TTopazXTypeTask.Destroy;
begin
  FreeAndNil(FWaitFunction);
  FreeAndNil(FCancelFunction);
  inherited Destroy;
end;

procedure TTopazXTypeTask.Setup;
var
  Proto: TTopazFunctionPrototype;
  Overload: TTopazXFunctionInbuiltOverload;
begin
  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt, fpfMethod, fpfPublic];
  Proto.ReturnXType := FReturnType;
  Proto.UpdateHash;

  FWaitFunction := TTopazXFunction.Create('WAIT');
  Overload := TTopazXFunctionInbuiltOverload.Create(@TaskWait, 'TASK.WAIT');
  Overload.Prototype := Proto;
  FWaitFunction.Overloads.Add(Overload);

  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt, fpfMethod, fpfPublic];
  Proto.ReturnXType := FVM.GetGlobalType(TopazInbuiltBasicHashes[okBoolean]);
  Proto.UpdateHash;

  FCancelFunction := TTopazXFunction.Create('CANCEL');
  Overload := TTopazXFunctionInbuiltOverload.Create(@TaskCancel,
    'TASK.CANCEL');
  Overload.Prototype := Proto;
  FCancelFunction.Overloads.Add(Overload);
end;

function TTopazXTypeTask.CompatibileWith(const AType: TTopazXType
  ): TTopazXTypeCompabilityLevel;
begin
  Result := tclDifferent;

  if AType.Kind = Kind then begin
    if Assigned(ReturnType) then begin
      if Assigned(TTopazXTypeTask(AType).ReturnType) then
        Result := ReturnType.CompatibileWith(TTopazXTypeTask(AType).ReturnType);
    end else if not Assigned(TTopazXTypeTask(AType).ReturnType) then
      Result := tclExact;
  end;
end;

function TTopazXTypeTask.GetExternalPointer(AObject: TTopazXObject; out
  AFree: Boolean): Pointer;
begin
  Result := nil;
  AFree := False;
end;

function TTopazXTypeTask.Name: TTopazSourceString;
begin
  Result := inherited Name;

  if Result = '' then begin
    Result := 'TASK';

    if Assigned(FReturnType) then
      Result += '(' + FReturnType.Name + ')';
  end;
end;

function TTopazXTypeTask.TypeSize: SizeInt;
begin
  Result := SizeOf(Pointer);
end;

function TTopazXTypeTask.GetMember(ABase: TTopazXObject;
  const ANameHash: UInt32; AState: Pointer): TTopazXObject;
var
  Task: TTopazAsyncTask;
  StatusName: TTopazSourceString;
  TaskError: TObject;
  ErrorCode: Int64;
begin
  Result := nil;
  if not Assigned(ABase) then
    exit;

  if ANameHash = TopazXHashWait then
    exit(FWaitFunction.OverloadsObject(VM));
  if ANameHash = TopazXHashCancel then
    exit(FCancelFunction.OverloadsObject(VM));

  Task := TTopazAsyncTask(ABase.FData);
  if not Assigned(Task) then
    exit;

  if ANameHash = TopazXHashStatus then begin
    case Task.Future.Status of
      afsCreated: StatusName := 'created';
      afsRunning: StatusName := 'running';
      afsDone: StatusName := 'done';
      afsCanceled: StatusName := 'canceled';
      afsFaulted: StatusName := 'faulted';
    end;
    exit(TTopazXTypeString(FVM.GetGlobalType(
      TopazInbuiltBasicHashes[okUnicodeString])).CreateObjectUnicode(StatusName));
  end;

  if ANameHash = TopazXHashIsDone then
    exit(TTopazXTypeBoolean(FVM.GetGlobalType(
      TopazInbuiltBasicHashes[okBoolean])).CreateObject(Task.Future.IsDone));

  if ANameHash = TopazXHashError then begin
    if Task.Future.Status <> afsFaulted then
      exit(TTopazXObject.New(FVM, nil));
    TaskError := Task.Future.ExceptionObject;
    if TaskError is TTopazAsyncTaskError then
      StatusName := TTopazAsyncTaskError(TaskError).Message
    else if TaskError is Exception then
      StatusName := Exception(TaskError).Message
    else
      StatusName := TopazMessage(tmTaskFailedWithAnUnknownError);
    exit(TTopazXTypeString(FVM.GetGlobalType(
      TopazInbuiltBasicHashes[okUnicodeString])).CreateObjectUnicode(StatusName));
  end;

  if ANameHash = TopazXHashErrorCode then begin
    if (Task.Future.Status = afsFaulted) and
      (Task.Future.ExceptionObject is TTopazAsyncTaskError) then
      TaskError := Task.Future.ExceptionObject
    else
      TaskError := nil;
    if Assigned(TaskError) then
      ErrorCode := TTopazAsyncTaskError(TaskError).Code
    else
      ErrorCode := -1;
    exit(TTopazXTypeInteger(FVM.GetGlobalType(
      TopazInbuiltBasicHashes[okInt64])).CreateObjectLong(
        ErrorCode));
  end;

  if ANameHash = TopazXHashResult then
    exit(WaitForTaskResult(FVM, Task));

  Result := inherited GetMember(ABase, ANameHash, AState);
end;

{ TTopazXTypeGeneratorData }

destructor TTopazXTypeGeneratorData.Destroy;
begin
  if Assigned(FState) then
    Host.RemoveChild(FState);
  inherited Destroy;
end;

function TTopazXTypeGeneratorData.Clone(ANewHost: TTopazXObject
  ): TTopazXObjectTypData;
begin
  Result := TTopazXTypeGeneratorData.Create(ANewHost);
  TTopazXTypeGeneratorData(Result).SetState(FState);
end;

procedure TTopazXTypeGeneratorData.SetState(AState: TTopazXGeneratorState);
begin
  if FState = AState then
    exit;
  if Assigned(FState) then
    Host.RemoveChild(FState);
  FState := AState;
  if Assigned(FState) then
    Host.AddChild(FState);
end;

{ TTopazXTypeGenerator }

constructor TTopazXTypeGenerator.Create;
begin
  inherited Create;
  FKind := okGenerator;
end;

procedure TTopazXTypeGenerator.InitializeObject(AObject: TTopazXObject);
begin
  AObject.TypData := TTopazXTypeGeneratorData.Create(AObject);
end;

procedure TTopazXTypeGenerator.FinalizeObject(AObject: TTopazXObject);
begin
  if Assigned(AObject.TypData) then
    AObject.TypData.Free;
end;

function TTopazXTypeGenerator.Name: TTopazSourceString;
begin
  Result := inherited Name;
  if Result = '' then
    Result := 'GENERATOR';
end;

function TTopazXTypeGenerator.TypeSize: SizeInt;
begin
  Result := SizeOf(Pointer);
end;

{ TTopazXTypeAttributeDataItem }

constructor TTopazXTypeAttributeDataItem.Create(AName: UnicodeString;
  AValue: TTopazXObject);
begin
  Name := TopazUpperCase(AName);
  NameHash := Hash(Name);
  Value := AValue;
end;

{ TTopazXTypeAttributeData }

constructor TTopazXTypeAttributeData.Create(AObject: TTopazXObject);
var
  I: SizeInt;
  AttributeType: TTopazXTypeAttribute;
begin
  inherited Create(AObject);
  AttributeType := TTopazXTypeAttribute(AObject.Typ);
  SetLength(FData, Length(AttributeType.Fields));
  for I := Low(FData) to High(FData) do
  begin
    FData[I] := TTopazXTypeAttributeDataItem.Create(
      AttributeType.Fields[I].Name, AttributeType.Fields[I].DefaultValue);
    if AObject.IsManaged then
      AObject.AddChild(FData[I].Value);
  end;
end;

destructor TTopazXTypeAttributeData.Destroy;
begin
  inherited Destroy;
end;

constructor TTopazXTypeAttributeData.CreateCopy(AObject: TTopazXObject;
  ASource: TTopazXTypeAttributeData);
var
  I: SizeInt;
begin
  inherited Create(AObject);
  SetLength(FData, Length(ASource.FData));
  for I := Low(FData) to High(FData) do begin
    FData[I] := ASource.FData[I];
    if AObject.IsManaged then
      AObject.AddChild(FData[I].Value);
  end;
  FInitializers := Copy(ASource.FInitializers, 0, Length(ASource.FInitializers));
  if AObject.IsManaged then
    for I := Low(FInitializers) to High(FInitializers) do
      AObject.AddChild(FInitializers[I].Value);
end;

function TTopazXTypeAttributeData.Clone(ANewHost: TTopazXObject
  ): TTopazXObjectTypData;
begin
  if Assigned(FHost.Collector) and not ANewHost.IsManaged then
    ANewHost.Collector := FHost.Collector;
  Result := TTopazXTypeAttributeData.CreateCopy(ANewHost, Self);
end;

procedure TTopazXTypeAttributeData.SetField(AIndex: SizeInt; AValue: TTopazXObject);
begin
  if FHost.IsManaged then
    FHost.RemoveChild(FData[AIndex].Value);
  FData[AIndex].Value := AValue;
  if FHost.IsManaged then
    FHost.AddChild(AValue);
end;

function TTopazXTypeAttributeData.GetField(AIndex: SizeInt): TTopazXObject;
begin
  Result := FData[AIndex].Value;
end;

procedure TTopazXTypeAttributeData.AddInitializer(AFieldIndex: SizeInt;
  APropertyHash: UInt32; AValue: TTopazXObject);
var
  I: SizeInt;
begin
  I := Length(FInitializers);
  SetLength(FInitializers, I + 1);
  FInitializers[I].FieldIndex := AFieldIndex;
  FInitializers[I].PropertyHash := APropertyHash;
  FInitializers[I].Value := AValue;
  if FHost.IsManaged then
    FHost.AddChild(AValue);
end;

function TTopazXTypeAttribute.CloneAttribute(AObject: TTopazXObject): TTopazXObject;
var
  I: SizeInt;
  Data: TTopazXTypeAttributeData;
begin
  Result := TTopazXStaticAttributeObject.Create(Self);
  Data := TTopazXTypeAttributeData(AObject.TypData);
  for I := Low(FFields) to High(FFields) do
    TTopazXTypeAttributeData(Result.TypData).SetField(I,
      Data.GetField(I));
  for I := Low(Data.Initializers) to High(Data.Initializers) do
    TTopazXTypeAttributeData(Result.TypData).AddInitializer(
      Data.Initializers[I].FieldIndex, Data.Initializers[I].PropertyHash,
      Data.Initializers[I].Value);
end;

constructor TTopazXTypeAttribute.Create;
begin
  inherited Create;
  FKind := okAttribute;
  FDefaultField := -1;
end;

destructor TTopazXTypeAttribute.Destroy;
var
  I: SizeInt;
begin
  for I := Low(FProperties) to High(FProperties) do begin
    FProperties[I].Getter.Free;
    FProperties[I].Setter.Free;
  end;
  inherited Destroy;
end;

procedure TTopazXTypeAttribute.AddProperty(const AName: TTopazSourceString;
  AGetter, ASetter: TTopazXFunctionOverload);
var
  I: SizeInt;
begin
  I := Length(FProperties);
  SetLength(FProperties, I + 1);
  FProperties[I].Name := TopazUpperCase(AName);
  FProperties[I].NameHash := Hash(FProperties[I].Name);
  FProperties[I].Getter := AGetter;
  FProperties[I].Setter := ASetter;
end;

function TTopazXTypeAttribute.HasProperty(ANameHash: UInt32): Boolean;
var
  I: SizeInt;
begin
  for I := Low(FProperties) to High(FProperties) do
    if FProperties[I].NameHash = ANameHash then
      exit(True);
  Result := False;
end;

function TTopazXTypeAttribute.PropertySetter(ANameHash: UInt32): TTopazXFunctionOverload;
var
  I: SizeInt;
begin
  for I := Low(FProperties) to High(FProperties) do
    if FProperties[I].NameHash = ANameHash then
      exit(FProperties[I].Setter);
  Result := nil;
end;

procedure TTopazXTypeAttribute.AddField(const AName: TTopazSourceString;
  AType: TTopazXType; ADefaultValue: TTopazXObject);
var
  I: SizeInt;
begin
  I := Length(FFields);
  SetLength(FFields, I + 1);
  FFields[I].Name := TopazUpperCase(AName);
  FFields[I].NameHash := Hash(FFields[I].Name);
  FFields[I].FieldType := AType;
  FFields[I].DefaultValue := ADefaultValue;
  if not Assigned(ADefaultValue) then
    FDefaultField := I;
end;

function TTopazXTypeAttribute.CopyData(AObject: TTopazXObject): Pointer;
begin
  Result := inherited CopyData(AObject);
end;

procedure TTopazXTypeAttribute.Assign(AFrom: Pointer; ATo, APrev: TTopazXObject
  );
begin
  inherited Assign(AFrom, ATo, APrev);
end;

function TTopazXTypeAttribute.AsString(AObject: TTopazXObject;
  var ASeen: TTopazXObjectArray): UnicodeString;
begin
  Result := inherited AsString(AObject, ASeen);
end;

function TTopazXTypeAttribute.Name: TTopazSourceString;
begin
  Result := inherited Name;
end;

procedure TTopazXTypeAttribute.InitializeObject(AObject: TTopazXObject);
begin
  AObject.TypData := TTopazXTypeAttributeData.Create(AObject);
end;

procedure TTopazXTypeAttribute.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;
end;

function TTopazXTypeAttribute.TypeSize: SizeInt;
begin
  Result := inherited TypeSize;
end;

function TTopazXTypeAttribute.Cast(AObject: TTopazXObject; AType: TTopazXType;
  out ACasted: TTopazXObject): Boolean;
begin
  Result := inherited Cast(AObject, AType, ACasted);
end;

function TTopazXTypeAttribute.ObjectHash(AObject: TTopazXObject): UInt64;
begin
  Result := inherited ObjectHash(AObject);
end;

function TTopazXTypeAttribute.Compare(AThisTyped, AAnother: TTopazXObject
  ): TValueRelationship;
begin
  Result := inherited Compare(AThisTyped, AAnother);
end;

function TTopazXTypeAttribute.GetMember(ABase: TTopazXObject;
  const ANameHash: UInt32; AState: Pointer): TTopazXObject;
var
  I: SizeInt;
begin
  Result := nil;
  if not Assigned(ABase) then exit;
  for I := Low(FFields) to High(FFields) do
    if FFields[I].NameHash = ANameHash then
      exit(TTopazXTypeAttributeData(ABase.TypData).GetField(I));
  for I := Low(FProperties) to High(FProperties) do
    if FProperties[I].NameHash = ANameHash then begin
      if not Assigned(FProperties[I].Getter) then
        exit(nil);
      if not Assigned(AState) then
        raise ETopazRuntimeError.Create(recInvalidOperation, []);
      exit(FVM.InternalCallOverload(PTopazXVirtualMachineRunState(AState)^,
        FProperties[I].Getter, [ABase], True, False));
    end;
end;

function TTopazXTypeAttribute.SetMember(ABase: TTopazXObject;
  const ANameHash: UInt32; AValue: TTopazXObject; AState: Pointer): Boolean;
var
  I: SizeInt;
  Casted: TTopazXObject;
  Args: TTopazXObjectArray;
begin
  Result := False;
  if not Assigned(ABase) or not Assigned(AValue) then exit;
  for I := Low(FFields) to High(FFields) do
    if FFields[I].NameHash = ANameHash then begin
      if AValue.TargetType <> FFields[I].FieldType.WithoutAlias then begin
        if not AValue.PerformCast(FFields[I].FieldType.WithoutAlias, Casted) then
          exit;
        AValue := Casted;
      end;
      TTopazXTypeAttributeData(ABase.TypData).SetField(I, AValue);
      exit(True);
    end;
  for I := Low(FProperties) to High(FProperties) do
    if FProperties[I].NameHash = ANameHash then begin
      if not Assigned(FProperties[I].Setter) or not Assigned(AState) then exit;
      Args := TTopazXObjectArray.Create(ABase, AValue);
      if FProperties[I].Setter.CheckCompatibilityWith(Args) = focNo then exit;
      FVM.InternalCallOverload(PTopazXVirtualMachineRunState(AState)^,
        FProperties[I].Setter, Args, False);
      exit(True);
    end;
end;

function TTopazXTypeAttribute.IsDeclarable: Boolean;
begin
  Result := False;
end;

{ TTopazXTypeProperty }

constructor TTopazXTypeProperty.Create;
begin
  inherited Create;

  FKind := okProperty;
  FCustomName := '!PROPERTY';
end;

function TTopazXTypeProperty.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(FVM, Self);
end;

procedure TTopazXTypeProperty.InitializeObject(AObject: TTopazXObject);
begin
  AObject.FData := AllocMem(SizeOf(Pointer) * 3);
  PPointer(AObject.FData)[0] := AObject;
  PPointer(AObject.FData)[1] := nil;
  PPointer(AObject.FData)[2] := nil;
end;

procedure TTopazXTypeProperty.FinalizeObject(AObject: TTopazXObject);
begin
  if Assigned(PPointer(AObject.FData)[1]) then
    TTopazXFunctionOverload(PPointer(AObject.FData)[1]).Free;
  if Assigned(PPointer(AObject.FData)[2]) then
    TTopazXFunctionOverload(PPointer(AObject.FData)[2]).Free;

  FreeMemAndNil(AObject.FData);
end;

function TTopazXTypeProperty.IsDeclarable: Boolean;
begin
  Result := False;
end;

procedure TTopazXTypeProperty.SetFuncs(ASelf: TTopazXObject; AGetter,
  ASetter: TTopazXFunctionOverload);
begin
  PPointer(ASelf.FData)[1] := AGetter;
  PPointer(ASelf.FData)[2] := ASetter;
end;

function TTopazXTypeProperty.GetValue(AProperty, ASelf: TTopazXObject;
  AState: Pointer): TTopazXObject;
begin
  Result := nil;

  if Assigned(PPointer(AProperty.FData)[1]) then
    // The member instruction stores the getter result as an argument.
    Result := FVM.InternalCallOverload(PTopazXVirtualMachineRunState(AState)^,
      TTopazXFunctionOverload(PPointer(AProperty.FData)[1]), [ASelf], True, False);
end;

procedure TTopazXTypeProperty.SetValue(ASelf: TTopazXObject;
  AValue: TTopazXObject; AState: Pointer);
begin
  if Assigned(PPointer(ASelf.FData)[2]) then
    FVM.InternalCallOverload(PTopazXVirtualMachineRunState(AState)^,
      TTopazXFunctionOverload(PPointer(ASelf.FData)[2]), [ASelf, AValue], False);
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
  Result := TTopazXObject.New(FVM, Self, AIsLiteral);
  UpdateValueTiny(Result, AValue);
end;

function TTopazXTypeNatural.CreateObjectSmall(const AValue: Word;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.New(FVM, Self, AIsLiteral);
  UpdateValueSmall(Result, AValue);
end;

function TTopazXTypeNatural.CreateObjectNormal(const AValue: LongWord;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.New(FVM, Self, AIsLiteral);
  UpdateValueNormal(Result, AValue);
end;

function TTopazXTypeNatural.CreateObjectLong(const AValue: QWord;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.New(FVM, Self, AIsLiteral);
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
  ACasted := TTopazXObject.New(FVM, AType);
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
  Result := TTopazXObject.New(FVM, Self, AIsLiteral);
  UpdateValueTiny(Result, AValue);
end;

function TTopazXTypeInteger.CreateObjectSmall(const AValue: SmallInt;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.New(FVM, Self, AIsLiteral);
  UpdateValueSmall(Result, AValue);
end;

function TTopazXTypeInteger.CreateObjectNormal(const AValue: LongInt;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.New(FVM, Self, AIsLiteral);
  UpdateValueNormal(Result, AValue);
end;

function TTopazXTypeInteger.CreateObjectLong(const AValue: Int64;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.New(FVM, Self, AIsLiteral);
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
  else if (AType.Kind in [okByte..okCurrency]) or (AType.WithoutAlias is TTopazXTypeIntegerRange) then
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
  ACasted := TTopazXObject.New(FVM, AType);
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
  Result := TTopazXObject.New(FVM, Self, AIsLiteral);
  UpdateValueSingle(Result, AValue);
end;

function TTopazXTypeFloat.CreateObjectDouble(const AValue: Double;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.New(FVM, Self, AIsLiteral);
  UpdateValueDouble(Result, AValue);
end;

function TTopazXTypeFloat.CreateObjectCurrency(const AValue: Currency;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.New(FVM, Self, AIsLiteral);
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
  ACasted := TTopazXObject.New(FVM, AType);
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
  Result := TTopazXObject.New(FVM, Self, AIsLiteral);
  UpdateValue(Result, AValue);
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
  ACasted := TTopazXObject.New(FVM, AType);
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
  Result := TTopazXObject.New(FVM, Self, AIsLiteral);
  UpdateValueChar(Result, AValue);
end;

function TTopazXTypeChar.CreateObjectWideChar(const AValue: WideChar;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.New(FVM, Self, AIsLiteral);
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
  if AObject.FData = nil then
    exit;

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
  ACasted := TTopazXObject.New(FVM, AType);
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
      TTopazXTypeString(AType).UpdateValueAnsi(ACasted, UTF8Encode(UnicodeString(v)));
    okWideString:
      TTopazXTypeString(AType).UpdateValueWide(ACasted, v);
    okRawByteString:
      if TTopazXTypeString(AType).Coding = tscCustom then
        TTopazXTypeString(AType).UpdateValueCustom(ACasted, v{%H-})
      else
        TTopazXTypeString(AType).UpdateValueRaw(ACasted, UTF8Encode(UnicodeString(v)));
    okUnicodeString:
      TTopazXTypeString(AType).UpdateValueUnicode(ACasted, v);
    okPChar:
      TTopazXTypeCString(AType).UpdateValueCString(ACasted, PChar(UTF8Encode(UnicodeString(v))));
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
  Result := TTopazXObject.New(FVM, Self, AIsLiteral);
  UpdateValueCString(Result, AValue);
end;

function TTopazXTypeCString.CreateObjectCWideString(const AValue: PWideChar;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.New(FVM, Self, AIsLiteral);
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
var
  Value: UnicodeString;
begin
  FinalizeObject(AObject);
  if Assigned(AValue) then
    Value := UnicodeString(AValue)
  else
    Value := '';
  GetMem(AObject.FData, (Length(Value) + 1) * SizeOf(WideChar));
  if Length(Value) > 0 then
    Move(PWideChar(Value)^, AObject.FData^,
      Length(Value) * SizeOf(WideChar));
  PWideChar(AObject.FData)[Length(Value)] := #0;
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
  Value: UnicodeString;
begin
  Result := nil;
  if not Assigned(AObject.FData) then exit;

  case FWide of
    false: begin
      ptr.ptrS := AObject.FData;
      Result := strnew(ptr.ptrS);
    end;
    true: begin
      Value := UnicodeString(PWideChar(AObject.FData));
      GetMem(Result, (Length(Value) + 1) * SizeOf(WideChar));
      if Length(Value) > 0 then
        Move(PWideChar(Value)^, Result^, Length(Value) * SizeOf(WideChar));
      PWideChar(Result)[Length(Value)] := #0;
    end;
  end;
end;

function TTopazXTypeCString.GetExternalPointer(AObject: TTopazXObject; out AFree
  : Boolean): Pointer;
begin
  AFree := False;

  if FWide then begin
    if Assigned(AObject.FData) and (PWideChar(AObject.FData)^ <> #0) then
      Result := AObject.FData
    else
      Result := @EMPTY_PWIDECHAR[0];
  end else if Assigned(AObject.FData) and (strlen(AObject.FData) > 0) then
    Result := AObject.FData
  else
    Result := @EMPTY_PCHAR[0];
end;

function TTopazXTypeCString.AsString(AObject: TTopazXObject; var ASeen:
  TTopazXObjectArray): UnicodeString;
begin
  if not Assigned(AObject.FData) then
    Result := ''
  else if FWide then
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
    true:
      FreeMem(AObject.FData);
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
  ACasted := TTopazXObject.New(FVM, AType);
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
var
  Value: UnicodeString;
  Seen: TTopazXObjectArray = nil;
begin
  if FWide then begin
    Value := AsString(AObject, Seen);
    Result := TopazHash(Pointer(Value), ByteLength(Value));
  end else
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
  Result := TTopazXObject.New(FVM, Self, AIsLiteral);
  UpdateValueAnsi(Result, AValue);
end;

function TTopazXTypeString.CreateObjectWide(const AValue: WideString;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.New(FVM, Self, AIsLiteral);
  UpdateValueWide(Result, AValue);
end;

function TTopazXTypeString.CreateObjectRaw(const AValue: RawByteString;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.New(FVM, Self, AIsLiteral);
  UpdateValueRaw(Result, AValue);
end;

function TTopazXTypeString.CreateObjectUnicode(const AValue: UnicodeString;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.New(FVM, Self, AIsLiteral);
  UpdateValueUnicode(Result, AValue);
end;

function TTopazXTypeString.CreateObjectCustom(const AValue: RawByteString;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := TTopazXObject.New(FVM, Self, AIsLiteral);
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

function TopazTextToFloat(const AText: UnicodeString): Extended;
var
  Settings: TFormatSettings;
  Text: String;
begin
  Text := Trim(String(AText));
  Settings := DefaultFormatSettings;
  Settings.ThousandSeparator := #0;
  Settings.DecimalSeparator := '.';
  if TryStrToFloat(Text, Result, Settings) then exit;
  Settings.DecimalSeparator := ',';
  if TryStrToFloat(Text, Result, Settings) then exit;
  Result := 0;
end;

function TopazTextToBoolean(const AText: UnicodeString): Boolean;
var
  Text: UnicodeString;
begin
  Text := UnicodeLowerCase(Trim(AText));
  Result := not ((Text = '') or (Text = 'false') or (Text = '0') or (Text = 'no') or (Text = 'nie'));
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
  ACasted := TTopazXObject.New(FVM, AType);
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
      TTopazXTypeFloat(AType).UpdateValueSingle(ACasted, TopazTextToFloat(v));
    okDouble:
      TTopazXTypeFloat(AType).UpdateValueDouble(ACasted, TopazTextToFloat(v));
    okCurrency:
      TTopazXTypeFloat(AType).UpdateValueCurrency(ACasted, TopazTextToFloat(v));
    okBoolean:
      TTopazXTypeBoolean(AType).UpdateValue(ACasted, TopazTextToBoolean(v));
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
  str: UnicodeString;
begin
  str := AsString(AObject, seen);
  Result := TopazHash(Pointer(str), ByteLength(str));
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
  Result := TTopazXObject.New(FVM, Self, AIsLiteral);
  UpdateValue(Result, AValue);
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
  if FCustomName <> '' then
    exit(FCustomName);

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
  ACasted := TTopazXObject.New(FVM, AType);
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
  if FCustomName <> '' then
    exit(FCustomName);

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
  ACasted := TTopazXObject.New(FVM, AType);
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
  if FCustomName <> '' then
    exit(FCustomName);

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
  ACasted := TTopazXObject.New(FVM, AType);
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
  if FCustomName <> '' then
    exit(FCustomName);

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
  ACasted := TTopazXObject.New(FVM, AType);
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
  Result := id >= 0;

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

procedure TTopazXTypeEnum.AddValue(const AName: UnicodeString; AValue: Int64);
begin
  SetLength(FNames, Length(FNames) + 1);
  SetLength(FNameHashes, Length(FNameHashes) + 1);
  FNames[High(FNames)] := AName;
  FNameHashes[High(FNameHashes)] := Hash(TopazUpperCase(AName));
  FElements.Add(TTopazXTypeEnumElement.Create(AValue, FNameHashes[High(FNameHashes)]));
end;

function TTopazXTypeEnum.NameCount: SizeInt;
begin
  Result := Length(FNames);
end;

function TTopazXTypeEnum.NameAt(AIndex: SizeInt): UnicodeString;
begin
  Result := FNames[AIndex];
end;

function TTopazXTypeEnum.NameOfValue(AValue: Int64; out AName: UnicodeString): Boolean;
var
  H: UInt32;
  I: SizeInt;
begin
  Result := False;
  if not FElements.FindByValue(AValue, H) then
    exit;
  for I := Low(FNameHashes) to High(FNameHashes) do
    if FNameHashes[I] = H then begin
      AName := FNames[I];
      exit(True);
    end;
end;

function TTopazXTypeEnum.ValueOfName(const AName: UnicodeString; out AValue: Int64): Boolean;
begin
  Result := FElements.FindByName(Hash(TopazUpperCase(AName)), AValue);
end;

function TTopazXTypeEnum.GetMember(ABase: TTopazXObject; const ANameHash: UInt32;
  AState: Pointer): TTopazXObject;
var
  V: Int64;
begin
  Result := nil;
  if not Assigned(ABase) and FElements.FindByName(ANameHash, V) then
    exit(CreateObject(V));
end;

function TTopazXTypeEnum.CreateObject(const AValue: Int64; AIsLiteral: Boolean
  ): TTopazXObject;
begin
  Result := TTopazXObject.New(FVM, Self, AIsLiteral);
  UpdateValue(Result, AValue);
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
  if not NameOfValue(PInt64(AObject.FData)^, Result) then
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
  Txt: UnicodeString;
begin
  Result := true;
  ACasted := TTopazXObject.New(FVM, AType);
  v := AsValue(AObject);
  if not NameOfValue(v, Txt) then
    Txt := UnicodeString(IntToStr(v));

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
        TTopazXTypeStringRange(AType).UpdateValue(ACasted, Txt)
      else DoCancel;
    end;
    okAnsiString:
      TTopazXTypeString(AType).UpdateValueAnsi(ACasted, AnsiString(Txt));
    okWideString:
      TTopazXTypeString(AType).UpdateValueWide(ACasted, WideString(Txt));
    okRawByteString:
      if TTopazXTypeString(AType).Coding = tscCustom then
        TTopazXTypeString(AType).UpdateValueCustom(ACasted, RawByteString(AnsiString(Txt)))
      else
        TTopazXTypeString(AType).UpdateValueRaw(ACasted, RawByteString(AnsiString(Txt)));
    okUnicodeString:
      TTopazXTypeString(AType).UpdateValueUnicode(ACasted, Txt);
    okPChar:
      TTopazXTypeCString(AType).UpdateValueCString(ACasted, PChar(AnsiString(Txt)));
    okPWideChar:
      TTopazXTypeCString(AType).UpdateValueCWideString(ACasted, PWideChar(Txt));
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

procedure CopyRecordFieldValue(AType: TTopazXType; ASource, ADestination: Pointer); forward;

var
  DenseArrayLock: TRTLCriticalSection;

const
  DensePoolSlots = 8;
  DensePoolItemLimit = 1 shl 16;
  DensePoolByteLimit = 256 shl 20;
  KernelBufferLimit = 256 shl 20;

var
  DensePool: array[0..DensePoolSlots - 1] of TTopazDenseArray;
  DensePoolBytes: SizeInt = 0;
  KernelInputCache: Pointer = nil;
  KernelOutputCache: Pointer = nil;

procedure RecycleDense(var AValues: TTopazDenseArray);
var
  I: SizeInt;
  Bytes: SizeInt;
begin
  Bytes := Length(AValues) * SizeOf(Int64);
  if Length(AValues) >= DensePoolItemLimit then begin
    EnterCriticalSection(DenseArrayLock);
    try
      if DensePoolBytes + Bytes <= DensePoolByteLimit then
        for I := 0 to DensePoolSlots - 1 do
          if not Assigned(DensePool[I]) then begin
            DensePool[I] := AValues;
            Inc(DensePoolBytes, Bytes);
            Break;
          end;
    finally
      LeaveCriticalSection(DenseArrayLock);
    end;
  end;
  AValues := nil;
end;

procedure TakeDense(var AValues: TTopazDenseArray; ACount: SizeInt);
var
  I: SizeInt;
begin
  AValues := nil;
  if ACount >= DensePoolItemLimit then begin
    EnterCriticalSection(DenseArrayLock);
    try
      for I := 0 to DensePoolSlots - 1 do
        if Assigned(DensePool[I]) and (Length(DensePool[I]) >= ACount) and
          (Length(DensePool[I]) div 2 <= ACount) then begin
          AValues := DensePool[I];
          DensePool[I] := nil;
          Dec(DensePoolBytes, Length(AValues) * SizeOf(Int64));
          Break;
        end;
    finally
      LeaveCriticalSection(DenseArrayLock);
    end;
  end;
  if not Assigned(AValues) then
    SetLength(AValues, ACount);
end;

function TakeKernelBuffer(var ACache: Pointer; ASize: SizeUInt): PByte;
var
  Block: PByte;
begin
  Block := PByte(System.InterlockedExchange(ACache, nil));
  if Assigned(Block) and (PSizeUInt(Block)^ < ASize) then begin
    FreeMem(Block);
    Block := nil;
  end;
  if not Assigned(Block) then begin
    GetMem(Block, ASize + 16);
    PSizeUInt(Block)^ := ASize;
  end;
  Result := Block + 16;
end;

procedure GiveKernelBuffer(var ACache: Pointer; AData: PByte);
var
  Block, Old: PByte;
begin
  if not Assigned(AData) then
    exit;
  Block := AData - 16;
  if PSizeUInt(Block)^ > KernelBufferLimit then begin
    FreeMem(Block);
    exit;
  end;
  Old := PByte(System.InterlockedExchange(ACache, Pointer(Block)));
  if Assigned(Old) then
    FreeMem(Old);
end;

{$ifdef CPUX86_64}
{$asmmode intel}
{$endif}

procedure NarrowDense(ASource: PInt64; ATarget: PLongInt; ACount: SizeInt);
var
  I, Bulk: SizeInt;
begin
  Bulk := 0;
  {$ifdef CPUX86_64}
  Bulk := ACount and not SizeInt(3);
  if Bulk > 0 then
    asm
      mov rax, ASource
      mov rdx, ATarget
      mov rcx, Bulk
    @@loop:
      movdqu xmm0, [rax]
      movdqu xmm1, [rax+16]
      shufps xmm0, xmm1, $88
      movdqu [rdx], xmm0
      add rax, 32
      add rdx, 16
      sub rcx, 4
      jnz @@loop
    end ['rax', 'rcx', 'rdx', 'xmm0', 'xmm1'];
  {$endif}
  for I := Bulk to ACount - 1 do
    ATarget[I] := LongInt(ASource[I]);
end;

procedure WidenDense(ASource: PLongInt; ATarget: PInt64; ACount: SizeInt);
var
  I, Bulk: SizeInt;
begin
  Bulk := 0;
  {$ifdef CPUX86_64}
  Bulk := ACount and not SizeInt(3);
  if Bulk > 0 then
    asm
      mov rax, ASource
      mov rdx, ATarget
      mov rcx, Bulk
    @@loop:
      movdqu xmm0, [rax]
      movdqa xmm1, xmm0
      psrad xmm1, 31
      movdqa xmm2, xmm0
      punpckldq xmm0, xmm1
      punpckhdq xmm2, xmm1
      movdqu [rdx], xmm0
      movdqu [rdx+16], xmm2
      add rax, 16
      add rdx, 32
      sub rcx, 4
      jnz @@loop
    end ['rax', 'rcx', 'rdx', 'xmm0', 'xmm1', 'xmm2'];
  {$endif}
  for I := Bulk to ACount - 1 do
    ATarget[I] := ASource[I];
end;

{ TTopazXTypeArrayData }

class procedure TTopazXTypeArrayData.PublishNativeLayout;
const
  Base = 4096;
var
  Probe: TTopazXTypeArrayData;
begin
  Probe := TTopazXTypeArrayData(Pointer(PtrUInt(Base)));
  NativeDenseDataOffset := PtrUInt(@Probe.FDense) - Base;
  NativeDenseCountOffset := PtrUInt(@Probe.FDenseCount) - Base;
  NativeDenseFlagOffset := PtrUInt(@Probe.FIsDense) - Base;
  NativeFrozenFlagOffset := PtrUInt(@Probe.FFrozen) - Base;
end;

procedure TTopazXTypeArrayData.Unpack;
begin
  if FIsDense then
    Materialize;
end;

procedure TTopazXTypeArrayData.Materialize;
var
  I: SizeInt;
  Item: TTopazXObject;
  ElementType: TTopazXType;
begin
  EnterCriticalSection(DenseArrayLock);
  try
    if not FIsDense then
      exit;
    ElementType := TTopazXTypeArray(FHost.FTyp.WithoutAlias).ArrayType;
    SetLength(FArray, FDenseCount);
    for I := 0 to FDenseCount - 1 do begin
      Item := TTopazXObject.New(ElementType.FVM, ElementType);
      if ElementType.Kind = okDouble then
        PInt64(Item.FData)^ := FDense[I]
      else
        PLongInt(Item.FData)^ := LongInt(FDense[I]);
      FArray[I] := Item;
      FHost.AddChild(Item);
    end;
    FDense := nil;
    FDenseCount := 0;
    FIsDense := False;
  finally
    LeaveCriticalSection(DenseArrayLock);
  end;
end;

function TTopazXTypeArrayData.CanAppendValue: Boolean;
begin
  Result := not FFrozen and not Assigned(FBackingRecord);
end;

procedure TTopazXTypeArrayData.AppendValue(ABits: Int64);
var
  Item: TTopazXObject;
  ElementType: TTopazXType;
begin
  CheckResizable;
  if not FIsDense and (Length(FArray) = 0) then
    FIsDense := True;
  if FIsDense then begin
    if FDenseCount >= Length(FDense) then begin
      SetLength(FDense, Max(16, Length(FDense) * 2));
      if (Length(FDense) >= DensePoolItemLimit) and Assigned(FHost.FTyp.FVM.GC) then
        FHost.FTyp.FVM.GC.AddMemoryPressure(Length(FDense) * SizeOf(Int64) div 2);
    end;
    FDense[FDenseCount] := ABits;
    Inc(FDenseCount);
    exit;
  end;
  ElementType := TTopazXTypeArray(FHost.FTyp.WithoutAlias).ArrayType;
  Item := TTopazXObject.New(ElementType.FVM, ElementType);
  if ElementType.Kind = okDouble then
    PInt64(Item.FData)^ := ABits
  else
    PLongInt(Item.FData)^ := LongInt(ABits);
  Add(Item);
end;

function TTopazXTypeArrayData.TryCopyTo(ADest: PByte;
  AKind: TTopazObjectKind): Boolean;
var
  I: SizeInt;
begin
  Result := False;
  if Assigned(FBackingRecord) or not (AKind in [okLongInt, okDouble]) then
    exit;
  EnterCriticalSection(DenseArrayLock);
  try
    if FIsDense then begin
      if AKind = okLongInt then begin
        if FDenseCount > 0 then
          NarrowDense(@FDense[0], PLongInt(ADest), FDenseCount);
      end else if FDenseCount > 0 then
        Move(FDense[0], ADest^, FDenseCount * SizeOf(Int64));
    end else begin
      for I := 0 to High(FArray) do
        if not Assigned(FArray[I]) or not Assigned(FArray[I].FData) then
          exit;
      if AKind = okLongInt then begin
        for I := 0 to High(FArray) do
          PLongInt(ADest)[I] := PLongInt(FArray[I].FData)^;
      end else
        for I := 0 to High(FArray) do
          PInt64(ADest)[I] := PInt64(FArray[I].FData)^;
    end;
    Result := True;
  finally
    LeaveCriticalSection(DenseArrayLock);
  end;
end;

function TTopazXTypeArrayData.TryLoadFrom(ASource: PByte;
  ACount: SizeInt): Boolean;
var
  ElementType: TTopazXType;
  I: SizeInt;
begin
  Result := False;
  if not CanAppendValue or FIsDense or (Length(FArray) <> 0) or
     (ACount <= 0) then
    exit;
  ElementType := TTopazXTypeArray(FHost.FTyp.WithoutAlias).ArrayType;
  if ElementType = ElementType.FVM.BasicTypeByKind(okLongInt) then begin
    TakeDense(FDense, ACount);
    WidenDense(PLongInt(ASource), @FDense[0], ACount);
  end else if ElementType = ElementType.FVM.BasicTypeByKind(okDouble) then begin
    TakeDense(FDense, ACount);
    Move(ASource^, FDense[0], ACount * SizeOf(Int64));
  end else
    exit;
  FDenseCount := ACount;
  FIsDense := True;
  if Assigned(ElementType.FVM.GC) then
    ElementType.FVM.GC.AddMemoryPressure(ACount * SizeOf(Int64));
  Result := True;
end;

function TTopazXTypeArrayData.TryReadDense(AIndex: Int64;
  out ABits: Int64): Boolean;
begin
  ABits := 0;
  Result := FIsDense and (AIndex >= 0) and (AIndex < FDenseCount);
  if Result then
    ABits := FDense[AIndex];
end;

procedure TTopazXTypeArrayData.Truncate(ASize: SizeInt);
begin
  if FIsDense then begin
    if ASize < FDenseCount then
      FDenseCount := ASize;
  end else if ASize < Length(FArray) then
    Resize(ASize);
end;

function TTopazXTypeArrayData.GetElement(AID: SizeInt): TTopazXObject;
begin
  Unpack;
  if (AID < 0) or (AID >= Length(FArray)) then
    exit(nil);
  if Assigned(FBackingRecord) then
    RefreshBacking(AID);
  Result := FArray[AID];
end;

function ReadRecordElement(AType: TTopazXType; AAddress: PByte): TTopazXObject;
var
  Base: TTopazXType;
begin
  Base := AType.WithoutAlias;
  Result := TTopazXObject.New(AType.FVM, AType);
  if Base is TTopazXTypeCString then begin
    if TTopazXTypeCString(Base).Wide then
      TTopazXTypeCString(Base).UpdateValueCWideString(Result,
        PWideChar(PPointer(AAddress)^))
    else
      TTopazXTypeCString(Base).UpdateValueCString(Result,
        PChar(PPointer(AAddress)^));
  end else if Base.Kind = okPointer then
    Result.FData := PPointer(AAddress)^
  else
    AType.Assign(AAddress, Result, nil);
  Result.Collector := AType.FVM.GC;
end;

procedure TTopazXTypeArrayData.RefreshBacking(AID: SizeInt);
var
  Value: TTopazXObject;
begin
  if FBackingType.WithoutAlias is TTopazXTypeRecord then
    exit;
  Value := ReadRecordElement(FBackingType, FBackingAddress + AID * FBackingType.TypeSize);
  FHost.RemoveChild(FArray[AID]);
  FArray[AID] := Value;
  FHost.AddChild(Value);
end;

procedure TTopazXTypeArrayData.WriteBacking(AID: SizeInt; AValue: TTopazXObject);
var
  Base: TTopazXType;
  Destination: PByte;
begin
  Base := FBackingType.WithoutAlias;
  Destination := FBackingAddress + AID * FBackingType.TypeSize;
  if Base is TTopazXTypeRecord then
    TTopazXTypeRecord(Base).CopyRecordMemory(AValue.FData, Destination,
      TTopazXTypeRecordData(AValue.FTypData).ActiveField,
      TTopazXTypeRecordData(AValue.FTypData))
  else if (Base is TTopazXTypeCString) or (Base.Kind = okPointer) then begin
    if Base is TTopazXTypeCString then
      FBackingRecord.AddChild(AValue);
    PPointer(Destination)^ := AValue.FData;
  end else if Base is TTopazXTypeString then
    CopyRecordFieldValue(FBackingType, @AValue.FData, Destination)
  else if Assigned(AValue.FData) then
    Move(AValue.FData^, Destination^, FBackingType.TypeSize);
end;

procedure TTopazXTypeArrayData.Bind(ARecord: TTopazXObject; AAddress: PByte;
  AElementType: TTopazXType; ACount: SizeInt);
var
  I: SizeInt;
  Item: TTopazXObject;
begin
  Resize(0);
  SetLength(FArray, ACount);
  FHost.AddChild(ARecord);
  for I := 0 to ACount - 1 do begin
    if AElementType.WithoutAlias is TTopazXTypeRecord then begin
      Item := TTopazXObject.New(AElementType.FVM, AElementType);
      if Assigned(Item.FData) then
        FreeMem(Item.FData);
      Item.FData := AAddress + I * AElementType.TypeSize;
      TTopazXTypeRecordData(Item.FTypData).OwnsStorage := False;
      Item.AddChild(ARecord);
      Item.Collector := AElementType.FVM.GC;
    end else
      Item := ReadRecordElement(AElementType, AAddress + I * AElementType.TypeSize);
    FArray[I] := Item;
    FHost.AddChild(Item);
  end;
  FBackingRecord := ARecord;
  FBackingAddress := AAddress;
  FBackingType := AElementType;
end;

procedure TTopazXTypeArrayData.CheckResizable;
begin
  CheckMutable;
  if Assigned(FBackingRecord) then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);
end;

function TTopazXTypeArrayData.GetSize: SizeInt;
begin
  if FIsDense then
    Result := FDenseCount
  else
    Result := Length(FArray);
end;

procedure TTopazXTypeArrayData.CheckMutable;
begin
  if FFrozen then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);
end;

procedure TTopazXTypeArrayData.SetElement(AID: SizeInt;
  const AValue: TTopazXObject);
var
  Hint: SizeInt;
begin
  CheckMutable;
  Unpack;
  if (AID < 0) or (AID >= Length(FArray)) then
    exit;

  if Assigned(FBackingRecord) then begin
    WriteBacking(AID, AValue);
    RefreshBacking(AID);
    exit;
  end;

  Hint := AID;
  FHost.ReplaceChild(FArray[AID], AValue, Hint);
  FArray[AID] := AValue;
end;

constructor TTopazXTypeArrayData.Create(AObject: TTopazXObject);
begin
  inherited Create(AObject);

  FArray := nil;
  AObject.FData := @FArray;
end;

destructor TTopazXTypeArrayData.Destroy;
begin
  FFrozen := False;
  FBackingRecord := nil;
  if FIsDense then begin
    RecycleDense(FDense);
    FDenseCount := 0;
    FIsDense := False;
  end;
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
  if Assigned(FHost.Collector) and not ANewHost.IsManaged then
    ANewHost.Collector := FHost.Collector;
  Result := TTopazXTypeArrayData.Create(ANewHost);

  Unpack;
  for i := 0 to Length(FArray) - 1 do
    dat.Add(FArray[i]);
  dat.FFrozen := FFrozen;
end;

function TTopazXTypeArrayData.ExternalPointer: Pointer;
var
  tsize, i, DataSize: SizeInt;
  ElementKind: TTopazObjectKind;
  ArrayType: TTopazXTypeArray;
begin
  Result := nil;
  ArrayType := TTopazXTypeArray(FHost.FTyp.WithoutAlias);
  ElementKind := ArrayType.ArrayType.WithoutAlias.Kind;
  tsize := ArrayType.ArrayType.TypeSize;
  Unpack;
  if Length(FArray) = 0 then
    exit;

  if not (ElementKind in [okPointer, okByte..okPWideChar, okEnum, okRange,
    okRecord, okUnion]) then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);

  if (tsize <= 0) or (Length(FArray) > High(SizeInt) div tsize) then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);

  DataSize := tsize * Length(FArray);
  GetMem(Result, DataSize);
  FillChar(Result^, DataSize, 0);

  for i := 0 to Length(FArray) - 1 do
    if Assigned(FArray[i]) then
      if ElementKind in [okPChar, okPWideChar] then
        Move(FArray[i].FData, (PByte(Result) + i * tsize)^, SizeOf(Pointer))
      else if Assigned(FArray[i].FData) then
        Move(FArray[i].FData^, (PByte(Result) + i * tsize)^, tsize);
end;

procedure TTopazXTypeArrayData.Add(AObject: TTopazXObject);
begin
  CheckResizable;
  Unpack;
  SetLength(FArray, Length(FArray) + 1);
  FArray[High(FArray)] := AObject;
  FHost.AddChild(AObject);
end;

procedure TTopazXTypeArrayData.Insert(AID: SizeInt; AObject: TTopazXObject);
begin
  CheckResizable;
  Unpack;
  System.Insert(AObject, FArray, AID);
  FHost.AddChild(AObject);
end;

procedure TTopazXTypeArrayData.Remove(AID: SizeInt);
begin
  CheckResizable;
  Unpack;
  if (AID < 0) or (AID >= Length(FArray)) then
    exit;

  FHost.RemoveChild(FArray[AID]);
  System.Delete(FArray, AID, 1);
end;

procedure TTopazXTypeArrayData.Delete(AFrom, ATo: SizeInt);
var
  i: SizeInt;
begin
  CheckResizable;
  Unpack;
  if (AFrom < 0) or (AFrom >= Size) or (ATo < AFrom) then
    exit;
  if ATo >= Size then
    ATo := Length(FArray) - 1;
  if ATo - AFrom = 0 then begin
    Remove(AFrom);
    exit;
  end;

  for i := ATo downto AFrom do
    FHost.RemoveChild(FArray[i]);

  System.Delete(FArray, AFrom, ATo - AFrom + 1);
end;

procedure TTopazXTypeArrayData.Resize(ASize: SizeInt);
var
  Old, i: SizeInt;
  Obj: TTopazXObject;
  ElementType: TTopazXType;
begin
  CheckResizable;
  if ASize < 0 then exit;
  if FIsDense and (ASize = 0) then begin
    FDense := nil;
    FDenseCount := 0;
    FIsDense := False;
    exit;
  end;
  Unpack;

  if ASize <= Length(FArray) then begin
    for i := Length(FArray) - 1 downto ASize do
      FHost.RemoveChild(FArray[i]);

    SetLength(FArray, ASize);
  end else begin
    Old := Length(FArray);
    SetLength(FArray, ASize);
    ElementType := TTopazXTypeArray(FHost.FTyp.WithoutAlias).ArrayType;

    for i := Old to ASize - 1 do begin
      Obj := TTopazXObject.New(ElementType.FVM, ElementType);
      FArray[i] := Obj;
      FHost.AddChild(Obj);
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

  Unpack;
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
  FResizeFunction := nil;
  FFillFunction := nil;
  FGetFunction := nil;
  FClearFunction := nil;
  FAddFunction := nil;
  FInsertFunction := nil;
  FRemoveFunction := nil;
  FDeleteFunction := nil;
end;

destructor TTopazXTypeArray.Destroy;
begin
  FreeAndNil(FCompositionType);
  if Assigned(FGetter) then
    FGetter.Free;
  if Assigned(FSetter) then
    FSetter.Free;

  FreeAndNil(FResizeFunction);
  FreeAndNil(FFillFunction);
  FreeAndNil(FGetFunction);
  FreeAndNil(FClearFunction);
  FreeAndNil(FAddFunction);
  FreeAndNil(FInsertFunction);
  FreeAndNil(FRemoveFunction);
  FreeAndNil(FDeleteFunction);
  FreeAndNil(FSizeFunction);

  inherited Destroy;
end;

function ArrayGetter(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  ArrObj, IdObj, Obj: TTopazXObject;
  IdTyp: TTopazXTypeInteger;
  Dim, Id: SizeInt;
begin
  Result := False;
  AResult := nil;

  if Length(AArguments) < 2 then
    exit;

  ArrObj := AArguments[0];
  IdTyp := TTopazXTypeInteger(AVM.GetGlobalType(TopazInbuiltBasicHashes[okInt64]));

  for Dim := 1 to High(AArguments) do begin
    IdObj := AArguments[Dim];

    if IdObj.Typ.CompatibileWith(IdTyp) <> tclExact then
      if IdObj.PerformCast(IdTyp, Obj) then begin
        IdObj := Obj;
        IdObj.Collector := TTopazXVirtualMachine(AVM).GC;
      end else exit;

    Id := IdTyp.AsLongInteger(IdObj);
    if Id < 0 then
      Id := TTopazXTypeArrayData(ArrObj.TypData).Size - Abs(Id);

    Obj := TTopazXTypeArrayData(ArrObj.TypData).GetElement(Id);
    if not Assigned(Obj) or ((Dim < High(AArguments)) and (Obj.Typ.CurrentKind <> okArray)) then
      exit;

    if Dim < High(AArguments) then
      ArrObj := Obj
    else
      AResult := Obj;
  end;

  Result := Assigned(AResult);
end;

function ArraySetter(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  ArrObj, IdObj, EObj, Obj: TTopazXObject;
  IdTyp: TTopazXTypeInteger;
  ArrETyp: TTopazXType;
  Dim, Id: SizeInt;
begin
  Result := False;
  AResult := nil;

  if Length(AArguments) < 3 then
    exit;

  ArrObj := AArguments[0];
  TTopazXTypeArrayData(ArrObj.TypData).CheckMutable;
  IdTyp := TTopazXTypeInteger(AVM.GetGlobalType(TopazInbuiltBasicHashes[okInt64]));

  for Dim := 1 to High(AArguments) - 1 do begin
    IdObj := AArguments[Dim];

    if IdObj.Typ.CompatibileWith(IdTyp) <> tclExact then
      if IdObj.PerformCast(IdTyp, Obj) then begin
        IdObj := Obj;
        IdObj.Collector := TTopazXVirtualMachine(AVM).GC;
      end else exit;

    Id := IdTyp.AsLongInteger(IdObj);
    if Id < 0 then
      Id := TTopazXTypeArrayData(ArrObj.TypData).Size - Abs(Id);

    if Dim = High(AArguments) - 1 then begin
      EObj := AArguments[Dim + 1];
      ArrETyp := TTopazXTypeArray(ArrObj.Typ).ArrayType;

      if EObj.Typ.CompatibileWith(ArrETyp) <> tclExact then
        if EObj.PerformCast(ArrETyp, Obj) then begin
          EObj := Obj;
          EObj.Collector := TTopazXVirtualMachine(AVM).GC;
        end else exit;

      TTopazXTypeArrayData(ArrObj.TypData).SetElement(Id, EObj);
      break;
    end;

    Obj := TTopazXTypeArrayData(ArrObj.TypData).GetElement(Id);
    if not Assigned(Obj) or ((Dim < High(AArguments)) and (Obj.Typ.CurrentKind <> okArray)) then
      exit;

    ArrObj := Obj;
  end;

  Result := True;
end;

function NormalizeArrayIndex(AIndex: Int64; ASize: SizeInt;
  AAllowEnd: Boolean; out ANormalized: SizeInt): Boolean;
begin
  if AIndex < 0 then begin
    if AIndex < -Int64(ASize) then
      exit(False);
    Inc(AIndex, ASize);
  end;
  if AAllowEnd then
    Result := (AIndex >= 0) and (AIndex <= ASize)
  else
    Result := (AIndex >= 0) and (AIndex < ASize);
  if Result then
    ANormalized := AIndex;
end;

function ArrayArgumentAsInteger(AObject: TTopazXObject): Int64;
var
  Typ: TTopazXType;
begin
  Typ := AObject.Typ.WithoutAlias;

  if not (Typ is TTopazXTypeInteger) then
    raise ETopazRuntimeError.Create(recValueExpected, ['integer']);

  Result := TTopazXTypeInteger(Typ).AsLongInteger(AObject);
end;

function ArrayGet(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  ArrayType: TTopazXTypeArray;
  ArrayData: TTopazXTypeArrayData;
  Index: SizeInt;
begin
  Result := False;
  AResult := nil;

  if not (Length(AArguments) in [2, 3]) then
    exit;

  ArrayType := TTopazXTypeArray(AArguments[0].TargetType.WithoutAlias);
  ArrayData := TTopazXTypeArrayData(AArguments[0].TypData);

  if NormalizeArrayIndex(ArrayArgumentAsInteger(AArguments[1]), ArrayData.Size,
      False, Index) then
    AResult := ArrayData.GetElement(Index)
  else if Length(AArguments) = 3 then
    AResult := AArguments[2]
  else
    AResult := ArrayType.ArrayType.DefaultValue;

  Result := Assigned(AResult);
end;

function ArrayResize(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  NewSize: Int64;
begin
  Result := False;
  AResult := nil;

  if Length(AArguments) <> 2 then
    exit;

  NewSize := ArrayArgumentAsInteger(AArguments[1]);

  if (NewSize < 0) or (NewSize > High(SizeInt)) then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);

  TTopazXTypeArrayData(AArguments[0].TypData).Resize(NewSize);
  Result := True;
end;

function ArrayFill(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  ArrayData: TTopazXTypeArrayData;
  ElementType: TTopazXType;
  Value, CastValue: TTopazXObject;
  FirstIndex, LastIndex, I: SizeInt;
begin
  Result := False;
  AResult := nil;
  if not (Length(AArguments) in [2, 3, 4]) then
    exit;

  ArrayData := TTopazXTypeArrayData(AArguments[0].TypData);
  ArrayData.CheckMutable;
  ElementType := TTopazXTypeArray(AArguments[0].TargetType.WithoutAlias).ArrayType;
  Value := AArguments[1];
  if Value.Typ.CompatibileWith(ElementType) <> tclExact then begin
    if not Value.PerformCast(ElementType, CastValue) then
      exit;
    Value := CastValue;
    Value.Collector := TTopazXVirtualMachine(AVM).GC;
  end;

  if ArrayData.Size = 0 then begin
    Result := True;
    exit;
  end;

  FirstIndex := 0;
  LastIndex := ArrayData.Size - 1;
  if Length(AArguments) >= 3 then
    if not NormalizeArrayIndex(ArrayArgumentAsInteger(AArguments[2]), ArrayData.Size,
        False, FirstIndex) then
      raise ETopazRuntimeError.Create(recInvalidOperation, []);
  if Length(AArguments) = 4 then
    if not NormalizeArrayIndex(ArrayArgumentAsInteger(AArguments[3]), ArrayData.Size,
        False, LastIndex) then
      raise ETopazRuntimeError.Create(recInvalidOperation, []);
  if FirstIndex > LastIndex then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);

  for I := FirstIndex to LastIndex do
    ArrayData.SetElement(I, Value);
  Result := True;
end;

function ArrayClear(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  Result := Length(AArguments) = 1;
  AResult := nil;

  if Result then
    TTopazXTypeArrayData(AArguments[0].TypData).Clear;
end;

function ArrayAdd(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  ArrayType: TTopazXTypeArray;
  Value, CastValue: TTopazXObject;
begin
  Result := False;
  AResult := nil;

  if Length(AArguments) <> 2 then
    exit;

  ArrayType := TTopazXTypeArray(AArguments[0].TargetType.WithoutAlias);
  TTopazXTypeArrayData(AArguments[0].TypData).CheckMutable;
  Value := AArguments[1];

  if not (ArrayType.ArrayType.IsAuto and
    (Value.Typ.WithoutAlias.Kind in [okInstance, okEvent, okFunctionOverloads, okTask, okMap, okArray])) and
    (Value.Typ.CompatibileWith(ArrayType.ArrayType) <> tclExact) then begin
    if not Value.PerformCast(ArrayType.ArrayType, CastValue) then
      exit;
    Value := CastValue;
    Value.Collector := TTopazXVirtualMachine(AVM).GC;
  end;

  TTopazXTypeArrayData(AArguments[0].TypData).Add(Value);
  Result := True;
end;

function ArrayInsert(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  ArrayType: TTopazXTypeArray;
  ArrayData: TTopazXTypeArrayData;
  Value, CastValue: TTopazXObject;
  Index: SizeInt;
begin
  Result := False;
  AResult := nil;

  if Length(AArguments) <> 3 then
    exit;

  ArrayType := TTopazXTypeArray(AArguments[0].TargetType.WithoutAlias);
  ArrayData := TTopazXTypeArrayData(AArguments[0].TypData);

  if not NormalizeArrayIndex(ArrayArgumentAsInteger(AArguments[1]), ArrayData.Size,
      True, Index) then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);

  Value := AArguments[2];

  if not (ArrayType.ArrayType.IsAuto and
    (Value.Typ.WithoutAlias.Kind in [okInstance, okEvent, okFunctionOverloads, okTask, okMap, okArray])) and
    (Value.Typ.CompatibileWith(ArrayType.ArrayType) <> tclExact) then begin
    if not Value.PerformCast(ArrayType.ArrayType, CastValue) then
      exit;
    Value := CastValue;
    Value.Collector := TTopazXVirtualMachine(AVM).GC;
  end;

  ArrayData.Insert(Index, Value);
  Result := True;
end;

function ArrayRemove(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  ArrayData: TTopazXTypeArrayData;
  Index: SizeInt;
begin
  Result := False;
  AResult := nil;

  if Length(AArguments) <> 2 then
    exit;

  ArrayData := TTopazXTypeArrayData(AArguments[0].TypData);

  if not NormalizeArrayIndex(ArrayArgumentAsInteger(AArguments[1]), ArrayData.Size, False, Index) then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);

  ArrayData.Remove(Index);
  Result := True;
end;

function ArrayDelete(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  ArrayData: TTopazXTypeArrayData;
  FirstIndex, LastIndex: SizeInt;
begin
  Result := False;
  AResult := nil;

  if Length(AArguments) <> 3 then
    exit;

  ArrayData := TTopazXTypeArrayData(AArguments[0].TypData);

  if not NormalizeArrayIndex(ArrayArgumentAsInteger(AArguments[1]), ArrayData.Size,
      False, FirstIndex) or
     not NormalizeArrayIndex(ArrayArgumentAsInteger(AArguments[2]), ArrayData.Size,
      False, LastIndex) or (FirstIndex > LastIndex) then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);

  ArrayData.Delete(FirstIndex, LastIndex);
  Result := True;
end;

function ArraySize(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  ArrayData: TTopazXTypeArrayData;
  FirstIndex, LastIndex: SizeInt;
begin
  Result := False;
  AResult := nil;

  if Length(AArguments) <> 1 then
    exit;

  ArrayData := TTopazXTypeArrayData(AArguments[0].TypData);
  AResult := TTopazXTypeInteger(TTopazXVirtualMachine(AVM).GetGlobalType(
    TopazInbuiltBasicHashes[okInt64])).CreateObjectLong(Int64(ArrayData.Size));
  Result := True;
end;

function CreateArrayMethodOverload(const AName: TTopazSourceString;
  ACallback: TTopazXFunctionOverloadCodePtr; AReturnType: TTopazXType;
  const AParamNames: array of TTopazSourceString;
  const AParamTypes: array of TTopazXType): TTopazXFunctionOverload;
var
  Proto: TTopazFunctionPrototype;
  I: SizeInt;
begin
  Proto := Default(TTopazFunctionPrototype);
  Proto.ReturnXType := AReturnType;
  Proto.Flags := [fpfInbuilt, fpfMethod, fpfPublic];

  for I := 0 to High(AParamNames) do
    Proto.AddParam(AParamNames[I],
      TTopazFunctionPrototypeParamProperty.Create(Pointer(AParamTypes[I]),
        prfConst));

  Proto.UpdateHash;
  Result := TTopazXFunctionInbuiltOverload.Create(ACallback, AName);
  Result.Prototype := Proto;
end;

function CreateArrayMethod(const AName: TTopazSourceString;
  ACallback: TTopazXFunctionOverloadCodePtr; AReturnType: TTopazXType;
  const AParamNames: array of TTopazSourceString;
  const AParamTypes: array of TTopazXType): TTopazXFunction;
begin
  Result := TTopazXFunction.Create(AName);
  Result.Overloads.Add(CreateArrayMethodOverload(AName, ACallback,
    AReturnType, AParamNames, AParamTypes));
end;

procedure TTopazXTypeArray.Setup;
var
  Proto: TTopazFunctionPrototype;
  IntegerType: TTopazXType;
begin
  Proto := Default(TTopazFunctionPrototype);
  Proto.ReturnXType := FArrayType;
  Proto.Flags := [fpfInbuilt, fpfMethod, fpfVariadic];
  Proto.AddParam('INDEX', TTopazFunctionPrototypeParamProperty.Create(FVM.GetGlobalType(TopazInbuiltBasicHashes[okInt64]), prfConst));
  Proto.UpdateHash;

  FGetter := TTopazXFunctionInbuiltOverload.Create(@ArrayGetter, Name + '[INDEX...]');
  FGetter.Prototype := Proto;

  FSetter := TTopazXFunctionInbuiltOverload.Create(@ArraySetter, Name + '(INDEX..., VALUE)');
  Proto.AddParam('VALUE', TTopazFunctionPrototypeParamProperty.Create(FArrayType, prfConst));
  Proto.ReturnXType := nil;
  Proto.UpdateHash;
  FSetter.Prototype := Proto;

  IntegerType := TTopazXType(
    FVM.GetGlobalType(TopazInbuiltBasicHashes[okInt64]));
  FResizeFunction := CreateArrayMethod('RESIZE', @ArrayResize, nil,
    ['SIZE'], [IntegerType]);
  FFillFunction := CreateArrayMethod('FILL', @ArrayFill, nil,
    ['VALUE'], [FArrayType]);
  FFillFunction.Overloads.Add(CreateArrayMethodOverload('FILL', @ArrayFill,
    nil, ['VALUE', 'START'], [FArrayType, IntegerType]));
  FFillFunction.Overloads.Add(CreateArrayMethodOverload('FILL', @ArrayFill,
    nil, ['VALUE', 'START', 'END'], [FArrayType, IntegerType, IntegerType]));
  FGetFunction := CreateArrayMethod('GET', @ArrayGet, FArrayType,
    ['INDEX'], [IntegerType]);
  FGetFunction.Overloads.Add(CreateArrayMethodOverload('GET', @ArrayGet,
    FArrayType, ['INDEX', 'DEFAULT'], [IntegerType, FArrayType]));
  FClearFunction := CreateArrayMethod('CLEAR', @ArrayClear, nil, [], []);
  FAddFunction := CreateArrayMethod('ADD', @ArrayAdd, nil,
    ['VALUE'], [FArrayType]);
  FInsertFunction := CreateArrayMethod('INSERT', @ArrayInsert, nil,
    ['INDEX', 'VALUE'], [IntegerType, FArrayType]);
  FRemoveFunction := CreateArrayMethod('REMOVE', @ArrayRemove, nil,
    ['INDEX'], [IntegerType]);
  FDeleteFunction := CreateArrayMethod('DELETE', @ArrayDelete, nil,
    ['START', 'END'], [IntegerType, IntegerType]);
  FSizeFunction := CreateArrayMethod('SIZE', @ArraySize, FVM.BasicTypeByKind(okInt64), [], []);
end;

function TTopazXTypeArray.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(FVM, Self);
end;

function TTopazXTypeArray.CompatibileWith(const AType: TTopazXType):
  TTopazXTypeCompabilityLevel;
var
  Target: TTopazXType;
  SourceTypeName, TargetTypeName: TTopazSourceString;

  function IsGPUAggregateType(const AName: TTopazSourceString): Boolean;
  begin
    case TopazUpperCase(AName) of
      'INTEGER2', 'INTEGER3', 'INTEGER4',
      'SINGLE2', 'SINGLE3', 'SINGLE4',
      'DOUBLE2', 'DOUBLE3', 'DOUBLE4',
      'INTEGER2X2', 'INTEGER3X3', 'INTEGER4X4',
      'SINGLE2X2', 'SINGLE3X3', 'SINGLE4X4',
      'DOUBLE2X2', 'DOUBLE3X3', 'DOUBLE4X4':
        Result := True;
      else
        Result := False;
    end;
  end;
begin
  Target := AType.WithoutAlias;
  if Kind = Target.Kind then begin
    SourceTypeName := Name;
    TargetTypeName := Target.Name;
    if (IsGPUAggregateType(SourceTypeName) or
        IsGPUAggregateType(TargetTypeName)) and
       (TopazUpperCase(SourceTypeName) <> TopazUpperCase(TargetTypeName)) then begin
      Result := tclDifferent;
      Exit;
    end;
    Result := FArrayType.CompatibileWith(TTopazXTypeArray(Target).FArrayType);
    if (Result = tclDifferent) and ((FArrayType.Kind = okAuto) or
      (TTopazXTypeArray(Target).FArrayType.Kind = okAuto)) then
      Result := tclSimilar;
  end else
    Result := tclDifferent;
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
  AFree := Assigned(Result);
end;

function TTopazXTypeArray.TypeSize: SizeInt;
begin
  Result := SizeOf(Pointer);
end;

function TTopazXTypeArray.Cast(AObject: TTopazXObject; AType: TTopazXType; out
  ACasted: TTopazXObject): Boolean;
var
  I: SizeInt;
  SArrDt, CArrDt: TTopazXTypeArrayData;
  Obj: TTopazXObject;
begin
  AType := AType.WithoutAlias;
  Result := AType.Kind = okArray;
  ACasted := nil;

  if not Result then
    exit;

  ACasted := TTopazXObject.New(FVM, AType);
  SArrDt := TTopazXTypeArrayData(AObject.FTypData);
  CArrDt := TTopazXTypeArrayData(ACasted.FTypData);

  for I := 0 to SArrDt.Size-1 do begin
    if SArrDt[I].Typ.CompatibileWith(TTopazXTypeArray(AType).FArrayType) <> tclExact then begin
      if not SArrDt[I].PerformCast(TTopazXTypeArray(AType).FArrayType, Obj) then
        Obj := TTopazXTypeArray(AType).FArrayType.DefaultValue;
    end else Obj := SArrDt[I];

    Obj.Collector := FVM.GC;
    CArrDt.Add(Obj);
  end;

  CArrDt.Frozen := SArrDt.Frozen;
end;

function TTopazXTypeArray.ObjectHash(AObject: TTopazXObject): UInt64;
begin
  Result := TopazHash(AObject.FData, SizeOf(TTopazXObject) * TTopazXTypeArrayData(AObject.TypData).Size);
end;

function TTopazXTypeArray.GetMember(ABase: TTopazXObject;
  const ANameHash: UInt32; AState: Pointer): TTopazXObject;
var
  MethodIndex: SizeInt;
begin
  if ANameHash = TopazXHashResize then
    exit(FResizeFunction.OverloadsObject(FVM));
  if ANameHash = TopazXHashFill then
    exit(FFillFunction.OverloadsObject(FVM));
  if ANameHash = TopazXHashGet then
    exit(FGetFunction.OverloadsObject(FVM));
  if ANameHash = TopazXHashClear then
    exit(FClearFunction.OverloadsObject(FVM));
  if ANameHash = TopazXHashAdd then
    exit(FAddFunction.OverloadsObject(FVM));
  if ANameHash = TopazXHashInsert then
    exit(FInsertFunction.OverloadsObject(FVM));
  if ANameHash = TopazXHashRemove then
    exit(FRemoveFunction.OverloadsObject(FVM));
  if ANameHash = TopazXHashDelete then
    exit(FDeleteFunction.OverloadsObject(FVM));
  if ANameHash = TopazXHashSize then
    exit(FSizeFunction.OverloadsObject(FVM));

  MethodIndex := CompositionType.Methods.GetMethodIndex(ANameHash);
  if MethodIndex >= 0 then
    exit(CompositionType.Methods[MethodIndex].OverloadsObject(FVM));

  Result := inherited GetMember(ABase, ANameHash, AState);
end;

function TTopazXTypeArray.GetCompositionType: TTopazXTypeComponent;
begin
  if not Assigned(FCompositionType) then
    FCompositionType := TTopazXTypeComponent(CreateArrayOperations(FVM, Self));
  Result := FCompositionType;
end;

function TTopazXTypeArray.GetPropertyIndexer(ABase: TTopazXObject; AGetter:
  Boolean): TTopazXFunctionOverload;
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
  ArrDt: TTopazXTypeArrayData;
  Obj: TTopazXObject;
  I: SizeInt;
begin
  if not Assigned(AObject) or (Length(AItems) < 1) then
    exit;

  ArrDt := TTopazXTypeArrayData(AObject.TypData);
  ArrDt.Resize(0);
  ArrDt.Unpack;
  SetLength(ArrDt.FArray, Length(AItems));

  for I := 0 to High(AItems) do begin
    if not (FArrayType.IsAuto and (AItems[I].Typ.WithoutAlias.Kind in [okInstance, okEvent, okFunctionOverloads, okTask, okMap, okArray])) and
      (AItems[I].Typ.CompatibileWith(FArrayType) <> tclExact) then begin
      if not AItems[I].PerformCast(FArrayType, Obj) then begin
        Obj := FArrayType.DefaultValue;
        Obj.Collector := FVM.GC;
      end
    end else Obj := AItems[I];

    ArrDt.FArray[I] := Obj;
    ArrDt.FHost.AddChild(Obj);
  end;
end;

{ TTopazXTypeMapDataEntry }

procedure TTopazXTypeMapDataEntry.Connect(AHost: TTopazXObject);
begin
  if Assigned(Key) then
    AHost.AddChild(Key);
  if Assigned(Value) then
    AHost.AddChild(Value);
end;

procedure TTopazXTypeMapDataEntry.Disconnect(AHost: TTopazXObject);
begin
  if Assigned(Key) then
    AHost.RemoveChild(Key);
  if Assigned(Value) then
    AHost.RemoveChild(Value);

  Key := nil;
  Value := nil;
end;

{ TTopazXTypeMapData }

function TTopazXTypeMapData.GetIndex(AObject: TTopazXObject): SizeInt;
begin
  if not Assigned(AObject) then
    Result := -1
  else if FAutoKeys then
    Result := AutoKeyHash(AObject) and (FCapacity - 1)
  else
    Result := AObject.Typ.ObjectHash(AObject) and (FCapacity - 1);
end;

function TTopazXTypeMapData.AutoKeyHash(AObject: TTopazXObject): UInt64;
var
  Typ: TTopazXType;
  Seen: TTopazXObjectArray = nil;

  function TextHash: UInt64;
  var
    Text: UnicodeString;
  begin
    Text := Typ.AsString(AObject, Seen);
    Result := TopazHash(Pointer(Text), ByteLength(Text));
  end;

  function IntegerHash(AValue: Int64): UInt64;
  begin
    Result := TopazHash(@AValue, SizeOf(AValue));
  end;

  function RealHash(AValue: Double): UInt64;
  begin
    if not (IsNan(AValue) or IsInfinite(AValue)) and (Abs(AValue) < 9.2e18) and
      (Frac(AValue) = 0) then
      Result := IntegerHash(Trunc(AValue))
    else
      Result := TopazHash(@AValue, SizeOf(AValue));
  end;

begin
  Typ := AObject.Typ;
  if (AObject.FTypData is TTopazXTypeAutoData) and
    Assigned(TTopazXTypeAutoData(AObject.FTypData).Typ) then
    Typ := TTopazXTypeAutoData(AObject.FTypData).Typ;
  Typ := Typ.WithoutAlias;

  case Typ.Kind of
    okChar, okWideChar, okAnsiString, okWideString, okRawByteString,
    okUnicodeString, okPChar, okPWideChar:
      Result := TextHash;
    okByte, okWord, okLongWord, okQWord:
      Result := IntegerHash(Int64(TTopazXTypeNatural(Typ).AsLongNatural(AObject)));
    okShortInt, okSmallInt, okLongInt, okInt64:
      Result := IntegerHash(TTopazXTypeInteger(Typ).AsLongInteger(AObject));
    okSingle, okDouble, okCurrency:
      Result := RealHash(TTopazXTypeFloat(Typ).AsDouble(AObject));
    okRange:
      if (Typ is TTopazXTypeStringRange) or (Typ is TTopazXTypeCharRange) then
        Result := TextHash
      else if Typ is TTopazXTypeIntegerRange then
        Result := IntegerHash(TTopazXTypeIntegerRange(Typ).AsValue(AObject))
      else
        Result := AObject.Typ.ObjectHash(AObject);
    else
      Result := AObject.Typ.ObjectHash(AObject);
  end;
end;

function TTopazXTypeMapData.GetElement(const AKey: TTopazXObject): TTopazXObject;
var
  Id, Dist: SizeInt;
begin
  Result := nil;
  Id := GetIndex(AKey);
  Dist := 0;

  if Id < 0 then
    exit;

  while Assigned(FEntries[Id].Key) do begin
    if (FEntries[Id].Distance < Dist) then
      exit(nil);

    if FEntries[Id].Key.Compare(AKey) = 0 then
      exit(FEntries[Id].Value);

    Id := (Id + 1) and (FCapacity - 1);
    Inc(Dist);
  end;
end;

procedure TTopazXTypeMapData.SetElement(const AKey: TTopazXObject; AValue:
  TTopazXObject);
var
  Id: SizeInt;
  CurE, TmpE: TTopazXTypeMapDataEntry;
begin
  if not Assigned(AKey) or not Assigned(AValue) then
    exit;

  if (FLength * 100 div FCapacity) >= 85 then
    Resize;

  Id := GetIndex(AKey);

  with CurE do begin
    Key := AKey;
    Value := AValue;
    Distance := 0;
    ChildHint := -1;
    Connect(FHost);
  end;

  while CurE.Distance < FCapacity do begin
    if not Assigned(FEntries[Id].Key) then begin
      FEntries[Id] := CurE;
      Inc(FLength);
      exit;
    end;

    if FEntries[Id].Key.Compare(AKey) = 0 then begin
      FHost.ReplaceChild(FEntries[Id].Value, AValue, FEntries[Id].ChildHint);
      FEntries[Id].Value := AValue;
      exit;
    end;

    if FEntries[Id].Distance < CurE.Distance then begin
      TmpE := FEntries[Id];
      FEntries[Id] := CurE;
      CurE := TmpE;
    end;

    Id := (Id + 1) and (FCapacity - 1);
    Inc(CurE.Distance);
  end;
end;

constructor TTopazXTypeMapData.Create(AObject: TTopazXObject);
begin
  inherited Create(AObject);

  FCapacity := 16;
  FLength := 0;
  SetLength(FEntries, FCapacity);
  FFrozen := False;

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
  Dt: TTopazXTypeMapData absolute Result;
  I: SizeInt;
begin
  Result := TTopazXTypeMapData.Create(ANewHost);
  Dt.FAutoKeys := FAutoKeys;

  for I := 0 to System.Length(FEntries) - 1 do
    if Assigned(FEntries[I].Key) then
      Dt[FEntries[I].Key] := FEntries[I].Value;
end;

procedure TTopazXTypeMapData.Clear;
var
  I: SizeInt;
begin
  for I := 0 to High(FEntries) do begin
    if Assigned(FEntries[I].Key) then
      FEntries[I].Disconnect(FHost);

    FEntries[I].Key := nil;
    FEntries[I].Value := nil;
    FEntries[I].Distance := 0;
  end;

  FLength := 0;
end;

procedure TTopazXTypeMapData.Resize;
var
  I, Id: SizeInt;
  E, Tmp: TTopazXTypeMapDataEntry;
  OldEntries: TTopazXTypeMapDataEntries;
begin
  OldEntries := FEntries;
  FCapacity *= 2;
  SetLength(FEntries, FCapacity);
  FillChar(FEntries[0], FCapacity * SizeOf(TTopazXTypeMapDataEntry), 0);
  FLength := 0;

  for I := 0 to High(OldEntries) do begin
    if not Assigned(OldEntries[I].Key) then
      continue;

    E := OldEntries[I];
    Id := GetIndex(E.Key);
    E.Distance := 0;

    while E.Distance < FCapacity do begin
      if not Assigned(FEntries[Id].Key) then begin
        FEntries[Id] := E;
        Inc(FLength);
        break;
      end;

      if FEntries[Id].Distance < E.Distance then begin
        Tmp := FEntries[Id];
        FEntries[Id] := E;
        E := Tmp;
      end;

      Id := (Id + 1) and (FCapacity - 1);
      Inc(E.Distance);
    end;
  end;
end;

procedure TTopazXTypeMapData.Remove(AKey: TTopazXObject);
var
  Id, Next: SizeInt;
begin
  Id := GetIndex(AKey);

  if Id < 0 then
    exit;

  while Assigned(FEntries[Id].Key) do begin
    if FEntries[Id].Key.Compare(AKey) = 0 then begin
      FEntries[Id].Disconnect(FHost);
      FEntries[Id].Key := nil;
      FEntries[Id].Value := nil;
      FEntries[Id].Distance := 0;
      Dec(FLength);

      Next := (Id + 1) and (FCapacity - 1);
      while Assigned(FEntries[Next].Key) and (FEntries[Next].Distance > 0) do begin
        FEntries[Id] := FEntries[Next];
        Dec(FEntries[Id].Distance);
        FEntries[Next].Key := nil;
        FEntries[Next].Value := nil;
        FEntries[Next].Distance := 0;

        Id := Next;
        Next := (Id + 1) and (FCapacity - 1);
      end;

      exit;
    end;

    Id := (Id + 1) and (FCapacity - 1);
  end;
end;

function TTopazXTypeMapData.AsString(var ASeen: TTopazXObjectArray):
  UnicodeString;
var
  I: SizeInt;
  Cnt: SizeInt = 0;
begin
  if IsObjectSeen(FHost, ASeen) then
    exit('#[...]');

  SetLength(ASeen, System.Length(ASeen) + 1);
  ASeen[High(ASeen)] := FHost;

  Result := '#[';

  for I := 0 to System.Length(FEntries) - 1 do begin
    if not Assigned(FEntries[I].Key) or not Assigned(FEntries[I].Value) then
      continue;

    if FEntries[I].Key.CoreObjectKind in [okChar..okPWideChar] then
      Result += '`';
    Result += FEntries[I].Key.AsString(ASeen);
    if FEntries[I].Key.CoreObjectKind in [okChar..okPWideChar] then
      Result += '`';

    Result += ': ';

    if FEntries[I].Value.CoreObjectKind in [okChar..okPWideChar] then
      Result += '`';
    Result += FEntries[I].Value.AsString(ASeen);
    if FEntries[I].Value.CoreObjectKind in [okChar..okPWideChar] then
      Result += '`';

    Cnt += 1;

    if Cnt < FLength then
      Result += ', ';
  end;

  Result += ']';

  for I := Low(ASeen) to High(ASeen) do begin
    Delete(ASeen, I, 1);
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
  MapObj, IdObj, Obj: TTopazXObject;
  IdTyp: TTopazXType;
begin
  Result := False;
  AResult := nil;

  if Length(AArguments) <> 2 then
    exit;

  MapObj := AArguments[0];
  IdTyp := TTopazXTypeMap(MapObj.TargetType).KeyType;
  IdObj := AArguments[1];

  if IdObj.Typ.CompatibileWith(IdTyp) <> tclExact then
    if IdObj.PerformCast(IdTyp, Obj) then begin
      IdObj := Obj;
      IdObj.Collector := TTopazXVirtualMachine(AVM).GC;
    end else exit;

  AResult := TTopazXTypeMapData(MapObj.TypData).GetElement(IdObj);
  Result := Assigned(AResult);
end;

function MapSetter(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  MapObj, IdObj, ValObj, Obj: TTopazXObject;
  Typ: TTopazXType;
begin
  Result := False;
  AResult := nil;

  if Length(AArguments) <> 3 then
    exit;

  MapObj := AArguments[0];
  Typ := TTopazXTypeMap(MapObj.TargetType).KeyType;
  IdObj := AArguments[1];
  ValObj := AArguments[2];

  if IdObj.Typ.CompatibileWith(Typ) <> tclExact then
    if IdObj.PerformCast(Typ, Obj) then begin
      IdObj := Obj;
      IdObj.Collector := TTopazXVirtualMachine(AVM).GC;
    end else exit;

  Typ := TTopazXTypeMap(MapObj.TargetType).ValueType;

  if not (Typ.IsAuto and
    (ValObj.Typ.WithoutAlias.Kind in [okInstance, okEvent, okFunctionOverloads, okTask])) and
    (ValObj.Typ.CompatibileWith(Typ) <> tclExact) then
    if ValObj.PerformCast(Typ, Obj) then begin
      ValObj := Obj;
      ValObj.Collector := TTopazXVirtualMachine(AVM).GC;
    end else exit;

  TTopazXTypeMapData(MapObj.TypData).SetElement(IdObj, ValObj);
  Result := True;
end;

procedure TTopazXTypeMap.Setup;
var
  Proto: TTopazFunctionPrototype;
begin
  Proto := Default(TTopazFunctionPrototype);
  Proto.ReturnXType := FValueType;
  Proto.Flags := [fpfInbuilt, fpfMethod];
  Proto.AddParam('INDEX', TTopazFunctionPrototypeParamProperty.Create(FKeyType, prfConst));
  Proto.UpdateHash;

  FGetter := TTopazXFunctionInbuiltOverload.Create(@MapGetter, Name + '[KEY]');
  FGetter.Prototype := Proto;

  FSetter := TTopazXFunctionInbuiltOverload.Create(@MapSetter, Name + '(KEY, VALUE)');
  Proto.AddParam('VALUE', TTopazFunctionPrototypeParamProperty.Create(FValueType, prfConst));
  Proto.ReturnXType := nil;
  Proto.UpdateHash;
  FSetter.Prototype := Proto;
end;

function TTopazXTypeMap.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(FVM, Self);
end;

function TTopazXTypeMap.CompatibileWith(const AType: TTopazXType):
  TTopazXTypeCompabilityLevel;

  function PartLevel(ASource, ATarget: TTopazXType): TTopazXTypeCompabilityLevel;
  begin
    Result := ASource.CompatibileWith(ATarget);
    if (Result <> tclExact) and (ASource.IsAuto or ATarget.IsAuto) then
      Result := tclSimilar;
  end;

var
  Target: TTopazXType;
  KeyLevel, ValueLevel: TTopazXTypeCompabilityLevel;
begin
  Result := tclDifferent;
  Target := AType.WithoutAlias;
  if Kind <> Target.Kind then
    exit;

  KeyLevel := PartLevel(FKeyType, TTopazXTypeMap(Target).FKeyType);
  ValueLevel := PartLevel(FValueType, TTopazXTypeMap(Target).FValueType);

  if (KeyLevel = tclExact) and (ValueLevel = tclExact) then
    Result := tclExact
  else if ((KeyLevel = tclExact) or FKeyType.IsAuto or
      TTopazXTypeMap(Target).FKeyType.IsAuto) and
    ((ValueLevel = tclExact) or FValueType.IsAuto or
      TTopazXTypeMap(Target).FValueType.IsAuto) then
    Result := tclSimilar;
end;

function TTopazXTypeMap.IsUntyped: Boolean;
begin
  Result := FKeyType.IsAuto and FValueType.IsAuto;
end;

function TTopazXTypeMap.Cast(AObject: TTopazXObject; AType: TTopazXType; out
  ACasted: TTopazXObject): Boolean;

  function Convert(AItem: TTopazXObject; ATarget: TTopazXType;
    out AConverted: TTopazXObject): Boolean;
  begin
    AConverted := AItem;
    Result := AItem.Typ.CompatibileWith(ATarget) = tclExact;
    if Result then
      exit;

    Result := AItem.PerformCast(ATarget, AConverted);
    if Result then
      AConverted.Collector := FVM.GC;
  end;

var
  Target: TTopazXTypeMap;
  Source, Destination: TTopazXTypeMapData;
  Key, Value: TTopazXObject;
  I: SizeInt;
begin
  ACasted := nil;
  Result := False;

  if CompatibileWith(AType) = tclDifferent then
    exit;

  if CompatibileWith(AType) = tclExact then begin
    ACasted := AObject;
    exit(True);
  end;

  Target := TTopazXTypeMap(AType.WithoutAlias);
  ACasted := TTopazXObject.New(FVM, Target);
  Source := TTopazXTypeMapData(AObject.FTypData);
  Destination := TTopazXTypeMapData(ACasted.FTypData);

  for I := 0 to High(Source.Entries) do
    if Assigned(Source.Entries[I].Key) then begin
      if not Convert(Source.Entries[I].Key, Target.FKeyType, Key) or
         not Convert(Source.Entries[I].Value, Target.FValueType, Value) then begin
        ACasted := nil;
        exit;
      end;
      Destination[Key] := Value;
    end;

  Destination.Frozen := Source.Frozen;
  Result := True;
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
  TTopazXTypeMapData(AObject.TypData).FAutoKeys := FKeyType.IsAuto;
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

function TTopazXTypeMap.GetPropertyIndexer(ABase: TTopazXObject; AGetter:
  Boolean): TTopazXFunctionOverload;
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
  MapDt: TTopazXTypeMapData;
  I: SizeInt = 0;
  Obj, ObjK, ObjV: TTopazXObject;
begin
  if not Assigned(AObject) or (Length(AItems) < 1) or (Length(AItems) mod 2 <> 0) then
    exit;

  MapDt := TTopazXTypeMapData(AObject.TypData);

  while I < Length(AItems) do begin
    ObjK := AItems[I];
    ObjV := AItems[I + 1];

    if ObjK.Typ.CompatibileWith(FKeyType) <> tclExact then begin
      if ObjK.PerformCast(FKeyType, Obj) then
        ObjK := Obj
      else
        ObjK := FKeyType.DefaultValue;

      AObject.RemoveChild(AItems[I]);
    end;

    if not (FValueType.IsAuto and
      (ObjV.Typ.WithoutAlias.Kind in [okInstance, okEvent, okFunctionOverloads, okTask])) and
      (ObjV.Typ.CompatibileWith(FValueType) <> tclExact) then begin
      if ObjV.PerformCast(FValueType, Obj) then
        ObjV := Obj
      else
        ObjV := FValueType.DefaultValue;

      AObject.RemoveChild(AItems[I + 1]);
    end;

    MapDt.SetElement(ObjK, ObjV);
    I += 2;
  end;
end;

{ TTopazXTypePointer }

constructor TTopazXTypePointer.Create;
begin
  inherited Create;

  FKind := okPointer;
end;

function TTopazXTypePointer.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(FVM, Self);
end;

function TTopazXTypePointer.CompatibileWith(const AType: TTopazXType):
  TTopazXTypeCompabilityLevel;
begin
  if Kind = AType.WithoutAlias.Kind then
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

{ TTopazXTypeFunctionOverloads }

constructor TTopazXTypeFunctionOverloads.Create;
begin
  inherited Create;

  FKind := okFunctionOverloads;
end;

function TTopazXTypeFunctionOverloads.CompatibileWith(const AType: TTopazXType)
  : TTopazXTypeCompabilityLevel;
begin
  if AType.CurrentKind = okFunctionOverloads then
    Result := tclExact
  else
    Result := tclDifferent;
end;

function TTopazXTypeFunctionOverloads.AsString(AObject: TTopazXObject; var ASeen
  : TTopazXObjectArray): UnicodeString;
begin
  Result := '';
end;

function TTopazXTypeFunctionOverloads.Name: TTopazSourceString;
begin
  Result := inherited Name;

  if Result = '' then
    Result := '!FUNCTIONOVERLOADS';
end;

procedure TTopazXTypeFunctionOverloads.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.FData := nil;
end;

function TTopazXTypeFunctionOverloads.TypeSize: SizeInt;
begin
  Result := SizeOf(Pointer);
end;

function TTopazXTypeFunctionOverloads.IsDeclarable: Boolean;
begin
  Result := False;
end;

function TTopazXTypeFunctionOverloads.Cast(AObject: TTopazXObject;
  AType: TTopazXType; out ACasted: TTopazXObject): Boolean;
var
  Overloads: TTopazXFunctionOverloads;
  CallbackOverload: TTopazXFunctionCallbackPointerOverload;
begin
  Result := False;
  ACasted := nil;
  if (AType.CurrentKind <> okPointer) or not Assigned(AObject.FData) then
    exit;
  Overloads := TTopazXFunctionOverloads(AObject.FData);
  if (Overloads.Count <> 1) or
     not (Overloads[0] is TTopazXFunctionCallbackPointerOverload) then
    exit;
  CallbackOverload :=
    TTopazXFunctionCallbackPointerOverload(Overloads[0]);
  ACasted := TTopazXObject.New(FVM, AType);
  ACasted.FData := CallbackOverload.ExtHandle;
  ACasted.Collector := AObject.Collector;
  Result := True;
end;

function TTopazXTypeFunctionOverloads.CreateObject(const AOverloads:
  TTopazXFunctionOverloads): TTopazXObject;
begin
  Result := TTopazXStaticObject.Create(Self);
  Result.FData := AOverloads;
  Result.IsLiteral := False;
end;

{ TTopazXTypeEventItem }

constructor TTopazXTypeEventItem.Create(AFunc: TTopazXFunctionOverload;
  AAnonymous: Boolean);
begin
  Func := AFunc;
  Anonymous := AAnonymous;
end;

class operator TTopazXTypeEventItem. = (A, B: TTopazXTypeEventItem): Boolean;
begin
  Result := A.Func = B.Func;
end;

{ TTopazXTypeEventList }

procedure TTopazXTypeEventList.ElementFree(var AElement: TTopazXTypeEventItem);
begin
  if not Assigned(AElement.Func) or not AElement.Anonymous then
    exit;

  AElement.Func.Free;
  AElement.Func := nil;
end;

constructor TTopazXTypeEventList.Create;
begin
  inherited Create(@ElementFree);
end;

{ TTopazXTypeEvent }

constructor TTopazXTypeEvent.Create(APrototype: TTopazFunctionPrototype);
begin
  inherited Create;

  FKind := okEvent;

  FPrototype := APrototype;
end;

function HandlerFitsEvent(const AEvent, AHandler: TTopazFunctionPrototype): Boolean;
var
  I: SizeInt;
begin
  Result := AEvent.Equals(AHandler);
  if Result or (Length(AHandler.Params.Properties) >= Length(AEvent.Params.Properties)) then
    exit;
  if (AHandler.Flags <> AEvent.Flags) or (AHandler.ReturnXType <> AEvent.ReturnXType) then
    exit;
  for I := 0 to High(AHandler.Params.Properties) do
    if (AHandler.Params.Properties[I].XType <> AEvent.Params.Properties[I].XType) or
      (AHandler.Params.Properties[I].RefType <> AEvent.Params.Properties[I].RefType) then
      exit;
  Result := True;
end;

function XEventPlusEvent(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := TTopazXTypeEvent(AArguments[0].Typ.WithoutAlias).Add(AArguments[0], AArguments[1]);
end;

function XEventPlusOverloads(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := TTopazXTypeEvent(AArguments[0].Typ.WithoutAlias).Add(AArguments[0], AArguments[1]);
end;

function XOverloadsPlusEvent(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := TTopazXTypeEvent(AArguments[1].Typ.WithoutAlias).Add(AArguments[1], AArguments[0]);
end;

procedure TTopazXTypeEvent.Setup;
var
  Proto: TTopazFunctionPrototype;
begin

end;

function TTopazXTypeEvent.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(FVM, Self);
end;

function TTopazXTypeEvent.CompatibileWith(const AType: TTopazXType
  ): TTopazXTypeCompabilityLevel;
begin
  if (AType.CurrentKind = okEvent) and TTopazXTypeEvent(AType.WithoutAlias).Prototype.Equals(FPrototype) then
    Result := tclExact
  else if (AType.CurrentKind = okEvent) and
    HandlerFitsEvent(TTopazXTypeEvent(AType.WithoutAlias).Prototype, FPrototype) then
    Result := tclSimilar
  else
    Result := tclDifferent;
end;

procedure TTopazXTypeEvent.InitializeObject(AObject: TTopazXObject);
begin
  AObject.FData := TTopazXTypeEventList.Create();
end;

procedure TTopazXTypeEvent.FinalizeObject(AObject: TTopazXObject);
begin
  if Assigned(AObject.FData) then
    TTopazXTypeEventList(AObject.FData).Free;

  AObject.FData := nil;
end;

function TTopazXTypeEvent.GetExternalPointer(AObject: TTopazXObject;
  out AFree: Boolean): Pointer;
begin
  AFree := False;
  Result := nil;
  raise ETopazRuntimeError.Create(recInvalidOperation, []);
end;

function TTopazXTypeEvent.TypeSize: SizeInt;
begin
  Result := SizeOf(Pointer);
end;

function TTopazXTypeEvent.Name: TTopazSourceString;
begin
  Result := inherited Name;

  if Result = '' then
    Result := 'EVENT(' + IntToHex(FPrototype.HashCache) + ')';
end;

procedure TTopazXTypeEvent.Invoke(AObject: TTopazXObject; AState: Pointer;
  AArgs: TTopazXObjectArray);
var
  I, Wanted: SizeInt;
  Func: TTopazXFunctionOverload;
  Funcs: array of TTopazXFunctionOverload;
begin
  if not Assigned(AObject) or not Assigned(AObject.FData) then
    exit;

  SetLength(Funcs, TTopazXTypeEventList(AObject.FData).Count);
  for I := 0 to High(Funcs) do
    Funcs[I] := TTopazXTypeEventList(AObject.FData)[I].Func;

  for I := High(Funcs) downto 0 do begin
    Func := Funcs[I];
    Wanted := Length(Func.Prototype.Params.Properties);
    if (Wanted < Length(AArgs)) and (Func.Prototype.Flags * [fpfVariadic, fpfMappedArgs, fpfMethod] = []) then
      FVM.InternalCallOverload(PTopazXVirtualMachineRunState(AState)^, Func, Copy(AArgs, 0, Wanted), False)
    else
      FVM.InternalCallOverload(PTopazXVirtualMachineRunState(AState)^, Func, AArgs, False);
  end;
end;

function TTopazXTypeEvent.IsCompatibile(AArgs: TTopazXObjectArray): Boolean;
const
  SelfSpacingCond: array[Boolean] of Byte = (0, 1);
var
  I: SizeInt;
  SelfSpacing: Byte;
  TypArg, TypProto: TTopazXType;
begin
  Result := False;
  SelfSpacing := SelfSpacingCond[fpfMethod in Prototype.Flags];

  for I := SelfSpacing to Min(High(AArgs), High(FPrototype.Params.Properties)) do begin
    TypArg := AArgs[I].Typ.WithoutRef(AArgs[I]);
    TypProto := TTopazXType(FPrototype.Params.Properties[I - SelfSpacing].XType);

    if not (TypProto.IsAuto or TypArg.IsAuto) then
    case TypArg.CompatibileWith(TypProto.WithoutAlias) of
      tclDifferent:
        exit;
      tclSimilar:
        if FPrototype.Params.Properties[I - SelfSpacing].RefType = prfRef then
          exit;
    end;
  end;

  if (Length(AArgs) - SelfSpacing > Length(FPrototype.Params.Properties))
    and (FPrototype.Flags * [fpfVariadic, fpfMappedArgs] = []) then exit;

  Result := True;
end;

function TTopazXTypeEvent.Add(AObject, AFuncs: TTopazXObject): Boolean;
var
  I: SizeInt;
  ETyp: TTopazXTypeEvent;
  FTyp: TTopazXType;
  Func: TTopazXFunctionOverload;
begin
  Result := False;
  ETyp := TTopazXTypeEvent(AObject.Typ.WithoutAlias);
  FTyp := AFuncs.Typ.WithoutAlias;

  case FTyp.Kind of
    okEvent: begin
      Result := HandlerFitsEvent(ETyp.Prototype, TTopazXTypeEvent(FTyp).Prototype);
      if not Result then
        exit;

      for I := 0 to TTopazXTypeEventList(AFuncs.FData).Count - 1 do begin
        if TTopazXTypeEventList(AFuncs.FData)[I].Anonymous then begin
          Func := TTopazXTypeEventList(AFuncs.FData)[I].Func.Clone;
          if Func is TTopazXFunctionDefaultOverload then
            TTopazXFunctionDefaultOverload(Func).RetainClosureFrames(AObject);
          TTopazXTypeEventList(AObject.FData).Add(
            TTopazXTypeEventItem.Create(Func, True)
          );
        end else begin
          Func := TTopazXTypeEventList(AFuncs.FData)[I].Func;
          if Func is TTopazXFunctionDefaultOverload then
            TTopazXFunctionDefaultOverload(Func).RetainClosureFrames(AObject);
          TTopazXTypeEventList(AObject.FData).Add(
            TTopazXTypeEventItem.Create(Func, False)
          );
        end;
      end;
    end;
    okFunctionOverloads: begin
      Result := True;

      for I := 0 to TTopazXFunctionOverloads(AFuncs.FData).Count - 1 do
        if HandlerFitsEvent(ETyp.Prototype, TTopazXFunctionOverloads(AFuncs.FData)[I].Prototype) then begin
          if AFuncs.IsCollectionEnabled then begin
            Func := TTopazXFunctionOverloads(AFuncs.FData)[I].Clone;
            if Func is TTopazXFunctionDefaultOverload then
              TTopazXFunctionDefaultOverload(Func).RetainClosureFrames(AObject);
            TTopazXTypeEventList(AObject.FData).Add(
              TTopazXTypeEventItem.Create(Func, True)
            );
          end else begin
            Func := TTopazXFunctionOverloads(AFuncs.FData)[I];
            if Func is TTopazXFunctionDefaultOverload then
              TTopazXFunctionDefaultOverload(Func).RetainClosureFrames(AObject);
            TTopazXTypeEventList(AObject.FData).Add(
              TTopazXTypeEventItem.Create(Func, False)
            );
          end;
        end;
    end;
  end;
end;

function SameEventHandler(A, B: TTopazXFunctionOverload): Boolean;
begin
  Result := A = B;
  if Result or (A.ClassType <> B.ClassType) then
    exit;
  if A is TTopazXFunctionDefaultOverload then
    Result := (TTopazXFunctionDefaultOverload(A).RuntimeCode =
      TTopazXFunctionDefaultOverload(B).RuntimeCode) and
      (TTopazXFunctionDefaultOverload(A).ClosureFrame =
      TTopazXFunctionDefaultOverload(B).ClosureFrame)
  else if A is TTopazXFunctionInbuiltOverload then
    Result := TTopazXFunctionInbuiltOverload(A).CodePtr =
      TTopazXFunctionInbuiltOverload(B).CodePtr;
end;

procedure TTopazXTypeEvent.Remove(AObject, AFuncs: TTopazXObject);
var
  I: SizeInt;
  List: TTopazXTypeEventList;

  procedure RemoveLast(AFunc: TTopazXFunctionOverload);
  var
    J: SizeInt;
  begin
    for J := List.Count - 1 downto 0 do
      if SameEventHandler(List[J].Func, AFunc) then begin
        List.Remove(List[J], False);
        exit;
      end;
  end;

begin
  if not Assigned(AObject.FData) or not Assigned(AFuncs.FData) then
    exit;
  List := TTopazXTypeEventList(AObject.FData);
  case AFuncs.Typ.WithoutAlias.Kind of
    okEvent:
      for I := TTopazXTypeEventList(AFuncs.FData).Count - 1 downto 0 do
        RemoveLast(TTopazXTypeEventList(AFuncs.FData)[I].Func);
    okFunctionOverloads:
      for I := 0 to TTopazXFunctionOverloads(AFuncs.FData).Count - 1 do
        RemoveLast(TTopazXFunctionOverloads(AFuncs.FData)[I]);
  end;
end;

function IsExternalCallbackFloat(ATyp: TTopazXType): Boolean;
begin
  Result := Assigned(ATyp) and
    ((ATyp.Kind in [okSingle, okDouble, okCurrency]) or
     (ATyp is TTopazXTypeFloatRange));
end;

function IsExternalCallbackScalar(ATyp: TTopazXType): Boolean;
begin
  Result := Assigned(ATyp) and
    (ATyp.Kind in [okPointer, okByte, okWord, okLongWord, okQWord,
      okShortInt, okSmallInt, okLongInt, okInt64, okSingle, okDouble,
      okCurrency, okBoolean, okChar, okWideChar, okEnum, okRange]) and
    (ATyp.TypeSize in [1, 2, 4, 8]);
end;

function TopazExternalCallbackDispatch(AContext, AFrame: Pointer): PtrUInt; cdecl;
begin
  Result := 0;
  try
    Result := TTopazXExternalCallbackContext(AContext).Invoke(AFrame);
  except
    on E: ETopazError do begin
      TTopazXExternalCallbackContext(AContext).RecordError(E.ToString);
    end;
    on E: Exception do begin
      TTopazXExternalCallbackContext(AContext).RecordError(E.Message);
    end;
  end;
end;

constructor TTopazXExternalCallbackVariable.Create(AAddress: Pointer;
  ATyp: TTopazXType; ADefaultValue: TTopazXObject);
begin
  FAddress := AAddress;
  inherited Create('EXTERNAL_REF', ATyp, ADefaultValue);
end;

procedure TTopazXExternalCallbackVariable.SetValue(
  const AValue: TTopazXObject);
begin
  inherited SetValue(AValue);
  if Assigned(FAddress) and Assigned(AValue) then
    if Typ.WithoutAlias.Kind = okPointer then
      Move(AValue.FData, FAddress^, Typ.TypeSize)
    else if Assigned(AValue.FData) then
      Move(AValue.FData^, FAddress^, Typ.TypeSize);
end;

procedure TTopazXExternalCallbackVariable.Detach;
begin
  FAddress := nil;
end;

constructor TTopazXExternalCallbackContext.Create(AVM: TTopazXVirtualMachine;
  AEvent: TTopazXObject; AReturnType: TTopazXType;
  const AArgumentTypes: array of TTopazXType; AModuleID: UInt32;
  const AFileName, ASourceCode: TTopazSourceString);
var
  Code: TTopazJITCode;
  EventType: TTopazXType;
  CallbackPrototype: PTopazFunctionPrototype;
  ParameterType: TTopazXType;
  ContextAddress, DispatchAddress: PtrUInt;
  IntegerCount, FloatCount, I, CodeLength: SizeInt;

  procedure AppendByte(AValue: Byte);
  begin
    Code[CodeLength] := AValue;
    Inc(CodeLength);
  end;

  procedure AppendBytes(const AValues: array of Byte);
  var
    J: SizeInt;
  begin
    for J := Low(AValues) to High(AValues) do
      AppendByte(AValues[J]);
  end;

  procedure AppendImmediate(AValue: PtrUInt);
  var
    J: SizeInt;
  begin
    for J := 0 to SizeOf(AValue) - 1 do
      AppendByte(PByte(@AValue)[J]);
  end;

  procedure AppendAArch64Instruction(AInstruction: LongWord);
  begin
    AppendByte(Byte(AInstruction));
    AppendByte(Byte(AInstruction shr 8));
    AppendByte(Byte(AInstruction shr 16));
    AppendByte(Byte(AInstruction shr 24));
  end;

  procedure AppendAArch64Address(ADestination: LongWord; AValue: PtrUInt);
  var
    J: SizeInt;
    Instruction: LongWord;
  begin
    for J := 0 to 3 do begin
      if J = 0 then
        Instruction := $D2800000 or (LongWord((AValue shr (J * 16)) and $FFFF) shl 5)
      else
        Instruction := ($F2A00000 + LongWord((J - 1) shl 21)) or
          (LongWord((AValue shr (J * 16)) and $FFFF) shl 5);
      AppendAArch64Instruction(Instruction or ADestination);
    end;
  end;

  procedure AppendCallbackPrologue;
  begin
    {$if defined(CPUX86_64)}
    AppendBytes([$48, $81, $EC, $88, $00, $00, $00]);
    {$if defined(Windows)}
    AppendBytes([$48, $89, $4C, $24, $20]);
    AppendBytes([$48, $89, $54, $24, $28]);
    AppendBytes([$4C, $89, $44, $24, $30]);
    AppendBytes([$4C, $89, $4C, $24, $38]);
    AppendBytes([$66, $0F, $D6, $44, $24, $60]);
    AppendBytes([$66, $0F, $D6, $4C, $24, $68]);
    AppendBytes([$66, $0F, $D6, $54, $24, $70]);
    AppendBytes([$66, $0F, $D6, $5C, $24, $78]);
    AppendBytes([$48, $B9]);
    AppendImmediate(ContextAddress);
    AppendBytes([$48, $8D, $54, $24, $20]);
    {$else}
    AppendBytes([$48, $89, $7C, $24, $00]);
    AppendBytes([$48, $89, $74, $24, $08]);
    AppendBytes([$48, $89, $54, $24, $10]);
    AppendBytes([$48, $89, $4C, $24, $18]);
    AppendBytes([$4C, $89, $44, $24, $20]);
    AppendBytes([$4C, $89, $4C, $24, $28]);
    AppendBytes([$66, $0F, $D6, $44, $24, $40]);
    AppendBytes([$66, $0F, $D6, $4C, $24, $48]);
    AppendBytes([$66, $0F, $D6, $54, $24, $50]);
    AppendBytes([$66, $0F, $D6, $5C, $24, $58]);
    AppendBytes([$66, $0F, $D6, $64, $24, $60]);
    AppendBytes([$66, $0F, $D6, $6C, $24, $68]);
    AppendBytes([$66, $0F, $D6, $74, $24, $70]);
    AppendBytes([$66, $0F, $D6, $7C, $24, $78]);
    AppendBytes([$48, $BF]);
    AppendImmediate(ContextAddress);
    AppendBytes([$48, $8D, $34, $24]);
    {$endif}
    AppendBytes([$48, $B8]);
    AppendImmediate(DispatchAddress);
    AppendBytes([$FF, $D0]);
    if Assigned(FReturnType) and
       IsExternalCallbackFloat(FReturnType.WithoutAlias) then
      AppendBytes([$66, $48, $0F, $6E, $C0]);
    AppendBytes([$48, $81, $C4, $88, $00, $00, $00, $C3]);
    {$elseif defined(CPUAARCH64) or defined(CPUARM64)}
    AppendAArch64Instruction($D10243FF);
    AppendAArch64Instruction($A90007E0);
    AppendAArch64Instruction($A9010FE2);
    AppendAArch64Instruction($A90217E4);
    AppendAArch64Instruction($A9031FE6);
    AppendAArch64Instruction($6D0407E0);
    AppendAArch64Instruction($6D050FE2);
    AppendAArch64Instruction($6D0617E4);
    AppendAArch64Instruction($6D071FE6);
    AppendAArch64Instruction($F90043FE);
    AppendAArch64Address(0, ContextAddress);
    AppendAArch64Instruction($910003E1);
    AppendAArch64Address(16, DispatchAddress);
    AppendAArch64Instruction($D63F0200);
    if Assigned(FReturnType) and
       IsExternalCallbackFloat(FReturnType.WithoutAlias) then
      AppendAArch64Instruction($9E670000);
    AppendAArch64Instruction($F94043FE);
    AppendAArch64Instruction($910243FF);
    AppendAArch64Instruction($D65F03C0);
    {$endif}
  end;
begin
  inherited Create;

  if not Assigned(AEvent) then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);

  EventType := AEvent.Typ.WithoutAlias;
  if EventType is TTopazXTypeAuto then begin
    if not Assigned(AEvent.FTypData) or
       not Assigned(TTopazXTypeAutoData(AEvent.FTypData).Typ) then
      raise ETopazRuntimeError.Create(recInvalidOperation, []);
    EventType := TTopazXTypeAutoData(AEvent.FTypData).Typ.WithoutAlias;
  end;
  FCallbackOverload := nil;
  FEventType := nil;
  if EventType is TTopazXTypeEvent then begin
    if not Assigned(AEvent.FData) then
      raise ETopazRuntimeError.Create(recInvalidOperation, []);
    FEventType := TTopazXTypeEvent(EventType);
    CallbackPrototype := @FEventType.Prototype;
  end else if EventType.CurrentKind = okFunctionOverloads then begin
    if not Assigned(AEvent.FData) or
       (TTopazXFunctionOverloads(AEvent.FData).Count <> 1) then
      raise ETopazRuntimeError.Create(recInvalidOperation, []);
    FCallbackOverload := TTopazXFunctionOverloads(AEvent.FData)[0];
    CallbackPrototype := @FCallbackOverload.Prototype;
  end else
    raise ETopazRuntimeError.Create(recInvalidOperation, []);

  with CallbackPrototype^ do
    if (fpfMethod in Flags) or (fpfVariadic in Flags) or
       (fpfMappedArgs in Flags) then
      raise ETopazRuntimeError.Create(recInvalidOperation, []);
  if Length(CallbackPrototype^.Params.Properties) <> Length(AArgumentTypes) then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);
  for I := 0 to High(AArgumentTypes) do begin
    ParameterType := TTopazXType(
      CallbackPrototype^.Params.Properties[I].XType).WithoutAlias;
    if CallbackPrototype^.Params.Properties[I].RefType = prfRef then begin
      if AArgumentTypes[I].WithoutAlias <> ParameterType then
        raise ETopazRuntimeError.Create(recInvalidOperation, []);
    end else if (AArgumentTypes[I].WithoutAlias.CompatibileWith(
      ParameterType) = tclDifferent) then
      raise ETopazRuntimeError.Create(recInvalidOperation, []);
  end;
  if Assigned(AReturnType) and
     not IsExternalCallbackScalar(AReturnType.WithoutAlias) then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);

  IntegerCount := 0;
  FloatCount := 0;
  for I := 0 to High(AArgumentTypes) do begin
    ParameterType := AArgumentTypes[I].WithoutAlias;
    if not IsExternalCallbackScalar(ParameterType) then
      raise ETopazRuntimeError.Create(recInvalidOperation, []);
    if IsExternalCallbackFloat(ParameterType) and
       (CallbackPrototype^.Params.Properties[I].RefType <> prfRef) then
      Inc(FloatCount)
    else
      Inc(IntegerCount);
  end;

  {$if defined(CPUX86_64) and defined(Windows)}
  if Length(AArgumentTypes) > 4 then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);
  {$elseif defined(CPUX86_64)}
  if (IntegerCount > 6) or (FloatCount > 8) then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);
  {$elseif defined(CPUAARCH64) or defined(CPUARM64)}
  if (IntegerCount > 8) or (FloatCount > 8) then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);
  {$else}
  raise ETopazRuntimeError.Create(recInvalidOperation, []);
  {$endif}

  {$if not (defined(CPUX86_64) or defined(CPUAARCH64) or defined(CPUARM64))}
  raise ETopazRuntimeError.Create(recInvalidOperation, []);
  {$endif}

  FVM := AVM;
  FCallback := AEvent;
  FReturnType := AReturnType;
  SetLength(FArgumentTypes, Length(AArgumentTypes));
  SetLength(FArgumentRefs, Length(AArgumentTypes));
  for I := 0 to High(AArgumentTypes) do begin
    FArgumentTypes[I] := AArgumentTypes[I];
    FArgumentRefs[I] :=
      CallbackPrototype^.Params.Properties[I].RefType = prfRef;
  end;
  FModuleID := AModuleID;
  FFileName := AFileName;
  FSourceCode := ASourceCode;
  FAddress := nil;
  FError := '';
  FErrorLock := TCriticalSection.Create;

  FHolder := TTopazXCallbackHolder.Create;
  FHolder.Collector := FVM.FGC;
  FHolder.FContext := Self;
  FHolder.AddChild(FCallback);

  ContextAddress := PtrUInt(Self);
  DispatchAddress := PtrUInt(@TopazExternalCallbackDispatch);
  SetLength(Code, 128);
  CodeLength := 0;
  AppendCallbackPrologue;
  SetLength(Code, CodeLength);

  ExternalCallbackJITLock.Enter;
  try
    if not ExecutableMemoryManager.Add(Code, FAddress) then
      raise ETopazRuntimeError.Create(recInvalidOperation, []);
  finally
    ExternalCallbackJITLock.Leave;
  end;
end;

destructor TTopazXExternalCallbackContext.Destroy;
begin
  if Assigned(FAddress) then begin
    ExternalCallbackJITLock.Enter;
    try
      ExecutableMemoryManager.Remove(FAddress, True);
    finally
      ExternalCallbackJITLock.Leave;
    end;
  end;

  if Assigned(FHolder) then begin
    FHolder.FContext := nil;
    if FPins > 0 then
      FVM.FGC.RemoveRoot(FHolder);
  end;
  FOverloads.Free;
  FErrorLock.Free;

  inherited Destroy;
end;

destructor TTopazXCallbackHolder.Destroy;
begin
  if Assigned(FContext) then
    FContext.HolderCollected;

  inherited Destroy;
end;

function TTopazXExternalCallbackContext.Pin: Boolean;
begin
  FVM.EnterInstructionLock;
  try
    Result := Assigned(FHolder);
    if Result then begin
      Inc(FPins);
      if FPins = 1 then
        FVM.FGC.AddRoot(FHolder);
    end;
  finally
    FVM.LeaveInstructionLock;
  end;
end;

procedure TTopazXExternalCallbackContext.Unpin;
begin
  Dec(FPins);
  if FPins = 0 then
    FVM.FGC.RemoveRoot(FHolder);
end;

procedure TTopazXExternalCallbackContext.HolderCollected;
begin
  FHolder := nil;
  FCallback := nil;
  Insert(Self, FVM.FDeadCallbacks, Length(FVM.FDeadCallbacks));
end;

function TTopazXVirtualMachine.FindCallback(AAddress: Pointer; out
  AIndex: SizeInt): Boolean;
var
  Left, Right: SizeInt;
begin
  Left := 0;
  Right := High(FCallbackContexts);
  while Left <= Right do begin
    AIndex := Left + (Right - Left) div 2;
    if PtrUInt(FCallbackContexts[AIndex].Address) < PtrUInt(AAddress) then
      Left := AIndex + 1
    else if PtrUInt(FCallbackContexts[AIndex].Address) > PtrUInt(AAddress) then
      Right := AIndex - 1
    else
      exit(True);
  end;
  AIndex := Left;
  Result := False;
end;

procedure TTopazXVirtualMachine.AddCallback(
  ACallback: TTopazXExternalCallbackContext);
var
  Index: SizeInt;
begin
  FindCallback(ACallback.Address, Index);
  Insert(ACallback, FCallbackContexts, Index);
  FGC.OnScan := @KeepReferencedCallbacks;
end;

procedure TTopazXVirtualMachine.ReclaimCallbacks;
var
  Dead: TTopazXExternalCallbackContext;
  Index: SizeInt;
begin
  while Length(FDeadCallbacks) > 0 do begin
    Dead := FDeadCallbacks[High(FDeadCallbacks)];
    SetLength(FDeadCallbacks, High(FDeadCallbacks));
    if FindCallback(Dead.Address, Index) then
      Delete(FCallbackContexts, Index, 1);
    Dead.Free;
  end;
  if Length(FCallbackContexts) = 0 then
    FGC.OnScan := nil;
end;

procedure TTopazXVirtualMachine.KeepCallback(
  ACallback: TTopazXExternalCallbackContext);
begin
  if Assigned(ACallback) and Assigned(ACallback.FHolder) then
    FGC.MarkObject(ACallback.FHolder);
end;

procedure TTopazXVirtualMachine.KeepCallbackAt(AData: Pointer; ASize: SizeInt);
var
  Offset, Index: SizeInt;
  Value: Pointer;
begin
  if not Assigned(AData) then
    exit;

  Offset := 0;
  while Offset + SizeOf(Pointer) <= ASize do begin
    Value := nil;
    Move(PByte(AData)[Offset], Value, SizeOf(Pointer));
    if Assigned(Value) and FindCallback(Value, Index) then
      KeepCallback(FCallbackContexts[Index]);
    Inc(Offset, SizeOf(LongWord));
  end;
end;

procedure TTopazXVirtualMachine.KeepReferencedCallbacks(
  AObject: TTopazXManagedObject);
var
  Obj: TTopazXObject;
  Typ: TTopazXType;
  TypeData: TTopazXObjectTypData;
  Overloads: TTopazXFunctionOverloads;
  Events: TTopazXTypeEventList;
  ArrayData: TTopazXTypeArrayData;
  I, Index: SizeInt;
begin
  if not (AObject is TTopazXObject) then
    exit;

  Obj := TTopazXObject(AObject);
  Typ := Obj.FTyp;
  if not Assigned(Typ) then
    exit;

  TypeData := Obj.FTypData;
  if TypeData is TTopazXTypeAutoData then begin
    Typ := TTopazXTypeAutoData(TypeData).Typ;
    TypeData := TTopazXTypeAutoData(TypeData).TypeData;
    if not Assigned(Typ) then
      exit;
  end;
  Typ := Typ.WithoutAlias;

  if TypeData is TTopazXTypeArrayData then begin
    ArrayData := TTopazXTypeArrayData(TypeData);
    if ArrayData.FIsDense and (ArrayData.FDenseCount > 0) then
      KeepCallbackAt(@ArrayData.FDense[0],
        ArrayData.FDenseCount * SizeOf(Int64));
    exit;
  end;

  if not Assigned(Obj.FData) then
    exit;

  case Typ.Kind of
    okFunctionOverloads: begin
      Overloads := TTopazXFunctionOverloads(Obj.FData);
      for I := 0 to Overloads.Count - 1 do
        if Overloads[I] is TTopazXFunctionCallbackPointerOverload then
          KeepCallback(
            TTopazXFunctionCallbackPointerOverload(Overloads[I]).Callback);
    end;
    okEvent: begin
      Events := TTopazXTypeEventList(Obj.FData);
      for I := 0 to Events.Count - 1 do
        if Events[I].Func is TTopazXFunctionCallbackPointerOverload then
          KeepCallback(
            TTopazXFunctionCallbackPointerOverload(Events[I].Func).Callback);
    end;
    okPointer:
      if FindCallback(Obj.FData, Index) then
        KeepCallback(FCallbackContexts[Index]);
    okInt64, okQWord, okRecord, okUnion:
      KeepCallbackAt(Obj.FData, Typ.TypeSize);
  end;
end;

procedure TTopazXExternalCallbackContext.RecordError(
  const AMessage: UnicodeString);
begin
  FErrorLock.Enter;
  try
    FError := AMessage;
  finally
    FErrorLock.Leave;
  end;

  FVM.EnterInstructionLock;
  try
    FVM.FLastError.Occured := True;
    FVM.FLastError.Message := TopazMessage(tmNativeCallbackFailed, [AMessage]);
    FVM.FLastError.Code := Ord(recFunctionCall);
    FVM.FLastError.Kind := ETopazRuntimeError;
  finally
    FVM.LeaveInstructionLock;
  end;
end;

function TTopazXExternalCallbackContext.GetError: UnicodeString;
begin
  FErrorLock.Enter;
  try
    Result := FError;
    FError := '';
  finally
    FErrorLock.Leave;
  end;
end;

procedure TTopazXExternalCallbackContext.ClearError;
begin
  FErrorLock.Enter;
  try
    FError := '';
  finally
    FErrorLock.Leave;
  end;
end;

function TTopazXExternalCallbackContext.Invoke(AFrame: Pointer): PtrUInt;
var
  CallbackState: TTopazXVirtualMachineRunState;
  CallbackCode: TTopazXRuntimeCode;
  CurrentModule: TTopazXModule;
  RootFrame: TTopazXStackFrame;
  Funcs: array of TTopazXFunctionOverload;
  Args: TTopazXObjectArray;
  RootedArgs: TTopazXObjectArray;
  ReferenceVariables: array of TTopazXExternalCallbackVariable;
  ReferenceType: TTopazXType;
  ParameterType, ReturnType: TTopazXType;
  CallbackFrame: PTopazXExternalCallbackFrame;
  ReturnObject, NewReturnObject: TTopazXObject;
  NativeAddress: Pointer;
  IntegerIndex, FloatIndex, I, RootedArgCount: SizeInt;
  StateInitialized: Boolean;
  ReturnObjectRooted: Boolean;
  RawValue: QWord;
  ErrorMessage: UnicodeString;
begin
  Result := 0;
  ReturnObject := nil;
  ReturnObjectRooted := False;
  CallbackFrame := PTopazXExternalCallbackFrame(AFrame);

  StateInitialized := False;
  RootedArgCount := 0;
  if not Pin then begin
    RecordError(TopazMessage(tmAttemptToCallARemovedFunction));
    exit;
  end;
  try
    FVM.EnterInstructionLock;
    try
      if not FVM.FModules.FindOnly(FModuleID, CurrentModule) then
        raise ETopazRuntimeError.Create(recInvalidOperation, []);

      SetLength(CallbackCode, 1);
      FillChar(CallbackCode[0], SizeOf(CallbackCode[0]), 0);
      CallbackCode[0].Modes[msDestination] := rmRegister;
      CallbackState := TTopazXVirtualMachineRunState.Create(
        FFileName, FSourceCode, CallbackCode, FVM.FEmitter, FVM.FGC);
      StateInitialized := True;
      CallbackState.CurrentModule := FModuleID;
      CallbackState.LoadedModules := [TopazXHashSystem, FModuleID];
      RootFrame := TTopazXStackFrame.Create(FVM, CurrentModule.MainFrame);
      RootFrame.Collector := FVM.FGC;
      RootFrame.IsMain := True;
      RootFrame.Chunk.RuntimeCode := CallbackCode;
      RootFrame.Chunk.RuntimePos := 0;
      RootFrame.Chunk.CallerCode := CallbackCode[0];
      RootFrame.Chunk.State := csRunning;
      CallbackState.StackFrames.Add(RootFrame);
      CallbackState.CurentStackFrame := 0;

      SetLength(Args, Length(FArgumentTypes));
      SetLength(RootedArgs, Length(Args));
      SetLength(ReferenceVariables, Length(Args));
      IntegerIndex := 0;
      FloatIndex := 0;
      for I := 0 to High(Args) do begin
        ParameterType := FArgumentTypes[I].WithoutAlias;
        if FArgumentRefs[I] then begin
          {$if defined(CPUX86_64) and defined(Windows)}
          RawValue := CallbackFrame^.IntegerRegisters[I];
          {$else}
          RawValue := CallbackFrame^.IntegerRegisters[IntegerIndex];
          Inc(IntegerIndex);
          {$endif}
          NativeAddress := Pointer(PtrUInt(RawValue));
          if not Assigned(NativeAddress) then
            raise ETopazRuntimeError.Create(recInvalidOperation, []);
          Args[I] := TTopazXObject.New(FVM, ParameterType);
          if ParameterType.Kind = okPointer then begin
            Move(NativeAddress^, RawValue, ParameterType.TypeSize);
            Args[I].FData := Pointer(PtrUInt(RawValue));
          end else
            Move(NativeAddress^, Args[I].FData^, ParameterType.TypeSize);
          ReferenceVariables[I] := TTopazXExternalCallbackVariable.Create(
            NativeAddress, ParameterType, Args[I]);
          ReferenceVariables[I].Collector := FVM.FGC;
          ReferenceType := FVM.BasicTypeByKind(okReference);
          Args[I] := TTopazXObject.New(FVM, ReferenceType);
          Args[I].FData := ReferenceVariables[I];
          Args[I].AddChild(ReferenceVariables[I]);
        end else begin
          Args[I] := TTopazXObject.New(FVM, ParameterType);
          if IsExternalCallbackFloat(ParameterType) then begin
            {$if defined(CPUX86_64) and defined(Windows)}
            RawValue := CallbackFrame^.FloatRegisters[I];
            {$else}
            RawValue := CallbackFrame^.FloatRegisters[FloatIndex];
            Inc(FloatIndex);
            {$endif}
          end else begin
            {$if defined(CPUX86_64) and defined(Windows)}
            RawValue := CallbackFrame^.IntegerRegisters[I];
            {$else}
            RawValue := CallbackFrame^.IntegerRegisters[IntegerIndex];
            Inc(IntegerIndex);
            {$endif}
          end;
          if ParameterType.Kind = okPointer then
            Args[I].FData := Pointer(PtrUInt(RawValue))
          else
            Move(RawValue, Args[I].FData^, ParameterType.TypeSize);
        end;
        Args[I].Collector := FVM.FGC;
        FVM.FGC.AddRoot(Args[I]);
        RootedArgs[I] := Args[I];
        Inc(RootedArgCount);
      end;
    finally
      FVM.LeaveInstructionLock;
    end;

    FVM.EnterInstructionLock;
    try
      if Assigned(FEventType) then begin
        SetLength(Funcs, TTopazXTypeEventList(FCallback.FData).Count);
        for I := 0 to High(Funcs) do
          Funcs[I] := TTopazXTypeEventList(FCallback.FData)[I].Func;
      end else begin
        SetLength(Funcs, 1);
        Funcs[0] := FCallbackOverload;
      end;
    finally
      FVM.LeaveInstructionLock;
    end;

    for I := 0 to High(Funcs) do begin
      FVM.EnterInstructionLock;
      try
        NewReturnObject := FVM.InternalCallOverload(
          CallbackState, Funcs[I], Args, True);
        if NewReturnObject <> ReturnObject then begin
          if Assigned(NewReturnObject) then
            FVM.FGC.AddRoot(NewReturnObject);
          if ReturnObjectRooted then
            FVM.FGC.RemoveRoot(ReturnObject);
          ReturnObjectRooted := Assigned(NewReturnObject);
        end;
        ReturnObject := NewReturnObject;
      finally
        FVM.LeaveInstructionLock;
      end;
      if CallbackState.PendingException then begin
        if Assigned(CallbackState.PendingExceptionObject) then
          ErrorMessage := FVM.GetExceptionMessage(
            CallbackState.PendingExceptionObject)
        else
          ErrorMessage := TopazMessage(tmTheCallbackRaisedAnExceptionWithoutAn);
        RecordError(ErrorMessage);
        ReturnObject := nil;
        break;
      end;
    end;

    if Assigned(FReturnType) then begin
      FVM.EnterInstructionLock;
      try
        if not Assigned(ReturnObject) or
           not ReturnObject.PerformCast(FReturnType, NewReturnObject) then
          raise ETopazRuntimeError.Create(recInvalidOperation, []);
        if NewReturnObject <> ReturnObject then begin
          FVM.FGC.AddRoot(NewReturnObject);
          if ReturnObjectRooted then
            FVM.FGC.RemoveRoot(ReturnObject);
          ReturnObjectRooted := True;
          ReturnObject := NewReturnObject;
        end;
        ReturnType := FReturnType.WithoutAlias;
        RawValue := 0;
        Move(ReturnObject.FData^, RawValue, ReturnType.TypeSize);
        Result := RawValue;
      finally
        FVM.LeaveInstructionLock;
      end;
    end;
  finally
    FVM.EnterInstructionLock;
    try
      for I := 0 to High(ReferenceVariables) do
        if Assigned(ReferenceVariables[I]) then
          ReferenceVariables[I].Detach;
      for I := 0 to RootedArgCount - 1 do
        FVM.FGC.RemoveRoot(RootedArgs[I]);
      if ReturnObjectRooted then
        FVM.FGC.RemoveRoot(ReturnObject);
      if StateInitialized then
        CallbackState.Finalize;
      Unpin;
    finally
      FVM.LeaveInstructionLock;
    end;
    RemoveInstructionLockState(FVM);
  end;
end;

{ TTopazXHostCallback }

var
  HostCallbacks: TList;

procedure TTopazXHostCallback.DetachVM;
begin
  if Assigned(FVM) then begin
    FVM.FGC.RemoveRoot(FRoots);
  end;
  FRoots := nil;
  FVM := nil;
  FFunction := nil;
  FSender := nil;
end;

constructor TTopazXHostCallback.Create(AVM: TTopazXVirtualMachine;
  AFunction, ASender: TTopazXObject);
begin
  inherited Create;
  HostCallbacks.Add(Self);

  FVM := AVM;
  FFunction := AFunction;
  FSender := ASender;

  if Assigned(TopazInbuiltRunState) then begin
    FModuleID := TopazInbuiltRunState^.CurrentModule;
    FFileName := TopazInbuiltRunState^.FileName;
    FSourceCode := TopazInbuiltRunState^.SourceCode;
  end else
    raise ETopazRuntimeError.Create(recInvalidOperation, []);

  FVM.EnterInstructionLock;
  try
    FRoots := TTopazXCollectableObject.Create;
    FRoots.Collector := FVM.FGC;
    FVM.FGC.AddRoot(FRoots);
    FRoots.AddChild(FFunction);
    FRoots.AddChild(FSender);
  finally
    FVM.LeaveInstructionLock;
  end;
end;

destructor TTopazXHostCallback.Destroy;
begin
  if Assigned(HostCallbacks) then
    HostCallbacks.Remove(Self);

  if Assigned(FVM) then begin
    FVM.EnterInstructionLock;
    try
      FVM.FGC.RemoveRoot(FRoots);
    finally
      FVM.LeaveInstructionLock;
    end;
  end;

  inherited Destroy;
end;

function TTopazXHostCallback.Call(const AArgs: array of TTopazXObject;
  out AHandled: Boolean): Boolean;
var
  CallbackState: TTopazXVirtualMachineRunState;
  CallbackCode: TTopazXRuntimeCode;
  CurrentModule: TTopazXModule;
  RootFrame: TTopazXStackFrame;
  Func: TTopazXFunctionOverload;
  Args: TTopazXObjectArray;
  ReturnObject: TTopazXObject;
  I, Count: SizeInt;
  StateInitialized: Boolean;
  ArgumentRoots: TTopazXCollectableObject;
  ErrorMessage, ErrorClass: UnicodeString;
  PreviousError: TTopazExceptionInfo;
begin
  Result := False;
  AHandled := False;
  HasReturnNumber := False;
  HasReturnBoolean := False;
  ReturnNumber := 0;
  StateInitialized := False;
  ArgumentRoots := nil;
  Args := nil;
  ErrorMessage := '';
  ErrorClass := 'RuntimeException';
  PreviousError := FVM.FLastError;

  Func := nil;
  if Assigned(FFunction) and Assigned(FFunction.FData) then
    case FFunction.Typ.WithoutAlias.Kind of
      okFunctionOverloads:
        if TTopazXFunctionOverloads(FFunction.FData).Count > 0 then
          Func := TTopazXFunctionOverloads(FFunction.FData)[0];
      okEvent:
        if TTopazXTypeEventList(FFunction.FData).Count > 0 then
          Func := TTopazXTypeEventList(FFunction.FData)[0].Func;
    end;

  if not Assigned(Func) then
    exit;

  FVM.EnterInstructionLock;
  try
    if not FVM.FModules.FindOnly(FModuleID, CurrentModule) then
      exit;

    Count := Length(AArgs);
    if not (fpfVariadic in Func.Prototype.Flags) then
      Count := Min(Count, Length(Func.Prototype.Params.Properties));

    SetLength(Args, Count + Ord(Assigned(FSelf)));
    if Assigned(FSelf) then
      Args[0] := FSelf;
    for I := 0 to Count - 1 do
      Args[I + Ord(Assigned(FSelf))] := AArgs[I];
    ArgumentRoots := TTopazXCollectableObject.Create;
    ArgumentRoots.Collector := FVM.FGC;
    FVM.FGC.AddRoot(ArgumentRoots);
    for I := 0 to High(Args) do
      ArgumentRoots.AddChild(Args[I]);

    SetLength(CallbackCode, 1);
    FillChar(CallbackCode[0], SizeOf(CallbackCode[0]), 0);
    CallbackCode[0].Modes[msDestination] := rmRegister;
    CallbackState := TTopazXVirtualMachineRunState.Create(
      FFileName, FSourceCode, CallbackCode, FVM.FEmitter, FVM.FGC);
    StateInitialized := True;
    CallbackState.CurrentModule := FModuleID;
    CallbackState.LoadedModules := [TopazXHashSystem, FModuleID];
    RootFrame := TTopazXStackFrame.Create(FVM, CurrentModule.MainFrame);
    RootFrame.Collector := FVM.FGC;
    RootFrame.IsMain := True;
    RootFrame.Chunk.RuntimeCode := CallbackCode;
    RootFrame.Chunk.RuntimePos := 0;
    RootFrame.Chunk.CallerCode := CallbackCode[0];
    RootFrame.Chunk.State := csRunning;
    CallbackState.StackFrames.Add(RootFrame);
    CallbackState.CurentStackFrame := 0;

    try
      ReturnObject := FVM.InternalCallOverload(CallbackState, Func, Args, True);
      Result := True;

      if CallbackState.PendingException then begin
        Result := False;

        if Assigned(CallbackState.PendingExceptionObject) then
          ErrorMessage := FVM.GetExceptionMessage(CallbackState.PendingExceptionObject)
        else
          ErrorMessage := TopazMessage(tmTheHandlerRaisedAnExceptionWithoutAn);

        FVM.FLastError.Occured := True;
        FVM.FLastError.Message := TopazMessage(tmUIHandlerFailed, [ErrorMessage]);
        FVM.FLastError.Code := Ord(recFunctionCall);
        FVM.FLastError.Kind := ETopazRuntimeError;
      end else if Assigned(ReturnObject) and Assigned(ReturnObject.FData) then begin
        case ReturnObject.Typ.WithoutAlias.Kind of
          okBoolean: begin AHandled := Boolean(ReturnObject.FData^); HasReturnBoolean := True; end;
          okDouble: begin ReturnNumber := PDouble(ReturnObject.FData)^; HasReturnNumber := True; end;
          okSingle: begin ReturnNumber := PSingle(ReturnObject.FData)^; HasReturnNumber := True; end;
          okInt64: begin ReturnNumber := PInt64(ReturnObject.FData)^; HasReturnNumber := True; end;
          okLongInt: begin ReturnNumber := PLongInt(ReturnObject.FData)^; HasReturnNumber := True; end;
        end;
      end;
    except
      on E: Exception do begin
        Result := False;
        FVM.FLastError.Occured := True;

        if E is ETopazError then
          FVM.FLastError.Message := 
              TopazMessage(tmUIHandlerFailed, [ETopazError(E).ToString])
        else
          FVM.FLastError.Message := TopazMessage(tmUIHandlerFailed, [E.Message]);

        ErrorMessage := FVM.FLastError.Message;
        ErrorClass := TopazUTF8Decode(E.ClassName);
        FVM.FLastError.Code := Ord(recFunctionCall);
        FVM.FLastError.Kind := ETopazRuntimeError;
      end;
    end;

    if (ErrorMessage <> '') and IsTopazApplicationInitialized then
      if TopazApplication^.ReportError(ErrorMessage, 'UI callback', ErrorClass) then
        FVM.FLastError := PreviousError;
  finally
    if StateInitialized then
      CallbackState.Finalize;
    FVM.FGC.RemoveRoot(ArgumentRoots);
    FVM.LeaveInstructionLock;
  end;
end;

{ TTopazXTypeRecordField }

constructor TTopazXTypeRecordData.Create(AObject: TTopazXObject);
begin
  inherited Create(AObject);

  ActiveField := -1;
  OwnsStorage := True;
  FReferences := 1;
  SetLength(ManagedFields,
    Length(TTopazXTypeRecord(AObject.Typ.WithoutAlias).Fields));
  SetLength(NestedViews, Length(ManagedFields));
  SetLength(FManagedData, Length(ManagedFields));
  SetLength(FViewData, Length(ManagedFields));
end;

destructor TTopazXTypeRecordData.Destroy;
var
  I: SizeInt;
begin
  for I := Low(FManagedData) to High(FManagedData) do begin
    if Assigned(FManagedData[I]) then
      FManagedData[I].Release;
    if Assigned(FViewData[I]) then
      FViewData[I].Release;
  end;
  inherited Destroy;
end;

procedure TTopazXTypeRecordData.Release;
begin
  Dec(FReferences);
  if FReferences = 0 then
    Free;
end;

procedure TTopazXTypeRecordData.SetManagedData(AIndex: SizeInt;
  AData: TTopazXTypeRecordData);
begin
  if FManagedData[AIndex] = AData then
    exit;
  if Assigned(AData) then
    Inc(AData.FReferences);
  if Assigned(FManagedData[AIndex]) then
    FManagedData[AIndex].Release;
  FManagedData[AIndex] := AData;
end;

procedure TTopazXTypeRecordData.SetViewData(AIndex: SizeInt;
  AData: TTopazXTypeRecordData);
begin
  if FViewData[AIndex] = AData then
    exit;
  if Assigned(AData) then
    Inc(AData.FReferences);
  if Assigned(FViewData[AIndex]) then
    FViewData[AIndex].Release;
  FViewData[AIndex] := AData;
end;

function TTopazXTypeRecordData.Clone(ANewHost: TTopazXObject
  ): TTopazXObjectTypData;
var
  I: SizeInt;
  HostType: TTopazXTypeRecord;
  NestedView: TTopazXObject;
  NestedData: TTopazXTypeRecordData;
begin
  Result := TTopazXTypeRecordData.Create(ANewHost);
  TTopazXTypeRecordData(Result).ActiveField := ActiveField;
  TTopazXTypeRecordData(Result).OwnsStorage := True;
  TTopazXTypeRecordData(Result).ManagedFields := Copy(ManagedFields);

  for I := Low(ManagedFields) to High(ManagedFields) do begin
    TTopazXTypeRecordData(Result).SetManagedData(I, FManagedData[I]);
    if Assigned(ManagedFields[I]) then
      ANewHost.AddChild(ManagedFields[I]);
  end;

  HostType := TTopazXTypeRecord(ANewHost.Typ.WithoutAlias);
  for I := Low(NestedViews) to High(NestedViews) do begin
    if not Assigned(NestedViews[I]) then
      continue;

    NestedView := TTopazXObject(NestedViews[I].Clone);
    if Assigned(NestedView.FData) then
      FreeMem(NestedView.FData);
    NestedView.FData := PByte(ANewHost.FData) +
      HostType.Fields[I].Offset;
    NestedData := TTopazXTypeRecordData(NestedView.FTypData);
    NestedData.OwnsStorage := False;
    TTopazXTypeRecordData(Result).NestedViews[I] := NestedView;
    TTopazXTypeRecordData(Result).SetViewData(I, NestedData);
    ANewHost.AddChild(NestedView);
    NestedView.AddChild(ANewHost);
  end;
end;

constructor TTopazXTypeRecordField.Create(ANameHash: UInt32; AType: TTopazXType;
  ASize: SizeInt; AOffset: SizeUInt);
begin
  NameHash := ANameHash;
  Offset := AOffset;
  XType := AType;
  Size := ASize;
  SubFields := nil;
  SubIsUnion := False;
  NestedType := nil;
end;

constructor TTopazXTypeRecordField.Create(ANameHash: UInt32;
  AFields: TTopazXTypeRecordFieldList; AIsUnion: Boolean; AOffset: SizeUInt);
begin
  NameHash := ANameHash;
  Offset := AOffset;
  XType := nil;
  Size := Length(AFields);
  SubFields := AFields;
  SubIsUnion := AIsUnion;
  NestedType := nil;
end;

destructor TTopazXTypeRecordField.Destroy;
var
  i: SizeInt;
begin
  FreeAndNil(ArrayViewType);

  if Assigned(NestedType) then
    FreeAndNil(NestedType)
  else begin
    for i := Low(SubFields) to High(SubFields) do
      FreeAndNil(SubFields[i]);
    SubFields := nil;
  end;

  inherited Destroy;
end;

function TTopazXTypeRecordField.FullSize: SizeInt;
var
  i: SizeInt;
begin
  Result := 0;

  if Assigned(XType) then
    Result := XType.TypeSize() * Size
  else
    for i := Low(SubFields) to High(SubFields) do
      Result := Max(Result, SubFields[i].Offset + SubFields[i].FullSize());
end;

{ TTopazXTypeRecord }

function RecordFieldAlignment(AField: TTopazXTypeRecordField): SizeUInt;
var
  I: SizeInt;
begin
  Result := 1;
  if Assigned(AField.XType) and (AField.XType.WithoutAlias is TTopazXTypeRecord) then
    Result := Max(TTopazXTypeRecord(AField.XType.WithoutAlias).FLayoutAlignment, 1)
  else if Assigned(AField.XType) then
    Result := Min(Max(AField.XType.TypeSize, 1), SizeOf(Pointer))
  else
    for I := Low(AField.SubFields) to High(AField.SubFields) do
      Result := Max(Result, RecordFieldAlignment(AField.SubFields[I]));
end;

function AlignRecordOffset(AOffset, AAlignment: SizeUInt): SizeUInt; inline;
begin
  if AAlignment <= 1 then
    exit(AOffset);
  Result := ((AOffset + AAlignment - 1) div AAlignment) * AAlignment;
end;

procedure CopyRecordFieldValue(AType: TTopazXType; ASource, ADestination: Pointer);
var
  Typ: TTopazXType;
begin
  Typ := AType.WithoutAlias;

  if Typ is TTopazXTypeRecord then
    TTopazXTypeRecord(Typ).CopyRecordMemory(ASource, ADestination)
  else if Typ is TTopazXTypeCString then begin
    PPointer(ADestination)^ := PPointer(ASource)^;
  end else if Typ is TTopazXTypeString then
    case TTopazXTypeString(Typ).FCoding of
      tscAnsi:
        PAnsiString(ADestination)^ := PAnsiString(ASource)^;
      tscWide:
        PWideString(ADestination)^ := PWideString(ASource)^;
      tscRaw, tscCustom:
        PRawByteString(ADestination)^ := PRawByteString(ASource)^;
      tscUnicode:
        PUnicodeString(ADestination)^ := PUnicodeString(ASource)^;
    end
  else
    Move(ASource^, ADestination^, AType.TypeSize);
end;

function GetNestedRecordData(ARecordData: TTopazXTypeRecordData;
  AFieldIndex: SizeInt): TTopazXTypeRecordData;
begin
  Result := nil;
  if not Assigned(ARecordData) or
     (AFieldIndex < 0) or (AFieldIndex >= Length(ARecordData.FViewData)) then
    exit;

  Result := ARecordData.FViewData[AFieldIndex];
  if not Assigned(Result) then
    Result := ARecordData.FManagedData[AFieldIndex];
end;

procedure ClearRecordFieldValue(AType: TTopazXType; AData: Pointer;
  ARecordData: TTopazXTypeRecordData = nil);
var
  Typ: TTopazXType;
begin
  Typ := AType.WithoutAlias;

  if Typ is TTopazXTypeRecord then begin
    if Assigned(ARecordData) then
      TTopazXTypeRecord(Typ).ClearRecordMemory(AData,
        ARecordData.ActiveField, ARecordData)
    else
      TTopazXTypeRecord(Typ).ClearRecordMemory(AData);
    exit;
  end;

  if Typ is TTopazXTypeCString then
    exit;

  if not (Typ is TTopazXTypeString) then
    exit;

  case TTopazXTypeString(Typ).FCoding of
    tscAnsi:
      PAnsiString(AData)^ := '';
    tscWide:
      PWideString(AData)^ := '';
    tscRaw, tscCustom:
      PRawByteString(AData)^ := '';
    tscUnicode:
      PUnicodeString(AData)^ := '';
  end;
end;

function TTopazXTypeRecord.CompareFields(const A, B: TTopazXTypeRecordField;
  const AParams: array of Pointer): Boolean;
begin
  Result := A.NameHash < B.NameHash;
end;

constructor TTopazXTypeRecord.Create(AName: UnicodeString; AIsUnion: Boolean);
begin
  inherited Create;

  if AIsUnion then
    FKind := okUnion
  else
    FKind := okRecord;

  FCustomName := TopazUpperCase(AName);
  FFields := nil;
  FConstructorCode := nil;
  FDestructorCode := nil;
  FLayoutSize := 0;
  FLayoutAlignment := 1;
end;

destructor TTopazXTypeRecord.Destroy;
var
  i: SizeInt;
begin
  for i := Low(FFields) to High(FFields) do
    FFields[i].Free;

  inherited Destroy;
end;

procedure TTopazXTypeRecord.Setup;
begin
  inherited Setup;
end;

function TTopazXTypeRecord.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(FVM, Self);
  Construct(Result);
end;

function TTopazXTypeRecord.IsUnion: Boolean;
begin
  Result := FKind = okUnion;
end;

procedure TTopazXTypeRecord.AddField(AField: TTopazXTypeRecordField);
var
  Alignment: SizeUInt;
  I: SizeInt;
  NestedType: TTopazXTypeRecord;
begin
  if not Assigned(AField.XType) then begin
    NestedType := TTopazXTypeRecord.Create(
      IfThen(AField.SubIsUnion, 'UNION', 'RECORD'), AField.SubIsUnion);
    NestedType.FVM := FVM;
    for I := Low(AField.SubFields) to High(AField.SubFields) do
      NestedType.AddField(AField.SubFields[I]);
    AField.NestedType := NestedType;
    AField.XType := NestedType;
    AField.Size := 1;
    AField.SubFields := nil;
  end;

  Alignment := RecordFieldAlignment(AField);
  FLayoutAlignment := Max(FLayoutAlignment, Alignment);

  if IsUnion then begin
    AField.Offset := 0;
    FLayoutSize := Max(FLayoutSize, SizeUInt(AField.FullSize));
  end else begin
    AField.Offset := AlignRecordOffset(FLayoutSize, Alignment);
    FLayoutSize := AField.Offset + AField.FullSize;
  end;

  SetLength(FFields, Length(FFields) + 1);
  FFields[High(FFields)] := AField;

  TTopazArraySorter.specialize Sort<TTopazXTypeRecordField>(FFields, @CompareFields, []);
end;

function TTopazXTypeRecord.CopyData(AObject: TTopazXObject): Pointer;
begin
  Result := nil;
  if TypeSize <= 0 then
    exit;

  GetMem(Result, TypeSize);
  FillChar(Result^, TypeSize, 0);
  CopyRecordMemory(AObject.FData, Result,
    TTopazXTypeRecordData(AObject.FTypData).ActiveField,
    TTopazXTypeRecordData(AObject.FTypData));
end;

procedure TTopazXTypeRecord.CopyRecordMemory(ASource, ADestination: Pointer;
  AActiveField: SizeInt; ASourceData: TTopazXTypeRecordData);
var
  I, J: SizeInt;
  Field: TTopazXTypeRecordField;
  Source, Destination: PByte;
  NestedData: TTopazXTypeRecordData;
  NestedActiveField: SizeInt;
begin
  if not Assigned(ASource) or not Assigned(ADestination) then
    exit;

  Source := ASource;
  Destination := ADestination;
  if IsUnion then begin
    Move(Source^, Destination^, TypeSize);
    if (AActiveField >= 0) and (AActiveField < Length(FFields)) then begin
      Field := FFields[AActiveField];
      if (Field.XType.WithoutAlias is TTopazXTypeString) or
         (Field.XType.WithoutAlias is TTopazXTypeCString) then begin
        PPointer(Destination + Field.Offset)^ := nil;
        CopyRecordFieldValue(Field.XType, Source + Field.Offset,
          Destination + Field.Offset);
      end else if Field.XType.WithoutAlias is TTopazXTypeRecord then begin
        NestedData := GetNestedRecordData(ASourceData, AActiveField);
        NestedActiveField := -1;
        if Assigned(NestedData) then
          NestedActiveField := NestedData.ActiveField;
        TTopazXTypeRecord(Field.XType.WithoutAlias).CopyRecordMemory(
          Source + Field.Offset, Destination + Field.Offset,
          NestedActiveField, NestedData);
      end;
    end;
    exit;
  end;

  for I := Low(FFields) to High(FFields) do begin
    Field := FFields[I];
    for J := 0 to Field.Size - 1 do
      if Field.XType.WithoutAlias is TTopazXTypeRecord then begin
        NestedData := nil;
        if J = 0 then
          NestedData := GetNestedRecordData(ASourceData, I);
        NestedActiveField := -1;
        if Assigned(NestedData) then
          NestedActiveField := NestedData.ActiveField;
        TTopazXTypeRecord(Field.XType.WithoutAlias).CopyRecordMemory(
          Source + Field.Offset + J * Field.XType.TypeSize,
          Destination + Field.Offset + J * Field.XType.TypeSize,
          NestedActiveField, NestedData);
      end else
        CopyRecordFieldValue(Field.XType,
          Source + Field.Offset + J * Field.XType.TypeSize,
          Destination + Field.Offset + J * Field.XType.TypeSize);
  end;
end;

procedure TTopazXTypeRecord.ClearRecordMemory(AData: Pointer;
  AActiveField: SizeInt; ARecordData: TTopazXTypeRecordData);
var
  I, J: SizeInt;
  Field: TTopazXTypeRecordField;
  Data: PByte;
  NestedData: TTopazXTypeRecordData;
begin
  if not Assigned(AData) then
    exit;

  Data := AData;
  if IsUnion then begin
    if (AActiveField >= 0) and (AActiveField < Length(FFields)) then begin
      Field := FFields[AActiveField];
      NestedData := GetNestedRecordData(ARecordData, AActiveField);
      ClearRecordFieldValue(Field.XType, Data + Field.Offset, NestedData);
    end;
    exit;
  end;

  for I := Low(FFields) to High(FFields) do begin
    Field := FFields[I];
    NestedData := GetNestedRecordData(ARecordData, I);
    for J := 0 to Field.Size - 1 do
      if J = 0 then
        ClearRecordFieldValue(Field.XType,
          Data + Field.Offset + J * Field.XType.TypeSize, NestedData)
      else
        ClearRecordFieldValue(Field.XType,
          Data + Field.Offset + J * Field.XType.TypeSize);
  end;
end;

procedure TTopazXTypeRecord.Assign(AFrom: Pointer; ATo,
  APrev: TTopazXObject);
var
  I, J: SizeInt;
  Field: TTopazXTypeRecordField;
  Destination: PByte;
begin
  if not Assigned(AFrom) or not Assigned(ATo) or not Assigned(ATo.FData) then
    exit;

  Destination := ATo.FData;
  if IsUnion then begin
    if (ATo.FTypData is TTopazXTypeRecordData) and
       (TTopazXTypeRecordData(ATo.FTypData).ActiveField >= 0) then begin
      I := TTopazXTypeRecordData(ATo.FTypData).ActiveField;
      if (I < Length(FFields)) and Assigned(FFields[I].XType) then
        ClearRecordFieldValue(FFields[I].XType, Destination + FFields[I].Offset);
      TTopazXTypeRecordData(ATo.FTypData).ActiveField := -1;
    end;
    Move(AFrom^, Destination^, TypeSize);
    exit;
  end;

  for I := Low(FFields) to High(FFields) do begin
    Field := FFields[I];
    if not Assigned(Field.XType) then begin
      Move((AFrom + Field.Offset)^, (Destination + Field.Offset)^,
        Field.FullSize);
      continue;
    end;

    for J := 0 to Field.Size - 1 do
      CopyRecordFieldValue(Field.XType,
        AFrom + Field.Offset + J * Field.XType.TypeSize,
        Destination + Field.Offset + J * Field.XType.TypeSize);
  end;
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
var
  I: SizeInt;
  Value: TTopazXObject;
begin
  Result := Name + '(';
  if IsUnion then begin
    I := TTopazXTypeRecordData(AObject.FTypData).ActiveField;
    if (I < 0) or (I >= Length(FFields)) then begin
      Result += ')';
      exit;
    end;
    Value := GetMember(AObject, FFields[I].NameHash, nil);
    Result += IntToStr(FFields[I].NameHash) + ': ';
    if Assigned(Value) then
      Result += Value.AsString(ASeen)
    else
      Result += '<unavailable>';
    Result += ')';
    exit;
  end;

  for I := Low(FFields) to High(FFields) do begin
    if I > Low(FFields) then
      Result += ', ';
    Result += IntToStr(FFields[I].NameHash) + ': ';
    Value := GetMember(AObject, FFields[I].NameHash, nil);
    if Assigned(Value) then
      Result += Value.AsString(ASeen)
    else
      Result += '<unavailable>';
  end;
  Result += ')';
end;

procedure TTopazXTypeRecord.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);

  AObject.FTypData := TTopazXTypeRecordData.Create(AObject);
  AObject.FData := AllocMem(TypeSize);
end;

procedure TTopazXTypeRecord.FinalizeObject(AObject: TTopazXObject);
var
  I, J: SizeInt;
  Field: TTopazXTypeRecordField;
  ActiveField: SizeInt;
  Data: PByte;
  RecordData, NestedData: TTopazXTypeRecordData;
begin
  if (AObject.FTypData is TTopazXTypeRecordData) and
     not TTopazXTypeRecordData(AObject.FTypData).OwnsStorage then begin
    TTopazXTypeRecordData(AObject.FTypData).Release;
    AObject.FTypData := nil;
    AObject.FData := nil;
    exit;
  end;

  Data := AObject.FData;
  if not TTopazXVirtualMachine(FVM).FShuttingDown then
    Destruct(AObject);

  if Assigned(Data) then begin
    RecordData := TTopazXTypeRecordData(AObject.FTypData);
    if IsUnion then begin
      ActiveField := RecordData.ActiveField;
      if (ActiveField >= 0) and (ActiveField < Length(FFields)) and
         Assigned(FFields[ActiveField].XType) then begin
        NestedData := GetNestedRecordData(RecordData, ActiveField);
        ClearRecordFieldValue(FFields[ActiveField].XType,
          Data + FFields[ActiveField].Offset, NestedData);
      end;
    end else
      for I := Low(FFields) to High(FFields) do begin
        Field := FFields[I];
        if not Assigned(Field.XType) then
          continue;
        NestedData := GetNestedRecordData(RecordData, I);
        for J := 0 to Field.Size - 1 do
          if J = 0 then
            ClearRecordFieldValue(Field.XType,
              Data + Field.Offset + J * Field.XType.TypeSize, NestedData)
          else
            ClearRecordFieldValue(Field.XType,
              Data + Field.Offset + J * Field.XType.TypeSize);
      end;
    FreeMem(Data);
    AObject.FData := nil;
  end;

  if Assigned(AObject.FTypData) then begin
    TTopazXTypeRecordData(AObject.FTypData).Release;
    AObject.FTypData := nil;
  end;
  inherited FinalizeObject(AObject);
end;

function TTopazXTypeRecord.NeedsConstruction: Boolean;
var
  Field: TTopazXTypeRecordField;
begin
  Result := Assigned(FConstructorCode);
  if Result or IsUnion then
    exit;
  for Field in FFields do
    if Assigned(Field.XType) and (Field.XType.WithoutAlias is TTopazXTypeRecord) and
       TTopazXTypeRecord(Field.XType.WithoutAlias).NeedsConstruction then
      exit(True);
end;

procedure TTopazXTypeRecord.ConstructMembers(AObject: TTopazXObject);
var
  I: SizeInt;
  Field: TTopazXTypeRecordField;
  Member: TTopazXTypeRecord;
  View: TTopazXObject;
begin
  if IsUnion then
    exit;
  for Field in FFields do begin
    if not Assigned(Field.XType) or
       not (Field.XType.WithoutAlias is TTopazXTypeRecord) then
      continue;
    Member := TTopazXTypeRecord(Field.XType.WithoutAlias);
    if not Member.NeedsConstruction then
      continue;
    View := GetMember(AObject, Field.NameHash, nil);
    if Field.Size = 1 then
      Member.Construct(View)
    else
      for I := 0 to Field.Size - 1 do
        Member.Construct(TTopazXTypeArrayData(View.TypData)[I]);
  end;
end;

procedure TTopazXTypeRecord.Construct(AObject: TTopazXObject);
var
  Chunk: TTopazXRuntimeChunk;
begin
  if not Assigned(AObject) or not NeedsConstruction then
    exit;
  FVM.GC.AddRoot(AObject);
  try
    ConstructMembers(AObject);
    if not Assigned(FConstructorCode) then
      exit;
    Chunk := TTopazXRuntimeChunk.Create(FConstructorCode,
      TTopazSourcePosition.Empty, FModuleID);
    FVM.RunChunk(Chunk, AObject);
  finally
    FVM.GC.RemoveRoot(AObject);
  end;
end;

function TTopazXTypeRecord.CopyValue(AObject: TTopazXObject): TTopazXObject;
begin
  Result := AObject;
  if Assigned(FDestructorCode) or not Assigned(AObject.FData) then
    exit;
  Result := AObject.Clone;
  Result.IsLiteral := False;
  Result.Collector := FVM.GC;
end;

procedure TTopazXTypeRecord.Destruct(AObject: TTopazXObject);
var
  Chunk: TTopazXRuntimeChunk;
begin
  if not Assigned(FDestructorCode) or
     not (AObject.FTypData is TTopazXTypeRecordData) or
     TTopazXTypeRecordData(AObject.FTypData).Destructed then
    exit;
  TTopazXTypeRecordData(AObject.FTypData).Destructed := True;
  Chunk := TTopazXRuntimeChunk.Create(FDestructorCode,
    TTopazSourcePosition.Empty, FModuleID);
  FVM.RunChunk(Chunk, AObject);
end;

function TTopazXTypeRecord.TypeSize: SizeInt;
begin
  Result := AlignRecordOffset(FLayoutSize, FLayoutAlignment);
end;

function TTopazXTypeRecord.ExternalFloatMask: Byte;
var
  FloatChunks, IntegerChunks: Byte;
  I: SizeInt;

  procedure MarkField(AField: TTopazXTypeRecordField; ABaseOffset: SizeInt);
  var
    J, K, StartChunk, EndChunk, Size: SizeInt;
    IsFloat: Boolean;
    Typ: TTopazXType;
  begin
    if not Assigned(AField.XType) then begin
      for K := Low(AField.SubFields) to High(AField.SubFields) do
        MarkField(AField.SubFields[K], ABaseOffset + AField.Offset);
      exit;
    end;

    Typ := AField.XType.WithoutAlias;
    if Typ is TTopazXTypeRecord then begin
      for J := 0 to AField.Size - 1 do
        for K := Low(TTopazXTypeRecord(Typ).FFields) to
          High(TTopazXTypeRecord(Typ).FFields) do
          MarkField(TTopazXTypeRecord(Typ).FFields[K],
            ABaseOffset + AField.Offset + J * Typ.TypeSize);
      exit;
    end;

    IsFloat := Typ.Kind in [okSingle, okDouble];
    Size := Typ.TypeSize * AField.Size;
    if Size <= 0 then
      exit;
    StartChunk := (ABaseOffset + AField.Offset) div SizeOf(QWord);
    EndChunk := (ABaseOffset + AField.Offset + Size - 1) div SizeOf(QWord);
    for K := StartChunk to EndChunk do
      if (K >= 0) and (K < 2) then
        if IsFloat then
          FloatChunks := FloatChunks or (1 shl K)
        else
          IntegerChunks := IntegerChunks or (1 shl K);
  end;

begin
  FloatChunks := 0;
  IntegerChunks := 0;
  for I := Low(FFields) to High(FFields) do
    MarkField(FFields[I], 0);
  Result := FloatChunks and not IntegerChunks;
end;

function TTopazXTypeRecord.GetHFAInfo(out AElementSize,
  AElementCount: Byte): Boolean;
var
  I, J, FieldIndex: SizeInt;
  Field: TTopazXTypeRecordField;
  Typ: TTopazXType;
  ExpectedOffset: SizeUInt;
begin
  AElementSize := 0;
  AElementCount := 0;
  ExpectedOffset := 0;
  Result := (not IsUnion) and (Length(FFields) > 0);

  if not Result then
    exit;

  for I := 0 to High(FFields) do begin
    FieldIndex := -1;
    for J := Low(FFields) to High(FFields) do
      if FFields[J].Offset = ExpectedOffset then begin
        FieldIndex := J;
        break;
      end;
    if FieldIndex < 0 then
      exit(False);

    Field := FFields[FieldIndex];
    if not Assigned(Field.XType) or
       (Field.XType.WithoutAlias is TTopazXTypeRecord) then
      exit(False);

    Typ := Field.XType.WithoutAlias;
    if not (Typ.Kind in [okSingle, okDouble]) then
      exit(False);
    if (AElementSize <> 0) and (AElementSize <> Typ.TypeSize) then
      exit(False);
    if Field.Size > 4 - AElementCount then
      exit(False);

    AElementSize := Typ.TypeSize;
    Inc(AElementCount, Field.Size);
    ExpectedOffset += Field.FullSize;
  end;

  Result := (AElementCount > 0) and (AElementCount <= 4);
  if not Result then begin
    AElementSize := 0;
    AElementCount := 0;
  end;
end;

function TTopazXTypeRecord.Cast(AObject: TTopazXObject; AType: TTopazXType; out
  ACasted: TTopazXObject): Boolean;
var
  i: SizeInt;
  entries: TTopazXTypeMapDataEntries;
begin
  Result := (AType.Kind = okMap) and (TTopazXTypeMap(AType).KeyType.CompatibileWith(FVM.GlobalTypes[TopazInbuiltBasicHashes[okUnicodeString]]) <> tclDifferent);

  if not Result then
    exit;

  entries := TTopazXTypeMapData(AObject.FTypData).FEntries;
  for i := 0 to High(entries) do begin
    if not Assigned(entries[i].Key) then
      continue;
    //if entries[i].Key.;
  end;
end;

function CompareRecordField(A: TTopazXTypeRecordField; const B: Pointer): TValueRelationship;
begin
  Result := CompareValue(A.NameHash, PUInt32(B)^);
end;

function TTopazXTypeRecord.GetMember(ABase: TTopazXObject;
  const ANameHash: UInt32; AState: Pointer): TTopazXObject;
var
  id: SizeInt;
  Field: TTopazXTypeRecordField;
  RecordData: TTopazXTypeRecordData;
begin
  id := specialize TTopazArrayHelper<TTopazXTypeRecordField>.BinaryFindElement(FFields, @ANameHash, @CompareRecordField);
  Result := nil;

  if (id < 0) or not Assigned(ABase) or not Assigned(ABase.FData) or
     not Assigned(FFields[id].XType) then
    exit;

  Field := FFields[id];
  if Field.Size <> 1 then begin
    if not Assigned(Field.ArrayViewType) then begin
      Field.ArrayViewType := TTopazXTypeArray.Create(Field.XType);
      Field.ArrayViewType.FVM := FVM;
      Field.ArrayViewType.Setup;
    end;
    Result := TTopazXObject.New(FVM, Field.ArrayViewType);
    Result.Collector := FVM.GC;
    TTopazXTypeArrayData(Result.TypData).Bind(ABase,
      PByte(ABase.FData) + Field.Offset, Field.XType, Field.Size);
    exit;
  end;

  if Field.XType.WithoutAlias is TTopazXTypeRecord then begin
    RecordData := TTopazXTypeRecordData(ABase.FTypData);
    Result := RecordData.NestedViews[id];
    if not Assigned(Result) then begin
      Result := TTopazXObject.New(FVM, Field.XType);
      if Assigned(Result.FData) then
        FreeMem(Result.FData);
      Result.FData := PByte(ABase.FData) + Field.Offset;
      TTopazXTypeRecordData(Result.FTypData).OwnsStorage := False;
      RecordData.NestedViews[id] := Result;
      RecordData.SetViewData(id, TTopazXTypeRecordData(Result.FTypData));
      ABase.AddChild(Result);
      Result.AddChild(ABase);
    end;
    Result.Collector := FVM.GC;
    exit;
  end;

  Result := TTopazXObject.New(FVM, Field.XType);
  if Field.XType.WithoutAlias is TTopazXTypeCString then begin
    if TTopazXTypeCString(Field.XType.WithoutAlias).Wide then
      TTopazXTypeCString(Field.XType.WithoutAlias).UpdateValueCWideString(
        Result, PWideChar(PPointer(PByte(ABase.FData) + Field.Offset)^))
    else
      TTopazXTypeCString(Field.XType.WithoutAlias).UpdateValueCString(
        Result, PChar(PPointer(PByte(ABase.FData) + Field.Offset)^));
  end else if Field.XType.WithoutAlias.Kind = okPointer then
    Result.FData := PPointer(PByte(ABase.FData) + Field.Offset)^
  else
    Field.XType.Assign(PByte(ABase.FData) + Field.Offset, Result, nil);
  Result.Collector := FVM.GC;
end;

function TTopazXTypeRecord.SetMember(ABase: TTopazXObject;
  const ANameHash: UInt32; AValue: TTopazXObject; AState: Pointer): Boolean;
var
  Id: SizeInt;
  Field: TTopazXTypeRecordField;
  FieldType: TTopazXType;
  Value, CastedValue: TTopazXObject;
  Destination: Pointer;
  RecordData: TTopazXTypeRecordData;
  NestedData: TTopazXTypeRecordData;
  PreviousField: SizeInt;
  I: SizeInt;
  View: TTopazXObject;
  Items: TTopazXTypeArrayData;
begin
  Result := False;
  if not Assigned(ABase) or not Assigned(ABase.FData) or not Assigned(AValue) then
    exit;

  Id := specialize TTopazArrayHelper<TTopazXTypeRecordField>.BinaryFindElement(
    FFields, @ANameHash, @CompareRecordField);
  if Id < 0 then
    exit;

  Field := FFields[Id];
  if not Assigned(Field.XType) then
    exit;

  if Field.Size <> 1 then begin
    if not (AValue.Typ.WithoutAlias is TTopazXTypeArray) then
      exit;
    Items := TTopazXTypeArrayData(AValue.TypData);
    if Items.Size > Field.Size then
      exit;
    View := GetMember(ABase, ANameHash, AState);
    for I := 0 to Items.Size - 1 do begin
      Value := Items[I];
      if Value.Typ <> Field.XType then begin
        if not Value.PerformCast(Field.XType, CastedValue) then
          exit;
        Value := CastedValue;
      end;
      TTopazXTypeArrayData(View.TypData)[I] := Value;
    end;
    if IsUnion then
      TTopazXTypeRecordData(ABase.FTypData).ActiveField := Id;
    exit(True);
  end;

  FieldType := Field.XType.WithoutAlias;
  Value := AValue;
  if AValue.Typ <> Field.XType then begin
    if not AValue.PerformCast(Field.XType, CastedValue) then
      exit;
    Value := CastedValue;
  end;

  Destination := PByte(ABase.FData) + Field.Offset;
  if IsUnion and
     (TTopazXTypeRecordData(ABase.FTypData).ActiveField >= 0) and
     (TTopazXTypeRecordData(ABase.FTypData).ActiveField <> Id) then begin
    RecordData := TTopazXTypeRecordData(ABase.FTypData);
    PreviousField := RecordData.ActiveField;
    NestedData := GetNestedRecordData(RecordData, PreviousField);
    if (PreviousField < Length(FFields)) and Assigned(FFields[PreviousField].XType) then
      ClearRecordFieldValue(FFields[PreviousField].XType,
        PByte(ABase.FData) + FFields[PreviousField].Offset,
        NestedData);
    if (PreviousField < Length(RecordData.ManagedFields)) and
       Assigned(RecordData.ManagedFields[PreviousField]) then begin
      ABase.RemoveChild(RecordData.ManagedFields[PreviousField]);
      RecordData.ManagedFields[PreviousField] := nil;
      RecordData.SetManagedData(PreviousField, nil);
    end;
    if not ((PreviousField < Length(FFields)) and
      Assigned(FFields[PreviousField].XType) and
      (FFields[PreviousField].XType.WithoutAlias.Kind in [okByte..okWideChar, okEnum]) and
      (FieldType.Kind in [okByte..okWideChar, okEnum])) then
      FillChar(ABase.FData^, TypeSize, 0);
    Destination := PByte(ABase.FData) + Field.Offset;
  end;

  if FieldType is TTopazXTypeRecord then begin
    RecordData := TTopazXTypeRecordData(ABase.FTypData);
    if Assigned(RecordData.ManagedFields[Id]) and
       (RecordData.ManagedFields[Id] <> Value) then
      ABase.RemoveChild(RecordData.ManagedFields[Id]);
    TTopazXTypeRecord(FieldType).CopyRecordMemory(Value.FData, Destination,
      TTopazXTypeRecordData(Value.FTypData).ActiveField,
      TTopazXTypeRecordData(Value.FTypData));
    if RecordData.ManagedFields[Id] <> Value then begin
      RecordData.ManagedFields[Id] := Value;
      RecordData.SetManagedData(Id, TTopazXTypeRecordData(Value.FTypData));
      ABase.AddChild(Value);
    end;
  end else if FieldType is TTopazXTypeString then begin
    case TTopazXTypeString(FieldType).FCoding of
      tscAnsi:
        PAnsiString(Destination)^ := AnsiString(Value.FData);
      tscWide:
        PWideString(Destination)^ := WideString(Value.FData);
      tscRaw, tscCustom:
        PRawByteString(Destination)^ := RawByteString(Value.FData);
      tscUnicode:
        PUnicodeString(Destination)^ := UnicodeString(Value.FData);
    end;
  end else if FieldType is TTopazXTypeCString then begin
    RecordData := TTopazXTypeRecordData(ABase.FTypData);
    if Assigned(RecordData.ManagedFields[Id]) and
       (RecordData.ManagedFields[Id] <> Value) then
      ABase.RemoveChild(RecordData.ManagedFields[Id]);
    if RecordData.ManagedFields[Id] <> Value then begin
      RecordData.ManagedFields[Id] := Value;
      ABase.AddChild(Value);
    end;
    PPointer(Destination)^ := Value.FData;
  end else if FieldType.Kind = okPointer then
    PPointer(Destination)^ := Value.FData
  else begin
    if not Assigned(Value.FData) then
      exit;
    Move(Value.FData^, Destination^, Field.XType.TypeSize);
  end;

  if IsUnion then
    TTopazXTypeRecordData(ABase.FTypData).ActiveField := Id;
  Result := True;
end;

{ TTopazXMethods }

function TTopazXMethods.GetHash(AIndex: SizeInt): UInt32;
begin
  if AIndex = -1 then
    Result := Count
  else if (AIndex >= 0) and (AIndex < Count) then
    Result := FArray[AIndex].NameHash
  else
    Result := 0;
end;

procedure TTopazXMethods.Rebuild;
begin
  FHashTable := BuildPerfectHashTable(@GetHash, FA, FM);
  FDirty := False;
end;

function TTopazXMethods.GetM: UInt32;
begin
  if FDirty then
    Rebuild;
  Result := FM;
end;

function TTopazXMethods.GetA: UInt32;
begin
  if FDirty then
    Rebuild;
  Result := FA;
end;

procedure TTopazXMethods.Refresh;
begin
  FDirty := True;
end;

procedure TTopazXMethods.AddMethod(AMethod: TTopazXFunction; ARefresh: Boolean);
begin
  Add(AMethod);

  if ARefresh then
    Refresh;
end;

function TTopazXMethods.GetMethodIndex(ANameHash: UInt32): SizeInt;
begin
  Result := -1;

  if Empty then
    exit;

  if FDirty then
    Rebuild;

  Result := FHashTable[(ANameHash * FA) and FM];

  if (Result < 0) or (FArray[Result].NameHash <> ANameHash) then
    exit(-1);
end;

{ TTopazXTypeFeatureUsingField }

constructor TTopazXTypeFeatureUsingField.Create(AName: TTopazSourceString;
  AType: TTopazXType);
begin
  Name := TopazUpperCase(AName);
  NameHash := Hash(Name);
  XType := AType;
end;

class operator TTopazXTypeFeatureUsingField. = (A,
  B: TTopazXTypeFeatureUsingField): Boolean;
begin
  Result := (A.NameHash = B.NameHash) and (A.XType = B.XType);
end;

{ TTopazXTypeFeature }

constructor TTopazXTypeFeature.Create;
begin
  inherited Create;

  FKind := okFeature;

  FMethods := TTopazXMethods.Create;
  FUsingFields := TTopazXTypeFeatureUsingFields.Create();
end;

destructor TTopazXTypeFeature.Destroy;
var
  I: SizeInt;
begin
  for I := Low(FProperties) to High(FProperties) do begin
    FProperties[I].Getter.Free;
    FProperties[I].Setter.Free;
    FProperties[I].Metadata.Free;
  end;
  FUsingFields.Free;
  FMethods.Free;

  inherited Destroy;
end;

procedure TTopazXTypeFeature.AddProperty(const AName: TTopazSourceString;
  AGetter, ASetter: TTopazXFunctionOverload; AMetadata: TTopazXDetailedAtom);
begin
  SetLength(FProperties, Length(FProperties) + 1);
  with FProperties[High(FProperties)] do begin
    Name := AName;
    NameHash := Hash(TopazUpperCase(AName));
    Getter := AGetter;
    Setter := ASetter;
    Metadata := AMetadata;
  end;
end;

function TTopazXTypeFeature.PropertyCount: SizeInt;
begin
  Result := Length(FProperties);
end;

function TTopazXTypeFeature.PropertyAt(AIndex: SizeInt): TTopazXFeatureProperty;
begin
  Result := FProperties[AIndex];
end;

function TTopazXTypeFeature.CompatibileWith(const AType: TTopazXType
  ): TTopazXTypeCompabilityLevel;
begin
  Result := tclDifferent;
end;

function TTopazXTypeFeature.IsDeclarable: Boolean;
begin
  Result := False;
end;

{ TTopazXTypeComponentField }

constructor TTopazXTypeComponentField.Create(AName: TTopazSourceString;
  AType: TTopazXType; AIsPublic: Boolean; AGetter,
  ASetter: TTopazXFunctionOverload);
begin
  Name := TopazUpperCase(AName);
  SourceName := AName;
  NameHash := Hash(Name);
  XType := AType;
  IsPublic := AIsPublic;
  Getter := AGetter;
  Setter := ASetter;
  Metadata := nil;
end;

{ TTopazXTypeComponentFields }

function TTopazXTypeComponentFields.GetHash(AIndex: SizeInt): UInt32;
begin
  if AIndex = -1 then
    Result := Length(Elements)
  else if (AIndex >= 0) and (AIndex < Length(Elements)) then
    Result := Elements[AIndex].NameHash
  else
    Result := 0;
end;

procedure TTopazXTypeComponentFields.Init;
begin
  FHashTable := nil;
  FDirty := False;
end;

procedure TTopazXTypeComponentFields.Done;
var
  I: SizeInt;
begin
  for I := Low(Elements) to High(Elements) do begin
    if Assigned(Elements[I].Getter) then
      FreeAndNil(Elements[I].Getter);
    if Assigned(Elements[I].Setter) then
      FreeAndNil(Elements[I].Setter);
    FreeAndNil(Elements[I].Metadata);
  end;

  Elements := nil;
end;

procedure TTopazXTypeComponentFields.Rebuild;
begin
  FHashTable := BuildPerfectHashTable(@GetHash, A, M);
  FDirty := False;
end;

procedure TTopazXTypeComponentFields.Refresh;
begin
  FDirty := True;
end;

procedure TTopazXTypeComponentFields.AddField(
  AField: TTopazXTypeComponentField; ARefresh: Boolean);
begin
  Insert(AField, Elements, Length(Elements));

  if ARefresh then
    Refresh;
end;

function TTopazXTypeComponentFields.GetFieldIndex(ANameHash: UInt32): SizeInt;
begin
  Result := -1;

  if Length(Elements) = 0 then
    exit;

  if FDirty then
    Rebuild;

  Result := FHashTable[(ANameHash * A) and M];

  if (Result < 0) or (Elements[Result].NameHash <> ANameHash) then
    exit(-1);
end;

{ TTopazXFeaturedMethods }

procedure TTopazXFeaturedMethods.ElementFree(var AElement: TTopazXFunction);
begin
  inherited ElementFree(AElement);
end;

{ TTopazXTypeComponent }

constructor TTopazXTypeComponent.Create;
begin
  inherited Create;

  FKind := okInstance;

  FFields.Init;
  FStatics.Init;
  FMethods := TTopazXFeaturedMethods.Create;
  FFeatures := TTopazXTypeFeatures.Create();

  FDefaultConstructor := TTopazXRuntimeChunk.Empty;
  FDefaultDestructor := TTopazXRuntimeChunk.Empty;
end;

destructor TTopazXTypeComponent.Destroy;
begin
  if Assigned(FStaticRoot) then begin
    if Assigned(FVM) and Assigned(FVM.GC) then
      FVM.GC.RemoveRoot(FStaticRoot);
    FreeAndNil(FStaticRoot);
  end;

  FMethods.Free;
  FFeatures.Free;
  FFields.Done;
  FStatics.Done;

  inherited Destroy;
end;

function TTopazXTypeComponent.AddField(AField: TTopazXTypeComponentField
  ): Boolean;
begin
  Result := False;

  if FFields.GetFieldIndex(AField.NameHash) >= 0 then
    exit;

  FFields.AddField(AField);
  Result := True;
end;

procedure TTopazXTypeComponent.AddStatic(AField: TTopazXTypeComponentField);
var
  Id: SizeInt;
  Value: TTopazXObject;
  GetFunc: TTopazXFunctionOverload = nil;
  SetFunc: TTopazXFunctionOverload = nil;
begin
  if not Assigned(FStaticRoot) then begin
    FStaticRoot := TTopazXCollectableObject.Create;
    FStaticRoot.Collector := FVM.GC;
    FVM.GC.AddRoot(FStaticRoot);
  end;

  Id := Length(FStaticValues);
  FStatics.AddField(AField);
  SetLength(FStaticValues, Id + 1);

  Value := AField.XType.DefaultValue;
  FStaticRoot.AddChild(Value);
  FStaticValues[Id] := Value;

  if AField.XType.Kind <> okProperty then
    exit;

  if Assigned(AField.Getter) then
    GetFunc := AField.Getter.Clone;
  if Assigned(AField.Setter) then
    SetFunc := AField.Setter.Clone;

  if Assigned(GetFunc) or Assigned(SetFunc) then
    TTopazXTypeProperty(AField.XType).SetFuncs(Value, GetFunc, SetFunc);
end;

function TTopazXTypeComponent.IsPrivateData(ANameHash: UInt32): Boolean;
var
  Id: SizeInt;
begin
  Id := FFields.GetFieldIndex(ANameHash);
  if Id >= 0 then
    exit(not FFields.Elements[Id].IsPublic);

  Id := FStatics.GetFieldIndex(ANameHash);
  Result := (Id >= 0) and not FStatics.Elements[Id].IsPublic;
end;

function TTopazXTypeComponent.StaticMethod(ANameHash: UInt32;
  APublicOnly: Boolean): TTopazXObject;
var
  Id: SizeInt;
  Flags: TTopazFunctionPrototypeFlags;
begin
  Result := nil;
  Id := FMethods.GetMethodIndex(ANameHash);
  if Id < 0 then
    exit;

  Flags := FMethods[Id].Overloads.First.Prototype.Flags;
  if (fpfStatic in Flags) and (not APublicOnly or (fpfPublic in Flags)) then
    Result := FMethods[Id].OverloadsObject(FVM);
end;

function TTopazXTypeComponent.GetStatic(ANameHash: UInt32;
  APublicOnly: Boolean; AState: Pointer): TTopazXObject;
var
  Id: SizeInt;
begin
  Id := FStatics.GetFieldIndex(ANameHash);
  if Id < 0 then
    exit(StaticMethod(ANameHash, APublicOnly));

  Result := nil;
  if APublicOnly and not FStatics.Elements[Id].IsPublic then
    exit;

  Result := FStaticValues[Id];
  if Result.Typ.Kind = okProperty then
    Result := TTopazXTypeProperty(Result.Typ).GetValue(Result, TypeObject, AState);
end;

function TTopazXTypeComponent.SetStatic(ANameHash: UInt32;
  AValue: TTopazXObject; AState: Pointer): Boolean;
var
  Id: SizeInt;
  Field: TTopazXTypeComponentField;
  CastedValue: TTopazXObject;
  Args: TTopazXObjectArray;
begin
  Id := FStatics.GetFieldIndex(ANameHash);
  if Id < 0 then
    exit(False);

  Field := FStatics.Elements[Id];
  if Field.XType.Kind <> okProperty then begin
    if FStaticValues[Id] = AValue then
      exit(True);

    if Field.XType <> AValue.Typ then begin
      if not AValue.PerformCast(Field.XType, CastedValue) then
        FVM.InternalRaiseTopazException(PTopazXVirtualMachineRunState(AState)^,
          recIncompatibileTypes, [Field.XType.Name, AValue.Typ.Name]);
      AValue := CastedValue;
    end;

    FStaticRoot.RemoveChild(FStaticValues[Id]);
    FStaticValues[Id] := AValue;
    AValue.Collector := FVM.GC;
    FStaticRoot.AddChild(AValue);
    exit(True);
  end;

  if not Assigned(Field.Setter) then
    exit(False);

  Args := TTopazXObjectArray.Create(TypeObject, AValue);
  if Field.Setter.CheckCompatibilityWith(Args) = focNo then
    exit(False);

  FVM.InternalCallOverload(PTopazXVirtualMachineRunState(AState)^,
    Field.Setter, Args, False);
  Result := True;
end;

procedure TTopazXTypeComponent.AddMethodVia(ANameHash: UInt32; AFeature: TTopazXTypeFeature);
begin
  SetLength(FViaHashes, Length(FViaHashes) + 1);
  SetLength(FViaFeatures, Length(FViaFeatures) + 1);
  FViaHashes[High(FViaHashes)] := ANameHash;
  FViaFeatures[High(FViaFeatures)] := AFeature;
end;

function TTopazXTypeComponent.FindViaFeature(ANameHash: UInt32): TTopazXTypeFeature;
var
  I: SizeInt;
begin
  Result := nil;
  for I := Low(FViaHashes) to High(FViaHashes) do
    if FViaHashes[I] = ANameHash then
      exit(FViaFeatures[I]);
end;

function TTopazXTypeComponent.GetFeatureMember(AFeatureHash, ANameHash: UInt32): TTopazXObject;
var
  I, Id: SizeInt;
begin
  Result := nil;
  for I := 0 to FFeatures.Count - 1 do
    if Hash(TopazUpperCase(FFeatures[I].CustomName)) = AFeatureHash then begin
      Id := FFeatures[I].Methods.GetMethodIndex(ANameHash);
      if Id >= 0 then
        exit(FFeatures[I].Methods[Id].OverloadsObject(FVM));
    end;
end;

function TTopazXTypeComponent.AddFeature(AFeature: TTopazXTypeFeature): Boolean;
begin
  Result := False;

  if FFeatures.Find(AFeature) >= 0 then
    exit;

  FFeatures.Add(AFeature);
  Result := True;
end;

function TTopazXTypeComponent.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(FVM, Self);
end;

function TTopazXTypeComponent.CompatibileWith(const AType: TTopazXType
  ): TTopazXTypeCompabilityLevel;
var
  I: SizeInt;
begin
  if AType = Self then
    Result := tclExact
  else if AType is TTopazXTypeFeature then begin
    Result := tclDifferent;
    for I := 0 to FFeatures.Count - 1 do
      if FFeatures[I] = AType then
        exit(tclSimilar);
  end else
    Result := tclDifferent;
end;

procedure TTopazXTypeComponent.InitializeObject(AObject: TTopazXObject);
var
  I: SizeInt;
  GetFunc, SetFunc: TTopazXFunctionOverload;
  InitRoot: TTopazXCollectableObject;
begin
  InitRoot := nil;
  try
    if Assigned(FVM) and Assigned(FVM.GC) then begin
      InitRoot := TTopazXCollectableObject.Create;
      InitRoot.Collector := FVM.GC;
      FVM.GC.AddRoot(InitRoot);
      InitRoot.AddChild(AObject);
    end;

    AObject.FData := GetMem(Length(FFields.Elements) * SizeOf(TTopazXObject));

    if not Assigned(AObject.FData) then
      exit;

    for I := 0 to Length(FFields.Elements) - 1 do begin
      PTopazXObject(AObject.FData)[I] := FFields.Elements[I].XType.DefaultValue;
      AObject.AddChild(PTopazXObject(AObject.FData)[I]);

      if FFields.Elements[I].XType.Kind <> okProperty then
        continue;

      if Assigned(FFields.Elements[I].Getter) then
        GetFunc := FFields.Elements[I].Getter.Clone
      else
        GetFunc := nil;
      if Assigned(FFields.Elements[I].Setter) then
        SetFunc := FFields.Elements[I].Setter.Clone
      else
        SetFunc := nil;

      if Assigned(GetFunc) or Assigned(SetFunc) then
        TTopazXTypeProperty(FFields.Elements[I].XType).SetFuncs(
          PTopazXObject(AObject.FData)[I], GetFunc, SetFunc);
    end;

    if Assigned(FDefaultConstructor.Code) then
      FVM.RunChunk(FDefaultConstructor, AObject);
  finally
    if Assigned(InitRoot) then begin
      FVM.GC.RemoveRoot(InitRoot);
      InitRoot.Free;
    end;
  end;
end;

procedure TTopazXTypeComponent.FinalizeObject(AObject: TTopazXObject);
begin
  if Assigned(FDefaultDestructor.Code) and Assigned(AObject.FData) and
     not AObject.IsFinalized and not TTopazXVirtualMachine(FVM).FShuttingDown then begin
    AObject.IsFinalized := True;
    FVM.RunChunk(FDefaultDestructor, AObject);
  end;

  if Assigned(AObject.FData) then
    FreeMem(AObject.FData);

  AObject.FData := nil;
end;

function TTopazXTypeComponent.CopyData(AObject: TTopazXObject): Pointer;
begin
  Result := inherited CopyData(AObject);
end;

procedure TTopazXTypeComponent.Assign(AFrom: Pointer; ATo, APrev: TTopazXObject);
begin
  inherited Assign(AFrom, ATo, APrev);
end;

function TTopazXTypeComponent.GetExternalPointer(AObject: TTopazXObject; out
  AFree: Boolean): Pointer;
begin
  Result := AObject.FData;
end;

function TTopazXTypeComponent.AsString(AObject: TTopazXObject;
  var ASeen: TTopazXObjectArray): UnicodeString;
begin
  Result := inherited AsString(AObject, ASeen);
end;

function TTopazXTypeComponent.TypeSize: SizeInt;
begin
  Result := SizeOf(Pointer);
end;

function TTopazXTypeComponent.Cast(AObject: TTopazXObject; AType: TTopazXType; out
  ACasted: TTopazXObject): Boolean;
begin
  Result := False;
end;

function TTopazXTypeComponent.ObjectHash(AObject: TTopazXObject): UInt64;
begin
  Result := inherited ObjectHash(AObject);
end;

function TTopazXTypeComponent.Compare(AThisTyped, AAnother: TTopazXObject
  ): TValueRelationship;
begin
  Result := inherited Compare(AThisTyped, AAnother);
end;

function TTopazXTypeComponent.GetMember(ABase: TTopazXObject;
  const ANameHash: UInt32; AState: Pointer): TTopazXObject;

  function Lookup: TTopazXObject;
  var
    I, Id: SizeInt;
    ViaFeature: TTopazXTypeFeature;
  begin
    Result := nil;
    if not Assigned(ABase) then begin
      Id := FMethods.GetMethodIndex(ANameHash);
      if (Id >= 0) and
         (fpfConstructor in FMethods[Id].Overloads.First.Prototype.Flags) and
         (fpfPublic in FMethods[Id].Overloads.First.Prototype.Flags) then
        exit(FMethods[Id].OverloadsObject(FVM));
      exit(GetStatic(ANameHash, True, AState));
    end;

    Id := FFields.GetFieldIndex(ANameHash);
    if Id >= 0 then begin
      if FFields.Elements[Id].IsPublic then
        Result := PTopazXObject(ABase.Data)[Id];
      exit;
    end;

    if FStatics.GetFieldIndex(ANameHash) >= 0 then
      exit(GetStatic(ANameHash, True, AState));

    Id := FMethods.GetMethodIndex(ANameHash);
    if (Id >= 0) and
       not (fpfConstructor in FMethods[Id].Overloads.First.Prototype.Flags) and
       (fpfPublic in FMethods[Id].Overloads.First.Prototype.Flags) then
      exit(FMethods[Id].OverloadsObject(FVM));

    ViaFeature := FindViaFeature(ANameHash);
    if Assigned(ViaFeature) then begin
      Id := ViaFeature.Methods.GetMethodIndex(ANameHash);
      if (Id >= 0) and (fpfPublic in ViaFeature.Methods[Id].Overloads.First.Prototype.Flags) then
        exit(ViaFeature.Methods[Id].OverloadsObject(FVM));
    end;

    for I := 0 to FFeatures.Count - 1 do begin
      Id := FFeatures[I].Methods.GetMethodIndex(ANameHash);
      if (Id >= 0) and (fpfPublic in FFeatures[I].Methods[Id].Overloads.First.Prototype.Flags) then
        exit(FFeatures[I].Methods[Id].OverloadsObject(FVM));
    end;
  end;

begin
  Result := Lookup;
  if Assigned(Result) and (Result.Typ.Kind = okProperty) then
    Result := TTopazXTypeProperty(Result.Typ).GetValue(Result, ABase, AState);
end;

function TTopazXTypeComponent.GetSelfMember(ABase: TTopazXObject;
  const ANameHash: UInt32; AState: Pointer): TTopazXObject;

  function Lookup: TTopazXObject;
  var
    I, Id: SizeInt;
    ViaFeature: TTopazXTypeFeature;
  begin
    Result := nil;
    Id := FFields.GetFieldIndex(ANameHash);
    if Id >= 0 then
      exit(PTopazXObject(ABase.Data)[Id]);

    if FStatics.GetFieldIndex(ANameHash) >= 0 then
      exit(GetStatic(ANameHash, False, AState));

    Id := FMethods.GetMethodIndex(ANameHash);
    if (Id >= 0) and
       not (fpfConstructor in FMethods[Id].Overloads.First.Prototype.Flags) then
      exit(FMethods[Id].OverloadsObject(FVM));

    ViaFeature := FindViaFeature(ANameHash);
    if Assigned(ViaFeature) then begin
      Id := ViaFeature.Methods.GetMethodIndex(ANameHash);
      if Id >= 0 then
        exit(ViaFeature.Methods[Id].OverloadsObject(FVM));
    end;

    for I := 0 to FFeatures.Count - 1 do begin
      Id := FFeatures[I].Methods.GetMethodIndex(ANameHash);
      if Id >= 0 then
        exit(FFeatures[I].Methods[Id].OverloadsObject(FVM));
    end;
  end;

begin
  Result := Lookup;
  if Assigned(Result) and (Result.Typ.Kind = okProperty) then
    Result := TTopazXTypeProperty(Result.Typ).GetValue(Result, ABase, AState);
end;

function TTopazXTypeComponent.GetPropertyIndexer(ABase: TTopazXObject;
  AGetter: Boolean): TTopazXFunctionOverload;
begin
  Result := inherited GetPropertyIndexer(ABase, AGetter);
end;

function TTopazXTypeComponent.SetMember(ABase: TTopazXObject;
  const ANameHash: UInt32; AValue: TTopazXObject; AState: Pointer): Boolean;
var
  Id: SizeInt;
  Field: TTopazXTypeComponentField;
  CurrentValue, CastedValue: TTopazXObject;
  Args: TTopazXObjectArray;
begin
  Id := FFields.GetFieldIndex(ANameHash);
  if Id < 0 then
    exit(SetStatic(ANameHash, AValue, AState));

  Field := FFields.Elements[Id];
  if Field.XType.Kind <> okProperty then begin
    CurrentValue := PTopazXObject(ABase.FData)[Id];
    if CurrentValue = AValue then
      exit(True);

    if Field.XType <> AValue.Typ then begin
      if not AValue.PerformCast(Field.XType, CastedValue) then
        FVM.InternalRaiseTopazException(PTopazXVirtualMachineRunState(AState)^,
          recIncompatibileTypes, [Field.XType.Name, AValue.Typ.Name]);
      AValue := CastedValue;
    end;

    if Assigned(CurrentValue) then
      ABase.RemoveChild(CurrentValue);
    PTopazXObject(ABase.FData)[Id] := AValue;
    AValue.Collector := FVM.GC;
    ABase.AddChild(AValue);
    exit(True);
  end;

  if not Assigned(Field.Setter) then
    exit(False);

  Args := TTopazXObjectArray.Create(ABase, AValue);
  if Field.Setter.CheckCompatibilityWith(Args) = focNo then
    exit(False);

  FVM.InternalCallOverload(PTopazXVirtualMachineRunState(AState)^,
    Field.Setter, Args, False);
  Result := True;
end;

function TTopazXTypeComponent.Supports(AIID: TGuid): Boolean;
begin
  Result := False;
end;

{ TTopazXTypeMetaType }

constructor TTopazXTypeMetaType.Create(const AOfType: TTopazXType);
begin
  inherited Create;

  FKind := okMetaType;

  FOfType := AOfType;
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

class function TTopazXObject.NewObject(ATyp: TTopazXType; AIsLiteral: Boolean
  ): TTopazXObject;
begin
  Result := TTopazXObject.Create(ATyp, AIsLiteral);
end;

constructor TTopazXObject.Create(ATyp: TTopazXType; AIsLiteral: Boolean);
begin
  inherited Create;

  FTyp := nil;
  Recreate(ATyp, AIsLiteral);
end;

destructor TTopazXObject.Destroy;
begin
  Kill;

  inherited Destroy;
end;

procedure TTopazXObject.Recreate(ATyp: TTopazXType; AIsLiteral: Boolean);
begin
  FData := nil;
  FTyp := ATyp;
  FTypData := nil;
  IsLiteral := AIsLiteral;

  if Assigned(FTyp) then
    FTyp.InitializeObject(Self);
end;

procedure TTopazXObject.Kill;
begin
  if Assigned(FTyp) then
    FTyp.FinalizeObject(Self);

  inherited Kill;

  FData := nil;
  FTyp := nil;
  FTypData := nil;
end;

class function TTopazXObject.New(AVM: TTopazXVirtualMachine; ATyp: TTopazXType;
  AIsLiteral: Boolean): TTopazXObject;
begin
  Result := nil;

  if Assigned(AVM) and Assigned(AVM.GC) then
    Result := TTopazXObject(AVM.GC.ReuseObject);

  if Assigned(Result) then
    Result.Recreate(ATyp, AIsLiteral)
  else
    Result := NewObject(ATyp, AIsLiteral);

  if Assigned(AVM) and Assigned(AVM.GC) and not AIsLiteral then
    Result.Collector := AVM.GC;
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
  Result.IsLiteral := IsLiteral;
  Result.Collector := FCollector;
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

  if IsLiteral and Assigned(FTyp) then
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

function TTopazXObject.IsNil: Boolean;
begin
  Result := (CoreObjectKind in [okInstance, okEvent, okPointer]) and not Assigned(FData);
end;

function TTopazXObject.IsCollectionEnabled: Boolean;
begin
  Result := True;
end;

function TTopazXObject.IsRecyclable: Boolean;
begin
  Result := True;
end;

function TTopazXObject.IsArgumentStoreable: Boolean;
begin
  Result := Assigned(FTyp) and FTyp.IsArgumentStoreable;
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
var
  SourceType, DestType: TTopazXType;
begin
  Result := False;
  AResult := nil;
  SourceType := FTyp.WithoutAlias;
  DestType := AType.WithoutAlias;

  if (FTyp.WithoutAlias.Kind = okPointer) and IsNil and
    (AType.WithoutAlias.Kind = okInstance) then begin
    AResult := Self;
    Result := True;
  end else if (FTyp.WithoutAlias.Kind = okEvent) and
    (AType.WithoutAlias.Kind = okEvent) and
    (FTyp.CompatibileWith(AType) = tclExact) then begin
    AResult := Self;
    Result := True;
  end else if (FTyp.WithoutAlias.Kind = okEvent) and
    (AType.WithoutAlias.Kind = okEvent) and
    (FTyp.CompatibileWith(AType) = tclSimilar) then begin
    AResult := TTopazXObject.New(AType.VM, AType);
    Result := TTopazXTypeEvent(DestType).Add(AResult, Self);
  end else if (FTyp.WithoutAlias.Kind = okFunctionOverloads) and (AType.WithoutAlias.Kind = okEvent) then begin
    AResult := TTopazXObject.New(AType.VM, AType);
    TTopazXTypeEvent(DestType).Add(AResult, Self);
    Result := TTopazXTypeEventList(AResult.FData).Count > 0;
  end else if AType.IsAuto and (FTyp.WithoutAlias.Kind in [okInstance, okEvent, okFunctionOverloads, okTask, okMap, okArray]) then begin
    AResult := Self;
    Result := True;
    exit;
  end else if AType.IsAuto and (SourceType is TTopazXTypeRecord) then begin
    AResult := TTopazXTypeRecord(SourceType).CopyValue(Self);
    Result := True;
    exit;
  end else if AType.IsAuto then begin
    AResult := TTopazXObject.New(AType.VM, AType);
    begin
      if TTopazXTypeAutoData(AResult.FTypData).FType.Kind = okInstance then
        ; // todo: inst -> dec ref
      TTopazXTypeAutoData(AResult.FTypData).FType.FinalizeObject(AResult);
      AResult.FData := CopyData; // todo: inst -> inc ref
      TTopazXTypeAutoData(AResult.FTypData).FType := FTyp;
      TTopazXTypeAutoData(AResult.FTypData).FTypeData := CopyTypData(AResult);
    end;

    Result := True;
  end else if (SourceType.Kind = okPointer) and (DestType.Kind = okPointer) then begin
    AResult := TTopazXObject.New(AType.FVM, AType);
    AResult.FData := FData;
    Result := True;
  end else if (SourceType.Kind in [okByte..okBoolean]) and
    (DestType.Kind in [okByte..okBoolean]) and
    ((SourceType <> FTyp) or (DestType <> AType)) then begin
    Result := SourceType.Cast(Self, DestType, AResult);
    if Result and Assigned(AResult) and (AResult <> Self) then
      AResult.FTyp := AType;
  end else
    Result := FTyp.Cast(Self, AType, AResult);

  if Result then
    AResult.Collector := AType.FVM.GC;
end;

function TTopazXObject.PerformUnaryOperationEx(const AOperator:
  TTopazSourceTokenKind): TTopazXManagedObject;
var
  Obj: TTopazXObject;
begin
  PerformUnaryOperation(AOperator, Obj);
  Result := Obj;
end;

function TTopazXObject.PerformBinaryOperationEx(AOther: TTopazXManagedObject;
  const AOperator: TTopazSourceTokenKind): TTopazXManagedObject;
var
  Obj: TTopazXObject;
begin
  PerformBinaryOperation(TTopazXObject(AOther), AOperator, Obj);
  Result := Obj;
end;

procedure TTopazXObject.PerformUnaryOperation(
  const AOperator: TTopazSourceTokenKind; var AResult: TTopazXObject);
var
  Kind: TTopazObjectKind;
  ResultKind: TTopazObjectKind;
  OperatorProc: TTopazInbuiltOperatorProc;
begin
  AResult := nil;
  Kind := TargetType.CurrentKind;
  ResultKind := TopazInbuiltOperators.Results[AOperator, Kind, okNone];

  if ResultKind <> okNone then begin
    AResult := TTopazXObject.New(FTyp.FVM, FTyp.FVM.BasicTypeByKind(ResultKind));
    if (Kind = okLongInt) and (AOperator = stkMinus) and
       (ResultKind = okLongInt) then
      PLongint(AResult.FData)^ := -PLongint(FData)^
    else begin
      OperatorProc := TopazInbuiltOperators.Procs[AOperator, Kind, okNone];
      OperatorProc([FData], AResult.FData);
    end;
  end;
end;

procedure TTopazXObject.PerformBinaryOperation(AOther: TTopazXObject;
  const AOperator: TTopazSourceTokenKind; var AResult: TTopazXObject);
var
  LKind, RKind: TTopazObjectKind;
  ResultKind: TTopazObjectKind;
  LType, RType: TTopazXType;
  OperatorProc: TTopazInbuiltOperatorProc;
  LInteger, RInteger: LongInt;
  I: SizeInt;
  Item, MapKey: TTopazXObject;
  KeyType: TTopazXType;
begin
  AResult := nil;
  LType := TargetType;
  RType := AOther.TargetType;
  LKind := LType.CurrentKind;
  RKind := RType.CurrentKind;

  if (AOperator = stkIn) and (RKind = okMap) then begin
    AResult := TTopazXObject.New(FTyp.FVM, FTyp.FVM.BasicTypeByKind(okBoolean));
    PBoolean(AResult.FData)^ := False;
    MapKey := Self;
    KeyType := TTopazXTypeMap(RType.WithoutAlias).KeyType;
    if Typ.CompatibileWith(KeyType) <> tclExact then begin
      if not PerformCast(KeyType, MapKey) then
        exit;
      MapKey.Collector := FTyp.FVM.GC;
      if (MapKey <> Self) and (MapKey.Compare(Self) <> 0) then
        exit;
    end;
    PBoolean(AResult.FData)^ := Assigned(TTopazXTypeMapData(AOther.TypData).GetElement(MapKey));
    exit;
  end;

  if (AOperator = stkIn) and (RKind = okArray) then begin
    AResult := TTopazXObject.New(FTyp.FVM, FTyp.FVM.BasicTypeByKind(okBoolean));
    PBoolean(AResult.FData)^ := False;
    with TTopazXTypeArrayData(AOther.TypData) do
      for I := 0 to Size - 1 do begin
        Item := GetElement(I);
        if Assigned(Item) and (Item.Compare(Self) = 0) then begin
          PBoolean(AResult.FData)^ := True;
          Break;
        end;
      end;
    exit;
  end;

  ResultKind := TopazInbuiltOperators.Results[AOperator, LKind, RKind];
  if ResultKind <> okNone then begin
    AResult := TTopazXObject.New(FTyp.FVM, FTyp.FVM.BasicTypeByKind(ResultKind));
    if (LKind = okLongInt) and (RKind = okLongInt) and
       (ResultKind = okBoolean) and
       (AOperator in [stkEqual, stkNotEqual, stkDifference, stkLess,
         stkGreater, stkLessEqual, stkGreaterEqual]) then begin
      LInteger := PLongInt(FData)^;
      RInteger := PLongInt(AOther.FData)^;
      case AOperator of
        stkEqual: PBoolean(AResult.FData)^ := LInteger = RInteger;
        stkNotEqual, stkDifference:
          PBoolean(AResult.FData)^ := LInteger <> RInteger;
        stkLess: PBoolean(AResult.FData)^ := LInteger < RInteger;
        stkGreater: PBoolean(AResult.FData)^ := LInteger > RInteger;
        stkLessEqual: PBoolean(AResult.FData)^ := LInteger <= RInteger;
        stkGreaterEqual: PBoolean(AResult.FData)^ := LInteger >= RInteger;
      end;
    end else if (LKind = okLongInt) and (RKind = okLongInt) and
       (ResultKind = okLongInt) and
       (AOperator in [stkPlus, stkMinus, stkAsterisk, stkMod]) then begin
      case AOperator of
        stkPlus:
          PLongInt(AResult.FData)^ := PLongInt(FData)^ + PLongInt(AOther.FData)^;
        stkMinus:
          PLongInt(AResult.FData)^ := PLongInt(FData)^ - PLongInt(AOther.FData)^;
        stkAsterisk:
          PLongInt(AResult.FData)^ := PLongInt(FData)^ * PLongInt(AOther.FData)^;
        stkMod:
          PLongInt(AResult.FData)^ := PLongInt(FData)^ mod PLongInt(AOther.FData)^;
      end;
    end else begin
      OperatorProc := TopazInbuiltOperators.Procs[AOperator, LKind, RKind];
      OperatorProc([FData, AOther.FData,
        Pointer(PtrUInt(AOperator)), Pointer(PtrUInt(LKind)),
        Pointer(PtrUInt(RKind)), Pointer(PtrUInt(ResultKind))], AResult.FData);
    end;
  end;
end;

function TTopazXObject.Supports(AIID: TGuid): Boolean;
begin
  Result := False;

  if CoreObjectKind <> okInstance then
    exit;

  Result := FTyp.WithoutAlias.Supports(AIID);
end;

{ TTopazXStaticObject }

procedure TTopazXStaticAttributeObject.Kill;
begin
  // Metadata may outlive its module-owned attribute type during shutdown.
  FTypData.Free;
  FTypData := nil;
  FTyp := nil;
  inherited Kill;
end;

function TTopazXStaticObject.IsCollectionEnabled: Boolean;
begin
  Result := False;
end;

function TTopazXStaticObject.IsRecyclable: Boolean;
begin
  Result := False;
end;

{ TTopazXAnyVariable }

constructor TTopazXAnyVariable.Create;
begin
  inherited Create;

  FName := '';
  FNameHash := 0;
  FKind := vkAny;
end;

function TTopazXAnyVariable.NameHash: UInt32;
begin
  if FNameHash = 0 then
    FNameHash := Hash(FName);

  Result := FNameHash;
end;

function TTopazXAnyVariable.Assign(AObject: TTopazXObject): Boolean;
begin
  Result := False;
end;

function TTopazXAnyVariable.IsCollectionEnabled: Boolean;
begin
  Result := True;
end;

{ TTopazXVariable }

function TTopazXVariable.GetValue: TTopazXObject;
begin
  FExclusive := False;
  FOwnedClean := False;
  Result := FValue;
end;

procedure TTopazXVariable.SetValue(const AValue: TTopazXObject);
begin
  FExclusive := False;
  if FValue = AValue then
    exit;

  if Assigned(FValue) then
    RemoveChild(FValue);

  FValue := AValue;
  FValue.Collector := FTyp.FVM.GC;
  AddChild(FValue);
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

  ATyp.FVM.GC.AddRoot(Self);
  try
    if not Assigned(ADefaultValue) then
      Assign(GetDefaultValue)
    else
      Assign(ADefaultValue);
  finally
    ATyp.FVM.GC.RemoveRoot(Self);
  end;
end;

destructor TTopazXVariable.Destroy;
begin
  //if Assigned(FValue) then
  //  RemoveChild(FValue);

  inherited Destroy;
end;

procedure TTopazXVariable.RebindValue(AObject: TTopazXObject);
begin
  FExclusive := False;
  if FValue = AObject then
    exit;

  if Assigned(FValue) and Assigned(AObject) and (FChildrenCount = 1) and
     (FChildren[0] = FValue) then begin
    AObject.Collector := FTyp.FVM.GC;
    SetChildSlot(0, AObject);
    FValue := AObject;
  end else
    SetValue(AObject);
end;

procedure TTopazXVariable.ScanExtraChildren(AGC: TTopazXGarbageCollector);
begin
  if Assigned(FOwned) then
    AGC.MarkObject(FOwned);
end;

procedure TTopazXVariable.ResetToDefault;
var
  DefaultObject: TTopazXObject;
begin
  DefaultObject := GetDefaultValue;
  if Assigned(DefaultObject) then
    RebindValue(DefaultObject)
  else
    ClearValue;
end;

procedure TTopazXVariable.ClearValue;
begin
  FExclusive := False;
  if Assigned(FValue) then begin
    RemoveChild(FValue);
    FValue := nil;
  end;
end;

function TTopazXVariable.Assign(AObject: TTopazXObject): Boolean;
var
  Casted: TTopazXObject;
begin
  if (AObject.Typ <> nil) and (AObject.Typ.WithoutAlias is TTopazXTypeRecord) and
     (FName <> 'SELF') then
    AObject := TTopazXTypeRecord(AObject.Typ.WithoutAlias).CopyValue(AObject);

  Result := FTyp = AObject.Typ;

  if Result then
    Value := AObject
  else if AObject.PerformCast(FTyp, Casted) then begin
    Result := True;
    Value := Casted;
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

constructor TTopazXVarConstMap.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;

  FVM := AVM;

  FObject := TTopazXCollectableObject.Create;
  FObject.Collector := AVM.GC;
  FVM.GC.AddRoot(FObject);
end;

destructor TTopazXVarConstMap.Destroy;
begin
  FVM.GC.RemoveRoot(FObject);

  inherited Destroy;
end;

procedure TTopazXVarConstMap.AddAnyVariable(AAnyVar: TTopazXAnyVariable);
begin
  Self[AAnyVar.NameHash] := AAnyVar;
  AAnyVar.Collector := FVM.GC;
  FObject.AddChild(AAnyVar);
end;

procedure TTopazXVarConstMap.AddVariable(AName: TTopazSourceString;
  ATyp: TTopazXType; ADefaultValue: TTopazXObject);
var
  v: TTopazXVariable;
begin
  v := TTopazXVariable.Create(AName, ATyp, ADefaultValue);
  Self[v.NameHash] := v;
  v.Collector := FVM.GC;
  FObject.AddChild(v);
end;

procedure TTopazXVarConstMap.AddConstant(AName: TTopazSourceString;
  ATyp: TTopazXType; AValue: TTopazXObject);
var
  v: TTopazXConstant;
begin
  v := TTopazXConstant.Create(AName, ATyp, AValue);
  Self[v.NameHash] := v;
  v.Collector := FVM.GC;
  FObject.AddChild(v);
end;

{ TTopazXRegisters }

function TTopazXRegisters.GetR(const AIndex: UInt64): TTopazXObject;
begin
  if AIndex >= FR.Count then
    exit(nil);

  Result := FR.Peek(AIndex);
end;

function TopazIntegerKindSize(AKind: TTopazObjectKind): SizeInt; inline;
begin
  case AKind of
    okByte, okShortInt: Result := SizeOf(Byte);
    okWord, okSmallInt: Result := SizeOf(Word);
    okLongWord, okLongInt: Result := SizeOf(LongWord);
    okQWord, okInt64: Result := SizeOf(QWord);
    else Result := 0;
  end;
end;

function TopazRegisterValueSize(AKind: TTopazObjectKind): SizeInt; inline;
begin
  if AKind = okBoolean then
    Result := SizeOf(Boolean)
  else if AKind = okDouble then
    Result := SizeOf(Double)
  else
    Result := TopazIntegerKindSize(AKind);
end;

function TopazReadIntegerObject(AObject: TTopazXObject;
  out AKind: TTopazObjectKind; out AValue: QWord): Boolean; inline;
var
  DataSize: SizeInt;
begin
  Result := False;
  AKind := okNone;
  AValue := 0;
  if not Assigned(AObject) or not Assigned(AObject.TargetType) or
     not Assigned(AObject.Data) then
    exit;

  AKind := AObject.TargetType.CurrentKind;
  DataSize := TopazIntegerKindSize(AKind);
  if DataSize = 0 then
    exit;

  Move(AObject.Data^, AValue, DataSize);
  Result := True;
end;

function TTopazXRegisters.TryGetInteger(const AIndex: UInt64;
  out AKind: TTopazObjectKind; out AValue: QWord): Boolean;
var
  Obj: TTopazXObject;
begin
  Result := TryGetUnboxedInteger(AIndex, AKind, AValue);
  if Result then
    exit(TopazIntegerKindSize(AKind) > 0);
  if AIndex >= FR.Count then
    exit;

  Obj := FR.Peek(AIndex);
  Result := TopazReadIntegerObject(Obj, AKind, AValue);
end;

function TTopazXRegisters.TryGetUnboxedInteger(const AIndex: UInt64;
  out AKind: TTopazObjectKind; out AValue: QWord): Boolean;
begin
  Result := (AIndex < UInt64(Length(FUnboxedIntegerKinds))) and
    (FUnboxedIntegerKinds[AIndex] <> okNone);
  if Result then begin
    AKind := FUnboxedIntegerKinds[AIndex];
    AValue := FUnboxedIntegerValues[AIndex];
  end;
end;

function TTopazXRegisters.TryGetUnboxedBoolean(const AIndex: UInt64;
  out AValue: Boolean): Boolean;
var
  Value: QWord;
  Kind: TTopazObjectKind;
begin
  Result := TryGetUnboxedInteger(AIndex, Kind, Value) and (Kind = okBoolean);
  if Result then
    AValue := Value <> 0;
end;

procedure TTopazXRegisters.SetUnboxedInteger(const AIndex: UInt64;
  AKind: TTopazObjectKind; const AValue: QWord);
begin
  if (AIndex < UInt64(Length(FUnboxedIntegerKinds))) and
     (AIndex < UInt64(FR.Count)) and not Assigned(FR.Peek(AIndex)) then begin
    FUnboxedIntegerValues[AIndex] := AValue;
    FUnboxedIntegerKinds[AIndex] := AKind;
    exit;
  end;

  if AIndex >= TOPAZ_REGISTERS_COUNT then
    exit;

  if AIndex >= FR.Count then
    FR.Resize(Max(Int64(AIndex) + 1, Int64(FR.Count) + FR.Count div 2), nil)
  else if Assigned(FR.Peek(AIndex)) then
    RemoveChild(FR.Peek(AIndex));

  FR[AIndex] := nil;
  if Length(FUnboxedIntegerValues) < FR.Count then begin
    SetLength(FUnboxedIntegerValues, FR.Count);
    SetLength(FUnboxedIntegerKinds, FR.Count);
  end;
  FUnboxedIntegerValues[AIndex] := AValue;
  FUnboxedIntegerKinds[AIndex] := AKind;
end;

procedure TTopazXRegisters.SetR(const AIndex: UInt64; AValue: TTopazXObject);
begin
  if AIndex >= TOPAZ_REGISTERS_COUNT then
    exit;

  if AIndex >= FR.Count then
    FR.Resize(Max(Int64(AIndex) + 1, Int64(FR.Count) + FR.Count div 2), nil)
  else if Assigned(FR.Peek(AIndex)) then
    RemoveChild(FR.Peek(AIndex));

  FR[AIndex] := AValue;
  if AIndex < UInt64(Length(FUnboxedIntegerKinds)) then
    FUnboxedIntegerKinds[AIndex] := okNone;

  if Assigned(FR.Peek(AIndex)) and FR.Peek(AIndex).IsManaged then
    AddChild(FR.Peek(AIndex));
end;

constructor TTopazXRegisters.Create;
begin
  inherited Create;

  FC := False;
  FR := TRegisterList.Create;
  FA := TArgumentsStack.Create(Self);
end;

destructor TTopazXRegisters.Destroy;
begin
  FR.Free;
  FA.Free;

  inherited Destroy;
end;

function TTopazXRegisters.IsCollectionEnabled: Boolean;
begin
  Result := True;
end;

procedure TTopazXRegisters.ScanExtraChildren(AGC: TTopazXGarbageCollector);
var
  I: SizeInt;
begin
  for I := 0 to FA.FCurrentSize - 1 do
    AGC.MarkObject(FA.FArray[I]);
end;

{ TTopazXRegisters.TArgumentsStack }

constructor TTopazXRegisters.TArgumentsStack.Create(AParent: TTopazXRegisters);
begin
  inherited Create;

  FRegisters := AParent;
  FCapacity := 256;
  inherited Resize(FCapacity, nil);
  FCurrentSize := 0;
end;

procedure TTopazXRegisters.TArgumentsStack.Push(AArgument: TTopazXObject);
begin
  if FCurrentSize >= FCapacity then begin
    if FCapacity >= TOPAZ_ARGUMENTS_COUNT then
      raise ETopazRuntimeError.Create(recArgumentStackOverflow, []);

    FCapacity := Min(FCapacity * 2, TOPAZ_ARGUMENTS_COUNT);
    inherited Resize(FCapacity, nil);
  end;

  Item[FCurrentSize] := AArgument;
  Inc(FCurrentSize);
end;

function TTopazXRegisters.TArgumentsStack.Depth: SizeInt;
begin
  Result := FCurrentSize;
end;

function TTopazXRegisters.TArgumentsStack.Top(AOffset: SizeInt): TTopazXObject;
begin
  if (AOffset < 0) or (AOffset >= FCurrentSize) then
    exit(nil);
  Result := FArray[FCurrentSize - 1 - AOffset];
end;

procedure TTopazXRegisters.TArgumentsStack.Discard(ACount: SizeInt);
var
  I: SizeInt;
begin
  if (ACount < 0) or (ACount > FCurrentSize) then
    exit;
  for I := 1 to ACount do
    FArray[FCurrentSize - I] := nil;
  Dec(FCurrentSize, ACount);
end;

procedure TTopazXRegisters.TArgumentsStack.Release(const ASize: SizeInt;
  var AArgs: TTopazXObjectArray);
var
  i: SizeInt;
begin
  if (ASize < 0) or (ASize > FCurrentSize) then
    raise ETopazRuntimeError.Create(recArgumentStackOverflow, []);

  SetLength(AArgs, ASize);

  for i := 0 to ASize - 1 do begin
    AArgs[ASize - 1 - i] := FArray[FCurrentSize - 1 - i];
    FArray[FCurrentSize - 1 - i] := nil;
  end;

  FCurrentSize -= ASize;
end;

{ TTopazXChunkLocal }

constructor TTopazXChunkLocal.Create(AVariable: TTopazXAnyVariable;
  AImported: Boolean);
begin
  Variable := AVariable;
  Imported := AImported;
end;

procedure TTopazXChunkLocal.Clear(ALocals: TTopazXChunkLocals);
begin
  if Assigned(Variable) and not Imported then
    ALocals.RemoveChild(Variable);

  Imported := False;
end;

{ TTopazXChunkLocals }

constructor TTopazXChunkLocals.Create(AChunk: TTopazXChunk);
begin
  inherited Create;

  LSize := 0;
  TracksLookup := True;
  SetLength(L, 1);

  Collector := AChunk.Collector;
  AChunk.AddChild(Self);
end;

destructor TTopazXChunkLocals.Destroy;
var
  i: SizeInt;
begin
  if TracksLookup then
    Inc(TopazLookupVersion);
  for i := 0 to LSize-1 do
    L[i].Clear(Self);

  inherited Destroy;
end;

procedure TTopazXChunkLocals.UpdateCapacity(AValue: SizeInt);
begin
  AValue := Min(AValue, TOPAZ_SCOPE_LOCALS);

  if LSize >= TOPAZ_SCOPE_LOCALS then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);

  if AValue = LSize then
    exit;

  SetLength(L, AValue);
end;

procedure TTopazXChunkLocals.AddLocal(ALocal: TTopazXChunkLocal);
begin
  if TracksLookup then
    Inc(TopazLookupVersion);
  if LSize >= Length(L) then
    UpdateCapacity(LSize * 2);

  L[LSize] := ALocal;
  Inc(LSize);

  if not ALocal.Imported then begin
    ALocal.Variable.Collector := Collector;
    AddChild(ALocal.Variable);
  end;
end;

procedure TTopazXChunkLocals.DeclareLocal(ALocal: TTopazXChunkLocal);
var
  I: SizeInt;
begin
  for I := 0 to LSize - 1 do
    if Assigned(L[I].Variable) and not L[I].Imported and
       (L[I].Variable.NameHash = ALocal.Variable.NameHash) then begin
      ALocal.Variable.Collector := Collector;
      AddChild(ALocal.Variable);
      SetLocal(I, ALocal);
      exit;
    end;
  AddLocal(ALocal);
end;

function TTopazXChunkLocals.GetLocal(const AID: UInt32): TTopazXChunkLocal;
begin
  if AID >= LSize then
    Result := Default(TTopazXChunkLocal)
  else
    Result := L[AID];
end;

procedure TTopazXChunkLocals.SetLocal(const AID: UInt32;
  AValue: TTopazXChunkLocal);
begin
  if AID >= LSize then
    exit;

  if TracksLookup then
    Inc(TopazLookupVersion);
  L[AID].Clear(Self);
  L[AID] := AValue;
end;

function TTopazXChunkLocals.Find(const ANameHash: UInt32; out
  ALocalVar: TTopazXAnyVariable): Boolean;
var
  i: SizeInt;
begin
  Result := False;

  for i := 0 to LSize-1 do
    if Assigned(L[i].Variable) and (L[i].Variable.NameHash = ANameHash) then begin
      ALocalVar := L[i].Variable;
      exit(True);
    end;
end;

function TTopazXChunkLocals.ResultVariable: TTopazXAnyVariable;
begin
  if (LSize >= 1) and Assigned(L[0].Variable) and (L[0].Variable.NameHash = TopazBasicHashResult) then
    Result := L[0].Variable
  else
    Result := nil;
end;

function TTopazXChunkLocals.VarArgsConst: TTopazXAnyVariable;
var
  Offset: Byte = 0;
begin
  if Assigned(ResultVariable) then
    Offset := 1;

  if (LSize >= Offset + 1) and Assigned(L[Offset].Variable) and (L[Offset].Variable.NameHash = TopazBasicHashVarArgsIDENTIFIER) then
    Result := L[Offset].Variable
  else
    Result := nil;
end;

function TTopazXChunkLocals.MapArgsConst: TTopazXAnyVariable;
var
  Offset: Byte = 0;
begin
  if Assigned(ResultVariable) then
    Offset := 1;

  if Assigned(VarArgsConst) then
    Inc(Offset);

  if (LSize >= Offset + 1) and Assigned(L[Offset].Variable) and (L[Offset].Variable.NameHash = TopazBasicHashMapArgsIDENTIFIER) then
    Result := L[Offset].Variable
  else
    Result := nil;
end;

function TTopazXChunkLocals.IsCollectionEnabled: Boolean;
begin
  Result := True;
end;

{ TTopazXChunk }

procedure TTopazXChunk.SetCollector(AValue: TTopazXGarbageCollector);
begin
  FLocals.Collector := AValue;

  inherited SetCollector(AValue);
end;

constructor TTopazXChunk.Create(const ARegistersOffset, ALocalsCount: SizeInt);
begin
  inherited Create;

  FState := csInitial;

  FSourcePos := TTopazSourcePosition.Empty;
  FRuntimeCode := nil;
  FRuntimePos := 0;

  FRegistersOffset := ARegistersOffset;

  FFrame := nil;

  FCallerCode.Reset;

  FLocals := TTopazXChunkLocals.Create(Self);
  FLocals.UpdateCapacity(ALocalsCount);
  AddChild(FLocals);
end;

destructor TTopazXChunk.Destroy;
begin
  RemoveChild(FLocals);

  inherited Destroy;
end;

function TTopazXChunk.IsCollectionEnabled: Boolean;
begin
  Result := True;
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
  TTopazXObjectArray; AStrict: Boolean): TTopazXFunctionOverloadCompability;
const
  LvlToComp: array[TTopazXTypeCompabilityLevel] of TTopazXFunctionOverloadCompability = (
    focNo, focPartial, focExact
  );
  SelfSpacingCond: array[Boolean] of Byte = (0, 1);
var
  i: SizeInt;
  SelfSpacing: Byte;
  PCLvl: TTopazXTypeCompabilityLevel = tclExact;
  TypArg, TypProto: TTopazXType;
  LastIndex: SizeInt;
begin
  Result := focNo;
  SelfSpacing := SelfSpacingCond[fpfMethod in Prototype.Flags];

  LastIndex := High(FPrototype.Params.Properties);
  if AStrict then
    Inc(LastIndex, SelfSpacing);

  for i := SelfSpacing to Min(High(AArguments), LastIndex) do begin
    TypArg := AArguments[i].Typ.WithoutRef(AArguments[i]);
    TypProto := TTopazXType(FPrototype.Params.Properties[i - SelfSpacing].XType);

    if TypProto.IsAuto or TypArg.IsAuto then
      PCLvl := tclSimilar
    else if (TypProto.WithoutAlias.Kind = okPointer) and
      (TypArg.CurrentKind = okFunctionOverloads) and
      Assigned(AArguments[i].FData) and
      (TTopazXFunctionOverloads(AArguments[i].FData).Count = 1) and
      (TTopazXFunctionOverloads(AArguments[i].FData)[0] is
        TTopazXFunctionCallbackPointerOverload) then
      PCLvl := tclExact
    else case TypArg.CompatibileWith(TypProto.WithoutAlias) of
      tclDifferent:
        exit;
      tclSimilar:
        if FPrototype.Params.Properties[i - SelfSpacing].RefType = prfRef then
          exit
        else
          PCLvl := tclSimilar;
    end;
  end;

  if (Length(AArguments) - SelfSpacing > Length(FPrototype.Params.Properties)) and (FPrototype.Flags * [fpfVariadic, fpfMappedArgs] = []) then
    exit;

  Result := LvlToComp[PCLvl];
end;

function TTopazXFunctionOverload.Clone: TTopazXFunctionOverload;
begin
  Result := TTopazXFunctionOverload.Create;
  Result.Prototype := Prototype;
  Result.InternalCode := InternalCode;
  CopyHintsTo(Result);
end;

{ TTopazXFunctionDefaultOverload }

constructor TTopazXFunctionDefaultOverload.Create(ACode: TTopazXRuntimeCode;
  AModuleID: UInt32);
begin
  inherited Create;

  FRuntimeCode := ACode;
  FModuleID := AModuleID;
end;

function TTopazXFunctionDefaultOverload.IsSimpleCall(AArgCount: SizeInt): Boolean;
var
  I: SizeInt;
begin
  if FSimpleState = 0 then begin
    FSimpleState := 1;
    if FPrototype.Flags * [fpfGenerator, fpfAsync, fpfVariadic, fpfMappedArgs,
         fpfConstructor, fpfDestructor, fpfExternal, fpfNative, fpfInbuilt,
         fpfOperator] <> [] then
      FSimpleState := -1
    else
      for I := 0 to High(FPrototype.Params.Properties) do
        if not (FPrototype.Params.Properties[I].RefType in [prfDefault, prfConst]) then begin
          FSimpleState := -1;
          Break;
        end;
  end;

  Result := (FSimpleState > 0) and
    (AArgCount = Length(FPrototype.Params.Properties) +
      Ord(fpfMethod in FPrototype.Flags));
end;

procedure TTopazXFunctionDefaultOverload.InstallHook(AHook: TTopazXObject);
begin
  FHook := AHook;
  FHookBypass := False;
  if Assigned(AHook) then begin
    FCPUAddress := nil;
    FSimpleState := -1;
  end;
end;

function TTopazXFunctionDefaultOverload.IsPoolableCall(AArgCount: SizeInt): Boolean;
var
  I: SizeInt;
begin
  Result := False;
  if not IsSimpleCall(AArgCount) then
    exit;

  if FPoolState = 0 then begin
    FPoolState := 1;
    for I := 0 to High(FPrototype.Params.Properties) do
        if (FPrototype.Params.Properties[I].XType = nil) or
           TTopazXType(FPrototype.Params.Properties[I].XType).IsAuto or
           ((fpfMethod in FPrototype.Flags) and
            (FPrototype.Params.Properties[I].RefType <> prfDefault)) then begin
          FPoolState := -1;
          Break;
        end;
  end;

  Result := FPoolState > 0;
end;

function TTopazXFunctionDefaultOverload.Clone: TTopazXFunctionOverload;
begin
  Result := TTopazXFunctionDefaultOverload.Create(FRuntimeCode, FModuleID);
  Result.Prototype := Prototype;
  Result.InternalCode := InternalCode;
  CopyHintsTo(Result);
  TTopazXFunctionDefaultOverload(Result).ClosureFrame := FClosureFrame;
  TTopazXFunctionDefaultOverload(Result).FCPUAddress := FCPUAddress;
  TTopazXFunctionDefaultOverload(Result).FCPUAuto := FCPUAuto;
end;

procedure TTopazXFunctionDefaultOverload.RetainClosureFrames(
  AHost: TTopazXObject);
var
  Frame: TTopazXStackFrame;
begin
  Frame := FClosureFrame;
  while Assigned(Frame) do begin
    Frame.Captured := True;
    Frame := Frame.Parent;
  end;

  if not AHost.IsManaged then
    exit;

  Frame := FClosureFrame;
  while Assigned(Frame) do begin
    AHost.AddChild(Frame);
    Frame := Frame.Parent;
  end;
end;

function TTopazXFunctionGeneratorOverload.Clone: TTopazXFunctionOverload;
begin
  Result := TTopazXFunctionGeneratorOverload.Create(RuntimeCode, ModuleID);
  Result.Prototype := Prototype;
  Result.InternalCode := InternalCode;
  CopyHintsTo(Result);
  TTopazXFunctionDefaultOverload(Result).ClosureFrame := ClosureFrame;
  TTopazXFunctionDefaultOverload(Result).FCPUAddress := FCPUAddress;
  TTopazXFunctionDefaultOverload(Result).FCPUAuto := FCPUAuto;
end;

{ TTopazXFunctionInbuiltOverload }

constructor TTopazXFunctionInbuiltOverload.Create(
  ACodePtr: TTopazXFunctionOverloadCodePtr; AName: TTopazSourceString);
begin
  inherited Create;

  FCodePtr := ACodePtr;
  FName := AName;
end;

constructor TTopazXFunctionInbuiltOverload.Create(AName: TTopazSourceString;
  ACodePtr: TTopazXFunctionOverloadCodePtr; AProto: TTopazFunctionPrototype);
begin
  inherited Create;

  FCodePtr := ACodePtr;
  FName := AName;
  FPrototype := AProto;
end;

function TTopazXFunctionInbuiltOverload.Clone: TTopazXFunctionOverload;
begin
  Result := TTopazXFunctionInbuiltOverload.Create(FName, FCodePtr, FPrototype);
  TTopazXFunctionInbuiltOverload(Result).FStrictArity := FStrictArity;
  Result.InternalCode := InternalCode;
  CopyHintsTo(Result);
end;

constructor TTopazXFunctionCallbackFactoryOverload.Create(
  AReturnType: TTopazXType; const AArgumentTypes: array of TTopazXType);
var
  I: SizeInt;
begin
  inherited Create(@CreateExternalCallback, 'FUNCTIONTYPE');

  FReturnType := AReturnType;
  SetLength(FArgumentTypes, Length(AArgumentTypes));
  for I := 0 to High(AArgumentTypes) do
    FArgumentTypes[I] := AArgumentTypes[I];
end;

function TTopazXFunctionCallbackFactoryOverload.Clone:
  TTopazXFunctionOverload;
begin
  Result := TTopazXFunctionCallbackFactoryOverload.Create(
    FReturnType, FArgumentTypes);
  Result.Prototype := Prototype;
  Result.InternalCode := InternalCode;
  CopyHintsTo(Result);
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

function TTopazXFunctionExternalOverload.Clone: TTopazXFunctionOverload;
begin
  Result := TTopazXFunctionExternalOverload.Create(FFuncName, FLibName, FDelayed, FCallingConvention);
  Result.Prototype := Prototype;
  Result.InternalCode := InternalCode;
  CopyHintsTo(Result);
end;

{ TTopazXFunctionNativeOverload }

procedure TTopazXFunctionNativeOverload.UpdateExtHandle;
begin
  //
end;

constructor TTopazXFunctionNativeOverload.Create(AName: TTopazSourceString;
  AAddress: Pointer);
begin
  FFuncName := AName;
  FLibName := 'Topaz Virtual Executable Memory';
  FDelayed := False;
  FFuncHandle := AAddress;
  FCallingConvention := 0;
end;

function TTopazXFunctionNativeOverload.Clone: TTopazXFunctionOverload;
begin
  Result := TTopazXFunctionNativeOverload.Create(FFuncName, FFuncHandle);
  Result.Prototype := Prototype;
  Result.InternalCode := InternalCode;
  CopyHintsTo(Result);
end;

{ TTopazXFunctionCallbackPointerOverload }

constructor TTopazXFunctionCallbackPointerOverload.Create(AAddress: Pointer;
  ACallback: TTopazXExternalCallbackContext);
begin
  inherited Create('Topaz callback', AAddress);
  FCallback := ACallback;
end;

function TTopazXFunctionCallbackPointerOverload.Clone:
  TTopazXFunctionOverload;
begin
  Result := TTopazXFunctionCallbackPointerOverload.Create(
    ExtHandle, FCallback);
  Result.Prototype := Prototype;
  Result.InternalCode := InternalCode;
  CopyHintsTo(Result);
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
  Left, Right, S: SizeInt;
begin
  Result := nil;

  Left := 0;
  Right := Size - 1;

  while Left <= Right do begin
    S := Floor64((Left + Right) / 2);

    case CompareValue(AHash, FArray[S].FPrototype.CompareHashCache) of
      -1: Left := S + 1;
      0: exit(FArray[S]);
      1: Right := S - 1;
    end;
  end;
end;

function TTopazXFunctionOverloads.Get(AArguments: TTopazXObjectArray;
  AStrict: Boolean): TTopazXFunctionOverload;
var
  i: SizeInt;
begin
  Result := nil;

  for i := 0 to Count-1 do
  case Item[i].CheckCompatibilityWith(AArguments, AStrict) of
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
  FOverloadsObject := nil;
end;

destructor TTopazXFunction.Destroy;
begin
  if Assigned(FOverloadsObject) then begin
    FOverloadsObject.FData := nil;
    FOverloadsObject.FTyp := nil;
    FOverloadsObject.Free;
  end;

  FOverloads.Free;

  inherited Destroy;
end;

function TTopazXFunction.OverloadsObject(const AVM: TTopazXVirtualMachine):
  TTopazXObject;
begin
  if not Assigned(FOverloadsObject) then
    FOverloadsObject := TTopazXTypeFunctionOverloads(AVM.GetGlobalType(TopazInbuiltBasicHashes[okFunctionOverloads])).CreateObject(FOverloads);

  Result := FOverloadsObject;
end;

{ TTopazXStackFrame }

constructor TTopazXStackFrame.Create(AVM: TTopazXVirtualMachine;
  AParent: TTopazXStackFrame; AChunk: TTopazXChunk);
begin
  inherited Create;

  FFrameSerial := UInt32(InterlockedIncrement(TopazFrameSerial));
  FIsMain := False;
  FIsFunction := False;
  FModuleID := 0;
  FVM := AVM;
  FParent := AParent;
  if Assigned(FParent) then
    FModuleID := FParent.ModuleID;
  FImportedGlobals := nil;
  FImportedTypes := nil;
  FChunk := AChunk;
  FIsClosure := False;
  FChunk.Frame := Self;
  FChunk.Locals.TracksLookup := False;
  AddChild(FChunk);
end;

constructor TTopazXStackFrame.Create(AVM: TTopazXVirtualMachine;
  AParent: TTopazXStackFrame);
begin
  inherited Create;

  FFrameSerial := UInt32(InterlockedIncrement(TopazFrameSerial));
  FIsMain := False;
  FIsFunction := False;
  FModuleID := 0;
  FVM := AVM;
  FParent := AParent;
  if Assigned(FParent) then
    FModuleID := FParent.ModuleID;
  FImportedGlobals := nil;
  FImportedTypes := nil;
  FChunk := TTopazXChunk.Create(0, 0);
  FIsClosure := False;
  FChunk.Frame := Self;
  FChunk.Locals.TracksLookup := False;
  AddChild(FChunk);
end;

destructor TTopazXStackFrame.Destroy;
begin
  FImportedGlobals.Free;
  FImportedTypes.Free;
  RemoveChild(FChunk);

  inherited Destroy;
end;

procedure TTopazXStackFrame.PinChain;
var
  Frame: TTopazXStackFrame;
begin
  Frame := Self;
  while Assigned(Frame) do begin
    Frame.Pinned := True;
    Frame := Frame.Parent;
  end;
end;

procedure TTopazXStackFrame.Rebind(AParent: TTopazXStackFrame);
begin
  FParent := AParent;
  FFrameSerial := UInt32(InterlockedIncrement(TopazFrameSerial));
end;

procedure TTopazXStackFrame.SetIsMain(AValue: Boolean);
begin
  FIsMain := AValue;
  FChunk.Locals.TracksLookup := AValue;
  Inc(TopazLookupVersion);
end;

procedure TTopazXStackFrame.EnsureImportedGlobals;
begin
  if not Assigned(FImportedGlobals) then begin
    Inc(TopazLookupVersion);
    FImportedGlobals := TTopazXImportedVariables.Create;
  end;
end;

procedure TTopazXStackFrame.EnsureImportedTypes;
begin
  if not Assigned(FImportedTypes) then begin
    Inc(TopazLookupVersion);
    FImportedTypes := TTopazXImportedTypes.Create;
  end;
end;

procedure TTopazXStackFrame.SetCollector(AValue: TTopazXGarbageCollector);
begin
  if Assigned(FChunk) then
    FChunk.Collector := AValue;

  inherited SetCollector(AValue);
end;

function TTopazXStackFrame.IsCollectionEnabled: Boolean;
begin
  Result := True;
end;

{ TTopazXFramePool }

function TTopazXFramePool.IsCollectionEnabled: Boolean;
begin
  Result := True;
end;

function TTopazXFramePool.Take(ACode: Pointer): TTopazXStackFrame;
var
  I, Lowest: SizeInt;
begin
  Result := nil;
  Lowest := FCount - FRAME_POOL_SCAN;
  if Lowest < 0 then
    Lowest := 0;

  for I := FCount - 1 downto Lowest do
    if FItems[I].PooledCode = ACode then begin
      Result := FItems[I];
      FItems[I] := FItems[FCount - 1];
      FItems[FCount - 1] := nil;
      Dec(FCount);
      RemoveChild(Result);
      exit;
    end;
end;

function TTopazXFramePool.Give(AFrame: TTopazXStackFrame): Boolean;
begin
  Result := FCount < FRAME_POOL_CAPACITY;
  if not Result then
    exit;

  if Length(FItems) = 0 then
    SetLength(FItems, FRAME_POOL_CAPACITY);

  AddChild(AFrame);
  FItems[FCount] := AFrame;
  Inc(FCount);
end;

{ TTopazXStackFrames }

function TTopazXStackFrames.GetFrame(const AItemID: SizeInt): TTopazXStackFrame;
begin
  if (AItemID < 0) or (AItemID >= FChildrenCount) then
    exit(nil);

  Result := TTopazXStackFrame(FChildren[AItemID]);
end;

procedure TTopazXStackFrames.SetFrame(const AItemID: SizeInt;
  AValue: TTopazXStackFrame);
begin
  if (AItemID < 0) or (AItemID >= FChildrenCount) then
    exit;

  SetChildSlot(AItemID, AValue);
  FCollector.WriteBarrier(Self, AValue);
end;

function TTopazXStackFrames.IsCollectionEnabled: Boolean;
begin
  Result := True;
end;

function TTopazXStackFrames.Count: SizeInt;
begin
  Result := FChildrenCount;
end;

procedure TTopazXStackFrames.Add(AValue: TTopazXStackFrame);
begin
  AppendChild(AValue);
end;

procedure TTopazXStackFrames.Pop;
begin
  PopChild;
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
  FImportedTypes := TTopazXImportedTypes.Create;

  FMainFrame := TTopazXStackFrame.Create(FVM, nil);
  FMainFrame.EnsureImportedGlobals;
  FMainFrame.EnsureImportedTypes;
  FMainFrame.Collector := FVM.GC;
  FMainFrame.IsMain := True;
  FVM.GC.AddRoot(FMainFrame);

  FGlobals := TTopazXVarConstMap.Create(FVM);
  FImportedGlobals := TTopazXImportedVariables.Create;

  FModuleObject := TTopazXTypeModule(FVM.BasicTypeByKind(okModule)).CreateModuleObject(Self);
end;

destructor TTopazXModule.Destroy;
begin
  FTypes.Free;
  FImportedTypes.Free;

  inherited Destroy;
end;

procedure TTopazXModule.AddType(AType: TTopazXType);
begin
  if not Assigned(AType) or FTypes.FindOnly(AType.NameHash) then
    exit;

  AType.VM := FVM;
  AType.Collector := FVM.GC;
  FTypes[AType.NameHash] := AType;
end;

procedure TTopazXModule.AddVariable(AVariable: TTopazXAnyVariable);
begin
  if not Assigned(AVariable) or FGlobals.FindOnly(AVariable.NameHash) then
    exit;

  FGlobals.AddAnyVariable(AVariable);
end;

procedure TTopazXModule.BeforeDestruction;
begin
  if Assigned(FModuleObject) then
    FModuleObject.Free;

  if Assigned(FGlobals) then
    FGlobals.Free;
  if Assigned(FImportedGlobals) then
    FImportedGlobals.Free;

  if Assigned(FMainFrame) then
    FVM.GC.RemoveRoot(FMainFrame);

  FModuleObject := nil;
  FGlobals := nil;
  FImportedGlobals := nil;
  FMainFrame := nil;
end;

{ TTopazXModules }

procedure TTopazXModules.BeforeDestruction;

  procedure BeforeElementDestruction(const AElement: PTopazHashMapNode);
  begin
    if Assigned(AElement) and Assigned(AElement^.Value) then
      AElement^.Value.BeforeDestruction;
  end;

begin
  Foreach(@BeforeElementDestruction);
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

{ TTopazXNamespaces }

function TTopazXNamespaces.EnsureNamespace(AVM: TTopazXVirtualMachine;
  ANamespace: array of UnicodeString; AID: SizeInt;
  ACurrentNamespace: UnicodeString): TTopazXNamespace;
var
  Name: TTopazSourceString;
  NameHash: UInt32;
  Module: TTopazXModule;
begin
  Result := nil;

  if AID >= Length(ANamespace) then
    exit;

  Name := TopazUpperCase(ANamespace[AID]);

  if ACurrentNamespace <> '' then
    ACurrentNamespace += '.';
  ACurrentNamespace += Name;

  NameHash := Hash(Name);
  if not FindOnly(NameHash, Result) then begin
    if not AVM.FModules.FindOnly(Hash(ACurrentNamespace), Module) then begin
      Module := TTopazXModule.Create(AVM, '', ACurrentNamespace);
      AVM.FModules[Hash(ACurrentNamespace)] := Module;
    end else
      Module.FAliasHash := Hash(ACurrentNamespace);
    Result := TTopazXNamespace.Create(NameHash, Module);
    Add(NameHash, Result);
  end;

  if AID + 1 < Length(ANamespace) then
    Result := Result.Namespaces.EnsureNamespace(AVM, ANamespace, AID + 1, ACurrentNamespace);
end;

{ TTopazXVirtualMachineRunState }

constructor ETopazRaisedException.Create(AExceptionObject: TTopazXObject;
  const AExceptionMessage: TTopazSourceString);
begin
  inherited Create(-1, [], True);
  FExceptionObject := AExceptionObject;
  FExceptionMessage := AExceptionMessage;
  FDocPos := TTopazSourcePosition.Empty;
end;

constructor ETopazTaskFailure.Create(const AMessage: TTopazSourceString);
begin
  inherited Create(-1, [], True);
  FFailureMessage := AMessage;
end;

function ETopazTaskFailure.ToString: TTopazSourceString;
begin
  Result := FFailureMessage;
end;

function ETopazRaisedException.ToString: TTopazSourceString;
begin
  Result := TopazWithRuntimePosition('Topaz Exception: ' + FExceptionMessage, FDocPos);
end;

constructor TTopazXVirtualMachineRunState.Create(AFileName,
  ASourceCode: TTopazSourceString; ACode: TTopazXRuntimeCode;
  AEmitter: TObject; AGC: TTopazXGarbageCollector);
begin
  FileName := AFileName;
  SourceCode := ASourceCode;
  Code := ACode;
  Emmiter := AEmitter;
  Position := 0;
  CurrentModule := 0;
  LoadedModules := [TopazXHashSystem];
  CurentStackFrame := 0;
  GeneratorStackFrame := 0;
  CSDepth := 0;
  GC := AGC;
  Registers := TTopazXRegisters.Create;
  Registers.Collector := GC;
  GC.AddRoot(Registers);
  Tries := nil;
  StackFrames := TTopazXStackFrames.Create;
  StackFrames.Collector := GC;
  GC.AddRoot(StackFrames);
  FramePool := nil;
  IsAsync := False;
  AsyncTask := nil;
  IsGenerator := False;
  GeneratorYielded := False;
  GeneratorFinished := False;
  GeneratorValue := nil;
  ExceptionObject := nil;
  ExceptionPending := False;
  PendingExceptionObject := nil;
  PendingException := False;
  ControlTransferred := False;
end;

procedure TTopazXVirtualMachineRunState.Finalize;
begin
  if Assigned(ExceptionObject) then
    GC.RemoveRoot(ExceptionObject);
  if Assigned(PendingExceptionObject) then
    GC.RemoveRoot(PendingExceptionObject);
  GC.RemoveRoot(Registers);
  GC.RemoveRoot(StackFrames);
  if Assigned(FramePool) then begin
    GC.RemoveRoot(FramePool);
    FramePool := nil;
  end;
end;

function TTopazXVirtualMachineRunState.ActiveStackFrame: TTopazXStackFrame;
begin
  Result := StackFrames[CurentStackFrame];
end;

{ TTopazXGeneratorState }

function TTopazXGeneratorState.RunStatePointer: Pointer;
begin
  Result := @FRunState;
end;

constructor TTopazXGeneratorState.Create;
begin
  inherited Create;
  FInitialized := False;
end;

destructor TTopazXGeneratorState.Destroy;
begin
  if FInitialized and not FRunState.GC.Clearing then begin
    if Assigned(FRunState.ExceptionObject) then
      FRunState.GC.RemoveRoot(FRunState.ExceptionObject);
    if Assigned(FRunState.PendingExceptionObject) then
      FRunState.GC.RemoveRoot(FRunState.PendingExceptionObject);
    if Assigned(FRunState.FramePool) then
      FRunState.GC.RemoveRoot(FRunState.FramePool);
  end;
  if Assigned(FNativeBuffer) then
    FreeMem(FNativeBuffer);
  inherited Destroy;
end;

function TTopazXGeneratorState.IsCollectionEnabled: Boolean;
begin
  Result := True;
end;

procedure TTopazXGeneratorState.BeginSlice;
begin
  FRunState.GC.AddRoot(Self);
  FRunState.GC.AddRoot(FRunState.Registers);
  FRunState.GC.AddRoot(FRunState.StackFrames);
end;

procedure TTopazXGeneratorState.EndSlice;
begin
  FRunState.GC.RemoveRoot(FRunState.StackFrames);
  FRunState.GC.RemoveRoot(FRunState.Registers);
  FRunState.GC.RemoveRoot(Self);
end;

procedure TTopazXGeneratorState.UseNative(AAddress: Pointer;
  AKind: TTopazObjectKind; const AParams: array of Int64);
var
  I: SizeInt;
begin
  FNativeBuffer := AllocMem(TOPAZ_GENERATOR_QWORDS * SizeOf(Int64));
  for I := 0 to High(AParams) do
    FNativeBuffer[3 + I] := AParams[I];
  FNative := AAddress;
  FNativeKind := AKind;
  FNativeCount := 0;
end;

procedure TTopazXGeneratorState.Initialize(AFileName, ASource: TTopazSourceString;
  ACode: TTopazXRuntimeCode; AEmitter: TObject; AGC: TTopazXGarbageCollector;
  ACurrentModule: UInt32; AStackFrames: TTopazXStackFrames;
  AFrame: TTopazXStackFrame);
var
  I: SizeInt;
begin
  FRunState := TTopazXVirtualMachineRunState.Create(
    AFileName, ASource, ACode, AEmitter, AGC);
  FInitialized := True;
  FRunState.CurrentModule := ACurrentModule;
  FRunState.IsGenerator := True;

  for I := 0 to AStackFrames.Count - 1 do
    FRunState.StackFrames.Add(AStackFrames[I]);
  FRunState.GeneratorStackFrame := FRunState.StackFrames.Count;
  FRunState.StackFrames.Add(AFrame);
  FRunState.CurentStackFrame := FRunState.GeneratorStackFrame;

  AFrame.Collector := AGC;
  AFrame.Chunk.RuntimeCode := ACode;
  AFrame.Chunk.RuntimePos := 0;
  AFrame.Chunk.State := csInitial;

  AddChild(FRunState.Registers);
  AddChild(FRunState.StackFrames);
  AGC.RemoveRoot(FRunState.Registers);
  AGC.RemoveRoot(FRunState.StackFrames);
end;

{ TTopazXVirtualMachine }

procedure TTopazXVirtualMachine.SetOptimizationLevel(AValue:
  TTopazOptimizationLevel);
begin
  if AValue = FOptimizationLevel then
    exit;

  FOptimizationLevel := AValue;
end;

procedure TTopazXVirtualMachine.InternalUpdatePosition(
  var AState: TTopazXVirtualMachineRunState);
begin
  AState.ActiveStackFrame.Chunk.RuntimePos := AState.Position;
end;

procedure TTopazXVirtualMachine.InternalRaiseTopazException(
  var AState: TTopazXVirtualMachineRunState;
  const ACode: TTopazRuntimeErrorCode; ACodeParams: array of Variant);
begin
  raise ETopazRuntimeError.Create(ACode, ACodeParams,
    AState.ActiveStackFrame.Chunk.SourcePos, ACode <> recKeyboardInterrupt);
end;

procedure TTopazXVirtualMachine.InternalRaiseAsyncTaskCancelled;
var
  ErrorMessage: UnicodeString;
begin
  ErrorMessage := TopazMessage(tmTaskWasCancelled);
  raise ETopazRaisedException.Create(
    CreateRuntimeExceptionObject(ErrorMessage), ErrorMessage);
end;

procedure TTopazXVirtualMachine.InternalRaiseTopazCatchableException(
  var AState: TTopazXVirtualMachineRunState; const AObject: TTopazXObject);
begin
  if not Assigned(AObject) then
    InternalRaiseTopazException(AState, recInvalidObject, []);
  SetPendingException(AState, AObject);
end;

procedure TTopazXVirtualMachine.SetPendingException(
  var AState: TTopazXVirtualMachineRunState; AObject: TTopazXObject);
begin
  ClearPendingException(AState);
  AState.PendingExceptionObject := AObject;
  AState.PendingException := True;
  if Assigned(AObject) then
    AState.GC.AddRoot(AObject);
end;

procedure TTopazXVirtualMachine.ClearPendingException(
  var AState: TTopazXVirtualMachineRunState);
begin
  if Assigned(AState.PendingExceptionObject) then
    AState.GC.RemoveRoot(AState.PendingExceptionObject);
  AState.PendingExceptionObject := nil;
  AState.PendingException := False;
end;

function TTopazXVirtualMachine.CreateRuntimeExceptionObject(
  const AMessage: TTopazSourceString): TTopazXObject;
var
  Typ: TTopazXTypeComponent;
  MessageIndex: SizeInt;
  MessageObject: TTopazXObject;
begin
  Typ := FRuntimeExceptionType;
  Result := TTopazXObject.New(Self, Typ);
  MessageIndex := Typ.Fields.GetFieldIndex(TopazXHashMessage);
  MessageObject := TTopazXTypeString(
    FGlobalTypes[TopazInbuiltBasicHashes[okUnicodeString]]
  ).CreateObjectUnicode(AMessage);
  MessageObject.Collector := FGC;
  PTopazXObject(Result.Data)[MessageIndex] := MessageObject;
  Result.AddChild(MessageObject);
end;

function TTopazXVirtualMachine.GetExceptionMessage(
  AObject: TTopazXObject): TTopazSourceString;
var
  MessageObject: TTopazXObject;
  Seen: TTopazXObjectArray;
begin
  Result := '';
  if not Assigned(AObject) then
    exit;

  MessageObject := AObject.Typ.GetMember(AObject, TopazXHashMessage, nil);
  if Assigned(MessageObject) then
    Result := MessageObject.AsString(Seen)
  else
    Result := AObject.AsString(Seen);
end;

procedure TTopazXVirtualMachine.PerformTRYENTER(
  var AState: TTopazXVirtualMachineRunState);
var
  Index: SizeInt;
begin
  Index := Length(AState.Tries);
  SetLength(AState.Tries, Index + 1);
  AState.Tries[Index].StackFrame := AState.CurentStackFrame;
  AState.Tries[Index].ExJmp := AState.Code[AState.Position].Destination;
  AState.Tries[Index].FinJmp := AState.Code[AState.Position].Source.First;
  AState.Tries[Index].EndJmp := AState.Code[AState.Position].Source.Second;
  AState.Tries[Index].Handling := False;
  AState.Tries[Index].Code := AState.Code;
end;

procedure TTopazXVirtualMachine.PerformTRYLEAVE(
  var AState: TTopazXVirtualMachineRunState);
begin
  if Length(AState.Tries) > 0 then
    SetLength(AState.Tries, Length(AState.Tries) - 1);
end;

procedure TTopazXVirtualMachine.PerformCATCHTEST(
  var AState: TTopazXVirtualMachineRunState);
var
  ExceptionType: TTopazXType;
begin
  ExceptionType := InternalGetXType(AState,
    AState.Code[AState.Position].Destination);
  AState.Registers.C := Assigned(AState.ExceptionObject) and
    Assigned(ExceptionType) and
    (AState.ExceptionObject.Typ.CompatibileWith(ExceptionType) <> tclDifferent);
end;

procedure TTopazXVirtualMachine.PerformCATCH(
  var AState: TTopazXVirtualMachineRunState);
var
  ExceptionVariable: TTopazXVariable;
begin
  if AState.Code[AState.Position].Modes[msDestination] = rmRegister then begin
    if AState.ExceptionPending then
      AState.Registers[AState.ActiveStackFrame.Chunk.RegistersOffset +
        AState.Code[AState.Position].Destination] := AState.ExceptionObject
    else
      AState.Registers[AState.ActiveStackFrame.Chunk.RegistersOffset +
        AState.Code[AState.Position].Destination] := nil;
    SetRunStateException(AState, nil);
    exit;
  end;

  if not Assigned(AState.ExceptionObject) then
    InternalRaiseTopazException(AState, recInvalidObject, []);

  ExceptionVariable := TTopazXVariable.Create('EXCEPTION',
    AState.ExceptionObject.Typ, AState.ExceptionObject);
  AState.ActiveStackFrame.Chunk.Locals.AddLocal(
    TTopazXChunkLocal.Create(ExceptionVariable, False)
  );
  AState.GC.RemoveRoot(AState.ExceptionObject);
  AState.ExceptionObject := nil;
  AState.ExceptionPending := False;
end;

procedure TTopazXVirtualMachine.PerformRETHROW(
  var AState: TTopazXVirtualMachineRunState);
var
  Held: TTopazXObject;
begin
  if (AState.Code[AState.Position].Instruction = viRethrow) and
     (AState.Code[AState.Position].Modes[msDestination] = rmRegister) then begin
    Held := TTopazXObject(AState.Registers[
      AState.ActiveStackFrame.Chunk.RegistersOffset +
      AState.Code[AState.Position].Destination]);
    if Assigned(Held) then
      InternalRaiseTopazCatchableException(AState, Held);
    exit;
  end;

  if AState.ExceptionPending then
    InternalRaiseTopazCatchableException(AState, AState.ExceptionObject);
end;

procedure TTopazXVirtualMachine.PerformRAISE(
  var AState: TTopazXVirtualMachineRunState);
var
  Obj: TTopazXObject;
  ExceptionFeature: TTopazXType;
begin
  if AState.Code[AState.Position].Modes[msDestination] = rmImmediate then begin
    PerformRETHROW(AState);
    exit;
  end;

  Obj := InternalGetXObject(AState,
    AState.Code[AState.Position].Destination,
    AState.Code[AState.Position].Modes[msDestination]);
  if AState.PendingException or AState.ControlTransferred then
    exit;
  ExceptionFeature := TTopazXType(FGlobalTypes[TopazXHashException]);
  if Obj.Typ.CompatibileWith(ExceptionFeature) = tclDifferent then
    InternalRaiseTopazException(AState, recInvalidOperation, []);
  InternalRaiseTopazCatchableException(AState, Obj);
end;

procedure TTopazXVirtualMachine.SetRunStateException(
  var AState: TTopazXVirtualMachineRunState; AObject: TTopazXObject);
begin
  if Assigned(AState.ExceptionObject) then
    AState.GC.RemoveRoot(AState.ExceptionObject);
  AState.ExceptionObject := AObject;
  AState.ExceptionPending := Assigned(AObject);
  if Assigned(AObject) then
    AState.GC.AddRoot(AObject);
end;

function TTopazXVirtualMachine.DispatchException(
  var AState: TTopazXVirtualMachineRunState; AObject: TTopazXObject): Boolean;
var
  TryIndex, TargetFrame: SizeInt;
  FinallyTarget: SizeInt;
  TargetCode: TTopazXRuntimeCode;
begin
  Result := False;
  while Length(AState.Tries) > 0 do begin
    TryIndex := High(AState.Tries);
    if AState.Tries[TryIndex].Handling then begin
      FinallyTarget := AState.Tries[TryIndex].FinJmp;
      TargetFrame := AState.Tries[TryIndex].StackFrame;
      TargetCode := AState.Tries[TryIndex].Code;
      SetLength(AState.Tries, TryIndex);
      if FinallyTarget > 0 then begin
        SetRunStateException(AState, AObject);
        while AState.CurentStackFrame > TargetFrame do begin
          Dec(AState.CurentStackFrame);
          AState.StackFrames.Pop;
        end;
        if AState.ActiveStackFrame.ModuleID <> 0 then
          AState.CurrentModule := AState.ActiveStackFrame.ModuleID;
        AState.Code := TargetCode;
        AState.Position := FinallyTarget - 1;
        AState.ControlTransferred := True;
        InternalUpdatePosition(AState);
        exit(True);
      end;
      continue;
    end;

    AState.Tries[TryIndex].Handling := True;
    SetRunStateException(AState, AObject);
    TargetFrame := AState.Tries[TryIndex].StackFrame;
    while AState.CurentStackFrame > TargetFrame do begin
      Dec(AState.CurentStackFrame);
      AState.StackFrames.Pop;
    end;
    if AState.ActiveStackFrame.ModuleID <> 0 then
      AState.CurrentModule := AState.ActiveStackFrame.ModuleID;
    AState.Code := AState.Tries[TryIndex].Code;
    AState.Position := AState.Tries[TryIndex].ExJmp - 1;
    AState.ControlTransferred := True;
    InternalUpdatePosition(AState);
    exit(True);
  end;

  Result := False;
end;

function TTopazXVirtualMachine.HandleRuntimeException(
  var AState: TTopazXVirtualMachineRunState; E: Exception): Boolean;
var
  ExceptionObject: TTopazXObject;

  function CaughtMessage(AError: ETopazError): TTopazSourceString;
  var
    Inferred: TTopazSourcePosition;
  begin
    if not ((AError is ETopazRuntimeError) and
      ETopazRuntimeError(AError).DocPosInferred) then
      exit(AError.ToString);

    Inferred := ETopazRuntimeError(AError).DocPos;
    ETopazRuntimeError(AError).DocPos := TTopazSourcePosition.Empty;
    try
      Result := AError.ToString;
    finally
      ETopazRuntimeError(AError).DocPos := Inferred;
    end;
  end;

begin
  if E is ETopazRaisedException then
    ExceptionObject := ETopazRaisedException(E).ExceptionObject
  else if (E is ETopazError) and ETopazError(E).Catchable then
    ExceptionObject := CreateRuntimeExceptionObject(CaughtMessage(ETopazError(E)))
  else if (E is EArgumentException) or (E is ERangeError) or
    (E is EConvertError) or (E is EDivByZero) or
    (E is EInvalidOperation) then
    ExceptionObject := CreateRuntimeExceptionObject(
      E.ClassName + ': ' + E.Message)
  else
    exit(False);
  Result := DispatchException(AState, ExceptionObject);
end;

function TTopazXVirtualMachine.InternalGetVarConst(
  var AState: TTopazXVirtualMachineRunState; AID: UInt32;
  ARaise: Boolean): TTopazXAnyVariable;
var
  Frame, StartFrame: TTopazXStackFrame;
  DefinitionModule: TTopazXModule;
  Found: Boolean;
  Slot: ^TTopazXLookupCacheEntry;
begin
  StartFrame := AState.ActiveStackFrame;
  Slot := @VarLookupCache[(AID xor AState.CurrentModule xor
    (PtrUInt(StartFrame) shr 4)) and (LOOKUP_CACHE_SIZE - 1)];
  if (Slot^.Version = TopazLookupVersion) and (Slot^.ID = AID) and
     (Slot^.Frame = Pointer(StartFrame)) and (Slot^.Serial = StartFrame.FrameSerial) and
     (Slot^.Module = AState.CurrentModule) and
     (Slot^.VM = Pointer(Self)) then begin
    Result := TTopazXAnyVariable(Slot^.Value);
    if ARaise and (Result.HintDirectivesKinds <> []) then
      ReportHints(Result.HintDirectivesKinds, Result.Name, AState.FileName,
        Result.FHintDirectives, StartFrame.Chunk.SourcePos);
    exit;
  end;

  Found := False;
  Frame := StartFrame;
  while Assigned(Frame) do begin
    if ((AID = TopazXHashSelf) or Frame.IsMain) and Frame.Chunk.Locals.Find(AID, Result) then begin
      Found := True;
      Break;
    end;
    if Assigned(Frame.ImportedGlobals) and
       Frame.ImportedGlobals.FindOnly(AID, Result) then begin
      Found := True;
      Break;
    end;
    if Frame.IsFunction and (Frame.ModuleID <> 0) and
       (Frame.ModuleID <> AState.CurrentModule) and
       Modules.FindOnly(Frame.ModuleID, DefinitionModule) then begin
      Found := DefinitionModule.MainFrame.Chunk.Locals.Find(AID, Result) or
        DefinitionModule.Globals.FindOnly(AID, Result) or
        (Assigned(DefinitionModule.MainFrame.ImportedGlobals) and
        DefinitionModule.MainFrame.ImportedGlobals.FindOnly(AID, Result));
      if Found then Break;
    end;
    if Frame.IsFunction and not Frame.IsClosure then
      Break;
    Frame := Frame.Parent;
  end;

  if not Found then
    Found := Modules[AState.CurrentModule].MainFrame.Chunk.Locals.Find(AID, Result) or
      Modules[AState.CurrentModule].Globals.FindOnly(AID, Result);

  if not Found and Assigned(Modules[AState.CurrentModule].MainFrame.ImportedGlobals) then
    Found := Modules[AState.CurrentModule].MainFrame.ImportedGlobals.FindOnly(AID, Result);

  if not Found then
    Found :=
      Modules[AState.CurrentModule].ImportedGlobals.FindOnly(AID, Result) or
      GlobalVarConst.FindOnly(AID, Result);

  if not Found then begin
    if not ARaise then
      exit(nil);
    InternalRaiseTopazException(AState, recUnknownIdentifier, [TTopazXEmitter(AState.Emmiter).GetName(AID)]);
  end;

  if not ARaise and (Result.HintDirectivesKinds <> []) then
    exit(nil);

  Slot^.VM := Pointer(Self);
  Slot^.Frame := Pointer(StartFrame);
  Slot^.Serial := StartFrame.FrameSerial;
  Slot^.ID := AID;
  Slot^.Module := AState.CurrentModule;
  Slot^.Value := Result;
  Slot^.Version := TopazLookupVersion;

  ReportHints(Result.HintDirectivesKinds, Result.Name, AState.FileName, Result.FHintDirectives, AState.ActiveStackFrame.Chunk.SourcePos);
end;

function TTopazXVirtualMachine.InternalGetLocal(
  var AState: TTopazXVirtualMachineRunState; AID: UInt32): TTopazXAnyVariable;
var
  LocalID, Depth: SizeInt;
  Frame: TTopazXStackFrame = nil;
begin
  LocalID := AID and TOPAZ_SCOPE_LOCALS_MASK;
  Depth := AID >> TOPAZ_SCOPE_LOCALS_SHIFT;
  Frame := AState.ActiveStackFrame;
  while Depth > 0 do begin
    if not Assigned(Frame) then
      break;
    Frame := Frame.Parent;
    Dec(Depth);
  end;

  if not Assigned(Frame) then
    InternalRaiseTopazException(AState, recInvalidOperation, []);

  Result := Frame.FChunk.Locals[LocalID].Variable;

  if not Assigned(Result) then
    InternalRaiseTopazException(AState, recInvalidOperation, []);
end;

function TTopazXVirtualMachine.InternalGetXType(
  var AState: TTopazXVirtualMachineRunState; AID: UInt32): TTopazXType;
var
  I: SizeInt;
  Frame: TTopazXStackFrame;
  DefinitionModule: TTopazXModule;
  Slot: ^TTopazXLookupCacheEntry;

  procedure Store;
  begin
    Slot^.VM := Pointer(Self);
    Slot^.Frame := Pointer(AState.ActiveStackFrame);
    Slot^.Serial := AState.ActiveStackFrame.FrameSerial;
    Slot^.ID := AID;
    Slot^.Module := AState.CurrentModule;
    Slot^.Value := Result;
    Slot^.Extra := Length(AState.LoadedModules);
    Slot^.Version := TopazLookupVersion;
  end;

begin
  Result := nil;

  Frame := AState.ActiveStackFrame;
  Slot := @TypeLookupCache[(AID xor AState.CurrentModule xor
    (PtrUInt(Frame) shr 4)) and (LOOKUP_CACHE_SIZE - 1)];
  if (Slot^.Version = TopazLookupVersion) and (Slot^.ID = AID) and
     (Slot^.Frame = Pointer(Frame)) and (Slot^.Serial = Frame.FrameSerial) and
     (Slot^.Module = AState.CurrentModule) and
     (Slot^.VM = Pointer(Self)) and
     (Slot^.Extra = Length(AState.LoadedModules)) then begin
    Result := TTopazXType(Slot^.Value);
    exit;
  end;

  while Assigned(Frame) do begin
    if Frame.IsMain and Modules[AState.CurrentModule].Types.FindOnly(AID, Result) then begin
      Store;
      exit;
    end;
    if Assigned(Frame.ImportedTypes) and
       Frame.ImportedTypes.FindOnly(AID, Result) then begin
      Store;
      exit;
    end;
    if Frame.IsFunction and (Frame.ModuleID <> 0) and
       (Frame.ModuleID <> AState.CurrentModule) and
       Modules.FindOnly(Frame.ModuleID, DefinitionModule) and
       (DefinitionModule.Types.FindOnly(AID, Result) or
        (Assigned(DefinitionModule.MainFrame.ImportedTypes) and
         DefinitionModule.MainFrame.ImportedTypes.FindOnly(AID, Result))) then begin
      Store;
      exit;
    end;
    if Frame.IsFunction and not Frame.IsClosure then
      break;
    Frame := Frame.Parent;
  end;

  if Modules[AState.CurrentModule].Types.FindOnly(AID, Result) then begin
    Store;
    exit;
  end;

  if Assigned(Modules[AState.CurrentModule].MainFrame.ImportedTypes) and
     Modules[AState.CurrentModule].MainFrame.ImportedTypes.FindOnly(AID, Result) then begin
    Store;
    exit;
  end;

  if Modules[AState.CurrentModule].ImportedTypes.FindOnly(AID, Result) then begin
    Store;
    exit;
  end;

  for i := High(AState.LoadedModules) downto Low(AState.LoadedModules) do
    if Modules[AState.LoadedModules[i]].Types.FindOnly(AID, Result) then begin
      Store;
      exit;
    end;

  FGlobalTypes.FindOnly(AID, Result);
  Store;
end;

function TTopazXVirtualMachine.InternalGetXTypeObject(
  var AState: TTopazXVirtualMachineRunState; AID: UInt32): TTopazXObject;
var
  Typ: TTopazXType;
begin
  Typ := InternalGetXType(AState, AID);

  if Assigned(Typ) then
    Result := Typ.TypeObject
  else
    Result := nil;
end;

function GetObjectFromNone(const AVariable: TTopazXAnyVariable; const AVM: TTopazXVirtualMachine): TTopazXObject;
begin
  Result := nil;
end;

function GetObjectFromVariable(const AVariable: TTopazXAnyVariable; const AVM: TTopazXVirtualMachine): TTopazXObject;
begin
  Result := TTopazXVariable(AVariable).Value;
end;

function GetObjectFromConst(const AVariable: TTopazXAnyVariable; const AVM: TTopazXVirtualMachine): TTopazXObject;
begin
  Result := TTopazXConstant(AVariable).Value;
end;

function GetObjectFromFunction(const AVariable: TTopazXAnyVariable; const AVM: TTopazXVirtualMachine): TTopazXObject;
begin
  Result := TTopazXFunction(AVariable).OverloadsObject(AVM);
end;

type GetObjectFromFunc = function (const AVariable: TTopazXAnyVariable; const AVM: TTopazXVirtualMachine): TTopazXObject;

const GetObjectFromFuncs: array[TTopazXAnyVariableKind] of GetObjectFromFunc = (
  @GetObjectFromNone, @GetObjectFromVariable, @GetObjectFromConst, @GetObjectFromFunction
);

function TTopazXVirtualMachine.InternalGetXObject(
  var AState: TTopazXVirtualMachineRunState; AID: UInt32;
  AMode: TTopazXVirtualInstructionMode; AShare: Boolean): TTopazXObject;
var
  RegisterIndex: UInt64;
  IntegerKind: TTopazObjectKind;
  IntegerValue: QWord;

  function GetObjectFrom(const AVariable: TTopazXAnyVariable): TTopazXObject; inline;
  begin
    if not AShare and (AVariable.Kind = vkVariable) then
      Result := TTopazXVariable(AVariable).FValue
    else
      Result := GetObjectFromFuncs[AVariable.Kind](AVariable, Self);
  end;

begin
  Result := nil;

  case AMode of
    rmRegister: begin
      RegisterIndex := AState.ActiveStackFrame.Chunk.RegistersOffset + AID;
      if AState.Registers.TryGetUnboxedInteger(RegisterIndex, IntegerKind,
        IntegerValue) then begin
        if (IntegerKind = okLongInt) and
           (LongInt(DWord(IntegerValue)) >= SMALL_INT_MIN) and
           (LongInt(DWord(IntegerValue)) <= SMALL_INT_MAX) then begin
          Result := SmallIntObject(LongInt(DWord(IntegerValue)));
          AState.Registers[RegisterIndex] := Result;
        end else begin
          Result := TTopazXObject.New(Self, FBasicTypes[IntegerKind]);
          FGC.AddRoot(Result);
          try
            Move(IntegerValue, Result.Data^,
              TopazRegisterValueSize(IntegerKind));
            AState.Registers[RegisterIndex] := Result;
          finally
            FGC.RemoveRoot(Result);
          end;
        end;
      end else
        Result := AState.Registers[RegisterIndex];
    end;
    rmReference: begin
      Result := InternalGetXTypeObject(AState, AID);

      if not Assigned(Result) then
        Result := GetObjectFrom(InternalGetVarConst(AState, AID));
    end;
    rmLocal:
      Result := GetObjectFrom(InternalGetLocal(AState, AID));
  end;

  if Assigned(Result) and (Result.ObjectKind = okProperty) then
    Result := TTopazXTypeProperty(Result.Typ).GetValue(Result, TTopazXObject(Result.FData), @AState);

  if AState.PendingException or AState.ControlTransferred then
    exit(nil);

  if not Assigned(Result) then
    InternalRaiseTopazException(AState, recInvalidObject, []);
end;

function TTopazXVirtualMachine.TryStoreUnboxedToVariable(
  var AState: TTopazXVirtualMachineRunState; ADestID: UInt32;
  AMode: TTopazXVirtualInstructionMode; AKind: TTopazObjectKind;
  AValue: QWord): Boolean;
var
  V: TTopazXAnyVariable;
  Vr: TTopazXVariable;
  Typ: TTopazXType;
  Boxed: TTopazXObject;
  Size: SizeInt;
begin
  Result := False;
  Size := TopazRegisterValueSize(AKind);
  if Size = 0 then
    exit;

  case AMode of
    rmReference: V := InternalGetVarConst(AState, ADestID);
    rmLocal: V := FastLocalVariable(AState, ADestID);
    else exit;
  end;

  if AState.PendingException or AState.ControlTransferred or
     not Assigned(V) or (V.Kind <> vkVariable) then
    exit;

  Vr := TTopazXVariable(V);
  Typ := FBasicTypes[AKind];
  if (Vr.ClassType <> TTopazXVariable) or (Vr.FTyp <> Typ) then
    exit;

  if Vr.FExclusive and Assigned(Vr.FValue) and (Vr.FValue.Typ = Typ) and
     Assigned(Vr.FValue.Data) then begin
    case Size of
      4: PDWord(Vr.FValue.Data)^ := DWord(AValue);
      8: PQWord(Vr.FValue.Data)^ := AValue;
    else
      Move(AValue, Vr.FValue.Data^, Size);
    end;
    exit(True);
  end;

  if Vr.FOwnedClean and Assigned(Vr.FOwned) and (Vr.FOwned.FTyp = Typ) and
     Assigned(Vr.FOwned.FData) then begin
    case Size of
      4: PDWord(Vr.FOwned.FData)^ := DWord(AValue);
      8: PQWord(Vr.FOwned.FData)^ := AValue;
    else
      Move(AValue, Vr.FOwned.FData^, Size);
    end;
    Vr.RebindValue(Vr.FOwned);
    Vr.FExclusive := True;
    exit(True);
  end;

  Boxed := TTopazXObject.New(Self, Typ);
  FGC.AddRoot(Boxed);
  try
    Move(AValue, Boxed.Data^, Size);
    if Vr.Assign(Boxed) then begin
      Vr.FExclusive := True;
      if Vr.FValue = Boxed then begin
        Vr.FOwned := Boxed;
        Vr.FOwnedClean := True;
      end;
      Result := True;
    end;
  finally
    FGC.RemoveRoot(Boxed);
  end;
end;

function TTopazXVirtualMachine.FastLocalVariable(
  var AState: TTopazXVirtualMachineRunState;
  AID: UInt32): TTopazXAnyVariable;
var
  Frame: TTopazXStackFrame;
  Depth, LocalID: SizeInt;
  Locals: TTopazXChunkLocals;
begin
  Result := nil;
  Frame := AState.ActiveStackFrame;
  Depth := AID >> TOPAZ_SCOPE_LOCALS_SHIFT;
  while (Depth > 0) and Assigned(Frame) do begin
    Frame := Frame.Parent;
    Dec(Depth);
  end;
  if not Assigned(Frame) then
    exit;

  LocalID := AID and TOPAZ_SCOPE_LOCALS_MASK;
  Locals := Frame.Chunk.Locals;
  if LocalID < Locals.LSize then
    Result := Locals.L[LocalID].Variable;
end;

function TTopazXVirtualMachine.SmallIntObject(AValue: LongInt): TTopazXObject;
var
  Index: SizeInt;
begin
  Index := AValue - SMALL_INT_MIN;
  Result := FSmallInts[Index];
  if Assigned(Result) then
    exit;

  Result := TTopazXObject.New(Self, FBasicTypes[okLongInt]);
  PLongInt(Result.FData)^ := AValue;
  if not Assigned(FSmallIntHolder) then begin
    FSmallIntHolder := TTopazXCollectableObject.Create;
    FSmallIntHolder.Collector := FGC;
    FGC.AddRoot(FSmallIntHolder);
  end;
  FSmallIntHolder.AddChild(Result);
  FSmallInts[Index] := Result;
end;

function TTopazXVirtualMachine.TryFusedStoreArith(
  var AState: TTopazXVirtualMachineRunState; APosition: SizeInt): Boolean;
var
  Obj: TTopazXObject;
  Kind: TTopazObjectKind;
  Bits: QWord;
begin
  Result := False;
  if APosition + 1 >= Length(AState.Code) then
    exit;

  if AState.Code[APosition].StoredAsArgument then
    exit;

  case AState.Code[APosition + 1].Instruction of
    viAdd, viSub, viMul, viMod, viDiv, viFDiv, viLt, viGt, viEq, viLEq, viGEq, viNEq:
      ;
  else
    exit;
  end;

  if AState.Code[APosition + 1].HasBreakpoint then
    exit;

  Obj := TTopazXObject(AState.Code[APosition].Source.Immediate);
  if not Assigned(Obj) or not Assigned(Obj.FData) then
    exit;

  if Obj.FTyp = FBasicTypes[okLongInt] then begin
    Kind := okLongInt;
    Bits := PDWord(Obj.FData)^;
  end else if Obj.FTyp = FBasicTypes[okDouble] then begin
    Kind := okDouble;
    Bits := PQWord(Obj.FData)^;
  end else
    exit;

  AState.Registers.SetUnboxedInteger(
    AState.ActiveStackFrame.Chunk.RegistersOffset +
    AState.Code[APosition].Destination, Kind, Bits);
  Result := TryFastArith(AState, AState.Code[APosition + 1]);
end;

function TTopazXVirtualMachine.TryFusedArrayAdd(
  var AState: TTopazXVirtualMachineRunState; APosition: SizeInt): Boolean;
var
  BObj, Value: TTopazXObject;
  ArrType: TTopazXTypeArray;
  Stack: TTopazXRegisters.TArgumentsStack;
begin
  Result := False;
  if APosition + 1 >= Length(AState.Code) then
    exit;

  if (AState.Code[APosition].Modes[msFirstSource] <> rmRegister) or
     (AState.Code[APosition].Source.Second <> TopazXHashAdd) or
     (AState.Code[APosition].Modes[msDestination] <> rmRegister) or
     AState.Code[APosition].StoredAsArgument then
    exit;

  if (AState.Code[APosition + 1].Instruction <> viCall) or
     (AState.Code[APosition + 1].Modes[msFirstSource] <> rmRegister) or
     (AState.Code[APosition + 1].Source.First <> AState.Code[APosition].Destination) or
     (AState.Code[APosition + 1].Source.Second <> 2) or
     AState.Code[APosition + 1].StoredAsArgument or
     AState.Code[APosition + 1].HasBreakpoint then
    exit;

  BObj := AState.Registers[AState.ActiveStackFrame.Chunk.RegistersOffset +
    AState.Code[APosition].Source.First];
  if not Assigned(BObj) or (BObj.FTyp.ClassType <> TTopazXTypeArray) or
     not Assigned(BObj.TypData) then
    exit;

  Stack := AState.Registers.A;
  if (Stack.Depth < 2) or (Stack.Top(1) <> BObj) then
    exit;

  Value := Stack.Top(0);
  ArrType := TTopazXTypeArray(BObj.FTyp);
  if not Assigned(Value) or ArrType.ArrayType.IsAuto or
     (Value.FTyp <> ArrType.ArrayType) then
    exit;

  Stack.Discard(2);
  TTopazXTypeArrayData(BObj.TypData).Add(Value);
  Result := True;
end;

function TTopazXVirtualMachine.TryFusedIndexGet(
  var AState: TTopazXVirtualMachineRunState; APosition: SizeInt): Boolean;
var
  ArrObj, Elem: TTopazXObject;
  V: TTopazXAnyVariable;
  IndexKind: TTopazObjectKind;
  IndexBits: QWord;
  Id, Size: SizeInt;
  Data: TTopazXTypeArrayData;
  ArrayMode: TTopazXVirtualInstructionMode;
begin
  Result := False;
  if APosition + 2 >= Length(AState.Code) then
    exit;

  if (AState.Code[APosition].Instruction <> viMov) or
     not AState.Code[APosition].StoredAsArgument or
     (AState.Code[APosition].Modes[msDestination] <> rmRegister) or
     (AState.Code[APosition + 1].Instruction <> viMov) or
     not AState.Code[APosition + 1].StoredAsArgument or
     (AState.Code[APosition + 1].Modes[msDestination] <> rmRegister) or
     (AState.Code[APosition + 2].Instruction <> viMapCall) or
     (AState.Code[APosition + 2].Modes[msFirstSource] <> rmRegister) or
     (AState.Code[APosition + 2].Source.First <> AState.Code[APosition].Destination) or
     (AState.Code[APosition + 2].Source.Second <> 2) or
     AState.Code[APosition + 1].HasBreakpoint or
     AState.Code[APosition + 2].HasBreakpoint then
    exit;

  ArrayMode := AState.Code[APosition].Modes[msFirstSource];
  case ArrayMode of
    rmLocal: begin
      V := FastLocalVariable(AState, AState.Code[APosition].Source.First);
      if not Assigned(V) then
        exit;
      if V.Kind = vkVariable then
        ArrObj := TTopazXVariable(V).FValue
      else if V.Kind = vkConstant then
        ArrObj := TTopazXConstant(V).Value
      else
        exit;
    end;
    rmReference: begin
      if Assigned(InternalGetXType(AState, AState.Code[APosition].Source.First)) then
        exit;
      V := InternalGetVarConst(AState, AState.Code[APosition].Source.First);
      if AState.PendingException or AState.ControlTransferred or not Assigned(V) then
        exit;
      if V.Kind = vkVariable then
        ArrObj := TTopazXVariable(V).FValue
      else if V.Kind = vkConstant then
        ArrObj := TTopazXConstant(V).Value
      else
        exit;
    end;
  else
    exit;
  end;

  if not Assigned(ArrObj) or (ArrObj.FTyp.ClassType <> TTopazXTypeArray) or
     not Assigned(ArrObj.TypData) then
    exit;

  if not TryReadFastOperand(AState, AState.Code[APosition + 1].Source.First,
       AState.Code[APosition + 1].Modes[msFirstSource], IndexKind, IndexBits) or
     (IndexKind <> okLongInt) then
    exit;

  Data := TTopazXTypeArrayData(ArrObj.TypData);
  Size := Data.Size;
  Id := LongInt(DWord(IndexBits));
  if Id < 0 then
    Id := Size - Abs(Id);
  Elem := Data.GetElement(Id);
  if not Assigned(Elem) then
    exit;

  if (AState.Code[APosition + 2].Modes[msDestination] = rmRegister) and
     not AState.Code[APosition + 2].StoredAsArgument and
     (Elem.FTyp = FBasicTypes[okLongInt]) and Assigned(Elem.FData) then
    AState.Registers.SetUnboxedInteger(
      AState.ActiveStackFrame.Chunk.RegistersOffset +
      AState.Code[APosition + 2].Destination, okLongInt, PDWord(Elem.FData)^)
  else begin
    InternalSetXObject(AState, AState.Code[APosition + 2].Destination,
      AState.Code[APosition + 2].Modes[msDestination], Elem);
    InternalStoreXObjectAsArgument(AState,
      AState.Code[APosition + 2].StoredAsArgument, Elem);
  end;
  Result := True;
end;

function TTopazXVirtualMachine.TryReadFastOperand(
  var AState: TTopazXVirtualMachineRunState; AID: UInt32;
  AMode: TTopazXVirtualInstructionMode; out AKind: TTopazObjectKind;
  out AValue: QWord): Boolean;
var
  V: TTopazXAnyVariable;
  Obj: TTopazXObject;
  Size: SizeInt;
begin
  Result := False;
  AValue := 0;
  case AMode of
    rmRegister: begin
      if AState.Registers.TryGetUnboxedInteger(
        AState.ActiveStackFrame.Chunk.RegistersOffset + AID, AKind, AValue) then
        exit(AKind in [okLongInt, okDouble, okBoolean]);
      Obj := AState.Registers[AState.ActiveStackFrame.Chunk.RegistersOffset + AID];
    end;
    rmLocal: begin
      V := FastLocalVariable(AState, AID);
      if not Assigned(V) then
        exit;
      if V.Kind = vkVariable then
        Obj := TTopazXVariable(V).FValue
      else if V.Kind = vkConstant then
        Obj := TTopazXConstant(V).Value
      else
        exit;
    end;
    rmReference: begin
      if Assigned(InternalGetXType(AState, AID)) then
        exit;
      V := InternalGetVarConst(AState, AID);
      if AState.PendingException or AState.ControlTransferred or
         not Assigned(V) then
        exit;
      if V.Kind = vkVariable then
        Obj := TTopazXVariable(V).FValue
      else if V.Kind = vkConstant then
        Obj := TTopazXConstant(V).Value
      else
        exit;
    end;
  else
    exit;
  end;

  if not Assigned(Obj) or not Assigned(Obj.FData) then
    exit;
  if Obj.FTyp = FBasicTypes[okLongInt] then begin
    AKind := okLongInt;
    AValue := PDWord(Obj.FData)^;
    exit(True);
  end;
  if Obj.FTyp = FBasicTypes[okDouble] then begin
    AKind := okDouble;
    AValue := PQWord(Obj.FData)^;
    exit(True);
  end;
  if not Assigned(Obj.TargetType) or (Obj.ObjectKind = okProperty) then
    exit;
  AKind := Obj.TargetType.CurrentKind;
  case AKind of
    okLongInt: Size := SizeOf(LongInt);
    okDouble: Size := SizeOf(Double);
    okBoolean: Size := SizeOf(Boolean);
  else
    exit;
  end;
  Move(Obj.Data^, AValue, Size);
  Result := True;
end;

function TTopazXVirtualMachine.TryFastStringAppend(
  var AState: TTopazXVirtualMachineRunState;
  const ACode: TTopazXVirtualCode): Boolean;
var
  V: TTopazXAnyVariable;
  Vr: TTopazXVariable;
  Obj, Other, Boxed: TTopazXObject;
  OldLen, AddLen: SizeInt;
begin
  Result := False;
  case ACode.Modes[msDestination] of
    rmLocal: V := InternalGetLocal(AState, ACode.Destination);
    rmReference: begin
      if Assigned(InternalGetXType(AState, ACode.Destination)) then
        exit;
      V := InternalGetVarConst(AState, ACode.Destination);
    end;
  else
    exit;
  end;
  if AState.PendingException or AState.ControlTransferred or
     not Assigned(V) or (V.Kind <> vkVariable) then
    exit;

  Vr := TTopazXVariable(V);
  if (Vr.ClassType <> TTopazXVariable) then
    exit;
  Obj := Vr.FValue;
  if not Assigned(Obj) or not Assigned(Obj.TargetType) or
     (Obj.TargetType.CurrentKind <> okUnicodeString) or
     (Obj.ObjectKind = okProperty) then
    exit;

  case ACode.Modes[msSecondSource] of
    rmRegister:
      Other := AState.Registers[AState.ActiveStackFrame.Chunk.RegistersOffset +
        ACode.Source.Second];
    rmLocal, rmReference: begin
      if ACode.Modes[msSecondSource] = rmLocal then
        V := InternalGetLocal(AState, ACode.Source.Second)
      else begin
        if Assigned(InternalGetXType(AState, ACode.Source.Second)) then
          exit;
        V := InternalGetVarConst(AState, ACode.Source.Second);
      end;
      if AState.PendingException or AState.ControlTransferred or
         not Assigned(V) then
        exit;
      if V.Kind = vkVariable then
        Other := TTopazXVariable(V).FValue
      else if V.Kind = vkConstant then
        Other := TTopazXConstant(V).Value
      else
        exit;
    end;
  else
    exit;
  end;
  if not Assigned(Other) or not Assigned(Other.TargetType) or
     not (Other.TargetType.CurrentKind in [okUnicodeString, okChar, okWideChar]) or
     (Other.ObjectKind = okProperty) or not Assigned(Other.FData) and
       (Other.TargetType.CurrentKind <> okUnicodeString) then
    exit;

  if not Vr.FExclusive then begin
    Boxed := TTopazXObject.New(Self, Obj.Typ);
    FGC.AddRoot(Boxed);
    try
      UnicodeString(Boxed.FData) := UnicodeString(Obj.FData);
      if not Vr.Assign(Boxed) then
        exit;
      Vr.FExclusive := True;
    finally
      FGC.RemoveRoot(Boxed);
    end;
    Obj := Vr.FValue;
    if not Assigned(Obj) then
      exit;
  end;

  OldLen := Length(UnicodeString(Obj.FData));
  case Other.TargetType.CurrentKind of
    okChar: begin
      SetLength(UnicodeString(Obj.FData), OldLen + 1);
      UnicodeString(Obj.FData)[OldLen + 1] := WideChar(PByte(Other.FData)^);
    end;
    okWideChar: begin
      SetLength(UnicodeString(Obj.FData), OldLen + 1);
      UnicodeString(Obj.FData)[OldLen + 1] := PWideChar(Other.FData)^;
    end;
  else
    AddLen := Length(UnicodeString(Other.FData));
    if AddLen > 0 then begin
      SetLength(UnicodeString(Obj.FData), OldLen + AddLen);
      Move(PWideChar(UnicodeString(Other.FData))^,
        (PWideChar(UnicodeString(Obj.FData)) + OldLen)^, AddLen * SizeOf(WideChar));
    end;
  end;
  Result := True;
end;

function TTopazXVirtualMachine.StoreFastResult(
  var AState: TTopazXVirtualMachineRunState;
  const ACode: TTopazXVirtualCode; AKind: TTopazObjectKind;
  ABits: QWord): Boolean;
var
  Obj: TTopazXObject;
  RegisterIndex: UInt64;
begin
  if ACode.Modes[msDestination] <> rmRegister then begin
    if ACode.StoredAsArgument then
      exit(False);
    exit(TryStoreUnboxedToVariable(AState, ACode.Destination,
      ACode.Modes[msDestination], AKind, ABits));
  end;

  RegisterIndex := AState.ActiveStackFrame.Chunk.RegistersOffset +
    ACode.Destination;
  if not ACode.StoredAsArgument then begin
    AState.Registers.SetUnboxedInteger(RegisterIndex, AKind, ABits);
    exit(True);
  end;

  if (AKind = okLongInt) and (LongInt(DWord(ABits)) >= SMALL_INT_MIN) and
     (LongInt(DWord(ABits)) <= SMALL_INT_MAX) then
    Obj := SmallIntObject(LongInt(DWord(ABits)))
  else begin
    Obj := TTopazXObject.New(Self, FBasicTypes[AKind]);
    case TopazRegisterValueSize(AKind) of
      4: PDWord(Obj.FData)^ := DWord(ABits);
      8: PQWord(Obj.FData)^ := ABits;
    else
      Move(ABits, Obj.FData^, TopazRegisterValueSize(AKind));
    end;
  end;
  AState.Registers[RegisterIndex] := Obj;
  InternalStoreXObjectAsArgument(AState, True, Obj);
  Result := True;
end;

var FastIntState: ShortInt = 0;

function TTopazXVirtualMachine.TryFastStringOperation(
  var AState: TTopazXVirtualMachineRunState;
  const ACode: TTopazXVirtualCode): Boolean;
var
  Left, Right, Joined: TTopazXObject;

  function Peek(AID: UInt32; AMode: TTopazXVirtualInstructionMode): TTopazXObject;
  var
    V: TTopazXAnyVariable;
    Index: UInt64;
    Kind: TTopazObjectKind;
    Bits: QWord;
  begin
    Result := nil;
    V := nil;
    case AMode of
      rmRegister: begin
        Index := AState.ActiveStackFrame.Chunk.RegistersOffset + AID;
        if not AState.Registers.TryGetUnboxedInteger(Index, Kind, Bits) then
          Result := AState.Registers[Index];
      end;
      rmLocal: V := FastLocalVariable(AState, AID);
      rmReference:
        if not Assigned(InternalGetXType(AState, AID)) then
          V := InternalGetVarConst(AState, AID);
    end;
    if Assigned(V) then
      if V.Kind = vkVariable then
        Result := TTopazXVariable(V).FValue
      else if V.Kind = vkConstant then
        Result := TTopazXConstant(V).Value;
    if Assigned(Result) and
       (not Assigned(Result.TargetType) or (Result.ObjectKind = okProperty) or
        (Result.TargetType.ClassType <> TTopazXTypeString) or
        (Result.TargetType.CurrentKind <> okUnicodeString)) then
      Result := nil;
  end;

begin
  Result := False;
  Left := Peek(ACode.Source.First, ACode.Modes[msFirstSource]);
  if not Assigned(Left) or AState.PendingException or
     AState.ControlTransferred then
    exit;
  Right := Peek(ACode.Source.Second, ACode.Modes[msSecondSource]);
  if not Assigned(Right) or AState.PendingException or
     AState.ControlTransferred then
    exit;
  if ACode.Instruction <> viAdd then
    exit(StoreFastResult(AState, ACode, okBoolean,
      Ord((UnicodeString(Left.FData) = UnicodeString(Right.FData)) =
        (ACode.Instruction = viEq))));

  if (ACode.Modes[msDestination] <> rmRegister) or
     (TopazInbuiltOperators.Results[stkPlus, okUnicodeString,
       okUnicodeString] <> okUnicodeString) then
    exit;
  Joined := TTopazXObject.New(Self, FBasicTypes[okUnicodeString]);
  FGC.AddRoot(Joined);
  try
    UnicodeString(Joined.FData) := UnicodeString(Left.FData) +
      UnicodeString(Right.FData);
    InternalSetXObject(AState, ACode.Destination, rmRegister, Joined);
    InternalStoreXObjectAsArgument(AState, ACode.StoredAsArgument, Joined);
  finally
    FGC.RemoveRoot(Joined);
  end;
  Result := True;
end;

function TTopazXVirtualMachine.TryFastArith(
  var AState: TTopazXVirtualMachineRunState;
  const ACode: TTopazXVirtualCode): Boolean;
var
  Op: TTopazSourceTokenKind;
  LKind, RKind, ResultKind: TTopazObjectKind;
  L, R, ResultBits: QWord;
  LI, RI: LongInt;
  LD, RD, RDbl: Double;
  IsCompare: Boolean;
begin
  Result := False;
  if (ACode.StoredAsArgument and (ACode.Modes[msDestination] <> rmRegister)) or
     not (ACode.Modes[msDestination] in [rmRegister, rmLocal, rmReference]) then
    exit;

  if (ACode.Instruction = viAdd) and not ACode.StoredAsArgument and
     (ACode.Modes[msDestination] in [rmLocal, rmReference]) and
     (ACode.Modes[msFirstSource] = ACode.Modes[msDestination]) and
     (ACode.Source.First = ACode.Destination) and
     TryFastStringAppend(AState, ACode) then
    exit(True);

  if (ACode.Instruction in [viAdd, viEq, viNEq]) and
     TryFastStringOperation(AState, ACode) then
    exit(True);

  if not TryReadFastOperand(AState, ACode.Source.First,
       ACode.Modes[msFirstSource], LKind, L) or
     not TryReadFastOperand(AState, ACode.Source.Second,
       ACode.Modes[msSecondSource], RKind, R) then
    exit;
  if (LKind = okBoolean) or (RKind = okBoolean) then
    exit;

  if (LKind = okLongInt) and (RKind = okLongInt) and (FastIntState >= 0) then begin
    if FastIntState = 0 then begin
      if (TopazInbuiltOperators.Results[stkPlus, okLongInt, okLongInt] = okLongInt) and
         (TopazInbuiltOperators.Results[stkMinus, okLongInt, okLongInt] = okLongInt) and
         (TopazInbuiltOperators.Results[stkAsterisk, okLongInt, okLongInt] = okLongInt) and
         (TopazInbuiltOperators.Results[stkMod, okLongInt, okLongInt] = okLongInt) and
         (TopazInbuiltOperators.Results[stkDivI, okLongInt, okLongInt] = okLongInt) and
         (TopazInbuiltOperators.Results[stkLess, okLongInt, okLongInt] = okBoolean) then
        FastIntState := 1
      else
        FastIntState := -1;
    end;
    if FastIntState = 1 then begin
      LI := LongInt(L);
      RI := LongInt(R);
      ResultKind := okLongInt;

      case ACode.Instruction of
        viAdd: 
          ResultBits := DWord(LI + RI);
        viSub: 
          ResultBits := DWord(LI - RI);
        viMul: 
          ResultBits := DWord(LI * RI);
        viMod: 
          if RI <> 0 then 
            ResultBits := DWord(LI mod RI) 
          else 
            exit;
        viDiv:
          if (RI <> 0) and (RI <> -1) then
            ResultBits := DWord(LI div RI)
          else
            exit;
        viLt: begin 
          ResultBits := Ord(LI < RI); 
          ResultKind := okBoolean; 
        end;
        viGt: begin 
          ResultBits := Ord(LI > RI); 
          ResultKind := okBoolean; 
        end;
        viEq: begin 
          ResultBits := Ord(LI = RI); 
          ResultKind := okBoolean; 
        end;
        viLEq: begin 
          ResultBits := Ord(LI <= RI); 
          ResultKind := okBoolean; 
        end;
        viGEq: begin 
          ResultBits := Ord(LI >= RI); 
          ResultKind := okBoolean; 
        end;
        viNEq: begin 
          ResultBits := Ord(LI <> RI); 
          ResultKind := okBoolean; 
        end;
      else
        exit;
      end;
      exit(StoreFastResult(AState, ACode, ResultKind, ResultBits));
    end;
  end;

  case ACode.Instruction of
    viAdd: Op := stkPlus;
    viSub: Op := stkMinus;
    viMul: Op := stkAsterisk;
    viMod: Op := stkMod;
    viFDiv: Op := stkDivR;
    viLt: Op := stkLess;
    viGt: Op := stkGreater;
    viEq: Op := stkEqual;
    viLEq: Op := stkLessEqual;
    viGEq: Op := stkGreaterEqual;
    viNEq: Op := stkNotEqual;
  else
    exit;
  end;

  ResultKind := TopazInbuiltOperators.Results[Op, LKind, RKind];
  IsCompare := Op in [stkLess, stkGreater, stkEqual, stkLessEqual,
    stkGreaterEqual, stkNotEqual];

  if IsCompare then begin
    if ResultKind <> okBoolean then
      exit;
  end else if not (ResultKind in [okLongInt, okDouble]) then
    exit;

  ResultBits := 0;
  if (LKind = okLongInt) and (RKind = okLongInt) then begin
    LI := LongInt(L);
    RI := LongInt(R);
    case Op of
      stkPlus: ResultBits := DWord(LI + RI);
      stkMinus: ResultBits := DWord(LI - RI);
      stkAsterisk: ResultBits := DWord(LI * RI);
      stkMod: begin
        if (RI = 0) or (ResultKind <> okLongInt) then
          exit;
        ResultBits := DWord(LI mod RI);
      end;
      stkLess: ResultBits := Ord(LI < RI);
      stkGreater: ResultBits := Ord(LI > RI);
      stkEqual: ResultBits := Ord(LI = RI);
      stkLessEqual: ResultBits := Ord(LI <= RI);
      stkGreaterEqual: ResultBits := Ord(LI >= RI);
      stkNotEqual: ResultBits := Ord(LI <> RI);
    else
      exit;
    end;
    if (ResultKind = okDouble) and not IsCompare then
      exit;
  end else begin
    if LKind = okDouble then
      Move(L, LD, SizeOf(Double))
    else
      LD := LongInt(L);
    if RKind = okDouble then
      Move(R, RD, SizeOf(Double))
    else
      RD := LongInt(R);
    if (not IsCompare) and (ResultKind <> okDouble) then
      exit;
    case Op of
      stkPlus: RDbl := LD + RD;
      stkMinus: RDbl := LD - RD;
      stkAsterisk: RDbl := LD * RD;
      stkDivR: begin
        if RD = 0 then
          exit;
        RDbl := LD / RD;
      end;
      stkLess: ResultBits := Ord(LD < RD);
      stkGreater: ResultBits := Ord(LD > RD);
      stkEqual: ResultBits := Ord(LD = RD);
      stkLessEqual: ResultBits := Ord(LD <= RD);
      stkGreaterEqual: ResultBits := Ord(LD >= RD);
      stkNotEqual: ResultBits := Ord(LD <> RD);
    else
      exit;
    end;
    if not IsCompare then
      Move(RDbl, ResultBits, SizeOf(Double));
  end;

  Result := StoreFastResult(AState, ACode, ResultKind, ResultBits);
end;

procedure TTopazXVirtualMachine.InternalSetXObject(
  var AState: TTopazXVirtualMachineRunState; ADestID: UInt32;
  AMode: TTopazXVirtualInstructionMode; AValue: TTopazXObject);
var
  V: TTopazXAnyVariable = nil;
  Vr: TTopazXVariable absolute V;
  Typ: TTopazXType;
begin
  case AMode of
    rmReference:
      V := InternalGetVarConst(AState, ADestID);
    rmLocal:
      V := InternalGetLocal(AState, ADestID);
    rmRegister: begin
      AState.Registers[AState.ActiveStackFrame.Chunk.RegistersOffset + ADestID] := AValue;
      exit;
    end
    else InternalRaiseTopazException(AState, recInvalidObject, []);
  end;

  Typ := Vr.Typ.WithoutAlias;
  case Typ.Kind of
    okProperty: begin
      TTopazXTypeProperty(Typ).SetValue(Vr.Value, AValue, @AState);
      exit;
    end;
    okInstance:
      ; // todo
  end;

  if not V.Assign(AValue) then
  case V.Kind of
    vkVariable:
      InternalRaiseTopazException(AState, recIncompatibileTypes, [TTopazXVariable(V).Typ.Name, AValue.Typ.Name]);
    vkConstant:
      if TTopazXConstant(V).Initialized then
        InternalRaiseTopazException(AState, recConstantAssigned, [V.Name])
      else
        InternalRaiseTopazException(AState, recIncompatibileTypes, [TTopazXConstant(V).Typ.Name, AValue.Typ.Name]);
    else InternalRaiseTopazException(AState, recIncompatibileTypes, [V.Name, AValue.Typ.Name]);
  end;
end;

procedure TTopazXVirtualMachine.InternalStoreXObjectAsArgument(
  var AState: TTopazXVirtualMachineRunState; AStore: Boolean;
  AObject: TTopazXObject);
begin
  if AStore and Assigned(AObject) then
    AState.Registers.A.Push(AObject);
end;

procedure TTopazXVirtualMachine.InternalFindFunction(
  var AState: TTopazXVirtualMachineRunState; AID: UInt32; constref
  AArgs: TTopazXObjectArray; out AFuncOverload: TTopazXFunctionOverload);
var
  VarObj: TTopazXAnyVariable;
  Frame: TTopazXStackFrame;
  DefinitionModule: TTopazXModule;
  Found: Boolean;
begin
  AFuncOverload := nil;

  Found := False;
  Frame := AState.ActiveStackFrame;
  while Assigned(Frame) do begin
    if Frame.IsMain and Frame.Chunk.Locals.Find(AID, VarObj) then begin
      Found := True;
      Break;
    end;
    if Assigned(Frame.ImportedGlobals) and
       Frame.ImportedGlobals.FindOnly(AID, VarObj) then begin
      Found := True;
      Break;
    end;
    if not Frame.IsMain and Frame.Chunk.Locals.Find(AID, VarObj) and
       (VarObj.Kind = vkFunction) then begin
      Found := True;
      Break;
    end;
    if Frame.IsFunction and (Frame.ModuleID <> 0) and
       (Frame.ModuleID <> AState.CurrentModule) and
       Modules.FindOnly(Frame.ModuleID, DefinitionModule) then begin
      Found := DefinitionModule.MainFrame.Chunk.Locals.Find(AID, VarObj) or
        DefinitionModule.Globals.FindOnly(AID, VarObj) or
        (Assigned(DefinitionModule.MainFrame.ImportedGlobals) and
        DefinitionModule.MainFrame.ImportedGlobals.FindOnly(AID, VarObj));
      if Found then Break;
    end;
    if Frame.IsFunction and not Frame.IsClosure then
      Break;
    Frame := Frame.Parent;
  end;

  if not Found then
    Found := Modules[AState.CurrentModule].MainFrame.Chunk.Locals.Find(AID, VarObj) or
      Modules[AState.CurrentModule].Globals.FindOnly(AID, VarObj);

  if not Found and
     Assigned(Modules[AState.CurrentModule].MainFrame.ImportedGlobals) then
    Found := Modules[AState.CurrentModule].MainFrame.ImportedGlobals.FindOnly(
      AID, VarObj);

  if not Found then
    Found :=
      Modules[AState.CurrentModule].ImportedGlobals.FindOnly(AID, VarObj) or
      FGlobalVarConst.FindOnly(AID, VarObj);

  if Found and (VarObj.Kind = vkFunction) then begin
    AFuncOverload := TTopazXFunction(VarObj).Overloads.Get(AArgs);
  end;
end;

{$if defined(CPUX86_64) or defined(CPUAARCH64)}
function TopazInvokeCompiled(AVM: TTopazXVirtualMachine;
  AOverload: TTopazXFunctionOverload; const AArgs: TTopazXObjectArray;
  ATask: TTopazAsyncTask; out AReturnType: TTopazXType; out ABits: QWord;
  out AErrorCode: SizeInt): Boolean; forward;
{$endif}

procedure TTopazXVirtualMachine.InternalInvokeAsyncFunction(
  const ATask: TTopazAsyncTask; out AResult: TObject);
var
  FuncOvld: TTopazXFunctionOverload;
  Args: PTopazXObjectArray;
  Obj: TTopazXObject = nil;
  PreviousReadHandler: TTopazConsoleReadCharEvent;
  PreviousWriteHandler, PreviousErrorHandler: TTopazConsoleWriteEvent;

  procedure InvokeInbuilt;
  var
    fn: TTopazXFunctionInbuiltOverload absolute FuncOvld;
  begin
    EnterInstructionLock;
    try
      if ATask.CancellationRequested then
        InternalRaiseAsyncTaskCancelled;
      if not Assigned(fn.CodePtr) or not fn.CodePtr(Self, Args^, TTopazXObject(AResult)) then
        raise ETopazRuntimeError.Create(recFunctionCallInside, [fn.Name]);
      if Assigned(AResult) and Assigned(Obj) then
        Obj.AddChild(TTopazXManagedObject(AResult));
    finally
      LeaveInstructionLock;
    end;
  end;

  {$if defined(CPUX86_64) or defined(CPUAARCH64)}
  function InvokeNative: Boolean;
  var
    ReturnType: TTopazXType;
    Bits: QWord;
    ErrorCode: SizeInt;
    Value: TTopazXObject;
  begin
    Result := False;
    if not Assigned(Obj) or
       (FuncOvld.ClassType <> TTopazXFunctionDefaultOverload) or
       not Assigned(TTopazXFunctionDefaultOverload(FuncOvld).FCPUAddress) then
      exit;
    EnterInstructionLock;
    try
      if not TopazInvokeCompiled(Self, FuncOvld, Args^, ATask, ReturnType,
        Bits, ErrorCode) then
        exit;
      if ErrorCode <> 0 then begin
        if ErrorCode <> TOPAZ_NATIVE_ERROR_INTERRUPTED then
          TTopazXFunctionDefaultOverload(FuncOvld).FCPUAddress := nil;
        exit;
      end;
      Value := TTopazXObject.New(Self, ReturnType);
      Obj.AddChild(Value);
      if ReturnType = FBasicTypes[okLongInt] then
        PLongInt(Value.FData)^ := LongInt(Bits)
      else if ReturnType = FBasicTypes[okBoolean] then
        PBoolean(Value.FData)^ := Bits <> 0
      else
        PQWord(Value.FData)^ := Bits;
      AResult := Value;
      Result := True;
    finally
      LeaveInstructionLock;
    end;
  end;
  {$endif}

  procedure InvokeNormal;
  var
    Frame: TTopazXStackFrame;
    ResultVariable: TTopazXAnyVariable;
  begin
    {$if defined(CPUX86_64) or defined(CPUAARCH64)}
    if InvokeNative then
      exit;
    {$endif}
    Frame := TTopazXStackFrame(ATask.Future.Data.Data[2]);
    RunCode(TTopazXFunctionDefaultOverload(FuncOvld).RuntimeCode,
      'task#' + IntToHex(ATask.ID){%H-}, '', FEmitter, False, Frame, True,
      ATask, UInt32(PtrUInt(ATask.Future.Data.Data[3])));
    EnterInstructionLock;
    try
      ResultVariable := Frame.Chunk.Locals.ResultVariable;
      if Assigned(ResultVariable) then begin
        AResult := TTopazXVariable(ResultVariable).Value;
        if Assigned(AResult) and Assigned(Obj) then
          Obj.AddChild(TTopazXManagedObject(AResult));
      end;
    finally
      LeaveInstructionLock;
    end;
  end;

begin
  PreviousReadHandler := TopazConsoleReadCharHandler;
  PreviousWriteHandler := TopazConsoleWriteHandler;
  PreviousErrorHandler := TopazConsoleErrorHandler;
  TopazConsoleReadCharHandler := FAsyncConsoleReadHandler;
  TopazConsoleWriteHandler := FAsyncConsoleWriteHandler;
  TopazConsoleErrorHandler := FAsyncConsoleErrorHandler;

  FuncOvld := TTopazXFunctionOverload(ATask.Future.Data.Data[0]);
  Args := ATask.Future.Data.Data[1];

  if Length(ATask.Future.Data.Data) > 2 then
    Obj := TTopazXObject(ATask.Future.Data.Data[High(ATask.Future.Data.Data)]);

  try
    if ATask.CancellationRequested then begin
      EnterInstructionLock;
      try
        InternalRaiseAsyncTaskCancelled;
      finally
        LeaveInstructionLock;
      end;
    end;
    case ATask.Future.Data.Kind of
      fdkInbuilt:
        InvokeInbuilt;
      fdkNormal:
        InvokeNormal;
    end;

  finally
    try
      TopazConsoleReadCharHandler := PreviousReadHandler;
      TopazConsoleWriteHandler := PreviousWriteHandler;
      TopazConsoleErrorHandler := PreviousErrorHandler;
      InternalCleanupAsyncFunction(ATask);
    finally
      RemoveInstructionLockState(Self);
    end;
  end;
end;

procedure TTopazXVirtualMachine.InternalCleanupAsyncFunction(
  const ATask: TTopazAsyncTask);
var
  Args: PTopazXObjectArray;
  Obj: TTopazXObject;
  I: SizeInt;
begin
  EnterInstructionLock;
  try
  Args := ATask.Future.Data.Data[1];
  Obj := TTopazXObject(ATask.Future.Data.Data[High(ATask.Future.Data.Data)]);
  try
    try
      if Assigned(Args) then begin
        try
          for I := Low(Args^) to High(Args^) do
            if Assigned(Args^[I]) then
              Obj.RemoveChild(Args^[I]);
        finally
          Dispose(Args);
        end;
      end;
    finally
      if Assigned(Obj) then
        FGC.RemoveRoot(Obj);
      if ATask.Future.Data.Kind = fdkNormal then
        FGC.RemoveRoot(TTopazXStackFrame(ATask.Future.Data.Data[2]));
    end;
  finally
    InterLockedDecrement64(FAsyncCallCount);
  end;
  finally
    LeaveInstructionLock;
  end;
end;

{$ifdef TOPAZ_PROF}var PF1, PF2, PF3, PGC: Int64; PQ: Int64;{$endif}

function TTopazXVirtualMachine.InternalCallOverload(
  var AState: TTopazXVirtualMachineRunState;
  AOverload: TTopazXFunctionOverload; AArgs: TTopazXObjectArray;
  AWaitForResult: Boolean; AStoreAsArgument: Boolean): TTopazXObject;
var
  CArgs: PTopazXObjectArray = nil;
  CalledFrame: TTopazXStackFrame = nil;
  Prototype: PTopazFunctionPrototype;

  function SubmitAsyncTask(APriority: TTopazAsyncTaskPriority;
    AFutureData: TTopazAsyncFutureData; out ATask: TTopazAsyncTask): Boolean;
  begin
    InterLockedIncrement64(FAsyncCallCount);
    try
      Result := FAsyncPool.RunAsync(@InternalInvokeAsyncFunction, APriority,
        AFutureData, ATask, @InternalCleanupAsyncFunction);
    except
      InterLockedDecrement64(FAsyncCallCount);
      raise;
    end;
    if not Result then
      InterLockedDecrement64(FAsyncCallCount);
  end;

  procedure ExecuteCalledFunction;
  const
    LOCK_BATCH = 32;
    CHECKPOINT_INTERVAL = 256;
  var
    CheckpointTicks: SizeInt;
    StackFrameDepth: SizeInt;
    PendingObject: TTopazXObject;
    Opcode: TTopazXVirtualInstruction;
    OldPosition, BatchCount: SizeInt;
    LockHeld, Executed: Boolean;

    procedure ReleaseBatchLock;
    begin
      if LockHeld then begin
        LockHeld := False;
        LeaveInstructionLock;
      end;
    end;

    procedure SyncInstructionLock;
    begin
      if not LockHeld then begin
        EnterInstructionLock;
        LockHeld := True;
      end;
      BatchCount := 0;
    end;

    procedure Checkpoint;
    begin
      ReleaseBatchLock;
      if Assigned(AState.AsyncTask) and
        AState.AsyncTask.CancellationRequested then
        InternalRaiseAsyncTaskCancelled;

      CheckExecutionControl;

      if KeyboardInterrupted then begin
        CancelKeyboardInterrupt;
        InternalRaiseTopazException(AState, recKeyboardInterrupt, []);
      end;

      CheckGarbageCollection;
      SyncInstructionLock;
    end;

  begin
    CheckpointTicks := 0;
    StackFrameDepth := AState.CurentStackFrame - 1;
    AState.Position := 0;
    Executed := False;
    LockHeld := False;
    SyncInstructionLock;
    try
      while (AState.CurentStackFrame > StackFrameDepth) and
        (AState.Position < Length(AState.Code)) and
        not AState.PendingException do begin
        if BatchCount >= LOCK_BATCH then begin
          ReleaseBatchLock;
          SyncInstructionLock;
        end;

        if AState.Code[AState.Position].HasBreakpoint then begin
          ReleaseBatchLock;
          EnterInstructionLock;
          try
            if Assigned(FOnBreakpoint) then
              FOnBreakpoint(@AState)
            else
              Topaz.JIT.DebugBreak;
          finally
            LeaveInstructionLock;
          end;
          SyncInstructionLock;
        end;

        OldPosition := AState.Position;
        Opcode := AState.Code[OldPosition].Instruction;
        try
          case Opcode of
            viJump:
              AState.Position := AState.Code[OldPosition].Source.Immediate - 1;
            viJumpF:
              if not AState.Registers.C then
                AState.Position := AState.Code[OldPosition].Source.Immediate - 1;
            viJumpT:
              if AState.Registers.C then
                AState.Position := AState.Code[OldPosition].Source.Immediate - 1;
          else
            InstructionMethods[Opcode](AState);
          end;
        except
          on E: Exception do begin
            if not HandleRuntimeException(AState, E) then
              raise;
            if AState.CurentStackFrame > StackFrameDepth then
              AState.ControlTransferred := False;
          end;
        end;
        Executed := True;

        if AState.PendingException then begin
          PendingObject := AState.PendingExceptionObject;
          ClearPendingException(AState);
          if DispatchException(AState, PendingObject) then begin
            if AState.CurentStackFrame <= StackFrameDepth then
              break;
            AState.ControlTransferred := False;
          end else begin
            SetPendingException(AState, PendingObject);
            break;
          end;
        end;

        if AState.CurentStackFrame <= StackFrameDepth then
          break;

        Inc(AState.Position);
        Inc(BatchCount);

        if (Opcode in [viCall, viMapCall]) or
           ((Opcode in [viJump, viJumpF, viJumpT, viJumpNil]) and
            (AState.Position <= OldPosition)) then begin
          Inc(CheckpointTicks);
          if (CheckpointTicks >= CHECKPOINT_INTERVAL) or FGC.CollectionDue then begin
            CheckpointTicks := 0;
            Checkpoint;
          end;
        end;
      end;
    finally
      ReleaseBatchLock;
    end;

    if Executed then
      CheckGarbageCollection;

    if (AState.CurentStackFrame > StackFrameDepth) and
      not AState.PendingException and not AState.ControlTransferred then
      InternalRaiseTopazException(AState, recInvalidOperation, []);
  end;

  procedure AdjustArgsTypes;
  var
    I: SizeInt;
    Obj: TTopazXObject = nil;
    Offset: Byte = 0;
  begin
    if fpfMethod in Prototype^.Flags then
      Offset := 1;

    for I := Low(AArgs) + Offset to Min(High(AArgs) - IfThen((fpfMappedArgs in Prototype^.Flags) and (AArgs[High(AArgs)].Typ.NameHash = TopazBasicHashMapArgsINTERNAL), 1), High(Prototype^.Params.Properties) + Offset) do begin
      if (AArgs[I].ObjectKind = okReference) or
        (AArgs[I].Typ.WithoutAlias =
          TTopazXType(Prototype^.Params.Properties[I - Offset].XType).WithoutAlias) then
        continue;

      if TTopazXType(Prototype^.Params.Properties[I - Offset].XType).IsAuto and
         (AArgs[I].Typ.WithoutAlias.Kind = okInstance) then
        continue;

      if TTopazXType(Prototype^.Params.Properties[I - Offset].XType).IsAuto and
         (AArgs[I].Typ.WithoutAlias.Kind in [okEvent, okFunctionOverloads]) then
        continue;

      if (TTopazXType(Prototype^.Params.Properties[I - Offset].XType).WithoutAlias.Kind in [okEvent, okFunctionOverloads]) and
         (AArgs[I].Typ.WithoutAlias.Kind in [okEvent, okFunctionOverloads]) then
        continue;

      if (TTopazXType(Prototype^.Params.Properties[I - Offset].XType).WithoutAlias.Kind = okMap) and
         (AArgs[I].Typ.WithoutAlias.Kind = okMap) and
         (not TTopazXTypeMap(AArgs[I].Typ.WithoutAlias).IsUntyped or
          TTopazXTypeMap(TTopazXType(Prototype^.Params.Properties[I - Offset].XType).WithoutAlias).IsUntyped) then
        continue;

      if not AArgs[I].PerformCast(TTopazXType(Prototype^.Params.Properties[I - Offset].XType), Obj) then
        InternalRaiseTopazException(AState, recIncompatibileTypes, [AArgs[I].Typ.Name, TTopazXType(Prototype^.Params.Properties[I - Offset].XType).Name]);

      Obj.Collector := FGC;
      AArgs[I] := Obj;
    end;
  end;

  procedure AddDefaultArgs;
  var
    I, Len: SizeInt;
  begin
    Len := Length(AArgs);
    if fpfMethod in Prototype^.Flags then
      Dec(Len);
    if Len >= Length(Prototype^.Params.Properties) then
      exit;
    for I := Len to High(Prototype^.Params.Properties) do
      if not Assigned(Prototype^.Params.Properties[I].DefaultValue) then
        exit;

    for I := Len to High(Prototype^.Params.Properties) do
      Insert(Prototype^.Params.Properties[I].DefaultValue, AArgs, Length(AArgs));
  end;

  procedure CheckArity;
  var
    Needed, Provided: SizeInt;
    FuncLabel: String;
  begin
    if Prototype^.Flags * [fpfVariadic, fpfMappedArgs, fpfKernel, fpfGenerator] <> [] then
      exit;
    if AOverload is TTopazXFunctionInbuiltOverload then begin
      if not TTopazXFunctionInbuiltOverload(AOverload).StrictArity then
        exit;
      FuncLabel := '"' + TTopazXFunctionInbuiltOverload(AOverload).Name + '"';
    end else if AOverload is TTopazXFunctionDefaultOverload then
      FuncLabel := 'this function'
    else
      exit;
    Provided := Length(AArgs);
    if fpfMethod in Prototype^.Flags then
      Dec(Provided);
    Needed := Length(Prototype^.Params.Properties);
    while (Needed > 0) and Assigned(Prototype^.Params.Properties[Needed - 1].DefaultValue) do
      Dec(Needed);
    if Provided < Needed then
      InternalRaiseTopazException(AState, recMissingArguments,
        [FuncLabel, IntToStr(Needed), IntToStr(Provided)]);
  end;

  procedure ApplyHook;
  var
    ArgumentList: TTopazXObject;
    HookArgs: TTopazXObjectArray;
    Replacement: TTopazXFunctionOverload;
    First, I: SizeInt;
  begin
    First := Ord(fpfMethod in AOverload.FPrototype.Flags);
    if Length(AArgs) < First then
      exit;
    ArgumentList := TTopazXObject.New(Self, TTopazXType(GetType(
      Hash('CORE.REFLECTION'), Hash('REFLECTIONATTRIBUTES'))));
    ArgumentList.Collector := FGC;
    for I := First to High(AArgs) do
      TTopazXTypeArrayData(ArgumentList.TypData).Add(AArgs[I]);
    if First = 1 then
      HookArgs := [AArgs[0], ArgumentList]
    else
      HookArgs := [ArgumentList];
    Replacement := TTopazXFunctionOverloads(AOverload.FHook.FData).Get(HookArgs);
    if not Assigned(Replacement) then begin
      InternalRaiseTopazException(AState, recInvalidFunctionCall, []);
      exit;
    end;
    AOverload := Replacement;
    AArgs := HookArgs;
  end;

  procedure DoCreateCArgs(AOwner: TTopazXObject);
  var
    I: SizeInt;
  begin
    New(CArgs);
    CArgs^ := Copy(AArgs, 0, Length(AArgs));
    for I := Low(CArgs^) to High(CArgs^) do
      AOwner.AddChild(CArgs^[I]);
  end;

  procedure DoFreeCArgs;
  begin
    if Assigned(CArgs) then
      Dispose(CArgs);
  end;

  procedure DoCallInbuiltFunc;
  var
    Fn: TTopazXFunctionInbuiltOverload absolute AOverload;
    Obj: TTopazXObject = nil;
    Task: TTopazAsyncTask = nil;
    Typ: TTopazXType = nil;
    PreviousRunState: PTopazXVirtualMachineRunState;
    PreviousOverload: TTopazXFunctionInbuiltOverload;
  begin
    // Keep the event object concrete; its handler list cannot be auto-copied.
    if (Fn.CodePtr <> @CreateExternalCallback) and
       (Fn.CodePtr <> @CreateExternalCallbackType) then
      AdjustArgsTypes;

    if fpfAsync in Prototype^.Flags then begin
      if Assigned(Prototype^.ReturnXType) then begin
        AddTaskType('',  TTopazXType(Prototype^.ReturnXType).NameHash, AState.CurrentModule);
        Typ := InternalGetXType(AState, Hash('TASK(' + TTopazXType(Prototype^.ReturnXType).Name + ')'));
      end else
        Typ := FGlobalTypes[TopazInbuiltBasicHashes[okTask]];

      Obj := TTopazXObject.Create(Typ);
      Obj.Collector := FGC;
      FGC.AddRoot(Obj);
      DoCreateCArgs(Obj);

      AState.Registers.AddChild(Obj);
      try
        try
          if not SubmitAsyncTask(
            atpLow, TTopazAsyncFutureData.Create(fdkInbuilt,
              [Fn, CArgs, nil, Obj]), Task) then
            InternalRaiseTopazException(AState, recInvalidOperation, []);
        except
          FGC.RemoveRoot(Obj);
          DoFreeCArgs;
          raise;
        end;
        Obj.FData := Task;
        InternalSetXObject(AState, AState.Code[AState.Position].Destination,
          AState.Code[AState.Position].Modes[msDestination], Obj);
        InternalStoreXObjectAsArgument(AState,
          AStoreAsArgument and AState.Code[AState.Position].StoredAsArgument, Obj);
        Result := Obj;
      finally
        AState.Registers.RemoveChild(Obj);
      end;
      exit;
    end else begin
      PreviousRunState := TopazInbuiltRunState;
      PreviousOverload := TopazInbuiltOverload;
      TopazInbuiltRunState := @AState;
      TopazInbuiltOverload := Fn;
      try
        try
          if not Assigned(Fn.CodePtr) or not Fn.CodePtr(Self, AArgs, Obj) then
            InternalRaiseTopazException(AState, recFunctionCallInside, [Fn.Name]);
        except
          on E: EArgumentException do
            raise ETopazRuntimeError.Create(recFunctionCall,
              [Fn.Name, E.ClassName, E.Message]);
          on E: ERangeError do
            raise ETopazRuntimeError.Create(recFunctionCall,
              [Fn.Name, E.ClassName, E.Message]);
          on E: EConvertError do
            raise ETopazRuntimeError.Create(recFunctionCall,
              [Fn.Name, E.ClassName, E.Message]);
          on E: EDivByZero do
            raise ETopazRuntimeError.Create(recFunctionCall,
              [Fn.Name, E.ClassName, E.Message]);
          on E: EInvalidOperation do
            raise ETopazRuntimeError.Create(recFunctionCall,
              [Fn.Name, E.ClassName, E.Message]);
          on E: EAccessViolation do
            raise ETopazRuntimeError.Create(recFunctionCall,
              [Fn.Name, E.ClassName, TopazMessage(tmTheArgumentsWereMissingOrInvalid)]);
        end;
      finally
        TopazInbuiltOverload := PreviousOverload;
        TopazInbuiltRunState := PreviousRunState;
      end;

      if AState.PendingException or AState.ControlTransferred then
        exit;
      if Assigned(Prototype^.ReturnXType) then
        Obj.Collector := FGC
      else
        exit;
    end;

    InternalSetXObject(AState, AState.Code[AState.Position].Destination, AState.Code[AState.Position].Modes[msDestination], Obj);
    InternalStoreXObjectAsArgument(AState,
      AStoreAsArgument and AState.Code[AState.Position].StoredAsArgument, Obj);
    Result := Obj;
  end;

  procedure DoCallGPUKernel;
  var
    Kernel: TTopazGPUKernel;
    KernelResult: TTopazXObject;
    ReturnType, ValueType, ElementType: TTopazXType;
    ReturnArrayType: TTopazXTypeArray;
    ArrayData: TTopazXTypeArrayData;
    InputOffsets: array of SizeUInt;
    InputPayloadOffsets: array of SizeUInt;
    InputData, OutputData: Pointer;
    InputSize, OutputSize, Width, Alignment, HeaderSize, InputBaseSize,
    OutputLengthOffset, PayloadSize, AlignedOffset, ArrayLength,
    ExpectedArrayLength: SizeUInt;
    I, J: SizeInt;
    ThreadX, ThreadY, ThreadZ: Byte;
    ReturnIsArray, HasArrayArgument: Boolean;
    PreviousEnd: SizeUInt;

    function ScalarWidth(AType: TTopazXType): SizeUInt;
    begin
      case AType.WithoutAlias.CurrentKind of
        okByte, okShortInt, okWord, okSmallInt, okLongWord, okLongInt,
        okSingle, okBoolean:
          Result := SizeOf(LongWord);
        okQWord, okInt64, okDouble:
          Result := SizeOf(QWord);
        else
          raise EArgumentException.Create(
            TopazMessage(tmGPUKernelsSupportOnlyIntegerBooleanAnd));
      end;
    end;

    function GPUFixedArrayLength(AType: TTopazXType): SizeUInt;
    begin
      Result := 0;
      case TopazUpperCase(AType.Name) of
        'INTEGER2', 'SINGLE2', 'DOUBLE2': Result := 2;
        'INTEGER3', 'SINGLE3', 'DOUBLE3': Result := 3;
        'INTEGER4', 'SINGLE4', 'DOUBLE4': Result := 4;
        'INTEGER2X2', 'SINGLE2X2', 'DOUBLE2X2': Result := 4;
        'INTEGER3X3', 'SINGLE3X3', 'DOUBLE3X3': Result := 9;
        'INTEGER4X4', 'SINGLE4X4', 'DOUBLE4X4': Result := 16;
      end;
    end;

    procedure WriteInputValue(ADestination: Pointer; AValue: TTopazXObject);
    var
      Source: Pointer;
      SourceType: TTopazXType;
      SourceKind: TTopazObjectKind;
      MustFree: Boolean;
    begin
      SourceType := AValue.Typ.WithoutAlias;
      SourceKind := SourceType.CurrentKind;
      Source := SourceType.GetExternalPointer(AValue, MustFree);
      try
        case SourceKind of
          okByte: PLongWord(ADestination)^ := PByte(Source)^;
          okShortInt: PLongInt(ADestination)^ := PShortInt(Source)^;
          okWord: PLongWord(ADestination)^ := PWord(Source)^;
          okSmallInt: PLongInt(ADestination)^ := PSmallInt(Source)^;
          okLongWord, okLongInt, okSingle:
            Move(Source^, ADestination^, SizeOf(LongWord));
          okQWord, okInt64, okDouble:
            Move(Source^, ADestination^, SizeOf(QWord));
          okBoolean:
            PLongWord(ADestination)^ := Ord(PBoolean(Source)^);
          else
            raise EArgumentException.Create(
              TopazMessage(tmGPUKernelsSupportOnlyIntegerBooleanAnd));
        end;
      finally
        if MustFree then
          FreeMem(Source);
      end;
    end;

    procedure ReadOutputValue(ASource: Pointer; AValue: TTopazXObject);
    var
      DestinationType: TTopazXType;
      DestinationKind: TTopazObjectKind;
      SignedValue: LongInt;
      UnsignedValue: LongWord;
    begin
      DestinationType := AValue.Typ.WithoutAlias;
      DestinationKind := DestinationType.CurrentKind;
      case DestinationKind of
        okByte: begin
          UnsignedValue := PLongWord(ASource)^;
          PByte(AValue.FData)^ := Byte(UnsignedValue);
        end;
        okShortInt: begin
          SignedValue := PLongInt(ASource)^;
          PShortInt(AValue.FData)^ := ShortInt(SignedValue);
        end;
        okWord: begin
          UnsignedValue := PLongWord(ASource)^;
          PWord(AValue.FData)^ := Word(UnsignedValue);
        end;
        okSmallInt: begin
          SignedValue := PLongInt(ASource)^;
          PSmallInt(AValue.FData)^ := SmallInt(SignedValue);
        end;
        okLongWord, okLongInt, okSingle:
          Move(ASource^, AValue.FData^, SizeOf(LongWord));
        okQWord, okInt64, okDouble:
          Move(ASource^, AValue.FData^, SizeOf(QWord));
        okBoolean:
          PBoolean(AValue.FData)^ := PLongWord(ASource)^ <> 0;
        else
          raise EArgumentException.Create(
            TopazMessage(tmGPUKernelsSupportOnlyIntegerBooleanAnd));
      end;
    end;

    procedure SetKernelVariable(AIndex: SizeInt; AType: TTopazXType;
      ASize: SizeUInt);
    begin
      case AType.WithoutAlias.CurrentKind of
        okByte: Kernel.Arguments[AIndex].Kind := gvTinyNatural;
        okShortInt: Kernel.Arguments[AIndex].Kind := gvTinyInteger;
        okWord: Kernel.Arguments[AIndex].Kind := gvSmallNatural;
        okSmallInt: Kernel.Arguments[AIndex].Kind := gvSmallInteger;
        okLongWord: Kernel.Arguments[AIndex].Kind := gvNatural;
        okLongInt: Kernel.Arguments[AIndex].Kind := gvInteger;
        okQWord: Kernel.Arguments[AIndex].Kind := gvLongNatural;
        okInt64: Kernel.Arguments[AIndex].Kind := gvLongInteger;
        okSingle: Kernel.Arguments[AIndex].Kind := gvSingle;
        okDouble: Kernel.Arguments[AIndex].Kind := gvDouble;
        okBoolean: Kernel.Arguments[AIndex].Kind := gvNatural;
        else
          raise ETopazRuntimeError.Create(recKernel,
            [TopazMessage(tmGPUKernelArgumentsMustBeNumericScalars)]);
      end;
      Kernel.Arguments[AIndex].Rows := 1;
      Kernel.Arguments[AIndex].Cols := 1;
      if ASize > High(UInt32) then
        raise ETopazRuntimeError.Create(recKernel,
          [TopazMessage(tmGPUKernelArrayIsTooLarge)]);
      Kernel.Arguments[AIndex].Size := UInt32(ASize);
    end;

  begin
    if not (AOverload is TTopazXFunctionDefaultOverload) then
      InternalRaiseTopazException(AState, recInvalidFunctionCall, []);
    if Length(AArgs) <> Length(Prototype^.Params.Properties) then
      InternalRaiseTopazException(AState, recInvalidFunctionCall, []);
    if not Assigned(Prototype^.ReturnXType) then
      raise ETopazRuntimeError.Create(recKernel,
        [TopazMessage(tmGPUKernelsMustReturnAScalarOr)]);
    if AOverload.InternalCode = '' then
      raise ETopazRuntimeError.Create(recKernel,
        [TopazMessage(tmGPUKernelSourceIsUnavailable)]);

    AdjustArgsTypes;
    if SizeUInt(Length(AArgs)) >
       High(SizeUInt) div (2 * SizeOf(LongWord)) then
      raise ETopazRuntimeError.Create(recKernel,
        [TopazMessage(tmGPUKernelArgumentHeaderIsTooLarge)]);
    HeaderSize := SizeUInt(Length(AArgs)) * 2 * SizeOf(LongWord);
    if HeaderSize > High(SizeUInt) - SizeOf(LongWord) then
      raise ETopazRuntimeError.Create(recKernel,
        [TopazMessage(tmGPUKernelInputBufferIsTooLarge)]);
    OutputLengthOffset := HeaderSize;
    InputBaseSize := HeaderSize + SizeOf(LongWord);
    InputSize := InputBaseSize;
    PayloadSize := 0;
    HasArrayArgument := False;
    SetLength(InputOffsets, Length(AArgs));
    SetLength(InputPayloadOffsets, Length(AArgs));
    for I := 0 to High(AArgs) do begin
      InputOffsets[I] := SizeUInt(I) * 2 * SizeOf(LongWord);
      ValueType := AArgs[I].Typ.WithoutAlias;
      if ValueType.CurrentKind = okArray then begin
        ArrayData := TTopazXTypeArrayData(AArgs[I].TypData);
        ExpectedArrayLength := GPUFixedArrayLength(ValueType);
        if (ExpectedArrayLength > 0) and
           (SizeUInt(ArrayData.Size) <> ExpectedArrayLength) then
          raise ETopazRuntimeError.Create(recKernel,
            [TopazMessage(tmCoreGPUVectorAndMatrixValuesMust)]);
        ElementType := TTopazXTypeArray(ValueType).ArrayType.WithoutAlias;
        Width := ScalarWidth(ElementType);
        Alignment := Width;
        if InputBaseSize > High(SizeUInt) - PayloadSize then
          raise ETopazRuntimeError.Create(recKernel,
            [TopazMessage(tmGPUKernelInputArraysExceedTheMaximum)]);
        AlignedOffset := InputBaseSize + PayloadSize;
        if AlignedOffset > High(SizeUInt) - (Alignment - 1) then
          raise ETopazRuntimeError.Create(recKernel,
            [TopazMessage(tmGPUKernelInputBufferIsTooLarge)]);
        AlignedOffset := (AlignedOffset + Alignment - 1) and
          not (Alignment - 1);
        InputPayloadOffsets[I] := AlignedOffset;
        PayloadSize := AlignedOffset - InputBaseSize;
        if (InputPayloadOffsets[I] > High(LongWord)) or
           (SizeUInt(ArrayData.Size) > High(LongWord)) then
          raise ETopazRuntimeError.Create(recKernel,
            [TopazMessage(tmGPUKernelArrayMetadataExceedsTheMaximum)]);
        if (SizeUInt(ArrayData.Size) > High(SizeUInt) div Width) or
           (PayloadSize > High(SizeUInt) -
             SizeUInt(ArrayData.Size) * Width) then
          raise ETopazRuntimeError.Create(recKernel,
            [TopazMessage(tmGPUKernelInputArraysExceedTheMaximum)]);
        Inc(PayloadSize, SizeUInt(ArrayData.Size) * Width);
        HasArrayArgument := True;
      end else begin
        Width := ScalarWidth(ValueType);
        InputPayloadOffsets[I] := 0;
      end;
    end;
    if InputBaseSize > High(SizeUInt) - PayloadSize then
      raise ETopazRuntimeError.Create(recKernel,
        [TopazMessage(tmGPUKernelInputBufferIsTooLarge)]);
    if InputBaseSize + PayloadSize > High(LongWord) then
      raise ETopazRuntimeError.Create(recKernel,
        [TopazMessage(tmGPUKernelInputBufferExceedsTheSupported)]);
    InputSize := InputBaseSize + PayloadSize;
    ReturnType := TTopazXType(Prototype^.ReturnXType).WithoutAlias;
    ReturnIsArray := ReturnType.CurrentKind = okArray;
    ArrayLength := 0;
    if ReturnIsArray then begin
      ReturnArrayType := TTopazXTypeArray(ReturnType);
      ElementType := ReturnArrayType.ArrayType.WithoutAlias;
      Width := ScalarWidth(ElementType);
      ArrayLength := GPUFixedArrayLength(ReturnType);
      if ArrayLength = 0 then begin
        for I := 0 to High(AArgs) do
          if AArgs[I].Typ.WithoutAlias.CurrentKind = okArray then begin
            ArrayLength := TTopazXTypeArrayData(AArgs[I].TypData).Size;
            HasArrayArgument := True;
            Break;
          end;
        if not HasArrayArgument then
          raise ETopazRuntimeError.Create(recKernel,
            [TopazMessage(tmGPUKernelsReturningDynamicArraysRequireAn)]);
      end;
      if ArrayLength > High(SizeUInt) div Width then
        raise ETopazRuntimeError.Create(recKernel,
          [TopazMessage(tmGPUKernelOutputArrayExceedsTheMaximum)]);
      OutputSize := ArrayLength * Width;
      if OutputSize > High(LongWord) then
        raise ETopazRuntimeError.Create(recKernel,
          [TopazMessage(tmGPUKernelOutputArrayExceedsTheSupported)]);
    end else
      OutputSize := ScalarWidth(ReturnType);
    Kernel := TTopazGPUKernel.Create;
    InputData := nil;
    OutputData := nil;
    try
      SetLength(Kernel.Arguments, Length(AArgs));
      for I := 0 to High(AArgs) do begin
        ValueType := AArgs[I].Typ.WithoutAlias;
        if ValueType.CurrentKind = okArray then begin
          ArrayData := TTopazXTypeArrayData(AArgs[I].TypData);
          ElementType := TTopazXTypeArray(ValueType).ArrayType.WithoutAlias;
          SetKernelVariable(I, ElementType, ArrayData.Size);
        end else
          SetKernelVariable(I, ValueType, 1);
      end;
      InputData := TakeKernelBuffer(KernelInputCache, InputSize);
      FillChar(InputData^, InputBaseSize, 0);
      PreviousEnd := InputBaseSize;
      if OutputSize > 0 then begin
        OutputData := TakeKernelBuffer(KernelOutputCache, OutputSize);
        FillChar(OutputData^, OutputSize, 0);
      end else
        OutputData := nil;
      Kernel.SourceCode := AOverload.InternalCode;
      ThreadX := Prototype^.KernelThreadsX;
      ThreadY := Prototype^.KernelThreadsY;
      ThreadZ := Prototype^.KernelThreadsZ;
      if ThreadX = 0 then ThreadX := 1;
      if ThreadY = 0 then ThreadY := 1;
      if ThreadZ = 0 then ThreadZ := 1;
      Kernel.NumThreads := TTopazGPUNumThreads.Create(ThreadX, ThreadY,
        ThreadZ);
      Kernel.WorkItemCount := 1;
      if ReturnIsArray and Prototype^.KernelUsesGlobalThreadIndex then begin
        if ArrayLength > High(UInt32) then
          raise ETopazRuntimeError.Create(recKernel,
            [TopazMessage(tmGPUKernelOutputArrayIsTooLarge)]);
        Kernel.WorkItemCount := UInt32(ArrayLength);
      end;
      if ReturnIsArray then
        PLongWord(PByte(InputData) + OutputLengthOffset)^ :=
          LongWord(ArrayLength)
      else
        PLongWord(PByte(InputData) + OutputLengthOffset)^ := 1;
      for I := 0 to High(AArgs) do begin
        ValueType := AArgs[I].Typ.WithoutAlias;
        if ValueType.CurrentKind = okArray then begin
          ArrayData := TTopazXTypeArrayData(AArgs[I].TypData);
          ElementType := TTopazXTypeArray(ValueType).ArrayType.WithoutAlias;
          PLongWord(PByte(InputData) + InputOffsets[I])^ :=
            LongWord(InputPayloadOffsets[I]);
          PLongWord(PByte(InputData) + InputOffsets[I] +
            SizeOf(LongWord))^ := LongWord(ArrayData.Size);
          Width := ScalarWidth(ElementType);
          if InputPayloadOffsets[I] > PreviousEnd then
            FillChar((PByte(InputData) + PreviousEnd)^,
              InputPayloadOffsets[I] - PreviousEnd, 0);
          PreviousEnd := InputPayloadOffsets[I] + SizeUInt(ArrayData.Size) * Width;
          if not ArrayData.TryCopyTo(PByte(InputData) + InputPayloadOffsets[I],
             ElementType.CurrentKind) then begin
            FillChar((PByte(InputData) + InputPayloadOffsets[I])^,
              SizeUInt(ArrayData.Size) * Width, 0);
            for J := 0 to ArrayData.Size - 1 do
              WriteInputValue(PByte(InputData) + InputPayloadOffsets[I] +
                SizeUInt(J) * Width, ArrayData[J]);
          end;
        end else
          WriteInputValue(PByte(InputData) + InputOffsets[I], AArgs[I]);
      end;
      if Kernel.WorkItemCount > 0 then
        RunKernel(Kernel, InputData, OutputData, InputSize, OutputSize);
      KernelResult := TTopazXObject.Create(
        TTopazXType(Prototype^.ReturnXType));
      try
        if ReturnIsArray then begin
          ArrayData := TTopazXTypeArrayData(KernelResult.TypData);
          if not ArrayData.TryLoadFrom(PByte(OutputData), ArrayLength) then begin
            ArrayData.Resize(ArrayLength);
            Width := ScalarWidth(ReturnArrayType.ArrayType);
            for J := 0 to ArrayLength - 1 do
              ReadOutputValue(PByte(OutputData) + SizeUInt(J) * Width,
                ArrayData[J]);
          end;
        end else
          ReadOutputValue(OutputData, KernelResult);
        KernelResult.Collector := FGC;
        FGC.AddRoot(KernelResult);
        try
          InternalSetXObject(AState,
            AState.Code[AState.Position].Destination,
            AState.Code[AState.Position].Modes[msDestination], KernelResult);
          InternalStoreXObjectAsArgument(AState,
            AStoreAsArgument and
            AState.Code[AState.Position].StoredAsArgument, KernelResult);
          Result := KernelResult;
        finally
          FGC.RemoveRoot(KernelResult);
        end;
      except
        KernelResult.Free;
        raise;
      end;
    finally
      Kernel.Free;
      GiveKernelBuffer(KernelOutputCache, OutputData);
      GiveKernelBuffer(KernelInputCache, InputData);
    end;
  end;

  procedure DoCallExternalFunc;
  var
    I, J: SizeInt;
    Fn: TTopazXFunctionExternalOverload absolute AOverload;
    ExtInfo: TTopazExternalFunctionInfo;
    CallRes: TTopazExternalFunctionCallResult;
    FreeVal: Boolean;
    Obj: TTopazXObject;
    ArgType: TTopazXType;
    RecordType: TTopazXTypeRecord;
    HFAElementSize, HFAElementCount: Byte;
    Offset, ChunkSize, IntegerReturnIndex, FloatReturnIndex: SizeInt;
    FloatMask: Byte;
    ReturnRegisters: array[0..3] of SizeInt;
    CallbackContexts: array of TTopazXExternalCallbackContext;
    InvokedCallbackContext: TTopazXExternalCallbackContext;
    CallbackError: UnicodeString;
    InstructionLockDepth: SizeInt;
    NativeErrorCode: Integer;
    NativeErrorClass, NativeErrorMessage: UnicodeString;
    RefRoots, PinRoots: TTopazXCollectableObject;
    CallbackIndex: SizeInt;
    RefVariables: array of TTopazXVariable;
    RefVariable: TTopazXVariable;
  begin
    ExtInfo.Address := Fn.ExtHandle;
    FillChar(ExtInfo.Returns, SizeOf(ExtInfo.Returns), 0);

    if not Assigned(ExtInfo.Address) then
      InternalRaiseTopazException(AState, recFunctionCallInside, [Fn.FuncName]);

    ExtInfo.CallingConvention := TTopazExternalCallingConvention(Fn.CallingConvention);
    ExtInfo.VariadicStart := Length(Prototype^.Params.Properties);

    if Assigned(Prototype^.ReturnXType) and
       (TTopazXType(Prototype^.ReturnXType).WithoutAlias is TTopazXTypeRecord) then begin
      RecordType := TTopazXTypeRecord(
        TTopazXType(Prototype^.ReturnXType).WithoutAlias);
      HFAElementSize := 0;
      HFAElementCount := 0;
      RecordType.GetHFAInfo(HFAElementSize, HFAElementCount);
      {$if defined(CPUX86_64) and defined(Windows)}
      if not (RecordType.TypeSize in [1, 2, 4, 8]) then begin
        InternalRaiseTopazException(AState, recInvalidOperation, []);
        exit;
      end;
      {$elseif defined(CPUX86_64)}
      if RecordType.TypeSize > 16 then begin
        InternalRaiseTopazException(AState, recInvalidOperation, []);
        exit;
      end;
      {$elseif defined(CPUAARCH64)}
      if (RecordType.TypeSize > 16) and (HFAElementCount = 0) then begin
        InternalRaiseTopazException(AState, recInvalidOperation, []);
        exit;
      end;
      {$else}
      if RecordType.TypeSize > SizeOf(Pointer) then begin
        InternalRaiseTopazException(AState, recInvalidOperation, []);
        exit;
      end;
      {$endif}
    end;

    SetLength(ExtInfo.Parameters, Length(AArgs));
    SetLength(CallbackContexts, Length(AArgs));
    AdjustArgsTypes;

    RefRoots := nil;
    PinRoots := nil;
    try
    for I := Low(AArgs) to High(AArgs) do
      with ExtInfo.Parameters[I] do begin
        Flags := 0;
        if AArgs[I].Typ.Kind = okReference then begin
          RefVariable := TTopazXVariable(AArgs[I].FData);
          ArgType := RefVariable.Typ.WithoutAlias;
          if not (ArgType.Kind in [okByte..okBoolean, okRecord, okUnion]) then
            InternalRaiseTopazException(AState, recFunctionCall,
              [Fn.FuncName, 'UnsupportedReferenceType',
               TopazMessage(tmExternalRefParametersRequireANumericBoolean)]);
          if not Assigned(RefRoots) then begin
            RefRoots := TTopazXCollectableObject.Create;
            RefRoots.Collector := FGC;
            FGC.AddRoot(RefRoots);
            SetLength(RefVariables, Length(AArgs));
          end;
          J := 0;
          while (J < I) and (RefVariables[J] <> RefVariable) do
            Inc(J);
          if (J = I) and not (ArgType.Kind in [okRecord, okUnion]) then begin
            Obj := RefVariable.Value.Clone;
            Obj.IsLiteral := False;
            RefRoots.AddChild(Obj);
            RefVariable.Value := Obj;
          end;
          RefVariables[I] := RefVariable;
        end else
          ArgType := AArgs[I].Typ.WithoutAlias;
        Size := ArgType.TypeSize;
        Kind := ArgType.Kind;
        RecordFloatMask := 0;
        RecordHFAElementSize := 0;
        RecordHFAElementCount := 0;
        if ArgType is TTopazXTypeRecord then begin
          RecordFloatMask := TTopazXTypeRecord(ArgType).ExternalFloatMask;
          TTopazXTypeRecord(ArgType).GetHFAInfo(
            RecordHFAElementSize, RecordHFAElementCount);
        end;

        if AArgs[I].Typ.Kind = okReference then begin
          Flags := Flags or tefpByRef;
          Value := RefVariable.Value.Data;
        end else begin
          Value := AArgs[I].Typ.GetExternalPointer(AArgs[I], FreeVal);
          if FreeVal then
            Flags := Flags or tefpFree;
        end;
        if (Kind = okPointer) and Assigned(Value) and
           FindCallback(Value, CallbackIndex) then begin
          CallbackContexts[I] := FCallbackContexts[CallbackIndex];
          if Assigned(CallbackContexts[I].FHolder) then begin
            if not Assigned(PinRoots) then begin
              PinRoots := TTopazXCollectableObject.Create;
              PinRoots.Collector := FGC;
              FGC.AddRoot(PinRoots);
            end;
            PinRoots.AddChild(CallbackContexts[I].FHolder);
          end;
        end;
      end;

    for I := 0 to High(CallbackContexts) do
      if Assigned(CallbackContexts[I]) then
        CallbackContexts[I].ClearError;
    InvokedCallbackContext := nil;
    if AOverload is TTopazXFunctionCallbackPointerOverload then begin
      InvokedCallbackContext :=
        TTopazXFunctionCallbackPointerOverload(AOverload).Callback;
      InvokedCallbackContext.ClearError;
    end;

    InstructionLockDepth := SuspendInstructionLock;
    Topaz.JIT.ResetNativeRuntimeError;
    try
      CallRes := CallExternalFunction(ExtInfo);
    finally
      ResumeInstructionLock(InstructionLockDepth);
    end;
    finally
      if Assigned(RefRoots) then
        FGC.RemoveRoot(RefRoots);
      if Assigned(PinRoots) then
        FGC.RemoveRoot(PinRoots);
    end;

    NativeErrorCode := Topaz.JIT.ConsumeNativeRuntimeError;
    if not CallRes.Success then
      InternalRaiseTopazException(AState, recFunctionCall,
        [Fn.FuncName, IntToStr(CallRes.ExceptionCode), CallRes.ExceptionDetails]);

    case NativeErrorCode of
      TOPAZ_NATIVE_ERROR_DIVIDE_BY_ZERO: begin
        NativeErrorClass := 'EDivByZero';
        NativeErrorMessage := TopazMessage(tmDivisionByZero2);
      end;
      TOPAZ_NATIVE_ERROR_RANGE: begin
        NativeErrorClass := 'ERangeError';
        NativeErrorMessage := TopazMessage(tmSignedIntegerResultIsOutOfRange);
      end;
      TOPAZ_NATIVE_ERROR_STACK_OVERFLOW: begin
        NativeErrorClass := 'EStackOverflow';
        NativeErrorMessage := TopazMessage(tmNativeRecursionIsTooDeep);
      end;
      TOPAZ_NATIVE_ERROR_INTERRUPTED: begin
        NativeErrorClass := 'EInterrupt';
        NativeErrorMessage := TopazMessage(tmExecutionWasInterrupted);
      end;
      TOPAZ_NATIVE_ERROR_INVALID_OPERATION: begin
        NativeErrorClass := 'EInvalidOperation';
        NativeErrorMessage := TopazMessage(tmInvalidScalarOperation);
      end;
      else begin
        NativeErrorClass := '';
        NativeErrorMessage := '';
      end;
    end;
    if NativeErrorCode <> 0 then
      InternalRaiseTopazException(AState, recFunctionCall,
        [Fn.FuncName, NativeErrorClass, NativeErrorMessage]);

    for I := 0 to High(CallbackContexts) do
      if Assigned(CallbackContexts[I]) then begin
        CallbackError := CallbackContexts[I].GetError;
        if CallbackError <> '' then
          InternalRaiseTopazException(AState, recFunctionCall,
            [Fn.FuncName, '0', CallbackError]);
      end;
    if Assigned(InvokedCallbackContext) then begin
      CallbackError := InvokedCallbackContext.GetError;
      if CallbackError <> '' then
        InternalRaiseTopazException(AState, recFunctionCall,
          [Fn.FuncName, '0', CallbackError]);
    end;

    if not Assigned(Prototype^.ReturnXType) then
      exit;

    Obj := TTopazXObject.Create(TTopazXType(Prototype^.ReturnXType).WithoutAlias);

    case TTopazXType(Prototype^.ReturnXType).WithoutAlias.Kind of
      okPointer:
        Obj.FData := Pointer(ExtInfo.Returns[0]);
      okSingle:
        Move(ExtInfo.Returns[1], Obj.FData^, SizeOf(Single));
      okDouble:
        Double(Obj.FData^) := Double(ExtInfo.Returns[1]);
      okCurrency:
        Currency(Obj.FData^) := Double(ExtInfo.Returns[1]);
      okRecord, okUnion:
        begin
          RecordType := TTopazXTypeRecord(Obj.Typ.WithoutAlias);
          FloatMask := RecordType.ExternalFloatMask;
          Offset := 0;
          IntegerReturnIndex := 0;
          FloatReturnIndex := 0;
          ReturnRegisters[0] := 1;
          ReturnRegisters[1] := 3;
          ReturnRegisters[2] := 4;
          ReturnRegisters[3] := 5;

          {$if defined(CPUX86_64) and defined(Windows)}
          Move(ExtInfo.Returns[0], Obj.FData^, RecordType.TypeSize);
          {$elseif defined(CPUX86_64)}
          while Offset < RecordType.TypeSize do begin
            ChunkSize := Min(SizeOf(PtrUInt), RecordType.TypeSize - Offset);
            if (FloatMask and (1 shl (Offset div SizeOf(PtrUInt)))) <> 0 then begin
              Move(ExtInfo.Returns[ReturnRegisters[FloatReturnIndex]],
                (PByte(Obj.FData) + Offset)^, ChunkSize);
              Inc(FloatReturnIndex);
            end else begin
              Move(ExtInfo.Returns[IntegerReturnIndex * 2],
                (PByte(Obj.FData) + Offset)^, ChunkSize);
              Inc(IntegerReturnIndex);
            end;
            Inc(Offset, ChunkSize);
          end;
          {$elseif defined(CPUAARCH64)}
          if RecordType.GetHFAInfo(HFAElementSize, HFAElementCount) then begin
            for I := 0 to HFAElementCount - 1 do begin
              Move(ExtInfo.Returns[ReturnRegisters[I]],
                (PByte(Obj.FData) + I * HFAElementSize)^, HFAElementSize);
            end;
          end else begin
            while Offset < RecordType.TypeSize do begin
              ChunkSize := Min(SizeOf(PtrUInt), RecordType.TypeSize - Offset);
              Move(ExtInfo.Returns[IntegerReturnIndex * 2],
                (PByte(Obj.FData) + Offset)^, ChunkSize);
              Inc(IntegerReturnIndex);
              Inc(Offset, ChunkSize);
            end;
          end;
          {$else}
          Move(ExtInfo.Returns[0], Obj.FData^, RecordType.TypeSize);
          {$endif}
        end;
      okRange:
        ;
      else case Obj.Typ.TypeSize of
        1: UInt8(Obj.FData^) := {%H-}UInt8(ExtInfo.Returns[0]);
        2: UInt16(Obj.FData^) := {%H-}UInt16(ExtInfo.Returns[0]);
        4: UInt32(Obj.FData^) := {%H-}UInt32(ExtInfo.Returns[0]);
        8: UInt64(Obj.FData^) := {%H-}UInt64(ExtInfo.Returns[0]);
      end;
    end;

    FGC.AddRoot(Obj);
    try
      InternalSetXObject(AState, AState.Code[AState.Position].Destination, AState.Code[AState.Position].Modes[msDestination], Obj);
      InternalStoreXObjectAsArgument(AState,
        AStoreAsArgument and AState.Code[AState.Position].StoredAsArgument, Obj);
      Result := Obj;
    finally
      FGC.RemoveRoot(Obj);
    end;
  end;

  procedure DoCallNormalFunc;
  var
    I, J: SizeInt;
    Fn: TTopazXFunctionDefaultOverload absolute AOverload;
    Vrbl: TTopazXAnyVariable;
    NewFrame: TTopazXStackFrame = nil;
    Chunk: TTopazXChunk;
    Typ: TTopazXType;
    Obj: TTopazXObject;
    GeneratorObject: TTopazXObject = nil;
    GeneratorState: TTopazXGeneratorState = nil;
    GeneratorData: TTopazXTypeGeneratorData;
    HasMapArgs: Boolean = False;
    Task: TTopazAsyncTask;
    SelfSpacing: Byte = 0;
    ParamType: TTopazXType;
    ParameterValue: TTopazXObject;
    HasArgument: Boolean;
    {$ifdef TOPAZ_PROF}PQ0, PQ2, PQ3: Int64;{$endif}
    Reused: Boolean;

    function TakePooledFrame: TTopazXStackFrame;
    var
      K, Offset, Receiver: SizeInt;
      Locals: TTopazXChunkLocals;
      Candidate: TTopazXAnyVariable;
      Valid: Boolean;
    begin
      Result := AState.FramePool.Take(Pointer(Fn.RuntimeCode));
      if not Assigned(Result) then
        exit;

      Locals := Result.Chunk.Locals;
      Offset := Ord(Assigned(Prototype^.ReturnXType));
      Valid := Locals.LSize = Offset + Length(AArgs);
      if Valid and (Offset = 1) then begin
        Candidate := Locals.L[0].Variable;
        Valid := Assigned(Candidate) and (Candidate is TTopazXVariable) and
          (TTopazXVariable(Candidate).FTyp = TTopazXType(Prototype^.ReturnXType));
      end;
      Receiver := Ord(fpfMethod in Prototype^.Flags);
      if Valid and (Receiver = 1) then begin
        Candidate := Locals.L[Offset].Variable;
        Valid := Assigned(Candidate) and (Candidate.ClassType = TTopazXConstant) and
          (TTopazXVariable(Candidate).FTyp = AArgs[0].FTyp);
      end;
      K := Receiver;
      while Valid and (K < Length(AArgs)) do begin
        Candidate := Locals.L[Offset + K].Variable;
        Valid := Assigned(Candidate) and (Candidate is TTopazXVariable) and
          ((TTopazXVariable(Candidate).FTyp = AArgs[K].FTyp) or
           ((Candidate.ClassType = TTopazXVariable) and
            (AArgs[K].FTyp = FBasicTypes[okUnicodeString]) and
            (TTopazXVariable(Candidate).FTyp =
              TTopazXType(Prototype^.Params.Properties[K - Receiver].XType)) and
            (TTopazXVariable(Candidate).FTyp.WithoutAlias.CurrentKind =
              okUnicodeString)));
        Inc(K);
      end;
      if not Valid then
        Result := nil;
    end;

    procedure BindReusedLocals;
    var
      K, Offset, Receiver: SizeInt;
      Locals: TTopazXChunkLocals;
    begin
      Locals := NewFrame.Chunk.Locals;
      Offset := 0;
      if Assigned(Prototype^.ReturnXType) then begin
        TTopazXVariable(Locals.L[0].Variable).ResetToDefault;
        Offset := 1;
      end;
      Receiver := Ord(fpfMethod in Prototype^.Flags);
      if Receiver = 1 then
        TTopazXVariable(Locals.L[Offset].Variable).RebindValue(AArgs[0]);
      for K := Receiver to High(AArgs) do
        if (AArgs[K].Typ.WithoutAlias is TTopazXTypeRecord) or
           (TTopazXVariable(Locals.L[Offset + K].Variable).FTyp <> AArgs[K].FTyp) then
          TTopazXVariable(Locals.L[Offset + K].Variable).Assign(AArgs[K])
        else
          TTopazXVariable(Locals.L[Offset + K].Variable).RebindValue(AArgs[K]);
    end;

  begin
    Reused := False;
    {$ifdef TOPAZ_PROF}QueryPerformanceCounter(PQ0);{$endif}
    if Prototype^.Flags * [fpfGenerator, fpfAsync] <> [] then
      AState.ActiveStackFrame.PinChain;
    if fpfGenerator in Prototype^.Flags then begin
      if Assigned(Fn.ClosureFrame) then
        NewFrame := TTopazXStackFrame.Create(Self, Fn.ClosureFrame)
      else
        NewFrame := TTopazXStackFrame.Create(Self, AState.ActiveStackFrame);
      NewFrame.Collector := FGC;
      if Assigned(Fn.ClosureFrame) then
        NewFrame.AddChild(Fn.ClosureFrame)
      else
        NewFrame.AddChild(AState.ActiveStackFrame);
      Chunk := NewFrame.Chunk;
      with Chunk do begin
        State := csInitial;
        SourcePos := AState.ActiveStackFrame.Chunk.SourcePos;
        RuntimeCode := Fn.RuntimeCode;
        CallerCode := AState.Code[AState.Position];
        CallerCode.StoredAsArgument := CallerCode.StoredAsArgument and AStoreAsArgument;
        RegistersOffset := 0;
      end;
    end else if fpfAsync in Prototype^.Flags then begin
      NewFrame := TTopazXStackFrame.Create(Self, Fn.ClosureFrame);
      FGC.AddRoot(NewFrame);
      if Assigned(Fn.ClosureFrame) then
        NewFrame.AddChild(Fn.ClosureFrame);
      Chunk := NewFrame.Chunk;
      with Chunk do begin
        State := csRunning;
        SourcePos := AState.ActiveStackFrame.Chunk.SourcePos;
        RuntimeCode := Fn.RuntimeCode;
        CallerCode := AState.Code[AState.Position];
        CallerCode.StoredAsArgument := CallerCode.StoredAsArgument and AStoreAsArgument;
        //RegistersOffset := 0; // todo?
      end;
    end else begin
      Chunk := AState.ActiveStackFrame.Chunk;
      Chunk.RuntimePos := AState.Position;

      NewFrame := nil;
      if FFastCalls and Assigned(AState.FramePool) and
         Fn.IsPoolableCall(Length(AArgs)) then
        NewFrame := TakePooledFrame;
      Reused := Assigned(NewFrame);
      if Reused then begin
        if Assigned(Fn.ClosureFrame) then
          NewFrame.Rebind(Fn.ClosureFrame)
        else
          NewFrame.Rebind(AState.ActiveStackFrame);
      end else begin
        if Assigned(Fn.ClosureFrame) then
          NewFrame := TTopazXStackFrame.Create(Self, Fn.ClosureFrame)
        else
          NewFrame := TTopazXStackFrame.Create(Self, AState.ActiveStackFrame);
        NewFrame.Collector := FGC;
        if Assigned(Fn.ClosureFrame) then
          NewFrame.AddChild(Fn.ClosureFrame);
      end;
      AState.StackFrames.Add(NewFrame);
      with NewFrame.Chunk do begin
        State := csRunning;
        SourcePos := Chunk.SourcePos;
        RuntimeCode := Fn.RuntimeCode;
        CallerCode := AState.Code[AState.Position];
        CallerCode.StoredAsArgument := CallerCode.StoredAsArgument and AStoreAsArgument;
        RegistersOffset := (AState.StackFrames.Count - 1) * TOPAZ_SCOPE_REGISTERS;
      end;

      AState.Code := Fn.RuntimeCode;
      AState.Position := -1;

      Inc(AState.CurentStackFrame);
      Chunk := AState.ActiveStackFrame.Chunk;
    end;
    {$ifdef TOPAZ_PROF}QueryPerformanceCounter(PQ); Inc(PF1, PQ - PQ0);{$endif}
    if Fn.ModuleID <> 0 then
      NewFrame.ModuleID := Fn.ModuleID
    else
      NewFrame.ModuleID := AState.CurrentModule;
    NewFrame.IsFunction := True;
    NewFrame.IsClosure := Assigned(Fn.ClosureFrame);
    CalledFrame := NewFrame;

    if Reused then
      BindReusedLocals
    else begin
    // RESULT must stay at index 0 of the locals
    if Assigned(Prototype^.ReturnXType) and
      not (fpfGenerator in Prototype^.Flags) then begin
      Vrbl := TTopazXVariable.Create('RESULT', TTopazXType(Prototype^.ReturnXType));
      Chunk.Locals.AddLocal(TTopazXChunkLocal.Create(Vrbl, False));
    end;

    if fpfMethod in Prototype^.Flags then begin
      Vrbl := TTopazXConstant.Create('SELF', AArgs[0].Typ, AArgs[0]);
      Chunk.Locals.AddLocal(TTopazXChunkLocal.Create(Vrbl, False));
      SelfSpacing := 1;
    end;

    if fpfVariadic in Prototype^.Flags then begin
      Typ := TTopazXType(GetType(AState.CurrentModule, TopazBasicHashVarArgs));
      Obj := TTopazXObject.Create(Typ);
      Vrbl := TTopazXConstant.Create('VARARGS', Typ, Obj);
      Chunk.Locals.AddLocal(TTopazXChunkLocal.Create(Vrbl, False));
    end;

    {$ifdef TOPAZ_PROF}QueryPerformanceCounter(PQ2); Inc(PF2, PQ2 - PQ);{$endif}
    J := Length(AArgs) - Length(Prototype^.Params.Properties);
    if Length(Prototype^.Params.Properties) < Length(AArgs) - SelfSpacing then begin
      if fpfMappedArgs in Prototype^.Flags then begin
        HasMapArgs := AArgs[High(AArgs)].Typ.NameHash = TopazBasicHashMapArgsINTERNAL;
        if (fpfMappedArgs in Prototype^.Flags) and HasMapArgs then
          J -= 1;
      end;

      if (fpfVariadic in Prototype^.Flags) and (J - SelfSpacing >= Length(Prototype^.Params.Properties)) then
        TTopazXTypeArray(Typ).SetObjectItems(Obj, Copy(AArgs, SelfSpacing + Length(Prototype^.Params.Properties), J));
    end;

    if fpfMappedArgs in Prototype^.Flags then begin
      if HasMapArgs then begin
        Vrbl := TTopazXConstant.Create('MAPARGS', AArgs[High(AArgs)].Typ, AArgs[High(AArgs)]);
        Chunk.Locals.AddLocal(TTopazXChunkLocal.Create(Vrbl, False));
      end else begin
        Typ := TTopazXType(GetType(AState.CurrentModule, TopazBasicHashMapArgsINTERNAL));
        Obj := TTopazXObject.Create(Typ);
        Vrbl := TTopazXConstant.Create('MAPARGS', Typ, Obj);
        Chunk.Locals.AddLocal(TTopazXChunkLocal.Create(Vrbl, False));
      end;
    end;

    for I := 0 to Length(Prototype^.Params.Properties) - 1 do begin
      HasArgument := I + SelfSpacing < Length(AArgs);
      ParameterValue := nil;
      ParamType := TTopazXType(Prototype^.Params.Properties[I].XType);
      if HasArgument then
        ParameterValue := AArgs[I + SelfSpacing];
      if ParamType.IsAuto and Assigned(ParameterValue) then
        ParamType := ParameterValue.Typ;

      case Prototype^.Params.Properties[I].RefType of
        prfDefault: begin
          if Assigned(ParameterValue) then
            Vrbl := TTopazXVariable.Create(
              Prototype^.Params.Names[I], ParamType, ParameterValue)
          else
            Vrbl := TTopazXVariable.Create(
              Prototype^.Params.Names[I], ParamType,
              TTopazXObject(Prototype^.Params.Properties[I].DefaultValue));
          Chunk.Locals.AddLocal(TTopazXChunkLocal.Create(Vrbl, False));
        end;
        prfConst: begin
          if Assigned(ParameterValue) then
            Vrbl := TTopazXConstant.Create(
              Prototype^.Params.Names[I], ParamType, ParameterValue)
          else
            Vrbl := TTopazXConstant.Create(
              Prototype^.Params.Names[I], ParamType,
              TTopazXObject(Prototype^.Params.Properties[I].DefaultValue));
          Chunk.Locals.AddLocal(TTopazXChunkLocal.Create(Vrbl, False));
          if not Assigned(ParameterValue) then
            TTopazXConstant(Vrbl).FInitialized := False;
        end;
        prfRef: begin // todo: if async, only global vars could be referenced (noe refs for async are invalid)
          Chunk.Locals.AddLocal(TTopazXChunkLocal.Create(TTopazXVariable(AArgs[I + SelfSpacing].Data), True));
          TTopazXVariable(AArgs[I + SelfSpacing].Data).Assign(AArgs[I + SelfSpacing]);
        end;
      end;
    end;

    if FFastCalls and Fn.IsPoolableCall(Length(AArgs)) then begin
      NewFrame.PooledCode := Pointer(Fn.RuntimeCode);
      NewFrame.BaseLocals := Chunk.Locals.LSize;
    end;
    end;

    {$ifdef TOPAZ_PROF}QueryPerformanceCounter(PQ3); Inc(PF3, PQ3 - PQ2);{$endif}
    if fpfGenerator in Prototype^.Flags then begin
      GeneratorState := TTopazXGeneratorState.Create;
      GeneratorState.Collector := FGC;
      FGC.AddRoot(GeneratorState);
      GeneratorState.Initialize(
        AState.FileName,
        AState.SourceCode,
        Fn.RuntimeCode,
        AState.Emmiter,
        FGC,
        AState.CurrentModule,
        AState.StackFrames,
        NewFrame
      );
      {$if defined(CPUX86_64) or defined(CPUAARCH64)}
      PrepareNativeGenerator(GeneratorState, Fn, AArgs);
      {$endif}
      GeneratorObject := TTopazXObject.New(Self,
        FGlobalTypes[TopazInbuiltBasicHashes[okGenerator]]);
      GeneratorObject.Collector := FGC;
      GeneratorData := TTopazXTypeGeneratorData(GeneratorObject.TypData);
      GeneratorData.SetState(GeneratorState);

      Result := GeneratorObject;
      InternalSetXObject(AState, AState.Code[AState.Position].Destination,
        AState.Code[AState.Position].Modes[msDestination], GeneratorObject);
      InternalStoreXObjectAsArgument(AState,
        AStoreAsArgument and AState.Code[AState.Position].StoredAsArgument, GeneratorObject);
      FGC.RemoveRoot(GeneratorState);
    end else if fpfAsync in Prototype^.Flags then begin
      if Assigned(Prototype^.ReturnXType) then begin
        AddTaskType('',  TTopazXType(Prototype^.ReturnXType).NameHash, AState.CurrentModule);
        Typ := InternalGetXType(AState, Hash('TASK(' + TTopazXType(Prototype^.ReturnXType).Name + ')'));
      end else
        Typ := FGlobalTypes[TopazInbuiltBasicHashes[okTask]];

      Obj := TTopazXObject.Create(Typ);
      Obj.Collector := FGC;
      Result := Obj;
      FGC.AddRoot(Obj);
      DoCreateCArgs(Obj);

      AState.Registers.AddChild(Obj);
      try
        try
          if not SubmitAsyncTask(
            atpNormal,
            TTopazAsyncFutureData.Create(fdkNormal,
              [Fn, CArgs, NewFrame, Pointer(PtrUInt(AState.CurrentModule)), Obj]),
            Task) then
            InternalRaiseTopazException(AState, recInvalidOperation, []);
        except
          Result := nil;
          FGC.RemoveRoot(Obj);
          FGC.RemoveRoot(NewFrame);
          DoFreeCArgs;
          raise;
        end;
        Obj.FData := Task;
        InternalSetXObject(AState, AState.Code[AState.Position].Destination,
          AState.Code[AState.Position].Modes[msDestination], Obj);
        InternalStoreXObjectAsArgument(AState,
          AStoreAsArgument and AState.Code[AState.Position].StoredAsArgument, Obj);
      finally
        AState.Registers.RemoveChild(Obj);
      end;
    end else if AWaitForResult then begin
      FGC.AddRoot(CalledFrame);
      try
        ExecuteCalledFunction;
        if AState.PendingException or AState.ControlTransferred then
          exit;
        if Assigned(CalledFrame.Chunk.Locals.ResultVariable) then
          Result := TTopazXVariable(CalledFrame.Chunk.Locals.ResultVariable).Value;
      finally
        FGC.RemoveRoot(CalledFrame);
      end;
    end;
  end;
begin
  Result := nil;
  if not Assigned(AOverload) then
    InternalRaiseTopazException(AState, recInvalidFunctionCall, []);

  if Assigned(AOverload.FHook) and not AOverload.FHookBypass then begin
    ApplyHook;
    if AState.PendingException or AState.ControlTransferred then
      exit;
  end;

  Prototype := @AOverload.FPrototype;
  if (fpfMethod in Prototype^.Flags) and (Length(AArgs) = 0) then begin
    InternalRaiseTopazException(AState, recFunctionCall,
      ['this function', 'EArgumentException',
      TopazMessage(tmAComponentInstanceIsRequired)]);
    exit;
  end;
  AddDefaultArgs;
  CheckArity;
  if AState.PendingException or AState.ControlTransferred then
    exit;

  if fpfKernel in Prototype^.Flags then
    DoCallGPUKernel
  else if fpfInbuilt in Prototype^.Flags then
    DoCallInbuiltFunc
  else if [fpfExternal, fpfNative] * Prototype^.Flags <> [] then
    DoCallExternalFunc
  else
    DoCallNormalFunc;
end;

function TTopazXVirtualMachine.CallAccessor(AOverload: TTopazXFunctionOverload;
  AArgs: TTopazXObjectArray): TTopazXObject;
begin
  if not Assigned(TopazInbuiltRunState) then
    raise EInvalidOpException.Create(TopazMessage(tmReflectionRequiresAnActiveVMState));
  Result := InternalCallOverload(TopazInbuiltRunState^, AOverload, AArgs, True, False);
end;

function TTopazXVirtualMachine.TryCallCallback(
  AOverload: TTopazXFunctionOverload; AArgs: TTopazXObjectArray;
  out AResult: TTopazXObject): Boolean;
begin
  AResult := CallAccessor(AOverload, AArgs);
  Result := not (TopazInbuiltRunState^.PendingException or
    TopazInbuiltRunState^.ControlTransferred);
end;

procedure TTopazXVirtualMachine.CheckNativeExecution;
begin
  if not Assigned(TopazInbuiltRunState) then
    raise EInvalidOperation.Create(TopazMessage(tmNativeExecutionRequiresAnActiveVMState));

  if Assigned(TopazInbuiltRunState^.AsyncTask) and
    TopazInbuiltRunState^.AsyncTask.CancellationRequested then
    InternalRaiseAsyncTaskCancelled;

  CheckExecutionControl;
  if KeyboardInterrupted then begin
    CancelKeyboardInterrupt;
    InternalRaiseTopazException(TopazInbuiltRunState^, recKeyboardInterrupt, []);
  end;
  CheckGarbageCollection;
end;

function TTopazXVirtualMachine.NativeExecutionActive: Boolean;
begin
  Result := Assigned(TopazInbuiltRunState) and
    not (TopazInbuiltRunState^.PendingException or
      TopazInbuiltRunState^.ControlTransferred);
end;

function TTopazXVirtualMachine.InitializeAttribute(AObject,
  ATemplate: TTopazXObject): Boolean;
var
  I: SizeInt;
  Source, Dest: TTopazXTypeAttributeData;
  Initializer: TTopazXAttributeInitializer;
  Setter: TTopazXFunctionOverload;
begin
  if not Assigned(TopazInbuiltRunState) then
    raise EInvalidOpException.Create(
        TopazMessage(tmAttributeInitializationRequiresAnActiveVMState));
  Source := TTopazXTypeAttributeData(ATemplate.TypData);
  Dest := TTopazXTypeAttributeData(AObject.TypData);
  for I := Low(Source.Initializers) to High(Source.Initializers) do begin
    Initializer := Source.Initializers[I];
    if Initializer.FieldIndex >= 0 then
      Dest.SetField(Initializer.FieldIndex, Initializer.Value)
    else begin
      Setter := TTopazXTypeAttribute(AObject.TargetType).PropertySetter(
        Initializer.PropertyHash);
      if not Assigned(Setter) then
        raise EInvalidOpException.Create(
            TopazMessage(tmAttributePropertySetterIsUnavailable));
      InternalCallOverload(TopazInbuiltRunState^, Setter,
        [AObject, Initializer.Value], True, False);
      if TopazInbuiltRunState^.PendingException or
        TopazInbuiltRunState^.ControlTransferred then
        exit(False);
    end;
  end;
  Result := True;
end;

procedure TTopazXVirtualMachine.PerformNOP(
  var AState: TTopazXVirtualMachineRunState);
begin
  // no operation
end;

procedure TTopazXVirtualMachine.PerformPOS(
  var AState: TTopazXVirtualMachineRunState);
begin
  AState.ActiveStackFrame.Chunk.SourcePos :=
    TTopazSourcePosition.Create(
      AState.SourceCode,
      AState.FileName,
      0,
      AState.Code[AState.Position].Source.First,
      AState.Code[AState.Position].Source.Second
    );
end;

procedure TTopazXVirtualMachine.PerformDOC(
  var AState: TTopazXVirtualMachineRunState);
var
  v: TTopazXAnyVariable;
  d: PTopazSourceString = nil;
begin
  v := InternalGetVarConst(AState, AState.Code[AState.Position].Destination);
  d := {%H-}Pointer(AState.Code[AState.Position].Source.Immediate);

  if Assigned(d) then
    v.DocComment := Copy(d^, 1, Length(d^));
end;

procedure TTopazXVirtualMachine.PerformSTORE(
  var AState: TTopazXVirtualMachineRunState);
var
  Obj: TTopazXObject;
  Kind: TTopazObjectKind;
  Bits: QWord;
begin
  Obj := TTopazXObject(AState.Code[AState.Position].Source.Immediate);
  if (FOptimizationLevel >= tlO1) and
     not AState.Code[AState.Position].StoredAsArgument and
     (AState.Position + 1 < Length(AState.Code)) and
     (AState.Code[AState.Position + 1].Instruction in [viAdd, viSub, viMul, viMod, viDiv,
       viFDiv, viLt, viGt, viEq, viLEq, viGEq, viNEq]) and
     Assigned(Obj) and Assigned(Obj.TargetType) and Assigned(Obj.Data) and
     (Obj.ObjectKind <> okProperty) then begin
    Kind := Obj.TargetType.CurrentKind;
    if Kind in [okLongInt, okDouble] then begin
      Bits := 0;
      Move(Obj.Data^, Bits, TopazRegisterValueSize(Kind));
      AState.Registers.SetUnboxedInteger(
        AState.ActiveStackFrame.Chunk.RegistersOffset +
        AState.Code[AState.Position].Destination, Kind, Bits);
      exit;
    end;
  end;
  AState.Registers[AState.ActiveStackFrame.Chunk.RegistersOffset + AState.Code[AState.Position].Destination] := Obj;
  InternalStoreXObjectAsArgument(AState, AState.Code[AState.Position].StoredAsArgument, Obj);
end;

procedure TTopazXVirtualMachine.PerformMOV(
  var AState: TTopazXVirtualMachineRunState);
var
  Obj: TTopazXObject;
  UnboxedKind: TTopazObjectKind;
  UnboxedValue: QWord;
begin
  if (AState.Code[AState.Position].Modes[msFirstSource] = rmRegister) and
     (AState.Code[AState.Position].Modes[msDestination] in [rmReference, rmLocal]) and
     not AState.Code[AState.Position].StoredAsArgument and
     AState.Registers.TryGetUnboxedInteger(
       AState.ActiveStackFrame.Chunk.RegistersOffset +
       AState.Code[AState.Position].Source.First, UnboxedKind, UnboxedValue) and
     TryStoreUnboxedToVariable(AState,
       AState.Code[AState.Position].Destination,
       AState.Code[AState.Position].Modes[msDestination], UnboxedKind,
       UnboxedValue) then
    exit;

  if (FOptimizationLevel >= tlO1) and
     (AState.Code[AState.Position].Modes[msFirstSource] = rmRegister) and
     (AState.Code[AState.Position].Modes[msDestination] = rmRegister) and
     not AState.Code[AState.Position].StoredAsArgument and
     AState.Registers.TryGetUnboxedInteger(
       AState.ActiveStackFrame.Chunk.RegistersOffset +
       AState.Code[AState.Position].Source.First, UnboxedKind, UnboxedValue) then begin
    AState.Registers.SetUnboxedInteger(
      AState.ActiveStackFrame.Chunk.RegistersOffset +
      AState.Code[AState.Position].Destination, UnboxedKind, UnboxedValue);
    exit;
  end;

  if (FOptimizationLevel >= tlO1) and
     (AState.Code[AState.Position].Modes[msFirstSource] in [rmRegister, rmLocal, rmReference]) and
     (AState.Code[AState.Position].Modes[msDestination] in [rmReference, rmLocal]) and
     not AState.Code[AState.Position].StoredAsArgument and
     TryReadFastOperand(AState, AState.Code[AState.Position].Source.First,
       AState.Code[AState.Position].Modes[msFirstSource], UnboxedKind, UnboxedValue) and
     (UnboxedKind in [okLongInt, okDouble]) and
     TryStoreUnboxedToVariable(AState, AState.Code[AState.Position].Destination,
       AState.Code[AState.Position].Modes[msDestination], UnboxedKind, UnboxedValue) then
    exit;

  if AState.PendingException or AState.ControlTransferred then
    exit;

  Obj := InternalGetXObject(AState, AState.Code[AState.Position].Source.First, AState.Code[AState.Position].Modes[msFirstSource]);

  if AState.PendingException or AState.ControlTransferred then
    exit;

  InternalSetXObject(AState, AState.Code[AState.Position].Destination, AState.Code[AState.Position].Modes[msDestination], Obj);
  InternalStoreXObjectAsArgument(AState, AState.Code[AState.Position].StoredAsArgument, Obj);
end;

procedure TTopazXVirtualMachine.PerformTEST(
  var AState: TTopazXVirtualMachineRunState);
var
  Obj, ObjC: TTopazXObject;
  Res: Boolean = False;
  RegisterIndex: UInt64;
begin
  if AState.Code[AState.Position].Modes[msFirstSource] = rmRegister then begin
    RegisterIndex := AState.ActiveStackFrame.Chunk.RegistersOffset +
      AState.Code[AState.Position].Source.First;
    if AState.Registers.TryGetUnboxedBoolean(RegisterIndex, Res) then begin
      AState.Registers.C := Res;
      exit;
    end;
  end;

  Obj := InternalGetXObject(AState, AState.Code[AState.Position].Source.First, AState.Code[AState.Position].Modes[msFirstSource]);
  if AState.PendingException or AState.ControlTransferred then
    exit;

  if Assigned(Obj) then
  case Obj.Typ.WithoutAlias.Kind of
    okInstance:
      ; ///
    okBoolean:
      Res := PBoolean(Obj.Data)^;
    okEvent:
      Res := Assigned(Obj.Data) and (TTopazXTypeEventList(Obj.Data).Count > 0);
    else if Obj.PerformCast(FGlobalTypes[TopazInbuiltBasicHashes[okBoolean]], ObjC) then begin
      Res := PBoolean(ObjC.Data)^;
      ObjC.Collector := FGC;
    end;
  end;

  AState.Registers.C := Res;
end;

procedure TTopazXVirtualMachine.PerformTESTNIL(
  var AState: TTopazXVirtualMachineRunState);
var
  Obj: TTopazXObject;
begin
  Obj := InternalGetXObject(AState, AState.Code[AState.Position].Source.First, AState.Code[AState.Position].Modes[msFirstSource]);
  if AState.PendingException or AState.ControlTransferred then
    exit;
  AState.Registers.C := Obj.IsNil;
end;

procedure TTopazXVirtualMachine.PerformTESTSHORTCIRCUIT(
  var AState: TTopazXVirtualMachineRunState);
var
  Obj: TTopazXObject;
  Value: Boolean;
  RegisterIndex: UInt64;
begin
  AState.Registers.C := False;
  if AState.Code[AState.Position].Modes[msFirstSource] = rmRegister then begin
    RegisterIndex := AState.ActiveStackFrame.Chunk.RegistersOffset +
      AState.Code[AState.Position].Source.First;
    if AState.Registers.TryGetUnboxedBoolean(RegisterIndex, Value) then begin
      AState.Registers.C := Value = (AState.Code[AState.Position].Metadata <> 0);
      if AState.Registers.C then
        InternalSetXObject(AState, AState.Code[AState.Position].Destination,
          AState.Code[AState.Position].Modes[msDestination],
          TTopazXObject(CreateObjectBoolean(Value)));
      exit;
    end;
  end;

  Obj := InternalGetXObject(AState, AState.Code[AState.Position].Source.First,
    AState.Code[AState.Position].Modes[msFirstSource]);
  if AState.PendingException or AState.ControlTransferred then
    exit;
  // Integer and/or remain bitwise and must evaluate both operands.
  if Obj.TargetType.CurrentKind <> okBoolean then
    exit;

  Value := PBoolean(Obj.Data)^;
  AState.Registers.C := Value = (AState.Code[AState.Position].Metadata <> 0);
  if AState.Registers.C then
    InternalSetXObject(AState, AState.Code[AState.Position].Destination,
      AState.Code[AState.Position].Modes[msDestination],
      TTopazXObject(CreateObjectBoolean(Value)));
end;

procedure TTopazXVirtualMachine.PerformVARCONST(
  var AState: TTopazXVirtualMachineRunState);
var
  v: TTopazXAnyVariable;
  PName: PTopazSourceString = nil;
  Name: TTopazSourceString = '';
  Typ: UInt32 = 0;
  Chunk: TTopazXChunk;
begin
  PName := {%H-}PTopazSourceString(AState.Code[AState.Position].Source.Immediate);
  Name := Copy(PName^, 1, Length(PName^));
  Chunk := AState.ActiveStackFrame.Chunk;

  Typ := AState.Code[AState.Position].Destination;

  if AState.Code[AState.Position].Instruction = viConst then
    v := TTopazXConstant.Create(Name, InternalGetXType(AState, Typ))
  else
    v := TTopazXVariable.Create(Name, InternalGetXType(AState, Typ));

  Chunk.Locals.DeclareLocal(TTopazXChunkLocal.Create(v, False));
end;

procedure TTopazXVirtualMachine.PerformAUTOVARCONST(
  var AState: TTopazXVirtualMachineRunState);
var
  v: TTopazXAnyVariable;
  Obj, Coll: TTopazXObject;
  Keep: Boolean = False;
  Back: Integer;
  PName: PTopazSourceString = nil;
  Name: TTopazSourceString = '';
  Typ: TTopazXType;
  Chunk: TTopazXChunk;
begin
  PName := {%H-}PTopazSourceString(AState.Code[AState.Position].Source.Immediate);
  Name := Copy(PName^, 1, Length(PName^));
  Chunk := AState.ActiveStackFrame.Chunk;

  Obj := InternalGetXObject(AState, AState.Code[AState.Position].Destination, AState.Code[AState.Position].Modes[msDestination]);
  if AState.PendingException or AState.ControlTransferred then
    exit;
  Typ := Obj.Typ;

  Coll := nil;
  if AState.Code[AState.Position].Metadata = 1 then begin
    for Back := 1 to 4 do
      if (AState.Position >= Back) and
        (AState.Code[AState.Position - Back].Instruction = viIteratorNext) then begin
        Coll := InternalGetXObject(AState,
          AState.Code[AState.Position - Back].Source.First,
          AState.Code[AState.Position - Back].Modes[msFirstSource]);
        if AState.PendingException or AState.ControlTransferred then
          exit;
        break;
      end;
    if Assigned(Coll) and (Coll.TargetType.WithoutAlias is TTopazXTypeArray) and
      (TTopazXTypeArray(Coll.TargetType.WithoutAlias).ArrayType.WithoutAlias.Kind = okAuto) then
      Keep := True;
  end;

  if Keep then
    Typ := TTopazXType(BasicTypeByKind(okAuto))
  else if Typ.Kind = okAttribute then
    Typ := TTopazXType(BasicTypeByKind(okAuto))
  else if Typ.WithoutAlias.Kind in TopazInternalObjectKinds then
    InternalRaiseTopazException(AState, recInvalidOperation, []);

  if Keep and (AState.Code[AState.Position].Instruction = viAutoVar) then begin
    v := TTopazXVariable.Create(Name, Typ);
    TTopazXVariable(v).Value := Obj;
  end else if AState.Code[AState.Position].Instruction = viAutoConst then
    v := TTopazXConstant.Create(Name, Typ, Obj)
  else
    v := TTopazXVariable.Create(Name, Typ, Obj);

  Chunk.Locals.DeclareLocal(TTopazXChunkLocal.Create(v, False));
end;

procedure TTopazXVirtualMachine.PerformOPU(
  var AState: TTopazXVirtualMachineRunState);
var
  Instruction: TTopazXVirtualCode;
  Op: TTopazSourceTokenKind = stkNone;
  Obj, ObjR: TTopazXObject;
  Ovld: TTopazXFunctionOverload;
  Args: TTopazXObjectArray;
  BuiltinResult: Boolean;
  IntegerKind, ResultKind: TTopazObjectKind;
  IntegerValue, ResultValue: QWord;
  OperatorProc: TTopazInbuiltOperatorProc;
  ResultPointer: Pointer;
  RegisterIndex: UInt64;
begin
  Instruction := AState.Code[AState.Position];
  Op := VIToTokenKind(Instruction.Instruction);

  if (FOptimizationLevel >= tlO1) and
     (Op in [stkPlus, stkMinus, stkNot]) and
     (Instruction.Modes[msDestination] = rmRegister) and
     not Instruction.StoredAsArgument and
     (Instruction.Modes[msFirstSource] = rmRegister) then begin
    RegisterIndex := AState.ActiveStackFrame.Chunk.RegistersOffset +
      Instruction.Source.First;
    if AState.Registers.TryGetInteger(RegisterIndex, IntegerKind, IntegerValue) then begin
      ResultKind := TopazInbuiltOperators.Results[Op, IntegerKind, okNone];
      if TopazIntegerKindSize(ResultKind) > 0 then begin
        ResultValue := 0;
        ResultPointer := @ResultValue;
        OperatorProc := TopazInbuiltOperators.Procs[Op, IntegerKind, okNone];
        if Assigned(OperatorProc) then begin
          OperatorProc([@IntegerValue], ResultPointer);
          RegisterIndex := AState.ActiveStackFrame.Chunk.RegistersOffset +
            Instruction.Destination;
          AState.Registers.SetUnboxedInteger(RegisterIndex, ResultKind,
            ResultValue);
          exit;
        end;
      end;
    end;
  end;

  ObjR := nil;
  Obj := InternalGetXObject(AState, Instruction.Source.First,
    Instruction.Modes[msFirstSource]);
  if AState.PendingException or AState.ControlTransferred then
    exit;

  Obj.PerformUnaryOperation(Op, ObjR);
  BuiltinResult := Assigned(ObjR);

  if not Assigned(ObjR) then begin
    Args := TTopazXObjectArray.Create(Obj);
    Ovld := Obj.TargetType.FindOperatorOverload(Op, Args);
    if Assigned(Ovld) then
      ObjR := InternalCallOverload(AState, Ovld, Args);
  end;

  if AState.PendingException or AState.ControlTransferred then
    exit;

  if not Assigned(ObjR) then
    InternalRaiseTopazException(AState, recInvalidUnary, [TTopazSourceString(Op), Obj.Typ.Name]);

  if not BuiltinResult then
    ObjR.Collector := FGC;
  InternalSetXObject(AState, Instruction.Destination,
    Instruction.Modes[msDestination], ObjR);
  InternalStoreXObjectAsArgument(AState, Instruction.StoredAsArgument, ObjR);
end;

function ComponentTypeOf(AObject: TTopazXObject): TTopazXTypeComponent;
var
  Typ: TTopazXType;
begin
  Result := nil;
  Typ := AObject.TargetType.WithoutAlias;
  if not (Typ is TTopazXTypeComponent) then Typ := AObject.Typ.WithoutAlias;
  if Typ is TTopazXTypeComponent then Result := TTopazXTypeComponent(Typ);
end;

function ComponentIdentity(AObject: TTopazXObject): Pointer;
var
  Component: TTopazXTypeComponent;
begin
  Result := AObject.Data;
  Component := ComponentTypeOf(AObject);
  if Assigned(AObject.Data) and ((Assigned(Component) and (Length(Component.Fields.Elements) > 0)) or
    (not Assigned(Component) and (AObject.Typ.WithoutAlias is TTopazXTypeAuto))) then
    Result := PTopazXObject(AObject.Data)[0];
end;

function IsComponentValue(AObject: TTopazXObject): Boolean;
var
  Typ: TTopazXType;
begin
  Typ := AObject.TargetType.WithoutAlias;
  if not (Typ is TTopazXTypeComponent) then
    Typ := AObject.Typ.WithoutAlias;
  Result := (Typ is TTopazXTypeComponent) or
    ((Typ is TTopazXTypeAuto) and Assigned(AObject.Data));
end;

procedure TTopazXVirtualMachine.PerformOPBIN(
  var AState: TTopazXVirtualMachineRunState);
var
  Instruction: TTopazXVirtualCode;
  Op: TTopazSourceTokenKind = stkNone;
  Obj1, Obj2, ObjR: TTopazXObject;
  Ovld: TTopazXFunctionOverload;
  Args: TTopazXObjectArray;
  BuiltinResult: Boolean;
  LKind, RKind, ResultKind: TTopazObjectKind;
  LInteger, RInteger, ResultInteger: QWord;
  LLongInt, RLongInt, ResultLongInt: LongInt;
  OperatorProc: TTopazInbuiltOperatorProc;
  ResultPointer: Pointer;
  DestinationRegister: UInt64;
  LIsInteger, RIsInteger: Boolean;
  LDouble, RDouble, ResultDouble: Double;
  ResultBits: QWord;

  function TryGetIntegerOperand(AID: UInt32;
    AMode: TTopazXVirtualInstructionMode; out AKind: TTopazObjectKind;
    out AValue: QWord;
    out AObject: TTopazXObject): Boolean;
  var
    RegisterIndex: UInt64;
  begin
    AObject := nil;
    if AMode = rmRegister then begin
      RegisterIndex := AState.ActiveStackFrame.Chunk.RegistersOffset + AID;
      Result := AState.Registers.TryGetInteger(RegisterIndex, AKind, AValue);
      exit;
    end;

    AObject := InternalGetXObject(AState, AID, AMode, False);
    if AState.PendingException or AState.ControlTransferred then
      exit(False);
    Result := TopazReadIntegerObject(AObject, AKind, AValue);
  end;

  function TryGetDoubleOperand(AID: UInt32;
    AMode: TTopazXVirtualInstructionMode; var AObject: TTopazXObject;
    out AValue: Double): Boolean;
  var
    RegisterIndex: UInt64;
    UnboxedKind: TTopazObjectKind;
    UnboxedValue: QWord;
    Source: TTopazXObject;
  begin
    Result := False;
    AValue := 0;
    if AMode = rmRegister then begin
      RegisterIndex := AState.ActiveStackFrame.Chunk.RegistersOffset + AID;
      if AState.Registers.TryGetUnboxedInteger(RegisterIndex, UnboxedKind,
        UnboxedValue) then begin
        if UnboxedKind <> okDouble then
          exit;
        Move(UnboxedValue, AValue, SizeOf(Double));
        exit(True);
      end;
      Source := AState.Registers[RegisterIndex];
    end else begin
      if not Assigned(AObject) then
        AObject := InternalGetXObject(AState, AID, AMode, False);
      if AState.PendingException or AState.ControlTransferred then
        exit;
      Source := AObject;
    end;

    if Assigned(Source) and Assigned(Source.TargetType) and
       Assigned(Source.Data) and (Source.TargetType.CurrentKind = okDouble) then begin
      AValue := PDouble(Source.Data)^;
      Result := True;
    end;
  end;

begin
  Instruction := AState.Code[AState.Position];
  Op := VIToTokenKind(Instruction.Instruction);
  Obj1 := nil;
  Obj2 := nil;

  if (FOptimizationLevel >= tlO1) and
     (Instruction.Modes[msDestination] = rmRegister) and
     not Instruction.StoredAsArgument then begin
    LIsInteger := TryGetIntegerOperand(Instruction.Source.First,
      Instruction.Modes[msFirstSource], LKind, LInteger, Obj1);
    if AState.PendingException or AState.ControlTransferred then
      exit;
    if LIsInteger then begin
      RIsInteger := TryGetIntegerOperand(Instruction.Source.Second,
        Instruction.Modes[msSecondSource], RKind, RInteger, Obj2);
      if AState.PendingException or AState.ControlTransferred then
        exit;
      if RIsInteger then begin
        ResultKind := TopazInbuiltOperators.Results[Op, LKind, RKind];
        if (ResultKind = okBoolean) and
           (Op in [stkEqual, stkNotEqual, stkDifference, stkLess,
             stkGreater, stkLessEqual, stkGreaterEqual]) then begin
          ResultInteger := 0;
          if (LKind = okLongInt) and (RKind = okLongInt) then begin
            LLongInt := LongInt(LInteger);
            RLongInt := LongInt(RInteger);
            case Op of
              stkEqual: ResultInteger := Ord(LLongInt = RLongInt);
              stkNotEqual, stkDifference:
                ResultInteger := Ord(LLongInt <> RLongInt);
              stkLess: ResultInteger := Ord(LLongInt < RLongInt);
              stkGreater: ResultInteger := Ord(LLongInt > RLongInt);
              stkLessEqual: ResultInteger := Ord(LLongInt <= RLongInt);
              stkGreaterEqual: ResultInteger := Ord(LLongInt >= RLongInt);
            end;
            DestinationRegister := AState.ActiveStackFrame.Chunk.RegistersOffset +
              Instruction.Destination;
            AState.Registers.SetUnboxedInteger(DestinationRegister, okBoolean,
              ResultInteger);
            exit;
          end;

          ResultPointer := @ResultInteger;
          OperatorProc := TopazInbuiltOperators.Procs[Op, LKind, RKind];
          if Assigned(OperatorProc) then begin
            OperatorProc([@LInteger, @RInteger,
              Pointer(PtrUInt(Op)), Pointer(PtrUInt(LKind)),
              Pointer(PtrUInt(RKind)), Pointer(PtrUInt(ResultKind))],
              ResultPointer);
            DestinationRegister := AState.ActiveStackFrame.Chunk.RegistersOffset +
              Instruction.Destination;
            AState.Registers.SetUnboxedInteger(DestinationRegister, okBoolean,
              ResultInteger);
            exit;
          end;
        end;

        if TopazIntegerKindSize(ResultKind) > 0 then begin
          if (LKind = okLongInt) and (RKind = okLongInt) and
             (ResultKind = okLongInt) and
             (Op in [stkPlus, stkMinus, stkAsterisk, stkMod]) then begin
            LLongInt := LongInt(LInteger);
            RLongInt := LongInt(RInteger);
            case Op of
              stkPlus: ResultLongInt := LLongInt + RLongInt;
              stkMinus: ResultLongInt := LLongInt - RLongInt;
              stkAsterisk: ResultLongInt := LLongInt * RLongInt;
              stkMod: ResultLongInt := LLongInt mod RLongInt;
            end;
            ResultInteger := 0;
            Move(ResultLongInt, ResultInteger, SizeOf(ResultLongInt));
            DestinationRegister := AState.ActiveStackFrame.Chunk.RegistersOffset +
              Instruction.Destination;
            AState.Registers.SetUnboxedInteger(DestinationRegister, ResultKind,
              ResultInteger);
            exit;
          end;

          ResultInteger := 0;
          ResultPointer := @ResultInteger;
          OperatorProc := TopazInbuiltOperators.Procs[Op, LKind, RKind];
          if Assigned(OperatorProc) then begin
            OperatorProc([@LInteger, @RInteger,
              Pointer(PtrUInt(Op)), Pointer(PtrUInt(LKind)),
              Pointer(PtrUInt(RKind)), Pointer(PtrUInt(ResultKind))],
              ResultPointer);
            DestinationRegister := AState.ActiveStackFrame.Chunk.RegistersOffset +
              Instruction.Destination;
            AState.Registers.SetUnboxedInteger(DestinationRegister, ResultKind,
              ResultInteger);
            exit;
          end;
        end;
      end;
    end;

    if not LIsInteger and
       (Op in [stkPlus, stkMinus, stkAsterisk, stkEqual, stkNotEqual,
         stkDifference, stkLess, stkGreater, stkLessEqual, stkGreaterEqual]) and
       TryGetDoubleOperand(Instruction.Source.First,
         Instruction.Modes[msFirstSource], Obj1, LDouble) and
       TryGetDoubleOperand(Instruction.Source.Second,
         Instruction.Modes[msSecondSource], Obj2, RDouble) then begin
      ResultKind := TopazInbuiltOperators.Results[Op, okDouble, okDouble];
      DestinationRegister := AState.ActiveStackFrame.Chunk.RegistersOffset +
        Instruction.Destination;
      if (ResultKind = okDouble) and (Op in [stkPlus, stkMinus, stkAsterisk]) then begin
        case Op of
          stkPlus: ResultDouble := LDouble + RDouble;
          stkMinus: ResultDouble := LDouble - RDouble;
        else
          ResultDouble := LDouble * RDouble;
        end;
        ResultBits := 0;
        Move(ResultDouble, ResultBits, SizeOf(Double));
        AState.Registers.SetUnboxedInteger(DestinationRegister, okDouble,
          ResultBits);
        exit;
      end;
      if (ResultKind = okBoolean) and
         not (Op in [stkPlus, stkMinus, stkAsterisk]) then begin
        case Op of
          stkEqual: ResultBits := Ord(LDouble = RDouble);
          stkNotEqual, stkDifference: ResultBits := Ord(LDouble <> RDouble);
          stkLess: ResultBits := Ord(LDouble < RDouble);
          stkGreater: ResultBits := Ord(LDouble > RDouble);
          stkLessEqual: ResultBits := Ord(LDouble <= RDouble);
        else
          ResultBits := Ord(LDouble >= RDouble);
        end;
        AState.Registers.SetUnboxedInteger(DestinationRegister, okBoolean,
          ResultBits);
        exit;
      end;
    end;
  end;

  ObjR := nil;
  Obj1 := nil;
  Obj2 := nil;
  Obj1 := InternalGetXObject(AState, Instruction.Source.First,
    Instruction.Modes[msFirstSource]);
  if AState.PendingException or AState.ControlTransferred then
    exit;
  Obj2 := InternalGetXObject(AState, Instruction.Source.Second,
    Instruction.Modes[msSecondSource]);
  if AState.PendingException or AState.ControlTransferred then
    exit;

  Obj1.PerformBinaryOperation(Obj2, Op, ObjR);
  BuiltinResult := Assigned(ObjR);

  if not Assigned(ObjR) then begin
    Args := TTopazXObjectArray.Create(Obj1, Obj2);
    Ovld := Obj1.TargetType.FindOperatorOverload(Op, Args);
    if Assigned(Ovld) then
      ObjR := InternalCallOverload(AState, Ovld, Args);
  end;

  if AState.PendingException or AState.ControlTransferred then
    exit;

  if not Assigned(ObjR) and (Op in [stkEqual, stkNotEqual, stkDifference]) and
    Assigned(Obj1) and Assigned(Obj2) and
    IsComponentValue(Obj1) and IsComponentValue(Obj2) then begin
    ObjR := TTopazXObject(CreateObjectBoolean((ComponentIdentity(Obj1) = ComponentIdentity(Obj2)) = (Op = stkEqual)));
    BuiltinResult := True;
  end;

  if not Assigned(ObjR) and (Op in [stkPlus, stkMinus]) and
    Assigned(Obj1) and Assigned(Obj2) and
    (Obj1.Typ.WithoutAlias.Kind = okEvent) and
    (Obj2.Typ.WithoutAlias.Kind in [okEvent, okFunctionOverloads]) then begin
    ObjR := TTopazXObject.New(Obj1.Typ.VM, Obj1.Typ.WithoutAlias);
    with TTopazXTypeEvent(Obj1.Typ.WithoutAlias) do begin
      Add(ObjR, Obj1);
      if Op = stkMinus then
        Remove(ObjR, Obj2)
      else if not Add(ObjR, Obj2) then
        ObjR := nil;
    end;
    BuiltinResult := Assigned(ObjR);
  end;

  if not Assigned(ObjR) then
    InternalRaiseTopazException(AState, recInvalidBinary, [Obj1.Typ.Name, TTopazSourceString(Op), Obj2.Typ.Name]);

  if not BuiltinResult then
    ObjR.Collector := FGC;
  InternalSetXObject(AState, Instruction.Destination,
    Instruction.Modes[msDestination], ObjR);
  InternalStoreXObjectAsArgument(AState, Instruction.StoredAsArgument, ObjR);
end;

procedure TTopazXVirtualMachine.PerformNILC(
  var AState: TTopazXVirtualMachineRunState);
var
  Obj: TTopazXObject;
begin
  Obj := InternalGetXObject(AState, AState.Code[AState.Position].Source.First, AState.Code[AState.Position].Modes[msFirstSource]);
  if AState.PendingException or AState.ControlTransferred then
    exit;

  if Obj.IsNil then
    Obj := InternalGetXObject(AState, AState.Code[AState.Position].Source.Second, AState.Code[AState.Position].Modes[msSecondSource]);
  if AState.PendingException or AState.ControlTransferred then
    exit;

  Obj.Collector := FGC;
  InternalSetXObject(AState, AState.Code[AState.Position].Destination, AState.Code[AState.Position].Modes[msDestination], Obj);
  InternalStoreXObjectAsArgument(AState, AState.Code[AState.Position].StoredAsArgument, Obj);
end;

procedure TTopazXVirtualMachine.PerformREF(
  var AState: TTopazXVirtualMachineRunState);
var
  Variable: TTopazXAnyVariable;
  RefType: TTopazXType;
  RefObject: TTopazXObject;
begin
  case AState.Code[AState.Position].Modes[msFirstSource] of
    rmReference:
      Variable := InternalGetVarConst(AState,
        AState.Code[AState.Position].Source.First);
    rmLocal:
      Variable := InternalGetLocal(AState,
        AState.Code[AState.Position].Source.First);
    else begin
      InternalRaiseTopazException(AState, recInvalidOperation, []);
      exit;
    end;
  end;

  if AState.PendingException or AState.ControlTransferred then
    exit;

  if not (Variable is TTopazXVariable) or (Variable.Kind <> vkVariable) then begin
    InternalRaiseTopazException(AState, recInvalidOperation, []);
    exit;
  end;

  RefType := FGlobalTypes[TopazInbuiltBasicHashes[okReference]];
  if not Assigned(RefType) then begin
    InternalRaiseTopazException(AState, recInvalidOperation, []);
    exit;
  end;

  RefObject := TTopazXObject.New(Self, RefType);
  RefObject.FData := Variable;
  RefObject.AddChild(Variable);

  InternalSetXObject(AState, AState.Code[AState.Position].Destination,
    AState.Code[AState.Position].Modes[msDestination], RefObject);
  InternalStoreXObjectAsArgument(AState,
    AState.Code[AState.Position].StoredAsArgument, RefObject);
end;

procedure TTopazXVirtualMachine.PerformMEMB(
  var AState: TTopazXVirtualMachineRunState);
var
  NameT: TTopazSourceString;
  BObj, CObj: TTopazXObject;
begin
  BObj := InternalGetXObject(AState, AState.Code[AState.Position].Source.First, AState.Code[AState.Position].Modes[msFirstSource]);
  if AState.PendingException or AState.ControlTransferred then
    exit;
  CObj := BObj.Typ.GetMember(BObj, AState.Code[AState.Position].Source.Second, @AState);
  if AState.PendingException or AState.ControlTransferred then
    exit;

  if not Assigned(CObj) then
    CObj := BObj.Typ.Extensions.Find(AState.Code[AState.Position].Source.Second);

  if not Assigned(CObj) then begin
    NameT := BObj.Typ.Name;
    InternalRaiseTopazException(AState, recInvalidMember, [NameT, TTopazXEmitter(AState.Emmiter).GetName(AState.Code[AState.Position].Source.Second)]);
  end;

  InternalSetXObject(AState, AState.Code[AState.Position].Destination, AState.Code[AState.Position].Modes[msDestination], CObj);
  //InternalStoreXObjectAsArgument(AState, AState.Code[AState.Position].StoredAsArgument, CObj);
  if AState.Code[AState.Position].StoredAsArgument and Assigned(CObj) then
    AState.Registers.A.Push(CObj);
end;

procedure TTopazXVirtualMachine.PerformSELFMEMB(
  var AState: TTopazXVirtualMachineRunState);
var
  NameT: TTopazSourceString;
  BObj, CObj: TTopazXObject;
begin
  BObj := InternalGetXObject(AState, AState.Code[AState.Position].Source.First, AState.Code[AState.Position].Modes[msFirstSource]);
  if AState.PendingException or AState.ControlTransferred then
    exit;
  NameT := BObj.Typ.Name;
  CObj := BObj.Typ.GetSelfMember(BObj, AState.Code[AState.Position].Source.Second, @AState);
  if AState.PendingException or AState.ControlTransferred then
    exit;

  if not Assigned(CObj) then
    CObj := BObj.Typ.Extensions.Find(AState.Code[AState.Position].Source.Second);

  if not Assigned(CObj) then
    InternalRaiseTopazException(AState, recInvalidMember, [NameT, TTopazXEmitter(AState.Emmiter).GetName(AState.Code[AState.Position].Source.Second)]);

  InternalSetXObject(AState, AState.Code[AState.Position].Destination, AState.Code[AState.Position].Modes[msDestination], CObj);
  //InternalStoreXObjectAsArgument(AState, AState.Code[AState.Position].StoredAsArgument, CObj);
  if AState.Code[AState.Position].StoredAsArgument and Assigned(CObj) then
    AState.Registers.A.Push(CObj);
end;

procedure TTopazXVirtualMachine.PerformVIAMEMB(
  var AState: TTopazXVirtualMachineRunState);
var
  BObj, CObj: TTopazXObject;
  FeatureHash: UInt32;
begin
  BObj := InternalGetXObject(AState, AState.Code[AState.Position].Source.First, AState.Code[AState.Position].Modes[msFirstSource]);
  if AState.PendingException or AState.ControlTransferred then
    exit;

  FeatureHash := TTopazXEmitter(AState.Emmiter).ViaFeatureHash(AState.Code[AState.Position].Metadata);
  CObj := nil;
  if BObj.Typ.WithoutAlias is TTopazXTypeComponent then
    CObj := TTopazXTypeComponent(BObj.Typ.WithoutAlias).GetFeatureMember(FeatureHash,
      AState.Code[AState.Position].Source.Second);

  if not Assigned(CObj) then begin
    InternalRaiseTopazException(AState, recInvalidMember, [BObj.Typ.Name,
      TTopazXEmitter(AState.Emmiter).GetName(AState.Code[AState.Position].Source.Second)]);
    exit;
  end;

  InternalSetXObject(AState, AState.Code[AState.Position].Destination, AState.Code[AState.Position].Modes[msDestination], CObj);
  if AState.Code[AState.Position].StoredAsArgument and Assigned(CObj) then
    AState.Registers.A.Push(CObj);
end;

function TTopazXVirtualMachine.TryFastSetIndex(
  var AState: TTopazXVirtualMachineRunState; ABase: TTopazXObject): Boolean;
var
  Stack: TTopazXRegisters.TArgumentsStack;
  IndexObject, ValueObject: TTopazXObject;
  ArrayData: TTopazXTypeArrayData;
  MapType: TTopazXTypeMap;
  Id: SizeInt;

  function IsPlain(AType: TTopazXType): Boolean;
  begin
    Result := (AType = FBasicTypes[okLongInt]) or
      (AType = FBasicTypes[okDouble]) or
      (AType = FBasicTypes[okUnicodeString]);
  end;

begin
  Result := False;
  if (AState.Code[AState.Position].Source.Immediate <> 2) or
     not Assigned(ABase.TypData) then
    exit;

  Stack := AState.Registers.A;
  ValueObject := Stack.Top(0);
  IndexObject := Stack.Top(1);
  if not Assigned(ValueObject) or not Assigned(IndexObject) then
    exit;

  if ABase.FTyp.ClassType = TTopazXTypeArray then begin
    ArrayData := TTopazXTypeArrayData(ABase.TypData);
    if (ValueObject.FTyp <> TTopazXTypeArray(ABase.FTyp).ArrayType) or
       not IsPlain(ValueObject.FTyp) or
       (IndexObject.FTyp <> FBasicTypes[okLongInt]) or ArrayData.Frozen then
      exit;
    Id := PLongInt(IndexObject.FData)^;
    if Id < 0 then
      Id := ArrayData.Size - Abs(Id);
    ArrayData.SetElement(Id, ValueObject);
  end else if ABase.FTyp.ClassType = TTopazXTypeMap then begin
    MapType := TTopazXTypeMap(ABase.FTyp);
    if (IndexObject.FTyp <> MapType.KeyType) or
       (ValueObject.FTyp <> MapType.ValueType) or
       not IsPlain(IndexObject.FTyp) or not IsPlain(ValueObject.FTyp) then
      exit;
    TTopazXTypeMapData(ABase.TypData).SetElement(IndexObject, ValueObject);
  end else
    exit;

  Stack.Discard(2);
  Result := True;
end;

procedure TTopazXVirtualMachine.PerformSETIDX(
  var AState: TTopazXVirtualMachineRunState);
var
  BObj: TTopazXObject;
  Ovld: TTopazXFunctionOverload;
  Args: TTopazXObjectArray = nil;
begin
  BObj := InternalGetXObject(AState, AState.Code[AState.Position].Destination, AState.Code[AState.Position].Modes[msDestination]);
  if AState.PendingException or AState.ControlTransferred then
    exit;

  if not Assigned(BObj) then
    InternalRaiseTopazException(AState, recInvalidObject, []);

  if FFastCalls and (FOptimizationLevel >= tlO1) and
     TryFastSetIndex(AState, BObj) then
    exit;

  Ovld := BObj.Typ.GetPropertyIndexer(BObj, False);

  if not Assigned(Ovld) then
    InternalRaiseTopazException(AState, recInvalidFunctionCall, []);

  AState.Registers.A.Release(AState.Code[AState.Position].Source.Immediate, Args);
  Insert(BObj, Args, 0);
  InternalCallOverload(AState, Ovld, Args, False);
end;

procedure TTopazXVirtualMachine.PerformSETMEMB(
  var AState: TTopazXVirtualMachineRunState);
var
  BObj, VObj: TTopazXObject;

  function WritesPrivateData: Boolean;
  var
    Target: TTopazXType;
  begin
    Target := BObj.GetTargetType;
    if (Target is TTopazXTypeHolder) and Assigned(BObj.Data) then
      Target := TTopazXType(BObj.Data).WithoutAlias;

    Result := (Target is TTopazXTypeComponent) and
      TTopazXTypeComponent(Target).IsPrivateData(AState.Code[AState.Position].Source.First);
  end;

begin
  BObj := InternalGetXObject(AState, AState.Code[AState.Position].Destination, AState.Code[AState.Position].Modes[msDestination]);
  if AState.PendingException or AState.ControlTransferred then
    exit;
  VObj := InternalGetXObject(AState, AState.Code[AState.Position].Source.Second, AState.Code[AState.Position].Modes[msSecondSource]);
  if AState.PendingException or AState.ControlTransferred then
    exit;

  if not Assigned(BObj) or not Assigned(VObj) then
    InternalRaiseTopazException(AState, recInvalidObject, []);

  if (AState.Code[AState.Position].Metadata = 0) and WritesPrivateData then begin
    InternalRaiseTopazException(AState, recInvalidMember, [BObj.Typ.Name, TTopazXEmitter(AState.Emmiter).GetName(AState.Code[AState.Position].Source.First)]);
    exit;
  end;

  if not BObj.Typ.SetMember(BObj, AState.Code[AState.Position].Source.First, VObj, @AState) then
    InternalRaiseTopazException(AState, recInvalidMember, [BObj.Typ.Name, TTopazXEmitter(AState.Emmiter).GetName(AState.Code[AState.Position].Source.First)]);
end;

procedure TTopazXVirtualMachine.PerformNEWARRAY(
  var AState: TTopazXVirtualMachineRunState);
var
  i: SizeInt;
  Args: TTopazXObjectArray = nil;
  Typ: TTopazXType;
  Name: UnicodeString;
  HName: UInt32;
  Obj: TTopazXObject;
begin
  AState.Registers.A.Release(AState.Code[AState.Position].Source.First, Args);

  if Length(Args) < 1 then
    Typ := GlobalTypes[TopazInbuiltBasicHashes[okAuto]]
  else begin
    Typ := Args[0].FTyp;

    for i := 1 to High(Args) do
    case Args[i].FTyp.CompatibileWith(Typ) of
      tclSimilar: begin
        if Args[i].PerformCast(Typ, Obj) then begin
          Obj.Collector := FGC;
          Args[i] := Obj;
        end else InternalRaiseTopazException(AState, recIncompatibileTypes, [Args[i].Typ.Name, Typ.Name]);
      end;
      tclDifferent: begin
        Typ := GlobalTypes[TopazInbuiltBasicHashes[okAuto]];
        break;
      end;
    end;
  end;

  Name := 'ARRAY(' + Typ.Name + ')';
  HName := Hash(Name);
  AddArrayTypeOf(Typ, Name, AState.CurrentModule);
  Typ := InternalGetXType(AState, HName);
  Obj := TTopazXObject.New(Self, Typ);
  TTopazXTypeArray(Typ).SetObjectItems(Obj, Args);
  InternalSetXObject(AState, AState.Code[AState.Position].Destination, AState.Code[AState.Position].Modes[msDestination], Obj);
  InternalStoreXObjectAsArgument(AState, AState.Code[AState.Position].StoredAsArgument, Obj);
end;

procedure TTopazXVirtualMachine.PerformNEWMAP(
  var AState: TTopazXVirtualMachineRunState);
var
  Args: TTopazXObjectArray = nil;
  Obj: TTopazXObject;
begin
  if AState.Code[AState.Position].Source.First mod 2 <> 0 then
    InternalRaiseTopazException(AState, recInvalidOperation, []);

  AState.Registers.A.Release(AState.Code[AState.Position].Source.First, Args);

  Obj := TTopazXObject.New(Self, InternalGetXType(AState, TopazBasicHashAutoMap));
  TTopazXTypeMap(Obj.Typ).SetObjectItems(Obj, Args);
  InternalSetXObject(AState, AState.Code[AState.Position].Destination, AState.Code[AState.Position].Modes[msDestination], Obj);
  InternalStoreXObjectAsArgument(AState, AState.Code[AState.Position].StoredAsArgument, Obj);
end;

procedure TTopazXVirtualMachine.PerformNEWMAPARGS(var AState:
  TTopazXVirtualMachineRunState);
var
  Args: TTopazXObjectArray = nil;
  Obj: TTopazXObject;
begin
  if AState.Code[AState.Position].Source.First mod 2 <> 0 then
    InternalRaiseTopazException(AState, recInvalidOperation, []);

  AState.Registers.A.Release(AState.Code[AState.Position].Source.First, Args);

  Obj := TTopazXObject.New(Self, InternalGetXType(AState, TopazBasicHashMapArgsINTERNAL));
  TTopazXTypeMap(Obj.Typ.WithoutAlias).SetObjectItems(Obj, Args);
  InternalSetXObject(AState, AState.Code[AState.Position].Destination, AState.Code[AState.Position].Modes[msDestination], Obj);
  InternalStoreXObjectAsArgument(AState, AState.Code[AState.Position].StoredAsArgument, Obj);
end;

procedure TTopazXVirtualMachine.PerformNEWEVENT(
  var AState: TTopazXVirtualMachineRunState);
var
  Proto: PTopazFunctionPrototype;
  EvTyp: TTopazXType = nil;
  FuncOvld: TTopazXFunctionOverload = nil;
  Obj: TTopazXObject;
  PrevPos: SizeInt;
begin
  Proto := FunctionPrototype[AState.Code[AState.Position].Source.Immediate];
  PrevPos := AState.Position;

  Inc(AState.Position);
  InternalUpdatePosition(AState);

  case AState.Code[AState.Position].Instruction of
    viEventImpl: begin
      EvTyp := InternalGetXType(AState, AState.Code[AState.Position].Destination);
      FuncOvld := TTopazXFunctionDefaultOverload.Create(
        Copy(AState.Code, AState.Position + 1,
          AState.Code[AState.Position].Source.Immediate),
        AState.CurrentModule);
      AState.Position += AState.Code[AState.Position].Source.Immediate;
      InternalUpdatePosition(AState);
    end;
    else InternalRaiseTopazException(AState, recInvalidOperation, []);
  end;

  FuncOvld.Prototype := Proto^;
  Obj := TTopazXObject.New(Self, EvTyp);
  TTopazXTypeEventList(Obj.FData).Add(TTopazXTypeEventItem.Create(FuncOvld, True));
  AState.ActiveStackFrame.Captured := True;
  TTopazXFunctionDefaultOverload(FuncOvld).ClosureFrame :=
    AState.ActiveStackFrame;
  TTopazXFunctionDefaultOverload(FuncOvld).RetainClosureFrames(Obj);
  InternalSetXObject(AState, AState.Code[PrevPos].Destination, AState.Code[PrevPos].Modes[msDestination], Obj);
  InternalStoreXObjectAsArgument(AState, AState.Code[PrevPos].StoredAsArgument, Obj);
end;

procedure TTopazXVirtualMachine.PerformEVENTIMPL(
  var AState: TTopazXVirtualMachineRunState);
begin
  // in newevent
end;

procedure TTopazXVirtualMachine.PerformUSE(
  var AState: TTopazXVirtualMachineRunState);
begin
  TTopazXEmitter(AState.Emmiter).ExecuteUse(
    AState.Code[AState.Position].Destination, AState.CurrentModule,
    AState.ActiveStackFrame);
end;

procedure TTopazXVirtualMachine.PerformLENGTH(
  var AState: TTopazXVirtualMachineRunState);
var
  Obj: TTopazXObject;
  MemberObj: TTopazXObject;
  Overloads: TTopazXFunctionOverloads;
  Overload: TTopazXFunctionOverload;
  Args: TTopazXObjectArray;
  Count: SizeInt;
  CountValue: Int64;
  MemberHash: UInt32;

  function ReadInteger(AValue: TTopazXObject): Int64;
  begin
    Result := 0;
    if not Assigned(AValue) then
      InternalRaiseTopazException(AState, recValueExpected, ['integer']);
    if not (AValue.TargetType.CurrentKind in [okByte..okInt64]) then
      InternalRaiseTopazException(AState, recValueExpected, ['integer']);

    case AValue.TargetType.CurrentKind of
      okByte: Result := PByte(AValue.FData)^;
      okWord: Result := PWord(AValue.FData)^;
      okLongWord: Result := PLongWord(AValue.FData)^;
      okQWord: begin
        if PQWord(AValue.FData)^ > High(Int64) then
          InternalRaiseTopazException(AState, recInvalidObject, []);
        Result := PQWord(AValue.FData)^;
      end;
      okShortInt: Result := PShortInt(AValue.FData)^;
      okSmallInt: Result := PSmallInt(AValue.FData)^;
      okLongInt: Result := PLongInt(AValue.FData)^;
      okInt64: Result := PInt64(AValue.FData)^;
      else InternalRaiseTopazException(AState, recValueExpected, ['integer']);
    end;
  end;

  function GetCustomCount(ANameHash: UInt32): TTopazXObject;
  begin
    Result := Obj.Typ.GetMember(Obj, ANameHash, @AState);
    if not Assigned(Result) then
      exit;

    if Result.Typ.CurrentKind = okFunctionOverloads then begin
      Overloads := TTopazXFunctionOverloads(Result.FData);
      if Assigned(Overloads) then begin
        Args := nil;
        if Overloads.Count > 0 then
          if fpfMethod in Overloads.First.Prototype.Flags then
            Args := TTopazXObjectArray.Create(Obj);
        Overload := Overloads.Get(Args);
        if Assigned(Overload) then begin
          Result := InternalCallOverload(AState, Overload, Args);
          if AState.PendingException or AState.ControlTransferred then
            exit(nil);
        end else
          Result := nil;
      end else
        Result := nil;
    end;
  end;
begin
  Obj := InternalGetXObject(AState, AState.Code[AState.Position].Source.First,
    AState.Code[AState.Position].Modes[msFirstSource]);
  if AState.PendingException or AState.ControlTransferred then
    exit;
  if not Assigned(Obj) then
    InternalRaiseTopazException(AState, recValueExpected, ['collection']);

  case Obj.TargetType.CurrentKind of
    okArray:
      Count := TTopazXTypeArrayData(Obj.TypData).Size;
    okMap:
      Count := TTopazXTypeMapData(Obj.TypData).Length;
    okUnicodeString:
      Count := Length(UnicodeString(Obj.FData));
    okAnsiString, okRawByteString:
      Count := Length(RawByteString(Obj.FData));
    okWideString:
      Count := Length(WideString(Obj.FData));
    else begin
      MemberHash := TopazXHashLength;
      MemberObj := GetCustomCount(MemberHash);
      if AState.PendingException or AState.ControlTransferred then
        exit;
      if not Assigned(MemberObj) then begin
        MemberHash := TopazXHashCount;
        MemberObj := GetCustomCount(MemberHash);
        if AState.PendingException or AState.ControlTransferred then
          exit;
      end;
      CountValue := ReadInteger(MemberObj);
      if CountValue < 0 then
        InternalRaiseTopazException(AState, recInvalidObject, []);
      if CountValue > High(SizeInt) then
        InternalRaiseTopazException(AState, recInvalidObject, []);
      Count := CountValue;
    end;
  end;

  InternalSetXObject(AState, AState.Code[AState.Position].Destination,
    AState.Code[AState.Position].Modes[msDestination],
    TTopazXObject(CreateObjectLongInteger(Count)));
end;

procedure TTopazXVirtualMachine.PerformITERATORLENGTH(
  var AState: TTopazXVirtualMachineRunState);
var
  Obj: TTopazXObject;
begin
  Obj := InternalGetXObject(AState,
    AState.Code[AState.Position].Source.First,
    AState.Code[AState.Position].Modes[msFirstSource]);

  if AState.PendingException or AState.ControlTransferred then
    exit;

  if not Assigned(Obj) then
    InternalRaiseTopazException(AState, recValueExpected, ['collection']);

  if Obj.TargetType.CurrentKind <> okGenerator then begin
    PerformLENGTH(AState);
    exit;
  end;

  InternalSetXObject(AState, AState.Code[AState.Position].Destination,
    AState.Code[AState.Position].Modes[msDestination],
    TTopazXObject(CreateObjectLongInteger(High(SizeInt))));
end;

procedure TTopazXVirtualMachine.PerformCOLLECTIONGET(
  var AState: TTopazXVirtualMachineRunState);
var
  CollectionObject, IndexObject, Item: TTopazXObject;
  Indexer: TTopazXFunctionOverload;
  Args: TTopazXObjectArray;
  MapData: TTopazXTypeMapData;
  Index: Int64;
  I, Found: SizeInt;

  function ReadInteger(AValue: TTopazXObject): Int64;
  begin
    Result := 0;
    if not Assigned(AValue) then
      InternalRaiseTopazException(AState, recValueExpected, ['integer']);
    if not (AValue.TargetType.CurrentKind in [okByte..okInt64]) then
      InternalRaiseTopazException(AState, recValueExpected, ['integer']);

    case AValue.TargetType.CurrentKind of
      okByte: Result := PByte(AValue.FData)^;
      okWord: Result := PWord(AValue.FData)^;
      okLongWord: Result := PLongWord(AValue.FData)^;
      okQWord: begin
        if PQWord(AValue.FData)^ > High(Int64) then
          InternalRaiseTopazException(AState, recInvalidObject, []);
        Result := PQWord(AValue.FData)^;
      end;
      okShortInt: Result := PShortInt(AValue.FData)^;
      okSmallInt: Result := PSmallInt(AValue.FData)^;
      okLongInt: Result := PLongInt(AValue.FData)^;
      okInt64: Result := PInt64(AValue.FData)^;
      else InternalRaiseTopazException(AState, recValueExpected, ['integer']);
    end;
  end;
begin
  CollectionObject := InternalGetXObject(AState, AState.Code[AState.Position].Source.First,
    AState.Code[AState.Position].Modes[msFirstSource]);
  if AState.PendingException or AState.ControlTransferred then
    exit;
  IndexObject := InternalGetXObject(AState, AState.Code[AState.Position].Source.Second,
    AState.Code[AState.Position].Modes[msSecondSource]);
  if AState.PendingException or AState.ControlTransferred then
    exit;

  if not Assigned(CollectionObject) then
    InternalRaiseTopazException(AState, recValueExpected, ['collection']);
  Index := ReadInteger(IndexObject);
  if (Index < 0) or (Index > High(SizeInt)) then
    InternalRaiseTopazException(AState, recInvalidObject, []);

  Item := nil;
  case CollectionObject.TargetType.CurrentKind of
    okArray: begin
      if Index < TTopazXTypeArrayData(CollectionObject.TypData).Size then
        Item := TTopazXTypeArrayData(CollectionObject.TypData).GetElement(Index);
    end;
    okMap: begin
      MapData := TTopazXTypeMapData(CollectionObject.TypData);
      Found := 0;
      for I := 0 to High(MapData.Entries) do
        if Assigned(MapData.Entries[I].Key) then begin
          if Found = Index then begin
            Item := MapData.Entries[I].Key;
            break;
          end;
          Inc(Found);
        end;
    end;
    else begin
      Indexer := CollectionObject.TargetType.GetPropertyIndexer(CollectionObject, True);
      if not Assigned(Indexer) then
        InternalRaiseTopazException(AState, recValueExpected, [
            TopazMessage(tmIndexedCollection)]);
      Args := TTopazXObjectArray.Create(CollectionObject, IndexObject);
      Item := InternalCallOverload(AState, Indexer, Args);
      if AState.PendingException or AState.ControlTransferred then
        exit;
    end;
  end;
  if not Assigned(Item) then
    InternalRaiseTopazException(AState, recInvalidObject, []);

  InternalSetXObject(AState, AState.Code[AState.Position].Destination,
    AState.Code[AState.Position].Modes[msDestination], Item);
end;

{$if defined(CPUX86_64) or defined(CPUAARCH64)}
function TopazRunGenerator(AVM: TTopazXVirtualMachine; ATask: TTopazAsyncTask;
  AAddress, ASlots: Pointer): SizeInt; forward;

procedure TTopazXVirtualMachine.PrepareNativeGenerator(
  AGenerator: TTopazXGeneratorState; AOverload: TTopazXFunctionOverload;
  const AArgs: TTopazXObjectArray);
var
  Fn: TTopazXFunctionDefaultOverload;
  Prototype: PTopazFunctionPrototype;
  Values: array of Int64 = nil;
  ParamType, ReturnType: TTopazXType;
  Kind, K: TTopazObjectKind;
  I: SizeInt;
begin
  if not (AOverload is TTopazXFunctionDefaultOverload) then
    exit;
  Fn := TTopazXFunctionDefaultOverload(AOverload);
  Prototype := @Fn.FPrototype;
  if not Assigned(Fn.FCPUAddress) or not FFastCalls or Assigned(FOnBreakpoint) or
     (Length(AArgs) <> Length(Prototype^.Params.Properties)) or
     (Length(AArgs) > 4) then
    exit;
  ReturnType := TTopazXType(Prototype^.ReturnXType);
  Kind := okNone;
  for K in [okLongInt, okDouble, okBoolean] do
    if ReturnType = FBasicTypes[K] then
      Kind := K;
  if Kind = okNone then
    exit;
  SetLength(Values, Length(AArgs));
  for I := 0 to High(AArgs) do begin
    ParamType := TTopazXType(Prototype^.Params.Properties[I].XType);
    if not Assigned(AArgs[I]) or (AArgs[I].FTyp <> ParamType) or
       not Assigned(AArgs[I].FData) then
      exit;
    if ParamType = FBasicTypes[okLongInt] then
      Values[I] := PLongInt(AArgs[I].FData)^
    else if ParamType = FBasicTypes[okDouble] then
      Values[I] := PInt64(AArgs[I].FData)^
    else if ParamType = FBasicTypes[okBoolean] then
      Values[I] := Ord(PBoolean(AArgs[I].FData)^)
    else if (ParamType.WithoutAlias is TTopazXTypeArray) and
       ((TTopazXTypeArray(ParamType.WithoutAlias).FArrayType =
           FBasicTypes[okLongInt]) or
        (TTopazXTypeArray(ParamType.WithoutAlias).FArrayType =
           FBasicTypes[okDouble])) then
      Values[I] := Int64(PtrUInt(Pointer(AArgs[I].TypData)))
    else
      exit;
  end;
  for I := 0 to High(AArgs) do
    if AArgs[I].TargetType is TTopazXTypeArray then
      AGenerator.AddChild(AArgs[I]);
  AGenerator.UseNative(Fn.FCPUAddress, Kind, Values);
end;

function TTopazXVirtualMachine.TryNativeGeneratorNext(
  var AState: TTopazXVirtualMachineRunState;
  AGenerator: TTopazXGeneratorState): Boolean;
var
  Slots: array[0..3] of Int64;
  GenRun: PTopazXVirtualMachineRunState;
  ErrorCode: SizeInt;
  Bits: QWord;
  I: Int64;
begin
  Result := False;
  if not Assigned(AGenerator.FNative) then
    exit;
  ErrorCode := TOPAZ_NATIVE_ERROR_INTERRUPTED;
  if not Assigned(FOnBreakpoint) and not FExecutionPaused and
     not FExecutionStopped then begin
    AGenerator.FNativeBuffer[1] := 0;
    FillChar(Slots, SizeOf(Slots), 0);
    Slots[0] := Int64(PtrUInt(AGenerator.FNativeBuffer));
    ErrorCode := TopazRunGenerator(Self, AState.AsyncTask, AGenerator.FNative,
      @Slots[0]);
  end;

  GenRun := AGenerator.RunStatePointer;
  if ErrorCode = 0 then begin
    AState.Registers.C := AGenerator.FNativeBuffer[1] <> 0;
    if AState.Registers.C then begin
      Inc(AGenerator.FNativeCount);
      Bits := QWord(AGenerator.FNativeBuffer[2]);
      if AGenerator.FNativeKind = okBoolean then
        Bits := Bits and $FF
      else if AGenerator.FNativeKind = okLongInt then
        Bits := Bits and $FFFFFFFF;
      AState.Registers.SetUnboxedInteger(
        AState.ActiveStackFrame.Chunk.RegistersOffset +
        AState.Code[AState.Position].Destination, AGenerator.FNativeKind, Bits);
    end else begin
      AGenerator.FNative := nil;
      GenRun^.GeneratorFinished := True;
      GenRun^.GeneratorYielded := False;
      GenRun^.StackFrames[GenRun^.GeneratorStackFrame].Chunk.State := csFinished;
    end;
    exit(True);
  end;

  AGenerator.FNative := nil;
  if ErrorCode = TOPAZ_NATIVE_ERROR_INDEX then begin
    GenRun^.GeneratorFinished := True;
    GenRun^.GeneratorYielded := False;
    GenRun^.StackFrames[GenRun^.GeneratorStackFrame].Chunk.State := csFinished;
    InternalRaiseTopazException(AState, recInvalidObject, []);
    exit(True);
  end;
  GenRun^.AsyncTask := AState.AsyncTask;
  for I := 1 to AGenerator.FNativeCount do begin
    GenRun^.GeneratorYielded := False;
    GenRun^.GeneratorValue := nil;
    AGenerator.BeginSlice;
    try
      RunGeneratorSlice(GenRun^);
    finally
      AGenerator.EndSlice;
    end;
    if not GenRun^.GeneratorYielded then
      break;
  end;
  GenRun^.GeneratorValue := nil;
end;
{$endif}

procedure TTopazXVirtualMachine.RunGeneratorSlice(
  var AState: TTopazXVirtualMachineRunState);
const
  CHECKPOINT_INTERVAL = 256;
var
  Opcode: TTopazXVirtualInstruction;
  OldPosition, Ticks, Depth: SizeInt;
  PendingObject: TTopazXObject;
  Flag: Boolean = False;

  procedure FuseCompareJump(P: SizeInt);
  begin
    AState.Position := P;
    if not (AState.Code[P].Instruction in [viLt, viGt, viEq, viLEq, viGEq, viNEq]) then
      exit;
    if (P + 2 < Length(AState.Code)) and
       (AState.Code[P].Modes[msDestination] = rmRegister) and
       (AState.Code[P + 1].Instruction = viTest) and
       (AState.Code[P + 1].Modes[msFirstSource] = rmRegister) and
       (AState.Code[P + 1].Source.First = AState.Code[P].Destination) and
       (AState.Code[P + 2].Instruction in [viJumpF, viJumpT]) and
       (AState.Code[P + 2].Source.Immediate > P + 2) and
       not AState.Code[P + 1].HasBreakpoint and
       not AState.Code[P + 2].HasBreakpoint and
       AState.Registers.TryGetUnboxedBoolean(
         AState.ActiveStackFrame.Chunk.RegistersOffset +
         AState.Code[P].Destination, Flag) then begin
      AState.Registers.C := Flag;
      if Flag = (AState.Code[P + 2].Instruction = viJumpT) then
        AState.Position := AState.Code[P + 2].Source.Immediate - 1
      else
        AState.Position := P + 2;
    end;
  end;

begin
  Ticks := 0;
  while (AState.Position < Length(AState.Code)) and
    not AState.GeneratorYielded and not AState.GeneratorFinished do begin
    if AState.Code[AState.Position].HasBreakpoint then
      if Assigned(FOnBreakpoint) then
        FOnBreakpoint(@AState)
      else
        Topaz.JIT.DebugBreak;

    OldPosition := AState.Position;
    Opcode := AState.Code[OldPosition].Instruction;
    case Opcode of
      viJump:
        AState.Position := AState.Code[OldPosition].Source.Immediate - 1;
      viJumpF:
        if not AState.Registers.C then
          AState.Position := AState.Code[OldPosition].Source.Immediate - 1;
      viJumpT:
        if AState.Registers.C then
          AState.Position := AState.Code[OldPosition].Source.Immediate - 1;
      viAdd, viSub, viMul, viMod, viDiv, viFDiv, viLt, viGt, viEq, viLEq, viGEq, viNEq:
        if (FOptimizationLevel < tlO1) or
           not TryFastArith(AState, AState.Code[OldPosition]) then
          InstructionMethods[Opcode](AState)
        else
          FuseCompareJump(OldPosition);
      viMov:
        if FFastCalls and (FOptimizationLevel >= tlO1) and
           TryFusedIndexGet(AState, OldPosition) then
          AState.Position := OldPosition + 2
        else
          InstructionMethods[Opcode](AState);
      viMemb:
        if FFastCalls and (FOptimizationLevel >= tlO1) and
           TryFusedArrayAdd(AState, OldPosition) then
          AState.Position := OldPosition + 1
        else
          InstructionMethods[Opcode](AState);
      viStore:
        if (FOptimizationLevel >= tlO1) and
           TryFusedStoreArith(AState, OldPosition) then
          FuseCompareJump(OldPosition + 1)
        else
          InstructionMethods[Opcode](AState);
      else
        InstructionMethods[Opcode](AState);
    end;

    if AState.PendingException then begin
      PendingObject := AState.PendingExceptionObject;
      ClearPendingException(AState);
      if not DispatchException(AState, PendingObject) then
        raise ETopazRaisedException.Create(PendingObject,
          GetExceptionMessage(PendingObject));
    end;

    if AState.GeneratorYielded then begin
      Inc(AState.Position);
      AState.ControlTransferred := False;
      break;
    end;

    if not AState.GeneratorFinished then begin
      Inc(AState.Position);
      AState.ControlTransferred := False;
    end;

    if (Opcode in [viCall, viMapCall]) or
       ((Opcode in [viJump, viJumpF, viJumpT, viJumpNil]) and
        (AState.Position <= OldPosition)) then begin
      Inc(Ticks);
      if Ticks >= CHECKPOINT_INTERVAL then begin
        Ticks := 0;
        Depth := SuspendInstructionLock;
        try
          if Assigned(AState.AsyncTask) and
             AState.AsyncTask.CancellationRequested then
            InternalRaiseAsyncTaskCancelled;
          CheckExecutionControl;
          if KeyboardInterrupted then begin
            CancelKeyboardInterrupt;
            InternalRaiseTopazException(AState, recKeyboardInterrupt, []);
          end;
          CheckGarbageCollection;
        finally
          ResumeInstructionLock(Depth);
        end;
      end;
    end;
  end;
end;

procedure TTopazXVirtualMachine.PerformITERATORNEXT(
  var AState: TTopazXVirtualMachineRunState);
var
  CollectionObject, IndexObject, LengthObject, Item: TTopazXObject;
  MapData: TTopazXTypeMapData;
  GeneratorData: TTopazXTypeGeneratorData;
  GeneratorState: TTopazXGeneratorState;
  GeneratorRunState: PTopazXVirtualMachineRunState;
  SavedCode: TTopazXVirtualCode;
  PendingObject: TTopazXObject;
  Index, LengthValue: Int64;
  I, Found: SizeInt;
  HasItem: Boolean;

  function ReadInteger(AValue: TTopazXObject): Int64;
  begin
    if not Assigned(AValue) or
      not (AValue.TargetType.CurrentKind in [okByte..okInt64]) then
      InternalRaiseTopazException(AState, recValueExpected, ['integer']);

    case AValue.TargetType.CurrentKind of
      okByte: Result := PByte(AValue.FData)^;
      okWord: Result := PWord(AValue.FData)^;
      okLongWord: Result := PLongWord(AValue.FData)^;
      okQWord: begin
        if PQWord(AValue.FData)^ > High(Int64) then
          InternalRaiseTopazException(AState, recInvalidObject, []);
        Result := PQWord(AValue.FData)^;
      end;
      okShortInt: Result := PShortInt(AValue.FData)^;
      okSmallInt: Result := PSmallInt(AValue.FData)^;
      okLongInt: Result := PLongInt(AValue.FData)^;
      okInt64: Result := PInt64(AValue.FData)^;
      else InternalRaiseTopazException(AState, recValueExpected, ['integer']);
    end;
  end;
begin
  CollectionObject := InternalGetXObject(AState,
    AState.Code[AState.Position].Source.First,
    AState.Code[AState.Position].Modes[msFirstSource]);
  if AState.PendingException or AState.ControlTransferred then
    exit;
  IndexObject := InternalGetXObject(AState,
    AState.Code[AState.Position].Source.Second,
    AState.Code[AState.Position].Modes[msSecondSource]);
  if AState.PendingException or AState.ControlTransferred then
    exit;

  if not Assigned(CollectionObject) or not Assigned(IndexObject) then
    InternalRaiseTopazException(AState, recValueExpected, ['collection']);
  Index := ReadInteger(IndexObject);

  if (Index < 0) or (Index > High(SizeInt)) then
    InternalRaiseTopazException(AState, recInvalidObject, []);

  if CollectionObject.TargetType.CurrentKind <> okGenerator then begin
    LengthObject := InternalGetXObject(AState,
      AState.Code[AState.Position].Metadata, rmRegister);
    if AState.PendingException or AState.ControlTransferred then
      exit;
    LengthValue := ReadInteger(LengthObject);
    if Index >= LengthValue then begin
      AState.Registers.C := False;
      exit;
    end;
  end;

  Item := nil;
  case CollectionObject.TargetType.CurrentKind of
    okGenerator: begin
      GeneratorData := TTopazXTypeGeneratorData(CollectionObject.TypData);
      GeneratorState := GeneratorData.State;
      if not Assigned(GeneratorState) then
        InternalRaiseTopazException(AState, recInvalidObject, []);

      {$if defined(CPUX86_64) or defined(CPUAARCH64)}
      if TryNativeGeneratorNext(AState, GeneratorState) then
        exit;
      {$endif}
      GeneratorRunState := GeneratorState.RunStatePointer;
      if not GeneratorRunState^.GeneratorFinished then begin
        if GeneratorRunState^.StackFrames[GeneratorRunState^.GeneratorStackFrame].Chunk.State = csRunning then
          InternalRaiseTopazException(AState, recInvalidOperation, []);
        if Assigned(GeneratorRunState^.GeneratorValue) and
           not GeneratorRunState^.GeneratorValue.IsLiteral then
          GeneratorState.RemoveChild(GeneratorRunState^.GeneratorValue);
        GeneratorRunState^.GeneratorYielded := False;
        GeneratorRunState^.GeneratorValue := nil;
        GeneratorRunState^.AsyncTask := AState.AsyncTask;
        GeneratorRunState^.StackFrames[GeneratorRunState^.GeneratorStackFrame].Chunk.State := csRunning;
        TopazStackTrace.Push(Self, GeneratorRunState);
        GeneratorState.BeginSlice;
        try
          try
            RunGeneratorSlice(GeneratorRunState^);

            if GeneratorRunState^.Position >= Length(GeneratorRunState^.Code) then
              GeneratorRunState^.GeneratorFinished := True;
            if GeneratorRunState^.GeneratorFinished then
              GeneratorRunState^.StackFrames[GeneratorRunState^.GeneratorStackFrame].Chunk.State := csFinished
            else
              GeneratorRunState^.StackFrames[GeneratorRunState^.GeneratorStackFrame].Chunk.State := csSuspended;
            if Assigned(GeneratorRunState^.GeneratorValue) and
               not GeneratorRunState^.GeneratorValue.IsLiteral then
              GeneratorState.AddChild(GeneratorRunState^.GeneratorValue);
          except
            GeneratorRunState^.GeneratorFinished := True;
            GeneratorRunState^.StackFrames[GeneratorRunState^.GeneratorStackFrame].Chunk.State := csFinished;
            raise;
          end;
        finally
          GeneratorState.EndSlice;
          TopazStackTrace.Pop;
        end;
      end;

      AState.Registers.C := GeneratorRunState^.GeneratorYielded;
      if AState.Registers.C then
        Item := GeneratorRunState^.GeneratorValue;
    end;
    okArray: begin
      if Index < TTopazXTypeArrayData(CollectionObject.TypData).Size then begin
        Item := TTopazXTypeArrayData(CollectionObject.TypData).GetElement(Index);
        AState.Registers.C := True;
      end else
        AState.Registers.C := False;
    end;
    okMap: begin
      MapData := TTopazXTypeMapData(CollectionObject.TypData);
      Found := 0;
      HasItem := False;
      for I := 0 to High(MapData.Entries) do
        if Assigned(MapData.Entries[I].Key) then begin
          if Found = Index then begin
            Item := MapData.Entries[I].Key;
            HasItem := True;
            break;
          end;
          Inc(Found);
        end;
      AState.Registers.C := HasItem;
    end;
    else begin
      SavedCode := AState.Code[AState.Position];
      AState.Code[AState.Position].Instruction := viCollectionGet;
      try
        PerformCOLLECTIONGET(AState);
      finally
        AState.Code[AState.Position] := SavedCode;
      end;
      AState.Registers.C := True;
      exit;
    end;
  end;

  if CollectionObject.TargetType.CurrentKind = okArray then
    AState.Registers.C := True;

  if not AState.Registers.C then
    exit;
  if (FOptimizationLevel >= tlO1) and
     (AState.Code[AState.Position].Modes[msDestination] = rmRegister) and
     Assigned(Item) and (Item.FTyp = FBasicTypes[okLongInt]) and
     Assigned(Item.FData) then
    AState.Registers.SetUnboxedInteger(
      AState.ActiveStackFrame.Chunk.RegistersOffset +
      AState.Code[AState.Position].Destination, okLongInt, PDWord(Item.FData)^)
  else
    InternalSetXObject(AState, AState.Code[AState.Position].Destination,
      AState.Code[AState.Position].Modes[msDestination], Item);
end;

function TTopazXVirtualMachine.ScopeKey(
  var AState: TTopazXVirtualMachineRunState): Pointer;
begin
  Result := Pointer(PtrUInt(@AState.Code[AState.Position]) or 1);
end;

procedure TTopazXVirtualMachine.PerformPUSHSF(
  var AState: TTopazXVirtualMachineRunState);
var
  CurrentFrame, NewFrame: TTopazXStackFrame;
begin
  CurrentFrame := AState.ActiveStackFrame;
  CurrentFrame.Chunk.RuntimePos := AState.Position +
    AState.Code[AState.Position].Destination - 1;

  NewFrame := nil;
  if FFastCalls and (FOptimizationLevel >= tlO1) and
     Assigned(AState.FramePool) then
    NewFrame := AState.FramePool.Take(ScopeKey(AState));
  if Assigned(NewFrame) then begin
    NewFrame.Rebind(CurrentFrame);
    NewFrame.ModuleID := CurrentFrame.ModuleID;
  end else begin
    NewFrame := TTopazXStackFrame.Create(Self, CurrentFrame);
    if FFastCalls and (FOptimizationLevel >= tlO1) and
       not AState.IsGenerator then
      NewFrame.PooledCode := ScopeKey(AState);
  end;
  AState.StackFrames.Add(NewFrame);
  with NewFrame.Chunk do begin
    State := csRunning;
    SourcePos := AState.ActiveStackFrame.Chunk.SourcePos;
    RuntimeCode := AState.Code;
    RegistersOffset := (AState.StackFrames.Count - 1) * TOPAZ_SCOPE_REGISTERS;
  end;

  Inc(AState.CurentStackFrame);
end;

procedure TTopazXVirtualMachine.RecycleScope(
  var AState: TTopazXVirtualMachineRunState; AFrame: TTopazXStackFrame);
var
  Locals: TTopazXChunkLocals;
  I: SizeInt;
begin
  if AFrame.Captured or AFrame.Pinned or AFrame.IsMain or
     AFrame.IsFunction or AFrame.HasParentRefs or AFrame.IsRootObject or
     Assigned(AFrame.ImportedGlobals) or Assigned(AFrame.ImportedTypes) or
     (AFrame.Chunk.State <> csRunning) then
    exit;

  if FPoolVerify then begin
    Inc(FPoolGives);
    if FPoolGives and 63 = 0 then
      if FGC.ReachableFromRoots(AFrame) then
        raise Exception.Create(TopazMessage(tmFramePoolVerificationFailedAPoppedScope));
  end;

  if not Assigned(AState.FramePool) then begin
    AState.FramePool := TTopazXFramePool.Create;
    AState.FramePool.Collector := FGC;
    FGC.AddRoot(AState.FramePool);
  end;
  if not AState.FramePool.Give(AFrame) then
    exit;

  Locals := AFrame.Chunk.Locals;
  for I := Locals.LSize - 1 downto 0 do begin
    Locals.L[I].Clear(Locals);
    Locals.L[I].Variable := nil;
  end;
  Locals.LSize := 0;
end;

procedure TTopazXVirtualMachine.PerformPOPSF(
  var AState: TTopazXVirtualMachineRunState);
var
  Popped: TTopazXStackFrame;
begin
  Popped := AState.ActiveStackFrame;
  Dec(AState.CurentStackFrame);

  AState.StackFrames.Pop;
  if Assigned(Popped.PooledCode) then
    RecycleScope(AState, Popped);

  if AState.ActiveStackFrame.ModuleID <> 0 then
    AState.CurrentModule := AState.ActiveStackFrame.ModuleID;

  with AState.ActiveStackFrame.Chunk do begin
    AState.Code := RuntimeCode;
    AState.Position := RuntimePos;
  end;

end;

procedure TTopazXVirtualMachine.PerformDROPSF(
  var AState: TTopazXVirtualMachineRunState);
var
  Popped: TTopazXStackFrame;
begin
  Popped := AState.ActiveStackFrame;
  Dec(AState.CurentStackFrame);
  AState.StackFrames.Pop;
  if Assigned(Popped.PooledCode) and not Popped.IsFunction then
    RecycleScope(AState, Popped);
  if AState.ActiveStackFrame.ModuleID <> 0 then
    AState.CurrentModule := AState.ActiveStackFrame.ModuleID;
end;

procedure TTopazXVirtualMachine.PerformCSE(
  var AState: TTopazXVirtualMachineRunState);
var
  Depth: SizeInt;
begin
  if not FCS.TryEnter then begin
    Depth := BeginBlocking;
    try
      FCS.Enter;
    finally
      EndBlocking(Depth);
    end;
  end;

  Inc(AState.CSDepth);
end;

procedure TTopazXVirtualMachine.PerformCSL(
  var AState: TTopazXVirtualMachineRunState);
begin
  if AState.CSDepth > 0 then begin
    Dec(AState.CSDepth);
    FCS.Leave;
  end;
end;

procedure TTopazXVirtualMachine.PerformJUMP(
  var AState: TTopazXVirtualMachineRunState);
begin
  AState.Position := AState.Code[AState.Position].Source.Immediate - 1;
end;

procedure TTopazXVirtualMachine.PerformJUMPF(
  var AState: TTopazXVirtualMachineRunState);
begin
  if AState.Registers.C then
    exit;

  PerformJUMP(AState);
end;

procedure TTopazXVirtualMachine.PerformJUMPT(
  var AState: TTopazXVirtualMachineRunState);
begin
  if AState.Registers.C then
    PerformJUMP(AState);
end;

procedure TTopazXVirtualMachine.PerformJUMPNIL(
  var AState: TTopazXVirtualMachineRunState);
var
  Obj: TTopazXObject;
begin
  Obj := InternalGetXObject(AState, AState.Code[AState.Position].Destination, AState.Code[AState.Position].Modes[msDestination]);
  if AState.PendingException or AState.ControlTransferred then
    exit;

  if Obj.IsNil then
    PerformJUMP(AState);
end;

procedure TTopazXVirtualMachine.PerformSTOP(
  var AState: TTopazXVirtualMachineRunState);
var
  Obj, ObjC: TTopazXObject;
  ECode: LongInt = 0;
begin
  if AState.IsAsync then
    InternalRaiseTopazException(AState, recInvalidOperation, []);

  if AState.Code[AState.Position].Modes[msDestination] = rmImmediate then
    raise ETopazExit.Create(AState.Code[AState.Position].Destination);

  Obj := InternalGetXObject(AState, AState.Code[AState.Position].Destination, AState.Code[AState.Position].Modes[msDestination]);
  if AState.PendingException or AState.ControlTransferred then
    exit;

  if not Assigned(Obj) then
    InternalRaiseTopazException(AState, recInvalidObject, []);

  if Obj.Typ.Kind = okLongInt then
    ECode := PLongint(Obj.FData)^
  else if Obj.Typ.Kind = okInstance then begin
    ///
  end else if Obj.PerformCast(FGlobalTypes[TopazInbuiltBasicHashes[okLongInt]], ObjC) then begin
    ECode := PLongint(ObjC.FData)^;
    ObjC.Collector := FGC;
  end;

  raise ETopazExit.Create(ECode);
end;

procedure TTopazXVirtualMachine.UnwindFunctionScopes(
  var AState: TTopazXVirtualMachineRunState);
var
  TargetFrame: SizeInt;
begin
  TargetFrame := AState.CurentStackFrame;
  // RunChunk can supply parent frames from a different execution.
  while (TargetFrame > AState.GeneratorStackFrame) and
    not AState.StackFrames[TargetFrame].IsFunction and
    (Pointer(AState.StackFrames[TargetFrame - 1].Chunk.RuntimeCode) =
     Pointer(AState.Code)) do
    Dec(TargetFrame);
  if AState.StackFrames[TargetFrame].IsFunction or
     ((TargetFrame = AState.GeneratorStackFrame) and (TargetFrame > 0)) then
    while AState.CurentStackFrame > TargetFrame do
      PerformPOPSF(AState);
end;

procedure TTopazXVirtualMachine.PerformEXIT(
  var AState: TTopazXVirtualMachineRunState);
begin
  UnwindFunctionScopes(AState);

  if AState.CurentStackFrame = AState.GeneratorStackFrame then begin
    if AState.IsGenerator then begin
      AState.GeneratorFinished := True;
      AState.Position := Length(AState.Code);
      exit;
    end;
    if AState.IsAsync or (AState.GeneratorStackFrame > 0) then begin
      AState.Position := Length(AState.ActiveStackFrame.Chunk.FRuntimeCode);
      InternalUpdatePosition(AState);
    end else
      PerformSTOP(AState);
    exit;
  end;

  PerformPOPSF(AState);
end;

procedure TTopazXVirtualMachine.PerformRETURN(var AState:
  TTopazXVirtualMachineRunState);
var
  Obj: TTopazXObject = nil;
  PrevCode: TTopazXVirtualCode;
  Chunk: TTopazXChunk;
  ResVar: TTopazXVariable;
  ReturnValue: TTopazXObject;
  HasReturnValue: Boolean;
  ReturningFrame: TTopazXStackFrame;
  UnboxedKind: TTopazObjectKind;
  UnboxedBits: QWord;
begin
  UnboxedKind := okNone;
  UnboxedBits := 0;
  HasReturnValue := AState.Code[AState.Position].Modes[msDestination] <> rmImmediate;
  ReturnValue := nil;
  if HasReturnValue then begin
    ReturnValue := InternalGetXObject(AState,
      AState.Code[AState.Position].Destination,
      AState.Code[AState.Position].Modes[msDestination]);
    if AState.PendingException or AState.ControlTransferred then
      exit;
  end;

  UnwindFunctionScopes(AState);

  if HasReturnValue then begin
    ResVar := TTopazXVariable(AState.ActiveStackFrame.Chunk.Locals.ResultVariable);
    if Assigned(ResVar) and not ResVar.Assign(ReturnValue) then begin
      InternalRaiseTopazException(AState, recIncompatibileTypes,
        [ResVar.Typ.Name, ReturnValue.Typ.Name]);
      exit;
    end;
  end;

  if AState.CurentStackFrame = AState.GeneratorStackFrame then begin
    if AState.IsGenerator then begin
      AState.GeneratorFinished := True;
      AState.Position := Length(AState.Code);
      exit;
    end;
    if AState.IsAsync or (AState.GeneratorStackFrame > 0) then begin
      AState.Position := Length(AState.ActiveStackFrame.Chunk.FRuntimeCode);
      InternalUpdatePosition(AState);
    end else
      PerformSTOP(AState);
    exit;
  end;

  ReturningFrame := AState.ActiveStackFrame;
  Chunk := ReturningFrame.Chunk;
  PrevCode := Chunk.CallerCode;

  ResVar := TTopazXVariable(Chunk.Locals.ResultVariable);
  if Assigned(ResVar) then begin
    if FFastCalls and (FOptimizationLevel >= tlO1) and
       (PrevCode.Modes[msDestination] = rmRegister) and
       not PrevCode.StoredAsArgument and Assigned(ResVar.FValue) and
       Assigned(ResVar.FValue.FData) then begin
      if ResVar.FValue.FTyp = FBasicTypes[okLongInt] then begin
        UnboxedKind := okLongInt;
        UnboxedBits := PDWord(ResVar.FValue.FData)^;
      end else if ResVar.FValue.FTyp = FBasicTypes[okDouble] then begin
        UnboxedKind := okDouble;
        UnboxedBits := PQWord(ResVar.FValue.FData)^;
      end;
    end;
    if UnboxedKind = okNone then
      Obj := ResVar.Value;
  end;

  PerformPOPSF(AState);

  if UnboxedKind <> okNone then
    AState.Registers.SetUnboxedInteger(
      AState.ActiveStackFrame.Chunk.RegistersOffset + PrevCode.Destination,
      UnboxedKind, UnboxedBits)
  else if Assigned(Obj) then begin
    if FFastCalls and (FOptimizationLevel >= tlO1) and
       (PrevCode.Modes[msDestination] = rmRegister) and
       not PrevCode.StoredAsArgument and Assigned(Obj.FData) and
       (Obj.FTyp = FBasicTypes[okLongInt]) then
      AState.Registers.SetUnboxedInteger(
        AState.ActiveStackFrame.Chunk.RegistersOffset + PrevCode.Destination,
        okLongInt, PDWord(Obj.FData)^)
    else if FFastCalls and (FOptimizationLevel >= tlO1) and
       (PrevCode.Modes[msDestination] = rmRegister) and
       not PrevCode.StoredAsArgument and Assigned(Obj.FData) and
       (Obj.FTyp = FBasicTypes[okDouble]) then
      AState.Registers.SetUnboxedInteger(
        AState.ActiveStackFrame.Chunk.RegistersOffset + PrevCode.Destination,
        okDouble, PQWord(Obj.FData)^)
    else begin
      InternalSetXObject(AState, PrevCode.Destination, PrevCode.Modes[msDestination], Obj);
      InternalStoreXObjectAsArgument(AState, PrevCode.StoredAsArgument, Obj);
    end;
  end;

  RecycleFrame(AState, ReturningFrame);
end;

procedure TTopazXVirtualMachine.RecycleFrame(
  var AState: TTopazXVirtualMachineRunState; AFrame: TTopazXStackFrame);
var
  Locals: TTopazXChunkLocals;
  I: SizeInt;
  Candidate, ResultVariable: TTopazXAnyVariable;
begin
  if not FFastCalls or not Assigned(AFrame) or (AFrame.PooledCode = nil) then
    exit;

  if AFrame.Captured or AFrame.IsMain or AFrame.HasParentRefs or
     AFrame.IsRootObject or Assigned(AFrame.ImportedGlobals) or
     Assigned(AFrame.ImportedTypes) or (AFrame.Chunk.State <> csRunning) then
    exit;

  Locals := AFrame.Chunk.Locals;
  if Locals.LSize < AFrame.BaseLocals then
    exit;

  if FPoolVerify then begin
    Inc(FPoolGives);
    if FPoolGives and 63 = 0 then
      if FGC.ReachableFromRoots(AFrame) then
        raise Exception.Create(TopazMessage(tmFramePoolVerificationFailedAReturnedFrame));
  end;

  if not Assigned(AState.FramePool) then begin
    AState.FramePool := TTopazXFramePool.Create;
    AState.FramePool.Collector := FGC;
    FGC.AddRoot(AState.FramePool);
  end;
  if not AState.FramePool.Give(AFrame) then
    exit;

  for I := Locals.LSize - 1 downto AFrame.BaseLocals do begin
    Locals.L[I].Clear(Locals);
    Locals.L[I].Variable := nil;
  end;
  Locals.LSize := AFrame.BaseLocals;

  ResultVariable := Locals.ResultVariable;
  for I := 0 to AFrame.BaseLocals - 1 do begin
    Candidate := Locals.L[I].Variable;
    if Assigned(Candidate) and (Candidate is TTopazXVariable) then
      if not FPoolVerify and
         ((TTopazXVariable(Candidate).FTyp = FBasicTypes[okLongInt]) or
          (TTopazXVariable(Candidate).FTyp = FBasicTypes[okDouble])) then begin
        if (Candidate <> ResultVariable) and
           Assigned(TTopazXVariable(Candidate).FValue) and
           (TTopazXVariable(Candidate).FValue.FTyp = TTopazXVariable(Candidate).FTyp) then
          TTopazXVariable(Candidate).FExclusive := False
        else
          TTopazXVariable(Candidate).ResetToDefault;
      end else
        TTopazXVariable(Candidate).ClearValue;
  end;
end;

procedure TTopazXVirtualMachine.PerformYIELD(
  var AState: TTopazXVirtualMachineRunState);
begin
  if not AState.IsGenerator then
    InternalRaiseTopazException(AState, recInvalidOperation, []);

  AState.GeneratorValue := InternalGetXObject(AState,
    AState.Code[AState.Position].Destination,
    AState.Code[AState.Position].Modes[msDestination]);
  if AState.PendingException or AState.ControlTransferred then
    exit;
  AState.GeneratorYielded := True;
end;

{$ifdef TOPAZ_PROF}var PA, PB, PC, PCH, PCM: Int64;{$endif}

function CallSiteSlot(const AState: TTopazXVirtualMachineRunState): SizeInt; inline;
begin
  Result := ((PtrUInt(Pointer(AState.Code)) shr 4) xor
    (PtrUInt(AState.Position) * 2654435761)) and (CALL_SITE_CACHE_SIZE - 1);
end;

function CallSiteLookup(AVM: TTopazXVirtualMachine;
  var AState: TTopazXVirtualMachineRunState;
  const AArgs: TTopazXObjectArray;
  out AOverload: TTopazXFunctionOverload): Boolean;
var
  Entry: ^TTopazXCallSiteEntry;
  Frame: TTopazXStackFrame;
  I: SizeInt;
begin
  Result := False;
  AOverload := nil;
  Frame := AState.ActiveStackFrame;
  while Assigned(Frame) and not Frame.IsMain do begin
    if Frame.Captured then
      exit;
    if Frame.IsFunction and not Frame.IsClosure then
      Break;
    Frame := Frame.Parent;
  end;
  Entry := @CallSiteCache[CallSiteSlot(AState)];
  if (Entry^.Version <> TopazLookupVersion) or
     (Entry^.CodeBase <> Pointer(AState.Code)) or
     (Entry^.Position <> AState.Position) or
     (Entry^.VM <> Pointer(AVM)) or
     (Entry^.Module <> AState.CurrentModule) or
     (Entry^.ArgCount <> Length(AArgs)) or
     (Entry^.FrameModule <> AState.ActiveStackFrame.ModuleID) or
     not CompareMem(@Entry^.CallCode, @AState.Code[AState.Position],
       SizeOf(TTopazXVirtualCode)) then
    exit;

  for I := 0 to High(AArgs) do
    if not Assigned(AArgs[I]) or (Pointer(AArgs[I].FTyp) <> Entry^.ArgTypes[I]) then
      exit;

  AOverload := Entry^.Overload;
  Result := Assigned(AOverload);
end;

procedure CallSiteStore(AVM: TTopazXVirtualMachine;
  var AState: TTopazXVirtualMachineRunState;
  const AArgs: TTopazXObjectArray; AOverload: TTopazXFunctionOverload);
var
  Entry: ^TTopazXCallSiteEntry;
  Frame: TTopazXStackFrame;
  I: SizeInt;
begin
  if not Assigned(AOverload) or (Length(AArgs) > CALL_SITE_MAX_ARGS) then
    exit;

  Frame := AState.ActiveStackFrame;
  if not Assigned(Frame) then
    exit;
  while Assigned(Frame) do begin
    if not Frame.IsMain and Frame.Captured then
      exit;
    if Assigned(Frame.ImportedGlobals) and not Frame.IsMain then
      exit;
    if Frame.IsFunction and not Frame.IsClosure then
      Break;
    Frame := Frame.Parent;
  end;
  Frame := AState.ActiveStackFrame;

  if not ((AOverload is TTopazXFunctionInbuiltOverload) or
     (AOverload.ClassType = TTopazXFunctionNativeOverload) or
     ((AOverload is TTopazXFunctionDefaultOverload) and
      TTopazXFunctionDefaultOverload(AOverload).IsSimpleCall(Length(AArgs)))) then
    exit;

  for I := 0 to High(AArgs) do
    if not Assigned(AArgs[I]) or (AArgs[I].ObjectKind = okReference) or
       AArgs[I].FTyp.IsAuto then
      exit;

  Entry := @CallSiteCache[CallSiteSlot(AState)];
  Entry^.VM := Pointer(AVM);
  Entry^.CodeBase := Pointer(AState.Code);
  Entry^.Position := AState.Position;
  Entry^.Module := AState.CurrentModule;
  Entry^.FrameModule := Frame.ModuleID;
  Entry^.Version := TopazLookupVersion;
  Entry^.ArgCount := Length(AArgs);
  Entry^.Overload := AOverload;
  Entry^.CallCode := AState.Code[AState.Position];
  for I := 0 to High(AArgs) do
    Entry^.ArgTypes[I] := Pointer(AArgs[I].FTyp);
end;



{$if defined(CPUX86_64) or defined(CPUAARCH64)}
const
  TOPAZ_LOOP_OBJECT_KINDS: array[lkNone..lkBoolean] of TTopazObjectKind =
    (okNone, okLongInt, okDouble, okBoolean);

type
  PTopazLoopRun = ^TTopazLoopRun;
  TTopazLoopRun = record
    VM: TTopazXVirtualMachine;
    State: ^TTopazXVirtualMachineRunState;
    Loop: TTopazNativeLoop;
    Buffer: array[0..TOPAZ_LOOP_MAX_VARIABLES + TOPAZ_LOOP_MAX_GENERATORS - 1] of Int64;
    Sizes: array[0..23] of SizeInt;
    Synced, Broken: Boolean;
    Generators: array[0..TOPAZ_LOOP_MAX_GENERATORS - 1,
      0..TOPAZ_GENERATOR_QWORDS - 1] of Int64;
  end;

threadvar
  TopazNativeCaller: TTopazXVirtualMachine;
  TopazNativeTask: TTopazAsyncTask;
  TopazNativeMayYield: Boolean;
  TopazLoopRun: PTopazLoopRun;

function TopazLoadLoopVariables(var ARun: TTopazLoopRun): Boolean;
var
  Variables: array[0..23] of TTopazXAnyVariable;
  Data: TTopazXTypeArrayData;
  ElementType, Typ: TTopazXType;
  Value: TTopazXObject;
  Loop: TTopazNativeLoop;
  Kind, K: TTopazLoopKind;
  ReadOnly: Boolean;
  I, J: SizeInt;
begin
  Result := False;
  Loop := ARun.Loop;
  for I := 0 to High(Loop.Variables) do begin
    if Loop.Variables[I].Mode = rmLocal then
      Variables[I] := ARun.VM.FastLocalVariable(ARun.State^, Loop.Variables[I].ID)
    else
      Variables[I] := ARun.VM.InternalGetVarConst(ARun.State^,
        Loop.Variables[I].ID, False);
    if ARun.State^.PendingException or ARun.State^.ControlTransferred or
       not Assigned(Variables[I]) then
      exit;
    for J := 0 to I - 1 do
      if Variables[J] = Variables[I] then
        exit;

    Value := nil;
    Typ := nil;
    ReadOnly := Variables[I].ClassType = TTopazXConstant;
    if Variables[I].ClassType = TTopazXVariable then begin
      Typ := TTopazXVariable(Variables[I]).FTyp;
      Value := TTopazXVariable(Variables[I]).Value;
    end else if ReadOnly and TTopazXConstant(Variables[I]).Initialized then begin
      Typ := TTopazXConstant(Variables[I]).Typ;
      Value := TTopazXConstant(Variables[I]).Value;
    end;
    if not Assigned(Value) or not Assigned(Value.FData) or (Value.FTyp <> Typ) or
       (ReadOnly and Loop.Variables[I].Written) then
      exit;

    Kind := lkNone;
    for K := lkInteger to lkBoolean do
      if Typ = ARun.VM.FBasicTypes[TOPAZ_LOOP_OBJECT_KINDS[K]] then
        Kind := K;
    Data := nil;
    if (Typ.ClassType = TTopazXTypeArray) and Assigned(Value.TypData) then begin
      Data := TTopazXTypeArrayData(Value.TypData);
      ElementType := TTopazXTypeArray(Typ).ArrayType;
      if Data.CanAppendValue then
        if ElementType = ARun.VM.FBasicTypes[okLongInt] then
          Kind := lkIntegerArray
        else if ElementType = ARun.VM.FBasicTypes[okDouble] then
          Kind := lkDoubleArray;
    end;
    if Kind = lkNone then
      exit;
    if not Loop.Compiled then begin
      Loop.Variables[I].Kind := Kind;
      Loop.Variables[I].ReadOnly := ReadOnly;
    end else if (Loop.Variables[I].Kind <> Kind) or
       (Loop.Variables[I].ReadOnly <> ReadOnly) then
      exit;

    Loop.Variables[I].Value := Pointer(Value);
    case Kind of
      lkInteger: ARun.Buffer[I] := PLongInt(Value.FData)^;
      lkDouble: ARun.Buffer[I] := PInt64(Value.FData)^;
      lkIntegerArray, lkDoubleArray: begin
        ARun.Buffer[I] := Int64(PtrUInt(Data));
        ARun.Sizes[I] := Data.Size;
      end;
      else ARun.Buffer[I] := Ord(PBoolean(Value.FData)^);
    end;
  end;
  Result := True;
end;

function TopazStoreLoopVariables(var ARun: TTopazLoopRun): Boolean;
var
  I: SizeInt;
begin
  Result := False;
  for I := 0 to High(ARun.Loop.Variables) do
    if ARun.Loop.Variables[I].Written then
      if not ARun.VM.TryStoreUnboxedToVariable(ARun.State^,
        ARun.Loop.Variables[I].ID, ARun.Loop.Variables[I].Mode,
        TOPAZ_LOOP_OBJECT_KINDS[ARun.Loop.Variables[I].Kind],
        QWord(ARun.Buffer[I])) then
        exit;
  Result := True;
end;

function TopazNativeStopRequested: Boolean;
begin
  Result := KeyboardInterrupted or
    (Assigned(TopazNativeCaller) and TopazNativeCaller.FExecutionStopped) or
    (Assigned(TopazNativeTask) and TopazNativeTask.CancellationRequested);
end;

procedure TopazNativeWaitUnlocked(AVM: TTopazXVirtualMachine);
var
  Depth: SizeInt;
  Start: QWord;
begin
  Depth := AVM.SuspendInstructionLock;
  try
    Start := GetTickCount64;
    repeat
      TThread.Yield;
    until (TopazLockWaiters <= 0) or (GetTickCount64 - Start >= 2);
    while AVM.FExecutionPaused and not AVM.FExecutionStopped and
      not KeyboardInterrupted do
      AVM.FExecutionControlEvent.WaitFor(50);
  finally
    AVM.ResumeInstructionLock(Depth);
  end;
end;

function TopazRunGenerator(AVM: TTopazXVirtualMachine; ATask: TTopazAsyncTask;
  AAddress, ASlots: Pointer): SizeInt;
var
  PreviousCaller: TTopazXVirtualMachine;
  PreviousTask: TTopazAsyncTask;
  PreviousLoop: PTopazLoopRun;
  PreviousYield: Boolean;
begin
  PreviousCaller := TopazNativeCaller;
  PreviousTask := TopazNativeTask;
  PreviousLoop := TopazLoopRun;
  PreviousYield := TopazNativeMayYield;
  TopazNativeCaller := AVM;
  TopazNativeTask := ATask;
  TopazLoopRun := nil;
  TopazNativeMayYield := True;
  Topaz.JIT.ResetNativeRuntimeError;
  CallTopazNativeInteger(AAddress, ASlots, 0);
  TopazNativeCaller := PreviousCaller;
  TopazNativeTask := PreviousTask;
  TopazLoopRun := PreviousLoop;
  TopazNativeMayYield := PreviousYield;
  Result := Topaz.JIT.ConsumeNativeRuntimeError;
end;

procedure TopazNativeYield;
begin
  if TopazNativeMayYield and Assigned(TopazNativeCaller) and
     not Assigned(TopazLoopRun) and (TopazLockWaiters > 0) then
    try
      TopazNativeWaitUnlocked(TopazNativeCaller);
    except
      on E: Exception do Topaz.JIT.SetNativeInterrupted;
    end;
end;

procedure TopazNativeInterruptPoll(AFrame: PByte);
begin
  if TopazNativeStopRequested then begin
    Topaz.JIT.SetNativeInterrupted;
    exit;
  end;
  if not Assigned(TopazNativeCaller) or Assigned(TopazLoopRun) then
    exit;
  if TopazNativeMayYield then begin
    if (TopazLockWaiters > 0) or TopazNativeCaller.FExecutionPaused then
      try
        TopazNativeWaitUnlocked(TopazNativeCaller);
      except
        on E: Exception do Topaz.JIT.SetNativeInterrupted;
      end;
    if TopazNativeStopRequested then
      Topaz.JIT.SetNativeInterrupted;
  end else if TopazNativeCaller.FExecutionPaused then
    Topaz.JIT.SetNativeInterrupted;
end;

procedure TopazNativeLoopPoll(AFrame: PByte);
var
  Run: PTopazLoopRun;
  I: SizeInt;
begin
  Run := TopazLoopRun;
  if not Assigned(Run) then
    exit;
  if TopazNativeStopRequested then begin
    Topaz.JIT.SetNativeInterrupted;
    exit;
  end;
  if (TopazLockWaiters <= 0) and not Run^.VM.FExecutionPaused then
    exit;
  try
    for I := 0 to High(Run^.Loop.Variables) do
      Run^.Buffer[I] := PInt64(AFrame + Run^.Loop.Variables[I].FrameOffset)^;
    Run^.Synced := True;
    if not TopazStoreLoopVariables(Run^) then begin
      Run^.Broken := True;
      Topaz.JIT.SetNativeInterrupted;
      exit;
    end;
    TopazNativeWaitUnlocked(Run^.VM);
    if not TopazLoadLoopVariables(Run^) then begin
      Run^.Broken := True;
      Topaz.JIT.SetNativeInterrupted;
      exit;
    end;
    for I := 0 to High(Run^.Loop.Variables) do
      PInt64(AFrame + Run^.Loop.Variables[I].FrameOffset)^ := Run^.Buffer[I];
    if TopazNativeStopRequested then
      Topaz.JIT.SetNativeInterrupted;
  except
    on E: Exception do begin
      Run^.Broken := True;
      Topaz.JIT.SetNativeInterrupted;
    end;
  end;
end;

function TopazNativeArrayAddInteger(AData: TTopazXTypeArrayData;
  AValue: Int64): Int64;
begin
  Result := 0;
  try
    AData.AppendValue(AValue);
  except
    on E: Exception do Topaz.JIT.SetNativeIndexError;
  end;
end;

function TopazNativeArrayAddDouble(AData: TTopazXTypeArrayData;
  AValue: Double): Int64;
begin
  Result := 0;
  try
    AData.AppendValue(PInt64(@AValue)^);
  except
    on E: Exception do Topaz.JIT.SetNativeIndexError;
  end;
end;

function TopazNativeArraySize(AData: TTopazXTypeArrayData): Int64;
begin
  Result := AData.Size;
end;

function TopazNativeArrayInt32(AData: TTopazXTypeArrayData; AIndex: Int64): Int64;
var
  Item: TTopazXObject;
  Bits: Int64;
begin
  if AData.TryReadDense(AIndex, Bits) then
    exit(LongInt(Bits));
  Item := AData.GetElement(AIndex);
  if Assigned(Item) and Assigned(Item.FData) then
    exit(PLongInt(Item.FData)^);
  Topaz.JIT.SetNativeIndexError;
  Result := 0;
end;

function TopazNativeArrayDouble(AData: TTopazXTypeArrayData; AIndex: Int64): Double;
var
  Item: TTopazXObject;
  Bits: Int64;
begin
  if AData.TryReadDense(AIndex, Bits) then
    exit(PDouble(@Bits)^);
  Item := AData.GetElement(AIndex);
  if Assigned(Item) and Assigned(Item.FData) then
    exit(PDouble(Item.FData)^);
  Topaz.JIT.SetNativeIndexError;
  Result := 0;
end;
{$endif}

{$if defined(CPUX86_64) or defined(CPUAARCH64)}
function TopazInvokeCompiled(AVM: TTopazXVirtualMachine;
  AOverload: TTopazXFunctionOverload; const AArgs: TTopazXObjectArray;
  ATask: TTopazAsyncTask; out AReturnType: TTopazXType; out ABits: QWord;
  out AErrorCode: SizeInt): Boolean;
var
  Address: Pointer;
  Prototype: PTopazFunctionPrototype;
  Slots: array[0..3] of Int64;
  FloatMask: UInt32;
  I: SizeInt;
  ParamType: TTopazXType;
  FloatResult: Double;
  PreviousCaller: TTopazXVirtualMachine;
  PreviousTask: TTopazAsyncTask;
  PreviousLoop: PTopazLoopRun;
  PreviousYield, ScalarOnly: Boolean;
begin
  AReturnType := nil;
  ABits := 0;
  AErrorCode := 0;
  Result := False;
  if AOverload.ClassType = TTopazXFunctionNativeOverload then
    Address := TTopazXFunctionNativeOverload(AOverload).FFuncHandle
  else if AOverload.ClassType = TTopazXFunctionDefaultOverload then
    Address := TTopazXFunctionDefaultOverload(AOverload).FCPUAddress
  else
    exit;
  if not Assigned(Address) or not AVM.FFastCalls or
     AVM.FExecutionPaused or AVM.FExecutionStopped then
    exit;

  Prototype := @AOverload.FPrototype;
  if (Length(AArgs) > 4) or
     (Length(AArgs) <> Length(Prototype^.Params.Properties)) then
    exit;
  AReturnType := TTopazXType(Prototype^.ReturnXType);
  if not ((AReturnType = AVM.FBasicTypes[okLongInt]) or
     (AReturnType = AVM.FBasicTypes[okDouble]) or
     (AReturnType = AVM.FBasicTypes[okInt64]) or
     (AReturnType = AVM.FBasicTypes[okBoolean])) then
    exit;

  FillChar(Slots, SizeOf(Slots), 0);
  FloatMask := 0;
  for I := 0 to High(AArgs) do begin
    if TTopazXType(Prototype^.Params.Properties[I].XType) = AVM.FBasicTypes[okDouble] then
      FloatMask := FloatMask or (UInt32(1) shl I);
    ParamType := TTopazXType(Prototype^.Params.Properties[I].XType);
    if not (Prototype^.Params.Properties[I].RefType in [prfDefault, prfConst]) or
       not Assigned(AArgs[I]) or (AArgs[I].FTyp <> ParamType) or
       not Assigned(AArgs[I].FData) then
      exit;
    if ParamType = AVM.FBasicTypes[okLongInt] then
      Slots[I] := PLongInt(AArgs[I].FData)^
    else if (ParamType = AVM.FBasicTypes[okDouble]) or
       (ParamType = AVM.FBasicTypes[okInt64]) then
      Slots[I] := PInt64(AArgs[I].FData)^
    else if ParamType = AVM.FBasicTypes[okBoolean] then
      Slots[I] := Ord(PBoolean(AArgs[I].FData)^)
    else if (AOverload.ClassType = TTopazXFunctionDefaultOverload) and
       (ParamType.WithoutAlias is TTopazXTypeArray) and
       ((TTopazXTypeArray(ParamType.WithoutAlias).FArrayType = AVM.FBasicTypes[okLongInt]) or
        (TTopazXTypeArray(ParamType.WithoutAlias).FArrayType = AVM.FBasicTypes[okDouble])) then
      Slots[I] := Int64(PtrUInt(Pointer(AArgs[I].TypData)))
    else
      exit;
  end;

  if (AOverload.ClassType = TTopazXFunctionDefaultOverload) and
     TTopazXFunctionDefaultOverload(AOverload).FCPUAuto and
     Assigned(AVM.FOnBreakpoint) then
    exit;

  ScalarOnly := True;
  for I := 0 to High(AArgs) do
    if (AArgs[I].FTyp <> AVM.FBasicTypes[okLongInt]) and
       (AArgs[I].FTyp <> AVM.FBasicTypes[okDouble]) and
       (AArgs[I].FTyp <> AVM.FBasicTypes[okInt64]) and
       (AArgs[I].FTyp <> AVM.FBasicTypes[okBoolean]) then
      ScalarOnly := False;

  PreviousCaller := TopazNativeCaller;
  PreviousTask := TopazNativeTask;
  PreviousLoop := TopazLoopRun;
  PreviousYield := TopazNativeMayYield;
  TopazNativeCaller := AVM;
  TopazNativeTask := ATask;
  TopazLoopRun := nil;
  TopazNativeMayYield := ScalarOnly;
  Topaz.JIT.ResetNativeRuntimeError;
  if AReturnType = AVM.FBasicTypes[okDouble] then begin
    FloatResult := CallTopazNativeFloat(Address, @Slots[0], FloatMask);
    ABits := PQWord(@FloatResult)^;
  end else
    ABits := QWord(CallTopazNativeInteger(Address, @Slots[0], FloatMask));
  TopazNativeCaller := PreviousCaller;
  TopazNativeTask := PreviousTask;
  TopazLoopRun := PreviousLoop;
  TopazNativeMayYield := PreviousYield;
  AErrorCode := Topaz.JIT.ConsumeNativeRuntimeError;
  Result := True;
end;

{$endif}

function TTopazXVirtualMachine.TryDirectNativeCall(
  var AState: TTopazXVirtualMachineRunState;
  AOverload: TTopazXFunctionOverload; const AArgs: TTopazXObjectArray): Boolean;
{$if defined(CPUX86_64) or defined(CPUAARCH64)}
var
  ErrorCode: SizeInt;
  ReturnType: TTopazXType;
  Bits: QWord;
  Obj: TTopazXObject;
  CallName, ErrorClass, ErrorMessage: UnicodeString;
begin
  Result := False;
  if fpfAsync in AOverload.FPrototype.Flags then
    exit;
  if not TopazInvokeCompiled(Self, AOverload, AArgs, AState.AsyncTask,
    ReturnType, Bits, ErrorCode) then
    exit;
  Result := True;
  if ErrorCode <> 0 then begin
    if (AOverload.ClassType = TTopazXFunctionDefaultOverload) and
       TTopazXFunctionDefaultOverload(AOverload).FCPUAuto and
       (ErrorCode and TOPAZ_NATIVE_ERROR_WRITTEN = 0) then begin
      if (ErrorCode <> TOPAZ_NATIVE_ERROR_INTERRUPTED) and
         (ErrorCode <> TOPAZ_NATIVE_ERROR_NOT_APPLICABLE) then
        TTopazXFunctionDefaultOverload(AOverload).FCPUAddress := nil;
      Result := False;
      exit;
    end;
    ErrorCode := ErrorCode and not TOPAZ_NATIVE_ERROR_WRITTEN;
    if AOverload is TTopazXFunctionNativeOverload then
      CallName := TTopazXFunctionNativeOverload(AOverload).FuncName
    else
      CallName := 'Kernel';
    case ErrorCode of
      TOPAZ_NATIVE_ERROR_DIVIDE_BY_ZERO: begin
        ErrorClass := 'EDivByZero';
        ErrorMessage := TopazMessage(tmDivisionByZero2);
      end;
      TOPAZ_NATIVE_ERROR_STACK_OVERFLOW: begin
        ErrorClass := 'EStackOverflow';
        ErrorMessage := TopazMessage(tmNativeRecursionIsTooDeep);
      end;
      TOPAZ_NATIVE_ERROR_INTERRUPTED: begin
        ErrorClass := 'EInterrupt';
        ErrorMessage := TopazMessage(tmExecutionWasInterrupted);
      end;
      TOPAZ_NATIVE_ERROR_INDEX: begin
        ErrorClass := 'ERangeError';
        ErrorMessage := TopazMessage(tmArrayIndexIsOutOfRange);
      end;
      TOPAZ_NATIVE_ERROR_RANGE: begin
        ErrorClass := 'ERangeError';
        ErrorMessage := TopazMessage(tmSignedIntegerResultIsOutOfRange);
      end;
      else begin
        ErrorClass := 'EInvalidOperation';
        ErrorMessage := TopazMessage(tmInvalidScalarOperation);
      end;
    end;
    InternalRaiseTopazException(AState, recFunctionCall,
      [CallName, ErrorClass, ErrorMessage]);
    exit;
  end;

  if (AState.Code[AState.Position].Modes[msDestination] = rmRegister) and
     not AState.Code[AState.Position].StoredAsArgument then begin
    if ReturnType = FBasicTypes[okLongInt] then begin
      AState.Registers.SetUnboxedInteger(
        AState.ActiveStackFrame.Chunk.RegistersOffset +
        AState.Code[AState.Position].Destination, okLongInt, LongWord(Bits));
      exit;
    end;
    if ReturnType = FBasicTypes[okDouble] then begin
      AState.Registers.SetUnboxedInteger(
        AState.ActiveStackFrame.Chunk.RegistersOffset +
        AState.Code[AState.Position].Destination, okDouble, Bits);
      exit;
    end;
  end;

  Obj := TTopazXObject.Create(ReturnType);
  if ReturnType = FBasicTypes[okLongInt] then
    PLongInt(Obj.FData)^ := LongInt(Bits)
  else if ReturnType = FBasicTypes[okBoolean] then
    PBoolean(Obj.FData)^ := Bits <> 0
  else
    PQWord(Obj.FData)^ := Bits;
  FGC.AddRoot(Obj);
  try
    InternalSetXObject(AState, AState.Code[AState.Position].Destination,
      AState.Code[AState.Position].Modes[msDestination], Obj);
    InternalStoreXObjectAsArgument(AState,
      AState.Code[AState.Position].StoredAsArgument, Obj);
  finally
    FGC.RemoveRoot(Obj);
  end;
end;
{$else}
begin
  Result := False;
end;
{$endif}

type
  TTopazNativeLoopResolver = class
  public
    VM: TTopazXVirtualMachine;
    State: ^TTopazXVirtualMachineRunState;
    Loop: TTopazNativeLoop;
    function Resolve(var ACallee: TTopazLoopCallee): Boolean;
  end;

function TTopazNativeLoopResolver.Resolve(var ACallee: TTopazLoopCallee): Boolean;
const
  OBJECT_KINDS: array[lkNone..lkBoolean] of TTopazObjectKind =
    (okNone, okLongInt, okDouble, okBoolean);
var
  Args: TTopazXObjectArray = nil;
  Overload: TTopazXFunctionOverload = nil;
  NameHash: UInt32;
  ReturnType: TTopazXType;
  K: TTopazLoopKind;
  ParamType, ElementType: TTopazXType;
  I: SizeInt;
begin
  Result := False;
  NameHash := Hash(ACallee.Name);
  if Assigned(VM.GetType(State^.CurrentModule, NameHash)) then
    exit;


  SetLength(Args, Length(ACallee.Params));
  try
    for I := 0 to High(Args) do
      if ACallee.Params[I] in [lkIntegerArray, lkDoubleArray] then
        Args[I] := TTopazXObject(Loop.Variables[ACallee.Sources[I]].Value)
      else
        Args[I] := TTopazXObject.Create(
          VM.FBasicTypes[OBJECT_KINDS[ACallee.Params[I]]]);
    VM.InternalFindFunction(State^, NameHash, Args, Overload);
  finally
    for I := 0 to High(Args) do
      if not (ACallee.Params[I] in [lkIntegerArray, lkDoubleArray]) then
        Args[I].Free;
  end;

  if not Assigned(Overload) or (fpfAsync in Overload.FPrototype.Flags) or
     (ACallee.Generator <> (fpfGenerator in Overload.FPrototype.Flags)) then
    exit;
  if ACallee.Generator and (Overload.ClassType = TTopazXFunctionGeneratorOverload) then
    ACallee.Address := TTopazXFunctionGeneratorOverload(Overload).FCPUAddress
  else if Overload.ClassType = TTopazXFunctionNativeOverload then
    ACallee.Address := TTopazXFunctionNativeOverload(Overload).FFuncHandle
  else if Overload.ClassType = TTopazXFunctionDefaultOverload then
    ACallee.Address := TTopazXFunctionDefaultOverload(Overload).FCPUAddress
  else
    exit;
  if not Assigned(ACallee.Address) or
     (Length(Overload.FPrototype.Params.Properties) <> Length(ACallee.Params)) then
    exit;

  for I := 0 to High(ACallee.Params) do begin
    if not (Overload.FPrototype.Params.Properties[I].RefType in [prfDefault, prfConst]) then
      exit;
    ParamType := TTopazXType(Overload.FPrototype.Params.Properties[I].XType);
    if ACallee.Params[I] in [lkIntegerArray, lkDoubleArray] then begin
      if not ACallee.Generator or (ParamType.ClassType <> TTopazXTypeArray) then
        exit;
      if ACallee.Params[I] = lkIntegerArray then
        ElementType := VM.FBasicTypes[okLongInt]
      else
        ElementType := VM.FBasicTypes[okDouble];
      if TTopazXTypeArray(ParamType).ArrayType <> ElementType then
        exit;
    end else if ParamType <> VM.FBasicTypes[OBJECT_KINDS[ACallee.Params[I]]] then
      exit;
  end;

  ReturnType := TTopazXType(Overload.FPrototype.ReturnXType);
  ACallee.ReturnKind := lkNone;
  for K := lkInteger to lkBoolean do
    if ReturnType = VM.FBasicTypes[OBJECT_KINDS[K]] then
      ACallee.ReturnKind := K;
  Result := ACallee.ReturnKind <> lkNone;
end;

procedure TTopazXVirtualMachine.PerformLOOPNATIVE(
  var AState: TTopazXVirtualMachineRunState);
{$if defined(CPUX86_64) or defined(CPUAARCH64)}
var
  LoopRun: TTopazLoopRun;
  Slots: array[0..3] of Int64;
  Loop: TTopazNativeLoop;
  Resolver: TTopazNativeLoopResolver;
  Callee: TTopazLoopCallee;
  PreviousRun: PTopazLoopRun;
  PreviousYield: Boolean;
  I, ErrorCode, ExitPosition: SizeInt;
begin
  Loop := TTopazNativeLoop(Pointer(PtrUInt(AState.Code[AState.Position].Source.Immediate)));
  ExitPosition := AState.Code[AState.Position].Destination;
  if Loop.Disabled or not FFastCalls or Assigned(FOnBreakpoint) or
     FExecutionPaused or FExecutionStopped then
    exit;

  LoopRun.VM := Self;
  LoopRun.State := @AState;
  LoopRun.Loop := Loop;
  LoopRun.Synced := False;
  LoopRun.Broken := False;
  if not TopazLoadLoopVariables(LoopRun) then
    exit;

  Resolver := TTopazNativeLoopResolver.Create;
  try
    Resolver.VM := Self;
    Resolver.State := @AState;
    Resolver.Loop := Loop;
    if not Loop.Compiled then begin
      if not CompileTopazNativeLoop(Self, Loop, @Resolver.Resolve) then begin
        Loop.Disabled := True;
        FreeAndNil(Loop.Statement);
        exit;
      end;
      Loop.Compiled := True;
      FreeAndNil(Loop.Statement);
    end else
      for I := 0 to High(Loop.Callees) do begin
        Callee := Loop.Callees[I];
        if not Resolver.Resolve(Callee) or
           (Callee.Address <> Loop.Callees[I].Address) or
           (Callee.ReturnKind <> Loop.Callees[I].ReturnKind) then
          exit;
      end;
  finally
    Resolver.Free;
  end;

  for I := 0 to TOPAZ_LOOP_MAX_GENERATORS - 1 do
    LoopRun.Buffer[TOPAZ_LOOP_MAX_VARIABLES + I] :=
      Int64(PtrUInt(@LoopRun.Generators[I, 0]));
  PreviousRun := TopazLoopRun;
  PreviousYield := TopazNativeMayYield;
  TopazNativeCaller := Self;
  TopazNativeTask := AState.AsyncTask;
  TopazLoopRun := @LoopRun;
  TopazNativeMayYield := False;
  Topaz.JIT.ResetNativeRuntimeError;
  FillChar(Slots, SizeOf(Slots), 0);
  Slots[0] := Int64(PtrUInt(@LoopRun.Buffer[0]));
  CallTopazNativeInteger(Loop.Code, @Slots[0], 0);
  TopazNativeCaller := nil;
  TopazNativeTask := nil;
  TopazLoopRun := PreviousRun;
  TopazNativeMayYield := PreviousYield;
  ErrorCode := Topaz.JIT.ConsumeNativeRuntimeError;

  if (ErrorCode <> 0) and not LoopRun.Synced then begin
    if ErrorCode <> TOPAZ_NATIVE_ERROR_INTERRUPTED then
      Loop.Disabled := True;
    for I := High(Loop.Variables) downto 0 do
      if Loop.Variables[I].Kind in [lkIntegerArray, lkDoubleArray] then
        TTopazXTypeArrayData(Pointer(PtrUInt(LoopRun.Buffer[I]))).Truncate(LoopRun.Sizes[I]);
    exit;
  end;

  if LoopRun.Broken or not TopazStoreLoopVariables(LoopRun) then
    InternalRaiseTopazException(AState, recInvalidOperation, []);

  case ErrorCode of
    0: AState.Position := ExitPosition - 1;
    TOPAZ_NATIVE_ERROR_DIVIDE_BY_ZERO:
      raise EDivByZero.Create(TopazMessage(tmDivisionByZero));
    TOPAZ_NATIVE_ERROR_STACK_OVERFLOW:
      raise EStackOverflow.Create(TopazMessage(tmNativeRecursionIsTooDeep));
    TOPAZ_NATIVE_ERROR_INDEX:
      InternalRaiseTopazException(AState, recFunctionCallInside, ['ARRAY[INDEX]']);
    TOPAZ_NATIVE_ERROR_RANGE:
      raise ERangeError.Create(TopazMessage(tmSignedIntegerResultIsOutOfRange));
    TOPAZ_NATIVE_ERROR_INTERRUPTED: begin
      if Assigned(AState.AsyncTask) and AState.AsyncTask.CancellationRequested then
        InternalRaiseAsyncTaskCancelled;
      if KeyboardInterrupted then
        CancelKeyboardInterrupt;
      InternalRaiseTopazException(AState, recKeyboardInterrupt, []);
    end;
    else raise EInvalidOp.Create(TopazMessage(tmInvalidScalarOperation));
  end;
end;
{$else}
begin
end;
{$endif}

procedure TTopazXVirtualMachine.PerformCALL(
  var AState: TTopazXVirtualMachineRunState);
var
  OwnModule: TTopazXModule;
  Args: TTopazXObjectArray = nil;
  FuncOvld: TTopazXFunctionOverload = nil;
  Obj: TTopazXObject = nil;
  TypPtr: Pointer = nil;
  EvTyp: TTopazXTypeEvent = nil;
  ReceiverRemoved: Boolean = False;
  CacheHit: Boolean = False;
  {$ifdef TOPAZ_PROF}PT0, PT1, PT2, PT3: Int64;{$endif}

  procedure CreateTypeInstance(ATyp: TTopazXType);
  begin
    Obj := TTopazXObject.New(Self, ATyp);
    if Obj.CoreObjectKind in [okRecord, okUnion] then
      TTopazXTypeRecord(Obj.Typ.WithoutAlias).Construct(Obj);
  end;

  procedure TryEventCall;
  begin
    if (AState.Code[AState.Position].Metadata <> 0) and
       not ReceiverRemoved and (Length(Args) > 0) then
      Delete(Args, 0, 1);
    EvTyp := TTopazXTypeEvent(Obj.Typ.WithoutAlias);
    if EvTyp.IsCompatibile(Args) then
      EvTyp.Invoke(Obj, @AState, Args)
    else
      EvTyp := nil;
  end;

  procedure ReportInvalidCall;
  var
    I, J: SizeInt;
    CallName, Actual, Expected, Signature: UnicodeString;
    Overloads: TTopazXFunctionOverloads;
  begin
    CallName := '<expression>';
    Actual := '';
    Expected := '';
    if AState.Code[AState.Position].Modes[msFirstSource] = rmReference then
      CallName := TTopazXEmitter(AState.Emmiter).GetName(
        AState.Code[AState.Position].Source.First);
    for I := 0 to High(Args) do begin
      if I > 0 then Actual += ', ';
      if Assigned(Args[I]) then Actual += Args[I].TargetType.Name
      else Actual += 'nil';
    end;
    if Assigned(Obj) and (Obj.CoreObjectKind = okFunctionOverloads) and
       Assigned(Obj.Data) then begin
      Overloads := TTopazXFunctionOverloads(Obj.Data);
      for I := 0 to Overloads.Count - 1 do begin
        if Overloads[I] is TTopazXFunctionInbuiltOverload then
          CallName := TTopazXFunctionInbuiltOverload(Overloads[I]).Name;
        Signature := '(';
        for J := 0 to High(Overloads[I].Prototype.Params.Properties) do begin
          if J > 0 then Signature += ', ';
          Signature += TTopazXType(Overloads[I].Prototype.Params.Properties[J].XType).Name;
        end;
        Signature += ')';
        if Expected <> '' then Expected += ' or ';
        Expected += Signature;
      end;
    end;
    InternalRaiseTopazException(AState, recFunctionCall,
      [CallName, 'InvalidFunctionCall', 
          TopazMessage(tmArgumentsExpected, [Actual, Expected])]);
  end;

begin
  {$ifdef TOPAZ_PROF}PT1 := 0; PT2 := 0; QueryPerformanceCounter(PT0);{$endif}
  AState.Registers.A.Release(AState.Code[AState.Position].Source.Second, Args);

  if (Length(Args) > 0) and not Args[0].IsArgumentStoreable then begin
    ReceiverRemoved := True;
    Delete(Args, 0, 1);
  end;

  case AState.Code[AState.Position].Modes[msFirstSource] of
    rmReference: begin
      CacheHit := FFastCalls and
        (AState.Code[AState.Position].Instruction = viCall) and
        CallSiteLookup(Self, AState, Args, FuncOvld);
      if not CacheHit then begin
        TypPtr := nil;
        if AState.ActiveStackFrame.IsFunction and (AState.ActiveStackFrame.ModuleID <> 0) and
           (AState.ActiveStackFrame.ModuleID <> AState.CurrentModule) and
           Modules.FindOnly(AState.ActiveStackFrame.ModuleID, OwnModule) then
          TypPtr := OwnModule.Types.Find(AState.Code[AState.Position].Source.First);
        if not Assigned(TypPtr) then
          TypPtr := GetType(AState.CurrentModule, AState.Code[AState.Position].Source.First);
      end;

      {$ifdef TOPAZ_PROF}if CacheHit then Inc(PCH) else Inc(PCM);{$endif}
      if CacheHit then
      else if Assigned(TypPtr) then begin
        if Length(Args) = 0 then
          CreateTypeInstance(TTopazXType(TypPtr))
        else if (AState.Code[AState.Position].Instruction = viMapCall) or
          (Length(Args) <> 1) or
          not Args[0].PerformCast(TTopazXType(TypPtr), Obj) then
          InternalRaiseTopazException(AState, recInvalidTypeCast, [TTopazXType(TypPtr).Name]);

        InternalSetXObject(AState, AState.Code[AState.Position].Destination, AState.Code[AState.Position].Modes[msDestination], Obj);
        InternalStoreXObjectAsArgument(AState, AState.Code[AState.Position].StoredAsArgument, Obj);
        exit;
      end else if AState.Code[AState.Position].Instruction = viMapCall then begin
        Obj := InternalGetXObject(AState, AState.Code[AState.Position].Source.First, AState.Code[AState.Position].Modes[msFirstSource]);
        if AState.PendingException or AState.ControlTransferred then
          exit;
        FuncOvld := Obj.Typ.GetPropertyIndexer(Obj, True);
      end else begin
        {$ifdef TOPAZ_PROF}QueryPerformanceCounter(PT1);{$endif}
        InternalFindFunction(AState, AState.Code[AState.Position].Source.First, Args, FuncOvld);
        {$ifdef TOPAZ_PROF}QueryPerformanceCounter(PT2);{$endif}
        if FFastCalls and Assigned(FuncOvld) and
           (AState.Code[AState.Position].Instruction = viCall) then
          CallSiteStore(Self, AState, Args, FuncOvld);

        if not Assigned(FuncOvld) then begin
          Obj := InternalGetXObject(AState, AState.Code[AState.Position].Source.First, AState.Code[AState.Position].Modes[msFirstSource]);
          if AState.PendingException or AState.ControlTransferred then
            exit;
          case Obj.CoreObjectKind of
            okType: begin
              TypPtr := Obj.Data;
              if Length(Args) = 0 then
                CreateTypeInstance(TTopazXType(TypPtr))
              else if (AState.Code[AState.Position].Instruction = viMapCall) or
                (Length(Args) <> 1) or
                not Args[0].PerformCast(TTopazXType(TypPtr), Obj) then
                InternalRaiseTopazException(AState, recInvalidTypeCast,
                  [TTopazXType(TypPtr).Name]);
              InternalSetXObject(AState, AState.Code[AState.Position].Destination,
                AState.Code[AState.Position].Modes[msDestination], Obj);
              InternalStoreXObjectAsArgument(AState,
                AState.Code[AState.Position].StoredAsArgument, Obj);
              exit;
            end;
            okEvent:
              TryEventCall;
          end;
        end;
      end;
    end;
    rmRegister, rmLocal: begin
      Obj := InternalGetXObject(AState, AState.Code[AState.Position].Source.First, AState.Code[AState.Position].Modes[msFirstSource]);
      if AState.PendingException or AState.ControlTransferred then
        exit;

      if AState.Code[AState.Position].Instruction = viMapCall then
        FuncOvld := Obj.Typ.GetPropertyIndexer(Obj, True)
      else case Obj.CoreObjectKind of
        okType: begin
          CreateTypeInstance(TTopazXType(Obj.Data));

          InternalSetXObject(AState, AState.Code[AState.Position].Destination, AState.Code[AState.Position].Modes[msDestination], Obj);
          InternalStoreXObjectAsArgument(AState, AState.Code[AState.Position].StoredAsArgument, Obj);

          exit;
        end;
        okFunctionOverloads:
          FuncOvld := TTopazXFunctionOverloads(Obj.FData).Get(Args);
        okEvent:
          TryEventCall;
      end;
    end;
  end;

  if not Assigned(EvTyp) and not Assigned(FuncOvld) then begin
    ReportInvalidCall;
    exit;
  end;

  if not Assigned(EvTyp) then
    if Assigned(FuncOvld) and
       (fpfConstructor in FuncOvld.Prototype.Flags) then begin
      if (Length(Args) = 0) or (Args[0].Typ.Kind <> okType) or
         not (TObject(Args[0].Data) is TTopazXTypeComponent) then
        InternalRaiseTopazException(AState, recInvalidFunctionCall, []);

      Obj := TTopazXObject.New(Self, TTopazXType(Args[0].Data));
      Args[0] := Obj;
      InternalSetXObject(AState, AState.Code[AState.Position].Destination,
        AState.Code[AState.Position].Modes[msDestination], Obj);
      if AState.PendingException or AState.ControlTransferred then
        exit;
      InternalStoreXObjectAsArgument(AState,
        AState.Code[AState.Position].StoredAsArgument, Obj);
      InternalCallOverload(AState, FuncOvld, Args, False, False);
    end else if not Assigned(FuncOvld) or
       not TryDirectNativeCall(AState, FuncOvld, Args) then
      InternalCallOverload(AState, FuncOvld, Args, False);
  {$ifdef TOPAZ_PROF}QueryPerformanceCounter(PT3); if PT1 <> 0 then begin Inc(PA, PT1-PT0); Inc(PB, PT2-PT1); Inc(PC, PT3-PT2); end;{$endif}
end;

procedure TTopazXVirtualMachine.PerformFUNCDECL(
  var AState: TTopazXVirtualMachineRunState);
var
  Chunk: TTopazXChunk;
  VarFunc: TTopazXAnyVariable = nil;
  Funcs: TTopazXFunction absolute VarFunc;
  FuncOvld: TTopazXFunctionOverload = nil;
  PName: PTopazSourceString = nil;
  LibraryName, SourceRelativeLibraryName: UnicodeString;
  Proto: TTopazFunctionPrototype;
begin
  Chunk := AState.ActiveStackFrame.Chunk;

  if not Chunk.Locals.Find(AState.Code[AState.Position].Destination, VarFunc) then begin
    VarFunc := TTopazXFunction.Create(TTopazXEmitter(AState.Emmiter).GetName(AState.Code[AState.Position].Destination));
    Chunk.Locals.AddLocal(TTopazXChunkLocal.Create(VarFunc, False));
  end;

  Proto := FunctionPrototype[AState.Code[AState.Position].Source.Immediate]^;

  if Assigned(Funcs.Overloads.Get(Proto.CompareHashCache)) then
    InternalRaiseTopazException(AState, recExistingElement, [Funcs.Name + AState{%H-}.Code{%H-}[AState.Position].Source.Immediate.ToString()]);

  Inc(AState.Position);
  InternalUpdatePosition(AState);

  case AState.Code[AState.Position].Instruction of
    viFuncImpl: begin
      if fpfGenerator in Proto.Flags then
        FuncOvld := TTopazXFunctionGeneratorOverload.Create(
          Copy(AState.Code, AState.Position + 1,
            AState.Code[AState.Position].Source.Immediate),
          AState.CurrentModule)
      else
        FuncOvld := TTopazXFunctionDefaultOverload.Create(
          Copy(AState.Code, AState.Position + 1,
            AState.Code[AState.Position].Source.Immediate),
          AState.CurrentModule);
      AState.Position += AState.Code[AState.Position].Source.Immediate;
      InternalUpdatePosition(AState);
    end;
    viFuncAddr:
      FuncOvld := TTopazXFunctionNativeOverload.Create(
        TTopazXEmitter(AState.Emmiter).GetName(AState.Code[AState.Position].Destination),
        {%H-}Pointer(AState.Code[AState.Position].Source.Immediate)
      );
    viFuncExt: begin
      LibraryName := TTopazXEmitter(AState.Emmiter).GetName(
        AState.Code[AState.Position].Source.First);
      {$IFDEF UNIX}
      LibraryName := StringReplace(LibraryName, '', '/', [rfReplaceAll]);
      {$ENDIF}
      if (LibraryName <> '') and
         (ExtractFileDrive(LibraryName) = '') and
         (LibraryName[1] <> PathDelim) and (LibraryName[1] <> '/') and
         (ExtractFilePath(LibraryName) <> '') then begin
        SourceRelativeLibraryName := ExpandFileName(
          IncludeTrailingPathDelimiter(ExtractFilePath(AState.FileName)) +
          LibraryName);
        if FileExists(SourceRelativeLibraryName) or
           FileExists(SourceRelativeLibraryName + '.' + SharedSuffix) then
          LibraryName := SourceRelativeLibraryName;
      end;
      FuncOvld := TTopazXFunctionExternalOverload.Create(
        TTopazXEmitter(AState.Emmiter).GetName(AState.Code[AState.Position].Source.Second),
        LibraryName,
        (AState.Code[AState.Position].Destination and 1) <> 0,
        (AState.Code[AState.Position].Destination >> 1) and $FF
      );
    end;
    else InternalRaiseTopazException(AState, recInvalidOperation, []);
  end;

  FuncOvld.Prototype := Proto;
  if FuncOvld is TTopazXFunctionDefaultOverload then begin
    AState.ActiveStackFrame.PinChain;
    AState.ActiveStackFrame.Captured := True;
    TTopazXFunctionDefaultOverload(FuncOvld).ClosureFrame :=
      AState.ActiveStackFrame;
  end;

  while (AState.Position + 1 < Length(AState.Code)) and
    (AState.Code[AState.Position + 1].Instruction in
      [viFuncHint, viFuncAttr, viFuncCode, viFuncAddr]) do begin
    Inc(AState.Position);
    case AState.Code[AState.Position].Instruction of
      viFuncHint: begin
        PName := {%H-}PTopazSourceString(AState.Code[AState.Position].Source.Immediate);
        FuncOvld.SetHint(TTopazHintDirectiveKind(AState.Code[AState.Position].Destination), PName^);
      end;
      viFuncAttr:
        with TTopazXObject(PtrUInt(AState.Code[AState.Position].Source.Immediate)) do
          FuncOvld.AddAttribute(TTopazXTypeAttribute(Typ).CloneAttribute(
            TTopazXObject(PtrUInt(AState.Code[AState.Position].Source.Immediate))));
      viFuncCode:
        FuncOvld.InternalCode :=
          PTopazSourceString(PtrUInt(AState.Code[AState.Position].Source.Immediate))^;
      viFuncAddr:
        if FuncOvld is TTopazXFunctionDefaultOverload then begin
          TTopazXFunctionDefaultOverload(FuncOvld).FCPUAddress :=
            {%H-}Pointer(AState.Code[AState.Position].Source.Immediate);
          TTopazXFunctionDefaultOverload(FuncOvld).FCPUAuto :=
            AState.Code[AState.Position].Destination = 1;
        end;
    end;
  end;

  Funcs.Overloads.Add(FuncOvld);
end;

procedure TTopazXVirtualMachine.PerformFUNCIMPL(
  var AState: TTopazXVirtualMachineRunState);
begin
  // in funcdecl
end;

procedure TTopazXVirtualMachine.PerformFUNCADDR(
  var AState: TTopazXVirtualMachineRunState);
begin
  // in funcdecl
end;

procedure TTopazXVirtualMachine.PerformFUNCEXT(
  var AState: TTopazXVirtualMachineRunState);
begin
  // in funcdecl
end;

procedure TTopazXVirtualMachine.PerformFUNCHINT(
  var AState: TTopazXVirtualMachineRunState);
begin
  // in funcdecl
end;

procedure TTopazXVirtualMachine.PerformFUNCATTR(
  var AState: TTopazXVirtualMachineRunState);
begin
  // in funcdecl
end;

procedure TTopazXVirtualMachine.InitInstructionMethods;
begin
  InstructionMethods[viNop] := @PerformNOP;
  InstructionMethods[viPos] := @PerformPOS;
  InstructionMethods[viDoc] := @PerformDOC;
  InstructionMethods[viStore] := @PerformSTORE;
  InstructionMethods[viMov] := @PerformMOV;
  InstructionMethods[viTest] := @PerformTEST;
  InstructionMethods[viTestNil] := @PerformTESTNIL;
  InstructionMethods[viTestShortCircuit] := @PerformTESTSHORTCIRCUIT;
  InstructionMethods[viVar] := @PerformVARCONST;
  InstructionMethods[viConst] := @PerformVARCONST;
  InstructionMethods[viAutoVar] := @PerformAUTOVARCONST;
  InstructionMethods[viAutoConst] := @PerformAUTOVARCONST;
  InstructionMethods[viPlus] := @PerformOPU;
  InstructionMethods[viMinus] := @PerformOPU;
  InstructionMethods[viNot] := @PerformOPU;
  InstructionMethods[viAdd] := @PerformOPBIN;
  InstructionMethods[viSub] := @PerformOPBIN;
  InstructionMethods[viMul] := @PerformOPBIN;
  InstructionMethods[viPow] := @PerformOPBIN;
  InstructionMethods[viDiv] := @PerformOPBIN;
  InstructionMethods[viFDiv] := @PerformOPBIN;
  InstructionMethods[viMod] := @PerformOPBIN;
  InstructionMethods[viAnd] := @PerformOPBIN;
  InstructionMethods[viOr] := @PerformOPBIN;
  InstructionMethods[viXor] := @PerformOPBIN;
  InstructionMethods[viNilC] := @PerformNILC;
  InstructionMethods[viLt] := @PerformOPBIN;
  InstructionMethods[viGt] := @PerformOPBIN;
  InstructionMethods[viEq] := @PerformOPBIN;
  InstructionMethods[viLEq] := @PerformOPBIN;
  InstructionMethods[viGEq] := @PerformOPBIN;
  InstructionMethods[viNEq] := @PerformOPBIN;
  InstructionMethods[viDiff] := @PerformOPBIN;
  InstructionMethods[viIn] := @PerformOPBIN;
  InstructionMethods[viShl] := @PerformOPBIN;
  InstructionMethods[viShr] := @PerformOPBIN;
  InstructionMethods[viAs] := @PerformOPBIN;
  InstructionMethods[viIs] := @PerformOPBIN;
  InstructionMethods[viRef] := @PerformREF;
  InstructionMethods[viMemb] := @PerformMEMB;
  InstructionMethods[viSelfMemb] := @PerformSELFMEMB;
  InstructionMethods[viViaMemb] := @PerformVIAMEMB;
  InstructionMethods[viSetIdx] := @PerformSETIDX;
  InstructionMethods[viSetMemb] := @PerformSETMEMB;
  InstructionMethods[viNewArray] := @PerformNEWARRAY;
  InstructionMethods[viNewMap] := @PerformNEWMAP;
  InstructionMethods[viNewMapArgs] := @PerformNEWMAPARGS;
  InstructionMethods[viNewEvent] := @PerformNEWEVENT;
  InstructionMethods[viEventImpl] := @PerformEVENTIMPL;
  InstructionMethods[viUse] := @PerformUSE;
  InstructionMethods[viLength] := @PerformLENGTH;
  InstructionMethods[viIteratorLength] := @PerformITERATORLENGTH;
  InstructionMethods[viCollectionGet] := @PerformCOLLECTIONGET;
  InstructionMethods[viIteratorNext] := @PerformITERATORNEXT;
  InstructionMethods[viPushSF] := @PerformPUSHSF;
  InstructionMethods[viPopSF] := @PerformPOPSF;
  InstructionMethods[viDropSF] := @PerformDROPSF;
  InstructionMethods[viCSe] := @PerformCSE;
  InstructionMethods[viCSl] := @PerformCSL;
  InstructionMethods[viJump] := @PerformJUMP;
  InstructionMethods[viJumpF] := @PerformJUMPF;
  InstructionMethods[viJumpT] := @PerformJUMPT;
  InstructionMethods[viJumpNil] := @PerformJUMPNIL;
  InstructionMethods[viStop] := @PerformSTOP;
  InstructionMethods[viExit] := @PerformEXIT;
  InstructionMethods[viReturn] := @PerformRETURN;
  InstructionMethods[viYield] := @PerformYIELD;
  InstructionMethods[viTryEnter] := @PerformTRYENTER;
  InstructionMethods[viTryLeave] := @PerformTRYLEAVE;
  InstructionMethods[viCatchTest] := @PerformCATCHTEST;
  InstructionMethods[viCatch] := @PerformCATCH;
  InstructionMethods[viRethrow] := @PerformRETHROW;
  InstructionMethods[viRaise] := @PerformRAISE;
  InstructionMethods[viCall] := @PerformCALL;
  InstructionMethods[viMapCall] := @PerformCALL;
  InstructionMethods[viFuncDecl] := @PerformFUNCDECL;
  InstructionMethods[viFuncImpl] := @PerformFUNCIMPL;
  InstructionMethods[viFuncAddr] := @PerformFUNCADDR;
  InstructionMethods[viFuncExt] := @PerformFUNCEXT;
  InstructionMethods[viFuncHint] := @PerformFUNCHINT;
  InstructionMethods[viFuncAttr] := @PerformFUNCATTR;
  InstructionMethods[viLoopNative] := @PerformLOOPNATIVE;
  InstructionMethods[viFuncCode] := @PerformFUNCATTR;
end;

procedure TTopazXVirtualMachine.InitSystem;
var
  SysModule: TTopazXModule;
begin
  SysModule := TTopazXModule.Create(Self, 'SYSTEM', 'SYSTEM');
  Modules[TopazXHashSystem] := SysModule;
  AddGlobalVariable(TTopazXConstant.Create('SYSTEM', BasicTypeByKind(okModule), SysModule.ModuleObject));
  RegisterStdSystem(Self);
end;

procedure TTopazXVirtualMachine.InitCoreModules;
var
  CoreModule, NewModule: TTopazXModule;
  CoreNsp: TTopazXNamespace;
  NameHash: UInt32;

  procedure AddNativeModule(const AName: TTopazSourceString);
  var
    ModuleName: TTopazSourceString;
    NativeModule: TTopazXModule;
    NativeHash: UInt32;
  begin
    ModuleName := TopazUpperCase(AName);
    NativeHash := Hash(ModuleName);
    NativeModule := TTopazXModule.Create(Self, '', 'CORE.' + ModuleName);
    Modules[Hash('CORE.' + ModuleName)] := NativeModule;
    CoreNsp.Namespaces[NativeHash] := TTopazXNamespace.Create(
      NativeHash, NativeModule);
    CoreModule.AddVariable(TTopazXConstant.Create(
      AName, BasicTypeByKind(okModule), NativeModule.ModuleObject));
  end;

  procedure AddGPUArrayType(const AName, AElementType: UnicodeString);
  begin
    if not AddArrayType(TopazUpperCase(AName),
      Hash(TopazUpperCase(AElementType)),
      Hash('CORE.GPU')) then
      raise ETopazRuntimeError.Create(recInvalidOperation,
        [TopazMessage(tmUnableToRegisterCoreGPU, [AName])]);
  end;

begin
  CoreModule := TTopazXModule.Create(Self, '', 'CORE');
  NameHash := Hash('CORE');
  Modules[NameHash] := CoreModule;
  CoreNsp := TTopazXNamespace.Create(NameHash, CoreModule);
  FNamespaces[NameHash] := CoreNsp;
  AddGlobalVariable(TTopazXConstant.Create('CORE', BasicTypeByKind(okModule), CoreModule.ModuleObject));

  NewModule := TTopazXModule.Create(Self, '', 'CORE.MATH');
  NameHash := Hash('MATH');
  Modules[Hash('CORE.MATH')] := NewModule;
  CoreNsp.Namespaces[NameHash] := TTopazXNamespace.Create(NameHash, NewModule);
  CoreModule.AddVariable(TTopazXConstant.Create('MATH', BasicTypeByKind(okModule), NewModule.ModuleObject));
  RegisterStdMath(Self);

  NewModule := TTopazXModule.Create(Self, '', 'CORE.GPU');
  NameHash := Hash('GPU');
  Modules[Hash('CORE.GPU')] := NewModule;
  CoreNsp.Namespaces[NameHash] := TTopazXNamespace.Create(NameHash, NewModule);
  CoreModule.AddVariable(TTopazXConstant.Create('GPU',
    BasicTypeByKind(okModule), NewModule.ModuleObject));
  AddGPUArrayType('Integer2', 'Integer');
  AddGPUArrayType('Integer3', 'Integer');
  AddGPUArrayType('Integer4', 'Integer');
  AddGPUArrayType('Single2', 'Single');
  AddGPUArrayType('Single3', 'Single');
  AddGPUArrayType('Single4', 'Single');
  AddGPUArrayType('Double2', 'Double');
  AddGPUArrayType('Double3', 'Double');
  AddGPUArrayType('Double4', 'Double');
  AddGPUArrayType('Integer2x2', 'Integer');
  AddGPUArrayType('Integer3x3', 'Integer');
  AddGPUArrayType('Integer4x4', 'Integer');
  AddGPUArrayType('Single2x2', 'Single');
  AddGPUArrayType('Single3x3', 'Single');
  AddGPUArrayType('Single4x4', 'Single');
  AddGPUArrayType('Double2x2', 'Double');
  AddGPUArrayType('Double3x3', 'Double');
  AddGPUArrayType('Double4x4', 'Double');
  RegisterStdGPU(Self);

  NewModule := TTopazXModule.Create(Self, '', 'CORE.DIAGNOSTICS');
  NameHash := Hash('DIAGNOSTICS');
  Modules[Hash('CORE.DIAGNOSTICS')] := NewModule;
  CoreNsp.Namespaces[NameHash] := TTopazXNamespace.Create(NameHash, NewModule);
  CoreModule.AddVariable(TTopazXConstant.Create('DIAGNOSTICS', BasicTypeByKind(okModule), NewModule.ModuleObject));
  RegisterStdDiagnostics(Self);

  NewModule := TTopazXModule.Create(Self, '', 'CORE.REFLECTION');
  NameHash := Hash('REFLECTION');
  Modules[Hash('CORE.REFLECTION')] := NewModule;
  CoreNsp.Namespaces[NameHash] := TTopazXNamespace.Create(NameHash, NewModule);
  CoreModule.AddVariable(TTopazXConstant.Create('REFLECTION', BasicTypeByKind(okModule), NewModule.ModuleObject));
  RegisterStdReflection(Self);

  NewModule := TTopazXModule.Create(Self, '', 'CORE.TEXT');
  NameHash := Hash('TEXT');
  Modules[Hash('CORE.TEXT')] := NewModule;
  CoreNsp.Namespaces[NameHash] := TTopazXNamespace.Create(NameHash, NewModule);
  CoreModule.AddVariable(TTopazXConstant.Create('TEXT', BasicTypeByKind(okModule), NewModule.ModuleObject));
  RegisterStdText(Self);

  NewModule := TTopazXModule.Create(Self, '', 'CORE.REGEX');
  NameHash := Hash('REGEX');
  Modules[Hash('CORE.REGEX')] := NewModule;
  CoreNsp.Namespaces[NameHash] := TTopazXNamespace.Create(NameHash, NewModule);
  CoreModule.AddVariable(TTopazXConstant.Create('REGEX', BasicTypeByKind(okModule), NewModule.ModuleObject));
  RegisterStdRegex(Self);

  NewModule := TTopazXModule.Create(Self, '', 'CORE.GUI');
  NameHash := Hash('GUI');
  Modules[Hash('CORE.GUI')] := NewModule;
  CoreNsp.Namespaces[NameHash] := TTopazXNamespace.Create(NameHash, NewModule);
  CoreModule.AddVariable(TTopazXConstant.Create('GUI', BasicTypeByKind(okModule), NewModule.ModuleObject));
  RegisterStdGUI(Self);

  NewModule := TTopazXModule.Create(Self, '', 'CORE.MEDIA');
  NameHash := Hash('MEDIA');
  Modules[Hash('CORE.MEDIA')] := NewModule;
  CoreNsp.Namespaces[NameHash] := TTopazXNamespace.Create(NameHash, NewModule);
  CoreModule.AddVariable(TTopazXConstant.Create('MEDIA', BasicTypeByKind(okModule), NewModule.ModuleObject));
  RegisterStdMedia(Self);

  NewModule := TTopazXModule.Create(Self, '', 'CORE.DIALOGS');
  NameHash := Hash('DIALOGS');
  Modules[Hash('CORE.DIALOGS')] := NewModule;
  CoreNsp.Namespaces[NameHash] := TTopazXNamespace.Create(NameHash, NewModule);
  CoreModule.AddVariable(TTopazXConstant.Create('DIALOGS', BasicTypeByKind(okModule), NewModule.ModuleObject));
  RegisterStdDialogs(Self);

  NewModule := TTopazXModule.Create(Self, '', 'CORE.IO');
  NameHash := Hash('IO');
  Modules[Hash('CORE.IO')] := NewModule;
  CoreNsp.Namespaces[NameHash] := TTopazXNamespace.Create(NameHash, NewModule);
  CoreModule.AddVariable(TTopazXConstant.Create('IO', BasicTypeByKind(okModule), NewModule.ModuleObject));
  RegisterStdFiles(Self);

  NewModule := TTopazXModule.Create(Self, '', 'CORE.OS');
  NameHash := Hash('OS');
  Modules[Hash('CORE.OS')] := NewModule;
  CoreNsp.Namespaces[NameHash] := TTopazXNamespace.Create(NameHash, NewModule);
  CoreModule.AddVariable(TTopazXConstant.Create('OS', BasicTypeByKind(okModule), NewModule.ModuleObject));
  RegisterStdOS(Self);

  NewModule := TTopazXModule.Create(Self, '', 'CORE.LANGUAGE');
  NameHash := Hash('LANGUAGE');
  Modules[Hash('CORE.LANGUAGE')] := NewModule;
  CoreNsp.Namespaces[NameHash] := TTopazXNamespace.Create(NameHash, NewModule);
  CoreModule.AddVariable(TTopazXConstant.Create('LANGUAGE', BasicTypeByKind(okModule), NewModule.ModuleObject));
  RegisterStdLanguage(Self);

  NewModule := TTopazXModule.Create(Self, '', 'CORE.LSP');
  NameHash := Hash('LSP');
  Modules[Hash('CORE.LSP')] := NewModule;
  CoreNsp.Namespaces[NameHash] := TTopazXNamespace.Create(NameHash, NewModule);
  CoreModule.AddVariable(TTopazXConstant.Create('Lsp', BasicTypeByKind(okModule), NewModule.ModuleObject));

  NewModule := TTopazXModule.Create(Self, '', 'CORE.NET');
  NameHash := Hash('NET');
  Modules[Hash('CORE.NET')] := NewModule;
  CoreNsp.Namespaces[NameHash] := TTopazXNamespace.Create(NameHash, NewModule);
  CoreModule.AddVariable(TTopazXConstant.Create('NET', BasicTypeByKind(okModule), NewModule.ModuleObject));
  RegisterStdNet(Self);

  NewModule := TTopazXModule.Create(Self, '', 'CORE.HTTP');
  NameHash := Hash('HTTP');
  Modules[Hash('CORE.HTTP')] := NewModule;
  CoreNsp.Namespaces[NameHash] := TTopazXNamespace.Create(NameHash, NewModule);
  CoreModule.AddVariable(TTopazXConstant.Create('HTTP', BasicTypeByKind(okModule), NewModule.ModuleObject));
  RegisterStdHTTP(Self);

  NewModule := TTopazXModule.Create(Self, '', 'CORE.TUI');
  NameHash := Hash('TUI');
  Modules[Hash('CORE.TUI')] := NewModule;
  CoreNsp.Namespaces[NameHash] := TTopazXNamespace.Create(NameHash, NewModule);
  CoreModule.AddVariable(TTopazXConstant.Create('TUI', BasicTypeByKind(okModule), NewModule.ModuleObject));
  RegisterStdTUI(Self);

  NewModule := TTopazXModule.Create(Self, '', 'CORE.JSON');
  NameHash := Hash('JSON');
  Modules[Hash('CORE.JSON')] := NewModule;
  CoreNsp.Namespaces[NameHash] := TTopazXNamespace.Create(NameHash, NewModule);
  CoreModule.AddVariable(TTopazXConstant.Create('JSON', BasicTypeByKind(okModule), NewModule.ModuleObject));
  RegisterStdJSON(Self);

  NewModule := TTopazXModule.Create(Self, '', 'CORE.LOCALIZATION');
  NameHash := Hash('LOCALIZATION');
  Modules[Hash('CORE.LOCALIZATION')] := NewModule;
  CoreNsp.Namespaces[NameHash] := TTopazXNamespace.Create(NameHash, NewModule);
  CoreModule.AddVariable(TTopazXConstant.Create('LOCALIZATION', BasicTypeByKind(okModule), NewModule.ModuleObject));
  RegisterStdLocalization(Self);

  NewModule := TTopazXModule.Create(Self, '', 'CORE.ENCODING');
  NameHash := Hash('ENCODING');
  Modules[Hash('CORE.ENCODING')] := NewModule;
  CoreNsp.Namespaces[NameHash] := TTopazXNamespace.Create(NameHash, NewModule);
  CoreModule.AddVariable(TTopazXConstant.Create('ENCODING', BasicTypeByKind(okModule), NewModule.ModuleObject));
  RegisterStdEncoding(Self);

  NewModule := TTopazXModule.Create(Self, '', 'CORE.CRYPTO');
  NameHash := Hash('CRYPTO');
  Modules[Hash('CORE.CRYPTO')] := NewModule;
  CoreNsp.Namespaces[NameHash] := TTopazXNamespace.Create(NameHash, NewModule);
  CoreModule.AddVariable(TTopazXConstant.Create('CRYPTO', BasicTypeByKind(okModule), NewModule.ModuleObject));
  RegisterStdCrypto(Self);

  NewModule := TTopazXModule.Create(Self, '', 'CORE.DATETIME');
  NameHash := Hash('DATETIME');
  Modules[Hash('CORE.DATETIME')] := NewModule;
  CoreNsp.Namespaces[NameHash] := TTopazXNamespace.Create(NameHash, NewModule);
  CoreModule.AddVariable(TTopazXConstant.Create('DATETIME', BasicTypeByKind(okModule), NewModule.ModuleObject));
  RegisterStdDateTime(Self);

  NewModule := TTopazXModule.Create(Self, '', 'CORE.STORAGE');
  NameHash := Hash('STORAGE');
  Modules[Hash('CORE.STORAGE')] := NewModule;
  CoreNsp.Namespaces[NameHash] := TTopazXNamespace.Create(NameHash, NewModule);
  CoreModule.AddVariable(TTopazXConstant.Create('STORAGE', BasicTypeByKind(okModule), NewModule.ModuleObject));
  RegisterStdStorage(Self);

  AddNativeModule('Types');
  AddNativeModule('Collections');
  AddNativeModule('Streams');
  AddNativeModule('Csv');
  AddNativeModule('Logging');
  AddNativeModule('Random');
  RegisterComposedNatives(Self);
end;

function CreateExternalCallback(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
  RunState: PTopazXVirtualMachineRunState;
  Factory: TTopazXFunctionCallbackFactoryOverload;
  Callback: TTopazXExternalCallbackContext;
  CallbackOverload: TTopazXFunctionCallbackPointerOverload;
  CallbackOverloads: TTopazXFunctionOverloads;
  CallbackObject: TTopazXObject;
  CallbackPrototype: TTopazFunctionPrototype;
  ParameterRefType: TTopazFunctionPrototypeParamRefType;
  I: SizeInt;
begin
  Result := False;
  if (Length(AArguments) <> 1) or
     not (TopazInbuiltOverload is TTopazXFunctionCallbackFactoryOverload) or
     not (AVM is TTopazXVirtualMachine) then
    exit;

  VM := TTopazXVirtualMachine(AVM);
  VM.ReclaimCallbacks;
  Factory := TTopazXFunctionCallbackFactoryOverload(TopazInbuiltOverload);
  RunState := TopazInbuiltRunState;
  if not Assigned(RunState) then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);

  Callback := TTopazXExternalCallbackContext.Create(
    VM,
    AArguments[0],
    Factory.FReturnType,
    Factory.FArgumentTypes,
    RunState^.CurrentModule,
    RunState^.FileName,
    RunState^.SourceCode);
  CallbackOverloads := TTopazXFunctionOverloads.Create;
  try
    CallbackOverload := TTopazXFunctionCallbackPointerOverload.Create(
      Callback.Address, Callback);
    CallbackPrototype := TTopazFunctionPrototype.Create(
      [fpfExternal, fpfPublic], Factory.FReturnType);
    for I := 0 to High(Factory.FArgumentTypes) do begin
      ParameterRefType := prfDefault;
      if Callback.FArgumentRefs[I] then
        ParameterRefType := prfRef;
      CallbackPrototype.AddParam('ARG' + IntToStr(I),
        TTopazFunctionPrototypeParamProperty.Create(
          Factory.FArgumentTypes[I], ParameterRefType));
    end;
    CallbackPrototype.UpdateHash;
    CallbackOverload.Prototype := CallbackPrototype;
    CallbackOverloads.Add(CallbackOverload);
    CallbackObject := TTopazXObject.New(VM,
      VM.BasicTypeByKind(okFunctionOverloads));
    CallbackObject.FData := CallbackOverloads;
    CallbackObject.IsLiteral := False;
    CallbackObject.Collector := VM.FGC;

    VM.AddCallback(Callback);
    Callback.FOverloads := CallbackOverloads;
    AResult := CallbackObject;
    Result := True;
  except
    CallbackOverloads.Free;
    Callback.Free;
    raise;
  end;
end;

function CreateExternalCallbackType(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
  ReturnType, ParameterType: TTopazXType;
  ArgumentTypes: array of TTopazXType;
  ArgumentArray: TTopazXTypeArrayData;
  FactoryOverloads: TTopazXFunctionOverloads;
  FactoryOverload: TTopazXFunctionCallbackFactoryOverload;
  FactoryObject: TTopazXObject;
  I, J, IntegerCount, FloatCount: SizeInt;
  Prototype: TTopazFunctionPrototype;
begin
  Result := False;
  if (Length(AArguments) < 1) or
     not (AVM is TTopazXVirtualMachine) then
    exit;
  VM := TTopazXVirtualMachine(AVM);

  if AArguments[0].IsNil then
    ReturnType := nil
  else begin
    if (AArguments[0].ObjectKind <> okType) or
       not Assigned(AArguments[0].Data) then
      raise ETopazRuntimeError.Create(recInvalidOperation, []);
    ReturnType := TTopazXType(AArguments[0].Data);
  end;
  if (Length(AArguments) = 2) and
     (AArguments[1].Typ.WithoutAlias is TTopazXTypeArray) then begin
    if not (AArguments[1].TypData is TTopazXTypeArrayData) then
      raise ETopazRuntimeError.Create(recInvalidOperation, []);
    ArgumentArray := TTopazXTypeArrayData(AArguments[1].TypData);
    SetLength(ArgumentTypes, ArgumentArray.Size);
    for I := 0 to ArgumentArray.Size - 1 do begin
      if not Assigned(ArgumentArray[I]) or
         (ArgumentArray[I].ObjectKind <> okType) or
         not Assigned(ArgumentArray[I].Data) then
        raise ETopazRuntimeError.Create(recInvalidOperation, []);
      ArgumentTypes[I] := TTopazXType(ArgumentArray[I].Data);
    end;
  end else begin
    SetLength(ArgumentTypes, Length(AArguments) - 1);
    for I := 1 to High(AArguments) do begin
      if (AArguments[I].ObjectKind <> okType) or
         not Assigned(AArguments[I].Data) then
        raise ETopazRuntimeError.Create(recInvalidOperation, []);
      ArgumentTypes[I - 1] := TTopazXType(AArguments[I].Data);
    end;
  end;

  IntegerCount := 0;
  FloatCount := 0;
  if Assigned(ReturnType) and not IsExternalCallbackScalar(ReturnType.WithoutAlias) then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);
  for I := 0 to High(ArgumentTypes) do begin
    ParameterType := ArgumentTypes[I].WithoutAlias;
    if not IsExternalCallbackScalar(ParameterType) then
      raise ETopazRuntimeError.Create(recInvalidOperation, []);
    if IsExternalCallbackFloat(ParameterType) then
      Inc(FloatCount)
    else
      Inc(IntegerCount);
  end;
  {$if defined(CPUX86_64) and defined(Windows)}
  if Length(ArgumentTypes) > 4 then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);
  {$elseif defined(CPUX86_64)}
  if (IntegerCount > 6) or (FloatCount > 8) then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);
  {$elseif defined(CPUAARCH64) or defined(CPUARM64)}
  if (IntegerCount > 8) or (FloatCount > 8) then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);
  {$else}
  raise ETopazRuntimeError.Create(recInvalidOperation, []);
  {$endif}

  for I := 0 to High(VM.FCallbackFactories) do begin
    FactoryOverload := TTopazXFunctionCallbackFactoryOverload(
      VM.FCallbackFactories[I][0]);
    if (FactoryOverload.FReturnType <> ReturnType) or
       (Length(FactoryOverload.FArgumentTypes) <> Length(ArgumentTypes)) then
      continue;
    J := 0;
    while (J < Length(ArgumentTypes)) and
          (FactoryOverload.FArgumentTypes[J] = ArgumentTypes[J]) do
      Inc(J);
    if J = Length(ArgumentTypes) then begin
      AResult := VM.FCallbackObjects[I];
      exit(True);
    end;
  end;

  FactoryOverloads := TTopazXFunctionOverloads.Create;
  try
    FactoryOverload := TTopazXFunctionCallbackFactoryOverload.Create(
      ReturnType, ArgumentTypes);
    Prototype := TTopazFunctionPrototype.Create(
      [fpfInbuilt, fpfPublic, fpfVariadic],
      VM.BasicTypeByKind(okFunctionOverloads));
    Prototype.AddParam('RESTYPE',
      TTopazFunctionPrototypeParamProperty.Create(
        VM.BasicTypeByKind(okAuto), prfConst));
    FactoryOverload.Prototype := Prototype;
    FactoryOverloads.Add(FactoryOverload);
    FactoryObject := TTopazXTypeFunctionOverloads(
      VM.BasicTypeByKind(okFunctionOverloads)).CreateObject(FactoryOverloads);
    FactoryObject.Collector := VM.FGC;

    SetLength(VM.FCallbackFactories, Length(VM.FCallbackFactories) + 1);
    VM.FCallbackFactories[High(VM.FCallbackFactories)] := FactoryOverloads;
    SetLength(VM.FCallbackObjects, Length(VM.FCallbackObjects) + 1);
    VM.FCallbackObjects[High(VM.FCallbackObjects)] :=
      TTopazXStaticObject(FactoryObject);
    AResult := FactoryObject;
    Result := True;
  except
    FactoryOverloads.Free;
    raise;
  end;
end;

procedure TTopazXVirtualMachine.InitGlobals;
var
  ExceptionFeature: TTopazXTypeFeature;
  RuntimeException: TTopazXTypeComponent;
  CallbackFunction: TTopazXFunction;
  CallbackOverload: TTopazXFunctionInbuiltOverload;
  CallbackPrototype: TTopazFunctionPrototype;
begin
  // built-in managed types
  AddGlobalType(TTopazXTypeHolder.Create);
  AddGlobalType(TTopazXTypeModule.Create);
  AddGlobalType(TTopazXTypeAuto.Create);
  AddGlobalType(TTopazXTypeProperty.Create);
  AddGlobalType(TTopazXTypeGenerator.Create);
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
  AddGlobalType(TTopazXTypeTask.Create(nil));
  AddGlobalType(TTopazXTypeTask.Create(FGlobalTypes[TopazInbuiltBasicHashes[okAuto]]));
  AddGlobalType(TTopazXTypeChar.Create(False));
  AddGlobalType(TTopazXTypeChar.Create(True));
  AddGlobalType(TTopazXTypeCString.Create(False));
  AddGlobalType(TTopazXTypeCString.Create(True));
  AddGlobalType(TTopazXTypeString.Create(tscAnsi));
  AddGlobalType(TTopazXTypeString.Create(tscWide));
  AddGlobalType(TTopazXTypeString.Create(tscUnicode));
  AddGlobalType(TTopazXTypeString.Create(tscRaw));
  AddGlobalType(TTopazXTypePointer.Create);
  AddGlobalType(TTopazXTypeFunctionOverloads.Create);
  AddGlobalType(TTopazXTypeAtomReference.Create);
  AddGlobalType(TTopazXTypeArray.Create(BasicTypeByKind(okLongInt)));
  AddGlobalType(TTopazXTypeArray.Create(BasicTypeByKind(okUnicodeString)));

  ExceptionFeature := TTopazXTypeFeature.Create;
  ExceptionFeature.CustomName := 'EXCEPTION';
  ExceptionFeature.UsingFields.Add(TTopazXTypeFeatureUsingField.Create(
    'MESSAGE', TTopazXType(FGlobalTypes[TopazInbuiltBasicHashes[okUnicodeString]])
  ));
  AddGlobalType(ExceptionFeature);

  RuntimeException := TTopazXTypeComponent.Create;
  RuntimeException.CustomName := 'ERUNTIMEEXCEPTION';
  RuntimeException.AddField(TTopazXTypeComponentField.Create(
    'MESSAGE', TTopazXType(FGlobalTypes[TopazInbuiltBasicHashes[okUnicodeString]]),
    True, nil, nil
  ));
  RuntimeException.AddFeature(TTopazXTypeFeature(FGlobalTypes[TopazXHashException]));
  AddGlobalType(RuntimeException);
  FRuntimeExceptionType := RuntimeException;

  // modules
  InitSystem;

  // var/const/funcs etc.
  RegisterStdTypes(Self);
  RegisterStdIO(Self);

  CallbackFunction := TTopazXFunction.Create('FUNCTIONTYPE');
  CallbackPrototype := TTopazFunctionPrototype.Create(
    [fpfInbuilt, fpfPublic, fpfVariadic],
    BasicTypeByKind(okFunctionOverloads));
  CallbackPrototype.AddParam('RESTYPE',
    TTopazFunctionPrototypeParamProperty.Create(
      BasicTypeByKind(okAuto), prfConst));
  CallbackOverload := TTopazXFunctionInbuiltOverload.Create(
    @CreateExternalCallbackType);
  CallbackOverload.Prototype := CallbackPrototype;
  CallbackFunction.Overloads.Add(CallbackOverload);
  AddGlobalVariable(CallbackFunction);

  // aliases
  AddGlobalType(TTopazXTypeString.Create(tscUnicode, 'STRING'));

  // core modules
  InitCoreModules;
end;

procedure TTopazXVirtualMachine.InitLiterals;
var
  I: SizeInt;
begin
  with FGC do begin
    AddRoot(TTopazXTypeBoolean(FGlobalTypes[TopazInbuiltBasicHashes[okBoolean]]).CreateObject(False, True));
    AddRoot(TTopazXTypeBoolean(FGlobalTypes[TopazInbuiltBasicHashes[okBoolean]]).CreateObject(True, True));
    //AddRoot(TTopazXTypePointer(FGlobalTypes[TopazInbuiltBasicHashes[okPointer]]).CreateObject(nil));

    for I := 0 to 255 do
      AddRoot(TTopazXTypeNatural(FGlobalTypes[TopazInbuiltBasicHashes[okByte]]).CreateObjectTiny(I, True));
  end;
end;

{$ifdef TOPAZ_PROF}
var ProfTime, ProfCount: array[TTopazXVirtualInstruction] of Int64;
{$endif}

procedure TTopazXVirtualMachine.RunCode(ACode: TTopazXRuntimeCode; const
  AFileName, ASource: TTopazSourceString; AEmitter: TObject; AIsMain: Boolean;
  ASF: TTopazXStackFrame; AIsAsync: Boolean; AAsyncTask: TTopazAsyncTask;
  AModuleID: UInt32);
const
  LOCK_BATCH = 32;
  CHECKPOINT_INTERVAL = 256;
var
  Origins: array[0..7] of record
    Error: TTopazXObject;
    Code: TTopazXRuntimeCode;
    Position: SizeInt;
  end;
  NextOrigin: SizeInt = 0;
  FailedCode: TTopazXRuntimeCode = nil;
  FailedPosition: SizeInt = 0;
  CheckpointTicks: SizeInt = 0;
  {$ifdef TOPAZ_PROF}PQ, PQ2: Int64;{$endif}
  FusedFlag: Boolean = False;
  RunState: TTopazXVirtualMachineRunState;
  {$ifdef TOPAZ_PROF}ProfNow, ProfLast: Int64; ProfOp: TTopazXVirtualInstruction;{$endif}
  CurrentXModule: TTopazXModule;
  PendingObject: TTopazXObject;
  Opcode: TTopazXVirtualInstruction;
  OldPosition: SizeInt;
  BatchCount: SizeInt;
  LockHeld, InitialLockHeld, InInstruction, Executed, Finished: Boolean;

  procedure ReleaseBatchLock;
  begin
    if LockHeld then begin
      LockHeld := False;
      LeaveInstructionLock;
    end;
  end;

  procedure SyncInstructionLock;
  begin
    if not LockHeld then begin
      EnterInstructionLock;
      LockHeld := True;
    end;
    BatchCount := 0;
  end;

  function TryFastIntegerOp(AIndex: SizeInt): Boolean;
  var
    LKind, RKind: TTopazObjectKind;
    L, R: QWord;
    LValue, RValue: LongInt;
    Base: UInt64;
    ResultKind: TTopazObjectKind;
    ResultValue: QWord;
  begin
    Result := False;
    with RunState.Code[AIndex] do begin
      if (FOptimizationLevel < tlO1) or StoredAsArgument or
         (Modes[msDestination] <> rmRegister) or
         (Modes[msFirstSource] <> rmRegister) or
         (Modes[msSecondSource] <> rmRegister) then
        exit;

      Base := RunState.ActiveStackFrame.Chunk.RegistersOffset;
      if not RunState.Registers.TryGetInteger(Base + Source.First, LKind, L) or
         not RunState.Registers.TryGetInteger(Base + Source.Second, RKind, R) or
         (LKind <> okLongInt) or (RKind <> okLongInt) then
        exit;

      LValue := LongInt(L);
      RValue := LongInt(R);
      case Instruction of
        viAdd, viSub: begin
          if TopazInbuiltOperators.Results[stkPlus, okLongInt, okLongInt] <> okLongInt then
            exit;
          ResultKind := okLongInt;
          if Instruction = viAdd then
            ResultValue := QWord(DWord(LValue + RValue))
          else
            ResultValue := QWord(DWord(LValue - RValue));
        end;
        viLt, viGt, viEq: begin
          if TopazInbuiltOperators.Results[stkLess, okLongInt, okLongInt] <> okBoolean then
            exit;
          ResultKind := okBoolean;
          case Instruction of
            viLt: ResultValue := Ord(LValue < RValue);
            viGt: ResultValue := Ord(LValue > RValue);
          else
            ResultValue := Ord(LValue = RValue);
          end;
        end;
      else
        exit;
      end;

      RunState.Registers.SetUnboxedInteger(Base + Destination, ResultKind,
        ResultValue);
      Result := True;
    end;
  end;

  procedure FuseCompareJump(P: SizeInt);
  begin
    RunState.Position := P;
    if not (RunState.Code[P].Instruction in [viLt, viGt, viEq, viLEq, viGEq, viNEq]) then
      exit;
    if (P + 2 < Length(RunState.Code)) and
       (RunState.Code[P].Modes[msDestination] = rmRegister) and
       (RunState.Code[P + 1].Instruction = viTest) and
       (RunState.Code[P + 1].Modes[msFirstSource] = rmRegister) and
       (RunState.Code[P + 1].Source.First = RunState.Code[P].Destination) and
       (RunState.Code[P + 2].Instruction in [viJumpF, viJumpT]) and
       (RunState.Code[P + 2].Source.Immediate > P + 2) and
       not RunState.Code[P + 1].HasBreakpoint and
       not RunState.Code[P + 2].HasBreakpoint and
       RunState.Registers.TryGetUnboxedBoolean(
         RunState.ActiveStackFrame.Chunk.RegistersOffset +
         RunState.Code[P].Destination, FusedFlag) then begin
      RunState.Registers.C := FusedFlag;
      if FusedFlag = (RunState.Code[P + 2].Instruction = viJumpT) then
        RunState.Position := RunState.Code[P + 2].Source.Immediate - 1
      else
        RunState.Position := P + 2;
    end;
  end;

  procedure AddCustomStackFrames(AStackFrame: TTopazXStackFrame); inline;
  begin
    if Assigned(AStackFrame.Parent) then
      AddCustomStackFrames(AStackFrame.Parent);

    RunState.StackFrames.Add(AStackFrame);
  end;

  function FindOrigin(AError: TTopazXObject): SizeInt;
  var
    I: SizeInt;
  begin
    for I := 1 to Length(Origins) do begin
      Result := (NextOrigin - I + Length(Origins)) mod Length(Origins);
      if Origins[Result].Error = AError then
        exit;
    end;
    Result := -1;
  end;

  procedure RememberOrigin(AError: TTopazXObject;
    const ACode: TTopazXRuntimeCode; APosition: SizeInt);
  begin
    Origins[NextOrigin].Error := AError;
    Origins[NextOrigin].Code := ACode;
    Origins[NextOrigin].Position := APosition;
    NextOrigin := (NextOrigin + 1) mod Length(Origins);
  end;

  function IsRethrowInstruction: Boolean;
  begin
    with RunState.Code[RunState.Position] do
      Result := (Instruction = viRethrow) or
        ((Instruction = viRaise) and (Modes[msDestination] = rmImmediate));
  end;

  procedure LocateError(AError: Exception; const ACode: TTopazXRuntimeCode;
    APosition: SizeInt);
  var
    Found: TTopazSourcePosition;
  begin
    if not ((AError is ETopazRuntimeError) and
         (ETopazRuntimeError(AError).DocPos = TTopazSourcePosition.Empty)) and
       not ((AError is ETopazRaisedException) and
         (ETopazRaisedException(AError).DocPos = TTopazSourcePosition.Empty)) then
      exit;

    if not TTopazXEmitter(RunState.Emmiter).FindSourcePosition(ACode,
      APosition, Found) then
      exit;

    if AError is ETopazRuntimeError then begin
      ETopazRuntimeError(AError).DocPos := Found;
      ETopazRuntimeError(AError).DocPosInferred := True;
    end else
      ETopazRaisedException(AError).DocPos := Found;
  end;

  procedure RaiseUncaught;
  var
    Error: ETopazRaisedException;
    Index: SizeInt;
  begin
    Error := ETopazRaisedException.Create(PendingObject,
      GetExceptionMessage(PendingObject));
    Index := FindOrigin(PendingObject);
    if Index >= 0 then
      LocateError(Error, Origins[Index].Code, Origins[Index].Position)
    else if not IsRethrowInstruction then
      LocateError(Error, RunState.Code, RunState.Position);
    raise Error;
  end;

  procedure DoInterrupt;
  begin
    CancelKeyboardInterrupt;
    InternalRaiseTopazException(RunState, recKeyboardInterrupt, []);
  end;

  procedure DoCustomBreakpoint;
  begin
    EnterInstructionLock;
    try
      FOnBreakpoint(@RunState);
    finally
      LeaveInstructionLock;
    end;
  end;

  procedure DoGlobalBreakpoint;
  begin
    Topaz.JIT.DebugBreak;
  end;

  procedure Checkpoint;
  begin
    ReleaseBatchLock;
    if AIsAsync then
      TThread.Yield;
    if Assigned(RunState.AsyncTask) and
      RunState.AsyncTask.CancellationRequested then
      InternalRaiseAsyncTaskCancelled;

    CheckExecutionControl;

    if KeyboardInterrupted then
      DoInterrupt;

    {$ifdef TOPAZ_PROF}QueryPerformanceCounter(PQ);{$endif}
    CheckGarbageCollection;
    {$ifdef TOPAZ_PROF}QueryPerformanceCounter(PQ2); Inc(PGC, PQ2 - PQ);{$endif}
    SyncInstructionLock;
  end;

begin
  FillChar(Origins{%H-}, SizeOf(Origins), 0);
  EnterInstructionLock;
  InitialLockHeld := True;
  CurrentXModule := nil;

  try
    RunState := TTopazXVirtualMachineRunState.Create(AFileName, ASource, ACode, AEmitter, FGC);
    try
      if AIsMain then
        FMainThreadRunState := @RunState;

      TopazStackTrace.Push(Self, @RunState);

      RunState.IsAsync := AIsAsync;
      RunState.AsyncTask := AAsyncTask;
      if AIsAsync or (AModuleID <> 0) then
        RunState.CurrentModule := AModuleID
      else
        RunState.CurrentModule := Hash(AFileName);

      if not Modules.FindOnly(RunState.CurrentModule, CurrentXModule) then begin
        CurrentXModule := TTopazXModule.Create(Self, AFileName, '');
        Modules[RunState.CurrentModule] := CurrentXModule;
      end;
      CurrentXModule.MainFrame.ModuleID := RunState.CurrentModule;

      if Assigned(ASF) then
        AddCustomStackFrames(ASF)
      else
        RunState.StackFrames.Add(CurrentXModule.MainFrame);

      RunState.CurentStackFrame := RunState.StackFrames.Count - 1;
      if AIsAsync or Assigned(ASF) then
        RunState.GeneratorStackFrame := RunState.CurentStackFrame;

      with RunState.ActiveStackFrame.Chunk do begin
        RuntimeCode := RunState.Code;
        RuntimePos := 0;
      end;

      Executed := False;
      Finished := False;
      InInstruction := False;
      LockHeld := True;
      InitialLockHeld := False;
      BatchCount := 0;
      try
        repeat
          try
            while RunState.Position < Length(RunState.Code) do begin
              {$ifdef TOPAZ_PROF}
              QueryPerformanceCounter(ProfNow);
              if ProfLast <> 0 then begin
                Inc(ProfTime[ProfOp], ProfNow - ProfLast);
                Inc(ProfCount[ProfOp]);
              end;
              ProfLast := ProfNow;
              ProfOp := RunState.Code[RunState.Position].Instruction;
              {$endif}
              if BatchCount >= LOCK_BATCH then begin
                ReleaseBatchLock;
                SyncInstructionLock;
              end;

              if RunState.Code[RunState.Position].HasBreakpoint then begin
                if Assigned(FOnBreakpoint) then
                  DoCustomBreakpoint
                else
                  DoGlobalBreakpoint;
              end;

              OldPosition := RunState.Position;
              Opcode := RunState.Code[OldPosition].Instruction;
              InInstruction := True;

              case Opcode of
                viJump:
                  RunState.Position := RunState.Code[OldPosition].Source.Immediate - 1;
                viJumpF:
                  if not RunState.Registers.C then
                    RunState.Position := RunState.Code[OldPosition].Source.Immediate - 1;
                viJumpT:
                  if RunState.Registers.C then
                    RunState.Position := RunState.Code[OldPosition].Source.Immediate - 1;
                viAdd, viSub, viMul, viMod, viDiv, viFDiv, viLt, viGt, viEq, viLEq,
                viGEq, viNEq:
                  if (FOptimizationLevel < tlO1) or
                     not TryFastArith(RunState, RunState.Code[OldPosition]) then
                    InstructionMethods[Opcode](RunState)
                  else
                    FuseCompareJump(OldPosition);
                viMov:
                  if FFastCalls and (FOptimizationLevel >= tlO1) and
                     TryFusedIndexGet(RunState, OldPosition) then
                    RunState.Position := OldPosition + 2
                  else
                    InstructionMethods[Opcode](RunState);
                viMemb:
                  if FFastCalls and (FOptimizationLevel >= tlO1) and
                     TryFusedArrayAdd(RunState, OldPosition) then
                    RunState.Position := OldPosition + 1
                  else
                    InstructionMethods[Opcode](RunState);
                viStore:
                  if (FOptimizationLevel >= tlO1) and
                     TryFusedStoreArith(RunState, OldPosition) then begin
                    Inc(BatchCount);
                    FuseCompareJump(OldPosition + 1);
                  end else
                    InstructionMethods[Opcode](RunState);
                else
                  InstructionMethods[Opcode](RunState);
              end;

              if RunState.PendingException then begin
                PendingObject := RunState.PendingExceptionObject;
                ClearPendingException(RunState);

                if not IsRethrowInstruction and
                   (FindOrigin(PendingObject) < 0) then
                  RememberOrigin(PendingObject, RunState.Code,
                    RunState.Position);

                if not DispatchException(RunState, PendingObject) then begin
                  InInstruction := False;
                  RaiseUncaught;
                end;
              end;

              InInstruction := False;
              Executed := True;

              Inc(RunState.Position);
              RunState.ControlTransferred := False;
              Inc(BatchCount);

              {$ifdef Darwin}
              if IsTopazApplicationInitialized then
                TopazApplication^.UpdateEvents;
              {$endif}

              if (Opcode in [viCall, viMapCall]) or
                 ((Opcode in [viJump, viJumpF, viJumpT, viJumpNil]) and
                  (RunState.Position <= OldPosition)) then begin
                Inc(CheckpointTicks);
                if (CheckpointTicks >= CHECKPOINT_INTERVAL) or FGC.CollectionDue then begin
                  CheckpointTicks := 0;
                  Checkpoint;
                end;
              end;
            end;

            Finished := True;
          except
            on E: Exception do begin
              if not InInstruction then
                raise;

              InInstruction := False;

              FailedCode := RunState.Code;
              FailedPosition := RunState.Position;
              if not HandleRuntimeException(RunState, E) then begin
                LocateError(E, RunState.Code, RunState.Position);
                raise;
              end;

              RememberOrigin(RunState.ExceptionObject, FailedCode,
                FailedPosition);

              Inc(RunState.Position);
              RunState.ControlTransferred := False;
            end;
          end;
        until Finished;
      finally
        ReleaseBatchLock;
      end;

      if Executed then
        CheckGarbageCollection;
      {$ifdef TOPAZ_PROF}
      if AIsMain then begin
        QueryPerformanceFrequency(ProfNow);
        WriteLn(StdErr,'version=',TopazLookupVersion,' cachehit=',PCH,' cachemiss=',PCM);
        WriteLn(StdErr,'frame=',PF1*1000 div ProfNow,' result=',PF2*1000 div ProfNow,' params=',PF3*1000 div ProfNow,' gc=',PGC*1000 div ProfNow);
        WriteLn(StdErr,'call phases ms: args=',PA*1000 div ProfNow,' find=',PB*1000 div ProfNow,' callovl=',PC*1000 div ProfNow);
        for ProfOp := Low(ProfOp) to High(ProfOp) do
          if ProfCount[ProfOp] > 0 then
            WriteLn(StdErr, ProfOp, ' n=', ProfCount[ProfOp], ' ns/op=', (ProfTime[ProfOp] * 1000000000) div ProfNow div ProfCount[ProfOp], ' totalms=', ProfTime[ProfOp] * 1000 div ProfNow);
      end;
      {$endif}
    finally
      EnterInstructionLock;
      try
        while RunState.CSDepth > 0 do
          InstructionMethods[viCSl](RunState);

        if AIsMain then
          FMainThreadRunState := nil;

        TopazStackTrace.Pop;

        if AIsAsync then
          ConsoleFlushFast;

        RunState.Finalize;

        if Assigned(CurrentXModule) and Assigned(RunState.StackFrames) and
          (RunState.StackFrames.Count > 0) and
          (RunState.StackFrames[0] = CurrentXModule.MainFrame) then
          RunState.StackFrames[0] := nil;
      finally
        LeaveInstructionLock;
      end;
    end;
  finally
    if InitialLockHeld then
      LeaveInstructionLock;
  end;
end;

procedure TTopazXVirtualMachine.RunChunk(const AChunk: TTopazXRuntimeChunk;
  ASelf: TTopazXObject);
var
  SF: TTopazXStackFrame = nil;
  CurrentXModule: TTopazXModule;
  XModuleHash: UInt32;
begin
  if Assigned(ASelf) then begin
    XModuleHash := AChunk.ModuleID;
    if XModuleHash = 0 then
      XModuleHash := Hash(AChunk.Position.FileName);
    if not Modules.FindOnly(XModuleHash, CurrentXModule) then begin
      CurrentXModule := TTopazXModule.Create(Self, AChunk.Position.FileName, '');
      Modules[XModuleHash] := CurrentXModule;
    end;

    SF := TTopazXStackFrame.Create(Self, CurrentXModule.MainFrame);
    SF.Chunk.Locals.AddLocal(TTopazXChunkLocal.Create(TTopazXConstant.Create('SELF', ASelf.Typ, ASelf), False));
  end;

  RunCode(AChunk.Code, AChunk.Position.FileName, AChunk.Position.FileSource,
    FEmitter, False, SF, False, nil, AChunk.ModuleID);
end;

procedure TTopazXVirtualMachine.ReportHints(ATypes: TTopazHintDirectiveKinds;
  AElement, AFileName: TTopazSourceString; constref
  AMsgs: TTopazHintDirectives; APos: TTopazSourcePosition);
var
  D: TTopazHintDirectiveKind;
begin
  if (ATypes = []) or (FVerbosity <> vmvLoud) then
    exit;

  for D in ATypes do
    ReportHint(D, AElement, AFileName, AMsgs[D], APos);
end;

procedure TTopazXVirtualMachine.ReportHint(AType: TTopazHintDirectiveKind;
  AElement, AFileName, AMsg: TTopazSourceString; APos: TTopazSourcePosition);
var
  Title: TTopazSourceString;
begin
  Title := UnicodeFormat(TopazHintDirectivesMessages[AType], [AElement]);

  if AMsg <> '' then
    AMsg := Title + ': ' + AMsg
  else
    AMsg := Title;

  if AMsg[High(AMsg)] <> '.' then
    AMsg += '.';

  SendWarning(wcNotification, AFileName, AMsg, APos);
end;

procedure TTopazXVirtualMachine.LoadModule(ANamespace: array of UnicodeString;
  AFile, ASrc: UnicodeString);
var
  I: SizeInt;
  Nsp: TTopazXNamespace;
  Parser: TTopazXParser;
  Statements: TTopazStatements = nil;
  BCode: TTopazXRuntimeCode = nil;
  Runnable: Boolean = True;
  Emitter: TTopazXEmitter;
begin
  Nsp := FNamespaces.EnsureNamespace(Self, ANamespace);
  Nsp.Module.FLocation := AFile;
  Emitter := TTopazXEmitter(FEmitter);

  try
    Parser := TTopazXParser.Create(Self);
    try
      Parser.Parse(AFile, ASrc, Statements, FLastError, True);
    finally
      Parser.Free;
    end;

    for I := 0 to Statements.Count-1 do begin
      SetLength(BCode, 0);
      EnterInstructionLock;
      try
        Emitter.Emit(Statements[I], BCode, Nsp.Module.AliasHash);

        if Assigned(FOnByteCodeEmitted) then
          FOnByteCodeEmitted(BCode, Runnable);
      finally
        LeaveInstructionLock;
      end;

      if KeyboardInterrupted then
        CancelKeyboardInterrupt;

      if Runnable then
        RunCode(BCode, AFile, ASrc, Emitter, True, nil, False, nil,
          Nsp.Module.AliasHash);
    end;

    while IsAsyncCodeRunning do begin
      CheckExecutionControl;
      TThread.Yield;
    end;
  finally
    if Assigned(Statements) then begin
      Emitter.AdoptKernelHelpers(Statements);
      Statements.Free;
    end;

    if KeyboardInterrupted then
      CancelKeyboardInterrupt;
  end;
end;

constructor TTopazXVirtualMachine.Create;
var
  Kind: TTopazObjectKind;
begin
  inherited Create;

  FGC := TTopazXGarbageCollector.Create;
  FGC.FinalizerFilter := @NeedsDestructor;
  FGlobalVarConst := TTopazXVarConstMap.Create(Self);
  FGlobalTypes := TTopazXTypes.Create;
  FModules := TTopazXModules.Create;
  FNamespaces := TTopazXNamespaces.Create;
  FPackages := TTopazInternalPackageManager.Create;
  FPreprocessor := TTopazSourceLexerData.Create(nil);
  FEmitter := TTopazXEmitter.Create(Self);
  FCS := TCriticalSection.Create;
  FICS := TCriticalSection.Create;
  FExecutionControlLock := TCriticalSection.Create;
  FExecutionControlEvent := TEvent.Create(nil, True, True, '');
  FExecutionPaused := False;
  FExecutionStopped := False;
  FOnWarning := nil;
  FOnByteCodeEmitted := nil;
  FMainThreadRunState := nil;
  FFastCalls := GetEnvironmentVariable('TOPAZ_NO_FASTCALLS') = '';
  FPoolVerify := GetEnvironmentVariable('TOPAZ_POOL_VERIFY') <> '';
  FPoolGives := 0;

  FLastError.Clear;
  FVerbosity := vmvModerate;
  FOptimizationLevel := tlO1;

  FAsyncPool := TTopazAsyncPool.Create();

  InitInstructionMethods;
  InitGlobals;
  for Kind := Low(TTopazObjectKind) to High(TTopazObjectKind) do
    FGlobalTypes.FindOnly(TopazInbuiltBasicHashes[Kind], FBasicTypes[Kind]);
  InitLiterals;

  ExternalLibraryManager.RegisterVM;
  FExternalLibrariesRegistered := True;
end;

procedure TTopazXVirtualMachine.DestructLiveRecords;
var
  Objects: TTopazXManagedObjectArray;
  Pinned: array of Boolean;
  I: SizeInt;
begin
  if (FGC = nil) or (FEmitter = nil) or (FModules = nil) then begin
    FShuttingDown := True;
    exit;
  end;

  FGC.ListObjects(Objects);
  SetLength(Pinned, Length(Objects));
  for I := 0 to High(Objects) do
    if NeedsDestructor(Objects[I]) then begin
      Pinned[I] := not Objects[I].IsRootObject;
      if Pinned[I] then
        FGC.AddRoot(Objects[I]);
    end else
      Objects[I] := nil;

  for I := 0 to High(Objects) do
    if Assigned(Objects[I]) then
      RunDestructor(TTopazXObject(Objects[I]));

  FShuttingDown := True;
  for I := 0 to High(Objects) do
    if Assigned(Objects[I]) and Pinned[I] then
      FGC.RemoveRoot(Objects[I]);
end;

destructor TTopazXVirtualMachine.Destroy;
var
  I: SizeInt;
begin
  if Assigned(TopazVMShutdown) then
    TopazVMShutdown(Self);

  DestructLiveRecords;

  for I := HostCallbacks.Count - 1 downto 0 do
    if TTopazXHostCallback(HostCallbacks[I]).FVM = Self then
      TTopazXHostCallback(HostCallbacks[I]).DetachVM;

  if FAsyncPool <> nil then
    FAsyncPool.Shutdown;
  FAsyncPool.Free;

  if Assigned(FGC) then
    FGC.OnScan := nil;
  FDeadCallbacks := nil;
  for I := High(FCallbackContexts) downto 0 do
    FCallbackContexts[I].Free;
  FCallbackContexts := nil;
  for I := High(FCallbackObjects) downto 0 do
    FCallbackObjects[I].Free;
  FCallbackObjects := nil;
  for I := High(FCallbackFactories) downto 0 do
    FCallbackFactories[I].Free;
  FCallbackFactories := nil;

  ReleaseTopazNativeResources(Self);
  FPreprocessor.Free;
  FEmitter.Free;

  if FModules <> nil then
    FModules.BeforeDestruction;
  FNamespaces.Free;
  FPackages.Free;
  FGlobalVarConst.Free;
  FGC.Free;
  FModules.Free;
  FGlobalTypes.Free;

  FCS.Free;
  FICS.Free;
  FExecutionControlEvent.Free;
  FExecutionControlLock.Free;

  RemoveInstructionLockState(Self);
  if FExternalLibrariesRegistered then
    ExternalLibraryManager.UnregisterVM;

  inherited Destroy;
end;

function TTopazXVirtualMachine.Run(const AFileName, ACode: TTopazSourceString
  ): Boolean;
var
  I: SizeInt;
  Parser: TTopazXParser;
  Emitter: TTopazXEmitter;
  CurrentXModule: TTopazXModule;
  ModuleID: UInt32;
  Statements: TTopazStatements = nil;
  BCode: TTopazXRuntimeCode = nil;
  Runnable: Boolean = True;
begin
  Result := True;
  FLastError.Clear;
  FAsyncConsoleReadHandler := TopazConsoleReadCharHandler;
  FAsyncConsoleWriteHandler := TopazConsoleWriteHandler;
  FAsyncConsoleErrorHandler := TopazConsoleErrorHandler;
  Emitter := TTopazXEmitter(FEmitter);

  if Trim(ACode) = '' then
    exit;

  try
    try
      Parser := TTopazXParser.Create(Self);
      try
        Parser.Parse(AFileName, ACode, Statements, FLastError);
      finally
        Parser.Free;
      end;

      if FLastError.Occured then
        exit(False);

      ModuleID := Hash(AFileName);
      if not Modules.FindOnly(ModuleID, CurrentXModule) then begin
        CurrentXModule := TTopazXModule.Create(Self, AFileName, '');
        Modules[ModuleID] := CurrentXModule;
      end;

      for I := 0 to Statements.Count-1 do begin
        SetLength(BCode, 0);
        EnterInstructionLock;
        try
          Emitter.Emit(Statements[I], BCode, ModuleID);

          if Assigned(FOnByteCodeEmitted) then
            FOnByteCodeEmitted(BCode, Runnable);
        finally
          LeaveInstructionLock;
        end;

        if KeyboardInterrupted then
          CancelKeyboardInterrupt;

        if Runnable then
          RunCode(BCode, AFileName, ACode, Emitter, True);
      end;

      while IsAsyncCodeRunning do begin
        CheckExecutionControl;
        TThread.Yield;
      end;
    finally
      if Assigned(Statements) then begin
        Emitter.AdoptKernelHelpers(Statements);
        Statements.Free;
      end;

      if KeyboardInterrupted then
        CancelKeyboardInterrupt;
    end;
  except
    on E: ETopazExit do begin
      Result := False;
      FLastError.Occured := True;
      FLastError.Message := E{%H-}.ToString;
      FLastError.Code := E.Code;
      FLastError.Kind := ETopazExit;
    end;
    on E: ETopazError do begin
      Result := False;
      FLastError.Occured := True;
      FLastError.Message := E.ToString;
      FLastError.Code := E.Code;
      FLastError.Kind := ETopazExceptionClass(E.ClassType);
    end;
    on E: EAccessViolation do begin
      Result := False;
      FLastError.Occured := True;
      FLastError.Message := TopazRuntimeErrorNames[recAccessViolation];
      FLastError.Code := Ord(recAccessViolation);
      FLastError.Kind := ETopazRuntimeError;
      DumpExceptionBackTrace(StdErr);
    end;
    on E: Exception do begin
      Result := False;
      FLastError.Occured := True;
      FLastError.Message := TopazOtherErrorName + ': ' + e{%H-}.ToString;
      FLastError.Code := -1;
      FLastError.Kind := ETopazException;
    end;
  end;
end;

function TTopazXVirtualMachine.RunFromFile(const AFileName: TTopazSourceString
  ): Boolean;
var
  SS: TStringStream;
  UCode: UnicodeString;
  ReadError: ETopazSyntaxError;
begin
  Result := True;
  FLastError.Clear;

  try
    SS := TStringStream.Create;
    try
      SS.LoadFromFile(String(AFileName));
      UCode := SS.UnicodeDataString;
    finally
      SS.Free;
    end;
  except
    Result := False;
    FLastError.Occured := true;
    ReadError := ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
      TTopazSourcePosition.Empty, secReadFile, [AFileName]);
    try
      FLastError.Message := ReadError.ToString;
    finally
      ReadError.Free;
    end;
    FLastError.Code := -2;
    FLastError.Kind := ETopazSyntaxError;
    exit;
  end;

  try
    Result := Run(AFileName, UCode);
  finally
    UCode := '';
  end;
end;

procedure TTopazXVirtualMachine.AddGlobalType(AType: TTopazXType);
var
  NHash: UInt32;
begin
  if not Assigned(AType) then exit;

  NHash := AType.NameHash;

  if FGlobalTypes.FindOnly(NHash) then
    exit;

  FGlobalTypes[NHash] := AType;
  AType.FVM := Self;
  AType.Setup;
end;

procedure TTopazXVirtualMachine.AddGlobalVariable(AVarConst: TTopazXAnyVariable);
var
  NHash: UInt32;
begin
  if not Assigned(AVarConst) then
    exit;

  AVarConst.Collector := FGC;
  NHash := AVarConst.NameHash;

  if FGlobalVarConst.FindOnly(NHash) then
    exit;

  FGlobalVarConst.AddAnyVariable(AVarConst);
end;

function TTopazXVirtualMachine.AddEnumType(AName: UnicodeString;
  const ANames: array of UnicodeString; const AValues: array of Int64;
  AModuleID: UInt32): Boolean;
var
  TMod: TTopazXModule;
  Typ: TTopazXTypeEnum;
  HName: UInt32;
  I: SizeInt;
  SourceName: UnicodeString;
begin
  Result := False;
  if (AName = '') or (Length(ANames) = 0) then
    exit;

  SourceName := AName;
  AName := TopazUpperCase(AName);
  HName := Hash(AName);
  if HasType(AModuleID, HName) or HasGlobalType(HName) then
    exit;

  Typ := TTopazXTypeEnum.Create(AName);
  Typ.SourceName := SourceName;
  Typ.FVM := Self;
  Typ.Setup;
  for I := Low(ANames) to High(ANames) do
    Typ.AddValue(ANames[I], AValues[I]);

  if FModules.FindOnly(AModuleID, TMod) then begin
    TMod.AddType(Typ);
    Result := True;
  end else
    Typ.Free;
end;

function TTopazXVirtualMachine.AddAliasType(AName: UnicodeString; ATypeID:
  UInt32; AModuleID: UInt32): Boolean;
var
  TMod: TTopazXModule;
  Typ, ResTyp: TTopazXType;
  HName: UInt32;
begin
  Result := False;
  Typ := TTopazXType(GetType(AModuleID, ATypeID));

  if not Assigned(Typ) or (AName = '') then
    exit;

  AName := TopazUpperCase(AName);
  HName := Hash(AName);

  if HasType(AModuleID, HName) or HasGlobalType(HName) then
    exit;

  ResTyp := TTopazXTypeAlias.Create(AName, Typ);
  ResTyp.FVM := Self;
  ResTyp.Setup;

  if FModules.FindOnly(AModuleID, TMod) then
    TMod.AddType(ResTyp)
  else
    FGlobalTypes[HName] := ResTyp;

  Result := True;
end;

function TTopazXVirtualMachine.RangeNameFree(const AName: UnicodeString;
  AModuleID: UInt32): Boolean;
var
  HName: UInt32;
begin
  HName := Hash(AName);
  Result := (AName <> '') and not HasType(AModuleID, HName) and not HasGlobalType(HName);
end;

procedure TTopazXVirtualMachine.RegisterRangeType(AType: TTopazXType;
  const AName: UnicodeString; AModuleID: UInt32);
var
  TMod: TTopazXModule;
begin
  AType.FVM := Self;
  AType.Setup;

  if FModules.FindOnly(AModuleID, TMod) then
    TMod.AddType(AType)
  else
    FGlobalTypes[Hash(AName)] := AType;
end;

function TTopazXVirtualMachine.AddIntegerRange(AName: UnicodeString; AFrom,
  ATo: Int64; AModuleID: UInt32): Boolean;
begin
  AName := TopazUpperCase(AName);
  Result := (AFrom <= ATo) and RangeNameFree(AName, AModuleID);
  if Result then
    RegisterRangeType(TTopazXTypeIntegerRange.Create(AFrom, ATo, AName), AName, AModuleID);
end;

function TTopazXVirtualMachine.AddFloatRange(AName: UnicodeString; AFrom,
  ATo: Double; AModuleID: UInt32): Boolean;
begin
  AName := TopazUpperCase(AName);
  Result := (AFrom <= ATo) and RangeNameFree(AName, AModuleID);
  if Result then
    RegisterRangeType(TTopazXTypeFloatRange.Create(AFrom, ATo, AName), AName, AModuleID);
end;

function TTopazXVirtualMachine.AddCharRange(AName: UnicodeString; AFrom,
  ATo: WideChar; AModuleID: UInt32): Boolean;
begin
  AName := TopazUpperCase(AName);
  Result := (AFrom <= ATo) and RangeNameFree(AName, AModuleID);
  if Result then
    RegisterRangeType(TTopazXTypeCharRange.Create(AFrom, ATo, AName), AName, AModuleID);
end;

function TTopazXVirtualMachine.AddStringRange(AName: UnicodeString; const AFrom,
  ATo: UnicodeString; AModuleID: UInt32): Boolean;
begin
  AName := TopazUpperCase(AName);
  Result := (AFrom <= ATo) and RangeNameFree(AName, AModuleID);
  if Result then
    RegisterRangeType(TTopazXTypeStringRange.Create(AFrom, ATo, AName), AName, AModuleID);
end;

function TTopazXVirtualMachine.AddArrayType(AName: UnicodeString;
  ATypeID: UInt32; AModuleID: UInt32): Boolean;
var
  Typ: TTopazXType;
begin
  Typ := TTopazXType(GetType(AModuleID, ATypeID));
  Result := Assigned(Typ) and AddArrayTypeOf(Typ, AName, AModuleID);
end;

function TTopazXVirtualMachine.AddArrayTypeOf(AElement: TTopazXType;
  const AName: UnicodeString; AModuleID: UInt32): Boolean;
var
  TMod: TTopazXModule;
  ResTyp: TTopazXType;
  TName: UnicodeString;
  HName: UInt32;
begin
  Result := False;
  if AName = '' then
    TName := 'ARRAY(' + AElement.Name + ')'
  else
    TName := AName;
  HName := Hash(TName);

  if HasType(AModuleID, HName) or HasGlobalType(HName) then
    exit;

  ResTyp := TTopazXTypeArray.Create(AElement);
  if AName <> '' then
    ResTyp.CustomName := AName;
  ResTyp.FVM := Self;
  ResTyp.Setup;

  if FModules.FindOnly(AModuleID, TMod) then
    TMod.AddType(ResTyp)
  else
    FGlobalTypes[HName] := ResTyp;

  Result := True;
end;

function TTopazXVirtualMachine.AddMapType(AName: UnicodeString; AKeysID,
  AValuesID: UInt32; AModuleID: UInt32): Boolean;
var
  TMod: TTopazXModule;
  KTyp, VTyp, ResTyp: TTopazXType;
  TName: UnicodeString;
  HName: UInt32;
begin
  Result := False;
  KTyp := TTopazXType(GetType(AModuleID, AKeysID));
  VTyp := TTopazXType(GetType(AModuleID, AValuesID));

  if not Assigned(KTyp) or not Assigned(VTyp) then
    exit;

  if AName = '' then
    TName := 'MAP(' + KTyp.Name + ', ' + VTyp.Name + ')'
  else
    TName := AName;
  HName := Hash(TName);

  if HasType(AModuleID, HName) or HasGlobalType(HName) then
    exit;

  ResTyp := TTopazXTypeMap.Create(KTyp, VTyp);
  if AName <> '' then
    ResTyp.CustomName := AName;
  ResTyp.FVM := Self;
  ResTyp.Setup;

  if FModules.FindOnly(AModuleID, TMod) then
    TMod.AddType(ResTyp)
  else
    FGlobalTypes[HName] := ResTyp;

  Result := True;
end;

function TTopazXVirtualMachine.AddTaskType(AName: UnicodeString;
  ATypeID: UInt32; AModuleID: UInt32): Boolean;
var
  TMod: TTopazXModule;
  Typ, ResTyp: TTopazXType;
  TName: UnicodeString;
  HName: UInt32;
begin
  Result := False;
  Typ := TTopazXType(GetType(AModuleID, ATypeID));

  if not Assigned(Typ) then
    exit;

  if AName = '' then
    TName := 'TASK(' + Typ.Name + ')'
  else
    TName := AName;
  HName := Hash(TName);

  if HasType(AModuleID, HName) or HasGlobalType(HName) then
    exit;

  ResTyp := TTopazXTypeTask.Create(Typ);
  if AName <> '' then
    ResTyp.CustomName := AName;
  ResTyp.FVM := Self;
  ResTyp.Setup;

  if FModules.FindOnly(AModuleID, TMod) then
    TMod.AddType(ResTyp)
  else
    FGlobalTypes[HName] := ResTyp;

  Result := True;
end;

function TTopazXVirtualMachine.AddRecordType(AName: UnicodeString; AUnion:
  Boolean; AFields: array of Pointer; AInit, AFinal: TTopazVirtualByteCode;
  AModuleID: UInt32): Boolean;
var
  I: SizeInt;
  HName: UInt32;
  ResTyp: TTopazXTypeRecord;
  TMod: TTopazXModule;
begin
  Result := False;
  AName := TopazUpperCase(AName);
  HName := Hash(AName);

  if (AName = '') or HasType(AModuleID, HName) or HasGlobalType(HName) then
    exit;

  ResTyp := TTopazXTypeRecord.Create(AName, AUnion);
  ResTyp.FVM := Self;
  ResTyp.ConstructorCode := AInit;
  ResTyp.DestructorCode := AFinal;
  ResTyp.ModuleID := AModuleID;
  ResTyp.Setup;

  for I := Low(AFields) to High(AFields) do
    ResTyp.AddField(TTopazXTypeRecordField(AFields[I]));

  if FModules.FindOnly(AModuleID, TMod) then
    TMod.AddType(ResTyp)
  else
    FGlobalTypes[HName] := ResTyp;

  Result := True;
end;

function TTopazXVirtualMachine.AddEventType(AName: UnicodeString;
  AProto: TTopazFunctionPrototype; AModuleID: UInt32): Boolean;
var
  HName: UInt32;
  ResTyp: TTopazXType;
  TMod: TTopazXModule;
begin
  Result := False;
  AName := TopazUpperCase(AName);
  if AName <> '' then
    HName := Hash(AName)
  else
    HName := Hash('EVENT(' + IntToHex(AProto.HashCache) + ')');

  if HasType(AModuleID, HName) or HasGlobalType(HName) then
    exit;

  ResTyp := TTopazXTypeEvent.Create(AProto);
  if AName <> '' then
    ResTyp.CustomName := AName;
  ResTyp.FVM := Self;
  ResTyp.Setup;

  if FModules.FindOnly(AModuleID, TMod) then
    TMod.AddType(ResTyp)
  else
    FGlobalTypes[ResTyp.NameHash] := ResTyp;

  Result := True;
end;

function TTopazXVirtualMachine.HasGlobalType(AID: UInt32): Boolean;
begin
  Result := GlobalTypes.FindOnly(AID);
end;

function TTopazXVirtualMachine.HasType(AModuleID, ATypeID: UInt32): Boolean;
var
  M: TTopazXModule;
begin
  Result := FModules.FindOnly(AModuleID, M) and
    (M.Types.FindOnly(ATypeID) or M.ImportedTypes.FindOnly(ATypeID));
end;

function TTopazXVirtualMachine.GetGlobalType(AID: UInt32): Pointer;
begin
  Result := FGlobalTypes.Find(AID);
end;

function TTopazXVirtualMachine.GetType(AModuleID, AID: UInt32): Pointer;
var
  M: TTopazXModule;
begin
  Result := nil;

  if FModules.FindOnly(AModuleID, M) then begin
    Result := M.Types.Find(AID);
    if not Assigned(Result) then
      Result := M.ImportedTypes.Find(AID);
    if not Assigned(Result) then
      Result := M.MainFrame.ImportedTypes.Find(AID);
  end;

  if not Assigned(Result) then
    Result := GetGlobalType(AID);
end;

function TTopazXVirtualMachine.GetTypeKind(APtr: Pointer): Byte;
begin
  Result := inherited GetTypeKind(APtr);

  if Assigned(APtr) then
    Result := Ord(TTopazXType(APtr).CurrentKind);
end;

function TTopazXVirtualMachine.GetTypeSize(APtr: Pointer): SizeInt;
begin
  Result := inherited GetTypeSize(APtr);

  if Assigned(APtr) then
    Result := TTopazXType(APtr).TypeSize;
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

function TTopazXVirtualMachine.GetObjectKind(AObject: Pointer): Byte;
begin
  Result := 0;

  if not Assigned(AObject) then
    exit;

  Result := Ord(TTopazXObject(AObject).CoreObjectKind);
end;

function TTopazXVirtualMachine.IsTypeDeclarable(AType: TObject): Boolean;
begin
  Result := inherited IsTypeDeclarable(AType);

  if AType is TTopazXType then
    Result := TTopazXType(AType).IsDeclarable;
end;

function TTopazXVirtualMachine.CreateObjectUnicode(AText: UnicodeString):
  Pointer;
begin
  Result := TTopazXTypeString(BasicTypeByKind(okUnicodeString)).CreateObjectUnicode(AText, True);
  Result := FGC.RetrieveLiteral(TTopazXManagedObject(Result));
end;

function TTopazXVirtualMachine.CreateObjectChar(AChar: Char): Pointer;
begin
  Result := TTopazXTypeChar(BasicTypeByKind(okChar)).CreateObjectChar(AChar, True);
  Result := FGC.RetrieveLiteral(TTopazXManagedObject(Result));
end;

function TTopazXVirtualMachine.CreateObjectWideChar(AChar: WideChar): Pointer;
begin
  Result := TTopazXTypeChar(BasicTypeByKind(okWideChar)).CreateObjectWideChar(AChar, True);
  Result := FGC.RetrieveLiteral(TTopazXManagedObject(Result));
end;

function TTopazXVirtualMachine.CreateObjectInteger(ANumber: LongInt): Pointer;
begin
  Result := TTopazXTypeInteger(BasicTypeByKind(okLongInt)).CreateObjectNormal(ANumber, True);
  Result := FGC.RetrieveLiteral(TTopazXManagedObject(Result));
end;

function TTopazXVirtualMachine.CreateObjectLongInteger(ANumber: Int64): Pointer;
begin
  Result := TTopazXTypeInteger(BasicTypeByKind(okInt64)).CreateObjectLong(ANumber, True);
  Result := FGC.RetrieveLiteral(TTopazXManagedObject(Result));
end;

function TTopazXVirtualMachine.CreateObjectTinyNatural(ANumber: Byte): Pointer;
begin
  Result := TTopazXTypeInteger(BasicTypeByKind(okByte)).CreateObjectTiny(ANumber, True);
  Result := FGC.RetrieveLiteral(TTopazXManagedObject(Result));
end;

function TTopazXVirtualMachine.CreateObjectLongNatural(ANumber: QWord): Pointer;
begin
  Result := TTopazXTypeNatural(BasicTypeByKind(okQWord)).CreateObjectLong(ANumber, True);
  Result := FGC.RetrieveLiteral(TTopazXManagedObject(Result));
end;

function TTopazXVirtualMachine.CreateObjectFloat(ANumber: Double): Pointer;
begin
  Result := TTopazXTypeFloat(BasicTypeByKind(okDouble)).CreateObjectDouble(ANumber, True);
  Result := FGC.RetrieveLiteral(TTopazXManagedObject(Result));
end;

function TTopazXVirtualMachine.CreateObjectBoolean(AValue: Boolean): Pointer;
begin
  Result := TTopazXTypeBoolean(BasicTypeByKind(okBoolean)).CreateObject(AValue, True);
  Result := FGC.RetrieveLiteral(TTopazXManagedObject(Result));
end;

function TTopazXVirtualMachine.CreateObjectDouble(AValue: Double): Pointer;
begin
  Result := TTopazXTypeFloat(BasicTypeByKind(okDouble)).CreateObjectDouble(AValue, True);
  Result := FGC.RetrieveLiteral(TTopazXManagedObject(Result));
end;

function TTopazXVirtualMachine.CreateRecordField(AName: UnicodeString; AType:
  Pointer; ASize: SizeInt): Pointer;
begin
  Result := nil;

  if not Assigned(AType) then
    exit;

  Result := TTopazXTypeRecordField.Create(Hash(TopazUpperCase(AName)), TTopazXType(AType), ASize);
end;

function TTopazXVirtualMachine.CreateRecordField(AName: UnicodeString;
  ASubFields: array of Pointer): Pointer;
begin
  Result := CreateRecordField(AName, ASubFields, False);
end;

function TTopazXVirtualMachine.CreateRecordField(AName: UnicodeString;
  ASubFields: array of Pointer; AIsUnion: Boolean): Pointer;
var
  I: SizeInt;
  Offset: SizeUInt = 0;
  Alignment: SizeUInt;
  SFields: TTopazXTypeRecordFieldList = nil;
begin
  Result := nil;
  SetLength(SFields, Length(ASubFields));

  for I := Low(SFields) to High(SFields) do begin
    if not Assigned(ASubFields[I]) then
      exit;

    SFields[I] := TTopazXTypeRecordField(ASubFields[I]);

    Alignment := RecordFieldAlignment(SFields[I]);
    if AIsUnion then begin
      SFields[I].Offset := 0;
    end else begin
      SFields[I].Offset := AlignRecordOffset(Offset, Alignment);
      Offset := SFields[I].Offset + SFields[I].FullSize;
    end;
  end;

  Result := TTopazXTypeRecordField.Create(Hash(TopazUpperCase(AName)),
    SFields, AIsUnion);
end;

procedure TTopazXVirtualMachine.HandleBreakpoint(AState: Pointer);
var
  State: PTopazXVirtualMachineRunState absolute AState;
begin
  if not Assigned(AState) then
    exit;

  StartDebugging(State);
end;

procedure TTopazXVirtualMachine.StartDebugging(
  AState: PTopazXVirtualMachineRunState);
begin
  if Assigned(FOnBreakpoint) then begin
    FOnBreakpoint(AState);
    exit;
  end;

  with TTopazXVirtualMachineDebugState.Create(Self, AState) do
  try
    ExecuteDebugger;
  finally
    Free;
  end;
end;

function TTopazXVirtualMachine.BasicTypeByKind(AKind: TTopazObjectKind
  ): TTopazXType;
begin
  Result := FBasicTypes[AKind];
  if not Assigned(Result) then
    Result := GlobalTypes[TopazInbuiltBasicHashes[AKind]];
end;

procedure TTopazXVirtualMachine.SendWarning(AKind: TTopazWarningCode;
  AFileName, AMsg: UnicodeString; APos: TTopazSourcePosition);
begin
  if FVerbosity <> vmvLoud then exit;

  if Assigned(FOnWarning) then
    FOnWarning(AKind, AFileName, AMsg, APos);
end;

function TTopazXVirtualMachine.IsAsyncCodeRunning: Boolean;
begin
  Result := InterLockedExchangeAdd64(FAsyncCallCount, 0) > 0;
end;

function GetInstructionLockState(AVM: TTopazXVirtualMachine;
  ACreate: Boolean): PTopazXInstructionLockState;
begin
  Result := TopazInstructionLockStates;
  while Assigned(Result) and (Result^.VM <> AVM) do
    Result := Result^.Next;

  if not Assigned(Result) and ACreate then begin
    New(Result);
    Result^.VM := AVM;
    Result^.Depth := 0;
    Result^.Next := TopazInstructionLockStates;
    TopazInstructionLockStates := Result;
  end;
end;

procedure TTopazXVirtualMachine.EnterInstructionLock;
var
  LockState: PTopazXInstructionLockState;
begin
  LockState := GetInstructionLockState(Self, True);
  if not FICS.TryEnter then begin
    InterlockedIncrement(TopazLockWaiters);
    try
      FICS.Enter;
    finally
      InterlockedDecrement(TopazLockWaiters);
    end;
  end;
  Inc(LockState^.Depth);
end;

procedure TTopazXVirtualMachine.LeaveInstructionLock;
var
  LockState: PTopazXInstructionLockState;
begin
  LockState := GetInstructionLockState(Self, False);
  if not Assigned(LockState) or (LockState^.Depth = 0) then
    raise Exception.Create(TopazMessage(tmUnbalancedVMInstructionLockRelease));

  FICS.Leave;
  Dec(LockState^.Depth);
end;

function TTopazXVirtualMachine.SuspendInstructionLock: SizeInt;
var
  LockState: PTopazXInstructionLockState;
  I: SizeInt;
begin
  LockState := GetInstructionLockState(Self, False);
  if not Assigned(LockState) then
    Exit(0);

  Result := LockState^.Depth;
  LockState^.Depth := 0;
  for I := 1 to Result do
    FICS.Leave;
end;

function TTopazXVirtualMachine.BeginBlocking: SizeInt;
begin
  Result := SuspendInstructionLock;
end;

procedure TTopazXVirtualMachine.EndBlocking(ADepth: SizeInt);
begin
  ResumeInstructionLock(ADepth);
end;

procedure TTopazXVirtualMachine.ResumeInstructionLock(ALockDepth: SizeInt);
var
  I: SizeInt;
begin
  for I := 1 to ALockDepth do
    EnterInstructionLock;
end;

procedure TTopazXVirtualMachine.CheckExecutionControl;
var
  Paused, Stopped: Boolean;
begin
  repeat
    FExecutionControlLock.Acquire;
    try
      Paused := FExecutionPaused;
      Stopped := FExecutionStopped;
    finally
      FExecutionControlLock.Release;
    end;

    if Stopped then
      raise ETopazRuntimeError.Create(recKeyboardInterrupt, []);
    if Paused then
      FExecutionControlEvent.WaitFor(50);
  until not Paused;
end;

function TTopazXVirtualMachine.NeedsDestructor(AObject: TTopazXManagedObject): Boolean;
var
  Candidate: TTopazXObject;
  Target: TTopazXType;
begin
  Result := False;
  if not (AObject is TTopazXObject) then
    exit;
  Candidate := TTopazXObject(AObject);
  if not Assigned(Candidate.FTyp) or not Assigned(Candidate.FData) then
    exit;

  Target := Candidate.GetTargetType;
  if Target is TTopazXTypeComponent then
    exit(not Candidate.IsFinalized and
      Assigned(TTopazXTypeComponent(Target).DefaultDestructor.Code));

  Result := (Candidate.FTyp.WithoutAlias is TTopazXTypeRecord) and
    Assigned(TTopazXTypeRecord(Candidate.FTyp.WithoutAlias).DestructorCode) and
    (Candidate.FTypData is TTopazXTypeRecordData) and
    TTopazXTypeRecordData(Candidate.FTypData).OwnsStorage and
    not TTopazXTypeRecordData(Candidate.FTypData).Destructed;
end;

procedure TTopazXVirtualMachine.RunDestructor(AObject: TTopazXObject);
var
  Target: TTopazXType;
  Message: TTopazSourceString;
begin
  try
    Target := AObject.GetTargetType;
    if Target is TTopazXTypeComponent then begin
      AObject.IsFinalized := True;
      RunChunk(TTopazXTypeComponent(Target).DefaultDestructor, AObject);
    end else
      TTopazXTypeRecord(AObject.FTyp.WithoutAlias).Destruct(AObject);
  except
    on E: Exception do begin
      if E is ETopazError then
        Message := ETopazError(E).ToString
      else
        Message := TopazOtherErrorName + ': ' + E{%H-}.ToString;
      {$push}{$I-}
      WriteLn(StdErr, Message);
      IOResult;
      {$pop}
    end;
  end;
end;

procedure TTopazXVirtualMachine.RunPendingDestructors;
var
  Item: TTopazXManagedObject;
begin
  if FRunningDestructors or FShuttingDown then
    exit;

  EnterInstructionLock;
  try
    FRunningDestructors := True;
    try
      Item := FGC.TakePendingFinalizer;
      while Assigned(Item) do begin
        try
          if NeedsDestructor(Item) then
            RunDestructor(TTopazXObject(Item));
        finally
          FGC.RemoveRoot(Item);
        end;
        Item := FGC.TakePendingFinalizer;
      end;
    finally
      FRunningDestructors := False;
    end;
  finally
    LeaveInstructionLock;
  end;
end;

procedure TTopazXVirtualMachine.CheckGarbageCollection;
begin
  EnterInstructionLock;
  try
    FGC.AutoCollect;
    RunPendingDestructors;
    ReclaimCallbacks;
  finally
    LeaveInstructionLock;
  end;
end;

procedure TTopazXVirtualMachine.CollectWhenIdle;
begin
  EnterInstructionLock;
  try
    FGC.CollectWhenIdle;
    RunPendingDestructors;
  finally
    LeaveInstructionLock;
  end;
end;

procedure TTopazXVirtualMachine.PauseExecution;
begin
  FExecutionControlLock.Acquire;
  try
    if FExecutionStopped then
      exit;
    FExecutionPaused := True;
    FExecutionControlEvent.ResetEvent;
  finally
    FExecutionControlLock.Release;
  end;
end;

procedure TTopazXVirtualMachine.ResumeExecution;
begin
  FExecutionControlLock.Acquire;
  try
    FExecutionPaused := False;
    FExecutionControlEvent.SetEvent;
  finally
    FExecutionControlLock.Release;
  end;
end;

procedure TTopazXVirtualMachine.StopExecution;
begin
  FExecutionControlLock.Acquire;
  try
    FExecutionStopped := True;
    FExecutionPaused := False;
    FExecutionControlEvent.SetEvent;
  finally
    FExecutionControlLock.Release;
  end;
end;

function TTopazXVirtualMachine.ImportPackage(AName, APath: UnicodeString
  ): Boolean;
var
  HName: UInt32;
  Search: TSearchRec;
  PackageDir: UnicodeString;
begin
  Result := FPackages.HasPackage(AName);
  HName := Hash(TopazUpperCase(AName));

  if Result then begin
    if not FModules.FindOnly(HName) then
      FModules[HName] := TTopazXModule.Create(Self, APath, '');

    exit;
  end;

  Result := FPackages.LoadPackage(ConcatPaths([APath, AName, 'package.tpk']), True);

  if not Result then
    Result := FPackages.LoadPackage(ConcatPaths([FPackages.Path, AName, 'package.tpk']), True);

  if not Result and
    (FindFirst(IncludeTrailingPathDelimiter(FPackages.Path) + '*', faDirectory, Search) = 0) then
  try
    repeat
      if ((Search.Attr and faDirectory) <> 0) and
        (TopazUpperCase(Search.Name) = TopazUpperCase(AName)) then begin
        PackageDir := ConcatPaths([FPackages.Path, Search.Name, 'package.tpk']);
        Result := FPackages.LoadPackage(PackageDir, True);
        if Result then Break;
      end;
    until FindNext(Search) <> 0;
  finally
    FindClose(Search);
  end;

  if Result then
    FModules[HName] := TTopazXModule.Create(Self, APath, '');
end;

function TTopazXVirtualMachine.ImportModuleFromPackage(
  ANamespace: array of UnicodeString): Boolean;
var
  I: SizeInt;
  Pkg, Src, MName, FName: TTopazSourceString;
  Module: TTopazXModule;
  IPkg: TTopazPackage;
begin
  Pkg := TopazUpperCase(ANamespace[0]);

  MName := '';
  for I := Low(ANamespace) to High(ANamespace) do begin
    MName += TopazUpperCase(ANamespace[I]);
    if I < High(ANamespace) then
      MName += '.';
  end;

  if FModules.FindOnly(Hash(MName), Module) then
    exit(True);

  if not FModules.FindOnly(Hash(Pkg)) then begin
    if Packages.GetPackage(Pkg, IPkg) then begin
      if not ImportPackage(IPkg.Name, IPkg.Path) then
        raise ETopazRuntimeError.Create(recInvalidPackage, [ANamespace[0]]);
    end else if not ImportPackage(ANamespace[0], '') then
      raise ETopazRuntimeError.Create(recInvalidPackage, [ANamespace[0]]);

    FModules.FindOnly(Hash(Pkg), Module);
  end;

  MName := '';
  for I := 1 to High(ANamespace) do begin
    MName += ANamespace[I];
    if I < High(ANamespace) then
      MName += '.';
  end;

  if Packages.GetPackage(Pkg, IPkg) then
    FPackages.VerifyRequirements(IPkg);

  Result := FPackages.LoadModuleSource(Pkg, MName, FName, Src);
  if Result then
    LoadModule(ANamespace, FName, Src);
end;

function TTopazXVirtualMachine.ImportModuleFromFile(
  ANamespace: array of UnicodeString; APath: UnicodeString; AModuleID: UInt32
  ): Boolean;
var
  Nsp, FileName, Src: UnicodeString;
  I: SizeInt;
  SS: TStringStream;
begin
  Result := False;
  Nsp := '';

  for I := Low(ANamespace) to High(ANamespace) do begin
    Nsp += ANamespace[I];
    if I < High(ANamespace) then
      Nsp += '.';
  end;

  if TopazUpperCase(ANamespace[0]) = 'CORE' then
    exit(FModules.FindOnly(Hash(TopazUpperCase(Nsp))));

  FileName := Nsp + '.tpz';

  if not DirectoryExists(APath) then
    APath := ConcatPaths([ExtractFilePath(ExpandFileName(FModules[AModuleID].Location)), APath]);

  FileName := ConcatPaths([APath, FileName]);
  Result := FileExists(FileName);

  if not Result then
    raise ETopazRuntimeError.Create(recModuleFileNotFound, [Nsp, FileName]);

  try
    SS := TStringStream.Create();
    try
      SS.LoadFromFile(FileName{%H-});
      Src := SS.UnicodeDataString;
    finally
      SS.Free;
    end;
  except
    on E: EFOpenError do
      raise ETopazRuntimeError.Create(recSourceReadFailed, [FileName, E.Message]);
    on E: EReadError do
      raise ETopazRuntimeError.Create(recSourceReadFailed, [FileName, E.Message]);
  end;

  LoadModule(ANamespace, FileName, Src);
end;

function TTopazXVirtualMachine.ImportModuleNames(ANamespace: array of UnicodeString;
  ANames, AAliases: array of UInt32; AImportScope, AEmitter: TObject;
  AImportAll: Boolean): Boolean;
var
  I: SizeInt;
  ModuleName: UnicodeString;
  SourceName: UInt32;
  AliasName: UInt32;
  SourceModule: TTopazXModule;
  TargetFrame: TTopazXStackFrame;
  Variable: TTopazXAnyVariable;
  Typ: TTopazXType;
  VariableIterator: TTopazXVarConstMap.TTopazHashMapIterator;
  TypeIterator: TTopazXTypes.TTopazHashMapIterator;
  Emitter: TTopazXEmitter;
begin
  Result := False;
  if (Length(ANamespace) = 0) or
     ((not AImportAll) and (Length(ANames) <> Length(AAliases))) or
     not (AImportScope is TTopazXStackFrame) or
     not (AEmitter is TTopazXEmitter) then exit;

  ModuleName := '';
  for I := Low(ANamespace) to High(ANamespace) do begin
    if I > Low(ANamespace) then
      ModuleName += '.';
    ModuleName += TopazUpperCase(ANamespace[I]);
  end;

  if not FModules.FindOnly(Hash(ModuleName), SourceModule) then
    exit;

  TargetFrame := TTopazXStackFrame(AImportScope);
  Emitter := TTopazXEmitter(AEmitter);

  if AImportAll then begin
    TargetFrame.EnsureImportedGlobals;
    VariableIterator := SourceModule.Globals.First;
    while VariableIterator.IsPresent do begin
      TargetFrame.ImportedGlobals[VariableIterator.Node^.Key] :=
        VariableIterator.Node^.Value;
      VariableIterator.Next;
    end;
    for I := 0 to SourceModule.MainFrame.Chunk.Locals.LSize - 1 do
      if Assigned(SourceModule.MainFrame.Chunk.Locals.L[I].Variable) then
        TargetFrame.ImportedGlobals[
          SourceModule.MainFrame.Chunk.Locals.L[I].Variable.NameHash] :=
          SourceModule.MainFrame.Chunk.Locals.L[I].Variable;

    TargetFrame.EnsureImportedTypes;
    TypeIterator := SourceModule.Types.First;
    while TypeIterator.IsPresent do begin
      TargetFrame.ImportedTypes[TypeIterator.Node^.Key] :=
        TypeIterator.Node^.Value;
      TypeIterator.Next;
    end;

    exit(True);
  end;

  TargetFrame.EnsureImportedGlobals;
  VariableIterator := SourceModule.Globals.First;
  while VariableIterator.IsPresent do begin
    TargetFrame.ImportedGlobals[VariableIterator.Node^.Key] :=
      VariableIterator.Node^.Value;
    VariableIterator.Next;
  end;
  for I := 0 to SourceModule.MainFrame.Chunk.Locals.LSize - 1 do
    if Assigned(SourceModule.MainFrame.Chunk.Locals.L[I].Variable) then
      TargetFrame.ImportedGlobals[
        SourceModule.MainFrame.Chunk.Locals.L[I].Variable.NameHash] :=
        SourceModule.MainFrame.Chunk.Locals.L[I].Variable;
  TargetFrame.EnsureImportedTypes;
  TypeIterator := SourceModule.Types.First;
  while TypeIterator.IsPresent do begin
    TargetFrame.ImportedTypes[TypeIterator.Node^.Key] :=
      TypeIterator.Node^.Value;
    TypeIterator.Next;
  end;

  for I := Low(ANames) to High(ANames) do begin
    SourceName := ANames[I];
    AliasName := AAliases[I];

    if SourceModule.Globals.FindOnly(SourceName, Variable) then begin
      TargetFrame.EnsureImportedGlobals;
      TargetFrame.ImportedGlobals[AliasName] := Variable
    end else if SourceModule.MainFrame.Chunk.Locals.Find(SourceName, Variable) then begin
      TargetFrame.EnsureImportedGlobals;
      TargetFrame.ImportedGlobals[AliasName] := Variable
    end else if SourceModule.Types.FindOnly(SourceName, Typ) then begin
      TargetFrame.EnsureImportedTypes;
      TargetFrame.ImportedTypes[AliasName] := Typ
    end else
      raise ETopazRuntimeError.Create(Ord(recUnknownIdentifier),
        [Emitter.GetName(SourceName)], True);
  end;

  Result := True;
end;

{ TTopazXVirtualMachineDebugState }

constructor TTopazXVirtualMachineDebugState.Create(AVM: TTopazXVirtualMachine;
  AState: PTopazXVirtualMachineRunState);
begin
  inherited Create;

  FVM := AVM;
  FState := AState;
end;

procedure TTopazXVirtualMachineDebugState.ExecuteDebugger;

  procedure WriteInvalidCmd;
  begin
    ConsoleWriteFast('[?]' + LineEnding);
  end;

  function PrintFullCode: UnicodeString;
  var
    i: SizeInt;
  begin
    Result := '';

    for i := Low(FState^.Code) to High(FState^.Code) do
      ConsoleWriteFast(UnicodeFormat('%d: %s %s' + LineEnding, [
        i,
        FState^.Code[i].ToString,
        IfThen(i = FState^.Position, '<--', '')
      ]));
  end;

  function PrintModules: UnicodeString;
  var
    i: SizeInt;
  begin
    Result := UnicodeFormat('Current module: $%x::%s' + LineEnding, [
      FState^.CurrentModule, FVM.Modules[FState^.CurrentModule].Location
    ]);

    if Length(FState^.LoadedModules) = 0 then
      exit;

    Result += 'Loaded modules:' + LineEnding;

    for i := Low(FState^.LoadedModules) to High(FState^.LoadedModules) do
      Result += UnicodeFormat('- $%x::%s' + LineEnding, [
        FState^.LoadedModules[i], FVM.Modules[FState^.LoadedModules[i]].Location
      ]);
  end;

  procedure ClearBPs;
  var
    i: SizeInt;
  begin
    for i := Low(FState^.Code) to High(FState^.Code) do
      FState^.Code[i].HasBreakpoint := False;
  end;

var
  Line: String;
  Cmd: TStringArray;
  Id: SizeInt;

  function GetNumIdx(ANo: SizeInt): Boolean; inline;
  begin
    Result := TryStrToInt64(Cmd[ANo], Id) and (Id >= 0) and (Id < Length(FState^.Code));
  end;

begin
  FVM.FSCS.Enter;
  try
    while True do begin
      ConsoleWriteFast('(tdb) ');
      ConsoleFlushFast;
      Line := {%H-}Trim(ConsoleReadLine);

      Cmd := Line.ToLower.Split(' ', TStringSplitOptions.ExcludeEmpty);

      if Length(Cmd) < 1 then
        continue;

      case Cmd[0] of
        'code', 'c':
          if Length(Cmd) = 1 then
            ConsoleWriteFast(PrintFullCode)
          else
            WriteInvalidCmd;
        'position', 'pos', 'p':
          if Length(Cmd) = 1 then
            ConsoleWriteFast(FState^.Position.ToString + LineEnding)
          else
            WriteInvalidCmd;
        'f', 'file':
          if Length(Cmd) = 1 then
            ConsoleWriteFast(FState^.FileName + LineEnding)
          else
            WriteInvalidCmd;
        'flags', 'fl':
          if Length(Cmd) = 1 then
            ConsoleWriteFast(UnicodeFormat(
              'Inside critical section: %s' + LineEnding +
              'Async function: %s' + LineEnding,
              [BoolToStr(FState^.CSDepth > 0, 'yes', 'no'), BoolToStr(FState^.IsAsync, 'yes', 'no')]
            ))
          else
            WriteInvalidCmd;
        'stackframe', 'sf':
          if Length(Cmd) = 1 then
            ConsoleWriteFast(FState^.CurentStackFrame.ToString + LineEnding)
          else
            WriteInvalidCmd;
        'module', 'mod', 'm':
          if Length(Cmd) = 1 then
            ConsoleWriteFast(PrintModules)
          else
            WriteInvalidCmd;
        'step', 's':
          if FState^.Position + 1 < Length(FState^.Code) then begin
            FState^.Code[FState^.Position + 1].HasBreakpoint := True;
            break;
          end;
        'clear', 'cls':
          case Length(Cmd) of
            1: ClearBPs;
            2:
              if GetNumIdx(1) then
                FState^.Code[Id].HasBreakpoint := False
              else
                WriteInvalidCmd;
            else WriteInvalidCmd;
          end;
        'break', 'b':
          if (Length(Cmd) = 2) and GetNumIdx(1) then
            FState^.Code[Id].HasBreakpoint := True
          else
            WriteInvalidCmd;
        // todo more debugger options
        'exit', 'continue', 'e', 'cnt':
          exit;
        else
          WriteInvalidCmd;
      end;

      ConsoleFlushFast;
    end;
  finally
    ConsoleFlushFast;
    FVM.FSCS.Leave;
  end;
end;

{$if defined(Windows)}

function AddVectoredExceptionHandler(FirstHandler: ULONG; VectoredHandler: Pointer): Pointer; stdcall;
  external 'kernel32.dll' name 'AddVectoredExceptionHandler';
function RemoveVectoredExceptionHandler(VectoredHandlerHandle: Pointer): ULONG; stdcall;
  external 'kernel32.dll' name 'RemoveVectoredExceptionHandler';

function TopazExceptionHandler(ExceptionInfo: PEXCEPTION_POINTERS): LongInt; stdcall;
var
  Snapshot: PTopazStackStraceSnapshot;
begin
  if ExceptionInfo^.ExceptionRecord^.ExceptionCode = STATUS_BREAKPOINT then begin
    Snapshot := TopazStackTrace.CurrentSnapshot;

    if Assigned(Snapshot) then
      Snapshot^.VM.HandleBreakpoint(Snapshot^.State);

    {$if defined(CPUX86_64)}
    Inc(ExceptionInfo^.ContextRecord^.Rip);
    {$elseif defined(CPUI386)}
    Inc(ExceptionInfo^.ContextRecord^.Eip);
    {$elseif defined(CPUAARCH64) or defined(CPUARM64)}
    Inc(ExceptionInfo^.ContextRecord^.Pc, 4);
    {$endif}

    exit(EXCEPTION_CONTINUE_EXECUTION);
  end;

  Result := EXCEPTION_CONTINUE_SEARCH;
end;

procedure AddExceptionHandler;
begin
  AddVectoredExceptionHandler(1, @TopazExceptionHandler);
end;

procedure RemoveExceptionHandler;
begin
  RemoveVectoredExceptionHandler(@TopazExceptionHandler);
end;

{$elseif defined(Unix)}

var
  OldSigAct: sigactionrec;

procedure TopazSignalHandler(Sig: cint; Info: psiginfo; Context: PSigContext); cdecl;
var
  Snapshot: PTopazStackStraceSnapshot;
begin
  if Sig = SIGTRAP then begin
    Snapshot := TopazStackTrace.CurrentSnapshot;

    if Assigned(Snapshot) then
      Snapshot^.VM.HandleBreakpoint(Snapshot^.State);

    {$if defined(Darwin)}
      {$if defined(CPUX86_64)}
      Inc(Context^.uc_mcontext^.__ss.__rip);
      {$elseif defined(CPUAARCH64)}
      Inc(Context^.uc_mcontext^.__ss.__pc, 4);
      {$endif}
    {$elseif defined(CPUAARCH64)}
      Inc(PUContext(Context)^.uc_mcontext.pc, 4);
    {$endif}
  end;
end;

procedure AddExceptionHandler;
var
  NewAct: sigactionrec;
begin
  FillChar(NewAct, SizeOf(NewAct), 0);
  NewAct.Sa_Handler := @TopazSignalHandler;
  NewAct.Sa_Flags := SA_SIGINFO;
  fpsigemptyset(NewAct.Sa_Mask);
  fpsigaction(SIGTRAP, @NewAct, @OldSigAct);
end;

procedure RemoveExceptionHandler;
begin
  fpsigaction(SIGTRAP, @OldSigAct, nil);
end;

{$else}

procedure AddExceptionHandler;
begin
  //
end;

procedure RemoveExceptionHandler;
begin
  //
end;

{$endif}

initialization
  InitCriticalSection(DenseArrayLock);
  HostCallbacks := TList.Create;
  ExternalCallbackJITLock := TCriticalSection.Create;

  TopazXHashWait := Hash('WAIT');
  TopazXHashCancel := Hash('CANCEL');
  TopazXHashStatus := Hash('STATUS');
  TopazXHashIsDone := Hash('ISDONE');
  TopazXHashError := Hash('ERROR');
  TopazXHashErrorCode := Hash('ERRORCODE');
  TopazXHashResult := Hash('RESULT');
  TopazXHashSystem := Hash('SYSTEM');
  TopazXHashMessage := Hash('MESSAGE');
  TopazXHashException := Hash('EXCEPTION');
  TopazXHashLength := Hash('LENGTH');
  TopazXHashCount := Hash('COUNT');
  TopazXHashResize := Hash('RESIZE');
  TopazXHashFill := Hash('FILL');
  TopazXHashGet := Hash('GET');
  TopazXHashClear := Hash('CLEAR');
  TopazXHashAdd := Hash('ADD');
  TopazXHashInsert := Hash('INSERT');
  TopazXHashRemove := Hash('REMOVE');
  TopazXHashDelete := Hash('DELETE');
  TopazXHashSize := Hash('SIZE');
  TopazXHashSelf := Hash('SELF');

  SetExceptionMask(GetExceptionMask + [exZeroDivide, exOverflow, exUnderflow,
    exPrecision, exInvalidOp]);
  SetPrecisionMode(pmDouble);

  SetLength(TopazStackTrace.Snapshots, 32);
  AddExceptionHandler;

  DefaultAutoType := TTopazXTypeInteger.Create(tnsNormal);
  {$if defined(CPUX86_64) or defined(CPUAARCH64)}
  NativeInterruptHelper := @TopazNativeInterruptPoll;
  NativeLoopPollHelper := @TopazNativeLoopPoll;
  NativeYieldHelper := @TopazNativeYield;
  NativeArraySizeHelper := @TopazNativeArraySize;
  TTopazXTypeArrayData.PublishNativeLayout;
  NativeArrayInt32Helper := @TopazNativeArrayInt32;
  NativeArrayDoubleHelper := @TopazNativeArrayDouble;
  NativeArrayAddIntegerHelper := @TopazNativeArrayAddInteger;
  NativeArrayAddDoubleHelper := @TopazNativeArrayAddDouble;
  {$endif}

finalization
  RemoveExceptionHandler;

  FreeAndNil(HostCallbacks);
  if Assigned(KernelInputCache) then FreeMem(KernelInputCache);
  if Assigned(KernelOutputCache) then FreeMem(KernelOutputCache);
  DoneCriticalSection(DenseArrayLock);
  DefaultAutoType.Free;
  ExternalCallbackJITLock.Free;

end.
