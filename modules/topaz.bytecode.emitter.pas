{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Byte Code Parser, Resolver & Emitter
}

unit Topaz.ByteCode.Emitter;

{$mode objfpc}{$H+}{$Q-}{$R-}
{$modeswitch advancedrecords}
{$WARN 6058 off : Call to subroutine "$1" marked as inline is not inlined}

interface

uses
  Classes, SysUtils, Math,
  Topaz.Parser.Common, Topaz.Parser.Expressions, Topaz.Parser.Statements,
  Topaz.SourceUtils, Topaz.FastContainers, Topaz.ErrorCodes, Topaz.Lexer,
  Topaz.ByteCode.Operators, Topaz.ByteCode.Types, Topaz.ErrorMessages, Topaz.Assembly;

type

  TTopazXParserAnalyzeTokenEvent = procedure (constref AToken: TTopazSourceToken) of object;

  { TTopazXParser }

  TTopazXParser = class
  public type
    TTopazParserBinaryOperation = function: TTopazExpression of object;
  private
    FOnTokenAnalysis: TTopazXParserAnalyzeTokenEvent;
    FVM: TTopazVirtualMachineBase;
    FCurrent, FPrevious: TTopazSourceToken;
    FLexer: TTopazSourceLexer;
    FHasError: Boolean;
    FLastDoc: TTopazSourceString;
    FLastAttributes: TTopazAttributeExpressions;
    FInGenerator: Boolean;

    procedure Next;
    function AsmBlockStatements(const AStart: TTopazSourcePosition; ASkip: SizeInt;
      AIsFunction: Boolean; ADeclaration: TTopazStatement): TTopazStatements;
    procedure Skip;
    procedure UpdateLastDoc;
    function Match(AKinds: TTopazSourceTokenKinds; const AMove: Boolean = True): Boolean;
    function Check(const AKind: TTopazSourceTokenKind): Boolean; inline;
    procedure Expect(const AKind: TTopazSourceTokenKind);
    procedure ProcessAttributes(out AStmt: TTopazStatement; AOnlyAttr: Boolean = False);
    procedure CheckNilCondition(const AExpr: TTopazExpression);
    procedure ParseEventPrototype(out AProto: TTopazFunctionPrototypeDecl;
      AAllowArrow: Boolean = False);

    function StmtBlock(AOptionalEnd: Boolean = False): TTopazStatements;
    function StmtDeclaration(const ASemicolon: Boolean = True): TTopazStatement;
    function StmtVarConst(const AIsConst: Boolean = False): TTopazStatement;
    function StmtFunc(AProtoOnly: Boolean = False): TTopazStatement;
    function StmtType: TTopazStatement;
    function StmtExpression(const ASemicolon: Boolean = True): TTopazStatement;
    function StmtProperty: TTopazStatement;
    function StmtExtension: TTopazStatement;
    function IsExtensionStart: Boolean;
    function StmtIf: TTopazStatement;
    function StmtLoopControl: TTopazStatement;
    function StmtFor: TTopazStatement;
    function StmtRepeat: TTopazStatement;
    function StmtWhile: TTopazStatement;
    function StmtTry: TTopazStatement;
    function StmtRaise: TTopazStatement;
    function StmtExit: TTopazStatement;
    function StmtYield: TTopazStatement;
    function StmtUse: TTopazStatement;
    function StmtCase: TTopazStatement;
    function StmtAsm: TTopazStatement;

    function ElmtExpression(const AWithAsgn: Boolean = True;
      const ATypeDeclAsgn: Boolean = False; AArraySpreads: Boolean = False): TTopazExpression;
    function ElmtExpressions(const AWithAsgn: Boolean = True;
      const ATokensStop: TTopazSourceTokenKinds = [];
      AArraySpreads: Boolean = False; AAllowNamed: Boolean = True): TTopazExpression;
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
    function ElmtTypeDecl: TTopazExpression;
    function ElmtInline: TTopazExpression;
    function ElmtEvent: TTopazExpression;
  protected
    procedure AnalyzeUnusedCodeEvent(constref AToken: TTopazSourceToken);
  public
    constructor Create(AVM: TTopazVirtualMachineBase);
    destructor Destroy; override;

    procedure Parse(const AFileName, ASource: TTopazSourceString;
      out AStatements: TTopazStatements; out AError: TTopazExceptionInfo;
      ARaiseOnError: Boolean = False);

    property Current: TTopazSourceToken read FCurrent;
    property HasError: Boolean read FHasError;

    property OnTokenAnalysis: TTopazXParserAnalyzeTokenEvent read FOnTokenAnalysis write FOnTokenAnalysis;
  end;

  TTopazXResolverMap = specialize TTopazHashMap<TTopazSourceString, Boolean, TTopazHashMapStringFunction>;
  TTopazXResolverList = specialize TTopazObjectList<TTopazXResolverMap>;

  { TTopazXResolver }

  TTopazXResolver = class(TTopazVisitor)
  private
    FParser: TTopazXParser;
    FScopes: TTopazXResolverList;
    FLoops: SizeInt;
    FFuncReturns: array of Boolean;
    FFuncGenerators: array of Boolean;
  protected
    procedure StartScope; inline;
    procedure EndScope; inline;
    procedure StartFunction(AReturns, AGenerator: Boolean); inline;
    procedure EndFunction; inline;

    function ResolveLocalElement(const AToken: TTopazSourceToken): SizeInt;
    procedure DeclareElement(const AToken: TTopazSourceToken);
    procedure DefineElement(const AToken: TTopazSourceToken);
  public
    constructor Create(const AParser: TTopazXParser);
    destructor Destroy; override;

    procedure Visit(AStmt: TTopazStatement; const AKind: TTopazStatementKind; const AThread: TThread = nil); override; overload;
    function Visit(AExpr: TTopazExpression; const AKind: TTopazExpressionKind; const AThread: TThread = nil): Pointer; override; overload;

    procedure Resolve(const AStmts: TTopazStatements; const AThread: TThread); overload;
    procedure Resolve(const AStmt: TTopazStatement; const AThread: TThread); overload;
    procedure Resolve(const AExpr: TTopazExpression; const AThread: TThread); overload;

    property Parser: TTopazXParser read FParser write FParser;
  end;

  TTopazXEmitter = class;

  { TTopazXEmitterNames }

  TTopazXEmitterNames = class(specialize TTopazHashMap<UInt32, TTopazSourceString, TTopazHashMapUInt32Function>)
  public
    function AddName(const AName: TTopazSourceString): UInt32;
  end;

  TTopazXEmitterRegisters = array of Boolean;
  TTopazXEmitterUsedRegisters = array of UInt32;

  { TTopazXEmitterStateLocal }

  TTopazXEmitterStateLocal = record
  public
    ID: UInt16;
    Depth: UInt16;
    HashName: UInt32;
    UsedCount: SizeInt;
  end;

  PTopazXEmitterStateLocal = ^TTopazXEmitterStateLocal;
  TTopazXEmitterStateLocalArray = array of TTopazXEmitterStateLocal;

  { TTopazXEmitterStateLocals }

  TTopazXEmitterStateLocals = record
  public
    Emitter: TTopazXEmitter;
    List: TTopazXEmitterStateLocalArray;
    Depth: UInt16;
  public
    procedure AddLocal(constref ALocal: TTopazXEmitterStateLocal);
    function FindLocal(AHash: UInt32): PTopazXEmitterStateLocal;
  end;

  TTopazXEmitterLocalsStackSnapshot = array of TTopazXEmitterStateLocals;

  { TTopazXEmitterState }

  TTopazXEmitterState = record
  public
    Emitter: TTopazXEmitter;
    Code: TTopazXRuntimeCode;
    Registers: TTopazXEmitterRegisters;
    UsedRegisters: TTopazXEmitterUsedRegisters;
    LocalsStack: TTopazXEmitterLocalsStackSnapshot;
    ActiveFinalizers: array of TTopazBlockStatement;
    JumpOffset: SizeInt;
    AsArgument: array of Boolean;
    PrevPos: TTopazSourcePosition;
    ModuleID: UInt32;
    DataEx: UInt8;
    FuncDepth: SizeInt;
    ReturnsValue: array of Boolean;
    LoopFrames, LoopFinalizers: array of SizeInt;
    LoopBase: SizeInt;
    LoopBreaks, LoopContinues: array of array of SizeInt;
  public
    procedure Init(const AEmitter: TTopazXEmitter);

    procedure BeginLoop;
    procedure EndLoop(ABreakTarget, AContinueTarget: SizeInt);

    procedure AddVirtualCode(constref ACode: TTopazXVirtualCode);
    procedure ClearUsedRegisters;
    function FindLocal(AHashName: UInt32): PTopazXEmitterStateLocal;

    procedure PushStoredAsArgument(AValue: Boolean);
    procedure PopStoredAsArgument;
    function IsStoredAsArgument: Boolean;

    procedure PushStackFrame;
    procedure PopStackFrame;
  end;

  TTopazXEmitterLocalsStackSnapshots = class(specialize TTopazXIdentifiersMap<TTopazXEmitterLocalsStackSnapshot>);

  { TTopazXUsePartDescriptor }

  TTopazXUsePartDescriptor = record
    Kind: TTopazUseStatementPartKind;
    Position: TTopazSourcePosition;
    Namespace: array of UnicodeString;
    Path: UnicodeString;
    Names: array of UInt32;
    Aliases: array of UInt32;
    ImportAll: Boolean;
  end;

  { TTopazXUseDescriptor }

  TTopazXUseDescriptor = record
    Parts: array of TTopazXUsePartDescriptor;
  end;

  TTopazXEmitterUses = array of TTopazXUseDescriptor;

  { TTopazXEmitterExpressionResult }

  TTopazXEmitterExpressionResult = record
  public
    Value: UInt32;
    Mode: TTopazXVirtualInstructionMode;
  end;

  TTopazXEmitterExpressionAnalysis = function (const AExpr: TTopazExpression;
    var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult of object;
  TTopazXEmitterStatementAnalysis = procedure (const AStmt: TTopazStatement;
    var AState: TTopazXEmitterState) of object;

  TTopazXKernelHelper = record
    Module, NameHash: UInt32;
    Declaration: TTopazFuncDeclStatement;
    Adopted: Boolean;
  end;

  { TTopazXEmitter }

  TTopazXEmitter = class
  public const
    DATAEX_STORE_SELF_ARG = 1;
  private
    FNames: TTopazXEmitterNames;
    FViaFeatures: array of UInt32;
    FStoredStrings: array of PTopazSourceString;
    FSourceFiles: array of TTopazSourcePosition;
    FPositionTables: array of record
      Code: TTopazXRuntimeCode;
      Marks: array of record
        Index: SizeInt;
        Line, Column, FileID: UInt32;
      end;
    end;
    FAttributeTemplates: array of TObject;
    FModuleLocalsStacks: TTopazXEmitterLocalsStackSnapshots;
    FUses: TTopazXEmitterUses;
    FVM: TTopazVirtualMachineBase;
    FKernelHelpers: array of TTopazXKernelHelper;
    FKernelNative: Boolean;
    FAsmLabels, FAsmJumps: array of record
      ID, Position: SizeInt;
    end;

    function EmitAsmStatement(AExpr: TTopazExpression;
      var AState: TTopazXEmitterState): Boolean;
    function KernelSymbol(AHash, AModuleID: UInt32): TObject;
    procedure RegisterKernelHelper(ADeclaration: TTopazFuncDeclStatement;
      AModuleID: UInt32);
    procedure InitInternalNames;
    function FindUseDescriptor(const ADescriptor: TTopazXUseDescriptor): SizeInt;
    function AttributeConstant(AExpr: TTopazExpression): Pointer;
    function InternAttributeValue(AValue: Pointer): Pointer;
    function CreateCustomAttribute(AAttr: TTopazAttributeExpression;
      AModuleID: UInt32; ATarget: TTopazElementAttributeTarget): TObject;
  public
    procedure AdoptKernelHelpers(AStatements: TTopazStatements);
    function KernelConstant(const AName: TTopazSourceString;
      AModuleID: UInt32): Pointer;
    function KernelFunction(const AName: TTopazSourceString; AModuleID: UInt32;
      out ADeclaration: TTopazFuncDeclStatement; out ADeclarationModule: UInt32;
      out AIntrinsic: UnicodeString): Boolean;
    property KernelNative: Boolean read FKernelNative;
    procedure UpdateVirtualCodeBreakpoint(var AVirtualCode: TTopazXVirtualCode;
      const AElement: TTopazAbstractElement); inline;
    function GetAvailableRegistry(const AElement: TTopazAbstractElement;
      var AState: TTopazXEmitterState): UInt32;
    function GetVarConstID(ATerm: TTopazSourceString;
      var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
    procedure AnalyzeDocPos(APos: TTopazSourcePosition;
      var AState: TTopazXEmitterState); inline;
    procedure AnalyzeDocComment(ASDoc: TTopazSourceString; AName: UInt32;
      var AState: TTopazXEmitterState); inline;
    function IsLocalSmaller(const A, B: TTopazXEmitterStateLocal;
      const AParams: array of Pointer): Boolean;
    procedure HandleDuplicatedTypes(AStmt: TTopazStatement;
      ATypeID, AModuleID: UInt32; AName: TTopazSourceString); inline;
    function DeclareRange(const AName: UnicodeString;
      ARange: TTopazTypeDeclRangeExpression; AModuleID: UInt32): UnicodeString;
    function ParamDefault(AExpr: TTopazExpression; AElement: TTopazAbstractElement): Pointer;
    function GetType(ATypeExpr: TTopazExpression; AModuleID: UInt32): UInt32; inline;
    function GetInternalType(ATypeExpr: TTopazExpression; AModuleID: UInt32): Pointer; inline;
    function GetStringLiteral(AValue: TTopazSourceString): PtrUInt; inline;
    function EvaluateExpression(AValue: TTopazExpression): TValueSign; inline;
    function CompileFunction(AFunc: TTopazFuncDeclStatement;
      AModuleID: UInt32): TObject;
    function CompilePropertyAccessor(AProperty: TTopazPropertyDeclStatement;
      AGetter: Boolean; AModuleID: UInt32): TObject;
    function AnalyzeEventPrototype(AProto: TTopazFunctionPrototypeDecl;
      AModuleID: UInt32; AElement: TTopazAbstractElement): TTopazFunctionPrototype;
  protected
    FExpressionAnalysisTable: array[TTopazExpressionKind] of TTopazXEmitterExpressionAnalysis;
    FStatementAnalysisTable: array[TTopazStatementKind] of TTopazXEmitterStatementAnalysis;

    function AnalyzeExpression(const AExpr: TTopazExpression;
      var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
    function AnalyzeLiteralExpression(const AExpr: TTopazExpression;
      var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
    function AnalyzeRangeExpression(const AExpr: TTopazExpression;
      var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
    function AnalyzeVarConstExpression(const AExpr: TTopazExpression;
      var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
    function AnalyzeSelfExpression(const AExpr: TTopazExpression;
      var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
    function AnalyzeUnaryExpression(const AExpr: TTopazExpression;
      var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
    function AnalyzeNilCoalescingExpression(const AExpr: TTopazExpression;
      var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
    function AnalyzeBinaryExpression(const AExpr: TTopazExpression;
      var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
    function AnalyzeInlineIfExpression(const AExpr: TTopazExpression;
      var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
    function AnalyzeAssignmentExpression(const AExpr: TTopazExpression;
      var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
    function AnalyzeComplexAssignmentExpression(const AExpr: TTopazExpression;
      var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
    function AnalyzeListExpression(const AExpr: TTopazExpression;
      var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
    function AnalyzeMapExpression(const AExpr: TTopazExpression;
      var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
    function AnalyzeEnhancedStringExpression(const AExpr: TTopazExpression;
      var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
    function AnalyzeCallExpression(const AExpr: TTopazExpression;
      var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
    function AnalyzeRetrieveExpression(const AExpr: TTopazExpression;
      var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
    function AnalyzeRefExpression(const AExpr: TTopazExpression;
      var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
    function AnalyzeEventExpression(const AExpr: TTopazExpression;
      var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;

    procedure AnalyzeStatement(const AStmt: TTopazStatement;
      var AState: TTopazXEmitterState);
    function EmitNativeLoop(const AStmt: TTopazStatement;
      var AState: TTopazXEmitterState): SizeInt;
    procedure AnalyzeExpressionStatement(const AStmt: TTopazStatement;
      var AState: TTopazXEmitterState);
    procedure AnalyzePackStatement(const AStmt: TTopazStatement;
      var AState: TTopazXEmitterState);
    procedure AnalyzeFinalizer(const AStmt: TTopazBlockStatement;
      var AState: TTopazXEmitterState);
    procedure AnalyzeBlockAndSyncStatement(const AStmt: TTopazStatement;
      var AState: TTopazXEmitterState);
    procedure AnalyzeReturnStatement(const AStmt: TTopazStatement;
      var AState: TTopazXEmitterState);
    procedure AnalyzeYieldStatement(const AStmt: TTopazStatement;
      var AState: TTopazXEmitterState);
    procedure AnalyzeIfStatement(const AStmt: TTopazStatement;
      var AState: TTopazXEmitterState);
    procedure AnalyzeCaseStatement(const AStmt: TTopazStatement;
      var AState: TTopazXEmitterState);
    procedure AnalyzeLoopControlStatement(const AStmt: TTopazStatement;
      var AState: TTopazXEmitterState);
    procedure AnalyzeWhileStatement(const AStmt: TTopazStatement;
      var AState: TTopazXEmitterState);
    procedure AnalyzeRepeatStatement(const AStmt: TTopazStatement;
      var AState: TTopazXEmitterState);
    procedure AnalyzeTryStatement(const AStmt: TTopazStatement;
      var AState: TTopazXEmitterState);
    procedure AnalyzeRaiseStatement(const AStmt: TTopazStatement;
      var AState: TTopazXEmitterState);
    procedure AnalyzeForStatement(const AStmt: TTopazStatement;
      var AState: TTopazXEmitterState);
    procedure AnalyzeVarConstDeclStatement(const AStmt: TTopazStatement;
      var AState: TTopazXEmitterState);
    procedure AnalyzeFuncDeclStatement(const AStmt: TTopazStatement;
      var AState: TTopazXEmitterState);
    procedure AnalyzeBasicTypeDeclStatement(const AStmt: TTopazStatement;
      var AState: TTopazXEmitterState);
    procedure AnalyzeAttributeDeclStatement(const AStmt: TTopazStatement;
      var AState: TTopazXEmitterState);
    procedure EmitRecordMember(AStatement: TTopazStatement; out
      ACode: TTopazXRuntimeCode; AModuleID: UInt32);
    procedure AnalyzeRecordUnionDeclStatement(const AStmt: TTopazStatement;
      var AState: TTopazXEmitterState);
    function PreImportTypes(const APart: TTopazXUsePartDescriptor; AModuleID: UInt32): Boolean;
    procedure AnalyzeEnumDeclStatement(const AStmt: TTopazStatement;
      var AState: TTopazXEmitterState);
    procedure AnalyzeExtensionDeclStatement(const AStmt: TTopazStatement;
      var AState: TTopazXEmitterState);
    procedure AnalyzeFeatureDeclStatement(const AStmt: TTopazStatement;
      var AState: TTopazXEmitterState);
    procedure AnalyzeComponentDeclStatement(const AStmt: TTopazStatement;
      var AState: TTopazXEmitterState);
    procedure AnalyzeUseDeclStatement(const AStmt: TTopazStatement;
      var AState: TTopazXEmitterState);

    procedure InitTables;
    function SourceFileID(const APos: TTopazSourcePosition): UInt32;
    procedure OptimizeByteCode(var ACode: TTopazXRuntimeCode);
  public
    constructor Create(AVM: TTopazVirtualMachineBase);
    destructor Destroy; override;

    procedure Emit(AStatement: TTopazStatement; out ACode: TTopazXRuntimeCode;
      AModuleID: UInt32 = 0);
    procedure ExecuteUse(AUseID, AModuleID: UInt32; AImportScope: TObject);
    function GetName(AHash: UInt32): TTopazSourceString; inline;
    function FindSourcePosition(const ACode: TTopazXRuntimeCode; AIndex: SizeInt;
      out APos: TTopazSourcePosition): Boolean;
    function AddViaFeature(AHash: UInt32): UInt16;
    function ViaFeatureHash(AIndex: UInt16): UInt32;

    property VM: TTopazVirtualMachineBase read FVM;
    property Names: TTopazXEmitterNames read FNames;
  end;

var // For literals and operators. Treat as const!
  TopazInbuiltBasicHashes: array[TTopazObjectKind] of UInt32;
  TopazBasicHashResult: UInt32 = 0;
  TopazBasicHashAutoMap: UInt32 = 0;
  TopazBasicHashVarArgs: UInt32 = 0;
  TopazBasicHashMapArgs: UInt32 = 0;
  TopazBasicHashMapArgsINTERNAL: UInt32 = 0;
  TopazBasicHashVarArgsIDENTIFIER: UInt32 = 0;
  TopazBasicHashMapArgsIDENTIFIER: UInt32 = 0;
  TopazBasicHashSelf: UInt32 = 0;

function Hash(const AText: TTopazSourceString): UInt32; inline;
function IsBuiltInType(const AName: TTopazSourceString): Boolean;

implementation

uses Topaz.NativesAPI, Topaz.ByteCode.GC, Topaz.ByteCode.Interpreter,
  Topaz.GPU, Topaz.JIT;

type
  TTopazStringListBI = class(TTopazStringList)
  public
    function BICompareStr(const A, B: TTopazSourceString; const AParams: array of Pointer): Boolean;
  end;

var
  BuildInTypes: TTopazStringListBI;
  InternalNames: array[0..2] of TTopazSourceString = ('RESULT', 'VARARGS', 'MAPARGS');

function TTopazStringListBI.BICompareStr(const A, B: TTopazSourceString; const AParams: array of Pointer): Boolean;
begin
  Result := UnicodeCompareStr(A, B) < 1;
end;

function CompareUStr(const A, B: TTopazSourceString): TValueSign;
begin
  Result := UnicodeCompareSign(A, B);
end;

procedure InitBuiltInTypes;
var
  nameslist: TTopazDefaultSourceStringArray;
begin
  BuildInTypes := TTopazStringListBI.Create();

  nameslist := TTopazDefaultSourceStringArray.Create(
    'SYSTEM', 'TTYPEINFO', 'SELF',

    'POINTER', 'TINYINTEGER', 'TINYNATURAL', 'SMALLINTEGER', 'SMALLNATURAL', 'INTEGER', 'NATURAL',
    'LONGINTEGER', 'LONGNATURAL', 'SINGLE', 'DOUBLE', 'CURRENCY', 'BOOLEAN', 'CHAR',
    'WIDECHAR', 'ANSISTRING', 'WIDESTRING', 'RAWBYTESTRING', 'UNICODESTRING',
    'CSTRING', 'CWIDESTRING', 'DELEGATE',

    'STRING', 'IOSTRING', 'UNICODECHAR',

    'OBJECT', 'AUTO', 'EXCEPTION', 'ATTRIBUTE', 'GENERATOR'
  );
  TTopazArraySorter.specialize Sort<TTopazSourceString>(nameslist, @BuildInTypes.BICompareStr, []);
  BuildInTypes.SetArray(nameslist);

  TopazInbuiltBasicHashes[okNone] := Hash('');
  TopazInbuiltBasicHashes[okReference] := Hash('REFERENCE');
  TopazInbuiltBasicHashes[okInstance] := Hash('INSTANCE');
  TopazInbuiltBasicHashes[okEvent] := Hash('EVENT');
  TopazInbuiltBasicHashes[okProperty] := Hash('PROPERTY');
  TopazInbuiltBasicHashes[okFunctionOverloads] := Hash('!FUNCTIONOVERLOADS');
  TopazInbuiltBasicHashes[okPointer] := Hash('POINTER');
  TopazInbuiltBasicHashes[okByte] := Hash('TINYNATURAL');
  TopazInbuiltBasicHashes[okWord] := Hash('SMALLNATURAL');
  TopazInbuiltBasicHashes[okLongWord] := Hash('NATURAL');
  TopazInbuiltBasicHashes[okQWord] := Hash('LONGNATURAL');
  TopazInbuiltBasicHashes[okShortInt] := Hash('TINYINTEGER');
  TopazInbuiltBasicHashes[okSmallInt] := Hash('SMALLINTEGER');
  TopazInbuiltBasicHashes[okLongInt] := Hash('INTEGER');
  TopazInbuiltBasicHashes[okInt64] := Hash('LONGINTEGER');
  TopazInbuiltBasicHashes[okSingle] := Hash('SINGLE');
  TopazInbuiltBasicHashes[okDouble] := Hash('DOUBLE');
  TopazInbuiltBasicHashes[okCurrency] := Hash('CURRENCY');
  TopazInbuiltBasicHashes[okBoolean] := Hash('BOOLEAN');
  TopazInbuiltBasicHashes[okChar] := Hash('CHAR');
  TopazInbuiltBasicHashes[okWideChar] := Hash('WIDECHAR');
  TopazInbuiltBasicHashes[okAnsiString] := Hash('STRING');
  TopazInbuiltBasicHashes[okWideString] := Hash('WIDESTRING');
  TopazInbuiltBasicHashes[okRawByteString] := Hash('RAWBYTESTRING');
  TopazInbuiltBasicHashes[okUnicodeString] := Hash('UNICODESTRING');
  TopazInbuiltBasicHashes[okPChar] := Hash('CSTRING');
  TopazInbuiltBasicHashes[okPWideChar] := Hash('CWIDESTRING');
  TopazInbuiltBasicHashes[okEnum] := Hash('ENUM');
  TopazInbuiltBasicHashes[okRange] := Hash('RANGE');
  TopazInbuiltBasicHashes[okRecord] := Hash('RECORD');
  TopazInbuiltBasicHashes[okUnion] := Hash('UNION');
  TopazInbuiltBasicHashes[okArray] := Hash('ARRAY');
  TopazInbuiltBasicHashes[okMap] := Hash('MAP');
  TopazInbuiltBasicHashes[okAttribute] := Hash('ATTRIBUTE');
  TopazInbuiltBasicHashes[okType] := Hash('TYPE');
  TopazInbuiltBasicHashes[okMetaType] := Hash('METATYPE');
  TopazInbuiltBasicHashes[okAuto] := Hash('AUTO');
  TopazInbuiltBasicHashes[okTask] := Hash('TASK');
  TopazInbuiltBasicHashes[okGenerator] := Hash('GENERATOR');
  TopazInbuiltBasicHashes[okModule] := Hash('MODULE');
  TopazInbuiltBasicHashes[okProperty] := Hash('!PROPERTY');

  TopazBasicHashResult := Hash('RESULT');
  TopazBasicHashAutoMap := Hash('MAP(AUTO, AUTO)');
  TopazBasicHashVarArgs := Hash('ARRAY(AUTO)');
  TopazBasicHashMapArgs := Hash('MAP(UNICODESTRING, AUTO)');
  TopazBasicHashMapArgsINTERNAL := Hash('!MAPARGS');
  TopazBasicHashVarArgsIDENTIFIER := Hash('VARARGS');
  TopazBasicHashMapArgsIDENTIFIER := Hash('MAPARGS');
  TopazBasicHashSelf := Hash('SELF');
end;

function Hash(const AText: TTopazSourceString): UInt32;
begin
  Result := TTopazHashMapStringFunction.Hash(AText);
end;

function IsBuiltInType(const AName: TTopazSourceString): Boolean;
begin
  Result := BuildInTypes.QuickFind(TopazUpperCase(AName), @CompareUStr) > 0;
end;

{ TTopazXParser }

procedure TTopazXParser.Next;
begin
  FPrevious := FCurrent;
  FCurrent := FLexer.NextToken;

  if Assigned(FOnTokenAnalysis) then
    FOnTokenAnalysis(FCurrent);
end;

procedure TTopazXParser.Skip;
begin
  while not Match([stkEOF, stkNone], False) do begin
    Next;

    if Match([stkSemicolon]) or Match([stkVar, stkConst, stkType, stkExit,
      stkYield,
      stkFunction, stkMethod, stkProperty, stkOperator, stkIf,
      stkFor, stkWhile, stkRepeat, stkUntil, stkTry, stkCase, stkInline,
      stkBreak, stkContinue, stkAsm, stkSynchronized, stkDocComment,
      stkBreakpoint],
      False
    ) then break;
  end;
end;

procedure TTopazXParser.UpdateLastDoc;
begin
  if FCurrent.Kind = stkDocComment then begin
    FLastDoc := FCurrent.Term;
    Next;
  end;
end;

function TTopazXParser.Match(AKinds: TTopazSourceTokenKinds;
  const AMove: Boolean): Boolean;
begin
  Result := False;
  UpdateLastDoc;

  if FCurrent.Kind in AKinds then begin
    if AMove then
      Next;
    exit(True);
  end;
end;

function TTopazXParser.Check(const AKind: TTopazSourceTokenKind): Boolean;
begin
  UpdateLastDoc;

  Result := FCurrent.Kind = AKind;
end;

procedure TTopazXParser.Expect(const AKind: TTopazSourceTokenKind);
begin
  UpdateLastDoc;

  if not Check(AKind) then
    raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos, secExpected, [TTopazSourceString(AKind), TTopazSourceString(FCurrent.Kind)]);

  Next;
end;

procedure TTopazXParser.ProcessAttributes(out AStmt: TTopazStatement; AOnlyAttr
  : Boolean);
var
  i: SizeInt;
  Attr: TTopazAttributeExpression;
  Params: TTopazExpressions;

  procedure CheckAttributeParam(const AID: SizeInt);
  var
    i: SizeInt;
    CName, PName: TTopazSourceString;
  begin
    CName := TopazUpperCase(TTopazAssignmentExpression(Params[AID]).Identifier.Term);

    for i := 0 to Params.Count - 1 do begin
      if i = AID then
        continue;

      if not (Params[i] is TTopazAssignmentExpression) then
        continue;

      PName := TopazUpperCase(TTopazAssignmentExpression(Params[i]).Identifier.Term);

      if CName = PName then
        raise ETopazSyntaxError.Create(Params[i].StartPos, Params[i].EndPos, secDuplicateIdentifier, [CName]);
    end;
  end;

  procedure CheckAttributeValue(const AValue: TTopazExpression);
  var
    j: SizeInt;
    Pack: TTopazPackExpression;
    Root: TTopazExpression;
  begin
    if not Assigned(AValue) then
      raise ETopazSyntaxError.Create(Attr.Name.StartPos, Attr.Name.EndPos,
        secIllegalExpression, []);
    if AValue.UnderNilCondition then
      raise ETopazSyntaxError.Create(AValue.StartPos, AValue.EndPos, secIllegalExpression, []);

    case AValue.Kind of
      ekLiteral, ekVarConst: ;
      ekRetrieve: begin
        Root := AValue;
        while Root.Kind = ekRetrieve do begin
          if Root.UnderNilCondition then
            raise ETopazSyntaxError.Create(Root.StartPos, Root.EndPos, secIllegalExpression, []);
          Root := TTopazRetrieveExpression(Root).Element;
        end;
        if Root.Kind <> ekVarConst then
          raise ETopazSyntaxError.Create(AValue.StartPos, AValue.EndPos, secIllegalExpression, []);
        CheckAttributeValue(Root);
      end;
      ekUnary: begin
        if not (TTopazUnaryExpression(AValue).Operation.Kind in [stkPlus, stkMinus]) then
          raise ETopazSyntaxError.Create(AValue.StartPos, AValue.EndPos, secIllegalExpression, []);
        CheckAttributeValue(TTopazUnaryExpression(AValue).Operand);
      end;
      ekBinary: begin
        if not (TTopazBinaryExpression(AValue).Operation.Kind in
          [stkPlus, stkMinus, stkAsterisk, stkDivR]) then
          raise ETopazSyntaxError.Create(AValue.StartPos, AValue.EndPos, secIllegalExpression, []);
        CheckAttributeValue(TTopazBinaryExpression(AValue).Left);
        CheckAttributeValue(TTopazBinaryExpression(AValue).Right);
      end;
      ekList:
        CheckAttributeValue(TTopazListExpression(AValue).Elements);
      ekMap: begin
        CheckAttributeValue(TTopazMapExpression(AValue).Keys);
        CheckAttributeValue(TTopazMapExpression(AValue).Values);
      end;
      ekPack: begin
        Pack := TTopazPackExpression(AValue);
        for j := 0 to Pack.Elements.Count - 1 do
          CheckAttributeValue(Pack.Elements[j]);
      end;
      else
        raise ETopazSyntaxError.Create(AValue.StartPos, AValue.EndPos, secIllegalExpression, []);
    end;
  end;

  procedure AdjustAttributeParam(const AParam: TTopazAssignmentExpression);
  begin
    if AParam.Operation.Kind <> stkAssign then
      raise ETopazSyntaxError.Create(AParam.StartPos, AParam.EndPos, secInvalidAssignment, []);
    CheckAttributeValue(AParam.Value);
  end;

begin
  AStmt := nil;

  if Assigned(FLastAttributes) then
    FreeAndNil(FLastAttributes);

  FLastAttributes := TTopazAttributeExpressions.Create;

  try
    while Match([stkAt]) do begin
      if not Match(TopazSourceTokenAnyFuncDirectives) then
        Expect(stkIdentifier);

      Attr := TTopazAttributeExpression.Create;
      FPrevious.Term := TopazUpperCase(FPrevious.Term);
      Attr.Name := TTopazVarConstExpression.Create(FPrevious, true);

      try
        while Match([stkDot]) do begin
          Expect(stkIdentifier);
          FPrevious.Term := TopazUpperCase(FPrevious.Term);
          Attr.Name := TTopazRetrieveExpression.Create(Attr.Name, FPrevious);
        end;

        if Match([stkRoundLeft]) then
          if not Match([stkRoundRight]) then begin
            Attr.Params := ElmtExpressions(true, [stkRoundRight]);
            Expect(stkRoundRight);
            Params := TTopazPackExpression(Attr.Params).Elements;

            for i := 0 to Params.Count - 1 do begin
              if (i > 0) and not (Params[i] is TTopazAssignmentExpression) then
                raise ETopazSyntaxError.Create(Params[i].StartPos, Params[i].EndPos, secIllegalExpression, []);

              if Params[i] is TTopazAssignmentExpression then begin
                CheckAttributeParam(i);
                AdjustAttributeParam(TTopazAssignmentExpression(Params[i]));
              end else
                CheckAttributeValue(Params[i]);
            end;
          end;
      except
        on e: Exception do begin
          FreeAndNil(Attr);
          raise;
        end;
      end;

      FLastAttributes.Add(Attr);
    end;

    if not AOnlyAttr then
      AStmt := StmtDeclaration();
  except
    on e: Exception do begin
      if Assigned(FLastAttributes) then
        FreeAndNil(FLastAttributes);
      if Assigned(AStmt) then
        FreeAndNil(AStmt);

      raise;
    end;
  end;
end;

procedure TTopazXParser.CheckNilCondition(const AExpr: TTopazExpression);
begin
  if Assigned(AExpr) and Match([stkNilConditional]) then
    AExpr.UnderNilCondition := True;
end;

procedure TTopazXParser.ParseEventPrototype(out
  AProto: TTopazFunctionPrototypeDecl; AAllowArrow: Boolean);
var
  I: SizeInt;
  Flag: TTopazFunctionPrototypeFlag;
  RTyp: TTopazFunctionPrototypeParamRefType;
  ETyp: TTopazExpression = nil;
  PNames: array of TTopazSourceToken;
  PDefv: TTopazExpression = nil;
begin
  AProto := TTopazFunctionPrototypeDecl.Create;
  try
    while Match([stkAt]) do begin
      Next;

      case TopazUpperCase(FPrevious.Term) of
        'ASYNC':
          Flag := fpfAsync;
        'VARARGS':
          Flag := fpfVariadic;
        'MAPARGS':
          Flag := fpfMappedArgs;
        else raise ETopazSyntaxError.Create(FPrevious.StartPos, FPrevious.EndPos, secIllegalExpression, []);
      end;

      if Flag in AProto.Flags then
        raise ETopazSyntaxError.Create(FPrevious.StartPos, FPrevious.EndPos, secDirectiveExists, [FPrevious.Term]);

      AProto.Flags := AProto.Flags + [Flag];
    end;

    if not Match([stkFunction, stkMethod]) then
      raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos, secIllegalExpression, []);

    if FPrevious.Kind = stkMethod then
      AProto.Flags := AProto.Flags + [fpfMethod];

    Expect(stkRoundLeft);
    if not Check(stkRoundRight) then
    repeat
      if Match([stkRef]) then
        RTyp := prfRef
      else if Match([stkConst]) then
        RTyp := prfConst
      else
        RTyp := prfDefault;

      if Match([stkRoundLeft]) then begin
        PNames := nil;
        while Match([stkIdentifier]) do begin
          SetLength(PNames, Length(PNames) + 1);
          PNames[High(PNames)] := FPrevious;

          if not Match([stkComma, stkColon]) then
            break;
        end;
        Expect(stkRoundRight);
      end else begin
        Expect(stkIdentifier);
        SetLength(PNames, 1);
        PNames[0] := FPrevious;
      end;

      Expect(stkColon);
      ETyp := ElmtTypeDecl;

      if Match([stkAssign]) then begin
        PDefv := ElmtUnary;

        if not Assigned(PDefv) then
          raise ETopazSyntaxError.Create(FPrevious.StartPos, FPrevious.EndPos, secIllegalExpression, []);
      end;

      for I := Low(PNames) to High(PNames) do
        AProto.Params.Add(
          TTopazFunctionPrototypeDeclParam.Create(PNames[I], SafeClone(ETyp), RTyp, SafeClone(PDefv))
        );

      FreeAndNil(ETyp);
      if Assigned(PDefv) then
        FreeAndNil(PDefv);
    until not Match([stkComma]);
    Expect(stkRoundRight);

    if Match([stkColon]) then
      AProto.ReturnType := ElmtTypeDecl;

    if AAllowArrow and not Match([stkArrow]) then
      Expect(stkSemicolon);
  except
    AProto.Free;
    AProto := nil;
    raise;
  end;
end;

function TTopazXParser.StmtBlock(AOptionalEnd: Boolean): TTopazStatements;
var
  DS: TTopazStatement;
begin
  Result := TTopazStatements.Create;

  try
    while not (FCurrent.Kind in [stkEOF, stkEnd]) do begin
      DS := StmtDeclaration(True);
      if not Assigned(DS) then
        continue;

      if (DS.Kind = skExpression) and
        (TTopazExpressionStatement(DS).Expression.Kind in
          TopazDummyExpressionStatements) then
        DS.Free
      else
        Result.Add(DS);
    end;

    if AOptionalEnd then
      Match([stkEnd])
    else
      Expect(stkEnd);
  except
    if Assigned(Result) then
      FreeAndNil(Result);
    raise;
  end;
end;

function TTopazXParser.StmtDeclaration(const ASemicolon: Boolean
  ): TTopazStatement;
var
  S: TTopazStatements;
  Tok: TTopazSourceToken;
  Expr, ExitExpr: TTopazExpression;
  Bet: TTopazBreakExitType;
  StartPos: TTopazSourcePosition;
  I: SizeInt;
begin
  Result := nil;
  StartPos := FCurrent.StartPos;

  try
    if IsExtensionStart then
      Result := StmtExtension
    else
    case FCurrent.Kind of
      stkSemicolon, stkBreakpoint:
        Next; // ignore extra semicolons
      stkDocComment:
        UpdateLastDoc;
      stkAt: begin
        ProcessAttributes(Result);

        if not Assigned(Result) then
          raise ETopazSyntaxError.Create(FPrevious.StartPos, FPrevious.EndPos, secIllegalExpression, []);
        if not (Result.Kind in [skVarConstDecl, skFuncDecl, skComponentDecl]) then
          raise ETopazSyntaxError.Create(Result.StartPos, Result.EndPos, secIllegalExpression, []);
      end;
      stkBegin: begin
        Next;
        S := StmtBlock();
        Result := TTopazBlockStatement.Create(S);

        if ASemicolon then
          Expect(stkSemicolon);
      end;
      stkSynchronized: begin
        Next;

        S := StmtBlock(not Match([stkBegin]));

        Result := TTopazSynchronizedBlockStatement.Create(S);
        if ASemicolon then
          Expect(stkSemicolon);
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
      stkFunction, stkMethod, stkOperator, stkConstructor, stkDestructor, stkGenerator: begin
        Next;
        Result := StmtFunc();
      end;
      stkIf: begin
        Next;
        Result := StmtIf();
      end;
      stkWhile: begin
        Next;
        Result := StmtWhile();
      end;
      stkTry: begin
        Next;
        Result := StmtTry();
      end;
      stkRaise: begin
        Next;
        Result := StmtRaise();
      end;
      stkContinue, stkBreak:
        Result := StmtLoopControl;
      stkAsm: begin
        Next;
        Result := StmtAsm();
      end;
      stkExit: begin
        Next;
        Result := StmtExit();
      end;
      stkYield: begin
        Next;
        Result := StmtYield();
      end;
      stkUse: begin
        Next;
        Result := StmtUse();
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
      stkNone:
        FCurrent.Kind := stkEOF;
      else
        Result := StmtExpression(ASemicolon);
    end;
  except
    on E: Exception do begin
      if Assigned(Result) then
        FreeAndNil(Result);
      if Assigned(FLastAttributes) then
        FreeAndNil(FLastAttributes);

      FHasError := True;
      FCurrent := TTopazSourceToken.Create(stkEOF, 'EOF', TTopazSourcePosition.Empty, TTopazSourcePosition.Empty);
      FLastDoc := '';

      raise;
    end;
  end;

  if Assigned(Result) then begin
    Result.SetPos(StartPos, FPrevious.EndPos);

    if Match([stkBreakpoint]) and (FPrevious.StartPos.Line = Result.EndPos.Line) then
      Result.Breakpoint := True;

    if FLastDoc <> '' then begin
      Result.Doc := FLastDoc;

      if Result.Kind = skPack then
        for I := 0 to TTopazPackStatement(Result).Statements.Count-1 do
          TTopazPackStatement(Result).Statements[I].Doc := FLastDoc;

      FLastDoc := '';
    end;
  end;
end;

function TTopazXParser.StmtVarConst(const AIsConst: Boolean): TTopazStatement;
var
  Stmts: array of TTopazStatement = nil;
  N: TTopazSourceTokenArray = nil;
  T, PT: TTopazExpression;
  Typed: boolean = False;
  I: SizeInt;
  V, PV: TTopazExpression;
  Pos: TTopazSourcePosition;
begin
  Result := nil;

  try
    repeat
      Pos := FPrevious.StartPos;
      SetLength(N, 0);

      repeat
        Expect(stkIdentifier);

        SetLength(N, Length(N)+1);
        N[High(N)] := FPrevious;

        if Check(stkColon) then
          break;
      until not Match([stkComma]);

      if Match([stkColon]) then begin
        T := ElmtTypeDecl;
        Typed := True;
      end else T := nil;

      if (AIsConst or not Typed) and not Match([stkAssign], False) then begin
        if Assigned(T) then
          T.Free;
        Expect(stkAssign);
      end;

      if Match([stkAssign]) then
      try
        V := ElmtExpression(False)
      except
        if Assigned(T) then
          T.Free;
        raise;
      end else V := nil;

      try
        for I := Low(N) to High(N) do begin
          SetLength(Stmts, Length(Stmts) + 1);
          try
            if not Assigned(T) then
              PT := nil
            else
              PT := T.Clone;
            if not Assigned(V) then
              PV := nil
            else
              PV := V.Clone;
          except
            if Assigned(PV) then
              FreeAndNil(PV);
            if Assigned(PT) then
              FreeAndNil(PT);

            raise;
          end;

          Stmts[High(Stmts)] := TTopazVarConstDeclStatement.Create(N[I], PT, PV, AIsConst);
        end;
      finally
        if Assigned(V) then
          V.Free;
        if Assigned(T) then
          T.Free;
      end;

      Match([stkComma]);
    until Match([stkSemicolon, stkEOF], False);
  except
    on E: Exception do begin
      for I := Low(Stmts) to High(Stmts) do
        Stmts[I].Free;

      Stmts := nil;
      raise;
    end;
  end;

  if Length(Stmts) = 1 then
    Result := Stmts[0]
  else
    Result := TTopazPackStatement.Create(TTopazStatements.Create(Stmts));

  if not Check(stkSemicolon) then
    FreeAndNil(Result);
  Expect(stkSemicolon);

  Result.StartPos := Pos;
  Result.EndPos := FPrevious.EndPos;
end;

function TTopazXParser.StmtFunc(AProtoOnly: Boolean): TTopazStatement;
var
  I: SizeInt;
  Name: TTopazSourceToken;
  StartPos: TTopazSourcePosition;
  FTyp: TTopazSourceTokenKind;
  RTyp: TTopazFunctionPrototypeParamRefType;
  ETyp: TTopazExpression = nil;
  PNames: array of TTopazSourceToken;
  PDefv: TTopazExpression = nil;
  SBody: TTopazStatements = nil;
  IsAssembly, OuterGenerator: Boolean;
  Semicolon: TTopazSourcePosition;
begin
  Result := nil;
  IsAssembly := False;

  StartPos := FPrevious.StartPos;
  FTyp := FPrevious.Kind;
  if (FTyp in [stkConstructor, stkDestructor]) and (FCurrent.Kind = stkRoundLeft) then
    Name := TTopazSourceToken.Create(stkIdentifier, '', FPrevious.EndPos, FCurrent.StartPos)
  else if (FTyp = stkOperator) and Match(TopazOverloadableOperators) then
    Name := FPrevious
  else begin
    Expect(stkIdentifier);
    Name := FPrevious;
  end;

  try
    Result := TTopazFuncDeclStatement.Create(Name);
    if FTyp = stkGenerator then
      TTopazFuncDeclStatement(Result).Prototype.Flags :=
        TTopazFuncDeclStatement(Result).Prototype.Flags + [fpfGenerator];
    if FTyp in [stkConstructor, stkDestructor] then begin
      if FTyp = stkConstructor then
        TTopazFuncDeclStatement(Result).Prototype.Flags :=
          TTopazFuncDeclStatement(Result).Prototype.Flags + [fpfConstructor]
      else
        TTopazFuncDeclStatement(Result).Prototype.Flags :=
          TTopazFuncDeclStatement(Result).Prototype.Flags + [fpfDestructor];

      if (FTyp = stkConstructor) and (Name.Term <> '') then
        TTopazFuncDeclStatement(Result).Prototype.Flags :=
          TTopazFuncDeclStatement(Result).Prototype.Flags + [fpfMethod];
    end;

    if FTyp = stkOperator then
      TTopazFuncDeclStatement(Result).Prototype.Flags :=
        TTopazFuncDeclStatement(Result).Prototype.Flags + [fpfOperator]
    else if IsBuiltInType(Name.Term) then
      raise ETopazSyntaxError.Create(Name.StartPos, Name.EndPos, secReservedName, [Name.Term]);

    Expect(stkRoundLeft);
    if not Check(stkRoundRight) then
    repeat
      if Match([stkRef]) then
        RTyp := prfRef
      else if Match([stkConst]) then
        RTyp := prfConst
      else
        RTyp := prfDefault;

      if Match([stkRoundLeft]) then begin
        PNames := nil;
        while Match([stkIdentifier]) do begin
          SetLength(PNames, Length(PNames) + 1);
          PNames[High(PNames)] := FPrevious;

          if not Match([stkComma, stkColon]) then
            break;
        end;
        Expect(stkRoundRight);
      end else begin
        Expect(stkIdentifier);
        SetLength(PNames, 1);
        PNames[0] := FPrevious;
      end;

      Expect(stkColon);
      ETyp := ElmtTypeDecl;

      if Match([stkAssign]) then begin
        PDefv := ElmtUnary;

        if not Assigned(PDefv) then
          raise ETopazSyntaxError.Create(FPrevious.StartPos, FPrevious.EndPos, secIllegalExpression, []);
      end;

      for I := Low(PNames) to High(PNames) do
        TTopazFuncDeclStatement(Result).Prototype.Params.Add(
          TTopazFunctionPrototypeDeclParam.Create(PNames[I], SafeClone(ETyp), RTyp, SafeClone(PDefv))
        );

      FreeAndNil(ETyp);
      if Assigned(PDefv) then
        FreeAndNil(PDefv);
    until not Match([stkComma]);
    Expect(stkRoundRight);

    if not (FCurrent.Kind in [stkConstructor, stkDestructor]) and Match([stkColon]) then
      TTopazFuncDeclStatement(Result).Prototype.ReturnType := ElmtTypeDecl;

    Semicolon := FCurrent.StartPos;
    Expect(stkSemicolon);

    if Assigned(FLastAttributes) then
      for I := FLastAttributes.Count-1 downto 0 do
        if (FLastAttributes[I].Name.Kind = ekVarConst) and
          (TopazUpperCase(TTopazVarConstExpression(FLastAttributes[I].Name).Identifier.Term) = 'ASSEMBLY') then begin
          IsAssembly := True;
          FLastAttributes.Remove(FLastAttributes[I]);
        end;

    if Assigned(FLastAttributes) then
      for I := 0 to FLastAttributes.Count-1 do
        if FLastAttributes[I].Name.Kind = ekVarConst then
          case TopazUpperCase(TTopazVarConstExpression(FLastAttributes[I].Name).Identifier.Term) of
            'ABSTRACT', 'EXTERNAL': begin
              AProtoOnly := True;
              break;
            end;
          end;

    if not AProtoOnly then begin
      if IsAssembly then begin
        SBody := AsmBlockStatements(Semicolon, 1, True, Result);
        TTopazFuncDeclStatement(Result).Body := TTopazBlockStatement.Create(SBody);
        Next;
      end else if not Check(stkEnd) then begin
        OuterGenerator := FInGenerator;
        FInGenerator := FTyp = stkGenerator;
        try
          SBody := StmtBlock();
        finally
          FInGenerator := OuterGenerator;
        end;
        TTopazFuncDeclStatement(Result).Body := TTopazBlockStatement.Create(SBody);
      end else
        Expect(stkEnd);

      Expect(stkSemicolon);
    end;

    Result.SetPos(StartPos, FPrevious.EndPos);

    if Assigned(FLastAttributes) then begin
      TTopazFuncDeclStatement(Result).Attributes := FLastAttributes;
      FLastAttributes := nil;
    end;
  except
    on e: Exception do begin
      if Assigned(ETyp) then
        FreeAndNil(ETyp);
      if Assigned(PDefv) then
        FreeAndNil(PDefv);
      if Assigned(Result) then
        FreeAndNil(Result);

      raise;
    end;
  end;
end;

function TTopazXParser.StmtType: TTopazStatement;

  function AnalyzeAttributeType(AName: TTopazSourceToken): TTopazStatement;
  var
    Decl: TTopazAttributeDeclStatement;
    Target: TTopazElementAttributeTarget;
    Targets: TTopazElementAttributeTargets;
    FieldName: TTopazSourceToken;
    FieldType, InitValue: TTopazExpression;
    Prop: TTopazPropertyDeclStatement;
    I, DefaultCount: SizeInt;
  begin
    Result := nil;
    Decl := TTopazAttributeDeclStatement.Create(AName);
    try
      Expect(stkAttribute);
      Expect(stkRoundLeft);
      Targets := [];
      repeat
        if (FCurrent.Kind = stkIdentifier) and
          (TopazUpperCase(FCurrent.Term) = 'REPEATABLE') then begin
          if Decl.Repeatable then
            raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos,
              secDuplicateIdentifier, [FCurrent.Term]);

          Decl.Repeatable := True;
          Next;
          continue;
        end;

        case FCurrent.Kind of
          stkFunction: Target := eatFunction;
          stkMethod: Target := eatMethod;
          stkVar: Target := eatVar;
          stkProperty: Target := eatProperty;
          stkRecord: Target := eatRecord;
          stkUnion: Target := eatUnion;
          stkComponent: Target := eatComponent;
          else raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos,
            secIllegalExpression, []);
        end;

        if Target in Targets then
          raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos,
            secDuplicateIdentifier, [FCurrent.Term]);

        Include(Targets, Target);
        Next;
      until not Match([stkComma]);

      Expect(stkRoundRight);

      if Targets = [] then
        raise ETopazSyntaxError.Create(AName.StartPos, FPrevious.EndPos,
          secCustom, [TopazMessage(tmAnAttributeMustHaveAtLeastOne)]);

      Decl.Targets := Targets;
      DefaultCount := 0;

      while not Check(stkEnd) do begin
        if Match([stkProperty]) then begin
          Prop := TTopazPropertyDeclStatement(StmtProperty);
          try
            for I := 0 to Decl.Fields.Count - 1 do
              if TopazUpperCase(Decl.Fields[I].Name.Term) = TopazUpperCase(Prop.Name.Term) then
                raise ETopazSyntaxError.Create(Prop.Name.StartPos, Prop.Name.EndPos,
                  secDuplicateIdentifier, [Prop.Name.Term]);

            for I := 0 to Decl.Properties.Count - 1 do
              if TopazUpperCase(TTopazPropertyDeclStatement(Decl.Properties[I]).Name.Term) =
                TopazUpperCase(Prop.Name.Term) then
                raise ETopazSyntaxError.Create(Prop.Name.StartPos, Prop.Name.EndPos,
                  secDuplicateIdentifier, [Prop.Name.Term]);

            Decl.Properties.Add(Prop);
            Prop := nil;
          finally
            Prop.Free;
          end;

          continue;
        end;

        Expect(stkIdentifier);
        FieldName := FPrevious;

        for I := 0 to Decl.Fields.Count - 1 do
          if TopazUpperCase(Decl.Fields[I].Name.Term) = TopazUpperCase(FieldName.Term) then
            raise ETopazSyntaxError.Create(FieldName.StartPos, FieldName.EndPos,
              secDuplicateIdentifier, [FieldName.Term]);

        for I := 0 to Decl.Properties.Count - 1 do
          if TopazUpperCase(TTopazPropertyDeclStatement(Decl.Properties[I]).Name.Term) =
            TopazUpperCase(FieldName.Term) then
            raise ETopazSyntaxError.Create(FieldName.StartPos, FieldName.EndPos,
              secDuplicateIdentifier, [FieldName.Term]);

        Expect(stkColon);
        FieldType := nil;
        InitValue := nil;
        try
          FieldType := ElmtTypeDecl;
          if Match([stkAssign]) then
            InitValue := ElmtExpression(False)
          else begin
            Inc(DefaultCount);
            if DefaultCount > 1 then
              raise ETopazSyntaxError.Create(FieldName.StartPos, FieldName.EndPos,
                secCustom, [TopazMessage(tmOnlyOneAttributeFieldMayOmitIts)]);
          end;

          Expect(stkSemicolon);
          Decl.Fields.Add(TTopazVarConstDeclStatement.Create(FieldName, FieldType, InitValue, False));
          FieldType := nil;
          InitValue := nil;
        finally
          FieldType.Free;
          InitValue.Free;
        end;
      end;

      Expect(stkEnd);
      Expect(stkSemicolon);
      Decl.SetPos(AName.StartPos, FPrevious.EndPos);
      Result := Decl;
    except
      Decl.Free;
      raise;
    end;
  end;

  function AnalyzeBasicType(AName: TTopazSourceToken): TTopazStatement;
  begin
    Result := TTopazBasicTypeDeclStatement.Create(AName, ElmtTypeDecl());
    try
      Expect(stkSemicolon);
    except
      FreeAndNil(Result);
      raise;
    end;
  end;

  function AnalyzeRecordUnion(AName: TTopazSourceToken): TTopazStatement;
  var
    Res: TTopazRecordUnionDeclStatement absolute Result;
    Names: array of TTopazSourceToken = nil;

    function CheckIfFieldExists(AName: TTopazSourceString): Boolean;
    var
      i: SizeInt;
    begin
      Result := False;

      for i := Low(Names) to High(Names) do
        if Names[i].Term = AName then
          exit(True);
    end;

    procedure AddFieldName(AName: TTopazSourceToken); inline;
    begin
      SetLength(Names, Length(Names) + 1);
      Names[High(Names)] := AName;
    end;

    procedure AddField;
    begin
      Expect(stkIdentifier);
      FPrevious.Term := TopazUpperCase(FPrevious.Term);

      if CheckIfFieldExists(FPrevious.Term) then
        raise ETopazSyntaxError.Create(FPrevious.StartPos, FPrevious.EndPos, secDuplicateIdentifier, [FPrevious.Term]);

      AddFieldName(FPrevious);
    end;

  var
    i: SizeInt;
    NStart: SizeInt = 0;
    Typ: TTopazTypeDeclExpression;
    SubRec: TTopazRecordUnionDeclStatement;
    Cnt: UInt32;
  begin
    Result := TTopazRecordUnionDeclStatement.Create(AName, FCurrent.Kind = stkUnion);
    Next;

    Expect(stkRoundLeft);

    while FCurrent.Kind <> stkEOF do begin
      case FCurrent.Kind of
        stkConstructor: begin
          if Assigned(Res.Initializer) then
            raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos, secDuplicateIdentifier, [FCurrent.Term]);

          Next;
          Expect(stkColon);

          if Match([stkBegin]) then
            Res.Initializer := TTopazBlockStatement.Create(StmtBlock())
          else
            Res.Initializer := StmtExpression(false);
        end;
        stkDestructor: begin
          if Assigned(Res.Finalizer) then
            raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos, secDuplicateIdentifier, [FCurrent.Term]);

          Next;
          Expect(stkColon);

          if Match([stkBegin]) then
            Res.Finalizer := TTopazBlockStatement.Create(StmtBlock())
          else
            Res.Finalizer := StmtExpression(false);
        end;
        else begin
          NStart := Length(Names);
          Cnt := 1;
          Typ := nil;
          SubRec := nil;

          if Match([stkRoundLeft]) then begin
            while FCurrent.Kind <> stkEOF do begin
              AddField;

              if not Match([stkComma]) then begin
                Expect(stkRoundRight);
                break;
              end;
            end;
          end else AddField;

          Expect(stkColon);

          try
            if Match([stkRecord, stkUnion], False) then begin
              SubRec := TTopazRecordUnionDeclStatement(AnalyzeRecordUnion(FCurrent));

              if Assigned(SubRec.Initializer) or Assigned(SubRec.Finalizer) then
                raise ETopazSyntaxError.Create(SubRec.StartPos, SubRec.EndPos, secInvalidTypeDeclaration, []);
            end else begin
              Typ := TTopazTypeDeclExpression(ElmtTypeDecl());

              if Match([stkSquareLeft]) then begin
                Expect(stkInteger);

                if not TryStrToDWord(AnsiString(FPrevious.Term), Cnt) then
                  raise ETopazSyntaxError.Create(FPrevious.StartPos, FPrevious.EndPos, secInvalidNumber, [FPrevious.Term]);

                Expect(stkSquareRight);
              end;
            end;

            if Length(Names) = 0 then
              raise ETopazSyntaxError.Create(FPrevious.StartPos, FPrevious.EndPos, secIllegalExpression, []);

            for i := NStart to High(Names) do
              if Assigned(Typ) then
                Res.Fields.Add(TTopazRecordUnionDeclStatementField.Create(Names[i], SafeClone(Typ), Cnt))
              else
                Res.Fields.Add(TTopazRecordUnionDeclStatementField.Create(Names[i], TTopazRecordUnionDeclStatement(SafeClone(SubRec)), Cnt));
          finally
            if Assigned(Typ) then
              FreeAndNil(Typ);
            if Assigned(SubRec) then
              FreeAndNil(SubRec);
          end;
        end;
      end;

      if Match([stkRoundRight]) then
        break;

      if not Match([stkComma, stkSemicolon]) then
        Expect(stkRoundRight);

      if Match([stkRoundRight]) then
        break;
    end;

    Expect(stkSemicolon);
  end;

  procedure CheckStmtForDuplicates(AName: TTopazSourceToken;
    AFields, AMethods, AProperties: TTopazStatements);
  var
    i: SizeInt;
    UName: TTopazSourceString;
  begin
    UName := TopazUpperCase(AName.Term);

    for i := 0 to AFields.Count - 1 do
      if TopazSameName(TTopazVarConstDeclStatement(AFields[i]).Name.Term, UName) then
        raise ETopazSyntaxError.Create(AFields[i].StartPos, AFields[i].EndPos, secDuplicateIdentifier, [UName]);

    for i := 0 to AMethods.Count - 1 do
      if TopazSameName(TTopazFuncDeclStatement(AMethods[i]).Name.Term, UName) then
        raise ETopazSyntaxError.Create(AMethods[i].StartPos, AMethods[i].EndPos, secDuplicateIdentifier, [UName]);

    if Assigned(AProperties) then
    for i := 0 to AProperties.Count - 1 do
      if TopazSameName(TTopazPropertyDeclStatement(AProperties[i]).Name.Term, UName) then
        raise ETopazSyntaxError.Create(AProperties[i].StartPos, AProperties[i].EndPos, secDuplicateIdentifier, [UName]);
  end;

  procedure CheckMethodForDuplicates(AFunc: TTopazFuncDeclStatement;
    AFields, AMethods, AProperties: TTopazStatements); inline;
  begin
    CheckStmtForDuplicates(AFunc.Name, AFields, AMethods, AProperties);
  end;

  function AnalyzeFeature(AName: TTopazSourceToken): TTopazStatement;
  var
    FUFields, FMethods, FProps: TTopazStatements;
    Stmt: TTopazStatement = nil;

    procedure CheckUseForDuplicates(AStmt: TTopazStatement);
    var
      i: SizeInt;
      UName: TTopazSourceString;
      UVar: TTopazVarConstDeclStatement absolute AStmt;
      Pack: TTopazPackStatement absolute AStmt;
    begin
      case AStmt.Kind of
        skVarConstDecl: begin
          UName := TopazUpperCase(UVar.Name);

          for i := 0 to FUFields.Count - 1 do
            if TopazSameName(TTopazVarConstDeclStatement(FUFields[i]).Name.Term, UName) then
              raise ETopazSyntaxError.Create(FUFields[i].StartPos, FUFields[i].EndPos, secDuplicateIdentifier, [UName]);

          for i := 0 to FMethods.Count - 1 do
            if TopazSameName(TTopazFuncDeclStatement(FMethods[i]).Name.Term, UName) then
              raise ETopazSyntaxError.Create(FMethods[i].StartPos, FMethods[i].EndPos, secDuplicateIdentifier, [UName]);
        end;
        skPack:
          for i := 0 to Pack.Statements.Count - 1 do
            CheckUseForDuplicates(Pack.Statements[i]);
      end;
    end;

    procedure CheckMethod(AStmt: TTopazStatement);
    var
      Func: TTopazFuncDeclStatement absolute AStmt;
    begin
      CheckMethodForDuplicates(Func, FUFields, FMethods, FProps);

      if (Func.Prototype.Flags * [fpfConstructor, fpfDestructor, fpfOperator, fpfExternal] <> [])
        or not (fpfMethod in Func.Prototype.Flags) then
          raise ETopazSyntaxError.Create(AStmt.StartPos, AStmt.EndPos, secInvalidMethodDeclaration, []);
    end;

    procedure AddUsedField(AStmt: TTopazStatement);
    var
      i: SizeInt;
      Pack: TTopazPackStatement absolute AStmt;
    begin
      case AStmt.Kind of
        skVarConstDecl:
          FUFields.Add(AStmt);
        skPack: begin
          for i := 0 to Pack.Statements.Count - 1 do
            AddUsedField(Pack.Statements[i]);
          Pack.Statements.SetArray(nil);
          Pack.Free;
        end;
      end;
    end;

  var
    Dummy: TTopazStatement = nil;
    Section: TTopazFunctionPrototypeFlag;
  begin
    Result := nil;
    Next;

    FUFields := TTopazStatements.Create();
    FMethods := TTopazStatements.Create();
    FProps := TTopazStatements.Create();
    try
      while not Match([stkEnd, stkEOF]) do begin
        Stmt := nil;

        if Match([stkUse]) then begin
          Stmt := StmtVarConst();
          CheckUseForDuplicates(Stmt);
          AddUsedField(Stmt);
        end else begin
          if Check(stkAt) then
            ProcessAttributes(dummy, True)
          else if Assigned(FLastAttributes) then
            FreeAndNil(FLastAttributes);

          if Match([stkProperty]) then begin
            Stmt := StmtProperty();
            if TTopazPropertyDeclStatement(Stmt).Params.Count > 0 then
              raise ETopazSyntaxError.Create(Stmt.StartPos, Stmt.EndPos, secInvalidMethodDeclaration, []);
            CheckStmtForDuplicates(TTopazPropertyDeclStatement(Stmt).Name, FUFields, FMethods, FProps);
            FProps.Add(Stmt);
          end else begin
            if Match([stkPublic, stkPrivate]) then
              Section := specialize IfThen<TTopazFunctionPrototypeFlag>(FPrevious.Kind = stkPrivate, fpfPrivate, fpfPublic)
            else
              Section := fpfPublic;

            if not Match([stkFunction, stkMethod, stkGenerator]) then
              raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos,
                secExpected, ['use/property/function/method/generator',
                TTopazSourceString(FCurrent.Kind)]);

            Stmt := StmtFunc();
            TTopazFuncDeclStatement(Stmt).Prototype.Flags :=
              TTopazFuncDeclStatement(Stmt).Prototype.Flags + [fpfMethod, Section];
            CheckMethod(Stmt);
            FMethods.Add(Stmt);
          end;
        end;
      end;

      Expect(stkSemicolon);
    except
      if Assigned(Stmt) then
        Stmt.Free;

      FUFields.Free;
      FMethods.Free;
      FProps.Free;

      raise;
    end;

    Result := TTopazFeatureDeclStatement.Create(AName, FUFields, FMethods, FProps);
  end;

  function AnalyzeComponent(AName: TTopazSourceToken): TTopazStatement;
  var
    CompAttributes: TTopazAttributeExpressions;
    Features: TTopazExpressions;
    Fields: TTopazStatements;
    Methods: TTopazStatements;
    Properties: TTopazStatements;
    CInit, CDone: TTopazStatement;
    Stmt, Dummy: TTopazStatement;
    IsPublic, IsStatic: Boolean;
    ViaFeatures, ViaMembers: array of TTopazSourceToken;

    procedure CheckProperty; inline;
    var
      Prop: TTopazPropertyDeclStatement absolute Stmt;
    begin
      CheckStmtForDuplicates(Prop.Name, Fields, Methods, Properties);
    end;

    procedure CheckField(AStmt: TTopazStatement);
    var
      i: SizeInt;
      Pack: TTopazPackStatement absolute AStmt;
      Field: TTopazVarConstDeclStatement absolute AStmt;
    begin
      case AStmt.Kind of
        skPack:
          for i := 0 to Pack.Statements.Count - 1 do
            CheckField(Pack.Statements[i]);
        skVarConstDecl:
          CheckStmtForDuplicates(Field.Name, Fields, Methods, Properties);
      end;
    end;

    procedure AddField(AStmt: TTopazStatement);
    var
      i: SizeInt;
      Pack: TTopazPackStatement absolute AStmt;
      Field: TTopazVarConstDeclStatement absolute AStmt;
    begin
      case AStmt.Kind of
        skPack: begin
          for i := 0 to Pack.Statements.Count - 1 do
            AddField(Pack.Statements[i]);
          Pack.Statements.SetArray(nil);
          Pack.Free;
        end;
        skVarConstDecl: begin
          AStmt.IsPublic := IsPublic;
          AStmt.IsStatic := IsStatic;
          Fields.Add(AStmt);
        end;
      end;
    end;

    procedure CheckMethod;
    var
      Method: TTopazFuncDeclStatement absolute Stmt;
    begin
      Method.IsPublic := IsPublic;
      Method.Prototype.Flags := Method.Prototype.Flags + [fpfMethod];
      if IsStatic then
        Method.Prototype.Flags := Method.Prototype.Flags + [fpfStatic];
      if IsPublic then
        Method.Prototype.Flags := Method.Prototype.Flags + [fpfPublic]
      else
        Method.Prototype.Flags := Method.Prototype.Flags + [fpfPrivate];

      if (fpfExternal in Method.Prototype.Flags) or
        (([fpfConstructor, fpfDestructor, fpfOperator] * Method.Prototype.Flags <> []) and not IsPublic) then
          raise ETopazSyntaxError.Create(Method.StartPos, Method.EndPos, secInvalidMethodDeclaration, []);
      if (fpfConstructor in Method.Prototype.Flags) and
         ([fpfAsync, fpfGenerator] * Method.Prototype.Flags <> []) then
        raise ETopazSyntaxError.Create(Method.StartPos, Method.EndPos, secInvalidMethodDeclaration, []);

      if not (fpfOperator in Method.Prototype.Flags) then
        CheckMethodForDuplicates(Method, Fields, Methods, Properties);

      if Method.Name.Term = '' then begin
        if ((fpfConstructor in Method.Prototype.Flags) and Assigned(CInit))
          or ((fpfDestructor in Method.Prototype.Flags) and Assigned(CDone)) then
            raise ETopazSyntaxError.Create(Method.StartPos, Method.EndPos, secInvalidMethodDeclaration, []);
      end;
    end;

    procedure AddMethod;
    var
      Method: TTopazFuncDeclStatement absolute Stmt;
    begin
      if Method.Name.Term = '' then begin
        if fpfConstructor in Method.Prototype.Flags then
          CInit := Method
        else
          CDone := Method;
      end else
        Methods.Add(Method);
    end;

  begin
    if Assigned(FLastAttributes) then begin
      CompAttributes := FLastAttributes;
      FLastAttributes := nil;
    end else CompAttributes := nil;

    Expect(stkComponent);

    Features := TTopazExpressions.Create;
    Fields := TTopazStatements.Create;
    Methods := TTopazStatements.Create;
    Properties := TTopazStatements.Create;
    CInit := nil;
    CDone := nil;
    try
      if Match([stkRoundLeft]) then begin
        while Match([stkIdentifier]) do begin
          Features.Add(TTopazVarConstExpression.Create(FPrevious, True));

          if not Match([stkComma]) then
            break;
        end;

        Expect(stkRoundRight);
      end;

      while not Match([stkEnd, stkEOF]) do begin
        Stmt := nil;

        if Check(stkVia) then begin
          Next;
          if not Match([stkIdentifier]) then
            raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos, secCustom,
              [TopazMessage(tmViaMustBeFollowedByAFeature, [FCurrent.Term])]);
          SetLength(ViaFeatures, Length(ViaFeatures) + 1);
          ViaFeatures[High(ViaFeatures)] := FPrevious;
          if not Match([stkDot]) then
            raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos, secCustom,
              [TopazMessage(tmViaFeatureMemberExpectsADotFound, [FCurrent.Term])]);
          if not Match([stkIdentifier]) then
            raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos, secCustom,
              [TopazMessage(tmViaFeatureMemberExpectsAMemberName, [FCurrent.Term])]);
          SetLength(ViaMembers, Length(ViaMembers) + 1);
          ViaMembers[High(ViaMembers)] := FPrevious;
          if not Match([stkSemicolon]) then
            raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos, secCustom,
              [TopazMessage(tmViaFeatureMemberExpectsASemicolonFound, [FCurrent.Term])]);
          Continue;
        end;

        ProcessAttributes(Dummy, True);
        IsStatic := Match([stkStatic]);

        if Match([stkProperty]) then begin
          try
            Stmt := nil;
            Stmt := StmtProperty();
          except
            if Assigned(Stmt) then
              FreeAndNil(Stmt);
            raise;
          end;

          Stmt.IsStatic := IsStatic;
          CheckProperty;
          Properties.Add(Stmt);
        end else begin
          if Match([stkPrivate, stkPublic]) then
            IsPublic := FPrevious.Kind = stkPublic
          else
            IsPublic := True;

          IsStatic := Match([stkStatic]) or IsStatic;

          if IsStatic and Check(stkConstructor) or IsStatic and Check(stkDestructor) or
            IsStatic and Check(stkOperator) then
            raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos,
              secExpected, ['var/property/function/method/generator',
                TTopazSourceString(FCurrent.Kind)]);

          if Match([stkVar]) then begin
            if Assigned(FLastAttributes) and not FLastAttributes.Empty then
              raise ETopazSyntaxError.Create(FPrevious.StartPos, FPrevious.EndPos, secIllegalExpression, []);

            try
              Stmt := nil;
              Stmt := StmtVarConst();
            except
              if Assigned(Stmt) then
                FreeAndNil(Stmt);
              raise;
            end;

            CheckField(Stmt);
            AddField(Stmt);
          end else begin
            if not Match([stkFunction, stkMethod, stkConstructor, stkDestructor,
              stkOperator, stkGenerator]) then
              raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos,
                secExpected, ['function/method/constructor/destructor/operator/generator',
                TTopazSourceString(FCurrent.Kind)]);

            try
              Stmt := nil;
              Stmt := StmtFunc();
            except
              if Assigned(Stmt) then
                FreeAndNil(Stmt);
              raise;
            end;

            CheckMethod;
            AddMethod;
          end;
        end;
      end;

      Expect(stkSemicolon);
    except
      if Assigned(CompAttributes) then
        CompAttributes.Free;
      if Assigned(FLastAttributes) then
        FreeAndNil(FLastAttributes);

      if Assigned(Features) then
        Features.Free;
      if Assigned(Fields) then
        Fields.Free;
      if Assigned(Methods) then
        Methods.Free;
      if Assigned(Properties) then
        Properties.Free;
      if Assigned(CInit) then
        CInit.Free;
      if Assigned(CDone) then
        CDone.Free;

      raise;
    end;

    Result := TTopazComponentDeclStatement.Create(AName, Features, Fields, Methods, Properties, CInit, CDone);
    TTopazComponentDeclStatement(Result).ViaFeatures := ViaFeatures;
    TTopazComponentDeclStatement(Result).ViaMembers := ViaMembers;
    Result.Attributes := CompAttributes;
  end;

  function AnalyzeEnum(AName: TTopazSourceToken): TTopazStatement;
  var
    Stmt: TTopazEnumDeclStatement;
    Next64: Int64;
    Negative: Boolean;
  begin
    Result := nil;
    Next;
    Expect(stkRoundLeft);
    Stmt := TTopazEnumDeclStatement.Create(AName);
    try
      Next64 := 0;
      repeat
        Expect(stkIdentifier);
        SetLength(Stmt.Names, Length(Stmt.Names) + 1);
        Stmt.Names[High(Stmt.Names)] := FPrevious;
        if Match([stkAssign]) then begin
          Negative := Match([stkMinus]);
          Expect(stkInteger);
          Next64 := StrToInt64Def(String(FPrevious.Term), 0);
          if Negative then Next64 := -Next64;
        end;
        SetLength(Stmt.Values, Length(Stmt.Values) + 1);
        Stmt.Values[High(Stmt.Values)] := Next64;
        Inc(Next64);
      until not Match([stkComma]);
      Expect(stkRoundRight);
      Expect(stkSemicolon);
    except
      Stmt.Free;
      raise;
    end;
    Result := Stmt;
  end;

  function AnalyzeType: TTopazStatement;
  var
    Dummy: TTopazStatement = nil;
    Name: TTopazSourceToken;
  begin
    Result := nil;

    if Check(stkAt) then begin
      if Assigned(FLastAttributes) and not FLastAttributes.Empty then
        raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos,
          secCustom, [TopazMessage(tmUseOneAttributeListForAType)]);
      ProcessAttributes(Dummy, True);
    end;

    Expect(stkIdentifier);
    Name := FPrevious;
    Expect(stkEqual);

    if Assigned(FLastAttributes) and not (FCurrent.Kind in [stkRecord, stkUnion, stkComponent]) then
      raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos, secInvalidTypeDeclaration, []);

    if (FCurrent.Kind = stkIdentifier) and (TopazUpperCase(FCurrent.Term) = 'ENUM') then
      Result := AnalyzeEnum(Name)
    else
    case FCurrent.Kind of
      stkRecord, stkUnion:
        Result := AnalyzeRecordUnion(Name);
      stkFeature:
        Result := AnalyzeFeature(Name);
      stkComponent:
        Result := AnalyzeComponent(Name);
      stkAttribute:
        Result := AnalyzeAttributeType(Name);
      else
        Result := AnalyzeBasicType(Name);
    end;

    if Assigned(FLastAttributes) then begin
      Result.Attributes := FLastAttributes;
      FLastAttributes := nil;
    end;
  end;

  function MultipleTypes: TTopazStatement;
  var
    Stmts: TTopazStatements;
  begin
    Result := nil;
    Stmts := TTopazStatements.Create();

    try
      while not Match([stkEnd]) do
        Stmts.Add(AnalyzeType());

      Expect(stkSemicolon);
      Result := TTopazPackStatement.Create(Stmts);
    except
      FreeAndNil(Stmts);

      if Assigned(Result) then
        FreeAndNil(Result);

      raise;
    end;
  end;
begin
  if Match([stkOf]) then
    Result := MultipleTypes
  else
    Result := AnalyzeType;
end;

function TTopazXParser.StmtExpression(const ASemicolon: Boolean
  ): TTopazStatement;
var
  Expr: TTopazExpression;
begin
  Expr := ElmtExpression();
  Result := TTopazExpressionStatement.Create(Expr);

  if not ASemicolon then
    exit;

  if not Check(stkSemicolon) then
    FreeAndNil(Result);

  Expect(stkSemicolon);
end;

function TTopazXParser.IsExtensionStart: Boolean;
var
  Peek: TTopazSourceLexer;
  T1, T2, T3: TTopazSourceToken;
begin
  Result := False;
  if (FCurrent.Kind <> stkIdentifier) or (TopazUpperCase(FCurrent.Term) <> 'EXTENSION') then
    exit;

  Peek := FLexer.Clone;
  try
    T1 := Peek.NextToken;
    T2 := Peek.NextToken;
    T3 := Peek.NextToken;
    Result := (T1.Kind = stkIdentifier) and (T2.Kind = stkDot) and (T3.Kind in [stkMethod, stkFunction]);
  finally
    Peek.Free;
  end;
end;

function TTopazXParser.StmtExtension: TTopazStatement;
var
  TypeName: TTopazSourceToken;
  Method: TTopazStatement;
begin
  Result := nil;
  Next;
  Expect(stkIdentifier);
  TypeName := FPrevious;
  Expect(stkDot);
  if not Match([stkMethod, stkFunction]) then
    raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos, secCustom, [
        TopazMessage(tmExpectedMethodAfterExtensionType)]);
  Method := StmtFunc();
  TTopazFuncDeclStatement(Method).Prototype.Flags :=
    TTopazFuncDeclStatement(Method).Prototype.Flags + [fpfMethod, fpfPublic];
  Result := TTopazExtensionDeclStatement.Create(TypeName, Method);
end;

function TTopazXParser.StmtProperty: TTopazStatement;
var
  I: SizeInt;
  Name: TTopazSourceToken;
  Prop: TTopazPropertyDeclStatement absolute Result;
  Names: TTopazSourceTokenArray = nil;
  Params: array of TTopazSourceTokenPair = nil;
  Typ: TTopazExpression = nil;
  Getter: TTopazStatement = nil;
  Setter: TTopazStatement = nil;
begin
  Result := nil;
  Expect(stkIdentifier);
  Name := FPrevious;

  try
    if Match([stkSquareLeft]) then begin
      repeat
        SetLength(Names, 0);

        repeat
          Expect(stkIdentifier);
          SetLength(Names, Length(Names) + 1);
          Names[High(Names)] := FPrevious;

          if Check(stkColon) then
            break;
        until not Match([stkComma]);

        Expect(stkColon);
        Expect(stkIdentifier);

        for I := Low(Names) to High(Names) do
          Insert(TTopazSourceTokenPair.Create(Names[I], FPrevious), Params, Length(Params));
      until not Match([stkComma]);

      Expect(stkSquareRight);
    end;

    if Match([stkColon]) then
      Typ := ElmtTypeDecl()
    else
      Typ := TTopazTypeDeclExpression.Create(TTopazSourceToken.Create(stkIdentifier, 'AUTO', FPrevious.EndPos, FCurrent.StartPos));

    if Match([stkGet]) then
      if Match([stkBegin]) then
        Getter := TTopazBlockStatement.Create(StmtBlock())
      else begin
        Getter := StmtExpression(False);
        if Assigned(Getter) and ((TTopazExpressionStatement(Getter).Expression.Kind <> ekAssignment)
          or (TTopazAssignmentExpression(TTopazExpressionStatement(Getter).Expression).Identifier.Kind <> stkResult)) then
            TTopazExpressionStatement(Getter).Expression := TTopazAssignmentExpression.Create(
              TTopazSourceToken.Create(stkResult, 'RESULT', Getter.StartPos, Getter.EndPos),
              TTopazSourceToken.Create(stkAssign, ':=', Getter.StartPos, Getter.EndPos),
              TTopazExpressionStatement(Getter).Expression
            );
      end;

    if not Assigned(Getter) or Match([stkSet]) then begin
      if not Assigned(Getter) then
        Expect(stkSet);

      if Match([stkBegin]) then
        Setter := TTopazBlockStatement.Create(StmtBlock())
      else
        Setter := StmtExpression(False);
    end;

    Expect(stkSemicolon);
  except
    Typ.Free;
    Getter.Free;
    Setter.Free;
    raise;
  end;

  Prop := TTopazPropertyDeclStatement.Create(Name, Typ, Getter, Setter);
  Prop.Params.Append(Params);

  if Assigned(FLastAttributes) then begin
    Prop.Attributes := FLastAttributes;
    FLastAttributes := nil;
  end;
end;

function TTopazXParser.StmtLoopControl: TTopazStatement;
var
  Token: TTopazSourceToken;
  Condition: TTopazExpression;
  Levels: Int64;
begin
  Token := FCurrent;
  Next;
  Levels := 1;

  if Match([stkRoundLeft]) then begin
    if Match([stkExit]) then
      Levels := -1
    else begin
      if not Check(stkInteger) or
         not TryStrToInt64(AnsiString(FCurrent.Term), Levels) or (Levels < 1) then
        raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos,
          secCustom, [TopazMessage(tmTheLoopCountMustBeAWhole)]);
      Next;
    end;
    Expect(stkRoundRight);
  end;

  Condition := nil;
  try
    if Match([stkIf]) then begin
      Condition := ElmtExpression(false);
    end;
    Expect(stkSemicolon);
  except
    Condition.Free;
    raise;
  end;

  if Token.Kind = stkBreak then
    Result := TTopazBreakStatement.Create(Token, Condition, nil, betDefault)
  else
    Result := TTopazContinueStatement.Create(Token, Condition);
  TTopazLoopControlStatement(Result).Levels := Levels;
end;

function TTopazXParser.StmtIf: TTopazStatement;
var
  Expr: TTopazExpression;
  BTrue, BElse: TTopazStatement;
begin
  Expr := ElmtExpression();

  if not Check(stkThen) then Expr.Free;
  Expect(stkThen);

  if Check(stkEnd) then begin
    Expr.Free;
    Expect(stkBegin);
  end;

  BTrue := StmtDeclaration(false);

  if Check(stkElse) then begin
    Expect(stkElse);

    if Check(stkEnd) then begin
      Expr.Free;
      BTrue.Free;
      Expect(stkBegin);
    end;

    BElse := StmtDeclaration();
  end else begin
    if not Check(stkSemicolon) and (BTrue is TTopazExpressionStatement) then begin
      Expr.Free;
      BTrue.Free;
      Expect(stkSemicolon);
    end;

    BElse := nil;
  end;

  Result := TTopazIfStatement.Create(Expr, BTrue, BElse);
end;

function TTopazXParser.StmtFor: TTopazStatement;
var
  StartPos: TTopazSourcePosition;
  Counter: TTopazSourceToken;
  CustomCounter: Boolean;
  CounterType, InitValue, FinalValue, Step, Collection: TTopazExpression;
  Body: TTopazStatement;
  Stmts: TTopazStatements;
begin
  StartPos := FPrevious.StartPos;
  CounterType := nil;
  InitValue := nil;
  FinalValue := nil;
  Step := nil;
  Collection := nil;
  Body := nil;
  Result := nil;
  CustomCounter := Match([stkVar]);

  try
    Expect(stkIdentifier);
    Counter := FPrevious;

    if Match([stkColon]) then begin
      if not CustomCounter then
        raise ETopazSyntaxError.Create(FPrevious.StartPos, FPrevious.EndPos, secIllegalExpression, []);
      CounterType := ElmtTypeDecl();
    end;

    if Match([stkIn]) then begin
      Collection := ElmtExpression(False);
      Result := TTopazForeachStatement.Create;
      TTopazForeachStatement(Result).CustomCounter := CustomCounter;
      TTopazForeachStatement(Result).Counter := Counter;
      TTopazForeachStatement(Result).CounterType := CounterType;
      CounterType := nil;
      TTopazForeachStatement(Result).Collection := Collection;
      Collection := nil;
    end else begin
      if not Match([stkAssign]) then
        raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos, secExpected, [':=', 'in']);

      InitValue := ElmtExpression(False, True);
      Expect(stkRangeDots);
      FinalValue := ElmtExpression(False, True);
      if Match([stkColon]) then
        Step := ElmtExpression(False, True)
      else
        Step := TTopazXLiteralExpression.Create(
          TTopazSourceToken.Create(stkInteger, '1', Counter.StartPos, Counter.EndPos),
          FVM.CreateObjectInteger(1)
        );

      Result := TTopazSimpleForStatement.Create;
      TTopazSimpleForStatement(Result).CustomCounter := CustomCounter;
      TTopazSimpleForStatement(Result).Counter := Counter;
      TTopazSimpleForStatement(Result).CounterType := CounterType;
      TTopazSimpleForStatement(Result).InitValue := InitValue;
      TTopazSimpleForStatement(Result).FinalValue := FinalValue;
      TTopazSimpleForStatement(Result).Step := Step;
      CounterType := nil;
      InitValue := nil;
      FinalValue := nil;
      Step := nil;
    end;

    Expect(stkDo);

    if Check(stkEnd) then
      Expect(stkBegin);

    if not Check(stkSemicolon) then
      Body := StmtDeclaration()
    else
      Expect(stkSemicolon);

    if not Assigned(Body) then
      Body := TTopazBlockStatement.Create(TTopazStatements.Create)
    else if not (Body is TTopazBlockStatement) then begin
      Stmts := TTopazStatements.Create;
      Stmts.Add(Body);
      Body := TTopazBlockStatement.Create(Stmts);
    end;

    TTopazCustomForStatement(Result).Body := Body;
    Body := nil;
    Result.StartPos := StartPos;

    if TTopazBlockStatement(TTopazCustomForStatement(Result).Body).Statements.Empty then
      Result.EndPos := FPrevious.EndPos
    else
      Result.EndPos := TTopazBlockStatement(TTopazCustomForStatement(Result).Body).Statements.Last.EndPos;
  except
    if Assigned(Result) then
      Result.Free;
    if Assigned(CounterType) then
      CounterType.Free;
    if Assigned(InitValue) then
      InitValue.Free;
    if Assigned(FinalValue) then
      FinalValue.Free;
    if Assigned(Step) then
      Step.Free;
    if Assigned(Collection) then
      Collection.Free;
    if Assigned(Body) then
      Body.Free;
    raise;
  end;
end;

function TTopazXParser.StmtRepeat: TTopazStatement;
var
  StartPos: TTopazSourcePosition;
  Condition: TTopazExpression = nil;
  Statements: TTopazStatements = nil;
  Statement: TTopazStatement;
begin
  StartPos := FPrevious.StartPos;
  Result := nil;
  Statements := TTopazStatements.Create;
  try
    while not (FCurrent.Kind in [stkUntil, stkEOF]) do begin
      Statement := StmtDeclaration(True);
      if Assigned(Statement) then
        if (Statement.Kind = skExpression) and
          (TTopazExpressionStatement(Statement).Expression.Kind in
            TopazDummyExpressionStatements) then
          Statement.Free
        else
          Statements.Add(Statement);
    end;

    Expect(stkUntil);
    Condition := ElmtExpression(False);
    Expect(stkSemicolon);

    Result := TTopazRepeatStatement.Create(Condition,
      TTopazBlockStatement.Create(Statements));
    Condition := nil;
    Statements := nil;
    Result.StartPos := StartPos;
    Result.EndPos := FPrevious.EndPos;
  except
    if Assigned(Condition) then
      Condition.Free;
    if Assigned(Statements) then
      Statements.Free;
    raise;
  end;
end;

function TTopazXParser.StmtTry: TTopazStatement;
var
  Handlers: TTopazTryExceptionHandlers;
  HandlerTypes: TTopazExpressions;
  TryBody, HandlerBody, FinallyBody: TTopazBlockStatement;
  ExceptionType: TTopazExpression;
  StartPos: TTopazSourcePosition;
  AliasName: TTopazSourceToken;
  HasAlias: Boolean;

  function ParseBlockUntil(AStopKinds: TTopazSourceTokenKinds):
    TTopazBlockStatement;
  var
    Stmts: TTopazStatements;
    Stmt: TTopazStatement;
  begin
    Stmts := TTopazStatements.Create;
    try
      while not (FCurrent.Kind in AStopKinds + [stkEOF]) do begin
        Stmt := StmtDeclaration(True);
        if Assigned(Stmt) and not ((Stmt.Kind = skExpression) and
          (TTopazExpressionStatement(Stmt).Expression.Kind in
            TopazDummyExpressionStatements)) then
          Stmts.Add(Stmt)
        else if Assigned(Stmt) then
          Stmt.Free;
      end;
      Result := TTopazBlockStatement.Create(Stmts);
      Stmts := nil;
    finally
      if Assigned(Stmts) then
        Stmts.Free;
    end;
  end;

  function IsHandlerStart: Boolean;
  var
    Peek: TTopazSourceLexer;
    Token: TTopazSourceToken;

    function NextSignificant: TTopazSourceToken;
    begin
      repeat
        Result := Peek.NextToken;
      until Result.Kind <> stkDocComment;
    end;

  begin
    Result := False;
    if FCurrent.Kind <> stkIdentifier then
      exit;

    Peek := FLexer.Clone;
    try
      Token := NextSignificant;
      while Token.Kind in [stkDot, stkComma] do begin
        if NextSignificant.Kind <> stkIdentifier then
          exit;
        Token := NextSignificant;
      end;
      Result := (Token.Kind = stkColon) or (Token.Kind = stkAs);
      if Token.Kind = stkAs then
        Result := (NextSignificant.Kind = stkIdentifier) and
          (NextSignificant.Kind = stkColon);
    finally
      Peek.Free;
    end;
  end;

  function ParseHandlerBody(const AAlias: TTopazSourceToken;
    AHasAlias: Boolean): TTopazBlockStatement;
  var
    Stmt: TTopazStatement;
    Stmts: TTopazStatements;
    Source: TTopazVarConstExpression;
  begin
    Stmts := TTopazStatements.Create;
    try
      if AHasAlias then begin
        Source := TTopazVarConstExpression.Create(TTopazSourceToken.Create(
          stkIdentifier, 'exception', AAlias.StartPos, AAlias.EndPos), True);
        Source.SetPos(AAlias.StartPos, AAlias.EndPos);
        Stmt := TTopazVarConstDeclStatement.Create(AAlias, nil, Source, False);
        Stmt.SetPos(AAlias.StartPos, AAlias.EndPos);
        Stmts.Add(Stmt);
      end;

      repeat
        Stmt := StmtDeclaration(True);
        if Assigned(Stmt) then
          Stmts.Add(Stmt);
        UpdateLastDoc;
      until (FCurrent.Kind in [stkElse, stkFinally, stkEnd, stkEOF]) or
        IsHandlerStart;

      if Stmts.Count = Ord(AHasAlias) then
        raise ETopazSyntaxError.Create(FPrevious.StartPos, FPrevious.EndPos,
          secIllegalExpression, []);

      Result := TTopazBlockStatement.Create(Stmts);
      Stmts := nil;
    finally
      if Assigned(Stmts) then
        Stmts.Free;
    end;
  end;

begin
  StartPos := FPrevious.StartPos;
  Result := nil;
  Handlers := TTopazTryExceptionHandlers.Create;
  TryBody := nil;
  FinallyBody := nil;
  try
    TryBody := ParseBlockUntil([stkExcept, stkFinally, stkEnd]);

    if Match([stkExcept]) then begin
      if Match([stkOf]) then begin
        while not (FCurrent.Kind in [stkFinally, stkEnd, stkEOF]) do begin
          HandlerTypes := TTopazExpressions.Create;
          HandlerBody := nil;
          try
            if (Handlers.Count > 0) and Match([stkElse]) then begin
              HandlerBody := ParseBlockUntil([stkFinally, stkEnd]);
              Handlers.Add(TTopazTryExceptionHandler.Create(HandlerTypes,
                HandlerBody));
              HandlerTypes := nil;
              HandlerBody := nil;
              break;
            end;

            repeat
              ExceptionType := ElmtTypeDecl;
              HandlerTypes.Add(ExceptionType);
            until not Match([stkComma]);
            AliasName := Default(TTopazSourceToken);
            HasAlias := Match([stkAs]);
            if HasAlias then begin
              Expect(stkIdentifier);
              AliasName := FPrevious;
              HasAlias := TopazUpperCase(AliasName.Term) <> 'EXCEPTION';
            end;
            Expect(stkColon);
            HandlerBody := ParseHandlerBody(AliasName, HasAlias);
            Handlers.Add(TTopazTryExceptionHandler.Create(HandlerTypes,
              HandlerBody));
            HandlerTypes := nil;
            HandlerBody := nil;
          finally
            if Assigned(HandlerTypes) then
              HandlerTypes.Free;
            if Assigned(HandlerBody) then
              HandlerBody.Free;
          end;
        end;
        if Handlers.Count = 0 then
          raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos,
            secIllegalExpression, []);
      end else begin
        HandlerTypes := TTopazExpressions.Create;
        HandlerBody := nil;
        try
          HandlerBody := ParseBlockUntil([stkFinally, stkEnd]);
          Handlers.Add(TTopazTryExceptionHandler.Create(HandlerTypes,
            HandlerBody));
          HandlerTypes := nil;
          HandlerBody := nil;
        finally
          if Assigned(HandlerTypes) then
            HandlerTypes.Free;
          if Assigned(HandlerBody) then
            HandlerBody.Free;
        end;
      end;
    end;

    if Match([stkFinally]) then
      FinallyBody := ParseBlockUntil([stkEnd]);

    if (Handlers.Count = 0) and not Assigned(FinallyBody) then
      raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos,
        secIllegalExpression, []);

    Expect(stkEnd);
    Expect(stkSemicolon);
    Result := TTopazTryStatement.Create(TryBody, Handlers, FinallyBody);
    TryBody := nil;
    Handlers := nil;
    FinallyBody := nil;
    Result.StartPos := StartPos;
    Result.EndPos := FPrevious.EndPos;
  finally
    if Assigned(TryBody) then
      TryBody.Free;
    if Assigned(Handlers) then
      Handlers.Free;
    if Assigned(FinallyBody) then
      FinallyBody.Free;
  end;
end;

function TTopazXParser.StmtRaise: TTopazStatement;
var
  Expr: TTopazExpression = nil;
  StartPos: TTopazSourcePosition;
begin
  StartPos := FPrevious.StartPos;
  try
    if not Check(stkSemicolon) then
      Expr := ElmtExpression(False);
    Expect(stkSemicolon);
    Result := TTopazRaiseStatement.Create(Expr);
    Expr := nil;
    Result.SetPos(StartPos, FPrevious.EndPos);
  finally
    if Assigned(Expr) then
      Expr.Free;
  end;
end;

function TTopazXParser.StmtWhile: TTopazStatement;
var
  SPos: TTopazSourcePosition;
  Expr: TTopazExpression;
  Body: TTopazStatement = nil;
  Stmts: TTopazStatements;
begin
  SPos := FPrevious.StartPos;
  Expr := ElmtExpression();

  if not Check(stkDo) then Expr.Free;
  Expect(stkDo);

  if not Check(stkSemicolon) then begin
    try
      if Check(stkEnd) then
        Expect(stkBegin);
      Body := StmtDeclaration();
    except
      on Exception do begin
        Expr.Free;
        raise;
      end;
    end;
  end else Expect(stkSemicolon);

  if not Assigned(Body) then
    Body := TTopazBlockStatement.Create(TTopazStatements.Create)
  else if not (Body is TTopazBlockStatement) then begin
    Stmts := TTopazStatements.Create;
    Stmts.Add(Body);
    Body := TTopazBlockStatement.Create(Stmts);
  end;

  Result := TTopazWhileStatement.Create(Expr, Body);
  Result.StartPos := SPos;

  if TTopazBlockStatement(Body).Statements.Empty then
    Result.EndPos := FPrevious.EndPos
  else
    Result.EndPos := TTopazBlockStatement(Body).Statements.Last.EndPos;
end;

function TTopazXParser.StmtExit: TTopazStatement;
var
  Code: TTopazExpression = nil;
  Pos: TTopazSourcePosition;
  Stop: Boolean = False;
begin
  Result := nil;
  Pos := FPrevious.StartPos;

  Stop := Match([stkAsterisk]);

  if not Check(stkSemicolon) then
    Code := ElmtExpression(False);

  if not Check(stkSemicolon) and Assigned(Code) then
    FreeAndNil(Code);

  Expect(stkSemicolon);

  if Stop then
    Result := TTopazProgramExitStatement.Create(Code)
  else
    Result := TTopazExitStatement.Create(Code);
  Result.SetPos(Pos, FPrevious.EndPos);
end;

function TTopazXParser.StmtYield: TTopazStatement;
var
  Expr: TTopazExpression = nil;
  Pos: TTopazSourcePosition;
begin
  try
    Expr := ElmtExpression(False);
    Pos := Expr.StartPos;
    Expect(stkSemicolon);
    Result := TTopazYieldStatement.Create(Expr);
    Expr := nil;
    Result.SetPos(Pos, FPrevious.EndPos);
  except
    if Assigned(Expr) then
      Expr.Free;
    raise;
  end;
end;

function TTopazXParser.StmtUse: TTopazStatement;
var
  Part: TTopazUseStatementPart;
  C: UnicodeChar;
  N, A: TTopazSourceToken;
begin
  Result := TTopazUseStatement.Create;
  Result.SetPos(FPrevious.StartPos, FPrevious.EndPos);

  try
    repeat
      Part := TTopazUseStatement(Result).AddPart;

      if not Match([stkPackage, stkModule, stkIdentifier]) then
        raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos, secIllegalExpression, []);

      case FPrevious.Kind of
        stkPackage:
          Part.Kind := spkPackage;
        stkModule:
          Part.Kind := spkModule;
        stkIdentifier:
          Part.Kind := spkNormal;
      end;

      if FPrevious.Kind <> stkIdentifier then
        Expect(stkIdentifier);

      if IsBuiltInType(FPrevious.Term) then
        raise ETopazSyntaxError.Create(FPrevious.StartPos, FPrevious.EndPos, secReservedName, [FPrevious.Term]);

      Part.Namespace.Add(FPrevious);

      if Part.Kind <> spkPackage then begin
        while Match([stkDot]) do begin
          Expect(stkIdentifier);

          if IsBuiltInType(FPrevious.Term) then
            raise ETopazSyntaxError.Create(FPrevious.StartPos, FPrevious.EndPos, secReservedName, [FPrevious.Term]);

          Part.Namespace.Add(FPrevious);
        end;

        if Match([stkRoundLeft]) then begin
          if Match([stkAsterisk]) then
            Part.Elements.Add(TTopazSourceTokenPair.Create(FPrevious, FPrevious))
          else repeat
            Expect(stkIdentifier);
            N := FPrevious;

            if Match([stkAs]) then begin
              Expect(stkIdentifier);
              A := FPrevious;
            end else A := Default(TTopazSourceToken);

            if IsBuiltInType(A.Term) then
              raise ETopazSyntaxError.Create(A.StartPos, A.EndPos, secReservedName, [A.Term]);
            if IsBuiltInType(N.Term) then
              raise ETopazSyntaxError.Create(N.StartPos, N.EndPos, secReservedName, [N.Term]);

            Part.Elements.Add(TTopazSourceTokenPair.Create(N, A));
          until not Match([stkComma]);

          Expect(stkRoundRight);
        end else if Match([stkAs]) then begin
          Expect(stkIdentifier);

          if IsBuiltInType(FPrevious.Term) then
            raise ETopazSyntaxError.Create(FPrevious.StartPos, FPrevious.EndPos, secReservedName, [FPrevious.Term]);

          Part.NamespaceAlias := TopazUpperCase(FPrevious.Term);
        end;
      end;

      if (Part.Kind <> spkNormal) and Match([stkIn]) then begin
        Match([stkString]);
        Part.Path := FPrevious.Term;

        for C in UnicodeString('\/') do
          FPrevious.Term := UnicodeStringReplace(FPrevious.Term, C, DirectorySeparator, [rfReplaceAll]);
      end;
    until not Match([stkComma]);

    Expect(stkSemicolon);
    Result.EndPos := FPrevious.EndPos;
  except
    on e: Exception do begin
      FreeAndNil(Result);
      raise;
    end;
  end;
end;

function TTopazXParser.StmtCase: TTopazStatement;
var
  CS: TTopazCaseStatement absolute Result;
  Expr: TTopazExpression = nil;
  Stmt: TTopazStatement = nil;
begin
  Result := TTopazCaseStatement.Create;
  Result.SetPos(FPrevious.StartPos, FPrevious.EndPos);

  try
    CS.Value := ElmtExpression(false);
    Expect(stkOf);

    while not Match([stkEnd]) and not Assigned(CS.DefaultCase) do begin
      if Match([stkElse]) then begin
        if Match([stkSemicolon]) then
          Stmt := nil
        else
          Stmt := StmtDeclaration();

        CS.DefaultCase := TTopazCaseStatementPart.Create(nil, Stmt);
      end else begin
        Expr := ElmtExpressions(False, [], False, False);

        //for Expr

        Expect(stkColon);
        if Match([stkSemicolon]) then
          Stmt := nil
        else
          Stmt := StmtDeclaration();

        CS.Cases.Add(TTopazCaseStatementPart.Create(Expr, Stmt));
        Expr := nil;
      end;
      Stmt := nil;
    end;

    Expect(stkSemicolon);
    Result.EndPos := FPrevious.EndPos;
  except
    if Assigned(Result) then
      FreeAndNil(Result);
    if Assigned(Expr) then
      Expr.Free;
    if Assigned(Stmt) then
      Stmt.Free;

    raise;
  end;
end;

function TTopazXParser.AsmBlockStatements(const AStart: TTopazSourcePosition;
  ASkip: SizeInt; AIsFunction: Boolean; ADeclaration: TTopazStatement): TTopazStatements;

  function TypeName(AExpr: TTopazExpression): UnicodeString;
  begin
    Result := '';
    if Assigned(AExpr) then
      if AExpr.ClassType = TTopazTypeDeclExpression then
        Result := TTopazTypeDeclExpression(AExpr).Identifier.Term
      else
        Result := 'auto';
  end;

  function Listing(const ASource: UnicodeString): UnicodeString;
  var
    Line: UnicodeString = '';
    Quote: WideChar = #0;
    InBrace: Boolean = False;
    Count: SizeInt = 0;
    I: SizeInt = 1;
    C: WideChar;

    procedure Flush;
    begin
      Line := Trim(Line);
      if Line <> '' then begin
        if Result <> '' then
          Result := Result + LineEnding;
        if Line[Length(Line)] = ':' then
          Result := Result + Line
        else begin
          Result := Result + '  ' + UnicodeString(IntToStr(Count)) + ': ' + Line;
          Inc(Count);
        end;
      end;
      Line := '';
      Quote := #0;
    end;

  begin
    Result := '';
    while I <= Length(ASource) do begin
      C := ASource[I];
      if (C = #10) or (C = #13) then begin
        InBrace := False;
        Flush;
      end else if InBrace then
        InBrace := C <> '}'
      else if Quote <> #0 then begin
        Line := Line + C;
        if (C = '\') and (Quote = '"') and (I < Length(ASource)) then begin
          Inc(I);
          Line := Line + ASource[I];
        end else if C = Quote then
          Quote := #0;
      end else if C = '{' then
        InBrace := True
      else if (C = '/') and (I < Length(ASource)) and (ASource[I + 1] = '/') then begin
        while (I < Length(ASource)) and (ASource[I + 1] <> #10) do
          Inc(I);
      end else if C <= ' ' then begin
        if (Line <> '') and (Line[Length(Line)] <> ' ') then
          Line := Line + ' ';
      end else begin
        if (C = '''') or (C = '"') then
          Quote := C;
        Line := Line + C;
      end;
      Inc(I);
    end;
    Flush;
  end;

var
  Code, Generated, FileName: TTopazSourceString;
  Context: TTopazAsmContext;
  Words: TTopazAsmWords;
  Native: TTopazAsmBytes;
  Fragment: TTopazXParser;
  Declaration: TTopazFuncDeclStatement;
  Stmt: TTopazStatement;
  Position: TTopazSourcePosition;
  I: SizeInt;
begin
  Result := nil;
  if not FLexer.ReadRawBlock(AStart, ASkip, Code) then
    raise ETopazSyntaxError.Create(AStart, AStart, secExpected, ['end', 'end of file']);

  Context := Default(TTopazAsmContext);
  Context.FirstLine := AStart.Line;
  Context.IsFunction := AIsFunction;
  Context.IsGenerator := FInGenerator;
  if AIsFunction then begin
    Declaration := TTopazFuncDeclStatement(ADeclaration);
    Context.IsGenerator := fpfGenerator in Declaration.Prototype.Flags;
    Context.ReturnType := TypeName(Declaration.Prototype.ReturnType);
    SetLength(Context.Params, Declaration.Prototype.Params.Count);
    for I := 0 to Declaration.Prototype.Params.Count - 1 do begin
      Context.Params[I].Name := Declaration.Prototype.Params[I].Name.Term;
      Context.Params[I].TypeName := TypeName(Declaration.Prototype.Params[I].ParamXType);
      if (Declaration.Prototype.Params[I].ParamXType is TTopazTypeDeclArrayExpression) and
         (Declaration.Prototype.Params[I].ParamRefType in [prfDefault, prfConst]) then
        Context.Params[I].ElementName := TypeName(TTopazTypeDeclArrayExpression(
          Declaration.Prototype.Params[I].ParamXType).ArrayType);
    end;
  end;

  try
    Generated := TopazAsmAssemble(Code, Context, Words, Native);
    if AIsFunction then begin
      TTopazFuncDeclStatement(ADeclaration).NativeCode := Native;
      TTopazFuncDeclStatement(ADeclaration).AsmListing := Listing(Code);
    end;
  except
    on E: ETopazAsm do begin
      Position := AStart;
      Position.Line := E.Line;
      Position.Column := 1;
      raise ETopazSyntaxError.Create(Position, Position, secCustom,
        [E.Text]);
    end;
  end;

  FileName := AStart.FileName;
  for I := 2 to Context.FirstLine do
    Generated := #10 + Generated;

  Result := TTopazStatements.Create;
  Fragment := TTopazXParser.Create(FVM);
  try
    try
      Fragment.FInGenerator := Context.IsGenerator;
      Fragment.FLexer.Load(FileName, Generated);
      Fragment.FCurrent := TTopazSourceToken.Create(stkEOF, 'EOF',
        TTopazSourcePosition.Empty, TTopazSourcePosition.Empty);
      Fragment.Next;
      while not Fragment.Check(stkEOF) do begin
        Stmt := Fragment.StmtDeclaration(True);
        if Assigned(Stmt) then
          Result.Add(Stmt);
      end;
    except
      FreeAndNil(Result);
      raise;
    end;
  finally
    Fragment.Free;
  end;
end;

function TTopazXParser.StmtAsm: TTopazStatement;
var
  Start, Finish: TTopazSourcePosition;
  Statements: TTopazStatements;
begin
  Start := FPrevious.StartPos;
  Statements := AsmBlockStatements(Start, 3, False, nil);
  Finish := Start;
  Next;
  Result := TTopazBlockStatement.Create(Statements);
  Result.SetPos(Start, Finish);
  try
    if not Check(stkEOF) then
      Expect(stkSemicolon);
  except
    FreeAndNil(Result);
    raise;
  end;
end;

function TTopazXParser.ElmtExpression(const AWithAsgn: Boolean;
  const ATypeDeclAsgn: Boolean; AArraySpreads: Boolean): TTopazExpression;
var
  Token: TTopazSourceToken;
  Expr, Pom: TTopazExpression;
  StartPos: TTopazSourcePosition;
begin
  Result := nil;
  StartPos := FCurrent.StartPos;

  if AArraySpreads and Check(stkRangeDots) then begin
    Expect(stkRangeDots);
    Expect(stkIdentifier);
    Result := TTopazArraySpreadExpression.Create(FPrevious);
    Result.SetPos(StartPos, FPrevious.EndPos);
    exit;
  end;

  try
    if ATypeDeclAsgn then
      Result := ElmtNilCoalescing
    else
      Result := ElmtRelational;
  except
    on Expr: Exception do begin
      if Assigned(Result) then
        FreeAndNil(Result);

      raise;
    end;
  end;

  if AWithAsgn and Match([stkAssign, stkPlusEqual..stkPowEqual]) then begin
    Token := FPrevious;
    Expr := ElmtExpression(AWithAsgn);

    if Result.Kind = ekVarConst then begin
      Pom := Result;
      try
        Result := TTopazAssignmentExpression.Create(TTopazVarConstExpression(Result).Identifier, Token, Expr);
      finally
        Pom.Free;
      end;
    end else if Assigned(Expr) and ((Result.Kind in [ekRetrieve, ekVia]) or ((Result.Kind = ekCall) and TTopazCallExpression(Result).ArrayStyled)) then
      Result := TTopazComplexAssignmentExpression.Create(Result, Expr, Token)
    else begin
      if Assigned(Expr) then
        FreeAndNil(Expr);
      if Assigned(Result) then
        FreeAndNil(Result);

      raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos, secInvalidAssignment, []);
    end;
  end;

  if not (Result.Kind in [ekAssignment, ekComplexAssignment]) and not ATypeDeclAsgn and Match([stkRangeDots]) then begin
    Expr := ElmtExpression(false, true);
    Result := TTopazTypeDeclRangeExpression.Create(Result, Expr);
  end;

  Result.SetPos(StartPos, FPrevious.EndPos);
end;

function TTopazXParser.ElmtExpressions(const AWithAsgn: Boolean;
  const ATokensStop: TTopazSourceTokenKinds; AArraySpreads, AAllowNamed: Boolean
  ): TTopazExpression;
var
  P: array of TTopazExpression = nil;
  SPos: TTopazSourcePosition;
  I, NamedStart: SizeInt;
  IsNamed: Boolean = False;
  Name: TTopazSourceToken;
begin
  Result := nil;
  SetLength(P, 0);
  SPos := FCurrent.StartPos;
  NamedStart := -1;

  try
    if not Match(ATokensStop, false) then
    repeat
      SetLength(P, Length(P)+1);
      P[High(P)] := nil;

      if AAllowNamed and (IsNamed or ((FCurrent.Kind = stkIdentifier) and
        (FLexer.PeekToken.Kind = stkColon))) then begin
        if not IsNamed then
          NamedStart := High(P);

        Name := FCurrent;
        Expect(stkIdentifier);
        Expect(stkColon);
        P[High(P)] := TTopazNamedPackExpressionItem.Create(TTopazXLiteralExpression.Create(Name, FVM.CreateObjectUnicode(TopazUpperCase(Name.Term))), ElmtExpression(false, false, false));

        if IsNamed then
          for I := NamedStart to High(P) - 1 do
            if TTopazXManagedObject(TTopazXLiteralExpression(TTopazNamedPackExpressionItem(P[I]).Name).ObjectPtr).Compare(TTopazXManagedObject(TTopazXLiteralExpression(TTopazNamedPackExpressionItem(P[High(P)]).Name).ObjectPtr)) = 0 then
              raise ETopazSyntaxError.Create(P[High(P)].StartPos, P[High(P)].EndPos, secDuplicateIdentifier, [TopazUpperCase(Name.Term)]);

        IsNamed := True;
      end else P[High(P)] := ElmtExpression(AWithAsgn, false, true);
    until not Match([stkComma]);
  except
    on e: Exception do begin
      for I := Low(P) to High(P) do
        if Assigned(P[I]) then
          P[I].Free;

      raise;
    end;
  end;

  Result := TTopazPackExpression.Create;
  TTopazPackExpression(Result).Elements.SetArray(P);
  if Length(P) = 0 then
    Result.SetPos(SPos, SPos)
  else
    Result.SetPos(SPos, FPrevious.EndPos);
end;

function TTopazXParser.ElmtRelational: TTopazExpression;
begin
  Result := ElmtBinary(@ElmtNilCoalescing, @ElmtNilCoalescing, [stkEqual, stkNotEqual,
    stkLess, stkLessEqual, stkGreater, stkGreaterEqual, stkIn,
    stkIs]);
end;

function TTopazXParser.ElmtNilCoalescing: TTopazExpression;
begin
  Result := ElmtBinary(@ElmtComplex, @ElmtComplex, [stkNilCoalescing]);
end;

function TTopazXParser.ElmtComplex: TTopazExpression;
begin
  Result := ElmtBinary(@ElmtMultiOrCast, @ElmtMultiOrCast, [stkPlus, stkMinus,
    stkOr, stkXor]);
end;

function TTopazXParser.ElmtMultiOrCast: TTopazExpression;
begin
  Result := ElmtBinary(@ElmtPower, @ElmtPower, [stkAsterisk, stkAnd, stkDivI,
    stkDivR, stkMod, stkShl, stkShr, stkDifference, stkAs]);
end;

function TTopazXParser.ElmtPower: TTopazExpression;
begin
  Result := ElmtBinary(@ElmtUnary, @ElmtUnary, [stkPower]);
end;

function TTopazXParser.ElmtUnary: TTopazExpression;
var
  Op: TTopazSourceToken;
begin
  if Match([stkRef]) then begin
    Op := FPrevious;
    Result := ElmtUnary();
    if Result.Kind <> ekVarConst then begin
      Result.Free;
      raise ETopazSyntaxError.Create(Op.StartPos, FPrevious.EndPos, secIllegalExpression, []);
    end;
    Result := TTopazRefExpression.Create(Result, Op);
  end else if Match([stkNot, stkPlus, stkMinus]) then begin
    Op := FPrevious;
    Result := ElmtUnary();
    Result := TTopazUnaryExpression.Create(Result, Op);
  end else Result := ElmtCall();
end;

function TTopazXParser.ElmtBinary(const AFirst,
  ASecond: TTopazParserBinaryOperation; const AKinds: TTopazSourceTokenKinds
  ): TTopazExpression;
var
  Op: TTopazSourceToken;
  Bin: TTopazBinaryExpression absolute Result;
  Expr: TTopazExpression = nil;
begin
  Result := AFirst();

  while Match(AKinds) do begin
    Op := FPrevious;
    Expr := nil;

    try
      Expr := ASecond();
    except
      on E: Exception do begin
        if Assigned(Expr) then
          Expr.Free;
        if Assigned(Result) then
          Result.Free;

        Result := nil;
        raise;
      end;
    end;

    Result := TTopazBinaryExpression.Create(Result, Expr, Op);

    // constant evaluation while parsing (optimization)
    //...
  end;
end;

function TTopazXParser.ElmtCall: TTopazExpression;
var
  P: TTopazSourceTokenKind;
  Args: TTopazExpression;
begin
  Result := ElmtBasic;

  while True do begin
    if Match([stkRoundLeft, stkSquareLeft]) then begin
      if FPrevious.Kind = stkRoundLeft then
        P := stkRoundRight
      else
        P := stkSquareRight;

      Args := ElmtExpressions(False, [P]);
      Result := TTopazCallExpression.Create(Result, Args, P = stkSquareRight);

      if not Check(P) and Assigned(Result) then Result.Free;
      Expect(P);
      Result.SetPos(TTopazCallExpression(Result).Callee.StartPos,
        FPrevious.EndPos);
    end else if Match([stkDot]) then begin
      CheckNilCondition(Result);

      if not Match([stkType, stkAttribute]) then begin
        if not Check(stkIdentifier) and Assigned(Result) then
          FreeAndNil(Result);
        Expect(stkIdentifier);
      end;

      Result := TTopazRetrieveExpression.Create(Result, FPrevious);
    end else break;
  end;
end;

function TTopazXParser.ElmtBasic: TTopazExpression;

  procedure AnalyzeChar; inline;
  var
    V: QWord = 0;
  begin
    Next;
    TryStrToQWord(FPrevious.Term{%H-}, V);

    if V > 127 then
      Result := TTopazXLiteralExpression.Create(FPrevious, FVM.CreateObjectWideChar(WideChar(V)))
    else
      Result := TTopazXLiteralExpression.Create(FPrevious, FVM.CreateObjectChar(Char(V)));
  end;

  procedure AnalyzeInteger; inline;
  var
    Vw: QWord = 0;
    Vi: Int64 = 0;
  begin
    Next;
    TryStrToQWord(FPrevious.Term{%H-}, Vw);
    TryStrToInt64(FPrevious.Term{%H-}, Vi);

    if Vw > QWord(High(Int64)) then
      Result := TTopazXLiteralExpression.Create(FPrevious, FVM.CreateObjectLongNatural(Vw))
    else if Vi <= High(LongInt) then
      Result := TTopazXLiteralExpression.Create(FPrevious, FVM.CreateObjectInteger(Vi))
    else Result := TTopazXLiteralExpression.Create(FPrevious, FVM.CreateObjectLongInteger(Vi));
  end;

  procedure AnalyzeSubexpression; inline;
  var
    E: TTopazExpression;
    StartPos: TTopazSourcePosition;
  begin
    StartPos := FCurrent.StartPos;
    Next;
    E := ElmtExpression();
    Expect(stkRoundRight);
    E.SetPos(StartPos, FPrevious.EndPos);
    Result := E;
  end;

  procedure AnalyzeVia; inline;
  var
    Kw: TTopazSourceToken;
  begin
    Next;
    Kw := FPrevious;
    Expect(stkIdentifier);
    Result := TTopazViaExpression.Create(Kw, FPrevious);
  end;

  procedure AnalyzeList; inline;
  var
    Prev: TTopazSourceToken;
  begin
    Prev := FCurrent;
    Next;
    Result := ElmtExpressions(false, [stkSquareRight]);

    if not Check(stkSquareRight) then
      FreeAndNil(Result);

    Expect(stkSquareRight);
    Result := TTopazListExpression.Create(Prev, FPrevious, Result);
  end;

  procedure AnalyzeMap; inline;
  var
    Prev: TTopazSourceToken;
    Keys, Values: TTopazPackExpression;
  begin
    Prev := FCurrent;
    Next;

    Keys := TTopazPackExpression.Create;
    Values := TTopazPackExpression.Create;
    try
      while not Match([stkSquareRight]) do begin
        Keys.Elements.Add(ElmtExpression(false));
        Expect(stkColon);
        Values.Elements.Add(ElmtExpression(false));

        if not Match([stkComma]) then begin
          Expect(stkSquareRight);
          break;
        end;
      end;
    except
      FreeAndNil(Keys);
      FreeAndNil(Values);
      raise;
    end;

    if not Keys.Elements.Empty then
      Keys.SetPos(Keys.Elements.First.StartPos, Keys.Elements.Last.EndPos)
    else
      Keys.SetPos(FPrevious.StartPos, FPrevious.StartPos);
    if not Values.Elements.Empty then
      Values.SetPos(Values.Elements.First.StartPos, Values.Elements.Last.EndPos)
    else
      Values.SetPos(FPrevious.StartPos, FPrevious.StartPos);

    Result := TTopazMapExpression.Create(Prev, FPrevious, Keys, Values);
  end;

begin
  Result := nil;

  case FCurrent.Kind of
    stkString: begin
      Next;
      Result := TTopazXLiteralExpression.Create(FPrevious, FVM.CreateObjectUnicode(FPrevious.Term));
    end;
    stkTrue, stkFalse: begin
      Next;
      Result := TTopazXLiteralExpression.Create(FPrevious, FVM.CreateObjectBoolean(FPrevious.Kind = stkTrue));
    end;
    stkFloat: begin
      Next;
      Result := TTopazXLiteralExpression.Create(FPrevious, FVM.CreateObjectFloat(StrToFloatDef(FPrevious.Term{%H-}, 0.0, TopazConvertFormatSettings)))
    end;
    stkNil: begin
      Next;
      Result := TTopazXLiteralExpression.Create(FPrevious,
        TTopazXVirtualMachine(FVM).GC.RetrieveLiteral(
          TTopazXManagedObject(TTopazXObject.New(
            TTopazXVirtualMachine(FVM),
            TTopazXVirtualMachine(FVM).BasicTypeByKind(okPointer), True))));
    end;
    stkSelf: begin
      Next;
      Result := TTopazSelfExpression.Create(FPrevious);
    end;
    stkIdentifier, stkResult, stkVarArgs, stkMapArgs: begin
      Next;
      Result := TTopazVarConstExpression.Create(FPrevious, true);
    end;
    stkChar:
      AnalyzeChar;
    stkInteger:
      AnalyzeInteger;
    stkRoundLeft:
      AnalyzeSubexpression;
    stkVia:
      AnalyzeVia;
    stkSquareLeft:
      AnalyzeList;
    stkMapSquareLeft:
      AnalyzeMap;
    stkInline:
      Result := ElmtInline();
    stkEnhancedString:
      Result := ElmtEnhancedString();
    stkCaret:
      Result := ElmtEvent();
    else raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos, secIllegalExpression, []);
  end;

  CheckNilCondition(Result);
end;

function TTopazXParser.ElmtEnhancedString: TTopazExpression;
var
  Es: TTopazEnhancedStringExpression absolute Result;
  Expr: TTopazExpression;
  PExpr: TTopazPackExpression;
  StartPos: TTopazSourcePosition;
begin
  Result := nil;
  StartPos := FCurrent.StartPos;
  Expect(stkEnhancedString);
  Result := TTopazEnhancedStringExpression.Create;
  Es.Elements.Add(TTopazXLiteralExpression.Create(FPrevious, FVM.CreateObjectUnicode(FPrevious.Term)));

  try
    while Match([stkEnhancedString, stkInterpolationStart]) do begin
      if FPrevious.Kind = stkEnhancedString then
        Es.Elements.Add(TTopazXLiteralExpression.Create(FPrevious, FVM.CreateObjectUnicode(FPrevious.Term)))
      else begin
        Expr := ElmtExpression(false);

        if Expr.Kind <> ekPack then begin
          PExpr := TTopazPackExpression.Create;
          PExpr.Elements.Add(Expr);
          PExpr.StartPos := Expr.StartPos;
          PExpr.EndPos := Expr.EndPos;
          Expr := PExpr;
        end;

        Expr := TTopazCallExpression.Create(TTopazVarConstExpression.Create(TTopazSourceToken.Create(stkIdentifier, 'UNICODESTRING', Expr.StartPos, Expr.EndPos), true), Expr, false);
        Es.Elements.Add(Expr);
        Expect(stkInterpolationEnd);
      end;
    end;

    Es.SetPos(StartPos, FPrevious.EndPos);
  except
    on Exception do begin
      FreeAndNil(Result);
      raise;
    end;
  end;
end;

function TTopazXParser.ElmtTypeDecl: TTopazExpression;
var
  Td: TTopazTypeDeclExpression;
  Exf, Ext: TTopazExpression;
  Ktk, Vtk: TTopazSourceToken;
  Proto: TTopazFunctionPrototypeDecl;
  StartPos: TTopazSourcePosition;
begin
  Result := nil;
  Exf := nil;
  Ext := nil;
  UpdateLastDoc;
  StartPos := FCurrent.StartPos;

  case FCurrent.Kind of
    stkIdentifier: begin
      Next;
      Result := TTopazTypeDeclExpression.Create(FPrevious);
    end;
    stkArray: begin
      Next;
      Expect(stkOf);
      Expect(stkIdentifier);
      Td := TTopazTypeDeclExpression.Create(FPrevious);
      Result := TTopazTypeDeclArrayExpression.Create(Td);
    end;
    stkMap: begin
      Next;
      Expect(stkOf);
      Expect(stkRoundLeft);
      Expect(stkIdentifier);
      Ktk := FPrevious;
      Expect(stkComma);
      Expect(stkIdentifier);
      Vtk := FPrevious;
      Expect(stkRoundRight);
      Result := TTopazTypeDeclMapExpression.Create(TTopazTypeDeclExpression.Create(Ktk), TTopazTypeDeclExpression.Create(Vtk));
    end;
    stkTask: begin
      Next;
      if Check(stkOf) then begin
        Expect(stkOf);
        Expect(stkIdentifier);
        Td := TTopazTypeDeclExpression.Create(FPrevious);
      end else
        Td := TTopazTypeDeclExpression.Create(TTopazSourceToken.Create(stkIdentifier, 'AUTO', FPrevious.EndPos, FCurrent.StartPos));

      Result := TTopazTypeDeclTaskExpression.Create(Td);
    end;
    stkEvent: begin
      Next;
      ParseEventPrototype(Proto);
      Result := TTopazTypeDeclEventExpression.Create(Proto);
    end;
    else begin
      try
        Exf := ElmtExpression(False, True);
        Expect(stkRangeDots);
        Ext := ElmtExpression(False, True);
        Result := TTopazTypeDeclRangeExpression.Create(Exf, Ext);
      except
        if Assigned(Exf) then
          Exf.Free;
        if Assigned(Ext) then
          Ext.Free;

        raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos, secInvalidTypeDeclaration, []);
      end;
    end;
  end;

  if Assigned(Result) then
    Result.SetPos(StartPos, FPrevious.EndPos);
end;

function TTopazXParser.ElmtInline: TTopazExpression;
var
  Ex1, Ex2, Ex3: TTopazExpression;
  StartPos: TTopazSourcePosition;
begin
  Result := nil;
  StartPos := FCurrent.StartPos;
  Expect(stkInline);

  if Check(stkIf) then begin
    Expect(stkIf);
    Ex1 := ElmtExpression(False);
    Expect(stkThen);
    Ex2 := ElmtExpression(True);
    Expect(stkElse);
    Ex3 := ElmtExpression(True);

    Result := TTopazInlineIfExpression.Create(Ex1, Ex2, Ex3);
    Result.SetPos(StartPos, FPrevious.EndPos);
  end else raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos, secInvalidInline, []);
end;

function TTopazXParser.ElmtEvent: TTopazExpression;
var
  Proto: TTopazFunctionPrototypeDecl = nil;
  SBody: TTopazStatement = nil;
  StartPos: TTopazSourcePosition;
begin
  Result := nil;
  StartPos := FCurrent.StartPos;
  Expect(stkCaret);

  try
    ParseEventPrototype(Proto, True);

    if FPrevious.Kind = stkArrow then
      SBody := TTopazExpressionStatement.Create(ElmtExpression(True))
    else if not Check(stkEnd) then
      SBody := TTopazBlockStatement.Create(StmtBlock())
    else
      Expect(stkEnd);
  except
    if Assigned(Proto) then
      Proto.Free;
    if Assigned(SBody) then
      SBody.Free;

    raise;
  end;

  Result := TTopazEventExpression.Create(Proto, SBody);
  Result.SetPos(StartPos, FPrevious.EndPos);
end;

procedure TTopazXParser.AnalyzeUnusedCodeEvent(constref
  AToken: TTopazSourceToken);
begin
  if Assigned(FOnTokenAnalysis) then
    FOnTokenAnalysis(AToken);
end;

constructor TTopazXParser.Create(AVM: TTopazVirtualMachineBase);
begin
  inherited Create;

  FLexer := TTopazSourceLexer.Create;
  FLexer.Data := TTopazSourceLexerData(AVM.GetPreprocessorEx);
  FLexer.OnUnusedCodeAnalysis := @AnalyzeUnusedCodeEvent;
  FHasError := false;
  FLastAttributes := nil;
  FVM := AVM;
  FOnTokenAnalysis := nil;
end;

destructor TTopazXParser.Destroy;
begin
  if Assigned(FLastAttributes) then
    FreeAndNil(FLastAttributes);

  FCurrent := Default(TTopazSourceToken);
  FPrevious := Default(TTopazSourceToken);
  FLastDoc := '';
  FLexer.Free;

  inherited Destroy;
end;

procedure TTopazXParser.Parse(const AFileName, ASource: TTopazSourceString; out
  AStatements: TTopazStatements; out AError: TTopazExceptionInfo;
  ARaiseOnError: Boolean);
var
  Stmt: TTopazStatement = nil;
  Reslv: TTopazXResolver;
  ModName: TTopazSourceString;
  Before: TTopazSourceSize;
begin
  try
    FHasError := false;
    AError.Clear;

    AStatements := TTopazStatements.Create;

    FLexer.Load(AFileName, ASource);
    FCurrent := TTopazSourceToken.Create(stkEOF, 'EOF', TTopazSourcePosition.Empty, TTopazSourcePosition.Empty);
    FLastDoc := '';

    if Assigned(FLastAttributes) then
      FreeAndNil(FLastAttributes);

    Next;

    if Match([stkModule]) then begin
      Expect(stkIdentifier);
      ModName := FPrevious.Term;

      while Match([stkDot]) do begin
        Expect(stkIdentifier);
        ModName += '.' + FPrevious.Term;
      end;

      if Pos(TopazLowerCase(ModName), TopazLowerCase(AFileName)) < 1 then
        raise ETopazSyntaxError.Create(FPrevious.StartPos, FCurrent.EndPos, secIllegalExpression, []);

      Expect(stkSemicolon);
    end;

    while not Check(stkEOF) do begin
      Before := FCurrent.StartPos.Index;
      try
        Stmt := StmtDeclaration(true);
      except
        if Assigned(Stmt) then
          FreeAndNil(Stmt);

        raise;
      end;

      if Assigned(Stmt) then
        AStatements.Add(Stmt)
      else if FCurrent.StartPos.Index = Before then
        break;

      Stmt := nil;
    end;

    Reslv := TTopazXResolver.Create(Self);
    try
      Reslv.Resolve(AStatements, nil);
    finally
      Reslv.Free;
    end;
  except
    on E: ETopazSyntaxError do begin
      AError.Occured := True;
      AError.Message := E.ToString;
      AError.Code := E.Code;
      AError.Kind := ETopazSyntaxError;
      FHasError := true;
      if ARaiseOnError then
        raise;
    end;
    on E: Exception do begin
      AError.Occured := True;
      AError.Message := TopazOtherErrorName + ': ' + e{%H-}.ToString;
      AError.Code := -1;
      AError.Kind := ETopazException;
      FHasError := true;
      if ARaiseOnError then
        raise;
    end;
  end;
end;

{ TTopazXResolver }

procedure TTopazXResolver.StartScope;
begin
  FScopes.Add(TTopazXResolverMap.Create());
end;

procedure TTopazXResolver.EndScope;
begin
  FScopes.Pop.Free;
end;

procedure TTopazXResolver.StartFunction(AReturns, AGenerator: Boolean);
begin
  SetLength(FFuncReturns, Length(FFuncReturns) + 1);
  FFuncReturns[High(FFuncReturns)] := AReturns;
  SetLength(FFuncGenerators, Length(FFuncGenerators) + 1);
  FFuncGenerators[High(FFuncGenerators)] := AGenerator;
end;

procedure TTopazXResolver.EndFunction;
begin
  Delete(FFuncReturns, High(FFuncReturns), 1);
  Delete(FFuncGenerators, High(FFuncGenerators), 1);
end;

function TTopazXResolver.ResolveLocalElement(const AToken: TTopazSourceToken
  ): SizeInt;
var
  Ec, Lvl: SizeInt;
begin
  Result := -1;
  Ec := FScopes.Count;

  for Lvl := Ec-1 downto 0 do begin
    if FScopes[Lvl].FindOnly(TopazUpperCase(AToken.Term)) then
      exit(Ec - Lvl - 1);
  end;
end;

procedure TTopazXResolver.DeclareElement(const AToken: TTopazSourceToken);
begin
  if FScopes.Empty then exit;

  FScopes.Last[TopazUpperCase(AToken.Term)] := False;
end;

procedure TTopazXResolver.DefineElement(const AToken: TTopazSourceToken);
begin
  if FScopes.Empty then exit;

  FScopes.Last[TopazUpperCase(AToken.Term)] := True;
end;

constructor TTopazXResolver.Create(const AParser: TTopazXParser);
begin
  inherited Create;

  FParser := AParser;
  FScopes := TTopazXResolverList.Create;
  FLoops := 0;
  FFuncReturns := nil;
end;

destructor TTopazXResolver.Destroy;
begin
  FScopes.Free;

  inherited Destroy;
end;

procedure TTopazXResolver.Visit(AStmt: TTopazStatement;
  const AKind: TTopazStatementKind; const AThread: TThread);
var
  I, J: SizeInt;
begin
  if not Assigned(AStmt) then exit;

  case AKind of
    skExpression:
      Resolve(TTopazExpressionStatement(AStmt).Expression, AThread);
    skBlock, skSynchronized: begin
      StartScope;
      Resolve(TTopazBlockStatement(AStmt).Statements, AThread);
      EndScope;
    end;
    skVarConstDecl: begin
      DeclareElement(TTopazVarConstDeclStatement(AStmt).Name);
      if Assigned(TTopazVarConstDeclStatement(AStmt).Expression) and
         (TTopazVarConstDeclStatement(AStmt).Expression.Kind = ekEvent) then
        DefineElement(TTopazVarConstDeclStatement(AStmt).Name);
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
    skRepeat: begin
      Inc(FLoops);
      StartScope;
      Resolve(TTopazRepeatStatement(AStmt).Body.Statements, AThread);
      Resolve(TTopazRepeatStatement(AStmt).Condition, AThread);
      EndScope;
      Dec(FLoops);
    end;
    skTryFinally, skTryExcept: begin
      Resolve(TTopazTryStatement(AStmt).Body, AThread);
      for I := 0 to TTopazTryStatement(AStmt).Handlers.Count - 1 do begin
        StartScope;
        DefineElement(TTopazSourceToken.Create(stkIdentifier, 'exception',
          AStmt.StartPos, AStmt.StartPos));
        for J := 0 to TTopazTryStatement(AStmt).Handlers[I].Types.Count - 1 do
          Resolve(TTopazTryStatement(AStmt).Handlers[I].Types[J], AThread);
        Resolve(TTopazTryStatement(AStmt).Handlers[I].Body, AThread);
        EndScope;
      end;
      Resolve(TTopazTryStatement(AStmt).FinallyBody, AThread);
    end;
    skRaise:
      Resolve(TTopazRaiseStatement(AStmt).Expression, AThread);
    skForSimple: begin
      Inc(FLoops);
      StartScope;
      Resolve(TTopazSimpleForStatement(AStmt).CounterType, AThread);
      Resolve(TTopazSimpleForStatement(AStmt).InitValue, AThread);
      Resolve(TTopazSimpleForStatement(AStmt).FinalValue, AThread);
      Resolve(TTopazSimpleForStatement(AStmt).Step, AThread);
      if TTopazSimpleForStatement(AStmt).CustomCounter then
        DeclareElement(TTopazSimpleForStatement(AStmt).Counter);
      Resolve(TTopazSimpleForStatement(AStmt).Body, AThread);
      EndScope;
      Dec(FLoops);
    end;
    skForeach: begin
      Inc(FLoops);
      StartScope;
      Resolve(TTopazForeachStatement(AStmt).Collection, AThread);
      Resolve(TTopazForeachStatement(AStmt).CounterType, AThread);
      if TTopazForeachStatement(AStmt).CustomCounter then
        DeclareElement(TTopazForeachStatement(AStmt).Counter);
      Resolve(TTopazForeachStatement(AStmt).Body, AThread);
      EndScope;
      Dec(FLoops);
    end;
    skBreak, skContinue: begin
      if FLoops <= 0 then
        raise ETopazSyntaxError.Create(AStmt.StartPos, AStmt.EndPos, secOutsideLoop, [IfThen(AStmt.Kind = skBreak, 'break', 'continue')]);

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
    skFuncDecl: begin
      StartFunction(
        Assigned(TTopazFuncDeclStatement(AStmt).Prototype.ReturnType) and
          not (fpfGenerator in TTopazFuncDeclStatement(AStmt).Prototype.Flags),
        fpfGenerator in TTopazFuncDeclStatement(AStmt).Prototype.Flags
      );
      StartScope;
      if Assigned(TTopazFuncDeclStatement(AStmt).Prototype.ReturnType) and
         not (fpfGenerator in TTopazFuncDeclStatement(AStmt).Prototype.Flags) then
        DefineElement(TTopazSourceToken.Create(stkIdentifier, 'RESULT',
          AStmt.StartPos, AStmt.EndPos));
      for I := 0 to TTopazFuncDeclStatement(AStmt).Prototype.Params.Count - 1 do
        DefineElement(TTopazFuncDeclStatement(AStmt).Prototype.Params[I].Name);

      if Assigned(TTopazFuncDeclStatement(AStmt).Body) and
         (TTopazFuncDeclStatement(AStmt).Body.Kind = skBlock) then
        Resolve(TTopazBlockStatement(TTopazFuncDeclStatement(AStmt).Body).Statements, AThread)
      else
        Resolve(TTopazFuncDeclStatement(AStmt).Body, AThread);

      EndScope;
      EndFunction;
    end;
    skPropertyDecl: begin
      if Assigned(TTopazPropertyDeclStatement(AStmt).Getter) then begin
        StartFunction(True, False);
        StartScope;
        DefineElement(TTopazSourceToken.Create(stkIdentifier, 'RESULT',
          AStmt.StartPos, AStmt.EndPos));
        Resolve(TTopazPropertyDeclStatement(AStmt).Getter, AThread);
        EndScope;
        EndFunction;
      end;
      if Assigned(TTopazPropertyDeclStatement(AStmt).Setter) then begin
        StartFunction(False, False);
        StartScope;
        DefineElement(TTopazSourceToken.Create(stkIdentifier, 'VALUE',
          AStmt.StartPos, AStmt.EndPos));
        Resolve(TTopazPropertyDeclStatement(AStmt).Setter, AThread);
        EndScope;
        EndFunction;
      end;
    end;
    skExtensionDecl:
      Resolve(TTopazExtensionDeclStatement(AStmt).Method, AThread);
    skFeatureDecl: begin
      Resolve(TTopazFeatureDeclStatement(AStmt).Methods, AThread);
      Resolve(TTopazFeatureDeclStatement(AStmt).Properties, AThread);
    end;
    skComponentDecl: begin
      Resolve(TTopazComponentDeclStatement(AStmt).Methods, AThread);
      Resolve(TTopazComponentDeclStatement(AStmt).Properties, AThread);
      Resolve(TTopazComponentDeclStatement(AStmt).DefaultConstructor, AThread);
      Resolve(TTopazComponentDeclStatement(AStmt).DefaultDestructor, AThread);
    end;
    skAttributeDecl:
      Resolve(TTopazAttributeDeclStatement(AStmt).Properties, AThread);
    skYield: begin
      if (Length(FFuncGenerators) = 0) or not FFuncGenerators[High(FFuncGenerators)] then
        raise ETopazSyntaxError.Create(AStmt.StartPos, AStmt.EndPos, secIllegalExpression, []);
      Resolve(TTopazYieldStatement(AStmt).Expression, AThread);
    end;
    skExit, skStop: begin
      if (AKind = skExit) and (Length(FFuncReturns) > 0) and Assigned(TTopazExitStatement(AStmt).CodeExpression) and not FFuncReturns[High(FFuncReturns)] then
        raise ETopazSyntaxError.Create(AStmt.StartPos, AStmt.EndPos, secFuncNotReturn, []);

      Resolve(TTopazExitStatement(AStmt).CodeExpression, AThread);
    end;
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

      for I := 0 to TTopazCaseStatement(AStmt).Cases.Count-1 do begin
        Resolve(TTopazCaseStatement(AStmt).Cases[I].Conditions, AThread);
        Resolve(TTopazCaseStatement(AStmt).Cases[I].Statement, AThread);
      end;
    end;

  end;
end;

function TTopazXResolver.Visit(AExpr: TTopazExpression;
  const AKind: TTopazExpressionKind; const AThread: TThread): Pointer;
var
  SC: TTopazXResolverMap;
  V: Boolean;
  I: SizeInt;
begin
  Result := nil;
  if not Assigned(AExpr) then exit;

  case AKind of
    ekVarConst: begin
      if not FScopes.Empty then begin
        SC := FScopes.Last;

        if SC.FindOnly(TopazUpperCase(TTopazVarConstExpression(AExpr).Identifier.Term), V) and not V then
          raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos, secIllegalExpression, []);
      end;

      AExpr.Resolve(ResolveLocalElement(TTopazVarConstExpression(AExpr).Identifier));
    end;
    ekUnary:
      Resolve(TTopazUnaryExpression(AExpr).Operand, AThread);
    ekRef: begin
      if TTopazRefExpression(AExpr).Operand.Kind <> ekVarConst then
        raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos, secIllegalExpression, []);
      Resolve(TTopazRefExpression(AExpr).Operand, AThread);
    end;
    ekBinary: begin
      Resolve(TTopazBinaryExpression(AExpr).Left, AThread);
      Resolve(TTopazBinaryExpression(AExpr).Right, AThread);
    end;
    ekRetrieve: begin
      Resolve(TTopazRetrieveExpression(AExpr).Element, AThread);
      AExpr.Resolve(ResolveLocalElement(TTopazRetrieveExpression(AExpr).Identifier));
    end;
    ekPack: begin
      for I := 0 to TTopazPackExpression(AExpr).Elements.Count-1 do
        Resolve(TTopazPackExpression(AExpr).Elements[I], AThread);
    end;
    ekCall: begin
      Resolve(TTopazCallExpression(AExpr).Callee, AThread);
      Resolve(TTopazCallExpression(AExpr).Arguments, AThread);
    end;
    ekAssignment: begin
      if (TopazUpperCase(TTopazAssignmentExpression(AExpr).Identifier.Term) = 'RESULT') and (Length(FFuncReturns) > 0) and not FFuncReturns[High(FFuncReturns)] then
        raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos, secFuncNotReturn, []);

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
    ekTypeDeclMap: begin
      Resolve(TTopazTypeDeclMapExpression(AExpr).KeyType, AThread);
      Resolve(TTopazTypeDeclMapExpression(AExpr).ValueType, AThread);
    end;
    ekInlineIf: begin
      Resolve(TTopazInlineIfExpression(AExpr).Condition, AThread);
      Resolve(TTopazInlineIfExpression(AExpr).TrueExpr, AThread);
      Resolve(TTopazInlineIfExpression(AExpr).FalseExpr, AThread);
    end;
    ekEvent: begin
      with TTopazEventExpression(AExpr) do begin
        if not Assigned(Body) then
          exit;

        StartFunction(
          Assigned(Proto.ReturnType) and not (fpfGenerator in Proto.Flags),
          fpfGenerator in Proto.Flags
        );
        StartScope;
        if Assigned(Proto.ReturnType) and not (fpfGenerator in Proto.Flags) then
          DefineElement(TTopazSourceToken.Create(stkIdentifier, 'RESULT',
            AExpr.StartPos, AExpr.EndPos));
        for I := 0 to Proto.Params.Count - 1 do
          DefineElement(Proto.Params[I].Name);

        if Body.Kind = skBlock then
          Self.Resolve(TTopazBlockStatement(Body).Statements, AThread)
        else
          Self.Resolve(Body, AThread);

        EndScope;
        EndFunction;
      end;
    end;

  end;
end;

procedure TTopazXResolver.Resolve(const AStmts: TTopazStatements;
  const AThread: TThread);
var
  I: SizeInt;
begin
  if Assigned(AStmts) then
    for I := 0 to AStmts.Size-1 do
      Resolve(AStmts[I], AThread);
end;

procedure TTopazXResolver.Resolve(const AStmt: TTopazStatement;
  const AThread: TThread);
begin
  if Assigned(AStmt) then
    AStmt.Accept(self, AThread);
end;

procedure TTopazXResolver.Resolve(const AExpr: TTopazExpression;
  const AThread: TThread);
begin
  if Assigned(AExpr) then
    AExpr.Accept(self, AThread);
end;

{ TTopazXEmitterNames }

function TTopazXEmitterNames.AddName(const AName: TTopazSourceString): UInt32;
begin
  Result := Hash(AName);
  Element[Result] := AName;
end;

function TTopazXEmitter.FindUseDescriptor(
  const ADescriptor: TTopazXUseDescriptor): SizeInt;
var
  I, J, K: SizeInt;
  ExistingPart, NewPart: TTopazXUsePartDescriptor;
  IsEqual: Boolean;
begin
  for I := 0 to High(FUses) do begin
    if Length(FUses[I].Parts) <> Length(ADescriptor.Parts) then
      continue;

    IsEqual := True;
    for J := 0 to High(ADescriptor.Parts) do begin
      ExistingPart := FUses[I].Parts[J];
      NewPart := ADescriptor.Parts[J];
      if (ExistingPart.Kind <> NewPart.Kind) or
         (ExistingPart.Position <> NewPart.Position) or
         (ExistingPart.Path <> NewPart.Path) or
         (ExistingPart.ImportAll <> NewPart.ImportAll) or
         (Length(ExistingPart.Namespace) <> Length(NewPart.Namespace)) or
         (Length(ExistingPart.Names) <> Length(NewPart.Names)) or
         (Length(ExistingPart.Aliases) <> Length(NewPart.Aliases)) then begin
        IsEqual := False;
        Break;
      end;

      for K := 0 to High(NewPart.Namespace) do
        if ExistingPart.Namespace[K] <> NewPart.Namespace[K] then begin
          IsEqual := False;
          Break;
        end;
      if not IsEqual then
        Break;

      for K := 0 to High(NewPart.Names) do
        if (ExistingPart.Names[K] <> NewPart.Names[K]) or
           (ExistingPart.Aliases[K] <> NewPart.Aliases[K]) then begin
          IsEqual := False;
          Break;
        end;
      if not IsEqual then
        Break;
    end;

    if IsEqual then
      exit(I);
  end;

  Result := -1;
end;

{ TTopazXEmitterStateLocals }

procedure TTopazXEmitterStateLocals.AddLocal(constref ALocal:
  TTopazXEmitterStateLocal);
begin
  if Length(List) >= TOPAZ_SCOPE_LOCALS then
    raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty, TTopazSourcePosition.Empty, secLocalsLimit, [TOPAZ_SCOPE_LOCALS]);

  if Assigned(FindLocal(ALocal.HashName)) then
    exit;

  SetLength(List, Length(List) + 1);

  List[High(List)] := ALocal;
  List[High(List)].ID := High(List);
  List[High(List)].Depth := Depth;

  TTopazArraySorter.specialize Sort<TTopazXEmitterStateLocal>(List, @Emitter.IsLocalSmaller, []);
end;

function TTopazXEmitterStateLocals.FindLocal(AHash: UInt32):
  PTopazXEmitterStateLocal;
var
  ID: SizeInt = -1;
  Left, Right, S: SizeInt;
begin
  Result := nil;
  Left := 0;
  Right := Length(List) - 1;

  while Left <= Right do begin
    S := Left + (Right - Left) div 2;

    case CompareValue(AHash, List[S].HashName) of
      -1: Right := S - 1;
      0: begin
        ID := S;
        break;
      end;
      1: Left := S + 1;
    end;
  end;

  if ID > -1 then
    Result := @List[ID];
end;

{ TTopazXEmitterState }

procedure TTopazXEmitterState.Init(const AEmitter: TTopazXEmitter);
begin
  Emitter := AEmitter;
  Code := nil;

  SetLength(Registers, TOPAZ_SCOPE_REGISTERS);
  FillByte(Registers[0], Length(Registers) * SizeOf(Registers[0]), 0);
  UsedRegisters := nil;

  PrevPos := TTopazSourcePosition.Empty;
  JumpOffset := 0;
  LoopBase := 0;
  AsArgument := TBooleanArray.Create(False);
  ModuleID := 0;
  DataEx := 0;
  FuncDepth := 0;

  LocalsStack := nil;
  ActiveFinalizers := nil;
  PushStackFrame;
end;

procedure TTopazXEmitterState.AddVirtualCode(constref ACode: TTopazXVirtualCode);
begin
  SetLength(Code, Length(Code) + 1);
  Code[High(Code)] := ACode;
end;

procedure TTopazXEmitterState.ClearUsedRegisters;
var
  I: UInt32;
begin
  if (Length(UsedRegisters) < 0) or not Assigned(UsedRegisters) then
    exit;

  for I := Low(UsedRegisters) to High(UsedRegisters) do
    Registers[UsedRegisters[I]] := False;

  SetLength(UsedRegisters, 0);
end;

function TTopazXEmitterState.FindLocal(AHashName: UInt32):
  PTopazXEmitterStateLocal;
var
  I: SizeInt;
begin
  for I := High(LocalsStack) downto Low(LocalsStack) do begin
    Result := LocalsStack[I].FindLocal(AHashName);

    if Assigned(Result) then
      exit;
  end;
end;

procedure TTopazXEmitterState.PushStoredAsArgument(AValue: Boolean);
begin
  SetLength(AsArgument, Length(AsArgument) + 1);
  AsArgument[High(AsArgument)] := AValue;
end;

procedure TTopazXEmitterState.PopStoredAsArgument;
begin
  Delete(AsArgument, High(AsArgument), 1);
end;

function TTopazXEmitterState.IsStoredAsArgument: Boolean;
begin
  Result := (Length(AsArgument) > 0) and AsArgument[High(AsArgument)];
end;

procedure TTopazXEmitterState.BeginLoop;
begin
  SetLength(LoopFrames, Length(LoopFrames) + 1);
  LoopFrames[High(LoopFrames)] := Length(LocalsStack);
  SetLength(LoopFinalizers, Length(LoopFinalizers) + 1);
  LoopFinalizers[High(LoopFinalizers)] := Length(ActiveFinalizers);
  SetLength(LoopBreaks, Length(LoopBreaks) + 1);
  LoopBreaks[High(LoopBreaks)] := nil;
  SetLength(LoopContinues, Length(LoopContinues) + 1);
  LoopContinues[High(LoopContinues)] := nil;
end;

procedure TTopazXEmitterState.EndLoop(ABreakTarget, AContinueTarget: SizeInt);
var
  I: SizeInt;
begin
  for I := 0 to High(LoopBreaks[High(LoopBreaks)]) do
    Code[LoopBreaks[High(LoopBreaks)][I]].Source.Immediate := ABreakTarget - JumpOffset;
  for I := 0 to High(LoopContinues[High(LoopContinues)]) do
    Code[LoopContinues[High(LoopContinues)][I]].Source.Immediate := AContinueTarget - JumpOffset;
  SetLength(LoopFrames, Length(LoopFrames) - 1);
  SetLength(LoopFinalizers, Length(LoopFinalizers) - 1);
  SetLength(LoopBreaks, Length(LoopBreaks) - 1);
  SetLength(LoopContinues, Length(LoopContinues) - 1);
end;

procedure TTopazXEmitterState.PushStackFrame;
begin
  if Length(LocalsStack) >= TOPAZ_SCOPE_LOCALS then
    raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty, TTopazSourcePosition.Empty, secLocalsLimit, [TOPAZ_SCOPE_LOCALS]);

  SetLength(LocalsStack, Length(LocalsStack) + 1);
  LocalsStack[High(LocalsStack)].Emitter := Emitter;
  LocalsStack[High(LocalsStack)].Depth := High(LocalsStack);
end;

procedure TTopazXEmitterState.PopStackFrame;
begin
  Delete(LocalsStack, High(LocalsStack), 1);
end;

{ TTopazXEmitter }

procedure TTopazXEmitter.InitInternalNames;
var
  I: SizeInt;
begin
  for I := Low(InternalNames) to High(InternalNames) do
    FNames[Hash(InternalNames[I])] := InternalNames[I];
end;

procedure TTopazXEmitter.UpdateVirtualCodeBreakpoint(var AVirtualCode:
  TTopazXVirtualCode; const AElement: TTopazAbstractElement);
begin
  AVirtualCode.HasBreakpoint := AElement.Breakpoint;
end;

function TTopazXEmitter.GetAvailableRegistry(const AElement:
  TTopazAbstractElement; var AState: TTopazXEmitterState): UInt32;

  procedure AddUsedRegister(const RegID: UInt32);
  begin
    SetLength(AState.UsedRegisters, Length(AState.UsedRegisters) + 1);
    AState.UsedRegisters[High(AState.UsedRegisters)] := RegID;
  end;

var
  I: UInt32;
begin
  for I := Low(AState.Registers) to High(AState.Registers) do
    if not AState.Registers[I] then begin
      AState.Registers[I] := True;
      AddUsedRegister(I);
      exit(I);
    end;

  if Length(AState.Registers) = TOPAZ_SCOPE_REGISTERS then
    raise ETopazSyntaxError.Create(AElement.StartPos, AElement.EndPos, secRegistersOverflow, []);

  SetLength(AState.Registers, Min(Length(AState.Registers) * 2, TOPAZ_SCOPE_REGISTERS));
  Result := I + 1;
  AState.Registers[Result] := True;
  AddUsedRegister(Result);
end;

function TTopazXEmitter.GetVarConstID(ATerm: TTopazSourceString; var AState:
  TTopazXEmitterState): TTopazXEmitterExpressionResult;
var
  VCName: TTopazSourceString;
  IDHash: UInt32;
  VCLocal: PTopazXEmitterStateLocal;
begin
  VCName := TopazUpperCase(ATerm);
  IDHash := Hash(VCName);
  FNames[IDHash] := VCName;

  VCLocal := AState.FindLocal(IDHash);

  with Result do begin
    if Assigned(VCLocal) then begin
      Value := VCLocal^.ID or ((High(AState.LocalsStack) - VCLocal^.Depth) << TOPAZ_SCOPE_LOCALS_SHIFT);
      Mode := rmLocal;
    end else begin
      Value := IDHash;
      Mode := rmReference;
    end;
  end;
end;

procedure TTopazXEmitter.AnalyzeDocPos(APos: TTopazSourcePosition; var AState:
  TTopazXEmitterState);
var
  VirtualCode: TTopazXVirtualCode;
begin
  if (APos = TTopazSourcePosition.Empty) or (APos = AState.PrevPos) then
    exit;

  AState.PrevPos := APos;

  with VirtualCode do begin
    Reset;
    Instruction := viPos;
    Modes[msFirstSource] := rmImmediate;
    Modes[msSecondSource] := rmImmediate;
    Source.First := APos.Line;
    Source.Second := APos.Column;
    Destination := SourceFileID(APos);
  end;

  AState.AddVirtualCode(VirtualCode);
end;

procedure TTopazXEmitter.AnalyzeDocComment(ASDoc: TTopazSourceString; AName:
  UInt32; var AState: TTopazXEmitterState);
var
  VirtualCode: TTopazXVirtualCode;
begin
  if (ASDoc = '') or (FVM.OptimizationLevel >= tlO1) then
    exit;

  with VirtualCode do begin
    Reset;
    Instruction := viDoc;
    Modes[msDestination] := rmReference;
    Destination := AName;
    Source.Immediate := GetStringLiteral(ASDoc);
  end;

  AState.AddVirtualCode(VirtualCode);
end;

function TTopazXEmitter.IsLocalSmaller(const A, B: TTopazXEmitterStateLocal;
  const AParams: array of Pointer): Boolean;
begin
  Result := A.HashName < B.HashName;
end;

procedure TTopazXEmitter.HandleDuplicatedTypes(AStmt: TTopazStatement; ATypeID,
  AModuleID: UInt32; AName: TTopazSourceString);
begin
  if FVM.HasGlobalType(ATypeID) or FVM.HasType(AModuleID, ATypeID) then
    raise ETopazSyntaxError.Create(AStmt.StartPos, AStmt.EndPos, secDuplicateIdentifier, [AName]);
end;

function TTopazXEmitter.ParamDefault(AExpr: TTopazExpression;
  AElement: TTopazAbstractElement): Pointer;
var
  Operand: TTopazExpression;
  Obj: TTopazXObject;
  Wrapper: TTopazXLiteralExpression;
  IntValue: Int64;
  FloatValue: Double;
  Negate: Boolean;
begin
  Result := nil;
  if not Assigned(AExpr) then
    exit;
  if AExpr.Kind = ekLiteral then
    exit(FVM.GetLiteralEx(AExpr));
  if (AExpr.Kind = ekUnary) and
     (TTopazUnaryExpression(AExpr).Operand.Kind = ekLiteral) and
     ((TTopazUnaryExpression(AExpr).Operation.Kind = stkMinus) or
      (TTopazUnaryExpression(AExpr).Operation.Kind = stkPlus)) then begin
    Operand := TTopazUnaryExpression(AExpr).Operand;
    Negate := TTopazUnaryExpression(AExpr).Operation.Kind = stkMinus;
    if not Negate then
      exit(FVM.GetLiteralEx(Operand));
    Obj := TTopazXObject(TTopazXLiteralExpression(Operand).ObjectPtr);
    if Assigned(Obj) and (Obj.TargetType is TTopazXTypeInteger) then begin
      IntValue := -TTopazXTypeInteger(Obj.TargetType).AsLongInteger(Obj);
      if (IntValue >= Low(LongInt)) and (IntValue <= High(LongInt)) then
        Obj := TTopazXObject(FVM.CreateObjectInteger(LongInt(IntValue)))
      else
        Obj := TTopazXObject(FVM.CreateObjectLongInteger(IntValue));
    end else if Assigned(Obj) and (Obj.TargetType.Kind = okDouble) then begin
      FloatValue := -PDouble(Obj.Data)^;
      Obj := TTopazXObject(FVM.CreateObjectDouble(FloatValue));
    end else
      Obj := nil;
    if Assigned(Obj) then begin
      Wrapper := TTopazXLiteralExpression.Create(TTopazXLiteralExpression(Operand).Identifier, Obj);
      Result := FVM.GetLiteralEx(Wrapper);
      exit;
    end;
  end;
  raise ETopazSyntaxError.Create(AElement.StartPos, AElement.EndPos, secCustom,
    [TopazMessage(tmADefaultParameterValueMustBeA)]);
end;

type
  TTopazRangeBoundKind = (rbkInteger, rbkFloat, rbkChar, rbkString);

  TTopazRangeBound = record
    Kind: TTopazRangeBoundKind;
    IntValue: Int64;
    FloatValue: Double;
    CharValue: WideChar;
    TextValue: UnicodeString;
  end;

function TTopazXEmitter.DeclareRange(const AName: UnicodeString;
  ARange: TTopazTypeDeclRangeExpression; AModuleID: UInt32): UnicodeString;

  procedure Fail(AExpr: TTopazExpression);
  begin
    raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos, secInvalidTypeDeclaration, []);
  end;

  function ReadBound(AExpr: TTopazExpression): TTopazRangeBound;
  var
    Obj: TTopazXObject;
    Seen: TTopazXObjectArray;
  begin
    Result := Default(TTopazRangeBound);
    case AExpr.Kind of
      ekLiteral: begin
        Obj := TTopazXObject(TTopazXLiteralExpression(AExpr).ObjectPtr);
        if not Assigned(Obj) then
          Fail(AExpr);
        if Obj.TargetType is TTopazXTypeFloat then begin
          Result.Kind := rbkFloat;
          Result.FloatValue := TTopazXTypeFloat(Obj.TargetType).AsDouble(Obj);
        end else if Obj.TargetType is TTopazXTypeChar then begin
          Result.Kind := rbkChar;
          Result.CharValue := TTopazXTypeChar(Obj.TargetType).AsChar(Obj);
        end else if Obj.TargetType is TTopazXTypeString then begin
          Seen := nil;
          Result.Kind := rbkString;
          Result.TextValue := Obj.TargetType.AsString(Obj, Seen);
        end else if Obj.TargetType is TTopazXTypeInteger then begin
          Result.Kind := rbkInteger;
          Result.IntValue := TTopazXTypeInteger(Obj.TargetType).AsLongInteger(Obj);
        end else if Obj.TargetType is TTopazXTypeNatural then begin
          Result.Kind := rbkInteger;
          Result.IntValue := Int64(TTopazXTypeNatural(Obj.TargetType).AsLongNatural(Obj));
        end else
          Fail(AExpr);
      end;
      ekUnary: begin
        if TTopazUnaryExpression(AExpr).Operation.Kind <> stkMinus then
          Fail(AExpr);
        Result := ReadBound(TTopazUnaryExpression(AExpr).Operand);
        case Result.Kind of
          rbkInteger: Result.IntValue := -Result.IntValue;
          rbkFloat: Result.FloatValue := -Result.FloatValue;
          else Fail(AExpr);
        end;
      end;
      else
        Fail(AExpr);
    end;
  end;

  function BoundText(const ABound: TTopazRangeBound): UnicodeString;
  var
    I: SizeInt;
  begin
    case ABound.Kind of
      rbkInteger: Result := IntToStr(ABound.IntValue);
      rbkFloat: Result := FloatToStr(ABound.FloatValue, TopazConvertFormatSettings);
      rbkChar: Result := '#' + IntToStr(Ord(ABound.CharValue));
      else begin
        Result := '"';
        for I := 1 to Length(ABound.TextValue) do
          Result := Result + IntToHex(Ord(ABound.TextValue[I]), 4);
        Result := Result + '"';
      end;
    end;
  end;

var
  Low, High: TTopazRangeBound;
  Expr: TTopazExpression;
begin
  Expr := ARange;
  Low := ReadBound(ARange.FromValue);
  High := ReadBound(ARange.ToValue);

  if (Low.Kind = rbkInteger) and (High.Kind = rbkFloat) then begin
    Low.Kind := rbkFloat;
    Low.FloatValue := Low.IntValue;
  end else if (Low.Kind = rbkFloat) and (High.Kind = rbkInteger) then begin
    High.Kind := rbkFloat;
    High.FloatValue := High.IntValue;
  end;
  if Low.Kind <> High.Kind then
    Fail(Expr);

  Result := AName;
  if Result = '' then
    Result := 'RANGE(' + BoundText(Low) + '..' + BoundText(High) + ')';

  case Low.Kind of
    rbkInteger: begin
      if Low.IntValue > High.IntValue then Fail(Expr);
      FVM.AddIntegerRange(Result, Low.IntValue, High.IntValue, AModuleID);
    end;
    rbkFloat: begin
      if Low.FloatValue > High.FloatValue then Fail(Expr);
      FVM.AddFloatRange(Result, Low.FloatValue, High.FloatValue, AModuleID);
    end;
    rbkChar: begin
      if Low.CharValue > High.CharValue then Fail(Expr);
      FVM.AddCharRange(Result, Low.CharValue, High.CharValue, AModuleID);
    end;
    else begin
      if Low.TextValue > High.TextValue then Fail(Expr);
      FVM.AddStringRange(Result, Low.TextValue, High.TextValue, AModuleID);
    end;
  end;
end;

function TTopazXEmitter.GetType(ATypeExpr: TTopazExpression; AModuleID: UInt32)
  : UInt32;
var
  TName, KName, VName: UnicodeString;
  XTyp: TObject = nil;
  KTyp, VTyp: UInt32;
begin
  if not Assigned(ATypeExpr) then
    exit(TopazInbuiltBasicHashes[okAuto]);

  case ATypeExpr.Kind of
    ekTypeDecl: begin
      TName := TTopazTypeDeclExpression(ATypeExpr).Identifier.Term;
      Result := Hash(TopazUpperCase(TName));
      XTyp := TObject(FVM.GetType(AModuleID, Result));

      if not Assigned(XTyp) then
        raise ETopazSyntaxError.Create(ATypeExpr.StartPos, ATypeExpr.EndPos, secIdentifierNotFound, [TName]);

      if not FVM.IsTypeDeclarable(XTyp) then
        raise ETopazSyntaxError.Create(ATypeExpr.StartPos, ATypeExpr.EndPos, secInvalidTypeDeclaration, []);
    end;
    ekTypeDeclArray: begin
      KName := TopazUpperCase(TTopazTypeDeclExpression(TTopazTypeDeclArrayExpression(ATypeExpr).ArrayType).Identifier.Term);
      KTyp := GetType(TTopazTypeDeclArrayExpression(ATypeExpr).ArrayType, AModuleID);
      TName := 'ARRAY(' + KName + ')';

      FVM.GetType(AModuleID, KTyp); // check only
      FVM.AddArrayType('', KTyp, AModuleID);
      Result := Hash(TName);
    end;
    ekTypeDeclMap: begin
      KName := TopazUpperCase(TTopazTypeDeclExpression(TTopazTypeDeclMapExpression(ATypeExpr).KeyType).Identifier.Term);
      VName := TopazUpperCase(TTopazTypeDeclExpression(TTopazTypeDeclMapExpression(ATypeExpr).ValueType).Identifier.Term);
      KTyp := GetType(TTopazTypeDeclMapExpression(ATypeExpr).KeyType, AModuleID);
      VTyp := GetType(TTopazTypeDeclMapExpression(ATypeExpr).ValueType, AModuleID);
      TName := 'MAP(' + KName + ', ' + VName + ')';

      FVM.GetType(AModuleID, KTyp); // check only
      FVM.AddMapType('', KTyp, VTyp, AModuleID);
      Result := Hash(TName);
    end;
    ekTypeDeclTask: begin
      KName := TopazUpperCase(TTopazTypeDeclExpression(TTopazTypeDeclTaskExpression(ATypeExpr).TaskType).Identifier.Term);
      KTyp := GetType(TTopazTypeDeclTaskExpression(ATypeExpr).TaskType, AModuleID);
      TName := 'TASK(' + KName + ')';

      FVM.GetType(AModuleID, KTyp); // check only
      FVM.AddTaskType('', KTyp, AModuleID);
      Result := Hash(TName);
    end;
    ekTypeDeclRange: begin
      TName := DeclareRange('', TTopazTypeDeclRangeExpression(ATypeExpr), AModuleID);
      Result := Hash(TopazUpperCase(TName));
    end;
    ekTypeDeclEvent: begin

    end;
  end;
end;

function TTopazXEmitter.GetInternalType(ATypeExpr: TTopazExpression;
  AModuleID: UInt32): Pointer;
begin
  Result := FVM.GetType(AModuleID, GetType(ATypeExpr, AModuleID));
end;

function TTopazXEmitter.CompileFunction(AFunc: TTopazFuncDeclStatement;
  AModuleID: UInt32): TObject;
var
  State: TTopazXEmitterState;
  I, DeclPos, ImplPos, MetadataPos: SizeInt;
  ImplLen: UInt64;
  Proto: PTopazFunctionPrototype;
  MessagePtr: PTopazSourceString;
begin
  Result := nil;
  State.Init(Self);
  State.ModuleID := AModuleID;
  AnalyzeFuncDeclStatement(AFunc, State);
  OptimizeByteCode(State.Code);

  DeclPos := -1;
  for I := 0 to High(State.Code) do
    if (State.Code[I].Instruction = viFuncDecl) and
       (State.Code[I].Destination = Hash(TopazUpperCase(AFunc.Name.Term))) then begin
      DeclPos := I;
      break;
    end;

  if (DeclPos < 0) or (DeclPos + 1 > High(State.Code)) then
    raise ETopazSyntaxError.Create(AFunc.StartPos, AFunc.EndPos, secInvalidMethodDeclaration, []);

  Proto := FVM.FunctionPrototype[State.Code[DeclPos].Source.Immediate];
  if not Assigned(Proto) then
    raise ETopazSyntaxError.Create(AFunc.StartPos, AFunc.EndPos, secInvalidMethodDeclaration, []);

  ImplPos := DeclPos + 1;
  case State.Code[ImplPos].Instruction of
    viFuncImpl: begin
      ImplLen := State.Code[ImplPos].Source.Immediate;
      if (ImplLen > High(SizeInt)) or
         (UInt64(ImplPos) + ImplLen >= UInt64(Length(State.Code))) then
        raise ETopazSyntaxError.Create(AFunc.StartPos, AFunc.EndPos, secInvalidMethodDeclaration, []);
      Result := TTopazXFunctionDefaultOverload.Create(
        Copy(State.Code, ImplPos + 1, SizeInt(ImplLen)), AModuleID
      );
    end;
    viFuncAddr:
      Result := TTopazXFunctionNativeOverload.Create(
        GetName(State.Code[ImplPos].Destination),
        Pointer(PtrUInt(State.Code[ImplPos].Source.Immediate))
      );
    viFuncExt:
      Result := TTopazXFunctionExternalOverload.Create(
        GetName(State.Code[ImplPos].Source.Second),
        GetName(State.Code[ImplPos].Source.First),
        (State.Code[ImplPos].Destination and 1) <> 0,
        (State.Code[ImplPos].Destination shr 1) and $FF
      );
    else
      raise ETopazSyntaxError.Create(AFunc.StartPos, AFunc.EndPos, secInvalidMethodDeclaration, []);
  end;

  TTopazXFunctionOverload(Result).Prototype := Proto^;
  MetadataPos := ImplPos + 1;
  if State.Code[ImplPos].Instruction = viFuncImpl then
    Inc(MetadataPos, SizeInt(ImplLen));
  while (MetadataPos < Length(State.Code)) and
    (State.Code[MetadataPos].Instruction in
      [viFuncHint, viFuncAttr, viFuncCode]) do begin
    if State.Code[MetadataPos].Instruction = viFuncHint then begin
      MessagePtr := PTopazSourceString(PtrUInt(State.Code[MetadataPos].Source.Immediate));
      TTopazXFunctionOverload(Result).SetHint(
        TTopazHintDirectiveKind(State.Code[MetadataPos].Destination), MessagePtr^);
    end else if State.Code[MetadataPos].Instruction = viFuncAttr then
      with TTopazXObject(PtrUInt(State.Code[MetadataPos].Source.Immediate)) do
        TTopazXFunctionOverload(Result).AddAttribute(
          TTopazXTypeAttribute(Typ).CloneAttribute(
            TTopazXObject(PtrUInt(State.Code[MetadataPos].Source.Immediate))))
    else
      TTopazXFunctionOverload(Result).InternalCode :=
        PTopazSourceString(PtrUInt(State.Code[MetadataPos].Source.Immediate))^;
    Inc(MetadataPos);
  end;
end;

function TTopazXEmitter.GetStringLiteral(AValue: TTopazSourceString): PtrUInt;
var
  PStr: PTopazSourceString;
begin
  New(PStr);
  PStr^ := AValue;
  SetLength(FStoredStrings, Length(FStoredStrings) + 1);
  FStoredStrings[High(FStoredStrings)] := PStr;
  Result := PtrUInt(PStr);
end;

function TTopazXEmitter.EvaluateExpression(AValue: TTopazExpression
  ): TValueSign;

  function EvalLiteral(AObject: Pointer): TValueSign;
  var
    DataPtr: Pointer;
  begin
    Result := -1;
    DataPtr := FVM.GetObjectDataPtr(AObject);

    case TTopazObjectKind(FVM.GetObjectKind(AObject)) of
      okReference..okPointer, okAnsiString..okPWideChar:
        Result := IfThen(Assigned(DataPtr), 1, 0);
      okByte, okShortInt, okChar:
        Result := IfThen(UInt8(DataPtr^) <> 0, 1, 0);
      okWord, okSmallInt, okWideChar:
        Result := IfThen(UInt16(DataPtr^) <> 0, 1, 0);
      okLongWord, okLongInt:
        Result := IfThen(UInt32(DataPtr^) <> 0, 1, 0);
      okQWord, okInt64, okEnum:
        Result := IfThen(UInt64(DataPtr^) <> 0, 1, 0);
    end;
  end;

  procedure EvalUnary;
  var
    UExpr: TTopazUnaryExpression absolute AValue;
    Res: TValueSign = -1;
  begin
    if UExpr.Operand.Kind <> ekLiteral then
      exit;

    Res := EvalLiteral(TTopazXLiteralExpression(UExpr.Operand).ObjectPtr);

    if Res < 0 then
      exit;

    if UExpr.Operation.Kind = stkNot then
      Res := 1 - Res;

    Result := Res;
  end;

begin
  Result := -1;

  if not Assigned(AValue) then
    exit;

  case AValue.Kind of
    ekLiteral:
      Result := EvalLiteral(TTopazXLiteralExpression(AValue).ObjectPtr);
    ekUnary:
      EvalUnary;
    // todo more...
  end;
end;

function TTopazXEmitter.AnalyzeEventPrototype(
  AProto: TTopazFunctionPrototypeDecl; AModuleID: UInt32;
  AElement: TTopazAbstractElement): TTopazFunctionPrototype;
var
  I: SizeInt;
begin
  Result := Default(TTopazFunctionPrototype);
  Result.Flags := AProto.Flags;

  if Assigned(AProto.ReturnType) then
    Result.ReturnXType := FVM.GetType(AModuleID, GetType(AProto.ReturnType, AModuleID));

  for I := 0 to AProto.Params.Count - 1 do begin
    if (fpfAsync in AProto.Flags) and (AProto.Params[I].ParamRefType = prfRef) then
      raise ETopazSyntaxError.Create(AElement.StartPos, AElement.EndPos, secIllegalExpression, []);

    Result.AddParam(
      TopazUpperCase(AProto.Params[I].Name.Term),
      TTopazFunctionPrototypeParamProperty.Create(
        FVM.GetType(AModuleID, GetType(AProto.Params[I].ParamXType, AModuleID)),
        AProto.Params[I].ParamRefType,
        ParamDefault(AProto.Params[I].DefaultValue, AElement)
      )
    );
  end;

  Result.UpdateHash;
end;

function TTopazXEmitter.AnalyzeExpression(const AExpr: TTopazExpression; var
  AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
var
  Func: TTopazXEmitterExpressionAnalysis;
begin
  Func := FExpressionAnalysisTable[AExpr.Kind];

  if Assigned(Func) then
    Result := Func(AExpr, AState);
end;

function TTopazXEmitter.AnalyzeLiteralExpression(const AExpr: TTopazExpression;
  var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
var
  VirtualCode: TTopazXVirtualCode;
begin
  with VirtualCode do begin
    Reset;
    Instruction := viStore;
    Modes[msDestination] := rmRegister;
    Destination := GetAvailableRegistry(AExpr, AState);
    Source.Immediate := {%H-}PtrUInt(FVM.GetLiteralEx(AExpr));
    StoredAsArgument := AState.IsStoredAsArgument;
  end;

  UpdateVirtualCodeBreakpoint(VirtualCode, AExpr);
  AState.AddVirtualCode(VirtualCode);

  Result.Value := VirtualCode.Destination;
  Result.Mode := rmRegister;
end;

function TTopazXEmitter.AnalyzeRangeExpression(const AExpr: TTopazExpression;
  var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
begin
  Result := Default(TTopazXEmitterExpressionResult);
  raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos, secCustom,
    [TopazMessage(tmRangeIsNotAValue)]);
end;

function TTopazXEmitter.AnalyzeVarConstExpression(const AExpr: TTopazExpression;
  var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
begin
  Result := GetVarConstID(TTopazVarConstExpression(AExpr).Identifier.Term, AState);
end;

function TTopazXEmitter.AnalyzeSelfExpression(const AExpr: TTopazExpression;
  var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
var
  VirtualCode: TTopazXVirtualCode;
begin
  Result := GetVarConstID('SELF', AState);
  if AState.IsStoredAsArgument then begin
    VirtualCode.Reset;
    VirtualCode.Instruction := viMov;
    VirtualCode.Source.First := Result.Value;
    VirtualCode.Modes[msFirstSource] := Result.Mode;
    VirtualCode.Destination := GetAvailableRegistry(AExpr, AState);
    VirtualCode.Modes[msDestination] := rmRegister;
    VirtualCode.StoredAsArgument := True;
    UpdateVirtualCodeBreakpoint(VirtualCode, AExpr);
    AState.AddVirtualCode(VirtualCode);
    Result.Value := VirtualCode.Destination;
    Result.Mode := rmRegister;
  end;
end;

function TTopazXEmitter.AnalyzeUnaryExpression(const AExpr: TTopazExpression;
  var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;

  function AnalyzeLiteralUnary(out AResult: TTopazXEmitterExpressionResult): Boolean; inline;
  var
    Obj, ObjR: TTopazXManagedObject;
    Operand: TTopazObjectKind;
    Operation: TTopazSourceTokenKind;
  begin
    Obj := TTopazXManagedObject(TTopazXLiteralExpression(TTopazUnaryExpression(AExpr).Operand).ObjectPtr);
    Operand := Obj.ObjectKind;
    Operation := TTopazUnaryExpression(AExpr).Operation.Kind;

    Result := TopazInbuiltOperators.Results[Operation, Operand, okNone] <> okNone;
    if not Result then
      exit;

    ObjR := Obj.PerformUnaryOperationEx(Operation);

    if not Assigned(ObjR) then
      exit(False);

    TTopazXLiteralExpression(TTopazUnaryExpression(AExpr).Operand).ObjectPtr := ObjR;
    ObjR.IsLiteral := True;
    if not Obj.IsManaged then
      Obj.Free;

    AResult := AnalyzeExpression(TTopazXLiteralExpression(TTopazUnaryExpression(AExpr).Operand), AState);
  end;

var
  Reg: TTopazXEmitterExpressionResult;
  VirtualCode: TTopazXVirtualCode;
begin
  if (FVM.OptimizationLevel > tlO0) and
    (TTopazUnaryExpression(AExpr).Operand.Kind = ekLiteral) and
    AnalyzeLiteralUnary(Result) then exit;

  with VirtualCode do begin
    Reset;
    Instruction := TokenKindToVI(TTopazUnaryExpression(AExpr).Operation.Kind);

    if TTopazUnaryExpression(AExpr).Operand.Kind.EmitsVarRef then begin
      Reg.Value := GetAvailableRegistry(AExpr, AState);
      Reg.Mode := rmRegister;

      with AnalyzeVarConstExpression(TTopazVarConstExpression(TTopazUnaryExpression(AExpr).Operand), AState) do begin
        Modes[msFirstSource] := Mode;
        Source.First := Value;
      end;
    end else begin
      AState.PushStoredAsArgument(False);
      Reg := AnalyzeExpression(TTopazUnaryExpression(AExpr).Operand, AState);
      AState.PopStoredAsArgument;
      Modes[msFirstSource] := Reg.Mode;
      Source.First := Reg.Value;
    end;

    Modes[msDestination] := Reg.Mode;
    Destination := Reg.Value;
    StoredAsArgument := AState.IsStoredAsArgument;
  end;

  AnalyzeDocPos(AExpr.StartPos, AState);
  UpdateVirtualCodeBreakpoint(VirtualCode, AExpr);
  AState.AddVirtualCode(VirtualCode);

  Result.Value := VirtualCode.Destination;
  Result.Mode := VirtualCode.Modes[msDestination];
end;

function TTopazXEmitter.AnalyzeNilCoalescingExpression(
  const AExpr: TTopazExpression; var AState: TTopazXEmitterState):
  TTopazXEmitterExpressionResult;
var
  VirtualCode: TTopazXVirtualCode;
  Left, Right: TTopazXEmitterExpressionResult;
  ResultRegister: UInt32;
  JumpFalsePos: SizeInt;

  procedure MoveToResult(const ASource: TTopazXEmitterExpressionResult);
  begin
    VirtualCode.Reset;
    VirtualCode.Instruction := viMov;
    VirtualCode.Modes[msFirstSource] := ASource.Mode;
    VirtualCode.Source.First := ASource.Value;
    VirtualCode.Modes[msDestination] := rmRegister;
    VirtualCode.Destination := ResultRegister;
    VirtualCode.StoredAsArgument := AState.IsStoredAsArgument;
    AState.AddVirtualCode(VirtualCode);
  end;

begin
  AState.PushStoredAsArgument(False);
  Left := AnalyzeExpression(TTopazBinaryExpression(AExpr).Left, AState);
  AState.PopStoredAsArgument;

  ResultRegister := GetAvailableRegistry(AExpr, AState);
  MoveToResult(Left);

  VirtualCode.Reset;
  VirtualCode.Instruction := viTestNil;
  VirtualCode.Modes[msFirstSource] := rmRegister;
  VirtualCode.Source.First := ResultRegister;
  AnalyzeDocPos(AExpr.StartPos, AState);
  UpdateVirtualCodeBreakpoint(VirtualCode, AExpr);
  AState.AddVirtualCode(VirtualCode);

  JumpFalsePos := Length(AState.Code);
  VirtualCode.Reset;
  VirtualCode.Instruction := viJumpF;
  AState.AddVirtualCode(VirtualCode);

  AState.PushStoredAsArgument(False);
  Right := AnalyzeExpression(TTopazBinaryExpression(AExpr).Right, AState);
  AState.PopStoredAsArgument;
  MoveToResult(Right);

  VirtualCode.Reset;
  VirtualCode.Instruction := viNop;
  AState.AddVirtualCode(VirtualCode);
  AState.Code[JumpFalsePos].Source.Immediate := High(AState.Code) - AState.JumpOffset;

  Result.Value := ResultRegister;
  Result.Mode := rmRegister;
end;

function TTopazXEmitter.AnalyzeBinaryExpression(const AExpr: TTopazExpression;
  var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;

  function AnalyzeShortCircuit: TTopazXEmitterExpressionResult;
  var
    Code: TTopazXVirtualCode;
    Left, Right: TTopazXEmitterExpressionResult;
    ResultRegister: UInt32;
    JumpPos: SizeInt;
  begin
    AState.PushStoredAsArgument(False);
    try
      Left := AnalyzeExpression(TTopazBinaryExpression(AExpr).Left, AState);
      ResultRegister := GetAvailableRegistry(AExpr, AState);

      Code.Reset;
      Code.Instruction := viMov;
      Code.Destination := ResultRegister;
      Code.Modes[msDestination] := rmRegister;
      Code.Source.First := Left.Value;
      Code.Modes[msFirstSource] := Left.Mode;
      AState.AddVirtualCode(Code);

      Code.Reset;
      Code.Instruction := viTestSC;
      Code.Destination := ResultRegister;
      Code.Modes[msDestination] := rmRegister;
      Code.Source.First := ResultRegister;
      Code.Modes[msFirstSource] := rmRegister;
      Code.Metadata := Ord(TTopazBinaryExpression(AExpr).Operation.Kind = stkOr);
      AnalyzeDocPos(AExpr.StartPos, AState);
      UpdateVirtualCodeBreakpoint(Code, AExpr);
      AState.AddVirtualCode(Code);

      JumpPos := Length(AState.Code);
      Code.Reset;
      Code.Instruction := viJumpT;
      AState.AddVirtualCode(Code);

      Right := AnalyzeExpression(TTopazBinaryExpression(AExpr).Right, AState);
      Code.Reset;
      Code.Instruction := TokenKindToVI(TTopazBinaryExpression(AExpr).Operation.Kind, True);
      Code.Destination := ResultRegister;
      Code.Modes[msDestination] := rmRegister;
      Code.Source.First := ResultRegister;
      Code.Modes[msFirstSource] := rmRegister;
      Code.Source.Second := Right.Value;
      Code.Modes[msSecondSource] := Right.Mode;
      AState.AddVirtualCode(Code);
    finally
      AState.PopStoredAsArgument;
    end;

    AState.Code[JumpPos].Source.Immediate := Length(AState.Code) - AState.JumpOffset;
    Code.Reset;
    Code.Instruction := viMov;
    Code.Destination := ResultRegister;
    Code.Modes[msDestination] := rmRegister;
    Code.Source.First := ResultRegister;
    Code.Modes[msFirstSource] := rmRegister;
    Code.StoredAsArgument := AState.IsStoredAsArgument;
    AState.AddVirtualCode(Code);

    Result.Value := ResultRegister;
    Result.Mode := rmRegister;
  end;

  function AnalyzeLiteralBinary(out AResult: TTopazXEmitterExpressionResult): Boolean; inline;
  var
    ObjL, ObjR, ObjRes: TTopazXManagedObject;
    OperandL, OperandR, URes: TTopazObjectKind;
    Operation: TTopazSourceTokenKind;
  begin
    ObjL := TTopazXManagedObject(TTopazXLiteralExpression(TTopazBinaryExpression(AExpr).Left).ObjectPtr);
    ObjR := TTopazXManagedObject(TTopazXLiteralExpression(TTopazBinaryExpression(AExpr).Right).ObjectPtr);
    OperandL := ObjL.ObjectKind;
    OperandR := ObjR.ObjectKind;
    Operation := TTopazBinaryExpression(AExpr).Operation.Kind;
    URes := TopazInbuiltOperators.Results[Operation, OperandL, OperandR];

    Result := URes <> okNone;
    if not Result then
      exit;

    try
      ObjRes := ObjL.PerformBinaryOperationEx(ObjR, Operation);
    except
      on E: EDivByZero do exit(False);
    end;

    if not Assigned(ObjRes) then
      exit(false);

    TTopazXLiteralExpression(TTopazBinaryExpression(AExpr).Left).ObjectPtr := ObjRes;
    ObjRes.IsLiteral := true;
    if not ObjL.IsManaged then
      ObjL.Free;

    AResult := AnalyzeExpression(TTopazXLiteralExpression(TTopazBinaryExpression(AExpr).Left), AState);
  end;

var
  VirtualCode: TTopazXVirtualCode;
  Reg: TTopazXEmitterExpressionResult;
begin
  if TTopazBinaryExpression(AExpr).Operation.Kind = stkNilCoalescing then begin
    Result := AnalyzeNilCoalescingExpression(AExpr, AState);
    exit;
  end;

  if (FVM.OptimizationLevel > tlO0) and
    (TTopazBinaryExpression(AExpr).Left.Kind = ekLiteral) and
    (TTopazBinaryExpression(AExpr).Right.Kind = ekLiteral) and
    AnalyzeLiteralBinary(Result) then exit;

  if TTopazBinaryExpression(AExpr).Operation.Kind in [stkAnd, stkOr] then
    exit(AnalyzeShortCircuit);

  with VirtualCode do begin
    Reset;
    Instruction := TokenKindToVI(TTopazBinaryExpression(AExpr).Operation.Kind, True);

    if TTopazBinaryExpression(AExpr).Left.Kind.EmitsVarRef then begin
      with AnalyzeVarConstExpression(TTopazVarConstExpression(TTopazBinaryExpression(AExpr).Left), AState) do begin
        Modes[msFirstSource] := Mode;
        Source.First := Value;
      end;
    end else begin
      Modes[msFirstSource] := rmRegister;
      AState.PushStoredAsArgument(False);
      Reg := AnalyzeExpression(TTopazBinaryExpression(AExpr).Left, AState);
      AState.PopStoredAsArgument;
      Modes[msFirstSource] := Reg.Mode;
      Source.First := Reg.Value;
    end;

    if TTopazBinaryExpression(AExpr).Right.Kind.EmitsVarRef then begin
      with AnalyzeVarConstExpression(TTopazVarConstExpression(TTopazBinaryExpression(AExpr).Right), AState) do begin
        Modes[msSecondSource] := Mode;
        Source.Second := Value;
      end;
    end else begin
      Modes[msSecondSource] := rmRegister;
      AState.PushStoredAsArgument(False);
      Reg := AnalyzeExpression(TTopazBinaryExpression(AExpr).Right, AState);
      AState.PopStoredAsArgument;
      Modes[msSecondSource] := Reg.Mode;
      Source.Second := Reg.Value;
    end;

    Modes[msDestination] := rmRegister;
    if (TTopazBinaryExpression(AExpr).Left.Kind.EmitsVarRef) and
      (TTopazBinaryExpression(AExpr).Right.Kind.EmitsVarRef) then
      Destination := GetAvailableRegistry(AExpr, AState)
    else if TTopazBinaryExpression(AExpr).Left.Kind.EmitsVarRef then
      Destination := Source.Second
    else
      Destination := Source.First;

    StoredAsArgument := AState.IsStoredAsArgument;
  end;

  AnalyzeDocPos(AExpr.StartPos, AState);
  UpdateVirtualCodeBreakpoint(VirtualCode, AExpr);
  AState.AddVirtualCode(VirtualCode);

  Result.Value := VirtualCode.Destination;
  Result.Mode := VirtualCode.Modes[msDestination];
end;

function TTopazXEmitter.AnalyzeInlineIfExpression(const AExpr: TTopazExpression;
  var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
var
  VirtualCode: TTopazXVirtualCode;
  Condition, Branch: TTopazXEmitterExpressionResult;
  ResultRegister: UInt32;
  JumpFalsePos, JumpEndPos: SizeInt;

  procedure MoveToResult(const ASource: TTopazXEmitterExpressionResult);
  begin
    VirtualCode.Reset;
    VirtualCode.Instruction := viMov;
    VirtualCode.Modes[msFirstSource] := ASource.Mode;
    VirtualCode.Source.First := ASource.Value;
    VirtualCode.Modes[msDestination] := rmRegister;
    VirtualCode.Destination := ResultRegister;
    VirtualCode.StoredAsArgument := AState.IsStoredAsArgument;
    AState.AddVirtualCode(VirtualCode);
  end;

begin
  AState.PushStoredAsArgument(False);
  Condition := AnalyzeExpression(TTopazInlineIfExpression(AExpr).Condition, AState);
  AState.PopStoredAsArgument;

  ResultRegister := GetAvailableRegistry(AExpr, AState);

  VirtualCode.Reset;
  VirtualCode.Instruction := viTest;
  VirtualCode.Modes[msFirstSource] := Condition.Mode;
  VirtualCode.Source.First := Condition.Value;
  AnalyzeDocPos(AExpr.StartPos, AState);
  UpdateVirtualCodeBreakpoint(VirtualCode, AExpr);
  AState.AddVirtualCode(VirtualCode);

  JumpFalsePos := Length(AState.Code);
  VirtualCode.Reset;
  VirtualCode.Instruction := viJumpF;
  AState.AddVirtualCode(VirtualCode);

  AState.PushStoredAsArgument(False);
  Branch := AnalyzeExpression(TTopazInlineIfExpression(AExpr).TrueExpr, AState);
  AState.PopStoredAsArgument;
  MoveToResult(Branch);

  JumpEndPos := Length(AState.Code);
  VirtualCode.Reset;
  VirtualCode.Instruction := viJump;
  AState.AddVirtualCode(VirtualCode);

  VirtualCode.Reset;
  VirtualCode.Instruction := viNop;
  AState.AddVirtualCode(VirtualCode);
  AState.Code[JumpFalsePos].Source.Immediate := High(AState.Code) - AState.JumpOffset;

  AState.PushStoredAsArgument(False);
  Branch := AnalyzeExpression(TTopazInlineIfExpression(AExpr).FalseExpr, AState);
  AState.PopStoredAsArgument;
  MoveToResult(Branch);

  VirtualCode.Reset;
  VirtualCode.Instruction := viNop;
  AState.AddVirtualCode(VirtualCode);
  AState.Code[JumpEndPos].Source.Immediate := High(AState.Code) - AState.JumpOffset;

  Result.Value := ResultRegister;
  Result.Mode := rmRegister;
end;

function TTopazXEmitter.AnalyzeAssignmentExpression(const AExpr:
  TTopazExpression; var AState: TTopazXEmitterState):
  TTopazXEmitterExpressionResult;
var
  VirtualCode: TTopazXVirtualCode;
  Reg: TTopazXEmitterExpressionResult;
begin
  Result := GetVarConstID(TTopazAssignmentExpression(AExpr).Identifier.Term, AState);

  VirtualCode.Reset;
  VirtualCode.Modes[msDestination] := Result.Mode;
  VirtualCode.Destination := Result.Value;
  VirtualCode.StoredAsArgument := AState.IsStoredAsArgument;

  AState.PushStoredAsArgument(False);
  Reg := AnalyzeExpression(TTopazAssignmentExpression(AExpr).Value, AState);
  AState.PopStoredAsArgument;
  AnalyzeDocPos(AExpr.StartPos, AState);

  if TTopazAssignmentExpression(AExpr).Operation.Kind in TopazShortAssignments then begin
    VirtualCode.Instruction := TokenKindToVI(TTopazAssignmentExpression(AExpr).Operation.Kind, True);
    VirtualCode.Source.First := Result.Value;
    VirtualCode.Modes[msFirstSource] := Result.Mode;
    VirtualCode.Source.Second := Reg.Value;
    VirtualCode.Modes[msSecondSource] := Reg.Mode;
  end else begin
    VirtualCode.Instruction := viMov;
    VirtualCode.Source.First := Reg.Value;
    VirtualCode.Modes[msFirstSource] := Reg.Mode;
  end;

  UpdateVirtualCodeBreakpoint(VirtualCode, AExpr);
  AState.AddVirtualCode(VirtualCode);
end;

function TTopazXEmitter.AnalyzeComplexAssignmentExpression(const AExpr:
  TTopazExpression; var AState: TTopazXEmitterState):
  TTopazXEmitterExpressionResult;
var
  Element, CurrentValue: TTopazXEmitterExpressionResult;
  VirtualCode: TTopazXVirtualCode;
  ArgumentCode: TTopazXVirtualCode;
  ArgumentResult: TTopazXEmitterExpressionResult;
  Current: TTopazExpression;
  i, ArgCount: SizeInt;

  procedure AnalyzeValue(AAsArg: Boolean);
  begin
    AState.PushStoredAsArgument(AAsArg);
    Result := AnalyzeExpression(TTopazComplexAssignmentExpression(AExpr).Value, AState);
    AState.PopStoredAsArgument;
  end;

  procedure AnalyzeArgument(AArgument: TTopazExpression);
  begin
    AState.PushStoredAsArgument(True);
    ArgumentResult := AnalyzeExpression(AArgument, AState);
    AState.PopStoredAsArgument;

    if AArgument.Kind.EmitsVarRef then begin
      ArgumentCode.Reset;
      ArgumentCode.Instruction := viMov;
      ArgumentCode.Destination := GetAvailableRegistry(AArgument, AState);
      ArgumentCode.Modes[msDestination] := rmRegister;
      ArgumentCode.Source.First := ArgumentResult.Value;
      ArgumentCode.Modes[msFirstSource] := ArgumentResult.Mode;
      ArgumentCode.StoredAsArgument := True;
      UpdateVirtualCodeBreakpoint(ArgumentCode, AArgument);
      AnalyzeDocPos(AArgument.StartPos, AState);
      AState.AddVirtualCode(ArgumentCode);
    end;

    Inc(ArgCount);
  end;

begin
  ArgCount := 0;
  Current := TTopazComplexAssignmentExpression(AExpr).Element;

  AState.PushStoredAsArgument(False);
  case Current.Kind of
    ekCall: begin // Callee[Arguments] := Value, already array styled
      Element := AnalyzeExpression(TTopazCallExpression(Current).Callee, AState);

      for i := 0 to TTopazPackExpression(TTopazCallExpression(Current).Arguments).Elements.Size - 1 do begin
        AnalyzeArgument(TTopazPackExpression(TTopazCallExpression(Current).Arguments).Elements[i]);
      end;

      AnalyzeArgument(TTopazComplexAssignmentExpression(AExpr).Value);

      with VirtualCode do begin
        Reset;
        Instruction := viSetIdx;
        Destination := Element.Value;
        Modes[msDestination] := Element.Mode;
        Source.Immediate := ArgCount;
        StoredAsArgument := AState.IsStoredAsArgument;
      end;
    end;
    ekRetrieve: begin // Element.ID := Value
      Element := AnalyzeExpression(TTopazRetrieveExpression(Current).Element, AState);
      if TTopazComplexAssignmentExpression(AExpr).Operation.Kind in TopazShortAssignments then begin
        VirtualCode.Reset;
        VirtualCode.Instruction := viMov;
        VirtualCode.Destination := GetAvailableRegistry(Current, AState);
        VirtualCode.Modes[msDestination] := rmRegister;
        VirtualCode.Source.First := Element.Value;
        VirtualCode.Modes[msFirstSource] := Element.Mode;
        AState.AddVirtualCode(VirtualCode);
        Element.Value := VirtualCode.Destination;
        Element.Mode := rmRegister;

        VirtualCode.Reset;
        if TTopazRetrieveExpression(Current).Element.Kind = ekSelf then
          VirtualCode.Instruction := viSelfMemb
        else
          VirtualCode.Instruction := viMemb;
        VirtualCode.Destination := GetAvailableRegistry(Current, AState);
        VirtualCode.Modes[msDestination] := rmRegister;
        VirtualCode.Source.First := Element.Value;
        VirtualCode.Modes[msFirstSource] := Element.Mode;
        VirtualCode.Source.Second := FNames.AddName(
          TopazUpperCase(TTopazRetrieveExpression(Current).Identifier.Term));
        VirtualCode.Modes[msSecondSource] := rmReference;
        AState.AddVirtualCode(VirtualCode);
        CurrentValue.Value := VirtualCode.Destination;
        CurrentValue.Mode := rmRegister;
      end;
      AnalyzeValue(False);

      if TTopazComplexAssignmentExpression(AExpr).Operation.Kind in TopazShortAssignments then begin
        VirtualCode.Reset;
        VirtualCode.Instruction := TokenKindToVI(
          TTopazComplexAssignmentExpression(AExpr).Operation.Kind, True);
        VirtualCode.Destination := GetAvailableRegistry(AExpr, AState);
        VirtualCode.Modes[msDestination] := rmRegister;
        VirtualCode.Source.First := CurrentValue.Value;
        VirtualCode.Modes[msFirstSource] := CurrentValue.Mode;
        VirtualCode.Source.Second := Result.Value;
        VirtualCode.Modes[msSecondSource] := Result.Mode;
        AState.AddVirtualCode(VirtualCode);
        Result.Value := VirtualCode.Destination;
        Result.Mode := rmRegister;
      end;

      with VirtualCode do begin
        Reset;
        Instruction := viSetMemb;
        Destination := Element.Value;
        Modes[msDestination] := Element.Mode;
        Source.First := Hash(TopazUpperCase(TTopazRetrieveExpression(Current).Identifier.Term));
        Modes[msFirstSource] := rmReference;
        Source.Second := Result.Value;
        Modes[msSecondSource] := Result.Mode;
        StoredAsArgument := AState.IsStoredAsArgument;
        Metadata := Ord(TTopazRetrieveExpression(Current).Element.Kind = ekSelf);
      end;
      FNames[VirtualCode.Source.First] :=
        TopazUpperCase(TTopazRetrieveExpression(Current).Identifier.Term);
    end;
    ekVia: begin //
      // todo

    end;
  end;
  AState.PopStoredAsArgument;

  AnalyzeDocPos(AExpr.StartPos, AState);
  UpdateVirtualCodeBreakpoint(VirtualCode, AExpr);
  AState.AddVirtualCode(VirtualCode);
end;

function TTopazXEmitter.AnalyzeListExpression(const AExpr: TTopazExpression;
  var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
var
  I: SizeInt;
  VirtualCode, VirtualCodeEx: TTopazXVirtualCode;
  Expr: TTopazExpression;
begin
  VirtualCode.Reset;
  VirtualCode.Instruction := viNewArray;
  VirtualCode.Destination := GetAvailableRegistry(AExpr, AState);
  VirtualCode.Modes[msDestination] := rmRegister;
  VirtualCode.Source.First := TTopazPackExpression(TTopazListExpression(AExpr).Elements).Elements.Count;
  VirtualCode.Modes[msFirstSource] := rmImmediate;
  VirtualCode.StoredAsArgument := AState.IsStoredAsArgument;

  for I := 0 to VirtualCode.Source.First-1 do begin
    Expr := TTopazPackExpression(TTopazListExpression(AExpr).Elements).Elements[I];

    if not Expr.Kind.EmitsVarRef then begin
      AState.PushStoredAsArgument(True);
      AnalyzeExpression(Expr, AState);
      AState.PopStoredAsArgument;
      continue;
    end;

    VirtualCodeEx.Reset;
    VirtualCodeEx.Instruction := viMov;
    AState.PushStoredAsArgument(True);
    with AnalyzeExpression(Expr, AState) do begin
      VirtualCodeEx.Source.First := Value;
      VirtualCodeEx.Modes[msFirstSource] := Mode;
    end;
    AState.PopStoredAsArgument;
    VirtualCodeEx.Modes[msDestination] := rmRegister;
    VirtualCodeEx.Destination := GetAvailableRegistry(Expr, AState);
    VirtualCodeEx.StoredAsArgument := True;
    UpdateVirtualCodeBreakpoint(VirtualCodeEx, Expr);
    AState.AddVirtualCode(VirtualCodeEx);
  end;

  UpdateVirtualCodeBreakpoint(VirtualCode, AExpr);
  AnalyzeDocPos(AExpr.StartPos, AState);
  AState.AddVirtualCode(VirtualCode);

  Result.Value := VirtualCode.Destination;
  Result.Mode := VirtualCode.Modes[msDestination];
end;

function TTopazXEmitter.AnalyzeMapExpression(const AExpr: TTopazExpression; var
  AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
var
  i: SizeInt;
  VirtualCode, VirtualCodeEx: TTopazXVirtualCode;
  Expr, ExprV: TTopazExpression;
begin
  VirtualCode.Reset;
  VirtualCode.Instruction := viNewMap;
  VirtualCode.Destination := GetAvailableRegistry(AExpr, AState);
  VirtualCode.Modes[msDestination] := rmRegister;
  VirtualCode.Source.First := TTopazPackExpression(TTopazMapExpression(AExpr).Keys).Elements.Count;
  VirtualCode.Modes[msFirstSource] := rmImmediate;
  VirtualCode.StoredAsArgument := AState.IsStoredAsArgument;

  for i := 0 to VirtualCode.Source.First-1 do begin
    Expr := TTopazPackExpression(TTopazMapExpression(AExpr).Keys).Elements[i];
    ExprV := TTopazPackExpression(TTopazMapExpression(AExpr).Values).Elements[i];

    VirtualCodeEx.Reset;
    VirtualCodeEx.Instruction := viMov;
    VirtualCodeEx.Modes[msDestination] := rmRegister;
    VirtualCodeEx.StoredAsArgument := True;

    AState.PushStoredAsArgument(True);

    if not Expr.Kind.EmitsVarRef then
      AnalyzeExpression(Expr, AState)
    else begin
      with AnalyzeExpression(Expr, AState) do begin
        VirtualCodeEx.Source.First := Value;
        VirtualCodeEx.Modes[msFirstSource] := Mode;
      end;
      VirtualCodeEx.Destination := GetAvailableRegistry(Expr, AState);
      UpdateVirtualCodeBreakpoint(VirtualCodeEx, Expr);
      AState.AddVirtualCode(VirtualCodeEx);
    end;

    if not ExprV.Kind.EmitsVarRef then
      AnalyzeExpression(ExprV, AState)
    else begin
      with AnalyzeExpression(ExprV, AState) do begin
        VirtualCodeEx.Source.First := Value;
        VirtualCodeEx.Modes[msFirstSource] := Mode;
      end;
      VirtualCodeEx.Destination := GetAvailableRegistry(ExprV, AState);
      UpdateVirtualCodeBreakpoint(VirtualCodeEx, ExprV);
      AState.AddVirtualCode(VirtualCodeEx);
    end;

    AState.PopStoredAsArgument;
  end;

  VirtualCode.Source.First *= 2;
  UpdateVirtualCodeBreakpoint(VirtualCode, AExpr);
  AnalyzeDocPos(AExpr.StartPos, AState);
  AState.AddVirtualCode(VirtualCode);

  Result.Value := VirtualCode.Destination;
  Result.Mode := VirtualCode.Modes[msDestination];
end;

function TTopazXEmitter.AnalyzeEnhancedStringExpression(const AExpr:
  TTopazExpression; var AState: TTopazXEmitterState):
  TTopazXEmitterExpressionResult;
var
  i: SizeInt;
  VirtualCode, VirtualCodeEx: TTopazXVirtualCode;
  RCopy: TTopazXEmitterRegisters;
  URCopy: TTopazXEmitterUsedRegisters;
begin
  VirtualCode.Reset;
  VirtualCode.Instruction := viMov;
  AState.PushStoredAsArgument(False);
  with AnalyzeExpression(TTopazEnhancedStringExpression(AExpr).Elements[0], AState) do begin
    VirtualCode.Source.First := Value;
    VirtualCode.Modes[msFirstSource] := Mode;
  end;
  AState.PopStoredAsArgument;
  VirtualCode.Modes[msDestination] := rmRegister;
  VirtualCode.Destination := GetAvailableRegistry(TTopazEnhancedStringExpression(AExpr).Elements[0], AState);

  UpdateVirtualCodeBreakpoint(VirtualCode, AExpr);
  AnalyzeDocPos(AExpr.StartPos, AState);

  Result.Value := VirtualCode.Destination;
  Result.Mode := VirtualCode.Modes[msDestination];

  if TTopazEnhancedStringExpression(AExpr).Elements.Size < 2 then begin
    VirtualCode.StoredAsArgument := AState.IsStoredAsArgument;
    AState.AddVirtualCode(VirtualCode);
  end else begin
    AState.AddVirtualCode(VirtualCode);

    for i := 1 to TTopazEnhancedStringExpression(AExpr).Elements.Size-1 do begin
      VirtualCodeEx.Reset;
      VirtualCodeEx.Instruction := viAdd;
      VirtualCodeEx.Destination := VirtualCode.Destination;
      VirtualCodeEx.Modes[msDestination] := VirtualCode.Modes[msDestination];
      VirtualCodeEx.Source.First := VirtualCodeEx.Destination;
      VirtualCodeEx.Modes[msFirstSource] := VirtualCodeEx.Modes[msDestination];

      RCopy := Copy(AState.Registers);
      URCopy := Copy(AState.UsedRegisters);

      with AnalyzeExpression(TTopazEnhancedStringExpression(AExpr).Elements[i], AState) do begin
        VirtualCodeEx.Source.Second := Value;
        VirtualCodeEx.Modes[msSecondSource] := Mode;
      end;

      VirtualCodeEx.StoredAsArgument := AState.IsStoredAsArgument and (i = TTopazEnhancedStringExpression(AExpr).Elements.Size-1);

      AState.AddVirtualCode(VirtualCodeEx);
      AState.Registers := RCopy;
      AState.UsedRegisters := URCopy;
    end;
  end;
end;

function TTopazXEmitter.AnalyzeCallExpression(const AExpr: TTopazExpression;
  var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
var
  i, j, CLen: SizeInt;
  VirtualCode, VirtualCodeEx: TTopazXVirtualCode;
  Expr: TTopazExpression;
  SelfValue: TTopazXEmitterExpressionResult;
  IndexedValue: TTopazXEmitterExpressionResult;
  SelfArgument: TTopazXVirtualCode;
  DEx: UInt8;
  SelfPushed: Boolean = False;
begin
  if TTopazPackExpression(TTopazCallExpression(AExpr).Arguments).Elements.Size > TOPAZ_ARGUMENTS_COUNT then
    raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos, secMaxArguments, [TOPAZ_ARGUMENTS_COUNT]);

  if not TTopazCallExpression(AExpr).ArrayStyled and
    (TTopazCallExpression(AExpr).Callee.Kind = ekVarConst) and
    (TopazUpperCase(TTopazVarConstExpression(TTopazCallExpression(AExpr).Callee).Identifier.Term) = '__ASMLEN') then begin
    AState.PushStoredAsArgument(False);
    SelfValue := AnalyzeExpression(TTopazPackExpression(
      TTopazCallExpression(AExpr).Arguments).Elements[0], AState);
    AState.PopStoredAsArgument;
    VirtualCode.Reset;
    VirtualCode.Instruction := viLength;
    VirtualCode.Modes[msDestination] := rmRegister;
    VirtualCode.Destination := GetAvailableRegistry(AExpr, AState);
    VirtualCode.Source.First := SelfValue.Value;
    VirtualCode.Modes[msFirstSource] := SelfValue.Mode;
    UpdateVirtualCodeBreakpoint(VirtualCode, AExpr);
    AState.AddVirtualCode(VirtualCode);
    if AState.IsStoredAsArgument then begin
      SelfArgument.Reset;
      SelfArgument.Instruction := viMov;
      SelfArgument.Destination := GetAvailableRegistry(AExpr, AState);
      SelfArgument.Modes[msDestination] := rmRegister;
      SelfArgument.Source.First := VirtualCode.Destination;
      SelfArgument.Modes[msFirstSource] := rmRegister;
      SelfArgument.StoredAsArgument := True;
      AState.AddVirtualCode(SelfArgument);
      VirtualCode.Destination := SelfArgument.Destination;
    end;
    Result.Value := VirtualCode.Destination;
    Result.Mode := rmRegister;
    exit;
  end;

  if TTopazCallExpression(AExpr).ArrayStyled then begin
    AState.PushStoredAsArgument(False);
    IndexedValue := AnalyzeExpression(TTopazCallExpression(AExpr).Callee, AState);
    AState.PopStoredAsArgument;
    VirtualCodeEx.Reset;
    VirtualCodeEx.Instruction := viMov;
    VirtualCodeEx.Modes[msDestination] := rmRegister;
    VirtualCodeEx.Destination := GetAvailableRegistry(TTopazCallExpression(AExpr).Callee, AState);
    VirtualCodeEx.Source.First := IndexedValue.Value;
    VirtualCodeEx.Modes[msFirstSource] := IndexedValue.Mode;
    VirtualCodeEx.StoredAsArgument := true;
    AState.AddVirtualCode(VirtualCodeEx);
    IndexedValue.Value := VirtualCodeEx.Destination;
    IndexedValue.Mode := rmRegister;
  end;

  if not TTopazCallExpression(AExpr).ArrayStyled and
    (TTopazCallExpression(AExpr).Callee.Kind = ekRetrieve) then begin
    AState.PushStoredAsArgument(True);
    SelfValue := AnalyzeExpression(TTopazRetrieveExpression(TTopazCallExpression(AExpr).Callee).Element, AState);
    AState.PopStoredAsArgument;
    SelfPushed := True;

    if SelfValue.Mode in [rmLocal, rmReference] then begin
      SelfArgument.Reset;
      SelfArgument.Instruction := viMov;
      SelfArgument.Destination := GetAvailableRegistry(TTopazCallExpression(AExpr).Callee, AState);
      SelfArgument.Modes[msDestination] := rmRegister;
      SelfArgument.Source.First := SelfValue.Value;
      SelfArgument.Modes[msFirstSource] := SelfValue.Mode;
      SelfArgument.StoredAsArgument := True;
      UpdateVirtualCodeBreakpoint(SelfArgument, TTopazRetrieveExpression(TTopazCallExpression(AExpr).Callee).Element);
      AState.AddVirtualCode(SelfArgument);
      SelfValue.Value := SelfArgument.Destination;
      SelfValue.Mode := rmRegister;
    end;
  end;

  CLen := TTopazPackExpression(TTopazCallExpression(AExpr).Arguments).Elements.Size;

  VirtualCodeEx.Reset;
  VirtualCodeEx.Instruction := viMov;
  VirtualCodeEx.Modes[msDestination] := rmRegister;
  VirtualCodeEx.StoredAsArgument := True;

  for i := 0 to CLen - 1 do begin
    with VirtualCode do begin
      Reset;
      Expr := TTopazPackExpression(TTopazCallExpression(AExpr).Arguments).Elements[i];

      if Expr.Kind = ekNamedParam then begin
        VirtualCode.Instruction := viNewMapArgs;
        VirtualCode.Destination := GetAvailableRegistry(AExpr, AState);
        VirtualCode.Modes[msDestination] := rmRegister;
        VirtualCode.Source.First := (CLen - i) * 2;
        VirtualCode.Modes[msFirstSource] := rmImmediate;
        VirtualCode.StoredAsArgument := True;

        for j := i to CLen - 1 do begin
          Expr := TTopazPackExpression(TTopazCallExpression(AExpr).Arguments).Elements[j];
          AState.PushStoredAsArgument(True);

          if not TTopazNamedPackExpressionItem(Expr).Name.Kind.EmitsVarRef then
            AnalyzeExpression(TTopazNamedPackExpressionItem(Expr).Name, AState)
          else begin
            with AnalyzeExpression(TTopazNamedPackExpressionItem(Expr).Name, AState) do begin
              VirtualCodeEx.Source.First := Value;
              VirtualCodeEx.Modes[msFirstSource] := Mode;
            end;
            VirtualCodeEx.Destination := GetAvailableRegistry(TTopazNamedPackExpressionItem(Expr).Name, AState);
            UpdateVirtualCodeBreakpoint(VirtualCodeEx, TTopazNamedPackExpressionItem(Expr).Name);
            AState.AddVirtualCode(VirtualCodeEx);
          end;

          if not TTopazNamedPackExpressionItem(Expr).Value.Kind.EmitsVarRef then
            AnalyzeExpression(TTopazNamedPackExpressionItem(Expr).Value, AState)
          else begin
            with AnalyzeExpression(TTopazNamedPackExpressionItem(Expr).Value, AState) do begin
              VirtualCodeEx.Source.First := Value;
              VirtualCodeEx.Modes[msFirstSource] := Mode;
            end;
            VirtualCodeEx.Destination := GetAvailableRegistry(TTopazNamedPackExpressionItem(Expr).Value, AState);
            UpdateVirtualCodeBreakpoint(VirtualCodeEx, TTopazNamedPackExpressionItem(Expr).Value);
            AState.AddVirtualCode(VirtualCodeEx);
          end;

          AState.PopStoredAsArgument;
        end;

        AState.AddVirtualCode(VirtualCode);

        CLen := i + 1;
        break;
      end;

      if not Expr.Kind.EmitsVarRef then begin
        AState.PushStoredAsArgument(True);
        AnalyzeExpression(Expr, AState);
        AState.PopStoredAsArgument;
        continue;
      end;

      Instruction := viMov;
      AState.PushStoredAsArgument(True);
      with AnalyzeExpression(Expr, AState) do begin
        Source.First := Value;
        Modes[msFirstSource] := Mode;
      end;
      AState.PopStoredAsArgument;
      Modes[msDestination] := rmRegister;
      Destination := GetAvailableRegistry(Expr, AState);
      StoredAsArgument := True;
    end;

    UpdateVirtualCodeBreakpoint(VirtualCode, Expr);
    AnalyzeDocPos(Expr.StartPos, AState);
    AState.AddVirtualCode(VirtualCode);
  end;

  with VirtualCode do begin
    Reset;
    StoredAsArgument := AState.IsStoredAsArgument;

    if TTopazCallExpression(AExpr).ArrayStyled then
      Instruction := viMapCall
    else begin
      Instruction := viCall;
      // Member calls include a receiver, which event fields must not receive.
      Metadata := Ord(SelfPushed);
    end;

    if TTopazCallExpression(AExpr).ArrayStyled then begin
      Source.First := IndexedValue.Value;
      Modes[msFirstSource] := IndexedValue.Mode;
    end else if SelfPushed then begin
      Expr := TTopazCallExpression(AExpr).Callee;
      VirtualCodeEx.Reset;
      if TTopazRetrieveExpression(Expr).Element.Kind = ekSelf then
        VirtualCodeEx.Instruction := viSelfMemb
      else if TTopazRetrieveExpression(Expr).Element.Kind = ekVia then begin
        VirtualCodeEx.Instruction := viViaMemb;
        VirtualCodeEx.Metadata := AddViaFeature(Hash(TopazUpperCase(
          TTopazViaExpression(TTopazRetrieveExpression(Expr).Element).Identifier.Term)));
      end else
        VirtualCodeEx.Instruction := viMemb;
      VirtualCodeEx.Destination := GetAvailableRegistry(Expr, AState);
      VirtualCodeEx.Modes[msDestination] := rmRegister;
      VirtualCodeEx.Source.First := SelfValue.Value;
      VirtualCodeEx.Modes[msFirstSource] := SelfValue.Mode;
      VirtualCodeEx.Source.Second := FNames.AddName(TopazUpperCase(TTopazRetrieveExpression(Expr).Identifier.Term));
      VirtualCodeEx.Modes[msSecondSource] := rmReference;
      UpdateVirtualCodeBreakpoint(VirtualCodeEx, Expr);
      AnalyzeDocPos(Expr.StartPos, AState);
      AState.AddVirtualCode(VirtualCodeEx);
      Source.First := VirtualCodeEx.Destination;
      Modes[msFirstSource] := rmRegister;
    end else begin
      AState.PushStoredAsArgument(False);
      with AnalyzeExpression(TTopazCallExpression(AExpr).Callee, AState) do begin
        Source.First := Value;
        Modes[msFirstSource] := Mode;
      end;
      AState.PopStoredAsArgument;
    end;

    Source.Second := CLen;
    if (Instruction = viMapCall) or SelfPushed then
      Source.Second += 1;

    Modes[msSecondSource] := rmImmediate;
    Destination := GetAvailableRegistry(AExpr, AState);
    Modes[msDestination] := rmRegister;
  end;

  UpdateVirtualCodeBreakpoint(VirtualCode, AExpr);
  AnalyzeDocPos(AExpr.StartPos, AState);
  AState.AddVirtualCode(VirtualCode);

  Result.Value := VirtualCode.Destination;
  Result.Mode := VirtualCode.Modes[msDestination];
end;

function TTopazXEmitter.AnalyzeRetrieveExpression(const AExpr: TTopazExpression;
  var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
var
  VirtualCode: TTopazXVirtualCode;
begin
  with VirtualCode do begin
    Reset;

    if TTopazRetrieveExpression(AExpr).Element.Kind = ekSelf then
      Instruction := viSelfMemb
    else if TTopazRetrieveExpression(AExpr).Element.Kind = ekVia then begin
      Instruction := viViaMemb;
      Metadata := AddViaFeature(Hash(TopazUpperCase(
        TTopazViaExpression(TTopazRetrieveExpression(AExpr).Element).Identifier.Term)));
    end else
      Instruction := viMemb;

    StoredAsArgument := AState.IsStoredAsArgument;
    Destination := GetAvailableRegistry(AExpr, AState);
    Modes[msDestination] := rmRegister;
    AState.PushStoredAsArgument(False);
    with AnalyzeExpression(TTopazRetrieveExpression(AExpr).Element, AState) do begin
      Source.First := Value;
      Modes[msFirstSource] := Mode;
    end;
    AState.PopStoredAsArgument;

    Source.Second := FNames.AddName(TopazUpperCase(TTopazRetrieveExpression(AExpr).Identifier.Term));
    Modes[msSecondSource] := rmReference;
  end;

  UpdateVirtualCodeBreakpoint(VirtualCode, AExpr);
  AnalyzeDocPos(AExpr.StartPos, AState);
  AState.AddVirtualCode(VirtualCode);

  Result.Value := VirtualCode.Destination;
  Result.Mode := VirtualCode.Modes[msDestination];
end;

function TTopazXEmitter.AnalyzeRefExpression(const AExpr: TTopazExpression; var
  AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
var
  VirtualCode: TTopazXVirtualCode;
  Operand: TTopazXEmitterExpressionResult;
begin
  if TTopazRefExpression(AExpr).Operand.Kind <> ekVarConst then
    raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos, secIllegalExpression, []);

  Operand := AnalyzeExpression(TTopazRefExpression(AExpr).Operand, AState);

  with VirtualCode do begin
    Reset;
    Instruction := viRef;
    StoredAsArgument := AState.IsStoredAsArgument;
    Destination := GetAvailableRegistry(AExpr, AState);
    Modes[msDestination] := rmRegister;
    Source.First := Operand.Value;
    Modes[msFirstSource] := Operand.Mode;
  end;

  UpdateVirtualCodeBreakpoint(VirtualCode, AExpr);
  AnalyzeDocPos(AExpr.StartPos, AState);
  AState.AddVirtualCode(VirtualCode);

  Result.Value := VirtualCode.Destination;
  Result.Mode := VirtualCode.Modes[msDestination];
end;

function TTopazXEmitter.AnalyzeEventExpression(const AExpr: TTopazExpression;
  var AState: TTopazXEmitterState): TTopazXEmitterExpressionResult;
var
  Ev: TTopazEventExpression absolute AExpr;
  Proto: TTopazFunctionPrototype;
  VirtualCode: TTopazXVirtualCode;
  HName: UInt32;
  EventReg: UInt32;
  I, SizePos: SizeInt;
  St: TTopazXEmitterState;
  Local: TTopazXEmitterStateLocal;
begin
  Proto := AnalyzeEventPrototype(Ev.Proto, AState.ModuleID, AExpr);
  FVM.FunctionPrototype[Proto.RegistryHash] := @Proto;

  VirtualCode.Reset;
  VirtualCode.Instruction := viNewEvent;
  EventReg := GetAvailableRegistry(AExpr, AState);
  VirtualCode.Destination := EventReg;
  VirtualCode.Modes[msDestination] := rmRegister;
  VirtualCode.Source.Immediate := Proto.RegistryHash;
  VirtualCode.StoredAsArgument := AState.IsStoredAsArgument;
  AState.AddVirtualCode(VirtualCode);

  HName := Hash('EVENT(' + IntToHex(Proto.HashCache) + ')'{%H-});
  FVM.AddEventType('', Proto, AState.ModuleID);
  if not (FVM.HasType(AState.ModuleID, HName) or FVM.HasGlobalType(HName)) then
    raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos, secIllegalExpression, []);

  VirtualCode.Reset;
  VirtualCode.Instruction := viEventImpl;
  VirtualCode.Destination := HName;
  VirtualCode.Modes[msDestination] := rmReference;
  AState.AddVirtualCode(VirtualCode);
  SizePos := High(AState.Code);

  St.Init(AState.Emitter);
  St.ModuleID := AState.ModuleID;
  St.Registers := Copy(AState.Registers);
  St.UsedRegisters := Copy(AState.UsedRegisters);
  St.LocalsStack := Copy(AState.LocalsStack);
  St.FuncDepth := AState.FuncDepth + 1;
  St.ReturnsValue := [Assigned(Proto.ReturnXType)];

  if Assigned(Ev.Body) then begin
    St.PushStackFrame;

    if Assigned(Proto.ReturnXType) then begin
      Local := Default(TTopazXEmitterStateLocal);
      Local.HashName := TopazBasicHashResult;
      St.LocalsStack[High(St.LocalsStack)].AddLocal(Local);
    end;

    if fpfVariadic in Proto.Flags then begin
      Local := Default(TTopazXEmitterStateLocal);
      Local.HashName := TopazBasicHashVarArgsIDENTIFIER;
      St.LocalsStack[High(St.LocalsStack)].AddLocal(Local);
    end;

    if fpfMappedArgs in Proto.Flags then begin
      Local := Default(TTopazXEmitterStateLocal);
      Local.HashName := TopazBasicHashMapArgsIDENTIFIER;
      St.LocalsStack[High(St.LocalsStack)].AddLocal(Local);
    end;

    for I := 0 to Ev.Proto.Params.Count - 1 do begin
      Local := Default(TTopazXEmitterStateLocal);
      Local.HashName := Hash(TopazUpperCase(Ev.Proto.Params[I].Name.Term));
      St.LocalsStack[High(St.LocalsStack)].AddLocal(Local);
    end;

    if Ev.Body.Kind <> skBlock then
      AnalyzeStatement(Ev.Body, St)
    else
      for I := 0 to TTopazBlockStatement(Ev.Body).Statements.Count - 1 do
        AnalyzeStatement(TTopazBlockStatement(Ev.Body).Statements[I], St);

    if (Length(St.Code) > 0) and not (St.Code[High(St.Code)].Instruction in [viStop, viExit, viReturn]) then begin
      VirtualCode.Reset;
      if Assigned(Proto.ReturnXType) then
        VirtualCode.Instruction := viReturn
      else
        VirtualCode.Instruction := viExit;
      St.AddVirtualCode(VirtualCode);
    end;

    for I := Low(St.Code) to High(St.Code) do
      AState.AddVirtualCode(St.Code[I]);
  end;

  if High(AState.Code) = SizePos then begin
    VirtualCode.Reset;
    if Assigned(Proto.ReturnXType) then
      VirtualCode.Instruction := viReturn
    else
      VirtualCode.Instruction := viExit;
    AState.AddVirtualCode(VirtualCode);
  end;

  AState.Code[SizePos].Source.Immediate := High(AState.Code) - SizePos;

  Result.Value := EventReg;
  Result.Mode := rmRegister;
end;

procedure TTopazXEmitter.AnalyzeStatement(const AStmt: TTopazStatement; var
  AState: TTopazXEmitterState);
var
  Proc: TTopazXEmitterStatementAnalysis;
  LoopPos: SizeInt;
begin
  Proc := FStatementAnalysisTable[AStmt.Kind];

  if not Assigned(Proc) then
    exit;

  LoopPos := -1;
  if AStmt.Kind in [skWhile, skForSimple, skForeach] then
    LoopPos := EmitNativeLoop(AStmt, AState);

  Proc(AStmt, AState);

  if LoopPos >= 0 then
    AState.Code[LoopPos].Destination := Length(AState.Code) - AState.JumpOffset;
end;

function TTopazXEmitter.EmitNativeLoop(const AStmt: TTopazStatement;
  var AState: TTopazXEmitterState): SizeInt;
{$if defined(CPUX86_64) or defined(CPUAARCH64)}
var
  Loop: TTopazNativeLoop;
  ID: TTopazXEmitterExpressionResult;
  VirtualCode: TTopazXVirtualCode;
  I: SizeInt;
{$endif}
begin
  Result := -1;
  {$if defined(CPUX86_64) or defined(CPUAARCH64)}
  if (FVM.OptimizationLevel < tlO1) or
     (GetEnvironmentVariable('TOPAZ_NO_AUTOJIT') <> '') then
    exit;

  Loop := CreateTopazNativeLoop(FVM, AStmt);
  if not Assigned(Loop) then
    exit;

  for I := 0 to High(Loop.Variables) do begin
    ID := GetVarConstID(Loop.Variables[I].Name, AState);
    if not (ID.Mode in [rmReference, rmLocal]) then begin
      Loop.Free;
      exit;
    end;
    Loop.Variables[I].ID := ID.Value;
    Loop.Variables[I].Mode := ID.Mode;
  end;

  VirtualCode.Reset;
  VirtualCode.Instruction := viLoopNative;
  VirtualCode.Modes[msFirstSource] := rmImmediate;
  VirtualCode.Modes[msDestination] := rmImmediate;
  RegisterTopazNativeLoop(FVM, Loop);
  VirtualCode.Source.Immediate := PtrUInt(Pointer(Loop));
  AState.AddVirtualCode(VirtualCode);
  Result := High(AState.Code);
  {$endif}
end;

function TTopazXEmitter.EmitAsmStatement(AExpr: TTopazExpression;
  var AState: TTopazXEmitterState): Boolean;
var
  Name: UnicodeString;
  Arguments: TTopazExpressions;
  VirtualCode: TTopazXVirtualCode;
  First, Count, I, J: SizeInt;

  function LabelArgument(AIndex: SizeInt): SizeInt;
  begin
    Result := StrToInt64(String(TTopazXLiteralExpression(Arguments[AIndex]).Identifier.Term));
  end;

  procedure AddJump(AInstruction: TTopazXVirtualInstruction; AID: SizeInt);
  begin
    VirtualCode.Reset;
    VirtualCode.Instruction := AInstruction;
    AState.AddVirtualCode(VirtualCode);
    SetLength(FAsmJumps, Length(FAsmJumps) + 1);
    FAsmJumps[High(FAsmJumps)].ID := AID;
    FAsmJumps[High(FAsmJumps)].Position := High(AState.Code);
  end;

begin
  Result := False;
  if (AExpr.Kind <> ekCall) or TTopazCallExpression(AExpr).ArrayStyled or
    (TTopazCallExpression(AExpr).Callee.Kind <> ekVarConst) then
    exit;
  Name := TopazUpperCase(TTopazVarConstExpression(TTopazCallExpression(AExpr).Callee).Identifier.Term);
  if Copy(Name, 1, 5) <> '__ASM' then
    exit;
  Arguments := TTopazPackExpression(TTopazCallExpression(AExpr).Arguments).Elements;

  if Name = '__ASMLABEL' then begin
    SetLength(FAsmLabels, Length(FAsmLabels) + 1);
    FAsmLabels[High(FAsmLabels)].ID := LabelArgument(0);
    FAsmLabels[High(FAsmLabels)].Position := Length(AState.Code);
  end else if Name = '__ASMJUMP' then
    AddJump(viJump, LabelArgument(0))
  else if Name = '__ASMJUMPIF' then begin
    VirtualCode.Reset;
    VirtualCode.Instruction := viTest;
    AState.PushStoredAsArgument(False);
    with AnalyzeExpression(Arguments[1], AState) do begin
      VirtualCode.Source.First := Value;
      VirtualCode.Modes[msFirstSource] := Mode;
    end;
    AState.PopStoredAsArgument;
    AState.AddVirtualCode(VirtualCode);
    AddJump(viJumpT, LabelArgument(0));
  end else if Name = '__ASMEND' then begin
    First := LabelArgument(0);
    Count := LabelArgument(1);
    for I := High(FAsmJumps) downto 0 do
      if (FAsmJumps[I].ID >= First) and (FAsmJumps[I].ID < First + Count) then begin
        for J := High(FAsmLabels) downto 0 do
          if FAsmLabels[J].ID = FAsmJumps[I].ID then begin
            AState.Code[FAsmJumps[I].Position].Source.Immediate :=
              QWord(FAsmLabels[J].Position - AState.JumpOffset);
            break;
          end;
        Delete(FAsmJumps, I, 1);
      end;
    for J := High(FAsmLabels) downto 0 do
      if (FAsmLabels[J].ID >= First) and (FAsmLabels[J].ID < First + Count) then
        Delete(FAsmLabels, J, 1);
  end else
    exit;
  Result := True;
end;

procedure TTopazXEmitter.AnalyzeExpressionStatement(const AStmt: TTopazStatement;
  var AState: TTopazXEmitterState);
var
  Mark, I: SizeInt;
begin
  if TTopazExpressionStatement(AStmt).Expression.Kind = ekLiteral then
    exit;

  if EmitAsmStatement(TTopazExpressionStatement(AStmt).Expression, AState) then
    exit;

  Mark := Length(AState.UsedRegisters);
  AState.PushStoredAsArgument(False);
  AnalyzeExpression(TTopazExpressionStatement(AStmt).Expression, AState);
  if Length(AState.Code) > 0 then
    AState.Code[High(AState.Code)].HasBreakpoint := AStmt.Breakpoint;
  AState.PopStoredAsArgument;
  for I := Mark to High(AState.UsedRegisters) do
    AState.Registers[AState.UsedRegisters[I]] := False;
  if Length(AState.UsedRegisters) > Mark then
    SetLength(AState.UsedRegisters, Mark);
end;

procedure TTopazXEmitter.AnalyzePackStatement(const AStmt: TTopazStatement; var
  AState: TTopazXEmitterState);
var
  i: SizeInt;
begin
  for i := 0 to TTopazPackStatement(AStmt).Statements.Count-1 do
    AnalyzeStatement(TTopazPackStatement(AStmt).Statements[i], AState);
end;

procedure TTopazXEmitter.AnalyzeFinalizer(const AStmt: TTopazBlockStatement;
  var AState: TTopazXEmitterState);
var
  VirtualCode: TTopazXVirtualCode;
begin
  if AStmt.Kind <> skSynchronized then begin
    AnalyzeStatement(AStmt, AState);
    exit;
  end;

  VirtualCode.Reset;
  VirtualCode.Instruction := viCSl;
  AState.AddVirtualCode(VirtualCode);
end;

procedure TTopazXEmitter.AnalyzeBlockAndSyncStatement(const AStmt:
  TTopazStatement; var AState: TTopazXEmitterState);

  function CheckIfBlockNeeded(const AStmts: TTopazStatements): Boolean;
  var
    i: SizeInt;
  begin
    Result := False;

    for i := 0 to AStmts.Count-1 do
      case AStmts[i].Kind of
        skVarConstDecl, skFuncDecl, skPropertyDecl:
          exit(True);
        skPack:
          if CheckIfBlockNeeded(TTopazPackStatement(AStmts[i]).Statements) then
            exit(True);
      end;
  end;

  function CountLocals(const AStmts: TTopazStatements): UInt32;
  var
    i: SizeInt;
  begin
    Result := 0;

    for i := 0 to AStmts.Count-1 do
      case AStmts[i].Kind of
        skFuncDecl, skPropertyDecl, skVarConstDecl:
          Result += 1;
        skPack:
          Result += CountLocals(TTopazPackStatement(AStmts[i]).Statements);
      end;
  end;

var
  i, PrevPos, TryPos, DispatchPos, FinallyPos, BodyJump, DispatchJump: SizeInt;
  VirtualCode: TTopazXVirtualCode;
  OptBlock: Boolean;

  function EmitCode(AInstruction: TTopazXVirtualInstruction): SizeInt;
  begin
    VirtualCode.Reset;
    VirtualCode.Instruction := AInstruction;
    AState.AddVirtualCode(VirtualCode);
    Result := High(AState.Code);
  end;

begin
  TryPos := -1;

  if TTopazBlockStatement(AStmt).Statements.Empty then
    exit;

  OptBlock := CheckIfBlockNeeded(TTopazBlockStatement(AStmt).Statements) or
    (FVM.OptimizationLevel = tlO0);

  if OptBlock then begin
    with VirtualCode do begin
      Reset;
      Instruction := viPushSF;
      Modes[msDestination] := rmImmediate;
      Source.First := CountLocals(TTopazBlockStatement(AStmt).Statements);
      Modes[msFirstSource] := rmImmediate;
    end;

    UpdateVirtualCodeBreakpoint(VirtualCode, AStmt);
    AState.AddVirtualCode(VirtualCode);
    AState.PushStackFrame;
    PrevPos := High(AState.Code);
  end;

  if AStmt.Kind = skSynchronized then begin
    AnalyzeDocPos(AStmt.StartPos, AState);
    EmitCode(viCSe);
    TryPos := EmitCode(viTryEnter);

    SetLength(AState.ActiveFinalizers, Length(AState.ActiveFinalizers) + 1);
    AState.ActiveFinalizers[High(AState.ActiveFinalizers)] := TTopazBlockStatement(AStmt);
  end;

  for i := 0 to TTopazBlockStatement(AStmt).Statements.Count-1 do begin
    AnalyzeStatement(TTopazBlockStatement(AStmt).Statements[i], AState);

    if (FVM.OptimizationLevel > tlO0) and
       ((TTopazBlockStatement(AStmt).Statements[i].Kind in [skExit, skStop]) or
        ((TTopazBlockStatement(AStmt).Statements[i].Kind in [skBreak, skContinue]) and
         not Assigned(TTopazLoopControlStatement(
           TTopazBlockStatement(AStmt).Statements[i]).Condition))) then
      break;
  end;

  if AStmt.Kind = skSynchronized then begin
    SetLength(AState.ActiveFinalizers, Length(AState.ActiveFinalizers) - 1);
    EmitCode(viTryLeave);
    BodyJump := EmitCode(viJump);

    DispatchPos := Length(AState.Code);
    EmitCode(viTryLeave);
    DispatchJump := EmitCode(viJump);

    FinallyPos := Length(AState.Code);
    EmitCode(viCSl);
    EmitCode(viRethrow);

    AState.Code[BodyJump].Source.Immediate := QWord(FinallyPos - AState.JumpOffset);
    AState.Code[DispatchJump].Source.Immediate := QWord(FinallyPos - AState.JumpOffset);
    AState.Code[TryPos].Destination := DispatchPos - AState.JumpOffset;
    AState.Code[TryPos].Source.First := FinallyPos - AState.JumpOffset;
    AState.Code[TryPos].Source.Second := Length(AState.Code) - AState.JumpOffset;
  end;

  if OptBlock then begin
    with VirtualCode do begin
      Reset;
      Instruction := viPopSF;
    end;

    AState.AddVirtualCode(VirtualCode);
    AState.Code[PrevPos].Destination := Length(AState.Code) - PrevPos;
    AState.PopStackFrame;
  end;
end;

procedure TTopazXEmitter.AnalyzeReturnStatement(const AStmt: TTopazStatement;
  var AState: TTopazXEmitterState);
var
  VirtualCode: TTopazXVirtualCode;
  ReturnCode: TTopazXVirtualCode;
  Finalizers: array of TTopazBlockStatement;
  I: SizeInt;
begin
  AnalyzeDocPos(AStmt.StartPos, AState);
  VirtualCode.Reset;

  if AStmt.Kind = skStop then
    VirtualCode.Instruction := viStop
  else
    VirtualCode.Instruction := viExit;

  if (VirtualCode.Instruction = viExit) and
    not Assigned(TTopazExitStatement(AStmt).CodeExpression) and
    (Length(AState.ReturnsValue) > 0) and AState.ReturnsValue[High(AState.ReturnsValue)] then
    VirtualCode.Instruction := viReturn;

  if Assigned(TTopazExitStatement(AStmt).CodeExpression) then begin
    if VirtualCode.Instruction = viExit then
      VirtualCode.Instruction := viReturn;

    AState.PushStoredAsArgument(False);
    with AnalyzeExpression(TTopazExitStatement(AStmt).CodeExpression, AState) do begin
      VirtualCode.Destination := Value;
      VirtualCode.Modes[msDestination] := Mode;
    end;
    AState.PopStoredAsArgument;
  end;

  ReturnCode := VirtualCode;
  Finalizers := Copy(AState.ActiveFinalizers, 0,
    Length(AState.ActiveFinalizers));
  for I := High(Finalizers) downto 0 do begin
    VirtualCode.Reset;
    VirtualCode.Instruction := viTryLeave;
    AState.AddVirtualCode(VirtualCode);
    if not Assigned(Finalizers[I]) then
      Continue;

    SetLength(AState.ActiveFinalizers, I);
    AnalyzeFinalizer(Finalizers[I], AState);
  end;
  AState.ActiveFinalizers := Finalizers;

  VirtualCode := ReturnCode;
  UpdateVirtualCodeBreakpoint(VirtualCode, AStmt);
  AState.AddVirtualCode(VirtualCode);
end;

procedure TTopazXEmitter.AnalyzeYieldStatement(const AStmt: TTopazStatement;
  var AState: TTopazXEmitterState);
var
  VirtualCode: TTopazXVirtualCode;
begin
  AnalyzeDocPos(AStmt.StartPos, AState);
  VirtualCode.Reset;
  VirtualCode.Instruction := viYield;

  AState.PushStoredAsArgument(False);
  with AnalyzeExpression(TTopazYieldStatement(AStmt).Expression, AState) do begin
    VirtualCode.Destination := Value;
    VirtualCode.Modes[msDestination] := Mode;
  end;
  AState.PopStoredAsArgument;

  UpdateVirtualCodeBreakpoint(VirtualCode, AStmt);
  AState.AddVirtualCode(VirtualCode);
end;

procedure TTopazXEmitter.AnalyzeIfStatement(const AStmt: TTopazStatement; var
  AState: TTopazXEmitterState);
var
  VirtualCode: TTopazXVirtualCode;
  PrevPos, EndPos: SizeInt;
  IsTrueCondition: Boolean = True;
begin
  IsTrueCondition := (FVM.OptimizationLevel = tlO0) or
    (EvaluateExpression(TTopazIfStatement(AStmt).Condition) <> 0);

  if IsTrueCondition then begin
    VirtualCode.Reset;
    VirtualCode.Instruction := viTest;

    AState.PushStoredAsArgument(False);
    with AnalyzeExpression(TTopazIfStatement(AStmt).Condition, AState) do begin
      VirtualCode.Source.First := Value;
      VirtualCode.Modes[msFirstSource] := Mode;
    end;
    AState.PopStoredAsArgument;

    UpdateVirtualCodeBreakpoint(VirtualCode, AStmt);
    AState.AddVirtualCode(VirtualCode);

    PrevPos := Length(AState.Code);
    EndPos := -1;

    VirtualCode.Reset;
    VirtualCode.Instruction := viJumpF;
    AState.AddVirtualCode(VirtualCode);

    if Assigned(TTopazIfStatement(AStmt).TrueBranch) then begin
      AnalyzeStatement(TTopazIfStatement(AStmt).TrueBranch, AState);

      VirtualCode.Reset;
      VirtualCode.Instruction := viJump;
      VirtualCode.Source.Immediate := Length(AState.Code) - AState.JumpOffset;
      AState.AddVirtualCode(VirtualCode);
      EndPos := High(AState.Code);
    end;

    VirtualCode.Reset;
    VirtualCode.Instruction := viNop;
    AState.AddVirtualCode(VirtualCode);

    AState.Code[PrevPos].Source.Immediate := High(AState.Code) - AState.JumpOffset;
  end;

  if Assigned(TTopazIfStatement(AStmt).ElseBranch) then
    AnalyzeStatement(TTopazIfStatement(AStmt).ElseBranch, AState);

  if IsTrueCondition and (EndPos > -1) then
    AState.Code[EndPos].Source.Immediate := Length(AState.Code) - AState.JumpOffset;
end;

procedure TTopazXEmitter.AnalyzeCaseStatement(const AStmt: TTopazStatement;
  var AState: TTopazXEmitterState);
var
  S: TTopazCaseStatement;
  Labels: TTopazPackExpression;
  Value, LabelValue: TTopazXEmitterExpressionResult;
  Code: TTopazXVirtualCode;
  Selector, Comparison: UInt32;
  I, J, NextCase, BodyPos: SizeInt;
  Matches, Exits: array of SizeInt;
begin
  S := TTopazCaseStatement(AStmt);
  AState.PushStoredAsArgument(False);
  try
    Value := AnalyzeExpression(S.Value, AState);
    Selector := GetAvailableRegistry(S, AState);
    Comparison := GetAvailableRegistry(S, AState);
    Code.Reset;
    Code.Instruction := viMov;
    Code.Destination := Selector;
    Code.Modes[msDestination] := rmRegister;
    Code.Source.First := Value.Value;
    Code.Modes[msFirstSource] := Value.Mode;
    UpdateVirtualCodeBreakpoint(Code, S);
    AState.AddVirtualCode(Code);
    Exits := nil;
    for I := 0 to S.Cases.Count - 1 do begin
      Labels := TTopazPackExpression(S.Cases[I].Conditions);
      Matches := nil;
      for J := 0 to Labels.Elements.Size - 1 do begin
        LabelValue := AnalyzeExpression(Labels.Elements[J], AState);
        Code.Reset;
        Code.Instruction := viEq;
        Code.Destination := Comparison;
        Code.Modes[msDestination] := rmRegister;
        Code.Source.First := Selector;
        Code.Modes[msFirstSource] := rmRegister;
        Code.Source.Second := LabelValue.Value;
        Code.Modes[msSecondSource] := LabelValue.Mode;
        AState.AddVirtualCode(Code);
        Code.Reset;
        Code.Instruction := viTest;
        Code.Source.First := Comparison;
        Code.Modes[msFirstSource] := rmRegister;
        AState.AddVirtualCode(Code);
        Code.Reset;
        Code.Instruction := viJumpT;
        Insert(Length(AState.Code), Matches, Length(Matches));
        AState.AddVirtualCode(Code);
      end;
      Code.Reset;
      Code.Instruction := viJump;
      NextCase := Length(AState.Code);
      AState.AddVirtualCode(Code);
      BodyPos := Length(AState.Code);
      for J := 0 to High(Matches) do
        AState.Code[Matches[J]].Source.Immediate := BodyPos - AState.JumpOffset;
      if Assigned(S.Cases[I].Statement) then
        AnalyzeStatement(S.Cases[I].Statement, AState);
      Code.Reset;
      Code.Instruction := viJump;
      Insert(Length(AState.Code), Exits, Length(Exits));
      AState.AddVirtualCode(Code);
      AState.Code[NextCase].Source.Immediate := Length(AState.Code) - AState.JumpOffset;
    end;
    if Assigned(S.DefaultCase) and Assigned(S.DefaultCase.Statement) then
      AnalyzeStatement(S.DefaultCase.Statement, AState);
    for I := 0 to High(Exits) do
      AState.Code[Exits[I]].Source.Immediate := Length(AState.Code) - AState.JumpOffset;
  finally
    AState.PopStoredAsArgument;
  end;
end;

procedure TTopazXEmitter.AnalyzeLoopControlStatement(const AStmt: TTopazStatement;
  var AState: TTopazXEmitterState);
var
  VirtualCode: TTopazXVirtualCode;
  SkipPos, JumpPos, I, Top, Levels: SizeInt;
  Finalizers: array of TTopazBlockStatement;
begin
  if Length(AState.LoopFrames) <= AState.LoopBase then
    raise ETopazSyntaxError.Create(AStmt.StartPos, AStmt.EndPos, secOutsideLoop,
      [IfThen(AStmt.Kind = skBreak, 'break', 'continue')]);
  Levels := TTopazLoopControlStatement(AStmt).Levels;
  if Levels < 0 then
    Levels := Length(AState.LoopFrames) - AState.LoopBase;
  if Levels > Length(AState.LoopFrames) - AState.LoopBase then
    raise ETopazSyntaxError.Create(AStmt.StartPos, AStmt.EndPos, secCustom,
      [TopazMessage(tmTheLoopCountIsLargerThanThe)]);
  Top := Length(AState.LoopFrames) - Levels;
  SkipPos := -1;
  if Assigned(TTopazLoopControlStatement(AStmt).Condition) then begin
    VirtualCode.Reset;
    VirtualCode.Instruction := viTest;
    AState.PushStoredAsArgument(False);
    with AnalyzeExpression(TTopazLoopControlStatement(AStmt).Condition, AState) do begin
      VirtualCode.Source.First := Value;
      VirtualCode.Modes[msFirstSource] := Mode;
    end;
    AState.PopStoredAsArgument;
    UpdateVirtualCodeBreakpoint(VirtualCode, AStmt);
    AState.AddVirtualCode(VirtualCode);
    VirtualCode.Reset;
    VirtualCode.Instruction := viJumpF;
    AState.AddVirtualCode(VirtualCode);
    SkipPos := High(AState.Code);
  end;
  Finalizers := Copy(AState.ActiveFinalizers, 0, Length(AState.ActiveFinalizers));
  for I := High(Finalizers) downto AState.LoopFinalizers[Top] do begin
    VirtualCode.Reset;
    VirtualCode.Instruction := viTryLeave;
    AState.AddVirtualCode(VirtualCode);
    if Assigned(Finalizers[I]) then begin
      SetLength(AState.ActiveFinalizers, I);
      AnalyzeFinalizer(Finalizers[I], AState);
    end;
  end;
  AState.ActiveFinalizers := Finalizers;
  for I := 1 to Length(AState.LocalsStack) - AState.LoopFrames[Top] do begin
    VirtualCode.Reset;
    VirtualCode.Instruction := viDropSF;
    AState.AddVirtualCode(VirtualCode);
  end;
  VirtualCode.Reset;
  VirtualCode.Instruction := viJump;
  UpdateVirtualCodeBreakpoint(VirtualCode, AStmt);
  AState.AddVirtualCode(VirtualCode);
  JumpPos := High(AState.Code);
  if AStmt.Kind = skBreak then begin
    SetLength(AState.LoopBreaks[Top], Length(AState.LoopBreaks[Top]) + 1);
    AState.LoopBreaks[Top][High(AState.LoopBreaks[Top])] := JumpPos;
  end else begin
    SetLength(AState.LoopContinues[Top], Length(AState.LoopContinues[Top]) + 1);
    AState.LoopContinues[Top][High(AState.LoopContinues[Top])] := JumpPos;
  end;
  if SkipPos >= 0 then
    AState.Code[SkipPos].Source.Immediate := Length(AState.Code) - AState.JumpOffset;
end;

procedure TTopazXEmitter.AnalyzeWhileStatement(const AStmt: TTopazStatement;
  var AState: TTopazXEmitterState);
var
  VirtualCode: TTopazXVirtualCode;
  PrevPos, StartPos: SizeInt;
begin
  if (FVM.OptimizationLevel >= tlO1) and
    (EvaluateExpression(TTopazIfStatement(AStmt).Condition) = 0) then
    exit;

  StartPos := Length(AState.Code);

  VirtualCode.Reset;
  VirtualCode.Instruction := viTest;

  AState.PushStoredAsArgument(False);
  with AnalyzeExpression(TTopazWhileStatement(AStmt).Condition, AState) do begin
    VirtualCode.Source.First := Value;
    VirtualCode.Modes[msFirstSource] := Mode;
  end;
  AState.PopStoredAsArgument;

  UpdateVirtualCodeBreakpoint(VirtualCode, AStmt);
  AState.AddVirtualCode(VirtualCode);

  VirtualCode.Reset;
  VirtualCode.Instruction := viJumpF;
  AState.AddVirtualCode(VirtualCode);
  PrevPos := High(AState.Code);

  AState.BeginLoop;
  AnalyzeStatement(TTopazWhileStatement(AStmt).Body, AState);

  VirtualCode.Reset;
  VirtualCode.Instruction := viJump;
  VirtualCode.Source.Immediate := StartPos - AState.JumpOffset;
  AState.AddVirtualCode(VirtualCode);

  AState.Code[PrevPos].Source.Immediate := Length(AState.Code) - AState.JumpOffset;
  AState.EndLoop(Length(AState.Code), StartPos);
end;

procedure TTopazXEmitter.AnalyzeRepeatStatement(const AStmt: TTopazStatement;
  var AState: TTopazXEmitterState);
var
  VirtualCode: TTopazXVirtualCode;
  Body: TTopazBlockStatement;
  I, BodyPos, ExitJumpPos, PushPos, ContinuePos: SizeInt;
  LocalCount: UInt32;
  HasLoopFrame: Boolean;

  function CountLocals(const AStatements: TTopazStatements): UInt32;
  var
    J: SizeInt;
  begin
    Result := 0;
    for J := 0 to AStatements.Count - 1 do
      case AStatements[J].Kind of
        skFuncDecl, skPropertyDecl, skVarConstDecl:
          Inc(Result);
        skPack:
          Inc(Result, CountLocals(TTopazPackStatement(AStatements[J]).Statements));
      end;
  end;

begin
  Body := TTopazRepeatStatement(AStmt).Body;
  LocalCount := CountLocals(Body.Statements);
  HasLoopFrame := (LocalCount > 0) or (FVM.OptimizationLevel = tlO0);
  PushPos := -1;

  if HasLoopFrame then begin
    VirtualCode.Reset;
    VirtualCode.Instruction := viPushSF;
    VirtualCode.Modes[msDestination] := rmImmediate;
    VirtualCode.Source.First := LocalCount;
    VirtualCode.Modes[msFirstSource] := rmImmediate;
    UpdateVirtualCodeBreakpoint(VirtualCode, AStmt);
    AState.AddVirtualCode(VirtualCode);
    AState.PushStackFrame;
    PushPos := High(AState.Code);
  end;

  BodyPos := Length(AState.Code);
  AState.BeginLoop;
  for I := 0 to Body.Statements.Count - 1 do
    AnalyzeStatement(Body.Statements[I], AState);
  ContinuePos := Length(AState.Code);

  VirtualCode.Reset;
  VirtualCode.Instruction := viTest;
  AState.PushStoredAsArgument(False);
  with AnalyzeExpression(TTopazRepeatStatement(AStmt).Condition, AState) do begin
    VirtualCode.Source.First := Value;
    VirtualCode.Modes[msFirstSource] := Mode;
  end;
  AState.PopStoredAsArgument;
  UpdateVirtualCodeBreakpoint(VirtualCode, AStmt);
  AState.AddVirtualCode(VirtualCode);

  VirtualCode.Reset;
  VirtualCode.Instruction := viJumpT;
  AState.AddVirtualCode(VirtualCode);
  ExitJumpPos := High(AState.Code);

  VirtualCode.Reset;
  VirtualCode.Instruction := viJump;
  VirtualCode.Source.Immediate := BodyPos - AState.JumpOffset;
  AState.AddVirtualCode(VirtualCode);

  VirtualCode.Reset;
  VirtualCode.Instruction := viNop;
  AState.AddVirtualCode(VirtualCode);
  AState.Code[ExitJumpPos].Source.Immediate :=
    High(AState.Code) - AState.JumpOffset;
  AState.EndLoop(High(AState.Code), ContinuePos);

  if HasLoopFrame then begin
    VirtualCode.Reset;
    VirtualCode.Instruction := viPopSF;
    AState.AddVirtualCode(VirtualCode);
    AState.Code[PushPos].Destination := Length(AState.Code) - PushPos;
    AState.PopStackFrame;
  end;
end;

procedure TTopazXEmitter.AnalyzeTryStatement(const AStmt: TTopazStatement;
  var AState: TTopazXEmitterState);
type
  TSizeIntArray = array of SizeInt;
  THandlerJumpArray = array of TSizeIntArray;
var
  HeldRegister: UInt32;
  S: TTopazTryStatement absolute AStmt;
  VirtualCode: TTopazXVirtualCode;
  TryPos, DispatchPos, FinallyPos, EndPos, HandlerPushPos, JumpPos: SizeInt;
  HandlerJumps: THandlerJumpArray;
  EndJumps: TSizeIntArray;
  I, J: SizeInt;
  Local: TTopazXEmitterStateLocal;

  procedure EmitJump(AInstruction: TTopazXVirtualInstruction;
    out APosition: SizeInt);
  begin
    VirtualCode.Reset;
    VirtualCode.Instruction := AInstruction;
    AState.AddVirtualCode(VirtualCode);
    APosition := High(AState.Code);
  end;

  procedure PatchJump(const APosition, ATarget: SizeInt);
  begin
    AState.Code[APosition].Source.Immediate :=
      QWord(ATarget - AState.JumpOffset);
  end;

  procedure AddHandlerJump(AHandler: SizeInt; APosition: SizeInt);
  begin
    SetLength(HandlerJumps[AHandler], Length(HandlerJumps[AHandler]) + 1);
    HandlerJumps[AHandler][High(HandlerJumps[AHandler])] := APosition;
  end;

  procedure AddEndJump(APosition: SizeInt);
  begin
    SetLength(EndJumps, Length(EndJumps) + 1);
    EndJumps[High(EndJumps)] := APosition;
  end;

  function GetExceptionType(ATypeExpr: TTopazExpression): UInt32;
  var
    TypeName: TTopazSourceString;
    TypeObject: TObject;
  begin
    if ATypeExpr.Kind <> ekTypeDecl then
      Exit(GetType(ATypeExpr, AState.ModuleID));

    TypeName := TTopazTypeDeclExpression(ATypeExpr).Identifier.Term;
    Result := Hash(TopazUpperCase(TypeName));
    TypeObject := TObject(FVM.GetType(AState.ModuleID, Result));
    if not Assigned(TypeObject) then
      raise ETopazSyntaxError.Create(ATypeExpr.StartPos, ATypeExpr.EndPos,
        secIdentifierNotFound, [TypeName]);
    if (FVM.GetTypeKind(TypeObject) <> Ord(okFeature)) and
      not FVM.IsTypeDeclarable(TypeObject) then
      raise ETopazSyntaxError.Create(ATypeExpr.StartPos, ATypeExpr.EndPos,
        secInvalidTypeDeclaration, []);
  end;

begin
  SetLength(HandlerJumps, S.Handlers.Count);

  VirtualCode.Reset;
  VirtualCode.Instruction := viTryEnter;
  AState.AddVirtualCode(VirtualCode);
  TryPos := High(AState.Code);

  SetLength(AState.ActiveFinalizers,
    Length(AState.ActiveFinalizers) + 1);
  AState.ActiveFinalizers[High(AState.ActiveFinalizers)] := S.FinallyBody;

  AnalyzeStatement(S.Body, AState);

  VirtualCode.Reset;
  VirtualCode.Instruction := viTryLeave;
  AState.AddVirtualCode(VirtualCode);
  EmitJump(viJump, JumpPos);
  AddEndJump(JumpPos);

  DispatchPos := Length(AState.Code);
  for I := 0 to S.Handlers.Count - 1 do begin
    if S.Handlers[I].Types.Count = 0 then begin
      EmitJump(viJump, JumpPos);
      AddHandlerJump(I, JumpPos);
      Continue;
    end;

    for J := 0 to S.Handlers[I].Types.Count - 1 do begin
      VirtualCode.Reset;
      VirtualCode.Instruction := viCatchTest;
      VirtualCode.Modes[msDestination] := rmImmediate;
      VirtualCode.Destination := GetExceptionType(S.Handlers[I].Types[J]);
      AState.AddVirtualCode(VirtualCode);

      EmitJump(viJumpT, JumpPos);
      AddHandlerJump(I, JumpPos);
    end;
  end;

  if Assigned(S.FinallyBody) then begin
    VirtualCode.Reset;
    VirtualCode.Instruction := viTryLeave;
    AState.AddVirtualCode(VirtualCode);
    EmitJump(viJump, JumpPos);
    AddEndJump(JumpPos);
  end else begin
    VirtualCode.Reset;
    VirtualCode.Instruction := viRethrow;
    AState.AddVirtualCode(VirtualCode);
  end;

  for I := 0 to S.Handlers.Count - 1 do begin
    JumpPos := Length(AState.Code);
    for J := 0 to High(HandlerJumps[I]) do
      PatchJump(HandlerJumps[I][J], JumpPos);

    VirtualCode.Reset;
    VirtualCode.Instruction := viPushSF;
    VirtualCode.Modes[msDestination] := rmImmediate;
    AState.AddVirtualCode(VirtualCode);
    HandlerPushPos := High(AState.Code);

    AState.PushStackFrame;
    Local := Default(TTopazXEmitterStateLocal);
    Local.HashName := Hash('EXCEPTION');
    AState.LocalsStack[High(AState.LocalsStack)].AddLocal(Local);

    VirtualCode.Reset;
    VirtualCode.Instruction := viCatch;
    AState.AddVirtualCode(VirtualCode);
    AnalyzeStatement(S.Handlers[I].Body, AState);

    VirtualCode.Reset;
    VirtualCode.Instruction := viTryLeave;
    AState.AddVirtualCode(VirtualCode);
    VirtualCode.Reset;
    VirtualCode.Instruction := viPopSF;
    AState.AddVirtualCode(VirtualCode);
    AState.Code[HandlerPushPos].Destination :=
      Length(AState.Code) - HandlerPushPos;
    AState.PopStackFrame;

    EmitJump(viJump, JumpPos);
    AddEndJump(JumpPos);
  end;

  SetLength(AState.ActiveFinalizers,
    Length(AState.ActiveFinalizers) - 1);

  if Assigned(S.FinallyBody) then begin
    FinallyPos := Length(AState.Code);
    HeldRegister := GetAvailableRegistry(S.FinallyBody, AState);
    VirtualCode.Reset;
    VirtualCode.Instruction := viCatch;
    VirtualCode.Modes[msDestination] := rmRegister;
    VirtualCode.Destination := HeldRegister;
    AState.AddVirtualCode(VirtualCode);
    AnalyzeStatement(S.FinallyBody, AState);
    VirtualCode.Reset;
    VirtualCode.Instruction := viRethrow;
    VirtualCode.Modes[msDestination] := rmRegister;
    VirtualCode.Destination := HeldRegister;
    AState.AddVirtualCode(VirtualCode);
    AState.Registers[HeldRegister] := False;
  end else
    FinallyPos := 0;

  EndPos := Length(AState.Code);
  if FinallyPos > 0 then
    JumpPos := FinallyPos
  else
    JumpPos := EndPos;
  for I := 0 to High(EndJumps) do
    PatchJump(EndJumps[I], JumpPos);

  AState.Code[TryPos].Destination := DispatchPos - AState.JumpOffset;
  if FinallyPos > 0 then
    AState.Code[TryPos].Source.First := FinallyPos - AState.JumpOffset
  else
    AState.Code[TryPos].Source.First := 0;
  AState.Code[TryPos].Source.Second := EndPos - AState.JumpOffset;
end;

procedure TTopazXEmitter.AnalyzeRaiseStatement(const AStmt: TTopazStatement;
  var AState: TTopazXEmitterState);
var
  VirtualCode: TTopazXVirtualCode;
  ExprResult: TTopazXEmitterExpressionResult;
begin
  VirtualCode.Reset;
  VirtualCode.Instruction := viRaise;
  if Assigned(TTopazRaiseStatement(AStmt).Expression) then begin
    AState.PushStoredAsArgument(False);
    ExprResult := AnalyzeExpression(TTopazRaiseStatement(AStmt).Expression,
      AState);
    AState.PopStoredAsArgument;
  end else
    ExprResult := GetVarConstID('EXCEPTION', AState);
  VirtualCode.Destination := ExprResult.Value;
  VirtualCode.Modes[msDestination] := ExprResult.Mode;
  UpdateVirtualCodeBreakpoint(VirtualCode, AStmt);
  AState.AddVirtualCode(VirtualCode);
end;

procedure TTopazXEmitter.AnalyzeForStatement(const AStmt: TTopazStatement;
  var AState: TTopazXEmitterState);
var
  VirtualCode: TTopazXVirtualCode;
  ForStmt: TTopazCustomForStatement;
  Counter: TTopazXEmitterExpressionResult;
  Collection, LengthResult, InitValue, FinalValue, StepValue:
    TTopazXEmitterExpressionResult;
  NameHash, LoopStart, PushPos, ExitPos, PositiveJumpPos,
    PositiveExitPos, NegativeExitPos, BodyPos, ZeroJumpPos,
    InitialExitPos, NextExitPos, ContinuePos: SizeInt;
  Name: TTopazSourceString;
  Local: TTopazXEmitterStateLocal;
  HasLoopFrame: Boolean;
  Range: TTopazTypeDeclRangeExpression;

  procedure EmitBinary(AInstruction: TTopazXVirtualInstruction;
    ALeft: UInt32; ALeftMode: TTopazXVirtualInstructionMode;
    ARight: UInt32; ARightMode: TTopazXVirtualInstructionMode;
    out AResult: TTopazXEmitterExpressionResult);
  begin
    VirtualCode.Reset;
    VirtualCode.Instruction := AInstruction;
    VirtualCode.Destination := GetAvailableRegistry(AStmt, AState);
    VirtualCode.Modes[msDestination] := rmRegister;
    VirtualCode.Source.First := ALeft;
    VirtualCode.Modes[msFirstSource] := ALeftMode;
    VirtualCode.Source.Second := ARight;
    VirtualCode.Modes[msSecondSource] := ARightMode;
    UpdateVirtualCodeBreakpoint(VirtualCode, AStmt);
    AState.AddVirtualCode(VirtualCode);
    AResult.Value := VirtualCode.Destination;
    AResult.Mode := rmRegister;
  end;

  procedure EmitConditionJump(AValue: UInt32;
    AMode: TTopazXVirtualInstructionMode; AInstruction: TTopazXVirtualInstruction;
    out AJumpPos: SizeInt);
  begin
    VirtualCode.Reset;
    VirtualCode.Instruction := viTest;
    VirtualCode.Source.First := AValue;
    VirtualCode.Modes[msFirstSource] := AMode;
    AState.AddVirtualCode(VirtualCode);

    VirtualCode.Reset;
    VirtualCode.Instruction := AInstruction;
    AState.AddVirtualCode(VirtualCode);
    AJumpPos := High(AState.Code);
  end;

  procedure EmitConstant(AValue: Int64;
    out AResult: TTopazXEmitterExpressionResult);
  begin
    VirtualCode.Reset;
    VirtualCode.Instruction := viStore;
    VirtualCode.Destination := GetAvailableRegistry(AStmt, AState);
    VirtualCode.Modes[msDestination] := rmRegister;
    VirtualCode.Source.Immediate := PtrUInt(FVM.CreateObjectLongInteger(AValue));
    AState.AddVirtualCode(VirtualCode);
    AResult.Value := VirtualCode.Destination;
    AResult.Mode := rmRegister;
  end;

  procedure EmitCounterDeclaration(AType: TTopazExpression;
    AInitialValue: TTopazXEmitterExpressionResult);
  begin
    Name := ForStmt.Counter.Term;
    FNames.AddName(Name);
    Name := TopazUpperCase(Name);
    NameHash := FNames.AddName(Name);

    if Assigned(AState.LocalsStack[High(AState.LocalsStack)].FindLocal(NameHash)) or
      Assigned(FVM.GetType(AState.ModuleID, NameHash)) then
      raise ETopazSyntaxError.Create(ForStmt.Counter.StartPos,
        ForStmt.Counter.EndPos, secDuplicateIdentifier,
        [ForStmt.Counter.Term]);

    Local := Default(TTopazXEmitterStateLocal);
    Local.HashName := NameHash;
    Local.Depth := High(AState.LocalsStack);
    AState.LocalsStack[High(AState.LocalsStack)].AddLocal(Local);

    AnalyzeDocPos(ForStmt.Counter.StartPos, AState);
    VirtualCode.Reset;
    VirtualCode.Source.Immediate := GetStringLiteral(Name);
    if Assigned(AType) then begin
      VirtualCode.Instruction := viVar;
      VirtualCode.Modes[msDestination] := rmReference;
      VirtualCode.Destination := GetType(AType, AState.ModuleID);
    end else begin
      VirtualCode.Instruction := viAutoVar;
      VirtualCode.Destination := AInitialValue.Value;
      VirtualCode.Modes[msDestination] := AInitialValue.Mode;
      if AStmt.Kind = skForeach then
        VirtualCode.Metadata := 1;
    end;
    AState.AddVirtualCode(VirtualCode);

    if Assigned(AType) then begin
      Counter := GetVarConstID(Name, AState);
      VirtualCode.Reset;
      VirtualCode.Instruction := viMov;
      VirtualCode.Destination := Counter.Value;
      VirtualCode.Modes[msDestination] := Counter.Mode;
      VirtualCode.Source.First := AInitialValue.Value;
      VirtualCode.Modes[msFirstSource] := AInitialValue.Mode;
      AState.AddVirtualCode(VirtualCode);
    end;
  end;

  procedure EmitArrayElement(ACollection, AIndex: TTopazXEmitterExpressionResult;
    out AResult: TTopazXEmitterExpressionResult);
  begin
    VirtualCode.Reset;
    VirtualCode.Instruction := viCollectionGet;
    VirtualCode.Destination := GetAvailableRegistry(AStmt, AState);
    VirtualCode.Modes[msDestination] := rmRegister;
    VirtualCode.Source.First := ACollection.Value;
    VirtualCode.Modes[msFirstSource] := ACollection.Mode;
    VirtualCode.Source.Second := AIndex.Value;
    VirtualCode.Modes[msSecondSource] := AIndex.Mode;
    UpdateVirtualCodeBreakpoint(VirtualCode, AStmt);
    AState.AddVirtualCode(VirtualCode);
    AResult.Value := VirtualCode.Destination;
    AResult.Mode := rmRegister;
  end;

  procedure EmitIteratorNext(ACollection, AIndex: TTopazXEmitterExpressionResult;
    out AResult: TTopazXEmitterExpressionResult);
  begin
    VirtualCode.Reset;
    VirtualCode.Instruction := viIteratorNext;
    VirtualCode.Destination := GetAvailableRegistry(AStmt, AState);
    VirtualCode.Modes[msDestination] := rmRegister;
    VirtualCode.Source.First := ACollection.Value;
    VirtualCode.Modes[msFirstSource] := ACollection.Mode;
    VirtualCode.Source.Second := AIndex.Value;
    VirtualCode.Modes[msSecondSource] := AIndex.Mode;
    VirtualCode.Metadata := UInt16(LengthResult.Value);
    UpdateVirtualCodeBreakpoint(VirtualCode, AStmt);
    AState.AddVirtualCode(VirtualCode);
    AResult.Value := VirtualCode.Destination;
    AResult.Mode := rmRegister;
  end;

  procedure EmitIteratorExitJump(out AJumpPos: SizeInt);
  begin
    VirtualCode.Reset;
    VirtualCode.Instruction := viJumpF;
    AState.AddVirtualCode(VirtualCode);
    AJumpPos := High(AState.Code);
  end;

  procedure EmitCounterAssignment(AValue: TTopazXEmitterExpressionResult);
  begin
    Counter := GetVarConstID(ForStmt.Counter.Term, AState);
    VirtualCode.Reset;
    VirtualCode.Instruction := viMov;
    VirtualCode.Destination := Counter.Value;
    VirtualCode.Modes[msDestination] := Counter.Mode;
    VirtualCode.Source.First := AValue.Value;
    VirtualCode.Modes[msFirstSource] := AValue.Mode;
    UpdateVirtualCodeBreakpoint(VirtualCode, AStmt);
    AState.AddVirtualCode(VirtualCode);
  end;

  procedure EmitLoopPop;
  begin
    if not HasLoopFrame then
      exit;

    VirtualCode.Reset;
    VirtualCode.Instruction := viPopSF;
    AState.AddVirtualCode(VirtualCode);
    AState.Code[PushPos].Destination := Length(AState.Code) - PushPos;
    AState.PopStackFrame;
  end;

begin
  ForStmt := TTopazCustomForStatement(AStmt);
  HasLoopFrame := ForStmt.CustomCounter;
  PushPos := -1;

  Range := nil;
  if (AStmt.Kind = skForeach) and
    (TTopazForeachStatement(AStmt).Collection.Kind = ekTypeDeclRange) then
    Range := TTopazTypeDeclRangeExpression(TTopazForeachStatement(AStmt).Collection);

  if (AStmt.Kind = skForSimple) or Assigned(Range) then begin
    if HasLoopFrame then begin
      VirtualCode.Reset;
      VirtualCode.Instruction := viPushSF;
      VirtualCode.Modes[msDestination] := rmImmediate;
      VirtualCode.Source.First := 1;
      VirtualCode.Modes[msFirstSource] := rmImmediate;
      AState.AddVirtualCode(VirtualCode);
      PushPos := High(AState.Code);
      AState.PushStackFrame;
    end;

    AState.PushStoredAsArgument(False);
    if Assigned(Range) then begin
      InitValue := AnalyzeExpression(Range.FromValue, AState);
      FinalValue := AnalyzeExpression(Range.ToValue, AState);
      VirtualCode.Reset;
      VirtualCode.Instruction := viStore;
      VirtualCode.Destination := GetAvailableRegistry(AStmt, AState);
      VirtualCode.Modes[msDestination] := rmRegister;
      VirtualCode.Source.Immediate := PtrUInt(FVM.CreateObjectInteger(1));
      AState.AddVirtualCode(VirtualCode);
      StepValue.Value := VirtualCode.Destination;
      StepValue.Mode := rmRegister;
    end else begin
      InitValue := AnalyzeExpression(TTopazSimpleForStatement(AStmt).InitValue, AState);
      FinalValue := AnalyzeExpression(TTopazSimpleForStatement(AStmt).FinalValue, AState);
      StepValue := AnalyzeExpression(TTopazSimpleForStatement(AStmt).Step, AState);
    end;
    AState.PopStoredAsArgument;

    if ForStmt.CustomCounter then
      EmitCounterDeclaration(ForStmt.CounterType, InitValue)
    else
      EmitCounterAssignment(InitValue);
    Counter := GetVarConstID(ForStmt.Counter.Term, AState);

    EmitConstant(0, Collection);
    EmitBinary(viEq, StepValue.Value, StepValue.Mode,
      Collection.Value, Collection.Mode, LengthResult);
    EmitConditionJump(LengthResult.Value, LengthResult.Mode, viJumpT,
      ZeroJumpPos);

    LoopStart := Length(AState.Code);
    EmitBinary(viGt, StepValue.Value, StepValue.Mode,
      Collection.Value, Collection.Mode, LengthResult);
    EmitConditionJump(LengthResult.Value, LengthResult.Mode, viJumpF,
      PositiveJumpPos);

    EmitBinary(viLEq, Counter.Value, Counter.Mode,
      FinalValue.Value, FinalValue.Mode, LengthResult);
    EmitConditionJump(LengthResult.Value, LengthResult.Mode, viJumpF,
      PositiveExitPos);

    VirtualCode.Reset;
    VirtualCode.Instruction := viJump;
    AState.AddVirtualCode(VirtualCode);
    BodyPos := High(AState.Code);

    AState.Code[PositiveJumpPos].Source.Immediate :=
      Length(AState.Code) - AState.JumpOffset;
    EmitBinary(viGEq, Counter.Value, Counter.Mode,
      FinalValue.Value, FinalValue.Mode, LengthResult);
    EmitConditionJump(LengthResult.Value, LengthResult.Mode, viJumpF,
      NegativeExitPos);

    AState.Code[BodyPos].Source.Immediate := Length(AState.Code) - AState.JumpOffset;
    AState.BeginLoop;
    AnalyzeStatement(ForStmt.Body, AState);
    ContinuePos := Length(AState.Code);
    EmitBinary(viAdd, Counter.Value, Counter.Mode,
      StepValue.Value, StepValue.Mode, InitValue);
    VirtualCode.Reset;
    VirtualCode.Instruction := viMov;
    VirtualCode.Destination := Counter.Value;
    VirtualCode.Modes[msDestination] := Counter.Mode;
    VirtualCode.Source.First := InitValue.Value;
    VirtualCode.Modes[msFirstSource] := InitValue.Mode;
    AState.AddVirtualCode(VirtualCode);

    VirtualCode.Reset;
    VirtualCode.Instruction := viJump;
    VirtualCode.Source.Immediate := LoopStart - AState.JumpOffset;
    AState.AddVirtualCode(VirtualCode);

    ExitPos := Length(AState.Code) - AState.JumpOffset;
    AState.Code[ZeroJumpPos].Source.Immediate := ExitPos;
    AState.Code[PositiveExitPos].Source.Immediate := ExitPos;
    AState.Code[NegativeExitPos].Source.Immediate := ExitPos;
    AState.EndLoop(Length(AState.Code), ContinuePos);
    EmitLoopPop;
    exit;
  end;

  if HasLoopFrame then begin
    VirtualCode.Reset;
    VirtualCode.Instruction := viPushSF;
    VirtualCode.Modes[msDestination] := rmImmediate;
    VirtualCode.Source.First := 1;
    VirtualCode.Modes[msFirstSource] := rmImmediate;
    AState.AddVirtualCode(VirtualCode);
    PushPos := High(AState.Code);
    AState.PushStackFrame;
  end;

  AState.PushStoredAsArgument(False);
  Collection := AnalyzeExpression(TTopazForeachStatement(AStmt).Collection, AState);
  AState.PopStoredAsArgument;

  VirtualCode.Reset;
  VirtualCode.Instruction := viIteratorLength;
  VirtualCode.Destination := GetAvailableRegistry(AStmt, AState);
  VirtualCode.Modes[msDestination] := rmRegister;
  VirtualCode.Source.First := Collection.Value;
  VirtualCode.Modes[msFirstSource] := Collection.Mode;
  AState.AddVirtualCode(VirtualCode);
  LengthResult.Value := VirtualCode.Destination;
  LengthResult.Mode := rmRegister;

  EmitConstant(0, InitValue);
  EmitConstant(1, StepValue);
  LoopStart := Length(AState.Code);
  EmitIteratorNext(Collection, InitValue, FinalValue);
  EmitIteratorExitJump(InitialExitPos);

  if ForStmt.CustomCounter then begin
    EmitCounterDeclaration(ForStmt.CounterType, FinalValue);
    BodyPos := Length(AState.Code);
    AState.BeginLoop;
    AnalyzeStatement(ForStmt.Body, AState);
    ContinuePos := Length(AState.Code);

    EmitBinary(viAdd, InitValue.Value, InitValue.Mode,
      StepValue.Value, StepValue.Mode, FinalValue);
    VirtualCode.Reset;
    VirtualCode.Instruction := viMov;
    VirtualCode.Destination := InitValue.Value;
    VirtualCode.Modes[msDestination] := InitValue.Mode;
    VirtualCode.Source.First := FinalValue.Value;
    VirtualCode.Modes[msFirstSource] := FinalValue.Mode;
    AState.AddVirtualCode(VirtualCode);

    LoopStart := Length(AState.Code);
    EmitIteratorNext(Collection, InitValue, FinalValue);
    EmitIteratorExitJump(NextExitPos);
    EmitCounterAssignment(FinalValue);

    VirtualCode.Reset;
    VirtualCode.Instruction := viJump;
    VirtualCode.Source.Immediate := BodyPos - AState.JumpOffset;
    AState.AddVirtualCode(VirtualCode);

    ExitPos := Length(AState.Code) - AState.JumpOffset;
    AState.Code[InitialExitPos].Source.Immediate := ExitPos;
    AState.Code[NextExitPos].Source.Immediate := ExitPos;
    AState.EndLoop(Length(AState.Code), ContinuePos);
  end else begin
    EmitCounterAssignment(FinalValue);
    AState.BeginLoop;
    AnalyzeStatement(ForStmt.Body, AState);
    ContinuePos := Length(AState.Code);

    EmitBinary(viAdd, InitValue.Value, InitValue.Mode,
      StepValue.Value, StepValue.Mode, FinalValue);
    VirtualCode.Reset;
    VirtualCode.Instruction := viMov;
    VirtualCode.Destination := InitValue.Value;
    VirtualCode.Modes[msDestination] := InitValue.Mode;
    VirtualCode.Source.First := FinalValue.Value;
    VirtualCode.Modes[msFirstSource] := FinalValue.Mode;
    AState.AddVirtualCode(VirtualCode);

    VirtualCode.Reset;
    VirtualCode.Instruction := viJump;
    VirtualCode.Source.Immediate := LoopStart - AState.JumpOffset;
    AState.AddVirtualCode(VirtualCode);

    ExitPos := Length(AState.Code) - AState.JumpOffset;
    AState.Code[InitialExitPos].Source.Immediate := ExitPos;
    AState.EndLoop(Length(AState.Code), ContinuePos);
  end;

  EmitLoopPop;
end;

procedure TTopazXEmitter.AnalyzeVarConstDeclStatement(const AStmt:
  TTopazStatement; var AState: TTopazXEmitterState);
var
  VirtualCode: TTopazXVirtualCode;
  VRes: TTopazXEmitterExpressionResult;
  Name: TTopazSourceString;
  NameHash: UInt32;
  Local: TTopazXEmitterStateLocal;
  Value: TTopazExpression;
  Text: TTopazXLiteralExpression;
  Obj: Pointer;
begin
  AnalyzeDocPos(TTopazVarConstDeclStatement(AStmt).Name.StartPos, AState);

  Name := TTopazVarConstDeclStatement(AStmt).Name.Term;
  FNames.AddName(Name);
  Name := TopazUpperCase(Name);
  NameHash := FNames.AddName(Name);

  if Assigned(AState.LocalsStack[High(AState.LocalsStack)].FindLocal(NameHash)) or Assigned(FVM.GetType(AState.ModuleID, NameHash)) then
    raise ETopazSyntaxError.Create(AStmt.StartPos, AStmt.EndPos, secDuplicateIdentifier, [TTopazVarConstDeclStatement(AStmt).Name.Term]);

  Local := Default(TTopazXEmitterStateLocal);
  Local.HashName := NameHash;
  Local.Depth := High(AState.LocalsStack);
  AState.LocalsStack[High(AState.LocalsStack)].AddLocal(Local);

  if Assigned(TTopazVarConstDeclStatement(AStmt).Expression) then begin
    Value := TTopazVarConstDeclStatement(AStmt).Expression;
    Text := nil;
    if not TTopazVarConstDeclStatement(AStmt).IsConst and not Assigned(TTopazVarConstDeclStatement(AStmt).Typ) and
      (Value.Kind = ekLiteral) then begin
      Obj := FVM.GetLiteralEx(Value);
      if Assigned(Obj) then
        case TTopazObjectKind(FVM.GetObjectKind(Obj)) of
          okChar:
            Text := TTopazXLiteralExpression.Create(TTopazXLiteralExpression(Value).Identifier,
              FVM.CreateObjectUnicode(UnicodeString(AnsiString(PAnsiChar(FVM.GetObjectDataPtr(Obj))^))));
          okWideChar:
            Text := TTopazXLiteralExpression.Create(TTopazXLiteralExpression(Value).Identifier,
              FVM.CreateObjectUnicode(UnicodeString(PWideChar(FVM.GetObjectDataPtr(Obj))^)));
        else
        end;
    end;
    if Assigned(Text) then
      Value := Text;
    AState.PushStoredAsArgument(False);
    try
      VRes := AnalyzeExpression(Value, AState);
    finally
      Text.Free;
    end;
    AState.PopStoredAsArgument;
  end;

  VirtualCode.Reset;
  VirtualCode.Source.Immediate := GetStringLiteral(Name);

  if Assigned(TTopazVarConstDeclStatement(AStmt).Typ) then begin
    if TTopazVarConstDeclStatement(AStmt).IsConst then
      VirtualCode.Instruction := viConst
    else
      VirtualCode.Instruction := viVar;

    VirtualCode.Modes[msDestination] := rmReference;
    VirtualCode.Destination := GetType(TTopazVarConstDeclStatement(AStmt).Typ, AState.ModuleID);
  end else begin
    if TTopazVarConstDeclStatement(AStmt).IsConst then
      VirtualCode.Instruction := viAutoConst
    else
      VirtualCode.Instruction := viAutoVar;

    VirtualCode.Destination := VRes.Value;
    VirtualCode.Modes[msDestination] := VRes.Mode;
  end;

  UpdateVirtualCodeBreakpoint(VirtualCode, AStmt);
  AState.AddVirtualCode(VirtualCode);

  //AnalyzeDirectives(AStmt, NameHash);
  //AnalyzeAttributes(AStmt, NameHash, r);
  AnalyzeDocComment(AStmt.Doc, NameHash, AState);

  if not Assigned(TTopazVarConstDeclStatement(AStmt).Expression) or
    not Assigned(TTopazVarConstDeclStatement(AStmt).Typ) then exit;

  AnalyzeDocPos(TTopazVarConstDeclStatement(AStmt).Expression.StartPos, AState);

  VirtualCode.Reset;
  VirtualCode.Instruction := viMov;
  with GetVarConstID(Name, AState) do begin
    VirtualCode.Destination := Value;
    VirtualCode.Modes[msDestination] := Mode;
  end;

  VirtualCode.Source.First := VRes.Value;
  VirtualCode.Modes[msFirstSource] := VRes.Mode;

  AState.AddVirtualCode(VirtualCode);
end;

procedure TTopazXEmitter.AnalyzeFuncDeclStatement(const AStmt: TTopazStatement;
  var AState: TTopazXEmitterState);
var
  S: TTopazFuncDeclStatement absolute AStmt;
  i, SizePos, FuncDeclPos, PrevOffset: SizeInt;
  FuncProto: TTopazFunctionPrototype;
  AttrMode: Byte;
  HintKind: TTopazHintDirectiveKind;
  HintKinds: TTopazHintDirectiveKinds = [];
  ProtoFlag: TTopazFunctionPrototypeFlag;
  Txt: TTopazSourceString;
  VirtualCode: TTopazXVirtualCode;
  ExCodes: array of TTopazXVirtualCode = nil;
  FuncRegs: TTopazXEmitterRegisters = nil;
  FuncUsedRegs: TTopazXEmitterUsedRegisters = nil;
  FuncLocals: TTopazXEmitterLocalsStackSnapshot = nil;
  FuncLocal, InbuiltLocal: TTopazXEmitterStateLocal;
  InternalCode: UnicodeString;
  KernelUsesGlobalThreadIndex: Boolean;
  ExtInfo: record
    LibName, FuncName: UnicodeString;
    Delayed: Boolean;
    CC: Byte;
  end;

  function ExtractObject(AExpr: TTopazExpression): Pointer; inline;
  var
    Value: TTopazExpression;
  begin
    Value := AExpr;
    if AExpr.Kind = ekAssignment then
      Value := TTopazAssignmentExpression(AExpr).Value;
    if Value.Kind <> ekLiteral then
      raise ETopazSyntaxError.Create(Value.StartPos, Value.EndPos, secIllegalExpression, []);
    Result := FVM.GetLiteralEx(Value);
  end;

  function ExtractObjectData(AObject: Pointer): Pointer; inline;
  begin
    Result := FVM.GetObjectDataPtr(AObject);
  end;

  procedure AnalyzeHint; inline;
  var
    Msg: TTopazSourceString = '';
    Obj: Pointer;
  begin
    if HintKind in HintKinds then
      raise ETopazSyntaxError.Create(S.Attributes[i].Name.StartPos, S.Attributes[i].Name.EndPos, secDirectiveExists, [TTopazSourceString(HintKind)]);
    Include(HintKinds, HintKind);

    if Assigned(S.Attributes[i].Params) then begin
      if (S.Attributes[i].Params.Kind <> ekPack)
        or (TTopazPackExpression(S.Attributes[i].Params).Elements.Count <> 1) then
          raise ETopazSyntaxError.Create(S.Attributes[i].Params.StartPos, S.Attributes[i].Params.EndPos, secIllegalExpression, []);

      Obj := ExtractObject(TTopazPackExpression(S.Attributes[i].Params).Elements[0]);
      if not Assigned(Obj) or (TTopazObjectKind(FVM.GetObjectKind(Obj)) <> okUnicodeString) then
        raise ETopazSyntaxError.Create(S.Attributes[i].Params.StartPos,
          S.Attributes[i].Params.EndPos, secIllegalExpression, []);
      Msg := TTopazSourceString(ExtractObjectData(Obj));
    end;

    VirtualCode.Reset;
    VirtualCode.Instruction := viFuncHint;
    VirtualCode.Modes[msDestination] := rmImmediate;
    VirtualCode.Destination := UInt32(HintKind);
    VirtualCode.Source.Immediate := GetStringLiteral(Msg);
    Insert(VirtualCode, ExCodes, 0);
  end;

  procedure AnalyzeFlag(AFlag: TTopazFunctionPrototypeFlag; AName: TTopazSourceString); inline;
  begin
    if Assigned(S.Attributes[i].Params) then
      raise ETopazSyntaxError.Create(S.Attributes[i].Params.StartPos, S.Attributes[i].Params.EndPos, secIllegalExpression, []);

    if AFlag in FuncProto.Flags then
      raise ETopazSyntaxError.Create(S.Attributes[i].Name.StartPos, S.Attributes[i].Name.EndPos, secDirectiveExists, [AName])
    else
      FuncProto.Flags += [AFlag];
  end;

  procedure AnalyzeKernelAttribute;
  var
    Params, Dimensions: TTopazPackExpression;
    List: TTopazListExpression;
    Element: TTopazExpression;
    Obj: TTopazXObject;
    ObjType: TTopazXType;
    Dimension: QWord;
    SignedDimension: Int64;
    Values: array[0..2] of Byte;
    J: SizeInt;
    ThreadGroupSize: QWord;
  begin
    if fpfKernel in FuncProto.Flags then
      raise ETopazSyntaxError.Create(S.Attributes[i].Name.StartPos,
        S.Attributes[i].Name.EndPos, secDirectiveExists, ['Kernel']);

    Values[0] := 1;
    Values[1] := 1;
    Values[2] := 1;
    if Assigned(S.Attributes[i].Params) then begin
      if (S.Attributes[i].Params.Kind <> ekPack) or
         (TTopazPackExpression(S.Attributes[i].Params).Elements.Count <> 1) then
        raise ETopazSyntaxError.Create(S.Attributes[i].Params.StartPos,
          S.Attributes[i].Params.EndPos, secIllegalExpression, []);
      Params := TTopazPackExpression(S.Attributes[i].Params);
      if Params.Elements[0].Kind <> ekList then
        raise ETopazSyntaxError.Create(Params.Elements[0].StartPos,
          Params.Elements[0].EndPos, secIllegalExpression, []);
      List := TTopazListExpression(Params.Elements[0]);
      if (List.Elements.Kind <> ekPack) or
         (TTopazPackExpression(List.Elements).Elements.Count <> 3) then
        raise ETopazSyntaxError.Create(List.StartPos, List.EndPos,
          secIllegalExpression, []);
      Dimensions := TTopazPackExpression(List.Elements);
      for J := 0 to 2 do begin
        Element := Dimensions.Elements[J];
        if Element.Kind <> ekLiteral then
          raise ETopazSyntaxError.Create(Element.StartPos, Element.EndPos,
            secIllegalExpression, []);
        Obj := TTopazXObject(FVM.GetLiteralEx(Element));
        if not Assigned(Obj) then
          raise ETopazSyntaxError.Create(Element.StartPos, Element.EndPos,
            secIllegalExpression, []);
        ObjType := Obj.Typ.WithoutAlias;
        case ObjType.CurrentKind of
          okByte, okWord, okLongWord, okQWord:
            Dimension := TTopazXTypeNatural(ObjType).AsLongNatural(Obj);
          okShortInt, okSmallInt, okLongInt, okInt64:
            begin
              SignedDimension := TTopazXTypeInteger(ObjType).AsLongInteger(Obj);
              if SignedDimension <= 0 then
                raise ETopazSyntaxError.Create(Element.StartPos,
                  Element.EndPos, secCustom,
                  [TopazMessage(tmKernelDimensionsMustBePositiveIntegers)]);
              Dimension := QWord(SignedDimension);
            end;
          else
            raise ETopazSyntaxError.Create(Element.StartPos, Element.EndPos,
              secCustom, [TopazMessage(tmKernelDimensionsMustBeIntegerLiterals)]);
        end;
        if (Dimension = 0) or (Dimension > High(Byte)) then
          raise ETopazSyntaxError.Create(Element.StartPos, Element.EndPos,
            secCustom,
            [TopazMessage(tmKernelDimensionsMustBeBetween1And)]);
        Values[J] := Byte(Dimension);
      end;
    end;

    ThreadGroupSize := QWord(Values[0]) * Values[1] * Values[2];
    if (Values[2] > 64) or (ThreadGroupSize > 1024) then
      raise ETopazSyntaxError.Create(S.Attributes[i].Name.StartPos,
        S.Attributes[i].Name.EndPos, secCustom,
        [TopazMessage(tmKernelThreadgroupDimensionsExceedTheSupportedLimits)]);
    FuncProto.Flags += [fpfKernel];
    FuncProto.KernelThreadsX := Values[0];
    FuncProto.KernelThreadsY := Values[1];
    FuncProto.KernelThreadsZ := Values[2];
  end;

  procedure AddInternalCodeMetadata(const ACode: UnicodeString);
  begin
    VirtualCode.Reset;
    VirtualCode.Instruction := viFuncCode;
    VirtualCode.Source.Immediate := GetStringLiteral(ACode);
    SetLength(ExCodes, Length(ExCodes) + 1);
    ExCodes[High(ExCodes)] := VirtualCode;
  end;

  procedure AnalyzeExternal(AAttr: TTopazAttributeExpression);

    function ExtractObjectString(AElement: TTopazExpression): UnicodeString;
    var
      Obj, ObjData: Pointer;
    begin
      Result := '';
      Obj := ExtractObject(AElement);
      ObjData := ExtractObjectData(Obj);

      if not Assigned(ObjData) then
        exit;

      case TTopazObjectKind(FVM.GetObjectKind(Obj)) of
        okUnicodeString:
          Result := Copy(UnicodeString(ObjData), 1);
        okWideString:
          Result := Copy(WideString(ObjData), 1);
        okAnsiString:
          Result := TopazUTF8Decode(Copy(AnsiString(ObjData), 1));
        okRawByteString:
          Result := TopazUTF8Decode(Copy(RawByteString(ObjData), 1));
        okChar:
          Result := WideChar(Char(ObjData^));
        okWideChar:
          Result := WideChar(ObjData^);
        else raise ETopazSyntaxError.Create(AElement.StartPos, AElement.EndPos, secIllegalExpression, []);
      end;
    end;

    function ExtractObjectBoolean(AElement: TTopazExpression): Boolean;
    var
      Obj, ObjData: Pointer;
    begin
      Result := False;
      Obj := ExtractObject(AElement);
      ObjData := ExtractObjectData(Obj);

      if not Assigned(ObjData) then
        exit;

      case TTopazObjectKind(FVM.GetObjectKind(Obj)) of
        okBoolean:
          Result := Boolean(ObjData^);
        else raise ETopazSyntaxError.Create(AElement.StartPos, AElement.EndPos, secIllegalExpression, []);
      end;
    end;

    procedure ProcessLibName(AElement: TTopazExpression); inline;
    begin
      ExtInfo.LibName := ExtractObjectString(AElement);
    end;

    procedure ProcessFuncName(AElement: TTopazExpression); inline;
    begin
      ExtInfo.FuncName := ExtractObjectString(AElement);
    end;

    procedure ProcessDelayed(AElement: TTopazExpression); inline;
    begin
      ExtInfo.Delayed := ExtractObjectBoolean(AElement);
    end;

    procedure ProcessCC(AElement: TTopazExpression); inline;
    begin
      case TopazUpperCase(ExtractObjectString(AElement)) of
        'REGISTER':
          ExtInfo.CC := 0;
        'PASCAL':
          ExtInfo.CC := 1;
        'CDECL':
          ExtInfo.CC := 2;
        'STDCALL':
          ExtInfo.CC := 3;
        'SAFECALL':
          ExtInfo.CC := 4;
        else raise ETopazSyntaxError.Create(AElement.StartPos, AElement.EndPos, secIllegalExpression, []);
      end;
    end;

  var
    j: SizeInt;
    AttrExpr: TTopazExpression;
  begin
    if fpfExternal in FuncProto.Flags then
      raise ETopazSyntaxError.Create(AAttr.Name.StartPos, AAttr.Name.EndPos, secDirectiveExists, ['External']);

    FuncProto.Flags += [fpfExternal];

    if not Assigned(AAttr.Params) or (TTopazPackExpression(AAttr.Params).Elements.Count > 4) then
      raise ETopazSyntaxError.Create(AAttr.Name.StartPos, AAttr.Name.EndPos, secIllegalExpression, []);

    if TTopazPackExpression(AAttr.Params).Elements.Count = 1 then begin
      AttrExpr := TTopazPackExpression(AAttr.Params).Elements[0];

      if AttrExpr.Kind = ekAssignment then begin
        if TopazUpperCase(TTopazAssignmentExpression(AttrExpr).Identifier.Term) <> 'LIBRARY' then
          raise ETopazSyntaxError.Create(
            TTopazAssignmentExpression(AttrExpr).Identifier.StartPos,
            TTopazAssignmentExpression(AttrExpr).Identifier.EndPos,
            secInvalidAssignment, []
          );

        ProcessLibName(TTopazAssignmentExpression(AttrExpr).Value);
      end else ProcessLibName(AttrExpr);
    end else begin
      for j := 0 to TTopazPackExpression(AAttr.Params).Elements.Count-1 do begin
        AttrExpr := TTopazPackExpression(AAttr.Params).Elements[j];

        if (j = 0) and (AttrExpr.Kind <> ekAssignment) then begin
          ProcessLibName(AttrExpr);
          continue;
        end;

        if AttrExpr.Kind <> ekAssignment then
          raise ETopazSyntaxError.Create(AttrExpr.StartPos, AttrExpr.EndPos,
            secInvalidAssignment, []);

        case TopazUpperCase(TTopazAssignmentExpression(AttrExpr).Identifier.Term) of
          'LIBRARY': begin
            if ExtInfo.LibName <> '' then
              raise ETopazSyntaxError.Create(AttrExpr.StartPos, AttrExpr.EndPos,
                secDuplicateIdentifier, ['LIBRARY']);
            ProcessLibName(TTopazAssignmentExpression(AttrExpr).Value);
          end;
          'NAME':
            ProcessFuncName(TTopazAssignmentExpression(AttrExpr).Value);
          'DELAYED':
            ProcessDelayed(TTopazAssignmentExpression(AttrExpr).Value);
          'CALLINGCONVENTION':
            ProcessCC(TTopazAssignmentExpression(AttrExpr).Value);
          else raise ETopazSyntaxError.Create(AttrExpr.StartPos, AttrExpr.EndPos, secInvalidAssignment, []);
        end;
      end;
    end;

    if ExtInfo.LibName = '' then
      raise ETopazSyntaxError.Create(AAttr.Name.StartPos, AAttr.Name.EndPos, secIllegalExpression, []);

    if ExtInfo.FuncName = '' then
      ExtInfo.FuncName := S.Name.Term;
  end;

  procedure AnalyzeFunctionBody;
  var
    BodyIndex, PrevLoopBase: SizeInt;
  begin
    VirtualCode.Reset;
    VirtualCode.Instruction := viFuncImpl;
    AState.AddVirtualCode(VirtualCode);
    SizePos := High(AState.Code);
    PrevOffset := AState.JumpOffset;
    AState.JumpOffset := Length(AState.Code);

    if Assigned(S.Body) then begin
      FuncRegs := Copy(AState.Registers);
      FuncUsedRegs := Copy(AState.UsedRegisters);
      FuncLocals := Copy(AState.LocalsStack);
      InbuiltLocal := Default(TTopazXEmitterStateLocal);
      AState.ClearUsedRegisters;
      if AState.FuncDepth < 1 then
        AState.LocalsStack := nil;
      AState.PushStackFrame;

      if Assigned(FuncProto.ReturnXType) and
        not (fpfGenerator in FuncProto.Flags) then begin
        InbuiltLocal.HashName := TopazBasicHashResult;
        AState.LocalsStack[High(AState.LocalsStack)].AddLocal(InbuiltLocal);
      end;

      if fpfMethod in FuncProto.Flags then begin
        InbuiltLocal.HashName := TopazBasicHashSelf;
        AState.LocalsStack[High(AState.LocalsStack)].AddLocal(InbuiltLocal);
      end;

      if fpfVariadic in FuncProto.Flags then begin
        InbuiltLocal.HashName := TopazBasicHashVarArgsIDENTIFIER;
        AState.LocalsStack[High(AState.LocalsStack)].AddLocal(InbuiltLocal);
      end;

      if fpfMappedArgs in FuncProto.Flags then begin
        InbuiltLocal.HashName := TopazBasicHashMapArgsIDENTIFIER;
        AState.LocalsStack[High(AState.LocalsStack)].AddLocal(InbuiltLocal);
      end;

      for BodyIndex := 0 to S.Prototype.Params.Count-1 do begin
        InbuiltLocal.HashName := Hash(TopazUpperCase(S.Prototype.Params[BodyIndex].Name.Term));
        AState.LocalsStack[High(AState.LocalsStack)].AddLocal(InbuiltLocal);
      end;

      PrevLoopBase := AState.LoopBase;
      AState.LoopBase := Length(AState.LoopFrames);
      InterlockedIncrement64(AState.FuncDepth);
      SetLength(AState.ReturnsValue, Length(AState.ReturnsValue) + 1);
      AState.ReturnsValue[High(AState.ReturnsValue)] := Assigned(FuncProto.ReturnXType) and
        not (fpfGenerator in FuncProto.Flags);
      if S.Body.Kind <> skBlock then
        AnalyzeStatement(S.Body, AState)
      else for BodyIndex := 0 to TTopazBlockStatement(S.Body).Statements.Count-1 do
        AnalyzeStatement(TTopazBlockStatement(S.Body).Statements[BodyIndex], AState);
      SetLength(AState.ReturnsValue, Length(AState.ReturnsValue) - 1);
      InterlockedDecrement64(AState.FuncDepth);
      AState.LoopBase := PrevLoopBase;

      AState.Registers := FuncRegs;
      AState.UsedRegisters := FuncUsedRegs;
      AState.LocalsStack := FuncLocals;
    end;

    if not (AState.Code[High(AState.Code)].Instruction in [viStop, viExit, viReturn]) then begin
      VirtualCode.Reset;

      if Assigned(FuncProto.ReturnXType) and
        not (fpfGenerator in FuncProto.Flags) then
        VirtualCode.Instruction := viReturn
      else
        VirtualCode.Instruction := viExit;

      AState.AddVirtualCode(VirtualCode);
    end;

    AState.JumpOffset := PrevOffset;
    AState.Code[SizePos].Source.Immediate := High(AState.Code) - SizePos;
  end;

  function IsNumericType(AType: TTopazExpression): Boolean;
  var
    Name: UnicodeString;
  begin
    if not Assigned(AType) or (AType.Kind <> ekTypeDecl) then
      exit(False);
    Name := TopazUpperCase(TTopazTypeDeclExpression(AType).Identifier.Term);
    Result := (Name = 'INTEGER') or (Name = 'LONGINTEGER') or (Name = 'DOUBLE') or (Name = 'SINGLE');
  end;

  function HasNumericRegisters(AStmt: TTopazStatement; var AFound: Boolean): Boolean;
  var
    I: SizeInt;
    Decl: TTopazVarConstDeclStatement;
  begin
    Result := True;
    if not Assigned(AStmt) then
      exit;
    case AStmt.Kind of
      skBlock, skPack:
        for I := 0 to TTopazBlockStatement(AStmt).Statements.Count - 1 do
          if not HasNumericRegisters(TTopazBlockStatement(AStmt).Statements[I], AFound) then
            exit(False);
      skVarConstDecl: begin
        Decl := TTopazVarConstDeclStatement(AStmt);
        if Copy(TopazUpperCase(Decl.Name.Term), 1, 3) = '__A' then begin
          AFound := True;
          Result := IsNumericType(Decl.Typ);
        end;
      end;
    end;
  end;

  function IsNumericAssembly(S: TTopazFuncDeclStatement): Boolean;
  var
    I: SizeInt;
    Found: Boolean;
  begin
    Result := False;
    if (FuncProto.Flags <> []) or not IsNumericType(S.Prototype.ReturnType) then
      exit;
    for I := 0 to S.Prototype.Params.Count - 1 do
      if not IsNumericType(S.Prototype.Params[I].ParamXType) or
         not (S.Prototype.Params[I].ParamRefType in [prfDefault, prfConst]) then
        exit;
    Found := False;
    Result := HasNumericRegisters(S.Body, Found) and Found;
  end;

  function AsmNativeCode(S: TTopazFuncDeclStatement): TTopazJITCode;
  var
    Fallback: TTopazJITCode = nil;
    FallbackPtr: Pointer = nil;
    Listing: UnicodeString;
    I: SizeInt;
    HasArray: Boolean;
  begin
    Result := Copy(TTopazJITCode(S.NativeCode));
    HasArray := False;
    for I := 0 to S.Prototype.Params.Count - 1 do
      if S.Prototype.Params[I].ParamXType is TTopazTypeDeclArrayExpression then
        HasArray := True;
    if not HasArray or not IsAutoCompilable(FVM, S, False) then
      exit;
    try
      EmitMachineCode(FVM, Self, AState.ModuleID, S, Fallback, Listing);
    except
      on E: Exception do exit;
    end;
    if (Length(Fallback) < 1) or not ExecutableMemoryManager.Add(Fallback, FallbackPtr) then
      exit;
    RegisterTopazNativeCode(FVM, FallbackPtr);
    Move(FallbackPtr, Result[Length(Result) - SizeOf(FallbackPtr)], SizeOf(FallbackPtr));
  end;

  procedure AnalyzeAuto(S: TTopazFuncDeclStatement);
  var
    Code: TTopazJITCode = nil;
    Ptr: Pointer = nil;
    Listing: UnicodeString;
  begin
    {$if defined(CPUX86_64) or defined(CPUAARCH64)}
    if (FVM.OptimizationLevel < tlO1) or ((FuncProto.Flags <> [fpfGenerator]) and
       (FuncProto.Flags - [fpfAsync] <> [])) or
       (GetEnvironmentVariable('TOPAZ_NO_AUTOJIT') <> '') then
      exit;

    try
      if (Length(S.NativeCode) > 0) and (FuncProto.Flags = []) then
        Code := AsmNativeCode(S)
      else begin
        if not IsAutoCompilable(FVM, S, fpfAsync in FuncProto.Flags) and
           not IsNumericAssembly(S) then
          exit;
        EmitMachineCode(FVM, Self, AState.ModuleID, S, Code, Listing);
      end;
    except
      on E: Exception do exit;
    end;

    if (Length(Code) < 1) or not ExecutableMemoryManager.Add(Code, Ptr) then
      exit;
    RegisterTopazNativeCode(FVM, Ptr);

    VirtualCode.Reset;
    VirtualCode.Instruction := viFuncAddr;
    VirtualCode.Modes[msFirstSource] := rmImmediate;
    VirtualCode.Modes[msSecondSource] := rmImmediate;
    VirtualCode.Modes[msDestination] := rmImmediate;
    VirtualCode.Source.Immediate := PtrUInt(Ptr);
    VirtualCode.Destination := 1;
    SetLength(ExCodes, Length(ExCodes) + 1);
    ExCodes[High(ExCodes)] := VirtualCode;
    VirtualCode.Reset;
    if (Length(S.NativeCode) > 0) and (FuncProto.Flags = []) then
      AddInternalCodeMetadata('; Topaz assembly: ' +
        TopazUpperCase(S.Name.Term) + LineEnding + S.AsmListing);
    {$endif}
  end;

  procedure AnalyzeKernelCPU(S: TTopazFuncDeclStatement; AKeepListing: Boolean);
  var
    Code: TTopazJITCode = nil;
    Ptr: Pointer = nil;
    Listing: UnicodeString;
  begin
    if not IsNativeTopazSupported then
      exit;

    FKernelNative := not AKeepListing;
    try
      try
        EmitMachineCode(FVM, Self, AState.ModuleID, S, Code, Listing);
      finally
        FKernelNative := False;
      end;
    except
      on E: ETopazSyntaxError do exit;
      on E: EArgumentException do exit;
      on E: ERangeError do exit;
      on E: EConvertError do exit;
      on E: EDivByZero do exit;
      on E: EInvalidOperation do exit;
    end;

    if (Length(Code) < 1) or not ExecutableMemoryManager.Add(Code, Ptr) then
      exit;
    RegisterTopazNativeCode(FVM, Ptr);

    VirtualCode.Reset;
    VirtualCode.Instruction := viFuncAddr;
    VirtualCode.Modes[msFirstSource] := rmImmediate;
    VirtualCode.Modes[msSecondSource] := rmImmediate;
    VirtualCode.Modes[msDestination] := rmImmediate;
    VirtualCode.Source.Immediate := PtrUInt(Ptr);
    VirtualCode.Destination := 0;
    SetLength(ExCodes, Length(ExCodes) + 1);
    ExCodes[High(ExCodes)] := VirtualCode;
    VirtualCode.Reset;
    if AKeepListing then
      AddInternalCodeMetadata(Listing);
  end;

  function AnalyzeNative(S: TTopazFuncDeclStatement): Boolean;
  var
    Code: TTopazJITCode = nil;
    Ptr: Pointer = nil;
    FuncName: TTopazSourceString;
    Listing: UnicodeString;
    ParamIndex: SizeInt;
  begin
    Result := False;
    if not IsNativeTopazSupported or (fpfMethod in FuncProto.Flags) then
      exit;

    for ParamIndex := 0 to High(FuncProto.Params.Properties) do
      if TTopazObjectKind(FVM.GetTypeKind(
        FuncProto.Params.Properties[ParamIndex].XType)) = okArray then begin
        AnalyzeKernelCPU(S, True);
        exit;
      end;

    try
      EmitMachineCode(FVM, Self, AState.ModuleID, S, Code, Listing);
    except
      on E: ETopazSyntaxError do exit;
      on E: EArgumentException do exit;
      on E: ERangeError do exit;
      on E: EConvertError do exit;
      on E: EDivByZero do exit;
      on E: EInvalidOperation do exit;
    end;

    if (Length(S.NativeCode) > 0) and (FuncProto.Flags = [fpfNative]) then begin
      Code := TTopazJITCode(S.NativeCode);
      Listing := '; Topaz assembly: ' + TopazUpperCase(S.Name.Term) +
        LineEnding + S.AsmListing;
    end;

    if Length(Code) < 1 then
      exit;
    if not ExecutableMemoryManager.Add(Code, Ptr) then
      raise ETopazRuntimeError.Create(recVirtualMemory, [], S.EndPos);
    RegisterTopazNativeCode(FVM, Ptr);

    FuncName := TopazUpperCase(S.Name.Term);

    VirtualCode.Reset;
    VirtualCode.Instruction := viFuncAddr;
    VirtualCode.Modes[msFirstSource] := rmImmediate;
    VirtualCode.Modes[msSecondSource] := rmImmediate;
    VirtualCode.Modes[msDestination] := rmImmediate;
    VirtualCode.Source.Immediate := PtrUInt(Ptr);
    VirtualCode.Destination := Hash(FuncName);
    AState.AddVirtualCode(VirtualCode);

    FNames[VirtualCode.Destination] := FuncName;
    AddInternalCodeMetadata(Listing);
    Result := True;
  end;

  procedure AnalyzeCustomAttribute;
  var
    AttributeType: TTopazXTypeAttribute;
    AttributeObject: TTopazXObject;
    J: SizeInt;
    Target: TTopazElementAttributeTarget;
    Existing: TTopazXObject;
  begin
    if fpfMethod in FuncProto.Flags then Target := eatMethod
    else Target := eatFunction;
    AttributeObject := TTopazXObject(CreateCustomAttribute(
      S.Attributes[i], AState.ModuleID, Target));
    try
      AttributeType := TTopazXTypeAttribute(AttributeObject.Typ);
      if not AttributeType.Repeatable then
        for J := Low(ExCodes) to High(ExCodes) do
          if ExCodes[J].Instruction = viFuncAttr then begin
            Existing := TTopazXObject(PtrUInt(ExCodes[J].Source.Immediate));
            if Existing.Typ = AttributeType then
              raise ETopazSyntaxError.Create(S.Attributes[i].Name.StartPos,
                S.Attributes[i].Name.EndPos, secDuplicateIdentifier, [AttributeType.Name]);
          end;
      SetLength(FAttributeTemplates, Length(FAttributeTemplates) + 1);
      FAttributeTemplates[High(FAttributeTemplates)] := AttributeObject;
      VirtualCode.Reset;
      VirtualCode.Instruction := viFuncAttr;
      VirtualCode.Source.Immediate := PtrUInt(AttributeObject);
      Insert(VirtualCode, ExCodes, Length(ExCodes));
      AttributeObject := nil;
    finally
      AttributeObject.Free;
    end;
  end;

begin
  FuncProto := Default(TTopazFunctionPrototype);
  FuncProto.Flags := S.Prototype.Flags;
  FillChar(ExtInfo{%H-}, SizeOf(ExtInfo), 0);
  ExtInfo.CC := {$ifdef Windows}3{$else}2{$endif};

  if Assigned(S.Attributes) then
  for i := 0 to S.Attributes.Count-1 do begin
    AttrMode := 255;
    Txt := '';

    if (S.Attributes[i].Name.Kind = ekVarConst) then
    case TTopazVarConstExpression(S.Attributes[i].Name).Identifier.Term of
      'DEPRECATED': begin
        HintKind := hdDeprecated;
        AttrMode := 1;
      end;
      'EXPERIMENTAL': begin
        HintKind := hdExperimental;
        AttrMode := 1;
      end;
      'PLATFORM': begin
        HintKind := hdPlatform;
        AttrMode := 1;
      end;
      'UNIMPLEMENTED': begin
        HintKind := hdUnimplemented;
        AttrMode := 1;
      end;
      'MESSAGE': begin
        HintKind := hdMessage;
        AttrMode := 1;
      end;
      'WARNING': begin
        HintKind := hdWarning;
        AttrMode := 1;
      end;
      'ASYNC': begin
        Txt := 'Async';
        ProtoFlag := fpfAsync;
        AttrMode := 2;

        if fpfExternal in FuncProto.Flags then
          raise ETopazSyntaxError.Create(S.Attributes[i].Name.StartPos, S.Attributes[i].Name.EndPos, secIllegalExpression, []);
      end;
      'VARARGS': begin
        Txt := 'VarArgs';
        ProtoFlag := fpfVariadic;
        AttrMode := 2;
      end;
      'MAPARGS': begin
        Txt := 'MapArgs';
        ProtoFlag := fpfMappedArgs;
        AttrMode := 2;

        if fpfExternal in FuncProto.Flags then
          raise ETopazSyntaxError.Create(S.Attributes[i].Name.StartPos, S.Attributes[i].Name.EndPos, secIllegalExpression, []);
      end;
      'INTERNAL': begin
        Txt := 'Internal';
        ProtoFlag := fpfInternal;
        AttrMode := 2;
      end;
      'NATIVE': begin
        Txt := 'Native';
        ProtoFlag := fpfNative;
        AttrMode := 2;
      end;
      'KERNEL': begin
        AttrMode := 4;
      end;
      'EXTERNAL': begin
        AttrMode := 3;

        if [fpfAsync, fpfMappedArgs] * FuncProto.Flags <> [] then
          raise ETopazSyntaxError.Create(S.Attributes[i].Name.StartPos, S.Attributes[i].Name.EndPos, secIllegalExpression, []);
      end
      else AttrMode := 255;
    end;

    case AttrMode of
      0: continue;
      1: AnalyzeHint;
      2: AnalyzeFlag(ProtoFlag, Txt);
      3: AnalyzeExternal(S.Attributes[i]);
      4: AnalyzeKernelAttribute;
      255: AnalyzeCustomAttribute;
    end;
  end;

  if (fpfGenerator in FuncProto.Flags) and
    ([fpfAsync, fpfExternal, fpfNative, fpfInternal] * FuncProto.Flags <> []) then
    raise ETopazSyntaxError.Create(S.StartPos, S.EndPos, secIllegalExpression, []);

  if (fpfNative in FuncProto.Flags) and
    ([fpfExternal, fpfInternal] * FuncProto.Flags <> []) then
    raise ETopazSyntaxError.Create(S.StartPos, S.EndPos, secIllegalExpression, []);

  if Assigned(S.Prototype.ReturnType) then
    FuncProto.ReturnXType := FVM.GetType(AState.ModuleID, GetType(S.Prototype.ReturnType, AState.ModuleID));

  for i := 0 to S.Prototype.Params.Count-1 do begin
    if (fpfAsync in S.Prototype.Flags) and (S.Prototype.Params[i].ParamRefType = prfRef) then
      raise ETopazSyntaxError.Create(S.StartPos, S.EndPos, secInvalidMethodDeclaration, []);

    FuncProto.AddParam(
      TopazUpperCase(S.Prototype.Params[i].Name.Term),
      TTopazFunctionPrototypeParamProperty.Create(
        FVM.GetType(AState.ModuleID, GetType(S.Prototype.Params[i].ParamXType, AState.ModuleID)),
        S.Prototype.Params[i].ParamRefType,
        ParamDefault(S.Prototype.Params[i].DefaultValue, S)
      )
    );
  end;

  if [fpfAsync, fpfNative] <= FuncProto.Flags then
    FuncProto.Flags := FuncProto.Flags - [fpfNative];

  FuncProto.UpdateHash;
  FVM.FunctionPrototype[FuncProto.RegistryHash] := @FuncProto;

  if (FuncProto.Flags * [fpfAsync, fpfExternal, fpfGenerator, fpfVariadic,
       fpfMappedArgs, fpfMethod, fpfInternal] = []) and
     Assigned(S.Prototype.ReturnType) and Assigned(S.Body) then
    RegisterKernelHelper(S, AState.ModuleID);

  VirtualCode.Reset;
  VirtualCode.Instruction := viFuncDecl;
  VirtualCode.Modes[msDestination] := rmReference;
  VirtualCode.Destination := Hash(TopazUpperCase(S.Name.Term));
  FuncLocal := Default(TTopazXEmitterStateLocal);
  FuncLocal.HashName := VirtualCode.Destination;
  FuncLocal.Depth := High(AState.LocalsStack);
  VirtualCode.Source.Immediate := FuncProto.RegistryHash;
  AState.AddVirtualCode(VirtualCode);
  FuncDeclPos := High(AState.Code);
  FNames[VirtualCode.Destination] := TopazUpperCase(S.Name.Term);
  VirtualCode.Reset;

  InternalCode := '';
  KernelUsesGlobalThreadIndex := False;
  if fpfKernel in FuncProto.Flags then begin
    if FuncProto.Flags * [fpfNative, fpfExternal, fpfAsync, fpfGenerator,
      fpfVariadic, fpfMappedArgs, fpfMethod] <> [] then
      raise ETopazSyntaxError.Create(S.StartPos, S.EndPos, secCustom,
        [TopazMessage(tmGPUKernelsCannotBeCombinedWithNative)]);
    TopazKernelSelfCall := False;
    try
    {$ifdef Windows}
    InternalCode := GenerateGPUKernelSource(FVM, Self, AState.ModuleID, S,
      gkstHLSL, FuncProto.KernelThreadsX, FuncProto.KernelThreadsY,
      FuncProto.KernelThreadsZ, KernelUsesGlobalThreadIndex);
    InternalCode := InternalCode + TOPAZ_GPU_SECTION_OPENCL +
      TOPAZ_GPU_SECTION_CPU +
        GenerateGPUKernelSource(FVM, Self, AState.ModuleID, S,
          gkstCPU, FuncProto.KernelThreadsX, FuncProto.KernelThreadsY,
          FuncProto.KernelThreadsZ, KernelUsesGlobalThreadIndex);
    {$else}
    {$ifdef Darwin}
    InternalCode := GenerateGPUKernelSource(FVM, Self, AState.ModuleID, S,
      gkstMetal, FuncProto.KernelThreadsX, FuncProto.KernelThreadsY,
      FuncProto.KernelThreadsZ, KernelUsesGlobalThreadIndex);
    InternalCode := InternalCode + TOPAZ_GPU_SECTION_OPENCL +
      TOPAZ_GPU_SECTION_CPU +
      GenerateGPUKernelSource(FVM, Self, AState.ModuleID, S,
        gkstCPU, FuncProto.KernelThreadsX, FuncProto.KernelThreadsY,
        FuncProto.KernelThreadsZ, KernelUsesGlobalThreadIndex);
    {$else}
    InternalCode := GenerateGPUKernelSource(FVM, Self, AState.ModuleID, S,
      gkstVulkanGLSL, FuncProto.KernelThreadsX, FuncProto.KernelThreadsY,
      FuncProto.KernelThreadsZ, KernelUsesGlobalThreadIndex);
    InternalCode := InternalCode + TOPAZ_GPU_SECTION_OPENCL +
      GenerateGPUKernelSource(FVM, Self, AState.ModuleID, S,
        gkstOpenCL, FuncProto.KernelThreadsX, FuncProto.KernelThreadsY,
        FuncProto.KernelThreadsZ, KernelUsesGlobalThreadIndex) +
      TOPAZ_GPU_SECTION_CPU +
      GenerateGPUKernelSource(FVM, Self, AState.ModuleID, S,
        gkstCPU, FuncProto.KernelThreadsX, FuncProto.KernelThreadsY,
        FuncProto.KernelThreadsZ, KernelUsesGlobalThreadIndex);
    {$endif}
    {$endif}
    except
      on E: ETopazSyntaxError do begin
        if not TopazKernelSelfCall then
          raise;
        FuncProto.Flags := FuncProto.Flags - [fpfKernel] + [fpfNative];
        FuncProto.UpdateHash;
        FVM.FunctionPrototype[FuncProto.RegistryHash] := @FuncProto;
        VirtualCode := AState.Code[FuncDeclPos];
        VirtualCode.Source.Immediate := FuncProto.RegistryHash;
        AState.Code[FuncDeclPos] := VirtualCode;
      end;
    end;
  end;

  if fpfKernel in FuncProto.Flags then begin
    FuncProto.KernelUsesGlobalThreadIndex := KernelUsesGlobalThreadIndex;
    FuncProto.UpdateHash;
    FVM.FunctionPrototype[FuncProto.RegistryHash] := @FuncProto;
    VirtualCode := AState.Code[FuncDeclPos];
    VirtualCode.Source.Immediate := FuncProto.RegistryHash;
    AState.Code[FuncDeclPos] := VirtualCode;
    VirtualCode.Reset;
    AddInternalCodeMetadata(InternalCode);
    if not KernelUsesGlobalThreadIndex then
      AnalyzeKernelCPU(S, False);
    AnalyzeFunctionBody;
  end else if fpfExternal in FuncProto.Flags then begin
    VirtualCode.Instruction := viFuncExt;
    VirtualCode.Modes[msFirstSource] := rmReference;
    VirtualCode.Modes[msSecondSource] := rmReference;
    VirtualCode.Modes[msDestination] := rmImmediate;
    VirtualCode.Source.First := Hash(ExtInfo.LibName);
    VirtualCode.Source.Second := Hash(ExtInfo.FuncName);
    VirtualCode.Destination := Ord(ExtInfo.Delayed) or (ExtInfo.CC << 1);
    AState.AddVirtualCode(VirtualCode);

    FNames[VirtualCode.Source.First] := ExtInfo.LibName;
    FNames[VirtualCode.Source.Second] := ExtInfo.FuncName;
  end else if fpfNative in FuncProto.Flags then begin
    if not AnalyzeNative(S) then begin
      FuncProto.Flags := FuncProto.Flags - [fpfNative];
      FuncProto.UpdateHash;
      FVM.FunctionPrototype[FuncProto.RegistryHash] := @FuncProto;
      VirtualCode := AState.Code[FuncDeclPos];
      VirtualCode.Source.Immediate := FuncProto.RegistryHash;
      AState.Code[FuncDeclPos] := VirtualCode;
      AnalyzeFunctionBody;
    end;
  end else if not (fpfInternal in FuncProto.Flags) then begin
    AnalyzeAuto(S);
    AnalyzeFunctionBody;
  end;

  for i := Low(ExCodes) to High(ExCodes) do
    AState.AddVirtualCode(ExCodes[i]);

  AState.LocalsStack[High(AState.LocalsStack)].AddLocal(FuncLocal);
end;

procedure TTopazXEmitter.AnalyzeBasicTypeDeclStatement(const AStmt:
  TTopazStatement; var AState: TTopazXEmitterState);
var
  S: TTopazBasicTypeDeclStatement absolute AStmt;
  Name: TTopazSourceString;
  NameHash: UInt32;
begin
  Name := TopazUpperCase(S.Name.Term);
  NameHash := Hash(Name);
  HandleDuplicatedTypes(S, NameHash, AState.ModuleID, Name);

  case S.BaseType.Kind of
    ekTypeDecl:
      FVM.AddAliasType(
        Name,
        Hash(TopazUpperCase(TTopazTypeDeclExpression(S.BaseType).Identifier.Term)),
        AState.ModuleID
      );
    ekTypeDeclArray:
      FVM.AddArrayType(
        Name,
        Hash(TopazUpperCase(TTopazTypeDeclExpression(TTopazTypeDeclArrayExpression(S.BaseType).ArrayType).Identifier.Term)),
        AState.ModuleID
      );
    ekTypeDeclMap:
      FVM.AddMapType(
        Name,
        Hash(TopazUpperCase(TTopazTypeDeclExpression(TTopazTypeDeclMapExpression(S.BaseType).KeyType).Identifier.Term)),
        Hash(TopazUpperCase(TTopazTypeDeclExpression(TTopazTypeDeclMapExpression(S.BaseType).ValueType).Identifier.Term)),
        AState.ModuleID
      );
    ekTypeDeclRange:
      DeclareRange(Name, TTopazTypeDeclRangeExpression(S.BaseType), AState.ModuleID);
    ekTypeDeclEvent:
      FVM.AddEventType(
        Name,
        AnalyzeEventPrototype(TTopazTypeDeclEventExpression(S.BaseType).Proto, AState.ModuleID, AStmt),
        AState.ModuleID
      );
    // todo
  end;
end;

function TTopazXEmitter.CreateCustomAttribute(AAttr: TTopazAttributeExpression;
  AModuleID: UInt32; ATarget: TTopazElementAttributeTarget): TObject;
var
  AttributeType: TTopazXTypeAttribute;
  AttributeObject, Value, Casted: TTopazXObject;
  Params: TTopazExpressions;
  Expr: TTopazExpression;
  FieldType: TTopazXType;
  Setter: TTopazXFunctionOverload;
  PropertyHash: UInt32;
  FieldIndex, J, K: SizeInt;
  Supplied: array of Boolean;
  AttributeName: TTopazSourceString;
begin
  Result := nil;
  if AAttr.Name.Kind <> ekVarConst then
    raise ETopazSyntaxError.Create(AAttr.Name.StartPos, AAttr.Name.EndPos,
      secCustom, [TopazMessage(tmQualifiedAttributeNamesAreNotYetSupported)]);
  AttributeName := TopazUpperCase(TTopazVarConstExpression(AAttr.Name).Identifier.Term);
  AttributeType := TTopazXTypeAttribute(FVM.GetType(AModuleID, Hash(AttributeName)));
  if not (TObject(AttributeType) is TTopazXTypeAttribute) then
    raise ETopazSyntaxError.Create(AAttr.Name.StartPos, AAttr.Name.EndPos,
      secIdentifierNotFound, [AttributeName]);
  if not (ATarget in AttributeType.Targets) then
    raise ETopazSyntaxError.Create(AAttr.Name.StartPos, AAttr.Name.EndPos,
      secCustom, [TopazMessage(tmInvalidAttributeTarget)]);

  AttributeObject := TTopazXStaticAttributeObject.Create(AttributeType);
  try
    SetLength(Supplied, Length(AttributeType.Fields));
    if Assigned(AAttr.Params) then begin
      Params := TTopazPackExpression(AAttr.Params).Elements;
      for J := 0 to Params.Count - 1 do begin
        Expr := Params[J];
        PropertyHash := 0;
        Setter := nil;
        if Expr.Kind = ekAssignment then begin
          FieldIndex := -1;
          for K := 0 to High(AttributeType.Fields) do
            if AttributeType.Fields[K].Name =
              TopazUpperCase(TTopazAssignmentExpression(Expr).Identifier.Term) then begin
              FieldIndex := K;
              break;
            end;
          if FieldIndex < 0 then begin
            PropertyHash := Hash(TopazUpperCase(
              TTopazAssignmentExpression(Expr).Identifier.Term));
            if not AttributeType.HasProperty(PropertyHash) then
              raise ETopazSyntaxError.Create(Expr.StartPos, Expr.EndPos,
                secIdentifierNotFound, [TTopazAssignmentExpression(Expr).Identifier.Term]);
            Setter := AttributeType.PropertySetter(PropertyHash);
            if not Assigned(Setter) then
              raise ETopazSyntaxError.Create(Expr.StartPos, Expr.EndPos,
                secCustom, [TopazMessage(tmAttributePropertyIsReadOnly)]);
          end;
          Expr := TTopazAssignmentExpression(Expr).Value;
        end else
          FieldIndex := AttributeType.DefaultField;
        if (FieldIndex < 0) and not Assigned(Setter) then
          raise ETopazSyntaxError.Create(Expr.StartPos, Expr.EndPos, secCustom,
            [TopazMessage(tmThisAttributeHasNoPositionalField)]);
        if (FieldIndex >= 0) and Supplied[FieldIndex] then
          raise ETopazSyntaxError.Create(Expr.StartPos, Expr.EndPos,
            secDuplicateIdentifier, [AttributeType.Fields[FieldIndex].Name]);
        Value := TTopazXObject(AttributeConstant(Expr));
        if Assigned(Setter) then
          FieldType := TTopazXType(Setter.Prototype.Params.Properties[0].XType).WithoutAlias
        else
          FieldType := AttributeType.Fields[FieldIndex].FieldType.WithoutAlias;
        if not FieldType.IsAuto and (Value.TargetType <> FieldType) then begin
          if (Value.TargetType.CompatibileWith(FieldType) = tclDifferent) or
            not Value.PerformCast(FieldType, Casted) then
            raise ETopazSyntaxError.Create(Expr.StartPos, Expr.EndPos,
              secInvalidTypeDeclaration, []);
          Value := TTopazXObject(InternAttributeValue(Casted));
        end;
        TTopazXTypeAttributeData(AttributeObject.TypData).AddInitializer(
          FieldIndex, PropertyHash, Value);
        if FieldIndex >= 0 then begin
          TTopazXTypeAttributeData(AttributeObject.TypData).SetField(FieldIndex, Value);
          Supplied[FieldIndex] := True;
        end;
      end;
    end;
    if (AttributeType.DefaultField >= 0) and
      not Supplied[AttributeType.DefaultField] then
      raise ETopazSyntaxError.Create(AAttr.Name.StartPos, AAttr.Name.EndPos,
        secCustom, [TopazMessage(tmTheRequiredAttributeFieldMustBeSupplied)]);
    Result := AttributeObject;
    AttributeObject := nil;
  finally
    AttributeObject.Free;
  end;
end;

function TTopazXEmitter.InternAttributeValue(AValue: Pointer): Pointer;
var
  Value: TTopazXObject absolute AValue;
begin
  Value.Collector := nil;
  Value.IsLiteral := True;
  Result := TTopazXVirtualMachine(FVM).GC.RetrieveLiteral(Value);
end;

function TTopazXEmitter.AttributeConstant(AExpr: TTopazExpression): Pointer;
  var
    Left, Right, Computed: TTopazXObject;
    Op: TTopazSourceTokenKind;
    IsZero: Boolean;
    Items: TTopazXObjectArray;
    Keys, Values: TTopazPackExpression;
    MapType: TTopazXType;
    I: SizeInt;
  begin
    Result := nil;
    case AExpr.Kind of
      ekMap: begin
        Keys := TTopazPackExpression(TTopazMapExpression(AExpr).Keys);
        Values := TTopazPackExpression(TTopazMapExpression(AExpr).Values);
        SetLength(Items, Keys.Elements.Count * 2);
        for I := 0 to Keys.Elements.Count - 1 do begin
          Items[I * 2] := TTopazXObject(AttributeConstant(Keys.Elements[I]));
          Items[I * 2 + 1] := TTopazXObject(AttributeConstant(Values.Elements[I]));
        end;
        MapType := TTopazXType(TTopazXVirtualMachine(FVM).GetGlobalType(TopazBasicHashAutoMap));
        if Assigned(MapType) then begin
          Computed := TTopazXObject.New(TTopazXVirtualMachine(FVM), MapType);
          TTopazXTypeMap(MapType.WithoutAlias).SetObjectItems(Computed, Items);
          TTopazXTypeMapData(Computed.TypData).Frozen := True;
          TTopazXVirtualMachine(FVM).GC.AddRoot(Computed);
          Result := Computed;
        end;
      end;
      ekLiteral:
        Result := TTopazXObject(FVM.GetLiteralEx(AExpr));
      ekUnary: begin
        Op := TTopazUnaryExpression(AExpr).Operation.Kind;
        if not (Op in [stkPlus, stkMinus]) then
          raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
            secIllegalExpression, []);
        Left := TTopazXObject(AttributeConstant(TTopazUnaryExpression(AExpr).Operand));
        if Assigned(Left) and
          (TopazInbuiltOperators.Results[Op, Left.TargetType.CurrentKind, okNone] <> okNone) then begin
          Computed := TTopazXObject(Left.PerformUnaryOperationEx(Op));
          if Assigned(Computed) then
            Result := InternAttributeValue(Computed);
        end;
      end;
      ekBinary: begin
        Op := TTopazBinaryExpression(AExpr).Operation.Kind;
        if not (Op in [stkPlus, stkMinus, stkAsterisk, stkDivR]) then
          raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
            secIllegalExpression, []);
        Left := TTopazXObject(AttributeConstant(TTopazBinaryExpression(AExpr).Left));
        Right := TTopazXObject(AttributeConstant(TTopazBinaryExpression(AExpr).Right));
        if Assigned(Left) and Assigned(Right) and
          (TopazInbuiltOperators.Results[Op, Left.TargetType.CurrentKind,
            Right.TargetType.CurrentKind] <> okNone) then begin
          if Op = stkDivR then begin
            IsZero := False;
            if Right.TargetType is TTopazXTypeInteger then
              IsZero := TTopazXTypeInteger(Right.TargetType).AsLongInteger(Right) = 0
            else if Right.TargetType is TTopazXTypeNatural then
              IsZero := TTopazXTypeNatural(Right.TargetType).AsLongNatural(Right) = 0
            else if Right.TargetType is TTopazXTypeFloat then
              IsZero := TTopazXTypeFloat(Right.TargetType).AsDouble(Right) = 0;
            if IsZero then
              raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos,
                secCustom, [TopazMessage(tmDivisionByZeroInAttributeDefaultValue)]);
          end;
          Computed := TTopazXObject(Left.PerformBinaryOperationEx(Right, Op));
          if Assigned(Computed) then
            Result := InternAttributeValue(Computed);
        end;
      end;
    end;
    if not Assigned(Result) then
      raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos, secCustom,
        [TopazMessage(tmAttributeFieldDefaultsMustBeSupportedConstant)]);
  end;

function TTopazXEmitter.CompilePropertyAccessor(
  AProperty: TTopazPropertyDeclStatement; AGetter: Boolean;
  AModuleID: UInt32): TObject;
var
  Accessor: TTopazFuncDeclStatement;
  ValueToken: TTopazSourceToken;
begin
  Accessor := TTopazFuncDeclStatement.Create(AProperty.Name);
  try
    Accessor.Prototype.Flags := [fpfMethod, fpfPublic];
    if AGetter then begin
      Accessor.Prototype.ReturnType := SafeClone(AProperty.Typ);
      Accessor.Body := SafeClone(AProperty.Getter);
    end else begin
      ValueToken := TTopazSourceToken.Create(stkIdentifier, 'VALUE',
        AProperty.Name.StartPos, AProperty.Name.EndPos);
      Accessor.Prototype.Params.Add(TTopazFunctionPrototypeDeclParam.Create(
        ValueToken, SafeClone(AProperty.Typ), prfConst, nil));
      Accessor.Body := SafeClone(AProperty.Setter);
    end;
    Result := CompileFunction(Accessor, AModuleID);
  finally
    Accessor.Free;
  end;
end;

procedure TTopazXEmitter.AnalyzeAttributeDeclStatement(const AStmt: TTopazStatement;
  var AState: TTopazXEmitterState);
var
  S: TTopazAttributeDeclStatement absolute AStmt;
  XVM: TTopazXVirtualMachine;
  AttributeType: TTopazXTypeAttribute;
  FieldType, TargetType: TTopazXType;
  Value, Casted: TTopazXObject;
  Module: TTopazXModule;
  Prop: TTopazPropertyDeclStatement;
  Getter, Setter: TTopazXFunctionOverload;
  I: SizeInt;
  Name: TTopazSourceString;
begin
  XVM := TTopazXVirtualMachine(FVM);
  Name := TopazUpperCase(S.Name.Term);
  HandleDuplicatedTypes(S, Hash(Name), AState.ModuleID, Name);
  AttributeType := TTopazXTypeAttribute.Create;
  AttributeType.SourceName := S.Name.Term;
  try
    AttributeType.CustomName := Name;
    AttributeType.Targets := S.Targets;
    AttributeType.Repeatable := S.Repeatable;
    for I := 0 to S.Fields.Count - 1 do begin
      FieldType := TTopazXType(GetInternalType(S.Fields[I].Typ, AState.ModuleID));
      if not Assigned(FieldType) then
        raise ETopazSyntaxError.Create(S.Fields[I].Typ.StartPos,
          S.Fields[I].Typ.EndPos, secInvalidTypeDeclaration, []);
      Value := nil;
      if Assigned(S.Fields[I].Expression) then begin
        Value := TTopazXObject(AttributeConstant(S.Fields[I].Expression));
        TargetType := FieldType.WithoutAlias;
        if (Value.TargetType <> TargetType) then begin
          if (Value.TargetType.CompatibileWith(TargetType) = tclDifferent) or
            not Value.PerformCast(TargetType, Casted) then
            raise ETopazSyntaxError.Create(S.Fields[I].Expression.StartPos,
              S.Fields[I].Expression.EndPos, secInvalidTypeDeclaration, []);
          Value := TTopazXObject(InternAttributeValue(Casted));
        end;
      end;
      AttributeType.AddField(S.Fields[I].Name.Term, FieldType, Value);
    end;
    for I := 0 to S.Properties.Count - 1 do begin
      Prop := TTopazPropertyDeclStatement(S.Properties[I]);
      if Prop.Params.Count > 0 then
        raise ETopazSyntaxError.Create(Prop.Name.StartPos, Prop.Name.EndPos,
          secInvalidMethodDeclaration, []);
      if Assigned(Prop.Attributes) and not Prop.Attributes.Empty then
        raise ETopazSyntaxError.Create(Prop.Name.StartPos, Prop.Name.EndPos,
          secCustom, [TopazMessage(tmAttributesOnAttributePropertiesAreNotSupported)]);
      Getter := nil;
      Setter := nil;
      try
        if Assigned(Prop.Getter) then
          Getter := TTopazXFunctionOverload(CompilePropertyAccessor(Prop, True, AState.ModuleID));
        if Assigned(Prop.Setter) then
          Setter := TTopazXFunctionOverload(CompilePropertyAccessor(Prop, False, AState.ModuleID));
        AttributeType.AddProperty(Prop.Name.Term, Getter, Setter);
        Getter := nil;
        Setter := nil;
      finally
        Getter.Free;
        Setter.Free;
      end;
    end;
    if XVM.Modules.FindOnly(AState.ModuleID, Module) then
      Module.AddType(AttributeType)
    else
      XVM.AddGlobalType(AttributeType);
    AttributeType := nil;
  finally
    AttributeType.Free;
  end;
end;

procedure TTopazXEmitter.AnalyzeRecordUnionDeclStatement(const AStmt:
  TTopazStatement; var AState: TTopazXEmitterState);

  function AnalyzeRecordField(AFieldDecl: TTopazRecordUnionDeclStatementField): Pointer;
  var
    Typ: Pointer = nil;
    SubFields: array of Pointer = nil;
    i, j: SizeInt;
  begin
    Result := nil;

    if AFieldDecl.Decl.HasSubDecl then begin
      SetLength(SubFields, AFieldDecl.Decl.SubDecl.Fields.Count);

      for i := Low(SubFields) to High(SubFields) do begin
        SubFields[i] := AnalyzeRecordField(AFieldDecl.Decl.SubDecl.Fields[i]);

        if not Assigned(SubFields[i]) then begin
          for j := Low(SubFields) to i - 1 do
            FreeAndNil(SubFields[j]);
          exit;
        end;
      end;

      Result := FVM.CreateRecordField(TopazUpperCase(AFieldDecl.Name.Term),
        SubFields, AFieldDecl.Decl.SubDecl.IsUnion);
    end else begin
      try
        Typ := FVM.GetType(AState.ModuleID, GetType(AFieldDecl.Decl.Typ, AState.ModuleID));
      except
        exit;
      end;

      Result := FVM.CreateRecordField(TopazUpperCase(AFieldDecl.Name.Term), Typ, AFieldDecl.Count);
    end;
  end;

var
  S: TTopazRecordUnionDeclStatement absolute AStmt;
  Name: TTopazSourceString;
  NameHash: UInt32;
  Fields: array of Pointer = nil;
  i, j: SizeInt;
  InitC, FinalC: TTopazVirtualByteCode;
begin
  Name := TopazUpperCase(S.Name.Term);
  NameHash := Hash(Name);
  HandleDuplicatedTypes(S, NameHash, AState.ModuleID, Name);
  SetLength(Fields, S.Fields.Count);

  for i := Low(Fields) to High(Fields) do begin
    Fields[i] := AnalyzeRecordField(S.Fields[i]);

    if not Assigned(Fields[i]) then begin
      for j := Low(Fields) to i - 1 do
        FreeAndNil(Fields[j]);
      raise ETopazSyntaxError.Create(S.Fields[i].Name.StartPos, S.Fields[i].Name.EndPos, secInvalidTypeDeclaration, []);
    end;
  end;

  if Assigned(S.Initializer) then begin
    EmitRecordMember(S.Initializer, InitC, AState.ModuleID);
  end else InitC := nil;

  if Assigned(S.Finalizer) then begin
    EmitRecordMember(S.Finalizer, FinalC, AState.ModuleID);
  end else FinalC := nil;

  FVM.AddRecordType(Name, S.IsUnion, Fields, InitC, FinalC, AState.ModuleID);
end;

procedure TTopazXEmitter.AnalyzeEnumDeclStatement(const AStmt: TTopazStatement;
  var AState: TTopazXEmitterState);
var
  S: TTopazEnumDeclStatement absolute AStmt;
  EnumNames: array of UnicodeString;
  I: SizeInt;
begin
  SetLength(EnumNames, Length(S.Names));
  for I := Low(S.Names) to High(S.Names) do
    EnumNames[I] := S.Names[I].Term;
  HandleDuplicatedTypes(S, Hash(TopazUpperCase(S.Name.Term)), AState.ModuleID, TopazUpperCase(S.Name.Term));
  if not FVM.AddEnumType(S.Name.Term, EnumNames, S.Values, AState.ModuleID) then
    raise ETopazSyntaxError.Create(S.StartPos, S.EndPos, secInvalidTypeDeclaration, []);
end;

procedure TTopazXEmitter.AnalyzeExtensionDeclStatement(const AStmt: TTopazStatement;
  var AState: TTopazXEmitterState);
var
  S: TTopazExtensionDeclStatement absolute AStmt;
  MethodDecl: TTopazFuncDeclStatement;
  Typ: TTopazXType;
  Overload: TTopazXFunctionOverload;
  Func: TTopazXFunction;
  Existing, Fresh: TTopazXStaticObject;
  NameHash: UInt32;
begin
  if TopazUpperCase(S.TypeName.Term) = 'STRING' then
    Typ := TTopazXType(FVM.GetType(AState.ModuleID, Hash('UNICODESTRING')))
  else
    Typ := TTopazXType(FVM.GetType(AState.ModuleID, Hash(TopazUpperCase(S.TypeName.Term))));
  if not Assigned(Typ) then
    raise ETopazSyntaxError.Create(S.TypeName.StartPos, S.TypeName.EndPos, secIdentifierNotFound, [S.TypeName.Term]);

  MethodDecl := TTopazFuncDeclStatement(S.Method);
  NameHash := Hash(TopazUpperCase(MethodDecl.Name.Term));
  Overload := TTopazXFunctionOverload(CompileFunction(MethodDecl, AState.ModuleID));
  try
    if Typ.Extensions.FindOnly(NameHash, Existing) then begin
      TTopazXFunctionOverloads(Existing.Data).Add(Overload);
      Overload := nil;
    end else begin
      Func := TTopazXFunction.Create('$EXT.' + TopazUpperCase(S.TypeName.Term) + '.' + MethodDecl.Name.Term);
      TTopazXVirtualMachine(FVM).Modules[AState.ModuleID].AddVariable(Func);
      Func.Overloads.Add(Overload);
      Overload := nil;
      Fresh := TTopazXStaticObject(TTopazXTypeFunctionOverloads(
        FVM.GetGlobalType(TopazInbuiltBasicHashes[okFunctionOverloads])).CreateObject(Func.Overloads));
      Typ.Extensions.Add(NameHash, Fresh);
      Typ.OwnExtension(Fresh);
    end;
  finally
    if Assigned(Overload) then
      Overload.Free;
  end;
end;

procedure TTopazXEmitter.AnalyzeFeatureDeclStatement(
  const AStmt: TTopazStatement; var AState: TTopazXEmitterState);
var
  S: TTopazFeatureDeclStatement absolute AStmt;
  Feature: TTopazXTypeFeature = nil;
  Decl: TTopazStatement;
  FieldDecl: TTopazVarConstDeclStatement;
  MethodDecl: TTopazFuncDeclStatement;
  Method: TTopazXFunction;
  Overload: TTopazXFunctionOverload;
  I: SizeInt;
  Name: TTopazSourceString;
  PropertyDecl: TTopazPropertyDeclStatement;
  Getter, Setter: TTopazXFunctionOverload;
  Metadata: TTopazXDetailedAtom;

  procedure AttachFeatureAttributes(AAttributes: TTopazAttributeExpressions;
    ADestination: TTopazXDetailedAtom);
  var
    K, N: SizeInt;
    Obj: TTopazXObject;
    Typ: TTopazXTypeAttribute;
  begin
    if not Assigned(AAttributes) then exit;
    for K := 0 to AAttributes.Count - 1 do begin
      Obj := TTopazXObject(CreateCustomAttribute(AAttributes[K], AState.ModuleID, eatProperty));
      try
        Typ := TTopazXTypeAttribute(Obj.Typ);
        if not Typ.Repeatable then
          for N := Low(ADestination.Attributes) to High(ADestination.Attributes) do
            if ADestination.Attributes[N].Typ = Typ then
              raise ETopazSyntaxError.Create(AAttributes[K].Name.StartPos,
                AAttributes[K].Name.EndPos, secDuplicateIdentifier, [Typ.Name]);
        ADestination.AddAttribute(Obj);
        Obj := nil;
      finally
        Obj.Free;
      end;
    end;
  end;

begin
  Name := TopazUpperCase(S.Name.Term);
  HandleDuplicatedTypes(S, Hash(Name), AState.ModuleID, Name);

  Feature := TTopazXTypeFeature.Create;
  try
    Feature.CustomName := Name;
    Feature.SourceName := S.Name.Term;

    for I := 0 to S.UsingFields.Count - 1 do begin
      Decl := S.UsingFields[I];
      if Decl.Kind <> skVarConstDecl then
        raise ETopazSyntaxError.Create(Decl.StartPos, Decl.EndPos, secInvalidTypeDeclaration, []);

      FieldDecl := TTopazVarConstDeclStatement(Decl);
      Feature.UsingFields.Add(TTopazXTypeFeatureUsingField.Create(
        FieldDecl.Name.Term,
        TTopazXType(FVM.GetType(AState.ModuleID, GetType(FieldDecl.Typ, AState.ModuleID)))
      ));
    end;

    for I := 0 to S.Methods.Count - 1 do begin
      MethodDecl := TTopazFuncDeclStatement(S.Methods[I]);
      Overload := TTopazXFunctionOverload(CompileFunction(MethodDecl, AState.ModuleID));
      try
        Method := TTopazXFunction.Create(MethodDecl.Name.Term);
        try
          Method.Overloads.Add(Overload);
          Overload := nil;
          Feature.Methods.AddMethod(Method);
          Method := nil;
        finally
          if Assigned(Method) then
            Method.Free;
        end;
      finally
        if Assigned(Overload) then
          Overload.Free;
      end;
    end;

    if Assigned(S.Properties) then
      for I := 0 to S.Properties.Count - 1 do begin
        PropertyDecl := TTopazPropertyDeclStatement(S.Properties[I]);
        Getter := nil;
        Setter := nil;
        Metadata := nil;
        try
          if Assigned(PropertyDecl.Attributes) and not PropertyDecl.Attributes.Empty then begin
            Metadata := TTopazXDetailedAtom.Create;
            AttachFeatureAttributes(PropertyDecl.Attributes, Metadata);
          end;
          if Assigned(PropertyDecl.Getter) then
            Getter := TTopazXFunctionOverload(CompilePropertyAccessor(PropertyDecl, True, AState.ModuleID));
          if Assigned(PropertyDecl.Setter) then
            Setter := TTopazXFunctionOverload(CompilePropertyAccessor(PropertyDecl, False, AState.ModuleID));
          Feature.AddProperty(PropertyDecl.Name.Term, Getter, Setter, Metadata);
          Getter := nil;
          Setter := nil;
          Metadata := nil;
        finally
          Getter.Free;
          Setter.Free;
          Metadata.Free;
        end;
      end;

    TTopazXVirtualMachine(FVM).Modules[AState.ModuleID].AddType(Feature);
    Feature := nil;
  finally
    if Assigned(Feature) then
      Feature.Free;
  end;
end;

procedure TTopazXEmitter.AnalyzeComponentDeclStatement(
  const AStmt: TTopazStatement; var AState: TTopazXEmitterState);
var
  S: TTopazComponentDeclStatement absolute AStmt;
  Component: TTopazXTypeComponent = nil;
  FieldDecl: TTopazVarConstDeclStatement;
  FeatureDecl: TTopazVarConstExpression;
  FeatureType: TTopazXType;
  PropertyDecl: TTopazPropertyDeclStatement;
  AccessorOverload: TTopazXFunctionOverload;
  Getter, Setter: TTopazXFunctionOverload;
  MethodDecl: TTopazFuncDeclStatement;
  Method: TTopazXFunction;
  RequiredField: TTopazXTypeFeatureUsingField;
  CompField: TTopazXTypeComponentField;
  PropertyType: TTopazXType;
  FieldIndex, I, J: SizeInt;
  Name: TTopazSourceString;
  PropOwnerHashes: array of UInt32;
  PropOwners: array of TTopazXTypeFeature;
  MethodOwnerHashes: array of UInt32;
  MethodOwners: array of TTopazXTypeFeature;
  OperatorOverloads: TTopazXFunctionOverloads;
  ComponentRegistered: Boolean = False;

  function ViaFor(const AMember: TTopazSourceString): TTopazSourceString;
  var
    V: SizeInt;
  begin
    Result := '';
    for V := Low(S.ViaMembers) to High(S.ViaMembers) do
      if TopazUpperCase(S.ViaMembers[V].Term) = TopazUpperCase(AMember) then
        exit(TopazUpperCase(S.ViaFeatures[V].Term));
  end;

  function OwnsMethod(const AMethod: TTopazSourceString): Boolean;
  var
    M: SizeInt;
  begin
    Result := False;
    for M := 0 to S.Methods.Count - 1 do
      if TopazUpperCase(TTopazFuncDeclStatement(S.Methods[M]).Name.Term) = TopazUpperCase(AMethod) then
        exit(True);
  end;

  procedure AmbiguousMember(AFeatureA, AFeatureB: TTopazXTypeFeature; const AMember: TTopazSourceString);
  begin
    raise ETopazSyntaxError.Create(S.StartPos, S.EndPos, secCustom,
      [
          TopazMessage(tmMemberIsProvidedByFeaturesAndResolve, [AMember, AFeatureA.CustomName, AFeatureB.CustomName, AFeatureA.CustomName, AMember, AFeatureB.CustomName, AMember])]);
  end;

  procedure MergeFeatureMembers(AFeature: TTopazXTypeFeature);
  var
    P, K, Existing: SizeInt;
    Prop: TTopazXFeatureProperty;
    NewField: TTopazXTypeComponentField;
    Owner: TTopazXTypeFeature;
    Wanted: TTopazSourceString;
    MethodHash: UInt32;
    MethodName: TTopazSourceString;
  begin
    for P := 0 to AFeature.PropertyCount - 1 do begin
      Prop := AFeature.PropertyAt(P);
      Existing := Component.Fields.GetFieldIndex(Prop.NameHash);
      Owner := nil;
      for K := Low(PropOwnerHashes) to High(PropOwnerHashes) do
        if PropOwnerHashes[K] = Prop.NameHash then
          Owner := PropOwners[K];

      if (Existing >= 0) and not Assigned(Owner) then
        continue;

      if (Existing >= 0) and Assigned(Owner) then begin
        Wanted := ViaFor(Prop.Name);
        if Wanted = '' then
          AmbiguousMember(Owner, AFeature, Prop.Name);
        if Wanted <> TopazUpperCase(AFeature.CustomName) then
          continue;
        FreeAndNil(Component.Fields.Elements[Existing].Getter);
        FreeAndNil(Component.Fields.Elements[Existing].Setter);
        FreeAndNil(Component.Fields.Elements[Existing].Metadata);
        if Assigned(Prop.Getter) then
          Component.Fields.Elements[Existing].Getter := Prop.Getter.Clone;
        if Assigned(Prop.Setter) then
          Component.Fields.Elements[Existing].Setter := Prop.Setter.Clone;
        if Assigned(Prop.Metadata) then begin
          Component.Fields.Elements[Existing].Metadata := TTopazXDetailedAtom.Create;
          Component.Fields.Elements[Existing].Metadata.BorrowAttributesFrom(Prop.Metadata);
        end;
        for K := Low(PropOwnerHashes) to High(PropOwnerHashes) do
          if PropOwnerHashes[K] = Prop.NameHash then
            PropOwners[K] := AFeature;
        continue;
      end;

      NewField := TTopazXTypeComponentField.Create(Prop.Name, PropertyType, True, nil, nil);
      if Assigned(Prop.Getter) then
        NewField.Getter := Prop.Getter.Clone;
      if Assigned(Prop.Setter) then
        NewField.Setter := Prop.Setter.Clone;
      if Assigned(Prop.Metadata) then begin
        NewField.Metadata := TTopazXDetailedAtom.Create;
        NewField.Metadata.BorrowAttributesFrom(Prop.Metadata);
      end;
      Component.AddField(NewField);
      SetLength(PropOwnerHashes, Length(PropOwnerHashes) + 1);
      SetLength(PropOwners, Length(PropOwners) + 1);
      PropOwnerHashes[High(PropOwnerHashes)] := Prop.NameHash;
      PropOwners[High(PropOwners)] := AFeature;
    end;

    for P := 0 to AFeature.Methods.Count - 1 do begin
      MethodName := AFeature.Methods[P].Name;
      MethodHash := Hash(TopazUpperCase(MethodName));
      if OwnsMethod(MethodName) then
        continue;
      Owner := nil;
      for K := Low(MethodOwnerHashes) to High(MethodOwnerHashes) do
        if MethodOwnerHashes[K] = MethodHash then
          Owner := MethodOwners[K];
      if not Assigned(Owner) then begin
        SetLength(MethodOwnerHashes, Length(MethodOwnerHashes) + 1);
        SetLength(MethodOwners, Length(MethodOwners) + 1);
        MethodOwnerHashes[High(MethodOwnerHashes)] := MethodHash;
        MethodOwners[High(MethodOwners)] := AFeature;
        continue;
      end;
      Wanted := ViaFor(MethodName);
      if Wanted = '' then
        AmbiguousMember(Owner, AFeature, MethodName);
      if Wanted = TopazUpperCase(AFeature.CustomName) then
        Component.AddMethodVia(MethodHash, AFeature)
      else if Wanted = TopazUpperCase(Owner.CustomName) then
        Component.AddMethodVia(MethodHash, Owner)
      else
        raise ETopazSyntaxError.Create(S.StartPos, S.EndPos, secCustom,
          [TopazMessage(tmViaForMustNameOneOfThe, [MethodName])]);
    end;
  end;

  procedure AttachAttributes(AAttributes: TTopazAttributeExpressions;
    ATarget: TTopazElementAttributeTarget; ADestination: TTopazXDetailedAtom);
  var
    K, N: SizeInt;
    Obj: TTopazXObject;
    Typ: TTopazXTypeAttribute;
  begin
    if not Assigned(AAttributes) then exit;
    for K := 0 to AAttributes.Count - 1 do begin
      Obj := TTopazXObject(CreateCustomAttribute(AAttributes[K], AState.ModuleID, ATarget));
      try
        Typ := TTopazXTypeAttribute(Obj.Typ);
        if not Typ.Repeatable then
          for N := Low(ADestination.Attributes) to High(ADestination.Attributes) do
            if ADestination.Attributes[N].Typ = Typ then
              raise ETopazSyntaxError.Create(AAttributes[K].Name.StartPos,
                AAttributes[K].Name.EndPos, secDuplicateIdentifier, [Typ.Name]);
        ADestination.AddAttribute(Obj);
        Obj := nil;
      finally
        Obj.Free;
      end;
    end;
  end;

  procedure AddStaticElements;
  var
    K: SizeInt;
    Field: TTopazVarConstDeclStatement;
    Prop: TTopazPropertyDeclStatement;
    StaticField: TTopazXTypeComponentField;
  begin
    for K := 0 to S.Fields.Count - 1 do begin
      Field := TTopazVarConstDeclStatement(S.Fields[K]);
      if not Field.IsStatic then
        continue;

      if Assigned(Field.Expression) then
        raise ETopazSyntaxError.Create(Field.StartPos, Field.EndPos, secInvalidTypeDeclaration, []);

      Component.AddStatic(TTopazXTypeComponentField.Create(Field.Name.Term,
        TTopazXType(FVM.GetType(AState.ModuleID, GetType(Field.Typ, AState.ModuleID))),
        Field.IsPublic, nil, nil));
    end;

    for K := 0 to S.Properties.Count - 1 do begin
      Prop := TTopazPropertyDeclStatement(S.Properties[K]);
      if not Prop.IsStatic then
        continue;

      if Prop.Params.Count > 0 then
        raise ETopazSyntaxError.Create(Prop.StartPos, Prop.EndPos, secInvalidMethodDeclaration, []);

      StaticField := TTopazXTypeComponentField.Create(Prop.Name.Term,
        TTopazXType(FVM.GetGlobalType(TopazInbuiltBasicHashes[okProperty])), True, nil, nil);

      if Assigned(Prop.Getter) then
        StaticField.Getter := TTopazXFunctionOverload(CompilePropertyAccessor(Prop, True, AState.ModuleID));
      if Assigned(Prop.Setter) then
        StaticField.Setter := TTopazXFunctionOverload(CompilePropertyAccessor(Prop, False, AState.ModuleID));

      Component.AddStatic(StaticField);
    end;
  end;

begin
  Name := TopazUpperCase(S.Name.Term);
  HandleDuplicatedTypes(S, Hash(Name), AState.ModuleID, Name);

  Component := TTopazXTypeComponent.Create;
  try
    Component.CustomName := Name;
    Component.SourceName := S.Name.Term;
    AttachAttributes(S.Attributes, eatComponent, Component);

    for I := 0 to S.Fields.Count - 1 do begin
      FieldDecl := TTopazVarConstDeclStatement(S.Fields[I]);
      if Assigned(FieldDecl.Expression) then
        raise ETopazSyntaxError.Create(FieldDecl.StartPos, FieldDecl.EndPos, secInvalidTypeDeclaration, []);

      if FieldDecl.IsStatic then
        continue;

      if not Component.AddField(TTopazXTypeComponentField.Create(
        FieldDecl.Name.Term,
        TTopazXType(FVM.GetType(AState.ModuleID, GetType(FieldDecl.Typ, AState.ModuleID))),
        FieldDecl.IsPublic, nil, nil
      )) then
        raise ETopazSyntaxError.Create(FieldDecl.StartPos, FieldDecl.EndPos, secDuplicateIdentifier, [FieldDecl.Name.Term]);
    end;

    PropertyType := TTopazXType(FVM.GetGlobalType(TopazInbuiltBasicHashes[okProperty]));
    for I := 0 to S.Properties.Count - 1 do begin
      PropertyDecl := TTopazPropertyDeclStatement(S.Properties[I]);
      if PropertyDecl.Params.Count > 0 then
        raise ETopazSyntaxError.Create(PropertyDecl.StartPos, PropertyDecl.EndPos, secInvalidMethodDeclaration, []);

      Getter := nil;
      Setter := nil;
      if PropertyDecl.IsStatic then
        continue;

      CompField := TTopazXTypeComponentField.Create(
        PropertyDecl.Name.Term, PropertyType, True, nil, nil);
      try
        if Assigned(PropertyDecl.Attributes) and
          not PropertyDecl.Attributes.Empty then begin
          CompField.Metadata := TTopazXDetailedAtom.Create;
          AttachAttributes(PropertyDecl.Attributes, eatProperty, CompField.Metadata);
        end;
        if Assigned(PropertyDecl.Getter) then
          Getter := TTopazXFunctionOverload(CompilePropertyAccessor(PropertyDecl, True, AState.ModuleID));
        if Assigned(PropertyDecl.Setter) then
          Setter := TTopazXFunctionOverload(CompilePropertyAccessor(PropertyDecl, False, AState.ModuleID));

        CompField.Getter := Getter;
        CompField.Setter := Setter;
        if not Component.AddField(CompField) then
          raise ETopazSyntaxError.Create(PropertyDecl.StartPos, PropertyDecl.EndPos, secDuplicateIdentifier, [PropertyDecl.Name.Term]);
        Getter := nil;
        Setter := nil;
        CompField.Metadata := nil;
      finally
        CompField.Metadata.Free;
        if Assigned(Getter) then
          Getter.Free;
        if Assigned(Setter) then
          Setter.Free;
      end;
    end;

    for I := 0 to S.Features.Count - 1 do begin
      FeatureDecl := TTopazVarConstExpression(S.Features[I]);
      FeatureType := TTopazXType(FVM.GetType(
        AState.ModuleID, Hash(TopazUpperCase(FeatureDecl.Identifier.Term))
      ));
      if not (FeatureType is TTopazXTypeFeature) then
        raise ETopazSyntaxError.Create(FeatureDecl.StartPos, FeatureDecl.EndPos, secInvalidTypeDeclaration, []);

      for J := 0 to TTopazXTypeFeature(FeatureType).UsingFields.Count - 1 do begin
        RequiredField := TTopazXTypeFeature(FeatureType).UsingFields[J];
        FieldIndex := Component.Fields.GetFieldIndex(RequiredField.NameHash);
        if (FieldIndex < 0) or
           ((RequiredField.XType.Kind <> okAuto) and
            (Component.Fields.Elements[FieldIndex].XType.CompatibileWith(RequiredField.XType) = tclDifferent)) then
          raise ETopazSyntaxError.Create(FeatureDecl.StartPos, FeatureDecl.EndPos, secInvalidTypeDeclaration, []);
      end;

      if not Component.AddFeature(TTopazXTypeFeature(FeatureType)) then
        raise ETopazSyntaxError.Create(FeatureDecl.StartPos, FeatureDecl.EndPos, secDuplicateIdentifier, [FeatureType.CustomName]);

      MergeFeatureMembers(TTopazXTypeFeature(FeatureType));
    end;

    TTopazXVirtualMachine(FVM).Modules[AState.ModuleID].AddType(Component);
    ComponentRegistered := True;

    AddStaticElements;

    for I := 0 to S.Methods.Count - 1 do begin
      MethodDecl := TTopazFuncDeclStatement(S.Methods[I]);
      AccessorOverload := TTopazXFunctionOverload(CompileFunction(MethodDecl, AState.ModuleID));
      if fpfOperator in MethodDecl.Prototype.Flags then begin
        try
          if not Component.Operators.FindOnly(MethodDecl.Name.Kind, OperatorOverloads) then begin
            OperatorOverloads := TTopazXFunctionOverloads.Create;
            Component.Operators.Add(MethodDecl.Name.Kind, OperatorOverloads);
          end;
          OperatorOverloads.Add(AccessorOverload);
          AccessorOverload := nil;
        finally
          if Assigned(AccessorOverload) then
            AccessorOverload.Free;
        end;
        continue;
      end;
      try
        Method := TTopazXFunction.Create(MethodDecl.Name.Term);
        try
          Method.Overloads.Add(AccessorOverload);
          AccessorOverload := nil;
          Component.Methods.AddMethod(Method);
          Method := nil;
        finally
          if Assigned(Method) then
            Method.Free;
        end;
      finally
        if Assigned(AccessorOverload) then
          AccessorOverload.Free;
      end;
    end;

    if Assigned(S.DefaultConstructor) then begin
      MethodDecl := TTopazFuncDeclStatement(S.DefaultConstructor);
      if MethodDecl.Prototype.Params.Count > 0 then
        raise ETopazSyntaxError.Create(MethodDecl.StartPos, MethodDecl.EndPos, secInvalidMethodDeclaration, []);
      AccessorOverload := TTopazXFunctionOverload(CompileFunction(MethodDecl, AState.ModuleID));
      try
        if not (AccessorOverload is TTopazXFunctionDefaultOverload) then
          raise ETopazSyntaxError.Create(S.DefaultConstructor.StartPos, S.DefaultConstructor.EndPos, secInvalidMethodDeclaration, []);
        Component.DefaultConstructor := TTopazXRuntimeChunk.Create(
          Copy(TTopazXFunctionDefaultOverload(AccessorOverload).RuntimeCode, 0,
            Length(TTopazXFunctionDefaultOverload(AccessorOverload).RuntimeCode)),
          S.DefaultConstructor.StartPos, AState.ModuleID
        );
      finally
        AccessorOverload.Free;
      end;
    end;

    if Assigned(S.DefaultDestructor) then begin
      MethodDecl := TTopazFuncDeclStatement(S.DefaultDestructor);
      if MethodDecl.Prototype.Params.Count > 0 then
        raise ETopazSyntaxError.Create(MethodDecl.StartPos, MethodDecl.EndPos, secInvalidMethodDeclaration, []);
      AccessorOverload := TTopazXFunctionOverload(CompileFunction(MethodDecl, AState.ModuleID));
      try
        if not (AccessorOverload is TTopazXFunctionDefaultOverload) then
          raise ETopazSyntaxError.Create(S.DefaultDestructor.StartPos, S.DefaultDestructor.EndPos, secInvalidMethodDeclaration, []);
        Component.DefaultDestructor := TTopazXRuntimeChunk.Create(
          Copy(TTopazXFunctionDefaultOverload(AccessorOverload).RuntimeCode, 0,
            Length(TTopazXFunctionDefaultOverload(AccessorOverload).RuntimeCode)),
          S.DefaultDestructor.StartPos, AState.ModuleID
        );
      finally
        AccessorOverload.Free;
      end;
    end;

    Component := nil;
  finally
    if Assigned(Component) and not ComponentRegistered then
      Component.Free;
  end;
end;

function TTopazXEmitter.PreImportTypes(const APart: TTopazXUsePartDescriptor;
  AModuleID: UInt32): Boolean;
var
  ModuleName: UnicodeString;
  I: SizeInt;
  Source, Target: TTopazXModule;
  Typ: TTopazXType;
  Iter: TTopazXTypes.TTopazHashMapIterator;
begin
  Result := False;
  ModuleName := '';

  for I := 0 to High(APart.Namespace) do begin
    if I > 0 then
      ModuleName += '.';
    ModuleName += TopazUpperCase(APart.Namespace[I]);
  end;

  if not TTopazXVirtualMachine(FVM).Modules.FindOnly(Hash(ModuleName), Source) or
     not TTopazXVirtualMachine(FVM).Modules.FindOnly(AModuleID, Target) then
    exit;

  if APart.ImportAll then begin
    Iter := Source.Types.First;
    while Iter.IsPresent do begin
      Target.ImportedTypes[Iter.Node^.Key] := Iter.Node^.Value;
      Iter.Next;
    end;
  end else
    for I := 0 to High(APart.Names) do
      if Source.Types.FindOnly(APart.Names[I], Typ) then
        Target.ImportedTypes[APart.Aliases[I]] := Typ;

  Result := True;
end;

procedure TTopazXEmitter.AnalyzeUseDeclStatement(const AStmt: TTopazStatement;
  var AState: TTopazXEmitterState);
var
  VirtualCode: TTopazXVirtualCode;
  Use: TTopazUseStatement;
  Part: TTopazUseStatementPart;
  Descriptor: TTopazXUseDescriptor;
  PartDescriptor: TTopazXUsePartDescriptor;
  I, J, UseID: SizeInt;
begin
  AnalyzeDocPos(AStmt.StartPos, AState);

  if Length(FUses) > High(UInt32) then
    raise ETopazRuntimeError.Create(Ord(recInvalidOperation), [], True);

  Use := TTopazUseStatement(AStmt);
  SetLength(Descriptor.Parts, Use.Parts.Count);
  for I := 0 to Use.Parts.Count - 1 do begin
    Part := Use.Parts[I];
    PartDescriptor.Kind := Part.Kind;
    PartDescriptor.Position := Part.Namespace[0].StartPos;
    PartDescriptor.Path := Part.Path;
    SetLength(PartDescriptor.Namespace, Part.Namespace.Count);
    for J := 0 to Part.Namespace.Count - 1 do
      PartDescriptor.Namespace[J] := Part.Namespace[J].Term;

    PartDescriptor.ImportAll := False;
    if Part.Elements.Count = 1 then
      PartDescriptor.ImportAll := Part.Elements[0].Key.Kind = stkAsterisk;
    if (Part.Elements.Count > 0) and not PartDescriptor.ImportAll then begin
      SetLength(PartDescriptor.Names, Part.Elements.Count);
      SetLength(PartDescriptor.Aliases, Part.Elements.Count);
      for J := 0 to Part.Elements.Count - 1 do begin
        PartDescriptor.Names[J] := FNames.AddName(
          TopazUpperCase(Part.Elements[J].Key.Term));
        if Part.Elements[J].Value.Term = '' then
          PartDescriptor.Aliases[J] := PartDescriptor.Names[J]
        else
          PartDescriptor.Aliases[J] := FNames.AddName(
            TopazUpperCase(Part.Elements[J].Value.Term));
      end;
    end else begin
      PartDescriptor.Names := nil;
      PartDescriptor.Aliases := nil;
    end;
    Descriptor.Parts[I] := PartDescriptor;

    // Types of already loaded modules must be visible to later declarations
    if (Part.Kind = spkNormal) and PreImportTypes(PartDescriptor, AState.ModuleID) then ;
  end;

  VirtualCode.Reset;
  VirtualCode.Instruction := viUse;
  UpdateVirtualCodeBreakpoint(VirtualCode, AStmt);
  UseID := FindUseDescriptor(Descriptor);

  if UseID < 0 then begin
    if QWord(Length(FUses)) > High(UInt32) then
      raise ETopazRuntimeError.Create(Ord(recInvalidOperation), [], True);

    UseID := Length(FUses);
    SetLength(FUses, UseID + 1);
    FUses[UseID] := Descriptor;
  end;

  VirtualCode.Destination := UInt32(UseID);
  AState.AddVirtualCode(VirtualCode);
end;

procedure TTopazXEmitter.ExecuteUse(AUseID, AModuleID: UInt32;
  AImportScope: TObject);
var
  Descriptor: TTopazXUseDescriptor;
  Part: TTopazXUsePartDescriptor;
  I, J: SizeInt;
  ModuleName: UnicodeString;
begin
  if QWord(AUseID) >= QWord(Length(FUses)) then
    raise ETopazRuntimeError.Create(Ord(recInvalidOperation), [], True);

  Descriptor := FUses[AUseID];
  for I := 0 to High(Descriptor.Parts) do begin
    Part := Descriptor.Parts[I];
    ModuleName := '';
    for J := 0 to High(Part.Namespace) do begin
      if J > 0 then ModuleName += '.';
      ModuleName += Part.Namespace[J];
    end;
    try
      case Part.Kind of
        spkPackage:
          if not VM.ImportPackage(Part.Namespace[0], Part.Path) then
            raise ETopazRuntimeError.Create(recInvalidPackage,
              [Part.Namespace[0]], Part.Position);
        spkModule:
          if not VM.ImportModuleFromFile(Part.Namespace, Part.Path, AModuleID) then
            raise ETopazRuntimeError.Create(recModuleFileNotFound,
              [ModuleName, Part.Path], Part.Position);
        spkNormal:
          if not VM.ImportModuleFromPackage(Part.Namespace) then
            raise ETopazRuntimeError.Create(recModuleNotFound,
              [ModuleName], Part.Position);
      end;

      if Part.ImportAll or (Length(Part.Names) > 0) then begin
        if not VM.ImportModuleNames(Part.Namespace, Part.Names, Part.Aliases,
          AImportScope, Self, Part.ImportAll) then
          raise ETopazRuntimeError.Create(recModuleImportFailed,
            [ModuleName], Part.Position);
      end;
    except
      on E: ETopazRuntimeError do begin
        if (E.DocPos.FileName = '') and (E.DocPos.FileSource = '') then
          E.DocPos := Part.Position;
        raise;
      end;
    end;
  end;
end;

procedure TTopazXEmitter.InitTables;
begin
  FExpressionAnalysisTable[ekLiteral] := @AnalyzeLiteralExpression;
  FExpressionAnalysisTable[ekVarConst] := @AnalyzeVarConstExpression;
  FExpressionAnalysisTable[ekTypeDeclRange] := @AnalyzeRangeExpression;
  FExpressionAnalysisTable[ekSelf] := @AnalyzeSelfExpression;
  FExpressionAnalysisTable[ekVia] := @AnalyzeSelfExpression;
  FExpressionAnalysisTable[ekUnary] := @AnalyzeUnaryExpression;
  FExpressionAnalysisTable[ekBinary] := @AnalyzeBinaryExpression;
  FExpressionAnalysisTable[ekInlineIf] := @AnalyzeInlineIfExpression;
  FExpressionAnalysisTable[ekAssignment] := @AnalyzeAssignmentExpression;
  FExpressionAnalysisTable[ekComplexAssignment] := @AnalyzeComplexAssignmentExpression;
  FExpressionAnalysisTable[ekList] := @AnalyzeListExpression;
  FExpressionAnalysisTable[ekMap] := @AnalyzeMapExpression;
  FExpressionAnalysisTable[ekEnhancedString] := @AnalyzeEnhancedStringExpression;
  FExpressionAnalysisTable[ekCall] := @AnalyzeCallExpression;
  FExpressionAnalysisTable[ekRetrieve] := @AnalyzeRetrieveExpression;
  FExpressionAnalysisTable[ekRef] := @AnalyzeRefExpression;
  FExpressionAnalysisTable[ekEvent] := @AnalyzeEventExpression;

  FStatementAnalysisTable[skExpression] := @AnalyzeExpressionStatement;
  FStatementAnalysisTable[skPack] := @AnalyzePackStatement;
  FStatementAnalysisTable[skBlock] := @AnalyzeBlockAndSyncStatement;
  FStatementAnalysisTable[skSynchronized] := @AnalyzeBlockAndSyncStatement;
  FStatementAnalysisTable[skStop] := @AnalyzeReturnStatement;
  FStatementAnalysisTable[skExit] := @AnalyzeReturnStatement;
  FStatementAnalysisTable[skYield] := @AnalyzeYieldStatement;
  FStatementAnalysisTable[skIf] := @AnalyzeIfStatement;
  FStatementAnalysisTable[skCase] := @AnalyzeCaseStatement;
  FStatementAnalysisTable[skWhile] := @AnalyzeWhileStatement;
  FStatementAnalysisTable[skRepeat] := @AnalyzeRepeatStatement;
  FStatementAnalysisTable[skBreak] := @AnalyzeLoopControlStatement;
  FStatementAnalysisTable[skContinue] := @AnalyzeLoopControlStatement;
  FStatementAnalysisTable[skTryFinally] := @AnalyzeTryStatement;
  FStatementAnalysisTable[skTryExcept] := @AnalyzeTryStatement;
  FStatementAnalysisTable[skRaise] := @AnalyzeRaiseStatement;
  FStatementAnalysisTable[skForSimple] := @AnalyzeForStatement;
  FStatementAnalysisTable[skForeach] := @AnalyzeForStatement;
  FStatementAnalysisTable[skVarConstDecl] := @AnalyzeVarConstDeclStatement;
  FStatementAnalysisTable[skFuncDecl] := @AnalyzeFuncDeclStatement;
  FStatementAnalysisTable[skBasicTypeDecl] := @AnalyzeBasicTypeDeclStatement;
  FStatementAnalysisTable[skAttributeDecl] := @AnalyzeAttributeDeclStatement;
  FStatementAnalysisTable[skRecordUnionDecl] := @AnalyzeRecordUnionDeclStatement;
  FStatementAnalysisTable[skFeatureDecl] := @AnalyzeFeatureDeclStatement;
  FStatementAnalysisTable[skEnumDecl] := @AnalyzeEnumDeclStatement;
  FStatementAnalysisTable[skExtensionDecl] := @AnalyzeExtensionDeclStatement;
  FStatementAnalysisTable[skComponentDecl] := @AnalyzeComponentDeclStatement;
  FStatementAnalysisTable[skUse] := @AnalyzeUseDeclStatement;
end;

procedure TTopazXEmitter.OptimizeByteCode(var ACode: TTopazXRuntimeCode);
type
  TRegionInfo = record
    Finish: SizeInt;
    Base: SizeInt;
  end;
  TRegionStack = array of TRegionInfo;
var
  OriginalCode, OptimizedCode: TTopazXRuntimeCode;
  RegionBases: array of SizeInt;
  Regions: TRegionStack;
  Keep: array of Boolean;
  Positions: array of SizeInt;
  I, J, Target, TargetEnd, BodyStart, NewCount, Table: SizeInt;
  Region: TRegionInfo;
  Changed, Valid, RepeatPass: Boolean;
  Marks, Found: array of record
    Index: SizeInt;
    Line, Column, FileID: UInt32;
  end;

  function GetJumpTarget(const AIndex: SizeInt; out ATarget: SizeInt): Boolean;
  begin
    Result := False;
    ATarget := 0;
    if (AIndex < 0) or (AIndex >= Length(OriginalCode)) or
      (OriginalCode[AIndex].Source.Immediate >
        QWord(High(SizeInt) - RegionBases[AIndex])) then
      exit;

    ATarget := RegionBases[AIndex] +
      SizeInt(OriginalCode[AIndex].Source.Immediate);
    Result := ATarget <= Length(OriginalCode);
  end;

  procedure RemoveUnreachable;
  var
    IsTarget: array of Boolean;
    I, J: SizeInt;
    Removable: set of TTopazXVirtualInstruction;

    procedure Mark(AIndex: SizeInt);
    begin
      if (AIndex >= 0) and (AIndex <= High(IsTarget)) then
        IsTarget[AIndex] := True;
    end;

  begin
    Removable := [viJump];
    if FVM.OptimizationLevel >= tlO4 then
      Removable := Removable + [viMov, viStore, viNop, viReturn, viExit];

    IsTarget := nil;
    SetLength(IsTarget, Length(OriginalCode) + 1);
    for I := 0 to High(OriginalCode) do
      case OriginalCode[I].Instruction of
        viJump, viJumpF, viJumpT, viJumpNil:
          Mark(RegionBases[I] + SizeInt(OriginalCode[I].Source.Immediate));
        viPushSF:
          Mark(I + SizeInt(OriginalCode[I].Destination));
        viFuncImpl, viEventImpl: begin
          Mark(I + 1);
          Mark(I + 1 + SizeInt(OriginalCode[I].Source.Immediate));
        end;
        viLoopNative:
          Mark(RegionBases[I] + SizeInt(OriginalCode[I].Destination));
        viTryEnter: begin
          Mark(RegionBases[I] + SizeInt(OriginalCode[I].Destination));
          Mark(RegionBases[I] + SizeInt(OriginalCode[I].Source.First));
          Mark(RegionBases[I] + SizeInt(OriginalCode[I].Source.Second));
        end;
      end;

    for I := 0 to High(OriginalCode) do begin
      if not Keep[I] or (OriginalCode[I].Instruction <> viJump) then
        continue;
      J := I + 1;
      while J <= High(OriginalCode) do begin
        if IsTarget[J] or OriginalCode[J].HasBreakpoint then
          break;
        if Keep[J] then begin
          if not (OriginalCode[J].Instruction in Removable) then
            break;
          Keep[J] := False;
          Changed := True;
        end;
        Inc(J);
      end;
    end;
  end;

begin
  if FVM.OptimizationLevel = tlO0 then
    exit;

  Marks := nil;
  RepeatPass := FVM.OptimizationLevel >= tlO1;
  repeat
    Changed := False;
    Found := nil;
    OriginalCode := Copy(ACode, 0, Length(ACode));
    RegionBases := nil;
    Regions := nil;
    SetLength(RegionBases, Length(OriginalCode) + 1);
    SetLength(Keep, Length(OriginalCode));
    for I := 0 to High(Keep) do
      Keep[I] := True;

    // Function and event bodies are embedded but have their own jump origin.
    Valid := True;
    for I := 0 to High(OriginalCode) do begin
      while (Length(Regions) > 0) and
        (I > Regions[High(Regions)].Finish) do
        Delete(Regions, High(Regions), 1);

      if Length(Regions) > 0 then
        RegionBases[I] := Regions[High(Regions)].Base
      else
        RegionBases[I] := 0;

      if not (OriginalCode[I].Instruction in [viFuncImpl, viEventImpl]) then
        continue;

      if OriginalCode[I].Source.Immediate >
        QWord(Length(OriginalCode) - I - 1) then begin
        Valid := False;
        break;
      end;

      TargetEnd := I + SizeInt(OriginalCode[I].Source.Immediate);
      if TargetEnd > I then begin
        Region.Finish := TargetEnd;
        Region.Base := I + 1;
        SetLength(Regions, Length(Regions) + 1);
        Regions[High(Regions)] := Region;
      end;
    end;

    if not Valid then
      exit;

    for I := 0 to High(OriginalCode) do begin
      if OriginalCode[I].HasBreakpoint then
        continue;

      if (FVM.OptimizationLevel >= tlO1) and
        (OriginalCode[I].Instruction = viPos) then begin
        SetLength(Found, Length(Found) + 1);
        Found[High(Found)].Index := I;
        Found[High(Found)].Line := OriginalCode[I].Source.First;
        Found[High(Found)].Column := OriginalCode[I].Source.Second;
        Found[High(Found)].FileID := OriginalCode[I].Destination;
        Keep[I] := False;
        Changed := True;
        continue;
      end;

      if (FVM.OptimizationLevel >= tlO1) and
        (OriginalCode[I].Instruction = viNop) then begin
        Keep[I] := False;
        Changed := True;
        continue;
      end;

      if (FVM.OptimizationLevel >= tlO2) and
        (OriginalCode[I].Instruction = viMov) and
        (OriginalCode[I].Modes[msDestination] = rmRegister) and
        (OriginalCode[I].Modes[msFirstSource] = rmRegister) and
        (OriginalCode[I].Destination = OriginalCode[I].Source.First) and
        not OriginalCode[I].StoredAsArgument then begin
        Keep[I] := False;
        Changed := True;
        continue;
      end;

      if (FVM.OptimizationLevel >= tlO1) and
        (OriginalCode[I].Instruction in [viJump, viJumpF, viJumpT]) then begin
        if not GetJumpTarget(I, Target) then begin
          Valid := False;
          break;
        end;
        if Target = I + 1 then begin
          Keep[I] := False;
          Changed := True;
        end;
      end;
    end;

    if not Valid then
      exit;

    if FVM.OptimizationLevel >= tlO1 then
      for I := 0 to High(OriginalCode) do
        if ((OriginalCode[I].Instruction = viJump) or
          ((FVM.OptimizationLevel >= tlO3) and
          (OriginalCode[I].Instruction in [viJumpF, viJumpT, viJumpNil]))) and
          GetJumpTarget(I, Target) then
          while (Target > I) and (Target < Length(OriginalCode)) and
            (RegionBases[Target] = RegionBases[I]) and
            (OriginalCode[Target].Instruction = viJump) and
            not OriginalCode[Target].HasBreakpoint do begin
            if not GetJumpTarget(Target, TargetEnd) then begin
              Valid := False;
              break;
            end;
            if TargetEnd = Target then
              break;
            Target := TargetEnd;
            OriginalCode[I].Source.Immediate :=
              QWord(Target - RegionBases[I]);
            Changed := True;
          end;

    if not Valid then
      exit;

    if FVM.OptimizationLevel >= tlO3 then
      RemoveUnreachable;

    SetLength(Positions, Length(OriginalCode) + 1);
    NewCount := 0;
    for I := 0 to High(OriginalCode) do begin
      Positions[I] := NewCount;
      if Keep[I] then
        Inc(NewCount);
    end;
    Positions[Length(OriginalCode)] := NewCount;

    SetLength(OptimizedCode, NewCount);
    J := 0;
    for I := 0 to High(OriginalCode) do
      if Keep[I] then begin
        OptimizedCode[J] := OriginalCode[I];

        case OptimizedCode[J].Instruction of
          viJump, viJumpF, viJumpT, viJumpNil: begin
            if not GetJumpTarget(I, Target) then begin
              Valid := False;
              break;
            end;
            OptimizedCode[J].Source.Immediate :=
              QWord(Positions[Target] - Positions[RegionBases[I]]);
          end;
          viPushSF: begin
            if (OriginalCode[I].Destination >
              QWord(Length(OriginalCode) - I)) then begin
              Valid := False;
              break;
            end;
            Target := I + SizeInt(OriginalCode[I].Destination);
            OptimizedCode[J].Destination :=
              UInt32(Positions[Target] - Positions[I]);
          end;
          viFuncImpl, viEventImpl: begin
            BodyStart := I + 1;
            if OriginalCode[I].Source.Immediate >
              QWord(Length(OriginalCode) - BodyStart) then begin
              Valid := False;
              break;
            end;
            TargetEnd := BodyStart +
              SizeInt(OriginalCode[I].Source.Immediate);
            OptimizedCode[J].Source.Immediate :=
              QWord(Positions[TargetEnd] - Positions[BodyStart]);
          end;
          viLoopNative: begin
            if OriginalCode[I].Destination >
              QWord(Length(OriginalCode) - RegionBases[I]) then begin
              Valid := False;
              break;
            end;
            Target := RegionBases[I] +
              SizeInt(OriginalCode[I].Destination);
            OptimizedCode[J].Destination :=
              UInt32(Positions[Target] - Positions[RegionBases[I]]);
          end;
          viTryEnter: begin
            if OriginalCode[I].Destination >
              QWord(Length(OriginalCode) - RegionBases[I]) then begin
              Valid := False;
              break;
            end;
            Target := RegionBases[I] +
              SizeInt(OriginalCode[I].Destination);
            OptimizedCode[J].Destination :=
              UInt32(Positions[Target] - Positions[RegionBases[I]]);

            if OriginalCode[I].Source.First > 0 then begin
              if OriginalCode[I].Source.First >
                QWord(Length(OriginalCode) - RegionBases[I]) then begin
                Valid := False;
                break;
              end;
              Target := RegionBases[I] +
                SizeInt(OriginalCode[I].Source.First);
              OptimizedCode[J].Source.First :=
                UInt32(Positions[Target] - Positions[RegionBases[I]]);
            end;

            if OriginalCode[I].Source.Second >
              QWord(Length(OriginalCode) - RegionBases[I]) then begin
              Valid := False;
              break;
            end;
            Target := RegionBases[I] +
              SizeInt(OriginalCode[I].Source.Second);
            OptimizedCode[J].Source.Second :=
              UInt32(Positions[Target] - Positions[RegionBases[I]]);
          end;
        end;
        Inc(J);
      end;

    if not Valid then
      exit;

    for I := 0 to High(Marks) do
      Marks[I].Index := Positions[Marks[I].Index];
    for I := 0 to High(Found) do begin
      Found[I].Index := Positions[Found[I].Index];
      J := Length(Marks);
      while (J > 0) and (Marks[J - 1].Index > Found[I].Index) do
        Dec(J);
      Insert(Found[I], Marks, J);
    end;

    ACode := OptimizedCode;

    if Length(Marks) > 0 then begin
      if not RepeatPass or not Changed then begin
        Table := Length(FPositionTables);
        SetLength(FPositionTables, Table + 1);
        FPositionTables[Table].Code := Copy(ACode, 0, Length(ACode));
        SetLength(FPositionTables[Table].Marks, Length(Marks));
        for I := 0 to High(Marks) do begin
          FPositionTables[Table].Marks[I].Index := Marks[I].Index;
          FPositionTables[Table].Marks[I].Line := Marks[I].Line;
          FPositionTables[Table].Marks[I].Column := Marks[I].Column;
          FPositionTables[Table].Marks[I].FileID := Marks[I].FileID;
        end;
      end;
    end;

    if not RepeatPass then
      break;
  until not Changed;
end;

function TTopazXEmitter.SourceFileID(const APos: TTopazSourcePosition): UInt32;
var
  I: SizeInt;
begin
  for I := High(FSourceFiles) downto 0 do
    if (FSourceFiles[I].FileName = APos.FileName) and
       (FSourceFiles[I].FileSource = APos.FileSource) then
      exit(I);

  Result := Length(FSourceFiles);
  SetLength(FSourceFiles, Result + 1);
  FSourceFiles[Result] := APos;
end;

function TTopazXEmitter.FindSourcePosition(const ACode: TTopazXRuntimeCode;
  AIndex: SizeInt; out APos: TTopazSourcePosition): Boolean;
var
  Table, Start, I, Wanted, Line, Column, FileID: SizeInt;

  function SameInstruction(const A, B: TTopazXVirtualCode): Boolean;
  var
    Left, Right: TTopazXVirtualCode;
  begin
    Left := A;
    Right := B;
    Left.HasBreakpoint := False;
    Right.HasBreakpoint := False;
    Result := (Left.Code[0] = Right.Code[0]) and (Left.Code[1] = Right.Code[1]);
  end;

  function IsWholeChunk(const AFull: TTopazXRuntimeCode; AStart: SizeInt): Boolean;
  begin
    if AStart = 0 then
      exit(Length(AFull) = Length(ACode));
    Result := (AFull[AStart - 1].Instruction in [viFuncImpl, viEventImpl]) and
      (AFull[AStart - 1].Source.Immediate = QWord(Length(ACode)));
  end;

  function MatchesAt(const AFull: TTopazXRuntimeCode; AStart: SizeInt): Boolean;
  var
    K: SizeInt;
  begin
    for K := 0 to High(ACode) do
      if not SameInstruction(AFull[AStart + K], ACode[K]) then
        exit(False);
    Result := True;
  end;

begin
  Result := False;
  APos := TTopazSourcePosition.Empty;
  if (AIndex < 0) or (AIndex >= Length(ACode)) then
    exit;

  Line := 0;
  Column := 0;
  FileID := -1;
  for Table := 0 to High(FPositionTables) do
    for Start := 0 to Length(FPositionTables[Table].Code) - Length(ACode) do begin
      if not IsWholeChunk(FPositionTables[Table].Code, Start) or
         not MatchesAt(FPositionTables[Table].Code, Start) then
        continue;

      Wanted := -1;
      for I := High(FPositionTables[Table].Marks) downto 0 do
        if FPositionTables[Table].Marks[I].Index <= Start + AIndex then begin
          if FPositionTables[Table].Marks[I].Index >= Start then
            Wanted := I;
          break;
        end;
      if Wanted < 0 then
        continue;

      if (FileID >= 0) and
         ((Line <> SizeInt(FPositionTables[Table].Marks[Wanted].Line)) or
          (Column <> SizeInt(FPositionTables[Table].Marks[Wanted].Column)) or
          (FileID <> SizeInt(FPositionTables[Table].Marks[Wanted].FileID))) then
        exit;
      Line := FPositionTables[Table].Marks[Wanted].Line;
      Column := FPositionTables[Table].Marks[Wanted].Column;
      FileID := FPositionTables[Table].Marks[Wanted].FileID;
    end;

  if FileID < 0 then
    exit;

  APos := FSourceFiles[FileID];
  APos.Line := Line;
  APos.Column := Column;
  Result := True;
end;

constructor TTopazXEmitter.Create(AVM: TTopazVirtualMachineBase);
begin
  inherited Create;

  FVM := AVM;
  FNames := TTopazXEmitterNames.Create();
  FModuleLocalsStacks := TTopazXEmitterLocalsStackSnapshots.Create();
  InitInternalNames;
  InitTables;
end;

function TTopazXEmitter.KernelSymbol(AHash, AModuleID: UInt32): TObject;
var
  Machine: TTopazXVirtualMachine;
  Module: TTopazXModule;
  Symbol: TTopazXAnyVariable;
begin
  Result := nil;
  Machine := TTopazXVirtualMachine(FVM);
  if not Machine.Modules.FindOnly(AModuleID, Module) then
    exit;
  Symbol := nil;
  if Assigned(Module.MainFrame) and
     Module.MainFrame.Chunk.Locals.Find(AHash, Symbol) then
    exit(Symbol);
  if Module.Globals.FindOnly(AHash, Symbol) then
    exit(Symbol);
  if Assigned(Module.MainFrame) and
     Assigned(Module.MainFrame.ImportedGlobals) and
     Module.MainFrame.ImportedGlobals.FindOnly(AHash, Symbol) then
    exit(Symbol);
  if Module.ImportedGlobals.FindOnly(AHash, Symbol) then
    exit(Symbol);
end;

function TTopazXEmitter.KernelConstant(const AName: TTopazSourceString;
  AModuleID: UInt32): Pointer;
var
  Symbol: TObject;
begin
  Result := nil;
  Symbol := KernelSymbol(Hash(TopazUpperCase(AName)), AModuleID);
  if Symbol is TTopazXConstant then
    Result := TTopazXConstant(Symbol).Value;
end;

function TTopazXEmitter.KernelFunction(const AName: TTopazSourceString;
  AModuleID: UInt32; out ADeclaration: TTopazFuncDeclStatement;
  out ADeclarationModule: UInt32; out AIntrinsic: UnicodeString): Boolean;
var
  Symbol, Candidate: TObject;
  NameHash: UInt32;
  I: SizeInt;
begin
  Result := False;
  ADeclaration := nil;
  ADeclarationModule := 0;
  AIntrinsic := '';
  NameHash := Hash(TopazUpperCase(AName));
  Symbol := KernelSymbol(NameHash, AModuleID);
  if not (Symbol is TTopazXFunction) or
     (TTopazXFunction(Symbol).Overloads.Count <> 1) then
    exit;
  Candidate := KernelSymbol(NameHash, Hash('CORE.MATH'));
  if Candidate = Symbol then begin
    AIntrinsic := TopazUpperCase(AName);
    exit(True);
  end;
  for I := High(FKernelHelpers) downto 0 do
    if (FKernelHelpers[I].NameHash = NameHash) and
       (KernelSymbol(NameHash, FKernelHelpers[I].Module) = Symbol) then begin
      ADeclaration := FKernelHelpers[I].Declaration;
      ADeclarationModule := FKernelHelpers[I].Module;
      exit(True);
    end;
end;

procedure TTopazXEmitter.RegisterKernelHelper(
  ADeclaration: TTopazFuncDeclStatement; AModuleID: UInt32);
var
  NameHash: UInt32;
  I: SizeInt;
begin
  NameHash := Hash(TopazUpperCase(ADeclaration.Name.Term));
  for I := High(FKernelHelpers) downto 0 do
    if (FKernelHelpers[I].Module = AModuleID) and
       (FKernelHelpers[I].NameHash = NameHash) then begin
      if FKernelHelpers[I].Adopted and
         (FKernelHelpers[I].Declaration <> ADeclaration) then
        FKernelHelpers[I].Declaration.Free;
      Delete(FKernelHelpers, I, 1);
    end;
  SetLength(FKernelHelpers, Length(FKernelHelpers) + 1);
  FKernelHelpers[High(FKernelHelpers)].Module := AModuleID;
  FKernelHelpers[High(FKernelHelpers)].NameHash := NameHash;
  FKernelHelpers[High(FKernelHelpers)].Declaration := ADeclaration;
  FKernelHelpers[High(FKernelHelpers)].Adopted := False;
end;

procedure TTopazXEmitter.AdoptKernelHelpers(AStatements: TTopazStatements);
var
  I, J: SizeInt;
  Found: Boolean;
begin
  for I := High(FKernelHelpers) downto 0 do begin
    if FKernelHelpers[I].Adopted then
      continue;
    Found := False;
    if Assigned(AStatements) then
      for J := 0 to AStatements.Count - 1 do
        if AStatements[J] = TTopazStatement(FKernelHelpers[I].Declaration) then begin
          Found := True;
          break;
        end;
    if Found then begin
      AStatements.Remove(FKernelHelpers[I].Declaration, False);
      FKernelHelpers[I].Adopted := True;
    end else
      Delete(FKernelHelpers, I, 1);
  end;
end;

destructor TTopazXEmitter.Destroy;
var
  I: SizeInt;
begin
  for I := 0 to High(FKernelHelpers) do
    if FKernelHelpers[I].Adopted then
      FKernelHelpers[I].Declaration.Free;
  FKernelHelpers := nil;
  for I := Low(FAttributeTemplates) to High(FAttributeTemplates) do
    FAttributeTemplates[I].Free;
  FAttributeTemplates := nil;
  for I := Low(FStoredStrings) to High(FStoredStrings) do
    Dispose(FStoredStrings[I]);
  FStoredStrings := nil;
  FModuleLocalsStacks.Free;
  FUses := nil;
  FNames.Free;

  inherited Destroy;
end;

procedure TTopazXEmitter.Emit(AStatement: TTopazStatement; out
  ACode: TTopazXRuntimeCode; AModuleID: UInt32);
var
  NewState: TTopazXEmitterState;
  LocalsSnapshot: TTopazXEmitterLocalsStackSnapshot = nil;
begin
  ACode := nil;

  NewState.Init(Self);
  NewState.ModuleID := AModuleID;

  if FModuleLocalsStacks.FindOnly(AModuleID, LocalsSnapshot) then
    NewState.LocalsStack := LocalsSnapshot;

  AnalyzeStatement(AStatement, NewState);
  OptimizeByteCode(NewState.Code);

  FModuleLocalsStacks[AModuleID] := NewState.LocalsStack;

  ACode := NewState.Code;
end;

procedure TTopazXEmitter.EmitRecordMember(AStatement: TTopazStatement; out
  ACode: TTopazXRuntimeCode; AModuleID: UInt32);
var
  NewState: TTopazXEmitterState;
  LocalsSnapshot: TTopazXEmitterLocalsStackSnapshot = nil;
begin
  ACode := nil;

  NewState.Init(Self);
  NewState.ModuleID := AModuleID;

  if FModuleLocalsStacks.FindOnly(AModuleID, LocalsSnapshot) then
    NewState.LocalsStack := LocalsSnapshot;

  NewState.PushStackFrame;
  AnalyzeStatement(AStatement, NewState);
  OptimizeByteCode(NewState.Code);

  ACode := NewState.Code;
end;

function TTopazXEmitter.GetName(AHash: UInt32): TTopazSourceString;
begin
  if not FNames.FindOnly(AHash, Result) then
    Result := '$' {%H-}+ IntToHex(AHash);
end;

function TTopazXEmitter.AddViaFeature(AHash: UInt32): UInt16;
var
  I: SizeInt;
begin
  for I := Low(FViaFeatures) to High(FViaFeatures) do
    if FViaFeatures[I] = AHash then
      exit(I);
  SetLength(FViaFeatures, Length(FViaFeatures) + 1);
  FViaFeatures[High(FViaFeatures)] := AHash;
  Result := High(FViaFeatures);
end;

function TTopazXEmitter.ViaFeatureHash(AIndex: UInt16): UInt32;
begin
  Result := FViaFeatures[AIndex];
end;

initialization
  SetExceptionMask(GetExceptionMask + [exZeroDivide, exOverflow, exUnderflow,
    exPrecision, exInvalidOp]);
  SetPrecisionMode(pmDouble);

  InitBuiltInTypes;

  ReturnNilIfGrowHeapFails := True;

finalization
  BuildInTypes.Free;

end.
