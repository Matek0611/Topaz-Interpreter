type
  { TTopazAsmX64 }

  TTopazAsmX64 = class(TTopazAsmNative)
  private
  const
    RAX = 0;
    RCX = 1;
    RDX = 2;
    RBP = 5;
    XMM_POOL_FIRST = 6;
    SLOT_SAVED = 68;
    SLOT_STACK = 84;
    SLOT_XMM = 116;
    SLOT_VECTORS = 148;
    SLOT_VALUES = 212;
    SLOT_OTHERS = 214;
    SLOT_ARRAYS = 216;
    SLOT_DIRTY = 220;
    FRAME_SIZE = 1824;
  private
    procedure Instruction(APrefix: Byte; const AOpcode: array of Byte; AField: Integer;
      const AOperand: TTopazAsmOperand; AWide: Boolean);

    procedure Load(AHost: Integer; const ASource: TTopazAsmOperand; AWide: Boolean);
    procedure Store(const ATarget: TTopazAsmOperand; AHost: Integer; AWide: Boolean);
    procedure LoadFloat(AHost: Integer; const ASource: TTopazAsmOperand);
    procedure StoreFloat(const ATarget: TTopazAsmOperand; AHost: Integer);
    procedure Apply(AOp: TTopazAsmOp; AHost: Integer; const ASource: TTopazAsmOperand; AWide: Boolean);
    procedure Binary(const AInstruction: TTopazAsmInstruction);
    procedure FloatBinary(const AInstruction: TTopazAsmInstruction);
    procedure Shift(const AInstruction: TTopazAsmInstruction);
    procedure Divide(const AInstruction: TTopazAsmInstruction);
    procedure Extremum(const AInstruction: TTopazAsmInstruction);
    procedure Bits(const AInstruction: TTopazAsmInstruction);
    procedure SquareRoot(const AInstruction: TTopazAsmInstruction);
    procedure Convert(const AInstruction: TTopazAsmInstruction);
    procedure Compare;
    procedure Condition(ACondition: TTopazAsmCond; out AFirst, ASecond: SizeInt);
    procedure Select(const AInstruction: TTopazAsmInstruction);

    function Forward_(AShort: Byte): SizeInt;
    function ForwardLong(const AOpcode: array of Byte): SizeInt;
    procedure LandShort(APosition: SizeInt);
    procedure Land(APosition: SizeInt);

    procedure Preserve(ASave: Boolean);
    procedure Call(AAddress: Pointer);
    procedure CallDivision(AAddress: Pointer; AAlwaysFails: Boolean);

    procedure Memory(APrefix: Byte; const AOpcode: array of Byte; AField, ABase: Integer;
      ADisplacement: SizeInt; AWide: Boolean);
    function FrameOffset(ASlot: Integer): SizeInt;
    function VectorSlot(ASlot: Integer): TTopazAsmOperand;
    procedure Packed_(AOpcode: Byte; ADestination, ASource: Integer);
    procedure Shuffle(ADestination, ASource: Integer; AOrder: Byte);
    procedure PackedShift(AOpcode, AExtension: Byte; ARegister, ACount: Integer);
    procedure LoadVector(AHost, ANumber: Integer);
    procedure StoreVector(ANumber, AHost: Integer);
    procedure Address(const AInstruction: TTopazAsmInstruction);
    procedure Element(AIndexRegister: Integer);
    procedure Wrap(AIndexRegister: Integer);
    procedure Lane(ALane: Integer);
    procedure LoadElement(const AInstruction: TTopazAsmInstruction);
    procedure StoreElement(const AInstruction: TTopazAsmInstruction);
    procedure ArrayLength(const AInstruction: TTopazAsmInstruction);
    procedure LaneExtremum(AGreater: Boolean);
    procedure VectorArithmetic(const AInstruction: TTopazAsmInstruction);
    procedure VectorEmit(const AInstruction: TTopazAsmInstruction);
    procedure Packed38(AOpcode: Byte; ADestination, ASource: Integer);
    procedure SimdLoad(const AInstruction: TTopazAsmInstruction);
    procedure SimdStore(const AInstruction: TTopazAsmInstruction);
    procedure SimdEmit(const AInstruction: TTopazAsmInstruction);
  protected
    function Sse41: Boolean; override;
    procedure Prologue; override;
    procedure Epilogue; override;
    procedure PollCheck; override;
    procedure Polls; override;
    procedure Emit(AIndex: SizeInt); override;
    procedure Patch(APosition, ADestination: SizeInt); override;
    procedure Fails; override;
    procedure Bails; override;
  public
    constructor Create(AOwner: TTopazAssembly); override;
  end;

constructor TTopazAsmX64.Create(AOwner: TTopazAssembly);
begin
  inherited Create(AOwner);
  FIntPool := [3, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15];
  FFloatPool := [6, 7, 8, 9, 10, 11, 12, 13, 14, 15];
end;

procedure TTopazAsmX64.PollCheck;
var
  Count: SizeInt;
begin
  Instruction(0, [$FF], 1, Host(FCounter), False);
  Count := Length(FPolls);
  SetLength(FPolls, Count + 1);
  FPolls[Count].Position := ForwardLong([$0F, $84]);
  FPolls[Count].Resume := FSize;
end;

procedure TTopazAsmX64.Patch(APosition, ADestination: SizeInt);
begin
  PInt32(@FCode[APosition])^ := ADestination - (APosition + 4);
end;

procedure TTopazAsmX64.Instruction(APrefix: Byte; const AOpcode: array of Byte; AField: Integer;
  const AOperand: TTopazAsmOperand; AWide: Boolean);
var
  Rex: Byte;
begin
  if APrefix <> 0 then
    Byte_(APrefix);
  Rex := 0;
  if AWide then
    Rex := 8;
  if AField >= 8 then
    Rex := Rex or 4;
  if (AOperand.Kind = okHost) and (AOperand.Host >= 8) then
    Rex := Rex or 1;
  if Rex <> 0 then
    Byte_($40 or Rex);
  Bytes(AOpcode);
  if AOperand.Kind = okHost then
    Byte_($C0 or ((AField and 7) shl 3) or (AOperand.Host and 7))
  else begin
    Byte_($80 or ((AField and 7) shl 3) or RBP);
    Int32_(-8 * (AOperand.Slot + 1));
  end;
end;

procedure TTopazAsmX64.Load(AHost: Integer; const ASource: TTopazAsmOperand; AWide: Boolean);
begin
  case ASource.Kind of
    okHost:
      if ASource.Host <> AHost then
        Instruction(0, [$8B], AHost, ASource, AWide);
    okSlot: Instruction(0, [$8B], AHost, ASource, AWide);
    okConstant:
      if AWide and ((ASource.Value < Low(Int32)) or (ASource.Value > High(Int32))) then begin
        Byte_($48 or (AHost shr 3));
        Byte_($B8 or (AHost and 7));
        Int64_(ASource.Value);
      end else if AWide then begin
        Instruction(0, [$C7], 0, Host(AHost), True);
        Int32_(ASource.Value);
      end else begin
        if AHost >= 8 then
          Byte_($41);
        Byte_($B8 or (AHost and 7));
        Int32_(ASource.Value);
      end;
  end;
end;

procedure TTopazAsmX64.Store(const ATarget: TTopazAsmOperand; AHost: Integer; AWide: Boolean);
begin
  if (ATarget.Kind = okHost) and (ATarget.Host = AHost) then
    exit;
  Instruction(0, [$89], AHost, ATarget, AWide);
end;

procedure TTopazAsmX64.LoadFloat(AHost: Integer; const ASource: TTopazAsmOperand);
begin
  if ASource.Kind = okConstant then begin
    Byte_($48);
    Byte_($B8);
    Int64_(ASource.Value);
    Instruction($66, [$0F, $6E], AHost, Host(RAX), True);
    exit;
  end;
  if (ASource.Kind = okHost) and (ASource.Host = AHost) then
    exit;
  Instruction($F2, [$0F, $10], AHost, ASource, False);
end;

procedure TTopazAsmX64.StoreFloat(const ATarget: TTopazAsmOperand; AHost: Integer);
begin
  if (ATarget.Kind = okHost) and (ATarget.Host = AHost) then
    exit;
  Instruction($F2, [$0F, $11], AHost, ATarget, False);
end;

procedure TTopazAsmX64.Apply(AOp: TTopazAsmOp; AHost: Integer; const ASource: TTopazAsmOperand;
  AWide: Boolean);
var
  Opcode, Extension: Byte;
begin
  case AOp of
    aoAdd, aoInc: begin Opcode := $03; Extension := 0; end;
    aoSub, aoDec: begin Opcode := $2B; Extension := 5; end;
    aoAnd: begin Opcode := $23; Extension := 4; end;
    aoOrr: begin Opcode := $0B; Extension := 1; end;
    aoEor: begin Opcode := $33; Extension := 6; end;
    aoCmp: begin Opcode := $3B; Extension := 7; end;
    else begin Opcode := $AF; Extension := 0; end;
  end;
  if ASource.Kind = okConstant then begin
    if (not AWide) or ((ASource.Value >= Low(Int32)) and (ASource.Value <= High(Int32))) then begin
      if AOp = aoMul then
        Instruction(0, [$69], AHost, Host(AHost), AWide)
      else
        Instruction(0, [$81], Extension, Host(AHost), AWide);
      Int32_(ASource.Value);
      exit;
    end;
    Load(RDX, ASource, AWide);
    Apply(AOp, AHost, Host(RDX), AWide);
    exit;
  end;
  if AOp = aoMul then
    Instruction(0, [$0F, Opcode], AHost, ASource, AWide)
  else
    Instruction(0, [Opcode], AHost, ASource, AWide);
end;

procedure TTopazAsmX64.Binary(const AInstruction: TTopazAsmInstruction);
var
  Target, Left, Right: TTopazAsmOperand;
  Wide: Boolean;
begin
  Wide := AInstruction.Typ = atX;
  Target := IntReg(AInstruction.Rd);
  Left := IntReg(AInstruction.Ra);
  Right := Second(AInstruction);
  if Target.Kind = okHost then begin
    if AInstruction.Rd = AInstruction.Ra then begin
      Apply(AInstruction.Op, Target.Host, Right, Wide);
      exit;
    end;
    if not ((Right.Kind = okHost) and (Right.Host = Target.Host)) then begin
      Load(Target.Host, Left, Wide);
      Apply(AInstruction.Op, Target.Host, Right, Wide);
      exit;
    end;
  end;
  Load(RAX, Left, Wide);
  Apply(AInstruction.Op, RAX, Right, Wide);
  Store(Target, RAX, Wide);
end;

procedure TTopazAsmX64.FloatBinary(const AInstruction: TTopazAsmInstruction);
var
  Target, Right: TTopazAsmOperand;
  Opcode: Byte;
  Work: Integer;
begin
  case AInstruction.Op of
    aoAdd, aoFadd: Opcode := $58;
    aoSub, aoFsub: Opcode := $5C;
    aoMul, aoFmul: Opcode := $59;
    else Opcode := $5E;
  end;
  Target := FloatReg(AInstruction.Rd);
  Right := Second(AInstruction);
  if Right.Kind = okConstant then begin
    LoadFloat(1, Right);
    Right := Host(1);
  end;
  Work := 0;
  if (Target.Kind = okHost) and (AInstruction.Rd = AInstruction.Ra) then
    Work := Target.Host;
  LoadFloat(Work, FloatReg(AInstruction.Ra));
  Instruction($F2, [$0F, Opcode], Work, Right, False);
  StoreFloat(Target, Work);
end;

procedure TTopazAsmX64.Shift(const AInstruction: TTopazAsmInstruction);
var
  Target: TTopazAsmOperand;
  Wide: Boolean;
  Extension: Byte;
  Work, Count: Integer;
  Value: Int64;
begin
  Wide := AInstruction.Typ = atX;
  case AInstruction.Op of
    aoLsl: Extension := 4;
    aoLsr: Extension := 5;
    aoAsr: Extension := 7;
    else Extension := 1;
  end;
  Target := IntReg(AInstruction.Rd);
  if AInstruction.Immediate then begin
    Literal(AInstruction.Rb, AInstruction.Typ, Value);
    Count := Value and 31;
    if Wide then
      Count := Value and 63;
    Work := RAX;
    if (Target.Kind = okHost) and (AInstruction.Rd = AInstruction.Ra) then
      Work := Target.Host;
    Load(Work, IntReg(AInstruction.Ra), Wide);
    Instruction(0, [$C1], Extension, Host(Work), Wide);
    Byte_(Count);
    Store(Target, Work, Wide);
  end else begin
    Load(RCX, IntReg(AInstruction.Rb), False);
    Load(RAX, IntReg(AInstruction.Ra), Wide);
    Instruction(0, [$D3], Extension, Host(RAX), Wide);
    Store(Target, RAX, Wide);
  end;
end;

procedure TTopazAsmX64.Divide(const AInstruction: TTopazAsmInstruction);
var
  Wide, Signed, Remainder: Boolean;
  Zero, Special, Done, Finished: SizeInt;
  Helper: Pointer;
begin
  Wide := AInstruction.Typ = atX;
  Signed := AInstruction.Op in [aoSdiv, aoSrem];
  Remainder := AInstruction.Op in [aoSrem, aoUrem];
  Load(RCX, Second(AInstruction), Wide);
  Load(RAX, IntReg(AInstruction.Ra), Wide);
  Instruction(0, [$85], RCX, Host(RCX), Wide);
  Zero := ForwardLong([$0F, $84]);
  Special := 0;
  if Signed then begin
    Instruction(0, [$83], 7, Host(RCX), Wide);
    Byte_($FF);
    Special := ForwardLong([$0F, $84]);
    if Wide then
      Byte_($48);
    Byte_($99);
    Instruction(0, [$F7], 7, Host(RCX), Wide);
  end else begin
    Bytes([$31, $D2]);
    Instruction(0, [$F7], 6, Host(RCX), Wide);
  end;
  if Remainder then
    Load(RAX, Host(RDX), Wide);
  Done := ForwardLong([$E9]);

  if Signed then begin
    Land(Special);
  end;
  Land(Zero);
  if Signed then begin
    if not Wide then begin
      Instruction(0, [$63], RAX, Host(RAX), True);
      Instruction(0, [$63], RCX, Host(RCX), True);
    end;
    if Remainder then
      Helper := @NativeIntegerModulo
    else
      Helper := @NativeIntegerDivide;
    CallDivision(Helper, False);
    Finished := ForwardLong([$E9]);
    Land(Done);
    Land(Finished);
  end else begin
    if Remainder then
      Helper := @NativeUnsignedModulo
    else
      Helper := @NativeUnsignedDivide;
    CallDivision(Helper, True);
    Land(Done);
  end;
  Store(IntReg(AInstruction.Rd), RAX, Wide);
end;

procedure TTopazAsmX64.Extremum(const AInstruction: TTopazAsmInstruction);
var
  Wide: Boolean;
  Move, Keep: Byte;
  Skip: SizeInt;
begin
  if AInstruction.Typ = atD then begin
    LoadFloat(0, FloatReg(AInstruction.Ra));
    LoadFloat(1, Second(AInstruction));
    if AInstruction.Op in [aoSmin, aoFmin] then
      Instruction($66, [$0F, $2E], 0, Host(1), False)
    else
      Instruction($66, [$0F, $2E], 1, Host(0), False);
    Keep := $76;
    Skip := Forward_(Keep);
    LoadFloat(0, Host(1));
    LandShort(Skip);
    StoreFloat(FloatReg(AInstruction.Rd), 0);
    exit;
  end;
  Wide := AInstruction.Typ = atX;
  case AInstruction.Op of
    aoSmin, aoFmin: Move := $4C;
    aoSmax, aoFmax: Move := $4F;
    aoUmin: Move := $42;
    else Move := $47;
  end;
  Load(RAX, IntReg(AInstruction.Ra), Wide);
  Load(RCX, Second(AInstruction), Wide);
  Instruction(0, [$3B], RCX, Host(RAX), Wide);
  Instruction(0, [$0F, Move], RAX, Host(RCX), Wide);
  Store(IntReg(AInstruction.Rd), RAX, Wide);
end;

procedure TTopazAsmX64.Bits(const AInstruction: TTopazAsmInstruction);
var
  Wide: Boolean;
  Width: Integer;
  Loop, Done: SizeInt;
begin
  Wide := AInstruction.Typ = atX;
  Width := 32;
  if Wide then
    Width := 64;
  Load(RAX, IntReg(AInstruction.Ra), Wide);
  case AInstruction.Op of
    aoClz, aoCtz: begin
      if AInstruction.Op = aoClz then begin
        Instruction(0, [$0F, $BD], RAX, Host(RAX), Wide);
        Load(RCX, Constant(2 * Width - 1), False);
      end else begin
        Instruction(0, [$0F, $BC], RAX, Host(RAX), Wide);
        Load(RCX, Constant(Width), False);
      end;
      Instruction(0, [$0F, $44], RAX, Host(RCX), False);
      if AInstruction.Op = aoClz then begin
        Instruction(0, [$83], 6, Host(RAX), False);
        Byte_(Width - 1);
      end;
    end;
    aoCnt: begin
      Bytes([$31, $D2]);
      Loop := FSize;
      Instruction(0, [$85], RAX, Host(RAX), Wide);
      Done := Forward_($74);
      Instruction(0, [$8B], RCX, Host(RAX), Wide);
      Instruction(0, [$FF], 1, Host(RCX), Wide);
      Instruction(0, [$23], RAX, Host(RCX), Wide);
      Instruction(0, [$FF], 0, Host(RDX), False);
      Byte_($EB);
      Byte_(Byte(Loop - (FSize + 1)));
      LandShort(Done);
      Load(RAX, Host(RDX), False);
    end;
    else begin
      if Wide then
        Byte_($48);
      Bytes([$0F, $C8]);
    end;
  end;
  Store(IntReg(AInstruction.Rd), RAX, Wide);
end;

procedure TTopazAsmX64.SquareRoot(const AInstruction: TTopazAsmInstruction);
var
  Half, One: Double;
  Trivial, Infinite, Skip, Loop, Unordered, Equal: SizeInt;
begin
  Half := 0.5;
  One := 1;
  LoadFloat(3, FloatReg(AInstruction.Ra));
  LoadFloat(0, Host(3));
  Instruction($66, [$0F, $57], 1, Host(1), False);
  Instruction($66, [$0F, $2E], 0, Host(1), False);
  Trivial := ForwardLong([$0F, $86]);
  LoadFloat(2, Constant(PInt64(@Half)^));
  Instruction($F2, [$0F, $59], 2, Host(0), False);
  Instruction($66, [$0F, $2E], 2, Host(0), False);
  Infinite := ForwardLong([$0F, $84]);
  LoadFloat(2, Constant(PInt64(@One)^));
  Instruction($66, [$0F, $2E], 2, Host(0), False);
  Skip := Forward_($76);
  LoadFloat(0, Host(2));
  LandShort(Skip);
  LoadFloat(2, Constant(PInt64(@Half)^));
  Loop := FSize;
  Instruction($66, [$0F, $2E], 0, Host(1), False);
  Unordered := Forward_($7A);
  Equal := Forward_($74);
  LoadFloat(1, Host(0));
  LoadFloat(4, Host(3));
  Instruction($F2, [$0F, $5E], 4, Host(0), False);
  Instruction($F2, [$0F, $58], 4, Host(0), False);
  Instruction($F2, [$0F, $59], 4, Host(2), False);
  LoadFloat(0, Host(4));
  Instruction($66, [$0F, $2E], 0, Host(1), False);
  Skip := Forward_($72);
  LoadFloat(0, Host(1));
  LandShort(Skip);
  Byte_($EB);
  Byte_(Byte(Loop - (FSize + 1)));
  LandShort(Unordered);
  LandShort(Equal);
  Land(Trivial);
  Land(Infinite);
  StoreFloat(FloatReg(AInstruction.Rd), 0);
end;

procedure TTopazAsmX64.Convert(const AInstruction: TTopazAsmInstruction);
var
  Source: TTopazAsmType;
begin
  Source := TTopazAsmType(AInstruction.Ext);
  if AInstruction.Typ = atD then begin
    if Source = atD then
      LoadFloat(0, FloatReg(AInstruction.Ra))
    else begin
      Load(RAX, IntReg(AInstruction.Ra), Source = atX);
      Instruction($F2, [$0F, $2A], 0, Host(RAX), Source = atX);
    end;
    StoreFloat(FloatReg(AInstruction.Rd), 0);
    exit;
  end;
  if Source = atD then
    Instruction($F2, [$0F, $2C], RAX, FloatReg(AInstruction.Ra), True)
  else if (Source = atW) and (AInstruction.Typ = atX) then begin
    Load(RAX, IntReg(AInstruction.Ra), False);
    Instruction(0, [$63], RAX, Host(RAX), True);
  end else
    Load(RAX, IntReg(AInstruction.Ra), AInstruction.Typ = atX);
  Store(IntReg(AInstruction.Rd), RAX, AInstruction.Typ = atX);
end;

procedure TTopazAsmX64.Compare;
var
  Left: TTopazAsmOperand;
begin
  if FFlagsValid or (FFlagType = atD) then
    exit;
  Load(RAX, Slot(SLOT_LEFT), FFlagType = atX);
  Left := Slot(SLOT_RIGHT);
  Apply(aoCmp, RAX, Left, FFlagType = atX);
  FFlagsValid := True;
end;

procedure TTopazAsmX64.Condition(ACondition: TTopazAsmCond; out AFirst, ASecond: SizeInt);
const
  Codes: array[TTopazAsmCond] of Byte = ($84, $85, $8C, $8E, $8F, $8D, $82, $86, $87, $83, 0);
var
  Skip: SizeInt;
begin
  ASecond := -1;
  if FFlagType <> atD then begin
    Compare;
    AFirst := ForwardLong([$0F, Codes[ACondition]]);
    exit;
  end;
  LoadFloat(0, Slot(SLOT_LEFT));
  LoadFloat(1, Slot(SLOT_RIGHT));
  if ACondition in [acLt, acLo, acLe, acLs] then
    Instruction($66, [$0F, $2E], 1, Host(0), False)
  else
    Instruction($66, [$0F, $2E], 0, Host(1), False);
  case ACondition of
    acLt, acLo, acGt, acHi: AFirst := ForwardLong([$0F, $87]);
    acLe, acLs, acGe, acHs: AFirst := ForwardLong([$0F, $83]);
    acEq: begin
      Skip := Forward_($7A);
      AFirst := ForwardLong([$0F, $84]);
      LandShort(Skip);
    end;
    else begin
      AFirst := ForwardLong([$0F, $8A]);
      ASecond := ForwardLong([$0F, $85]);
    end;
  end;
end;

procedure TTopazAsmX64.Select(const AInstruction: TTopazAsmInstruction);
var
  First, Other, Done: SizeInt;

  procedure Take(ANumber: Integer);
  begin
    if AInstruction.Typ = atD then begin
      LoadFloat(2, FloatReg(ANumber));
      StoreFloat(FloatReg(AInstruction.Rd), 2);
    end else begin
      Load(RAX, IntReg(ANumber), AInstruction.Typ = atX);
      Store(IntReg(AInstruction.Rd), RAX, AInstruction.Typ = atX);
    end;
  end;

begin
  Condition(TTopazAsmCond(AInstruction.Ext), First, Other);
  Take(AInstruction.Rb);
  Done := ForwardLong([$E9]);
  Land(First);
  if Other >= 0 then
    Land(Other);
  Take(AInstruction.Ra);
  Land(Done);
  FFlagsValid := False;
end;

function TTopazAsmX64.Forward_(AShort: Byte): SizeInt;
begin
  Byte_(AShort);
  Result := FSize;
  Byte_(0);
end;

function TTopazAsmX64.ForwardLong(const AOpcode: array of Byte): SizeInt;
begin
  Bytes(AOpcode);
  Result := FSize;
  Int32_(0);
end;

procedure TTopazAsmX64.LandShort(APosition: SizeInt);
begin
  FCode[APosition] := Byte(FSize - (APosition + 1));
end;

procedure TTopazAsmX64.Land(APosition: SizeInt);
begin
  PInt32(@FCode[APosition])^ := FSize - (APosition + 4);
end;

procedure TTopazAsmX64.Memory(APrefix: Byte; const AOpcode: array of Byte; AField, ABase: Integer;
  ADisplacement: SizeInt; AWide: Boolean);
var
  Rex: Byte;
begin
  if APrefix <> 0 then
    Byte_(APrefix);
  Rex := 0;
  if AWide then
    Rex := 8;
  if AField >= 8 then
    Rex := Rex or 4;
  if ABase >= 8 then
    Rex := Rex or 1;
  if Rex <> 0 then
    Byte_($40 or Rex);
  Bytes(AOpcode);
  Byte_($80 or ((AField and 7) shl 3) or (ABase and 7));
  Int32_(ADisplacement);
end;

function TTopazAsmX64.FrameOffset(ASlot: Integer): SizeInt;
begin
  Result := -8 * (ASlot + 1);
end;

function TTopazAsmX64.VectorSlot(ASlot: Integer): TTopazAsmOperand;
begin
  Result := Slot(ASlot + 1);
end;

procedure TTopazAsmX64.Packed_(AOpcode: Byte; ADestination, ASource: Integer);
begin
  Instruction($66, [$0F, AOpcode], ADestination, Host(ASource), False);
end;

procedure TTopazAsmX64.Shuffle(ADestination, ASource: Integer; AOrder: Byte);
begin
  Packed_($70, ADestination, ASource);
  Byte_(AOrder);
end;

procedure TTopazAsmX64.PackedShift(AOpcode, AExtension: Byte; ARegister, ACount: Integer);
begin
  Instruction($66, [$0F, AOpcode], AExtension, Host(ARegister), False);
  Byte_(ACount);
end;

procedure TTopazAsmX64.LoadVector(AHost, ANumber: Integer);
begin
  if FVectorHost[ANumber] < 0 then
    Instruction($F3, [$0F, $6F], AHost, VectorSlot(SLOT_VECTORS + 2 * ANumber), False)
  else if FVectorHost[ANumber] <> AHost then
    Packed_($6F, AHost, FVectorHost[ANumber]);
end;

procedure TTopazAsmX64.StoreVector(ANumber, AHost: Integer);
begin
  if FVectorHost[ANumber] < 0 then
    Instruction($F3, [$0F, $7F], AHost, VectorSlot(SLOT_VECTORS + 2 * ANumber), False)
  else if FVectorHost[ANumber] <> AHost then
    Packed_($6F, FVectorHost[ANumber], AHost);
end;

procedure TTopazAsmX64.Address(const AInstruction: TTopazAsmInstruction);
var
  Item: TTopazAsmPoolItem;
  Value: Int64;
begin
  Item := FOwner.FPool[AInstruction.Rb];
  if Item.Index = ixConstant then begin
    ParseOffset(Item.IndexValue, Value);
    Load(RCX, Constant(Value), True);
  end else if Item.IndexReg.Typ = atX then
    Load(RCX, IntReg(Item.IndexReg.Num), True)
  else begin
    Load(RCX, IntReg(Item.IndexReg.Num), False);
    Instruction(0, [$63], RCX, Host(RCX), True);
  end;
  Load(RAX, Slot(SLOT_ARRAYS + ArrayParam(AInstruction.Rb)), True);
end;

procedure TTopazAsmX64.Element(AIndexRegister: Integer);
begin
  Memory(0, [$8B], RAX, RAX, NativeDenseDataOffset, True);
  Bytes([$48, $8D, $04, $C0 or (AIndexRegister shl 3)]);
end;

procedure TTopazAsmX64.Wrap(AIndexRegister: Integer);
begin
  Bytes([$48, $85, $C0 or (AIndexRegister * 9), $79, $07]);
  Memory(0, [$03], AIndexRegister, RAX, NativeDenseCountOffset, True);
end;

procedure TTopazAsmX64.Lane(ALane: Integer);
begin
  Bytes([$48, $8D, $51, ALane]);
  Wrap(RDX);
  Memory(0, [$3B], RDX, RAX, NativeDenseCountOffset, True);
end;

procedure TTopazAsmX64.LoadElement(const AInstruction: TTopazAsmInstruction);
var
  Lanes, I: Integer;
  Done: SizeInt;
  Slow: array[0..1] of SizeInt;
begin
  Address(AInstruction);
  if not IsVector(AInstruction.Typ) then begin
    Wrap(RCX);
    Memory(0, [$3B], RCX, RAX, NativeDenseCountOffset, True);
    AddFail(ForwardLong([$0F, $83]));
    Element(RCX);
    if AInstruction.Typ = atD then begin
      Memory($F2, [$0F, $10], 0, RAX, 0, False);
      StoreFloat(FloatReg(AInstruction.Rd), 0);
    end else begin
      Memory(0, [$8B], RAX, RAX, 0, False);
      Store(IntReg(AInstruction.Rd), RAX, False);
    end;
    exit;
  end;
  Lanes := LaneCount(AInstruction.Typ);
  Memory(0, [$3B], RCX, RAX, NativeDenseCountOffset, True);
  Slow[0] := ForwardLong([$0F, $83]);
  Bytes([$48, $8D, $51, Lanes - 1]);
  Memory(0, [$3B], RDX, RAX, NativeDenseCountOffset, True);
  Slow[1] := ForwardLong([$0F, $83]);
  Element(RCX);
  Memory($F3, [$0F, $6F], 0, RAX, 0, False);
  if AInstruction.Typ = atV4I then begin
    Memory($F3, [$0F, $6F], 1, RAX, 16, False);
    Instruction(0, [$0F, $C6], 0, Host(1), False);
    Byte_($88);
  end;
  Done := ForwardLong([$E9]);

  Land(Slow[0]);
  Land(Slow[1]);
  for I := 0 to Lanes - 1 do begin
    Lane(I);
    AddFail(ForwardLong([$0F, $83]));
    Element(RDX);
    Memory(0, [$8B], RDX, RAX, 0, True);
    if AInstruction.Typ = atV2D then
      Memory(0, [$89], RDX, RBP, FrameOffset(SLOT_VALUES + 1) + 8 * I, True)
    else
      Memory(0, [$89], RDX, RBP, FrameOffset(SLOT_VALUES + 1) + 4 * I, False);
    Load(RAX, Slot(SLOT_ARRAYS + ArrayParam(AInstruction.Rb)), True);
  end;
  Instruction($F3, [$0F, $6F], 0, VectorSlot(SLOT_VALUES), False);
  Land(Done);
  StoreVector(AInstruction.Rd, 0);
end;

procedure TTopazAsmX64.StoreElement(const AInstruction: TTopazAsmInstruction);
var
  Lanes, I: Integer;
  Skip, Done: SizeInt;
  Slow: array[0..1] of SizeInt;
begin
  Memory(0, [$C6], 0, RBP, FrameOffset(SLOT_DIRTY), False);
  Byte_(1);
  if not IsVector(AInstruction.Typ) then begin
    Address(AInstruction);
    Wrap(RCX);
    Memory(0, [$3B], RCX, RAX, NativeDenseCountOffset, True);
    Skip := ForwardLong([$0F, $83]);
    Element(RCX);
    if AInstruction.Typ = atD then begin
      LoadFloat(0, FloatReg(AInstruction.Rd));
      Memory($F2, [$0F, $11], 0, RAX, 0, False);
    end else begin
      Load(RDX, IntReg(AInstruction.Rd), False);
      Instruction(0, [$63], RDX, Host(RDX), True);
      Memory(0, [$89], RDX, RAX, 0, True);
    end;
    Land(Skip);
    exit;
  end;
  Lanes := LaneCount(AInstruction.Typ);
  LoadVector(0, AInstruction.Rd);
  Address(AInstruction);
  Memory(0, [$3B], RCX, RAX, NativeDenseCountOffset, True);
  Slow[0] := ForwardLong([$0F, $83]);
  Bytes([$48, $8D, $51, Lanes - 1]);
  Memory(0, [$3B], RDX, RAX, NativeDenseCountOffset, True);
  Slow[1] := ForwardLong([$0F, $83]);
  Element(RCX);
  if AInstruction.Typ = atV2D then
    Memory($F3, [$0F, $7F], 0, RAX, 0, False)
  else begin
    Packed_($6F, 1, 0);
    PackedShift($72, 4, 1, 31);
    Packed_($6F, 2, 0);
    Packed_($62, 0, 1);
    Packed_($6A, 2, 1);
    Memory($F3, [$0F, $7F], 0, RAX, 0, False);
    Memory($F3, [$0F, $7F], 2, RAX, 16, False);
  end;
  Done := ForwardLong([$E9]);

  Land(Slow[0]);
  Land(Slow[1]);
  Instruction($F3, [$0F, $7F], 0, VectorSlot(SLOT_VALUES), False);
  for I := 0 to Lanes - 1 do begin
    Lane(I);
    Skip := ForwardLong([$0F, $83]);
    Element(RDX);
    if AInstruction.Typ = atV2D then
      Memory(0, [$8B], RDX, RBP, FrameOffset(SLOT_VALUES + 1) + 8 * I, True)
    else
      Memory(0, [$63], RDX, RBP, FrameOffset(SLOT_VALUES + 1) + 4 * I, True);
    Memory(0, [$89], RDX, RAX, 0, True);
    Load(RAX, Slot(SLOT_ARRAYS + ArrayParam(AInstruction.Rb)), True);
    Land(Skip);
  end;
  Land(Done);
end;

procedure TTopazAsmX64.ArrayLength(const AInstruction: TTopazAsmInstruction);
begin
  Load(RAX, Slot(SLOT_ARRAYS + ArrayParam(AInstruction.Rb)), True);
  Memory(0, [$8B], RAX, RAX, NativeDenseCountOffset, True);
  Store(IntReg(AInstruction.Rd), RAX, AInstruction.Typ = atX);
end;

procedure TTopazAsmX64.LaneExtremum(AGreater: Boolean);
var
  I: Integer;
  Move: Byte;
begin
  Instruction($F3, [$0F, $7F], 0, VectorSlot(SLOT_VALUES), False);
  Instruction($F3, [$0F, $7F], 1, VectorSlot(SLOT_OTHERS), False);
  Move := $4F;
  if AGreater then
    Move := $4C;
  for I := 0 to 1 do begin
    Memory(0, [$8B], RAX, RBP, FrameOffset(SLOT_VALUES + 1) + 8 * I, True);
    Memory(0, [$3B], RAX, RBP, FrameOffset(SLOT_OTHERS + 1) + 8 * I, True);
    Memory(0, [$0F, Move], RAX, RBP, FrameOffset(SLOT_OTHERS + 1) + 8 * I, True);
    Memory(0, [$89], RAX, RBP, FrameOffset(SLOT_VALUES + 1) + 8 * I, True);
  end;
  Instruction($F3, [$0F, $6F], 0, VectorSlot(SLOT_VALUES), False);
end;

procedure TTopazAsmX64.VectorArithmetic(const AInstruction: TTopazAsmInstruction);
var
  Typ: TTopazAsmType;
  Opcode: Byte;
begin
  Typ := AInstruction.Typ;
  if (Typ = atV2D) and (AInstruction.Op in [aoSmin, aoFmin, aoSmax, aoFmax]) then begin
    LoadVector(0, AInstruction.Rb);
    LoadVector(1, AInstruction.Ra);
    if AInstruction.Op in [aoSmin, aoFmin] then
      Packed_($5D, 0, 1)
    else
      Packed_($5F, 0, 1);
    StoreVector(AInstruction.Rd, 0);
    exit;
  end;
  LoadVector(0, AInstruction.Ra);
  LoadVector(1, AInstruction.Rb);
  if Typ = atV2D then begin
    case AInstruction.Op of
      aoAdd, aoFadd: Opcode := $58;
      aoSub, aoFsub: Opcode := $5C;
      aoMul, aoFmul, aoFmadd: Opcode := $59;
      else Opcode := $5E;
    end;
    Packed_(Opcode, 0, 1);
    if AInstruction.Op = aoFmadd then begin
      LoadVector(1, AInstruction.Ext);
      Packed_($58, 0, 1);
    end;
  end else
    case AInstruction.Op of
      aoAdd:
        if Typ = atV4I then
          Packed_($FE, 0, 1)
        else
          Packed_($D4, 0, 1);
      aoSub:
        if Typ = atV4I then
          Packed_($FA, 0, 1)
        else
          Packed_($FB, 0, 1);
      aoAnd: Packed_($DB, 0, 1);
      aoOrr: Packed_($EB, 0, 1);
      aoEor: Packed_($EF, 0, 1);
      aoMul:
        if Typ = atV4I then begin
          Packed_($6F, 2, 0);
          Packed_($F4, 0, 1);
          PackedShift($73, 3, 2, 4);
          Packed_($6F, 3, 1);
          PackedShift($73, 3, 3, 4);
          Packed_($F4, 2, 3);
          Shuffle(0, 0, $08);
          Shuffle(2, 2, $08);
          Packed_($62, 0, 2);
        end else begin
          Packed_($6F, 2, 0);
          PackedShift($73, 2, 2, 32);
          Packed_($F4, 2, 1);
          Packed_($6F, 3, 1);
          PackedShift($73, 2, 3, 32);
          Packed_($F4, 3, 0);
          Packed_($D4, 2, 3);
          PackedShift($73, 6, 2, 32);
          Packed_($F4, 0, 1);
          Packed_($D4, 0, 2);
        end;
      else
        if Typ = atV2L then
          LaneExtremum(AInstruction.Op = aoSmax)
        else begin
          Packed_($6F, 2, 0);
          Packed_($66, 2, 1);
          Packed_($6F, 3, 2);
          if AInstruction.Op = aoSmin then begin
            Packed_($DB, 3, 1);
            Packed_($DF, 2, 0);
          end else begin
            Packed_($DB, 3, 0);
            Packed_($DF, 2, 1);
          end;
          Packed_($EB, 2, 3);
          Packed_($6F, 0, 2);
        end;
    end;
  StoreVector(AInstruction.Rd, 0);
end;

var
  X64Sse41: Integer = -1;

{$asmmode intel}
function CpuHasSse41: Boolean; assembler; nostackframe;
asm
  push rbx
  mov eax, 1
  cpuid
  mov eax, ecx
  shr eax, 19
  and eax, 1
  pop rbx
end;
{$asmmode att}

function TTopazAsmX64.Sse41: Boolean;
begin
  if X64Sse41 < 0 then
    X64Sse41 := Ord(CpuHasSse41);
  Result := X64Sse41 = 1;
end;

procedure TTopazAsmX64.Packed38(AOpcode: Byte; ADestination, ASource: Integer);
begin
  Instruction($66, [$0F, $38, AOpcode], ADestination, Host(ASource), False);
end;

procedure TTopazAsmX64.SimdLoad(const AInstruction: TTopazAsmInstruction);
var
  Lanes, I, Width: Integer;
begin
  Address(AInstruction);
  Lanes := LaneCount(AInstruction.Typ);
  Width := LaneBits(AInstruction.Typ) div 8;
  for I := 0 to Lanes - 1 do begin
    Lane(I);
    AddFail(ForwardLong([$0F, $83]));
    Element(RDX);
    if AInstruction.Typ = atV4S then begin
      Memory($F2, [$0F, $10], 0, RAX, 0, False);
      Instruction($F2, [$0F, $5A], 0, Host(0), False);
      Memory($F3, [$0F, $11], 0, RBP, FrameOffset(SLOT_VALUES + 1) + Width * I, False);
    end else begin
      Memory(0, [$8B], RDX, RAX, 0, True);
      case Width of
        1: Memory(0, [$88], RDX, RBP, FrameOffset(SLOT_VALUES + 1) + I, False);
        else Memory($66, [$89], RDX, RBP, FrameOffset(SLOT_VALUES + 1) + Width * I, False);
      end;
    end;
    Load(RAX, Slot(SLOT_ARRAYS + ArrayParam(AInstruction.Rb)), True);
  end;
  Instruction($F3, [$0F, $6F], 0, VectorSlot(SLOT_VALUES), False);
  StoreVector(AInstruction.Rd, 0);
end;

procedure TTopazAsmX64.SimdStore(const AInstruction: TTopazAsmInstruction);
var
  Lanes, I, Width: Integer;
  Skip: SizeInt;
begin
  Memory(0, [$C6], 0, RBP, FrameOffset(SLOT_DIRTY), False);
  Byte_(1);
  Lanes := LaneCount(AInstruction.Typ);
  Width := LaneBits(AInstruction.Typ) div 8;
  LoadVector(0, AInstruction.Rd);
  Instruction($F3, [$0F, $7F], 0, VectorSlot(SLOT_VALUES), False);
  Address(AInstruction);
  for I := 0 to Lanes - 1 do begin
    Lane(I);
    Skip := ForwardLong([$0F, $83]);
    Element(RDX);
    if AInstruction.Typ = atV4S then begin
      Memory($F3, [$0F, $10], 0, RBP, FrameOffset(SLOT_VALUES + 1) + Width * I, False);
      Instruction($F3, [$0F, $5A], 0, Host(0), False);
      Memory($F2, [$0F, $11], 0, RAX, 0, False);
    end else begin
      case Width of
        1: Memory(0, [$0F, $BE], RDX, RBP, FrameOffset(SLOT_VALUES + 1) + I, True);
        else Memory(0, [$0F, $BF], RDX, RBP, FrameOffset(SLOT_VALUES + 1) + Width * I, True);
      end;
      Memory(0, [$89], RDX, RAX, 0, True);
    end;
    Load(RAX, Slot(SLOT_ARRAYS + ArrayParam(AInstruction.Rb)), True);
    Land(Skip);
  end;
end;

procedure TTopazAsmX64.SimdEmit(const AInstruction: TTopazAsmInstruction);
var
  Typ: TTopazAsmType;
  Size, Mode: Integer;
  Value: Int64;
  Pattern: UInt32;
  Number: Double;
  Narrow: Single;
  Offset: SizeInt;

  procedure Pair(AFirst, ASecond: Integer);
  begin
    LoadVector(0, AFirst);
    LoadVector(1, ASecond);
  end;

  procedure Plain(AOpcode: Byte);
  begin
    Pair(AInstruction.Ra, AInstruction.Rb);
    Packed_(AOpcode, 0, 1);
    StoreVector(AInstruction.Rd, 0);
  end;

  procedure Sized(const AOpcodes: array of Byte);
  begin
    Plain(AOpcodes[Size]);
  end;

  procedure Extended(AOpcode: Byte);
  begin
    Pair(AInstruction.Ra, AInstruction.Rb);
    Packed38(AOpcode, 0, 1);
    StoreVector(AInstruction.Rd, 0);
  end;

  procedure Single_(AOpcode: Byte);
  begin
    Pair(AInstruction.Ra, AInstruction.Rb);
    Instruction(0, [$0F, AOpcode], 0, Host(1), False);
    StoreVector(AInstruction.Rd, 0);
  end;

  procedure Invert(ARegister: Integer);
  begin
    Packed_($76, 2, 2);
    Packed_($EF, ARegister, 2);
  end;

  procedure UnsignedMax(ADestination, ASource: Integer);
  begin
    case Size of
      0: Packed_($DE, ADestination, ASource);
      1: Packed38($3E, ADestination, ASource);
      else Packed38($3F, ADestination, ASource);
    end;
  end;

  procedure Slot_;
  begin
    Instruction($F3, [$0F, $7F], 0, VectorSlot(SLOT_VALUES), False);
  end;

  function LaneDisplacement(ALane: Integer): SizeInt;
  begin
    Result := FrameOffset(SLOT_VALUES + 1) + ALane * (LaneBits(Typ) div 8);
  end;

begin
  Typ := AInstruction.Typ;
  case Typ of
    atV16B: Size := 0;
    atV8H: Size := 1;
    else Size := 2;
  end;
  case AInstruction.Op of
    aoLdr: SimdLoad(AInstruction);
    aoStr: SimdStore(AInstruction);
    aoMovi: begin
      if Typ = atV4S then begin
        Literal(AInstruction.Rb, atD, Value);
        Number := PDouble(@Value)^;
        Narrow := Number;
        Pattern := PUInt32(@Narrow)^;
      end else begin
        Literal(AInstruction.Rb, atW, Value);
        case Size of
          0: Pattern := UInt32(Value and $FF) * $01010101;
          1: Pattern := UInt32(Value and $FFFF) * $10001;
          else Pattern := UInt32(Value and $FFFFFFFF);
        end;
      end;
      Load(RAX, Constant(Int64(Pattern)), False);
      Instruction($66, [$0F, $6E], 0, Host(RAX), False);
      Shuffle(0, 0, 0);
      StoreVector(AInstruction.Rd, 0);
    end;
    aoDup: begin
      if AInstruction.Ext = 0 then begin
        Load(RAX, IntReg(AInstruction.Ra), False);
        Instruction($66, [$0F, $6E], 0, Host(RAX), False);
        if Size = 0 then
          Packed_($60, 0, 0);
        Packed_($61, 0, 0);
        Shuffle(0, 0, 0);
      end else begin
        LoadVector(0, AInstruction.Ra);
        Shuffle(0, 0, Byte((AInstruction.Ext - 1) * $55));
      end;
      StoreVector(AInstruction.Rd, 0);
    end;
    aoAdd: Sized([$FC, $FD, $FE]);
    aoSub: Sized([$F8, $F9, $FA]);
    aoMul: Plain($D5);
    aoAnd: Plain($DB);
    aoOrr: Plain($EB);
    aoEor: Plain($EF);
    aoSqadd: Sized([$EC, $ED]);
    aoSqsub: Sized([$E8, $E9]);
    aoUqadd: Sized([$DC, $DD]);
    aoUqsub: Sized([$D8, $D9]);
    aoSmin:
      if Size = 0 then
        Extended($38)
      else
        Plain($EA);
    aoSmax:
      if Size = 0 then
        Extended($3C)
      else
        Plain($EE);
    aoUmin:
      case Size of
        0: Plain($DA);
        1: Extended($3A);
        else Extended($3B);
      end;
    aoUmax:
      case Size of
        0: Plain($DE);
        1: Extended($3E);
        else Extended($3F);
      end;
    aoZip1: Sized([$60, $61, $62]);
    aoZip2: Sized([$68, $69, $6A]);
    aoCmeq: Sized([$74, $75, $76]);
    aoCmgt: Sized([$64, $65, $66]);
    aoCmge: begin
      Pair(AInstruction.Rb, AInstruction.Ra);
      Packed_($64 + Size, 0, 1);
      Invert(0);
      StoreVector(AInstruction.Rd, 0);
    end;
    aoCmhs: begin
      Pair(AInstruction.Ra, AInstruction.Rb);
      Packed_($6F, 2, 0);
      UnsignedMax(2, 1);
      Packed_($74 + Size, 0, 2);
      StoreVector(AInstruction.Rd, 0);
    end;
    aoCmhi: begin
      Pair(AInstruction.Rb, AInstruction.Ra);
      Packed_($6F, 2, 0);
      UnsignedMax(2, 1);
      Packed_($74 + Size, 0, 2);
      Invert(0);
      StoreVector(AInstruction.Rd, 0);
    end;
    aoBic: begin
      Pair(AInstruction.Rb, AInstruction.Ra);
      Packed_($DF, 0, 1);
      StoreVector(AInstruction.Rd, 0);
    end;
    aoBsl: begin
      LoadVector(0, AInstruction.Rd);
      LoadVector(1, AInstruction.Ra);
      LoadVector(2, AInstruction.Rb);
      Packed_($DB, 1, 0);
      Packed_($DF, 0, 2);
      Packed_($EB, 0, 1);
      StoreVector(AInstruction.Rd, 0);
    end;
    aoMvn: begin
      LoadVector(0, AInstruction.Ra);
      Packed_($76, 1, 1);
      Packed_($EF, 0, 1);
      StoreVector(AInstruction.Rd, 0);
    end;
    aoNeg: begin
      LoadVector(1, AInstruction.Ra);
      Packed_($EF, 0, 0);
      Packed_($F8 + Size, 0, 1);
      StoreVector(AInstruction.Rd, 0);
    end;
    aoAbs: begin
      LoadVector(1, AInstruction.Ra);
      Packed38($1C + Size, 0, 1);
      StoreVector(AInstruction.Rd, 0);
    end;
    aoLsl, aoLsr, aoAsr: begin
      Literal(AInstruction.Rb, atW, Value);
      LoadVector(0, AInstruction.Ra);
      case AInstruction.Op of
        aoLsl: Mode := 6;
        aoLsr: Mode := 2;
        else Mode := 4;
      end;
      if Typ = atV8H then
        PackedShift($71, Mode, 0, Value)
      else
        PackedShift($72, Mode, 0, Value);
      StoreVector(AInstruction.Rd, 0);
    end;
    aoFadd: Single_($58);
    aoFsub: Single_($5C);
    aoFmul: Single_($59);
    aoFdiv: Single_($5E);
    aoFmin: Single_($5D);
    aoFmax: Single_($5F);
    aoFmadd: begin
      Pair(AInstruction.Ra, AInstruction.Rb);
      Instruction(0, [$0F, $59], 0, Host(1), False);
      LoadVector(1, AInstruction.Ext);
      Instruction(0, [$0F, $58], 0, Host(1), False);
      StoreVector(AInstruction.Rd, 0);
    end;
    aoFsqrt: begin
      LoadVector(1, AInstruction.Ra);
      Instruction(0, [$0F, $51], 0, Host(1), False);
      StoreVector(AInstruction.Rd, 0);
    end;
    aoFrintz, aoFrintm, aoFrintp, aoFrintn: begin
      case AInstruction.Op of
        aoFrintn: Mode := 0;
        aoFrintm: Mode := 1;
        aoFrintp: Mode := 2;
        else Mode := 3;
      end;
      LoadVector(1, AInstruction.Ra);
      Instruction($66, [$0F, $3A, $08], 0, Host(1), False);
      Byte_(Mode or 8);
      StoreVector(AInstruction.Rd, 0);
    end;
    aoFcmeq, aoFcmgt, aoFcmge: begin
      if AInstruction.Op = aoFcmeq then begin
        Pair(AInstruction.Ra, AInstruction.Rb);
        Mode := 0;
      end else begin
        Pair(AInstruction.Rb, AInstruction.Ra);
        if AInstruction.Op = aoFcmgt then
          Mode := 1
        else
          Mode := 2;
      end;
      Instruction(0, [$0F, $C2], 0, Host(1), False);
      Byte_(Mode);
      StoreVector(AInstruction.Rd, 0);
    end;
    aoScvtf: begin
      LoadVector(1, AInstruction.Ra);
      Instruction(0, [$0F, $5B], 0, Host(1), False);
      StoreVector(AInstruction.Rd, 0);
    end;
    aoSxtl, aoUxtl: begin
      LoadVector(0, AInstruction.Ra);
      if Typ = atV2L then begin
        if AInstruction.Op = aoSxtl then
          Packed38($25, 0, 0)
        else
          Packed38($35, 0, 0);
      end else if AInstruction.Op = aoUxtl then begin
        Packed_($EF, 1, 1);
        Packed_($5F + Size, 0, 1);
      end else begin
        Packed_($5F + Size, 0, 0);
        if Typ = atV8H then
          PackedShift($71, 4, 0, 8)
        else
          PackedShift($72, 4, 0, 16);
      end;
      StoreVector(AInstruction.Rd, 0);
    end;
    aoUmov, aoSmov: begin
      LoadVector(0, AInstruction.Ra);
      Slot_;
      Offset := LaneDisplacement(AInstruction.Ext);
      case Size of
        0:
          if AInstruction.Op = aoUmov then
            Memory(0, [$0F, $B6], RAX, RBP, Offset, False)
          else
            Memory(0, [$0F, $BE], RAX, RBP, Offset, False);
        1:
          if AInstruction.Op = aoUmov then
            Memory(0, [$0F, $B7], RAX, RBP, Offset, False)
          else
            Memory(0, [$0F, $BF], RAX, RBP, Offset, False);
        else Memory(0, [$8B], RAX, RBP, Offset, False);
      end;
      Store(IntReg(AInstruction.Rd), RAX, False);
    end;
    aoIns: begin
      Load(RAX, IntReg(AInstruction.Ra), False);
      LoadVector(0, AInstruction.Rd);
      Slot_;
      Offset := LaneDisplacement(AInstruction.Ext);
      case Size of
        0: Memory(0, [$88], RAX, RBP, Offset, False);
        1: Memory($66, [$89], RAX, RBP, Offset, False);
        else Memory(0, [$89], RAX, RBP, Offset, False);
      end;
      Instruction($F3, [$0F, $6F], 0, VectorSlot(SLOT_VALUES), False);
      StoreVector(AInstruction.Rd, 0);
    end;
  end;
end;

procedure TTopazAsmX64.VectorEmit(const AInstruction: TTopazAsmInstruction);
var
  Value: Int64;
begin
  if NewVector(AInstruction) then begin
    SimdEmit(AInstruction);
    exit;
  end;
  case AInstruction.Op of
    aoLdr: LoadElement(AInstruction);
    aoStr: StoreElement(AInstruction);
    aoMovi: begin
      Literal(AInstruction.Rb, LaneType(AInstruction.Typ), Value);
      if AInstruction.Typ = atV4I then begin
        Load(RAX, Constant(Value), False);
        Instruction($66, [$0F, $6E], 0, Host(RAX), False);
        Shuffle(0, 0, 0);
      end else begin
        LoadFloat(0, Constant(Value));
        Packed_($6C, 0, 0);
      end;
      StoreVector(AInstruction.Rd, 0);
    end;
    aoDup: begin
      case AInstruction.Typ of
        atV4I: begin
          Load(RAX, IntReg(AInstruction.Ra), False);
          Instruction($66, [$0F, $6E], 0, Host(RAX), False);
          Shuffle(0, 0, 0);
        end;
        atV2L: begin
          Load(RAX, IntReg(AInstruction.Ra), True);
          Instruction($66, [$0F, $6E], 0, Host(RAX), True);
          Packed_($6C, 0, 0);
        end;
        else begin
          LoadFloat(0, FloatReg(AInstruction.Ra));
          Packed_($6C, 0, 0);
        end;
      end;
      StoreVector(AInstruction.Rd, 0);
    end;
    aoAddv: begin
      LoadVector(0, AInstruction.Ra);
      case AInstruction.Typ of
        atV4I: begin
          Shuffle(1, 0, $4E);
          Packed_($FE, 0, 1);
          Shuffle(1, 0, $B1);
          Packed_($FE, 0, 1);
          Instruction($66, [$0F, $7E], 0, Host(RAX), False);
          Store(IntReg(AInstruction.Rd), RAX, False);
        end;
        atV2L: begin
          Shuffle(1, 0, $4E);
          Packed_($D4, 0, 1);
          Instruction($66, [$0F, $7E], 0, Host(RAX), True);
          Store(IntReg(AInstruction.Rd), RAX, True);
        end;
        else begin
          Packed_($6F, 1, 0);
          Packed_($15, 1, 1);
          Instruction($F2, [$0F, $58], 0, Host(1), False);
          StoreFloat(FloatReg(AInstruction.Rd), 0);
        end;
      end;
    end;
    else VectorArithmetic(AInstruction);
  end;
end;

procedure TTopazAsmX64.Fails;
var
  I: SizeInt;
begin
  if Length(FFails) = 0 then
    exit;
  for I := 0 to High(FFails) do
    Land(FFails[I]);
  Call(@SetNativeIndexError);
  JumpTo(ForwardLong([$E9]), Length(FOwner.FCode));
end;

procedure TTopazAsmX64.Bails;
var
  I, Reference: SizeInt;
begin
  for I := 0 to High(FBails) do
    Land(FBails[I]);
  Bytes([$48, $8B, $05]);
  Reference := FSize;
  Int32_(0);
  Bytes([$48, $85, $C0, $74, $02, $FF, $E0]);
  Bytes([$55, $48, $89, $E5, $48, $83, $EC, $20]);
  Call(@SetNativeNotApplicable);
  Bytes([$31, $C0, $C9, $C3]);
  while FSize and 7 <> 0 do
    Byte_($CC);
  PInt32(@FCode[Reference])^ := FSize - (Reference + 4);
end;

procedure TTopazAsmX64.Preserve(ASave: Boolean);
var
  I, Index: Integer;
  Volatile_: Boolean;

  procedure Visit(AHost: Integer);
  begin
    {$ifdef Windows}
    Volatile_ := AHost in [8..11];
    {$else}
    Volatile_ := AHost in [6..11];
    {$endif}
    if not Volatile_ then
      exit;
    if ASave then
      Store(Slot(SLOT_SAVED + AHost), AHost, True)
    else
      Load(AHost, Slot(SLOT_SAVED + AHost), True);
  end;

begin
  for I := 0 to RegisterCount - 1 do
    if FIntHost[I] >= 0 then
      Visit(FIntHost[I]);
  if FCounter >= 0 then
    Visit(FCounter);
  {$ifndef Windows}
  for I := 0 to RegisterCount - 1 do begin
    Index := FFloatHost[I];
    if Index >= 0 then
      if ASave then
        StoreFloat(Slot(SLOT_FLOATS + I), Index)
      else
        LoadFloat(Index, Slot(SLOT_FLOATS + I));
    Index := FVectorHost[I];
    if Index >= 0 then
      if ASave then
        Instruction($F3, [$0F, $7F], Index, VectorSlot(SLOT_VECTORS + 2 * I), False)
      else
        Instruction($F3, [$0F, $6F], Index, VectorSlot(SLOT_VECTORS + 2 * I), False);
  end;
  {$endif}
end;

procedure TTopazAsmX64.Call(AAddress: Pointer);
begin
  Bytes([$48, $B8]);
  Int64_(Int64(PtrUInt(AAddress)));
  Bytes([$FF, $D0]);
end;

procedure TTopazAsmX64.CallDivision(AAddress: Pointer; AAlwaysFails: Boolean);
begin
  Preserve(True);
  {$ifdef Windows}
  Load(RDX, Host(RCX), True);
  Load(RCX, Host(RAX), True);
  {$else}
  Load(6, Host(RCX), True);
  Load(7, Host(RAX), True);
  {$endif}
  Call(AAddress);
  if AAlwaysFails then begin
    JumpTo(ForwardLong([$E9]), Length(FOwner.FCode));
    exit;
  end;
  Store(Slot(SLOT_SCRATCH), RAX, True);
  Call(@PeekNativeRuntimeError);
  Preserve(False);
  Bytes([$85, $C0]);
  JumpTo(ForwardLong([$0F, $85]), Length(FOwner.FCode));
  Load(RAX, Slot(SLOT_SCRATCH), True);
end;

procedure TTopazAsmX64.Prologue;
var
  I, IntArgument, FloatArgument, Argument: Integer;
  Float_: Boolean;

  procedure SaveRegister(AHost: Integer);
  begin
    Store(Slot(SLOT_SAVED + AHost), AHost, True);
  end;

  procedure SaveFloat(AHost: Integer);
  begin
    Instruction(0, [$0F, $11], AHost,
      Slot(SLOT_XMM + 2 * (AHost - XMM_POOL_FIRST) + 1), False);
  end;

  function ArgumentRegister(APosition, AOrdinal: Integer): Integer;
  begin
    {$ifdef Windows}
    case APosition of
      0: Result := 1;
      1: Result := 2;
      2: Result := 8;
      else Result := 9;
    end;
    {$else}
    case AOrdinal of
      0: Result := 7;
      1: Result := 6;
      2: Result := 2;
      else Result := 1;
    end;
    {$endif}
  end;

var
  Ordinal: Integer;

begin
  Ordinal := 0;
  for I := 0 to High(FOwner.FContext.Params) do begin
    if LowerCase(String(FOwner.FContext.Params[I].TypeName)) = 'double' then
      continue;
    if FElements[I] <> atNone then begin
      Argument := ArgumentRegister(I, Ordinal);
      Memory(0, [$80], 7, Argument, NativeDenseFlagOffset, False);
      Byte_(0);
      AddBail(ForwardLong([$0F, $84]));
      if FWrites then begin
        Memory(0, [$80], 7, Argument, NativeFrozenFlagOffset, False);
        Byte_(0);
        AddBail(ForwardLong([$0F, $85]));
      end;
    end;
    Inc(Ordinal);
  end;
  Bytes([$55, $48, $89, $E5, $48, $81, $EC]);
  Int32_(FRAME_SIZE);
  Bytes([$31, $C0]);
  for I := 0 to SLOT_RIGHT do
    Store(Slot(I), RAX, True);
  if FHasVectors then
    for I := SLOT_VECTORS to SLOT_VECTORS + 2 * RegisterCount - 1 do
      Store(Slot(I), RAX, True);
  if FWrites then
    Store(Slot(SLOT_DIRTY), RAX, True);

  IntArgument := 0;
  FloatArgument := 0;
  Ordinal := 0;
  for I := 0 to High(FOwner.FContext.Params) do begin
    Float_ := LowerCase(String(FOwner.FContext.Params[I].TypeName)) = 'double';
    if Float_ then begin
      {$ifdef Windows}
      Argument := I;
      {$else}
      Argument := FloatArgument;
      {$endif}
      Instruction($F2, [$0F, $11], Argument, Slot(SLOT_FLOATS + FloatArgument), False);
      Inc(FloatArgument);
    end else begin
      Argument := ArgumentRegister(I, Ordinal);
      Inc(Ordinal);
      if FElements[I] <> atNone then
        Store(Slot(SLOT_ARRAYS + I), Argument, True)
      else begin
        Store(Slot(IntArgument), Argument, True);
        Inc(IntArgument);
      end;
    end;
  end;

  for I := 0 to RegisterCount - 1 do
    if FIntHost[I] >= 0 then
      SaveRegister(FIntHost[I]);
  if FCounter >= 0 then
    SaveRegister(FCounter);
  {$ifdef Windows}
  for I := 0 to RegisterCount - 1 do begin
    if FFloatHost[I] >= 0 then
      SaveFloat(FFloatHost[I]);
    if FVectorHost[I] >= 0 then
      SaveFloat(FVectorHost[I]);
  end;
  {$endif}
  for I := 0 to RegisterCount - 1 do
    if FIntHost[I] >= 0 then
      Load(FIntHost[I], Slot(I), True);
  for I := 0 to RegisterCount - 1 do begin
    if FFloatHost[I] >= 0 then
      LoadFloat(FFloatHost[I], Slot(SLOT_FLOATS + I));
    if FVectorHost[I] >= 0 then
      Instruction($F3, [$0F, $6F], FVectorHost[I], VectorSlot(SLOT_VECTORS + 2 * I), False);
  end;
  if FCounter >= 0 then
    Load(FCounter, Constant(POLL_PERIOD), False);
end;

procedure TTopazAsmX64.Epilogue;
var
  I: Integer;
  Name: String;
  Clean: SizeInt;

  procedure RestoreFloat(AHost: Integer);
  begin
    Instruction(0, [$0F, $10], AHost,
      Slot(SLOT_XMM + 2 * (AHost - XMM_POOL_FIRST) + 1), False);
  end;

begin
  Name := LowerCase(String(FOwner.FContext.ReturnType));
  if Name = 'double' then
    LoadFloat(0, FloatReg(0))
  else if Name = 'longinteger' then
    Load(RAX, IntReg(0), True)
  else begin
    Load(RAX, IntReg(0), False);
    Instruction(0, [$63], RAX, Host(RAX), True);
  end;
  if FWrites then begin
    if Name = 'double' then
      StoreFloat(Slot(SLOT_SCRATCH), 0)
    else
      Store(Slot(SLOT_SCRATCH), RAX, True);
    Memory(0, [$80], 7, RBP, FrameOffset(SLOT_DIRTY), False);
    Byte_(0);
    Clean := ForwardLong([$0F, $84]);
    Call(@MarkNativeWritten);
    Land(Clean);
    if Name = 'double' then
      LoadFloat(0, Slot(SLOT_SCRATCH))
    else
      Load(RAX, Slot(SLOT_SCRATCH), True);
  end;
  for I := 0 to RegisterCount - 1 do
    if FIntHost[I] >= 0 then
      Load(FIntHost[I], Slot(SLOT_SAVED + FIntHost[I]), True);
  if FCounter >= 0 then
    Load(FCounter, Slot(SLOT_SAVED + FCounter), True);
  {$ifdef Windows}
  for I := 0 to RegisterCount - 1 do begin
    if FFloatHost[I] >= 0 then
      RestoreFloat(FFloatHost[I]);
    if FVectorHost[I] >= 0 then
      RestoreFloat(FVectorHost[I]);
  end;
  {$endif}
  Bytes([$C9, $C3]);
end;

procedure TTopazAsmX64.Polls;
var
  I: SizeInt;
begin
  for I := 0 to High(FPolls) do begin
    Land(FPolls[I].Position);
    Load(FCounter, Constant(POLL_PERIOD), False);
    Preserve(True);
    {$ifdef Windows}
    Load(RCX, Host(RBP), True);
    {$else}
    Load(7, Host(RBP), True);
    {$endif}
    Call(NativeInterruptHelper);
    Call(@PeekNativeRuntimeError);
    Preserve(False);
    Bytes([$85, $C0]);
    JumpTo(ForwardLong([$0F, $85]), Length(FOwner.FCode));
    Byte_($E9);
    Int32_(FPolls[I].Resume - (FSize + 4));
  end;
end;

procedure TTopazAsmX64.Emit(AIndex: SizeInt);
var
  Instr: TTopazAsmInstruction;
  Target, First, Other: SizeInt;
  Wide: Boolean;
  Value: Int64;
  Depth: Integer;
  Right: TTopazAsmOperand;
  Zero: Double;
begin
  Instr := FOwner.FCode[AIndex];
  Target := AIndex + Instr.Value;
  Wide := Instr.Typ = atX;
  if Instr.Op in [aoBcond, aoCsel] then
    FFlagType := FOwner.FStates[AIndex].FlagType;
  if IsVector(Instr.Typ) or (Instr.Op in [aoLdr, aoStr, aoLen]) then begin
    if IsVector(Instr.Typ) then
      VectorEmit(Instr)
    else case Instr.Op of
      aoLdr: LoadElement(Instr);
      aoStr: StoreElement(Instr);
      else ArrayLength(Instr);
    end;
    FFlagsValid := False;
    exit;
  end;
  case Instr.Op of
    aoNop: ;
    aoRet: JumpTo(ForwardLong([$E9]), Length(FOwner.FCode));
    aoB: JumpTo(ForwardLong([$E9]), Target);
    aoBcond: begin
      Condition(TTopazAsmCond(Instr.Ext), First, Other);
      JumpTo(First, Target);
      JumpTo(Other, Target);
      exit;
    end;
    aoCbz, aoCbnz: begin
      Load(RAX, IntReg(Instr.Rd), Wide);
      Instruction(0, [$85], RAX, Host(RAX), Wide);
      if Instr.Op = aoCbz then
        JumpTo(ForwardLong([$0F, $84]), Target)
      else
        JumpTo(ForwardLong([$0F, $85]), Target);
    end;
    aoCmp, aoFcmp: begin
      FFlagType := Instr.Typ;
      if Instr.Immediate then begin
        Literal(Instr.Rb, Instr.Typ, Value);
        Right := Constant(Value);
      end else if Instr.Typ = atD then
        Right := FloatReg(Instr.Rb)
      else
        Right := IntReg(Instr.Rb);
      if Instr.Typ = atD then begin
        LoadFloat(0, FloatReg(Instr.Ra));
        StoreFloat(Slot(SLOT_LEFT), 0);
        LoadFloat(0, Right);
        StoreFloat(Slot(SLOT_RIGHT), 0);
        FFlagsValid := False;
      end else begin
        Load(RAX, IntReg(Instr.Ra), Wide);
        Store(Slot(SLOT_LEFT), RAX, Wide);
        Load(RCX, Right, Wide);
        Store(Slot(SLOT_RIGHT), RCX, Wide);
        Instruction(0, [$3B], RAX, Host(RCX), Wide);
        FFlagsValid := True;
      end;
      exit;
    end;
    aoCsel: Select(Instr);
    aoMov:
      if Instr.Typ = atD then begin
        if Instr.Immediate then
          LoadFloat(0, Second(Instr))
        else
          LoadFloat(0, FloatReg(Instr.Ra));
        StoreFloat(FloatReg(Instr.Rd), 0);
      end else begin
        if Instr.Immediate then
          Right := Second(Instr)
        else
          Right := IntReg(Instr.Ra);
        if IntReg(Instr.Rd).Kind = okHost then
          Load(IntReg(Instr.Rd).Host, Right, Wide)
        else begin
          Load(RAX, Right, Wide);
          Store(IntReg(Instr.Rd), RAX, Wide);
        end;
      end;
    aoCvt: Convert(Instr);
    aoPush, aoPop: begin
      Depth := Length(FOwner.FStates[AIndex].Stack);
      if Instr.Op = aoPop then
        Dec(Depth);
      if Instr.Typ = atD then begin
        if Instr.Op = aoPush then begin
          LoadFloat(0, FloatReg(Instr.Rd));
          StoreFloat(Slot(SLOT_STACK + Depth), 0);
        end else begin
          LoadFloat(0, Slot(SLOT_STACK + Depth));
          StoreFloat(FloatReg(Instr.Rd), 0);
        end;
      end else if Instr.Op = aoPush then begin
        Load(RAX, IntReg(Instr.Rd), Wide);
        Store(Slot(SLOT_STACK + Depth), RAX, Wide);
      end else begin
        Load(RAX, Slot(SLOT_STACK + Depth), Wide);
        Store(IntReg(Instr.Rd), RAX, Wide);
      end;
    end;
    aoAdd, aoSub, aoMul, aoAnd, aoOrr, aoEor:
      if Instr.Typ = atD then
        FloatBinary(Instr)
      else
        Binary(Instr);
    aoFadd, aoFsub, aoFmul, aoFdiv: FloatBinary(Instr);
    aoSdiv:
      if Instr.Typ = atD then
        FloatBinary(Instr)
      else
        Divide(Instr);
    aoUdiv, aoSrem, aoUrem: Divide(Instr);
    aoLsl, aoLsr, aoAsr, aoRor: Shift(Instr);
    aoSmin, aoSmax, aoUmin, aoUmax, aoFmin, aoFmax: Extremum(Instr);
    aoClz, aoCtz, aoCnt, aoRev: Bits(Instr);
    aoFsqrt: SquareRoot(Instr);
    aoFmadd: begin
      LoadFloat(0, FloatReg(Instr.Ra));
      Instruction($F2, [$0F, $59], 0, FloatReg(Instr.Rb), False);
      Instruction($F2, [$0F, $58], 0, FloatReg(Instr.Ext), False);
      StoreFloat(FloatReg(Instr.Rd), 0);
    end;
    aoInc, aoDec: begin
      Load(RAX, IntReg(Instr.Rd), Wide);
      Apply(Instr.Op, RAX, Constant(1), Wide);
      Store(IntReg(Instr.Rd), RAX, Wide);
    end;
    aoNeg, aoAbs, aoMvn:
      if Instr.Typ = atD then begin
        Zero := 0;
        LoadFloat(0, FloatReg(Instr.Ra));
        LoadFloat(1, Constant(PInt64(@Zero)^));
        First := -1;
        if Instr.Op = aoAbs then begin
          Instruction($66, [$0F, $2E], 1, Host(0), False);
          First := Forward_($76);
        end;
        Instruction($F2, [$0F, $5C], 1, Host(0), False);
        LoadFloat(0, Host(1));
        if First >= 0 then
          LandShort(First);
        StoreFloat(FloatReg(Instr.Rd), 0);
      end else begin
        Load(RAX, IntReg(Instr.Ra), Wide);
        if Instr.Op = aoMvn then
          Instruction(0, [$F7], 2, Host(RAX), Wide)
        else
          Instruction(0, [$F7], 3, Host(RAX), Wide);
        if (Instr.Op = aoAbs) and (Instr.Ra <> ZeroRegister) then
          Instruction(0, [$0F, $48], RAX, IntReg(Instr.Ra), Wide);
        Store(IntReg(Instr.Rd), RAX, Wide);
      end;
    aoSgn: begin
      Load(RAX, IntReg(Instr.Ra), Wide);
      Bytes([$31, $D2, $31, $C9]);
      Instruction(0, [$85], RAX, Host(RAX), Wide);
      Bytes([$0F, $9F, $C2, $0F, $9C, $C1]);
      Instruction(0, [$2B], RDX, Host(RCX), False);
      Instruction(0, [$63], RAX, Host(RDX), True);
      Store(IntReg(Instr.Rd), RAX, Wide);
    end;
  end;
  FFlagsValid := False;
end;
