{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Source Code Lexer
}

unit Topaz.Lexer;

{$codepage utf8}
{$mode objfpc}{$H+}
{$modeswitch advancedrecords}
{$modeswitch nestedprocvars}
{$WARN 4105 off : Implicit string type conversion with potential data loss from "$1" to "$2"}
{$WARN 4104 off : Implicit string type conversion from "$1" to "$2"}

interface

uses
  Classes, SysUtils, Character, LazUTF8, LazUnicode, Math,
  Topaz.SourceUtils, Topaz.ErrorCodes, Topaz.Parser.Common, Topaz.NativesAPI,
  Topaz.FastContainers;

type

  { ETopazLexerError }

  ETopazLexerError = class(ETopazSyntaxError);

  TTopazSourceDefineItemValueKind = (vkUndefined, vkNone, vkInteger, vkDouble, vkString, vkBoolean);

  { TTopazSourceDefineItemValue }

  TTopazSourceDefineItemValue = packed record
  public
    DataString: UnicodeString;
  public
    class function Create: TTopazSourceDefineItemValue; static;
    class function Create(AValue: Int64): TTopazSourceDefineItemValue; static;
    class function Create(AValue: Double): TTopazSourceDefineItemValue; static;
    class function Create(AValue: UnicodeString): TTopazSourceDefineItemValue; static;
    class function Create(AValue: Boolean): TTopazSourceDefineItemValue; static;

    function AsInteger: Int64;
    function AsDouble: Double;
    function AsBoolean: Boolean;
    function AsString: UnicodeString;
    function AsTopazSource: TTopazSourceString;

    class operator +(a: TTopazSourceDefineItemValue): TTopazSourceDefineItemValue;
    class operator -(a: TTopazSourceDefineItemValue): TTopazSourceDefineItemValue;
    class operator =(a, b: TTopazSourceDefineItemValue): TTopazSourceDefineItemValue;
    class operator <(a, b: TTopazSourceDefineItemValue): TTopazSourceDefineItemValue;
    class operator >(a, b: TTopazSourceDefineItemValue): TTopazSourceDefineItemValue;
    class operator <=(a, b: TTopazSourceDefineItemValue): TTopazSourceDefineItemValue;
    class operator >=(a, b: TTopazSourceDefineItemValue): TTopazSourceDefineItemValue;
    class operator +(a, b: TTopazSourceDefineItemValue): TTopazSourceDefineItemValue;
    class operator -(a, b: TTopazSourceDefineItemValue): TTopazSourceDefineItemValue;
    class operator *(a, b: TTopazSourceDefineItemValue): TTopazSourceDefineItemValue;
    class operator /(a, b: TTopazSourceDefineItemValue): TTopazSourceDefineItemValue;
    class operator div(a, b: TTopazSourceDefineItemValue): TTopazSourceDefineItemValue;
    class operator **(a, b: TTopazSourceDefineItemValue): TTopazSourceDefineItemValue;
    class operator shl(a, b: TTopazSourceDefineItemValue): TTopazSourceDefineItemValue;
    class operator shr(a, b: TTopazSourceDefineItemValue): TTopazSourceDefineItemValue;
    class operator not(a: TTopazSourceDefineItemValue): TTopazSourceDefineItemValue;
    class operator and(a, b: TTopazSourceDefineItemValue): TTopazSourceDefineItemValue;
    class operator or(a, b: TTopazSourceDefineItemValue): TTopazSourceDefineItemValue;
    class operator xor(a, b: TTopazSourceDefineItemValue): TTopazSourceDefineItemValue;
  public
    case Kind: TTopazSourceDefineItemValueKind of
      vkInteger: (DataInteger: Int64);
      vkDouble: (DataDouble: Double);
      vkBoolean: (DataBoolean: Boolean);
      vkNone, vkUndefined, vkString: ();
  end;

const
  UndefinedSourceDefineValue: TTopazSourceDefineItemValue = (DataString: ''; Kind: vkUndefined; DataInteger: 0; DataDouble: 0;  DataBoolean: False);

type

  TTopazSourceDefineNode = class;
  TTopazSourceDefineNodeList = class;
  TTopazSourceLexerData = class;
  TTopazSourceDefineList = class;

  { TTopazSourceDefineItem }

  TTopazSourceDefineItem = packed class
  private
    FBody: TTopazSourceDefineNode;
    FName: TTopazSourceString;
    FParams: TTopazSourceStringArray;
    FValue: TTopazSourceDefineItemValue;

    procedure SetName(AValue: TTopazSourceString);
  protected
    function CustomInvoke(AParams: TTopazSourceDefineNodeList;
      AData: TTopazSourceLexerData; out AResult: TTopazSourceDefineItemValue): Boolean; virtual;
  public
    constructor Create(AName: TTopazSourceString; AValue: TTopazSourceDefineItemValue);
    destructor Destroy; override;

    function Invoke(AParams: TTopazSourceDefineNodeList; AData: TTopazSourceLexerData): TTopazSourceDefineItemValue;

    property Name: TTopazSourceString read FName write SetName;
    property Value: TTopazSourceDefineItemValue read FValue write FValue;
    property Params: TTopazSourceStringArray read FParams write FParams;
    property Body: TTopazSourceDefineNode read FBody write FBody;
  end;

  { TTopazSourceDefineItemNativeFunctionDEF }

  TTopazSourceDefineItemNativeFunctionDEF = class(TTopazSourceDefineItem)
  protected
    function CustomInvoke(AParams: TTopazSourceDefineNodeList;
      AData: TTopazSourceLexerData; out AResult: TTopazSourceDefineItemValue
      ): Boolean; override;
  public
    constructor Create;
  end;

  { TTopazSourceDefineItemNativeFunctionNDEF }

  TTopazSourceDefineItemNativeFunctionNDEF = class(TTopazSourceDefineItem)
  protected
    function CustomInvoke(AParams: TTopazSourceDefineNodeList;
      AData: TTopazSourceLexerData; out AResult: TTopazSourceDefineItemValue
      ): Boolean; override;
  public
    constructor Create;
  end;

  TTopazSourceDefineList = class(specialize TTopazClassHashMap<TTopazSourceString, TTopazSourceDefineItem, TTopazHashMapStringFunction>);

  TTopazSourceDefineNodeKind = (nkLiteral, nkSymbol, nkUnary, nkBinary, nkFunction);

  { TTopazSourceDefineNode }

  TTopazSourceDefineNode = class
  protected
    FKind: TTopazSourceDefineNodeKind;
  public
    constructor Create(const AKind: TTopazSourceDefineNodeKind);

    property Kind: TTopazSourceDefineNodeKind read FKind;
  end;

  TTopazSourceDefineNodeList = class(specialize TTopazObjectList<TTopazSourceDefineNode>);
  TTopazSourceDefineNodeArray = specialize TTopazArrayWrapper<TTopazSourceDefineNode>;

  { TTopazSourceDefineNodeLiteral }

  TTopazSourceDefineNodeLiteral = packed class(TTopazSourceDefineNode)
  private
    FValue: TTopazSourceDefineItemValue;
  public
    constructor Create(const AValue: TTopazSourceDefineItemValue); reintroduce;

    property Value: TTopazSourceDefineItemValue read FValue write FValue;
  end;

  { TTopazSourceDefineNodeSymbol }

  TTopazSourceDefineNodeSymbol = packed class(TTopazSourceDefineNode)
  private
    FName: TTopazSourceString;

    procedure SetName(AValue: TTopazSourceString);
  public
    constructor Create(const AName: TTopazSourceString); reintroduce;

    property Name: TTopazSourceString read FName write SetName;
  end;

  TTopazSourceDefineNodeOperator = TTopazSourceTokenKind;

  { TTopazSourceDefineNodeUnary }

  TTopazSourceDefineNodeUnary = packed class(TTopazSourceDefineNode)
  private
    FFirstOperand: TTopazSourceDefineNode;
    FOperatorType: TTopazSourceDefineNodeOperator;
  public
    constructor Create(const AOperator: TTopazSourceDefineNodeOperator;
      ANode: TTopazSourceDefineNode); reintroduce;
    destructor Destroy; override;

    property OperatorType: TTopazSourceDefineNodeOperator read FOperatorType write FOperatorType;
    property FirstOperand: TTopazSourceDefineNode read FFirstOperand write FFirstOperand;
  end;

  { TTopazSourceDefineNodeBinary }

  TTopazSourceDefineNodeBinary = packed class(TTopazSourceDefineNodeUnary)
  private
    FSecondOperand: TTopazSourceDefineNode;
  public
    constructor Create(const AOperator: TTopazSourceDefineNodeOperator;
      ANode1, ANode2: TTopazSourceDefineNode); reintroduce;
    destructor Destroy; override;

    property SecondOperand: TTopazSourceDefineNode read FSecondOperand write FSecondOperand;
  end;

  { TTopazSourceDefineNodeFunction }

  TTopazSourceDefineNodeFunction = packed class(TTopazSourceDefineNodeSymbol)
  private
    FParams: TTopazSourceDefineNodeList;
  public
    constructor Create(const AName: TTopazSourceString; AParams: TTopazSourceDefineNodeArray); reintroduce;
    destructor Destroy; override;

    property Params: TTopazSourceDefineNodeList read FParams;
  end;

  TTopazSourceLexerDataMsgProc = procedure(AKind: TTopazHintDirectiveKind; AMessage: TTopazSourceString) of object;

  { TTopazSourceLexerData }

  TTopazSourceLexerData = class
  private
    FCallCount: SizeInt;
    FDefines: TTopazSourceDefineList;
    FOnMessage: TTopazSourceLexerDataMsgProc;
  public
    constructor Create(const AMessage: TTopazSourceLexerDataMsgProc);
    destructor Destroy; override;

    procedure SendMessage(AKind: TTopazHintDirectiveKind; AMessage: TTopazSourceString);

    function Parse(ACode: TTopazSourceString): TTopazSourceDefineNode;
    function Evaluate(AExpression: TTopazSourceString; AParamDefines: TTopazSourceDefineList = nil): TTopazSourceDefineItemValue; overload;
    function Evaluate(ANode: TTopazSourceDefineNode; AParamDefines: TTopazSourceDefineList = nil): TTopazSourceDefineItemValue; overload;

    procedure ResetDefines;
    procedure AddDefine(AName: TTopazSourceString; AValue: TTopazSourceDefineItemValue); inline;
    procedure Undefine(AName: TTopazSourceString);
    function SetDefine(AName: TTopazSourceString; AValue: TTopazSourceDefineItem): Boolean; inline;
    function GetDefine(AName: TTopazSourceString): TTopazSourceDefineItem;

    property OnMessage: TTopazSourceLexerDataMsgProc read FOnMessage write FOnMessage;
    property Defines: TTopazSourceDefineList read FDefines;
  end;

  TTopazSourceLexer = class;

  { TTopazSourceLexerPositionRange }

  TTopazSourceLexerPositionRange = record
  public
    StartPos, BackPos: TTopazSourcePosition;
    LastIndex: SizeInt;
  public
    constructor Create(AStartPos, ABackPos: TTopazSourcePosition; ALastID: SizeInt);
  end;

  TTopazSourceLexerPositionRanges = array of TTopazSourceLexerPositionRange;
  TTopazSourceLexerAnalyzeUnusedCodeEvent = procedure (constref AToken: TTopazSourceToken) of object;

  { TTopazSourceLexer }

  TTopazSourceLexer = class(TInterfacedObject, specialize ITopazClonable<TTopazSourceLexer>)
  private
    FCode: TTopazSourceString;
    FData: TTopazSourceLexerData;
    FFileName: TTopazSourceString;
    FOnUnusedCodeAnalysis: TTopazSourceLexerAnalyzeUnusedCodeEvent;
    FPosition: TTopazSourcePosition;
    FCurrent: TTopazSourceChar;
    FTokens: TTopazSourceTokenList;
    FNextTokens: TTopazSourceTokenArray;
    FNextTokenPos: SizeInt;
    FExtraStopChars: TSysCharSet;
    FRanges: TTopazSourceLexerPositionRanges;
  public
    constructor Create(const AFileName, ACode: TTopazSourceString);
    constructor Create;
    destructor Destroy; override;

    procedure Load(const AFileName, ACode: TTopazSourceString);
    function Clone: TTopazSourceLexer;
    procedure Assign(const ALexer: TTopazSourceLexer);

    procedure Next;

    procedure SkipSingleComment;
    procedure SkipMultiComment;
    procedure SkipWhitespaces;

    procedure ConsumeString;
    procedure ConsumeEnhancedString;
    procedure ConsumeIdentifier(const AKeywords: Boolean = true;
      const ExtraPrefix: TTopazSourceString = '');
    procedure ConsumeNumberOrChar(const AIsChar: Boolean = false);
    procedure ConsumePreprocessor;

    function Tokenize(ALimit: Int64 = 0): TTopazSourceTokenArray;
    function NextTokens: TTopazSourceTokenArray;

    function NextToken: TTopazSourceToken;
    function PeekToken: TTopazSourceToken;
    function TokensAvailable: Boolean; inline;

    property Current: TTopazSourceChar read FCurrent;
    property Data: TTopazSourceLexerData read FData write FData;
    property OnUnusedCodeAnalysis: TTopazSourceLexerAnalyzeUnusedCodeEvent read FOnUnusedCodeAnalysis write FOnUnusedCodeAnalysis;
  end;

  function TokensToString(const ATokens: TTopazSourceTokenArray): TTopazSourceString;

const
  TOPAZSOURCELEXER_MAX_CALL_DEPTH = High(UInt16);

  TOPAZSOURCELEXER_KEYWORDS_TOKENS_SET: set of TTopazSourceTokenKind = [
    stkBegin, stkEnd, stkDivI, stkMod, stkType, stkShl, stkShr, stkNot, stkIn, stkIs, stkAs,
    stkAnd, stkOr, stkOf, stkXor, stkIf, stkThen, stkFor, stkWhile, stkRepeat, stkUntil,
    stkDo, stkBreak, stkContinue, stkCase, stkArray, stkMap, stkNil, stkTrue,
    stkFalse, stkVar, stkVarArgs, stkConst, stkFeature, stkComponent,
    stkSelf, stkVia, stkResult, stkExit, stkFunction, stkMethod, stkOperator,
    stkConstructor, stkDestructor, stkProperty, stkGet, stkSet, stkPrivate, stkPublic, stkUse,
    stkPlatform, stkUnimplemented, stkDeprecated, stkExperimental, stkMessage,
    stkExternal, stkRaise, stkTry, stkExcept, stkFinally, stkStatic, stkAsync,
    stkInline, stkAbstract, stkElse, stkAsm, stkAttribute, stkYield, stkGenerator,
    stkRecord, stkUnion, stkModule, stkRef, stkMapArgs, stkPackage, stkTask
  ];

  TOPAZSOURCELEXER_KEYWORDS_TOKENS: array of TTopazSourceTokenKind = (
    stkBegin, stkEnd, stkDivI, stkMod, stkType, stkShl, stkShr, stkNot, stkIn, stkIs, stkAs,
    stkAnd, stkOr, stkOf, stkXor, stkIf, stkThen, stkFor, stkWhile, stkRepeat, stkUntil,
    stkDo, stkBreak, stkContinue, stkCase, stkArray, stkMap, stkNil, stkTrue,
    stkFalse, stkVar, stkVarArgs, stkConst, stkFeature, stkComponent,
    stkSelf, stkVia, stkResult, stkExit, stkFunction, stkMethod, stkOperator,
    stkConstructor, stkDestructor, stkProperty, stkGet, stkSet, stkPrivate, stkPublic, stkUse,
    stkPlatform, stkUnimplemented, stkDeprecated, stkExperimental, stkMessage,
    stkExternal, stkRaise, stkTry, stkExcept, stkFinally, stkStatic, stkAsync,
    stkInline, stkAbstract, stkElse, stkAsm, stkAttribute, stkYield, stkGenerator,
    stkRecord, stkUnion, stkModule, stkRef, stkMapArgs, stkPackage, stkTask,
    stkSynchronized
  );

  TOPAZSOURCELEXER_KEYWORDS: array of TTopazSourceString = (
    'BEGIN', 'END', 'DIV', 'MOD', 'TYPE', 'SHL', 'SHR', 'NOT', 'IN', 'IS', 'AS',
    'AND', 'OR', 'OF', 'XOR', 'IF', 'THEN', 'FOR', 'WHILE', 'REPEAT', 'UNTIL',
    'DO', 'BREAK', 'CONTINUE', 'CASE', 'ARRAY', 'MAP', 'NIL', 'TRUE',
    'FALSE', 'VAR', 'VARARGS', 'CONST', 'FEATURE', 'COMPONENT',
    'SELF', 'VIA', 'RESULT', 'EXIT', 'FUNCTION', 'METHOD', 'OPERATOR',
    'CONSTRUCTOR', 'DESTRUCTOR', 'PROPERTY', 'GET', 'SET', 'PRIVATE', 'PUBLIC', 'USE',
    'PLATFORM', 'UNIMPLEMENTED', 'DEPRECATED', 'EXPERIMENTAL', 'MESSAGE',
    'EXTERNAL', 'RAISE', 'TRY', 'EXCEPT', 'FINALLY', 'STATIC', 'ASYNC',
    'INLINE', 'ABSTRACT', 'ELSE', 'ASM', 'ATTRIBUTE', 'YIELD', 'GENERATOR',
    'RECORD', 'UNION', 'MODULE', 'REF', 'MAPARGS', 'PACKAGE', 'TASK',
    'SYNCHRONIZED'
  );

implementation

function TokensToString(const ATokens: TTopazSourceTokenArray
  ): TTopazSourceString;
var
  i: SizeInt;
begin
  Result := '';

  for i := Low(ATokens) to High(ATokens) do
    Result += TTopazSourceString(ATokens[i].Kind) + ':"' + ATokens[i].Term + '" ' + LineEnding;

  Result := Trim(Result);
end;

type
  LexDataException = class(Exception)
  public
    constructor Create;
  end;

  constructor LexDataException.Create;
  begin
    inherited Create('Lexer Data Error');
  end;

{ TTopazSourceDefineItemValue }

class function TTopazSourceDefineItemValue.Create: TTopazSourceDefineItemValue;
begin
  Result := Default(TTopazSourceDefineItemValue);
  Result.Kind := vkNone;
end;

class function TTopazSourceDefineItemValue.Create(AValue: Int64
  ): TTopazSourceDefineItemValue;
begin
  Result := Default(TTopazSourceDefineItemValue);
  Result.Kind := vkInteger;
  Result.DataInteger := AValue;
end;

class function TTopazSourceDefineItemValue.Create(AValue: Double
  ): TTopazSourceDefineItemValue;
begin
  Result := Default(TTopazSourceDefineItemValue);
  Result.Kind := vkDouble;
  Result.DataDouble := AValue;
end;

class function TTopazSourceDefineItemValue.Create(AValue: UnicodeString
  ): TTopazSourceDefineItemValue;
begin
  Result := Default(TTopazSourceDefineItemValue);
  Result.Kind := vkString;
  Result.DataString := AValue;
end;

class function TTopazSourceDefineItemValue.Create(AValue: Boolean
  ): TTopazSourceDefineItemValue;
begin
  Result := Default(TTopazSourceDefineItemValue);
  Result.Kind := vkBoolean;
  Result.DataBoolean := AValue;
end;

function TTopazSourceDefineItemValue.AsInteger: Int64;
begin
  case Kind of
    vkInteger:
      Result := DataInteger;
    vkDouble:
      Result := Trunc(DataDouble);
    vkBoolean:
      Result := IfThen(DataBoolean, 1, 0);
    vkString:
      if not TryStrToInt64(DataString{%H-}, Result) then
        Result := 0;
    else Result := 0;
  end;
end;

function TTopazSourceDefineItemValue.AsDouble: Double;
begin
  case Kind of
    vkInteger:
      Result := DataInteger;
    vkDouble:
      Result := DataDouble;
    vkBoolean:
      Result := IfThen(DataBoolean, 1, 0);
    vkString:
      if not TryStrToFloat(DataString{%H-}, Result, TopazConvertFormatSettings) then
        Result := 0;
    else Result := 0;
  end;
end;

function TTopazSourceDefineItemValue.AsBoolean: Boolean;
begin
  case Kind of
    vkInteger:
      Result := DataInteger <> 0;
    vkDouble:
      Result := DataDouble <> 0;
    vkBoolean:
      Result := DataBoolean;
    vkString:
      Result := Length(DataString) <> 0;
    vkNone:
      Result := true;
    else Result := false;
  end;
end;

function TTopazSourceDefineItemValue.AsString: UnicodeString;
begin
  case Kind of
    vkInteger:
      Result := {%H-}IntToStr(DataInteger);
    vkDouble:
      Result := {%H-}FloatToStr(DataDouble, TopazConvertFormatSettings);
    vkBoolean:
      Result := IfThen(DataBoolean, 'TRUE', 'FALSE');
    vkString:
      Result := DataString;
    else Result := '';
  end;
end;

function TTopazSourceDefineItemValue.AsTopazSource: TTopazSourceString;
begin
  Result := AsString;

  if Kind = vkString then
    Result := #39 + Result + #39;
end;

class operator TTopazSourceDefineItemValue.+(a: TTopazSourceDefineItemValue
  ): TTopazSourceDefineItemValue;
begin
  case a.Kind of
    vkInteger:
      Result := TTopazSourceDefineItemValue.Create(a.DataInteger);
    vkDouble:
      Result := TTopazSourceDefineItemValue.Create(a.DataDouble);
    vkBoolean:
      Result := TTopazSourceDefineItemValue.Create(a.DataBoolean);
    else Result := UndefinedSourceDefineValue;
  end;
end;

class operator TTopazSourceDefineItemValue.-(a: TTopazSourceDefineItemValue
  ): TTopazSourceDefineItemValue;
begin
  case a.Kind of
    vkInteger:
      Result := TTopazSourceDefineItemValue.Create(- a.DataInteger);
    vkDouble:
      Result := TTopazSourceDefineItemValue.Create(- a.DataDouble);
    vkBoolean:
      Result := TTopazSourceDefineItemValue.Create(not a.DataBoolean);
    else Result := UndefinedSourceDefineValue;
  end;
end;

class operator TTopazSourceDefineItemValue.=(a, b: TTopazSourceDefineItemValue
  ): TTopazSourceDefineItemValue;
begin
  case a.Kind of
    vkInteger:
      Result := TTopazSourceDefineItemValue.Create(a.DataInteger = b.AsInteger);
    vkDouble:
      Result := TTopazSourceDefineItemValue.Create(a.DataDouble = b.AsDouble);
    vkBoolean:
      Result := TTopazSourceDefineItemValue.Create(a.DataBoolean = b.AsBoolean);
    vkString:
      Result := TTopazSourceDefineItemValue.Create(a.DataString = b.AsString);
    else Result := UndefinedSourceDefineValue;
  end;
end;

class operator TTopazSourceDefineItemValue.<(a, b: TTopazSourceDefineItemValue
  ): TTopazSourceDefineItemValue;
begin
  case a.Kind of
    vkInteger:
      Result := TTopazSourceDefineItemValue.Create(a.DataInteger < b.AsInteger);
    vkDouble:
      Result := TTopazSourceDefineItemValue.Create(a.DataDouble < b.AsDouble);
    vkBoolean:
      Result := TTopazSourceDefineItemValue.Create(a.DataBoolean < b.AsBoolean);
    vkString:
      Result := TTopazSourceDefineItemValue.Create(a.DataString < b.AsString);
    else Result := UndefinedSourceDefineValue;
  end;
end;

class operator TTopazSourceDefineItemValue.>(a, b: TTopazSourceDefineItemValue
  ): TTopazSourceDefineItemValue;
begin
  case a.Kind of
    vkInteger:
      Result := TTopazSourceDefineItemValue.Create(a.DataInteger > b.AsInteger);
    vkDouble:
      Result := TTopazSourceDefineItemValue.Create(a.DataDouble > b.AsDouble);
    vkBoolean:
      Result := TTopazSourceDefineItemValue.Create(a.DataBoolean > b.AsBoolean);
    vkString:
      Result := TTopazSourceDefineItemValue.Create(a.DataString > b.AsString);
    else Result := UndefinedSourceDefineValue;
  end;
end;

class operator TTopazSourceDefineItemValue.<=(a, b: TTopazSourceDefineItemValue
  ): TTopazSourceDefineItemValue;
begin
  Result := (a < b) or (a = b);
end;

class operator TTopazSourceDefineItemValue.>=(a, b: TTopazSourceDefineItemValue
  ): TTopazSourceDefineItemValue;
begin
  Result := (a > b) or (a = b);
end;

class operator TTopazSourceDefineItemValue.+(a, b: TTopazSourceDefineItemValue
  ): TTopazSourceDefineItemValue;
begin
  case a.Kind of
    vkInteger:
      Result := TTopazSourceDefineItemValue.Create(a.DataInteger + b.AsInteger);
    vkDouble:
      Result := TTopazSourceDefineItemValue.Create(a.DataDouble + b.AsDouble);
    vkBoolean:
      Result := TTopazSourceDefineItemValue.Create(a.DataBoolean or b.AsBoolean);
    vkString:
      Result := TTopazSourceDefineItemValue.Create(a.DataString + b.AsString);
    else Result := UndefinedSourceDefineValue;
  end;
end;

class operator TTopazSourceDefineItemValue.-(a, b: TTopazSourceDefineItemValue
  ): TTopazSourceDefineItemValue;
begin
  case a.Kind of
    vkInteger:
      Result := TTopazSourceDefineItemValue.Create(a.DataInteger - b.AsInteger);
    vkDouble:
      Result := TTopazSourceDefineItemValue.Create(a.DataDouble - b.AsDouble);
    vkBoolean:
      Result := TTopazSourceDefineItemValue.Create(Ord(a.DataBoolean) - Ord(b.AsBoolean));
    else Result := UndefinedSourceDefineValue;
  end;
end;

class operator TTopazSourceDefineItemValue.*(a, b: TTopazSourceDefineItemValue
  ): TTopazSourceDefineItemValue;
begin
  case a.Kind of
    vkInteger:
      Result := TTopazSourceDefineItemValue.Create(a.DataInteger * b.AsInteger);
    vkDouble:
      Result := TTopazSourceDefineItemValue.Create(a.DataDouble * b.AsDouble);
    vkBoolean:
      Result := TTopazSourceDefineItemValue.Create(Ord(a.DataBoolean) * Ord(b.AsBoolean));
    else Result := UndefinedSourceDefineValue;
  end;
end;

class operator TTopazSourceDefineItemValue./(a, b: TTopazSourceDefineItemValue
  ): TTopazSourceDefineItemValue;
begin
  case a.Kind of
    vkInteger:
      Result := TTopazSourceDefineItemValue.Create(a.DataInteger / b.AsInteger);
    vkDouble:
      Result := TTopazSourceDefineItemValue.Create(a.DataDouble / b.AsDouble);
    vkBoolean:
      Result := TTopazSourceDefineItemValue.Create(Ord(a.DataBoolean) / Ord(b.AsBoolean));
    else Result := UndefinedSourceDefineValue;
  end;
end;

class operator TTopazSourceDefineItemValue.div(a, b: TTopazSourceDefineItemValue
  ): TTopazSourceDefineItemValue;
begin
  case a.Kind of
    vkInteger:
      Result := TTopazSourceDefineItemValue.Create(a.DataInteger div b.AsInteger);
    vkDouble:
      Result := TTopazSourceDefineItemValue.Create(a.DataDouble / b.AsDouble);
    vkBoolean:
      Result := TTopazSourceDefineItemValue.Create(Ord(a.DataBoolean) / Ord(b.AsBoolean));
    else Result := UndefinedSourceDefineValue;
  end;
end;

class operator TTopazSourceDefineItemValue.**(a, b: TTopazSourceDefineItemValue
  ): TTopazSourceDefineItemValue;
begin
  case a.Kind of
    vkInteger:
      Result := TTopazSourceDefineItemValue.Create(a.DataInteger ** b.AsInteger);
    vkDouble:
      Result := TTopazSourceDefineItemValue.Create(a.DataDouble ** b.AsDouble);
    else Result := UndefinedSourceDefineValue;
  end;
end;

class operator TTopazSourceDefineItemValue.shl(a, b: TTopazSourceDefineItemValue
  ): TTopazSourceDefineItemValue;
begin
  case a.Kind of
    vkInteger:
      Result := TTopazSourceDefineItemValue.Create(a.DataInteger shl b.AsInteger);
    vkDouble:
      Result := TTopazSourceDefineItemValue.Create(a.DataDouble shl b.AsDouble);
    else Result := UndefinedSourceDefineValue;
  end;
end;

class operator TTopazSourceDefineItemValue.shr(a, b: TTopazSourceDefineItemValue
  ): TTopazSourceDefineItemValue;
begin
  case a.Kind of
    vkInteger:
      Result := TTopazSourceDefineItemValue.Create(a.DataInteger shr b.AsInteger);
    vkDouble:
      Result := TTopazSourceDefineItemValue.Create(a.DataDouble shr b.AsDouble);
    else Result := UndefinedSourceDefineValue;
  end;
end;

class operator TTopazSourceDefineItemValue.not(a: TTopazSourceDefineItemValue
  ): TTopazSourceDefineItemValue;
begin
  case a.Kind of
    vkInteger:
      Result := TTopazSourceDefineItemValue.Create(not a.DataInteger);
    vkDouble:
      Result := TTopazSourceDefineItemValue.Create(not a.DataDouble);
    vkBoolean:
      Result := TTopazSourceDefineItemValue.Create(not a.DataBoolean);
    else Result := UndefinedSourceDefineValue;
  end;
end;

class operator TTopazSourceDefineItemValue.and(a, b: TTopazSourceDefineItemValue
  ): TTopazSourceDefineItemValue;
begin
  case a.Kind of
    vkInteger:
      Result := TTopazSourceDefineItemValue.Create(a.DataInteger and b.AsInteger);
    vkDouble:
      Result := TTopazSourceDefineItemValue.Create(a.DataDouble and b.AsDouble);
    vkBoolean:
      Result := TTopazSourceDefineItemValue.Create(a.DataBoolean and b.AsBoolean);
    else Result := UndefinedSourceDefineValue;
  end;
end;

class operator TTopazSourceDefineItemValue.or(a, b: TTopazSourceDefineItemValue
  ): TTopazSourceDefineItemValue;
begin
  case a.Kind of
    vkInteger:
      Result := TTopazSourceDefineItemValue.Create(a.DataInteger or b.AsInteger);
    vkDouble:
      Result := TTopazSourceDefineItemValue.Create(a.DataDouble or b.AsDouble);
    vkBoolean:
      Result := TTopazSourceDefineItemValue.Create(a.DataBoolean or b.AsBoolean);
    else Result := UndefinedSourceDefineValue;
  end;
end;

class operator TTopazSourceDefineItemValue.xor(a, b: TTopazSourceDefineItemValue
  ): TTopazSourceDefineItemValue;
begin
  case a.Kind of
    vkInteger:
      Result := TTopazSourceDefineItemValue.Create(a.DataInteger xor b.AsInteger);
    vkDouble:
      Result := TTopazSourceDefineItemValue.Create(a.DataDouble xor b.AsDouble);
    vkBoolean:
      Result := TTopazSourceDefineItemValue.Create(a.DataBoolean xor b.AsBoolean);
    else Result := UndefinedSourceDefineValue;
  end;
end;

{ TTopazSourceDefineItem }

procedure TTopazSourceDefineItem.SetName(AValue: TTopazSourceString);
begin
  FName := TopazUpperCase(AValue);
end;

function TTopazSourceDefineItem.CustomInvoke(
  AParams: TTopazSourceDefineNodeList; AData: TTopazSourceLexerData; out
  AResult: TTopazSourceDefineItemValue): Boolean;
begin
  Result := false;
end;

constructor TTopazSourceDefineItem.Create(AName: TTopazSourceString;
  AValue: TTopazSourceDefineItemValue);
begin
  inherited Create;

  SetName(AName);
  FValue := AValue;
  FParams := nil;
  FBody := nil;
end;

destructor TTopazSourceDefineItem.Destroy;
begin
  if Assigned(FBody) then
    FBody.Free;

  inherited Destroy;
end;

function TTopazSourceDefineItem.Invoke(AParams: TTopazSourceDefineNodeList;
  AData: TTopazSourceLexerData): TTopazSourceDefineItemValue;
var
  i: SizeInt;
  pdefs: TTopazSourceDefineList = nil;
begin
  Result := UndefinedSourceDefineValue;

  if not Assigned(AData) or not Assigned(AParams) or (AParams.Count <> Length(FParams))
    or CustomInvoke(AParams, AData, Result) or not Assigned(FBody) then
      exit;

  try
    if not AParams.Empty then begin
      pdefs := TTopazSourceDefineList.Create;

      for i := 0 to AParams.Count - 1 do
        pdefs[FParams[i]] := TTopazSourceDefineItem.Create(FParams[i], AData.Evaluate(AParams[i]));
    end;

    Result := AData.Evaluate(FBody, pdefs);
  finally
    if Assigned(pdefs) then
      FreeAndNil(pdefs);
  end;
end;

{ TTopazSourceDefineItemNativeFunctionDEF }

function TTopazSourceDefineItemNativeFunctionDEF.CustomInvoke(
  AParams: TTopazSourceDefineNodeList; AData: TTopazSourceLexerData; out
  AResult: TTopazSourceDefineItemValue): Boolean;
begin
  Result := false;
  AResult := TTopazSourceDefineItemValue.Create((AParams[0].Kind = nkSymbol) and Assigned(AData.GetDefine(TTopazSourceDefineNodeSymbol(AParams[0]).Name)));
end;

constructor TTopazSourceDefineItemNativeFunctionDEF.Create;
begin
  inherited Create('DEF', TTopazSourceDefineItemValue.Create);

  SetLength(FParams, 1);
  FParams[0] := 'X';
end;

{ TTopazSourceDefineItemNativeFunctionNDEF }

function TTopazSourceDefineItemNativeFunctionNDEF.CustomInvoke(
  AParams: TTopazSourceDefineNodeList; AData: TTopazSourceLexerData; out
  AResult: TTopazSourceDefineItemValue): Boolean;
begin
  Result := true;
  AResult := TTopazSourceDefineItemValue.Create((AParams[0].Kind <> nkSymbol) or not Assigned(AData.GetDefine(TTopazSourceDefineNodeSymbol(AParams[0]).Name)));
end;

constructor TTopazSourceDefineItemNativeFunctionNDEF.Create;
begin
  inherited Create('NDEF', TTopazSourceDefineItemValue.Create);

  SetLength(FParams, 1);
  FParams[0] := 'X';
end;

{ TTopazSourceDefineNode }

constructor TTopazSourceDefineNode.Create(
  const AKind: TTopazSourceDefineNodeKind);
begin
  inherited Create;

  FKind := AKind;
end;

{ TTopazSourceDefineNodeLiteral }

constructor TTopazSourceDefineNodeLiteral.Create(
  const AValue: TTopazSourceDefineItemValue);
begin
  inherited Create(nkLiteral);

  FValue := AValue;
end;

{ TTopazSourceDefineNodeSymbol }

procedure TTopazSourceDefineNodeSymbol.SetName(AValue: TTopazSourceString);
begin
  FName := TopazUpperCase(AValue);
end;

constructor TTopazSourceDefineNodeSymbol.Create(const AName: TTopazSourceString
  );
begin
  inherited Create(nkSymbol);

  SetName(AName);
end;

{ TTopazSourceDefineNodeUnary }

constructor TTopazSourceDefineNodeUnary.Create(
  const AOperator: TTopazSourceDefineNodeOperator; ANode: TTopazSourceDefineNode
  );
begin
  inherited Create(nkUnary);

  FOperatorType := AOperator;
  FFirstOperand := ANode;
end;

destructor TTopazSourceDefineNodeUnary.Destroy;
begin
  if Assigned(FFirstOperand) then
    FFirstOperand.Free;

  inherited Destroy;
end;

{ TTopazSourceDefineNodeBinary }

constructor TTopazSourceDefineNodeBinary.Create(
  const AOperator: TTopazSourceDefineNodeOperator; ANode1,
  ANode2: TTopazSourceDefineNode);
begin
  inherited Create(AOperator, ANode1);

  FKind := nkBinary;
  FSecondOperand := ANode2;
end;

destructor TTopazSourceDefineNodeBinary.Destroy;
begin
  if Assigned(FSecondOperand) then
    FSecondOperand.Free;

  inherited Destroy;
end;

{ TTopazSourceDefineNodeFunction }

constructor TTopazSourceDefineNodeFunction.Create(
  const AName: TTopazSourceString; AParams: TTopazSourceDefineNodeArray);
begin
  inherited Create(AName);

  FKind := nkFunction;
  FParams := TTopazSourceDefineNodeList.Create(AParams.Data);
end;

destructor TTopazSourceDefineNodeFunction.Destroy;
begin
  FParams.Free;

  inherited Destroy;
end;

{ TTopazSourceLexerData }

constructor TTopazSourceLexerData.Create(
  const AMessage: TTopazSourceLexerDataMsgProc);
begin
  inherited Create;

  FOnMessage := AMessage;
  FDefines := TTopazSourceDefineList.Create;
  FCallCount := 0;

  ResetDefines;
end;

destructor TTopazSourceLexerData.Destroy;
begin
  FDefines.Free;

  inherited Destroy;
end;

procedure TTopazSourceLexerData.SendMessage(AKind: TTopazHintDirectiveKind;
  AMessage: TTopazSourceString);
begin
  if Assigned(FOnMessage) then
    FOnMessage(AKind, AMessage);
end;

function TTopazSourceLexerData.Parse(ACode: TTopazSourceString
  ): TTopazSourceDefineNode;
var
  lex: TTopazSourceLexer;
  cur, prev: TTopazSourceToken;

type
  TLexBinaryOperation = function: TTopazSourceDefineNode is nested;

  procedure Next; inline;
  begin
    prev := cur;
    cur := lex.NextToken;
  end;

  function Match(AKinds: TTopazSourceTokenKinds; const AMove: Boolean = true): Boolean; inline;
  begin
    Result := false;

    if cur.Kind in AKinds then begin
      if AMove then Next;
      exit(true);
    end;
  end;

  function Check(const AKind: TTopazSourceTokenKind): Boolean; inline;
  begin
    Result := cur.Kind = AKind;
  end;

  function ParseBinary(AFirst, ASecond: TLexBinaryOperation;
    AKinds: TTopazSourceTokenKinds): TTopazSourceDefineNode;
  var
    op: TTopazSourceTokenKind;
  begin
    Result := nil;

    try
      Result := AFirst();

      while Match(AKinds) do begin
        op := prev.Kind;
        Result := TTopazSourceDefineNodeBinary.Create(op, Result, ASecond());
      end;
    except
      if Assigned(Result) then
        FreeAndNil(Result);

      raise;
    end;
  end;

  function ParseExpr: TTopazSourceDefineNode; forward;

  function ParseBasic: TTopazSourceDefineNode;
  var
    n: TTopazSourceDefineNode = nil;
  begin
    Result := nil;

    if Match([stkString]) then
      Result := TTopazSourceDefineNodeLiteral.Create(TTopazSourceDefineItemValue.Create(prev.Term))
    else if Match([stkChar]) then
      Result := TTopazSourceDefineNodeLiteral.Create(TTopazSourceDefineItemValue.Create(WideChar(StrToQWordDef(prev.Term{%H-}, 0))))
    else if Match([stkTrue, stkFalse]) then
      Result := TTopazSourceDefineNodeLiteral.Create(TTopazSourceDefineItemValue.Create(prev.Kind = stkTrue))
    else if Match([stkInteger]) then
      Result := TTopazSourceDefineNodeLiteral.Create(TTopazSourceDefineItemValue.Create(StrToQWordDef(prev.Term{%H-}, 0)))
    else if Match([stkFloat]) then
      Result := TTopazSourceDefineNodeLiteral.Create(TTopazSourceDefineItemValue.Create(Double(StrToFloat(prev.Term{%H-}, TopazConvertFormatSettings))))
    else if Match([stkIdentifier]) then
      Result := TTopazSourceDefineNodeSymbol.Create(prev.Term)
    else if Match([stkRoundLeft]) then begin
      n := ParseExpr();

      if not Match([stkRoundRight]) then begin
        if Assigned(n) then
          n.Free;

        raise LexDataException.Create;
      end;

      Result := n;
    end else raise LexDataException.Create;
  end;

  function ParseCall: TTopazSourceDefineNode;
  var
    params: TTopazSourceDefineNodeArray = (FData: nil);
    n: UnicodeString = '';
    i: SizeInt;
  begin
    Result := ParseBasic();

    if Assigned(Result) and (Result.Kind = nkSymbol) and Match([stkRoundLeft]) then begin
      n := TTopazSourceDefineNodeSymbol(Result).Name;
      Result.Free;
      Result := nil;

      try
        if not Match([stkRoundRight]) then
        repeat
          params.Add(ParseExpr());
        until not Match([stkComma]);

        if not Match([stkRoundRight]) then
          raise LexDataException.Create;
      except
        for i := 0 to params.Size-1 do
          if Assigned(params[i]) then
            params[i].Free;

        raise;
      end;

      Result := TTopazSourceDefineNodeFunction.Create(n, params);
    end;
  end;

  function ParseUnary: TTopazSourceDefineNode;
  var
    op: TTopazSourceTokenKind;
  begin
    if Match([stkNot, stkPlus, stkMinus]) then begin
      op := prev.Kind;
      Result := ParseUnary();
      Result := TTopazSourceDefineNodeUnary.Create(op, Result);
    end else Result := ParseCall();
  end;

  function ParsePower: TTopazSourceDefineNode;
  begin
    Result := ParseBinary(@ParseUnary, @ParseUnary, [stkPower]);
  end;

  function ParseMulti: TTopazSourceDefineNode;
  begin
    Result := ParseBinary(@ParsePower, @ParsePower, [stkAsterisk, stkAnd, stkDivI,
      stkDivR, stkMod, stkShl, stkShr]);
  end;

  function ParseComplex: TTopazSourceDefineNode;
  begin
    Result := ParseBinary(@ParseMulti, @ParseMulti, [stkPlus, stkMinus,
      stkOr, stkXor]);
  end;

  function ParseExpr: TTopazSourceDefineNode;
  begin
    Result := ParseBinary(@ParseComplex, @ParseComplex, [stkEqual, stkNotEqual,
      stkLess, stkLessEqual, stkGreater, stkGreaterEqual]);
  end;

begin
  Result := nil;

  try
    lex := TTopazSourceLexer.Create('', ACode);
    try
      lex.Data := self;
      cur := TTopazSourceToken.Create(stkEOF, 'EOF', TTopazSourcePosition.Empty, TTopazSourcePosition.Empty);
      Next;

      Result := ParseExpr();

      if not Check(stkEOF) then
        FreeAndNil(Result);
    finally
      lex.Free;
    end;
  except
    if Assigned(Result) then
      FreeAndNil(Result);
  end;
end;

function TTopazSourceLexerData.Evaluate(AExpression: TTopazSourceString;
  AParamDefines: TTopazSourceDefineList): TTopazSourceDefineItemValue;
var
  node: TTopazSourceDefineNode;
begin
  Result := UndefinedSourceDefineValue;

  node := Parse(AExpression);
  if Assigned(node) then
  try
    Result := Evaluate(node, AParamDefines);
  finally
    node.Free;
  end;
end;

function TTopazSourceLexerData.Evaluate(ANode: TTopazSourceDefineNode;
  AParamDefines: TTopazSourceDefineList): TTopazSourceDefineItemValue;

  function Analyze(ANode: TTopazSourceDefineNode): TTopazSourceDefineItemValue;
  var
    item: TTopazSourceDefineItem;
  begin
    Result := UndefinedSourceDefineValue;

    if Assigned(ANode) then
    case ANode.Kind of
      nkLiteral:
        Result := TTopazSourceDefineNodeLiteral(ANode).Value;
      nkSymbol: begin
        Result := UndefinedSourceDefineValue;

        if not Assigned(AParamDefines) or not AParamDefines.FindOnly(TTopazSourceDefineNodeSymbol(ANode).Name, item) then
          item := GetDefine(TTopazSourceDefineNodeSymbol(ANode).Name);

        if Assigned(item) then
          Result := item.Value
        else
          SendMessage(hdWarning, UnicodeFormat(TopazSyntaxErrorNames[secIdentifierNotFound], [TTopazSourceDefineNodeSymbol(ANode).Name]));
      end;
      nkUnary:
        case TTopazSourceDefineNodeUnary(ANode).OperatorType of
          stkNot:
            Result := not Analyze(TTopazSourceDefineNodeUnary(ANode).FirstOperand);
          stkPlus:
            Result := + Analyze(TTopazSourceDefineNodeUnary(ANode).FirstOperand);
          stkMinus:
            Result := - Analyze(TTopazSourceDefineNodeUnary(ANode).FirstOperand);
        end;
      nkBinary:
        case TTopazSourceDefineNodeBinary(ANode).OperatorType of
          stkPlus:
            Result := Analyze(TTopazSourceDefineNodeBinary(ANode).FirstOperand) + Analyze(TTopazSourceDefineNodeBinary(ANode).SecondOperand);
          stkMinus:
            Result := Analyze(TTopazSourceDefineNodeBinary(ANode).FirstOperand) - Analyze(TTopazSourceDefineNodeBinary(ANode).SecondOperand);
          stkAsterisk:
            Result := Analyze(TTopazSourceDefineNodeBinary(ANode).FirstOperand) * Analyze(TTopazSourceDefineNodeBinary(ANode).SecondOperand);
          stkPower:
            Result := Analyze(TTopazSourceDefineNodeBinary(ANode).FirstOperand) ** Analyze(TTopazSourceDefineNodeBinary(ANode).SecondOperand);
          stkDivR:
            Result := Analyze(TTopazSourceDefineNodeBinary(ANode).FirstOperand) / Analyze(TTopazSourceDefineNodeBinary(ANode).SecondOperand);
          stkDivI:
            Result := Analyze(TTopazSourceDefineNodeBinary(ANode).FirstOperand) div Analyze(TTopazSourceDefineNodeBinary(ANode).SecondOperand);
          stkShr:
            Result := Analyze(TTopazSourceDefineNodeBinary(ANode).FirstOperand) shr Analyze(TTopazSourceDefineNodeBinary(ANode).SecondOperand);
          stkShl:
            Result := Analyze(TTopazSourceDefineNodeBinary(ANode).FirstOperand) shl Analyze(TTopazSourceDefineNodeBinary(ANode).SecondOperand);
          stkAnd:
            Result := Analyze(TTopazSourceDefineNodeBinary(ANode).FirstOperand) and Analyze(TTopazSourceDefineNodeBinary(ANode).SecondOperand);
          stkOr:
            Result := Analyze(TTopazSourceDefineNodeBinary(ANode).FirstOperand) or Analyze(TTopazSourceDefineNodeBinary(ANode).SecondOperand);
          stkXor:
            Result := Analyze(TTopazSourceDefineNodeBinary(ANode).FirstOperand) xor Analyze(TTopazSourceDefineNodeBinary(ANode).SecondOperand);
          stkEqual:
            Result := Analyze(TTopazSourceDefineNodeBinary(ANode).FirstOperand) = Analyze(TTopazSourceDefineNodeBinary(ANode).SecondOperand);
          stkNotEqual:
            Result := Analyze(TTopazSourceDefineNodeBinary(ANode).FirstOperand) <> Analyze(TTopazSourceDefineNodeBinary(ANode).SecondOperand);
          stkLess:
            Result := Analyze(TTopazSourceDefineNodeBinary(ANode).FirstOperand) < Analyze(TTopazSourceDefineNodeBinary(ANode).SecondOperand);
          stkLessEqual:
            Result := Analyze(TTopazSourceDefineNodeBinary(ANode).FirstOperand) <= Analyze(TTopazSourceDefineNodeBinary(ANode).SecondOperand);
          stkGreater:
            Result := Analyze(TTopazSourceDefineNodeBinary(ANode).FirstOperand) > Analyze(TTopazSourceDefineNodeBinary(ANode).SecondOperand);
          stkGreaterEqual:
            Result := Analyze(TTopazSourceDefineNodeBinary(ANode).FirstOperand) >= Analyze(TTopazSourceDefineNodeBinary(ANode).SecondOperand);
        end;
      nkFunction: begin
        Result := UndefinedSourceDefineValue;
        item := GetDefine(TTopazSourceDefineNodeFunction(ANode).Name);

        if Assigned(item) and (FCallCount < TOPAZSOURCELEXER_MAX_CALL_DEPTH) then begin
          InterlockedIncrement64(FCallCount);
          try
            Result := item.Invoke(TTopazSourceDefineNodeFunction(ANode).Params, self);
          finally
            InterlockedDecrement64(FCallCount);
          end;
        end;
      end;
    end;
  end;

begin
  Result := Analyze(ANode);
end;

procedure TTopazSourceLexerData.ResetDefines;
begin
  FDefines.Clear;

  AddDefine('TRUE', TTopazSourceDefineItemValue.Create(True));
  AddDefine('FALSE', TTopazSourceDefineItemValue.Create(False));

  {$IF defined(WINDOWS)}
  AddDefine('WINDOWS', TTopazSourceDefineItemValue.Create);
  {$ELSEIF defined(LCLcarbon) or defined(DARWIN)}
  AddDefine('MACOS', TTopazSourceDefineItemValue.Create);
  {$ELSEIF defined(LINUX)}
  AddDefine('LINUX', TTopazSourceDefineItemValue.Create);
  {$ELSEIF defined(UNIX)}
  AddDefine('UNIX', TTopazSourceDefineItemValue.Create);
  {$ENDIF}

  {$IF defined(CPU64)}
  AddDefine('CPU64', TTopazSourceDefineItemValue.Create);
  {$ELSEIF defined(CPU32)}
  AddDefine('CPU32', TTopazSourceDefineItemValue.Create);
  {$ELSEIF defined(CPU16)}
  AddDefine('CPU16', TTopazSourceDefineItemValue.Create);
  {$ENDIF}

  AddDefine('TARGET_CPU', TTopazSourceDefineItemValue.Create({$include %FPCTargetCPU%}));
  AddDefine('TOPAZ_NATIVE', TTopazSourceDefineItemValue.Create(IsNativeTopazSupported));
  AddDefine('TOPAZ_VERSION', TTopazSourceDefineItemValue.Create(TOPAZ_FULL_VERSION));

  FDefines['DEF'] := TTopazSourceDefineItemNativeFunctionDEF.Create;
  FDefines['NDEF'] := TTopazSourceDefineItemNativeFunctionNDEF.Create;
end;

procedure TTopazSourceLexerData.AddDefine(AName: TTopazSourceString;
  AValue: TTopazSourceDefineItemValue);
var
  item: TTopazSourceDefineItem;
begin
  item := TTopazSourceDefineItem.Create(AName, AValue);

  if not SetDefine(AName, item) then
    FreeAndNil(item);
end;

procedure TTopazSourceLexerData.Undefine(AName: TTopazSourceString);
begin
  FDefines.Remove(AName);
end;

function TTopazSourceLexerData.SetDefine(AName: TTopazSourceString; AValue:
  TTopazSourceDefineItem): Boolean;
var
  n: TTopazSourceString;
begin
  Result := False;

  if not Assigned(AValue) or (AName = '') then
    exit;

  n := TopazUpperCase(AName);

  if FDefines.FindOnly(n) then
    SendMessage(hdWarning, UnicodeFormat(TopazSyntaxErrorNames[secDuplicateIdentifier], [AName]))
  else begin
    FDefines[n] := AValue;
    Result := True;
  end;
end;

function TTopazSourceLexerData.GetDefine(AName: TTopazSourceString
  ): TTopazSourceDefineItem;
begin
  if not FDefines.FindOnly(TopazUpperCase(AName), Result) then
    SendMessage(hdWarning, UnicodeFormat(TopazSyntaxErrorNames[secIdentifierNotFound], [AName]));
end;

{ TTopazSourceLexerPositionRange }

constructor TTopazSourceLexerPositionRange.Create(AStartPos, ABackPos:
  TTopazSourcePosition; ALastID: SizeInt);
begin
  StartPos := AStartPos;
  BackPos := ABackPos;
  LastIndex := ALastID;
end;

{ TTopazSourceLexer }

constructor TTopazSourceLexer.Create(const AFileName, ACode: TTopazSourceString
  );
begin
  inherited Create;

  FTokens := TTopazSourceTokenList.Create();
  FData := nil;

  Load(AFileName, ACode);
end;

constructor TTopazSourceLexer.Create;
begin
  inherited Create;

  FTokens := TTopazSourceTokenList.Create();

  FExtraStopChars := [];
  FFileName := '';
  FCode := '';
  FCurrent := #0;
  FPosition := TTopazSourcePosition.Create('', '');
  SetLength(FNextTokens, 0);
  FNextTokenPos := 0;
  FData := nil;
end;

destructor TTopazSourceLexer.Destroy;
begin
  FTokens.Free;

  inherited Destroy;
end;

procedure TTopazSourceLexer.Load(const AFileName, ACode: TTopazSourceString);
begin
  FFileName := AFileName;
  FCode := ACode;
  FExtraStopChars := [];
  FCurrent := #0;
  FTokens.Clear;
  FPosition := TTopazSourcePosition.Create(ACode, AFileName);
  SetLength(FNextTokens, 0);
  FNextTokenPos := 0;
  FRanges := nil;

  Next;
end;

function TTopazSourceLexer.Clone: TTopazSourceLexer;
begin
  Result := TTopazSourceLexer.Create;

  Result.FExtraStopChars := FExtraStopChars;
  Result.FFileName := FFileName;
  Result.FCode := FCode;
  Result.FCurrent := FCurrent;
  Result.FPosition := FPosition;
  Result.FNextTokens := Copy(FNextTokens, 0, Length(FNextTokens));
  Result.FNextTokenPos := FNextTokenPos;
  Result.FTokens.Assign(FTokens);
  Result.FRanges := Copy(FRanges);
end;

procedure TTopazSourceLexer.Assign(const ALexer: TTopazSourceLexer);
begin
  FExtraStopChars := ALexer.FExtraStopChars;
  FFileName := ALexer.FFileName;
  FCode := ALexer.FCode;
  FCurrent := ALexer.FCurrent;
  FPosition := ALexer.FPosition;
  FNextTokens := Copy(ALexer.FNextTokens, 0, Length(ALexer.FNextTokens));
  FNextTokenPos := ALexer.FNextTokenPos;
  FTokens.Assign(ALexer.FTokens);
end;

procedure TTopazSourceLexer.Next;
begin
  if Length(FRanges) > 0 then begin
    while FPosition.Index = FRanges[High(FRanges)].LastIndex do begin
      if Length(FRanges) = 1 then
        FPosition := FRanges[High(FRanges)].BackPos
      else
        FPosition := FRanges[High(FRanges) - 1].StartPos;

      Delete(FRanges, High(FRanges), 1);
    end;
  end else FPosition.Next(FCurrent);

  if FPosition.Index <= Length(FCode) then
    FCurrent := FCode[FPosition.Index]
  else
    FCurrent := #0;
end;

procedure TTopazSourceLexer.SkipSingleComment;
var
  tok: TTopazSourceToken;
begin
  tok.Kind := stkComment;
  tok.Term := FCurrent;
  tok.StartPos := FPosition;

  Next;

  while not (FCurrent in [#0, #10, #13]) do begin
    tok.Term += FCurrent;
    Next;
  end;

  Next;

  tok.EndPos := FPosition;

  if FCurrent = #10 then
    Next;

  if Assigned(FOnUnusedCodeAnalysis) then
    FOnUnusedCodeAnalysis(tok);
end;

procedure TTopazSourceLexer.SkipMultiComment;
var
  tok: TTopazSourceToken;
  sp: TTopazSourcePosition;
  isdoc: Boolean = False;
  docc: TTopazSourceString = '';
  exb: SizeInt = 0;
begin
  tok.Kind := stkComment;
  tok.Term := FCurrent;
  tok.StartPos := FPosition;

  sp := FPosition;
  Next;

  tok.Term += FCurrent;

  if FCurrent = '*' then begin
    Next;
    tok.Term += FCurrent;
    if FCurrent = '*' then begin
      isdoc := True;
      Next;
    end;
  end;

  while FCurrent <> #0 do begin
    if FCurrent = '}' then begin
      if exb < 1 then break
      else exb -= 1;
    end else if FCurrent = '{' then exb += 1;

    if isdoc then
      docc += FCurrent;

    tok.Term += FCurrent;

    Next;
  end;

  if FCurrent <> '}' then
    raise ETopazLexerError.Create(sp, FPosition, secExpected, ['}', IfThen(FCurrent = #0, 'EOF', FCurrent)]);

  tok.EndPos := FPosition;

  if isdoc then
    FTokens.Add(TTopazSourceToken.Create(stkDocComment, Trim(docc), sp, FPosition))
  else if Assigned(FOnUnusedCodeAnalysis) then
    FOnUnusedCodeAnalysis(tok);

  Next;
end;

procedure TTopazSourceLexer.SkipWhitespaces;
begin
  while (FCurrent > #0) and TCharacter.IsWhiteSpace(FCurrent) do
    Next;
end;

procedure TTopazSourceLexer.ConsumeString;
var
  sp: TTopazSourcePosition;
  str: TTopazSourceString = '';
begin
  sp := FPosition;
  Next;

  while not (FCurrent in [#0, #39]) do begin
    str += FCurrent;
    Next;
  end;

  if FCurrent <> #39 then
    raise ETopazLexerError.Create(sp, FPosition, secExpected, [#39'', IfThen(FCurrent = #0, 'EOF', FCurrent)]);

  if Length(str) < 2 then begin
    if Length(str) = 1 then
      FTokens.Add(TTopazSourceToken.Create(stkChar, IntToStr(Word(str[1])){%H-}, sp, FPosition))
    else
      FTokens.Add(TTopazSourceToken.Create(stkChar, '0', sp, FPosition));
  end else FTokens.Add(TTopazSourceToken.Create(stkString, str, sp, FPosition));

  Next;
end;

procedure TTopazSourceLexer.ConsumeEnhancedString;
var
  sp, cp: TTopazSourcePosition;
  str: TTopazSourceString = '';
  hexstr: TTopazSourceString;
  isu, islongu: Boolean;
  sublex: TTopazSourceLexer;
  tok: TTopazSourceToken;

  procedure CheckHexChar; inline;
  begin
    if not (FCurrent in ['0'..'9', 'a'..'f', 'A'..'F']) then
      raise ETopazLexerError.Create(sp, FPosition, secInvalidEscape, [hexstr]);
  end;

begin
  sp := FPosition;
  Next;

  while not (FCurrent in [#0, '"']) do begin
    case FCurrent of
      '\': begin
        Next;

        case FCurrent of
          '0': str += #0;
          'b', 'B': str += #8;
          't', 'T': str += #9;
          'n', 'N': str += #10;
          'v', 'V': str += #11;
          'f', 'F': str += #12;
          'r', 'R': str += #13;
          'x', 'X', 'u', 'U': begin
            isu := FCurrent in ['u', 'U'];
            islongu := FCurrent = 'U';

            Next;
            hexstr := FCurrent;
            CheckHexChar;
            Next;
            hexstr += FCurrent;
            CheckHexChar;

            if isu then begin
              Next;
              hexstr += FCurrent;
              CheckHexChar;
              Next;
              hexstr += FCurrent;
              CheckHexChar;

              if islongu then begin
                Next;
                hexstr += FCurrent;
                CheckHexChar;
                Next;
                hexstr += FCurrent;
                CheckHexChar;
              end;
            end;

            try
              str += UTF8ToUTF16(UnicodeToUTF8(StrToDWord('$' + hexstr{%H-})));
            except
              raise ETopazLexerError.Create(sp, FPosition, secInvalidCodePoint, [TopazUpperCase(hexstr)]);
            end;
          end;
          else str += FCurrent;
        end;
      end;
      '$': begin
        cp := FPosition;
        Next;

        if FCurrent = '{' then begin
          tok := TTopazSourceToken.Create(stkInterpolationStart, '${', cp, FPosition);
          Next;
          FTokens.Add(TTopazSourceToken.Create(stkEnhancedString, str, sp, FPosition));
          str := '';
          FTokens.Add(tok);

          sublex := Clone;
          try
            sublex.FExtraStopChars := ['}'];

            while sublex.TokensAvailable do begin
              tok := sublex.NextToken;
              if tok.Kind in [stkNone, stkEOF] then break;

              FTokens.Add(tok);
            end;

            FPosition := sublex.FPosition;
            FCurrent := sublex.FCurrent;
            sp := FPosition;
          finally
            sublex.Free;
          end;

          if FCurrent <> '}' then
            raise ETopazLexerError.Create(sp, FPosition, secExpected,['}' + '', IfThen(FCurrent = #0, 'EOF', FCurrent)]);

          FTokens.Add(TTopazSourceToken.Create(stkInterpolationEnd, '}', FPosition, FPosition));
        end else str += '$' + FCurrent;
      end;
      else str += FCurrent;
    end;

    Next;
  end;

  if FCurrent <> '"' then
    raise ETopazLexerError.Create(sp, FPosition, secExpected, ['"' + '', IfThen(FCurrent = #0, 'EOF', FCurrent)]);

  FTokens.Add(TTopazSourceToken.Create(stkEnhancedString, str, sp, FPosition));
  Next;
end;

procedure TTopazSourceLexer.ConsumeIdentifier(const AKeywords: Boolean;
  const ExtraPrefix: TTopazSourceString);
var
  sp: TTopazSourcePosition;
  str, strn: TTopazSourceString;
  i: SizeInt;
  added: Boolean = false;

  procedure AddToken(const AKind: TTopazSourceTokenKind); inline;
  begin
    FTokens.Add(TTopazSourceToken.Create(AKind, str, sp, FPosition));
    added := true;
  end;

begin
  sp := FPosition;
  str := ExtraPrefix;

  while (FCurrent <> #0) and (TCharacter.IsLetterOrDigit(FCurrent) or (FCurrent in ['_'])) do begin
    str += FCurrent;
    Next;
  end;

  strn := TopazUpperCase(str);

  if AKeywords and Assigned(FData) then begin
    for i := Low(TOPAZSOURCELEXER_KEYWORDS) to High(TOPAZSOURCELEXER_KEYWORDS) do begin
      if strn = TOPAZSOURCELEXER_KEYWORDS[i] then begin
        AddToken(TOPAZSOURCELEXER_KEYWORDS_TOKENS[i]);
        break;
      end;
    end;

    if not added then AddToken(stkIdentifier);
  end else AddToken(stkIdentifier);
end;

procedure TTopazSourceLexer.ConsumeNumberOrChar(const AIsChar: Boolean);
var
  sp, cp, prevpos: TTopazSourcePosition;
  n: TTopazSourceString = '';
  pchr: TTopazSourceChar = #0;
  k: TTopazSourceTokenKind = stkInteger;
  nq: QWord;
  nf: Double;
  ispm: Boolean = false;
  ise: Boolean = false;
  isd: Boolean = false;
  is_num_sep: Boolean = false;
  prev: TTopazSourceChar;

  procedure RaiseInvalidNumSepErr;
  begin
    raise ETopazLexerError.Create(sp, FPosition, secInvalidNumberSeparator, []);
  end;

  procedure RaiseInvalidNumErr;
  begin
    raise ETopazLexerError.Create(sp, FPosition, secInvalidNumber, [n]);
  end;

begin
  sp := FPosition;
  if AIsChar then Next;

  case FCurrent of
    '[': begin
      FTokens.Add(TTopazSourceToken.Create(stkMapSquareLeft, '#[', sp, FPosition));
      Next;
      exit;
    end;
    '%': begin
      Next;

      if FCurrent = '_' then RaiseInvalidNumSepErr;

      while FCurrent in ['0', '1', '_'] do begin
        if FCurrent = '_' then begin
          if not is_num_sep and (pchr <> '_') then
            is_num_sep := true
          else RaiseInvalidNumSepErr;
        end else begin
          n += FCurrent;
          is_num_sep := false;
        end;

        pchr := FCurrent;
        Next;
      end;

      if pchr = '_' then RaiseInvalidNumSepErr;

      n := '%' + n;
      if not TryStrToQWord(n, nq) then
        RaiseInvalidNumErr;

      n := IntToStr(nq);
    end;
    '&': begin
      Next;

      if FCurrent = '_' then RaiseInvalidNumSepErr;

      while FCurrent in ['0'..'7', '_'] do begin
        if FCurrent = '_' then begin
          if not is_num_sep and (pchr <> '_') then
            is_num_sep := true
          else RaiseInvalidNumSepErr;
        end else begin
          n += FCurrent;
          is_num_sep := false;
        end;

        pchr := FCurrent;
        Next;
      end;

      if pchr = '_' then RaiseInvalidNumSepErr;

      n := '&' + n;
      if n = '&' then begin
        if FCurrent = '$' then begin
          Next;
          ConsumeIdentifier(false, '$');
        end else ConsumeIdentifier(false);
        exit;
      end else if not TryStrToQWord(n, nq) then
        RaiseInvalidNumErr;

      n := IntToStr(nq);
    end;
    '$': begin
      Next;

      if FCurrent = '_' then RaiseInvalidNumSepErr;

      while FCurrent in ['0'..'9', 'A'..'F', 'a'..'f', '_'] do begin
        if FCurrent = '_' then begin
          if not is_num_sep and (pchr <> '_') then
            is_num_sep := true
          else RaiseInvalidNumSepErr;
        end else begin
          n += FCurrent;
          is_num_sep := false;
        end;

        pchr := FCurrent;
        Next;
      end;

      if pchr = '_' then RaiseInvalidNumSepErr;

      n := '$' + n;
      if not TryStrToQWord(n, nq) then
        RaiseInvalidNumErr;

      n := IntToStr(nq);
    end;
    '0'..'9': begin
      n := FCurrent;
      Next;

      if n = '_' then RaiseInvalidNumSepErr;

      while FCurrent in ['0'..'9', '_'] do begin
        if FCurrent = '_' then begin
          if not is_num_sep and (pchr <> '_') then
            is_num_sep := true
          else RaiseInvalidNumSepErr;
        end else begin
          n += FCurrent;
          is_num_sep := false;
        end;

        pchr := FCurrent;
        Next;
      end;

      if pchr = '_' then RaiseInvalidNumSepErr;

      cp := FPosition;

      if FCurrent in ['.', 'E', 'e'] then begin
        if FCurrent = '.' then begin
          prevpos := FPosition;
          Next;
          if FCurrent = '.' then begin
            if AIsChar then k := stkChar
            else k := stkInteger;

            FTokens.Add(TTopazSourceToken.Create(k, n, sp, cp));
            FTokens.Add(TTopazSourceToken.Create(stkRangeDots, '..', sp, FPosition));
            Next;

            exit;
          end else begin
            prev := FCurrent;
            k := stkFloat;
            n += '.' + FCurrent;
            isd := true;
            Next;

            //if not (FCurrent in ['0'..'9', '.', '+', '-']) or ((prev = FCurrent) and (prev in ['E', 'e'])) then begin
            //  FTokens.Add(TTopazSourceToken.Create(stkDot, '.', prevpos, prevpos));
            //  ConsumeIdentifier(true, IfThen(prev in ['0'..'9', '.', '+', '-'], '', prev));
            //  exit;
            //end;
          end;
        end else begin
          k := stkFloat;
          n += FCurrent;

          if FCurrent in ['E', 'e'] then ise := true
          else ispm := true;

          Next;
        end;
                      //type x = 4e5..$1009;
        while FCurrent in ['0'..'9', '.', 'E', 'e', '+', '-'] do begin
          if (FCurrent = '.') and (ise or ispm or isd) then break;
          if ispm and (FCurrent in ['+', '-', '.']) then break;
          if ise and not (FCurrent in ['+', '-', '0'..'9']) then break;
          if FCurrent in ['E', 'e'] then ise := true;
          if FCurrent in ['+', '-'] then
            if ise then ispm := true
            else break;

          n += FCurrent;
          Next;
        end;

        if not TryStrToFloat(n, nf, TopazConvertFormatSettings) then
          RaiseInvalidNumErr;
      end;
    end;
    else raise ETopazLexerError.Create(sp, FPosition, secExpected, ['DIGIT', IfThen(FCurrent = #0, 'EOF', FCurrent)]);
  end;

  if AIsChar and (k = stkFloat) then
    raise ETopazLexerError.Create(sp, FPosition, secExpected, ['ORDINAL', n]);

  if AIsChar then k := stkChar;

  FTokens.Add(TTopazSourceToken.Create(k, n, sp, FPosition));
end;

procedure TTopazSourceLexer.ConsumePreprocessor;
var
  str: TTopazSourceString = '';

  {
  |if def(symbol) ~ comment|
    ...
  |end ~ comment|
  }

  procedure RaiseInvalidPrep; inline;
  begin
    raise ETopazLexerError.Create(FPosition, FPosition, secInvalidPreprocessor, []);
  end;

  function ReadIdentifier: TTopazSourceString;
  begin
    Result := '';

    while (FCurrent <> #0) and (TCharacter.IsLetterOrDigit(FCurrent) or (FCurrent in ['_'])) do begin
      Result += FCurrent;
      Next;
    end;
  end;

  function ReadWord: TTopazSourceString;
  begin
    Result := '';

    while not (FCurrent in [#0, '~', '|']) and not TCharacter.IsWhiteSpace(FCurrent) do begin
      Result += FCurrent;
      Next;
    end;
  end;

  procedure SkipComment;
  begin
    while (FCurrent <> #0) do begin
      case FCurrent of
        '~': ;
        '|': begin
          Next;
          break;
        end;
        '\': begin
          Next;
          if FCurrent = '|' then
            Next;
        end;
      end;

      Next;
    end;
  end;

  procedure LDefine;
  var
    i: SizeInt;
    name, value: TTopazSourceString;
    pnames: TTopazStringArrayWrapper;
    fdef: TTopazSourceDefineItem;
  begin
    SkipWhitespaces;
    name := TopazUpperCase(ReadIdentifier);
    value := '';
    SkipWhitespaces;

    if FCurrent in ['~', '|'] then
      SkipComment
    else if FCurrent = ':' then begin
      Next;

      if FCurrent <> '=' then
        RaiseInvalidPrep;

      SkipWhitespaces;

      while not (FCurrent in ['~', '|', #0]) do begin
        value += FCurrent;
        Next;
      end;

      SkipComment;
      FData.AddDefine(name, FData.Evaluate(value));
    end else if FCurrent = '(' then begin
      Next;
      pnames.Reset;

      while not (FCurrent in [')', '~', '|', #0]) do begin
        SkipWhitespaces;
        value := TopazUpperCase(ReadIdentifier);
        SkipWhitespaces;

        for i := 0 to pnames.Size - 1 do
          if pnames[i] = value then
            exit;

        pnames.Add(value);

        if FCurrent = ',' then
          Next;
      end;

      if FCurrent <> ')' then
        exit;

      Next;
      SkipWhitespaces;

      if FCurrent <> ':' then
        exit;

      Next;

      if FCurrent <> '=' then
        exit;

      Next;
      SkipWhitespaces;
      value := '';

      while not (FCurrent in ['~', '|', #0]) do begin
        value += FCurrent;
        Next;
      end;

      SkipComment;

      fdef := TTopazSourceDefineItem.Create(name, TTopazSourceDefineItemValue.Create);
      fdef.FParams := Copy(pnames.FData);
      fdef.FBody := FData.Parse(value);

      if not FData.SetDefine(name, fdef) then
        fdef.Free;
    end else RaiseInvalidPrep;
  end;

  procedure LUndefine;
  var
    name: TTopazSourceString;
  begin
    name := TopazUpperCase(ReadIdentifier);
    SkipWhitespaces;

    case name of
      'DEF', 'NDEF', '': ;
      else FData.Undefine(name);
    end;

    SkipWhitespaces;
    SkipComment;
  end;

  procedure LValue;
  var
    spos, epos: TTopazSourcePosition;
    valcode: TTopazSourceString = '';
    valev: TTopazSourceDefineItemValue;
  begin
    spos := FPosition;
    SkipWhitespaces;

    while not (FCurrent in ['~', '|', #0]) do begin
      valcode += FCurrent;
      Next;
    end;

    epos := FPosition;
    SkipComment;

    valev := FData.Evaluate(valcode);
    case valev.Kind of
      vkInteger:
        FTokens.Add(TTopazSourceToken.Create(stkInteger, valev.AsString, spos, epos));
      vkDouble:
        FTokens.Add(TTopazSourceToken.Create(stkFloat, valev.AsString, spos, epos));
      vkString:
        FTokens.Add(TTopazSourceToken.Create(stkString, valev.AsString, spos, epos));
      vkBoolean:
        FTokens.Add(TTopazSourceToken.Create(specialize IfThen<TTopazSourceTokenKind>(valev.AsBoolean, stkTrue, stkFalse), valev.AsString, spos, epos));
      else
        FTokens.Add(TTopazSourceToken.Create(stkInteger, '0', spos, epos));
    end;
  end;

  procedure LIf;
  begin
    SkipWhitespaces;


  end;

  procedure LWarning;
  var
    msg: TTopazSourceString = '';
  begin
    SkipWhitespaces;

    while not (FCurrent in ['~', '|', #0]) do begin
      msg += FCurrent;
      Next;
    end;

    SkipWhitespaces;
    SkipComment;

    FData.SendMessage(hdWarning, msg);
  end;

  procedure LError;
  var
    spos: TTopazSourcePosition;
    msg: TTopazSourceString = '';
  begin
    spos := FPosition;
    spos.Index -= 1;
    SkipWhitespaces;

    while not (FCurrent in ['~', '|', #0]) do begin
      msg += FCurrent;
      Next;
    end;

    SkipWhitespaces;
    SkipComment;

    raise ETopazLexerError.Create(spos, FPosition, secCustom, [msg]);
  end;

begin
  Next;
  SkipWhitespaces;
  str := TopazUpperCase(ReadIdentifier);

  case str of
    'DEF', 'DEFINE': LDefine;
    'UNDEF', 'UNDEFINE': LUndefine;
    'VAL', 'VALUE': LValue;
    'IF': LIf;
    'WARN', 'WARNING': LWarning;
    'FATAL', 'ERROR': LError;
    else RaiseInvalidPrep;
  end;
end;

function TTopazSourceLexer.Tokenize(ALimit: Int64): TTopazSourceTokenArray;
var
  p: TTopazSourcePosition;
  islimit, extrastopped: boolean;

  procedure AddToken(const AKind: TTopazSourceTokenKind; const ATerm: TTopazSourceString); inline;
  begin
    FTokens.Add(TTopazSourceToken.Create(AKind, ATerm, p, FPosition));
  end;

begin
  islimit := ALimit > 0;
  extrastopped := false;
  FTokens.Clear;

  while (FCurrent <> #0) and (not islimit or (islimit and (ALimit > 0))) do begin
    p := FPosition;

    if FCurrent in FExtraStopChars then begin
      extrastopped := true;
      break;
    end;

    case FCurrent of
      #9..#13, #32, #133, #160, #5760, #8192..#8202, #8232, #8233,
      #8239, #8287, #12288: Next; // whitespace
      '/': begin
        Next;
        if FCurrent = '/' then SkipSingleComment
        else if FCurrent = '=' then begin
          AddToken(stkDivEqual, '/=');
          Next;
        end else AddToken(stkDivR, '/');
      end;
      '{': SkipMultiComment;
      '(': begin
        AddToken(stkRoundLeft, FCurrent);
        Next;
      end;
      ')': begin
        AddToken(stkRoundRight, FCurrent);
        Next;
      end;
      '[': begin
        AddToken(stkSquareLeft, FCurrent);
        Next;
      end;
      ']': begin
        AddToken(stkSquareRight, FCurrent);
        Next;
      end;
      '|':
        ConsumePreprocessor;
      ',': begin
        AddToken(stkComma, FCurrent);
        Next;
      end;
      '@': begin
        AddToken(stkAt, FCurrent);
        Next;
      end;
      '.': begin
        Next;
        if FCurrent = '.' then begin
          AddToken(stkRangeDots, '..');
          Next;
        end else AddToken(stkDot, '.');
      end;
      '?': begin
        Next;
        if FCurrent = '?' then begin
          AddToken(stkNilCoalescing, '??');
          Next;
        end else AddToken(stkNilConditional, '?');
      end;
      ';': begin
        AddToken(stkSemicolon, FCurrent);
        Next;
      end;
      ':': begin
        Next;
        if FCurrent = '=' then begin
          AddToken(stkAssign, ':=');
          Next;
        end else AddToken(stkColon, ':');
      end;
      '+': begin
        Next;
        if FCurrent = '=' then begin
          AddToken(stkPlusEqual, '+=');
          Next;
        end else AddToken(stkPlus, '+');
      end;
      '-': begin
        Next;
        if FCurrent = '=' then begin
          AddToken(stkMinusEqual, '-=');
          Next;
        end else AddToken(stkMinus, '-');
      end;
      '*': begin
        Next;
        if FCurrent = '=' then begin
          AddToken(stkAsteriskEqual, '*=');
          Next;
        end else if FCurrent = '*' then begin
          Next;
          if FCurrent = '=' then begin
            Next;
            AddToken(stkPowEqual, '**=');
          end else AddToken(stkPower, '**');
        end else AddToken(stkAsterisk, '*');
      end;
      '=': begin
        Next;
        if FCurrent = '>' then begin
          AddToken(stkArrow, '=>');
          Next;
        end else AddToken(stkEqual, '=');
      end;
      '<': begin
        Next;
        if FCurrent = '>' then begin
          AddToken(stkNotEqual, '<>');
          Next;
        end else if FCurrent = '=' then begin
          AddToken(stkLessEqual, '<=');
          Next;
        end else if FCurrent = '<' then begin
          Next;
          if FCurrent = '=' then begin
            Next;
            AddToken(stkShlEqual, '<<=');
          end else AddToken(stkShl, 'SHL');
        end else AddToken(stkLess, '<');
      end;
      '>': begin
        Next;
        if FCurrent = '<' then begin
          AddToken(stkDifference, '><');
          Next;
        end else if FCurrent = '=' then begin
          AddToken(stkGreaterEqual, '>=');
          Next;
        end else if FCurrent = '>' then begin
          Next;
          if FCurrent = '=' then begin
            Next;
            AddToken(stkShrEqual, '>>=');
          end else AddToken(stkShr, 'SHR');
        end else AddToken(stkGreater, '<');
      end;
      '^': begin
        AddToken(stkCaret, FCurrent);
        Next;
      end;
      #39: ConsumeString;
      '"': ConsumeEnhancedString;
      '#': ConsumeNumberOrChar(true);
      '0'..'9', '%', '$', '&': ConsumeNumberOrChar(false);
      else begin
        if TCharacter.IsLetter(FCurrent) or (FCurrent = '_') then
          ConsumeIdentifier
        else begin
          p := FPosition;
          Next;

          raise ETopazLexerError.Create(p, FPosition, secIllegalChar, [FCurrent]);
        end;
      end;
    end;

    if islimit then Dec(ALimit);
  end;

  if extrastopped or (not islimit) or (FCurrent = #0) then
    FTokens.Add(TTopazSourceToken.Create(stkEOF, 'EOF', FPosition, TTopazSourcePosition.Empty));

  Result := FTokens.ArrayCopy;
end;

function TTopazSourceLexer.NextTokens: TTopazSourceTokenArray;
begin
  repeat
    Result := Tokenize(1);
  until Length(Result) > 0;
end;

function TTopazSourceLexer.NextToken: TTopazSourceToken;
begin
  if FNextTokenPos = Length(FNextTokens) then begin
    FNextTokens := NextTokens;
    FNextTokenPos := 0;
  end;

  Result := FNextTokens[FNextTokenPos];
  Inc(FNextTokenPos);
end;

function TTopazSourceLexer.PeekToken: TTopazSourceToken;
var
  tpos: SizeInt;
  tlist: TTopazSourceTokenArray;
  curr: TTopazSourceChar;
  pos: TTopazSourcePosition;
begin
  pos := FPosition;
  tpos := FNextTokenPos;
  tlist := Copy(FNextTokens, 0, Length(FNextTokens));
  curr := FCurrent;

  Result := NextToken;

  FPosition := pos;
  FNextTokenPos := tpos;
  FNextTokens := tlist;
  FCurrent := curr;
  FTokens.SetArray(tlist);
end;

function TTopazSourceLexer.TokensAvailable: Boolean;
begin
  Result := (FCurrent <> #0);
end;

end.

