{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type

  { TTopazLoopBuilder }

  TTopazLoopBuilder = class
  private
    FVM: TTopazVirtualMachineBase;
    FLoop: TTopazNativeLoop;
    FFailed: Boolean;
    FLocals: TTopazLoopNames;
    procedure AddVariable(const AToken: TTopazSourceToken; AWritten: Boolean);
    procedure CollectNames(AExpr: TTopazExpression; var ANames: TTopazLoopNames);
    function Expression(AExpr: TTopazExpression): TTopazExpression;
    function Statement(AStmt: TTopazStatement; var AAssigned: TTopazLoopNames;
      var AHasLoop: Boolean): TTopazStatement;
  public
    constructor Create(AVM: TTopazVirtualMachineBase);
    function Build(AStmt: TTopazStatement): TTopazNativeLoop;
  end;

function LoopNameListed(const ANames: TTopazLoopNames;
  const AName: UnicodeString): Boolean;
var
  I: SizeInt;
begin
  for I := 0 to High(ANames) do
    if ANames[I] = AName then
      exit(True);
  Result := False;
end;

procedure LoopNameAdd(var ANames: TTopazLoopNames; const AName: UnicodeString);
begin
  SetLength(ANames, Length(ANames) + 1);
  ANames[High(ANames)] := AName;
end;

{ TTopazLoopBuilder }

constructor TTopazLoopBuilder.Create(AVM: TTopazVirtualMachineBase);
begin
  inherited Create;
  FVM := AVM;
end;

procedure TTopazLoopBuilder.AddVariable(const AToken: TTopazSourceToken;
  AWritten: Boolean);
var
  Name: UnicodeString;
  I: SizeInt;
begin
  Name := TopazUpperCase(AToken.Term);
  if LoopNameListed(FLocals, Name) then
    exit;
  for I := 0 to High(FLoop.Variables) do
    if FLoop.Variables[I].Name = Name then begin
      FLoop.Variables[I].Written := FLoop.Variables[I].Written or AWritten;
      exit;
    end;
  SetLength(FLoop.Variables, Length(FLoop.Variables) + 1);
  FLoop.Variables[High(FLoop.Variables)] := Default(TTopazLoopVariable);
  FLoop.Variables[High(FLoop.Variables)].Name := Name;
  FLoop.Variables[High(FLoop.Variables)].Written := AWritten;
end;

procedure TTopazLoopBuilder.CollectNames(AExpr: TTopazExpression;
  var ANames: TTopazLoopNames);
var
  I: SizeInt;
begin
  if not Assigned(AExpr) then
    exit;
  case AExpr.Kind of
    ekVarConst:
      LoopNameAdd(ANames, TopazUpperCase(TTopazVarConstExpression(AExpr).Identifier.Term));
    ekUnary:
      CollectNames(TTopazUnaryExpression(AExpr).Operand, ANames);
    ekBinary: begin
      CollectNames(TTopazBinaryExpression(AExpr).Left, ANames);
      CollectNames(TTopazBinaryExpression(AExpr).Right, ANames);
    end;
    ekCall:
      CollectNames(TTopazCallExpression(AExpr).Arguments, ANames);
    ekPack:
      for I := 0 to TTopazPackExpression(AExpr).Elements.Count - 1 do
        CollectNames(TTopazPackExpression(AExpr).Elements[I], ANames);
  end;
end;

function TTopazLoopBuilder.Expression(AExpr: TTopazExpression): TTopazExpression;
var
  Pack: TTopazPackExpression;
  Call: TTopazCallExpression;
  Callee, Arguments: TTopazExpression;
  Literal: TTopazXLiteralExpression;
  Value: Pointer;
  Left, Right: TTopazExpression;
  I: SizeInt;
begin
  Result := nil;
  if FFailed or not Assigned(AExpr) then
    exit;

  case AExpr.Kind of
    ekLiteral: begin
      Value := FVM.GetLiteralEx(AExpr);
      if Assigned(Value) then begin
        Literal := TTopazXLiteralExpression.Create(Default(TTopazSourceToken), nil);
        Literal.ObjectPtr := Value;
        Result := Literal;
      end;
    end;
    ekVarConst: begin
      AddVariable(TTopazVarConstExpression(AExpr).Identifier, False);
      Result := TTopazVarConstExpression.Create(
        TTopazVarConstExpression(AExpr).Identifier,
        TTopazVarConstExpression(AExpr).IsConst);
    end;
    ekUnary: begin
      Left := Expression(TTopazUnaryExpression(AExpr).Operand);
      if not FFailed then
        Result := TTopazUnaryExpression.Create(Left,
          TTopazUnaryExpression(AExpr).Operation)
      else
        Left.Free;
    end;
    ekBinary: begin
      Left := Expression(TTopazBinaryExpression(AExpr).Left);
      Right := Expression(TTopazBinaryExpression(AExpr).Right);
      if not FFailed and Assigned(Left) and Assigned(Right) then
        Result := TTopazBinaryExpression.Create(Left, Right,
          TTopazBinaryExpression(AExpr).Operation)
      else begin
        Left.Free;
        Right.Free;
      end;
    end;
    ekAssignment: begin
      AddVariable(TTopazAssignmentExpression(AExpr).Identifier, True);
      Left := Expression(TTopazAssignmentExpression(AExpr).Value);
      if not FFailed then
        Result := TTopazAssignmentExpression.Create(
          TTopazAssignmentExpression(AExpr).Identifier,
          TTopazAssignmentExpression(AExpr).Operation, Left)
      else
        Left.Free;
    end;
    ekPack: begin
      Pack := TTopazPackExpression.Create;
      for I := 0 to TTopazPackExpression(AExpr).Elements.Count - 1 do begin
        Left := Expression(TTopazPackExpression(AExpr).Elements[I]);
        if Assigned(Left) then
          Pack.Elements.Add(Left);
      end;
      if not FFailed then
        Result := Pack
      else
        Pack.Free;
    end;
    ekCall: begin
      Call := TTopazCallExpression(AExpr);
      if (Call.Callee.Kind = ekRetrieve) and
         (TTopazRetrieveExpression(Call.Callee).Element.Kind = ekVarConst) then begin
        Left := Expression(TTopazRetrieveExpression(Call.Callee).Element);
        Arguments := nil;
        if Assigned(Call.Arguments) then
          Arguments := Expression(Call.Arguments);
        if not FFailed then
          Result := TTopazCallExpression.Create(TTopazRetrieveExpression.Create(
            Left, TTopazRetrieveExpression(Call.Callee).Identifier), Arguments,
            Call.ArrayStyled)
        else begin
          Left.Free;
          Arguments.Free;
        end;
      end else if Call.Callee.Kind = ekVarConst then begin
        if Call.ArrayStyled then
          AddVariable(TTopazVarConstExpression(Call.Callee).Identifier, False);
        Callee := TTopazVarConstExpression.Create(
          TTopazVarConstExpression(Call.Callee).Identifier,
          TTopazVarConstExpression(Call.Callee).IsConst);
        Arguments := nil;
        if Assigned(Call.Arguments) then
          Arguments := Expression(Call.Arguments);
        if not FFailed then
          Result := TTopazCallExpression.Create(Callee, Arguments,
            Call.ArrayStyled)
        else begin
          Callee.Free;
          Arguments.Free;
        end;
      end;
    end;
  end;

  if not Assigned(Result) then
    FFailed := True;
end;

function TTopazLoopBuilder.Statement(AStmt: TTopazStatement;
  var AAssigned: TTopazLoopNames; var AHasLoop: Boolean): TTopazStatement;
var
  List: TTopazStatements;
  Loop, Source: TTopazSimpleForStatement;
  Condition: TTopazExpression;
  Child, Other: TTopazStatement;
  Value: TTopazExpression;
  Used, Inner: TTopazLoopNames;
  Each, EachCopy: TTopazForeachStatement;
  I, LocalCount: SizeInt;
  Decl: TTopazVarConstDeclStatement;
  CaseCopy: TTopazCaseStatement;
  CasePart: TTopazCaseStatementPart;
  Progress: Boolean;

  procedure BeginCounter(const ACounter: TTopazSourceToken; ACustom: Boolean);
  var
    Index: SizeInt;
  begin
    if not ACustom then begin
      AddVariable(ACounter, True);
      exit;
    end;
    for Index := 0 to High(FLoop.Variables) do
      if FLoop.Variables[Index].Name = TopazUpperCase(ACounter.Term) then
        FFailed := True;
    LoopNameAdd(FLocals, TopazUpperCase(ACounter.Term));
  end;

begin
  Result := nil;
  if FFailed or not Assigned(AStmt) then
    exit;
  if AStmt.Breakpoint then begin
    FFailed := True;
    exit;
  end;

  case AStmt.Kind of
    skBlock, skPack: begin
      List := TTopazStatements.Create;
      LocalCount := Length(FLocals);
      for I := 0 to TTopazBlockStatement(AStmt).Statements.Count - 1 do begin
        Child := Statement(TTopazBlockStatement(AStmt).Statements[I],
          AAssigned, AHasLoop);
        if Assigned(Child) then
          List.Add(Child);
      end;
      SetLength(FLocals, LocalCount);
      if not FFailed then
        Result := TTopazBlockStatement.Create(List)
      else
        List.Free;
    end;
    skVarConstDecl: begin
      Decl := TTopazVarConstDeclStatement(AStmt);
      Value := nil;
      if Assigned(Decl.Expression) then
        Value := Expression(Decl.Expression);
      for I := 0 to High(FLoop.Variables) do
        if FLoop.Variables[I].Name = TopazUpperCase(Decl.Name.Term) then
          FFailed := True;
      LoopNameAdd(FLocals, TopazUpperCase(Decl.Name.Term));
      if not FFailed then
        Result := TTopazVarConstDeclStatement.Create(Decl.Name,
          SafeClone(Decl.Typ), Value, Decl.IsConst)
      else
        Value.Free;
    end;
    skRepeat: begin
      Used := nil;
      Inner := nil;
      CollectNames(TTopazRepeatStatement(AStmt).Condition, Used);
      Child := Statement(TTopazRepeatStatement(AStmt).Body, Inner, AHasLoop);
      Condition := Expression(TTopazRepeatStatement(AStmt).Condition);
      Progress := False;
      for I := 0 to High(Inner) do begin
        Progress := Progress or LoopNameListed(Used, Inner[I]);
        LoopNameAdd(AAssigned, Inner[I]);
      end;
      FFailed := FFailed or not Progress or not (Child is TTopazBlockStatement);
      if not FFailed then
        Result := TTopazRepeatStatement.Create(Condition,
          TTopazBlockStatement(Child))
      else begin
        Condition.Free;
        Child.Free;
      end;
    end;
    skCase: begin
      CaseCopy := TTopazCaseStatement.Create;
      CaseCopy.Value := Expression(TTopazCaseStatement(AStmt).Value);
      for I := 0 to TTopazCaseStatement(AStmt).Cases.Count - 1 do begin
        if FFailed then
          Break;
        CasePart := TTopazCaseStatement(AStmt).Cases[I];
        Value := Expression(CasePart.Conditions);
        Child := Statement(CasePart.Statement, AAssigned, AHasLoop);
        CaseCopy.Cases.Add(TTopazCaseStatementPart.Create(Value, Child));
      end;
      if not FFailed and Assigned(TTopazCaseStatement(AStmt).DefaultCase) then begin
        Child := Statement(TTopazCaseStatement(AStmt).DefaultCase.Statement,
          AAssigned, AHasLoop);
        CaseCopy.DefaultCase := TTopazCaseStatementPart.Create(nil, Child);
      end;
      if not FFailed then
        Result := CaseCopy
      else
        CaseCopy.Free;
    end;
    skExpression:
      if TTopazExpressionStatement(AStmt).Expression.Kind in
         [ekAssignment, ekCall] then begin
        Value := TTopazExpressionStatement(AStmt).Expression;
        if Value.Kind = ekAssignment then
          LoopNameAdd(AAssigned, TopazUpperCase(
            TTopazAssignmentExpression(Value).Identifier.Term))
        else if (TTopazCallExpression(Value).Callee.Kind = ekRetrieve) and
           (TTopazRetrieveExpression(TTopazCallExpression(Value).Callee).Element.Kind =
            ekVarConst) then
          LoopNameAdd(AAssigned, TopazUpperCase(TTopazVarConstExpression(
            TTopazRetrieveExpression(TTopazCallExpression(Value).Callee).Element)
            .Identifier.Term))
        else begin
          FFailed := True;
          exit;
        end;
        Value := Expression(TTopazExpressionStatement(AStmt).Expression);
        if not FFailed then
          Result := TTopazExpressionStatement.Create(Value)
        else
          Value.Free;
      end;
    skIf: begin
      Condition := Expression(TTopazIfStatement(AStmt).Condition);
      Child := Statement(TTopazIfStatement(AStmt).TrueBranch, AAssigned, AHasLoop);
      Other := Statement(TTopazIfStatement(AStmt).ElseBranch, AAssigned, AHasLoop);
      if not FFailed then
        Result := TTopazIfStatement.Create(Condition, Child, Other)
      else begin
        Condition.Free;
        Child.Free;
        Other.Free;
      end;
    end;
    skWhile: begin
      Used := nil;
      Inner := nil;
      CollectNames(TTopazWhileStatement(AStmt).Condition, Used);
      Condition := Expression(TTopazWhileStatement(AStmt).Condition);
      Child := Statement(TTopazWhileStatement(AStmt).Body, Inner, AHasLoop);
      if not FFailed then
        Result := TTopazWhileStatement.Create(Condition, Child)
      else begin
        Condition.Free;
        Child.Free;
      end;
      Progress := False;
      for I := 0 to High(Inner) do begin
        Progress := Progress or LoopNameListed(Used, Inner[I]);
        LoopNameAdd(AAssigned, Inner[I]);
      end;
      FFailed := FFailed or not Progress;
    end;
    skForSimple: begin
      Source := TTopazSimpleForStatement(AStmt);
      if not (Source.IsDownto or
         (Assigned(Source.CounterType) and not Source.CustomCounter)) then begin
        Loop := TTopazSimpleForStatement.Create;
        Loop.CounterType := SafeClone(Source.CounterType);
        Loop.CustomCounter := Source.CustomCounter;
        Loop.Counter := Source.Counter;
        Loop.InitValue := Expression(Source.InitValue);
        Loop.FinalValue := Expression(Source.FinalValue);
        Loop.Step := Expression(Source.Step);
        LocalCount := Length(FLocals);
        BeginCounter(Source.Counter, Source.CustomCounter);
        Loop.Body := Statement(Source.Body, AAssigned, AHasLoop);
        SetLength(FLocals, LocalCount);
        Result := Loop;
      end;
    end;
    skForeach: begin
      Each := TTopazForeachStatement(AStmt);
      if not Assigned(Each.CounterType) and
         (Each.Collection.Kind = ekTypeDeclRange) then begin
        Loop := TTopazSimpleForStatement.Create;
        Loop.CustomCounter := Each.CustomCounter;
        Loop.Counter := Each.Counter;
        Loop.InitValue := Expression(
          TTopazTypeDeclRangeExpression(Each.Collection).FromValue);
        Loop.FinalValue := Expression(
          TTopazTypeDeclRangeExpression(Each.Collection).ToValue);
        Value := TTopazXLiteralExpression.Create(Default(TTopazSourceToken), nil);
        TTopazXLiteralExpression(Value).ObjectPtr := FVM.CreateObjectInteger(1);
        Loop.Step := Value;
        LocalCount := Length(FLocals);
        BeginCounter(Each.Counter, Each.CustomCounter);
        Loop.Body := Statement(Each.Body, AAssigned, AHasLoop);
        SetLength(FLocals, LocalCount);
        Result := Loop;
      end else if not Assigned(Each.CounterType) and
         (Each.Collection.Kind = ekCall) and
         (TTopazCallExpression(Each.Collection).Callee.Kind = ekVarConst) and
         not TTopazCallExpression(Each.Collection).ArrayStyled then begin
        Condition := Expression(Each.Collection);
        LocalCount := Length(FLocals);
        if Each.CustomCounter then begin
          for I := 0 to High(FLoop.Variables) do
            if FLoop.Variables[I].Name = TopazUpperCase(Each.Counter.Term) then
              FFailed := True;
          LoopNameAdd(FLocals, TopazUpperCase(Each.Counter.Term));
        end else
          AddVariable(Each.Counter, True);
        Child := Statement(Each.Body, AAssigned, AHasLoop);
        SetLength(FLocals, LocalCount);
        if not FFailed then begin
          EachCopy := TTopazForeachStatement.Create;
          EachCopy.CustomCounter := Each.CustomCounter;
          EachCopy.Counter := Each.Counter;
          EachCopy.Collection := Condition;
          EachCopy.Body := Child;
          Result := EachCopy;
        end else begin
          Condition.Free;
          Child.Free;
        end;
      end;
    end;
    skBreak, skContinue: begin
      Condition := nil;
      if Assigned(TTopazLoopControlStatement(AStmt).Condition) then
        Condition := Expression(TTopazLoopControlStatement(AStmt).Condition);
      if not FFailed then begin
        if AStmt.Kind = skBreak then
          Result := TTopazBreakStatement.Create(Default(TTopazSourceToken),
            Condition, nil, betDefault)
        else
          Result := TTopazContinueStatement.Create(Default(TTopazSourceToken),
            Condition);
        TTopazLoopControlStatement(Result).Levels :=
          TTopazLoopControlStatement(AStmt).Levels;
      end else
        Condition.Free;
    end;
  end;

  if not Assigned(Result) then
    FFailed := True
  else if FFailed then
    FreeAndNil(Result);
end;

function TTopazLoopBuilder.Build(AStmt: TTopazStatement): TTopazNativeLoop;
var
  Assigned_: TTopazLoopNames;
  HasLoop: Boolean;
begin
  Result := nil;
  Assigned_ := nil;
  HasLoop := False;
  FFailed := False;
  FLocals := nil;
  FLoop := TTopazNativeLoop.Create;
  FLoop.Statement := Statement(AStmt, Assigned_, HasLoop);
  if FFailed or (Length(FLoop.Variables) = 0) or (Length(FLoop.Variables) > TOPAZ_LOOP_MAX_VARIABLES) then
    FreeAndNil(FLoop);
  Result := FLoop;
end;

function CreateTopazNativeLoop(AVM: TTopazVirtualMachineBase;
  AStatement: TTopazStatement): TTopazNativeLoop;
var
  Builder: TTopazLoopBuilder;
begin
  Builder := TTopazLoopBuilder.Create(AVM);
  try
    Result := Builder.Build(AStatement);
  finally
    Builder.Free;
  end;
end;

function CompileTopazNativeLoop(AVM: TTopazVirtualMachineBase;
  ALoop: TTopazNativeLoop; AResolver: TTopazLoopResolver): Boolean;
const
  IR_KINDS: array[TTopazLoopKind] of TTopazIRDataType =
    (dtInvalid, dtInt32, dtDouble, dtBoolean, dtArrayInt32, dtArrayDouble);
  AUTO_KINDS: array[TTopazLoopKind] of TTopazAutoType =
    (atNone, atInteger, atDouble, atBoolean, atArrayInteger, atArrayDouble);
var
  Validator: TTopazAutoValidator;
  Compiler: TTopazIRCompiler;
  Context: TTopazIRFunctionContext;
  Emitter: TTopazNativeEmitter;
  Params: TTopazIRParams;
  Buffer: TTopazIRVariable;
  Variable: TTopazIRData;
  Code: TTopazJITCode;
  Address: Pointer;
  I: SizeInt;
begin
  Result := False;
  ALoop.Callees := nil;

  Validator := TTopazAutoValidator.Create(AVM);
  try
    Validator.FResolver := AResolver;
    Validator.FLoop := ALoop;
    for I := 0 to High(ALoop.Variables) do
      if not Validator.Declare(ALoop.Variables[I].Name,
        AUTO_KINDS[ALoop.Variables[I].Kind], ALoop.Variables[I].ReadOnly) then
        exit;
    if not Validator.CheckStatement(ALoop.Statement, False, 0) then
      exit;
  finally
    Validator.Free;
  end;

  SetLength(Params, 1);
  Params[0] := Default(TTopazIRVariable);
  Params[0].Name := '@BUFFER';
  Params[0].IsArgument := True;
  Params[0].Data := TTopazIRData.Create(dtInt64, dlRegister, 0);

  Compiler := TTopazIRCompiler.Create(AVM, nil, 0);
  Context := nil;
  try
    try
      Compiler.FLoop := ALoop;
      Compiler.FArrayParams := True;
      Context := TTopazIRFunctionContext.Create(nil, Params, '@LOOP');
      Context.ReturnType := dtUnused;
      Buffer := Context.GetVar('@BUFFER', ALoop.Statement);
      for I := 0 to High(ALoop.Variables) do begin
        if not Context.NewVar(ALoop.Variables[I].Name,
          IR_KINDS[ALoop.Variables[I].Kind], nil) then
          exit;
        Variable := Context.GetVar(ALoop.Variables[I].Name, ALoop.Statement).Data;
        Context.Instructions.Add(TTopazIRInstruction.Create(opBufferLoad,
          Variable, Buffer.Data, TTopazIRData.Create(dtInt32, dlImmediate, I)));
      end;
      Compiler.CompileBlock(ALoop.Statement, Context);
      Context.AbortTarget := Context.Instructions.Size;
      for I := 0 to High(ALoop.Variables) do
        if ALoop.Variables[I].Written then begin
          Variable := Context.GetVar(ALoop.Variables[I].Name, ALoop.Statement).Data;
          Context.Instructions.Add(TTopazIRInstruction.Create(opBufferStore,
            TTopazIRData.Create(dtInt32, dlImmediate, I), Buffer.Data, Variable));
        end;

      Context.Optimize(AVM.OptimizationLevel);

      Emitter := TTopazNativeEmitter.Create(AVM);
      try
        if not Emitter.Emit(Context) then
          exit;
        Code := Emitter.Output;
        for I := 0 to High(ALoop.Variables) do
          ALoop.Variables[I].FrameOffset := Emitter.FrameOffset(
            Context.GetVar(ALoop.Variables[I].Name, ALoop.Statement).Data);
      finally
        Emitter.Free;
      end;
    except
      on E: Exception do
        exit;
    end;
  finally
    Context.Free;
    Compiler.Free;
  end;

  Address := nil;
  if (Length(Code) < 1) or not ExecutableMemoryManager.Add(Code, Address) then
    exit;
  RegisterTopazNativeCode(AVM, Address);
  ALoop.Code := Address;
  Result := True;
end;
