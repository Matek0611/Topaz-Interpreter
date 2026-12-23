{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Native Elements
}

unit Topaz.ByteCode.Natives;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Character, Math, TypInfo, StrUtils,
  {$if defined(Windows)}
  Windows, Registry, Signals,
  {$elseif defined(Unix)}
  BaseUnix, {$ifdef Darwin} MacOSAll, {$endif}
  {$endif}
  Topaz.SourceUtils, Topaz.FastContainers, Topaz.Regex, Topaz.ErrorCodes,
  Topaz.ByteCode.Types, Topaz.ErrorMessages, Topaz.Translations;

procedure RegisterStdSystem(AVM: TTopazVirtualMachineBase);
procedure RegisterStdIO(AVM: TTopazVirtualMachineBase);
procedure RegisterStdTypes(AVM: TTopazVirtualMachineBase);
procedure RegisterStdMath(AVM: TTopazVirtualMachineBase);
procedure RegisterStdGPU(AVM: TTopazVirtualMachineBase);
procedure RegisterStdRegex(AVM: TTopazVirtualMachineBase);
procedure RegisterStdMedia(AVM: TTopazVirtualMachineBase);
procedure RegisterStdGUI(AVM: TTopazVirtualMachineBase);
procedure RegisterStdDialogs(AVM: TTopazVirtualMachineBase);
procedure RegisterStdDiagnostics(AVM: TTopazVirtualMachineBase);
procedure RegisterStdReflection(AVM: TTopazVirtualMachineBase);
procedure RegisterStdText(AVM: TTopazVirtualMachineBase);
procedure RegisterStdFiles(AVM: TTopazVirtualMachineBase);
procedure RegisterStdOS(AVM: TTopazVirtualMachineBase);
procedure RegisterStdLanguage(AVM: TTopazVirtualMachineBase);
procedure RegisterStdNet(AVM: TTopazVirtualMachineBase);
procedure RegisterStdHTTP(AVM: TTopazVirtualMachineBase);
procedure RegisterStdTUI(AVM: TTopazVirtualMachineBase);
procedure RegisterStdJSON(AVM: TTopazVirtualMachineBase);
procedure RegisterStdLocalization(AVM: TTopazVirtualMachineBase);
procedure RegisterStdEncoding(AVM: TTopazVirtualMachineBase);
procedure RegisterStdCrypto(AVM: TTopazVirtualMachineBase);
procedure RegisterStdDateTime(AVM: TTopazVirtualMachineBase);
procedure RegisterStdStorage(AVM: TTopazVirtualMachineBase);

procedure RegisterComposedNatives(AVM: TTopazVirtualMachineBase);
function CreateArrayOperations(AVM: TTopazVirtualMachineBase;
  AArrayType: Pointer): Pointer;

implementation

uses Topaz.Assembly, Topaz.ByteCode.Interpreter, Topaz.ByteCode.Emitter, Topaz.ByteCode.GC, Topaz.NativesAPI,
  Topaz.Parser.Common, Topaz.UI, Topaz.TUI, Topaz.Dialogs, base64, Process, DateUtils, md5, sha1, fpjson, jsonparser, Topaz.HTTP, Topaz.TLS, syncobjs, sockets, Topaz.Structure,
  Topaz.SystemInfo, Topaz.Threading, Topaz.Value.Primitives, Topaz.Streams, Topaz.LSP,
  Topaz.LSP.Protocol, Topaz.LSP.Rpc, Topaz.LSP.Client, Topaz.Lexer, Topaz.Packages, Topaz.SystemLog, Topaz.Media;

function NewText(AVM: TTopazVirtualMachineBase; const AValue: UnicodeString): TTopazXObject;
begin
  Result := TTopazXTypeString(TTopazXVirtualMachine(AVM).BasicTypeByKind(okUnicodeString)).CreateObjectUnicode(AValue);
end;

function NewInteger(AVM: TTopazVirtualMachineBase; AValue: Int64): TTopazXObject;
begin
  Result := TTopazXTypeInteger(TTopazXVirtualMachine(AVM).BasicTypeByKind(okInt64)).CreateObjectLong(AValue);
end;

function NewNormal(AVM: TTopazVirtualMachineBase; AValue: LongInt): TTopazXObject;
begin
  Result := TTopazXTypeInteger(TTopazXVirtualMachine(AVM).BasicTypeByKind(okLongInt)).CreateObjectNormal(AValue);
end;

function NewNatural(AVM: TTopazVirtualMachineBase; AValue: QWord): TTopazXObject;
begin
  Result := TTopazXTypeNatural(TTopazXVirtualMachine(AVM).BasicTypeByKind(okQWord)).CreateObjectLong(AValue);
end;

function NewDouble(AVM: TTopazVirtualMachineBase; AValue: Double): TTopazXObject;
begin
  Result := TTopazXTypeFloat(TTopazXVirtualMachine(AVM).BasicTypeByKind(okDouble)).CreateObjectDouble(AValue);
end;

{$i inc/topaz.natives.components.inc}
{$i inc/topaz.natives.diagnostics.inc}
{$i inc/topaz.natives.text.inc}
{$i inc/topaz.natives.reflection.inc}
{$i inc/topaz.natives.types.inc}
{$i inc/topaz.natives.math.inc}
{$i inc/topaz.natives.regex.inc}
{$i inc/topaz.natives.gui.inc}
{$i inc/topaz.natives.dialogs.inc}
{$i inc/topaz.natives.system.inc}
{$i inc/topaz.natives.core.inc}
{$i inc/topaz.natives.data.inc}
{$i inc/topaz.natives.net.inc}
{$i inc/topaz.natives.tui.inc}
{$i inc/topaz.natives.language.inc}
{$i inc/topaz.natives.resources.inc}
{$i inc/topaz.natives.systeminfo.inc}
{$i inc/topaz.natives.services.inc}
{$i inc/topaz.natives.values.inc}
{$i inc/topaz.natives.processes.inc}
{$i inc/topaz.natives.media.inc}
{$i inc/topaz.natives.streams.inc}
{$i inc/topaz.natives.lsp.inc}
{$i inc/topaz.natives.arrays.inc}
{$i inc/topaz.natives.gpu.inc}
{$i inc/topaz.natives.registration.inc}

initialization
  TopazGUIHashModule := Hash('CORE.GUI');
  TopazGUIHashColor := Hash('COLOR');
  TopazGUIHashPropertyMap := Hash('MAP(UNICODESTRING, AUTO)');
  TopazGUIHashStringArray := Hash('ARRAY(UNICODESTRING)');
  TopazGUIHashHandle := Hash('GUIHANDLE');
  TopazGUIHashEvents := Hash('GUIEVENTS');
  TopazGUIHashCanvas := Hash('CANVAS');
  TopazGUIHashRoot := Hash('ROOT');

  Randomize;
  TopazVMShutdown := @LangVMShutdown;

  {$if defined(Windows)}
  QueryPerformanceFrequency(OSTimeFrequency);
  {$endif}

  XMonoTimerValue := OSMonoTime;

finalization
  FreeAndNil(TopazTUITerminal);
  for LocI := 0 to High(LocCatalogs) do LocCatalogs[LocI].Free;
  LocCatalogs := nil;
  FreeAndNil(LangNatives);
  FreeAndNil(LangNativeSeen);
  LangThreadRelease;

end.
