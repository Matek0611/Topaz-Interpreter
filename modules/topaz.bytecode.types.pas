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
  Classes, SysUtils;

type

  {$PACKENUM 1}
  TTopazXVirtualInstruction = (
    viNop := 0,
    viPos, viDoc,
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

implementation

{ TTopazXVirtualCode }

procedure TTopazXVirtualCode.Reset;
begin
  FillChar(Self, SizeOf(TTopazXVirtualCode), 0);
end;

end.

