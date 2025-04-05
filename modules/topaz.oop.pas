{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Object-Oriented Programming Internals
}

unit Topaz.OOP;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type

  TTopazVtblMethod = function(this: Pointer; args: array of const): Pointer; {$IFNDEF WINDOWS}cdecl{$ELSE}stdcall{$ENDIF};
  TTopazVtblArray = packed array of TTopazVtblMethod;

  { TTopazIUnknownVtbl }

  TTopazIUnknownVtbl = packed record
    QueryInterface: function(this: Pointer; {$IFDEF FPC_HAS_CONSTREF}constref{$ELSE}const{$ENDIF} iid: TGuid; out obj): LongInt;{$IFNDEF WINDOWS}cdecl{$ELSE}stdcall{$ENDIF};
    AddRef: function(this: Pointer): LongInt; {$IFNDEF WINDOWS}cdecl{$ELSE}stdcall{$ENDIF};
    Release: function(this: Pointer): LongInt; {$IFNDEF WINDOWS}cdecl{$ELSE}stdcall{$ENDIF};
  end;

  { TTopazInterfaceVtbl }

  TTopazInterfaceVtbl = packed record
    UnknownVtbl: TTopazIUnknownVtbl;
    MethodsVtbl: TTopazVtblArray;
  end;

  PTopazInterfaceVtbl = ^TTopazInterfaceVtbl;

  { TTopazInterfaceEntry }

  TTopazInterfaceEntry = packed record
    Offset: SizeUInt;
    VTable: TTopazVtblArray;
    IID: TGuid;
  end;

  TTopazInterfaceEntries = packed array of TTopazInterfaceEntry;
  PTopazInterface = ^TTopazInterface;

  { TTopazInterface }

  TTopazInterface = packed record
    Parent: PTopazInterface;
    Vtbl: TTopazInterfaceVtbl;
    Entries: TTopazInterfaceEntries;
  end;

const
  E_INVALIDARG = HRESULT($80070057);

  procedure InitInterface(AInterface: PTopazInterface; AIID: TGuid;
    AParent: PTopazInterface = nil);
  procedure DoneInterface(AInterface: PTopazInterface);
  procedure AddInterfaceEntry(AInterface: PTopazInterface; AIID: TGuid;
    AMethods: array of TTopazVtblMethod);
  procedure AddInterfaceMethod(AInterface: PTopazInterface; AMethod: TTopazVtblMethod);
  function InterfaceSupports(AInterface: PTopazInterface; AIID: TGuid): Boolean;

implementation

uses Topaz.ByteCode.GC;


function AddRefProc(this: Pointer): LongInt; {$IFNDEF WINDOWS}cdecl{$ELSE}stdcall{$ENDIF};
var
  xobj: TTopazXManagedObject absolute this;
begin
  if not Assigned(this) then
    exit;

  xobj.Connect;
  Result := xobj.Connections;
end;

function ReleaseProc(this: Pointer): LongInt; {$IFNDEF WINDOWS}cdecl{$ELSE}stdcall{$ENDIF};
var
  xobj: TTopazXManagedObject absolute this;
begin
  if not Assigned(this) then
    exit;

  xobj.Disconnect;
  Result := xobj.Connections;
end;

function QueryInterfaceProc(this: Pointer; {$IFDEF FPC_HAS_CONSTREF}constref{$ELSE}const{$ENDIF} iid: TGuid; out obj): LongInt;{$IFNDEF WINDOWS}cdecl{$ELSE}stdcall{$ENDIF};
var
  xobj: TTopazXManagedObject absolute this;
begin
  Pointer(obj) := nil;

  if not Assigned(this) then
    Result := LongInt(E_INVALIDARG)
  else if not xobj.Supports(iid) then
    Result := LongInt(E_NOINTERFACE)
  else begin
    Result := S_OK;
    Pointer(obj) := this;
    AddRefProc(this);
  end;
end;

procedure InitInterface(AInterface: PTopazInterface; AIID: TGuid; AParent:
  PTopazInterface);
begin
  //New(AInterface^.Vtbl);
  //
  //AInterface^.VParent := AParent;
  //
  //if Assigned(AParent) then
  //  AInterface^.Vtbl^.MethodsVtbl := Copy(AParent^.Vtbl^.MethodsVtbl);
  //
  //SetLength(AInterface^.Entries, 2);
  //AInterface^.Entries[0].IID := IUnknown;
  //AInterface^.Entries[0].MethodsVtbl := @AInterface^.Vtbl^.UnknownVtbl.QueryInterface;
  //AInterface^.Entries[1].IID := AIID;
  //AInterface^.Entries[1].MethodsVtbl := @AInterface^.Vtbl^.MethodsVtbl[Length(AInterface^.Vtbl^.MethodsVtbl)]; //???
  //
  //AInterface^.Vtbl^.UnknownVtbl.QueryInterface := @QueryInterfaceProc;
  //AInterface^.Vtbl^.UnknownVtbl.AddRef := @AddRefProc;
  //AInterface^.Vtbl^.UnknownVtbl.Release := @ReleaseProc;
end;

procedure DoneInterface(AInterface: PTopazInterface);
begin
  //Dispose(AInterface^.Vtbl);
end;

procedure AddInterfaceEntry(AInterface: PTopazInterface; AIID: TGuid; AMethods:
  array of TTopazVtblMethod);
var
  i: SizeInt;
begin
  //if InterfaceSupports(@AInterface, AIID) then
  //  exit;
  //
  //for i := Low(AMethods) to High(AMethods) do begin
  //  SetLength(AInterface^.Vtbl^.MethodsVtbl, Length(AInterface^.Vtbl^.MethodsVtbl) + 1);
  //  AInterface^.Vtbl^.MethodsVtbl[High(AInterface^.Vtbl^.MethodsVtbl)] := AMethods[i];
  //end;
  //
  //SetLength(AInterface^.Entries, Length(AInterface^.Entries) + 1);
  //AInterface^.Entries[High(AInterface^.Entries)].IID := AIID;
  //AInterface^.Entries[High(AInterface^.Entries)].MethodsVtbl := @AInterface^.Vtbl^.MethodsVtbl[Length(AInterface^.Vtbl^.MethodsVtbl) - Length(AMethods)];
end;

procedure AddInterfaceMethod(AInterface: PTopazInterface; AMethod:
  TTopazVtblMethod);
begin
  //if Length(AInterface^.Entries) > 2 then
  //  Insert(AMethod, AInterface^.Vtbl^.MethodsVtbl, AInterface^.Entries[2].MethodsVtbl - AInterface^.Entries[1].MethodsVtbl)
  //else
  //  Insert(AMethod, AInterface^.Vtbl^.MethodsVtbl, Length(AInterface^.Vtbl^.MethodsVtbl));
end;

function InterfaceSupports(AInterface: PTopazInterface; AIID: TGuid): Boolean;
var
  intf: PTopazInterface;
  i: SizeInt;
begin
  Result := False;

  //intf := AInterface;
  //while Assigned(intf) do begin
  //  for i := Low(intf^.Entries) to High(intf^.Entries) do
  //    if IsEqualGUID(AIID, intf^.Entries[i].IID) then
  //      exit(True);
  //
  //  intf := intf^.VParent;
  //end;
end;

end.

