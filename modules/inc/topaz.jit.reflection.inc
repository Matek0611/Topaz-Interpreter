{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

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
        else
          Result := 'int64_t';
      end;
    dtUInt64:
      case ATarget of
        gkstMetal, gkstOpenCL: Result := 'ulong';
        gkstHLSL: Result := 'uint';
        else
          Result := 'uint64_t';
      end;
    dtSingle:
      Result := 'float';
    dtDouble:
      Result := 'double';
    dtBoolean:
      if ABufferField then
        Result := 'uint'
      else
        Result := 'bool';
    dtArrayInt32, dtArraySingle, dtArrayDouble:
      Result := 'uint';
    else
      raise EArgumentException.Create(TopazMessage(tmUnsupportedGPUKernelScalarType));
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
    else
      Result := 'invalid';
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
      if AData.Imm = 0 then
        Result := 'false'
      else
        Result := 'true';
    else
      raise EArgumentException.Create(TopazMessage(tmUnsupportedGPUKernelConstantType));
  end;
end;

function IRDataText(const AData: TTopazIRData): UnicodeString;
begin
  if AData.Loc = dlImmediate then
    Result := IRImmediateText(AData)
  else begin
    Result := IRDataName(AData);
    if Result = '' then
      raise EArgumentException.Create(TopazMessage(tmUnsupportedGPUKernelValueLocation));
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
    opMath: Result := 'math';
  end;
end;

function HLSLInt64Prelude: UnicodeString;
const
  Lines: array[0..132] of UnicodeString = (
    '#define TOPAZ_INT64 1',
    '#ifdef __hlsl_dx_compiler',
    'typedef int64_t topaz_i64;',
    'typedef uint64_t topaz_u64;',
    'topaz_i64 topaz_make_i64(uint lo, uint hi) { return topaz_i64((topaz_u64(hi) << 32) | topaz_u64(lo)); }',
    'topaz_u64 topaz_make_u64(uint lo, uint hi) { return (topaz_u64(hi) << 32) | topaz_u64(lo); }',
    'uint2 topaz_bits(topaz_i64 a) { return uint2(uint(topaz_u64(a)), uint(topaz_u64(a) >> 32)); }',
    'uint2 topaz_bits(topaz_u64 a) { return uint2(uint(a), uint(a >> 32)); }',
    'topaz_i64 topaz_add(topaz_i64 a, topaz_i64 b) { return topaz_i64(topaz_u64(a) + topaz_u64(b)); }',
    'topaz_u64 topaz_add(topaz_u64 a, topaz_u64 b) { return a + b; }',
    'topaz_i64 topaz_sub(topaz_i64 a, topaz_i64 b) { return topaz_i64(topaz_u64(a) - topaz_u64(b)); }',
    'topaz_u64 topaz_sub(topaz_u64 a, topaz_u64 b) { return a - b; }',
    'topaz_i64 topaz_mul(topaz_i64 a, topaz_i64 b) { return topaz_i64(topaz_u64(a) * topaz_u64(b)); }',
    'topaz_u64 topaz_mul(topaz_u64 a, topaz_u64 b) { return a * b; }',
    'topaz_u64 topaz_div(topaz_u64 a, topaz_u64 b) { if (b == 0) return 0; return a / b; }',
    'topaz_u64 topaz_mod(topaz_u64 a, topaz_u64 b) { if (b == 0) return 0; return a % b; }',
    'topaz_i64 topaz_neg(topaz_i64 a) { return topaz_i64(topaz_u64(0) - topaz_u64(a)); }',
    'topaz_i64 topaz_div(topaz_i64 a, topaz_i64 b) { if (b == 0) return 0; if (b == -1) return topaz_neg(a); return a / b; }',
    'topaz_i64 topaz_mod(topaz_i64 a, topaz_i64 b) { if (b == 0 || b == -1) return 0; return a % b; }',
    'topaz_u64 topaz_neg(topaz_u64 a) { return 0 - a; }',
    'topaz_i64 topaz_not(topaz_i64 a) { return ~a; }',
    'topaz_u64 topaz_not(topaz_u64 a) { return ~a; }',
    'topaz_i64 topaz_and(topaz_i64 a, topaz_i64 b) { return a & b; }',
    'topaz_u64 topaz_and(topaz_u64 a, topaz_u64 b) { return a & b; }',
    'topaz_i64 topaz_or(topaz_i64 a, topaz_i64 b) { return a | b; }',
    'topaz_u64 topaz_or(topaz_u64 a, topaz_u64 b) { return a | b; }',
    'topaz_i64 topaz_xor(topaz_i64 a, topaz_i64 b) { return a ^ b; }',
    'topaz_u64 topaz_xor(topaz_u64 a, topaz_u64 b) { return a ^ b; }',
    'topaz_i64 topaz_shl(topaz_i64 a, int n) { return topaz_i64(topaz_u64(a) << (n & 63)); }',
    'topaz_u64 topaz_shl(topaz_u64 a, int n) { return a << (n & 63); }',
    'topaz_i64 topaz_shr(topaz_i64 a, int n) { return a >> (n & 63); }',
    'topaz_u64 topaz_shr(topaz_u64 a, int n) { return a >> (n & 63); }',
    'bool topaz_eq(topaz_i64 a, topaz_i64 b) { return a == b; }',
    'bool topaz_eq(topaz_u64 a, topaz_u64 b) { return a == b; }',
    'bool topaz_ne(topaz_i64 a, topaz_i64 b) { return a != b; }',
    'bool topaz_ne(topaz_u64 a, topaz_u64 b) { return a != b; }',
    'bool topaz_lt(topaz_i64 a, topaz_i64 b) { return a < b; }',
    'bool topaz_lt(topaz_u64 a, topaz_u64 b) { return a < b; }',
    'bool topaz_le(topaz_i64 a, topaz_i64 b) { return a <= b; }',
    'bool topaz_le(topaz_u64 a, topaz_u64 b) { return a <= b; }',
    'bool topaz_gt(topaz_i64 a, topaz_i64 b) { return a > b; }',
    'bool topaz_gt(topaz_u64 a, topaz_u64 b) { return a > b; }',
    'bool topaz_ge(topaz_i64 a, topaz_i64 b) { return a >= b; }',
    'bool topaz_ge(topaz_u64 a, topaz_u64 b) { return a >= b; }',
    'topaz_i64 topaz_i64_int(int x) { return topaz_i64(x); }',
    'topaz_u64 topaz_u64_int(int x) { return topaz_u64(topaz_i64(x)); }',
    'topaz_i64 topaz_i64_uint(uint x) { return topaz_i64(x); }',
    'topaz_u64 topaz_u64_uint(uint x) { return topaz_u64(x); }',
    'topaz_i64 topaz_as_i64(topaz_u64 a) { return topaz_i64(a); }',
    'topaz_u64 topaz_as_u64(topaz_i64 a) { return topaz_u64(a); }',
    'int topaz_int(topaz_i64 a) { return int(uint(topaz_u64(a))); }',
    'int topaz_int(topaz_u64 a) { return int(uint(a)); }',
    'uint topaz_uint(topaz_i64 a) { return uint(topaz_u64(a)); }',
    'uint topaz_uint(topaz_u64 a) { return uint(a); }',
    'bool topaz_bool(topaz_i64 a) { return a != 0; }',
    'bool topaz_bool(topaz_u64 a) { return a != 0; }',
    'int topaz_index(topaz_i64 a) { if (a > 2147483647) return 2147483647; if (a < -2147483647) return int(0x80000000u); return int(a); }',
    'int topaz_index(topaz_u64 a) { if (a > 2147483647u) return 2147483647; return int(a); }',
    'float topaz_float(topaz_i64 a) { return float(a); }',
    'float topaz_float(topaz_u64 a) { return float(a); }',
    'topaz_i64 topaz_i64_float(float f) { if (isnan(f)) return 0; if (f >= 9223372036854775808.0f) return topaz_make_i64(4294967295u, 2147483647u); if (f <= -9223372036854775808.0f) ret' +
    'urn topaz_make_i64(0u, 2147483648u); return topaz_i64(f); }',
    'topaz_u64 topaz_u64_float(float f) { if (isnan(f) || f <= 0.0f) return 0; if (f >= 18446744073709551616.0f) return topaz_make_u64(4294967295u, 4294967295u); return topaz_u64(f); }',
    '#else',
    '#define topaz_i64 int2',
    '#define topaz_u64 uint2',
    'uint2 topaz_uadd(uint2 a, uint2 b) { uint lo = a.x + b.x; return uint2(lo, a.y + b.y + (((a.x & b.x) | ((a.x | b.x) & ~lo)) >> 31)); }',
    'uint2 topaz_usub(uint2 a, uint2 b) { uint lo = a.x - b.x; return uint2(lo, a.y - b.y - (((~a.x & b.x) | ((~a.x | b.x) & lo)) >> 31)); }',
    'uint2 topaz_umul(uint2 a, uint2 b) { uint a0 = a.x & 65535u, a1 = a.x >> 16, b0 = b.x & 65535u, b1 = b.x >> 16; uint p00 = a0 * b0, p01 = a0 * b1, p10 = a1 * b0; uint mid = (p00 >>' +
    ' 16) + (p01 & 65535u) + (p10 & 65535u); return uint2((p00 & 65535u) | (mid << 16), a1 * b1 + (p01 >> 16) + (p10 >> 16) + (mid >> 16) + a.x * b.y + a.y * b.x); }',
    'uint2 topaz_ushl(uint2 a, int n) { uint s = uint(n) & 63u; if (s == 0u) return a; if (s < 32u) return uint2(a.x << s, (a.y << s) | (a.x >> (32u - s))); return uint2(0u, a.x << (s -' +
    ' 32u)); }',
    'uint2 topaz_ushr(uint2 a, int n) { uint s = uint(n) & 63u; if (s == 0u) return a; if (s < 32u) return uint2((a.x >> s) | (a.y << (32u - s)), a.y >> s); return uint2(a.y >> (s - 32u' +
    '), 0u); }',
    'bool topaz_ult(uint2 a, uint2 b) { return a.y < b.y || (a.y == b.y && a.x < b.x); }',
    'uint4 topaz_udivmod(uint2 a, uint2 b) { if (b.x == 0u && b.y == 0u) return uint4(0u, 0u, 0u, 0u); if (a.y == 0u && b.y == 0u) return uint4(a.x / b.x, 0u, a.x % b.x, 0u); uint2 q = ' +
    'uint2(0u, 0u); uint2 r = uint2(0u, 0u); [loop] for (int i = 63; i >= 0; --i) { uint carry = r.y >> 31; r = uint2(r.x << 1, (r.y << 1) | (r.x >> 31)); if (i >= 32) r.x |= (a.y >> ui' +
    'nt(i - 32)) & 1u; else r.x |= (a.x >> uint(i)) & 1u; if (carry != 0u || !topaz_ult(r, b)) { r = topaz_usub(r, b); if (i >= 32) q.y |= 1u << uint(i - 32); else q.x |= 1u << uint(i);' +
    ' } } return uint4(q, r); }',
    'uint2 topaz_uabs(int2 a) { if (a.y < 0) return topaz_usub(uint2(0u, 0u), asuint(a)); return asuint(a); }',
    'int2 topaz_make_i64(uint lo, uint hi) { return int2(asint(lo), asint(hi)); }',
    'uint2 topaz_make_u64(uint lo, uint hi) { return uint2(lo, hi); }',
    'uint2 topaz_bits(int2 a) { return asuint(a); }',
    'uint2 topaz_bits(uint2 a) { return a; }',
    'int2 topaz_add(int2 a, int2 b) { return asint(topaz_uadd(asuint(a), asuint(b))); }',
    'uint2 topaz_add(uint2 a, uint2 b) { return topaz_uadd(a, b); }',
    'int2 topaz_sub(int2 a, int2 b) { return asint(topaz_usub(asuint(a), asuint(b))); }',
    'uint2 topaz_sub(uint2 a, uint2 b) { return topaz_usub(a, b); }',
    'int2 topaz_mul(int2 a, int2 b) { return asint(topaz_umul(asuint(a), asuint(b))); }',
    'uint2 topaz_mul(uint2 a, uint2 b) { return topaz_umul(a, b); }',
    'uint2 topaz_div(uint2 a, uint2 b) { return topaz_udivmod(a, b).xy; }',
    'uint2 topaz_mod(uint2 a, uint2 b) { return topaz_udivmod(a, b).zw; }',
    'int2 topaz_div(int2 a, int2 b) { uint2 q = topaz_udivmod(topaz_uabs(a), topaz_uabs(b)).xy; if ((a.y < 0) != (b.y < 0)) q = topaz_usub(uint2(0u, 0u), q); return asint(q); }',
    'int2 topaz_mod(int2 a, int2 b) { uint2 r = topaz_udivmod(topaz_uabs(a), topaz_uabs(b)).zw; if (a.y < 0) r = topaz_usub(uint2(0u, 0u), r); return asint(r); }',
    'int2 topaz_neg(int2 a) { return asint(topaz_usub(uint2(0u, 0u), asuint(a))); }',
    'uint2 topaz_neg(uint2 a) { return topaz_usub(uint2(0u, 0u), a); }',
    'int2 topaz_not(int2 a) { return ~a; }',
    'uint2 topaz_not(uint2 a) { return ~a; }',
    'int2 topaz_and(int2 a, int2 b) { return a & b; }',
    'uint2 topaz_and(uint2 a, uint2 b) { return a & b; }',
    'int2 topaz_or(int2 a, int2 b) { return a | b; }',
    'uint2 topaz_or(uint2 a, uint2 b) { return a | b; }',
    'int2 topaz_xor(int2 a, int2 b) { return a ^ b; }',
    'uint2 topaz_xor(uint2 a, uint2 b) { return a ^ b; }',
    'int2 topaz_shl(int2 a, int n) { return asint(topaz_ushl(asuint(a), n)); }',
    'uint2 topaz_shl(uint2 a, int n) { return topaz_ushl(a, n); }',
    'uint2 topaz_shr(uint2 a, int n) { return topaz_ushr(a, n); }',
    'int2 topaz_shr(int2 a, int n) { uint s = uint(n) & 63u; if (s == 0u) return a; if (s < 32u) return int2(asint((uint(a.x) >> s) | (uint(a.y) << (32u - s))), a.y >> int(s)); return i' +
    'nt2(a.y >> int(s - 32u), a.y >> 31); }',
    'bool topaz_eq(int2 a, int2 b) { return a.x == b.x && a.y == b.y; }',
    'bool topaz_eq(uint2 a, uint2 b) { return a.x == b.x && a.y == b.y; }',
    'bool topaz_ne(int2 a, int2 b) { return a.x != b.x || a.y != b.y; }',
    'bool topaz_ne(uint2 a, uint2 b) { return a.x != b.x || a.y != b.y; }',
    'bool topaz_lt(uint2 a, uint2 b) { return topaz_ult(a, b); }',
    'bool topaz_lt(int2 a, int2 b) { return a.y < b.y || (a.y == b.y && uint(a.x) < uint(b.x)); }',
    'bool topaz_gt(uint2 a, uint2 b) { return topaz_lt(b, a); }',
    'bool topaz_gt(int2 a, int2 b) { return topaz_lt(b, a); }',
    'bool topaz_le(uint2 a, uint2 b) { return !topaz_lt(b, a); }',
    'bool topaz_le(int2 a, int2 b) { return !topaz_lt(b, a); }',
    'bool topaz_ge(uint2 a, uint2 b) { return !topaz_lt(a, b); }',
    'bool topaz_ge(int2 a, int2 b) { return !topaz_lt(a, b); }',
    'int2 topaz_i64_int(int x) { return int2(x, x >> 31); }',
    'uint2 topaz_u64_int(int x) { return asuint(int2(x, x >> 31)); }',
    'int2 topaz_i64_uint(uint x) { return int2(asint(x), 0); }',
    'uint2 topaz_u64_uint(uint x) { return uint2(x, 0u); }',
    'int2 topaz_as_i64(uint2 a) { return asint(a); }',
    'uint2 topaz_as_u64(int2 a) { return asuint(a); }',
    'int topaz_int(int2 a) { return a.x; }',
    'int topaz_int(uint2 a) { return asint(a.x); }',
    'uint topaz_uint(int2 a) { return asuint(a.x); }',
    'uint topaz_uint(uint2 a) { return a.x; }',
    'bool topaz_bool(int2 a) { return (a.x | a.y) != 0; }',
    'bool topaz_bool(uint2 a) { return (a.x | a.y) != 0u; }',
    'int topaz_index(int2 a) { if (a.y == (a.x >> 31)) return a.x; if (a.y < 0) return asint(2147483648u); return 2147483647; }',
    'int topaz_index(uint2 a) { if (a.y == 0u && a.x < 2147483648u) return asint(a.x); return 2147483647; }',
    'float topaz_float(uint2 a) { if (a.y == 0u) return float(a.x); int shift = int(firstbithigh(a.y)) + 1; uint top = topaz_ushr(a, shift).x; if ((a.x << uint(32 - shift)) != 0u && shi' +
    'ft < 32) top |= 1u; if (shift == 32 && a.x != 0u) top |= 1u; return float(top) * asfloat(uint(127 + shift) << 23); }',
    'float topaz_float(int2 a) { float m = topaz_float(topaz_uabs(a)); if (a.y < 0) return -m; return m; }',
    'uint2 topaz_umagnitude_float(float f) { uint b = asuint(f); int e = int((b >> 23) & 255u) - 127; if (e < 0) return uint2(0u, 0u); uint m = (b & 8388607u) | 8388608u; if (e <= 23) r' +
    'eturn uint2(m >> uint(23 - e), 0u); return topaz_ushl(uint2(m, 0u), e - 23); }',
    'int2 topaz_i64_float(float f) { if (isnan(f)) return int2(0, 0); if (f >= 9223372036854775808.0f) return topaz_make_i64(4294967295u, 2147483647u); if (f <= -9223372036854775808.0f)' +
    ' return topaz_make_i64(0u, 2147483648u); uint2 m = topaz_umagnitude_float(f); if (f < 0.0f) m = topaz_usub(uint2(0u, 0u), m); return asint(m); }',
    'uint2 topaz_u64_float(float f) { if (isnan(f) || f <= 0.0f) return uint2(0u, 0u); if (f >= 18446744073709551616.0f) return uint2(4294967295u, 4294967295u); return topaz_umagnitude_' +
    'float(f); }',
    '#endif');
var
  I: SizeInt;
begin
  Result := '';
  for I := Low(Lines) to High(Lines) do
    Result += Lines[I] + LineEnding;
end;

function HLSLInt64DoublePrelude: UnicodeString;
const
  Lines: array[0..12] of UnicodeString = (
    '#ifdef __hlsl_dx_compiler',
    'double topaz_double(topaz_i64 a) { return double(a); }',
    'double topaz_double(topaz_u64 a) { return double(a); }',
    'topaz_i64 topaz_i64_double(double d) { if (d != d) return 0; if (d >= 9223372036854775808.0L) return topaz_make_i64(4294967295u, 2147483647u); if (d <= -9223372036854775808.0L) ret' +
    'urn topaz_make_i64(0u, 2147483648u); return topaz_i64(d); }',
    'topaz_u64 topaz_u64_double(double d) { if (d != d || d <= 0.0L) return 0; if (d >= 18446744073709551616.0L) return topaz_make_u64(4294967295u, 4294967295u); return topaz_u64(d); }',
    '#else',
    'double topaz_udouble32(uint x) { return asdouble(x, 1127219200u) - asdouble(0u, 1127219200u); }',
    'double topaz_double(uint2 a) { return topaz_udouble32(a.y) * asdouble(0u, 1106247680u) + topaz_udouble32(a.x); }',
    'double topaz_double(int2 a) { double m = topaz_double(topaz_uabs(a)); if (a.y < 0) return -m; return m; }',
    'uint2 topaz_umagnitude_double(double d) { uint lo, hi; asuint(d, lo, hi); int e = int((hi >> 20) & 2047u) - 1023; if (e < 0) return uint2(0u, 0u); uint2 m = uint2(lo, (hi & 1048575' +
    'u) | 1048576u); if (e <= 52) return topaz_ushr(m, 52 - e); return topaz_ushl(m, e - 52); }',
    'int2 topaz_i64_double(double d) { if (d != d) return int2(0, 0); if (d >= asdouble(0u, 1138753536u)) return topaz_make_i64(4294967295u, 2147483647u); if (d <= asdouble(0u, 32862371' +
    '84u)) return topaz_make_i64(0u, 2147483648u); uint2 m = topaz_umagnitude_double(d); uint lo, hi; asuint(d, lo, hi); if ((hi >> 31) != 0u) m = topaz_usub(uint2(0u, 0u), m); return a' +
    'sint(m); }',
    'uint2 topaz_u64_double(double d) { uint lo, hi; asuint(d, lo, hi); if (d != d || (hi >> 31) != 0u) return uint2(0u, 0u); if (d >= asdouble(0u, 1139802112u)) return uint2(4294967295' +
    'u, 4294967295u); return topaz_umagnitude_double(d); }',
    '#endif');
var
  I: SizeInt;
begin
  Result := '';
  for I := Low(Lines) to High(Lines) do
    Result += Lines[I] + LineEnding;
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
  NeedsInt64, HasGlobalThreadIndex: Boolean;
  ThreadGroupSize: UInt32;
  BodyStart: SizeInt;
  Leaders: array of Boolean;
  UsesOpenCLDouble: Boolean;
  HasDoubleMath: Boolean;
  WideHLSL, UsesWideDouble: Boolean;
  Prelude: UnicodeString;

  function IsWide(AType: TTopazIRDataType): Boolean;
  begin
    Result := WideHLSL and (AType in [dtInt64, dtUInt64]);
  end;

  function WideName(AType: TTopazIRDataType): UnicodeString;
  begin
    if AType = dtInt64 then
      Result := 'topaz_i64'
    else
      Result := 'topaz_u64';
  end;

  function ConvertText(const AText: UnicodeString;
    AFrom, ATo: TTopazIRDataType): UnicodeString;
  var
    Prefix: UnicodeString;
  begin
    if IsWide(ATo) then begin
      if ATo = AFrom then
        exit(AText);
      if ATo = dtInt64 then
        Prefix := 'topaz_i64_'
      else
        Prefix := 'topaz_u64_';
      case AFrom of
        dtInt64: exit('topaz_as_u64(' + AText + ')');
        dtUInt64: exit('topaz_as_i64(' + AText + ')');
        dtInt8, dtInt16, dtInt32: exit(Prefix + 'int(' + AText + ')');
        dtUInt8, dtUInt16, dtUInt32: exit(Prefix + 'uint(' + AText + ')');
        dtBoolean: exit(Prefix + 'uint(uint(' + AText + '))');
        dtSingle: exit(Prefix + 'float(' + AText + ')');
        dtDouble: exit(Prefix + 'double(' + AText + ')');
        else
          exit(AText);
      end;
    end;
    if not IsWide(AFrom) then
      exit(AText);
    case ATo of
      dtInt8, dtInt16, dtInt32: Result := 'topaz_int(' + AText + ')';
      dtUInt8, dtUInt16, dtUInt32: Result := 'topaz_uint(' + AText + ')';
      dtBoolean: Result := 'topaz_bool(' + AText + ')';
      dtSingle: Result := 'topaz_float(' + AText + ')';
      dtDouble: Result := 'topaz_double(' + AText + ')';
      else
        Result := AText;
    end;
  end;

  function ValueText(constref AData: TTopazIRData): UnicodeString;
  begin
    if IsWide(AData.Typ) and (AData.Loc = dlImmediate) then begin
      if AData.Typ = dtInt64 then
        Result := 'topaz_make_i64('
      else
        Result := 'topaz_make_u64(';
      Result += UIntToStr(Cardinal(AData.Imm and $FFFFFFFF)) + 'u, ' +
        UIntToStr(Cardinal(AData.Imm shr 32)) + 'u)';
    end else
      Result := IRDataText(AData);
  end;

  function TypedText(constref AData: TTopazIRData;
    ATo: TTopazIRDataType): UnicodeString;
  begin
    Result := ConvertText(ValueText(AData), AData.Typ, ATo);
  end;

  function IsWideComparison(constref AInstruction: TTopazIRInstruction): Boolean;
  begin
    Result := IsWide(AInstruction.Src1.Typ) or IsWide(AInstruction.Src2.Typ);
  end;

  function WideComparison(constref AInstruction: TTopazIRInstruction): UnicodeString;
  var
    Common: TTopazIRDataType;
    Name, Symbol: UnicodeString;
  begin
    if (AInstruction.Src1.Typ = dtDouble) or (AInstruction.Src2.Typ = dtDouble) then
      Common := dtDouble
    else if (AInstruction.Src1.Typ = dtSingle) or (AInstruction.Src2.Typ = dtSingle) then
      Common := dtSingle
    else if (AInstruction.Src1.Typ = dtUInt64) or (AInstruction.Src2.Typ = dtUInt64) then
      Common := dtUInt64
    else
      Common := dtInt64;
    case AInstruction.Code of
      opCmpEqual, opJumpEqual: begin Name := 'topaz_eq'; Symbol := '=='; end;
      opCmpNotEqual, opJumpNotEqual: begin Name := 'topaz_ne'; Symbol := '!='; end;
      opCmpLess, opJumpLess: begin Name := 'topaz_lt'; Symbol := '<'; end;
      opCmpLessEqual, opJumpLessEqual: begin Name := 'topaz_le'; Symbol := '<='; end;
      opCmpGreater, opJumpGreater: begin Name := 'topaz_gt'; Symbol := '>'; end;
      else begin Name := 'topaz_ge'; Symbol := '>='; end;
    end;
    if Common in [dtInt64, dtUInt64] then
      Result := Name + '(' + TypedText(AInstruction.Src1, Common) + ', ' +
        TypedText(AInstruction.Src2, Common) + ')'
    else
      Result := '(' + TypedText(AInstruction.Src1, Common) + ' ' + Symbol + ' ' +
        TypedText(AInstruction.Src2, Common) + ')';
  end;

  function WideExpression(constref AInstruction: TTopazIRInstruction;
    out AText: UnicodeString): Boolean;
  var
    Name: UnicodeString;
    Target: TTopazIRDataType;
  begin
    Result := False;
    AText := '';
    if not WideHLSL then
      exit;
    Target := AInstruction.Dest.Typ;
    case AInstruction.Code of
      opLoad, opStore, opCnv:
        if IsWide(Target) or IsWide(AInstruction.Src1.Typ) then begin
          AText := TypedText(AInstruction.Src1, Target);
          Result := True;
        end;
      opNeg, opNot:
        if IsWide(Target) then begin
          if AInstruction.Code = opNeg then
            Name := 'topaz_neg('
          else
            Name := 'topaz_not(';
          AText := Name + TypedText(AInstruction.Src1, Target) + ')';
          Result := True;
        end;
      opCmpEqual, opCmpNotEqual, opCmpLess, opCmpLessEqual, opCmpGreater,
      opCmpGreaterEqual:
        if IsWideComparison(AInstruction) then begin
          AText := WideComparison(AInstruction);
          Result := True;
        end;
      opAdd, opSub, opMul, opDiv, opMod, opOr, opXor, opAnd:
        if IsWide(Target) then begin
          case AInstruction.Code of
            opAdd: Name := 'topaz_add(';
            opSub: Name := 'topaz_sub(';
            opMul: Name := 'topaz_mul(';
            opDiv: Name := 'topaz_div(';
            opMod: Name := 'topaz_mod(';
            opOr: Name := 'topaz_or(';
            opXor: Name := 'topaz_xor(';
            else Name := 'topaz_and(';
          end;
          AText := Name + TypedText(AInstruction.Src1, Target) + ', ' +
            TypedText(AInstruction.Src2, Target) + ')';
          Result := True;
        end;
      opShl, opShr:
        if IsWide(Target) then begin
          if AInstruction.Code = opShl then
            Name := 'topaz_shl('
          else
            Name := 'topaz_shr(';
          AText := Name + TypedText(AInstruction.Src1, Target) + ', ' +
            TypedText(AInstruction.Src2, dtInt32) + ')';
          Result := True;
        end else if IsWide(AInstruction.Src2.Typ) then begin
          if AInstruction.Code = opShl then
            Name := ' << '
          else
            Name := ' >> ';
          AText := '(' + ValueText(AInstruction.Src1) + Name +
            TypedText(AInstruction.Src2, dtInt32) + ')';
          Result := True;
        end;
    end;
  end;

  function ReadWord(const AIndex: UnicodeString; AOutput: Boolean): UnicodeString;
  begin
    if AOutput then
      Result := 'topazOutput[' + AIndex + ']'
    else
      Result := 'topazInput[' + AIndex + ']';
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
          else
            Result := 'int(' + W0 + ')';
        end;
      dtUInt8, dtUInt16, dtUInt32: Result := W0;
      dtBoolean: Result := '(' + W0 + ' != 0u)';
      dtSingle:
        case ATarget of
          gkstHLSL: Result := 'asfloat(' + W0 + ')';
          gkstMetal: Result := 'as_type<float>(' + W0 + ')';
          gkstOpenCL: Result := 'as_float(' + W0 + ')';
          else
            Result := 'uintBitsToFloat(' + W0 + ')';
        end;
      dtDouble:
        if ATarget = gkstHLSL then
          Result := 'asdouble(' + W0 + ', ' + W1 + ')'
        else if ATarget = gkstOpenCL then
          Result := 'as_double(ulong(' + W0 + ') | (ulong(' + W1 + ') << 32))'
        else
          Result := 'packDouble2x32(uvec2(' + W0 + ', ' + W1 + '))';
      dtInt64, dtUInt64:
        if ATarget = gkstHLSL then begin
          if AType = dtInt64 then
            Result := 'topaz_make_i64(' + W0 + ', ' + W1 + ')'
          else
            Result := 'topaz_make_u64(' + W0 + ', ' + W1 + ')';
        end else if ATarget = gkstMetal then begin
          Result := '(ulong(' + W0 + ') | (ulong(' + W1 + ') << 32))';
          if AType = dtInt64 then
            Result := 'as_type<long>(' + Result + ')';
        end else if ATarget = gkstOpenCL then begin
          Result := '(ulong(' + W0 + ') | (ulong(' + W1 + ') << 32))';
          if AType = dtInt64 then
            Result := 'as_long(' + Result + ')';
        end else begin
          Result := '(uint64_t(' + W0 + ') | (uint64_t(' + W1 + ') << 32))';
          if AType = dtInt64 then
            Result := 'int64_t(' + Result + ')';
        end;
      else
        raise EArgumentException.Create(TopazMessage(tmUnsupportedGPUBufferValue));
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
          else
            Bits := 'floatBitsToUint(' + AValue + ')';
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
        if ATarget = gkstHLSL then
          exit(AIndent + 'uint2 topazBits = topaz_bits(' + AValue + '); ' + W0 +
            ' = topazBits.x; ' + W1 + ' = topazBits.y;');
        if ATarget in [gkstMetal, gkstOpenCL] then
          Bits := 'ulong(' + AValue + ')'
        else
          Bits := 'uint64_t(' + AValue + ')';
        Result := AIndent + W0 + ' = uint(' + Bits + '); ' + W1 +
          ' = uint(' + Bits + ' >> 32);';
      end;
      else
        raise EArgumentException.Create(TopazMessage(tmUnsupportedGPUBufferValue));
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
    if IsWide(AIndex.Typ) then
      IndexText := 'topaz_index(' + ValueText(AIndex) + ')'
    else
      IndexText := IRDataText(AIndex);
    Result := '        bool topazValid = true; uint topazPos = 0u;' +
      LineEnding;
    if (AIndex.Typ = dtInt64) and (ATarget <> gkstHLSL) then begin
      if ATarget in [gkstMetal, gkstOpenCL] then
        LimitType := 'long'
      else
        LimitType := 'int64_t';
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
        secCustom, [TopazMessage(tmGPUKernelsCannotCaptureOuterVariables)]);

    VariableName := IRDataName(AData);
    if VariableNames.IndexOf(VariableName) >= 0 then
      exit;
    try
      if IsWide(AData.Typ) then
        VariableType := WideName(AData.Typ)
      else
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
      else
        Result := '';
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
          if ATarget in [gkstMetal, gkstOpenCL] then
            Result := 'fmod'
          else
            Result := 'topaz_fmod';
        end else
          Result := '%';
      opPow:
        if AType in IR_DATATYPE_FLOATS then
          Result := 'pow'
        else
          Result := '';
      opShl: Result := '<<';
      opShr: Result := '>>';
      opOr:
        if AType = dtBoolean then
          Result := '||'
        else
          Result := '|';
      opXor:
        if AType = dtBoolean then
          Result := '!='
        else
          Result := '^';
      opAnd:
        if AType = dtBoolean then
          Result := '&&'
        else
          Result := '&';
      else
        Result := '';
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
      else
        exit(IRDataText(AData));
    end;
    Move(Value, Bits, SizeOf(Bits));
    Result := IRDataText(TTopazIRData.Create(dtDouble, dlImmediate, Bits));
  end;

  function IsDoubleOperation(constref AInstruction: TTopazIRInstruction): Boolean;
  begin
    Result := (AInstruction.Dest.Typ = dtDouble) or
      (AInstruction.Src1.Typ = dtDouble) or (AInstruction.Src2.Typ = dtDouble);
  end;

  function ShaderMath(constref AInstruction: TTopazIRInstruction;
    const AOperand: UnicodeString): UnicodeString;
  const
    Names: array[TTopazGPUMathFunction] of UnicodeString = ('abs', 'sqrt',
      'exp', 'log', 'log2', 'log10', 'sin', 'cos', 'tan', 'asin', 'acos',
      'atan', 'sinh', 'cosh', 'tanh');
    DoubleNames: array[TTopazGPUMathFunction] of UnicodeString = ('abs',
      'sqrt', 'exp', 'ln', 'log2', 'log10', 'sin', 'cos', 'tan', 'asin',
      'acos', 'atan', 'sinh', 'cosh', 'tanh');
  var
    MathFunction: TTopazGPUMathFunction;
  begin
    MathFunction := TTopazGPUMathFunction(AInstruction.Src2.Imm);
    if (ATarget in [gkstHLSL, gkstVulkanGLSL]) and
       (AInstruction.Dest.Typ = dtDouble) then
      exit('topaz_d' + DoubleNames[MathFunction] + '(' + AOperand + ')');
    if (MathFunction = gmfAbs) and (ATarget in [gkstMetal, gkstOpenCL]) then
      exit('fabs(' + AOperand + ')');
    if (MathFunction = gmfLog10) and (ATarget = gkstVulkanGLSL) then
      exit('(log(' + AOperand + ') * 0.4342944819032518)');
    Result := Names[MathFunction] + '(' + AOperand + ')';
  end;

  function ShaderExpression(constref AInstruction: TTopazIRInstruction):
    UnicodeString;
  var
    LeftText, RightText, OperatorName, CastType: UnicodeString;
  begin
    if AInstruction.Code = opGlobalThreadIndex then
      exit(ConvertText('int(topazGlobalThreadIndex)', dtInt32, AInstruction.Dest.Typ));
    if WideExpression(AInstruction, Result) then
      exit;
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
      opMath:
        Result := ShaderMath(AInstruction, LeftText);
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
            [
                TopazMessage(tmGPUKernelOperationIsNotSupported, [IRCodeName(AInstruction.Code)])]);
        if (AInstruction.Code = opPow) and
          (AInstruction.Dest.Typ = dtDouble) and
          (ATarget in [gkstHLSL, gkstVulkanGLSL]) then
          Result := 'topaz_dpow(' + LeftText + ', ' + RightText + ')'
        else if AInstruction.Code = opPow then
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
          secCustom, [
              TopazMessage(tmGPUKernelOperationIsNotSupported, [IRCodeName(AInstruction.Code)])]);
    end;
  end;

  function ShaderInstruction(constref AInstruction: TTopazIRInstruction;
    AIndex: SizeInt; AContinues: Boolean): UnicodeString;
  var
    Destination, TargetText, IndexText, NextText: UnicodeString;
    Target: Int64;
    ElementType: TTopazIRDataType;
    WordCount: Integer;
  begin
    Destination := '';
    if AInstruction.Code in [opLoad, opStore, opCnv, opNeg, opNot, opAdd,
      opSub, opMul, opDiv, opMod, opPow, opShl, opShr, opOr, opXor, opAnd,
      opCmpEqual, opCmpNotEqual, opCmpLess, opCmpLessEqual, opCmpGreater,
    opCmpGreaterEqual, opGlobalThreadIndex, opMath] then
      Destination := IRDataText(AInstruction.Dest);
    case AInstruction.Code of
      opLoad, opStore, opCnv, opNeg, opNot,
      opAdd, opSub, opMul, opDiv, opMod, opPow, opShl, opShr, opOr, opXor,
      opAnd, opCmpEqual, opCmpNotEqual, opCmpLess, opCmpLessEqual,
    opCmpGreater, opCmpGreaterEqual, opGlobalThreadIndex, opMath:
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
        if IsWideComparison(AInstruction) then
          TargetText := WideComparison(AInstruction);
        Result := '        topazPc = ' + TargetText + ' ? ' +
          IntToStr(Target) + ' : ' + IntToStr(AIndex + 1) + ';';
      end;
      opRet:
        Result := '        topazPc = ' + IntToStr(Count) + ';';
      opArraySize:
        Result := ArraySetup(AInstruction.Src1) +
          '        ' + IRDataText(AInstruction.Dest) +
          ' = ' + ConvertText('int(topazLen)', dtInt32, AInstruction.Dest.Typ) +
          ';' + LineEnding +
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
        if ElementType = dtDouble then
          WordCount := 2
        else
          WordCount := 1;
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
        if ElementType = dtDouble then
          WordCount := 2
        else
          WordCount := 1;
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
          secCustom, [
              TopazMessage(tmGPUKernelOperationIsNotSupported, [IRCodeName(AInstruction.Code)])]);
    end;
    NextText := '        topazPc = ' + IntToStr(AIndex + 1) + ';';
    if AContinues and (Length(Result) >= Length(NextText)) and
       (Copy(Result, Length(Result) - Length(NextText) + 1,
         Length(NextText)) = NextText) then
      SetLength(Result, Length(Result) - Length(NextText));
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
        secCustom, [TopazMessage(tmInvalidGPUKernelBranchTarget)]);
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
        opArrayCopy, opGlobalThreadIndex, opMath:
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
            [
                TopazMessage(tmGPUKernelOperationIsNotSupported, [IRCodeName(Instruction.Code)])]);
      end;
    end;
  end;

begin
  AUsesGlobalThreadIndex := False;
  if not Assigned(AStatement) then
    raise EArgumentException.Create(TopazMessage(tmAKernelFunctionIsRequired));
  if AStatement.Prototype.Flags * [fpfMethod, fpfAsync, fpfGenerator,
    fpfVariadic, fpfMappedArgs, fpfNative, fpfExternal] <> [] then
    raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
      secCustom, [TopazMessage(tmGPUKernelsMustBeNonMethodFunctions)]);

  Context := CompileFunctionIR(AVM, AEmitter, AModuleID, AStatement, True);
  VariableNames := TStringList.Create;
  VariableTypes := TStringList.Create;
  try
    if Context.ReturnType = dtUnused then
      raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
        secCustom, [TopazMessage(tmGPUKernelsMustReturnAScalarOr)]);
    try
      IRDataTypeName(Context.ReturnType, ATarget, True);
    except
      on E: EArgumentException do
        raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
          secCustom, [E.Message]);
    end;

    NeedsInt64 := Context.ReturnType in [dtInt64, dtUInt64];
    WideHLSL := False;
    UsesWideDouble := Context.ReturnType in [dtDouble, dtArrayDouble];
    if ATarget = gkstHLSL then begin
      WideHLSL := NeedsInt64;
      for I := 0 to High(Context.Params) do begin
        WideHLSL := WideHLSL or (Context.Params[I].Data.Typ in [dtInt64, dtUInt64]);
        UsesWideDouble := UsesWideDouble or
          (Context.Params[I].Data.Typ in [dtDouble, dtArrayDouble]);
      end;
      VariableIterator := Context.Variables.First;
      while VariableIterator.IsPresent do begin
        Data := VariableIterator.Node^.Value.Data;
        if (VariableIterator.Node^.Value.Name <> 'RESULT') and
           (Data.Typ in [dtInt64, dtUInt64]) then
          WideHLSL := True;
        VariableIterator.Next;
      end;
      for I := 0 to Context.Instructions.Size - 1 do begin
        Data := Context.Instructions[I].Src1;
        if (Data.Loc = dlImmediate) and
           (((Data.Typ = dtInt64) and ((Int64(Data.Imm) < Low(LongInt)) or
             (Int64(Data.Imm) > High(LongInt)))) or
            ((Data.Typ = dtUInt64) and (Data.Imm > High(LongWord)))) then
          WideHLSL := True;
        Data := Context.Instructions[I].Src2;
        if (Data.Loc = dlImmediate) and
           (((Data.Typ = dtInt64) and ((Int64(Data.Imm) < Low(LongInt)) or
             (Int64(Data.Imm) > High(LongInt)))) or
            ((Data.Typ = dtUInt64) and (Data.Imm > High(LongWord)))) then
          WideHLSL := True;
        UsesWideDouble := UsesWideDouble or
          (Context.Instructions[I].Dest.Typ = dtDouble) or
          (Context.Instructions[I].Src1.Typ = dtDouble) or
          (Context.Instructions[I].Src2.Typ = dtDouble);
      end;
    end;
    FirstArray := -1;
    for I := 0 to High(Context.Params) do begin
      if (FirstArray < 0) and (Context.Params[I].Data.Typ in IR_DATATYPE_ARRAYS) then
        FirstArray := I;
      if Context.Params[I].Data.Ref then
        raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
          secCustom, [TopazMessage(tmGPUKernelParametersCannotBePassedBy)]);
      try
        IRDataTypeName(Context.Params[I].Data.Typ, ATarget, True);
      except
        on E: EArgumentException do
          raise ETopazSyntaxError.Create(AStatement.StartPos,
            AStatement.EndPos, secCustom, [E.Message]);
      end;
      NeedsInt64 := NeedsInt64 or
        (Context.Params[I].Data.Typ in [dtInt64, dtUInt64]);
      AddVariableDeclaration(Context.Params[I].Data);
    end;
    if (Context.ReturnType in IR_DATATYPE_ARRAYS) and (FirstArray < 0) then
      raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
        secCustom, [TopazMessage(tmGPUArrayResultsRequireAnArrayArgument)]);
    if ATarget = gkstMetal then begin
      if Context.ReturnType in [dtDouble, dtArrayDouble] then
        exit('');
      for I := 0 to High(Context.Params) do
        if Context.Params[I].Data.Typ in [dtDouble, dtArrayDouble] then
          exit('');
    end;

    ThreadGroupSize := UInt32(AThreadGroupX) * AThreadGroupY * AThreadGroupZ;
    if (AThreadGroupX = 0) or (AThreadGroupY = 0) or
       (AThreadGroupZ = 0) or (AThreadGroupZ > 64) or
       (ThreadGroupSize > 1024) then
      raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
        secCustom, [TopazMessage(tmInvalidGPUKernelThreadgroupDimensions)]);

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
        exit('');
      NeedsInt64 := NeedsInt64 or
        (Context.Instructions[I].Dest.Typ in [dtInt64, dtUInt64]) or
        (Context.Instructions[I].Src1.Typ in [dtInt64, dtUInt64]) or
        (Context.Instructions[I].Src2.Typ in [dtInt64, dtUInt64]);
    end;
    AUsesGlobalThreadIndex := HasGlobalThreadIndex;
    if HasGlobalThreadIndex and
       not (Context.ReturnType in IR_DATATYPE_ARRAYS) then
      raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
        secCustom, [TopazMessage(tmGlobalThreadIndexRequiresAnArrayReturningKernel)]);

    if not Context.Variables.FindOnly('RESULT', ResultVariable) then
      raise ETopazSyntaxError.Create(AStatement.StartPos, AStatement.EndPos,
        secCustom, [TopazMessage(tmGPUKernelResultVariableIsMissing)]);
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
      if VariableTypes[I] = 'bool' then
        ZeroText := 'false'
      else
        ZeroText := '0';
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
      if Context.ReturnType = dtArrayDouble then
        J := 2
      else
        J := 1;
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
      SetLength(Leaders, Count + 1);
      for I := 0 to Count do
        Leaders[I] := (I = 0) or (I = Count);
      for I := 0 to Count - 1 do
        if Context.Instructions[I].Code in [opJump, opJumpEqual, opJumpNotEqual,
          opJumpGreater, opJumpGreaterEqual, opJumpLess, opJumpLessEqual,
          opRet] then begin
          Leaders[I + 1] := True;
          if Context.Instructions[I].Code <> opRet then
            Leaders[SizeInt(Context.Instructions[I].Dest.Imm)] := True;
        end;
      for I := 0 to Count - 1 do begin
        if Leaders[I] then
          Result += '      case ' + IntToStr(I) + ': {' + LineEnding;
        Result += '        {' + LineEnding +
          ShaderInstruction(Context.Instructions[I], I, not Leaders[I + 1]) +
          LineEnding + '        }' + LineEnding;
        if Leaders[I + 1] then
          Result += '        break;' + LineEnding + '      }' + LineEnding;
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

    HasDoubleMath := False;
    for I := 0 to Count - 1 do
      if (Context.Instructions[I].Code = opMath) and
         (Context.Instructions[I].Dest.Typ = dtDouble) then
        HasDoubleMath := True;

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

    if (ATarget in [gkstHLSL, gkstVulkanGLSL]) and
       ((Pos('topaz_dpow(', Result) > 0) or HasDoubleMath) then begin
      if ATarget = gkstHLSL then
        Insert(ShaderDoubleMathPrelude(False), Result, Pos('[numthreads', Result))
      else
        Insert(ShaderDoubleMathPrelude(True), Result, Pos('void main', Result));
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

    if WideHLSL then begin
      Prelude := HLSLInt64Prelude;
      if UsesWideDouble then
        Prelude += HLSLInt64DoublePrelude;
      Insert(Prelude, Result, Pos('StructuredBuffer<uint> topazInput', Result));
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
