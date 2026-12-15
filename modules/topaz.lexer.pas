{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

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

    function Invoke(AParams: TTopazSourceDefineNodeList; AData: TTopazSourceLexerData;
      AParamDefines: TTopazSourceDefineList): TTopazSourceDefineItemValue;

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

  { TTopazPreprocessorCondition }

  TTopazPreprocessorCondition = record
    ParentActive, BranchActive, BranchTaken, ElseSeen: Boolean;
  end;

  TTopazPreprocessorConditions = array of TTopazPreprocessorCondition;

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
    FConditions: TTopazPreprocessorConditions;
    function PreprocessorActive: Boolean; inline;
    procedure SkipInactiveCode;
  public
    constructor Create(const AFileName, ACode: TTopazSourceString);
    constructor Create;
    destructor Destroy; override;

    procedure Load(const AFileName, ACode: TTopazSourceString);
    function ReadRawBlock(const AStart: TTopazSourcePosition; ASkip: SizeInt;
      out ACode: TTopazSourceString): Boolean;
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
    stkRecord, stkUnion, stkModule, stkRef, stkMapArgs, stkPackage, stkTask,
    stkSynchronized, stkEvent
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
    stkSynchronized, stkEvent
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
    'SYNCHRONIZED', 'EVENT'
  );

implementation

function TokensToString(const ATokens: TTopazSourceTokenArray
  ): TTopazSourceString;
var
  I: SizeInt;
begin
  Result := '';

  for I := Low(ATokens) to High(ATokens) do
    Result += TTopazSourceString(ATokens[I].Kind) + ':"' + ATokens[I].Term + '" ' + LineEnding;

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
  AData: TTopazSourceLexerData; AParamDefines: TTopazSourceDefineList): TTopazSourceDefineItemValue;
var
  I: SizeInt;
  PDefs: TTopazSourceDefineList = nil;
begin
  Result := UndefinedSourceDefineValue;

  if not Assigned(AData) or not Assigned(AParams) or (AParams.Count <> Length(FParams))
    or CustomInvoke(AParams, AData, Result) or not Assigned(FBody) then
      exit;

  try
    if not AParams.Empty then begin
      PDefs := TTopazSourceDefineList.Create;

      for I := 0 to AParams.Count - 1 do
        PDefs[FParams[I]] := TTopazSourceDefineItem.Create(FParams[I],
          AData.Evaluate(AParams[I], AParamDefines));
    end;

    Result := AData.Evaluate(FBody, PDefs);
  finally
    if Assigned(PDefs) then
      FreeAndNil(PDefs);
  end;
end;

{ TTopazSourceDefineItemNativeFunctionDEF }

function TTopazSourceDefineItemNativeFunctionDEF.CustomInvoke(
  AParams: TTopazSourceDefineNodeList; AData: TTopazSourceLexerData; out
  AResult: TTopazSourceDefineItemValue): Boolean;
begin
  Result := true;
  AResult := TTopazSourceDefineItemValue.Create((AParams[0].Kind = nkSymbol) and
    AData.Defines.FindOnly(TTopazSourceDefineNodeSymbol(AParams[0]).Name));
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
  AResult := TTopazSourceDefineItemValue.Create((AParams[0].Kind <> nkSymbol) or
    not AData.Defines.FindOnly(TTopazSourceDefineNodeSymbol(AParams[0]).Name));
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
  Lex: TTopazSourceLexer;
  Cur, Prev: TTopazSourceToken;

type
  TLexBinaryOperation = function: TTopazSourceDefineNode is nested;

  procedure Next; inline;
  begin
    Prev := Cur;
    Cur := Lex.NextToken;
  end;

  function Match(AKinds: TTopazSourceTokenKinds; const AMove: Boolean = true): Boolean; inline;
  begin
    Result := false;

    if Cur.Kind in AKinds then begin
      if AMove then Next;
      exit(true);
    end;
  end;

  function Check(const AKind: TTopazSourceTokenKind): Boolean; inline;
  begin
    Result := Cur.Kind = AKind;
  end;

  function ParseBinary(AFirst, ASecond: TLexBinaryOperation;
    AKinds: TTopazSourceTokenKinds): TTopazSourceDefineNode;
  var
    Op: TTopazSourceTokenKind;
  begin
    Result := nil;

    try
      Result := AFirst();

      while Match(AKinds) do begin
        Op := Prev.Kind;
        Result := TTopazSourceDefineNodeBinary.Create(Op, Result, ASecond());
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
    N: TTopazSourceDefineNode = nil;
  begin
    Result := nil;

    if Match([stkString]) then
      Result := TTopazSourceDefineNodeLiteral.Create(TTopazSourceDefineItemValue.Create(Prev.Term))
    else if Match([stkChar]) then
      Result := TTopazSourceDefineNodeLiteral.Create(TTopazSourceDefineItemValue.Create(WideChar(StrToQWordDef(Prev.Term{%H-}, 0))))
    else if Match([stkTrue, stkFalse]) then
      Result := TTopazSourceDefineNodeLiteral.Create(TTopazSourceDefineItemValue.Create(Prev.Kind = stkTrue))
    else if Match([stkInteger]) then
      Result := TTopazSourceDefineNodeLiteral.Create(TTopazSourceDefineItemValue.Create(StrToQWordDef(Prev.Term{%H-}, 0)))
    else if Match([stkFloat]) then
      Result := TTopazSourceDefineNodeLiteral.Create(TTopazSourceDefineItemValue.Create(Double(StrToFloat(Prev.Term{%H-}, TopazConvertFormatSettings))))
    else if Match([stkIdentifier]) then
      Result := TTopazSourceDefineNodeSymbol.Create(Prev.Term)
    else if Match([stkRoundLeft]) then begin
      N := ParseExpr();

      if not Match([stkRoundRight]) then begin
        if Assigned(N) then
          N.Free;

        raise LexDataException.Create;
      end;

      Result := N;
    end else raise LexDataException.Create;
  end;

  function ParseCall: TTopazSourceDefineNode;
  var
    Params: TTopazSourceDefineNodeArray = (FData: nil);
    N: UnicodeString = '';
    I: SizeInt;
  begin
    Result := ParseBasic();

    if Assigned(Result) and (Result.Kind = nkSymbol) and Match([stkRoundLeft]) then begin
      N := TTopazSourceDefineNodeSymbol(Result).Name;
      Result.Free;
      Result := nil;

      try
        if not Match([stkRoundRight]) then begin
          repeat
            Params.Add(ParseExpr());
          until not Match([stkComma]);
          if not Match([stkRoundRight]) then
            raise LexDataException.Create;
        end;
      except
        for I := 0 to Params.Size-1 do
          if Assigned(Params[I]) then
            Params[I].Free;

        raise;
      end;

      Result := TTopazSourceDefineNodeFunction.Create(N, Params);
    end;
  end;

  function ParseUnary: TTopazSourceDefineNode;
  var
    Op: TTopazSourceTokenKind;
  begin
    if Match([stkNot, stkPlus, stkMinus]) then begin
      Op := Prev.Kind;
      Result := ParseUnary();
      Result := TTopazSourceDefineNodeUnary.Create(Op, Result);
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
    Lex := TTopazSourceLexer.Create('', ACode);
    try
      Lex.Data := self;
      Cur := TTopazSourceToken.Create(stkEOF, 'EOF', TTopazSourcePosition.Empty, TTopazSourcePosition.Empty);
      Next;

      Result := ParseExpr();

      if not Check(stkEOF) then
        FreeAndNil(Result);
    finally
      Lex.Free;
    end;
  except
    if Assigned(Result) then
      FreeAndNil(Result);
  end;
end;

function TTopazSourceLexerData.Evaluate(AExpression: TTopazSourceString;
  AParamDefines: TTopazSourceDefineList): TTopazSourceDefineItemValue;
var
  Node: TTopazSourceDefineNode;
begin
  Result := UndefinedSourceDefineValue;

  Node := Parse(AExpression);
  if Assigned(Node) then
  try
    Result := Evaluate(Node, AParamDefines);
  finally
    Node.Free;
  end;
end;

function TTopazSourceLexerData.Evaluate(ANode: TTopazSourceDefineNode;
  AParamDefines: TTopazSourceDefineList): TTopazSourceDefineItemValue;

  function Analyze(ANode: TTopazSourceDefineNode): TTopazSourceDefineItemValue;
  var
    Item: TTopazSourceDefineItem;
    LeftValue, RightValue: TTopazSourceDefineItemValue;
  begin
    Result := UndefinedSourceDefineValue;

    if Assigned(ANode) then
    case ANode.Kind of
      nkLiteral:
        Result := TTopazSourceDefineNodeLiteral(ANode).Value;
      nkSymbol: begin
        Result := UndefinedSourceDefineValue;

        if not Assigned(AParamDefines) or not AParamDefines.FindOnly(TTopazSourceDefineNodeSymbol(ANode).Name, Item) then
          Item := GetDefine(TTopazSourceDefineNodeSymbol(ANode).Name);

        if Assigned(Item) then
          Result := Item.Value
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
      nkBinary: begin
        LeftValue := Analyze(TTopazSourceDefineNodeBinary(ANode).FirstOperand);
        RightValue := Analyze(TTopazSourceDefineNodeBinary(ANode).SecondOperand);
        if (LeftValue.Kind = vkUndefined) or (RightValue.Kind = vkUndefined) then
          exit;
        case TTopazSourceDefineNodeBinary(ANode).OperatorType of
          stkPlus:
            Result := LeftValue + RightValue;
          stkMinus:
            Result := LeftValue - RightValue;
          stkAsterisk:
            Result := LeftValue * RightValue;
          stkPower:
            Result := LeftValue ** RightValue;
          stkDivR:
            Result := LeftValue / RightValue;
          stkDivI:
            Result := LeftValue div RightValue;
          stkMod:
            if (LeftValue.Kind = vkInteger) and (RightValue.Kind = vkInteger) then
              Result := TTopazSourceDefineItemValue.Create(LeftValue.DataInteger mod RightValue.DataInteger);
          stkShr:
            Result := LeftValue shr RightValue;
          stkShl:
            Result := LeftValue shl RightValue;
          stkAnd:
            Result := LeftValue and RightValue;
          stkOr:
            Result := LeftValue or RightValue;
          stkXor:
            Result := LeftValue xor RightValue;
          stkEqual:
            Result := LeftValue = RightValue;
          stkNotEqual:
            Result := LeftValue <> RightValue;
          stkLess:
            Result := LeftValue < RightValue;
          stkLessEqual:
            Result := LeftValue <= RightValue;
          stkGreater:
            Result := LeftValue > RightValue;
          stkGreaterEqual:
            Result := LeftValue >= RightValue;
        end;
      end;
      nkFunction: begin
        Result := UndefinedSourceDefineValue;
        Item := GetDefine(TTopazSourceDefineNodeFunction(ANode).Name);

        if Assigned(Item) and (FCallCount < TOPAZSOURCELEXER_MAX_CALL_DEPTH) then begin
          InterlockedIncrement64(FCallCount);
          try
            Result := Item.Invoke(TTopazSourceDefineNodeFunction(ANode).Params,
              self, AParamDefines);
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
  Item: TTopazSourceDefineItem;
begin
  Item := TTopazSourceDefineItem.Create(AName, AValue);

  if not SetDefine(AName, Item) then
    FreeAndNil(Item);
end;

procedure TTopazSourceLexerData.Undefine(AName: TTopazSourceString);
begin
  FDefines.Remove(AName);
end;

function TTopazSourceLexerData.SetDefine(AName: TTopazSourceString; AValue:
  TTopazSourceDefineItem): Boolean;
var
  N: TTopazSourceString;
begin
  Result := False;

  if not Assigned(AValue) or (AName = '') then
    exit;

  N := TopazUpperCase(AName);

  if FDefines.FindOnly(N) then
    SendMessage(hdWarning, UnicodeFormat(TopazSyntaxErrorNames[secDuplicateIdentifier], [AName]))
  else begin
    FDefines[N] := AValue;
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
  FNextTokens := nil;
  FRanges := nil;
  FConditions := nil;
  FCode := '';
  FFileName := '';
  FPosition := TTopazSourcePosition.Empty;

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
  FConditions := nil;

  Next;
end;

function TTopazSourceLexer.ReadRawBlock(const AStart: TTopazSourcePosition;
  ASkip: SizeInt; out ACode: TTopazSourceString): Boolean;
var
  I, Depth: SizeInt;
  LineStart: Boolean;
  Quote: TTopazSourceChar;

  function IsNameChar(AChar: TTopazSourceChar): Boolean;
  begin
    Result := ((AChar >= 'a') and (AChar <= 'z')) or ((AChar >= 'A') and (AChar <= 'Z')) or
      ((AChar >= '0') and (AChar <= '9')) or (AChar = '_') or (AChar > #127);
  end;

  function AtEndWord: Boolean;
  var
    Index: SizeInt;
  begin
    Index := FPosition.Index;
    Result := (Index + 2 <= Length(FCode)) and
      ((FCode[Index] = 'E') or (FCode[Index] = 'e')) and ((FCode[Index + 1] = 'N') or (FCode[Index + 1] = 'n')) and
      ((FCode[Index + 2] = 'D') or (FCode[Index + 2] = 'd')) and
      ((Index + 3 > Length(FCode)) or not IsNameChar(FCode[Index + 3]));
  end;

begin
  Result := False;
  ACode := '';
  FRanges := nil;
  FPosition := AStart;
  if FPosition.Index <= Length(FCode) then
    FCurrent := FCode[FPosition.Index]
  else
    FCurrent := #0;
  SetLength(FNextTokens, 0);
  FNextTokenPos := 0;
  for I := 1 to ASkip do
    Next;
  Depth := 0;
  Quote := #0;
  LineStart := True;
  while FCurrent <> #0 do begin
    if LineStart and (Depth = 0) and not (FCurrent in [#9, #32, #13, #10]) then begin
      if AtEndWord then begin
        for I := 1 to 3 do
          Next;
        exit(True);
      end;
      LineStart := False;
    end;
    if Quote <> #0 then begin
      if (FCurrent = Quote) or (FCurrent = #10) then
        Quote := #0;
    end else if (FCurrent = '''') or (FCurrent = '"') then
      Quote := FCurrent
    else if FCurrent = '{' then
      Inc(Depth)
    else if (FCurrent = '}') and (Depth > 0) then
      Dec(Depth);
    if FCurrent = #10 then
      LineStart := True;
    if FCurrent <> #13 then
      ACode := ACode + FCurrent;
    Next;
  end;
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
  Result.FConditions := Copy(FConditions);
  Result.FData := FData;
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
  FRanges := Copy(ALexer.FRanges);
  FConditions := Copy(ALexer.FConditions);
  FData := ALexer.FData;
end;

function TTopazSourceLexer.PreprocessorActive: Boolean;
begin
  Result := (Length(FConditions) = 0) or
    FConditions[High(FConditions)].BranchActive;
end;

procedure TTopazSourceLexer.SkipInactiveCode;
var
  Quote: TTopazSourceChar;
  Depth: SizeInt;
begin
  case FCurrent of
    #39, '"': begin
      Quote := FCurrent;
      Next;
      while (FCurrent <> #0) and (FCurrent <> Quote) do begin
        if (Quote = '"') and (FCurrent = '\') then begin
          Next;
          if FCurrent = #0 then break;
        end;
        Next;
      end;
      if FCurrent = Quote then Next;
    end;
    '{': begin
      Depth := 1;
      Next;
      while (FCurrent <> #0) and (Depth > 0) do begin
        if FCurrent = '{' then Inc(Depth)
        else if FCurrent = '}' then Dec(Depth);
        Next;
      end;
    end;
    '/': begin
      Next;
      if FCurrent = '/' then
        while not (FCurrent in [#0, #10, #13]) do Next;
    end;
    else Next;
  end;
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
  Tok: TTopazSourceToken;
begin
  Tok.Kind := stkComment;
  Tok.Term := FCurrent;
  Tok.StartPos := FPosition;

  Next;

  while not (FCurrent in [#0, #10, #13]) do begin
    Tok.Term += FCurrent;
    Next;
  end;

  Next;

  Tok.EndPos := FPosition;

  if FCurrent = #10 then
    Next;

  if Assigned(FOnUnusedCodeAnalysis) then
    FOnUnusedCodeAnalysis(Tok);
end;

procedure TTopazSourceLexer.SkipMultiComment;
var
  Tok: TTopazSourceToken;
  SP: TTopazSourcePosition;
  IsDoc: Boolean = False;
  DocC: TTopazSourceString = '';
  ExB: SizeInt = 0;
begin
  Tok.Kind := stkComment;
  Tok.Term := FCurrent;
  Tok.StartPos := FPosition;

  SP := FPosition;
  Next;

  Tok.Term += FCurrent;

  if FCurrent = '*' then begin
    Next;
    Tok.Term += FCurrent;
    if FCurrent = '*' then begin
      IsDoc := True;
      Next;
    end;
  end;

  while FCurrent <> #0 do begin
    if FCurrent = '}' then begin
      if ExB < 1 then break
      else ExB -= 1;
    end else if FCurrent = '{' then ExB += 1;

    if IsDoc then
      DocC += FCurrent;

    Tok.Term += FCurrent;

    Next;
  end;

  if FCurrent <> '}' then
    raise ETopazLexerError.Create(SP, FPosition, secExpected, ['}', IfThen(FCurrent = #0, 'EOF', FCurrent)]);

  Tok.EndPos := FPosition;

  if IsDoc and (DocC <> '') and (DocC[Length(DocC)] = '*') then
    Delete(DocC, Length(DocC), 1);

  if IsDoc then
    FTokens.Add(TTopazSourceToken.Create(stkDocComment, Trim(DocC), SP, FPosition))
  else if Assigned(FOnUnusedCodeAnalysis) then
    FOnUnusedCodeAnalysis(Tok);

  Next;
end;

procedure TTopazSourceLexer.SkipWhitespaces;
begin
  while (FCurrent > #0) and TCharacter.IsWhiteSpace(FCurrent) do
    Next;
end;

procedure TTopazSourceLexer.ConsumeString;
var
  SP: TTopazSourcePosition;
  Str: TTopazSourceString = '';
begin
  SP := FPosition;
  Next;

  while not (FCurrent in [#0, #39]) do begin
    Str += FCurrent;
    Next;
  end;

  if FCurrent <> #39 then
    raise ETopazLexerError.Create(SP, FPosition, secExpected, [#39'', IfThen(FCurrent = #0, 'EOF', FCurrent)]);

  if Length(Str) = 1 then
    FTokens.Add(TTopazSourceToken.Create(stkChar, IntToStr(Word(Str[1])){%H-}, SP, FPosition))
  else FTokens.Add(TTopazSourceToken.Create(stkString, Str, SP, FPosition));

  Next;
end;

procedure TTopazSourceLexer.ConsumeEnhancedString;
var
  SP, CP: TTopazSourcePosition;
  Str: TTopazSourceString = '';
  HexStr: TTopazSourceString;
  IsU, IsLongU: Boolean;
  Sublex: TTopazSourceLexer;
  Tok: TTopazSourceToken;

  procedure CheckHexChar; inline;
  begin
    if not (FCurrent in ['0'..'9', 'a'..'f', 'A'..'F']) then
      raise ETopazLexerError.Create(SP, FPosition, secInvalidEscape, [HexStr]);
  end;

begin
  SP := FPosition;
  Next;

  while not (FCurrent in [#0, '"']) do begin
    case FCurrent of
      '\': begin
        Next;

        case FCurrent of
          '0': Str += #0;
          'b', 'B': Str += #8;
          't', 'T': Str += #9;
          'n', 'N': Str += #10;
          'v', 'V': Str += #11;
          'f', 'F': Str += #12;
          'r', 'R': Str += #13;
          'x', 'X', 'u', 'U': begin
            IsU := FCurrent in ['u', 'U'];
            IsLongU := FCurrent = 'U';

            Next;
            HexStr := FCurrent;
            CheckHexChar;
            Next;
            HexStr += FCurrent;
            CheckHexChar;

            if IsU then begin
              Next;
              HexStr += FCurrent;
              CheckHexChar;
              Next;
              HexStr += FCurrent;
              CheckHexChar;

              if IsLongU then begin
                Next;
                HexStr += FCurrent;
                CheckHexChar;
                Next;
                HexStr += FCurrent;
                CheckHexChar;
              end;
            end;

            try
              Str += UTF8ToUTF16(UnicodeToUTF8(StrToDWord('$' + HexStr{%H-})));
            except
              raise ETopazLexerError.Create(SP, FPosition, secInvalidCodePoint, [TopazUpperCase(HexStr)]);
            end;
          end;
          else Str += FCurrent;
        end;
      end;
      '$': begin
        CP := FPosition;
        Next;

        if FCurrent = '{' then begin
          Tok := TTopazSourceToken.Create(stkInterpolationStart, '${', CP, FPosition);
          Next;
          FTokens.Add(TTopazSourceToken.Create(stkEnhancedString, Str, SP, FPosition));
          Str := '';
          FTokens.Add(Tok);

          Sublex := Clone;
          try
            Sublex.FExtraStopChars := ['}'];

            while Sublex.TokensAvailable do begin
              Tok := Sublex.NextToken;
              if Tok.Kind in [stkNone, stkEOF] then break;

              FTokens.Add(Tok);
            end;

            FPosition := Sublex.FPosition;
            FCurrent := Sublex.FCurrent;
            SP := FPosition;
          finally
            Sublex.Free;
          end;

          if FCurrent <> '}' then
            raise ETopazLexerError.Create(SP, FPosition, secExpected,['}' + '', IfThen(FCurrent = #0, 'EOF', FCurrent)]);

          FTokens.Add(TTopazSourceToken.Create(stkInterpolationEnd, '}', FPosition, FPosition));
        end else Str += '$' + FCurrent;
      end;
      else Str += FCurrent;
    end;

    Next;
  end;

  if FCurrent <> '"' then
    raise ETopazLexerError.Create(SP, FPosition, secExpected, ['"' + '', IfThen(FCurrent = #0, 'EOF', FCurrent)]);

  FTokens.Add(TTopazSourceToken.Create(stkEnhancedString, Str, SP, FPosition));
  Next;
end;

procedure TTopazSourceLexer.ConsumeIdentifier(const AKeywords: Boolean;
  const ExtraPrefix: TTopazSourceString);
var
  SP: TTopazSourcePosition;
  Str, StrN: TTopazSourceString;
  I: SizeInt;
  Added: Boolean = false;

  procedure AddToken(const AKind: TTopazSourceTokenKind); inline;
  begin
    FTokens.Add(TTopazSourceToken.Create(AKind, Str, SP, FPosition));
    Added := true;
  end;

begin
  SP := FPosition;
  Str := ExtraPrefix;

  while (FCurrent <> #0) and (TCharacter.IsLetterOrDigit(FCurrent) or (FCurrent in ['_'])) do begin
    Str += FCurrent;
    Next;
  end;

  StrN := TopazUpperCase(Str);

  if AKeywords and Assigned(FData) then begin
    for I := Low(TOPAZSOURCELEXER_KEYWORDS) to High(TOPAZSOURCELEXER_KEYWORDS) do begin
      if StrN = TOPAZSOURCELEXER_KEYWORDS[I] then begin
        AddToken(TOPAZSOURCELEXER_KEYWORDS_TOKENS[I]);
        break;
      end;
    end;

    if not Added then AddToken(stkIdentifier);
  end else AddToken(stkIdentifier);
end;

procedure TTopazSourceLexer.ConsumeNumberOrChar(const AIsChar: Boolean);
var
  SP, CP, PrevPos: TTopazSourcePosition;
  N: TTopazSourceString = '';
  PChr: TTopazSourceChar = #0;
  K: TTopazSourceTokenKind = stkInteger;
  Nq: QWord;
  Nf: Double;
  IsPM: Boolean = false;
  IsE: Boolean = false;
  IsD: Boolean = false;
  IsNumSep: Boolean = false;
  Prev: TTopazSourceChar;

  procedure RaiseInvalidNumSepErr;
  begin
    raise ETopazLexerError.Create(SP, FPosition, secInvalidNumberSeparator, []);
  end;

  procedure RaiseInvalidNumErr;
  begin
    raise ETopazLexerError.Create(SP, FPosition, secInvalidNumber, [N]);
  end;

begin
  SP := FPosition;
  if AIsChar then Next;

  case FCurrent of
    '[': begin
      FTokens.Add(TTopazSourceToken.Create(stkMapSquareLeft, '#[', SP, FPosition));
      Next;
      exit;
    end;
    '%': begin
      Next;

      if FCurrent = '_' then RaiseInvalidNumSepErr;

      while FCurrent in ['0', '1', '_'] do begin
        if FCurrent = '_' then begin
          if not IsNumSep and (PChr <> '_') then
            IsNumSep := true
          else RaiseInvalidNumSepErr;
        end else begin
          N += FCurrent;
          IsNumSep := false;
        end;

        PChr := FCurrent;
        Next;
      end;

      if PChr = '_' then RaiseInvalidNumSepErr;

      N := '%' + N;
      if not TryStrToQWord(N, Nq) then
        RaiseInvalidNumErr;

      N := IntToStr(Nq);
    end;
    '&': begin
      Next;

      if FCurrent = '_' then RaiseInvalidNumSepErr;

      while FCurrent in ['0'..'7', '_'] do begin
        if FCurrent = '_' then begin
          if not IsNumSep and (PChr <> '_') then
            IsNumSep := true
          else RaiseInvalidNumSepErr;
        end else begin
          N += FCurrent;
          IsNumSep := false;
        end;

        PChr := FCurrent;
        Next;
      end;

      if PChr = '_' then RaiseInvalidNumSepErr;

      N := '&' + N;
      if N = '&' then begin
        if FCurrent = '$' then begin
          Next;
          ConsumeIdentifier(false, '$');
        end else ConsumeIdentifier(false);
        exit;
      end else if not TryStrToQWord(N, Nq) then
        RaiseInvalidNumErr;

      N := IntToStr(Nq);
    end;
    '$': begin
      Next;

      if FCurrent = '_' then RaiseInvalidNumSepErr;

      while FCurrent in ['0'..'9', 'A'..'F', 'a'..'f', '_'] do begin
        if FCurrent = '_' then begin
          if not IsNumSep and (PChr <> '_') then
            IsNumSep := true
          else RaiseInvalidNumSepErr;
        end else begin
          N += FCurrent;
          IsNumSep := false;
        end;

        PChr := FCurrent;
        Next;
      end;

      if PChr = '_' then RaiseInvalidNumSepErr;

      N := '$' + N;
      if not TryStrToQWord(N, Nq) then
        RaiseInvalidNumErr;

      N := IntToStr(Nq);
    end;
    '0'..'9': begin
      N := FCurrent;
      Next;

      if N = '_' then RaiseInvalidNumSepErr;

      while FCurrent in ['0'..'9', '_'] do begin
        if FCurrent = '_' then begin
          if not IsNumSep and (PChr <> '_') then
            IsNumSep := true
          else RaiseInvalidNumSepErr;
        end else begin
          N += FCurrent;
          IsNumSep := false;
        end;

        PChr := FCurrent;
        Next;
      end;

      if PChr = '_' then RaiseInvalidNumSepErr;

      CP := FPosition;

      if FCurrent in ['.', 'E', 'e'] then begin
        if FCurrent = '.' then begin
          PrevPos := FPosition;
          Next;
          if FCurrent = '.' then begin
            if AIsChar then K := stkChar
            else K := stkInteger;

            FTokens.Add(TTopazSourceToken.Create(K, N, SP, CP));
            FTokens.Add(TTopazSourceToken.Create(stkRangeDots, '..', SP, FPosition));
            Next;

            exit;
          end else begin
            Prev := FCurrent;
            K := stkFloat;
            N += '.' + FCurrent;
            IsD := true;
            Next;

            //if not (FCurrent in ['0'..'9', '.', '+', '-']) or ((Prev = FCurrent) and (Prev in ['E', 'e'])) then begin
            //  FTokens.Add(TTopazSourceToken.Create(stkDot, '.', PrevPos, PrevPos));
            //  ConsumeIdentifier(true, IfThen(Prev in ['0'..'9', '.', '+', '-'], '', Prev));
            //  exit;
            //end;
          end;
        end else begin
          K := stkFloat;
          N += FCurrent;

          if FCurrent in ['E', 'e'] then IsE := true
          else IsPM := true;

          Next;
        end;
                      //type x = 4e5..$1009;
        while FCurrent in ['0'..'9', '.', 'E', 'e', '+', '-'] do begin
          if (FCurrent = '.') and (IsE or IsPM or IsD) then break;
          if IsPM and (FCurrent in ['+', '-', '.']) then break;
          if IsE and not (FCurrent in ['+', '-', '0'..'9']) then break;
          if FCurrent in ['E', 'e'] then IsE := true;
          if FCurrent in ['+', '-'] then
            if IsE then IsPM := true
            else break;

          N += FCurrent;
          Next;
        end;

        if not TryStrToFloat(N, Nf, TopazConvertFormatSettings) then
          RaiseInvalidNumErr;
      end;
    end;
    else raise ETopazLexerError.Create(SP, FPosition, secExpected, ['DIGIT', IfThen(FCurrent = #0, 'EOF', FCurrent)]);
  end;

  if AIsChar and (K = stkFloat) then
    raise ETopazLexerError.Create(SP, FPosition, secExpected, ['ORDINAL', N]);

  if AIsChar then K := stkChar;

  FTokens.Add(TTopazSourceToken.Create(K, N, SP, FPosition));
end;

procedure TTopazSourceLexer.ConsumePreprocessor;
var
  Str: TTopazSourceString = '';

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
    while not (FCurrent in [#0, '|']) do begin
      if FCurrent = '\' then begin
        Next;
        if FCurrent = #0 then break;
      end;
      Next;
    end;
    if FCurrent <> '|' then RaiseInvalidPrep;
    Next;
  end;

  function ReadDirectiveExpression: TTopazSourceString;
  var
    Quote: TTopazSourceChar;
  begin
    Result := '';
    while not (FCurrent in ['~', '|', #0]) do begin
      if FCurrent in [#39, '"'] then begin
        Quote := FCurrent;
        Result += FCurrent;
        Next;
        while (FCurrent <> #0) and (FCurrent <> Quote) do begin
          if (Quote = '"') and (FCurrent = '\') then begin
            Result += FCurrent;
            Next;
            if FCurrent = #0 then RaiseInvalidPrep;
          end;
          Result += FCurrent;
          Next;
        end;
        if FCurrent <> Quote then RaiseInvalidPrep;
      end;
      Result += FCurrent;
      Next;
    end;
  end;

  procedure LDefine;
  var
    I: SizeInt;
    Name, Value: TTopazSourceString;
    PNames: TTopazStringArrayWrapper;
    FDef: TTopazSourceDefineItem;
    DefinedValue: TTopazSourceDefineItemValue;
  begin
    SkipWhitespaces;
    Name := TopazUpperCase(ReadIdentifier);
    Value := '';
    SkipWhitespaces;

    if Name = '' then RaiseInvalidPrep;
    if FCurrent in ['~', '|'] then begin
      SkipComment;
      FData.AddDefine(Name, TTopazSourceDefineItemValue.Create);
    end
    else if FCurrent = ':' then begin
      Next;

      if FCurrent <> '=' then
        RaiseInvalidPrep;

      Next;
      SkipWhitespaces;

      Value := ReadDirectiveExpression;
      SkipComment;
      DefinedValue := FData.Evaluate(Value);
      if DefinedValue.Kind = vkUndefined then RaiseInvalidPrep;
      FData.AddDefine(Name, DefinedValue);
    end else if FCurrent = '(' then begin
      Next;
      PNames.Reset;

      while not (FCurrent in [')', '~', '|', #0]) do begin
        SkipWhitespaces;
        Value := TopazUpperCase(ReadIdentifier);
        SkipWhitespaces;

        for I := 0 to PNames.Size - 1 do
          if PNames[I] = Value then
            RaiseInvalidPrep;

        if Value = '' then RaiseInvalidPrep;

        PNames.Add(Value);

        if FCurrent = ',' then begin
          Next;
          SkipWhitespaces;
          if FCurrent = ')' then RaiseInvalidPrep;
        end else if FCurrent <> ')' then
          RaiseInvalidPrep;
      end;

      if FCurrent <> ')' then RaiseInvalidPrep;

      Next;
      SkipWhitespaces;

      if FCurrent <> ':' then RaiseInvalidPrep;

      Next;

      if FCurrent <> '=' then RaiseInvalidPrep;

      Next;
      SkipWhitespaces;
      Value := ReadDirectiveExpression;

      SkipComment;

      FDef := TTopazSourceDefineItem.Create(Name, TTopazSourceDefineItemValue.Create);
      FDef.FParams := Copy(PNames.FData);
      FDef.FBody := FData.Parse(Value);

      if not Assigned(FDef.FBody) then begin
        FDef.Free;
        RaiseInvalidPrep;
      end;
      if not FData.SetDefine(Name, FDef) then
        FDef.Free;
    end else RaiseInvalidPrep;
  end;

  procedure LUndefine;
  var
    Name: TTopazSourceString;
  begin
    SkipWhitespaces;
    Name := TopazUpperCase(ReadIdentifier);
    SkipWhitespaces;

    case Name of
      'DEF', 'NDEF', '': RaiseInvalidPrep;
      else FData.Undefine(Name);
    end;

    SkipWhitespaces;
    SkipComment;
  end;

  procedure LValue;
  var
    SPos, EPos: TTopazSourcePosition;
    ValCode: TTopazSourceString = '';
    ValEv: TTopazSourceDefineItemValue;
  begin
    SPos := FPosition;
    SkipWhitespaces;

    ValCode := ReadDirectiveExpression;

    EPos := FPosition;
    SkipComment;

    ValEv := FData.Evaluate(ValCode);
    case ValEv.Kind of
      vkInteger:
        FTokens.Add(TTopazSourceToken.Create(stkInteger, ValEv.AsString, SPos, EPos));
      vkDouble:
        FTokens.Add(TTopazSourceToken.Create(stkFloat, ValEv.AsString, SPos, EPos));
      vkString:
        FTokens.Add(TTopazSourceToken.Create(stkString, ValEv.AsString, SPos, EPos));
      vkBoolean:
        FTokens.Add(TTopazSourceToken.Create(specialize IfThen<TTopazSourceTokenKind>(ValEv.AsBoolean, stkTrue, stkFalse), ValEv.AsString, SPos, EPos));
      else RaiseInvalidPrep;
    end;
  end;

  procedure LIf;
  var
    Expr: TTopazSourceString;
    Value: TTopazSourceDefineItemValue;
    Parent: Boolean;
    N: SizeInt;
  begin
    Parent := PreprocessorActive;
    SkipWhitespaces;
    Expr := ReadDirectiveExpression;
    SkipComment;
    N := Length(FConditions);
    SetLength(FConditions, N + 1);
    FConditions[N].ParentActive := Parent;
    FConditions[N].BranchActive := False;
    FConditions[N].ElseSeen := False;
    if Parent then begin
      Value := FData.Evaluate(Expr);
      if Value.Kind = vkUndefined then RaiseInvalidPrep;
      FConditions[N].BranchActive := Value.AsBoolean;
    end;
    FConditions[N].BranchTaken := FConditions[N].BranchActive;
  end;

  procedure LElse;
  var
    N: SizeInt;
    Expr: TTopazSourceString;
    Value: TTopazSourceDefineItemValue;
    Wanted: Boolean;
  begin
    N := High(FConditions);
    if (N < 0) or FConditions[N].ElseSeen then RaiseInvalidPrep;
    SkipWhitespaces;
    Wanted := FConditions[N].ParentActive and not FConditions[N].BranchTaken;

    if not (FCurrent in ['~', '|']) then begin
      if TopazUpperCase(ReadIdentifier) <> 'IF' then RaiseInvalidPrep;
      SkipWhitespaces;
      Expr := ReadDirectiveExpression;
      SkipComment;
      FConditions[N].BranchActive := False;
      if Wanted then begin
        Value := FData.Evaluate(Expr);
        if Value.Kind = vkUndefined then RaiseInvalidPrep;
        FConditions[N].BranchActive := Value.AsBoolean;
        FConditions[N].BranchTaken := Value.AsBoolean;
      end;
      exit;
    end;

    SkipComment;
    FConditions[N].ElseSeen := True;
    FConditions[N].BranchActive := Wanted;
  end;

  procedure LEnd;
  begin
    if Length(FConditions) = 0 then RaiseInvalidPrep;
    SkipWhitespaces;
    if not (FCurrent in ['~', '|']) then RaiseInvalidPrep;
    SkipComment;
    SetLength(FConditions, Length(FConditions) - 1);
  end;

  procedure LWarning;
  var
    Msg: TTopazSourceString = '';
  begin
    SkipWhitespaces;

    while not (FCurrent in ['~', '|', #0]) do begin
      Msg += FCurrent;
      Next;
    end;

    SkipWhitespaces;
    SkipComment;

    FData.SendMessage(hdWarning, Msg);
  end;

  procedure LError;
  var
    SPos: TTopazSourcePosition;
    Msg: TTopazSourceString = '';
  begin
    SPos := FPosition;
    SPos.Index -= 1;
    SkipWhitespaces;

    while not (FCurrent in ['~', '|', #0]) do begin
      Msg += FCurrent;
      Next;
    end;

    SkipWhitespaces;
    SkipComment;

    raise ETopazLexerError.Create(SPos, FPosition, secCustom, [Msg]);
  end;

var
  BPos: TTopazSourcePosition;
begin
  BPos := FPosition;
  Next;

  if FCurrent = '!' then begin // breakpoint: |!
    if PreprocessorActive then
      FTokens.Add(TTopazSourceToken.Create(stkBreakpoint, '', BPos, FPosition));
    Next;
    exit;
  end;

  SkipWhitespaces;
  Str := TopazUpperCase(ReadIdentifier);

  if not PreprocessorActive and not (Str = 'IF') and
    not (Str = 'ELSE') and not (Str = 'END') then begin
    SkipComment;
    exit;
  end;

  if not Assigned(FData) then RaiseInvalidPrep;
  case Str of
    'DEF', 'DEFINE': LDefine;
    'NDEF', 'UNDEFINE': LUndefine;
    'VAL', 'VALUE': LValue;
    'IF': LIf;
    'ELSE': LElse;
    'END': LEnd;
    'WARN', 'WARNING': LWarning;
    'FATAL', 'ERROR': LError;
    else RaiseInvalidPrep;
  end;
end;

function TTopazSourceLexer.Tokenize(ALimit: Int64): TTopazSourceTokenArray;
var
  Pos: TTopazSourcePosition;
  IsLimit, ExtraStopped: boolean;

  procedure AddToken(const AKind: TTopazSourceTokenKind; const ATerm: TTopazSourceString); inline;
  begin
    FTokens.Add(TTopazSourceToken.Create(AKind, ATerm, Pos, FPosition));
  end;

begin
  IsLimit := ALimit > 0;
  ExtraStopped := false;
  FTokens.Clear;

  while (FCurrent <> #0) and (not IsLimit or (IsLimit and (ALimit > 0))) do begin
    Pos := FPosition;

    if not PreprocessorActive and (FCurrent <> '|') then begin
      SkipInactiveCode;
      continue;
    end;

    if FCurrent in FExtraStopChars then begin
      ExtraStopped := true;
      break;
    end;

    case FCurrent of
      #9..#13, #32, #133, #160, #5760, #8192..#8202, #8232, #8233,
      #8239, #8287, #12288: Next; // whitespace
      '/': begin
        Next;

        case FCurrent of
          '/':
            SkipSingleComment;
          '=': begin
            AddToken(stkDivEqual, '/=');
            Next;
          end;
          else AddToken(stkDivR, '/');
        end;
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
          Pos := FPosition;
          Next;

          raise ETopazLexerError.Create(Pos, FPosition, secIllegalChar, [FCurrent]);
        end;
      end;
    end;

    if IsLimit then Dec(ALimit);
  end;

  if (FCurrent = #0) and (Length(FConditions) > 0) then
    raise ETopazLexerError.Create(FPosition, FPosition, secInvalidPreprocessor, []);

  if ExtraStopped or (not IsLimit) or (FCurrent = #0) then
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
begin
  Result := NextToken;
  Dec(FNextTokenPos);
end;

function TTopazSourceLexer.TokensAvailable: Boolean;
begin
  Result := (FCurrent <> #0) or ((FNextTokenPos < Length(FNextTokens)) and
    (FNextTokens[FNextTokenPos].Kind <> stkEOF));
end;

end.
