{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

var
  TopazGUIHashModule, TopazGUIHashColor, TopazGUIHashPropertyMap,
    TopazGUIHashStringArray, TopazGUIHashHandle, TopazGUIHashEvents,
    TopazGUIHashCanvas, TopazGUIHashRoot: UInt32;

type

  { TTopazXTypeGUIApplication }

  TTopazXTypeGUIApplication = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;
    destructor Destroy; override;

    procedure Setup; override;

    function DefaultValue: TTopazXObject; override;
  end;

{ TTopazXTypeGUIApplication }

constructor TTopazXTypeGUIApplication.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;

  FVM := AVM;
  FCustomName := '!GUIAPP';
end;

destructor TTopazXTypeGUIApplication.Destroy;
begin
  FDefaultValue := nil;

  inherited Destroy;
end;

var
  GUIIdleVM: TTopazXVirtualMachine = nil;

procedure GUIIdle;
begin
  if Assigned(GUIIdleVM) then
    GUIIdleVM.CollectWhenIdle;
end;

function GUIAPP_Run(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TopazGCFloor := 262144;
  TopazGCRecycleLimit := 0;
  if Assigned(GUIIdleVM) then begin
    TopazApplication^.Run;
    exit;
  end;
  GUIIdleVM := TTopazXVirtualMachine(AVM);
  TopazUIIdle := @GUIIdle;
  try
    TopazApplication^.Run;
  finally
    TopazUIIdle := nil;
    GUIIdleVM := nil;
  end;
end;

function GUIAPP_Terminate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TopazApplication^.Terminate;
end;

function GUIAPP_GetName(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := NewText(AVM, TopazApplication^.Name);
end;

function GUIAPP_SetName(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TopazApplication^.Name := UnicodeString(AArguments[1].Data);
end;

function GUIAPP_GetLanguage(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := NewText(AVM, TopazApplication^.Language);
  Result := True;
end;

function GUIAPP_GetLanguageWarning(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := NewText(AVM, TopazApplication^.LanguageWarning);
  Result := True;
end;

{$ifdef Windows}
var
  TabletModeCache: Boolean = False;
  TabletModeCheckedAt: QWord = 0;
{$endif}

function GUIAPP_GetTabletMode(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
{$ifdef Windows}
const
  TabletSettings = '\Software\Microsoft\Windows\CurrentVersion\ImmersiveShell';
var
  Settings: TRegistry;
  TabletMode: Boolean;
  Now: QWord;
{$endif}
begin
  {$ifdef Windows}
  Now := GetTickCount64;
  if (TabletModeCheckedAt <> 0) and (Now - TabletModeCheckedAt < 1000) then begin
    AResult := TTopazXObject(AVM.CreateObjectBoolean(TabletModeCache));
    exit(True);
  end;
  TabletMode := GetSystemMetrics($2003) = 0;
  Settings := TRegistry.Create(KEY_READ);
  try
    Settings.RootKey := HKEY_CURRENT_USER;
    if Settings.KeyExists(TabletSettings) then begin
      if not Settings.OpenKeyReadOnly(TabletSettings) then
        TabletMode := False;
      if Settings.ValueExists('TabletMode') then
        TabletMode := Settings.ReadInteger('TabletMode') <> 0;
    end;
  finally
    Settings.Free;
  end;
  TabletModeCache := TabletMode;
  TabletModeCheckedAt := Now;
  AResult := TTopazXObject(AVM.CreateObjectBoolean(TabletMode));
  {$else}
  AResult := TTopazXObject(AVM.CreateObjectBoolean(False));
  {$endif}
  Result := True;
end;

function GUIAPP_SetTranslation(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  try
    TopazApplication^.SetTranslation(UnicodeString(AArguments[1].Data),
      UnicodeString(AArguments[2].Data), UnicodeString(AArguments[3].Data));
  except
    on E: EArgumentException do
      raise ETopazRuntimeError.Create(recFunctionCall,
        ['Application.SetTranslation', E.ClassName, E.Message]);
  end;
  Result := True;
end;

function GUIAPP_FontFamilies(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
  Found, Names: TStringList;
  Data: TTopazXTypeArrayData;
  I: SizeInt;
begin
  VM := TTopazXVirtualMachine(AVM);
  Found := TStringList.Create;
  Names := TStringList.Create;
  try
    TopazUIFontFamilies(Found);
    Names.Sorted := True;
    Names.Duplicates := dupIgnore;
    for I := 0 to Found.Count - 1 do
      if (Found[I] <> '') and (Found[I][1] <> '.') then
        Names.Add(Found[I]);
    AResult := TTopazXObject.New(VM, TTopazXType(VM.GetGlobalType(Hash('ARRAY(UNICODESTRING)'))));
    VM.GC.AddRoot(AResult);
    try
      Data := TTopazXTypeArrayData(AResult.TypData);
      for I := 0 to Names.Count - 1 do
        Data.Add(NewText(VM, UTF8Decode(Names[I])));
    finally
      VM.GC.RemoveRoot(AResult);
    end;
  finally
    Found.Free;
    Names.Free;
  end;
  Result := True;
end;

function GUIAPP_Translate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  try
    AResult := TTopazXObject(NewText(AVM, TopazApplication^.Translate(
      UnicodeString(AArguments[1].Data), UnicodeString(AArguments[2].Data))));
  except
    on E: EArgumentException do
      raise ETopazRuntimeError.Create(recFunctionCall,
        ['Application.Translate', E.ClassName, E.Message]);
  end;
  Result := True;
end;

function GUIAPP_SetLanguage(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  try
    TopazApplication^.Language := UnicodeString(AArguments[1].Data);
    if TopazApplication^.LanguageWarning <> '' then
      ConsoleErrorLine('Warning: ' + TopazApplication^.LanguageWarning);
  except
    on E: EArgumentException do
      raise ETopazRuntimeError.Create(recFunctionCall,
        ['Application.Language', E.ClassName, E.Message]);
  end;
  Result := True;
end;

function GUIAPP_GetIcon(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := NewText(AVM, TopazApplication^.Icon);
  Result := True;
end;

function GUIAPP_SetIcon(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  try
    TopazApplication^.Icon := UnicodeString(AArguments[1].Data);
  except
    on E: EReadError do
      raise ETopazRuntimeError.Create(recFunctionCall,
        ['Application.Icon', E.ClassName, E.Message]);
  end;
  Result := True;
end;

function GUIAPP_AddTask(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;

function GUIAPP_SetTranslations(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;

function GUIAPP_ClearTasks(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  TopazApplication^.ClearTasks;
  Result := True;
end;

function GUIAPP_GetIconImage(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;
function GUIAPP_SetIconImage(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;
function GUIAPP_GetEvents(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;

procedure TTopazXTypeGUIApplication.Setup;
var
  FuncProto: TTopazFunctionPrototype;
  Func: TTopazXFunction;
  Ovrl: TTopazXFunctionInbuiltOverload;
begin
  inherited Setup;

  NativeProperty(FVM, Self, 'EVENTS', TTopazXType(
    FVM.Modules[TopazGUIHashModule].Types[TopazGUIHashEvents]),
    @GUIAPP_GetEvents, nil);
  NativeProperty(FVM, Self, 'LANGUAGE', FVM.BasicTypeByKind(okUnicodeString),
    @GUIAPP_GetLanguage, @GUIAPP_SetLanguage);
  NativeProperty(FVM, Self, 'LANGUAGEWARNING', FVM.BasicTypeByKind(okUnicodeString),
    @GUIAPP_GetLanguageWarning, nil);
  NativeProperty(FVM, Self, 'TABLETMODE', FVM.BasicTypeByKind(okBoolean),
    @GUIAPP_GetTabletMode, nil);
  NativeMethod(Self, 'SETTRANSLATION', @GUIAPP_SetTranslation, nil,
    ['LANGUAGE', 'KEY', 'TEXT'],
    [FVM.BasicTypeByKind(okUnicodeString), FVM.BasicTypeByKind(okUnicodeString),
     FVM.BasicTypeByKind(okUnicodeString)]);
  NativeMethod(Self, 'SETTRANSLATIONS', @GUIAPP_SetTranslations, nil,
    ['LANGUAGE', 'TRANSLATIONS'],
    [FVM.BasicTypeByKind(okUnicodeString), TTopazXType(FVM.GetGlobalType(TopazGUIHashPropertyMap))]);
  NativeMethod(Self, 'FONTFAMILIES', @GUIAPP_FontFamilies,
    TTopazXType(FVM.GetGlobalType(Hash('ARRAY(UNICODESTRING)'))), [], []);
  NativeMethod(Self, 'TRANSLATE', @GUIAPP_Translate, FVM.BasicTypeByKind(okUnicodeString),
    ['KEY', 'DEFAULT'],
    [FVM.BasicTypeByKind(okUnicodeString), FVM.BasicTypeByKind(okUnicodeString)], 1);
  NativeProperty(FVM, Self, 'ICON', FVM.BasicTypeByKind(okUnicodeString),
    @GUIAPP_GetIcon, @GUIAPP_SetIcon);
  NativeProperty(FVM, Self, 'ICONIMAGE', TTopazXType(
    FVM.Modules[TopazGUIHashModule].Types[Hash('GRAPHIC')]),
    @GUIAPP_GetIconImage, @GUIAPP_SetIconImage);
  NativeMethod(Self, 'ADDTASK', @GUIAPP_AddTask, nil,
    ['ACTION'], [FVM.BasicTypeByKind(okAuto)]);
  NativeMethod(Self, 'CLEARTASKS', @GUIAPP_ClearTasks, nil, [], []);

  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'NAME', FVM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETNAME', @GUIAPP_GetName,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          FVM.BasicTypeByKind(okUnicodeString)
        )
      ),
      TTopazXFunctionInbuiltOverload.Create(
        'SETNAME', @GUIAPP_SetName,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          nil, 'VALUE',
          TTopazFunctionPrototypeParamProperty.Create(
            FVM.BasicTypeByKind(okUnicodeString), prfConst
          )
        )
      )
    )
  );

  FuncProto := Default(TTopazFunctionPrototype);
  FuncProto.Flags := [fpfMethod, fpfPublic, fpfInbuilt];
  FuncProto.UpdateHash;

  Func := TTopazXFunction.Create('RUN');
  Ovrl := TTopazXFunctionInbuiltOverload.Create(@GUIAPP_Run, 'RUN');
  Ovrl.Prototype := FuncProto;
  Func.Overloads.Add(Ovrl);
  Methods.AddMethod(Func);

  Func := TTopazXFunction.Create('TERMINATE');
  Ovrl := TTopazXFunctionInbuiltOverload.Create(@GUIAPP_Terminate, 'TERMINATE');
  Ovrl.Prototype := FuncProto;
  Func.Overloads.Add(Ovrl);
  Methods.AddMethod(Func);
  FDefaultValue := TTopazXObject.New(VM, Self);
  VM.GC.AddRoot(FDefaultValue);
end;

function TTopazXTypeGUIApplication.DefaultValue: TTopazXObject;
begin
  Result := FDefaultValue;
end;

type

  TTopazUIStringWords = array of UnicodeString;
  PGUICanvas = ^TTopazUIElementCanvas;
  PTopazUIEventHandlers = ^TTopazUIEventHandlers;

  { TTopazGUIFontData }

  TTopazGUIFontData = class(TTopazXObjectTypData)
  public
    Font: TTopazUIElementFont;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TTopazXTypeGUIFont }

  TTopazXTypeGUIFont = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;
    procedure Setup; override;
    function DefaultValue: TTopazXObject; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
  end;

  { TTopazGUIImageData }

  TTopazGUIImageData = class(TTopazXObjectTypData)
  public
    Image: TTopazUIGraphic;

    destructor Destroy; override;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TTopazXTypeGUIGraphic }

  TTopazXTypeGUIGraphic = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;
    procedure Setup; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function DefaultValue: TTopazXObject; override;
  end;

  { TTopazGUIGraphicListData }

  TTopazGUIGraphicListData = class(TTopazXObjectTypData)
  public
    Width, Height: Integer;
    Items: array of TTopazUIGraphic;
    Names: array of UnicodeString;
    Overlays: array of Int64;
    destructor Destroy; override;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TTopazXTypeGUIGraphicList }

  TTopazXTypeGUIGraphicList = class(TTopazXTypeComponent)
  private
    FGetter, FSetter: TTopazXFunctionInbuiltOverload;
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;
    destructor Destroy; override;
    procedure Setup; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function DefaultValue: TTopazXObject; override;
    function GetPropertyIndexer(ABase: TTopazXObject; AGetter: Boolean):
      TTopazXFunctionOverload; override;
  end;

  PTopazGUIMenuItemReference = ^TTopazGUIMenuItemReference;

  { TTopazGUIMenuItemReference }

  TTopazGUIMenuItemReference = record
    Main: PTopazUIMainMenu;
    Menu: PTopazUIContextMenu;
    Tag: PtrInt;
    ReferenceCount: SizeInt;
  end;

  { TTopazGUIContextMenuData }

  TTopazGUIContextMenuData = class(TTopazXObjectTypData)
  public
    Menu: PTopazUIContextMenu;
    destructor Destroy; override;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TTopazGUIMenuItemData }

  TTopazGUIMenuItemData = class(TTopazXObjectTypData)
  public
    Item: PTopazGUIMenuItemReference;
    destructor Destroy; override;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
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

  { TTopazGUIElementData }

  TTopazGUIElementData = class(TTopazXObjectTypData)
  public
    Element: PTopazUIElement;

    destructor Destroy; override;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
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
    procedure FinalizeObject(AObject: TTopazXObject); override;
  end;

  { TTopazGUITrayData }

  TTopazGUITrayData = class(TTopazXObjectTypData)
  public
    Tray: PTopazUITray;
    destructor Destroy; override;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TTopazXTypeGUITray }

  TTopazXTypeGUITray = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;

    procedure Setup; override;

    function DefaultValue: TTopazXObject; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
  end;

  { TTopazGUINativeToastData }

  TTopazGUINativeToastData = class(TTopazXObjectTypData)
  public
    Toast: PTopazUIToast;
    destructor Destroy; override;
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TTopazXTypeGUINativeToast }

  TTopazXTypeGUINativeToast = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;

    procedure Setup; override;

    function DefaultValue: TTopazXObject; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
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

  { TTopazXTypeGUIMenu }

  TTopazXTypeGUIMenu = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;

    procedure Setup; override;
  end;

  { TTopazXTypeGUIMenuItem }

  TTopazXTypeGUIMenuItem = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;
    destructor Destroy; override;

    procedure Setup; override;

    function DefaultValue: TTopazXObject; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
  end;

  TTopazGUIAction = class;

  { TTopazGUITaskBinding }

  TTopazGUITaskBinding = class
    Action: TTopazGUIAction;
    Root: TTopazXHostCallback;
    destructor Destroy; override;
  end;

  { TTopazGUIActionBinding }

  TTopazGUIActionBinding = class
  public
    Action: TTopazGUIAction;
    Element: PTopazUIElement;
  end;

  { TTopazGUIAction }

  TTopazGUIAction = class(TTopazXObjectTypData)
  private
    FVM: TTopazXVirtualMachine;
    FRoot: TTopazXHostCallback;
    FOnExecute, FOnUpdate: TTopazXHostCallback;
    FOnExecuteObject, FOnUpdateObject: TTopazXObject;
    FBusy, FNotifying: Boolean;
    FObservers: array of TTopazXHostCallback;
  public
    Text, Shortcut: UnicodeString;
    Enabled, Visible, Checked: Boolean;
    Lists: array of Pointer;
    Bindings: array of TTopazGUIActionBinding;
  public
    constructor Create(AObject: TTopazXObject); override;
    destructor Destroy; override;

    procedure EnsureRooted;
    procedure SetHandler(AUpdate: Boolean; AFunction: TTopazXObject);
    procedure Observe(AFunction: TTopazXObject);
    procedure Notify;
    procedure Apply;
    procedure Bind(AElement: PTopazUIElement);
    procedure Unbind(AElement: PTopazUIElement);
    procedure Execute;
    procedure RunUpdate;
    procedure UpdateAll;
    function InList(AList: Pointer): Boolean;
    property OnExecuteObject: TTopazXObject read FOnExecuteObject;
    property OnUpdateObject: TTopazXObject read FOnUpdateObject;
  end;

  { TTopazXTypeGUIAction }

  TTopazXTypeGUIAction = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;

    procedure Setup; override;

    function DefaultValue: TTopazXObject; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
  end;

  { TTopazXTypeGUIActionList }

  TTopazXTypeGUIActionList = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;

    procedure Setup; override;

    function DefaultValue: TTopazXObject; override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
  end;

  { TTopazGUIEasing }

  TTopazGUIEasing = class
  private
    FVM: TTopazXVirtualMachine;
    FCallback: TTopazXHostCallback;
  public
    constructor Create(AVM: TTopazXVirtualMachine; AFunction, AHost: TTopazXObject);
    destructor Destroy; override;
    function Evaluate(ATime: Double): Double;
    function Probe: Boolean;
  end;

  { TTopazGUIAnimationKeyframe }

  TTopazGUIAnimationKeyframe = record
    Progress, Value: Double;
    Easing: UnicodeString;
  end;

  { TTopazGUIAnimation }

  TTopazGUIAnimation = class(TTopazXObjectTypData)
  private
    FVM: TTopazXVirtualMachine;
    FRoot, FOnUpdate, FOnEnd: TTopazXHostCallback;
    FOnUpdateObject, FOnEndObject: TTopazXObject;
    FEasingObject: TTopazXObject;
    FEasingImpl: TTopazGUIEasing;
    FOldEasings: array of TTopazGUIEasing;
    FCustomEasing: TTopazUIAnimationCubicBezier;
    FHasCustomEasing: Boolean;
    FAnim: TTopazUIAnimation;
    FValue, FProgress: Double;
    FRunning: Boolean;
    FKeyframes: array of TTopazGUIAnimationKeyframe;

    procedure Tick;
    procedure Finished;
    procedure Release;
    procedure CallHandler(ACallback: TTopazXHostCallback; AWithValue: Boolean);
  public
    Duration, Delay: Double;
    Easing, Direction: UnicodeString;
    Loops: Int64;
  public
    constructor Create(AObject: TTopazXObject); override;
    destructor Destroy; override;

    procedure SetHandler(AEnd: Boolean; AFunction: TTopazXObject);
    procedure SetEasingFunction(AFunction: TTopazXObject);
    procedure AddKeyframe(AProgress, AValue: Double; const AEasing: UnicodeString);
    procedure ClearKeyframes;
    procedure Start;
    procedure Stop;

    property OnUpdateObject: TTopazXObject read FOnUpdateObject;
    property OnEndObject: TTopazXObject read FOnEndObject;
    property EasingObject: TTopazXObject read FEasingObject;
    property Value: Double read FValue;
    property Progress: Double read FProgress;
    property Running: Boolean read FRunning;
  end;

  { TTopazXTypeGUIAnimation }

  TTopazXTypeGUIAnimation = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;

    procedure Setup; override;

    function DefaultValue: TTopazXObject; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
  end;

var
  GUIActions: array of TTopazGUIAction;

procedure SetSlot(AObj: TTopazXObject; AIndex: SizeInt; AValue: Pointer); forward;

{ TTopazGUIImageData }

destructor TTopazGUIImageData.Destroy;
begin
  if Image <> nil then
    Image.ReleaseReference;
  inherited Destroy;
end;

function TTopazGUIImageData.Clone(ANewHost: TTopazXObject): TTopazXObjectTypData;
var
  Data: TTopazGUIImageData;
begin
  Data := TTopazGUIImageData.Create(ANewHost);
  Data.Image := Image;
  if Image <> nil then
    Image.AddReference;
  Result := Data;
end;

function GUIImageOf(AObject: TTopazXObject): TTopazUIGraphic;
begin
  if not (AObject.TypData is TTopazGUIImageData) then
    raise EArgumentException.Create(TopazMessage(tmExpectedAGraphic));

  Result := TTopazGUIImageData(AObject.TypData).Image;
end;

function GUIImageObject(VM: TTopazXVirtualMachine;
  AImage: TTopazUIGraphic): TTopazXObject;
begin
  Result := TTopazXObject.New(VM, TTopazXType(VM.Modules[TopazGUIHashModule].Types[Hash('GRAPHIC')]));
  TTopazGUIImageData(Result.TypData).Image := AImage;

  if AImage <> nil then
    AImage.AddReference;
end;

function GUIImage_Load(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Image: TTopazUIGraphic;
  Data: TTopazGUIImageData;
begin
  try
    Image := TTopazUIGraphic.Create(UnicodeString(AArguments[1].Data));
  except
    on E: Exception do
      raise ETopazRuntimeError.Create(recInvalidOperation, []);
  end;
  Data := TTopazGUIImageData(AArguments[0].TypData);

  if Data.Image <> nil then
    Data.Image.ReleaseReference;

  Data.Image := Image;
  Result := True;
end;

function GUIImage_CreateSize(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  with TTopazGUIImageData(AArguments[0].TypData) do begin
    if Image <> nil then
      Image.ReleaseReference;

    Image := TTopazUIGraphic.Create(Round(PDouble(AArguments[1].Data)^),
      Round(PDouble(AArguments[2].Data)^));
  end;

  AResult := AArguments[0];
  Result := True;
end;

function GUIImage_CreateFile(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  with TTopazGUIImageData(AArguments[0].TypData) do begin
    if Image <> nil then
      Image.ReleaseReference;
    Image := TTopazUIGraphic.Create(UnicodeString(AArguments[1].Data));
  end;

  AResult := AArguments[0];
  Result := True;
end;

function GUIImage_Require(AVM: TTopazVirtualMachineBase;
  AObject: TTopazXObject): TTopazUIGraphic; forward;

function GUIImage_Save(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  GUIImage_Require(AVM, AArguments[0]).SaveToFile(UnicodeString(AArguments[1].Data));
  Result := True;
end;

function GUIImage_LoadText(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  with TTopazGUIImageData(AArguments[0].TypData) do
    if Image = nil then
      Image := TTopazUIGraphic.Create;

  GUIImageOf(AArguments[0]).LoadFromText(UnicodeString(AArguments[1].Data));
  Result := True;
end;

function GUIImage_LoadBase64(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  with TTopazGUIImageData(AArguments[0].TypData) do
    if Image = nil then
      Image := TTopazUIGraphic.Create;

  GUIImageOf(AArguments[0]).LoadFromBase64(UnicodeString(AArguments[1].Data));
  Result := True;
end;

function GUIImage_Require(AVM: TTopazVirtualMachineBase;
  AObject: TTopazXObject): TTopazUIGraphic;
begin
  Result := GUIImageOf(AObject);

  if Result = nil then
    raise EInvalidOperation.Create(TopazMessage(tmGraphicIsNotLoaded));
end;

function GUIImage_LoadBytes(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Data: TTopazXTypeArrayData;
  Bytes: TBytes;
  I: SizeInt;
begin
  if not (AArguments[1].TypData is TTopazXTypeArrayData) then
    raise EArgumentException.Create(TopazMessage(tmExpectedAnArrayOfTinyNatural));

  Data := TTopazXTypeArrayData(AArguments[1].TypData);
  SetLength(Bytes, Data.Size);

  for I := 0 to Data.Size - 1 do
    Bytes[I] := PUInt8(Data[I].Data)^;
  with TTopazGUIImageData(AArguments[0].TypData) do
    if Image = nil then
      Image := TTopazUIGraphic.Create;

  GUIImageOf(AArguments[0]).LoadFromBytes(Bytes);
  Result := True;
end;

function GUIImage_LoadHex(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
  Bytes: TBytes;
  I, Count, Hi, Lo: SizeInt;

  function Nibble(AChar: System.WideChar): SizeInt;
  begin
    case AChar of
      '0'..'9': Result := Ord(AChar) - 48;
      'a'..'f': Result := Ord(AChar) - 87;
      'A'..'F': Result := Ord(AChar) - 55;
    else
      Result := -1;
    end;
  end;

begin
  Text := UnicodeString(AArguments[1].Data);
  SetLength(Bytes, Length(Text) div 2 + 1);
  Count := 0;
  Hi := -1;

  for I := 1 to Length(Text) do begin
    Lo := Nibble(Text[I]);

    if Lo < 0 then
      Continue;

    if Hi < 0 then
      Hi := Lo
    else begin
      Bytes[Count] := Hi * 16 + Lo;
      Inc(Count);
      Hi := -1;
    end;
  end;

  SetLength(Bytes, Count);

  with TTopazGUIImageData(AArguments[0].TypData) do
    if Image = nil then
      Image := TTopazUIGraphic.Create;

  GUIImageOf(AArguments[0]).LoadFromBytes(Bytes);
  Result := True;
end;

function GUIImage_SaveHex(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
const
  Digits: UnicodeString = '0123456789abcdef';
var
  Bytes: TBytes;
  Text: UnicodeString;
  I: SizeInt;
begin
  Bytes := GUIImage_Require(AVM, AArguments[0]).SaveToBytes('png');
  SetLength(Text, Length(Bytes) * 2);

  for I := 0 to High(Bytes) do begin
    Text[I * 2 + 1] := Digits[Bytes[I] shr 4 + 1];
    Text[I * 2 + 2] := Digits[Bytes[I] and 15 + 1];
  end;

  AResult := NewText(TTopazXVirtualMachine(AVM), Text);
  Result := True;
end;

function GUIImage_BytesObject(AVM: TTopazVirtualMachineBase;
  const ABytes: TBytes): TTopazXObject;
var
  VM: TTopazXVirtualMachine absolute AVM;
  Typ: TTopazXTypeArray;
  Data: TTopazXTypeArrayData;
  I: SizeInt;
begin
  Typ := TTopazXTypeArray(VM.GetGlobalType(Hash('BYTES')));
  Result := TTopazXObject.New(VM, Typ);
  Data := TTopazXTypeArrayData(Result.TypData);

  for I := 0 to High(ABytes) do
    Data.Add(TTopazXObject(VM.CreateObjectTinyNatural(ABytes[I])));
end;

function GUIImage_SaveBytes(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var Extension: UnicodeString;
begin
  Extension := UnicodeString(AArguments[1].Data);
  if Extension = '' then
    Extension := 'png';

  AResult := GUIImage_BytesObject(AVM,
    GUIImage_Require(AVM, AArguments[0]).SaveToBytes(Extension));
  Result := True;
end;

function GUIImage_SaveBase64(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Bytes: TBytes;
  Raw: RawByteString;
begin
  Bytes := GUIImage_Require(AVM, AArguments[0]).SaveToBytes('png');
  SetLength(Raw, Length(Bytes));

  if Length(Bytes) > 0 then
    Move(Bytes[0], Raw[1], Length(Bytes));

  AResult := TTopazXObject(NewText(AVM, 
    UnicodeString(EncodeStringBase64(Raw))));
  Result := True;
end;

function GUIImage_GetCanvas(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  AResult := TTopazXObject.New(TTopazXVirtualMachine(AVM),
    TTopazXType(TTopazXVirtualMachine(AVM).Modules[TopazGUIHashModule].Types[TopazGUIHashCanvas]));
  SetSlot(AResult, 0, GUIImage_Require(AVM, AArguments[0]).GetCanvas);
  Result := True;
end;

function GUIImage_GetWidth(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Image: TTopazUIGraphic;
begin
  Image := GUIImageOf(AArguments[0]);

  if Image = nil then
    raise EInvalidOperation.Create(TopazMessage(tmGraphicIsNotLoaded));

  AResult := TTopazXObject(NewDouble(AVM, TopazUIImageSize(Image.Handle).X));
  Result := True;
end;

function GUIImage_GetHeight(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Image: TTopazUIGraphic;
begin
  Image := GUIImageOf(AArguments[0]);

  if Image = nil then
    raise EInvalidOperation.Create(TopazMessage(tmGraphicIsNotLoaded));

  AResult := TTopazXObject(NewDouble(AVM, TopazUIImageSize(Image.Handle).Y));
  Result := True;
end;

{ TTopazXTypeGUIGraphic }

constructor TTopazXTypeGUIGraphic.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;

  FVM := AVM;
  FCustomName := 'GRAPHIC';
end;

procedure TTopazXTypeGUIGraphic.Setup;
var
  StringType, DoubleType, ByteArrayType, CanvasType: TTopazXType;
begin
  inherited Setup;

  StringType := VM.BasicTypeByKind(okUnicodeString);
  DoubleType := VM.BasicTypeByKind(okDouble);
  ByteArrayType := TTopazXType(VM.GetGlobalType(Hash('BYTES')));
  CanvasType := VM.Modules[TopazGUIHashModule].Types[TopazGUIHashCanvas];

  NativeMethod(Self, 'NEW', @GUIImage_CreateSize, Self, ['WIDTH', 'HEIGHT'],
    [DoubleType, DoubleType], 0, True);
  NativeMethod(Self, 'NEW', @GUIImage_CreateFile, Self, ['PATH'], [StringType], 0, True);
  NativeMethod(Self, 'LOAD', @GUIImage_Load, nil, ['PATH'], [StringType]);
  NativeMethod(Self, 'LOADFROMFILE', @GUIImage_Load, nil, ['PATH'], [StringType]);
  NativeMethod(Self, 'SAVETOFILE', @GUIImage_Save, nil, ['PATH'], [StringType]);
  NativeMethod(Self, 'LOADFROMTEXT', @GUIImage_LoadText, nil, ['TEXT'], [StringType]);
  NativeMethod(Self, 'LOADFROMBASE64', @GUIImage_LoadBase64, nil, ['TEXT'], [StringType]);
  NativeMethod(Self, 'LOADFROMHEX', @GUIImage_LoadHex, nil, ['TEXT'], [StringType]);
  NativeMethod(Self, 'SAVETOHEX', @GUIImage_SaveHex, StringType, [], []);
  NativeMethod(Self, 'LOADFROMBYTES',@GUIImage_LoadBytes, nil, ['BYTES'], [ByteArrayType]);
  NativeMethod(Self, 'SAVETOBYTES', @GUIImage_SaveBytes, ByteArrayType,
    ['EXTENSION'], [StringType], 1);
  NativeMethod(Self, 'SAVETOBASE64', @GUIImage_SaveBase64, StringType, [], []);
  NativeMethod(Self, 'SAVETOTEXT', @GUIImage_SaveBase64, StringType, [], []);
  NativeProperty(VM, Self, 'CANVAS', CanvasType, @GUIImage_GetCanvas, nil);
  NativeProperty(VM, Self, 'WIDTH', DoubleType, @GUIImage_GetWidth, nil);
  NativeProperty(VM, Self, 'HEIGHT', DoubleType, @GUIImage_GetHeight, nil);
end;

procedure TTopazXTypeGUIGraphic.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);

  AObject.TypData := TTopazGUIImageData.Create(AObject);
end;

procedure TTopazXTypeGUIGraphic.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;

  inherited FinalizeObject(AObject);
end;

function TTopazXTypeGUIGraphic.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

{ TTopazGUIGraphicListData }

destructor TTopazGUIGraphicListData.Destroy;
var I: SizeInt;
begin
  for I := 0 to High(Items) do
    if Items[I] <> nil then
      Items[I].ReleaseReference;

  inherited Destroy;
end;

function TTopazGUIGraphicListData.Clone(
  ANewHost: TTopazXObject): TTopazXObjectTypData;
var
  Data: TTopazGUIGraphicListData;
  I: SizeInt;
begin
  Data := TTopazGUIGraphicListData.Create(ANewHost);
  Data.Width := Width;
  Data.Height := Height;
  Data.Items := Copy(Items);
  Data.Names := Copy(Names);
  Data.Overlays := Copy(Overlays);

  for I := 0 to High(Data.Items) do
    if Data.Items[I] <> nil then
      Data.Items[I].AddReference;

  Result := Data;
end;

function GUIGraphicListData(AObject: TTopazXObject): TTopazGUIGraphicListData;
begin
  if not (AObject.TypData is TTopazGUIGraphicListData) then
    raise EArgumentException.Create(TopazMessage(tmExpectedAGraphicList));

  Result := TTopazGUIGraphicListData(AObject.TypData);
end;

function GUIGraphicList_Get(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Data: TTopazGUIGraphicListData;
  Index: Int64;
begin
  Data := GUIGraphicListData(AArguments[0]);
  Index := PInt64(AArguments[1].Data)^;

  if (Index < 0) or (Index > High(Data.Items)) then
    raise ERangeError.Create(
        TopazMessage(tmGraphicListIndexIsOutside0, [Index, High(Data.Items)]));

  AResult := GUIImageObject(TTopazXVirtualMachine(AVM), Data.Items[Index]);
  Result := True;
end;

function GUIGraphicList_Set(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Data: TTopazGUIGraphicListData;
  Index: Int64;
  Graphic: TTopazUIGraphic;
begin
  Data := GUIGraphicListData(AArguments[0]);
  Index := PInt64(AArguments[1].Data)^;

  if (Index < 0) or (Index > High(Data.Items)) then
    raise ERangeError.Create(
        TopazMessage(tmGraphicListIndexIsOutside0, [Index, High(Data.Items)]));

  Graphic := GUIImageOf(AArguments[2]);
  if Graphic <> nil then
    Graphic.AddReference;
  if Data.Items[Index] <> nil then
    Data.Items[Index].ReleaseReference;

  Data.Items[Index] := Graphic;
  Result := True;
end;

function GUIGraphicList_Count(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  AResult := TTopazXObject(NewInteger(AVM, 
    Length(GUIGraphicListData(AArguments[0]).Items)));
  Result := True;
end;

function GUIGraphicList_GetWidth(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  AResult := TTopazXObject(NewInteger(AVM, 
    GUIGraphicListData(AArguments[0]).Width));
  Result := True;
end;

function GUIGraphicList_GetHeight(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  AResult := TTopazXObject(NewInteger(AVM, 
    GUIGraphicListData(AArguments[0]).Height));
  Result := True;
end;

function GUIGraphicList_SetWidth(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var Value: Int64;
begin
  Value := PInt64(AArguments[1].Data)^;
  if Value < 0 then
    raise EArgumentOutOfRangeException.Create(
        TopazMessage(tmGraphicListWidthCannotBeNegative));
  GUIGraphicListData(AArguments[0]).Width := Value;
  Result := True;
end;

function GUIGraphicList_SetHeight(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var Value: Int64;
begin
  Value := PInt64(AArguments[1].Data)^;
  if Value < 0 then
    raise EArgumentOutOfRangeException.Create(
        TopazMessage(tmGraphicListHeightCannotBeNegative));

  GUIGraphicListData(AArguments[0]).Height := Value;
  Result := True;
end;

function GUIGraphicList_Add(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Data: TTopazGUIGraphicListData;
  Graphic: TTopazUIGraphic;
begin
  Data := GUIGraphicListData(AArguments[0]);
  Graphic := GUIImageOf(AArguments[1]);
  if Graphic <> nil then
    Graphic.AddReference;

  SetLength(Data.Items, Length(Data.Items) + 1);
  Data.Items[High(Data.Items)] := Graphic;
  SetLength(Data.Names, Length(Data.Items));
  SetLength(Data.Overlays, Length(Data.Items));
  Data.Overlays[High(Data.Overlays)] := -1;
  AResult := TTopazXObject(NewInteger(AVM, High(Data.Items)));
  Result := True;
end;

function GUIGraphicList_Insert(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Data: TTopazGUIGraphicListData;
  Index: Int64;
  Graphic: TTopazUIGraphic;
  I: SizeInt;
begin
  Data := GUIGraphicListData(AArguments[0]);
  Index := PInt64(AArguments[1].Data)^;
  if (Index < 0) or (Index > Length(Data.Items)) then
    raise ERangeError.Create(
        TopazMessage(tmGraphicListInsertionIndexIsOutside0, [Index, Length(Data.Items)]));

  Graphic := GUIImageOf(AArguments[2]);
  if Graphic <> nil then
    Graphic.AddReference;

  Insert(Graphic, Data.Items, Index);
  Insert(UnicodeString(''), Data.Names, Index);
  Insert(Int64(-1), Data.Overlays, Index);

  for I := 0 to High(Data.Overlays) do
    if Data.Overlays[I] >= Index then
      Inc(Data.Overlays[I]);

  AResult := TTopazXObject(NewInteger(AVM, Index));
  Result := True;
end;

function GUIGraphicList_Move(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Data: TTopazGUIGraphicListData;
  FromIndex, ToIndex: Int64;
  Graphic: TTopazUIGraphic;
  Name: UnicodeString;
  Overlay: Int64;
begin
  Data := GUIGraphicListData(AArguments[0]);
  FromIndex := PInt64(AArguments[1].Data)^;
  ToIndex := PInt64(AArguments[2].Data)^;

  if (FromIndex < 0) or (FromIndex > High(Data.Items)) or
    (ToIndex < 0) or (ToIndex > High(Data.Items)) then
    raise ERangeError.Create(TopazMessage(tmGraphicListMoveIndexIsOutsideItsValid));

  if FromIndex <> ToIndex then begin
    Graphic := Data.Items[FromIndex];
    Name := Data.Names[FromIndex];
    Overlay := Data.Overlays[FromIndex];
    Delete(Data.Items, FromIndex, 1);
    Insert(Graphic, Data.Items, ToIndex);
    Delete(Data.Names, FromIndex, 1);
    Insert(Name, Data.Names, ToIndex);
    Delete(Data.Overlays, FromIndex, 1);
    Insert(Overlay, Data.Overlays, ToIndex);
  end;

  Result := True;
end;

function GUIGraphicList_Exchange(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Data: TTopazGUIGraphicListData;
  I, J: Int64;
  Graphic: TTopazUIGraphic;
  NamesSwap: UnicodeString;
  Overlay: Int64;
begin
  Data := GUIGraphicListData(AArguments[0]);
  I := PInt64(AArguments[1].Data)^;
  J := PInt64(AArguments[2].Data)^;

  if (I < 0) or (I > High(Data.Items)) or (J < 0) or (J > High(Data.Items)) then
    raise ERangeError.Create(TopazMessage(tmGraphicListExchangeIndexIsOutsideItsValid));

  Graphic := Data.Items[I];
  Data.Items[I] := Data.Items[J];
  Data.Items[J] := Graphic;
  NamesSwap := Data.Names[I];
  Data.Names[I] := Data.Names[J];
  Data.Names[J] := NamesSwap;
  Overlay := Data.Overlays[I];
  Data.Overlays[I] := Data.Overlays[J];
  Data.Overlays[J] := Overlay;
  Result := True;
end;

function GUIGraphicList_Replace(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  Result := GUIGraphicList_Set(AVM, AArguments, AResult);
end;

function GUIGraphicList_AddMultiple(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Data: TTopazGUIGraphicListData;
  Source: TTopazGUIGraphicListData;
  First, I: SizeInt;
begin
  Data := GUIGraphicListData(AArguments[0]);
  Source := GUIGraphicListData(AArguments[1]);

  if Data = Source then
    raise EArgumentException.Create(TopazMessage(tmAGraphicListCannotAddItself));

  First := Length(Data.Items);
  SetLength(Data.Items, First + Length(Source.Items));
  SetLength(Data.Names, Length(Data.Items));
  SetLength(Data.Overlays, Length(Data.Items));

  for I := 0 to High(Source.Items) do begin
    Data.Items[First + I] := Source.Items[I];
    Data.Names[First + I] := Source.Names[I];

    if Source.Overlays[I] < 0 then
      Data.Overlays[First + I] := -1
    else
      Data.Overlays[First + I] := First + Source.Overlays[I];
    if Data.Items[First + I] <> nil then
      Data.Items[First + I].AddReference;
  end;

  AResult := TTopazXObject(NewInteger(AVM, First));
  Result := True;
end;

function GUIGraphicList_AddNamed(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var Data: TTopazGUIGraphicListData;
begin
  Result := GUIGraphicList_Add(AVM, AArguments, AResult);
  Data := GUIGraphicListData(AArguments[0]);
  Data.Names[High(Data.Names)] := UnicodeString(AArguments[2].Data);
end;

function GUIGraphicList_IndexOf(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Data: TTopazGUIGraphicListData;
  I: SizeInt;
  Name: UnicodeString;
begin
  Data := GUIGraphicListData(AArguments[0]);
  Name := UnicodeString(AArguments[1].Data);

  for I := 0 to High(Data.Names) do
    if Data.Names[I] = Name then begin
      AResult := TTopazXObject(NewInteger(AVM, I));
      exit(True);
    end;

  AResult := TTopazXObject(NewInteger(AVM, -1));
  Result := True;
end;

function GUIGraphicList_SetOverlay(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var Data: TTopazGUIGraphicListData; I, J: Int64;
begin
  Data := GUIGraphicListData(AArguments[0]);
  I := PInt64(AArguments[1].Data)^;
  J := PInt64(AArguments[2].Data)^;

  if (I < 0) or (I > High(Data.Items)) or (J < -1) or (J > High(Data.Items)) then
    raise ERangeError.Create(TopazMessage(tmGraphicListOverlayIndexIsOutsideItsValid));

  Data.Overlays[I] := J;
  Result := True;
end;

function AD(const AArgs: TTopazXObjectArray; AIndex: SizeInt): Double; forward;

function GUIGraphicList_New(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  if (PInt64(AArguments[1].Data)^ < 0) or
    (PInt64(AArguments[2].Data)^ < 0) then
    raise EArgumentOutOfRangeException.Create(
        TopazMessage(tmGraphicListDimensionsCannotBeNegative));

  GUIGraphicListData(AArguments[0]).Width := PInt64(AArguments[1].Data)^;
  GUIGraphicListData(AArguments[0]).Height := PInt64(AArguments[2].Data)^;
  AResult := AArguments[0];
  Result := True;
end;

function GUIGraphicList_Draw(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Data: TTopazGUIGraphicListData;
  Index: Int64;
  Canvas: PGUICanvas;
  W, H: Double;
begin
  Data := GUIGraphicListData(AArguments[0]);
  Index := PInt64(AArguments[2].Data)^;

  if (Index < 0) or (Index > High(Data.Items)) or (Data.Items[Index] = nil) then
    raise ERangeError.Create(TopazMessage(tmGraphicListDrawIndexIsOutsideItsValid));

  Canvas := PGUICanvas(PTopazXObject(AArguments[1].Data)[0].Data);

  if Canvas = nil then
    raise EArgumentException.Create(TopazMessage(tmExpectedAnActiveCanvas));

  W := AD(AArguments, 5);
  H := AD(AArguments, 6);

  if W <= 0 then
    W := Data.Width;
  if H <= 0 then
    H := Data.Height;
  if W <= 0 then
    W := TopazUIImageSize(Data.Items[Index].Handle).X;
  if H <= 0 then
    H := TopazUIImageSize(Data.Items[Index].Handle).Y;

  Canvas^.DrawImage(Data.Items[Index].Handle,
    TTopazUIRect.Bounds(AD(AArguments, 3), AD(AArguments, 4), W, H),
    AD(AArguments, 7));

  if Data.Overlays[Index] >= 0 then
    Canvas^.DrawImage(Data.Items[Data.Overlays[Index]].Handle,
      TTopazUIRect.Bounds(AD(AArguments, 3), AD(AArguments, 4), W, H),
      AD(AArguments, 7));

  Result := True;
end;

function GUIGraphicList_ToGraphic(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Data: TTopazGUIGraphicListData;
  Index: Int64;
  W, H: Integer;
  Size: TPointF;
  Output: TTopazUIGraphic;
begin
  Data := GUIGraphicListData(AArguments[0]);
  Index := PInt64(AArguments[1].Data)^;

  if (Index < 0) or (Index > High(Data.Items)) or (Data.Items[Index] = nil) then
    raise ERangeError.Create(TopazMessage(tmGraphicListImageIndexIsOutsideItsValid));

  Size := TopazUIImageSize(Data.Items[Index].Handle);
  W := Data.Width;
  H := Data.Height;

  if W <= 0 then
    W := Round(Size.X);
  if H <= 0 then
    H := Round(Size.Y);

  Output := TTopazUIGraphic.Create(W, H);
  try
    Output.GetCanvas^.DrawImage(Data.Items[Index].Handle,
      TTopazUIRect.Bounds(0, 0, W, H), 1);
    if Data.Overlays[Index] >= 0 then
      Output.GetCanvas^.DrawImage(
        Data.Items[Data.Overlays[Index]].Handle,
        TTopazUIRect.Bounds(0, 0, W, H), 1);
  except
    Output.Free;
    raise;
  end;
  AResult := GUIImageObject(TTopazXVirtualMachine(AVM), Output);
  Output.ReleaseReference;
  Result := True;
end;

function GUIGraphicList_AddMasked(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Data: TTopazGUIGraphicListData;
  Image, Mask, Output: TTopazUIGraphic;
  Size: TPointF;
  W, H: Integer;
  Args: TTopazXObjectArray;
begin
  Data := GUIGraphicListData(AArguments[0]);
  Image := GUIImageOf(AArguments[1]);
  Mask := GUIImageOf(AArguments[2]);
  Size := TopazUIImageSize(Image.Handle);
  W := Data.Width;
  H := Data.Height;

  if W <= 0 then
    W := Round(Size.X);
  if H <= 0 then
    H := Round(Size.Y);

  Output := TTopazUIGraphic.Create(W, H);
  try
    Output.GetCanvas^.Save;
    Output.GetCanvas^.ClipMask(Mask.Handle, TTopazUIRect.Bounds(0, 0, W, H));
    Output.GetCanvas^.DrawImage(Image.Handle, TTopazUIRect.Bounds(0, 0, W, H), 1);
    Output.GetCanvas^.Restore;
  except
    Output.Free;
    raise;
  end;

  SetLength(Args, 2);
  Args[0] := AArguments[0];
  Args[1] := GUIImageObject(TTopazXVirtualMachine(AVM), Output);
  try
    Result := GUIGraphicList_Add(AVM, Args, AResult);
  finally
    Output.ReleaseReference;
  end;
end;

function GUIGraphicList_Remove(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Data: TTopazGUIGraphicListData;
  Index: Int64;
  I: SizeInt;
begin
  Data := GUIGraphicListData(AArguments[0]);
  Index := PInt64(AArguments[1].Data)^;

  if (Index < 0) or (Index > High(Data.Items)) then
    raise ERangeError.Create(
        TopazMessage(tmGraphicListIndexIsOutside0, [Index, High(Data.Items)]));
  if Data.Items[Index] <> nil then
    Data.Items[Index].ReleaseReference;

  Delete(Data.Items, Index, 1);
  Delete(Data.Names, Index, 1);
  Delete(Data.Overlays, Index, 1);

  for I := 0 to High(Data.Overlays) do
    if Data.Overlays[I] = Index then
      Data.Overlays[I] := -1
    else if Data.Overlays[I] > Index then
      Dec(Data.Overlays[I]);

  Result := True;
end;

function GUIGraphicList_Clear(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Data: TTopazGUIGraphicListData;
  I: SizeInt;
begin
  Data := GUIGraphicListData(AArguments[0]);

  for I := 0 to High(Data.Items) do
    if Data.Items[I] <> nil then
      Data.Items[I].ReleaseReference;

  Data.Items := nil;
  Data.Names := nil;
  Data.Overlays := nil;
  Result := True;
end;

{ TTopazXTypeGUIGraphicList }

constructor TTopazXTypeGUIGraphicList.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;

  FVM := AVM;
  FCustomName := 'GRAPHICLIST';
end;

destructor TTopazXTypeGUIGraphicList.Destroy;
begin
  FGetter.Free;
  FSetter.Free;

  inherited Destroy;
end;

procedure TTopazXTypeGUIGraphicList.Setup;
var
  Proto: TTopazFunctionPrototype;
  GraphicType, IndexType, DoubleType, CanvasType, ListType: TTopazXType;
begin
  inherited Setup;

  GraphicType := VM.Modules[TopazGUIHashModule].Types[Hash('GRAPHIC')];
  IndexType := VM.BasicTypeByKind(okInt64);
  DoubleType := VM.BasicTypeByKind(okDouble);
  CanvasType := VM.Modules[TopazGUIHashModule].Types[TopazGUIHashCanvas];
  ListType := Self;
  NativeProperty(VM, Self, 'COUNT', IndexType, @GUIGraphicList_Count, nil);
  NativeProperty(VM, Self, 'WIDTH', IndexType, @GUIGraphicList_GetWidth,
    @GUIGraphicList_SetWidth);
  NativeProperty(VM, Self, 'HEIGHT', IndexType, @GUIGraphicList_GetHeight,
    @GUIGraphicList_SetHeight);
  NativeMethod(Self, 'NEW', @GUIGraphicList_New, Self,
    ['WIDTH', 'HEIGHT'], [IndexType, IndexType], 2, True);
  NativeMethod(Self, 'ADD', @GUIGraphicList_Add, IndexType, ['GRAPHIC'], [GraphicType]);
  NativeMethod(Self, 'ADDNAMED', @GUIGraphicList_AddNamed, IndexType,
    ['GRAPHIC', 'NAME'], [GraphicType, VM.BasicTypeByKind(okUnicodeString)]);
  NativeMethod(Self, 'INDEXOF', @GUIGraphicList_IndexOf, IndexType,
    ['NAME'], [VM.BasicTypeByKind(okUnicodeString)]);
  NativeMethod(Self, 'SETOVERLAY', @GUIGraphicList_SetOverlay, nil,
    ['INDEX', 'OVERLAY'], [IndexType, IndexType]);
  NativeMethod(Self, 'ADDMULTIPLE', @GUIGraphicList_AddMultiple, IndexType,
    ['GRAPHICS'], [ListType]);
  NativeMethod(Self, 'ADDMASKED', @GUIGraphicList_AddMasked, IndexType,
    ['GRAPHIC', 'MASK'], [GraphicType, GraphicType]);
  NativeMethod(Self, 'ADDICON', @GUIGraphicList_Add, IndexType,
    ['GRAPHIC'], [GraphicType]);
  NativeMethod(Self, 'INSERT', @GUIGraphicList_Insert, IndexType,
    ['INDEX', 'GRAPHIC'], [IndexType, GraphicType]);
  NativeMethod(Self, 'MOVE', @GUIGraphicList_Move, nil,
    ['FROM', 'TO'], [IndexType, IndexType]);
  NativeMethod(Self, 'EXCHANGE', @GUIGraphicList_Exchange, nil,
    ['FIRST', 'SECOND'], [IndexType, IndexType]);
  NativeMethod(Self, 'GET', @GUIGraphicList_Get, GraphicType, ['INDEX'], [IndexType]);
  NativeMethod(Self, 'SET', @GUIGraphicList_Set, nil, ['INDEX', 'GRAPHIC'],
    [IndexType, GraphicType]);
  NativeMethod(Self, 'REPLACE', @GUIGraphicList_Replace, nil, ['INDEX', 'GRAPHIC'],
    [IndexType, GraphicType]);
  NativeMethod(Self, 'REPLACEICON', @GUIGraphicList_Replace, nil,
    ['INDEX', 'GRAPHIC'], [IndexType, GraphicType]);
  NativeMethod(Self, 'DRAW', @GUIGraphicList_Draw, nil,
    ['CANVAS', 'INDEX', 'X', 'Y', 'WIDTH', 'HEIGHT', 'OPACITY'],
    [CanvasType, IndexType, DoubleType, DoubleType, DoubleType, DoubleType, DoubleType],
    3);
  NativeMethod(Self, 'TOGRAPHIC', @GUIGraphicList_ToGraphic, GraphicType,
    ['INDEX'], [IndexType]);
  NativeMethod(Self, 'GETGRAPHIC', @GUIGraphicList_ToGraphic, GraphicType,
    ['INDEX'], [IndexType]);
  NativeMethod(Self, 'GETBITMAP', @GUIGraphicList_ToGraphic, GraphicType,
    ['INDEX'], [IndexType]);
  NativeMethod(Self, 'GETICON', @GUIGraphicList_ToGraphic, GraphicType,
    ['INDEX'], [IndexType]);
  NativeMethod(Self, 'REMOVE', @GUIGraphicList_Remove, nil, ['INDEX'], [IndexType]);
  NativeMethod(Self, 'DELETE', @GUIGraphicList_Remove, nil, ['INDEX'], [IndexType]);
  NativeMethod(Self, 'CLEAR', @GUIGraphicList_Clear, nil, [], []);

  Proto := Default(TTopazFunctionPrototype);
  Proto.Flags := [fpfInbuilt, fpfMethod];
  Proto.ReturnXType := GraphicType;
  Proto.AddParam('INDEX', TTopazFunctionPrototypeParamProperty.Create(IndexType, prfConst));
  Proto.UpdateHash;
  FGetter := TTopazXFunctionInbuiltOverload.Create(@GUIGraphicList_Get, 'GRAPHICLIST[INDEX]');
  FGetter.Prototype := Proto;

  Proto.AddParam('GRAPHIC', TTopazFunctionPrototypeParamProperty.Create(GraphicType, prfConst));
  Proto.ReturnXType := nil;
  Proto.UpdateHash;
  FSetter := TTopazXFunctionInbuiltOverload.Create(@GUIGraphicList_Set, 'GRAPHICLIST[INDEX]');
  FSetter.Prototype := Proto;
end;

procedure TTopazXTypeGUIGraphicList.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);
  AObject.TypData := TTopazGUIGraphicListData.Create(AObject);
  TTopazGUIGraphicListData(AObject.TypData).Width := 0;
  TTopazGUIGraphicListData(AObject.TypData).Height := 0;
end;

procedure TTopazXTypeGUIGraphicList.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;
  inherited FinalizeObject(AObject);
end;

function TTopazXTypeGUIGraphicList.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

function TTopazXTypeGUIGraphicList.GetPropertyIndexer(ABase: TTopazXObject;
  AGetter: Boolean): TTopazXFunctionOverload;
begin
  if AGetter then
    Result := FGetter
  else
    Result := FSetter;
end;

function GUIAPP_GetIconImage(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := GUIImageObject(TTopazXVirtualMachine(AVM), TopazApplication^.IconImage);
  Result := True;
end;

function GUIAPP_SetIconImage(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  TopazApplication^.SetIconImage(GUIImageOf(AArguments[1]));
  Result := True;
end;

{ TTopazGUIContextMenuData }

destructor TTopazGUIContextMenuData.Destroy;
begin
  if Assigned(Menu) then
    Menu^.ReleaseReference;
  inherited Destroy;
end;

function TTopazGUIContextMenuData.Clone(ANewHost: TTopazXObject): TTopazXObjectTypData;
var
  Data: TTopazGUIContextMenuData;
begin
  Data := TTopazGUIContextMenuData.Create(ANewHost);
  Data.Menu := Menu;
  if Assigned(Menu) then
    Menu^.AddReference;
  Result := Data;
end;

{ TTopazGUINativeToastData }

destructor TTopazGUINativeToastData.Destroy;
begin
  if Assigned(Toast) then begin
    Toast^.Done;
    Dispose(Toast);
    Toast := nil;
  end;
  inherited Destroy;
end;

function TTopazGUINativeToastData.Clone(ANewHost: TTopazXObject): TTopazXObjectTypData;
begin
  raise EInvalidOperation.Create(TopazMessage(tmANativeToastCannotBeCopied));
end;

{ TTopazGUITrayData }

destructor TTopazGUITrayData.Destroy;
begin
  if Assigned(Tray) then begin
    Tray^.Done;
    Dispose(Tray);
    Tray := nil;
  end;
  inherited Destroy;
end;

function TTopazGUITrayData.Clone(ANewHost: TTopazXObject): TTopazXObjectTypData;
begin
  raise EInvalidOperation.Create(TopazMessage(tmATrayIconCannotBeCopied));
end;

{ TTopazGUIMenuItemData }

destructor TTopazGUIMenuItemData.Destroy;
begin
  if Assigned(Item) then begin
    Dec(Item^.ReferenceCount);
    if Item^.ReferenceCount = 0 then begin
      if Assigned(Item^.Menu) then
        Item^.Menu^.ReleaseReference;
      Dispose(Item);
    end;
  end;
  inherited Destroy;
end;

function TTopazGUIMenuItemData.Clone(ANewHost: TTopazXObject): TTopazXObjectTypData;
var
  Data: TTopazGUIMenuItemData;
begin
  Data := TTopazGUIMenuItemData.Create(ANewHost);
  Data.Item := Item;
  if Assigned(Item) then
    Inc(Item^.ReferenceCount);
  Result := Data;
end;

procedure SetSlot(AObj: TTopazXObject; AIndex: SizeInt; AValue: Pointer);
var
  Slot: TTopazXObject;
begin
  Slot := PTopazXObject(AObj.Data)[AIndex];
  if not Assigned(Slot) then begin
    Slot := TTopazXObject.New(TTopazXVirtualMachine(AObj.Typ.VM), TTopazXType(
      AObj.Typ.VM.BasicTypeByKind(okPointer)));
    PTopazXObject(AObj.Data)[AIndex] := Slot;
    AObj.AddChild(Slot);
  end;
  Slot.Data := AValue;
end;

function ObjStr(AVM: TTopazXVirtualMachine; AObj: TTopazXObject; out AValue: UnicodeString): Boolean; forward;
function ObjDbl(AVM: TTopazXVirtualMachine; AObj: TTopazXObject; out AValue: Double): Boolean; forward;
function ObjBool(AVM: TTopazXVirtualMachine; AObj: TTopazXObject; out AValue: Boolean): Boolean; forward;

function UIHandlerThunk(AEvent: PTopazUIEvent; AUserData: Pointer): Boolean;
var
  Cb: TTopazXHostCallback;
  VM: TTopazXVirtualMachine;
  Details, DrawCanvas: TTopazXObject;
  Items: TTopazXObjectArray;
  RootedItems: TTopazXObjectArray;
  Handled: Boolean;
  Map: TTopazXTypeMapData;
  Key: UnicodeString;
  ReturnValue: Double;
  I, RootedItemCount: SizeInt;
  TouchMap, TouchEntry: TTopazXObject;
  TouchPairs, TouchFields: TTopazXObjectArray;
  PhaseName: UnicodeString;

  procedure RootItem(AObject: TTopazXObject);
  begin
    if RootedItemCount = Length(RootedItems) then
      SetLength(RootedItems, RootedItemCount + 16);
    VM.GC.AddRoot(AObject);
    RootedItems[RootedItemCount] := AObject;
    Inc(RootedItemCount);
  end;

  { Appends a key and a value to the items of a nested map. }
  procedure PutField(var AItems: TTopazXObjectArray; const AKey: UnicodeString;
    AValue: TTopazXObject);
  var
    KeyObject: TTopazXObject;
  begin
    RootItem(AValue);
    KeyObject := TTopazXObject(VM.CreateObjectUnicode(AKey));
    RootItem(KeyObject);
    SetLength(AItems, Length(AItems) + 2);
    AItems[High(AItems) - 1] := KeyObject;
    AItems[High(AItems)] := AValue;
  end;

  procedure Put(const AKey: UnicodeString; AValue: TTopazXObject);
  var
    KeyObject: TTopazXObject;
  begin
    RootItem(AValue);
    KeyObject := TTopazXObject(VM.CreateObjectUnicode(AKey));
    RootItem(KeyObject);
    SetLength(Items, Length(Items) + 2);
    Items[High(Items) - 1] := KeyObject;
    Items[High(Items)] := AValue;
  end;

begin
  Result := False;
  Cb := TTopazXHostCallback(AUserData);
  VM := Cb.VM;
  Cb.Hold;
  Items := nil;
  RootedItems := nil;
  RootedItemCount := 0;
  DrawCanvas := nil;

  Details := TTopazXObject.New(VM, TTopazXType(VM.GetGlobalType(TopazGUIHashPropertyMap)));
  VM.GC.AddRoot(Details);
  try
    Put('Type', TTopazXObject(NewText(VM, TopazUIEventName(AEvent^.&Type))));
    Put('X', TTopazXObject(NewInteger(VM, AEvent^.LocalPosition.X)));
    Put('Y', TTopazXObject(NewInteger(VM, AEvent^.LocalPosition.Y)));
    Put('ScreenX', TTopazXObject(NewInteger(VM, AEvent^.GlobalPosition.X)));
    Put('ScreenY', TTopazXObject(NewInteger(VM, AEvent^.GlobalPosition.Y)));
    Put('Buttons', TTopazXObject(NewInteger(VM, AEvent^.MouseButtons)));
    Put('Clicks', TTopazXObject(NewInteger(VM, AEvent^.MouseClicks)));
    Put('DeltaX', TTopazXObject(NewDouble(VM, AEvent^.ScrollingDeltaX)));
    Put('DeltaY', TTopazXObject(NewDouble(VM, AEvent^.ScrollingDeltaY)));
    Put('Ctrl', TTopazXObject(VM.CreateObjectBoolean(AEvent^.CtrlKey)));
    Put('Shift', TTopazXObject(VM.CreateObjectBoolean(AEvent^.ShiftKey)));
    Put('Alt', TTopazXObject(VM.CreateObjectBoolean(AEvent^.AltKey)));
    Put('Meta', TTopazXObject(VM.CreateObjectBoolean(AEvent^.MetaKey)));
    Put('Key', TTopazXObject(NewInteger(VM, AEvent^.KeyCode)));
    Put('Text', TTopazXObject(NewText(VM, AEvent^.Text)));
    if AEvent^.&Type = uieError then begin
      Put('Message', TTopazXObject(NewText(VM, AEvent^.Text)));
      Put('Source', TTopazXObject(NewText(VM, AEvent^.ErrorSource)));
      Put('ClassName', TTopazXObject(NewText(VM, AEvent^.ErrorClass)));
    end;
    Put('Width', TTopazXObject(NewInteger(VM, AEvent^.Dimensions.X)));
    Put('Height', TTopazXObject(NewInteger(VM, AEvent^.Dimensions.Y)));
    if AEvent^.&Type = uieTouch then begin
      TouchMap := TTopazXObject.New(VM, TTopazXType(VM.GetGlobalType(TopazGUIHashPropertyMap)));
      RootItem(TouchMap);
      TouchPairs := nil;
      for I := 0 to High(AEvent^.Touches) do begin
        TouchEntry := TTopazXObject.New(VM, TTopazXType(VM.GetGlobalType(TopazGUIHashPropertyMap)));
        RootItem(TouchEntry);
        TouchFields := nil;
        with AEvent^.Touches[I] do begin
          case &Type of
            ettBegin: PhaseName := 'Begin';
            ettUpdate: PhaseName := 'Update';
            ettEnd: PhaseName := 'End';
            ettCancel: PhaseName := 'Cancel';
          else
            PhaseName := 'None';
          end;
          PutField(TouchFields, 'Phase', TTopazXObject(NewText(VM, PhaseName)));
          PutField(TouchFields, 'ScreenX', TTopazXObject(NewInteger(VM, ScreenOrigin.X)));
          PutField(TouchFields, 'ScreenY', TTopazXObject(NewInteger(VM, ScreenOrigin.Y)));
          PutField(TouchFields, 'RadiusX', TTopazXObject(NewDouble(VM, Radius.X)));
          PutField(TouchFields, 'RadiusY', TTopazXObject(NewDouble(VM, Radius.Y)));
          PutField(TouchFields, 'Rotation', TTopazXObject(NewDouble(VM, Rotation)));
          PutField(TouchFields, 'Force', TTopazXObject(NewDouble(VM, Force)));
        end;
        TTopazXTypeMap(TouchEntry.Typ).SetObjectItems(TouchEntry, TouchFields);
        PutField(TouchPairs, IntToStr(I), TouchEntry);
      end;
      TTopazXTypeMap(TouchMap.Typ).SetObjectItems(TouchMap, TouchPairs);
      Put('TouchCount', TTopazXObject(NewInteger(VM, Length(AEvent^.Touches))));
      Put('Touches', TouchMap);
    end;
    if AEvent^.&Type = uieGesture then begin
      case AEvent^.Gesture.&Type of
        egStart: PhaseName := 'Start';
        egEnd: PhaseName := 'End';
        egZoom: PhaseName := 'Zoom';
        egPan: PhaseName := 'Pan';
        egRotate: PhaseName := 'Rotate';
        egDoubleTap: PhaseName := 'DoubleTap';
        egPressedTap: PhaseName := 'PressAndTap';
      else
        PhaseName := 'None';
      end;
      Put('Gesture', TTopazXObject(NewText(VM, PhaseName)));
      Put('Scale', TTopazXObject(NewDouble(VM, AEvent^.Gesture.Scale)));
      Put('Rotation', TTopazXObject(NewDouble(VM, AEvent^.Gesture.Rotation)));
    end;
    if AEvent^.&Type = uieDrawItem then begin
      if AEvent^.DrawCanvas = nil then
        raise EInvalidOperation.Create(
            TopazMessage(tmDrawItemRequiresANativeDrawingContext));
      DrawCanvas := TTopazXObject.New(VM,
        TTopazXType(VM.Modules[TopazGUIHashModule].Types[TopazGUIHashCanvas]));
      Put('Canvas', DrawCanvas);
      SetSlot(DrawCanvas, 0, AEvent^.DrawCanvas);
      Put('Index', TTopazXObject(NewInteger(VM, AEvent^.ItemIndex)));
      Put('Selected', TTopazXObject(VM.CreateObjectBoolean(AEvent^.ItemSelected)));
    end;

    if AEvent^.&Type = uieNativeMessage then begin
      Put('Message', TTopazXObject(NewInteger(VM, Int64(AEvent^.Native.Message))));
      Put('Param1', TTopazXObject(NewInteger(VM, AEvent^.Native.Param1)));
      Put('Param2', TTopazXObject(NewInteger(VM, AEvent^.Native.Param2)));
      Put('Param3', TTopazXObject(NewInteger(VM, AEvent^.Native.Param3)));
      Put('Result', TTopazXObject(NewInteger(VM, AEvent^.Native.ReturnValue)));
    end;

    TTopazXTypeMap(Details.Typ).SetObjectItems(Details, Items);

    if Cb.Call([Cb.Sender, Details], Handled) then begin
      Result := Handled;
      if (AEvent^.&Type = uieCloseQuery) and Cb.HasReturnBoolean and
        Assigned(AEvent^.Result) then
        PBoolean(AEvent^.Result)^ := Handled;
    end;

    if (AEvent^.&Type = uieNativeMessage) and (Details.TypData is TTopazXTypeMapData) then begin
      Map := TTopazXTypeMapData(Details.TypData);
      for I := Low(Map.Entries) to High(Map.Entries) do begin
        if not Assigned(Map.Entries[I].Key) or not Assigned(Map.Entries[I].Value) then
          continue;

        if ObjStr(VM, Map.Entries[I].Key, Key) and (TopazLowerCase(Key) = 'result') and
          ObjDbl(VM, Map.Entries[I].Value, ReturnValue) then
          AEvent^.Native.ReturnValue := Round(ReturnValue);
      end;
    end;
  finally
    if Assigned(DrawCanvas) then
      SetSlot(DrawCanvas, 0, nil);
    for I := 0 to RootedItemCount - 1 do
      VM.GC.RemoveRoot(RootedItems[I]);
    VM.GC.RemoveRoot(Details);
    Cb.Unhold;
  end;
end;

procedure UIHandlerRelease(AUserData: Pointer);
begin
  TTopazXHostCallback(AUserData).Dismiss;
end;

{ TTopazGUIEasing }

constructor TTopazGUIEasing.Create(AVM: TTopazXVirtualMachine; AFunction, AHost: TTopazXObject);
begin
  inherited Create;
  FVM := AVM;
  FCallback := TTopazXHostCallback.Create(AVM, AFunction, AHost);
end;

destructor TTopazGUIEasing.Destroy;
begin
  FCallback.Free;
  inherited Destroy;
end;

function TTopazGUIEasing.Evaluate(ATime: Double): Double;
var
  Arg: TTopazXObject;
  Handled: Boolean;
begin
  Result := ATime;
  Arg := TTopazXObject(NewDouble(FVM, ATime));
  FVM.GC.AddRoot(Arg);
  try
    if FCallback.Call([Arg], Handled) and FCallback.HasReturnNumber and
      not IsNan(FCallback.ReturnNumber) and not IsInfinite(FCallback.ReturnNumber) then
      Result := FCallback.ReturnNumber;
  finally
    FVM.GC.RemoveRoot(Arg);
  end;
end;

function TTopazGUIEasing.Probe: Boolean;
var
  Arg: TTopazXObject;
  Handled: Boolean;
begin
  Arg := TTopazXObject(NewDouble(FVM, 0.5));
  FVM.GC.AddRoot(Arg);
  try
    Result := FCallback.Call([Arg], Handled) and FCallback.HasReturnNumber and
      not IsNan(FCallback.ReturnNumber) and not IsInfinite(FCallback.ReturnNumber);
  finally
    FVM.GC.RemoveRoot(Arg);
  end;
end;

function MakeGUIEasing(AVM: TTopazXVirtualMachine; AFunction, AHost: TTopazXObject): TTopazGUIEasing;
begin
  Result := TTopazGUIEasing.Create(AVM, AFunction, AHost);
  if not Result.Probe then begin
    Result.Free;
    raise EArgumentException.Create(TopazMessage(tmEasingFunctionMustTakeADoubleAnd));
  end;
end;

function IsFunctionObject(AObject: TTopazXObject): Boolean;
begin
  Result := Assigned(AObject) and (AObject.Typ.WithoutAlias.Kind in [okEvent, okFunctionOverloads]);
end;

type

  { TTopazGUIControlBinding }

  TTopazGUIControlBinding = class(TTopazXHostCallback)
  public
    Element: PTopazUIElement;
    User: TTopazXHostCallback;
    destructor Destroy; override;
  end;

function CustomControlThunk(AEvent: PTopazUIEvent; AUserData: Pointer): Boolean; forward;

{ TTopazGUIControlBinding }

destructor TTopazGUIControlBinding.Destroy;
begin
  if Assigned(User) then
    UIHandlerRelease(User);
  User := nil;
  inherited Destroy;
end;

function GUIEvents_Handlers(AObj: TTopazXObject): PTopazUIEventHandlers; inline;
begin
  Result := PTopazUIEventHandlers(PTopazXObject(AObj.Data)[0].Data);
end;

procedure GUIHandToElement(ACallback: TTopazXHostCallback; AElement: PTopazUIElement);
begin
  if Assigned(AElement) and Assigned(AElement^.Owner) then
    ACallback.HandOver(TTopazGUIElementData(AElement^.Owner).Host, @AElement^.Owner);
end;

function GUIEventsElement(AEvents: TTopazXObject): PTopazUIElement;
var
  Sender: TTopazXObject;
  RootIndex: SizeInt;
begin
  Result := nil;
  Sender := TTopazXObject(PTopazXObject(AEvents.Data)[1].Data);
  if not Assigned(Sender) then
    exit;

  if Sender.Typ is TTopazXTypeComponent then begin
    RootIndex := TTopazXTypeComponent(Sender.Typ).Fields.GetFieldIndex(TopazGUIHashRoot);
    if (RootIndex >= 0) and Assigned(Sender.Data) then
      Sender := PTopazXObject(Sender.Data)[RootIndex];
  end;

  if not Assigned(Sender) or not (Sender.TypData is TTopazGUIElementData) then
    exit;

  Result := TTopazGUIElementData(Sender.TypData).Element;
  if Assigned(Result) and (GUIEvents_Handlers(AEvents) <> @Result^.Base.Handlers) then
    Result := nil;
end;

function GUIEvents_Set(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  Handlers: PTopazUIEventHandlers;
  Idx: SizeInt;
  Name: UnicodeString;
  Callback: TTopazXHostCallback;
  Element: PTopazUIElement;
begin
  Result := True;
  Element := GUIEventsElement(AArguments[0]);
  Handlers := GUIEvents_Handlers(AArguments[0]);
  Name := TopazLowerCase(UnicodeString(AArguments[1].Data));
  Idx := Handlers^.IndexOf(Name);
  if (Idx >= 0) and (Handlers^.Items[Idx].Proc = @CustomControlThunk) then begin
    with TTopazGUIControlBinding(Handlers^.Items[Idx].UserData) do begin
      if Assigned(User) then
        UIHandlerRelease(User);
      User := TTopazXHostCallback.Create(VM, AArguments[2], TTopazXObject(
        PTopazXObject(AArguments[0].Data)[1].Data));
      GUIHandToElement(User, Element);
    end;
    exit;
  end;
  Callback := TTopazXHostCallback.Create(VM, AArguments[2],
    TTopazXObject(PTopazXObject(AArguments[0].Data)[1].Data));
  GUIHandToElement(Callback, Element);
  Handlers^.SetHandler(Name, @UIHandlerThunk, Callback, @UIHandlerRelease);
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

function GUIAPP_GetEvents(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := NewEventsProxy(TTopazXVirtualMachine(AVM),
    @TopazApplication^.Handlers, AArguments[0]);
  Result := True;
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
  Fields.AddField(TTopazXTypeComponentField.Create('OWNER', PtrType, False, nil, nil));

  NativeMethod(Self, 'REMOVE', @GUIEvents_Remove, nil, ['NAME'], [StrType]);

  Proto := Default(TTopazFunctionPrototype);
  Proto.ReturnXType := VM.BasicTypeByKind(okBoolean);
  Proto.Flags := [fpfInbuilt, fpfMethod];
  Proto.AddParam('NAME', TTopazFunctionPrototypeParamProperty.Create(StrType, prfConst));
  Proto.UpdateHash;

  FGetter := TTopazXFunctionInbuiltOverload.Create(@GUIEvents_Get, 'EVENTS[NAME]');
  FGetter.Prototype := Proto;

  FSetter := TTopazXFunctionInbuiltOverload.Create(@GUIEvents_Set, 'EVENTS(NAME, VALUE)');
  Proto.AddParam('VALUE', TTopazFunctionPrototypeParamProperty.Create(VM.BasicTypeByKind(okFunctionOverloads),
    prfConst));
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

{ TTopazGUIFontData }

function TTopazGUIFontData.Clone(ANewHost: TTopazXObject): TTopazXObjectTypData;
var
  Data: TTopazGUIFontData;
begin
  Data := TTopazGUIFontData.Create(ANewHost);
  Data.Font := Font;
  Result := Data;
end;

function GUIFontData(AObject: TTopazXObject): TTopazGUIFontData;
begin
  if not Assigned(AObject) or not (AObject.TypData is TTopazGUIFontData) then
    raise EArgumentException.Create(TopazMessage(tmExpectedAFont));
  Result := TTopazGUIFontData(AObject.TypData);
end;

function GUIFont_GetName(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := NewText(AVM, GUIFontData(AArguments[0]).Font.Name);
  Result := True;
end;

function GUIFont_SetName(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  GUIFontData(AArguments[0]).Font.Name := UnicodeString(AArguments[1].Data);
  Result := True;
end;

function GUIFont_GetSize(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := TTopazXObject(NewDouble(AVM, GUIFontData(AArguments[0]).Font.Size));
  Result := True;
end;

function GUIFont_SetSize(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Value: Double;
begin
  Value := Double(AArguments[1].Data^);
  if IsNan(Value) or IsInfinite(Value) or (Value <= 0) then
    raise EArgumentOutOfRangeException.Create(
        TopazMessage(tmFontSizeMustBePositiveAndFinite));
  GUIFontData(AArguments[0]).Font.Size := Value;
  Result := True;
end;

function GUIFont_GetWeight(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := TTopazXObject(NewInteger(AVM, GUIFontData(AArguments[0]).Font.Weight));
  Result := True;
end;

function GUIFont_SetWeight(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Value: Int64;
begin
  Value := PInt64(AArguments[1].Data)^;
  if (Value < 1) or (Value > 999) then
    raise EArgumentOutOfRangeException.Create(TopazMessage(tmFontWeightMustBeBetween1And));
  GUIFontData(AArguments[0]).Font.Weight := Value;
  Result := True;
end;

function GUIFont_GetStyle(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
const
  Names: array[TTopazUIElementFontStyle] of UnicodeString = ('normal', 'italic', 'oblique');
begin
  AResult := NewText(AVM, Names[GUIFontData(AArguments[0]).Font.Style]);
  Result := True;
end;

function GUIFont_SetStyle(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Value: UnicodeString;
begin
  Value := TopazLowerCase(UnicodeString(AArguments[1].Data));
  case Value of
    'normal': GUIFontData(AArguments[0]).Font.Style := fsNormal;
    'italic': GUIFontData(AArguments[0]).Font.Style := fsItalic;
    'oblique': GUIFontData(AArguments[0]).Font.Style := fsOblique;
  else
    raise EArgumentException.Create(TopazMessage(tmFontStyleMustBeNormalItalicOr));
  end;
  Result := True;
end;

function GUIFont_GetWidth(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := TTopazXObject(NewDouble(AVM, GUIFontData(AArguments[0]).Font.Width));
  Result := True;
end;

function GUIFont_SetWidth(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Value: Double;
begin
  Value := Double(AArguments[1].Data^);
  if IsNan(Value) or IsInfinite(Value) or (Value <= 0) then
    raise EArgumentOutOfRangeException.Create(
        TopazMessage(tmFontWidthMustBePositiveAndFinite));
  GUIFontData(AArguments[0]).Font.Width := Value;
  Result := True;
end;

const
  GUIFontVariantNames: array[TTopazUIElementFontVariant] of UnicodeString = (
    'small-caps', 'ligatures', 'oldstyle-figures', 'tabular-figures', 'fractions',
    'discretionary-ligatures', 'no-ligatures'
  );

function GUIFont_GetVariants(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Variant: TTopazUIElementFontVariant;
  Value: UnicodeString;
begin
  Value := '';
  for Variant := Low(TTopazUIElementFontVariant) to High(TTopazUIElementFontVariant) do
    if Variant in GUIFontData(AArguments[0]).Font.Variants then begin
      if Value <> '' then
        Value := Value + ',';
      Value := Value + GUIFontVariantNames[Variant];
    end;
  AResult := NewText(AVM, Value);
  Result := True;
end;

function GUIFont_SetVariants(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Names: TStringList;
  Variants: TTopazUIElementFontVariants;
  Variant: TTopazUIElementFontVariant;
  I: SizeInt;
  Found: Boolean;
  Name: UnicodeString;
begin
  Variants := [];
  Names := TStringList.Create;
  try
    Names.StrictDelimiter := True;
    Names.Delimiter := ',';
    Names.DelimitedText := UnicodeString(AArguments[1].Data);
    for I := 0 to Names.Count - 1 do begin
      Name := TopazLowerCase(Trim(Names[I]));
      if Name = '' then
        continue;
      Found := False;
      for Variant := Low(TTopazUIElementFontVariant) to High(TTopazUIElementFontVariant) do
        if Name = GUIFontVariantNames[Variant] then begin
          Include(Variants, Variant);
          Found := True;
          break;
        end;
      if not Found then
        raise EArgumentException.Create(TopazMessage(tmUnknownFontVariant, [Name]));
    end;
  finally
    Names.Free;
  end;
  GUIFontData(AArguments[0]).Font.Variants := Variants;
  Result := True;
end;

{ TTopazXTypeGUIFont }

constructor TTopazXTypeGUIFont.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;
  FVM := AVM;
  FCustomName := 'FONT';
end;

procedure TTopazXTypeGUIFont.Setup;
begin
  inherited Setup;
  NativeProperty(VM, Self, 'NAME', VM.BasicTypeByKind(okUnicodeString), @GUIFont_GetName, @GUIFont_SetName);
  NativeProperty(VM, Self, 'SIZE', VM.BasicTypeByKind(okDouble), @GUIFont_GetSize, @GUIFont_SetSize);
  NativeProperty(VM, Self, 'WEIGHT', VM.BasicTypeByKind(okInt64), @GUIFont_GetWeight, @GUIFont_SetWeight);
  NativeProperty(VM, Self, 'STYLE', VM.BasicTypeByKind(okUnicodeString), @GUIFont_GetStyle,
    @GUIFont_SetStyle);
  NativeProperty(VM, Self, 'WIDTH', VM.BasicTypeByKind(okDouble), @GUIFont_GetWidth, @GUIFont_SetWidth);
  NativeProperty(VM, Self, 'VARIANTS', VM.BasicTypeByKind(okUnicodeString), @GUIFont_GetVariants,
    @GUIFont_SetVariants);
end;

function TTopazXTypeGUIFont.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

procedure TTopazXTypeGUIFont.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);
  AObject.TypData := TTopazGUIFontData.Create(AObject);
  TTopazGUIFontData(AObject.TypData).Font.Init;
end;

procedure TTopazXTypeGUIFont.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;
  inherited FinalizeObject(AObject);
end;

function CvOf(const AArgs: TTopazXObjectArray; out ACanvas: PGUICanvas): Boolean; inline;
begin
  ACanvas := PGUICanvas(PTopazXObject(AArgs[0].Data)[0].Data);
  Result := Assigned(ACanvas) and ACanvas^.Active;
  if not Result then
    raise EInvalidOperation.Create(TopazMessage(tmCanvasIsOnlyAvailableDuringItsDrawing));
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

function CvCovers(ACv: PGUICanvas; const ARect: TTopazUIRect): Boolean; inline;
begin
  Result := (ARect.Left <= 1.5) and (ARect.Top <= 1.5) and
    (ARect.Right >= ACv^.Width - 1.5) and (ARect.Bottom >= ACv^.Height - 1.5);
end;

procedure ApplyOwnFont(ACv: PGUICanvas; var AFont: TTopazUIElementFont);
begin
  if not Assigned(ACv) then
    exit;
  if ACv^.OwnFontName <> '' then
    AFont.Name := ACv^.OwnFontName;
  if ACv^.OwnFontSize > 0 then
    AFont.Size := ACv^.OwnFontSize;
  if ACv^.OwnFontWeight > 0 then
    AFont.Weight := ACv^.OwnFontWeight;
  if ACv^.OwnFontItalic then
    AFont.Style := fsItalic;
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
  if CvOf(AArguments, Cv) then
    Cv^.Save;
end;

function Canvas_Restore(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  if CvOf(AArguments, Cv) then
    Cv^.Restore;
end;

function Canvas_Translate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  if CvOf(AArguments, Cv) then
    Cv^.Translate(AD(AArguments, 1), AD(AArguments, 2));
end;

function Canvas_Scale(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  if CvOf(AArguments, Cv) then
    Cv^.ScaleBy(AD(AArguments, 1), AD(AArguments, 2));
end;

function Canvas_Rotate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  if CvOf(AArguments, Cv) then
    Cv^.Rotate(AD(AArguments, 1));
end;

function Canvas_SetOpacity(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  if CvOf(AArguments, Cv) then
    Cv^.SetOpacity(AD(AArguments, 1));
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
  if CvOf(AArguments, Cv) then
    Cv^.ClearShadow;
end;

function Canvas_ClipRect(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  if not CvOf(AArguments, Cv) then
    exit;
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
  Radius: Double;
begin
  Result := True;
  if not CvOf(AArguments, Cv) then
    exit;
  Brush.SetSolid(AC(AArguments, 5));
  Radius := AD(AArguments, 6);
  if (Cv^.SurfaceGiven or Cv^.RadiusGiven) and CvCovers(Cv, CvRect(AArguments)) then begin
    if Cv^.SurfaceGiven and ((LongWord(AC(AArguments, 5)) and $FF) = $FF) then begin
      Cv^.SurfaceGiven := False;
      exit;
    end;
    if Cv^.RadiusGiven then
      Radius := Cv^.GivenRadius;
  end;
  if Radius > 0 then
    Cv^.FillRoundRect(CvRect(AArguments), Radius, Brush)
  else
    Cv^.FillRect(CvRect(AArguments), Brush);
end;

function Canvas_StrokeRect(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Cv: PGUICanvas;
  Radius: Double;
begin
  Result := True;
  if not CvOf(AArguments, Cv) then
    exit;
  Radius := AD(AArguments, 7);
  if (Cv^.FrameGiven or Cv^.RadiusGiven) and CvCovers(Cv, CvRect(AArguments)) then begin
    if Cv^.FrameGiven then
      exit;
    Radius := Cv^.GivenRadius;
  end;
  if Radius > 0 then
    Cv^.StrokeRoundRect(CvRect(AArguments), Radius, AC(AArguments, 5), CvWidth(AArguments, 6))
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
  if not CvOf(AArguments, Cv) then
    exit;
  Brush.SetLinear(AD(AArguments, 5), AC(AArguments, 6), AC(AArguments, 7));
  if Cv^.SurfaceGiven and CvCovers(Cv, CvRect(AArguments)) then begin
    Cv^.SurfaceGiven := False;
    exit;
  end;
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
  if not CvOf(AArguments, Cv) then
    exit;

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

  if CvOf(AArguments, Cv) then
    Cv^.BeginPath;
end;

function Canvas_MoveTo(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;

  if CvOf(AArguments, Cv) then
    Cv^.MoveTo(AD(AArguments, 1), AD(AArguments, 2));
end;

function Canvas_LineTo(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;

  if CvOf(AArguments, Cv) then
    Cv^.LineTo(AD(AArguments, 1), AD(AArguments, 2));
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

  if CvOf(AArguments, Cv) then
    Cv^.ClosePath;
end;

function Canvas_ClipPath(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;

  if CvOf(AArguments, Cv) then
    Cv^.ClipPath;
end;

function Canvas_FillPath(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Cv: PGUICanvas;
  Brush: TTopazUIElementShapeBrush;
begin
  Result := True;

  if not CvOf(AArguments, Cv) then
    exit;

  Brush.SetSolid(AC(AArguments, 1));
  Cv^.FillPath(Brush);
end;

function Canvas_StrokePath(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;

  if CvOf(AArguments, Cv) then
    Cv^.StrokePath(AC(AArguments, 1), CvWidth(AArguments, 2));
end;

function CanvasLower(const AValue: UnicodeString): UnicodeString;
var
  I: SizeInt;
begin
  Result := AValue;
  for I := 1 to Length(AValue) do
    if (AValue[I] >= 'A') and (AValue[I] <= 'Z') then
      Result[I] := System.WideChar(Ord(AValue[I]) + 32);
end;

function CanvasTextPosition(const AValue: UnicodeString;
  AVertical: Boolean): TTopazUIElementTextPosition;
begin
  case CanvasLower(Trim(AValue)) of
    '', 'start', 'left', 'top': Result := tpStart;
    'end', 'right', 'bottom': Result := tpEnd;
    'center', 'middle': Result := tpCenter;
    'justify':
      if not AVertical then
        Result := tpJustify
      else
        raise EArgumentException.Create(
            TopazMessage(tmVerticalTextAlignmentCannotBeJustify));
  else
    raise EArgumentException.Create(TopazMessage(tmInvalidTextAlignment));
  end;
end;

function Canvas_DrawText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Cv: PGUICanvas;
  Block: TTopazUIElementTextBlock;
  Txt: TTopazUIElementText;
  FontSize: Double;
begin
  Result := True;
  if not CvOf(AArguments, Cv) then
    exit;

  Block.Init;
  Txt.Init;
  Txt.Content := UnicodeString(AArguments[1].Data);
  Txt.Visible := True;
  Txt.Color := AC(AArguments, 6);
  Txt.HorizontalPosition := CanvasTextPosition(UnicodeString(AArguments[8].Data), False);
  Txt.VerticalPosition := CanvasTextPosition(UnicodeString(AArguments[9].Data), True);
  Txt.Font := GUIFontData(AArguments[10]).Font;
  if AD(AArguments, 7) > 0 then
    Txt.Font.Size := AD(AArguments, 7);
  ApplyOwnFont(Cv, Txt.Font);
  if (Pos(#10, Txt.Content) = 0) and (Pos(#13, Txt.Content) = 0) then begin
    if Txt.Font.Size > 0 then
      FontSize := Txt.Font.Size
    else
      FontSize := 12;
    if AD(AArguments, 5) < FontSize * 2.3 then
      Txt.Wrap := twNone;
  end;
  Block.AddText(Txt);
  Cv^.DrawText(Block, TTopazUIRect.Bounds(AD(AArguments, 2), AD(AArguments, 3), AD(AArguments, 4),
    AD(AArguments, 5)));
end;

type

  { TMeasureSlot }

  TMeasureSlot = record
    Key: UnicodeString;
    Width: Double;
  end;

const
  MeasureSlotCount = 32749;

var
  MeasureSlots: array of TMeasureSlot;

function MeasureWordWidth(const AFont: TTopazUIElementFont; const ABase, AWord: UnicodeString): Double;
var
  Key: UnicodeString;
  Slot: SizeInt;
  H: Cardinal;
  I: SizeInt;
  Block: TTopazUIElementTextBlock;
  Text: TTopazUIElementText;
  Size: TPointF;
  Bar: Double;
begin
  if Length(MeasureSlots) = 0 then
    SetLength(MeasureSlots, MeasureSlotCount);
  Key := ABase + AWord;
  H := 5381;
  for I := 1 to Length(Key) do
    H := H * 33 + Ord(Key[I]);
  Slot := H mod MeasureSlotCount;
  if MeasureSlots[Slot].Key = Key then
    exit(MeasureSlots[Slot].Width);
  Block.Init;
  Text.Init;
  Text.Content := AWord + '|';
  Text.Font := AFont;
  Text.Wrap := twNone;
  Block.AddText(Text);
  Size := TopazUIMeasureText(Block, 0);
  Result := Size.X;
  if AWord <> '' then begin
    Bar := MeasureWordWidth(AFont, ABase, '');
    Result := Result - Bar;
    Slot := H mod MeasureSlotCount;
  end;
  MeasureSlots[Slot].Key := Key;
  MeasureSlots[Slot].Width := Result;
end;

function Canvas_MeasureWords(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
  ArrayType: TTopazXType;
  Items: TTopazXObjectArray;
  Text, Base: UnicodeString;
  Font: TTopazUIElementFont;
  Size, Start, Stop, Count: SizeInt;

  procedure Push(AValue: LongInt);
  var
    Item: TTopazXObject;
  begin
    if Count >= Length(Items) then
      SetLength(Items, Length(Items) * 2 + 16);
    Item := TTopazXObject(NewNormal(AVM, AValue));
    AResult.AddChild(Item);
    Items[Count] := Item;
    Inc(Count);
  end;

begin
  VM := TTopazXVirtualMachine(AVM);
  Text := UnicodeString(AArguments[1].Data);
  Font := GUIFontData(AArguments[2]).Font;
  Base := Font.Name + '/' + FloatToStr(Font.Size) + '/' + IntToStr(Font.Weight) + '/' +
    IntToStr(Ord(Font.Style)) + '/' + #1;
  ArrayType := TTopazXType(VM.GetGlobalType(Hash('ARRAY(INTEGER)')));
  AResult := TTopazXObject.New(VM, ArrayType);
  VM.GC.AddRoot(AResult);
  try
    Count := 0;
    SetLength(Items, 0);
    Size := Length(Text);
    Start := 1;
    while Start <= Size do begin
      if Text[Start] = #9 then begin
        Stop := Start + 1;
        Push(Start - 1);
        Push(Stop - 1);
        Push(-1);
      end else begin
        Stop := Start;
        while (Stop <= Size) and (Text[Stop] <> ' ') and (Text[Stop] <> #9) do
          Inc(Stop);
        if (Stop <= Size) and (Text[Stop] = ' ') then
          Inc(Stop);
        Push(Start - 1);
        Push(Stop - 1);
        Push(Round(MeasureWordWidth(Font, Base, Copy(Text, Start, Stop - Start)) * 1000));
      end;
      Start := Stop;
    end;
    SetLength(Items, Count);
    TTopazXTypeArray(ArrayType).SetObjectItems(AResult, Items);
  finally
    VM.GC.RemoveRoot(AResult);
  end;
  Result := True;
end;

function Canvas_MeasureRun(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Text, Base: UnicodeString;
  Font: TTopazUIElementFont;
begin
  Text := UnicodeString(AArguments[1].Data);
  Font := GUIFontData(AArguments[2]).Font;
  Base := Font.Name + '/' + FloatToStr(Font.Size) + '/' + IntToStr(Font.Weight) + '/' +
    IntToStr(Ord(Font.Style)) + '/' + #1;
  AResult := TTopazXObject(NewDouble(AVM, MeasureWordWidth(Font, Base, Text)));
  Result := True;
end;

function Canvas_MeasureTextSize(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
  Cv: PGUICanvas;
  Block: TTopazUIElementTextBlock;
  Text: TTopazUIElementText;
  Size: TPointF;
  Items: TTopazXObjectArray;
  ArrayType: TTopazXType;
begin
  if not CvOf(AArguments, Cv) then
    Cv := nil;
  Block.Init;
  Text.Init;
  Text.Content := UnicodeString(AArguments[1].Data);
  Text.Font := GUIFontData(AArguments[2]).Font;
  ApplyOwnFont(Cv, Text.Font);
  if IsNan(AD(AArguments, 3)) or IsInfinite(AD(AArguments, 3)) or
    (AD(AArguments, 3) < 0) then
    raise EArgumentOutOfRangeException.Create(
        TopazMessage(tmMaximumTextWidthMustBeFiniteAnd));
  if AD(AArguments, 3) = 0 then
    Text.Wrap := twNone;
  Block.AddText(Text);
  Size := TopazUIMeasureText(Block, AD(AArguments, 3));
  VM := TTopazXVirtualMachine(AVM);
  ArrayType := TTopazXType(VM.GetType(TopazGUIHashModule, Hash('GUITEXTSIZE')));
  AResult := TTopazXObject.New(VM, ArrayType);
  VM.GC.AddRoot(AResult);
  try
    SetLength(Items, 2);
    Items[0] := TTopazXObject(NewDouble(AVM, Size.X));
    AResult.AddChild(Items[0]);
    Items[1] := TTopazXObject(NewDouble(AVM, Size.Y));
    AResult.AddChild(Items[1]);
    TTopazXTypeArray(ArrayType).SetObjectItems(AResult, Items);
  finally
    VM.GC.RemoveRoot(AResult);
  end;
  Result := True;
end;

function Canvas_DrawBox(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Cv: PGUICanvas;
  VM: TTopazXVirtualMachine;
  Map: TTopazXTypeMapData;
  I, Side, Pass, N: SizeInt;
  Key, Style: UnicodeString;
  Value, Radius, Width, Scale, Inset, StrokeWidth: Double;
  Color, Background: TTopazUIColor;
  Brush: TTopazUIElementShapeBrush;
  Rect: TTopazUIRect;
  Radii, SideWidths: array[0..3] of Double;
  SideColors: array[0..3] of TTopazUIColor;
  SideStyles: array[0..3] of UnicodeString;
  RadiusSet, WidthSet, ColorSet, StyleSet: array[0..3] of Boolean;
  SavedPath: array of TTopazUICanvasPathCommand;
  SavedPathX, SavedPathY: Double;

  procedure RoundedPath(AInset: Double);
  const K = 0.5522847498307936;
  var
    L, T, R, B: Double;
    C: array[0..3] of Double;
    P: SizeInt;
  begin
    AInset := Math.Min(AInset, Math.Min(Rect.Width, Rect.Height) / 2);
    L := Rect.Left + AInset;
    T := Rect.Top + AInset;
    R := Rect.Right - AInset;
    B := Rect.Bottom - AInset;
    for P := 0 to 3 do
      C[P] := Math.Max(0, Radii[P] - AInset);
    Cv^.BeginPath;
    Cv^.MoveTo(L + C[0], T);
    Cv^.LineTo(R - C[1], T);
    Cv^.CurveTo(R - C[1] * (1 - K), T, R, T + C[1] * (1 - K), R, T + C[1]);
    Cv^.LineTo(R, B - C[2]);
    Cv^.CurveTo(R, B - C[2] * (1 - K), R - C[2] * (1 - K), B, R - C[2], B);
    Cv^.LineTo(L + C[3], B);
    Cv^.CurveTo(L + C[3] * (1 - K), B, L, B - C[3] * (1 - K), L, B - C[3]);
    Cv^.LineTo(L, T + C[0]);
    Cv^.CurveTo(L, T + C[0] * (1 - K), L + C[0] * (1 - K), T, L + C[0], T);
    Cv^.ClosePath;
  end;

  procedure ClipSide(ASide: SizeInt);
  var
    CX, CY: Double;
  begin
    CX := (Rect.Left + Rect.Right) / 2;
    CY := (Rect.Top + Rect.Bottom) / 2;
    Cv^.BeginPath;
    case ASide of
      0: begin
        Cv^.MoveTo(Rect.Left, Rect.Top);
        Cv^.LineTo(Rect.Right, Rect.Top);
        end;
      1: begin
        Cv^.MoveTo(Rect.Right, Rect.Top);
        Cv^.LineTo(Rect.Right, Rect.Bottom);
        end;
      2: begin
        Cv^.MoveTo(Rect.Right, Rect.Bottom);
        Cv^.LineTo(Rect.Left, Rect.Bottom);
        end;
      3: begin
        Cv^.MoveTo(Rect.Left, Rect.Bottom);
        Cv^.LineTo(Rect.Left, Rect.Top);
        end;
    end;
    Cv^.LineTo(CX, CY);
    Cv^.ClosePath;
    Cv^.ClipPath;
  end;
begin
  CvOf(AArguments, Cv);
  if not (AArguments[5].TypData is TTopazXTypeMapData) then
    raise EArgumentException.Create(TopazMessage(tmDrawBoxStyleMustBeADictionary));
  VM := TTopazXVirtualMachine(AVM);
  Map := TTopazXTypeMapData(AArguments[5].TypData);
  Background := 0;
  Color := 0;
  Width := 0;
  Radius := 0;
  Style := 'solid';
  FillChar(RadiusSet, SizeOf(RadiusSet), 0);
  FillChar(WidthSet, SizeOf(WidthSet), 0);
  FillChar(ColorSet, SizeOf(ColorSet), 0);
  FillChar(StyleSet, SizeOf(StyleSet), 0);
  for I := Low(Map.Entries) to High(Map.Entries) do begin
    if not Assigned(Map.Entries[I].Key) or not Assigned(Map.Entries[I].Value) then
      continue;
    if not ObjStr(VM, Map.Entries[I].Key, Key) then
      raise EArgumentException.Create(TopazMessage(tmBoxStyleKeysMustBeText));
    Key := TopazLowerCase(Key);
    Side := -1;
    if Pos('bordertop', Key) = 1 then
      Side := 0
    else if Pos('borderright', Key) = 1 then
      Side := 1
    else if Pos('borderbottom', Key) = 1 then
      Side := 2
    else if Pos('borderleft', Key) = 1 then
      Side := 3;
    if (Key = 'borderstyle') or ((Side >= 0) and
      ((Key = 'bordertopstyle') or (Key = 'borderrightstyle') or
       (Key = 'borderbottomstyle') or (Key = 'borderleftstyle'))) then begin
      if not ObjStr(VM, Map.Entries[I].Value, Key) then
        raise EArgumentException.Create(TopazMessage(tmBorderStyleMustBeText));
      Key := TopazLowerCase(Key);
      if (Key <> 'none') and (Key <> 'solid') and (Key <> 'double') and
        (Key <> 'dashed') and (Key <> 'dotted') then
        raise EArgumentException.Create(TopazMessage(tmBorderStyleMustBeNoneSolidDouble));
      if Side < 0 then
        Style := Key
      else begin
        SideStyles[Side] := Key;
        StyleSet[Side] := True;
        end;
    end else begin
      if not ObjDbl(VM, Map.Entries[I].Value, Value) or IsNan(Value) or IsInfinite(Value) then
        raise EArgumentException.Create(TopazMessage(tmBoxStyleValuesMustBeFiniteNumbers));
      case Key of
        'background', 'backgroundcolor':
          if (Value >= 0) and (Value <= High(LongWord)) and (Frac(Value) = 0) then
            Background := TTopazUIColor(Round(Value))
          else
            raise EArgumentOutOfRangeException.Create(
                TopazMessage(tmInvalidBackgroundColor));
        'bordercolor':
          if (Value >= 0) and (Value <= High(LongWord)) and (Frac(Value) = 0) then
            Color := TTopazUIColor(Round(Value))
          else
            raise EArgumentOutOfRangeException.Create(TopazMessage(tmInvalidBorderColor));
        'borderwidth': Width := Value;
        'radius', 'borderradius': Radius := Value;
        'bordertopleftradius': begin
          Radii[0] := Value;
          RadiusSet[0] := True;
          end;
        'bordertoprightradius': begin
          Radii[1] := Value;
          RadiusSet[1] := True;
          end;
        'borderbottomrightradius': begin
          Radii[2] := Value;
          RadiusSet[2] := True;
          end;
        'borderbottomleftradius': begin
          Radii[3] := Value;
          RadiusSet[3] := True;
          end;
        'bordertopwidth', 'borderrightwidth', 'borderbottomwidth', 'borderleftwidth':
          begin
            SideWidths[Side] := Value;
            WidthSet[Side] := True;
            end;
        'bordertopcolor', 'borderrightcolor', 'borderbottomcolor', 'borderleftcolor':
          begin
            if (Value < 0) or (Value > High(LongWord)) or (Frac(Value) <> 0) then
              raise EArgumentOutOfRangeException.Create(TopazMessage(tmInvalidBorderColor));
            SideColors[Side] := TTopazUIColor(Round(Value));
            ColorSet[Side] := True;
          end;
      else
        raise EArgumentException.Create(TopazMessage(tmUnknownBoxStyle, [Key]));
      end;
    end;
  end;
  if (Width < 0) or (Radius < 0) then
    raise EArgumentOutOfRangeException.Create(
        TopazMessage(tmBorderWidthAndRadiusCannotBeNegative));
  Rect := CvRect(AArguments);
  if IsNan(Rect.Left) or IsNan(Rect.Top) or IsInfinite(Rect.Left) or IsInfinite(Rect.Top) or
    IsNan(Rect.Width) or IsNan(Rect.Height) or IsInfinite(Rect.Width) or
    IsInfinite(Rect.Height) or (Rect.Width <= 0) or (Rect.Height <= 0) then
    raise EArgumentOutOfRangeException.Create(TopazMessage(tmBoxDimensionsMustBePositive));
  for Side := 0 to 3 do begin
    if not RadiusSet[Side] then
      Radii[Side] := Radius;
    if not WidthSet[Side] then
      SideWidths[Side] := Width;
    if not ColorSet[Side] then
      SideColors[Side] := Color;
    if not StyleSet[Side] then
      SideStyles[Side] := Style;
    if (Radii[Side] < 0) or (SideWidths[Side] < 0) then
      raise EArgumentOutOfRangeException.Create(
          TopazMessage(tmBorderWidthAndRadiusCannotBeNegative));
    SideWidths[Side] := Math.Min(SideWidths[Side], Math.Min(Rect.Width, Rect.Height));
  end;
  Scale := 1;
  if Radii[0] + Radii[1] > 0 then
    Scale := Math.Min(Scale, Rect.Width / (Radii[0] + Radii[1]));
  if Radii[3] + Radii[2] > 0 then
    Scale := Math.Min(Scale, Rect.Width / (Radii[3] + Radii[2]));
  if Radii[0] + Radii[3] > 0 then
    Scale := Math.Min(Scale, Rect.Height / (Radii[0] + Radii[3]));
  if Radii[1] + Radii[2] > 0 then
    Scale := Math.Min(Scale, Rect.Height / (Radii[1] + Radii[2]));
  for Side := 0 to 3 do
    Radii[Side] := Radii[Side] * Scale;
  SavedPath := Cv^.Path;
  SavedPathX := Cv^.PathX;
  SavedPathY := Cv^.PathY;
  try
    Brush.SetSolid(Background);
    RoundedPath(0);
    Cv^.FillPath(Brush);
    for Side := 0 to 3 do begin
      Width := SideWidths[Side];
      Style := SideStyles[Side];
      if (Width <= 0) or (Style = 'none') then
        continue;
      Cv^.Save;
      try
        ClipSide(Side);
        if (Style = 'solid') or (Style = 'double') then
          Cv^.SetStrokeStyle(0, 0, [])
        else if Style = 'dashed' then
          {$ifdef Windows}
          Cv^.SetStrokeStyle(0, 0, [3, 3])
          {$else}
          Cv^.SetStrokeStyle(0, 0, [3 * Width, 3 * Width])
          {$endif}
        else if Style = 'dotted' then
          {$ifdef Windows}
          Cv^.SetStrokeStyle(2, 0, [1, 2]);
          {$else}
          Cv^.SetStrokeStyle(1, 0, [Width, 2 * Width]);
          {$endif}
        if Style = 'double' then
          N := 2
        else
          N := 1;
        for Pass := 0 to N - 1 do begin
          if N = 2 then begin
            StrokeWidth := Width / 3;
            if Pass = 0 then
              Inset := Width / 6
            else
              Inset := Width * 5 / 6;
          end else begin
            StrokeWidth := Width;
            Inset := Width / 2;
          end;
          RoundedPath(Inset);
          Cv^.StrokePath(SideColors[Side], StrokeWidth);
        end;
      finally
        Cv^.Restore;
      end;
    end;
  finally
    Cv^.Path := SavedPath;
    Cv^.PathX := SavedPathX;
    Cv^.PathY := SavedPathY;
  end;
  Result := True;
end;

function CanvasOptionNumber(AVM: TTopazXVirtualMachine; AObject: TTopazXObject): Double;
begin
  if not ObjDbl(AVM, AObject, Result) or IsNan(Result) or IsInfinite(Result) then
    raise EArgumentException.Create(TopazMessage(tmExpectedAFiniteNumber));
end;

function CanvasOptionColor(AVM: TTopazXVirtualMachine; AObject: TTopazXObject): TTopazUIColor;
var
  Value: Double;
begin
  Value := CanvasOptionNumber(AVM, AObject);
  if (Value < 0) or (Value > High(LongWord)) or (Frac(Value) <> 0) then
    raise EArgumentOutOfRangeException.Create(TopazMessage(tmInvalidColor));
  Result := TTopazUIColor(Round(Value));
end;

procedure CanvasParseDecoration(AVM: TTopazXVirtualMachine; AObject: TTopazXObject;
  var AText: TTopazUIElementText);
var
  List: TTopazXTypeArrayData;
  Map: TTopazXTypeMapData;
  Item: TTopazXObject;
  Decoration: TTopazUIElementTextDecoration;
  I, J: SizeInt;
  Key, Value: UnicodeString;
  Flag: Boolean;
begin
  if not Assigned(AObject) or not (AObject.TypData is TTopazXTypeArrayData) then
    raise EArgumentException.Create(TopazMessage(tmDecorationMustBeAnArrayOfDictionaries));
  List := TTopazXTypeArrayData(AObject.TypData);
  for I := 0 to List.Size - 1 do begin
    Item := List[I];
    if not Assigned(Item) or not (Item.TypData is TTopazXTypeMapData) then
      raise EArgumentException.Create(TopazMessage(tmEachDecorationMustBeADictionary));
    Decoration := TTopazUIElementTextDecoration.Create(AText.Color, tdsSolid);
    Map := TTopazXTypeMapData(Item.TypData);
    for J := Low(Map.Entries) to High(Map.Entries) do begin
      if not Assigned(Map.Entries[J].Key) or not Assigned(Map.Entries[J].Value) then
        continue;
      if not ObjStr(AVM, Map.Entries[J].Key, Key) then
        raise EArgumentException.Create(TopazMessage(tmDecorationKeysMustBeText));
      Key := TopazLowerCase(Key);
      Item := Map.Entries[J].Value;
      case Key of
        'color': Decoration.Color := CanvasOptionColor(AVM, Item);
        'offset': Decoration.Offset := CanvasOptionNumber(AVM, Item);
        'thickness': Decoration.Thickness := CanvasOptionNumber(AVM, Item);
        'skipink':
          if ObjBool(AVM, Item, Flag) then
            Decoration.SkipInk := Flag
          else
            raise EArgumentException.Create(TopazMessage(tmDecorationSkipInkMustBeBoolean));
        'style':
          begin
            if not ObjStr(AVM, Item, Value) then
              raise EArgumentException.Create(TopazMessage(tmDecorationStyleMustBeText));
            case TopazLowerCase(Value) of
              'solid': Decoration.Style := tdsSolid;
              'double': Decoration.Style := tdsDouble;
              'dotted': Decoration.Style := tdsDotted;
              'dashed': Decoration.Style := tdsDashed;
              'wavy': Decoration.Style := tdsWavy;
            else
              raise EArgumentException.Create(
                  TopazMessage(tmUnknownDecorationStyle, [Value]));
            end;
          end;
      else
        raise EArgumentException.Create(TopazMessage(tmUnknownDecorationOption, [Key]));
      end;
    end;
    if Decoration.Thickness <= 0 then
      raise EArgumentOutOfRangeException.Create(
          TopazMessage(tmDecorationThicknessMustBePositive));
    AText.Decoration.Add(Decoration);
  end;
end;

procedure CanvasParseSelection(AVM: TTopazXVirtualMachine; AObject: TTopazXObject;
  var ABlock: TTopazUIElementTextBlock);
var
  Map: TTopazXTypeMapData;
  Ranges, Range: TTopazXTypeArrayData;
  Item: TTopazXObject;
  I, J, TextLength: SizeInt;
  StartPos, EndPos, Value: Double;
  Key: UnicodeString;
begin
  if not Assigned(AObject) or not (AObject.TypData is TTopazXTypeMapData) then
    raise EArgumentException.Create(TopazMessage(tmSelectionMustBeADictionary));
  TextLength := 0;
  for I := 0 to High(ABlock.Parts) do
    if ABlock.Parts[I].Visible then
      Inc(TextLength, Length(ABlock.Parts[I].Content));
  Map := TTopazXTypeMapData(AObject.TypData);
  for I := Low(Map.Entries) to High(Map.Entries) do begin
    if not Assigned(Map.Entries[I].Key) or not Assigned(Map.Entries[I].Value) then
      continue;
    if not ObjStr(AVM, Map.Entries[I].Key, Key) then
      raise EArgumentException.Create(TopazMessage(tmSelectionKeysMustBeText));
    Key := TopazLowerCase(Key);
    Item := Map.Entries[I].Value;
    case Key of
      'foreground', 'foregroundcolor': ABlock.Selection.ForegroundColor := CanvasOptionColor(AVM, Item);
      'background', 'backgroundcolor': ABlock.Selection.BackgroundColor := CanvasOptionColor(AVM, Item);
      'inset': ABlock.Selection.Inset := Math.Max(0, CanvasOptionNumber(AVM, Item));
      'border', 'bordercolor': ABlock.Selection.BorderColor := CanvasOptionColor(AVM, Item);
      'rounding':
        begin
          Value := CanvasOptionNumber(AVM, Item);
          if Value < 0 then
            raise EArgumentOutOfRangeException.Create(
                TopazMessage(tmSelectionRoundingCannotBeNegative));
          ABlock.Selection.Rounding := Value;
        end;
      'ranges':
        begin
          if not (Item.TypData is TTopazXTypeArrayData) then
            raise EArgumentException.Create(TopazMessage(tmSelectionRangesMustBeAnArray));
          Ranges := TTopazXTypeArrayData(Item.TypData);
          for J := 0 to Ranges.Size - 1 do begin
            Item := Ranges[J];
            if not Assigned(Item) or not (Item.TypData is TTopazXTypeArrayData) then
              raise EArgumentException.Create(
                  TopazMessage(tmEachSelectionRangeMustBeAPair));
            Range := TTopazXTypeArrayData(Item.TypData);
            if Range.Size <> 2 then
              raise EArgumentException.Create(
                  TopazMessage(tmEachSelectionRangeMustBeAPair));
            StartPos := CanvasOptionNumber(AVM, Range[0]);
            EndPos := CanvasOptionNumber(AVM, Range[1]);
            if (Frac(StartPos) <> 0) or (Frac(EndPos) <> 0) or (StartPos < 0) or
              (EndPos < StartPos) or (EndPos > TextLength) then
              raise EArgumentOutOfRangeException.Create(
                  TopazMessage(tmSelectionRangeMustBeWithinTheUTF));
            ABlock.Selection.Select(Trunc(StartPos), Trunc(EndPos));
          end;
        end;
    else
      raise EArgumentException.Create(TopazMessage(tmUnknownSelectionOption, [Key]));
    end;
  end;
end;

function Canvas_DrawRichText(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
  Cv: PGUICanvas;
  Parts: TTopazXTypeArrayData;
  Map: TTopazXTypeMapData;
  Text: ^TTopazUIElementText;
  Block: TTopazUIElementTextBlock;
  I, J: SizeInt;
  Key, S: UnicodeString;
  D: Double;
  B: Boolean;
  Obj: TTopazXObject;
  Decoration: TTopazXObject;
begin
  CvOf(AArguments, Cv);
  if not (AArguments[1].TypData is TTopazXTypeArrayData) then
    raise EArgumentException.Create(TopazMessage(tmDrawRichTextPartsMustBeAnArrayOf));
  VM := TTopazXVirtualMachine(AVM);
  Parts := TTopazXTypeArrayData(AArguments[1].TypData);
  Block.Init;
  SetLength(Block.Parts, Parts.Size);
  for I := 0 to Parts.Size - 1 do begin
    if not Assigned(Parts[I]) or not (Parts[I].TypData is TTopazXTypeMapData) then
      raise EArgumentException.Create(TopazMessage(tmEachRichTextPartMustBeA));
    Map := TTopazXTypeMapData(Parts[I].TypData);
    Text := @Block.Parts[I];
    Decoration := nil;
    for J := Low(Map.Entries) to High(Map.Entries) do begin
      if not Assigned(Map.Entries[J].Key) or not Assigned(Map.Entries[J].Value) then
        continue;
      if not ObjStr(VM, Map.Entries[J].Key, Key) then
        raise EArgumentException.Create(TopazMessage(tmRichTextKeysMustBeText));
      Key := CanvasLower(Key);
      Obj := Map.Entries[J].Value;
      case Key of
        'text':
          if not ObjStr(VM, Obj, Text^.Content) then
            raise EArgumentException.Create(TopazMessage(tmRichTextContentMustBeText));
        'font': Text^.Font := GUIFontData(Obj).Font;
        'decoration': Decoration := Obj;
        'outlinecolor': Text^.Outline.Color := CanvasOptionColor(VM, Obj);
        'outlinesize':
          begin
            Text^.Outline.Size := CanvasOptionNumber(VM, Obj);
            if Text^.Outline.Size < 0 then
              raise EArgumentOutOfRangeException.Create(
                  TopazMessage(tmOutlineSizeCannotBeNegative));
          end;
        'ruby':
          begin
            if not ObjStr(VM, Obj, Text^.Ruby.Content) then
              raise EArgumentException.Create(TopazMessage(tmRubyMustBeText));
          end;
        'rubyalign', 'rubyposition':
          begin
            if not ObjStr(VM, Obj, S) then
              raise EArgumentException.Create(TopazMessage(tmRubyOptionMustBeText));
            S := CanvasLower(S);
            if Key = 'rubyalign' then
              case S of
                'start': Text^.Ruby.Align := raStart;
                'center': Text^.Ruby.Align := raCenter;
                'space-between': Text^.Ruby.Align := raSpaceBetween;
                'space-around': Text^.Ruby.Align := raSpaceAround;
              else
                raise EArgumentException.Create(TopazMessage(tmInvalidRubyAlignment));
              end
            else
              case S of
                'over': Text^.Ruby.Position := rpOver;
                'under': Text^.Ruby.Position := rpUnder;
                'inter-character': Text^.Ruby.Position := rpInterCharacter;
              else
                raise EArgumentException.Create(TopazMessage(tmInvalidRubyPosition));
              end;
          end;
        'visible':
          if ObjBool(VM, Obj, B) then
            Text^.Visible := B
          else
            raise EArgumentException.Create(TopazMessage(tmRichTextVisibleMustBeBoolean));
        'color':
          if ObjDbl(VM, Obj, D) and not IsNan(D) and not IsInfinite(D) and
            (D >= 0) and (D <= High(LongWord)) and (Frac(D) = 0) then
            Text^.Color := TTopazUIColor(Round(D))
          else
            raise EArgumentException.Create(TopazMessage(tmInvalidRichTextColor));
        'align', 'valign', 'wrap', 'overflow':
          begin
            if not ObjStr(VM, Obj, S) then
              raise EArgumentException.Create(TopazMessage(tmRichTextOptionMustBeText));
            case Key of
              'align': Text^.HorizontalPosition := CanvasTextPosition(S, False);
              'valign': Text^.VerticalPosition := CanvasTextPosition(S, True);
              'overflow': begin
                if CanvasLower(S) = 'ellipsis' then
                  S := #$2026;
                Text^.Overflow := S;
              end;
              'wrap':
                case CanvasLower(S) of
                  'none': Text^.Wrap := twNone;
                  'stable': Text^.Wrap := twStable;
                  'balance': Text^.Wrap := twBalance;
                  'pretty': Text^.Wrap := twPretty;
                else
                  raise EArgumentException.Create(
                      TopazMessage(tmUnsupportedRichTextWrapping));
                end;
            end;
          end;
        'letterspacing', 'lineheight', 'indent', 'offsetx', 'offsety', 'angle':
          begin
            if not ObjDbl(VM, Obj, D) or IsNan(D) or IsInfinite(D) then
              raise EArgumentException.Create(TopazMessage(tmRichTextOptionMustBeAFinite));
            case Key of
              'letterspacing': Text^.LetterSpacing := D;
              'lineheight':
                begin
                  if D < 0 then
                    raise EArgumentOutOfRangeException.Create(
                        TopazMessage(tmLineHeightCannotBeNegative));
                  Text^.LineHeight := D;
                end;
              'indent': Text^.Indent := D;
              'offsetx': Text^.Offset.X := D;
              'offsety': Text^.Offset.Y := D;
              'angle': Text^.Angle := D;
            end;
          end;
      else
        raise EArgumentException.Create(TopazMessage(tmUnknownRichTextOption, [Key]));
      end;
    end;
    if Assigned(Decoration) then
      CanvasParseDecoration(VM, Decoration, Text^);
  end;
  CanvasParseSelection(VM, AArguments[6], Block);
  for I := 0 to High(Block.Parts) do
    ApplyOwnFont(Cv, Block.Parts[I].Font);
  Cv^.DrawText(Block, TTopazUIRect.Bounds(AD(AArguments, 2), AD(AArguments, 3),
    AD(AArguments, 4), AD(AArguments, 5)));
  Result := True;
end;

function Canvas_DrawImage(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Canvas: PGUICanvas;
  Image: TTopazUIGraphic;
begin
  Result := CvOf(AArguments, Canvas);
  Image := GUIImageOf(AArguments[1]);

  if Image = nil then
    raise EInvalidOperation.Create(TopazMessage(tmGraphicIsNotLoaded));

  Image.DrawOn(Canvas,
    TTopazUIRect.Bounds(AD(AArguments, 2), AD(AArguments, 3), AD(AArguments, 4), AD(AArguments, 5)),
    AD(AArguments, 6));
end;

function Canvas_DrawGrayImage(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Canvas: PGUICanvas;
  Image: TTopazUIGraphic;
begin
  Result := CvOf(AArguments, Canvas);
  Image := GUIImageOf(AArguments[1]);

  if Image = nil then
    raise EInvalidOperation.Create(TopazMessage(tmGraphicIsNotLoaded));

  Image.DrawOn(Canvas,
    TTopazUIRect.Bounds(AD(AArguments, 2), AD(AArguments, 3), AD(AArguments, 4), AD(AArguments, 5)),
    AD(AArguments, 6), True);
end;

function Canvas_GetWidth(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  CvOf(AArguments, Cv);
  AResult := TTopazXObject(NewDouble(AVM, Cv^.Width));
end;

function Canvas_GetPixelRatio(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  CvOf(AArguments, Cv);
  AResult := TTopazXObject(NewDouble(AVM, Cv^.PixelRatio));
end;

function Canvas_GetHeight(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Cv: PGUICanvas;
begin
  Result := True;
  CvOf(AArguments, Cv);
  AResult := TTopazXObject(NewDouble(AVM, Cv^.Height));
end;

function Canvas_IntersectsDirty(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Cv: PGUICanvas;
  Intersects: Boolean;
begin
  CvOf(AArguments, Cv);
  Intersects := not Cv^.HasDirtyRect or Cv^.DirtyRect.Intersects(CvRect(AArguments));
  AResult := TTopazXObject(AVM.CreateObjectBoolean(Intersects));
  Result := True;
end;

{ TTopazXTypeGUICanvas }

constructor TTopazXTypeGUICanvas.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;

  FVM := AVM;
  FCustomName := 'CANVAS';
end;

procedure TTopazXTypeGUICanvas.Setup;
var
  D, C, S: TTopazXType;
begin
  inherited Setup;

  D := VM.BasicTypeByKind(okDouble);
  C := VM.Modules[TopazGUIHashModule].Types[TopazGUIHashColor];
  S := VM.BasicTypeByKind(okUnicodeString);

  Fields.AddField(TTopazXTypeComponentField.Create('DATA', VM.BasicTypeByKind(okPointer), False, nil, nil),
    False);
  NativeProperty(VM, Self, 'WIDTH', D, @Canvas_GetWidth, nil);
  NativeProperty(VM, Self, 'PIXELRATIO', D, @Canvas_GetPixelRatio, nil);
  NativeProperty(VM, Self, 'HEIGHT', D, @Canvas_GetHeight, nil);
  NativeMethod(Self, 'INTERSECTSDIRTY', @Canvas_IntersectsDirty,
    VM.BasicTypeByKind(okBoolean), ['X', 'Y', 'W', 'H'], [D, D, D, D]);
  NativeMethod(Self, 'DRAWIMAGE', @Canvas_DrawImage, nil,
    ['IMAGE', 'X', 'Y', 'WIDTH', 'HEIGHT', 'OPACITY'],
    [TTopazXType(VM.Modules[TopazGUIHashModule].Types[Hash('GRAPHIC')]), D, D, D, D, D]);

  NativeMethod(Self, 'DRAWGRAYIMAGE', @Canvas_DrawGrayImage, nil,
    ['IMAGE', 'X', 'Y', 'WIDTH', 'HEIGHT', 'OPACITY'],
    [TTopazXType(VM.Modules[TopazGUIHashModule].Types[Hash('GRAPHIC')]), D, D, D, D, D]);

  NativeMethod(Self, 'SAVE', @Canvas_Save, nil, [], []);
  NativeMethod(Self, 'RESTORE', @Canvas_Restore, nil, [], []);
  NativeMethod(Self, 'TRANSLATE', @Canvas_Translate, nil, ['X', 'Y'], [D, D]);
  NativeMethod(Self, 'SCALE', @Canvas_Scale, nil, ['X', 'Y'], [D, D]);
  NativeMethod(Self, 'ROTATE', @Canvas_Rotate, nil, ['RADIANS'], [D]);
  NativeMethod(Self, 'SETOPACITY', @Canvas_SetOpacity, nil, ['OPACITY'], [D]);
  NativeMethod(Self, 'SETSHADOW', @Canvas_SetShadow, nil, ['COLOR', 'BLUR', 'OFFSETX', 'OFFSETY'],
    [C, D, D, D]);
  NativeMethod(Self, 'CLEARSHADOW', @Canvas_ClearShadow, nil, [], []);
  NativeMethod(Self, 'CLIPRECT', @Canvas_ClipRect, nil, ['X', 'Y', 'W', 'H', 'RADIUS'], [D, D, D, D, D], 1);
  NativeMethod(Self, 'FILLRECT', @Canvas_FillRect, nil, ['X', 'Y', 'W', 'H', 'COLOR', 'RADIUS'],
    [D, D, D, D, C, D], 1);
  NativeMethod(Self, 'STROKERECT', @Canvas_StrokeRect, nil, ['X', 'Y', 'W', 'H', 'COLOR', 'WIDTH', 'RADIUS'],
    [D, D, D, D, C, D, D], 2);
  NativeMethod(Self, 'FILLGRADIENT', @Canvas_FillGradient, nil, ['X', 'Y', 'W', 'H', 'ANGLE', 'FROM', 'TO',
    'RADIUS'], [D, D, D, D, D, C, C, D], 1);
  NativeMethod(Self, 'FILLELLIPSE', @Canvas_FillEllipse, nil, ['X', 'Y', 'W', 'H', 'COLOR'], [D, D, D, D, C]);
  NativeMethod(Self, 'STROKEELLIPSE', @Canvas_StrokeEllipse, nil, ['X', 'Y', 'W', 'H', 'COLOR', 'WIDTH'],
    [D, D, D, D, C, D], 1);
  NativeMethod(Self, 'DRAWLINE', @Canvas_DrawLine, nil, ['X1', 'Y1', 'X2', 'Y2', 'COLOR', 'WIDTH'],
    [D, D, D, D, C, D], 1);
  NativeMethod(Self, 'BEGINPATH', @Canvas_BeginPath, nil, [], []);
  NativeMethod(Self, 'MOVETO', @Canvas_MoveTo, nil, ['X', 'Y'], [D, D]);
  NativeMethod(Self, 'LINETO', @Canvas_LineTo, nil, ['X', 'Y'], [D, D]);
  NativeMethod(Self, 'QUADTO', @Canvas_QuadTo, nil, ['CX', 'CY', 'X', 'Y'], [D, D, D, D]);
  NativeMethod(Self, 'CURVETO', @Canvas_CurveTo, nil, ['C1X', 'C1Y', 'C2X', 'C2Y', 'X', 'Y'],
    [D, D, D, D, D, D]);
  NativeMethod(Self, 'ARCTO', @Canvas_ArcTo, nil, ['CX', 'CY', 'RADIUS', 'START', 'END'], [D, D, D, D, D]);
  NativeMethod(Self, 'CLOSEPATH', @Canvas_ClosePath, nil, [], []);
  NativeMethod(Self, 'CLIPPATH', @Canvas_ClipPath, nil, [], []);
  NativeMethod(Self, 'FILLPATH', @Canvas_FillPath, nil, ['COLOR'], [C]);
  NativeMethod(Self, 'STROKEPATH', @Canvas_StrokePath, nil, ['COLOR', 'WIDTH'], [C, D], 1);
  NativeMethod(Self, 'DRAWTEXT', @Canvas_DrawText, nil,
    ['TEXT', 'X', 'Y', 'W', 'H', 'COLOR', 'SIZE', 'ALIGN', 'VALIGN', 'FONT'],
    [S, D, D, D, D, C, D, S, S,
      TTopazXType(VM.Modules[TopazGUIHashModule].Types[Hash('FONT')])], 4);
  NativeMethod(Self, 'MEASUREWORDS', @Canvas_MeasureWords,
    TTopazXType(VM.GetGlobalType(Hash('ARRAY(INTEGER)'))),
    ['TEXT', 'FONT'],
    [S, TTopazXType(VM.Modules[TopazGUIHashModule].Types[Hash('FONT')])]);
  NativeMethod(Self, 'MEASURERUN', @Canvas_MeasureRun, VM.BasicTypeByKind(okDouble),
    ['TEXT', 'FONT'],
    [S, TTopazXType(VM.Modules[TopazGUIHashModule].Types[Hash('FONT')])]);
  NativeMethod(Self, 'MEASURETEXTSIZE', @Canvas_MeasureTextSize,
    TTopazXType(VM.GetType(TopazGUIHashModule, Hash('GUITEXTSIZE'))),
    ['TEXT', 'FONT', 'MAXWIDTH'],
    [S, TTopazXType(VM.Modules[TopazGUIHashModule].Types[Hash('FONT')]), D], 1);
  NativeMethod(Self, 'DRAWBOX', @Canvas_DrawBox, nil, ['X', 'Y', 'W', 'H', 'STYLE'],
    [D, D, D, D, TTopazXType(VM.GetGlobalType(TopazGUIHashPropertyMap))]);
  NativeMethod(Self, 'DRAWRICHTEXT', @Canvas_DrawRichText, nil,
    ['PARTS', 'X', 'Y', 'W', 'H', 'SELECTION'],
    [VM.BasicTypeByKind(okAuto), D, D, D, D, TTopazXType(VM.GetGlobalType(TopazGUIHashPropertyMap))], 1);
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

function ElOf(AObj: TTopazXObject): PTopazUIElement;
var
  RootIdx: SizeInt;
begin
  Result := nil;
  if Assigned(AObj) and Assigned(AObj.Data) then begin
    if (AObj.Typ is TTopazXTypeComponent) then begin
      RootIdx := TTopazXTypeComponent(AObj.Typ).Fields.GetFieldIndex(TopazGUIHashRoot);
      if RootIdx >= 0 then
        exit(ElOf(PTopazXObject(AObj.Data)[RootIdx]));
    end;
    Result := PTopazUIElement(PTopazXObject(AObj.Data)[0].Data);
  end;
  if not Assigned(Result) then
    raise Exception.Create(
        TopazMessage(tmUIElementArgumentIsNotAnInitialized, [IfThen(Assigned(AObj), UnicodeString(AObj.Typ.Name), 'nil')]));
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
    Root^.ParentWindow^.RequestLayout(AEl);
end;

procedure ElRefresh(AEl: PTopazUIElement; ALayout: Boolean = True);
begin
  if Assigned(AEl^.Window) and (AEl^.Window^.ElementUpdateDepth > 0) then
    exit;
  if ALayout then
    ElWindowLayout(AEl);
  AEl^.Invalidate;
end;

procedure ElFlushLayout(AEl: PTopazUIElement);
begin
  if Assigned(AEl^.Window) then
    AEl^.Window^.FlushLayout;
end;

procedure ElModelRefresh(AEl: PTopazUIElement);
begin
  ElRefresh(AEl, not (AEl^.Properties.Control in [ckListView, ckTreeView]));
end;

procedure ElSetCursor(AEl: PTopazUIElement; const AName: UnicodeString;
  AImage: TTopazUIGraphic);
begin
  with AEl^.Properties do begin
    {$ifdef Windows}
    if CursorHandle <> 0 then
      DestroyCursor(HCURSOR(CursorHandle));
    {$endif}
    CursorHandle := 0;
    if AImage <> nil then
      AImage.AddReference;
    if CursorImage <> nil then
      CursorImage.ReleaseReference;
    CursorImage := AImage;
    Cursor := TopazLowerCase(AName);
  end;
end;

{ "left top right bottom" as written for OpaqueInsets. }
function GUIInsets(const AText: UnicodeString): TTopazUIRect;
var
  Parts: TStringList;
  V: array[0..3] of Integer;
  I: Integer;
begin
  FillChar(V, SizeOf(V), 0);
  Parts := TStringList.Create;
  try
    Parts.Delimiter := ' ';
    Parts.DelimitedText := String(AText);
    for I := 0 to 3 do
      if I < Parts.Count then
        V[I] := StrToIntDef(Parts[I], 0);
  finally
    Parts.Free;
  end;
  Result := TTopazUIRect.Create(V[0], V[1], V[2], V[3]);
end;

function ElPaintOnlyKey(const AKey: UnicodeString): Boolean;
begin
  case AKey of
    'name', 'enabled', 'focusable', 'custompaint', 'opaqueinsets', 'nativehidden', 'replayonresize', 'checked', 'password',
    'value', 'min', 'max', 'step', 'placeholder', 'group', 'scrollbarcolor',
    'zindex', 'opacity', 'background', 'bordercolor', 'gradient', 'color',
    'cursor', 'cursorhotx', 'cursorhoty', 'draggable', 'dragdata', 'hittransparent',
    'hint', 'textalign', 'charcase', 'imageposition', 'readonly', 'digitsonly', 'icononly', 'indeterminate', 'vertical', 'inverted', 'snaptoticks', 'textonleft', 'showgrid', 'hideheader', 'wrapvalue', 'maxlength', 'tickcount', 'rowheight', 'decimals',
    'linestyle', 'imagefit', 'ontext', 'offtext', 'roundedends', 'squareshape', 'edgetop', 'edgeright', 'edgebottom', 'edgeleft', 'innerframewidth', 'innerframeinset', 'dashlength', 'gaplength', 'insetstart', 'insetend', 'trackwidth', 'trackheight', 'edgecolor', 'innerframecolor', 'oncolor', 'offcolor', 'thumbcolor', 'offthumbcolor', 'trackframecolor', 'verticalalign', 'ellipsis', 'outlinecolor', 'outlinesize', 'underline', 'strikethrough', 'horizontalalign':
      Result := True;
  else
    Result := False;
  end;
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
begin
  Result := AObj.TargetType.Kind;
end;

function EnumToKebab(const AName: UnicodeString): UnicodeString;
var
  I: SizeInt;
begin
  Result := '';
  for I := 1 to Length(AName) do begin
    if (AName[I] >= 'A') and (AName[I] <= 'Z') then begin
      if I > 1 then
        Result += '-';
      Result += System.WideChar(Ord(AName[I]) + 32);
    end else
      Result += AName[I];
  end;
end;

function ObjStr(AVM: TTopazXVirtualMachine; AObj: TTopazXObject; out AValue: UnicodeString): Boolean;
var
  C: TTopazXObject;
  EnumName: UnicodeString;
begin
  if (AObj.Typ.WithoutAlias is TTopazXTypeEnum) and
     TTopazXTypeEnum(AObj.Typ.WithoutAlias).NameOfValue(TTopazXTypeEnum(AObj.Typ.WithoutAlias).AsValue(AObj),
     EnumName) then begin
    AValue := EnumToKebab(EnumName);
    exit(True);
  end;
  if Assigned(AObj.Data) and (AObj.TargetType.Kind = okUnicodeString) then begin
    AValue := UnicodeString(AObj.Data);
    exit(True);
  end;
  C := CastObj(AVM, AObj, okUnicodeString);
  Result := Assigned(C);
  if Result then
    AValue := UnicodeString(C.Data);
end;

function IsStringKind(AKind: TTopazObjectKind): Boolean; inline;
begin
  Result := AKind in [okUnicodeString, okAnsiString, okWideString, okRawByteString];
end;

function GUIAPP_SetTranslations(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  MapObject: TTopazXObject;
  Map: TTopazXTypeMapData;
  Items: TTopazUITranslations;
  I, Count: SizeInt;
begin
  try
    MapObject := AArguments[2];
    if not Assigned(MapObject) or not (MapObject.TypData is TTopazXTypeMapData) then
      raise EArgumentException.Create(TopazMessage(tmTranslationsMustBeADictionary));

    Map := TTopazXTypeMapData(MapObject.TypData);
    SetLength(Items, Map.Length);
    Count := 0;

    for I := Low(Map.Entries) to High(Map.Entries) do begin
      if not Assigned(Map.Entries[I].Key) then
        continue;
      if not Assigned(Map.Entries[I].Value) or
        not IsStringKind(Map.Entries[I].Key.TargetType.Kind) or
        not (IsStringKind(Map.Entries[I].Value.TargetType.Kind) or
          (Map.Entries[I].Value.TargetType.Kind in [okChar, okWideChar])) then
        raise EArgumentException.Create(
            TopazMessage(tmTranslationDictionaryKeysAndValuesMustBe));
      if not ObjStr(TTopazXVirtualMachine(AVM), Map.Entries[I].Key, Items[Count].Key) or
        not ObjStr(TTopazXVirtualMachine(AVM), Map.Entries[I].Value, Items[Count].Text) then
        raise EArgumentException.Create(
            TopazMessage(tmCannotConvertTranslationDictionaryEntryToText));
      Inc(Count);
    end;

    SetLength(Items, Count);
    TopazApplication^.SetTranslations(UnicodeString(AArguments[1].Data), Items);
  except
    on E: EArgumentException do
      raise ETopazRuntimeError.Create(recFunctionCall,
        ['Application.SetTranslations', E.ClassName, E.Message]);
  end;
  Result := True;
end;

function ObjDbl(AVM: TTopazXVirtualMachine; AObj: TTopazXObject; out AValue: Double): Boolean;
var
  C: TTopazXObject;
begin
  if Assigned(AObj) and Assigned(AObj.Data) then
    case AObj.TargetType.Kind of
      okDouble: begin
        AValue := PDouble(AObj.Data)^;
        exit(True);
        end;
      okLongInt: begin
        AValue := PLongInt(AObj.Data)^;
        exit(True);
        end;
      okLongWord: begin
        AValue := PLongWord(AObj.Data)^;
        exit(True);
        end;
      okInt64: begin
        AValue := PInt64(AObj.Data)^;
        exit(True);
        end;
    end;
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
  if not (Length(Words) in [1, 2, 4]) then
    exit;

  for I := 0 to High(Words) do
    if not ParseNumber(Words[I], V[I]) then
      exit;

  case Length(Words) of
    1: APart := TTopazUIBoxPart.Create(Round(V[0]));
    2: APart := TTopazUIBoxPart.Create(Round(V[1]), Round(V[0]));
  else
    APart := TTopazUIBoxPart.Create(Round(V[3]), Round(V[0]), Round(V[1]), Round(V[2]));
  end;

  Result := True;
end;

procedure SetScrollbarColors(AVM: TTopazXVirtualMachine;
  var AStyle: TTopazUIScrollbarStyle; AObject: TTopazXObject);
var
  S: UnicodeString;
  Colors: TTopazXTypeArrayData;
  Values: array[0..1] of TTopazUIColor;
  I: Integer;
  D: Double;
begin
  if IsStringKind(InnerKind(AObject)) and ObjStr(AVM, AObject, S) and
    (LowerCase(Trim(S)) = 'auto') then begin
    AStyle.AutoColor := True;
    exit;
  end;
  if InnerKind(AObject) <> okArray then
    raise EArgumentException.Create(TopazMessage(tmScrollbarColorExpectsAutoOrThumbTrack));
  Colors := TTopazXTypeArrayData(AObject.TypData);
  if Colors.Size <> 2 then
    raise EArgumentException.Create(
        TopazMessage(tmScrollbarColorRequiresExactlyTwoGUIColorValues));
  for I := 0 to 1 do begin
    if not (InnerKind(Colors[I]) in [okByte, okWord, okLongWord, okQWord,
      okShortInt, okSmallInt, okLongInt, okInt64, okSingle, okDouble, okCurrency]) or
      not ObjDbl(AVM, Colors[I], D) or IsNan(D) or IsInfinite(D) or
      (D < 0) or (D > High(LongWord)) or (Frac(D) <> 0) then
        raise EArgumentException.Create(TopazMessage(tmScrollbarColorsMustBeUnsigned32Bit));
    Values[I] := TTopazUIColor(Round(D));
  end;
  AStyle.AutoColor := False;
  AStyle.ThumbColor := Values[0];
  AStyle.TrackColor := Values[1];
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
  HasTextColor, HasFontSize, NeedUpdate, NeedLayout, NeedScroll: Boolean;
  TextColor: TTopazUIColor;
  FontSize: Double;
  NewImage: Pointer;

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
  NeedLayout := False;
  NeedScroll := False;

  for I := Low(AMap.Entries) to High(AMap.Entries) do begin
    if not Assigned(AMap.Entries[I].Key) or not Assigned(AMap.Entries[I].Value) then
      continue;

    Obj := AMap.Entries[I].Value;
    Key := StringReplace(TopazLowerCase(UnicodeString(AMap.Entries[I].Key.Data)), '-', '', [rfReplaceAll]);
    if (Key = 'scrollx') or (Key = 'scrolly') then
      NeedScroll := True
    else if not ElPaintOnlyKey(Key) then
      NeedLayout := True;

    with AEl^.Properties.Style do
      case Key of
        'text': if ObjStr(AVM, Obj, S) then
          AEl^.SetText(S);
        'name': if ObjStr(AVM, Obj, S) then
          AEl^.Name := S;
        'visible': if ObjBool(AVM, Obj, B) then
          AEl^.Properties.Visible := B;
        'enabled': if ObjBool(AVM, Obj, B) then begin
          AEl^.Properties.Enabled := B;
          NeedUpdate := True;
          end;
        'focusable': if ObjBool(AVM, Obj, B) then
          AEl^.Properties.Focusable := B;
        'custompaint': if ObjBool(AVM, Obj, B) then
          AEl^.Properties.CustomPaint := B;
        'opaqueinsets': if ObjStr(AVM, Obj, S) then
          AEl^.Properties.OpaqueInsets := GUIInsets(S);
        'replayonresize': if ObjBool(AVM, Obj, B) then
          AEl^.Properties.ReplayOnResize := B;
        'nativehidden': if ObjBool(AVM, Obj, B) then begin
          AEl^.Properties.NativeHidden := B;
          NeedUpdate := True;
          NeedLayout := True;
        end;
        'ownsurface': if ObjBool(AVM, Obj, B) then begin
          AEl^.Properties.OwnSurface := B;
          NeedUpdate := True;
        end;
        'ownframe': if ObjBool(AVM, Obj, B) then begin
          AEl^.Properties.OwnFrame := B;
          NeedUpdate := True;
        end;
        'ownfontname': if ObjStr(AVM, Obj, S) then begin
          AEl^.Properties.OwnFontName := S;
          NeedUpdate := True;
        end;
        'ownfontsize': if ObjDbl(AVM, Obj, D) and not IsNan(D) and not IsInfinite(D) and (D >= 0) then begin
          AEl^.Properties.OwnFontSize := D;
          NeedUpdate := True;
        end;
        'ownfontweight': if ObjDbl(AVM, Obj, D) and not IsNan(D) and (D >= 0) and (D <= 1000) then begin
          AEl^.Properties.OwnFontWeight := Round(D);
          NeedUpdate := True;
        end;
        'ownfontitalic': if ObjBool(AVM, Obj, B) then begin
          AEl^.Properties.OwnFontItalic := B;
          NeedUpdate := True;
        end;
        'ownradius': if ObjBool(AVM, Obj, B) then begin
          AEl^.Properties.OwnRadius := B;
          NeedUpdate := True;
        end;
        'draggable': if ObjBool(AVM, Obj, B) then
          AEl^.Properties.Draggable := B;
        'hittransparent': if ObjBool(AVM, Obj, B) then
          AEl^.Properties.HitTransparent := B;
        'colorscheme': if ObjStr(AVM, Obj, S) then begin
          case S of
            'light': AEl^.Properties.ColorScheme := 1;
            'dark': AEl^.Properties.ColorScheme := 2;
          else
            AEl^.Properties.ColorScheme := 0;
          end;
          NeedUpdate := True;
        end;
        'hint': if ObjStr(AVM, Obj, S) then begin
          AEl^.Properties.Options.Hint := S;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'textalign': if ObjStr(AVM, Obj, S) then begin
          AEl^.Properties.Options.TextAlign := S;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'charcase': if ObjStr(AVM, Obj, S) then begin
          AEl^.Properties.Options.CharCase := S;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'imageposition': if ObjStr(AVM, Obj, S) then begin
          AEl^.Properties.Options.ImagePosition := S;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'readonly': if ObjBool(AVM, Obj, B) then begin
          AEl^.Properties.Options.ReadOnly := B;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'digitsonly': if ObjBool(AVM, Obj, B) then begin
          AEl^.Properties.Options.DigitsOnly := B;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'icononly': if ObjBool(AVM, Obj, B) then begin
          AEl^.Properties.Options.IconOnly := B;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'indeterminate': if ObjBool(AVM, Obj, B) then begin
          AEl^.Properties.Options.Indeterminate := B;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'vertical': if ObjBool(AVM, Obj, B) then begin
          AEl^.Properties.Options.Vertical := B;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'inverted': if ObjBool(AVM, Obj, B) then begin
          AEl^.Properties.Options.Inverted := B;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'snaptoticks': if ObjBool(AVM, Obj, B) then begin
          AEl^.Properties.Options.SnapToTicks := B;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'textonleft': if ObjBool(AVM, Obj, B) then begin
          AEl^.Properties.Options.TextOnLeft := B;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'showgrid': if ObjBool(AVM, Obj, B) then begin
          AEl^.Properties.Options.ShowGrid := B;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'hideheader': if ObjBool(AVM, Obj, B) then begin
          AEl^.Properties.Options.HideHeader := B;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'wrapvalue': if ObjBool(AVM, Obj, B) then begin
          AEl^.Properties.Options.WrapValue := B;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'maxlength': if ObjDbl(AVM, Obj, D) and not IsNan(D) and not IsInfinite(D) then begin
          AEl^.Properties.Options.MaxLength := Round(Math.Max(-1, Math.Min(100000, D)));
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'tickcount': if ObjDbl(AVM, Obj, D) and not IsNan(D) and not IsInfinite(D) then begin
          AEl^.Properties.Options.TickCount := Round(Math.Max(-1, Math.Min(100000, D)));
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'rowheight': if ObjDbl(AVM, Obj, D) and not IsNan(D) and not IsInfinite(D) then begin
          AEl^.Properties.Options.RowHeight := Round(Math.Max(-1, Math.Min(100000, D)));
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'decimals': if ObjDbl(AVM, Obj, D) and not IsNan(D) and not IsInfinite(D) then begin
          AEl^.Properties.Options.Decimals := Round(Math.Max(-1, Math.Min(100000, D)));
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'fontfamily': if ObjStr(AVM, Obj, S) then begin
          if Length(AEl^.Properties.Text.Parts) = 0 then
            AEl^.SetText('');
          for J := 0 to High(AEl^.Properties.Text.Parts) do
            AEl^.Properties.Text.Parts[J].Font.Name := S;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
          NeedLayout := True;
        end;
        'bold': if ObjBool(AVM, Obj, B) then begin
          if Length(AEl^.Properties.Text.Parts) = 0 then
            AEl^.SetText('');
          for J := 0 to High(AEl^.Properties.Text.Parts) do
            if B then
              AEl^.Properties.Text.Parts[J].Font.Weight := 700
            else
              AEl^.Properties.Text.Parts[J].Font.Weight := 400;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
          NeedLayout := True;
        end;
        'italic': if ObjBool(AVM, Obj, B) then begin
          if Length(AEl^.Properties.Text.Parts) = 0 then
            AEl^.SetText('');
          for J := 0 to High(AEl^.Properties.Text.Parts) do
            if B then
              AEl^.Properties.Text.Parts[J].Font.Style := fsItalic
            else
              AEl^.Properties.Text.Parts[J].Font.Style := fsNormal;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
          NeedLayout := True;
        end;
        'linestyle': if ObjStr(AVM, Obj, S) then begin
          AEl^.Properties.Options.LineStyle := S;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'imagefit': if ObjStr(AVM, Obj, S) then begin
          AEl^.Properties.Options.ImageFit := S;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'ontext': if ObjStr(AVM, Obj, S) then begin
          AEl^.Properties.Options.OnText := S;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'offtext': if ObjStr(AVM, Obj, S) then begin
          AEl^.Properties.Options.OffText := S;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'roundedends': if ObjBool(AVM, Obj, B) then begin
          AEl^.Properties.Options.RoundedEnds := B;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'squareshape': if ObjBool(AVM, Obj, B) then begin
          AEl^.Properties.Options.SquareShape := B;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'edgetop': if ObjDbl(AVM, Obj, D) and not IsNan(D) and not IsInfinite(D) then begin
          AEl^.Properties.Options.EdgeTop := Math.Max(0, Math.Min(10000, D));
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'edgeright': if ObjDbl(AVM, Obj, D) and not IsNan(D) and not IsInfinite(D) then begin
          AEl^.Properties.Options.EdgeRight := Math.Max(0, Math.Min(10000, D));
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'edgebottom': if ObjDbl(AVM, Obj, D) and not IsNan(D) and not IsInfinite(D) then begin
          AEl^.Properties.Options.EdgeBottom := Math.Max(0, Math.Min(10000, D));
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'edgeleft': if ObjDbl(AVM, Obj, D) and not IsNan(D) and not IsInfinite(D) then begin
          AEl^.Properties.Options.EdgeLeft := Math.Max(0, Math.Min(10000, D));
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'innerframewidth': if ObjDbl(AVM, Obj, D) and not IsNan(D) and not IsInfinite(D) then begin
          AEl^.Properties.Options.InnerFrameWidth := Math.Max(0, Math.Min(10000, D));
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'innerframeinset': if ObjDbl(AVM, Obj, D) and not IsNan(D) and not IsInfinite(D) then begin
          AEl^.Properties.Options.InnerFrameInset := Math.Max(0, Math.Min(10000, D));
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'dashlength': if ObjDbl(AVM, Obj, D) and not IsNan(D) and not IsInfinite(D) then begin
          AEl^.Properties.Options.DashLength := Math.Max(0, Math.Min(10000, D));
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'gaplength': if ObjDbl(AVM, Obj, D) and not IsNan(D) and not IsInfinite(D) then begin
          AEl^.Properties.Options.GapLength := Math.Max(0, Math.Min(10000, D));
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'insetstart': if ObjDbl(AVM, Obj, D) and not IsNan(D) and not IsInfinite(D) then begin
          AEl^.Properties.Options.InsetStart := Math.Max(0, Math.Min(10000, D));
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'insetend': if ObjDbl(AVM, Obj, D) and not IsNan(D) and not IsInfinite(D) then begin
          AEl^.Properties.Options.InsetEnd := Math.Max(0, Math.Min(10000, D));
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'trackwidth': if ObjDbl(AVM, Obj, D) and not IsNan(D) and not IsInfinite(D) then begin
          AEl^.Properties.Options.TrackWidth := Math.Max(0, Math.Min(10000, D));
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'trackheight': if ObjDbl(AVM, Obj, D) and not IsNan(D) and not IsInfinite(D) then begin
          AEl^.Properties.Options.TrackHeight := Math.Max(0, Math.Min(10000, D));
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'edgecolor': if ObjDbl(AVM, Obj, D) and (D >= 0) and (D <= High(LongWord)) then begin
          AEl^.Properties.Options.EdgeColor := TTopazUIColor(Round(D));
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'innerframecolor': if ObjDbl(AVM, Obj, D) and (D >= 0) and (D <= High(LongWord)) then begin
          AEl^.Properties.Options.InnerFrameColor := TTopazUIColor(Round(D));
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'oncolor': if ObjDbl(AVM, Obj, D) and (D >= 0) and (D <= High(LongWord)) then begin
          AEl^.Properties.Options.OnColor := TTopazUIColor(Round(D));
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'offcolor': if ObjDbl(AVM, Obj, D) and (D >= 0) and (D <= High(LongWord)) then begin
          AEl^.Properties.Options.OffColor := TTopazUIColor(Round(D));
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'thumbcolor': if ObjDbl(AVM, Obj, D) and (D >= 0) and (D <= High(LongWord)) then begin
          AEl^.Properties.Options.ThumbColor := TTopazUIColor(Round(D));
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'offthumbcolor': if ObjDbl(AVM, Obj, D) and (D >= 0) and (D <= High(LongWord)) then begin
          AEl^.Properties.Options.OffThumbColor := TTopazUIColor(Round(D));
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'trackframecolor': if ObjDbl(AVM, Obj, D) and (D >= 0) and (D <= High(LongWord)) then begin
          AEl^.Properties.Options.TrackFrameColor := TTopazUIColor(Round(D));
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'verticalalign': if ObjStr(AVM, Obj, S) then begin
          if Length(AEl^.Properties.Text.Parts) = 0 then
            AEl^.SetText('');
          for J := 0 to High(AEl^.Properties.Text.Parts) do
            with AEl^.Properties.Text.Parts[J] do begin
              if S = 'center' then
                VerticalPosition := tpCenter
              else if S = 'bottom' then
                VerticalPosition := tpEnd
              else
                VerticalPosition := tpStart;
            end;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'wordwrap': if ObjBool(AVM, Obj, B) then begin
          if Length(AEl^.Properties.Text.Parts) = 0 then
            AEl^.SetText('');
          for J := 0 to High(AEl^.Properties.Text.Parts) do
            with AEl^.Properties.Text.Parts[J] do begin
              if B then
                Wrap := twStable
              else
                Wrap := twNone;
            end;
          NeedLayout := True;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'ellipsis': if ObjBool(AVM, Obj, B) then begin
          if Length(AEl^.Properties.Text.Parts) = 0 then
            AEl^.SetText('');
          for J := 0 to High(AEl^.Properties.Text.Parts) do
            with AEl^.Properties.Text.Parts[J] do begin
              if B then
                Overflow := #$2026
              else
                Overflow := '';
            end;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'letterspacing': if ObjDbl(AVM, Obj, D) and not IsNan(D) and not IsInfinite(D) then begin
          if Length(AEl^.Properties.Text.Parts) = 0 then
            AEl^.SetText('');
          for J := 0 to High(AEl^.Properties.Text.Parts) do
            with AEl^.Properties.Text.Parts[J] do begin
              LetterSpacing := Math.Max(-20, Math.Min(100, D));
            end;
          NeedLayout := True;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'lineheight': if ObjDbl(AVM, Obj, D) and not IsNan(D) and not IsInfinite(D) then begin
          if Length(AEl^.Properties.Text.Parts) = 0 then
            AEl^.SetText('');
          for J := 0 to High(AEl^.Properties.Text.Parts) do
            with AEl^.Properties.Text.Parts[J] do begin
              LineHeight := Math.Max(0, Math.Min(1000, D));
            end;
          NeedLayout := True;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'outlinecolor': if ObjDbl(AVM, Obj, D) and (D >= 0) and (D <= High(LongWord)) then begin
          if Length(AEl^.Properties.Text.Parts) = 0 then
            AEl^.SetText('');
          for J := 0 to High(AEl^.Properties.Text.Parts) do
            with AEl^.Properties.Text.Parts[J] do begin
              Outline.Color := TTopazUIColor(Round(D));
            end;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'outlinesize': if ObjDbl(AVM, Obj, D) and not IsNan(D) and not IsInfinite(D) then begin
          if Length(AEl^.Properties.Text.Parts) = 0 then
            AEl^.SetText('');
          for J := 0 to High(AEl^.Properties.Text.Parts) do
            with AEl^.Properties.Text.Parts[J] do begin
              Outline.Size := Math.Max(0, Math.Min(20, D));
            end;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'underline': if ObjBool(AVM, Obj, B) then begin
          AEl^.Properties.Options.Underline := B;
          TopazUIApplyDecorations(AEl);
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'strikethrough': if ObjBool(AVM, Obj, B) then begin
          AEl^.Properties.Options.Strikethrough := B;
          TopazUIApplyDecorations(AEl);
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'horizontalalign': if ObjStr(AVM, Obj, S) then begin
          if Length(AEl^.Properties.Text.Parts) = 0 then
            AEl^.SetText('');
          for J := 0 to High(AEl^.Properties.Text.Parts) do
            with AEl^.Properties.Text.Parts[J] do begin
              if S = 'center' then
                HorizontalPosition := tpCenter
              else if S = 'right' then
                HorizontalPosition := tpEnd
              else if S = 'justify' then
                HorizontalPosition := tpJustify
              else
                HorizontalPosition := tpStart;
            end;
          AEl^.Properties.Options.Active := True;
          NeedUpdate := True;
        end;
        'dragdata': if ObjStr(AVM, Obj, S) then
          AEl^.Properties.DragData := S;
        'cursor':
          if ObjStr(AVM, Obj, S) then
            ElSetCursor(AEl, S, nil)
          else if Obj.TypData is TTopazGUIImageData then
            ElSetCursor(AEl, '', GUIImageOf(Obj));
        'cursorhotx':
          if ObjDbl(AVM, Obj, D) then begin
            AEl^.Properties.CursorHotX := Round(D);
            ElSetCursor(AEl, AEl^.Properties.Cursor, AEl^.Properties.CursorImage);
          end;
        'cursorhoty':
          if ObjDbl(AVM, Obj, D) then begin
            AEl^.Properties.CursorHotY := Round(D);
            ElSetCursor(AEl, AEl^.Properties.Cursor, AEl^.Properties.CursorImage);
          end;
        'checked': if ObjBool(AVM, Obj, B) then begin
          AEl^.Properties.Checked := B;
          NeedUpdate := True;
          end;
        'multiline': if ObjBool(AVM, Obj, B) then
          AEl^.Properties.Multiline := B;
        'password': if ObjBool(AVM, Obj, B) then
          AEl^.Properties.Password := B;
        'ownerdraw': if ObjBool(AVM, Obj, B) then
          AEl^.Properties.OwnerDraw := B;
        'value': if ObjDbl(AVM, Obj, D) then begin
          AEl^.Properties.Value := D;
          NeedUpdate := True;
          end;
        'min': if ObjDbl(AVM, Obj, D) then begin
          AEl^.Properties.Min := D;
          NeedUpdate := True;
          end;
        'max': if ObjDbl(AVM, Obj, D) then begin
          AEl^.Properties.Max := D;
          NeedUpdate := True;
          end;
        'step': if ObjDbl(AVM, Obj, D) then begin
          if IsNan(D) or IsInfinite(D) or (D <= 0) then
            raise EArgumentException.Create(
                TopazMessage(tmStepMustBeAPositiveFiniteNumber));
          AEl^.Properties.Step := D;
          NeedUpdate := True;
        end;
        'selectedindex': if ObjDbl(AVM, Obj, D) then begin
          AEl^.Properties.SelectedIndex := Round(D);
          NeedUpdate := True;
          end;
        'placeholder': if ObjStr(AVM, Obj, S) then
          AEl^.Properties.Placeholder := S;
        'group': if ObjStr(AVM, Obj, S) then
          AEl^.Properties.Group := S;
        'scrollx': if ObjDbl(AVM, Obj, D) then begin
          AEl^.Properties.ScrollAnimating := False;
          AEl^.Properties.ScrollX := D;
        end;
        'scrolly': if ObjDbl(AVM, Obj, D) then begin
          AEl^.Properties.ScrollAnimating := False;
          AEl^.Properties.ScrollY := D;
        end;
        'scrollbars': if ObjBool(AVM, Obj, B) then
          AEl^.Properties.ScrollBars := B;
        'scrollbarwidth': begin
          if Str then begin
            case S of
              'auto': Scrollbar.Width := swAuto;
              'thin': Scrollbar.Width := swThin;
              'none': Scrollbar.Width := swNone;
            else
              if not ParseLength(S, L) or (L.Kind <> lkPx) or
                IsNan(L.Value) or IsInfinite(L.Value) or (L.Value < 0) then
                raise EArgumentException.Create(
                  TopazMessage(tmScrollbarWidthExpectsAutoThinNoneOr));
              Scrollbar.Width := swPixels;
              Scrollbar.Pixels := L.Value;
            end;
          end else begin
            if not ObjDbl(AVM, Obj, D) or IsNan(D) or IsInfinite(D) or (D < 0) then
              raise EArgumentException.Create(
                TopazMessage(tmScrollbarWidthExpectsAutoThinNoneOr));
            Scrollbar.Width := swPixels;
            Scrollbar.Pixels := D;
          end;
          NeedUpdate := True;
        end;
        'scrollbarcolor': begin
          SetScrollbarColors(AVM, Scrollbar, Obj);
          NeedUpdate := True;
        end;
        'nativeborder': if ObjBool(AVM, Obj, B) then begin
          AEl^.Properties.NativeBorder := B;
          NeedUpdate := True;
        end;
        'image': if ObjStr(AVM, Obj, S) then begin
          NewImage := nil;
          if S <> '' then
            NewImage := TopazUILoadImage(S);
          if AEl^.Properties.OwnsImage then
            TopazUIFreeImage(AEl^.Properties.Image);
          if AEl^.Properties.Graphic <> nil then
            AEl^.Properties.Graphic.ReleaseReference;
          AEl^.Properties.Graphic := nil;
          AEl^.Properties.Image := NewImage;
          AEl^.Properties.OwnsImage := NewImage <> nil;
        end;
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
        'width': if Len then
          Width := L;
        'height': if Len then
          Height := L;
        'minwidth': if Len then
          MinWidth := L;
        'minheight': if Len then
          MinHeight := L;
        'maxwidth': if Len then
          MaxWidth := L;
        'maxheight': if Len then
          MaxHeight := L;
        'left': if Len then
          Left := L;
        'top': if Len then
          Top := L;
        'right': if Len then
          Right := L;
        'bottom': if Len then
          Bottom := L;
        'flexbasis': if Len then
          FlexBasis := L;
        'borderbox': if ObjBool(AVM, Obj, B) then
          BorderBox := B;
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
              if Key = 'alignitems' then
                AlignItems := TTopazUIAlign(J)
              else
                AlignSelf := TTopazUIAlign(J);
          end;
        'flexgrow': if ObjDbl(AVM, Obj, D) then
          FlexGrow := D;
        'flexshrink': if ObjDbl(AVM, Obj, D) then
          FlexShrink := D;
        'gap': if ObjDbl(AVM, Obj, D) then begin
          ColumnGap := D;
          RowGap := D;
          end;
        'columngap': if ObjDbl(AVM, Obj, D) then
          ColumnGap := D;
        'rowgap': if ObjDbl(AVM, Obj, D) then
          RowGap := D;
        'gridcolumns': if ObjStr(AVM, Obj, S) and ParseLengths(S, Ls) then
          GridColumns := Ls;
        'gridrows': if ObjStr(AVM, Obj, S) and ParseLengths(S, Ls) then
          GridRows := Ls;
        'gridcolumn': if ObjDbl(AVM, Obj, D) then
          GridColumn := Round(D);
        'gridrow': if ObjDbl(AVM, Obj, D) then
          GridRow := Round(D);
        'columnspan': if ObjDbl(AVM, Obj, D) then
          GridColumnSpan := Round(D);
        'rowspan': if ObjDbl(AVM, Obj, D) then
          GridRowSpan := Round(D);
        'overflow':
          if Str then
            case S of
              'visible': Overflow := ovVisible;
              'hidden': Overflow := ovHidden;
              'scroll': Overflow := ovScroll;
            end;
        'zindex': if ObjDbl(AVM, Obj, D) then
          ZIndex := Round(D);
        'opacity': if ObjDbl(AVM, Obj, D) then
          Opacity := D;
        'background': if ObjDbl(AVM, Obj, D) then
          Shape.Fill.SetSolid(TTopazUIColor(Round(D)));
        'bordercolor': if ObjDbl(AVM, Obj, D) then
          Shape.BorderColor := TTopazUIColor(Round(D));
        'borderwidth': if ObjDbl(AVM, Obj, D) then
          Shape.BorderWidth := D;
        'radius': if ObjDbl(AVM, Obj, D) then
          Shape.Radius := D;
        'shadowcolor': if ObjDbl(AVM, Obj, D) then
          ShadowColor := TTopazUIColor(Round(D));
        'shadowblur': if ObjDbl(AVM, Obj, D) then
          ShadowBlur := D;
        'shadowx': if ObjDbl(AVM, Obj, D) then
          ShadowX := D;
        'shadowy': if ObjDbl(AVM, Obj, D) then
          ShadowY := D;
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
          if ObjStr(AVM, Obj, S) and ParseBox(S, Part) then
            AEl^.Base.Box.Padding := Part
          else if ObjDbl(AVM, Obj, D) then
            AEl^.Base.Box.Padding := TTopazUIBoxPart.Create(Round(D));
        'margin':
          if ObjStr(AVM, Obj, S) and ParseBox(S, Part) then
            AEl^.Base.Box.Margins := Part
          else if ObjDbl(AVM, Obj, D) then
            AEl^.Base.Box.Margins := TTopazUIBoxPart.Create(Round(D));
        'paddingleft':
          if ObjDbl(AVM, Obj, D) then
            AEl^.Base.Box.Padding.Left := Round(D);
        'marginleft':
          if ObjDbl(AVM, Obj, D) then
            AEl^.Base.Box.Margins.Left := Round(D);
        'paddingtop':
          if ObjDbl(AVM, Obj, D) then
            AEl^.Base.Box.Padding.Top := Round(D);
        'margintop':
          if ObjDbl(AVM, Obj, D) then
            AEl^.Base.Box.Margins.Top := Round(D);
        'paddingright':
          if ObjDbl(AVM, Obj, D) then
            AEl^.Base.Box.Padding.Right := Round(D);
        'marginright':
          if ObjDbl(AVM, Obj, D) then
            AEl^.Base.Box.Margins.Right := Round(D);
        'paddingbottom':
          if ObjDbl(AVM, Obj, D) then
            AEl^.Base.Box.Padding.Bottom := Round(D);
        'marginbottom':
          if ObjDbl(AVM, Obj, D) then
            AEl^.Base.Box.Margins.Bottom := Round(D);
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

  if (HasTextColor or HasFontSize) and (AEl^.Properties.Control = ckTextbox) and
    (Length(AEl^.Properties.Text.Parts) = 0) then
    AEl^.SetText('');

  for J := 0 to High(AEl^.Properties.Text.Parts) do begin
    if HasTextColor then
      AEl^.Properties.Text.Parts[J].Color := TextColor;
    if HasFontSize then
      AEl^.Properties.Text.Parts[J].Font.Size := FontSize;
  end;

  if (AEl^.Properties.Control = ckSwitch) and AEl^.Properties.Options.Active then
    TopazUIForceDrawn(AEl);

  if NeedScroll and not NeedLayout then begin
    if AEl^.ApplyScroll then
      exit;
    NeedLayout := True;
  end;

  if NeedLayout then
    ElWindowLayout(AEl);
  AEl^.Invalidate;
end;

function GUIElement_AddChild(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ElOf(AArguments[0])^.AddChild(ElOf(AArguments[1]));
  AArguments[0].AddChild(AArguments[1]);
  ElRefresh(ElOf(AArguments[0]));
end;

procedure GUIReleaseHandlers(AElement: PTopazUIElement);
var
  I: SizeInt;
begin
  TopazUIStopElementAnimations(AElement);
  for I := 0 to High(AElement^.Children) do
    GUIReleaseHandlers(AElement^.Children[I]);
  AElement^.Base.Handlers.Clear;
end;

function GUIElement_Dispose(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Element, Parent: PTopazUIElement;
begin
  Result := True;
  Element := ElOf(AArguments[0]);
  if Element^.ParentType = eptElement then begin
    Parent := Element^.ParentElement;
    Parent^.RemoveChild(Element, False);
    ElRefresh(Parent);
  end else if Element^.ParentType = eptWindow then
    Element^.ParentWindow^.RemoveElement(Element, False);
  GUIReleaseHandlers(Element);
end;

function GUIWindow_Dispose(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Wnd: PTopazUIWindow;
begin
  Result := True;
  Wnd := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data);
  if not Assigned(Wnd) then
    exit;
  SetSlot(AArguments[0], 0, nil);
  Wnd^.Hide;
  TopazApplication^.RemoveWindow(Wnd);
  TTopazXVirtualMachine(AVM).GC.RemoveRoot(AArguments[0]);
end;

function GUIElement_RemoveChild(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ElOf(AArguments[0])^.RemoveChild(ElOf(AArguments[1]), False);
  AArguments[0].RemoveChild(AArguments[1]);
  ElRefresh(ElOf(AArguments[0]));
end;

function GUIElement_AddTab(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  El: PTopazUIElement;
begin
  Result := True;
  El := ElOf(AArguments[0]);
  if El^.Properties.Control <> ckTabView then
    exit;

  SetLength(El^.Properties.Items, Length(El^.Properties.Items) + 1);
  El^.Properties.Items[High(El^.Properties.Items)] := UnicodeString(AArguments[1].Data);
  El^.AddChild(ElOf(AArguments[2]));
  AArguments[0].AddChild(AArguments[2]);
  ElRefresh(El);
end;

function GUIElement_RemoveTab(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  El, Page: PTopazUIElement;
  I: SizeInt;
begin
  Result := True;
  El := ElOf(AArguments[0]);
  Page := ElOf(AArguments[1]);
  if El^.Properties.Control <> ckTabView then
    exit;

  for I := 0 to High(El^.Children) do
    if El^.Children[I] = Page then begin
      El^.RemoveChild(Page, False);
      AArguments[0].RemoveChild(AArguments[1]);
      if I <= High(El^.Properties.Items) then
        Delete(El^.Properties.Items, I, 1);
      if El^.Properties.SelectedIndex >= Length(El^.Properties.Items) then
        El^.Properties.SelectedIndex := Length(El^.Properties.Items) - 1;
      if El^.Properties.SelectedIndex < 0 then
        El^.Properties.SelectedIndex := 0;
      break;
    end;

  ElRefresh(El);
end;

function GUIElement_Fire(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  El: PTopazUIElement;
  Ev: TTopazUIEvent;
  T: TTopazUIEventType;
  O: TPointF;
  Name: UnicodeString;
begin
  Result := True;
  El := ElOf(AArguments[0]);
  Name := TopazLowerCase(UnicodeString(AArguments[1].Data));

  for T := Low(TTopazUIEventType) to High(TTopazUIEventType) do
    if TopazUIEventName(T) = Name then begin
      Ev := TTopazUIEvent.Create(T, El);
      ElFlushLayout(El);
      O := El^.AbsoluteOrigin;
      Ev.LocalPosition.X := PInt64(AArguments[2].Data)^ + Round(O.X);
      Ev.LocalPosition.Y := PInt64(AArguments[3].Data)^ + Round(O.Y);
      Ev.GlobalPosition := Ev.LocalPosition;
      if T = uieTouch then begin
        { A fired touch simulates one finger that touches down at the point. }
        SetLength(Ev.Touches, 1);
        Ev.Touches[0].&Type := ettBegin;
        Ev.Touches[0].ScreenOrigin := Ev.GlobalPosition;
        Ev.Touches[0].Radius := TPointF.Create(1, 1);
      end;
      AResult := TTopazXObject(AVM.CreateObjectBoolean(El^.Dispatch(@Ev)));
      exit;
    end;

  raise Exception.Create(TopazMessage(tmUnknownEventName, [Name]));
end;

function GUIElement_Focus(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ElOf(AArguments[0])^.Focus;
end;

function GUIElement_RequestAnimationFrame(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  El: PTopazUIElement;
begin
  El := ElOf(AArguments[0]);
  El^.Properties.FrameRequested := True;
  if Assigned(El^.Window) then begin
    if (Length(AArguments) > 1) and Assigned(AArguments[1]) and (PInt64(AArguments[1].Data)^ > 16) then
      El^.Window^.RequestDelayedFrame(PInt64(AArguments[1].Data)^)
    else
      El^.Window^.RequestAnimationFrame;
  end;
  Result := True;
end;

function ElAnimateImpl(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject; AHasFrom: Boolean): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  El: PTopazUIElement;
  Key, EasingText, DirText: UnicodeString;
  EasingObject: TTopazXObject;
  EasingOwner: TTopazGUIEasing;
  Base: SizeInt;
  FromVal, ToVal, Duration, Delay: Double;
  Loops: Int64;
  Easing: TTopazUIAnimationCubicBezier;
  Direction: TTopazUIAnimationDirection;
  Probe: Double;
begin
  Result := True;
  El := ElOf(AArguments[0]);
  Key := StringReplace(TopazLowerCase(UnicodeString(AArguments[1].Data)), '-', '', [rfReplaceAll]);

  Base := 2;
  FromVal := 0;
  if AHasFrom then begin
    if not ObjDbl(VM, AArguments[Base], FromVal) then
      raise EArgumentException.Create(TopazMessage(tmAnimationStartValueMustBeANumber));
    Inc(Base);
  end;
  if not ObjDbl(VM, AArguments[Base], ToVal) or not ObjDbl(VM, AArguments[Base + 1], Duration) or
    not ObjDbl(VM, AArguments[Base + 3], Delay) then
    raise EArgumentException.Create(TopazMessage(tmAnimationValuesMustBeNumbers));
  EasingObject := AArguments[Base + 2];
  EasingText := '';
  Loops := PInt64(AArguments[Base + 4].Data)^;
  DirText := TopazLowerCase(Trim(UnicodeString(AArguments[Base + 5].Data)));

  if IsNan(ToVal) or IsInfinite(ToVal) or IsNan(Duration) or IsNan(Delay) or IsNan(FromVal) then
    raise EArgumentException.Create(TopazMessage(tmAnimationValuesMustBeFiniteNumbers));
  if not IsFunctionObject(EasingObject) then begin
    if Assigned(EasingObject) and IsStringKind(InnerKind(EasingObject)) then
      ObjStr(VM, EasingObject, EasingText);
    if not TopazUIParseEasing(EasingText, Easing) then
      raise EArgumentException.Create(TopazMessage(tmUnknownEasing, [EasingText]));
  end;

  case DirText of
    '', 'normal': Direction := adNormal;
    'reverse': Direction := adReverse;
    'alternate': Direction := adAlternate;
    'alternate-reverse', 'alternatereverse': Direction := adAlternateReverse;
  else
    raise EArgumentException.Create(TopazMessage(tmUnknownAnimationDirection, [DirText]));
  end;

  if Loops = 0 then
    Loops := 1
  else if Loops < 0 then
    Loops := ANIM_INFINITE_LOOPS;

  if not TopazUIAnimatableGet(El, Key, Probe) then begin
    if not AHasFrom then
      raise EArgumentException.Create(
        TopazMessage(tmPropertyCannotBeAnimatedOrHasNo, [Key]));
    case Key of
      'width', 'height', 'minwidth', 'minheight', 'maxwidth', 'maxheight',
      'left', 'top', 'right', 'bottom', 'fontsize', 'color': ;
    else
      raise EArgumentException.Create(TopazMessage(tmPropertyCannotBeAnimated, [Key]));
    end;
  end;

  EasingOwner := nil;
  if IsFunctionObject(EasingObject) then begin
    EasingOwner := MakeGUIEasing(VM, EasingObject, AArguments[0]);
    Easing := TTopazUIAnimationCubicBezier.FromFunction(@EasingOwner.Evaluate);
  end;

  AResult := TTopazXObject(AVM.CreateObjectBoolean(
    TopazApplication^.Animations.AnimateElement(El, Key, AHasFrom, FromVal, ToVal,
      Math.Max(0.0, Duration) / 1000, Math.Max(0.0, Delay) / 1000, Easing, Integer(Loops), Direction,
      EasingOwner)));
end;

function GUIElement_Animate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := ElAnimateImpl(AVM, AArguments, AResult, False);
end;

function GUIElement_AnimateFrom(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := ElAnimateImpl(AVM, AArguments, AResult, True);
end;

function GUIElement_StopAnimation(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TopazApplication^.Animations.StopElement(ElOf(AArguments[0]),
    StringReplace(TopazLowerCase(UnicodeString(AArguments[1].Data)), '-', '', [rfReplaceAll]));
end;

function GUIElement_IsAnimating(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(AVM.CreateObjectBoolean(
    TopazApplication^.Animations.IsElementAnimating(ElOf(AArguments[0]),
      StringReplace(TopazLowerCase(UnicodeString(AArguments[1].Data)), '-', '', [rfReplaceAll]))));
end;

function GUIElement_Invalidate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ElOf(AArguments[0])^.Invalidate;
end;

function GUIElement_InvalidateArea(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
begin
  ElOf(AArguments[0])^.InvalidateArea(AD(AArguments, 1), AD(AArguments, 2),
    AD(AArguments, 3), AD(AArguments, 4));
  Result := True;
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

function GUIElement_Retrieve(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  El: PTopazUIElement;
  VM: TTopazXVirtualMachine absolute AVM;
  Colors: TTopazXObjectArray;
  ColorArrayType: TTopazXType;
begin
  Result := True;
  El := ElOf(AArguments[0]);

  with El^.Properties do
    case StringReplace(TopazLowerCase(UnicodeString(AArguments[1].Data)), '-', '', [rfReplaceAll]) of
      'text':
        AResult := NewText(AVM, El^.GetText);
      'name':
        AResult := NewText(AVM, El^.Name);
      'visible':
        AResult := TTopazXObject(AVM.CreateObjectBoolean(Visible));
      'scrollbars':
        AResult := TTopazXObject(AVM.CreateObjectBoolean(ScrollBars));
      'scrollx':
        AResult := TTopazXObject(NewDouble(AVM, ScrollX));
      'scrolly':
        AResult := TTopazXObject(NewDouble(AVM, ScrollY));
      'scrollbarwidth':
        case Style.Scrollbar.Width of
          swAuto: AResult := NewText(AVM, 'auto');
          swThin: AResult := NewText(AVM, 'thin');
          swNone: AResult := NewText(AVM, 'none');
        else
          AResult := TTopazXObject(NewDouble(AVM, Style.Scrollbar.Pixels));
        end;
      'scrollbarcolor':
        if Style.Scrollbar.AutoColor then
          AResult := TTopazXObject(AVM.CreateObjectUnicode('auto'))
        else begin
          VM.AddArrayType('GUISCROLLBARCOLORS', TopazGUIHashColor, TopazGUIHashModule);
          ColorArrayType := TTopazXType(VM.GetType(TopazGUIHashModule, Hash('GUISCROLLBARCOLORS')));
          AResult := TTopazXObject.New(VM, ColorArrayType);
          VM.GC.AddRoot(AResult);
          try
            SetLength(Colors, 2);
            Colors[0] := TTopazXObject(NewInteger(AVM, Style.Scrollbar.ThumbColor));
            AResult.AddChild(Colors[0]);
            Colors[1] := TTopazXObject(NewInteger(AVM, Style.Scrollbar.TrackColor));
            AResult.AddChild(Colors[1]);
            TTopazXTypeArray(ColorArrayType).SetObjectItems(AResult, Colors);
          finally
            VM.GC.RemoveRoot(AResult);
          end;
        end;
      'platform':
        AResult := TTopazXObject(NewText(AVM, 
          {$if defined(Windows)}'windows'{$elseif defined(Darwin)}'macos'{$else}'linux'{$endif}));
      'nativeborder':
        AResult := TTopazXObject(AVM.CreateObjectBoolean(NativeBorder));
      'enabled':
        AResult := TTopazXObject(AVM.CreateObjectBoolean(Enabled));
      'focusable':
        AResult := TTopazXObject(AVM.CreateObjectBoolean(Focusable));
      'custompaint':
        AResult := TTopazXObject(AVM.CreateObjectBoolean(CustomPaint));
      'ownfontname':
        AResult := NewText(AVM, OwnFontName);
      'ownfontsize':
        AResult := TTopazXObject(NewDouble(AVM, OwnFontSize));
      'ownfontweight':
        AResult := TTopazXObject(NewDouble(AVM, OwnFontWeight));
      'ownfontitalic':
        AResult := TTopazXObject(AVM.CreateObjectBoolean(OwnFontItalic));
      'checked':
        AResult := TTopazXObject(AVM.CreateObjectBoolean(Checked));
      'multiline':
        AResult := TTopazXObject(AVM.CreateObjectBoolean(Multiline));
      'password':
        AResult := TTopazXObject(AVM.CreateObjectBoolean(Password));
      'ownerdraw':
        AResult := TTopazXObject(AVM.CreateObjectBoolean(OwnerDraw));
      'value':
        AResult := TTopazXObject(NewDouble(AVM, Value));
      'min':
        AResult := TTopazXObject(NewDouble(AVM, Min));
      'max':
        AResult := TTopazXObject(NewDouble(AVM, Max));
      'step':
        AResult := TTopazXObject(NewDouble(AVM, Step));
      'selectedindex':
        AResult := TTopazXObject(NewInteger(AVM, SelectedIndex));
      'placeholder':
        AResult := NewText(AVM, Placeholder);
      'group':
        AResult := NewText(AVM, Group);
      'cursor':
        AResult := NewText(AVM, Cursor);
      'background':
        if Style.Shape.Fill.Kind = bkSolid then
          AResult := TTopazXObject(NewInteger(AVM, Int64(Style.Shape.Fill.Color)))
        else
          AResult := TTopazXObject(NewInteger(AVM, 0));
      'bordercolor':
        AResult := TTopazXObject(NewInteger(AVM, Int64(Style.Shape.BorderColor)));
      'borderwidth':
        AResult := TTopazXObject(NewDouble(AVM, Style.Shape.BorderWidth));
      'radius':
        AResult := TTopazXObject(NewDouble(AVM, Style.Shape.Radius));
      'shadowcolor':
        AResult := TTopazXObject(NewInteger(AVM, Int64(Style.ShadowColor)));
      'shadowblur':
        AResult := TTopazXObject(NewDouble(AVM, Style.ShadowBlur));
      'shadowx':
        AResult := TTopazXObject(NewDouble(AVM, Style.ShadowX));
      'shadowy':
        AResult := TTopazXObject(NewDouble(AVM, Style.ShadowY));
      'gradient':
        if (Style.Shape.Fill.Kind = bkGradient) and (Style.Shape.Fill.StopCount >= 2) then
          AResult := NewText(AVM, UnicodeString(FloatToStr(Style.Shape.Fill.Angle, DefaultFormatSettings)) + ' ' +
            UnicodeString(IntToStr(Int64(Style.Shape.Fill.Gradient[0].Color))) + ' ' +
            UnicodeString(IntToStr(Int64(Style.Shape.Fill.Gradient[Style.Shape.Fill.StopCount - 1].Color))))
        else
          AResult := NewText(AVM, '');
      'flexgrow':
        AResult := TTopazXObject(NewDouble(AVM, Style.FlexGrow));
      'flexshrink':
        AResult := TTopazXObject(NewDouble(AVM, Style.FlexShrink));
      'flexbasis':
        AResult := TTopazXObject(NewDouble(AVM, Style.FlexBasis.Value));
      'paddingleft':
        AResult := TTopazXObject(NewDouble(AVM, El^.Base.Box.Padding.Left));
      'marginleft':
        AResult := TTopazXObject(NewDouble(AVM, El^.Base.Box.Margins.Left));
      'paddingtop':
        AResult := TTopazXObject(NewDouble(AVM, El^.Base.Box.Padding.Top));
      'margintop':
        AResult := TTopazXObject(NewDouble(AVM, El^.Base.Box.Margins.Top));
      'paddingright':
        AResult := TTopazXObject(NewDouble(AVM, El^.Base.Box.Padding.Right));
      'marginright':
        AResult := TTopazXObject(NewDouble(AVM, El^.Base.Box.Margins.Right));
      'paddingbottom':
        AResult := TTopazXObject(NewDouble(AVM, El^.Base.Box.Padding.Bottom));
      'marginbottom':
        AResult := TTopazXObject(NewDouble(AVM, El^.Base.Box.Margins.Bottom));
      'gap':
        AResult := TTopazXObject(NewDouble(AVM, Style.RowGap));
      'flexdirection':
        case Style.FlexDirection of
          fdRowReverse: AResult := NewText(AVM, 'row-reverse');
          fdColumn: AResult := NewText(AVM, 'column');
          fdColumnReverse: AResult := NewText(AVM, 'column-reverse');
        else
          AResult := NewText(AVM, 'row');
        end;
      'flexwrap':
        if Style.FlexWrap = fwWrap then
          AResult := NewText(AVM, 'wrap')
        else
          AResult := NewText(AVM, 'nowrap');
      'justifycontent':
        case Style.JustifyContent of
          jcEnd: AResult := NewText(AVM, 'end');
          jcCenter: AResult := NewText(AVM, 'center');
          jcSpaceBetween: AResult := NewText(AVM, 'space-between');
          jcSpaceAround: AResult := NewText(AVM, 'space-around');
          jcSpaceEvenly: AResult := NewText(AVM, 'space-evenly');
        else
          AResult := NewText(AVM, 'start');
        end;
      'alignitems':
        case Style.AlignItems of
          alStart: AResult := NewText(AVM, 'start');
          alEnd: AResult := NewText(AVM, 'end');
          alCenter: AResult := NewText(AVM, 'center');
          alStretch: AResult := NewText(AVM, 'stretch');
        else
          AResult := NewText(AVM, 'auto');
        end;
      'padding':
        AResult := TTopazXObject(NewDouble(AVM, El^.Base.Box.Padding.Left));
      'overflow':
        case Style.Overflow of
          ovHidden: AResult := NewText(AVM, 'hidden');
          ovScroll: AResult := NewText(AVM, 'scroll');
        else
          AResult := NewText(AVM, 'visible');
        end;
      'alignself':
        case Style.AlignSelf of
          alStart: AResult := NewText(AVM, 'start');
          alEnd: AResult := NewText(AVM, 'end');
          alCenter: AResult := NewText(AVM, 'center');
          alStretch: AResult := NewText(AVM, 'stretch');
        else
          AResult := NewText(AVM, 'auto');
        end;
      'hittransparent':
        AResult := TTopazXObject(AVM.CreateObjectBoolean(HitTransparent));
      'opacity':
        AResult := TTopazXObject(NewDouble(AVM, Style.Opacity));
      'zindex':
        AResult := TTopazXObject(NewInteger(AVM, Style.ZIndex));
      'gridcolumn':
        AResult := TTopazXObject(NewInteger(AVM, Style.GridColumn));
      'gridrow':
        AResult := TTopazXObject(NewInteger(AVM, Style.GridRow));
      'columnspan':
        AResult := TTopazXObject(NewInteger(AVM, Style.GridColumnSpan));
      'rowspan':
        AResult := TTopazXObject(NewInteger(AVM, Style.GridRowSpan));
      'minwidth':
        AResult := TTopazXObject(NewDouble(AVM, Style.MinWidth.Value));
      'minheight':
        AResult := TTopazXObject(NewDouble(AVM, Style.MinHeight.Value));
      'maxwidth':
        AResult := TTopazXObject(NewDouble(AVM, Style.MaxWidth.Value));
      'maxheight':
        AResult := TTopazXObject(NewDouble(AVM, Style.MaxHeight.Value));
      'margin':
        AResult := TTopazXObject(NewDouble(AVM, El^.Base.Box.Margins.Left));
      'draggable':
        AResult := TTopazXObject(AVM.CreateObjectBoolean(Draggable));
      'dragdata':
        AResult := NewText(AVM, DragData);
      'width': begin
        ElFlushLayout(El);
        AResult := TTopazXObject(NewInteger(AVM, El^.Base.Box.Width));
      end;
      'height': begin
        ElFlushLayout(El);
        AResult := TTopazXObject(NewInteger(AVM, El^.Base.Box.Height));
      end;
      'absolutex': begin
        ElFlushLayout(El);
        AResult := TTopazXObject(NewDouble(AVM, El^.AbsoluteOrigin.X));
      end;
      'absolutey': begin
        ElFlushLayout(El);
        AResult := TTopazXObject(NewDouble(AVM, El^.AbsoluteOrigin.Y));
      end;
      'contentwidth': begin
        ElFlushLayout(El);
        AResult := TTopazXObject(NewDouble(AVM, ContentWidth));
      end;
      'contentheight': begin
        ElFlushLayout(El);
        AResult := TTopazXObject(NewDouble(AVM, ContentHeight));
      end;
    else
      raise ETopazRuntimeError.Create(recInvalidOperation, []);
    end;
end;

function GUIElement_GetText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := NewText(AVM, ElOf(AArguments[0])^.GetText);
end;

function GUIControlModel(AObject: TTopazXObject; AKind: TTopazUIControlKind): TTopazUIControlModel;
var
  E: PTopazUIElement;
begin
  E := ElOf(AObject);
  if (E^.Properties.Control <> AKind) or not Assigned(E^.Properties.Model) then
    raise EArgumentException.Create(TopazMessage(tmThisOperationIsNotSupportedByThis));

  Result := E^.Properties.Model;
end;

function GUIModel_AddColumn(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  M: TTopazUIControlModel;
  C: TTopazUIColumn;
  Width: Int64;
  I: SizeInt;
begin
  M := GUIControlModel(AArguments[0], ckListView);
  Width := Int64(AArguments[2].Data^);

  if (Width <= 0) or (Width > High(Integer)) then
    raise EArgumentException.Create(TopazMessage(tmColumnWidthMustBePositive));

  C.Width := Width;
  C.Text := UnicodeString(AArguments[1].Data);
  C.ID := M.AllocateID;
  Insert(C, M.Columns, Length(M.Columns));

  for I := 0 to High(M.Rows) do
    SetLength(M.Rows[I].Cells, Length(M.Columns));

  ElModelRefresh(ElOf(AArguments[0]));
  AResult := TTopazXObject(NewInteger(AVM, C.ID));
  Result := True;
end;

function GUIModel_AddGroup(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  M: TTopazUIControlModel;
  G: TTopazUIGroup;
begin
  M := GUIControlModel(AArguments[0], ckListView);
  G.ID := M.AllocateID;
  G.Text := UnicodeString(AArguments[1].Data);
  Insert(G, M.Groups, Length(M.Groups));
  ElModelRefresh(ElOf(AArguments[0]));
  AResult := TTopazXObject(NewInteger(AVM, G.ID));
  Result := True;
end;

function GUIModel_AddRow(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  M: TTopazUIControlModel;
  R: TTopazUIRow;
  A: TTopazXTypeArrayData;
  I: SizeInt;
  Found: Boolean;
begin
  M := GUIControlModel(AArguments[0], ckListView);
  R.GroupID := Int64(AArguments[2].Data^);

  if Length(M.Columns) = 0 then
    raise EArgumentException.Create(TopazMessage(tmAddAtLeastOneColumnBeforeAdding));

  Found := R.GroupID = 0;

  for I := 0 to High(M.Groups) do
    Found := Found or (M.Groups[I].ID = R.GroupID);

  if not Found then
    raise EArgumentException.Create(TopazMessage(tmUnknownListViewGroupID));

  A := TTopazXTypeArrayData(AArguments[1].TypData);

  if A.Size <> Length(M.Columns) then
    raise EArgumentException.Create(TopazMessage(tmRowCellCountMustMatchTheColumn));

  SetLength(R.Cells, A.Size);

  for I := 0 to A.Size - 1 do
    R.Cells[I] := UnicodeString(A[I].Data);

  R.ID := M.AllocateID;
  R.Image := nil;
  Insert(R, M.Rows, Length(M.Rows));
  ElModelRefresh(ElOf(AArguments[0]));
  AResult := TTopazXObject(NewInteger(AVM, R.ID));
  Result := True;
end;

function GUIModel_AddNode(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  M: TTopazUIControlModel;
  N: TTopazUINode;
  I: SizeInt;
  Found: Boolean;
begin
  M := GUIControlModel(AArguments[0], ckTreeView);
  N.ParentID := Int64(AArguments[1].Data^);
  Found := N.ParentID = 0;

  for I := 0 to High(M.Nodes) do
    Found := Found or (M.Nodes[I].ID = N.ParentID);

  if not Found then
    raise EArgumentException.Create(TopazMessage(tmUnknownTreeParentID));

  N.Text := UnicodeString(AArguments[2].Data);
  N.Expanded := True;
  N.Image := nil;
  N.ID := M.AllocateID;
  Insert(N, M.Nodes, Length(M.Nodes));
  ElModelRefresh(ElOf(AArguments[0]));
  AResult := TTopazXObject(NewInteger(AVM, N.ID));
  Result := True;
end;

function GUIModel_AddPanel(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  M: TTopazUIControlModel;
  P: TTopazUIColumn;
  Width: Int64;
begin
  M := GUIControlModel(AArguments[0], ckStatusBar);
  if Length(M.Columns) >= 256 then
    raise EArgumentException.Create(TopazMessage(tmAStatusBarSupportsAtMost256));

  P.Text := UnicodeString(AArguments[1].Data);
  Width := Int64(AArguments[2].Data^);

  if (Width <= 0) or (Width > High(Integer)) then
    raise EArgumentException.Create(TopazMessage(tmStatusPanelWidthMustBePositive));

  P.Width := Width;
  P.ID := M.AllocateID;
  Insert(P, M.Columns, Length(M.Columns));
  ElModelRefresh(ElOf(AArguments[0]));
  AResult := TTopazXObject(NewInteger(AVM, P.ID));
  Result := True;
end;

function GUIModel_Remove(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  E: PTopazUIElement;
  M: TTopazUIControlModel;
  ID: Int64;
  Kind: UnicodeString;
  I, J: SizeInt;
  Found: Boolean;

  procedure RemoveNode(AID: Int64);
  var
    K: SizeInt;
    ChildID: Int64;
  begin
    K := 0;
    while K < Length(M.Nodes) do
      if M.Nodes[K].ParentID = AID then begin
        ChildID := M.Nodes[K].ID;
        RemoveNode(ChildID);
      end else
        Inc(K);
    for K := 0 to High(M.Nodes) do
      if M.Nodes[K].ID = AID then begin
        if M.Nodes[K].Image <> nil then
          M.Nodes[K].Image.ReleaseReference;
        Delete(M.Nodes, K, 1);
        break;
      end;
  end;

begin
  E := ElOf(AArguments[0]);
  M := E^.Properties.Model;

  if M = nil then
    raise EArgumentException.Create(TopazMessage(tmThisControlHasNoModel));

  Kind := TopazLowerCase(UnicodeString(AArguments[1].Data));
  ID := Int64(AArguments[2].Data^);
  Found := False;

  if (Kind = 'column') or (Kind = 'panel') then
    for I := 0 to High(M.Columns) do
      if M.Columns[I].ID = ID then begin
        if (E^.Properties.Control = ckListView) and
          (Length(M.Columns) = 1) and (Length(M.Rows) > 0) then
            raise EInvalidOperation.Create(
                TopazMessage(tmRemoveAllRowsBeforeRemovingTheLast));

        Delete(M.Columns, I, 1);

        if E^.Properties.Control = ckListView then
          for J := 0 to High(M.Rows) do
            Delete(M.Rows[J].Cells, I, 1);

        Found := True;
        break;
      end;

  if Kind = 'group' then
    for I := 0 to High(M.Groups) do
      if M.Groups[I].ID = ID then begin
        Delete(M.Groups, I, 1);

        for J := 0 to High(M.Rows) do
          if M.Rows[J].GroupID = ID then
            M.Rows[J].GroupID := 0;

        Found := True;
        break;
      end;

  if Kind = 'row' then
    for I := 0 to High(M.Rows) do
      if M.Rows[I].ID = ID then begin
        if M.Rows[I].Image <> nil then
          M.Rows[I].Image.ReleaseReference;

        Delete(M.Rows, I, 1);
        Found := True;
        break;
      end;

  if Kind = 'node' then
    for I := 0 to High(M.Nodes) do
      if M.Nodes[I].ID = ID then begin
        RemoveNode(ID);
        Found := True;
        break;
      end;

  if not Found then
    raise EArgumentException.Create(TopazMessage(tmUnknownCollectionOrItemID));

  E^.Properties.SelectedIndex := -1;
  M.Changed;
  ElModelRefresh(E);
  Result := True;
end;

function GUIModel_SetPanel(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  M: TTopazUIControlModel;
  I: SizeInt;
begin
  M := GUIControlModel(AArguments[0], ckStatusBar);

  for I := 0 to High(M.Columns) do
    if M.Columns[I].ID = Int64(AArguments[1].Data^) then begin
      M.Columns[I].Text := UnicodeString(AArguments[2].Data);
      M.Changed;
      ElModelRefresh(ElOf(AArguments[0]));
      exit(True);
    end;

  raise EArgumentException.Create(TopazMessage(tmUnknownStatusPanelID));
end;

function GUIModel_SetCell(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  M: TTopazUIControlModel;
  R, C, I: SizeInt;
begin
  M := GUIControlModel(AArguments[0], ckListView);
  R := -1;
  C := -1;

  for I := 0 to High(M.Rows) do
    if M.Rows[I].ID = Int64(AArguments[1].Data^) then
      R := I;
  for I := 0 to High(M.Columns) do
    if M.Columns[I].ID = Int64(AArguments[2].Data^) then
      C := I;

  if (R < 0) or (C < 0) then
    raise EArgumentException.Create(TopazMessage(tmUnknownRowOrColumnID));

  M.Rows[R].Cells[C] := UnicodeString(AArguments[3].Data);
  M.Changed;
  ElModelRefresh(ElOf(AArguments[0]));
  Result := True;
end;

function GUIModel_SetNode(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var M: TTopazUIControlModel; I: SizeInt;
begin
  M := GUIControlModel(AArguments[0], ckTreeView);

  for I := 0 to High(M.Nodes) do
    if M.Nodes[I].ID = Int64(AArguments[1].Data^) then begin
      M.Nodes[I].Text := UnicodeString(AArguments[2].Data);
      M.Nodes[I].Expanded := Boolean(AArguments[3].Data^);
      M.Changed;
      ElModelRefresh(ElOf(AArguments[0]));
      exit(True);
    end;

  raise EArgumentException.Create(TopazMessage(tmUnknownTreeNodeID));
end;

function GUIModel_GetImage(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  E: PTopazUIElement;
  I: SizeInt;
  ID: Int64;
  Image: TTopazUIGraphic;
  Found: Boolean;
begin
  E := ElOf(AArguments[0]);
  ID := Int64(AArguments[1].Data^);
  Image := nil;
  Found := False;

  if E^.Properties.Control = ckListView then
    for I := 0 to High(E^.Properties.Model.Rows) do
      if E^.Properties.Model.Rows[I].ID = ID then begin
        Image := E^.Properties.Model.Rows[I].Image;
        Found := True;
        break;
      end;

  if E^.Properties.Control = ckTreeView then
    for I := 0 to High(E^.Properties.Model.Nodes) do
      if E^.Properties.Model.Nodes[I].ID = ID then begin
        Image := E^.Properties.Model.Nodes[I].Image;
        Found := True;
        break;
      end;

  if not Found then
    raise EArgumentException.Create(TopazMessage(tmUnknownRowOrNodeID));

  AResult := GUIImageObject(TTopazXVirtualMachine(AVM), Image);
  Result := True;
end;

function GUIModel_SetImage(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  E: PTopazUIElement;
  M: TTopazUIControlModel;
  I: SizeInt;
  ID: Int64;
  Image, Old: TTopazUIGraphic;
begin
  E := ElOf(AArguments[0]);
  if not (E^.Properties.Control in [ckListView, ckTreeView]) then
    raise EArgumentException.Create(TopazMessage(tmSetImageRequiresAListViewOrTree));

  M := E^.Properties.Model;
  ID := Int64(AArguments[1].Data^);
  Image := GUIImageOf(AArguments[2]);

  if E^.Properties.Control = ckListView then begin
    for I := 0 to High(M.Rows) do
      if M.Rows[I].ID = ID then begin
        Old := M.Rows[I].Image;
        if Image <> nil then
          Image.AddReference;
        M.Rows[I].Image := Image;
        if Old <> nil then
          Old.ReleaseReference;
        M.Changed;
        ElModelRefresh(E);
        exit(True);
      end;
  end else
    for I := 0 to High(M.Nodes) do
      if M.Nodes[I].ID = ID then begin
        Old := M.Nodes[I].Image;
        if Image <> nil then
          Image.AddReference;
        M.Nodes[I].Image := Image;
        if Old <> nil then
          Old.ReleaseReference;
        M.Changed;
        ElModelRefresh(E);
        exit(True);
      end;

  raise EArgumentException.Create(TopazMessage(tmUnknownRowOrNodeID));
end;

function GUIModel_SetGraphicList(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  E: PTopazUIElement;
  List: TTopazGUIGraphicListData;
  I, N: SizeInt;
  Graphic: TTopazUIGraphic;
begin
  E := ElOf(AArguments[0]);
  List := GUIGraphicListData(AArguments[1]);
  if not (E^.Properties.Control in [ckListView, ckTreeView]) then
    raise EArgumentException.Create(TopazMessage(tmSetGraphicListRequiresAListViewOrTree));
  if E^.Properties.Control = ckListView then begin
    N := Math.Min(Length(E^.Properties.Model.Rows), Length(List.Items));
    for I := 0 to N - 1 do begin
      if E^.Properties.Model.Rows[I].Image <> nil then
        E^.Properties.Model.Rows[I].Image.ReleaseReference;
      Graphic := List.Items[I];
      if Graphic <> nil then
        Graphic.AddReference;
      E^.Properties.Model.Rows[I].Image := Graphic;
    end;
  end else begin
    N := Math.Min(Length(E^.Properties.Model.Nodes), Length(List.Items));
    for I := 0 to N - 1 do begin
      if E^.Properties.Model.Nodes[I].Image <> nil then
        E^.Properties.Model.Nodes[I].Image.ReleaseReference;
      Graphic := List.Items[I];
      if Graphic <> nil then
        Graphic.AddReference;
      E^.Properties.Model.Nodes[I].Image := Graphic;
    end;
  end;
  E^.Properties.Model.Changed;
  ElModelRefresh(E);
  Result := True;
end;

function GUIModel_SetGroup(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var M: TTopazUIControlModel; I: SizeInt;
begin
  M := GUIControlModel(AArguments[0], ckListView);

  for I := 0 to High(M.Groups) do
    if M.Groups[I].ID = Int64(AArguments[1].Data^) then begin
      M.Groups[I].Text := UnicodeString(AArguments[2].Data);
      M.Changed;
      ElModelRefresh(ElOf(AArguments[0]));
      exit(True);
    end;

  raise EArgumentException.Create(TopazMessage(tmUnknownListViewGroupID));
end;

function GUIModel_Clear(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var E: PTopazUIElement; M: TTopazUIControlModel;
begin
  E := ElOf(AArguments[0]);
  if E^.Properties.Control = ckToolbar then begin
    while Length(E^.Children) > 0 do
      E^.RemoveChild(E^.Children[High(E^.Children)]);
  end else begin
    M := E^.Properties.Model;
    if M = nil then
      raise EArgumentException.Create(TopazMessage(tmThisControlHasNoModel));
    M.Clear;
    E^.Properties.SelectedIndex := -1;
    ElModelRefresh(E);
  end;

  Result := True;
end;

function GUIModel_Snapshot(AVM: TTopazVirtualMachineBase; AObject: TTopazXObject;
  const AKind: UnicodeString): TTopazXObject;
var
  VM: TTopazXVirtualMachine absolute AVM;
  M: TTopazUIControlModel;
  Pairs, Fields, Cells: TTopazXObjectArray;
  Entry, CellArray, Key, Value: TTopazXObject;
  I, J, Count: SizeInt;
  ID: Int64;
  MapType: TTopazXTypeMap;

  procedure Field(const AName: UnicodeString; AValue: TTopazXObject);
  var
    K: TTopazXObject;
  begin
    VM.GC.AddRoot(AValue);
    try
      K := TTopazXObject(VM.CreateObjectUnicode(AName));
      Entry.AddChild(K);
      Entry.AddChild(AValue);
      Insert(K, Fields, Length(Fields));
      Insert(AValue, Fields, Length(Fields));
    finally
      VM.GC.RemoveRoot(AValue);
    end;
  end;

begin
  M := ElOf(AObject)^.Properties.Model;
  if M = nil then
    raise EArgumentException.Create(TopazMessage(tmThisControlHasNoCollections));
  MapType := TTopazXTypeMap(VM.GetGlobalType(TopazGUIHashPropertyMap));
  Result := TTopazXObject.New(VM, MapType);
  VM.GC.AddRoot(Result);
  try
    Count := 0;
    if (AKind = 'columns') or (AKind = 'panels') then
      Count := Length(M.Columns);
    if AKind = 'groups' then
      Count := Length(M.Groups);
    if AKind = 'rows' then
      Count := Length(M.Rows);
    if AKind = 'nodes' then
      Count := Length(M.Nodes);
    Pairs := nil;
    for I := 0 to Count - 1 do begin
      Entry := TTopazXObject.New(VM, MapType);
      Result.AddChild(Entry);
      Fields := nil;
      ID := 0;
      if (AKind = 'columns') or (AKind = 'panels') then begin
        ID := M.Columns[I].ID;
        Field('Text', TTopazXObject(NewText(VM, M.Columns[I].Text)));
        Field('Width', TTopazXObject(NewInteger(VM, M.Columns[I].Width)));
      end;
      if AKind = 'groups' then begin
        ID := M.Groups[I].ID;
        Field('Text', TTopazXObject(NewText(VM, M.Groups[I].Text)));
      end;
      if AKind = 'rows' then begin
        ID := M.Rows[I].ID;
        Field('GroupID', TTopazXObject(NewInteger(VM, M.Rows[I].GroupID)));
        CellArray := TTopazXObject.New(VM, TTopazXType(VM.GetGlobalType(TopazGUIHashStringArray)));
        Entry.AddChild(CellArray);
        Cells := nil;
        for J := 0 to High(M.Rows[I].Cells) do begin
          Value := TTopazXObject(NewText(VM, M.Rows[I].Cells[J]));
          CellArray.AddChild(Value);
          Insert(Value, Cells, Length(Cells));
        end;
        TTopazXTypeArray(CellArray.Typ).SetObjectItems(CellArray, Cells);
        Field('Cells', CellArray);
      end;
      if AKind = 'nodes' then begin
        ID := M.Nodes[I].ID;
        Field('ParentID', TTopazXObject(NewInteger(VM, M.Nodes[I].ParentID)));
        Field('Text', TTopazXObject(NewText(VM, M.Nodes[I].Text)));
        Field('Expanded', TTopazXObject(VM.CreateObjectBoolean(M.Nodes[I].Expanded)));
      end;
      Field('ID', TTopazXObject(NewInteger(VM, ID)));
      MapType.SetObjectItems(Entry, Fields);
      Key := TTopazXObject(NewText(VM, IntToStr(ID)));
      Result.AddChild(Key);
      Insert(Key, Pairs, Length(Pairs));
      Insert(Entry, Pairs, Length(Pairs));
    end;
    MapType.SetObjectItems(Result, Pairs);
  finally
    VM.GC.RemoveRoot(Result);
  end;
end;

function GUIModel_GetColumns(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := GUIModel_Snapshot(AVM, AArguments[0], 'columns');
  Result := True;
end;
function GUIModel_GetGroups(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := GUIModel_Snapshot(AVM, AArguments[0], 'groups');
  Result := True;
end;
function GUIModel_GetRows(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := GUIModel_Snapshot(AVM, AArguments[0], 'rows');
  Result := True;
end;
function GUIModel_GetNodes(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := GUIModel_Snapshot(AVM, AArguments[0], 'nodes');
  Result := True;
end;

function GUIToolbar_AddAction(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  E, Button: PTopazUIElement;
  I: SizeInt;
begin
  E := ElOf(AArguments[0]);
  if E^.Properties.Control <> ckToolbar then
    raise EArgumentException.Create(TopazMessage(tmAddActionRequiresAToolbar));

  Button := TTopazUIElementFactory.New(ckButton);
  try
    TTopazGUIAction(AArguments[1].TypData).Bind(Button);
    E^.AddChild(Button);
  except
    for I := 0 to High(E^.Children) do
      if E^.Children[I] = Button then begin
        Delete(E^.Children, I, 1);
        Button^.ParentType := eptNone;
        break;
      end;

    Button^.Done;
    Dispose(Button);
    raise;
  end;

  Result := True;
end;

function GUIToolbar_AddSeparator(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  E, Separator: PTopazUIElement;
  I: SizeInt;
begin
  E := ElOf(AArguments[0]);
  if E^.Properties.Control <> ckToolbar then
    raise EArgumentException.Create(TopazMessage(tmAddSeparatorRequiresAToolbar));

  Separator := TTopazUIElementFactory.New(ckSeparator);
  Separator^.Properties.Style.Width := TTopazUILength.Px(1);
  Separator^.Properties.Style.Height := TTopazUILength.Px(22);

  try
    E^.AddChild(Separator);
  except
    for I := 0 to High(E^.Children) do
      if E^.Children[I] = Separator then begin
        Delete(E^.Children, I, 1);
        Separator^.ParentType := eptNone;
        break;
      end;

    Separator^.Done;
    Dispose(Separator);
    raise;
  end;

  Result := True;
end;

function GUIElement_GetSource(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := GUIImageObject(TTopazXVirtualMachine(AVM), ElOf(AArguments[0])^.Properties.Graphic);
  Result := True;
end;

function GUIElement_SetSource(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Image: TTopazUIGraphic;
  E: PTopazUIElement;
begin
  E := ElOf(AArguments[0]);
  Image := GUIImageOf(AArguments[1]);

  if Image <> nil then
    Image.AddReference;
  if E^.Properties.OwnsImage then
    TopazUIFreeImage(E^.Properties.Image);
  if E^.Properties.Graphic <> nil then
    E^.Properties.Graphic.ReleaseReference;

  E^.Properties.Graphic := Image;
  E^.Properties.Image := nil;

  if Image <> nil then
    E^.Properties.Image := Image.Handle;

  E^.Properties.OwnsImage := False;
  ElRefresh(E);
  Result := True;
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
  AResult := NewText(AVM, ElOf(AArguments[0])^.Name);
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
  ElRefresh(ElOf(AArguments[0]), False);
end;

function GUIElement_GetValue(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(NewDouble(AVM, ElOf(AArguments[0])^.Properties.Value));
end;

function GUIElement_GetStep(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := TTopazXObject(NewDouble(AVM, ElOf(AArguments[0])^.Properties.Step));
  Result := True;
end;

function GUIElement_SetStep(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Value: Double;
begin
  Value := Double(AArguments[1].Data^);
  if IsNan(Value) or IsInfinite(Value) or (Value <= 0) then
    raise EArgumentException.Create(TopazMessage(tmStepMustBeAPositiveFiniteNumber));

  ElOf(AArguments[0])^.Properties.Step := Value;
  ElRefresh(ElOf(AArguments[0]), False);
  Result := True;
end;

function GUIElement_GetOwnerDraw(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := TTopazXObject(AVM.CreateObjectBoolean(ElOf(AArguments[0])^.Properties.OwnerDraw));
  Result := True;
end;

function GUIElement_SetOwnerDraw(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  ElOf(AArguments[0])^.Properties.OwnerDraw := Boolean(AArguments[1].Data^);
  ElRefresh(ElOf(AArguments[0]));
  Result := True;
end;

function GUIElement_SetValue(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ElOf(AArguments[0])^.Properties.Value := Double(AArguments[1].Data^);
  ElRefresh(ElOf(AArguments[0]), False);
end;

function GUIElement_GetSelected(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(NewInteger(AVM, ElOf(AArguments[0])^.Properties.SelectedIndex));
end;

function GUIElement_SetSelected(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ElOf(AArguments[0])^.Properties.SelectedIndex := Int64(AArguments[1].Data^);
  ElRefresh(ElOf(AArguments[0]),
    ElOf(AArguments[0])^.Properties.Control = ckTabView);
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

function GUIElement_GetAction(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;
function GUIElement_SetAction(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean; forward;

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

  Fields.AddField(TTopazXTypeComponentField.Create('DATA', VM.BasicTypeByKind(okPointer), False, nil, nil),
    False);
  NativeProperty(VM, Self, 'TEXT', StrType, @GUIElement_GetText, @GUIElement_SetText);
  NativeProperty(VM, Self, 'NAME', StrType, @GUIElement_GetName, @GUIElement_SetName);
  NativeProperty(VM, Self, 'CHECKED', VM.BasicTypeByKind(okBoolean), @GUIElement_GetChecked,
    @GUIElement_SetChecked);
  NativeProperty(VM, Self, 'VALUE', VM.BasicTypeByKind(okDouble), @GUIElement_GetValue, @GUIElement_SetValue);
  NativeProperty(VM, Self, 'SELECTEDINDEX', VM.BasicTypeByKind(okInt64), @GUIElement_GetSelected,
    @GUIElement_SetSelected);
  NativeProperty(VM, Self, 'EVENTS', TTopazXType(GUIM.Types[TopazGUIHashEvents]), @GUIElement_GetEvents, nil);
  NativeProperty(VM, Self, 'CANVAS', TTopazXType(GUIM.Types[TopazGUIHashCanvas]), @GUIElement_GetCanvas, nil);
  NativeProperty(VM, Self, 'ACTION', TTopazXType(GUIM.Types[Hash('ACTION')]), @GUIElement_GetAction,
    @GUIElement_SetAction);
  if FControl in [ckImage, ckButton] then
    NativeProperty(VM, Self, 'SOURCE', TTopazXType(GUIM.Types[Hash('GRAPHIC')]),
      @GUIElement_GetSource, @GUIElement_SetSource);
  if FControl in [ckListView, ckTreeView] then begin
    NativeMethod(Self, 'SETGRAPHICLIST', @GUIModel_SetGraphicList, nil,
      ['GRAPHICS'], [GUIM.Types[Hash('GRAPHICLIST')]]);
    NativeMethod(Self, 'SETIMAGE', @GUIModel_SetImage, nil, ['ID', 'IMAGE'],
      [VM.BasicTypeByKind(okInt64), TTopazXType(GUIM.Types[Hash('GRAPHIC')])]);
    NativeMethod(Self, 'GETIMAGE', @GUIModel_GetImage,
      TTopazXType(GUIM.Types[Hash('GRAPHIC')]), ['ID'], [VM.BasicTypeByKind(okInt64)]);
  end;
  if FControl = ckSpinEdit then
    NativeProperty(VM, Self, 'STEP', VM.BasicTypeByKind(okDouble), @GUIElement_GetStep, @GUIElement_SetStep);
  if FControl = ckCombobox then
    NativeProperty(VM, Self, 'OWNERDRAW', VM.BasicTypeByKind(okBoolean),
      @GUIElement_GetOwnerDraw, @GUIElement_SetOwnerDraw);
  if FControl = ckListView then begin
    NativeProperty(VM, Self, 'COLUMNS', MapType, @GUIModel_GetColumns, nil);
    NativeProperty(VM, Self, 'GROUPS', MapType, @GUIModel_GetGroups, nil);
    NativeProperty(VM, Self, 'ROWS', MapType, @GUIModel_GetRows, nil);
    NativeMethod(Self, 'ADDCOLUMN', @GUIModel_AddColumn, VM.BasicTypeByKind(okInt64),
      ['TEXT', 'WIDTH'], [StrType, VM.BasicTypeByKind(okInt64)]);
    NativeMethod(Self, 'ADDGROUP', @GUIModel_AddGroup, VM.BasicTypeByKind(okInt64), ['TEXT'], [StrType]);
    NativeMethod(Self, 'SETGROUP', @GUIModel_SetGroup, nil, ['ID', 'TEXT'],
      [VM.BasicTypeByKind(okInt64), StrType]);
    NativeMethod(Self, 'SETCELL', @GUIModel_SetCell, nil, ['ROWID', 'COLUMNID', 'TEXT'],
      [VM.BasicTypeByKind(okInt64), VM.BasicTypeByKind(okInt64), StrType]);
    NativeMethod(Self, 'ADDROW', @GUIModel_AddRow, VM.BasicTypeByKind(okInt64),
      ['CELLS', 'GROUPID'], [TTopazXType(VM.GetGlobalType(TopazGUIHashStringArray)),
      VM.BasicTypeByKind(okInt64)]);
  end;
  if FControl = ckTreeView then begin
    NativeProperty(VM, Self, 'NODES', MapType, @GUIModel_GetNodes, nil);
    NativeMethod(Self, 'ADDNODE', @GUIModel_AddNode, VM.BasicTypeByKind(okInt64),
      ['PARENTID', 'TEXT'], [VM.BasicTypeByKind(okInt64), StrType]);
    NativeMethod(Self, 'SETNODE', @GUIModel_SetNode, nil, ['ID', 'TEXT', 'EXPANDED'],
      [VM.BasicTypeByKind(okInt64), StrType, VM.BasicTypeByKind(okBoolean)]);
  end;
  if FControl in [ckListView, ckTreeView, ckStatusBar] then
    NativeMethod(Self, 'REMOVE', @GUIModel_Remove, nil, ['COLLECTION', 'ID'],
      [StrType, VM.BasicTypeByKind(okInt64)]);
  if FControl in [ckListView, ckTreeView, ckStatusBar, ckToolbar] then
    NativeMethod(Self, 'CLEAR', @GUIModel_Clear, nil, [], []);
  if FControl = ckStatusBar then begin
    NativeProperty(VM, Self, 'PANELS', MapType, @GUIModel_GetColumns, nil);
    NativeMethod(Self, 'ADDPANEL', @GUIModel_AddPanel, VM.BasicTypeByKind(okInt64),
      ['TEXT', 'WIDTH'], [StrType, VM.BasicTypeByKind(okInt64)]);
    NativeMethod(Self, 'SETPANEL', @GUIModel_SetPanel, nil,
      ['ID', 'TEXT'], [VM.BasicTypeByKind(okInt64), StrType]);
  end;
  if FControl = ckToolbar then begin
    NativeMethod(Self, 'ADDACTION', @GUIToolbar_AddAction, nil, ['ACTION'],
      [TTopazXType(GUIM.Types[Hash('ACTION')])]);
    NativeMethod(Self, 'ADDSEPARATOR', @GUIToolbar_AddSeparator, nil, [], []);
  end;

  NativeMethod(Self, 'UPDATE', @GUIElement_Set, nil, ['PROPERTIES'], [MapType]);
  NativeMethod(Self, 'RETRIEVE', @GUIElement_Retrieve, AutoType, ['NAME'], [StrType]);
  NativeMethod(Self, 'ADDCHILD', @GUIElement_AddChild, nil, ['CHILD'], [AutoType]);
  NativeMethod(Self, 'REMOVECHILD', @GUIElement_RemoveChild, nil, ['CHILD'], [AutoType]);
  NativeMethod(Self, 'DISPOSE', @GUIElement_Dispose, nil, [], []);
  NativeMethod(Self, 'ADDTAB', @GUIElement_AddTab, nil, ['TITLE', 'PAGE'], [StrType, AutoType]);
  NativeMethod(Self, 'REMOVETAB', @GUIElement_RemoveTab, nil, ['PAGE'], [AutoType]);
  NativeMethod(Self, 'ADDITEM', @GUIElement_AddItem, nil, ['TEXT'], [StrType]);
  NativeMethod(Self, 'FIRE', @GUIElement_Fire, VM.BasicTypeByKind(okBoolean), ['NAME', 'X', 'Y'],
    [StrType, VM.BasicTypeByKind(okInt64), VM.BasicTypeByKind(okInt64)], 2);
  NativeMethod(Self, 'FOCUS', @GUIElement_Focus, nil, [], []);
  NativeMethod(Self, 'REQUESTANIMATIONFRAME', @GUIElement_RequestAnimationFrame, nil,
    ['DELAY'], [VM.BasicTypeByKind(okInt64)], 1);
  NativeMethod(Self, 'ANIMATE', @GUIElement_Animate, VM.BasicTypeByKind(okBoolean),
    ['PROPERTY', 'TARGET', 'DURATION', 'EASING', 'DELAY', 'LOOPS', 'DIRECTION'],
    [StrType, VM.BasicTypeByKind(okDouble), VM.BasicTypeByKind(okDouble), AutoType,
      VM.BasicTypeByKind(okDouble), VM.BasicTypeByKind(okInt64), StrType], 4);
  NativeMethod(Self, 'ANIMATEFROM', @GUIElement_AnimateFrom, VM.BasicTypeByKind(okBoolean),
    ['PROPERTY', 'START', 'TARGET', 'DURATION', 'EASING', 'DELAY', 'LOOPS', 'DIRECTION'],
    [StrType, VM.BasicTypeByKind(okDouble), VM.BasicTypeByKind(okDouble),
      VM.BasicTypeByKind(okDouble), AutoType, VM.BasicTypeByKind(okDouble),
      VM.BasicTypeByKind(okInt64), StrType], 4);
  NativeMethod(Self, 'STOPANIMATION', @GUIElement_StopAnimation, nil, ['PROPERTY'], [StrType], 1);
  NativeMethod(Self, 'ISANIMATING', @GUIElement_IsAnimating, VM.BasicTypeByKind(okBoolean),
    ['PROPERTY'], [StrType], 1);
  NativeMethod(Self, 'INVALIDATE', @GUIElement_Invalidate, nil, [], []);
  NativeMethod(Self, 'INVALIDATEAREA', @GUIElement_InvalidateArea, nil,
    ['X', 'Y', 'W', 'H'], [VM.BasicTypeByKind(okDouble), VM.BasicTypeByKind(okDouble),
      VM.BasicTypeByKind(okDouble), VM.BasicTypeByKind(okDouble)]);
end;

function TTopazXTypeGUIElement.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

procedure GUIElementOwnerGone(AOwner: Pointer);
begin
  TTopazGUIElementData(AOwner).Element := nil;
end;

{ TTopazGUIElementData }

destructor TTopazGUIElementData.Destroy;
begin
  if Assigned(Element) then
    TTopazUIElementFactory.Abandon(Element);
  inherited Destroy;
end;

function TTopazGUIElementData.Clone(ANewHost: TTopazXObject): TTopazXObjectTypData;
begin
  Result := TTopazGUIElementData.Create(ANewHost);
end;

{ TTopazXTypeGUIElement }

procedure TTopazXTypeGUIElement.InitializeObject(AObject: TTopazXObject);
var
  Element: PTopazUIElement;
  Data: TTopazGUIElementData;
begin
  inherited InitializeObject(AObject);

  TTopazUIElementFactory.Collect;
  Element := TTopazUIElementFactory.New(FControl);
  Data := TTopazGUIElementData.Create(AObject);
  Data.Element := Element;
  Element^.Owner := Data;
  Element^.OwnerGone := @GUIElementOwnerGone;
  AObject.TypData := Data;
  SetSlot(AObject, 0, Element);
end;

procedure TTopazXTypeGUIElement.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;

  inherited FinalizeObject(AObject);
end;

const
  CUSTOM_CONTROL_BINDINGS: array[0..21] of array[0..1] of UnicodeString = (
    ('paint', 'PAINT'), ('mousedown', 'MOUSEDOWN'), ('mouseup', 'MOUSEUP'),
    ('mousemove', 'MOUSEMOVE'), ('mouseenter', 'MOUSEENTER'),
    ('mouseleave', 'MOUSELEAVE'), ('click', 'CLICK'), ('dblclick', 'DBLCLICK'),
    ('wheel', 'WHEEL'), ('keydown', 'KEYDOWN'), ('keyup', 'KEYUP'),
    ('char', 'KEYPRESS'), ('focus', 'GOTFOCUS'), ('blur', 'LOSTFOCUS'),
    ('resized', 'RESIZE'), ('animationframe', 'ANIMATIONFRAME'),
    ('dragstart', 'DRAGSTART'), ('dragenter', 'DRAGENTER'), ('dragover', 'DRAGOVER'),
    ('dragleave', 'DRAGLEAVE'), ('drop', 'DROP'), ('dragend', 'DRAGEND')
  );

function CustomControlThunk(AEvent: PTopazUIEvent; AUserData: Pointer): Boolean;
var
  Bind: TTopazGUIControlBinding;
  VM: TTopazXVirtualMachine;
  Canvas: TTopazXObject;
  Handled: Boolean;
  Origin: TPointF;
begin
  Result := False;
  Bind := TTopazGUIControlBinding(AUserData);
  VM := Bind.VM;
  Handled := False;

  Bind.Hold;
  try
    case AEvent^.&Type of
      uiePaint: begin
        Canvas := TTopazXObject.New(VM, TTopazXType(VM.Modules[TopazGUIHashModule].Types[TopazGUIHashCanvas]));
        SetSlot(Canvas, 0, @Bind.Element^.Canvas);
        Bind.Call([Canvas], Handled);
      end;
      uieMouseDown, uieMouseUp, uieMouseMove:
        begin
          Origin := Bind.Element^.AbsoluteOrigin;
          Bind.Call([
            TTopazXObject(NewInteger(VM, Round(AEvent^.LocalPosition.X - Origin.X))),
            TTopazXObject(NewInteger(VM, Round(AEvent^.LocalPosition.Y - Origin.Y))),
            TTopazXObject(NewInteger(VM, AEvent^.MouseButtons))], Handled);
        end;
      uieClick, uieDblClick:
        begin
          Origin := Bind.Element^.AbsoluteOrigin;
          Bind.Call([
            TTopazXObject(NewInteger(VM, Round(AEvent^.LocalPosition.X - Origin.X))),
            TTopazXObject(NewInteger(VM, Round(AEvent^.LocalPosition.Y - Origin.Y))),
            TTopazXObject(NewInteger(VM, AEvent^.MouseClicks))], Handled);
        end;
      uieMouseWheel:
        Bind.Call([
          TTopazXObject(NewDouble(VM, AEvent^.ScrollingDeltaX)),
          TTopazXObject(NewDouble(VM, AEvent^.ScrollingDeltaY))], Handled);
      uieDragStart, uieDragEnter, uieDragOver, uieDragLeave, uieDrop, uieDragEnd:
        begin
          Origin := Bind.Element^.AbsoluteOrigin;
          Bind.Call([
            TTopazXObject(NewText(VM, AEvent^.Text)),
            TTopazXObject(NewInteger(VM, Round(AEvent^.LocalPosition.X - Origin.X))),
            TTopazXObject(NewInteger(VM, Round(AEvent^.LocalPosition.Y - Origin.Y)))], Handled);
        end;
      uieKeyDown, uieKeyUp:
        Bind.Call([TTopazXObject(NewInteger(VM, AEvent^.KeyCode))], Handled);
      uieChar:
        Bind.Call([TTopazXObject(NewText(VM, AEvent^.Text))], Handled);
      uieResized:
        Bind.Call([
          TTopazXObject(NewInteger(VM, AEvent^.Dimensions.X)),
          TTopazXObject(NewInteger(VM, AEvent^.Dimensions.Y))], Handled);
    else
      Bind.Call([], Handled);
    end;

    if not Bind.Dismissed and Assigned(Bind.User) then
      UIHandlerThunk(AEvent, Bind.User);

    Result := Handled;
  finally
    Bind.Unhold;
  end;
end;

function GUICustomControl_Initialize(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  Typ: TTopazXTypeComponent;
  El: PTopazUIElement;
  Bind: TTopazGUIControlBinding;
  I, Id, Prev: SizeInt;
  Interactive: Boolean;
begin
  Result := True;
  El := ElOf(AArguments[0]);
  Typ := TTopazXTypeComponent(AArguments[0].Typ);
  El^.Properties.CustomPaint := True;
  Interactive := False;

  for I := 0 to High(CUSTOM_CONTROL_BINDINGS) do begin
    Id := Typ.Methods.GetMethodIndex(Hash(CUSTOM_CONTROL_BINDINGS[I][1]));
    if Id < 0 then
      Continue;

    if (CUSTOM_CONTROL_BINDINGS[I][0] = 'keydown') or (CUSTOM_CONTROL_BINDINGS[I][0] = 'keyup') or
       (CUSTOM_CONTROL_BINDINGS[I][0] = 'char') then
      Interactive := True;

    Bind := TTopazGUIControlBinding.Create(VM, Typ.Methods[Id].OverloadsObject(VM), AArguments[0]);
    Bind.SelfObject := AArguments[0];
    Bind.Element := El;
    GUIHandToElement(Bind, El);
    Prev := El^.Base.Handlers.IndexOf(CUSTOM_CONTROL_BINDINGS[I][0]);
    if Prev >= 0 then begin
      if El^.Base.Handlers.Items[Prev].Proc = @CustomControlThunk then begin
        Bind.User := TTopazGUIControlBinding(El^.Base.Handlers.Items[Prev].UserData).User;
        TTopazGUIControlBinding(El^.Base.Handlers.Items[Prev].UserData).User := nil;
      end else if El^.Base.Handlers.Items[Prev].Proc = @UIHandlerThunk then begin
        Bind.User := TTopazXHostCallback(El^.Base.Handlers.Items[Prev].UserData);
        El^.Base.Handlers.Items[Prev].Release := nil;
      end;
    end;
    El^.Base.Handlers.SetHandler(CUSTOM_CONTROL_BINDINGS[I][0], @CustomControlThunk, Bind, @UIHandlerRelease);
  end;

  if Interactive then
    El^.Properties.Focusable := True;

  ElRefresh(El);
end;

function GUIWindow_BeginUpdate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.BeginUpdate;
  Result := True;
end;

function GUIWindow_EndUpdate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.EndUpdate;
  Result := True;
end;

function GUIWindow_AddElement(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Wnd: PTopazUIWindow;
begin
  Result := True;
  Wnd := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data);
  Wnd^.AddElement(ElOf(AArguments[1]));
  AArguments[0].AddChild(AArguments[1]);
  TTopazXVirtualMachine(AVM).GC.AddRoot(AArguments[0]);
end;

function GUIWindow_RemoveElement(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Wnd: PTopazUIWindow;
begin
  Result := True;
  Wnd := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data);
  Wnd^.RemoveElement(ElOf(AArguments[1]), False);
  AArguments[0].RemoveChild(AArguments[1]);
end;

function GUIWindow_GetEvents(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := NewEventsProxy(TTopazXVirtualMachine(AVM),
    @PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.Base.Handlers, AArguments[0]);
end;

function GUIWindow_SendNativeMessage(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Wnd: PTopazUIWindow;
begin
  Result := True;
  Wnd := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data);
  AResult := TTopazXObject(NewInteger(AVM, Wnd^.SendNativeMessage(
    UInt64(PInt64(AArguments[1].Data)^),
    PInt64(AArguments[2].Data)^,
    PInt64(AArguments[3].Data)^,
    PInt64(AArguments[4].Data)^
  )));
end;

var
  MainMenuNextTag: PtrInt = 0;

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
    if Assigned(AHandler) and (AHandler.Typ.WithoutAlias.Kind in [okEvent, okFunctionOverloads]) then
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
  ItemRef^.Main := nil;
  ItemRef^.Menu := Menu;
  ItemRef^.Tag := Item.Tag;
  Menu^.AddReference;
end;

function GUIContextMenu_Attach(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Menu: PTopazUIContextMenu;
  El: PTopazUIElement;
  Old: PTopazUIContextMenu;
begin
  Result := True;
  Menu := PTopazUIContextMenu(PTopazXObject(AArguments[0].Data)[0].Data);

  if AArguments[1].Typ.WithoutAlias is TTopazXTypeGUIElement then begin
    El := ElOf(AArguments[1]);
    Old := PTopazUIContextMenu(El^.Properties.ContextMenu);
    if Old = Menu then
      exit;

    Menu^.AddReference;
    El^.Properties.ContextMenu := Menu;
    if Assigned(Old) then
      Old^.ReleaseReference;
  end else if AArguments[1].Typ.WithoutAlias is TTopazXTypeGUITray then
    PTopazUITray(PTopazXObject(AArguments[1].Data)[0].Data)^.SetMenu(Menu)
  else if (AArguments[1].Typ.WithoutAlias = TTopazXType(TTopazXVirtualMachine(AVM).Modules[
    TopazGUIHashModule].Types[Hash('WINDOW')])) and Assigned(AArguments[1].Data) then
    PTopazUIWindow(PTopazXObject(AArguments[1].Data)[0].Data)^.SetContextMenu(Menu)
  else
    raise EArgumentException.Create(TopazMessage(tmContextMenuCannotAttach,
      [UTF8Encode(UnicodeString(AArguments[1].Typ.WithoutAlias.Name))]));
end;

function GUITrayOf(AObject: TTopazXObject): PTopazUITray;
begin
  Result := PTopazUITray(PTopazXObject(AObject.Data)[0].Data);
  if Result = nil then
    raise EInvalidOperation.Create(TopazMessage(tmTheTrayIconIsNoLongerAvailable));
end;

function GUITray_GetTooltip(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := NewText(AVM, GUITrayOf(AArguments[0])^.Tooltip);
  Result := True;
end;

function GUITray_SetTooltip(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Tray: PTopazUITray;
begin
  Tray := GUITrayOf(AArguments[0]);
  Tray^.Tooltip := UnicodeString(AArguments[1].Data);
  Tray^.Update;
  Result := True;
end;

function GUITray_GetVisible(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := TTopazXObject(AVM.CreateObjectBoolean(GUITrayOf(AArguments[0])^.Visible));
  Result := True;
end;

function GUITray_SetVisible(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Tray: PTopazUITray;
begin
  Tray := GUITrayOf(AArguments[0]);
  Tray^.Visible := Boolean(AArguments[1].Data^);
  Tray^.Update;
  Result := True;
end;

function GUIOptionalImage(AObject: TTopazXObject): TTopazUIGraphic;
begin
  Result := nil;
  if Assigned(AObject) and (AObject.TypData is TTopazGUIImageData) then
    Result := TTopazGUIImageData(AObject.TypData).Image;
end;

function GUITray_GetIcon(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := GUIImageObject(TTopazXVirtualMachine(AVM), GUITrayOf(AArguments[0])^.Icon);
  Result := True;
end;

function GUITray_SetIcon(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  GUITrayOf(AArguments[0])^.SetIcon(GUIOptionalImage(AArguments[1]));
  Result := True;
end;

function GUITray_GetEvents(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := NewEventsProxy(TTopazXVirtualMachine(AVM),
    @GUITrayOf(AArguments[0])^.Handlers, AArguments[0]);
  Result := True;
end;

function GUITray_Notify(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Kind, Timeout: Int64;
begin
  Kind := 0;
  Timeout := 0;
  if Assigned(AArguments[3]) and Assigned(AArguments[3].Data) then
    Kind := PInt64(AArguments[3].Data)^;
  if Assigned(AArguments[4]) and Assigned(AArguments[4].Data) then
    Timeout := PInt64(AArguments[4].Data)^;
  if Timeout <= 0 then
    Timeout := 5000;
  AResult := TTopazXObject(AVM.CreateObjectBoolean(GUITrayOf(AArguments[0])^.Notify(
    UnicodeString(AArguments[1].Data), UnicodeString(AArguments[2].Data),
    Integer(Kind), Integer(Timeout), GUIOptionalImage(AArguments[5]))));
  Result := True;
end;

function GUIToastOf(AObject: TTopazXObject): PTopazUIToast;
begin
  Result := PTopazUIToast(PTopazXObject(AObject.Data)[0].Data);
  if Result = nil then
    raise EInvalidOperation.Create(TopazMessage(tmTheNativeToastIsNoLongerAvailable));
end;

function GUINativeToast_Show(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := TTopazXObject(AVM.CreateObjectBoolean(GUIToastOf(AArguments[0])^.Show(
    UnicodeString(AArguments[1].Data), UnicodeString(AArguments[2].Data),
    UnicodeString(AArguments[3].Data), UnicodeString(AArguments[4].Data),
    UnicodeString(AArguments[5].Data))));
  Result := True;
end;

function GUINativeToast_Update(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := TTopazXObject(AVM.CreateObjectBoolean(GUIToastOf(AArguments[0])^.Update(
    UnicodeString(AArguments[1].Data), UnicodeString(AArguments[2].Data),
    UnicodeString(AArguments[3].Data))));
  Result := True;
end;

function GUINativeToast_Hide(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  GUIToastOf(AArguments[0])^.Hide;
  Result := True;
end;

function GUINativeToast_GetEvents(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := NewEventsProxy(TTopazXVirtualMachine(AVM),
    @GUIToastOf(AArguments[0])^.Handlers, AArguments[0]);
  Result := True;
end;

function GUINativeToastSupported(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := TTopazXObject(AVM.CreateObjectBoolean(TopazUIToastSupported));
  Result := True;
end;

{ TTopazXTypeGUINativeToast }

constructor TTopazXTypeGUINativeToast.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;

  FVM := AVM;
  FCustomName := 'NATIVETOAST';
end;

procedure TTopazXTypeGUINativeToast.Setup;
var
  GUIM: TTopazXModule;
  StrType, BoolType: TTopazXType;
begin
  inherited Setup;

  GUIM := VM.Modules[TopazGUIHashModule];
  StrType := VM.BasicTypeByKind(okUnicodeString);
  BoolType := VM.BasicTypeByKind(okBoolean);

  Fields.AddField(TTopazXTypeComponentField.Create('DATA', VM.BasicTypeByKind(okPointer), False, nil, nil));
  NativeProperty(VM, Self, 'EVENTS', TTopazXType(GUIM.Types[TopazGUIHashEvents]),
    @GUINativeToast_GetEvents, nil);
  NativeMethod(Self, 'SHOW', @GUINativeToast_Show, BoolType,
    ['XML', 'TAG', 'GROUP', 'DATA', 'INPUTS'], [StrType, StrType, StrType, StrType, StrType], 4);
  NativeMethod(Self, 'UPDATE', @GUINativeToast_Update, BoolType,
    ['DATA', 'TAG', 'GROUP'], [StrType, StrType, StrType]);
  NativeMethod(Self, 'HIDE', @GUINativeToast_Hide, nil, [], []);
end;

function TTopazXTypeGUINativeToast.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

procedure TTopazXTypeGUINativeToast.InitializeObject(AObject: TTopazXObject);
var
  Toast: PTopazUIToast;
  Data: TTopazGUINativeToastData;
begin
  inherited InitializeObject(AObject);

  Data := TTopazGUINativeToastData.Create(AObject);
  AObject.TypData := Data;
  New(Toast);
  FillChar(Toast^, SizeOf(Toast^), 0);
  Toast^.Init;
  Data.Toast := Toast;
  SetSlot(AObject, 0, Toast);
end;

procedure TTopazXTypeGUINativeToast.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;
  inherited FinalizeObject(AObject);
end;

{ TTopazXTypeGUITray }

constructor TTopazXTypeGUITray.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;

  FVM := AVM;
  FCustomName := 'TRAYICON';
end;

procedure TTopazXTypeGUITray.Setup;
var
  GUIM: TTopazXModule;
  StrType, GraphicType, IntType, BoolType: TTopazXType;
begin
  inherited Setup;

  GUIM := VM.Modules[TopazGUIHashModule];
  StrType := VM.BasicTypeByKind(okUnicodeString);
  IntType := VM.BasicTypeByKind(okInt64);
  BoolType := VM.BasicTypeByKind(okBoolean);
  GraphicType := TTopazXType(GUIM.Types[Hash('GRAPHIC')]);

  Fields.AddField(TTopazXTypeComponentField.Create('DATA', VM.BasicTypeByKind(okPointer), False, nil, nil));
  NativeProperty(VM, Self, 'TOOLTIP', StrType, @GUITray_GetTooltip, @GUITray_SetTooltip);
  NativeProperty(VM, Self, 'VISIBLE', BoolType, @GUITray_GetVisible, @GUITray_SetVisible);
  NativeProperty(VM, Self, 'ICON', GraphicType, @GUITray_GetIcon, @GUITray_SetIcon);
  NativeProperty(VM, Self, 'EVENTS', TTopazXType(GUIM.Types[TopazGUIHashEvents]),
    @GUITray_GetEvents, nil);
  NativeMethod(Self, 'NOTIFY', @GUITray_Notify, BoolType,
    ['TITLE', 'TEXT', 'KIND', 'TIMEOUT', 'ICON'],
    [StrType, StrType, IntType, IntType, GraphicType], 3);
end;

function TTopazXTypeGUITray.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

procedure TTopazXTypeGUITray.InitializeObject(AObject: TTopazXObject);
var
  Tray: PTopazUITray;
  Data: TTopazGUITrayData;
begin
  inherited InitializeObject(AObject);

  Data := TTopazGUITrayData.Create(AObject);
  AObject.TypData := Data;
  New(Tray);
  FillChar(Tray^, SizeOf(Tray^), 0);
  Tray^.Init;
  Data.Tray := Tray;
  SetSlot(AObject, 0, Tray);
end;

procedure TTopazXTypeGUITray.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;
  inherited FinalizeObject(AObject);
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
    [StrType, VM.BasicTypeByKind(okAuto), MenuItemType, StrType], 3);
  NativeMethod(Self, 'ATTACH', @GUIContextMenu_Attach, nil, ['TARGET'], [VM.BasicTypeByKind(okAuto)]);
end;

function TTopazXTypeGUIContextMenu.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

procedure TTopazXTypeGUIContextMenu.InitializeObject(AObject: TTopazXObject);
var
  Menu: PTopazUIContextMenu;
  Data: TTopazGUIContextMenuData;
begin
  inherited InitializeObject(AObject);

  Data := TTopazGUIContextMenuData.Create(AObject);
  AObject.TypData := Data;
  New(Menu);
  Menu^.Init;
  Data.Menu := Menu;
  SetSlot(AObject, 0, Menu);
end;

procedure TTopazXTypeGUIContextMenu.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;
  inherited FinalizeObject(AObject);
end;

{ TTopazXTypeGUIMenuItem }

constructor TTopazXTypeGUIMenuItem.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;

  FVM := AVM;
  FCustomName := 'MENUITEM';
end;

destructor TTopazXTypeGUIMenuItem.Destroy;
begin
  FDefaultValue := nil;

  inherited Destroy;
end;

function GUIReferencedMenuItem(AObject: TTopazXObject): PTopazUIContextMenuItem;
var
  Ref: PTopazGUIMenuItemReference;
begin
  Ref := PTopazGUIMenuItemReference(PTopazXObject(AObject.Data)[0].Data);
  Result := nil;

  if Assigned(Ref^.Main) then
    Result := MenuItemByTag(Ref^.Main^.Items, Ref^.Tag)
  else if Assigned(Ref^.Menu) then
    Result := MenuItemByTag(Ref^.Menu^.Items, Ref^.Tag);
  if Result = nil then
    raise EInvalidOperation.Create(TopazMessage(tmMenuItemIsNoLongerAvailable));
end;

function GUIMenuItem_GetIconImage(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := GUIImageObject(TTopazXVirtualMachine(AVM), GUIReferencedMenuItem(AArguments[0])^.IconImage);
  Result := True;
end;

function GUIMenuItem_SetIconImage(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var Ref: PTopazGUIMenuItemReference;
begin
  GUIReferencedMenuItem(AArguments[0])^.SetIconImage(GUIImageOf(AArguments[1]));
  Ref := PTopazGUIMenuItemReference(PTopazXObject(AArguments[0].Data)[0].Data);

  if Assigned(Ref^.Main) then
    Ref^.Main^.Rebuild
  else
    Ref^.Menu^.Rebuild;

  Result := True;
end;

procedure TTopazXTypeGUIMenuItem.Setup;
begin
  inherited Setup;

  Fields.AddField(TTopazXTypeComponentField.Create('DATA',
    VM.BasicTypeByKind(okPointer), False, nil, nil));
  NativeProperty(VM, Self, 'ICONIMAGE',
    TTopazXType(VM.Modules[TopazGUIHashModule].Types[Hash('GRAPHIC')]),
    @GUIMenuItem_GetIconImage, @GUIMenuItem_SetIconImage);
end;

procedure TTopazXTypeGUIMenuItem.InitializeObject(AObject: TTopazXObject);
var
  ItemRef: PTopazGUIMenuItemReference;
  Data: TTopazGUIMenuItemData;
begin
  inherited InitializeObject(AObject);

  Data := TTopazGUIMenuItemData.Create(AObject);
  AObject.TypData := Data;
  New(ItemRef);
  ItemRef^.Main := nil;
  ItemRef^.Menu := nil;
  ItemRef^.Tag := 0;
  ItemRef^.ReferenceCount := 1;
  Data.Item := ItemRef;
  SetSlot(AObject, 0, ItemRef);
end;

function TTopazXTypeGUIMenuItem.DefaultValue: TTopazXObject;
begin
  if not Assigned(FDefaultValue) then begin
    FDefaultValue := TTopazXObject.New(VM, Self);
    VM.GC.AddRoot(FDefaultValue);
  end;

  Result := FDefaultValue;
end;

procedure TTopazXTypeGUIMenuItem.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;

  inherited FinalizeObject(AObject);
end;

function GUIWindow_GetMenu(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
begin
  Result := True;
  VM := TTopazXVirtualMachine(AVM);
  AResult := TTopazXObject.New(VM, TTopazXType(VM.Modules[TopazGUIHashModule].Types[Hash('MENU')]));
  SetSlot(AResult, 0, @PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.MainMenu);
  SetSlot(AResult, 1, AArguments[0]);
end;

function GUIMenu_Add(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Menu: PTopazUIMainMenu;
  Parent: PTopazUIContextMenuItem;
  ParentRef: PTopazGUIMenuItemReference;
  Item: TTopazUIContextMenuItem;
  ItemRef: PTopazGUIMenuItemReference;
  VM: TTopazXVirtualMachine;
begin
  Result := True;
  VM := TTopazXVirtualMachine(AVM);
  Menu := PTopazUIMainMenu(PTopazXObject(AArguments[0].Data)[0].Data);
  Parent := nil;
  ParentRef := nil;

  if Assigned(AArguments[3]) and Assigned(AArguments[3].Data) and
    Assigned(PTopazXObject(AArguments[3].Data)[0]) then
    ParentRef := PTopazGUIMenuItemReference(PTopazXObject(AArguments[3].Data)[0].Data);

  if Assigned(ParentRef) and (Assigned(ParentRef^.Main) or Assigned(ParentRef^.Menu)) then begin
    if ParentRef^.Main <> Menu then
      raise ETopazRuntimeError.Create(recInvalidOperation, []);
    Parent := MenuItemByTag(Menu^.Items, ParentRef^.Tag);
    if not Assigned(Parent) then
      raise ETopazRuntimeError.Create(recInvalidOperation, []);
  end;

  Inc(MainMenuNextTag);
  Item := MenuItemFrom(VM, TTopazXObject(PTopazXObject(AArguments[0].Data)[1].Data),
    UnicodeString(AArguments[1].Data), UnicodeString(AArguments[4].Data), AArguments[2]);
  Item.Tag := MainMenuNextTag;

  if Assigned(Parent) then
    Insert(Item, Parent^.Subitems, Length(Parent^.Subitems))
  else
    Insert(Item, Menu^.Items, Length(Menu^.Items));

  Menu^.Rebuild;

  AResult := TTopazXObject.New(VM, TTopazXType(VM.Modules[TopazGUIHashModule].Types[Hash('MENUITEM')]));
  ItemRef := PTopazGUIMenuItemReference(PTopazXObject(AResult.Data)[0].Data);
  ItemRef^.Main := Menu;
  ItemRef^.Menu := nil;
  ItemRef^.Tag := Item.Tag;
end;

function GUIMenu_Clear(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Menu: PTopazUIMainMenu;
begin
  Result := True;
  Menu := PTopazUIMainMenu(PTopazXObject(AArguments[0].Data)[0].Data);
  Menu^.Items := nil;
  Menu^.Rebuild;
end;

{ TTopazXTypeGUIMenu }

constructor TTopazXTypeGUIMenu.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;

  FVM := AVM;
  FCustomName := 'MENU';
end;

procedure TTopazXTypeGUIMenu.Setup;
var
  StrType, MenuItemType: TTopazXType;
begin
  inherited Setup;

  StrType := VM.BasicTypeByKind(okUnicodeString);
  MenuItemType := TTopazXType(VM.Modules[TopazGUIHashModule].Types[Hash('MENUITEM')]);

  Fields.AddField(TTopazXTypeComponentField.Create('DATA', VM.BasicTypeByKind(okPointer), False, nil, nil),
    False);
  Fields.AddField(TTopazXTypeComponentField.Create('OWNER', VM.BasicTypeByKind(okPointer), False, nil, nil));
  NativeMethod(Self, 'ADD', @GUIMenu_Add, MenuItemType,
    ['TEXT', 'CLICK', 'PARENT', 'SHORTCUT'],
    [StrType, VM.BasicTypeByKind(okAuto), MenuItemType, StrType], 3);
  NativeMethod(Self, 'CLEAR', @GUIMenu_Clear, nil, [], []);
end;

function ActionTriggerEvent(AControl: TTopazUIControlKind): TTopazUIEventType;
begin
  case AControl of
    ckSwitch, ckSlider, ckCombobox, ckListBox, ckTextbox, ckTabView:
      Result := uieChange;
  else
    Result := uieClick;
  end;
end;

function ActionBindingProc(AElement: PTopazUIElement; AEvent: PTopazUIEvent;
  AUserData: Pointer): Boolean;
var
  Binding: TTopazGUIActionBinding absolute AUserData;
begin
  Result := False;

  if not Assigned(Binding.Action) or
     (AEvent^.&Type <> ActionTriggerEvent(AElement^.Properties.Control)) then
    exit;

  if AElement^.Properties.Control in [ckCheckbox, ckRadio, ckSwitch] then
    Binding.Action.Checked := AElement^.Properties.Checked;

  Binding.Action.Execute;
  Result := True;
end;

procedure ActionBindingRelease(AUserData: Pointer);
var
  Binding: TTopazGUIActionBinding absolute AUserData;
  I: SizeInt;
begin
  if Assigned(Binding.Action) then
    for I := 0 to High(Binding.Action.Bindings) do
      if Binding.Action.Bindings[I] = Binding then begin
        Delete(Binding.Action.Bindings, I, 1);
        break;
      end;

  Binding.Free;
end;

function ActionOf(AObj: TTopazXObject): TTopazGUIAction;
begin
  if not Assigned(AObj) or not (TObject(AObj.TypData) is TTopazGUIAction) then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);

  Result := TTopazGUIAction(AObj.TypData);
end;

{ TTopazGUITaskBinding }

destructor TTopazGUITaskBinding.Destroy;
begin
  Root.Free;

  inherited Destroy;
end;

function ApplicationTaskProc(AEvent: PTopazUIEvent; AUserData: Pointer): Boolean;
begin
  TTopazGUITaskBinding(AUserData).Action.Execute;
  Result := True;
end;

procedure ApplicationTaskRelease(AUserData: Pointer);
begin
  TTopazGUITaskBinding(AUserData).Free;
end;

function GUIAPP_AddTask(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Action: TTopazGUIAction;
  Binding: TTopazGUITaskBinding;
begin
  Action := ActionOf(AArguments[1]);
  Binding := TTopazGUITaskBinding.Create;
  try
    Binding.Action := Action;
    Binding.Root := TTopazXHostCallback.Create(TTopazXVirtualMachine(AVM), nil,
      AArguments[1]);
    TopazApplication^.AddTask(Action.Text, @ApplicationTaskProc, Binding,
      @ApplicationTaskRelease);
  except
    on E: EArgumentException do begin
      Binding.Free;
      raise ETopazRuntimeError.Create(recFunctionCall,
        ['Application.AddTask', E.ClassName, E.Message]);
    end;
    on E: ERangeError do begin
      Binding.Free;
      raise ETopazRuntimeError.Create(recFunctionCall,
        ['Application.AddTask', E.ClassName, E.Message]);
    end;
    else begin
      Binding.Free;
      raise;
    end;
  end;
  Result := True;
end;

{ TTopazGUIAction }

constructor TTopazGUIAction.Create(AObject: TTopazXObject);
begin
  inherited Create(AObject);

  FVM := TTopazXVirtualMachine(AObject.Typ.VM);
  Enabled := True;
  Visible := True;
  Insert(Self, GUIActions, Length(GUIActions));
end;

destructor TTopazGUIAction.Destroy;
var
  I: SizeInt;
begin
  for I := 0 to High(GUIActions) do
    if GUIActions[I] = Self then begin
      Delete(GUIActions, I, 1);
      break;
    end;

  for I := 0 to High(Bindings) do
    Bindings[I].Action := nil;

  FOnExecute.Free;
  FOnUpdate.Free;
  for I := 0 to High(FObservers) do
    FObservers[I].Free;
  FRoot.Free;

  inherited Destroy;
end;

procedure TTopazGUIAction.EnsureRooted;
begin
  if not Assigned(FRoot) then
    FRoot := TTopazXHostCallback.Create(FVM, nil, Host);
end;

procedure TTopazGUIAction.SetHandler(AUpdate: Boolean; AFunction: TTopazXObject);
var
  Callback: TTopazXHostCallback;
begin
  Callback := TTopazXHostCallback.Create(FVM, AFunction, Host);

  if AUpdate then begin
    FOnUpdate.Free;
    FOnUpdate := Callback;
    FOnUpdateObject := AFunction;
  end else begin
    FOnExecute.Free;
    FOnExecute := Callback;
    FOnExecuteObject := AFunction;
  end;
end;

procedure TTopazGUIAction.Observe(AFunction: TTopazXObject);
begin
  Insert(TTopazXHostCallback.Create(FVM, AFunction, Host), FObservers, Length(FObservers));
  EnsureRooted;
end;

procedure TTopazGUIAction.Notify;
var
  I: SizeInt;
  Handled: Boolean;
begin
  if FNotifying then
    exit;

  FNotifying := True;
  try
    for I := 0 to High(FObservers) do
      FObservers[I].Call([Host], Handled);
  finally
    FNotifying := False;
  end;
end;

procedure TTopazGUIAction.Apply;
var
  I: SizeInt;
  El: PTopazUIElement;
begin
  for I := 0 to High(Bindings) do begin
    El := Bindings[I].Element;

    with El^.Properties do begin
      Enabled := Self.Enabled;
      Visible := Self.Visible;

      if Control in [ckCheckbox, ckRadio, ckSwitch] then
        Checked := Self.Checked;
    end;

    if (Text <> '') and (El^.Properties.Control in [ckLabel, ckButton, ckCheckbox, ckRadio, ckGroupBox]) then
      El^.SetText(Text);

    ElRefresh(El);
  end;

  Notify;
end;

procedure TTopazGUIAction.Bind(AElement: PTopazUIElement);
var
  Binding: TTopazGUIActionBinding;
begin
  if Assigned(AElement^.Properties.ActionRelease) then begin
    if (AElement^.Properties.ActionProc = @ActionBindingProc) and
       (TTopazGUIActionBinding(AElement^.Properties.ActionData).Action = Self) then
      exit;

    AElement^.Properties.ActionRelease(AElement^.Properties.ActionData);
    AElement^.Properties.ActionProc := nil;
    AElement^.Properties.ActionData := nil;
    AElement^.Properties.ActionRelease := nil;
  end;

  Binding := TTopazGUIActionBinding.Create;
  Binding.Action := Self;
  Binding.Element := AElement;
  Insert(Binding, Bindings, Length(Bindings));

  AElement^.Properties.ActionProc := @ActionBindingProc;
  AElement^.Properties.ActionData := Binding;
  AElement^.Properties.ActionRelease := @ActionBindingRelease;

  EnsureRooted;
  Apply;
end;

procedure TTopazGUIAction.Unbind(AElement: PTopazUIElement);
begin
  if Assigned(AElement^.Properties.ActionRelease) and
     (AElement^.Properties.ActionProc = @ActionBindingProc) and
     (TTopazGUIActionBinding(AElement^.Properties.ActionData).Action = Self) then begin
    AElement^.Properties.ActionRelease(AElement^.Properties.ActionData);
    AElement^.Properties.ActionProc := nil;
    AElement^.Properties.ActionData := nil;
    AElement^.Properties.ActionRelease := nil;
  end;
end;

function TTopazGUIAction.InList(AList: Pointer): Boolean;
var
  I: SizeInt;
begin
  for I := 0 to High(Lists) do
    if Lists[I] = AList then
      exit(True);

  Result := False;
end;

procedure TTopazGUIAction.Execute;
var
  Handled: Boolean;
begin
  if not Enabled then
    exit;

  Apply;

  if Assigned(FOnExecute) then
    FOnExecute.Call([Host], Handled);

  UpdateAll;
end;

procedure TTopazGUIAction.RunUpdate;
var
  Handled: Boolean;
begin
  if FBusy then
    exit;

  FBusy := True;
  try
    if Assigned(FOnUpdate) then
      FOnUpdate.Call([Host], Handled);

    Apply;
  finally
    FBusy := False;
  end;
end;

procedure TTopazGUIAction.UpdateAll;
var
  Others: array of TTopazGUIAction;
  I, J: SizeInt;
begin
  Others := nil;

  for I := 0 to High(GUIActions) do
    if (GUIActions[I] <> Self) then
      for J := 0 to High(Lists) do
        if GUIActions[I].InList(Lists[J]) then begin
          Insert(GUIActions[I], Others, Length(Others));
          break;
        end;

  RunUpdate;
  for I := 0 to High(Others) do
    Others[I].RunUpdate;
end;

function GUIAction_New(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Action: TTopazGUIAction;
begin
  Result := True;
  Action := ActionOf(AArguments[0]);
  Action.Text := UnicodeString(AArguments[1].Data);
  Action.Shortcut := UnicodeString(AArguments[3].Data);

  if Assigned(AArguments[2]) and (AArguments[2].Typ.WithoutAlias.Kind in [okEvent, okFunctionOverloads]) then
    Action.SetHandler(False, AArguments[2]);

  AResult := AArguments[0];
end;

function GUIAction_Execute(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ActionOf(AArguments[0]).Execute;
end;

function GUIAction_Update(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ActionOf(AArguments[0]).RunUpdate;
end;

function GUIAction_Detach(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ActionOf(AArguments[0]).Unbind(ElOf(AArguments[1]));
end;

function GUIAction_Observe(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  if Assigned(AArguments[1]) and (AArguments[1].Typ.WithoutAlias.Kind in [okEvent, okFunctionOverloads]) then
    ActionOf(AArguments[0]).Observe(AArguments[1]);
end;

function GUIAction_GetText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := NewText(AVM, ActionOf(AArguments[0]).Text);
end;

function GUIAction_SetText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ActionOf(AArguments[0]).Text := UnicodeString(AArguments[1].Data);
  ActionOf(AArguments[0]).Apply;
end;

function GUIAction_GetShortcut(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := NewText(AVM, ActionOf(AArguments[0]).Shortcut);
end;

function GUIAction_SetShortcut(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ActionOf(AArguments[0]).Shortcut := UnicodeString(AArguments[1].Data);
end;

function GUIAction_GetEnabled(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(AVM.CreateObjectBoolean(ActionOf(AArguments[0]).Enabled));
end;

function GUIAction_SetEnabled(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ActionOf(AArguments[0]).Enabled := Boolean(AArguments[1].Data^);
  ActionOf(AArguments[0]).Apply;
end;

function GUIAction_GetVisible(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(AVM.CreateObjectBoolean(ActionOf(AArguments[0]).Visible));
end;

function GUIAction_SetVisible(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ActionOf(AArguments[0]).Visible := Boolean(AArguments[1].Data^);
  ActionOf(AArguments[0]).Apply;
end;

function GUIAction_GetChecked(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(AVM.CreateObjectBoolean(ActionOf(AArguments[0]).Checked));
end;

function GUIAction_SetChecked(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ActionOf(AArguments[0]).Checked := Boolean(AArguments[1].Data^);
  ActionOf(AArguments[0]).Apply;
end;

function GUIAction_GetOnExecute(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := ActionOf(AArguments[0]).OnExecuteObject;
  if not Assigned(AResult) then
    AResult := TTopazXObject(AVM.CreateObjectBoolean(False));
end;

function GUIAction_SetOnExecute(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ActionOf(AArguments[0]).SetHandler(False, AArguments[1]);
end;

function GUIAction_GetOnUpdate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := ActionOf(AArguments[0]).OnUpdateObject;
  if not Assigned(AResult) then
    AResult := TTopazXObject(AVM.CreateObjectBoolean(False));
end;

function GUIAction_SetOnUpdate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ActionOf(AArguments[0]).SetHandler(True, AArguments[1]);
end;

{ TTopazXTypeGUIAction }

constructor TTopazXTypeGUIAction.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;

  FVM := AVM;
  FCustomName := 'ACTION';
end;

procedure TTopazXTypeGUIAction.Setup;
var
  StrType, BoolType, AutoType, FuncType: TTopazXType;
begin
  inherited Setup;

  StrType := VM.BasicTypeByKind(okUnicodeString);
  BoolType := VM.BasicTypeByKind(okBoolean);
  AutoType := VM.BasicTypeByKind(okAuto);
  FuncType := VM.BasicTypeByKind(okFunctionOverloads);

  Fields.AddField(TTopazXTypeComponentField.Create('DATA', VM.BasicTypeByKind(okPointer), False, nil, nil));
  NativeProperty(VM, Self, 'TEXT', StrType, @GUIAction_GetText, @GUIAction_SetText);
  NativeProperty(VM, Self, 'SHORTCUT', StrType, @GUIAction_GetShortcut, @GUIAction_SetShortcut);
  NativeProperty(VM, Self, 'ENABLED', BoolType, @GUIAction_GetEnabled, @GUIAction_SetEnabled);
  NativeProperty(VM, Self, 'VISIBLE', BoolType, @GUIAction_GetVisible, @GUIAction_SetVisible);
  NativeProperty(VM, Self, 'CHECKED', BoolType, @GUIAction_GetChecked, @GUIAction_SetChecked);
  NativeProperty(VM, Self, 'ONEXECUTE', FuncType, @GUIAction_GetOnExecute, @GUIAction_SetOnExecute);
  NativeProperty(VM, Self, 'ONUPDATE', FuncType, @GUIAction_GetOnUpdate, @GUIAction_SetOnUpdate);

  NativeMethod(Self, 'NEW', @GUIAction_New, Self,
    ['TEXT', 'EXECUTE', 'SHORTCUT'], [StrType, AutoType, StrType], 1, True);
  NativeMethod(Self, 'EXECUTE', @GUIAction_Execute, nil, [], []);
  NativeMethod(Self, 'UPDATE', @GUIAction_Update, nil, [], []);
  NativeMethod(Self, 'OBSERVE', @GUIAction_Observe, nil, ['HANDLER'], [AutoType]);
  NativeMethod(Self, 'DETACH', @GUIAction_Detach, nil, ['ELEMENT'], [AutoType]);
end;

function TTopazXTypeGUIAction.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

procedure TTopazXTypeGUIAction.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);

  AObject.TypData := TTopazGUIAction.Create(AObject);
end;

procedure TTopazXTypeGUIAction.FinalizeObject(AObject: TTopazXObject);
begin
  TTopazGUIAction(AObject.TypData).Free;
  AObject.TypData := nil;

  inherited FinalizeObject(AObject);
end;

{ TTopazGUIAnimation }

constructor TTopazGUIAnimation.Create(AObject: TTopazXObject);
begin
  inherited Create(AObject);

  FVM := TTopazXVirtualMachine(AObject.Typ.VM);
  Duration := 300;
  Easing := 'ease';
  Direction := 'normal';
  Loops := 1;
end;

destructor TTopazGUIAnimation.Destroy;
var
  I: SizeInt;
begin
  Stop;
  FOnUpdate.Free;
  FOnEnd.Free;
  FEasingImpl.Free;
  for I := 0 to High(FOldEasings) do
    FOldEasings[I].Free;

  inherited Destroy;
end;

procedure TTopazGUIAnimation.Release;
begin
  FreeAndNil(FRoot);
end;

procedure TTopazGUIAnimation.SetHandler(AEnd: Boolean; AFunction: TTopazXObject);
var
  Callback: TTopazXHostCallback;
begin
  Callback := nil;
  if Assigned(AFunction) and (AFunction.Typ.WithoutAlias.Kind in [okEvent, okFunctionOverloads]) then
    Callback := TTopazXHostCallback.Create(FVM, AFunction, Host)
  else
    AFunction := nil;

  if AEnd then begin
    FOnEnd.Free;
    FOnEnd := Callback;
    FOnEndObject := AFunction;
  end else begin
    FOnUpdate.Free;
    FOnUpdate := Callback;
    FOnUpdateObject := AFunction;
  end;
end;

procedure TTopazGUIAnimation.SetEasingFunction(AFunction: TTopazXObject);
var
  Impl: TTopazGUIEasing;
begin
  Impl := nil;
  if IsFunctionObject(AFunction) then
    Impl := MakeGUIEasing(FVM, AFunction, Host);

  if Assigned(FEasingImpl) then begin
    SetLength(FOldEasings, Length(FOldEasings) + 1);
    FOldEasings[High(FOldEasings)] := FEasingImpl;
  end;
  FEasingImpl := Impl;

  FHasCustomEasing := Assigned(Impl);
  if FHasCustomEasing then begin
    FCustomEasing := TTopazUIAnimationCubicBezier.FromFunction(@Impl.Evaluate);
    FEasingObject := AFunction;
  end else
    FEasingObject := nil;
end;

procedure TTopazGUIAnimation.AddKeyframe(AProgress, AValue: Double;
  const AEasing: UnicodeString);
var
  Ignored: TTopazUIAnimationCubicBezier;
  N: SizeInt;
begin
  if (AProgress < 0) or (AProgress > 1) or IsNan(AProgress) then
    raise EArgumentOutOfRangeException.Create(
        TopazMessage(tmKeyframeProgressMustBeBetween0And));
  if IsNan(AValue) or IsInfinite(AValue) then
    raise EArgumentException.Create(TopazMessage(tmKeyframeValueMustBeAFiniteNumber));
  if not TopazUIParseEasing(AEasing, Ignored) then
    raise EArgumentException.Create(TopazMessage(tmUnknownEasing, [AEasing]));

  N := Length(FKeyframes);
  SetLength(FKeyframes, N + 1);
  FKeyframes[N].Progress := AProgress;
  FKeyframes[N].Value := AValue;
  FKeyframes[N].Easing := AEasing;
end;

procedure TTopazGUIAnimation.ClearKeyframes;
begin
  FKeyframes := nil;
end;

procedure TTopazGUIAnimation.CallHandler(ACallback: TTopazXHostCallback;
  AWithValue: Boolean);
var
  Handled: Boolean;
  ValueObject: TTopazXObject;
begin
  if not Assigned(ACallback) then
    exit;

  if AWithValue then begin
    ValueObject := TTopazXObject(NewDouble(FVM, FValue));
    FVM.GC.AddRoot(ValueObject);
    try
      ACallback.Call([Host, ValueObject], Handled);
    finally
      FVM.GC.RemoveRoot(ValueObject);
    end;
  end else
    ACallback.Call([Host], Handled);
end;

procedure TTopazGUIAnimation.Tick;
begin
  if Assigned(FAnim) then
    FProgress := FAnim.Progress;
  CallHandler(FOnUpdate, True);
end;

procedure TTopazGUIAnimation.Finished;
begin
  FRunning := False;
  FAnim := nil;
  FProgress := 1;
  try
    CallHandler(FOnEnd, False);
  finally
    if not FRunning then
      Release;
  end;
end;

procedure TTopazGUIAnimation.Start;
var
  Ease, KeyEase: TTopazUIAnimationCubicBezier;
  Dir: TTopazUIAnimationDirection;
  Count: Int64;
  I, First: SizeInt;
begin
  if FHasCustomEasing then
    Ease := FCustomEasing
  else if not TopazUIParseEasing(Easing, Ease) then
    raise EArgumentException.Create(TopazMessage(tmUnknownEasing, [Easing]));

  case TopazLowerCase(Trim(Direction)) of
    '', 'normal': Dir := adNormal;
    'reverse': Dir := adReverse;
    'alternate': Dir := adAlternate;
    'alternate-reverse', 'alternatereverse': Dir := adAlternateReverse;
  else
    raise EArgumentException.Create(TopazMessage(tmUnknownAnimationDirection, [Direction]));
  end;

  Count := Loops;
  if Count = 0 then
    Count := 1
  else if Count < 0 then
    Count := ANIM_INFINITE_LOOPS;

  Stop;

  FValue := 0;
  if Length(FKeyframes) > 0 then begin
    First := 0;
    for I := 1 to High(FKeyframes) do
      if FKeyframes[I].Progress < FKeyframes[First].Progress then
        First := I;
    FValue := FKeyframes[First].Value;
  end;

  FAnim := TopazApplication^.Animations.CreateKeyframeAnimation(
    PDouble(@FValue), Math.Max(0.0, Duration) / 1000);

  if Length(FKeyframes) = 0 then begin
    FAnim.AddKeyframe(0.0, 0.0, Ease);
    FAnim.AddKeyframe(1.0, 1.0);
  end else
    for I := 0 to High(FKeyframes) do begin
      if FKeyframes[I].Easing = '' then
        KeyEase := Ease
      else
        TopazUIParseEasing(FKeyframes[I].Easing, KeyEase);
      FAnim.AddKeyframe(FKeyframes[I].Progress, FKeyframes[I].Value, KeyEase);
    end;

  FAnim
    .SetDelay(Math.Max(0.0, Delay) / 1000)
    .SetLoop(Integer(Count))
    .SetDirection(Dir)
    .SetRedrawProc(@Tick)
    .SetFinishedProc(@Finished);

  FRunning := True;
  FProgress := 0;
  if not Assigned(FRoot) then
    FRoot := TTopazXHostCallback.Create(FVM, nil, Host);
  TopazUIRequestAnimationFrames;
end;

procedure TTopazGUIAnimation.Stop;
begin
  if Assigned(FAnim) and IsTopazApplicationInitialized and
    Assigned(TopazApplication^.Animations) then
    TopazApplication^.Animations.Stop(@FValue);
  FAnim := nil;
  FRunning := False;
  Release;
end;

function AnimationOf(AObj: TTopazXObject): TTopazGUIAnimation;
begin
  if not Assigned(AObj) or not (TObject(AObj.TypData) is TTopazGUIAnimation) then
    raise Exception.Create(TopazMessage(tmArgumentIsNotAnInitializedAnimation));
  Result := TTopazGUIAnimation(AObj.TypData);
end;

function GUIAnimation_New(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  D: Double;
begin
  Result := True;
  if ObjDbl(TTopazXVirtualMachine(AVM), AArguments[1], D) and (D > 0) then
    AnimationOf(AArguments[0]).Duration := D;
  AResult := AArguments[0];
end;

function GUIAnimation_AddKeyframe(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  P, V: Double;
begin
  Result := True;
  if not ObjDbl(TTopazXVirtualMachine(AVM), AArguments[1], P) or
    not ObjDbl(TTopazXVirtualMachine(AVM), AArguments[2], V) then
    raise EArgumentException.Create(TopazMessage(tmKeyframeProgressAndValueMustBeNumbers));
  AnimationOf(AArguments[0]).AddKeyframe(P, V, UnicodeString(AArguments[3].Data));
  AResult := AArguments[0];
end;

function GUIAnimation_ClearKeyframes(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AnimationOf(AArguments[0]).ClearKeyframes;
end;

function GUIAnimation_Start(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AnimationOf(AArguments[0]).Start;
  AResult := AArguments[0];
end;

function GUIAnimation_Stop(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AnimationOf(AArguments[0]).Stop;
end;

function GUIAnimation_GetDuration(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(NewDouble(AVM, AnimationOf(AArguments[0]).Duration));
end;

function GUIAnimation_SetDuration(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  D: Double;
begin
  Result := True;
  if ObjDbl(TTopazXVirtualMachine(AVM), AArguments[1], D) then
    AnimationOf(AArguments[0]).Duration := D;
end;

function GUIAnimation_GetDelay(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(NewDouble(AVM, AnimationOf(AArguments[0]).Delay));
end;

function GUIAnimation_SetDelay(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  D: Double;
begin
  Result := True;
  if ObjDbl(TTopazXVirtualMachine(AVM), AArguments[1], D) then
    AnimationOf(AArguments[0]).Delay := D;
end;

function GUIAnimation_GetEasing(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := NewText(AVM, AnimationOf(AArguments[0]).Easing);
end;

function GUIAnimation_SetEasing(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Ignored: TTopazUIAnimationCubicBezier;
begin
  Result := True;
  if not TopazUIParseEasing(UnicodeString(AArguments[1].Data), Ignored) then
    raise EArgumentException.Create(
        TopazMessage(tmUnknownEasing, [UnicodeString(AArguments[1].Data)]));
  AnimationOf(AArguments[0]).Easing := UnicodeString(AArguments[1].Data);
  AnimationOf(AArguments[0]).SetEasingFunction(nil);
end;

function GUIAnimation_GetEasingFunction(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := AnimationOf(AArguments[0]).EasingObject;
  if not Assigned(AResult) then
    AResult := TTopazXObject(AVM.CreateObjectBoolean(False));
end;

function GUIAnimation_SetEasingFunction(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AnimationOf(AArguments[0]).SetEasingFunction(AArguments[1]);
end;

function GUIAnimation_GetDirection(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := NewText(AVM, AnimationOf(AArguments[0]).Direction);
end;

function GUIAnimation_SetDirection(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AnimationOf(AArguments[0]).Direction := UnicodeString(AArguments[1].Data);
end;

function GUIAnimation_GetLoops(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(NewInteger(AVM, AnimationOf(AArguments[0]).Loops));
end;

function GUIAnimation_SetLoops(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AnimationOf(AArguments[0]).Loops := PInt64(AArguments[1].Data)^;
end;

function GUIAnimation_GetValue(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(NewDouble(AVM, AnimationOf(AArguments[0]).Value));
end;

function GUIAnimation_GetProgress(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(NewDouble(AVM, AnimationOf(AArguments[0]).Progress));
end;

function GUIAnimation_GetRunning(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(AVM.CreateObjectBoolean(AnimationOf(AArguments[0]).Running));
end;

function GUIAnimation_GetOnUpdate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := AnimationOf(AArguments[0]).OnUpdateObject;
  if not Assigned(AResult) then
    AResult := TTopazXObject(AVM.CreateObjectBoolean(False));
end;

function GUIAnimation_SetOnUpdate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AnimationOf(AArguments[0]).SetHandler(False, AArguments[1]);
end;

function GUIAnimation_GetOnEnd(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := AnimationOf(AArguments[0]).OnEndObject;
  if not Assigned(AResult) then
    AResult := TTopazXObject(AVM.CreateObjectBoolean(False));
end;

function GUIAnimation_SetOnEnd(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AnimationOf(AArguments[0]).SetHandler(True, AArguments[1]);
end;

{ TTopazXTypeGUIAnimation }

constructor TTopazXTypeGUIAnimation.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;

  FVM := AVM;
  FCustomName := 'ANIMATION';
end;

procedure TTopazXTypeGUIAnimation.Setup;
var
  StrType, BoolType, DoubleType, IntType, FuncType: TTopazXType;
begin
  inherited Setup;

  StrType := VM.BasicTypeByKind(okUnicodeString);
  BoolType := VM.BasicTypeByKind(okBoolean);
  DoubleType := VM.BasicTypeByKind(okDouble);
  IntType := VM.BasicTypeByKind(okInt64);
  FuncType := VM.BasicTypeByKind(okFunctionOverloads);

  Fields.AddField(TTopazXTypeComponentField.Create('DATA', VM.BasicTypeByKind(okPointer), False, nil, nil));
  NativeProperty(VM, Self, 'DURATION', DoubleType, @GUIAnimation_GetDuration, @GUIAnimation_SetDuration);
  NativeProperty(VM, Self, 'DELAY', DoubleType, @GUIAnimation_GetDelay, @GUIAnimation_SetDelay);
  NativeProperty(VM, Self, 'EASING', StrType, @GUIAnimation_GetEasing, @GUIAnimation_SetEasing);
  NativeProperty(VM, Self, 'EASINGFUNCTION', FuncType, @GUIAnimation_GetEasingFunction,
    @GUIAnimation_SetEasingFunction);
  NativeProperty(VM, Self, 'DIRECTION', StrType, @GUIAnimation_GetDirection, @GUIAnimation_SetDirection);
  NativeProperty(VM, Self, 'LOOPS', IntType, @GUIAnimation_GetLoops, @GUIAnimation_SetLoops);
  NativeProperty(VM, Self, 'VALUE', DoubleType, @GUIAnimation_GetValue, nil);
  NativeProperty(VM, Self, 'PROGRESS', DoubleType, @GUIAnimation_GetProgress, nil);
  NativeProperty(VM, Self, 'RUNNING', BoolType, @GUIAnimation_GetRunning, nil);
  NativeProperty(VM, Self, 'ONUPDATE', FuncType, @GUIAnimation_GetOnUpdate, @GUIAnimation_SetOnUpdate);
  NativeProperty(VM, Self, 'ONEND', FuncType, @GUIAnimation_GetOnEnd, @GUIAnimation_SetOnEnd);

  NativeMethod(Self, 'NEW', @GUIAnimation_New, Self, ['DURATION'], [DoubleType], 1, True);
  NativeMethod(Self, 'ADDKEYFRAME', @GUIAnimation_AddKeyframe, Self,
    ['PROGRESS', 'VALUE', 'EASING'], [DoubleType, DoubleType, StrType], 1);
  NativeMethod(Self, 'CLEARKEYFRAMES', @GUIAnimation_ClearKeyframes, nil, [], []);
  NativeMethod(Self, 'START', @GUIAnimation_Start, Self, [], []);
  NativeMethod(Self, 'STOP', @GUIAnimation_Stop, nil, [], []);
end;

function TTopazXTypeGUIAnimation.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

procedure TTopazXTypeGUIAnimation.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);

  AObject.TypData := TTopazGUIAnimation.Create(AObject);
end;

procedure TTopazXTypeGUIAnimation.FinalizeObject(AObject: TTopazXObject);
begin
  TTopazGUIAnimation(AObject.TypData).Free;
  AObject.TypData := nil;

  inherited FinalizeObject(AObject);
end;

function GUIActionList_Add(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Action: TTopazGUIAction;
begin
  Result := True;
  Action := ActionOf(AArguments[1]);

  if not Action.InList(AArguments[0]) then
    Insert(Pointer(AArguments[0]), Action.Lists, Length(Action.Lists));

  Action.EnsureRooted;
  AResult := AArguments[1];
end;

function GUIActionList_Remove(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Action: TTopazGUIAction;
  I: SizeInt;
begin
  Result := True;
  Action := ActionOf(AArguments[1]);

  for I := 0 to High(Action.Lists) do
    if Action.Lists[I] = Pointer(AArguments[0]) then begin
      Delete(Action.Lists, I, 1);
      break;
    end;
end;

function GUIActionList_Update(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Members: array of TTopazGUIAction;
  I: SizeInt;
begin
  Result := True;
  Members := nil;

  for I := 0 to High(GUIActions) do
    if GUIActions[I].InList(AArguments[0]) then
      Insert(GUIActions[I], Members, Length(Members));

  for I := 0 to High(Members) do
    Members[I].RunUpdate;
end;

function GUIActionList_GetCount(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  I, N: SizeInt;
begin
  Result := True;
  N := 0;

  for I := 0 to High(GUIActions) do
    if GUIActions[I].InList(AArguments[0]) then
      Inc(N);

  AResult := TTopazXObject(NewInteger(AVM, N));
end;

{ TTopazXTypeGUIActionList }

constructor TTopazXTypeGUIActionList.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;

  FVM := AVM;
  FCustomName := 'ACTIONLIST';
end;

procedure TTopazXTypeGUIActionList.Setup;
var
  ActionType: TTopazXType;
begin
  inherited Setup;

  ActionType := TTopazXType(VM.Modules[TopazGUIHashModule].Types[Hash('ACTION')]);

  Fields.AddField(TTopazXTypeComponentField.Create('DATA', VM.BasicTypeByKind(okPointer), False, nil, nil));
  NativeProperty(VM, Self, 'COUNT', VM.BasicTypeByKind(okInt64), @GUIActionList_GetCount, nil);
  NativeMethod(Self, 'ADD', @GUIActionList_Add, ActionType, ['ACTION'], [ActionType]);
  NativeMethod(Self, 'REMOVE', @GUIActionList_Remove, nil, ['ACTION'], [ActionType]);
  NativeMethod(Self, 'UPDATE', @GUIActionList_Update, nil, [], []);
end;

function TTopazXTypeGUIActionList.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

procedure TTopazXTypeGUIActionList.FinalizeObject(AObject: TTopazXObject);
var
  I, J: SizeInt;
begin
  for I := 0 to High(GUIActions) do
    for J := 0 to High(GUIActions[I].Lists) do
      if GUIActions[I].Lists[J] = Pointer(AObject) then begin
        Delete(GUIActions[I].Lists, J, 1);
        break;
      end;

  inherited FinalizeObject(AObject);
end;

function GUIElement_GetAction(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  El: PTopazUIElement;
begin
  Result := True;
  El := ElOf(AArguments[0]);

  if (El^.Properties.ActionProc = @ActionBindingProc) and
     Assigned(TTopazGUIActionBinding(El^.Properties.ActionData).Action) then
    AResult := TTopazGUIActionBinding(El^.Properties.ActionData).Action.Host
  else
    AResult := TTopazXObject.New(TTopazXVirtualMachine(AVM),
      TTopazXType(TTopazXVirtualMachine(AVM).Modules[TopazGUIHashModule].Types[Hash('ACTION')]));
end;

function GUIElement_SetAction(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  ActionOf(AArguments[1]).Bind(ElOf(AArguments[0]));
end;

type

  { TTopazXTypeGUIWindow }

  TTopazXTypeGUIWindow = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;

    procedure Setup; override;

    function DefaultValue: TTopazXObject; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
  end;

function GUIWindow_Show(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.Show;
end;

function GUIWindow_Hide(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.Hide;
end;

function GUIWindow_BeginMove(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.BeginMove;
end;

function GUIWindow_Minimize(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.Minimize;
end;

function GUIWindow_ToggleZoom(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.ToggleZoom;
end;

function GUIWindow_SetTitlebarHeight(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.SetTitlebarHeight(PInt64(AArguments[1].Data)^);
end;

function GUIWindow_SetCaptionAreas(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.SetCaptionAreas(
    UnicodeString(AArguments[1].Data));
end;

function GUIWindow_SetTitlebarCaption(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.SetTitlebarCaption(
    PBoolean(AArguments[1].Data)^, PInt64(AArguments[2].Data)^);
end;

function GUIWindow_TitlebarMetrics(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := NewText(AVM, PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.TitlebarMetrics(
    PBoolean(AArguments[1].Data)^));
end;

function GUIWindow_IsZoomed(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(TTopazXVirtualMachine(AVM).CreateObjectBoolean(
    PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.IsZoomed));
end;

function GUIWindow_IsActive(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(TTopazXVirtualMachine(AVM).CreateObjectBoolean(
    PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.IsActive));
end;

function GUIWindow_ShowRelative(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.ShowRelative(
    ElOf(AArguments[1]), AD(AArguments, 2), AD(AArguments, 3),
    AD(AArguments, 4), AD(AArguments, 5));
  Result := True;
end;

function GUIWindow_ShowHintRelative(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Wnd: PTopazUIWindow;
begin
  Wnd := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data);
  if Wnd^.Focusable then
    raise EInvalidOperation.Create(TopazMessage(tmAHintWindowMustNotBeFocusable));
  Wnd^.PassivePopup := True;
  try
    Wnd^.ShowRelative(ElOf(AArguments[1]), AD(AArguments, 2), AD(AArguments, 3),
      AD(AArguments, 4), AD(AArguments, 5));
  except
    Wnd^.Hide;
    raise;
  end;
  Result := True;
end;

function GUIWindow_ShowToolRelative(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Wnd: PTopazUIWindow;
begin
  Wnd := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data);
  if Wnd^.Focusable then
    raise EInvalidOperation.Create(TopazMessage(tmAToolPopupMustNotBeFocusable));
  Wnd^.PassivePopup := True;
  Wnd^.PassiveClickable := True;
  try
    Wnd^.ShowRelative(ElOf(AArguments[1]), AD(AArguments, 2), AD(AArguments, 3),
      AD(AArguments, 4), AD(AArguments, 5));
  except
    Wnd^.Hide;
    raise;
  end;
  Result := True;
end;

function GUIWindow_MeasureTextWidth(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Block: TTopazUIElementTextBlock;
  Text: TTopazUIElementText;
begin
  Block.Init;
  Text.Init;
  Text.Content := UnicodeString(AArguments[1].Data);
  Text.Visible := True;
  Text.Font.Size := AD(AArguments, 2);
  Block.AddText(Text);
  AResult := TTopazXObject(NewDouble(AVM, 
    TopazUIMeasureText(Block, 0).X));
  Result := True;
end;

function GUIWindow_HasVisibleText(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
  I: SizeInt;
  Visible: Boolean;
begin
  Text := UnicodeString(AArguments[1].Data);
  Visible := False;
  for I := 1 to Length(Text) do
    if not TCharacter.IsWhiteSpace(Text[I]) and
      not (Ord(Text[I]) in [0..31, 127..159]) then begin
      Visible := True;
      break;
    end;
  AResult := TTopazXObject(TTopazXVirtualMachine(AVM).CreateObjectBoolean(Visible));
  Result := True;
end;

function GUIWindow_SetAnimationOpacity(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Value: Int64;
begin
  Value := PInt64(AArguments[1].Data)^;
  if (Value < 0) or (Value > 255) then
    raise EArgumentOutOfRangeException.Create(
        TopazMessage(tmAnimationOpacityMustBeBetween0And));
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.SetAnimationOpacity(Byte(Value));
  Result := True;
end;

function GUIWindow_FadeIn(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.FadeIn(PInt64(AArguments[1].Data)^);
  Result := True;
end;

function GUIWindow_ShowAtScreen(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.ShowAtScreen(
    PInt64(AArguments[1].Data)^, PInt64(AArguments[2].Data)^,
    Boolean(AArguments[3].Data^));
  Result := True;
end;

function GUIWindow_NavigationKey(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Key, Normalized: Int64;
begin
  Key := PInt64(AArguments[1].Data)^;
  Normalized := 0;
  {$ifdef DARWIN}
  case Key of
    53: Normalized := 27;
    123: Normalized := 37;
    124: Normalized := 39;
    125: Normalized := 40;
    126: Normalized := 38;
    36, 76: Normalized := 13;
    49: Normalized := 32;
  end;
  {$else}
  case Key of
    13, 27, 32, 37, 38, 39, 40: Normalized := Key;
  end;
  {$endif}
  AResult := TTopazXObject(NewInteger(AVM, Normalized));
  Result := True;
end;

function GUIWindow_Close(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.Close;
end;

function GUIWindow_Center(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.Center(Boolean(AArguments[1].Data^));
end;

function GUIWindow_CenterOnMonitor(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Mode: UnicodeString;
  Index: Integer;
begin
  Result := True;
  Mode := TopazLowerCase(UnicodeString(AArguments[1].Data));
  if (Mode = 'active') or (Mode = 'activewindow') then
    Index := 1
  else if (Mode = 'cursor') or (Mode = 'mouse') or (Mode = 'pointer') then
    Index := 2
  else
    Index := 0;
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.CenterOnMonitor(Index);
end;

function GUIWindow_Resize(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  Wnd: PTopazUIWindow;
begin
  Wnd := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data);
  if PInt64(AArguments[1].Data)^ < 1 then
    raise EArgumentOutOfRangeException.Create(TopazMessage(tmWindowWidthMustBePositive));
  if PInt64(AArguments[2].Data)^ < 1 then
    raise EArgumentOutOfRangeException.Create(TopazMessage(tmWindowHeightMustBePositive));

  Wnd^.Base.Box.Width := PInt64(AArguments[1].Data)^;
  Wnd^.Base.Box.Height := PInt64(AArguments[2].Data)^;
  Wnd^.Update([wupBoxBounds]);
  Result := True;
end;

function GUIWindow_GetPPI(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  Typ: TTopazXType;
begin
  Result := True;
  Typ := VM.BasicTypeByKind(okWord);
  AResult := TTopazXObject.New(VM, Typ);
  UInt16(AResult.Data^) := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.PPI;
end;

function GUIWindow_GetMousePosition(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  Typ: TTopazXTypeMap;
begin
  Result := True;
  Typ := TTopazXTypeMap(VM.GetGlobalType(TopazGUIHashPropertyMap));
  AResult := TTopazXObject.New(VM, Typ);
  with PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^ do
    TTopazXTypeMap(AResult.Typ).SetObjectItems(AResult, [
      TTopazXObject(VM.CreateObjectUnicode('X')), TTopazXObject(NewInteger(VM, MousePosition.X)),
      TTopazXObject(VM.CreateObjectUnicode('Y')), TTopazXObject(NewInteger(VM, MousePosition.Y))
    ]);
  TTopazXTypeMapData(AResult.TypData).Frozen := True;
end;

function GUIWindow_GetTitle(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := NewText(AVM, PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.Titlebar.Title);
end;

function GUIWindow_SetTitle(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  with PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^ do begin
    Titlebar.Title := UnicodeString(AArguments[1].Data);
    Update([wupTitle]);
  end;
end;

function GUIWindow_GetResizeable(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(AVM.CreateObjectBoolean(PTopazUIWindow(
    PTopazXObject(AArguments[0].Data)[0].Data)^.Resizeable));
end;

function GUIWindow_SetResizeable(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  with PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^ do begin
    Resizeable := Boolean(AArguments[1].Data^);
    Update([wupResizeable]);
  end;
end;

function GUIWindow_GetMinWidth(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(AVM.CreateObjectLongInteger(PTopazUIWindow(
    PTopazXObject(AArguments[0].Data)[0].Data)^.MinWidth));
end;

function GUIWindow_SetMinWidth(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  with PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^ do begin
    MinWidth := Max(0, PInt64(AArguments[1].Data)^);
    if Base.Box.Width < MinWidth then
      Base.Box.Width := MinWidth;
    Update([wupBoxBounds]);
  end;
end;

function GUIWindow_GetMinHeight(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(AVM.CreateObjectLongInteger(PTopazUIWindow(
    PTopazXObject(AArguments[0].Data)[0].Data)^.MinHeight));
end;

function GUIWindow_SetMinHeight(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  with PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^ do begin
    MinHeight := Max(0, PInt64(AArguments[1].Data)^);
    if Base.Box.Height < MinHeight then
      Base.Box.Height := MinHeight;
    Update([wupBoxBounds]);
  end;
end;

function GUIWindow_GetModal(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(AVM.CreateObjectBoolean(PTopazUIWindow(
    PTopazXObject(AArguments[0].Data)[0].Data)^.Modal));
end;

function GUIWindow_SetModal(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.Modal := Boolean(AArguments[1].Data^);
end;

function GUIWindow_GetTouchMode(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  if PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.Base.TouchMode = etmAdvanced then
    AResult := TTopazXObject(NewText(AVM, 'Advanced'))
  else
    AResult := TTopazXObject(NewText(AVM, 'Simple'));
end;

function GUIWindow_SetTouchMode(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Name: UnicodeString;
begin
  Result := True;
  Name := TopazLowerCase(UnicodeString(AArguments[1].Data));
  with PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^ do begin
    if Name = 'simple' then
      Base.TouchMode := etmSimple
    else if Name = 'advanced' then
      Base.TouchMode := etmAdvanced
    else
      raise EArgumentOutOfRangeException.Create(
        'TouchMode must be ''Simple'' or ''Advanced''.');
    Update([wupTouchMode]);
  end;
end;

function GUIWindow_GetFocusable(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(AVM.CreateObjectBoolean(PTopazUIWindow(
    PTopazXObject(AArguments[0].Data)[0].Data)^.Focusable));
end;

function GUIWindow_SetFocusable(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.Focusable := Boolean(AArguments[1].Data^);
end;

function GUIWindow_GetTopmost(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(AVM.CreateObjectBoolean(PTopazUIWindow(
    PTopazXObject(AArguments[0].Data)[0].Data)^.Topmost));
end;

function GUIWindow_SetTopmost(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  with PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^ do begin
    Topmost := Boolean(AArguments[1].Data^);
    Update([wupTopmost]);
  end;
end;

function GUIWindow_GetFullScreen(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(AVM.CreateObjectBoolean(PTopazUIWindow(
    PTopazXObject(AArguments[0].Data)[0].Data)^.IsFullScreen));
end;

function GUIWindow_SetFullScreen(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.SetFullScreen(Boolean(AArguments[1].Data^));
end;

function GUIWindow_ToggleFullScreen(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  with PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^ do
    SetFullScreen(not IsFullScreen);
end;

function GUIWindow_GetEffects(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
const
  Names: array[Ord(Low(TTopazUIWindowEffect))..Ord(High(TTopazUIWindowEffect))] of UnicodeString =
    ('Dark', 'Shadow', 'Blur', 'Backdrop', 'TaskbarInvisible', 'NoAnimations', 'NoIcon');
var
  VM: TTopazXVirtualMachine absolute AVM;
  Wnd: PTopazUIWindow;
  Effect: TTopazUIWindowEffect;
  Items: TTopazXObjectArray;
  I: SizeInt;
begin
  Wnd := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data);
  SetLength(Items, Length(Names) * 2);
  I := 0;

  for Effect := Low(TTopazUIWindowEffect) to High(TTopazUIWindowEffect) do begin
    Items[I] := TTopazXObject(NewText(VM, Names[Ord(Effect)]));
    Items[I + 1] := TTopazXObject(VM.CreateObjectBoolean(Effect in Wnd^.Effects));
    Inc(I, 2);
  end;

  AResult := TTopazXObject.New(VM, TTopazXType(AVM.GetGlobalType(TopazGUIHashPropertyMap)));
  TTopazXTypeMap(AResult.Typ).SetObjectItems(AResult, Items);
  TTopazXTypeMapData(AResult.TypData).Frozen := True;
  Result := True;
end;

function GUIWindow_SetEffects(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  Wnd: PTopazUIWindow;
  Values: TTopazXTypeMapData;
  Effects: TTopazUIWindowEffects;
  Effect: TTopazUIWindowEffect;
  I: SizeInt;
  Enabled: Boolean;
  Name: UnicodeString;
begin
  Wnd := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data);
  Values := TTopazXTypeMapData(AArguments[1].TypData);
  Effects := Wnd^.Effects;

  for I := 0 to High(Values.Entries) do begin
    if not Assigned(Values.Entries[I].Key) then
      continue;
    if not Assigned(Values.Entries[I].Value) then
      raise EArgumentException.Create(TopazMessage(tmWindowEffectsRequireANameAndA));
    if not IsStringKind(Values.Entries[I].Key.TargetType.Kind) then
      raise EArgumentException.Create(TopazMessage(tmWindowEffectNamesMustBeStrings));

    Name := TopazLowerCase(UnicodeString(Values.Entries[I].Key.Data));
    case Name of
      'dark': Effect := weDark;
      'shadow': Effect := weShadow;
      'blur': Effect := weBlur;
      'backdrop': Effect := weBackdrop;
      'taskbarinvisible': Effect := weTaskbarInvisible;
      'noanimations': Effect := weNoAnimations;
      'noicon': Effect := weNoIcon;
    else
      raise EArgumentException.Create(TopazMessage(tmUnknownWindowEffect, [Name]));
    end;

    if not ObjBool(VM, Values.Entries[I].Value, Enabled) then
      raise EArgumentException.Create(
          TopazMessage(tmWindowEffectRequiresABooleanValue, [Name]));

    if Enabled then
      Include(Effects, Effect)
    else
      Exclude(Effects, Effect);
  end;

  if Effects <> Wnd^.Effects then begin
    Wnd^.Effects := Effects;
    Wnd^.Update([wupEffects]);
    Wnd^.InvalidateElements;
  end;

  Result := True;
end;

function GUIWindow_GetOpacity(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TTopazXObject(AVM.CreateObjectTinyNatural(PTopazUIWindow(
    PTopazXObject(AArguments[0].Data)[0].Data)^.Opacity));
end;

function GUIWindow_SetOpacity(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  with PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^ do begin
    Opacity := UInt8(AArguments[1].Data^);
    Update([wupOpacity]);
  end;
end;

function GUIWindow_GetColor(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  TypColor: TTopazXType;
begin
  Result := True;
  TypColor := VM.Modules[TopazGUIHashModule].Types[TopazGUIHashColor];
  AResult := TTopazXObject.New(VM, TypColor);
  UInt64(AResult.Data^) := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.Color;
end;

function GUIWindow_SetColor(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  with PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^ do begin
    Color := UInt64(AArguments[1].Data^);
    Update([wupColor]);
  end;
end;

function GUIWindow_GetTitlebar(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  TypColor: TTopazXType;
  Wnd: PTopazUIWindow;

  function NewColor(AColor: TTopazUIColor): TTopazXObject;
  begin
    Result := TTopazXObject.New(VM, TypColor);
    Int64(Result.Data^) := AColor;
  end;

  function ButtonsToStr: UnicodeString;
  begin
    Result := '';
    if wtbMinimize in Wnd^.Titlebar.Buttons then
      Result += '-';
    if wtbZoom in Wnd^.Titlebar.Buttons then
      Result += '+';
    if wtbClose in Wnd^.Titlebar.Buttons then
      Result += 'x';
  end;

begin
  Result := True;
  TypColor := VM.Modules[TopazGUIHashModule].Types[TopazGUIHashColor];
  Wnd := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data);

  AResult := TTopazXObject.New(VM, TTopazXType(AVM.GetGlobalType(TopazGUIHashPropertyMap)));
  TTopazXTypeMap(AResult.Typ).SetObjectItems(AResult, TTopazXObjectArray.Create(
    TTopazXObject(VM.CreateObjectUnicode('Visible')), TTopazXObject(
    VM.CreateObjectBoolean(Wnd^.Titlebar.Visible)), TTopazXObject(VM.CreateObjectUnicode('Color')),
    NewColor(Wnd^.Titlebar.Color), TTopazXObject(VM.CreateObjectUnicode('Buttons')),
    TTopazXObject(NewText(VM, ButtonsToStr))
  ));
  TTopazXTypeMapData(AResult.TypData).Frozen := True;
end;

function GUIWindow_SetTitlebar(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  ValueMap: TTopazXTypeMapData;
  Obj: TTopazXObject;
  I, J: SizeInt;
  Btns: TTopazUIWindowTitlebarButtons = [];
  BtnsData: UnicodeString;
  TypColor: TTopazXType;
  Wnd: PTopazUIWindow;

  function AdjustValue(AType: TTopazXType): Boolean;
  var
    ObjCasted: TTopazXObject;
    Typ: TTopazXType;

    procedure PerformCast;
    begin
      if Obj.PerformCast(AType, ObjCasted) then
        Obj := TTopazXObject(TTopazXVirtualMachine(AVM).GC.RetrieveLiteral(ObjCasted));
    end;

  begin
    Result := Assigned(Obj);

    if not Result then
      exit;

    Typ := Obj.Typ.WithoutAlias;

    if Typ.IsAuto then
      PerformCast
    else
      case AType.CompatibileWith(Typ) of
        tclSimilar:
          PerformCast;
        tclDifferent:
          exit(False);
      end;
  end;

begin
  Result := True;
  Wnd := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data);
  ValueMap := TTopazXTypeMapData(AArguments[1].TypData);
  TypColor := VM.Modules[TopazGUIHashModule].Types[TopazGUIHashColor];

  for I := Low(ValueMap.Entries) to High(ValueMap.Entries) do begin
    if not Assigned(ValueMap.Entries[I].Key) or not Assigned(ValueMap.Entries[I].Value) then
      continue;

    Obj := ValueMap.Entries[I].Value;

    case TopazLowerCase(UnicodeString(ValueMap.Entries[I].Key.Data)) of
      'visible':
        if AdjustValue(VM.BasicTypeByKind(okBoolean)) then
          Wnd^.Titlebar.Visible := Boolean(Obj.Data^);
      'color':
      if AdjustValue(TypColor) then
        Wnd^.Titlebar.Color := Int64(Obj.Data^);
      'buttons':
      if AdjustValue(VM.BasicTypeByKind(okUnicodeString)) then begin
        BtnsData := UnicodeString(Obj.Data);
        for J := Low(BtnsData) to High(BtnsData) do
        case BtnsData[J] of
          '+':
            Btns += [wtbZoom];
          '-':
            Btns += [wtbMinimize];
          'x':
            Btns += [wtbClose];
        end;
        Wnd^.Titlebar.Buttons := Btns;
      end;
      else
        continue;
    end;
  end;

  Wnd^.Update(wupTitlebar);
end;

function GUIWindow_GetBorder(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  TypColor: TTopazXType;
  Wnd: PTopazUIWindow;

  function NewColor(AColor: TTopazUIColor): TTopazXObject;
  begin
    Result := TTopazXObject.New(VM, TypColor);
    Int64(Result.Data^) := AColor;
  end;

  function StyleToStr: UnicodeString;
  begin
    Result := UnicodeString({%H-}LowerCase(Copy(GetEnumName(
      TypeInfo(TTopazUIWindowBorderStyle), Integer(Wnd^.Border.Style)), 3)));
  end;

begin
  Result := True;
  TypColor := VM.Modules[TopazGUIHashModule].Types[TopazGUIHashColor];
  Wnd := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data);

  AResult := TTopazXObject.New(VM, TTopazXType(AVM.GetGlobalType(TopazGUIHashPropertyMap)));
  TTopazXTypeMap(AResult.Typ).SetObjectItems(AResult, TTopazXObjectArray.Create(
    TTopazXObject(VM.CreateObjectUnicode('Visible')), TTopazXObject(
    VM.CreateObjectBoolean(Wnd^.Border.Visible)), TTopazXObject(VM.CreateObjectUnicode('Color')),
    NewColor(Wnd^.Border.Color), TTopazXObject(VM.CreateObjectUnicode('Style')),
    TTopazXObject(NewText(VM, StyleToStr))
  ));
  TTopazXTypeMapData(AResult.TypData).Frozen := True;
end;

function GUIWindow_SetBorder(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  ValueMap: TTopazXTypeMapData;
  Obj: TTopazXObject;
  I, J: SizeInt;
  StyleData: Integer;
  TypColor: TTopazXType;
  Wnd: PTopazUIWindow;

  function AdjustValue(AType: TTopazXType): Boolean;
  var
    ObjCasted: TTopazXObject;
    Typ: TTopazXType;

    procedure PerformCast;
    begin
      if Obj.PerformCast(AType, ObjCasted) then
        Obj := TTopazXObject(TTopazXVirtualMachine(AVM).GC.RetrieveLiteral(ObjCasted));
    end;

  begin
    Result := Assigned(Obj);

    if not Result then
      exit;

    Typ := Obj.Typ.WithoutAlias;

    if Typ.IsAuto then
      PerformCast
    else
      case AType.CompatibileWith(Typ) of
        tclSimilar:
          PerformCast;
        tclDifferent:
          exit(False);
      end;
  end;

begin
  Result := True;
  Wnd := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data);
  ValueMap := TTopazXTypeMapData(AArguments[1].TypData);
  TypColor := VM.Modules[TopazGUIHashModule].Types[TopazGUIHashColor];

  for I := Low(ValueMap.Entries) to High(ValueMap.Entries) do begin
    if not Assigned(ValueMap.Entries[I].Key) or not Assigned(ValueMap.Entries[I].Value) then
      continue;

    Obj := ValueMap.Entries[I].Value;

    case TopazLowerCase(UnicodeString(ValueMap.Entries[I].Key.Data)) of
      'visible':
        if AdjustValue(VM.BasicTypeByKind(okBoolean)) then begin
          Wnd^.Border.Visible := Boolean(Obj.Data^);
          Wnd^.Update([wupBorderVisibility]);
        end;
      'color':
      if AdjustValue(TypColor) then begin
        Wnd^.Border.Color := Int64(Obj.Data^);
        Wnd^.Update([wupBorderColor]);
      end;
      'style':
      if AdjustValue(VM.BasicTypeByKind(okUnicodeString)) then begin
        StyleData := GetEnumValue(TypeInfo(TTopazUIWindowBorderStyle), 'wbs' + UnicodeString(Obj.Data){%H-});
        if StyleData >= 0 then begin
          Wnd^.Border.Style := TTopazUIWindowBorderStyle(StyleData);
          Wnd^.Update([wupBorderStyle]);
        end;
      end;
      else
        continue;
    end;
  end;
end;

{ TTopazXTypeGUIWindow }

constructor TTopazXTypeGUIWindow.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;

  FVM := AVM;
  FCustomName := 'WINDOW';
end;

function GUIWindow_GetIcon(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var W: PTopazUIWindow;
begin
  W := PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data);
  if W^.IconImage = nil then
    AResult := TTopazXObject(AVM.CreateObjectUnicode(''))
  else
    AResult := NewText(AVM, W^.IconImage.FileName);
  Result := True;
end;

function GUIWindow_SetIcon(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.SetIcon(
    UnicodeString(AArguments[1].Data));
  Result := True;
end;

function GUIWindow_GetIconImage(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := GUIImageObject(TTopazXVirtualMachine(AVM),
    PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.IconImage);
  Result := True;
end;

function GUIWindow_SetIconImage(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  PTopazUIWindow(PTopazXObject(AArguments[0].Data)[0].Data)^.SetIconImage(GUIImageOf(AArguments[1]));
  Result := True;
end;

procedure TTopazXTypeGUIWindow.Setup;
var
  ColorType: TTopazXType;
  PropMapType: TTopazXTypeMap;
  StrArrType: TTopazXTypeArray;
  GUIM: TTopazXModule;
  Func: TTopazXFunction;
  Ovrl: TTopazXFunctionInbuiltOverload;
  FuncProto: TTopazFunctionPrototype;
begin
  inherited Setup;

  GUIM := VM.Modules[TopazGUIHashModule];
  PropMapType := TTopazXTypeMap(VM.GetGlobalType(TopazGUIHashPropertyMap));
  StrArrType := TTopazXTypeArray(VM.GetGlobalType(TopazGUIHashStringArray));
  ColorType := VM.Modules[TopazGUIHashModule].Types[TopazGUIHashColor];

  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'DATA', VM.BasicTypeByKind(okPointer), False, nil, nil
    ),
    False
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'HANDLE', GUIM.Types[TopazGUIHashHandle], False, nil, nil
    ),
    False
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'PPI', VM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETPPI', @GUIWindow_GetPPI,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          VM.BasicTypeByKind(okWord)
        )
      ), nil
    )
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'MOUSEPOSITION', VM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETMOUSEPOSITION', @GUIWindow_GetMousePosition,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          PropMapType
        )
      ), nil
    )
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'TITLE', VM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETTITLE', @GUIWindow_GetTitle,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          VM.BasicTypeByKind(okUnicodeString)
        )
      ),
      TTopazXFunctionInbuiltOverload.Create(
        'SETTITLE', @GUIWindow_SetTitle,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          nil, 'VALUE',
          TTopazFunctionPrototypeParamProperty.Create(
            VM.BasicTypeByKind(okUnicodeString), prfConst
          )
        )
      )
    )
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'RESIZEABLE', VM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETRESIZEABLE', @GUIWindow_GetResizeable,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          VM.BasicTypeByKind(okBoolean)
        )
      ),
      TTopazXFunctionInbuiltOverload.Create(
        'SETRESIZEABLE', @GUIWindow_SetResizeable,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          nil, 'VALUE',
          TTopazFunctionPrototypeParamProperty.Create(
            VM.BasicTypeByKind(okBoolean), prfConst
          )
        )
      )
    )
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'MINWIDTH', VM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETMINWIDTH', @GUIWindow_GetMinWidth,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          VM.BasicTypeByKind(okInt64)
        )
      ),
      TTopazXFunctionInbuiltOverload.Create(
        'SETMINWIDTH', @GUIWindow_SetMinWidth,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          nil, 'VALUE',
          TTopazFunctionPrototypeParamProperty.Create(
            VM.BasicTypeByKind(okInt64), prfConst
          )
        )
      )
    )
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'MINHEIGHT', VM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETMINHEIGHT', @GUIWindow_GetMinHeight,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          VM.BasicTypeByKind(okInt64)
        )
      ),
      TTopazXFunctionInbuiltOverload.Create(
        'SETMINHEIGHT', @GUIWindow_SetMinHeight,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          nil, 'VALUE',
          TTopazFunctionPrototypeParamProperty.Create(
            VM.BasicTypeByKind(okInt64), prfConst
          )
        )
      )
    )
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'MODAL', VM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETMODAL', @GUIWindow_GetModal,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          VM.BasicTypeByKind(okBoolean)
        )
      ),
      TTopazXFunctionInbuiltOverload.Create(
        'SETMODAL', @GUIWindow_SetModal,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          nil, 'VALUE',
          TTopazFunctionPrototypeParamProperty.Create(
            VM.BasicTypeByKind(okBoolean), prfConst
          )
        )
      )
    )
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'TOUCHMODE', VM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETTOUCHMODE', @GUIWindow_GetTouchMode,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          VM.BasicTypeByKind(okUnicodeString)
        )
      ),
      TTopazXFunctionInbuiltOverload.Create(
        'SETTOUCHMODE', @GUIWindow_SetTouchMode,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          nil, 'VALUE',
          TTopazFunctionPrototypeParamProperty.Create(
            VM.BasicTypeByKind(okUnicodeString), prfConst
          )
        )
      )
    )
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'FOCUSABLE', VM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETFOCUSABLE', @GUIWindow_GetFocusable,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          VM.BasicTypeByKind(okBoolean)
        )
      ),
      TTopazXFunctionInbuiltOverload.Create(
        'SETFOCUSABLE', @GUIWindow_SetFocusable,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          nil, 'VALUE',
          TTopazFunctionPrototypeParamProperty.Create(
            VM.BasicTypeByKind(okBoolean), prfConst
          )
        )
      )
    )
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'TOPMOST', VM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETTOPMOST', @GUIWindow_GetTopmost,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          VM.BasicTypeByKind(okBoolean)
        )
      ),
      TTopazXFunctionInbuiltOverload.Create(
        'SETTOPMOST', @GUIWindow_SetTopmost,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          nil, 'VALUE',
          TTopazFunctionPrototypeParamProperty.Create(
            VM.BasicTypeByKind(okBoolean), prfConst
          )
        )
      )
    )
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'FULLSCREEN', VM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETFULLSCREEN', @GUIWindow_GetFullScreen,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          VM.BasicTypeByKind(okBoolean)
        )
      ),
      TTopazXFunctionInbuiltOverload.Create(
        'SETFULLSCREEN', @GUIWindow_SetFullScreen,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          nil, 'VALUE',
          TTopazFunctionPrototypeParamProperty.Create(
            VM.BasicTypeByKind(okBoolean), prfConst
          )
        )
      )
    )
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'OPACITY', VM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETOPACITY', @GUIWindow_GetOpacity,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          VM.BasicTypeByKind(okByte)
        )
      ),
      TTopazXFunctionInbuiltOverload.Create(
        'SETOPACITY', @GUIWindow_SetOpacity,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          nil, 'VALUE',
          TTopazFunctionPrototypeParamProperty.Create(
            VM.BasicTypeByKind(okByte), prfConst
          )
        )
      )
    )
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'COLOR', VM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETCOLOR', @GUIWindow_GetColor,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          ColorType
        )
      ),
      TTopazXFunctionInbuiltOverload.Create(
        'SETCOLOR', @GUIWindow_SetColor,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          nil, 'VALUE',
          TTopazFunctionPrototypeParamProperty.Create(
            ColorType, prfConst
          )
        )
      )
    )
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'TITLEBAR', VM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETTITLEBAR', @GUIWindow_GetTitlebar,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          PropMapType
        )
      ),
      TTopazXFunctionInbuiltOverload.Create(
        'SETTITLEBAR', @GUIWindow_SetTitlebar,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          nil, 'VALUE',
          TTopazFunctionPrototypeParamProperty.Create(
            PropMapType, prfConst
          )
        )
      )
    )
  );
  Fields.AddField(
    TTopazXTypeComponentField.Create(
      'BORDER', VM.BasicTypeByKind(okProperty), True,
      TTopazXFunctionInbuiltOverload.Create(
        'GETBORDER', @GUIWindow_GetBorder,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          PropMapType
        )
      ),
      TTopazXFunctionInbuiltOverload.Create(
        'SETBORDER', @GUIWindow_SetBorder,
        TTopazFunctionPrototype.Create(
          [fpfMethod, fpfPublic, fpfInbuilt],
          nil, 'VALUE',
          TTopazFunctionPrototypeParamProperty.Create(
            PropMapType, prfConst
          )
        )
      )
    )
  );

  FuncProto := Default(TTopazFunctionPrototype);
  FuncProto.Flags := [fpfMethod, fpfPublic, fpfInbuilt];
  FuncProto.UpdateHash;

  Func := TTopazXFunction.Create('CLOSE');
  Ovrl := TTopazXFunctionInbuiltOverload.Create(@GUIWindow_Close, 'CLOSE');
  Ovrl.Prototype := FuncProto;
  Func.Overloads.Add(Ovrl);
  Methods.AddMethod(Func);

  Func := TTopazXFunction.Create('SHOW');
  Ovrl := TTopazXFunctionInbuiltOverload.Create(@GUIWindow_Show, 'SHOW');
  Ovrl.Prototype := FuncProto;
  Func.Overloads.Add(Ovrl);
  Methods.AddMethod(Func);

  NativeMethod(Self, 'HIDE', @GUIWindow_Hide, nil, [], []);
  NativeMethod(Self, 'BEGINMOVE', @GUIWindow_BeginMove, nil, [], []);
  NativeMethod(Self, 'MINIMIZE', @GUIWindow_Minimize, nil, [], []);
  NativeMethod(Self, 'TOGGLEZOOM', @GUIWindow_ToggleZoom, nil, [], []);
  NativeMethod(Self, 'TOGGLEFULLSCREEN', @GUIWindow_ToggleFullScreen, nil, [], []);
  NativeMethod(Self, 'SETTITLEBARHEIGHT', @GUIWindow_SetTitlebarHeight, nil, ['HEIGHT'], [VM.BasicTypeByKind(okInt64)]);
  NativeMethod(Self, 'SETCAPTIONAREAS', @GUIWindow_SetCaptionAreas, nil, ['AREAS'], [VM.BasicTypeByKind(okUnicodeString)]);
  NativeMethod(Self, 'SETTITLEBARCAPTION', @GUIWindow_SetTitlebarCaption, nil, ['SHOW', 'RIGHT'],
    [VM.BasicTypeByKind(okBoolean), VM.BasicTypeByKind(okInt64)]);
  NativeMethod(Self, 'TITLEBARMETRICS', @GUIWindow_TitlebarMetrics, VM.BasicTypeByKind(okUnicodeString),
    ['COMPACT'], [VM.BasicTypeByKind(okBoolean)]);
  NativeMethod(Self, 'ISZOOMED', @GUIWindow_IsZoomed, VM.BasicTypeByKind(okBoolean), [], []);
  NativeMethod(Self, 'ISACTIVE', @GUIWindow_IsActive, VM.BasicTypeByKind(okBoolean), [], []);
  NativeMethod(Self, 'FADEIN', @GUIWindow_FadeIn, nil, ['DURATION'], [VM.BasicTypeByKind(okInt64)]);
  NativeMethod(Self, 'SETANIMATIONOPACITY', @GUIWindow_SetAnimationOpacity, nil,
    ['OPACITY'], [VM.BasicTypeByKind(okInt64)]);
  NativeMethod(Self, 'HASVISIBLETEXT', @GUIWindow_HasVisibleText,
    VM.BasicTypeByKind(okBoolean), ['TEXT'], [VM.BasicTypeByKind(okUnicodeString)]);
  NativeMethod(Self, 'NAVIGATIONKEY', @GUIWindow_NavigationKey, VM.BasicTypeByKind(okInt64),
    ['KEY'], [VM.BasicTypeByKind(okInt64)]);
  NativeMethod(Self, 'SHOWATSCREEN', @GUIWindow_ShowAtScreen, nil,
    ['X', 'Y', 'ATPOINTER'], [VM.BasicTypeByKind(okInt64),
    VM.BasicTypeByKind(okInt64), VM.BasicTypeByKind(okBoolean)]);
  NativeMethod(Self, 'SHOWRELATIVE', @GUIWindow_ShowRelative, nil,
    ['ANCHOR', 'X', 'Y', 'ALTERNATEX', 'ALTERNATEY'],
    [VM.BasicTypeByKind(okAuto), VM.BasicTypeByKind(okDouble),
     VM.BasicTypeByKind(okDouble), VM.BasicTypeByKind(okDouble), VM.BasicTypeByKind(okDouble)]);
  NativeMethod(Self, 'SHOWHINTRELATIVE', @GUIWindow_ShowHintRelative, nil,
    ['ANCHOR', 'X', 'Y', 'ALTERNATEX', 'ALTERNATEY'],
    [VM.BasicTypeByKind(okAuto), VM.BasicTypeByKind(okDouble),
     VM.BasicTypeByKind(okDouble), VM.BasicTypeByKind(okDouble), VM.BasicTypeByKind(okDouble)]);
  NativeMethod(Self, 'SHOWTOOLRELATIVE', @GUIWindow_ShowToolRelative, nil,
    ['ANCHOR', 'X', 'Y', 'ALTERNATEX', 'ALTERNATEY'],
    [VM.BasicTypeByKind(okAuto), VM.BasicTypeByKind(okDouble),
     VM.BasicTypeByKind(okDouble), VM.BasicTypeByKind(okDouble), VM.BasicTypeByKind(okDouble)]);
  NativeMethod(Self, 'MEASURETEXTWIDTH', @GUIWindow_MeasureTextWidth,
    VM.BasicTypeByKind(okDouble), ['TEXT', 'SIZE'],
    [VM.BasicTypeByKind(okUnicodeString), VM.BasicTypeByKind(okDouble)]);

  FuncProto.AddParam('RELATIVETOPARENT', TTopazFunctionPrototypeParamProperty.Create(
    VM.BasicTypeByKind(okBoolean), prfConst, VM.BasicTypeByKind(okBoolean).DefaultValue));
  FuncProto.UpdateHash;

  Func := TTopazXFunction.Create('CENTER');
  Ovrl := TTopazXFunctionInbuiltOverload.Create(@GUIWindow_Center, 'CENTER');
  Ovrl.Prototype := FuncProto;
  Func.Overloads.Add(Ovrl);
  Methods.AddMethod(Func);

  NativeProperty(VM, Self, 'EVENTS', TTopazXType(GUIM.Types[TopazGUIHashEvents]), @GUIWindow_GetEvents, nil);
  NativeMethod(Self, 'CENTERONMONITOR', @GUIWindow_CenterOnMonitor, nil, ['MODE'],
    [VM.BasicTypeByKind(okUnicodeString)]);
  NativeMethod(Self, 'SENDNATIVEMESSAGE', @GUIWindow_SendNativeMessage,
    VM.BasicTypeByKind(okInt64),
    ['MESSAGE', 'PARAM1', 'PARAM2', 'PARAM3'],
    [VM.BasicTypeByKind(okInt64), VM.BasicTypeByKind(okInt64),
     VM.BasicTypeByKind(okInt64), VM.BasicTypeByKind(okInt64)], 3);
  NativeMethod(Self, 'ADDELEMENT', @GUIWindow_AddElement, nil, ['ELEMENT'], [VM.BasicTypeByKind(okAuto)]);
  NativeMethod(Self, 'DISPOSE', @GUIWindow_Dispose, nil, [], []);
  NativeMethod(Self, 'BEGINUPDATE', @GUIWindow_BeginUpdate, nil, [], []);
  NativeMethod(Self, 'ENDUPDATE', @GUIWindow_EndUpdate, nil, [], []);
  NativeMethod(Self, 'REMOVEELEMENT', @GUIWindow_RemoveElement, nil, ['ELEMENT'],
    [VM.BasicTypeByKind(okAuto)]);
  NativeMethod(Self, 'RESIZE', @GUIWindow_Resize, nil, ['WIDTH', 'HEIGHT'],
    [VM.BasicTypeByKind(okInt64), VM.BasicTypeByKind(okInt64)]);
  NativeProperty(VM, Self, 'MENU', TTopazXType(GUIM.Types[Hash('MENU')]), @GUIWindow_GetMenu, nil);
  NativeProperty(VM, Self, 'ICON', VM.BasicTypeByKind(okUnicodeString),
    @GUIWindow_GetIcon, @GUIWindow_SetIcon);
  NativeProperty(VM, Self, 'ICONIMAGE', TTopazXType(GUIM.Types[Hash('GRAPHIC')]),
    @GUIWindow_GetIconImage, @GUIWindow_SetIconImage);
  NativeProperty(VM, Self, 'EFFECTS', TTopazXType(VM.GetGlobalType(TopazGUIHashPropertyMap)),
    @GUIWindow_GetEffects, @GUIWindow_SetEffects);
end;

function TTopazXTypeGUIWindow.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

procedure TTopazXTypeGUIWindow.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);

  SetSlot(AObject, 0, TopazApplication^.CreateWindow(TopazApplication^.OwnerWindow));
end;

procedure TTopazXTypeGUIWindow.FinalizeObject(AObject: TTopazXObject);
begin

  inherited FinalizeObject(AObject);
end;

function GUIBase_Process(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin

end;

function GUIBase_Update(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin

end;

function GUIBase_Retrieve(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin

end;

function GUIGetClipboardText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
  {$ifdef Windows}
  Data: THandle;
  P: PWideChar;
  {$endif}
begin
  Text := '';
  {$ifdef Unix}
  Text := TopazUIGetClipboard;
  {$endif}
  {$ifdef Windows}
  if OpenClipboard(0) then
    try
      Data := GetClipboardData(CF_UNICODETEXT);
      if Data <> 0 then begin
        P := GlobalLock(Data);
        if Assigned(P) then
          try
            Text := UnicodeString(P);
          finally
            GlobalUnlock(Data);
          end;
      end;
    finally
      CloseClipboard;
    end;
  {$endif}
  AResult := NewText(TTopazXVirtualMachine(AVM), Text);
  Result := True;
end;

function GUISetClipboardText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
  {$ifdef Windows}
  Data: THandle;
  P: PWideChar;
  {$endif}
begin
  Text := TextArg(AArguments, 0);
  {$ifdef Unix}
  TopazUISetClipboard(Text);
  {$endif}
  {$ifdef Windows}
  if OpenClipboard(0) then
    try
      EmptyClipboard;
      Data := GlobalAlloc(GMEM_MOVEABLE, (Length(Text) + 1) * SizeOf(WideChar));
      if Data <> 0 then begin
        P := GlobalLock(Data);
        if Length(Text) > 0 then
          Move(Text[1], P^, Length(Text) * SizeOf(WideChar));
        P[Length(Text)] := #0;
        GlobalUnlock(Data);
        SetClipboardData(CF_UNICODETEXT, Data);
      end;
    finally
      CloseClipboard;
    end;
  {$endif}
  Result := True;
end;

function GUIGetClipboardRtf(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
  {$ifdef Windows}
  Data: THandle;
  P: PAnsiChar;
  Raw: AnsiString;
  {$endif}
begin
  Text := '';
  {$ifdef Windows}
  if OpenClipboard(0) then
    try
      Data := GetClipboardData(RegisterClipboardFormatW('Rich Text Format'));
      if Data <> 0 then begin
        P := GlobalLock(Data);
        if Assigned(P) then
          try
            Raw := AnsiString(P);
            Text := UnicodeString(Raw);
          finally
            GlobalUnlock(Data);
          end;
      end;
    finally
      CloseClipboard;
    end;
  {$endif}
  AResult := NewText(TTopazXVirtualMachine(AVM), Text);
  Result := True;
end;

function GUISetClipboardRich(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text, Rtf: UnicodeString;
  {$ifdef Windows}
  Data: THandle;
  P: PWideChar;
  A: PAnsiChar;
  Raw: AnsiString;
  {$endif}
begin
  Text := TextArg(AArguments, 0);
  Rtf := TextArg(AArguments, 1);
  {$ifdef Unix}
  TopazUISetClipboard(Text);
  {$endif}
  {$ifdef Windows}
  if OpenClipboard(0) then
    try
      EmptyClipboard;
      Data := GlobalAlloc(GMEM_MOVEABLE, (Length(Text) + 1) * SizeOf(WideChar));
      if Data <> 0 then begin
        P := GlobalLock(Data);
        if Length(Text) > 0 then
          Move(Text[1], P^, Length(Text) * SizeOf(WideChar));
        P[Length(Text)] := #0;
        GlobalUnlock(Data);
        SetClipboardData(CF_UNICODETEXT, Data);
      end;
      Raw := AnsiString(Rtf);
      Data := GlobalAlloc(GMEM_MOVEABLE, Length(Raw) + 1);
      if Data <> 0 then begin
        A := GlobalLock(Data);
        if Length(Raw) > 0 then
          Move(Raw[1], A^, Length(Raw));
        A[Length(Raw)] := #0;
        GlobalUnlock(Data);
        SetClipboardData(RegisterClipboardFormatW('Rich Text Format'), Data);
      end;
    finally
      CloseClipboard;
    end;
  {$endif}
  Result := True;
end;

{$ifdef Windows}
function ShellExecuteW(hwnd: HWND; lpOperation, lpFile, lpParameters, lpDirectory: PWideChar;
  nShowCmd: LongInt): HINST; stdcall; external 'shell32.dll' name 'ShellExecuteW';
{$endif}

function GUIKeyPressed(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Down: Boolean;
begin
  Down := False;
  {$ifdef Windows}
  Down := (GetKeyState(TTopazXTypeInteger(AArguments[0].TargetType).AsLongInteger(AArguments[0])) and
    $8000) <> 0;
  {$endif}
  {$ifdef Unix}
  Down := TopazUIKeyDown(TTopazXTypeInteger(AArguments[0].TargetType).AsLongInteger(AArguments[0]));
  {$endif}
  AResult := TTopazXObject(TTopazXVirtualMachine(AVM).CreateObjectBoolean(Down));
  Result := True;
end;

function GUIGetWorkArea(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  Area: TRect;
begin
  Area := TopazUIWorkArea;
  AResult := TTopazXObject.New(VM, TTopazXType(VM.GetGlobalType(TopazGUIHashPropertyMap)));
  TTopazXTypeMap(AResult.Typ).SetObjectItems(AResult, [
    TTopazXObject(VM.CreateObjectUnicode('Left')), TTopazXObject(NewInteger(VM, Area.Left)),
    TTopazXObject(VM.CreateObjectUnicode('Top')), TTopazXObject(NewInteger(VM, Area.Top)),
    TTopazXObject(VM.CreateObjectUnicode('Right')), TTopazXObject(NewInteger(VM, Area.Right)),
    TTopazXObject(VM.CreateObjectUnicode('Bottom')), TTopazXObject(NewInteger(VM, Area.Bottom))
  ]);
  Result := True;
end;

function GUIOpenUrl(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Url: UnicodeString;
begin
  Url := TextArg(AArguments, 0);
  {$ifdef Unix}
  if Url <> '' then
    TopazUIOpenUrl(Url);
  {$endif}
  {$ifdef Windows}
  if Url <> '' then
    ShellExecuteW(0, 'open', PWideChar(Url), nil, nil, SW_SHOWNORMAL);
  {$endif}
  Result := True;
end;

procedure RegisterStdGUI(AVM: TTopazVirtualMachineBase);
var
  VM: TTopazXVirtualMachine absolute AVM;
  GUIM: TTopazXModule;
  PropMapType: TTopazXTypeMap;
  BaseFeat: TTopazXTypeFeature;

  procedure AddBasicTypes;
  var
    GUIHND: TTopazXTypeNatural;
  begin
    GUIHND := TTopazXTypeNatural.Create(tnsLong);
    GUIHND.VM := VM;
    GUIHND.CustomName := 'GUIHANDLE';
    GUIM.AddType(GUIHND);

    GUIM.AddType(TTopazXTypeIntegerRange.Create(0, $FFFFFFFF, 'COLOR'));
    GUIM.AddType(TTopazXTypeIntegerRange.Create(Low(TShortCut), High(TShortCut), 'SHORTCUT'));
  end;

  procedure AddGUIBase;
  var
    Feat: TTopazXTypeFeature;
    Func: TTopazXFunction;
    Ovrl: TTopazXFunctionInbuiltOverload;
    FuncProto: TTopazFunctionPrototype;
  begin
    Feat := TTopazXTypeFeature.Create;
    Feat.VM := VM;
    Feat.CustomName := 'GUIBASE';

    Feat.UsingFields.Add(TTopazXTypeFeatureUsingField.Create('HANDLE', GUIM.Types[TopazGUIHashHandle]));

    FuncProto := Default(TTopazFunctionPrototype);
    FuncProto.Flags := [fpfMethod, fpfPublic, fpfInbuilt];
    FuncProto.AddParam('EVENTINFO', TTopazFunctionPrototypeParamProperty.Create(PropMapType, prfConst));
    FuncProto.UpdateHash;

    Func := TTopazXFunction.Create('PROCESS');
    Ovrl := TTopazXFunctionInbuiltOverload.Create(@GUIBase_Process, 'PROCESS');
    Ovrl.Prototype := FuncProto;
    Func.Overloads.Add(Ovrl);
    Feat.Methods.AddMethod(Func);

    FuncProto.Params.Names[0] := 'PROPERTIES';
    FuncProto.UpdateHash;

    Func := TTopazXFunction.Create('UPDATE');
    Ovrl := TTopazXFunctionInbuiltOverload.Create(@GUIBase_Update, 'UPDATE');
    Ovrl.Prototype := FuncProto;
    Func.Overloads.Add(Ovrl);
    Feat.Methods.AddMethod(Func);

    FuncProto.Params.Names[0] := 'PATH';
    FuncProto.Params.Properties[0].XType := VM.BasicTypeByKind(okUnicodeString);
    FuncProto.ReturnXType := PropMapType;
    FuncProto.UpdateHash;

    Func := TTopazXFunction.Create('RETRIEVE');
    Ovrl := TTopazXFunctionInbuiltOverload.Create(@GUIBase_Retrieve, 'RETRIEVE');
    Ovrl.Prototype := FuncProto;
    Func.Overloads.Add(Ovrl);
    Feat.Methods.AddMethod(Func);

    GUIM.AddType(Feat);
    BaseFeat := Feat;
  end;

  procedure AddVisualFeature(const AName: UnicodeString; AControl: Boolean);
  var
    Feat: TTopazXTypeFeature;
    StrType, AutoType, MapType: TTopazXType;
  begin
    StrType := VM.BasicTypeByKind(okUnicodeString);
    AutoType := VM.BasicTypeByKind(okAuto);
    MapType := PropMapType;

    Feat := TTopazXTypeFeature.Create;
    Feat.VM := VM;
    Feat.CustomName := AName;
    Feat.UsingFields.Add(TTopazXTypeFeatureUsingField.Create('ROOT', AutoType));

    NativeFeatureMethod(Feat, 'UPDATE', @GUIElement_Set, nil, ['PROPERTIES'], [MapType]);
    NativeFeatureMethod(Feat, 'RETRIEVE', @GUIElement_Retrieve, AutoType, ['NAME'], [StrType]);
    NativeFeatureMethod(Feat, 'ADDCHILD', @GUIElement_AddChild, nil, ['CHILD'], [AutoType]);
    NativeFeatureMethod(Feat, 'REMOVECHILD', @GUIElement_RemoveChild, nil, ['CHILD'], [AutoType]);
    NativeFeatureMethod(Feat, 'ADDTAB', @GUIElement_AddTab, nil, ['TITLE', 'PAGE'], [StrType, AutoType]);
    NativeFeatureMethod(Feat, 'REMOVETAB', @GUIElement_RemoveTab, nil, ['PAGE'], [AutoType]);
    NativeFeatureMethod(Feat, 'ADDITEM', @GUIElement_AddItem, nil, ['TEXT'], [StrType]);
    NativeFeatureMethod(Feat, 'FIRE', @GUIElement_Fire, VM.BasicTypeByKind(okBoolean), ['NAME', 'X', 'Y'],
      [StrType, VM.BasicTypeByKind(okInt64), VM.BasicTypeByKind(okInt64)], 2);
    NativeFeatureMethod(Feat, 'FOCUS', @GUIElement_Focus, nil, [], []);
    NativeFeatureMethod(Feat, 'INVALIDATE', @GUIElement_Invalidate, nil, [], []);

    if AControl then
      NativeFeatureMethod(Feat, 'INITIALIZE', @GUICustomControl_Initialize, nil, [], []);

    GUIM.AddType(Feat);
  end;

  procedure AddGUIVisual;
  begin
    AddVisualFeature('VISUAL', False);
    AddVisualFeature('CUSTOMCONTROL', True);
  end;

  procedure AddGUIEvents;
  var
    FuncProto: TTopazFunctionPrototype;
  begin
    FuncProto := Default(TTopazFunctionPrototype);
    FuncProto.Flags := [fpfVariadic];
    FuncProto.AddParam('ELEMENT', TTopazFunctionPrototypeParamProperty.Create(VM.BasicTypeByKind(okAuto),
      prfConst));
    FuncProto.AddParam('DETAILS', TTopazFunctionPrototypeParamProperty.Create(PropMapType, prfConst));
    FuncProto.UpdateHash;
    VM.AddEventType('GUIEVENT', FuncProto, GUIM.ID);
  end;

  procedure AddGUIFunction(const AName: UnicodeString; ACode: TTopazXFunctionOverloadCodePtr;
    const ANames: array of UnicodeString; const ATypes: array of TTopazXType; AReturn: TTopazXType);
  var
    Proto: TTopazFunctionPrototype;
    Func: TTopazXFunction;
    Overload: TTopazXFunctionInbuiltOverload;
    K: SizeInt;
  begin
    Proto := Default(TTopazFunctionPrototype);
    Proto.Flags := [fpfInbuilt];
    for K := 0 to High(ANames) do
      Proto.AddParam(ANames[K], TTopazFunctionPrototypeParamProperty.Create(ATypes[K], prfConst));
    Proto.ReturnXType := AReturn;
    Proto.UpdateHash;
    Func := TTopazXFunction.Create(AName);
    Overload := TTopazXFunctionInbuiltOverload.Create(ACode, AName);
    Overload.Prototype := Proto;
    Func.Overloads.Add(Overload);
    GUIM.AddVariable(Func);
  end;

  procedure AddGUIApp;
  var
    Typ: TTopazXTypeGUIApplication;
  begin
    Typ := TTopazXTypeGUIApplication.Create(VM);
    Typ.Setup;
    GUIM.AddType(Typ);
    GUIM.AddVariable(TTopazXVariable.Create('APPLICATION', Typ, Typ.DefaultValue));
  end;

  procedure AddGUIWindow;
  var
    Typ: TTopazXTypeGUIWindow;
  begin
    Typ := TTopazXTypeGUIWindow.Create(VM);
    Typ.Setup;
    Typ.AddFeature(BaseFeat);
    GUIM.AddType(Typ);
  end;

  procedure AddGUIContextMenu;
  var
    Typ: TTopazXTypeGUIContextMenu;
  begin
    Typ := TTopazXTypeGUIContextMenu.Create(VM);
    Typ.Setup;
    GUIM.AddType(Typ);
  end;

  procedure AddGUITray;
  var
    Typ: TTopazXTypeGUITray;
  begin
    Typ := TTopazXTypeGUITray.Create(VM);
    Typ.Setup;
    GUIM.AddType(Typ);
  end;

  procedure AddGUINativeToast;
  var
    Typ: TTopazXTypeGUINativeToast;
  begin
    Typ := TTopazXTypeGUINativeToast.Create(VM);
    Typ.Setup;
    GUIM.AddType(Typ);
  end;

  procedure AddGUIMenuItem;
  var
    Typ: TTopazXTypeGUIMenuItem;
  begin
    Typ := TTopazXTypeGUIMenuItem.Create(VM);
    Typ.Setup;
    GUIM.AddType(Typ);
  end;

  procedure AddGUIMenu;
  var
    Typ: TTopazXTypeGUIMenu;
  begin
    Typ := TTopazXTypeGUIMenu.Create(VM);
    GUIM.AddType(Typ);
    Typ.Setup;
  end;

  procedure AddGUIActions;
  var
    ActionTyp: TTopazXTypeGUIAction;
    ListTyp: TTopazXTypeGUIActionList;
    AnimTyp: TTopazXTypeGUIAnimation;
  begin
    ActionTyp := TTopazXTypeGUIAction.Create(VM);
    ActionTyp.Setup;
    GUIM.AddType(ActionTyp);

    ListTyp := TTopazXTypeGUIActionList.Create(VM);
    ListTyp.Setup;
    GUIM.AddType(ListTyp);

    AnimTyp := TTopazXTypeGUIAnimation.Create(VM);
    AnimTyp.Setup;
    GUIM.AddType(AnimTyp);
  end;

  procedure AddGUISupport;
  var
    Events: TTopazXTypeGUIEvents;
    Canvas: TTopazXTypeGUICanvas;
    Font: TTopazXTypeGUIFont;
    Image: TTopazXTypeGUIGraphic;
    Graphics: TTopazXTypeGUIGraphicList;
  begin
    VM.AddArrayType('GUITEXTSIZE', VM.BasicTypeByKind(okDouble).NameHash, TopazGUIHashModule);

    Events := TTopazXTypeGUIEvents.Create(VM);
    GUIM.AddType(Events);
    Canvas := TTopazXTypeGUICanvas.Create(VM);
    GUIM.AddType(Canvas);
    Font := TTopazXTypeGUIFont.Create(VM);
    GUIM.AddType(Font);
    Image := TTopazXTypeGUIGraphic.Create(VM);
    GUIM.AddType(Image);
    Graphics := TTopazXTypeGUIGraphicList.Create(VM);
    GUIM.AddType(Graphics);

    Events.Setup;
    Font.Setup;
    Canvas.Setup;
    Image.Setup;
    Graphics.Setup;
  end;

  procedure AddGUIEnums;
  begin
    VM.AddEnumType('GuiDisplay', ['Block', 'Flex', 'Grid', 'None'], [0, 1, 2, 3], TopazGUIHashModule);
    VM.AddEnumType('GuiPosition', ['Static', 'Relative', 'Absolute'], [0, 1, 2], TopazGUIHashModule);
    VM.AddEnumType('GuiFlexDirection', ['Row', 'RowReverse', 'Column', 'ColumnReverse'], [0, 1, 2, 3],
      TopazGUIHashModule);
    VM.AddEnumType('GuiFlexWrap', ['NoWrap', 'Wrap'], [0, 1], TopazGUIHashModule);
    VM.AddEnumType('GuiJustifyContent', ['Start', 'End', 'Center', 'SpaceBetween', 'SpaceAround',
      'SpaceEvenly'], [0, 1, 2, 3, 4, 5], TopazGUIHashModule);
    VM.AddEnumType('GuiAlignment', ['Auto', 'Start', 'End', 'Center', 'Stretch'], [0, 1, 2, 3, 4],
      TopazGUIHashModule);
    VM.AddEnumType('GuiOverflow', ['Visible', 'Hidden', 'Scroll'], [0, 1, 2], TopazGUIHashModule);
  end;

  procedure AddGUIControls;
  const
    ControlNames: array[TTopazUIControlKind] of UnicodeString = (
      'Panel', 'TextLabel', 'Button', 'CheckBox', 'RadioButton', 'TextBox',
      'ComboBox', 'ListBox', 'Slider', 'ProgressBar', 'ToggleSwitch', 'Image',
      'ScrollView', 'TabControl', 'Separator', 'GroupBox',
      'ListView', 'TreeView', 'ToolBar', 'SpinEdit', 'StatusBar'
    );
    Controls: array[TTopazUIControlKind] of UnicodeString = (
      'PANEL', 'TEXTLABEL', 'BUTTON', 'CHECKBOX', 'RADIOBUTTON', 'TEXTBOX',
      'COMBOBOX', 'LISTBOX', 'SLIDER', 'PROGRESSBAR', 'TOGGLESWITCH', 'IMAGE',
      'SCROLLVIEW', 'TABCONTROL', 'SEPARATOR', 'GROUPBOX',
      'LISTVIEW', 'TREEVIEW', 'TOOLBAR', 'SPINEDIT', 'STATUSBAR'
    );
  var
    Kind: TTopazUIControlKind;
    Typ: TTopazXTypeGUIElement;
  begin
    for Kind := Low(TTopazUIControlKind) to High(TTopazUIControlKind) do begin
      Typ := TTopazXTypeGUIElement.Create(VM, Kind, Controls[Kind]);
      Typ.SourceName := ControlNames[Kind];
      GUIM.AddType(Typ);
      Typ.Setup;
    end;
  end;

begin
  GUIM := VM.Modules[TopazGUIHashModule];
  PropMapType := TTopazXTypeMap(VM.GetGlobalType(TopazGUIHashPropertyMap));

  AddBasicTypes;
  AddGUIBase;
  AddGUIVisual;
  AddGUIEvents;
  AddGUISupport;
  AddGUIApp;
  AddGUIMenuItem;
  AddGUIMenu;
  AddGUIWindow;
  AddGUIContextMenu;
  AddGUITray;
  AddGUINativeToast;
  AddGUIActions;
  AddGUIControls;
  AddGUIEnums;
  AddGUIFunction('GETCLIPBOARDTEXT', @GUIGetClipboardText, [], [], VM.BasicTypeByKind(okUnicodeString));
  AddGUIFunction('SETCLIPBOARDTEXT', @GUISetClipboardText, ['TEXT'], [VM.BasicTypeByKind(okUnicodeString)],
    nil);
  AddGUIFunction('GETCLIPBOARDRTF', @GUIGetClipboardRtf, [], [], VM.BasicTypeByKind(okUnicodeString));
  AddGUIFunction('SETCLIPBOARDRICH', @GUISetClipboardRich, ['TEXT', 'RTF'],
    [VM.BasicTypeByKind(okUnicodeString), VM.BasicTypeByKind(okUnicodeString)], nil);
  AddGUIFunction('GETWORKAREA', @GUIGetWorkArea, [], [], PropMapType);
  AddGUIFunction('NATIVETOASTSUPPORTED', @GUINativeToastSupported, [], [], VM.BasicTypeByKind(okBoolean));
  AddGUIFunction('OPENURL', @GUIOpenUrl, ['URL'], [VM.BasicTypeByKind(okUnicodeString)], nil);
  AddGUIFunction('KEYPRESSED', @GUIKeyPressed, ['KEY'], [VM.BasicTypeByKind(okInt64)],
    VM.BasicTypeByKind(okBoolean));
end;
