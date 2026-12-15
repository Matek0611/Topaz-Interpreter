{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  TopazAssembly (TPZASM) Implementation
}

unit Topaz.TopazAssembly;

{$mode objfpc}{$H+}
{$macro on}
{$modeswitch advancedrecords}
{$modeswitch nestedprocvars}

interface

uses
  Classes, SysUtils, Math, syncobjs, Topaz.SourceUtils, Topaz.FastContainers;

const
  TASM_JUMP_LIMIT = High(SizeInt) - 1;

type

  { ETopazAssemblyHalt }

  ETopazAssemblyHalt = class(ETopazException)
  public
    constructor Create;
  end;

  { ETopazAssemblyInvalidFile }

  ETopazAssemblyInvalidFile = class(ETopazException)
  public
    constructor Create;
  end;

  { ETopazAssemblyInvalidInstruction }

  ETopazAssemblyInvalidInstruction = class(ETopazException)
  public
    constructor Create(const AID: SizeInt);
  end;

  TTopazAssemblyInstructionKind = (
    aikNone = $00,

    aikI32 = $01,
    aikI64 = $02,
    aikU32 = $03,
    aikU64 = $04,
    aikF32 = $05,
    aikF64 = $06,
    aikChr = $07,
    aikWchr = $08,
    aikBool = $09,

    aikAdd = $10,
    aikSub = $11,
    aikMul = $12,
    aikDiv = $13,
    aikMod = $14,
    aikShr = $15,
    aikShl = $16,
    aikPow = $17,
    aikAnd = $18,
    aikOr = $19,
    aikXor = $20,
    aikMin = $21,
    aikMax = $22,
    aikInc = $23,
    aikDec = $24,
    aikNeg = $25,
    aikFloor = $26,
    aikCeil = $27,
    aikTrunc = $28,
    aikAbs = $29,
    aikSgn = $30,
    aikPopcnt = $31,

    aikVarDecl = $50,
    aikVarSet = $51,
    aikVarPop = $52,
    aikVarClear = $53,

    aikStackDecl = $60,
    aikStackSize = $61,
    aikStackCount = $62,
    aikStackPop = $63,
    aikStackClear = $64,

    aikMemorySize = $70,
    aikMemoryCount = $71,
    aikMemoryAdd = $72,
    aikMemoryAddDecl = $73,
    aikMemoryAddVar = $74,
    aikMemoryGet = $75,
    aikMemoryPop = $76,
    aikMemoryClear = $77,

    aikSharedGet = $80,
    aikSharedSet = $81,

    aikLabel = $A0,
    aikCall = $A1,
    aikReturn = $A2,
    aikJumpLT = $A3,
    aikJumpGT = $A4,
    aikJumpEQ = $A5,
    aikJumpLTEQ = $A6,
    aikJumpGTEQ = $A7,
    aikJumpNEQ = $A8
  );

  { TTopazAssemblyConstant }

  TTopazAssemblyConstant = bitpacked record
  public
    function IsCompatibile(const k: TTopazAssemblyInstructionKind): Boolean;
    class function EmptyConstant(const k: TTopazAssemblyInstructionKind): TTopazAssemblyConstant; static;
    class operator =(a, b: TTopazAssemblyConstant) r: Boolean;
    class operator :=(a: TTopazAssemblyConstant) r: LongInt;
    class operator :=(a: TTopazAssemblyConstant) r: Int64;
    class operator :=(a: TTopazAssemblyConstant) r: LongWord;
    class operator :=(a: TTopazAssemblyConstant) r: QWord;
    class operator :=(a: TTopazAssemblyConstant) r: Single;
    class operator :=(a: TTopazAssemblyConstant) r: Double;
    class operator :=(a: TTopazAssemblyConstant) r: Char;
    class operator :=(a: TTopazAssemblyConstant) r: WideChar;
    class operator :=(a: TTopazAssemblyConstant) r: Boolean;

    case Kind: TTopazAssemblyInstructionKind of
      aikI32: (Fi32: LongInt);
      aikI64: (Fi64: Int64);
      aikU32: (Fu32: LongWord);
      aikU64: (Fu64: QWord);
      aikF32: (Ff32: Single);
      aikF64: (Ff64: Double);
      aikChr: (Fchr: Char);
      aikWchr: (Fwchr: WideChar);
      aikBool: (Fbool: Boolean);
  end;

  TTopazAssemblyConstants = class(specialize TTopazList<TTopazAssemblyConstant>);
  TTopazAssemblyVariables = class(specialize TTopazMap<TTopazSourceString, TTopazAssemblyConstant>);

  TTopazAssemblyVirtualMachine = class;
  TTopazAssemblyInstruction = class;

  { TTopazAssemblyInstruction }

  TTopazAssemblyInstruction = class(TInterfacedObject, specialize ITopazClonable<TTopazAssemblyInstruction>)
  private
    FKind: TTopazAssemblyInstructionKind;
  public
    constructor Create(const AKind: TTopazAssemblyInstructionKind);

    procedure Perform(const AVM: TTopazAssemblyVirtualMachine); virtual;
    function Clone: TTopazAssemblyInstruction; virtual;

    property Kind: TTopazAssemblyInstructionKind read FKind;
  end;

  { TTopazAssemblyInstructionCalc }

  TTopazAssemblyInstructionCalc = class(TTopazAssemblyInstruction)
  public
    procedure Perform(const AVM: TTopazAssemblyVirtualMachine); override;
    function Clone: TTopazAssemblyInstruction; override;
  end;

  { TTopazAssemblyInstructionVarDecl }

  TTopazAssemblyInstructionVarDecl = class(TTopazAssemblyInstruction)
  private
    FConstKind: TTopazAssemblyInstructionKind;
    FName: TTopazSourceString;
  public
    constructor Create(const AConstKind: TTopazAssemblyInstructionKind;
      const AName: TTopazSourceString);

    procedure Perform(const AVM: TTopazAssemblyVirtualMachine); override;
    function Clone: TTopazAssemblyInstruction; override;

    property ConstKind: TTopazAssemblyInstructionKind read FConstKind;
    property Name: TTopazSourceString read FName;
  end;

  { TTopazAssemblyInstructionVarSet }

  TTopazAssemblyInstructionVarSet = class(TTopazAssemblyInstruction)
  private
    FName: TTopazSourceString;
  public
    constructor Create(AName: TTopazSourceString);

    procedure Perform(const AVM: TTopazAssemblyVirtualMachine); override;
    function Clone: TTopazAssemblyInstruction; override;

    property Name: TTopazSourceString read FName;
  end;

  { TTopazAssemblyInstructionVarPop }

  TTopazAssemblyInstructionVarPop = class(TTopazAssemblyInstruction)
  private
    FName: TTopazSourceString;
  public
    constructor Create(AName: TTopazSourceString);

    procedure Perform(const AVM: TTopazAssemblyVirtualMachine); override;
    function Clone: TTopazAssemblyInstruction; override;

    property Name: TTopazSourceString read FName;
  end;

  { TTopazAssemblyInstructionVarClear }

  TTopazAssemblyInstructionVarClear = class(TTopazAssemblyInstruction)
  public
    constructor Create;

    procedure Perform(const AVM: TTopazAssemblyVirtualMachine); override;
    function Clone: TTopazAssemblyInstruction; override;
  end;

  { TTopazAssemblyInstructionSharedGet }

  TTopazAssemblyInstructionSharedGet = class(TTopazAssemblyInstruction)
  private
    FName: TTopazSourceString;
    FParentThread: Pointer;
  public
    constructor Create(const AName: TTopazSourceString); virtual;

    procedure Perform(const AVM: TTopazAssemblyVirtualMachine); override;
    function Clone: TTopazAssemblyInstruction; override;

    property Name: TTopazSourceString read FName;
    property ParentThread: Pointer read FParentThread write FParentThread;
  end;

  { TTopazAssemblyInstructionSharedSet }

  TTopazAssemblyInstructionSharedSet = class(TTopazAssemblyInstructionSharedGet)
  public
    constructor Create(const AName: TTopazSourceString); override;

    procedure Perform(const AVM: TTopazAssemblyVirtualMachine); override;
    function Clone: TTopazAssemblyInstruction; override;
  end;

  TTopazAssemblyInstructions = class(specialize TTopazObjectList<TTopazAssemblyInstruction>);
  TTopazAssemblyInstructionJumps = class(specialize TTopazMap<TTopazSourceString, SizeInt>);
  TTopazAssemblyInstructionJumpHistory = class(specialize TTopazList<SizeInt>);

  TTopazAssemblyInstructionSharedProc = procedure (const AVM: TTopazAssemblyVirtualMachine;
    const AName: TTopazSourceString; const AThread: Pointer) of object;

  { TTopazAssemblyVirtualMachineInstructionsPart }

  TTopazAssemblyVirtualMachineInstructionsPart = class
  private
    FJumpHistory: TTopazAssemblyInstructionJumpHistory;
    FJumps: TTopazAssemblyInstructionJumps;
  protected
    FJumpsCount: SizeInt;
  public
    constructor Create;
    destructor Destroy; override;

    property Jumps: TTopazAssemblyInstructionJumps read FJumps;
    property JumpHistory: TTopazAssemblyInstructionJumpHistory read FJumpHistory;
  end;

  TTopazAssemblyVirtualMachineInstructionsParts = class(specialize TTopazClassMap<Pointer, TTopazAssemblyVirtualMachineInstructionsPart>);

  { TTopazAssemblyVirtualMachine }

  TTopazAssemblyVirtualMachine = class
  private
    FHasJumpLimit: Boolean;
    FMemory: TTopazAssemblyConstants;
    FOnSharedGet: TTopazAssemblyInstructionSharedProc;
    FOnSharedSet: TTopazAssemblyInstructionSharedProc;
    FParts: TTopazAssemblyVirtualMachineInstructionsParts;
    FStack: TTopazAssemblyConstants;
    FVariables: TTopazAssemblyVariables;
  public
    constructor Create;
    destructor Destroy; override;

    function Execute(const AInstructions: TTopazAssemblyInstructions;
      out AErrorID: SizeInt; const AThread: Pointer): Boolean;
    procedure ExecuteFromFile(const AFileName: UnicodeString; const AThread: Pointer);

    property Variables: TTopazAssemblyVariables read FVariables;
    property Memory: TTopazAssemblyConstants read FMemory;
    property Stack: TTopazAssemblyConstants read FStack;
    property Parts: TTopazAssemblyVirtualMachineInstructionsParts read FParts;
    property HasJumpLimit: Boolean read FHasJumpLimit write FHasJumpLimit;
    property OnSharedGet: TTopazAssemblyInstructionSharedProc read FOnSharedGet write FOnSharedGet;
    property OnSharedSet: TTopazAssemblyInstructionSharedProc read FOnSharedSet write FOnSharedSet;
  end;

  function SafeClone(AStmts: TTopazAssemblyInstructions): TTopazAssemblyInstructions; overload;

implementation

uses Topaz.ErrorCodes;

function SafeClone(AStmts: TTopazAssemblyInstructions
  ): TTopazAssemblyInstructions;
var
  i: SizeInt;
begin
  if Assigned(AStmts) then begin
    Result := TTopazAssemblyInstructions.Create;
    for i := 0 to AStmts.Count-1 do
      Result.Add(AStmts[i].Clone);
  end else Result := nil;
end;

{ ETopazAssemblyInvalidInstruction }

constructor ETopazAssemblyInvalidInstruction.Create(const AID: SizeInt);
begin
  inherited Create(UnicodeFormat(TOPAZ_RS_RUNTIME_ASM_INVALID_INSTRUCTION_ID, [AID]));
end;

{ ETopazAssemblyInvalidFile }

constructor ETopazAssemblyInvalidFile.Create;
begin
  inherited Create(TOPAZ_RS_RUNTIME_ASM_INVALID_FILE);
end;

{ ETopazAssemblyHalt }

constructor ETopazAssemblyHalt.Create;
begin
  inherited Create(TOPAZ_RS_RUNTIME_ASM_HALT);
end;

{ TTopazAssemblyConstant }

function TTopazAssemblyConstant.IsCompatibile(
  const k: TTopazAssemblyInstructionKind): Boolean;
begin
  case Kind of
    aikI32..aikU64, aikChr, aikWchr: Result := k in [aikI32..aikU64, aikChr, aikWchr];
    aikF32, aikF64, aikBool: Result := k in [aikI32..aikBool];
    else Result := false;
  end;
end;

class function TTopazAssemblyConstant.EmptyConstant(
  const k: TTopazAssemblyInstructionKind): TTopazAssemblyConstant;
begin
  Result.Kind := k;

  Result.Fi32 := 0;
  Result.Fi64 := 0;
  Result.Fu32 := 0;
  Result.Fu64 := 0;
  Result.Ff32 := 0;
  Result.Ff64 := 0;
  Result.Fchr := #0;
  Result.Fwchr := #0;
  Result.Fbool := false;
end;

class operator TTopazAssemblyConstant.=(a, b: TTopazAssemblyConstant) r: Boolean;
begin
  r := a.Kind = b.Kind;

  if r then case a.Kind of
    aikI32: r := a.Fi32 = b.Fi32;
    aikI64: r := a.Fi64 = b.Fi64;
    aikU32: r := a.Fu32 = b.Fu32;
    aikU64: r := a.Fu64 = b.Fu64;
    aikF32: r := a.Ff32 = b.Ff32;
    aikF64: r := a.Ff64 = b.Ff64;
    aikChr: r := a.Fchr = b.Fchr;
    aikWchr: r := a.Fwchr = b.Fwchr;
    aikBool: r := a.Fbool = b.Fbool;
  end;
end;

class operator TTopazAssemblyConstant.:=(a: TTopazAssemblyConstant) r: LongInt;
begin
  case a.Kind of
    aikI32: Result := a.Fi32;
    aikI64: Result := a.Fi64;
    aikU32: Result := a.Fu32;
    aikU64: Result := a.Fu64;
    aikChr: Result := Ord(a.Fchr);
    aikWchr: Result := Ord(a.Fwchr);
    aikBool: Result := IfThen(a.Fbool, 1, 0);
    else raise ETopazAssemblyHalt.Create;
  end;
end;

class operator TTopazAssemblyConstant.:=(a: TTopazAssemblyConstant) r: Int64;
begin
  case a.Kind of
    aikI32: Result := a.Fi32;
    aikI64: Result := a.Fi64;
    aikU32: Result := a.Fu32;
    aikU64: Result := a.Fu64;
    aikChr: Result := Ord(a.Fchr);
    aikWchr: Result := Ord(a.Fwchr);
    aikBool: Result := IfThen(a.Fbool, 1, 0);
    else raise ETopazAssemblyHalt.Create;
  end;
end;

class operator TTopazAssemblyConstant.:=(a: TTopazAssemblyConstant) r: LongWord;
begin
  case a.Kind of
    aikI32: Result := a.Fi32;
    aikI64: Result := a.Fi64;
    aikU32: Result := a.Fu32;
    aikU64: Result := a.Fu64;
    aikChr: Result := Ord(a.Fchr);
    aikWchr: Result := Ord(a.Fwchr);
    aikBool: Result := IfThen(a.Fbool, 1, 0);
    else raise ETopazAssemblyHalt.Create;
  end;
end;

class operator TTopazAssemblyConstant.:=(a: TTopazAssemblyConstant) r: QWord;
begin
  case a.Kind of
    aikI32: Result := a.Fi32;
    aikI64: Result := a.Fi64;
    aikU32: Result := a.Fu32;
    aikU64: Result := a.Fu64;
    aikChr: Result := Ord(a.Fchr);
    aikWchr: Result := Ord(a.Fwchr);
    aikBool: Result := IfThen(a.Fbool, 1, 0);
    else raise ETopazAssemblyHalt.Create;
  end;
end;

class operator TTopazAssemblyConstant.:=(a: TTopazAssemblyConstant) r: Single;
begin
  case a.Kind of
    aikI32: Result := a.Fi32;
    aikI64: Result := a.Fi64;
    aikU32: Result := a.Fu32;
    aikU64: Result := a.Fu64;
    aikF32: Result := a.Ff32;
    aikF64: Result := a.Ff64;
    aikChr: Result := Ord(a.Fchr);
    aikWchr: Result := Ord(a.Fwchr);
    aikBool: Result := IfThen(a.Fbool, 1, 0);
    else raise ETopazAssemblyHalt.Create;
  end;
end;

class operator TTopazAssemblyConstant.:=(a: TTopazAssemblyConstant) r: Double;
begin
  case a.Kind of
    aikI32: Result := a.Fi32;
    aikI64: Result := a.Fi64;
    aikU32: Result := a.Fu32;
    aikU64: Result := a.Fu64;
    aikF32: Result := a.Ff32;
    aikF64: Result := a.Ff64;
    aikChr: Result := Ord(a.Fchr);
    aikWchr: Result := Ord(a.Fwchr);
    aikBool: Result := IfThen(a.Fbool, 1, 0);
    else raise ETopazAssemblyHalt.Create;
  end;
end;

class operator TTopazAssemblyConstant.:=(a: TTopazAssemblyConstant) r: Char;
begin
  case a.Kind of
    aikI32: Result := Chr(a.Fi32);
    aikI64: Result := Chr(a.Fi64);
    aikU32: Result := Chr(a.Fu32);
    aikU64: Result := Chr(a.Fu64);
    aikChr: Result := a.Fchr;
    aikWchr: Result := a.Fwchr;
    aikBool: Result := Chr(IfThen(a.Fbool, 1, 0));
    else raise ETopazAssemblyHalt.Create;
  end;
end;

class operator TTopazAssemblyConstant.:=(a: TTopazAssemblyConstant) r: WideChar;
begin
  case a.Kind of
    aikI32: Result := WideChar(a.Fi32);
    aikI64: Result := WideChar(a.Fi64);
    aikU32: Result := WideChar(a.Fu32);
    aikU64: Result := WideChar(a.Fu64);
    aikChr: Result := a.Fchr;
    aikWchr: Result := a.Fwchr;
    aikBool: Result := WideChar(IfThen(a.Fbool, 1, 0));
    else raise ETopazAssemblyHalt.Create;
  end;
end;

class operator TTopazAssemblyConstant.:=(a: TTopazAssemblyConstant) r: Boolean;
begin
  case a.Kind of
    aikI32: Result := a.Fi32 <> 0;
    aikI64: Result := a.Fi64 <> 0;
    aikU32: Result := a.Fu32 <> 0;
    aikU64: Result := a.Fu64 <> 0;
    aikF32: Result := a.Ff32 <> 0;
    aikF64: Result := a.Ff64 <> 0;
    aikChr: Result := Ord(a.Fchr) <> 0;
    aikWchr: Result := Ord(a.Fwchr) <> 0;
    aikBool: Result := a.Fbool;
    else raise ETopazAssemblyHalt.Create;
  end;
end;

{ TTopazAssemblyInstruction }

constructor TTopazAssemblyInstruction.Create(
  const AKind: TTopazAssemblyInstructionKind);
begin
  inherited Create;

  FKind := AKind;
end;

procedure TTopazAssemblyInstruction.Perform(
  const AVM: TTopazAssemblyVirtualMachine);
begin
  //
end;

function TTopazAssemblyInstruction.Clone: TTopazAssemblyInstruction;
begin
  Result := TTopazAssemblyInstruction.Create(FKind);
end;

{ TTopazAssemblyInstructionVarDecl }

constructor TTopazAssemblyInstructionVarDecl.Create(
  const AConstKind: TTopazAssemblyInstructionKind;
  const AName: TTopazSourceString);
begin
  inherited Create(aikVarDecl);

  FConstKind := AConstKind;
  FName := TopazUpperCase(AName);
end;

procedure TTopazAssemblyInstructionVarDecl.Perform(
  const AVM: TTopazAssemblyVirtualMachine);
begin
  AVM.Variables.Insert(FName, TTopazAssemblyConstant.EmptyConstant(FConstKind));
end;

function TTopazAssemblyInstructionVarDecl.Clone: TTopazAssemblyInstruction;
begin
  Result := TTopazAssemblyInstructionVarDecl.Create(FConstKind, FName);
end;

{ TTopazAssemblyInstructionVarSet }

constructor TTopazAssemblyInstructionVarSet.Create(AName: TTopazSourceString);
begin
  inherited Create(aikVarSet);

  FName := TopazUpperCase(AName);
end;

procedure TTopazAssemblyInstructionVarSet.Perform(
  const AVM: TTopazAssemblyVirtualMachine);
begin
  if AVM.Stack.Empty then
    raise ETopazAssemblyHalt.Create;

  AVM.Variables.Insert(FName, AVM.Stack.Last);
end;

function TTopazAssemblyInstructionVarSet.Clone: TTopazAssemblyInstruction;
begin
  Result := TTopazAssemblyInstructionVarSet.Create(FName);
end;

{ TTopazAssemblyInstructionVarPop }

constructor TTopazAssemblyInstructionVarPop.Create(AName: TTopazSourceString);
begin
  inherited Create(aikVarSet);

  FName := TopazUpperCase(AName);
end;

procedure TTopazAssemblyInstructionVarPop.Perform(
  const AVM: TTopazAssemblyVirtualMachine);
begin
  if not AVM.Variables.FindOnly(FName) then
    raise ETopazAssemblyHalt.Create;

  AVM.Variables.Remove(FName);
end;

function TTopazAssemblyInstructionVarPop.Clone: TTopazAssemblyInstruction;
begin
  Result := TTopazAssemblyInstructionVarPop.Create(FName);
end;

{ TTopazAssemblyInstructionVarClear }

constructor TTopazAssemblyInstructionVarClear.Create;
begin
  inherited Create(aikVarClear);
end;

procedure TTopazAssemblyInstructionVarClear.Perform(
  const AVM: TTopazAssemblyVirtualMachine);
begin
  AVM.Variables.Clear;
end;

function TTopazAssemblyInstructionVarClear.Clone: TTopazAssemblyInstruction;
begin
  Result := TTopazAssemblyInstructionVarClear.Create;
end;

{ TTopazAssemblyInstructionCalc }

procedure TTopazAssemblyInstructionCalc.Perform(
  const AVM: TTopazAssemblyVirtualMachine);
var
  c: array of TTopazAssemblyConstant;
  pom: TTopazAssemblyConstant;

  procedure CheckStack(const ANum: SizeInt);
  var
    i: SizeInt;
  begin
    if AVM.Stack.Count < ANum then
      raise ETopazAssemblyHalt.Create;

    SetLength(c, ANum);

    for i := 0 to ANum-1 do
      c[ANum-1-i] := AVM.Stack.Pop;
  end;

begin
  if FKind in [aikInc..aikPopcnt] then
    CheckStack(1)
  else if FKind in [aikAdd..aikMax] then
    CheckStack(2)
  else raise ETopazAssemblyHalt.Create;

  case FKind of
    aikAdd: begin
      pom := TTopazAssemblyConstant.EmptyConstant(c[0].Kind);
      case c[0].Kind of
        aikI32: pom.Fi32 := c[0].Fi32 + LongInt(c[1]);
        aikI64: pom.Fi64 := c[0].Fi64 + Int64(c[1]);
        aikU32: pom.Fu32 := c[0].Fu32 + LongWord(c[1]);
        aikU64: pom.Fu64 := c[0].Fu64 + QWord(c[1]);
        aikF32: pom.Ff32 := c[0].Ff32 + Single(c[1]);
        aikF64: pom.Ff64 := c[0].Ff64 + Double(c[1]);
        aikChr: pom.Fchr := Chr(Ord(c[0].Fchr) + Ord(Char(c[1])));
        aikWchr: pom.Fwchr := WideChar(Ord(c[0].Fwchr) + Ord(WideChar(c[1])));
        aikBool: pom.Fbool := IfThen(c[0].Fbool, 1, 0) + IfThen(Boolean(c[1]), 1, 0) <> 0;
      end;
      AVM.Stack.Add(pom);
    end;
    aikSub: begin
      pom := TTopazAssemblyConstant.EmptyConstant(c[0].Kind);
      case c[0].Kind of
        aikI32: pom.Fi32 := c[0].Fi32 - LongInt(c[1]);
        aikI64: pom.Fi64 := c[0].Fi64 - Int64(c[1]);
        aikU32: pom.Fu32 := c[0].Fu32 - LongWord(c[1]);
        aikU64: pom.Fu64 := c[0].Fu64 - QWord(c[1]);
        aikF32: pom.Ff32 := c[0].Ff32 - Single(c[1]);
        aikF64: pom.Ff64 := c[0].Ff64 - Double(c[1]);
        aikChr: pom.Fchr := Chr(Ord(c[0].Fchr) - Ord(Char(c[1])));
        aikWchr: pom.Fwchr := WideChar(Ord(c[0].Fwchr) - Ord(WideChar(c[1])));
        aikBool: pom.Fbool := IfThen(c[0].Fbool, 1, 0) - IfThen(Boolean(c[1]), 1, 0) <> 0;
      end;
      AVM.Stack.Add(pom);
    end;
    aikMul: begin
      pom := TTopazAssemblyConstant.EmptyConstant(c[0].Kind);
      case c[0].Kind of
        aikI32: pom.Fi32 := c[0].Fi32 * LongInt(c[1]);
        aikI64: pom.Fi64 := c[0].Fi64 * Int64(c[1]);
        aikU32: pom.Fu32 := c[0].Fu32 * LongWord(c[1]);
        aikU64: pom.Fu64 := c[0].Fu64 * QWord(c[1]);
        aikF32: pom.Ff32 := c[0].Ff32 * Single(c[1]);
        aikF64: pom.Ff64 := c[0].Ff64 * Double(c[1]);
        aikChr: pom.Fchr := Chr(Ord(c[0].Fchr) * Ord(Char(c[1])));
        aikWchr: pom.Fwchr := WideChar(Ord(c[0].Fwchr) * Ord(WideChar(c[1])));
        aikBool: pom.Fbool := IfThen(c[0].Fbool, 1, 0) * IfThen(Boolean(c[1]), 1, 0) <> 0;
      end;
      AVM.Stack.Add(pom);
    end;
    aikDiv: begin
      pom := TTopazAssemblyConstant.EmptyConstant(c[0].Kind);
      case c[0].Kind of
        aikI32: pom.Fi32 := c[0].Fi32 div LongInt(c[1]);
        aikI64: pom.Fi64 := c[0].Fi64 div Int64(c[1]);
        aikU32: pom.Fu32 := c[0].Fu32 div LongWord(c[1]);
        aikU64: pom.Fu64 := c[0].Fu64 div QWord(c[1]);
        aikF32: pom.Ff32 := c[0].Ff32 / Single(c[1]);
        aikF64: pom.Ff64 := c[0].Ff64 / Double(c[1]);
        aikChr: pom.Fchr := Chr(Ord(c[0].Fchr) div Ord(Char(c[1])));
        aikWchr: pom.Fwchr := WideChar(Ord(c[0].Fwchr) div Ord(WideChar(c[1])));
        aikBool: pom.Fbool := IfThen(c[0].Fbool, 1, 0) div IfThen(Boolean(c[1]), 1, 0) <> 0;
      end;
      AVM.Stack.Add(pom);
    end;
    aikShr: begin
      pom := TTopazAssemblyConstant.EmptyConstant(c[0].Kind);
      case c[0].Kind of
        aikI32: pom.Fi32 := c[0].Fi32 shr LongInt(c[1]);
        aikI64: pom.Fi64 := c[0].Fi64 shr Int64(c[1]);
        aikU32: pom.Fu32 := c[0].Fu32 shr LongWord(c[1]);
        aikU64: pom.Fu64 := c[0].Fu64 shr QWord(c[1]);
        aikF32: pom.Ff32 := c[0].Ff32 shr Single(c[1]);
        aikF64: pom.Ff64 := c[0].Ff64 shr Double(c[1]);
        aikChr: pom.Fchr := Chr(Ord(c[0].Fchr) shr Ord(Char(c[1])));
        aikWchr: pom.Fwchr := WideChar(Ord(c[0].Fwchr) shr Ord(WideChar(c[1])));
        aikBool: pom.Fbool := IfThen(c[0].Fbool, 1, 0) shr IfThen(Boolean(c[1]), 1, 0) <> 0;
      end;
      AVM.Stack.Add(pom);
    end;
    aikShl: begin
      pom := TTopazAssemblyConstant.EmptyConstant(c[0].Kind);
      case c[0].Kind of
        aikI32: pom.Fi32 := c[0].Fi32 shl LongInt(c[1]);
        aikI64: pom.Fi64 := c[0].Fi64 shl Int64(c[1]);
        aikU32: pom.Fu32 := c[0].Fu32 shl LongWord(c[1]);
        aikU64: pom.Fu64 := c[0].Fu64 shl QWord(c[1]);
        aikF32: pom.Ff32 := c[0].Ff32 shl Single(c[1]);
        aikF64: pom.Ff64 := c[0].Ff64 shl Double(c[1]);
        aikChr: pom.Fchr := Chr(Ord(c[0].Fchr) shl Ord(Char(c[1])));
        aikWchr: pom.Fwchr := WideChar(Ord(c[0].Fwchr) shl Ord(WideChar(c[1])));
        aikBool: pom.Fbool := IfThen(c[0].Fbool, 1, 0) shl IfThen(Boolean(c[1]), 1, 0) <> 0;
      end;
      AVM.Stack.Add(pom);
    end;
    aikPow: begin
      pom := TTopazAssemblyConstant.EmptyConstant(c[0].Kind);
      case c[0].Kind of
        aikI32: pom.Fi32 := c[0].Fi32 ** LongInt(c[1]);
        aikI64: pom.Fi64 := c[0].Fi64 ** Int64(c[1]);
        aikU32: pom.Fu32 := c[0].Fu32 ** LongWord(c[1]);
        aikU64: pom.Fu64 := c[0].Fu64 ** QWord(c[1]);
        aikF32: pom.Ff32 := c[0].Ff32 ** Single(c[1]);
        aikF64: pom.Ff64 := c[0].Ff64 ** Double(c[1]);
        aikChr: pom.Fchr := Chr(Ord(c[0].Fchr) ** Ord(Char(c[1])));
        aikWchr: pom.Fwchr := WideChar(Ord(c[0].Fwchr) ** Ord(WideChar(c[1])));
        aikBool: pom.Fbool := IfThen(c[0].Fbool, 1, 0) ** IfThen(Boolean(c[1]), 1, 0) <> 0;
      end;
      AVM.Stack.Add(pom);
    end;
    aikAnd: begin
      pom := TTopazAssemblyConstant.EmptyConstant(c[0].Kind);
      case c[0].Kind of
        aikI32: pom.Fi32 := c[0].Fi32 and LongInt(c[1]);
        aikI64: pom.Fi64 := c[0].Fi64 and Int64(c[1]);
        aikU32: pom.Fu32 := c[0].Fu32 and LongWord(c[1]);
        aikU64: pom.Fu64 := c[0].Fu64 and QWord(c[1]);
        aikF32: pom.Ff32 := c[0].Ff32 and Single(c[1]);
        aikF64: pom.Ff64 := c[0].Ff64 and Double(c[1]);
        aikChr: pom.Fchr := Chr(Ord(c[0].Fchr) and Ord(Char(c[1])));
        aikWchr: pom.Fwchr := WideChar(Ord(c[0].Fwchr) and Ord(WideChar(c[1])));
        aikBool: pom.Fbool := IfThen(c[0].Fbool, 1, 0) and IfThen(Boolean(c[1]), 1, 0) <> 0;
      end;
      AVM.Stack.Add(pom);
    end;
    aikOr: begin
      pom := TTopazAssemblyConstant.EmptyConstant(c[0].Kind);
      case c[0].Kind of
        aikI32: pom.Fi32 := c[0].Fi32 or LongInt(c[1]);
        aikI64: pom.Fi64 := c[0].Fi64 or Int64(c[1]);
        aikU32: pom.Fu32 := c[0].Fu32 or LongWord(c[1]);
        aikU64: pom.Fu64 := c[0].Fu64 or QWord(c[1]);
        aikF32: pom.Ff32 := c[0].Ff32 or Single(c[1]);
        aikF64: pom.Ff64 := c[0].Ff64 or Double(c[1]);
        aikChr: pom.Fchr := Chr(Ord(c[0].Fchr) or Ord(Char(c[1])));
        aikWchr: pom.Fwchr := WideChar(Ord(c[0].Fwchr) or Ord(WideChar(c[1])));
        aikBool: pom.Fbool := IfThen(c[0].Fbool, 1, 0) or IfThen(Boolean(c[1]), 1, 0) <> 0;
      end;
      AVM.Stack.Add(pom);
    end;
    aikXor: begin
      pom := TTopazAssemblyConstant.EmptyConstant(c[0].Kind);
      case c[0].Kind of
        aikI32: pom.Fi32 := c[0].Fi32 xor LongInt(c[1]);
        aikI64: pom.Fi64 := c[0].Fi64 xor Int64(c[1]);
        aikU32: pom.Fu32 := c[0].Fu32 xor LongWord(c[1]);
        aikU64: pom.Fu64 := c[0].Fu64 xor QWord(c[1]);
        aikF32: pom.Ff32 := c[0].Ff32 xor Single(c[1]);
        aikF64: pom.Ff64 := c[0].Ff64 xor Double(c[1]);
        aikChr: pom.Fchr := Chr(Ord(c[0].Fchr) xor Ord(Char(c[1])));
        aikWchr: pom.Fwchr := WideChar(Ord(c[0].Fwchr) xor Ord(WideChar(c[1])));
        aikBool: pom.Fbool := IfThen(c[0].Fbool, 1, 0) xor IfThen(Boolean(c[1]), 1, 0) <> 0;
      end;
      AVM.Stack.Add(pom);
    end;
    aikMin: begin
      pom := TTopazAssemblyConstant.EmptyConstant(c[0].Kind);
      case c[0].Kind of
        aikI32: pom.Fi32 := Min(c[0].Fi32, LongInt(c[1]));
        aikI64: pom.Fi64 := Min(c[0].Fi64, Int64(c[1]));
        aikU32: pom.Fu32 := Min(c[0].Fu32, LongWord(c[1]));
        aikU64: pom.Fu64 := Min(c[0].Fu64, QWord(c[1]));
        aikF32: pom.Ff32 := Min(c[0].Ff32, Single(c[1]));
        aikF64: pom.Ff64 := Min(c[0].Ff64, Double(c[1]));
        aikChr: pom.Fchr := Char(Min(Ord(c[0].Fchr), Ord(Char(c[1]))));
        aikWchr: pom.Fwchr := WideChar(Min(Ord(c[0].Fwchr), Ord(WideChar(c[1]))));
        aikBool: pom.Fbool := Min(IfThen(c[0].Fbool, 1, 0), IfThen(Boolean(c[1]), 1, 0)) <> 0;
      end;
      AVM.Stack.Add(pom);
    end;
    aikMax: begin
      pom := TTopazAssemblyConstant.EmptyConstant(c[0].Kind);
      case c[0].Kind of
        aikI32: pom.Fi32 := Max(c[0].Fi32, LongInt(c[1]));
        aikI64: pom.Fi64 := Max(c[0].Fi64, Int64(c[1]));
        aikU32: pom.Fu32 := Max(c[0].Fu32, LongWord(c[1]));
        aikU64: pom.Fu64 := Max(c[0].Fu64, QWord(c[1]));
        aikF32: pom.Ff32 := Max(c[0].Ff32, Single(c[1]));
        aikF64: pom.Ff64 := Max(c[0].Ff64, Double(c[1]));
        aikChr: pom.Fchr := Char(Max(Ord(c[0].Fchr), Ord(Char(c[1]))));
        aikWchr: pom.Fwchr := WideChar(Max(Ord(c[0].Fwchr), Ord(WideChar(c[1]))));
        aikBool: pom.Fbool := Max(IfThen(c[0].Fbool, 1, 0), IfThen(Boolean(c[1]), 1, 0)) <> 0;
      end;
      AVM.Stack.Add(pom);
    end;
    aikInc: begin
      pom := TTopazAssemblyConstant.EmptyConstant(c[0].Kind);
      case c[0].Kind of
        aikI32: pom.Fi32 := c[0].Fi32 + 1;
        aikI64: pom.Fi64 := c[0].Fi64 + 1;
        aikU32: pom.Fu32 := c[0].Fu32 + 1;
        aikU64: pom.Fu64 := c[0].Fu64 + 1;
        aikF32: pom.Ff32 := c[0].Ff32 + 1;
        aikF64: pom.Ff64 := c[0].Ff64 + 1;
        aikChr: pom.Fchr := Chr(Ord(c[0].Fchr) + 1);
        aikWchr: pom.Fwchr := WideChar(Ord(c[0].Fwchr) + 1);
        aikBool: pom.Fbool := IfThen(c[0].Fbool, 1, 0) + 1 <> 0;
      end;
      AVM.Stack.Add(pom);
    end;
    aikDec: begin
      pom := TTopazAssemblyConstant.EmptyConstant(c[0].Kind);
      case c[0].Kind of
        aikI32: pom.Fi32 := c[0].Fi32 - 1;
        aikI64: pom.Fi64 := c[0].Fi64 - 1;
        aikU32: pom.Fu32 := c[0].Fu32 - 1;
        aikU64: pom.Fu64 := c[0].Fu64 - 1;
        aikF32: pom.Ff32 := c[0].Ff32 - 1;
        aikF64: pom.Ff64 := c[0].Ff64 - 1;
        aikChr: pom.Fchr := Chr(Ord(c[0].Fchr) - 1);
        aikWchr: pom.Fwchr := WideChar(Ord(c[0].Fwchr) - 1);
        aikBool: pom.Fbool := IfThen(c[0].Fbool, 1, 0) - 1 <> 0;
      end;
      AVM.Stack.Add(pom);
    end;
    aikNeg: begin
      pom := TTopazAssemblyConstant.EmptyConstant(c[0].Kind);
      case c[0].Kind of
        aikI32: pom.Fi32 := -c[0].Fi32;
        aikI64: pom.Fi64 := -c[0].Fi64;
        aikU32: pom.Fu32 := -c[0].Fu32;
        aikU64: pom.Fu64 := -c[0].Fu64;
        aikF32: pom.Ff32 := -c[0].Ff32;
        aikF64: pom.Ff64 := -c[0].Ff64;
        aikChr: pom.Fchr := Chr(-Ord(c[0].Fchr));
        aikWchr: pom.Fwchr := WideChar(-Ord(c[0].Fwchr));
        aikBool: pom.Fbool := not c[0].Fbool;
      end;
      AVM.Stack.Add(pom);
    end;
    aikFloor: begin
      pom := TTopazAssemblyConstant.EmptyConstant(c[0].Kind);
      case c[0].Kind of
        aikI32: pom.Fi32 := c[0].Fi32;
        aikI64: pom.Fi64 := c[0].Fi64;
        aikU32: pom.Fu32 := c[0].Fu32;
        aikU64: pom.Fu64 := c[0].Fu64;
        aikF32: pom.Ff32 := Floor(c[0].Ff32);
        aikF64: pom.Ff64 := Floor(c[0].Ff64);
        aikChr: pom.Fchr := c[0].Fchr;
        aikWchr: pom.Fwchr := c[0].Fwchr;
        else raise ETopazAssemblyHalt.Create;
      end;
      AVM.Stack.Add(pom);
    end;
    aikCeil: begin
      pom := TTopazAssemblyConstant.EmptyConstant(c[0].Kind);
      case c[0].Kind of
        aikI32: pom.Fi32 := c[0].Fi32;
        aikI64: pom.Fi64 := c[0].Fi64;
        aikU32: pom.Fu32 := c[0].Fu32;
        aikU64: pom.Fu64 := c[0].Fu64;
        aikF32: pom.Ff32 := Ceil(c[0].Ff32);
        aikF64: pom.Ff64 := Ceil(c[0].Ff64);
        aikChr: pom.Fchr := c[0].Fchr;
        aikWchr: pom.Fwchr := c[0].Fwchr;
        else raise ETopazAssemblyHalt.Create;
      end;
      AVM.Stack.Add(pom);
    end;
    aikTrunc: begin
      pom := TTopazAssemblyConstant.EmptyConstant(c[0].Kind);
      case c[0].Kind of
        aikI32: pom.Fi32 := c[0].Fi32;
        aikI64: pom.Fi64 := c[0].Fi64;
        aikU32: pom.Fu32 := c[0].Fu32;
        aikU64: pom.Fu64 := c[0].Fu64;
        aikF32: pom.Ff32 := Trunc(c[0].Ff32);
        aikF64: pom.Ff64 := Trunc(c[0].Ff64);
        aikChr: pom.Fchr := c[0].Fchr;
        aikWchr: pom.Fwchr := c[0].Fwchr;
        else raise ETopazAssemblyHalt.Create;
      end;
      AVM.Stack.Add(pom);
    end;
    aikAbs: begin
      pom := TTopazAssemblyConstant.EmptyConstant(c[0].Kind);
      case c[0].Kind of
        aikI32: pom.Fi32 := Abs(c[0].Fi32);
        aikI64: pom.Fi64 := Abs(c[0].Fi64);
        aikU32: pom.Fu32 := c[0].Fu32;
        aikU64: pom.Fu64 := c[0].Fu64;
        aikF32: pom.Ff32 := Abs(c[0].Ff32);
        aikF64: pom.Ff64 := Abs(c[0].Ff64);
        aikChr: pom.Fchr := c[0].Fchr;
        aikWchr: pom.Fwchr := c[0].Fwchr;
        else raise ETopazAssemblyHalt.Create;
      end;
      AVM.Stack.Add(pom);
    end;
    aikSgn: begin
      pom := TTopazAssemblyConstant.EmptyConstant(c[0].Kind);
      case c[0].Kind of
        aikI32: pom.Fi32 := Sign(c[0].Fi32);
        aikI64: pom.Fi64 := Sign(c[0].Fi64);
        aikU32: pom.Fu32 := IfThen(c[0].Fu32 > 0, 1, 0);
        aikU64: pom.Fu64 := IfThen(c[0].Fu64 > 0, 1, 0);
        aikF32: pom.Ff32 := Sign(c[0].Ff32);
        aikF64: pom.Ff64 := Sign(c[0].Ff64);
        else raise ETopazAssemblyHalt.Create;
      end;
      AVM.Stack.Add(pom);
    end;
    aikPopcnt: begin
      pom := TTopazAssemblyConstant.EmptyConstant(c[0].Kind);
      case c[0].Kind of
        aikU32: pom.Fu32 := PopCnt(c[0].Fu32);
        aikU64: pom.Fu64 := PopCnt(c[0].Fu64);
        aikChr: pom.Fchr := Char(PopCnt(Ord(c[0].Fchr)));
        aikWchr: pom.Fwchr := WideChar(PopCnt(Ord(c[0].Fwchr)));
        else raise ETopazAssemblyHalt.Create;
      end;
      AVM.Stack.Add(pom);
    end;
  end;
end;

function TTopazAssemblyInstructionCalc.Clone: TTopazAssemblyInstruction;
begin
  Result := TTopazAssemblyInstructionCalc.Create(FKind);
end;

{ TTopazAssemblyInstructionSharedGet }

constructor TTopazAssemblyInstructionSharedGet.Create(
  const AName: TTopazSourceString);
begin
  inherited Create(aikSharedGet);

  FName := TopazUpperCase(AName);
  FParentThread := nil;
end;

procedure TTopazAssemblyInstructionSharedGet.Perform(
  const AVM: TTopazAssemblyVirtualMachine);
begin
  if Assigned(AVM.OnSharedGet) then
    AVM.OnSharedGet(AVM, FName, FParentThread);
end;

function TTopazAssemblyInstructionSharedGet.Clone: TTopazAssemblyInstruction;
begin
  Result := TTopazAssemblyInstructionSharedGet.Create(FName);
end;

{ TTopazAssemblyInstructionSharedSet }

constructor TTopazAssemblyInstructionSharedSet.Create(
  const AName: TTopazSourceString);
begin
  inherited Create(AName);

  FKind := aikSharedSet;
end;

procedure TTopazAssemblyInstructionSharedSet.Perform(
  const AVM: TTopazAssemblyVirtualMachine);
begin
  if Assigned(AVM.OnSharedSet) then
    AVM.OnSharedSet(AVM, FName, FParentThread);
end;

function TTopazAssemblyInstructionSharedSet.Clone: TTopazAssemblyInstruction;
begin
  Result := TTopazAssemblyInstructionSharedSet.Create(FName);
end;

{ TTopazAssemblyVirtualMachineInstructionsPart }

constructor TTopazAssemblyVirtualMachineInstructionsPart.Create;
begin
  inherited Create;

  FJumps := TTopazAssemblyInstructionJumps.Create();
  FJumpHistory := TTopazAssemblyInstructionJumpHistory.Create();
end;

destructor TTopazAssemblyVirtualMachineInstructionsPart.Destroy;
begin
  FJumpHistory.Free;
  FJumps.Free;

  inherited Destroy;
end;

{ TTopazAssemblyVirtualMachine }

constructor TTopazAssemblyVirtualMachine.Create;
begin
  inherited Create;

  FVariables := TTopazAssemblyVariables.Create();
  FMemory := TTopazAssemblyConstants.Create();
  FStack := TTopazAssemblyConstants.Create();
  FParts := TTopazAssemblyVirtualMachineInstructionsParts.Create;

  FHasJumpLimit := true;
  FOnSharedGet := nil;
  FOnSharedSet := nil;
end;

destructor TTopazAssemblyVirtualMachine.Destroy;
begin
  FParts.Free;
  FStack.Free;
  FMemory.Free;
  FVariables.Free;

  inherited Destroy;
end;

function TTopazAssemblyVirtualMachine.Execute(
  const AInstructions: TTopazAssemblyInstructions; out AErrorID: SizeInt;
  const AThread: Pointer): Boolean;
var
  i, psize: SizeInt;
  part: TTopazAssemblyVirtualMachineInstructionsPart;
  cs: TCriticalSection;
begin
  Result := true;
  if not Assigned(AInstructions) or AInstructions.Empty then exit;

  try

    while FParts.FindOnly(AThread) do
      TThread.Sleep(1);

    AErrorID := -1;

    part := TTopazAssemblyVirtualMachineInstructionsPart.Create;
    FParts.Insert(AThread, part);
    try
      for i := 0 to AInstructions.Count-1 do begin
        if AInstructions[i].Kind = aikLabel then
          ;//FJumps[];
      end;

      i := 0;

      while i < AInstructions.Count do begin
        if not Assigned(AInstructions[i]) then
          raise ETopazAssemblyHalt.Create;

        psize := part.FJumpHistory.Count;

        if AInstructions[i] is TTopazAssemblyInstructionSharedGet then // GET or SET
          TTopazAssemblyInstructionSharedGet(AInstructions[i]).ParentThread := AThread;

        cs := TCriticalSection.Create;
        try
          cs.Enter;
          AInstructions[i].Perform(self);
          cs.Leave;
        finally
          cs.Free;
        end;

        if FHasJumpLimit and (part.FJumpsCount >= TASM_JUMP_LIMIT) then
          raise ETopazAssemblyHalt.Create;

        if part.FJumpHistory.Count >= psize then Inc(i);
      end;
    finally
      FParts.Remove(AThread);
    end;
  except
    on Exception do begin
      Result := false;
      AErrorID := i+1;
    end;
  end;
end;

procedure TTopazAssemblyVirtualMachine.ExecuteFromFile(
  const AFileName: UnicodeString; const AThread: Pointer);
var
  instr: TTopazAssemblyInstructions = nil;
  id: SizeInt;
begin
  if not FileExists(AFileName) then
    raise ETopazAssemblyInvalidFile.Create;

  //

  if not Execute(instr, id, AThread) then
    raise ETopazAssemblyInvalidInstruction.Create(id);
end;

end.

