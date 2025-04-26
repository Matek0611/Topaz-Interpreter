{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Operators For Basic Built-in Types
}

unit Topaz.ByteCode.Operators;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}
{$WARN 4104 off : Implicit string type conversion from "$1" to "$2"}
{$WARN 5026 off : Value parameter "$1" is assigned but never used}

interface

uses
  Classes, SysUtils, StrUtils, Math,
  Topaz.SourceUtils;

type

  TTopazInbuiltOperatorProc = procedure (AParams: array of Pointer; var AResult: Pointer);
  TTopazInbuiltOperatorProcs = array[{Operator} TTopazSourceTokenKind, {Left} TTopazObjectKind, {Right} TTopazObjectKind] of TTopazInbuiltOperatorProc;
  TTopazInbuiltOperatorResults = array[{Operator} TTopazSourceTokenKind, {Left} TTopazObjectKind, {Right} TTopazObjectKind] of TTopazObjectKind;

  { TTopazInbuiltOperators }

  TTopazInbuiltOperators = record
  public
    Procs: TTopazInbuiltOperatorProcs;
    Results: TTopazInbuiltOperatorResults;
  public
    procedure Add(AProc: TTopazInbuiltOperatorProc; AOperator: TTopazSourceTokenKind;
      ALeft, ARight, AResult: TTopazObjectKind); inline;
    procedure InitDefaults; inline;
  end;

var
  TopazInbuiltOperators: TTopazInbuiltOperators;

implementation

procedure TNPlusTN_(AParams: array of Pointer; var AResult: Pointer);
begin
  PByte(AResult)^ := PByte(AParams[0])^;
end;

procedure SNPlusSN_(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[0])^;
end;

procedure NNPlusNN_(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^;
end;

procedure LNPlusLN_(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^;
end;

procedure TIPlusTI_(AParams: array of Pointer; var AResult: Pointer);
begin
  PShortInt(AResult)^ := PShortInt(AParams[0])^;
end;

procedure SIPlusSI_(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[0])^;
end;

procedure NIPlusNI_(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^;
end;

procedure LIPlusLI_(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^;
end;

procedure SPlusS_(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^;
end;

procedure DPlusD_(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^;
end;

procedure CPlusC_(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^;
end;

procedure TNMinusTI_(AParams: array of Pointer; var AResult: Pointer);
begin
  PShortInt(AResult)^ := -PByte(AParams[0])^;
end;

procedure SNMinusSI_(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := -PWord(AParams[0])^;
end;

procedure NNMinusNI_(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := -PLongWord(AParams[0])^;
end;

procedure LNMinusLI_(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := -PQWord(AParams[0])^;
end;

procedure TIMinusTI_(AParams: array of Pointer; var AResult: Pointer);
begin
  PShortInt(AResult)^ := -PShortInt(AParams[0])^;
end;

procedure SIMinusSI_(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := -PSmallInt(AParams[0])^;
end;

procedure NIMinusNI_(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := -PLongint(AParams[0])^;
end;

procedure LIMinusLI_(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := -PInt64(AParams[0])^;
end;

procedure SMinusS_(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := -PSingle(AParams[0])^;
end;

procedure DMinusD_(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := -PDouble(AParams[0])^;
end;

procedure CMinusC_(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := -PCurrency(AParams[0])^;
end;

procedure TNNotTN_(AParams: array of Pointer; var AResult: Pointer);
begin
  PByte(AResult)^ := not PByte(AParams[0])^;
end;

procedure SNNotSN_(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := not PWord(AParams[0])^;
end;

procedure NNNotNN_(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := not PLongWord(AParams[0])^;
end;

procedure LNNotLN_(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := not PQWord(AParams[0])^;
end;

procedure TINotTI_(AParams: array of Pointer; var AResult: Pointer);
begin
  PShortInt(AResult)^ := not PShortInt(AParams[0])^;
end;

procedure SINotSI_(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := not PSmallInt(AParams[0])^;
end;

procedure NINotNI_(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := not PLongint(AParams[0])^;
end;

procedure LINotLI_(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := not PInt64(AParams[0])^;
end;

procedure SNotS_(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := not PSingle(AParams[0])^;
end;

procedure DNotD_(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := not PDouble(AParams[0])^;
end;

procedure CNotC_(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := not Double(PCurrency(AParams[0])^);
end;

procedure BNotB_(AParams: array of Pointer; var AResult: Pointer);
begin
  PBoolean(AResult)^ := not PBoolean(AParams[0])^;
end;

procedure CHRNotCHR_(AParams: array of Pointer; var AResult: Pointer);
begin
  PChar(AResult)^ := Char(not Ord(PChar(AParams[0])^));
end;

procedure WCHRNotWCHR_(AParams: array of Pointer; var AResult: Pointer);
begin
  PWideChar(AResult)^ := WideChar(not Ord(PWideChar(AParams[0])^));
end;

procedure STRNotB_(AParams: array of Pointer; var AResult: Pointer);
begin
  PBoolean(AResult)^ := not Assigned(AParams[0]);
end;

procedure ARRNotB_(AParams: array of Pointer; var AResult: Pointer);
var
  arr: array of Pointer;
begin
  arr := AParams[0];
  PBoolean(AResult)^ := Length(arr) = 0;
end;

procedure TNPlusTN_TN(AParams: array of Pointer; var AResult: Pointer);
begin
  PByte(AResult)^ := PByte(AParams[0])^ + PByte(AParams[1])^;
end;

procedure TNPlusSN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PByte(AParams[0])^ + PWord(AParams[1])^;
end;

procedure SNPlusTN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[0])^ + PByte(AParams[1])^;
end;

procedure TNPlusNN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PByte(AParams[0])^ + PLongWord(AParams[1])^;
end;

procedure NNPlusTN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ + PByte(AParams[1])^;
end;

procedure TNPlusLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PByte(AParams[0])^ + PQWord(AParams[1])^;
end;

procedure LNPlusTN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ + PByte(AParams[1])^;
end;

procedure TNPlusTI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PByte(AParams[0])^ + PShortInt(AParams[1])^;
end;

procedure TIPlusTN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PShortInt(AParams[0])^ + PByte(AParams[1])^;
end;

procedure TNPlusSI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PByte(AParams[0])^ + PSmallInt(AParams[1])^;
end;

procedure SIPlusTN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PSmallInt(AParams[0])^ + PByte(AParams[1])^;
end;

procedure TNPlusNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PByte(AParams[0])^ + PLongint(AParams[1])^;
end;

procedure NIPlusTN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ + PByte(AParams[1])^;
end;

procedure TNPlusLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PByte(AParams[0])^ + PInt64(AParams[1])^;
end;

procedure LIPlusTN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ + PByte(AParams[1])^;
end;

procedure TNPlusS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PByte(AParams[0])^ + PSingle(AParams[1])^;
end;

procedure SPlusTN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ + PByte(AParams[1])^;
end;

procedure TNPlusD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PByte(AParams[0])^ + PDouble(AParams[1])^;
end;

procedure DPlusTN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ + PByte(AParams[1])^;
end;

procedure TNPlusC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PByte(AParams[0])^ + PCurrency(AParams[1])^;
end;

procedure CPlusTN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ + PByte(AParams[1])^;
end;

procedure TNPlusCHR_TN(AParams: array of Pointer; var AResult: Pointer);
begin
  PByte(AResult)^ := PByte(AParams[0])^ + Ord(PChar(AParams[1])^);
end;

procedure CHRPlusTN_TN(AParams: array of Pointer; var AResult: Pointer);
begin
  PByte(AResult)^ := PByte(AParams[1])^ + Ord(PChar(AParams[0])^);
end;

procedure TNPlusWCHR_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PByte(AParams[0])^ + Ord(PWideChar(AParams[1])^);
end;

procedure WCHRPlusTN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PByte(AParams[1])^ + Ord(PWideChar(AParams[0])^);
end;

procedure TNPlusASTR_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := IntToStr(PByte(AParams[0])^) + AnsiString(AParams[1]);
end;

procedure ASTRPlusTN_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := IntToStr(PByte(AParams[1])^) + AnsiString(AParams[0]);
end;

procedure TNPlusWSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := IntToStr(PByte(AParams[0])^) + WideString(AParams[1]);
end;

procedure WSTRPlusTN_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := IntToStr(PByte(AParams[1])^) + WideString(AParams[0]);
end;

procedure TNPlusRSTR_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := IntToStr(PByte(AParams[0])^) + RawByteString(AParams[1]);
end;

procedure RSTRPlusTN_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := IntToStr(PByte(AParams[1])^) + RawByteString(AParams[0]);
end;

procedure TNPlusUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := IntToStr(PByte(AParams[0])^) + UnicodeString(AParams[1]);
end;

procedure USTRPlusTN_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := IntToStr(PByte(AParams[1])^) + UnicodeString(AParams[0]);
end;

procedure SNPlusSN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[0])^ + PWord(AParams[1])^;
end;

procedure SNPlusNN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PWord(AParams[0])^ + PLongWord(AParams[1])^;
end;

procedure NNPlusSN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ + PWord(AParams[1])^;
end;

procedure SNPlusLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PWord(AParams[0])^ + PQWord(AParams[1])^;
end;

procedure LNPlusSN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ + PWord(AParams[1])^;
end;

procedure SNPlusTI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PWord(AParams[0])^ + PShortInt(AParams[1])^;
end;

procedure TIPlusSN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PShortInt(AParams[0])^ + PWord(AParams[1])^;
end;

procedure SNPlusSI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PWord(AParams[0])^ + PSmallInt(AParams[1])^;
end;

procedure SIPlusSN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PSmallInt(AParams[0])^ + PWord(AParams[1])^;
end;

procedure SNPlusNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PWord(AParams[0])^ + PLongint(AParams[1])^;
end;

procedure NIPlusSN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ + PWord(AParams[1])^;
end;

procedure SNPlusLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PWord(AParams[0])^ + PInt64(AParams[1])^;
end;

procedure LIPlusSN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ + PWord(AParams[1])^;
end;

procedure SNPlusS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PWord(AParams[0])^ + PSingle(AParams[1])^;
end;

procedure SPlusSN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ + PWord(AParams[1])^;
end;

procedure SNPlusD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PWord(AParams[0])^ + PDouble(AParams[1])^;
end;

procedure DPlusSN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ + PWord(AParams[1])^;
end;

procedure SNPlusC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PWord(AParams[0])^ + PCurrency(AParams[1])^;
end;

procedure CPlusSN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ + PWord(AParams[1])^;
end;

procedure SNPlusCHR_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[0])^ + Ord(PChar(AParams[1])^);
end;

procedure CHRPlusSN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[1])^ + Ord(PChar(AParams[0])^);
end;

procedure SNPlusWCHR_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[0])^ + Ord(PWideChar(AParams[1])^);
end;

procedure WCHRPlusSN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[1])^ + Ord(PWideChar(AParams[0])^);
end;

procedure SNPlusASTR_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := IntToStr(PWord(AParams[0])^) + AnsiString(AParams[1]);
end;

procedure ASTRPlusSN_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := IntToStr(PWord(AParams[1])^) + AnsiString(AParams[0]);
end;

procedure SNPlusWSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := IntToStr(PWord(AParams[0])^) + WideString(AParams[1]);
end;

procedure WSTRPlusSN_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := IntToStr(PWord(AParams[1])^) + WideString(AParams[0]);
end;

procedure SNPlusRSTR_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := IntToStr(PWord(AParams[0])^) + RawByteString(AParams[1]);
end;

procedure RSTRPlusSN_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := IntToStr(PWord(AParams[1])^) + RawByteString(AParams[0]);
end;

procedure SNPlusUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := IntToStr(PWord(AParams[0])^) + UnicodeString(AParams[1]);
end;

procedure USTRPlusSN_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := IntToStr(PWord(AParams[1])^) + UnicodeString(AParams[0]);
end;

procedure NNPlusNN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ + PLongWord(AParams[1])^;
end;

procedure NNPlusLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PLongWord(AParams[0])^ + PQWord(AParams[1])^;
end;

procedure LNPlusNN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ + PLongWord(AParams[1])^;
end;

procedure NNPlusTI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongWord(AParams[0])^ + PShortInt(AParams[1])^;
end;

procedure TIPlusNN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PShortInt(AParams[0])^ + PLongWord(AParams[1])^;
end;

procedure NNPlusSI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongWord(AParams[0])^ + PSmallInt(AParams[1])^;
end;

procedure SIPlusNN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PSmallInt(AParams[0])^ + PLongWord(AParams[1])^;
end;

procedure NNPlusNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongWord(AParams[0])^ + PLongint(AParams[1])^;
end;

procedure NIPlusNN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ + PLongWord(AParams[1])^;
end;

procedure NNPlusLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongWord(AParams[0])^ + PInt64(AParams[1])^;
end;

procedure LIPlusNN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ + PLongWord(AParams[1])^;
end;

procedure NNPlusS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PLongWord(AParams[0])^ + PSingle(AParams[1])^;
end;

procedure SPlusNN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ + PLongWord(AParams[1])^;
end;

procedure NNPlusD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongWord(AParams[0])^ + PDouble(AParams[1])^;
end;

procedure DPlusNN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ + PLongWord(AParams[1])^;
end;

procedure NNPlusC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PLongWord(AParams[0])^ + PCurrency(AParams[1])^;
end;

procedure CPlusNN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ + PLongWord(AParams[1])^;
end;

procedure NNPlusCHR_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ + Ord(PChar(AParams[1])^);
end;

procedure CHRPlusNN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[1])^ + Ord(PChar(AParams[0])^);
end;

procedure NNPlusWCHR_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ + Ord(PWideChar(AParams[1])^);
end;

procedure WCHRPlusNN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[1])^ + Ord(PWideChar(AParams[0])^);
end;

procedure NNPlusASTR_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := IntToStr(PLongWord(AParams[0])^) + AnsiString(AParams[1]);
end;

procedure ASTRPlusNN_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := IntToStr(PLongWord(AParams[1])^) + AnsiString(AParams[0]);
end;

procedure NNPlusWSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := IntToStr(PLongWord(AParams[0])^) + WideString(AParams[1]);
end;

procedure WSTRPlusNN_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := IntToStr(PLongWord(AParams[1])^) + WideString(AParams[0]);
end;

procedure NNPlusRSTR_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := IntToStr(PLongWord(AParams[0])^) + RawByteString(AParams[1]);
end;

procedure RSTRPlusNN_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := IntToStr(PLongWord(AParams[1])^) + RawByteString(AParams[0]);
end;

procedure NNPlusUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := IntToStr(PLongWord(AParams[0])^) + UnicodeString(AParams[1]);
end;

procedure USTRPlusNN_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := IntToStr(PLongWord(AParams[1])^) + UnicodeString(AParams[0]);
end;

procedure LNPlusLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ + PQWord(AParams[1])^;
end;

procedure LNPlusTI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PQWord(AParams[0])^ + PShortInt(AParams[1])^;
end;

procedure TIPlusLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PShortInt(AParams[0])^ + PQWord(AParams[1])^;
end;

procedure LNPlusSI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PQWord(AParams[0])^ + PSmallInt(AParams[1])^;
end;

procedure SIPlusLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PSmallInt(AParams[0])^ + PQWord(AParams[1])^;
end;

procedure LNPlusNI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PQWord(AParams[0])^ + PLongint(AParams[1])^;
end;

procedure NIPlusLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongint(AParams[0])^ + PQWord(AParams[1])^;
end;

procedure LNPlusLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PQWord(AParams[0])^ + PInt64(AParams[1])^;
end;

procedure LIPlusLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ + PQWord(AParams[1])^;
end;

procedure LNPlusS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PQWord(AParams[0])^ + PSingle(AParams[1])^;
end;

procedure SPlusLN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ + PQWord(AParams[1])^;
end;

procedure LNPlusD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PQWord(AParams[0])^ + PDouble(AParams[1])^;
end;

procedure DPlusLN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ + PQWord(AParams[1])^;
end;

procedure LNPlusC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PQWord(AParams[0])^ + PCurrency(AParams[1])^;
end;

procedure CPlusLN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ + PQWord(AParams[1])^;
end;

procedure LNPlusCHR_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ + Ord(PChar(AParams[1])^);
end;

procedure CHRPlusLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[1])^ + Ord(PChar(AParams[0])^);
end;

procedure LNPlusWCHR_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ + Ord(PWideChar(AParams[1])^);
end;

procedure WCHRPlusLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[1])^ + Ord(PWideChar(AParams[0])^);
end;

procedure LNPlusASTR_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := IntToStr(PQWord(AParams[0])^) + AnsiString(AParams[1]);
end;

procedure ASTRPlusLN_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := IntToStr(PQWord(AParams[1])^) + AnsiString(AParams[0]);
end;

procedure LNPlusWSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := IntToStr(PQWord(AParams[0])^) + WideString(AParams[1]);
end;

procedure WSTRPlusLN_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := IntToStr(PQWord(AParams[1])^) + WideString(AParams[0]);
end;

procedure LNPlusRSTR_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := IntToStr(PQWord(AParams[0])^) + RawByteString(AParams[1]);
end;

procedure RSTRPlusLN_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := IntToStr(PQWord(AParams[1])^) + RawByteString(AParams[0]);
end;

procedure LNPlusUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := IntToStr(PQWord(AParams[0])^) + UnicodeString(AParams[1]);
end;

procedure USTRPlusLN_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := IntToStr(PQWord(AParams[1])^) + UnicodeString(AParams[0]);
end;

procedure TIPlusTI_TI(AParams: array of Pointer; var AResult: Pointer);
begin
  PShortInt(AResult)^ := PShortInt(AParams[0])^ + PShortInt(AParams[1])^;
end;

procedure TIPlusSI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PShortInt(AParams[0])^ + PSmallInt(AParams[1])^;
end;

procedure SIPlusTI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PSmallInt(AParams[0])^ + PShortInt(AParams[1])^;
end;

procedure TIPlusNI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PShortInt(AParams[0])^ + PLongint(AParams[1])^;
end;

procedure NIPlusTI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongint(AParams[0])^ + PShortInt(AParams[1])^;
end;

procedure TIPlusLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PShortInt(AParams[0])^ + PInt64(AParams[1])^;
end;

procedure LIPlusTI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ + PShortInt(AParams[1])^;
end;

procedure TIPlusS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PShortInt(AParams[0])^ + PSingle(AParams[1])^;
end;

procedure SPlusTI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ + PShortInt(AParams[1])^;
end;

procedure TIPlusD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PShortInt(AParams[0])^ + PDouble(AParams[1])^;
end;

procedure DPlusTI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ + PShortInt(AParams[1])^;
end;

procedure TIPlusC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PShortInt(AParams[0])^ + PCurrency(AParams[1])^;
end;

procedure CPlusTI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ + PShortInt(AParams[1])^;
end;

procedure TIPlusCHR_TI(AParams: array of Pointer; var AResult: Pointer);
begin
  PShortInt(AResult)^ := PShortInt(AParams[0])^ + Ord(PChar(AParams[1])^);
end;

procedure CHRPlusTI_TI(AParams: array of Pointer; var AResult: Pointer);
begin
  PShortInt(AResult)^ := PShortInt(AParams[1])^ + Ord(PChar(AParams[0])^);
end;

procedure TIPlusWCHR_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PShortInt(AParams[0])^ + Ord(PWideChar(AParams[1])^);
end;

procedure WCHRPlusTI_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PShortInt(AParams[1])^ + Ord(PWideChar(AParams[0])^);
end;

procedure TIPlusASTR_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := IntToStr(PShortInt(AParams[0])^) + AnsiString(AParams[1]);
end;

procedure ASTRPlusTI_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := IntToStr(PShortInt(AParams[1])^) + AnsiString(AParams[0]);
end;

procedure TIPlusWSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := IntToStr(PShortInt(AParams[0])^) + WideString(AParams[1]);
end;

procedure WSTRPlusTI_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := IntToStr(PShortInt(AParams[1])^) + WideString(AParams[0]);
end;

procedure TIPlusRSTR_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := IntToStr(PShortInt(AParams[0])^) + RawByteString(AParams[1]);
end;

procedure RSTRPlusTI_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := IntToStr(PShortInt(AParams[1])^) + RawByteString(AParams[0]);
end;

procedure TIPlusUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := IntToStr(PShortInt(AParams[0])^) + UnicodeString(AParams[1]);
end;

procedure USTRPlusTI_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := IntToStr(PShortInt(AParams[1])^) + UnicodeString(AParams[0]);
end;

procedure SIPlusSI_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[0])^ + PSmallInt(AParams[1])^;
end;

procedure SIPlusNI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PSmallInt(AParams[0])^ + PLongint(AParams[1])^;
end;

procedure NIPlusSI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongint(AParams[0])^ + PSmallInt(AParams[1])^;
end;

procedure SIPlusLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PSmallInt(AParams[0])^ + PInt64(AParams[1])^;
end;

procedure LIPlusSI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ + PSmallInt(AParams[1])^;
end;

procedure SIPlusS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSmallInt(AParams[0])^ + PSingle(AParams[1])^;
end;

procedure SPlusSI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ + PSmallInt(AParams[1])^;
end;

procedure SIPlusD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSmallInt(AParams[0])^ + PDouble(AParams[1])^;
end;

procedure DPlusSI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ + PSmallInt(AParams[1])^;
end;

procedure SIPlusC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PSmallInt(AParams[0])^ + PCurrency(AParams[1])^;
end;

procedure CPlusSI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ + PSmallInt(AParams[1])^;
end;

procedure SIPlusCHR_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[0])^ + Ord(PChar(AParams[1])^);
end;

procedure CHRPlusSI_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[1])^ + Ord(PChar(AParams[0])^);
end;

procedure SIPlusWCHR_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[0])^ + Ord(PWideChar(AParams[1])^);
end;

procedure WCHRPlusSI_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[1])^ + Ord(PWideChar(AParams[0])^);
end;

procedure SIPlusASTR_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := IntToStr(PSmallInt(AParams[0])^) + AnsiString(AParams[1]);
end;

procedure ASTRPlusSI_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := IntToStr(PSmallInt(AParams[1])^) + AnsiString(AParams[0]);
end;

procedure SIPlusWSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := IntToStr(PSmallInt(AParams[0])^) + WideString(AParams[1]);
end;

procedure WSTRPlusSI_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := IntToStr(PSmallInt(AParams[1])^) + WideString(AParams[0]);
end;

procedure SIPlusRSTR_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := IntToStr(PSmallInt(AParams[0])^) + RawByteString(AParams[1]);
end;

procedure RSTRPlusSI_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := IntToStr(PSmallInt(AParams[1])^) + RawByteString(AParams[0]);
end;

procedure SIPlusUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := IntToStr(PSmallInt(AParams[0])^) + UnicodeString(AParams[1]);
end;

procedure USTRPlusSI_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := IntToStr(PSmallInt(AParams[1])^) + UnicodeString(AParams[0]);
end;

procedure NIPlusNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ + PLongint(AParams[1])^;
end;

procedure NIPlusLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongint(AParams[0])^ + PInt64(AParams[1])^;
end;

procedure LIPlusNI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ + PLongint(AParams[1])^;
end;

procedure NIPlusS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PLongint(AParams[0])^ + PSingle(AParams[1])^;
end;

procedure SPlusNI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ + PLongint(AParams[1])^;
end;

procedure NIPlusD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongint(AParams[0])^ + PDouble(AParams[1])^;
end;

procedure DPlusNI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ + PLongint(AParams[1])^;
end;

procedure NIPlusC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PLongint(AParams[0])^ + PCurrency(AParams[1])^;
end;

procedure CPlusNI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ + PLongint(AParams[1])^;
end;

procedure NIPlusCHR_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ + Ord(PChar(AParams[1])^);
end;

procedure CHRPlusNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[1])^ + Ord(PChar(AParams[0])^);
end;

procedure NIPlusWCHR_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ + Ord(PWideChar(AParams[1])^);
end;

procedure WCHRPlusNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[1])^ + Ord(PWideChar(AParams[0])^);
end;

procedure NIPlusASTR_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := IntToStr(PLongint(AParams[0])^) + AnsiString(AParams[1]);
end;

procedure ASTRPlusNI_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := IntToStr(PLongint(AParams[1])^) + AnsiString(AParams[0]);
end;

procedure NIPlusWSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := IntToStr(PLongint(AParams[0])^) + WideString(AParams[1]);
end;

procedure WSTRPlusNI_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := IntToStr(PLongint(AParams[1])^) + WideString(AParams[0]);
end;

procedure NIPlusRSTR_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := IntToStr(PLongint(AParams[0])^) + RawByteString(AParams[1]);
end;

procedure RSTRPlusNI_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := IntToStr(PLongint(AParams[1])^) + RawByteString(AParams[0]);
end;

procedure NIPlusUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := IntToStr(PLongint(AParams[0])^) + UnicodeString(AParams[1]);
end;

procedure USTRPlusNI_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := IntToStr(PLongint(AParams[1])^) + UnicodeString(AParams[0]);
end;

procedure LIPlusLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ + PInt64(AParams[1])^;
end;

procedure LIPlusS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PInt64(AParams[0])^ + PSingle(AParams[1])^;
end;

procedure SPlusLI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ + PInt64(AParams[1])^;
end;

procedure LIPlusD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PInt64(AParams[0])^ + PDouble(AParams[1])^;
end;

procedure DPlusLI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ + PInt64(AParams[1])^;
end;

procedure LIPlusC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PInt64(AParams[0])^ + PCurrency(AParams[1])^;
end;

procedure CPlusLI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ + PInt64(AParams[1])^;
end;

procedure LIPlusCHR_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ + Ord(PChar(AParams[1])^);
end;

procedure CHRPlusLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[1])^ + Ord(PChar(AParams[0])^);
end;

procedure LIPlusWCHR_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ + Ord(PWideChar(AParams[1])^);
end;

procedure WCHRPlusLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[1])^ + Ord(PWideChar(AParams[0])^);
end;

procedure LIPlusASTR_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := IntToStr(PInt64(AParams[0])^) + AnsiString(AParams[1]);
end;

procedure ASTRPlusLI_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := IntToStr(PInt64(AParams[1])^) + AnsiString(AParams[0]);
end;

procedure LIPlusWSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := IntToStr(PInt64(AParams[0])^) + WideString(AParams[1]);
end;

procedure WSTRPlusLI_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := IntToStr(PInt64(AParams[1])^) + WideString(AParams[0]);
end;

procedure LIPlusRSTR_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := IntToStr(PInt64(AParams[0])^) + RawByteString(AParams[1]);
end;

procedure RSTRPlusLI_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := IntToStr(PInt64(AParams[1])^) + RawByteString(AParams[0]);
end;

procedure LIPlusUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := IntToStr(PInt64(AParams[0])^) + UnicodeString(AParams[1]);
end;

procedure USTRPlusLI_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := IntToStr(PInt64(AParams[1])^) + UnicodeString(AParams[0]);
end;

procedure SPlusS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ + PSingle(AParams[1])^;
end;

procedure SPlusD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSingle(AParams[0])^ + PDouble(AParams[1])^;
end;

procedure DPlusS_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ + PSingle(AParams[1])^;
end;

procedure SPlusC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PSingle(AParams[0])^ + PCurrency(AParams[1])^;
end;

procedure CPlusS_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ + PSingle(AParams[1])^;
end;

procedure SPlusCHR_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ + Ord(PChar(AParams[1])^);
end;

procedure CHRPlusS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[1])^ + Ord(PChar(AParams[0])^);
end;

procedure SPlusWCHR_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ + Ord(PWideChar(AParams[1])^);
end;

procedure WCHRPlusS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[1])^ + Ord(PWideChar(AParams[0])^);
end;

procedure SPlusASTR_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := FloatToStr(PSingle(AParams[0])^, TopazConvertFormatSettings) + AnsiString(AParams[1]);
end;

procedure ASTRPlusS_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := FloatToStr(PSingle(AParams[1])^, TopazConvertFormatSettings) + AnsiString(AParams[0]);
end;

procedure SPlusWSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := FloatToStr(PSingle(AParams[0])^, TopazConvertFormatSettings) + WideString(AParams[1]);
end;

procedure WSTRPlusS_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := FloatToStr(PSingle(AParams[1])^, TopazConvertFormatSettings) + WideString(AParams[0]);
end;

procedure SPlusRSTR_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := FloatToStr(PSingle(AParams[0])^, TopazConvertFormatSettings) + RawByteString(AParams[1]);
end;

procedure RSTRPlusS_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := FloatToStr(PSingle(AParams[1])^, TopazConvertFormatSettings) + RawByteString(AParams[0]);
end;

procedure SPlusUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := FloatToStr(PSingle(AParams[0])^, TopazConvertFormatSettings) + UnicodeString(AParams[1]);
end;

procedure USTRPlusS_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := FloatToStr(PSingle(AParams[1])^, TopazConvertFormatSettings) + UnicodeString(AParams[0]);
end;

procedure DPlusD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ + PDouble(AParams[1])^;
end;

procedure DPlusC_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ + PCurrency(AParams[1])^;
end;

procedure CPlusD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PCurrency(AParams[0])^ + PDouble(AParams[1])^;
end;

procedure DPlusCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ + Ord(PChar(AParams[1])^);
end;

procedure CHRPlusD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[1])^ + Ord(PChar(AParams[0])^);
end;

procedure DPlusWCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ + Ord(PWideChar(AParams[1])^);
end;

procedure WCHRPlusD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[1])^ + Ord(PWideChar(AParams[0])^);
end;

procedure DPlusASTR_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := FloatToStr(PDouble(AParams[0])^, TopazConvertFormatSettings) + AnsiString(AParams[1]);
end;

procedure ASTRPlusD_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := FloatToStr(PDouble(AParams[1])^, TopazConvertFormatSettings) + AnsiString(AParams[0]);
end;

procedure DPlusWSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := FloatToStr(PDouble(AParams[0])^, TopazConvertFormatSettings) + WideString(AParams[1]);
end;

procedure WSTRPlusD_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := FloatToStr(PDouble(AParams[1])^, TopazConvertFormatSettings) + WideString(AParams[0]);
end;

procedure DPlusRSTR_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := FloatToStr(PDouble(AParams[0])^, TopazConvertFormatSettings) + RawByteString(AParams[1]);
end;

procedure RSTRPlusD_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := FloatToStr(PDouble(AParams[1])^, TopazConvertFormatSettings) + RawByteString(AParams[0]);
end;

procedure DPlusUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := FloatToStr(PDouble(AParams[0])^, TopazConvertFormatSettings) + UnicodeString(AParams[1]);
end;

procedure USTRPlusD_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := FloatToStr(PDouble(AParams[1])^, TopazConvertFormatSettings) + UnicodeString(AParams[0]);
end;

procedure CPlusC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ + PCurrency(AParams[1])^;
end;

procedure CPlusCHR_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ + Ord(PChar(AParams[1])^);
end;

procedure CHRPlusC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[1])^ + Ord(PChar(AParams[0])^);
end;

procedure CPlusWCHR_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ + Ord(PWideChar(AParams[1])^);
end;

procedure WCHRPlusC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[1])^ + Ord(PWideChar(AParams[0])^);
end;

procedure CPlusASTR_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := FloatToStr(PCurrency(AParams[0])^, TopazConvertFormatSettings) + AnsiString(AParams[1]);
end;

procedure ASTRPlusC_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := FloatToStr(PCurrency(AParams[1])^, TopazConvertFormatSettings) + AnsiString(AParams[0]);
end;

procedure CPlusWSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := FloatToStr(PCurrency(AParams[0])^, TopazConvertFormatSettings) + WideString(AParams[1]);
end;

procedure WSTRPlusC_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := FloatToStr(PCurrency(AParams[1])^, TopazConvertFormatSettings) + WideString(AParams[0]);
end;

procedure CPlusRSTR_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := FloatToStr(PCurrency(AParams[0])^, TopazConvertFormatSettings) + RawByteString(AParams[1]);
end;

procedure RSTRPlusC_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := FloatToStr(PCurrency(AParams[1])^, TopazConvertFormatSettings) + RawByteString(AParams[0]);
end;

procedure CPlusUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := FloatToStr(PCurrency(AParams[0])^, TopazConvertFormatSettings) + UnicodeString(AParams[1]);
end;

procedure USTRPlusC_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := FloatToStr(PCurrency(AParams[1])^, TopazConvertFormatSettings) + UnicodeString(AParams[0]);
end;

procedure CHRPlusCHR_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := PChar(AParams[0])^ + PChar(AParams[1])^;
end;

procedure CHRPlusWCHR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := PChar(AParams[0])^ + PWideChar(AParams[1])^;
end;

procedure WCHRPlusCHR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := PChar(AParams[1])^ + PWideChar(AParams[0])^;
end;

procedure CHRPlusASTR_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := PChar(AParams[0])^ + AnsiString(AParams[1]);
end;

procedure ASTRPlusCHR_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := PChar(AParams[1])^ + AnsiString(AParams[0]);
end;

procedure CHRPlusWSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := PChar(AParams[0])^ + WideString(AParams[1]);
end;

procedure WSTRPlusCHR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := PChar(AParams[1])^ + WideString(AParams[0]);
end;

procedure CHRPlusRSTR_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := PChar(AParams[0])^ + RawByteString(AParams[1]);
end;

procedure RSTRPlusCHR_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := PChar(AParams[1])^ + RawByteString(AParams[0]);
end;

procedure CHRPlusUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := PChar(AParams[0])^ + UnicodeString(AParams[1]);
end;

procedure USTRPlusCHR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := PChar(AParams[1])^ + UnicodeString(AParams[0]);
end;

procedure WCHRPlusWCHR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := PWideChar(AParams[0])^ + PWideChar(AParams[1])^;
end;

procedure WCHRPlusASTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := PWideChar(AParams[0])^ + AnsiString(AParams[1]);
end;

procedure ASTRPlusWCHR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := PWideChar(AParams[1])^ + AnsiString(AParams[0]);
end;

procedure WCHRPlusWSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := PWideChar(AParams[0])^ + WideString(AParams[1]);
end;

procedure WSTRPlusWCHR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := PWideChar(AParams[1])^ + WideString(AParams[0]);
end;

procedure WCHRPlusRSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := PWideChar(AParams[0])^ + RawByteString(AParams[1]);
end;

procedure RSTRPlusWCHR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := PWideChar(AParams[1])^ + RawByteString(AParams[0]);
end;

procedure WCHRPlusUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := PWideChar(AParams[0])^ + UnicodeString(AParams[1]);
end;

procedure USTRPlusWCHR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := PWideChar(AParams[1])^ + UnicodeString(AParams[0]);
end;

procedure ASTRPlusASTR_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := AnsiString(AParams[0]) + AnsiString(AParams[1]);
end;

procedure ASTRPlusWSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := AnsiString(AParams[0]) + WideString(AParams[1]);
end;

procedure WSTRPlusASTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := AnsiString(AParams[1]) + WideString(AParams[0]);
end;

procedure ASTRPlusRSTR_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := AnsiString(AParams[0]) + RawByteString(AParams[1]);
end;

procedure RSTRPlusASTR_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := AnsiString(AParams[1]) + RawByteString(AParams[0]);
end;

procedure ASTRPlusUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := AnsiString(AParams[0]) + UnicodeString(AParams[1]);
end;

procedure USTRPlusASTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := AnsiString(AParams[1]) + UnicodeString(AParams[0]);
end;

procedure WSTRPlusWSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := WideString(AParams[0]) + WideString(AParams[1]);
end;

procedure WSTRPlusRSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := WideString(AParams[0]) + RawByteString(AParams[1]);
end;

procedure RSTRPlusWSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := WideString(AParams[1]) + RawByteString(AParams[0]);
end;

procedure WSTRPlusUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := WideString(AParams[0]) + UnicodeString(AParams[1]);
end;

procedure USTRPlusWSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := WideString(AParams[1]) + UnicodeString(AParams[0]);
end;

procedure RSTRPlusRSTR_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := RawByteString(AParams[0]) + RawByteString(AParams[1]);
end;

procedure RSTRPlusUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := RawByteString(AParams[0]) + UnicodeString(AParams[1]);
end;

procedure USTRPlusRSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := RawByteString(AParams[1]) + UnicodeString(AParams[0]);
end;

procedure USTRPlusUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := UnicodeString(AParams[0]) + UnicodeString(AParams[1]);
end;

procedure TNMinusTN_TN(AParams: array of Pointer; var AResult: Pointer);
begin
  PByte(AResult)^ := PByte(AParams[0])^ - PByte(AParams[1])^;
end;

procedure TNMinusSN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PByte(AParams[0])^ - PWord(AParams[1])^;
end;

procedure SNMinusTN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[0])^ - PByte(AParams[1])^;
end;

procedure TNMinusNN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PByte(AParams[0])^ - PLongWord(AParams[1])^;
end;

procedure NNMinusTN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ - PByte(AParams[1])^;
end;

procedure TNMinusLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PByte(AParams[0])^ - PQWord(AParams[1])^;
end;

procedure LNMinusTN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ - PByte(AParams[1])^;
end;

procedure TNMinusTI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PByte(AParams[0])^ - PShortInt(AParams[1])^;
end;

procedure TIMinusTN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PShortInt(AParams[0])^ - PByte(AParams[1])^;
end;

procedure TNMinusSI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PByte(AParams[0])^ - PSmallInt(AParams[1])^;
end;

procedure SIMinusTN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PSmallInt(AParams[0])^ - PByte(AParams[1])^;
end;

procedure TNMinusNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PByte(AParams[0])^ - PLongint(AParams[1])^;
end;

procedure NIMinusTN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ - PByte(AParams[1])^;
end;

procedure TNMinusLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PByte(AParams[0])^ - PInt64(AParams[1])^;
end;

procedure LIMinusTN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ - PByte(AParams[1])^;
end;

procedure TNMinusS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PByte(AParams[0])^ - PSingle(AParams[1])^;
end;

procedure SMinusTN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ - PByte(AParams[1])^;
end;

procedure TNMinusD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PByte(AParams[0])^ - PDouble(AParams[1])^;
end;

procedure DMinusTN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ - PByte(AParams[1])^;
end;

procedure TNMinusC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PByte(AParams[0])^ - PCurrency(AParams[1])^;
end;

procedure CMinusTN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ - PByte(AParams[1])^;
end;

procedure TNMinusCHR_TN(AParams: array of Pointer; var AResult: Pointer);
begin
  PByte(AResult)^ := PByte(AParams[0])^ - Ord(PChar(AParams[1])^);
end;

procedure CHRMinusTN_TN(AParams: array of Pointer; var AResult: Pointer);
begin
  PByte(AResult)^ := PByte(AParams[1])^ - Ord(PChar(AParams[0])^);
end;

procedure TNMinusWCHR_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PByte(AParams[0])^ - Ord(PWideChar(AParams[1])^);
end;

procedure WCHRMinusTN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PByte(AParams[1])^ - Ord(PWideChar(AParams[0])^);
end;

procedure SNMinusSN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[0])^ - PWord(AParams[1])^;
end;

procedure SNMinusNN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PWord(AParams[0])^ - PLongWord(AParams[1])^;
end;

procedure NNMinusSN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ - PWord(AParams[1])^;
end;

procedure SNMinusLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PWord(AParams[0])^ - PQWord(AParams[1])^;
end;

procedure LNMinusSN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ - PWord(AParams[1])^;
end;

procedure SNMinusTI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PWord(AParams[0])^ - PShortInt(AParams[1])^;
end;

procedure TIMinusSN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PShortInt(AParams[0])^ - PWord(AParams[1])^;
end;

procedure SNMinusSI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PWord(AParams[0])^ - PSmallInt(AParams[1])^;
end;

procedure SIMinusSN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PSmallInt(AParams[0])^ - PWord(AParams[1])^;
end;

procedure SNMinusNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PWord(AParams[0])^ - PLongint(AParams[1])^;
end;

procedure NIMinusSN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ - PWord(AParams[1])^;
end;

procedure SNMinusLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PWord(AParams[0])^ - PInt64(AParams[1])^;
end;

procedure LIMinusSN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ - PWord(AParams[1])^;
end;

procedure SNMinusS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PWord(AParams[0])^ - PSingle(AParams[1])^;
end;

procedure SMinusSN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ - PWord(AParams[1])^;
end;

procedure SNMinusD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PWord(AParams[0])^ - PDouble(AParams[1])^;
end;

procedure DMinusSN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ - PWord(AParams[1])^;
end;

procedure SNMinusC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PWord(AParams[0])^ - PCurrency(AParams[1])^;
end;

procedure CMinusSN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ - PWord(AParams[1])^;
end;

procedure SNMinusCHR_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[0])^ - Ord(PChar(AParams[1])^);
end;

procedure CHRMinusSN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[1])^ - Ord(PChar(AParams[0])^);
end;

procedure SNMinusWCHR_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[0])^ - Ord(PWideChar(AParams[1])^);
end;

procedure WCHRMinusSN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[1])^ - Ord(PWideChar(AParams[0])^);
end;

procedure NNMinusNN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ - PLongWord(AParams[1])^;
end;

procedure NNMinusLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PLongWord(AParams[0])^ - PQWord(AParams[1])^;
end;

procedure LNMinusNN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ - PLongWord(AParams[1])^;
end;

procedure NNMinusTI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongWord(AParams[0])^ - PShortInt(AParams[1])^;
end;

procedure TIMinusNN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PShortInt(AParams[0])^ - PLongWord(AParams[1])^;
end;

procedure NNMinusSI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongWord(AParams[0])^ - PSmallInt(AParams[1])^;
end;

procedure SIMinusNN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PSmallInt(AParams[0])^ - PLongWord(AParams[1])^;
end;

procedure NNMinusNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongWord(AParams[0])^ - PLongint(AParams[1])^;
end;

procedure NIMinusNN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ - PLongWord(AParams[1])^;
end;

procedure NNMinusLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongWord(AParams[0])^ - PInt64(AParams[1])^;
end;

procedure LIMinusNN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ - PLongWord(AParams[1])^;
end;

procedure NNMinusS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PLongWord(AParams[0])^ - PSingle(AParams[1])^;
end;

procedure SMinusNN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ - PLongWord(AParams[1])^;
end;

procedure NNMinusD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongWord(AParams[0])^ - PDouble(AParams[1])^;
end;

procedure DMinusNN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ - PLongWord(AParams[1])^;
end;

procedure NNMinusC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PLongWord(AParams[0])^ - PCurrency(AParams[1])^;
end;

procedure CMinusNN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ - PLongWord(AParams[1])^;
end;

procedure NNMinusCHR_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ - Ord(PChar(AParams[1])^);
end;

procedure CHRMinusNN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[1])^ - Ord(PChar(AParams[0])^);
end;

procedure NNMinusWCHR_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ - Ord(PWideChar(AParams[1])^);
end;

procedure WCHRMinusNN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[1])^ - Ord(PWideChar(AParams[0])^);
end;

procedure LNMinusLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ - PQWord(AParams[1])^;
end;

procedure LNMinusTI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PQWord(AParams[0])^ - PShortInt(AParams[1])^;
end;

procedure TIMinusLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PShortInt(AParams[0])^ - PQWord(AParams[1])^;
end;

procedure LNMinusSI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PQWord(AParams[0])^ - PSmallInt(AParams[1])^;
end;

procedure SIMinusLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PSmallInt(AParams[0])^ - PQWord(AParams[1])^;
end;

procedure LNMinusNI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PQWord(AParams[0])^ - PLongint(AParams[1])^;
end;

procedure NIMinusLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongint(AParams[0])^ - PQWord(AParams[1])^;
end;

procedure LNMinusLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PQWord(AParams[0])^ - PInt64(AParams[1])^;
end;

procedure LIMinusLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ - PQWord(AParams[1])^;
end;

procedure LNMinusS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PQWord(AParams[0])^ - PSingle(AParams[1])^;
end;

procedure SMinusLN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ - PQWord(AParams[1])^;
end;

procedure LNMinusD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PQWord(AParams[0])^ - PDouble(AParams[1])^;
end;

procedure DMinusLN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ - PQWord(AParams[1])^;
end;

procedure LNMinusC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PQWord(AParams[0])^ - PCurrency(AParams[1])^;
end;

procedure CMinusLN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ - PQWord(AParams[1])^;
end;

procedure LNMinusCHR_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ - Ord(PChar(AParams[1])^);
end;

procedure CHRMinusLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[1])^ - Ord(PChar(AParams[0])^);
end;

procedure LNMinusWCHR_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ - Ord(PWideChar(AParams[1])^);
end;

procedure WCHRMinusLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[1])^ - Ord(PWideChar(AParams[0])^);
end;

procedure TIMinusTI_TI(AParams: array of Pointer; var AResult: Pointer);
begin
  PShortInt(AResult)^ := PShortInt(AParams[0])^ - PShortInt(AParams[1])^;
end;

procedure TIMinusSI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PShortInt(AParams[0])^ - PSmallInt(AParams[1])^;
end;

procedure SIMinusTI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PSmallInt(AParams[0])^ - PShortInt(AParams[1])^;
end;

procedure TIMinusNI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PShortInt(AParams[0])^ - PLongint(AParams[1])^;
end;

procedure NIMinusTI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongint(AParams[0])^ - PShortInt(AParams[1])^;
end;

procedure TIMinusLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PShortInt(AParams[0])^ - PInt64(AParams[1])^;
end;

procedure LIMinusTI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ - PShortInt(AParams[1])^;
end;

procedure TIMinusS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PShortInt(AParams[0])^ - PSingle(AParams[1])^;
end;

procedure SMinusTI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ - PShortInt(AParams[1])^;
end;

procedure TIMinusD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PShortInt(AParams[0])^ - PDouble(AParams[1])^;
end;

procedure DMinusTI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ - PShortInt(AParams[1])^;
end;

procedure TIMinusC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PShortInt(AParams[0])^ - PCurrency(AParams[1])^;
end;

procedure CMinusTI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ - PShortInt(AParams[1])^;
end;

procedure TIMinusCHR_TI(AParams: array of Pointer; var AResult: Pointer);
begin
  PShortInt(AResult)^ := PShortInt(AParams[0])^ - Ord(PChar(AParams[1])^);
end;

procedure CHRMinusTI_TI(AParams: array of Pointer; var AResult: Pointer);
begin
  PShortInt(AResult)^ := PShortInt(AParams[1])^ - Ord(PChar(AParams[0])^);
end;

procedure TIMinusWCHR_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PShortInt(AParams[0])^ - Ord(PWideChar(AParams[1])^);
end;

procedure WCHRMinusTI_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PShortInt(AParams[1])^ - Ord(PWideChar(AParams[0])^);
end;

procedure SIMinusSI_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[0])^ - PSmallInt(AParams[1])^;
end;

procedure SIMinusNI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PSmallInt(AParams[0])^ - PLongint(AParams[1])^;
end;

procedure NIMinusSI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongint(AParams[0])^ - PSmallInt(AParams[1])^;
end;

procedure SIMinusLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PSmallInt(AParams[0])^ - PInt64(AParams[1])^;
end;

procedure LIMinusSI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ - PSmallInt(AParams[1])^;
end;

procedure SIMinusS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSmallInt(AParams[0])^ - PSingle(AParams[1])^;
end;

procedure SMinusSI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ - PSmallInt(AParams[1])^;
end;

procedure SIMinusD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSmallInt(AParams[0])^ - PDouble(AParams[1])^;
end;

procedure DMinusSI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ - PSmallInt(AParams[1])^;
end;

procedure SIMinusC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PSmallInt(AParams[0])^ - PCurrency(AParams[1])^;
end;

procedure CMinusSI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ - PSmallInt(AParams[1])^;
end;

procedure SIMinusCHR_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[0])^ - Ord(PChar(AParams[1])^);
end;

procedure CHRMinusSI_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[1])^ - Ord(PChar(AParams[0])^);
end;

procedure SIMinusWCHR_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[0])^ - Ord(PWideChar(AParams[1])^);
end;

procedure WCHRMinusSI_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[1])^ - Ord(PWideChar(AParams[0])^);
end;

procedure NIMinusNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ - PLongint(AParams[1])^;
end;

procedure NIMinusLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongint(AParams[0])^ - PInt64(AParams[1])^;
end;

procedure LIMinusNI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ - PLongint(AParams[1])^;
end;

procedure NIMinusS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PLongint(AParams[0])^ - PSingle(AParams[1])^;
end;

procedure SMinusNI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ - PLongint(AParams[1])^;
end;

procedure NIMinusD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongint(AParams[0])^ - PDouble(AParams[1])^;
end;

procedure DMinusNI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ - PLongint(AParams[1])^;
end;

procedure NIMinusC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PLongint(AParams[0])^ - PCurrency(AParams[1])^;
end;

procedure CMinusNI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ - PLongint(AParams[1])^;
end;

procedure NIMinusCHR_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ - Ord(PChar(AParams[1])^);
end;

procedure CHRMinusNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[1])^ - Ord(PChar(AParams[0])^);
end;

procedure NIMinusWCHR_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ - Ord(PWideChar(AParams[1])^);
end;

procedure WCHRMinusNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[1])^ - Ord(PWideChar(AParams[0])^);
end;

procedure LIMinusLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ - PInt64(AParams[1])^;
end;

procedure LIMinusS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PInt64(AParams[0])^ - PSingle(AParams[1])^;
end;

procedure SMinusLI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ - PInt64(AParams[1])^;
end;

procedure LIMinusD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PInt64(AParams[0])^ - PDouble(AParams[1])^;
end;

procedure DMinusLI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ - PInt64(AParams[1])^;
end;

procedure LIMinusC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PInt64(AParams[0])^ - PCurrency(AParams[1])^;
end;

procedure CMinusLI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ - PInt64(AParams[1])^;
end;

procedure LIMinusCHR_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ - Ord(PChar(AParams[1])^);
end;

procedure CHRMinusLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[1])^ - Ord(PChar(AParams[0])^);
end;

procedure LIMinusWCHR_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ - Ord(PWideChar(AParams[1])^);
end;

procedure WCHRMinusLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[1])^ - Ord(PWideChar(AParams[0])^);
end;

procedure SMinusS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ - PSingle(AParams[1])^;
end;

procedure SMinusD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSingle(AParams[0])^ - PDouble(AParams[1])^;
end;

procedure DMinusS_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ - PSingle(AParams[1])^;
end;

procedure SMinusC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PSingle(AParams[0])^ - PCurrency(AParams[1])^;
end;

procedure CMinusS_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ - PSingle(AParams[1])^;
end;

procedure SMinusCHR_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ - Ord(PChar(AParams[1])^);
end;

procedure CHRMinusS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[1])^ - Ord(PChar(AParams[0])^);
end;

procedure SMinusWCHR_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ - Ord(PWideChar(AParams[1])^);
end;

procedure WCHRMinusS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[1])^ - Ord(PWideChar(AParams[0])^);
end;

procedure DMinusD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ - PDouble(AParams[1])^;
end;

procedure DMinusC_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ - PCurrency(AParams[1])^;
end;

procedure CMinusD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PCurrency(AParams[0])^ - PDouble(AParams[1])^;
end;

procedure DMinusCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ - Ord(PChar(AParams[1])^);
end;

procedure CHRMinusD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[1])^ - Ord(PChar(AParams[0])^);
end;

procedure DMinusWCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ - Ord(PWideChar(AParams[1])^);
end;

procedure WCHRMinusD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[1])^ - Ord(PWideChar(AParams[0])^);
end;

procedure CMinusC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ - PCurrency(AParams[1])^;
end;

procedure CMinusCHR_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ - Ord(PChar(AParams[1])^);
end;

procedure CHRMinusC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[1])^ - Ord(PChar(AParams[0])^);
end;

procedure CMinusWCHR_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ - Ord(PWideChar(AParams[1])^);
end;

procedure WCHRMinusC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[1])^ - Ord(PWideChar(AParams[0])^);
end;

{ TTopazInbuiltOperators }

procedure TTopazInbuiltOperators.Add(AProc: TTopazInbuiltOperatorProc;
  AOperator: TTopazSourceTokenKind; ALeft, ARight, AResult: TTopazObjectKind);
begin
  Procs[AOperator, ALeft, ARight] := AProc;
  Results[AOperator, ALeft, ARight] := AResult;
end;

procedure TTopazInbuiltOperators.InitDefaults;
begin
  { Unary }
  // +x
  Add(@TNPlusTN_, stkPlus, okByte, okNone, okByte);
  Add(@SNPlusSN_, stkPlus, okWord, okNone, okWord);
  Add(@NNPlusNN_, stkPlus, okLongWord, okNone, okLongWord);
  Add(@LNPlusLN_, stkPlus, okQWord, okNone, okQWord);
  Add(@TIPlusTI_, stkPlus, okShortInt, okNone, okShortInt);
  Add(@SIPlusSI_, stkPlus, okSmallInt, okNone, okSmallInt);
  Add(@NIPlusNI_, stkPlus, okLongInt, okNone, okLongInt);
  Add(@LIPlusLI_, stkPlus, okInt64, okNone, okInt64);
  Add(@SPlusS_, stkPlus, okSingle, okNone, okSingle);
  Add(@DPlusD_, stkPlus, okDouble, okNone, okDouble);
  Add(@CPlusC_, stkPlus, okCurrency, okNone, okCurrency);
  // -x
  Add(@TNMinusTI_, stkMinus, okByte, okNone, okShortInt);
  Add(@SNMinusSI_, stkMinus, okWord, okNone, okSmallInt);
  Add(@NNMinusNI_, stkMinus, okLongWord, okNone, okLongInt);
  Add(@LNMinusLI_, stkMinus, okQWord, okNone, okInt64);
  Add(@TIMinusTI_, stkMinus, okShortInt, okNone, okShortInt);
  Add(@SIMinusSI_, stkMinus, okSmallInt, okNone, okSmallInt);
  Add(@NIMinusNI_, stkMinus, okLongInt, okNone, okLongInt);
  Add(@LIMinusLI_, stkMinus, okInt64, okNone, okInt64);
  Add(@SMinusS_, stkMinus, okSingle, okNone, okSingle);
  Add(@DMinusD_, stkMinus, okDouble, okNone, okDouble);
  Add(@CMinusC_, stkMinus, okCurrency, okNone, okCurrency);
  // not x
  Add(@TNNotTN_, stkNot, okByte, okNone, okByte);
  Add(@SNNotSN_, stkNot, okWord, okNone, okWord);
  Add(@NNNotNN_, stkNot, okLongWord, okNone, okLongWord);
  Add(@LNNotLN_, stkNot, okQWord, okNone, okQWord);
  Add(@TINotTI_, stkNot, okShortInt, okNone, okShortInt);
  Add(@SINotSI_, stkNot, okSmallInt, okNone, okSmallInt);
  Add(@NINotNI_, stkNot, okLongInt, okNone, okLongInt);
  Add(@LINotLI_, stkNot, okInt64, okNone, okInt64);
  Add(@SNotS_, stkNot, okSingle, okNone, okSingle);
  Add(@DNotD_, stkNot, okDouble, okNone, okDouble);
  Add(@CNotC_, stkNot, okCurrency, okNone, okCurrency);
  Add(@BNotB_, stkNot, okBoolean, okNone, okBoolean);
  Add(@CHRNotCHR_, stkNot, okChar, okNone, okChar);
  Add(@WCHRNotWCHR_, stkNot, okWideChar, okNone, okWideChar);
  Add(@STRNotB_, stkNot, okAnsiString, okNone, okBoolean);
  Add(@STRNotB_, stkNot, okWideString, okNone, okBoolean);
  Add(@STRNotB_, stkNot, okRawByteString, okNone, okBoolean);
  Add(@STRNotB_, stkNot, okUnicodeString, okNone, okBoolean);
  Add(@STRNotB_, stkNot, okPChar, okNone, okBoolean);
  Add(@STRNotB_, stkNot, okPWideChar, okNone, okBoolean);
  Add(@ARRNotB_, stkNot, okArray, okNone, okBoolean);

  { Binary }
  // x + y
  Add(@TNPlusTN_TN, stkPlus, okByte, okByte, okByte);
  Add(@TNPlusSN_SN, stkPlus, okByte, okWord, okWord);
  Add(@SNPlusTN_SN, stkPlus, okWord, okByte, okWord);
  Add(@TNPlusNN_NN, stkPlus, okByte, okLongWord, okLongWord);
  Add(@NNPlusTN_NN, stkPlus, okLongWord, okByte, okLongWord);
  Add(@TNPlusLN_LN, stkPlus, okByte, okQWord, okQWord);
  Add(@LNPlusTN_LN, stkPlus, okQWord, okByte, okQWord);
  Add(@TNPlusTI_NI, stkPlus, okByte, okShortInt, okLongInt);
  Add(@TIPlusTN_NI, stkPlus, okShortInt, okByte, okLongInt);
  Add(@TNPlusSI_NI, stkPlus, okByte, okSmallInt, okLongInt);
  Add(@SIPlusTN_NI, stkPlus, okSmallInt, okByte, okLongInt);
  Add(@TNPlusNI_NI, stkPlus, okByte, okLongInt, okLongInt);
  Add(@NIPlusTN_NI, stkPlus, okLongInt, okByte, okLongInt);
  Add(@TNPlusLI_LI, stkPlus, okByte, okInt64, okInt64);
  Add(@LIPlusTN_LI, stkPlus, okInt64, okByte, okInt64);
  Add(@TNPlusS_S, stkPlus, okByte, okSingle, okSingle);
  Add(@SPlusTN_S, stkPlus, okSingle, okByte, okSingle);
  Add(@TNPlusD_D, stkPlus, okByte, okDouble, okDouble);
  Add(@DPlusTN_D, stkPlus, okDouble, okByte, okDouble);
  Add(@TNPlusC_C, stkPlus, okByte, okCurrency, okCurrency);
  Add(@CPlusTN_C, stkPlus, okCurrency, okByte, okCurrency);
  Add(@TNPlusCHR_TN, stkPlus, okByte, okChar, okByte);
  Add(@CHRPlusTN_TN, stkPlus, okChar, okByte, okByte);
  Add(@TNPlusWCHR_SN, stkPlus, okByte, okWideChar, okWord);
  Add(@WCHRPlusTN_SN, stkPlus, okWideChar, okByte, okWord);
  Add(@TNPlusASTR_ASTR, stkPlus, okByte, okAnsiString, okAnsiString);
  Add(@ASTRPlusTN_ASTR, stkPlus, okAnsiString, okByte, okAnsiString);
  Add(@TNPlusWSTR_WSTR, stkPlus, okByte, okWideString, okWideString);
  Add(@WSTRPlusTN_WSTR, stkPlus, okWideString, okByte, okWideString);
  Add(@TNPlusRSTR_RSTR, stkPlus, okByte, okRawByteString, okRawByteString);
  Add(@RSTRPlusTN_RSTR, stkPlus, okRawByteString, okByte, okRawByteString);
  Add(@TNPlusUSTR_USTR, stkPlus, okByte, okUnicodeString, okUnicodeString);
  Add(@USTRPlusTN_USTR, stkPlus, okUnicodeString, okByte, okUnicodeString);
  Add(@SNPlusSN_SN, stkPlus, okWord, okWord, okWord);
  Add(@SNPlusNN_NN, stkPlus, okWord, okLongWord, okLongWord);
  Add(@NNPlusSN_NN, stkPlus, okLongWord, okWord, okLongWord);
  Add(@SNPlusLN_LN, stkPlus, okWord, okQWord, okQWord);
  Add(@LNPlusSN_LN, stkPlus, okQWord, okWord, okQWord);
  Add(@SNPlusTI_NI, stkPlus, okWord, okShortInt, okLongInt);
  Add(@TIPlusSN_NI, stkPlus, okShortInt, okWord, okLongInt);
  Add(@SNPlusSI_NI, stkPlus, okWord, okSmallInt, okLongInt);
  Add(@SIPlusSN_NI, stkPlus, okSmallInt, okWord, okLongInt);
  Add(@SNPlusNI_NI, stkPlus, okWord, okLongInt, okLongInt);
  Add(@NIPlusSN_NI, stkPlus, okLongInt, okWord, okLongInt);
  Add(@SNPlusLI_LI, stkPlus, okWord, okInt64, okInt64);
  Add(@LIPlusSN_LI, stkPlus, okInt64, okWord, okInt64);
  Add(@SNPlusS_S, stkPlus, okWord, okSingle, okSingle);
  Add(@SPlusSN_S, stkPlus, okSingle, okWord, okSingle);
  Add(@SNPlusD_D, stkPlus, okWord, okDouble, okDouble);
  Add(@DPlusSN_D, stkPlus, okDouble, okWord, okDouble);
  Add(@SNPlusC_C, stkPlus, okWord, okCurrency, okCurrency);
  Add(@CPlusSN_C, stkPlus, okCurrency, okWord, okCurrency);
  Add(@SNPlusCHR_SN, stkPlus, okWord, okChar, okWord);
  Add(@CHRPlusSN_SN, stkPlus, okChar, okWord, okWord);
  Add(@SNPlusWCHR_SN, stkPlus, okWord, okWideChar, okWord);
  Add(@WCHRPlusSN_SN, stkPlus, okWideChar, okWord, okWord);
  Add(@SNPlusASTR_ASTR, stkPlus, okWord, okAnsiString, okAnsiString);
  Add(@ASTRPlusSN_ASTR, stkPlus, okAnsiString, okWord, okAnsiString);
  Add(@SNPlusWSTR_WSTR, stkPlus, okWord, okWideString, okWideString);
  Add(@WSTRPlusSN_WSTR, stkPlus, okWideString, okWord, okWideString);
  Add(@SNPlusRSTR_RSTR, stkPlus, okWord, okRawByteString, okRawByteString);
  Add(@RSTRPlusSN_RSTR, stkPlus, okRawByteString, okWord, okRawByteString);
  Add(@SNPlusUSTR_USTR, stkPlus, okWord, okUnicodeString, okUnicodeString);
  Add(@USTRPlusSN_USTR, stkPlus, okUnicodeString, okWord, okUnicodeString);
  Add(@NNPlusNN_NN, stkPlus, okLongWord, okLongWord, okLongWord);
  Add(@NNPlusLN_LN, stkPlus, okLongWord, okQWord, okQWord);
  Add(@LNPlusNN_LN, stkPlus, okQWord, okLongWord, okQWord);
  Add(@NNPlusTI_NI, stkPlus, okLongWord, okShortInt, okLongInt);
  Add(@TIPlusNN_NI, stkPlus, okShortInt, okLongWord, okLongInt);
  Add(@NNPlusSI_NI, stkPlus, okLongWord, okSmallInt, okLongInt);
  Add(@SIPlusNN_NI, stkPlus, okSmallInt, okLongWord, okLongInt);
  Add(@NNPlusNI_NI, stkPlus, okLongWord, okLongInt, okLongInt);
  Add(@NIPlusNN_NI, stkPlus, okLongInt, okLongWord, okLongInt);
  Add(@NNPlusLI_LI, stkPlus, okLongWord, okInt64, okInt64);
  Add(@LIPlusNN_LI, stkPlus, okInt64, okLongWord, okInt64);
  Add(@NNPlusS_S, stkPlus, okLongWord, okSingle, okSingle);
  Add(@SPlusNN_S, stkPlus, okSingle, okLongWord, okSingle);
  Add(@NNPlusD_D, stkPlus, okLongWord, okDouble, okDouble);
  Add(@DPlusNN_D, stkPlus, okDouble, okLongWord, okDouble);
  Add(@NNPlusC_C, stkPlus, okLongWord, okCurrency, okCurrency);
  Add(@CPlusNN_C, stkPlus, okCurrency, okLongWord, okCurrency);
  Add(@NNPlusCHR_NN, stkPlus, okLongWord, okChar, okLongWord);
  Add(@CHRPlusNN_NN, stkPlus, okChar, okLongWord, okLongWord);
  Add(@NNPlusWCHR_NN, stkPlus, okLongWord, okWideChar, okLongWord);
  Add(@WCHRPlusNN_NN, stkPlus, okWideChar, okLongWord, okLongWord);
  Add(@NNPlusASTR_ASTR, stkPlus, okLongWord, okAnsiString, okAnsiString);
  Add(@ASTRPlusNN_ASTR, stkPlus, okAnsiString, okLongWord, okAnsiString);
  Add(@NNPlusWSTR_WSTR, stkPlus, okLongWord, okWideString, okWideString);
  Add(@WSTRPlusNN_WSTR, stkPlus, okWideString, okLongWord, okWideString);
  Add(@NNPlusRSTR_RSTR, stkPlus, okLongWord, okRawByteString, okRawByteString);
  Add(@RSTRPlusNN_RSTR, stkPlus, okRawByteString, okLongWord, okRawByteString);
  Add(@NNPlusUSTR_USTR, stkPlus, okLongWord, okUnicodeString, okUnicodeString);
  Add(@USTRPlusNN_USTR, stkPlus, okUnicodeString, okLongWord, okUnicodeString);
  Add(@LNPlusLN_LN, stkPlus, okQWord, okQWord, okQWord);
  Add(@LNPlusTI_LI, stkPlus, okQWord, okShortInt, okInt64);
  Add(@TIPlusLN_LI, stkPlus, okShortInt, okQWord, okInt64);
  Add(@LNPlusSI_LI, stkPlus, okQWord, okSmallInt, okInt64);
  Add(@SIPlusLN_LI, stkPlus, okSmallInt, okQWord, okInt64);
  Add(@LNPlusNI_LI, stkPlus, okQWord, okLongInt, okInt64);
  Add(@NIPlusLN_LI, stkPlus, okLongInt, okQWord, okInt64);
  Add(@LNPlusLI_LI, stkPlus, okQWord, okInt64, okInt64);
  Add(@LIPlusLN_LI, stkPlus, okInt64, okQWord, okInt64);
  Add(@LNPlusS_S, stkPlus, okQWord, okSingle, okSingle);
  Add(@SPlusLN_S, stkPlus, okSingle, okQWord, okSingle);
  Add(@LNPlusD_D, stkPlus, okQWord, okDouble, okDouble);
  Add(@DPlusLN_D, stkPlus, okDouble, okQWord, okDouble);
  Add(@LNPlusC_C, stkPlus, okQWord, okCurrency, okCurrency);
  Add(@CPlusLN_C, stkPlus, okCurrency, okQWord, okCurrency);
  Add(@LNPlusCHR_LN, stkPlus, okQWord, okChar, okQWord);
  Add(@CHRPlusLN_LN, stkPlus, okChar, okQWord, okQWord);
  Add(@LNPlusWCHR_LN, stkPlus, okQWord, okWideChar, okQWord);
  Add(@WCHRPlusLN_LN, stkPlus, okWideChar, okQWord, okQWord);
  Add(@LNPlusASTR_ASTR, stkPlus, okQWord, okAnsiString, okAnsiString);
  Add(@ASTRPlusLN_ASTR, stkPlus, okAnsiString, okQWord, okAnsiString);
  Add(@LNPlusWSTR_WSTR, stkPlus, okQWord, okWideString, okWideString);
  Add(@WSTRPlusLN_WSTR, stkPlus, okWideString, okQWord, okWideString);
  Add(@LNPlusRSTR_RSTR, stkPlus, okQWord, okRawByteString, okRawByteString);
  Add(@RSTRPlusLN_RSTR, stkPlus, okRawByteString, okQWord, okRawByteString);
  Add(@LNPlusUSTR_USTR, stkPlus, okQWord, okUnicodeString, okUnicodeString);
  Add(@USTRPlusLN_USTR, stkPlus, okUnicodeString, okQWord, okUnicodeString);
  Add(@TIPlusTI_TI, stkPlus, okShortInt, okShortInt, okShortInt);
  Add(@TIPlusSI_LI, stkPlus, okShortInt, okSmallInt, okInt64);
  Add(@SIPlusTI_LI, stkPlus, okSmallInt, okShortInt, okInt64);
  Add(@TIPlusNI_LI, stkPlus, okShortInt, okLongInt, okInt64);
  Add(@NIPlusTI_LI, stkPlus, okLongInt, okShortInt, okInt64);
  Add(@TIPlusLI_LI, stkPlus, okShortInt, okInt64, okInt64);
  Add(@LIPlusTI_LI, stkPlus, okInt64, okShortInt, okInt64);
  Add(@TIPlusS_S, stkPlus, okShortInt, okSingle, okSingle);
  Add(@SPlusTI_S, stkPlus, okSingle, okShortInt, okSingle);
  Add(@TIPlusD_D, stkPlus, okShortInt, okDouble, okDouble);
  Add(@DPlusTI_D, stkPlus, okDouble, okShortInt, okDouble);
  Add(@TIPlusC_C, stkPlus, okShortInt, okCurrency, okCurrency);
  Add(@CPlusTI_C, stkPlus, okCurrency, okShortInt, okCurrency);
  Add(@TIPlusCHR_TI, stkPlus, okShortInt, okChar, okShortInt);
  Add(@CHRPlusTI_TI, stkPlus, okChar, okShortInt, okShortInt);
  Add(@TIPlusWCHR_SI, stkPlus, okShortInt, okWideChar, okSmallInt);
  Add(@WCHRPlusTI_SI, stkPlus, okWideChar, okShortInt, okSmallInt);
  Add(@TIPlusASTR_ASTR, stkPlus, okShortInt, okAnsiString, okAnsiString);
  Add(@ASTRPlusTI_ASTR, stkPlus, okAnsiString, okShortInt, okAnsiString);
  Add(@TIPlusWSTR_WSTR, stkPlus, okShortInt, okWideString, okWideString);
  Add(@WSTRPlusTI_WSTR, stkPlus, okWideString, okShortInt, okWideString);
  Add(@TIPlusRSTR_RSTR, stkPlus, okShortInt, okRawByteString, okRawByteString);
  Add(@RSTRPlusTI_RSTR, stkPlus, okRawByteString, okShortInt, okRawByteString);
  Add(@TIPlusUSTR_USTR, stkPlus, okShortInt, okUnicodeString, okUnicodeString);
  Add(@USTRPlusTI_USTR, stkPlus, okUnicodeString, okShortInt, okUnicodeString);
  Add(@SIPlusSI_SI, stkPlus, okSmallInt, okSmallInt, okSmallInt);
  Add(@SIPlusNI_LI, stkPlus, okSmallInt, okLongInt, okInt64);
  Add(@NIPlusSI_LI, stkPlus, okLongInt, okSmallInt, okInt64);
  Add(@SIPlusLI_LI, stkPlus, okSmallInt, okInt64, okInt64);
  Add(@LIPlusSI_LI, stkPlus, okInt64, okSmallInt, okInt64);
  Add(@SIPlusS_S, stkPlus, okSmallInt, okSingle, okSingle);
  Add(@SPlusSI_S, stkPlus, okSingle, okSmallInt, okSingle);
  Add(@SIPlusD_D, stkPlus, okSmallInt, okDouble, okDouble);
  Add(@DPlusSI_D, stkPlus, okDouble, okSmallInt, okDouble);
  Add(@SIPlusC_C, stkPlus, okSmallInt, okCurrency, okCurrency);
  Add(@CPlusSI_C, stkPlus, okCurrency, okSmallInt, okCurrency);
  Add(@SIPlusCHR_SI, stkPlus, okSmallInt, okChar, okSmallInt);
  Add(@CHRPlusSI_SI, stkPlus, okChar, okSmallInt, okSmallInt);
  Add(@SIPlusWCHR_SI, stkPlus, okSmallInt, okWideChar, okSmallInt);
  Add(@WCHRPlusSI_SI, stkPlus, okWideChar, okSmallInt, okSmallInt);
  Add(@SIPlusASTR_ASTR, stkPlus, okSmallInt, okAnsiString, okAnsiString);
  Add(@ASTRPlusSI_ASTR, stkPlus, okAnsiString, okSmallInt, okAnsiString);
  Add(@SIPlusWSTR_WSTR, stkPlus, okSmallInt, okWideString, okWideString);
  Add(@WSTRPlusSI_WSTR, stkPlus, okWideString, okSmallInt, okWideString);
  Add(@SIPlusRSTR_RSTR, stkPlus, okSmallInt, okRawByteString, okRawByteString);
  Add(@RSTRPlusSI_RSTR, stkPlus, okRawByteString, okSmallInt, okRawByteString);
  Add(@SIPlusUSTR_USTR, stkPlus, okSmallInt, okUnicodeString, okUnicodeString);
  Add(@USTRPlusSI_USTR, stkPlus, okUnicodeString, okSmallInt, okUnicodeString);
  Add(@NIPlusNI_NI, stkPlus, okLongInt, okLongInt, okLongInt);
  Add(@NIPlusLI_LI, stkPlus, okLongInt, okInt64, okInt64);
  Add(@LIPlusNI_LI, stkPlus, okInt64, okLongInt, okInt64);
  Add(@NIPlusS_S, stkPlus, okLongInt, okSingle, okSingle);
  Add(@SPlusNI_S, stkPlus, okSingle, okLongInt, okSingle);
  Add(@NIPlusD_D, stkPlus, okLongInt, okDouble, okDouble);
  Add(@DPlusNI_D, stkPlus, okDouble, okLongInt, okDouble);
  Add(@NIPlusC_C, stkPlus, okLongInt, okCurrency, okCurrency);
  Add(@CPlusNI_C, stkPlus, okCurrency, okLongInt, okCurrency);
  Add(@NIPlusCHR_NI, stkPlus, okLongInt, okChar, okLongInt);
  Add(@CHRPlusNI_NI, stkPlus, okChar, okLongInt, okLongInt);
  Add(@NIPlusWCHR_NI, stkPlus, okLongInt, okWideChar, okLongInt);
  Add(@WCHRPlusNI_NI, stkPlus, okWideChar, okLongInt, okLongInt);
  Add(@NIPlusASTR_ASTR, stkPlus, okLongInt, okAnsiString, okAnsiString);
  Add(@ASTRPlusNI_ASTR, stkPlus, okAnsiString, okLongInt, okAnsiString);
  Add(@NIPlusWSTR_WSTR, stkPlus, okLongInt, okWideString, okWideString);
  Add(@WSTRPlusNI_WSTR, stkPlus, okWideString, okLongInt, okWideString);
  Add(@NIPlusRSTR_RSTR, stkPlus, okLongInt, okRawByteString, okRawByteString);
  Add(@RSTRPlusNI_RSTR, stkPlus, okRawByteString, okLongInt, okRawByteString);
  Add(@NIPlusUSTR_USTR, stkPlus, okLongInt, okUnicodeString, okUnicodeString);
  Add(@USTRPlusNI_USTR, stkPlus, okUnicodeString, okLongInt, okUnicodeString);
  Add(@LIPlusLI_LI, stkPlus, okInt64, okInt64, okInt64);
  Add(@LIPlusS_S, stkPlus, okInt64, okSingle, okSingle);
  Add(@SPlusLI_S, stkPlus, okSingle, okInt64, okSingle);
  Add(@LIPlusD_D, stkPlus, okInt64, okDouble, okDouble);
  Add(@DPlusLI_D, stkPlus, okDouble, okInt64, okDouble);
  Add(@LIPlusC_C, stkPlus, okInt64, okCurrency, okCurrency);
  Add(@CPlusLI_C, stkPlus, okCurrency, okInt64, okCurrency);
  Add(@LIPlusCHR_LI, stkPlus, okInt64, okChar, okInt64);
  Add(@CHRPlusLI_LI, stkPlus, okChar, okInt64, okInt64);
  Add(@LIPlusWCHR_LI, stkPlus, okInt64, okWideChar, okInt64);
  Add(@WCHRPlusLI_LI, stkPlus, okWideChar, okInt64, okInt64);
  Add(@LIPlusASTR_ASTR, stkPlus, okInt64, okAnsiString, okAnsiString);
  Add(@ASTRPlusLI_ASTR, stkPlus, okAnsiString, okInt64, okAnsiString);
  Add(@LIPlusWSTR_WSTR, stkPlus, okInt64, okWideString, okWideString);
  Add(@WSTRPlusLI_WSTR, stkPlus, okWideString, okInt64, okWideString);
  Add(@LIPlusRSTR_RSTR, stkPlus, okInt64, okRawByteString, okRawByteString);
  Add(@RSTRPlusLI_RSTR, stkPlus, okRawByteString, okInt64, okRawByteString);
  Add(@LIPlusUSTR_USTR, stkPlus, okInt64, okUnicodeString, okUnicodeString);
  Add(@USTRPlusLI_USTR, stkPlus, okUnicodeString, okInt64, okUnicodeString);
  Add(@SPlusS_S, stkPlus, okSingle, okSingle, okSingle);
  Add(@SPlusD_D, stkPlus, okSingle, okDouble, okDouble);
  Add(@DPlusS_D, stkPlus, okDouble, okSingle, okDouble);
  Add(@SPlusC_C, stkPlus, okSingle, okCurrency, okCurrency);
  Add(@CPlusS_C, stkPlus, okCurrency, okSingle, okCurrency);
  Add(@SPlusCHR_S, stkPlus, okSingle, okChar, okSingle);
  Add(@CHRPlusS_S, stkPlus, okChar, okSingle, okSingle);
  Add(@SPlusWCHR_S, stkPlus, okSingle, okWideChar, okSingle);
  Add(@WCHRPlusS_S, stkPlus, okWideChar, okSingle, okSingle);
  Add(@SPlusASTR_ASTR, stkPlus, okSingle, okAnsiString, okAnsiString);
  Add(@ASTRPlusS_ASTR, stkPlus, okAnsiString, okSingle, okAnsiString);
  Add(@SPlusWSTR_WSTR, stkPlus, okSingle, okWideString, okWideString);
  Add(@WSTRPlusS_WSTR, stkPlus, okWideString, okSingle, okWideString);
  Add(@SPlusRSTR_RSTR, stkPlus, okSingle, okRawByteString, okRawByteString);
  Add(@RSTRPlusS_RSTR, stkPlus, okRawByteString, okSingle, okRawByteString);
  Add(@SPlusUSTR_USTR, stkPlus, okSingle, okUnicodeString, okUnicodeString);
  Add(@USTRPlusS_USTR, stkPlus, okUnicodeString, okSingle, okUnicodeString);
  Add(@DPlusD_D, stkPlus, okDouble, okDouble, okDouble);
  Add(@DPlusC_D, stkPlus, okDouble, okCurrency, okDouble);
  Add(@CPlusD_D, stkPlus, okCurrency, okDouble, okDouble);
  Add(@DPlusCHR_D, stkPlus, okDouble, okChar, okDouble);
  Add(@CHRPlusD_D, stkPlus, okChar, okDouble, okDouble);
  Add(@DPlusWCHR_D, stkPlus, okDouble, okWideChar, okDouble);
  Add(@WCHRPlusD_D, stkPlus, okWideChar, okDouble, okDouble);
  Add(@DPlusASTR_ASTR, stkPlus, okDouble, okAnsiString, okAnsiString);
  Add(@ASTRPlusD_ASTR, stkPlus, okAnsiString, okDouble, okAnsiString);
  Add(@DPlusWSTR_WSTR, stkPlus, okDouble, okWideString, okWideString);
  Add(@WSTRPlusD_WSTR, stkPlus, okWideString, okDouble, okWideString);
  Add(@DPlusRSTR_RSTR, stkPlus, okDouble, okRawByteString, okRawByteString);
  Add(@RSTRPlusD_RSTR, stkPlus, okRawByteString, okDouble, okRawByteString);
  Add(@DPlusUSTR_USTR, stkPlus, okDouble, okUnicodeString, okUnicodeString);
  Add(@USTRPlusD_USTR, stkPlus, okUnicodeString, okDouble, okUnicodeString);
  Add(@CPlusC_C, stkPlus, okCurrency, okCurrency, okCurrency);
  Add(@CPlusCHR_C, stkPlus, okCurrency, okChar, okCurrency);
  Add(@CHRPlusC_C, stkPlus, okChar, okCurrency, okCurrency);
  Add(@CPlusWCHR_C, stkPlus, okCurrency, okWideChar, okCurrency);
  Add(@WCHRPlusC_C, stkPlus, okWideChar, okCurrency, okCurrency);
  Add(@CPlusASTR_ASTR, stkPlus, okCurrency, okAnsiString, okAnsiString);
  Add(@ASTRPlusC_ASTR, stkPlus, okAnsiString, okCurrency, okAnsiString);
  Add(@CPlusWSTR_WSTR, stkPlus, okCurrency, okWideString, okWideString);
  Add(@WSTRPlusC_WSTR, stkPlus, okWideString, okCurrency, okWideString);
  Add(@CPlusRSTR_RSTR, stkPlus, okCurrency, okRawByteString, okRawByteString);
  Add(@RSTRPlusC_RSTR, stkPlus, okRawByteString, okCurrency, okRawByteString);
  Add(@CPlusUSTR_USTR, stkPlus, okCurrency, okUnicodeString, okUnicodeString);
  Add(@USTRPlusC_USTR, stkPlus, okUnicodeString, okCurrency, okUnicodeString);
  Add(@CHRPlusCHR_ASTR, stkPlus, okChar, okChar, okAnsiString);
  Add(@CHRPlusWCHR_WSTR, stkPlus, okChar, okWideChar, okWideString);
  Add(@WCHRPlusCHR_WSTR, stkPlus, okWideChar, okChar, okWideString);
  Add(@CHRPlusASTR_ASTR, stkPlus, okChar, okAnsiString, okAnsiString);
  Add(@ASTRPlusCHR_ASTR, stkPlus, okAnsiString, okChar, okAnsiString);
  Add(@CHRPlusWSTR_WSTR, stkPlus, okChar, okWideString, okWideString);
  Add(@WSTRPlusCHR_WSTR, stkPlus, okWideString, okChar, okWideString);
  Add(@CHRPlusRSTR_RSTR, stkPlus, okChar, okRawByteString, okRawByteString);
  Add(@RSTRPlusCHR_RSTR, stkPlus, okRawByteString, okChar, okRawByteString);
  Add(@CHRPlusUSTR_USTR, stkPlus, okChar, okUnicodeString, okUnicodeString);
  Add(@USTRPlusCHR_USTR, stkPlus, okUnicodeString, okChar, okUnicodeString);
  Add(@WCHRPlusWCHR_WSTR, stkPlus, okWideChar, okWideChar, okWideString);
  Add(@WCHRPlusASTR_WSTR, stkPlus, okWideChar, okAnsiString, okWideString);
  Add(@ASTRPlusWCHR_WSTR, stkPlus, okAnsiString, okWideChar, okWideString);
  Add(@WCHRPlusWSTR_WSTR, stkPlus, okWideChar, okWideString, okWideString);
  Add(@WSTRPlusWCHR_WSTR, stkPlus, okWideString, okWideChar, okWideString);
  Add(@WCHRPlusRSTR_WSTR, stkPlus, okWideChar, okRawByteString, okWideString);
  Add(@RSTRPlusWCHR_WSTR, stkPlus, okRawByteString, okWideChar, okWideString);
  Add(@WCHRPlusUSTR_USTR, stkPlus, okWideChar, okUnicodeString, okUnicodeString);
  Add(@USTRPlusWCHR_USTR, stkPlus, okUnicodeString, okWideChar, okUnicodeString);
  Add(@ASTRPlusASTR_ASTR, stkPlus, okAnsiString, okAnsiString, okAnsiString);
  Add(@ASTRPlusWSTR_WSTR, stkPlus, okAnsiString, okWideString, okWideString);
  Add(@WSTRPlusASTR_WSTR, stkPlus, okWideString, okAnsiString, okWideString);
  Add(@ASTRPlusRSTR_ASTR, stkPlus, okAnsiString, okRawByteString, okAnsiString);
  Add(@RSTRPlusASTR_ASTR, stkPlus, okRawByteString, okAnsiString, okAnsiString);
  Add(@ASTRPlusUSTR_USTR, stkPlus, okAnsiString, okUnicodeString, okUnicodeString);
  Add(@USTRPlusASTR_USTR, stkPlus, okUnicodeString, okAnsiString, okUnicodeString);
  Add(@WSTRPlusWSTR_WSTR, stkPlus, okWideString, okWideString, okWideString);
  Add(@WSTRPlusRSTR_WSTR, stkPlus, okWideString, okRawByteString, okWideString);
  Add(@RSTRPlusWSTR_WSTR, stkPlus, okRawByteString, okWideString, okWideString);
  Add(@WSTRPlusUSTR_USTR, stkPlus, okAnsiString, okUnicodeString, okUnicodeString);
  Add(@USTRPlusWSTR_USTR, stkPlus, okUnicodeString, okAnsiString, okUnicodeString);
  Add(@RSTRPlusRSTR_RSTR, stkPlus, okRawByteString, okRawByteString, okRawByteString);
  Add(@RSTRPlusUSTR_USTR, stkPlus, okRawByteString, okUnicodeString, okUnicodeString);
  Add(@USTRPlusRSTR_USTR, stkPlus, okUnicodeString, okRawByteString, okUnicodeString);
  Add(@USTRPlusUSTR_USTR, stkPlus, okUnicodeString, okUnicodeString, okUnicodeString);
  // x - y
  Add(@TNMinusTN_TN, stkMinus, okByte, okByte, okByte);
  Add(@TNMinusSN_SN, stkMinus, okByte, okWord, okWord);
  Add(@SNMinusTN_SN, stkMinus, okWord, okByte, okWord);
  Add(@TNMinusNN_NN, stkMinus, okByte, okLongWord, okLongWord);
  Add(@NNMinusTN_NN, stkMinus, okLongWord, okByte, okLongWord);
  Add(@TNMinusLN_LN, stkMinus, okByte, okQWord, okQWord);
  Add(@LNMinusTN_LN, stkMinus, okQWord, okByte, okQWord);
  Add(@TNMinusTI_NI, stkMinus, okByte, okShortInt, okLongInt);
  Add(@TIMinusTN_NI, stkMinus, okShortInt, okByte, okLongInt);
  Add(@TNMinusSI_NI, stkMinus, okByte, okSmallInt, okLongInt);
  Add(@SIMinusTN_NI, stkMinus, okSmallInt, okByte, okLongInt);
  Add(@TNMinusNI_NI, stkMinus, okByte, okLongInt, okLongInt);
  Add(@NIMinusTN_NI, stkMinus, okLongInt, okByte, okLongInt);
  Add(@TNMinusLI_LI, stkMinus, okByte, okInt64, okInt64);
  Add(@LIMinusTN_LI, stkMinus, okInt64, okByte, okInt64);
  Add(@TNMinusS_S, stkMinus, okByte, okSingle, okSingle);
  Add(@SMinusTN_S, stkMinus, okSingle, okByte, okSingle);
  Add(@TNMinusD_D, stkMinus, okByte, okDouble, okDouble);
  Add(@DMinusTN_D, stkMinus, okDouble, okByte, okDouble);
  Add(@TNMinusC_C, stkMinus, okByte, okCurrency, okCurrency);
  Add(@CMinusTN_C, stkMinus, okCurrency, okByte, okCurrency);
  Add(@TNMinusCHR_TN, stkMinus, okByte, okChar, okByte);
  Add(@CHRMinusTN_TN, stkMinus, okChar, okByte, okByte);
  Add(@TNMinusWCHR_SN, stkMinus, okByte, okWideChar, okWord);
  Add(@WCHRMinusTN_SN, stkMinus, okWideChar, okByte, okWord);
  Add(@SNMinusSN_SN, stkMinus, okWord, okWord, okWord);
  Add(@SNMinusNN_NN, stkMinus, okWord, okLongWord, okLongWord);
  Add(@NNMinusSN_NN, stkMinus, okLongWord, okWord, okLongWord);
  Add(@SNMinusLN_LN, stkMinus, okWord, okQWord, okQWord);
  Add(@LNMinusSN_LN, stkMinus, okQWord, okWord, okQWord);
  Add(@SNMinusTI_NI, stkMinus, okWord, okShortInt, okLongInt);
  Add(@TIMinusSN_NI, stkMinus, okShortInt, okWord, okLongInt);
  Add(@SNMinusSI_NI, stkMinus, okWord, okSmallInt, okLongInt);
  Add(@SIMinusSN_NI, stkMinus, okSmallInt, okWord, okLongInt);
  Add(@SNMinusNI_NI, stkMinus, okWord, okLongInt, okLongInt);
  Add(@NIMinusSN_NI, stkMinus, okLongInt, okWord, okLongInt);
  Add(@SNMinusLI_LI, stkMinus, okWord, okInt64, okInt64);
  Add(@LIMinusSN_LI, stkMinus, okInt64, okWord, okInt64);
  Add(@SNMinusS_S, stkMinus, okWord, okSingle, okSingle);
  Add(@SMinusSN_S, stkMinus, okSingle, okWord, okSingle);
  Add(@SNMinusD_D, stkMinus, okWord, okDouble, okDouble);
  Add(@DMinusSN_D, stkMinus, okDouble, okWord, okDouble);
  Add(@SNMinusC_C, stkMinus, okWord, okCurrency, okCurrency);
  Add(@CMinusSN_C, stkMinus, okCurrency, okWord, okCurrency);
  Add(@SNMinusCHR_SN, stkMinus, okWord, okChar, okWord);
  Add(@CHRMinusSN_SN, stkMinus, okChar, okWord, okWord);
  Add(@SNMinusWCHR_SN, stkMinus, okWord, okWideChar, okWord);
  Add(@WCHRMinusSN_SN, stkMinus, okWideChar, okWord, okWord);
  Add(@NNMinusNN_NN, stkMinus, okLongWord, okLongWord, okLongWord);
  Add(@NNMinusLN_LN, stkMinus, okLongWord, okQWord, okQWord);
  Add(@LNMinusNN_LN, stkMinus, okQWord, okLongWord, okQWord);
  Add(@NNMinusTI_NI, stkMinus, okLongWord, okShortInt, okLongInt);
  Add(@TIMinusNN_NI, stkMinus, okShortInt, okLongWord, okLongInt);
  Add(@NNMinusSI_NI, stkMinus, okLongWord, okSmallInt, okLongInt);
  Add(@SIMinusNN_NI, stkMinus, okSmallInt, okLongWord, okLongInt);
  Add(@NNMinusNI_NI, stkMinus, okLongWord, okLongInt, okLongInt);
  Add(@NIMinusNN_NI, stkMinus, okLongInt, okLongWord, okLongInt);
  Add(@NNMinusLI_LI, stkMinus, okLongWord, okInt64, okInt64);
  Add(@LIMinusNN_LI, stkMinus, okInt64, okLongWord, okInt64);
  Add(@NNMinusS_S, stkMinus, okLongWord, okSingle, okSingle);
  Add(@SMinusNN_S, stkMinus, okSingle, okLongWord, okSingle);
  Add(@NNMinusD_D, stkMinus, okLongWord, okDouble, okDouble);
  Add(@DMinusNN_D, stkMinus, okDouble, okLongWord, okDouble);
  Add(@NNMinusC_C, stkMinus, okLongWord, okCurrency, okCurrency);
  Add(@CMinusNN_C, stkMinus, okCurrency, okLongWord, okCurrency);
  Add(@NNMinusCHR_NN, stkMinus, okLongWord, okChar, okLongWord);
  Add(@CHRMinusNN_NN, stkMinus, okChar, okLongWord, okLongWord);
  Add(@NNMinusWCHR_NN, stkMinus, okLongWord, okWideChar, okLongWord);
  Add(@WCHRMinusNN_NN, stkMinus, okWideChar, okLongWord, okLongWord);
  Add(@LNMinusLN_LN, stkMinus, okQWord, okQWord, okQWord);
  Add(@LNMinusTI_LI, stkMinus, okQWord, okShortInt, okInt64);
  Add(@TIMinusLN_LI, stkMinus, okShortInt, okQWord, okInt64);
  Add(@LNMinusSI_LI, stkMinus, okQWord, okSmallInt, okInt64);
  Add(@SIMinusLN_LI, stkMinus, okSmallInt, okQWord, okInt64);
  Add(@LNMinusNI_LI, stkMinus, okQWord, okLongInt, okInt64);
  Add(@NIMinusLN_LI, stkMinus, okLongInt, okQWord, okInt64);
  Add(@LNMinusLI_LI, stkMinus, okQWord, okInt64, okInt64);
  Add(@LIMinusLN_LI, stkMinus, okInt64, okQWord, okInt64);
  Add(@LNMinusS_S, stkMinus, okQWord, okSingle, okSingle);
  Add(@SMinusLN_S, stkMinus, okSingle, okQWord, okSingle);
  Add(@LNMinusD_D, stkMinus, okQWord, okDouble, okDouble);
  Add(@DMinusLN_D, stkMinus, okDouble, okQWord, okDouble);
  Add(@LNMinusC_C, stkMinus, okQWord, okCurrency, okCurrency);
  Add(@CMinusLN_C, stkMinus, okCurrency, okQWord, okCurrency);
  Add(@LNMinusCHR_LN, stkMinus, okQWord, okChar, okQWord);
  Add(@CHRMinusLN_LN, stkMinus, okChar, okQWord, okQWord);
  Add(@LNMinusWCHR_LN, stkMinus, okQWord, okWideChar, okQWord);
  Add(@WCHRMinusLN_LN, stkMinus, okWideChar, okQWord, okQWord);
  Add(@TIMinusTI_TI, stkMinus, okShortInt, okShortInt, okShortInt);
  Add(@TIMinusSI_LI, stkMinus, okShortInt, okSmallInt, okInt64);
  Add(@SIMinusTI_LI, stkMinus, okSmallInt, okShortInt, okInt64);
  Add(@TIMinusNI_LI, stkMinus, okShortInt, okLongInt, okInt64);
  Add(@NIMinusTI_LI, stkMinus, okLongInt, okShortInt, okInt64);
  Add(@TIMinusLI_LI, stkMinus, okShortInt, okInt64, okInt64);
  Add(@LIMinusTI_LI, stkMinus, okInt64, okShortInt, okInt64);
  Add(@TIMinusS_S, stkMinus, okShortInt, okSingle, okSingle);
  Add(@SMinusTI_S, stkMinus, okSingle, okShortInt, okSingle);
  Add(@TIMinusD_D, stkMinus, okShortInt, okDouble, okDouble);
  Add(@DMinusTI_D, stkMinus, okDouble, okShortInt, okDouble);
  Add(@TIMinusC_C, stkMinus, okShortInt, okCurrency, okCurrency);
  Add(@CMinusTI_C, stkMinus, okCurrency, okShortInt, okCurrency);
  Add(@TIMinusCHR_TI, stkMinus, okShortInt, okChar, okShortInt);
  Add(@CHRMinusTI_TI, stkMinus, okChar, okShortInt, okShortInt);
  Add(@TIMinusWCHR_SI, stkMinus, okShortInt, okWideChar, okSmallInt);
  Add(@WCHRMinusTI_SI, stkMinus, okWideChar, okShortInt, okSmallInt);
  Add(@SIMinusSI_SI, stkMinus, okSmallInt, okSmallInt, okSmallInt);
  Add(@SIMinusNI_LI, stkMinus, okSmallInt, okLongInt, okInt64);
  Add(@NIMinusSI_LI, stkMinus, okLongInt, okSmallInt, okInt64);
  Add(@SIMinusLI_LI, stkMinus, okSmallInt, okInt64, okInt64);
  Add(@LIMinusSI_LI, stkMinus, okInt64, okSmallInt, okInt64);
  Add(@SIMinusS_S, stkMinus, okSmallInt, okSingle, okSingle);
  Add(@SMinusSI_S, stkMinus, okSingle, okSmallInt, okSingle);
  Add(@SIMinusD_D, stkMinus, okSmallInt, okDouble, okDouble);
  Add(@DMinusSI_D, stkMinus, okDouble, okSmallInt, okDouble);
  Add(@SIMinusC_C, stkMinus, okSmallInt, okCurrency, okCurrency);
  Add(@CMinusSI_C, stkMinus, okCurrency, okSmallInt, okCurrency);
  Add(@SIMinusCHR_SI, stkMinus, okSmallInt, okChar, okSmallInt);
  Add(@CHRMinusSI_SI, stkMinus, okChar, okSmallInt, okSmallInt);
  Add(@SIMinusWCHR_SI, stkMinus, okSmallInt, okWideChar, okSmallInt);
  Add(@WCHRMinusSI_SI, stkMinus, okWideChar, okSmallInt, okSmallInt);
  Add(@NIMinusNI_NI, stkMinus, okLongInt, okLongInt, okLongInt);
  Add(@NIMinusLI_LI, stkMinus, okLongInt, okInt64, okInt64);
  Add(@LIMinusNI_LI, stkMinus, okInt64, okLongInt, okInt64);
  Add(@NIMinusS_S, stkMinus, okLongInt, okSingle, okSingle);
  Add(@SMinusNI_S, stkMinus, okSingle, okLongInt, okSingle);
  Add(@NIMinusD_D, stkMinus, okLongInt, okDouble, okDouble);
  Add(@DMinusNI_D, stkMinus, okDouble, okLongInt, okDouble);
  Add(@NIMinusC_C, stkMinus, okLongInt, okCurrency, okCurrency);
  Add(@CMinusNI_C, stkMinus, okCurrency, okLongInt, okCurrency);
  Add(@NIMinusCHR_NI, stkMinus, okLongInt, okChar, okLongInt);
  Add(@CHRMinusNI_NI, stkMinus, okChar, okLongInt, okLongInt);
  Add(@NIMinusWCHR_NI, stkMinus, okLongInt, okWideChar, okLongInt);
  Add(@WCHRMinusNI_NI, stkMinus, okWideChar, okLongInt, okLongInt);
  Add(@LIMinusLI_LI, stkMinus, okInt64, okInt64, okInt64);
  Add(@LIMinusS_S, stkMinus, okInt64, okSingle, okSingle);
  Add(@SMinusLI_S, stkMinus, okSingle, okInt64, okSingle);
  Add(@LIMinusD_D, stkMinus, okInt64, okDouble, okDouble);
  Add(@DMinusLI_D, stkMinus, okDouble, okInt64, okDouble);
  Add(@LIMinusC_C, stkMinus, okInt64, okCurrency, okCurrency);
  Add(@CMinusLI_C, stkMinus, okCurrency, okInt64, okCurrency);
  Add(@LIMinusCHR_LI, stkMinus, okInt64, okChar, okInt64);
  Add(@CHRMinusLI_LI, stkMinus, okChar, okInt64, okInt64);
  Add(@LIMinusWCHR_LI, stkMinus, okInt64, okWideChar, okInt64);
  Add(@WCHRMinusLI_LI, stkMinus, okWideChar, okInt64, okInt64);
  Add(@SMinusS_S, stkMinus, okSingle, okSingle, okSingle);
  Add(@SMinusD_D, stkMinus, okSingle, okDouble, okDouble);
  Add(@DMinusS_D, stkMinus, okDouble, okSingle, okDouble);
  Add(@SMinusC_C, stkMinus, okSingle, okCurrency, okCurrency);
  Add(@CMinusS_C, stkMinus, okCurrency, okSingle, okCurrency);
  Add(@SMinusCHR_S, stkMinus, okSingle, okChar, okSingle);
  Add(@CHRMinusS_S, stkMinus, okChar, okSingle, okSingle);
  Add(@SMinusWCHR_S, stkMinus, okSingle, okWideChar, okSingle);
  Add(@WCHRMinusS_S, stkMinus, okWideChar, okSingle, okSingle);
  Add(@DMinusD_D, stkMinus, okDouble, okDouble, okDouble);
  Add(@DMinusC_D, stkMinus, okDouble, okCurrency, okDouble);
  Add(@CMinusD_D, stkMinus, okCurrency, okDouble, okDouble);
  Add(@DMinusCHR_D, stkMinus, okDouble, okChar, okDouble);
  Add(@CHRMinusD_D, stkMinus, okChar, okDouble, okDouble);
  Add(@DMinusWCHR_D, stkMinus, okDouble, okWideChar, okDouble);
  Add(@WCHRMinusD_D, stkMinus, okWideChar, okDouble, okDouble);
  Add(@CMinusC_C, stkMinus, okCurrency, okCurrency, okCurrency);
  Add(@CMinusCHR_C, stkMinus, okCurrency, okChar, okCurrency);
  Add(@CHRMinusC_C, stkMinus, okChar, okCurrency, okCurrency);
  Add(@CMinusWCHR_C, stkMinus, okCurrency, okWideChar, okCurrency);
  Add(@WCHRMinusC_C, stkMinus, okWideChar, okCurrency, okCurrency);
  // x * y

  // x ** y

  // x div y

  // x / y

  // x mod y

  // x and y

  // x or y

  // x xor y

  // x ?? y

  // x < y

  // x > y

  // x = y

  // x <= y

  // x >= y

  // x <> y

  // x >< y

  // x in y

end;

initialization
  TopazInbuiltOperators.InitDefaults;

end.

