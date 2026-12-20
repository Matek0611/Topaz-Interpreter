{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Operators For Basic Built-in Types
}

unit Topaz.ByteCode.Operators;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}
{$WARN 4104 off : Implicit string type conversion from "$1" to "$2"}
{$WARN 5026 off : Value parameter "$1" is assigned but never used}
{$WARN 4015 off : use DIV instead to get an integer result}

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
  PQWord(AResult)^ := PQWord(AParams[0])^ + QWord(Int64(PShortInt(AParams[1])^));
end;

procedure TIPlusLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := QWord(Int64(PShortInt(AParams[0])^)) + PQWord(AParams[1])^;
end;

procedure LNPlusSI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ + QWord(Int64(PSmallInt(AParams[1])^));
end;

procedure SIPlusLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := QWord(Int64(PSmallInt(AParams[0])^)) + PQWord(AParams[1])^;
end;

procedure LNPlusNI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ + QWord(Int64(PLongint(AParams[1])^));
end;

procedure NIPlusLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := QWord(Int64(PLongint(AParams[0])^)) + PQWord(AParams[1])^;
end;

procedure LNPlusLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ + QWord(Int64(PInt64(AParams[1])^));
end;

procedure LIPlusLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := QWord(Int64(PInt64(AParams[0])^)) + PQWord(AParams[1])^;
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

procedure CHRPlusCHR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := UnicodeString(PChar(AParams[0])^) + UnicodeString(PChar(AParams[1])^);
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
  AnsiString(AResult) := AnsiString(AParams[0]) + PChar(AParams[1])^;
end;

procedure CHRPlusWSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := PChar(AParams[0])^ + WideString(AParams[1]);
end;

procedure WSTRPlusCHR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := WideString(AParams[0]) + PChar(AParams[1])^;
end;

procedure CHRPlusRSTR_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := PChar(AParams[0])^ + RawByteString(AParams[1]);
end;

procedure RSTRPlusCHR_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := RawByteString(AParams[0]) + PChar(AParams[1])^;
end;

procedure CHRPlusUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := PChar(AParams[0])^ + UnicodeString(AParams[1]);
end;

procedure USTRPlusCHR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := UnicodeString(AParams[0]) + PChar(AParams[1])^;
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
  WideString(AResult) := AnsiString(AParams[0]) + PWideChar(AParams[1])^;
end;

procedure WCHRPlusWSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := PWideChar(AParams[0])^ + WideString(AParams[1]);
end;

procedure WSTRPlusWCHR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := WideString(AParams[0]) + PWideChar(AParams[1])^;
end;

procedure WCHRPlusRSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := PWideChar(AParams[0])^ + RawByteString(AParams[1]);
end;

procedure RSTRPlusWCHR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := RawByteString(AParams[0]) + PWideChar(AParams[1])^;
end;

procedure WCHRPlusUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := PWideChar(AParams[0])^ + UnicodeString(AParams[1]);
end;

procedure USTRPlusWCHR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := UnicodeString(AParams[0]) + PWideChar(AParams[1])^;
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
  PQWord(AResult)^ := PQWord(AParams[0])^ - QWord(Int64(PShortInt(AParams[1])^));
end;

procedure TIMinusLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := QWord(Int64(PShortInt(AParams[0])^)) - PQWord(AParams[1])^;
end;

procedure LNMinusSI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ - QWord(Int64(PSmallInt(AParams[1])^));
end;

procedure SIMinusLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := QWord(Int64(PSmallInt(AParams[0])^)) - PQWord(AParams[1])^;
end;

procedure LNMinusNI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ - QWord(Int64(PLongint(AParams[1])^));
end;

procedure NIMinusLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := QWord(Int64(PLongint(AParams[0])^)) - PQWord(AParams[1])^;
end;

procedure LNMinusLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ - QWord(Int64(PInt64(AParams[1])^));
end;

procedure LIMinusLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := QWord(Int64(PInt64(AParams[0])^)) - PQWord(AParams[1])^;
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

procedure TNMulTN_TN(AParams: array of Pointer; var AResult: Pointer);
begin
  PByte(AResult)^ := PByte(AParams[0])^ * PByte(AParams[1])^;
end;

procedure TNMulSN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PByte(AParams[0])^ * PWord(AParams[1])^;
end;

procedure SNMulTN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[0])^ * PByte(AParams[1])^;
end;

procedure TNMulNN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PByte(AParams[0])^ * PLongWord(AParams[1])^;
end;

procedure NNMulTN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ * PByte(AParams[1])^;
end;

procedure TNMulLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PByte(AParams[0])^ * PQWord(AParams[1])^;
end;

procedure LNMulTN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ * PByte(AParams[1])^;
end;

procedure TNMulTI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PByte(AParams[0])^ * PShortInt(AParams[1])^;
end;

procedure TIMulTN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PShortInt(AParams[0])^ * PByte(AParams[1])^;
end;

procedure TNMulSI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PByte(AParams[0])^ * PSmallInt(AParams[1])^;
end;

procedure SIMulTN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PSmallInt(AParams[0])^ * PByte(AParams[1])^;
end;

procedure TNMulNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PByte(AParams[0])^ * PLongint(AParams[1])^;
end;

procedure NIMulTN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ * PByte(AParams[1])^;
end;

procedure TNMulLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PByte(AParams[0])^ * PInt64(AParams[1])^;
end;

procedure LIMulTN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ * PByte(AParams[1])^;
end;

procedure TNMulS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PByte(AParams[0])^ * PSingle(AParams[1])^;
end;

procedure SMulTN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ * PByte(AParams[1])^;
end;

procedure TNMulD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PByte(AParams[0])^ * PDouble(AParams[1])^;
end;

procedure DMulTN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ * PByte(AParams[1])^;
end;

procedure TNMulC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PByte(AParams[0])^ * PCurrency(AParams[1])^;
end;

procedure CMulTN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ * PByte(AParams[1])^;
end;

procedure TNMulCHR_TN(AParams: array of Pointer; var AResult: Pointer);
begin
  PByte(AResult)^ := PByte(AParams[0])^ * Ord(PChar(AParams[1])^);
end;

procedure CHRMulTN_TN(AParams: array of Pointer; var AResult: Pointer);
begin
  PByte(AResult)^ := PByte(AParams[1])^ * Ord(PChar(AParams[0])^);
end;

procedure TNMulWCHR_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PByte(AParams[0])^ * Ord(PWideChar(AParams[1])^);
end;

procedure WCHRMulTN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PByte(AParams[1])^ * Ord(PWideChar(AParams[0])^);
end;

procedure TNMulASTR_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := (PByte(AParams[0])^) * AnsiString(AParams[1]);
end;

procedure ASTRMulTN_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := (PByte(AParams[1])^) * AnsiString(AParams[0]);
end;

procedure TNMulWSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := (PByte(AParams[0])^) * WideString(AParams[1]);
end;

procedure WSTRMulTN_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := (PByte(AParams[1])^) * WideString(AParams[0]);
end;

procedure TNMulRSTR_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := (PByte(AParams[0])^) * RawByteString(AParams[1]);
end;

procedure RSTRMulTN_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := (PByte(AParams[1])^) * RawByteString(AParams[0]);
end;

procedure TNMulUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := (PByte(AParams[0])^) * UnicodeString(AParams[1]);
end;

procedure USTRMulTN_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := (PByte(AParams[1])^) * UnicodeString(AParams[0]);
end;

procedure SNMulSN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[0])^ * PWord(AParams[1])^;
end;

procedure SNMulNN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PWord(AParams[0])^ * PLongWord(AParams[1])^;
end;

procedure NNMulSN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ * PWord(AParams[1])^;
end;

procedure SNMulLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PWord(AParams[0])^ * PQWord(AParams[1])^;
end;

procedure LNMulSN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ * PWord(AParams[1])^;
end;

procedure SNMulTI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PWord(AParams[0])^ * PShortInt(AParams[1])^;
end;

procedure TIMulSN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PShortInt(AParams[0])^ * PWord(AParams[1])^;
end;

procedure SNMulSI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PWord(AParams[0])^ * PSmallInt(AParams[1])^;
end;

procedure SIMulSN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PSmallInt(AParams[0])^ * PWord(AParams[1])^;
end;

procedure SNMulNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PWord(AParams[0])^ * PLongint(AParams[1])^;
end;

procedure NIMulSN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ * PWord(AParams[1])^;
end;

procedure SNMulLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PWord(AParams[0])^ * PInt64(AParams[1])^;
end;

procedure LIMulSN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ * PWord(AParams[1])^;
end;

procedure SNMulS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PWord(AParams[0])^ * PSingle(AParams[1])^;
end;

procedure SMulSN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ * PWord(AParams[1])^;
end;

procedure SNMulD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PWord(AParams[0])^ * PDouble(AParams[1])^;
end;

procedure DMulSN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ * PWord(AParams[1])^;
end;

procedure SNMulC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PWord(AParams[0])^ * PCurrency(AParams[1])^;
end;

procedure CMulSN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ * PWord(AParams[1])^;
end;

procedure SNMulCHR_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[0])^ * Ord(PChar(AParams[1])^);
end;

procedure CHRMulSN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[1])^ * Ord(PChar(AParams[0])^);
end;

procedure SNMulWCHR_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[0])^ * Ord(PWideChar(AParams[1])^);
end;

procedure WCHRMulSN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[1])^ * Ord(PWideChar(AParams[0])^);
end;

procedure SNMulASTR_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := (PWord(AParams[0])^) * AnsiString(AParams[1]);
end;

procedure ASTRMulSN_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := (PWord(AParams[1])^) * AnsiString(AParams[0]);
end;

procedure SNMulWSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := (PWord(AParams[0])^) * WideString(AParams[1]);
end;

procedure WSTRMulSN_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := (PWord(AParams[1])^) * WideString(AParams[0]);
end;

procedure SNMulRSTR_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := (PWord(AParams[0])^) * RawByteString(AParams[1]);
end;

procedure RSTRMulSN_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := (PWord(AParams[1])^) * RawByteString(AParams[0]);
end;

procedure SNMulUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := (PWord(AParams[0])^) * UnicodeString(AParams[1]);
end;

procedure USTRMulSN_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := (PWord(AParams[1])^) * UnicodeString(AParams[0]);
end;

procedure NNMulNN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ * PLongWord(AParams[1])^;
end;

procedure NNMulLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PLongWord(AParams[0])^ * PQWord(AParams[1])^;
end;

procedure LNMulNN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ * PLongWord(AParams[1])^;
end;

procedure NNMulTI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongWord(AParams[0])^ * PShortInt(AParams[1])^;
end;

procedure TIMulNN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PShortInt(AParams[0])^ * PLongWord(AParams[1])^;
end;

procedure NNMulSI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongWord(AParams[0])^ * PSmallInt(AParams[1])^;
end;

procedure SIMulNN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PSmallInt(AParams[0])^ * PLongWord(AParams[1])^;
end;

procedure NNMulNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongWord(AParams[0])^ * PLongint(AParams[1])^;
end;

procedure NIMulNN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ * PLongWord(AParams[1])^;
end;

procedure NNMulLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongWord(AParams[0])^ * PInt64(AParams[1])^;
end;

procedure LIMulNN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ * PLongWord(AParams[1])^;
end;

procedure NNMulS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PLongWord(AParams[0])^ * PSingle(AParams[1])^;
end;

procedure SMulNN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ * PLongWord(AParams[1])^;
end;

procedure NNMulD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongWord(AParams[0])^ * PDouble(AParams[1])^;
end;

procedure DMulNN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ * PLongWord(AParams[1])^;
end;

procedure NNMulC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PLongWord(AParams[0])^ * PCurrency(AParams[1])^;
end;

procedure CMulNN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ * PLongWord(AParams[1])^;
end;

procedure NNMulCHR_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ * Ord(PChar(AParams[1])^);
end;

procedure CHRMulNN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[1])^ * Ord(PChar(AParams[0])^);
end;

procedure NNMulWCHR_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ * Ord(PWideChar(AParams[1])^);
end;

procedure WCHRMulNN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[1])^ * Ord(PWideChar(AParams[0])^);
end;

procedure NNMulASTR_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := (PLongWord(AParams[0])^) * AnsiString(AParams[1]);
end;

procedure ASTRMulNN_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := (PLongWord(AParams[1])^) * AnsiString(AParams[0]);
end;

procedure NNMulWSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := (PLongWord(AParams[0])^) * WideString(AParams[1]);
end;

procedure WSTRMulNN_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := (PLongWord(AParams[1])^) * WideString(AParams[0]);
end;

procedure NNMulRSTR_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := (PLongWord(AParams[0])^) * RawByteString(AParams[1]);
end;

procedure RSTRMulNN_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := (PLongWord(AParams[1])^) * RawByteString(AParams[0]);
end;

procedure NNMulUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := (PLongWord(AParams[0])^) * UnicodeString(AParams[1]);
end;

procedure USTRMulNN_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := (PLongWord(AParams[1])^) * UnicodeString(AParams[0]);
end;

procedure LNMulLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ * PQWord(AParams[1])^;
end;

procedure LNMulTI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ * QWord(Int64(PShortInt(AParams[1])^));
end;

procedure TIMulLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := QWord(Int64(PShortInt(AParams[0])^)) * PQWord(AParams[1])^;
end;

procedure LNMulSI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ * QWord(Int64(PSmallInt(AParams[1])^));
end;

procedure SIMulLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := QWord(Int64(PSmallInt(AParams[0])^)) * PQWord(AParams[1])^;
end;

procedure LNMulNI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ * QWord(Int64(PLongint(AParams[1])^));
end;

procedure NIMulLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := QWord(Int64(PLongint(AParams[0])^)) * PQWord(AParams[1])^;
end;

procedure LNMulLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ * QWord(Int64(PInt64(AParams[1])^));
end;

procedure LIMulLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := QWord(Int64(PInt64(AParams[0])^)) * PQWord(AParams[1])^;
end;

procedure LNMulS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PQWord(AParams[0])^ * PSingle(AParams[1])^;
end;

procedure SMulLN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ * PQWord(AParams[1])^;
end;

procedure LNMulD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PQWord(AParams[0])^ * PDouble(AParams[1])^;
end;

procedure DMulLN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ * PQWord(AParams[1])^;
end;

procedure LNMulC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PQWord(AParams[0])^ * PCurrency(AParams[1])^;
end;

procedure CMulLN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ * PQWord(AParams[1])^;
end;

procedure LNMulCHR_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ * Ord(PChar(AParams[1])^);
end;

procedure CHRMulLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[1])^ * Ord(PChar(AParams[0])^);
end;

procedure LNMulWCHR_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ * Ord(PWideChar(AParams[1])^);
end;

procedure WCHRMulLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[1])^ * Ord(PWideChar(AParams[0])^);
end;

procedure LNMulASTR_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := (PQWord(AParams[0])^) * AnsiString(AParams[1]);
end;

procedure ASTRMulLN_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := (PQWord(AParams[1])^) * AnsiString(AParams[0]);
end;

procedure LNMulWSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := (PQWord(AParams[0])^) * WideString(AParams[1]);
end;

procedure WSTRMulLN_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := (PQWord(AParams[1])^) * WideString(AParams[0]);
end;

procedure LNMulRSTR_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := (PQWord(AParams[0])^) * RawByteString(AParams[1]);
end;

procedure RSTRMulLN_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := (PQWord(AParams[1])^) * RawByteString(AParams[0]);
end;

procedure LNMulUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := (PQWord(AParams[0])^) * UnicodeString(AParams[1]);
end;

procedure USTRMulLN_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := (PQWord(AParams[1])^) * UnicodeString(AParams[0]);
end;

procedure TIMulTI_TI(AParams: array of Pointer; var AResult: Pointer);
begin
  PShortInt(AResult)^ := PShortInt(AParams[0])^ * PShortInt(AParams[1])^;
end;

procedure TIMulSI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PShortInt(AParams[0])^ * PSmallInt(AParams[1])^;
end;

procedure SIMulTI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PSmallInt(AParams[0])^ * PShortInt(AParams[1])^;
end;

procedure TIMulNI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PShortInt(AParams[0])^ * PLongint(AParams[1])^;
end;

procedure NIMulTI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongint(AParams[0])^ * PShortInt(AParams[1])^;
end;

procedure TIMulLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PShortInt(AParams[0])^ * PInt64(AParams[1])^;
end;

procedure LIMulTI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ * PShortInt(AParams[1])^;
end;

procedure TIMulS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PShortInt(AParams[0])^ * PSingle(AParams[1])^;
end;

procedure SMulTI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ * PShortInt(AParams[1])^;
end;

procedure TIMulD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PShortInt(AParams[0])^ * PDouble(AParams[1])^;
end;

procedure DMulTI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ * PShortInt(AParams[1])^;
end;

procedure TIMulC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PShortInt(AParams[0])^ * PCurrency(AParams[1])^;
end;

procedure CMulTI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ * PShortInt(AParams[1])^;
end;

procedure TIMulCHR_TI(AParams: array of Pointer; var AResult: Pointer);
begin
  PShortInt(AResult)^ := PShortInt(AParams[0])^ * Ord(PChar(AParams[1])^);
end;

procedure CHRMulTI_TI(AParams: array of Pointer; var AResult: Pointer);
begin
  PShortInt(AResult)^ := PShortInt(AParams[1])^ * Ord(PChar(AParams[0])^);
end;

procedure TIMulWCHR_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PShortInt(AParams[0])^ * Ord(PWideChar(AParams[1])^);
end;

procedure WCHRMulTI_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PShortInt(AParams[1])^ * Ord(PWideChar(AParams[0])^);
end;

procedure TIMulASTR_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := (PShortInt(AParams[0])^) * AnsiString(AParams[1]);
end;

procedure ASTRMulTI_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := (PShortInt(AParams[1])^) * AnsiString(AParams[0]);
end;

procedure TIMulWSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := (PShortInt(AParams[0])^) * WideString(AParams[1]);
end;

procedure WSTRMulTI_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := (PShortInt(AParams[1])^) * WideString(AParams[0]);
end;

procedure TIMulRSTR_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := (PShortInt(AParams[0])^) * RawByteString(AParams[1]);
end;

procedure RSTRMulTI_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := (PShortInt(AParams[1])^) * RawByteString(AParams[0]);
end;

procedure TIMulUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := (PShortInt(AParams[0])^) * UnicodeString(AParams[1]);
end;

procedure USTRMulTI_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := (PShortInt(AParams[1])^) * UnicodeString(AParams[0]);
end;

procedure SIMulSI_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[0])^ * PSmallInt(AParams[1])^;
end;

procedure SIMulNI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PSmallInt(AParams[0])^ * PLongint(AParams[1])^;
end;

procedure NIMulSI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongint(AParams[0])^ * PSmallInt(AParams[1])^;
end;

procedure SIMulLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PSmallInt(AParams[0])^ * PInt64(AParams[1])^;
end;

procedure LIMulSI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ * PSmallInt(AParams[1])^;
end;

procedure SIMulS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSmallInt(AParams[0])^ * PSingle(AParams[1])^;
end;

procedure SMulSI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ * PSmallInt(AParams[1])^;
end;

procedure SIMulD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSmallInt(AParams[0])^ * PDouble(AParams[1])^;
end;

procedure DMulSI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ * PSmallInt(AParams[1])^;
end;

procedure SIMulC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PSmallInt(AParams[0])^ * PCurrency(AParams[1])^;
end;

procedure CMulSI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ * PSmallInt(AParams[1])^;
end;

procedure SIMulCHR_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[0])^ * Ord(PChar(AParams[1])^);
end;

procedure CHRMulSI_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[1])^ * Ord(PChar(AParams[0])^);
end;

procedure SIMulWCHR_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[0])^ * Ord(PWideChar(AParams[1])^);
end;

procedure WCHRMulSI_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[1])^ * Ord(PWideChar(AParams[0])^);
end;

procedure SIMulASTR_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := (PSmallInt(AParams[0])^) * AnsiString(AParams[1]);
end;

procedure ASTRMulSI_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := (PSmallInt(AParams[1])^) * AnsiString(AParams[0]);
end;

procedure SIMulWSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := (PSmallInt(AParams[0])^) * WideString(AParams[1]);
end;

procedure WSTRMulSI_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := (PSmallInt(AParams[1])^) * WideString(AParams[0]);
end;

procedure SIMulRSTR_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := (PSmallInt(AParams[0])^) * RawByteString(AParams[1]);
end;

procedure RSTRMulSI_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := (PSmallInt(AParams[1])^) * RawByteString(AParams[0]);
end;

procedure SIMulUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := (PSmallInt(AParams[0])^) * UnicodeString(AParams[1]);
end;

procedure USTRMulSI_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := (PSmallInt(AParams[1])^) * UnicodeString(AParams[0]);
end;

procedure NIMulNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ * PLongint(AParams[1])^;
end;

procedure NIMulLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongint(AParams[0])^ * PInt64(AParams[1])^;
end;

procedure LIMulNI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ * PLongint(AParams[1])^;
end;

procedure NIMulS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PLongint(AParams[0])^ * PSingle(AParams[1])^;
end;

procedure SMulNI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ * PLongint(AParams[1])^;
end;

procedure NIMulD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongint(AParams[0])^ * PDouble(AParams[1])^;
end;

procedure DMulNI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ * PLongint(AParams[1])^;
end;

procedure NIMulC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PLongint(AParams[0])^ * PCurrency(AParams[1])^;
end;

procedure CMulNI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ * PLongint(AParams[1])^;
end;

procedure NIMulCHR_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ * Ord(PChar(AParams[1])^);
end;

procedure CHRMulNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[1])^ * Ord(PChar(AParams[0])^);
end;

procedure NIMulWCHR_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ * Ord(PWideChar(AParams[1])^);
end;

procedure WCHRMulNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[1])^ * Ord(PWideChar(AParams[0])^);
end;

procedure NIMulASTR_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := (PLongint(AParams[0])^) * AnsiString(AParams[1]);
end;

procedure ASTRMulNI_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := (PLongint(AParams[1])^) * AnsiString(AParams[0]);
end;

procedure NIMulWSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := (PLongint(AParams[0])^) * WideString(AParams[1]);
end;

procedure WSTRMulNI_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := (PLongint(AParams[1])^) * WideString(AParams[0]);
end;

procedure NIMulRSTR_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := (PLongint(AParams[0])^) * RawByteString(AParams[1]);
end;

procedure RSTRMulNI_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := (PLongint(AParams[1])^) * RawByteString(AParams[0]);
end;

procedure NIMulUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := (PLongint(AParams[0])^) * UnicodeString(AParams[1]);
end;

procedure USTRMulNI_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := (PLongint(AParams[1])^) * UnicodeString(AParams[0]);
end;

procedure LIMulLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ * PInt64(AParams[1])^;
end;

procedure LIMulS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PInt64(AParams[0])^ * PSingle(AParams[1])^;
end;

procedure SMulLI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ * PInt64(AParams[1])^;
end;

procedure LIMulD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PInt64(AParams[0])^ * PDouble(AParams[1])^;
end;

procedure DMulLI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ * PInt64(AParams[1])^;
end;

procedure LIMulC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PInt64(AParams[0])^ * PCurrency(AParams[1])^;
end;

procedure CMulLI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ * PInt64(AParams[1])^;
end;

procedure LIMulCHR_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ * Ord(PChar(AParams[1])^);
end;

procedure CHRMulLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[1])^ * Ord(PChar(AParams[0])^);
end;

procedure LIMulWCHR_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ * Ord(PWideChar(AParams[1])^);
end;

procedure WCHRMulLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[1])^ * Ord(PWideChar(AParams[0])^);
end;

procedure LIMulASTR_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := (PInt64(AParams[0])^) * AnsiString(AParams[1]);
end;

procedure ASTRMulLI_ASTR(AParams: array of Pointer; var AResult: Pointer);
begin
  AnsiString(AResult) := (PInt64(AParams[1])^) * AnsiString(AParams[0]);
end;

procedure LIMulWSTR_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := (PInt64(AParams[0])^) * WideString(AParams[1]);
end;

procedure WSTRMulLI_WSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  WideString(AResult) := (PInt64(AParams[1])^) * WideString(AParams[0]);
end;

procedure LIMulRSTR_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := (PInt64(AParams[0])^) * RawByteString(AParams[1]);
end;

procedure RSTRMulLI_RSTR(AParams: array of Pointer; var AResult: Pointer);
begin
  RawByteString(AResult) := (PInt64(AParams[1])^) * RawByteString(AParams[0]);
end;

procedure LIMulUSTR_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := (PInt64(AParams[0])^) * UnicodeString(AParams[1]);
end;

procedure USTRMulLI_USTR(AParams: array of Pointer; var AResult: Pointer);
begin
  UnicodeString(AResult) := (PInt64(AParams[1])^) * UnicodeString(AParams[0]);
end;

procedure SMulS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ * PSingle(AParams[1])^;
end;

procedure SMulD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSingle(AParams[0])^ * PDouble(AParams[1])^;
end;

procedure DMulS_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ * PSingle(AParams[1])^;
end;

procedure SMulC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PSingle(AParams[0])^ * PCurrency(AParams[1])^;
end;

procedure CMulS_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ * PSingle(AParams[1])^;
end;

procedure SMulCHR_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ * Ord(PChar(AParams[1])^);
end;

procedure CHRMulS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[1])^ * Ord(PChar(AParams[0])^);
end;

procedure SMulWCHR_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ * Ord(PWideChar(AParams[1])^);
end;

procedure WCHRMulS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[1])^ * Ord(PWideChar(AParams[0])^);
end;

procedure DMulD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ * PDouble(AParams[1])^;
end;

procedure DMulC_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ * PCurrency(AParams[1])^;
end;

procedure CMulD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PCurrency(AParams[0])^ * PDouble(AParams[1])^;
end;

procedure DMulCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ * Ord(PChar(AParams[1])^);
end;

procedure CHRMulD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[1])^ * Ord(PChar(AParams[0])^);
end;

procedure DMulWCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ * Ord(PWideChar(AParams[1])^);
end;

procedure WCHRMulD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[1])^ * Ord(PWideChar(AParams[0])^);
end;

procedure CMulC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ * PCurrency(AParams[1])^;
end;

procedure CMulCHR_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ * Ord(PChar(AParams[1])^);
end;

procedure CHRMulC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[1])^ * Ord(PChar(AParams[0])^);
end;

procedure CMulWCHR_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ * Ord(PWideChar(AParams[1])^);
end;

procedure WCHRMulC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[1])^ * Ord(PWideChar(AParams[0])^);
end;

procedure TNPowTN_TN(AParams: array of Pointer; var AResult: Pointer);
begin
  PByte(AResult)^ := PByte(AParams[0])^ ** PByte(AParams[1])^;
end;

procedure TNPowSN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PByte(AParams[0])^ ** PWord(AParams[1])^;
end;

procedure SNPowTN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[0])^ ** PByte(AParams[1])^;
end;

procedure TNPowNN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PByte(AParams[0])^ ** PLongWord(AParams[1])^;
end;

procedure NNPowTN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ ** PByte(AParams[1])^;
end;

procedure TNPowLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PByte(AParams[0])^ ** PQWord(AParams[1])^;
end;

procedure LNPowTN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ ** PByte(AParams[1])^;
end;

procedure TNPowTI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PByte(AParams[0])^ ** PShortInt(AParams[1])^;
end;

procedure TIPowTN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PShortInt(AParams[0])^ ** PByte(AParams[1])^;
end;

procedure TNPowSI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PByte(AParams[0])^ ** PSmallInt(AParams[1])^;
end;

procedure SIPowTN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PSmallInt(AParams[0])^ ** PByte(AParams[1])^;
end;

procedure TNPowNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PByte(AParams[0])^ ** PLongint(AParams[1])^;
end;

procedure NIPowTN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ ** PByte(AParams[1])^;
end;

procedure TNPowLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PByte(AParams[0])^ ** PInt64(AParams[1])^;
end;

procedure LIPowTN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ ** PByte(AParams[1])^;
end;

procedure TNPowS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PByte(AParams[0])^ ** PSingle(AParams[1])^;
end;

procedure SPowTN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ ** PByte(AParams[1])^;
end;

procedure TNPowD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PByte(AParams[0])^ ** PDouble(AParams[1])^;
end;

procedure DPowTN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ ** PByte(AParams[1])^;
end;

procedure TNPowC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PByte(AParams[0])^ ** PCurrency(AParams[1])^;
end;

procedure CPowTN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ ** PByte(AParams[1])^;
end;

procedure TNPowCHR_TN(AParams: array of Pointer; var AResult: Pointer);
begin
  PByte(AResult)^ := PByte(AParams[0])^ ** Ord(PChar(AParams[1])^);
end;

procedure CHRPowTN_TN(AParams: array of Pointer; var AResult: Pointer);
begin
  PByte(AResult)^ := PByte(AParams[1])^ ** Ord(PChar(AParams[0])^);
end;

procedure TNPowWCHR_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PByte(AParams[0])^ ** Ord(PWideChar(AParams[1])^);
end;

procedure WCHRPowTN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PByte(AParams[1])^ ** Ord(PWideChar(AParams[0])^);
end;

procedure SNPowSN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[0])^ ** PWord(AParams[1])^;
end;

procedure SNPowNN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PWord(AParams[0])^ ** PLongWord(AParams[1])^;
end;

procedure NNPowSN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ ** PWord(AParams[1])^;
end;

procedure SNPowLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PWord(AParams[0])^ ** PQWord(AParams[1])^;
end;

procedure LNPowSN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ ** PWord(AParams[1])^;
end;

procedure SNPowTI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PWord(AParams[0])^ ** PShortInt(AParams[1])^;
end;

procedure TIPowSN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PShortInt(AParams[0])^ ** PWord(AParams[1])^;
end;

procedure SNPowSI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PWord(AParams[0])^ ** PSmallInt(AParams[1])^;
end;

procedure SIPowSN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PSmallInt(AParams[0])^ ** PWord(AParams[1])^;
end;

procedure SNPowNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PWord(AParams[0])^ ** PLongint(AParams[1])^;
end;

procedure NIPowSN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ ** PWord(AParams[1])^;
end;

procedure SNPowLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PWord(AParams[0])^ ** PInt64(AParams[1])^;
end;

procedure LIPowSN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ ** PWord(AParams[1])^;
end;

procedure SNPowS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PWord(AParams[0])^ ** PSingle(AParams[1])^;
end;

procedure SPowSN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ ** PWord(AParams[1])^;
end;

procedure SNPowD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PWord(AParams[0])^ ** PDouble(AParams[1])^;
end;

procedure DPowSN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ ** PWord(AParams[1])^;
end;

procedure SNPowC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PWord(AParams[0])^ ** PCurrency(AParams[1])^;
end;

procedure CPowSN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ ** PWord(AParams[1])^;
end;

procedure SNPowCHR_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[0])^ ** Ord(PChar(AParams[1])^);
end;

procedure CHRPowSN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[1])^ ** Ord(PChar(AParams[0])^);
end;

procedure SNPowWCHR_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[0])^ ** Ord(PWideChar(AParams[1])^);
end;

procedure WCHRPowSN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[1])^ ** Ord(PWideChar(AParams[0])^);
end;

procedure NNPowNN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ ** PLongWord(AParams[1])^;
end;

procedure NNPowLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PLongWord(AParams[0])^ ** PQWord(AParams[1])^;
end;

procedure LNPowNN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ ** PLongWord(AParams[1])^;
end;

procedure NNPowTI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongWord(AParams[0])^ ** PShortInt(AParams[1])^;
end;

procedure TIPowNN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PShortInt(AParams[0])^ ** PLongWord(AParams[1])^;
end;

procedure NNPowSI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongWord(AParams[0])^ ** PSmallInt(AParams[1])^;
end;

procedure SIPowNN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PSmallInt(AParams[0])^ ** PLongWord(AParams[1])^;
end;

procedure NNPowNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongWord(AParams[0])^ ** PLongint(AParams[1])^;
end;

procedure NIPowNN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ ** PLongWord(AParams[1])^;
end;

procedure NNPowLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongWord(AParams[0])^ ** PInt64(AParams[1])^;
end;

procedure LIPowNN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ ** PLongWord(AParams[1])^;
end;

procedure NNPowS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PLongWord(AParams[0])^ ** PSingle(AParams[1])^;
end;

procedure SPowNN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ ** PLongWord(AParams[1])^;
end;

procedure NNPowD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongWord(AParams[0])^ ** PDouble(AParams[1])^;
end;

procedure DPowNN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ ** PLongWord(AParams[1])^;
end;

procedure NNPowC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PLongWord(AParams[0])^ ** PCurrency(AParams[1])^;
end;

procedure CPowNN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ ** PLongWord(AParams[1])^;
end;

procedure NNPowCHR_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ ** Ord(PChar(AParams[1])^);
end;

procedure CHRPowNN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[1])^ ** Ord(PChar(AParams[0])^);
end;

procedure NNPowWCHR_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ ** Ord(PWideChar(AParams[1])^);
end;

procedure WCHRPowNN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[1])^ ** Ord(PWideChar(AParams[0])^);
end;

procedure LNPowLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ ** PQWord(AParams[1])^;
end;

procedure LNPowTI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PQWord(AParams[0])^ ** PShortInt(AParams[1])^;
end;

procedure TIPowLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PShortInt(AParams[0])^ ** PQWord(AParams[1])^;
end;

procedure LNPowSI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PQWord(AParams[0])^ ** PSmallInt(AParams[1])^;
end;

procedure SIPowLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PSmallInt(AParams[0])^ ** PQWord(AParams[1])^;
end;

procedure LNPowNI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PQWord(AParams[0])^ ** PLongint(AParams[1])^;
end;

procedure NIPowLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongint(AParams[0])^ ** PQWord(AParams[1])^;
end;

procedure LNPowLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PQWord(AParams[0])^ ** PInt64(AParams[1])^;
end;

procedure LIPowLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ ** PQWord(AParams[1])^;
end;

procedure LNPowS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PQWord(AParams[0])^ ** PSingle(AParams[1])^;
end;

procedure SPowLN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ ** PQWord(AParams[1])^;
end;

procedure LNPowD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PQWord(AParams[0])^ ** PDouble(AParams[1])^;
end;

procedure DPowLN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ ** PQWord(AParams[1])^;
end;

procedure LNPowC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PQWord(AParams[0])^ ** PCurrency(AParams[1])^;
end;

procedure CPowLN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ ** PQWord(AParams[1])^;
end;

procedure LNPowCHR_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ ** Ord(PChar(AParams[1])^);
end;

procedure CHRPowLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[1])^ ** Ord(PChar(AParams[0])^);
end;

procedure LNPowWCHR_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ ** Ord(PWideChar(AParams[1])^);
end;

procedure WCHRPowLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[1])^ ** Ord(PWideChar(AParams[0])^);
end;

procedure TIPowTI_TI(AParams: array of Pointer; var AResult: Pointer);
begin
  PShortInt(AResult)^ := PShortInt(AParams[0])^ ** PShortInt(AParams[1])^;
end;

procedure TIPowSI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PShortInt(AParams[0])^ ** PSmallInt(AParams[1])^;
end;

procedure SIPowTI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PSmallInt(AParams[0])^ ** PShortInt(AParams[1])^;
end;

procedure TIPowNI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PShortInt(AParams[0])^ ** PLongint(AParams[1])^;
end;

procedure NIPowTI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongint(AParams[0])^ ** PShortInt(AParams[1])^;
end;

procedure TIPowLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PShortInt(AParams[0])^ ** PInt64(AParams[1])^;
end;

procedure LIPowTI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ ** PShortInt(AParams[1])^;
end;

procedure TIPowS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PShortInt(AParams[0])^ ** PSingle(AParams[1])^;
end;

procedure SPowTI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ ** PShortInt(AParams[1])^;
end;

procedure TIPowD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PShortInt(AParams[0])^ ** PDouble(AParams[1])^;
end;

procedure DPowTI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ ** PShortInt(AParams[1])^;
end;

procedure TIPowC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PShortInt(AParams[0])^ ** PCurrency(AParams[1])^;
end;

procedure CPowTI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ ** PShortInt(AParams[1])^;
end;

procedure TIPowCHR_TI(AParams: array of Pointer; var AResult: Pointer);
begin
  PShortInt(AResult)^ := PShortInt(AParams[0])^ ** Ord(PChar(AParams[1])^);
end;

procedure CHRPowTI_TI(AParams: array of Pointer; var AResult: Pointer);
begin
  PShortInt(AResult)^ := PShortInt(AParams[1])^ ** Ord(PChar(AParams[0])^);
end;

procedure TIPowWCHR_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PShortInt(AParams[0])^ ** Ord(PWideChar(AParams[1])^);
end;

procedure WCHRPowTI_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PShortInt(AParams[1])^ ** Ord(PWideChar(AParams[0])^);
end;

procedure SIPowSI_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[0])^ ** PSmallInt(AParams[1])^;
end;

procedure SIPowNI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PSmallInt(AParams[0])^ ** PLongint(AParams[1])^;
end;

procedure NIPowSI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongint(AParams[0])^ ** PSmallInt(AParams[1])^;
end;

procedure SIPowLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PSmallInt(AParams[0])^ ** PInt64(AParams[1])^;
end;

procedure LIPowSI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ ** PSmallInt(AParams[1])^;
end;

procedure SIPowS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSmallInt(AParams[0])^ ** PSingle(AParams[1])^;
end;

procedure SPowSI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ ** PSmallInt(AParams[1])^;
end;

procedure SIPowD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSmallInt(AParams[0])^ ** PDouble(AParams[1])^;
end;

procedure DPowSI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ ** PSmallInt(AParams[1])^;
end;

procedure SIPowC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PSmallInt(AParams[0])^ ** PCurrency(AParams[1])^;
end;

procedure CPowSI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ ** PSmallInt(AParams[1])^;
end;

procedure SIPowCHR_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[0])^ ** Ord(PChar(AParams[1])^);
end;

procedure CHRPowSI_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[1])^ ** Ord(PChar(AParams[0])^);
end;

procedure SIPowWCHR_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[0])^ ** Ord(PWideChar(AParams[1])^);
end;

procedure WCHRPowSI_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[1])^ ** Ord(PWideChar(AParams[0])^);
end;

procedure NIPowNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ ** PLongint(AParams[1])^;
end;

procedure NIPowLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongint(AParams[0])^ ** PInt64(AParams[1])^;
end;

procedure LIPowNI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ ** PLongint(AParams[1])^;
end;

procedure NIPowS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PLongint(AParams[0])^ ** PSingle(AParams[1])^;
end;

procedure SPowNI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ ** PLongint(AParams[1])^;
end;

procedure NIPowD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongint(AParams[0])^ ** PDouble(AParams[1])^;
end;

procedure DPowNI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ ** PLongint(AParams[1])^;
end;

procedure NIPowC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PLongint(AParams[0])^ ** PCurrency(AParams[1])^;
end;

procedure CPowNI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ ** PLongint(AParams[1])^;
end;

procedure NIPowCHR_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ ** Ord(PChar(AParams[1])^);
end;

procedure CHRPowNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[1])^ ** Ord(PChar(AParams[0])^);
end;

procedure NIPowWCHR_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ ** Ord(PWideChar(AParams[1])^);
end;

procedure WCHRPowNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[1])^ ** Ord(PWideChar(AParams[0])^);
end;

procedure LIPowLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ ** PInt64(AParams[1])^;
end;

procedure LIPowS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PInt64(AParams[0])^ ** PSingle(AParams[1])^;
end;

procedure SPowLI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ ** PInt64(AParams[1])^;
end;

procedure LIPowD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PInt64(AParams[0])^ ** PDouble(AParams[1])^;
end;

procedure DPowLI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ ** PInt64(AParams[1])^;
end;

procedure LIPowC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PInt64(AParams[0])^ ** PCurrency(AParams[1])^;
end;

procedure CPowLI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ ** PInt64(AParams[1])^;
end;

procedure LIPowCHR_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ ** Ord(PChar(AParams[1])^);
end;

procedure CHRPowLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[1])^ ** Ord(PChar(AParams[0])^);
end;

procedure LIPowWCHR_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ ** Ord(PWideChar(AParams[1])^);
end;

procedure WCHRPowLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[1])^ ** Ord(PWideChar(AParams[0])^);
end;

procedure SPowS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ ** PSingle(AParams[1])^;
end;

procedure SPowD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSingle(AParams[0])^ ** PDouble(AParams[1])^;
end;

procedure DPowS_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ ** PSingle(AParams[1])^;
end;

procedure SPowC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PSingle(AParams[0])^ ** PCurrency(AParams[1])^;
end;

procedure CPowS_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ ** PSingle(AParams[1])^;
end;

procedure SPowCHR_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ ** Ord(PChar(AParams[1])^);
end;

procedure CHRPowS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[1])^ ** Ord(PChar(AParams[0])^);
end;

procedure SPowWCHR_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ ** Ord(PWideChar(AParams[1])^);
end;

procedure WCHRPowS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[1])^ ** Ord(PWideChar(AParams[0])^);
end;

procedure DPowD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ ** PDouble(AParams[1])^;
end;

procedure DPowC_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ ** PCurrency(AParams[1])^;
end;

procedure CPowD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PCurrency(AParams[0])^ ** PDouble(AParams[1])^;
end;

procedure DPowCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ ** Ord(PChar(AParams[1])^);
end;

procedure CHRPowD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[1])^ ** Ord(PChar(AParams[0])^);
end;

procedure DPowWCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ ** Ord(PWideChar(AParams[1])^);
end;

procedure WCHRPowD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[1])^ ** Ord(PWideChar(AParams[0])^);
end;

procedure CPowC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ ** PCurrency(AParams[1])^;
end;

procedure CPowCHR_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ ** Ord(PChar(AParams[1])^);
end;

procedure CHRPowC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[1])^ ** Ord(PChar(AParams[0])^);
end;

procedure CPowWCHR_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ ** Ord(PWideChar(AParams[1])^);
end;

procedure WCHRPowC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[1])^ ** Ord(PWideChar(AParams[0])^);
end;

procedure TNDivITN_TN(AParams: array of Pointer; var AResult: Pointer);
begin
  PByte(AResult)^ := PByte(AParams[0])^ div PByte(AParams[1])^;
end;

procedure TNDivISN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PByte(AParams[0])^ div PWord(AParams[1])^;
end;

procedure SNDivITN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[0])^ div PByte(AParams[1])^;
end;

procedure TNDivINN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PByte(AParams[0])^ div PLongWord(AParams[1])^;
end;

procedure NNDivITN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ div PByte(AParams[1])^;
end;

procedure TNDivILN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PByte(AParams[0])^ div PQWord(AParams[1])^;
end;

procedure LNDivITN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ div PByte(AParams[1])^;
end;

procedure TNDivITI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PByte(AParams[0])^ div PShortInt(AParams[1])^;
end;

procedure TIDivITN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PShortInt(AParams[0])^ div PByte(AParams[1])^;
end;

procedure TNDivISI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PByte(AParams[0])^ div PSmallInt(AParams[1])^;
end;

procedure SIDivITN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PSmallInt(AParams[0])^ div PByte(AParams[1])^;
end;

procedure TNDivINI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PByte(AParams[0])^ div PLongint(AParams[1])^;
end;

procedure NIDivITN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ div PByte(AParams[1])^;
end;

procedure TNDivILI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PByte(AParams[0])^ div PInt64(AParams[1])^;
end;

procedure LIDivITN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ div PByte(AParams[1])^;
end;

procedure TNDivIS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PByte(AParams[0])^ div PSingle(AParams[1])^;
end;

procedure SDivITN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ div PByte(AParams[1])^;
end;

procedure TNDivID_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PByte(AParams[0])^ div PDouble(AParams[1])^;
end;

procedure DDivITN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ div PByte(AParams[1])^;
end;

procedure TNDivIC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PByte(AParams[0])^ div PCurrency(AParams[1])^;
end;

procedure CDivITN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ div PByte(AParams[1])^;
end;

procedure TNDivICHR_TN(AParams: array of Pointer; var AResult: Pointer);
begin
  PByte(AResult)^ := PByte(AParams[0])^ div Ord(PChar(AParams[1])^);
end;

procedure CHRDivITN_TN(AParams: array of Pointer; var AResult: Pointer);
begin
  PByte(AResult)^ := PByte(AParams[1])^ div Ord(PChar(AParams[0])^);
end;

procedure TNDivIWCHR_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PByte(AParams[0])^ div Ord(PWideChar(AParams[1])^);
end;

procedure WCHRDivITN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PByte(AParams[1])^ div Ord(PWideChar(AParams[0])^);
end;

procedure SNDivISN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[0])^ div PWord(AParams[1])^;
end;

procedure SNDivINN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PWord(AParams[0])^ div PLongWord(AParams[1])^;
end;

procedure NNDivISN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ div PWord(AParams[1])^;
end;

procedure SNDivILN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PWord(AParams[0])^ div PQWord(AParams[1])^;
end;

procedure LNDivISN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ div PWord(AParams[1])^;
end;

procedure SNDivITI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PWord(AParams[0])^ div PShortInt(AParams[1])^;
end;

procedure TIDivISN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PShortInt(AParams[0])^ div PWord(AParams[1])^;
end;

procedure SNDivISI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PWord(AParams[0])^ div PSmallInt(AParams[1])^;
end;

procedure SIDivISN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PSmallInt(AParams[0])^ div PWord(AParams[1])^;
end;

procedure SNDivINI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PWord(AParams[0])^ div PLongint(AParams[1])^;
end;

procedure NIDivISN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ div PWord(AParams[1])^;
end;

procedure SNDivILI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PWord(AParams[0])^ div PInt64(AParams[1])^;
end;

procedure LIDivISN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ div PWord(AParams[1])^;
end;

procedure SNDivIS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PWord(AParams[0])^ div PSingle(AParams[1])^;
end;

procedure SDivISN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ div PWord(AParams[1])^;
end;

procedure SNDivID_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PWord(AParams[0])^ div PDouble(AParams[1])^;
end;

procedure DDivISN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ div PWord(AParams[1])^;
end;

procedure SNDivIC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PWord(AParams[0])^ div PCurrency(AParams[1])^;
end;

procedure CDivISN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ div PWord(AParams[1])^;
end;

procedure SNDivICHR_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[0])^ div Ord(PChar(AParams[1])^);
end;

procedure CHRDivISN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[1])^ div Ord(PChar(AParams[0])^);
end;

procedure SNDivIWCHR_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[0])^ div Ord(PWideChar(AParams[1])^);
end;

procedure WCHRDivISN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[1])^ div Ord(PWideChar(AParams[0])^);
end;

procedure NNDivINN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ div PLongWord(AParams[1])^;
end;

procedure NNDivILN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PLongWord(AParams[0])^ div PQWord(AParams[1])^;
end;

procedure LNDivINN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ div PLongWord(AParams[1])^;
end;

procedure NNDivITI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongWord(AParams[0])^ div PShortInt(AParams[1])^;
end;

procedure TIDivINN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PShortInt(AParams[0])^ div PLongWord(AParams[1])^;
end;

procedure NNDivISI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongWord(AParams[0])^ div PSmallInt(AParams[1])^;
end;

procedure SIDivINN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PSmallInt(AParams[0])^ div PLongWord(AParams[1])^;
end;

procedure NNDivINI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongWord(AParams[0])^ div PLongint(AParams[1])^;
end;

procedure NIDivINN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ div PLongWord(AParams[1])^;
end;

procedure NNDivILI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongWord(AParams[0])^ div PInt64(AParams[1])^;
end;

procedure LIDivINN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ div PLongWord(AParams[1])^;
end;

procedure NNDivIS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PLongWord(AParams[0])^ div PSingle(AParams[1])^;
end;

procedure SDivINN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ div PLongWord(AParams[1])^;
end;

procedure NNDivID_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongWord(AParams[0])^ div PDouble(AParams[1])^;
end;

procedure DDivINN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ div PLongWord(AParams[1])^;
end;

procedure NNDivIC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PLongWord(AParams[0])^ div PCurrency(AParams[1])^;
end;

procedure CDivINN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ div PLongWord(AParams[1])^;
end;

procedure NNDivICHR_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ div Ord(PChar(AParams[1])^);
end;

procedure CHRDivINN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[1])^ div Ord(PChar(AParams[0])^);
end;

procedure NNDivIWCHR_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ div Ord(PWideChar(AParams[1])^);
end;

procedure WCHRDivINN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[1])^ div Ord(PWideChar(AParams[0])^);
end;

procedure LNDivILN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ div PQWord(AParams[1])^;
end;

procedure LNDivITI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ div QWord(Int64(PShortInt(AParams[1])^));
end;

procedure TIDivILN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := QWord(Int64(PShortInt(AParams[0])^)) div PQWord(AParams[1])^;
end;

procedure LNDivISI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ div QWord(Int64(PSmallInt(AParams[1])^));
end;

procedure SIDivILN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := QWord(Int64(PSmallInt(AParams[0])^)) div PQWord(AParams[1])^;
end;

procedure LNDivINI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ div QWord(Int64(PLongint(AParams[1])^));
end;

procedure NIDivILN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := QWord(Int64(PLongint(AParams[0])^)) div PQWord(AParams[1])^;
end;

procedure LNDivILI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ div QWord(Int64(PInt64(AParams[1])^));
end;

procedure LIDivILN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := QWord(Int64(PInt64(AParams[0])^)) div PQWord(AParams[1])^;
end;

procedure LNDivIS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PQWord(AParams[0])^ div PSingle(AParams[1])^;
end;

procedure SDivILN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ div PQWord(AParams[1])^;
end;

procedure LNDivID_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PQWord(AParams[0])^ div PDouble(AParams[1])^;
end;

procedure DDivILN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ div PQWord(AParams[1])^;
end;

procedure LNDivIC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PQWord(AParams[0])^ div PCurrency(AParams[1])^;
end;

procedure CDivILN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ div PQWord(AParams[1])^;
end;

procedure LNDivICHR_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ div Ord(PChar(AParams[1])^);
end;

procedure CHRDivILN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[1])^ div Ord(PChar(AParams[0])^);
end;

procedure LNDivIWCHR_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ div Ord(PWideChar(AParams[1])^);
end;

procedure WCHRDivILN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[1])^ div Ord(PWideChar(AParams[0])^);
end;

procedure TIDivITI_TI(AParams: array of Pointer; var AResult: Pointer);
begin
  PShortInt(AResult)^ := PShortInt(AParams[0])^ div PShortInt(AParams[1])^;
end;

procedure TIDivISI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PShortInt(AParams[0])^ div PSmallInt(AParams[1])^;
end;

procedure SIDivITI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PSmallInt(AParams[0])^ div PShortInt(AParams[1])^;
end;

procedure TIDivINI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PShortInt(AParams[0])^ div PLongint(AParams[1])^;
end;

procedure NIDivITI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongint(AParams[0])^ div PShortInt(AParams[1])^;
end;

procedure TIDivILI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PShortInt(AParams[0])^ div PInt64(AParams[1])^;
end;

procedure LIDivITI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ div PShortInt(AParams[1])^;
end;

procedure TIDivIS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PShortInt(AParams[0])^ div PSingle(AParams[1])^;
end;

procedure SDivITI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ div PShortInt(AParams[1])^;
end;

procedure TIDivID_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PShortInt(AParams[0])^ div PDouble(AParams[1])^;
end;

procedure DDivITI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ div PShortInt(AParams[1])^;
end;

procedure TIDivIC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PShortInt(AParams[0])^ div PCurrency(AParams[1])^;
end;

procedure CDivITI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ div PShortInt(AParams[1])^;
end;

procedure TIDivICHR_TI(AParams: array of Pointer; var AResult: Pointer);
begin
  PShortInt(AResult)^ := PShortInt(AParams[0])^ div Ord(PChar(AParams[1])^);
end;

procedure CHRDivITI_TI(AParams: array of Pointer; var AResult: Pointer);
begin
  PShortInt(AResult)^ := PShortInt(AParams[1])^ div Ord(PChar(AParams[0])^);
end;

procedure TIDivIWCHR_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PShortInt(AParams[0])^ div Ord(PWideChar(AParams[1])^);
end;

procedure WCHRDivITI_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PShortInt(AParams[1])^ div Ord(PWideChar(AParams[0])^);
end;

procedure SIDivISI_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[0])^ div PSmallInt(AParams[1])^;
end;

procedure SIDivINI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PSmallInt(AParams[0])^ div PLongint(AParams[1])^;
end;

procedure NIDivISI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongint(AParams[0])^ div PSmallInt(AParams[1])^;
end;

procedure SIDivILI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PSmallInt(AParams[0])^ div PInt64(AParams[1])^;
end;

procedure LIDivISI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ div PSmallInt(AParams[1])^;
end;

procedure SIDivIS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSmallInt(AParams[0])^ div PSingle(AParams[1])^;
end;

procedure SDivISI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ div PSmallInt(AParams[1])^;
end;

procedure SIDivID_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSmallInt(AParams[0])^ div PDouble(AParams[1])^;
end;

procedure DDivISI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ div PSmallInt(AParams[1])^;
end;

procedure SIDivIC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PSmallInt(AParams[0])^ div PCurrency(AParams[1])^;
end;

procedure CDivISI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ div PSmallInt(AParams[1])^;
end;

procedure SIDivICHR_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[0])^ div Ord(PChar(AParams[1])^);
end;

procedure CHRDivISI_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[1])^ div Ord(PChar(AParams[0])^);
end;

procedure SIDivIWCHR_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[0])^ div Ord(PWideChar(AParams[1])^);
end;

procedure WCHRDivISI_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[1])^ div Ord(PWideChar(AParams[0])^);
end;

procedure NIDivINI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ div PLongint(AParams[1])^;
end;

procedure NIDivILI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongint(AParams[0])^ div PInt64(AParams[1])^;
end;

procedure LIDivINI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ div PLongint(AParams[1])^;
end;

procedure NIDivIS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PLongint(AParams[0])^ div PSingle(AParams[1])^;
end;

procedure SDivINI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ div PLongint(AParams[1])^;
end;

procedure NIDivID_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongint(AParams[0])^ div PDouble(AParams[1])^;
end;

procedure DDivINI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ div PLongint(AParams[1])^;
end;

procedure NIDivIC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PLongint(AParams[0])^ div PCurrency(AParams[1])^;
end;

procedure CDivINI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ div PLongint(AParams[1])^;
end;

procedure NIDivICHR_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ div Ord(PChar(AParams[1])^);
end;

procedure CHRDivINI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[1])^ div Ord(PChar(AParams[0])^);
end;

procedure NIDivIWCHR_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ div Ord(PWideChar(AParams[1])^);
end;

procedure WCHRDivINI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[1])^ div Ord(PWideChar(AParams[0])^);
end;

procedure LIDivILI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ div PInt64(AParams[1])^;
end;

procedure LIDivIS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PInt64(AParams[0])^ div PSingle(AParams[1])^;
end;

procedure SDivILI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ div PInt64(AParams[1])^;
end;

procedure LIDivID_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PInt64(AParams[0])^ div PDouble(AParams[1])^;
end;

procedure DDivILI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ div PInt64(AParams[1])^;
end;

procedure LIDivIC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PInt64(AParams[0])^ div PCurrency(AParams[1])^;
end;

procedure CDivILI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ div PInt64(AParams[1])^;
end;

procedure LIDivICHR_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ div Ord(PChar(AParams[1])^);
end;

procedure CHRDivILI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[1])^ div Ord(PChar(AParams[0])^);
end;

procedure LIDivIWCHR_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ div Ord(PWideChar(AParams[1])^);
end;

procedure WCHRDivILI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[1])^ div Ord(PWideChar(AParams[0])^);
end;

procedure SDivIS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ div PSingle(AParams[1])^;
end;

procedure SDivID_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSingle(AParams[0])^ div PDouble(AParams[1])^;
end;

procedure DDivIS_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ div PSingle(AParams[1])^;
end;

procedure SDivIC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PSingle(AParams[0])^ div PCurrency(AParams[1])^;
end;

procedure CDivIS_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ div PSingle(AParams[1])^;
end;

procedure SDivICHR_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ div Ord(PChar(AParams[1])^);
end;

procedure CHRDivIS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[1])^ div Ord(PChar(AParams[0])^);
end;

procedure SDivIWCHR_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ div Ord(PWideChar(AParams[1])^);
end;

procedure WCHRDivIS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[1])^ div Ord(PWideChar(AParams[0])^);
end;

procedure DDivID_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ div PDouble(AParams[1])^;
end;

procedure DDivIC_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ div PCurrency(AParams[1])^;
end;

procedure CDivID_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PCurrency(AParams[0])^ div PDouble(AParams[1])^;
end;

procedure DDivICHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ div Ord(PChar(AParams[1])^);
end;

procedure CHRDivID_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[1])^ div Ord(PChar(AParams[0])^);
end;

procedure DDivIWCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ div Ord(PWideChar(AParams[1])^);
end;

procedure WCHRDivID_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[1])^ div Ord(PWideChar(AParams[0])^);
end;

procedure CDivIC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ div PCurrency(AParams[1])^;
end;

procedure CDivICHR_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ div Ord(PChar(AParams[1])^);
end;

procedure CHRDivIC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[1])^ div Ord(PChar(AParams[0])^);
end;

procedure CDivIWCHR_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ div Ord(PWideChar(AParams[1])^);
end;

procedure WCHRDivIC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[1])^ div Ord(PWideChar(AParams[0])^);
end;

procedure TNDivRTN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PByte(AParams[0])^ / PByte(AParams[1])^;
end;

procedure TNDivRSN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PByte(AParams[0])^ / PWord(AParams[1])^;
end;

procedure SNDivRTN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PWord(AParams[0])^ / PByte(AParams[1])^;
end;

procedure TNDivRNN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PByte(AParams[0])^ / PLongWord(AParams[1])^;
end;

procedure NNDivRTN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongWord(AParams[0])^ / PByte(AParams[1])^;
end;

procedure TNDivRLN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PByte(AParams[0])^ / PQWord(AParams[1])^;
end;

procedure LNDivRTN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PQWord(AParams[0])^ / PByte(AParams[1])^;
end;

procedure TNDivRTI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PByte(AParams[0])^ / PShortInt(AParams[1])^;
end;

procedure TIDivRTN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PShortInt(AParams[0])^ / PByte(AParams[1])^;
end;

procedure TNDivRSI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PByte(AParams[0])^ / PSmallInt(AParams[1])^;
end;

procedure SIDivRTN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSmallInt(AParams[0])^ / PByte(AParams[1])^;
end;

procedure TNDivRNI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PByte(AParams[0])^ / PLongint(AParams[1])^;
end;

procedure NIDivRTN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongint(AParams[0])^ / PByte(AParams[1])^;
end;

procedure TNDivRLI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PByte(AParams[0])^ / PInt64(AParams[1])^;
end;

procedure LIDivRTN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PInt64(AParams[0])^ / PByte(AParams[1])^;
end;

procedure TNDivRS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PByte(AParams[0])^ / PSingle(AParams[1])^;
end;

procedure SDivRTN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ / PByte(AParams[1])^;
end;

procedure TNDivRD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PByte(AParams[0])^ / PDouble(AParams[1])^;
end;

procedure DDivRTN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ / PByte(AParams[1])^;
end;

procedure TNDivRC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PByte(AParams[0])^ / PCurrency(AParams[1])^;
end;

procedure CDivRTN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ / PByte(AParams[1])^;
end;

procedure TNDivRCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PByte(AParams[0])^ / Ord(PChar(AParams[1])^);
end;

procedure CHRDivRTN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PByte(AParams[1])^ / Ord(PChar(AParams[0])^);
end;

procedure TNDivRWCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PByte(AParams[0])^ / Ord(PWideChar(AParams[1])^);
end;

procedure WCHRDivRTN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PByte(AParams[1])^ / Ord(PWideChar(AParams[0])^);
end;

procedure SNDivRSN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PWord(AParams[0])^ / PWord(AParams[1])^;
end;

procedure SNDivRNN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PWord(AParams[0])^ / PLongWord(AParams[1])^;
end;

procedure NNDivRSN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongWord(AParams[0])^ / PWord(AParams[1])^;
end;

procedure SNDivRLN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PWord(AParams[0])^ / PQWord(AParams[1])^;
end;

procedure LNDivRSN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PQWord(AParams[0])^ / PWord(AParams[1])^;
end;

procedure SNDivRTI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PWord(AParams[0])^ / PShortInt(AParams[1])^;
end;

procedure TIDivRSN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PShortInt(AParams[0])^ / PWord(AParams[1])^;
end;

procedure SNDivRSI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PWord(AParams[0])^ / PSmallInt(AParams[1])^;
end;

procedure SIDivRSN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSmallInt(AParams[0])^ / PWord(AParams[1])^;
end;

procedure SNDivRNI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PWord(AParams[0])^ / PLongint(AParams[1])^;
end;

procedure NIDivRSN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongint(AParams[0])^ / PWord(AParams[1])^;
end;

procedure SNDivRLI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PWord(AParams[0])^ / PInt64(AParams[1])^;
end;

procedure LIDivRSN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PInt64(AParams[0])^ / PWord(AParams[1])^;
end;

procedure SNDivRS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PWord(AParams[0])^ / PSingle(AParams[1])^;
end;

procedure SDivRSN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSingle(AParams[0])^ / PWord(AParams[1])^;
end;

procedure SNDivRD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PWord(AParams[0])^ / PDouble(AParams[1])^;
end;

procedure DDivRSN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ / PWord(AParams[1])^;
end;

procedure SNDivRC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PWord(AParams[0])^ / PCurrency(AParams[1])^;
end;

procedure CDivRSN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ / PWord(AParams[1])^;
end;

procedure SNDivRCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PWord(AParams[0])^ / Ord(PChar(AParams[1])^);
end;

procedure CHRDivRSN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PWord(AParams[1])^ / Ord(PChar(AParams[0])^);
end;

procedure SNDivRWCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PWord(AParams[0])^ / Ord(PWideChar(AParams[1])^);
end;

procedure WCHRDivRSN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PWord(AParams[1])^ / Ord(PWideChar(AParams[0])^);
end;

procedure NNDivRNN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongWord(AParams[0])^ / PLongWord(AParams[1])^;
end;

procedure NNDivRLN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongWord(AParams[0])^ / PQWord(AParams[1])^;
end;

procedure LNDivRNN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PQWord(AParams[0])^ / PLongWord(AParams[1])^;
end;

procedure NNDivRTI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongWord(AParams[0])^ / PShortInt(AParams[1])^;
end;

procedure TIDivRNN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PShortInt(AParams[0])^ / PLongWord(AParams[1])^;
end;

procedure NNDivRSI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongWord(AParams[0])^ / PSmallInt(AParams[1])^;
end;

procedure SIDivRNN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSmallInt(AParams[0])^ / PLongWord(AParams[1])^;
end;

procedure NNDivRNI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongWord(AParams[0])^ / PLongint(AParams[1])^;
end;

procedure NIDivRNN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongint(AParams[0])^ / PLongWord(AParams[1])^;
end;

procedure NNDivRLI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongWord(AParams[0])^ / PInt64(AParams[1])^;
end;

procedure LIDivRNN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PInt64(AParams[0])^ / PLongWord(AParams[1])^;
end;

procedure NNDivRS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PLongWord(AParams[0])^ / PSingle(AParams[1])^;
end;

procedure SDivRNN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ / PLongWord(AParams[1])^;
end;

procedure NNDivRD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongWord(AParams[0])^ / PDouble(AParams[1])^;
end;

procedure DDivRNN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ / PLongWord(AParams[1])^;
end;

procedure NNDivRC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PLongWord(AParams[0])^ / PCurrency(AParams[1])^;
end;

procedure CDivRNN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ / PLongWord(AParams[1])^;
end;

procedure NNDivRCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongWord(AParams[0])^ / Ord(PChar(AParams[1])^);
end;

procedure CHRDivRNN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongWord(AParams[1])^ / Ord(PChar(AParams[0])^);
end;

procedure NNDivRWCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongWord(AParams[0])^ / Ord(PWideChar(AParams[1])^);
end;

procedure WCHRDivRNN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongWord(AParams[1])^ / Ord(PWideChar(AParams[0])^);
end;

procedure LNDivRLN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PQWord(AParams[0])^ / PQWord(AParams[1])^;
end;

procedure LNDivRTI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PQWord(AParams[0])^ / PShortInt(AParams[1])^;
end;

procedure TIDivRLN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PShortInt(AParams[0])^ / PQWord(AParams[1])^;
end;

procedure LNDivRSI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PQWord(AParams[0])^ / PSmallInt(AParams[1])^;
end;

procedure SIDivRLN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSmallInt(AParams[0])^ / PQWord(AParams[1])^;
end;

procedure LNDivRNI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PQWord(AParams[0])^ / PLongint(AParams[1])^;
end;

procedure NIDivRLN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongint(AParams[0])^ / PQWord(AParams[1])^;
end;

procedure LNDivRLI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PQWord(AParams[0])^ / PInt64(AParams[1])^;
end;

procedure LIDivRLN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PInt64(AParams[0])^ / PQWord(AParams[1])^;
end;

procedure LNDivRS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PQWord(AParams[0])^ / PSingle(AParams[1])^;
end;

procedure SDivRLN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ / PQWord(AParams[1])^;
end;

procedure LNDivRD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PQWord(AParams[0])^ / PDouble(AParams[1])^;
end;

procedure DDivRLN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ / PQWord(AParams[1])^;
end;

procedure LNDivRC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PQWord(AParams[0])^ / PCurrency(AParams[1])^;
end;

procedure CDivRLN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ / PQWord(AParams[1])^;
end;

procedure LNDivRCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PQWord(AParams[0])^ / Ord(PChar(AParams[1])^);
end;

procedure CHRDivRLN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PQWord(AParams[1])^ / Ord(PChar(AParams[0])^);
end;

procedure LNDivRWCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PQWord(AParams[0])^ / Ord(PWideChar(AParams[1])^);
end;

procedure WCHRDivRLN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PQWord(AParams[1])^ / Ord(PWideChar(AParams[0])^);
end;

procedure TIDivRTI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PShortInt(AParams[0])^ / PShortInt(AParams[1])^;
end;

procedure TIDivRSI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PShortInt(AParams[0])^ / PSmallInt(AParams[1])^;
end;

procedure SIDivRTI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSmallInt(AParams[0])^ / PShortInt(AParams[1])^;
end;

procedure TIDivRNI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PShortInt(AParams[0])^ / PLongint(AParams[1])^;
end;

procedure NIDivRTI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongint(AParams[0])^ / PShortInt(AParams[1])^;
end;

procedure TIDivRLI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PShortInt(AParams[0])^ / PInt64(AParams[1])^;
end;

procedure LIDivRTI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PInt64(AParams[0])^ / PShortInt(AParams[1])^;
end;

procedure TIDivRS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PShortInt(AParams[0])^ / PSingle(AParams[1])^;
end;

procedure SDivRTI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ / PShortInt(AParams[1])^;
end;

procedure TIDivRD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PShortInt(AParams[0])^ / PDouble(AParams[1])^;
end;

procedure DDivRTI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ / PShortInt(AParams[1])^;
end;

procedure TIDivRC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PShortInt(AParams[0])^ / PCurrency(AParams[1])^;
end;

procedure CDivRTI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ / PShortInt(AParams[1])^;
end;

procedure TIDivRCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PShortInt(AParams[0])^ / Ord(PChar(AParams[1])^);
end;

procedure CHRDivRTI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PShortInt(AParams[1])^ / Ord(PChar(AParams[0])^);
end;

procedure TIDivRWCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PShortInt(AParams[0])^ / Ord(PWideChar(AParams[1])^);
end;

procedure WCHRDivRTI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PShortInt(AParams[1])^ / Ord(PWideChar(AParams[0])^);
end;

procedure SIDivRSI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSmallInt(AParams[0])^ / PSmallInt(AParams[1])^;
end;

procedure SIDivRNI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSmallInt(AParams[0])^ / PLongint(AParams[1])^;
end;

procedure NIDivRSI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongint(AParams[0])^ / PSmallInt(AParams[1])^;
end;

procedure SIDivRLI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSmallInt(AParams[0])^ / PInt64(AParams[1])^;
end;

procedure LIDivRSI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PInt64(AParams[0])^ / PSmallInt(AParams[1])^;
end;

procedure SIDivRS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSmallInt(AParams[0])^ / PSingle(AParams[1])^;
end;

procedure SDivRSI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ / PSmallInt(AParams[1])^;
end;

procedure SIDivRD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSmallInt(AParams[0])^ / PDouble(AParams[1])^;
end;

procedure DDivRSI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ / PSmallInt(AParams[1])^;
end;

procedure SIDivRC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PSmallInt(AParams[0])^ / PCurrency(AParams[1])^;
end;

procedure CDivRSI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ / PSmallInt(AParams[1])^;
end;

procedure SIDivRCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSmallInt(AParams[0])^ / Ord(PChar(AParams[1])^);
end;

procedure CHRDivRSI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSmallInt(AParams[1])^ / Ord(PChar(AParams[0])^);
end;

procedure SIDivRWCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSmallInt(AParams[0])^ / Ord(PWideChar(AParams[1])^);
end;

procedure WCHRDivRSI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSmallInt(AParams[1])^ / Ord(PWideChar(AParams[0])^);
end;

procedure NIDivRNI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongint(AParams[0])^ / PLongint(AParams[1])^;
end;

procedure NIDivRLI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongint(AParams[0])^ / PInt64(AParams[1])^;
end;

procedure LIDivRNI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PInt64(AParams[0])^ / PLongint(AParams[1])^;
end;

procedure NIDivRS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PLongint(AParams[0])^ / PSingle(AParams[1])^;
end;

procedure SDivRNI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ / PLongint(AParams[1])^;
end;

procedure NIDivRD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongint(AParams[0])^ / PDouble(AParams[1])^;
end;

procedure DDivRNI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ / PLongint(AParams[1])^;
end;

procedure NIDivRC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PLongint(AParams[0])^ / PCurrency(AParams[1])^;
end;

procedure CDivRNI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ / PLongint(AParams[1])^;
end;

procedure NIDivRCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongint(AParams[0])^ / Ord(PChar(AParams[1])^);
end;

procedure CHRDivRNI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongint(AParams[1])^ / Ord(PChar(AParams[0])^);
end;

procedure NIDivRWCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongint(AParams[0])^ / Ord(PWideChar(AParams[1])^);
end;

procedure WCHRDivRNI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongint(AParams[1])^ / Ord(PWideChar(AParams[0])^);
end;

procedure LIDivRLI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PInt64(AParams[0])^ / PInt64(AParams[1])^;
end;

procedure LIDivRS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PInt64(AParams[0])^ / PSingle(AParams[1])^;
end;

procedure SDivRLI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ / PInt64(AParams[1])^;
end;

procedure LIDivRD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PInt64(AParams[0])^ / PDouble(AParams[1])^;
end;

procedure DDivRLI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ / PInt64(AParams[1])^;
end;

procedure LIDivRC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PInt64(AParams[0])^ / PCurrency(AParams[1])^;
end;

procedure CDivRLI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ / PInt64(AParams[1])^;
end;

procedure LIDivRCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PInt64(AParams[0])^ / Ord(PChar(AParams[1])^);
end;

procedure CHRDivRLI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PInt64(AParams[1])^ / Ord(PChar(AParams[0])^);
end;

procedure LIDivRWCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PInt64(AParams[0])^ / Ord(PWideChar(AParams[1])^);
end;

procedure WCHRDivRLI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PInt64(AParams[1])^ / Ord(PWideChar(AParams[0])^);
end;

procedure SDivRS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ / PSingle(AParams[1])^;
end;

procedure SDivRD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSingle(AParams[0])^ / PDouble(AParams[1])^;
end;

procedure DDivRS_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ / PSingle(AParams[1])^;
end;

procedure SDivRC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PSingle(AParams[0])^ / PCurrency(AParams[1])^;
end;

procedure CDivRS_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ / PSingle(AParams[1])^;
end;

procedure SDivRCHR_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ / Ord(PChar(AParams[1])^);
end;

procedure CHRDivRS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[1])^ / Ord(PChar(AParams[0])^);
end;

procedure SDivRWCHR_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ / Ord(PWideChar(AParams[1])^);
end;

procedure WCHRDivRS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[1])^ / Ord(PWideChar(AParams[0])^);
end;

procedure DDivRD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ / PDouble(AParams[1])^;
end;

procedure DDivRC_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ / PCurrency(AParams[1])^;
end;

procedure CDivRD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PCurrency(AParams[0])^ / PDouble(AParams[1])^;
end;

procedure DDivRCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ / Ord(PChar(AParams[1])^);
end;

procedure CHRDivRD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[1])^ / Ord(PChar(AParams[0])^);
end;

procedure DDivRWCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ / Ord(PWideChar(AParams[1])^);
end;

procedure WCHRDivRD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[1])^ / Ord(PWideChar(AParams[0])^);
end;

procedure CDivRC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ / PCurrency(AParams[1])^;
end;

procedure CDivRCHR_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ / Ord(PChar(AParams[1])^);
end;

procedure CHRDivRC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[1])^ / Ord(PChar(AParams[0])^);
end;

procedure CDivRWCHR_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ / Ord(PWideChar(AParams[1])^);
end;

procedure WCHRDivRC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[1])^ / Ord(PWideChar(AParams[0])^);
end;

procedure TNModTN_TN(AParams: array of Pointer; var AResult: Pointer);
begin
  PByte(AResult)^ := PByte(AParams[0])^ mod PByte(AParams[1])^;
end;

procedure TNModSN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PByte(AParams[0])^ mod PWord(AParams[1])^;
end;

procedure SNModTN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[0])^ mod PByte(AParams[1])^;
end;

procedure TNModNN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PByte(AParams[0])^ mod PLongWord(AParams[1])^;
end;

procedure NNModTN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ mod PByte(AParams[1])^;
end;

procedure TNModLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PByte(AParams[0])^ mod PQWord(AParams[1])^;
end;

procedure LNModTN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ mod PByte(AParams[1])^;
end;

procedure TNModTI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PByte(AParams[0])^ mod PShortInt(AParams[1])^;
end;

procedure TIModTN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PShortInt(AParams[0])^ mod PByte(AParams[1])^;
end;

procedure TNModSI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PByte(AParams[0])^ mod PSmallInt(AParams[1])^;
end;

procedure SIModTN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PSmallInt(AParams[0])^ mod PByte(AParams[1])^;
end;

procedure TNModNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PByte(AParams[0])^ mod PLongint(AParams[1])^;
end;

procedure NIModTN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ mod PByte(AParams[1])^;
end;

procedure TNModLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PByte(AParams[0])^ mod PInt64(AParams[1])^;
end;

procedure LIModTN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ mod PByte(AParams[1])^;
end;

procedure TNModS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PByte(AParams[0])^ mod PSingle(AParams[1])^;
end;

procedure SModTN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ mod PByte(AParams[1])^;
end;

procedure TNModD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PByte(AParams[0])^ mod PDouble(AParams[1])^;
end;

procedure DModTN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ mod PByte(AParams[1])^;
end;

procedure TNModC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PByte(AParams[0])^ mod PCurrency(AParams[1])^;
end;

procedure CModTN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ mod PByte(AParams[1])^;
end;

procedure TNModCHR_TN(AParams: array of Pointer; var AResult: Pointer);
begin
  PByte(AResult)^ := PByte(AParams[0])^ mod Ord(PChar(AParams[1])^);
end;

procedure CHRModTN_TN(AParams: array of Pointer; var AResult: Pointer);
begin
  PByte(AResult)^ := PByte(AParams[1])^ mod Ord(PChar(AParams[0])^);
end;

procedure TNModWCHR_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PByte(AParams[0])^ mod Ord(PWideChar(AParams[1])^);
end;

procedure WCHRModTN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PByte(AParams[1])^ mod Ord(PWideChar(AParams[0])^);
end;

procedure SNModSN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[0])^ mod PWord(AParams[1])^;
end;

procedure SNModNN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PWord(AParams[0])^ mod PLongWord(AParams[1])^;
end;

procedure NNModSN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ mod PWord(AParams[1])^;
end;

procedure SNModLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PWord(AParams[0])^ mod PQWord(AParams[1])^;
end;

procedure LNModSN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ mod PWord(AParams[1])^;
end;

procedure SNModTI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PWord(AParams[0])^ mod PShortInt(AParams[1])^;
end;

procedure TIModSN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PShortInt(AParams[0])^ mod PWord(AParams[1])^;
end;

procedure SNModSI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PWord(AParams[0])^ mod PSmallInt(AParams[1])^;
end;

procedure SIModSN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PSmallInt(AParams[0])^ mod PWord(AParams[1])^;
end;

procedure SNModNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PWord(AParams[0])^ mod PLongint(AParams[1])^;
end;

procedure NIModSN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ mod PWord(AParams[1])^;
end;

procedure SNModLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PWord(AParams[0])^ mod PInt64(AParams[1])^;
end;

procedure LIModSN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ mod PWord(AParams[1])^;
end;

procedure SNModS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PWord(AParams[0])^ mod PSingle(AParams[1])^;
end;

procedure SModSN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ mod PWord(AParams[1])^;
end;

procedure SNModD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PWord(AParams[0])^ mod PDouble(AParams[1])^;
end;

procedure DModSN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ mod PWord(AParams[1])^;
end;

procedure SNModC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PWord(AParams[0])^ mod PCurrency(AParams[1])^;
end;

procedure CModSN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ mod PWord(AParams[1])^;
end;

procedure SNModCHR_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[0])^ mod Ord(PChar(AParams[1])^);
end;

procedure CHRModSN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[1])^ mod Ord(PChar(AParams[0])^);
end;

procedure SNModWCHR_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[0])^ mod Ord(PWideChar(AParams[1])^);
end;

procedure WCHRModSN_SN(AParams: array of Pointer; var AResult: Pointer);
begin
  PWord(AResult)^ := PWord(AParams[1])^ mod Ord(PWideChar(AParams[0])^);
end;

procedure NNModNN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ mod PLongWord(AParams[1])^;
end;

procedure NNModLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PLongWord(AParams[0])^ mod PQWord(AParams[1])^;
end;

procedure LNModNN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ mod PLongWord(AParams[1])^;
end;

procedure NNModTI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongWord(AParams[0])^ mod PShortInt(AParams[1])^;
end;

procedure TIModNN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PShortInt(AParams[0])^ mod PLongWord(AParams[1])^;
end;

procedure NNModSI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongWord(AParams[0])^ mod PSmallInt(AParams[1])^;
end;

procedure SIModNN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PSmallInt(AParams[0])^ mod PLongWord(AParams[1])^;
end;

procedure NNModNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongWord(AParams[0])^ mod PLongint(AParams[1])^;
end;

procedure NIModNN_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ mod PLongWord(AParams[1])^;
end;

procedure NNModLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongWord(AParams[0])^ mod PInt64(AParams[1])^;
end;

procedure LIModNN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ mod PLongWord(AParams[1])^;
end;

procedure NNModS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PLongWord(AParams[0])^ mod PSingle(AParams[1])^;
end;

procedure SModNN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ mod PLongWord(AParams[1])^;
end;

procedure NNModD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongWord(AParams[0])^ mod PDouble(AParams[1])^;
end;

procedure DModNN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ mod PLongWord(AParams[1])^;
end;

procedure NNModC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PLongWord(AParams[0])^ mod PCurrency(AParams[1])^;
end;

procedure CModNN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ mod PLongWord(AParams[1])^;
end;

procedure NNModCHR_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ mod Ord(PChar(AParams[1])^);
end;

procedure CHRModNN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[1])^ mod Ord(PChar(AParams[0])^);
end;

procedure NNModWCHR_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[0])^ mod Ord(PWideChar(AParams[1])^);
end;

procedure WCHRModNN_NN(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongWord(AResult)^ := PLongWord(AParams[1])^ mod Ord(PWideChar(AParams[0])^);
end;

procedure LNModLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ mod PQWord(AParams[1])^;
end;

procedure LNModTI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ mod QWord(Int64(PShortInt(AParams[1])^));
end;

procedure TIModLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := QWord(Int64(PShortInt(AParams[0])^)) mod PQWord(AParams[1])^;
end;

procedure LNModSI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ mod QWord(Int64(PSmallInt(AParams[1])^));
end;

procedure SIModLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := QWord(Int64(PSmallInt(AParams[0])^)) mod PQWord(AParams[1])^;
end;

procedure LNModNI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ mod QWord(Int64(PLongint(AParams[1])^));
end;

procedure NIModLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := QWord(Int64(PLongint(AParams[0])^)) mod PQWord(AParams[1])^;
end;

procedure LNModLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ mod QWord(Int64(PInt64(AParams[1])^));
end;

procedure LIModLN_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := QWord(Int64(PInt64(AParams[0])^)) mod PQWord(AParams[1])^;
end;

procedure LNModS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PQWord(AParams[0])^ mod PSingle(AParams[1])^;
end;

procedure SModLN_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ mod PQWord(AParams[1])^;
end;

procedure LNModD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PQWord(AParams[0])^ mod PDouble(AParams[1])^;
end;

procedure DModLN_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ mod PQWord(AParams[1])^;
end;

procedure LNModC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PQWord(AParams[0])^ mod PCurrency(AParams[1])^;
end;

procedure CModLN_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ mod PQWord(AParams[1])^;
end;

procedure LNModCHR_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ mod Ord(PChar(AParams[1])^);
end;

procedure CHRModLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[1])^ mod Ord(PChar(AParams[0])^);
end;

procedure LNModWCHR_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[0])^ mod Ord(PWideChar(AParams[1])^);
end;

procedure WCHRModLN_LN(AParams: array of Pointer; var AResult: Pointer);
begin
  PQWord(AResult)^ := PQWord(AParams[1])^ mod Ord(PWideChar(AParams[0])^);
end;

procedure TIModTI_TI(AParams: array of Pointer; var AResult: Pointer);
begin
  PShortInt(AResult)^ := PShortInt(AParams[0])^ mod PShortInt(AParams[1])^;
end;

procedure TIModSI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PShortInt(AParams[0])^ mod PSmallInt(AParams[1])^;
end;

procedure SIModTI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PSmallInt(AParams[0])^ mod PShortInt(AParams[1])^;
end;

procedure TIModNI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PShortInt(AParams[0])^ mod PLongint(AParams[1])^;
end;

procedure NIModTI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongint(AParams[0])^ mod PShortInt(AParams[1])^;
end;

procedure TIModLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PShortInt(AParams[0])^ mod PInt64(AParams[1])^;
end;

procedure LIModTI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ mod PShortInt(AParams[1])^;
end;

procedure TIModS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PShortInt(AParams[0])^ mod PSingle(AParams[1])^;
end;

procedure SModTI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ mod PShortInt(AParams[1])^;
end;

procedure TIModD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PShortInt(AParams[0])^ mod PDouble(AParams[1])^;
end;

procedure DModTI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ mod PShortInt(AParams[1])^;
end;

procedure TIModC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PShortInt(AParams[0])^ mod PCurrency(AParams[1])^;
end;

procedure CModTI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ mod PShortInt(AParams[1])^;
end;

procedure TIModCHR_TI(AParams: array of Pointer; var AResult: Pointer);
begin
  PShortInt(AResult)^ := PShortInt(AParams[0])^ mod Ord(PChar(AParams[1])^);
end;

procedure CHRModTI_TI(AParams: array of Pointer; var AResult: Pointer);
begin
  PShortInt(AResult)^ := PShortInt(AParams[1])^ mod Ord(PChar(AParams[0])^);
end;

procedure TIModWCHR_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PShortInt(AParams[0])^ mod Ord(PWideChar(AParams[1])^);
end;

procedure WCHRModTI_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PShortInt(AParams[1])^ mod Ord(PWideChar(AParams[0])^);
end;

procedure SIModSI_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[0])^ mod PSmallInt(AParams[1])^;
end;

procedure SIModNI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PSmallInt(AParams[0])^ mod PLongint(AParams[1])^;
end;

procedure NIModSI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongint(AParams[0])^ mod PSmallInt(AParams[1])^;
end;

procedure SIModLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PSmallInt(AParams[0])^ mod PInt64(AParams[1])^;
end;

procedure LIModSI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ mod PSmallInt(AParams[1])^;
end;

procedure SIModS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSmallInt(AParams[0])^ mod PSingle(AParams[1])^;
end;

procedure SModSI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ mod PSmallInt(AParams[1])^;
end;

procedure SIModD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSmallInt(AParams[0])^ mod PDouble(AParams[1])^;
end;

procedure DModSI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ mod PSmallInt(AParams[1])^;
end;

procedure SIModC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PSmallInt(AParams[0])^ mod PCurrency(AParams[1])^;
end;

procedure CModSI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ mod PSmallInt(AParams[1])^;
end;

procedure SIModCHR_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[0])^ mod Ord(PChar(AParams[1])^);
end;

procedure CHRModSI_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[1])^ mod Ord(PChar(AParams[0])^);
end;

procedure SIModWCHR_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[0])^ mod Ord(PWideChar(AParams[1])^);
end;

procedure WCHRModSI_SI(AParams: array of Pointer; var AResult: Pointer);
begin
  PSmallInt(AResult)^ := PSmallInt(AParams[1])^ mod Ord(PWideChar(AParams[0])^);
end;

procedure NIModNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ mod PLongint(AParams[1])^;
end;

procedure NIModLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PLongint(AParams[0])^ mod PInt64(AParams[1])^;
end;

procedure LIModNI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ mod PLongint(AParams[1])^;
end;

procedure NIModS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PLongint(AParams[0])^ mod PSingle(AParams[1])^;
end;

procedure SModNI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ mod PLongint(AParams[1])^;
end;

procedure NIModD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PLongint(AParams[0])^ mod PDouble(AParams[1])^;
end;

procedure DModNI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ mod PLongint(AParams[1])^;
end;

procedure NIModC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PLongint(AParams[0])^ mod PCurrency(AParams[1])^;
end;

procedure CModNI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ mod PLongint(AParams[1])^;
end;

procedure NIModCHR_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ mod Ord(PChar(AParams[1])^);
end;

procedure CHRModNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[1])^ mod Ord(PChar(AParams[0])^);
end;

procedure NIModWCHR_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[0])^ mod Ord(PWideChar(AParams[1])^);
end;

procedure WCHRModNI_NI(AParams: array of Pointer; var AResult: Pointer);
begin
  PLongint(AResult)^ := PLongint(AParams[1])^ mod Ord(PWideChar(AParams[0])^);
end;

procedure LIModLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ mod PInt64(AParams[1])^;
end;

procedure LIModS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PInt64(AParams[0])^ mod PSingle(AParams[1])^;
end;

procedure SModLI_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ mod PInt64(AParams[1])^;
end;

procedure LIModD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PInt64(AParams[0])^ mod PDouble(AParams[1])^;
end;

procedure DModLI_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ mod PInt64(AParams[1])^;
end;

procedure LIModC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PInt64(AParams[0])^ mod PCurrency(AParams[1])^;
end;

procedure CModLI_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ mod PInt64(AParams[1])^;
end;

procedure LIModCHR_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ mod Ord(PChar(AParams[1])^);
end;

procedure CHRModLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[1])^ mod Ord(PChar(AParams[0])^);
end;

procedure LIModWCHR_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[0])^ mod Ord(PWideChar(AParams[1])^);
end;

procedure WCHRModLI_LI(AParams: array of Pointer; var AResult: Pointer);
begin
  PInt64(AResult)^ := PInt64(AParams[1])^ mod Ord(PWideChar(AParams[0])^);
end;

procedure SModS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ mod PSingle(AParams[1])^;
end;

procedure SModD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PSingle(AParams[0])^ mod PDouble(AParams[1])^;
end;

procedure DModS_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ mod PSingle(AParams[1])^;
end;

procedure SModC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PSingle(AParams[0])^ mod PCurrency(AParams[1])^;
end;

procedure CModS_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ mod PSingle(AParams[1])^;
end;

procedure SModCHR_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ mod Ord(PChar(AParams[1])^);
end;

procedure CHRModS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[1])^ mod Ord(PChar(AParams[0])^);
end;

procedure SModWCHR_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[0])^ mod Ord(PWideChar(AParams[1])^);
end;

procedure WCHRModS_S(AParams: array of Pointer; var AResult: Pointer);
begin
  PSingle(AResult)^ := PSingle(AParams[1])^ mod Ord(PWideChar(AParams[0])^);
end;

procedure DModD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ mod PDouble(AParams[1])^;
end;

procedure DModC_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ mod PCurrency(AParams[1])^;
end;

procedure CModD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PCurrency(AParams[0])^ mod PDouble(AParams[1])^;
end;

procedure DModCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ mod Ord(PChar(AParams[1])^);
end;

procedure CHRModD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[1])^ mod Ord(PChar(AParams[0])^);
end;

procedure DModWCHR_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[0])^ mod Ord(PWideChar(AParams[1])^);
end;

procedure WCHRModD_D(AParams: array of Pointer; var AResult: Pointer);
begin
  PDouble(AResult)^ := PDouble(AParams[1])^ mod Ord(PWideChar(AParams[0])^);
end;

procedure CModC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ mod PCurrency(AParams[1])^;
end;

procedure CModCHR_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ mod Ord(PChar(AParams[1])^);
end;

procedure CHRModC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[1])^ mod Ord(PChar(AParams[0])^);
end;

procedure CModWCHR_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[0])^ mod Ord(PWideChar(AParams[1])^);
end;

procedure WCHRModC_C(AParams: array of Pointer; var AResult: Pointer);
begin
  PCurrency(AResult)^ := PCurrency(AParams[1])^ mod Ord(PWideChar(AParams[0])^);
end;

{ TTopazInbuiltOperators }

procedure TTopazInbuiltOperators.Add(AProc: TTopazInbuiltOperatorProc;
  AOperator: TTopazSourceTokenKind; ALeft, ARight, AResult: TTopazObjectKind);
begin
  Procs[AOperator, ALeft, ARight] := AProc;
  Results[AOperator, ALeft, ARight] := AResult;
end;

function IsTopazIntegerKind(AKind: TTopazObjectKind): Boolean; inline;
begin
  Result := AKind in [okByte, okWord, okLongWord, okQWord,
    okShortInt, okSmallInt, okLongInt, okInt64];
end;

function IsTopazStringKind(AKind: TTopazObjectKind): Boolean; inline;
begin
  Result := AKind in [okAnsiString, okWideString, okRawByteString,
    okUnicodeString, okPChar, okPWideChar];
end;

function TopazIntegerResultKind(ALeft, ARight: TTopazObjectKind): TTopazObjectKind;
begin
  if (ALeft = ARight) then
    exit(ALeft);

  if (ALeft in [okQWord, okInt64]) or (ARight in [okQWord, okInt64]) then
    exit(okInt64);

  if ((ALeft = okLongInt) and (ARight in [okShortInt, okSmallInt])) or
     ((ARight = okLongInt) and (ALeft in [okShortInt, okSmallInt])) then
    exit(okInt64);

  if (ALeft in [okLongWord, okLongInt]) or (ARight in [okLongWord, okLongInt]) then
    exit(okLongInt);

  if (ALeft in [okWord, okSmallInt]) or (ARight in [okWord, okSmallInt]) then
    if (ALeft in [okSmallInt]) or (ARight in [okSmallInt]) then
      exit(okLongInt)
    else
      exit(okWord);

  if (ALeft in [okShortInt]) or (ARight in [okShortInt]) then
    exit(okLongInt);

  Result := okByte;
end;

function TopazReadInteger(AData: Pointer; AKind: TTopazObjectKind): QWord; inline;
begin
  case AKind of
    okByte: Result := PByte(AData)^;
    okWord: Result := PWord(AData)^;
    okLongWord: Result := PLongWord(AData)^;
    okQWord: Result := PQWord(AData)^;
    okShortInt: Result := QWord(PShortInt(AData)^);
    okSmallInt: Result := QWord(PSmallInt(AData)^);
    okLongInt: Result := QWord(PLongInt(AData)^);
    okInt64: Result := QWord(PInt64(AData)^);
    else Result := 0;
  end;
end;

procedure TopazWriteInteger(AData: Pointer; AKind: TTopazObjectKind; AValue: QWord); inline;
begin
  case AKind of
    okByte: PByte(AData)^ := Byte(AValue);
    okWord: PWord(AData)^ := Word(AValue);
    okLongWord: PLongWord(AData)^ := LongWord(AValue);
    okQWord: PQWord(AData)^ := AValue;
    okShortInt: PShortInt(AData)^ := ShortInt(AValue);
    okSmallInt: PSmallInt(AData)^ := SmallInt(AValue);
    okLongInt: PLongInt(AData)^ := LongInt(AValue);
    okInt64: PInt64(AData)^ := Int64(AValue);
  end;
end;

function TopazReadNumber(AData: Pointer; AKind: TTopazObjectKind): Extended; inline;
begin
  case AKind of
    okByte: Result := PByte(AData)^;
    okWord: Result := PWord(AData)^;
    okLongWord: Result := PLongWord(AData)^;
    okQWord: Result := PQWord(AData)^;
    okShortInt: Result := PShortInt(AData)^;
    okSmallInt: Result := PSmallInt(AData)^;
    okLongInt: Result := PLongInt(AData)^;
    okInt64: Result := PInt64(AData)^;
    okSingle: Result := PSingle(AData)^;
    okDouble: Result := PDouble(AData)^;
    okCurrency: Result := PCurrency(AData)^;
    else Result := 0;
  end;
end;

function TopazReadOperatorString(AData: Pointer; AKind: TTopazObjectKind): UnicodeString;
begin
  case AKind of
    okAnsiString: Result := UnicodeString({%H-}AnsiString(AData));
    okWideString: Result := UnicodeString(WideString(AData));
    okRawByteString: Result := UnicodeString({%H-}RawByteString(AData));
    okUnicodeString: Result := UnicodeString(AData);
    okPChar: Result := UnicodeString(PChar(AData));
    okPWideChar: Result := UnicodeString(PWideChar(AData));
    okChar: Result := UnicodeString(PChar(AData)^);
    okWideChar: Result := UnicodeString(PWideChar(AData)^);
    else Result := '';
  end;
end;

function TopazCompareResult(AOperator: TTopazSourceTokenKind; AComparison: Integer;
  AUnordered: Boolean): Boolean; inline;
begin
  if AUnordered then
    exit(AOperator in [stkNotEqual, stkDifference]);

  case AOperator of
    stkEqual: Result := AComparison = 0;
    stkNotEqual, stkDifference: Result := AComparison <> 0;
    stkLess: Result := AComparison < 0;
    stkGreater: Result := AComparison > 0;
    stkLessEqual: Result := AComparison <= 0;
    stkGreaterEqual: Result := AComparison >= 0;
    else Result := False;
  end;
end;

procedure TopazBitwiseOperator(AParams: array of Pointer; var AResult: Pointer);
var
  Op: TTopazSourceTokenKind;
  LeftKind, RightKind, ResultKind: TTopazObjectKind;
  LeftValue, RightValue, Value: QWord;
  ShiftCount, BitWidth: Integer;
begin
  Op := TTopazSourceTokenKind(PtrUInt(AParams[2]));
  LeftKind := TTopazObjectKind(PtrUInt(AParams[3]));
  RightKind := TTopazObjectKind(PtrUInt(AParams[4]));
  ResultKind := TTopazObjectKind(PtrUInt(AParams[5]));

  if (LeftKind = okBoolean) and (RightKind = okBoolean) then begin
    case Op of
      stkAnd: PBoolean(AResult)^ := PBoolean(AParams[0])^ and PBoolean(AParams[1])^;
      stkOr: PBoolean(AResult)^ := PBoolean(AParams[0])^ or PBoolean(AParams[1])^;
      stkXor: PBoolean(AResult)^ := PBoolean(AParams[0])^ xor PBoolean(AParams[1])^;
    end;
    exit;
  end;

  LeftValue := TopazReadInteger(AParams[0], LeftKind);
  RightValue := TopazReadInteger(AParams[1], RightKind);
  case Op of
    stkAnd: Value := LeftValue and RightValue;
    stkOr: Value := LeftValue or RightValue;
    stkXor: Value := LeftValue xor RightValue;
    stkShl, stkShr: begin
      case ResultKind of
        okByte, okShortInt: BitWidth := 8;
        okWord, okSmallInt: BitWidth := 16;
        okLongWord, okLongInt: BitWidth := 32;
        else BitWidth := 64;
      end;
      if RightValue >= QWord(BitWidth) then
        Value := 0
      else begin
        ShiftCount := Integer(RightValue);
        if Op = stkShl then
          Value := LeftValue shl ShiftCount
        else if ResultKind in [okShortInt, okSmallInt, okLongInt, okInt64] then
          Value := QWord(SarInt64(Int64(LeftValue), ShiftCount))
        else
          Value := LeftValue shr ShiftCount;
      end;
    end;
    else Value := 0;
  end;
  TopazWriteInteger(AResult, ResultKind, Value);
end;

function TopazCompareOrdinal(const ALeft, ARight: UnicodeString): Integer;
var
  I, Count: SizeInt;
  L, R: LongInt;
begin
  Count := Length(ALeft);
  if Length(ARight) < Count then
    Count := Length(ARight);
  for I := 1 to Count do
    if ALeft[I] <> ARight[I] then begin
      L := Ord(ALeft[I]);
      R := Ord(ARight[I]);
      if (L >= $D800) and (R >= $D800) then begin
        if L >= $E000 then Dec(L, $800) else Inc(L, $2000);
        if R >= $E000 then Dec(R, $800) else Inc(R, $2000);
      end;
      if L < R then
        exit(-1);
      exit(1);
    end;
  if Length(ALeft) < Length(ARight) then
    Result := -1
  else if Length(ALeft) > Length(ARight) then
    Result := 1
  else
    Result := 0;
end;

procedure TopazCompareOperator(AParams: array of Pointer; var AResult: Pointer);
var
  Op: TTopazSourceTokenKind;
  LeftKind, RightKind: TTopazObjectKind;
  LeftNumber, RightNumber: Extended;
  Comparison: Integer;
  Unordered: Boolean;
  LeftString, RightString: UnicodeString;
  LeftBits, RightBits: QWord;
  LeftNegative, RightNegative: Boolean;
begin
  Op := TTopazSourceTokenKind(PtrUInt(AParams[2]));
  LeftKind := TTopazObjectKind(PtrUInt(AParams[3]));
  RightKind := TTopazObjectKind(PtrUInt(AParams[4]));
  Unordered := False;

  if IsTopazStringKind(LeftKind) or (LeftKind in [okChar, okWideChar]) then begin
    LeftString := TopazReadOperatorString(AParams[0], LeftKind);
    RightString := TopazReadOperatorString(AParams[1], RightKind);
    if Op in [stkEqual, stkNotEqual, stkDifference] then
      Comparison := Ord(LeftString <> RightString)
    else
      Comparison := TopazCompareOrdinal(LeftString, RightString);
  end else if (LeftKind = okBoolean) and (RightKind = okBoolean) then begin
    Comparison := Ord(PBoolean(AParams[0])^) - Ord(PBoolean(AParams[1])^);
  end else if (LeftKind in [okByte, okWord, okLongWord, okQWord, okShortInt, okSmallInt, okLongInt, okInt64]) and
    (RightKind in [okByte, okWord, okLongWord, okQWord, okShortInt, okSmallInt, okLongInt, okInt64]) then begin
    LeftBits := TopazReadInteger(AParams[0], LeftKind);
    RightBits := TopazReadInteger(AParams[1], RightKind);
    LeftNegative := (LeftKind <> okQWord) and (Int64(LeftBits) < 0);
    RightNegative := (RightKind <> okQWord) and (Int64(RightBits) < 0);
    if LeftNegative <> RightNegative then begin
      if LeftNegative then
        Comparison := -1
      else
        Comparison := 1;
    end else if LeftBits < RightBits then
      Comparison := -1
    else if LeftBits > RightBits then
      Comparison := 1
    else
      Comparison := 0;
  end else begin
    LeftNumber := TopazReadNumber(AParams[0], LeftKind);
    RightNumber := TopazReadNumber(AParams[1], RightKind);
    Unordered := IsNan(LeftNumber) or IsNan(RightNumber);
    if LeftNumber < RightNumber then
      Comparison := -1
    else if LeftNumber > RightNumber then
      Comparison := 1
    else
      Comparison := 0;
  end;

  PBoolean(AResult)^ := TopazCompareResult(Op, Comparison, Unordered);
end;

procedure TopazPointerEqual(AParams: array of Pointer; var AResult: Pointer);
begin
  PBoolean(AResult)^ := AParams[0] = AParams[1];
end;

procedure TopazPointerNotEqual(AParams: array of Pointer; var AResult: Pointer);
begin
  PBoolean(AResult)^ := AParams[0] <> AParams[1];
end;

procedure TopazInOperator(AParams: array of Pointer; var AResult: Pointer);
var
  LeftKind, RightKind: TTopazObjectKind;
  LeftString, RightString: UnicodeString;
begin
  LeftKind := TTopazObjectKind(PtrUInt(AParams[3]));
  RightKind := TTopazObjectKind(PtrUInt(AParams[4]));
  LeftString := TopazReadOperatorString(AParams[0], LeftKind);
  RightString := TopazReadOperatorString(AParams[1], RightKind);
  PBoolean(AResult)^ := Pos(LeftString, RightString) > 0;
end;

procedure TopazCharRepeatOperator(AParams: array of Pointer; var AResult: Pointer);
var
  LeftKind, RightKind, CharKind, CountKind: TTopazObjectKind;
  CharData, CountData: Pointer;
  Count: Int64;
  Piece: UnicodeString;
  Text: UnicodeString;
  I: SizeInt;
begin
  LeftKind := TTopazObjectKind(PtrUInt(AParams[3]));
  RightKind := TTopazObjectKind(PtrUInt(AParams[4]));
  if LeftKind in [okChar, okWideChar] then begin
    CharKind := LeftKind;
    CharData := AParams[0];
    CountKind := RightKind;
    CountData := AParams[1];
  end else begin
    CharKind := RightKind;
    CharData := AParams[1];
    CountKind := LeftKind;
    CountData := AParams[0];
  end;

  Count := Int64(TopazReadInteger(CountData, CountKind));
  Piece := TopazReadOperatorString(CharData, CharKind);
  Text := '';
  if Count > 0 then begin
    SetLength(Text, Length(Piece) * Count);
    for I := 0 to Count - 1 do
      Move(PWideChar(Piece)^, Text[I * Length(Piece) + 1],
        Length(Piece) * SizeOf(WideChar));
  end;

  UnicodeString(AResult) := Text;
end;

procedure TTopazInbuiltOperators.InitDefaults;
var
  LeftKind, RightKind, ResultKind: TTopazObjectKind;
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
  Add(@LNPlusTI_LI, stkPlus, okQWord, okShortInt, okQWord);
  Add(@TIPlusLN_LI, stkPlus, okShortInt, okQWord, okQWord);
  Add(@LNPlusSI_LI, stkPlus, okQWord, okSmallInt, okQWord);
  Add(@SIPlusLN_LI, stkPlus, okSmallInt, okQWord, okQWord);
  Add(@LNPlusNI_LI, stkPlus, okQWord, okLongInt, okQWord);
  Add(@NIPlusLN_LI, stkPlus, okLongInt, okQWord, okQWord);
  Add(@LNPlusLI_LI, stkPlus, okQWord, okInt64, okQWord);
  Add(@LIPlusLN_LI, stkPlus, okInt64, okQWord, okQWord);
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
  Add(@CHRPlusCHR_USTR, stkPlus, okChar, okChar, okUnicodeString);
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
  Add(@LNMinusTI_LI, stkMinus, okQWord, okShortInt, okQWord);
  Add(@TIMinusLN_LI, stkMinus, okShortInt, okQWord, okQWord);
  Add(@LNMinusSI_LI, stkMinus, okQWord, okSmallInt, okQWord);
  Add(@SIMinusLN_LI, stkMinus, okSmallInt, okQWord, okQWord);
  Add(@LNMinusNI_LI, stkMinus, okQWord, okLongInt, okQWord);
  Add(@NIMinusLN_LI, stkMinus, okLongInt, okQWord, okQWord);
  Add(@LNMinusLI_LI, stkMinus, okQWord, okInt64, okQWord);
  Add(@LIMinusLN_LI, stkMinus, okInt64, okQWord, okQWord);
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
  Add(@TNMulTN_TN, stkAsterisk, okByte, okByte, okByte);
  Add(@TNMulSN_SN, stkAsterisk, okByte, okWord, okWord);
  Add(@SNMulTN_SN, stkAsterisk, okWord, okByte, okWord);
  Add(@TNMulNN_NN, stkAsterisk, okByte, okLongWord, okLongWord);
  Add(@NNMulTN_NN, stkAsterisk, okLongWord, okByte, okLongWord);
  Add(@TNMulLN_LN, stkAsterisk, okByte, okQWord, okQWord);
  Add(@LNMulTN_LN, stkAsterisk, okQWord, okByte, okQWord);
  Add(@TNMulTI_NI, stkAsterisk, okByte, okShortInt, okLongInt);
  Add(@TIMulTN_NI, stkAsterisk, okShortInt, okByte, okLongInt);
  Add(@TNMulSI_NI, stkAsterisk, okByte, okSmallInt, okLongInt);
  Add(@SIMulTN_NI, stkAsterisk, okSmallInt, okByte, okLongInt);
  Add(@TNMulNI_NI, stkAsterisk, okByte, okLongInt, okLongInt);
  Add(@NIMulTN_NI, stkAsterisk, okLongInt, okByte, okLongInt);
  Add(@TNMulLI_LI, stkAsterisk, okByte, okInt64, okInt64);
  Add(@LIMulTN_LI, stkAsterisk, okInt64, okByte, okInt64);
  Add(@TNMulS_S, stkAsterisk, okByte, okSingle, okSingle);
  Add(@SMulTN_S, stkAsterisk, okSingle, okByte, okSingle);
  Add(@TNMulD_D, stkAsterisk, okByte, okDouble, okDouble);
  Add(@DMulTN_D, stkAsterisk, okDouble, okByte, okDouble);
  Add(@TNMulC_C, stkAsterisk, okByte, okCurrency, okCurrency);
  Add(@CMulTN_C, stkAsterisk, okCurrency, okByte, okCurrency);
  Add(@TNMulCHR_TN, stkAsterisk, okByte, okChar, okByte);
  Add(@CHRMulTN_TN, stkAsterisk, okChar, okByte, okByte);
  Add(@TNMulWCHR_SN, stkAsterisk, okByte, okWideChar, okWord);
  Add(@WCHRMulTN_SN, stkAsterisk, okWideChar, okByte, okWord);
  Add(@TNMulASTR_ASTR, stkAsterisk, okByte, okAnsiString, okAnsiString);
  Add(@ASTRMulTN_ASTR, stkAsterisk, okAnsiString, okByte, okAnsiString);
  Add(@TNMulWSTR_WSTR, stkAsterisk, okByte, okWideString, okWideString);
  Add(@WSTRMulTN_WSTR, stkAsterisk, okWideString, okByte, okWideString);
  Add(@TNMulRSTR_RSTR, stkAsterisk, okByte, okRawByteString, okRawByteString);
  Add(@RSTRMulTN_RSTR, stkAsterisk, okRawByteString, okByte, okRawByteString);
  Add(@TNMulUSTR_USTR, stkAsterisk, okByte, okUnicodeString, okUnicodeString);
  Add(@USTRMulTN_USTR, stkAsterisk, okUnicodeString, okByte, okUnicodeString);
  Add(@SNMulSN_SN, stkAsterisk, okWord, okWord, okWord);
  Add(@SNMulNN_NN, stkAsterisk, okWord, okLongWord, okLongWord);
  Add(@NNMulSN_NN, stkAsterisk, okLongWord, okWord, okLongWord);
  Add(@SNMulLN_LN, stkAsterisk, okWord, okQWord, okQWord);
  Add(@LNMulSN_LN, stkAsterisk, okQWord, okWord, okQWord);
  Add(@SNMulTI_NI, stkAsterisk, okWord, okShortInt, okLongInt);
  Add(@TIMulSN_NI, stkAsterisk, okShortInt, okWord, okLongInt);
  Add(@SNMulSI_NI, stkAsterisk, okWord, okSmallInt, okLongInt);
  Add(@SIMulSN_NI, stkAsterisk, okSmallInt, okWord, okLongInt);
  Add(@SNMulNI_NI, stkAsterisk, okWord, okLongInt, okLongInt);
  Add(@NIMulSN_NI, stkAsterisk, okLongInt, okWord, okLongInt);
  Add(@SNMulLI_LI, stkAsterisk, okWord, okInt64, okInt64);
  Add(@LIMulSN_LI, stkAsterisk, okInt64, okWord, okInt64);
  Add(@SNMulS_S, stkAsterisk, okWord, okSingle, okSingle);
  Add(@SMulSN_S, stkAsterisk, okSingle, okWord, okSingle);
  Add(@SNMulD_D, stkAsterisk, okWord, okDouble, okDouble);
  Add(@DMulSN_D, stkAsterisk, okDouble, okWord, okDouble);
  Add(@SNMulC_C, stkAsterisk, okWord, okCurrency, okCurrency);
  Add(@CMulSN_C, stkAsterisk, okCurrency, okWord, okCurrency);
  Add(@SNMulCHR_SN, stkAsterisk, okWord, okChar, okWord);
  Add(@CHRMulSN_SN, stkAsterisk, okChar, okWord, okWord);
  Add(@SNMulWCHR_SN, stkAsterisk, okWord, okWideChar, okWord);
  Add(@WCHRMulSN_SN, stkAsterisk, okWideChar, okWord, okWord);
  Add(@SNMulASTR_ASTR, stkAsterisk, okWord, okAnsiString, okAnsiString);
  Add(@ASTRMulSN_ASTR, stkAsterisk, okAnsiString, okWord, okAnsiString);
  Add(@SNMulWSTR_WSTR, stkAsterisk, okWord, okWideString, okWideString);
  Add(@WSTRMulSN_WSTR, stkAsterisk, okWideString, okWord, okWideString);
  Add(@SNMulRSTR_RSTR, stkAsterisk, okWord, okRawByteString, okRawByteString);
  Add(@RSTRMulSN_RSTR, stkAsterisk, okRawByteString, okWord, okRawByteString);
  Add(@SNMulUSTR_USTR, stkAsterisk, okWord, okUnicodeString, okUnicodeString);
  Add(@USTRMulSN_USTR, stkAsterisk, okUnicodeString, okWord, okUnicodeString);
  Add(@NNMulNN_NN, stkAsterisk, okLongWord, okLongWord, okLongWord);
  Add(@NNMulLN_LN, stkAsterisk, okLongWord, okQWord, okQWord);
  Add(@LNMulNN_LN, stkAsterisk, okQWord, okLongWord, okQWord);
  Add(@NNMulTI_NI, stkAsterisk, okLongWord, okShortInt, okLongInt);
  Add(@TIMulNN_NI, stkAsterisk, okShortInt, okLongWord, okLongInt);
  Add(@NNMulSI_NI, stkAsterisk, okLongWord, okSmallInt, okLongInt);
  Add(@SIMulNN_NI, stkAsterisk, okSmallInt, okLongWord, okLongInt);
  Add(@NNMulNI_NI, stkAsterisk, okLongWord, okLongInt, okLongInt);
  Add(@NIMulNN_NI, stkAsterisk, okLongInt, okLongWord, okLongInt);
  Add(@NNMulLI_LI, stkAsterisk, okLongWord, okInt64, okInt64);
  Add(@LIMulNN_LI, stkAsterisk, okInt64, okLongWord, okInt64);
  Add(@NNMulS_S, stkAsterisk, okLongWord, okSingle, okSingle);
  Add(@SMulNN_S, stkAsterisk, okSingle, okLongWord, okSingle);
  Add(@NNMulD_D, stkAsterisk, okLongWord, okDouble, okDouble);
  Add(@DMulNN_D, stkAsterisk, okDouble, okLongWord, okDouble);
  Add(@NNMulC_C, stkAsterisk, okLongWord, okCurrency, okCurrency);
  Add(@CMulNN_C, stkAsterisk, okCurrency, okLongWord, okCurrency);
  Add(@NNMulCHR_NN, stkAsterisk, okLongWord, okChar, okLongWord);
  Add(@CHRMulNN_NN, stkAsterisk, okChar, okLongWord, okLongWord);
  Add(@NNMulWCHR_NN, stkAsterisk, okLongWord, okWideChar, okLongWord);
  Add(@WCHRMulNN_NN, stkAsterisk, okWideChar, okLongWord, okLongWord);
  Add(@NNMulASTR_ASTR, stkAsterisk, okLongWord, okAnsiString, okAnsiString);
  Add(@ASTRMulNN_ASTR, stkAsterisk, okAnsiString, okLongWord, okAnsiString);
  Add(@NNMulWSTR_WSTR, stkAsterisk, okLongWord, okWideString, okWideString);
  Add(@WSTRMulNN_WSTR, stkAsterisk, okWideString, okLongWord, okWideString);
  Add(@NNMulRSTR_RSTR, stkAsterisk, okLongWord, okRawByteString, okRawByteString);
  Add(@RSTRMulNN_RSTR, stkAsterisk, okRawByteString, okLongWord, okRawByteString);
  Add(@NNMulUSTR_USTR, stkAsterisk, okLongWord, okUnicodeString, okUnicodeString);
  Add(@USTRMulNN_USTR, stkAsterisk, okUnicodeString, okLongWord, okUnicodeString);
  Add(@LNMulLN_LN, stkAsterisk, okQWord, okQWord, okQWord);
  Add(@LNMulTI_LI, stkAsterisk, okQWord, okShortInt, okQWord);
  Add(@TIMulLN_LI, stkAsterisk, okShortInt, okQWord, okQWord);
  Add(@LNMulSI_LI, stkAsterisk, okQWord, okSmallInt, okQWord);
  Add(@SIMulLN_LI, stkAsterisk, okSmallInt, okQWord, okQWord);
  Add(@LNMulNI_LI, stkAsterisk, okQWord, okLongInt, okQWord);
  Add(@NIMulLN_LI, stkAsterisk, okLongInt, okQWord, okQWord);
  Add(@LNMulLI_LI, stkAsterisk, okQWord, okInt64, okQWord);
  Add(@LIMulLN_LI, stkAsterisk, okInt64, okQWord, okQWord);
  Add(@LNMulS_S, stkAsterisk, okQWord, okSingle, okSingle);
  Add(@SMulLN_S, stkAsterisk, okSingle, okQWord, okSingle);
  Add(@LNMulD_D, stkAsterisk, okQWord, okDouble, okDouble);
  Add(@DMulLN_D, stkAsterisk, okDouble, okQWord, okDouble);
  Add(@LNMulC_C, stkAsterisk, okQWord, okCurrency, okCurrency);
  Add(@CMulLN_C, stkAsterisk, okCurrency, okQWord, okCurrency);
  Add(@LNMulCHR_LN, stkAsterisk, okQWord, okChar, okQWord);
  Add(@CHRMulLN_LN, stkAsterisk, okChar, okQWord, okQWord);
  Add(@LNMulWCHR_LN, stkAsterisk, okQWord, okWideChar, okQWord);
  Add(@WCHRMulLN_LN, stkAsterisk, okWideChar, okQWord, okQWord);
  Add(@LNMulASTR_ASTR, stkAsterisk, okQWord, okAnsiString, okAnsiString);
  Add(@ASTRMulLN_ASTR, stkAsterisk, okAnsiString, okQWord, okAnsiString);
  Add(@LNMulWSTR_WSTR, stkAsterisk, okQWord, okWideString, okWideString);
  Add(@WSTRMulLN_WSTR, stkAsterisk, okWideString, okQWord, okWideString);
  Add(@LNMulRSTR_RSTR, stkAsterisk, okQWord, okRawByteString, okRawByteString);
  Add(@RSTRMulLN_RSTR, stkAsterisk, okRawByteString, okQWord, okRawByteString);
  Add(@LNMulUSTR_USTR, stkAsterisk, okQWord, okUnicodeString, okUnicodeString);
  Add(@USTRMulLN_USTR, stkAsterisk, okUnicodeString, okQWord, okUnicodeString);
  Add(@TIMulTI_TI, stkAsterisk, okShortInt, okShortInt, okShortInt);
  Add(@TIMulSI_LI, stkAsterisk, okShortInt, okSmallInt, okInt64);
  Add(@SIMulTI_LI, stkAsterisk, okSmallInt, okShortInt, okInt64);
  Add(@TIMulNI_LI, stkAsterisk, okShortInt, okLongInt, okInt64);
  Add(@NIMulTI_LI, stkAsterisk, okLongInt, okShortInt, okInt64);
  Add(@TIMulLI_LI, stkAsterisk, okShortInt, okInt64, okInt64);
  Add(@LIMulTI_LI, stkAsterisk, okInt64, okShortInt, okInt64);
  Add(@TIMulS_S, stkAsterisk, okShortInt, okSingle, okSingle);
  Add(@SMulTI_S, stkAsterisk, okSingle, okShortInt, okSingle);
  Add(@TIMulD_D, stkAsterisk, okShortInt, okDouble, okDouble);
  Add(@DMulTI_D, stkAsterisk, okDouble, okShortInt, okDouble);
  Add(@TIMulC_C, stkAsterisk, okShortInt, okCurrency, okCurrency);
  Add(@CMulTI_C, stkAsterisk, okCurrency, okShortInt, okCurrency);
  Add(@TIMulCHR_TI, stkAsterisk, okShortInt, okChar, okShortInt);
  Add(@CHRMulTI_TI, stkAsterisk, okChar, okShortInt, okShortInt);
  Add(@TIMulWCHR_SI, stkAsterisk, okShortInt, okWideChar, okSmallInt);
  Add(@WCHRMulTI_SI, stkAsterisk, okWideChar, okShortInt, okSmallInt);
  Add(@TIMulASTR_ASTR, stkAsterisk, okShortInt, okAnsiString, okAnsiString);
  Add(@ASTRMulTI_ASTR, stkAsterisk, okAnsiString, okShortInt, okAnsiString);
  Add(@TIMulWSTR_WSTR, stkAsterisk, okShortInt, okWideString, okWideString);
  Add(@WSTRMulTI_WSTR, stkAsterisk, okWideString, okShortInt, okWideString);
  Add(@TIMulRSTR_RSTR, stkAsterisk, okShortInt, okRawByteString, okRawByteString);
  Add(@RSTRMulTI_RSTR, stkAsterisk, okRawByteString, okShortInt, okRawByteString);
  Add(@TIMulUSTR_USTR, stkAsterisk, okShortInt, okUnicodeString, okUnicodeString);
  Add(@USTRMulTI_USTR, stkAsterisk, okUnicodeString, okShortInt, okUnicodeString);
  Add(@SIMulSI_SI, stkAsterisk, okSmallInt, okSmallInt, okSmallInt);
  Add(@SIMulNI_LI, stkAsterisk, okSmallInt, okLongInt, okInt64);
  Add(@NIMulSI_LI, stkAsterisk, okLongInt, okSmallInt, okInt64);
  Add(@SIMulLI_LI, stkAsterisk, okSmallInt, okInt64, okInt64);
  Add(@LIMulSI_LI, stkAsterisk, okInt64, okSmallInt, okInt64);
  Add(@SIMulS_S, stkAsterisk, okSmallInt, okSingle, okSingle);
  Add(@SMulSI_S, stkAsterisk, okSingle, okSmallInt, okSingle);
  Add(@SIMulD_D, stkAsterisk, okSmallInt, okDouble, okDouble);
  Add(@DMulSI_D, stkAsterisk, okDouble, okSmallInt, okDouble);
  Add(@SIMulC_C, stkAsterisk, okSmallInt, okCurrency, okCurrency);
  Add(@CMulSI_C, stkAsterisk, okCurrency, okSmallInt, okCurrency);
  Add(@SIMulCHR_SI, stkAsterisk, okSmallInt, okChar, okSmallInt);
  Add(@CHRMulSI_SI, stkAsterisk, okChar, okSmallInt, okSmallInt);
  Add(@SIMulWCHR_SI, stkAsterisk, okSmallInt, okWideChar, okSmallInt);
  Add(@WCHRMulSI_SI, stkAsterisk, okWideChar, okSmallInt, okSmallInt);
  Add(@SIMulASTR_ASTR, stkAsterisk, okSmallInt, okAnsiString, okAnsiString);
  Add(@ASTRMulSI_ASTR, stkAsterisk, okAnsiString, okSmallInt, okAnsiString);
  Add(@SIMulWSTR_WSTR, stkAsterisk, okSmallInt, okWideString, okWideString);
  Add(@WSTRMulSI_WSTR, stkAsterisk, okWideString, okSmallInt, okWideString);
  Add(@SIMulRSTR_RSTR, stkAsterisk, okSmallInt, okRawByteString, okRawByteString);
  Add(@RSTRMulSI_RSTR, stkAsterisk, okRawByteString, okSmallInt, okRawByteString);
  Add(@SIMulUSTR_USTR, stkAsterisk, okSmallInt, okUnicodeString, okUnicodeString);
  Add(@USTRMulSI_USTR, stkAsterisk, okUnicodeString, okSmallInt, okUnicodeString);
  Add(@NIMulNI_NI, stkAsterisk, okLongInt, okLongInt, okLongInt);
  Add(@NIMulLI_LI, stkAsterisk, okLongInt, okInt64, okInt64);
  Add(@LIMulNI_LI, stkAsterisk, okInt64, okLongInt, okInt64);
  Add(@NIMulS_S, stkAsterisk, okLongInt, okSingle, okSingle);
  Add(@SMulNI_S, stkAsterisk, okSingle, okLongInt, okSingle);
  Add(@NIMulD_D, stkAsterisk, okLongInt, okDouble, okDouble);
  Add(@DMulNI_D, stkAsterisk, okDouble, okLongInt, okDouble);
  Add(@NIMulC_C, stkAsterisk, okLongInt, okCurrency, okCurrency);
  Add(@CMulNI_C, stkAsterisk, okCurrency, okLongInt, okCurrency);
  Add(@NIMulCHR_NI, stkAsterisk, okLongInt, okChar, okLongInt);
  Add(@CHRMulNI_NI, stkAsterisk, okChar, okLongInt, okLongInt);
  Add(@NIMulWCHR_NI, stkAsterisk, okLongInt, okWideChar, okLongInt);
  Add(@WCHRMulNI_NI, stkAsterisk, okWideChar, okLongInt, okLongInt);
  Add(@NIMulASTR_ASTR, stkAsterisk, okLongInt, okAnsiString, okAnsiString);
  Add(@ASTRMulNI_ASTR, stkAsterisk, okAnsiString, okLongInt, okAnsiString);
  Add(@NIMulWSTR_WSTR, stkAsterisk, okLongInt, okWideString, okWideString);
  Add(@WSTRMulNI_WSTR, stkAsterisk, okWideString, okLongInt, okWideString);
  Add(@NIMulRSTR_RSTR, stkAsterisk, okLongInt, okRawByteString, okRawByteString);
  Add(@RSTRMulNI_RSTR, stkAsterisk, okRawByteString, okLongInt, okRawByteString);
  Add(@NIMulUSTR_USTR, stkAsterisk, okLongInt, okUnicodeString, okUnicodeString);
  Add(@USTRMulNI_USTR, stkAsterisk, okUnicodeString, okLongInt, okUnicodeString);
  Add(@LIMulLI_LI, stkAsterisk, okInt64, okInt64, okInt64);
  Add(@LIMulS_S, stkAsterisk, okInt64, okSingle, okSingle);
  Add(@SMulLI_S, stkAsterisk, okSingle, okInt64, okSingle);
  Add(@LIMulD_D, stkAsterisk, okInt64, okDouble, okDouble);
  Add(@DMulLI_D, stkAsterisk, okDouble, okInt64, okDouble);
  Add(@LIMulC_C, stkAsterisk, okInt64, okCurrency, okCurrency);
  Add(@CMulLI_C, stkAsterisk, okCurrency, okInt64, okCurrency);
  Add(@LIMulCHR_LI, stkAsterisk, okInt64, okChar, okInt64);
  Add(@CHRMulLI_LI, stkAsterisk, okChar, okInt64, okInt64);
  Add(@LIMulWCHR_LI, stkAsterisk, okInt64, okWideChar, okInt64);
  Add(@WCHRMulLI_LI, stkAsterisk, okWideChar, okInt64, okInt64);
  Add(@LIMulASTR_ASTR, stkAsterisk, okInt64, okAnsiString, okAnsiString);
  Add(@ASTRMulLI_ASTR, stkAsterisk, okAnsiString, okInt64, okAnsiString);
  Add(@LIMulWSTR_WSTR, stkAsterisk, okInt64, okWideString, okWideString);
  Add(@WSTRMulLI_WSTR, stkAsterisk, okWideString, okInt64, okWideString);
  Add(@LIMulRSTR_RSTR, stkAsterisk, okInt64, okRawByteString, okRawByteString);
  Add(@RSTRMulLI_RSTR, stkAsterisk, okRawByteString, okInt64, okRawByteString);
  Add(@LIMulUSTR_USTR, stkAsterisk, okInt64, okUnicodeString, okUnicodeString);
  Add(@USTRMulLI_USTR, stkAsterisk, okUnicodeString, okInt64, okUnicodeString);
  Add(@SMulS_S, stkAsterisk, okSingle, okSingle, okSingle);
  Add(@SMulD_D, stkAsterisk, okSingle, okDouble, okDouble);
  Add(@DMulS_D, stkAsterisk, okDouble, okSingle, okDouble);
  Add(@SMulC_C, stkAsterisk, okSingle, okCurrency, okCurrency);
  Add(@CMulS_C, stkAsterisk, okCurrency, okSingle, okCurrency);
  Add(@SMulCHR_S, stkAsterisk, okSingle, okChar, okSingle);
  Add(@CHRMulS_S, stkAsterisk, okChar, okSingle, okSingle);
  Add(@SMulWCHR_S, stkAsterisk, okSingle, okWideChar, okSingle);
  Add(@WCHRMulS_S, stkAsterisk, okWideChar, okSingle, okSingle);
  Add(@DMulD_D, stkAsterisk, okDouble, okDouble, okDouble);
  Add(@DMulC_D, stkAsterisk, okDouble, okCurrency, okDouble);
  Add(@CMulD_D, stkAsterisk, okCurrency, okDouble, okDouble);
  Add(@DMulCHR_D, stkAsterisk, okDouble, okChar, okDouble);
  Add(@CHRMulD_D, stkAsterisk, okChar, okDouble, okDouble);
  Add(@DMulWCHR_D, stkAsterisk, okDouble, okWideChar, okDouble);
  Add(@WCHRMulD_D, stkAsterisk, okWideChar, okDouble, okDouble);
  Add(@CMulC_C, stkAsterisk, okCurrency, okCurrency, okCurrency);
  Add(@CMulCHR_C, stkAsterisk, okCurrency, okChar, okCurrency);
  Add(@CHRMulC_C, stkAsterisk, okChar, okCurrency, okCurrency);
  Add(@CMulWCHR_C, stkAsterisk, okCurrency, okWideChar, okCurrency);
  Add(@WCHRMulC_C, stkAsterisk, okWideChar, okCurrency, okCurrency);
  // x ** y
  Add(@TNPowTN_TN, stkPower, okByte, okByte, okByte);
  Add(@TNPowSN_SN, stkPower, okByte, okWord, okWord);
  Add(@SNPowTN_SN, stkPower, okWord, okByte, okWord);
  Add(@TNPowNN_NN, stkPower, okByte, okLongWord, okLongWord);
  Add(@NNPowTN_NN, stkPower, okLongWord, okByte, okLongWord);
  Add(@TNPowLN_LN, stkPower, okByte, okQWord, okQWord);
  Add(@LNPowTN_LN, stkPower, okQWord, okByte, okQWord);
  Add(@TNPowTI_NI, stkPower, okByte, okShortInt, okLongInt);
  Add(@TIPowTN_NI, stkPower, okShortInt, okByte, okLongInt);
  Add(@TNPowSI_NI, stkPower, okByte, okSmallInt, okLongInt);
  Add(@SIPowTN_NI, stkPower, okSmallInt, okByte, okLongInt);
  Add(@TNPowNI_NI, stkPower, okByte, okLongInt, okLongInt);
  Add(@NIPowTN_NI, stkPower, okLongInt, okByte, okLongInt);
  Add(@TNPowLI_LI, stkPower, okByte, okInt64, okInt64);
  Add(@LIPowTN_LI, stkPower, okInt64, okByte, okInt64);
  Add(@TNPowS_S, stkPower, okByte, okSingle, okSingle);
  Add(@SPowTN_S, stkPower, okSingle, okByte, okSingle);
  Add(@TNPowD_D, stkPower, okByte, okDouble, okDouble);
  Add(@DPowTN_D, stkPower, okDouble, okByte, okDouble);
  Add(@TNPowC_C, stkPower, okByte, okCurrency, okCurrency);
  Add(@CPowTN_C, stkPower, okCurrency, okByte, okCurrency);
  Add(@TNPowCHR_TN, stkPower, okByte, okChar, okByte);
  Add(@CHRPowTN_TN, stkPower, okChar, okByte, okByte);
  Add(@TNPowWCHR_SN, stkPower, okByte, okWideChar, okWord);
  Add(@WCHRPowTN_SN, stkPower, okWideChar, okByte, okWord);
  Add(@SNPowSN_SN, stkPower, okWord, okWord, okWord);
  Add(@SNPowNN_NN, stkPower, okWord, okLongWord, okLongWord);
  Add(@NNPowSN_NN, stkPower, okLongWord, okWord, okLongWord);
  Add(@SNPowLN_LN, stkPower, okWord, okQWord, okQWord);
  Add(@LNPowSN_LN, stkPower, okQWord, okWord, okQWord);
  Add(@SNPowTI_NI, stkPower, okWord, okShortInt, okLongInt);
  Add(@TIPowSN_NI, stkPower, okShortInt, okWord, okLongInt);
  Add(@SNPowSI_NI, stkPower, okWord, okSmallInt, okLongInt);
  Add(@SIPowSN_NI, stkPower, okSmallInt, okWord, okLongInt);
  Add(@SNPowNI_NI, stkPower, okWord, okLongInt, okLongInt);
  Add(@NIPowSN_NI, stkPower, okLongInt, okWord, okLongInt);
  Add(@SNPowLI_LI, stkPower, okWord, okInt64, okInt64);
  Add(@LIPowSN_LI, stkPower, okInt64, okWord, okInt64);
  Add(@SNPowS_S, stkPower, okWord, okSingle, okSingle);
  Add(@SPowSN_S, stkPower, okSingle, okWord, okSingle);
  Add(@SNPowD_D, stkPower, okWord, okDouble, okDouble);
  Add(@DPowSN_D, stkPower, okDouble, okWord, okDouble);
  Add(@SNPowC_C, stkPower, okWord, okCurrency, okCurrency);
  Add(@CPowSN_C, stkPower, okCurrency, okWord, okCurrency);
  Add(@SNPowCHR_SN, stkPower, okWord, okChar, okWord);
  Add(@CHRPowSN_SN, stkPower, okChar, okWord, okWord);
  Add(@SNPowWCHR_SN, stkPower, okWord, okWideChar, okWord);
  Add(@WCHRPowSN_SN, stkPower, okWideChar, okWord, okWord);
  Add(@NNPowNN_NN, stkPower, okLongWord, okLongWord, okLongWord);
  Add(@NNPowLN_LN, stkPower, okLongWord, okQWord, okQWord);
  Add(@LNPowNN_LN, stkPower, okQWord, okLongWord, okQWord);
  Add(@NNPowTI_NI, stkPower, okLongWord, okShortInt, okLongInt);
  Add(@TIPowNN_NI, stkPower, okShortInt, okLongWord, okLongInt);
  Add(@NNPowSI_NI, stkPower, okLongWord, okSmallInt, okLongInt);
  Add(@SIPowNN_NI, stkPower, okSmallInt, okLongWord, okLongInt);
  Add(@NNPowNI_NI, stkPower, okLongWord, okLongInt, okLongInt);
  Add(@NIPowNN_NI, stkPower, okLongInt, okLongWord, okLongInt);
  Add(@NNPowLI_LI, stkPower, okLongWord, okInt64, okInt64);
  Add(@LIPowNN_LI, stkPower, okInt64, okLongWord, okInt64);
  Add(@NNPowS_S, stkPower, okLongWord, okSingle, okSingle);
  Add(@SPowNN_S, stkPower, okSingle, okLongWord, okSingle);
  Add(@NNPowD_D, stkPower, okLongWord, okDouble, okDouble);
  Add(@DPowNN_D, stkPower, okDouble, okLongWord, okDouble);
  Add(@NNPowC_C, stkPower, okLongWord, okCurrency, okCurrency);
  Add(@CPowNN_C, stkPower, okCurrency, okLongWord, okCurrency);
  Add(@NNPowCHR_NN, stkPower, okLongWord, okChar, okLongWord);
  Add(@CHRPowNN_NN, stkPower, okChar, okLongWord, okLongWord);
  Add(@NNPowWCHR_NN, stkPower, okLongWord, okWideChar, okLongWord);
  Add(@WCHRPowNN_NN, stkPower, okWideChar, okLongWord, okLongWord);
  Add(@LNPowLN_LN, stkPower, okQWord, okQWord, okQWord);
  Add(@LNPowTI_LI, stkPower, okQWord, okShortInt, okInt64);
  Add(@TIPowLN_LI, stkPower, okShortInt, okQWord, okInt64);
  Add(@LNPowSI_LI, stkPower, okQWord, okSmallInt, okInt64);
  Add(@SIPowLN_LI, stkPower, okSmallInt, okQWord, okInt64);
  Add(@LNPowNI_LI, stkPower, okQWord, okLongInt, okInt64);
  Add(@NIPowLN_LI, stkPower, okLongInt, okQWord, okInt64);
  Add(@LNPowLI_LI, stkPower, okQWord, okInt64, okInt64);
  Add(@LIPowLN_LI, stkPower, okInt64, okQWord, okInt64);
  Add(@LNPowS_S, stkPower, okQWord, okSingle, okSingle);
  Add(@SPowLN_S, stkPower, okSingle, okQWord, okSingle);
  Add(@LNPowD_D, stkPower, okQWord, okDouble, okDouble);
  Add(@DPowLN_D, stkPower, okDouble, okQWord, okDouble);
  Add(@LNPowC_C, stkPower, okQWord, okCurrency, okCurrency);
  Add(@CPowLN_C, stkPower, okCurrency, okQWord, okCurrency);
  Add(@LNPowCHR_LN, stkPower, okQWord, okChar, okQWord);
  Add(@CHRPowLN_LN, stkPower, okChar, okQWord, okQWord);
  Add(@LNPowWCHR_LN, stkPower, okQWord, okWideChar, okQWord);
  Add(@WCHRPowLN_LN, stkPower, okWideChar, okQWord, okQWord);
  Add(@TIPowTI_TI, stkPower, okShortInt, okShortInt, okShortInt);
  Add(@TIPowSI_LI, stkPower, okShortInt, okSmallInt, okInt64);
  Add(@SIPowTI_LI, stkPower, okSmallInt, okShortInt, okInt64);
  Add(@TIPowNI_LI, stkPower, okShortInt, okLongInt, okInt64);
  Add(@NIPowTI_LI, stkPower, okLongInt, okShortInt, okInt64);
  Add(@TIPowLI_LI, stkPower, okShortInt, okInt64, okInt64);
  Add(@LIPowTI_LI, stkPower, okInt64, okShortInt, okInt64);
  Add(@TIPowS_S, stkPower, okShortInt, okSingle, okSingle);
  Add(@SPowTI_S, stkPower, okSingle, okShortInt, okSingle);
  Add(@TIPowD_D, stkPower, okShortInt, okDouble, okDouble);
  Add(@DPowTI_D, stkPower, okDouble, okShortInt, okDouble);
  Add(@TIPowC_C, stkPower, okShortInt, okCurrency, okCurrency);
  Add(@CPowTI_C, stkPower, okCurrency, okShortInt, okCurrency);
  Add(@TIPowCHR_TI, stkPower, okShortInt, okChar, okShortInt);
  Add(@CHRPowTI_TI, stkPower, okChar, okShortInt, okShortInt);
  Add(@TIPowWCHR_SI, stkPower, okShortInt, okWideChar, okSmallInt);
  Add(@WCHRPowTI_SI, stkPower, okWideChar, okShortInt, okSmallInt);
  Add(@SIPowSI_SI, stkPower, okSmallInt, okSmallInt, okSmallInt);
  Add(@SIPowNI_LI, stkPower, okSmallInt, okLongInt, okInt64);
  Add(@NIPowSI_LI, stkPower, okLongInt, okSmallInt, okInt64);
  Add(@SIPowLI_LI, stkPower, okSmallInt, okInt64, okInt64);
  Add(@LIPowSI_LI, stkPower, okInt64, okSmallInt, okInt64);
  Add(@SIPowS_S, stkPower, okSmallInt, okSingle, okSingle);
  Add(@SPowSI_S, stkPower, okSingle, okSmallInt, okSingle);
  Add(@SIPowD_D, stkPower, okSmallInt, okDouble, okDouble);
  Add(@DPowSI_D, stkPower, okDouble, okSmallInt, okDouble);
  Add(@SIPowC_C, stkPower, okSmallInt, okCurrency, okCurrency);
  Add(@CPowSI_C, stkPower, okCurrency, okSmallInt, okCurrency);
  Add(@SIPowCHR_SI, stkPower, okSmallInt, okChar, okSmallInt);
  Add(@CHRPowSI_SI, stkPower, okChar, okSmallInt, okSmallInt);
  Add(@SIPowWCHR_SI, stkPower, okSmallInt, okWideChar, okSmallInt);
  Add(@WCHRPowSI_SI, stkPower, okWideChar, okSmallInt, okSmallInt);
  Add(@NIPowNI_NI, stkPower, okLongInt, okLongInt, okLongInt);
  Add(@NIPowLI_LI, stkPower, okLongInt, okInt64, okInt64);
  Add(@LIPowNI_LI, stkPower, okInt64, okLongInt, okInt64);
  Add(@NIPowS_S, stkPower, okLongInt, okSingle, okSingle);
  Add(@SPowNI_S, stkPower, okSingle, okLongInt, okSingle);
  Add(@NIPowD_D, stkPower, okLongInt, okDouble, okDouble);
  Add(@DPowNI_D, stkPower, okDouble, okLongInt, okDouble);
  Add(@NIPowC_C, stkPower, okLongInt, okCurrency, okCurrency);
  Add(@CPowNI_C, stkPower, okCurrency, okLongInt, okCurrency);
  Add(@NIPowCHR_NI, stkPower, okLongInt, okChar, okLongInt);
  Add(@CHRPowNI_NI, stkPower, okChar, okLongInt, okLongInt);
  Add(@NIPowWCHR_NI, stkPower, okLongInt, okWideChar, okLongInt);
  Add(@WCHRPowNI_NI, stkPower, okWideChar, okLongInt, okLongInt);
  Add(@LIPowLI_LI, stkPower, okInt64, okInt64, okInt64);
  Add(@LIPowS_S, stkPower, okInt64, okSingle, okSingle);
  Add(@SPowLI_S, stkPower, okSingle, okInt64, okSingle);
  Add(@LIPowD_D, stkPower, okInt64, okDouble, okDouble);
  Add(@DPowLI_D, stkPower, okDouble, okInt64, okDouble);
  Add(@LIPowC_C, stkPower, okInt64, okCurrency, okCurrency);
  Add(@CPowLI_C, stkPower, okCurrency, okInt64, okCurrency);
  Add(@LIPowCHR_LI, stkPower, okInt64, okChar, okInt64);
  Add(@CHRPowLI_LI, stkPower, okChar, okInt64, okInt64);
  Add(@LIPowWCHR_LI, stkPower, okInt64, okWideChar, okInt64);
  Add(@WCHRPowLI_LI, stkPower, okWideChar, okInt64, okInt64);
  Add(@SPowS_S, stkPower, okSingle, okSingle, okSingle);
  Add(@SPowD_D, stkPower, okSingle, okDouble, okDouble);
  Add(@DPowS_D, stkPower, okDouble, okSingle, okDouble);
  Add(@SPowC_C, stkPower, okSingle, okCurrency, okCurrency);
  Add(@CPowS_C, stkPower, okCurrency, okSingle, okCurrency);
  Add(@SPowCHR_S, stkPower, okSingle, okChar, okSingle);
  Add(@CHRPowS_S, stkPower, okChar, okSingle, okSingle);
  Add(@SPowWCHR_S, stkPower, okSingle, okWideChar, okSingle);
  Add(@WCHRPowS_S, stkPower, okWideChar, okSingle, okSingle);
  Add(@DPowD_D, stkPower, okDouble, okDouble, okDouble);
  Add(@DPowC_D, stkPower, okDouble, okCurrency, okDouble);
  Add(@CPowD_D, stkPower, okCurrency, okDouble, okDouble);
  Add(@DPowCHR_D, stkPower, okDouble, okChar, okDouble);
  Add(@CHRPowD_D, stkPower, okChar, okDouble, okDouble);
  Add(@DPowWCHR_D, stkPower, okDouble, okWideChar, okDouble);
  Add(@WCHRPowD_D, stkPower, okWideChar, okDouble, okDouble);
  Add(@CPowC_C, stkPower, okCurrency, okCurrency, okCurrency);
  Add(@CPowCHR_C, stkPower, okCurrency, okChar, okCurrency);
  Add(@CHRPowC_C, stkPower, okChar, okCurrency, okCurrency);
  Add(@CPowWCHR_C, stkPower, okCurrency, okWideChar, okCurrency);
  Add(@WCHRPowC_C, stkPower, okWideChar, okCurrency, okCurrency);
  // x div y
  Add(@TNDivITN_TN, stkDivI, okByte, okByte, okByte);
  Add(@TNDivISN_SN, stkDivI, okByte, okWord, okWord);
  Add(@SNDivITN_SN, stkDivI, okWord, okByte, okWord);
  Add(@TNDivINN_NN, stkDivI, okByte, okLongWord, okLongWord);
  Add(@NNDivITN_NN, stkDivI, okLongWord, okByte, okLongWord);
  Add(@TNDivILN_LN, stkDivI, okByte, okQWord, okQWord);
  Add(@LNDivITN_LN, stkDivI, okQWord, okByte, okQWord);
  Add(@TNDivITI_NI, stkDivI, okByte, okShortInt, okLongInt);
  Add(@TIDivITN_NI, stkDivI, okShortInt, okByte, okLongInt);
  Add(@TNDivISI_NI, stkDivI, okByte, okSmallInt, okLongInt);
  Add(@SIDivITN_NI, stkDivI, okSmallInt, okByte, okLongInt);
  Add(@TNDivINI_NI, stkDivI, okByte, okLongInt, okLongInt);
  Add(@NIDivITN_NI, stkDivI, okLongInt, okByte, okLongInt);
  Add(@TNDivILI_LI, stkDivI, okByte, okInt64, okInt64);
  Add(@LIDivITN_LI, stkDivI, okInt64, okByte, okInt64);
  Add(@TNDivIS_S, stkDivI, okByte, okSingle, okSingle);
  Add(@SDivITN_S, stkDivI, okSingle, okByte, okSingle);
  Add(@TNDivID_D, stkDivI, okByte, okDouble, okDouble);
  Add(@DDivITN_D, stkDivI, okDouble, okByte, okDouble);
  Add(@TNDivIC_C, stkDivI, okByte, okCurrency, okCurrency);
  Add(@CDivITN_C, stkDivI, okCurrency, okByte, okCurrency);
  Add(@TNDivICHR_TN, stkDivI, okByte, okChar, okByte);
  Add(@CHRDivITN_TN, stkDivI, okChar, okByte, okByte);
  Add(@TNDivIWCHR_SN, stkDivI, okByte, okWideChar, okWord);
  Add(@WCHRDivITN_SN, stkDivI, okWideChar, okByte, okWord);
  Add(@SNDivISN_SN, stkDivI, okWord, okWord, okWord);
  Add(@SNDivINN_NN, stkDivI, okWord, okLongWord, okLongWord);
  Add(@NNDivISN_NN, stkDivI, okLongWord, okWord, okLongWord);
  Add(@SNDivILN_LN, stkDivI, okWord, okQWord, okQWord);
  Add(@LNDivISN_LN, stkDivI, okQWord, okWord, okQWord);
  Add(@SNDivITI_NI, stkDivI, okWord, okShortInt, okLongInt);
  Add(@TIDivISN_NI, stkDivI, okShortInt, okWord, okLongInt);
  Add(@SNDivISI_NI, stkDivI, okWord, okSmallInt, okLongInt);
  Add(@SIDivISN_NI, stkDivI, okSmallInt, okWord, okLongInt);
  Add(@SNDivINI_NI, stkDivI, okWord, okLongInt, okLongInt);
  Add(@NIDivISN_NI, stkDivI, okLongInt, okWord, okLongInt);
  Add(@SNDivILI_LI, stkDivI, okWord, okInt64, okInt64);
  Add(@LIDivISN_LI, stkDivI, okInt64, okWord, okInt64);
  Add(@SNDivIS_S, stkDivI, okWord, okSingle, okSingle);
  Add(@SDivISN_S, stkDivI, okSingle, okWord, okSingle);
  Add(@SNDivID_D, stkDivI, okWord, okDouble, okDouble);
  Add(@DDivISN_D, stkDivI, okDouble, okWord, okDouble);
  Add(@SNDivIC_C, stkDivI, okWord, okCurrency, okCurrency);
  Add(@CDivISN_C, stkDivI, okCurrency, okWord, okCurrency);
  Add(@SNDivICHR_SN, stkDivI, okWord, okChar, okWord);
  Add(@CHRDivISN_SN, stkDivI, okChar, okWord, okWord);
  Add(@SNDivIWCHR_SN, stkDivI, okWord, okWideChar, okWord);
  Add(@WCHRDivISN_SN, stkDivI, okWideChar, okWord, okWord);
  Add(@NNDivINN_NN, stkDivI, okLongWord, okLongWord, okLongWord);
  Add(@NNDivILN_LN, stkDivI, okLongWord, okQWord, okQWord);
  Add(@LNDivINN_LN, stkDivI, okQWord, okLongWord, okQWord);
  Add(@NNDivITI_NI, stkDivI, okLongWord, okShortInt, okLongInt);
  Add(@TIDivINN_NI, stkDivI, okShortInt, okLongWord, okLongInt);
  Add(@NNDivISI_NI, stkDivI, okLongWord, okSmallInt, okLongInt);
  Add(@SIDivINN_NI, stkDivI, okSmallInt, okLongWord, okLongInt);
  Add(@NNDivINI_NI, stkDivI, okLongWord, okLongInt, okLongInt);
  Add(@NIDivINN_NI, stkDivI, okLongInt, okLongWord, okLongInt);
  Add(@NNDivILI_LI, stkDivI, okLongWord, okInt64, okInt64);
  Add(@LIDivINN_LI, stkDivI, okInt64, okLongWord, okInt64);
  Add(@NNDivIS_S, stkDivI, okLongWord, okSingle, okSingle);
  Add(@SDivINN_S, stkDivI, okSingle, okLongWord, okSingle);
  Add(@NNDivID_D, stkDivI, okLongWord, okDouble, okDouble);
  Add(@DDivINN_D, stkDivI, okDouble, okLongWord, okDouble);
  Add(@NNDivIC_C, stkDivI, okLongWord, okCurrency, okCurrency);
  Add(@CDivINN_C, stkDivI, okCurrency, okLongWord, okCurrency);
  Add(@NNDivICHR_NN, stkDivI, okLongWord, okChar, okLongWord);
  Add(@CHRDivINN_NN, stkDivI, okChar, okLongWord, okLongWord);
  Add(@NNDivIWCHR_NN, stkDivI, okLongWord, okWideChar, okLongWord);
  Add(@WCHRDivINN_NN, stkDivI, okWideChar, okLongWord, okLongWord);
  Add(@LNDivILN_LN, stkDivI, okQWord, okQWord, okQWord);
  Add(@LNDivITI_LI, stkDivI, okQWord, okShortInt, okQWord);
  Add(@TIDivILN_LI, stkDivI, okShortInt, okQWord, okQWord);
  Add(@LNDivISI_LI, stkDivI, okQWord, okSmallInt, okQWord);
  Add(@SIDivILN_LI, stkDivI, okSmallInt, okQWord, okQWord);
  Add(@LNDivINI_LI, stkDivI, okQWord, okLongInt, okQWord);
  Add(@NIDivILN_LI, stkDivI, okLongInt, okQWord, okQWord);
  Add(@LNDivILI_LI, stkDivI, okQWord, okInt64, okQWord);
  Add(@LIDivILN_LI, stkDivI, okInt64, okQWord, okQWord);
  Add(@LNDivIS_S, stkDivI, okQWord, okSingle, okSingle);
  Add(@SDivILN_S, stkDivI, okSingle, okQWord, okSingle);
  Add(@LNDivID_D, stkDivI, okQWord, okDouble, okDouble);
  Add(@DDivILN_D, stkDivI, okDouble, okQWord, okDouble);
  Add(@LNDivIC_C, stkDivI, okQWord, okCurrency, okCurrency);
  Add(@CDivILN_C, stkDivI, okCurrency, okQWord, okCurrency);
  Add(@LNDivICHR_LN, stkDivI, okQWord, okChar, okQWord);
  Add(@CHRDivILN_LN, stkDivI, okChar, okQWord, okQWord);
  Add(@LNDivIWCHR_LN, stkDivI, okQWord, okWideChar, okQWord);
  Add(@WCHRDivILN_LN, stkDivI, okWideChar, okQWord, okQWord);
  Add(@TIDivITI_TI, stkDivI, okShortInt, okShortInt, okShortInt);
  Add(@TIDivISI_LI, stkDivI, okShortInt, okSmallInt, okInt64);
  Add(@SIDivITI_LI, stkDivI, okSmallInt, okShortInt, okInt64);
  Add(@TIDivINI_LI, stkDivI, okShortInt, okLongInt, okInt64);
  Add(@NIDivITI_LI, stkDivI, okLongInt, okShortInt, okInt64);
  Add(@TIDivILI_LI, stkDivI, okShortInt, okInt64, okInt64);
  Add(@LIDivITI_LI, stkDivI, okInt64, okShortInt, okInt64);
  Add(@TIDivIS_S, stkDivI, okShortInt, okSingle, okSingle);
  Add(@SDivITI_S, stkDivI, okSingle, okShortInt, okSingle);
  Add(@TIDivID_D, stkDivI, okShortInt, okDouble, okDouble);
  Add(@DDivITI_D, stkDivI, okDouble, okShortInt, okDouble);
  Add(@TIDivIC_C, stkDivI, okShortInt, okCurrency, okCurrency);
  Add(@CDivITI_C, stkDivI, okCurrency, okShortInt, okCurrency);
  Add(@TIDivICHR_TI, stkDivI, okShortInt, okChar, okShortInt);
  Add(@CHRDivITI_TI, stkDivI, okChar, okShortInt, okShortInt);
  Add(@TIDivIWCHR_SI, stkDivI, okShortInt, okWideChar, okSmallInt);
  Add(@WCHRDivITI_SI, stkDivI, okWideChar, okShortInt, okSmallInt);
  Add(@SIDivISI_SI, stkDivI, okSmallInt, okSmallInt, okSmallInt);
  Add(@SIDivINI_LI, stkDivI, okSmallInt, okLongInt, okInt64);
  Add(@NIDivISI_LI, stkDivI, okLongInt, okSmallInt, okInt64);
  Add(@SIDivILI_LI, stkDivI, okSmallInt, okInt64, okInt64);
  Add(@LIDivISI_LI, stkDivI, okInt64, okSmallInt, okInt64);
  Add(@SIDivIS_S, stkDivI, okSmallInt, okSingle, okSingle);
  Add(@SDivISI_S, stkDivI, okSingle, okSmallInt, okSingle);
  Add(@SIDivID_D, stkDivI, okSmallInt, okDouble, okDouble);
  Add(@DDivISI_D, stkDivI, okDouble, okSmallInt, okDouble);
  Add(@SIDivIC_C, stkDivI, okSmallInt, okCurrency, okCurrency);
  Add(@CDivISI_C, stkDivI, okCurrency, okSmallInt, okCurrency);
  Add(@SIDivICHR_SI, stkDivI, okSmallInt, okChar, okSmallInt);
  Add(@CHRDivISI_SI, stkDivI, okChar, okSmallInt, okSmallInt);
  Add(@SIDivIWCHR_SI, stkDivI, okSmallInt, okWideChar, okSmallInt);
  Add(@WCHRDivISI_SI, stkDivI, okWideChar, okSmallInt, okSmallInt);
  Add(@NIDivINI_NI, stkDivI, okLongInt, okLongInt, okLongInt);
  Add(@NIDivILI_LI, stkDivI, okLongInt, okInt64, okInt64);
  Add(@LIDivINI_LI, stkDivI, okInt64, okLongInt, okInt64);
  Add(@NIDivIS_S, stkDivI, okLongInt, okSingle, okSingle);
  Add(@SDivINI_S, stkDivI, okSingle, okLongInt, okSingle);
  Add(@NIDivID_D, stkDivI, okLongInt, okDouble, okDouble);
  Add(@DDivINI_D, stkDivI, okDouble, okLongInt, okDouble);
  Add(@NIDivIC_C, stkDivI, okLongInt, okCurrency, okCurrency);
  Add(@CDivINI_C, stkDivI, okCurrency, okLongInt, okCurrency);
  Add(@NIDivICHR_NI, stkDivI, okLongInt, okChar, okLongInt);
  Add(@CHRDivINI_NI, stkDivI, okChar, okLongInt, okLongInt);
  Add(@NIDivIWCHR_NI, stkDivI, okLongInt, okWideChar, okLongInt);
  Add(@WCHRDivINI_NI, stkDivI, okWideChar, okLongInt, okLongInt);
  Add(@LIDivILI_LI, stkDivI, okInt64, okInt64, okInt64);
  Add(@LIDivIS_S, stkDivI, okInt64, okSingle, okSingle);
  Add(@SDivILI_S, stkDivI, okSingle, okInt64, okSingle);
  Add(@LIDivID_D, stkDivI, okInt64, okDouble, okDouble);
  Add(@DDivILI_D, stkDivI, okDouble, okInt64, okDouble);
  Add(@LIDivIC_C, stkDivI, okInt64, okCurrency, okCurrency);
  Add(@CDivILI_C, stkDivI, okCurrency, okInt64, okCurrency);
  Add(@LIDivICHR_LI, stkDivI, okInt64, okChar, okInt64);
  Add(@CHRDivILI_LI, stkDivI, okChar, okInt64, okInt64);
  Add(@LIDivIWCHR_LI, stkDivI, okInt64, okWideChar, okInt64);
  Add(@WCHRDivILI_LI, stkDivI, okWideChar, okInt64, okInt64);
  Add(@SDivIS_S, stkDivI, okSingle, okSingle, okSingle);
  Add(@SDivID_D, stkDivI, okSingle, okDouble, okDouble);
  Add(@DDivIS_D, stkDivI, okDouble, okSingle, okDouble);
  Add(@SDivIC_C, stkDivI, okSingle, okCurrency, okCurrency);
  Add(@CDivIS_C, stkDivI, okCurrency, okSingle, okCurrency);
  Add(@SDivICHR_S, stkDivI, okSingle, okChar, okSingle);
  Add(@CHRDivIS_S, stkDivI, okChar, okSingle, okSingle);
  Add(@SDivIWCHR_S, stkDivI, okSingle, okWideChar, okSingle);
  Add(@WCHRDivIS_S, stkDivI, okWideChar, okSingle, okSingle);
  Add(@DDivID_D, stkDivI, okDouble, okDouble, okDouble);
  Add(@DDivIC_D, stkDivI, okDouble, okCurrency, okDouble);
  Add(@CDivID_D, stkDivI, okCurrency, okDouble, okDouble);
  Add(@DDivICHR_D, stkDivI, okDouble, okChar, okDouble);
  Add(@CHRDivID_D, stkDivI, okChar, okDouble, okDouble);
  Add(@DDivIWCHR_D, stkDivI, okDouble, okWideChar, okDouble);
  Add(@WCHRDivID_D, stkDivI, okWideChar, okDouble, okDouble);
  Add(@CDivIC_C, stkDivI, okCurrency, okCurrency, okCurrency);
  Add(@CDivICHR_C, stkDivI, okCurrency, okChar, okCurrency);
  Add(@CHRDivIC_C, stkDivI, okChar, okCurrency, okCurrency);
  Add(@CDivIWCHR_C, stkDivI, okCurrency, okWideChar, okCurrency);
  Add(@WCHRDivIC_C, stkDivI, okWideChar, okCurrency, okCurrency);
  // x / y
  Add(@TNDivRTN_D, stkDivR, okByte, okByte, okDouble);
  Add(@TNDivRSN_D, stkDivR, okByte, okWord, okDouble);
  Add(@SNDivRTN_D, stkDivR, okWord, okByte, okDouble);
  Add(@TNDivRNN_D, stkDivR, okByte, okLongWord, okDouble);
  Add(@NNDivRTN_D, stkDivR, okLongWord, okByte, okDouble);
  Add(@TNDivRLN_D, stkDivR, okByte, okQWord, okDouble);
  Add(@LNDivRTN_D, stkDivR, okQWord, okByte, okDouble);
  Add(@TNDivRTI_D, stkDivR, okByte, okShortInt, okDouble);
  Add(@TIDivRTN_D, stkDivR, okShortInt, okByte, okDouble);
  Add(@TNDivRSI_D, stkDivR, okByte, okSmallInt, okDouble);
  Add(@SIDivRTN_D, stkDivR, okSmallInt, okByte, okDouble);
  Add(@TNDivRNI_D, stkDivR, okByte, okLongInt, okDouble);
  Add(@NIDivRTN_D, stkDivR, okLongInt, okByte, okDouble);
  Add(@TNDivRLI_D, stkDivR, okByte, okInt64, okDouble);
  Add(@LIDivRTN_D, stkDivR, okInt64, okByte, okDouble);
  Add(@TNDivRS_S, stkDivR, okByte, okSingle, okSingle);
  Add(@SDivRTN_S, stkDivR, okSingle, okByte, okSingle);
  Add(@TNDivRD_D, stkDivR, okByte, okDouble, okDouble);
  Add(@DDivRTN_D, stkDivR, okDouble, okByte, okDouble);
  Add(@TNDivRC_C, stkDivR, okByte, okCurrency, okCurrency);
  Add(@CDivRTN_C, stkDivR, okCurrency, okByte, okCurrency);
  Add(@TNDivRCHR_D, stkDivR, okByte, okChar, okDouble);
  Add(@CHRDivRTN_D, stkDivR, okChar, okByte, okDouble);
  Add(@TNDivRWCHR_D, stkDivR, okByte, okWideChar, okDouble);
  Add(@WCHRDivRTN_D, stkDivR, okWideChar, okByte, okDouble);
  Add(@SNDivRSN_D, stkDivR, okWord, okWord, okDouble);
  Add(@SNDivRNN_D, stkDivR, okWord, okLongWord, okDouble);
  Add(@NNDivRSN_D, stkDivR, okLongWord, okWord, okDouble);
  Add(@SNDivRLN_D, stkDivR, okWord, okQWord, okDouble);
  Add(@LNDivRSN_D, stkDivR, okQWord, okWord, okDouble);
  Add(@SNDivRTI_D, stkDivR, okWord, okShortInt, okDouble);
  Add(@TIDivRSN_D, stkDivR, okShortInt, okWord, okDouble);
  Add(@SNDivRSI_D, stkDivR, okWord, okSmallInt, okDouble);
  Add(@SIDivRSN_D, stkDivR, okSmallInt, okWord, okDouble);
  Add(@SNDivRNI_D, stkDivR, okWord, okLongInt, okDouble);
  Add(@NIDivRSN_D, stkDivR, okLongInt, okWord, okDouble);
  Add(@SNDivRLI_D, stkDivR, okWord, okInt64, okDouble);
  Add(@LIDivRSN_D, stkDivR, okInt64, okWord, okDouble);
  Add(@SNDivRS_S, stkDivR, okWord, okSingle, okSingle);
  Add(@SDivRSN_S, stkDivR, okSingle, okWord, okSingle);
  Add(@SNDivRD_D, stkDivR, okWord, okDouble, okDouble);
  Add(@DDivRSN_D, stkDivR, okDouble, okWord, okDouble);
  Add(@SNDivRC_C, stkDivR, okWord, okCurrency, okCurrency);
  Add(@CDivRSN_C, stkDivR, okCurrency, okWord, okCurrency);
  Add(@SNDivRCHR_D, stkDivR, okWord, okChar, okDouble);
  Add(@CHRDivRSN_D, stkDivR, okChar, okWord, okDouble);
  Add(@SNDivRWCHR_D, stkDivR, okWord, okWideChar, okDouble);
  Add(@WCHRDivRSN_D, stkDivR, okWideChar, okWord, okDouble);
  Add(@NNDivRNN_D, stkDivR, okLongWord, okLongWord, okDouble);
  Add(@NNDivRLN_D, stkDivR, okLongWord, okQWord, okDouble);
  Add(@LNDivRNN_D, stkDivR, okQWord, okLongWord, okDouble);
  Add(@NNDivRTI_D, stkDivR, okLongWord, okShortInt, okDouble);
  Add(@TIDivRNN_D, stkDivR, okShortInt, okLongWord, okDouble);
  Add(@NNDivRSI_D, stkDivR, okLongWord, okSmallInt, okDouble);
  Add(@SIDivRNN_D, stkDivR, okSmallInt, okLongWord, okDouble);
  Add(@NNDivRNI_D, stkDivR, okLongWord, okLongInt, okDouble);
  Add(@NIDivRNN_D, stkDivR, okLongInt, okLongWord, okDouble);
  Add(@NNDivRLI_D, stkDivR, okLongWord, okInt64, okDouble);
  Add(@LIDivRNN_D, stkDivR, okInt64, okLongWord, okDouble);
  Add(@NNDivRS_S, stkDivR, okLongWord, okSingle, okSingle);
  Add(@SDivRNN_S, stkDivR, okSingle, okLongWord, okSingle);
  Add(@NNDivRD_D, stkDivR, okLongWord, okDouble, okDouble);
  Add(@DDivRNN_D, stkDivR, okDouble, okLongWord, okDouble);
  Add(@NNDivRC_C, stkDivR, okLongWord, okCurrency, okCurrency);
  Add(@CDivRNN_C, stkDivR, okCurrency, okLongWord, okCurrency);
  Add(@NNDivRCHR_D, stkDivR, okLongWord, okChar, okDouble);
  Add(@CHRDivRNN_D, stkDivR, okChar, okLongWord, okDouble);
  Add(@NNDivRWCHR_D, stkDivR, okLongWord, okWideChar, okDouble);
  Add(@WCHRDivRNN_D, stkDivR, okWideChar, okLongWord, okDouble);
  Add(@LNDivRLN_D, stkDivR, okQWord, okQWord, okDouble);
  Add(@LNDivRTI_D, stkDivR, okQWord, okShortInt, okDouble);
  Add(@TIDivRLN_D, stkDivR, okShortInt, okQWord, okDouble);
  Add(@LNDivRSI_D, stkDivR, okQWord, okSmallInt, okDouble);
  Add(@SIDivRLN_D, stkDivR, okSmallInt, okQWord, okDouble);
  Add(@LNDivRNI_D, stkDivR, okQWord, okLongInt, okDouble);
  Add(@NIDivRLN_D, stkDivR, okLongInt, okQWord, okDouble);
  Add(@LNDivRLI_D, stkDivR, okQWord, okInt64, okDouble);
  Add(@LIDivRLN_D, stkDivR, okInt64, okQWord, okDouble);
  Add(@LNDivRS_S, stkDivR, okQWord, okSingle, okSingle);
  Add(@SDivRLN_S, stkDivR, okSingle, okQWord, okSingle);
  Add(@LNDivRD_D, stkDivR, okQWord, okDouble, okDouble);
  Add(@DDivRLN_D, stkDivR, okDouble, okQWord, okDouble);
  Add(@LNDivRC_C, stkDivR, okQWord, okCurrency, okCurrency);
  Add(@CDivRLN_C, stkDivR, okCurrency, okQWord, okCurrency);
  Add(@LNDivRCHR_D, stkDivR, okQWord, okChar, okDouble);
  Add(@CHRDivRLN_D, stkDivR, okChar, okQWord, okDouble);
  Add(@LNDivRWCHR_D, stkDivR, okQWord, okWideChar, okDouble);
  Add(@WCHRDivRLN_D, stkDivR, okWideChar, okQWord, okDouble);
  Add(@TIDivRTI_D, stkDivR, okShortInt, okShortInt, okDouble);
  Add(@TIDivRSI_D, stkDivR, okShortInt, okSmallInt, okDouble);
  Add(@SIDivRTI_D, stkDivR, okSmallInt, okShortInt, okDouble);
  Add(@TIDivRNI_D, stkDivR, okShortInt, okLongInt, okDouble);
  Add(@NIDivRTI_D, stkDivR, okLongInt, okShortInt, okDouble);
  Add(@TIDivRLI_D, stkDivR, okShortInt, okInt64, okDouble);
  Add(@LIDivRTI_D, stkDivR, okInt64, okShortInt, okDouble);
  Add(@TIDivRS_S, stkDivR, okShortInt, okSingle, okSingle);
  Add(@SDivRTI_S, stkDivR, okSingle, okShortInt, okSingle);
  Add(@TIDivRD_D, stkDivR, okShortInt, okDouble, okDouble);
  Add(@DDivRTI_D, stkDivR, okDouble, okShortInt, okDouble);
  Add(@TIDivRC_C, stkDivR, okShortInt, okCurrency, okCurrency);
  Add(@CDivRTI_C, stkDivR, okCurrency, okShortInt, okCurrency);
  Add(@TIDivRCHR_D, stkDivR, okShortInt, okChar, okDouble);
  Add(@CHRDivRTI_D, stkDivR, okChar, okShortInt, okDouble);
  Add(@TIDivRWCHR_D, stkDivR, okShortInt, okWideChar, okDouble);
  Add(@WCHRDivRTI_D, stkDivR, okWideChar, okShortInt, okDouble);
  Add(@SIDivRSI_D, stkDivR, okSmallInt, okSmallInt, okDouble);
  Add(@SIDivRNI_D, stkDivR, okSmallInt, okLongInt, okDouble);
  Add(@NIDivRSI_D, stkDivR, okLongInt, okSmallInt, okDouble);
  Add(@SIDivRLI_D, stkDivR, okSmallInt, okInt64, okDouble);
  Add(@LIDivRSI_D, stkDivR, okInt64, okSmallInt, okDouble);
  Add(@SIDivRS_S, stkDivR, okSmallInt, okSingle, okSingle);
  Add(@SDivRSI_S, stkDivR, okSingle, okSmallInt, okSingle);
  Add(@SIDivRD_D, stkDivR, okSmallInt, okDouble, okDouble);
  Add(@DDivRSI_D, stkDivR, okDouble, okSmallInt, okDouble);
  Add(@SIDivRC_C, stkDivR, okSmallInt, okCurrency, okCurrency);
  Add(@CDivRSI_C, stkDivR, okCurrency, okSmallInt, okCurrency);
  Add(@SIDivRCHR_D, stkDivR, okSmallInt, okChar, okDouble);
  Add(@CHRDivRSI_D, stkDivR, okChar, okSmallInt, okDouble);
  Add(@SIDivRWCHR_D, stkDivR, okSmallInt, okWideChar, okDouble);
  Add(@WCHRDivRSI_D, stkDivR, okWideChar, okSmallInt, okDouble);
  Add(@NIDivRNI_D, stkDivR, okLongInt, okLongInt, okDouble);
  Add(@NIDivRLI_D, stkDivR, okLongInt, okInt64, okDouble);
  Add(@LIDivRNI_D, stkDivR, okInt64, okLongInt, okDouble);
  Add(@NIDivRS_S, stkDivR, okLongInt, okSingle, okSingle);
  Add(@SDivRNI_S, stkDivR, okSingle, okLongInt, okSingle);
  Add(@NIDivRD_D, stkDivR, okLongInt, okDouble, okDouble);
  Add(@DDivRNI_D, stkDivR, okDouble, okLongInt, okDouble);
  Add(@NIDivRC_C, stkDivR, okLongInt, okCurrency, okCurrency);
  Add(@CDivRNI_C, stkDivR, okCurrency, okLongInt, okCurrency);
  Add(@NIDivRCHR_D, stkDivR, okLongInt, okChar, okDouble);
  Add(@CHRDivRNI_D, stkDivR, okChar, okLongInt, okDouble);
  Add(@NIDivRWCHR_D, stkDivR, okLongInt, okWideChar, okDouble);
  Add(@WCHRDivRNI_D, stkDivR, okWideChar, okLongInt, okDouble);
  Add(@LIDivRLI_D, stkDivR, okInt64, okInt64, okDouble);
  Add(@LIDivRS_S, stkDivR, okInt64, okSingle, okSingle);
  Add(@SDivRLI_S, stkDivR, okSingle, okInt64, okSingle);
  Add(@LIDivRD_D, stkDivR, okInt64, okDouble, okDouble);
  Add(@DDivRLI_D, stkDivR, okDouble, okInt64, okDouble);
  Add(@LIDivRC_C, stkDivR, okInt64, okCurrency, okCurrency);
  Add(@CDivRLI_C, stkDivR, okCurrency, okInt64, okCurrency);
  Add(@LIDivRCHR_D, stkDivR, okInt64, okChar, okDouble);
  Add(@CHRDivRLI_D, stkDivR, okChar, okInt64, okDouble);
  Add(@LIDivRWCHR_D, stkDivR, okInt64, okWideChar, okDouble);
  Add(@WCHRDivRLI_D, stkDivR, okWideChar, okInt64, okDouble);
  Add(@SDivRS_S, stkDivR, okSingle, okSingle, okSingle);
  Add(@SDivRD_D, stkDivR, okSingle, okDouble, okDouble);
  Add(@DDivRS_D, stkDivR, okDouble, okSingle, okDouble);
  Add(@SDivRC_C, stkDivR, okSingle, okCurrency, okCurrency);
  Add(@CDivRS_C, stkDivR, okCurrency, okSingle, okCurrency);
  Add(@SDivRCHR_S, stkDivR, okSingle, okChar, okSingle);
  Add(@CHRDivRS_S, stkDivR, okChar, okSingle, okSingle);
  Add(@SDivRWCHR_S, stkDivR, okSingle, okWideChar, okSingle);
  Add(@WCHRDivRS_S, stkDivR, okWideChar, okSingle, okSingle);
  Add(@DDivRD_D, stkDivR, okDouble, okDouble, okDouble);
  Add(@DDivRC_D, stkDivR, okDouble, okCurrency, okDouble);
  Add(@CDivRD_D, stkDivR, okCurrency, okDouble, okDouble);
  Add(@DDivRCHR_D, stkDivR, okDouble, okChar, okDouble);
  Add(@CHRDivRD_D, stkDivR, okChar, okDouble, okDouble);
  Add(@DDivRWCHR_D, stkDivR, okDouble, okWideChar, okDouble);
  Add(@WCHRDivRD_D, stkDivR, okWideChar, okDouble, okDouble);
  Add(@CDivRC_C, stkDivR, okCurrency, okCurrency, okCurrency);
  Add(@CDivRCHR_C, stkDivR, okCurrency, okChar, okCurrency);
  Add(@CHRDivRC_C, stkDivR, okChar, okCurrency, okCurrency);
  Add(@CDivRWCHR_C, stkDivR, okCurrency, okWideChar, okCurrency);
  Add(@WCHRDivRC_C, stkDivR, okWideChar, okCurrency, okCurrency);
  // x mod y
  Add(@TNModTN_TN, stkMod, okByte, okByte, okByte);
  Add(@TNModSN_SN, stkMod, okByte, okWord, okWord);
  Add(@SNModTN_SN, stkMod, okWord, okByte, okWord);
  Add(@TNModNN_NN, stkMod, okByte, okLongWord, okLongWord);
  Add(@NNModTN_NN, stkMod, okLongWord, okByte, okLongWord);
  Add(@TNModLN_LN, stkMod, okByte, okQWord, okQWord);
  Add(@LNModTN_LN, stkMod, okQWord, okByte, okQWord);
  Add(@TNModTI_NI, stkMod, okByte, okShortInt, okLongInt);
  Add(@TIModTN_NI, stkMod, okShortInt, okByte, okLongInt);
  Add(@TNModSI_NI, stkMod, okByte, okSmallInt, okLongInt);
  Add(@SIModTN_NI, stkMod, okSmallInt, okByte, okLongInt);
  Add(@TNModNI_NI, stkMod, okByte, okLongInt, okLongInt);
  Add(@NIModTN_NI, stkMod, okLongInt, okByte, okLongInt);
  Add(@TNModLI_LI, stkMod, okByte, okInt64, okInt64);
  Add(@LIModTN_LI, stkMod, okInt64, okByte, okInt64);
  Add(@TNModS_S, stkMod, okByte, okSingle, okSingle);
  Add(@SModTN_S, stkMod, okSingle, okByte, okSingle);
  Add(@TNModD_D, stkMod, okByte, okDouble, okDouble);
  Add(@DModTN_D, stkMod, okDouble, okByte, okDouble);
  Add(@TNModC_C, stkMod, okByte, okCurrency, okCurrency);
  Add(@CModTN_C, stkMod, okCurrency, okByte, okCurrency);
  Add(@TNModCHR_TN, stkMod, okByte, okChar, okByte);
  Add(@CHRModTN_TN, stkMod, okChar, okByte, okByte);
  Add(@TNModWCHR_SN, stkMod, okByte, okWideChar, okWord);
  Add(@WCHRModTN_SN, stkMod, okWideChar, okByte, okWord);
  Add(@SNModSN_SN, stkMod, okWord, okWord, okWord);
  Add(@SNModNN_NN, stkMod, okWord, okLongWord, okLongWord);
  Add(@NNModSN_NN, stkMod, okLongWord, okWord, okLongWord);
  Add(@SNModLN_LN, stkMod, okWord, okQWord, okQWord);
  Add(@LNModSN_LN, stkMod, okQWord, okWord, okQWord);
  Add(@SNModTI_NI, stkMod, okWord, okShortInt, okLongInt);
  Add(@TIModSN_NI, stkMod, okShortInt, okWord, okLongInt);
  Add(@SNModSI_NI, stkMod, okWord, okSmallInt, okLongInt);
  Add(@SIModSN_NI, stkMod, okSmallInt, okWord, okLongInt);
  Add(@SNModNI_NI, stkMod, okWord, okLongInt, okLongInt);
  Add(@NIModSN_NI, stkMod, okLongInt, okWord, okLongInt);
  Add(@SNModLI_LI, stkMod, okWord, okInt64, okInt64);
  Add(@LIModSN_LI, stkMod, okInt64, okWord, okInt64);
  Add(@SNModS_S, stkMod, okWord, okSingle, okSingle);
  Add(@SModSN_S, stkMod, okSingle, okWord, okSingle);
  Add(@SNModD_D, stkMod, okWord, okDouble, okDouble);
  Add(@DModSN_D, stkMod, okDouble, okWord, okDouble);
  Add(@SNModC_C, stkMod, okWord, okCurrency, okCurrency);
  Add(@CModSN_C, stkMod, okCurrency, okWord, okCurrency);
  Add(@SNModCHR_SN, stkMod, okWord, okChar, okWord);
  Add(@CHRModSN_SN, stkMod, okChar, okWord, okWord);
  Add(@SNModWCHR_SN, stkMod, okWord, okWideChar, okWord);
  Add(@WCHRModSN_SN, stkMod, okWideChar, okWord, okWord);
  Add(@NNModNN_NN, stkMod, okLongWord, okLongWord, okLongWord);
  Add(@NNModLN_LN, stkMod, okLongWord, okQWord, okQWord);
  Add(@LNModNN_LN, stkMod, okQWord, okLongWord, okQWord);
  Add(@NNModTI_NI, stkMod, okLongWord, okShortInt, okLongInt);
  Add(@TIModNN_NI, stkMod, okShortInt, okLongWord, okLongInt);
  Add(@NNModSI_NI, stkMod, okLongWord, okSmallInt, okLongInt);
  Add(@SIModNN_NI, stkMod, okSmallInt, okLongWord, okLongInt);
  Add(@NNModNI_NI, stkMod, okLongWord, okLongInt, okLongInt);
  Add(@NIModNN_NI, stkMod, okLongInt, okLongWord, okLongInt);
  Add(@NNModLI_LI, stkMod, okLongWord, okInt64, okInt64);
  Add(@LIModNN_LI, stkMod, okInt64, okLongWord, okInt64);
  Add(@NNModS_S, stkMod, okLongWord, okSingle, okSingle);
  Add(@SModNN_S, stkMod, okSingle, okLongWord, okSingle);
  Add(@NNModD_D, stkMod, okLongWord, okDouble, okDouble);
  Add(@DModNN_D, stkMod, okDouble, okLongWord, okDouble);
  Add(@NNModC_C, stkMod, okLongWord, okCurrency, okCurrency);
  Add(@CModNN_C, stkMod, okCurrency, okLongWord, okCurrency);
  Add(@NNModCHR_NN, stkMod, okLongWord, okChar, okLongWord);
  Add(@CHRModNN_NN, stkMod, okChar, okLongWord, okLongWord);
  Add(@NNModWCHR_NN, stkMod, okLongWord, okWideChar, okLongWord);
  Add(@WCHRModNN_NN, stkMod, okWideChar, okLongWord, okLongWord);
  Add(@LNModLN_LN, stkMod, okQWord, okQWord, okQWord);
  Add(@LNModTI_LI, stkMod, okQWord, okShortInt, okQWord);
  Add(@TIModLN_LI, stkMod, okShortInt, okQWord, okQWord);
  Add(@LNModSI_LI, stkMod, okQWord, okSmallInt, okQWord);
  Add(@SIModLN_LI, stkMod, okSmallInt, okQWord, okQWord);
  Add(@LNModNI_LI, stkMod, okQWord, okLongInt, okQWord);
  Add(@NIModLN_LI, stkMod, okLongInt, okQWord, okQWord);
  Add(@LNModLI_LI, stkMod, okQWord, okInt64, okQWord);
  Add(@LIModLN_LI, stkMod, okInt64, okQWord, okQWord);
  Add(@LNModS_S, stkMod, okQWord, okSingle, okSingle);
  Add(@SModLN_S, stkMod, okSingle, okQWord, okSingle);
  Add(@LNModD_D, stkMod, okQWord, okDouble, okDouble);
  Add(@DModLN_D, stkMod, okDouble, okQWord, okDouble);
  Add(@LNModC_C, stkMod, okQWord, okCurrency, okCurrency);
  Add(@CModLN_C, stkMod, okCurrency, okQWord, okCurrency);
  Add(@LNModCHR_LN, stkMod, okQWord, okChar, okQWord);
  Add(@CHRModLN_LN, stkMod, okChar, okQWord, okQWord);
  Add(@LNModWCHR_LN, stkMod, okQWord, okWideChar, okQWord);
  Add(@WCHRModLN_LN, stkMod, okWideChar, okQWord, okQWord);
  Add(@TIModTI_TI, stkMod, okShortInt, okShortInt, okShortInt);
  Add(@TIModSI_LI, stkMod, okShortInt, okSmallInt, okInt64);
  Add(@SIModTI_LI, stkMod, okSmallInt, okShortInt, okInt64);
  Add(@TIModNI_LI, stkMod, okShortInt, okLongInt, okInt64);
  Add(@NIModTI_LI, stkMod, okLongInt, okShortInt, okInt64);
  Add(@TIModLI_LI, stkMod, okShortInt, okInt64, okInt64);
  Add(@LIModTI_LI, stkMod, okInt64, okShortInt, okInt64);
  Add(@TIModS_S, stkMod, okShortInt, okSingle, okSingle);
  Add(@SModTI_S, stkMod, okSingle, okShortInt, okSingle);
  Add(@TIModD_D, stkMod, okShortInt, okDouble, okDouble);
  Add(@DModTI_D, stkMod, okDouble, okShortInt, okDouble);
  Add(@TIModC_C, stkMod, okShortInt, okCurrency, okCurrency);
  Add(@CModTI_C, stkMod, okCurrency, okShortInt, okCurrency);
  Add(@TIModCHR_TI, stkMod, okShortInt, okChar, okShortInt);
  Add(@CHRModTI_TI, stkMod, okChar, okShortInt, okShortInt);
  Add(@TIModWCHR_SI, stkMod, okShortInt, okWideChar, okSmallInt);
  Add(@WCHRModTI_SI, stkMod, okWideChar, okShortInt, okSmallInt);
  Add(@SIModSI_SI, stkMod, okSmallInt, okSmallInt, okSmallInt);
  Add(@SIModNI_LI, stkMod, okSmallInt, okLongInt, okInt64);
  Add(@NIModSI_LI, stkMod, okLongInt, okSmallInt, okInt64);
  Add(@SIModLI_LI, stkMod, okSmallInt, okInt64, okInt64);
  Add(@LIModSI_LI, stkMod, okInt64, okSmallInt, okInt64);
  Add(@SIModS_S, stkMod, okSmallInt, okSingle, okSingle);
  Add(@SModSI_S, stkMod, okSingle, okSmallInt, okSingle);
  Add(@SIModD_D, stkMod, okSmallInt, okDouble, okDouble);
  Add(@DModSI_D, stkMod, okDouble, okSmallInt, okDouble);
  Add(@SIModC_C, stkMod, okSmallInt, okCurrency, okCurrency);
  Add(@CModSI_C, stkMod, okCurrency, okSmallInt, okCurrency);
  Add(@SIModCHR_SI, stkMod, okSmallInt, okChar, okSmallInt);
  Add(@CHRModSI_SI, stkMod, okChar, okSmallInt, okSmallInt);
  Add(@SIModWCHR_SI, stkMod, okSmallInt, okWideChar, okSmallInt);
  Add(@WCHRModSI_SI, stkMod, okWideChar, okSmallInt, okSmallInt);
  Add(@NIModNI_NI, stkMod, okLongInt, okLongInt, okLongInt);
  Add(@NIModLI_LI, stkMod, okLongInt, okInt64, okInt64);
  Add(@LIModNI_LI, stkMod, okInt64, okLongInt, okInt64);
  Add(@NIModS_S, stkMod, okLongInt, okSingle, okSingle);
  Add(@SModNI_S, stkMod, okSingle, okLongInt, okSingle);
  Add(@NIModD_D, stkMod, okLongInt, okDouble, okDouble);
  Add(@DModNI_D, stkMod, okDouble, okLongInt, okDouble);
  Add(@NIModC_C, stkMod, okLongInt, okCurrency, okCurrency);
  Add(@CModNI_C, stkMod, okCurrency, okLongInt, okCurrency);
  Add(@NIModCHR_NI, stkMod, okLongInt, okChar, okLongInt);
  Add(@CHRModNI_NI, stkMod, okChar, okLongInt, okLongInt);
  Add(@NIModWCHR_NI, stkMod, okLongInt, okWideChar, okLongInt);
  Add(@WCHRModNI_NI, stkMod, okWideChar, okLongInt, okLongInt);
  Add(@LIModLI_LI, stkMod, okInt64, okInt64, okInt64);
  Add(@LIModS_S, stkMod, okInt64, okSingle, okSingle);
  Add(@SModLI_S, stkMod, okSingle, okInt64, okSingle);
  Add(@LIModD_D, stkMod, okInt64, okDouble, okDouble);
  Add(@DModLI_D, stkMod, okDouble, okInt64, okDouble);
  Add(@LIModC_C, stkMod, okInt64, okCurrency, okCurrency);
  Add(@CModLI_C, stkMod, okCurrency, okInt64, okCurrency);
  Add(@LIModCHR_LI, stkMod, okInt64, okChar, okInt64);
  Add(@CHRModLI_LI, stkMod, okChar, okInt64, okInt64);
  Add(@LIModWCHR_LI, stkMod, okInt64, okWideChar, okInt64);
  Add(@WCHRModLI_LI, stkMod, okWideChar, okInt64, okInt64);
  Add(@SModS_S, stkMod, okSingle, okSingle, okSingle);
  Add(@SModD_D, stkMod, okSingle, okDouble, okDouble);
  Add(@DModS_D, stkMod, okDouble, okSingle, okDouble);
  Add(@SModC_C, stkMod, okSingle, okCurrency, okCurrency);
  Add(@CModS_C, stkMod, okCurrency, okSingle, okCurrency);
  Add(@SModCHR_S, stkMod, okSingle, okChar, okSingle);
  Add(@CHRModS_S, stkMod, okChar, okSingle, okSingle);
  Add(@SModWCHR_S, stkMod, okSingle, okWideChar, okSingle);
  Add(@WCHRModS_S, stkMod, okWideChar, okSingle, okSingle);
  Add(@DModD_D, stkMod, okDouble, okDouble, okDouble);
  Add(@DModC_D, stkMod, okDouble, okCurrency, okDouble);
  Add(@CModD_D, stkMod, okCurrency, okDouble, okDouble);
  Add(@DModCHR_D, stkMod, okDouble, okChar, okDouble);
  Add(@CHRModD_D, stkMod, okChar, okDouble, okDouble);
  Add(@DModWCHR_D, stkMod, okDouble, okWideChar, okDouble);
  Add(@WCHRModD_D, stkMod, okWideChar, okDouble, okDouble);
  Add(@CModC_C, stkMod, okCurrency, okCurrency, okCurrency);
  Add(@CModCHR_C, stkMod, okCurrency, okChar, okCurrency);
  Add(@CHRModC_C, stkMod, okChar, okCurrency, okCurrency);
  Add(@CModWCHR_C, stkMod, okCurrency, okWideChar, okCurrency);
  Add(@WCHRModC_C, stkMod, okWideChar, okCurrency, okCurrency);

  { Logical and bitwise operators }
  for LeftKind := Low(TTopazObjectKind) to High(TTopazObjectKind) do begin
    if LeftKind = okBoolean then begin
      Add(@TopazBitwiseOperator, stkAnd, okBoolean, okBoolean, okBoolean);
      Add(@TopazBitwiseOperator, stkOr, okBoolean, okBoolean, okBoolean);
      Add(@TopazBitwiseOperator, stkXor, okBoolean, okBoolean, okBoolean);
    end else if IsTopazIntegerKind(LeftKind) then begin
      for RightKind := Low(TTopazObjectKind) to High(TTopazObjectKind) do
        if IsTopazIntegerKind(RightKind) then begin
          ResultKind := TopazIntegerResultKind(LeftKind, RightKind);
          Add(@TopazBitwiseOperator, stkAnd, LeftKind, RightKind, ResultKind);
          Add(@TopazBitwiseOperator, stkOr, LeftKind, RightKind, ResultKind);
          Add(@TopazBitwiseOperator, stkXor, LeftKind, RightKind, ResultKind);
          Add(@TopazBitwiseOperator, stkShl, LeftKind, RightKind, LeftKind);
          Add(@TopazBitwiseOperator, stkShr, LeftKind, RightKind, LeftKind);
        end;
    end;
  end;

  { Character repetition }
  for LeftKind := Low(TTopazObjectKind) to High(TTopazObjectKind) do
    if IsTopazIntegerKind(LeftKind) then begin
      Add(@TopazCharRepeatOperator, stkAsterisk, LeftKind, okChar, okUnicodeString);
      Add(@TopazCharRepeatOperator, stkAsterisk, okChar, LeftKind, okUnicodeString);
      Add(@TopazCharRepeatOperator, stkAsterisk, LeftKind, okWideChar, okUnicodeString);
      Add(@TopazCharRepeatOperator, stkAsterisk, okWideChar, LeftKind, okUnicodeString);
    end;

  { Comparisons }
  Add(@TopazPointerEqual, stkEqual, okPointer, okPointer, okBoolean);
  Add(@TopazPointerNotEqual, stkNotEqual, okPointer, okPointer, okBoolean);
  Add(@TopazPointerNotEqual, stkDifference, okPointer, okPointer, okBoolean);
  for LeftKind := Low(TTopazObjectKind) to High(TTopazObjectKind) do
    for RightKind := Low(TTopazObjectKind) to High(TTopazObjectKind) do begin
      if ((LeftKind in [okByte..okCurrency]) and
          (RightKind in [okByte..okCurrency])) or
         ((LeftKind = okBoolean) and (RightKind = okBoolean)) or
         ((IsTopazStringKind(LeftKind) or (LeftKind in [okChar, okWideChar])) and
          (IsTopazStringKind(RightKind) or (RightKind in [okChar, okWideChar]))) then begin
        Add(@TopazCompareOperator, stkLess, LeftKind, RightKind, okBoolean);
        Add(@TopazCompareOperator, stkGreater, LeftKind, RightKind, okBoolean);
        Add(@TopazCompareOperator, stkEqual, LeftKind, RightKind, okBoolean);
        Add(@TopazCompareOperator, stkLessEqual, LeftKind, RightKind, okBoolean);
        Add(@TopazCompareOperator, stkGreaterEqual, LeftKind, RightKind, okBoolean);
        Add(@TopazCompareOperator, stkNotEqual, LeftKind, RightKind, okBoolean);
        Add(@TopazCompareOperator, stkDifference, LeftKind, RightKind, okBoolean);
      end;
    end;

  { String containment }
  for LeftKind := Low(TTopazObjectKind) to High(TTopazObjectKind) do
    for RightKind := Low(TTopazObjectKind) to High(TTopazObjectKind) do
      if (IsTopazStringKind(LeftKind) or (LeftKind in [okChar, okWideChar])) and
         IsTopazStringKind(RightKind) then
        Add(@TopazInOperator, stkIn, LeftKind, RightKind, okBoolean);
end;

initialization
  TopazInbuiltOperators.InitDefaults;

end.

