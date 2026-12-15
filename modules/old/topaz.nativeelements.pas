{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Native Built-in Language Elements
}

unit Topaz.NativeElements deprecated;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}
{$WARN 5024 off : Parameter "$1" not used}

interface

uses
  {$IFDEF WINDOWS}
  Windows,
  {$ENDIF}
  Classes, SysUtils, Character,
  Topaz.Interpreter, Topaz.SourceUtils, Topaz.FastContainers, Topaz.Regex,
  Topaz.ErrorCodes;

type

  { TTopazNativeFunctions }

  TTopazNativeFunctions = class sealed
  public type
    { TFuncWrite }

    TFuncWrite = class(TTopazNativeFunction)
    protected
      function NativeCall(var AInterpreter: TTopazInterpreter; AThread: TThread;
        const AParams: array of TTopazObject; const ARefs: array of Boolean;
        const AVarRefs: array of TTopazVariable;
        const AGenerics: array of TTopazTypeDefinition): TTopazObject; override;
    public
      constructor Create;

      function Clone: TTopazCallable; override;
    end;

    { TFuncWriteLine }

    TFuncWriteLine = class(TTopazNativeFunction)
    protected
      function NativeCall(var AInterpreter: TTopazInterpreter; AThread: TThread;
        const AParams: array of TTopazObject; const ARefs: array of Boolean;
        const AVarRefs: array of TTopazVariable;
        const AGenerics: array of TTopazTypeDefinition): TTopazObject; override;
    public
      constructor Create;

      function Clone: TTopazCallable; override;
    end;

    { TFuncRead }

    TFuncRead = class(TTopazNativeFunction)
    protected
      function NativeCall(var AInterpreter: TTopazInterpreter; AThread: TThread;
        const AParams: array of TTopazObject; const ARefs: array of Boolean;
        const AVarRefs: array of TTopazVariable;
        const AGenerics: array of TTopazTypeDefinition): TTopazObject; override;
    public
      constructor Create;

      function Clone: TTopazCallable; override;
    end;

    { TFuncReadLine }

    TFuncReadLine = class(TTopazNativeFunction)
    protected
      function NativeCall(var AInterpreter: TTopazInterpreter; AThread: TThread;
        const AParams: array of TTopazObject; const ARefs: array of Boolean;
        const AVarRefs: array of TTopazVariable;
        const AGenerics: array of TTopazTypeDefinition): TTopazObject; override;
    public
      constructor Create;

      function Clone: TTopazCallable; override;
    end;

    { TFuncLn }

    TFuncLn = class(TTopazNativeFunction)
    protected
      function NativeCall(var AInterpreter: TTopazInterpreter; AThread: TThread;
        const AParams: array of TTopazObject; const ARefs: array of Boolean;
        const AVarRefs: array of TTopazVariable;
        const AGenerics: array of TTopazTypeDefinition): TTopazObject; override;
    public
      constructor Create;

      function Clone: TTopazCallable; override;
      function ParamsCount: SizeInt; override;
      function ParamsTypes(AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray; AThread: TThread): TTopazTypeDefinitionArray; override;
      function ParamsRefs: TBooleanArray; override;
      function ReturnType(AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition; override;
      function RequiredParamsCount: SizeInt; override;
    end;

    { TFuncArcTan }

    TFuncArcTan = class(TTopazNativeFunction)
    protected
      function NativeCall(var AInterpreter: TTopazInterpreter; AThread: TThread;
        const AParams: array of TTopazObject; const ARefs: array of Boolean;
        const AVarRefs: array of TTopazVariable;
        const AGenerics: array of TTopazTypeDefinition): TTopazObject; override;
    public
      constructor Create;

      function Clone: TTopazCallable; override;
      function ParamsCount: SizeInt; override;
      function ParamsTypes(AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray; AThread: TThread): TTopazTypeDefinitionArray; override;
      function ParamsRefs: TBooleanArray; override;
      function ReturnType(AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition; override;
      function RequiredParamsCount: SizeInt; override;
    end;

    { TFuncArcTan2 }

    TFuncArcTan2 = class(TTopazNativeFunction)
    protected
      function NativeCall(var AInterpreter: TTopazInterpreter; AThread: TThread;
        const AParams: array of TTopazObject; const ARefs: array of Boolean;
        const AVarRefs: array of TTopazVariable;
        const AGenerics: array of TTopazTypeDefinition): TTopazObject; override;
    public
      constructor Create;

      function Clone: TTopazCallable; override;
      function ParamsCount: SizeInt; override;
      function ParamsTypes(AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray; AThread: TThread): TTopazTypeDefinitionArray; override;
      function ParamsRefs: TBooleanArray; override;
      function ReturnType(AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition; override;
      function RequiredParamsCount: SizeInt; override;
    end;

    { TFuncSin }

    TFuncSin = class(TTopazNativeFunction)
    protected
      function NativeCall(var AInterpreter: TTopazInterpreter; AThread: TThread;
        const AParams: array of TTopazObject; const ARefs: array of Boolean;
        const AVarRefs: array of TTopazVariable;
        const AGenerics: array of TTopazTypeDefinition): TTopazObject; override;
    public
      constructor Create;

      function Clone: TTopazCallable; override;
      function ParamsCount: SizeInt; override;
      function ParamsTypes(AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray; AThread: TThread): TTopazTypeDefinitionArray; override;
      function ParamsRefs: TBooleanArray; override;
      function ReturnType(AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition; override;
      function RequiredParamsCount: SizeInt; override;
    end;

    { TFuncCos }

    TFuncCos = class(TTopazNativeFunction)
    protected
      function NativeCall(var AInterpreter: TTopazInterpreter; AThread: TThread;
        const AParams: array of TTopazObject; const ARefs: array of Boolean;
        const AVarRefs: array of TTopazVariable;
        const AGenerics: array of TTopazTypeDefinition): TTopazObject; override;
    public
      constructor Create;

      function Clone: TTopazCallable; override;
      function ParamsCount: SizeInt; override;
      function ParamsTypes(AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray; AThread: TThread): TTopazTypeDefinitionArray; override;
      function ParamsRefs: TBooleanArray; override;
      function ReturnType(AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition; override;
      function RequiredParamsCount: SizeInt; override;
    end;

    { TFuncExp }

    TFuncExp = class(TTopazNativeFunction)
    protected
      function NativeCall(var AInterpreter: TTopazInterpreter; AThread: TThread;
        const AParams: array of TTopazObject; const ARefs: array of Boolean;
        const AVarRefs: array of TTopazVariable;
        const AGenerics: array of TTopazTypeDefinition): TTopazObject; override;
    public
      constructor Create;

      function Clone: TTopazCallable; override;
      function ParamsCount: SizeInt; override;
      function ParamsTypes(AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray; AThread: TThread): TTopazTypeDefinitionArray; override;
      function ParamsRefs: TBooleanArray; override;
      function ReturnType(AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition; override;
      function RequiredParamsCount: SizeInt; override;
    end;

    { TFuncRound }

    TFuncRound = class(TTopazNativeFunction)
    protected
      function NativeCall(var AInterpreter: TTopazInterpreter; AThread: TThread;
        const AParams: array of TTopazObject; const ARefs: array of Boolean;
        const AVarRefs: array of TTopazVariable;
        const AGenerics: array of TTopazTypeDefinition): TTopazObject; override;
    public
      constructor Create;

      function Clone: TTopazCallable; override;
      function ParamsCount: SizeInt; override;
      function ParamsTypes(AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray; AThread: TThread): TTopazTypeDefinitionArray; override;
      function ParamsRefs: TBooleanArray; override;
      function ReturnType(AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition; override;
      function RequiredParamsCount: SizeInt; override;
    end;

    { TFuncTrunc }

    TFuncTrunc = class(TTopazNativeFunction)
    protected
      function NativeCall(var AInterpreter: TTopazInterpreter; AThread: TThread;
        const AParams: array of TTopazObject; const ARefs: array of Boolean;
        const AVarRefs: array of TTopazVariable;
        const AGenerics: array of TTopazTypeDefinition): TTopazObject; override;
    public
      constructor Create;

      function Clone: TTopazCallable; override;
      function ParamsCount: SizeInt; override;
      function ParamsTypes(AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray; AThread: TThread): TTopazTypeDefinitionArray; override;
      function ParamsRefs: TBooleanArray; override;
      function ReturnType(AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition; override;
      function RequiredParamsCount: SizeInt; override;
    end;

    { TFuncInt }

    TFuncInt = class(TTopazNativeFunction)
    protected
      function NativeCall(var AInterpreter: TTopazInterpreter; AThread: TThread;
        const AParams: array of TTopazObject; const ARefs: array of Boolean;
        const AVarRefs: array of TTopazVariable;
        const AGenerics: array of TTopazTypeDefinition): TTopazObject; override;
    public
      constructor Create;

      function Clone: TTopazCallable; override;
      function ParamsCount: SizeInt; override;
      function ParamsTypes(AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray; AThread: TThread): TTopazTypeDefinitionArray; override;
      function ParamsRefs: TBooleanArray; override;
      function ReturnType(AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition; override;
      function RequiredParamsCount: SizeInt; override;
    end;

    { TFuncFrac }

    TFuncFrac = class(TTopazNativeFunction)
    protected
      function NativeCall(var AInterpreter: TTopazInterpreter; AThread: TThread;
        const AParams: array of TTopazObject; const ARefs: array of Boolean;
        const AVarRefs: array of TTopazVariable;
        const AGenerics: array of TTopazTypeDefinition): TTopazObject; override;
    public
      constructor Create;

      function Clone: TTopazCallable; override;
      function ParamsCount: SizeInt; override;
      function ParamsTypes(AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray; AThread: TThread): TTopazTypeDefinitionArray; override;
      function ParamsRefs: TBooleanArray; override;
      function ReturnType(AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition; override;
      function RequiredParamsCount: SizeInt; override;
    end;

    { TFuncNanoTime }

    TFuncNanoTime = class(TTopazNativeFunction)
    protected
      function NativeCall(var AInterpreter: TTopazInterpreter; AThread: TThread;
        const AParams: array of TTopazObject; const ARefs: array of Boolean;
        const AVarRefs: array of TTopazVariable;
        const AGenerics: array of TTopazTypeDefinition): TTopazObject; override;
    public
      constructor Create;

      function Clone: TTopazCallable; override;
      function ParamsCount: SizeInt; override;
      function ParamsTypes(AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray; AThread: TThread): TTopazTypeDefinitionArray; override;
      function ParamsRefs: TBooleanArray; override;
      function ReturnType(AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition; override;
      function RequiredParamsCount: SizeInt; override;
    end;

    { TFuncAssert }

    TFuncAssert = class(TTopazNativeFunction)
    protected
      function NativeCall(var AInterpreter: TTopazInterpreter; AThread: TThread;
        const AParams: array of TTopazObject; const ARefs: array of Boolean;
        const AVarRefs: array of TTopazVariable;
        const AGenerics: array of TTopazTypeDefinition): TTopazObject; override;
    public
      constructor Create;

      function Clone: TTopazCallable; override;
      function ParamsCount: SizeInt; override;
      function ParamsTypes(AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray; AThread: TThread): TTopazTypeDefinitionArray; override;
      function ParamsRefs: TBooleanArray; override;
      function RequiredParamsCount: SizeInt; override;
    end;
  end;

  { TTopazClassObject }

  TTopazClassObject = class(TTopazClass)
  private
    function FuncCreate(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
  protected
    function AddFunction(const AFunc: TTopazSimpleNativeFunction;
      const ACreateList: Boolean = true): TTopazSimpleNativeFunction; overload;
    function AddFunction(const AFunc: TTopazNativeFunction;
      const ACreateList: Boolean = true): TTopazNativeFunction; overload;
  public
    constructor Create;
    constructor Create(const AName: TTopazSourceString; const
      AAncestor: TTopazClass; const ANative: Boolean = false);

    procedure InitFields(AInstance: TTopazClassInstance); override;
  end;

  { TTopazClassTTypeInfoRec }

  TTopazClassTTypeInfoRec = packed record
  public
    IsNative: Boolean;
    TypeKind, ObjectKind: Byte;
    Size: SizeInt;
    Name: TTopazSourceString;
    Attributes: TTopazNativeArray;
    TypePtr: Pointer;
  end;

  { TTopazClassTTypeInfo }

  TTopazClassTTypeInfo = class(TTopazClassObject)
  private
    FData: TTopazClassTTypeInfoRec;

    function FuncDefault(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
  public
    constructor Create(const ARec: TTopazClassTTypeInfoRec);

    procedure InitFields(AInstance: TTopazClassInstance); override;
  end;

  { TTopazClassException }

  TTopazClassException = class(TTopazClassObject)
  public
    constructor Create;

    procedure InitFields(AInstance: TTopazClassInstance); override;
  end;

  { TTopazClassSystem }

  TTopazClassSystem = class(TTopazClassObject)
  public
    constructor Create;

    procedure InitFields(AInstance: TTopazClassInstance); override;
  end;

  { TTopazClassTCustomAttribute }

  TTopazClassTCustomAttribute = class(TTopazClassObject)
  public
    constructor Create;

    procedure InitFields(AInstance: TTopazClassInstance); override;
  end;

  { TTopazTypeExtensionBase }

  generic TTopazTypeExtensionBase<T> = class(TTopazTypeExtension)
  private
    function FuncSize(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
  protected
    function AddFunction(const AFunc: TTopazSimpleNativeFunction;
      const ACreateList: Boolean = true): TTopazSimpleNativeFunction;
  public
    constructor Create(const AName, ATypeName: TTopazSourceString); override;
  end;

  { TTopazIntegerNumberExtension }

  generic TTopazIntegerNumberExtension<T> = class(specialize TTopazTypeExtensionBase<T>)
  private
    function FuncToBoolean(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncToDouble(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncToString(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncToStringAny(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncTryParse(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
  public
    constructor Create(const AName, ATypeName: TTopazSourceString); override;
  end;

  TTopazExtensionForTinyNatural = specialize TTopazIntegerNumberExtension<Byte>;
  TTopazExtensionForTinyInteger = specialize TTopazIntegerNumberExtension<ShortInt>;
  TTopazExtensionForSmallInteger = specialize TTopazIntegerNumberExtension<SmallInt>;
  TTopazExtensionForSmallNatural = specialize TTopazIntegerNumberExtension<Word>;
  TTopazExtensionForInteger = specialize TTopazIntegerNumberExtension<LongInt>;
  TTopazExtensionForNatural = specialize TTopazIntegerNumberExtension<LongWord>;
  TTopazExtensionForLongInteger = specialize TTopazIntegerNumberExtension<Int64>;
  TTopazExtensionForLongNatural = specialize TTopazIntegerNumberExtension<QWord>;

  { TTopazFloatNumberExtension }

  generic TTopazFloatNumberExtension<T> = class(specialize TTopazTypeExtensionBase<T>)
  private

  public
    constructor Create(const AName, ATypeName: TTopazSourceString); override;
  end;

  TTopazExtensionForSingle = specialize TTopazFloatNumberExtension<Single>;
  TTopazExtensionForDouble = specialize TTopazFloatNumberExtension<Double>;
  TTopazExtensionForCurrency = specialize TTopazFloatNumberExtension<Currency>;

  { TTopazCharacterExtension }

  generic TTopazCharacterExtension<T> = class(specialize TTopazTypeExtensionBase<T>)
  private

  public
    constructor Create(const AName, ATypeName: TTopazSourceString); override;
  end;

  TTopazExtensionForChar = specialize TTopazCharacterExtension<Char>;
  TTopazExtensionForWideChar = specialize TTopazCharacterExtension<WideChar>;

  { TTopazCStringExtension }

  generic TTopazCStringExtension<T> = class(specialize TTopazTypeExtensionBase<T>)
  private
    function FuncLength(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
  public
    constructor Create(const AName, ATypeName: TTopazSourceString); override;
  end;

  TTopazExtensionForCString = specialize TTopazCStringExtension<PChar>;
  TTopazExtensionForCWideString = specialize TTopazCStringExtension<PWideChar>;

  { TTopazStringExtension }

  generic TTopazStringExtension<T, C> = class(specialize TTopazTypeExtensionBase<T>)
  private
    FCharType, FArrayType: TTopazTypeDefinition;

    function FuncAt(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncLength(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncLowerCase(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncSubstring(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncToCharArray(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncUpperCase(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
  public
    constructor Create(const AName, ATypeName: TTopazSourceString); override;
  end;

  TTopazExtensionForAnsiString = specialize TTopazStringExtension<AnsiString, Char>;
  TTopazExtensionForWideString = specialize TTopazStringExtension<WideString, WideChar>;
  TTopazExtensionForRawByteString = specialize TTopazStringExtension<RawByteString, Char>;
  TTopazExtensionForUnicodeString = specialize TTopazStringExtension<UnicodeString, WideChar>;

  { TTopazBooleanExtension }

  TTopazBooleanExtension = class(specialize TTopazTypeExtensionBase<Boolean>)
  private

  public
    constructor Create(const AName, ATypeName: TTopazSourceString); override;
  end;

  { TTopazArrayExtension }

  TTopazArrayExtension = class(specialize TTopazTypeExtensionBase<Pointer>)
  private
    function FuncAdd(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncAt(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncConcatenate(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncDelete(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncDuplicate(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncEvery(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncFill(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncFilter(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncForeach(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncInsert(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncJoin(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncLength(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncMap(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncReduce(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncRemove(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncResize(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncReverse(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncReversed(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncSome(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncSort(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncSorted(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
  public
    constructor Create(const AName, ATypeName: TTopazSourceString); override;
  end;

  { TTopazDelegateExtension }

  TTopazDelegateExtension = class(specialize TTopazTypeExtensionBase<Pointer>)
  private
    function FuncFlags(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncParamsCount(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncRequiredParamsCount(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncReturns(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
  public
    constructor Create(const AName, ATypeName: TTopazSourceString); override;
  end;

  { TTopazPointerExtension }

  TTopazPointerExtension = class(specialize TTopazTypeExtensionBase<Pointer>)
  private
    function FuncNew(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncFree(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncByteSize(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncResize(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncFill(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncFreeable(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncAddress(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncChangeAddress(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
    function FuncValue(var AInterpreter: TTopazInterpreter; AThread: TThread;
      const AParams: array of TTopazObject; const ARefs: array of Boolean;
      const AVarRefs: array of TTopazVariable;
      const AGenerics: array of TTopazTypeDefinition;
      const AFunction: TTopazNativeFunction): TTopazObject;
  public
    constructor Create(const AName, ATypeName: TTopazSourceString); override;
  end;

implementation

uses Math, DateUtils, Topaz.Parser.Common;

{ TTopazNativeFunctions.TFuncWrite }

function TTopazNativeFunctions.TFuncWrite.NativeCall(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition): TTopazObject;
var
  i: SizeInt;
begin
  Result := nil;

  for i := 0 to Length(AParams)-1 do
    AInterpreter.Write(AParams[i]);

  Result := AInterpreter.CreateObject(TTopazObject.Create);
end;

constructor TTopazNativeFunctions.TFuncWrite.Create;
begin
  inherited Create('WRITE');

  FDirectives := [fdStatic, fdProcedure, fdVarArgs];
end;

function TTopazNativeFunctions.TFuncWrite.Clone: TTopazCallable;
begin
  Result := TFuncWrite.Create;
  TTopazNativeFunction(Result).SetClonedProps(self);
end;

{ TTopazNativeFunctions.TFuncWriteLine }

function TTopazNativeFunctions.TFuncWriteLine.NativeCall(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition): TTopazObject;
var
  i: SizeInt;
begin
  Result := nil;

  if Length(AParams) < 1 then
    AInterpreter.Write(nil, true)
  else for i := 0 to Length(AParams)-1 do
    AInterpreter.Write(AParams[i], i = Length(AParams)-1);

  Result := AInterpreter.CreateObject(TTopazObject.Create);
end;

constructor TTopazNativeFunctions.TFuncWriteLine.Create;
begin
  inherited Create('WRITELINE');

  FDirectives := [fdStatic, fdProcedure, fdVarArgs];
end;

function TTopazNativeFunctions.TFuncWriteLine.Clone: TTopazCallable;
begin
  Result := TFuncWriteLine.Create;
  TTopazNativeFunction(Result).SetClonedProps(self);
end;

{ TTopazNativeFunctions.TFuncRead }

function TTopazNativeFunctions.TFuncRead.NativeCall(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition): TTopazObject;
var
  i: SizeInt;
begin
  Result := nil;

  for i := 0 to Length(ARefs)-1 do
    if not ARefs[i] then raise ETopazRuntimeError.Create(AInterpreter.StartPos, AInterpreter.EndPos, TOPAZ_RS_RUNTIME_VARIABLE_EXPECTED, TOPAZ_RUNTIME_VARIABLE_EXPECTED, AInterpreter);

  for i := 0 to Length(AParams)-1 do
    AInterpreter.Read(AParams[i]);

  Result := AInterpreter.CreateObject(TTopazObject.Create);
end;

constructor TTopazNativeFunctions.TFuncRead.Create;
begin
  inherited Create('READ');

  FDirectives := [fdStatic, fdProcedure, fdVarArgs];
end;

function TTopazNativeFunctions.TFuncRead.Clone: TTopazCallable;
begin
  Result := TFuncRead.Create;
  TTopazNativeFunction(Result).SetClonedProps(self);
end;

{ TTopazNativeFunctions.TFuncReadLine }

function TTopazNativeFunctions.TFuncReadLine.NativeCall(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition): TTopazObject;
var
  i: SizeInt;
begin
  Result := nil;

  for i := 0 to Length(ARefs)-1 do
    if not ARefs[i] then raise ETopazRuntimeError.Create(AInterpreter.StartPos, AInterpreter.EndPos, TOPAZ_RS_RUNTIME_VARIABLE_EXPECTED, TOPAZ_RUNTIME_VARIABLE_EXPECTED, AInterpreter);

  for i := 0 to Length(AParams)-1 do
    AInterpreter.Read(AParams[i], i = Length(AParams)-1);

  Result := AInterpreter.CreateObject(TTopazObject.Create);
end;

constructor TTopazNativeFunctions.TFuncReadLine.Create;
begin
  inherited Create('READLINE');

  FDirectives := [fdStatic, fdProcedure, fdVarArgs];
end;

function TTopazNativeFunctions.TFuncReadLine.Clone: TTopazCallable;
begin
  Result := TFuncReadLine.Create;
  TTopazNativeFunction(Result).SetClonedProps(self);
end;

{ TTopazNativeFunctions.TFuncLn }

function TTopazNativeFunctions.TFuncLn.NativeCall(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition): TTopazObject;
var
  res: double;
begin
  Result := nil;

  res := ln(AParams[0].AsFloat);
  Result := AInterpreter.CreateObject(TTopazObject.Create(res));
end;

constructor TTopazNativeFunctions.TFuncLn.Create;
begin
  inherited Create('LN');

  FDirectives := [fdStatic];
end;

function TTopazNativeFunctions.TFuncLn.Clone: TTopazCallable;
begin
  Result := TFuncLn.Create;
  TTopazNativeFunction(Result).SetClonedProps(self);
end;

function TTopazNativeFunctions.TFuncLn.ParamsCount: SizeInt;
begin
  Result := 1;
end;

function TTopazNativeFunctions.TFuncLn.ParamsTypes(
  AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray;
  AThread: TThread): TTopazTypeDefinitionArray;
begin
  Result := TTopazTypeDefinitionArray.Create(TTopazTypeDefinitions.Defaults['DOUBLE']);
end;

function TTopazNativeFunctions.TFuncLn.ParamsRefs: TBooleanArray;
begin
  Result := TBooleanArray.Create(false);
end;

function TTopazNativeFunctions.TFuncLn.ReturnType(
  AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition;
begin
  Result := TTopazTypeDefinitions.Defaults['DOUBLE'];
end;

function TTopazNativeFunctions.TFuncLn.RequiredParamsCount: SizeInt;
begin
  Result := 1;
end;

{ TTopazNativeFunctions.TFuncArcTan }

function TTopazNativeFunctions.TFuncArcTan.NativeCall(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition): TTopazObject;
var
  res: double;
begin
  Result := nil;

  res := arctan(AParams[0].AsFloat);
  Result := AInterpreter.CreateObject(TTopazObject.Create(res));
end;

constructor TTopazNativeFunctions.TFuncArcTan.Create;
begin
  inherited Create('ARCTAN');

  FDirectives := [fdStatic];
end;

function TTopazNativeFunctions.TFuncArcTan.Clone: TTopazCallable;
begin
  Result := TFuncArcTan.Create;
  TTopazNativeFunction(Result).SetClonedProps(self);
end;

function TTopazNativeFunctions.TFuncArcTan.ParamsCount: SizeInt;
begin
  Result := 1;
end;

function TTopazNativeFunctions.TFuncArcTan.ParamsTypes(
  AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray;
  AThread: TThread): TTopazTypeDefinitionArray;
begin
  Result := TTopazTypeDefinitionArray.Create(TTopazTypeDefinitions.Defaults['DOUBLE']);
end;

function TTopazNativeFunctions.TFuncArcTan.ParamsRefs: TBooleanArray;
begin
  Result := TBooleanArray.Create(false);
end;

function TTopazNativeFunctions.TFuncArcTan.ReturnType(
  AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition;
begin
  Result := TTopazTypeDefinitions.Defaults['DOUBLE'];
end;

function TTopazNativeFunctions.TFuncArcTan.RequiredParamsCount: SizeInt;
begin
  Result := 1;
end;

{ TTopazNativeFunctions.TFuncArcTan2 }

function TTopazNativeFunctions.TFuncArcTan2.NativeCall(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition): TTopazObject;
var
  res: double;
begin
  Result := nil;

  res := arctan2(AParams[0].AsFloat, AParams[1].AsFloat);
  Result := AInterpreter.CreateObject(TTopazObject.Create(res));
end;

constructor TTopazNativeFunctions.TFuncArcTan2.Create;
begin
  inherited Create('ARCTAN2');

  FDirectives := [fdStatic];
end;

function TTopazNativeFunctions.TFuncArcTan2.Clone: TTopazCallable;
begin
  Result := TFuncArcTan2.Create;
  TTopazNativeFunction(Result).SetClonedProps(self);
end;

function TTopazNativeFunctions.TFuncArcTan2.ParamsCount: SizeInt;
begin
  Result := 2;
end;

function TTopazNativeFunctions.TFuncArcTan2.ParamsTypes(
  AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray;
  AThread: TThread): TTopazTypeDefinitionArray;
begin
  Result := TTopazTypeDefinitionArray.Create(TTopazTypeDefinitions.Defaults['DOUBLE'],
    TTopazTypeDefinitions.Defaults['DOUBLE']);
end;

function TTopazNativeFunctions.TFuncArcTan2.ParamsRefs: TBooleanArray;
begin
  Result := TBooleanArray.Create(false, false);
end;

function TTopazNativeFunctions.TFuncArcTan2.ReturnType(
  AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition;
begin
  Result := TTopazTypeDefinitions.Defaults['DOUBLE'];
end;

function TTopazNativeFunctions.TFuncArcTan2.RequiredParamsCount: SizeInt;
begin
  Result := 2;
end;

{ TTopazNativeFunctions.TFuncSin }

function TTopazNativeFunctions.TFuncSin.NativeCall(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition): TTopazObject;
var
  res: double;
begin
  Result := nil;

  res := sin(AParams[0].AsFloat);
  Result := AInterpreter.CreateObject(TTopazObject.Create(res));
end;

constructor TTopazNativeFunctions.TFuncSin.Create;
begin
  inherited Create('SIN');

  FDirectives := [fdStatic];
end;

function TTopazNativeFunctions.TFuncSin.Clone: TTopazCallable;
begin
  Result := TFuncSin.Create;
  TTopazNativeFunction(Result).SetClonedProps(self);
end;

function TTopazNativeFunctions.TFuncSin.ParamsCount: SizeInt;
begin
  Result := 1;
end;

function TTopazNativeFunctions.TFuncSin.ParamsTypes(
  AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray;
  AThread: TThread): TTopazTypeDefinitionArray;
begin
  Result := TTopazTypeDefinitionArray.Create(TTopazTypeDefinitions.Defaults['DOUBLE']);
end;

function TTopazNativeFunctions.TFuncSin.ParamsRefs: TBooleanArray;
begin
  Result := TBooleanArray.Create(false);
end;

function TTopazNativeFunctions.TFuncSin.ReturnType(
  AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition;
begin
  Result := TTopazTypeDefinitions.Defaults['DOUBLE'];
end;

function TTopazNativeFunctions.TFuncSin.RequiredParamsCount: SizeInt;
begin
  Result := 1;
end;

{ TTopazNativeFunctions.TFuncCos }

function TTopazNativeFunctions.TFuncCos.NativeCall(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition): TTopazObject;
var
  res: double;
begin
  Result := nil;

  res := cos(AParams[0].AsFloat);
  Result := AInterpreter.CreateObject(TTopazObject.Create(res));
end;

constructor TTopazNativeFunctions.TFuncCos.Create;
begin
  inherited Create('COS');

  FDirectives := [fdStatic];
end;

function TTopazNativeFunctions.TFuncCos.Clone: TTopazCallable;
begin
  Result := TFuncCos.Create;
  TTopazNativeFunction(Result).SetClonedProps(self);
end;

function TTopazNativeFunctions.TFuncCos.ParamsCount: SizeInt;
begin
  Result := 1;
end;

function TTopazNativeFunctions.TFuncCos.ParamsTypes(
  AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray;
  AThread: TThread): TTopazTypeDefinitionArray;
begin
  Result := TTopazTypeDefinitionArray.Create(TTopazTypeDefinitions.Defaults['DOUBLE']);
end;

function TTopazNativeFunctions.TFuncCos.ParamsRefs: TBooleanArray;
begin
  Result := TBooleanArray.Create(false);
end;

function TTopazNativeFunctions.TFuncCos.ReturnType(
  AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition;
begin
  Result := TTopazTypeDefinitions.Defaults['DOUBLE'];
end;

function TTopazNativeFunctions.TFuncCos.RequiredParamsCount: SizeInt;
begin
  Result := 1;
end;

{ TTopazNativeFunctions.TFuncExp }

function TTopazNativeFunctions.TFuncExp.NativeCall(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition): TTopazObject;
var
  res: double;
begin
  Result := nil;

  res := exp(AParams[0].AsFloat);
  Result := AInterpreter.CreateObject(TTopazObject.Create(res));
end;

constructor TTopazNativeFunctions.TFuncExp.Create;
begin
  inherited Create('EXP');

  FDirectives := [fdStatic];
end;

function TTopazNativeFunctions.TFuncExp.Clone: TTopazCallable;
begin
  Result := TFuncExp.Create;
  TTopazNativeFunction(Result).SetClonedProps(self);
end;

function TTopazNativeFunctions.TFuncExp.ParamsCount: SizeInt;
begin
  Result := 1;
end;

function TTopazNativeFunctions.TFuncExp.ParamsTypes(
  AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray;
  AThread: TThread): TTopazTypeDefinitionArray;
begin
  Result := TTopazTypeDefinitionArray.Create(TTopazTypeDefinitions.Defaults['DOUBLE']);
end;

function TTopazNativeFunctions.TFuncExp.ParamsRefs: TBooleanArray;
begin
  Result := TBooleanArray.Create(false);
end;

function TTopazNativeFunctions.TFuncExp.ReturnType(
  AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition;
begin
  Result := TTopazTypeDefinitions.Defaults['DOUBLE'];
end;

function TTopazNativeFunctions.TFuncExp.RequiredParamsCount: SizeInt;
begin
  Result := 1;
end;

{ TTopazNativeFunctions.TFuncRound }

function TTopazNativeFunctions.TFuncRound.NativeCall(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition): TTopazObject;
var
  res: Int64;
begin
  Result := nil;

  res := round(AParams[0].AsFloat);
  Result := AInterpreter.CreateObject(TTopazObject.Create(res));
end;

constructor TTopazNativeFunctions.TFuncRound.Create;
begin
  inherited Create('ROUND');

  FDirectives := [fdStatic];
end;

function TTopazNativeFunctions.TFuncRound.Clone: TTopazCallable;
begin
  Result := TFuncRound.Create;
  TTopazNativeFunction(Result).SetClonedProps(self);
end;

function TTopazNativeFunctions.TFuncRound.ParamsCount: SizeInt;
begin
  Result := 1;
end;

function TTopazNativeFunctions.TFuncRound.ParamsTypes(
  AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray;
  AThread: TThread): TTopazTypeDefinitionArray;
begin
  Result := TTopazTypeDefinitionArray.Create(TTopazTypeDefinitions.Defaults['DOUBLE']);
end;

function TTopazNativeFunctions.TFuncRound.ParamsRefs: TBooleanArray;
begin
  Result := TBooleanArray.Create(false);
end;

function TTopazNativeFunctions.TFuncRound.ReturnType(
  AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition;
begin
  Result := TTopazTypeDefinitions.Defaults['DOUBLE'];
end;

function TTopazNativeFunctions.TFuncRound.RequiredParamsCount: SizeInt;
begin
  Result := 1;
end;

{ TTopazNativeFunctions.TFuncTrunc }

function TTopazNativeFunctions.TFuncTrunc.NativeCall(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition): TTopazObject;
var
  res: Int64;
begin
  Result := nil;

  res := trunc(AParams[0].AsFloat);
  Result := AInterpreter.CreateObject(TTopazObject.Create(res));
end;

constructor TTopazNativeFunctions.TFuncTrunc.Create;
begin
  inherited Create('TRUNC');

  FDirectives := [fdStatic];
end;

function TTopazNativeFunctions.TFuncTrunc.Clone: TTopazCallable;
begin
  Result := TFuncTrunc.Create;
  TTopazNativeFunction(Result).SetClonedProps(self);
end;

function TTopazNativeFunctions.TFuncTrunc.ParamsCount: SizeInt;
begin
  Result := 1;
end;

function TTopazNativeFunctions.TFuncTrunc.ParamsTypes(
  AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray;
  AThread: TThread): TTopazTypeDefinitionArray;
begin
  Result := TTopazTypeDefinitionArray.Create(TTopazTypeDefinitions.Defaults['DOUBLE']);
end;

function TTopazNativeFunctions.TFuncTrunc.ParamsRefs: TBooleanArray;
begin
  Result := TBooleanArray.Create(false);
end;

function TTopazNativeFunctions.TFuncTrunc.ReturnType(
  AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition;
begin
  Result := TTopazTypeDefinitions.Defaults['DOUBLE'];
end;

function TTopazNativeFunctions.TFuncTrunc.RequiredParamsCount: SizeInt;
begin
  Result := 1;
end;

{ TTopazNativeFunctions.TFuncInt }

function TTopazNativeFunctions.TFuncInt.NativeCall(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition): TTopazObject;
var
  res: double;
begin
  Result := nil;

  res := int(AParams[0].AsFloat);
  Result := AInterpreter.CreateObject(TTopazObject.Create(res));
end;

constructor TTopazNativeFunctions.TFuncInt.Create;
begin
  inherited Create('INT');

  FDirectives := [fdStatic];
end;

function TTopazNativeFunctions.TFuncInt.Clone: TTopazCallable;
begin
  Result := TFuncInt.Create;
  TTopazNativeFunction(Result).SetClonedProps(self);
end;

function TTopazNativeFunctions.TFuncInt.ParamsCount: SizeInt;
begin
  Result := 1;
end;

function TTopazNativeFunctions.TFuncInt.ParamsTypes(
  AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray;
  AThread: TThread): TTopazTypeDefinitionArray;
begin
  Result := TTopazTypeDefinitionArray.Create(TTopazTypeDefinitions.Defaults['DOUBLE']);
end;

function TTopazNativeFunctions.TFuncInt.ParamsRefs: TBooleanArray;
begin
  Result := TBooleanArray.Create(false);
end;

function TTopazNativeFunctions.TFuncInt.ReturnType(
  AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition;
begin
  Result := TTopazTypeDefinitions.Defaults['DOUBLE'];
end;

function TTopazNativeFunctions.TFuncInt.RequiredParamsCount: SizeInt;
begin
  Result := 1;
end;

{ TTopazNativeFunctions.TFuncFrac }

function TTopazNativeFunctions.TFuncFrac.NativeCall(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition): TTopazObject;
var
  res: double;
begin
  Result := nil;

  res := frac(AParams[0].AsFloat);
  Result := AInterpreter.CreateObject(TTopazObject.Create(res));
end;

constructor TTopazNativeFunctions.TFuncFrac.Create;
begin
  inherited Create('FRAC');

  FDirectives := [fdStatic];
end;

function TTopazNativeFunctions.TFuncFrac.Clone: TTopazCallable;
begin
  Result := TFuncFrac.Create;
  TTopazNativeFunction(Result).SetClonedProps(self);
end;

function TTopazNativeFunctions.TFuncFrac.ParamsCount: SizeInt;
begin
  Result := 1;
end;

function TTopazNativeFunctions.TFuncFrac.ParamsTypes(
  AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray;
  AThread: TThread): TTopazTypeDefinitionArray;
begin
  Result := TTopazTypeDefinitionArray.Create(TTopazTypeDefinitions.Defaults['DOUBLE']);
end;

function TTopazNativeFunctions.TFuncFrac.ParamsRefs: TBooleanArray;
begin
  Result := TBooleanArray.Create(false);
end;

function TTopazNativeFunctions.TFuncFrac.ReturnType(
  AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition;
begin
  Result := TTopazTypeDefinitions.Defaults['DOUBLE'];
end;

function TTopazNativeFunctions.TFuncFrac.RequiredParamsCount: SizeInt;
begin
  Result := 1;
end;

{ TTopazNativeFunctions.TFuncNanoTime }

function TTopazNativeFunctions.TFuncNanoTime.NativeCall(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition): TTopazObject;
var
  dt: TDateTime;
  v: UInt64;
  r: Int64;
  obj: TTopazObject;
begin
  dt := EncodeDateTime(1, 1, 1, 0, 0, 0, 0);
  v := UInt64(((MilliSecondsBetween(Now, dt) * 10000)));
  r := Int64(v and UInt64($3FFFFFFFFFFFFFFF));

  if (Length(AParams) > 0) and AParams[0].IsCallable and not AParams[0].IsNil then begin
    try
      obj := AParams[0].Data.FCallable.Invoke(AInterpreter, AThread, [], [], [], []);
      AInterpreter.AsyncContext(AThread).Collector.CollectObject(obj);
    finally
      v := UInt64(((MilliSecondsBetween(Now, dt) * 10000)));
      Result := AInterpreter.CreateObject(TTopazObject.Create(((Int64(v and UInt64($3FFFFFFFFFFFFFFF))) - r) * Int64(100)));
      AInterpreter.AsyncContext(AThread).Collector.CollectObject(Result);
    end;
  end else Result := AInterpreter.CreateObject(TTopazObject.Create(r * Int64(100)));
end;

constructor TTopazNativeFunctions.TFuncNanoTime.Create;
begin
  inherited Create('NANOTIME');

  FDirectives := [fdStatic];
end;

function TTopazNativeFunctions.TFuncNanoTime.Clone: TTopazCallable;
begin
  Result := TTopazNativeFunctions.TFuncNanoTime.Create;
  TTopazNativeFunction(Result).SetClonedProps(self);
end;

function TTopazNativeFunctions.TFuncNanoTime.ParamsCount: SizeInt;
begin
  Result := 1;
end;

function TTopazNativeFunctions.TFuncNanoTime.ParamsTypes(
  AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray;
  AThread: TThread): TTopazTypeDefinitionArray;
begin
  Result := TTopazTypeDefinitionArray.Create(TTopazTypeDefinitions.Defaults['DELEGATE']);
end;

function TTopazNativeFunctions.TFuncNanoTime.ParamsRefs: TBooleanArray;
begin
  Result := TBooleanArray.Create(false);
end;

function TTopazNativeFunctions.TFuncNanoTime.ReturnType(
  AInterpreter: TTopazInterpreter; AThread: TThread): TTopazTypeDefinition;
begin
  Result := TTopazTypeDefinitions.Defaults['LONGINTEGER'];
end;

function TTopazNativeFunctions.TFuncNanoTime.RequiredParamsCount: SizeInt;
begin
  Result := 0;
end;

{ TTopazNativeFunctions.TFuncAssert }

function TTopazNativeFunctions.TFuncAssert.NativeCall(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition): TTopazObject;
var
  msg: UnicodeString = '';
begin
  Result := nil;

  if AInterpreter.NativeContext.Elements['SYSTEM'].AsConstant.Value.Data.FInstance.Fields['DEBUG'].Value.AsBoolean and not AParams[0].AsBoolean then begin
    if (Length(AParams) = 2) then begin
      msg := AParams[1].AsString();

      if Trim(msg) = '' then
        msg := ''
      else
        msg := ' (' + msg + ')';
    end;

    raise ETopazRuntimeError.Create(AInterpreter.StartPos, AInterpreter.EndPos, UnicodeFormat(TOPAZ_RS_RUNTIME_ASSERT_FAILED, [msg]), TOPAZ_RUNTIME_ASSERT_FAILED, AInterpreter, true);
  end;

  Result := AInterpreter.CreateObject(TTopazObject.Create);
end;

constructor TTopazNativeFunctions.TFuncAssert.Create;
begin
  inherited Create('ASSERT');

  FDirectives := [fdStatic, fdProcedure];
end;

function TTopazNativeFunctions.TFuncAssert.Clone: TTopazCallable;
begin
  Result := TTopazNativeFunctions.TFuncAssert.Create;
  TTopazNativeFunction(Result).SetClonedProps(self);
end;

function TTopazNativeFunctions.TFuncAssert.ParamsCount: SizeInt;
begin
  Result := 2;
end;

function TTopazNativeFunctions.TFuncAssert.ParamsTypes(
  AInterpreter: TTopazInterpreter; AGenerics: TTopazTypeDefinitionArray;
  AThread: TThread): TTopazTypeDefinitionArray;
begin
  Result := TTopazTypeDefinitionArray.Create(TTopazTypeDefinitions.Defaults['BOOLEAN'],
    TTopazTypeDefinitions.Defaults['UNICODESTRING']);
end;

function TTopazNativeFunctions.TFuncAssert.ParamsRefs: TBooleanArray;
begin
  Result := TBooleanArray.Create(false, false);
end;

function TTopazNativeFunctions.TFuncAssert.RequiredParamsCount: SizeInt;
begin
  Result := 1;
end;

{ TTopazClassObject }

function TTopazClassObject.FuncCreate(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
begin
  Result := TTopazObject.Create();
end;

function TTopazClassObject.AddFunction(const AFunc: TTopazSimpleNativeFunction;
  const ACreateList: Boolean): TTopazSimpleNativeFunction;
begin
  if ACreateList then
    Elements.Insert(AFunc.Name, TTopazObjectElement.Create(oeFunctions));

  Elements[AFunc.Name].AsFunctions.Add(AFunc);
  Result := AFunc;
end;

function TTopazClassObject.AddFunction(const AFunc: TTopazNativeFunction;
  const ACreateList: Boolean): TTopazNativeFunction;
begin
  if ACreateList then
    Elements.Insert(AFunc.Name, TTopazObjectElement.Create(oeFunctions));

  Elements[AFunc.Name].AsFunctions.Add(AFunc);
  Result := AFunc;
end;

constructor TTopazClassObject.Create;
begin
  inherited Create('OBJECT', nil, true);

  AddFunction(TTopazSimpleNativeFunction.Create('CREATE', @FuncCreate, [fdConstructor, fdStatic]));
end;

constructor TTopazClassObject.Create(const AName: TTopazSourceString;
  const AAncestor: TTopazClass; const ANative: Boolean);
begin
  inherited Create(AName, AAncestor, ANative);
end;

procedure TTopazClassObject.InitFields(AInstance: TTopazClassInstance);
begin
  inherited InitFields(AInstance);
end;

{ TTopazClassTTypeInfo }

function TTopazClassTTypeInfo.FuncDefault(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
begin
  if (Length(AParams) <> 0) or (Length(ARefs) <> 0) or (Length(AGenerics) <> 0) then
    raise ETopazRuntimeError.Create(AInterpreter.StartPos, AInterpreter.EndPos, TOPAZ_RS_RUNTIME_INVALID_PARAM_COUNT, TOPAZ_RUNTIME_INVALID_PARAM_COUNT, AInterpreter);

  Result := TTopazObject.CreateDefault(TTopazTypeDefinition(FData.TypePtr), AInterpreter);
end;

constructor TTopazClassTTypeInfo.Create(const ARec: TTopazClassTTypeInfoRec);
begin
  inherited Create('TTypeInfo', TTopazTypeDefinitions.Defaults['OBJECT'].PartClass, true);

  IsSealed := true;
  FData := ARec;

  AddFunction(TTopazSimpleNativeFunction.Create('DEFAULT', @FuncDefault, []));
end;

procedure TTopazClassTTypeInfo.InitFields(AInstance: TTopazClassInstance);
var
  i: TTopazInterpreter;
begin
  inherited InitFields(AInstance);

  i := AInstance.Interpreter;

  AInstance.Fields['ISNATIVE'] := TTopazVariable.Create('ISNATIVE', i.CreateObject(TTopazObject.Create(Boolean(FData.IsNative))), true);
  AInstance.Fields['TYPEKIND'] := TTopazVariable.Create('TYPEKIND', i.CreateObject(TTopazObject.Create(Byte(FData.TypeKind))), true);
  AInstance.Fields['OBJECTKIND'] := TTopazVariable.Create('OBJECTKIND', i.CreateObject(TTopazObject.Create(Byte(FData.ObjectKind))), true);
  AInstance.Fields['SIZE'] := TTopazVariable.Create('SIZE', i.CreateObject(TTopazObject.Create(Int64(FData.Size))), true);
  AInstance.Fields['ATTRIBUTES'] := TTopazVariable.Create('ATTRIBUTES', i.CreateObject(TTopazObject.Create(FData.Attributes), TTopazTypeDefinitions.Defaults['TATTRIBUTEARRAY']), true);
  AInstance.Fields['NAME'] := TTopazVariable.Create('NAME', i.CreateObject(TTopazObject.Create(UnicodeString(FData.Name))), true);
end;

{ TTopazClassException }

constructor TTopazClassException.Create;
begin
  inherited Create('EXCEPTION', TTopazTypeDefinitions.Defaults['OBJECT'].PartClass, true);


end;

procedure TTopazClassException.InitFields(AInstance: TTopazClassInstance);
begin
  inherited InitFields(AInstance);
end;

{ TTopazClassSystem }

constructor TTopazClassSystem.Create;
begin
  inherited Create('SYSTEM', TTopazTypeDefinitions.Defaults['OBJECT'].PartClass, true);

  AddFunction(TTopazNativeFunctions.TFuncWrite.Create);
  AddFunction(TTopazNativeFunctions.TFuncWriteLine.Create);
  AddFunction(TTopazNativeFunctions.TFuncRead.Create);
  AddFunction(TTopazNativeFunctions.TFuncReadLine.Create);

  AddFunction(TTopazNativeFunctions.TFuncAssert.Create);

  AddFunction(TTopazNativeFunctions.TFuncLn.Create);
  AddFunction(TTopazNativeFunctions.TFuncArcTan.Create);
  AddFunction(TTopazNativeFunctions.TFuncArcTan2.Create);
  AddFunction(TTopazNativeFunctions.TFuncSin.Create);
  AddFunction(TTopazNativeFunctions.TFuncCos.Create);
  AddFunction(TTopazNativeFunctions.TFuncExp.Create);
  AddFunction(TTopazNativeFunctions.TFuncRound.Create);
  AddFunction(TTopazNativeFunctions.TFuncTrunc.Create);
  AddFunction(TTopazNativeFunctions.TFuncInt.Create);
  AddFunction(TTopazNativeFunctions.TFuncFrac.Create);
  AddFunction(TTopazNativeFunctions.TFuncNanoTime.Create);
end;

procedure TTopazClassSystem.InitFields(AInstance: TTopazClassInstance);
var
  i: TTopazInterpreter;

  function GetArgV: TTopazVariable;
  var
    arr: TTopazNativeArray;
    s: AnsiString = '';
    id: SizeInt = 1;
    j: SizeInt;
  begin
    arr.Init(TTopazTypeDefinitions.Defaults['STRING']);

    if argc < 2 then
      arr.Add(i.CreateObject(TTopazObject.Create(AnsiString(''))))
    else begin
      s := AnsiString(argv[1]).Trim.DeQuotedString('"').DeQuotedString;
      if FileExists(s) and (LowerCase(ExtractFileExt(s)) = '.tpz') then begin
        id := 2;
        arr.Add(i.CreateObject(TTopazObject.Create(AnsiString(s))));
      end else begin
        s := '';
        arr.Add(i.CreateObject(TTopazObject.Create(AnsiString(''))));
      end;

      for j := id to argc-1 do
        arr.Add(i.CreateObject(TTopazObject.Create(AnsiString(argv[j]))));
    end;

    AInstance.Fields['PATH'] := TTopazVariable.Create('PATH', i.CreateObject(TTopazObject.Create(UnicodeString(ExtractFilePath(Trim(s)))), TTopazTypeDefinitions.Defaults['UNICODESTRING']), true);

    //for j := 0 to arr.Size-1 do
    //  arr[j].IncSetRef;

    Result := TTopazVariable.Create('ARGUMENTS', i.CreateObject(TTopazObject.Create(arr), TTopazTypeDefinitions.Defaults['TSTRINGARRAY']), true);
  end;

  function GetOSName: string;
  begin
    {$IF defined(WINDOWS)}
    Result := 'Windows';
    {$ELSEIF defined(LCLcarbon) or defined(DARWIN)}
    Result := 'macOS';
    {$ELSEIF defined(LINUX)}
    Result := 'Linux';
    {$ELSEIF defined(UNIX)}
    Result := 'Unix';
    {$ELSE}
    Result := 'Unknown';
    {$ENDIF}
  end;

begin
  inherited InitFields(AInstance);

  i := AInstance.Interpreter;

  AInstance.Fields['ARGUMENTS'] := GetArgV;
  AInstance.Fields['TOPAZ_PATH'] := TTopazVariable.Create('TOPAZ_PATH', i.CreateObject(TTopazObject.Create(UnicodeString(ExtractFilePath(ParamStr(0))))), true);
  AInstance.Fields['NEWLINE'] := TTopazVariable.Create('NEWLINE', i.CreateObject(TTopazObject.Create(AnsiString(LineEnding)), TTopazTypeDefinitions.Defaults['STRING']), true);
  AInstance.Fields['VERSION'] := TTopazVariable.Create('VERSION', i.CreateObject(TTopazObject.Create(UnicodeFormat('Topaz %d.%d.%d (%s, %s)'+LineEnding+'[%s / %s]'+LineEnding+COPYRIGHT_SYMBOL_ASCII+' %s'+LineEnding+'(*) %s', [i.TOPAZ_MAJOR, i.TOPAZ_MINOR, i.TOPAZ_RELEASE, i.TOPAZ_BUILD_DATE, i.TOPAZ_BUILD_TIME, i.TOPAZ_TARGET_OS, i.TOPAZ_TARGET_CPU, TOPAZ_AUTHORS, TOPAZ_CONTRIBUTORS])), TTopazTypeDefinitions.Defaults['UNICODESTRING']), true);
  AInstance.Fields['VERSION_INFO'] := TTopazVariable.Create('VERSION_INFO', i.CreateObject(TTopazObject.Create(LongWord(i.TOPAZ_FULL_VERSION)), TTopazTypeDefinitions.Defaults['NATURAL']), true);
  AInstance.Fields['VERSION_INFO_MAJOR'] := TTopazVariable.Create('VERSION_INFO_MAJOR', i.CreateObject(TTopazObject.Create(LongWord(i.TOPAZ_MAJOR)), TTopazTypeDefinitions.Defaults['SMALLNATURAL']), true);
  AInstance.Fields['VERSION_INFO_MINOR'] := TTopazVariable.Create('VERSION_INFO_MINOR', i.CreateObject(TTopazObject.Create(LongWord(i.TOPAZ_MINOR)), TTopazTypeDefinitions.Defaults['SMALLNATURAL']), true);
  AInstance.Fields['VERSION_INFO_RELEASE'] := TTopazVariable.Create('VERSION_INFO_RELEASE', i.CreateObject(TTopazObject.Create(LongWord(i.TOPAZ_RELEASE)), TTopazTypeDefinitions.Defaults['SMALLNATURAL']), true);
  AInstance.Fields['VERSION_BUILD_DATE'] := TTopazVariable.Create('VERSION_BUILD_DATE', i.CreateObject(TTopazObject.Create(AnsiString(i.TOPAZ_BUILD_DATE)), TTopazTypeDefinitions.Defaults['STRING']), true);
  AInstance.Fields['VERSION_BUILD_TIME'] := TTopazVariable.Create('VERSION_BUILD_TIME', i.CreateObject(TTopazObject.Create(AnsiString(i.TOPAZ_BUILD_TIME)), TTopazTypeDefinitions.Defaults['STRING']), true);
  AInstance.Fields['VERSION_TARGET_OS'] := TTopazVariable.Create('VERSION_TARGET_OS', i.CreateObject(TTopazObject.Create(AnsiString(i.TOPAZ_TARGET_OS)), TTopazTypeDefinitions.Defaults['STRING']), true);
  AInstance.Fields['VERSION_TARGET_CPU'] := TTopazVariable.Create('VERSION_TARGET_CPU', i.CreateObject(TTopazObject.Create(AnsiString(i.TOPAZ_TARGET_CPU)), TTopazTypeDefinitions.Defaults['STRING']), true);
  AInstance.Fields['VERSION_AUTHORS'] := TTopazVariable.Create('VERSION_AUTHORS', i.CreateObject(TTopazObject.Create(UnicodeString(TOPAZ_AUTHORS)), TTopazTypeDefinitions.Defaults['UNICODESTRING']), true);
  AInstance.Fields['VERSION_CONTRIBUTORS'] := TTopazVariable.Create('VERSION_CONTRIBUTORS', i.CreateObject(TTopazObject.Create(UnicodeString(TOPAZ_CONTRIBUTORS)), TTopazTypeDefinitions.Defaults['UNICODESTRING']), true);
  AInstance.Fields['VERSION_OS_NAME'] := TTopazVariable.Create('VERSION_OS_NAME', i.CreateObject(TTopazObject.Create(AnsiString(GetOSName)), TTopazTypeDefinitions.Defaults['STRING']), true);

  AInstance.Fields['DEBUG'] := TTopazVariable.Create('DEBUG', i.CreateObject(TTopazObject.Create(false)), false);
end;

{ TTopazClassTCustomAttribute }

constructor TTopazClassTCustomAttribute.Create;
begin
  inherited Create('TCUSTOMATTRIBUTE', TTopazTypeDefinitions.Defaults['OBJECT'].PartClass, true);


end;

procedure TTopazClassTCustomAttribute.InitFields(AInstance: TTopazClassInstance);
begin
  inherited InitFields(AInstance);
end;

{ TTopazTypeExtensionBase }

function TTopazTypeExtensionBase.FuncSize(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
begin
  Result := AInterpreter.CreateObject(TTopazObject.Create(SizeOf(T)));
end;

function TTopazTypeExtensionBase.AddFunction(
  const AFunc: TTopazSimpleNativeFunction; const ACreateList: Boolean
  ): TTopazSimpleNativeFunction;
begin
  if ACreateList then
    Elements.Insert(AFunc.Name, TTopazObjectElement.Create(oeFunctions));

  Elements[AFunc.Name].AsFunctions.Add(AFunc);
  Result := AFunc;
end;

constructor TTopazTypeExtensionBase.Create(const AName,
  ATypeName: TTopazSourceString);
begin
  inherited Create(AName, ATypeName);

  AddFunction(TTopazSimpleNativeFunction.Create('SIZE', @FuncSize, [fdStatic])).SetReturnType(TTopazTypeDefinitions.Defaults['LONGNATURAL']);
end;

{ TTopazIntegerNumberExtension }

function TTopazIntegerNumberExtension.FuncToBoolean(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
begin
  Result := AInterpreter.CreateObject(TTopazObject.Create(AFunction.Owner.AsBoolean));
end;

function TTopazIntegerNumberExtension.FuncToDouble(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
begin
  Result := AInterpreter.CreateObject(TTopazObject.Create(AFunction.Owner.AsFloat));
end;

function TTopazIntegerNumberExtension.FuncToString(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
begin
  Result := AInterpreter.CreateObject(TTopazObject.Create(AFunction.Owner.AsString));
end;

function TTopazIntegerNumberExtension.FuncToStringAny(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  num: T;
  radix: byte;
  neg: Boolean;
  res: UnicodeString;
const
  ALL_DIGITS: UnicodeString = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';
begin
  try
    if AFunction.Owner.IsSignedInteger then
      num := AFunction.Owner.AsSignedInteger
    else
      num := AFunction.Owner.AsUnsignedInteger;

    radix := AParams[0].AsSignedInteger;
    if (radix < 1) or (radix > 36) then
      raise Exception.Create('');

    if num = 0 then res := '0'
    else if radix = 1 then res := IfThen(num {%H-}< 0, '-', '') + (UnicodeString('1') * Round(abs(double(num))))
    else if radix = 10 then res := UnicodeString(IntToStr(num))
    else begin
      res := '';
      neg := num {%H-}< 0;
      if neg then num := -num;

      while num > 0 do begin
        res := ALL_DIGITS[num mod radix + 1] + res;
        num := num div radix;
      end;

      if neg then res := '-' + res;
    end;

    Result := AInterpreter.CreateObject(TTopazObject.Create(res));
  except
    Result := AInterpreter.CreateObject(TTopazObject.Create(UnicodeString('')));
  end;
end;

function TTopazIntegerNumberExtension.FuncTryParse(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  vnum: T;
  res: Boolean;
begin
  vnum := 0;
  res := T.TryParse(AParams[0].AsString{%H-}, vnum);

  if res then
    AFunction.ChangeVariable(AInterpreter, AParams[1], AInterpreter.CreateObject(TTopazObject.Create(vnum)), false);

  Result := AInterpreter.CreateObject(TTopazObject.Create(res));
end;

constructor TTopazIntegerNumberExtension.Create(const AName, ATypeName: TTopazSourceString);
begin
  inherited Create(AName, ATypeName);

  AddFunction(TTopazSimpleNativeFunction.Create('TOBOOLEAN', @FuncToBoolean, [])).SetReturnType(TTopazTypeDefinitions.Defaults['BOOLEAN']);
  AddFunction(TTopazSimpleNativeFunction.Create('TODOUBLE', @FuncToDouble, [])).SetReturnType(TTopazTypeDefinitions.Defaults['DOUBLE']);
  AddFunction(TTopazSimpleNativeFunction.Create('TOSTRING', @FuncToString, [])).SetReturnType(TTopazTypeDefinitions.Defaults['UNICODESTRING']);
  AddFunction(TTopazSimpleNativeFunction.Create('TOSTRING', @FuncToStringAny, []), false).SetFunctionBase(1, 1, [TTopazTypeDefinitions.Defaults['TINYNATURAL']], [false], TTopazTypeDefinitions.Defaults['UNICODESTRING']);
  AddFunction(TTopazSimpleNativeFunction.Create('TRYPARSE', @FuncTryParse, [fdStatic])).SetFunctionBase(2, 2, [TTopazTypeDefinitions.Defaults['STRING'], TTopazTypeDefinitions.Defaults[ATypeName]], [false, true], TTopazTypeDefinitions.Defaults['BOOLEAN']);

end;

{ TTopazFloatNumberExtension }

constructor TTopazFloatNumberExtension.Create(const AName,
  ATypeName: TTopazSourceString);
begin
  inherited Create(AName, ATypeName);


end;

{ TTopazCharacterExtension }

constructor TTopazCharacterExtension.Create(const AName,
  ATypeName: TTopazSourceString);
begin
  inherited Create(AName, ATypeName);


end;

{ TTopazCStringExtension }

function TTopazCStringExtension.FuncLength(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
begin
  Result := AInterpreter.CreateObject(TTopazObject.Create(Int64(StrLen(AFunction.Owner.AsCString()))));
end;

constructor TTopazCStringExtension.Create(const AName,
  ATypeName: TTopazSourceString);
begin
  inherited Create(AName, ATypeName);

  AddFunction(TTopazSimpleNativeFunction.Create('LENGTH', @FuncLength, [])).SetReturnType(TTopazTypeDefinitions.Defaults['LONGINTEGER']);
end;

{ TTopazStringExtension }

function TTopazStringExtension.FuncAt(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  id: SizeInt;
  s: T;
begin
  s := T(AFunction{%H-}.Owner.AsString());
  id := AParams[0].AsSignedInteger;

  if ((id >= 1) and (id > Length(s))) or
    ((id < 1) and (-id >= Length(s))) then
      exit(AInterpreter.CreateObject(TTopazObject.Create(Default(C))));

  if id >= 1 then
    Result := AInterpreter.CreateObject(TTopazObject.Create(s[id]))
  else
    Result := AInterpreter.CreateObject(TTopazObject.Create(s[Length(s)+id]));
end;

function TTopazStringExtension.FuncLength(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
begin
  Result := AInterpreter.CreateObject(TTopazObject.Create(Int64(Length(AFunction.Owner.AsString()))));
end;

function TTopazStringExtension.FuncLowerCase(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  res: T;
begin
  res := T(UnicodeLowerCase(AFunction{%H-}.Owner.AsString()));
  Result := AInterpreter.CreateObject(TTopazObject.Create(res));
end;

function TTopazStringExtension.FuncSubstring(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  res: T;
  idf, cnt, pom: SizeInt;
begin
  res := T(AFunction{%H-}.Owner.AsString());

  idf := EnsureRange(AParams[0].AsSignedInteger, 1, Length(res));

  if Length(AParams) > 1 then
    cnt := EnsureRange(AParams[1].AsSignedInteger, 1, Length(res))
  else
    cnt := Length(res);

  if idf > cnt then begin
    pom := idf;
    idf := cnt;
    cnt := pom;
  end;

  res := Copy(res, idf, cnt - idf + 1);
  Result := AInterpreter.CreateObject(TTopazObject.Create(res));
end;

function TTopazStringExtension.FuncToCharArray(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  arr: TTopazNativeArray;
  str: T;
  i: SizeInt;
  obj: TTopazObject;
begin
  str := AFunction{%H-}.Owner.AsString();
  arr.Init(FCharType);

  for i := Low(str) to High(str) do begin
    obj := TTopazObject.Create(C(str[i]));
    arr.Add(obj, true);
    AInterpreter.AsyncContext(AThread).Collector.CollectObject(obj);
  end;

  Result := AInterpreter.CreateObject(TTopazObject.Create(arr));
  Result.TypeDefinition := FArrayType;
end;

function TTopazStringExtension.FuncUpperCase(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  res: T;
begin
  res := T(UnicodeUpperCase(AFunction{%H-}.Owner.AsString()));
  Result := AInterpreter.CreateObject(TTopazObject.Create(res));
end;

constructor TTopazStringExtension.Create(const AName,
  ATypeName: TTopazSourceString);
begin
  inherited Create(AName, ATypeName);

  if TypeInfo(C) = TypeInfo(WideChar) then begin
    FCharType := TTopazTypeDefinitions.Defaults['WIDECHAR'];
    FArrayType := TTopazTypeDefinitions.Defaults['TWIDECHARARRAY'];
  end else begin
    FCharType := TTopazTypeDefinitions.Defaults['CHAR'];
    FArrayType := TTopazTypeDefinitions.Defaults['TCHARARRAY'];
  end;

  AddFunction(TTopazSimpleNativeFunction.Create('AT', @FuncAt, [])).SetFunctionBase(1, 1, [TTopazTypeDefinitions.Defaults['LONGINTEGER']], [false], FCharType);
  AddFunction(TTopazSimpleNativeFunction.Create('LENGTH', @FuncLength, [])).SetReturnType(TTopazTypeDefinitions.Defaults['LONGINTEGER']);
  AddFunction(TTopazSimpleNativeFunction.Create('LOWERCASE', @FuncLowerCase, [])).SetReturnType(TTopazTypeDefinitions.Defaults[ATypeName]);
  AddFunction(TTopazSimpleNativeFunction.Create('UPPERCASE', @FuncUpperCase, [])).SetReturnType(TTopazTypeDefinitions.Defaults[ATypeName]);
  AddFunction(TTopazSimpleNativeFunction.Create('SUBSTRING', @FuncSubstring, [])).SetFunctionBase(2, 1, [TTopazTypeDefinitions.Defaults['LONGINTEGER'], TTopazTypeDefinitions.Defaults['LONGINTEGER']], [false, false], TTopazTypeDefinitions.Defaults[ATypeName]);
  AddFunction(TTopazSimpleNativeFunction.Create('TOCHARARRAY', @FuncToCharArray, [])).SetReturnType(FArrayType);
end;

{ TTopazBooleanExtension }

constructor TTopazBooleanExtension.Create(const AName,
  ATypeName: TTopazSourceString);
begin
  inherited Create(AName, ATypeName);


end;

{ TTopazArrayExtension }

function TTopazArrayExtension.FuncAdd(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  i: SizeInt;
  obj: TTopazObject;
begin
  Result := AInterpreter.CreateObject(TTopazObject.Create);

  for i := Low(AParams) to High(AParams) do begin
    obj := AParams[i].OpCast(AFunction{%H-}.Owner.Data.FArray.DataKind);
    AFunction{%H-}.Owner.Data.FArray.Add(obj, true);
    AInterpreter.AsyncContext(AThread).Collector.CollectObject(obj);
  end;
end;

function TTopazArrayExtension.FuncAt(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  id: SizeInt;
begin
  id := AParams[0].AsSignedInteger;

  if ((id >= 0) and (id >= AFunction{%H-}.Owner.Data.FArray.Size)) or
    ((id < 0) and (-id > AFunction{%H-}.Owner.Data.FArray.Size)) then
      exit(AInterpreter.CreateObject(TTopazObject.Create));

  if id >= 0 then
    Result := AInterpreter.CreateObject(AFunction{%H-}.Owner.Data.FArray[id])
  else
    Result := AInterpreter.CreateObject(AFunction{%H-}.Owner.Data.FArray[AFunction{%H-}.Owner.Data.FArray.Size+id]);
end;

function TTopazArrayExtension.FuncConcatenate(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  arr, data: TTopazNativeArray;
  i, j: SizeInt;
  obj: TTopazObject;
begin
  arr.Init(TTopazTypeDefinitions.Defaults['AUTO']);

  data := AFunction{%H-}.Owner.Data.FArray;
  for i := Low(data.Data) to High(data.Data) do
    arr.Add(data.Data[i], true);

  for i := Low(AParams) to High(AParams) do begin
    if AParams[i].IsArray then begin
      data := AParams[i].Data.FArray;
      for j := Low(data.Data) to High(data.Data) do
        arr.Add(data.Data[j], true);
    end else begin
      obj := AParams[i].Clone;
      arr.Add(obj, true);
      AInterpreter.AsyncContext(AThread).Collector.CollectObject(obj);
    end;
  end;

  Result := AInterpreter.CreateObject(TTopazObject.Create(arr));
  Result.TypeDefinition := TTopazTypeDefinitions.Defaults['TAUTOARRAY'];
end;

function TTopazArrayExtension.FuncDelete(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  ids, ide: SizeInt;
  data: TTopazNativeArray;
begin
  Result := AInterpreter.CreateObject(TTopazObject.Create);

  data := AFunction{%H-}.Owner.Data.FArray;

  ids := AParams[0].AsSignedInteger;

  if (ids >= data.Size) or (ids < -data.Size) then exit;
  if ids < 0 then ids := data.Size + ids;

  if Length(AParams) > 1 then begin
    ide := AParams[1].AsSignedInteger;

    if (ide >= data.Size) or (ide < -data.Size) then exit;
    if ide < 0 then ide := data.Size + ide;
  end else ide := data.Size-1;

  if (ids > ide) then exit;

  AFunction{%H-}.Owner.Data.FArray.Delete(ids, ide);
end;

function TTopazArrayExtension.FuncDuplicate(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  arr, data: TTopazNativeArray;
  i: SizeInt;
  typ: TTopazTypeDefinition;
begin
  data := AFunction{%H-}.Owner.Data.FArray;
  arr.Init(data.DataKind);

  for i := Low(data.Data) to High(data.Data) do
    arr.Add(data.Data[i], true);

  typ := AFunction{%H-}.Owner.TypeDefinition;

  if AFunction{%H-}.Owner.HasCustomType then
    typ := typ.Clone;

  Result := AInterpreter.CreateObject(TTopazObject.Create(arr), typ, AFunction{%H-}.Owner.HasCustomType);
end;

function TTopazArrayExtension.FuncEvery(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  res: Boolean = true;
  i: SizeInt;
  data: TTopazNativeArray;
  obj, id: TTopazObject;
begin
  if AParams[0].Data.FCallable.IsProcedure then
    raise ETopazRuntimeError.Create(AInterpreter.StartPos, AInterpreter.EndPos, TOPAZ_RS_RUNTIME_ILLEGAL_PROC, TOPAZ_RUNTIME_ILLEGAL_PROC, AInterpreter);

  data := AFunction{%H-}.Owner.Data.FArray;

  for i := Low(data.Data) to High(data.Data) do begin
    if AParams[0].Data.FCallable.ParamsCount > 1 then begin
      id := AInterpreter.CreateObject(TTopazObject.Create(i));
      AInterpreter.AsyncContext(AThread).Collector.CollectObject(id);
      obj := AParams[0].Data.FCallable.Invoke(AInterpreter, AThread, [data.Data[i], id], [data.Data[i].IsVar, false], [], []);
    end else obj := AParams[0].Data.FCallable.Invoke(AInterpreter, AThread, [data.Data[i]], [data.Data[i].IsVar], [], []);

    obj.IncRef; // todo gc
    AInterpreter.AsyncContext(AThread).Collector.CollectObject(obj);

    res := res and obj.AsBoolean();
    if not res then break;
  end;

  Result := AInterpreter.CreateObject(TTopazObject.Create(res));
end;

function TTopazArrayExtension.FuncFill(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  data: TTopazNativeArray;
  ids, ide, i: SizeInt;
  obj: TTopazObject;
begin
  Result := AInterpreter.CreateObject(TTopazObject.Create);

  data := AFunction{%H-}.Owner.Data.FArray;

  if Length(AParams) > 1 then begin
    ids := AParams[1].AsSignedInteger;

    if (ids >= data.Size) or (ids < -data.Size) then exit;
    if ids < 0 then ids := data.Size + ids;
  end else ids := 0;

  if Length(AParams) > 2 then begin
    ide := AParams[2].AsSignedInteger;

    if (ide >= data.Size) or (ide < -data.Size) then exit;
    if ide < 0 then ide := data.Size + ide;
  end else ide := data.Size-1;

  if (ids > ide) then exit;

  obj := AParams[0].OpCast(data.DataKind);
  try
    for i := ids to ide do begin
      data[i].DecSetRef;
      data[i].DecRef;
      data[i] := obj;
      obj.IncRef;
      obj.IncSetRef;
    end;
  finally
    AInterpreter.AsyncContext(AThread).Collector.CollectObject(obj);
  end;
end;

function TTopazArrayExtension.FuncFilter(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  i: SizeInt;
  data, arr: TTopazNativeArray;
  obj, id: TTopazObject;
begin
  if AParams[0].Data.FCallable.IsProcedure then
    raise ETopazRuntimeError.Create(AInterpreter.StartPos, AInterpreter.EndPos, TOPAZ_RS_RUNTIME_ILLEGAL_PROC, TOPAZ_RUNTIME_ILLEGAL_PROC, AInterpreter);

  data := AFunction{%H-}.Owner.Data.FArray;
  arr.Init(TTopazTypeDefinitions.Defaults['AUTO']);

  for i := Low(data.Data) to High(data.Data) do begin
    if AParams[0].Data.FCallable.ParamsCount > 1 then begin
      id := AInterpreter.CreateObject(TTopazObject.Create(i));
      AInterpreter.AsyncContext(AThread).Collector.CollectObject(id);
      obj := AParams[0].Data.FCallable.Invoke(AInterpreter, AThread, [data.Data[i], id], [data.Data[i].IsVar, false], [], []);
    end else obj := AParams[0].Data.FCallable.Invoke(AInterpreter, AThread, [data.Data[i]], [data.Data[i].IsVar], [], []);

    if obj.AsBoolean then
      arr.Add(data.Data[i], true);

    AInterpreter.AsyncContext(AThread).Collector.CollectObject(obj);
  end;

  Result := AInterpreter.CreateObject(TTopazObject.Create(arr), TTopazTypeDefinitions.Defaults['TAUTOARRAY']);
end;

function TTopazArrayExtension.FuncForeach(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  i: SizeInt;
  data: TTopazNativeArray;
  obj, id: TTopazObject;
begin
  Result := AInterpreter.CreateObject(TTopazObject.Create);
  data := AFunction{%H-}.Owner.Data.FArray;

  for i := Low(data.Data) to High(data.Data) do begin
    if AParams[0].Data.FCallable.ParamsCount > 1 then begin
      id := AInterpreter.CreateObject(TTopazObject.Create(i));
      AInterpreter.AsyncContext(AThread).Collector.CollectObject(id);
      obj := AParams[0].Data.FCallable.Invoke(AInterpreter, AThread, [data.Data[i], id], [data.Data[i].IsVar, false], [], []);
    end else obj := AParams[0].Data.FCallable.Invoke(AInterpreter, AThread, [data.Data[i]], [data.Data[i].IsVar], [], []);

    obj.IncRef;
    AInterpreter.AsyncContext(AThread).Collector.CollectObject(obj);
  end;
end;

function TTopazArrayExtension.FuncInsert(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  id: SizeInt;
  obj: TTopazObject;
begin
  Result := AInterpreter.CreateObject(TTopazObject.Create);

  id := AParams[1].AsSignedInteger;
  if id < 0 then id += AFunction{%H-}.Owner.Data.FArray.Size;

  obj := AParams[0].OpCast(AFunction{%H-}.Owner.Data.FArray.DataKind);
  AFunction{%H-}.Owner.Data.FArray.Insert(id, obj, true);
  AInterpreter.AsyncContext(AThread).Collector.CollectObject(obj);
end;

function TTopazArrayExtension.FuncJoin(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  res: UnicodeString = '';
  sep: UnicodeString;
  i: SizeInt;
  data: TTopazNativeArray;
begin
  if Length(AParams) > 0 then
    sep := AParams[0].AsString()
  else
    sep := '';

  data := AFunction{%H-}.Owner.Data.FArray;

  for i := Low(data.Data) to High(data.Data) do begin
    res += data[i].AsString();

    if i < High(data.Data) then
      res += sep;
  end;

  Result := AInterpreter.CreateObject(TTopazObject.Create(res));
end;

function TTopazArrayExtension.FuncLength(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
begin
  Result := AInterpreter.CreateObject(TTopazObject.Create(AFunction{%H-}.Owner.Data.FArray.Size));
end;

function TTopazArrayExtension.FuncMap(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  arr, data: TTopazNativeArray;
  i: SizeInt;
  obj, id: TTopazObject;
begin
  if AParams[0].Data.FCallable.IsProcedure then
    raise ETopazRuntimeError.Create(AInterpreter.StartPos, AInterpreter.EndPos, TOPAZ_RS_RUNTIME_ILLEGAL_PROC, TOPAZ_RUNTIME_ILLEGAL_PROC, AInterpreter);

  data := AFunction{%H-}.Owner.Data.FArray;
  arr.Init(TTopazTypeDefinitions.Defaults['AUTO']);

  for i := Low(data.Data) to High(data.Data) do begin
    if AParams[0].Data.FCallable.ParamsCount > 1 then begin
      id := AInterpreter.CreateObject(TTopazObject.Create(i));
      AInterpreter.AsyncContext(AThread).Collector.CollectObject(id);
      obj := AParams[0].Data.FCallable.Invoke(AInterpreter, AThread, [data.Data[i], id], [data.Data[i].IsVar, false], [], []);
    end else obj := AParams[0].Data.FCallable.Invoke(AInterpreter, AThread, [data.Data[i]], [data.Data[i].IsVar], [], []);

    arr.Add(obj, true);
    AInterpreter.AsyncContext(AThread).Collector.CollectObject(obj);
  end;

  Result := AInterpreter.CreateObject(TTopazObject.Create(arr));
  Result.TypeDefinition := TTopazTypeDefinitions.Defaults['TAUTOARRAY'];
end;

function TTopazArrayExtension.FuncReduce(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  acc: TTopazObject;
  i: SizeInt;
  data: TTopazNativeArray;
  rev: Boolean;

  procedure Reduce; inline;
  var
    id: TTopazObject;
  begin
    if AParams[0].Data.FCallable.ParamsCount > 2 then begin
      id := AInterpreter.CreateObject(TTopazObject.Create(i));
      AInterpreter.AsyncContext(AThread).Collector.CollectObject(id);
      acc := AParams[0].Data.FCallable.Invoke(AInterpreter, AThread, [acc, data[i], id], [false, data[i].IsVar, false], [], []);
    end else acc := AParams[0].Data.FCallable.Invoke(AInterpreter, AThread, [acc, data[i]], [false, data[i].IsVar], [], []);

    AInterpreter.AsyncContext(AThread).Collector.CollectObject(acc);
  end;

begin
  if AParams[0].Data.FCallable.IsProcedure then
    raise ETopazRuntimeError.Create(AInterpreter.StartPos, AInterpreter.EndPos, TOPAZ_RS_RUNTIME_ILLEGAL_PROC, TOPAZ_RUNTIME_ILLEGAL_PROC, AInterpreter);

  data := AFunction{%H-}.Owner.Data.FArray;
  rev := (Length(AParams) > 2) and (AParams[2].AsBoolean);

  if Length(AParams) > 1 then
    acc := AParams[1].Clone
  else if data.Size > 0 then
    acc := TTopazObject.CreateDefault(data[ifthen(rev, data.Size-1, 0)].TypeDefinition, AInterpreter)
  else
    acc := TTopazObject.CreateDefault(data.DataKind, AInterpreter);

  acc.IncRef;

  AInterpreter.AsyncContext(AThread).Collector.CollectObject(acc);

  if rev then
    for i := data.Size-1 downto 0 do Reduce
  else
    for i := 0 to data.Size-1 do Reduce;

  Result := acc;
end;

function TTopazArrayExtension.FuncRemove(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  id: SizeInt;
begin
  Result := AInterpreter.CreateObject(TTopazObject.Create);

  id := AParams[0].AsSignedInteger;
  if id < 0 then id += AFunction{%H-}.Owner.Data.FArray.Size;

  if (id < 0) or (id >= AFunction{%H-}.Owner.Data.FArray.Size) then exit;

  AFunction{%H-}.Owner.Data.FArray.Remove(id);
end;

function TTopazArrayExtension.FuncResize(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  nsize: SizeInt;
begin
  nsize := AParams[0].AsSignedInteger;
  if (nsize >= 0) and (nsize < MaxListSize) then
    AFunction{%H-}.Owner.Data.FArray.Resize(nsize, AInterpreter, AInterpreter.AsyncContext(AThread).Collector);

  Result := AInterpreter.CreateObject(TTopazObject.Create);
end;

function TTopazArrayExtension.FuncReverse(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  i: SizeInt;
  data: TTopazNativeArray;
  obj: TTopazObject;
begin
  Result := AInterpreter.CreateObject(TTopazObject.Create);
  data := AFunction{%H-}.Owner.Data.FArray;

  for i := 0 to data.Size div 2 - 1 do begin
    obj := data[data.Size-1-i];
    data[data.Size-1-i] := data[i];
    data[i] := obj;
  end;
end;

function TTopazArrayExtension.FuncReversed(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  arr, data: TTopazNativeArray;
  i: SizeInt;
  typ: TTopazTypeDefinition;
begin
  data := AFunction{%H-}.Owner.Data.FArray;
  arr.Init(data.DataKind);

  for i := High(data.Data) downto Low(data.Data) do
    arr.Add(data.Data[i], true);

  typ := AFunction{%H-}.Owner.TypeDefinition;

  if AFunction{%H-}.Owner.HasCustomType then
    typ := typ.Clone;

  Result := AInterpreter.CreateObject(TTopazObject.Create(arr), typ, AFunction{%H-}.Owner.HasCustomType);
end;

function TTopazArrayExtension.FuncSome(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  res: Boolean = false;
  i: SizeInt;
  data: TTopazNativeArray;
  obj, id: TTopazObject;
begin
  if AParams[0].Data.FCallable.IsProcedure then
    raise ETopazRuntimeError.Create(AInterpreter.StartPos, AInterpreter.EndPos, TOPAZ_RS_RUNTIME_ILLEGAL_PROC, TOPAZ_RUNTIME_ILLEGAL_PROC, AInterpreter);

  data := AFunction{%H-}.Owner.Data.FArray;

  for i := Low(data.Data) to High(data.Data) do begin
    if AParams[0].Data.FCallable.ParamsCount > 1 then begin
      id := AInterpreter.CreateObject(TTopazObject.Create(i));
      AInterpreter.AsyncContext(AThread).Collector.CollectObject(id);
      obj := AParams[0].Data.FCallable.Invoke(AInterpreter, AThread, [data.Data[i], id], [data.Data[i].IsVar, false], [], []);
    end else obj := AParams[0].Data.FCallable.Invoke(AInterpreter, AThread, [data.Data[i]], [data.Data[i].IsVar], [], []);

    obj.IncRef;
    AInterpreter.AsyncContext(AThread).Collector.CollectObject(obj);

    res := res or obj.AsBoolean();
    if res then break;
  end;

  Result := AInterpreter.CreateObject(TTopazObject.Create(res));
end;

function TTopazArrayExtension.FuncSort(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  params: array of Pointer = nil;
begin
  Result := AInterpreter.CreateObject(TTopazObject.Create);

  if Length(AParams) > 0 then begin
    SetLength(params, 3);
    params[0] := AInterpreter;
    params[1] := AThread;
    params[2] := AParams[0];
  end;

  TTopazArraySorter.specialize Sort<TTopazObject>(AFunction{%H-}.Owner.Data.FArray.Data, params);
end;

function TTopazArrayExtension.FuncSorted(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  arr, data: TTopazNativeArray;
  i: SizeInt;
  typ: TTopazTypeDefinition;
  params: array of Pointer = nil;
begin
  data := AFunction{%H-}.Owner.Data.FArray;
  arr.Init(data.DataKind);

  for i := Low(data.Data) to High(data.Data) do
    arr.Add(data.Data[i], true);

  if Length(AParams) > 0 then begin
    SetLength(params, 3);
    params[0] := AInterpreter;
    params[1] := AThread;
    params[2] := AParams[0];
  end;

  TTopazArraySorter.specialize Sort<TTopazObject>(arr.Data, params);

  typ := AFunction{%H-}.Owner.TypeDefinition;

  if AFunction{%H-}.Owner.HasCustomType then
    typ := typ.Clone;

  Result := AInterpreter.CreateObject(TTopazObject.Create(arr), typ, AFunction{%H-}.Owner.HasCustomType);
end;

constructor TTopazArrayExtension.Create(const AName,
  ATypeName: TTopazSourceString);
begin
  inherited Create(AName, ATypeName);

  AddFunction(TTopazSimpleNativeFunction.Create('ADD', @FuncAdd, [fdVarArgs, fdProcedure]));
  AddFunction(TTopazSimpleNativeFunction.Create('AT', @FuncAt, [])).SetFunctionBase(1, 1, [TTopazTypeDefinitions.Defaults['LONGINTEGER']], [false], TTopazTypeDefinitions.Defaults['AUTO']);
  AddFunction(TTopazSimpleNativeFunction.Create('CONCATENATE', @FuncConcatenate, [fdVarArgs])).SetReturnType(TTopazTypeDefinitions.Defaults['AUTO']);
  AddFunction(TTopazSimpleNativeFunction.Create('DELETE', @FuncDelete, [fdProcedure])).SetFunctionBase(2, 1, [TTopazTypeDefinitions.Defaults['LONGINTEGER'], TTopazTypeDefinitions.Defaults['LONGINTEGER']], [false, false], TTopazTypeDefinitions.Defaults['AUTO']);
  AddFunction(TTopazSimpleNativeFunction.Create('DUPLICATE', @FuncDuplicate, [])).SetReturnType(TTopazTypeDefinitions.Defaults['TAUTOARRAY']);
  AddFunction(TTopazSimpleNativeFunction.Create('EVERY', @FuncEvery, [])).SetFunctionBase(1, 1, [TTopazTypeDefinitions.Defaults['DELEGATE']], [false], TTopazTypeDefinitions.Defaults['BOOLEAN']);
  AddFunction(TTopazSimpleNativeFunction.Create('FILL', @FuncFill, [fdProcedure])).SetFunctionBase(3, 1, [TTopazTypeDefinitions.Defaults['AUTO'], TTopazTypeDefinitions.Defaults['LONGINTEGER'], TTopazTypeDefinitions.Defaults['LONGINTEGER']], [false, false, false], TTopazTypeDefinitions.Defaults['AUTO']);
  AddFunction(TTopazSimpleNativeFunction.Create('FILTER', @FuncFilter, [])).SetFunctionBase(1, 1, [TTopazTypeDefinitions.Defaults['DELEGATE']], [false], TTopazTypeDefinitions.Defaults['TAUTOARRAY']);
  AddFunction(TTopazSimpleNativeFunction.Create('FOREACH', @FuncForeach, [fdProcedure])).SetFunctionBase(1, 1, [TTopazTypeDefinitions.Defaults['DELEGATE']], [false], TTopazTypeDefinitions.Defaults['AUTO']);
  AddFunction(TTopazSimpleNativeFunction.Create('INSERT', @FuncInsert, [fdProcedure])).SetFunctionBase(2, 2, [TTopazTypeDefinitions.Defaults['AUTO'], TTopazTypeDefinitions.Defaults['LONGINTEGER']], [false, false], TTopazTypeDefinitions.Defaults['AUTO']);
  AddFunction(TTopazSimpleNativeFunction.Create('JOIN', @FuncJoin, [])).SetFunctionBase(1, 0, [TTopazTypeDefinitions.Defaults['UNICODESTRING']], [false], TTopazTypeDefinitions.Defaults['UNICODESTRING']);
  AddFunction(TTopazSimpleNativeFunction.Create('LENGTH', @FuncLength, [])).SetReturnType(TTopazTypeDefinitions.Defaults['LONGINTEGER']);
  AddFunction(TTopazSimpleNativeFunction.Create('MAP', @FuncMap, [])).SetFunctionBase(1, 1, [TTopazTypeDefinitions.Defaults['DELEGATE']], [false], TTopazTypeDefinitions.Defaults['TAUTOARRAY']);
  AddFunction(TTopazSimpleNativeFunction.Create('REDUCE', @FuncReduce, [])).SetFunctionBase(3, 1, [TTopazTypeDefinitions.Defaults['DELEGATE'], TTopazTypeDefinitions.Defaults['AUTO'], TTopazTypeDefinitions.Defaults['BOOLEAN']], [false, false, false], TTopazTypeDefinitions.Defaults['AUTO']);
  AddFunction(TTopazSimpleNativeFunction.Create('REMOVE', @FuncRemove, [fdProcedure])).SetFunctionBase(1, 1, [TTopazTypeDefinitions.Defaults['LONGINTEGER']], [false], TTopazTypeDefinitions.Defaults['AUTO']);
  AddFunction(TTopazSimpleNativeFunction.Create('RESIZE', @FuncResize, [fdProcedure])).SetFunctionBase(1, 1, [TTopazTypeDefinitions.Defaults['LONGINTEGER']], [false], TTopazTypeDefinitions.Defaults['AUTO']);
  AddFunction(TTopazSimpleNativeFunction.Create('REVERSE', @FuncReverse, [fdProcedure]));
  AddFunction(TTopazSimpleNativeFunction.Create('REVERSED', @FuncReversed, [])).SetReturnType(TTopazTypeDefinitions.Defaults['TAUTOARRAY']);
  AddFunction(TTopazSimpleNativeFunction.Create('SOME', @FuncSome, [])).SetFunctionBase(1, 1, [TTopazTypeDefinitions.Defaults['DELEGATE']], [false], TTopazTypeDefinitions.Defaults['BOOLEAN']);
  AddFunction(TTopazSimpleNativeFunction.Create('SORT', @FuncSort, [fdProcedure])).SetFunctionBase(1, 0, [TTopazTypeDefinitions.Defaults['DELEGATE']], [false], TTopazTypeDefinitions.Defaults['AUTO']);
  AddFunction(TTopazSimpleNativeFunction.Create('SORTED', @FuncSorted, [])).SetFunctionBase(1, 0, [TTopazTypeDefinitions.Defaults['DELEGATE']], [false], TTopazTypeDefinitions.Defaults['TAUTOARRAY']);
end;

{ TTopazDelegateExtension }

function TTopazDelegateExtension.FuncFlags(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  res: QWord = 0;
  c: TTopazCallable;
begin
  c := AFunction{%H-}.Owner.Data.FCallable;

  if c.IsAbstract then
    res := res or 1;
  if c.IsAsync then
    res := res or (1 shl 1);
  if c.IsExternal then
    res := res or (1 shl 2);
  if c.IsGeneric then
    res := res or (1 shl 3);
  if c.IsExternal then
    res := res or (1 shl 4);
  if c.IsLocal then
    res := res or (1 shl 5);
  if c.IsOperator then
    res := res or (1 shl 6);
  if c.IsProcedure then
    res := res or (1 shl 7);
  if c.IsStatic then
    res := res or (1 shl 8);
  if c.IsVarArgs then
    res := res or (1 shl 9);

  Result := AInterpreter.CreateObject(TTopazObject.Create(res));
end;

function TTopazDelegateExtension.FuncParamsCount(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
begin
  Result := AInterpreter.CreateObject(TTopazObject.Create(AFunction{%H-}.Owner.Data.FCallable.ParamsCount));
end;

function TTopazDelegateExtension.FuncRequiredParamsCount(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
begin
  Result := AInterpreter.CreateObject(TTopazObject.Create(AFunction{%H-}.Owner.Data.FCallable.RequiredParamsCount));
end;

function TTopazDelegateExtension.FuncReturns(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  typ: TTopazTypeDefinition;
begin
  typ := AFunction{%H-}.Owner.Data.FCallable.ReturnType(AInterpreter, AThread);
  Result := AInterpreter.CreateObject(TTopazObject.Create(typ, typ.Temporary));
end;

constructor TTopazDelegateExtension.Create(const AName,
  ATypeName: TTopazSourceString);
begin
  inherited Create(AName, ATypeName);

  AddFunction(TTopazSimpleNativeFunction.Create('FLAGS', @FuncFlags, [])).SetReturnType(TTopazTypeDefinitions.Defaults['LONGNATURAL']);
  AddFunction(TTopazSimpleNativeFunction.Create('PARAMSCOUNT', @FuncParamsCount, [])).SetReturnType(TTopazTypeDefinitions.Defaults['LONGINTEGER']);
  AddFunction(TTopazSimpleNativeFunction.Create('REQUIREDPARAMSCOUNT', @FuncRequiredParamsCount, [])).SetReturnType(TTopazTypeDefinitions.Defaults['LONGINTEGER']);
  AddFunction(TTopazSimpleNativeFunction.Create('RETURNS', @FuncReturns, [])).SetReturnType(TTopazTypeDefinitions.Defaults['AUTO']);
end;

{ TTopazPointerExtension }

function TTopazPointerExtension.FuncNew(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  s: PtrUInt;
begin
  Result := AInterpreter.CreateObject(TTopazObject.Create);
  if AFunction{%H-}.Owner.Data.FPointer.IsDefaultNil then exit;

  s := AParams[0].AsUnsignedInteger;

  if s >= 1000000 then
    AInterpreter.AddHintToQueue(hdWarning, TTopazSourceString(s.ToString()), TOPAZ_RS_WARNING_PTR_BIGSIZE, AThread);

  AFunction{%H-}.Owner.Data.FPointer.NewPtr(s);
end;

function TTopazPointerExtension.FuncFree(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
begin
  Result := AInterpreter.CreateObject(TTopazObject.Create);
  if AFunction{%H-}.Owner.Data.FPointer.IsDefaultNil then exit;

  AFunction{%H-}.Owner.Data.FPointer.FreePtr;
end;

function TTopazPointerExtension.FuncByteSize(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
begin
  Result := AInterpreter.CreateObject(TTopazObject.Create(AFunction{%H-}.Owner.Data.FPointer.SizePtr));
end;

function TTopazPointerExtension.FuncResize(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  s: PtrUInt;
begin
  Result := AInterpreter.CreateObject(TTopazObject.Create);
  if AFunction{%H-}.Owner.Data.FPointer.IsDefaultNil then exit;

  s := AParams[0].AsUnsignedInteger;

  if s >= 1000000 then
    AInterpreter.AddHintToQueue(hdWarning, TTopazSourceString(s.ToString()), TOPAZ_RS_WARNING_PTR_BIGSIZE, AThread);

  AFunction{%H-}.Owner.Data.FPointer.ResizePtr(s);
end;

function TTopazPointerExtension.FuncFill(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  v: Byte;
  offset, size: PtrUInt;
  p: Pointer;
begin
  Result := AInterpreter.CreateObject(TTopazObject.Create);
  if AFunction{%H-}.Owner.Data.FPointer.IsDefaultNil then exit;

  v := AParams[0].AsUnsignedInteger;

  if Length(AParams) > 1 then
    offset := AParams[1].AsUnsignedInteger
  else
    offset := 0;

  if Length(AParams) > 2 then begin
    size := AParams[2].AsUnsignedInteger;

    if (size < 1) or (size > AFunction{%H-}.Owner.Data.FPointer.SizePtr) then exit;
  end else size := AFunction{%H-}.Owner.Data.FPointer.SizePtr;

  if offset + size > AFunction{%H-}.Owner.Data.FPointer.SizePtr then exit;

  p := AFunction{%H-}.Owner.Data.FPointer.Data + offset;
  FillByte(p, size, v);
end;

function TTopazPointerExtension.FuncFreeable(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
begin
  Result := AInterpreter.CreateObject(TTopazObject.Create);
  if AFunction{%H-}.Owner.Data.FPointer.IsDefaultNil then exit;

  AFunction{%H-}.Owner.Data.FPointer.Freeable := AParams[0].AsBoolean;
end;

function TTopazPointerExtension.FuncAddress(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
begin
  Result := AInterpreter.CreateObject(TTopazObject.Create(AFunction{%H-}.Owner.Data.FPointer.AddressPtr));
end;

function TTopazPointerExtension.FuncChangeAddress(
  var AInterpreter: TTopazInterpreter; AThread: TThread;
  const AParams: array of TTopazObject; const ARefs: array of Boolean;
  const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  adr: PtrUInt;
begin
  Result := AInterpreter.CreateObject(TTopazObject.Create);
  if AFunction{%H-}.Owner.Data.FPointer.IsDefaultNil then exit;

  adr := AParams[0].AsUnsignedInteger;
  AFunction{%H-}.Owner.Data.FPointer.ChangeAddressPtr(adr);
end;

function TTopazPointerExtension.FuncValue(var AInterpreter: TTopazInterpreter;
  AThread: TThread; const AParams: array of TTopazObject;
  const ARefs: array of Boolean; const AVarRefs: array of TTopazVariable;
  const AGenerics: array of TTopazTypeDefinition;
  const AFunction: TTopazNativeFunction): TTopazObject;
var
  offset: PtrUInt = 0;
  size: SizeInt;
  typ: TTopazTypeDefinition;
  ptr: Pointer;

  procedure AnalyzePointer;
  var
    v: Pointer;
    s: PtrUInt;
  begin
    v := Pointer(ptr^);
    s := MemSize(v);
    Result := AInterpreter.CreateObject(TTopazObject.Create(TTopazNativePointer.CreateCustom(v, s)));
  end;

  procedure AnalyzeEnum;
  var
    v: Int64;
  begin
    v := Int64(ptr^);
    Result := AInterpreter.CreateObject(TTopazObject.Create(v, true, typ));
  end;

  procedure AnalyzeRecord;
  var
    v: Pointer;
  begin
    Result := AInterpreter.CreateObject(TTopazObject.Create(TTopazNativeRecord.Create(typ, false)));
    Result.DataPtr^.FRecord.ResetFields;
    v := Result.DataPtr^.FRecord.Data;
    Move(ptr, v, Min(size, Int64(Result.DataPtr^.FRecord.DataSize)));
  end;

  procedure AnalyzeRange;
  var
    v: TTopazNativeRangeValue;
  begin
    v.FType := typ;
    case typ.PartRange.Kind of
      rvtInteger:
        v.FIValue := Int64(ptr^);
      rvtDouble:
        v.FDValue := Double(ptr^);
      rvtChar:
        v.FCValue := WideChar(ptr^);
      rvtString:
        v.FSValue := WideString(ptr^);
    end;
    v.Ensure;

    Result := AInterpreter.CreateObject(TTopazObject.Create(v));
  end;

begin
  Result := nil;

  if (Length(AGenerics) <> 1) then begin
    Result := AInterpreter.CreateObject(TTopazObject.Create);
    AFunction.ReportInvalidGenerics(AInterpreter, AThread);
  end;

  size := AGenerics[0].SizeForPointer;

  if size < 0 then begin
    Result := AInterpreter.CreateObject(TTopazObject.Create);
    AFunction.ReportInvalidGenerics(AInterpreter, AThread);
  end;

  if Length(AParams) = 1 then
    offset := AParams[0].AsUnsignedInteger;

  if offset + size > AFunction{%H-}.Owner.Data.FPointer.SizePtr then begin
    Result := AInterpreter.CreateObject(TTopazObject.Create);
    AFunction.ReportInvalidGenerics(AInterpreter, AThread);
  end;

  ptr := AFunction{%H-}.Owner.Data.FPointer.Data + offset;

  typ := AGenerics[0].WithoutAlias;
  case typ.Kind of
    dkPointer:
      AnalyzePointer;
    dkEnum:
      AnalyzeEnum;
    dkRecord:
      AnalyzeRecord;
    dkRange:
      AnalyzeRange;
    dkBasic:
      case typ.PartBasic of
        okByte:
          Result := AInterpreter.CreateObject(TTopazObject.Create(Byte(ptr^)));
        okShortInt:
          Result := AInterpreter.CreateObject(TTopazObject.Create(ShortInt(ptr^)));
        okSmallInt:
          Result := AInterpreter.CreateObject(TTopazObject.Create(SmallInt(ptr^)));
        okWord:
          Result := AInterpreter.CreateObject(TTopazObject.Create(Word(ptr^)));
        okLongInt:
          Result := AInterpreter.CreateObject(TTopazObject.Create(LongInt(ptr^)));
        okLongWord:
          Result := AInterpreter.CreateObject(TTopazObject.Create(LongWord(ptr^)));
        okInt64:
          Result := AInterpreter.CreateObject(TTopazObject.Create(Int64(ptr^)));
        okQWord:
          Result := AInterpreter.CreateObject(TTopazObject.Create(QWord(ptr^)));
        okSingle:
          Result := AInterpreter.CreateObject(TTopazObject.Create(Single(ptr^)));
        okDouble:
          Result := AInterpreter.CreateObject(TTopazObject.Create(Double(ptr^)));
        okCurrency:
          Result := AInterpreter.CreateObject(TTopazObject.Create(Currency(ptr^)));
        okBoolean:
          Result := AInterpreter.CreateObject(TTopazObject.Create(Boolean(ptr^)));
        okChar:
          Result := AInterpreter.CreateObject(TTopazObject.Create(Char(ptr^)));
        okWideChar:
          Result := AInterpreter.CreateObject(TTopazObject.Create(WideChar(ptr^)));
        okAnsiString:
          Result := AInterpreter.CreateObject(TTopazObject.Create(AnsiString(ptr^)));
        okWideString:
          Result := AInterpreter.CreateObject(TTopazObject.Create(WideString(ptr^)));
        okRawByteString:
          Result := AInterpreter.CreateObject(TTopazObject.Create(RawByteString(ptr^)));
        okUnicodeString:
          Result := AInterpreter.CreateObject(TTopazObject.Create(UnicodeString(ptr^)));
        okPChar:
          Result := AInterpreter.CreateObject(TTopazObject.Create(PChar(ptr^)));
        okPWideChar:
          Result := AInterpreter.CreateObject(TTopazObject.Create(PWideChar(ptr^)));
      end;
  end;
end;

constructor TTopazPointerExtension.Create(const AName,
  ATypeName: TTopazSourceString);
begin
  inherited Create(AName, ATypeName);

  AddFunction(TTopazSimpleNativeFunction.Create('NEW', @FuncNew, [fdProcedure])).SetFunctionBase(1, 1, [TTopazTypeDefinitions.Defaults['LONGNATURAL']], [false], TTopazTypeDefinitions.Defaults['AUTO']);
  AddFunction(TTopazSimpleNativeFunction.Create('FREE', @FuncFree, [fdProcedure]));
  AddFunction(TTopazSimpleNativeFunction.Create('BYTESIZE', @FuncByteSize, [])).SetReturnType(TTopazTypeDefinitions.Defaults['LONGNATURAL']);
  AddFunction(TTopazSimpleNativeFunction.Create('RESIZE', @FuncResize, [fdProcedure])).SetFunctionBase(1, 1, [TTopazTypeDefinitions.Defaults['LONGNATURAL']], [false], TTopazTypeDefinitions.Defaults['AUTO']);
  AddFunction(TTopazSimpleNativeFunction.Create('FILL', @FuncFill, [fdProcedure])).SetFunctionBase(3, 1, [TTopazTypeDefinitions.Defaults['TINYNATURAL'], TTopazTypeDefinitions.Defaults['LONGNATURAL'], TTopazTypeDefinitions.Defaults['LONGNATURAL']], [false, false, false], TTopazTypeDefinitions.Defaults['AUTO']);
  AddFunction(TTopazSimpleNativeFunction.Create('FREEABLE', @FuncFreeable, [fdProcedure])).SetFunctionBase(1, 1, TTopazTypeDefinitions.Defaults['BOOLEAN'], [false], TTopazTypeDefinitions.Defaults['AUTO']);
  AddFunction(TTopazSimpleNativeFunction.Create('ADDRESS', @FuncAddress, [])).SetReturnType(TTopazTypeDefinitions.Defaults['LONGNATURAL']);
  AddFunction(TTopazSimpleNativeFunction.Create('CHANGEADDRESS', @FuncChangeAddress, [fdProcedure])).SetFunctionBase(1, 1, [TTopazTypeDefinitions.Defaults['LONGNATURAL']], [false], TTopazTypeDefinitions.Defaults['AUTO']);
  AddFunction(TTopazSimpleNativeFunction.Create('VALUE', @FuncValue, [fdGeneric])).SetFunctionBase(1, 0, [TTopazTypeDefinitions.Defaults['LONGNATURAL']], [false], TTopazTypeDefinitions.Defaults['AUTO']);

end;

end.

