{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

function ShaderDoubleConstants(const ALine: UnicodeString): UnicodeString;
var
  Start, Stop, Code: SizeInt;
  Token: String;
  Bits: QWord;
  Value: Double;
begin
  Result := ALine;
  repeat
    Start := Pos('<', Result);
    while (Start > 0) and not ((Start < Length(Result)) and
      (Result[Start + 1] = '<')) do
      Start := Pos('<', Result, Start + 2);
    if Start = 0 then
      break;
    Stop := Pos('>>', Result, Start + 2);
    if Stop = 0 then
      break;
    Token := String(Copy(Result, Start + 2, Stop - Start - 2));
    if (Length(Token) > 0) and (Token[1] = '$') then
      Bits := StrToQWord(Token)
    else begin
      Val(Token, Value, Code);
      Bits := PQWord(@Value)^;
    end;
    Result := Copy(Result, 1, Start - 1) + 'topazDouble(' +
      UIntToStr(Bits and $FFFFFFFF) + 'u, ' + UIntToStr(Bits shr 32) + 'u)' +
      Copy(Result, Stop + 2, Length(Result));
  until False;
end;

function ShaderDoubleMathPrelude(AGLSL: Boolean): UnicodeString;
const
  HLSLBits: array[0..3] of UnicodeString = (
    'uint topaz_hi(double x) { uint lo, hi; asuint(x, lo, hi); return hi; }',
    'uint topaz_lo(double x) { uint lo, hi; asuint(x, lo, hi); return lo; }',
    'double topaz_bits64(uint lo, uint hi) { return asdouble(lo, hi); }',
    'double topaz_dtrunc(double x) { uint lo = topaz_lo(x), hi = topaz_hi(x); int e = int((hi >> 20) & 2047u) - 1023; if (e < 0) { hi &= 2147483648u; lo = 0u; } else if (e < 20) { hi &= ~(1048575u >> e); lo = 0u; } else if (e < 52) { lo &= ~(4294967295u >> (e - 20)); } return asdouble(lo, hi); }'
  );
  GLSLBits: array[0..3] of UnicodeString = (
    'uint topaz_hi(double x) { return unpackDouble2x32(x).y; }',
    'uint topaz_lo(double x) { return unpackDouble2x32(x).x; }',
    'double topaz_bits64(uint lo, uint hi) { return packDouble2x32(uvec2(lo, hi)); }',
    'double topaz_dtrunc(double x) { return trunc(x); }'
  );
  Common: array[0..5] of UnicodeString = (
    'bool topaz_disnan(double x) { uint hi = topaz_hi(x); return (hi & 2146435072u) == 2146435072u && ((hi & 1048575u) != 0u || topaz_lo(x) != 0u); }',
    'bool topaz_disinf(double x) { return (topaz_hi(x) & 2147483647u) == 2146435072u && topaz_lo(x) == 0u; }',
    'double topaz_dabs(double x) { return topaz_bits64(topaz_lo(x), topaz_hi(x) & 2147483647u); }',
    'double topaz_dpow2(int k) { return topaz_bits64(0u, uint(k + 1023) * 1048576u); }',
    'double topaz_dldexp(double x, int k) { int a = k / 2; return x * topaz_dpow2(a) * topaz_dpow2(k - a); }',
    'int topaz_dexponent(double x) { return int((topaz_hi(x) >> 20) & 2047u) - 1023; }'
  );
  HLSLSqrt: array[0..12] of UnicodeString = (
    'double topaz_dsqrt(double x) {',
    '  if (topaz_disnan(x)) return x;',
    '  if (x < <<0>>) return <<$7FF8000000000000>>;',
    '  if (x == <<0>> || topaz_disinf(x)) return x;',
    '  int adjust = 0;',
    '  if ((topaz_hi(x) & 2146435072u) == 0u) { x = x * <<18014398509481984>>; adjust = -27; }',
    '  int k = topaz_dexponent(x);',
    '  if ((k & 1) != 0) k = k - 1;',
    '  double m = topaz_dldexp(x, -k);',
    '  double y = double(sqrt(float(m)));',
    '  y = <<0.5>> * (y + m / y); y = <<0.5>> * (y + m / y); y = <<0.5>> * (y + m / y);',
    '  return topaz_dldexp(y, k / 2 + adjust);',
    '}'
  );
  GLSLSqrt: array[0..0] of UnicodeString = (
    'double topaz_dsqrt(double x) { return sqrt(x); }'
  );
  Functions: array[0..113] of UnicodeString = (
    'double topaz_dexp(double x) {',
    '  if (topaz_disnan(x)) return x;',
    '  if (x > <<709.782712893384>>) return <<$7FF0000000000000>>;',
    '  if (x < <<-745.1332191019412>>) return <<0>>;',
    '  int k = int(x * <<1.4426950408889634>> + (x < <<0>> ? <<-0.5>> : <<0.5>>));',
    '  double r = (x - double(k) * <<$3FE62E42FEE00000>>) - double(k) * <<$3DEA39EF35793C76>>;',
    '  double p = <<1.6059043836821613e-10>>;',
    '  p = p * r + <<2.08767569878681e-09>>;',
    '  p = p * r + <<2.505210838544172e-08>>;',
    '  p = p * r + <<2.755731922398589e-07>>;',
    '  p = p * r + <<2.7557319223985893e-06>>;',
    '  p = p * r + <<2.48015873015873e-05>>;',
    '  p = p * r + <<0.0001984126984126984>>;',
    '  p = p * r + <<0.001388888888888889>>;',
    '  p = p * r + <<0.008333333333333333>>;',
    '  p = p * r + <<0.041666666666666664>>;',
    '  p = p * r + <<0.16666666666666666>>;',
    '  p = p * r + <<0.5>>;',
    '  p = p * r + <<1>>;',
    '  p = p * r + <<1>>;',
    '  return topaz_dldexp(p, k);',
    '}',
    'double topaz_dlog(double x, int base) {',
    '  if (topaz_disnan(x)) return x;',
    '  if (x < <<0>>) return <<$7FF8000000000000>>;',
    '  if (x == <<0>>) return <<$FFF0000000000000>>;',
    '  if (topaz_disinf(x)) return x;',
    '  int e = 0;',
    '  if ((topaz_hi(x) & 2146435072u) == 0u) { x = x * <<18014398509481984>>; e = -54; }',
    '  e = e + topaz_dexponent(x);',
    '  double m = topaz_bits64(topaz_lo(x), (topaz_hi(x) & 1048575u) | 1072693248u);',
    '  if (m > <<1.4142135623730951>>) { m = m * <<0.5>>; e = e + 1; }',
    '  double s = (m - <<1>>) / (m + <<1>>);',
    '  double z = s * s;',
    '  double p = <<0.047619047619047616>>;',
    '  p = p * z + <<0.05263157894736842>>;',
    '  p = p * z + <<0.058823529411764705>>;',
    '  p = p * z + <<0.06666666666666667>>;',
    '  p = p * z + <<0.07692307692307693>>;',
    '  p = p * z + <<0.09090909090909091>>;',
    '  p = p * z + <<0.1111111111111111>>;',
    '  p = p * z + <<0.14285714285714285>>;',
    '  p = p * z + <<0.2>>;',
    '  p = p * z + <<0.3333333333333333>>;',
    '  double f = <<2>> * s + <<2>> * s * z * p;',
    '  if (base == 2) return double(e) + f * <<1.4426950408889634>>;',
    '  double n = double(e) * <<$3FE62E42FEE00000>> + (f + double(e) * <<$3DEA39EF35793C76>>);',
    '  if (base == 10) return n * <<0.4342944819032518>>;',
    '  return n;',
    '}',
    'double topaz_dln(double x) { return topaz_dlog(x, 0); }',
    'double topaz_dlog2(double x) { return topaz_dlog(x, 2); }',
    'double topaz_dlog10(double x) { return topaz_dlog(x, 10); }',
    'double topaz_dtrig(double x, int which) {',
    '  if (topaz_disnan(x) || topaz_disinf(x)) return <<$7FF8000000000000>>;',
    '  if (topaz_dabs(x) > <<1000000000>>) x = x - topaz_dtrunc(x * <<0.15915494309189535>>) * <<6.283185307179586>>;',
    '  int n = int(x * <<0.6366197723675814>> + (x < <<0>> ? <<-0.5>> : <<0.5>>));',
    '  double k = double(n);',
    '  double r = ((x - k * <<$3FF921FB54400000>>) - k * <<$3DD0B4611A600000>>) - k * <<$3BA3198A2E000000>>;',
    '  r = r - k * <<8.4784276603689e-32>>;',
    '  double z = r * r;',
    '  double s = r + r * z * (<<-0.16666666666666632>> + z * (<<0.00833333333332249>> + z * (<<-0.0001984126982985795>> + z * (<<2.7557313707070068e-06>> + z * (<<-2.5050760253406863e-08>> + z * <<1.58969099521155e-10>>)))));',
    '  double c = <<1>> - <<0.5>> * z + z * z * (<<0.0416666666666666>> + z * (<<-0.001388888888887411>> + z * (<<2.480158728947673e-05>> + z * (<<-2.7557314351390663e-07>> + z * (<<2.087572321298175e-09>> + z * <<-1.1359647557788195e-11>>)))));',
    '  int q = n & 3;',
    '  double sine = q == 0 ? s : q == 1 ? c : q == 2 ? -s : -c;',
    '  double cosine = q == 0 ? c : q == 1 ? -s : q == 2 ? -c : s;',
    '  if (which == 0) return sine;',
    '  if (which == 1) return cosine;',
    '  return sine / cosine;',
    '}',
    'double topaz_dsin(double x) { return topaz_dtrig(x, 0); }',
    'double topaz_dcos(double x) { return topaz_dtrig(x, 1); }',
    'double topaz_dtan(double x) { return topaz_dtrig(x, 2); }',
    'double topaz_datan(double x) {',
    '  if (topaz_disnan(x) || x == <<0>>) return x;',
    '  double t = topaz_dabs(x);',
    '  bool inverted = t > <<1>>;',
    '  if (inverted) t = topaz_disinf(t) ? <<0>> : <<1>> / t;',
    '  t = t / (<<1>> + topaz_dsqrt(<<1>> + t * t));',
    '  t = t / (<<1>> + topaz_dsqrt(<<1>> + t * t));',
    '  double z = t * t;',
    '  double p = <<-0.043478260869565216>>;',
    '  p = p * z + <<0.047619047619047616>>;',
    '  p = p * z + <<-0.05263157894736842>>;',
    '  p = p * z + <<0.058823529411764705>>;',
    '  p = p * z + <<-0.06666666666666667>>;',
    '  p = p * z + <<0.07692307692307693>>;',
    '  p = p * z + <<-0.09090909090909091>>;',
    '  p = p * z + <<0.1111111111111111>>;',
    '  p = p * z + <<-0.14285714285714285>>;',
    '  p = p * z + <<0.2>>;',
    '  p = p * z + <<-0.3333333333333333>>;',
    '  double r = <<4>> * (t + t * z * p);',
    '  if (inverted) r = <<1.5707963267948966>> - r;',
    '  return x < <<0>> ? -r : r;',
    '}',
    'double topaz_dasin(double x) {',
    '  if (topaz_disnan(x)) return x;',
    '  if (topaz_dabs(x) > <<1>>) return <<$7FF8000000000000>>;',
    '  if (topaz_dabs(x) == <<1>>) return x * <<1.5707963267948966>>;',
    '  return topaz_datan(x / topaz_dsqrt((<<1>> - x) * (<<1>> + x)));',
    '}',
    'double topaz_dacos(double x) {',
    '  if (topaz_disnan(x)) return x;',
    '  if (topaz_dabs(x) > <<1>>) return <<$7FF8000000000000>>;',
    '  if (x == <<-1>>) return <<3.141592653589793>>;',
    '  return <<2>> * topaz_datan(topaz_dsqrt((<<1>> - x) / (<<1>> + x)));',
    '}',
    'double topaz_dsinhcosh(double x, int which) {',
    '  if (topaz_disnan(x)) return x;',
    '  double a = topaz_dabs(x);',
    '  double sine, cosine;',
    '  if (a > <<22>>) { sine = topaz_dexp(a - <<0.6931471805599453>>); cosine = sine; if (which == 2) { sine = <<1>>; cosine = <<1>>; } }',
    '  else { double e = topaz_dexp(a); double i = <<1>> / e; sine = <<0.5>> * (e - i); cosine = <<0.5>> * (e + i); }'
  );
  Tail: array[0..15] of UnicodeString = (
    '  if (a < <<0.5>>) { double z = a * a; sine = a + a * z * (<<0.16666666666666666>> + z * (<<0.008333333333333333>> + z * (<<0.0001984126984126984>> + z * (<<2.7557319223985893e-06>> + z * (<<2.505210838544172e-08>> + z * <<1.6059043836821613e-10>>))))); }',
    '  if (which == 1) return cosine;',
    '  double r = which == 0 ? sine : sine / cosine;',
    '  return x < <<0>> ? -r : r;',
    '}',
    'double topaz_dsinh(double x) { return topaz_dsinhcosh(x, 0); }',
    'double topaz_dcosh(double x) { return topaz_dsinhcosh(x, 1); }',
    'double topaz_dtanh(double x) { return topaz_dsinhcosh(x, 2); }',
    'double topaz_dpow(double x, double y) {',
    '  if (x == <<0>> && y == <<0>>) return <<$7FF8000000000000>>; if (y == <<0>> || x == <<1>>) return <<1>>;',
    '  if (topaz_disnan(x) || topaz_disnan(y)) return <<$7FF8000000000000>>;',
    '  bool whole = !topaz_disinf(y) && topaz_dtrunc(y) == y;',
    '  if (whole && topaz_dabs(y) <= <<1024>>) { int n = int(topaz_dabs(y)); double base = x; double r = <<1>>; while (n > 0) { if ((n & 1) != 0) r = r * base; n = n >> 1; if (n > 0) base = base * base; } return y < <<0>> ? <<1>> / r : r; }',
    '  if (x == <<0>>) return y > <<0>> ? <<0>> : <<$7FF0000000000000>>;',
    '  if (x < <<0>> && !whole && !topaz_disinf(y)) return <<$7FF8000000000000>>;',
    '  double r = topaz_dexp(y * topaz_dln(topaz_dabs(x))); if (x < <<0>> && whole && topaz_dtrunc(y * <<0.5>>) * <<2>> != y) r = -r; return r; }'
  );

  function Join(const ALines: array of UnicodeString): UnicodeString;
  var
    I: SizeInt;
  begin
    Result := '';
    for I := Low(ALines) to High(ALines) do
      Result += ShaderDoubleConstants(ALines[I]) + LineEnding;
  end;

begin
  if AGLSL then
    Result := Join(GLSLBits) + Join(Common) + Join(GLSLSqrt)
  else
    Result := Join(HLSLBits) + Join(Common) + Join(HLSLSqrt);
  Result += Join(Functions) + Join(Tail);
end;
