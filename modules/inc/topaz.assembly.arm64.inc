type
  { TTopazAsmARM64 }

  TTopazAsmARM64 = class(TTopazAsmNative)
  private
  const
    ZR = 31;
    SLOT_SAVED_INT = 68;
    SLOT_SAVED_FLOAT = 100;
    SLOT_STACK = 132;
    SLOT_VECTORS = 164;
    SLOT_VALUES = 228;
    SLOT_OTHERS = 230;
    SLOT_ARRAYS = 232;
    SLOT_DIRTY = 236;
    FRAME_SIZE = 1904;
    FIRST_PRESERVED = 19;
    LAST_PRESERVED = 28;
    LAST_PRESERVED_FLOAT = 15;
    COND_EQ = 0;
    COND_NE = 1;
    COND_HS = 2;
    COND_LO = 3;
    COND_MI = 4;
    COND_HI = 8;
    COND_LS = 9;
    COND_GE = 10;
    COND_LT = 11;
    COND_GT = 12;
    COND_LE = 13;
  private
    procedure Word_(AValue: UInt32);
    function WordAt(APosition: SizeInt): UInt32;
    procedure SetWordAt(APosition: SizeInt; AValue: UInt32);
    procedure Triple(ABase: UInt32; ADestination, ALeft, ARight: Integer; AWide: Boolean);
    procedure Pair(ABase: UInt32; ADestination, ASource: Integer);
    procedure MoveConstant(ARegister: Integer; AValue: Int64; AWide: Boolean);
    procedure MoveRegister(ADestination, ASource: Integer; AWide: Boolean);
    procedure LoadSlot(ARegister, ASlot: Integer);
    procedure StoreSlot(ARegister, ASlot: Integer);
    procedure LoadSlotFloat(ARegister, ASlot: Integer);
    procedure StoreSlotFloat(ARegister, ASlot: Integer);

    function Value(const AOperand: TTopazAsmOperand; AScratch: Integer; AWide: Boolean): Integer;
    function FloatValue(const AOperand: TTopazAsmOperand; AScratch: Integer): Integer;
    function Target(const AOperand: TTopazAsmOperand; AScratch: Integer): Integer;
    procedure Commit(const AOperand: TTopazAsmOperand; ARegister: Integer; AWide: Boolean);
    procedure CommitFloat(const AOperand: TTopazAsmOperand; ARegister: Integer);

    function Forward_(AOpcode: UInt32): SizeInt;
    procedure Land(APosition: SizeInt);
    procedure Back(AOpcode: UInt32; ADestination: SizeInt);

    procedure Preserve(ASave: Boolean);
    procedure Call(AAddress: Pointer);
    procedure CallDivision(AAddress: Pointer; AAlwaysFails: Boolean);

    procedure Binary(const AInstruction: TTopazAsmInstruction);
    procedure FloatBinary(const AInstruction: TTopazAsmInstruction);
    procedure Divide(const AInstruction: TTopazAsmInstruction);
    procedure Extremum(const AInstruction: TTopazAsmInstruction);
    procedure Bits(const AInstruction: TTopazAsmInstruction);
    procedure SquareRoot(const AInstruction: TTopazAsmInstruction);
    procedure Convert(const AInstruction: TTopazAsmInstruction);
    procedure Compare;
    function ConditionCode(ACondition: TTopazAsmCond): Integer;
    procedure Select(const AInstruction: TTopazAsmInstruction);

    procedure LoadSlotVector(ARegister, ASlot: Integer);
    procedure StoreSlotVector(ARegister, ASlot: Integer);
    procedure LoadVector(ADestination, ANumber: Integer);
    function VectorValue(ANumber, AScratch: Integer): Integer;
    procedure CommitVector(ANumber, ARegister: Integer);
    procedure LoadField(ARegister, AObject, AOffset: Integer);
    procedure Address(const AInstruction: TTopazAsmInstruction);
    procedure Wrap(AIndexRegister: Integer);
    procedure Element(AIndexRegister: Integer);
    procedure Lane(ALane: Integer);
    procedure LoadElement(const AInstruction: TTopazAsmInstruction);
    procedure StoreElement(const AInstruction: TTopazAsmInstruction);
    procedure ArrayLength(const AInstruction: TTopazAsmInstruction);
    procedure VectorArithmetic(const AInstruction: TTopazAsmInstruction);
    procedure VectorEmit(const AInstruction: TTopazAsmInstruction);
    procedure SimdLoad(const AInstruction: TTopazAsmInstruction);
    procedure SimdStore(const AInstruction: TTopazAsmInstruction);
    procedure SimdEmit(const AInstruction: TTopazAsmInstruction);
  protected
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

constructor TTopazAsmARM64.Create(AOwner: TTopazAssembly);
begin
  inherited Create(AOwner);
  FIntPool := [19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 12, 13, 14, 15, 4, 5, 6, 7, 8];
  FFloatPool := [8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27,
    28, 29, 30, 31];
end;

procedure TTopazAsmARM64.Word_(AValue: UInt32);
begin
  Int32_(AValue);
end;

function TTopazAsmARM64.WordAt(APosition: SizeInt): UInt32;
begin
  Result := UInt32(FCode[APosition]) or (UInt32(FCode[APosition + 1]) shl 8) or
    (UInt32(FCode[APosition + 2]) shl 16) or (UInt32(FCode[APosition + 3]) shl 24);
end;

procedure TTopazAsmARM64.SetWordAt(APosition: SizeInt; AValue: UInt32);
var
  I: Integer;
begin
  for I := 0 to 3 do
    FCode[APosition + I] := Byte(AValue shr (8 * I));
end;

procedure TTopazAsmARM64.Triple(ABase: UInt32; ADestination, ALeft, ARight: Integer;
  AWide: Boolean);
begin
  if AWide then
    ABase := ABase or $80000000;
  Word_(ABase or (UInt32(ARight) shl 16) or (UInt32(ALeft) shl 5) or UInt32(ADestination));
end;

procedure TTopazAsmARM64.Pair(ABase: UInt32; ADestination, ASource: Integer);
begin
  Word_(ABase or (UInt32(ASource) shl 5) or UInt32(ADestination));
end;

procedure TTopazAsmARM64.MoveConstant(ARegister: Integer; AValue: Int64; AWide: Boolean);
var
  I, Halves: Integer;
  Part: UInt32;
  Base, Keep: UInt32;
begin
  Halves := 2;
  Base := $52800000;
  Keep := $72800000;
  if AWide then begin
    Halves := 4;
    Base := $D2800000;
    Keep := $F2800000;
  end;
  Word_(Base or (UInt32(AValue and $FFFF) shl 5) or UInt32(ARegister));
  for I := 1 to Halves - 1 do begin
    Part := UInt32((AValue shr (I * 16)) and $FFFF);
    if Part <> 0 then
      Word_(Keep or (UInt32(I) shl 21) or (Part shl 5) or UInt32(ARegister));
  end;
end;

procedure TTopazAsmARM64.MoveRegister(ADestination, ASource: Integer; AWide: Boolean);
begin
  if (ADestination <> ASource) or not AWide then
    Triple($2A000000, ADestination, ZR, ASource, AWide);
end;

procedure TTopazAsmARM64.LoadSlot(ARegister, ASlot: Integer);
begin
  Word_($F94003E0 or (UInt32(ASlot) shl 10) or UInt32(ARegister));
end;

procedure TTopazAsmARM64.StoreSlot(ARegister, ASlot: Integer);
begin
  Word_($F90003E0 or (UInt32(ASlot) shl 10) or UInt32(ARegister));
end;

procedure TTopazAsmARM64.LoadSlotFloat(ARegister, ASlot: Integer);
begin
  Word_($FD4003E0 or (UInt32(ASlot) shl 10) or UInt32(ARegister));
end;

procedure TTopazAsmARM64.StoreSlotFloat(ARegister, ASlot: Integer);
begin
  Word_($FD0003E0 or (UInt32(ASlot) shl 10) or UInt32(ARegister));
end;

function TTopazAsmARM64.Value(const AOperand: TTopazAsmOperand; AScratch: Integer;
  AWide: Boolean): Integer;
begin
  Result := AScratch;
  case AOperand.Kind of
    okHost: Result := AOperand.Host;
    okSlot: LoadSlot(AScratch, AOperand.Slot);
    else MoveConstant(AScratch, AOperand.Value, AWide);
  end;
end;

function TTopazAsmARM64.FloatValue(const AOperand: TTopazAsmOperand; AScratch: Integer): Integer;
begin
  Result := AScratch;
  case AOperand.Kind of
    okHost: Result := AOperand.Host;
    okSlot: LoadSlotFloat(AScratch, AOperand.Slot);
    else begin
      MoveConstant(11, AOperand.Value, True);
      Pair($9E670000, AScratch, 11);
    end;
  end;
end;

function TTopazAsmARM64.Target(const AOperand: TTopazAsmOperand; AScratch: Integer): Integer;
begin
  Result := AScratch;
  if AOperand.Kind = okHost then
    Result := AOperand.Host;
end;

procedure TTopazAsmARM64.Commit(const AOperand: TTopazAsmOperand; ARegister: Integer;
  AWide: Boolean);
begin
  if AOperand.Kind = okSlot then
    StoreSlot(ARegister, AOperand.Slot)
  else if AOperand.Host <> ARegister then
    MoveRegister(AOperand.Host, ARegister, AWide);
end;

procedure TTopazAsmARM64.CommitFloat(const AOperand: TTopazAsmOperand; ARegister: Integer);
begin
  if AOperand.Kind = okSlot then
    StoreSlotFloat(ARegister, AOperand.Slot)
  else if AOperand.Host <> ARegister then
    Pair($1E604000, AOperand.Host, ARegister);
end;

function TTopazAsmARM64.Forward_(AOpcode: UInt32): SizeInt;
begin
  Result := FSize;
  Word_(AOpcode);
end;

procedure TTopazAsmARM64.Patch(APosition, ADestination: SizeInt);
var
  Encoding: UInt32;
  Distance: SizeInt;
begin
  Encoding := WordAt(APosition);
  Distance := (ADestination - APosition) div 4;
  if (Encoding and $7C000000) = $14000000 then
    Encoding := Encoding or (UInt32(Distance) and $3FFFFFF)
  else begin
    if (Distance < -262144) or (Distance > 262143) then
      FOwner.Fail(tmARM64NativeBranchIsOutOfRange);
    Encoding := Encoding or ((UInt32(Distance) and $7FFFF) shl 5);
  end;
  SetWordAt(APosition, Encoding);
end;

procedure TTopazAsmARM64.Land(APosition: SizeInt);
begin
  Patch(APosition, FSize);
end;

procedure TTopazAsmARM64.Back(AOpcode: UInt32; ADestination: SizeInt);
var
  Position: SizeInt;
begin
  Position := Forward_(AOpcode);
  Patch(Position, ADestination);
end;

procedure TTopazAsmARM64.LoadSlotVector(ARegister, ASlot: Integer);
begin
  Word_($3DC003E0 or (UInt32(ASlot div 2) shl 10) or UInt32(ARegister));
end;

procedure TTopazAsmARM64.StoreSlotVector(ARegister, ASlot: Integer);
begin
  Word_($3D8003E0 or (UInt32(ASlot div 2) shl 10) or UInt32(ARegister));
end;

procedure TTopazAsmARM64.LoadVector(ADestination, ANumber: Integer);
begin
  if FVectorHost[ANumber] < 0 then
    LoadSlotVector(ADestination, SLOT_VECTORS + 2 * ANumber)
  else if FVectorHost[ANumber] <> ADestination then
    Triple($4EA01C00, ADestination, FVectorHost[ANumber], FVectorHost[ANumber], False);
end;

function TTopazAsmARM64.VectorValue(ANumber, AScratch: Integer): Integer;
begin
  Result := FVectorHost[ANumber];
  if Result >= 0 then
    exit;
  Result := AScratch;
  LoadSlotVector(AScratch, SLOT_VECTORS + 2 * ANumber);
end;

procedure TTopazAsmARM64.CommitVector(ANumber, ARegister: Integer);
begin
  if FVectorHost[ANumber] < 0 then
    StoreSlotVector(ARegister, SLOT_VECTORS + 2 * ANumber)
  else if FVectorHost[ANumber] <> ARegister then
    Triple($4EA01C00, FVectorHost[ANumber], ARegister, ARegister, False);
end;

procedure TTopazAsmARM64.LoadField(ARegister, AObject, AOffset: Integer);
begin
  Pair($F9400000 or (UInt32(AOffset div 8) shl 10), ARegister, AObject);
end;

procedure TTopazAsmARM64.Address(const AInstruction: TTopazAsmInstruction);
var
  Item: TTopazAsmPoolItem;
  Number: Int64;
  From: Integer;
begin
  Item := FOwner.FPool[AInstruction.Rb];
  if Item.Index = ixConstant then begin
    ParseOffset(Item.IndexValue, Number);
    MoveConstant(10, Number, True);
  end else if Item.IndexReg.Typ = atX then
    MoveRegister(10, Value(IntReg(Item.IndexReg.Num), 10, True), True)
  else begin
    From := Value(IntReg(Item.IndexReg.Num), 10, False);
    Pair($93407C00, 10, From);
  end;
  LoadSlot(9, SLOT_ARRAYS + ArrayParam(AInstruction.Rb));
  LoadField(11, 9, NativeDenseCountOffset);
end;

procedure TTopazAsmARM64.Wrap(AIndexRegister: Integer);
begin
  Word_($B6F80040 or UInt32(AIndexRegister));
  Triple($0B000000, AIndexRegister, AIndexRegister, 11, True);
end;

procedure TTopazAsmARM64.Element(AIndexRegister: Integer);
begin
  LoadField(1, 9, NativeDenseDataOffset);
  Triple($0B000C00, 1, 1, AIndexRegister, True);
end;

procedure TTopazAsmARM64.Lane(ALane: Integer);
begin
  Pair($91000000 or (UInt32(ALane) shl 10), 2, 10);
  Wrap(2);
  Triple($6B000000, ZR, 2, 11, True);
end;

procedure TTopazAsmARM64.LoadElement(const AInstruction: TTopazAsmInstruction);
var
  Lanes, I: Integer;
  Done: SizeInt;
  Slow: array[0..1] of SizeInt;
begin
  Address(AInstruction);
  if not IsVector(AInstruction.Typ) then begin
    Wrap(10);
    Triple($6B000000, ZR, 10, 11, True);
    AddFail(Forward_($54000000 or COND_HS));
    Element(10);
    if AInstruction.Typ = atD then begin
      Pair($FD400000, 0, 1);
      CommitFloat(FloatReg(AInstruction.Rd), 0);
    end else begin
      Pair($B9400000, 3, 1);
      Commit(IntReg(AInstruction.Rd), 3, False);
    end;
    exit;
  end;
  Lanes := LaneCount(AInstruction.Typ);
  Triple($6B000000, ZR, 10, 11, True);
  Slow[0] := Forward_($54000000 or COND_HS);
  Pair($91000000 or (UInt32(Lanes - 1) shl 10), 2, 10);
  Triple($6B000000, ZR, 2, 11, True);
  Slow[1] := Forward_($54000000 or COND_HS);
  Element(10);
  Pair($3DC00000, 0, 1);
  if AInstruction.Typ = atV4I then begin
    Pair($3DC00400, 1, 1);
    Triple($4E801800, 0, 0, 1, False);
  end;
  Done := Forward_($14000000);

  Land(Slow[0]);
  Land(Slow[1]);
  for I := 0 to Lanes - 1 do begin
    Lane(I);
    AddFail(Forward_($54000000 or COND_HS));
    Element(2);
    Pair($F9400000, 3, 1);
    if AInstruction.Typ = atV2D then
      StoreSlot(3, SLOT_VALUES + I)
    else
      Word_($B90003E0 or (UInt32(2 * SLOT_VALUES + I) shl 10) or 3);
  end;
  LoadSlotVector(0, SLOT_VALUES);
  Land(Done);
  CommitVector(AInstruction.Rd, 0);
end;

procedure TTopazAsmARM64.StoreElement(const AInstruction: TTopazAsmInstruction);
var
  Lanes, I, From: Integer;
  Skip, Done: SizeInt;
  Slow: array[0..1] of SizeInt;
begin
  MoveConstant(3, 1, False);
  StoreSlot(3, SLOT_DIRTY);
  if not IsVector(AInstruction.Typ) then begin
    Address(AInstruction);
    Wrap(10);
    Triple($6B000000, ZR, 10, 11, True);
    Skip := Forward_($54000000 or COND_HS);
    Element(10);
    if AInstruction.Typ = atD then
      Pair($FD000000, FloatValue(FloatReg(AInstruction.Rd), 0), 1)
    else begin
      From := Value(IntReg(AInstruction.Rd), 3, False);
      Pair($93407C00, 3, From);
      Pair($F9000000, 3, 1);
    end;
    Land(Skip);
    exit;
  end;
  Lanes := LaneCount(AInstruction.Typ);
  LoadVector(0, AInstruction.Rd);
  Address(AInstruction);
  Triple($6B000000, ZR, 10, 11, True);
  Slow[0] := Forward_($54000000 or COND_HS);
  Pair($91000000 or (UInt32(Lanes - 1) shl 10), 2, 10);
  Triple($6B000000, ZR, 2, 11, True);
  Slow[1] := Forward_($54000000 or COND_HS);
  Element(10);
  if AInstruction.Typ = atV2D then
    Pair($3D800000, 0, 1)
  else begin
    Pair($0F20A400, 1, 0);
    Pair($4F20A400, 2, 0);
    Pair($3D800000, 1, 1);
    Pair($3D800400, 2, 1);
  end;
  Done := Forward_($14000000);

  Land(Slow[0]);
  Land(Slow[1]);
  StoreSlotVector(0, SLOT_VALUES);
  for I := 0 to Lanes - 1 do begin
    Lane(I);
    Skip := Forward_($54000000 or COND_HS);
    Element(2);
    if AInstruction.Typ = atV2D then
      LoadSlot(3, SLOT_VALUES + I)
    else
      Word_($B98003E0 or (UInt32(2 * SLOT_VALUES + I) shl 10) or 3);
    Pair($F9000000, 3, 1);
    Land(Skip);
  end;
  Land(Done);
end;

procedure TTopazAsmARM64.ArrayLength(const AInstruction: TTopazAsmInstruction);
begin
  LoadSlot(9, SLOT_ARRAYS + ArrayParam(AInstruction.Rb));
  LoadField(3, 9, NativeDenseCountOffset);
  Commit(IntReg(AInstruction.Rd), 3, AInstruction.Typ = atX);
end;

procedure TTopazAsmARM64.VectorArithmetic(const AInstruction: TTopazAsmInstruction);
var
  Left, Right, I: Integer;
  Typ: TTopazAsmType;
  Base: UInt32;
  Minimum: Boolean;
begin
  Typ := AInstruction.Typ;
  Left := VectorValue(AInstruction.Ra, 0);
  Right := VectorValue(AInstruction.Rb, 1);
  Minimum := AInstruction.Op in [aoSmin, aoFmin];
  if (Typ <> atV4I) and (AInstruction.Op in [aoSmin, aoFmin, aoSmax, aoFmax]) then begin
    if Typ = atV2L then
      Triple($4EE03400, 2, Left, Right, False)
    else if Minimum then
      Triple($6EE0E400, 2, Left, Right, False)
    else
      Triple($6EE0E400, 2, Right, Left, False);
    if (Typ = atV2L) and not Minimum then
      Triple($6E601C00, 2, Left, Right, False)
    else
      Triple($6E601C00, 2, Right, Left, False);
    CommitVector(AInstruction.Rd, 2);
    exit;
  end;
  if (Typ = atV2L) and (AInstruction.Op = aoMul) then begin
    StoreSlotVector(Left, SLOT_VALUES);
    StoreSlotVector(Right, SLOT_OTHERS);
    for I := 0 to 1 do begin
      LoadSlot(3, SLOT_VALUES + I);
      LoadSlot(1, SLOT_OTHERS + I);
      Triple($1B007C00, 3, 3, 1, True);
      StoreSlot(3, SLOT_VALUES + I);
    end;
    LoadSlotVector(2, SLOT_VALUES);
    CommitVector(AInstruction.Rd, 2);
    exit;
  end;
  case AInstruction.Op of
    aoAnd: Base := $4E201C00;
    aoOrr: Base := $4EA01C00;
    aoEor: Base := $6E201C00;
    else
      if Typ = atV2D then
        case AInstruction.Op of
          aoAdd, aoFadd: Base := $4E60D400;
          aoSub, aoFsub: Base := $4EE0D400;
          aoMul, aoFmul, aoFmadd: Base := $6E60DC00;
          else Base := $6E60FC00;
        end
      else if Typ = atV2L then begin
        if AInstruction.Op = aoAdd then
          Base := $4EE08400
        else
          Base := $6EE08400;
      end else
        case AInstruction.Op of
          aoAdd: Base := $4EA08400;
          aoSub: Base := $6EA08400;
          aoMul: Base := $4EA09C00;
          aoSmin: Base := $4EA06C00;
          else Base := $4EA06400;
        end;
  end;
  Triple(Base, 2, Left, Right, False);
  if AInstruction.Op = aoFmadd then
    Triple($4E60D400, 2, 2, VectorValue(AInstruction.Ext, 3), False);
  CommitVector(AInstruction.Rd, 2);
end;

procedure TTopazAsmARM64.SimdLoad(const AInstruction: TTopazAsmInstruction);
var
  Lanes, I: Integer;
begin
  Address(AInstruction);
  Lanes := LaneCount(AInstruction.Typ);
  for I := 0 to Lanes - 1 do begin
    Lane(I);
    AddFail(Forward_($54000000 or COND_HS));
    Element(2);
    case AInstruction.Typ of
      atV4S: begin
        Pair($FD400000, 0, 1);
        Pair($1E624000, 0, 0);
        Word_($BD0003E0 or (UInt32(2 * SLOT_VALUES + I) shl 10));
      end;
      atV8H: begin
        Pair($F9400000, 3, 1);
        Word_($790003E0 or (UInt32(4 * SLOT_VALUES + I) shl 10) or 3);
      end;
      else begin
        Pair($F9400000, 3, 1);
        Word_($390003E0 or (UInt32(8 * SLOT_VALUES + I) shl 10) or 3);
      end;
    end;
  end;
  LoadSlotVector(0, SLOT_VALUES);
  CommitVector(AInstruction.Rd, 0);
end;

procedure TTopazAsmARM64.SimdStore(const AInstruction: TTopazAsmInstruction);
var
  Lanes, I, From: Integer;
  Skip: SizeInt;
begin
  MoveConstant(3, 1, False);
  StoreSlot(3, SLOT_DIRTY);
  Lanes := LaneCount(AInstruction.Typ);
  From := VectorValue(AInstruction.Rd, 0);
  StoreSlotVector(From, SLOT_VALUES);
  Address(AInstruction);
  for I := 0 to Lanes - 1 do begin
    Lane(I);
    Skip := Forward_($54000000 or COND_HS);
    Element(2);
    case AInstruction.Typ of
      atV4S: begin
        Word_($BD4003E0 or (UInt32(2 * SLOT_VALUES + I) shl 10));
        Pair($1E22C000, 0, 0);
        Pair($FD000000, 0, 1);
      end;
      atV8H: begin
        Word_($798003E0 or (UInt32(4 * SLOT_VALUES + I) shl 10) or 3);
        Pair($F9000000, 3, 1);
      end;
      else begin
        Word_($398003E0 or (UInt32(8 * SLOT_VALUES + I) shl 10) or 3);
        Pair($F9000000, 3, 1);
      end;
    end;
    Land(Skip);
  end;
end;

procedure TTopazAsmARM64.SimdEmit(const AInstruction: TTopazAsmInstruction);
var
  Typ: TTopazAsmType;
  Size, Count, Escape, From: Integer;
  SizeBits, Immediate: UInt32;
  Value_: Int64;
  Number: Double;
  Narrow: Single;
  Pattern: UInt32;
  Left, Right: Integer;

  procedure Three(ABase: UInt32; ASized: Boolean);
  begin
    Left := VectorValue(AInstruction.Ra, 0);
    Right := VectorValue(AInstruction.Rb, 1);
    if ASized then
      ABase := ABase or SizeBits;
    Triple(ABase, 2, Left, Right, False);
    CommitVector(AInstruction.Rd, 2);
  end;

  procedure Two(ABase: UInt32; ASized: Boolean);
  begin
    Left := VectorValue(AInstruction.Ra, 0);
    if ASized then
      ABase := ABase or SizeBits;
    Pair(ABase, 2, Left);
    CommitVector(AInstruction.Rd, 2);
  end;

  function LaneCode(ALane: Integer): UInt32;
  begin
    case Size of
      0: Result := UInt32((ALane shl 1) or 1);
      1: Result := UInt32((ALane shl 2) or 2);
      else Result := UInt32((ALane shl 3) or 4);
    end;
  end;

begin
  Typ := AInstruction.Typ;
  case Typ of
    atV16B: Size := 0;
    atV8H: Size := 1;
    else Size := 2;
  end;
  SizeBits := UInt32(Size) shl 22;
  case AInstruction.Op of
    aoLdr: SimdLoad(AInstruction);
    aoStr: SimdStore(AInstruction);
    aoMovi: begin
      if Typ = atV4S then begin
        Literal(AInstruction.Rb, atD, Value_);
        Number := PDouble(@Value_)^;
        Narrow := Number;
        Pattern := PUInt32(@Narrow)^;
      end else begin
        Literal(AInstruction.Rb, atW, Value_);
        case Size of
          0: Pattern := UInt32(Value_ and $FF) * $01010101;
          1: Pattern := UInt32(Value_ and $FFFF) * $10001;
          else Pattern := UInt32(Value_ and $FFFFFFFF);
        end;
      end;
      MoveConstant(3, Int32(Pattern), False);
      Pair($4E040C00, 0, 3);
      CommitVector(AInstruction.Rd, 0);
    end;
    aoDup: begin
      if AInstruction.Ext = 0 then begin
        From := Value(IntReg(AInstruction.Ra), 3, False);
        Pair($4E000C00 or (LaneCode(0) shl 16), 0, From);
        CommitVector(AInstruction.Rd, 0);
      end else begin
        Left := VectorValue(AInstruction.Ra, 0);
        Pair($4E000400 or (LaneCode(AInstruction.Ext - 1) shl 16), 2, Left);
        CommitVector(AInstruction.Rd, 2);
      end;
    end;
    aoAdd: Three($4E208400, True);
    aoSub: Three($6E208400, True);
    aoMul: Three($4E209C00, True);
    aoAnd: Three($4E201C00, False);
    aoOrr: Three($4EA01C00, False);
    aoEor: Three($6E201C00, False);
    aoBic: Three($4E601C00, False);
    aoSqadd: Three($4E200C00, True);
    aoUqadd: Three($6E200C00, True);
    aoSqsub: Three($4E202C00, True);
    aoUqsub: Three($6E202C00, True);
    aoSmax: Three($4E206400, True);
    aoSmin: Three($4E206C00, True);
    aoUmax: Three($6E206400, True);
    aoUmin: Three($6E206C00, True);
    aoCmeq: Three($6E208C00, True);
    aoCmgt: Three($4E203400, True);
    aoCmge: Three($4E203C00, True);
    aoCmhi: Three($6E203400, True);
    aoCmhs: Three($6E203C00, True);
    aoZip1: Three($4E003800, True);
    aoZip2: Three($4E007800, True);
    aoBsl: begin
      Left := VectorValue(AInstruction.Ra, 0);
      Right := VectorValue(AInstruction.Rb, 1);
      LoadVector(2, AInstruction.Rd);
      Triple($6E601C00, 2, Left, Right, False);
      CommitVector(AInstruction.Rd, 2);
    end;
    aoMvn: Two($6E205800, False);
    aoNeg: Two($6E20B800, True);
    aoAbs: Two($4E20B800, True);
    aoLsl, aoLsr, aoAsr: begin
      Literal(AInstruction.Rb, atW, Value_);
      Count := Value_;
      Escape := 8 shl Size;
      Left := VectorValue(AInstruction.Ra, 0);
      if (Count = 0) and (AInstruction.Op <> aoLsl) then
        Triple($4EA01C00, 2, Left, Left, False)
      else begin
        case AInstruction.Op of
          aoLsl: begin
            Immediate := UInt32(Escape + Count);
            Pair($4F005400 or (Immediate shl 16), 2, Left);
          end;
          aoLsr: begin
            Immediate := UInt32(2 * Escape - Count);
            Pair($6F000400 or (Immediate shl 16), 2, Left);
          end;
          else begin
            Immediate := UInt32(2 * Escape - Count);
            Pair($4F000400 or (Immediate shl 16), 2, Left);
          end;
        end;
      end;
      CommitVector(AInstruction.Rd, 2);
    end;
    aoFadd: Three($4E20D400, False);
    aoFsub: Three($4EA0D400, False);
    aoFmul: Three($6E20DC00, False);
    aoFdiv: Three($6E20FC00, False);
    aoFmin: begin
      Left := VectorValue(AInstruction.Ra, 0);
      Right := VectorValue(AInstruction.Rb, 1);
      Triple($6EA0E400, 2, Left, Right, False);
      Triple($6E601C00, 2, Right, Left, False);
      CommitVector(AInstruction.Rd, 2);
    end;
    aoFmax: begin
      Left := VectorValue(AInstruction.Ra, 0);
      Right := VectorValue(AInstruction.Rb, 1);
      Triple($6EA0E400, 2, Right, Left, False);
      Triple($6E601C00, 2, Right, Left, False);
      CommitVector(AInstruction.Rd, 2);
    end;
    aoFmadd: begin
      Left := VectorValue(AInstruction.Ra, 0);
      Right := VectorValue(AInstruction.Rb, 1);
      Triple($6E20DC00, 2, Left, Right, False);
      Triple($4E20D400, 2, 2, VectorValue(AInstruction.Ext, 3), False);
      CommitVector(AInstruction.Rd, 2);
    end;
    aoFsqrt: Two($6EA1F800, False);
    aoFrintn: Two($4E218800, False);
    aoFrintm: Two($4E219800, False);
    aoFrintp: Two($4EA18800, False);
    aoFrintz: Two($4EA19800, False);
    aoFcmeq: Three($4E20E400, False);
    aoFcmge: Three($6E20E400, False);
    aoFcmgt: Three($6EA0E400, False);
    aoScvtf: Two($4E21D800, False);
    aoSxtl, aoUxtl: begin
      case Typ of
        atV8H: Immediate := $0F08A400;
        atV4I: Immediate := $0F10A400;
        else Immediate := $0F20A400;
      end;
      if AInstruction.Op = aoUxtl then
        Immediate := Immediate or $20000000;
      Left := VectorValue(AInstruction.Ra, 0);
      Pair(Immediate, 2, Left);
      CommitVector(AInstruction.Rd, 2);
    end;
    aoUmov, aoSmov: begin
      Left := VectorValue(AInstruction.Ra, 0);
      if (AInstruction.Op = aoSmov) and (Size < 2) then
        Pair($0E002C00 or (LaneCode(AInstruction.Ext) shl 16), 3, Left)
      else
        Pair($0E003C00 or (LaneCode(AInstruction.Ext) shl 16), 3, Left);
      Commit(IntReg(AInstruction.Rd), 3, False);
    end;
    aoIns: begin
      LoadVector(2, AInstruction.Rd);
      From := Value(IntReg(AInstruction.Ra), 3, False);
      Pair($4E001C00 or (LaneCode(AInstruction.Ext) shl 16), 2, From);
      CommitVector(AInstruction.Rd, 2);
    end;
  end;
end;

procedure TTopazAsmARM64.VectorEmit(const AInstruction: TTopazAsmInstruction);
var
  Number: Int64;
  From: Integer;
begin
  if NewVector(AInstruction) then begin
    SimdEmit(AInstruction);
    exit;
  end;
  case AInstruction.Op of
    aoLdr: LoadElement(AInstruction);
    aoStr: StoreElement(AInstruction);
    aoMovi: begin
      Literal(AInstruction.Rb, LaneType(AInstruction.Typ), Number);
      if AInstruction.Typ = atV4I then begin
        MoveConstant(3, Number, False);
        Pair($4E040C00, 0, 3);
      end else begin
        MoveConstant(3, Number, True);
        Pair($4E080C00, 0, 3);
      end;
      CommitVector(AInstruction.Rd, 0);
    end;
    aoDup: begin
      case AInstruction.Typ of
        atV4I: begin
          From := Value(IntReg(AInstruction.Ra), 3, False);
          Pair($4E040C00, 0, From);
        end;
        atV2L: begin
          From := Value(IntReg(AInstruction.Ra), 3, True);
          Pair($4E080C00, 0, From);
        end;
        else begin
          From := FloatValue(FloatReg(AInstruction.Ra), 1);
          Pair($4E080400, 0, From);
        end;
      end;
      CommitVector(AInstruction.Rd, 0);
    end;
    aoAddv: begin
      From := VectorValue(AInstruction.Ra, 1);
      case AInstruction.Typ of
        atV4I: begin
          Pair($4EB1B800, 0, From);
          Pair($1E260000, 3, 0);
          Commit(IntReg(AInstruction.Rd), 3, False);
        end;
        atV2L: begin
          Pair($5EF1B800, 0, From);
          Pair($9E660000, 3, 0);
          Commit(IntReg(AInstruction.Rd), 3, True);
        end;
        else begin
          Pair($7E70D800, 0, From);
          CommitFloat(FloatReg(AInstruction.Rd), 0);
        end;
      end;
    end;
    else VectorArithmetic(AInstruction);
  end;
end;

procedure TTopazAsmARM64.Fails;
var
  I: SizeInt;
begin
  if Length(FFails) = 0 then
    exit;
  for I := 0 to High(FFails) do
    Land(FFails[I]);
  Call(@SetNativeIndexError);
  JumpTo(Forward_($14000000), Length(FOwner.FCode));
end;

procedure TTopazAsmARM64.Bails;
var
  I, Reference: SizeInt;
begin
  for I := 0 to High(FBails) do
    Land(FBails[I]);
  Reference := FSize;
  Word_($58000010);
  Word_($B4000050);
  Word_($D61F0200);
  Word_($A9BF7BFD);
  Call(@SetNativeNotApplicable);
  Word_($AA1F03E0);
  Word_($A8C17BFD);
  Word_($D65F03C0);
  while FSize and 7 <> 0 do
    Word_($D503201F);
  SetWordAt(Reference, $58000010 or (UInt32((FSize - Reference) div 4) shl 5));
end;

procedure TTopazAsmARM64.Preserve(ASave: Boolean);
var
  I, Index: Integer;

  procedure Visit(AHost: Integer);
  begin
    if (AHost >= FIRST_PRESERVED) and (AHost <= LAST_PRESERVED) then
      exit;
    if ASave then
      StoreSlot(AHost, SLOT_SAVED_INT + AHost)
    else
      LoadSlot(AHost, SLOT_SAVED_INT + AHost);
  end;

begin
  for I := 0 to RegisterCount - 1 do
    if FIntHost[I] >= 0 then
      Visit(FIntHost[I]);
  if FCounter >= 0 then
    Visit(FCounter);
  for I := 0 to RegisterCount - 1 do begin
    Index := FFloatHost[I];
    if Index > LAST_PRESERVED_FLOAT then
      if ASave then
        StoreSlotFloat(Index, SLOT_FLOATS + I)
      else
        LoadSlotFloat(Index, SLOT_FLOATS + I);
    Index := FVectorHost[I];
    if Index >= 0 then
      if ASave then
        StoreSlotVector(Index, SLOT_VECTORS + 2 * I)
      else
        LoadSlotVector(Index, SLOT_VECTORS + 2 * I);
  end;
end;

procedure TTopazAsmARM64.Call(AAddress: Pointer);
begin
  MoveConstant(16, Int64(PtrUInt(AAddress)), True);
  Word_($D63F0200);
end;

procedure TTopazAsmARM64.CallDivision(AAddress: Pointer; AAlwaysFails: Boolean);
var
  Fine: SizeInt;
begin
  Preserve(True);
  MoveRegister(0, 9, True);
  MoveRegister(1, 10, True);
  Call(AAddress);
  if AAlwaysFails then begin
    JumpTo(Forward_($14000000), Length(FOwner.FCode));
    exit;
  end;
  StoreSlot(0, SLOT_SCRATCH);
  Call(@PeekNativeRuntimeError);
  Preserve(False);
  Fine := Forward_($34000000);
  JumpTo(Forward_($14000000), Length(FOwner.FCode));
  Land(Fine);
  LoadSlot(9, SLOT_SCRATCH);
end;

procedure TTopazAsmARM64.Binary(const AInstruction: TTopazAsmInstruction);
var
  Destination, Left, Right: Integer;
  Wide: Boolean;
  Base: UInt32;
begin
  Wide := AInstruction.Typ = atX;
  Left := Value(IntReg(AInstruction.Ra), 9, Wide);
  Right := Value(Second(AInstruction), 10, Wide);
  case AInstruction.Op of
    aoAdd: Base := $0B000000;
    aoSub: Base := $4B000000;
    aoMul: Base := $1B007C00;
    aoAnd: Base := $0A000000;
    aoOrr: Base := $2A000000;
    aoEor: Base := $4A000000;
    aoLsl: Base := $1AC02000;
    aoLsr: Base := $1AC02400;
    aoAsr: Base := $1AC02800;
    else Base := $1AC02C00;
  end;
  Destination := Target(IntReg(AInstruction.Rd), 9);
  Triple(Base, Destination, Left, Right, Wide);
  Commit(IntReg(AInstruction.Rd), Destination, Wide);
end;

procedure TTopazAsmARM64.FloatBinary(const AInstruction: TTopazAsmInstruction);
var
  Destination, Left, Right: Integer;
  Base: UInt32;
begin
  Left := FloatValue(FloatReg(AInstruction.Ra), 0);
  Right := FloatValue(Second(AInstruction), 1);
  case AInstruction.Op of
    aoAdd, aoFadd: Base := $1E602800;
    aoSub, aoFsub: Base := $1E603800;
    aoMul, aoFmul: Base := $1E600800;
    else Base := $1E601800;
  end;
  Destination := Target(FloatReg(AInstruction.Rd), 0);
  Triple(Base, Destination, Left, Right, False);
  CommitFloat(FloatReg(AInstruction.Rd), Destination);
end;

procedure TTopazAsmARM64.Divide(const AInstruction: TTopazAsmInstruction);
var
  Wide, Signed, Remainder: Boolean;
  Zero, Special, Done, Finished: SizeInt;
  Helper: Pointer;
  Divisor: Integer;
begin
  Wide := AInstruction.Typ = atX;
  Signed := AInstruction.Op in [aoSdiv, aoSrem];
  Remainder := AInstruction.Op in [aoSrem, aoUrem];
  Divisor := Value(Second(AInstruction), 10, Wide);
  MoveRegister(10, Divisor, True);
  MoveRegister(9, Value(IntReg(AInstruction.Ra), 9, Wide), True);
  Zero := Forward_($34000000 or (UInt32(Ord(Wide)) shl 31) or 10);
  Special := -1;
  if Signed and Wide then begin
    Word_($B100055F);
    Special := Forward_($54000000 or COND_EQ);
  end;
  if Signed then
    Triple($1AC00C00, 11, 9, 10, Wide)
  else
    Triple($1AC00800, 11, 9, 10, Wide);
  if Remainder then
    Triple($1B008000 or (9 shl 10), 9, 11, 10, Wide)
  else
    MoveRegister(9, 11, Wide);
  Done := Forward_($14000000);

  Land(Zero);
  if Special >= 0 then
    Land(Special);
  if Signed then begin
    if not Wide then begin
      Pair($93407C00, 9, 9);
      Pair($93407C00, 10, 10);
    end;
    if Remainder then
      Helper := @NativeIntegerModulo
    else
      Helper := @NativeIntegerDivide;
    CallDivision(Helper, False);
    Finished := Forward_($14000000);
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
  Commit(IntReg(AInstruction.Rd), 9, Wide);
end;

procedure TTopazAsmARM64.Extremum(const AInstruction: TTopazAsmInstruction);
var
  Destination, Left, Right, Code: Integer;
  Wide: Boolean;
begin
  if AInstruction.Typ = atD then begin
    Left := FloatValue(FloatReg(AInstruction.Ra), 0);
    Right := FloatValue(Second(AInstruction), 1);
    Code := COND_GT;
    if AInstruction.Op in [aoSmin, aoFmin] then
      Code := COND_MI;
    Triple($1E602000, 0, Right, Left, False);
    Destination := Target(FloatReg(AInstruction.Rd), 0);
    Triple($1E600C00 or (UInt32(Code) shl 12), Destination, Right, Left, False);
    CommitFloat(FloatReg(AInstruction.Rd), Destination);
    exit;
  end;
  Wide := AInstruction.Typ = atX;
  Left := Value(IntReg(AInstruction.Ra), 9, Wide);
  Right := Value(Second(AInstruction), 10, Wide);
  case AInstruction.Op of
    aoSmin, aoFmin: Code := COND_GT;
    aoSmax, aoFmax: Code := COND_LT;
    aoUmin: Code := COND_HI;
    else Code := COND_LO;
  end;
  Triple($6B000000, ZR, Left, Right, Wide);
  Destination := Target(IntReg(AInstruction.Rd), 9);
  Triple($1A800000 or (UInt32(Code) shl 12), Destination, Right, Left, Wide);
  Commit(IntReg(AInstruction.Rd), Destination, Wide);
end;

procedure TTopazAsmARM64.Bits(const AInstruction: TTopazAsmInstruction);
var
  Wide: Boolean;
  Source, Destination: Integer;
  Loop, Done: SizeInt;
  Sf: UInt32;
begin
  Wide := AInstruction.Typ = atX;
  Sf := UInt32(Ord(Wide)) shl 31;
  Source := Value(IntReg(AInstruction.Ra), 9, Wide);
  Destination := Target(IntReg(AInstruction.Rd), 9);
  case AInstruction.Op of
    aoClz: Pair($5AC01000 or Sf, Destination, Source);
    aoCtz: begin
      Pair($5AC00000 or Sf, 10, Source);
      Pair($5AC01000 or Sf, Destination, 10);
    end;
    aoRev:
      if Wide then
        Pair($DAC00C00, Destination, Source)
      else
        Pair($5AC00800, Destination, Source);
    else begin
      MoveRegister(9, Source, True);
      MoveConstant(11, 0, False);
      Loop := FSize;
      Done := Forward_($34000000 or Sf or 9);
      Pair($51000000 or Sf or (1 shl 10), 10, 9);
      Triple($0A000000, 9, 9, 10, Wide);
      Pair($11000000 or (1 shl 10), 11, 11);
      Back($14000000, Loop);
      Land(Done);
      MoveRegister(Destination, 11, True);
    end;
  end;
  Commit(IntReg(AInstruction.Rd), Destination, Wide);
end;

procedure TTopazAsmARM64.SquareRoot(const AInstruction: TTopazAsmInstruction);
var
  Half, One: Double;
  Trivial, Infinite, Loop, Unordered, Equal: SizeInt;
begin
  Half := 0.5;
  One := 1;
  CommitFloat(Host(3), FloatValue(FloatReg(AInstruction.Ra), 3));
  Pair($1E604000, 0, 3);
  Pair($9E670000, 1, ZR);
  Triple($1E602000, 0, 0, 1, False);
  Trivial := Forward_($54000000 or COND_LS);
  Unordered := Forward_($54000000 or 6);
  MoveConstant(11, PInt64(@Half)^, True);
  Pair($9E670000, 2, 11);
  Triple($1E600800, 2, 2, 0, False);
  Triple($1E602000, 0, 2, 0, False);
  Infinite := Forward_($54000000 or COND_EQ);
  MoveConstant(11, PInt64(@One)^, True);
  Pair($9E670000, 2, 11);
  Triple($1E602000, 0, 0, 2, False);
  Triple($1E600C00 or (UInt32(COND_MI) shl 12), 0, 2, 0, False);
  MoveConstant(11, PInt64(@Half)^, True);
  Pair($9E670000, 2, 11);
  Loop := FSize;
  Triple($1E602000, 0, 0, 1, False);
  Equal := Forward_($54000000 or COND_EQ);
  Pair($1E604000, 1, 0);
  Triple($1E601800, 4, 3, 0, False);
  Triple($1E602800, 4, 4, 0, False);
  Triple($1E600800, 4, 4, 2, False);
  Pair($1E604000, 0, 4);
  Triple($1E602000, 0, 0, 1, False);
  Triple($1E600C00 or (UInt32(COND_GE) shl 12), 0, 1, 0, False);
  Back($14000000, Loop);
  Land(Trivial);
  Land(Unordered);
  Land(Infinite);
  Land(Equal);
  CommitFloat(FloatReg(AInstruction.Rd), 0);
end;

procedure TTopazAsmARM64.Convert(const AInstruction: TTopazAsmInstruction);
var
  Source: TTopazAsmType;
  From, Destination: Integer;
  Wide: Boolean;
begin
  Source := TTopazAsmType(AInstruction.Ext);
  if AInstruction.Typ = atD then begin
    Destination := Target(FloatReg(AInstruction.Rd), 0);
    if Source = atD then
      Pair($1E604000, Destination, FloatValue(FloatReg(AInstruction.Ra), 0))
    else begin
      From := Value(IntReg(AInstruction.Ra), 9, Source = atX);
      if Source = atX then
        Pair($9E620000, Destination, From)
      else
        Pair($1E620000, Destination, From);
    end;
    CommitFloat(FloatReg(AInstruction.Rd), Destination);
    exit;
  end;
  Wide := AInstruction.Typ = atX;
  Destination := Target(IntReg(AInstruction.Rd), 9);
  if Source = atD then
    Pair($9E780000, Destination, FloatValue(FloatReg(AInstruction.Ra), 0))
  else begin
    From := Value(IntReg(AInstruction.Ra), 9, Source = atX);
    if (Source = atW) and Wide then
      Pair($93407C00, Destination, From)
    else
      MoveRegister(Destination, From, Wide);
  end;
  Commit(IntReg(AInstruction.Rd), Destination, Wide);
end;

procedure TTopazAsmARM64.Compare;
begin
  if FFlagType = atD then begin
    LoadSlotFloat(0, SLOT_LEFT);
    LoadSlotFloat(1, SLOT_RIGHT);
    Triple($1E602000, 0, 0, 1, False);
  end else if not FFlagsValid then begin
    LoadSlot(9, SLOT_LEFT);
    LoadSlot(10, SLOT_RIGHT);
    Triple($6B000000, ZR, 9, 10, FFlagType = atX);
  end;
  FFlagsValid := True;
end;

function TTopazAsmARM64.ConditionCode(ACondition: TTopazAsmCond): Integer;
const
  Integers: array[TTopazAsmCond] of Integer = (COND_EQ, COND_NE, COND_LT, COND_LE, COND_GT,
    COND_GE, COND_LO, COND_LS, COND_HI, COND_HS, 0);
  Floats: array[TTopazAsmCond] of Integer = (COND_EQ, COND_NE, COND_MI, COND_LS, COND_GT,
    COND_GE, COND_MI, COND_LS, COND_GT, COND_GE, 0);
begin
  if FFlagType = atD then
    Result := Floats[ACondition]
  else
    Result := Integers[ACondition];
end;

procedure TTopazAsmARM64.Select(const AInstruction: TTopazAsmInstruction);
var
  Destination, Left, Right, Code: Integer;
  Wide: Boolean;
begin
  Compare;
  Code := ConditionCode(TTopazAsmCond(AInstruction.Ext));
  if AInstruction.Typ = atD then begin
    Left := FloatValue(FloatReg(AInstruction.Ra), 0);
    Right := FloatValue(FloatReg(AInstruction.Rb), 1);
    Destination := Target(FloatReg(AInstruction.Rd), 0);
    Triple($1E600C00 or (UInt32(Code) shl 12), Destination, Left, Right, False);
    CommitFloat(FloatReg(AInstruction.Rd), Destination);
  end else begin
    Wide := AInstruction.Typ = atX;
    Left := Value(IntReg(AInstruction.Ra), 9, Wide);
    Right := Value(IntReg(AInstruction.Rb), 10, Wide);
    Destination := Target(IntReg(AInstruction.Rd), 9);
    Triple($1A800000 or (UInt32(Code) shl 12), Destination, Left, Right, Wide);
    Commit(IntReg(AInstruction.Rd), Destination, Wide);
  end;
end;

procedure TTopazAsmARM64.Prologue;
var
  I, IntArgument, FloatArgument, IntSlot: Integer;

  procedure SaveFloat(AHost: Integer);
  begin
    if (AHost >= 0) and (AHost <= LAST_PRESERVED_FLOAT) then
      StoreSlotFloat(AHost, SLOT_SAVED_FLOAT + AHost);
  end;

begin
  IntArgument := 0;
  for I := 0 to High(FOwner.FContext.Params) do begin
    if LowerCase(String(FOwner.FContext.Params[I].TypeName)) = 'double' then
      continue;
    if FElements[I] <> atNone then begin
      Pair($39400000 or (UInt32(NativeDenseFlagOffset) shl 10), 9, IntArgument);
      AddBail(Forward_($34000009));
      if FWrites then begin
        Pair($39400000 or (UInt32(NativeFrozenFlagOffset) shl 10), 9, IntArgument);
        AddBail(Forward_($35000009));
      end;
    end;
    Inc(IntArgument);
  end;
  Word_($A9BF7BFD);
  Word_($910003FD);
  Word_($D10003FF or (UInt32(FRAME_SIZE) shl 10));
  for I := 0 to SLOT_RIGHT do
    StoreSlot(ZR, I);
  if FHasVectors then
    for I := SLOT_VECTORS to SLOT_VECTORS + 2 * RegisterCount - 1 do
      StoreSlot(ZR, I);
  if FWrites then
    StoreSlot(ZR, SLOT_DIRTY);

  IntArgument := 0;
  IntSlot := 0;
  FloatArgument := 0;
  for I := 0 to High(FOwner.FContext.Params) do
    if LowerCase(String(FOwner.FContext.Params[I].TypeName)) = 'double' then begin
      StoreSlotFloat(FloatArgument, SLOT_FLOATS + FloatArgument);
      Inc(FloatArgument);
    end else begin
      if FElements[I] <> atNone then
        StoreSlot(IntArgument, SLOT_ARRAYS + I)
      else begin
        StoreSlot(IntArgument, IntSlot);
        Inc(IntSlot);
      end;
      Inc(IntArgument);
    end;

  for I := 0 to RegisterCount - 1 do
    if (FIntHost[I] >= FIRST_PRESERVED) and (FIntHost[I] <= LAST_PRESERVED) then
      StoreSlot(FIntHost[I], SLOT_SAVED_INT + FIntHost[I]);
  if FCounter >= 0 then
    StoreSlot(FCounter, SLOT_SAVED_INT + FCounter);
  for I := 0 to RegisterCount - 1 do begin
    SaveFloat(FFloatHost[I]);
    SaveFloat(FVectorHost[I]);
  end;
  for I := 0 to RegisterCount - 1 do
    if FIntHost[I] >= 0 then
      LoadSlot(FIntHost[I], I);
  for I := 0 to RegisterCount - 1 do begin
    if FFloatHost[I] >= 0 then
      LoadSlotFloat(FFloatHost[I], SLOT_FLOATS + I);
    if FVectorHost[I] >= 0 then
      LoadSlotVector(FVectorHost[I], SLOT_VECTORS + 2 * I);
  end;
  if FCounter >= 0 then
    MoveConstant(FCounter, POLL_PERIOD, False);
end;

procedure TTopazAsmARM64.Epilogue;
var
  I, From: Integer;
  Name: String;
  Clean: SizeInt;

  procedure RestoreFloat(AHost: Integer);
  begin
    if (AHost >= 0) and (AHost <= LAST_PRESERVED_FLOAT) then
      LoadSlotFloat(AHost, SLOT_SAVED_FLOAT + AHost);
  end;

begin
  Name := LowerCase(String(FOwner.FContext.ReturnType));
  if Name = 'double' then begin
    From := FloatValue(FloatReg(0), 0);
    if From <> 0 then
      Pair($1E604000, 0, From);
  end else begin
    From := Value(IntReg(0), 0, True);
    if Name = 'longinteger' then
      MoveRegister(0, From, True)
    else
      Pair($93407C00, 0, From);
  end;
  if FWrites then begin
    if Name = 'double' then
      StoreSlotFloat(0, SLOT_SCRATCH)
    else
      StoreSlot(0, SLOT_SCRATCH);
    LoadSlot(9, SLOT_DIRTY);
    Clean := Forward_($B4000009);
    Call(@MarkNativeWritten);
    Land(Clean);
    if Name = 'double' then
      LoadSlotFloat(0, SLOT_SCRATCH)
    else
      LoadSlot(0, SLOT_SCRATCH);
  end;
  for I := 0 to RegisterCount - 1 do
    if (FIntHost[I] >= FIRST_PRESERVED) and (FIntHost[I] <= LAST_PRESERVED) then
      LoadSlot(FIntHost[I], SLOT_SAVED_INT + FIntHost[I]);
  if FCounter >= 0 then
    LoadSlot(FCounter, SLOT_SAVED_INT + FCounter);
  for I := 0 to RegisterCount - 1 do begin
    RestoreFloat(FFloatHost[I]);
    RestoreFloat(FVectorHost[I]);
  end;
  Word_($910003FF or (UInt32(FRAME_SIZE) shl 10));
  Word_($A8C17BFD);
  Word_($D65F03C0);
end;

procedure TTopazAsmARM64.PollCheck;
var
  Count: SizeInt;
begin
  Pair($71000000 or (1 shl 10), FCounter, FCounter);
  Count := Length(FPolls);
  SetLength(FPolls, Count + 1);
  FPolls[Count].Position := Forward_($54000000 or COND_EQ);
  FPolls[Count].Resume := FSize;
end;

procedure TTopazAsmARM64.Polls;
var
  I, Fine: SizeInt;
begin
  for I := 0 to High(FPolls) do begin
    Land(FPolls[I].Position);
    MoveConstant(FCounter, POLL_PERIOD, False);
    Preserve(True);
    Word_($910003E0);
    Call(NativeInterruptHelper);
    Call(@PeekNativeRuntimeError);
    Preserve(False);
    Fine := Forward_($34000000);
    JumpTo(Forward_($14000000), Length(FOwner.FCode));
    Land(Fine);
    Back($14000000, FPolls[I].Resume);
  end;
end;

procedure TTopazAsmARM64.Emit(AIndex: SizeInt);
var
  Instr: TTopazAsmInstruction;
  Destination, From, Left, Right, Depth: Integer;
  Jump: SizeInt;
  Wide: Boolean;
  Number: Int64;
  Other: TTopazAsmOperand;
begin
  Instr := FOwner.FCode[AIndex];
  Jump := AIndex + Instr.Value;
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
    aoRet: JumpTo(Forward_($14000000), Length(FOwner.FCode));
    aoB: JumpTo(Forward_($14000000), Jump);
    aoBcond: begin
      Compare;
      JumpTo(Forward_($54000000 or UInt32(ConditionCode(TTopazAsmCond(Instr.Ext)))), Jump);
      exit;
    end;
    aoCbz, aoCbnz: begin
      From := Value(IntReg(Instr.Rd), 9, Wide);
      if Instr.Op = aoCbz then
        JumpTo(Forward_($34000000 or (UInt32(Ord(Wide)) shl 31) or UInt32(From)), Jump)
      else
        JumpTo(Forward_($35000000 or (UInt32(Ord(Wide)) shl 31) or UInt32(From)), Jump);
    end;
    aoCmp, aoFcmp: begin
      FFlagType := Instr.Typ;
      if Instr.Immediate then begin
        Literal(Instr.Rb, Instr.Typ, Number);
        Other := Constant(Number);
      end else if Instr.Typ = atD then
        Other := FloatReg(Instr.Rb)
      else
        Other := IntReg(Instr.Rb);
      if Instr.Typ = atD then begin
        Left := FloatValue(FloatReg(Instr.Ra), 0);
        StoreSlotFloat(Left, SLOT_LEFT);
        Right := FloatValue(Other, 1);
        StoreSlotFloat(Right, SLOT_RIGHT);
        FFlagsValid := False;
      end else begin
        Left := Value(IntReg(Instr.Ra), 9, Wide);
        StoreSlot(Left, SLOT_LEFT);
        Right := Value(Other, 10, Wide);
        StoreSlot(Right, SLOT_RIGHT);
        Triple($6B000000, ZR, Left, Right, Wide);
        FFlagsValid := True;
      end;
      exit;
    end;
    aoCsel: Select(Instr);
    aoMov:
      if Instr.Typ = atD then begin
        if Instr.Immediate then
          From := FloatValue(Second(Instr), 0)
        else
          From := FloatValue(FloatReg(Instr.Ra), 0);
        CommitFloat(FloatReg(Instr.Rd), From);
      end else begin
        if Instr.Immediate then
          Other := Second(Instr)
        else
          Other := IntReg(Instr.Ra);
        Destination := Target(IntReg(Instr.Rd), 9);
        From := Value(Other, Destination, Wide);
        Commit(IntReg(Instr.Rd), From, Wide);
      end;
    aoCvt: Convert(Instr);
    aoPush, aoPop: begin
      Depth := Length(FOwner.FStates[AIndex].Stack);
      if Instr.Op = aoPop then
        Dec(Depth);
      if Instr.Typ = atD then begin
        if Instr.Op = aoPush then
          StoreSlotFloat(FloatValue(FloatReg(Instr.Rd), 0), SLOT_STACK + Depth)
        else begin
          LoadSlotFloat(0, SLOT_STACK + Depth);
          CommitFloat(FloatReg(Instr.Rd), 0);
        end;
      end else if Instr.Op = aoPush then
        StoreSlot(Value(IntReg(Instr.Rd), 9, Wide), SLOT_STACK + Depth)
      else begin
        LoadSlot(9, SLOT_STACK + Depth);
        Commit(IntReg(Instr.Rd), 9, Wide);
      end;
    end;
    aoAdd, aoSub, aoMul:
      if Instr.Typ = atD then
        FloatBinary(Instr)
      else
        Binary(Instr);
    aoAnd, aoOrr, aoEor, aoLsl, aoLsr, aoAsr, aoRor: Binary(Instr);
    aoFadd, aoFsub, aoFmul, aoFdiv: FloatBinary(Instr);
    aoSdiv:
      if Instr.Typ = atD then
        FloatBinary(Instr)
      else
        Divide(Instr);
    aoUdiv, aoSrem, aoUrem: Divide(Instr);
    aoSmin, aoSmax, aoUmin, aoUmax, aoFmin, aoFmax: Extremum(Instr);
    aoClz, aoCtz, aoCnt, aoRev: Bits(Instr);
    aoFsqrt: SquareRoot(Instr);
    aoFmadd: begin
      Left := FloatValue(FloatReg(Instr.Ra), 0);
      Right := FloatValue(FloatReg(Instr.Rb), 1);
      Triple($1E600800, 2, Left, Right, False);
      Right := FloatValue(FloatReg(Instr.Ext), 1);
      Destination := Target(FloatReg(Instr.Rd), 0);
      Triple($1E602800, Destination, 2, Right, False);
      CommitFloat(FloatReg(Instr.Rd), Destination);
    end;
    aoInc, aoDec: begin
      From := Value(IntReg(Instr.Rd), 9, Wide);
      Destination := Target(IntReg(Instr.Rd), 9);
      if Instr.Op = aoInc then
        Pair($11000000 or (1 shl 10) or (UInt32(Ord(Wide)) shl 31), Destination, From)
      else
        Pair($51000000 or (1 shl 10) or (UInt32(Ord(Wide)) shl 31), Destination, From);
      Commit(IntReg(Instr.Rd), Destination, Wide);
    end;
    aoNeg, aoAbs, aoMvn:
      if Instr.Typ = atD then begin
        From := FloatValue(FloatReg(Instr.Ra), 0);
        Pair($9E670000, 1, ZR);
        Triple($1E603800, 2, 1, From, False);
        Destination := Target(FloatReg(Instr.Rd), 0);
        if Instr.Op = aoNeg then
          Pair($1E604000, Destination, 2)
        else begin
          Triple($1E602000, 0, From, 1, False);
          Triple($1E600C00 or (UInt32(COND_MI) shl 12), Destination, 2, From, False);
        end;
        CommitFloat(FloatReg(Instr.Rd), Destination);
      end else begin
        From := Value(IntReg(Instr.Ra), 9, Wide);
        Destination := Target(IntReg(Instr.Rd), 9);
        if Instr.Op = aoMvn then
          Triple($2A200000, Destination, ZR, From, Wide)
        else if Instr.Op = aoNeg then
          Triple($4B000000, Destination, ZR, From, Wide)
        else begin
          Triple($6B000000, 10, ZR, From, Wide);
          Triple($1A800000 or (UInt32(COND_MI) shl 12), Destination, From, 10, Wide);
        end;
        Commit(IntReg(Instr.Rd), Destination, Wide);
      end;
    aoSgn: begin
      From := Value(IntReg(Instr.Ra), 9, Wide);
      MoveConstant(10, 1, False);
      Triple($6B000000, ZR, From, ZR, Wide);
      Triple($1A800000 or (UInt32(COND_GT) shl 12), 10, 10, ZR, True);
      Triple($5A800000 or (UInt32(COND_GE) shl 12), 10, 10, ZR, True);
      Commit(IntReg(Instr.Rd), 10, Wide);
    end;
  end;
  FFlagsValid := False;
end;
