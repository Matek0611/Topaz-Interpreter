{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type
  TTopazAutoExpressions = array of TTopazExpression;

  TTopazAutoType = (atNone, atInteger, atDouble, atBoolean, atArrayInteger,
    atArrayDouble);

  { TTopazAutoSymbol }

  TTopazAutoSymbol = record
    Name: UnicodeString;
    Kind: TTopazAutoType;
    ReadOnly: Boolean;
  end;

  { TTopazAutoValidator }

  TTopazAutoValidator = class
  private
    FVM: TTopazVirtualMachineBase;
    FName: UnicodeString;
    FSymbols: array of TTopazAutoSymbol;
    FParamKinds: array of TTopazAutoType;
    FReturnKind: TTopazAutoType;
    FLocked: array of UnicodeString;
    FDead: array of UnicodeString;
    FResolver: TTopazLoopResolver;
    FLoop: TTopazNativeLoop;
    FNoSelfCalls: Boolean;
    FGenerator: Boolean;
    FArrayGenerator: Boolean;
    FYields: SizeInt;
    function CheckArrayForeach(AEach: TTopazForeachStatement;
      ALoopDepth: SizeInt): Boolean;
    function CheckForeach(AEach: TTopazForeachStatement;
      ALoopDepth: SizeInt): Boolean;
    function CheckExternal(const AName: UnicodeString;
      const AArgs: TTopazAutoExpressions): TTopazAutoType;
    function IndexOf(const AName: UnicodeString): SizeInt;
    function Contains(const AList: array of UnicodeString;
      const AName: UnicodeString): Boolean;
    function Declare(const AName: UnicodeString; AKind: TTopazAutoType;
      AReadOnly: Boolean): Boolean;
    function TypeOfName(AExpr: TTopazExpression): TTopazAutoType;
    function Arguments(ACall: TTopazCallExpression): TTopazAutoExpressions;
    function CheckWrapped(AExpr: TTopazExpression): TTopazAutoType;
    function CheckExpression(AExpr: TTopazExpression): TTopazAutoType;
    function IsUnsignedPair(AExpr: TTopazExpression): Boolean;
    function CheckAssignment(AExpr: TTopazAssignmentExpression): Boolean;
    function CheckAppend(AExpr: TTopazExpression): Boolean;
    function IsSizeCall(AExpr: TTopazExpression): Boolean;
    function CheckBound(AExpr: TTopazExpression): TTopazAutoType;
    function CheckStatement(AStmt: TTopazStatement; ATopLevel: Boolean;
      ALoopDepth: SizeInt): Boolean;
    function CheckFor(ALoop: TTopazSimpleForStatement; ALoopDepth: SizeInt): Boolean;
  public
    constructor Create(AVM: TTopazVirtualMachineBase);
    function Check(AStmt: TTopazFuncDeclStatement): Boolean;
  end;

{ TTopazAutoValidator }

constructor TTopazAutoValidator.Create(AVM: TTopazVirtualMachineBase);
begin
  inherited Create;
  FVM := AVM;
end;

function TTopazAutoValidator.IndexOf(const AName: UnicodeString): SizeInt;
begin
  for Result := 0 to High(FSymbols) do
    if FSymbols[Result].Name = AName then
      exit;
  Result := -1;
end;

function TTopazAutoValidator.Contains(const AList: array of UnicodeString;
  const AName: UnicodeString): Boolean;
var
  I: SizeInt;
begin
  for I := 0 to High(AList) do
    if AList[I] = AName then
      exit(True);
  Result := False;
end;

function TTopazAutoValidator.Declare(const AName: UnicodeString;
  AKind: TTopazAutoType; AReadOnly: Boolean): Boolean;
begin
  if (AKind = atNone) or (IndexOf(AName) >= 0) or (AName = FName) then
    exit(False);
  SetLength(FSymbols, Length(FSymbols) + 1);
  FSymbols[High(FSymbols)].Name := AName;
  FSymbols[High(FSymbols)].Kind := AKind;
  FSymbols[High(FSymbols)].ReadOnly := AReadOnly;
  Result := True;
end;

function TTopazAutoValidator.TypeOfName(AExpr: TTopazExpression): TTopazAutoType;
var
  Name: UnicodeString;
begin
  Result := atNone;
  if not Assigned(AExpr) then
    exit;
  if AExpr.Kind = ekTypeDeclArray then begin
    case TypeOfName(TTopazTypeDeclArrayExpression(AExpr).ArrayType) of
      atInteger: Result := atArrayInteger;
      atDouble: Result := atArrayDouble;
    end;
    exit;
  end;
  if AExpr.Kind <> ekTypeDecl then
    exit;
  Name := TopazUpperCase(TTopazTypeDeclExpression(AExpr).Identifier.Term);
  if Name = 'INTEGER' then
    Result := atInteger
  else if Name = 'DOUBLE' then
    Result := atDouble
  else if Name = 'BOOLEAN' then
    Result := atBoolean;
end;

function TTopazAutoValidator.Arguments(
  ACall: TTopazCallExpression): TTopazAutoExpressions;
var
  Pack: TTopazPackExpression;
  I: SizeInt;
begin
  Result := nil;
  if not Assigned(ACall.Arguments) then
    exit;
  if ACall.Arguments.Kind <> ekPack then begin
    SetLength(Result, 1);
    Result[0] := ACall.Arguments;
    exit;
  end;
  Pack := TTopazPackExpression(ACall.Arguments);
  SetLength(Result, Pack.Elements.Count);
  for I := 0 to Pack.Elements.Count - 1 do
    Result[I] := Pack.Elements[I];
end;

function TTopazAutoValidator.CheckExternal(const AName: UnicodeString;
  const AArgs: TTopazAutoExpressions): TTopazAutoType;
var
  Callee: TTopazLoopCallee;
  I: SizeInt;
begin
  Result := atNone;
  if not Assigned(FResolver) or (Length(AArgs) > 4) or (IndexOf(AName) >= 0) then
    exit;
  Callee := Default(TTopazLoopCallee);
  Callee.Name := AName;
  SetLength(Callee.Params, Length(AArgs));
  for I := 0 to High(AArgs) do
    case CheckExpression(AArgs[I]) of
      atInteger: Callee.Params[I] := lkInteger;
      atDouble: Callee.Params[I] := lkDouble;
      atBoolean: Callee.Params[I] := lkBoolean;
      else
        exit;
    end;
  if not FResolver(Callee) then
    exit;
  for I := 0 to High(FLoop.Callees) do
    if (FLoop.Callees[I].Name = AName) and
       (FLoop.Callees[I].Address <> Callee.Address) then
      exit;
  SetLength(FLoop.Callees, Length(FLoop.Callees) + 1);
  FLoop.Callees[High(FLoop.Callees)] := Callee;
  case Callee.ReturnKind of
    lkInteger: Result := atInteger;
    lkDouble: Result := atDouble;
    lkBoolean: Result := atBoolean;
  end;
end;

function TTopazAutoValidator.IsSizeCall(AExpr: TTopazExpression): Boolean;
var
  Call: TTopazCallExpression;
  Member: TTopazRetrieveExpression;
  Index: SizeInt;
begin
  Result := False;
  if not Assigned(AExpr) or (AExpr.Kind <> ekCall) then
    exit;
  Call := TTopazCallExpression(AExpr);
  if Call.ArrayStyled or (Call.Callee.Kind <> ekRetrieve) or
     (Length(Arguments(Call)) <> 0) then
    exit;
  Member := TTopazRetrieveExpression(Call.Callee);
  if (TopazUpperCase(Member.Identifier.Term) <> 'SIZE') or
     (Member.Element.Kind <> ekVarConst) then
    exit;
  Index := IndexOf(TopazUpperCase(
    TTopazVarConstExpression(Member.Element).Identifier.Term));
  Result := (Index >= 0) and
    (FSymbols[Index].Kind in [atArrayInteger, atArrayDouble]);
end;

function TTopazAutoValidator.CheckBound(
  AExpr: TTopazExpression): TTopazAutoType;
var
  Binary: TTopazBinaryExpression;
begin
  if IsSizeCall(AExpr) then
    exit(atInteger);
  if Assigned(AExpr) and (AExpr.Kind = ekBinary) then begin
    Binary := TTopazBinaryExpression(AExpr);
    if (Binary.Operation.Kind in [stkPlus, stkMinus]) and
       IsSizeCall(Binary.Left) and (Binary.Right.Kind = ekLiteral) and
       (CheckExpression(Binary.Right) = atInteger) then
      exit(atInteger);
  end;
  Result := CheckExpression(AExpr);
end;

function TTopazAutoValidator.CheckWrapped(
  AExpr: TTopazExpression): TTopazAutoType;
var
  Binary: TTopazBinaryExpression;
  Unary: TTopazUnaryExpression;
begin
  if IsSizeCall(AExpr) then
    exit(atInteger);
  if Assigned(AExpr) and (AExpr.Kind = ekBinary) then begin
    Binary := TTopazBinaryExpression(AExpr);
    if (Binary.Operation.Kind in [stkPlus, stkMinus, stkAsterisk]) and
       (CheckWrapped(Binary.Left) = atInteger) and
       (CheckWrapped(Binary.Right) = atInteger) then
      exit(atInteger);
  end;
  if Assigned(AExpr) and (AExpr.Kind = ekUnary) then begin
    Unary := TTopazUnaryExpression(AExpr);
    if (Unary.Operation.Kind in [stkPlus, stkMinus]) and
       (CheckWrapped(Unary.Operand) = atInteger) then
      exit(atInteger);
  end;
  Result := CheckExpression(AExpr);
end;

function TTopazAutoValidator.IsUnsignedPair(AExpr: TTopazExpression): Boolean;
var
  Left, Right: TTopazExpression;
  LeftWide, RightWide: Boolean;
begin
  Result := Assigned(AExpr) and (AExpr.Kind = ekBinary) and
    IRUnsignedCast(TTopazBinaryExpression(AExpr).Left, LeftWide, Left) and
    IRUnsignedCast(TTopazBinaryExpression(AExpr).Right, RightWide, Right) and
    not LeftWide and not RightWide and (CheckExpression(Left) = atInteger) and
    (CheckExpression(Right) = atInteger);
end;

function TTopazAutoValidator.CheckExpression(
  AExpr: TTopazExpression): TTopazAutoType;
var
  Left, Right: TTopazAutoType;
  Binary: TTopazBinaryExpression;
  Unary: TTopazUnaryExpression;
  Call: TTopazCallExpression;
  Args: TTopazAutoExpressions;
  Name: UnicodeString;
  Index, I: SizeInt;
begin
  Result := atNone;
  if not Assigned(AExpr) then
    exit;

  case AExpr.Kind of
    ekLiteral:
      case TTopazObjectKind(FVM.GetObjectKind(
        TTopazXLiteralExpression(AExpr).ObjectPtr)) of
        okLongInt: Result := atInteger;
        okDouble: Result := atDouble;
        okBoolean: Result := atBoolean;
      end;
    ekVarConst: begin
      Name := TopazUpperCase(TTopazVarConstExpression(AExpr).Identifier.Term);
      Index := IndexOf(Name);
      if (Index >= 0) and not Contains(FDead, Name) and
         (FSymbols[Index].Kind in [atInteger, atDouble, atBoolean]) then
        Result := FSymbols[Index].Kind;
    end;
    ekUnary: begin
      Unary := TTopazUnaryExpression(AExpr);
      Left := CheckExpression(Unary.Operand);
      case Unary.Operation.Kind of
        stkPlus, stkMinus:
          if Left in [atInteger, atDouble] then
            Result := Left;
        stkNot:
          if Left = atBoolean then
            Result := Left;
      end;
    end;
    ekBinary: begin
      Binary := TTopazBinaryExpression(AExpr);
      if Binary.Operation.Kind in [stkEqual, stkNotEqual, stkDifference,
         stkLess, stkLessEqual, stkGreater, stkGreaterEqual] then begin
        if IsUnsignedPair(Binary) then
          exit(atBoolean);
        Left := CheckBound(Binary.Left);
        Right := CheckBound(Binary.Right);
      end else begin
        Left := CheckExpression(Binary.Left);
        Right := CheckExpression(Binary.Right);
        if Binary.Operation.Kind in
           [stkPlus, stkMinus, stkAsterisk, stkDivR] then begin
          if (Right = atDouble) and IsSizeCall(Binary.Left) then
            Left := atInteger;
          if (Left = atDouble) and IsSizeCall(Binary.Right) then
            Right := atInteger;
        end;
      end;
      if (Left = atNone) or (Right = atNone) then
        exit;
      if FArrayGenerator and
         (Binary.Operation.Kind in [stkDivI, stkMod, stkDivR]) and
         (Binary.Right.Kind <> ekLiteral) then
        exit;
      case Binary.Operation.Kind of
        stkPlus, stkMinus, stkAsterisk, stkDivR:
          if (Left in [atInteger, atDouble]) and (Right in [atInteger, atDouble]) then
            if (Left = atDouble) or (Right = atDouble) or
               (Binary.Operation.Kind = stkDivR) then
              Result := atDouble
            else
              Result := atInteger;
        stkDivI, stkMod:
          if (Left = atInteger) and (Right = atInteger) then
            Result := atInteger;
        stkEqual, stkNotEqual, stkDifference:
          if ((Left in [atInteger, atDouble]) and (Right in [atInteger, atDouble])) or
             ((Left = atBoolean) and (Right = atBoolean)) then
            Result := atBoolean;
        stkLess, stkLessEqual, stkGreater, stkGreaterEqual:
          if (Left in [atInteger, atDouble]) and (Right in [atInteger, atDouble]) then
            Result := atBoolean;
        stkAnd, stkOr, stkXor:
          if (Left = atBoolean) and (Right = atBoolean) then
            Result := atBoolean
          else if (Left = atInteger) and (Right = atInteger) then
            Result := atInteger;
        stkShl, stkShr:
          if (Left = atInteger) and (Right = atInteger) then
            Result := atInteger;
      end;
    end;
    ekCall: begin
      if FArrayGenerator then
        exit;
      Call := TTopazCallExpression(AExpr);
      if not Call.ArrayStyled and (Call.Callee.Kind = ekVarConst) and
         (TopazUpperCase(TTopazVarConstExpression(Call.Callee).Identifier.Term) = '__ASMLEN') then begin
        if (TTopazPackExpression(Call.Arguments).Elements.Count = 1) and
           (TTopazPackExpression(Call.Arguments).Elements[0].Kind = ekVarConst) then begin
          Name := TopazUpperCase(TTopazVarConstExpression(
            TTopazPackExpression(Call.Arguments).Elements[0]).Identifier.Term);
          Index := IndexOf(Name);
          if (Index >= 0) and not Contains(FDead, Name) and
             (FSymbols[Index].Kind in [atArrayInteger, atArrayDouble]) then
            Result := atInteger;
        end;
        exit;
      end;
      Args := Arguments(Call);
      if not Call.ArrayStyled and (Call.Callee.Kind = ekVarConst) and (Length(Args) = 1) then begin
        Name := TopazUpperCase(TTopazVarConstExpression(Call.Callee).Identifier.Term);
        if (Name = 'INTEGER') and (IndexOf(Name) < 0) and IsUnsignedPair(Args[0]) and
           (TTopazBinaryExpression(Args[0]).Operation.Kind in [stkDivI, stkMod]) then
          exit(atInteger);
        if ((Name = 'INTEGER') or (Name = 'DOUBLE')) and (IndexOf(Name) < 0) then begin
          if CheckBound(Args[0]) in [atInteger, atDouble] then
            if Name = 'INTEGER' then
              Result := atInteger
            else
              Result := atDouble;
          exit;
        end;
      end;
      if Call.ArrayStyled then begin
        if (Call.Callee.Kind <> ekVarConst) or (Length(Args) <> 1) then
          exit;
        Index := IndexOf(TopazUpperCase(
          TTopazVarConstExpression(Call.Callee).Identifier.Term));
        if (Index < 0) or (CheckBound(Args[0]) <> atInteger) then
          exit;
        case FSymbols[Index].Kind of
          atArrayInteger: Result := atInteger;
          atArrayDouble: Result := atDouble;
        end;
      end else if (Call.Callee.Kind = ekVarConst) and Assigned(FResolver) then
        Result := CheckExternal(TopazUpperCase(TTopazVarConstExpression(
          Call.Callee).Identifier.Term), Args)
      else if (Call.Callee.Kind = ekVarConst) and not FNoSelfCalls then begin
        if (TopazUpperCase(TTopazVarConstExpression(
             Call.Callee).Identifier.Term) <> FName) or
           (Length(Args) <> Length(FParamKinds)) then
          exit;
        for I := 0 to High(Args) do
          if CheckExpression(Args[I]) <> FParamKinds[I] then
            exit;
        Result := FReturnKind;
      end;
    end;
  end;
end;

function TTopazAutoValidator.CheckAssignment(
  AExpr: TTopazAssignmentExpression): Boolean;
var
  Index: SizeInt;
  Name: UnicodeString;
  Target, Value: TTopazAutoType;
begin
  Result := False;
  Name := TopazUpperCase(AExpr.Identifier.Term);
  Index := IndexOf(Name);
  if (Index < 0) or FSymbols[Index].ReadOnly or Contains(FLocked, Name) or
     Contains(FDead, Name) then
    exit;
  Target := FSymbols[Index].Kind;
  if (Target = atInteger) and (AExpr.Operation.Kind in
     [stkAssign, stkPlusEqual, stkMinusEqual, stkAsteriskEqual]) then
    Value := CheckWrapped(AExpr.Value)
  else if (AExpr.Operation.Kind = stkAssign) or (Target = atDouble) then
    Value := CheckBound(AExpr.Value)
  else
    Value := CheckExpression(AExpr.Value);
  case AExpr.Operation.Kind of
    stkAssign:
      Result := (Value <> atNone) and ((Value = Target) or
        ((Target = atDouble) and (Value = atInteger)));
    stkPlusEqual, stkMinusEqual, stkAsteriskEqual:
      Result := ((Target = atInteger) and (Value = atInteger)) or
        ((Target = atDouble) and (Value in [atInteger, atDouble]));
  end;
  Result := Result and (Target in [atInteger, atDouble, atBoolean]);
end;

function TTopazAutoValidator.CheckAppend(AExpr: TTopazExpression): Boolean;
var
  Call: TTopazCallExpression;
  Member: TTopazRetrieveExpression;
  Args: TTopazAutoExpressions;
  Index: SizeInt;
begin
  Result := False;
  if not Assigned(FLoop) or (AExpr.Kind <> ekCall) then
    exit;
  Call := TTopazCallExpression(AExpr);
  if Call.ArrayStyled or (Call.Callee.Kind <> ekRetrieve) then
    exit;
  Member := TTopazRetrieveExpression(Call.Callee);
  Args := Arguments(Call);
  if (TopazUpperCase(Member.Identifier.Term) <> 'ADD') or
     (Member.Element.Kind <> ekVarConst) or (Length(Args) <> 1) then
    exit;
  Index := IndexOf(TopazUpperCase(
    TTopazVarConstExpression(Member.Element).Identifier.Term));
  if (Index < 0) or FSymbols[Index].ReadOnly then
    exit;
  case FSymbols[Index].Kind of
    atArrayInteger: Result := CheckBound(Args[0]) = atInteger;
    atArrayDouble: Result := CheckExpression(Args[0]) = atDouble;
  end;
end;

function TTopazAutoValidator.CheckFor(ALoop: TTopazSimpleForStatement;
  ALoopDepth: SizeInt): Boolean;
var
  Counter, Bound: UnicodeString;
  Index, LockedCount, I: SizeInt;
  StepExpression: TTopazExpression;
begin
  Result := False;
  if ALoop.IsDownto or (Assigned(ALoop.CounterType) and
     (not ALoop.CustomCounter or (TypeOfName(ALoop.CounterType) <> atInteger))) then
    exit;
  if Assigned(ALoop.Step) then begin
    StepExpression := ALoop.Step;
    if (StepExpression.Kind = ekUnary) and
       (TTopazUnaryExpression(StepExpression).Operation.Kind = stkMinus) then
      StepExpression := TTopazUnaryExpression(StepExpression).Operand;
    if (StepExpression.Kind <> ekLiteral) or
       (CheckExpression(StepExpression) <> atInteger) then
      exit;
  end;
  Counter := TopazUpperCase(ALoop.Counter.Term);
  Index := IndexOf(Counter);
  if ALoop.CustomCounter then begin
    if (Index >= 0) and not Contains(FDead, Counter) then
      exit;
    if Index < 0 then begin
      if not Declare(Counter, atInteger, False) then
        exit;
      Index := IndexOf(Counter);
    end;
  end;
  if (Index < 0) or (FSymbols[Index].Kind <> atInteger) or
     FSymbols[Index].ReadOnly or Contains(FLocked, Counter) then
    exit;
  for I := 0 to High(FDead) do
    if FDead[I] = Counter then
      FDead[I] := '';
  if (CheckBound(ALoop.InitValue) <> atInteger) or
     (CheckBound(ALoop.FinalValue) <> atInteger) then
    exit;

  LockedCount := Length(FLocked);
  SetLength(FLocked, LockedCount + 1);
  FLocked[LockedCount] := Counter;
  if ALoop.FinalValue.Kind = ekVarConst then begin
    Bound := TopazUpperCase(TTopazVarConstExpression(ALoop.FinalValue).Identifier.Term);
    SetLength(FLocked, LockedCount + 2);
    FLocked[LockedCount + 1] := Bound;
  end;
  Result := CheckStatement(ALoop.Body, False, ALoopDepth + 1);
  SetLength(FLocked, LockedCount);

  SetLength(FDead, Length(FDead) + 1);
  FDead[High(FDead)] := Counter;
end;

function TTopazAutoValidator.CheckStatement(AStmt: TTopazStatement;
  ATopLevel: Boolean; ALoopDepth: SizeInt): Boolean;
var
  I, J, Index: SizeInt;
  Decl: TTopazVarConstDeclStatement;
  Kind, Value: TTopazAutoType;
  DeclName: UnicodeString;
  CasePart: TTopazCaseStatementPart;

  function CheckBody(ABody: TTopazStatement; ADepth: SizeInt): Boolean;
  begin
    if Assigned(ABody) and (ABody.Kind = skVarConstDecl) then
      exit(False);
    Result := CheckStatement(ABody, False, ADepth);
  end;

  function IsIntegerLabel(AExpr: TTopazExpression): Boolean;
  var
    K: SizeInt;
  begin
    if not Assigned(AExpr) then
      exit(False);
    if AExpr.Kind = ekPack then begin
      for K := 0 to TTopazPackExpression(AExpr).Elements.Count - 1 do
        if not IsIntegerLabel(TTopazPackExpression(AExpr).Elements[K]) then
          exit(False);
      exit(True);
    end;
    if (AExpr.Kind = ekUnary) and
       (TTopazUnaryExpression(AExpr).Operation.Kind = stkMinus) then
      AExpr := TTopazUnaryExpression(AExpr).Operand;
    Result := (AExpr.Kind = ekLiteral) and (CheckExpression(AExpr) = atInteger);
  end;

  function IsAsmControl(AExpr: TTopazExpression): Boolean;
  var
    Name: UnicodeString;
  begin
    Result := False;
    if (AExpr.Kind <> ekCall) or TTopazCallExpression(AExpr).ArrayStyled or
       (TTopazCallExpression(AExpr).Callee.Kind <> ekVarConst) then
      exit;
    Name := TopazUpperCase(TTopazVarConstExpression(TTopazCallExpression(AExpr).Callee).Identifier.Term);
    if Name = '__ASMJUMPIF' then
      Result := CheckExpression(TTopazPackExpression(
        TTopazCallExpression(AExpr).Arguments).Elements[1]) = atBoolean
    else
      Result := (Name = '__ASMLABEL') or (Name = '__ASMJUMP') or (Name = '__ASMEND');
  end;

begin
  if not Assigned(AStmt) then
    exit(True);
  Result := False;
  if AStmt.Breakpoint then
    exit;

  case AStmt.Kind of
    skBlock, skPack: begin
      for I := 0 to TTopazBlockStatement(AStmt).Statements.Count - 1 do
        if not CheckStatement(TTopazBlockStatement(AStmt).Statements[I],
          ATopLevel, ALoopDepth) then
          exit;
      if not ATopLevel then
        for I := 0 to TTopazBlockStatement(AStmt).Statements.Count - 1 do
          if TTopazBlockStatement(AStmt).Statements[I].Kind = skVarConstDecl then begin
            SetLength(FDead, Length(FDead) + 1);
            FDead[High(FDead)] := TopazUpperCase(TTopazVarConstDeclStatement(
              TTopazBlockStatement(AStmt).Statements[I]).Name.Term);
          end;
      Result := True;
    end;
    skExpression:
      if IsAsmControl(TTopazExpressionStatement(AStmt).Expression) then
        Result := True
      else if TTopazExpressionStatement(AStmt).Expression.Kind = ekAssignment then
        Result := CheckAssignment(TTopazAssignmentExpression(
          TTopazExpressionStatement(AStmt).Expression))
      else
        Result := CheckAppend(TTopazExpressionStatement(AStmt).Expression);
    skVarConstDecl: begin
      Decl := TTopazVarConstDeclStatement(AStmt);
      if FGenerator and not ATopLevel then
        exit;
      Kind := TypeOfName(Decl.Typ);
      if not Assigned(Decl.Typ) and Assigned(Decl.Expression) then
        Kind := CheckExpression(Decl.Expression);
      if not (Kind in [atInteger, atDouble, atBoolean]) then
        exit;
      if Assigned(Decl.Expression) then begin
        Value := CheckExpression(Decl.Expression);
        if (Value <> Kind) and not ((Kind = atDouble) and (Value = atInteger)) then
          exit;
      end else if Decl.IsConst then
        exit;
      DeclName := TopazUpperCase(Decl.Name.Term);
      Index := IndexOf(DeclName);
      if (Index >= 0) and not ATopLevel then begin
        if not Contains(FDead, DeclName) or (FSymbols[Index].Kind <> Kind) or
           Contains(FLocked, DeclName) then
          exit;
        FSymbols[Index].ReadOnly := Decl.IsConst;
        for J := 0 to High(FDead) do
          if FDead[J] = DeclName then
            FDead[J] := '';
        exit(True);
      end;
      Result := Declare(DeclName, Kind, Decl.IsConst);
    end;
    skIf:
      Result := (CheckExpression(TTopazIfStatement(AStmt).Condition) = atBoolean) and
        CheckBody(TTopazIfStatement(AStmt).TrueBranch, ALoopDepth) and
        CheckBody(TTopazIfStatement(AStmt).ElseBranch, ALoopDepth);
    skWhile:
      Result := (CheckExpression(TTopazWhileStatement(AStmt).Condition) = atBoolean) and
        CheckBody(TTopazWhileStatement(AStmt).Body, ALoopDepth + 1);
    skRepeat:
      Result := not FGenerator and
        CheckBody(TTopazRepeatStatement(AStmt).Body, ALoopDepth + 1) and
        (CheckExpression(TTopazRepeatStatement(AStmt).Condition) = atBoolean);
    skCase: begin
      if FGenerator or
         (CheckExpression(TTopazCaseStatement(AStmt).Value) <> atInteger) then
        exit;
      for I := 0 to TTopazCaseStatement(AStmt).Cases.Count - 1 do begin
        CasePart := TTopazCaseStatement(AStmt).Cases[I];
        if not IsIntegerLabel(CasePart.Conditions) or
           not CheckBody(CasePart.Statement, ALoopDepth) then
          exit;
      end;
      if Assigned(TTopazCaseStatement(AStmt).DefaultCase) then
        if not CheckBody(TTopazCaseStatement(AStmt).DefaultCase.Statement,
          ALoopDepth) then
          exit;
      Result := True;
    end;
    skForSimple:
      Result := CheckFor(TTopazSimpleForStatement(AStmt), ALoopDepth);
    skForeach:
      Result := CheckForeach(TTopazForeachStatement(AStmt), ALoopDepth);
    skYield:
      if FGenerator and (FYields < TOPAZ_GENERATOR_MAX_YIELDS) then begin
        Inc(FYields);
        Result := CheckExpression(TTopazYieldStatement(AStmt).Expression) =
          FReturnKind;
      end;
    skExit:
      Result := not FGenerator and not Assigned(FLoop) and
        (not Assigned(TTopazExitStatement(AStmt).CodeExpression) or
         (CheckExpression(TTopazExitStatement(AStmt).CodeExpression) =
          FReturnKind));
    skBreak, skContinue:
      Result := (ALoopDepth > 0) and
        (TTopazLoopControlStatement(AStmt).Levels <= ALoopDepth) and
        (not Assigned(FLoop) or (TTopazLoopControlStatement(AStmt).Levels > 0)) and
        (not Assigned(TTopazLoopControlStatement(AStmt).Condition) or
         (CheckExpression(TTopazLoopControlStatement(AStmt).Condition) =
          atBoolean));
  end;
end;

function TTopazAutoValidator.CheckArrayForeach(
  AEach: TTopazForeachStatement; ALoopDepth: SizeInt): Boolean;
var
  Counter: UnicodeString;
  Source, Index, I, LockedCount: SizeInt;
  Kind: TTopazAutoType;
begin
  Result := False;
  if not FArrayGenerator or Assigned(AEach.CounterType) or
     (AEach.Collection.Kind <> ekVarConst) then
    exit;
  Source := IndexOf(TopazUpperCase(
    TTopazVarConstExpression(AEach.Collection).Identifier.Term));
  if Source < 0 then
    exit;
  case FSymbols[Source].Kind of
    atArrayInteger: Kind := atInteger;
    atArrayDouble: Kind := atDouble;
    else
      exit;
  end;
  Counter := TopazUpperCase(AEach.Counter.Term);
  Index := IndexOf(Counter);
  if Contains(FLocked, Counter) then
    exit;
  if AEach.CustomCounter then begin
    if (Index >= 0) and not Contains(FDead, Counter) then
      exit;
  end else if (Index < 0) or FSymbols[Index].ReadOnly then
    exit;
  if Index < 0 then begin
    if not Declare(Counter, Kind, False) then
      exit;
  end else if FSymbols[Index].Kind <> Kind then
    exit;
  if AEach.CustomCounter then
    for I := 0 to High(FDead) do
      if FDead[I] = Counter then
        FDead[I] := '';

  LockedCount := Length(FLocked);
  SetLength(FLocked, LockedCount + 1);
  FLocked[LockedCount] := Counter;
  Result := CheckStatement(AEach.Body, False, ALoopDepth + 1);
  SetLength(FLocked, LockedCount);
  SetLength(FDead, Length(FDead) + 1);
  FDead[High(FDead)] := Counter;
end;

function TTopazAutoValidator.CheckForeach(AEach: TTopazForeachStatement;
  ALoopDepth: SizeInt): Boolean;
var
  Call: TTopazCallExpression;
  Args: TTopazAutoExpressions;
  Callee: TTopazLoopCallee;
  Counter: UnicodeString;
  Index, I, J, Source, Count, Generators, LockedCount: SizeInt;
  Kind: TTopazAutoType;
  ArgName: UnicodeString;
begin
  if FGenerator and (AEach.Collection.Kind = ekVarConst) then
    exit(CheckArrayForeach(AEach, ALoopDepth));
  Result := False;
  if not Assigned(FResolver) or
     Assigned(AEach.CounterType) or (AEach.Collection.Kind <> ekCall) then
    exit;
  Call := TTopazCallExpression(AEach.Collection);
  if Call.ArrayStyled or (Call.Callee.Kind <> ekVarConst) then
    exit;
  Counter := TopazUpperCase(AEach.Counter.Term);
  Index := IndexOf(Counter);
  if Contains(FLocked, Counter) then
    exit;
  if AEach.CustomCounter then begin
    if (Index >= 0) and not Contains(FDead, Counter) then
      exit;
  end else if (Index < 0) or FSymbols[Index].ReadOnly then
    exit;

  Args := Arguments(Call);
  if Length(Args) > 4 then
    exit;
  Callee := Default(TTopazLoopCallee);
  Callee.Name := TopazUpperCase(TTopazVarConstExpression(Call.Callee).Identifier.Term);
  Callee.Generator := True;
  SetLength(Callee.Params, Length(Args));
  SetLength(Callee.Sources, Length(Args));
  for I := 0 to High(Args) do begin
    Callee.Sources[I] := -1;
    if Args[I].Kind = ekVarConst then begin
      ArgName := TopazUpperCase(
        TTopazVarConstExpression(Args[I]).Identifier.Term);
      Source := IndexOf(ArgName);
      if (Source >= 0) and
         (FSymbols[Source].Kind in [atArrayInteger, atArrayDouble]) then begin
        for J := 0 to High(FLoop.Variables) do
          if FLoop.Variables[J].Name = ArgName then
            Callee.Sources[I] := J;
        if Callee.Sources[I] < 0 then
          exit;
        if FSymbols[Source].Kind = atArrayInteger then
          Callee.Params[I] := lkIntegerArray
        else
          Callee.Params[I] := lkDoubleArray;
        continue;
      end;
    end;
    case CheckExpression(Args[I]) of
      atInteger: Callee.Params[I] := lkInteger;
      atDouble: Callee.Params[I] := lkDouble;
      atBoolean: Callee.Params[I] := lkBoolean;
      else
        exit;
    end;
  end;

  Generators := 0;
  Count := Length(FLoop.Callees);
  for I := 0 to Count - 1 do
    if FLoop.Callees[I].Generator then
      Inc(Generators);
  if (Generators >= TOPAZ_LOOP_MAX_GENERATORS) or
     not FResolver(Callee) then
    exit;
  case Callee.ReturnKind of
    lkInteger: Kind := atInteger;
    lkDouble: Kind := atDouble;
    lkBoolean: Kind := atBoolean;
    else
      exit;
  end;
  if AEach.CustomCounter and (Index < 0) then begin
    if not Declare(Counter, Kind, False) then
      exit;
  end else if FSymbols[Index].Kind <> Kind then
    exit;
  if AEach.CustomCounter then
    for I := 0 to High(FDead) do
      if FDead[I] = Counter then
        FDead[I] := '';
  Callee.BufferIndex := TOPAZ_LOOP_MAX_VARIABLES + Generators;
  SetLength(FLoop.Callees, Count + 1);
  FLoop.Callees[Count] := Callee;

  LockedCount := Length(FLocked);
  SetLength(FLocked, LockedCount + 1);
  FLocked[LockedCount] := Counter;
  Result := CheckStatement(AEach.Body, False, ALoopDepth + 1);
  SetLength(FLocked, LockedCount);
  SetLength(FDead, Length(FDead) + 1);
  FDead[High(FDead)] := Counter;
end;

function TTopazAutoValidator.Check(AStmt: TTopazFuncDeclStatement): Boolean;
var
  I: SizeInt;
  Kind: TTopazAutoType;
begin
  Result := False;
  FName := TopazUpperCase(AStmt.Name.Term);
  FReturnKind := TypeOfName(AStmt.Prototype.ReturnType);
  if not (FReturnKind in [atInteger, atDouble, atBoolean]) or
     (AStmt.Prototype.Params.Count > 4) then
    exit;
  SetLength(FParamKinds, AStmt.Prototype.Params.Count);
  for I := 0 to AStmt.Prototype.Params.Count - 1 do begin
    if not (AStmt.Prototype.Params[I].ParamRefType in [prfDefault, prfConst]) then
      exit;
    Kind := TypeOfName(AStmt.Prototype.Params[I].ParamXType);
    FParamKinds[I] := Kind;
    if FGenerator and (Kind in [atArrayInteger, atArrayDouble]) then
      FArrayGenerator := True;
    if not Declare(TopazUpperCase(AStmt.Prototype.Params[I].Name.Term), Kind,
      AStmt.Prototype.Params[I].ParamRefType = prfConst) then
      exit;
  end;
  if not FGenerator and not Declare('RESULT', FReturnKind, False) then
    exit;
  Result := CheckStatement(AStmt.Body, True, 0);
end;

function IsAutoCompilable(AVM: TTopazVirtualMachineBase;
  AStatement: TTopazFuncDeclStatement; ANoSelfCalls: Boolean): Boolean;
var
  Validator: TTopazAutoValidator;
begin
  Validator := TTopazAutoValidator.Create(AVM);
  try
    Validator.FGenerator := fpfGenerator in AStatement.Prototype.Flags;
    Validator.FNoSelfCalls := ANoSelfCalls or Validator.FGenerator;
    Result := Validator.Check(AStatement);
  finally
    Validator.Free;
  end;
end;
