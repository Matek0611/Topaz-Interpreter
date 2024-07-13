{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Garbage Collector
}

unit Topaz.ByteCode.GC;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, Topaz.SourceUtils, Topaz.FastContainers;

type

  TTopazXGarbageCollector = class;

  { TTopazXManagedObject }

  TTopazXManagedObject = class
  private
    FConnections: SizeInt;
    FCollector: TTopazXGarbageCollector;
    FNextConnection: TTopazXManagedObject;
    FPrevConnection: TTopazXManagedObject;
  protected
    FIsLiteral: Boolean;
  public
    constructor Create;

    procedure Connect; inline;
    procedure Disconnect; inline;

    function IsGarbage: Boolean; inline;
    function IsManaged: Boolean; inline;

    function LiteralHash: UInt32; virtual;
    function ObjectKind: TTopazObjectKind; virtual;

    property Connections: SizeInt read FConnections;
    property NextConnection: TTopazXManagedObject read FNextConnection;
    property PrevConnection: TTopazXManagedObject read FPrevConnection;
  end;

  { TTopazXGarbageCollector }

  TTopazXGarbageCollector = class
  private
    FRoot: TTopazXManagedObject;
    FLiterals: array[TTopazObjectKind] of TTopazXManagedObject;

    function IsObjectSmaller(const A, B: TTopazXManagedObject; const AParams: array of Pointer): Boolean;
  public
    constructor Create;
    destructor Destroy; override;

    procedure Collect;
    procedure Clear;

    procedure Add(AObject: TTopazXManagedObject);
    procedure Remove(AObject: TTopazXManagedObject);

    procedure SetLiteral(AObject: TTopazXManagedObject);
    function GetLiteral(AHash: UInt32; AType: TTopazObjectKind): TTopazXManagedObject;
    procedure ClearLiterals;

    property Root: TTopazXManagedObject read FRoot;
  end;

implementation

uses Topaz.ByteCode.Interpreter;

{ TTopazXManagedObject }

constructor TTopazXManagedObject.Create;
begin
  inherited Create;

  FConnections := 0;
  FCollector := nil;
  FNextConnection := nil;
  FPrevConnection := nil;
end;

procedure TTopazXManagedObject.Connect;
begin
  if FIsLiteral then exit;

  InterlockedIncrement64(FConnections);
end;

procedure TTopazXManagedObject.Disconnect;
begin
  if FIsLiteral then exit;

  if InterlockedDecrement64(FConnections) < 1 then begin
    InterlockedExchange64(FConnections, 0);

    if Assigned(FCollector) then
      FCollector.Collect;
  end;
end;

function TTopazXManagedObject.IsGarbage: Boolean;
begin
  Result := FConnections < 1;
end;

function TTopazXManagedObject.IsManaged: Boolean;
begin
  Result := Assigned(FCollector);
end;

function TTopazXManagedObject.LiteralHash: UInt32;
begin
  Result := 0;
end;

function TTopazXManagedObject.ObjectKind: TTopazObjectKind;
begin
  Result := okNone;
end;

{ TTopazXGarbageCollector }

function TTopazXGarbageCollector.IsObjectSmaller(const A, B: TTopazXManagedObject;
  const AParams: array of Pointer): Boolean;
begin
  Result := TTopazXObject(A).Compare(TTopazXObject(B)) < 0;
end;

constructor TTopazXGarbageCollector.Create;
begin
  inherited Create;

  FRoot := nil;


end;

destructor TTopazXGarbageCollector.Destroy;
begin
  Clear;
  ClearLiterals;

  inherited Destroy;
end;

procedure TTopazXGarbageCollector.Collect;
var
  curr, next: TTopazXManagedObject;
begin
  curr := FRoot;

  while Assigned(curr) do begin
    next := curr.FNextConnection;

    if curr.IsGarbage then
      Remove(curr);

    curr := next;

    if curr = FRoot then
      break;
  end;
end;

procedure TTopazXGarbageCollector.Clear;
var
  curr, next: TTopazXManagedObject;
begin
  curr := FRoot;

  while Assigned(curr) do begin
    next := curr.FNextConnection;
    curr.Free;
    curr := next;

    if curr = FRoot then
      break;
  end;
end;

procedure TTopazXGarbageCollector.Add(AObject: TTopazXManagedObject);
var
  pom: TTopazXManagedObject;
begin
  if not Assigned(AObject) or AObject.IsManaged then exit;

  if not Assigned(FRoot) then begin
    FRoot := AObject;
    FRoot.FNextConnection := AObject;
    FRoot.FPrevConnection := AObject;
    exit;
  end;

  if Assigned(FRoot.FPrevConnection) then begin
    pom := FRoot.FPrevConnection;
    FRoot.FPrevConnection := AObject;
    pom.FNextConnection := AObject;
    AObject.FPrevConnection := pom;
    AObject.FNextConnection := FRoot;
  end else begin
    FRoot.FNextConnection := AObject;
    FRoot.FPrevConnection := AObject;
    AObject.FNextConnection := FRoot;
    AObject.FPrevConnection := FRoot;
  end;
end;

procedure TTopazXGarbageCollector.Remove(AObject: TTopazXManagedObject);
begin
  if not Assigned(AObject) or not Assigned(FRoot) or not AObject.IsManaged then exit;

  if AObject = FRoot then begin
    AObject.Free;
    FRoot := nil;
    exit;
  end;


end;

procedure TTopazXGarbageCollector.SetLiteral(AObject: TTopazXManagedObject);
begin

end;

function TTopazXGarbageCollector.GetLiteral(AHash: UInt32;
  AType: TTopazObjectKind): TTopazXManagedObject;
begin
  Result := nil;


end;

procedure TTopazXGarbageCollector.ClearLiterals;
begin

end;

end.

