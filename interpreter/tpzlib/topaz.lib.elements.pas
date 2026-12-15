{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

unit topaz.lib.elements;

{$mode objfpc}{$H+}

{$macro on}
{$ifdef windows}
  {$define tpzcall := stdcall}
{$else}
  {$define tpzcall := cdecl}
{$endif}

interface

uses
  Classes, SysUtils,
  Topaz.NativesAPI, Topaz.ErrorCodes, Topaz.SourceUtils, Topaz.ByteCode.Interpreter, Topaz.UI, Topaz.ErrorMessages;

type

  TTopazInterpreterHandle = type Pointer;
  TTopazInterpreterEventKind = (iekInput := 0, iekOutput, iekError, iekHint);

  TTopazInputCallback = function(AUserData: Pointer): WideChar; tpzcall;
  TTopazOutputCallback = procedure(AUserData: Pointer; AText: PWideChar; ALength: Integer); tpzcall;
  TTopazHintCallback = procedure(AUserData: Pointer; AFileName, AMessage: PWideChar;
    ALine, AColumn: Integer); tpzcall;

function TopazFullVersion: QWord; tpzcall;
function TopazIsKeyboardInterrupted: Boolean; tpzcall;

function TopazIsValidInterpreterHandle(const AHandle: TTopazInterpreterHandle): Boolean; tpzcall;
function TopazCreateInterpreter(out AHandle: TTopazInterpreterHandle): Boolean; tpzcall;
function TopazFreeInterpreter(var AHandle: TTopazInterpreterHandle): Boolean; tpzcall;

procedure TopazSetInterpreterEvent(const AHandle: TTopazInterpreterHandle;
  const AKind: TTopazInterpreterEventKind; const AEvent, AUserData: Pointer); tpzcall;

function TopazSetPackagesPath(const AHandle: TTopazInterpreterHandle; const APath: PWideChar): Boolean; tpzcall;
function TopazRunCode(const AHandle: TTopazInterpreterHandle; const AName, ACode: PWideChar): Boolean; tpzcall;
function TopazRunFile(const AHandle: TTopazInterpreterHandle; const AFileName: PWideChar): Boolean; tpzcall;
function TopazStopExecution(const AHandle: TTopazInterpreterHandle): Boolean; tpzcall;
function TopazGetExitCode(const AHandle: TTopazInterpreterHandle): Int64; tpzcall;
function TopazGetLastError(const AHandle: TTopazInterpreterHandle; const ABuffer: PWideChar;
  const ACapacity: Integer): Integer; tpzcall;

implementation

const
  TOPAZ_LIB_MARK = $54504C42;

type

  { TTopazLibInterpreter }

  TTopazLibInterpreter = class
  private
    FInput: TTopazInputCallback;
    FOutput, FError: TTopazOutputCallback;
    FHint: TTopazHintCallback;
    FInputData, FOutputData, FErrorData, FHintData: Pointer;
    function ReadChar: UnicodeChar;
    procedure WriteOutput(const AText: UnicodeString);
    procedure WriteError(const AText: UnicodeString);
  public
    Mark: LongWord;
    VM: TTopazXVirtualMachine;
    LastError: UnicodeString;
    ExitCode: Int64;
    PackagesLoaded: Boolean;
    constructor Create;
    destructor Destroy; override;
    function Execute(const AName, ACode: UnicodeString; AFromFile: Boolean): Boolean;
  end;

var
  Interrupted: Boolean = False;

threadvar
  Running: TTopazLibInterpreter;

procedure ForwardWarning(AKind: TTopazWarningCode; AFileName, AMsg: UnicodeString;
  APos: TTopazSourcePosition);
begin
  if Assigned(Running) and Assigned(Running.FHint) then
    Running.FHint(Running.FHintData, PWideChar(AFileName), PWideChar(AMsg), APos.Line, APos.Column);
end;

{ TTopazLibInterpreter }

constructor TTopazLibInterpreter.Create;
begin
  inherited Create;
  VM := TTopazXVirtualMachine.Create;
  VM.OnWarning := @ForwardWarning;
  Mark := TOPAZ_LIB_MARK;
end;

destructor TTopazLibInterpreter.Destroy;
begin
  Mark := 0;
  VM.Free;
  inherited Destroy;
end;

function TTopazLibInterpreter.ReadChar: UnicodeChar;
begin
  Result := FInput(FInputData);
end;

procedure TTopazLibInterpreter.WriteOutput(const AText: UnicodeString);
begin
  FOutput(FOutputData, PWideChar(AText), Length(AText));
end;

procedure TTopazLibInterpreter.WriteError(const AText: UnicodeString);
begin
  FError(FErrorData, PWideChar(AText), Length(AText));
end;

function TTopazLibInterpreter.Execute(const AName, ACode: UnicodeString; AFromFile: Boolean): Boolean;
var
  PreviousInput: TTopazConsoleReadCharEvent;
  PreviousOutput, PreviousError: TTopazConsoleWriteEvent;
  Previous: TTopazLibInterpreter;
begin
  LastError := '';
  ExitCode := 0;
  Interrupted := False;
  PreviousInput := TopazConsoleReadCharHandler;
  PreviousOutput := TopazConsoleWriteHandler;
  PreviousError := TopazConsoleErrorHandler;
  Previous := Running;
  Running := Self;
  try
    if Assigned(FInput) then TopazConsoleReadCharHandler := @ReadChar;
    if Assigned(FOutput) then TopazConsoleWriteHandler := @WriteOutput;
    if Assigned(FError) then TopazConsoleErrorHandler := @WriteError;
    try
      if not PackagesLoaded then begin
        VM.Packages.UpdatePackages;
        PackagesLoaded := True;
      end;
      if AFromFile then Result := VM.RunFromFile(AName)
      else Result := VM.Run(AName, ACode);
      if VM.LastError.Occured then begin
        ExitCode := VM.LastError.Code;
        if VM.LastError.Kind = ETopazExit then
          Result := ExitCode = 0
        else begin
          Result := False;
          LastError := VM.LastError.Message;
        end;
      end;
      if (not Result) and AFromFile and (ExitCode = -2) then
        LastError := TopazMessage(tmUnableToReadTheSourceFile, [AName]);
    except
      on E: Exception do begin
        Result := False;
        ExitCode := 1;
        LastError := UnicodeString(E.Message);
      end;
    end;
    try
      ResetTopazApplication;
    except
      on E: Exception do begin
        Result := False;
        if LastError = '' then LastError := UnicodeString(E.Message);
      end;
    end;
  finally
    Running := Previous;
    TopazConsoleReadCharHandler := PreviousInput;
    TopazConsoleWriteHandler := PreviousOutput;
    TopazConsoleErrorHandler := PreviousError;
  end;
end;

function Instance(const AHandle: TTopazInterpreterHandle): TTopazLibInterpreter; inline;
begin
  if TopazIsValidInterpreterHandle(AHandle) then Result := TTopazLibInterpreter(AHandle)
  else Result := nil;
end;

function TopazFullVersion: QWord; tpzcall;
begin
  Result := TOPAZ_FULL_VERSION;
end;

function TopazIsKeyboardInterrupted: Boolean; tpzcall;
begin
  Result := Interrupted;
end;

function TopazIsValidInterpreterHandle(const AHandle: TTopazInterpreterHandle): Boolean; tpzcall;
begin
  try
    Result := Assigned(AHandle) and (TTopazLibInterpreter(AHandle).Mark = TOPAZ_LIB_MARK);
  except
    Result := False;
  end;
end;

function TopazCreateInterpreter(out AHandle: TTopazInterpreterHandle): Boolean; tpzcall;
begin
  try
    AHandle := TTopazInterpreterHandle(TTopazLibInterpreter.Create);
    Result := True;
  except
    AHandle := nil;
    Result := False;
  end;
end;

function TopazFreeInterpreter(var AHandle: TTopazInterpreterHandle): Boolean; tpzcall;
begin
  Result := False;
  if Instance(AHandle) = nil then exit;
  try
    Instance(AHandle).Free;
    Result := True;
  except
    Result := False;
  end;
  AHandle := nil;
end;

procedure TopazSetInterpreterEvent(const AHandle: TTopazInterpreterHandle;
  const AKind: TTopazInterpreterEventKind; const AEvent, AUserData: Pointer); tpzcall;
var
  Item: TTopazLibInterpreter;
begin
  Item := Instance(AHandle);
  if Item = nil then exit;
  case AKind of
    iekInput: begin
      Item.FInput := TTopazInputCallback(AEvent);
      Item.FInputData := AUserData;
    end;
    iekOutput: begin
      Item.FOutput := TTopazOutputCallback(AEvent);
      Item.FOutputData := AUserData;
    end;
    iekError: begin
      Item.FError := TTopazOutputCallback(AEvent);
      Item.FErrorData := AUserData;
    end;
    iekHint: begin
      Item.FHint := TTopazHintCallback(AEvent);
      Item.FHintData := AUserData;
    end;
  end;
end;

function TopazSetPackagesPath(const AHandle: TTopazInterpreterHandle; const APath: PWideChar): Boolean; tpzcall;
var
  Item: TTopazLibInterpreter;
begin
  Item := Instance(AHandle);
  Result := (Item <> nil) and (APath <> nil) and DirectoryExists(UnicodeString(APath));
  if not Result then exit;
  Item.VM.Packages.Path := UnicodeString(APath);
  Item.PackagesLoaded := False;
end;

function TopazRunCode(const AHandle: TTopazInterpreterHandle; const AName, ACode: PWideChar): Boolean; tpzcall;
var
  Name: UnicodeString;
begin
  Result := (Instance(AHandle) <> nil) and (ACode <> nil);
  if not Result then exit;
  Name := UnicodeString(AName);
  if Name = '' then Name := TOPAZ_CONSOLE_ARG_NAME;
  Result := Instance(AHandle).Execute(Name, UnicodeString(ACode), False);
end;

function TopazRunFile(const AHandle: TTopazInterpreterHandle; const AFileName: PWideChar): Boolean; tpzcall;
begin
  Result := (Instance(AHandle) <> nil) and (AFileName <> nil);
  if Result then
    Result := Instance(AHandle).Execute(UnicodeString(AFileName), '', True);
end;

function TopazStopExecution(const AHandle: TTopazInterpreterHandle): Boolean; tpzcall;
begin
  Result := Instance(AHandle) <> nil;
  if not Result then exit;
  Interrupted := True;
  Instance(AHandle).VM.StopExecution;
end;

function TopazGetExitCode(const AHandle: TTopazInterpreterHandle): Int64; tpzcall;
begin
  if Instance(AHandle) = nil then Result := -1
  else Result := Instance(AHandle).ExitCode;
end;

function TopazGetLastError(const AHandle: TTopazInterpreterHandle; const ABuffer: PWideChar;
  const ACapacity: Integer): Integer; tpzcall;
var
  Text: UnicodeString;
  Count: Integer;
begin
  Result := 0;
  if Instance(AHandle) = nil then exit;
  Text := Instance(AHandle).LastError;
  Result := Length(Text);
  if (ABuffer = nil) or (ACapacity <= 0) then exit;
  Count := Result;
  if Count > ACapacity - 1 then Count := ACapacity - 1;
  if Count > 0 then Move(PWideChar(Text)^, ABuffer^, Count * SizeOf(WideChar));
  ABuffer[Count] := #0;
end;

initialization
  TranslateErrorsRes('en');

end.
