{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type
  TCPUKind = (ckBool, ckInt, ckUInt, ckInt64, ckUInt64, ckSingle, ckDouble);

  { TCPUValue }

  TCPUValue = record
    I: Int64;
    F: Double;
  end;

  { TCPUOperand }

  TCPUOperand = record
    Present: Boolean;
    Reg: SizeInt;
    Kind: TCPUKind;
    Wide: Boolean;
    Imm: TCPUValue;
  end;

  TCPUOpCode = (
    copLoad, copConvert, copNeg, copNot,
    copAdd, copSub, copMul, copDiv, copMod, copPow, copShl, copShr,
    copOr, copXor, copAnd,
    copEq, copNe, copLt, copLe, copGt, copGe,
    copJump, copJumpEq, copJumpNe, copJumpGt, copJumpGe, copJumpLt, copJumpLe,
    copArrayRead, copArrayWrite, copArraySize, copArrayCopy,
    copGlobalIndex, copRet, copMath
  );

  { TCPUInstruction }

  TCPUInstruction = record
    Op: TCPUOpCode;
    Dest, Src1, Src2: TCPUOperand;
    Target: SizeInt;
  end;

  { TCPUParam }

  TCPUParam = record
    Reg: SizeInt;
    Kind: TCPUKind;
    IsArray: Boolean;
  end;

  TCPUValues = array of TCPUValue;
  TCPUTokens = array of String;

  { TCPUProgram }

  TCPUProgram = class
  public
    ReturnKind: TCPUKind;
    ReturnIsArray: Boolean;
    FirstArray: SizeInt;
    HasGlobal: Boolean;
    ResultReg: SizeInt;
    ResultKind: TCPUKind;
    RegCount: SizeInt;
    Params: array of TCPUParam;
    Code: array of TCPUInstruction;
  end;

  { TCPUContext }

  TCPUContext = record
    Input, Output: PLongWord;
    InputWords, OutputWords: SizeUInt;
    Prog: TCPUProgram;
  end;

function CPUError(const AMessage: String): ETopazRuntimeError;
begin
  Result := ETopazRuntimeError.Create(recKernel, [AMessage]);
end;

function CPUSuffixKind(const ASuffix: String; out AIsArray, AWide: Boolean): TCPUKind;
begin
  AIsArray := False;
  AWide := (ASuffix = 'f64') or (ASuffix = 'af64');
  if (ASuffix = 'i8') or (ASuffix = 'i16') or (ASuffix = 'i32') then
    Result := ckInt
  else if (ASuffix = 'u8') or (ASuffix = 'u16') or (ASuffix = 'u32') then
    Result := ckUInt
  else if ASuffix = 'i64' then
    Result := ckInt64
  else if ASuffix = 'u64' then
    Result := ckUInt64
  else if ASuffix = 'f32' then
    Result := ckSingle
  else if ASuffix = 'f64' then
    Result := ckDouble
  else if ASuffix = 'bool' then
    Result := ckBool
  else if (ASuffix = 'ai32') or (ASuffix = 'af32') or (ASuffix = 'af64') then begin
    AIsArray := True;
    Result := ckUInt;
  end else
    raise CPUError(TopazMessage(tmUnsupportedGPUKernelValueType, [ASuffix]));
end;

function CPUNameKind(const AName: String; out AIsArray, AWide: Boolean): TCPUKind;
var
  P: SizeInt;
begin
  P := LastDelimiter('_', AName);
  if P = 0 then
    raise CPUError(TopazMessage(tmInvalidGPUKernelRegisterName));
  Result := CPUSuffixKind(Copy(AName, P + 1, Length(AName)), AIsArray, AWide);
end;

function CPUWrap(AValue: Int64; AKind: TCPUKind): Int64;
begin
  case AKind of
    ckInt: Result := LongInt(Cardinal(QWord(AValue) and $FFFFFFFF));
    ckUInt: Result := Int64(QWord(AValue) and $FFFFFFFF);
    ckBool: Result := Ord(AValue <> 0);
    else
      Result := AValue;
  end;
end;

function CPUIsFloat(AKind: TCPUKind): Boolean; inline;
begin
  Result := AKind in [ckSingle, ckDouble];
end;

function CPUToDouble(const AValue: TCPUValue; AKind: TCPUKind): Double;
begin
  if CPUIsFloat(AKind) then
    Result := AValue.F
  else if (AKind = ckUInt64) and (AValue.I < 0) then
    Result := Double(QWord(AValue.I))
  else
    Result := AValue.I;
end;

function CPUToInteger(const AValue: TCPUValue; AFrom, ATo: TCPUKind): Int64;
var
  F: Double;
begin
  if not CPUIsFloat(AFrom) then
    exit(AValue.I);
  F := AValue.F;
  if IsNan(F) then
    exit(0);
  if ATo = ckUInt64 then begin
    if F <= 0 then
      Result := 0
    else if F >= 18446744073709551616.0 then
      Result := -1
    else if F >= 9223372036854775808.0 then
      Result := Int64(QWord(Trunc(F - 9223372036854775808.0)) or
        QWord($8000000000000000))
    else
      Result := Trunc(F);
  end else if F >= 9.2233720368547758E18 then
    Result := High(Int64)
  else if F <= -9.2233720368547758E18 then
    Result := Low(Int64)
  else
    Result := Trunc(F);
end;

function CPUConvert(const AValue: TCPUValue; AFrom, ATo: TCPUKind): TCPUValue;
begin
  Result.I := 0;
  Result.F := 0;
  case ATo of
    ckSingle: Result.F := Single(CPUToDouble(AValue, AFrom));
    ckDouble: Result.F := CPUToDouble(AValue, AFrom);
    ckBool:
      if CPUIsFloat(AFrom) then
        Result.I := Ord(AValue.F <> 0)
      else
        Result.I := Ord(AValue.I <> 0);
    else
      Result.I := CPUWrap(CPUToInteger(AValue, AFrom, ATo), ATo);
  end;
end;

function CPUBinary(AOp: TCPUOpCode; const A, B: TCPUValue;
  AKind: TCPUKind): TCPUValue;
var
  X, Y: Int64;
  Shift, Bits: Integer;
begin
  Result.I := 0;
  Result.F := 0;
  if CPUIsFloat(AKind) then begin
    case AOp of
      copAdd: Result.F := A.F + B.F;
      copSub: Result.F := A.F - B.F;
      copMul: Result.F := A.F * B.F;
      copDiv: Result.F := A.F / B.F;
      copMod: Result.F := A.F - Int(A.F / B.F) * B.F;
      copPow:
        try
          Result.F := Power(A.F, B.F);
        except
          Result.F := NaN;
        end;
    end;
    if AKind = ckSingle then
      Result.F := Single(Result.F);
    exit;
  end;
  X := A.I;
  Y := B.I;
  if AKind in [ckInt, ckUInt] then
    Bits := 32
  else
    Bits := 64;
  case AOp of
    copAdd: Result.I := Int64(QWord(X) + QWord(Y));
    copSub: Result.I := Int64(QWord(X) - QWord(Y));
    copMul: Result.I := Int64(QWord(X) * QWord(Y));
    copDiv:
      if Y = 0 then
        Result.I := 0
      else if AKind = ckUInt64 then
        Result.I := Int64(QWord(X) div QWord(Y))
      else if Y = -1 then
        Result.I := Int64(QWord(0) - QWord(X))
      else
        Result.I := X div Y;
    copMod:
      if Y = 0 then
        Result.I := 0
      else if AKind = ckUInt64 then
        Result.I := Int64(QWord(X) mod QWord(Y))
      else if Y = -1 then
        Result.I := 0
      else
        Result.I := X mod Y;
    copShl: begin
      Shift := Integer(QWord(Y) and QWord(Bits - 1));
      Result.I := Int64(QWord(X) shl Shift);
    end;
    copShr: begin
      Shift := Integer(QWord(Y) and QWord(Bits - 1));
      if AKind in [ckUInt, ckUInt64] then
        Result.I := Int64(QWord(X) shr Shift)
      else if X >= 0 then
        Result.I := X shr Shift
      else
        Result.I := not ((not X) shr Shift);
    end;
    copOr: Result.I := X or Y;
    copXor: Result.I := X xor Y;
    copAnd: Result.I := X and Y;
  end;
  Result.I := CPUWrap(Result.I, AKind);
end;

function CPURelation(AOp: TCPUOpCode; const A, B: TCPUValue;
  AKind: TCPUKind): Boolean;
var
  Order: Integer;
  Unordered: Boolean;
begin
  Unordered := False;
  if CPUIsFloat(AKind) then begin
    Unordered := IsNan(A.F) or IsNan(B.F);
    if A.F < B.F then
      Order := -1
    else if A.F > B.F then
      Order := 1
    else
      Order := 0;
  end else if AKind = ckUInt64 then begin
    if QWord(A.I) < QWord(B.I) then
      Order := -1
    else if QWord(A.I) > QWord(B.I) then
      Order := 1
    else
      Order := 0;
  end else begin
    if A.I < B.I then
      Order := -1
    else if A.I > B.I then
      Order := 1
    else
      Order := 0;
  end;
  case AOp of
    copEq, copJumpEq: Result := (Order = 0) and not Unordered;
    copNe, copJumpNe: Result := (Order <> 0) or Unordered;
    copLt, copJumpLt: Result := (Order < 0) and not Unordered;
    copLe, copJumpLe: Result := (Order <= 0) and not Unordered;
    copGt, copJumpGt: Result := (Order > 0) and not Unordered;
    copGe, copJumpGe: Result := (Order >= 0) and not Unordered;
    else
      Result := False;
  end;
end;

function CPUMaxKind(A, B: TCPUKind): TCPUKind; inline;
begin
  if Ord(A) >= Ord(B) then
    Result := A
  else
    Result := B;
end;

function CPUInputWord(var AContext: TCPUContext; AIndex: QWord): LongWord;
begin
  if AIndex < AContext.InputWords then
    Result := AContext.Input[AIndex]
  else
    Result := 0;
end;

function CPUOutputWord(var AContext: TCPUContext; AIndex: QWord): LongWord;
begin
  if AIndex < AContext.OutputWords then
    Result := AContext.Output[AIndex]
  else
    Result := 0;
end;

procedure CPUSetOutputWord(var AContext: TCPUContext; AIndex: QWord;
  AValue: LongWord);
begin
  if AIndex < AContext.OutputWords then
    AContext.Output[AIndex] := AValue;
end;

function CPUDecode(var AContext: TCPUContext; AKind: TCPUKind;
  AIndex: QWord; AFromOutput: Boolean): TCPUValue;
var
  W0, W1: LongWord;
  Bits: QWord;
  S: Single;
begin
  Result.I := 0;
  Result.F := 0;
  if AFromOutput then begin
    W0 := CPUOutputWord(AContext, AIndex);
    W1 := CPUOutputWord(AContext, AIndex + 1);
  end else begin
    W0 := CPUInputWord(AContext, AIndex);
    W1 := CPUInputWord(AContext, AIndex + 1);
  end;
  Bits := QWord(W0) or (QWord(W1) shl 32);
  case AKind of
    ckBool: Result.I := Ord(W0 <> 0);
    ckInt: Result.I := CPUWrap(Int64(W0), ckInt);
    ckUInt: Result.I := Int64(W0);
    ckInt64, ckUInt64: Result.I := Int64(Bits);
    ckSingle: begin
      Move(W0, S, SizeOf(S));
      Result.F := S;
    end;
    ckDouble: Move(Bits, Result.F, SizeOf(Double));
  end;
end;

procedure CPUEncode(var AContext: TCPUContext; AKind: TCPUKind;
  AIndex: QWord; const AValue: TCPUValue);
var
  Bits: QWord;
  S: Single;
  W0: LongWord;
begin
  case AKind of
    ckBool: CPUSetOutputWord(AContext, AIndex, Ord(AValue.I <> 0));
    ckInt, ckUInt:
      CPUSetOutputWord(AContext, AIndex, LongWord(QWord(AValue.I) and $FFFFFFFF));
    ckInt64, ckUInt64: begin
      Bits := QWord(AValue.I);
      CPUSetOutputWord(AContext, AIndex, LongWord(Bits and $FFFFFFFF));
      CPUSetOutputWord(AContext, AIndex + 1, LongWord(Bits shr 32));
    end;
    ckSingle: begin
      S := AValue.F;
      Move(S, W0, SizeOf(W0));
      CPUSetOutputWord(AContext, AIndex, W0);
    end;
    ckDouble: begin
      Move(AValue.F, Bits, SizeOf(Bits));
      CPUSetOutputWord(AContext, AIndex, LongWord(Bits and $FFFFFFFF));
      CPUSetOutputWord(AContext, AIndex + 1, LongWord(Bits shr 32));
    end;
  end;
end;

procedure CPUArraySetup(var AContext: TCPUContext; AHandle: Int64;
  out ALength, AOffset: QWord; out AIsOutput: Boolean);
var
  P: SizeInt;
begin
  ALength := 0;
  AOffset := 0;
  AIsOutput := False;
  if (AContext.Prog.FirstArray >= 0) and (AHandle = 0) then begin
    ALength := CPUInputWord(AContext, QWord(AContext.Prog.FirstArray) * 2 + 1);
    AIsOutput := True;
  end;
  for P := 0 to High(AContext.Prog.Params) do
    if AContext.Prog.Params[P].IsArray and (AHandle = P + 1) then begin
      AOffset := CPUInputWord(AContext, QWord(P) * 2) shr 2;
      ALength := CPUInputWord(AContext, QWord(P) * 2 + 1);
    end;
end;

function CPUArrayIndex(const AIndex: TCPUValue; AKind: TCPUKind;
  ALength: QWord; out APosition: QWord): Boolean;
var
  Index: Int64;
  Magnitude: QWord;
begin
  Result := False;
  APosition := 0;
  Index := AIndex.I;
  if (AKind = ckUInt64) and (Index < 0) then
    exit;
  if (Index > 4294967295) or (Index < -4294967295) then
    exit;
  if Index < 0 then begin
    Magnitude := QWord(-(Index + 1));
    if Magnitude >= ALength then
      exit;
    APosition := ALength - Magnitude - 1;
  end else begin
    APosition := QWord(Index);
    if APosition >= ALength then
      exit;
  end;
  Result := True;
end;

function CPUMath(AFunction: Int64; AValue: Double): Double;
begin
  Result := NaN;
  if (AFunction < Ord(Low(TTopazGPUMathFunction))) or
     (AFunction > Ord(High(TTopazGPUMathFunction))) then
    raise CPUError(TopazMessage(tmUnsupportedGPUKernelOperation, ['math']));
  if IsNan(AValue) then
    exit;
  case TTopazGPUMathFunction(AFunction) of
    gmfAbs: Result := Abs(AValue);
    gmfSqrt:
      if AValue >= 0 then
        Result := Sqrt(AValue);
    gmfExp:
      if AValue > 709.782712893384 then
        Result := Infinity
      else if AValue < -745.2 then
        Result := 0
      else
        Result := Exp(AValue);
    gmfLn, gmfLog2, gmfLog10:
      if AValue = 0 then
        Result := NegInfinity
      else if IsInfinite(AValue) and (AValue > 0) then
        Result := Infinity
      else if AValue > 0 then
        case TTopazGPUMathFunction(AFunction) of
          gmfLn: Result := Ln(AValue);
          gmfLog2: Result := Log2(AValue);
          else Result := Log10(AValue);
        end;
    gmfSin, gmfCos, gmfTan:
      if not IsInfinite(AValue) then
        case TTopazGPUMathFunction(AFunction) of
          gmfSin: Result := Sin(AValue);
          gmfCos: Result := Cos(AValue);
          else Result := Tan(AValue);
        end;
    gmfArcSin:
      if Abs(AValue) <= 1 then
        Result := ArcSin(AValue);
    gmfArcCos:
      if Abs(AValue) <= 1 then
        Result := ArcCos(AValue);
    gmfArcTan: Result := ArcTan(AValue);
    gmfSinh, gmfCosh:
      if Abs(AValue) > 710.4 then begin
        Result := Infinity;
        if (TTopazGPUMathFunction(AFunction) = gmfSinh) and (AValue < 0) then
          Result := NegInfinity;
      end else if TTopazGPUMathFunction(AFunction) = gmfSinh then
        Result := Sinh(AValue)
      else
        Result := Cosh(AValue);
    gmfTanh:
      if AValue > 22 then
        Result := 1
      else if AValue < -22 then
        Result := -1
      else
        Result := Tanh(AValue);
  end;
end;

procedure CPUExecuteThread(var AContext: TCPUContext; var ARegs: TCPUValues;
  AThread: QWord);
var
  Prog: TCPUProgram;
  Count, Pc, NextPc: SizeInt;
  Instruction: ^TCPUInstruction;
  Kind: TCPUKind;
  A, B, V: TCPUValue;
  Length_, Offset, Position: QWord;
  IsOutput, Valid: Boolean;
  Words, J: SizeInt;
  OutLength: QWord;

  function Fetch(const AOperand: TCPUOperand): TCPUValue;
  begin
    if AOperand.Reg >= 0 then
      Result := ARegs[AOperand.Reg]
    else
      Result := AOperand.Imm;
  end;

  procedure Store(const AOperand: TCPUOperand; const AValue: TCPUValue;
    AFrom: TCPUKind);
  begin
    if AOperand.Reg >= 0 then
      ARegs[AOperand.Reg] := CPUConvert(AValue, AFrom, AOperand.Kind);
  end;

begin
  Prog := AContext.Prog;
  Count := Length(Prog.Code);
  Pc := 0;
  while Pc < Count do begin
    Instruction := @Prog.Code[Pc];
    NextPc := Pc + 1;
    case Instruction^.Op of
      copLoad, copConvert:
        Store(Instruction^.Dest, Fetch(Instruction^.Src1), Instruction^.Src1.Kind);
      copNeg: begin
        A := Fetch(Instruction^.Src1);
        Kind := Instruction^.Src1.Kind;
        V.I := 0;
        V.F := 0;
        if CPUIsFloat(Kind) then
          V.F := -A.F
        else
          V.I := CPUWrap(Int64(QWord(0) - QWord(A.I)), Kind);
        Store(Instruction^.Dest, V, Kind);
      end;
      copNot: begin
        A := Fetch(Instruction^.Src1);
        Kind := Instruction^.Src1.Kind;
        V.I := 0;
        V.F := 0;
        if Kind = ckBool then
          V.I := Ord(A.I = 0)
        else if not CPUIsFloat(Kind) then
          V.I := CPUWrap(not A.I, Kind);
        Store(Instruction^.Dest, V, Kind);
      end;
      copAdd, copSub, copMul, copDiv, copMod, copPow, copShl, copShr, copOr,
      copXor, copAnd: begin
        Kind := CPUMaxKind(Instruction^.Src1.Kind, Instruction^.Src2.Kind);
        A := CPUConvert(Fetch(Instruction^.Src1), Instruction^.Src1.Kind, Kind);
        B := CPUConvert(Fetch(Instruction^.Src2), Instruction^.Src2.Kind, Kind);
        V := CPUBinary(Instruction^.Op, A, B, Kind);
        Store(Instruction^.Dest, V, Kind);
      end;
      copEq, copNe, copLt, copLe, copGt, copGe: begin
        Kind := CPUMaxKind(Instruction^.Src1.Kind, Instruction^.Src2.Kind);
        A := CPUConvert(Fetch(Instruction^.Src1), Instruction^.Src1.Kind, Kind);
        B := CPUConvert(Fetch(Instruction^.Src2), Instruction^.Src2.Kind, Kind);
        V.F := 0;
        V.I := Ord(CPURelation(Instruction^.Op, A, B, Kind));
        Store(Instruction^.Dest, V, ckBool);
      end;
      copJump:
        NextPc := Instruction^.Target;
      copJumpEq, copJumpNe, copJumpGt, copJumpGe, copJumpLt, copJumpLe: begin
        Kind := CPUMaxKind(Instruction^.Src1.Kind, Instruction^.Src2.Kind);
        A := CPUConvert(Fetch(Instruction^.Src1), Instruction^.Src1.Kind, Kind);
        B := CPUConvert(Fetch(Instruction^.Src2), Instruction^.Src2.Kind, Kind);
        if CPURelation(Instruction^.Op, A, B, Kind) then
          NextPc := Instruction^.Target;
      end;
      copRet:
        NextPc := Count;
      copMath: begin
        A := Fetch(Instruction^.Src1);
        Kind := Instruction^.Src1.Kind;
        V.I := 0;
        V.F := CPUMath(Fetch(Instruction^.Src2).I, CPUToDouble(A, Kind));
        if Kind = ckSingle then
          V.F := Single(V.F);
        Store(Instruction^.Dest, V, Kind);
      end;
      copGlobalIndex: begin
        V.F := 0;
        V.I := CPUWrap(Int64(AThread), ckInt);
        Store(Instruction^.Dest, V, ckInt);
      end;
      copArraySize: begin
        CPUArraySetup(AContext, Fetch(Instruction^.Src1).I, Length_, Offset,
          IsOutput);
        V.F := 0;
        V.I := CPUWrap(Int64(Length_), ckInt);
        Store(Instruction^.Dest, V, ckInt);
      end;
      copArrayRead, copArrayWrite: begin
        if Instruction^.Op = copArrayRead then begin
          CPUArraySetup(AContext, Fetch(Instruction^.Src1).I, Length_, Offset,
            IsOutput);
          Valid := CPUArrayIndex(Fetch(Instruction^.Src2),
            Instruction^.Src2.Kind, Length_, Position);
          Kind := Instruction^.Dest.Kind;
        end else begin
          CPUArraySetup(AContext, Fetch(Instruction^.Dest).I, Length_, Offset,
            IsOutput);
          Valid := CPUArrayIndex(Fetch(Instruction^.Src1),
            Instruction^.Src1.Kind, Length_, Position);
          Kind := Instruction^.Src2.Kind;
        end;
        if Kind = ckDouble then
          Words := 2
        else
          Words := 1;
        if Instruction^.Op = copArrayRead then begin
          V.I := 0;
          V.F := 0;
          if Valid then begin
            if IsOutput then
              V := CPUDecode(AContext, Kind, Position * QWord(Words), True)
            else
              V := CPUDecode(AContext, Kind,
                Offset + Position * QWord(Words), False);
          end;
          Store(Instruction^.Dest, V, Kind);
        end else if Valid and IsOutput then
          CPUEncode(AContext, Kind, Position * QWord(Words),
            Fetch(Instruction^.Src2));
      end;
      copArrayCopy: begin
        CPUArraySetup(AContext, Fetch(Instruction^.Src1).I, Length_, Offset,
          IsOutput);
        if (not IsOutput) and (Prog.FirstArray >= 0) then begin
          if Instruction^.Src1.Wide then
            Words := 2
          else
            Words := 1;
          OutLength := CPUInputWord(AContext, QWord(Prog.FirstArray) * 2 + 1);
          Position := 0;
          while Position < OutLength do begin
            for J := 0 to Words - 1 do
              if Position < Length_ then
                CPUSetOutputWord(AContext, Position * QWord(Words) + QWord(J),
                  CPUInputWord(AContext,
                    Offset + Position * QWord(Words) + QWord(J)))
              else
                CPUSetOutputWord(AContext, Position * QWord(Words) + QWord(J), 0);
            Inc(Position);
          end;
        end;
      end;
    end;
    if (NextPc < 0) or (NextPc > Count) then
      NextPc := Count;
    Pc := NextPc;
  end;
end;

procedure CPURunProgram(AProgram: TCPUProgram; AInput: Pointer;
  AInputSize: SizeUInt; AOutput: Pointer; AOutputSize: SizeUInt;
  AWorkItemCount: UInt32);
var
  Context: TCPUContext;
  Regs: TCPUValues;
  Thread, ThreadCount: QWord;
  P: SizeInt;
  Value: TCPUValue;
  OldMask: TFPUExceptionMask;
begin
  Context.Input := PLongWord(AInput);
  Context.Output := PLongWord(AOutput);
  Context.InputWords := AInputSize div SizeOf(LongWord);
  Context.OutputWords := AOutputSize div SizeOf(LongWord);
  Context.Prog := AProgram;
  if AProgram.HasGlobal then begin
    ThreadCount := CPUInputWord(Context, QWord(Length(AProgram.Params)) * 2);
    if ThreadCount > AWorkItemCount then
      ThreadCount := AWorkItemCount;
  end else
    ThreadCount := 1;
  SetLength(Regs, AProgram.RegCount);
  OldMask := SetExceptionMask([exDenormalized, exInvalidOp, exOverflow,
    exPrecision, exUnderflow, exZeroDivide]);
  try
    Thread := 0;
    while Thread < ThreadCount do begin
      if Length(Regs) > 0 then
        FillChar(Regs[0], Length(Regs) * SizeOf(TCPUValue), 0);
      for P := 0 to High(AProgram.Params) do
        if AProgram.Params[P].IsArray then
          Regs[AProgram.Params[P].Reg].I := P + 1
        else
          Regs[AProgram.Params[P].Reg] := CPUDecode(Context,
            AProgram.Params[P].Kind, QWord(P) * 2, False);
      CPUExecuteThread(Context, Regs, Thread);
      Inc(Thread);
    end;
    if not AProgram.ReturnIsArray then begin
      Value := CPUConvert(Regs[AProgram.ResultReg], AProgram.ResultKind,
        AProgram.ReturnKind);
      CPUEncode(Context, AProgram.ReturnKind, 0, Value);
    end;
  finally
    SetExceptionMask(OldMask);
  end;
end;

function CPUSplitLine(const ALine: String): TCPUTokens;
var
  Start, I, Count: SizeInt;
begin
  Result := nil;
  SetLength(Result, 0);
  Count := 0;
  Start := 1;
  for I := 1 to Length(ALine) + 1 do
    if (I > Length(ALine)) or (ALine[I] = ' ') then begin
      if I > Start then begin
        SetLength(Result, Count + 1);
        Result[Count] := Copy(ALine, Start, I - Start);
        Inc(Count);
      end;
      Start := I + 1;
    end;
end;

function CPUParseOperand(const AToken: String; ANames: TStringList): TCPUOperand;
var
  Colon: SizeInt;
  Suffix: String;
  ImmValue: QWord;
  IsArray: Boolean;
  S: Single;
  W: LongWord;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.Reg := -1;
  if AToken = '-' then
    exit;
  Result.Present := True;
  if (Length(AToken) > 0) and (AToken[1] = '#') then begin
    Colon := Pos(':', AToken);
    if Colon = 0 then
      raise CPUError(TopazMessage(tmInvalidGPUKernelConstant));
    Suffix := Copy(AToken, 2, Colon - 2);
    ImmValue := StrToQWord(Copy(AToken, Colon + 1, Length(AToken)));
    Result.Kind := CPUSuffixKind(Suffix, IsArray, Result.Wide);
    if Suffix = 'i8' then
      Result.Imm.I := ShortInt(Byte(ImmValue and $FF))
    else if Suffix = 'i16' then
      Result.Imm.I := SmallInt(Word(ImmValue and $FFFF))
    else if Suffix = 'i32' then
      Result.Imm.I := LongInt(Cardinal(ImmValue and $FFFFFFFF))
    else if Suffix = 'u8' then
      Result.Imm.I := Int64(ImmValue and $FF)
    else if Suffix = 'u16' then
      Result.Imm.I := Int64(ImmValue and $FFFF)
    else if Suffix = 'u32' then
      Result.Imm.I := Int64(ImmValue and $FFFFFFFF)
    else if (Suffix = 'i64') or (Suffix = 'u64') then
      Result.Imm.I := Int64(ImmValue)
    else if Suffix = 'bool' then
      Result.Imm.I := Ord(ImmValue <> 0)
    else if Suffix = 'f32' then begin
      W := LongWord(ImmValue and $FFFFFFFF);
      Move(W, S, SizeOf(S));
      Result.Imm.F := S;
    end else if Suffix = 'f64' then
      Move(ImmValue, Result.Imm.F, SizeOf(Double))
    else
      raise CPUError(TopazMessage(tmUnsupportedGPUKernelConstantType));
    exit;
  end;
  Result.Reg := ANames.IndexOf(AToken);
  if Result.Reg < 0 then
    raise CPUError(TopazMessage(tmUnknownGPUKernelRegister, [AToken]));
  Result.Kind := CPUNameKind(AToken, IsArray, Result.Wide);
end;

function CPUOpFromName(const AName: String; out AOp: TCPUOpCode): Boolean;
const
  Names: array[TCPUOpCode] of String = (
    'load', 'convert', 'neg', 'not',
    'add', 'sub', 'mul', 'div', 'mod', 'pow', 'shl', 'shr',
    'or', 'xor', 'and',
    'cmp_eq', 'cmp_ne', 'cmp_lt', 'cmp_le', 'cmp_gt', 'cmp_ge',
    'jmp', 'jmp_eq', 'jmp_ne', 'jmp_gt', 'jmp_ge', 'jmp_lt', 'jmp_le',
    'array_read', 'array_write', 'array_size', 'array_copy',
    'global_thread_index', 'ret', 'math'
  );
var
  Op: TCPUOpCode;
begin
  Result := False;
  AOp := copLoad;
  if AName = 'store' then
    exit(CPUOpFromName('load', AOp));
  for Op := Low(TCPUOpCode) to High(TCPUOpCode) do
    if Names[Op] = AName then begin
      AOp := Op;
      exit(True);
    end;
end;

function CPUParseProgram(const ASource: String): TCPUProgram;
var
  Lines, Names, ParamNames: TStringList;
  Tokens: TCPUTokens;
  Line, Count, I: SizeInt;
  IsArray, Wide: Boolean;
  Instruction: TCPUInstruction;
  Op: TCPUOpCode;
  ResultName: String;
begin
  Result := TCPUProgram.Create;
  Lines := TStringList.Create;
  Names := TStringList.Create;
  ParamNames := TStringList.Create;
  try
    try
      Lines.Text := ASource;
      if (Lines.Count < 1) or (Trim(Lines[0]) <> 'TOPAZCPU 1') then
        raise CPUError(TopazMessage(tmGPUKernelCPUProgramIsUnavailable));
      Result.FirstArray := -1;
      ResultName := '';
      Line := 1;
      while Line < Lines.Count do begin
        Tokens := CPUSplitLine(Lines[Line]);
        Inc(Line);
        if Length(Tokens) = 0 then
          Continue;
        if (Tokens[0] = 'RETURN') and (Length(Tokens) > 1) then begin
          Result.ReturnKind := CPUSuffixKind(Tokens[1], IsArray, Wide);
          Result.ReturnIsArray := IsArray;
        end else if (Tokens[0] = 'FIRSTARRAY') and (Length(Tokens) > 1) then
          Result.FirstArray := StrToInt(Tokens[1])
        else if (Tokens[0] = 'GLOBAL') and (Length(Tokens) > 1) then
          Result.HasGlobal := Tokens[1] = '1'
        else if (Tokens[0] = 'RESULT') and (Length(Tokens) > 1) then
          ResultName := Tokens[1]
        else if (Tokens[0] = 'PARAMS') and (Length(Tokens) > 1) then begin
          Count := StrToInt(Tokens[1]);
          SetLength(Result.Params, Count);
          for I := 0 to Count - 1 do begin
            Tokens := CPUSplitLine(Lines[Line]);
            Inc(Line);
            if Length(Tokens) < 2 then
              raise CPUError(TopazMessage(tmInvalidGPUKernelCPUParameter));
            ParamNames.Add(Tokens[1]);
            Result.Params[I].Kind := CPUNameKind(Tokens[1],
              Result.Params[I].IsArray, Wide);
          end;
        end else if (Tokens[0] = 'VARS') and (Length(Tokens) > 1) then begin
          Count := StrToInt(Tokens[1]);
          for I := 0 to Count - 1 do begin
            Tokens := CPUSplitLine(Lines[Line]);
            Inc(Line);
            if Length(Tokens) < 2 then
              raise CPUError(TopazMessage(tmInvalidGPUKernelCPURegister));
            Names.Add(Tokens[1]);
          end;
          Result.RegCount := Names.Count;
          for I := 0 to High(Result.Params) do begin
            Result.Params[I].Reg := Names.IndexOf(ParamNames[I]);
            if Result.Params[I].Reg < 0 then
              raise CPUError(TopazMessage(tmUnknownGPUKernelParameterRegister));
          end;
        end else if (Tokens[0] = 'CODE') and (Length(Tokens) > 1) then begin
          Count := StrToInt(Tokens[1]);
          SetLength(Result.Code, Count);
          for I := 0 to Count - 1 do begin
            Tokens := CPUSplitLine(Lines[Line]);
            Inc(Line);
            if Length(Tokens) < 4 then
              raise CPUError(TopazMessage(tmInvalidGPUKernelCPUInstruction));
            if not CPUOpFromName(Tokens[0], Op) then
              raise CPUError(TopazMessage(tmUnsupportedGPUKernelOperation, [Tokens[0]]));
            FillChar(Instruction, SizeOf(Instruction), 0);
            Instruction.Op := Op;
            if Op in [copJump, copJumpEq, copJumpNe, copJumpGt, copJumpGe,
              copJumpLt, copJumpLe] then begin
              Instruction.Target := StrToInt(Tokens[1]);
              Instruction.Dest.Reg := -1;
            end else
              Instruction.Dest := CPUParseOperand(Tokens[1], Names);
            Instruction.Src1 := CPUParseOperand(Tokens[2], Names);
            Instruction.Src2 := CPUParseOperand(Tokens[3], Names);
            Result.Code[I] := Instruction;
          end;
        end;
      end;
      Result.ResultReg := Names.IndexOf(ResultName);
      if Result.ResultReg < 0 then
        raise CPUError(TopazMessage(tmGPUKernelResultRegisterIsMissing));
      Result.ResultKind := CPUNameKind(ResultName, IsArray, Wide);
    except
      Result.Free;
      raise;
    end;
  finally
    ParamNames.Free;
    Names.Free;
    Lines.Free;
  end;
end;
