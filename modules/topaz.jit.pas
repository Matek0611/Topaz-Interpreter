{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Inbuilt Topaz JIT Compiler Features

  * Currently for Windows/Linux/macOS, 64-bit, x64_86 & AArch64.
}

unit Topaz.JIT;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}
{$WARN 4055 off : Conversion between ordinals and pointers is not portable}

interface

uses
  Classes, SysUtils, Math,
  Topaz.SourceUtils, Topaz.ErrorCodes, Topaz.Parser.Common,
  Topaz.Parser.Expressions, Topaz.Parser.Statements;

type

  { TTopazExecutableMemory }

  TTopazExecutableMemory = class
  private
    FAddress: Pointer;
    FCode: TTopazJITCode;
    FSize: SizeUInt;
    FMemory: TByteArray;
    FProtected: Boolean;
  public
    constructor Create(ACode: TTopazJITCode; AMemory: TByteArray);
    destructor Destroy; override;

    function Valid: Boolean;
    function Protect: Boolean;
    procedure UpdateCode;

    property Code: TTopazJITCode read FCode;
    property Address: Pointer read FAddress;
    property Size: SizeUInt read FSize;
  end;

  { TTopazNativeEmitterLocal }

  TTopazNativeEmitterLocal = packed record
  public
    BaseOffset: SizeInt;
    Size: SizeInt;
    Count: SizeInt;
    IsFloat: Boolean;
  public
    constructor Create(ABaseOffset, ASize, ACount: SizeInt; AIsFloat: Boolean);

    function ReservedSpace: SizeInt;
  end;

  TTopazNativeEmitterLocals = array of TTopazNativeEmitterLocal;
  TTopazNativeEmitterInstruction = {$ifdef CPUAARCH64}Cardinal{$else}Byte{$endif};
  TTopazNativeEmitterRegister = (erIntFirst, erIntSecond, erIntResult,
    erFloatFirst, erFloatSecond, erFloatResult);

const
  TOPAZ_SUPPORTED_NATIVE_TYPES = [okByte..okWideChar, okEnum];
  TOPAZ_NATIVE_MAX_FUNC_ARGS = High(Byte);
  TOPAZ_STACK_ALIGNMENT = 16;
  TOPAZ_MAX_CALL_DEPTH = 3000;

  procedure EmitMachineCode(AVM: TObject; AStatement: TTopazNativeStatement;
    AMemory: TByteArray; out ACompiledCode: TTopazJITCode);

  function IsTypeSupportedNatively(const AType: TTopazObjectKind): Boolean;
  function IsTypeUnsupportedNatively(const AType: TTopazObjectKind): Boolean;
  function IsNativeTopazSupported: Boolean;

implementation

uses
  Topaz.ByteCode.Emitter, Topaz.ByteCode.Interpreter,
{$ifdef Windows}
  Windows;
{$else}
  BaseUnix, Unix, UnixType;

const
  _SC_PAGESIZE = 30;

function sysconf(i: cint): clong; cdecl; external name 'sysconf';

{$endif}

type

  { TTopazNativeEmitter }

  TTopazNativeEmitter = class // use once
  private
    FVM: TTopazXVirtualMachine;
    FLocals: TTopazNativeEmitterLocals;
  protected
    procedure AddLocal(AType: TTopazXType; ACount: SizeInt = 1);
    function LocalFullSize: Int32;

    function Reserve(var ACode: TTopazJITCode; AInstructions: SizeInt): SizeInt;
    procedure SetInstruction(var ACode: TTopazJITCode; APosition: SizeInt;
      AInstruction: TTopazNativeEmitterInstruction);
    procedure AddInstruction(var ACode: TTopazJITCode; AInstruction: TTopazNativeEmitterInstruction); inline;
    procedure AddInstructions(var ACode: TTopazJITCode; AInstructions: array of TTopazNativeEmitterInstruction);
    procedure Return(var ACode: TTopazJITCode); inline;
    procedure InitializeFunction(var ACode: TTopazJITCode);
    procedure FinalizeFunction(var ACode: TTopazJITCode); inline;
    procedure Push(var ACode: TTopazJITCode; ARegister: TTopazNativeEmitterRegister;
      AAddress: Pointer);
    procedure PushLocal(var ACode: TTopazJITCode; ARegister: TTopazNativeEmitterRegister;
      AIndex, ASubIndex: SizeInt);
    procedure PushConst(var ACode: TTopazJITCode; ARegister: TTopazNativeEmitterRegister;
      AObject: TTopazXObject);
  public
    constructor Create(AVM: TTopazXVirtualMachine);

    function Emit(AStatement: TTopazNativeStatement; AMemory: TByteArray): TTopazJITCode;
  end;

{ TTopazNativeEmitter }

procedure TTopazNativeEmitter.AddLocal(AType: TTopazXType; ACount: SizeInt);
var
  boffset: SizeInt = 0;
begin
  if Length(FLocals) > 0 then
    with FLocals[High(FLocals)] do
      boffset := BaseOffset + ReservedSpace;

  SetLength(FLocals, Length(FLocals) + 1);
  FLocals[High(FLocals)] := TTopazNativeEmitterLocal.Create(boffset, AType.TypeSize, ACount, AType.CurrentKind in [okSingle, okDouble, okCurrency]);
end;

function TTopazNativeEmitter.LocalFullSize: Int32;
begin
  Result := 0;

  if Length(FLocals) > 0 then
    with FLocals[High(FLocals)] do
      Result := BaseOffset + ReservedSpace;

  Result := Ceil(Result / TOPAZ_STACK_ALIGNMENT) * TOPAZ_STACK_ALIGNMENT;
end;

function TTopazNativeEmitter.Reserve(var ACode: TTopazJITCode;
  AInstructions: SizeInt): SizeInt;
begin
  Result := Length(ACode);
  SetLength(ACode, Length(ACode) + AInstructions {$ifdef CPUAARCH64}* SizeOf(TTopazNativeEmitterInstruction){$endif});
end;

procedure TTopazNativeEmitter.SetInstruction(var ACode: TTopazJITCode;
  APosition: SizeInt; AInstruction: TTopazNativeEmitterInstruction);
begin
  {$ifdef CPUAARCH64}
    Move(AInstruction, ACode[APosition], SizeOf(TTopazNativeEmitterInstruction));
  {$else}
    ACode[APosition] := AInstruction;
  {$endif}
end;

procedure TTopazNativeEmitter.AddInstruction(var ACode: TTopazJITCode;
  AInstruction: TTopazNativeEmitterInstruction);
begin
  SetInstruction(ACode, Reserve(ACode, 1), AInstruction);
end;

procedure TTopazNativeEmitter.AddInstructions(var ACode: TTopazJITCode;
  AInstructions: array of TTopazNativeEmitterInstruction);
var
  i: SizeInt;
begin
  for i := Low(AInstructions) to High(AInstructions) do
    AddInstruction(ACode, AInstructions[i]);
end;

procedure TTopazNativeEmitter.Return(var ACode: TTopazJITCode);
const
  OP_RET =
    {$ifdef CPUAARCH64}
      $D65F03C0
    {$else}
      $C3
    {$endif};
begin
  AddInstruction(ACode, OP_RET);
end;

procedure TTopazNativeEmitter.InitializeFunction(var ACode: TTopazJITCode);
{$ifdef CPUAARCH64}
var
  lsize: Int32;
{$endif}
begin
  if Length(FLocals) < 1 then
    exit;

  {$ifdef CPUAARCH64}
    lsize := LocalFullSize;

    AddInstructions(ACode, [
      $A9BF7BFD, // stp x29, x30, [sp, -16]!
      $910000FD // mov x29, sp
    ]);
    Push(ACode, erIntFirst, @lsize);
    AddInstruction(ACode, $CB0100D1 { sub sp, sp, x1 });
  {$else}
    AddInstructions(ACode, [
      $55, // push rbp
      $48, $89, $E5, // mov rbp, rsp
      $48, $8D, $64, $24 // lea rsp, [rsp ...
    ]);
    AddInstructions(ACode, LongRec(Int32(-LocalFullSize)).Bytes); // ... - LocalFullSize]
  {$endif}
end;

procedure TTopazNativeEmitter.FinalizeFunction(var ACode: TTopazJITCode);
begin
  if Length(FLocals) < 1 then
    exit;

  {$ifdef CPUAARCH64}
    AddInstructions(ACode, [
      $FD830091, // mov sp, x29
      $A9C37BFD // ldp x29, x30, [sp], 16
    ]);
  {$else}
    AddInstructions(ACode, [
      $48, $89, $EC, // mov rsp, rbp
      $5D // pop rbp
    ]);
  {$endif}
end;

procedure TTopazNativeEmitter.Push(var ACode: TTopazJITCode;
  ARegister: TTopazNativeEmitterRegister; AAddress: Pointer);
{$ifdef CPUAARCH64}
const
  OP_MOVZ_LSL48 = %11010010111000000000000000000000;
  OP_MOVK_LSL32 = %11110010110000000000000000000000;
  OP_MOVK_LSL16 = %11110010101000000000000000000000;
  OP_MOVK_LSL0  = %11110010100000000000000000000000;
{$endif}
begin
  {$ifdef CPUAARCH64}
    // e.g. AAddress = 0xAAAABBBBCCCCDDDD
    // movz x0, #0xAAAA, lsl #48
    // movk x0, #0xBBBB, lsl #32
    // movk x0, #0xCCCC, lsl #16
    // movk x0, #0xDDDD, lsl #0
    // ldr x0, [x0]
    AddInstructions(ACode, [
      OP_MOVZ_LSL48 or (Int64Rec(PtrUInt(AAddress)).Words[3] << 5),
      OP_MOVK_LSL32 or (Int64Rec(PtrUInt(AAddress)).Words[2] << 5),
      OP_MOVK_LSL16 or (Int64Rec(PtrUInt(AAddress)).Words[1] << 5),
      OP_MOVK_LSL0  or (Int64Rec(PtrUInt(AAddress)).Words[0] << 5),
      $F9400000
    ]);

    case ARegister of
      erIntFirst:
        // mov x1, x0
        AddInstruction(ACode, $AA0003E1);
      erIntSecond:
        // mov x2, x0
        AddInstruction(ACode, $AA0003E2);
      erFloatFirst:
        // scvtf d1, x0
        AddInstruction(ACode, $9E620001);
      erFloatSecond:
        // scvtf d2, x0
        AddInstruction(ACode, $9E620002);
      erFloatResult:
        // scvtf d0, x0
        AddInstruction(ACode, $9E620000);
    end;
  {$else}
    // movabs rax, ds:AAddress
    AddInstructions(ACode, [$48, $A1]);
    AddInstructions(ACode, Int64Rec(PtrUInt(AAddress)).Bytes);

    case ARegister of
      erIntFirst:
        // mov rcx, QWORD PTR [rax]
        AddInstructions(ACode, [$48, $8B, $08]);
      erIntSecond:
        // mov rdx, QWORD PTR [rax]
        AddInstructions(ACode, [$48, $8B, $10]);
      erFloatFirst:
        // movsd xmm1, QWORD PTR [rax]
        AddInstructions(ACode, [$F2, $0F, $10, $08]);
      erFloatSecond:
        // movsd xmm2, QWORD PTR [rax]
        AddInstructions(ACode, [$F2, $0F, $10, $10]);
      erFloatResult:
        // movsd xmm0, QWORD PTR [rax]
        AddInstructions(ACode, [$F2, $0F, $10, $00]);
    end;
  {$endif}
end;

procedure TTopazNativeEmitter.PushLocal(var ACode: TTopazJITCode;
  ARegister: TTopazNativeEmitterRegister; AIndex, ASubIndex: SizeInt);
begin
  if (AIndex < 0) or (ASubIndex < 0) or (AIndex >= Length(FLocals)) or (ASubIndex >= FLocals[AIndex].Count) then
    raise ETopazRuntimeError.Create(recInvalidLocalParam, [AIndex, ASubIndex]);

  {$ifdef CPUAARCH64}
    // sub ...
  {$else}
    // rsp-...
  {$endif}
end;

procedure TTopazNativeEmitter.PushConst(var ACode: TTopazJITCode;
  ARegister: TTopazNativeEmitterRegister; AObject: TTopazXObject);
begin
  if not Assigned(AObject) or not Assigned(AObject.Data) then
    raise ETopazRuntimeError.Create(recInvalidObject, []);

  Push(ACode, ARegister, AObject.Data);
end;

constructor TTopazNativeEmitter.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;

  FVM := AVM;
  FLocals := nil;
end;

function TTopazNativeEmitter.Emit(AStatement: TTopazNativeStatement; AMemory:
  TByteArray): TTopazJITCode;

  function FindReturnType: TTopazXType;
  begin
    if not FVM.GlobalTypes.FindOnly(Hash(TopazUpperCase(AStatement.Returns.Term)), Result) then
      raise ETopazSyntaxError.Create(AStatement.Returns.StartPos, AStatement.Returns.EndPos, secIdentifierNotFound, [AStatement.Returns.Term]);

    if IsTypeUnsupportedNatively(Result.CurrentKind) then
      raise ETopazSyntaxError.Create(AStatement.Returns.StartPos, AStatement.Returns.EndPos, secUnsupportedNativeType, [AStatement.Returns.Term]);
  end;

  procedure AddLocals;
  var
    i: SizeInt;
    typ: TTopazXType;
  begin
    for i := 0 to AStatement.Params.Count-1 do begin
      if not FVM.GlobalTypes.FindOnly(Hash(TopazUpperCase(AStatement.Params[i].Term)), typ) then
        raise ETopazSyntaxError.Create(AStatement.Params[i].StartPos, AStatement.Params[i].EndPos, secIdentifierNotFound, [AStatement.Params[i].Term]);

      if IsTypeUnsupportedNatively(typ.CurrentKind) then
        raise ETopazSyntaxError.Create(AStatement.Params[i].StartPos, AStatement.Params[i].EndPos, secUnsupportedNativeType, [AStatement.Params[i].Term]);

      AddLocal(typ, AStatement.ParamCounts[i]);
    end;
  end;

var
  returns: TTopazXType = nil;
begin
  Result := nil;
  returns := FindReturnType;
  AddLocals;
  InitializeFunction(Result);


  FinalizeFunction(Result);
  Return(Result);
end;

{ Functions }

procedure EmitMachineCode(AVM: TObject; AStatement: TTopazNativeStatement;
  AMemory: TByteArray; out ACompiledCode: TTopazJITCode);
var
  emitter: TTopazNativeEmitter;
begin
  ACompiledCode := nil;

  if not Assigned(AVM) or not Assigned(AStatement) or not (AVM is TTopazXVirtualMachine) then
    exit;

  emitter := TTopazNativeEmitter.Create(TTopazXVirtualMachine(AVM));
  try
    ACompiledCode := emitter.Emit(AStatement, AMemory);
  finally
    emitter.Free;
  end;
end;

function IsTypeSupportedNatively(const AType: TTopazObjectKind): Boolean;
begin
  Result := AType in TOPAZ_SUPPORTED_NATIVE_TYPES;
end;

function IsTypeUnsupportedNatively(const AType: TTopazObjectKind): Boolean;
begin
  Result := not IsTypeSupportedNatively(AType);
end;

function IsNativeTopazSupported: Boolean;
begin
  Result :=
    {$if defined(CPU64) and (defined(CPUAARCH64) or defined(CPUX86_64))}
      True
    {$else}
      False
    {$endif};
end;

{ TTopazExecutableMemory }

constructor TTopazExecutableMemory.Create(ACode: TTopazJITCode;
  AMemory: TByteArray);

  function GetPageSize: SizeUInt;
  {$ifdef Windows}
  var
    SysInfo: TSystemInfo;
  {$endif}
  begin
    {$ifdef Windows}
      GetSystemInfo(SysInfo{%H-});
      Result := SysInfo.dwPageSize;
    {$else}
      Result := sysconf(_SC_PAGESIZE);
    {$endif}
  end;

  function GetMemorySize: SizeUInt;
  var
    psize: SizeUInt;
  begin
    psize := GetPageSize;
    Result := (Length(ACode) + psize - 1) and not (psize - 1);
  end;

begin
  FCode := ACode;
  FMemory := AMemory;
  FAddress := nil;
  FSize := GetMemorySize;
  FProtected := false;

  FAddress :=
    {$ifdef Windows}
      VirtualAlloc(nil, FSize, MEM_COMMIT or MEM_RESERVE, PAGE_READWRITE);
    {$else}
      FpMmap(nil, Size, PROT_READ or PROT_WRITE, MAP_PRIVATE or MAP_ANONYMOUS, -1, 0);

      if FAddress = MAP_FAILED then
        FAddress := nil;
    {$endif}

  UpdateCode;
end;

destructor TTopazExecutableMemory.Destroy;

  function TryFree: Boolean;
  begin
    Result :=
      {$ifdef Windows}
        VirtualFree(FAddress, 0, MEM_RELEASE);
      {$else}
        FpMunmap(FAddress, FSize) = 0;
      {$endif}
  end;

begin
  if Valid and not TryFree then
    raise ETopazRuntimeError.Create(recVirtualMemory, []);

  inherited Destroy;
end;

function TTopazExecutableMemory.Valid: Boolean;
begin
  Result := Assigned(FAddress) and (FSize > 0);
end;

function TTopazExecutableMemory.Protect: Boolean;
{$ifdef Windows}
var
  OldProtect: Cardinal = 0;
{$endif}
begin
  if FProtected then
    exit(true);
  if not Valid then
    exit(false);

  Result :=
    {$ifdef Windows}
      VirtualProtect(FAddress, Length(FCode), PAGE_EXECUTE_READWRITE, OldProtect);
    {$else}
      FpMProtect(FAddress, Length(FCode), PROT_READ or PROT_WRITE or PROT_EXEC) = 0;
    {$endif}

  FProtected := Result;
end;

procedure TTopazExecutableMemory.UpdateCode;
begin
  if not Valid then
    exit;

  Move(FCode, FAddress^, Length(FCode));
end;

{ TTopazNativeEmitterLocal }

constructor TTopazNativeEmitterLocal.Create(ABaseOffset, ASize, ACount: SizeInt;
  AIsFloat: Boolean);
begin
  BaseOffset := ABaseOffset;
  Size := ASize;
  Count := ACount;
  IsFloat := AIsFloat;
end;

function TTopazNativeEmitterLocal.ReservedSpace: SizeInt;
begin
  Result := Size * Count;
end;

end.

