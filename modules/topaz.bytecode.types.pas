{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Byte Code Types & Assembly
}

unit Topaz.ByteCode.Types;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}
{$modeswitch typehelpers}
{$modeswitch nestedprocvars}

interface

uses
  Classes, SysUtils, TypInfo, StrUtils, Math, SyncObjs;

type

  TNestedProcedure = procedure is nested;

  {$packenum 1}

  TTopazXVirtualInstruction = (
    viNop := 0,
    viPos, viDoc,
    viStore, viMov, viTest, viTestNil,
    viVar, viConst, viAutoVar, viAutoConst,
    viPlus, viMinus, viNot,
    viAdd, viSub, viMul, viPow, viDiv, viFDiv, viMod, viAnd, viOr, viXor,
    viNilC, viLt, viGt, viEq, viLEq, viGEq, viNEq, viDiff, viIn, viShl, viShr,
    viAs, viIs,
    viRef, viMemb, viSelfMemb, viViaMemb, viSetIdx, viSetMemb,
    viNewArray, viNewMap, viNewMapArgs, viNewEvent, viEventImpl,
    viPushSF, viPopSF, viCSe, viCSl,
    viJump, viJumpF, viJumpT, viJumpNil,
    viStop, viExit, viReturn, viYield,
    viCall, viMapCall,
    viFuncDecl, viFuncImpl, viFuncAddr, viFuncExt, viFuncHint, viFuncAttr,
    viUse, viLength, viCollectionGet, viIteratorNext, viIteratorLength,
    viTryEnter, viTryLeave, viCatchTest, viCatch, viRethrow, viRaise,
    viTestShortCircuit, viDropSF, viFuncCode, viLoopNative
  );

  TTopazXVirtualInstructionModeSpace = (
    msDestination = 0,
    msFirstSource = 1,
    msSecondSource = 2
  );

  TTopazXVirtualInstructionMode = (
    rmImmediate = 0,
    rmReference = 1,
    rmRegister = 2,
    rmLocal = 3
  );

  { TTopazXVirtualCode }

  TTopazXVirtualCode = packed record
  private
    function GetHasBreakpoint: Boolean; inline;
    procedure SetHasBreakpoint(AValue: Boolean); inline;
    function GetStoredAsArgument: Boolean; inline;
    procedure SetStoredAsArgument(AValue: Boolean); inline;
    function GetModes(const ASpace: TTopazXVirtualInstructionModeSpace):
      TTopazXVirtualInstructionMode; inline;
    procedure SetModes(const ASpace: TTopazXVirtualInstructionModeSpace;
      AValue: TTopazXVirtualInstructionMode); inline;
  public
    procedure Reset;
    function ToString: UnicodeString;

    property Modes[const ASpace: TTopazXVirtualInstructionModeSpace]: TTopazXVirtualInstructionMode read GetModes write SetModes;
    property StoredAsArgument: Boolean read GetStoredAsArgument write SetStoredAsArgument;
    property HasBreakpoint: Boolean read GetHasBreakpoint write SetHasBreakpoint;
  public
  case Byte of
    0: (
      Code: array [0..1] of UInt64;
    );
    1: (
      CodeBytes: array[0..15] of UInt8;
    );
    2: (
      Instruction: TTopazXVirtualInstruction;
      Properties: UInt8;
      Metadata: UInt16;
      Destination: UInt32;
      Source: record
        case Boolean of
          True: (Immediate: UInt64);
          False: (First, Second: UInt32);
      end;
    );
  end;

  TTopazVirtualByteCode = array of TTopazXVirtualCode;

  TTopazOptimizationLevel = (tlO0, tlO1, tlO2, tlO3, tlO4);

  TTopazFunctionPrototypeParamRefType = (prfDefault, prfConst, prfRef);

  { TTopazFunctionPrototypeParamProperty }

  TTopazFunctionPrototypeParamProperty = packed record
  public
    XType: Pointer;
    RefType: TTopazFunctionPrototypeParamRefType;
    DefaultValue: Pointer;
  public
    constructor Create(AXType: Pointer; ARefType: TTopazFunctionPrototypeParamRefType;
      ADefaultValue: Pointer = nil);
  end;

  TTopazFunctionPrototypeParamProperties = packed array of TTopazFunctionPrototypeParamProperty;

  {$packset 8}

  TTopazFunctionPrototypeFlag = (
    fpfInternal,
    fpfInbuilt, fpfNative, fpfExternal, fpfAsync, fpfGenerator,
    fpfVariadic, fpfMappedArgs,
    fpfPrivate, fpfPublic,
    fpfMethod, fpfConstructor, fpfDestructor,
    fpfOperator, fpfKernel, fpfStatic
  );
  TTopazFunctionPrototypeFlags = set of TTopazFunctionPrototypeFlag;

  {$packset default}

  { TTopazFunctionPrototype }

  TTopazFunctionPrototype = record
  public
    Params: packed record
      Properties: TTopazFunctionPrototypeParamProperties;
      Names: packed array of UnicodeString;
    end;
    ReturnXType: Pointer;
    Flags: TTopazFunctionPrototypeFlags;
    KernelThreadsX, KernelThreadsY, KernelThreadsZ: Byte;
    KernelUsesGlobalThreadIndex: Boolean;
    HashCache: UInt64;
    CompareHashCache: UInt64;
    RegistryHash: UInt64;
  public
    constructor Create(AFlags: TTopazFunctionPrototypeFlags;
      AReturnXType: Pointer);
    constructor Create(AFlags: TTopazFunctionPrototypeFlags;
      AReturnXType: Pointer; A1stParamName: UnicodeString;
      A1stParamProperty: TTopazFunctionPrototypeParamProperty);

    procedure AddParam(AName: UnicodeString; AProperty: TTopazFunctionPrototypeParamProperty); inline;
    function Hashed(ACompare: Boolean = False): UInt64; inline;
    procedure UpdateHash; inline;
    function Equals(constref AProperty: TTopazFunctionPrototype): Boolean; inline;

    class operator =(a, b: TTopazFunctionPrototype): Boolean; inline;
  end;

  PTopazFunctionPrototype = ^TTopazFunctionPrototype;

  { TTopazMethodOverload }

  TTopazMethodOverload = record
  public
    Prototype: PTopazFunctionPrototype;
    CompatibileHashes: array of UInt64;
    OffsetPtr: Pointer;
    Attributes: array of Pointer;
  public
    procedure Reset;

    function IsSmaller(const B: TTopazMethodOverload; const AParams: array of Pointer): Boolean;
    function IsCompatibile(ACompareHash: UInt64): Boolean;
  end;

  PTopazMethodOverload = ^TTopazMethodOverload;

  { TTopazMethod }

  TTopazMethod = record
  public
    Name: UnicodeString;
    NameHash: UInt64;
    Overloads: array of TTopazMethodOverload;
  public
    constructor Create(AName: UnicodeString);

    procedure AddOverload(APrototype: PTopazFunctionPrototype; AOffsetPtr: Pointer);
    function GetOverloadID(ACompareHash: UInt64): SizeInt;
    function FindOverload(ACompareHash: UInt64): PTopazMethodOverload;

    procedure ClearCache;
  end;

  TTopazMethodTable = array of TTopazMethod;
  PTopazMethodTable = ^TTopazMethodTable;

  { TTopazXIUnknown }

  TTopazXIUnknown = packed record
    QueryInterface: function(this: Pointer; {$IFDEF FPC_HAS_CONSTREF}constref{$ELSE}const{$ENDIF} iid: TGuid; out obj): LongInt;{$IFNDEF WINDOWS}cdecl{$ELSE}stdcall{$ENDIF};
    AddRef: function(this: Pointer): LongInt; {$IFNDEF WINDOWS}cdecl{$ELSE}stdcall{$ENDIF};
    Release: function(this: Pointer): LongInt; {$IFNDEF WINDOWS}cdecl{$ELSE}stdcall{$ENDIF};
    Methods: array of Pointer;
  end;

  { TTopazInstance }

  TTopazInstance = packed record
  public
    Connections: SizeInt;
    Fields: array of Pointer;
  public
    procedure Init;
    procedure Done;

    procedure Connect;
    procedure Disconnect;
    function IsGarbage: Boolean;
  end;

  { TTopazVirtualMachineBase }

  TTopazVirtualMachineBase = class
  private
    FFunctionPrototypes: array of TTopazFunctionPrototype;

    function GetFunctionPrototype(const AID: UInt64): PTopazFunctionPrototype;
    procedure SetFunctionPrototype(const AID: UInt64;
      AValue: PTopazFunctionPrototype);

    function GetFunctionPrototypeIndex(const AID: UInt64): SizeInt;
    procedure InsertFunctionPrototype(AValue: PTopazFunctionPrototype);
  protected
    FOptimizationLevel: TTopazOptimizationLevel;
    FSCS: TCriticalSection;
  public
    constructor Create; virtual;
    destructor Destroy; override;

    function HasGlobalType(AID: UInt32): Boolean; virtual;
    function HasType(AModuleID, ATypeID: UInt32): Boolean; virtual;
    function GetGlobalType(AID: UInt32): Pointer; virtual;
    function GetType(AModuleID, AID: UInt32): Pointer; virtual;
    function GetTypeKind(APtr: Pointer): Byte; virtual;
    function GetTypeSize(APtr: Pointer): SizeInt; virtual;
    function GetLiteralEx(AValue: Pointer): Pointer; virtual;
    function GetPreprocessorEx: Pointer; virtual;
    function GetObjectDataPtr(AObject: Pointer): Pointer; virtual;
    function GetObjectKind(AObject: Pointer): Byte; virtual;
    function IsTypeDeclarable(AType: TObject): Boolean; virtual;

    function AddEnumType(AName: UnicodeString; const ANames: array of UnicodeString;
      const AValues: array of Int64; AModuleID: UInt32 = 0): Boolean; virtual;
    function AddAliasType(AName: UnicodeString; ATypeID: UInt32;
      AModuleID: UInt32 = 0): Boolean; virtual;
    function AddArrayType(AName: UnicodeString; ATypeID: UInt32;
      AModuleID: UInt32 = 0): Boolean; virtual;
    function AddIntegerRange(AName: UnicodeString; AFrom, ATo: Int64;
      AModuleID: UInt32 = 0): Boolean; virtual;
    function AddFloatRange(AName: UnicodeString; AFrom, ATo: Double;
      AModuleID: UInt32 = 0): Boolean; virtual;
    function AddCharRange(AName: UnicodeString; AFrom, ATo: WideChar;
      AModuleID: UInt32 = 0): Boolean; virtual;
    function AddStringRange(AName: UnicodeString; const AFrom, ATo: UnicodeString;
      AModuleID: UInt32 = 0): Boolean; virtual;
    function AddMapType(AName: UnicodeString; AKeysID, AValuesID: UInt32;
      AModuleID: UInt32 = 0): Boolean; virtual;
    function AddTaskType(AName: UnicodeString; ATypeID: UInt32;
      AModuleID: UInt32 = 0): Boolean; virtual;
    function AddRecordType(AName: UnicodeString; AUnion: Boolean;
      AFields: array of Pointer; AInit, AFinal: TTopazVirtualByteCode;
      AModuleID: UInt32 = 0): Boolean; virtual;
    function AddEventType(AName: UnicodeString; AProto: TTopazFunctionPrototype;
      AModuleID: UInt32 = 0): Boolean; virtual;

    function CreateObjectUnicode(AText: UnicodeString): Pointer; virtual;
    function CreateObjectChar(AChar: Char): Pointer; virtual;
    function CreateObjectWideChar(AChar: WideChar): Pointer; virtual;
    function CreateObjectInteger(ANumber: LongInt): Pointer; virtual;
    function CreateObjectLongInteger(ANumber: Int64): Pointer; virtual;
    function CreateObjectTinyNatural(ANumber: Byte): Pointer; virtual;
    function CreateObjectLongNatural(ANumber: QWord): Pointer; virtual;
    function CreateObjectFloat(ANumber: Double): Pointer; virtual;
    function CreateObjectBoolean(AValue: Boolean): Pointer; virtual;
    function CreateObjectDouble(AValue: Double): Pointer; virtual;
    function CreateRecordField(AName: UnicodeString; AType: Pointer; ASize: SizeInt): Pointer; virtual; overload;
    function CreateRecordField(AName: UnicodeString; ASubFields: array of Pointer): Pointer; virtual; overload;
    function CreateRecordField(AName: UnicodeString; ASubFields: array of Pointer;
      AIsUnion: Boolean): Pointer; virtual; overload;
    function RetrieveNilObject: Pointer; virtual;

    procedure HandleBreakpoint(AState: Pointer); virtual;

    function ImportPackage(AName, APath: UnicodeString): Boolean; virtual;
    function ImportModuleFromPackage(ANamespace: array of UnicodeString): Boolean; virtual;
    function ImportModuleFromFile(ANamespace: array of UnicodeString;
      APath: UnicodeString; AModuleID: UInt32 = 0): Boolean; virtual;
    function ImportModuleNames(ANamespace: array of UnicodeString;
      ANames, AAliases: array of UInt32; AImportScope, AEmitter: TObject;
      AImportAll: Boolean = False): Boolean; virtual;

    property FunctionPrototype[const AID: UInt64]: PTopazFunctionPrototype read GetFunctionPrototype write SetFunctionPrototype;
    property OptimizationLevel: TTopazOptimizationLevel read FOptimizationLevel write FOptimizationLevel;
  end;

  {$packenum default}

  { TTopazStackStraceSnapshot }

  TTopazStackStraceSnapshot = record
  public
    VM: TTopazVirtualMachineBase;
    State: Pointer;
  end;

  PTopazStackStraceSnapshot = ^TTopazStackStraceSnapshot;

  { TTopazStackStrace }

  TTopazStackStrace = record
  public
    Count: SizeInt;
    OverflowCount: SizeInt;
    Snapshots: array of TTopazStackStraceSnapshot;
  public
    procedure Push(AVM: TTopazVirtualMachineBase; AState: Pointer);
    procedure Pop;

    function CurrentSnapshot: PTopazStackStraceSnapshot;
  end;

threadvar
  TopazStackTrace: TTopazStackStrace;

const
  MASK_VI_MODESPACE_DEST = UInt8(%00000011);
  MASK_VI_MODESPACE_1SRC = UInt8(%00001100);
  MASK_VI_MODESPACE_2SRC = UInt8(%00110000);
  MASK_VI_ARGUMENT_STACK = UInt8(%01000000);
  MASK_VI_BREAKPOINT = UInt8(%10000000);

  MASK_VI_MODESPACE_DEST_SHIFT = 0;
  MASK_VI_MODESPACE_1SRC_SHIFT = MASK_VI_MODESPACE_DEST_SHIFT + 2;
  MASK_VI_MODESPACE_2SRC_SHIFT = MASK_VI_MODESPACE_1SRC_SHIFT + 2;

  VI_MODESPACES_MASKS: array[TTopazXVirtualInstructionModeSpace] of UInt8 = (
    MASK_VI_MODESPACE_DEST, MASK_VI_MODESPACE_1SRC, MASK_VI_MODESPACE_2SRC
  );
  VI_MODESPACES_SHIFTS: array[TTopazXVirtualInstructionModeSpace] of UInt8 = (
    MASK_VI_MODESPACE_DEST_SHIFT, MASK_VI_MODESPACE_1SRC_SHIFT, MASK_VI_MODESPACE_2SRC_SHIFT
  );

  TOPAZ_SCOPE_REGISTERS = 2 << 10;
  TOPAZ_SCOPE_LOCALS_SHIFT = 16;
  TOPAZ_SCOPE_LOCALS = 2 << TOPAZ_SCOPE_LOCALS_SHIFT;
  TOPAZ_SCOPE_LOCALS_MASK = %1111111111111111;
  TOPAZ_REGISTERS_COUNT = High(UInt64) div SizeOf(Pointer);
  TOPAZ_ARGUMENTS_COUNT = TOPAZ_REGISTERS_COUNT;

  function ByteCodeToString(ACode: TTopazVirtualByteCode; ASimple: Boolean = False): UnicodeString;

implementation

uses Topaz.NativesAPI, Topaz.FastContainers;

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

function TTopazXVirtualCode.GetHasBreakpoint: Boolean;
begin
  Result := (Properties and MASK_VI_BREAKPOINT) <> 0;
end;

procedure TTopazXVirtualCode.SetHasBreakpoint(AValue: Boolean);
begin
  Properties := Properties and not MASK_VI_BREAKPOINT;

  if AValue then
    Properties := Properties or MASK_VI_BREAKPOINT;
end;

function TTopazXVirtualCode.GetStoredAsArgument: Boolean;
begin
  Result := (Properties and MASK_VI_ARGUMENT_STACK) <> 0;
end;

procedure TTopazXVirtualCode.SetStoredAsArgument(AValue: Boolean);
begin
  Properties := Properties and not MASK_VI_ARGUMENT_STACK;

  if AValue then
    Properties := Properties or MASK_VI_ARGUMENT_STACK;
end;

function TTopazXVirtualCode.GetModes(const ASpace:
  TTopazXVirtualInstructionModeSpace): TTopazXVirtualInstructionMode;
begin
  Result := TTopazXVirtualInstructionMode((Properties and VI_MODESPACES_MASKS[ASpace]) shr VI_MODESPACES_SHIFTS[ASpace]);
end;

procedure TTopazXVirtualCode.SetModes(const ASpace:
  TTopazXVirtualInstructionModeSpace; AValue: TTopazXVirtualInstructionMode);
begin
  Properties := Properties or ((Ord(AValue) shl VI_MODESPACES_SHIFTS[ASpace]) and VI_MODESPACES_MASKS[ASpace]);
end;

procedure TTopazXVirtualCode.Reset;
begin
  FillChar(Self, SizeOf(TTopazXVirtualCode), 0);
end;

function TTopazXVirtualCode.ToString: UnicodeString;

  function ValToString(AValue: UInt64; AMode: TTopazXVirtualInstructionMode): UnicodeString;
  var
    V: UnicodeString = '0';
  begin
    case AMode of
      rmImmediate:
        Result := '#';
      rmReference:
        Result := '@';
      rmRegister:
        exit('R' {%H-}+ IntToStr(AValue));
      rmLocal:
        exit(UnicodeFormat('L%d(^%d)', [AValue and TOPAZ_SCOPE_LOCALS_MASK, (AValue >> TOPAZ_SCOPE_LOCALS_SHIFT) and TOPAZ_SCOPE_LOCALS_MASK]));
    end;

    if AValue <> 0 then
      V := {%H-}TrimLeftSet(IntToHex(AValue), [' ', '0']);

    Result += V;
  end;

  function ImmToString(AMode: TTopazXVirtualInstructionMode): UnicodeString; inline;
  begin
    Result := ValToString(Source.Immediate, AMode);
  end;

  function AddrToString(AModeSpace: TTopazXVirtualInstructionModeSpace): UnicodeString; inline;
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
  Result := UnicodeString({%H-}LowerCase(Copy(GetEnumName(
    TypeInfo(TTopazXVirtualInstruction), Integer(Instruction)), 3)));

  case Instruction of
    viPos:
      Result += ' ' + AddrToString(msFirstSource) + ', ' + AddrToString(msSecondSource);
    viDoc:
      Result += ' ' + AddrToString(msDestination);
    viPushSF:
      Result += ' ' + AddrToString(msDestination) + ' L(' + AddrToString(msFirstSource) + ')';
    viStore:
      Result += ' ' + AddrToString(msDestination) + ', ' + ImmToString(rmReference);
    viRef, viMov, viPlus, viMinus, viNot:
      Result += ' ' + AddrToString(msDestination) + ', ' + AddrToString(msFirstSource);
    viAutoVar, viAutoConst:
      Result += ' ' + ImmToString(rmReference) + ' [' + AddrToString(msDestination) + ']';
    viVar, viConst:
      Result += ' ' + ImmToString(rmReference) + ': ' + AddrToString(msDestination);
    viTest, viTestNil:
      Result += ' ' + AddrToString(msFirstSource);
    viTestShortCircuit:
      Result += ' ' + AddrToString(msDestination) + ', ' +
        AddrToString(msFirstSource) + ', ' + IntToStr(Metadata);
    viJump, viJumpT, viJumpF, viJumpNil:
      Result += ' ^' + ImmToString(rmImmediate);
    viCall:
      Result += ' ' + AddrToString(msDestination) + ', ' + AddrToString(msFirstSource) + ' (' + AddrToString(msSecondSource) + ')';
    viMapCall:
      Result += ' ' + AddrToString(msDestination) + ', ' + AddrToString(msFirstSource) + ' [' + AddrToString(msSecondSource) + ']';
    viMemb, viSelfMemb, viViaMemb:
      Result += ' ' + AddrToString(msDestination) + ', ' + AddrToString(msFirstSource) + '.' + AddrToString(msSecondSource);
    viSetIdx:
      Result += ' ' + AddrToString(msDestination) + ':[' + ImmToString(rmImmediate) + ']';
    viSetMemb:
      Result += ' ' + AddrToString(msDestination) + '.' + AddrToString(msFirstSource) + ', ' + AddrToString(msSecondSource);
    viNewArray, viNewMap, viNewMapArgs:
      Result += ' ' + AddrToString(msDestination) + ' (' + AddrToString(msFirstSource) + ')';
    viLength, viIteratorLength:
      Result += ' ' + AddrToString(msDestination) + ', ' + AddrToString(msFirstSource);
    viCollectionGet:
      Result += ' ' + AddrToString(msDestination) + ', ' + AddrToString(msFirstSource) + ', ' + AddrToString(msSecondSource);
    viIteratorNext:
      Result += ' ' + AddrToString(msDestination) + ', ' + AddrToString(msFirstSource) + ', ' + AddrToString(msSecondSource);
    viAdd..viShr, viAs, viIs:
      Result += ' ' + AddrToString(msDestination) + ', ' + AddrToString(msFirstSource) + ', ' + AddrToString(msSecondSource);
    viStop:
      Result += ' [' + AddrToString(msDestination) + ']';
    viEventImpl:
      Result += ' ' + AddrToString(msDestination) + ' [' + ImmToString(rmImmediate) + ']';
    viFuncDecl, viNewEvent:
      Result += ' ' + AddrToString(msDestination) + ' (' + ImmToString(rmImmediate) + ')';
    viFuncImpl:
      Result += ' [' + ImmToString(rmImmediate) + ']';
    viFuncAddr:
      Result += ' #' + AddrToString(msDestination) + ' ^(' + ImmToString(rmImmediate) + ')';
    viFuncExt:
      Result += ' ' + AddrToString(msSecondSource) + '/' + AddrToString(msFirstSource) + ' :' + AddrToString(msDestination);
    viFuncHint:
      Result += ' ' + AddrToString(msDestination) + ': [' + ImmToString(rmReference) + ']';
    viFuncCode:
      Result += ' [internal code]';
    viLoopNative:
      Result += ' ^' + AddrToString(msDestination);
    viUse:
      Result += ' ' + AddrToString(msDestination);
    viTryEnter:
      Result += ' ^' + AddrToString(msDestination) + ', ^' +
        AddrToString(msFirstSource) + ', ^' + AddrToString(msSecondSource);
    viCatchTest:
      Result += ' ' + AddrToString(msDestination);
    viRaise:
      Result += ' ' + AddrToString(msDestination);
    viYield:
      Result += ' ' + AddrToString(msDestination);
    viNop, viPopSF, viDropSF, viCSe, viCSl, viExit, viReturn,
    viFuncAttr, viTryLeave, viCatch, viRethrow:
      ;
  end;

  if Metadata <> 0 then
    Result += ' &' {%H-}+ IntToHex(Metadata);

  if StoredAsArgument then
    Result += ' +A';

  if HasBreakpoint then
    Result += ' !';

  Result := Trim(Result);
end;

{ TTopazFunctionPrototypeParamProperty }

constructor TTopazFunctionPrototypeParamProperty.Create(AXType: Pointer;
  ARefType: TTopazFunctionPrototypeParamRefType; ADefaultValue: Pointer);
begin
  XType := AXType;
  RefType := ARefType;
  DefaultValue := ADefaultValue;
end;

{ TTopazFunctionPrototype }

constructor TTopazFunctionPrototype.Create(
  AFlags: TTopazFunctionPrototypeFlags; AReturnXType: Pointer);
begin
  Self := Default(TTopazFunctionPrototype);
  Flags := AFlags;
  ReturnXType := AReturnXType;
  UpdateHash;
end;

constructor TTopazFunctionPrototype.Create(
  AFlags: TTopazFunctionPrototypeFlags; AReturnXType: Pointer;
  A1stParamName: UnicodeString;
  A1stParamProperty: TTopazFunctionPrototypeParamProperty);
begin
  Self := Default(TTopazFunctionPrototype);
  Flags := AFlags;
  ReturnXType := AReturnXType;
  AddParam(A1stParamName, A1stParamProperty);
  UpdateHash;
end;

procedure TTopazFunctionPrototype.AddParam(AName: UnicodeString;
  AProperty: TTopazFunctionPrototypeParamProperty);
begin
  SetLength(Params.Names, Length(Params.Names) + 1);
  SetLength(Params.Properties, Length(Params.Properties) + 1);
  Params.Names[High(Params.Names)] := UpperCase(AName);
  Params.Properties[High(Params.Properties)] := AProperty;
end;

function TTopazFunctionPrototype.Hashed(ACompare: Boolean): UInt64;
var
  HVals: array[0..2] of PtrUInt;
begin
  if Length(Params.Properties) < 1 then
    HVals[0] := 0
  else
    HVals[0] := TopazHash(@Params.Properties[0], Length(Params.Properties) * SizeOf(TTopazFunctionPrototypeParamProperty));

  if ACompare then begin
    HVals[1] := 0;
    HVals[2] := PtrUInt(TTopazFunctionPrototypeFlags(Flags * [fpfVariadic, fpfMappedArgs]));
  end else begin
    HVals[1] := {%H-}PtrUInt(ReturnXType);
    HVals[2] := PtrUInt(Flags);
  end;

  Result := TopazHash(@HVals[0], SizeOf(PtrUInt) * Length(HVals));
end;

procedure TTopazFunctionPrototype.UpdateHash;
var
  HVals: array of UInt64;
  I: SizeInt;
begin
  HashCache := Hashed;
  CompareHashCache := Hashed(True);

  SetLength(HVals, Length(Params.Names) + 3);
  HVals[0] := HashCache;
  HVals[1] := UInt64(KernelThreadsX) or (UInt64(KernelThreadsY) shl 8) or
    (UInt64(KernelThreadsZ) shl 16);
  HVals[2] := Ord(KernelUsesGlobalThreadIndex);
  for I := 0 to High(Params.Names) do
    if Params.Names[I] = '' then
      HVals[I + 3] := 0
    else
      HVals[I + 3] := TopazHash(Pointer(Params.Names[I]),
        Length(Params.Names[I]) * SizeOf(WideChar));
  RegistryHash := TopazHash(@HVals[0], Length(HVals) * SizeOf(UInt64));
end;

function TTopazFunctionPrototype.Equals(constref
  AProperty: TTopazFunctionPrototype): Boolean;
begin
  Result := HashCache = AProperty.HashCache;
end;

class operator TTopazFunctionPrototype.=(a, b: TTopazFunctionPrototype
  ): Boolean;
begin
  Result := a.Equals(b);
end;

{ TTopazMethodOverload }

procedure TTopazMethodOverload.Reset;
begin
  Prototype := nil;
  CompatibileHashes := nil;
  OffsetPtr := nil;
end;

function TTopazMethodOverload.IsSmaller(const B: TTopazMethodOverload; const
  AParams: array of Pointer): Boolean;
begin
  Result := Prototype^.CompareHashCache < B.Prototype^.CompareHashCache;
end;

function TTopazMethodOverload.IsCompatibile(ACompareHash: UInt64): Boolean;
var
  i: SizeInt;
begin
  Result := Prototype^.CompareHashCache = ACompareHash;

  if Result then
    exit;

  for i := Low(CompatibileHashes) to High(CompatibileHashes) do
    if CompatibileHashes[i] = ACompareHash then
      exit(True);
end;

{ TTopazMethod }

constructor TTopazMethod.Create(AName: UnicodeString);
begin
  Name := UnicodeUpperCase(AName);
  NameHash := TopazHash(PWideChar(Name), ByteLength(Name));
  Overloads := nil;
end;

procedure TTopazMethod.AddOverload(APrototype: PTopazFunctionPrototype;
  AOffsetPtr: Pointer);
var
  mthov: TTopazMethodOverload;
  l, h, s: SizeInt;
begin
  mthov.Reset;
  mthov.Prototype := APrototype;
  mthov.OffsetPtr := AOffsetPtr;

  if GetOverloadID(mthov.Prototype^.CompareHashCache) >= 0 then
    exit;

  l := Low(Overloads);
  h := High(Overloads);

  while l <= h do begin
    s := (l + h) shr 1;

    if Overloads[s].Prototype^.CompareHashCache < APrototype^.CompareHashCache then
      l := s + 1
    else
      h := s - 1;
  end;

  Insert(mthov, Overloads, l);
end;

function TTopazMethod.GetOverloadID(ACompareHash: UInt64): SizeInt;
var
  l, h, p: SizeInt;
begin
  Result := -1;
  l := 0;
  h := Length(Overloads) - 1;

  while l <= h do begin
    p := l;
    if Overloads[l].Prototype^.CompareHashCache <> Overloads[h].Prototype^.CompareHashCache then
      p += ((ACompareHash - Overloads[l].Prototype^.CompareHashCache) * (h - l)) div (Overloads[h].Prototype^.CompareHashCache - Overloads[l].Prototype^.CompareHashCache);
    p := EnsureRange(p, l, h);

    if Overloads[p].IsCompatibile(ACompareHash) then
      exit(p);

    if (p <= l + (h - l) shr 1) then begin
      p := l + (h - l) shr 1;

      if Overloads[p].IsCompatibile(ACompareHash) then
        exit(p);

      if ACompareHash < Overloads[p].Prototype^.CompareHashCache then
        h := p - 1
      else
        l := p + 1;
    end else if ACompareHash < Overloads[p].Prototype^.CompareHashCache then
      h := p - 1
    else
      l := p + 1;
  end;
end;

function TTopazMethod.FindOverload(ACompareHash: UInt64): PTopazMethodOverload;
var
  Id: SizeInt;
begin
  Result := nil;
  Id := GetOverloadID(ACompareHash);

  if Id >= 0 then
    Result := @Overloads[Id];
end;

procedure TTopazMethod.ClearCache;
var
  i: SizeInt;
begin
  for i := Low(Overloads) to High(Overloads) do
    Overloads[i].CompatibileHashes := nil;
end;

{ TTopazInstance }

procedure TTopazInstance.Init;
begin
  Connections := 1;
  Fields := nil;
end;

procedure TTopazInstance.Done;
var
  i: SizeInt;
begin
  Connections := 0;

  for i := Low(Fields) to High(Fields) do
    FreeAndNil(Fields[i]);
end;

procedure TTopazInstance.Connect;
begin
  InterlockedIncrement64(Connections);
end;

procedure TTopazInstance.Disconnect;
begin
  InterlockedDecrement64(Connections);
end;

function TTopazInstance.IsGarbage: Boolean;
begin
  Result := Connections < 1;
end;

{ TTopazVirtualMachineBase }

function TTopazVirtualMachineBase.GetFunctionPrototype(const AID: UInt64
  ): PTopazFunctionPrototype;
var
  Id: SizeInt;
begin
  Result := nil;
  Id := GetFunctionPrototypeIndex(AID);

  if Id >= 0 then
    Result := @FFunctionPrototypes[Id];
end;

procedure TTopazVirtualMachineBase.SetFunctionPrototype(const AID: UInt64;
  AValue: PTopazFunctionPrototype);
begin
  if GetFunctionPrototypeIndex(AID) < 0 then
    InsertFunctionPrototype(AValue);
end;

function TTopazVirtualMachineBase.GetFunctionPrototypeIndex(const AID: UInt64
  ): SizeInt;
var
  Left, Right, S: SizeInt;
begin
  Result := -1;
  Left := 0;
  Right := Length(FFunctionPrototypes) - 1;

  while Left <= Right do begin
    S := Left + (Right - Left) div 2;

    case CompareValue(AID, FFunctionPrototypes[S].RegistryHash) of
      -1: Right := S - 1;
      0: exit(S);
      1: Left := S + 1;
    end;
  end;
end;

procedure TTopazVirtualMachineBase.InsertFunctionPrototype(
  AValue: PTopazFunctionPrototype);
var
  Left, Right, S, I: SizeInt;
begin
  if not Assigned(AValue) then
    exit;

  AValue^.UpdateHash;

  Left := 0;
  Right := Length(FFunctionPrototypes) - 1;

  while Left <= Right do begin
    S := Left + (Right - Left) div 2;

    case CompareValue(AValue^.RegistryHash, FFunctionPrototypes[S].RegistryHash) of
      -1: Right := S - 1;
      0: exit;
      1: Left := S + 1;
    end;
  end;

  I := Length(FFunctionPrototypes);
  SetLength(FFunctionPrototypes, I + 1);
  while I > Left do begin
    FFunctionPrototypes[I] := FFunctionPrototypes[I - 1];
    Dec(I);
  end;
  FFunctionPrototypes[Left] := AValue^;
end;

constructor TTopazVirtualMachineBase.Create;
begin
  inherited Create;

  FFunctionPrototypes := nil;
  FOptimizationLevel := tlO0;

  FSCS := TCriticalSection.Create;
end;

destructor TTopazVirtualMachineBase.Destroy;
begin
  FSCS.Free;

  inherited Destroy;
end;

function TTopazVirtualMachineBase.HasGlobalType(AID: UInt32): Boolean;
begin
  Result := False;
end;

function TTopazVirtualMachineBase.HasType(AModuleID, ATypeID: UInt32): Boolean;
begin
  Result := False;
end;

function TTopazVirtualMachineBase.GetGlobalType(AID: UInt32): Pointer;
begin
  Result := nil;
end;

function TTopazVirtualMachineBase.GetType(AModuleID, AID: UInt32): Pointer;
begin
  Result := nil;
end;

function TTopazVirtualMachineBase.GetTypeKind(APtr: Pointer): Byte;
begin
  Result := 0;
end;

function TTopazVirtualMachineBase.GetTypeSize(APtr: Pointer): SizeInt;
begin
  Result := 0;
end;

function TTopazVirtualMachineBase.GetLiteralEx(AValue: Pointer): Pointer;
begin
  Result := nil;
end;

function TTopazVirtualMachineBase.GetPreprocessorEx: Pointer;
begin
  Result := nil;
end;

function TTopazVirtualMachineBase.GetObjectDataPtr(AObject: Pointer): Pointer;
begin
  Result := nil;
end;

function TTopazVirtualMachineBase.GetObjectKind(AObject: Pointer): Byte;
begin
  Result := 0;
end;

function TTopazVirtualMachineBase.IsTypeDeclarable(AType: TObject): Boolean;
begin
  Result := True;
end;

function TTopazVirtualMachineBase.AddEnumType(AName: UnicodeString;
  const ANames: array of UnicodeString; const AValues: array of Int64;
  AModuleID: UInt32): Boolean;
begin
  Result := False;
end;

function TTopazVirtualMachineBase.AddAliasType(AName: UnicodeString; ATypeID:
  UInt32; AModuleID: UInt32): Boolean;
begin
  Result := False;
end;

function TTopazVirtualMachineBase.AddIntegerRange(AName: UnicodeString; AFrom,
  ATo: Int64; AModuleID: UInt32): Boolean;
begin
  Result := False;
end;

function TTopazVirtualMachineBase.AddFloatRange(AName: UnicodeString; AFrom,
  ATo: Double; AModuleID: UInt32): Boolean;
begin
  Result := False;
end;

function TTopazVirtualMachineBase.AddCharRange(AName: UnicodeString; AFrom,
  ATo: WideChar; AModuleID: UInt32): Boolean;
begin
  Result := False;
end;

function TTopazVirtualMachineBase.AddStringRange(AName: UnicodeString; const AFrom,
  ATo: UnicodeString; AModuleID: UInt32): Boolean;
begin
  Result := False;
end;

function TTopazVirtualMachineBase.AddArrayType(AName: UnicodeString;
  ATypeID: UInt32; AModuleID: UInt32): Boolean;
begin
  Result := False;
end;

function TTopazVirtualMachineBase.AddMapType(AName: UnicodeString; AKeysID,
  AValuesID: UInt32; AModuleID: UInt32): Boolean;
begin
  Result := False;
end;

function TTopazVirtualMachineBase.AddTaskType(AName: UnicodeString;
  ATypeID: UInt32; AModuleID: UInt32): Boolean;
begin
  Result := False;
end;

function TTopazVirtualMachineBase.AddRecordType(AName: UnicodeString; AUnion:
  Boolean; AFields: array of Pointer; AInit, AFinal: TTopazVirtualByteCode;
  AModuleID: UInt32): Boolean;
begin
  Result := False;
end;

function TTopazVirtualMachineBase.AddEventType(AName: UnicodeString;
  AProto: TTopazFunctionPrototype; AModuleID: UInt32): Boolean;
begin
  Result := False;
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

function TTopazVirtualMachineBase.CreateObjectTinyNatural(ANumber: Byte
  ): Pointer;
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

function TTopazVirtualMachineBase.CreateObjectDouble(AValue: Double): Pointer;
begin
  Result := nil;
end;

function TTopazVirtualMachineBase.CreateRecordField(AName: UnicodeString; AType
  : Pointer; ASize: SizeInt): Pointer;
begin
  Result := nil;
end;

function TTopazVirtualMachineBase.CreateRecordField(AName: UnicodeString;
  ASubFields: array of Pointer): Pointer;
begin
  Result := nil;
end;

function TTopazVirtualMachineBase.CreateRecordField(AName: UnicodeString;
  ASubFields: array of Pointer; AIsUnion: Boolean): Pointer;
begin
  Result := CreateRecordField(AName, ASubFields);
end;

function TTopazVirtualMachineBase.RetrieveNilObject: Pointer;
begin
  Result := nil;
end;

procedure TTopazVirtualMachineBase.HandleBreakpoint(AState: Pointer);
begin
  //
end;

function TTopazVirtualMachineBase.ImportPackage(AName, APath: UnicodeString
  ): Boolean;
begin
  Result := False;
end;

function TTopazVirtualMachineBase.ImportModuleFromPackage(
  ANamespace: array of UnicodeString): Boolean;
begin
  Result := False;
end;

function TTopazVirtualMachineBase.ImportModuleFromFile(
  ANamespace: array of UnicodeString; APath: UnicodeString; AModuleID: UInt32
  ): Boolean;
begin
  Result := False;
end;

function TTopazVirtualMachineBase.ImportModuleNames(ANamespace: array of UnicodeString;
  ANames, AAliases: array of UInt32; AImportScope, AEmitter: TObject;
  AImportAll: Boolean): Boolean;
begin
  Result := False;
end;

{ TTopazStackStrace }

procedure TTopazStackStrace.Push(AVM: TTopazVirtualMachineBase; AState: Pointer);
var
  Snapshot: TTopazStackStraceSnapshot;
begin
  Snapshot.VM := AVM;
  Snapshot.State := AState;

  AVM.FSCS.Enter;
  try
    if Count < Length(Snapshots) then begin
      Snapshots[Count] := Snapshot;
      Inc(Count);
    end else
      Inc(OverflowCount);
  finally
    AVM.FSCS.Leave;
  end;
end;

procedure TTopazStackStrace.Pop;
begin
  if OverflowCount > 0 then
    Dec(OverflowCount)
  else if Count > 0 then
    InterlockedDecrement64(Count);
end;

function TTopazStackStrace.CurrentSnapshot: PTopazStackStraceSnapshot;
begin
  if (OverflowCount = 0) and (Count > 0) then
    Result := @Snapshots[Count - 1]
  else
    Result := nil;
end;

end.
