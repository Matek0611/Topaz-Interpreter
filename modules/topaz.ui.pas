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
    class function Bounds(ALeft, ATop, AWidth, AHeight: Double): TTopazUIRect; static;

    function Width: Double; inline;
    function Height: Double; inline;
    function Contains(AX, AY: Double): Boolean;
    function Intersects(const AOther: TTopazUIRect): Boolean;
    function Inflate(ADX, ADY: Double): TTopazUIRect;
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
    uieTouch, uieGesture,
    uieDblClick, uieMouseWheel, uieKeyDown, uieKeyUp, uieChar,
    uieFocus, uieBlur, uieChange, uieInput, uieSelect, uieScroll,
    uieContextMenu, uieShow, uieHide, uieBeforePaint, uieAfterPaint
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
    Text: UnicodeString;
    DirtyRect: TTopazUIRect;
  private
    procedure InitGlobals; inline;
  public
    constructor Create(AType: TTopazUIEventType; ATarget: Pointer; AResult: Pointer = nil);
  end;

  PTopazUIEvent = ^TTopazUIEvent;
  TTopazUIEventProc = function(AEvent: PTopazUIEvent): Boolean;

  TTopazUIHandlerProc = function(AEvent: PTopazUIEvent; AUserData: Pointer): Boolean;
  TTopazUIHandlerReleaseProc = procedure(AUserData: Pointer);

  { TTopazUIEventHandler }

  TTopazUIEventHandler = record
    Name: UnicodeString;
    Proc: TTopazUIHandlerProc;
    UserData: Pointer;
    Release: TTopazUIHandlerReleaseProc;
  end;

  { TTopazUIEventHandlers }

  TTopazUIEventHandlers = packed record
  public
    Items: array of TTopazUIEventHandler;
  public
    function IndexOf(const AName: UnicodeString): SizeInt;
    function Has(const AName: UnicodeString): Boolean;
    procedure SetHandler(const AName: UnicodeString; AProc: TTopazUIHandlerProc;
      AUserData: Pointer = nil; ARelease: TTopazUIHandlerReleaseProc = nil);
    function Remove(const AName: UnicodeString): Boolean;
    procedure Clear;
    function Fire(const AName: UnicodeString; AEvent: PTopazUIEvent): Boolean;
  end;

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
    Handlers: TTopazUIEventHandlers;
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
    Angle: Single;
    Radial: Boolean;
    StopCount: Byte;
  public
    procedure Init;

    class operator Initialize(var ABrush: TTopazUIElementShapeBrush);

    procedure SetSolid(AColor: TTopazUIColor);
    procedure SetLinear(AAngle: Single; AFrom, ATo: TTopazUIColor);
    procedure SetRadial(AInner, AOuter: TTopazUIColor);
    procedure AddStop(APosition: Single; AColor: TTopazUIColor);

    class function Solid(AColor: TTopazUIColor): TTopazUIElementShapeBrush; static;
  public
    case Kind: TTopazUIElementShapeBrushKind of
      bkSolid: (Color: TTopazUIColor);
      bkGradient: (Gradient: array[0..15] of TTopazUIElementShapeBrushGradientStop);
      bkImage: (ImageData: Pointer);
  end;

  { TTopazUIElementShape }

  TTopazUIElementShape = packed record
  public
    Fill: TTopazUIElementShapeBrush;
    BorderColor: TTopazUIColor;
    BorderWidth: Single;
    Radius: Single;
  end;

  TTopazUICanvasPathKind = (cpMove, cpLine, cpQuad, cpCubic, cpClose);

  TTopazUICanvasPathCommand = record
    Kind: TTopazUICanvasPathKind;
    X1, Y1, X2, Y2, X3, Y3: Double;
  end;

  { TTopazUIElementCanvas }

  TTopazUIElementCanvas = packed record
  public
    Context: Pointer;
    Window: PTopazUIWindow;
    Width, Height: Double;
    Active: Boolean;
    Path: array of TTopazUICanvasPathCommand;
    PathX, PathY: Double;
  public
    procedure Save;
    procedure Restore;
    procedure Translate(AX, AY: Double);
    procedure ScaleBy(ASX, ASY: Double);
    procedure Rotate(ARadians: Double);
    procedure SetOpacity(AOpacity: Double);
    procedure SetShadow(AColor: TTopazUIColor; ABlur, AOffsetX, AOffsetY: Double);
    procedure ClearShadow;

    procedure ClipRect(const ARect: TTopazUIRect);
    procedure ClipRoundRect(const ARect: TTopazUIRect; ARadius: Double);
    procedure ClipPath;

    procedure FillRect(const ARect: TTopazUIRect; const ABrush: TTopazUIElementShapeBrush);
    procedure StrokeRect(const ARect: TTopazUIRect; AColor: TTopazUIColor; AWidth: Double);
    procedure FillRoundRect(const ARect: TTopazUIRect; ARadius: Double; const ABrush: TTopazUIElementShapeBrush);
    procedure StrokeRoundRect(const ARect: TTopazUIRect; ARadius: Double; AColor: TTopazUIColor; AWidth: Double);
    procedure FillEllipse(const ARect: TTopazUIRect; const ABrush: TTopazUIElementShapeBrush);
    procedure StrokeEllipse(const ARect: TTopazUIRect; AColor: TTopazUIColor; AWidth: Double);
    procedure DrawLine(AX1, AY1, AX2, AY2: Double; AColor: TTopazUIColor; AWidth: Double);

    procedure BeginPath;
    procedure MoveTo(AX, AY: Double);
    procedure LineTo(AX, AY: Double);
    procedure QuadTo(ACX, ACY, AX, AY: Double);
    procedure CurveTo(AC1X, AC1Y, AC2X, AC2Y, AX, AY: Double);
    procedure ArcTo(ACX, ACY, ARadius, AStartRad, AEndRad: Double);
    procedure ClosePath;
    procedure FillPath(const ABrush: TTopazUIElementShapeBrush);
    procedure StrokePath(AColor: TTopazUIColor; AWidth: Double);

    procedure DrawText(constref ABlock: TTopazUIElementTextBlock; const ARect: TTopazUIRect);
    procedure DrawImage(AImage: Pointer; const ARect: TTopazUIRect; AOpacity: Double = 1);
  end;

  PTopazUIElement = ^TTopazUIElement;
  TTopazUIElements = array of PTopazUIElement;
  PTopazUIElements = ^TTopazUIElements;

  PTopazUIElementProperties = ^TTopazUIElementProperties;

  TTopazUIElementKind = (ekContainer, ekDrawn, ekNative);

  TTopazUIControlKind = (
    ckContainer, ckLabel, ckButton, ckCheckbox, ckRadio, ckTextbox, ckCombobox,
    ckListBox, ckSlider, ckProgress, ckSwitch, ckImage, ckScrollView, ckTabView,
    ckSeparator, ckGroupBox
  );

  TTopazUILengthKind = (lkAuto, lkPx, lkPercent, lkFr);

  { TTopazUILength }

  TTopazUILength = packed record
  public
    Value: Double;
    Kind: TTopazUILengthKind;
  public
    class function Auto: TTopazUILength; static; inline;
    class function Px(AValue: Double): TTopazUILength; static; inline;
    class function Percent(AValue: Double): TTopazUILength; static; inline;
    class function Fr(AValue: Double): TTopazUILength; static; inline;
  end;

  TTopazUILengths = array of TTopazUILength;

  TTopazUIDisplay = (udBlock, udFlex, udGrid, udNone);
  TTopazUIPositionMode = (upStatic, upRelative, upAbsolute);
  TTopazUIFlexDirection = (fdRow, fdRowReverse, fdColumn, fdColumnReverse);
  TTopazUIFlexWrap = (fwNoWrap, fwWrap);
  TTopazUIJustify = (jcStart, jcEnd, jcCenter, jcSpaceBetween, jcSpaceAround, jcSpaceEvenly);
  TTopazUIAlign = (alAuto, alStart, alEnd, alCenter, alStretch);
  TTopazUIOverflow = (ovVisible, ovHidden, ovScroll);

  { TTopazUIElementStyle }

  TTopazUIElementStyle = packed record
  public
    Display: TTopazUIDisplay;
    Position: TTopazUIPositionMode;
    Width, Height, MinWidth, MinHeight, MaxWidth, MaxHeight: TTopazUILength;
    Left, Top, Right, Bottom: TTopazUILength;
    BorderBox: Boolean;
    FlexDirection: TTopazUIFlexDirection;
    FlexWrap: TTopazUIFlexWrap;
    JustifyContent: TTopazUIJustify;
    AlignItems: TTopazUIAlign;
    AlignSelf: TTopazUIAlign;
    FlexGrow, FlexShrink: Double;
    FlexBasis: TTopazUILength;
    ColumnGap, RowGap: Double;
    GridColumns, GridRows: TTopazUILengths;
    GridColumn, GridRow: Integer;
    GridColumnSpan, GridRowSpan: Integer;
    Overflow: TTopazUIOverflow;
    ZIndex: Integer;
    Opacity: Double;
    Shape: TTopazUIElementShape;
  public
    procedure Init;
  end;

  { TTopazUIElementProperties }

  TTopazUIElementProperties = packed record
  public
    Visible: Boolean;
    Enabled: Boolean;
    Focusable: Boolean;
    Hovered, Pressed, Focused: Boolean;
    CustomPaint: Boolean;
    Text: TTopazUIElementTextBlock;
    Container: Boolean;
    Control: TTopazUIControlKind;
    Kind: TTopazUIElementKind;
    Style: TTopazUIElementStyle;
    Checked: Boolean;
    Value, Min, Max: Double;
    Items: array of UnicodeString;
    SelectedIndex: Integer;
    Placeholder: UnicodeString;
    Multiline: Boolean;
    Password: Boolean;
    Group: UnicodeString;
    ScrollX, ScrollY: Double;
    ContentWidth, ContentHeight: Double;
    Image: Pointer;
    ContextMenu: Pointer;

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
    procedure Init(AControl: TTopazUIControlKind = ckContainer);
    procedure Done;

    procedure AddChild(AChild: PTopazUIElement);
    procedure RemoveChild(AChild: PTopazUIElement; AFree: Boolean = True);

    procedure SetText(const AText: UnicodeString);
    function GetText: UnicodeString;

    function Fire(const AName: UnicodeString; AEvent: PTopazUIEvent): Boolean;
    function Dispatch(AEvent: PTopazUIEvent): Boolean;

    procedure Layout;
    function AbsoluteOrigin: TPointF;
    function AbsoluteBounds: TTopazUIRect;
    function HitTest(AX, AY: Double): PTopazUIElement;

    procedure Attach(AWindow: PTopazUIWindow);
    procedure Detach;
    procedure UpdateNative;
    procedure Invalidate;
    procedure Focus;

    procedure Paint(var ACanvas: TTopazUIElementCanvas; const ADirty: TTopazUIRect);
  public
    Base: TTopazUIBase;
    Name: UnicodeString;
    Window: PTopazUIWindow;
    Canvas: TTopazUIElementCanvas;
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
    class function New(AControl: TTopazUIControlKind; const AText: UnicodeString = ''): PTopazUIElement; static;
    class function NewContainer: PTopazUIElement; static;
    class function NewLabel(const AText: UnicodeString): PTopazUIElement; static;
    class function NewButton(const AText: UnicodeString): PTopazUIElement; static;
    class function NewCheckbox(const AText: UnicodeString; AChecked: Boolean = False): PTopazUIElement; static;
    class function NewRadio(const AText, AGroup: UnicodeString): PTopazUIElement; static;
    class function NewTextbox(const AText: UnicodeString = ''): PTopazUIElement; static;
    class function NewCombobox(const AItems: array of UnicodeString): PTopazUIElement; static;
    class function NewListBox(const AItems: array of UnicodeString): PTopazUIElement; static;
    class function NewSlider(AMin, AMax, AValue: Double): PTopazUIElement; static;
    class function NewProgress(AMin, AMax, AValue: Double): PTopazUIElement; static;
    class function NewSwitch(AChecked: Boolean = False): PTopazUIElement; static;
    class function NewImage(AImage: Pointer): PTopazUIElement; static;
    class function NewScrollView: PTopazUIElement; static;
    class function NewTabView(const ATabs: array of UnicodeString): PTopazUIElement; static;
    class function NewSeparator: PTopazUIElement; static;
    class function NewGroupBox(const ATitle: UnicodeString): PTopazUIElement; static;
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
    Enabled: Boolean;
    Shortcut: UnicodeString;
    Tag: PtrInt;
    Values: array of UnicodeString;
    Elements: TTopazUIElements;
    Icon: Pointer;
    OnClick: TProcedure;
    Handlers: TTopazUIEventHandlers;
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
    constructor CreateElement(AName: UnicodeString; AElement: PTopazUIElement);

    procedure AddSubitem(AItem: TTopazUIContextMenuItem);
    procedure AddValue(AValue: UnicodeString);

    function Activate: Boolean;
  end;

  TTopazUIContextMenuItems = array of TTopazUIContextMenuItem;

  PTopazUIContextMenu = ^TTopazUIContextMenu;

  { TTopazUIContextMenu }

  TTopazUIContextMenu = packed record
  public
    Metadata: Pointer;
    ReferenceCount: SizeInt;
    NextItemTag: PtrInt;
    Items: TTopazUIContextMenuItems;
  public
    procedure Init;
    procedure Done;

    procedure AddReference;
    procedure ReleaseReference;

    procedure Rebuild;
    procedure Show(AHandle: TTopazUIHandle; X, Y: SizeInt);
  end;

  PTopazUIMainMenu = ^TTopazUIMainMenu;

  { TTopazUIMainMenu }

  TTopazUIMainMenu = packed record
  public
    Metadata: Pointer;
    Window: PTopazUIWindow;
    Items: TTopazUIContextMenuItems;
  public
    procedure Init(AWindow: PTopazUIWindow);
    procedure Done;

    procedure Rebuild;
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
    FocusedElement, HoverElement, PressedElement: PTopazUIElement;
    MainMenu: TTopazUIMainMenu;
    ContextMenu: PTopazUIContextMenu;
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

    procedure InitElements(ASelf: PTopazUIWindow);
    procedure DoneElements;
    procedure AddElement(AElement: PTopazUIElement);
    procedure RemoveElement(AElement: PTopazUIElement; AFree: Boolean = True);
    procedure LayoutElements;
    procedure InvalidateElements;
    function HitTestElements(AX, AY: Double): PTopazUIElement;
    function RouteEvent(AEvent: PTopazUIEvent): Boolean;
    procedure FocusElement(AElement: PTopazUIElement);
    procedure FocusNext(AReverse: Boolean = False);
    procedure SetContextMenu(AMenu: PTopazUIContextMenu);
  end;

  TTopazUIAnimationManager = class;

  { TTopazUIApplication }

  TTopazUIApplication = packed record
  private
    FName: UnicodeString;

    procedure SetName(const AValue: UnicodeString);
  public
    Handle: TTopazUIHandle;
    Running: Boolean;
    Terminated: Boolean;
    PPI: UInt16;
    VisibleWindows: Int64;
    Windows: array of PTopazUIWindow;
    Animations: TTopazUIAnimationManager;
    Handlers: TTopazUIEventHandlers;
    MainMenu: TTopazUIMainMenu;
  public
    property Name: UnicodeString read FName write SetName;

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
  function TopazUIMeasureText(constref ABlock: TTopazUIElementTextBlock;
    AMaxWidth: Double): TPointF;
  function TopazUILoadImage(const AFileName: UnicodeString): Pointer;
  procedure TopazUIFreeImage(AImage: Pointer);
  function TopazUIImageSize(AImage: Pointer): TPointF;
  function TopazUIEventName(AType: TTopazUIEventType): UnicodeString;
  function TopazUIEventTypeByName(const AName: UnicodeString; out AType: TTopazUIEventType): Boolean;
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

class function TTopazUIRect.Bounds(ALeft, ATop, AWidth, AHeight: Double): TTopazUIRect;
begin
  Result := TTopazUIRect.Create(ALeft, ATop, ALeft + AWidth, ATop + AHeight);
end;

function TTopazUIRect.Width: Double;
begin
  Result := Right - Left;
end;

function TTopazUIRect.Height: Double;
begin
  Result := Bottom - Top;
end;

function TTopazUIRect.Contains(AX, AY: Double): Boolean;
begin
  Result := (AX >= Left) and (AX < Right) and (AY >= Top) and (AY < Bottom);
end;

function TTopazUIRect.Intersects(const AOther: TTopazUIRect): Boolean;
begin
  Result := (Left < AOther.Right) and (Right > AOther.Left) and
    (Top < AOther.Bottom) and (Bottom > AOther.Top);
end;

function TTopazUIRect.Inflate(ADX, ADY: Double): TTopazUIRect;
begin
  Result := TTopazUIRect.Create(Left - ADX, Top - ADY, Right + ADX, Bottom + ADY);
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
  Text := '';
  DirtyRect := TTopazUIRect.Empty;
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
  Handlers.Clear;
end;

function TTopazUIBase.Initialized: Boolean;
begin
  Result := Handle <> 0;
end;

procedure TTopazUIBase.Redraw;
begin
  {$if defined(Windows)}
    InvalidateRect(Handle, nil, False);
  {$elseif defined(Darwin)}
    if Handle <> 0 then
      NSWindow(Handle).contentView.setNeedsDisplay(True);
  {$endif}
end;

function TTopazUIBase.SendEvent(AEvent: TTopazUIEvent): Boolean;
begin
  Result := Handlers.Fire(TopazUIEventName(AEvent.&Type), @AEvent);

  if not Result and Assigned(Events) then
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
  FillChar(Gradient, SizeOf(Gradient), 0);
  Kind := bkSolid;
  Color := TTopazUIColor.Black;
  Angle := 0;
  Radial := False;
  StopCount := 0;
end;

class operator TTopazUIElementShapeBrush.Initialize(
  var ABrush: TTopazUIElementShapeBrush);
begin
  ABrush.Init;
end;

procedure TTopazUIElementShapeBrush.SetSolid(AColor: TTopazUIColor);
begin
  Init;
  Color := AColor;
end;

procedure TTopazUIElementShapeBrush.SetLinear(AAngle: Single; AFrom,
  ATo: TTopazUIColor);
begin
  Init;
  Kind := bkGradient;
  Angle := AAngle;
  AddStop(0, AFrom);
  AddStop(1, ATo);
end;

procedure TTopazUIElementShapeBrush.SetRadial(AInner, AOuter: TTopazUIColor);
begin
  SetLinear(0, AInner, AOuter);
  Radial := True;
end;

procedure TTopazUIElementShapeBrush.AddStop(APosition: Single;
  AColor: TTopazUIColor);
begin
  if (Kind <> bkGradient) or (StopCount > High(Gradient)) then
    exit;

  Gradient[StopCount] := TTopazUIElementShapeBrushGradientStop.Create(APosition, AColor);
  Inc(StopCount);
end;

class function TTopazUIElementShapeBrush.Solid(AColor: TTopazUIColor
  ): TTopazUIElementShapeBrush;
begin
  Result.SetSolid(AColor);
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
  Enabled := True;
  Shortcut := '';
  Tag := 0;
  Values := nil;
  Elements := nil;
  Icon := nil;
  OnClick := nil;
  Handlers.Items := nil;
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

constructor TTopazUIContextMenuItem.CreateElement(AName: UnicodeString;
  AElement: PTopazUIElement);
begin
  Init(AName);
  Kind := mikElement;

  if Assigned(AElement) then begin
    AElement^.ParentType := eptMenuItem;
    AElement^.ParentMenuItem := nil;
    Insert(AElement, Elements, 0);
  end;
end;

function TTopazUIContextMenuItem.Activate: Boolean;
var
  Ev: TTopazUIEvent;
  EvName: UnicodeString = 'click';
begin
  if not Enabled then
    exit(False);

  if Kind in [mikCombobox, mikTextbox] then
    EvName := 'change';

  Ev := TTopazUIEvent.Create(uieClick, @Self);
  Result := Handlers.Fire(EvName, @Ev);

  if not Result and Assigned(OnClick) then begin
    OnClick();
    Result := True;
  end;
end;

procedure TTopazUIContextMenuItem.AddValue(AValue: UnicodeString);
begin
  Insert(AValue, Values, Length(Values));
end;

procedure TTopazUIContextMenu.AddReference;
begin
  Inc(ReferenceCount);
end;

procedure TTopazUIContextMenu.ReleaseReference;
var
  Menu: PTopazUIContextMenu;
begin
  Dec(ReferenceCount);
  if ReferenceCount = 0 then begin
    Menu := @Self;
    Menu^.Done;
    Dispose(Menu);
  end;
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

{$i inc/topaz.ui.elements.inc}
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
