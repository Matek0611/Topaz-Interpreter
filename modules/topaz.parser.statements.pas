{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Specialized Statements
}

unit Topaz.Parser.Statements;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, Topaz.SourceUtils, Topaz.FastContainers,
  Topaz.Parser.Common, Topaz.ExternalCalls, Topaz.TopazAssembly;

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
    constructor Create(const AExpr: TTopazExpression);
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
      AExpr: TTopazExpression; const AIsConst: Boolean);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazVarConstDeclStatement; override;

    property Expression: TTopazExpression read FExpression write FExpression;
    property IsConst: Boolean read FIsConst write FIsConst;
    property Name: TTopazSourceToken read FName write FName;
    property Typ: TTopazExpression read FTyp write FTyp;
  end;

  { TTopazFuncDeclStatement }

  TTopazFuncDeclStatement = class(TTopazStatement)
  private
    FBase: TTopazExpression;

    function GetBody: TTopazStatements; inline;
    function GetDirectives: TTopazSourceTokenList; inline;
    function GetExternalDLL: TTopazExpression; inline;
    function GetExternalName: TTopazExpression; inline;
    function GetGenericSpecs: TTopazSourceTokenList; inline;
    function GetIsAbstract: Boolean; inline;
    function GetIsAsync: Boolean; inline;
    function GetIsExternal: Boolean; inline;
    function GetIsStatic: Boolean; inline;
    function GetIsVarArgs: Boolean; inline;
    function GetParams: TTopazFuncParamDeclList; inline;
    function GetReturns: TTopazExpression; inline;
    function GetTyp: TTopazFuncType; inline;
  protected
    FName: TTopazSourceToken;
  public
    constructor Create(const AName: TTopazSourceToken; ABase: TTopazExpression);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazFuncDeclStatement; override;

    property Name: TTopazSourceToken read FName write FName;
    property Base: TTopazExpression read FBase write FBase;

    property Returns: TTopazExpression read GetReturns;
    property Params: TTopazFuncParamDeclList read GetParams;
    property Body: TTopazStatements read GetBody;
    property Directives: TTopazSourceTokenList read GetDirectives;
    property GenericSpecs: TTopazSourceTokenList read GetGenericSpecs;
    property Typ: TTopazFuncType read GetTyp;
    property IsVarArgs: Boolean read GetIsVarArgs;
    property IsAsync: Boolean read GetIsAsync;
    property IsStatic: Boolean read GetIsStatic;
    property IsAbstract: Boolean read GetIsAbstract;
    property IsExternal: Boolean read GetIsExternal;
    property ExternalName: TTopazExpression read GetExternalName;
    property ExternalDLL: TTopazExpression read GetExternalDLL;
  end;

  TTopazVarConstDeclStatements = specialize TTopazObjectList<TTopazVarConstDeclStatement>;
  TTopazFuncDeclStatements = specialize TTopazObjectList<TTopazFuncDeclStatement>;

  { TTopazPropertyDeclStatement }

  TTopazPropertyDeclStatement = class(TTopazStatement)
  protected
    FName, FTyp: TTopazSourceToken;
    FParams: TTopazSourceTokenPairs;
    FReadName, FWriteName: TTopazSourceToken;
    FReadFunc, FWriteFunc: TTopazExpression;
  public
    constructor Create(const AName, AType: TTopazSourceToken);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazStatement; override;

    property Name: TTopazSourceToken read FName write FName;
    property Typ: TTopazSourceToken read FTyp write FTyp;
    property ReadName: TTopazSourceToken read FReadName write FReadName;
    property WriteName: TTopazSourceToken read FWriteName write FWriteName;
    property ReadFunc: TTopazExpression read FReadFunc write FReadFunc;
    property WriteFunc: TTopazExpression read FWriteFunc write FWriteFunc;
    property Params: TTopazSourceTokenPairs read FParams write FParams;
  end;

  TTopazPropertyDeclStatements = specialize TTopazObjectList<TTopazPropertyDeclStatement>;

  { TTopazClassDeclStatement }

  TTopazClassDeclStatement = class(TTopazStatement)
  protected
    FName: TTopazSourceToken;
    FIsInterface: Boolean;
    FIsSealed: Boolean;
    FParentClass: TTopazVarConstDeclStatement;
    FGenericTypes: TTopazSourceTokenList;
    FOperators: TTopazFuncDeclStatements;
    FConstructors: TTopazFuncDeclStatements;
    FDestructor: TTopazFuncDeclStatement;
    FPrivateFields, FProtectedFields, FPublicFields: TTopazVarConstDeclStatements;
    FPrivateFuncs, FProtectedFuncs, FPublicFuncs: TTopazFuncDeclStatements;
    FProperties: TTopazPropertyDeclStatements;
  public
    constructor Create(const AName: TTopazSourceToken;
      const AParentClass: TTopazVarConstDeclStatement);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazStatement; override;

    property Name: TTopazSourceToken read FName write FName;
    property IsSealed: Boolean read FIsSealed write FIsSealed;
    property IsInterface: Boolean read FIsInterface write FIsInterface;
    property ParentClass: TTopazVarConstDeclStatement read FParentClass write FParentClass;
    property GenericTypes: TTopazSourceTokenList read FGenericTypes;
    property Operators: TTopazFuncDeclStatements read FOperators;
    property Constructors: TTopazFuncDeclStatements read FConstructors;
    property &Destructor: TTopazFuncDeclStatement read FDestructor write FDestructor;
    property PrivateFields: TTopazVarConstDeclStatements read FPrivateFields;
    property ProtectedFields: TTopazVarConstDeclStatements read FProtectedFields;
    property PublicFields: TTopazVarConstDeclStatements read FPublicFields;
    property PrivateFuncs: TTopazFuncDeclStatements read FPrivateFuncs;
    property ProtectedFuncs: TTopazFuncDeclStatements read FProtectedFuncs;
    property PublicFuncs: TTopazFuncDeclStatements read FPublicFuncs;
    property Properties: TTopazPropertyDeclStatements read FProperties;
  end;

  { TTopazSpecializedClassDeclStatement }

  TTopazSpecializedClassDeclStatement = class(TTopazStatement)
  protected
    FName: TTopazSourceToken;
    FSpecializePart: TTopazExpression;
  public
    constructor Create(const AName: TTopazSourceToken; const ASpec: TTopazExpression);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazSpecializedClassDeclStatement; override;

    property Name: TTopazSourceToken read FName write FName;
    property SpecializePart: TTopazExpression read FSpecializePart write FSpecializePart;
  end;

  { TTopazBlockStatement }

  TTopazBlockStatement = class(TTopazStatement)
  private
    FContext: TObject;
  protected
    FStmts: TTopazStatements;
  public
    constructor Create(const AStmts: TTopazStatements); virtual;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazBlockStatement; override;

    property Statements: TTopazStatements read FStmts write FStmts;
    property Context: TObject read FContext write FContext;
  end;

  { TTopazProtectedBlockStatement }

  TTopazProtectedBlockStatement = class(TTopazBlockStatement)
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
      const AElse: TTopazStatement = nil);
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
    constructor Create(const ACondition: TTopazExpression; const ABody: TTopazStatement);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazWhileStatement; override;

    property Condition: TTopazExpression read FCondition;
    property Body: TTopazStatement read FBody;
  end;

  { TTopazLoopControlStatement }

  TTopazLoopControlStatement = class(TTopazStatement)
  private
    FCondition: TTopazExpression;
    FToken: TTopazSourceToken;
  public
    constructor Create(const AToken: TTopazSourceToken; const ACondition: TTopazExpression);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazLoopControlStatement; override;

    property Token: TTopazSourceToken read FToken;
    property Condition: TTopazExpression read FCondition;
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
    FInstructions: TTopazAssemblyInstructions;
  public
    constructor Create(const AFileName: TTopazExpression);
    constructor Create(const AInstructions: TTopazAssemblyInstructions);
    destructor Destroy; override;

    function IsExternal: Boolean; inline;
    function AsString: TTopazSourceString; override;
    function Clone: TTopazAssemblyStatement; override;

    property FileName: TTopazExpression read FFileName;
    property Instructions: TTopazAssemblyInstructions read FInstructions;
  end;

  { ETopazProgramExit }

  ETopazProgramExit = class(ETopazException)
  private
    FCode: LongInt;
  public
    constructor Create(const ACode: LongInt);

    property Code: LongInt read FCode;
  end;

  { TTopazExitStatement }

  TTopazExitStatement = class(TTopazStatement)
  protected
    FCodeExpression: TTopazExpression;
  public
    constructor Create(const ACode: TTopazExpression);
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazExitStatement; override;

    property CodeExpression: TTopazExpression read FCodeExpression write FCodeExpression;
  end;

  TTopazUseStatementPart = class;

  { TTopazUseStatementPart }

  TTopazUseStatementPart = class(TInterfacedObject, specialize ITopazClonable<TTopazUseStatementPart>)
  private
    FElements: TTopazSourceTokenPairs;
    FNamespace: TTopazSourceTokenList;
    FNamespaceAlias: TTopazSourceString;
    FPath: TTopazSourceString;
  public
    constructor Create;
    destructor Destroy; override;

    function Clone: TTopazUseStatementPart;

    property Namespace: TTopazSourceTokenList read FNamespace;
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
    constructor Create;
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
    constructor Create(AElements: TTopazExpression; ABody: TTopazStatement);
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
    constructor Create;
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
    constructor Create;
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
    FIsDownto: Boolean;
  public
    constructor Create;
    destructor Destroy; override;

    function AsString: TTopazSourceString; override;
    function Clone: TTopazSimpleForStatement; override;

    property IsDownto: Boolean read FIsDownto write FIsDownto;
    property InitValue: TTopazExpression read FInitValue write FInitValue;
    property FinalValue: TTopazExpression read FFinalValue write FFinalValue;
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

implementation

uses Topaz.Interpreter, Topaz.Parser.Expressions;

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
var
  expr: TTopazExpression;
begin
  if Assigned(FExpression) then expr := FExpression.Clone else FExpression := nil;
  Result := TTopazExpressionStatement.Create(expr);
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

  if Assigned(AExpr) then SetPos(FName.StartPos, AExpr.EndPos)
  else if Assigned(AType) then SetPos(FName.StartPos, FTyp.EndPos)
  else SetPos(FName.StartPos, FName.EndPos);
end;

destructor TTopazVarConstDeclStatement.Destroy;
begin
  if Assigned(FExpression) then FExpression.Free;
  if Assigned(FTyp) then FTyp.Free;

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

{ TTopazFuncDeclStatement }

function TTopazFuncDeclStatement.GetBody: TTopazStatements;
begin
  Result := TTopazAnonymousExpression(FBase).Body;
end;

function TTopazFuncDeclStatement.GetDirectives: TTopazSourceTokenList;
begin
  Result := TTopazAnonymousExpression(FBase).Directives;
end;

function TTopazFuncDeclStatement.GetExternalDLL: TTopazExpression;
begin
  Result := TTopazAnonymousExpression(FBase).ExternalDLL;
end;

function TTopazFuncDeclStatement.GetExternalName: TTopazExpression;
begin
  Result := TTopazAnonymousExpression(FBase).ExternalName;
end;

function TTopazFuncDeclStatement.GetGenericSpecs: TTopazSourceTokenList;
begin
  Result := TTopazAnonymousExpression(FBase).GenericSpecs;
end;

function TTopazFuncDeclStatement.GetIsAbstract: Boolean;
begin
  Result := TTopazAnonymousExpression(FBase).IsAbstract;
end;

function TTopazFuncDeclStatement.GetIsAsync: Boolean;
begin
  Result := TTopazAnonymousExpression(FBase).IsAsync;
end;

function TTopazFuncDeclStatement.GetIsExternal: Boolean;
begin
  Result := TTopazAnonymousExpression(FBase).IsExternal;
end;

function TTopazFuncDeclStatement.GetIsStatic: Boolean;
begin
  Result := TTopazAnonymousExpression(FBase).IsStatic;
end;

function TTopazFuncDeclStatement.GetIsVarArgs: Boolean;
begin
  Result := TTopazAnonymousExpression(FBase).IsVarArgs;
end;

function TTopazFuncDeclStatement.GetParams: TTopazFuncParamDeclList;
begin
  Result := TTopazAnonymousExpression(FBase).Params;
end;

function TTopazFuncDeclStatement.GetReturns: TTopazExpression;
begin
  Result := TTopazAnonymousExpression(FBase).Returns;
end;

function TTopazFuncDeclStatement.GetTyp: TTopazFuncType;
begin
  Result := TTopazAnonymousExpression(FBase).Typ;
end;

constructor TTopazFuncDeclStatement.Create(const AName: TTopazSourceToken;
  ABase: TTopazExpression);
begin
  inherited Create;

  FKind := skFuncDecl;

  FName := AName;
  FBase := ABase;

  if Assigned(FBase) then
    SetPos(FName.StartPos, FBase.EndPos)
  else
    SetPos(FName.StartPos, FName.EndPos);
end;

destructor TTopazFuncDeclStatement.Destroy;
begin
  if Assigned(FBase) then FBase.Free;

  inherited Destroy;
end;

function TTopazFuncDeclStatement.AsString: TTopazSourceString;
begin
  if not Assigned(FBase) then exit('<nil func>');

  case TTopazAnonymousExpression(FBase).Typ of
    fdtProcedure: Result := 'procedure';
    fdtConstructor: Result := 'constructor';
    fdtDestructor: Result := 'destructor';
    fdtGeneric: Result := 'generic';
    fdtFunction: Result := 'function';
  end;

  Result := '<' + Result + ' ' + FName.Term + '>';
end;

function TTopazFuncDeclStatement.Clone: TTopazFuncDeclStatement;
begin
  Result := TTopazFuncDeclStatement.Create(FName, SafeClone(FBase));
  CloneBasics(Result);
end;

{ TTopazPropertyDeclStatement }

constructor TTopazPropertyDeclStatement.Create(const AName,
  AType: TTopazSourceToken);
begin
  inherited Create;

  FKind := skPropertyDecl;

  FName := AName;
  FTyp := AType;

  FReadName := Default(TTopazSourceToken);
  FWriteName := Default(TTopazSourceToken);
  FReadFunc := nil;
  FWriteFunc := nil;

  FParams := TTopazSourceTokenPairs.Create();

  if not FWriteName.IsDefault then
    SetPos(FName.StartPos, FWriteName.EndPos)
  else
    SetPos(FName.StartPos, FReadName.EndPos);
end;

destructor TTopazPropertyDeclStatement.Destroy;
begin
  if Assigned(FParams) then FParams.Free;
  if Assigned(FReadFunc) then FReadFunc.Free;
  if Assigned(FWriteFunc) then FWriteFunc.Free;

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

  Result += ': ' + FTyp.Term; // + ' ';

  //if not FRead.IsDefault then
  //  Result += 'read ' + FRead.Term;
  //if not FWrite.IsDefault then
  //  Result += 'write ' + FWrite.Term;

  Result += '>';
end;

function TTopazPropertyDeclStatement.Clone: TTopazStatement;
begin
  Result:=inherited Clone;
end;

{ TTopazClassDeclStatement }

constructor TTopazClassDeclStatement.Create(const AName: TTopazSourceToken;
  const AParentClass: TTopazVarConstDeclStatement);
begin
  inherited Create;

  FKind := skClassDecl;

  FName := AName;
  FParentClass := AParentClass;
  FGenericTypes := TTopazSourceTokenList.Create();
  FOperators := TTopazFuncDeclStatements.Create;
  FConstructors := TTopazFuncDeclStatements.Create;
  FDestructor := nil;
  FPrivateFields := TTopazVarConstDeclStatements.Create;
  FProtectedFields := TTopazVarConstDeclStatements.Create;
  FPublicFields := TTopazVarConstDeclStatements.Create;
  FPrivateFuncs := TTopazFuncDeclStatements.Create;
  FProtectedFuncs := TTopazFuncDeclStatements.Create;
  FPublicFuncs := TTopazFuncDeclStatements.Create;
  FProperties := TTopazPropertyDeclStatements.Create;
  FIsSealed := false;
  FIsInterface := false;

  SetPos(AName.StartPos, AName.EndPos);
end;

destructor TTopazClassDeclStatement.Destroy;
begin
  if Assigned(FParentClass) then FParentClass.Free;
  if Assigned(FGenericTypes) then FGenericTypes.Free;
  if Assigned(FOperators) then FOperators.Free;
  if Assigned(FConstructors) then FConstructors.Free;
  if Assigned(FDestructor) then FDestructor.Free;
  if Assigned(FPrivateFields) then FPrivateFields.Free;
  if Assigned(FProtectedFields) then FProtectedFields.Free;
  if Assigned(FPublicFields) then FPublicFields.Free;
  if Assigned(FPrivateFuncs) then FPrivateFuncs.Free;
  if Assigned(FProtectedFuncs) then FProtectedFuncs.Free;
  if Assigned(FPublicFuncs) then FPublicFuncs.Free;
  if Assigned(FProperties) then FProperties.Free;

  inherited Destroy;
end;

function TTopazClassDeclStatement.AsString: TTopazSourceString;
begin
  Result := '<';

  if Assigned(FGenericTypes) and not FGenericTypes.Empty then
    Result += 'generic ';

  Result += 'class ';
  if FIsSealed then Result += 'sealed ';
  Result += '"' + FName.Term + '">';
end;

function TTopazClassDeclStatement.Clone: TTopazStatement;
begin
  Result:=inherited Clone;
end;

{ TTopazSpecializedClassDeclStatement }

constructor TTopazSpecializedClassDeclStatement.Create(
  const AName: TTopazSourceToken; const ASpec: TTopazExpression);
begin
  inherited Create;

  FKind := skSpecializedClassDecl;

  FName := AName;
  FSpecializePart := ASpec;

  SetPos(FName.StartPos, FName.EndPos);
end;

destructor TTopazSpecializedClassDeclStatement.Destroy;
begin
  if Assigned(FSpecializePart) then FSpecializePart.Free;

  inherited Destroy;
end;

function TTopazSpecializedClassDeclStatement.AsString: TTopazSourceString;
begin
  Result := '<specialized class "' + FName.Term + '">';
end;

function TTopazSpecializedClassDeclStatement.Clone: TTopazSpecializedClassDeclStatement;
begin
  Result := TTopazSpecializedClassDeclStatement.Create(FName, SafeClone(FSpecializePart));
  CloneBasics(Result);
end;

{ TTopazBlockStatement }

constructor TTopazBlockStatement.Create(const AStmts: TTopazStatements);
begin
  inherited Create;

  FKind := skBlock;

  FStmts := AStmts;
  FContext := nil;

  if not Assigned(AStmts) or AStmts.Empty then
    SetPos(Default(TTopazSourcePosition), Default(TTopazSourcePosition))
  else
    SetPos(AStmts.First.StartPos, AStmts.Last.EndPos);
end;

destructor TTopazBlockStatement.Destroy;
begin
  if Assigned(FStmts) then FStmts.Free;
  if Assigned(FContext) and not TTopazContext(FContext).IsGlobal then FContext.Free;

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

  if Assigned(FContext) and not TTopazContext(FContext).IsGlobal then
    Result.FContext := TTopazContext(FContext).Clone
  else Result.FContext := FContext;
end;

{ TTopazProtectedBlockStatement }

constructor TTopazProtectedBlockStatement.Create(const AStmts: TTopazStatements
  );
begin
  inherited Create(AStmts);

  FKind := skProtected;
end;

function TTopazProtectedBlockStatement.AsString: TTopazSourceString;
begin
  Result := 'protected ' + inherited AsString;
end;

function TTopazProtectedBlockStatement.Clone: TTopazBlockStatement;
begin
  Result := TTopazProtectedBlockStatement.Create(SafeClone(FStmts));
  CloneBasics(Result);

  if Assigned(FContext) and not TTopazContext(FContext).IsGlobal then
    Result.FContext := TTopazContext(FContext).Clone
  else Result.FContext := FContext;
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

  if Assigned(FCondition) then SetPos(FCondition.StartPos, FCondition.EndPos);
  if Assigned(FElseBranch) then EndPos := FElseBranch.EndPos
  else if Assigned(FTrueBranch) then EndPos := FTrueBranch.EndPos;
end;

destructor TTopazIfStatement.Destroy;
begin
  if Assigned(FCondition) then FCondition.Free;
  if Assigned(FTrueBranch) then FTrueBranch.Free;
  if Assigned(FElseBranch) then FElseBranch.Free;

  inherited Destroy;
end;

function TTopazIfStatement.AsString: TTopazSourceString;
begin
  Result := '<if statement>';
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

  if Assigned(FCondition) then SetPos(FCondition.StartPos, FCondition.EndPos);
  if Assigned(FBody) then EndPos := FBody.EndPos;
end;

destructor TTopazWhileStatement.Destroy;
begin
  if Assigned(FCondition) then FCondition.Free;
  if Assigned(FBody) then FBody.Free;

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

{ TTopazLoopControlStatement }

constructor TTopazLoopControlStatement.Create(const AToken: TTopazSourceToken;
  const ACondition: TTopazExpression);
begin
  inherited Create;

  FToken := AToken;
  FCondition := ACondition;

  SetPos(FToken.StartPos, FToken.EndPos);
  if Assigned(FCondition) then EndPos := FCondition.EndPos;
end;

destructor TTopazLoopControlStatement.Destroy;
begin
  if Assigned(FCondition) then FCondition.Free;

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
  FInstructions := nil;
end;

constructor TTopazAssemblyStatement.Create(
  const AInstructions: TTopazAssemblyInstructions);
begin
  inherited Create;

  FKind := skAsm;

  FInstructions := AInstructions;
  FFileName := nil;
end;

destructor TTopazAssemblyStatement.Destroy;
begin
  if Assigned(FFileName) then FFileName.Free;
  if Assigned(FInstructions) then FInstructions.Free;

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

  Result.FInstructions := SafeClone(FInstructions);
end;

{ ETopazProgramExit }

constructor ETopazProgramExit.Create(const ACode: LongInt);
begin
  inherited Create('PROGRAM EXIT (' + ACode.ToString + ')');

  FCode := ACode;
end;

{ TTopazExitStatement }

constructor TTopazExitStatement.Create(const ACode: TTopazExpression);
begin
  inherited Create;

  FKind := skExit;

  FCodeExpression := ACode;
end;

destructor TTopazExitStatement.Destroy;
begin
  if Assigned(FCodeExpression) then FCodeExpression.Free;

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

{ TTopazUseStatementPart }

constructor TTopazUseStatementPart.Create;
begin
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
  if Assigned(FElements) then FElements.Free;
  if Assigned(FBody) then FBody.Free;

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
  if Assigned(FConditions) then FConditions.Free;
  if Assigned(FStatement) then FStatement.Free;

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

  if Assigned(FValue) then FValue.Free;
  if Assigned(FDefaultCase) then FDefaultCase.Free;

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
end;

destructor TTopazSimpleForStatement.Destroy;
begin
  if Assigned(FInitValue) then FInitValue.Free;
  if Assigned(FFinalValue) then FFinalValue.Free;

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

end.

