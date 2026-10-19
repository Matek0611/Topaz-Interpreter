unit Topaz.UI;

{$codepage utf8}
{$mode objfpc}{$H+}
{$modeswitch advancedrecords}
{$modeswitch typehelpers}
{$macro on}
{$ifdef Darwin}
  {$modeswitch objectivec1}
{$endif}
{$warn 5028 off : Local $1 "$2" is not used}

interface

uses
  {$ifdef Darwin}
  MacOSAll, CocoaAll,
  {$endif}
  {$ifdef Unix}
  BaseUnix, Unix,
  {$endif}
  {$ifdef Windows}
  Windows, ComObj, DwmApi, UxTheme, CommCtrl, ActiveX,
  {$endif}
  Classes, SysUtils, Math, Variants;

{$packenum 1}
{$undef IMPLEMENTATION_SECTION}

type

  { TPointF }

  TPointF = packed record
  public
    X, Y: Double;
  public
    constructor Create(AX, AY: Double);

    class operator :=(P: TPointF): TPoint;
    class operator :=(P: TPoint): TPointF;
  end;

  { TTopazUIRect }

  TTopazUIRect = record
  public
    Left, Top, Right, Bottom: Double;
  public
    constructor Create(ALeft, ATop, ARight, ABottom: Double);

    class function Empty: TTopazUIRect; inline; static;
  end;

  PTopazUIApplication = ^TTopazUIApplication;
  PTopazUIWindow = ^TTopazUIWindow;
  PTopazUIContextMenuItem = ^TTopazUIContextMenuItem;

  TTopazUIColor = type $00000000..$FFFFFFFF; // #RRGGBBAA
  PTopazUIColor = ^TTopazUIColor;

  { TTopazUIColorHelper }

  TTopazUIColorHelper = type helper for TTopazUIColor
  public
    function IsTransparent: Boolean;
    function HasTransparency: Boolean;

    class function Black: TTopazUIColor; inline; static;
    class function White: TTopazUIColor; inline; static;
    class function Selection: TTopazUIColor; inline; static;
  end;

  TTopazUIEventType = (
    // base events
    uieCreate, uieDestroy,
    // drawing events
    uiePaint,
    // window events
    uieHitTest, uieCloseQuery, uieDPIChanged,
    // bounds events
    uieResized, uieResizing, uieMoved, uieMoving,
    // mouse events
    uieMouseEnter, uieMouseLeave, uieMouseMove, uieMouseDown, uieMouseUp,
    uieClick,
    // touch screen events
    uieTouch, uieGesture
  );

  TTopazUIEventMouseButton = (
    embPrimary := 1, embSecondary := 2, embAuxiliary := 4,
    embFirstExtra := 8, embSecondExtra := 16
  );

  TTopazUIEventTouchType = (
    ettNone := 0,
    ettBegin := 1, ettUpdate := 2, ettEnd := 4, ettCancel := 8
  );

  { TTopazUIEventTouch }

  TTopazUIEventTouch = packed record
  public
    &Type: TTopazUIEventTouchType;
    ScreenOrigin: TPoint;
    Radius: TPointF;
    Rotation: Double;
    Force: Single;
  end;

  TTopazUIEventGestureType = (
    egNone := 0,
    egStart := 1, egEnd := 2,
    egZoom := 4, egPan := 8, egRotate := 16,
    egDoubleTap := 32, egPressedTap := 64
  );

  { TTopazUIEventGesture }

  TTopazUIEventGesture = packed record
  public
    &Type: TTopazUIEventGestureType;
    Rotation: Double;
    Scale: Single;
  end;

  TTopazUIEventTouchMode = (etmSimple := 0, etmAdvanced := 1);

  { TTopazUIEvent }

  TTopazUIEvent = packed record
  public
    &Type: TTopazUIEventType;
    Target: Pointer;
    Result: Pointer;
    TimeStamp: TDateTime;
    Dimensions: TPoint;
    LocalOrigin, GlobalOrigin: TPoint;
    LocalPosition, GlobalPosition: TPoint;
    MouseButtons: UInt8;
    MouseClicks: UInt16;
    ScrollingDeltaX, ScrollingDeltaY: Double;
    ShiftKey: Boolean;
    AltKey: Boolean;
    AltGrKey: Boolean;
    CtrlKey: Boolean;
    MetaKey: Boolean;
    KeyCode: UInt16;
    TouchMode: TTopazUIEventTouchMode;
    Gesture: TTopazUIEventGesture;
    Touches: array of TTopazUIEventTouch;
  private
    procedure InitGlobals; inline;
  public
    constructor Create(AType: TTopazUIEventType; ATarget: Pointer; AResult: Pointer = nil);
  end;

  PTopazUIEvent = ^TTopazUIEvent;
  TTopazUIEventProc = function(AEvent: PTopazUIEvent): Boolean;

  { TTopazUIBoxPart }

  TTopazUIBoxPart = packed record
  public
    Left, Top, Right, Bottom: Int64;
  public
    constructor Create(ALeft, ATop, ARight, ABottom: Int64);
    constructor Create(AInline, ABlock: Int64);
    constructor Create(AAll: Int64);

    function IsEmpty: Boolean; inline;
  end;

  { TTopazUIBox }

  TTopazUIBox = packed record
  public
    Margins: TTopazUIBoxPart;
    Padding: TTopazUIBoxPart;
    Left, Top, Width, Height: Int64;
  end;

  TTopazUIHandle = UInt64;

  { TTopazUIBase }

  TTopazUIBase = packed record
  public
    Handle: TTopazUIHandle;
    Events: TTopazUIEventProc;
    Metadata: Pointer;
    Box: TTopazUIBox;
    TouchMode: TTopazUIEventTouchMode;
    IsRedrawing: Boolean;
  public
    procedure Reset;
    function Initialized: Boolean;
    procedure Redraw;

    function SendEvent(AEvent: TTopazUIEvent): Boolean;
  end;

  TTopazUIElementFontStyle = (
    fsNormal, fsItalic, fsOblique
  );

  TTopazUIElementFontVariant = (
    fvSmallCaps, fvLigatures, fvOldstyleFigures, fvTabularFigures, fvFractions,
    fvDiscretionaryLigatures
  );

  TTopazUIElementFontVariants = set of TTopazUIElementFontVariant;

  { TTopazUIElementFont }

  TTopazUIElementFont = packed record
  public
    Name: UnicodeString;
    Size: Double;
    Width: Double;
    Style: TTopazUIElementFontStyle;
    Variants: TTopazUIElementFontVariants;
    Weight: UInt16;
  public
    procedure Init;
  end;

  TTopazUIElementTextDecorationStyle = (
    tdsSolid, tdsDouble, tdsDotted, tdsDashed, tdsWavy
  );

  { TTopazUIElementTextDecoration }

  TTopazUIElementTextDecoration = packed record
  public
    Color: TTopazUIColor;
    Style: TTopazUIElementTextDecorationStyle;
    Offset: Double;
    Thickness: Double;
    SkipInk: Boolean;
  public
    constructor Create(AColor: TTopazUIColor; AStyle: TTopazUIElementTextDecorationStyle;
      AOffset: Double = 1; AThickness: Double = 1; ASkipInk: Boolean = True);
  end;

  TTopazUIElementTextDecorations = array of TTopazUIElementTextDecoration;

  { TTopazUIElementTextDecorationsHelper }

  TTopazUIElementTextDecorationsHelper = type helper for TTopazUIElementTextDecorations
  public
    procedure Add(ADecoration: TTopazUIElementTextDecoration);
  end;

  TTopazUIElementTextPosition = (
    tpStart, tpEnd, tpCenter, tpJustify
  );

  TTopazUIElementTextWrap = (
    twNone, twStable, twBalance, twPretty
  );

  { TTopazUIElementTextOutline }

  TTopazUIElementTextOutline = packed record
  public
    Size: Double;
    Color: TTopazUIColor;
  public
    procedure Init;
  end;

  TTopazUIElementTextRubyAlign = (
    raStart, raCenter, raSpaceBetween, raSpaceAround
  );

  TTopazUIElementTextRubyPosition = (
    rpOver, rpUnder, rpInterCharacter
  );

  { TTopazUIElementTextRuby }

  TTopazUIElementTextRuby = packed record
  public
    Content: UnicodeString;
    Align: TTopazUIElementTextRubyAlign;
    Position: TTopazUIElementTextRubyPosition;
  public
    procedure Init;
  end;

  PTopazUIElementText = ^TTopazUIElementText;

  { TTopazUIElementText }

  TTopazUIElementText = packed record
  public
    Content: UnicodeString;
    Visible: Boolean;
    Color: TTopazUIColor;
    Font: TTopazUIElementFont;
    Decoration: TTopazUIElementTextDecorations;
    Offset: TPointF;
    VerticalPosition, HorizontalPosition: TTopazUIElementTextPosition;
    LetterSpacing: Double;
    LineHeight: Double;
    Wrap: TTopazUIElementTextWrap;
    Overflow: UnicodeString;
    Angle: Double;
    Indent: Double;
    Outline: TTopazUIElementTextOutline;
    Ruby: TTopazUIElementTextRuby;
  public
    procedure Init;

    class operator Initialize(var AText: TTopazUIElementText);
  end;

  { TTopazUIElementTextSelectionPositionRange }

  TTopazUIElementTextSelectionPositionRange = record
    From, &To: SizeInt;
  end;

  { TTopazUIElementTextSelection }

  TTopazUIElementTextSelection = packed record
  public
    ForegroundColor, BackgroundColor: TTopazUIColor;
    Rounding: Single;
    Positions: array of TTopazUIElementTextSelectionPositionRange;
  public
    procedure Init;

    procedure Select(AFrom, ATo: SizeInt);
    procedure Deselect(AFrom, ATo: SizeInt);
  end;

  PTopazUIElementTextSelection = ^TTopazUIElementTextSelection;

  { TTopazUIElementTextBlock }

  TTopazUIElementTextBlock = packed record
  public
    Parts: array of TTopazUIElementText;
    Selection: TTopazUIElementTextSelection;
    Bounds: TTopazUIRect;
  public
    procedure Init;

    class operator Initialize(var ABlock: TTopazUIElementTextBlock);

    procedure AddText(AText: TTopazUIElementText);
  end;

  { TTopazUIElementShapeBrushGradientStop }

  TTopazUIElementShapeBrushGradientStop = record
  public
    Position: Single;
    Color: TTopazUIColor;
  public
    constructor Create(APosition: Single; AColor: TTopazUIColor);

    function IsEmpty: Boolean; inline;
  end;

  TTopazUIElementShapeBrushKind = (
    bkSolid, bkGradient, bkImage
  );

  { TTopazUIElementShapeBrush }

  TTopazUIElementShapeBrush = packed record
  public
    procedure Init;

    class operator Initialize(var ABrush: TTopazUIElementShapeBrush);
    class operator Finalize(var ABrush: TTopazUIElementShapeBrush);
  public
    case Kind: TTopazUIElementShapeBrushKind of
      bkSolid: (Color: TTopazUIColor);
      bkGradient: (Gradient: array[0..15] of TTopazUIElementShapeBrushGradientStop);
      bkImage: (ImageData: Pointer);
  end;

  { TTopazUIElementShape }

  TTopazUIElementShape = packed record
  public

  end;

  PTopazUIElement = ^TTopazUIElement;
  TTopazUIElements = array of PTopazUIElement;

  PTopazUIElementProperties = ^TTopazUIElementProperties;

  { TTopazUIElementProperties }

  TTopazUIElementProperties = packed record
  public
    Visible: Boolean;
    Text: TTopazUIElementTextBlock;
    Container: Boolean;

    Other: array of Variant;
  public
    procedure Init;
    procedure Done;
  end;

  TTopazUIElementParentType = (
    eptNone, eptWindow, eptElement, eptMenuItem
  );

  { TTopazUIElement }

  TTopazUIElement = packed record
  public
    procedure Init;
    procedure Done;

    procedure AddChild(AChild: PTopazUIElement);
    procedure RemoveChild(AChild: PTopazUIElement; AFree: Boolean = True);
  public
    Base: TTopazUIBase;
    Children: TTopazUIElements;
    Properties: TTopazUIElementProperties;

    case ParentType: TTopazUIElementParentType of
      eptNone:
        ();
      eptWindow:
        (ParentWindow: PTopazUIWindow);
      eptElement:
        (ParentElement: PTopazUIElement);
      eptMenuItem:
        (ParentMenuItem: PTopazUIContextMenuItem);
  end;

  { TTopazUIElementFactory }

  TTopazUIElementFactory = packed record
  public
    //function NewLabel: PTopazUIElement;
  end;

  TTopazUIContextMenuItemKind = (
    mikNormal, mikSeparator, mikCombobox, mikTextbox, mikElement
  );

  { TTopazUIContextMenuItem }

  TTopazUIContextMenuItem = packed record
  public
    Name: UnicodeString;
    Subitems: array of TTopazUIContextMenuItem;
    Kind: TTopazUIContextMenuItemKind;
    Text: UnicodeString;
    Checked: Boolean;
    Visible: Boolean;
    Values: array of UnicodeString;
    Icon: Pointer;
    OnClick: TProcedure;
  private
    procedure Init(AName: UnicodeString);
  public
    constructor CreateNormal(AName, ACaption: UnicodeString; AChecked: Boolean;
      AOnClick: TProcedure);
    constructor CreateSeparator(AName: UnicodeString);
    constructor CreateCombobox(AName, ADefaultValue: UnicodeString;
      AValues: array of UnicodeString; AOnSelect: TProcedure);
    constructor CreateTextbox(AName, AValue: UnicodeString;
      AOnAccept: TProcedure);

    procedure AddSubitem(AItem: TTopazUIContextMenuItem);
    procedure AddValue(AValue: UnicodeString);
  end;

  PTopazUIContextMenu = ^TTopazUIContextMenu;

  { TTopazUIContextMenu }

  TTopazUIContextMenu = packed record
  public
    Metadata: Pointer;
    Items: array of TTopazUIContextMenuItem;
  public
    procedure Init;
    procedure Done;

    procedure Rebuild;
    procedure Show(AHandle: TTopazUIHandle; X, Y: SizeInt);
  end;

  TTopazUIWindowUpdatePart = (
    wupBoxBounds, wupBoxPadding, wupTouchMode,
    wupTitle,
    wupTitlebarButtons, wupTitlebarColor, wupTitlebarVisibility,
    wupResizeable, wupTopmost, wupColor, wupEffects, wupOpacity,
    wupBorderStyle, wupBorderColor, wupBorderVisibility
  );
  TTopazUIWindowUpdateParts = set of TTopazUIWindowUpdatePart;

  TTopazUIWindowEffect = (
    weDark = 1, weShadow, weBlur, weBackdrop, weTaskbarInvisible,
    weNoAnimations
  );
  TTopazUIWindowEffects = set of TTopazUIWindowEffect;

  TTopazUIWindowTitlebarButton = (
    wtbMinimize, wtbZoom, wtbClose
  );
  TTopazUIWindowTitlebarButtons = set of TTopazUIWindowTitlebarButton;

  { TTopazUIWindowTitlebar }

  TTopazUIWindowTitlebar = packed record
  public
    Title: UnicodeString;
    Buttons: TTopazUIWindowTitlebarButtons;
    Color: TTopazUIColor;
    Visible: Boolean;
  end;

  TTopazUIWindowBorderStyle = (
    wbsNormal, wbsDialog, wbsUtility, wbsPlain
  );

  { TTopazUIWindowBorder }

  TTopazUIWindowBorder = packed record
  public
    Style: TTopazUIWindowBorderStyle;
    Color: TTopazUIColor;
    Visible: Boolean;
  end;

  { TTopazUIWindow }

  TTopazUIWindow = packed record
  public
    Base: TTopazUIBase;
    Application: PTopazUIApplication;
    Parent: PTopazUIWindow;
    Elements: TTopazUIElements;
    PPI: UInt16;
    Titlebar: TTopazUIWindowTitlebar;
    Resizeable: Boolean;
    Focusable: Boolean;
    Topmost: Boolean;
    Border: TTopazUIWindowBorder;
    Color: TTopazUIColor;
    Effects: TTopazUIWindowEffects;
    MousePosition: TPoint;
    Opacity: Byte;
  public
    procedure Init(ASelf: PTopazUIWindow; AApplication: PTopazUIApplication;
      AParent: PTopazUIWindow);
    procedure Done;

    procedure Update(AParts: TTopazUIWindowUpdateParts);
    procedure UpdateAll;
    procedure UpdateBounds;

    procedure Center(ARelativeToParent: Boolean = False);
    procedure Show;

    function ScaleValue(AValue: Int64): Int64; overload;
    function ScaleValue(AValue: Double): Double; overload;
  end;

  TTopazUIAnimationManager = class;

  { TTopazUIApplication }

  TTopazUIApplication = packed record
  public
    Handle: TTopazUIHandle;
    Running: Boolean;
    Terminated: Boolean;
    PPI: UInt16;
    VisibleWindows: Int64;
    Windows: array of PTopazUIWindow;
    Animations: TTopazUIAnimationManager;
  public
    procedure Init;
    procedure Done;

    procedure Run;
    procedure UpdateEvents;
    procedure Terminate;

    function ScaleValue(AValue: Int64): Int64; overload;
    function ScaleValue(AValue: Double): Double; overload;

    function CreateWindow(AParent: PTopazUIWindow = nil): PTopazUIWindow;
    function RemoveWindow(AWindow: PTopazUIWindow): Boolean;
    function FindWindow(AHandle: TTopazUIHandle): PTopazUIWindow;
    procedure ClearWindows;
    function LastWindow: PTopazUIWindow; inline;
  end;

const
  ANIM_INFINITE_LOOPS = -1;
  ANIM_BEZIER_LUT_SIZE = 32;

type

  TTopazUIAnimationDirection = (
    adNormal,
    adReverse,
    adAlternate,
    adAlternateReverse
  );

  TTopazUIAnimationState = (asPending, asRunning, asFinished);

  TTopazUIAnimationRedrawProc = procedure of object;

  { TTopazUIAnimationCubicBezier }

  TTopazUIAnimationCubicBezier = record
  private
    LUT: array[0..ANIM_BEZIER_LUT_SIZE] of Double;
    Initialized: Boolean;

    procedure Precompute;
  public
    X1, Y1, X2, Y2: Double;
  public
    constructor Create(AX1, AY1, AX2, AY2: Double);

    function Solve(t: Double): Double;

    class function Linear: TTopazUIAnimationCubicBezier; static;
    class function Ease: TTopazUIAnimationCubicBezier; static;
    class function EaseIn: TTopazUIAnimationCubicBezier; static;
    class function EaseOut: TTopazUIAnimationCubicBezier; static;
    class function EaseInOut: TTopazUIAnimationCubicBezier; static;
  end;

  { TTopazUIAnimationKeyframe }

  TTopazUIAnimationKeyframe = record
  public
    Progress: Double;
    Value: Double;
    Easing: TTopazUIAnimationCubicBezier;
  end;

  { TTopazUIAnimation }

  TTopazUIAnimation = class(TInterfacedObject)
  private
    FCurrentValue: Double;
    FState: TTopazUIAnimationState;
    FTarget: Pointer;
    FRedrawProc: TTopazUIAnimationRedrawProc;
    FKeyframes: array of TTopazUIAnimationKeyframe;
    FDuration: Double;
    FDelay: Double;
    FElapsedTime: Double;
    FDirection: TTopazUIAnimationDirection;
    FLoopCount: Integer;
    FDetailed: Boolean;

    function CalculateKeyframeValue(AProgress: Double): Double;
    procedure SortKeyframes;
  public
    constructor Create(ATarget: PDouble; ADurationSec: Double);
    constructor Create(ATarget: PInt64; ADurationSec: Double);
    destructor Destroy; override;

    function AddKeyframe(AProgressPercent, AValue: Double): TTopazUIAnimation; overload;
    function AddKeyframe(AProgressPercent, AValue: Double; AEasing: TTopazUIAnimationCubicBezier): TTopazUIAnimation; overload;

    function SetLoop(ACount: Integer = ANIM_INFINITE_LOOPS): TTopazUIAnimation;
    function SetDirection(ADir: TTopazUIAnimationDirection): TTopazUIAnimation;
    function SetDelay(ADelaySec: Double): TTopazUIAnimation;

    function SetRedrawProc(AHandler: TTopazUIAnimationRedrawProc): TTopazUIAnimation;

    procedure Update(ADeltaTime: Double);
    procedure Cancel;

    property Target: Pointer read FTarget;
    property CurrentValue: Double read FCurrentValue;
    property State: TTopazUIAnimationState read FState;
  end;

  { TTopazUIAnimationManager }

  TTopazUIAnimationManager = class(TInterfacedObject)
  private
    FAnimations: TList;
    FLastTime, FCurrentTime, FDeltaTime: Double;
  public
    constructor Create;
    destructor Destroy; override;

    function Animate(ATarget: PDouble; AFromVal, AToVal, ADurationSec: Double;
      AEasing: TTopazUIAnimationCubicBezier): TTopazUIAnimation; overload;
    function Animate(ATarget: PDouble; AToVal, ADurationSec: Double;
      AEasing: TTopazUIAnimationCubicBezier): TTopazUIAnimation; overload;
    function Animate(ATarget: PInt64; AFromVal, AToVal: Int64; ADurationSec: Double;
      AEasing: TTopazUIAnimationCubicBezier): TTopazUIAnimation; overload;
    function Animate(ATarget: PInt64; AToVal: Int64; ADurationSec: Double;
      AEasing: TTopazUIAnimationCubicBezier): TTopazUIAnimation; overload;

    function CreateKeyframeAnimation(ATarget: PDouble; ADurationSec: Double): TTopazUIAnimation; overload;
    function CreateKeyframeAnimation(ATarget: PInt64; ADurationSec: Double): TTopazUIAnimation; overload;

    procedure Stop(ATarget: Pointer);
    procedure Clear;
    procedure Update;
  end;

{$packenum default}

  function IsTopazApplicationInitialized: Boolean;
  function TopazApplication: PTopazUIApplication;
  procedure ResetTopazApplication;

const
  TOPAZ_WINDOW_WIDTH_DEF = 350;
  TOPAZ_WINDOW_HEIGHT_DEF = 200;
  TOPAZ_WINDOW_COLOR = $F7F8FAFF;
  TOPAZ_WINDOW_TITLEBAR_COLOR = $185ABDFF;
  TOPAZ_WINDOW_TITLE = 'Window';

  wupAll = [Low(TTopazUIWindowUpdatePart)..High(TTopazUIWindowUpdatePart)];
  wupTitlebar = [wupTitlebarButtons, wupTitlebarColor, wupTitlebarVisibility];
  wupBorder = [wupBorderStyle, wupBorderColor, wupBorderVisibility];

implementation

{$define IMPLEMENTATION_SECTION}

uses fgl;

procedure InitializeUI; forward;
procedure FinalizeUI; forward;

{ TPointF }

constructor TPointF.Create(AX, AY: Double);
begin
  X := AX;
  Y := AY;
end;

class operator TPointF. := (P: TPointF): TPoint;
begin
  Result.X := Round(P.X);
  Result.Y := Round(P.Y);
end;

class operator TPointF. := (P: TPoint): TPointF;
begin
  Result := TPointF.Create(P.X, P.Y);
end;

{ TTopazUIRect }

constructor TTopazUIRect.Create(ALeft, ATop, ARight, ABottom: Double);
begin
  Left := ALeft;
  Top := ATop;
  Right := ARight;
  Bottom := ABottom;
end;

class function TTopazUIRect.Empty: TTopazUIRect;
begin
  Result := TTopazUIRect.Create(0, 0, 0, 0);
end;

{ TTopazUIColorHelper }

function TTopazUIColorHelper.IsTransparent: Boolean;
begin
  Result := (Self and $000000FF) = 0;
end;

function TTopazUIColorHelper.HasTransparency: Boolean;
begin
  Result := (Self and $000000FF) < $FF;
end;

class function TTopazUIColorHelper.Black: TTopazUIColor;
begin
  Result := $000000FF;
end;

class function TTopazUIColorHelper.White: TTopazUIColor;
begin
  Result := $FFFFFFFF;
end;

class function TTopazUIColorHelper.Selection: TTopazUIColor;
begin
  Result := $0078D4EE;
end;

{ TTopazUIEvent }

procedure TTopazUIEvent.InitGlobals;
begin
  TimeStamp := Now;
  Dimensions := TPoint.Zero;
  LocalOrigin := TPoint.Zero;
  GlobalOrigin := TPoint.Zero;
  LocalPosition := TPoint.Zero;
  GlobalPosition := TPoint.Zero;
  MouseButtons := 0;
  MouseClicks := 0;
  ScrollingDeltaX := 0;
  ScrollingDeltaY := 0;
  ShiftKey := false;
  AltKey := false;
  AltGrKey := false;
  CtrlKey := false;
  MetaKey := false;
  KeyCode := 0;
  TouchMode := etmSimple;
  with Gesture do begin
    &Type := egNone;
    Rotation := 0;
    Scale := 1;
  end;
  Touches := nil;
end;

constructor TTopazUIEvent.Create(AType: TTopazUIEventType; ATarget: Pointer;
  AResult: Pointer);
begin
  InitGlobals;

  &Type := AType;
  Target := ATarget;
  Result := AResult;
end;

{ TTopazUIBoxPart }

constructor TTopazUIBoxPart.Create(ALeft, ATop, ARight, ABottom: Int64);
begin
  Left := ALeft;
  Top := ATop;
  Right := ARight;
  Bottom := ABottom;
end;

constructor TTopazUIBoxPart.Create(AInline, ABlock: Int64);
begin
  Left := AInline;
  Right := AInline;
  Top := ABlock;
  Bottom := ABlock;
end;

constructor TTopazUIBoxPart.Create(AAll: Int64);
begin
  Left := AAll;
  Top := AAll;
  Right := AAll;
  Bottom := AAll;
end;

function TTopazUIBoxPart.IsEmpty: Boolean;
begin
  Result := (Left <= 0) and (Top <= 0) and (Right <= 0) and (Bottom <= 0);
end;

{ TTopazUIBase }

procedure TTopazUIBase.Reset;
begin
  Handle := 0;
  Events := nil;
  Metadata := nil;
  FillChar(Box, SizeOf(TTopazUIBox), 0);
  TouchMode := etmSimple;
  IsRedrawing := False;
end;

function TTopazUIBase.Initialized: Boolean;
begin
  Result := Handle <> 0;
end;

procedure TTopazUIBase.Redraw;
begin
  {$if defined(Windows)}
    InvalidateRect(Handle, nil, False);
  {$endif}
end;

function TTopazUIBase.SendEvent(AEvent: TTopazUIEvent): Boolean;
begin
  Result := False;

  if Assigned(Events) then
    Result := Events(@AEvent);
end;

{ TTopazUIElementFont }

procedure TTopazUIElementFont.Init;
begin
  Name := 'default';
  Size := 12;
  Width := 1;
  Style := fsNormal;
  Variants := [];
  Weight := 400;
end;

{ TTopazUIElementTextDecoration }

constructor TTopazUIElementTextDecoration.Create(AColor: TTopazUIColor;
  AStyle: TTopazUIElementTextDecorationStyle; AOffset: Double;
  AThickness: Double; ASkipInk: Boolean);
begin
  Color := AColor;
  Style := AStyle;
  Offset := AOffset;
  Thickness := AThickness;
  SkipInk := ASkipInk;
end;

{ TTopazUIElementTextDecorationsHelper }

procedure TTopazUIElementTextDecorationsHelper.Add(
  ADecoration: TTopazUIElementTextDecoration);
begin
  Insert(ADecoration, Self, Length(Self));
end;

{ TTopazUIElementTextOutline }

procedure TTopazUIElementTextOutline.Init;
begin
  Size := 0;
  Color := TTopazUIColor.White;
end;

{ TTopazUIElementTextRuby }

procedure TTopazUIElementTextRuby.Init;
begin
  Content := '';
  Align := raStart;
  Position := rpOver;
end;

{ TTopazUIElementText }

procedure TTopazUIElementText.Init;
begin
  Content := '';
  Visible := True;
  Color := TTopazUIColor.Black;
  Font.Init;
  Decoration := nil;
  Offset := TPointF.Create(0, 0);
  VerticalPosition := tpStart;
  HorizontalPosition := tpStart;
  LetterSpacing := 0;
  LineHeight := 0;
  Wrap := twStable;
  Overflow := '';
  Angle := 0;
  Indent := 0;
  Outline.Init;
  Ruby.Init;
end;

class operator TTopazUIElementText.Initialize(var AText: TTopazUIElementText);
begin
  AText.Init;
end;

{ TTopazUIElementTextSelection }

procedure TTopazUIElementTextSelection.Init;
begin
  ForegroundColor := TTopazUIColor.White;
  BackgroundColor := TTopazUIColor.Selection;
  Positions := nil;
  Rounding := 3;
end;

procedure TTopazUIElementTextSelection.Select(AFrom, ATo: SizeInt);
var
  Temp: SizeInt;
  I, NewCount: Integer;
  NewFrom, NewTo: SizeInt;
  ResultPos: array of TTopazUIElementTextSelectionPositionRange = nil;
begin
  if AFrom = ATo then
    exit;

  if AFrom > ATo then begin
    Temp := AFrom;
    AFrom := ATo;
    ATo := Temp;
  end;

  NewFrom := AFrom;
  NewTo := ATo;
  SetLength(ResultPos, Length(Positions) + 1);
  NewCount := 0;
  I := 0;

  while (I < Length(Positions)) and (Positions[I].&To < NewFrom) do begin
    ResultPos[NewCount] := Positions[I];
    Inc(NewCount);
    Inc(I);
  end;

  while (I < Length(Positions)) and (Positions[I].From <= NewTo) do begin
    if Positions[I].From < NewFrom then NewFrom := Positions[I].From;
    if Positions[I].&To > NewTo then NewTo := Positions[I].&To;
    Inc(I);
  end;

  ResultPos[NewCount].From := NewFrom;
  ResultPos[NewCount].&To := NewTo;
  Inc(NewCount);

  while I < Length(Positions) do begin
    ResultPos[NewCount] := Positions[I];
    Inc(NewCount);
    Inc(I);
  end;

  SetLength(ResultPos, NewCount);
  Positions := ResultPos;
end;

procedure TTopazUIElementTextSelection.Deselect(AFrom, ATo: SizeInt);
var
  Temp: SizeInt;
  I, NewCount: Integer;
  ResultPos: array of TTopazUIElementTextSelectionPositionRange = nil;
  CurrFrom, CurrTo: SizeInt;
begin
  if (Length(Positions) = 0) or (AFrom = ATo) then
    exit;

  if AFrom > ATo then begin
    Temp := AFrom;
    AFrom := ATo;
    ATo := Temp;
  end;

  SetLength(ResultPos, Length(Positions) + 1);
  NewCount := 0;

  for I := 0 to High(Positions) do begin
    CurrFrom := Positions[I].From;
    CurrTo := Positions[I].&To;

    if (ATo <= CurrFrom) or (AFrom >= CurrTo) then begin
      ResultPos[NewCount].From := CurrFrom;
      ResultPos[NewCount].&To := CurrTo;
      Inc(NewCount);
    end else if (AFrom > CurrFrom) and (ATo < CurrTo) then begin
      ResultPos[NewCount].From := CurrFrom;
      ResultPos[NewCount].&To := AFrom;
      Inc(NewCount);

      ResultPos[NewCount].From := ATo;
      ResultPos[NewCount].&To := CurrTo;
      Inc(NewCount);
    end else if (AFrom > CurrFrom) and (ATo >= CurrTo) then begin
      ResultPos[NewCount].From := CurrFrom;
      ResultPos[NewCount].&To := AFrom;
      Inc(NewCount);
    end else if (AFrom <= CurrFrom) and (ATo < CurrTo) then begin
      ResultPos[NewCount].From := ATo;
      ResultPos[NewCount].&To := CurrTo;
      Inc(NewCount);
    end;
  end;

  SetLength(ResultPos, NewCount);
  Positions := ResultPos;
end;

{ TTopazUIElementTextBlock }

procedure TTopazUIElementTextBlock.Init;
begin
  Parts := nil;
  Bounds := TTopazUIRect.Empty;
  Selection.Init;
end;

class operator TTopazUIElementTextBlock.Initialize(
  var ABlock: TTopazUIElementTextBlock);
begin
  ABlock.Init;
end;

procedure TTopazUIElementTextBlock.AddText(AText: TTopazUIElementText);
begin
  Insert(AText, Parts, Length(Parts));
end;

{ TTopazUIElementShapeBrushGradientStop }

constructor TTopazUIElementShapeBrushGradientStop.Create(APosition: Single;
  AColor: TTopazUIColor);
begin
  Position := APosition;
  Color := AColor;
end;

function TTopazUIElementShapeBrushGradientStop.IsEmpty: Boolean;
begin
  Result := (Position < 0) or (Color <= 0);
end;

{ TTopazUIElementShapeBrush }

procedure TTopazUIElementShapeBrush.Init;
begin
  Color := TTopazUIColor.Black;
  Kind := bkSolid;
  Gradient[0].Color := 0;
  AnsiString(ImageData) := '';
end;

class operator TTopazUIElementShapeBrush.Initialize(
  var ABrush: TTopazUIElementShapeBrush);
begin
  ABrush.Init;
end;

class operator TTopazUIElementShapeBrush.Finalize(
  var ABrush: TTopazUIElementShapeBrush);
begin
  AnsiString(ABrush.ImageData) := '';
end;

{ TTopazUIElementProperties }

procedure TTopazUIElementProperties.Init;
begin
  Text.Init;
  Container := False;

  Other := nil;
end;

procedure TTopazUIElementProperties.Done;
begin
  Other := nil;
end;

{ TTopazUIElement }

procedure TTopazUIElement.Init;
begin
  Base.Reset;
  Children := nil;
  Properties.Init;
  ParentType := eptNone;
end;

procedure TTopazUIElement.Done;
var
  I: SizeInt;
begin
  for I := Low(Children) to High(Children) do begin
    Children[I]^.Done;
    Dispose(Children[I]);
  end;

  Children := nil;
end;

procedure TTopazUIElement.AddChild(AChild: PTopazUIElement);
begin
  AChild^.ParentType := eptElement;
  AChild^.ParentElement := @Self;
  Insert(AChild, Children, Length(Children));
end;

procedure TTopazUIElement.RemoveChild(AChild: PTopazUIElement; AFree: Boolean);
var
  I: SizeInt;
begin
  for I := Low(Children) to High(Children) do begin
    if Children[I] <> AChild then
      continue;

    Delete(Children, I, 1);
    if AFree then begin
      AChild^.Done;
      Dispose(AChild);
    end;

    exit;
  end;
end;

{ TTopazUIContextMenuItem }

procedure TTopazUIContextMenuItem.Init(AName: UnicodeString);
begin
  Name := AName;
  Subitems := nil;
  Kind := mikNormal;
  Text := '';
  Checked := False;
  Visible := True;
  Values := nil;
  Icon := nil;
  OnClick := nil;
end;

constructor TTopazUIContextMenuItem.CreateNormal(AName,
  ACaption: UnicodeString; AChecked: Boolean; AOnClick: TProcedure);
begin
  Init(AName);
  Text := ACaption;
  Checked := AChecked;
  OnClick := AOnClick;
end;

constructor TTopazUIContextMenuItem.CreateSeparator(AName: UnicodeString);
begin
  Init(AName);
  Kind := mikSeparator;
end;

constructor TTopazUIContextMenuItem.CreateCombobox(AName,
  ADefaultValue: UnicodeString; AValues: array of UnicodeString;
  AOnSelect: TProcedure);
var
  i: SizeInt;
begin
  Init(AName);
  Kind := mikCombobox;
  Text := ADefaultValue;
  OnClick := AOnSelect;

  SetLength(Values, Length(AValues));
  for i := Low(AValues) to High(AValues) do
    Values[i] := AValues[i];
end;

constructor TTopazUIContextMenuItem.CreateTextbox(AName, AValue: UnicodeString;
  AOnAccept: TProcedure);
begin
  Init(AName);
  Kind := mikTextbox;
  Text := AValue;
  OnClick := AOnAccept;
end;

procedure TTopazUIContextMenuItem.AddSubitem(AItem: TTopazUIContextMenuItem);
begin
  Insert(AItem, Subitems, Length(Subitems));
end;

procedure TTopazUIContextMenuItem.AddValue(AValue: UnicodeString);
begin
  Insert(AValue, Values, Length(Values));
end;

{ TTopazUIWindow }

procedure TTopazUIWindow.UpdateAll;
begin
  Update([Low(TTopazUIWindowUpdateParts)..High(TTopazUIWindowUpdateParts)]);
end;

procedure TTopazUIWindow.UpdateBounds;
begin
  Update([wupBoxBounds]);
end;

function TTopazUIWindow.ScaleValue(AValue: Int64): Int64;
begin
  Result := Round(ScaleValue(Double(AValue)));
end;

{ TTopazUIApplication }

function TTopazUIApplication.ScaleValue(AValue: Int64): Int64;
begin
  Result := Round(AValue * PPI / 96);
end;

function TTopazUIApplication.ScaleValue(AValue: Double): Double;
begin
  Result := AValue * PPI / 96;
end;

function TTopazUIApplication.CreateWindow(AParent: PTopazUIWindow = nil): PTopazUIWindow;
begin
  New(Result);

  if Assigned(Result) then
    Result^.Init(Result, @Self, AParent);
end;

function TTopazUIApplication.RemoveWindow(AWindow: PTopazUIWindow): Boolean;
var
  i, WndPos: SizeInt;
begin
  Result := false;
  WndPos := -1;

  if not Assigned(AWindow) or (AWindow^.Application <> @Self) then
    exit;

  for i := Low(Windows) to High(Windows) do
    if Windows[i] = AWindow then begin
      WndPos := i;
      break;
    end;

  if WndPos < 0 then
    exit;

  Delete(Windows, WndPos, 1);
  AWindow^.Done;
  Dispose(AWindow);
end;

function TTopazUIApplication.FindWindow(AHandle: TTopazUIHandle
  ): PTopazUIWindow;
var
  i: SizeInt;
begin
  Result := nil;

  for i := Low(Windows) to High(Windows) do
    if Windows[i]^.Base.Handle = AHandle then
      exit(Windows[i]);
end;

procedure TTopazUIApplication.ClearWindows;
var
  i: SizeInt;
begin
  for i := Low(Windows) to High(Windows) do begin
    Windows[i]^.Done;
    Dispose(Windows[i]);
  end;

  SetLength(Windows, 0);
end;

function TTopazUIApplication.LastWindow: PTopazUIWindow;
begin
  if Length(Windows) > 0 then
    Result := Windows[High(Windows)]
  else
    Result := nil;
end;

{$i inc/topaz.ui.animations.inc}

{$ifdef Windows}
  {$i inc/topaz.ui.windows.inc}
{$else}
  {$ifdef Darwin}
    {$i inc/topaz.ui.macos.inc}
  {$else}
    {$i inc/topaz.ui.unix.inc}
  {$endif}
{$endif}

var
  App: PTopazUIApplication = nil;

function IsTopazApplicationInitialized: Boolean;
begin
  Result := Assigned(App);
end;

function TopazApplication: PTopazUIApplication;
begin
  if not Assigned(App) then begin
    New(App);
    App^.Init;
  end;

  Result := App;
end;

procedure ResetTopazApplication;
begin
  if not Assigned(App) then
    exit;

  try
    App^.Done;
  finally
    Dispose(App);
    App := nil;
  end;
end;

initialization
  InitializeUI;

finalization
  FinalizeUI;

  ResetTopazApplication;

end.
