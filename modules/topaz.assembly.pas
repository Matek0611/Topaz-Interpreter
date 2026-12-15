{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Assembly Language Implementation
}

unit Topaz.Assembly;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}
{$modeswitch typehelpers}

interface

uses
  Classes, SysUtils, Topaz.ErrorMessages;

type

  { ETopazAsm }

  ETopazAsm = class(Exception)
  public
    Line: SizeInt;
    Text: UnicodeString;
    constructor Create(ALine: SizeInt; const AMessage: UnicodeString);
  end;

  TTopazAsmWords = array of UInt32;
  TTopazAsmBytes = array of Byte;

  { TTopazAsmParam }

  TTopazAsmParam = record
    Name, TypeName, ElementName: UnicodeString;
  end;
  TTopazAsmParams = array of TTopazAsmParam;

  { TTopazAsmContext }

  TTopazAsmContext = record
    FirstLine: SizeInt;
    IsFunction: Boolean;
    IsGenerator: Boolean;
    ReturnType: UnicodeString;
    Params: TTopazAsmParams;
  end;

function TopazAsmAssemble(const ASource: UnicodeString;
  const AContext: TTopazAsmContext; out AWords: TTopazAsmWords;
  out ANative: TTopazAsmBytes): UnicodeString;

function TopazAsmWordClass(const AWord: UnicodeString): Char;
function TopazAsmMnemonics: UnicodeString;
function TopazAsmRegisters: UnicodeString;
function TopazAsmDescribe(const AWord: UnicodeString): UnicodeString;
function TopazAsmForm(const AWord: UnicodeString; out AKinds: UnicodeString): UnicodeString;
function TopazAsmParamRegister(const ATypeName: UnicodeString; var AInt, AFloat, AObject: Integer): UnicodeString;

implementation

{$if defined(CPUX86_64) or defined(CPUAARCH64)}
  {$define TOPAZ_ASM_NATIVE}
{$endif}

{$ifdef TOPAZ_ASM_NATIVE}
uses
  Topaz.JIT;
{$endif}

type
  TTopazAsmOp = (
    aoNop, aoMov, aoLdr, aoStr, aoCvt, aoCvts, aoPush, aoPop, aoCsel,
    aoAdd, aoSub, aoMul, aoSdiv, aoUdiv, aoSrem, aoUrem, aoNeg, aoAbs,
    aoAnd, aoOrr, aoEor, aoMvn, aoLsl, aoLsr, aoAsr, aoRor,
    aoSmin, aoSmax, aoUmin, aoUmax, aoClz, aoCtz, aoCnt, aoRev,
    aoFadd, aoFsub, aoFmul, aoFdiv, aoFsqrt, aoFmin, aoFmax, aoFmadd,
    aoCmp, aoFcmp, aoBcond, aoCbz, aoCbnz, aoB, aoBl, aoBlr, aoRet, aoNew,
    aoYield, aoWait, aoLen, aoCpy, aoSet, aoMovi, aoDup, aoAddv,
    aoLdadd, aoCas, aoDmb, aoInc, aoDec, aoSgn, aoCast,
    aoBic, aoSqadd, aoSqsub, aoUqadd, aoUqsub, aoCmeq, aoCmgt, aoCmge, aoCmhi, aoCmhs,
    aoFcmeq, aoFcmgt, aoFcmge, aoBsl, aoIns, aoUmov, aoSmov, aoZip1, aoZip2, aoUzp1, aoUzp2, aoTrn1,
    aoTrn2, aoExt, aoSmaxv, aoSminv, aoUmaxv, aoUminv, aoFmaxv, aoFminv, aoScvtf, aoFcvtzs, aoSxtl, aoUxtl, aoFrintz, aoFrintm, aoFrintp, aoFrintn
  );

  TTopazAsmType = (atW, atX, atS, atD, atO, atV4S, atV4I, atV2D, atV2L, atV8H, atV16B, atNone);

  TTopazAsmCond = (acEq, acNe, acLt, acLe, acGt, acGe, acLo, acLs, acHi, acHs, acNone);

  TTopazAsmFormat = (afR, afI, afW, afC, afJ);

  TTopazAsmFile = (rfInt, rfFloat, rfObject);

  TTopazAsmPoolKind = (pkLiteral, pkMemory, pkCall, pkType);

  TTopazAsmIndexKind = (ixNone, ixRegister, ixConstant);

  { TTopazAsmReg }

  TTopazAsmReg = record
    Typ: TTopazAsmType;
    Num: Integer;
  end;

  { TTopazAsmPoolItem }

  TTopazAsmPoolItem = record
    Kind: TTopazAsmPoolKind;
    Text: UnicodeString;
    Index: TTopazAsmIndexKind;
    IndexReg: TTopazAsmReg;
    IndexValue: UnicodeString;
    ObjectBase: Integer;
    HasResult, CalleeInRegister: Boolean;
    ResultReg, CalleeReg: TTopazAsmReg;
    Args: array of TTopazAsmReg;
  end;

  { TTopazAsmInstruction }

  TTopazAsmInstruction = record
    Op: TTopazAsmOp;
    Typ: TTopazAsmType;
    Rd, Ra, Rb, Ext: Integer;
    Immediate: Boolean;
    Value: Int64;
    Line: SizeInt;
  end;

const
  OpNames: array[TTopazAsmOp] of UnicodeString = (
    'nop', 'mov', 'ldr', 'str', 'cvt', 'cvts', 'push', 'pop', 'csel',
    'add', 'sub', 'mul', 'sdiv', 'udiv', 'srem', 'urem', 'neg', 'abs',
    'and', 'orr', 'eor', 'mvn', 'lsl', 'lsr', 'asr', 'ror',
    'smin', 'smax', 'umin', 'umax', 'clz', 'ctz', 'cnt', 'rev',
    'fadd', 'fsub', 'fmul', 'fdiv', 'fsqrt', 'fmin', 'fmax', 'fmadd',
    'cmp', 'fcmp', 'b.cond', 'cbz', 'cbnz', 'b', 'bl', 'blr', 'ret', 'new',
    'yield', 'wait', 'len', 'cpy', 'set', 'movi', 'dup', 'addv',
    'ldadd', 'cas', 'dmb', 'inc', 'dec', 'sgn', 'cast',
    'bic', 'sqadd', 'sqsub', 'uqadd', 'uqsub', 'cmeq', 'cmgt', 'cmge', 'cmhi', 'cmhs',
    'fcmeq', 'fcmgt', 'fcmge', 'bsl', 'ins', 'umov', 'smov', 'zip1', 'zip2', 'uzp1', 'uzp2', 'trn1',
    'trn2', 'ext', 'smaxv', 'sminv', 'umaxv', 'uminv', 'fmaxv', 'fminv', 'scvtf', 'fcvtzs', 'sxtl', 'uxtl', 'frintz', 'frintm', 'frintp', 'frintn'
  );

  CondNames: array[TTopazAsmCond] of UnicodeString = (
    'eq', 'ne', 'lt', 'le', 'gt', 'ge', 'lo', 'ls', 'hi', 'hs', ''
  );

  CondOperators: array[TTopazAsmCond] of UnicodeString = (
    '=', '<>', '<', '<=', '>', '>=', '<', '<=', '>', '>=', ''
  );

  ImmediateBit = 128;
  VectorFirstOps = [aoAdd, aoSub, aoMul, aoAnd, aoOrr, aoEor, aoFadd, aoFsub, aoFmul, aoFdiv,
    aoSmin, aoSmax, aoFmin, aoFmax, aoFmadd, aoUmin, aoUmax, aoNeg, aoAbs, aoMvn, aoFsqrt,
    aoLsl, aoLsr, aoAsr, aoBic, aoSqadd, aoSqsub, aoUqadd, aoUqsub, aoCmeq, aoCmgt, aoCmge,
    aoCmhi, aoCmhs, aoFcmeq, aoFcmgt, aoFcmge, aoBsl, aoIns, aoZip1, aoZip2, aoUzp1, aoUzp2,
    aoTrn1, aoTrn2, aoExt, aoScvtf, aoFcvtzs, aoSxtl, aoUxtl, aoFrintz, aoFrintm, aoFrintp,
    aoFrintn];
  RegisterCount = 32;
  ZeroRegister = 31;

type
  { TTopazAsmState }

  TTopazAsmState = record
    Ints, Floats, Objects: array[0..RegisterCount - 1] of TTopazAsmType;
    Stack: array of TTopazAsmType;
    Flags: Boolean;
    FlagType: TTopazAsmType;
    Visited: Boolean;
  end;

  { TTopazAssembly }

  TTopazAssembly = class
  private
    FContext: TTopazAsmContext;
    FCode: array of TTopazAsmInstruction;
    FPool: array of TTopazAsmPoolItem;
    FLabelNames: TStringList;
    FLabelTargets: array of SizeInt;
    FFixups: array of record
      Index: SizeInt;
      Name: UnicodeString;
      Line: SizeInt;
    end;
    FLine: SizeInt;
    FTokens: array of UnicodeString;
    FPosition: SizeInt;
    FDeclared: TStringList;
    FDeclarations: UnicodeString;
    FUniquifier: SizeInt;
    FStates: array of TTopazAsmState;
    FLabelBase: SizeInt;
    FOutput: TStringList;
    FOutputLine: SizeInt;
    FLiveOut: array of QWord;
    FTargeted: array of Boolean;
    FForwardType: TTopazAsmType;
    FForwardNumber: Integer;
    FForwardText: UnicodeString;

    procedure Fail(AMessage: TTopazMessage); overload;
    procedure Fail(AMessage: TTopazMessage; const AArgs: array of const); overload;
    procedure Tokenize(const ALine: UnicodeString);
    function AtEnd: Boolean;
    function Peek: UnicodeString;
    function Take: UnicodeString;
    function Accept(const AToken: UnicodeString): Boolean;
    procedure Require(const AToken: UnicodeString);
    procedure Comma;

    function TryRegister(const AToken: UnicodeString; out AReg: TTopazAsmReg): Boolean;
    function TakeRegister: TTopazAsmReg;
    function TakeVector(out AReg: TTopazAsmReg): Boolean;
    function AddPool(const AItem: TTopazAsmPoolItem): Integer;
    function AddLiteral(const AText: UnicodeString): Integer;
    function TakeLiteral(out AText: UnicodeString): Boolean;
    function TakeName: UnicodeString;
    function TakeMemory: Integer;

    procedure ParseLine(const ALine: UnicodeString);
    procedure ParseInstruction(const AName: UnicodeString);
    procedure Add(const AInstruction: TTopazAsmInstruction);
    procedure Source(var AInstruction: TTopazAsmInstruction; var AField: Integer);
    procedure ResolveLabels;

    function Encode: TTopazAsmWords;
    procedure Decode(const AWords: TTopazAsmWords);

    procedure Verify;
    procedure Step(AIndex: SizeInt; var AState: TTopazAsmState);
    procedure ReadReg(const AState: TTopazAsmState; AType: TTopazAsmType; ANumber: Integer);
    procedure WriteReg(var AState: TTopazAsmState; AType: TTopazAsmType; ANumber: Integer);
    function Merge(ATarget: SizeInt; const AState: TTopazAsmState): Boolean;

    procedure Optimize;

    function Variable(const AName, AType: UnicodeString): UnicodeString;
    function Reg(AType: TTopazAsmType; ANumber: Integer): UnicodeString;
    function Lane(AType: TTopazAsmType; ANumber, ALane: Integer): UnicodeString;
    function Temp(const AKind: UnicodeString; AType: TTopazAsmType): UnicodeString;
    function Operand(const AInstruction: TTopazAsmInstruction; AField: Integer;
      AType: TTopazAsmType): UnicodeString;
    function Memory(const AItem: TTopazAsmPoolItem; ALane: Integer = -1): UnicodeString;
    procedure Emit(const AText: UnicodeString);
    procedure Generate(AIndex: SizeInt);
    procedure GenerateVector(AIndex: SizeInt);
    function RegisterBit(AType: TTopazAsmType; ANumber: Integer): QWord;
    procedure Usage(AIndex: SizeInt; out AUse, ADef: QWord);
    procedure AnalyzeLiveness;
    function CanForward(AIndex: SizeInt): Boolean;
    function SourceValue(AType: TTopazAsmType; ANumber: Integer): UnicodeString;
    function IsJump(AIndex: SizeInt): Boolean;
    function CompareOf(AIndex: SizeInt; out ADirect: Boolean): SizeInt;
    function NeedsTemporaries(ACompare: SizeInt): Boolean;
    function Predicate(AIndex: SizeInt; ANegate: Boolean): UnicodeString;
    function Structure(AStart, AStop, AContinue, ATail, ABreak: SizeInt; ALoopBody: Boolean): Boolean;
    function StructureLoop(AHeader, ABack: SizeInt): Boolean;
    procedure ResetOutput;
    function Lower: UnicodeString;
  public
    constructor Create(const AContext: TTopazAsmContext);
    destructor Destroy; override;
    function Run(const ASource: UnicodeString; out AWords: TTopazAsmWords;
      out ANative: TTopazAsmBytes): UnicodeString;
  end;

var
  LabelCounter: SizeInt = 0;

{ ETopazAsm }

constructor ETopazAsm.Create(ALine: SizeInt; const AMessage: UnicodeString);
begin
  inherited Create('');
  Text := AMessage;
  Line := ALine;
end;

function IsDigit(AChar: WideChar): Boolean; inline;
begin
  Result := (AChar >= '0') and (AChar <= '9');
end;

function IsNameStart(AChar: WideChar): Boolean; inline;
begin
  Result := ((AChar >= 'a') and (AChar <= 'z')) or ((AChar >= 'A') and (AChar <= 'Z')) or
    (AChar = '_') or (AChar > #127);
end;

function FormatOf(AOp: TTopazAsmOp; AImmediate: Boolean): TTopazAsmFormat;
begin
  case AOp of
    aoBcond: Result := afC;
    aoB: Result := afJ;
    aoLdr, aoStr, aoBl, aoBlr, aoCbz, aoCbnz, aoNew, aoCast: Result := afW;
    aoLdadd, aoCas: Result := afI;
    else if AImmediate then
      Result := afI
    else
      Result := afR;
  end;
end;

function FileOf(AType: TTopazAsmType): TTopazAsmFile;
begin
  case AType of
    atW, atX: Result := rfInt;
    atO: Result := rfObject;
    else Result := rfFloat;
  end;
end;

function IsVector(AType: TTopazAsmType): Boolean;
begin
  Result := AType in [atV4S, atV4I, atV2D, atV2L, atV8H, atV16B];
end;

function LaneCount(AType: TTopazAsmType): Integer;
begin
  case AType of
    atV8H: Result := 8;
    atV16B: Result := 16;
    atV4S, atV4I: Result := 4;
    else Result := 2;
  end;
end;

function LaneBits(AType: TTopazAsmType): Integer;
begin
  case AType of
    atV8H: Result := 16;
    atV16B: Result := 8;
    atV4S, atV4I: Result := 32;
    else Result := 64;
  end;
end;

function IsFloatVector(AType: TTopazAsmType): Boolean;
begin
  Result := AType in [atV4S, atV2D];
end;

function IntVector(AType: TTopazAsmType): TTopazAsmType;
begin
  case AType of
    atV4S: Result := atV4I;
    atV2D: Result := atV2L;
    else Result := AType;
  end;
end;

function FloatVector(AType: TTopazAsmType): TTopazAsmType;
begin
  case AType of
    atV4I: Result := atV4S;
    atV2L: Result := atV2D;
    else Result := atNone;
  end;
end;

function NarrowVector(AType: TTopazAsmType): TTopazAsmType;
begin
  case AType of
    atV4I: Result := atV8H;
    atV2L: Result := atV4I;
    atV8H: Result := atV16B;
    else Result := atNone;
  end;
end;

function LaneType(AType: TTopazAsmType): TTopazAsmType;
begin
  case AType of
    atV4S: Result := atS;
    atV4I: Result := atW;
    atV2D: Result := atD;
    atV2L: Result := atX;
    atV8H, atV16B: Result := atW;
    else Result := AType;
  end;
end;

function TopazType(AType: TTopazAsmType): UnicodeString;
begin
  case AType of
    atW: Result := 'Integer';
    atX: Result := 'LongInteger';
    atS: Result := 'Single';
    atD: Result := 'Double';
    else Result := 'auto';
  end;
end;

function TypeOfDeclaration(const AName: UnicodeString): TTopazAsmType;
begin
  case LowerCase(String(AName)) of
    'integer', 'smallinteger', 'shortinteger', 'byte', 'word', 'smallint', 'shortint': Result := atW;
    'longinteger': Result := atX;
    'single': Result := atS;
    'double': Result := atD;
    else Result := atO;
  end;
end;

{ TTopazAssembly }

constructor TTopazAssembly.Create(const AContext: TTopazAsmContext);
begin
  FContext := AContext;
  FLabelNames := TStringList.Create;
  FLabelNames.CaseSensitive := False;
  FDeclared := TStringList.Create;
  FDeclared.CaseSensitive := False;
  FOutput := TStringList.Create;
end;

destructor TTopazAssembly.Destroy;
begin
  FLabelNames.Free;
  FDeclared.Free;
  FOutput.Free;
  inherited;
end;

procedure TTopazAssembly.Fail(AMessage: TTopazMessage);
begin
  Fail(AMessage, []);
end;

procedure TTopazAssembly.Fail(AMessage: TTopazMessage; const AArgs: array of const);
begin
  raise ETopazAsm.Create(FLine, TopazMessage(AMessage, AArgs));
end;

procedure TTopazAssembly.Tokenize(const ALine: UnicodeString);
var
  I, Start, Count: SizeInt;
  C, Quote: WideChar;

  procedure Push(const AToken: UnicodeString);
  begin
    if Count = Length(FTokens) then
      SetLength(FTokens, Count * 2 + 8);
    FTokens[Count] := AToken;
    Inc(Count);
  end;

begin
  SetLength(FTokens, 0);
  Count := 0;
  FPosition := 0;
  I := 1;
  while I <= Length(ALine) do begin
    C := ALine[I];
    if (C = '{') then begin
      while (I <= Length(ALine)) and (ALine[I] <> '}') do
        Inc(I);
      Inc(I);
    end else if (C = '/') and (I < Length(ALine)) and (ALine[I + 1] = '/') then
      break
    else if C <= ' ' then
      Inc(I)
    else if (C = '''') or (C = '"') then begin
      Quote := C;
      Start := I;
      Inc(I);
      { Same rules as Topaz: no escapes in '...', backslash escapes in "..." }
      while I <= Length(ALine) do begin
        if (Quote = '"') and (ALine[I] = '\') and (I < Length(ALine)) then
          Inc(I, 2)
        else if ALine[I] = Quote then
          break
        else
          Inc(I);
      end;
      if I > Length(ALine) then
        Fail(tmAsmUnterminatedString);
      Inc(I);
      Push(Copy(ALine, Start, I - Start));
    end else if IsNameStart(C) or IsDigit(C) or (C = '$') then begin
      Start := I;
      while (I <= Length(ALine)) and (IsNameStart(ALine[I]) or IsDigit(ALine[I]) or (ALine[I] = '$')) do
        Inc(I);
      if IsDigit(ALine[Start]) and (I < Length(ALine)) and
        (ALine[I] = '.') and IsDigit(ALine[I + 1]) then begin
        Inc(I);
        while (I <= Length(ALine)) and (IsDigit(ALine[I]) or (ALine[I] = 'e') or (ALine[I] = 'E')) do
          Inc(I);
      end;
      Push(Copy(ALine, Start, I - Start));
    end else begin
      Push(C);
      Inc(I);
    end;
  end;
  SetLength(FTokens, Count);
end;

function TTopazAssembly.AtEnd: Boolean;
begin
  Result := FPosition >= Length(FTokens);
end;

function TTopazAssembly.Peek: UnicodeString;
begin
  if AtEnd then
    Result := ''
  else
    Result := FTokens[FPosition];
end;

function TTopazAssembly.Take: UnicodeString;
begin
  if AtEnd then
    Fail(tmAsmUnexpectedEnd);
  Result := FTokens[FPosition];
  Inc(FPosition);
end;

function TTopazAssembly.Accept(const AToken: UnicodeString): Boolean;
begin
  Result := (not AtEnd) and (FTokens[FPosition] = AToken);
  if Result then
    Inc(FPosition);
end;

procedure TTopazAssembly.Require(const AToken: UnicodeString);
begin
  if not Accept(AToken) then
    Fail(tmAsmExpected, [String(AToken)]);
end;

procedure TTopazAssembly.Comma;
begin
  Require(',');
end;

function TTopazAssembly.TryRegister(const AToken: UnicodeString; out AReg: TTopazAsmReg): Boolean;
var
  Name: String;
  Number: Integer;
begin
  Result := False;
  AReg.Typ := atNone;
  AReg.Num := 0;
  Name := LowerCase(String(AToken));
  if (Name = 'wzr') or (Name = 'xzr') then begin
    if Name = 'wzr' then
      AReg.Typ := atW
    else
      AReg.Typ := atX;
    AReg.Num := ZeroRegister;
    exit(True);
  end;
  if (Length(Name) < 2) or not (Name[1] in ['w', 'x', 's', 'd', 'o']) or
    not TryStrToInt(Copy(Name, 2, MaxInt), Number) or (Number < 0) or
    (Copy(Name, 2, MaxInt) <> IntToStr(Number)) then
    exit;
  if (Number >= RegisterCount) or ((Number = ZeroRegister) and (Name[1] in ['w', 'x'])) then
    Fail(tmAsmUnknownRegister, [Name]);
  case Name[1] of
    'w': AReg.Typ := atW;
    'x': AReg.Typ := atX;
    's': AReg.Typ := atS;
    'd': AReg.Typ := atD;
    'o': AReg.Typ := atO;
  end;
  AReg.Num := Number;
  Result := True;
end;

function TTopazAssembly.TakeRegister: TTopazAsmReg;
var
  Token: UnicodeString;
begin
  Token := Take;
  if not TryRegister(Token, Result) then
    Fail(tmAsmNotARegister, [String(Token)]);
end;

function TTopazAssembly.TakeVector(out AReg: TTopazAsmReg): Boolean;
var
  Name, Shape: String;
  Number: Integer;
begin
  Result := False;
  AReg.Typ := atNone;
  AReg.Num := 0;
  Name := LowerCase(String(Peek));
  if (Length(Name) < 2) or (Name[1] <> 'v') or
    not TryStrToInt(Copy(Name, 2, MaxInt), Number) or
    (FPosition + 2 >= Length(FTokens)) or (FTokens[FPosition + 1] <> '.') then
    exit;
  if (Number < 0) or (Number >= RegisterCount) then
    Fail(tmAsmUnknownRegister, [Name]);
  Shape := LowerCase(String(FTokens[FPosition + 2]));
  case Shape of
    '4s': AReg.Typ := atV4S;
    '4i': AReg.Typ := atV4I;
    '2d': AReg.Typ := atV2D;
    '2l': AReg.Typ := atV2L;
    '8h': AReg.Typ := atV8H;
    '16b': AReg.Typ := atV16B;
    else Fail(tmAsmUnknownArrangement, [Shape]);
  end;
  AReg.Num := Number;
  Inc(FPosition, 3);
  Result := True;
end;

function TTopazAssembly.AddPool(const AItem: TTopazAsmPoolItem): Integer;
begin
  Result := Length(FPool);
  if Result >= 1024 then
    Fail(tmAsmTooManyNames);
  SetLength(FPool, Result + 1);
  FPool[Result] := AItem;
end;

function TTopazAssembly.AddLiteral(const AText: UnicodeString): Integer;
var
  Item: TTopazAsmPoolItem;
  I: Integer;
begin
  for I := 0 to High(FPool) do
    if (FPool[I].Kind = pkLiteral) and (FPool[I].Text = AText) then
      exit(I);
  Item := Default(TTopazAsmPoolItem);
  Item.Kind := pkLiteral;
  Item.Text := AText;
  Result := AddPool(Item);
end;

function TTopazAssembly.TakeLiteral(out AText: UnicodeString): Boolean;
var
  Token: UnicodeString;
  Negative: Boolean;
begin
  Result := False;
  AText := '';
  Token := Peek;
  if (Token <> '') and ((Token[1] = '''') or (Token[1] = '"')) then begin
    AText := Take;
    exit(True);
  end;
  if (Token <> '#') and (Token <> '-') and
    not ((Token <> '') and (IsDigit(Token[1]) or (Token[1] = '$'))) then
    exit;
  Accept('#');
  Negative := Accept('-');
  Token := Take;
  if (Token = '') or not (IsDigit(Token[1]) or (Token[1] = '$')) then
    Fail(tmAsmExpectedNumber);
  if Negative then
    AText := '(0 - ' + Token + ')'
  else
    AText := Token;
  Result := True;
end;

function TTopazAssembly.TakeName: UnicodeString;
var
  Token: UnicodeString;
  Register: TTopazAsmReg;
begin
  Result := Take;
  if (Result = '') or not IsNameStart(Result[1]) then
    Fail(tmAsmNotAName, [String(Result)]);
  while Accept('.') do begin
    Token := Take;
    Result := Result + '.' + Token;
  end;
end;

function TTopazAssembly.TakeMemory: Integer;
var
  Item: TTopazAsmPoolItem;
  Register: TTopazAsmReg;
  Value: UnicodeString;
begin
  Item := Default(TTopazAsmPoolItem);
  Item.Kind := pkMemory;
  Item.ObjectBase := -1;
  Require('[');
  if (not AtEnd) and (Peek <> '') and ((Peek[1] = 'o') or (Peek[1] = 'O')) and
    TryRegister(Peek, Register) then begin
    Take;
    Item.ObjectBase := Register.Num;
  end else
    Item.Text := TakeName;
  if Accept(',') then begin
    if TakeLiteral(Value) then begin
      Item.Index := ixConstant;
      Item.IndexValue := Value;
    end else begin
      Item.Index := ixRegister;
      Item.IndexReg := TakeRegister;
    end;
  end;
  Require(']');
  if (Item.ObjectBase >= 0) and (Item.Index = ixNone) then
    Fail(tmAsmObjectIndex);
  Result := AddPool(Item);
end;

procedure TTopazAssembly.Add(const AInstruction: TTopazAsmInstruction);
begin
  SetLength(FCode, Length(FCode) + 1);
  FCode[High(FCode)] := AInstruction;
  FCode[High(FCode)].Line := FLine;
end;

procedure TTopazAssembly.Source(var AInstruction: TTopazAsmInstruction; var AField: Integer);
var
  Text: UnicodeString;
  Register: TTopazAsmReg;
begin
  if TakeLiteral(Text) then begin
    AInstruction.Immediate := True;
    AField := AddLiteral(Text);
  end else begin
    Register := TakeRegister;
    if (AInstruction.Typ <> atNone) and (Register.Typ <> AInstruction.Typ) then
      Fail(tmAsmWidthMismatch);
    AField := Register.Num;
  end;
end;

procedure TTopazAssembly.ParseLine(const ALine: UnicodeString);
var
  Name, Condition: UnicodeString;
  Index: Integer;
begin
  Tokenize(ALine);
  while not AtEnd do begin
    Name := Take;
    if Accept(':') then begin
      if FLabelNames.IndexOf(String(Name)) >= 0 then
        Fail(tmAsmDuplicateLabel, [String(Name)]);
      Index := FLabelNames.Add(String(Name));
      SetLength(FLabelTargets, Index + 1);
      FLabelTargets[Index] := Length(FCode);
      continue;
    end;
    if (LowerCase(String(Name)) = 'b') and Accept('.') then begin
      Condition := Take;
      ParseInstruction('b.' + Condition);
    end else
      ParseInstruction(Name);
    Accept(';');
    if not AtEnd then
      Fail(tmAsmTrailingText, [String(Peek)]);
  end;
end;

procedure TTopazAssembly.ParseInstruction(const AName: UnicodeString);
var
  Instr: TTopazAsmInstruction;
  Op, Candidate: TTopazAsmOp;
  Name: String;
  Cond, C: TTopazAsmCond;
  Found: Boolean;
  Register, Other: TTopazAsmReg;
  Item: TTopazAsmPoolItem;
  Text: UnicodeString;

  procedure Destination;
  begin
    Register := TakeRegister;
    Instr.Typ := Register.Typ;
    Instr.Rd := Register.Num;
  end;

  procedure SameWidth(out AField: Integer);
  begin
    Other := TakeRegister;
    if Other.Typ <> Instr.Typ then
      Fail(tmAsmWidthMismatch);
    AField := Other.Num;
  end;

  procedure VectorOperand(out AField: Integer);
  begin
    if not TakeVector(Other) or (Other.Typ <> Instr.Typ) then
      Fail(tmAsmArrangement);
    AField := Other.Num;
  end;

  procedure FieldRegister(out AField: Integer; AType: TTopazAsmType);
  begin
    Other := TakeRegister;
    if Other.Typ <> AType then
      Fail(tmAsmWrongKind);
    AField := Other.Num;
  end;

  function LaneIndex(AType: TTopazAsmType): Integer;
  var
    Literal: UnicodeString;
    Number: Integer;
  begin
    if not TakeLiteral(Literal) or not TryStrToInt(String(Literal), Number) or
      (Number < 0) or (Number >= LaneCount(AType)) then
      Fail(tmAsmTooLarge);
    Result := Number;
  end;

  procedure NeedInteger;
  begin
    if IsFloatVector(Instr.Typ) then
      Fail(tmAsmNeedsInteger);
  end;

  procedure NeedFloat;
  begin
    if not IsFloatVector(Instr.Typ) then
      Fail(tmAsmNeedsFloat);
  end;

  procedure VectorBody;
  var
    Literal: UnicodeString;
    Count: Integer;
    Source: TTopazAsmType;
  begin
    case Op of
      aoAdd, aoSub, aoMul, aoSmin, aoSmax, aoFadd, aoFsub, aoFmul, aoFdiv, aoFmin, aoFmax,
      aoUmin, aoUmax, aoAnd, aoOrr, aoEor, aoBic, aoSqadd, aoSqsub, aoUqadd, aoUqsub,
      aoZip1, aoZip2, aoUzp1, aoUzp2, aoTrn1, aoTrn2, aoBsl, aoFmadd: begin
        if Op in [aoFadd, aoFsub, aoFmul, aoFdiv, aoFmin, aoFmax, aoFmadd] then
          NeedFloat;
        if Op in [aoUmin, aoUmax, aoAnd, aoOrr, aoEor, aoBic, aoSqadd, aoSqsub, aoUqadd, aoUqsub, aoBsl] then
          NeedInteger;
        if (Op in [aoSqadd, aoSqsub, aoUqadd, aoUqsub]) and (Instr.Typ = atV2L) then
          Fail(tmAsmArrangement);
        VectorOperand(Instr.Ra);
        Comma;
        VectorOperand(Instr.Rb);
        if Op = aoFmadd then begin
          Comma;
          VectorOperand(Instr.Ext);
        end;
      end;
      aoNeg, aoAbs, aoMvn, aoFsqrt, aoFrintz, aoFrintm, aoFrintp, aoFrintn: begin
        if Op = aoMvn then
          NeedInteger;
        if Op in [aoFsqrt, aoFrintz, aoFrintm, aoFrintp, aoFrintn] then
          NeedFloat;
        VectorOperand(Instr.Ra);
      end;
      aoLsl, aoLsr, aoAsr: begin
        NeedInteger;
        VectorOperand(Instr.Ra);
        Comma;
        if not TakeLiteral(Literal) or not TryStrToInt(String(Literal), Count) or
          (Count < 0) or (Count >= LaneBits(Instr.Typ)) then
          Fail(tmAsmTooLarge);
        Instr.Immediate := True;
        Instr.Rb := AddLiteral(Literal);
      end;
      aoCmeq, aoCmgt, aoCmge, aoCmhi, aoCmhs: begin
        NeedInteger;
        VectorOperand(Instr.Ra);
        Comma;
        VectorOperand(Instr.Rb);
      end;
      aoFcmeq, aoFcmgt, aoFcmge: begin
        NeedInteger;
        if not (Instr.Typ in [atV4I, atV2L]) then
          Fail(tmAsmArrangement);
        Source := FloatVector(Instr.Typ);
        if not TakeVector(Other) or (Other.Typ <> Source) then
          Fail(tmAsmArrangement);
        Instr.Ra := Other.Num;
        Comma;
        if not TakeVector(Other) or (Other.Typ <> Source) then
          Fail(tmAsmArrangement);
        Instr.Rb := Other.Num;
      end;
      aoScvtf, aoFcvtzs, aoSxtl, aoUxtl: begin
        case Op of
          aoScvtf: begin
            NeedFloat;
            Source := IntVector(Instr.Typ);
          end;
          aoFcvtzs: begin
            NeedInteger;
            if not (Instr.Typ in [atV4I, atV2L]) then
              Fail(tmAsmArrangement);
            Source := FloatVector(Instr.Typ);
          end;
          else begin
            Source := NarrowVector(Instr.Typ);
            if Source = atNone then
              Fail(tmAsmArrangement);
          end;
        end;
        if not TakeVector(Other) or (Other.Typ <> Source) then
          Fail(tmAsmArrangement);
        Instr.Ra := Other.Num;
      end;
      aoIns: begin
        Instr.Ext := LaneIndex(Instr.Typ);
        Comma;
        FieldRegister(Instr.Ra, LaneType(Instr.Typ));
      end;
      aoExt: begin
        VectorOperand(Instr.Ra);
        Comma;
        VectorOperand(Instr.Rb);
        Comma;
        if not TakeLiteral(Literal) or not TryStrToInt(String(Literal), Count) or
          (Count < 0) or (Count > 15) or (Count mod (LaneBits(Instr.Typ) div 8) <> 0) then
          Fail(tmAsmTooLarge);
        Instr.Ext := Count;
      end;
      aoDup: begin
        VectorOperand(Instr.Ra);
        Comma;
        Instr.Ext := LaneIndex(Instr.Typ) + 1;
      end;
      else Fail(tmAsmUnsupported, [LowerCase(String(AName))]);
    end;
  end;

  procedure LabelOperand(AIndex: SizeInt);
  var
    Count: SizeInt;
  begin
    Count := Length(FFixups);
    SetLength(FFixups, Count + 1);
    FFixups[Count].Index := AIndex;
    FFixups[Count].Name := Take;
    FFixups[Count].Line := FLine;
  end;

  procedure Condition(out AValue: Integer);
  var
    Token: String;
    K: TTopazAsmCond;
  begin
    Token := LowerCase(String(Take));
    for K := acEq to acHs do
      if String(CondNames[K]) = Token then begin
        AValue := Ord(K);
        exit;
      end;
    Fail(tmAsmUnknownCondition, [Token]);
  end;

begin
  Instr := Default(TTopazAsmInstruction);
  Instr.Typ := atNone;
  Name := LowerCase(String(AName));
  Cond := acNone;
  if Copy(Name, 1, 2) = 'b.' then begin
    for C := acEq to acHs do
      if 'b.' + String(CondNames[C]) = Name then
        Cond := C;
    if Cond = acNone then
      Fail(tmAsmUnknownCondition, [Name]);
    Op := aoBcond;
  end else begin
    Found := False;
    Op := aoNop;
    for Candidate := Low(TTopazAsmOp) to High(TTopazAsmOp) do
      if String(OpNames[Candidate]) = Name then begin
        Op := Candidate;
        Found := True;
        break;
      end;
    if not Found then
      Fail(tmAsmUnknownInstruction, [Name]);
  end;
  Instr.Op := Op;

  if (Op in VectorFirstOps) and TakeVector(Register) then begin
    Instr.Typ := Register.Typ;
    Instr.Rd := Register.Num;
    Comma;
    VectorBody;
    Add(Instr);
    exit;
  end;

  if Op in [aoUmov, aoSmov] then begin
    Register := TakeRegister;
    Instr.Rd := Register.Num;
    Comma;
    if not TakeVector(Other) then
      Fail(tmAsmVectorSource);
    Instr.Typ := Other.Typ;
    Instr.Ra := Other.Num;
    if (Register.Typ <> LaneType(Other.Typ)) or ((Op = aoSmov) and IsFloatVector(Other.Typ)) then
      Fail(tmAsmLaneType);
    Comma;
    Instr.Ext := LaneIndex(Instr.Typ);
    Add(Instr);
    exit;
  end;

  if Op in [aoSmaxv, aoSminv, aoUmaxv, aoUminv, aoFmaxv, aoFminv] then begin
    Register := TakeRegister;
    Instr.Rd := Register.Num;
    Instr.Ext := Ord(Register.Typ);
    Comma;
    if not TakeVector(Other) then
      Fail(tmAsmVectorSource);
    Instr.Typ := Other.Typ;
    Instr.Ra := Other.Num;
    if Register.Typ <> LaneType(Other.Typ) then
      Fail(tmAsmLaneType);
    if (Op in [aoFmaxv, aoFminv]) <> IsFloatVector(Other.Typ) then
      Fail(tmAsmArrangement);
    Add(Instr);
    exit;
  end;

  case Op of
    aoNop, aoRet, aoDmb: ;
    aoInc, aoDec: Destination;
    aoSgn: begin
      Destination;
      Comma;
      SameWidth(Instr.Ra);
    end;
    aoMov: begin
      Destination;
      Comma;
      if TakeLiteral(Text) then begin
        Instr.Immediate := True;
        Instr.Rb := AddLiteral(Text);
      end else
        SameWidth(Instr.Ra);
    end;
    aoLdr, aoStr: begin
      if TakeVector(Register) then begin
        Instr.Typ := Register.Typ;
        Instr.Rd := Register.Num;
      end else
        Destination;
      Comma;
      Instr.Rb := TakeMemory;
    end;
    aoCvt, aoCvts: begin
      Destination;
      Comma;
      Register := TakeRegister;
      Instr.Ext := Ord(Register.Typ);
      Instr.Ra := Register.Num;
    end;
    aoPush, aoPop: Destination;
    aoCsel: begin
      Destination;
      Comma;
      SameWidth(Instr.Ra);
      Comma;
      SameWidth(Instr.Rb);
      Comma;
      Condition(Instr.Ext);
    end;
    aoAdd, aoSub, aoMul, aoSdiv, aoUdiv, aoSrem, aoUrem, aoAnd, aoOrr, aoEor,
    aoLsl, aoLsr, aoAsr, aoRor, aoSmin, aoSmax, aoUmin, aoUmax: begin
      Destination;
      Comma;
      SameWidth(Instr.Ra);
      Comma;
      Source(Instr, Instr.Rb);
    end;
    aoNeg, aoAbs, aoMvn, aoClz, aoCtz, aoCnt, aoRev, aoFsqrt: begin
      Destination;
      Comma;
      SameWidth(Instr.Ra);
    end;
    aoFadd, aoFsub, aoFmul, aoFdiv, aoFmin, aoFmax, aoFmadd: begin
      Destination;
      if not (Instr.Typ in [atS, atD]) then
        Fail(tmAsmNeedsFloat);
      Comma;
      SameWidth(Instr.Ra);
      Comma;
      SameWidth(Instr.Rb);
      if Op = aoFmadd then begin
        Comma;
        SameWidth(Instr.Ext);
      end;
    end;
    aoCmp, aoFcmp: begin
      Register := TakeRegister;
      Instr.Typ := Register.Typ;
      Instr.Ra := Register.Num;
      Comma;
      Source(Instr, Instr.Rb);
    end;
    aoBcond: begin
      Instr.Ext := Ord(Cond);
      LabelOperand(Length(FCode));
    end;
    aoCbz, aoCbnz: begin
      Destination;
      Comma;
      LabelOperand(Length(FCode));
    end;
    aoB: LabelOperand(Length(FCode));
    aoBl, aoBlr: begin
      Item := Default(TTopazAsmPoolItem);
      Item.Kind := pkCall;
      if Op = aoBl then begin
        if TryRegister(Peek, Register) and not ((FPosition + 1 < Length(FTokens)) and
          (FTokens[FPosition + 1] = '.')) then begin
          Item.HasResult := True;
          Item.ResultReg := TakeRegister;
          Comma;
        end;
        Item.Text := TakeName;
        Register.Typ := atNone;
        if (Pos('.', String(Item.Text)) > 0) and
          TryRegister(Copy(Item.Text, 1, Pos('.', String(Item.Text)) - 1), Register) then begin
          if Register.Typ <> atO then
            Fail(tmAsmMethodRegister);
          Item.CalleeInRegister := True;
          Item.CalleeReg := Register;
          Delete(Item.Text, 1, Pos('.', String(Item.Text)));
        end;
      end else begin
        Register := TakeRegister;
        if (Register.Typ = atO) and ((AtEnd) or (FPosition + 1 >= Length(FTokens))) then begin
          Item.CalleeInRegister := True;
          Item.CalleeReg := Register;
        end else begin
          Comma;
          Other := TakeRegister;
          if Other.Typ = atO then begin
            Item.HasResult := True;
            Item.ResultReg := Register;
            Item.CalleeInRegister := True;
            Item.CalleeReg := Other;
          end else begin
            if Register.Typ <> atO then
              Fail(tmAsmReferenceRegister);
            Item.CalleeInRegister := True;
            Item.CalleeReg := Register;
            SetLength(Item.Args, 1);
            Item.Args[0] := Other;
          end;
        end;
      end;
      while Accept(',') do begin
        SetLength(Item.Args, Length(Item.Args) + 1);
        Item.Args[High(Item.Args)] := TakeRegister;
      end;
      Instr.Rb := AddPool(Item);
    end;
    aoNew: begin
      Destination;
      if Instr.Typ <> atO then
        Fail(tmAsmNewRegister);
      Comma;
      Item := Default(TTopazAsmPoolItem);
      Item.Kind := pkType;
      Item.Text := TakeName;
      while Accept(',') do begin
        SetLength(Item.Args, Length(Item.Args) + 1);
        Item.Args[High(Item.Args)] := TakeRegister;
      end;
      Instr.Rb := AddPool(Item);
    end;
    aoCast: begin
      Destination;
      Comma;
      Item := Default(TTopazAsmPoolItem);
      Item.Kind := pkType;
      Item.Text := TakeName;
      Comma;
      SetLength(Item.Args, 1);
      Item.Args[0] := TakeRegister;
      Instr.Rb := AddPool(Item);
    end;
    aoYield: begin
      Register := TakeRegister;
      Instr.Typ := Register.Typ;
      Instr.Ra := Register.Num;
    end;
    aoWait: begin
      Register := TakeRegister;
      if Accept(',') then begin
        Instr.Typ := Register.Typ;
        Instr.Rd := Register.Num;
        Instr.Ext := 1;
        FieldRegister(Instr.Ra, atO);
      end else begin
        if Register.Typ <> atO then
          Fail(tmAsmWaitRegister);
        Instr.Ra := Register.Num;
      end;
    end;
    aoLen: begin
      Destination;
      if not (Instr.Typ in [atW, atX]) then
        Fail(tmAsmLengthRegister);
      Comma;
      if Peek = '[' then begin
        Instr.Immediate := True;
        Instr.Rb := TakeMemory;
      end else
        FieldRegister(Instr.Ra, atO);
    end;
    aoCpy: begin
      FieldRegister(Instr.Rd, atO);
      Comma;
      FieldRegister(Instr.Ra, atO);
      Comma;
      Register := TakeRegister;
      Instr.Typ := Register.Typ;
      Instr.Rb := Register.Num;
    end;
    aoSet: begin
      FieldRegister(Instr.Rd, atO);
      Comma;
      Register := TakeRegister;
      Instr.Typ := Register.Typ;
      Instr.Ra := Register.Num;
      Comma;
      Register := TakeRegister;
      if not (Register.Typ in [atW, atX]) then
        Fail(tmAsmCountRegister);
      Instr.Ext := Ord(Register.Typ);
      Instr.Rb := Register.Num;
    end;
    aoMovi, aoDup: begin
      if not TakeVector(Register) then
        Fail(tmAsmVectorDestination);
      Instr.Typ := Register.Typ;
      Instr.Rd := Register.Num;
      Comma;
      if Op = aoMovi then begin
        if not TakeLiteral(Text) then
          Fail(tmAsmVectorConstant);
        Instr.Immediate := True;
        Instr.Rb := AddLiteral(Text);
      end else if TakeVector(Other) then begin
        if Other.Typ <> Instr.Typ then
          Fail(tmAsmArrangement);
        Instr.Ra := Other.Num;
        Comma;
        Instr.Ext := LaneIndex(Instr.Typ) + 1;
      end else
        FieldRegister(Instr.Ra, LaneType(Instr.Typ));
    end;
    aoAddv: begin
      Register := TakeRegister;
      Instr.Rd := Register.Num;
      Instr.Ext := Ord(Register.Typ);
      Comma;
      if not TakeVector(Other) then
        Fail(tmAsmVectorSource);
      Instr.Typ := Other.Typ;
      Instr.Ra := Other.Num;
      if Register.Typ <> LaneType(Other.Typ) then
        Fail(tmAsmLaneType);
    end;
    aoLdadd, aoCas: begin
      Destination;
      Comma;
      SameWidth(Instr.Ra);
      Comma;
      Instr.Rb := TakeMemory;
    end;
    else
      Fail(tmAsmUnsupported, [Name]);
  end;
  Add(Instr);
end;

procedure TTopazAssembly.ResolveLabels;
var
  I, Index: SizeInt;
begin
  for I := 0 to High(FFixups) do begin
    FLine := FFixups[I].Line;
    Index := FLabelNames.IndexOf(String(FFixups[I].Name));
    if Index < 0 then
      Fail(tmAsmUnknownLabel, [String(FFixups[I].Name)]);
    FCode[FFixups[I].Index].Value := FLabelTargets[Index] - FFixups[I].Index;
  end;
end;

function TTopazAssembly.Encode: TTopazAsmWords;
var
  I: SizeInt;
  Instr: TTopazAsmInstruction;
  Word, Op: UInt32;

  function Field(AValue: Int64; ABits: Integer; ASigned: Boolean): UInt32;
  var
    Minimum, Maximum: Int64;
  begin
    if ASigned then begin
      Minimum := -(Int64(1) shl (ABits - 1));
      Maximum := (Int64(1) shl (ABits - 1)) - 1;
    end else begin
      Minimum := 0;
      Maximum := (Int64(1) shl ABits) - 1;
    end;
    if (AValue < Minimum) or (AValue > Maximum) then
      Fail(tmAsmTooLarge);
    Result := UInt32(AValue and ((Int64(1) shl ABits) - 1));
  end;

begin
  SetLength(Result, Length(FCode));
  for I := 0 to High(FCode) do begin
    Instr := FCode[I];
    FLine := Instr.Line;
    Op := Ord(Instr.Op);
    if Instr.Immediate then
      Op := Op or ImmediateBit;
    Word := Op shl 24;
    case FormatOf(Instr.Op, Instr.Immediate) of
      afR: Word := Word or (UInt32(Ord(Instr.Typ)) shl 20) or (Field(Instr.Rd, 5, False) shl 15) or
        (Field(Instr.Ra, 5, False) shl 10) or (Field(Instr.Rb, 5, False) shl 5) or
        Field(Instr.Ext, 5, False);
      afI: Word := Word or (UInt32(Ord(Instr.Typ)) shl 20) or (Field(Instr.Rd, 5, False) shl 15) or
        (Field(Instr.Ra, 5, False) shl 10) or Field(Instr.Rb, 10, False);
      afW:
        if Instr.Op in [aoCbz, aoCbnz] then
          Word := Word or (UInt32(Ord(Instr.Typ)) shl 20) or (Field(Instr.Rd, 5, False) shl 15) or
            Field(Instr.Value, 15, True)
        else
          Word := Word or (UInt32(Ord(Instr.Typ)) shl 20) or (Field(Instr.Rd, 5, False) shl 15) or
            Field(Instr.Rb, 15, False);
      afC: Word := Word or (UInt32(Instr.Ext) shl 20) or Field(Instr.Value, 20, True);
      afJ: Word := Word or Field(Instr.Value, 24, True);
    end;
    Result[I] := Word;
  end;
end;

procedure TTopazAssembly.Decode(const AWords: TTopazAsmWords);
var
  I: SizeInt;
  Instr: TTopazAsmInstruction;
  Word, Op, Typ: UInt32;

  function Signed(AValue: UInt32; ABits: Integer): Int64;
  begin
    Result := AValue and ((UInt32(1) shl ABits) - 1);
    if (Result and (Int64(1) shl (ABits - 1))) <> 0 then
      Result := Result - (Int64(1) shl ABits);
  end;

begin
  for I := 0 to High(AWords) do begin
    Word := AWords[I];
    Op := Word shr 24;
    Instr := Default(TTopazAsmInstruction);
    Instr.Line := FCode[I].Line;
    FLine := Instr.Line;
    Instr.Immediate := (Op and ImmediateBit) <> 0;
    Op := Op and (ImmediateBit - 1);
    if Op > Ord(High(TTopazAsmOp)) then
      Fail(tmAsmCorrupted);
    Instr.Op := TTopazAsmOp(Op);
    Typ := (Word shr 20) and 15;
    case FormatOf(Instr.Op, Instr.Immediate) of
      afR, afI, afW: begin
        if Typ > Ord(High(TTopazAsmType)) then
          Fail(tmAsmCorrupted);
        Instr.Typ := TTopazAsmType(Typ);
        Instr.Rd := (Word shr 15) and 31;
      end;
      afC, afJ: Instr.Typ := atNone;
    end;
    case FormatOf(Instr.Op, Instr.Immediate) of
      afR: begin
        Instr.Ra := (Word shr 10) and 31;
        Instr.Rb := (Word shr 5) and 31;
        Instr.Ext := Word and 31;
      end;
      afI: begin
        Instr.Ra := (Word shr 10) and 31;
        Instr.Rb := Word and 1023;
      end;
      afW:
        if Instr.Op in [aoCbz, aoCbnz] then
          Instr.Value := Signed(Word, 15)
        else
          Instr.Rb := Word and $7FFF;
      afC: begin
        Instr.Ext := (Word shr 20) and 15;
        Instr.Value := Signed(Word, 20);
      end;
      afJ: Instr.Value := Signed(Word, 24);
    end;
    FCode[I] := Instr;
  end;
end;

procedure TTopazAssembly.ReadReg(const AState: TTopazAsmState; AType: TTopazAsmType; ANumber: Integer);
var
  Current: TTopazAsmType;
  Name: String;
begin
  if (ANumber = ZeroRegister) and (AType in [atW, atX]) then
    exit;
  case FileOf(AType) of
    rfInt: Current := AState.Ints[ANumber];
    rfFloat: Current := AState.Floats[ANumber];
    else Current := AState.Objects[ANumber];
  end;
  if Current = AType then
    exit;
  case AType of
    atW: Name := 'w';
    atX: Name := 'x';
    atS: Name := 's';
    atD: Name := 'd';
    atO: Name := 'o';
    else Name := 'v';
  end;
  if Current = atNone then
    Fail(tmAsmNotWritten, [Name + IntToStr(ANumber)])
  else
    Fail(tmAsmWrongWidth, [Name + IntToStr(ANumber)]);
end;

procedure TTopazAssembly.WriteReg(var AState: TTopazAsmState; AType: TTopazAsmType; ANumber: Integer);
begin
  if (ANumber = ZeroRegister) and (AType in [atW, atX]) then
    Fail(tmAsmZeroRegister);
  case FileOf(AType) of
    rfInt: AState.Ints[ANumber] := AType;
    rfFloat: AState.Floats[ANumber] := AType;
    else AState.Objects[ANumber] := AType;
  end;
end;

procedure TTopazAssembly.Step(AIndex: SizeInt; var AState: TTopazAsmState);
var
  Instr: TTopazAsmInstruction;
  Flags: Boolean;
  FlagType: TTopazAsmType;
  I: Integer;

  procedure Read(ANumber: Integer);
  begin
    ReadReg(AState, Instr.Typ, ANumber);
  end;

  procedure Write;
  begin
    WriteReg(AState, Instr.Typ, Instr.Rd);
  end;

  procedure ReadMemory(APoolIndex: Integer);
  begin
    if (APoolIndex > High(FPool)) or (FPool[APoolIndex].Kind <> pkMemory) then
      Fail(tmAsmCorrupted);
    if FPool[APoolIndex].ObjectBase >= 0 then
      ReadReg(AState, atO, FPool[APoolIndex].ObjectBase);
    if FPool[APoolIndex].Index = ixRegister then
      ReadReg(AState, FPool[APoolIndex].IndexReg.Typ, FPool[APoolIndex].IndexReg.Num);
  end;

  procedure ReadArguments(const AItem: TTopazAsmPoolItem);
  var
    K: Integer;
  begin
    for K := 0 to High(AItem.Args) do
      ReadReg(AState, AItem.Args[K].Typ, AItem.Args[K].Num);
  end;

begin
  Instr := FCode[AIndex];
  FLine := Instr.Line;
  Flags := AState.Flags;
  FlagType := AState.FlagType;
  AState.Flags := False;

  if Instr.Immediate and (Instr.Op <> aoLen) and
    ((Instr.Rb > High(FPool)) or (FPool[Instr.Rb].Kind <> pkLiteral)) then
    Fail(tmAsmCorrupted);

  if IsVector(Instr.Typ) and not ((Instr.Op in [aoLdr, aoStr, aoMovi, aoAddv]) or
    ((Instr.Op = aoDup) and (Instr.Ext = 0))) then begin
    case Instr.Op of
      aoFcmeq, aoFcmgt, aoFcmge: begin
        ReadReg(AState, FloatVector(Instr.Typ), Instr.Ra);
        ReadReg(AState, FloatVector(Instr.Typ), Instr.Rb);
        Write;
      end;
      aoScvtf: begin
        ReadReg(AState, IntVector(Instr.Typ), Instr.Ra);
        Write;
      end;
      aoFcvtzs: begin
        ReadReg(AState, FloatVector(Instr.Typ), Instr.Ra);
        Write;
      end;
      aoSxtl, aoUxtl: begin
        ReadReg(AState, NarrowVector(Instr.Typ), Instr.Ra);
        Write;
      end;
      aoIns: begin
        Read(Instr.Rd);
        ReadReg(AState, LaneType(Instr.Typ), Instr.Ra);
        Write;
      end;
      aoUmov, aoSmov: begin
        Read(Instr.Ra);
        WriteReg(AState, LaneType(Instr.Typ), Instr.Rd);
      end;
      aoSmaxv, aoSminv, aoUmaxv, aoUminv, aoFmaxv, aoFminv: begin
        Read(Instr.Ra);
        WriteReg(AState, TTopazAsmType(Instr.Ext), Instr.Rd);
      end;
      aoBsl: begin
        Read(Instr.Rd);
        Read(Instr.Ra);
        Read(Instr.Rb);
        Write;
      end;
      aoNeg, aoAbs, aoMvn, aoFsqrt, aoFrintz, aoFrintm, aoFrintp, aoFrintn, aoDup, aoLsl, aoLsr, aoAsr: begin
        Read(Instr.Ra);
        Write;
      end;
      aoFmadd: begin
        Read(Instr.Ra);
        Read(Instr.Rb);
        Read(Instr.Ext);
        Write;
      end;
      else begin
        Read(Instr.Ra);
        Read(Instr.Rb);
        Write;
      end;
    end;
    exit;
  end;

  case Instr.Op of
    aoNop, aoDmb, aoB: ;
    aoInc, aoDec: begin
      Read(Instr.Rd);
      Write;
    end;
    aoSgn: begin
      Read(Instr.Ra);
      Write;
    end;
    aoRet: begin
      if not FContext.IsFunction then
        Fail(tmAsmRetInline);
      if (FContext.ReturnType <> '') and not FContext.IsGenerator then
        ReadReg(AState, TypeOfDeclaration(FContext.ReturnType), 0);
    end;
    aoMov: begin
      if not Instr.Immediate then
        Read(Instr.Ra);
      Write;
    end;
    aoLdr: begin
      ReadMemory(Instr.Rb);
      Write;
    end;
    aoStr: begin
      Read(Instr.Rd);
      ReadMemory(Instr.Rb);
    end;
    aoCvt, aoCvts: begin
      ReadReg(AState, TTopazAsmType(Instr.Ext), Instr.Ra);
      Write;
    end;
    aoPush: begin
      Read(Instr.Rd);
      SetLength(AState.Stack, Length(AState.Stack) + 1);
      AState.Stack[High(AState.Stack)] := Instr.Typ;
    end;
    aoPop: begin
      if Length(AState.Stack) = 0 then
        Fail(tmAsmPopEmpty);
      if AState.Stack[High(AState.Stack)] <> Instr.Typ then
        Fail(tmAsmPopType);
      SetLength(AState.Stack, Length(AState.Stack) - 1);
      Write;
    end;
    aoCsel: begin
      if not Flags then
        Fail(tmAsmCselFlags);
      Read(Instr.Ra);
      Read(Instr.Rb);
      Write;
      AState.Flags := True;
      AState.FlagType := FlagType;
    end;
    aoAdd, aoSub, aoMul, aoSdiv, aoUdiv, aoSrem, aoUrem, aoAnd, aoOrr, aoEor,
    aoLsl, aoLsr, aoAsr, aoRor, aoSmin, aoSmax, aoUmin, aoUmax, aoFadd, aoFsub,
    aoFmul, aoFdiv, aoFmin, aoFmax, aoFmadd: begin
      if (Instr.Op in [aoUdiv, aoUrem, aoLsr, aoRor, aoUmin, aoUmax, aoAsr, aoLsl]) and
        not (Instr.Typ in [atW, atX]) then
        Fail(tmAsmNeedsInteger);
      Read(Instr.Ra);
      if not Instr.Immediate then
        Read(Instr.Rb);
      if Instr.Op = aoFmadd then
        Read(Instr.Ext);
      Write;
    end;
    aoNeg, aoAbs, aoMvn, aoClz, aoCtz, aoCnt, aoRev, aoFsqrt: begin
      if (Instr.Op in [aoMvn, aoClz, aoCtz, aoCnt, aoRev]) and not (Instr.Typ in [atW, atX]) then
        Fail(tmAsmNeedsInteger);
      if (Instr.Op = aoFsqrt) and not (Instr.Typ in [atS, atD]) then
        Fail(tmAsmSqrtRegister);
      Read(Instr.Ra);
      Write;
    end;
    aoCmp, aoFcmp: begin
      Read(Instr.Ra);
      if not Instr.Immediate then
        Read(Instr.Rb);
      AState.Flags := True;
      AState.FlagType := Instr.Typ;
    end;
    aoBcond: begin
      if not Flags then
        Fail(tmAsmBranchFlags);
      AState.Flags := True;
      AState.FlagType := FlagType;
    end;
    aoCbz, aoCbnz: Read(Instr.Rd);
    aoBl, aoBlr: begin
      if (Instr.Rb > High(FPool)) or (FPool[Instr.Rb].Kind <> pkCall) then
        Fail(tmAsmCorrupted);
      if FPool[Instr.Rb].CalleeInRegister then
        ReadReg(AState, atO, FPool[Instr.Rb].CalleeReg.Num);
      ReadArguments(FPool[Instr.Rb]);
      if FPool[Instr.Rb].HasResult then
        WriteReg(AState, FPool[Instr.Rb].ResultReg.Typ, FPool[Instr.Rb].ResultReg.Num);
    end;
    aoNew, aoCast: begin
      if (Instr.Rb > High(FPool)) or (FPool[Instr.Rb].Kind <> pkType) then
        Fail(tmAsmCorrupted);
      ReadArguments(FPool[Instr.Rb]);
      Write;
    end;
    aoYield: begin
      if not FContext.IsGenerator then
        Fail(tmAsmYieldOutside);
      Read(Instr.Ra);
    end;
    aoWait: begin
      ReadReg(AState, atO, Instr.Ra);
      if Instr.Ext = 1 then
        Write;
    end;
    aoLen: begin
      if Instr.Immediate then
        ReadMemory(Instr.Rb)
      else
        ReadReg(AState, atO, Instr.Ra);
      Write;
    end;
    aoCpy: begin
      ReadReg(AState, atO, Instr.Rd);
      ReadReg(AState, atO, Instr.Ra);
      Read(Instr.Rb);
    end;
    aoSet: begin
      ReadReg(AState, atO, Instr.Rd);
      Read(Instr.Ra);
      ReadReg(AState, TTopazAsmType(Instr.Ext), Instr.Rb);
    end;
    aoMovi: Write;
    aoDup: begin
      ReadReg(AState, LaneType(Instr.Typ), Instr.Ra);
      Write;
    end;
    aoAddv: begin
      Read(Instr.Ra);
      WriteReg(AState, TTopazAsmType(Instr.Ext), Instr.Rd);
    end;
    aoLdadd, aoCas: begin
      ReadMemory(Instr.Rb);
      Read(Instr.Ra);
      if Instr.Op = aoCas then
        Read(Instr.Rd);
      Write;
    end;
  end;
end;

function TTopazAssembly.Merge(ATarget: SizeInt; const AState: TTopazAsmState): Boolean;
var
  I: Integer;

  procedure Join(var AOld: TTopazAsmType; ANew: TTopazAsmType);
  begin
    if (AOld <> ANew) and (AOld <> atNone) then begin
      AOld := atNone;
      Result := True;
    end;
  end;

begin
  Result := False;
  if not FStates[ATarget].Visited then begin
    FStates[ATarget] := AState;
    FStates[ATarget].Stack := Copy(AState.Stack);
    FStates[ATarget].Visited := True;
    exit(True);
  end;
  if ATarget < Length(FCode) then
    FLine := FCode[ATarget].Line;
  if Length(FStates[ATarget].Stack) <> Length(AState.Stack) then
    Fail(tmAsmStackDepth);
  for I := 0 to High(AState.Stack) do
    if FStates[ATarget].Stack[I] <> AState.Stack[I] then
      Fail(tmAsmStackTypes);
  for I := 0 to RegisterCount - 1 do begin
    Join(FStates[ATarget].Ints[I], AState.Ints[I]);
    Join(FStates[ATarget].Floats[I], AState.Floats[I]);
    Join(FStates[ATarget].Objects[I], AState.Objects[I]);
  end;
  if FStates[ATarget].Flags and not AState.Flags then begin
    FStates[ATarget].Flags := False;
    Result := True;
  end;
end;

procedure TTopazAssembly.Verify;
var
  Work: array of SizeInt;
  Queued: array of Boolean;
  Targeted: array of Boolean;
  Count, Index, Target, I: SizeInt;
  State: TTopazAsmState;
  Initial: TTopazAsmState;
  IntArg, FloatArg, ObjectArg: Integer;
  Typ: TTopazAsmType;

  procedure Propagate(ATarget: SizeInt; const AState: TTopazAsmState);
  begin
    if (ATarget < 0) or (ATarget > Length(FCode)) then
      Fail(tmAsmBranchOutside);
    if Merge(ATarget, AState) and (ATarget < Length(FCode)) and not Queued[ATarget] then begin
      Queued[ATarget] := True;
      Work[Count] := ATarget;
      Inc(Count);
    end;
  end;

begin
  Initial := Default(TTopazAsmState);
  for I := 0 to RegisterCount - 1 do begin
    Initial.Ints[I] := atNone;
    Initial.Floats[I] := atNone;
    Initial.Objects[I] := atNone;
  end;
  if FContext.IsFunction then begin
    IntArg := 0;
    FloatArg := 0;
    ObjectArg := 0;
    for I := 0 to High(FContext.Params) do begin
      Typ := TypeOfDeclaration(FContext.Params[I].TypeName);
      case FileOf(Typ) of
        rfInt: begin
          Initial.Ints[IntArg] := Typ;
          Inc(IntArg);
        end;
        rfFloat: begin
          Initial.Floats[FloatArg] := Typ;
          Inc(FloatArg);
        end;
        else begin
          Initial.Objects[ObjectArg] := Typ;
          Inc(ObjectArg);
        end;
      end;
    end;
  end;

  SetLength(FStates, Length(FCode) + 1);
  for I := 0 to High(FStates) do
    FStates[I] := Default(TTopazAsmState);
  SetLength(Work, Length(FCode) + 1);
  SetLength(Queued, Length(FCode) + 1);
  SetLength(Targeted, Length(FCode) + 1);
  for I := 0 to High(FLabelTargets) do
    Targeted[FLabelTargets[I]] := True;
  Count := 0;
  Propagate(0, Initial);

  while Count > 0 do begin
    Dec(Count);
    Index := Work[Count];
    Queued[Index] := False;
    State := FStates[Index];
    State.Stack := Copy(State.Stack);
    FLine := FCode[Index].Line;
    if Targeted[Index] then
      State.Flags := False;
    Step(Index, State);
    Target := Index + FCode[Index].Value;
    case FCode[Index].Op of
      aoB: Propagate(Target, State);
      aoBcond, aoCbz, aoCbnz: begin
        Propagate(Target, State);
        Propagate(Index + 1, State);
      end;
      aoRet: if Length(State.Stack) > 0 then
        Fail(tmAsmStackAtRet);
      else
        Propagate(Index + 1, State);
    end;
  end;

  if FStates[Length(FCode)].Visited then begin
    if Length(FCode) > 0 then
      FLine := FCode[High(FCode)].Line;
    if Length(FStates[Length(FCode)].Stack) > 0 then
      Fail(tmAsmStackAtEnd);
    if FContext.IsFunction and (FContext.ReturnType <> '') and not FContext.IsGenerator then
      ReadReg(FStates[Length(FCode)], TypeOfDeclaration(FContext.ReturnType), 0);
  end;
end;

procedure TTopazAssembly.Optimize;
var
  I, Target, Hops: SizeInt;
begin
  for I := 0 to High(FCode) do
    if FCode[I].Op in [aoB, aoBcond, aoCbz, aoCbnz] then begin
      Target := I + FCode[I].Value;
      Hops := 0;
      while (Target < Length(FCode)) and (FCode[Target].Op = aoB) and (Hops < Length(FCode)) do begin
        Target := Target + FCode[Target].Value;
        Inc(Hops);
      end;
      FCode[I].Value := Target - I;
    end;
end;

function TTopazAssembly.Variable(const AName, AType: UnicodeString): UnicodeString;
var
  Initial: UnicodeString;
begin
  Result := '__a' + UnicodeString(IntToStr(FUniquifier)) + '_' + AName;
  if FDeclared.IndexOf(String(Result)) >= 0 then
    exit;
  FDeclared.Add(String(Result));
  if AType = 'auto' then
    Initial := 'nil'
  else if AType = 'Boolean' then
    Initial := 'False'
  else
    Initial := '0';
  FDeclarations := FDeclarations + 'var ' + Result + ': ' + AType + ' := ' + Initial + '; ';
end;

function TTopazAssembly.Reg(AType: TTopazAsmType; ANumber: Integer): UnicodeString;
const
  Prefix: array[TTopazAsmType] of UnicodeString = ('w', 'x', 's', 'd', 'o', 'vs', 'vi', 'vd', 'vl', 'vh', 'vb', '');
begin
  if (ANumber = ZeroRegister) and (AType in [atW, atX]) then
    exit('0');
  Result := Variable(Prefix[AType] + UnicodeString(IntToStr(ANumber)), TopazType(AType));
end;

function TTopazAssembly.Lane(AType: TTopazAsmType; ANumber, ALane: Integer): UnicodeString;
const
  Prefix: array[TTopazAsmType] of UnicodeString = ('', '', '', '', '', 'vs', 'vi', 'vd', 'vl', 'vh', 'vb', '');
begin
  Result := Variable(Prefix[AType] + UnicodeString(IntToStr(ANumber) + '_' + IntToStr(ALane)),
    TopazType(LaneType(AType)));
end;

function TTopazAssembly.Temp(const AKind: UnicodeString; AType: TTopazAsmType): UnicodeString;
begin
  Result := Variable(AKind + '_' + UnicodeString(IntToStr(Ord(AType))), TopazType(AType));
end;

function TTopazAssembly.Operand(const AInstruction: TTopazAsmInstruction; AField: Integer;
  AType: TTopazAsmType): UnicodeString;
begin
  if AInstruction.Immediate then
    Result := FPool[AField].Text
  else
    Result := SourceValue(AType, AField);
end;

function TTopazAssembly.Memory(const AItem: TTopazAsmPoolItem; ALane: Integer): UnicodeString;
var
  Index: UnicodeString;
begin
  if AItem.ObjectBase >= 0 then
    Result := Reg(atO, AItem.ObjectBase)
  else
    Result := AItem.Text;
  case AItem.Index of
    ixNone:
      if ALane >= 0 then
        Fail(tmAsmVectorIndex);
    ixRegister, ixConstant: begin
      if AItem.Index = ixRegister then
        Index := Reg(AItem.IndexReg.Typ, AItem.IndexReg.Num)
      else
        Index := AItem.IndexValue;
      if ALane > 0 then
        Index := '(' + Index + ') + ' + UnicodeString(IntToStr(ALane));
      Result := Result + '[' + Index + ']';
    end;
  end;
end;

procedure TTopazAssembly.Emit(const AText: UnicodeString);
var
  Target: SizeInt;
begin
  Target := FLine - FContext.FirstLine;
  while FOutput.Count <= Target do
    FOutput.Add('');
  if Target < 0 then
    Target := 0;
  FOutput[Target] := FOutput[Target] + String(AText) + ' ';
end;

procedure TTopazAssembly.Generate(AIndex: SizeInt);
var
  Instr: TTopazAsmInstruction;
  D, A, B, T, U, N, Text: UnicodeString;
  I, Lanes, Bits: Integer;
  Item: TTopazAsmPoolItem;
  Compare: TTopazAsmType;
  K: SizeInt;
  Forwarding: Boolean;
  Destination, Produced: UnicodeString;

  function LabelOf(ATarget: SizeInt): UnicodeString;
  begin
    Result := UnicodeString(IntToStr(FLabelBase + ATarget));
  end;

  procedure Assign(const ATarget, AValue: UnicodeString);
  begin
    if Forwarding and (ATarget = Destination) then
      Produced := '(' + AValue + ')'
    else
      Emit(ATarget + ' := ' + AValue + ';');
  end;

  function Unsigned(const AValue: UnicodeString; AType: TTopazAsmType): UnicodeString;
  begin
    if AType = atX then
      Result := 'LongNatural(' + AValue + ')'
    else
      Result := 'Natural(' + AValue + ')';
  end;

  function Signed(const AValue: UnicodeString; AType: TTopazAsmType): UnicodeString;
  begin
    if AType = atX then
      Result := 'LongInteger(' + AValue + ')'
    else
      Result := 'Integer(' + AValue + ')';
  end;

  procedure Arithmetic(AOp: TTopazAsmOp; const ATarget, ALeft, ARight: UnicodeString;
    AType: TTopazAsmType);
  var
    Mask, Count, Temporary, One: UnicodeString;
    Width: Integer;
    Shift: Int64;
  begin
    Width := 32;
    if AType = atX then
      Width := 64;
    Mask := UnicodeString(IntToStr(Width - 1));
    if ((AOp in [aoLsl, aoAsr, aoRor]) and Instr.Immediate) and TryStrToInt64(String(ARight), Shift) then
      Count := UnicodeString(IntToStr(Shift and (Width - 1)))
    else
      Count := '((' + ARight + ') and ' + Mask + ')';
    case AOp of
      aoAdd, aoFadd: Assign(ATarget, ALeft + ' + ' + ARight);
      aoSub, aoFsub: Assign(ATarget, ALeft + ' - ' + ARight);
      aoMul, aoFmul: Assign(ATarget, ALeft + ' * ' + ARight);
      aoSdiv:
        if AType in [atW, atX] then
          Assign(ATarget, ALeft + ' div ' + ARight)
        else
          Assign(ATarget, ALeft + ' / ' + ARight);
      aoFdiv: Assign(ATarget, ALeft + ' / ' + ARight);
      aoSrem: Assign(ATarget, ALeft + ' mod ' + ARight);
      aoUdiv: Assign(ATarget, Signed(Unsigned(ALeft, AType) + ' div ' + Unsigned(ARight, AType), AType));
      aoUrem: Assign(ATarget, Signed(Unsigned(ALeft, AType) + ' mod ' + Unsigned(ARight, AType), AType));
      aoAnd: Assign(ATarget, ALeft + ' and ' + ARight);
      aoOrr: Assign(ATarget, ALeft + ' or ' + ARight);
      aoEor: Assign(ATarget, ALeft + ' xor ' + ARight);
      aoLsl: Assign(ATarget, ALeft + ' shl ' + Count);
      aoLsr:
        if Instr.Immediate and TryStrToInt64(String(ARight), Shift) then begin
          Shift := Shift and (Width - 1);
          if Shift = 0 then
            Assign(ATarget, ALeft)
          else
            Assign(ATarget, '(' + ALeft + ' shr ' + UnicodeString(IntToStr(Shift)) + ') and ' +
              UnicodeString(IntToStr(High(Int64) shr (Shift - 1 + 64 - Width))));
        end else begin
          Temporary := Temp('one', AType);
          Assign(Temporary, '1');
          Emit('if ' + Count + ' = 0 then ' + ATarget + ' := ' + ALeft + ' else ' + ATarget +
            ' := (' + ALeft + ' shr ' + Count + ') and (((' + Temporary + ' shl (' + Mask + ' - ' + Count +
            ')) - 1) * 2 + 1);');
        end;
      aoAsr: Assign(ATarget, ALeft + ' shr ' + Count);
      aoRor: begin
        Temporary := Temp('ror', AType);
        Assign(Temporary, ALeft);
        One := Temp('one', AType);
        Assign(One, '1');
        Emit('if ' + Count + ' = 0 then ' + ATarget + ' := ' + Temporary + ' else ' + ATarget +
          ' := ((' + Temporary + ' shr ' + Count + ') and (((' + One + ' shl (' + Mask + ' - ' + Count +
          ')) - 1) * 2 + 1)) or (' + Temporary + ' shl (' + UnicodeString(IntToStr(Width)) + ' - ' +
          Count + '));');
      end;
      aoSmin, aoFmin:
        Emit('if ' + ARight + ' < ' + ALeft + ' then ' + ATarget + ' := ' + ARight +
          ' else ' + ATarget + ' := ' + ALeft + ';');
      aoSmax, aoFmax:
        Emit('if ' + ARight + ' > ' + ALeft + ' then ' + ATarget + ' := ' + ARight +
          ' else ' + ATarget + ' := ' + ALeft + ';');
      aoUmin:
        Emit('if ' + Unsigned(ARight, AType) + ' < ' + Unsigned(ALeft, AType) + ' then ' +
          ATarget + ' := ' + ARight + ' else ' + ATarget + ' := ' + ALeft + ';');
      aoUmax:
        Emit('if ' + Unsigned(ARight, AType) + ' > ' + Unsigned(ALeft, AType) + ' then ' +
          ATarget + ' := ' + ARight + ' else ' + ATarget + ' := ' + ALeft + ';');
    end;
  end;

  function Arguments(const AItem: TTopazAsmPoolItem): UnicodeString;
  var
    J: Integer;
  begin
    Result := '';
    for J := 0 to High(AItem.Args) do begin
      if J > 0 then
        Result := Result + ', ';
      Result := Result + Reg(AItem.Args[J].Typ, AItem.Args[J].Num);
    end;
  end;

begin
  Instr := FCode[AIndex];
  FLine := Instr.Line;
  Produced := '';
  Destination := '';
  Forwarding := CanForward(AIndex);
  if Forwarding then
    Destination := Reg(Instr.Typ, Instr.Rd);

  if IsVector(Instr.Typ) and (Instr.Op <> aoAddv) then begin
    GenerateVector(AIndex);
    exit;
  end;

  case Instr.Op of
    aoNop, aoDmb: ;
    aoInc: Assign(Reg(Instr.Typ, Instr.Rd), Reg(Instr.Typ, Instr.Rd) + ' + 1');
    aoDec: Assign(Reg(Instr.Typ, Instr.Rd), Reg(Instr.Typ, Instr.Rd) + ' - 1');
    aoSgn: begin
      T := Temp('sgn', Instr.Typ);
      D := Reg(Instr.Typ, Instr.Rd);
      Assign(T, Reg(Instr.Typ, Instr.Ra));
      Emit('if ' + T + ' > 0 then ' + D + ' := 1 else if ' + T + ' < 0 then ' + D +
        ' := 0 - 1 else ' + D + ' := 0;');
    end;
    aoMov:
      if Instr.Immediate then
        Assign(Reg(Instr.Typ, Instr.Rd), FPool[Instr.Rb].Text)
      else
        Assign(Reg(Instr.Typ, Instr.Rd), SourceValue(Instr.Typ, Instr.Ra));
    aoLdr: Assign(Reg(Instr.Typ, Instr.Rd), Memory(FPool[Instr.Rb]));
    aoStr: Assign(Memory(FPool[Instr.Rb]), SourceValue(Instr.Typ, Instr.Rd));
    aoCvt: begin
      A := Reg(TTopazAsmType(Instr.Ext), Instr.Ra);
      D := Reg(Instr.Typ, Instr.Rd);
      case Instr.Typ of
        atW: Assign(D, 'Integer(' + A + ')');
        atX: Assign(D, 'LongInteger(' + A + ')');
        else Assign(D, A);
      end;
    end;
    aoCvts: Assign(Reg(Instr.Typ, Instr.Rd), 'String(' + Reg(TTopazAsmType(Instr.Ext), Instr.Ra) + ')');
    aoPush, aoPop: begin
      K := Length(FStates[AIndex].Stack);
      if Instr.Op = aoPop then
        Dec(K);
      T := Variable('stk' + UnicodeString(IntToStr(K) + '_' + IntToStr(Ord(Instr.Typ))),
        TopazType(Instr.Typ));
      if Instr.Op = aoPush then
        Assign(T, Reg(Instr.Typ, Instr.Rd))
      else
        Assign(Reg(Instr.Typ, Instr.Rd), T);
    end;
    aoAdd, aoSub, aoMul, aoSdiv, aoUdiv, aoSrem, aoUrem, aoAnd, aoOrr, aoEor,
    aoLsl, aoLsr, aoAsr, aoRor, aoSmin, aoSmax, aoUmin, aoUmax, aoFadd, aoFsub,
    aoFmul, aoFdiv, aoFmin, aoFmax:
      Arithmetic(Instr.Op, Reg(Instr.Typ, Instr.Rd), SourceValue(Instr.Typ, Instr.Ra),
        Operand(Instr, Instr.Rb, Instr.Typ), Instr.Typ);
    aoFmadd: Assign(Reg(Instr.Typ, Instr.Rd), Reg(Instr.Typ, Instr.Ra) + ' * ' +
      Reg(Instr.Typ, Instr.Rb) + ' + ' + Reg(Instr.Typ, Instr.Ext));
    aoNeg: Assign(Reg(Instr.Typ, Instr.Rd), '0 - ' + SourceValue(Instr.Typ, Instr.Ra));
    aoMvn: Assign(Reg(Instr.Typ, Instr.Rd), SourceValue(Instr.Typ, Instr.Ra) + ' xor (0 - 1)');
    aoAbs: begin
      T := Temp('abs', Instr.Typ);
      D := Reg(Instr.Typ, Instr.Rd);
      Assign(T, Reg(Instr.Typ, Instr.Ra));
      Emit('if ' + T + ' < 0 then ' + D + ' := 0 - ' + T + ' else ' + D + ' := ' + T + ';');
    end;
    aoFsqrt: begin
      T := Temp('root', Instr.Typ);
      U := Temp('next', Instr.Typ);
      A := Reg(Instr.Typ, Instr.Ra);
      D := Reg(Instr.Typ, Instr.Rd);
      Emit('if not (' + A + ' > 0) or (' + A + ' * 0.5 = ' + A + ') then ' + T + ' := ' + A +
        ' else begin ' + T + ' := ' + A +
        '; if ' + T + ' < 1 then ' + T + ' := 1; ' + U + ' := 0; while ' + U + ' <> ' + T +
        ' do begin ' + U + ' := ' + T + '; ' + T + ' := (' + T + ' + ' + A + ' / ' + T +
        ') * 0.5; if ' + T + ' >= ' + U + ' then begin ' + T + ' := ' + U + '; end; end; end;');
      Assign(D, T);
    end;
    aoClz, aoCtz, aoCnt: begin
      Bits := 32;
      if Instr.Typ = atX then
        Bits := 64;
      T := Temp('bits', Instr.Typ);
      U := Temp('count', Instr.Typ);
      Assign(T, Reg(Instr.Typ, Instr.Ra));
      if Instr.Op = aoCnt then begin
        Assign(U, '0');
        Emit('while ' + T + ' <> 0 do begin ' + T + ' := ' + T + ' and (' + T +
          ' - 1); ' + U + ' := ' + U + ' + 1; end;');
      end else begin
        N := Temp('half', Instr.Typ);
        if Instr.Op = aoCtz then begin
          Assign(U, UnicodeString(IntToStr(Bits)));
          Emit('if ' + T + ' <> 0 then begin ' + U + ' := 0;');
          I := Bits div 2;
          while I > 0 do begin
            Emit('if (' + T + ' and ' + UnicodeString(IntToStr((Int64(1) shl I) - 1)) + ') = 0 then begin ' +
              U + ' := ' + U + ' + ' + UnicodeString(IntToStr(I)) + '; ' + T + ' := ' + T + ' shr ' +
              UnicodeString(IntToStr(I)) + '; end;');
            I := I div 2;
          end;
          Emit('end;');
        end else begin
          Assign(U, '0');
          Emit('if ' + T + ' >= 0 then begin ' + U + ' := ' + UnicodeString(IntToStr(Bits)) + ';');
          I := Bits div 2;
          while I > 0 do begin
            Emit(N + ' := ' + T + ' shr ' + UnicodeString(IntToStr(I)) + '; if ' + N + ' <> 0 then begin ' +
              U + ' := ' + U + ' - ' + UnicodeString(IntToStr(I)) + '; ' + T + ' := ' + N + '; end;');
            I := I div 2;
          end;
          Emit(U + ' := ' + U + ' - ' + T + '; end;');
        end;
      end;
      Assign(Reg(Instr.Typ, Instr.Rd), U);
    end;
    aoRev: begin
      Bits := 4;
      if Instr.Typ = atX then
        Bits := 8;
      T := Temp('rev', Instr.Typ);
      U := Temp('out', Instr.Typ);
      N := Variable('byte', 'Integer');
      Assign(T, Reg(Instr.Typ, Instr.Ra));
      Assign(U, '0');
      Assign(N, '0');
      Emit('while ' + N + ' < ' + UnicodeString(IntToStr(Bits)) + ' do begin ' + U + ' := (' + U +
        ' shl 8) or (' + T + ' and 255); ' + T + ' := (' + T + ' shr 8) and ' +
        UnicodeString(IntToStr(High(Int64) shr (71 - Bits * 8))) + '; ' + N + ' := ' + N + ' + 1; end;');
      Assign(Reg(Instr.Typ, Instr.Rd), U);
    end;
    aoCmp, aoFcmp:
      if NeedsTemporaries(AIndex) then begin
        Assign(Temp('lhs', Instr.Typ), Reg(Instr.Typ, Instr.Ra));
        Assign(Temp('rhs', Instr.Typ), Operand(Instr, Instr.Rb, Instr.Typ));
      end;
    aoCsel: begin
      Text := Predicate(AIndex, False);
      D := Reg(Instr.Typ, Instr.Rd);
      Emit('if ' + Text + ' then ' + D + ' := ' + Reg(Instr.Typ, Instr.Ra) + ' else ' + D +
        ' := ' + Reg(Instr.Typ, Instr.Rb) + ';');
    end;
    aoBcond, aoCbz, aoCbnz:
      Emit('__ASMJUMPIF(' + LabelOf(AIndex + Instr.Value) + ', ' + Predicate(AIndex, False) + ');');
    aoB: Emit('__ASMJUMP(' + LabelOf(AIndex + Instr.Value) + ');');
    aoRet:
      if (FContext.ReturnType <> '') and not FContext.IsGenerator then
        Emit('Result := ' + Reg(TypeOfDeclaration(FContext.ReturnType), 0) + '; exit;')
      else
        Emit('exit;');
    aoBl, aoBlr: begin
      Item := FPool[Instr.Rb];
      if Instr.Op = aoBlr then
        Text := Reg(atO, Item.CalleeReg.Num)
      else if Item.CalleeInRegister then
        Text := Reg(atO, Item.CalleeReg.Num) + '.' + Item.Text
      else
        Text := Item.Text;
      Text := Text + '(' + Arguments(Item) + ')';
      if Item.HasResult then
        Assign(Reg(Item.ResultReg.Typ, Item.ResultReg.Num), Text)
      else
        Emit(Text + ';');
    end;
    aoNew: begin
      Item := FPool[Instr.Rb];
      Assign(Reg(atO, Instr.Rd), Item.Text + '.Create(' + Arguments(Item) + ')');
    end;
    aoCast: begin
      Item := FPool[Instr.Rb];
      Assign(Reg(Instr.Typ, Instr.Rd), Item.Text + '(' + Arguments(Item) + ')');
    end;
    aoYield: Emit('yield ' + Reg(Instr.Typ, Instr.Ra) + ';');
    aoWait:
      if Instr.Ext = 1 then
        Assign(Reg(Instr.Typ, Instr.Rd), Reg(atO, Instr.Ra) + '.Wait()')
      else
        Emit(Reg(atO, Instr.Ra) + '.Wait();');
    aoLen: begin
      if Instr.Immediate then
        A := Memory(FPool[Instr.Rb])
      else
        A := Reg(atO, Instr.Ra);
      Assign(Reg(Instr.Typ, Instr.Rd), '__ASMLEN(' + A + ')');
    end;
    aoCpy: begin
      T := Variable('index', 'Integer');
      N := Variable('limit', 'Integer');
      U := Variable('buffer', 'auto');
      D := Reg(atO, Instr.Rd);
      A := Reg(atO, Instr.Ra);
      Assign(N, 'Integer(' + Reg(Instr.Typ, Instr.Rb) + ')');
      Assign(U, '[]');
      Assign(T, '0');
      Emit('while ' + T + ' < ' + N + ' do begin ' + U + '.Add(' + A + '[' + T + ']); ' + T + ' := ' + T + ' + 1; end;');
      Assign(T, '0');
      Emit('while ' + T + ' < ' + N + ' do begin ' + D + '[' + T + '] := ' + U + '[' + T + ']; ' + T + ' := ' + T + ' + 1; end;');
      Assign(U, 'nil');
    end;
    aoSet: begin
      T := Variable('index', 'Integer');
      N := Variable('limit', 'Integer');
      D := Reg(atO, Instr.Rd);
      A := Reg(Instr.Typ, Instr.Ra);
      Assign(N, 'Integer(' + Reg(TTopazAsmType(Instr.Ext), Instr.Rb) + ')');
      Assign(T, '0');
      Emit('while ' + T + ' < ' + N + ' do begin ' + D + '[' + T + '] := ' + A + '; ' + T + ' := ' + T + ' + 1; end;');
    end;
    aoAddv: begin
      Compare := LaneType(Instr.Typ);
      T := Temp('sum', Compare);
      Assign(T, Lane(Instr.Typ, Instr.Ra, 0));
      for I := 1 to LaneCount(Instr.Typ) - 1 do
        Assign(T, T + ' + ' + Lane(Instr.Typ, Instr.Ra, I));
      Assign(Reg(TTopazAsmType(Instr.Ext), Instr.Rd), T);
    end;
    aoLdadd: begin
      T := Temp('old', Instr.Typ);
      B := Memory(FPool[Instr.Rb]);
      Emit('synchronized begin ' + T + ' := ' + B + '; ' + B + ' := ' + T + ' + ' +
        Reg(Instr.Typ, Instr.Ra) + '; end;');
      Assign(Reg(Instr.Typ, Instr.Rd), T);
    end;
    aoCas: begin
      T := Temp('old', Instr.Typ);
      B := Memory(FPool[Instr.Rb]);
      D := Reg(Instr.Typ, Instr.Rd);
      Emit('synchronized begin ' + T + ' := ' + B + '; if ' + T + ' = ' + D + ' then ' + B +
        ' := ' + Reg(Instr.Typ, Instr.Ra) + '; end;');
      Assign(D, T);
    end;
  end;
  FForwardText := '';
  if Forwarding then begin
    FForwardText := Produced;
    FForwardType := Instr.Typ;
    FForwardNumber := Instr.Rd;
  end;
end;

function TTopazAssembly.RegisterBit(AType: TTopazAsmType; ANumber: Integer): QWord;
begin
  Result := 0;
  if (ANumber < 0) or (ANumber >= ZeroRegister) then
    exit;
  case AType of
    atW, atX: Result := QWord(1) shl ANumber;
    atS, atD: Result := QWord(1) shl (RegisterCount + ANumber);
  end;
end;

procedure TTopazAssembly.Usage(AIndex: SizeInt; out AUse, ADef: QWord);
var
  Instr, Compare: TTopazAsmInstruction;
  Direct: Boolean;

  procedure Use(AType: TTopazAsmType; ANumber: Integer);
  begin
    AUse := AUse or RegisterBit(AType, ANumber);
  end;

  procedure Define;
  begin
    ADef := RegisterBit(Instr.Typ, Instr.Rd);
  end;

  procedure UseSource;
  begin
    if not Instr.Immediate then
      Use(Instr.Typ, Instr.Rb);
  end;

  procedure UseMemory(AItem: Integer);
  begin
    if FPool[AItem].Index = ixRegister then
      Use(FPool[AItem].IndexReg.Typ, FPool[AItem].IndexReg.Num);
  end;

  procedure UseCompare;
  begin
    Compare := FCode[CompareOf(AIndex, Direct)];
    Use(Compare.Typ, Compare.Ra);
    if not Compare.Immediate then
      Use(Compare.Typ, Compare.Rb);
  end;

  procedure UseResult;
  begin
    if FContext.IsFunction and (FContext.ReturnType <> '') and not FContext.IsGenerator then
      Use(TypeOfDeclaration(FContext.ReturnType), 0);
  end;

begin
  AUse := 0;
  ADef := 0;
  if AIndex >= Length(FCode) then begin
    UseResult;
    exit;
  end;
  Instr := FCode[AIndex];
  if IsVector(Instr.Typ) then begin
    AUse := High(QWord);
    exit;
  end;
  case Instr.Op of
    aoNop, aoDmb, aoB: ;
    aoMov: begin
      if not Instr.Immediate then
        Use(Instr.Typ, Instr.Ra);
      Define;
    end;
    aoLdr: begin
      UseMemory(Instr.Rb);
      Define;
    end;
    aoStr: begin
      Use(Instr.Typ, Instr.Rd);
      UseMemory(Instr.Rb);
    end;
    aoAdd, aoSub, aoMul, aoSdiv, aoUdiv, aoSrem, aoUrem, aoAnd, aoOrr, aoEor,
    aoLsl, aoLsr, aoAsr, aoRor, aoSmin, aoSmax, aoUmin, aoUmax, aoFadd, aoFsub,
    aoFmul, aoFdiv, aoFmin, aoFmax: begin
      Use(Instr.Typ, Instr.Ra);
      UseSource;
      Define;
    end;
    aoNeg, aoAbs, aoMvn: begin
      Use(Instr.Typ, Instr.Ra);
      Define;
    end;
    aoCmp, aoFcmp: ;
    aoBcond: UseCompare;
    aoCsel: begin
      UseCompare;
      Use(Instr.Typ, Instr.Ra);
      Use(Instr.Typ, Instr.Rb);
      Define;
    end;
    aoCbz, aoCbnz: Use(Instr.Typ, Instr.Rd);
    aoRet: UseResult;
    else
      AUse := High(QWord);
  end;
end;

procedure TTopazAssembly.AnalyzeLiveness;
var
  I, Target: SizeInt;
  LiveIn: array of QWord;
  Use, Def, LiveOut, Next: QWord;
  Changed: Boolean;
begin
  SetLength(LiveIn, Length(FCode) + 1);
  SetLength(FLiveOut, Length(FCode) + 1);
  SetLength(FTargeted, Length(FCode) + 1);
  for I := 0 to High(LiveIn) do begin
    LiveIn[I] := 0;
    FLiveOut[I] := 0;
    FTargeted[I] := False;
  end;
  for I := 0 to High(FCode) do
    if FCode[I].Op in [aoB, aoBcond, aoCbz, aoCbnz] then
      FTargeted[I + FCode[I].Value] := True;
  Usage(Length(FCode), Use, Def);
  LiveIn[Length(FCode)] := Use;

  repeat
    Changed := False;
    for I := High(FCode) downto 0 do begin
      LiveOut := 0;
      if FCode[I].Op in [aoB, aoBcond, aoCbz, aoCbnz] then begin
        Target := I + FCode[I].Value;
        LiveOut := LiveIn[Target];
      end;
      if not (FCode[I].Op in [aoB, aoRet]) then
        LiveOut := LiveOut or LiveIn[I + 1];
      Usage(I, Use, Def);
      Next := Use or (LiveOut and not Def);
      if (Next <> LiveIn[I]) or (LiveOut <> FLiveOut[I]) then begin
        LiveIn[I] := Next;
        FLiveOut[I] := LiveOut;
        Changed := True;
      end;
    end;
  until not Changed;
end;

procedure TTopazAssembly.GenerateVector(AIndex: SizeInt);
var
  Instr: TTopazAsmInstruction;
  Typ, Src: TTopazAsmType;
  I, Lanes, Bits, Half, Start: Integer;
  D, A, B, C, T, M, N, MinText, MaxText: UnicodeString;
  Scalar: TTopazAsmType;
  Float: Boolean;

  procedure Put(const AText: UnicodeString);
  begin
    Emit(AText);
  end;

  function Wrap(const AValue: UnicodeString): UnicodeString;
  begin
    case Typ of
      atV8H: Result := '(((' + AValue + ') + 32768) and 65535) - 32768';
      atV16B: Result := '(((' + AValue + ') + 128) and 255) - 128';
      else Result := AValue;
    end;
  end;

  function Narrow32(const AValue: UnicodeString): UnicodeString;
  begin
    Result := 'Integer(((' + AValue + ' + 2147483648) and 4294967295) - 2147483648)';
  end;

  function UVal(const AValue: UnicodeString): UnicodeString;
  begin
    case Typ of
      atV8H: Result := '((' + AValue + ') and 65535)';
      atV16B: Result := '((' + AValue + ') and 255)';
      atV4I: Result := 'Natural(' + AValue + ')';
      else Result := 'LongNatural(' + AValue + ')';
    end;
  end;

  function FromUnsigned(const AValue: UnicodeString): UnicodeString;
  begin
    case Typ of
      atV4I: Result := 'Integer(' + AValue + ')';
      atV2L: Result := 'LongInteger(' + AValue + ')';
      else Result := Wrap(AValue);
    end;
  end;

  function Ln(AType: TTopazAsmType; ANumber, ALane: Integer): UnicodeString;
  begin
    Result := Lane(AType, ANumber, ALane);
  end;

  function Tmp(AIndex: Integer): UnicodeString;
  begin
    Result := Variable('vt' + UnicodeString(IntToStr(Ord(Typ)) + '_' + IntToStr(AIndex)),
      TopazType(LaneType(Typ)));
  end;

  procedure Compare(const ACondition: UnicodeString);
  begin
    Put('if ' + ACondition + ' then ' + D + ' := 0 - 1 else ' + D + ' := 0;');
  end;

  procedure Sqrt(const ASource, ATarget: UnicodeString);
  var
    X, Y: UnicodeString;
  begin
    X := Temp('root', atD);
    Y := Temp('next', atD);
    Put('if not (' + ASource + ' > 0) or (' + ASource + ' * 0.5 = ' + ASource + ') then ' + X + ' := ' +
      ASource + ' else begin ' + X + ' := ' + ASource + '; if ' + X + ' < 1 then ' + X + ' := 1; ' +
      Y + ' := 0; while ' + Y + ' <> ' + X + ' do begin ' + Y + ' := ' + X + '; ' + X + ' := (' + X + ' + ' +
      ASource + ' / ' + X + ') * 0.5; if ' + X + ' >= ' + Y + ' then begin ' + X + ' := ' + Y +
      '; end; end; end;');
    Put(ATarget + ' := ' + X + ';');
  end;

  procedure Round_(const ASource, ATarget: UnicodeString; AOp: TTopazAsmOp);
  var
    F, Q: UnicodeString;
  begin
    F := Temp('flr', atD);
    Q := Temp('qtr', atD);
    Put('if (' + ASource + ' <> ' + ASource + ') or (' + ASource + ' >= 4503599627370496) or (' + ASource +
      ' <= 0 - 4503599627370496) then ' + ATarget + ' := ' + ASource + ' else begin ' +
      F + ' := Double(LongInteger(' + ASource + ')); ' +
      'if ' + F + ' > ' + ASource + ' then ' + F + ' := ' + F + ' - 1; ' +
      Q + ' := ' + ASource + ' - ' + F + '; ');
    case AOp of
      aoFrintz: Put('if (' + ASource + ' < 0) and (' + Q + ' > 0) then ' + F + ' := ' + F + ' + 1;');
      aoFrintm: ;
      aoFrintp: Put('if ' + Q + ' > 0 then ' + F + ' := ' + F + ' + 1;');
      else Put('if (' + Q + ' > 0.5) or ((' + Q + ' = 0.5) and ((LongInteger(' + F + ') mod 2) <> 0)) then ' +
        F + ' := ' + F + ' + 1;');
    end;
    Put(ATarget + ' := ' + F + '; end;');
  end;

begin
  Instr := FCode[AIndex];
  FLine := Instr.Line;
  Typ := Instr.Typ;
  Lanes := LaneCount(Typ);
  Bits := LaneBits(Typ);
  Float := IsFloatVector(Typ);
  Scalar := LaneType(Typ);
  Half := Lanes div 2;
  case Typ of
    atV8H: begin MinText := '(0 - 32768)'; MaxText := '32767'; end;
    atV16B: begin MinText := '(0 - 128)'; MaxText := '127'; end;
    else begin MinText := '((0 - 2147483647) - 1)'; MaxText := '2147483647'; end;
  end;

  case Instr.Op of
    aoZip1, aoZip2, aoUzp1, aoUzp2, aoTrn1, aoTrn2: begin
      for I := 0 to Lanes - 1 do begin
        case Instr.Op of
          aoZip1, aoZip2: begin
            Start := 0;
            if Instr.Op = aoZip2 then
              Start := Half;
            if I mod 2 = 0 then
              A := Ln(Typ, Instr.Ra, Start + I div 2)
            else
              A := Ln(Typ, Instr.Rb, Start + I div 2);
          end;
          aoUzp1, aoUzp2: begin
            Start := 0;
            if Instr.Op = aoUzp2 then
              Start := 1;
            if I < Half then
              A := Ln(Typ, Instr.Ra, I * 2 + Start)
            else
              A := Ln(Typ, Instr.Rb, (I - Half) * 2 + Start);
          end;
          else begin
            Start := 0;
            if Instr.Op = aoTrn2 then
              Start := 1;
            if I mod 2 = 0 then
              A := Ln(Typ, Instr.Ra, I + Start)
            else
              A := Ln(Typ, Instr.Rb, I - 1 + Start);
          end;
        end;
        Put(Tmp(I) + ' := ' + A + ';');
      end;
      for I := 0 to Lanes - 1 do
        Put(Ln(Typ, Instr.Rd, I) + ' := ' + Tmp(I) + ';');
      exit;
    end;
    aoExt: begin
      Start := Instr.Ext div (Bits div 8);
      for I := 0 to Lanes - 1 do begin
        if I + Start < Lanes then
          A := Ln(Typ, Instr.Ra, I + Start)
        else
          A := Ln(Typ, Instr.Rb, I + Start - Lanes);
        Put(Tmp(I) + ' := ' + A + ';');
      end;
      for I := 0 to Lanes - 1 do
        Put(Ln(Typ, Instr.Rd, I) + ' := ' + Tmp(I) + ';');
      exit;
    end;
    aoIns: begin
      A := Reg(Scalar, Instr.Ra);
      if Float then
        Put(Ln(Typ, Instr.Rd, Instr.Ext) + ' := ' + A + ';')
      else
        Put(Ln(Typ, Instr.Rd, Instr.Ext) + ' := ' + Wrap(A) + ';');
      exit;
    end;
    aoUmov, aoSmov: begin
      A := Ln(Typ, Instr.Ra, Instr.Ext);
      if (Instr.Op = aoUmov) and (Typ in [atV8H, atV16B]) then
        Put(Reg(Scalar, Instr.Rd) + ' := ' + UVal(A) + ';')
      else
        Put(Reg(Scalar, Instr.Rd) + ' := ' + A + ';');
      exit;
    end;
    aoSmaxv, aoSminv, aoUmaxv, aoUminv, aoFmaxv, aoFminv: begin
      T := Temp('red', Scalar);
      Put(T + ' := ' + Ln(Typ, Instr.Ra, 0) + ';');
      for I := 1 to Lanes - 1 do begin
        A := Ln(Typ, Instr.Ra, I);
        case Instr.Op of
          aoSmaxv, aoFmaxv: Put('if ' + A + ' > ' + T + ' then ' + T + ' := ' + A + ';');
          aoSminv, aoFminv: Put('if ' + A + ' < ' + T + ' then ' + T + ' := ' + A + ';');
          aoUmaxv: Put('if ' + UVal(A) + ' > ' + UVal(T) + ' then ' + T + ' := ' + A + ';');
          else Put('if ' + UVal(A) + ' < ' + UVal(T) + ' then ' + T + ' := ' + A + ';');
        end;
      end;
      if (Instr.Op in [aoUmaxv, aoUminv]) and (Typ in [atV8H, atV16B]) then
        Put(Reg(Scalar, Instr.Rd) + ' := ' + UVal(T) + ';')
      else
        Put(Reg(Scalar, Instr.Rd) + ' := ' + T + ';');
      exit;
    end;
    aoSxtl, aoUxtl: begin
      Src := NarrowVector(Typ);
      for I := 0 to Lanes - 1 do begin
        A := Ln(Src, Instr.Ra, I);
        if Instr.Op = aoUxtl then begin
          case Src of
            atV16B: A := '((' + A + ') and 255)';
            atV8H: A := '((' + A + ') and 65535)';
            else A := 'LongInteger(Natural(' + A + '))';
          end;
        end else if Typ = atV2L then
          A := 'LongInteger(' + A + ')';
        Put(Tmp(I) + ' := ' + A + ';');
      end;
      for I := 0 to Lanes - 1 do
        Put(Ln(Typ, Instr.Rd, I) + ' := ' + Tmp(I) + ';');
      exit;
    end;
  end;

  for I := 0 to Lanes - 1 do begin
    D := Ln(Typ, Instr.Rd, I);
    A := Ln(Typ, Instr.Ra, I);
    B := Ln(Typ, Instr.Rb, I);
    if Instr.Op in [aoFcmeq, aoFcmgt, aoFcmge] then begin
      A := Ln(FloatVector(Typ), Instr.Ra, I);
      B := Ln(FloatVector(Typ), Instr.Rb, I);
    end;
    case Instr.Op of
      aoLdr: Put(D + ' := ' + Wrap(Memory(FPool[Instr.Rb], I)) + ';');
      aoStr: Put(Memory(FPool[Instr.Rb], I) + ' := ' + D + ';');
      aoMovi: Put(D + ' := ' + Wrap(FPool[Instr.Rb].Text) + ';');
      aoDup:
        if Instr.Ext = 0 then
          Put(D + ' := ' + Wrap(Reg(Scalar, Instr.Ra)) + ';')
        else
          Put(Tmp(I) + ' := ' + Ln(Typ, Instr.Ra, Instr.Ext - 1) + ';');
      aoAdd, aoFadd: Put(D + ' := ' + Wrap(A + ' + ' + B) + ';');
      aoSub, aoFsub: Put(D + ' := ' + Wrap(A + ' - ' + B) + ';');
      aoMul, aoFmul: Put(D + ' := ' + Wrap(A + ' * ' + B) + ';');
      aoFdiv: Put(D + ' := ' + A + ' / ' + B + ';');
      aoFmadd: Put(D + ' := ' + A + ' * ' + B + ' + ' + Ln(Typ, Instr.Ext, I) + ';');
      aoAnd: Put(D + ' := ' + A + ' and ' + B + ';');
      aoOrr: Put(D + ' := ' + A + ' or ' + B + ';');
      aoEor: Put(D + ' := ' + A + ' xor ' + B + ';');
      aoBic: Put(D + ' := ' + A + ' and (' + B + ' xor (0 - 1));');
      aoMvn: Put(D + ' := ' + A + ' xor (0 - 1);');
      aoBsl: Put(D + ' := (' + D + ' and ' + A + ') or ((' + D + ' xor (0 - 1)) and ' + B + ');');
      aoSmin, aoFmin: Put('if ' + B + ' < ' + A + ' then ' + D + ' := ' + B + ' else ' + D + ' := ' + A + ';');
      aoSmax, aoFmax: Put('if ' + B + ' > ' + A + ' then ' + D + ' := ' + B + ' else ' + D + ' := ' + A + ';');
      aoUmin: Put('if ' + UVal(B) + ' < ' + UVal(A) + ' then ' + D + ' := ' + B + ' else ' + D + ' := ' + A + ';');
      aoUmax: Put('if ' + UVal(B) + ' > ' + UVal(A) + ' then ' + D + ' := ' + B + ' else ' + D + ' := ' + A + ';');
      aoNeg: Put(D + ' := ' + Wrap('0 - ' + A) + ';');
      aoAbs: begin
        T := Temp('abs', Scalar);
        Put(T + ' := ' + A + ';');
        Put('if ' + T + ' < 0 then ' + D + ' := ' + Wrap('0 - ' + T) + ' else ' + D + ' := ' + T + ';');
      end;
      aoFsqrt: Sqrt(A, D);
      aoFrintz, aoFrintm, aoFrintp, aoFrintn: Round_(A, D, Instr.Op);
      aoLsl: Put(D + ' := ' + Wrap(A + ' shl ' + FPool[Instr.Rb].Text) + ';');
      aoAsr: Put(D + ' := ' + A + ' shr ' + FPool[Instr.Rb].Text + ';');
      aoLsr: begin
        N := FPool[Instr.Rb].Text;
        if N = '0' then
          Put(D + ' := ' + A + ';')
        else
          Put(D + ' := ' + FromUnsigned(UVal(A) + ' shr ' + N) + ';');
      end;
      aoSqadd, aoSqsub, aoUqadd, aoUqsub: begin
        T := Temp('sat', atX);
        if Instr.Op in [aoSqadd, aoSqsub] then begin
          M := ' + ';
          if Instr.Op = aoSqsub then
            M := ' - ';
          Put(T + ' := LongInteger(' + A + ')' + M + 'LongInteger(' + B + ');');
          Put('if ' + T + ' > ' + MaxText + ' then ' + T + ' := ' + MaxText + ' else if ' + T + ' < ' + MinText +
            ' then ' + T + ' := ' + MinText + ';');
          if Typ = atV4I then
            Put(D + ' := Integer(' + T + ');')
          else
            Put(D + ' := Integer(' + T + ');');
        end else begin
          M := ' + ';
          if Instr.Op = aoUqsub then
            M := ' - ';
          case Typ of
            atV8H: C := '65535';
            atV16B: C := '255';
            else C := '4294967295';
          end;
          Put(T + ' := LongInteger(' + UVal(A) + ')' + M + 'LongInteger(' + UVal(B) + ');');
          Put('if ' + T + ' > ' + C + ' then ' + T + ' := ' + C + ' else if ' + T + ' < 0 then ' + T + ' := 0;');
          if Typ = atV4I then
            Put(D + ' := ' + Narrow32(T) + ';')
          else
            Put(D + ' := ' + Wrap(T) + ';');
        end;
      end;
      aoCmeq, aoFcmeq: Compare(A + ' = ' + B);
      aoCmgt, aoFcmgt: Compare(A + ' > ' + B);
      aoCmge, aoFcmge: Compare(A + ' >= ' + B);
      aoCmhi: Compare(UVal(A) + ' > ' + UVal(B));
      aoCmhs: Compare(UVal(A) + ' >= ' + UVal(B));
      aoScvtf: Put(D + ' := ' + TopazType(LaneType(Typ)) + '(' + Ln(IntVector(Typ), Instr.Ra, I) + ');');
      aoFcvtzs: begin
        A := Ln(FloatVector(Typ), Instr.Ra, I);
        if Typ = atV4I then
          Put('if ' + A + ' <> ' + A + ' then ' + D + ' := 0 else if ' + A + ' >= 2147483647 then ' + D +
            ' := 2147483647 else if ' + A + ' <= 0 - 2147483648 then ' + D + ' := (0 - 2147483647) - 1 else ' +
            D + ' := Integer(' + A + ');')
        else
          Put('if ' + A + ' <> ' + A + ' then ' + D + ' := 0 else if ' + A + ' >= 9223372036854775807 then ' + D +
            ' := 9223372036854775807 else if ' + A + ' <= 0 - 9223372036854775808 then ' + D +
            ' := (0 - 9223372036854775807) - 1 else ' + D + ' := LongInteger(' + A + ');');
      end;
      else Fail(tmAsmUnsupported, [OpNames[Instr.Op]]);
    end;
  end;
  if (Instr.Op = aoDup) and (Instr.Ext <> 0) then
    for I := 0 to Lanes - 1 do
      Put(Ln(Typ, Instr.Rd, I) + ' := ' + Tmp(I) + ';');
end;

function TTopazAssembly.CanForward(AIndex: SizeInt): Boolean;
var
  Producer, Consumer: TTopazAsmInstruction;
  Exact: Boolean;
  Uses_: Integer;
  Bit, Use, Def: QWord;

  procedure Count(ANumber: Integer);
  begin
    if ANumber = Producer.Rd then
      Inc(Uses_);
  end;

begin
  Result := False;
  if (AIndex + 1 >= Length(FCode)) or FTargeted[AIndex + 1] or
    not FStates[AIndex].Visited or not FStates[AIndex + 1].Visited then
    exit;
  Producer := FCode[AIndex];
  Consumer := FCode[AIndex + 1];
  if (Producer.Typ <> Consumer.Typ) or not (Producer.Typ in [atW, atX, atD]) then
    exit;
  Bit := RegisterBit(Producer.Typ, Producer.Rd);
  if Bit = 0 then
    exit;

  case Producer.Op of
    aoLdr: Exact := True;
    aoMov: Exact := not Producer.Immediate;
    aoLsr: begin
      if not Producer.Immediate then
        exit;
      Exact := True;
    end;
    aoAdd, aoSub, aoMul, aoAnd, aoOrr, aoEor, aoFadd, aoFsub, aoFmul, aoFdiv: Exact := False;
    aoMvn, aoNeg: Exact := False;
    aoLsl: begin
      if not Producer.Immediate then
        exit;
      Exact := False;
    end;
    else
      exit;
  end;

  Uses_ := 0;
  case Consumer.Op of
    aoAdd, aoSub, aoMul, aoAnd, aoOrr, aoEor, aoFadd, aoFsub, aoFmul, aoFdiv: begin
      Count(Consumer.Ra);
      if not Consumer.Immediate then
        Count(Consumer.Rb);
    end;
    aoMvn, aoNeg: Count(Consumer.Ra);
    aoMov:
      if not Consumer.Immediate then
        Count(Consumer.Ra);
    aoStr: begin
      if not Exact then
        exit;
      Count(Consumer.Rd);
      if (FPool[Consumer.Rb].Index = ixRegister) and
        (RegisterBit(FPool[Consumer.Rb].IndexReg.Typ, FPool[Consumer.Rb].IndexReg.Num) = Bit) then
        exit;
    end;
    else
      exit;
  end;
  if Uses_ <> 1 then
    exit;
  Usage(AIndex + 1, Use, Def);
  Result := ((Def and Bit) <> 0) or ((FLiveOut[AIndex + 1] and Bit) = 0);
end;

function TTopazAssembly.SourceValue(AType: TTopazAsmType; ANumber: Integer): UnicodeString;
begin
  if (FForwardText <> '') and (AType = FForwardType) and (ANumber = FForwardNumber) then
    Result := FForwardText
  else
    Result := Reg(AType, ANumber);
end;

function TTopazAssembly.IsJump(AIndex: SizeInt): Boolean;
begin
  Result := FStates[AIndex].Visited and (FCode[AIndex].Op in [aoB, aoBcond, aoCbz, aoCbnz]);
end;

function TTopazAssembly.CompareOf(AIndex: SizeInt; out ADirect: Boolean): SizeInt;
var
  I: SizeInt;

begin
  Result := AIndex - 1;
  while (Result > 0) and (FCode[Result].Op in [aoBcond, aoCsel]) do
    Dec(Result);
  ADirect := True;
  for I := Result + 1 to AIndex - 1 do
    if (FCode[I].Op = aoCsel) and ((FileOf(FCode[I].Typ) = FileOf(FCode[Result].Typ)) and
      ((FCode[I].Rd = FCode[Result].Ra) or
      (not FCode[Result].Immediate and (FCode[I].Rd = FCode[Result].Rb)))) then
      ADirect := False;
end;

function TTopazAssembly.NeedsTemporaries(ACompare: SizeInt): Boolean;
var
  I: SizeInt;
  Direct: Boolean;
begin
  I := ACompare + 1;
  while (I < Length(FCode)) and (FCode[I].Op in [aoBcond, aoCsel]) do begin
    CompareOf(I, Direct);
    if not Direct then
      exit(True);
    Inc(I);
  end;
  Result := False;
end;

function TTopazAssembly.Predicate(AIndex: SizeInt; ANegate: Boolean): UnicodeString;
const
  Inverse: array[TTopazAsmCond] of TTopazAsmCond = (acNe, acEq, acGe, acGt, acLe, acLt,
    acHs, acHi, acLs, acLo, acNone);
var
  Instr, Compare: TTopazAsmInstruction;
  A, B, Name: UnicodeString;
  Cond: TTopazAsmCond;
  Direct: Boolean;
  Index: SizeInt;
  Negated: Boolean;
begin
  Instr := FCode[AIndex];
  if Instr.Op in [aoCbz, aoCbnz] then begin
    if (Instr.Op = aoCbz) <> ANegate then
      exit(Reg(Instr.Typ, Instr.Rd) + ' = 0');
    exit(Reg(Instr.Typ, Instr.Rd) + ' <> 0');
  end;

  Index := CompareOf(AIndex, Direct);
  Compare := FCode[Index];
  if NeedsTemporaries(Index) then begin
    A := Temp('lhs', Compare.Typ);
    B := Temp('rhs', Compare.Typ);
  end else begin
    A := Reg(Compare.Typ, Compare.Ra);
    B := Operand(Compare, Compare.Rb, Compare.Typ);
  end;

  Cond := TTopazAsmCond(Instr.Ext);
  if (Cond in [acLo..acHs]) and (Compare.Typ in [atW, atX]) then begin
    if Compare.Typ = atX then
      Name := 'LongNatural('
    else
      Name := 'Natural(';
    A := Name + A + ')';
    B := Name + B + ')';
  end;

  Negated := False;
  if ANegate then
    if (Compare.Typ in [atW, atX]) or (Cond in [acEq, acNe]) then
      Cond := Inverse[Cond]
    else
      Negated := True;
  Result := A + ' ' + CondOperators[Cond] + ' ' + B;
  if Negated then
    Result := 'not (' + Result + ')';
end;

function TTopazAssembly.StructureLoop(AHeader, ABack: SizeInt): Boolean;
var
  Head, I, Tail: SizeInt;
  Conditional, Shared, Direct: Boolean;
begin
  Conditional := FCode[ABack].Op <> aoB;
  Tail := -1;
  if not Conditional then
    Tail := ABack;

  Head := -1;
  if IsJump(AHeader) and (FCode[AHeader].Op <> aoB) and
    (AHeader + FCode[AHeader].Value = ABack + 1) then
    Head := AHeader
  else if (FCode[AHeader].Op in [aoCmp, aoFcmp]) and (AHeader + 1 < ABack) and IsJump(AHeader + 1) and
    (FCode[AHeader + 1].Op = aoBcond) and (AHeader + 1 + FCode[AHeader + 1].Value = ABack + 1) then begin
    CompareOf(AHeader + 1, Direct);
    if not NeedsTemporaries(AHeader) then
      Head := AHeader + 1;
  end;

  Shared := False;
  for I := AHeader + 1 to ABack - 1 do
    if IsJump(I) and (I + FCode[I].Value = AHeader) then
      Shared := True;

  FLine := FCode[AHeader].Line;
  if (Head < 0) and Conditional and not Shared then begin
    Emit('repeat');
    Result := Structure(AHeader, ABack, -1, -1, ABack + 1, True);
    FLine := FCode[ABack].Line;
    Emit('until ' + Predicate(ABack, True) + ';');
    exit;
  end;

  if Head >= 0 then begin
    Emit('while ' + Predicate(Head, True) + ' do begin');
    Result := Structure(Head + 1, ABack, AHeader, Tail, ABack + 1, False);
  end else begin
    Emit('while true do begin');
    Result := Structure(AHeader, ABack, AHeader, Tail, ABack + 1, True);
  end;
  FLine := FCode[ABack].Line;
  if Conditional then
    Emit('if ' + Predicate(ABack, True) + ' then break;');
  Emit('end;');
end;

function TTopazAssembly.Structure(AStart, AStop, AContinue, ATail, ABreak: SizeInt;
  ALoopBody: Boolean): Boolean;
var
  I, J, Back, Target, Skip, Over: SizeInt;

  procedure Leave(const AStatement: UnicodeString);
  begin
    if FCode[I].Op = aoB then
      Emit(AStatement + ';')
    else
      Emit('if ' + Predicate(I, False) + ' then ' + AStatement + ';');
  end;

begin
  I := AStart;
  while I < AStop do begin
    Back := -1;
    if not (ALoopBody and (I = AStart)) then
      for J := AStop - 1 downto I do
        if IsJump(J) and (J + FCode[J].Value = I) then begin
          Back := J;
          break;
        end;
    if Back >= 0 then begin
      if not StructureLoop(I, Back) then
        exit(False);
      I := Back + 1;
      continue;
    end;

    FLine := FCode[I].Line;
    if not IsJump(I) then begin
      if FStates[I].Visited then
        Generate(I);
      Inc(I);
      continue;
    end;

    Target := I + FCode[I].Value;
    if Target = ABreak then
      Leave('break')
    else if Target = AContinue then
      Leave('continue')
    else if (FCode[I].Op <> aoB) and (Target > I) and (Target <= AStop) then begin
      Emit('if ' + Predicate(I, True) + ' then begin');
      Skip := Target - 1;
      Over := -1;
      if (Skip > I) and IsJump(Skip) and (FCode[Skip].Op = aoB) then
        Over := Skip + FCode[Skip].Value;
      if (Over > Target) and (Over <= AStop) and (Over <> ABreak) then begin
        if not Structure(I + 1, Skip, AContinue, ATail, ABreak, False) then
          exit(False);
        FLine := FCode[Skip].Line;
        Emit('end else begin');
        if not Structure(Target, Over, AContinue, ATail, ABreak, False) then
          exit(False);
        I := Over;
      end else begin
        if not Structure(I + 1, Target, AContinue, ATail, ABreak, False) then
          exit(False);
        I := Target;
      end;
      Emit('end;');
      continue;
    end else if (FCode[I].Op = aoB) and ((Target = I + 1) or ((I = AStop - 1) and (Target = AStop))) then
    else if (ATail >= 0) and (Target = ATail) then
      Leave('continue')
    else if (Target = Length(FCode)) and FContext.IsFunction then begin
      if (FContext.ReturnType <> '') and not FContext.IsGenerator then
        Leave('begin Result := ' + Reg(TypeOfDeclaration(FContext.ReturnType), 0) + '; exit; end')
      else
        Leave('exit');
    end else
      exit(False);
    Inc(I);
  end;
  Result := True;
end;

procedure TTopazAssembly.ResetOutput;
begin
  FOutput.Clear;
  FDeclared.Clear;
  FDeclarations := '';
end;

function TTopazAssembly.Lower: UnicodeString;
var
  I, IntArg, FloatArg, ObjectArg: Integer;
  K: SizeInt;
  Typ: TTopazAsmType;
  Targeted: array of Boolean;
  Prologue: UnicodeString;
  Structured: Boolean;
begin
  FLabelBase := LabelCounter;
  Inc(LabelCounter, Length(FCode) + 1);
  FUniquifier := FLabelBase;
  SetLength(Targeted, Length(FCode) + 1);
  for K := 0 to High(FCode) do
    if FCode[K].Op in [aoB, aoBcond, aoCbz, aoCbnz] then
      Targeted[K + FCode[K].Value] := True;

  AnalyzeLiveness;
  FForwardText := '';
  ResetOutput;
  Structured := Structure(0, Length(FCode), -1, -1, -1, False);
  if not Structured then begin
    ResetOutput;
    Optimize;
    Verify;
    AnalyzeLiveness;
    FForwardText := '';
    SetLength(Targeted, 0);
    SetLength(Targeted, Length(FCode) + 1);
    for K := 0 to High(FCode) do
      if FCode[K].Op in [aoB, aoBcond, aoCbz, aoCbnz] then
        Targeted[K + FCode[K].Value] := True;
  end;

  Prologue := '';
  if FContext.IsFunction then begin
    IntArg := 0;
    FloatArg := 0;
    ObjectArg := 0;
    for I := 0 to High(FContext.Params) do begin
      Typ := TypeOfDeclaration(FContext.Params[I].TypeName);
      case FileOf(Typ) of
        rfInt: begin
          Prologue := Prologue + Reg(Typ, IntArg) + ' := ' + FContext.Params[I].Name + '; ';
          Inc(IntArg);
        end;
        rfFloat: begin
          Prologue := Prologue + Reg(Typ, FloatArg) + ' := ' + FContext.Params[I].Name + '; ';
          Inc(FloatArg);
        end;
        else begin
          Prologue := Prologue + Reg(Typ, ObjectArg) + ' := ' + FContext.Params[I].Name + '; ';
          Inc(ObjectArg);
        end;
      end;
    end;
  end;

  if not Structured then
    for K := 0 to High(FCode) do begin
      FLine := FCode[K].Line;
      if Targeted[K] then
        Emit('__ASMLABEL(' + UnicodeString(IntToStr(FLabelBase + K)) + ');');
      if FStates[K].Visited then
        Generate(K);
    end;
  if Length(FCode) > 0 then
    FLine := FCode[High(FCode)].Line;
  if not Structured and Targeted[Length(FCode)] then
    Emit('__ASMLABEL(' + UnicodeString(IntToStr(FLabelBase + Length(FCode))) + ');');
  if FContext.IsFunction and (FContext.ReturnType <> '') and not FContext.IsGenerator and
    FStates[Length(FCode)].Visited then
    Emit('Result := ' + Reg(TypeOfDeclaration(FContext.ReturnType), 0) + ';');
  if not Structured then
    Emit('__ASMEND(' + UnicodeString(IntToStr(FLabelBase)) + ', ' + UnicodeString(IntToStr(Length(FCode) + 1)) + ');');

  if FOutput.Count = 0 then
    FOutput.Add('');
  FOutput[0] := String(FDeclarations + Prologue) + FOutput[0];
  Result := '';
  for I := 0 to FOutput.Count - 1 do begin
    Result := Result + UnicodeString(FOutput[I]);
    if I < FOutput.Count - 1 then
      Result := Result + #10;
  end;
end;

{$ifdef TOPAZ_ASM_NATIVE}
{$I inc/topaz.assembly.native.inc}
{$ifdef CPUX86_64}
{$I inc/topaz.assembly.x64.inc}
{$else}
{$I inc/topaz.assembly.arm64.inc}
{$endif}
{$endif}

function TTopazAssembly.Run(const ASource: UnicodeString; out AWords: TTopazAsmWords;
  out ANative: TTopazAsmBytes): UnicodeString;
var
  I, Start: SizeInt;
  Line: UnicodeString;
  {$ifdef TOPAZ_ASM_NATIVE}
  Native: TTopazAsmNative;
  {$endif}
begin
  FLine := FContext.FirstLine;
  Start := 1;
  for I := 1 to Length(ASource) + 1 do
    if (I > Length(ASource)) or (ASource[I] = #10) then begin
      Line := Copy(ASource, Start, I - Start);
      ParseLine(Line);
      Start := I + 1;
      Inc(FLine);
    end;
  ResolveLabels;
  AWords := Encode;
  Decode(AWords);
  Verify;
  Result := Lower;

  ANative := nil;
  {$ifdef TOPAZ_ASM_NATIVE}
  {$ifdef CPUX86_64}
  Native := TTopazAsmX64.Create(Self);
  {$else}
  Native := TTopazAsmARM64.Create(Self);
  {$endif}
  try
    ANative := Native.Run;
  finally
    Native.Free;
  end;
  {$endif}
end;

function TopazAsmWordClass(const AWord: UnicodeString): Char;
var
  Name, Rest: UnicodeString;
  Op: TTopazAsmOp;
  C: TTopazAsmCond;
  Number, Code: Integer;
begin
  Result := #0;
  Name := LowerCase(AWord);
  if Name = '' then
    exit;
  if (Name = 'wzr') or (Name = 'xzr') then
    exit('r');
  if (Copy(Name, 1, 2) = 'b.') then begin
    for C := acEq to acHs do
      if 'b.' + CondNames[C] = Name then
        exit('m');
    exit;
  end;
  for Op := Low(TTopazAsmOp) to High(TTopazAsmOp) do
    if (Op <> aoBcond) and (OpNames[Op] = Name) then
      exit('m');
  if Name[1] in ['w', 'x', 's', 'd', 'v', 'o'] then begin
    Rest := Copy(Name, 2, Length(Name));
    if Name[1] = 'v' then begin
      Code := Pos('.', Rest);
      if Code = 0 then
        exit;
      if (Copy(Rest, Code + 1, 2) <> '4s') and (Copy(Rest, Code + 1, 2) <> '4i') and
        (Copy(Rest, Code + 1, 2) <> '2d') and (Copy(Rest, Code + 1, 2) <> '2l') and
        (Copy(Rest, Code + 1, 2) <> '8h') and (Copy(Rest, Code + 1, 3) <> '16b') then
        exit;
      Rest := Copy(Rest, 1, Code - 1);
    end;
    if (Rest = '') or (Length(Rest) > 2) then
      exit;
    Val(string(Rest), Number, Code);
    if Code <> 0 then
      exit;
    if (Name[1] in ['w', 'x', 'o']) and (Number <= 30) then
      exit('r');
    if (Name[1] in ['s', 'd', 'v']) and (Number <= 31) then
      exit('r');
  end;
end;

function TopazAsmMnemonics: UnicodeString;
var
  Op: TTopazAsmOp;
  C: TTopazAsmCond;
begin
  Result := '';
  for Op := Low(TTopazAsmOp) to High(TTopazAsmOp) do
    if Op <> aoBcond then
      Result := Result + OpNames[Op] + ' ';
  for C := acEq to acHs do
    Result := Result + 'b.' + CondNames[C] + ' ';
  Result := Trim(Result);
end;

function TopazAsmRegisters: UnicodeString;
begin
  Result := 'w0 x0 s0 d0 o0 v0.4s v0.4i v0.2d v0.2l v0.8h v0.16b wzr xzr';
end;

function TopazAsmDescribe(const AWord: UnicodeString): UnicodeString;
var
  Name: UnicodeString;
begin
  Name := LowerCase(AWord);
  Result := '';
  if Copy(Name, 1, 2) = 'b.' then
    exit('Branches when the previous `cmp` or `fcmp` satisfies the condition ' + Copy(Name, 3, 2) + '.');
  case TopazAsmWordClass(Name) of
    'r': begin
      if (Name = 'wzr') or (Name = 'xzr') then
        exit('Zero register. Reads as zero and ignores writes.');
      case Name[1] of
        'w': exit('Integer register (32 bits, wraps).');
        'x': exit('LongInteger register (64 bits, wraps).');
        's': exit('Single register.');
        'd': exit('Double register.');
        'o': exit('Object register. Holds any other value with its run-time type.');
        'v': exit('Vector register with 2, 4, 8 or 16 lanes.');
      end;
    end;
    'm': ;
  else
    exit;
  end;
  case Name of
    'nop': Result := 'Does nothing.';
    'mov': Result := 'Copies a register, a constant `#n` or a string.';
    'ldr': Result := 'Loads a variable, field or element `[name, index]` into a register.';
    'str': Result := 'Stores a register into a variable, field or element `[name, index]`.';
    'cvt': Result := 'Converts a value between register widths and kinds.';
    'cvts': Result := 'Converts a value to a string in an object register.';
    'cast': Result := 'Converts a value with any Topaz type: `cast rd, TypeName, rn`.';
    'push': Result := 'Pushes a register onto the block stack.';
    'pop': Result := 'Pops the block stack into a register.';
    'csel': Result := 'Selects one of two registers by the condition of the preceding `cmp`.';
    'add': Result := 'Adds two values.';
    'sub': Result := 'Subtracts two values.';
    'mul': Result := 'Multiplies two values.';
    'sdiv': Result := 'Signed division. A zero divisor raises a catchable error.';
    'udiv': Result := 'Unsigned division. A zero divisor raises a catchable error.';
    'srem': Result := 'Signed remainder.';
    'urem': Result := 'Unsigned remainder.';
    'neg': Result := 'Negates a value.';
    'abs': Result := 'Absolute value.';
    'inc': Result := 'Adds one.';
    'dec': Result := 'Subtracts one.';
    'sgn': Result := 'Sign of a value: -1, 0 or 1.';
    'and': Result := 'Bitwise and.';
    'orr': Result := 'Bitwise or.';
    'eor': Result := 'Bitwise exclusive or.';
    'mvn': Result := 'Bitwise not.';
    'lsl': Result := 'Logical shift left. A count out of range gives zero.';
    'lsr': Result := 'Logical shift right. A count out of range gives zero.';
    'asr': Result := 'Arithmetic shift right.';
    'ror': Result := 'Rotate right.';
    'smin': Result := 'Signed minimum.';
    'smax': Result := 'Signed maximum.';
    'umin': Result := 'Unsigned minimum.';
    'umax': Result := 'Unsigned maximum.';
    'clz': Result := 'Counts leading zero bits.';
    'ctz': Result := 'Counts trailing zero bits.';
    'cnt': Result := 'Counts set bits.';
    'rev': Result := 'Reverses the byte order.';
    'fadd': Result := 'Floating point addition.';
    'fsub': Result := 'Floating point subtraction.';
    'fmul': Result := 'Floating point multiplication.';
    'fdiv': Result := 'Floating point division.';
    'fsqrt': Result := 'Floating point square root.';
    'fmin': Result := 'Floating point minimum.';
    'fmax': Result := 'Floating point maximum.';
    'fmadd': Result := 'Multiply and add, rounded twice.';
    'cmp': Result := 'Compares two integers. Must be followed directly by `b.cond` or `csel`.';
    'fcmp': Result := 'Compares two floating point values. Must be followed directly by `b.cond` or `csel`.';
    'cbz': Result := 'Branches when a register is zero.';
    'cbnz': Result := 'Branches when a register is not zero.';
    'b': Result := 'Unconditional branch to a label in the same block.';
    'bl': Result := 'Calls a function: `bl name, args` or `bl rd, name, args`.';
    'blr': Result := 'Calls a function held in an object register.';
    'ret': Result := 'Returns from an `@Assembly` function.';
    'new': Result := 'Creates an object: `new od, TypeName, args`.';
    'yield': Result := 'Yields a value from a generator.';
    'wait': Result := 'Waits for a task.';
    'len': Result := 'Length of an array, map or string.';
    'cpy': Result := 'Copies a block of elements.';
    'set': Result := 'Fills a block of elements.';
    'movi': Result := 'Sets every lane of a vector to a constant.';
    'dup': Result := 'Copies a scalar into every lane of a vector.';
    'addv': Result := 'Adds all lanes of a vector.';
    'bic': Result := 'Clears the bits of the first source that are set in the second.';
    'sqadd': Result := 'Adds lanes and saturates to the signed range.';
    'sqsub': Result := 'Subtracts lanes and saturates to the signed range.';
    'uqadd': Result := 'Adds lanes and saturates to the unsigned range.';
    'uqsub': Result := 'Subtracts lanes and saturates to the unsigned range.';
    'cmeq': Result := 'Sets a lane to -1 when the lanes are equal and to 0 otherwise.';
    'cmgt': Result := 'Sets a lane to -1 when the first is greater, compared with sign.';
    'cmge': Result := 'Sets a lane to -1 when the first is greater or equal, compared with sign.';
    'cmhi': Result := 'Sets a lane to -1 when the first is greater, compared without sign.';
    'cmhs': Result := 'Sets a lane to -1 when the first is greater or equal, compared without sign.';
    'fcmeq': Result := 'Compares floating point lanes for equality. The destination holds integer masks.';
    'fcmgt': Result := 'Compares floating point lanes for greater. The destination holds integer masks.';
    'fcmge': Result := 'Compares floating point lanes for greater or equal. The destination holds integer masks.';
    'bsl': Result := 'Bit select. Takes bits of the first source where the destination has ones and of the second elsewhere.';
    'ins': Result := 'Inserts a scalar into one lane of a vector.';
    'umov': Result := 'Reads one lane of a vector without sign extension.';
    'smov': Result := 'Reads one lane of a vector with sign extension.';
    'zip1': Result := 'Interleaves the lower halves of two vectors.';
    'zip2': Result := 'Interleaves the upper halves of two vectors.';
    'uzp1': Result := 'Collects the even lanes of two vectors.';
    'uzp2': Result := 'Collects the odd lanes of two vectors.';
    'trn1': Result := 'Transposes the even lanes of two vectors.';
    'trn2': Result := 'Transposes the odd lanes of two vectors.';
    'ext': Result := 'Extracts a vector from the concatenation of two vectors, starting at a byte offset.';
    'smaxv': Result := 'Largest lane of a vector, compared with sign.';
    'sminv': Result := 'Smallest lane of a vector, compared with sign.';
    'umaxv': Result := 'Largest lane of a vector, compared without sign.';
    'uminv': Result := 'Smallest lane of a vector, compared without sign.';
    'fmaxv': Result := 'Largest floating point lane of a vector.';
    'fminv': Result := 'Smallest floating point lane of a vector.';
    'scvtf': Result := 'Converts integer lanes to floating point lanes.';
    'fcvtzs': Result := 'Converts floating point lanes to integer lanes, truncating and saturating.';
    'sxtl': Result := 'Widens the lower half of a vector with sign extension.';
    'uxtl': Result := 'Widens the lower half of a vector with zero extension.';
    'frintz': Result := 'Rounds floating point lanes toward zero.';
    'frintm': Result := 'Rounds floating point lanes down.';
    'frintp': Result := 'Rounds floating point lanes up.';
    'frintn': Result := 'Rounds floating point lanes to the nearest even value.';
    'ldadd': Result := 'Atomic add. Only inside a `synchronized` block.';
    'cas': Result := 'Compare and swap. Only inside a `synchronized` block.';
    'dmb': Result := 'Memory barrier. Does nothing.';
  end;
end;

function TopazAsmParamRegister(const ATypeName: UnicodeString; var AInt, AFloat, AObject: Integer): UnicodeString;
var
  Typ: TTopazAsmType;
  Letter: UnicodeString;
begin
  Typ := TypeOfDeclaration(ATypeName);
  case Typ of
    atW: Letter := 'w';
    atX: Letter := 'x';
    atS: Letter := 's';
    atD: Letter := 'd';
  else
    Letter := 'o';
  end;
  case FileOf(Typ) of
    rfInt: begin
      Result := Letter + UnicodeString(IntToStr(AInt));
      Inc(AInt);
    end;
    rfFloat: begin
      Result := Letter + UnicodeString(IntToStr(AFloat));
      Inc(AFloat);
    end;
  else
    Result := Letter + UnicodeString(IntToStr(AObject));
    Inc(AObject);
  end;
end;

function TopazAsmForm(const AWord: UnicodeString; out AKinds: UnicodeString): UnicodeString;
var
  Name: UnicodeString;

begin
  Name := LowerCase(AWord);
  Result := '';
  AKinds := '';
  if Copy(Name, 1, 2) = 'b.' then begin
    AKinds := 'L';
    exit('label');
  end;
  case Name of
    'nop', 'ret', 'dmb': ;
    'mov': begin
      Result := 'rd, rn | #imm | text';
      AKinds := 'AA';
    end;
    'ldr': begin
      Result := 'rd, [name, index]';
      AKinds := 'AM';
    end;
    'str': begin
      Result := 'rs, [name, index]';
      AKinds := 'AM';
    end;
    'cvt': begin
      Result := 'rd, rn';
      AKinds := 'AA';
    end;
    'cvts': begin
      Result := 'od, rn';
      AKinds := 'OA';
    end;
    'cast': begin
      Result := 'rd, TypeName, rn';
      AKinds := 'ATA';
    end;
    'push': begin
      Result := 'rn';
      AKinds := 'A';
    end;
    'pop': begin
      Result := 'rd';
      AKinds := 'A';
    end;
    'csel': begin
      Result := 'rd, rn, rm';
      AKinds := 'AAA';
    end;
    'add', 'sub', 'mul', 'sdiv', 'udiv', 'srem', 'urem', 'and', 'orr', 'eor', 'smin', 'smax', 'umin', 'umax', 'lsl', 'lsr', 'asr', 'ror': begin
      Result := 'rd, rn, rm | #imm';
      AKinds := 'AAA';
    end;
    'neg', 'abs', 'mvn', 'clz', 'ctz', 'cnt', 'rev': begin
      Result := 'rd, rn';
      AKinds := 'RR';
    end;
    'inc', 'dec': begin
      Result := 'rd';
      AKinds := 'R';
    end;
    'sgn': begin
      Result := 'rd, rn';
      AKinds := 'RR';
    end;
    'fadd', 'fsub', 'fmul', 'fdiv', 'fmin', 'fmax': begin
      Result := 'dd, dn, dm';
      AKinds := 'FFF';
    end;
    'fsqrt': begin
      Result := 'dd, dn';
      AKinds := 'FF';
    end;
    'fmadd': begin
      Result := 'dd, dn, dm, da';
      AKinds := 'FFFF';
    end;
    'cmp': begin
      Result := 'rn, rm | #imm';
      AKinds := 'RR';
    end;
    'fcmp': begin
      Result := 'dn, dm';
      AKinds := 'FF';
    end;
    'cbz': begin
      Result := 'rn, label';
      AKinds := 'RL';
    end;
    'cbnz': begin
      Result := 'rn, label';
      AKinds := 'RL';
    end;
    'b': begin
      Result := 'label';
      AKinds := 'L';
    end;
    'bl': begin
      Result := '[rd,] name, args';
      AKinds := 'A';
    end;
    'blr': begin
      Result := 'on, args';
      AKinds := 'O';
    end;
    'new': begin
      Result := 'od, TypeName, args';
      AKinds := 'OT';
    end;
    'yield': begin
      Result := 'rn';
      AKinds := 'A';
    end;
    'wait': begin
      Result := '[rd,] on';
      AKinds := 'A';
    end;
    'len': begin
      Result := 'rd, [name]';
      AKinds := 'RM';
    end;
    'cpy': begin
      Result := 'od, os, wn';
      AKinds := 'OOR';
    end;
    'set': begin
      Result := 'od, rn, wn';
      AKinds := 'OAR';
    end;
    'movi': begin
      Result := 'vd, #imm';
      AKinds := 'V';
    end;
    'dup': begin
      Result := 'vd, rn';
      AKinds := 'VA';
    end;
    'addv': begin
      Result := 'rd, vn';
      AKinds := 'AV';
    end;
    'bic': begin
      Result := 'vd, vn, vm';
      AKinds := 'VVV';
    end;
    'sqadd': begin
      Result := 'vd, vn, vm';
      AKinds := 'VVV';
    end;
    'sqsub': begin
      Result := 'vd, vn, vm';
      AKinds := 'VVV';
    end;
    'uqadd': begin
      Result := 'vd, vn, vm';
      AKinds := 'VVV';
    end;
    'uqsub': begin
      Result := 'vd, vn, vm';
      AKinds := 'VVV';
    end;
    'cmeq': begin
      Result := 'vd, vn, vm';
      AKinds := 'VVV';
    end;
    'cmgt': begin
      Result := 'vd, vn, vm';
      AKinds := 'VVV';
    end;
    'cmge': begin
      Result := 'vd, vn, vm';
      AKinds := 'VVV';
    end;
    'cmhi': begin
      Result := 'vd, vn, vm';
      AKinds := 'VVV';
    end;
    'cmhs': begin
      Result := 'vd, vn, vm';
      AKinds := 'VVV';
    end;
    'fcmeq': begin
      Result := 'vd, vn, vm';
      AKinds := 'VVV';
    end;
    'fcmgt': begin
      Result := 'vd, vn, vm';
      AKinds := 'VVV';
    end;
    'fcmge': begin
      Result := 'vd, vn, vm';
      AKinds := 'VVV';
    end;
    'bsl': begin
      Result := 'vd, vn, vm';
      AKinds := 'VVV';
    end;
    'ins': begin
      Result := 'vd, #lane, rn';
      AKinds := 'VAA';
    end;
    'umov': begin
      Result := 'rd, vn, #lane';
      AKinds := 'AVA';
    end;
    'smov': begin
      Result := 'rd, vn, #lane';
      AKinds := 'AVA';
    end;
    'zip1': begin
      Result := 'vd, vn, vm';
      AKinds := 'VVV';
    end;
    'zip2': begin
      Result := 'vd, vn, vm';
      AKinds := 'VVV';
    end;
    'uzp1': begin
      Result := 'vd, vn, vm';
      AKinds := 'VVV';
    end;
    'uzp2': begin
      Result := 'vd, vn, vm';
      AKinds := 'VVV';
    end;
    'trn1': begin
      Result := 'vd, vn, vm';
      AKinds := 'VVV';
    end;
    'trn2': begin
      Result := 'vd, vn, vm';
      AKinds := 'VVV';
    end;
    'ext': begin
      Result := 'vd, vn, vm, #bytes';
      AKinds := 'VVVA';
    end;
    'smaxv': begin
      Result := 'rd, vn';
      AKinds := 'AV';
    end;
    'sminv': begin
      Result := 'rd, vn';
      AKinds := 'AV';
    end;
    'umaxv': begin
      Result := 'rd, vn';
      AKinds := 'AV';
    end;
    'uminv': begin
      Result := 'rd, vn';
      AKinds := 'AV';
    end;
    'fmaxv': begin
      Result := 'rd, vn';
      AKinds := 'AV';
    end;
    'fminv': begin
      Result := 'rd, vn';
      AKinds := 'AV';
    end;
    'scvtf': begin
      Result := 'vd, vn';
      AKinds := 'VV';
    end;
    'fcvtzs': begin
      Result := 'vd, vn';
      AKinds := 'VV';
    end;
    'sxtl': begin
      Result := 'vd, vn';
      AKinds := 'VV';
    end;
    'uxtl': begin
      Result := 'vd, vn';
      AKinds := 'VV';
    end;
    'frintz': begin
      Result := 'vd, vn';
      AKinds := 'VV';
    end;
    'frintm': begin
      Result := 'vd, vn';
      AKinds := 'VV';
    end;
    'frintp': begin
      Result := 'vd, vn';
      AKinds := 'VV';
    end;
    'frintn': begin
      Result := 'vd, vn';
      AKinds := 'VV';
    end;
    'ldadd': begin
      Result := 'rd, rn, [name]';
      AKinds := 'RRM';
    end;
    'cas': begin
      Result := 'rd, rn, rm, [name]';
      AKinds := 'RRRM';
    end;
  end;
end;

function TopazAsmAssemble(const ASource: UnicodeString;
  const AContext: TTopazAsmContext; out AWords: TTopazAsmWords;
  out ANative: TTopazAsmBytes): UnicodeString;
var
  Assembler: TTopazAssembly;
begin
  Assembler := TTopazAssembly.Create(AContext);
  try
    Result := Assembler.Run(ASource, AWords, ANative);
  finally
    Assembler.Free;
  end;
end;

end.
