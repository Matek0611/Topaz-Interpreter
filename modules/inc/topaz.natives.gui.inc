type
  TTopazUIStringWords = array of UnicodeString;
  PGUICanvas = ^TTopazUIElementCanvas;
  PTopazUIEventHandlers = ^TTopazUIEventHandlers;
  PTopazGUIMenuItemReference = ^TTopazGUIMenuItemReference;
  TTopazGUIMenuItemReference = record
    Menu: PTopazUIContextMenu;
    Tag: PtrInt;
  end;

  { TTopazXTypeGUIEvents }

  TTopazXTypeGUIEvents = class(TTopazXTypeComponent)
  private
    FGetter, FSetter: TTopazXFunctionInbuiltOverload;
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;
    destructor Destroy; override;

    procedure Setup; override;

    function DefaultValue: TTopazXObject; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    function GetPropertyIndexer(ABase: TTopazXObject; AGetter: Boolean): TTopazXFunctionOverload; override;
  end;

  { TTopazXTypeGUICanvas }

  TTopazXTypeGUICanvas = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;

    procedure Setup; override;

    function DefaultValue: TTopazXObject; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
  end;

  { TTopazXTypeGUIElement }

  TTopazXTypeGUIElement = class(TTopazXTypeComponent)
  private
    FControl: TTopazUIControlKind;
  public
    constructor Create(AVM: TTopazXVirtualMachine; AControl: TTopazUIControlKind;
      const AName: UnicodeString); reintroduce;

    procedure Setup; override;

    function DefaultValue: TTopazXObject; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
  end;

  { TTopazXTypeGUIContextMenu }

  TTopazXTypeGUIContextMenu = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;

    procedure Setup; override;

    function DefaultValue: TTopazXObject; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
  end;

  { TTopazXTypeGUIMenuItem }

  TTopazXTypeGUIMenuItem = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;

    procedure Setup; override;

    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
  end;

procedure SetSlot(AObj: TTopazXObject; AIndex: SizeInt; AValue: Pointer);
var
  Slot: TTopazXObject;
begin
  Slot := PTopazXObject(AObj.Data)[AIndex];
  if not Assigned(Slot) then begin
    Slot := TTopazXObject.New(TTopazXVirtualMachine(AObj.Typ.VM), TTopazXType(AObj.Typ.VM.BasicTypeByKind(okPointer)));
    PTopazXObject(AObj.Data)[AIndex] := Slot;
    AObj.AddChild(Slot);
  end;
  Slot.Data := AValue;
end;

function UIHandlerThunk(AEvent: PTopazUIEvent; AUserData: Pointer): Boolean;
var
  Cb: TTopazXHostCallback;
  VM: TTopazXVirtualMachine;
  Details: TTopazXObject;
  Items: TTopazXObjectArray;
  Handled: Boolean;

  procedure Put(const AKey: UnicodeString; AValue: TTopazXObject);
  begin
    SetLength(Items, Length(Items) + 2);
    Items[High(Items) - 1] := TTopazXObject(VM.CreateObjectUnicode(AKey));
    Items[High(Items)] := AValue;
  end;

begin
  Result := False;
  Cb := TTopazXHostCallback(AUserData);
  VM := Cb.VM;
  Items := nil;

  Details := TTopazXObject.New(VM, TTopazXType(VM.GetGlobalType(TopazGUIHashPropertyMap)));
  Put('Type', TTopazXObject(VM.CreateObjectUnicode(TopazUIEventName(AEvent^.&Type))));
  Put('X', TTopazXObject(VM.CreateObjectLongInteger(AEvent^.LocalPosition.X)));
  Put('Y', TTopazXObject(VM.CreateObjectLongInteger(AEvent^.LocalPosition.Y)));
  Put('ScreenX', TTopazXObject(VM.CreateObjectLongInteger(AEvent^.GlobalPosition.X)));
  Put('ScreenY', TTopazXObject(VM.CreateObjectLongInteger(AEvent^.GlobalPosition.Y)));
  Put('Buttons', TTopazXObject(VM.CreateObjectLongInteger(AEvent^.MouseButtons)));
  Put('Clicks', TTopazXObject(VM.CreateObjectLongInteger(AEvent^.MouseClicks)));
  Put('DeltaX', TTopazXObject(VM.CreateObjectDouble(AEvent^.ScrollingDeltaX)));
  Put('DeltaY', TTopazXObject(VM.CreateObjectDouble(AEvent^.ScrollingDeltaY)));
  Put('Ctrl', TTopazXObject(VM.CreateObjectBoolean(AEvent^.CtrlKey)));
  Put('Shift', TTopazXObject(VM.CreateObjectBoolean(AEvent^.ShiftKey)));
  Put('Alt', TTopazXObject(VM.CreateObjectBoolean(AEvent^.AltKey)));
  Put('Meta', TTopazXObject(VM.CreateObjectBoolean(AEvent^.MetaKey)));
  Put('Key', TTopazXObject(VM.CreateObjectLongInteger(AEvent^.KeyCode)));
  Put('Text', TTopazXObject(VM.CreateObjectUnicode(AEvent^.Text)));
  Put('Width', TTopazXObject(VM.CreateObjectLongInteger(AEvent^.Dimensions.X)));
  Put('Height', TTopazXObject(VM.CreateObjectLongInteger(AEvent^.Dimensions.Y)));
  TTopazXTypeMap(Details.Typ).SetObjectItems(Details, Items);

  if Cb.Call([Cb.Sender, Details], Handled) then
    Result := Handled;
end;

procedure UIHandlerRelease(AUserData: Pointer);
begin
  TTopazXHostCallback(AUserData).Free;
end;

function GUIEvents_Handlers(AObj: TTopazXObject): PTopazUIEventHandlers; inline;
begin
  Result := PTopazUIEventHandlers(PTopazXObject(AObj.Data)[0].Data);
end;

function GUIEvents_Set(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
begin
  Result := True;
  GUIEvents_Handlers(AArguments[0])^.SetHandler(
    TopazLowerCase(UnicodeString(AArguments[1].Data)), @UIHandlerThunk,
    TTopazXHostCallback.Create(VM, AArguments[2], TTopazXObject(PTopazXObject(AArguments[0].Data)[1].Data)),
    @UIHandlerRelease
  );
end;

function GUIEvents_Get(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(AVM.CreateObjectBoolean(
    GUIEvents_Handlers(AArguments[0])^.Has(TopazLowerCase(UnicodeString(AArguments[1].Data)))));
end;

function GUIEvents_Remove(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  GUIEvents_Handlers(AArguments[0])^.Remove(TopazLowerCase(UnicodeString(AArguments[1].Data)));
end;

function NewEventsProxy(AVM: TTopazXVirtualMachine; AHandlers: PTopazUIEventHandlers;
  AOwner: TTopazXObject): TTopazXObject;
begin
  Result := TTopazXObject.New(AVM, TTopazXType(AVM.Modules[TopazGUIHashModule].Types[TopazGUIHashEvents]));
  SetSlot(Result, 0, AHandlers);
  SetSlot(Result, 1, AOwner);
end;

procedure NativeProperty(AVM: TTopazXVirtualMachine; AType: TTopazXTypeComponent;
  const AName: UnicodeString; AValueType: TTopazXType;
  AGetter, ASetter: TTopazXFunctionOverloadCodePtr);
var
  Getter, Setter: TTopazXFunctionInbuiltOverload;
begin
  Getter := TTopazXFunctionInbuiltOverload.Create(
    'GET' + AName, AGetter,
    TTopazFunctionPrototype.Create([fpfMethod, fpfPublic, fpfInbuilt], AValueType)
  );
  Setter := nil;
  if Assigned(ASetter) then
    Setter := TTopazXFunctionInbuiltOverload.Create(
      'SET' + AName, ASetter,
      TTopazFunctionPrototype.Create(
        [fpfMethod, fpfPublic, fpfInbuilt], nil, 'VALUE',
        TTopazFunctionPrototypeParamProperty.Create(AValueType, prfConst)
      )
    );

  AType.Fields.AddField(
    TTopazXTypeComponentField.Create(AName, AVM.BasicTypeByKind(okProperty), True, Getter, Setter)
  );
end;

procedure NativeMethod(AType: TTopazXTypeComponent; const AName: UnicodeString;
  ACode: TTopazXFunctionOverloadCodePtr; AReturn: TTopazXType;
  const ANames: array of UnicodeString; const ATypes: array of TTopazXType;
  ADefaults: SizeInt = 0);
var
  Proto: TTopazFunctionPrototype;
  Func: TTopazXFunction;
  Ovrl: TTopazXFunctionInbuiltOverload;
  I: SizeInt;
begin
  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfMethod, fpfPublic, fpfInbuilt];
  Proto.ReturnXType := AReturn;

  for I := 0 to High(ANames) do
    if I >= Length(ANames) - ADefaults then
      Proto.AddParam(ANames[I], TTopazFunctionPrototypeParamProperty.Create(ATypes[I], prfConst, ATypes[I].DefaultValue))
    else
      Proto.AddParam(ANames[I], TTopazFunctionPrototypeParamProperty.Create(ATypes[I], prfConst));

  Proto.UpdateHash;

  Func := TTopazXFunction.Create(AName);
  Ovrl := TTopazXFunctionInbuiltOverload.Create(ACode, AName);
  Ovrl.Prototype := Proto;
  Func.Overloads.Add(Ovrl);
  AType.Methods.AddMethod(Func);
end;

{ TTopazXTypeGUIEvents }

constructor TTopazXTypeGUIEvents.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;

  FVM := AVM;
  FCustomName := 'GUIEVENTS';
end;

destructor TTopazXTypeGUIEvents.Destroy;
begin
  FGetter.Free;
  FSetter.Free;

  inherited Destroy;
end;

procedure TTopazXTypeGUIEvents.Setup;
var
  Proto: TTopazFunctionPrototype;
  StrType, PtrType: TTopazXType;
begin
  inherited Setup;

  StrType := VM.BasicTypeByKind(okUnicodeString);
  PtrType := VM.BasicTypeByKind(okPointer);

  Fields.AddField(TTopazXTypeComponentField.Create('DATA', PtrType, False, nil, nil), False);
  Fields.AddField(TTopazXTypeComponentField.Create('OWNER', PtrType, False, nil, nil), False);

  NativeMethod(Self, 'REMOVE', @GUIEvents_Remove, nil, ['NAME'], [StrType]);

  Proto := Default(TTopazFunctionPrototype);
  Proto.ReturnXType := VM.BasicTypeByKind(okBoolean);
  Proto.Flags := [fpfInbuilt, fpfMethod];
  Proto.AddParam('NAME', TTopazFunctionPrototypeParamProperty.Create(StrType, prfConst));
  Proto.UpdateHash;

  FGetter := TTopazXFunctionInbuiltOverload.Create(@GUIEvents_Get, 'EVENTS[NAME]');
  FGetter.Prototype := Proto;

  FSetter := TTopazXFunctionInbuiltOverload.Create(@GUIEvents_Set, 'EVENTS(NAME, VALUE)');
  Proto.AddParam('VALUE', TTopazFunctionPrototypeParamProperty.Create(VM.BasicTypeByKind(okFunctionOverloads), prfConst));
  Proto.ReturnXType := nil;
  Proto.UpdateHash;
  FSetter.Prototype := Proto;
end;

function TTopazXTypeGUIEvents.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

procedure TTopazXTypeGUIEvents.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);

  SetSlot(AObject, 0, nil);
  SetSlot(AObject, 1, nil);
end;

function TTopazXTypeGUIEvents.GetPropertyIndexer(ABase: TTopazXObject;
  AGetter: Boolean): TTopazXFunctionOverload;
begin
  if AGetter then
    Result := FGetter
  else
    Result := FSetter;
end;

{ canvas }

function CvOf(const AArgs: TTopazXObjectArray; out ACanvas: PGUICanvas): Boolean; inline;
begin
  ACanvas := PGUICanvas(PTopazXObject(AArgs[0].Data)[0].Data);
  Result := Assigned(ACanvas) and ACanvas^.Active;
end;

function AD(const AArgs: TTopazXObjectArray; AIndex: SizeInt): Double; inline;
begin
  Result := Double(AArgs[AIndex].Data^);
end;

function AC(const AArgs: TTopazXObjectArray; AIndex: SizeInt): TTopazUIColor; inline;
begin
  Result := TTopazUIColor(Int64(AArgs[AIndex].Data^));
end;

function CvRect(const AArgs: TTopazXObjectArray): TTopazUIRect; inline;
begin
  Result := TTopazUIRect.Bounds(AD(AArgs, 1), AD(AArgs, 2), AD(AArgs, 3), AD(AArgs, 4));
end;

function CvWidth(const AArgs: TTopazXObjectArray; AIndex: SizeInt): Double; inline;
begin
  Result := AD(AArgs, AIndex);
  if Result <= 0 then
    Result := 1;
end;

function Canvas_Save(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  if CvOf(AArguments, Cv) then Cv^.Save;
end;

function Canvas_Restore(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  if CvOf(AArguments, Cv) then Cv^.Restore;
end;

function Canvas_Translate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  if CvOf(AArguments, Cv) then Cv^.Translate(AD(AArguments, 1), AD(AArguments, 2));
end;

function Canvas_Scale(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  if CvOf(AArguments, Cv) then Cv^.ScaleBy(AD(AArguments, 1), AD(AArguments, 2));
end;

function Canvas_Rotate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  if CvOf(AArguments, Cv) then Cv^.Rotate(AD(AArguments, 1));
end;

function Canvas_SetOpacity(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  if CvOf(AArguments, Cv) then Cv^.SetOpacity(AD(AArguments, 1));
end;

function Canvas_SetShadow(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  if CvOf(AArguments, Cv) then
    Cv^.SetShadow(AC(AArguments, 1), AD(AArguments, 2), AD(AArguments, 3), AD(AArguments, 4));
end;

function Canvas_ClearShadow(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  if CvOf(AArguments, Cv) then Cv^.ClearShadow;
end;

function Canvas_ClipRect(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  if not CvOf(AArguments, Cv) then exit;
  if AD(AArguments, 5) > 0 then
    Cv^.ClipRoundRect(CvRect(AArguments), AD(AArguments, 5))
  else
    Cv^.ClipRect(CvRect(AArguments));
end;

function Canvas_FillRect(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Cv: PGUICanvas;
  Brush: TTopazUIElementShapeBrush;
begin
  Result := True;
  if not CvOf(AArguments, Cv) then exit;
  Brush.SetSolid(AC(AArguments, 5));
  if AD(AArguments, 6) > 0 then
    Cv^.FillRoundRect(CvRect(AArguments), AD(AArguments, 6), Brush)
  else
    Cv^.FillRect(CvRect(AArguments), Brush);
end;

function Canvas_StrokeRect(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  if not CvOf(AArguments, Cv) then exit;
  if AD(AArguments, 7) > 0 then
    Cv^.StrokeRoundRect(CvRect(AArguments), AD(AArguments, 7), AC(AArguments, 5), CvWidth(AArguments, 6))
  else
    Cv^.StrokeRect(CvRect(AArguments), AC(AArguments, 5), CvWidth(AArguments, 6));
end;

function Canvas_FillGradient(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Cv: PGUICanvas;
  Brush: TTopazUIElementShapeBrush;
begin
  Result := True;
  if not CvOf(AArguments, Cv) then exit;
  Brush.SetLinear(AD(AArguments, 5), AC(AArguments, 6), AC(AArguments, 7));
  if AD(AArguments, 8) > 0 then
    Cv^.FillRoundRect(CvRect(AArguments), AD(AArguments, 8), Brush)
  else
    Cv^.FillRect(CvRect(AArguments), Brush);
end;

function Canvas_FillEllipse(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Cv: PGUICanvas;
  Brush: TTopazUIElementShapeBrush;
begin
  Result := True;
  if not CvOf(AArguments, Cv) then exit;
  Brush.SetSolid(AC(AArguments, 5));
  Cv^.FillEllipse(CvRect(AArguments), Brush);
end;

function Canvas_StrokeEllipse(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  if CvOf(AArguments, Cv) then
    Cv^.StrokeEllipse(CvRect(AArguments), AC(AArguments, 5), CvWidth(AArguments, 6));
end;

function Canvas_DrawLine(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  if CvOf(AArguments, Cv) then
    Cv^.DrawLine(AD(AArguments, 1), AD(AArguments, 2), AD(AArguments, 3), AD(AArguments, 4),
      AC(AArguments, 5), CvWidth(AArguments, 6));
end;

function Canvas_BeginPath(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  if CvOf(AArguments, Cv) then Cv^.BeginPath;
end;

function Canvas_MoveTo(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  if CvOf(AArguments, Cv) then Cv^.MoveTo(AD(AArguments, 1), AD(AArguments, 2));
end;

function Canvas_LineTo(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  if CvOf(AArguments, Cv) then Cv^.LineTo(AD(AArguments, 1), AD(AArguments, 2));
end;

function Canvas_QuadTo(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  if CvOf(AArguments, Cv) then
    Cv^.QuadTo(AD(AArguments, 1), AD(AArguments, 2), AD(AArguments, 3), AD(AArguments, 4));
end;

function Canvas_CurveTo(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  if CvOf(AArguments, Cv) then
    Cv^.CurveTo(AD(AArguments, 1), AD(AArguments, 2), AD(AArguments, 3), AD(AArguments, 4),
      AD(AArguments, 5), AD(AArguments, 6));
end;

function Canvas_ArcTo(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  if CvOf(AArguments, Cv) then
    Cv^.ArcTo(AD(AArguments, 1), AD(AArguments, 2), AD(AArguments, 3), AD(AArguments, 4), AD(AArguments, 5));
end;

function Canvas_ClosePath(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  if CvOf(AArguments, Cv) then Cv^.ClosePath;
end;

function Canvas_FillPath(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Cv: PGUICanvas;
  Brush: TTopazUIElementShapeBrush;
begin
  Result := True;
  if not CvOf(AArguments, Cv) then exit;
  Brush.SetSolid(AC(AArguments, 1));
  Cv^.FillPath(Brush);
end;

function Canvas_StrokePath(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  if CvOf(AArguments, Cv) then Cv^.StrokePath(AC(AArguments, 1), CvWidth(AArguments, 2));
end;

function Canvas_DrawText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Cv: PGUICanvas;
  Block: TTopazUIElementTextBlock;
  Txt: TTopazUIElementText;
begin
  Result := True;
  if not CvOf(AArguments, Cv) then exit;

  Block.Init;
  Txt.Init;
  Txt.Content := UnicodeString(AArguments[1].Data);
  Txt.Visible := True;
  Txt.Color := AC(AArguments, 6);
  if AD(AArguments, 7) > 0 then
    Txt.Font.Size := AD(AArguments, 7);
  Block.AddText(Txt);
  Cv^.DrawText(Block, TTopazUIRect.Bounds(AD(AArguments, 2), AD(AArguments, 3), AD(AArguments, 4), AD(AArguments, 5)));
end;

function Canvas_GetWidth(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  Cv := PGUICanvas(PTopazXObject(AArguments[0].Data)[0].Data);
  AResult := TTopazXObject(TTopazXVirtualMachine(AVM).CreateObjectDouble(Cv^.Width));
end;

function Canvas_GetHeight(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  Cv := PGUICanvas(PTopazXObject(AArguments[0].Data)[0].Data);
  AResult := TTopazXObject(TTopazXVirtualMachine(AVM).CreateObjectDouble(Cv^.Height));
end;

{ TTopazXTypeGUICanvas }

constructor TTopazXTypeGUICanvas.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;

  FVM := AVM;
  FCustomName := 'GUICANVAS';
end;

procedure TTopazXTypeGUICanvas.Setup;
var
  D, C, S: TTopazXType;
begin
  inherited Setup;

  D := VM.BasicTypeByKind(okDouble);
  C := VM.Modules[TopazGUIHashModule].Types[TopazGUIHashColor];
  S := VM.BasicTypeByKind(okUnicodeString);

  Fields.AddField(TTopazXTypeComponentField.Create('DATA', VM.BasicTypeByKind(okPointer), False, nil, nil), False);
  NativeProperty(VM, Self, 'WIDTH', D, @Canvas_GetWidth, nil);
  NativeProperty(VM, Self, 'HEIGHT', D, @Canvas_GetHeight, nil);

  NativeMethod(Self, 'SAVE', @Canvas_Save, nil, [], []);
  NativeMethod(Self, 'RESTORE', @Canvas_Restore, nil, [], []);
  NativeMethod(Self, 'TRANSLATE', @Canvas_Translate, nil, ['X', 'Y'], [D, D]);
  NativeMethod(Self, 'SCALE', @Canvas_Scale, nil, ['X', 'Y'], [D, D]);
  NativeMethod(Self, 'ROTATE', @Canvas_Rotate, nil, ['RADIANS'], [D]);
  NativeMethod(Self, 'SETOPACITY', @Canvas_SetOpacity, nil, ['OPACITY'], [D]);
  NativeMethod(Self, 'SETSHADOW', @Canvas_SetShadow, nil, ['COLOR', 'BLUR', 'OFFSETX', 'OFFSETY'], [C, D, D, D]);
  NativeMethod(Self, 'CLEARSHADOW', @Canvas_ClearShadow, nil, [], []);
  NativeMethod(Self, 'CLIPRECT', @Canvas_ClipRect, nil, ['X', 'Y', 'W', 'H', 'RADIUS'], [D, D, D, D, D], 1);
  NativeMethod(Self, 'FILLRECT', @Canvas_FillRect, nil, ['X', 'Y', 'W', 'H', 'COLOR', 'RADIUS'], [D, D, D, D, C, D], 1);
  NativeMethod(Self, 'STROKERECT', @Canvas_StrokeRect, nil, ['X', 'Y', 'W', 'H', 'COLOR', 'WIDTH', 'RADIUS'], [D, D, D, D, C, D, D], 2);
  NativeMethod(Self, 'FILLGRADIENT', @Canvas_FillGradient, nil, ['X', 'Y', 'W', 'H', 'ANGLE', 'FROM', 'TO', 'RADIUS'], [D, D, D, D, D, C, C, D], 1);
  NativeMethod(Self, 'FILLELLIPSE', @Canvas_FillEllipse, nil, ['X', 'Y', 'W', 'H', 'COLOR'], [D, D, D, D, C]);
  NativeMethod(Self, 'STROKEELLIPSE', @Canvas_StrokeEllipse, nil, ['X', 'Y', 'W', 'H', 'COLOR', 'WIDTH'], [D, D, D, D, C, D], 1);
  NativeMethod(Self, 'DRAWLINE', @Canvas_DrawLine, nil, ['X1', 'Y1', 'X2', 'Y2', 'COLOR', 'WIDTH'], [D, D, D, D, C, D], 1);
  NativeMethod(Self, 'BEGINPATH', @Canvas_BeginPath, nil, [], []);
  NativeMethod(Self, 'MOVETO', @Canvas_MoveTo, nil, ['X', 'Y'], [D, D]);
  NativeMethod(Self, 'LINETO', @Canvas_LineTo, nil, ['X', 'Y'], [D, D]);
  NativeMethod(Self, 'QUADTO', @Canvas_QuadTo, nil, ['CX', 'CY', 'X', 'Y'], [D, D, D, D]);
  NativeMethod(Self, 'CURVETO', @Canvas_CurveTo, nil, ['C1X', 'C1Y', 'C2X', 'C2Y', 'X', 'Y'], [D, D, D, D, D, D]);
  NativeMethod(Self, 'ARCTO', @Canvas_ArcTo, nil, ['CX', 'CY', 'RADIUS', 'START', 'END'], [D, D, D, D, D]);
  NativeMethod(Self, 'CLOSEPATH', @Canvas_ClosePath, nil, [], []);
  NativeMethod(Self, 'FILLPATH', @Canvas_FillPath, nil, ['COLOR'], [C]);
  NativeMethod(Self, 'STROKEPATH', @Canvas_StrokePath, nil, ['COLOR', 'WIDTH'], [C, D], 1);
  NativeMethod(Self, 'DRAWTEXT', @Canvas_DrawText, nil, ['TEXT', 'X', 'Y', 'W', 'H', 'COLOR', 'SIZE'], [S, D, D, D, D, C, D], 1);
end;

function TTopazXTypeGUICanvas.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

procedure TTopazXTypeGUICanvas.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);

  SetSlot(AObject, 0, nil);
end;

{ element value helpers }

function ElOf(AObj: TTopazXObject): PTopazUIElement;
begin
  Result := nil;
  if Assigned(AObj) and Assigned(AObj.Data) then
    Result := PTopazUIElement(PTopazXObject(AObj.Data)[0].Data);
  if not Assigned(Result) then
    raise Exception.Create('UI element argument is not an initialized element (type ' +
      IfThen(Assigned(AObj), UnicodeString(AObj.Typ.Name), 'nil') + ')');
end;

function ElWindowLayout(AEl: PTopazUIElement): Boolean;
var
  Root: PTopazUIElement;
begin
  Root := AEl;
  while Assigned(Root) and (Root^.ParentType = eptElement) do
    Root := Root^.ParentElement;

  Result := Assigned(Root) and (Root^.ParentType = eptWindow);
  if Result then
    Root^.ParentWindow^.LayoutElements;
end;

procedure ElRefresh(AEl: PTopazUIElement);
begin
  AEl^.UpdateNative;
  ElWindowLayout(AEl);
  AEl^.Invalidate;
end;

function CastObj(AVM: TTopazXVirtualMachine; AObj: TTopazXObject;
  AKind: TTopazObjectKind): TTopazXObject;
var
  Casted: TTopazXObject;
begin
  Result := nil;
  if Assigned(AObj) and AObj.PerformCast(AVM.BasicTypeByKind(AKind), Casted) then
    Result := TTopazXObject(AVM.GC.RetrieveLiteral(Casted));
end;

function InnerKind(AObj: TTopazXObject): TTopazObjectKind;
var
  Typ: TTopazXType;
begin
  Typ := AObj.Typ.WithoutAlias;
  if Typ.IsAuto and (AObj.TypData is TTopazXTypeAutoData) and
     Assigned(TTopazXTypeAutoData(AObj.TypData).Typ) then
    Typ := TTopazXTypeAutoData(AObj.TypData).Typ.WithoutAlias;
  Result := Typ.Kind;
end;

function ObjStr(AVM: TTopazXVirtualMachine; AObj: TTopazXObject; out AValue: UnicodeString): Boolean;
var
  C: TTopazXObject;
begin
  C := CastObj(AVM, AObj, okUnicodeString);
  Result := Assigned(C);
  if Result then
    AValue := UnicodeString(C.Data);
end;

function ObjDbl(AVM: TTopazXVirtualMachine; AObj: TTopazXObject; out AValue: Double): Boolean;
var
  C: TTopazXObject;
begin
  C := CastObj(AVM, AObj, okDouble);
  Result := Assigned(C);
  if Result then
    AValue := Double(C.Data^);
end;

function ObjBool(AVM: TTopazXVirtualMachine; AObj: TTopazXObject; out AValue: Boolean): Boolean;
var
  C: TTopazXObject;
begin
  C := CastObj(AVM, AObj, okBoolean);
  Result := Assigned(C);
  if Result then
    AValue := Boolean(C.Data^);
end;

function IsStringKind(AKind: TTopazObjectKind): Boolean; inline;
begin
  Result := AKind in [okUnicodeString, okAnsiString, okWideString, okRawByteString];
end;

function ParseNumber(const AText: UnicodeString; out AValue: Double): Boolean;
var
  FS: TFormatSettings;
begin
  FS := DefaultFormatSettings;
  FS.DecimalSeparator := '.';
  Result := TryStrToFloat(string(Trim(AText)), AValue, FS);
end;

function ParseLength(const AText: UnicodeString; out ALength: TTopazUILength): Boolean;
var
  T: UnicodeString;
  V: Double;
begin
  Result := True;
  T := Trim(TopazLowerCase(AText));

  if (T = '') or (T = 'auto') then
    ALength := TTopazUILength.Auto
  else if Copy(T, Length(T), 1) = '%' then begin
    Result := ParseNumber(Copy(T, 1, Length(T) - 1), V);
    ALength := TTopazUILength.Percent(V);
  end else if Copy(T, Length(T) - 1, 2) = 'fr' then begin
    Result := ParseNumber(Copy(T, 1, Length(T) - 2), V);
    ALength := TTopazUILength.Fr(V);
  end else if Copy(T, Length(T) - 1, 2) = 'px' then begin
    Result := ParseNumber(Copy(T, 1, Length(T) - 2), V);
    ALength := TTopazUILength.Px(V);
  end else begin
    Result := ParseNumber(T, V);
    ALength := TTopazUILength.Px(V);
  end;
end;

procedure SplitItems(const AText: UnicodeString; out AItems: TTopazUIStringWords);
var
  I: SizeInt;
  Cur: UnicodeString;
begin
  AItems := nil;
  Cur := '';
  for I := 1 to Length(AText) do
    if AText[I] = '|' then begin
      SetLength(AItems, Length(AItems) + 1);
      AItems[High(AItems)] := Cur;
      Cur := '';
    end else
      Cur += AText[I];

  SetLength(AItems, Length(AItems) + 1);
  AItems[High(AItems)] := Cur;
end;

procedure SplitWords(const AText: UnicodeString; out AWords: TTopazUIStringWords);
var
  I: SizeInt;
  Cur: UnicodeString;
begin
  AWords := nil;
  Cur := '';
  for I := 1 to Length(AText) do
    if AText[I] in [' ', ',', #9] then begin
      if Cur <> '' then begin
        SetLength(AWords, Length(AWords) + 1);
        AWords[High(AWords)] := Cur;
        Cur := '';
      end;
    end else
      Cur += AText[I];

  if Cur <> '' then begin
    SetLength(AWords, Length(AWords) + 1);
    AWords[High(AWords)] := Cur;
  end;
end;

function ParseLengths(const AText: UnicodeString; out ALengths: TTopazUILengths): Boolean;
var
  Words: TTopazUIStringWords;
  I: SizeInt;
begin
  Result := True;
  SplitWords(AText, Words);
  SetLength(ALengths, Length(Words));
  for I := 0 to High(Words) do
    if not ParseLength(Words[I], ALengths[I]) then
      Result := False;
end;

function ParseBox(const AText: UnicodeString; out APart: TTopazUIBoxPart): Boolean;
var
  Words: TTopazUIStringWords;
  V: array[0..3] of Double;
  I: SizeInt;
begin
  Result := False;
  SplitWords(AText, Words);
  if not (Length(Words) in [1, 2, 4]) then exit;

  for I := 0 to High(Words) do
    if not ParseNumber(Words[I], V[I]) then exit;

  case Length(Words) of
    1: APart := TTopazUIBoxPart.Create(Round(V[0]));
    2: APart := TTopazUIBoxPart.Create(Round(V[1]), Round(V[0]));
  else
    APart := TTopazUIBoxPart.Create(Round(V[3]), Round(V[0]), Round(V[1]), Round(V[2]));
  end;
  Result := True;
end;

procedure ApplyElementMap(AVM: TTopazXVirtualMachine; AEl: PTopazUIElement;
  AMap: TTopazXTypeMapData);
var
  I, J: SizeInt;
  Obj: TTopazXObject;
  Key, S: UnicodeString;
  D: Double;
  B: Boolean;
  L: TTopazUILength;
  Ls: TTopazUILengths;
  Part: TTopazUIBoxPart;
  Words: TTopazUIStringWords;
  HasTextColor, HasFontSize, NeedUpdate: Boolean;
  TextColor: TTopazUIColor;
  FontSize: Double;

  function Len: Boolean;
  begin
    if IsStringKind(InnerKind(Obj)) or (InnerKind(Obj) = okAuto) then
      Result := ObjStr(AVM, Obj, S) and ParseLength(S, L)
    else begin
      Result := ObjDbl(AVM, Obj, D);
      L := TTopazUILength.Px(D);
    end;
  end;

  function Str: Boolean;
  begin
    Result := ObjStr(AVM, Obj, S);
    S := Trim(TopazLowerCase(S));
  end;

begin
  HasTextColor := False;
  HasFontSize := False;
  NeedUpdate := False;

  for I := Low(AMap.Entries) to High(AMap.Entries) do begin
    if not Assigned(AMap.Entries[I].Key) or not Assigned(AMap.Entries[I].Value) then
      continue;

    Obj := AMap.Entries[I].Value;
    Key := TopazLowerCase(UnicodeString(AMap.Entries[I].Key.Data));

    with AEl^.Properties.Style do
      case Key of
        'text': if ObjStr(AVM, Obj, S) then AEl^.SetText(S);
        'name': if ObjStr(AVM, Obj, S) then AEl^.Name := S;
        'visible': if ObjBool(AVM, Obj, B) then AEl^.Properties.Visible := B;
        'enabled': if ObjBool(AVM, Obj, B) then begin AEl^.Properties.Enabled := B; NeedUpdate := True; end;
        'focusable': if ObjBool(AVM, Obj, B) then AEl^.Properties.Focusable := B;
        'custompaint': if ObjBool(AVM, Obj, B) then AEl^.Properties.CustomPaint := B;
        'checked': if ObjBool(AVM, Obj, B) then begin AEl^.Properties.Checked := B; NeedUpdate := True; end;
        'multiline': if ObjBool(AVM, Obj, B) then AEl^.Properties.Multiline := B;
        'password': if ObjBool(AVM, Obj, B) then AEl^.Properties.Password := B;
        'value': if ObjDbl(AVM, Obj, D) then begin AEl^.Properties.Value := D; NeedUpdate := True; end;
        'min': if ObjDbl(AVM, Obj, D) then begin AEl^.Properties.Min := D; NeedUpdate := True; end;
        'max': if ObjDbl(AVM, Obj, D) then begin AEl^.Properties.Max := D; NeedUpdate := True; end;
        'selectedindex': if ObjDbl(AVM, Obj, D) then begin AEl^.Properties.SelectedIndex := Round(D); NeedUpdate := True; end;
        'placeholder': if ObjStr(AVM, Obj, S) then AEl^.Properties.Placeholder := S;
        'group': if ObjStr(AVM, Obj, S) then AEl^.Properties.Group := S;
        'scrollx': if ObjDbl(AVM, Obj, D) then AEl^.Properties.ScrollX := D;
        'scrolly': if ObjDbl(AVM, Obj, D) then AEl^.Properties.ScrollY := D;
        'image': if ObjStr(AVM, Obj, S) then AEl^.Properties.Image := TopazUILoadImage(S);
        'items':
          if ObjStr(AVM, Obj, S) then begin
            SplitItems(S, AEl^.Properties.Items);
            NeedUpdate := True;
          end;
        'display':
          if Str then
            case S of
              'block': Display := udBlock;
              'flex': Display := udFlex;
              'grid': Display := udGrid;
              'none': Display := udNone;
            end;
        'position':
          if Str then
            case S of
              'static': Position := upStatic;
              'relative': Position := upRelative;
              'absolute': Position := upAbsolute;
            end;
        'width': if Len then Width := L;
        'height': if Len then Height := L;
        'minwidth': if Len then MinWidth := L;
        'minheight': if Len then MinHeight := L;
        'maxwidth': if Len then MaxWidth := L;
        'maxheight': if Len then MaxHeight := L;
        'left': if Len then Left := L;
        'top': if Len then Top := L;
        'right': if Len then Right := L;
        'bottom': if Len then Bottom := L;
        'flexbasis': if Len then FlexBasis := L;
        'borderbox': if ObjBool(AVM, Obj, B) then BorderBox := B;
        'flexdirection':
          if Str then
            case S of
              'row': FlexDirection := fdRow;
              'row-reverse': FlexDirection := fdRowReverse;
              'column': FlexDirection := fdColumn;
              'column-reverse': FlexDirection := fdColumnReverse;
            end;
        'flexwrap':
          if Str then
            case S of
              'nowrap': FlexWrap := fwNoWrap;
              'wrap': FlexWrap := fwWrap;
            end;
        'justifycontent':
          if Str then
            case S of
              'start', 'flex-start': JustifyContent := jcStart;
              'end', 'flex-end': JustifyContent := jcEnd;
              'center': JustifyContent := jcCenter;
              'space-between': JustifyContent := jcSpaceBetween;
              'space-around': JustifyContent := jcSpaceAround;
              'space-evenly': JustifyContent := jcSpaceEvenly;
            end;
        'alignitems', 'alignself':
          if Str then begin
            case S of
              'auto': J := Ord(alAuto);
              'start', 'flex-start': J := Ord(alStart);
              'end', 'flex-end': J := Ord(alEnd);
              'center': J := Ord(alCenter);
              'stretch': J := Ord(alStretch);
            else
              J := -1;
            end;
            if J >= 0 then
              if Key = 'alignitems' then AlignItems := TTopazUIAlign(J)
              else AlignSelf := TTopazUIAlign(J);
          end;
        'flexgrow': if ObjDbl(AVM, Obj, D) then FlexGrow := D;
        'flexshrink': if ObjDbl(AVM, Obj, D) then FlexShrink := D;
        'gap': if ObjDbl(AVM, Obj, D) then begin ColumnGap := D; RowGap := D; end;
        'columngap': if ObjDbl(AVM, Obj, D) then ColumnGap := D;
        'rowgap': if ObjDbl(AVM, Obj, D) then RowGap := D;
        'gridcolumns': if ObjStr(AVM, Obj, S) and ParseLengths(S, Ls) then GridColumns := Ls;
        'gridrows': if ObjStr(AVM, Obj, S) and ParseLengths(S, Ls) then GridRows := Ls;
        'gridcolumn': if ObjDbl(AVM, Obj, D) then GridColumn := Round(D);
        'gridrow': if ObjDbl(AVM, Obj, D) then GridRow := Round(D);
        'columnspan': if ObjDbl(AVM, Obj, D) then GridColumnSpan := Round(D);
        'rowspan': if ObjDbl(AVM, Obj, D) then GridRowSpan := Round(D);
        'overflow':
          if Str then
            case S of
              'visible': Overflow := ovVisible;
              'hidden': Overflow := ovHidden;
              'scroll': Overflow := ovScroll;
            end;
        'zindex': if ObjDbl(AVM, Obj, D) then ZIndex := Round(D);
        'opacity': if ObjDbl(AVM, Obj, D) then Opacity := D;
        'background': if ObjDbl(AVM, Obj, D) then Shape.Fill.SetSolid(TTopazUIColor(Round(D)));
        'bordercolor': if ObjDbl(AVM, Obj, D) then Shape.BorderColor := TTopazUIColor(Round(D));
        'borderwidth': if ObjDbl(AVM, Obj, D) then Shape.BorderWidth := D;
        'radius': if ObjDbl(AVM, Obj, D) then Shape.Radius := D;
        'gradient':
          if ObjStr(AVM, Obj, S) then begin
            SplitWords(S, Words);
            if Length(Words) = 3 then
              Shape.Fill.SetLinear(
                StrToFloatDef(string(Words[0]), 0, DefaultFormatSettings),
                TTopazUIColor(StrToInt64Def(string(Words[1]), 0)),
                TTopazUIColor(StrToInt64Def(string(Words[2]), 0)));
          end;
        'padding':
          if ObjStr(AVM, Obj, S) and ParseBox(S, Part) then AEl^.Base.Box.Padding := Part
          else if ObjDbl(AVM, Obj, D) then AEl^.Base.Box.Padding := TTopazUIBoxPart.Create(Round(D));
        'margin':
          if ObjStr(AVM, Obj, S) and ParseBox(S, Part) then AEl^.Base.Box.Margins := Part
          else if ObjDbl(AVM, Obj, D) then AEl^.Base.Box.Margins := TTopazUIBoxPart.Create(Round(D));
        'color':
          if ObjDbl(AVM, Obj, D) then begin
            HasTextColor := True;
            TextColor := TTopazUIColor(Round(D));
          end;
        'fontsize':
          if ObjDbl(AVM, Obj, D) then begin
            HasFontSize := True;
            FontSize := D;
          end;
      end;
  end;

  for J := 0 to High(AEl^.Properties.Text.Parts) do begin
    if HasTextColor then AEl^.Properties.Text.Parts[J].Color := TextColor;
    if HasFontSize then AEl^.Properties.Text.Parts[J].Font.Size := FontSize;
  end;

  if NeedUpdate then
    AEl^.UpdateNative;
  ElWindowLayout(AEl);
  AEl^.Invalidate;
end;

{ element natives }

function GUIElement_AddChild(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ElOf(AArguments[0])^.AddChild(ElOf(AArguments[1]));
  ElRefresh(ElOf(AArguments[0]));
end;

function GUIElement_RemoveChild(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ElOf(AArguments[0])^.RemoveChild(ElOf(AArguments[1]), False);
  ElRefresh(ElOf(AArguments[0]));
end;

function GUIElement_Focus(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ElOf(AArguments[0])^.Focus;
end;

function GUIElement_Invalidate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ElOf(AArguments[0])^.Invalidate;
end;

function GUIElement_AddItem(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  El: PTopazUIElement;
begin
  Result := True;
  El := ElOf(AArguments[0]);
  SetLength(El^.Properties.Items, Length(El^.Properties.Items) + 1);
  El^.Properties.Items[High(El^.Properties.Items)] := UnicodeString(AArguments[1].Data);
  El^.UpdateNative;
end;

function GUIElement_Set(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ApplyElementMap(TTopazXVirtualMachine(AVM), ElOf(AArguments[0]), TTopazXTypeMapData(AArguments[1].TypData));
end;

function GUIElement_GetText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(AVM.CreateObjectUnicode(ElOf(AArguments[0])^.GetText));
end;

function GUIElement_SetText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ElOf(AArguments[0])^.SetText(UnicodeString(AArguments[1].Data));
  ElRefresh(ElOf(AArguments[0]));
end;

function GUIElement_GetName(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(AVM.CreateObjectUnicode(ElOf(AArguments[0])^.Name));
end;

function GUIElement_SetName(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ElOf(AArguments[0])^.Name := UnicodeString(AArguments[1].Data);
end;

function GUIElement_GetChecked(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(AVM.CreateObjectBoolean(ElOf(AArguments[0])^.Properties.Checked));
end;

function GUIElement_SetChecked(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ElOf(AArguments[0])^.Properties.Checked := Boolean(AArguments[1].Data^);
  ElRefresh(ElOf(AArguments[0]));
end;

function GUIElement_GetValue(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(TTopazXVirtualMachine(AVM).CreateObjectDouble(ElOf(AArguments[0])^.Properties.Value));
end;

function GUIElement_SetValue(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ElOf(AArguments[0])^.Properties.Value := Double(AArguments[1].Data^);
  ElRefresh(ElOf(AArguments[0]));
end;

function GUIElement_GetSelected(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(TTopazXVirtualMachine(AVM).CreateObjectLongInteger(ElOf(AArguments[0])^.Properties.SelectedIndex));
end;

function GUIElement_SetSelected(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ElOf(AArguments[0])^.Properties.SelectedIndex := Int64(AArguments[1].Data^);
  ElRefresh(ElOf(AArguments[0]));
end;

function GUIElement_GetEvents(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := NewEventsProxy(TTopazXVirtualMachine(AVM), @ElOf(AArguments[0])^.Base.Handlers, AArguments[0]);
end;

function GUIElement_GetCanvas(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject.New(TTopazXVirtualMachine(AVM),
    TTopazXType(TTopazXVirtualMachine(AVM).Modules[TopazGUIHashModule].Types[TopazGUIHashCanvas]));
  SetSlot(AResult, 0, @ElOf(AArguments[0])^.Canvas);
end;

{ TTopazXTypeGUIElement }

constructor TTopazXTypeGUIElement.Create(AVM: TTopazXVirtualMachine;
  AControl: TTopazUIControlKind; const AName: UnicodeString);
begin
  inherited Create;

  FVM := AVM;
  FControl := AControl;
  FCustomName := AName;
end;

procedure TTopazXTypeGUIElement.Setup;
var
  GUIM: TTopazXModule;
  StrType, AutoType, MapType: TTopazXType;
begin
  inherited Setup;

  GUIM := VM.Modules[TopazGUIHashModule];
  StrType := VM.BasicTypeByKind(okUnicodeString);
  AutoType := VM.BasicTypeByKind(okAuto);
  MapType := TTopazXType(VM.GetGlobalType(TopazGUIHashPropertyMap));

  Fields.AddField(TTopazXTypeComponentField.Create('DATA', VM.BasicTypeByKind(okPointer), False, nil, nil), False);
  NativeProperty(VM, Self, 'TEXT', StrType, @GUIElement_GetText, @GUIElement_SetText);
  NativeProperty(VM, Self, 'NAME', StrType, @GUIElement_GetName, @GUIElement_SetName);
  NativeProperty(VM, Self, 'CHECKED', VM.BasicTypeByKind(okBoolean), @GUIElement_GetChecked, @GUIElement_SetChecked);
  NativeProperty(VM, Self, 'VALUE', VM.BasicTypeByKind(okDouble), @GUIElement_GetValue, @GUIElement_SetValue);
  NativeProperty(VM, Self, 'SELECTEDINDEX', VM.BasicTypeByKind(okInt64), @GUIElement_GetSelected, @GUIElement_SetSelected);
  NativeProperty(VM, Self, 'EVENTS', TTopazXType(GUIM.Types[TopazGUIHashEvents]), @GUIElement_GetEvents, nil);
  NativeProperty(VM, Self, 'CANVAS', TTopazXType(GUIM.Types[TopazGUIHashCanvas]), @GUIElement_GetCanvas, nil);

  NativeMethod(Self, 'SET', @GUIElement_Set, nil, ['PROPERTIES'], [MapType]);
  NativeMethod(Self, 'ADDCHILD', @GUIElement_AddChild, nil, ['CHILD'], [AutoType]);
  NativeMethod(Self, 'REMOVECHILD', @GUIElement_RemoveChild, nil, ['CHILD'], [AutoType]);
  NativeMethod(Self, 'ADDITEM', @GUIElement_AddItem, nil, ['TEXT'], [StrType]);
  NativeMethod(Self, 'FOCUS', @GUIElement_Focus, nil, [], []);
  NativeMethod(Self, 'INVALIDATE', @GUIElement_Invalidate, nil, [], []);
end;

function TTopazXTypeGUIElement.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

procedure TTopazXTypeGUIElement.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);

  SetSlot(AObject, 0, TTopazUIElementFactory.New(FControl));
end;

{ window extensions }

function GUIWindow_AddElement(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Wnd: PTopazUIWindow;
begin
  Result := True;
  Wnd := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data);
  Wnd^.AddElement(ElOf(AArguments[1]));
  Wnd^.LayoutElements;
  Wnd^.InvalidateElements;
end;

function GUIWindow_RemoveElement(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Wnd: PTopazUIWindow;
begin
  Result := True;
  Wnd := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data);
  Wnd^.RemoveElement(ElOf(AArguments[1]), False);
  Wnd^.LayoutElements;
  Wnd^.InvalidateElements;
end;

function GUIWindow_GetEvents(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := NewEventsProxy(TTopazXVirtualMachine(AVM),
    @PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.Base.Handlers, AArguments[0]);
end;

function MenuFind(const AItems: array of TTopazUIContextMenuItem; const AName: UnicodeString): SizeInt;
var
  I: SizeInt;
begin
  Result := -1;
  for I := 0 to High(AItems) do
    if TopazLowerCase(AItems[I].Name) = TopazLowerCase(AName) then
      exit(I);
end;

procedure MenuInsert(var AItems: TTopazUIContextMenuItems; const APath: UnicodeString;
  const AItem: TTopazUIContextMenuItem);
var
  Parts: TTopazUIStringWords;
  Cur: UnicodeString;
  I, Idx: SizeInt;
  P: PTopazUIContextMenuItem;
begin
  Parts := nil;
  Cur := '';
  for I := 1 to Length(APath) do
    if APath[I] = '/' then begin
      SetLength(Parts, Length(Parts) + 1);
      Parts[High(Parts)] := Cur;
      Cur := '';
    end else
      Cur += APath[I];
  if Cur <> '' then begin
    SetLength(Parts, Length(Parts) + 1);
    Parts[High(Parts)] := Cur;
  end;

  if Length(Parts) = 0 then begin
    SetLength(AItems, Length(AItems) + 1);
    AItems[High(AItems)] := AItem;
    exit;
  end;

  Idx := MenuFind(AItems, Parts[0]);
  if Idx < 0 then begin
    SetLength(AItems, Length(AItems) + 1);
    AItems[High(AItems)] := TTopazUIContextMenuItem.CreateNormal(Parts[0], Parts[0], False, nil);
    Idx := High(AItems);
  end;
  P := @AItems[Idx];

  for I := 1 to High(Parts) do begin
    Idx := MenuFind(P^.Subitems, Parts[I]);
    if Idx < 0 then begin
      SetLength(P^.Subitems, Length(P^.Subitems) + 1);
      P^.Subitems[High(P^.Subitems)] := TTopazUIContextMenuItem.CreateNormal(Parts[I], Parts[I], False, nil);
      Idx := High(P^.Subitems);
    end;
    P := @P^.Subitems[Idx];
  end;

  SetLength(P^.Subitems, Length(P^.Subitems) + 1);
  P^.Subitems[High(P^.Subitems)] := AItem;
end;

function MenuItemByTag(var AItems: TTopazUIContextMenuItems; ATag: PtrInt): PTopazUIContextMenuItem;
var
  I: SizeInt;
begin
  Result := nil;
  for I := 0 to High(AItems) do begin
    if AItems[I].Tag = ATag then
      exit(@AItems[I]);

    Result := MenuItemByTag(AItems[I].Subitems, ATag);
    if Assigned(Result) then
      exit;
  end;
end;

function MenuItemFrom(AVM: TTopazXVirtualMachine; AOwner: TTopazXObject;
  const AText, AShortcut: UnicodeString; AHandler: TTopazXObject): TTopazUIContextMenuItem;
begin
  if AText = '-' then
    Result := TTopazUIContextMenuItem.CreateSeparator('-')
  else begin
    Result := TTopazUIContextMenuItem.CreateNormal(AText, AText, False, nil);
    Result.Shortcut := AShortcut;
    if Assigned(AHandler) then
      Result.Handlers.SetHandler('click', @UIHandlerThunk,
        TTopazXHostCallback.Create(AVM, AHandler, AOwner), @UIHandlerRelease);
  end;
end;

function GUIContextMenu_Add(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Menu: PTopazUIContextMenu;
  Parent: PTopazUIContextMenuItem;
  ParentRef: PTopazGUIMenuItemReference;
  Item: TTopazUIContextMenuItem;
  ItemRef: PTopazGUIMenuItemReference;
  ItemType: TTopazXType;
  VM: TTopazXVirtualMachine;
begin
  Result := True;
  Menu := PTopazUIContextMenu(PTopazXObject(AArguments[0].Data)[0].Data);
  Parent := nil;
  ParentRef := nil;
  if Assigned(AArguments[3]) and Assigned(AArguments[3].Data) and
    Assigned(PTopazXObject(AArguments[3].Data)[0]) then
    ParentRef := PTopazGUIMenuItemReference(
      PTopazXObject(AArguments[3].Data)[0].Data);

  if Assigned(ParentRef) and Assigned(ParentRef^.Menu) then begin
    if ParentRef^.Menu <> Menu then
      raise ETopazRuntimeError.Create(recInvalidOperation, []);
    Parent := MenuItemByTag(Menu^.Items, ParentRef^.Tag);
    if not Assigned(Parent) then
      raise ETopazRuntimeError.Create(recInvalidOperation, []);
  end;

  Inc(Menu^.NextItemTag);
  Item := MenuItemFrom(TTopazXVirtualMachine(AVM), AArguments[0],
    UnicodeString(AArguments[1].Data), UnicodeString(AArguments[4].Data), AArguments[2]);
  Item.Tag := Menu^.NextItemTag;

  if Assigned(Parent) then begin
    Insert(Item, Parent^.Subitems, Length(Parent^.Subitems));
  end else
    Insert(Item, Menu^.Items, Length(Menu^.Items));

  Menu^.Rebuild;

  VM := TTopazXVirtualMachine(AVM);
  ItemType := TTopazXType(VM.Modules[TopazGUIHashModule].Types[Hash('MENUITEM')]);
  AResult := TTopazXObject.New(VM, ItemType);
  ItemRef := PTopazGUIMenuItemReference(PTopazXObject(AResult.Data)[0].Data);
  ItemRef^.Menu := Menu;
  ItemRef^.Tag := Item.Tag;
  Menu^.AddReference;
end;

function GUIContextMenu_AttachTo(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Menu: PTopazUIContextMenu;
  Wnd: PTopazUIWindow;
begin
  Result := True;
  Menu := PTopazUIContextMenu(PTopazXObject(AArguments[0].Data)[0].Data);
  Wnd := PTopazUIWindow(PTopazXObject(AArguments[1].Data)[0].Data);
  Wnd^.SetContextMenu(Menu);
end;

{ TTopazXTypeGUIContextMenu }

constructor TTopazXTypeGUIContextMenu.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;

  FVM := AVM;
  FCustomName := 'CONTEXTMENU';
end;

procedure TTopazXTypeGUIContextMenu.Setup;
var
  GUIM: TTopazXModule;
  StrType, WindowType, MenuItemType: TTopazXType;
begin
  inherited Setup;

  GUIM := VM.Modules[TopazGUIHashModule];
  StrType := VM.BasicTypeByKind(okUnicodeString);
  WindowType := TTopazXType(GUIM.Types[Hash('WINDOW')]);
  MenuItemType := TTopazXType(GUIM.Types[Hash('MENUITEM')]);

  Fields.AddField(TTopazXTypeComponentField.Create('DATA', VM.BasicTypeByKind(okPointer), False, nil, nil));
  NativeMethod(Self, 'ADD', @GUIContextMenu_Add, MenuItemType,
    ['TEXT', 'CLICK', 'PARENT', 'SHORTCUT'],
    [StrType, VM.BasicTypeByKind(okAuto), MenuItemType, StrType], 2);
  NativeMethod(Self, 'ATTACHTO', @GUIContextMenu_AttachTo, nil, ['WINDOW'], [WindowType]);
end;

function TTopazXTypeGUIContextMenu.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

procedure TTopazXTypeGUIContextMenu.InitializeObject(AObject: TTopazXObject);
var
  Menu: PTopazUIContextMenu;
begin
  inherited InitializeObject(AObject);

  New(Menu);
  Menu^.Init;
  SetSlot(AObject, 0, Menu);
end;

procedure TTopazXTypeGUIContextMenu.FinalizeObject(AObject: TTopazXObject);
begin
  inherited FinalizeObject(AObject);
end;

constructor TTopazXTypeGUIMenuItem.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;

  FVM := AVM;
  FCustomName := 'MENUITEM';
end;

procedure TTopazXTypeGUIMenuItem.Setup;
begin
  inherited Setup;

  Fields.AddField(TTopazXTypeComponentField.Create('DATA',
    VM.BasicTypeByKind(okPointer), False, nil, nil));
end;

procedure TTopazXTypeGUIMenuItem.InitializeObject(AObject: TTopazXObject);
var
  ItemRef: PTopazGUIMenuItemReference;
begin
  inherited InitializeObject(AObject);

  New(ItemRef);
  ItemRef^.Menu := nil;
  ItemRef^.Tag := 0;
  SetSlot(AObject, 0, ItemRef);
end;

procedure TTopazXTypeGUIMenuItem.FinalizeObject(AObject: TTopazXObject);
begin
  inherited FinalizeObject(AObject);
end;

function GUIWindow_MenuAdd(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Wnd: PTopazUIWindow;
begin
  Result := True;
  Wnd := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data);
  MenuInsert(Wnd^.MainMenu.Items, UnicodeString(AArguments[1].Data),
    MenuItemFrom(TTopazXVirtualMachine(AVM), AArguments[0], UnicodeString(AArguments[2].Data),
      UnicodeString(AArguments[3].Data), AArguments[4]));
  Wnd^.MainMenu.Rebuild;
end;
