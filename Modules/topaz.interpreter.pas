unit Topaz.Interpreter;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Topaz.SourceUtils, Topaz.FastContainers;

type

  TTopazInterpreter = class;

  TTopazCallable = class;
  TTopazClassInstance = class;
                                                   // może jednak integer, pointer itp.?
  TTopazObjectKind = (okNil, okInstance, okCallable);

  { TTopazObject }

  TTopazObject = class
  private
    FKind: TTopazObjectKind;
    FInstance: TTopazClassInstance;
    FCallable: TTopazCallable;
  protected class var
    FNil: TTopazObject;
  public
    class function NilObject: TTopazObject;
  public
    constructor Create;
    constructor Create(const AInstance: TTopazClassInstance);
    constructor Create(const ACallable: TTopazCallable);
    destructor Destroy; override;

    function IsNil: Boolean; inline;
    function IsInstance: Boolean; inline;
    function IsCallable: Boolean; inline;

    function OpPlus: TTopazObject;
    function OpMinus: TTopazObject;
    function OpNot: TTopazObject;
    function OpAsterisk: TTopazObject;
    function OpAt: TTopazObject;
    function OpAdd(const AObject: TTopazObject): TTopazObject;
    function OpSub(const AObject: TTopazObject): TTopazObject;
    function OpIDiv(const AObject: TTopazObject): TTopazObject;
    function OpRDiv(const AObject: TTopazObject): TTopazObject;
    function OpMod(const AObject: TTopazObject): TTopazObject;
    function OpPower(const AObject: TTopazObject): TTopazObject;
    function OpShl(const AObject: TTopazObject): TTopazObject;
    function OpShr(const AObject: TTopazObject): TTopazObject;
    function OpCast(const AObject: TTopazObject): TTopazObject;
    function OpNotEqual(const AObject: TTopazObject): TTopazObject;
    function OpEqual(const AObject: TTopazObject): TTopazObject;
    function OpLess(const AObject: TTopazObject): TTopazObject;
    function OpLessEqual(const AObject: TTopazObject): TTopazObject;
    function OpGreater(const AObject: TTopazObject): TTopazObject;
    function OpGreaterEqual(const AObject: TTopazObject): TTopazObject;
    function OpDifference(const AObject: TTopazObject): TTopazObject;
    function OpIn(const AObject: TTopazObject): TTopazObject;
    function OpAnd(const AObject: TTopazObject): TTopazObject;
    function OpOr(const AObject: TTopazObject): TTopazObject;
    function OpXor(const AObject: TTopazObject): TTopazObject;

    property Kind: TTopazObjectKind read FKind;
    property Instance: TTopazClassInstance read FInstance;
    property Callable: TTopazCallable read FCallable;
  end;

  TTopazObjects = specialize TTopazObjectList<TTopazObject>;

  TTopazClass = class;

  TTopazCallableKind = (ckFunction, ckClass);

  { TTopazCallable }

  TTopazCallable = class
  protected
    FKind: TTopazCallableKind;
  public
    constructor Create(const AKind: TTopazCallableKind = ckFunction);

    function AsString: TTopazSourceString; virtual; abstract;
    function Name: TTopazSourceString; virtual; abstract;
    function ObligatoryParamsCount: SizeInt; virtual; abstract;
    function ParamsCount: SizeInt; virtual; abstract;

    function BindSelf(const AInstance: TTopazClassInstance): TTopazCallable; virtual; abstract;
    function Invoke(var AInterpreter: TTopazInterpreter; const AParams: TTopazObjects): TTopazObject; virtual; abstract;

    property Kind: TTopazCallableKind read FKind;
  end;

  { TTopazFunctionMap }

  TTopazFunctionMap = class(specialize TTopazDictionary<TTopazSourceString, TTopazCallable>)
  private
    procedure NodeFree(var ANode: TSpecializedTopazDictionaryNode);
  public
    constructor Create;
  end;

  { TTopazClass }

  TTopazClass = class(TTopazCallable)
  protected
    FName: TTopazSourceString;
    FParent: TTopazClass;
  public

  end;

  { TTopazClassInstance }

  TTopazClassInstance = class

  end;

  { TTopazInterpreter }

  TTopazInterpreter = class

  end;

implementation

{ TTopazObject }

class function TTopazObject.NilObject: TTopazObject;
begin
  Result := FNil;
end;

constructor TTopazObject.Create;
begin
  inherited Create;

  FKind := okNil;
end;

constructor TTopazObject.Create(const AInstance: TTopazClassInstance);
begin
  inherited Create;

  FKind := okInstance;
  FCallable := nil;
  FInstance := AInstance;
end;

constructor TTopazObject.Create(const ACallable: TTopazCallable);
begin
  inherited Create;

  FKind := okCallable;
  FCallable := ACallable;
  FInstance := nil;
end;

destructor TTopazObject.Destroy;
begin
  if Assigned(FInstance) then FInstance.Free;
  if Assigned(FCallable) then FCallable.Free;

  inherited Destroy;
end;

function TTopazObject.IsNil: Boolean;
begin
  Result := FKind = okNil;
end;

function TTopazObject.IsInstance: Boolean;
begin
  Result := FKind = okInstance;
end;

function TTopazObject.IsCallable: Boolean;
begin
  Result := FKind = okCallable;
end;

function TTopazObject.OpPlus: TTopazObject;
begin
  if not IsInstance then exit(TTopazObject.Create);

  //FCallable.;
end;

function TTopazObject.OpMinus: TTopazObject;
begin
  if not IsInstance then exit(TTopazObject.Create);


end;

function TTopazObject.OpNot: TTopazObject;
begin
  if not IsInstance then exit(TTopazObject.Create);


end;

function TTopazObject.OpAsterisk: TTopazObject;
begin
  if not IsInstance then exit(TTopazObject.Create);


end;

function TTopazObject.OpAt: TTopazObject;
begin
  if IsNil then exit(TTopazObject.Create);

  Result := TTopazObject.Create();
end;

function TTopazObject.OpAdd(const AObject: TTopazObject): TTopazObject;
begin
  if not IsInstance then exit(TTopazObject.Create);


end;

function TTopazObject.OpSub(const AObject: TTopazObject): TTopazObject;
begin
  if not IsInstance then exit(TTopazObject.Create);


end;

function TTopazObject.OpIDiv(const AObject: TTopazObject): TTopazObject;
begin
  if not IsInstance then exit(TTopazObject.Create);


end;

function TTopazObject.OpRDiv(const AObject: TTopazObject): TTopazObject;
begin
  if not IsInstance then exit(TTopazObject.Create);


end;

function TTopazObject.OpMod(const AObject: TTopazObject): TTopazObject;
begin
  if not IsInstance then exit(TTopazObject.Create);


end;

function TTopazObject.OpPower(const AObject: TTopazObject): TTopazObject;
begin
  if not IsInstance then exit(TTopazObject.Create);


end;

function TTopazObject.OpShl(const AObject: TTopazObject): TTopazObject;
begin
  if not IsInstance then exit(TTopazObject.Create);


end;

function TTopazObject.OpShr(const AObject: TTopazObject): TTopazObject;
begin
  if not IsInstance then exit(TTopazObject.Create);


end;

function TTopazObject.OpCast(const AObject: TTopazObject): TTopazObject;
begin
  if not IsInstance then exit(TTopazObject.Create);


end;

function TTopazObject.OpNotEqual(const AObject: TTopazObject): TTopazObject;
begin
  if not IsInstance then exit(TTopazObject.Create);


end;

function TTopazObject.OpEqual(const AObject: TTopazObject): TTopazObject;
begin
  if not IsInstance then exit(TTopazObject.Create);


end;

function TTopazObject.OpLess(const AObject: TTopazObject): TTopazObject;
begin
  if not IsInstance then exit(TTopazObject.Create);


end;

function TTopazObject.OpLessEqual(const AObject: TTopazObject): TTopazObject;
begin
  if not IsInstance then exit(TTopazObject.Create);


end;

function TTopazObject.OpGreater(const AObject: TTopazObject): TTopazObject;
begin
  if not IsInstance then exit(TTopazObject.Create);


end;

function TTopazObject.OpGreaterEqual(const AObject: TTopazObject): TTopazObject;
begin
  if not IsInstance then exit(TTopazObject.Create);


end;

function TTopazObject.OpDifference(const AObject: TTopazObject): TTopazObject;
begin
  if not IsInstance then exit(TTopazObject.Create);


end;

function TTopazObject.OpIn(const AObject: TTopazObject): TTopazObject;
begin
  if not IsInstance then exit(TTopazObject.Create);


end;

function TTopazObject.OpAnd(const AObject: TTopazObject): TTopazObject;
begin
  if not IsInstance then exit(TTopazObject.Create);


end;

function TTopazObject.OpOr(const AObject: TTopazObject): TTopazObject;
begin
  if not IsInstance then exit(TTopazObject.Create);


end;

function TTopazObject.OpXor(const AObject: TTopazObject): TTopazObject;
begin
  if not IsInstance then exit(TTopazObject.Create);


end;

{ TTopazCallable }

constructor TTopazCallable.Create(const AKind: TTopazCallableKind);
begin
  inherited Create;

  FKind := AKind;
end;

{ TTopazFunctionMap }

procedure TTopazFunctionMap.NodeFree(var ANode: TSpecializedTopazDictionaryNode
  );
begin
  ANode.Element.Value.Free;
end;

constructor TTopazFunctionMap.Create;
begin
  inherited Create(@NodeFree);
end;

initialization
  TTopazObject.FNil := TTopazObject.Create;

finalization
  TTopazObject.FNil.Free;

end.

