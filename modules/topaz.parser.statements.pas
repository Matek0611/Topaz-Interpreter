{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Specialized Statements
}

unit Topaz.Parser.Statements;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, Topaz.ByteCode.Types, Topaz.SourceUtils, Topaz.FastContainers,
  Topaz.Parser.Common;

type

  { TTopazErrorStatement }

  TTopazErrorStatement = class(TTopazStatement)
  public
    function AsString: TTopazSourceString; override;
    function Clone: TTopazErrorStatement; override;
  end;

  { TTopazExpressionStatement }

  TTopazExpressionStatement = class(TTopazStatement)
  protected
    FExpression: TTopazExpression;
  public
    constructor Create(const AExpr: TTopazExpression); reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExpressionStatement; override;

    property Expression: TTopazExpression read FExpression write FExpression;
  end;

  { TTopazVarConstDeclStatement }

  TTopazVarConstDeclStatement = class(TTopazStatement)
  protected
    FName: TTopazSourceToken;
    FIsConst: Boolean;
    FExpression, FTyp: TTopazExpression;
  public
    constructor Create(const AName: TTopazSourceToken; const AType,
      AExpr: TTopazExpression; const AIsConst: Boolean); reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazVarConstDeclStatement; override;

    property Expression: TTopazExpression read FExpression write FExpression;
    property IsConst: Boolean read FIsConst write FIsConst;
    property Name: TTopazSourceToken read FName write FName;
    property Typ: TTopazExpression read FTyp write FTyp;
  end;

  { TTopazFunctionPrototypeDeclParam }

  TTopazFunctionPrototypeDeclParam = class
  private
    FDefaultValue: TTopazExpression;
    FName: TTopazSourceToken;
    FParamRefType: TTopazFunctionPrototypeParamRefType;
    FParamXType: TTopazExpression;
  public
    constructor Create(AName: TTopazSourceToken; AXType: TTopazExpression;
      ARefType: TTopazFunctionPrototypeParamRefType; ADefaultValue: TTopazExpression);
    destructor Destroy; override;

    function Clone: TTopazFunctionPrototypeDeclParam;

    property Name: TTopazSourceToken read FName;
    property ParamXType: TTopazExpression read FParamXType;
    property ParamRefType: TTopazFunctionPrototypeParamRefType read FParamRefType;
    property DefaultValue: TTopazExpression read FDefaultValue;
  end;

  TTopazFunctionPrototypeDeclParams = class(specialize TTopazObjectList<TTopazFunctionPrototypeDeclParam>);

  { TTopazFunctionPrototypeDecl }

  TTopazFunctionPrototypeDecl = class
  private
    FFlags: TTopazFunctionPrototypeFlags;
    FParams: TTopazFunctionPrototypeDeclParams;
    FReturnType: TTopazExpression;
  public
    constructor Create;
    destructor Destroy; override;

    procedure Assign(AFrom: TTopazFunctionPrototypeDecl);

    property ReturnType: TTopazExpression read FReturnType write FReturnType;
    property Params: TTopazFunctionPrototypeDeclParams read FParams;
    property Flags: TTopazFunctionPrototypeFlags read FFlags write FFlags;
  end;

  { TTopazFuncDeclStatement }

  TTopazFuncDeclStatement = class(TTopazStatement)
  private
    FBody: TTopazStatement;
    FPrototype: TTopazFunctionPrototypeDecl;
    FNativeCode: TBytes;
    FAsmListing: UnicodeString;
  protected
    FName: TTopazSourceToken;
  public
    constructor Create(const AName: TTopazSourceToken); reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazFuncDeclStatement; override;

    property Name: TTopazSourceToken read FName write FName;
    property Prototype: TTopazFunctionPrototypeDecl read FPrototype write FPrototype;
    property Body: TTopazStatement read FBody write FBody;
    property NativeCode: TBytes read FNativeCode write FNativeCode;
    property AsmListing: UnicodeString read FAsmListing write FAsmListing;
  end;

  TTopazVarConstDeclStatements = specialize TTopazObjectList<TTopazVarConstDeclStatement>;
  TTopazFuncDeclStatements = specialize TTopazObjectList<TTopazFuncDeclStatement>;

  TTopazAttributeDeclStatement = class(TTopazStatement)
  private
    FName: TTopazSourceToken;
    FTargets: TTopazElementAttributeTargets;
    FFields: TTopazVarConstDeclStatements;
    FProperties: TTopazStatements;
    FRepeatable: Boolean;
  public
    constructor Create(const AName: TTopazSourceToken); reintroduce;
    destructor Destroy; override;
    function AsString: TTopazSourceString; override;
    function Clone: TTopazStatement; override;
    property Name: TTopazSourceToken read FName;
    property Targets: TTopazElementAttributeTargets read FTargets write FTargets;
    property Fields: TTopazVarConstDeclStatements read FFields;
    property Properties: TTopazStatements read FProperties;
    property Repeatable: Boolean read FRepeatable write FRepeatable;
  end;

  { TTopazBasicTypeDeclStatement }

  TTopazBasicTypeDeclStatement = class(TTopazStatement)
  private
    FBaseType: TTopazExpression;
    FName: TTopazSourceToken;
  public
    constructor Create(const AName: TTopazSourceToken; ABaseType: TTopazExpression); reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazStatement; override;

    property Name: TTopazSourceToken read FName write FName;
    property BaseType: TTopazExpression read FBaseType write FBaseType;
  end;

  TTopazRecordUnionDeclStatement = class;

  { TTopazRecordUnionDeclStatementField }

  TTopazRecordUnionDeclStatementField = class
  public
    constructor Create(AName: TTopazSourceToken; ATyp: TTopazExpression;
      ACount: UInt32);
    constructor Create(AName: TTopazSourceToken;
      ASub: TTopazRecordUnionDeclStatement; ACount: UInt32);
    destructor Destroy; override;

    function Clone: TTopazRecordUnionDeclStatementField;
  public
    Name: TTopazSourceToken;
    Count: UInt32;
    Decl: record
      case HasSubDecl: Boolean of
        False: (Typ: TTopazExpression);
        True: (SubDecl: TTopazRecordUnionDeclStatement);
    end;
  end;

  TTopazRecordUnionDeclStatementFields = class(specialize TTopazObjectList<TTopazRecordUnionDeclStatementField>);

  { TTopazRecordUnionDeclStatement }

  TTopazRecordUnionDeclStatement = class(TTopazStatement)
  private
    FFinalizer: TTopazStatement;
    FInitializer: TTopazStatement;
    FIsUnion: Boolean;
    FName: TTopazSourceToken;
    FFields: TTopazRecordUnionDeclStatementFields;
  public
    constructor Create(const AName: TTopazSourceToken; const AIsUnion: Boolean); reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazStatement; override;

    property Name: TTopazSourceToken read FName;
    property IsUnion: Boolean read FIsUnion;
    property Fields: TTopazRecordUnionDeclStatementFields read FFields;
    property Initializer: TTopazStatement read FInitializer write FInitializer;
    property Finalizer: TTopazStatement read FFinalizer write FFinalizer;
  end;

  { TTopazPropertyDeclStatement }

  TTopazPropertyDeclStatement = class(TTopazStatement)
  protected
    FGetter: TTopazStatement;
    FSetter: TTopazStatement;
    FName: TTopazSourceToken;
    FParams: TTopazSourceTokenPairs;
    FTyp: TTopazExpression;
  public
    constructor Create(const AName: TTopazSourceToken; AType: TTopazExpression;
      AGetter, ASetter: TTopazStatement); reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazStatement; override;

    property Name: TTopazSourceToken read FName write FName;
    property Typ: TTopazExpression read FTyp write FTyp;
    property Getter: TTopazStatement read FGetter write FGetter;
    property Setter: TTopazStatement read FSetter write FSetter;
    property Params: TTopazSourceTokenPairs read FParams write FParams;
  end;

  TTopazPropertyDeclStatements = class(specialize TTopazObjectList<TTopazPropertyDeclStatement>);

  { TTopazEnumDeclStatement }

  TTopazEnumDeclStatement = class(TTopazStatement)
  protected
    FName: TTopazSourceToken;
  public
    Names: array of TTopazSourceToken;
    Values: array of Int64;
    constructor Create(const AName: TTopazSourceToken); reintroduce;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazStatement; override;

    property Name: TTopazSourceToken read FName write FName;
  end;

  { TTopazExtensionDeclStatement }

  TTopazExtensionDeclStatement = class(TTopazStatement)
  private
    FMethod: TTopazStatement;
  protected
    FTypeName: TTopazSourceToken;
  public
    constructor Create(const ATypeName: TTopazSourceToken; AMethod: TTopazStatement); reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazStatement; override;

    property TypeName: TTopazSourceToken read FTypeName;
    property Method: TTopazStatement read FMethod;
  end;

  { TTopazFeatureDeclStatement }

  TTopazFeatureDeclStatement = class(TTopazStatement)
  private
    FMethods: TTopazStatements;
    FUsingFields: TTopazStatements;
    FProperties: TTopazStatements;
  protected
    FName: TTopazSourceToken;
  public
    constructor Create(const AName: TTopazSourceToken; AUsingFields, AMethods: TTopazStatements;
      AProperties: TTopazStatements = nil); reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazStatement; override;

    property Name: TTopazSourceToken read FName write FName;
    property UsingFields: TTopazStatements read FUsingFields;
    property Methods: TTopazStatements read FMethods;
    property Properties: TTopazStatements read FProperties;
  end;

  { TTopazComponentDeclStatement }

  TTopazComponentDeclStatement = class(TTopazStatement)
  private
    FDefaultConstructor: TTopazStatement;
    FDefaultDestructor: TTopazStatement;
    FFields: TTopazStatements;
    FMethods: TTopazStatements;
    FFeatures: TTopazExpressions;
    FProperties: TTopazStatements;
  protected
    FName: TTopazSourceToken;
  public
    ViaFeatures, ViaMembers: array of TTopazSourceToken;
    constructor Create(const AName: TTopazSourceToken;
      AFeatures: TTopazExpressions;
      AFields, AMethods, AProperties: TTopazStatements;
      AConstructor, ADestructor: TTopazStatement); reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazStatement; override;

    property Name: TTopazSourceToken read FName write FName;
    property Features: TTopazExpressions read FFeatures;
    property Fields: TTopazStatements read FFields;
    property Methods: TTopazStatements read FMethods;
    property Properties: TTopazStatements read FProperties;
    property DefaultConstructor: TTopazStatement read FDefaultConstructor;
    property DefaultDestructor: TTopazStatement read FDefaultDestructor;
  end;

  { TTopazBlockStatement }

  TTopazBlockStatement = class(TTopazStatement)
  protected
    FStmts: TTopazStatements;
  public
    constructor Create(const AStmts: TTopazStatements); virtual; reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazBlockStatement; override;

    property Statements: TTopazStatements read FStmts write FStmts;
  end;

  { TTopazSynchronizedBlockStatement }

  TTopazSynchronizedBlockStatement = class(TTopazBlockStatement)
  public
    constructor Create(const AStmts: TTopazStatements); override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazBlockStatement; override;
  end;

  { TTopazPackStatement }

  TTopazPackStatement = class(TTopazBlockStatement)
  public
    constructor Create(const AStmts: TTopazStatements); override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazPackStatement; override;
  end;

  { TTopazIfStatement }

  TTopazIfStatement = class(TTopazStatement)
  protected
    FCondition: TTopazExpression;
    FElseBranch: TTopazStatement;
    FTrueBranch: TTopazStatement;
  public
    constructor Create(const ACondition: TTopazExpression; const ATrue: TTopazStatement;
      const AElse: TTopazStatement = nil); reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazIfStatement; override;

    property Condition: TTopazExpression read FCondition;
    property TrueBranch: TTopazStatement read FTrueBranch;
    property ElseBranch: TTopazStatement read FElseBranch;
  end;

  { TTopazWhileStatement }

  TTopazWhileStatement = class(TTopazStatement)
  protected
    FCondition: TTopazExpression;
    FBody: TTopazStatement;
  public
    constructor Create(const ACondition: TTopazExpression; const ABody: TTopazStatement); reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazWhileStatement; override;

    property Condition: TTopazExpression read FCondition;
    property Body: TTopazStatement read FBody;
  end;

  { TTopazRepeatStatement }

  TTopazRepeatStatement = class(TTopazStatement)
  private
    FBody: TTopazBlockStatement;
    FCondition: TTopazExpression;
  public
    constructor Create(ACondition: TTopazExpression;
      ABody: TTopazBlockStatement); reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazRepeatStatement; override;

    property Condition: TTopazExpression read FCondition;
    property Body: TTopazBlockStatement read FBody;
  end;

  { TTopazTryExceptionHandler }

  TTopazTryExceptionHandler = class
  private
    FTypes: TTopazExpressions;
    FBody: TTopazBlockStatement;
  public
    constructor Create(ATypes: TTopazExpressions; ABody: TTopazBlockStatement);
    destructor Destroy; override;

    function Clone: TTopazTryExceptionHandler;

    property Types: TTopazExpressions read FTypes;
    property Body: TTopazBlockStatement read FBody;
  end;

  TTopazTryExceptionHandlers = specialize TTopazObjectList<TTopazTryExceptionHandler>;

  { TTopazTryStatement }

  TTopazTryStatement = class(TTopazStatement)
  private
    FBody: TTopazBlockStatement;
    FHandlers: TTopazTryExceptionHandlers;
    FFinallyBody: TTopazBlockStatement;
  public
    constructor Create(ABody: TTopazBlockStatement;
      AHandlers: TTopazTryExceptionHandlers;
      AFinallyBody: TTopazBlockStatement); reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazTryStatement; override;

    property Body: TTopazBlockStatement read FBody;
    property Handlers: TTopazTryExceptionHandlers read FHandlers;
    property FinallyBody: TTopazBlockStatement read FFinallyBody;
  end;

  { TTopazRaiseStatement }

  TTopazRaiseStatement = class(TTopazStatement)
  private
    FExpression: TTopazExpression;
  public
    constructor Create(AExpression: TTopazExpression); reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazRaiseStatement; override;

    property Expression: TTopazExpression read FExpression;
  end;

  { TTopazLoopControlStatement }

  TTopazLoopControlStatement = class(TTopazStatement)
  private
    FCondition: TTopazExpression;
    FToken: TTopazSourceToken;
    FLevels: SizeInt;
  public
    constructor Create(const AToken: TTopazSourceToken; const ACondition: TTopazExpression); reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazLoopControlStatement; override;

    property Token: TTopazSourceToken read FToken;
    property Condition: TTopazExpression read FCondition;
    property Levels: SizeInt read FLevels write FLevels;
  end;

  TTopazBreakExitType = (betDefault, betAll, betParam);

  { TTopazBreakStatement }

  TTopazBreakStatement = class(TTopazLoopControlStatement)
  private
    FExitParam: TTopazExpression;
    FExitType: TTopazBreakExitType;
    FLoopDepth: SizeInt;
  public
    constructor Create(const AToken: TTopazSourceToken;
      const ACondition, AExitParam: TTopazExpression;
      const AExitType: TTopazBreakExitType);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazBreakStatement; override;

    property ExitParam: TTopazExpression read FExitParam;
    property ExitType: TTopazBreakExitType read FExitType;
    property LoopDepth: SizeInt read FLoopDepth write FLoopDepth;
  end;

  { TTopazContinueStatement }

  TTopazContinueStatement = class(TTopazLoopControlStatement)
  public
    constructor Create(const AToken: TTopazSourceToken;
      const ACondition: TTopazExpression);

    function AsString: TTopazSourceString; override;
    function Clone: TTopazContinueStatement; override;
  end;

  ETopazBreakControl = class(ETopazException);
  ETopazContinueControl = class(ETopazException);

  { ETopazBreakWithParamControl }

  ETopazBreakWithParamControl = class(ETopazException)
  private
    FLoopsLeft: SizeInt;
  public
    constructor Create(const AMsg: string; const ALoopsLeft: SizeInt);

    property LoopsLeft: SizeInt read FLoopsLeft;
  end;

  { TTopazAssemblyStatement }

  TTopazAssemblyStatement = class(TTopazStatement)
  private
    FFileName: TTopazExpression;
    //FInstructions: TTopazAssemblyInstructions;
  public
    constructor Create(const AFileName: TTopazExpression);
    //constructor Create(const AInstructions: TTopazAssemblyInstructions);
    destructor Destroy; override;

    function IsExternal: Boolean; inline;
    function AsString: TTopazSourceString; override;
    function Clone: TTopazAssemblyStatement; override;

    property FileName: TTopazExpression read FFileName;
    //property Instructions: TTopazAssemblyInstructions read FInstructions;
  end;

  { TTopazYieldStatement }

  TTopazYieldStatement = class(TTopazStatement)
  private
    FExpression: TTopazExpression;
  public
    constructor Create(AExpression: TTopazExpression); reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazYieldStatement; override;

    property Expression: TTopazExpression read FExpression;
  end;

  { TTopazExitStatement }

  TTopazExitStatement = class(TTopazStatement)
  protected
    FCodeExpression: TTopazExpression;
  public
    constructor Create(const ACode: TTopazExpression); reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExitStatement; override;

    property CodeExpression: TTopazExpression read FCodeExpression write FCodeExpression;
  end;

  { TTopazProgramExitStatement }

  TTopazProgramExitStatement = class(TTopazExitStatement)
  public
    constructor Create(const ACode: TTopazExpression); reintroduce;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExitStatement; override;
  end;

  TTopazUseStatementPartKind = (
    spkNormal, spkPackage, spkModule
  );

  TTopazUseStatementPart = class;

  { TTopazUseStatementPart }

  TTopazUseStatementPart = class(TInterfacedObject, specialize ITopazClonable<TTopazUseStatementPart>)
  private
    FElements: TTopazSourceTokenPairs;
    FKind: TTopazUseStatementPartKind;
    FNamespace: TTopazSourceTokenList;
    FNamespaceAlias: TTopazSourceString;
    FPath: TTopazSourceString;
  public
    constructor Create;
    destructor Destroy; override;

    function Clone: TTopazUseStatementPart;

    property Kind: TTopazUseStatementPartKind read FKind write FKind;
    property Namespace: TTopazSourceTokenList read FNamespace write FNamespace;
    property NamespaceAlias: TTopazSourceString read FNamespaceAlias write FNamespaceAlias;
    property Path: TTopazSourceString read FPath write FPath;
    property Elements: TTopazSourceTokenPairs read FElements;
  end;

  TTopazUseStatementParts = specialize TTopazObjectList<TTopazUseStatementPart>;

  { TTopazUseStatement }

  TTopazUseStatement = class(TTopazStatement)
  private
    FParts: TTopazUseStatementParts;
  public
    constructor Create; reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazUseStatement; override;

    function AddPart: TTopazUseStatementPart;

    property Parts: TTopazUseStatementParts read FParts;
  end;

  { TTopazWithStatement }

  TTopazWithStatement = class(TTopazStatement)
  private
    FBody: TTopazStatement;
    FElements: TTopazExpression;
  public
    constructor Create(AElements: TTopazExpression; ABody: TTopazStatement); reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazWithStatement; override;

    property Elements: TTopazExpression read FElements write FElements;
    property Body: TTopazStatement read FBody write FBody;
  end;

  TTopazCaseStatementPart = class;

  { TTopazCaseStatementPart }

  TTopazCaseStatementPart = class(TInterfacedObject, specialize ITopazClonable<TTopazCaseStatementPart>)
  private
    FConditions: TTopazExpression;
    FStatement: TTopazStatement;
  public
    constructor Create(AConditions: TTopazExpression; AStatement: TTopazStatement);
    destructor Destroy; override;

    function Clone: TTopazCaseStatementPart;

    property Conditions: TTopazExpression read FConditions write FConditions;
    property Statement: TTopazStatement read FStatement write FStatement;
  end;

  TTopazCaseStatementParts = class(specialize TTopazObjectList<TTopazCaseStatementPart>);

  { TTopazCaseStatement }

  TTopazCaseStatement = class(TTopazStatement)
  private
    FCases: TTopazCaseStatementParts;
    FDefaultCase: TTopazCaseStatementPart;
    FValue: TTopazExpression;
  public
    constructor Create; reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazCaseStatement; override;

    property Value: TTopazExpression read FValue write FValue;
    property Cases: TTopazCaseStatementParts read FCases;
    property DefaultCase: TTopazCaseStatementPart read FDefaultCase write FDefaultCase;
  end;

  { TTopazCustomForStatement }

  TTopazCustomForStatement = class(TTopazStatement)
  private
    FBody: TTopazStatement;
    FCounter: TTopazSourceToken;
    FCounterType: TTopazExpression;
    FCustomCounter: Boolean;
  protected
    procedure CloneBasics(AStmt: TTopazStatement); reintroduce;
  public
    constructor Create; reintroduce;
    destructor Destroy; override;

    property CustomCounter: Boolean read FCustomCounter write FCustomCounter;
    property Counter: TTopazSourceToken read FCounter write FCounter;
    property CounterType: TTopazExpression read FCounterType write FCounterType;
    property Body: TTopazStatement read FBody write FBody;
  end;

  { TTopazSimpleForStatement }

  TTopazSimpleForStatement = class(TTopazCustomForStatement)
  private
    FFinalValue: TTopazExpression;
    FInitValue: TTopazExpression;
    FStep: TTopazExpression;
    FIsDownto: Boolean;
  public
    constructor Create;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazSimpleForStatement; override;

    property IsDownto: Boolean read FIsDownto write FIsDownto;
    property InitValue: TTopazExpression read FInitValue write FInitValue;
    property FinalValue: TTopazExpression read FFinalValue write FFinalValue;
    property Step: TTopazExpression read FStep write FStep;
  end;

  { TTopazForeachStatement }

  TTopazForeachStatement = class(TTopazCustomForStatement)
  private
    FCollection: TTopazExpression;
  public
    constructor Create;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazForeachStatement; override;

    property Collection: TTopazExpression read FCollection write FCollection;
  end;

  { TTopazKernelStatement }

  TTopazKernelStatement = class(TTopazStatement)
  public
    constructor Create; reintroduce;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazKernelStatement; override;


  end;

implementation

uses Topaz.Parser.Expressions;

{ TTopazErrorStatement }

function TTopazErrorStatement.AsString: TTopazSourceString;
begin
  Result := '<error>';
end;

function TTopazErrorStatement.Clone: TTopazErrorStatement;
begin
  Result := TTopazErrorStatement.Create;
  CloneBasics(Result);
end;

{ TTopazExpressionStatement }

constructor TTopazExpressionStatement.Create(const AExpr: TTopazExpression);
begin
  inherited Create;

  FKind := skExpression;

  FExpression := AExpr;
  SetPos(FExpression.StartPos, FExpression.EndPos);
end;

destructor TTopazExpressionStatement.Destroy;
begin
  if Assigned(FExpression) then FExpression.Free;

  inherited Destroy;
end;

function TTopazExpressionStatement.AsString: TTopazSourceString;
begin
  Result := FExpression.AsString;
end;

function TTopazExpressionStatement.Clone: TTopazExpressionStatement;
begin
  Result := TTopazExpressionStatement.Create(SafeClone(FExpression));
  CloneBasics(Result);
end;

{ TTopazVarConstDeclStatement }

constructor TTopazVarConstDeclStatement.Create(const AName: TTopazSourceToken;
  const AType, AExpr: TTopazExpression; const AIsConst: Boolean);
begin
  inherited Create;

  FKind := skVarConstDecl;

  FName := AName;
  FTyp := AType;
  FIsConst := AIsConst;
  FExpression := AExpr;

  if Assigned(AExpr) then
    SetPos(FName.StartPos, AExpr.EndPos)
  else if Assigned(AType) then
    SetPos(FName.StartPos, FTyp.EndPos)
  else SetPos(FName.StartPos, FName.EndPos);
end;

destructor TTopazVarConstDeclStatement.Destroy;
begin
  if Assigned(FExpression) then
    FExpression.Free;
  if Assigned(FTyp) then
    FTyp.Free;

  inherited Destroy;
end;

function TTopazVarConstDeclStatement.AsString: TTopazSourceString;
begin
  Result := '<';

  if IsConst then Result += 'const'
  else Result += 'var';

  Result += ' "' + FName.Term + '">';
end;

function TTopazVarConstDeclStatement.Clone: TTopazVarConstDeclStatement;
begin
  Result := TTopazVarConstDeclStatement.Create(FName, SafeClone(FTyp), SafeClone(FExpression), FIsConst);
  CloneBasics(Result);
end;

{ TTopazFunctionPrototypeDeclParam }

constructor TTopazFunctionPrototypeDeclParam.Create(AName: TTopazSourceToken;
  AXType: TTopazExpression; ARefType: TTopazFunctionPrototypeParamRefType;
  ADefaultValue: TTopazExpression);
begin
  FName := AName;
  FParamXType := AXType;
  FParamRefType := ARefType;
  FDefaultValue := ADefaultValue;
end;

destructor TTopazFunctionPrototypeDeclParam.Destroy;
begin
  if Assigned(FParamXType) then
    FParamXType.Free;
  if Assigned(FDefaultValue) then
    FDefaultValue.Free;

  inherited Destroy;
end;

function TTopazFunctionPrototypeDeclParam.Clone: TTopazFunctionPrototypeDeclParam;
begin
  Result := TTopazFunctionPrototypeDeclParam.Create(
    FName, SafeClone(FParamXType), FParamRefType, SafeClone(FDefaultValue)
  );
end;

{ TTopazFunctionPrototypeDecl }

constructor TTopazFunctionPrototypeDecl.Create;
begin
  inherited Create;

  FFlags := [];
  FReturnType := nil;
  FParams := TTopazFunctionPrototypeDeclParams.Create;
end;

destructor TTopazFunctionPrototypeDecl.Destroy;
begin
  if Assigned(FReturnType) then
    FReturnType.Free;

  FParams.Free;

  inherited Destroy;
end;

procedure TTopazFunctionPrototypeDecl.Assign(AFrom: TTopazFunctionPrototypeDecl);
var
  i: SizeInt;
begin
  if not Assigned(AFrom) then
    exit;

  FFlags := AFrom.FFlags;

  if Assigned(FReturnType) then
    FReturnType.Free;

  FReturnType := SafeClone(AFrom.FReturnType);

  FParams.Clear;
  for i := 0 to AFrom.FParams.Count-1 do
    FParams.Add(AFrom.FParams[i].Clone);
end;

{ TTopazRecordUnionDeclStatementField }

constructor TTopazRecordUnionDeclStatementField.Create(AName: TTopazSourceToken;
  ATyp: TTopazExpression; ACount: UInt32);
begin
  inherited Create;

  Name := AName;
  Count := ACount;
  Decl.HasSubDecl := False;
  Decl.Typ := ATyp;
end;

constructor TTopazRecordUnionDeclStatementField.Create(AName: TTopazSourceToken;
  ASub: TTopazRecordUnionDeclStatement; ACount: UInt32);
begin
  inherited Create;

  Name := AName;
  Count := ACount;
  Decl.HasSubDecl := True;
  Decl.SubDecl := ASub;
end;

destructor TTopazRecordUnionDeclStatementField.Destroy;
begin
  if Decl.HasSubDecl then
    FreeAndNil(Decl.SubDecl)
  else
    FreeAndNil(Decl.Typ);

  inherited Destroy;
end;

function TTopazRecordUnionDeclStatementField.Clone:
  TTopazRecordUnionDeclStatementField;
begin
  case Decl.HasSubDecl of
    False:
      Result := TTopazRecordUnionDeclStatementField.Create(Name, SafeClone(Decl.Typ), Count);
    True:
      Result := TTopazRecordUnionDeclStatementField.Create(Name, TTopazRecordUnionDeclStatement(Decl.SubDecl.Clone()), Count);
  end;
end;

{ TTopazFuncDeclStatement }

constructor TTopazFuncDeclStatement.Create(const AName: TTopazSourceToken);
begin
  inherited Create;

  FKind := skFuncDecl;

  FName := AName;
  FPrototype := TTopazFunctionPrototypeDecl.Create;
  FBody := nil;
  SetPos(FName.StartPos, FName.EndPos);
end;

destructor TTopazFuncDeclStatement.Destroy;
begin
  FPrototype.Free;

  if Assigned(FBody) then
    FBody.Free;

  inherited Destroy;
end;

function TTopazFuncDeclStatement.AsString: TTopazSourceString;
begin
  Result := '<' + 'function ' + FName.Term + '>';
end;

function TTopazFuncDeclStatement.Clone: TTopazFuncDeclStatement;
begin
  Result := TTopazFuncDeclStatement.Create(FName);
  Result.FPrototype.Assign(FPrototype);
  Result.FBody := SafeClone(FBody);
  Result.FNativeCode := FNativeCode;
  Result.FAsmListing := FAsmListing;
  CloneBasics(Result);
end;

constructor TTopazAttributeDeclStatement.Create(const AName: TTopazSourceToken);
begin
  inherited Create;
  FKind := skAttributeDecl;
  FName := AName;
  FTargets := [];
  FRepeatable := False;
  FFields := TTopazVarConstDeclStatements.Create;
  FProperties := TTopazStatements.Create;
  SetPos(AName.StartPos, AName.EndPos);
end;

destructor TTopazAttributeDeclStatement.Destroy;
begin
  FFields.Free;
  FProperties.Free;
  inherited Destroy;
end;

function TTopazAttributeDeclStatement.AsString: TTopazSourceString;
begin
  Result := '<attribute "' + FName.Term + '">';
end;

function TTopazAttributeDeclStatement.Clone: TTopazStatement;
var
  CopyDecl: TTopazAttributeDeclStatement;
  I: SizeInt;
begin
  CopyDecl := TTopazAttributeDeclStatement.Create(FName);
  CopyDecl.FTargets := FTargets;
  CopyDecl.FRepeatable := FRepeatable;
  for I := 0 to FFields.Count - 1 do
    CopyDecl.FFields.Add(FFields[I].Clone);
  for I := 0 to FProperties.Count - 1 do
    CopyDecl.FProperties.Add(FProperties[I].Clone);
  CloneBasics(CopyDecl);
  Result := CopyDecl;
end;

{ TTopazBasicTypeDeclStatement }

constructor TTopazBasicTypeDeclStatement.Create(const AName: TTopazSourceToken; ABaseType
  : TTopazExpression);
begin
  inherited Create;

  FKind := skBasicTypeDecl;

  FName := AName;
  FBaseType := ABaseType;

  if Assigned(FBaseType) then
    SetPos(FName.StartPos, FBaseType.EndPos)
  else
    SetPos(FName.StartPos, FName.EndPos);
end;

destructor TTopazBasicTypeDeclStatement.Destroy;
begin
  if Assigned(FBaseType) then
    FBaseType.Free;

  inherited Destroy;
end;

function TTopazBasicTypeDeclStatement.AsString: TTopazSourceString;
begin
  Result := '<basic type "' + FName.Term + '">';
end;

function TTopazBasicTypeDeclStatement.Clone: TTopazStatement;
begin
  Result := TTopazBasicTypeDeclStatement.Create(FName, SafeClone(FBaseType));
  CloneBasics(Result);
end;

{ TTopazRecordUnionDeclStatement }

constructor TTopazRecordUnionDeclStatement.Create(
  const AName: TTopazSourceToken; const AIsUnion: Boolean);
begin
  inherited Create;

  FKind := skRecordUnionDecl;

  FName := AName;
  FIsUnion := AIsUnion;
  FInitializer := nil;
  FFinalizer := nil;

  FFields := TTopazRecordUnionDeclStatementFields.Create;

  SetPos(FName.StartPos, FName.EndPos);
end;

destructor TTopazRecordUnionDeclStatement.Destroy;
begin
  FFields.Free;

  if Assigned(FInitializer) then
    FInitializer.Free;
  if Assigned(FFinalizer) then
    FFinalizer.Free;

  inherited Destroy;
end;

function TTopazRecordUnionDeclStatement.AsString: TTopazSourceString;
begin
  Result := '<' + IfThen(FIsUnion, 'union', 'record') + ' "' + FName.Term + '">';
end;

function TTopazRecordUnionDeclStatement.Clone: TTopazStatement;
var
  I: SizeInt;
  Cloned: TTopazRecordUnionDeclStatement;
begin
  Cloned := TTopazRecordUnionDeclStatement.Create(FName, FIsUnion);
  Result := Cloned;
  for I := 0 to FFields.Count - 1 do
    Cloned.FFields.Add(FFields[I].Clone);
  Cloned.FInitializer := SafeClone(FInitializer);
  Cloned.FFinalizer := SafeClone(FFinalizer);
  CloneBasics(Result);
end;

{ TTopazPropertyDeclStatement }

constructor TTopazPropertyDeclStatement.Create(const AName: TTopazSourceToken;
  AType: TTopazExpression; AGetter, ASetter: TTopazStatement);
begin
  inherited Create;

  FKind := skPropertyDecl;

  FName := AName;
  FTyp := AType;
  FGetter := AGetter;
  FSetter := ASetter;

  FParams := TTopazSourceTokenPairs.Create();

  SetPos(FName.StartPos, FName.EndPos);
end;

destructor TTopazPropertyDeclStatement.Destroy;
begin
  FTyp.Free;
  if Assigned(FParams) then
    FParams.Free;
  if Assigned(FGetter) then
    FGetter.Free;
  if Assigned(FSetter) then
    FSetter.Free;

  inherited Destroy;
end;

function TTopazPropertyDeclStatement.AsString: TTopazSourceString;
var
  i: SizeInt;
begin
  Result := '<property ' + FName.Term;

  if Assigned(FParams) then begin
    Result += '[';

    for i := 0 to FParams.Count-1 do begin
      Result += FParams[i].Key.Term + ': ' + FParams[i].Value.Term;

      if i < FParams.Count-1 then Result += '; ';
    end;

    Result += ']';
  end;

  Result += ': ' + FTyp.AsString;
  Result += '>';
end;

function TTopazPropertyDeclStatement.Clone: TTopazStatement;
var
  I: SizeInt;
begin
  Result := TTopazPropertyDeclStatement.Create(FName, SafeClone(FTyp), SafeClone(FGetter), SafeClone(FSetter));
  for I := 0 to FParams.Count - 1 do
    TTopazPropertyDeclStatement(Result).FParams.Add(FParams[I]);
  CloneBasics(Result);
end;

{ TTopazEnumDeclStatement }

constructor TTopazEnumDeclStatement.Create(const AName: TTopazSourceToken);
begin
  inherited Create;

  FKind := skEnumDecl;
  FName := AName;
  SetPos(FName.StartPos, FName.EndPos);
end;

function TTopazEnumDeclStatement.AsString: TTopazSourceString;
begin
  Result := '<enum "' + FName.Term + '">';
end;

function TTopazEnumDeclStatement.Clone: TTopazStatement;
begin
  Result := TTopazEnumDeclStatement.Create(FName);
  TTopazEnumDeclStatement(Result).Names := Copy(Names);
  TTopazEnumDeclStatement(Result).Values := Copy(Values);
  CloneBasics(Result);
end;

{ TTopazExtensionDeclStatement }

constructor TTopazExtensionDeclStatement.Create(const ATypeName: TTopazSourceToken;
  AMethod: TTopazStatement);
begin
  inherited Create;

  FKind := skExtensionDecl;
  FTypeName := ATypeName;
  FMethod := AMethod;
  SetPos(FTypeName.StartPos, FTypeName.EndPos);
end;

destructor TTopazExtensionDeclStatement.Destroy;
begin
  if Assigned(FMethod) then
    FMethod.Free;

  inherited Destroy;
end;

function TTopazExtensionDeclStatement.AsString: TTopazSourceString;
begin
  Result := '<extension "' + FTypeName.Term + '">';
end;

function TTopazExtensionDeclStatement.Clone: TTopazStatement;
begin
  Result := TTopazExtensionDeclStatement.Create(FTypeName, SafeClone(FMethod));
  CloneBasics(Result);
end;

{ TTopazFeatureDeclStatement }

constructor TTopazFeatureDeclStatement.Create(const AName: TTopazSourceToken;
  AUsingFields, AMethods: TTopazStatements; AProperties: TTopazStatements);
begin
  inherited Create;

  FKind := skFeatureDecl;

  FName := AName;
  FUsingFields := AUsingFields;
  FMethods := AMethods;
  FProperties := AProperties;

  SetPos(FName.StartPos, FName.EndPos);
end;

destructor TTopazFeatureDeclStatement.Destroy;
begin
  if Assigned(FProperties) then
    FProperties.Free;
  if Assigned(FMethods) then
    FMethods.Free;
  if Assigned(FUsingFields) then
    FUsingFields.Free;

  inherited Destroy;
end;

function TTopazFeatureDeclStatement.AsString: TTopazSourceString;
begin
  Result := '<feature "' + FName.Term + '">';
end;

function TTopazFeatureDeclStatement.Clone: TTopazStatement;
begin
  Result := TTopazFeatureDeclStatement.Create(FName, SafeClone(FUsingFields), SafeClone(FMethods), SafeClone(FProperties));
  CloneBasics(Result);
end;

{ TTopazComponentDeclStatement }

constructor TTopazComponentDeclStatement.Create(const AName: TTopazSourceToken;
  AFeatures: TTopazExpressions; AFields, AMethods, AProperties: TTopazStatements;
  AConstructor, ADestructor: TTopazStatement);
begin
  inherited Create;

  FKind := skComponentDecl;

  FName := AName;
  FFeatures := AFeatures;
  FFields := AFields;
  FMethods := AMethods;
  FProperties := AProperties;
  FDefaultConstructor := AConstructor;
  FDefaultDestructor := ADestructor;

  SetPos(FName.StartPos, FName.EndPos);
end;

destructor TTopazComponentDeclStatement.Destroy;
begin
  if Assigned(FProperties) then
    FProperties.Free;
  if Assigned(FFields) then
    FFields.Free;
  if Assigned(FMethods) then
    FMethods.Free;
  if Assigned(FFeatures) then
    FFeatures.Free;
  if Assigned(FDefaultConstructor) then
    FDefaultConstructor.Free;
  if Assigned(FDefaultDestructor) then
    FDefaultDestructor.Free;

  inherited Destroy;
end;

function TTopazComponentDeclStatement.AsString: TTopazSourceString;
begin
  Result := '<component "' + FName.Term + '">';
end;

function TTopazComponentDeclStatement.Clone: TTopazStatement;
begin
  Result := TTopazComponentDeclStatement.Create(FName, SafeClone(FFeatures),
    SafeClone(FFields), SafeClone(FMethods), SafeClone(FProperties),
    SafeClone(FDefaultConstructor), SafeClone(FDefaultDestructor));
  TTopazComponentDeclStatement(Result).ViaFeatures := Copy(ViaFeatures);
  TTopazComponentDeclStatement(Result).ViaMembers := Copy(ViaMembers);
  CloneBasics(Result);
end;

{ TTopazBlockStatement }

constructor TTopazBlockStatement.Create(const AStmts: TTopazStatements);
begin
  inherited Create;

  FKind := skBlock;

  FStmts := AStmts;

  if not Assigned(AStmts) or AStmts.Empty then
    SetPos(Default(TTopazSourcePosition), Default(TTopazSourcePosition))
  else
    SetPos(AStmts.First.StartPos, AStmts.Last.EndPos);
end;

destructor TTopazBlockStatement.Destroy;
begin
  if Assigned(FStmts) then FStmts.Free;

  inherited Destroy;
end;

function TTopazBlockStatement.AsString: TTopazSourceString;
var
  i: SizeInt;
begin
  Result := 'begin' + LineEnding;

  if Assigned(FStmts) then
  for i := 0 to FStmts.Count-1 do begin
    Result += FStmts[i].AsString + LineEnding;
  end;

  Result := 'end;';
end;

function TTopazBlockStatement.Clone: TTopazBlockStatement;
begin
  Result := TTopazBlockStatement.Create(SafeClone(FStmts));
  CloneBasics(Result);
end;

{ TTopazSynchronizedBlockStatement }

constructor TTopazSynchronizedBlockStatement.Create(const AStmts: TTopazStatements
  );
begin
  inherited Create(AStmts);

  FKind := skSynchronized;
end;

function TTopazSynchronizedBlockStatement.AsString: TTopazSourceString;
begin
  Result := 'protected ' + inherited AsString;
end;

function TTopazSynchronizedBlockStatement.Clone: TTopazBlockStatement;
begin
  Result := TTopazSynchronizedBlockStatement.Create(SafeClone(FStmts));
  CloneBasics(Result);
end;

{ TTopazPackStatement }

constructor TTopazPackStatement.Create(const AStmts: TTopazStatements);
begin
  inherited Create(AStmts);

  FKind := skPack;
end;

function TTopazPackStatement.AsString: TTopazSourceString;
var
  i: SizeInt;
begin
  Result := '';

  if Assigned(FStmts) then
  for i := 0 to FStmts.Count-1 do begin
    Result += FStmts[i].AsString;

    if i < FStmts.Count-1 then Result += LineEnding;
  end;
end;

function TTopazPackStatement.Clone: TTopazPackStatement;
begin
  Result := TTopazPackStatement.Create(SafeClone(FStmts));
  CloneBasics(Result);
end;

{ TTopazIfStatement }

constructor TTopazIfStatement.Create(const ACondition: TTopazExpression;
  const ATrue: TTopazStatement; const AElse: TTopazStatement);
begin
  inherited Create;

  FKind := skIf;

  FCondition := ACondition;
  FTrueBranch := ATrue;
  FElseBranch := AElse;

  if Assigned(FCondition) then
    SetPos(FCondition.StartPos, FCondition.EndPos);
  if Assigned(FElseBranch) then
    EndPos := FElseBranch.EndPos
  else if Assigned(FTrueBranch) then
    EndPos := FTrueBranch.EndPos;
end;

destructor TTopazIfStatement.Destroy;
begin
  if Assigned(FCondition) then
    FCondition.Free;
  if Assigned(FTrueBranch) then
    FTrueBranch.Free;
  if Assigned(FElseBranch) then
    FElseBranch.Free;

  inherited Destroy;
end;

function TTopazIfStatement.AsString: TTopazSourceString;
begin
  Result := '<if>';
end;

function TTopazIfStatement.Clone: TTopazIfStatement;
begin
  Result := TTopazIfStatement.Create(SafeClone(FCondition), SafeClone(FTrueBranch), SafeClone(FElseBranch));
  CloneBasics(Result);
end;

{ TTopazWhileStatement }

constructor TTopazWhileStatement.Create(const ACondition: TTopazExpression;
  const ABody: TTopazStatement);
begin
  inherited Create;

  FKind := skWhile;

  FCondition := ACondition;
  FBody := ABody;

  if Assigned(FCondition) then
    SetPos(FCondition.StartPos, FCondition.EndPos);
  if Assigned(FBody) then
    EndPos := FBody.EndPos;
end;

destructor TTopazWhileStatement.Destroy;
begin
  if Assigned(FCondition) then
    FCondition.Free;
  if Assigned(FBody) then
    FBody.Free;

  inherited Destroy;
end;

function TTopazWhileStatement.AsString: TTopazSourceString;
begin
  Result := '<while>';
end;

function TTopazWhileStatement.Clone: TTopazWhileStatement;
begin
  Result := TTopazWhileStatement.Create(SafeClone(FCondition), SafeClone(FBody));
  CloneBasics(Result);
end;

{ TTopazRepeatStatement }

constructor TTopazRepeatStatement.Create(ACondition: TTopazExpression;
  ABody: TTopazBlockStatement);
begin
  inherited Create;

  FKind := skRepeat;
  FCondition := ACondition;
  FBody := ABody;

  if Assigned(FBody) then
    SetPos(FBody.StartPos, FBody.EndPos);
  if Assigned(FCondition) then
    EndPos := FCondition.EndPos;
end;

destructor TTopazRepeatStatement.Destroy;
begin
  if Assigned(FCondition) then
    FCondition.Free;
  if Assigned(FBody) then
    FBody.Free;

  inherited Destroy;
end;

function TTopazRepeatStatement.AsString: TTopazSourceString;
begin
  Result := '<repeat>';
end;

function TTopazRepeatStatement.Clone: TTopazRepeatStatement;
begin
  Result := TTopazRepeatStatement.Create(SafeClone(FCondition),
    TTopazBlockStatement(SafeClone(FBody)));
  CloneBasics(Result);
end;

{ TTopazTryExceptionHandler }

constructor TTopazTryExceptionHandler.Create(ATypes: TTopazExpressions;
  ABody: TTopazBlockStatement);
begin
  inherited Create;
  FTypes := ATypes;
  FBody := ABody;
end;

destructor TTopazTryExceptionHandler.Destroy;
begin
  if Assigned(FTypes) then
    FTypes.Free;
  if Assigned(FBody) then
    FBody.Free;
  inherited Destroy;
end;

function TTopazTryExceptionHandler.Clone: TTopazTryExceptionHandler;
var
  I: SizeInt;
  ClonedTypes: TTopazExpressions;
begin
  ClonedTypes := TTopazExpressions.Create;
  for I := 0 to FTypes.Count - 1 do
    ClonedTypes.Add(SafeClone(FTypes[I]));
  Result := TTopazTryExceptionHandler.Create(ClonedTypes,
    TTopazBlockStatement(SafeClone(FBody)));
end;

{ TTopazTryStatement }

constructor TTopazTryStatement.Create(ABody: TTopazBlockStatement;
  AHandlers: TTopazTryExceptionHandlers;
  AFinallyBody: TTopazBlockStatement);
begin
  inherited Create;
  if Assigned(AFinallyBody) then
    FKind := skTryFinally
  else
    FKind := skTryExcept;
  FBody := ABody;
  FHandlers := AHandlers;
  FFinallyBody := AFinallyBody;
  if Assigned(FBody) then
    SetPos(FBody.StartPos, FBody.EndPos);
  if Assigned(FFinallyBody) then
    EndPos := FFinallyBody.EndPos
  else if Assigned(FHandlers) and (FHandlers.Count > 0) then
    EndPos := FHandlers.Last.Body.EndPos;
end;

destructor TTopazTryStatement.Destroy;
begin
  if Assigned(FBody) then
    FBody.Free;
  if Assigned(FHandlers) then
    FHandlers.Free;
  if Assigned(FFinallyBody) then
    FFinallyBody.Free;
  inherited Destroy;
end;

function TTopazTryStatement.AsString: TTopazSourceString;
begin
  Result := '<try>';
end;

function TTopazTryStatement.Clone: TTopazTryStatement;
var
  I: SizeInt;
  ClonedHandlers: TTopazTryExceptionHandlers;
begin
  ClonedHandlers := TTopazTryExceptionHandlers.Create;
  for I := 0 to FHandlers.Count - 1 do
    ClonedHandlers.Add(FHandlers[I].Clone);
  Result := TTopazTryStatement.Create(
    TTopazBlockStatement(SafeClone(FBody)), ClonedHandlers,
    TTopazBlockStatement(SafeClone(FFinallyBody)));
  CloneBasics(Result);
end;

{ TTopazRaiseStatement }

constructor TTopazRaiseStatement.Create(AExpression: TTopazExpression);
begin
  inherited Create;
  FKind := skRaise;
  FExpression := AExpression;
  if Assigned(FExpression) then
    SetPos(FExpression.StartPos, FExpression.EndPos);
end;

destructor TTopazRaiseStatement.Destroy;
begin
  if Assigned(FExpression) then
    FExpression.Free;
  inherited Destroy;
end;

function TTopazRaiseStatement.AsString: TTopazSourceString;
begin
  if Assigned(FExpression) then
    Result := 'raise ' + FExpression.AsString
  else
    Result := 'raise';
end;

function TTopazRaiseStatement.Clone: TTopazRaiseStatement;
begin
  Result := TTopazRaiseStatement.Create(SafeClone(FExpression));
  CloneBasics(Result);
end;

{ TTopazLoopControlStatement }

constructor TTopazLoopControlStatement.Create(const AToken: TTopazSourceToken;
  const ACondition: TTopazExpression);
begin
  inherited Create;

  FToken := AToken;
  FCondition := ACondition;
  FLevels := 1;

  SetPos(FToken.StartPos, FToken.EndPos);
  if Assigned(FCondition) then
    EndPos := FCondition.EndPos;
end;

destructor TTopazLoopControlStatement.Destroy;
begin
  if Assigned(FCondition) then
    FCondition.Free;

  inherited Destroy;
end;

function TTopazLoopControlStatement.AsString: TTopazSourceString;
begin
  Result := '<loop control>';
end;

function TTopazLoopControlStatement.Clone: TTopazLoopControlStatement;
begin
  Result := TTopazLoopControlStatement.Create(FToken, SafeClone(FCondition));
  CloneBasics(Result);
end;

{ TTopazBreakStatement }

constructor TTopazBreakStatement.Create(const AToken: TTopazSourceToken;
  const ACondition, AExitParam: TTopazExpression;
  const AExitType: TTopazBreakExitType);
begin
  inherited Create(AToken, ACondition);

  FKind := skBreak;

  FExitParam := AExitParam;
  FLoopDepth := 0;
  FExitType := AExitType;
end;

destructor TTopazBreakStatement.Destroy;
begin
  if Assigned(FExitParam) then FExitParam.Free;

  inherited Destroy;
end;

function TTopazBreakStatement.AsString: TTopazSourceString;
begin
  Result := '<loop break>';
end;

function TTopazBreakStatement.Clone: TTopazBreakStatement;
begin
  Result := TTopazBreakStatement.Create(FToken, SafeClone(FCondition), SafeClone(FExitParam), FExitType);
  CloneBasics(Result);

  Result.FLoopDepth := FLoopDepth;
  Result.FLevels := FLevels;
end;

{ TTopazContinueStatement }

constructor TTopazContinueStatement.Create(const AToken: TTopazSourceToken;
  const ACondition: TTopazExpression);
begin
  inherited Create(AToken, ACondition);

  FKind := skContinue;
end;

function TTopazContinueStatement.AsString: TTopazSourceString;
begin
  Result := '<loop continue>';
end;

function TTopazContinueStatement.Clone: TTopazContinueStatement;
begin
  Result := TTopazContinueStatement.Create(FToken, SafeClone(FCondition));
  CloneBasics(Result);
  Result.FLevels := FLevels;
end;

{ ETopazBreakWithParamControl }

constructor ETopazBreakWithParamControl.Create(const AMsg: string;
  const ALoopsLeft: SizeInt);
begin
  inherited Create(AMsg);

  FLoopsLeft := ALoopsLeft;
end;

{ TTopazAssemblyStatement }

constructor TTopazAssemblyStatement.Create(const AFileName: TTopazExpression);
begin
  inherited Create;

  FKind := skAsm;

  FFileName := AFileName;
  //FInstructions := nil;
end;

//constructor TTopazAssemblyStatement.Create(
//  const AInstructions: TTopazAssemblyInstructions);
//begin
//  inherited Create;
//
//  FKind := skAsm;
//
//  FInstructions := AInstructions;
//  FFileName := nil;
//end;

destructor TTopazAssemblyStatement.Destroy;
begin
  if Assigned(FFileName) then FFileName.Free;
  //if Assigned(FInstructions) then FInstructions.Free;

  inherited Destroy;
end;

function TTopazAssemblyStatement.IsExternal: Boolean;
begin
  Result := Assigned(FFileName);
end;

function TTopazAssemblyStatement.AsString: TTopazSourceString;
begin
  Result := '<TASM>';
end;

function TTopazAssemblyStatement.Clone: TTopazAssemblyStatement;
begin
  Result := TTopazAssemblyStatement.Create(FFileName);
  CloneBasics(Result);

  //Result.FInstructions := SafeClone(FInstructions);
end;

{ TTopazYieldStatement }

constructor TTopazYieldStatement.Create(AExpression: TTopazExpression);
begin
  inherited Create;

  FKind := skYield;
  FExpression := AExpression;
  if Assigned(FExpression) then
    SetPos(FExpression.StartPos, FExpression.EndPos);
end;

destructor TTopazYieldStatement.Destroy;
begin
  FreeAndNil(FExpression);
  inherited Destroy;
end;

function TTopazYieldStatement.AsString: TTopazSourceString;
begin
  Result := '<yield';
  if Assigned(FExpression) then
    Result += ' ' + FExpression.AsString;
  Result += '>';
end;

function TTopazYieldStatement.Clone: TTopazYieldStatement;
begin
  Result := TTopazYieldStatement.Create(SafeClone(FExpression));
  CloneBasics(Result);
end;

{ TTopazExitStatement }

constructor TTopazExitStatement.Create(const ACode: TTopazExpression);
begin
  inherited Create;

  FKind := skExit;

  FCodeExpression := ACode;

  if Assigned(FCodeExpression) then
    SetPos(FCodeExpression.StartPos, FCodeExpression.EndPos);
end;

destructor TTopazExitStatement.Destroy;
begin
  if Assigned(FCodeExpression) then
    FCodeExpression.Free;

  inherited Destroy;
end;

function TTopazExitStatement.AsString: TTopazSourceString;
begin
  Result := '<exit>';
end;

function TTopazExitStatement.Clone: TTopazExitStatement;
begin
  Result := TTopazExitStatement.Create(SafeClone(FCodeExpression));
  CloneBasics(Result);
end;

{ TTopazProgramExitStatement }

constructor TTopazProgramExitStatement.Create(const ACode: TTopazExpression);
begin
  inherited Create(ACode);

  FKind := skStop;
end;

function TTopazProgramExitStatement.AsString: TTopazSourceString;
begin
  Result := '<program exit>';
end;

function TTopazProgramExitStatement.Clone: TTopazExitStatement;
begin
  Result := TTopazProgramExitStatement.Create(SafeClone(FCodeExpression));
  CloneBasics(Result);
end;

{ TTopazUseStatementPart }

constructor TTopazUseStatementPart.Create;
begin
  FKind := spkNormal;
  FNamespace := TTopazSourceTokenList.Create();
  FPath := '';
  FNamespaceAlias := '';
  FElements := TTopazSourceTokenPairs.Create();
end;

destructor TTopazUseStatementPart.Destroy;
begin
  FNamespace.Free;
  FElements.Free;

  inherited Destroy;
end;

function TTopazUseStatementPart.Clone: TTopazUseStatementPart;
begin
  Result := TTopazUseStatementPart.Create;
  Result.FKind := FKind;
  Result.FNamespace.Assign(FNamespace);
  Result.FPath := FPath;
  Result.FElements.Assign(FElements);
  Result.FNamespaceAlias := FNamespaceAlias;
end;

{ TTopazUseStatement }

constructor TTopazUseStatement.Create;
begin
  inherited Create;

  FKind := skUse;

  FParts := TTopazUseStatementParts.Create;
end;

destructor TTopazUseStatement.Destroy;
begin
  FParts.Free;

  inherited Destroy;
end;

function TTopazUseStatement.AsString: TTopazSourceString;
begin
  Result := '<use>';
end;

function TTopazUseStatement.Clone: TTopazUseStatement;
var
  i: SizeInt;
begin
  Result := TTopazUseStatement.Create;
  CloneBasics(Result);

  for i := 0 to FParts.Count-1 do
    Result.FParts.Add(FParts[i].Clone);
end;

function TTopazUseStatement.AddPart: TTopazUseStatementPart;
begin
  Result := TTopazUseStatementPart.Create;
  FParts.Add(Result);
end;

{ TTopazWithStatement }

constructor TTopazWithStatement.Create(AElements: TTopazExpression;
  ABody: TTopazStatement);
begin
  inherited Create;

  FKind := skWith;

  FElements := AElements;
  FBody := ABody;
end;

destructor TTopazWithStatement.Destroy;
begin
  if Assigned(FElements) then
    FElements.Free;
  if Assigned(FBody) then
    FBody.Free;

  inherited Destroy;
end;

function TTopazWithStatement.AsString: TTopazSourceString;
begin
  Result := '<with>';
end;

function TTopazWithStatement.Clone: TTopazWithStatement;
begin
  Result := TTopazWithStatement.Create(SafeClone(FElements), SafeClone(FBody));
  CloneBasics(Result);
end;

{ TTopazCaseStatementPart }

constructor TTopazCaseStatementPart.Create(AConditions: TTopazExpression;
  AStatement: TTopazStatement);
begin
  inherited Create;

  FConditions := AConditions;
  FStatement := AStatement;
end;

destructor TTopazCaseStatementPart.Destroy;
begin
  if Assigned(FConditions) then
    FConditions.Free;
  if Assigned(FStatement) then
    FStatement.Free;

  inherited Destroy;
end;

function TTopazCaseStatementPart.Clone: TTopazCaseStatementPart;
begin
  Result := TTopazCaseStatementPart.Create(SafeClone(FConditions), SafeClone(FStatement));
end;

{ TTopazCaseStatement }

constructor TTopazCaseStatement.Create;
begin
  inherited Create;

  FKind := skCase;

  FCases := TTopazCaseStatementParts.Create;
  FDefaultCase := nil;
  FValue := nil;
end;

destructor TTopazCaseStatement.Destroy;
begin
  FCases.Free;

  if Assigned(FValue) then
    FValue.Free;
  if Assigned(FDefaultCase) then
    FDefaultCase.Free;

  inherited Destroy;
end;

function TTopazCaseStatement.AsString: TTopazSourceString;
begin
  Result := '<case>';
end;

function TTopazCaseStatement.Clone: TTopazCaseStatement;
var
  i: SizeInt;
begin
  Result := TTopazCaseStatement.Create;
  CloneBasics(Result);

  Result.FValue := SafeClone(FValue);

  for i := 0 to FCases.Count-1 do
    Result.FCases.Add(FCases[i].Clone);

  if Assigned(FDefaultCase) then
    Result.FDefaultCase := FDefaultCase.Clone;
end;

{ TTopazCustomForStatement }

procedure TTopazCustomForStatement.CloneBasics(AStmt: TTopazStatement);
begin
  inherited CloneBasics(AStmt);

  TTopazCustomForStatement(AStmt).FCustomCounter := FCustomCounter;
  TTopazCustomForStatement(AStmt).FCounter := FCounter;
  TTopazCustomForStatement(AStmt).FCounterType := SafeClone(FCounterType);
  TTopazCustomForStatement(AStmt).FBody := SafeClone(FBody);
end;

constructor TTopazCustomForStatement.Create;
begin
  inherited Create;

  FCustomCounter := false;
  FCounter := Default(TTopazSourceToken);
  FCounterType := nil;
  FBody := nil;
end;

destructor TTopazCustomForStatement.Destroy;
begin
  if Assigned(FCounterType) then FCounterType.Free;
  if Assigned(FBody) then FBody.Free;

  inherited Destroy;
end;

{ TTopazSimpleForStatement }

constructor TTopazSimpleForStatement.Create;
begin
  inherited Create;

  FKind := skForSimple;

  FIsDownto := false;
  FInitValue := nil;
  FFinalValue := nil;
  FStep := nil;
end;

destructor TTopazSimpleForStatement.Destroy;
begin
  if Assigned(FInitValue) then FInitValue.Free;
  if Assigned(FFinalValue) then FFinalValue.Free;
  if Assigned(FStep) then FStep.Free;

  inherited Destroy;
end;

function TTopazSimpleForStatement.AsString: TTopazSourceString;
begin
  Result := '<simple for>';
end;

function TTopazSimpleForStatement.Clone: TTopazSimpleForStatement;
begin
  Result := TTopazSimpleForStatement.Create;
  CloneBasics(Result);

  Result.FIsDownto := FIsDownto;
  Result.FInitValue := SafeClone(FInitValue);
  Result.FFinalValue := SafeClone(FFinalValue);
  Result.FStep := SafeClone(FStep);
end;

{ TTopazForeachStatement }

constructor TTopazForeachStatement.Create;
begin
  inherited Create;

  FKind := skForeach;

  FCollection := nil;
end;

destructor TTopazForeachStatement.Destroy;
begin
  if Assigned(FCollection) then FCollection.Free;

  inherited Destroy;
end;

function TTopazForeachStatement.AsString: TTopazSourceString;
begin
  Result := '<for each>';
end;

function TTopazForeachStatement.Clone: TTopazForeachStatement;
begin
  Result := TTopazForeachStatement.Create;
  CloneBasics(Result);

  Result.FCollection := SafeClone(FCollection);
end;

{ TTopazKernelStatement }

constructor TTopazKernelStatement.Create;
begin
  inherited Create;

  FKind := skKernel;


end;

destructor TTopazKernelStatement.Destroy;
begin
  inherited Destroy;
end;

function TTopazKernelStatement.AsString: TTopazSourceString;
begin
  Result := '<kernel>';
end;

function TTopazKernelStatement.Clone: TTopazKernelStatement;
begin
  Result := TTopazKernelStatement.Create;
  CloneBasics(Result);


end;

end.
