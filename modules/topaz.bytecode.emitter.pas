{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Byte Code Parser, Resolver & Emitter
}

unit Topaz.ByteCode.Emitter;

{$mode objfpc}{$H+}{$Q-}{$R-}
{$WARN 6058 off : Call to subroutine "$1" marked as inline is not inlined}

interface

uses
  Classes, SysUtils, Math,
  Topaz.Parser.Common, Topaz.Parser.Expressions, Topaz.Parser.Statements,
  Topaz.SourceUtils, Topaz.FastContainers, Topaz.ErrorCodes, Topaz.Lexer,
  Topaz.ByteCode.Operators, Topaz.ByteCode.Types;

type

  { TTopazXParser }

  TTopazXParser = class
  public type
    TTopazParserBinaryOperation = function: TTopazExpression of object;
  private
    FVM: TTopazVirtualMachineBase;
    FCurrent, FPrevious: TTopazSourceToken;
    FLexer: TTopazSourceLexer;
    FHasError: Boolean;
    FLastDoc: TTopazSourceString;
    FLastAttributes: TTopazAttributeExpressions;

    procedure Next;
    procedure Skip;
    procedure UpdateLastDoc;
    function Match(AKinds: TTopazSourceTokenKinds; const AMove: Boolean = true): Boolean;
    function Check(const AKind: TTopazSourceTokenKind): Boolean; inline;
    procedure Expect(const AKind: TTopazSourceTokenKind);
    procedure ProcessAttributes(out AStmt: TTopazStatement; AOnlyAttr: Boolean = False);
    procedure CheckNilCondition(const AExpr: TTopazExpression);

    function StmtBlock: TTopazStatements;
    function StmtDeclaration(const ASemicolon: Boolean = true): TTopazStatement;
    function StmtVarConst(const AIsConst: Boolean = false): TTopazStatement;
    function StmtFunc(AProtoOnly: Boolean = False): TTopazStatement;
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
    function ElmtTypeDecl: TTopazExpression;
    function ElmtInline: TTopazExpression;
  public
    constructor Create(AVM: TTopazVirtualMachineBase);
    destructor Destroy; override;

    procedure Parse(const AFileName, ASource: TTopazSourceString;
      out AStatements: TTopazStatements; out AError: TTopazExceptionInfo);

    property Current: TTopazSourceToken read FCurrent;
    property HasError: Boolean read FHasError;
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
  protected
    procedure StartScope; inline;
    procedure EndScope; inline;
    procedure StartFunction(AReturns: Boolean); inline;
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

  TTopazXEmitterNames = class(specialize TTopazHashMap<UInt32, TTopazSourceString, TTopazHashMapUInt32Function>);

  { TTopazXEmitter }

  TTopazXEmitter = class
  private
    FNames: TTopazXEmitterNames;
    FVM: TTopazVirtualMachineBase;

    procedure InitInternalNames;
  public
    constructor Create(AVM: TTopazVirtualMachineBase);
    destructor Destroy; override;

    procedure Emit(AStatement: TTopazStatement; out ACode: TTopazXRuntimeCode;
      AModuleID: UInt32 = 0);
    function GetName(AHash: UInt32): TTopazSourceString; inline;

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

function Hash(const AText: TTopazSourceString): UInt32; inline;
function IsBuiltInType(const AName: TTopazSourceString): Boolean;

implementation

uses Topaz.NativesAPI, Topaz.ByteCode.GC, Topaz.GPU, Topaz.JIT;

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

    'OBJECT', 'AUTO', 'EXCEPTION', 'ATTRIBUTE',

    'TCLASS'
  );
  TTopazArraySorter.specialize Sort<TTopazSourceString>(nameslist, @BuildInTypes.BICompareStr, []);
  BuildInTypes.SetArray(nameslist);

  TopazInbuiltBasicHashes[okNone] := Hash('');
  TopazInbuiltBasicHashes[okReference] := Hash('REFERENCE');
  TopazInbuiltBasicHashes[okInstance] := Hash('INSTANCE');
  TopazInbuiltBasicHashes[okDelegate] := Hash('DELEGATE');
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

  TopazBasicHashResult := Hash('RESULT');
  TopazBasicHashAutoMap := Hash('MAP(AUTO, AUTO)');
  TopazBasicHashVarArgs := Hash('ARRAY(AUTO)');
  TopazBasicHashMapArgs := Hash('MAP(UNICODESTRING, AUTO)');
  TopazBasicHashMapArgsINTERNAL := Hash('!MAPARGS');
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
end;

procedure TTopazXParser.Skip;
begin
  while not Match([stkEOF, stkNone], false) do begin
    Next;

    if Match([stkSemicolon]) or Match([stkVar, stkConst, stkType, stkExit,
      stkFunction, stkMethod, stkProperty, stkOperator, stkClass, stkIf,
      stkFor, stkWhile, stkRepeat, stkUntil, stkCase, stkWith, stkInline,
      stkBreak, stkContinue, stkAsm, stkProtected, stkDocComment],
      false) then break;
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
  Result := false;
  UpdateLastDoc;

  if FCurrent.Kind in AKinds then begin
    if AMove then Next;
    exit(true);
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
  attr: TTopazAttributeExpression;
  params: TTopazExpressions;
begin
  AStmt := nil;

  if Assigned(FLastAttributes) then
    FreeAndNil(FLastAttributes);

  FLastAttributes := TTopazAttributeExpressions.Create;

  try
    while Match([stkAt]) do begin
      if not Match(TopazSourceTokenAnyFuncDirectives) then
        Expect(stkIdentifier);

      attr := TTopazAttributeExpression.Create;
      FPrevious.Term := TopazUpperCase(FPrevious.Term);
      attr.Name := TTopazVarConstExpression.Create(FPrevious, true);

      try
        while Match([stkDot]) do begin
          Expect(stkIdentifier);
          FPrevious.Term := TopazUpperCase(FPrevious.Term);
          attr.Name := TTopazRetrieveExpression.Create(attr.Name, FPrevious);
        end;

        if Match([stkRoundLeft]) then
          if not Match([stkRoundRight]) then begin
            attr.Params := ElmtExpressions(true, [stkRoundRight]);
            Expect(stkRoundRight);
            params := TTopazPackExpression(attr.Params).Elements;

            for i := 1 to params.Count - 1 do begin
              if not (params[i] is TTopazAssignmentExpression) then
                raise ETopazSyntaxError.Create(params[i].StartPos, params[i].EndPos, secIllegalExpression, []);

              // todo: handle duplicated params + transform to literals
            end;
          end;
      except
        on e: Exception do begin
          FreeAndNil(attr);
          raise;
        end;
      end;

      FLastAttributes.Add(attr);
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
    AExpr.UnderNilCondition := true;
end;

function TTopazXParser.StmtBlock: TTopazStatements;
var
  ds: TTopazStatement;
begin
  Result := TTopazStatements.Create;

  try
    while not (FCurrent.Kind in [stkEOF, stkEnd]) do begin
      ds := StmtDeclaration(true);
      if Assigned(ds) and not ((ds.Kind = skExpression) and (TTopazExpressionStatement(ds).Expression.Kind in TopazDummyExpressionStatements)) then  // some expression statements are useless so we don't add them to the AST
        Result.Add(ds);
    end;

    Expect(stkEnd);
  except
    FreeAndNil(Result);
    raise;
  end;
end;

function TTopazXParser.StmtDeclaration(const ASemicolon: Boolean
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
      stkSemicolon:
        Next; // ignore extra semicolons
      stkDocComment:
        UpdateLastDoc;
      stkAt: begin
        ProcessAttributes(Result);

        if not (Result.Kind in [skVarConstDecl, skFuncDecl]) then
          if Assigned(Result) then
            raise ETopazSyntaxError.Create(Result.StartPos, Result.EndPos, secIllegalExpression, [])
          else
            raise ETopazSyntaxError.Create(FPrevious.StartPos, FPrevious.EndPos, secIllegalExpression, []);
      end;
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
      if Assigned(Result) then
        FreeAndNil(Result);
      if Assigned(FLastAttributes) then
        FreeAndNil(FLastAttributes);

      FHasError := true;
      FCurrent := TTopazSourceToken.Create(stkEOF, 'EOF', TTopazSourcePosition.Empty, TTopazSourcePosition.Empty);
      FLastDoc := '';

      raise;
    end;
  end;

  if (FLastDoc <> '') and Assigned(Result) then begin
    Result.Doc := FLastDoc;

    if Result.Kind = skPack then
      for i := 0 to TTopazPackStatement(Result).Statements.Count-1 do
        TTopazPackStatement(Result).Statements[i].Doc := FLastDoc;

    FLastDoc := '';
  end;
end;

function TTopazXParser.StmtVarConst(const AIsConst: Boolean): TTopazStatement;
var
  s: array of TTopazStatement = nil;
  n: TTopazSourceTokenArray = nil;
  t, pt: TTopazExpression;
  typed: boolean = false;
  i: SizeInt;
  v, pv: TTopazExpression;
  pos: TTopazSourcePosition;
begin
  Result := nil;

  try
    repeat
      pos := FPrevious.StartPos;

      SetLength(n, 0);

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
      try
        v := ElmtExpression(false)
      except
        if Assigned(t) then t.Free;
        raise;
      end else v := nil;

      try
        for i := Low(n) to High(n) do begin
          SetLength(s, Length(s)+1);
          try
            if not Assigned(t) then pt := nil
            else pt := t.Clone;
            if not Assigned(v) then pv := nil
            else pv := v.Clone;
          except
            if Assigned(pv) then FreeAndNil(pv);
            if Assigned(pt) then FreeAndNil(pt);
            raise;
          end;

          s[High(s)] := TTopazVarConstDeclStatement.Create(n[i], pt, pv, AIsConst);
        end;
      finally
        if Assigned(v) then v.Free;
        if Assigned(t) then t.Free;
      end;

      Match([stkComma]);
    until Match([stkSemicolon, stkEOF], false);
  except
    on e: Exception do begin
      for i := Low(s) to High(s) do
        s[i].Free;

      s := nil;
      raise;
    end;
  end;

  if Length(s) = 1 then
    Result := s[0]
  else
    Result := TTopazPackStatement.Create(TTopazStatements.Create(s));

  if not Check(stkSemicolon) then
    FreeAndNil(Result);
  Expect(stkSemicolon);

  Result.StartPos := pos;
  Result.EndPos := FPrevious.EndPos;
end;

function TTopazXParser.StmtFunc(AProtoOnly: Boolean): TTopazStatement;
var
  i: SizeInt;
  name: TTopazSourceToken;
  ftyp: TTopazSourceTokenKind;
  rtyp: TTopazFunctionPrototypeParamRefType;
  etyp: TTopazExpression = nil;
  pnames: array of TTopazSourceToken;
  pdefv: TTopazExpression = nil;
begin
  Result := nil;
  ftyp := FPrevious.Kind;
  Expect(stkIdentifier);
  name := FPrevious;

  try
    Result := TTopazFuncDeclStatement.Create(name);

    if (name.Kind = stkOperator) and not (ftyp in TopazSourceTokenHintDirectives) then
      raise ETopazSyntaxError.Create(name.StartPos, name.EndPos, secIllegalExpression, [])
    else if IsBuiltInType(name.Term) then
      raise ETopazSyntaxError.Create(name.StartPos, name.EndPos, secReservedName, [name.Term]);

    Expect(stkRoundLeft);
    if not Check(stkRoundRight) then
    repeat
      if Match([stkRef]) then
        rtyp := prfRef
      else if Match([stkConst]) then
        rtyp := prfConst
      else
        rtyp := prfDefault;

      if Match([stkRoundLeft]) then begin
        pnames := nil;
        while Match([stkIdentifier]) do begin
          SetLength(pnames, Length(pnames) + 1);
          pnames[High(pnames)] := FPrevious;

          if not Match([stkComma, stkColon]) then
            break;
        end;
        Expect(stkRoundRight);
      end else begin
        Expect(stkIdentifier);
        SetLength(pnames, 1);
        pnames[0] := FPrevious;
      end;

      Expect(stkColon);
      etyp := ElmtTypeDecl;

      if Match([stkAssign]) then begin
        pdefv := ElmtBasic;

        if not Assigned(pdefv) then
          raise ETopazSyntaxError.Create(FPrevious.StartPos, FPrevious.EndPos, secIllegalExpression, []);
      end;

      for i := Low(pnames) to High(pnames) do
        TTopazFuncDeclStatement(Result).Prototype.Params.Add(
          TTopazFunctionPrototypeDeclParam.Create(pnames[i], SafeClone(etyp), rtyp, SafeClone(pdefv))
        );

      FreeAndNil(etyp);
      if Assigned(pdefv) then
        FreeAndNil(pdefv);
    until not Match([stkComma]);
    Expect(stkRoundRight);

    if not (FCurrent.Kind in [stkConstructor, stkDestructor]) and Match([stkColon]) then
      TTopazFuncDeclStatement(Result).Prototype.ReturnType := ElmtTypeDecl;

    Expect(stkSemicolon);

    if Assigned(FLastAttributes) then
      for i := 0 to FLastAttributes.Count-1 do
        if FLastAttributes[i].Name.Kind = ekVarConst then
          case TopazUpperCase(TTopazVarConstExpression(FLastAttributes[i].Name).Identifier.Term) of
            'ABSTRACT', 'EXTERNAL': begin
              AProtoOnly := True;
              break;
            end;
          end;

    if not AProtoOnly then begin
      if not Check(stkEnd) then
        TTopazFuncDeclStatement(Result).Body := TTopazBlockStatement.Create(StmtBlock())
      else
        Expect(stkEnd);

      Expect(stkSemicolon);
    end;

    if Assigned(FLastAttributes) then begin
      TTopazFuncDeclStatement(Result).Attributes := FLastAttributes;
      FLastAttributes := nil;
    end;
  except
    on e: Exception do begin
      if Assigned(etyp) then
        FreeAndNil(etyp);
      if Assigned(pdefv) then
        FreeAndNil(pdefv);
      if Assigned(Result) then
        FreeAndNil(Result);

      raise;
    end;
  end;
end;

function TTopazXParser.StmtType: TTopazStatement;

  function AnalyzeBasicType(AName: TTopazSourceToken): TTopazStatement;
  begin
    Result := TTopazBasicTypeDeclStatement.Create(AName, ElmtTypeDecl());
  end;

  function AnalyzeRecordUnion(AName: TTopazSourceToken): TTopazStatement;
  var
    res: TTopazRecordUnionDeclStatement absolute Result;
    names: array of TTopazSourceToken = nil;

    function CheckIfFieldExists(AName: TTopazSourceString): Boolean;
    var
      i: SizeInt;
    begin
      Result := False;

      for i := Low(names) to High(names) do
        if names[i].Term = AName then
          exit(True);
    end;

    procedure AddFieldName(AName: TTopazSourceToken); inline;
    begin
      SetLength(names, Length(names) + 1);
      names[High(names)] := AName;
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
    nstart: SizeInt = 0;
    typ: TTopazTypeDeclExpression;
    subrec: TTopazRecordUnionDeclStatement;
    cnt: UInt32;
  begin
    Result := TTopazRecordUnionDeclStatement.Create(AName, FCurrent.Kind = stkUnion);
    Next;

    Expect(stkRoundLeft);

    while not Match([stkRoundRight]) do begin
      case FCurrent.Kind of
        stkConstructor: begin
          if Assigned(res.Initializer) then
            raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos, secDuplicateIdentifier, [FCurrent.Term]);

          Next;
          Expect(stkColon);

          if Match([stkBegin]) then
            res.Initializer := TTopazBlockStatement.Create(StmtBlock())
          else
            res.Initializer := StmtExpression(false);
        end;
        stkDestructor: begin
          if Assigned(res.Finalizer) then
            raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos, secDuplicateIdentifier, [FCurrent.Term]);

          Next;
          Expect(stkColon);

          if Match([stkBegin]) then
            res.Finalizer := TTopazBlockStatement.Create(StmtBlock())
          else
            res.Finalizer := StmtExpression(false);
        end;
        else begin
          nstart := Length(names);
          cnt := 1;
          typ := nil;
          subrec := nil;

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
              subrec := TTopazRecordUnionDeclStatement(AnalyzeRecordUnion(FCurrent));

              if Assigned(subrec.Initializer) or Assigned(subrec.Finalizer) then
                raise ETopazSyntaxError.Create(subrec.StartPos, subrec.EndPos, secInvalidTypeDeclaration, []);
            end else begin
              typ := TTopazTypeDeclExpression(ElmtTypeDecl());

              if Match([stkSquareLeft]) then begin
                Expect(stkInteger);

                if not TryStrToDWord(AnsiString(FPrevious.Term), cnt) then
                  raise ETopazSyntaxError.Create(FPrevious.StartPos, FPrevious.EndPos, secInvalidNumber, [FPrevious.Term]);

                Expect(stkSquareRight);
              end;
            end;

            if Length(names) = 0 then
              raise ETopazSyntaxError.Create(FPrevious.StartPos, FPrevious.EndPos, secIllegalExpression, []);

            for i := nstart to High(names) do
              if Assigned(typ) then
                res.Fields.Add(TTopazRecordUnionDeclStatementField.Create(names[i], SafeClone(typ), cnt))
              else
                res.Fields.Add(TTopazRecordUnionDeclStatementField.Create(names[i], TTopazRecordUnionDeclStatement(SafeClone(subrec)), cnt));
          finally
            if Assigned(typ) then
              FreeAndNil(typ);
            if Assigned(subrec) then
              FreeAndNil(subrec);
          end;
        end;
      end;

      if Match([stkComma]) and Match([stkRoundRight]) then
        break;
    end;

    Expect(stkSemicolon);
  end;

  function AnalyzeInterface(name: TTopazSourceToken): TTopazStatement;
  //var
  //  typ: TTopazInterfaceDeclStatement absolute Result;
  begin

  end;

  function AnalyzeClass(name: TTopazSourceToken): TTopazStatement;
  var
    typ: TTopazClassDeclStatement absolute Result;
  begin

  end;

  function AnalyzeType: TTopazStatement;
  var
    dummy: TTopazStatement = nil;
    name: TTopazSourceToken;
  begin
    Result := nil;
    if Check(stkAt) then
      ProcessAttributes(dummy, True)
    else
      FreeAndNil(FLastAttributes);
    Expect(stkIdentifier);
    name := FPrevious;
    Expect(stkEqual);

    if Assigned(FLastAttributes) and not (FCurrent.Kind in [stkRecord, stkUnion, stkClass, stkInterface]) then
      raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos, secInvalidTypeDeclaration, []);

    case FCurrent.Kind of
      stkRecord, stkUnion:
        Result := AnalyzeRecordUnion(name);
      stkInterface:
        AnalyzeInterface(name);
      stkClass:
        AnalyzeClass(name);
      // todo
      else
        Result := AnalyzeBasicType(name);
    end;

    if Assigned(FLastAttributes) then begin
      Result.Attributes := FLastAttributes;
      FLastAttributes := nil;
    end;
  end;

  function MultipleTypes: TTopazStatement;
  var
    stmts: TTopazStatements;
  begin
    Result := nil;
    stmts := TTopazStatements.Create();

    try
      while not Match([stkEnd]) do
        stmts.Add(AnalyzeType());

      Expect(stkSemicolon);
      Result := TTopazPackStatement.Create(stmts);
    except
      FreeAndNil(stmts);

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
  expr: TTopazExpression;
begin
  expr := ElmtExpression();
  Result := TTopazExpressionStatement.Create(expr);

  if not ASemicolon then
    exit;

  if not Check(stkSemicolon) then
    FreeAndNil(Result);

  Expect(stkSemicolon);
end;

function TTopazXParser.StmtProperty: TTopazStatement;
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
  /////////////NAPRAWIĆ

  Result := nil;
  Match([stkIdentifier]);
  //r := TTopazPropertyDeclStatement.Create(FPrevious, Default(TTopazSourceToken));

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
  //r.Typ := FPrevious;

  if Match([stkRead]) then begin
    Expect(stkRoundLeft);
    //r.ReadFunc := ElmtDelegate();
    //CheckFunc(r.ReadFunc, true);
    Expect(stkRoundRight);
  end;

  if Match([stkWrite]) then begin
    Expect(stkRoundLeft);
    //r.WriteFunc := ElmtDelegate();
    //CheckFunc(r.WriteFunc, false);
    Expect(stkRoundRight);
  end;

  //if Check(stkSquareLeft) then
  //  r.Attributes := ElmtAttributes();

  Expect(stkSemicolon);
end;

function TTopazXParser.StmtIf: TTopazStatement;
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

function TTopazXParser.StmtFor: TTopazStatement;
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

        //cntdown := Check(stkDownto);
        //if cntdown then
        //  Expect(stkDownto)
        //else
        //  Expect(stkTo);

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

function TTopazXParser.StmtRepeat: TTopazStatement;
begin
  raise Exception.Create('to do');
end;

function TTopazXParser.StmtWhile: TTopazStatement;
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

function TTopazXParser.StmtExit: TTopazStatement;
var
  code: TTopazExpression = nil;
  pos: TTopazSourcePosition;
  stop: Boolean = False;
begin
  Result := nil;
  pos := FPrevious.StartPos;

  stop := Match([stkAsterisk]);

  if not Check(stkSemicolon) then
    code := ElmtExpression(false);

  if not Check(stkSemicolon) and Assigned(code) then
    FreeAndNil(code);

  Expect(stkSemicolon);

  if stop then
    Result := TTopazProgramExitStatement.Create(code)
  else
    Result := TTopazExitStatement.Create(code);
  Result.SetPos(pos, FPrevious.EndPos);
end;

function TTopazXParser.StmtUse: TTopazStatement;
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
        raise ETopazSyntaxError.Create(FPrevious.StartPos, FPrevious.EndPos, secReservedName, [FPrevious.Term]);

      part := TTopazUseStatement(Result).AddPart;

      part.Namespace.Add(FPrevious);
      while Match([stkDot]) do begin
        Expect(stkIdentifier);
        if IsBuiltInType(FPrevious.Term) then
          raise ETopazSyntaxError.Create(FPrevious.StartPos, FPrevious.EndPos, secReservedName, [FPrevious.Term]);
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
            raise ETopazSyntaxError.Create(a.StartPos, a.EndPos, secReservedName, [a.Term]);
          if IsBuiltInType(n.Term) then
            raise ETopazSyntaxError.Create(n.StartPos, n.EndPos, secReservedName, [n.Term]);

          part.Elements.Add(TTopazSourceTokenPair.Create(n, a));
        until not Match([stkComma]);

        Expect(stkRoundRight);
      end else if Match([stkAs]) then begin
        Expect(stkIdentifier);
        if IsBuiltInType(FPrevious.Term) then
          raise ETopazSyntaxError.Create(FPrevious.StartPos, FPrevious.EndPos, secReservedName, [FPrevious.Term]);
        part.NamespaceAlias := TopazUpperCase(FPrevious.Term);
      end;

      if Match([stkIn]) then begin
        Match([stkString]);
        part.Path := FPrevious.Term;

        for c in ['\', '/'] do
          FPrevious.Term := UnicodeStringReplace(FPrevious.Term, c, DirectorySeparator, [rfReplaceAll]);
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

function TTopazXParser.StmtWith: TTopazStatement;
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

function TTopazXParser.StmtCase: TTopazStatement;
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

function TTopazXParser.StmtAsm: TTopazStatement;
begin
  raise Exception.Create('to do');
end;

function TTopazXParser.ElmtExpression(const AWithAsgn: Boolean;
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
    on e: Exception do begin
      if Assigned(Result) then
        FreeAndNil(Result);

      raise;
    end;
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
    end else if Assigned(e) and ((Result.Kind in [ekRetrieve, ekInherited]) or ((Result.Kind = ekCall) and TTopazCallExpression(Result).ArrayStyled)) then
      Result := TTopazComplexAssignmentExpression.Create(Result, e, t)
    else begin
      if Assigned(e) then
        FreeAndNil(e);
      if Assigned(Result) then
        FreeAndNil(Result);

      raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos, secInvalidAssignment, []);
    end;
  end;

  if not (Result.Kind in [ekAssignment, ekComplexAssignment]) and not ATypeDeclAsgn and Match([stkRangeDots]) then begin
    e := ElmtExpression(false, true);
    Result := TTopazTypeDeclRangeExpression.Create(Result, e);
  end;
end;

function TTopazXParser.ElmtExpressions(const AWithAsgn: Boolean;
  const ATokensStop: TTopazSourceTokenKinds; AArraySpreads: Boolean
  ): TTopazExpression;
var
  p: array of TTopazExpression = nil;
  spos: TTopazSourcePosition;
  i, namedstart: SizeInt;
  isnamed: Boolean = False;
  name: TTopazSourceToken;
begin
  Result := nil;
  SetLength(p, 0);
  spos := FCurrent.StartPos;
  namedstart := -1;

  try
    if not Match(ATokensStop, false) then
    repeat
      SetLength(p, Length(p)+1);
      p[High(p)] := nil;

      if isnamed or ((FCurrent.Kind = stkIdentifier) and (FLexer.PeekToken.Kind = stkColon)) then begin
        if not isnamed then
          namedstart := High(p);

        name := FCurrent;
        Expect(stkIdentifier);
        Expect(stkColon);
        p[High(p)] := TTopazNamedPackExpressionItem.Create(TTopazXLiteralExpression.Create(name, FVM.CreateObjectUnicode(TopazUpperCase(name.Term))), ElmtExpression(false, false, false));

        if isnamed then
          for i := namedstart to High(p) - 1 do
            if TTopazXManagedObject(TTopazXLiteralExpression(TTopazNamedPackExpressionItem(p[i]).Name).ObjectPtr).Compare(TTopazXManagedObject(TTopazXLiteralExpression(TTopazNamedPackExpressionItem(p[High(p)]).Name).ObjectPtr)) = 0 then
              raise ETopazSyntaxError.Create(p[High(p)].StartPos, p[High(p)].EndPos, secDuplicateIdentifier, [TopazUpperCase(name.Term)]);

        isnamed := True;
      end else p[High(p)] := ElmtExpression(AWithAsgn, false, true);
    until not Match([stkComma]);
  except
    on e: Exception do begin
      for i := Low(p) to High(p) do
        if Assigned(p[i]) then
          p[i].Free;

      raise;
    end;
  end;

  Result := TTopazPackExpression.Create;
  TTopazPackExpression(Result).Elements.SetArray(p);
  Result.SetPos(spos, FPrevious.EndPos);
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
  op: TTopazSourceToken;
begin
  if Match([stkNot, stkPlus, stkMinus]) then begin
    op := FPrevious;
    Result := ElmtUnary();
    Result := TTopazUnaryExpression.Create(Result, op);
  end else Result := ElmtCall();
end;

function TTopazXParser.ElmtBinary(const AFirst,
  ASecond: TTopazParserBinaryOperation; const AKinds: TTopazSourceTokenKinds
  ): TTopazExpression;
var
  op: TTopazSourceToken;
  bin: TTopazBinaryExpression absolute Result;
  expr: TTopazExpression = nil;
begin
  Result := AFirst();

  while Match(AKinds) do begin
    op := FPrevious;

    try
      expr := ASecond();
    except
      on e: Exception do begin
        if Assigned(expr) then
          expr.Free;
        if Assigned(Result) then
          Result.Free;

        Result := nil;
        raise;
      end;
    end;

    Result := TTopazBinaryExpression.Create(Result, expr, op);

    // constant evaluation while parsing (optimization)
    //...
  end;
end;

function TTopazXParser.ElmtCall: TTopazExpression;
var
  p: TTopazSourceTokenKind;
  args: TTopazExpression;
begin
  Result := ElmtBasic;

  while True do begin
    if Match([stkRoundLeft, stkSquareLeft]) then begin
      if FPrevious.Kind = stkRoundLeft then
        p := stkRoundRight
      else
        p := stkSquareRight;

      args := ElmtExpressions(false, [p]);
      Result := TTopazCallExpression.Create(Result, args, p = stkSquareRight);

      if not Check(p) and Assigned(Result) then Result.Free;
      Expect(p);
    end else if Match([stkDot]) then begin
      if Match([stkRead, stkWrite], false) then
        FCurrent.Kind := stkIdentifier;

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
    v: QWord = 0;
  begin
    Next;
    TryStrToQWord(FPrevious.Term{%H-}, v);

    if v > 255 then
      Result := TTopazXLiteralExpression.Create(FPrevious, FVM.CreateObjectWideChar(WideChar(v)))
    else
      Result := TTopazXLiteralExpression.Create(FPrevious, FVM.CreateObjectChar(Char(v)));
  end;

  procedure AnalyzeInteger; inline;
  var
    vw: QWord = 0;
    vi: Int64 = 0;
  begin
    Next;
    TryStrToQWord(FPrevious.Term{%H-}, vw);
    TryStrToInt64(FPrevious.Term{%H-}, vi);

    if vi <= High(LongInt) then
      Result := TTopazXLiteralExpression.Create(FPrevious, FVM.CreateObjectInteger(vi))
    else if vw <= High(Int64) then
      Result := TTopazXLiteralExpression.Create(FPrevious, FVM.CreateObjectLongInteger(vi))
    else Result := TTopazXLiteralExpression.Create(FPrevious, FVM.CreateObjectLongNatural(vw));
  end;

  procedure AnalyzeSubexpression; inline;
  var
    e: TTopazExpression;
  begin
    Next;
    e := ElmtExpression();
    Expect(stkRoundRight);
    Result := e;
  end;

  procedure AnalyzeInherited; inline;
  var
    kw: TTopazSourceToken;
  begin
    Next;
    kw := FPrevious;
    Expect(stkIdentifier);
    Result := TTopazInheritedExpression.Create(kw, FPrevious);
  end;

  procedure AnalyzeList; inline;
  var
    prev: TTopazSourceToken;
  begin
    prev := FPrevious;
    Next;
    Result := ElmtExpressions(false, [stkSquareRight]);

    if not Check(stkSquareRight) then
      FreeAndNil(Result);

    Expect(stkSquareRight);
    Result := TTopazListExpression.Create(prev, FPrevious, Result);
  end;

  procedure AnalyzeMap; inline;
  var
    prev: TTopazSourceToken;
    keys, values: TTopazPackExpression;
  begin
    prev := FCurrent;
    Next;

    keys := TTopazPackExpression.Create;
    values := TTopazPackExpression.Create;
    try
      while not Match([stkSquareRight]) do begin
        keys.Elements.Add(ElmtExpression(false));
        Expect(stkColon);
        values.Elements.Add(ElmtExpression(false));

        if not Match([stkComma]) then begin
          Expect(stkSquareRight);
          break;
        end;
      end;
    except
      FreeAndNil(keys);
      FreeAndNil(values);
      raise;
    end;

    Result := TTopazMapExpression.Create(prev, FPrevious, keys, values);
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
      //Result := TTopazXLiteralExpression.Create(FPrevious, FVM.cr);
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
    stkInherited:
      AnalyzeInherited;
    stkSquareLeft:
      AnalyzeList;
    stkMapSquareLeft:
      AnalyzeMap;
    stkInline:
      Result := ElmtInline();
    stkEnhancedString:
      Result := ElmtEnhancedString();
    //stkFunction, stkProcedure, stkGeneric:
    //  Result := ElmtDelegate();
    else raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos, secIllegalExpression, []);
  end;

  CheckNilCondition(Result);
end;

function TTopazXParser.ElmtEnhancedString: TTopazExpression;
var
  es: TTopazEnhancedStringExpression absolute Result;
  expr: TTopazExpression;
  pexpr: TTopazPackExpression;
begin
  Result := nil;
  Expect(stkEnhancedString);
  Result := TTopazEnhancedStringExpression.Create;
  es.Elements.Add(TTopazXLiteralExpression.Create(FPrevious, FVM.CreateObjectUnicode(FPrevious.Term)));

  try
    while Match([stkEnhancedString, stkInterpolationStart]) do begin
      if FPrevious.Kind = stkEnhancedString then
        es.Elements.Add(TTopazXLiteralExpression.Create(FPrevious, FVM.CreateObjectUnicode(FPrevious.Term)))
      else begin
        expr := ElmtExpression(false);

        if expr.Kind <> ekPack then begin
          pexpr := TTopazPackExpression.Create;
          pexpr.Elements.Add(expr);
          pexpr.StartPos := expr.StartPos;
          pexpr.EndPos := expr.EndPos;
          expr := pexpr;
        end;

        expr := TTopazCallExpression.Create(TTopazVarConstExpression.Create(TTopazSourceToken.Create(stkIdentifier, 'UNICODESTRING', expr.StartPos, expr.EndPos), true), expr, false);
        es.Elements.Add(expr);
        Expect(stkInterpolationEnd);
      end;
    end;

    es.SetPos(es.Elements.First.StartPos, es.Elements.Last.EndPos);
  except
    on Exception do begin
      FreeAndNil(Result);
      raise;
    end;
  end;
end;

function TTopazXParser.ElmtTypeDecl: TTopazExpression;
var
  td: TTopazTypeDeclExpression;
  exf, ext: TTopazExpression;
  ktk, vtk: TTopazSourceToken;
begin
  Result := nil;
  exf := nil;
  ext := nil;
  UpdateLastDoc;

  case FCurrent.Kind of
    stkIdentifier: begin
      Next;
      Result := TTopazTypeDeclExpression.Create(FPrevious);
    end;
    stkArray: begin
      Next;
      Expect(stkOf);
      Expect(stkIdentifier);
      td := TTopazTypeDeclExpression.Create(FPrevious);
      Result := TTopazTypeDeclArrayExpression.Create(td);
    end;
    stkMap: begin
      Next;
      Expect(stkOf);
      Expect(stkRoundLeft);
      Expect(stkIdentifier);
      ktk := FPrevious;
      Expect(stkComma);
      Expect(stkIdentifier);
      vtk := FPrevious;
      Expect(stkRoundRight);
      Result := TTopazTypeDeclMapExpression.Create(TTopazTypeDeclExpression.Create(ktk), TTopazTypeDeclExpression.Create(vtk));
    end;
    stkTask: begin
      Next;
      if Check(stkOf) then begin
        Expect(stkOf);
        Expect(stkIdentifier);
        td := TTopazTypeDeclExpression.Create(FPrevious);
      end else
        td := TTopazTypeDeclExpression.Create(TTopazSourceToken.Create(stkIdentifier, 'AUTO', FPrevious.EndPos, FCurrent.StartPos));

      Result := TTopazTypeDeclTaskExpression.Create(td);
    end;
    else begin
      try
        exf := ElmtExpression(false, true);
        Expect(stkRangeDots);
        ext := ElmtExpression(false, true);
        Result := TTopazTypeDeclRangeExpression.Create(exf, ext);
      except
        on e: exception do begin
          if Assigned(exf) then
            exf.Free;
          if Assigned(ext) then
            ext.Free;

          raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos, secInvalidTypeDeclaration, []);
        end;
      end;
    end;
  end;
end;

function TTopazXParser.ElmtInline: TTopazExpression;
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
  end else raise ETopazSyntaxError.Create(FCurrent.StartPos, FCurrent.EndPos, secInvalidInline, []);
end;

constructor TTopazXParser.Create(AVM: TTopazVirtualMachineBase);
begin
  inherited Create;

  FLexer := TTopazSourceLexer.Create;
  FLexer.Data := TTopazSourceLexerData(AVM.GetPreprocessorEx);
  FHasError := false;
  FLastAttributes := nil;
  FVM := AVM;
end;

destructor TTopazXParser.Destroy;
begin
  if Assigned(FLastAttributes) then
    FreeAndNil(FLastAttributes);

  FLexer.Free;

  inherited Destroy;
end;

procedure TTopazXParser.Parse(const AFileName, ASource: TTopazSourceString; out
  AStatements: TTopazStatements; out AError: TTopazExceptionInfo);
var
  s: TTopazStatement = nil;
  r: TTopazXResolver;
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

    while not Check(stkEOF) do begin
      try
        s := StmtDeclaration(true);
      except
        if Assigned(s) then
          FreeAndNil(s);

        raise;
      end;

      if Assigned(s) then
        AStatements.Add(s)
      else
        break;

      s := nil;
    end;

    r := TTopazXResolver.Create(Self);
    try
      r.Resolve(AStatements, nil);
    finally
      r.Free;
    end;
  except
    on E: ETopazSyntaxError do begin
      AError.Occured := true;
      AError.Message := E.ToString;
      AError.Code := E.Code;
      AError.Kind := ETopazSyntaxError;
      FHasError := true;
    end;
    on E: Exception do begin
      AError.Occured := true;
      AError.Message := TopazOtherErrorName + ': ' + e{%H-}.ToString;
      AError.Code := -1;
      AError.Kind := ETopazException;
      FHasError := true;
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

procedure TTopazXResolver.StartFunction(AReturns: Boolean);
begin
  SetLength(FFuncReturns, Length(FFuncReturns) + 1);
  FFuncReturns[High(FFuncReturns)] := AReturns;
end;

procedure TTopazXResolver.EndFunction;
begin
  Delete(FFuncReturns, High(FFuncReturns), 1);
end;

function TTopazXResolver.ResolveLocalElement(const AToken: TTopazSourceToken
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

procedure TTopazXResolver.DeclareElement(const AToken: TTopazSourceToken);
begin
  if FScopes.Empty then exit;

  FScopes.Last[TopazUpperCase(AToken.Term)] := false;
end;

procedure TTopazXResolver.DefineElement(const AToken: TTopazSourceToken);
begin
  if FScopes.Empty then exit;

  FScopes.Last[TopazUpperCase(AToken.Term)] := true;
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
  i: SizeInt;
begin
  if not Assigned(AStmt) then exit;

  case AKind of
    skExpression:
      Resolve(TTopazExpressionStatement(AStmt).Expression, AThread);
    skBlock, skProtected: begin
      StartScope;
      Resolve(TTopazBlockStatement(AStmt).Statements, AThread);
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
      StartFunction(Assigned(TTopazFuncDeclStatement(AStmt).Prototype.ReturnType));
      Resolve(TTopazFuncDeclStatement(AStmt).Body, AThread);
      EndFunction;
    end;
    skExit, skStop: begin
      if (AKind = skExit) and (Length(FFuncReturns) > 0) and (Assigned(TTopazExitStatement(AStmt).CodeExpression) <> FFuncReturns[High(FFuncReturns)]) then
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

      for i := 0 to TTopazCaseStatement(AStmt).Cases.Count-1 do begin
        Resolve(TTopazCaseStatement(AStmt).Cases[i].Conditions, AThread);
        Resolve(TTopazCaseStatement(AStmt).Cases[i].Statement, AThread);
      end;
    end;

  end;
end;

function TTopazXResolver.Visit(AExpr: TTopazExpression;
  const AKind: TTopazExpressionKind; const AThread: TThread): Pointer;
var
  sc: TTopazXResolverMap;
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
          raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos, secIllegalExpression, []);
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

  end;
end;

procedure TTopazXResolver.Resolve(const AStmts: TTopazStatements;
  const AThread: TThread);
var
  i: SizeInt;
begin
  if Assigned(AStmts) then
    for i := 0 to AStmts.Size-1 do
      Resolve(AStmts[i], AThread);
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

{ TTopazXEmitter }

procedure TTopazXEmitter.InitInternalNames;
var
  i: SizeInt;
begin
  for i := Low(InternalNames) to High(InternalNames) do
    FNames[Hash(InternalNames[i])] := InternalNames[i];
end;

constructor TTopazXEmitter.Create(AVM: TTopazVirtualMachineBase);
begin
  inherited Create;

  FVM := AVM;
  FNames := TTopazXEmitterNames.Create();

  InitInternalNames;
end;

destructor TTopazXEmitter.Destroy;
begin
  FNames.Free;

  inherited Destroy;
end;

procedure TTopazXEmitter.Emit(AStatement: TTopazStatement; out
  ACode: TTopazXRuntimeCode; AModuleID: UInt32);
type
  TRegisters = array of Boolean;
  TUsedRegisters = array of UInt32;
const
  DATAEX_STORE_ARG_SELF = 1;
var
  Registers: TRegisters;
  JumpOffset: SizeInt = 0;

  procedure AddVirtualCode(AVirtualCode: TTopazXVirtualCode); inline;
  begin
    SetLength(ACode, Length(ACode) + 1);
    ACode[High(ACode)] := AVirtualCode;
  end;

  procedure UpdateVirtualCodeBreakpoint(var AVirtualCode: TTopazXVirtualCode; AElement: TTopazAbstractElement); inline;
  begin
    AVirtualCode.HasBreakpoint := AElement.Breakpoint;
  end;

  function GetAvailableRegistry(AElement: TTopazAbstractElement; var AExprRegisters: TUsedRegisters): UInt32;

    procedure AddUsedReg(const RegID: UInt32);
    begin
      SetLength(AExprRegisters, Length(AExprRegisters) + 1);
      AExprRegisters[High(AExprRegisters)] := RegID;
    end;

  var
    i: UInt32;
  begin
    for i := Low(Registers) to High(Registers) do
      if not Registers[i] then begin
        Registers[i] := true;
        AddUsedReg(i);
        exit(i);
      end;

    if Length(Registers) = MAX_REGISTERS_COUNT then
      raise ETopazSyntaxError.Create(AElement.StartPos, AElement.EndPos, secRegistersOverflow, []);

    SetLength(Registers, Min(Length(Registers) * 2, MAX_REGISTERS_COUNT));
    Result := i + 1;
    Registers[Result] := True;
    AddUsedReg(Result);
  end;

  procedure ClearRegistry(var AExprRegisters: TUsedRegisters);
  var
    i: UInt32;
  begin
    if (Length(AExprRegisters) < 0) or not Assigned(AExprRegisters) then
      exit;

    for i := Low(AExprRegisters) to High(AExprRegisters) do
      Registers[AExprRegisters[i]] := false;

    SetLength(AExprRegisters, 0);
  end;

  function GetStringLiteral(AValue: TTopazSourceString; AHash: UInt32 = 0): PtrUInt; inline;
  var
    p: PTopazSourceString;
  begin
    if AHash = 0 then
      AHash := Hash(AValue);

    FNames[AHash];
    p := @FNames.Mutable(AHash)^.Value;

    Result := {%H-}PtrUInt(p);
  end;

  function GetVarConstID(AValue: TTopazVarConstExpression): UInt32;
  var
    t: TTopazSourceString;
  begin
    t := TopazUpperCase(AValue.Identifier.Term);
    Result := Hash(t);
    FNames[Result] := t;
  end;

  function GetType(typexpr: TTopazExpression): UInt32; inline;
  var
    tname, kname, vname: UnicodeString;
    ktyp, vtyp: UInt32;
  begin
    if not Assigned(typexpr) then
      exit(TopazInbuiltBasicHashes[okAuto]);

    case typexpr.Kind of
      ekTypeDecl: begin
        tname := TTopazTypeDeclExpression(typexpr).Identifier.Term;
        Result := Hash(TopazUpperCase(tname));

        if not FVM.HasType(AModuleID, Result) and not FVM.HasGlobalType(Result) then
          raise ETopazSyntaxError.Create(typexpr.StartPos, typexpr.EndPos, secIdentifierNotFound, [tname]);
      end;
      ekTypeDeclArray: begin
        kname := TopazUpperCase(TTopazTypeDeclExpression(TTopazTypeDeclArrayExpression(typexpr).ArrayType).Identifier.Term);
        ktyp := GetType(TTopazTypeDeclArrayExpression(typexpr).ArrayType);
        tname := 'ARRAY(' + kname + ')';

        FVM.GetType(AModuleID, ktyp); // check only
        FVM.AddArrayType('', ktyp, AModuleID);
        Result := Hash(tname);
      end;
      ekTypeDeclMap: begin
        kname := TopazUpperCase(TTopazTypeDeclExpression(TTopazTypeDeclMapExpression(typexpr).KeyType).Identifier.Term);
        vname := TopazUpperCase(TTopazTypeDeclExpression(TTopazTypeDeclMapExpression(typexpr).ValueType).Identifier.Term);
        ktyp := GetType(TTopazTypeDeclMapExpression(typexpr).KeyType);
        vtyp := GetType(TTopazTypeDeclMapExpression(typexpr).ValueType);
        tname := 'MAP(' + kname + ', ' + vname + ')';

        FVM.GetType(AModuleID, ktyp); // check only
        FVM.AddMapType('', ktyp, vtyp, AModuleID);
        Result := Hash(tname);
      end;
      ekTypeDeclTask: begin
        kname := TopazUpperCase(TTopazTypeDeclExpression(TTopazTypeDeclTaskExpression(typexpr).TaskType).Identifier.Term);
        ktyp := GetType(TTopazTypeDeclTaskExpression(typexpr).TaskType);
        tname := 'TASK(' + kname + ')';

        FVM.GetType(AModuleID, ktyp); // check only
        FVM.AddTaskType('', ktyp, AModuleID);
        Result := Hash(tname);
      end;
      ekTypeDeclRange: begin

      end;
    end;
  end;

  procedure AnalyzeDocComment(sdoc: TTopazSourceString; AName: UInt32); inline;
  var
    VirtualCode: TTopazXVirtualCode;
  begin
    if sdoc = '' then exit;

    with VirtualCode do begin
      Reset;
      Instruction := viDoc;
      Modes[msDestination] := rmReference;
      Destination := AName;
      Source.Immediate := GetStringLiteral(sdoc);
    end;

    AddVirtualCode(VirtualCode);
  end;

var
  prevpos: TTopazSourcePosition;

  procedure AnalyzeDocPos(p: TTopazSourcePosition); inline;
  var
    VirtualCode: TTopazXVirtualCode;
  begin
    if (p = TTopazSourcePosition.Empty) or (p = prevpos) or (FVM.OptimizationLevel > tlO1) then
      exit;

    prevpos := p;

    with VirtualCode do begin
      Reset;
      Instruction := viPos;
      Modes[msFirstSource] := rmImmediate;
      Modes[msSecondSource] := rmImmediate;
      Source.First := p.Line;
      Source.Second := p.Column;
    end;

    AddVirtualCode(VirtualCode);
  end;

  function AnalyzeExpression(e: TTopazExpression; var r: TUsedRegisters; a: Boolean; dataex: UInt8 = 0): UInt32;
  var
    h: UInt32;

    procedure AnalyzeInternalPos; inline;
    begin
      AnalyzeDocPos(e.StartPos);
    end;

    function AnalyzeLiteralUnary(var ARegister: UInt32; a: Boolean): Boolean; inline;
    var
      obj, objr: TTopazXManagedObject;
      operand: TTopazObjectKind;
      operation: TTopazSourceTokenKind;
    begin
      obj := TTopazXManagedObject(TTopazXLiteralExpression(TTopazUnaryExpression(e).Operand).ObjectPtr);
      operand := obj.ObjectKind;
      operation := TTopazUnaryExpression(e).Operation.Kind;

      Result := TopazInbuiltOperators.Results[operation, operand, okNone] <> okNone;
      if not Result then
        exit;

      objr := obj.PerformUnaryOperationEx(operation);

      if not Assigned(objr) then
        exit(false);

      TTopazXLiteralExpression(TTopazUnaryExpression(e).Operand).ObjectPtr := objr;
      objr.IsLiteral := true;
      if not obj.IsManaged then
        obj.Free;

      ARegister := AnalyzeExpression(TTopazXLiteralExpression(TTopazUnaryExpression(e).Operand), r, a);
    end;

    function AnalyzeLiteralBinary(var ARegister: UInt32; a: Boolean): Boolean; inline;
    var
      objl, objr, objres: TTopazXManagedObject;
      operandl, operandr, ures: TTopazObjectKind;
      operation: TTopazSourceTokenKind;
    begin
      objl := TTopazXManagedObject(TTopazXLiteralExpression(TTopazBinaryExpression(e).Left).ObjectPtr);
      objr := TTopazXManagedObject(TTopazXLiteralExpression(TTopazBinaryExpression(e).Right).ObjectPtr);
      operandl := objl.ObjectKind;
      operandr := objr.ObjectKind;
      operation := TTopazBinaryExpression(e).Operation.Kind;
      ures := TopazInbuiltOperators.Results[operation, operandl, operandr];

      Result := ures <> okNone;
      if not Result then
        exit;

      objres := objl.PerformBinaryOperationEx(objr, operation);

      if not Assigned(objres) then
        exit(false);

      TTopazXLiteralExpression(TTopazBinaryExpression(e).Left).ObjectPtr := objres;
      objres.IsLiteral := true;
      if not objl.IsManaged then
        objl.Free;

      ARegister := AnalyzeExpression(TTopazXLiteralExpression(TTopazBinaryExpression(e).Left), r, a);
    end;

  var
    VirtualCode, VirtualCodeEx: TTopazXVirtualCode;
    Reg, i, j, lpos, clen: SizeInt;
    rcopy: TRegisters;
    urcopy: TUsedRegisters;
    expr, exprv: TTopazExpression;
  begin
    case e.Kind of
      ekLiteral: begin
        with VirtualCode do begin
          Reset;
          Instruction := viStore;
          Modes[msDestination] := rmRegister;
          Destination := GetAvailableRegistry(e, r);
          Source.Immediate := {%H-}PtrUInt(FVM.GetLiteralEx(e));
          StoredAsArgument := a;
        end;

        UpdateVirtualCodeBreakpoint(VirtualCode, e);
        AddVirtualCode(VirtualCode);

        Result := VirtualCode.Destination;
      end;
      ekVarConst:
        Result := GetVarConstID(TTopazVarConstExpression(e));
      ekUnary: begin
        if (TTopazUnaryExpression(e).Operand.Kind = ekLiteral) and
          AnalyzeLiteralUnary(Result, a) then exit;

        with VirtualCode do begin
          Reset;
          Instruction := TokenKindToVI(TTopazUnaryExpression(e).Operation.Kind);

          if TTopazUnaryExpression(e).Operand.Kind.EmitsVarRef then begin
            Reg := GetAvailableRegistry(e, r);
            Modes[msFirstSource] := rmReference;
            Source.First := GetVarConstID(TTopazVarConstExpression(TTopazUnaryExpression(e).Operand));
          end else begin
            Reg := AnalyzeExpression(TTopazUnaryExpression(e).Operand, r, false);
            Modes[msFirstSource] := rmRegister;
            Source.First := Reg;
          end;

          Modes[msDestination] := rmRegister;
          Destination := Reg;
          StoredAsArgument := a;
        end;

        AnalyzeInternalPos;
        UpdateVirtualCodeBreakpoint(VirtualCode, e);
        AddVirtualCode(VirtualCode);
        Result := VirtualCode.Destination;
      end;
      ekBinary: begin
        if (TTopazBinaryExpression(e).Left.Kind = ekLiteral) and
          (TTopazBinaryExpression(e).Right.Kind = ekLiteral) and
          AnalyzeLiteralBinary(Result, a) then exit;

        with VirtualCode do begin
          Reset;
          Instruction := TokenKindToVI(TTopazBinaryExpression(e).Operation.Kind, True);

          if TTopazBinaryExpression(e).Left.Kind.EmitsVarRef then begin
            Modes[msFirstSource] := rmReference;
            Source.First := GetVarConstID(TTopazVarConstExpression(TTopazBinaryExpression(e).Left));
          end else begin
            Modes[msFirstSource] := rmRegister;
            Source.First := AnalyzeExpression(TTopazBinaryExpression(e).Left, r, false);
          end;

          if TTopazBinaryExpression(e).Right.Kind.EmitsVarRef then begin
            Modes[msSecondSource] := rmReference;
            Source.Second := GetVarConstID(TTopazVarConstExpression(TTopazBinaryExpression(e).Right));
          end else begin
            Modes[msSecondSource] := rmRegister;
            Source.Second := AnalyzeExpression(TTopazBinaryExpression(e).Right, r, false);
          end;

          Modes[msDestination] := rmRegister;
          if (TTopazBinaryExpression(e).Left.Kind.EmitsVarRef) and
            (TTopazBinaryExpression(e).Right.Kind.EmitsVarRef) then
            Destination := GetAvailableRegistry(e, r)
          else if TTopazBinaryExpression(e).Left.Kind.EmitsVarRef then
            Destination := Source.Second
          else
            Destination := Source.First;

          StoredAsArgument := a;
        end;

        AnalyzeInternalPos;
        UpdateVirtualCodeBreakpoint(VirtualCode, e);
        AddVirtualCode(VirtualCode);
        Result := VirtualCode.Destination;
      end;
      ekAssignment: begin
        h := Hash(TopazUpperCase(TTopazAssignmentExpression(e).Identifier.Term));
        Result := h;

        VirtualCode.Reset;
        VirtualCode.Modes[msDestination] := rmReference;
        VirtualCode.Destination := h;
        VirtualCode.StoredAsArgument := a;

        Reg := AnalyzeExpression(TTopazAssignmentExpression(e).Value, r, false);
        AnalyzeInternalPos;

        if TTopazAssignmentExpression(e).Operation.Kind in TopazShortAssignments then begin
          VirtualCode.Instruction := TokenKindToVI(TTopazAssignmentExpression(e).Operation.Kind, True);
          VirtualCode.Modes[msFirstSource] := rmReference;
          VirtualCode.Source.First := h;
          VirtualCode.Source.Second := Reg;

          if TTopazAssignmentExpression(e).Value.Kind.EmitsVarRef then
            VirtualCode.Modes[msSecondSource] := rmReference
          else
            VirtualCode.Modes[msSecondSource] := rmRegister;
        end else begin
          VirtualCode.Instruction := viMov;
          VirtualCode.Source.First := Reg;

          if TTopazAssignmentExpression(e).Value.Kind.EmitsVarRef then
            VirtualCode.Modes[msFirstSource] := rmReference
          else
            VirtualCode.Modes[msFirstSource] := rmRegister;
        end;

        UpdateVirtualCodeBreakpoint(VirtualCode, e);
        AddVirtualCode(VirtualCode);
      end;
      ekComplexAssignment: begin
        VirtualCode.Reset;

        case TTopazComplexAssignmentExpression(e).Element.Kind of
          ekRetrieve: ;
          ekInherited: ;
          ekCall: ; // map call
        end;
        // todo

        AnalyzeInternalPos;
      end;
      ekList: begin
        VirtualCode.Reset;
        VirtualCode.Instruction := viNewArray;
        VirtualCode.Destination := GetAvailableRegistry(e, r);
        VirtualCode.Modes[msDestination] := rmRegister;
        VirtualCode.Source.First := TTopazPackExpression(TTopazListExpression(e).Elements).Elements.Count;
        VirtualCode.Modes[msFirstSource] := rmImmediate;
        VirtualCode.StoredAsArgument := a;

        for i := 0 to VirtualCode.Source.First-1 do begin
          expr := TTopazPackExpression(TTopazListExpression(e).Elements).Elements[i];

          if not expr.Kind.EmitsVarRef then begin
            AnalyzeExpression(expr, r, true);
            continue;
          end;

          VirtualCodeEx.Reset;
          VirtualCodeEx.Instruction := viMov;
          VirtualCodeEx.Modes[msFirstSource] := rmReference;
          VirtualCodeEx.Source.First := AnalyzeExpression(expr, r, true);
          VirtualCodeEx.Modes[msDestination] := rmRegister;
          VirtualCodeEx.Destination := GetAvailableRegistry(expr, r);
          VirtualCodeEx.StoredAsArgument := true;
          UpdateVirtualCodeBreakpoint(VirtualCodeEx, expr);
          AddVirtualCode(VirtualCodeEx);
        end;

        Result := VirtualCode.Destination;
        UpdateVirtualCodeBreakpoint(VirtualCode, e);
        AnalyzeInternalPos;
        AddVirtualCode(VirtualCode);
      end;
      ekMap: begin
        VirtualCode.Reset;
        VirtualCode.Instruction := viNewMap;
        VirtualCode.Destination := GetAvailableRegistry(e, r);
        VirtualCode.Modes[msDestination] := rmRegister;
        VirtualCode.Source.First := TTopazPackExpression(TTopazMapExpression(e).Keys).Elements.Count;
        VirtualCode.Modes[msFirstSource] := rmImmediate;
        VirtualCode.StoredAsArgument := a;

        for i := 0 to VirtualCode.Source.First-1 do begin
          expr := TTopazPackExpression(TTopazMapExpression(e).Keys).Elements[i];
          exprv := TTopazPackExpression(TTopazMapExpression(e).Values).Elements[i];

          VirtualCodeEx.Reset;
          VirtualCodeEx.Instruction := viMov;
          VirtualCodeEx.Modes[msFirstSource] := rmReference;
          VirtualCodeEx.Modes[msDestination] := rmRegister;
          VirtualCodeEx.StoredAsArgument := true;

          if not expr.Kind.EmitsVarRef then
            AnalyzeExpression(expr, r, true)
          else begin
            VirtualCodeEx.Source.First := AnalyzeExpression(expr, r, true);
            VirtualCodeEx.Destination := GetAvailableRegistry(expr, r);
            UpdateVirtualCodeBreakpoint(VirtualCodeEx, expr);
            AddVirtualCode(VirtualCodeEx);
          end;

          if not exprv.Kind.EmitsVarRef then
            AnalyzeExpression(exprv, r, true)
          else begin
            VirtualCodeEx.Source.First := AnalyzeExpression(exprv, r, true);
            VirtualCodeEx.Destination := GetAvailableRegistry(exprv, r);
            UpdateVirtualCodeBreakpoint(VirtualCodeEx, exprv);
            AddVirtualCode(VirtualCodeEx);
          end;
        end;

        VirtualCode.Source.First *= 2;
        Result := VirtualCode.Destination;
        UpdateVirtualCodeBreakpoint(VirtualCode, e);
        AnalyzeInternalPos;
        AddVirtualCode(VirtualCode);
      end;
      ekEnhancedString: begin
        VirtualCode.Reset;
        VirtualCode.Instruction := viMov;
        VirtualCode.Modes[msFirstSource] := rmRegister;
        VirtualCode.Source.First := AnalyzeExpression(TTopazEnhancedStringExpression(e).Elements[0], r, false);
        VirtualCode.Modes[msDestination] := rmRegister;
        VirtualCode.Destination := GetAvailableRegistry(TTopazEnhancedStringExpression(e).Elements[0], r);
        Result := VirtualCode.Destination;
        UpdateVirtualCodeBreakpoint(VirtualCode, e);
        AnalyzeInternalPos;

        if TTopazEnhancedStringExpression(e).Elements.Size < 2 then begin
          VirtualCode.StoredAsArgument := a;
          AddVirtualCode(VirtualCode);
        end else begin
          AddVirtualCode(VirtualCode);

          for i := 1 to TTopazEnhancedStringExpression(e).Elements.Size-1 do begin
            VirtualCodeEx.Reset;
            VirtualCodeEx.Instruction := viAdd;
            VirtualCodeEx.Destination := VirtualCode.Destination;
            VirtualCodeEx.Modes[msDestination] := VirtualCode.Modes[msDestination];
            VirtualCodeEx.Source.First := VirtualCodeEx.Destination;
            VirtualCodeEx.Modes[msFirstSource] := VirtualCodeEx.Modes[msDestination];

            if TTopazEnhancedStringExpression(e).Elements[i].Kind.EmitsVarRef then
              VirtualCodeEx.Modes[msSecondSource] := rmReference
            else
              VirtualCodeEx.Modes[msSecondSource] := rmRegister;

            rcopy := Copy(Registers);
            urcopy := Copy(r);
            VirtualCodeEx.Source.Second := AnalyzeExpression(TTopazEnhancedStringExpression(e).Elements[i], urcopy, false);
            VirtualCodeEx.StoredAsArgument := a and (i = TTopazEnhancedStringExpression(e).Elements.Size-1);
            AddVirtualCode(VirtualCodeEx);
            Registers := rcopy;
          end;
        end;
      end;
      ekCall: begin
        if TTopazPackExpression(TTopazCallExpression(e).Arguments).Elements.Size > MAX_ARGUMENTS_COUNT then
          raise ETopazSyntaxError.Create(e.StartPos, e.EndPos, secMaxArguments, [MAX_ARGUMENTS_COUNT]);

        if TTopazCallExpression(e).ArrayStyled then begin
          VirtualCodeEx.Reset;
          VirtualCodeEx.Instruction := viMov;
          VirtualCodeEx.Modes[msDestination] := rmRegister;
          VirtualCodeEx.Destination := GetAvailableRegistry(TTopazCallExpression(e).Callee, r);
          VirtualCodeEx.StoredAsArgument := true;
          AddVirtualCode(VirtualCodeEx);
          lpos := High(ACode);
        end;

        clen := TTopazPackExpression(TTopazCallExpression(e).Arguments).Elements.Size;
        VirtualCodeEx.Reset;
        VirtualCodeEx.Instruction := viMov;
        VirtualCodeEx.Modes[msFirstSource] := rmReference;
        VirtualCodeEx.Modes[msDestination] := rmRegister;
        VirtualCodeEx.StoredAsArgument := true;

        for i := 0 to clen - 1 do begin
          with VirtualCode do begin
            Reset;
            expr := TTopazPackExpression(TTopazCallExpression(e).Arguments).Elements[i];

            if expr.Kind = ekNamedParam then begin
              VirtualCode.Instruction := viNewMapArgs;
              VirtualCode.Destination := GetAvailableRegistry(e, r);
              VirtualCode.Modes[msDestination] := rmRegister;
              VirtualCode.Source.First := (clen - i) * 2;
              VirtualCode.Modes[msFirstSource] := rmImmediate;
              VirtualCode.StoredAsArgument := true;

              for j := i to clen - 1 do begin
                expr := TTopazPackExpression(TTopazCallExpression(e).Arguments).Elements[j];

                if not TTopazNamedPackExpressionItem(expr).Name.Kind.EmitsVarRef then
                  AnalyzeExpression(TTopazNamedPackExpressionItem(expr).Name, r, true)
                else begin
                  VirtualCodeEx.Source.First := AnalyzeExpression(TTopazNamedPackExpressionItem(expr).Name, r, true);
                  VirtualCodeEx.Destination := GetAvailableRegistry(TTopazNamedPackExpressionItem(expr).Name, r);
                  UpdateVirtualCodeBreakpoint(VirtualCodeEx, TTopazNamedPackExpressionItem(expr).Name);
                  AddVirtualCode(VirtualCodeEx);
                end;

                if not TTopazNamedPackExpressionItem(expr).Value.Kind.EmitsVarRef then
                  AnalyzeExpression(TTopazNamedPackExpressionItem(expr).Value, r, true)
                else begin
                  VirtualCodeEx.Source.First := AnalyzeExpression(TTopazNamedPackExpressionItem(expr).Value, r, true);
                  VirtualCodeEx.Destination := GetAvailableRegistry(TTopazNamedPackExpressionItem(expr).Value, r);
                  UpdateVirtualCodeBreakpoint(VirtualCodeEx, TTopazNamedPackExpressionItem(expr).Value);
                  AddVirtualCode(VirtualCodeEx);
                end;
              end;

              AddVirtualCode(VirtualCode);

              clen := i + 1;
              break;
            end;

            if not expr.Kind.EmitsVarRef then begin
              AnalyzeExpression(expr, r, true);
              continue;
            end;

            Instruction := viMov;
            Modes[msFirstSource] := rmReference;
            Source.First := AnalyzeExpression(expr, r, true);
            Modes[msDestination] := rmRegister;
            Destination := GetAvailableRegistry(expr, r);
            StoredAsArgument := true;
          end;

          UpdateVirtualCodeBreakpoint(VirtualCode, expr);
          AnalyzeInternalPos;
          AddVirtualCode(VirtualCode);
        end;

        with VirtualCode do begin
          Reset;
          StoredAsArgument := a;

          if TTopazCallExpression(e).ArrayStyled then
            Instruction := viMapCall
          else
            Instruction := viCall;

          if TTopazCallExpression(e).Callee.Kind = ekRetrieve then
            Reg := DATAEX_STORE_ARG_SELF
          else
            Reg := 0;

          Source.First := AnalyzeExpression(TTopazCallExpression(e).Callee, r, false, Reg);

          if TTopazCallExpression(e).Callee.Kind.EmitsVarRef then
            Modes[msFirstSource] := rmReference
          else
            Modes[msFirstSource] := rmRegister;

          Source.Second := clen;
          if Instruction = viMapCall then
            Source.Second += 1;

          Modes[msSecondSource] := rmImmediate;
          Destination := GetAvailableRegistry(e, r);
          Modes[msDestination] := rmRegister;

          if Instruction = viMapCall then begin
            ACode[lpos].Modes[msFirstSource] := Modes[msFirstSource];
            ACode[lpos].Source.First := Source.First;
          end;
        end;

        Result := VirtualCode.Destination;
        UpdateVirtualCodeBreakpoint(VirtualCode, e);
        AnalyzeInternalPos;
        AddVirtualCode(VirtualCode);
      end;
      ekRetrieve: begin
        with VirtualCode do begin
          Reset;
          Instruction := viMemb;
          StoredAsArgument := a;
          Destination := GetAvailableRegistry(e, r);
          Modes[msDestination] := rmRegister;
          Source.First := AnalyzeExpression(TTopazRetrieveExpression(e).Element, r, (dataex and DATAEX_STORE_ARG_SELF) <> 0);

          if TTopazRetrieveExpression(e).Element.Kind.EmitsVarRef then
            Modes[msFirstSource] := rmReference
          else
            Modes[msFirstSource] := rmRegister;

          h := Hash(TopazUpperCase(TTopazRetrieveExpression(e).Identifier.Term));
          FNames[h] := TopazUpperCase(TTopazRetrieveExpression(e).Identifier.Term);
          Source.Second := h;
          Modes[msSecondSource] := rmReference;
        end;

        Result := VirtualCode.Destination;
        UpdateVirtualCodeBreakpoint(VirtualCode, e);
        AnalyzeInternalPos;
        AddVirtualCode(VirtualCode);
      end;
      ekRef: begin
        with VirtualCode do begin
          Reset;
          Instruction := viRef;
          StoredAsArgument := a;
          Destination := GetAvailableRegistry(e, r);
          Modes[msDestination] := rmRegister;
          //Source.Immediate := ;
        end;

        Result := VirtualCode.Destination;
        UpdateVirtualCodeBreakpoint(VirtualCode, e);
        AnalyzeInternalPos;
        AddVirtualCode(VirtualCode);
      end;

    end;
  end;

  procedure AnalyzeStatement(s: TTopazStatement; var r: TUsedRegisters); forward;

  procedure AnalyzeFuncStatement(s: TTopazFuncDeclStatement);
  var
    i, sizepos: SizeInt;
    fproto: TTopazFunctionPrototype;
    attrmode: Byte;
    hk: TTopazHintDirectiveKind;
    hks: TTopazHintDirectiveKinds = [];
    pfl: TTopazFunctionPrototypeFlag;
    txt: TTopazSourceString;
    VirtualCode: TTopazXVirtualCode;
    excodes: array of TTopazXVirtualCode = nil;
    fregs: TUsedRegisters = nil;
    extinfo: record
      libname, funcname: UnicodeString;
      delayed: Boolean;
      cc: Byte;
    end;

    function ExtractObject(AExpr: TTopazExpression): Pointer; inline;
    begin
      Result := nil;

      case AExpr.Kind of
        ekLiteral:
          Result := FVM.GetLiteralEx(AExpr);
        ekAssignment:
          Result := FVM.GetLiteralEx(TTopazAssignmentExpression(AExpr).Value);
        else raise ETopazSyntaxError.Create(s.Attributes[i].Params.StartPos, s.Attributes[i].Params.EndPos, secIllegalExpression, []);
      end;
    end;

    function ExtractObjectData(AObject: Pointer): Pointer; inline;
    begin
      Result := FVM.GetObjectDataPtr(AObject);
    end;

    procedure AnalyzeHint; inline;
    var
      msg: TTopazSourceString = '';
    begin
      if hk in hks then
        raise ETopazSyntaxError.Create(s.Attributes[i].Name.StartPos, s.Attributes[i].Name.EndPos, secDirectiveExists, [TTopazSourceString(hk)]);

      if Assigned(s.Attributes[i].Params) then begin
        if (s.Attributes[i].Params.Kind <> ekPack)
          or (TTopazPackExpression(s.Attributes[i].Params).Elements.Count <> 1) then
            raise ETopazSyntaxError.Create(s.Attributes[i].Params.StartPos, s.Attributes[i].Params.EndPos, secIllegalExpression, []);

        msg := TTopazSourceString(ExtractObjectData(TTopazPackExpression(s.Attributes[i].Params).Elements[0]));
      end;

      VirtualCode.Reset;
      VirtualCode.Instruction := viFuncHint;
      VirtualCode.Modes[msDestination] := rmImmediate;
      VirtualCode.Destination := UInt32(hk);
      VirtualCode.Source.Immediate := GetStringLiteral(msg);
      Insert(VirtualCode, excodes, 0);
    end;

    procedure AnalyzeFlag(AFlag: TTopazFunctionPrototypeFlag; AName: TTopazSourceString); inline;
    begin
      if Assigned(s.Attributes[i].Params) then
        raise ETopazSyntaxError.Create(s.Attributes[i].Params.StartPos, s.Attributes[i].Params.EndPos, secIllegalExpression, []);

      if AFlag in fproto.Flags then
        raise ETopazSyntaxError.Create(s.Attributes[i].Name.StartPos, s.Attributes[i].Name.EndPos, secDirectiveExists, [AName])
      else
        fproto.Flags += [AFlag];
    end;

    procedure AnalyzeExternal(AAttr: TTopazAttributeExpression); // todo: check attribute types

      procedure ProcessLibName(AElement: TTopazExpression); inline;
      begin
        extinfo.libname := Copy(UnicodeString(ExtractObjectData(ExtractObject(AElement))), 1);
      end;

      procedure ProcessFuncName(AElement: TTopazExpression); inline;
      begin
        extinfo.funcname := Copy(UnicodeString(ExtractObjectData(ExtractObject(AElement))), 1);
      end;

      procedure ProcessDelayed(AElement: TTopazExpression); inline;
      begin
        extinfo.delayed := Boolean(ExtractObjectData(ExtractObject(AElement))^);
      end;

      procedure ProcessCC(AElement: TTopazExpression); inline;
      begin
        case TopazUpperCase(UnicodeString(ExtractObjectData(ExtractObject(AElement)))) of
          'REGISTER':
            extinfo.cc := 0;
          'PASCAL':
            extinfo.cc := 1;
          'CDECL':
            extinfo.cc := 2;
          'STDCALL':
            extinfo.cc := 3;
          'SAFECALL':
            extinfo.cc := 4;
          else raise ETopazSyntaxError.Create(AElement.StartPos, AElement.EndPos, secIllegalExpression, []);
        end;
      end;

    var
      j: Byte;
      attrexpr: TTopazExpression;
    begin
      if fpfExternal in fproto.Flags then
        raise ETopazSyntaxError.Create(AAttr.Name.StartPos, AAttr.Name.EndPos, secDirectiveExists, ['External']);

      fproto.Flags += [fpfExternal];

      if not Assigned(AAttr.Params) or (TTopazPackExpression(AAttr.Params).Elements.Count > 3) then
        raise ETopazSyntaxError.Create(AAttr.Name.StartPos, AAttr.Name.EndPos, secIllegalExpression, []);

      if TTopazPackExpression(AAttr.Params).Elements.Count = 1 then begin
        attrexpr := TTopazPackExpression(AAttr.Params).Elements[0];

        if attrexpr.Kind = ekAssignment then begin
          if TopazUpperCase(TTopazAssignmentExpression(attrexpr).Identifier.Term) <> 'LIBRARY' then
            raise ETopazSyntaxError.Create(
              TTopazAssignmentExpression(attrexpr).Identifier.StartPos,
              TTopazAssignmentExpression(attrexpr).Identifier.EndPos,
              secInvalidAssignment, []
            );

          ProcessLibName(TTopazAssignmentExpression(attrexpr).Value);
        end else ProcessLibName(attrexpr);
      end else begin
        for j := 0 to TTopazPackExpression(AAttr.Params).Elements.Count-1 do begin
          attrexpr := TTopazPackExpression(AAttr.Params).Elements[j];

          case TopazUpperCase(TTopazAssignmentExpression(attrexpr).Identifier.Term) of
            'LIBRARY': ProcessLibName(TTopazAssignmentExpression(attrexpr).Value);
            'NAME': ProcessFuncName(TTopazAssignmentExpression(attrexpr).Value);
            'DELAYED': ProcessDelayed(TTopazAssignmentExpression(attrexpr).Value);
            'CALLINGCONVENTION': ProcessCC(TTopazAssignmentExpression(attrexpr).Value);
            else raise ETopazSyntaxError.Create(attrexpr.StartPos, attrexpr.EndPos, secInvalidAssignment, []);
          end;
        end;
      end;

      if extinfo.libname = '' then
        raise ETopazSyntaxError.Create(AAttr.Name.StartPos, AAttr.Name.EndPos, secIllegalExpression, []);

      if extinfo.funcname = '' then
        extinfo.funcname := s.Name.Term;
    end;

    procedure AnalyzeNative(s: TTopazFuncDeclStatement);
    var
      code: TTopazJITCode = nil;
      ptr: Pointer = nil;
    begin
      if not IsNativeTopazSupported then
        raise ETopazSyntaxError.Create(s.StartPos, s.EndPos, secUnsupportedNativeArch, [{$i %FPCTargetCPU%}]);

      EmitMachineCode(FVM, s, code);

      if (Length(code) < 1) or not ExecutableMemoryManager.Add(code, ptr) then
        raise ETopazRuntimeError.Create(recVirtualMemory, [], s.EndPos);


    end;

  var
    prevoffset: SizeInt = 0;
  begin
    fproto := Default(TTopazFunctionPrototype);
    fproto.Flags := s.Prototype.Flags;
    FillChar(extinfo{%H-}, SizeOf(extinfo), 0);
    extinfo.cc := {$ifdef Windows}3{$else}2{$endif};

    if Assigned(s.Attributes) then
    for i := 0 to s.Attributes.Count-1 do begin
      attrmode := 0;
      txt := '';

      if (s.Attributes[i].Name.Kind = ekVarConst) then
      case TTopazVarConstExpression(s.Attributes[i].Name).Identifier.Term of
        'DEPRECATED': begin
          hk := hdDeprecated;
          attrmode := 1;
        end;
        'EXPERIMENTAL': begin
          hk := hdExperimental;
          attrmode := 1;
        end;
        'PLATFORM': begin
          hk := hdPlatform;
          attrmode := 1;
        end;
        'UNIMPLEMENTED': begin
          hk := hdUnimplemented;
          attrmode := 1;
        end;
        'MESSAGE': begin
          hk := hdMessage;
          attrmode := 1;
        end;
        'WARNING': begin
          hk := hdWarning;
          attrmode := 1;
        end;
        'ASYNC': begin
          txt := 'Async';
          pfl := fpfAsync;
          attrmode := 2;

          if fpfExternal in fproto.Flags then
            raise ETopazSyntaxError.Create(s.Attributes[i].Params.StartPos, s.Attributes[i].Params.EndPos, secIllegalExpression, []);
        end;
        'VARARGS': begin
          txt := 'VarArgs';
          pfl := fpfVariadic;
          attrmode := 2;
        end;
        'MAPARGS': begin
          txt := 'MapArgs';
          pfl := fpfMappedArgs;
          attrmode := 2;

          if fpfExternal in fproto.Flags then
            raise ETopazSyntaxError.Create(s.Attributes[i].Params.StartPos, s.Attributes[i].Params.EndPos, secIllegalExpression, []);
        end;
        'INTERNAL': begin
          txt := 'Internal';
          pfl := fpfInternal;
          attrmode := 2;
        end;
        'NATIVE': begin
          txt := 'Native';
          pfl := fpfNative;
          attrmode := 2;
        end;
        'EXTERNAL': begin
          attrmode := 3;

          if [fpfAsync, fpfMappedArgs] * fproto.Flags <> [] then
            raise ETopazSyntaxError.Create(s.Attributes[i].Params.StartPos, s.Attributes[i].Params.EndPos, secIllegalExpression, []);
        end
        else attrmode := 255;
      end;

      case attrmode of
        0: continue;
        1: AnalyzeHint;
        2: AnalyzeFlag(pfl, txt);
        3: AnalyzeExternal(s.Attributes[i]);
        255: ;
      end;
    end;

    if Assigned(s.Prototype.ReturnType) then
      fproto.ReturnXType := FVM.GetType(AModuleID, GetType(s.Prototype.ReturnType));

    for i := 0 to s.Prototype.Params.Count-1 do begin
      fproto.AddParam(
        TopazUpperCase(s.Prototype.Params[i].Name.Term),
        TTopazFunctionPrototypeParamProperty.Create(
          FVM.GetType(AModuleID, GetType(s.Prototype.Params[i].ParamXType)),
          s.Prototype.Params[i].ParamRefType,
          FVM.GetLiteralEx(s.Prototype.Params[i].DefaultValue)
        )
      );
    end;

    fproto.UpdateHash;
    FVM.FunctionPrototype[fproto.HashCache] := @fproto;

    VirtualCode.Reset;
    VirtualCode.Instruction := viFuncDecl;
    VirtualCode.Modes[msDestination] := rmReference;
    VirtualCode.Destination := Hash(TopazUpperCase(s.Name.Term));
    VirtualCode.Source.Immediate := fproto.HashCache;
    AddVirtualCode(VirtualCode);
    FNames[VirtualCode.Destination] := TopazUpperCase(s.Name.Term);
    VirtualCode.Reset;

    if fpfExternal in fproto.Flags then begin
      VirtualCode.Instruction := viFuncExt;
      VirtualCode.Modes[msFirstSource] := rmReference;
      VirtualCode.Modes[msSecondSource] := rmReference;
      VirtualCode.Modes[msDestination] := rmImmediate;
      VirtualCode.Source.First := Hash(extinfo.libname);
      VirtualCode.Source.Second := Hash(extinfo.funcname);
      VirtualCode.Destination := Ord(extinfo.delayed) or (extinfo.cc << 1);
      AddVirtualCode(VirtualCode);

      FNames[VirtualCode.Source.First] := extinfo.libname;
      FNames[VirtualCode.Source.Second] := extinfo.funcname;
    end else if fpfNative in fproto.Flags then
      AnalyzeNative(s)
    else if not (fpfInternal in fproto.Flags) then begin
      VirtualCode.Instruction := viFuncImpl;
      AddVirtualCode(VirtualCode);
      sizepos := High(ACode);
      prevoffset := JumpOffset;
      JumpOffset := Length(ACode);

      if Assigned(fproto.ReturnXType) then begin
        VirtualCode.Reset;
        VirtualCode.Instruction := viVar;
        VirtualCode.Source.Immediate := {%H-}PtrUInt(@InternalNames[0]);
        VirtualCode.Destination := GetType(s.Prototype.ReturnType);
        VirtualCode.Modes[msDestination] := rmReference;
        AddVirtualCode(VirtualCode);
      end;

      if Assigned(s.Body) then begin
        if s.Body.Kind <> skBlock then
          AnalyzeStatement(s.Body, fregs)
        else for i := 0 to TTopazBlockStatement(s.Body).Statements.Count-1 do
          AnalyzeStatement(TTopazBlockStatement(s.Body).Statements[i], fregs);
      end;

      if not (ACode[High(ACode)].Instruction in [viStop, viExit]) then begin
        VirtualCode.Reset;
        VirtualCode.Instruction := viExit;
        AddVirtualCode(VirtualCode);
      end;

      JumpOffset := prevoffset;
      ACode[sizepos].Source.Immediate := High(ACode) - sizepos;
    end;

    for i := Low(excodes) to High(excodes) do
      AddVirtualCode(excodes[i]);
  end;

  procedure HandleDuplicatedTypes(s: TTopazStatement; AID: UInt32; AName: TTopazSourceString); inline;
  begin
    if FVM.HasGlobalType(AID) or FVM.HasType(AModuleID, AID) then
      raise ETopazSyntaxError.Create(s.StartPos, s.EndPos, secDuplicateIdentifier, [AName]);
  end;

  procedure AnalyzeBasicTypeDeclStatement(s: TTopazBasicTypeDeclStatement);
  var
    name: TTopazSourceString;
    hname: UInt32;
  begin
    name := TopazUpperCase(s.Name.Term);
    hname := Hash(name);
    HandleDuplicatedTypes(s, hname, name);

    case s.BaseType.Kind of
      ekTypeDecl:
        FVM.AddAliasType(
          name,
          Hash(TopazUpperCase(TTopazTypeDeclExpression(s.BaseType).Identifier.Term)),
          AModuleID
        );
      ekTypeDeclArray:
        FVM.AddArrayType(
          name,
          Hash(TopazUpperCase(TTopazTypeDeclExpression(TTopazTypeDeclArrayExpression(s.BaseType).ArrayType).Identifier.Term)),
          AModuleID
        );
      ekTypeDeclMap:
        FVM.AddMapType(
          name,
          Hash(TopazUpperCase(TTopazTypeDeclExpression(TTopazTypeDeclMapExpression(s.BaseType).KeyType).Identifier.Term)),
          Hash(TopazUpperCase(TTopazTypeDeclExpression(TTopazTypeDeclMapExpression(s.BaseType).ValueType).Identifier.Term)),
          AModuleID
        );
      // todo
    end;
  end;

  procedure AnalyzeRecordUnionDeclStatement(s: TTopazRecordUnionDeclStatement);

    function AnalyzeRecordField(AFieldDecl: TTopazRecordUnionDeclStatementField): Pointer;
    var
      typ: Pointer = nil;
      subfields: array of Pointer = nil;
      i, j: SizeInt;
    begin
      Result := nil;

      if AFieldDecl.Decl.HasSubDecl then begin
        SetLength(subfields, AFieldDecl.Decl.SubDecl.Fields.Count);

        for i := Low(subfields) to High(subfields) do begin
          subfields[i] := AnalyzeRecordField(AFieldDecl.Decl.SubDecl.Fields[i]);

          if not Assigned(subfields[i]) then begin
            for j := Low(subfields) to i - 1 do
              FreeAndNil(subfields[i]);
            exit;
          end;
        end;

        Result := FVM.CreateRecordField(TopazUpperCase(AFieldDecl.Name.Term), subfields);
      end else begin
        try
          typ := FVM.GetType(AModuleID, GetType(AFieldDecl.Decl.Typ));
        except
          exit;
        end;

        Result := FVM.CreateRecordField(TopazUpperCase(AFieldDecl.Name.Term), typ, AFieldDecl.Count);
      end;
    end;

  var
    name: TTopazSourceString;
    hname: UInt32;
    fields: array of Pointer = nil;
    i, j: SizeInt;
    initc, finalc: TTopazVirtualByteCode;
    VirtualCode: TTopazXVirtualCode;
  begin
    name := TopazUpperCase(s.Name.Term);
    hname := Hash(name);
    HandleDuplicatedTypes(s, hname, name);
    SetLength(fields, s.Fields.Count);
    VirtualCode.Reset;

    for i := Low(fields) to High(fields) do begin
      fields[i] := AnalyzeRecordField(s.Fields[i]);

      if not Assigned(fields[i]) then begin
        for j := Low(fields) to i - 1 do
          FreeAndNil(fields[i]);
        raise ETopazSyntaxError.Create(s.Fields[i].Name.StartPos, s.Fields[i].Name.EndPos, secInvalidTypeDeclaration, []);
      end;
    end;

    if Assigned(s.Initializer) then begin
      Emit(s.Initializer, initc, AModuleID);
      if not (s.Initializer.Kind in [skProtected, skBlock]) then begin
        VirtualCode.Instruction := viPushSF; // todo: fix - destination
        Insert(VirtualCode, initc, 0);
        VirtualCode.Instruction := viPopSF;
        Insert(VirtualCode, initc, Length(initc));
      end;
    end else initc := nil;

    if Assigned(s.Finalizer) then begin
      Emit(s.Finalizer, finalc, AModuleID);
      if not (s.Finalizer.Kind in [skProtected, skBlock]) then begin
        VirtualCode.Instruction := viPushSF;
        Insert(VirtualCode, finalc, 0);
        VirtualCode.Instruction := viPopSF;
        Insert(VirtualCode, finalc, Length(finalc));
      end;
    end else finalc := nil;

    FVM.AddRecordType(name, s.IsUnion, fields, initc, finalc, AModuleID);
  end;

  procedure AnalyzeStatement(s: TTopazStatement; var r: TUsedRegisters);
  var
    h, vreg: UInt32;
    i, prevpos, startpos, endpos: SizeInt;
    optblock: Boolean = False;
    VirtualCode: TTopazXVirtualCode;

    function CheckIfBlockNeeded(const AStmts: TTopazStatements): Boolean;
    var
      i: SizeInt;
    begin
      Result := False;

      for i := 0 to AStmts.Count-1 do
        if AStmts[i].Kind in [skVarConstDecl, skFuncDecl, skPropertyDecl] then
          exit(True);
    end;

  begin
    if not Assigned(s) then
      exit;

    case s.Kind of
      skExpression:
        if TTopazExpressionStatement(s).Expression.Kind <> ekLiteral then
          AnalyzeExpression(TTopazExpressionStatement(s).Expression, r, false);
      skPack:
        for i := 0 to TTopazPackStatement(s).Statements.Count-1 do
          AnalyzeStatement(TTopazPackStatement(s).Statements[i], r);
      skBlock, skProtected:
        if not TTopazBlockStatement(s).Statements.Empty then begin
          optblock := CheckIfBlockNeeded(TTopazBlockStatement(s).Statements) or (FVM.OptimizationLevel < tlO2);

          if optblock then begin
            with VirtualCode do begin
              Reset;
              Instruction := viPushSF;
              Modes[msDestination] := rmImmediate;
            end;

            UpdateVirtualCodeBreakpoint(VirtualCode, s);
            AddVirtualCode(VirtualCode);
          end;

          prevpos := High(ACode);

          if s.Kind = skProtected then begin
            AnalyzeDocPos(s.StartPos);

            with VirtualCode do begin
              Reset;
              Instruction := viCSe;
            end;
            AddVirtualCode(VirtualCode);
          end;

          for i := 0 to TTopazBlockStatement(s).Statements.Count-1 do begin
            AnalyzeStatement(TTopazBlockStatement(s).Statements[i], r);

            if (FVM.OptimizationLevel > tlO0) and (TTopazBlockStatement(s).Statements[i].Kind in [skBreak, skContinue, skExit, skStop]) then
              break;
          end;

          if s.Kind = skProtected then begin
            with VirtualCode do begin
              Reset;
              Instruction := viCSl;
            end;
            AddVirtualCode(VirtualCode);
          end;

          if optblock then begin
            with VirtualCode do begin
              Reset;
              Instruction := viPopSF;
            end;

            AddVirtualCode(VirtualCode);
          end;

          ACode[prevpos].Destination := Length(ACode) - prevpos;
        end;
      skVarConstDecl: begin
        if Assigned(TTopazVarConstDeclStatement(s).Expression) then
          vreg := AnalyzeExpression(TTopazVarConstDeclStatement(s).Expression, r, false);

        AnalyzeDocPos(TTopazVarConstDeclStatement(s).Name.StartPos);

        h := Hash(TTopazVarConstDeclStatement(s).Name.Term);
        FNames[h] := TTopazVarConstDeclStatement(s).Name.Term;

        VirtualCode.Reset;
        VirtualCode.Source.Immediate := GetStringLiteral(TTopazVarConstDeclStatement(s).Name.Term, h);

        if Assigned(TTopazVarConstDeclStatement(s).Typ) then begin
          if TTopazVarConstDeclStatement(s).IsConst then
            VirtualCode.Instruction := viConst
          else
            VirtualCode.Instruction := viVar;

          VirtualCode.Modes[msDestination] := rmReference;
          VirtualCode.Destination := GetType(TTopazVarConstDeclStatement(s).Typ);
        end else begin
          if TTopazVarConstDeclStatement(s).IsConst then
            VirtualCode.Instruction := viAutoConst
          else
            VirtualCode.Instruction := viAutoVar;

          if TTopazVarConstDeclStatement(s).Expression.Kind.EmitsVarRef then
            VirtualCode.Modes[msDestination] := rmReference
          else
            VirtualCode.Modes[msDestination] := rmRegister;

          VirtualCode.Destination := vreg;
        end;

        UpdateVirtualCodeBreakpoint(VirtualCode, s);
        AddVirtualCode(VirtualCode);

        //AnalyzeDirectives(s, h);
        //AnalyzeAttributes(s, h, r);
        AnalyzeDocComment(s.Doc, h);

        if not Assigned(TTopazVarConstDeclStatement(s).Expression) or
          not Assigned(TTopazVarConstDeclStatement(s).Typ) then exit;

        AnalyzeDocPos(TTopazVarConstDeclStatement(s).Expression.StartPos);

        VirtualCode.Reset;
        VirtualCode.Instruction := viMov;
        VirtualCode.Modes[msDestination] := rmReference;
        VirtualCode.Destination := Hash(TopazUpperCase(TTopazVarConstDeclStatement(s).Name.Term));
        VirtualCode.Source.First := vreg;

        if TTopazVarConstDeclStatement(s).Expression.Kind.EmitsVarRef then
          VirtualCode.Modes[msFirstSource] := rmReference
        else
          VirtualCode.Modes[msFirstSource] := rmRegister;

        AddVirtualCode(VirtualCode);
      end;
      skExit, skStop: begin
        AnalyzeDocPos(s.StartPos);
        VirtualCode.Reset;

        if s.Kind = skStop then
          VirtualCode.Instruction := viStop
        else
          VirtualCode.Instruction := viExit;

        if Assigned(TTopazExitStatement(s).CodeExpression) then begin
          VirtualCode.Destination := AnalyzeExpression(TTopazExitStatement(s).CodeExpression, r, false);

          if TTopazExitStatement(s).CodeExpression.Kind.EmitsVarRef then
            VirtualCode.Modes[msDestination] := rmReference
          else
            VirtualCode.Modes[msDestination] := rmRegister;
        end;

        UpdateVirtualCodeBreakpoint(VirtualCode, s);
        AddVirtualCode(VirtualCode);
      end;
      skIf: begin
        VirtualCode.Reset;
        VirtualCode.Instruction := viTest;
        VirtualCode.Source.First := AnalyzeExpression(TTopazIfStatement(s).Condition, r, false);

        if TTopazIfStatement(s).Condition.Kind.EmitsVarRef then
          VirtualCode.Modes[msFirstSource] := rmReference
        else
          VirtualCode.Modes[msFirstSource] := rmRegister;

        UpdateVirtualCodeBreakpoint(VirtualCode, s);
        AddVirtualCode(VirtualCode);

        prevpos := Length(ACode);
        endpos := -1;

        VirtualCode.Reset;
        VirtualCode.Instruction := viJumpF;
        AddVirtualCode(VirtualCode);

        if Assigned(TTopazIfStatement(s).TrueBranch) then begin
          AnalyzeStatement(TTopazIfStatement(s).TrueBranch, r);

          VirtualCode.Reset;
          VirtualCode.Instruction := viJump;
          VirtualCode.Source.Immediate := Length(ACode) - JumpOffset;
          AddVirtualCode(VirtualCode);
          endpos := High(ACode);
        end;

        VirtualCode.Reset;
        VirtualCode.Instruction := viNop;
        AddVirtualCode(VirtualCode);

        ACode[prevpos].Source.Immediate := High(ACode) - JumpOffset;

        if Assigned(TTopazIfStatement(s).ElseBranch) then
          AnalyzeStatement(TTopazIfStatement(s).ElseBranch, r);

        if endpos > -1 then
          ACode[endpos].Source.Immediate := High(ACode) - JumpOffset;
      end;
      skWhile: begin
        startpos := Length(ACode);

        VirtualCode.Reset;
        VirtualCode.Instruction := viTest;
        VirtualCode.Source.First := AnalyzeExpression(TTopazWhileStatement(s).Condition, r, false);

        if TTopazWhileStatement(s).Condition.Kind.EmitsVarRef then
          VirtualCode.Modes[msFirstSource] := rmReference
        else
          VirtualCode.Modes[msFirstSource] := rmRegister;

        UpdateVirtualCodeBreakpoint(VirtualCode, s);
        AddVirtualCode(VirtualCode);

        VirtualCode.Reset;
        VirtualCode.Instruction := viJumpF;
        AddVirtualCode(VirtualCode);
        prevpos := High(ACode);

        AnalyzeStatement(TTopazWhileStatement(s).Body, r);

        VirtualCode.Reset;
        VirtualCode.Instruction := viJump;
        VirtualCode.Source.Immediate := startpos - JumpOffset;
        AddVirtualCode(VirtualCode);

        ACode[prevpos].Source.Immediate := Length(ACode) - JumpOffset;
      end;
      skFuncDecl:
        AnalyzeFuncStatement(TTopazFuncDeclStatement(s));
      skBasicTypeDecl:
        AnalyzeBasicTypeDeclStatement(TTopazBasicTypeDeclStatement(s));
      skRecordUnionDecl:
        AnalyzeRecordUnionDeclStatement(TTopazRecordUnionDeclStatement(s));

    end;

    ClearRegistry(r);
  end;

var
  usedregs: TUsedRegisters = nil;
begin
  prevpos := TTopazSourcePosition.Empty;
  ACode := nil;
  Registers := TRegisters.Create(False, False, False, False, False, False, False, False);

  AnalyzeStatement(AStatement, usedregs);
end;

function TTopazXEmitter.GetName(AHash: UInt32): TTopazSourceString;
begin
  if not FNames.FindOnly(AHash, Result) then
    Result := '$' {%H-}+ IntToHex(AHash);
end;

initialization
  SetExceptionMask(GetExceptionMask + [exZeroDivide, exOverflow, exUnderflow,
    exPrecision, exInvalidOp]);
  SetPrecisionMode(pmDouble);

  InitBuiltInTypes;

  ReturnNilIfGrowHeapFails := true;

finalization
  BuildInTypes.Free;

end.

