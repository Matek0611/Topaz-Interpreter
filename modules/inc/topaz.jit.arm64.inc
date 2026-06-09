type

  TTopazARM64Emitter = class;
  TTopazNativeEmitter = TTopazARM64Emitter;
  TTopazARM64EmitterState = class;

  TTopazARM64EmitterVarLocation = (locGPRRegister, locFPRRegister, locStack, locParentStack);

  { TTopazARM64EmitterVarInfo }

  TTopazARM64EmitterVarInfo = record
  public
    Name: UnicodeString;
    Kind: TTopazObjectKind;
    ParentLevel: Integer;
    RefType: TTopazFunctionPrototypeParamRefType;
    case Location: TTopazARM64EmitterVarLocation of
      locGPRRegister, locFPRRegister: (Index: Byte);
      locStack, locParentStack: (StackOffset: Integer);
  end;

  TTopazARM64EmitterVarInfoList = class(specialize TTopazHashMap<UnicodeString, TTopazARM64EmitterVarInfo, TTopazHashMapStringFunction>);

  { TTopazARM64EmitterFunctionContext }

  TTopazARM64EmitterFunctionContext = class
  private
    FState: TTopazARM64EmitterState;
    FName: UnicodeString;
    FNextFreeFPR: Byte;
    FNextFreeGPR: Byte;
    FParent: TTopazARM64EmitterFunctionContext;
    FStackFrameSize: Integer;
    FStaticLinkOffset: Integer;
    FVariables: TTopazARM64EmitterVarInfoList;
  public
    constructor Create(AState: TTopazARM64EmitterState; AName: UnicodeString);
    destructor Destroy; override;

    property Parent: TTopazARM64EmitterFunctionContext read FParent;
    property Name: UnicodeString read FName;
    property Variables: TTopazARM64EmitterVarInfoList read FVariables;
    property NextFreeGPR: Byte read FNextFreeGPR write FNextFreeGPR;
    property NextFreeFPR: Byte read FNextFreeFPR write FNextFreeFPR;
    property StackFrameSize: Integer read FStackFrameSize write FStackFrameSize;
    property StaticLinkOffset: Integer read FStaticLinkOffset write FStaticLinkOffset;
  end;

  { TTopazARM64EmitterState }

  TTopazARM64EmitterState = class
  private
    FEmitter: TTopazARM64Emitter;
    FBaseEmitter: TTopazXEmitter;
    FFunctionContext: TTopazARM64EmitterFunctionContext;
    FModuleID: SizeInt;
    FStartPos, FEndPos: TTopazSourcePosition;
  public
    constructor Create(AEmitter: TTopazARM64Emitter; ABase: TTopazXEmitter;
      AModuleID: SizeInt);
    destructor Destroy; override;

    procedure UpdatePosition(AElement: TTopazAbstractElement);

    function GetVar(AName: TTopazSourceString): TTopazARM64EmitterVarInfo;
    function NewVar(var ACode: TTopazJITCode; AName: TTopazSourceString;
      AKind: TTopazObjectKind; AID: Integer;
      ARefType: TTopazFunctionPrototypeParamRefType): TTopazARM64EmitterVarInfo;

    property FunctionContext: TTopazARM64EmitterFunctionContext read FFunctionContext write FFunctionContext;
    property ModuleID: SizeInt read FModuleID;
  end;

  { TTopazARM64Emitter }

  TTopazARM64Emitter = class(TTopazNativeBaseEmitter)
  private
    function GetExpressionKind(AExpr: TTopazExpression; var AState: TTopazARM64EmitterState): TTopazObjectKind;
  protected
    procedure Emit32(var ACode: TTopazJITCode; AInstruction: Cardinal); inline;
    procedure EmitMovX(var ACode: TTopazJITCode; ADestReg, ASrcReg: Byte); inline;
    procedure EmitFMovD(var ACode: TTopazJITCode; ADestReg, ASrcReg: Byte); inline;
    procedure EmitFMovS(var ACode: TTopazJITCode; ADestReg, ASrcReg: Byte); inline;
    procedure EmitMov8(var ACode: TTopazJITCode; AReg: Byte; AValue: UInt8); inline;
    procedure EmitMov16(var ACode: TTopazJITCode; AReg: Byte; AValue: UInt16); inline;
    procedure EmitMov32(var ACode: TTopazJITCode; AReg: Byte; AValue: UInt32); inline;
    procedure EmitMov64(var ACode: TTopazJITCode; AReg: Byte; AValue: UInt64); inline;
    procedure EmitSclConvertIntToDouble(var ACode: TTopazJITCode;
      ADestFPR, ASrcGPR: Byte); inline;
    procedure EmitSclConvertIntToSingle(var ACode: TTopazJITCode;
      ADestFPR, ASrcGPR: Byte); inline;
    procedure EmitLoadVar(var ACode: TTopazJITCode;
      constref AVarInfo: TTopazARM64EmitterVarInfo; AReg: Byte);
    procedure EmitStoreVar(var ACode: TTopazJITCode;
      constref AVarInfo: TTopazARM64EmitterVarInfo; AReg: Byte);

    procedure EmitExpressionToRegister(const AExpr: TTopazExpression; AReg: Byte;
      var ACode: TTopazJITCode; var AState: TTopazARM64EmitterState);
    procedure EmitBlock(const AStmt: TTopazStatement; var ACode: TTopazJITCode;
      var AState: TTopazARM64EmitterState);
    procedure EmitFunction(const AStmt: TTopazStatement; var ACode: TTopazJITCode;
      var AState: TTopazARM64EmitterState; AIsNested: Boolean);
  public
    constructor Create(AVM: TTopazVirtualMachineBase); override;

    function Emit(AStatement: TTopazFuncDeclStatement; AEmitter: TTopazXEmitter;
      AModuleID: SizeInt): TTopazJITCode; override;
  end;

constructor TTopazARM64EmitterFunctionContext.Create(
  AState: TTopazARM64EmitterState; AName: UnicodeString);
begin
  FState := AState;
  FParent := AState.FunctionContext;
  FName := AName;
  FNextFreeGPR := 19; // X19-X25 safe regs (Callee-saved)
  FNextFreeFPR := 8; // D8-D15 FPU safe regs
  FStackFrameSize := 16; // safe stack margin
  FStaticLinkOffset := 0;
  FVariables := TTopazARM64EmitterVarInfoList.Create();
end;

destructor TTopazARM64EmitterFunctionContext.Destroy;
begin
  FVariables.Free;

  inherited Destroy;
end;

{ TTopazARM64EmitterState }

constructor TTopazARM64EmitterState.Create(AEmitter: TTopazARM64Emitter;
  ABase: TTopazXEmitter; AModuleID: SizeInt);
begin
  inherited Create;

  FEmitter := AEmitter;
  FBaseEmitter := ABase;
  FModuleID := AModuleID;
  FFunctionContext := nil;
  FStartPos := TTopazSourcePosition.Empty;
  FEndPos := TTopazSourcePosition.Empty;
end;

destructor TTopazARM64EmitterState.Destroy;
begin
  if Assigned(FFunctionContext) then
    FFunctionContext.Free;

  inherited Destroy;
end;

procedure TTopazARM64EmitterState.UpdatePosition(AElement: TTopazAbstractElement);
begin
  FStartPos := AElement.StartPos;
  FEndPos := AElement.EndPos;
end;

function TTopazARM64EmitterState.GetVar(AName: TTopazSourceString
  ): TTopazARM64EmitterVarInfo;
var
  Ctx: TTopazARM64EmitterFunctionContext;
  Level: Integer;
begin
  Ctx := FunctionContext;
  Level := 0;
  AName := TopazUpperCase(AName);

  while Assigned(Ctx) do begin
    if Ctx.Variables.FindOnly(AName, Result) then begin
      Result.ParentLevel := Level;
      if Level > 0 then
        Result.Location := locParentStack;
      exit;
    end;

    Ctx := Ctx.Parent;
    Inc(Level);
  end;

  raise ETopazSyntaxError.Create(FStartPos, FEndPos, secIdentifierNotFound, [AName]);
end;

function TTopazARM64EmitterState.NewVar(var ACode: TTopazJITCode;
  AName: TTopazSourceString; AKind: TTopazObjectKind; AID: Integer;
  ARefType: TTopazFunctionPrototypeParamRefType): TTopazARM64EmitterVarInfo;

  procedure SpillToStack;
  begin
    Result.Location := locStack;
    FunctionContext.StackFrameSize := (FunctionContext.StackFrameSize + 7) and not 7;
    Result.StackOffset := -FunctionContext.StackFrameSize;
    FunctionContext.FStackFrameSize += 8;

    if AID >= 0 then
      FEmitter.Emit32(ACode, $F8000000 or $380000 or ((Cardinal(Result.StackOffset) and $1FF) shl 12) or ($1D shl 5) or Byte(AID));
  end;

begin
  with Result do begin
    Name := TopazUpperCase(AName);
    Kind := AKind;
    ParentLevel := 0;
    RefType := ARefType;
  end;

  if AKind in [okSingle, okDouble, okCurrency] then begin
    if FunctionContext.NextFreeFPR <= 15 then begin
      Result.Location := locFPRRegister;
      Result.Index := FunctionContext.NextFreeFPR;
      if AID >= 0 then // capture arg from ABI D0-D7
        FEmitter.Emit32(ACode, $4E601800 or (Byte(AID) shl 5) or Result.Index);
      Inc(FunctionContext.FNextFreeFPR);
    end else SpillToStack;
  end else begin
    if FunctionContext.NextFreeGPR <= 25 then begin
      Result.Location := locGPRRegister;
      Result.Index := FunctionContext.NextFreeGPR;
      if AID >= 0 then
        FEmitter.EmitMovX(ACode, Result.Index, AID);
      Inc(FunctionContext.FNextFreeGPR);
    end else SpillToStack;
  end;

  FunctionContext.Variables[AName] := Result;
end;

{ TTopazARM64Emitter }

function TTopazARM64Emitter.GetExpressionKind(AExpr: TTopazExpression;
  var AState: TTopazARM64EmitterState): TTopazObjectKind;

  function GetBinaryExprKind: TTopazObjectKind;
  var
    Ex: TTopazBinaryExpression absolute AExpr;
    OKind, LKind, RKind: TTopazObjectKind;
  begin
    Result := okInt64;

    if Ex.Operation.Kind in [stkNotEqual..stkIs] then
      exit(okBoolean);

    LKind := GetExpressionKind(Ex.Left, AState);
    RKind := GetExpressionKind(Ex.Right, AState);

    for OKind in [okDouble, okSingle, okCurrency] do
      if (LKind = OKind) or (RKind = OKind) then
        exit(OKind);
  end;

begin
  case AExpr.Kind of
    ekLiteral:
      Result := TTopazObjectKind(FVM.GetObjectKind(TTopazXLiteralExpression(AExpr).ObjectPtr));
    ekUnary:
      Result := GetExpressionKind(TTopazUnaryExpression(AExpr).Operand, AState);
    ekBinary:
      Result := GetBinaryExprKind;
    ekAssignment:
      Result := AState.GetVar(TTopazAssignmentExpression(AExpr).Identifier.Term).Kind;
    ekComplexAssignment:
      Result := GetExpressionKind(TTopazComplexAssignmentExpression(AExpr).Element, AState);
    ekEnhancedString:
      Result := okUnicodeString;
    else Result := okInt64;
  end;
end;

procedure TTopazARM64Emitter.Emit32(var ACode: TTopazJITCode;
  AInstruction: Cardinal);
var
  CodeLen: SizeInt;
begin
  CodeLen := Length(ACode);
  SetLength(ACode, CodeLen + 4);

  PCardinal(@ACode[CodeLen])^ := {$ifdef FPC_BIG_ENDIAN}SwapEndian{$endif}(AInstruction);
end;

procedure TTopazARM64Emitter.EmitMovX(var ACode: TTopazJITCode; ADestReg,
  ASrcReg: Byte);
begin
  Emit32(ACode, $AA0003E0 or (ASrcReg shl 16) or ADestReg); // orr xDest, xzr, xSrc
end;

procedure TTopazARM64Emitter.EmitFMovD(var ACode: TTopazJITCode; ADestReg,
  ASrcReg: Byte);
begin
  Emit32(ACode, $1E604000 or (ASrcReg shl 5) or ADestReg); // fmov dDest, dSrc
end;

procedure TTopazARM64Emitter.EmitFMovS(var ACode: TTopazJITCode; ADestReg,
  ASrcReg: Byte);
begin
  Emit32(ACode, $1E204000 or (ASrcReg shl 5) or ADestReg); // fmov sDest, sSrc
end;

procedure TTopazARM64Emitter.EmitMov8(var ACode: TTopazJITCode; AReg: Byte;
  AValue: UInt8);
begin
  EmitMov16(ACode, AReg, AValue);
end;

procedure TTopazARM64Emitter.EmitMov16(var ACode: TTopazJITCode; AReg: Byte;
  AValue: UInt16);
begin
  Emit32(ACode, $52800000 or (Cardinal(AValue) shl 5) or AReg); // movz wReg, #AValue
end;

procedure TTopazARM64Emitter.EmitMov32(var ACode: TTopazJITCode; AReg: Byte;
  AValue: UInt32);
var
  LowWord, HighWord: Word;
begin
  LowWord := AValue and $FFFF;
  HighWord := (AValue shr 16) and $FFFF;

  EmitMov16(ACode, AReg, LowWord);
  Emit32(ACode, $72A00000 or (1 shl 21) or (Cardinal(HighWord) shl 5) or AReg); // movk wReg, #HighWord, lsl #16
end;

procedure TTopazARM64Emitter.EmitMov64(var ACode: TTopazJITCode; AReg: Byte;
  AValue: UInt64);
var
  W0, W1, W2, W3: Word;
begin
  W0 := AValue and $FFFF;
  W1 := (AValue shr 16) and $FFFF;
  W2 := (AValue shr 32) and $FFFF;
  W3 := (AValue shr 48) and $FFFF;

  Emit32(ACode, $D2800000 or (Cardinal(W0) shl 5) or AReg); // movz xReg, #W0

  if W1 <> 0 then
    Emit32(ACode, $F2A00000 or (1 shl 21) or (Cardinal(W1) shl 5) or AReg); // movk xReg, #W1, LSL #16
  if W2 <> 0 then
    Emit32(ACode, $F2A00000 or (2 shl 21) or (Cardinal(W2) shl 5) or AReg); // movk xReg, #W2, LSL #32
  if W3 <> 0 then
    Emit32(ACode, $F2A00000 or (3 shl 21) or (Cardinal(W3) shl 5) or AReg); // movk xReg, #W3, LSL #48
end;

procedure TTopazARM64Emitter.EmitSclConvertIntToDouble(
  var ACode: TTopazJITCode; ADestFPR, ASrcGPR: Byte);
begin
  Emit32(ACode, $1E620000 or (Cardinal(ASrcGPR) shl 5) or ADestFPR); // scvtf dDestFPR, xSrcGPR
end;

procedure TTopazARM64Emitter.EmitSclConvertIntToSingle(
  var ACode: TTopazJITCode; ADestFPR, ASrcGPR: Byte);
begin
  Emit32(ACode, $1E220000 or (Cardinal(ASrcGPR) shl 5) or ADestFPR); // scvtf sDestFPR, xSrcGPR
end;

procedure TTopazARM64Emitter.EmitLoadVar(var ACode: TTopazJITCode; constref
  AVarInfo: TTopazARM64EmitterVarInfo; AReg: Byte);
var
  Offset, Level: Cardinal;
begin
  case AVarInfo.Location of
    locGPRRegister:
      EmitMovX(ACode, AReg, AVarInfo.Index);
    locFPRRegister:
      EmitFMovD(ACode, AReg, AVarInfo.Index);
    locStack: begin
      Offset := Cardinal(AVarInfo.StackOffset) and $1FFF;

      if AVarInfo.Kind in [okSingle, okDouble] then
        Emit32(ACode, $FC400200 or AReg or (Offset shl 12)) // ldur dReg, [x29, #offset]
      else
        Emit32(ACode, $F84003A0 or AReg or (Offset shl 12)); // ldur xReg, [x29, #offset]
    end;
    locParentStack: begin
      EmitMovX(ACode, 16, 29);

      for Level := 1 to AVarInfo.ParentLevel do
        Emit32(ACode, $F8400210 or 16 or (0 shl 12)); // ldur x16, [x16, #0]

      Offset := Cardinal(AVarInfo.StackOffset) and $1FFF;

      if AVarInfo.Kind in [okSingle, okDouble] then
        Emit32(ACode, $FC400200 or AReg or (Offset shl 12)) // ldur dReg, [x16, #offset]
      else
        Emit32(ACode, $F8400200 or AReg or (Offset shl 12)); // ldur xReg, [x16, #offset]
    end;
  end;
end;

procedure TTopazARM64Emitter.EmitStoreVar(var ACode: TTopazJITCode; constref
  AVarInfo: TTopazARM64EmitterVarInfo; AReg: Byte);
var
  Offset, Level: Cardinal;
begin
  case AVarInfo.Location of
    locGPRRegister:
      EmitMovX(ACode, AVarInfo.Index, AReg);
    locFPRRegister:
      EmitFMovD(ACode, AVarInfo.Index, AReg);
    locStack: begin
      Offset := Cardinal(AVarInfo.StackOffset) and $1FFF;

      if AVarInfo.Kind in [okSingle, okDouble] then
        Emit32(ACode, $FC0003A0 or (AReg shl 5) or (Offset shl 12)) // stur dReg, [x29, #offset]
      else
        Emit32(ACode, $F80003A0 or (AReg shl 5) or (Offset shl 12)); // stur xReg, [x29, #offset]
    end;
    locParentStack: begin
      EmitMovX(ACode, 16, 29);

      for Level := 1 to AVarInfo.ParentLevel do
        Emit32(ACode, $F8400210 or 16 or (0 shl 12));

      Offset := Cardinal(AVarInfo.StackOffset) and $1FFF;

      if AVarInfo.Kind in [okSingle, okDouble] then
        Emit32(ACode, $FC000200 or (AReg shl 5) or (Offset shl 12)) // stur dReg, [x16, #offset]
      else
        Emit32(ACode, $F8000200 or (AReg shl 5) or (Offset shl 12)); // stur xReg, [x16, #offset]
    end;
  end;
end;

procedure TTopazARM64Emitter.EmitExpressionToRegister(
  const AExpr: TTopazExpression; AReg: Byte; var ACode: TTopazJITCode;
  var AState: TTopazARM64EmitterState);

  procedure EmitLiteral;
  var
    Lit: TTopazXLiteralExpression absolute AExpr;
    LValue: Pointer;
  begin
    LValue := FVM.GetObjectDataPtr(Lit.ObjectPtr);

    case TTopazObjectKind(FVM.GetObjectKind(Lit.ObjectPtr)) of
      okUnicodeString: begin
        LValue := Pointer(PTopazSourceString(AState.FBaseEmitter.GetStringLiteral(TTopazSourceString(LValue)))^);
        EmitMov64(ACode, AReg, UInt64(LValue));
      end;
      okChar:
        EmitMov8(ACode, AReg, UInt8(LValue^));
      okWideChar:
        EmitMov16(ACode, AReg, UInt16(LValue^));
      okLongInt, okSingle:
        EmitMov32(ACode, AReg, UInt32(LValue^));
      okInt64, okQWord, okDouble:
        EmitMov64(ACode, AReg, UInt64(LValue^));
      else raise ETopazSyntaxError.Create(Lit.StartPos, Lit.EndPos, secIllegalExpression, []);
    end;
  end;

  procedure EmitUnary;
  var
    Unary: TTopazUnaryExpression absolute AExpr;
  begin

  end;

  procedure EmitBinary;
  var
    Binary: TTopazBinaryExpression absolute AExpr;
  begin

  end;

  procedure EmitVarConst;
  var
    VC: TTopazVarConstExpression absolute AExpr;
    VInfo: TTopazARM64EmitterVarInfo;
  begin
    VInfo := AState.GetVar(VC.Identifier.Term);
    EmitLoadVar(ACode, VInfo, AReg);
  end;

  procedure EmitAssign;
  var
    Asgn: TTopazAssignmentExpression absolute AExpr;
    VInfo: TTopazARM64EmitterVarInfo;
    ExprKind, OpKind: TTopazObjectKind;
    Offset: Cardinal;

    procedure DoRaiseError; inline;
    begin
      raise ETopazSyntaxError.Create(Asgn.StartPos, Asgn.EndPos, secIllegalExpression, []);
    end;

  begin
    VInfo := AState.GetVar(Asgn.Identifier.Term);
    ExprKind := GetExpressionKind(Asgn.Value, AState);

    if VInfo.Kind in [okAnsiString..okPWideChar] then begin
      if VInfo.Location = locStack then begin
        Offset := Cardinal(Abs(VInfo.StackOffset)) and $FFF;
        Emit32(ACode, $910003A0 or (Offset shl 10) or (29 shl 5) or 0); // add x0, x29, #offset
      end;

      EmitMov64(ACode, 1, Ord(VInfo.Kind));
      EmitExpressionToRegister(Asgn.Value, 2, ACode, AState);
      EmitMov64(ACode, 3, Ord(ExprKind));
      EmitMov64(ACode, 16, Int64(@JIT_StringAssignUnified));
      Emit32(ACode, $D63F0200); // blr x16

      if AReg <> 0 then
        EmitMovX(ACode, AReg, 0);

      exit;
    end;

    OpKind := VInfo.Kind;
    if (VInfo.Kind in [okSingle, okDouble]) or (ExprKind in [okSingle, okDouble]) then
      if (VInfo.Kind = okDouble) or (ExprKind = okDouble) then
        OpKind := okDouble
      else
        OpKind := okSingle
    else if (VInfo.Kind = okCurrency) or (ExprKind = okCurrency) then
      OpKind := okCurrency;

    if Asgn.Operation.Kind <> stkAssign then begin
      EmitLoadVar(ACode, VInfo, 9);
      if (VInfo.Kind in [okByte..okInt64, okCurrency]) and (OpKind = okDouble) then
        EmitSclConvertIntToDouble(ACode, 9, 9)
      else if (VInfo.Kind in [okByte..okInt64, okCurrency]) and (OpKind = okSingle) then
        EmitSclConvertIntToSingle(ACode, 9, 9);
    end;

    EmitExpressionToRegister(Asgn.Value, 10, ACode, AState);
    if (ExprKind in [okByte..okInt64, okCurrency]) and (OpKind = okDouble) then
      EmitSclConvertIntToDouble(ACode, 10, 10)
    else if (ExprKind in [okByte..okInt64, okCurrency]) and (OpKind = okSingle) then
      EmitSclConvertIntToSingle(ACode, 10, 10)
    else if (ExprKind = okDouble) and (OpKind = okSingle) then
      Emit32(ACode, $1E62414A)  // fcvt s10, d10
    else if (ExprKind = okSingle) and (OpKind = okDouble) then
      Emit32(ACode, $1E22C14A); // fcvt d10, s10

    case OpKind of
      okDouble:
        case Asgn.Operation.Kind of
          stkAssign:
            EmitFMovD(ACode, 9, 10);
          stkPlusEqual:
            Emit32(ACode, $1E6A2929); // fadd d9, d9, d10
          stkMinusEqual:
            Emit32(ACode, $1E6A3929); // fsub d9, d9, d10
          stkAsteriskEqual:
            Emit32(ACode, $1E6A0929); // fmul d9, d9, d10
          stkDivEqual:
            Emit32(ACode, $1E6A1929); // fdiv d9, d9, d10
          stkPowEqual: begin
            EmitFMovD(ACode, 0, 9);
            EmitFMovD(ACode, 1, 10);
            EmitMov64(ACode, 16, Int64(@JIT_DoublePow));
            Emit32(ACode, $D63F0200); // blr x16
            EmitFMovD(ACode, 9, 0);
          end;
          else DoRaiseError;
        end;
      okSingle:
        case Asgn.Operation.Kind of
          stkAssign:
            EmitFMovS(ACode, 9, 10);
          stkPlusEqual:
            Emit32(ACode, $1E2A2929); // fadd s9, s9, s10
          stkMinusEqual:
            Emit32(ACode, $1E2A3929); // fsub s9, s9, s10
          stkAsteriskEqual:
            Emit32(ACode, $1E2A0929); // fmul s9, s9, s10
          stkDivEqual:
            Emit32(ACode, $1E2A1929); // fdiv s9, s9, s10
          stkPowEqual: begin
            EmitFMovS(ACode, 0, 9);
            EmitFMovS(ACode, 1, 10);
            EmitMov64(ACode, 16, Int64(@JIT_SinglePow));
            Emit32(ACode, $D63F0200); // blr x16
            EmitFMovS(ACode, 9, 0);
          end;
          else DoRaiseError;
        end;
      okCurrency:
        case Asgn.Operation.Kind of
          stkAssign:
            EmitMovX(ACode, 9, 10);
          stkPlusEqual:
            Emit32(ACode, $8B0A0129); // add x9, x9, x10
          stkMinusEqual:
            Emit32(ACode, $CB0A0129); // sub x9, x9, x10
          stkAsteriskEqual: begin
            EmitMovX(ACode, 0, 9);
            EmitMovX(ACode, 1, 10);
            EmitMov64(ACode, 16, Int64(@JIT_CurrencyMul));
            Emit32(ACode, $D63F0200); // blr x16
            EmitMovX(ACode, 9, 0);
          end;
          stkDivEqual: begin
            EmitMovX(ACode, 0, 9);
            EmitMovX(ACode, 1, 10);
            EmitMov64(ACode, 16, Int64(@JIT_CurrencyDiv));
            Emit32(ACode, $D63F0200); // blr x16
            EmitMovX(ACode, 9, 0);
          end;
          stkPowEqual: begin
            EmitSclConvertIntToDouble(ACode, 0, 9);
            EmitMov64(ACode, 16, Int64(10000));
            EmitSclConvertIntToDouble(ACode, 1, 16);
            Emit32(ACode, $1E611800); //
            EmitSclConvertIntToDouble(ACode, 1, 10);

            if ExprKind = okCurrency then
              Emit32(ACode, $1E611821);

            EmitMov64(ACode, 16, Int64(@JIT_DoublePow));
            Emit32(ACode, $D63F0200); // blr x16
            EmitMov64(ACode, 16, Int64(10000));
            EmitSclConvertIntToDouble(ACode, 1, 16);
            Emit32(ACode, $1E610800); //
            Emit32(ACode, $9E610009); //
          end;
          else DoRaiseError;
        end;
      else case Asgn.Operation.Kind of
        stkAssign:
          EmitMovX(ACode, 9, 10);
        stkPlusEqual:
          Emit32(ACode, $8B0A0129); // add x9, x9, x10
        stkMinusEqual:
          Emit32(ACode, $CB0A0129); // sub x9, x9, x10
        stkAsteriskEqual:
          Emit32(ACode, $9B0A7D29); // mul x9, x9, x10
        stkDivEqual:
          Emit32(ACode, $9ACA0D29); // sdiv x9, x9, x10
        stkShlEqual:
          Emit32(ACode, $9ACA2129); // lslv x9, x9, x10
        stkShrEqual:
          Emit32(ACode, $9ACA2529); // lsrv x9, x9, x10
        stkPowEqual: begin
          EmitMovX(ACode, 0, 9);
          EmitMovX(ACode, 1, 10);
          EmitMov64(ACode, 16, Int64(@JIT_Int64Pow));
          Emit32(ACode, $D63F0200); // blr x16
          EmitMovX(ACode, 9, 0);
        end;
      end;
    end;

    if (OpKind = okDouble) and (VInfo.Kind in [okByte..okInt64, okCurrency]) then begin
      if VInfo.Kind = okCurrency then begin
        EmitMov64(ACode, 16, Int64(10000));
        EmitSclConvertIntToDouble(ACode, 1, 16);
        Emit32(ACode, $1E610800); // fmul d0, d0, d1
        Emit32(ACode, $9E610009); // fcvtnu x9, d0
      end else Emit32(ACode, $9E780129); // fcvtzs x9, d9
    end else if (OpKind = okSingle) and (VInfo.Kind in [okByte..okInt64, okCurrency]) then begin
      if VInfo.Kind = okCurrency then begin
        EmitMov64(ACode, 16, Int64(10000));
        EmitSclConvertIntToSingle(ACode, 1, 16);
        Emit32(ACode, $1E210800); // fmul s0, s0, s1
        Emit32(ACode, $9E210009); // fcvtnu x9, s0
      end else Emit32(ACode, $9E380129); // fcvtzs x9, s9
    end else if (OpKind = okDouble) and (VInfo.Kind = okSingle) then
      Emit32(ACode, $1E624129) // fcvt s9, d9
    else if (OpKind in [okByte..okInt64]) and (VInfo.Kind = okCurrency) then begin
      EmitMov64(ACode, 10, 10000);
      Emit32(ACode, $9B0A7D29); // mul x9, x9, x10
    end else if (OpKind = okCurrency) and (VInfo.Kind in [okByte..okInt64]) then begin
      EmitMov64(ACode, 10, 10000);
      Emit32(ACode, $9ACA0D29); // sdiv x9, x9, x10
    end;

    EmitStoreVar(ACode, VInfo, 9);

    if (AReg <> 9) and (VInfo.Kind in [okSingle, okDouble]) then
      case VInfo.Kind of
        okSingle:
          EmitFMovS(ACode, AReg, 9);
        okDouble:
          EmitFMovD(ACode, AReg, 9);
      end
    else
      EmitMovX(ACode, AReg, 9);
  end;

begin
  case AExpr.Kind of
    ekLiteral:
      EmitLiteral;
    ekUnary:
      EmitUnary;
    ekBinary:
      EmitBinary;
    ekVarConst:
      EmitVarConst;
    ekAssignment:
      EmitAssign;
    else raise ETopazSyntaxError.Create(AExpr.StartPos, AExpr.EndPos, secIllegalExpression, []);
  end;
end;

procedure TTopazARM64Emitter.EmitBlock(const AStmt: TTopazStatement;
  var ACode: TTopazJITCode; var AState: TTopazARM64EmitterState);
var
  i: SizeInt;
begin
  AState.UpdatePosition(AStmt);

  case AStmt.Kind of
    skBlock:
      for i := 0 to TTopazBlockStatement(AStmt).Statements.Count - 1 do
        EmitBlock(TTopazBlockStatement(AStmt).Statements[i], ACode, AState);
    skExpression:
      EmitExpressionToRegister(TTopazExpressionStatement(AStmt).Expression, 0, ACode, AState);

    else raise ETopazSyntaxError.Create(AStmt.StartPos, AStmt.EndPos, secIllegalExpression, []);
  end;
end;

procedure TTopazARM64Emitter.EmitFunction(const AStmt: TTopazStatement;
  var ACode: TTopazJITCode; var AState: TTopazARM64EmitterState;
  AIsNested: Boolean);
var
  S: TTopazFuncDeclStatement absolute AStmt;
  Ctx: TTopazARM64EmitterFunctionContext;
  StackAllocPatchPos: SizeInt;
  ResVar: TTopazARM64EmitterVarInfo;

  procedure SetupArguments;
  var
    i, id: SizeInt;
  begin
    for i := 0 to S.Prototype.Params.Count - 1 do begin
      id := AState.FBaseEmitter.GetType(S.Prototype.Params[i].ParamXType, AState.ModuleID);
      AState.NewVar(ACode, TopazUpperCase(S.Prototype.Params[i].Name.Term), TTopazObjectKind(FVM.GetTypeKind(FVM.GetType(AState.ModuleID, id))), i, S.Prototype.Params[i].ParamRefType);
    end;
  end;

  procedure ClearResult; inline;
  begin
    if Assigned(S.Prototype.ReturnType) then begin
      Emit32(ACode, $AA1F03E0); // mov x0, xzr
      Emit32(ACode, $4F00E400); // movi v0.16b, #0
    end;
  end;

begin
  Ctx := TTopazARM64EmitterFunctionContext.Create(AState, TopazUpperCase(S.Name.Term));
  AState.FunctionContext := Ctx;

  Emit32(ACode, $A9BB53F3); // stp x19, x20, [sp, #-80]!
  Emit32(ACode, $A9017BFD); // stp x29, x30, [sp, #16]
  Emit32(ACode, $910043FD); // add x29, sp, #16

  if AIsNested then begin
    AState.FunctionContext.StackFrameSize := (AState.FunctionContext.StackFrameSize + 7) and not 7;
    AState.FunctionContext.StaticLinkOffset := -AState.FunctionContext.StackFrameSize;
    AState.FunctionContext.FStackFrameSize += 8;
    Emit32(ACode, $F8000000 or $380000 or ((Cardinal(AState.FunctionContext.StaticLinkOffset) and $1FF) shl 12) or ($1D shl 5) or 15); // stur x15, [x29, #StaticLinkOffset]
  end;

  StackAllocPatchPos := Length(ACode);
  Emit32(ACode, 0);

  if Assigned(S.Body) then begin
    if not S.Prototype.Params.Empty then
      SetupArguments
    else
      ClearResult;

    if Assigned(S.Prototype.ReturnType) then
      ResVar := AState.NewVar(
        ACode,
        'RESULT',
        TTopazObjectKind(FVM.GetTypeKind(FVM.GetType(
          AState.ModuleID,
          AState.FBaseEmitter.GetType(S.Prototype.ReturnType, AState.ModuleID)
        ))),
        0,
        prfDefault
      );

    EmitBlock(S.Body, ACode, AState);

    if Assigned(S.Prototype.ReturnType) then
      EmitStoreVar(ACode, ResVar, 0);
  end else ClearResult;

  AState.FunctionContext.StackFrameSize := (AState.FunctionContext.StackFrameSize + 15) and not 15;
  PCardinal(@ACode[StackAllocPatchPos])^ := $D1000000 or 31 or (31 shl 5) or (Cardinal(AState.FunctionContext.StackFrameSize) shl 10); // sub sp, sp, #StackSize

  Emit32(ACode, $91000000 or 31 or (31 shl 5) or (Cardinal(AState.FunctionContext.StackFrameSize) shl 10)); // add sp, sp, #StackSize
  Emit32(ACode, $A9417BFD); // ldp x29, x30, [sp, #16]
  Emit32(ACode, $A8C553F3); // ldp x19, x20, [sp], #80
  Emit32(ACode, $D65F03C0); // ret

  AState.FunctionContext := Ctx.Parent;
  Ctx.Free;
end;

constructor TTopazARM64Emitter.Create(AVM: TTopazVirtualMachineBase);
begin
  inherited Create(AVM);

  //...
end;

function TTopazARM64Emitter.Emit(AStatement: TTopazFuncDeclStatement;
  AEmitter: TTopazXEmitter; AModuleID: SizeInt): TTopazJITCode;
var
  State: TTopazARM64EmitterState;
begin
  Result := nil;

  State := TTopazARM64EmitterState.Create(Self, AEmitter, AModuleID);
  try
    EmitFunction(AStatement, Result, State, False);
  finally
    State.Free;
  end;
end;

