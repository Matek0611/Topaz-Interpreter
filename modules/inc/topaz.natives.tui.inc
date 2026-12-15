{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type

  { TTopazTUIControlData }

  TTopazTUIControlData = class(TTopazXObjectTypData)
  public
    Control: TTUIControl;
    Clicked: Boolean;

    destructor Destroy; override;

    procedure Click(Sender: TObject);
    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TTopazTUIEventData }

  TTopazTUIEventData = class(TTopazXObjectTypData)
  public
    Event: TTUIEvent;

    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
  end;

  { TTopazTUILabel }

  TTopazTUILabel = class(TTUILabel)
  public
    procedure Paint(constref ASurface: TTUISurface); override;
  end;

  { TTopazTUIProgressBar }

  TTopazTUIProgressBar = class(TTUIControl)
  private
    FValue, FMaximum: Int64;

    procedure SetValue(AValue: Int64);
    procedure SetMaximum(AValue: Int64);
  public
    constructor Create(const ATerminal: TTUITerminal); override;

    procedure Paint(constref ASurface: TTUISurface); override;

    property Value: Int64 read FValue write SetValue;
    property Maximum: Int64 read FMaximum write SetMaximum;
  end;

  { TTopazXTypeTUIEvent }

  TTopazXTypeTUIEvent = class(TTopazXTypeComponent)
  public
    constructor Create(AVM: TTopazXVirtualMachine); reintroduce;

    procedure Setup; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function DefaultValue: TTopazXObject; override;
  end;

  { TTopazXTypeTUIControl }

  TTopazXTypeTUIControl = class(TTopazXTypeComponent)
  protected
    function CreateControl: TTUIControl; virtual; abstract;
    procedure SetupMembers; virtual; abstract;
  public
    constructor Create(AVM: TTopazXVirtualMachine; const AName: UnicodeString); reintroduce;

    procedure Setup; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;
    function DefaultValue: TTopazXObject; override;
  end;

  { TTopazXTypeTUILabel }

  TTopazXTypeTUILabel = class(TTopazXTypeTUIControl)
  protected
    function CreateControl: TTUIControl; override;
    procedure SetupMembers; override;
  end;

  { TTopazXTypeTUIButton }

  TTopazXTypeTUIButton = class(TTopazXTypeTUIControl)
  protected
    function CreateControl: TTUIControl; override;
    procedure SetupMembers; override;
  end;

  { TTopazXTypeTUICheckBox }

  TTopazXTypeTUICheckBox = class(TTopazXTypeTUIControl)
  protected
    function CreateControl: TTUIControl; override;
    procedure SetupMembers; override;
  end;

  { TTopazXTypeTUITextBox }

  TTopazXTypeTUITextBox = class(TTopazXTypeTUIControl)
  protected
    function CreateControl: TTUIControl; override;
    procedure SetupMembers; override;
  end;

  { TTopazXTypeTUIMemo }

  TTopazXTypeTUIMemo = class(TTopazXTypeTUIControl)
  protected
    function CreateControl: TTUIControl; override;
    procedure SetupMembers; override;
  end;

  { TTopazXTypeTUIListView }

  TTopazXTypeTUIListView = class(TTopazXTypeTUIControl)
  protected
    function CreateControl: TTUIControl; override;
    procedure SetupMembers; override;
  end;

  { TTopazXTypeTUIProgressBar }

  TTopazXTypeTUIProgressBar = class(TTopazXTypeTUIControl)
  protected
    function CreateControl: TTUIControl; override;
    procedure SetupMembers; override;
  end;

var
  TopazTUITerminal: TTUITerminal = nil;

function TuiTerminal: TTUITerminal;
begin
  if not Assigned(TopazTUITerminal) then
    TopazTUITerminal := TTUITerminal.Create;

  Result := TopazTUITerminal;
end;

function TuiColor(AObject: TTopazXObject): TTUIColor;
var
  Value: TTopazUIColor;
begin
  Value := TTopazUIColor(TextInt([AObject], 0));

  if Value and $FF = 0 then
    exit(tclNone);

  Result := TTUIColor.Create(Byte(Value shr 24), Byte(Value shr 16), Byte(Value shr 8));
end;

function TuiEnum(AObject: TTopazXObject): Int64;
begin
  Result := TTopazXTypeEnum(AObject.TargetType).AsValue(AObject);
end;

function TuiStyles(AObject: TTopazXObject): TTUIPixelTextStyles;
var
  Data: TTopazXTypeArrayData;
  I: SizeInt;
begin
  Result := [];

  if not Assigned(AObject) or not (AObject.TypData is TTopazXTypeArrayData) then
    exit;

  Data := TTopazXTypeArrayData(AObject.TypData);

  for I := 0 to Data.Size - 1 do
    Include(Result, TTUIPixelTextStyle(TuiEnum(Data[I])));
end;

function TuiPixel(ACode: UnicodeChar; const AForeground, ABackground: TTUIColor;
  AStyles: TTUIPixelTextStyles = []): TTUIPixel;
begin
  Result := TTUIPixel.Create(ACode, AStyles, AForeground, ABackground);
end;

function TuiRect(const AArguments: TTopazXObjectArray; AIndex: SizeInt): TRect;
var
  X, Y: SizeInt;
begin
  X := TextInt(AArguments, AIndex);
  Y := TextInt(AArguments, AIndex + 1);

  Result := TRect.Create(X, Y, X + TextInt(AArguments, AIndex + 2) - 1,
    Y + TextInt(AArguments, AIndex + 3) - 1);
end;

function TuiTextRect(const ARect: TRect): TRect;
begin
  Result := TRect.Create(ARect.Left, ARect.Top, ARect.Right + 1, ARect.Bottom + 1);
end;

function TuiEnumObject(AVM: TTopazVirtualMachineBase; const AName: UnicodeString;
  AValue: Int64): TTopazXObject;
var
  VM: TTopazXVirtualMachine;
  EnumType: TTopazXTypeEnum;
begin
  VM := TTopazXVirtualMachine(AVM);
  EnumType := TTopazXTypeEnum(VM.Modules[Hash('CORE.TUI')].Types[Hash(AName)]);
  Result := TTopazXObject.New(VM, EnumType);
  EnumType.UpdateValue(Result, AValue);
end;

{ TTopazTUIControlData }

destructor TTopazTUIControlData.Destroy;
begin
  Control.Free;

  inherited Destroy;
end;

procedure TTopazTUIControlData.Click(Sender: TObject);
begin
  Clicked := True;
end;

function TTopazTUIControlData.Clone(ANewHost: TTopazXObject): TTopazXObjectTypData;
begin
  Result := nil;
  raise EInvalidOperation.Create(TopazMessage(tmATerminalComponentCannotBeCloned));
end;

{ TTopazTUIEventData }

function TTopazTUIEventData.Clone(ANewHost: TTopazXObject): TTopazXObjectTypData;
begin
  Result := TTopazTUIEventData.Create(ANewHost);
  TTopazTUIEventData(Result).Event := Event;
end;

{ TTopazTUILabel }

procedure TTopazTUILabel.Paint(constref ASurface: TTUISurface);
begin
  ASurface.WriteText(Caption, TuiTextRect(Bounds), TextPixel, Alignment);
end;

{ TTopazTUIProgressBar }

constructor TTopazTUIProgressBar.Create(const ATerminal: TTUITerminal);
begin
  inherited Create(ATerminal);

  FValue := 0;
  FMaximum := 100;
end;

procedure TTopazTUIProgressBar.SetValue(AValue: Int64);
begin
  FValue := EnsureRange(AValue, 0, FMaximum);
  Invalidate;
end;

procedure TTopazTUIProgressBar.SetMaximum(AValue: Int64);
begin
  FMaximum := Max(1, AValue);
  SetValue(FValue);
end;

procedure TTopazTUIProgressBar.Paint(constref ASurface: TTUISurface);
var
  Filled: SizeInt;
  Area: TRect;
  Percent: UnicodeString;
begin
  Area := Bounds;
  ASurface.FillRect(Area, TuiPixel(TUISpecialSymbols[ssShadeLight],
    FTerminal.Theme.WindowBorder, FTerminal.Theme.WindowBackground));

  Filled := (Area.Right - Area.Left + 1) * FValue div FMaximum;

  if Filled > 0 then
    ASurface.FillRect(TRect.Create(Area.Left, Area.Top, Area.Left + Filled - 1, Area.Bottom),
      TuiPixel(TUISpecialSymbols[ssFill], FTerminal.Theme.Accent,
        FTerminal.Theme.WindowBackground));

  Percent := UnicodeString(IntToStr(FValue * 100 div FMaximum) + '%');
  ASurface.WriteText(Percent, TuiTextRect(Area), TuiPixel(' ', FTerminal.Theme.WindowForeground,
    FTerminal.Theme.WindowBackground), staCenter, stlCenter, False, False);
end;

function TuiControlData(AObject: TTopazXObject): TTopazTUIControlData;
begin
  if not Assigned(AObject) or not (AObject.TypData is TTopazTUIControlData) then
    raise EArgumentException.Create(TopazMessage(tmATerminalComponentIsRequired));

  Result := TTopazTUIControlData(AObject.TypData);
end;

function TuiControl(const AArguments: TTopazXObjectArray): TTUIControl;
begin
  Result := TuiControlData(AArguments[0]).Control;
end;

function TuiEventData(AObject: TTopazXObject): TTopazTUIEventData;
begin
  if not Assigned(AObject) or not (AObject.TypData is TTopazTUIEventData) then
    raise EArgumentException.Create(TopazMessage(tmATerminalEventIsRequired));

  Result := TTopazTUIEventData(AObject.TypData);
end;

function TuiOpen(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TuiTerminal.BeginSession;
  AResult := SysBool(AVM, True);
end;

function TuiClose(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;

  if Assigned(TopazTUITerminal) then
    TopazTUITerminal.EndSession;

  AResult := SysBool(AVM, True);
end;

function TuiWidth(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysInt(AVM, TuiTerminal.Surface.Bounds.Width);
end;

function TuiHeight(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysInt(AVM, TuiTerminal.Surface.Bounds.Height);
end;

function TuiSetSize(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TuiTerminal.Surface.Resize(Max(0, TextInt(AArguments, 0)), Max(0, TextInt(AArguments, 1)));
  AResult := SysBool(AVM, True);
end;

function TuiSetTheme(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TuiTerminal.Theme := TUITheme(TTUIThemeKind(TuiEnum(AArguments[0])));
  AResult := SysBool(AVM, True);
end;

function TuiRgb(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
  ColorType: TTopazXType;
  Value: Int64;
begin
  Result := True;
  VM := TTopazXVirtualMachine(AVM);
  ColorType := VM.Modules[TopazGUIHashModule].Types[TopazGUIHashColor];
  Value := (Int64(TextInt(AArguments, 0) and $FF) shl 24) or
    ((TextInt(AArguments, 1) and $FF) shl 16) or
    ((TextInt(AArguments, 2) and $FF) shl 8) or $FF;

  AResult := TTopazXObject.New(VM, ColorType);
  Int64(AResult.Data^) := Value;
end;

function TuiClear(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Surface: TTUISurface;
begin
  Result := True;
  Surface := TuiTerminal.Surface;
  Surface.FillRect(Surface.ClipRect, TuiPixel(' ', tclNone, TuiColor(AArguments[0])));
  AResult := SysBool(AVM, True);
end;

function TuiPut(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
  X, Y: SizeInt;
begin
  Result := True;
  Text := TextArg(AArguments, 2);
  X := TextInt(AArguments, 0);
  Y := TextInt(AArguments, 1);

  if Text <> '' then
    TuiTerminal.Surface.WriteText(Text, TRect.Create(X, Y, X + Length(Text), Y + 1),
      TuiPixel(' ', TuiColor(AArguments[3]), TuiColor(AArguments[4]), TuiStyles(AArguments[5])),
      staLeft, stlTop, False, False);

  AResult := SysBool(AVM, True);
end;

function TuiTextBlock(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TuiTerminal.Surface.WriteText(TextArg(AArguments, 0), TuiTextRect(TuiRect(AArguments, 1)),
    TuiPixel(' ', TuiColor(AArguments[7]), TuiColor(AArguments[8])),
    TTUISurfaceTextAlignment(TuiEnum(AArguments[5])),
    TTUISurfaceTextLayout(TuiEnum(AArguments[6])), True, False);
  AResult := SysBool(AVM, True);
end;

function TuiFill(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
begin
  Result := True;
  Text := TextArg(AArguments, 4);

  if Text = '' then
    Text := ' ';

  TuiTerminal.Surface.FillRect(TuiRect(AArguments, 0),
    TuiPixel(Text[1], TuiColor(AArguments[5]), TuiColor(AArguments[6])));
  AResult := SysBool(AVM, True);
end;

function TuiBox(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Pixel: TTUIPixel;
begin
  Result := True;
  Pixel := TuiPixel(' ', TuiColor(AArguments[5]), TuiColor(AArguments[6]));
  TuiTerminal.Surface.Rectangle(TuiRect(AArguments, 0), Pixel, Pixel,
    TTUILineType(TuiEnum(AArguments[4])));
  AResult := SysBool(AVM, True);
end;

function TuiLine(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
begin
  Result := True;
  Text := TextArg(AArguments, 4);

  if Text = '' then
    Text := TUILineCodes[ltSingle, lpTop];

  TuiTerminal.Surface.Line(
    TPoint.Create(TextInt(AArguments, 0), TextInt(AArguments, 1)),
    TPoint.Create(TextInt(AArguments, 2), TextInt(AArguments, 3)),
    TuiPixel(Text[1], TuiColor(AArguments[5]), TuiColor(AArguments[6])));
  AResult := SysBool(AVM, True);
end;

function TuiShadow(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TuiTerminal.Surface.Shadow(TuiRect(AArguments, 0), TuiColor(AArguments[4]));
  AResult := SysBool(AVM, True);
end;

function TuiCursor(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TuiTerminal.CursorPosition := TPoint.Create(TextInt(AArguments, 0), TextInt(AArguments, 1));
  AResult := SysBool(AVM, True);
end;

function TuiPresent(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TuiTerminal.Present;
  AResult := SysBool(AVM, True);
end;

function TuiSnapshot(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Surface: TTUISurface;
  Text: UnicodeString;
  Row, Column: SizeInt;
begin
  Result := True;
  Surface := TuiTerminal.Surface;
  Text := '';

  for Row := 0 to Surface.Bounds.Height - 1 do begin
    if Row > 0 then
      Text := Text + #10;

    for Column := 0 to Surface.Bounds.Width - 1 do
      Text := Text + Surface.Content[Row * Surface.Bounds.Width + Column].Code;
  end;

  AResult := SysStr(AVM, Text);
end;

function TuiPoll(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
  Event: TTUIEvent;
  Depth: SizeInt;
begin
  Result := True;
  VM := TTopazXVirtualMachine(AVM);
  Event := Default(TTUIEvent);

  Depth := VM.BeginBlocking;
  try
    if not TuiTerminal.WaitEvent(TextInt(AArguments, 0), Event) then
      Event.Kind := teNone;
  finally
    VM.EndBlocking(Depth);
  end;

  AResult := TTopazXObject.New(VM, TTopazXType(VM.Modules[Hash('CORE.TUI')].Types[Hash('TUIEVENT')]));
  TuiEventData(AResult).Event := Event;
end;

function TuiEvent_Kind(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TuiEnumObject(AVM, 'TUIEVENTKIND', Ord(TuiEventData(AArguments[0]).Event.Kind));
end;

function TuiEvent_Key(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TTopazTUIEventData;
begin
  Result := True;
  Data := TuiEventData(AArguments[0]);

  if Data.Event.Kind in [teKeyPressed, teShiftStateChanged] then
    AResult := SysInt(AVM, Ord(Data.Event.Key))
  else
    AResult := SysInt(AVM, 0);
end;

function TuiEvent_Character(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TTopazTUIEventData;
  Text: UnicodeString;
begin
  Result := True;
  Data := TuiEventData(AArguments[0]);
  Text := '';

  if (Data.Event.Kind = teKeyPressed) and (Data.Event.Key >= #32) and
    ((Data.Event.Key < #$E000) or (Data.Event.Key > #$F8FF)) then
    Text := Data.Event.Key;

  AResult := SysStr(AVM, Text);
end;

function TuiEventShift(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  AState: TShiftStateEnum): TTopazXObject;
var
  Data: TTopazTUIEventData;
begin
  Data := TuiEventData(AArguments[0]);
  Result := SysBool(AVM, (Data.Event.Kind in [teKeyPressed, teShiftStateChanged]) and
    (AState in Data.Event.ShiftState));
end;

function TuiEvent_Shift(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TuiEventShift(AVM, AArguments, ssShift);
end;

function TuiEvent_Ctrl(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TuiEventShift(AVM, AArguments, ssCtrl);
end;

function TuiEvent_Alt(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TuiEventShift(AVM, AArguments, ssAlt);
end;

function TuiEventIsMouse(const AEvent: TTUIEvent): Boolean;
begin
  Result := AEvent.Kind in [teMouseDown, teMouseUp, teMouseMove, teMouseWheel, teMouseDblClick];
end;

function TuiEvent_X(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TTopazTUIEventData;
begin
  Result := True;
  Data := TuiEventData(AArguments[0]);

  if TuiEventIsMouse(Data.Event) then
    AResult := SysInt(AVM, Data.Event.MousePosition.X)
  else
    AResult := SysInt(AVM, 0);
end;

function TuiEvent_Y(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TTopazTUIEventData;
begin
  Result := True;
  Data := TuiEventData(AArguments[0]);

  if TuiEventIsMouse(Data.Event) then
    AResult := SysInt(AVM, Data.Event.MousePosition.Y)
  else
    AResult := SysInt(AVM, 0);
end;

function TuiEvent_Width(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TTopazTUIEventData;
begin
  Result := True;
  Data := TuiEventData(AArguments[0]);

  if Data.Event.Kind = teResized then
    AResult := SysInt(AVM, Data.Event.Width)
  else
    AResult := SysInt(AVM, 0);
end;

function TuiEvent_Height(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TTopazTUIEventData;
begin
  Result := True;
  Data := TuiEventData(AArguments[0]);

  if Data.Event.Kind = teResized then
    AResult := SysInt(AVM, Data.Event.Height)
  else
    AResult := SysInt(AVM, 0);
end;

function TuiEvent_Button(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TTopazTUIEventData;
  Button: TTUITerminalMouseButton;
  Value: Integer;
begin
  Result := True;
  Data := TuiEventData(AArguments[0]);
  Value := 0;

  if TuiEventIsMouse(Data.Event) then
    for Button := Low(TTUITerminalMouseButton) to High(TTUITerminalMouseButton) do
      if Button in Data.Event.MouseButton then
        Value := Value or (1 shl Ord(Button));

  AResult := SysInt(AVM, Value);
end;

function TuiEvent_Wheel(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TTopazTUIEventData;
  Delta: Integer;
begin
  Result := True;
  Data := TuiEventData(AArguments[0]);
  Delta := 0;

  if Data.Event.Kind = teMouseWheel then begin
    if mwUp in Data.Event.MouseWheel then
      Delta := -1
    else if mwDown in Data.Event.MouseWheel then
      Delta := 1;
  end;

  AResult := SysInt(AVM, Delta);
end;

function TuiControl_New(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TuiControl(AArguments).Bounds := TuiRect(AArguments, 1);
  AResult := AArguments[0];
end;

function TuiControl_SetBounds(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TuiControl(AArguments).Bounds := TuiRect(AArguments, 1);
end;

function TuiControl_Draw(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TuiControl(AArguments).Draw(TuiTerminal.Surface);
end;

function TuiControl_Handle(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TTopazTUIControlData;
  Event: TTUIEvent;
begin
  Result := True;
  Data := TuiControlData(AArguments[0]);
  Event := TuiEventData(AArguments[1]).Event;
  Data.Clicked := False;

  if TuiEventIsMouse(Event) then
    TuiTerminal.MousePosition := Event.MousePosition;

  AResult := SysBool(AVM, Data.Control.ProcessEvent(Event));
end;

function TuiControl_GetX(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysInt(AVM, TuiControl(AArguments).Bounds.Left);
end;

function TuiControl_GetY(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysInt(AVM, TuiControl(AArguments).Bounds.Top);
end;

function TuiControl_GetWidth(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysInt(AVM, TuiControl(AArguments).Bounds.Right - TuiControl(AArguments).Bounds.Left + 1);
end;

function TuiControl_GetHeight(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysInt(AVM, TuiControl(AArguments).Bounds.Bottom - TuiControl(AArguments).Bounds.Top + 1);
end;

function TuiControl_GetVisible(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysBool(AVM, TuiControl(AArguments).Visible);
end;

function TuiControl_SetVisible(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TuiControl(AArguments).Visible := Boolean(AArguments[1].Data^);
end;

function TuiControl_GetEnabled(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysBool(AVM, TuiControl(AArguments).Enabled);
end;

function TuiControl_SetEnabled(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TuiControl(AArguments).Enabled := Boolean(AArguments[1].Data^);
end;

function TuiControl_GetFocused(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysBool(AVM, TuiControl(AArguments).Focused);
end;

function TuiControl_SetFocused(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TuiControl(AArguments).Focused := Boolean(AArguments[1].Data^);
end;

function TuiLabel_New(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := TuiControl_New(AVM, AArguments, AResult);
  TTUILabel(TuiControl(AArguments)).Caption := TextArg(AArguments, 5);
end;

function TuiLabel_GetText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, TTUILabel(TuiControl(AArguments)).Caption);
end;

function TuiLabel_SetText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TTUILabel(TuiControl(AArguments)).Caption := TextArg(AArguments, 1);
end;

function TuiLabel_GetAlignment(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := TuiEnumObject(AVM, 'TUIALIGN', Ord(TTUILabel(TuiControl(AArguments)).Alignment));
end;

function TuiLabel_SetAlignment(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TTUILabel(TuiControl(AArguments)).Alignment := TTUISurfaceTextAlignment(TuiEnum(AArguments[1]));
end;

function TuiButton_New(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := TuiControl_New(AVM, AArguments, AResult);
  TTUIButton(TuiControl(AArguments)).Caption := TextArg(AArguments, 5);
end;

function TuiButton_GetText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, TTUIButton(TuiControl(AArguments)).Caption);
end;

function TuiButton_SetText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TTUIButton(TuiControl(AArguments)).Caption := TextArg(AArguments, 1);
end;

function TuiButton_GetClicked(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysBool(AVM, TuiControlData(AArguments[0]).Clicked);
end;

function TuiCheckBox_New(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := TuiControl_New(AVM, AArguments, AResult);
  TTUICheckBox(TuiControl(AArguments)).Caption := TextArg(AArguments, 5);
end;

function TuiCheckBox_GetText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, TTUICheckBox(TuiControl(AArguments)).Caption);
end;

function TuiCheckBox_SetText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TTUICheckBox(TuiControl(AArguments)).Caption := TextArg(AArguments, 1);
end;

function TuiCheckBox_GetChecked(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysBool(AVM, TTUICheckBox(TuiControl(AArguments)).Checked);
end;

function TuiCheckBox_SetChecked(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TTUICheckBox(TuiControl(AArguments)).Checked := Boolean(AArguments[1].Data^);
end;

function TuiTextBox_New(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := TuiControl_New(AVM, AArguments, AResult);
  TTUITextBox(TuiControl(AArguments)).Text := TextArg(AArguments, 5);
end;

function TuiTextBox_GetText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, TTUITextBox(TuiControl(AArguments)).Text);
end;

function TuiTextBox_SetText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TTUITextBox(TuiControl(AArguments)).Text := TextArg(AArguments, 1);
end;

function TuiMemo_New(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := TuiControl_New(AVM, AArguments, AResult);
  TTUIMemo(TuiControl(AArguments)).Text := TextArg(AArguments, 5);
end;

function TuiMemo_GetText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysStr(AVM, TTUIMemo(TuiControl(AArguments)).Text);
end;

function TuiMemo_SetText(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TTUIMemo(TuiControl(AArguments)).Text := TextArg(AArguments, 1);
end;

function TuiListView_New(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := TuiControl_New(AVM, AArguments, AResult);
end;

function TuiListView_Add(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TTUIListView(TuiControl(AArguments)).AddItem(TextArg(AArguments, 1));
end;

function TuiListView_Clear(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TTUIListView(TuiControl(AArguments)).Clear;
end;

function TuiListView_GetCount(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysInt(AVM, TTUIListView(TuiControl(AArguments)).Count);
end;

function TuiListView_GetSelectedIndex(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysInt(AVM, TTUIListView(TuiControl(AArguments)).SelectedIndex);
end;

function TuiListView_SetSelectedIndex(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TTUIListView(TuiControl(AArguments)).SelectedIndex := TextInt(AArguments, 1);
end;

function TuiListView_GetSelectedItem(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  List: TTUIListView;
begin
  Result := True;
  List := TTUIListView(TuiControl(AArguments));
  AResult := SysStr(AVM, List[List.SelectedIndex]);
end;

function TuiProgressBar_New(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := TuiControl_New(AVM, AArguments, AResult);
  TTopazTUIProgressBar(TuiControl(AArguments)).Maximum := TextInt(AArguments, 5);
end;

function TuiProgressBar_GetValue(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysInt(AVM, TTopazTUIProgressBar(TuiControl(AArguments)).Value);
end;

function TuiProgressBar_SetValue(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TTopazTUIProgressBar(TuiControl(AArguments)).Value := TextInt(AArguments, 1);
end;

function TuiProgressBar_GetMaximum(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  AResult := SysInt(AVM, TTopazTUIProgressBar(TuiControl(AArguments)).Maximum);
end;

function TuiProgressBar_SetMaximum(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  TTopazTUIProgressBar(TuiControl(AArguments)).Maximum := TextInt(AArguments, 1);
end;

{ TTopazXTypeTUIEvent }

constructor TTopazXTypeTUIEvent.Create(AVM: TTopazXVirtualMachine);
begin
  inherited Create;

  FVM := AVM;
  FCustomName := 'TUIEVENT';
  FSourceName := 'TuiEvent';
  DocComment := 'One keyboard, mouse or resize event read from the terminal.';
end;

procedure TTopazXTypeTUIEvent.Setup;
var
  IntegerType, BooleanType, StringType, KindType: TTopazXType;
begin
  inherited Setup;

  IntegerType := VM.BasicTypeByKind(okInt64);
  BooleanType := VM.BasicTypeByKind(okBoolean);
  StringType := VM.BasicTypeByKind(okUnicodeString);
  KindType := VM.Modules[Hash('CORE.TUI')].Types[Hash('TUIEVENTKIND')];

  NativeProperty(VM, Self, 'Kind', KindType, @TuiEvent_Kind, nil);
  NativeProperty(VM, Self, 'Key', IntegerType, @TuiEvent_Key, nil);
  NativeProperty(VM, Self, 'Character', StringType, @TuiEvent_Character, nil);
  NativeProperty(VM, Self, 'Shift', BooleanType, @TuiEvent_Shift, nil);
  NativeProperty(VM, Self, 'Ctrl', BooleanType, @TuiEvent_Ctrl, nil);
  NativeProperty(VM, Self, 'Alt', BooleanType, @TuiEvent_Alt, nil);
  NativeProperty(VM, Self, 'X', IntegerType, @TuiEvent_X, nil);
  NativeProperty(VM, Self, 'Y', IntegerType, @TuiEvent_Y, nil);
  NativeProperty(VM, Self, 'Width', IntegerType, @TuiEvent_Width, nil);
  NativeProperty(VM, Self, 'Height', IntegerType, @TuiEvent_Height, nil);
  NativeProperty(VM, Self, 'Button', IntegerType, @TuiEvent_Button, nil);
  NativeProperty(VM, Self, 'Wheel', IntegerType, @TuiEvent_Wheel, nil);
end;

procedure TTopazXTypeTUIEvent.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);

  AObject.TypData := TTopazTUIEventData.Create(AObject);
end;

procedure TTopazXTypeTUIEvent.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;

  inherited FinalizeObject(AObject);
end;

function TTopazXTypeTUIEvent.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

{ TTopazXTypeTUIControl }

constructor TTopazXTypeTUIControl.Create(AVM: TTopazXVirtualMachine;
  const AName: UnicodeString);
begin
  inherited Create;

  FVM := AVM;
  FCustomName := TopazUpperCase(AName);
  FSourceName := AName;
  DocComment := 'Terminal component. Draw it every frame and pass events to Handle.';
end;

procedure TTopazXTypeTUIControl.Setup;
var
  IntegerType, BooleanType, EventType: TTopazXType;
begin
  inherited Setup;

  IntegerType := VM.BasicTypeByKind(okInt64);
  BooleanType := VM.BasicTypeByKind(okBoolean);
  EventType := VM.Modules[Hash('CORE.TUI')].Types[Hash('TUIEVENT')];

  NativeProperty(VM, Self, 'X', IntegerType, @TuiControl_GetX, nil);
  NativeProperty(VM, Self, 'Y', IntegerType, @TuiControl_GetY, nil);
  NativeProperty(VM, Self, 'Width', IntegerType, @TuiControl_GetWidth, nil);
  NativeProperty(VM, Self, 'Height', IntegerType, @TuiControl_GetHeight, nil);
  NativeProperty(VM, Self, 'Visible', BooleanType, @TuiControl_GetVisible, @TuiControl_SetVisible);
  NativeProperty(VM, Self, 'Enabled', BooleanType, @TuiControl_GetEnabled, @TuiControl_SetEnabled);
  NativeProperty(VM, Self, 'Focused', BooleanType, @TuiControl_GetFocused, @TuiControl_SetFocused);
  NativeMethod(Self, 'SetBounds', @TuiControl_SetBounds, nil,
    ['X', 'Y', 'Width', 'Height'], [IntegerType, IntegerType, IntegerType, IntegerType]);
  NativeMethod(Self, 'Draw', @TuiControl_Draw, nil, [], []);
  NativeMethod(Self, 'Handle', @TuiControl_Handle, BooleanType, ['Event'], [EventType]);

  SetupMembers;
end;

procedure TTopazXTypeTUIControl.InitializeObject(AObject: TTopazXObject);
var
  Data: TTopazTUIControlData;
begin
  inherited InitializeObject(AObject);

  Data := TTopazTUIControlData.Create(AObject);
  Data.Control := CreateControl;
  Data.Control.OnClick := @Data.Click;
  AObject.TypData := Data;
end;

procedure TTopazXTypeTUIControl.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;

  inherited FinalizeObject(AObject);
end;

function TTopazXTypeTUIControl.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

{ TTopazXTypeTUILabel }

function TTopazXTypeTUILabel.CreateControl: TTUIControl;
begin
  Result := TTopazTUILabel.Create(TuiTerminal);
end;

procedure TTopazXTypeTUILabel.SetupMembers;
var
  I, S: TTopazXType;
begin
  I := VM.BasicTypeByKind(okInt64);
  S := VM.BasicTypeByKind(okUnicodeString);

  NativeMethod(Self, 'New', @TuiLabel_New, Self, ['X', 'Y', 'Width', 'Height', 'Text'],
    [I, I, I, I, S], 0, True);
  NativeProperty(VM, Self, 'Text', S, @TuiLabel_GetText, @TuiLabel_SetText);
  NativeProperty(VM, Self, 'Alignment', VM.Modules[Hash('CORE.TUI')].Types[Hash('TUIALIGN')],
    @TuiLabel_GetAlignment, @TuiLabel_SetAlignment);
end;

{ TTopazXTypeTUIButton }

function TTopazXTypeTUIButton.CreateControl: TTUIControl;
begin
  Result := TTUIButton.Create(TuiTerminal);
end;

procedure TTopazXTypeTUIButton.SetupMembers;
var
  I, S: TTopazXType;
begin
  I := VM.BasicTypeByKind(okInt64);
  S := VM.BasicTypeByKind(okUnicodeString);

  NativeMethod(Self, 'New', @TuiButton_New, Self, ['X', 'Y', 'Width', 'Height', 'Text'],
    [I, I, I, I, S], 0, True);
  NativeProperty(VM, Self, 'Text', S, @TuiButton_GetText, @TuiButton_SetText);
  NativeProperty(VM, Self, 'Clicked', VM.BasicTypeByKind(okBoolean), @TuiButton_GetClicked, nil);
end;

{ TTopazXTypeTUICheckBox }

function TTopazXTypeTUICheckBox.CreateControl: TTUIControl;
begin
  Result := TTUICheckBox.Create(TuiTerminal);
end;

procedure TTopazXTypeTUICheckBox.SetupMembers;
var
  I, S: TTopazXType;
begin
  I := VM.BasicTypeByKind(okInt64);
  S := VM.BasicTypeByKind(okUnicodeString);

  NativeMethod(Self, 'New', @TuiCheckBox_New, Self, ['X', 'Y', 'Width', 'Height', 'Text'],
    [I, I, I, I, S], 0, True);
  NativeProperty(VM, Self, 'Text', S, @TuiCheckBox_GetText, @TuiCheckBox_SetText);
  NativeProperty(VM, Self, 'Checked', VM.BasicTypeByKind(okBoolean),
    @TuiCheckBox_GetChecked, @TuiCheckBox_SetChecked);
end;

{ TTopazXTypeTUITextBox }

function TTopazXTypeTUITextBox.CreateControl: TTUIControl;
begin
  Result := TTUITextBox.Create(TuiTerminal);
end;

procedure TTopazXTypeTUITextBox.SetupMembers;
var
  I, S: TTopazXType;
begin
  I := VM.BasicTypeByKind(okInt64);
  S := VM.BasicTypeByKind(okUnicodeString);

  NativeMethod(Self, 'New', @TuiTextBox_New, Self, ['X', 'Y', 'Width', 'Height', 'Text'],
    [I, I, I, I, S], 0, True);
  NativeProperty(VM, Self, 'Text', S, @TuiTextBox_GetText, @TuiTextBox_SetText);
end;

{ TTopazXTypeTUIMemo }

function TTopazXTypeTUIMemo.CreateControl: TTUIControl;
begin
  Result := TTUIMemo.Create(TuiTerminal);
end;

procedure TTopazXTypeTUIMemo.SetupMembers;
var
  I, S: TTopazXType;
begin
  I := VM.BasicTypeByKind(okInt64);
  S := VM.BasicTypeByKind(okUnicodeString);

  NativeMethod(Self, 'New', @TuiMemo_New, Self, ['X', 'Y', 'Width', 'Height', 'Text'],
    [I, I, I, I, S], 0, True);
  NativeProperty(VM, Self, 'Text', S, @TuiMemo_GetText, @TuiMemo_SetText);
end;

{ TTopazXTypeTUIListView }

function TTopazXTypeTUIListView.CreateControl: TTUIControl;
begin
  Result := TTUIListView.Create(TuiTerminal);
end;

procedure TTopazXTypeTUIListView.SetupMembers;
var
  I, S: TTopazXType;
begin
  I := VM.BasicTypeByKind(okInt64);
  S := VM.BasicTypeByKind(okUnicodeString);

  NativeMethod(Self, 'New', @TuiListView_New, Self, ['X', 'Y', 'Width', 'Height'],
    [I, I, I, I], 0, True);
  NativeMethod(Self, 'Add', @TuiListView_Add, nil, ['Item'], [S]);
  NativeMethod(Self, 'Clear', @TuiListView_Clear, nil, [], []);
  NativeProperty(VM, Self, 'Count', I, @TuiListView_GetCount, nil);
  NativeProperty(VM, Self, 'SelectedIndex', I,
    @TuiListView_GetSelectedIndex, @TuiListView_SetSelectedIndex);
  NativeProperty(VM, Self, 'SelectedItem', S, @TuiListView_GetSelectedItem, nil);
end;

{ TTopazXTypeTUIProgressBar }

function TTopazXTypeTUIProgressBar.CreateControl: TTUIControl;
begin
  Result := TTopazTUIProgressBar.Create(TuiTerminal);
end;

procedure TTopazXTypeTUIProgressBar.SetupMembers;
var
  I: TTopazXType;
begin
  I := VM.BasicTypeByKind(okInt64);

  NativeMethod(Self, 'New', @TuiProgressBar_New, Self, ['X', 'Y', 'Width', 'Height', 'Maximum'],
    [I, I, I, I, I], 0, True);
  NativeProperty(VM, Self, 'Value', I, @TuiProgressBar_GetValue, @TuiProgressBar_SetValue);
  NativeProperty(VM, Self, 'Maximum', I, @TuiProgressBar_GetMaximum, @TuiProgressBar_SetMaximum);
end;

procedure RegisterTUIEnums(AVM: TTopazVirtualMachineBase);
var
  VM: TTopazXVirtualMachine;
  Module: UInt32;
  Kind: TTUIThemeKind;
  Names: array of UnicodeString = nil;
  Values: array of Int64 = nil;
begin
  VM := TTopazXVirtualMachine(AVM);
  Module := Hash('CORE.TUI');

  VM.AddEnumType('TuiEventKind', ['None', 'Key', 'Shift', 'MouseDown', 'MouseUp', 'MouseMove',
    'MouseWheel', 'MouseDoubleClick', 'Resize', 'Invalidate', 'Closed'],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10], Module);
  VM.AddEnumType('TuiLineStyle', ['Single', 'Simple', 'Rounded', 'Heavy', 'Dashed', 'DashedHeavy', 'Double'],
    [1, 0, 2, 3, 4, 5, 6], Module);
  VM.AddEnumType('TuiTextStyle', ['Bold', 'Italic', 'Faint', 'Underline', 'Strikethrough', 'Overline',
    'Blink', 'Hidden'], [0, 1, 2, 3, 4, 5, 6, 7], Module);
  VM.AddEnumType('TuiAlign', ['Left', 'Center', 'Right'], [0, 1, 2], Module);
  VM.AddEnumType('TuiVerticalAlign', ['Top', 'Center', 'Bottom'], [0, 1, 2], Module);
  VM.AddEnumType('TuiKey', ['Backspace', 'Tab', 'Enter', 'Escape', 'Space', 'Up', 'Down', 'Right',
    'Left', 'Delete', 'Home', 'End', 'F10'],
    [8, 9, 13, 27, 32, $F700, $F701, $F702, $F703, $F704, $F705, $F706, $F70A], Module);
  VM.AddEnumType('TuiMouseButton', ['Left', 'Right', 'Middle', 'Extra1', 'Extra2'],
    [1, 2, 4, 8, 16], Module);

  SetLength(Names, Ord(High(TTUIThemeKind)) + 1);
  SetLength(Values, Length(Names));

  for Kind := Low(TTUIThemeKind) to High(TTUIThemeKind) do begin
    Str(Kind, Names[Ord(Kind)]);
    Delete(Names[Ord(Kind)], 1, Length('ttk'));
    Values[Ord(Kind)] := Ord(Kind);
  end;

  VM.AddEnumType('TuiTheme', Names, Values, Module);
  VM.AddArrayType('TUITEXTSTYLES', Hash('TUITEXTSTYLE'), Module);
end;

procedure RegisterTUIComponents(AVM: TTopazVirtualMachineBase);
var
  VM: TTopazXVirtualMachine;
  Module: UInt32;

  procedure Register(AType: TTopazXTypeComponent);
  begin
    AType.Setup;
    VM.Modules[Module].AddType(AType);
  end;

begin
  VM := TTopazXVirtualMachine(AVM);
  Module := Hash('CORE.TUI');

  Register(TTopazXTypeTUIEvent.Create(VM));
  Register(TTopazXTypeTUILabel.Create(VM, 'TuiLabel'));
  Register(TTopazXTypeTUIButton.Create(VM, 'TuiButton'));
  Register(TTopazXTypeTUICheckBox.Create(VM, 'TuiCheckBox'));
  Register(TTopazXTypeTUITextBox.Create(VM, 'TuiTextBox'));
  Register(TTopazXTypeTUIMemo.Create(VM, 'TuiMemo'));
  Register(TTopazXTypeTUIListView.Create(VM, 'TuiListView'));
  Register(TTopazXTypeTUIProgressBar.Create(VM, 'TuiProgressBar'));
end;

procedure RegisterStdTUI(AVM: TTopazVirtualMachineBase);
var
  VM: TTopazXVirtualMachine;
  S, I, B, ColorType, LineType, AlignType, VerticalType, ThemeType, StylesType, EventType: TTopazXType;
  ColorAlias: TTopazXTypeAlias;

  function TypeOf(const AName: UnicodeString): TTopazXType;
  begin
    Result := VM.Modules[Hash('CORE.TUI')].Types[Hash(AName)];
  end;

  procedure Add(const AName: UnicodeString; ACode: TTopazXFunctionOverloadCodePtr;
    const ANames: array of UnicodeString; const ATypes: array of TTopazXType;
    AReturn: TTopazXType; ADefaults: SizeInt = 0);
  begin
    SysAddFunc(AVM, 'CORE.TUI', AName, ACode, ANames, ATypes, AReturn, ADefaults);
  end;

begin
  VM := TTopazXVirtualMachine(AVM);
  S := VM.BasicTypeByKind(okUnicodeString);
  I := VM.BasicTypeByKind(okInt64);
  B := VM.BasicTypeByKind(okBoolean);
  ColorType := VM.Modules[TopazGUIHashModule].Types[TopazGUIHashColor];

  ColorAlias := TTopazXTypeAlias.Create('COLOR', ColorType);
  ColorAlias.VM := VM;
  ColorAlias.SourceName := 'Color';
  ColorAlias.Setup;
  VM.Modules[Hash('CORE.TUI')].AddType(ColorAlias);

  RegisterTUIEnums(AVM);
  RegisterTUIComponents(AVM);

  LineType := TypeOf('TUILINESTYLE');
  AlignType := TypeOf('TUIALIGN');
  VerticalType := TypeOf('TUIVERTICALALIGN');
  ThemeType := TypeOf('TUITHEME');
  StylesType := TypeOf('TUITEXTSTYLES');
  EventType := TypeOf('TUIEVENT');

  Add('OPEN', @TuiOpen, [], [], B);
  Add('CLOSE', @TuiClose, [], [], B);
  Add('WIDTH', @TuiWidth, [], [], I);
  Add('HEIGHT', @TuiHeight, [], [], I);
  Add('SETSIZE', @TuiSetSize, ['WIDTH', 'HEIGHT'], [I, I], B);
  Add('SETTHEME', @TuiSetTheme, ['THEME'], [ThemeType], B);
  Add('RGB', @TuiRgb, ['RED', 'GREEN', 'BLUE'], [I, I, I], ColorType);
  Add('CLEAR', @TuiClear, ['BACKGROUND'], [ColorType], B, 1);
  Add('PUT', @TuiPut, ['X', 'Y', 'TEXT', 'FOREGROUND', 'BACKGROUND', 'STYLES'],
    [I, I, S, ColorType, ColorType, StylesType], B, 3);
  Add('TEXTBLOCK', @TuiTextBlock,
    ['TEXT', 'X', 'Y', 'WIDTH', 'HEIGHT', 'ALIGN', 'VERTICALALIGN', 'FOREGROUND', 'BACKGROUND'],
    [S, I, I, I, I, AlignType, VerticalType, ColorType, ColorType], B, 4);
  Add('FILL', @TuiFill, ['X', 'Y', 'WIDTH', 'HEIGHT', 'CHAR', 'FOREGROUND', 'BACKGROUND'],
    [I, I, I, I, S, ColorType, ColorType], B, 3);
  Add('BOX', @TuiBox, ['X', 'Y', 'WIDTH', 'HEIGHT', 'STYLE', 'FOREGROUND', 'BACKGROUND'],
    [I, I, I, I, LineType, ColorType, ColorType], B, 3);
  Add('LINE', @TuiLine, ['X1', 'Y1', 'X2', 'Y2', 'CHAR', 'FOREGROUND', 'BACKGROUND'],
    [I, I, I, I, S, ColorType, ColorType], B, 3);
  Add('SHADOW', @TuiShadow, ['X', 'Y', 'WIDTH', 'HEIGHT', 'COLOR'], [I, I, I, I, ColorType], B);
  Add('CURSOR', @TuiCursor, ['X', 'Y'], [I, I], B);
  Add('PRESENT', @TuiPresent, [], [], B);
  Add('SNAPSHOT', @TuiSnapshot, [], [], S);
  Add('POLL', @TuiPoll, ['TIMEOUT'], [I], EventType);
end;
