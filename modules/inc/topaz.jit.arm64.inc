type

  TTopazARM64Emitter = class;
  TTopazARM64IREmitter = class;
  TTopazNativeEmitter = TTopazARM64IREmitter;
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

    procedure OptimizeCode(var ACode: TTopazJITCode);
  public
    constructor Create(AVM: TTopazVirtualMachineBase); override;

    function Emit(AStatement: TTopazFuncDeclStatement; AEmitter: TTopazXEmitter;
      AModuleID: SizeInt): TTopazJITCode; overload; //override;
  end;

  TTopazARM64IREmitter = class(TTopazNativeBaseEmitter)
  private
    procedure Emit32(AValue: UInt32);
    procedure LoadImmediate(ARegister: UInt32; AValue: UInt64);
    function SlotOffset(const AData: TTopazIRData): UInt32;
    procedure LoadInteger(const AData: TTopazIRData; ARegister: UInt32);
    procedure StoreInteger(const AData: TTopazIRData; ARegister: UInt32);
    procedure LoadFloat(const AData: TTopazIRData; ARegister: UInt32);
    procedure StoreFloat(const AData: TTopazIRData);
    procedure EmitCSet(ACondition, ADestination: UInt32);
    procedure EmitCallHelper(const AInstruction: TTopazIRInstruction;
      AAddress: Pointer; AFloatArgs: Boolean);
  public
    function Emit(AContext: TTopazIRFunctionContext): Boolean; override;
    function FrameOffset(const AData: TTopazIRData): SizeInt;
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
    EmitExpressionToRegister(Unary.Operand, AReg, ACode, AState);

    case Unary.Operation.Kind of
      stkMinus:
        case GetExpressionKind(Unary.Operand, AState) of
          okSingle:
            Emit32(ACode, $1E214000 or (AReg shl 5) or AReg); // fneg sReg, sReg
          okDouble:
            Emit32(ACode, $1E614000 or (AReg shl 5) or AReg); // fneg dReg, dReg
          okByte..okInt64, okCurrency:
            Emit32(ACode, $CB0003E0 or (AReg shl 16) or AReg); // neg xReg, xReg
          else raise ETopazSyntaxError.Create(Unary.Operand.StartPos, Unary.Operand.EndPos, secIllegalExpression, []);
        end;
      stkNot:
        ;
    end;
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
      //EmitMov64(ACode, 16, Int64(@JIT_StringAssignUnified));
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
            //EmitMov64(ACode, 16, Int64(@JIT_DoublePow));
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
            //EmitMov64(ACode, 16, Int64(@JIT_SinglePow));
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
            //EmitMov64(ACode, 16, Int64(@JIT_CurrencyMul));
            Emit32(ACode, $D63F0200); // blr x16
            EmitMovX(ACode, 9, 0);
          end;
          stkDivEqual: begin
            EmitMovX(ACode, 0, 9);
            EmitMovX(ACode, 1, 10);
            //EmitMov64(ACode, 16, Int64(@JIT_CurrencyDiv));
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

            //EmitMov64(ACode, 16, Int64(@JIT_DoublePow));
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
          //EmitMov64(ACode, 16, Int64(@JIT_Int64Pow));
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

procedure TTopazARM64Emitter.OptimizeCode(var ACode: TTopazJITCode);
type
  TAdvancedOpcodeKind = (
    opUnknown, opMov, opStur, opLdur, opRet, opBranchCall, opCmpSub,
    opNop, opAddSubImm, opMulDiv, opBitShift, opLogicImm, opFmov,
    opFaddSub, opLogicReg, opCsel, opCbzw, opRev
  );

  TARM64Instruction = record
    Raw: Cardinal;
    Kind: TAdvancedOpcodeKind;
    Rd: ShortInt;
    Rn: ShortInt;
    Rm: ShortInt;
    Imm: Integer;
    Cond: Byte;
    IsDead: Boolean;
  end;

var
  TotalBytes, InstCount: Integer;
  Instructions: array of TARM64Instruction = nil;
  I, WriteIdx: Integer;
  CurrentRegState: array[0..31] of ShortInt;

  procedure DecodeInstructions;
  var
    K: Integer;
    RawInst: Cardinal;
  begin
    for K := 0 to InstCount - 1 do begin
      RawInst := PCardinal(@ACode[K * 4])^;
      Instructions[K].Raw := RawInst;
      Instructions[K].Kind := opUnknown;
      Instructions[K].Rd := -1;
      Instructions[K].Rn := -1;
      Instructions[K].Rm := -1;
      Instructions[K].Imm := 0;
      Instructions[K].Cond := 0;
      Instructions[K].IsDead := False;

      if RawInst = $D503201F then
        Instructions[K].Kind := opNop
      else if (RawInst and $FF20FFFF) = $AA0003E0 then begin // mov Xd, Xm
        Instructions[K].Kind := opMov;
        Instructions[K].Rd := RawInst and $1F;
        Instructions[K].Rm := (RawInst shr 16) and $1F;
      end else if (RawInst and $FFC003E0) = $F80003A0 then begin // stur Xr, [Xn, #imm]
        Instructions[K].Kind := opStur;
        Instructions[K].Rm := RawInst and $1F;
        Instructions[K].Rn := (RawInst shr 5) and $1F;
        Instructions[K].Imm := SmallInt((RawInst shr 12) and $1FFF);
        if (Instructions[K].Imm and $100) <> 0 then
          Instructions[K].Imm := Instructions[K].Imm or not $1FF;
      end else if (RawInst and $FFC003E0) = $F84003A0 then begin // ldur Xr, [Xn, #imm]
        Instructions[K].Kind := opLdur;
        Instructions[K].Rd := RawInst and $1F;
        Instructions[K].Rn := (RawInst shr 5) and $1F;
        Instructions[K].Imm := SmallInt((RawInst shr 12) and $1FFF);
        if (Instructions[K].Imm and $100) <> 0 then
          Instructions[K].Imm := Instructions[K].Imm or not $1FF;
      end else if (RawInst and $FF200000) = $EB000000 then begin
        Instructions[K].Kind := opCmpSub;
        Instructions[K].Rd := RawInst and $1F;
        Instructions[K].Rn := (RawInst shr 5) and $1F;
        Instructions[K].Rm := (RawInst shr 16) and $1F;
      end else if ((RawInst and $FFC00000) = $91000000) or ((RawInst and $FFC00000) = $D1000000) then begin
        Instructions[K].Kind := opAddSubImm;
        Instructions[K].Rd := RawInst and $1F;
        Instructions[K].Rn := (RawInst shr 5) and $1F;
        Instructions[K].Imm := (RawInst shr 10) and $FFF;
        if (RawInst and $00400000) <> 0 then
          Instructions[K].Imm := -Instructions[K].Imm;
      end else if (RawInst and $FFC00000) = $92000000 then begin
        Instructions[K].Kind := opLogicImm;
        Instructions[K].Rd := RawInst and $1F;
        Instructions[K].Rn := (RawInst shr 5) and $1F;
        Instructions[K].Imm := (RawInst shr 10) and $3F;
      end else if (RawInst and $FFE00000) = $8A000000 then begin
        Instructions[K].Kind := opLogicReg;
        Instructions[K].Rd := RawInst and $1F;
        Instructions[K].Rn := (RawInst shr 5) and $1F;
        Instructions[K].Rm := (RawInst shr 16) and $1F;
      end else if (RawInst and $FFE0FC00) = $9AC00C00 then begin
        Instructions[K].Kind := opMulDiv;
        Instructions[K].Rd := RawInst and $1F;
        Instructions[K].Rn := (RawInst shr 5) and $1F;
        Instructions[K].Rm := (RawInst shr 16) and $1F;
      end else if (RawInst and $FFEF4000) = $1E204000 then begin
        Instructions[K].Kind := opFmov;
        Instructions[K].Rd := RawInst and $1F;
        Instructions[K].Rm := (RawInst shr 5) and $1F;
      end else if (RawInst and $FF20FC00) = $1E200800 then begin
        Instructions[K].Kind := opFaddSub;
        Instructions[K].Rd := RawInst and $1F;
        Instructions[K].Rn := (RawInst shr 5) and $1F;
        Instructions[K].Rm := (RawInst shr 16) and $1F;
      end else if (RawInst and $FF200000) = $1A800000 then begin
        Instructions[K].Kind := opCsel;
        Instructions[K].Rd := RawInst and $1F;
        Instructions[K].Rn := (RawInst shr 5) and $1F;
        Instructions[K].Rm := (RawInst shr 16) and $1F;
        Instructions[K].Cond := (RawInst shr 12) and $F;
      end else if (RawInst and $7E000000) = $34000000 then begin
        Instructions[K].Kind := opCbzw;
        Instructions[K].Rd := RawInst and $1F;
        Instructions[K].Imm := SmallInt((RawInst shr 5) and $1FFFF);
        if (Instructions[K].Imm and $10000) <> 0 then
          Instructions[K].Imm := Instructions[K].Imm or not $1FFFF;
      end else if (RawInst and $FFFFFC00) = $DAC00C00 then begin
        Instructions[K].Kind := opRev;
        Instructions[K].Rd := RawInst and $1F;
        Instructions[K].Rn := (RawInst shr 5) and $1F;
      end else if RawInst = $D65F03C0 then
        Instructions[K].Kind := opRet
      else if ((RawInst and $FC000000) = $14000000) or ((RawInst and $FC000000) = $94000000) then
        Instructions[K].Kind := opBranchCall;
    end;
  end;

  procedure OptimizeAlgebraicAndLogic;
  var
    I, J: SizeInt;
  begin
    for I := 0 to InstCount - 1 do begin
      if Instructions[I].IsDead then
        continue;

      with Instructions[I] do begin
        // mul/lsl -> shift/add
        if (Kind = opMulDiv) and (Rm = 10) and ((Raw and $00008000) = 0) then begin
          Raw := $D3400000 or (Cardinal(Rn) shl 5) or Cardinal(Rd) or (61 shl 16) or (28 shl 10);
          Kind := opBitShift;
        end else if (Kind = opBitShift) and (((Raw shr 16) and $3F) = 63) then begin
          Kind := opLogicReg;
          Raw := $8B000000 or (Cardinal(Rn) shl 16) or (Cardinal(Rn) shl 5) or Cardinal(Rd);
        end;

        // x + 0, x - 0
        if (Kind = opAddSubImm) and (Imm = 0) then begin
          if Rd = Rn then
            IsDead := True
          else begin
            Raw := $AA0003E0 or (Cardinal(Rn) shl 16) or Cardinal(Rd);
            Kind := opMov;
            Rm := Rn;
          end;
        end;

        // fmov 0.0 -> fzr
        if (Kind = opFmov) and (Raw = $1E204000) then
          Raw := $1E2703E0 or Cardinal(Rd)
        else if (Kind = opFaddSub) and ((Raw and $00200000) = 0) and (Rm = 31) then begin
          Kind := opFmov;
          Raw := $1E204000 or (Cardinal(Rn) shl 5) or Cardinal(Rd);
        end;

        // add/sub folding
        if (I < InstCount - 1) and (Kind = opAddSubImm) and (Instructions[I+1].Kind = opAddSubImm) and (Rd = Instructions[I+1].Rn) and (Rd = Instructions[I+1].Rd) then begin
          if Abs(Imm + Instructions[I+1].Imm) <= $FFF then begin
            Instructions[I+1].Imm := Imm + Instructions[I+1].Imm;
            if Instructions[I+1].Imm >= 0 then
              Instructions[I+1].Raw := $91000000 or (Cardinal(Instructions[I+1].Rn) shl 5) or Cardinal(Instructions[I+1].Rd) or (Cardinal(Instructions[I+1].Imm) shl 10)
            else
              Instructions[I+1].Raw := $D1000000 or (Cardinal(Instructions[I+1].Rn) shl 5) or Cardinal(Instructions[I+1].Rd) or (Cardinal(Abs(Instructions[I+1].Imm)) shl 10);
            IsDead := True;
          end;
        end;

        // orr x,x -> mov; eor x,x -> zero; csel x,x -> mov
        if (Kind = opLogicReg) and (Rn = Rm) then begin
          Kind := opMov;
          if (Raw and $FF200000) = $AA000000 then // orr
            Raw := $AA0003E0 or (Cardinal(Rn) shl 16) or Cardinal(Rd)
          else if (Raw and $FF200000) = $CA000000 then begin // eor
            Rm := 31;
            Raw := $AA1F03E0 or Cardinal(Rd);
          end;
        end else if (Kind = opCsel) and (Rn = Rm) then begin
          Kind := opMov;
          Raw := $AA0003E0 or (Cardinal(Rn) shl 16) or Cardinal(Rd);
        end;

        // xzr flagging and propagation
        if (Kind = opMov) and (Rm = 31) then begin
          for J := I + 1 to InstCount - 1 do begin
            if (Instructions[J].Kind = opMov) and (Instructions[J].Rm = Rd) then begin
              Instructions[J].Rm := 31;
              Instructions[J].Raw := (Instructions[J].Raw and $FFE0FFFF) or ($1F shl 16);
            end;
            if (Instructions[J].Rd = Rd) or (Instructions[J].Kind = opBranchCall) then
              break;
          end;
        end else if (Kind = opLogicImm) and (I < InstCount - 1) and (Instructions[I+1].Kind = opCmpSub)
        and (Instructions[I+1].Rd = 31) and (Instructions[I+1].Rn = Rd) and (Instructions[I+1].Rm = 31) then begin
          Raw := Raw or $72000000;
          Instructions[I+1].IsDead := True;
        end; // and + cmp -> ands
      end;
    end;
  end;

  procedure OptimizeJumps;
  var
    I, J: SizeInt;
    Txt, Fin, Off, BOff: Integer;
  begin
    for I := 0 to InstCount - 1 do begin
      if Instructions[I].IsDead then
        continue;

      with Instructions[I] do begin
        if Kind = opNop then begin
          IsDead := True;
          continue;
        end;

        // unreachable code
        if Kind = opRet then begin
          if (I < InstCount - 1) and (Instructions[I+1].Kind = opRet) then
            Instructions[I+1].IsDead := True;

          for J := I + 1 to InstCount - 1 do begin
            if (Instructions[J].Kind = opRet) or ((Instructions[J].Raw and $FC000000) = $14000000) then
              break;
            Instructions[J].IsDead := True;
          end;
        end;

        // tail-call: blr + ret -> br
        if (Kind = opBranchCall) and (Raw = $D63F0200) and (I < InstCount - 1) and (Instructions[I+1].Kind = opRet) then begin
          Raw := $D61F0200;
          Instructions[I+1].IsDead := True;
        end;

        // jumps (ret, to the new line, jump chaining)
        if (Raw and $FC000000) = $14000000 then
        begin
          Off := Raw and $03FFFFFF; if (Off and $02000000) <> 0 then Off := Off or not $03FFFFFF;
          if Off = 1 then begin
            IsDead := True;
            continue;
          end;

          Txt := I + Off;
          if (Txt >= 0) and (Txt < InstCount) then begin
            if Instructions[Txt].Kind = opRet then begin
              Raw := $D65F03C0;
              Kind := opRet;
            end else if (Instructions[Txt].Raw and $FC000000) = $14000000 then begin // chaining
              BOff := Instructions[Txt].Raw and $03FFFFFF;

              if (BOff and $02000000) <> 0 then
                BOff := BOff or not $03FFFFFF;

              Fin := Txt + BOff;

              if (Fin >= 0) and (Fin < InstCount) then
                Raw := $14000000 or (Cardinal(Fin - I) and $03FFFFFF);
            end;
          end;
        end;

        // b.cond, cbz
        if (Raw and $FF000000) = $54000000 then begin // b.cond vectoring
          Off := SmallInt((Raw shr 5) and $1FFFF);

          if (Off and $10000) <> 0 then
            Off := Off or not $1FFFF;

          Txt := I + Off;

          if (Txt >= 0) and (Txt < InstCount) and ((Instructions[Txt].Raw and $FC000000) = $14000000) then begin
            BOff := Instructions[Txt].Raw and $03FFFFFF;

            if (BOff and $02000000) <> 0 then
              BOff := BOff or not $03FFFFFF;

            Fin := Txt + BOff;

            if (Fin >= 0) and (Fin < InstCount) then
              Raw := (Raw and $FF00001F) or ((Cardinal(Fin - I) and $1FFFF) shl 5);
          end;
        end else if Kind = opCbzw then begin
          if (Rd = 31) and ((Raw and $80000000) = 0) then // cbz xzr
            Raw := $14000000 or ((Cardinal(Imm) shr 5) and $03FFFFFF)
          else if (I > 0) and (Instructions[I-1].Kind = opAddSubImm) and (Instructions[I-1].Rd = Rd) and (Instructions[I-1].Imm > 0) and ((Raw and $80000000) = 0) then
            IsDead := True;
        end;
      end;
    end;
  end;

  procedure OptimizeMemoryAndRegisters;
  var
    I, J: SizeInt;
    IsReadLater: Boolean;
  begin
    for I := InstCount - 1 downto 0 do
    begin
      if Instructions[I].IsDead then
        continue;
      with Instructions[I] do begin
        // load-load / store-store
        if (Kind = opLdur) and (Rn = 29) then begin
          for J := I + 1 to InstCount - 1 do begin
            if (Instructions[J].Rd = Rd) or (Instructions[J].Rd = Rn) or (Instructions[J].Kind = opBranchCall) then
              break;
            if (Instructions[J].Kind = opLdur) and (Instructions[J].Imm = Imm) and (Instructions[J].Rd = Rd) and (Instructions[J].Rn = Rn) then
              Instructions[J].IsDead := True;
          end;
        end else if (Kind = opStur) and (Rn = 29) then begin
          for J := I + 1 to InstCount - 1 do begin
            if (Instructions[J].Kind = opLdur) and (Instructions[J].Imm = Imm) and (Instructions[J].Rn = Rn) then
              break;
            if (Instructions[J].Kind = opStur) and (Instructions[J].Imm = Imm) and (Instructions[J].Rn = Rn) then begin
              IsDead := True;
              break;
            end;
            if (Instructions[J].Kind = opRet) or (Instructions[J].Kind = opBranchCall) then
              break;
          end;
        end;

        // remove duplicates (rev+rev, cmp+cmp, acc)
        if (Kind = opRev) then begin
          for J := I + 1 to InstCount - 1 do begin
            if (Instructions[J].Kind = opRev) and (Instructions[J].Rd = Rd) and (Instructions[J].Rn = Rd) then begin
              IsDead := True;
              Instructions[J].IsDead := True;
              break;
            end;
            if (Instructions[J].Rd = Rd) or (Instructions[J].Kind = opBranchCall) then
              break;
          end;
        end else if (Kind = opCmpSub) then begin
          for J := I + 1 to InstCount - 1 do begin
            if (Instructions[J].Kind = opCmpSub) and (Instructions[J].Rd = 31) and (Instructions[J].Rn = Rn) and (Instructions[J].Rm = Rm) then begin
              Instructions[J].IsDead := True;
              break;
            end;
            if (Instructions[J].Rd = Rn) or (Instructions[J].Rd = Rm) or (Instructions[J].Kind = opBranchCall) then
              break;
          end;
        end;

        // dead store elimination
        if Kind = opMov then begin
          if (Rm >= 0) and (Rm <= 31) and (CurrentRegState[Rm] <> -1) then
            Rm := CurrentRegState[Rm];
          if Rm = Rd then begin
            IsDead := True;
            continue;
          end;
          if (Rd >= 0) and (Rd <= 31) then
            CurrentRegState[Rd] := Rm;

          Raw := $AA0003E0 or (Cardinal(Rm) shl 16) or Cardinal(Rd);

          if Rd <> 0 then begin
            IsReadLater := False;
            for J := I + 1 to InstCount - 1 do begin
              if Instructions[J].IsDead then
                continue;
              if (Instructions[J].Rm = Rd) or (Instructions[J].Rn = Rd) then begin
                IsReadLater := True;
                break;
              end;
              if (Instructions[J].Rd = Rd) or (Instructions[J].Kind = opRet) then
                break;
            end;
            if not IsReadLater then
              IsDead := True;
          end;
        end;
      end;
    end;
  end;

begin
  TotalBytes := Length(ACode);

  if TotalBytes < 8 then
    exit;

  InstCount := TotalBytes div 4;
  SetLength(Instructions, InstCount);

  for I := 0 to 31 do
    CurrentRegState[I] := -1;

  DecodeInstructions;

  OptimizeAlgebraicAndLogic;
  OptimizeJumps;
  OptimizeMemoryAndRegisters;

  WriteIdx := 0;
  for I := 0 to InstCount - 1 do
    if not Instructions[I].IsDead then begin
      PCardinal(@ACode[WriteIdx * 4])^ := Instructions[I].Raw;
      Inc(WriteIdx);
    end;

  SetLength(ACode, WriteIdx * 4);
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
    //OptimizeCode(Result);
  finally
    State.Free;
  end;
end;

procedure TTopazARM64IREmitter.Emit32(AValue: UInt32);
var
  Position: SizeInt;
begin
  Position := Length(FOutput);
  SetLength(FOutput, Position + 4);
  FOutput[Position] := Byte(AValue);
  FOutput[Position + 1] := Byte(AValue shr 8);
  FOutput[Position + 2] := Byte(AValue shr 16);
  FOutput[Position + 3] := Byte(AValue shr 24);
end;

procedure TTopazARM64IREmitter.LoadImmediate(ARegister: UInt32; AValue: UInt64);
var
  I: UInt32;
begin
  Emit32($D2800000 or (UInt32(AValue and $FFFF) shl 5) or ARegister);
  for I := 1 to 3 do
    Emit32($F2800000 or (I shl 21) or
      (UInt32((AValue shr (I * 16)) and $FFFF) shl 5) or ARegister);
end;

function TTopazARM64IREmitter.FrameOffset(const AData: TTopazIRData): SizeInt;
begin
  Result := SizeInt(SlotOffset(AData)) * 8;
end;

function TTopazARM64IREmitter.SlotOffset(const AData: TTopazIRData): UInt32;
var
  Slot: UInt64;
begin
  case AData.Loc of
    dlRegister:
      if AData.Typ in IR_DATATYPE_FLOATS then
        Slot := INTEGER_REGISTERS + AData.Imm
      else
        Slot := AData.Imm;
    dlStack:
      Slot := INTEGER_REGISTERS + FLOAT_REGISTERS + AData.Imm;
    else raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
      TTopazSourcePosition.Empty, secCustom, ['Invalid ARM64 native slot.']);
  end;
  if Slot > 4095 then
    raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
      TTopazSourcePosition.Empty, secCustom, ['ARM64 native slot is out of range.']);
  Result := UInt32(Slot);
end;

procedure TTopazARM64IREmitter.LoadInteger(const AData: TTopazIRData;
  ARegister: UInt32);
begin
  if AData.Ref or not (AData.Typ in [dtInt32, dtInt64, dtBoolean]) then
    raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
      TTopazSourcePosition.Empty, secCustom, ['Unsupported ARM64 native value.']);
  if AData.Loc = dlImmediate then
    LoadImmediate(ARegister, AData.Imm)
  else
    Emit32($F94003E0 or (SlotOffset(AData) shl 10) or ARegister);
  if AData.Typ = dtInt32 then
    Emit32($93407C00 or (ARegister shl 5) or ARegister);
  if AData.Typ = dtBoolean then begin
    Emit32($F100001F or (ARegister shl 5));
    Emit32($9A9F07E0 or ARegister);
  end;
end;

procedure TTopazARM64IREmitter.StoreInteger(const AData: TTopazIRData;
  ARegister: UInt32);
begin
  if AData.Ref or not (AData.Typ in [dtInt32, dtInt64, dtBoolean]) then
    raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
      TTopazSourcePosition.Empty, secCustom, ['Unsupported ARM64 native value.']);
  if AData.Typ = dtInt32 then
    Emit32($93407C00 or (ARegister shl 5) or ARegister);
  if AData.Typ = dtBoolean then begin
    Emit32($F100001F or (ARegister shl 5));
    Emit32($9A9F07E0 or ARegister);
  end;
  Emit32($F90003E0 or (SlotOffset(AData) shl 10) or ARegister);
end;

procedure TTopazARM64IREmitter.LoadFloat(const AData: TTopazIRData;
  ARegister: UInt32);
begin
  if AData.Ref then
    raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
      TTopazSourcePosition.Empty, secCustom, ['Unsupported ARM64 native value.']);
  if AData.Typ in [dtInt32, dtInt64] then begin
    LoadInteger(AData, 9);
    Emit32($9E620120 or ARegister);
  end else if AData.Typ in [dtSingle, dtDouble] then begin
    if AData.Loc = dlImmediate then begin
      LoadImmediate(9, AData.Imm);
      Emit32($9E670120 or ARegister);
    end else if AData.Typ = dtSingle then
      Emit32($BD4003E0 or (SlotOffset(AData) shl 11) or ARegister)
    else
      Emit32($FD4003E0 or (SlotOffset(AData) shl 10) or ARegister);
    if AData.Typ = dtSingle then
      Emit32($1E22C000 or (ARegister shl 5) or ARegister);
  end else
    raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
      TTopazSourcePosition.Empty, secCustom, ['Unsupported ARM64 native floating-point value.']);
end;

procedure TTopazARM64IREmitter.StoreFloat(const AData: TTopazIRData);
begin
  if AData.Ref or not (AData.Typ in [dtSingle, dtDouble]) then
    raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
      TTopazSourcePosition.Empty, secCustom, ['Unsupported ARM64 native floating-point value.']);
  if AData.Typ = dtSingle then begin
    Emit32($1E624000);
    Emit32($BD0003E0 or (SlotOffset(AData) shl 11));
  end else
    Emit32($FD0003E0 or (SlotOffset(AData) shl 10));
end;

procedure TTopazARM64IREmitter.EmitCSet(ACondition, ADestination: UInt32);
begin
  Emit32($9A9F07E0 or ((ACondition xor 1) shl 12) or ADestination);
end;

procedure TTopazARM64IREmitter.EmitCallHelper(
  const AInstruction: TTopazIRInstruction; AAddress: Pointer;
  AFloatArgs: Boolean);
begin
  if AFloatArgs then begin
    LoadFloat(AInstruction.Src1, 0);
    LoadFloat(AInstruction.Src2, 1);
  end else begin
    LoadInteger(AInstruction.Src1, 0);
    LoadInteger(AInstruction.Src2, 1);
  end;
  LoadImmediate(16, UInt64(PtrUInt(AAddress)));
  Emit32($D63F0200);
  if AFloatArgs then
    StoreFloat(AInstruction.Dest)
  else
    StoreInteger(AInstruction.Dest, 0);
end;

function TTopazARM64IREmitter.Emit(AContext: TTopazIRFunctionContext): Boolean;
var
  FrameSize, SlotCount, I, IntegerArgument, FloatArgument, StackArgument: SizeInt;
  Param, ResultVariable: TTopazIRVariable;
  Instruction: TTopazIRInstruction;
  Offsets, PatchPositions, PatchTargets: array of SizeInt;
  PatchConditional: array of Boolean;
  PatchCount, Delta: SizeInt;
  Encoding, Condition: UInt32;
  OutSlot, CounterSlot: UInt32;
  ArgFloat: array[0..7] of Boolean;
  ArgCount: SizeInt;
  K: SizeInt;
  ResumeAt, ResumeFrom: array[0..TOPAZ_GENERATOR_MAX_YIELDS] of SizeInt;

  procedure AddPatch(AEncoding: UInt32; ATarget: SizeInt;
    AConditional: Boolean);
  begin
    PatchPositions[PatchCount] := Length(FOutput);
    PatchTargets[PatchCount] := ATarget;
    PatchConditional[PatchCount] := AConditional;
    Inc(PatchCount);
    Emit32(AEncoding);
  end;

  procedure CallAbsolute(AAddress: Pointer);
  begin
    LoadImmediate(16, UInt64(PtrUInt(AAddress)));
    Emit32($D63F0200);
  end;

  procedure AbortOnError;
  begin
    CallAbsolute(@PeekNativeRuntimeError);
    if AContext.AbortTarget > 0 then
      AddPatch($35000000, AContext.AbortTarget, True)
    else
      AddPatch($35000000, AContext.Instructions.Size, True);
  end;

  procedure LoadRaw(const AData: TTopazIRData; ARegister: UInt32);
  begin
    if AData.Loc = dlImmediate then
      LoadImmediate(ARegister, AData.Imm)
    else
      Emit32($F94003E0 or (SlotOffset(AData) shl 10) or ARegister);
  end;

  procedure LoadArguments;
  var
    K: SizeInt;
    IntegerRegister, FloatRegister: UInt32;
  begin
    IntegerRegister := 0;
    FloatRegister := 0;
    for K := 0 to ArgCount - 1 do
      if ArgFloat[K] then begin
        Emit32($FD4003E0 or ((OutSlot + UInt32(K)) shl 10) or FloatRegister);
        Inc(FloatRegister);
      end else begin
        Emit32($F94003E0 or ((OutSlot + UInt32(K)) shl 10) or IntegerRegister);
        Inc(IntegerRegister);
      end;
    ArgCount := 0;
  end;

  procedure StoreCallResult;
  begin
    if Instruction.Dest.Typ in [dtSingle, dtDouble] then
      StoreFloat(Instruction.Dest)
    else
      StoreInteger(Instruction.Dest, 0);
  end;

  procedure InterruptPoll;
  var
    SkipPosition: SizeInt;
    Skip: UInt32;
    Helper: Pointer;
    Interval: UInt32;
  begin
    if AContext.Name = '@LOOP' then begin
      Helper := NativeLoopPollHelper;
      Interval := $100;
    end else begin
      Helper := NativeInterruptHelper;
      Interval := $1000;
    end;
    if not Assigned(Helper) then
      exit;
    Emit32($F94003E9 or (CounterSlot shl 10));
    Emit32($F1000529);
    Emit32($F90003E9 or (CounterSlot shl 10));
    SkipPosition := Length(FOutput);
    Emit32($54000001);
    LoadImmediate(9, Interval);
    Emit32($F90003E9 or (CounterSlot shl 10));
    Emit32($910003E0);
    CallAbsolute(Helper);
    AbortOnError;
    Skip := $54000001 or ((UInt32((Length(FOutput) - SkipPosition) div 4) and $7FFFF) shl 5);
    Move(Skip, FOutput[SkipPosition], SizeOf(Skip));
  end;

  procedure ArrayAccess;
  var
    Helper: Pointer;
  begin
    if Instruction.Code = opArraySize then
      Helper := NativeArraySizeHelper
    else if Instruction.Dest.Typ = dtDouble then
      Helper := NativeArrayDoubleHelper
    else if Instruction.Dest.Typ = dtInt32 then
      Helper := NativeArrayInt32Helper
    else
      Helper := nil;
    if not Assigned(Helper) then
      raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
        TTopazSourcePosition.Empty, secCustom, ['Unsupported native array access.']);
    if Instruction.Code = opArrayRead then
      LoadInteger(Instruction.Src2, 1);
    LoadRaw(Instruction.Src1, 0);
    CallAbsolute(Helper);
    StoreCallResult;
    if Instruction.Code = opArrayRead then
      AbortOnError;
  end;

  procedure EmitComparison;
  begin
    if Instruction.Src1.Typ in [dtSingle, dtDouble] then begin
      LoadFloat(Instruction.Src1, 16);
      LoadFloat(Instruction.Src2, 17);
      Emit32($1E602000 or (17 shl 16) or (16 shl 5)); // fcmp d16, d17
      case Instruction.Code of
        opCmpEqual: EmitCSet(0, 9);
        opCmpNotEqual: EmitCSet(1, 9);
        opCmpLess: EmitCSet(4, 9);
        opCmpLessEqual: begin
          EmitCSet(13, 9);
          EmitCSet(7, 10);
          Emit32($8A0A0129);
        end;
        opCmpGreater: EmitCSet(12, 9);
        opCmpGreaterEqual: EmitCSet(10, 9);
      end;
    end else begin
      LoadInteger(Instruction.Src1, 9);
      LoadInteger(Instruction.Src2, 10);
      Emit32($EB0A013F);
      case Instruction.Code of
        opCmpEqual: EmitCSet(0, 9);
        opCmpNotEqual: EmitCSet(1, 9);
        opCmpLess: EmitCSet(11, 9);
        opCmpLessEqual: EmitCSet(13, 9);
        opCmpGreater: EmitCSet(12, 9);
        opCmpGreaterEqual: EmitCSet(10, 9);
      end;
    end;
    StoreInteger(Instruction.Dest, 9);
  end;

begin
  FOutput := nil;
  Result := False;
  if not (AContext.ReturnType in [dtUnused, dtInt32, dtInt64, dtSingle, dtDouble,
    dtBoolean]) then
    raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
      TTopazSourcePosition.Empty, secCustom, ['Unsupported ARM64 native return type.']);
  SlotCount := INTEGER_REGISTERS + FLOAT_REGISTERS + AContext.StackSize;
  OutSlot := SlotCount;
  CounterSlot := SlotCount + 8;
  ArgCount := 0;
  FrameSize := ((SlotCount + 9) * 8 + 15) and not 15;
  if FrameSize > 4080 then
    raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
      TTopazSourcePosition.Empty, secCustom, ['ARM64 native stack frame is too large.']);

  Emit32($A9BF7BFD);
  Emit32($910003FD);
  Emit32($D10003FF or (UInt32(FrameSize) shl 10));
  for I := 0 to SlotCount - 1 do
    Emit32($F90003FF or (UInt32(I) shl 10));
  IntegerArgument := 0;
  FloatArgument := 0;
  StackArgument := 0;
  for I := 0 to High(AContext.Params) do begin
    Param := AContext.Params[I];
    if Param.Data.Ref or not (Param.Data.Typ in [dtInt32, dtInt64, dtSingle,
      dtDouble, dtBoolean, dtArrayInt32, dtArrayDouble]) then
      raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
        TTopazSourcePosition.Empty, secCustom, ['Unsupported ARM64 native parameter.']);
    if (Param.Data.Typ in [dtSingle, dtDouble]) and (FloatArgument < 8) then begin
      Emit32($FD0003E0 or (SlotOffset(Param.Data) shl 10) or UInt32(FloatArgument));
      Inc(FloatArgument);
    end else if not (Param.Data.Typ in [dtSingle, dtDouble]) and
      (IntegerArgument < 8) then begin
      Emit32($F90003E0 or (SlotOffset(Param.Data) shl 10) or UInt32(IntegerArgument));
      Inc(IntegerArgument);
    end else begin
      if StackArgument >= 4094 then
        raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
          TTopazSourcePosition.Empty, secCustom, ['Too many ARM64 native parameters.']);
      Emit32($F94003A9 or (UInt32(StackArgument + 2) shl 10));
      Emit32($F90003E9 or (SlotOffset(Param.Data) shl 10));
      Inc(StackArgument);
    end;
  end;

  SetLength(Offsets, AContext.Instructions.Size + 1);
  SetLength(PatchPositions, AContext.Instructions.Size * 3);
  SetLength(PatchTargets, AContext.Instructions.Size * 3);
  SetLength(PatchConditional, AContext.Instructions.Size * 3);
  PatchCount := 0;
  for I := 0 to AContext.Instructions.Size - 1 do
    if AContext.Instructions[I].Code = opSelfCall then begin
      CallAbsolute(@TopazNativeStackCheck);
      Emit32($34000080);
      Emit32($910003BF);
      Emit32($A8C17BFD);
      Emit32($D65F03C0);
      Break;
    end;
  if AContext.Name = '@LOOP' then
    LoadImmediate(9, $100)
  else
    LoadImmediate(9, $1000);
  Emit32($F90003E9 or (CounterSlot shl 10));
  if Assigned(NativeYieldHelper) then
    for I := 0 to AContext.Instructions.Size - 1 do
      if AContext.Instructions[I].Code = opSelfCall then begin
        LoadImmediate(9, UInt64(PtrUInt(@TopazLockWaiters)));
        Emit32($B9400129);
        Emit32($340000C9);
        CallAbsolute(NativeYieldHelper);
        Break;
      end;
  for I := 0 to AContext.Instructions.Size - 1 do begin
    Offsets[I] := Length(FOutput);
    Instruction := AContext.Instructions[I];
    case Instruction.Code of
      opBp: Emit32($D4200000);
      opSelfArg: begin
        if (Instruction.Dest.Imm > High(ArgFloat)) then
          raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
            TTopazSourcePosition.Empty, secCustom, ['Too many native call arguments.']);
        ArgFloat[Instruction.Dest.Imm] := Instruction.Src1.Typ in [dtSingle, dtDouble];
        ArgCount := Instruction.Dest.Imm + 1;
        if ArgFloat[Instruction.Dest.Imm] then begin
          LoadFloat(Instruction.Src1, 0);
          Emit32($FD0003E0 or ((OutSlot + UInt32(Instruction.Dest.Imm)) shl 10));
        end else begin
          if Instruction.Src1.Typ in [dtArrayInt32, dtArrayDouble] then
            LoadRaw(Instruction.Src1, 9)
          else
            LoadInteger(Instruction.Src1, 9);
          Emit32($F90003E9 or ((OutSlot + UInt32(Instruction.Dest.Imm)) shl 10));
        end;
      end;
      opSelfCall: begin
        LoadArguments;
        Emit32($94000000 or (UInt32(-(Length(FOutput) div 4)) and $3FFFFFF));
        StoreCallResult;
        AbortOnError;
      end;
      opCallAddress: begin
        LoadArguments;
        CallAbsolute(Pointer(PtrUInt(Instruction.Src1.Imm)));
        StoreCallResult;
        AbortOnError;
      end;
      opArraySize, opArrayRead:
        ArrayAccess;
      opBufferLoad: begin
        LoadRaw(Instruction.Src1, 9);
        Emit32($F9400129 or (UInt32(Instruction.Src2.Imm) shl 10));
        Emit32($F90003E9 or (SlotOffset(Instruction.Dest) shl 10));
      end;
      opYield: begin
        if SlotCount > TOPAZ_GENERATOR_QWORDS - TOPAZ_GENERATOR_SLOTS_AT then
          raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
            TTopazSourcePosition.Empty, secCustom, ['Native generator is too large.']);
        LoadRaw(Instruction.Src1, 9);
        for K := 0 to SizeInt(SlotCount) - 1 do begin
          Emit32($F94003EA or (UInt32(K) shl 10));
          Emit32($F900012A or (UInt32(TOPAZ_GENERATOR_SLOTS_AT + K) shl 10));
        end;
        LoadImmediate(10, Instruction.Src2.Imm);
        Emit32($F900012A);
        AddPatch($14000000, AContext.Instructions.Size, False);
        ResumeAt[Instruction.Src2.Imm] := Length(FOutput);
        LoadRaw(Instruction.Src1, 9);
        for K := 0 to SizeInt(SlotCount) - 1 do begin
          Emit32($F940012A or (UInt32(TOPAZ_GENERATOR_SLOTS_AT + K) shl 10));
          Emit32($F90003EA or (UInt32(K) shl 10));
        end;
      end;
      opResume: begin
        LoadRaw(Instruction.Src1, 9);
        Emit32($F940012A);
        for K := 1 to AContext.YieldCount do begin
          LoadImmediate(11, K);
          Emit32($EB0B015F);
          ResumeFrom[K] := Length(FOutput);
          Emit32($54000000);
        end;
      end;
      opBufferStore: begin
        LoadRaw(Instruction.Src2, 9);
        LoadRaw(Instruction.Src1, 10);
        Emit32($F9000149 or (UInt32(Instruction.Dest.Imm) shl 10));
      end;
      opLoad, opStore, opCnv: begin
        if Instruction.Dest.Typ in [dtSingle, dtDouble] then begin
          LoadFloat(Instruction.Src1, 0);
          StoreFloat(Instruction.Dest);
        end else begin
          LoadInteger(Instruction.Src1, 9);
          StoreInteger(Instruction.Dest, 9);
        end;
      end;
      opNeg: begin
        if Instruction.Dest.Typ in [dtSingle, dtDouble] then begin
          LoadFloat(Instruction.Src1, 0);
          Emit32($1E614000);
          StoreFloat(Instruction.Dest);
        end else begin
          LoadInteger(Instruction.Src1, 9);
          Emit32($CB0903E9);
          StoreInteger(Instruction.Dest, 9);
        end;
      end;
      opAdd, opSub, opMul, opDiv, opMod, opPow: begin
        if Instruction.Dest.Typ in [dtSingle, dtDouble] then begin
          if Instruction.Code = opMod then
            EmitCallHelper(Instruction, @NativeFloatModulo, True)
          else if Instruction.Code = opPow then
            EmitCallHelper(Instruction, @NativeFloatPower, True)
          else begin
            LoadFloat(Instruction.Src1, 0);
            LoadFloat(Instruction.Src2, 1);
            if Instruction.Dest.Typ = dtSingle then begin
              Emit32($1E624000);
              Emit32($1E624021);
            end;
            case Instruction.Code of
              opAdd: Encoding := $1E612800;
              opSub: Encoding := $1E613800;
              opMul: Encoding := $1E610800;
              opDiv: Encoding := $1E611800;
              else Encoding := 0;
            end;
            if Instruction.Dest.Typ = dtSingle then
              Encoding := Encoding and not UInt32($00400000);
            Emit32(Encoding);
            if Instruction.Dest.Typ = dtSingle then
              Emit32($1E22C000);
            StoreFloat(Instruction.Dest);
          end;
        end else begin
          if Instruction.Code in [opDiv, opMod, opPow] then begin
            if Instruction.Code = opDiv then
              EmitCallHelper(Instruction, @NativeIntegerDivide, False)
            else if Instruction.Code = opMod then
              EmitCallHelper(Instruction, @NativeIntegerModulo, False)
            else
              EmitCallHelper(Instruction, @NativeIntegerPower, False);
            AbortOnError;
          end else begin
            LoadInteger(Instruction.Src1, 9);
            LoadInteger(Instruction.Src2, 10);
            case Instruction.Code of
              opAdd: Emit32($8B0A0129);
              opSub: Emit32($CB0A0129);
              opMul: Emit32($9B0A7D29);
            end;
            StoreInteger(Instruction.Dest, 9);
          end;
        end;
      end;
      opAnd, opOr, opXor: begin
        LoadInteger(Instruction.Src1, 9);
        LoadInteger(Instruction.Src2, 10);
        case Instruction.Code of
          opAnd: Emit32($8A0A0129);
          opOr: Emit32($AA0A0129);
          opXor: Emit32($CA0A0129);
        end;
        StoreInteger(Instruction.Dest, 9);
      end;
      opShl, opShr: begin
        if Instruction.Dest.Typ = dtInt32 then begin
          if Instruction.Code = opShl then
            EmitCallHelper(Instruction, @NativeShiftLeft32, False)
          else
            EmitCallHelper(Instruction, @NativeShiftRight32, False);
        end else if Instruction.Code = opShl then
          EmitCallHelper(Instruction, @NativeShiftLeft64, False)
        else
          EmitCallHelper(Instruction, @NativeShiftRight64, False);
      end;
      opNot: begin
        LoadInteger(Instruction.Src1, 9);
        if Instruction.Dest.Typ = dtBoolean then begin
          Emit32($F100013F);
          EmitCSet(0, 9);
        end else
          Emit32($AA2903E9);
        StoreInteger(Instruction.Dest, 9);
      end;
      opCmpEqual, opCmpNotEqual, opCmpLess, opCmpLessEqual,
      opCmpGreater, opCmpGreaterEqual:
        EmitComparison;
      opJump, opJumpEqual, opJumpNotEqual, opJumpGreater, opJumpGreaterEqual,
      opJumpLess, opJumpLessEqual: begin
        if SizeInt(Instruction.Dest.Imm) <= I then
          InterruptPoll;
        Condition := 0;
        if Instruction.Code <> opJump then begin
          LoadInteger(Instruction.Src1, 9);
          LoadInteger(Instruction.Src2, 10);
          Emit32($EB0A013F);
          case Instruction.Code of
            opJumpEqual: Condition := 0;
            opJumpNotEqual: Condition := 1;
            opJumpGreater: Condition := 12;
            opJumpGreaterEqual: Condition := 10;
            opJumpLess: Condition := 11;
            opJumpLessEqual: Condition := 13;
          end;
        end;
        PatchPositions[PatchCount] := Length(FOutput);
        PatchTargets[PatchCount] := Instruction.Dest.Imm;
        PatchConditional[PatchCount] := Instruction.Code <> opJump;
        Inc(PatchCount);
        if Instruction.Code = opJump then
          Emit32($14000000)
        else
          Emit32($54000000 or Condition);
      end;
      else raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
        TTopazSourcePosition.Empty, secCustom, ['Unsupported ARM64 native operation.']);
    end;
  end;
  Offsets[AContext.Instructions.Size] := Length(FOutput);
  for K := 1 to AContext.YieldCount do begin
    Encoding := $54000000 or
      ((UInt32((ResumeAt[K] - ResumeFrom[K]) div 4) and $7FFFF) shl 5);
    Move(Encoding, FOutput[ResumeFrom[K]], SizeOf(Encoding));
  end;
  for I := 0 to PatchCount - 1 do begin
    if (PatchTargets[I] < 0) or (PatchTargets[I] > AContext.Instructions.Size) then
      raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
        TTopazSourcePosition.Empty, secCustom, ['Invalid ARM64 native branch target.']);
    Delta := (Offsets[PatchTargets[I]] - PatchPositions[I]) div 4;
    Move(FOutput[PatchPositions[I]], Encoding, SizeOf(Encoding));
    if PatchConditional[I] then begin
      if (Delta < -262144) or (Delta > 262143) then
        raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
          TTopazSourcePosition.Empty, secCustom, ['ARM64 native branch is out of range.']);
      Encoding := Encoding or ((UInt32(Delta) and $7FFFF) shl 5);
    end else begin
      if (Delta < -33554432) or (Delta > 33554431) then
        raise ETopazSyntaxError.Create(TTopazSourcePosition.Empty,
          TTopazSourcePosition.Empty, secCustom, ['ARM64 native branch is out of range.']);
      Encoding := Encoding or (UInt32(Delta) and $3FFFFFF);
    end;
    Move(Encoding, FOutput[PatchPositions[I]], SizeOf(Encoding));
  end;

  if AContext.HasVar('RESULT', ResultVariable) then begin
    if ResultVariable.Data.Typ in [dtSingle, dtDouble] then begin
      LoadFloat(ResultVariable.Data, 0);
      if ResultVariable.Data.Typ = dtSingle then
        Emit32($1E624000);
    end else
      LoadInteger(ResultVariable.Data, 0);
  end;
  Emit32($910003FF or (UInt32(FrameSize) shl 10));
  Emit32($A8C17BFD);
  Emit32($D65F03C0);
  Result := True;
end;
