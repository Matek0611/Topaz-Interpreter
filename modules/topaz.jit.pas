{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Inbuilt Topaz JIT Compiler Features

  * Currently for Windows/Linux/macOS 64-bit.
}

unit Topaz.JIT;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils,
  Topaz.SourceUtils, Topaz.ErrorCodes, Topaz.Parser.Common,
  Topaz.Parser.Expressions, Topaz.Parser.Statements,
  Topaz.ByteCode.Interpreter;

type

  { TTopazExecutableMemory }

  TTopazExecutableMemory = class
  private
    FAddress: Pointer;
    FCode: TTopazJITCode;
    FSize: SizeUInt;
    FMemory: TByteArray;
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
    Index: SizeInt;
    Size: SizeInt;
    Count: SizeInt;
    IsFloat: Boolean;
  public
    constructor Create(AIndex, ASize, ACount: SizeInt; AIsFloat: Boolean);
  end;

  TTopazNativeEmitterLocals = array of TTopazNativeEmitterLocal;
  TTopazNativeEmitterInstruction = {$ifdef CPUAARCH64}Cardinal{$else}Byte{$endif};
  TTopazNativeEmitterRegister = (erIntFirst, erIntSecond, erIntResult,
    erFloatFirst, erFloatSecond, erFloatResult);

  { TTopazNativeEmitter }

  TTopazNativeEmitter = class // use once
  private
    FVM: TTopazXVirtualMachine;
    FMemory: TByteArray;
    FLocals: TTopazNativeEmitterLocals;
  protected
    procedure AddLocal(AType: TTopazXType; ACount: SizeInt = 1);

    function Reserve(var ACode: TTopazJITCode; AInstructions: SizeInt): SizeInt;
    procedure SetInstruction(var ACode: TTopazJITCode; APosition: SizeInt;
      AInstruction: TTopazNativeEmitterInstruction);
    procedure Return(var ACode: TTopazJITCode);
    procedure PushLocal(var ACode: TTopazJITCode; ARegister: TTopazNativeEmitterRegister;
      AIndex, ASubIndex: SizeInt);
    procedure PushConst(var ACode: TTopazJITCode; ARegister: TTopazNativeEmitterRegister;
      AObject: TTopazXObject);
  public
    constructor Create(AVM: TTopazXVirtualMachine);

    function Emit(AStatement: TTopazNativeStatement): TTopazJITCode;
  end;

implementation

uses
  Topaz.ByteCode.Emitter,
{$ifdef Windows}
  Windows;
{$else}
  BaseUnix, Unix, UnixType;
{$endif}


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
  if not Valid then
    exit;

  Result :=
    {$ifdef Windows}
      VirtualProtect(FAddress, Length(FCode), PAGE_EXECUTE_READWRITE, OldProtect);
    {$else}
      FpMProtect(FAddress, Length(FCode), PROT_READ or PROT_WRITE or PROT_EXEC) = 0;
    {$endif}
end;

procedure TTopazExecutableMemory.UpdateCode;
begin
  if not Valid then
    exit;

  Move(FCode, FAddress^, Length(FCode));
end;

{ TTopazNativeEmitterLocal }

constructor TTopazNativeEmitterLocal.Create(AIndex, ASize, ACount: SizeInt;
  AIsFloat: Boolean);
begin
  Index := AIndex;
  Size := ASize;
  Count := ACount;
  IsFloat := AIsFloat;
end;

{ TTopazNativeEmitter }

procedure TTopazNativeEmitter.AddLocal(AType: TTopazXType; ACount: SizeInt);
begin
  SetLength(FLocals, Length(FLocals) + 1);
  FLocals[High(FLocals)] := TTopazNativeEmitterLocal.Create(Length(FMemory), AType.TypeSize, ACount, AType.CurrentKind in [okSingle, okDouble, okCurrency]);
  SetLength(FMemory, Length(FMemory) + AType.TypeSize * ACount);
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

procedure TTopazNativeEmitter.Return(var ACode: TTopazJITCode);
const
  OP_RET =
    {$ifdef CPUAARCH64}
      $D65F03C0
    {$else}
      $C3
    {$endif};
begin
  SetInstruction(ACode, Reserve(ACode, 1), OP_RET);
end;

procedure TTopazNativeEmitter.PushLocal(var ACode: TTopazJITCode;
  ARegister: TTopazNativeEmitterRegister; AIndex, ASubIndex: SizeInt);
var
  loc_addr: Pointer;
begin
  if (AIndex < 0) or (ASubIndex < 0) or (AIndex >= Length(FLocals)) or (ASubIndex >= FLocals[AIndex].Count) then
    raise ETopazRuntimeError.Create(recInvalidLocalParam, [AIndex, ASubIndex]);

  loc_addr := @FMemory[FLocals[AIndex].Index + ASubIndex * FLocals[AIndex].Size];
  //...
end;

procedure TTopazNativeEmitter.PushConst(var ACode: TTopazJITCode;
  ARegister: TTopazNativeEmitterRegister; AObject: TTopazXObject);
begin

end;

constructor TTopazNativeEmitter.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;

  FVM := AVM;
  FMemory := nil;
  FLocals := nil;
end;

function TTopazNativeEmitter.Emit(AStatement: TTopazNativeStatement
  ): TTopazJITCode;

  procedure InitLocals;
  var
    i: SizeInt;
    typ: TTopazXType;
  begin
    for i := 0 to AStatement.Params.Count-1 do begin
      if not FVM.GlobalTypes.FindOnly(Hash(TopazUpperCase(AStatement.Params[i].Term)), typ) then
        raise ETopazSyntaxError.Create(AStatement.Params[i].StartPos, AStatement.Params[i].EndPos, secIdentifierNotFound, [AStatement.Params[i].Term]);

      AddLocal(typ, AStatement.ParamCounts[i]);
    end;
  end;

begin
  Result := nil;
  InitLocals;

  Return(Result);
end;

end.

