{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Byte Code Types & Assembly
}

unit Topaz.ByteCode.Types;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, TypInfo;

type

  {$PACKENUM 1}
  TTopazXVirtualInstruction = (
    viNop := 0,
    viPos, viDoc,
    viStore, viMov, viTest,
    viVar, viConst, viAutoVar, viAutoConst,
    viPlus, viMinus, viNot,
    viAdd, viSub, viMul, viPow, viDiv, viFDiv, viMod, viAnd, viOr, viXor,
    viNullC, viLt, viGt, viEq, viLte, viGte, viNEq, viDiff, viIn, viShl, viShr,
    viAs, viIs,

    viAttr

    //vcPushl, vcPushstr, vcPush, vcPop,
    //vcVar, vcConst, vcAutoVar, vcAutoConst, vcRef,
    //vcMove, vcSet,
    //vcPushsf, vcPopsf,
    //vcCse, vcCsl,
    //vcDoc, vcHint, vcHintm, vcAttr,
    //vcOpu, vcOpb, vcTest,
    //vcJump, vcJumpf, vcJumpt,
    //vcTrye, vcTryl,
    //vcMemb, vcGet,
    //vcCall, vcCallext, vcYield,
    //vcRet, vcExit, vcExitv, vcStop, vcStopc
  );
  TTopazXVirtualInstructionModeSpace = (msDestination, msFirstSource, msSecondSource);
  TTopazXVirtualInstructionMode = (rmNone, rmImmediate, rmReference, rmRegister);
  {$PACKENUM DEFAULT}

  { TTopazXVirtualCode }

  TTopazXVirtualCode = packed record
  public
    procedure Reset;
    function ToString: UnicodeString;
  public
  case Byte of
    0: (
      Code: array [0..1] of UInt64;
    );
    1: (
      Instruction: TTopazXVirtualInstruction;
      Modes: array[TTopazXVirtualInstructionModeSpace] of TTopazXVirtualInstructionMode;
      Destination: UInt32;
      Source: record
        case Boolean of
          True: (Immediate: UInt64);
          False: (First, Second: UInt32);
      end;
    );
  end;

  TTopazVirtualByteCode = array of TTopazXVirtualCode;

const
  MAX_REGISTERS_COUNT = High(UInt32) div (SizeOf(Pointer) * 1024);

  function ByteCodeToString(ACode: TTopazVirtualByteCode; ASimple: Boolean = False): UnicodeString;

implementation

function ByteCodeToString(ACode: TTopazVirtualByteCode; ASimple: Boolean
  ): UnicodeString;
var
  i: SizeInt;
begin
  Result := '';

  for i := Low(ACode) to High(ACode) do begin
    if ASimple then
      Result += IntToHex(ACode[i].Code[0]) + '[' + IntToHex(ACode[i].Code[0]) {%H-}+ ']'
    else
      Result += ACode[i].ToString;

    if i < High(ACode) then
      Result += LineEnding;
  end;
end;

{ TTopazXVirtualCode }

procedure TTopazXVirtualCode.Reset;
begin
  FillChar(Self, SizeOf(TTopazXVirtualCode), 0);
end;

function TTopazXVirtualCode.ToString: UnicodeString;

  function ValToString(AValue: UInt64; AMode: TTopazXVirtualInstructionMode): UnicodeString;
  begin
    case AMode of
      rmNone:
        Result := '';
      rmImmediate:
        Result := '#';
      rmReference:
        Result := '@';
      rmRegister:
        Result := 'R';
    end;

    Result += {%H-}TrimLeft(IntToHex(AValue));
  end;

  function ImmToString(AMode: TTopazXVirtualInstructionMode): UnicodeString;
  begin
    Result := ValToString(Source.Immediate, AMode);
  end;

  function AddrToString(AModeSpace: TTopazXVirtualInstructionModeSpace): UnicodeString;
  begin
    case AModeSpace of
      msDestination:
        Result := ValToString(Destination, Modes[AModeSpace]);
      msFirstSource:
        Result := ValToString(Source.First, Modes[AModeSpace]);
      msSecondSource:
        Result := ValToString(Source.Second, Modes[AModeSpace]);
    end;
  end;

begin
  Result := UnicodeString({%H-}LowerCase(Copy(GetEnumName(TypeInfo(TTopazXVirtualInstruction), Integer(Instruction)), 3))) + ' ';

  try
    case Instruction of
      viPos:
        Result += AddrToString(msFirstSource) + ', ' + AddrToString(msSecondSource);
      viDoc:
        Result += AddrToString(msDestination);
      viStore:
        Result += ImmToString(rmReference);
      //...
    end;
  except
    Result := '';
  end;
end;

end.

