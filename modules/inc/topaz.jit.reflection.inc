function CompileFunctionIR(AVM: TTopazVirtualMachineBase; AEmitter: TObject;
  AModuleID: UInt32; AStatement: TTopazFuncDeclStatement;
  AKernel: Boolean = False):
  TTopazIRFunctionContext;
var
  Compiler: TTopazIRCompiler;
  Context: TTopazIRFunctionContext;
begin
  Result := nil;
  Context := nil;
  Compiler := TTopazIRCompiler.Create(AVM, TTopazXEmitter(AEmitter), AModuleID);
  try
    Compiler.FKernel := AKernel;
    Compiler.Compile(AStatement, Context);
    Result := Context;
    Context := nil;
  finally
    Context.Free;
    Compiler.Free;
  end;
end;

function IRDataTypeName(AType: TTopazIRDataType;
  ATarget: TTopazGPUKernelSourceTarget; ABufferField: Boolean = False):
  UnicodeString;
begin
  case AType of
    dtInt8, dtInt16, dtInt32:
      Result := 'int';
    dtUInt8, dtUInt16, dtUInt32:
      Result := 'uint';
    dtInt64:
      case ATarget of
        gkstMetal, gkstOpenCL: Result := 'long';
        gkstHLSL: Result := 'int';
        else Result := 'int64_t';
      end;
    dtUInt64:
      case ATarget of
        gkstMetal, gkstOpenCL: Result := 'ulong';
        gkstHLSL: Result := 'uint';
        else Result := 'uint64_t';
      end;
    dtSingle:
      Result := 'float';
    dtDouble:
      Result := 'double';
    dtBoolean:
      if ABufferField then Result := 'uint'
      else Result := 'bool';
    dtArrayInt32, dtArraySingle, dtArrayDouble:
      Result := 'uint';
    else
      raise EArgumentException.Create('Unsupported GPU kernel scalar type.');
  end;
end;

function IRDataTypeSuffix(AType: TTopazIRDataType): UnicodeString;
begin
  case AType of
    dtInt8: Result := 'i8';
    dtInt16: Result := 'i16';
    dtInt32: Result := 'i32';
    dtInt64: Result := 'i64';
    dtUInt8: Result := 'u8';
    dtUInt16: Result := 'u16';
    dtUInt32: Result := 'u32';
    dtUInt64: Result := 'u64';
    dtSingle: Result := 'f32';
    dtDouble: Result := 'f64';
    dtBoolean: Result := 'bool';
    dtArrayInt32: Result := 'ai32';
    dtArraySingle: Result := 'af32';
    dtArrayDouble: Result := 'af64';
    else Result := 'invalid';
  end;
end;

function IRDataName(const AData: TTopazIRData): UnicodeString;
var
  Prefix: UnicodeString;
begin
  case AData.Loc of
    dlRegister: Prefix := 'r';
    dlStack: Prefix := 's';
    dlParentStack: Prefix := 'p';
    else
      exit('');
  end;
  Result := 'topaz_' + Prefix + UIntToStr(AData.Imm) + '_' +
    IRDataTypeSuffix(AData.Typ);
end;

function IRImmediateText(const AData: TTopazIRData): UnicodeString;
var
  SingleValue: Single;
  Settings: TFormatSettings;
begin
  case AData.Typ of
    dtInt8:
      Result := IntToStr(ShortInt(AData.Imm));
    dtInt16:
      Result := IntToStr(SmallInt(AData.Imm));
    dtInt32:
      Result := IntToStr(LongInt(AData.Imm));
    dtInt64:
      Result := IntToStr(Int64(AData.Imm));
    dtUInt8:
      Result := UIntToStr(Byte(AData.Imm));
    dtUInt16:
      Result := UIntToStr(Word(AData.Imm));
    dtUInt32:
      Result := UIntToStr(Cardinal(AData.Imm));
    dtUInt64:
      Result := UIntToStr(AData.Imm);
    dtSingle: begin
      Move(AData.Imm, SingleValue, SizeOf(SingleValue));
      Settings := DefaultFormatSettings;
      Settings.DecimalSeparator := '.';
      Settings.ThousandSeparator := #0;
      Result := FloatToStr(SingleValue, Settings);
      if (Pos('.', Result) = 0) and
         (Pos('E', TopazUpperCase(Result)) = 0) then
        Result += '.0';
      Result += 'f';
    end;
    dtDouble: begin
      Result := 'topazDouble(' + UIntToStr(Cardinal(AData.Imm and $FFFFFFFF)) +
        'u, ' + UIntToStr(Cardinal(AData.Imm shr 32)) + 'u)';
    end;
    dtBoolean:
      if AData.Imm = 0 then Result := 'false'
      else Result := 'true';
    else
      raise EArgumentException.Create('Unsupported GPU kernel constant type.');
  end;
end;

function IRDataText(const AData: TTopazIRData): UnicodeString;
begin
  if AData.Loc = dlImmediate then
    Result := IRImmediateText(AData)
  else begin
    Result := IRDataName(AData);
    if Result = '' then
      raise EArgumentException.Create('Unsupported GPU kernel value location.');
  end;
end;

function IRCodeName(ACode: TTopazIROpCode): UnicodeString;
begin
  case ACode of
    opNone: Result := 'none';
    opBp: Result := 'breakpoint';
    opLoad: Result := 'load';
    opStore: Result := 'store';
    opCall: Result := 'call';
    opRet: Result := 'ret';
    opCnv: Result := 'convert';
    opNeg: Result := 'neg';
    opNot: Result := 'not';
    opAdd: Result := 'add';
    opSub: Result := 'sub';
    opMul: Result := 'mul';
    opDiv: Result := 'div';
    opMod: Result := 'mod';
    opPow: Result := 'pow';
    opShl: Result := 'shl';
    opShr: Result := 'shr';
    opOr: Result := 'or';
    opXor: Result := 'xor';
    opAnd: Result := 'and';
    opCmpEqual: Result := 'cmp_eq';
    opCmpNotEqual: Result := 'cmp_ne';
    opCmpLess: Result := 'cmp_lt';
    opCmpLessEqual: Result := 'cmp_le';
    opCmpGreater: Result := 'cmp_gt';
    opCmpGreaterEqual: Result := 'cmp_ge';
    opJump: Result := 'jmp';
    opJumpEqual: Result := 'jmp_eq';
    opJumpNotEqual: Result := 'jmp_ne';
    opJumpGreater: Result := 'jmp_gt';
    opJumpGreaterEqual: Result := 'jmp_ge';
    opJumpLess: Result := 'jmp_lt';
    opJumpLessEqual: Result := 'jmp_le';
    opInstCall: Result := 'instance_call';
    opArrayRead: Result := 'array_read';
    opArrayWrite: Result := 'array_write';
    opArraySize: Result := 'array_size';
    opArrayCopy: Result := 'array_copy';
    opGlobalThreadIndex: Result := 'global_thread_index';
    opSelfArg: Result := 'self_arg';
    opSelfCall: Result := 'self_call';
    opBufferLoad: Result := 'buffer_load';
    opBufferStore: Result := 'buffer_store';
    opCallAddress: Result := 'call_address';
  end;
end;

function IRInstructionText(constref AInstruction: TTopazIRInstruction;
  AIndex: SizeInt): UnicodeString;
var
  Target: Int64;
begin
  Result := '  ' + IntToStr(AIndex) + ': ' + IRCodeName(AInstruction.Code);
  case AInstruction.Code of
    opLoad, opStore, opCnv, opNeg, opNot, opArraySize, opArrayCopy:
      Result += ' ' + IRDataText(AInstruction.Dest) + ', ' +
        IRDataText(AInstruction.Src1);
    opAdd, opSub, opMul, opDiv, opMod, opPow, opShl, opShr, opOr, opXor, opAnd,
    opCmpEqual, opCmpNotEqual, opCmpLess, opCmpLessEqual, opCmpGreater,
    opCmpGreaterEqual, opArrayRead, opArrayWrite:
      Result += ' ' + IRDataText(AInstruction.Dest) + ', ' +
        IRDataText(AInstruction.Src1) + ', ' + IRDataText(AInstruction.Src2);
    opJump:
      Result += ' ' + IntToStr(Int64(AInstruction.Dest.Imm));
    opJumpEqual, opJumpNotEqual, opJumpGreater, opJumpGreaterEqual,
    opJumpLess, opJumpLessEqual: begin
      Target := Int64(AInstruction.Dest.Imm);
      Result += ' ' + IRDataText(AInstruction.Src1) + ', ' +
        IRDataText(AInstruction.Src2) + ', ' + IntToStr(Target);
    end;
    opGlobalThreadIndex, opSelfCall:
      Result += ' ' + IRDataText(AInstruction.Dest);
    opSelfArg:
      Result += ' ' + IntToStr(Int64(AInstruction.Dest.Imm)) + ', ' +
        IRDataText(AInstruction.Src1);
  end;
end;

function GenerateIRListing(AContext: TTopazIRFunctionContext): UnicodeString;
var
  I: SizeInt;
begin
  Result := '; Topaz native IR: ' + AContext.Name + LineEnding;
  for I := 0 to AContext.Instructions.Size - 1 do begin
    Result += IRInstructionText(AContext.Instructions[I], I);
    if I < AContext.Instructions.Size - 1 then
      Result += LineEnding;
  end;
end;

function GenerateGPUKernelSource(AVM: TTopazVirtualMachineBase;
  AEmitter: TObject; AModuleID: UInt32; AStatement: TTopazFuncDeclStatement;
  ATarget: TTopazGPUKernelSourceTarget; AThreadGroupX, AThreadGroupY,
  AThreadGroupZ: Byte; out AUsesGlobalThreadIndex: Boolean): UnicodeString;
var
  Context: TTopazIRFunctionContext;
  VariableNames, VariableTypes: TStringList;
  VariableIterator: TTopazIRVariables.TTopazHashMapIterator;
  Data: TTopazIRData;
  ResultVariable: TTopazIRVariable;
  I, J, Count, FirstArray: SizeInt;
  Expr: UnicodeString;
  ZeroText: UnicodeString;
  NeedsInt64, HasExplicitInt64, HasGlobalThreadIndex: Boolean;
  ThreadGroupSize: UInt32;
  BodyStart: SizeInt;
  UsesOpenCLDouble: Boolean;

  function ReadWord(const AIndex: UnicodeString; AOutput: Boolean): UnicodeString;
  begin
    if AOutput then Result := 'topazOutput[' + AIndex + ']'
    else Result := 'topazInput[' + AIndex + ']';
  end;

  function DecodeValue(AType: TTopazIRDataType; const AIndex: UnicodeString;
    AOutput: Boolean): UnicodeString;
  var
    W0, W1: UnicodeString;
  begin
    W0 := ReadWord(AIndex, AOutput);
    W1 := ReadWord('(' + AIndex + ' + 1u)', AOutput);
    case AType of
      dtInt8, dtInt16, dtInt32:
        case ATarget of
          gkstHLSL: Result := 'asint(' + W0 + ')';
          gkstMetal: Result := 'as_type<int>(' + W0 + ')';
          gkstOpenCL: Result := 'as_int(' + W0 + ')';
          else Result := 'int(' + W0 + ')';
        end;
      dtUInt8, dtUInt16, dtUInt32: Result := W0;
      dtBoolean: Result := '(' + W0 + ' != 0u)';
      dtSingle:
        case ATarget of
          gkstHLSL: Result := 'asfloat(' + W0 + ')';
          gkstMetal: Result := 'as_type<float>(' + W0 + ')';
          gkstOpenCL: Result := 'as_float(' + W0 + ')';
          else Result := 'uintBitsToFloat(' + W0 + ')';
        end;
      dtDouble:
        if ATarget = gkstHLSL then Result := 'asdouble(' + W0 + ', ' + W1 + ')'
        else if ATarget = gkstOpenCL then
          Result := 'as_double(ulong(' + W0 + ') | (ulong(' + W1 + ') << 32))'
        else Result := 'packDouble2x32(uvec2(' + W0 + ', ' + W1 + '))';
      dtInt64, dtUInt64:
        if ATarget = gkstMetal then begin
          Result := '(ulong(' + W0 + ') | (ulong(' + W1 + ') << 32))';
          if AType = dtInt64 then Result := 'as_type<long>(' + Result + ')';
        end else if ATarget = gkstOpenCL then begin
          Result := '(ulong(' + W0 + ') | (ulong(' + W1 + ') << 32))';
          if AType = dtInt64 then Result := 'as_long(' + Result + ')';
        end else begin
          Result := '(uint64_t(' + W0 + ') | (uint64_t(' + W1 + ') << 32))';
          if AType = dtInt64 then Result := 'int64_t(' + Result + ')';
        end;
      else raise EArgumentException.Create('Unsupported GPU buffer value.');
    end;
  end;

  function StoreValue(AType: TTopazIRDataType; const AIndex, AValue,
    AIndent: UnicodeString): UnicodeString;
  var
    W0, W1, Bits: UnicodeString;
  begin
    W0 := ReadWord(AIndex, True);
    W1 := ReadWord('(' + AIndex + ' + 1u)', True);
    case AType of
      dtInt8, dtInt16, dtInt32, dtUInt8, dtUInt16, dtUInt32:
        Result := AIndent + W0 + ' = uint(' + AValue + ');';
      dtBoolean:
        Result := AIndent + W0 + ' = (' + AValue + ' ? 1u : 0u);';
      dtSingle: begin
        case ATarget of
          gkstHLSL: Bits := 'asuint(' + AValue + ')';
          gkstMetal: Bits := 'as_type<uint>(' + AValue + ')';
          gkstOpenCL: Bits := 'as_uint(' + AValue + ')';
          else Bits := 'floatBitsToUint(' + AValue + ')';
        end;

        Result := AIndent + W0 + ' = ' + Bits + ';';
      end;
      dtDouble:
        if ATarget = gkstHLSL then
          Result := AIndent + 'uint topazLo, topazHi; asuint(' + AValue +
            ', topazLo, topazHi);' + LineEnding + AIndent + W0 +
            ' = topazLo; ' + W1 + ' = topazHi;'
        else if ATarget = gkstOpenCL then
          Result := AIndent + 'ulong topazBits = as_ulong(' + AValue + ');' +
            LineEnding + AIndent + W0 + ' = uint(topazBits); ' + W1 +
            ' = uint(topazBits >> 32);'
        else
          Result := AIndent + 'uvec2 topazBits = unpackDouble2x32(' + AValue +
            ');' + LineEnding + AIndent + W0 + ' = topazBits.x; ' + W1 +
            ' = topazBits.y;';
      dtInt64, dtUInt64: begin
        if ATarget in [gkstMetal, gkstOpenCL] then Bits := 'ulong(' + AValue + ')'
        else Bits := 'uint64_t(' + AValue + ')';
        Result := AIndent + W0 + ' = uint(' + Bits + '); ' + W1 +
          ' = uint(' + Bits + ' >> 32);';
      end;
      else raise EArgumentException.Create('Unsupported GPU buffer value.');
    end;
  end;

  function ArraySetup(const AArray: TTopazIRData): UnicodeString;
  var
    P: SizeInt;
  begin
    Result := '        uint topazLen = 0u; uint topazOffset = 0u;' +
      LineEnding + '        bool topazIsOutput = false;' + LineEnding;
    if FirstArray >= 0 then
      Result += '        if (' + IRDataText(AArray) + ' == 0u) {' +
        ' topazLen = topazInput[' + IntToStr(FirstArray * 2 + 1) +
        ']; topazIsOutput = true; }' + LineEnding;
    for P := 0 to High(Context.Params) do
      if Context.Params[P].Data.Typ in IR_DATATYPE_ARRAYS then
        Result += '        if (' + IRDataText(AArray) + ' == ' +
          IntToStr(P + 1) + 'u) { topazOffset = topazInput[' +
          IntToStr(P * 2) + '] >> 2; topazLen = topazInput[' +
          IntToStr(P * 2 + 1) + ']; }' + LineEnding;
  end;

  function ArrayIndexSetup(const AIndex: TTopazIRData): UnicodeString;
  var
    IndexText, LimitType: UnicodeString;
  begin
    IndexText := IRDataText(AIndex);
    Result := '        bool topazValid = true; uint topazPos = 0u;' +
      LineEnding;
    if (AIndex.Typ = dtInt64) and (ATarget <> gkstHLSL) then begin
      if ATarget in [gkstMetal, gkstOpenCL] then LimitType := 'long'
      else LimitType := 'int64_t';
      Result += '        if (' + IndexText + ' > ' + LimitType +
        '(4294967295u) || ' + IndexText + ' < -' + LimitType +
        '(4294967295u)) topazValid = false;' + LineEnding;
    end;
    Result += '        if (topazValid) {' + LineEnding +
      '          if (' + IndexText + ' < 0) {' + LineEnding +
      '            uint topazMagnitudeMinusOne = uint(-(' + IndexText +
      ' + 1));' + LineEnding +
      '            if (topazMagnitudeMinusOne < topazLen)' + LineEnding +
      '              topazPos = topazLen - topazMagnitudeMinusOne - 1u;' +
      LineEnding + '            else topazValid = false;' + LineEnding +
      '          } else {' + LineEnding +
      '            topazPos = uint(' + IndexText + ');' + LineEnding +
      '            if (topazPos >= topazLen) topazValid = false;' +
      LineEnding + '          }' + LineEnding + '        }' + LineEnding;
  end;

  procedure AddVariableDeclaration(const AData: TTopazIRData);
  var
    VariableName, VariableType: UnicodeString;
  begin
    if AData.Typ in [dtUnused, dtInvalid] then
      exit;
    if AData.Loc = dlImmediate then
      exit;
    if AData.Loc = dlParentStack then
      raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
        secCustom, ['GPU kernels cannot capture outer variables.']);

    VariableName := IRDataName(AData);
    if VariableNames.IndexOf(VariableName) >= 0 then
      exit;
    try
      VariableType := IRDataTypeName(AData.Typ, ATarget);
    except
      on E: EArgumentException do
        raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
          secCustom, [E.Message]);
    end;
    VariableNames.Add(VariableName);
    VariableTypes.Add(VariableType);
  end;

  function ComparisonOperator(ACode: TTopazIROpCode): UnicodeString;
  begin
    case ACode of
      opCmpEqual, opJumpEqual: Result := '==';
      opCmpNotEqual, opJumpNotEqual: Result := '!=';
      opCmpLess, opJumpLess: Result := '<';
      opCmpLessEqual, opJumpLessEqual: Result := '<=';
      opCmpGreater, opJumpGreater: Result := '>';
      opCmpGreaterEqual, opJumpGreaterEqual: Result := '>=';
      else Result := '';
    end;
  end;

  function ShaderBinaryOperator(ACode: TTopazIROpCode;
    AType: TTopazIRDataType): UnicodeString;
  begin
    case ACode of
      opAdd: Result := '+';
      opSub: Result := '-';
      opMul: Result := '*';
      opDiv: Result := '/';
      opMod:
        if AType in IR_DATATYPE_FLOATS then begin
          if ATarget in [gkstMetal, gkstOpenCL] then Result := 'fmod'
          else Result := 'topaz_fmod';
        end else Result := '%';
      opPow:
        if AType in IR_DATATYPE_FLOATS then Result := 'pow'
        else Result := '';
      opShl: Result := '<<';
      opShr: Result := '>>';
      opOr:
        if AType = dtBoolean then Result := '||'
        else Result := '|';
      opXor:
        if AType = dtBoolean then Result := '!='
        else Result := '^';
      opAnd:
        if AType = dtBoolean then Result := '&&'
        else Result := '&';
      else Result := '';
    end;
  end;

  function OperandText(constref AData: TTopazIRData;
    ADoubleOperation: Boolean): UnicodeString;
  var
    Value: Double;
    SingleValue: Single;
    Bits: UInt64;
  begin
    if not ADoubleOperation or (AData.Loc <> dlImmediate) then
      exit(IRDataText(AData));
    case AData.Typ of
      dtInt8: Value := ShortInt(AData.Imm);
      dtInt16: Value := SmallInt(AData.Imm);
      dtInt32: Value := LongInt(AData.Imm);
      dtInt64: Value := Int64(AData.Imm);
      dtUInt8: Value := Byte(AData.Imm);
      dtUInt16: Value := Word(AData.Imm);
      dtUInt32: Value := Cardinal(AData.Imm);
      dtSingle: begin
        Move(AData.Imm, SingleValue, SizeOf(SingleValue));
        Value := SingleValue;
      end;
      else exit(IRDataText(AData));
    end;
    Move(Value, Bits, SizeOf(Bits));
    Result := IRDataText(TTopazIRData.Create(dtDouble, dlImmediate, Bits));
  end;

  function IsDoubleOperation(constref AInstruction: TTopazIRInstruction): Boolean;
  begin
    Result := (AInstruction.Dest.Typ = dtDouble) or
      (AInstruction.Src1.Typ = dtDouble) or (AInstruction.Src2.Typ = dtDouble);
  end;

  function ShaderExpression(constref AInstruction: TTopazIRInstruction):
    UnicodeString;
  var
    LeftText, RightText, OperatorName, CastType: UnicodeString;
  begin
    if AInstruction.Code = opGlobalThreadIndex then
      exit('int(topazGlobalThreadIndex)');
    LeftText := OperandText(AInstruction.Src1,
      IsDoubleOperation(AInstruction));
    RightText := '';
    if AInstruction.Code in [opAdd, opSub, opMul, opDiv, opMod, opPow, opShl,
      opShr, opOr, opXor, opAnd, opCmpEqual, opCmpNotEqual, opCmpLess,
      opCmpLessEqual, opCmpGreater, opCmpGreaterEqual] then
      RightText := OperandText(AInstruction.Src2,
        IsDoubleOperation(AInstruction));
    case AInstruction.Code of
      opLoad, opStore:
        Result := LeftText;
      opCnv: begin
        CastType := IRDataTypeName(AInstruction.Dest.Typ, ATarget);
        Result := CastType + '(' + LeftText + ')';
      end;
      opNeg:
        Result := '-(' + LeftText + ')';
      opNot:
        if AInstruction.Dest.Typ = dtBoolean then
          Result := '!(' + LeftText + ')'
        else
          Result := '~(' + LeftText + ')';
      opCmpEqual, opCmpNotEqual, opCmpLess, opCmpLessEqual, opCmpGreater,
      opCmpGreaterEqual:
        Result := '(' + LeftText + ' ' +
          ComparisonOperator(AInstruction.Code) + ' ' + RightText + ')';
      opAdd, opSub, opMul, opDiv, opMod, opPow, opShl, opShr, opOr, opXor,
      opAnd: begin
        OperatorName := ShaderBinaryOperator(AInstruction.Code,
          AInstruction.Dest.Typ);
        if OperatorName = '' then
          raise ETopazSyntaxError.Create(AStatement.StartPos,
            AStatement.EndPos, secCustom,
            ['GPU kernel operation is not supported: ' +
             IRCodeName(AInstruction.Code)]);
        if AInstruction.Code = opPow then
          Result := 'pow(' + LeftText + ', ' + RightText + ')'
        else if (AInstruction.Code = opMod) and
          (AInstruction.Dest.Typ in IR_DATATYPE_FLOATS) then
          Result := OperatorName + '(' + LeftText + ', ' + RightText + ')'
        else
          Result := '(' + LeftText + ' ' + OperatorName + ' ' +
            RightText + ')';
      end;
      else
        raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
          secCustom, ['GPU kernel operation is not supported: ' +
           IRCodeName(AInstruction.Code)]);
    end;
  end;

  function ShaderInstruction(constref AInstruction: TTopazIRInstruction;
    AIndex: SizeInt): UnicodeString;
  var
    Destination, TargetText, IndexText: UnicodeString;
    Target: Int64;
    ElementType: TTopazIRDataType;
    WordCount: Integer;
  begin
    Destination := '';
    if AInstruction.Code in [opLoad, opStore, opCnv, opNeg, opNot, opAdd,
      opSub, opMul, opDiv, opMod, opPow, opShl, opShr, opOr, opXor, opAnd,
      opCmpEqual, opCmpNotEqual, opCmpLess, opCmpLessEqual, opCmpGreater,
    opCmpGreaterEqual, opGlobalThreadIndex] then
      Destination := IRDataText(AInstruction.Dest);
    case AInstruction.Code of
      opLoad, opStore, opCnv, opNeg, opNot,
      opAdd, opSub, opMul, opDiv, opMod, opPow, opShl, opShr, opOr, opXor,
      opAnd, opCmpEqual, opCmpNotEqual, opCmpLess, opCmpLessEqual,
    opCmpGreater, opCmpGreaterEqual, opGlobalThreadIndex:
        Result := '        ' + Destination + ' = ' +
          ShaderExpression(AInstruction) + ';' + LineEnding +
          '        topazPc = ' + IntToStr(AIndex + 1) + ';';
      opJump: begin
        Target := Int64(AInstruction.Dest.Imm);
        Result := '        topazPc = ' + IntToStr(Target) + ';';
      end;
      opJumpEqual, opJumpNotEqual, opJumpGreater, opJumpGreaterEqual,
      opJumpLess, opJumpLessEqual: begin
        Target := Int64(AInstruction.Dest.Imm);
        TargetText := '(' + OperandText(AInstruction.Src1,
            (AInstruction.Src1.Typ = dtDouble) or
            (AInstruction.Src2.Typ = dtDouble)) + ' ' +
          ComparisonOperator(AInstruction.Code) + ' ' +
          OperandText(AInstruction.Src2,
            (AInstruction.Src1.Typ = dtDouble) or
            (AInstruction.Src2.Typ = dtDouble)) + ')';
        Result := '        topazPc = ' + TargetText + ' ? ' +
          IntToStr(Target) + ' : ' + IntToStr(AIndex + 1) + ';';
      end;
      opRet:
        Result := '        topazPc = ' + IntToStr(Count) + ';';
      opArraySize:
        Result := ArraySetup(AInstruction.Src1) +
          '        ' + IRDataText(AInstruction.Dest) +
          ' = int(topazLen);' + LineEnding +
          '        topazPc = ' + IntToStr(AIndex + 1) + ';';
      opArrayRead, opArrayWrite: begin
        if AInstruction.Code = opArrayRead then begin
          Result := ArraySetup(AInstruction.Src1) +
            ArrayIndexSetup(AInstruction.Src2);
          ElementType := AInstruction.Dest.Typ;
        end else begin
          Result := ArraySetup(AInstruction.Dest) +
            ArrayIndexSetup(AInstruction.Src1);
          ElementType := AInstruction.Src2.Typ;
        end;
        if ElementType = dtDouble then WordCount := 2 else WordCount := 1;
        IndexText := '(topazPos * ' + IntToStr(WordCount) + 'u)';
        Result += '        if (topazValid) {' + LineEnding;
        if AInstruction.Code = opArrayRead then begin
          Result += '          if (topazIsOutput) ' +
            IRDataText(AInstruction.Dest) + ' = ' +
            DecodeValue(ElementType, IndexText, True) + ';' + LineEnding +
            '          else ' + IRDataText(AInstruction.Dest) + ' = ' +
            DecodeValue(ElementType, '(topazOffset + ' + IndexText + ')', False) +
            ';' + LineEnding + '        } else ' +
            IRDataText(AInstruction.Dest) + ' = 0;' + LineEnding;
        end else
          Result += '          if (topazIsOutput) {' + LineEnding +
            StoreValue(ElementType, IndexText, IRDataText(AInstruction.Src2),
              '            ') + LineEnding + '          }' + LineEnding +
            '        }' + LineEnding;
        Result += '        topazPc = ' + IntToStr(AIndex + 1) + ';';
      end;
      opArrayCopy: begin
        Result := ArraySetup(AInstruction.Src1);
        ElementType := IRArrayElementType(AInstruction.Src1.Typ);
        if ElementType = dtDouble then WordCount := 2 else WordCount := 1;
        Result += '        if (!topazIsOutput) {' + LineEnding +
          '          uint topazOutLen = topazInput[' +
          IntToStr(FirstArray * 2 + 1) + '];' + LineEnding +
          '          for (uint topazN = 0u; topazN < topazOutLen; ++topazN) {' +
          LineEnding + '            if (topazN < topazLen) {' + LineEnding;
        for Target := 0 to WordCount - 1 do
          Result += '              topazOutput[topazN * ' +
            IntToStr(WordCount) + 'u + ' + IntToStr(Target) +
            'u] = topazInput[topazOffset + topazN * ' +
            IntToStr(WordCount) + 'u + ' + IntToStr(Target) +
            'u];' + LineEnding;
        Result += '            } else {' + LineEnding;
        for Target := 0 to WordCount - 1 do
          Result += '              topazOutput[topazN * ' +
            IntToStr(WordCount) + 'u + ' + IntToStr(Target) + 'u] = 0u;' +
            LineEnding;
        Result += '            }' + LineEnding + '          }' + LineEnding +
          '        }' + LineEnding +
          '        topazPc = ' + IntToStr(AIndex + 1) + ';';
      end;
      else
        raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
          secCustom, ['GPU kernel operation is not supported: ' +
           IRCodeName(AInstruction.Code)]);
    end;
    Result += LineEnding + '        break;';
  end;

  procedure ValidateTarget(constref AInstruction: TTopazIRInstruction);
  var
    BranchTarget: Int64;
  begin
    if not (AInstruction.Code in [opJump, opJumpEqual, opJumpNotEqual,
      opJumpGreater, opJumpGreaterEqual, opJumpLess, opJumpLessEqual]) then
      exit;
    BranchTarget := Int64(AInstruction.Dest.Imm);
    if (BranchTarget < 0) or (BranchTarget > Count) then
      raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
        secCustom, ['Invalid GPU kernel branch target.']);
  end;

  function CPUOperand(const AData: TTopazIRData): UnicodeString;
  begin
    if AData.Typ in [dtUnused, dtInvalid] then
      exit('-');
    if AData.Loc = dlImmediate then
      exit('#' + IRDataTypeSuffix(AData.Typ) + ':' + UIntToStr(AData.Imm));
    Result := IRDataName(AData);
  end;

  function SerializeCPUProgram: UnicodeString;
  var
    K: SizeInt;
    Instruction: TTopazIRInstruction;
  begin
    Result := 'TOPAZCPU 1' + #10 +
      'RETURN ' + IRDataTypeSuffix(Context.ReturnType) + #10 +
      'FIRSTARRAY ' + IntToStr(FirstArray) + #10 +
      'GLOBAL ' + IntToStr(Ord(HasGlobalThreadIndex)) + #10 +
      'RESULT ' + IRDataName(ResultVariable.Data) + #10 +
      'PARAMS ' + IntToStr(Length(Context.Params)) + #10;
    for K := 0 to High(Context.Params) do
      Result += 'P ' + IRDataName(Context.Params[K].Data) + #10;
    Result += 'VARS ' + IntToStr(VariableNames.Count) + #10;
    for K := 0 to VariableNames.Count - 1 do
      Result += 'V ' + VariableNames[K] + #10;
    Result += 'CODE ' + IntToStr(Count) + #10;
    for K := 0 to Count - 1 do begin
      Instruction := Context.Instructions[K];
      case Instruction.Code of
        opLoad, opStore, opCnv, opNeg, opNot, opAdd, opSub, opMul, opDiv,
        opMod, opPow, opShl, opShr, opOr, opXor, opAnd, opCmpEqual,
        opCmpNotEqual, opCmpLess, opCmpLessEqual, opCmpGreater,
        opCmpGreaterEqual, opArrayRead, opArrayWrite, opArraySize,
        opArrayCopy, opGlobalThreadIndex:
          Result += IRCodeName(Instruction.Code) + ' ' +
            CPUOperand(Instruction.Dest) + ' ' +
            CPUOperand(Instruction.Src1) + ' ' +
            CPUOperand(Instruction.Src2) + #10;
        opJump, opJumpEqual, opJumpNotEqual, opJumpGreater, opJumpGreaterEqual,
        opJumpLess, opJumpLessEqual:
          Result += IRCodeName(Instruction.Code) + ' ' +
            IntToStr(Int64(Instruction.Dest.Imm)) + ' ' +
            CPUOperand(Instruction.Src1) + ' ' +
            CPUOperand(Instruction.Src2) + #10;
        opRet:
          Result += IRCodeName(Instruction.Code) + ' - - -' + #10;
        else
          raise ETopazSyntaxError.Create(AStatement.StartPos,
            AStatement.EndPos, secCustom,
            ['GPU kernel operation is not supported: ' +
             IRCodeName(Instruction.Code)]);
      end;
    end;
  end;

begin
  AUsesGlobalThreadIndex := False;
  if not Assigned(AStatement) then
    raise EArgumentException.Create('A kernel function is required.');
  if AStatement.Prototype.Flags * [fpfMethod, fpfAsync, fpfGenerator,
    fpfVariadic, fpfMappedArgs, fpfNative, fpfExternal] <> [] then
    raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
      secCustom, ['GPU kernels must be non-method functions.']);

  Context := CompileFunctionIR(AVM, AEmitter, AModuleID, AStatement, True);
  VariableNames := TStringList.Create;
  VariableTypes := TStringList.Create;
  try
    if Context.ReturnType = dtUnused then
      raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
        secCustom, ['GPU kernels must return a scalar or numeric array.']);
    try
      IRDataTypeName(Context.ReturnType, ATarget, True);
    except
      on E: EArgumentException do
        raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
          secCustom, [E.Message]);
    end;

    NeedsInt64 := Context.ReturnType in [dtInt64, dtUInt64];
    HasExplicitInt64 := NeedsInt64;
    FirstArray := -1;
    for I := 0 to High(Context.Params) do begin
      if (FirstArray < 0) and (Context.Params[I].Data.Typ in IR_DATATYPE_ARRAYS) then
        FirstArray := I;
      if Context.Params[I].Data.Ref then
        raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
          secCustom, ['GPU kernel parameters cannot be passed by reference.']);
      try
        IRDataTypeName(Context.Params[I].Data.Typ, ATarget, True);
      except
        on E: EArgumentException do
          raise ETopazSyntaxError.Create(AStatement.StartPos,
            AStatement.EndPos, secCustom, [E.Message]);
      end;
      NeedsInt64 := NeedsInt64 or
        (Context.Params[I].Data.Typ in [dtInt64, dtUInt64]);
      HasExplicitInt64 := HasExplicitInt64 or
        (Context.Params[I].Data.Typ in [dtInt64, dtUInt64]);
      AddVariableDeclaration(Context.Params[I].Data);
    end;
    if (Context.ReturnType in IR_DATATYPE_ARRAYS) and (FirstArray < 0) then
      raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
        secCustom, ['GPU array results require an array argument for their length.']);
    if (ATarget = gkstMetal) and
       ((Context.ReturnType in [dtDouble, dtArrayDouble])) then
      raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
        secCustom, ['Metal does not support Double GPU values.']);
    if ATarget = gkstMetal then
      for I := 0 to High(Context.Params) do
        if Context.Params[I].Data.Typ in [dtDouble, dtArrayDouble] then
          raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
            secCustom, ['Metal does not support Double GPU values.']);

    VariableIterator := Context.Variables.First;
    while VariableIterator.IsPresent do begin
      Data := VariableIterator.Node^.Value.Data;
      if (VariableIterator.Node^.Value.Name <> 'RESULT') and
         (Data.Typ in [dtInt64, dtUInt64]) then
        HasExplicitInt64 := True;
      VariableIterator.Next;
    end;
    if (ATarget = gkstHLSL) and HasExplicitInt64 then
      raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
        secCustom,
        ['Direct3D 12 kernels do not support explicit 64-bit integer values.']);

    ThreadGroupSize := UInt32(AThreadGroupX) * AThreadGroupY * AThreadGroupZ;
    if (AThreadGroupX = 0) or (AThreadGroupY = 0) or
       (AThreadGroupZ = 0) or (AThreadGroupZ > 64) or
       (ThreadGroupSize > 1024) then
      raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
        secCustom, ['Invalid GPU kernel threadgroup dimensions.']);

    Count := Context.Instructions.Size;
    HasGlobalThreadIndex := False;
    for I := 0 to Count - 1 do begin
      if Context.Instructions[I].Code = opGlobalThreadIndex then
        HasGlobalThreadIndex := True;
      AddVariableDeclaration(Context.Instructions[I].Dest);
      AddVariableDeclaration(Context.Instructions[I].Src1);
      AddVariableDeclaration(Context.Instructions[I].Src2);
      ValidateTarget(Context.Instructions[I]);
      if (ATarget = gkstMetal) and
         ((Context.Instructions[I].Dest.Typ = dtDouble) or
          (Context.Instructions[I].Src1.Typ = dtDouble) or
          (Context.Instructions[I].Src2.Typ = dtDouble)) then
        raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
          secCustom, ['Metal does not support Double GPU values.']);
      if (ATarget = gkstHLSL) then begin
        Data := Context.Instructions[I].Src1;
        if (Data.Loc = dlImmediate) and (Data.Typ = dtInt64) and
           ((Int64(Data.Imm) < Low(LongInt)) or
            (Int64(Data.Imm) > High(LongInt))) then
          raise ETopazSyntaxError.Create(AStatement.StartPos,
            AStatement.EndPos, secCustom,
            ['Direct3D 12 kernels do not support 64-bit integer constants.']);
        Data := Context.Instructions[I].Src2;
        if (Data.Loc = dlImmediate) and (Data.Typ = dtInt64) and
           ((Int64(Data.Imm) < Low(LongInt)) or
            (Int64(Data.Imm) > High(LongInt))) then
          raise ETopazSyntaxError.Create(AStatement.StartPos,
            AStatement.EndPos, secCustom,
            ['Direct3D 12 kernels do not support 64-bit integer constants.']);
        Data := Context.Instructions[I].Src1;
        if (Data.Loc = dlImmediate) and (Data.Typ = dtUInt64) and
           (Data.Imm > High(LongWord)) then
          raise ETopazSyntaxError.Create(AStatement.StartPos,
            AStatement.EndPos, secCustom,
            ['Direct3D 12 kernels do not support 64-bit integer constants.']);
        Data := Context.Instructions[I].Src2;
        if (Data.Loc = dlImmediate) and (Data.Typ = dtUInt64) and
           (Data.Imm > High(LongWord)) then
          raise ETopazSyntaxError.Create(AStatement.StartPos,
            AStatement.EndPos, secCustom,
            ['Direct3D 12 kernels do not support 64-bit integer constants.']);
      end;
      NeedsInt64 := NeedsInt64 or
        (Context.Instructions[I].Dest.Typ in [dtInt64, dtUInt64]) or
        (Context.Instructions[I].Src1.Typ in [dtInt64, dtUInt64]) or
        (Context.Instructions[I].Src2.Typ in [dtInt64, dtUInt64]);
    end;
    AUsesGlobalThreadIndex := HasGlobalThreadIndex;
    if HasGlobalThreadIndex and
       not (Context.ReturnType in IR_DATATYPE_ARRAYS) then
      raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
        secCustom, ['GlobalThreadIndex() requires an array-returning kernel.']);

    if not Context.Variables.FindOnly('RESULT', ResultVariable) then
      raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
        secCustom, ['GPU kernel result variable is missing.']);
    AddVariableDeclaration(ResultVariable.Data);

    if ATarget = gkstCPU then begin
      Result := SerializeCPUProgram;
      exit;
    end;

    case ATarget of
      gkstOpenCL: begin
        Result := '#define int(x) ((int)(x))' + LineEnding +
          '#define uint(x) ((uint)(x))' + LineEnding +
          '#define long(x) ((long)(x))' + LineEnding +
          '#define ulong(x) ((ulong)(x))' + LineEnding +
          '#define float(x) ((float)(x))' + LineEnding +
          '#define double(x) ((double)(x))' + LineEnding +
          '__kernel void TopazKernelMain(__global const uint* topazInput, ' +
          '__global uint* topazOutput) {' + LineEnding +
          '  uint topazGlobalThreadIndex = (uint)get_global_id(0);' +
          LineEnding;
      end;
      gkstHLSL: begin
        Result := 'StructuredBuffer<uint> topazInput : register(t0);' +
          LineEnding +
          'RWStructuredBuffer<uint> topazOutput : register(u0);' +
          LineEnding + '[numthreads(' + IntToStr(AThreadGroupX) + ', ' +
          IntToStr(AThreadGroupY) + ', ' + IntToStr(AThreadGroupZ) + ')]' +
          LineEnding + 'void TopazKernelMain(uint3 topazGroupId : SV_GroupID, ' +
          'uint topazLocalIndex : SV_GroupIndex) {' + LineEnding +
          '  uint topazGlobalThreadIndex = topazGroupId.x * ' +
          IntToStr(ThreadGroupSize) + 'u + topazLocalIndex;' + LineEnding;
      end;
      gkstMetal: begin
        Result := '#include <metal_stdlib>' + LineEnding +
          'using namespace metal;' + LineEnding +
          'kernel void TopazKernelMain(device const uint* topazInput ' +
          '[[buffer(0)]], device uint* topazOutput [[buffer(1)]], ' +
          'uint3 topazGroupId [[threadgroup_position_in_grid]], ' +
          'uint topazLocalIndex [[thread_index_in_threadgroup]]) {' +
          LineEnding + '  uint topazGlobalThreadIndex = topazGroupId.x * ' +
          IntToStr(ThreadGroupSize) + 'u + topazLocalIndex;' + LineEnding;
      end;
      gkstVulkanGLSL: begin
        Result := '#version 450' + LineEnding;
        if NeedsInt64 then
          Result += '#extension GL_ARB_gpu_shader_int64 : require' +
            LineEnding;
        Result += 'layout(local_size_x = ' + IntToStr(AThreadGroupX) +
          ', local_size_y = ' + IntToStr(AThreadGroupY) +
          ', local_size_z = ' + IntToStr(AThreadGroupZ) + ') in;' +
          LineEnding + 'layout(set = 0, binding = 0, std430) readonly buffer ' +
          'TopazInputBuffer { uint topazInput[]; };' + LineEnding +
          'layout(set = 0, binding = 1, std430) buffer ' +
          'TopazOutputBuffer { uint topazOutput[]; };' + LineEnding +
          'void main() {' + LineEnding +
          '  uint topazGlobalThreadIndex = gl_WorkGroupID.x * ' +
          IntToStr(ThreadGroupSize) + 'u + gl_LocalInvocationIndex;' +
          LineEnding;
      end;
    end;

    BodyStart := Length(Result);
    if HasGlobalThreadIndex then
      Result += '  if (topazGlobalThreadIndex >= topazInput[' +
        IntToStr(Length(Context.Params) * 2) + ']) return;' + LineEnding
    else
      Result += '  if (topazGlobalThreadIndex != 0u) return;' + LineEnding;

    for I := 0 to VariableNames.Count - 1 do begin
      if VariableTypes[I] = 'bool' then ZeroText := 'false'
      else ZeroText := '0';
      Result += '  ' + VariableTypes[I] + ' ' + VariableNames[I] + ' = ' +
        ZeroText + ';' + LineEnding;
    end;

    for I := 0 to High(Context.Params) do begin
      if Context.Params[I].Data.Typ in IR_DATATYPE_ARRAYS then
        Expr := IntToStr(I + 1) + 'u'
      else
        Expr := DecodeValue(Context.Params[I].Data.Typ, IntToStr(I * 2) + 'u', False);
      Result += '  ' + IRDataName(Context.Params[I].Data) + ' = ' + Expr +
        ';' + LineEnding;
    end;

    if (Context.ReturnType in IR_DATATYPE_ARRAYS) and
       not HasGlobalThreadIndex then begin
      if Context.ReturnType = dtArrayDouble then J := 2 else J := 1;
      Result += '  for (uint topazN = 0u; topazN < topazInput[' +
        IntToStr(FirstArray * 2 + 1) + ']; ++topazN) {' + LineEnding;
      for I := 0 to J - 1 do
        Result += '    topazOutput[topazN * ' + IntToStr(J) + 'u + ' +
          IntToStr(I) + 'u] = 0u;' + LineEnding;
      Result += '  }' + LineEnding;
    end;

    if Count > 0 then begin
      Result += '  int topazPc = 0;' + LineEnding +
        '  while (topazPc < ' + IntToStr(Count) + ') {' + LineEnding +
        '    switch (topazPc) {' + LineEnding;
      for I := 0 to Count - 1 do begin
        Result += '      case ' + IntToStr(I) + ': {' + LineEnding +
          ShaderInstruction(Context.Instructions[I], I) + LineEnding +
          '      }' + LineEnding;
      end;
      Result += '      default: topazPc = ' + IntToStr(Count) +
        '; break;' + LineEnding + '    }' + LineEnding + '  }' +
        LineEnding;
    end;

    if not (Context.ReturnType in IR_DATATYPE_ARRAYS) then begin
      Expr := IRDataText(ResultVariable.Data);
      Result += StoreValue(Context.ReturnType, '0u', Expr, '  ') + LineEnding;
    end;
    Result += '}' + LineEnding;

    UsesOpenCLDouble := (ATarget = gkstOpenCL) and
      (Pos('double', Copy(Result, BodyStart + 1, Length(Result))) > 0);

    if (ATarget = gkstHLSL) and (Pos('topaz_fmod(', Result) > 0) then begin
      Expr := 'float topaz_fmod(float a, float b) { return fmod(a, b); }' +
        LineEnding;
      if (Pos('double topaz_', Result) > 0) then
        Expr +=
          'double topaz_trunc(double x) { uint lo, hi; asuint(x, lo, hi); ' +
          'int e = int((hi >> 20) & 2047u) - 1023; ' +
          'if (e < 0) { hi &= 2147483648u; lo = 0u; } ' +
          'else if (e < 20) { hi &= ~(1048575u >> e); lo = 0u; } ' +
          'else if (e < 52) { lo &= ~(4294967295u >> (e - 20)); } ' +
          'return asdouble(lo, hi); }' + LineEnding +
          'double topaz_fmod(double a, double b) { ' +
          'return a - topaz_trunc(a / b) * b; }' + LineEnding;
      Insert(Expr, Result, Pos('[numthreads', Result));
    end;

    if Pos('topazDouble(', Result) > 0 then begin
      if FirstArray >= 0 then
        Expr := '(topazInput[' + IntToStr(FirstArray * 2) + '] & 3u)'
      else
        Expr := '(topazInput[' + IntToStr(Length(Context.Params) * 2) +
          '] >> 1)';
      if ATarget = gkstVulkanGLSL then
        Insert('#define topazDouble(l, h) packDouble2x32(uvec2((l) | ' + Expr +
          ', (h) | ' + Expr + '))' + LineEnding, Result,
          Pos('layout(local_size_x', Result))
      else if ATarget = gkstOpenCL then
        Result := '#define topazDouble(l, h) as_double(ulong((l) | ' + Expr +
          ') | (ulong((h) | ' + Expr + ') << 32))' + LineEnding + Result
      else
        Result := '#define topazDouble(l, h) asdouble((l) | ' + Expr +
          ', (h) | ' + Expr + ')' + LineEnding + Result;
    end;

    if UsesOpenCLDouble then
      Result := '#pragma OPENCL EXTENSION cl_khr_fp64 : enable' +
        LineEnding + Result;

    if (ATarget = gkstVulkanGLSL) and
      (pos('topaz_fmod(', Result) > 0) then
      Insert('double topaz_fmod(double a, double b) { return a - trunc(a / b) * b; }' +
        LineEnding + 'float topaz_fmod(float a, float b) { return a - trunc(a / b) * b; }' +
        LineEnding, Result, Pos('layout(set = 0', Result));
  finally
    VariableTypes.Free;
    VariableNames.Free;
    Context.Free;
  end;
end;
