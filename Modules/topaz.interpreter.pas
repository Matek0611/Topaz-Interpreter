unit Topaz.Interpreter;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, Topaz.SourceUtils, Topaz.FastContainers, Topaz.Parser.Common;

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
    FFreeInternals: Boolean;
    FRefCount: SizeUInt;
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

    function Clone: TTopazObject; virtual;

    procedure AddRef;
    procedure DecRef;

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
    property RefCount: SizeUInt read FRefCount;
  end;

  TTopazObjects = specialize TTopazObjectList<TTopazObject>;

  TTopazVisibilityLevel = (vlPrivate, vlProtected, vlPublic);

  TTopazClass = class;

  TTopazCallableKind = (ckFunction, ckClass);

  { ITopazCallable }

  ITopazCallable = interface
    function AsString: TTopazSourceString;
    function Name: TTopazSourceString;
    function ParamsCount: SizeInt;
    function RequiredParamsCount: SizeInt;
    function ParamsTypes: TTopazSourceStringArray;
    function ParamsCompatibile(const AParams: TTopazSourceStringArray): Boolean;

    function BindSelf(const AInstance: TTopazClassInstance): TTopazCallable;
    function Invoke(var AInterpreter: TTopazInterpreter; const AParams: TTopazObjects): TTopazObject;
  end;

  { TTopazCallable }

  TTopazCallable = class(TInterfacedObject, ITopazCallable)
  protected
    FKind: TTopazCallableKind;
  public
    HintDirectives: TTopazHintDirectives;

    constructor Create(const AKind: TTopazCallableKind = ckFunction);

    function AsString: TTopazSourceString; virtual; abstract;
    function Name: TTopazSourceString; virtual; abstract;
    function ParamsCount: SizeInt; virtual; abstract;
    function RequiredParamsCount: SizeInt; virtual; abstract;
    function ParamsTypes: TTopazSourceStringArray; virtual; abstract;
    function ParamsCompatibile(const AParams: TTopazSourceStringArray): Boolean;

    function BindSelf(const AInstance: TTopazClassInstance): TTopazCallable; virtual; abstract;
    function Invoke(var AInterpreter: TTopazInterpreter; const AParams: TTopazObjects): TTopazObject; virtual; abstract;

    property Kind: TTopazCallableKind read FKind;
  end;

  TTopazCallables = specialize TTopazObjectList<TTopazCallable>;

  { TTopazProperty }

  TTopazProperty = class
  public
    Name: TTopazSourceString;
    Kind: TTopazClass;
    Getter, Setter: TTopazCallable;
    IsDefault: Boolean;
    HintDirectives: TTopazHintDirectives;
  public
    constructor Create(const AName: TTopazSourceString; const AKind: TTopazClass;
      const AGetter, ASetter: TTopazCallable; const ADef: Boolean = false);
    destructor Destroy; override;
  end;

  { TTopazProperties }

  TTopazProperties = class(specialize TTopazDictionary<TTopazSourceString, TTopazProperty>)
  private
    procedure NodeFree(var ANode: TSpecializedTopazDictionaryNode); inline;
  public
    constructor Create;

    function FindDefault: TTopazProperty;
  end;

  { TTopazVariable }

  TTopazVariable = class
  private
    FName: TTopazSourceString;
    FIsConst: Boolean;
    FValue: TTopazObject;
  public
    HintDirectives: TTopazHintDirectives;

    constructor Create(const AName: TTopazSourceString;
      const AValue: TTopazObject = nil; const AConst: Boolean = false);
    destructor Destroy; override;

    property Name: TTopazSourceString read FName write FName;
    property Value: TTopazObject read FValue write FValue;
    property IsConst: Boolean read FIsConst write FIsConst;
  end;

  { TTopazVariableMap }

  TTopazVariableMap = class(specialize TTopazDictionary<TTopazSourceString, TTopazVariable>)
  private
    procedure NodeFree(var ANode: TSpecializedTopazDictionaryNode); inline;
  public
    constructor Create;
  end;

  { TTopazFunctionMap }

  TTopazFunctionMap = class(specialize TTopazDictionary<TTopazSourceString, TTopazCallable>)
  private
    procedure NodeFree(var ANode: TSpecializedTopazDictionaryNode); inline;
  public
    constructor Create;
  end;

  { TTopazFunctionListMap }

  TTopazFunctionListMap = class(specialize TTopazDictionary<TTopazSourceString, TTopazCallables>)
  private
    procedure NodeFree(var ANode: TSpecializedTopazDictionaryNode); inline;
  public
    constructor Create;
  end;

  { TTopazClass }

  TTopazClass = class(TTopazCallable)
  public type
    TTopazClasses = specialize TTopazObjectList<TTopazClass>;
  protected
    FNative: Boolean;
    FSealed: Boolean;
    FName: TTopazSourceString;
    FAncestor: TTopazClass;
    FGenerics: TTopazClasses;
    FOperators: TTopazFunctionListMap;
    FProperties: TTopazProperties;
    FConstructors: TTopazCallables;
    FDestructor: TTopazCallable;
    FPrivateFuncs, FProtectedFuncs, FPublicFuncs: TTopazFunctionListMap;
  public
    constructor Create(const AName: TTopazSourceString; const
      AAncestor: TTopazClass; const ANative: Boolean = false);
    destructor Destroy; override;

    function DefaultProperty: TTopazProperty;

    function AsString: TTopazSourceString; override;
    function Name: TTopazSourceString; override;
    function ParamsCount: SizeInt; override;
    function RequiredParamsCount: SizeInt; override;
    function ParamsTypes: TTopazSourceStringArray; override;

    function BindSelf(const AInstance: TTopazClassInstance): TTopazCallable;
      override;
    function Invoke(var AInterpreter: TTopazInterpreter;
      const AParams: TTopazObjects): TTopazObject; override;

    function FindProperty(const AName: TTopazSourceString): TTopazProperty;
    function FindConstructor(const AParams: TTopazSourceStringArray): TTopazCallable;
    function FindOperator(const AKind: TTopazSourceString; const AParams: TTopazSourceStringArray): TTopazCallable;
    function FindFunction(const AName: TTopazSourceString; const AParams: TTopazSourceStringArray;
      const ALevel: TTopazVisibilityLevel = vlPublic): TTopazCallable;

    property IsNative: Boolean read FNative write FNative;
    property IsSealed: Boolean read FSealed write FSealed;
    property ClassName: TTopazSourceString read FName write FName;
    property Ancestor: TTopazClass read FAncestor write FAncestor;
    property Generics: TTopazClasses read FGenerics;
    property Operators: TTopazFunctionListMap read FOperators;
    property Properties: TTopazProperties read FProperties;
    property Constructors: TTopazCallables read FConstructors;
    property &Destructor: TTopazCallable read FDestructor write FDestructor;
    property PrivateFuncs: TTopazFunctionListMap read FPrivateFuncs;
    property ProtectedFuncs: TTopazFunctionListMap read FProtectedFuncs;
    property PublicFuncs: TTopazFunctionListMap read FPublicFuncs;
  end;

  TTopazClasses = TTopazClass.TTopazClasses;

  { TTopazClassInstance }

  TTopazClassInstance = class
  protected
    FClassType: TTopazClass;
    FFields: TTopazVariableMap;
  public
    constructor Create(const AType: TTopazClass);
    destructor Destroy; override;

    function GetPart(const AName: TTopazSourceString; const AParams: TTopazSourceStringArray;
      const ALevel: TTopazVisibilityLevel = vlPublic): TTopazObject;
    procedure SetPart(const AName: TTopazSourceString; const AObject: TTopazObject);
  end;

  { TTopazInterpreter }

  TTopazInterpreter = class

  end;

var
  DefaultInterpreter: TTopazInterpreter = nil;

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
  FFreeInternals := true;
  FRefCount := 0;
end;

destructor TTopazObject.Destroy;
begin
  if FFreeInternals then begin
    if Assigned(FInstance) then FInstance.Free;
    if Assigned(FCallable) then FCallable.Free;
  end;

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

function TTopazObject.Clone: TTopazObject;
begin
  Result := TTopazObject.Create;

  Result.FKind := FKind;
  Result.FInstance := FInstance;
  Result.FCallable := FCallable;
  Result.FFreeInternals := false;
end;

procedure TTopazObject.AddRef;
begin
  FRefCount += 1;
end;

procedure TTopazObject.DecRef;
begin
  if FRefCount <= 0 then Free
  else FRefCount -= 1;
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
  HintDirectives := DefTopazHintDirectives;
end;

function TTopazCallable.ParamsCompatibile(
  const AParams: TTopazSourceStringArray): Boolean;
var
  p: TTopazSourceStringArray;
  i: SizeInt;
begin
  p := ParamsTypes;
  Result := true;

  if (Length(p) = Length(AParams)) or ((Length(AParams) < Length(p)) and (RequiredParamsCount = Length(AParams))) then begin
    for i := 0 to Length(AParams)-1 do
      if (p[i] <> AParams[i]) and not ((p[i] = 'AUTO') or (AParams[i] = 'AUTO')) then exit(false);
  end else Result := false;
end;

{ TTopazProperty }

constructor TTopazProperty.Create(const AName: TTopazSourceString;
  const AKind: TTopazClass; const AGetter, ASetter: TTopazCallable;
  const ADef: Boolean);
begin
  inherited Create;

  Name := AName;
  Kind := AKind;
  Getter := AGetter;
  Setter := ASetter;
  IsDefault := ADef;
  HintDirectives := DefTopazHintDirectives;
end;

destructor TTopazProperty.Destroy;
begin
  //if Assigned(Getter) then Getter.Free;
  //if Assigned(Setter) then Setter.Free;

  inherited Destroy;
end;

{ TTopazProperties }

procedure TTopazProperties.NodeFree(var ANode: TSpecializedTopazDictionaryNode);
begin
  ANode.Element.Value.Free;
end;

constructor TTopazProperties.Create;
begin
  inherited Create(@NodeFree);
end;

function TTopazProperties.FindDefault: TTopazProperty;
var
  it: TIterator;
begin
  Result := nil;
  it := ItStart;

  while it <> ItEnd do begin
    if it.Current.Element.Value.IsDefault then
      exit(it.Current.Element.Value);

    it.Inc;
  end;
end;

{ TTopazVariable }

constructor TTopazVariable.Create(const AName: TTopazSourceString;
  const AValue: TTopazObject; const AConst: Boolean);
begin
  inherited Create;

  FName := AName;
  FValue := AValue;
  FIsConst := AConst;
end;

destructor TTopazVariable.Destroy;
begin
  if Assigned(FValue) then FValue.Free;

  inherited Destroy;
end;

{ TTopazVariableMap }

procedure TTopazVariableMap.NodeFree(var ANode: TSpecializedTopazDictionaryNode
  );
begin
  ANode.Element.Value.Free;
end;

constructor TTopazVariableMap.Create;
begin
  inherited Create(@NodeFree);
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

{ TTopazFunctionListMap }

procedure TTopazFunctionListMap.NodeFree(
  var ANode: TSpecializedTopazDictionaryNode);
begin
  ANode.Element.Value.Free;
end;

constructor TTopazFunctionListMap.Create;
begin
  inherited Create(@NodeFree);
end;

{ TTopazClass }

constructor TTopazClass.Create(const AName: TTopazSourceString;
  const AAncestor: TTopazClass; const ANative: Boolean);
begin
  inherited Create(ckClass);

  FName := AName;
  FAncestor := AAncestor;
  FNative := ANative;
  FSealed := false;

  FGenerics := TTopazClasses.Create;
  FConstructors := TTopazCallables.Create;
  FOperators := TTopazFunctionListMap.Create;
  FProperties := TTopazProperties.Create;
  FPrivateFuncs := TTopazFunctionListMap.Create;
  FProtectedFuncs := TTopazFunctionListMap.Create;
  FPublicFuncs := TTopazFunctionListMap.Create;
end;

destructor TTopazClass.Destroy;
begin
  if Assigned(FAncestor) then FAncestor.Free;
  if Assigned(FDestructor) then FDestructor.Free;

  FGenerics.Free;
  FConstructors.Free;
  FOperators.Free;
  FProperties.Free;
  FPrivateFuncs.Free;
  FProtectedFuncs.Free;
  FPublicFuncs.Free;

  inherited Destroy;
end;

function TTopazClass.DefaultProperty: TTopazProperty;
var
  p: TTopazClass;
  prop: TTopazProperty;
begin
  Result := nil;
  p := self;

  repeat
    prop := p.Properties.FindDefault;

    if Assigned(prop) then
      exit(prop);

    p := p.FAncestor;
  until not Assigned(p);
end;

function TTopazClass.AsString: TTopazSourceString;
begin
  Result := '<class "' + FName + '">';
end;

function TTopazClass.Name: TTopazSourceString;
begin
  Result := UpperCase(FName);
end;

function TTopazClass.ParamsCount: SizeInt;
begin
  Result := 1;
end;

function TTopazClass.RequiredParamsCount: SizeInt;
begin
  Result := 1;
end;

function TTopazClass.ParamsTypes: TTopazSourceStringArray;
begin
  SetLength(Result, 1);
  Result[0] := 'AUTO';
end;

function TTopazClass.BindSelf(const AInstance: TTopazClassInstance
  ): TTopazCallable;
begin
  Result := self;
end;

function TTopazClass.Invoke(var AInterpreter: TTopazInterpreter;
  const AParams: TTopazObjects): TTopazObject;
begin
  Result := nil; // cast => clone?
end;

function TTopazClass.FindProperty(const AName: TTopazSourceString
  ): TTopazProperty;
var
  p: TTopazClass;
begin
  Result := nil;
  p := self;

  repeat
    if p.FProperties.FindOnly(AName, Result) then exit;

    if Assigned(p.FAncestor) then
      p := p.FAncestor
    else
      p := nil;
  until not Assigned(p);
end;

function TTopazClass.FindConstructor(const AParams: TTopazSourceStringArray
  ): TTopazCallable;
var
  p: TTopazClass;
  i: SizeInt;
begin
  Result := nil;
  p := self;

  repeat
    if p.FConstructors.Count > 0 then begin
      for i := 0 to p.FConstructors.Count-1 do
        if p.FConstructors[i].ParamsCompatibile(AParams) then
          exit(p.FConstructors[i]);

      break;
    end;

    if Assigned(p.FAncestor) then
      p := p.FAncestor
    else
      p := nil;
  until not Assigned(p);
end;

function TTopazClass.FindOperator(const AKind: TTopazSourceString;
  const AParams: TTopazSourceStringArray): TTopazCallable;
var
  i: SizeInt;
  funcs: TTopazCallables;
  p: TTopazClass;
begin
  Result := nil;
  p := self;

  repeat
    if p.FOperators.FindOnly(AKind, funcs) then
      for i := funcs.Count-1 downto 0 do begin
        if funcs[i].ParamsCompatibile(AParams) then exit(funcs[i]);
      end;

    if Assigned(p.FAncestor) then
      p := p.FAncestor
    else
      p := nil;
  until not Assigned(p);
end;

function TTopazClass.FindFunction(const AName: TTopazSourceString;
  const AParams: TTopazSourceStringArray; const ALevel: TTopazVisibilityLevel
  ): TTopazCallable;
var
  x: array of TTopazFunctionListMap;
  funcs: TTopazCallables;
  xi, i: SizeInt;
  p: TTopazClass;
  lvl: TTopazVisibilityLevel;
begin
  Result := nil;
  p := self;
  lvl := ALevel;

  repeat
    SetLength(x, 1);
    x[0] := p.FPublicFuncs;
    if lvl in [vlPrivate, vlProtected] then begin
      SetLength(x, Length(x)+1);
      x[High(x)] := p.FProtectedFuncs;
    end;
    if lvl = vlPrivate then begin
      SetLength(x, Length(x)+1);
      x[High(x)] := p.FPrivateFuncs;
      lvl := vlProtected; // prywatne metody dostępne są tylko dla danej klasy
    end;

    for xi := Low(x) to High(x) do begin
      if x[xi].FindOnly(AName, funcs) then begin
        for i := funcs.Count-1 downto 0 do begin // od ostatnich do najstarszych
          if funcs[i].ParamsCompatibile(AParams) then exit(funcs[i]);
        end;
      end;
    end;

    if Assigned(p.FAncestor) then
      p := p.FAncestor
    else
      p := nil;
  until not Assigned(p);
end;

{ TTopazClassInstance }

constructor TTopazClassInstance.Create(const AType: TTopazClass);
begin
  inherited Create;

  FClassType := AType;
  FFields := TTopazVariableMap.Create;
end;

destructor TTopazClassInstance.Destroy;
var
  p: TTopazClass;
  c: TTopazCallable; // chyba niech zostanie klasa a nie interfejs
begin
  p := FClassType;

  repeat
    if Assigned(p.FDestructor) then begin
      c := p.FDestructor.BindSelf(self);
      c.Invoke(DefaultInterpreter, nil);
    end;

    if Assigned(p.FAncestor) then
      p := p.FAncestor
    else
      p := nil;
  until not Assigned(p);

  FFields.Free;

  inherited Destroy;
end;

function TTopazClassInstance.GetPart(const AName: TTopazSourceString;
  const AParams: TTopazSourceStringArray; const ALevel: TTopazVisibilityLevel
  ): TTopazObject;
var
  prop: TTopazProperty;
  func: TTopazCallable;
  field: TTopazVariable;
begin
  prop := FClassType.FindProperty(AName);
  if Assigned(prop) then
    exit(TTopazObject.Create(prop.Getter.BindSelf(self)));

  if FFields.FindOnly(AName, field) then
    exit(field.Value);

  func := FClassType.FindFunction(AName, AParams, ALevel);
  if Assigned(func) then
    exit(TTopazObject.Create(func.BindSelf(self)));

  Result := TTopazObject.Create;
end;

procedure TTopazClassInstance.SetPart(const AName: TTopazSourceString;
  const AObject: TTopazObject);
var
  field: TTopazVariable;
begin
  if FFields.FindOnly(AName, field) then begin
    if Assigned(field.Value) and (field.Value <> AObject) then field.Value.DecRef;
    field.Value := AObject;
  end;
end;

initialization
  TTopazObject.FNil := TTopazObject.Create;

  DefaultInterpreter := TTopazInterpreter.Create;

finalization
  TTopazObject.FNil.Free;

  DefaultInterpreter.Free;

end.

