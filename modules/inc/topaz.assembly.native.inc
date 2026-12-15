type
  TTopazAsmOperandKind = (okHost, okSlot, okConstant);

  { TTopazAsmOperand }

  TTopazAsmOperand = record
    Kind: TTopazAsmOperandKind;
    Host, Slot: Integer;
    Value: Int64;
  end;

  { TTopazAsmPatch }

  TTopazAsmPatch = record
    Position, Target: SizeInt;
  end;

  { TTopazAsmPoll }

  TTopazAsmPoll = record
    Position, Resume: SizeInt;
  end;

  { TTopazAsmNative }

  TTopazAsmNative = class
  protected
  const
    SLOT_FLOATS = 32;
    SLOT_LEFT = 64;
    SLOT_RIGHT = 65;
    SLOT_COUNTER = 66;
    SLOT_SCRATCH = 67;
    STACK_DEPTH = 32;
    POLL_PERIOD = $1000;
  protected
    FOwner: TTopazAssembly;
    FCode: TTopazAsmBytes;
    FSize: SizeInt;
    FIntPool, FFloatPool: array of Byte;
    FIntHost: array[0..RegisterCount - 1] of Integer;
    FFloatHost: array[0..RegisterCount - 1] of Integer;
    FCounter: Integer;
    FLabels: array of SizeInt;
    FBackward: array of Boolean;
    FPatches: array of TTopazAsmPatch;
    FPolls: array of TTopazAsmPoll;
    FFlagType: TTopazAsmType;
    FFlagsValid: Boolean;
    FVectorHost: array[0..RegisterCount - 1] of Integer;
    FVectorType: array[0..RegisterCount - 1] of TTopazAsmType;
    FElements: array of TTopazAsmType;
    FHasArrays, FHasVectors, FWrites: Boolean;
    FFails, FBails: array of SizeInt;
    FFallbackSlot: SizeInt;

    procedure Byte_(AValue: Byte);
    procedure Bytes(const AValues: array of Byte);
    procedure Int32_(AValue: Int64);
    procedure Int64_(AValue: Int64);

    function Host(ARegister: Integer): TTopazAsmOperand;
    function Slot(ASlot: Integer): TTopazAsmOperand;
    function Constant(AValue: Int64): TTopazAsmOperand;
    function IntReg(ANumber: Integer): TTopazAsmOperand;
    function FloatReg(ANumber: Integer): TTopazAsmOperand;
    function Literal(APool: Integer; AType: TTopazAsmType; out AValue: Int64): Boolean;
    function Second(const AInstruction: TTopazAsmInstruction): TTopazAsmOperand;
    procedure JumpTo(APosition, ATarget: SizeInt);

    function ElementOf(const AParam: TTopazAsmParam): TTopazAsmType;
    function ParseOffset(const AText: UnicodeString; out AValue: Int64): Boolean;
    function ArrayParam(APool: Integer): Integer;
    function VectorSupported(const AInstruction: TTopazAsmInstruction): Boolean;
    function ExtraSupported(const AInstruction: TTopazAsmInstruction): Boolean;
    function Sse41: Boolean; virtual;
    function Supported: Boolean;
    procedure Allocate;
    procedure AddFail(APosition: SizeInt);
    procedure AddBail(APosition: SizeInt);

    procedure Prologue; virtual; abstract;
    procedure Epilogue; virtual; abstract;
    procedure PollCheck; virtual; abstract;
    procedure Polls; virtual; abstract;
    procedure Emit(AIndex: SizeInt); virtual; abstract;
    procedure Patch(APosition, ADestination: SizeInt); virtual; abstract;
    procedure Fails; virtual; abstract;
    procedure Bails; virtual; abstract;
  public
    constructor Create(AOwner: TTopazAssembly); virtual;
    function Run: TTopazAsmBytes;
  end;

constructor TTopazAsmNative.Create(AOwner: TTopazAssembly);
begin
  inherited Create;
  FOwner := AOwner;
end;

procedure TTopazAsmNative.Byte_(AValue: Byte);
begin
  if FSize = Length(FCode) then
    SetLength(FCode, FSize * 2 + 256);
  FCode[FSize] := AValue;
  Inc(FSize);
end;

procedure TTopazAsmNative.Bytes(const AValues: array of Byte);
var
  I: Integer;
begin
  for I := 0 to High(AValues) do
    Byte_(AValues[I]);
end;

procedure TTopazAsmNative.Int32_(AValue: Int64);
var
  I: Integer;
begin
  for I := 0 to 3 do
    Byte_(Byte(AValue shr (8 * I)));
end;

procedure TTopazAsmNative.Int64_(AValue: Int64);
var
  I: Integer;
begin
  for I := 0 to 7 do
    Byte_(Byte(AValue shr (8 * I)));
end;

function TTopazAsmNative.Host(ARegister: Integer): TTopazAsmOperand;
begin
  Result := Default(TTopazAsmOperand);
  Result.Kind := okHost;
  Result.Host := ARegister;
end;

function TTopazAsmNative.Slot(ASlot: Integer): TTopazAsmOperand;
begin
  Result := Default(TTopazAsmOperand);
  Result.Kind := okSlot;
  Result.Slot := ASlot;
end;

function TTopazAsmNative.Constant(AValue: Int64): TTopazAsmOperand;
begin
  Result := Default(TTopazAsmOperand);
  Result.Kind := okConstant;
  Result.Value := AValue;
end;

function TTopazAsmNative.IntReg(ANumber: Integer): TTopazAsmOperand;
begin
  if ANumber = ZeroRegister then
    Result := Constant(0)
  else if FIntHost[ANumber] >= 0 then
    Result := Host(FIntHost[ANumber])
  else
    Result := Slot(ANumber);
end;

function TTopazAsmNative.FloatReg(ANumber: Integer): TTopazAsmOperand;
begin
  if FFloatHost[ANumber] >= 0 then
    Result := Host(FFloatHost[ANumber])
  else
    Result := Slot(SLOT_FLOATS + ANumber);
end;

function TTopazAsmNative.Literal(APool: Integer; AType: TTopazAsmType; out AValue: Int64): Boolean;
var
  Text: String;
  Negative: Boolean;
  Number: Double;
  Settings: TFormatSettings;
begin
  Result := False;
  AValue := 0;
  Text := String(FOwner.FPool[APool].Text);
  Negative := Copy(Text, 1, 5) = '(0 - ';
  if Negative then
    Text := Copy(Text, 6, Length(Text) - 6);
  if AType = atD then begin
    Settings := DefaultFormatSettings;
    Settings.DecimalSeparator := '.';
    if not TryStrToFloat(Text, Number, Settings) then
      exit;
    if Negative then
      Number := 0 - Number;
    AValue := PInt64(@Number)^;
    exit(True);
  end;
  if not TryStrToInt64(Text, AValue) then
    exit;
  if Negative then
    AValue := -AValue;
  Result := (AType = atX) or ((AValue >= Low(Int32)) and (AValue <= High(Int32)));
end;

function TTopazAsmNative.Second(const AInstruction: TTopazAsmInstruction): TTopazAsmOperand;
var
  Value: Int64;
begin
  if AInstruction.Immediate then begin
    Literal(AInstruction.Rb, AInstruction.Typ, Value);
    exit(Constant(Value));
  end;
  if AInstruction.Typ = atD then
    Result := FloatReg(AInstruction.Rb)
  else
    Result := IntReg(AInstruction.Rb);
end;

procedure TTopazAsmNative.JumpTo(APosition, ATarget: SizeInt);
var
  Count: SizeInt;
begin
  if APosition < 0 then
    exit;
  Count := Length(FPatches);
  SetLength(FPatches, Count + 1);
  FPatches[Count].Position := APosition;
  FPatches[Count].Target := ATarget;
end;

function TTopazAsmNative.ElementOf(const AParam: TTopazAsmParam): TTopazAsmType;
begin
  case LowerCase(String(AParam.ElementName)) of
    'integer': Result := atW;
    'double': Result := atD;
    else Result := atNone;
  end;
end;

function TTopazAsmNative.ParseOffset(const AText: UnicodeString; out AValue: Int64): Boolean;
var
  Text: String;
  Negative: Boolean;
begin
  Text := String(AText);
  Negative := Copy(Text, 1, 5) = '(0 - ';
  if Negative then
    Text := Copy(Text, 6, Length(Text) - 6);
  Result := TryStrToInt64(Text, AValue) and (AValue >= Low(Int32)) and (AValue <= High(Int32));
  if Result and Negative then
    AValue := -AValue;
end;

function TTopazAsmNative.ArrayParam(APool: Integer): Integer;
var
  I: Integer;
begin
  Result := -1;
  if (FOwner.FPool[APool].Kind <> pkMemory) or (FOwner.FPool[APool].ObjectBase >= 0) then
    exit;
  for I := 0 to High(FElements) do
    if (FElements[I] <> atNone) and SameText(String(FOwner.FContext.Params[I].Name),
       String(FOwner.FPool[APool].Text)) then
      exit(I);
end;

function NewVector(const AInstruction: TTopazAsmInstruction): Boolean;
begin
  Result := (AInstruction.Typ in [atV8H, atV16B, atV4S]) or
    (AInstruction.Op in [aoNeg, aoAbs, aoMvn, aoFsqrt, aoLsl, aoLsr, aoAsr, aoUmin, aoUmax, aoBic,
      aoSqadd, aoSqsub, aoUqadd, aoUqsub, aoCmeq, aoCmgt, aoCmge, aoCmhi, aoCmhs, aoFcmeq,
      aoFcmgt, aoFcmge, aoBsl, aoIns, aoUmov, aoSmov, aoZip1, aoZip2, aoUzp1, aoUzp2, aoTrn1,
      aoTrn2, aoExt, aoSmaxv, aoSminv, aoUmaxv, aoUminv, aoFmaxv, aoFminv, aoScvtf, aoFcvtzs,
      aoSxtl, aoUxtl, aoFrintz, aoFrintm, aoFrintp, aoFrintn]) or
    ((AInstruction.Op = aoDup) and (AInstruction.Ext <> 0));
end;

function TTopazAsmNative.Sse41: Boolean;
begin
  Result := True;
end;

function TTopazAsmNative.ExtraSupported(const AInstruction: TTopazAsmInstruction): Boolean;
var
  Typ: TTopazAsmType;
  Value: Int64;
begin
  Result := False;
  Typ := AInstruction.Typ;
  if AInstruction.Immediate and not (AInstruction.Op in [aoLsl, aoLsr, aoAsr, aoMovi]) then
    exit;
  case AInstruction.Op of
    aoLdr, aoStr: Result := Typ in [atV8H, atV16B, atV4S];
    aoMovi:
      if Typ = atV4S then
        Result := Literal(AInstruction.Rb, atD, Value)
      else
        Result := Literal(AInstruction.Rb, atW, Value);
    aoDup:
      if AInstruction.Ext = 0 then
        Result := (Typ in [atV8H, atV16B]) and (AInstruction.Ra <> ZeroRegister)
      else
        Result := Typ in [atV4I, atV4S];
    aoAdd, aoSub, aoAnd, aoOrr, aoEor: Result := Typ in [atV8H, atV16B];
    aoMul: Result := Typ = atV8H;
    aoSmin, aoSmax: Result := (Typ = atV8H) or ((Typ = atV16B) and Sse41);
    aoUmin, aoUmax: Result := (Typ = atV16B) or ((Typ in [atV8H, atV4I]) and Sse41);
    aoBic, aoBsl, aoMvn, aoNeg, aoZip1, aoZip2: Result := Typ in [atV4I, atV8H, atV16B];
    aoAbs: Result := (Typ in [atV4I, atV8H, atV16B]) and Sse41;
    aoLsl, aoLsr, aoAsr: Result := (Typ in [atV4I, atV8H]) and AInstruction.Immediate;
    aoSqadd, aoSqsub, aoUqadd, aoUqsub: Result := Typ in [atV8H, atV16B];
    aoCmeq, aoCmgt, aoCmge: Result := Typ in [atV4I, atV8H, atV16B];
    aoCmhi, aoCmhs: Result := (Typ = atV16B) or ((Typ in [atV4I, atV8H]) and Sse41);
    aoFadd, aoFsub, aoFmul, aoFdiv, aoFmin, aoFmax, aoFmadd, aoFsqrt: Result := Typ = atV4S;
    aoFrintz, aoFrintm, aoFrintp, aoFrintn: Result := (Typ = atV4S) and Sse41;
    aoFcmeq, aoFcmgt, aoFcmge: Result := Typ = atV4I;
    aoScvtf: Result := Typ = atV4S;
    aoSxtl, aoUxtl: Result := (Typ in [atV4I, atV8H]) or ((Typ = atV2L) and Sse41);
    aoIns: Result := (Typ in [atV4I, atV8H, atV16B]) and (AInstruction.Ra <> ZeroRegister);
    aoUmov, aoSmov: Result := (Typ in [atV4I, atV8H, atV16B]) and (AInstruction.Rd <> ZeroRegister);
  end;
end;

function TTopazAsmNative.VectorSupported(const AInstruction: TTopazAsmInstruction): Boolean;
var
  Value: Int64;
begin
  Result := False;
  if NewVector(AInstruction) then
    exit(ExtraSupported(AInstruction));
  if not (AInstruction.Typ in [atV4I, atV2D, atV2L]) then
    exit;
  case AInstruction.Op of
    aoLdr, aoStr: Result := AInstruction.Typ <> atV2L;
    aoMovi: Result := Literal(AInstruction.Rb, LaneType(AInstruction.Typ), Value);
    aoDup: Result := True;
    aoAddv: Result := (TTopazAsmType(AInstruction.Ext) = atD) or
      (AInstruction.Rd <> ZeroRegister);
    aoAdd, aoSub, aoMul, aoSmin, aoSmax: Result := not AInstruction.Immediate;
    aoAnd, aoOrr, aoEor: Result := (AInstruction.Typ <> atV2D) and not AInstruction.Immediate;
    aoFadd, aoFsub, aoFmul, aoFdiv, aoFmin, aoFmax, aoFmadd:
      Result := (AInstruction.Typ = atV2D) and not AInstruction.Immediate;
  end;
end;

function TTopazAsmNative.Supported: Boolean;
var
  I, K: SizeInt;
  Instr: TTopazAsmInstruction;
  Value: Int64;
  Name: UnicodeString;

  function Claim(ANumber: Integer; AType: TTopazAsmType): Boolean;
  begin
    Result := FVectorType[ANumber] in [atNone, AType];
    FVectorType[ANumber] := AType;
    FHasVectors := True;
  end;

  function Accessed: Boolean;
  var
    Param: Integer;
    Lane: TTopazAsmType;
    Offset: Int64;
    Item: TTopazAsmPoolItem;
  begin
    Result := False;
    Item := FOwner.FPool[Instr.Rb];
    Param := ArrayParam(Instr.Rb);
    if Param < 0 then
      exit;
    Lane := Instr.Typ;
    if IsVector(Lane) then
      Lane := LaneType(Lane);
    if Lane = atS then
      Lane := atD;
    if Lane <> FElements[Param] then
      exit;
    case Item.Index of
      ixRegister: Result := Item.IndexReg.Typ in [atW, atX];
      ixConstant: Result := ParseOffset(Item.IndexValue, Offset);
    end;
    if Instr.Op = aoStr then
      FWrites := True;
  end;

  function Numeric(const AName: UnicodeString): Boolean;
  begin
    case LowerCase(String(AName)) of
      'integer', 'longinteger', 'double': Result := True;
      else Result := False;
    end;
  end;

begin
  Result := False;
  if not FOwner.FContext.IsFunction or FOwner.FContext.IsGenerator or
     (Length(FOwner.FContext.Params) > 4) or not Numeric(FOwner.FContext.ReturnType) then
    exit;
  SetLength(FElements, Length(FOwner.FContext.Params));
  FHasArrays := False;
  FHasVectors := False;
  FWrites := False;
  for K := 0 to High(FOwner.FContext.Params) do begin
    Name := FOwner.FContext.Params[K].TypeName;
    FElements[K] := ElementOf(FOwner.FContext.Params[K]);
    if FElements[K] <> atNone then
      FHasArrays := True
    else if not Numeric(Name) then
      exit;
  end;
  if FHasArrays and ((NativeDenseCountOffset = 0) or (NativeDenseFlagOffset > 4095) or
     (NativeFrozenFlagOffset > 4095)) then
    exit;
  for K := 0 to RegisterCount - 1 do
    FVectorType[K] := atNone;
  for I := 0 to High(FOwner.FCode) do begin
    if not FOwner.FStates[I].Visited then
      continue;
    Instr := FOwner.FCode[I];
    if IsVector(Instr.Typ) then begin
      if not VectorSupported(Instr) then
        exit;
      if (Instr.Op in [aoLdr, aoStr]) and not Accessed then
        exit;
      if NewVector(Instr) then begin
        FHasVectors := True;
        continue;
      end;
      if Instr.Op = aoAddv then begin
        if not Claim(Instr.Ra, Instr.Typ) then
          exit;
        continue;
      end;
      if not Claim(Instr.Rd, Instr.Typ) then
        exit;
      if not (Instr.Op in [aoLdr, aoStr, aoMovi, aoDup]) then begin
        if not Claim(Instr.Ra, Instr.Typ) or not Claim(Instr.Rb, Instr.Typ) or
           ((Instr.Op = aoFmadd) and not Claim(Instr.Ext, Instr.Typ)) then
          exit;
      end;
      continue;
    end;
    if Instr.Op = aoLen then begin
      if not Instr.Immediate or (Instr.Rd = ZeroRegister) or (ArrayParam(Instr.Rb) < 0) or
         (FOwner.FPool[Instr.Rb].Index <> ixNone) then
        exit;
      continue;
    end;
    if Instr.Op in [aoLdr, aoStr] then begin
      if not (Instr.Typ in [atW, atD]) or not Accessed or
         ((Instr.Op = aoLdr) and (Instr.Typ = atW) and (Instr.Rd = ZeroRegister)) then
        exit;
      continue;
    end;
    case Instr.Op of
      aoNop, aoRet, aoB: continue;
      aoBcond: continue;
      aoCbz, aoCbnz:
        if Instr.Typ in [atW, atX] then
          continue
        else
          exit;
      aoMov, aoAdd, aoSub, aoMul, aoSdiv, aoSmin, aoSmax, aoCsel, aoCmp, aoFcmp, aoCvt:
        if not (Instr.Typ in [atW, atX, atD]) then
          exit;
      aoPush, aoPop:
        if not (Instr.Typ in [atW, atX, atD]) or
           (Length(FOwner.FStates[I].Stack) >= STACK_DEPTH) then
          exit;
      aoUdiv, aoSrem, aoUrem, aoNeg, aoAbs, aoAnd, aoOrr, aoEor, aoMvn, aoLsl, aoLsr,
      aoAsr, aoRor, aoUmin, aoUmax, aoClz, aoCtz, aoCnt, aoRev, aoInc, aoDec, aoSgn:
        if not (Instr.Typ in [atW, atX]) and not ((Instr.Op in [aoNeg, aoAbs]) and
           (Instr.Typ = atD)) then
          exit;
      aoFadd, aoFsub, aoFmul, aoFdiv, aoFsqrt, aoFmin, aoFmax, aoFmadd:
        if Instr.Typ <> atD then
          exit;
      else
        exit;
    end;
    if (Instr.Op = aoCvt) and not (TTopazAsmType(Instr.Ext) in [atW, atX, atD]) then
      exit;
    if Instr.Immediate and (Instr.Op in [aoMov, aoAdd, aoSub, aoMul, aoSdiv, aoUdiv, aoSrem,
      aoUrem, aoAnd, aoOrr, aoEor, aoLsl, aoLsr, aoAsr, aoRor, aoSmin, aoSmax, aoUmin,
      aoUmax, aoCmp, aoFcmp]) and not Literal(Instr.Rb, Instr.Typ, Value) then
      exit;
    if not (Instr.Op in [aoCmp, aoFcmp, aoPush]) and (Instr.Typ in [atW, atX]) and
       (Instr.Rd = ZeroRegister) then
      exit;
  end;
  Result := True;
end;

procedure TTopazAsmNative.Allocate;
var
  IntWeight, FloatWeight: array[0..RegisterCount - 1] of Int64;
  Depth: array of Integer;
  I, K, Target, Best, Used, Count: SizeInt;
  Weight: Int64;
  Instr: TTopazAsmInstruction;
  Loops: Boolean;
  VectorWeight: array[0..RegisterCount - 1] of Int64;
  BestVector: Boolean;

  procedure VisitIndex(APool: Integer);
  begin
    if (FOwner.FPool[APool].Index = ixRegister) and
       (FOwner.FPool[APool].IndexReg.Num <> ZeroRegister) then
      Inc(IntWeight[FOwner.FPool[APool].IndexReg.Num], Weight);
  end;

  procedure Visit(AType: TTopazAsmType; ANumber: Integer);
  begin
    if AType = atD then
      Inc(FloatWeight[ANumber], Weight)
    else if ANumber <> ZeroRegister then
      Inc(IntWeight[ANumber], Weight);
  end;

begin
  Count := Length(FOwner.FCode);
  Depth := nil;
  SetLength(Depth, Count);
  SetLength(FBackward, Count + 1);
  Loops := False;
  for I := 0 to Count - 1 do
    if FOwner.FStates[I].Visited and (FOwner.FCode[I].Op in [aoB, aoBcond, aoCbz, aoCbnz]) then begin
      Target := I + FOwner.FCode[I].Value;
      if Target <= I then begin
        FBackward[Target] := True;
        Loops := True;
        for K := Target to I do
          Inc(Depth[K]);
      end;
    end;

  for I := 0 to RegisterCount - 1 do begin
    IntWeight[I] := 0;
    FloatWeight[I] := 0;
    VectorWeight[I] := 0;
    FVectorHost[I] := -1;
    FIntHost[I] := -1;
    FFloatHost[I] := -1;
  end;
  for I := 0 to Count - 1 do begin
    Instr := FOwner.FCode[I];
    K := Depth[I];
    if K > 4 then
      K := 4;
    Weight := Int64(1) shl (3 * K);
    if not FOwner.FStates[I].Visited then
      continue;
    if Instr.Op in [aoLdr, aoStr] then begin
      if IsVector(Instr.Typ) then
        Inc(VectorWeight[Instr.Rd], Weight)
      else
        Visit(Instr.Typ, Instr.Rd);
      VisitIndex(Instr.Rb);
      continue;
    end;
    if Instr.Op = aoLen then begin
      Visit(Instr.Typ, Instr.Rd);
      continue;
    end;
    if IsVector(Instr.Typ) then begin
      if Instr.Op = aoAddv then begin
        Inc(VectorWeight[Instr.Ra], Weight);
        Visit(TTopazAsmType(Instr.Ext), Instr.Rd);
        continue;
      end;
      if NewVector(Instr) then begin
        case Instr.Op of
          aoUmov, aoSmov: begin
            Inc(VectorWeight[Instr.Ra], Weight);
            Visit(LaneType(Instr.Typ), Instr.Rd);
          end;
          aoIns: begin
            Inc(VectorWeight[Instr.Rd], Weight);
            Visit(LaneType(Instr.Typ), Instr.Ra);
          end;
          aoLdr, aoStr, aoMovi: Inc(VectorWeight[Instr.Rd], Weight);
          aoDup: begin
            Inc(VectorWeight[Instr.Rd], Weight);
            if Instr.Ext = 0 then
              Visit(LaneType(Instr.Typ), Instr.Ra)
            else
              Inc(VectorWeight[Instr.Ra], Weight);
          end;
          else begin
            Inc(VectorWeight[Instr.Rd], Weight);
            Inc(VectorWeight[Instr.Ra], Weight);
            if not Instr.Immediate and not (Instr.Op in [aoNeg, aoAbs, aoMvn, aoFsqrt, aoFrintz,
              aoFrintm, aoFrintp, aoFrintn, aoScvtf, aoSxtl, aoUxtl]) then
              Inc(VectorWeight[Instr.Rb], Weight);
            if Instr.Op = aoFmadd then
              Inc(VectorWeight[Instr.Ext], Weight);
          end;
        end;
        continue;
      end;
      Inc(VectorWeight[Instr.Rd], Weight);
      if Instr.Op = aoDup then
        Visit(LaneType(Instr.Typ), Instr.Ra)
      else if Instr.Op <> aoMovi then begin
        Inc(VectorWeight[Instr.Ra], Weight);
        Inc(VectorWeight[Instr.Rb], Weight);
        if Instr.Op = aoFmadd then
          Inc(VectorWeight[Instr.Ext], Weight);
      end;
      continue;
    end;
    case Instr.Op of
      aoNop, aoRet, aoB, aoBcond: ;
      aoCbz, aoCbnz, aoPush, aoPop, aoInc, aoDec: Visit(Instr.Typ, Instr.Rd);
      aoCmp, aoFcmp: begin
        Visit(Instr.Typ, Instr.Ra);
        if not Instr.Immediate then
          Visit(Instr.Typ, Instr.Rb);
      end;
      aoCvt: begin
        Visit(Instr.Typ, Instr.Rd);
        Visit(TTopazAsmType(Instr.Ext), Instr.Ra);
      end;
      else begin
        Visit(Instr.Typ, Instr.Rd);
        if not ((Instr.Op = aoMov) and Instr.Immediate) then
          Visit(Instr.Typ, Instr.Ra);
        if not Instr.Immediate and not (Instr.Op in [aoMov, aoNeg, aoAbs, aoMvn, aoClz,
          aoCtz, aoCnt, aoRev, aoFsqrt, aoSgn]) then
          Visit(Instr.Typ, Instr.Rb);
        if Instr.Op = aoFmadd then
          Visit(Instr.Typ, Instr.Ext);
      end;
    end;
  end;

  Used := 0;
  FCounter := -1;
  if Loops then begin
    FCounter := FIntPool[0];
    Used := 1;
  end;
  while Used < Length(FIntPool) do begin
    Best := -1;
    for I := 0 to RegisterCount - 1 do
      if (FIntHost[I] < 0) and (IntWeight[I] > 0) and
         ((Best < 0) or (IntWeight[I] > IntWeight[Best])) then
        Best := I;
    if Best < 0 then
      break;
    FIntHost[Best] := FIntPool[Used];
    Inc(Used);
  end;
  for Used := 0 to High(FFloatPool) do begin
    Best := -1;
    BestVector := False;
    Weight := 0;
    for I := 0 to RegisterCount - 1 do begin
      if (FFloatHost[I] < 0) and (FloatWeight[I] > Weight) then begin
        Best := I;
        BestVector := False;
        Weight := FloatWeight[I];
      end;
      if (FVectorHost[I] < 0) and (VectorWeight[I] > Weight) then begin
        Best := I;
        BestVector := True;
        Weight := VectorWeight[I];
      end;
    end;
    if Best < 0 then
      break;
    if BestVector then
      FVectorHost[Best] := FFloatPool[Used]
    else
      FFloatHost[Best] := FFloatPool[Used];
  end;
end;

procedure TTopazAsmNative.AddFail(APosition: SizeInt);
begin
  SetLength(FFails, Length(FFails) + 1);
  FFails[High(FFails)] := APosition;
end;

procedure TTopazAsmNative.AddBail(APosition: SizeInt);
begin
  SetLength(FBails, Length(FBails) + 1);
  FBails[High(FBails)] := APosition;
end;

function TTopazAsmNative.Run: TTopazAsmBytes;
var
  I, Count: SizeInt;
  Targeted: array of Boolean;
begin
  Result := nil;
  if not Supported then
    exit;
  Count := Length(FOwner.FCode);
  Allocate;
  SetLength(FLabels, Count + 1);
  Targeted := nil;
  SetLength(Targeted, Count + 1);
  for I := 0 to Count - 1 do
    if FOwner.FCode[I].Op in [aoB, aoBcond, aoCbz, aoCbnz] then
      Targeted[I + FOwner.FCode[I].Value] := True;
  Prologue;
  FFlagsValid := False;
  FFlagType := atW;
  for I := 0 to Count - 1 do begin
    if Targeted[I] then
      FFlagsValid := False;
    FLabels[I] := FSize;
    if not FOwner.FStates[I].Visited then
      continue;
    if FBackward[I] and Assigned(NativeInterruptHelper) then begin
      PollCheck;
      FFlagsValid := False;
    end;
    Emit(I);
  end;
  FLabels[Count] := FSize;
  Epilogue;
  Polls;
  Fails;
  if FHasArrays then begin
    Bails;
    while FSize and 7 <> 0 do
      Byte_(0);
    Int64_(0);
  end;
  for I := 0 to High(FPatches) do
    Patch(FPatches[I].Position, FLabels[FPatches[I].Target]);
  SetLength(FCode, FSize);
  Result := FCode;
end;
