unit Topaz.TopazAssembly;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, Topaz.SourceUtils, Topaz.FastContainers;

const
  TASM_JUMP_LIMIT = High(SizeInt) - 1;

type

  { ETopazAssemblyHalt }

  ETopazAssemblyHalt = class(ETopazException)
  public
    constructor Create;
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
    aikInc = $21,
    aikDec = $22,
    aikNeg = $23,
    aikMin = $24,
    aikMax = $25,
    aikFloor = $26,
    aikCeil = $27,
    aikTrunc = $28,
    aikAbs = $29,
    aikSgn = $30,
    aikPopcnt = $31,

    aikVarDecl = $50,
    aikVarSet = $51,
    aikVarShare = $52,
    aikVarPop = $53,
    aikVarClear = $54,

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

    aikCalc = $90,

    aikLabel = $A0,
    aikCall = $A1,
    aikJump = $A2,
    aikReturn = $A3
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

  { TTopazAssemblyInstruction }

  TTopazAssemblyInstruction = packed class
  private
    FKind: TTopazAssemblyInstructionKind;
  public
    constructor Create(const AKind: TTopazAssemblyInstructionKind);

    procedure Perform(const AVM: TTopazAssemblyVirtualMachine); virtual;

    property Kind: TTopazAssemblyInstructionKind read FKind;
  end;

  TTopazAssemblyInstructions = class(specialize TTopazObjectList<TTopazAssemblyInstruction>);
  TTopazAssemblyInstructionJumps = class(specialize TTopazMap<TTopazSourceString, SizeInt>);
  TTopazAssemblyInstructionJumpHistory = class(specialize TTopazList<SizeInt>);

  { TTopazAssemblyVirtualMachine }

  TTopazAssemblyVirtualMachine = class
  private
    FHasJumpLimit: Boolean;
    FJumpHistory: TTopazAssemblyInstructionJumpHistory;
    FJumps: TTopazAssemblyInstructionJumps;
    FMemory: TTopazAssemblyConstants;
    FStack: TTopazAssemblyConstants;
    FVariables: TTopazAssemblyVariables;
    FJumpsCount: SizeInt;
  public
    constructor Create;
    destructor Destroy; override;

    function Execute(const AInstructions: TTopazAssemblyInstructions): Boolean;

    property Variables: TTopazAssemblyVariables read FVariables;
    property Memory: TTopazAssemblyConstants read FMemory;
    property Stack: TTopazAssemblyConstants read FStack;
    property Jumps: TTopazAssemblyInstructionJumps read FJumps;
    property JumpHistory: TTopazAssemblyInstructionJumpHistory read FJumpHistory;
    property HasJumpLimit: Boolean read FHasJumpLimit write FHasJumpLimit;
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

    property ConstKind: TTopazAssemblyInstructionKind read FConstKind;
    property Name: TTopazSourceString read FName;
  end;

implementation

uses Math;

{ ETopazAssemblyHalt }

constructor ETopazAssemblyHalt.Create;
begin
  inherited Create('TopazAssembly Halt');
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
    else Result := 0;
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
    else Result := 0;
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
    else Result := 0;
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
    else Result := 0;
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
    else Result := 0;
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
    else Result := 0;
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
    else Result := #0;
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
    else Result := #0;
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
    else Result := false;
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

{ TTopazAssemblyVirtualMachine }

constructor TTopazAssemblyVirtualMachine.Create;
begin
  inherited Create;

  FVariables := TTopazAssemblyVariables.Create();
  FMemory := TTopazAssemblyConstants.Create();
  FStack := TTopazAssemblyConstants.Create();
  FJumps := TTopazAssemblyInstructionJumps.Create();
  FJumpHistory := TTopazAssemblyInstructionJumpHistory.Create();

  FHasJumpLimit := true;
end;

destructor TTopazAssemblyVirtualMachine.Destroy;
begin
  FJumpHistory.Free;
  FJumps.Free;
  FStack.Free;
  FMemory.Free;
  FVariables.Free;

  inherited Destroy;
end;

function TTopazAssemblyVirtualMachine.Execute(
  const AInstructions: TTopazAssemblyInstructions): Boolean;
var
  i, psize: SizeInt;
begin
  Result := true;

  try
    i := 0;
    FJumpsCount := 0;

    FJumps.Clear;
    FJumpHistory.Clear;

    while i < AInstructions.Count do begin
      if not Assigned(AInstructions[i]) then
        raise ETopazAssemblyHalt.Create;

      psize := FJumpHistory.Count;
      AInstructions[i].Perform(self);

      if FHasJumpLimit and (FJumpsCount >= TASM_JUMP_LIMIT) then
        raise ETopazAssemblyHalt.Create;

      if FJumpHistory.Count >= psize then Inc(i);
    end;
  except
    on Exception do Result := false;
  end;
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

end.

