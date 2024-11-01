{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Object-Oriented Programming Internals
}

unit Topaz.ByteCode.OOP;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}
{$asmmode intel}

interface

uses
  Classes, SysUtils, Topaz.SourceUtils, Topaz.ExternalCalls;

type

   PTopazXMethodEntry = ^TTopazXMethodEntry;

   { TTopazXMethodEntry }

   TTopazXMethodEntry = record
   public
     mName: TTopazSourceString;
     mCode: Pointer;
     mData: Pointer;
     mNative: Boolean;
   public
     function NativeCall(AArguments: array of Pointer;
       const ATypes: array of TTopazObjectKind; var AResult: Pointer;
       const AResultType: TTopazObjectKind
       {$ifdef CPU32}
       ;const ACallingConvention: TTopazExternalCallingConvention = eccRegister
       {$endif}
       ): TTopazExternalFunctionCallResult;
   end;

   PTopazXMethodTable = ^TTopazXMethodTable;

   { TTopazXMethodTable }

   TTopazXMethodTable = record
   public
     mList: array of PTopazXMethodEntry;
     mVTable: array of Pointer; // IUnknown
   public
     procedure AddEntry(AName: TTopazSourceString; ACode, AData: Pointer;
       ANative: Boolean);
     procedure Destroy;
   end;

   PTopazXInterfaceEntry = ^TTopazXInterfaceEntry;

   { TTopazXInterfaceEntry }

   TTopazXInterfaceEntry = record
   public
     iMethodStart: Pointer;
     iID: TGuid;
   end;

   PTopazXInterfaceTable = ^TTopazXInterfaceTable;

   { TTopazXInterfaceTable }

   TTopazXInterfaceTable = record
   public
     iEntries: array of PTopazXInterfaceEntry;
   public
     procedure AddEntry(AMethodStart: Pointer; AIID: TGuid);
     procedure Destroy;
   end;

   PTopazXVMT = ^TTopazXVMT;
   TTopazXVMTDestroy = procedure(AVMT: PTopazXVMT; AData: Pointer);

   { TTopazXVMT }

   TTopazXVMT = record
   public
     vParent: PTopazXVMT;
     vInterfaces: PTopazXInterfaceTable;
     vMethods: PTopazXMethodTable;
     vDestroy: TTopazXVMTDestroy;
   public
     procedure Init(AParent: PTopazXVMT = nil);
     procedure Destroy;

     function GetInterface(AIID: TGuid; out AObject): Boolean;
   end;

   function NewTopazXBaseObjectVMT: PTopazXVMT;

implementation

function TopazXQueryInterface(AThis: PTopazXVMT;
  {$IFDEF FPC_HAS_CONSTREF}constref{$ELSE}const{$ENDIF} iid: TGuid;
  out obj): LongInt; {$IFNDEF WINDOWS}cdecl{$ELSE}stdcall{$ENDIF};
begin
  if AThis^.GetInterface(iid, obj) then
    Result := S_OK
  else
    Result := LongInt(E_NOINTERFACE);
end;

function TopazXAddRef(AThis: PTopazXVMT): LongInt; {$IFNDEF WINDOWS}cdecl{$ELSE}stdcall{$ENDIF};
begin

end;

function NewTopazXBaseObjectVMT: PTopazXVMT;
begin
  New(Result);
  Result^.Init();

  Result^.vMethods^.AddEntry('QUERYINTERFACE', @TopazXQueryInterface, Result, true);
  Result^.vMethods^.AddEntry('ADDREF', @TopazXAddRef, Result, true);

  Result^.vInterfaces^.AddEntry(@Result^.vMethods^.mVTable[0], IUnknown);
end;

{ TTopazXMethodEntry }

function TTopazXMethodEntry.NativeCall(AArguments: array of Pointer;
  const ATypes: array of TTopazObjectKind; var AResult: Pointer;
  const AResultType: TTopazObjectKind
  {$ifdef CPU32}
  ;const ACallingConvention: TTopazExternalCallingConvention = eccRegister
  {$endif}
  ): TTopazExternalFunctionCallResult;
var
  args: array of Pointer = nil;
  argtypes: array of TTopazObjectKind = nil;
  i: SizeInt;
begin
  SetLength(args, Length(AArguments)+1);
  SetLength(argtypes, Length(ATypes)+1);

  args[0] := mData;
  argtypes[0] := okPointer;
  for i := Low(args) to High(args) do begin
    args[i+1] := AArguments[i];
    argtypes[i+1] := ATypes[i];
  end;

  Result := CallExternalFunction(mCode, args, argtypes, AResult, AResultType
    {$ifdef CPU32}, ACallingConvention{$endif});
end;

{ TTopazXMethodTable }

procedure TTopazXMethodTable.AddEntry(AName: TTopazSourceString; ACode,
  AData: Pointer; ANative: Boolean);
begin
  SetLength(mVTable, Length(mVTable)+1);
  mVTable[High(mVTable)] := ACode;

  SetLength(mList, Length(mList)+1);
  New(mList[High(mList)]);

  with mList[High(mList)]^ do begin
    mName := AName;
    mCode := ACode;
    mData := AData;
    mNative := ANative;
  end;
end;

procedure TTopazXMethodTable.Destroy;
var
  i: SizeInt;
begin
  for i := Low(mList) to High(mList) do
    Dispose(mList[i]);

  mList := nil;
  mVTable := nil;
end;

{ TTopazXInterfaceTable }

procedure TTopazXInterfaceTable.AddEntry(AMethodStart: Pointer; AIID: TGuid);
begin
  SetLength(iEntries, Length(iEntries)+1);
  New(iEntries[High(iEntries)]);

  with iEntries[High(iEntries)]^ do begin
    iMethodStart := AMethodStart;
    iID := AIID;
  end;
end;

procedure TTopazXInterfaceTable.Destroy;
var
  i: SizeInt;
begin
  for i := Low(iEntries) to High(iEntries) do
    Dispose(iEntries[i]);

  iEntries := nil;
end;

{ TTopazXVMT }

procedure TTopazXVMT.Init(AParent: PTopazXVMT);
begin
  vParent := AParent;

  New(vInterfaces);
  New(vMethods);
end;

procedure TTopazXVMT.Destroy;
begin
  vMethods^.Destroy;
  Dispose(vMethods);

  vInterfaces^.Destroy;
  Dispose(vInterfaces);
end;

function TTopazXVMT.GetInterface(AIID: TGuid; out AObject): Boolean;
begin

end;

end.

