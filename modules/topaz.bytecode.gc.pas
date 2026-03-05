{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Garbage Collector
}

unit Topaz.ByteCode.GC;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}
{$optimization orderfields on}
{$align 1}

interface

uses
  Classes, SysUtils, Math, syncobjs, Topaz.SourceUtils, Topaz.FastContainers,
  Topaz.Parser.Expressions;

type

  TTopazXGarbageCollector = class;

  { TTopazXManagedObject }

  TTopazXManagedObject = class(TTopazCloneableInterfacedObject)
  public class var
    MEMORY_VALID_MARK: UInt64;
  protected
    FMemoryMark: UInt64;
    FConnections: SizeInt;
    FNextConnection: Pointer;
    FPrevConnection: Pointer;
    FCollector: TTopazXGarbageCollector;
    FIsLiteral: ByteBool;
  public
    constructor Create; virtual;
    destructor Destroy; override;

    procedure Connect; inline;
    procedure Disconnect; inline;

    function IsGarbage: Boolean; inline;
    function IsManaged: Boolean; inline;
    function IsCollectable: Boolean; inline;
    function IsCollectionEnabled: Boolean; virtual;

    function LiteralHash: UInt32; virtual;
    function ObjectKind: TTopazObjectKind; virtual;
    function Compare(A: TTopazXManagedObject): TValueRelationship; virtual;
    function RawClone: TTopazXManagedObject; virtual;
    function CloneObject: Pointer; override;

    function PerformUnaryOperationEx(const AOperator: TTopazSourceTokenKind): TTopazXManagedObject; virtual; overload;
    function PerformBinaryOperationEx(AOther: TTopazXManagedObject;
      const AOperator: TTopazSourceTokenKind): TTopazXManagedObject; virtual; overload;

    function Supports(AIID: TGuid): Boolean; virtual;

    property Collector: TTopazXGarbageCollector read FCollector write FCollector;
    property Connections: SizeInt read FConnections;
    property IsLiteral: ByteBool read FIsLiteral write FIsLiteral;
  end;

  { TTopazXGarbageCollector }

  TTopazXGarbageCollector = class(TTopazThreadsafeContainer)
  private
    FRoot: TTopazXManagedObject;
    FLiterals: array[TTopazObjectKind] of array of TTopazXManagedObject;
    FCollecting: Boolean;

    function IsObjectSmaller(const A, B: TTopazXManagedObject; const AParams: array of Pointer): Boolean;
  public
    constructor Create;
    destructor Destroy; override;

    procedure Collect;
    procedure Clear;

    procedure Add(AObject: TTopazXManagedObject);
    procedure Remove(AObject: TTopazXManagedObject; AFree: Boolean = True);
    function HasObject(AObject: TTopazXManagedObject): Boolean;

    function GetLiteral(AValue: TTopazXLiteralExpression): TTopazXManagedObject;
    procedure AddLiteral(AObject: TTopazXManagedObject);
    function HasLiteral(AObject: TTopazXManagedObject): Boolean;
    procedure ClearLiterals;

    property Root: TTopazXManagedObject read FRoot;
  end;

function IsTopazObjectValid(AObject: TTopazXManagedObject): Boolean;

implementation

function IsTopazObjectValid(AObject: TTopazXManagedObject): Boolean;
begin
  Result := Assigned(AObject) and (AObject.FMemoryMark = TTopazXManagedObject.MEMORY_VALID_MARK);
end;

{ TTopazXManagedObject }

constructor TTopazXManagedObject.Create;
begin
  inherited Create;

  FMemoryMark := MEMORY_VALID_MARK;
  FConnections := 0;
  FCollector := nil;
  FNextConnection := nil;
  FPrevConnection := nil;
end;

destructor TTopazXManagedObject.Destroy;
begin
  //if IsManaged then
  //  FCollector.Remove(Self, False);

  inherited Destroy;
end;

procedure TTopazXManagedObject.Connect;
begin
  if FIsLiteral or not IsCollectionEnabled then
    exit;

  InterlockedIncrement64(FConnections);
end;

procedure TTopazXManagedObject.Disconnect;
begin
  if FIsLiteral or not IsCollectionEnabled then
    exit;

  if InterlockedDecrement64(FConnections) < 1 then begin
    InterlockedExchange64(FConnections, 0);

    if IsManaged then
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

function TTopazXManagedObject.IsCollectable: Boolean;
begin
  Result := not IsManaged and not FIsLiteral and IsCollectionEnabled;
end;

function TTopazXManagedObject.IsCollectionEnabled: Boolean;
begin
  Result := True;
end;

function TTopazXManagedObject.LiteralHash: UInt32;
begin
  Result := 0;
end;

function TTopazXManagedObject.ObjectKind: TTopazObjectKind;
begin
  Result := okNone;
end;

function TTopazXManagedObject.Compare(A: TTopazXManagedObject
  ): TValueRelationship;
begin
  Result := -1;
end;

function TTopazXManagedObject.RawClone: TTopazXManagedObject;
begin
  Result := TTopazXManagedObject.Create;
end;

function TTopazXManagedObject.CloneObject: Pointer;
begin
  Result := RawClone();
end;

function TTopazXManagedObject.PerformUnaryOperationEx(const AOperator:
  TTopazSourceTokenKind): TTopazXManagedObject;
begin
  Result := nil;
end;

function TTopazXManagedObject.PerformBinaryOperationEx(AOther:
  TTopazXManagedObject; const AOperator: TTopazSourceTokenKind):
  TTopazXManagedObject;
begin
  Result := nil;
end;

function TTopazXManagedObject.Supports(AIID: TGuid): Boolean;
begin
  Result := false;
end;

{ TTopazXGarbageCollector }

function TTopazXGarbageCollector.IsObjectSmaller(const A, B: TTopazXManagedObject;
  const AParams: array of Pointer): Boolean;
begin
  Result := A.Compare(B) < 0;
end;

constructor TTopazXGarbageCollector.Create;
begin
  inherited Create;

  FRoot := nil;
  FCollecting := false;

  ClearLiterals;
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
  if FCollecting then
    exit;

  FCS.Enter;
  try
    FCollecting := true;

    curr := FRoot;

    while IsTopazObjectValid(curr) do begin
      next := TTopazXManagedObject(curr.FNextConnection);

      if curr = next then
        break;

      if curr.IsGarbage and curr.IsCollectable then
        Remove(curr);

      curr := next;

      if curr = FRoot then
        break;
    end;
  finally
    FCollecting := false;
    FCS.Leave;
  end;
end;

procedure TTopazXGarbageCollector.Clear;
var
  curr, next: TTopazXManagedObject;
begin
  FCS.Enter;
  try
    curr := FRoot;

    while IsTopazObjectValid(curr) do begin
      next := TTopazXManagedObject(curr.FNextConnection);

      if curr = next then
        next := nil;

      curr.Free;
      curr := next;

      if curr = FRoot then
        break;
    end;
  finally
    FCS.Leave;
  end;
end;

procedure TTopazXGarbageCollector.Add(AObject: TTopazXManagedObject);
var
  pom: TTopazXManagedObject;
begin
  if not IsTopazObjectValid(AObject) or AObject.IsManaged or not AObject.IsCollectionEnabled then
    exit;

  if AObject.IsLiteral then begin
    FCS.Enter;
    try
      if not HasLiteral(AObject) then
        AddLiteral(AObject);
    finally
      FCS.Leave;
    end;

    exit;
  end;

  FCS.Enter;
  try
    AObject.FCollector := self;

    if not Assigned(FRoot) then begin
      FRoot := AObject;
      FRoot.FNextConnection := AObject;
      FRoot.FPrevConnection := AObject;
      exit;
    end;

    if Assigned(FRoot.FPrevConnection) then begin
      pom := TTopazXManagedObject(FRoot.FPrevConnection);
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
  finally
    FCS.Leave;
  end;
end;

procedure TTopazXGarbageCollector.Remove(AObject: TTopazXManagedObject;
  AFree: Boolean);
var
  Obj: TTopazXManagedObject;
begin
  if not IsTopazObjectValid(AObject) or not AObject.IsManaged or AObject.FIsLiteral
    or not AObject.IsCollectionEnabled then exit;

  FCS.Enter;
  try
    AObject.FCollector := nil;

    if AObject = FRoot then begin
      if AFree then
        AObject.Free;
      FRoot := nil;
      exit;
    end;

    if Assigned(AObject.FPrevConnection) then begin
      if TTopazXManagedObject(AObject.FNextConnection) = AObject then
        Obj := nil
      else
        Obj := TTopazXManagedObject(AObject.FNextConnection);

      TTopazXManagedObject(AObject.FPrevConnection).FNextConnection := Obj;
    end;

    if Assigned(AObject.FNextConnection) then begin
      if TTopazXManagedObject(AObject.FPrevConnection) = AObject then
        Obj := nil
      else
        Obj := TTopazXManagedObject(AObject.FPrevConnection);

      TTopazXManagedObject(AObject.FNextConnection).FPrevConnection := Obj;
    end;

    if AFree then
      AObject.Free;
  finally
    FCS.Leave;
  end;
end;

function TTopazXGarbageCollector.HasObject(AObject: TTopazXManagedObject):
  Boolean;
var
  curr, next: TTopazXManagedObject;
begin
  Result := False;

  FCS.Enter;
  try
    curr := FRoot;

    while IsTopazObjectValid(curr) do begin
      next := TTopazXManagedObject(curr.FNextConnection);

      if curr = next then
        next := nil;

      if curr = AObject then
        exit(True);

      curr := next;

      if curr = FRoot then
        break;
    end;
  finally
    FCS.Leave;
  end;
end;

function TTopazXGarbageCollector.GetLiteral(AValue: TTopazXLiteralExpression
  ): TTopazXManagedObject;
var
  typ: TTopazObjectKind;
  l, r, s: SizeInt;
begin
  Result := nil;

  if not Assigned(AValue) or not Assigned(AValue.ObjectPtr) then
    exit;

  typ := TTopazXManagedObject(AValue.ObjectPtr).ObjectKind;
  l := Low(FLiterals[typ]);
  r := High(FLiterals[typ]);

  while l <= r do begin
    s := Floor64((l + r) / 2);

    case FLiterals[typ, s].Compare(TTopazXManagedObject(AValue.ObjectPtr)) of
      -1: l := s + 1;
      0: exit(FLiterals[typ, s]);
      1: r := s - 1;
    end;
  end;

  FCS.Enter;
  try
    SetLength(FLiterals[typ], Length(FLiterals[typ]) + 1);
    Result := TTopazXManagedObject(AValue.ObjectPtr).RawClone();
    FLiterals[typ, High(FLiterals[typ])] := Result;
    TTopazArraySorter.specialize Sort<TTopazXManagedObject>(FLiterals[typ], @IsObjectSmaller, []);
  finally
    FCS.Leave;
  end;
end;

procedure TTopazXGarbageCollector.AddLiteral(AObject: TTopazXManagedObject);
var
  typ: TTopazObjectKind;
begin
  if not AObject.IsLiteral or not AObject.IsCollectionEnabled then
    exit;

  FCS.Enter;
  try
    typ := AObject.ObjectKind;

    SetLength(FLiterals[typ], Length(FLiterals[typ]) + 1);
    FLiterals[typ, High(FLiterals[typ])] := AObject;
    TTopazArraySorter.specialize Sort<TTopazXManagedObject>(FLiterals[typ], @IsObjectSmaller, []);
  finally
    FCS.Leave;
  end;
end;

function TTopazXGarbageCollector.HasLiteral(AObject: TTopazXManagedObject):
  Boolean;
var
  typ: TTopazObjectKind;
  l, r, s: SizeInt;
begin
  Result := False;

  if not Assigned(AObject) then
    exit;

  typ := AObject.ObjectKind;
  l := Low(FLiterals[typ]);
  r := High(FLiterals[typ]);

  while l <= r do begin
    s := Floor64((l + r) / 2);

    case FLiterals[typ, s].Compare(AObject) of
      -1: l := s + 1;
      0: exit(True);
      1: r := s - 1;
    end;
  end;
end;

procedure TTopazXGarbageCollector.ClearLiterals;
var
  k: TTopazObjectKind;
  i: SizeInt;
begin
  FCS.Enter;
  try
    for k := Low(FLiterals) to High(FLiterals) do begin
      for i := Low(FLiterals[k]) to High(FLiterals[k]) do
        if IsTopazObjectValid(FLiterals[k, i]) then
          FLiterals[k, i].Free;

      SetLength(FLiterals[k], 0);
    end;
  finally
    FCS.Leave;
  end;
end;

initialization

  Randomize;
  TTopazXManagedObject.MEMORY_VALID_MARK := $FEEDCAB123 + Random(1000);

end.

