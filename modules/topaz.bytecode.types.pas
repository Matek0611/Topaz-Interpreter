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
  Classes, SysUtils, TypInfo, StrUtils;

type

  {$PACKENUM 1}
  TTopazXVirtualInstruction = (
    viNop := 0,
    viPos, viDoc,
    viStore, viMov, viTest,
    viVar, viConst, viAutoVar, viAutoConst,
    viPlus, viMinus, viNot,
    viAdd, viSub, viMul, viPow, viDiv, viFDiv, viMod, viAnd, viOr, viXor,
    viNullC, viLt, viGt, viEq, viLEq, viGEq, viNEq, viDiff, viIn, viShl, viShr,
    viAs, viIs,
    viRef, viMemb,
    viPushSF, viPopSF, viCSe, viCSl,
    viJump, viJumpF, viJumpT,
    viStop, viExit, viYield,
    viArgNew, viCall,
    viAttr

    //vcHint, vcHintm,
    //vcTrye, vcTryl,
    //vcMemb, vcGet,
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

  { TTopazVirtualMachineBase }

  TTopazVirtualMachineBase = class
  public
    function HasGlobalType(AID: UInt32): Boolean; virtual;
    function GetLiteralEx(AValue: Pointer): Pointer; virtual;
    function GetPreprocessorEx: Pointer; virtual;

    function CreateObjectUnicode(AText: UnicodeString): Pointer; virtual;
    function CreateObjectChar(AChar: Char): Pointer; virtual;
    function CreateObjectWideChar(AChar: WideChar): Pointer; virtual;
    function CreateObjectInteger(ANumber: LongInt): Pointer; virtual;
    function CreateObjectLongInteger(ANumber: Int64): Pointer; virtual;
    function CreateObjectLongNatural(ANumber: QWord): Pointer; virtual;
    function CreateObjectFloat(ANumber: Double): Pointer; virtual;
    function CreateObjectBoolean(AValue: Boolean): Pointer; virtual;
  end;

const
  MAX_REGISTERS_COUNT = High(UInt32) div (SizeOf(Pointer) * 1024);
  MAX_ARGUMENTS_COUNT = 256;
  MAX_ARGUMENT_REGISTERS_COUNT = High(UInt32) div MAX_ARGUMENTS_COUNT;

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

  Result := {%H-}Trim({%H-}StringReplace(StringReplace(Result{%H-}, LineEnding + LineEnding + LineEnding, LineEnding, [rfReplaceAll]), LineEnding + LineEnding, LineEnding, [rfReplaceAll]));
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
        exit('R' {%H-}+ IntToStr(AValue));
    end;

    Result += {%H-}TrimLeftSet(IntToHex(AValue), [' ', '0']);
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
      viDoc, viPushSF:
        Result += AddrToString(msDestination);
      viStore, viMemb:
        Result += AddrToString(msDestination) + ', ' + ImmToString(rmReference);
      viMov, viPlus, viMinus, viNot:
        Result += AddrToString(msDestination) + ', ' + AddrToString(msFirstSource);
      viAutoVar, viAutoConst:
        Result += ImmToString(rmReference) + ' [' + AddrToString(msDestination) + ']';
      viVar, viConst:
        Result += ImmToString(rmReference) + ': ' + AddrToString(msDestination);
      viTest, viArgNew:
        Result += AddrToString(msFirstSource);
      viJump, viJumpT, viJumpF:
        Result += '^' + ImmToString(rmImmediate);
      viCall:
        Result += AddrToString(msDestination) + ' (' + ImmToString(rmNone) + ')';
      viAdd..viShr:
        Result += AddrToString(msDestination) + ', ' + AddrToString(msFirstSource) + ', ' + AddrToString(msSecondSource);
      viStop, viExit:
        if Modes[msDestination] <> rmNone then
          Result += '[' + AddrToString(msDestination) + ']';
      viAttr:
        Result += AddrToString(msFirstSource) + ' :: ' + AddrToString(msSecondSource);
      viNop, viPopSF, viCSe, viCSl: {...};
      else raise Exception.Create('');
    end;
  except
    Result := '';
  end;

  Result := Trim(Result);
end;

{ TTopazVirtualMachineBase }

function TTopazVirtualMachineBase.HasGlobalType(AID: UInt32): Boolean;
begin
  Result := False;
end;

function TTopazVirtualMachineBase.GetLiteralEx(AValue: Pointer): Pointer;
begin
  Result := nil;
end;

function TTopazVirtualMachineBase.GetPreprocessorEx: Pointer;
begin
  Result := nil;
end;

function TTopazVirtualMachineBase.CreateObjectUnicode(AText: UnicodeString):
  Pointer;
begin
  Result := nil;
end;

function TTopazVirtualMachineBase.CreateObjectChar(AChar: Char): Pointer;
begin
  Result := nil;
end;

function TTopazVirtualMachineBase.CreateObjectWideChar(AChar: WideChar): Pointer;
begin
  Result := nil;
end;

function TTopazVirtualMachineBase.CreateObjectInteger(ANumber: LongInt): Pointer;
begin
  Result := nil;
end;

function TTopazVirtualMachineBase.CreateObjectLongInteger(ANumber: Int64):
  Pointer;
begin
  Result := nil;
end;

function TTopazVirtualMachineBase.CreateObjectLongNatural(ANumber: QWord):
  Pointer;
begin
  Result := nil;
end;

function TTopazVirtualMachineBase.CreateObjectFloat(ANumber: Double): Pointer;
begin
  Result := nil;
end;

function TTopazVirtualMachineBase.CreateObjectBoolean(AValue: Boolean): Pointer;
begin
  Result := nil;
end;

end.

