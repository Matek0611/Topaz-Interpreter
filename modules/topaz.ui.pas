{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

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
  Windows, ComObj, DwmApi, UxTheme, CommCtrl, ActiveX, ShlObj,
  {$endif}
  Classes, SysUtils, Math, Variants, base64, DOM, XMLRead, Topaz.ErrorMessages, Topaz.Translations,
  Topaz.Media;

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
    uieContextMenu, uieShow, uieHide, uieBeforePaint, uieAfterPaint,
    uieNativeMessage, uieDrawItem, uieError, uieAnimationFrame,
    uieAnimationEnd,
    uieDragStart, uieDragEnter, uieDragOver, uieDragLeave, uieDrop, uieDragEnd,
    uieLoaded, uiePlay, uiePause, uieTimeUpdate, uieEnded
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

  { TTopazUIEventNative }

  TTopazUIEventNative = packed record
  public
    Message: UInt64;
    Param1: Int64;
    Param2: Int64;
    Param3: Int64;
    ReturnValue: Int64;
  end;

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
    Native: TTopazUIEventNative;
    DrawCanvas: Pointer;
    ItemIndex: SizeInt;
    ItemSelected: Boolean;
    ErrorSource, ErrorClass: UnicodeString;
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
    fvDiscretionaryLigatures, fvNoLigatures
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
    ForegroundColor, BackgroundColor, BorderColor: TTopazUIColor;
    Rounding, Inset: Single;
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
    HasDirtyRect: Boolean;
    DirtyRect: TTopazUIRect;
    SurfaceGiven, FrameGiven, RadiusGiven: Boolean;
    GivenRadius: Double;
    OwnFontName: UnicodeString;
    OwnFontSize: Double;
    OwnFontWeight: Word;
    OwnFontItalic: Boolean;
    Path: array of TTopazUICanvasPathCommand;
    PathX, PathY: Double;
  public
    procedure Save;
    procedure Restore;
    procedure Translate(AX, AY: Double);
    procedure ScaleBy(ASX, ASY: Double);
    function PixelRatio: Double;
    procedure Rotate(ARadians: Double);
    procedure Transform(AA, AB, AC, AD, AE, AF: Double);
    procedure SetStrokeStyle(ALineCap, ALineJoin: Byte;
      const ADashes: array of Single);
    procedure SetOpacity(AOpacity: Double);
    procedure SetShadow(AColor: TTopazUIColor; ABlur, AOffsetX, AOffsetY: Double);
    procedure ClearShadow;

    procedure ClipRect(const ARect: TTopazUIRect);
    procedure ClipRoundRect(const ARect: TTopazUIRect; ARadius: Double);
    procedure ClipPath;
    procedure ClipMask(AImage: Pointer; const ARect: TTopazUIRect);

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

  PTopazUIElementCanvas = ^TTopazUIElementCanvas;

  { TTopazUIGraphic }

  TTopazUIGraphic = class
  private
    FReferences: LongInt;
    FHandle: Pointer;
    FFileName: UnicodeString;
    FVector: TObject;
    FRasters: array of record
      Handle: Pointer;
      Width, Height: Integer;
      Gray: Boolean;
    end;
    FRasterNext: Integer;
    procedure ReplaceHandle(AHandle: Pointer);
    procedure ClearRasters;
    function Raster(AWidth, AHeight, APen: Integer; AGray: Boolean): Pointer;
  public
    constructor Create; overload;
    constructor Create(const AFileName: UnicodeString); overload;
    constructor Create(AWidth, AHeight: Integer); overload;
    destructor Destroy; override;

    procedure LoadFromFile(const AFileName: UnicodeString);
    procedure LoadFromText(const AText: UnicodeString);
    procedure LoadFromBase64(const AText: UnicodeString);
    procedure LoadFromBytes(const ABytes: TBytes);
    procedure SaveToFile(const AFileName: UnicodeString);
    function SaveToBytes(const AExtension: UnicodeString = 'png'): TBytes;
    procedure AddReference;
    procedure ReleaseReference;
    function GetCanvas: PTopazUIElementCanvas;
    procedure DrawOn(ACanvas: PTopazUIElementCanvas; const ARect: TTopazUIRect; AOpacity: Double;
      AGray: Boolean = False);
    property Handle: Pointer read FHandle;
    property FileName: UnicodeString read FFileName;
  end;

  PTopazUIElement = ^TTopazUIElement;
  TTopazUIElements = array of PTopazUIElement;
  PTopazUIElements = ^TTopazUIElements;

  PTopazUIElementProperties = ^TTopazUIElementProperties;

  TTopazUIElementKind = (ekContainer, ekDrawn, ekNative);

  TTopazUIControlKind = (
    ckContainer, ckLabel, ckButton, ckCheckbox, ckRadio, ckTextbox, ckCombobox,
    ckListBox, ckSlider, ckProgress, ckSwitch, ckImage, ckScrollView, ckTabView,
    ckSeparator, ckGroupBox, ckListView, ckTreeView, ckToolbar, ckSpinEdit, ckStatusBar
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

  TTopazUIScrollbarWidth = (swAuto, swThin, swNone, swPixels);

  { TTopazUIScrollbarStyle }

  TTopazUIScrollbarStyle = record
  public
    Width: TTopazUIScrollbarWidth;
    Pixels: Double;
    AutoColor: Boolean;
    ThumbColor, TrackColor: TTopazUIColor;
  public
    procedure Init;
    function Thickness: Double;
  end;

  { TTopazUIScrollbarAnimation }

  TTopazUIScrollbarAnimation = record
  public
    Opacity, Expansion: Double;
    LastTick, VisibleUntil: QWord;
  public
    procedure Reveal;
    function Advance(AHovered, APressed, ANoAnimations: Boolean): Boolean;
  end;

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
    Scrollbar: TTopazUIScrollbarStyle;
    ZIndex: Integer;
    Opacity: Double;
    Shape: TTopazUIElementShape;
    ShadowColor: TTopazUIColor;
    ShadowBlur, ShadowX, ShadowY: Single;
  public
    procedure Init;
  end;

  TTopazUIActionProc = function(AElement: PTopazUIElement; AEvent: PTopazUIEvent;
    AUserData: Pointer): Boolean;

  { TTopazUIColumn }

  TTopazUIColumn = record
    ID: Int64;
    Text: UnicodeString;
    Width: Integer;
  end;

  { TTopazUIGroup }

  TTopazUIGroup = record
    ID: Int64;
    Text: UnicodeString;
  end;

  { TTopazUIRow }

  TTopazUIRow = record
    ID, GroupID: Int64;
    Cells: array of UnicodeString;
    Image: TTopazUIGraphic;
  end;

  { TTopazUINode }

  TTopazUINode = record
    ID, ParentID: Int64;
    Text: UnicodeString;
    Expanded: Boolean;
    Image: TTopazUIGraphic;
  end;

  { TTopazUIControlModel }

  TTopazUIControlModel = class
  public
    Columns: array of TTopazUIColumn;
    Groups: array of TTopazUIGroup;
    Rows: array of TTopazUIRow;
    Nodes: array of TTopazUINode;
    Revision: UInt64;
    NextID: Int64;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;

    function AllocateID: Int64;
    procedure Changed;
  end;

  TTopazUINativeOptions = packed record
    Active: Boolean;
    Hint, TextAlign, CharCase, ImagePosition: UnicodeString;
    ReadOnly, DigitsOnly, IconOnly, Indeterminate, Vertical, Inverted, SnapToTicks,
    TextOnLeft, ShowGrid, HideHeader, WrapValue: Boolean;
    MaxLength, TickCount, RowHeight, Decimals: Integer;
    LineStyle, ImageFit, OnText, OffText, VerticalAlign: UnicodeString;
    RoundedEnds, SquareShape, Underline, Strikethrough: Boolean;
    EdgeTop, EdgeRight, EdgeBottom, EdgeLeft, InnerFrameWidth, InnerFrameInset,
    DashLength, GapLength, InsetStart, InsetEnd, TrackWidth, TrackHeight: Double;
    EdgeColor, InnerFrameColor, OnColor, OffColor, ThumbColor, OffThumbColor,
    TrackFrameColor: TTopazUIColor;
  end;

  { TTopazUIElementProperties }

  TTopazUIElementProperties = packed record
  public
    Visible: Boolean;
    Enabled: Boolean;
    Focusable: Boolean;
    HitTransparent: Boolean;
    ColorScheme: ShortInt;
    Hovered, Pressed, Focused: Boolean;
    CustomPaint: Boolean;
    OpaqueInsets: TTopazUIRect;
    NativeHidden: Boolean;
    ReplayOnResize: Boolean;
    OwnSurface, OwnFrame, OwnRadius: Boolean;
    OwnFontName: UnicodeString;
    OwnFontSize: Double;
    OwnFontWeight: Word;
    OwnFontItalic: Boolean;
    NativeBorder: Boolean;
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
    ScrollStartX, ScrollStartY, ScrollTargetX, ScrollTargetY: Double;
    ScrollStarted: QWord;
    ScrollAnimating: Boolean;
    ScrollBars: Boolean;
    ScrollHoverAxis: Integer;
    ScrollDragAxis: Integer;
    ScrollDragOffset: Double;
    ScrollAnimation: TTopazUIScrollbarAnimation;
    {$ifdef windows}
    ScrollbarOverlay: Pointer;
    {$endif}
    FrameRequested: Boolean;
    ContentWidth, ContentHeight: Double;
    Image: Pointer;
    OwnsImage: Boolean;
    Graphic: TTopazUIGraphic;
    Model: TTopazUIControlModel;
    Step: Double;
    OwnerDraw: Boolean;
    Options: TTopazUINativeOptions;
    ContextMenu: Pointer;
    Draggable: Boolean;
    DragData: UnicodeString;
    Cursor: UnicodeString;
    CursorImage: TTopazUIGraphic;
    CursorHandle: PtrUInt;
    CursorHotX, CursorHotY: Integer;
    ActionProc: TTopazUIActionProc;
    ActionData: Pointer;
    ActionRelease: TTopazUIHandlerReleaseProc;

    Other: array of Variant;
  public
    procedure Init;
    procedure Done;
  end;

  TTopazUIElementParentType = (
    eptNone, eptWindow, eptElement, eptMenuItem
  );

  TTopazUIOwnerGone = procedure(AOwner: Pointer);

  { TTopazUIElement }

  TTopazUIElement = packed record
  private
    FAbandoned: Boolean;
    FMaxContentWidthValid: Boolean;
    FMaxContentWidth: Double;
    FLayoutValid, FLayoutAutoHeight: Boolean;
    FLayoutWidth, FLayoutHeight: Double;
    FSizedWidth, FSizedHeight: Integer;
    FSizingInPaint: Boolean;
    FShot: TTopazUIRect;
    FResizedAt: QWord;
    FFactoryOwned: Boolean;
    FFactoryPrevious, FFactoryNext: PTopazUIElement;
  public
    Owner: Pointer;
    OwnerGone: TTopazUIOwnerGone;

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
    procedure InvalidatePaint;
    procedure InvalidateArea(AX, AY, AWidth, AHeight: Double);
    function ApplyScroll: Boolean;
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
    class procedure FreeDetached; static;
    class procedure Abandon(AElement: PTopazUIElement); static;
    class procedure Collect; static;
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
    IconImage: TTopazUIGraphic;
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
    procedure SetIconImage(AImage: TTopazUIGraphic);
    procedure Done;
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
    weNoAnimations, weNoIcon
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
    TitlebarSpan: Integer;
    CaptionAreas: array of Integer;
    ZoomInset: Integer;
    OwnCaptionButtons: Boolean;
    MaxButtonLeft, MaxButtonRight: Integer;
    TitlebarRight: Integer;
    TitlebarCaption: Boolean;
    Resizeable: Boolean;
    MinWidth, MinHeight: Integer;
    Focusable: Boolean;
    PassivePopup: Boolean;
    Modal: Boolean;
    ModalStamp: QWord;
    ModalHeld: Boolean;
    PassiveClickable: Boolean;
    Topmost: Boolean;
    FullScreen: Boolean;
    Border: TTopazUIWindowBorder;
    Color: TTopazUIColor;
    Effects: TTopazUIWindowEffects;
    MousePosition: TPoint;
    Opacity: Byte;
    FocusedElement, HoverElement, PressedElement: PTopazUIElement;
    DragSource, DragTarget: PTopazUIElement;
    DragActive, DragAccepted: Boolean;
    DragOriginX, DragOriginY: LongInt;
    MainMenu: TTopazUIMainMenu;
    ContextMenu: PTopazUIContextMenu;
    IconImage: TTopazUIGraphic;
    IconHandle: Pointer;
    ElementUpdateDepth: SizeInt;
    LayoutRequested: Boolean;
  public
    procedure Init(ASelf: PTopazUIWindow; AApplication: PTopazUIApplication;
      AParent: PTopazUIWindow);
    procedure Done;

    procedure Update(AParts: TTopazUIWindowUpdateParts);
    procedure UpdateAll;
    procedure UpdateBounds;

    procedure Center(ARelativeToParent: Boolean = False);
    { AMode: 0 = main (primary) monitor, 1 = monitor of the active window,
      2 = monitor under the mouse pointer. }
    procedure CenterOnMonitor(AMode: Integer);
    procedure Show;
    procedure ShowRelative(AAnchor: PTopazUIElement; X, Y, AlternateX, AlternateY: Double);
    procedure ShowAtScreen(X, Y: Integer; AAtPointer: Boolean = False);
    procedure FadeIn(ADuration: Integer);
    procedure SetAnimationOpacity(AOpacity: Byte);
    procedure Hide;
    procedure BeginMove;
    procedure Close;
    procedure Minimize;
    procedure ToggleZoom;
    procedure SetTitlebarHeight(AHeight: Integer);
    procedure SetCaptionAreas(const AAreas: UnicodeString);
    function TitlebarMetrics(ACompact: Boolean): UnicodeString;
    procedure SetTitlebarCaption(AShow: Boolean; ARight: Integer);
    function IsZoomed: Boolean;
    procedure SetFullScreen(AValue: Boolean);
    function IsFullScreen: Boolean;
    function IsActive: Boolean;
    procedure RequestAnimationFrame;
    procedure RequestDelayedFrame(ADelay: Integer);
    procedure DispatchAnimationFrame;

    function SendNativeMessage(AMessage: UInt64; AParam1: Int64 = 0;
      AParam2: Int64 = 0; AParam3: Int64 = 0): Int64;

    function ScaleValue(AValue: Int64): Int64; overload;
    function ScaleValue(AValue: Double): Double; overload;

    procedure InitElements(ASelf: PTopazUIWindow);
    procedure DoneElements;
    procedure AddElement(AElement: PTopazUIElement);
    procedure RemoveElement(AElement: PTopazUIElement; AFree: Boolean = True);
    procedure LayoutElements(AGeometryOnly: Boolean = False);
    procedure RequestLayout(AElement: PTopazUIElement);
    procedure FlushLayout;
    procedure BeginUpdate;
    procedure EndUpdate;
    procedure InvalidateElements;
    function HitTestElements(AX, AY: Double): PTopazUIElement;
    function RouteEvent(AEvent: PTopazUIEvent): Boolean;
    procedure FocusElement(AElement: PTopazUIElement);
    procedure FocusNext(AReverse: Boolean = False);
    procedure SetContextMenu(AMenu: PTopazUIContextMenu);
    procedure SetIconImage(AImage: TTopazUIGraphic);
    procedure SetIcon(const APath: UnicodeString);
  end;

  PTopazUITray = ^TTopazUITray;

  { TTopazUITray }

  TTopazUITray = packed record
  public
    Metadata: Pointer;
    Tooltip: UnicodeString;
    Icon: TTopazUIGraphic;
    Menu: PTopazUIContextMenu;
    Visible: Boolean;
    Handlers: TTopazUIEventHandlers;
  public
    procedure Init;
    procedure Done;

    procedure Update;
    procedure SetIcon(AImage: TTopazUIGraphic);
    procedure SetMenu(AMenu: PTopazUIContextMenu);
    function Notify(const ATitle, AText: UnicodeString; AKind, ATimeout: Integer;
      AImage: TTopazUIGraphic): Boolean;
  end;

  PTopazUIToast = ^TTopazUIToast;

  { TTopazUIToast }

  TTopazUIToast = packed record
  public
    Metadata: Pointer;
    Handlers: TTopazUIEventHandlers;
  public
    procedure Init;
    procedure Done;

    function Show(const AXml, ATag, AGroup, AData, AInputs: UnicodeString): Boolean;
    function Update(const AData, ATag, AGroup: UnicodeString): Boolean;
    procedure Hide;
  end;

  TTopazUIAnimationManager = class;

  TTopazUIText = (
    uitWindow, uitAbout, uitHide, uitHideOthers, uitShowAll, uitQuit,
    uitRestore, uitMove, uitSize, uitMinimize, uitMaximize, uitClose,
    uitUndo, uitRedo, uitCut, uitCopy, uitPaste, uitPasteMatchStyle,
    uitDelete, uitSelectAll
  );

  TTopazUIAppTask = record
    ID: PtrUInt;
    Text: UnicodeString;
    Proc: TTopazUIHandlerProc;
    UserData: Pointer;
    Release: TTopazUIHandlerReleaseProc;
  end;
  TTopazUIAppTasks = array of TTopazUIAppTask;

  TTopazUITranslation = record
    Language, Key, Text: UnicodeString;
  end;
  TTopazUITranslations = array of TTopazUITranslation;

  { TTopazUIApplication }

  TTopazUIApplication = packed record
  private
    FName: UnicodeString;
    FLanguage, FIcon: UnicodeString;
    FIconHandle: Pointer;
    FIconImage: TTopazUIGraphic;
    FDefaultIconHandle: Pointer;
    FTasks: TTopazUIAppTasks;
    FNextTaskID: PtrUInt;
    FTaskSession: UnicodeString;
    FTranslations: array of TTopazUITranslation;
    FLanguageWarning, FProcessLanguage, FOriginalLocale: UnicodeString;
    FOriginalLanguageDefaults: Pointer;
    FReportingError: Boolean;

    procedure SetName(const AValue: UnicodeString);
    procedure SetLanguage(const AValue: UnicodeString);
    procedure ApplyLanguage;
    procedure UpdateLanguage(const AOldTitle: UnicodeString);
    function FindTranslation(const ALanguage, AKey: UnicodeString;
      out AText: UnicodeString): Boolean;
    procedure SetIcon(const AValue: UnicodeString);
    procedure PublishTasks;
    procedure ReleaseTasks;
  public
    Handle: TTopazUIHandle;
    Running: Boolean;
    Terminated: Boolean;
    PPI: UInt16;
    VisibleWindows: LongInt;
    Windows: array of PTopazUIWindow;
    Animations: TTopazUIAnimationManager;
    Handlers: TTopazUIEventHandlers;
    MainMenu: TTopazUIMainMenu;
  public
    property Name: UnicodeString read FName write SetName;
    property Language: UnicodeString read FLanguage write SetLanguage;
    property LanguageWarning: UnicodeString read FLanguageWarning;
    property Icon: UnicodeString read FIcon write SetIcon;
    property IconImage: TTopazUIGraphic read FIconImage;
    procedure SetIconImage(AImage: TTopazUIGraphic);

    procedure Init;
    procedure Done;

    procedure Run;
    procedure UpdateEvents;
    procedure Terminate;
    function ReportError(const AMessage, ASource, AClass: UnicodeString): Boolean;
    procedure SetTranslation(const ALanguage, AKey, AText: UnicodeString);
    procedure SetTranslations(const ALanguage: UnicodeString;
      const ATranslations: TTopazUITranslations);
    function Translate(const AKey: UnicodeString;
      const ADefault: UnicodeString = ''): UnicodeString;
    procedure AddTask(const AText: UnicodeString; AProc: TTopazUIHandlerProc;
      AUserData: Pointer; ARelease: TTopazUIHandlerReleaseProc);
    procedure ClearTasks;
    procedure ExecuteTask(AID: PtrUInt);
    function TaskCount: SizeInt;
    function Task(AIndex: SizeInt): TTopazUIAppTask;

    function ScaleValue(AValue: Int64): Int64; overload;
    function ScaleValue(AValue: Double): Double; overload;

    function CreateWindow(AParent: PTopazUIWindow = nil): PTopazUIWindow;
    function RemoveWindow(AWindow: PTopazUIWindow): Boolean;
    function FindWindow(AHandle: TTopazUIHandle): PTopazUIWindow;
    procedure ClearWindows;
    function LastWindow: PTopazUIWindow; inline;
    function OwnerWindow: PTopazUIWindow;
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

  TTopazUIAnimationEasingKind = (aekBezier, aekSteps, aekPoints, aekCallback);

  TTopazUIAnimationEasingFunc = function(ATime: Double): Double of object;

  TTopazUIAnimationStepJump = (asjStart, asjEnd, asjNone, asjBoth);

  TTopazUIAnimationEasingPoint = record
    X, Y: Double;
  end;

  TTopazUIAnimationCubicBezier = record
  private
    LUT: array[0..ANIM_BEZIER_LUT_SIZE] of Double;
    Initialized: Boolean;

    procedure Precompute;
    function SolveSteps(t: Double): Double;
    function SolvePoints(t: Double): Double;
  public
    X1, Y1, X2, Y2: Double;
    Kind: TTopazUIAnimationEasingKind;
    StepCount: Integer;
    StepJump: TTopazUIAnimationStepJump;
    Points: array of TTopazUIAnimationEasingPoint;
    Func: TTopazUIAnimationEasingFunc;
  public
    constructor Create(AX1, AY1, AX2, AY2: Double);

    function Solve(t: Double): Double;

    class function Linear: TTopazUIAnimationCubicBezier; static;
    class function Ease: TTopazUIAnimationCubicBezier; static;
    class function EaseIn: TTopazUIAnimationCubicBezier; static;
    class function EaseOut: TTopazUIAnimationCubicBezier; static;
    class function EaseInOut: TTopazUIAnimationCubicBezier; static;
    class function Steps(ACount: Integer;
      AJump: TTopazUIAnimationStepJump): TTopazUIAnimationCubicBezier; static;
    class function FromFunction(
      AFunc: TTopazUIAnimationEasingFunc): TTopazUIAnimationCubicBezier; static;
    class function FromPoints(
      const APoints: array of TTopazUIAnimationEasingPoint): TTopazUIAnimationCubicBezier; static;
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
    FFinishedProc: TTopazUIAnimationRedrawProc;
    FProgress: Double;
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
    function SetFinishedProc(AHandler: TTopazUIAnimationRedrawProc): TTopazUIAnimation;

    procedure Update(ADeltaTime: Double);
    procedure NotifyFinished;
    procedure Cancel;

    property Target: Pointer read FTarget;
    property CurrentValue: Double read FCurrentValue;
    property State: TTopazUIAnimationState read FState;
    property Progress: Double read FProgress;
  end;

  { TTopazUIElementAnimation }

  TTopazUIElementAnimation = class
  private
    FEasingOwner: TObject;
    FManager: TTopazUIAnimationManager;
    FElement: PTopazUIElement;
    FKey: UnicodeString;
    FFrom, FTo, FValue: Double;
    FIsColor: Boolean;
    FAnimation: TTopazUIAnimation;

    procedure Apply;
    procedure Tick;
    procedure Finished;
  public
    destructor Destroy; override;

    property Element: PTopazUIElement read FElement;
    property Key: UnicodeString read FKey;
  end;

  { TTopazUIAnimationManager }

  TTopazUIAnimationManager = class(TInterfacedObject)
  private
    FAnimations: TList;
    FElementAnimations, FFinishing, FGraveyard: TList;
    FUpdating: Boolean;
    FLastTime, FCurrentTime, FDeltaTime: Double;
  public
    constructor Create;
    destructor Destroy; override;

    function AnimateElement(AElement: PTopazUIElement; const AKey: UnicodeString;
      AHasFrom: Boolean; AFromVal, AToVal, ADurationSec, ADelaySec: Double;
      AEasing: TTopazUIAnimationCubicBezier; ALoops: Integer;
      ADirection: TTopazUIAnimationDirection; AEasingOwner: TObject = nil): Boolean;
    procedure StopElement(AElement: PTopazUIElement; const AKey: UnicodeString = '');
    function IsElementAnimating(AElement: PTopazUIElement;
      const AKey: UnicodeString = ''): Boolean;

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
  {$ifdef Windows}
  function TopazUIHandleTaskCommandLine: Boolean;
  {$endif}
  function TopazUIText(AText: TTopazUIText; const ALanguage: UnicodeString): UnicodeString;
  function TopazEditorText(const AKey, ALanguage: UnicodeString; out AText: UnicodeString): Boolean;
  function TopazUITranslationEntries(const ALanguage: UnicodeString): UnicodeString;
  function TopazUIMeasureText(constref ABlock: TTopazUIElementTextBlock;
    AMaxWidth: Double): TPointF;
  function TopazUILoadImage(const AFileName: UnicodeString): Pointer;
  function TopazUICreateImage(AWidth, AHeight: Integer): Pointer;
  function TopazUILoadImageBytes(const ABytes: TBytes): Pointer;
  function TopazUIImageCanvas(AImage: Pointer): PTopazUIElementCanvas;
  procedure TopazUIImageFlush(AImage: Pointer);
  procedure TopazUISaveImage(AImage: Pointer; const AFileName: UnicodeString);
  {$ifdef WINDOWS}
  procedure TopazUIImageSeal(AImage: Pointer);
  {$endif}
  procedure TopazUIFreeImage(AImage: Pointer);
  function TopazUIImageSize(AImage: Pointer): TPointF;
  function TopazUIVideoFrame(AGraphic: TTopazUIGraphic; APlayer: TTopazMediaPlayer): Boolean;
  procedure TopazUIApplyDecorations(AElement: PTopazUIElement);
  procedure TopazUIForceDrawn(AElement: PTopazUIElement);
  {$ifdef Unix}
  function TopazUIKeyDown(AVirtualKey: Integer): Boolean;
  function TopazUIGetClipboard: UnicodeString;
  procedure TopazUISetClipboard(const AText: UnicodeString);
  procedure TopazUIOpenUrl(const AUrl: UnicodeString);
  {$endif}
  function TopazUIWorkArea: TRect;
  function TopazUIToastSupported: Boolean;
  function TopazUIParseEasing(const AText: UnicodeString;
    out AEasing: TTopazUIAnimationCubicBezier): Boolean;
  function TopazUIAnimatableGet(AElement: PTopazUIElement; const AKey: UnicodeString;
    out AValue: Double): Boolean;
  procedure TopazUIStopElementAnimations(AElement: PTopazUIElement);
  procedure TopazUIRequestAnimationFrames;
  function TopazUIEventName(AType: TTopazUIEventType): UnicodeString;
  function TopazUIEventTypeByName(const AName: UnicodeString; out AType: TTopazUIEventType): Boolean;
  function TopazApplication: PTopazUIApplication;
  procedure TopazUIFontFamilies(ANames: TStrings);
  procedure TopazStampModal(AWindow: PTopazUIWindow);
  function TopazModalBlocks(ATop, AWindow: PTopazUIWindow; AFloating: Boolean): Boolean;

var
  TopazDefaultApplicationName: UnicodeString = '';
  TopazUIIdle: procedure = nil;
  procedure ResetTopazApplication;

const
  TOPAZ_WINDOW_WIDTH_DEF = 350;
  TOPAZ_WINDOW_HEIGHT_DEF = 200;
  TOPAZ_WINDOW_COLOR = $F7F8FAFF;
  TOPAZ_WINDOW_TITLEBAR_COLOR = $00000000;
  TOPAZ_WINDOW_TITLE = 'Window';

  wupAll = [Low(TTopazUIWindowUpdatePart)..High(TTopazUIWindowUpdatePart)];
  wupTitlebar = [wupTitlebarButtons, wupTitlebarColor, wupTitlebarVisibility];
  wupBorder = [wupBorderStyle, wupBorderColor, wupBorderVisibility];

implementation

{$define IMPLEMENTATION_SECTION}

uses Topaz.NativesAPI, fgl, Topaz.SystemLog, Topaz.SourceUtils, Topaz.ErrorCodes{$if defined(Unix) and not defined(Darwin)}, Topaz.Gtk, CTypes, Process{$endif};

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
  Native := Default(TTopazUIEventNative);
  DrawCanvas := nil;
  ItemIndex := -1;
  ItemSelected := False;
  ErrorSource := '';
  ErrorClass := '';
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
  {$ifdef Windows}
  // Resolve the system UI size at measurement/draw time; positive sizes override it.
  Size := 0;
  {$else}
  Size := 12;
  {$endif}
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
  Overflow := #$2026;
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
  BorderColor := 0;
  Inset := 0;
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
  IconImage := nil;
  OnClick := nil;
  Handlers.Items := nil;
end;

procedure TTopazUIContextMenuItem.SetIconImage(AImage: TTopazUIGraphic);
begin
  if AImage <> nil then
    AImage.AddReference;
  if IconImage <> nil then
    IconImage.ReleaseReference;

  IconImage := AImage;
  Icon := nil;

  if AImage <> nil then
    Icon := AImage.Handle;
end;

procedure TTopazUIContextMenuItem.Done;
var
  I: SizeInt;
begin
  for I := 0 to High(Subitems) do
    Subitems[I].Done;

  Subitems := nil;
  Handlers.Clear;
  SetIconImage(nil);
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

function NormalizeGUILanguage(const AValue: UnicodeString): UnicodeString;
var
  I: SizeInt;
begin
  Result := LowerCase(Trim(AValue));

  for I := 1 to Length(Result) do begin
    if Result[I] = '_' then
      Result[I] := '-';
    if not (Result[I] in ['a'..'z', '0'..'9', '-']) then
      raise EArgumentException.Create('Invalid GUI language code: ' + UTF8Encode(AValue));
  end;

  if (Result = '') or (Result[1] = '-') or
    (Result[Length(Result)] = '-') or (Pos('--', Result) > 0) then
      raise EArgumentException.Create('GUI language code cannot be empty or contain empty subtags.');
end;

const
  TopazUITextKeys: array[TTopazUIText] of UnicodeString = (
    'gui.window', 'gui.about', 'gui.hide', 'gui.hideOthers', 'gui.showAll',
    'gui.quit', 'gui.restore', 'gui.move', 'gui.size', 'gui.minimize',
    'gui.maximize', 'gui.close',
    'gui.undo', 'gui.redo', 'gui.cut', 'gui.copy', 'gui.paste',
    'gui.pasteMatchStyle', 'gui.delete', 'gui.selectAll'
  );

function TopazUIText(AText: TTopazUIText; const ALanguage: UnicodeString): UnicodeString;
const
  English: array[TTopazUIText] of UnicodeString = (
    'Window', 'About ', 'Hide ', 'Hide Others', 'Show All', 'Quit ',
    'Restore', 'Move', 'Size', 'Minimize', 'Maximize', 'Close',
    'Undo', 'Redo', 'Cut', 'Copy', 'Paste', 'Paste and Match Style',
    'Delete', 'Select All'
  );
  Polish: array[TTopazUIText] of UnicodeString = (
    'Okno', 'O programie ', 'Ukryj ', 'Ukryj pozostałe', 'Pokaż wszystkie', 'Zakończ ',
    'Przywróć', 'Przenieś', 'Rozmiar', 'Minimalizuj', 'Maksymalizuj', 'Zamknij',
    'Cofnij', 'Ponów', 'Wytnij', 'Kopiuj', 'Wklej', 'Wklej i dostosuj styl',
    'Usuń', 'Zaznacz wszystko'
  );
begin
  if IsTopazApplicationInitialized and
    TopazApplication^.FindTranslation(ALanguage, TopazUITextKeys[AText], Result) then
      exit;

  if (ALanguage = 'pl') or (Copy(ALanguage, 1, 3) = 'pl-') then
    Result := Polish[AText]
  else
    Result := English[AText];
  if TopazTranslationLoaded and (ALanguage = TopazTranslationLanguage) then
    Result := TopazTranslated(TopazUITextKeys[AText], Result);
end;

const
  TopazEditorTexts: array[0..296, 0..2] of UnicodeString = (
    ('editor.diag.unknown', 'Unknown identifier "{0}"', 'Nieznany identyfikator „{0}”'),
    ('editor.diag.unknownMember', 'Unknown identifier "{0}" (did you mean "Self.{0}"?)', 'Nieznany identyfikator „{0}” (czy chodziło o „Self.{0}”?)'),
    ('editor.diag.argType', 'Type mismatch: parameter "{0}" expects "{1}", got "{2}"', 'Niezgodność typów: parametr „{0}” wymaga „{1}”, a otrzymuje „{2}”'),
    ('editor.diag.assignType', 'Type mismatch: "{0}" is "{1}", but the value is "{2}"', 'Niezgodność typów: „{0}” to „{1}”, a wartość to „{2}”'),
    ('editor.diag.unusedParam', 'Parameter "{0}" is never used', 'Parametr „{0}” nie jest używany'),
    ('editor.diag.unusedVar', 'Variable "{0}" is never used', 'Zmienna „{0}” nie jest używana'),
    ('editor.diag.neverRead', 'Value assigned to "{0}" is never read', 'Wartość przypisana do „{0}” nie jest odczytywana'),
    ('editor.diag.unusedField', 'Private field "{0}" is never used', 'Prywatne pole „{0}” nie jest używane'),
    ('editor.diag.unusedMethod', 'Private method "{0}" is never used', 'Prywatna metoda „{0}” nie jest używana'),
    ('editor.diag.unusedImport', 'Unused import "{0}"', 'Nieużywany import „{0}”'),
    ('editor.diag.unreachable', 'Unreachable code after "{0}"', 'Nieosiągalny kod po „{0}”'),
    ('editor.diag.selfAssign', '"{0}" is assigned to itself', '„{0}” jest przypisywane do samego siebie'),
    ('editor.diag.boolCompare', 'Comparison with a boolean constant can be simplified', 'Porównanie ze stałą logiczną można uprościć'),
    ('editor.action.more', 'More actions...', 'Więcej akcji...'),
    ('editor.action.commentLine', 'Comment out this line', 'Zakomentuj tę linię'),
    ('editor.action.goToDeclaration', 'Go to declaration', 'Przejdź do deklaracji'),
    ('editor.action.findUsages', 'Find usages', 'Znajdź użycia'),
    ('editor.action.rename', 'Rename...', 'Zmień nazwę...'),
    ('editor.action.reformat', 'Reformat document', 'Sformatuj dokument'),
    ('editor.action.toggleComment', 'Toggle line comment', 'Przełącz komentarz linii'),
    ('editor.action.removeBreakpoint', 'Remove breakpoint', 'Usuń pułapkę'),
    ('editor.action.addBreakpoint', 'Add breakpoint', 'Dodaj pułapkę'),
    ('editor.hint.insert', 'Press Enter or Tab to insert', 'Enter lub Tab wstawia'),
    ('editor.hint.usage', 'Press Enter to go to the usage', 'Enter przechodzi do użycia'),
    ('editor.hint.apply', 'Press Enter to apply', 'Enter zatwierdza'),
    ('editor.hint.rename', 'Enter to rename, Esc to cancel', 'Enter zmienia nazwę, Esc anuluje'),
    ('editor.doc.params', 'Params:', 'Parametry:'),
    ('editor.doc.returns', 'Returns:', 'Zwraca:'),
    ('editor.link.usages', 'Usages', 'Użycia'),
    ('editor.link.rename', 'Rename', 'Zmień nazwę'),
    ('editor.usages.none', 'no usages', 'brak użyć'),
    ('editor.usages.one', '1 usage', '1 użycie'),
    ('editor.usages.few', '{0} usages', '{0} użycia'),
    ('editor.usages.many', '{0} usages', '{0} użyć'),
    ('editor.footer.line', 'line', 'linia'),
    ('editor.doc.parameters', 'Parameters', 'Parametry'),
    ('editor.link.declaration', 'Declaration', 'Deklaracja'),
    ('editor.doc.throws', 'Throws', 'Zgłasza'),
    ('editor.doc.see', 'See', 'Zobacz'),
    ('editor.doc.note', 'Note', 'Uwaga'),
    ('editor.doc.example', 'Example', 'Przykład'),
    ('editor.detail.keyword', 'keyword', 'słowo kluczowe'),
    ('editor.detail.namespace', 'standard library namespace', 'przestrzeń nazw biblioteki standardowej'),
    ('editor.doc.builtinModule', 'Built-in module **{0}**.', 'Wbudowany moduł **{0}**.'),
    ('editor.doc.functionCount', '- {0} functions', '- Funkcje: {0}'),
    ('editor.doc.componentType', 'Built-in component type.', 'Wbudowany typ komponentu.'),
    ('editor.doc.builtinType', 'Built-in type.', 'Wbudowany typ.'),
    ('editor.footer.builtinType', 'Built-in type', 'Typ wbudowany'),
    ('editor.doc.builtinFunction', 'Built-in function.', 'Wbudowana funkcja.'),
    ('editor.doc.importedFrom', 'Imported from **{0}**.', 'Zaimportowane z **{0}**.'),
    ('editor.doc.nativeFunction', '{0} native function', 'Funkcja natywna {0}'),
    ('editor.doc.returnValue', 'Return value of **{0}**.', 'Wartość zwracana przez **{0}**.'),
    ('editor.doc.dependency', 'Field dependency of feature **{0}**: the component that uses the feature must declare `{1}`.', 'Zależność od pola cechy **{0}**: komponent używający tej cechy musi zadeklarować `{1}`.'),
    ('editor.type.tinyinteger', '8-bit signed integer. Range -128 to 127.', '8-bitowa liczba całkowita ze znakiem. Zakres od -128 do 127.'),
    ('editor.type.tinynatural', '8-bit unsigned integer. Range 0 to 255.', '8-bitowa liczba całkowita bez znaku. Zakres od 0 do 255.'),
    ('editor.type.smallinteger', '16-bit signed integer. Range -32768 to 32767.', '16-bitowa liczba całkowita ze znakiem. Zakres od -32768 do 32767.'),
    ('editor.type.smallnatural', '16-bit unsigned integer. Range 0 to 65535.', '16-bitowa liczba całkowita bez znaku. Zakres od 0 do 65535.'),
    ('editor.type.integer', '32-bit signed integer. Range -2147483648 to 2147483647. Use `LongInteger` for larger values.', '32-bitowa liczba całkowita ze znakiem. Zakres od -2147483648 do 2147483647. Dla większych wartości użyj `LongInteger`.'),
    ('editor.type.natural', '32-bit unsigned integer. Range 0 to 4294967295.', '32-bitowa liczba całkowita bez znaku. Zakres od 0 do 4294967295.'),
    ('editor.type.longinteger', '64-bit signed integer. Range -9223372036854775808 to 9223372036854775807. Colours (`$RRGGBBAA`) are `LongInteger` values.', '64-bitowa liczba całkowita ze znakiem. Zakres od -9223372036854775808 do 9223372036854775807. Kolory (`$RRGGBBAA`) są wartościami `LongInteger`.'),
    ('editor.type.longnatural', '64-bit unsigned integer. Range 0 to 18446744073709551615.', '64-bitowa liczba całkowita bez znaku. Zakres od 0 do 18446744073709551615.'),
    ('editor.type.single', '32-bit IEEE 754 floating point number, about 7 significant digits.', '32-bitowa liczba zmiennoprzecinkowa IEEE 754, około 7 cyfr znaczących.'),
    ('editor.type.double', '64-bit IEEE 754 floating point number, about 15 significant digits.', '64-bitowa liczba zmiennoprzecinkowa IEEE 754, około 15 cyfr znaczących.'),
    ('editor.type.currency', 'Fixed-point number with four decimal places, for exact money arithmetic.', 'Liczba stałoprzecinkowa z czterema miejscami po przecinku, do dokładnych obliczeń pieniężnych.'),
    ('editor.type.boolean', 'Truth value: `True` or `False`. `and` / `or` evaluate both operands.', 'Wartość logiczna: `True` lub `False`. `and` / `or` obliczają oba argumenty.'),
    ('editor.type.char', 'Single 8-bit character.', 'Pojedynczy znak 8-bitowy.'),
    ('editor.type.widechar', 'Single 16-bit (UTF-16) character.', 'Pojedynczy znak 16-bitowy (UTF-16).'),
    ('editor.type.string', 'Unicode text, an alias of `UnicodeString`. Characters are indexed from 0. Use `Length`, `Copy` and `Find` to work with it.', 'Tekst Unicode, alias `UnicodeString`. Znaki są indeksowane od 0. Użyj `Length`, `Copy` i `Find`.'),
    ('editor.type.unicodestring', 'UTF-16 text. Characters are indexed from 0.', 'Tekst UTF-16. Znaki są indeksowane od 0.'),
    ('editor.type.ansistring', '8-bit code page text.', 'Tekst w 8-bitowej stronie kodowej.'),
    ('editor.type.widestring', 'UTF-16 text managed by the system allocator, used by COM-style interfaces.', 'Tekst UTF-16 zarządzany przez alokator systemowy, używany przez interfejsy w stylu COM.'),
    ('editor.type.rawbytestring', 'Text stored as raw bytes with no code page conversion.', 'Tekst przechowywany jako surowe bajty, bez konwersji stron kodowych.'),
    ('editor.type.cstring', 'Pointer to a null-terminated 8-bit C string, used when calling native libraries.', 'Wskaźnik na 8-bitowy napis C zakończony zerem, używany przy wywoływaniu bibliotek natywnych.'),
    ('editor.type.cwidestring', 'Pointer to a null-terminated UTF-16 C string, used when calling native libraries.', 'Wskaźnik na napis C w UTF-16 zakończony zerem, używany przy wywoływaniu bibliotek natywnych.'),
    ('editor.type.pointer', 'Untyped memory address, used when calling native libraries.', 'Nietypowany adres pamięci, używany przy wywoływaniu bibliotek natywnych.'),
    ('editor.type.auto', 'Dynamic type: a variable keeps whatever type of value it was assigned.', 'Typ dynamiczny: zmienna przechowuje wartość dowolnego przypisanego typu.'),
    ('editor.type.array', 'Resizable list. Declare as `array of Type`. Use `Add`, `Insert`, `Remove`, `Size()` and `Resize`. Indexed from 0.', 'Lista o zmiennym rozmiarze. Deklaracja: `array of Typ`. Dostępne `Add`, `Insert`, `Remove`, `Size()` i `Resize`. Indeksowana od 0.'),
    ('editor.type.bytes', 'Array of raw bytes.', 'Tablica surowych bajtów.'),
    ('editor.type.map', 'Key/value dictionary. A literal is written `#[key: value]`.', 'Słownik klucz/wartość. Literał zapisuje się jako `#[klucz: wartość]`.'),
    ('editor.type.attribute', 'Base type of declaration attributes such as `[Inspectable]`.', 'Typ bazowy atrybutów deklaracji, takich jak `[Inspectable]`.'),
    ('editor.type.exception', 'Base feature of every exception type. Raise one and catch it with `except of Type`.', 'Cecha bazowa każdego typu wyjątku. Zgłoś go i przechwyć przez `except of Typ`.'),
    ('editor.type.generator', 'Lazy sequence produced by a function that yields its values one at a time.', 'Leniwa sekwencja tworzona przez funkcję, która zwraca wartości po jednej.'),
    ('editor.type.task', 'Handle to an asynchronous operation. Reports its status and result.', 'Uchwyt operacji asynchronicznej. Udostępnia jej stan i wynik.'),
    ('editor.type.object', 'Base type of component instances.', 'Typ bazowy instancji komponentów.'),
    ('editor.type.unicodechar', 'A single Unicode character.', 'Pojedynczy znak Unicode.'),
    ('editor.array.add', 'Appends a value to the end.', 'Dodaje wartość na końcu.'),
    ('editor.array.insert', 'Inserts a value before the element at `Index`.', 'Wstawia wartość przed elementem o indeksie `Index`.'),
    ('editor.array.remove', 'Removes the element at `Index`.', 'Usuwa element o indeksie `Index`.'),
    ('editor.array.delete', 'Removes the elements from `Start` to `End`.', 'Usuwa elementy od `Start` do `End`.'),
    ('editor.array.size', 'Number of elements.', 'Liczba elementów.'),
    ('editor.array.resize', 'Grows or shrinks the array to `Size` elements.', 'Zwiększa lub zmniejsza tablicę do `Size` elementów.'),
    ('editor.array.clear', 'Removes all elements.', 'Usuwa wszystkie elementy.'),
    ('editor.array.fill', 'Sets elements to `Value`. An optional start and end limit the range.', 'Ustawia elementy na `Value`. Opcjonalny początek i koniec ograniczają zakres.'),
    ('editor.array.get', 'Element at `Index`. An optional second argument is the default.', 'Element o indeksie `Index`. Opcjonalny drugi argument to wartość domyślna.'),
    ('editor.diag.packageNotFound', 'Package "{0}" not found', 'Nie znaleziono pakietu „{0}”'),
    ('editor.doc.aliasOf', '**{0}** is an alias of `{1}`.', '**{0}** to alias dla `{1}`.'),
    ('editor.kind.import', 'Import', 'Import'),
    ('editor.doc.unknownReceiver', 'The type of the object before the dot is not known here.', 'Typ obiektu przed kropką nie jest tu znany.'),
    ('editor.doc.unknownReceiverDeclared', 'The type of the object is not known here. Members of this name are declared by {0}.', 'Typ obiektu nie jest tu znany. Składowe o tej nazwie deklarują {0}.'),
    ('editor.doc.constructor', 'Runs when a value of **{0}** is created.', 'Wykonuje się przy tworzeniu wartości typu **{0}**.'),
    ('editor.doc.destructor', 'Runs when a value of **{0}** is destroyed.', 'Wykonuje się przy niszczeniu wartości typu **{0}**.'),
    ('editor.doc.varargs', 'The list of all arguments of a function marked @VarArgs.', 'Lista wszystkich argumentów funkcji oznaczonej @VarArgs.'),
    ('editor.kind.member', 'Member', 'Składowa'),
    ('editor.kind.directive', 'Preprocessor', 'Preprocesor'),
    ('editor.diag.otherPlatform', '{0} Compiler checks are skipped on this system.', '{0} Sprawdzanie kompilatora jest na tym systemie pomijane.'),
    ('editor.pre.if', 'Compiles the following lines only when the condition holds.', 'Kompiluje kolejne linie tylko wtedy, gdy warunek jest spełniony.'),
    ('editor.pre.else', 'Branch used when no earlier condition of this block held.', 'Gałąź używana, gdy żaden wcześniejszy warunek bloku nie był spełniony.'),
    ('editor.pre.end', 'Closes a conditional block.', 'Zamyka blok warunkowy.'),
    ('editor.pre.define', 'Defines a compile-time symbol.', 'Definiuje symbol czasu kompilacji.'),
    ('editor.pre.undefine', 'Removes a compile-time symbol.', 'Usuwa symbol czasu kompilacji.'),
    ('editor.pre.value', 'Inserts the value of a compile-time expression.', 'Wstawia wartość wyrażenia czasu kompilacji.'),
    ('editor.pre.warning', 'Reports a warning while compiling.', 'Zgłasza ostrzeżenie podczas kompilacji.'),
    ('editor.pre.error', 'Stops compilation with an error.', 'Przerywa kompilację z błędem.'),
    ('editor.pre.break', 'Breakpoint for the debugger.', 'Punkt przerwania dla debuggera.'),
    ('editor.pre.compiled', '**Here:** the code that follows is compiled.', '**Tutaj:** kolejny kod jest kompilowany.'),
    ('editor.pre.skipped', '**Here:** the code that follows is skipped.', '**Tutaj:** kolejny kod jest pomijany.'),
    ('editor.pre.result', '**Condition:** `{0}` is **{1}**', '**Warunek:** `{0}` to **{1}**'),
    ('editor.pre.invalid', '**Condition:** `{0}` cannot be evaluated.', '**Warunek:** `{0}` nie może zostać obliczony.'),
    ('editor.pre.opened', '**Block opened by** `{0}` on line {1}.', '**Blok otwarty przez** `{0}` w linii {1}.'),
    ('editor.pre.expands', '**Expands to:** `{0}`', '**Rozwija się do:** `{0}`'),
    ('editor.pre.ignored', 'Ignored: `{0}` is already defined.', 'Pominięte: `{0}` jest już zdefiniowane.'),
    ('editor.pre.ignoredLine', 'Ignored: `{0}` is already defined on line {1}.', 'Pominięte: `{0}` jest już zdefiniowane w linii {1}.'),
    ('editor.pre.removes', 'Removes `{0}` defined on line {1}.', 'Usuwa `{0}` zdefiniowane w linii {1}.'),
    ('editor.pre.removesBuiltin', 'Removes the built-in symbol `{0}`.', 'Usuwa wbudowany symbol `{0}`.'),
    ('editor.pre.removesNothing', 'No effect: `{0}` is not defined.', 'Bez efektu: `{0}` nie jest zdefiniowane.'),
    ('editor.pre.inactive', 'No effect: this line is in a skipped branch.', 'Bez efektu: ta linia jest w pominiętej gałęzi.'),
    ('editor.pre.symbols', '**Symbols:**', '**Symbole:**'),
    ('editor.pre.isFlag', '`{0}`: defined', '`{0}`: zdefiniowany'),
    ('editor.pre.isMissing', '`{0}`: not defined', '`{0}`: niezdefiniowany'),
    ('editor.pre.line', 'line {0}', 'linia {0}'),
    ('editor.pre.builtin', 'built-in', 'wbudowany'),
    ('editor.pre.removedOn', 'removed on line {0}', 'usunięty w linii {0}'),
    ('editor.pre.parameter', 'Macro parameter.', 'Parametr makra.'),
    ('editor.pre.flag', '**Defined** as a flag without a value.', '**Zdefiniowany** jako flaga bez wartości.'),
    ('editor.pre.valueIs', '**Value:** `{0}` ({1})', '**Wartość:** `{0}` ({1})'),
    ('editor.pre.macro', '**Macro:** evaluated at each use.', '**Makro:** obliczane przy każdym użyciu.'),
    ('editor.pre.call', '**Here:** `{0}` = `{1}`', '**Tutaj:** `{0}` = `{1}`'),
    ('editor.pre.missing', '**Not defined** here.', '**Niezdefiniowany** w tym miejscu.'),
    ('editor.pre.removed', '**Not defined** here: removed on line {0}.', '**Niezdefiniowany** w tym miejscu: usunięty w linii {0}.'),
    ('editor.pre.definedOn', '**Defined on** line {0}.', '**Zdefiniowany** w linii {0}.'),
    ('editor.pre.builtinSymbol', 'Built-in symbol. The editor evaluates it for the system it runs on.', 'Wbudowany symbol. Edytor oblicza go dla systemu, na którym działa.'),
    ('editor.pre.uses', '**Uses in directives:** {0}', '**Użycia w dyrektywach:** {0}'),
    ('editor.pre.platform', 'Set when compiling for {0}.', 'Ustawiany przy kompilacji dla {0}.'),
    ('editor.pre.cpu', 'Set when compiling for a {0}-bit target.', 'Ustawiany przy kompilacji dla celu {0}-bitowego.'),
    ('editor.pre.arch', 'Name of the target processor.', 'Nazwa docelowego procesora.'),
    ('editor.pre.native', 'True when native code generation is available.', 'Prawda, gdy dostępne jest generowanie kodu natywnego.'),
    ('editor.pre.version', 'Version of the Topaz interpreter.', 'Wersja interpretera Topaz.'),
    ('editor.pre.constant', 'Boolean constant.', 'Stała logiczna.'),
    ('editor.pre.def', 'True when the symbol is defined.', 'Prawda, gdy symbol jest zdefiniowany.'),
    ('editor.pre.ndef', 'True when the symbol is not defined.', 'Prawda, gdy symbol nie jest zdefiniowany.'),
    ('editor.kind.generator', 'Generator', 'Generator'),
    ('editor.kind.package', 'Package', 'Pakiet'),
    ('editor.doc.yield', 'Passes the next value to the caller of the generator and pauses until the next one is asked for.', 'Przekazuje kolejną wartość z generatora i czeka na następne żądanie.'),
    ('editor.doc.corePackage', 'Built-in package of the interpreter.', 'Pakiet wbudowany w interpreter.'),
    ('editor.doc.packageCategory', '**Category:** {0}', '**Kategoria:** {0}'),
    ('editor.doc.packageAuthors', '**Authors:** {0}', '**Autorzy:** {0}'),
    ('editor.asm.nop', 'Does nothing.', 'Nic nie robi.'),
    ('editor.asm.mov', 'Copies a register, a constant `#n` or a string.', 'Kopiuje rejestr, stałą `#n` lub tekst.'),
    ('editor.asm.ldr', 'Loads a variable, field or element `[name, index]` into a register.', 'Wczytuje zmienną, pole lub element `[name, index]` do rejestru.'),
    ('editor.asm.str', 'Stores a register into a variable, field or element `[name, index]`.', 'Zapisuje rejestr do zmiennej, pola lub elementu `[name, index]`.'),
    ('editor.asm.cvt', 'Converts a value between register widths and kinds.', 'Konwertuje wartość między szerokościami i rodzajami rejestrów.'),
    ('editor.asm.cvts', 'Converts a value to a string in an object register.', 'Konwertuje wartość na tekst w rejestrze obiektowym.'),
    ('editor.asm.cast', 'Converts a value with any Topaz type: `cast rd, TypeName, rn`.', 'Konwertuje wartość na dowolny typ Topaz: `cast rd, TypeName, rn`.'),
    ('editor.asm.push', 'Pushes a register onto the block stack.', 'Wstawia rejestr na stos bloku.'),
    ('editor.asm.pop', 'Pops the block stack into a register.', 'Zdejmuje wartość ze stosu bloku do rejestru.'),
    ('editor.asm.csel', 'Selects one of two registers by the condition of the preceding `cmp`.', 'Wybiera jeden z dwóch rejestrów według warunku poprzedniego `cmp`.'),
    ('editor.asm.add', 'Adds two values.', 'Dodaje dwie wartości.'),
    ('editor.asm.sub', 'Subtracts two values.', 'Odejmuje dwie wartości.'),
    ('editor.asm.mul', 'Multiplies two values.', 'Mnoży dwie wartości.'),
    ('editor.asm.sdiv', 'Signed division. A zero divisor raises a catchable error.', 'Dzielenie ze znakiem. Dzielenie przez zero zgłasza wyjątek, który można przechwycić.'),
    ('editor.asm.udiv', 'Unsigned division. A zero divisor raises a catchable error.', 'Dzielenie bez znaku. Dzielenie przez zero zgłasza wyjątek, który można przechwycić.'),
    ('editor.asm.srem', 'Signed remainder.', 'Reszta z dzielenia ze znakiem.'),
    ('editor.asm.urem', 'Unsigned remainder.', 'Reszta z dzielenia bez znaku.'),
    ('editor.asm.neg', 'Negates a value.', 'Zmienia znak wartości.'),
    ('editor.asm.abs', 'Absolute value.', 'Wartość bezwzględna.'),
    ('editor.asm.inc', 'Adds one.', 'Dodaje jeden.'),
    ('editor.asm.dec', 'Subtracts one.', 'Odejmuje jeden.'),
    ('editor.asm.sgn', 'Sign of a value: -1, 0 or 1.', 'Znak wartości: -1, 0 lub 1.'),
    ('editor.asm.and', 'Bitwise and.', 'Bitowa koniunkcja (AND).'),
    ('editor.asm.orr', 'Bitwise or.', 'Bitowa alternatywa (OR).'),
    ('editor.asm.eor', 'Bitwise exclusive or.', 'Bitowa alternatywa wykluczająca (XOR).'),
    ('editor.asm.mvn', 'Bitwise not.', 'Bitowa negacja (NOT).'),
    ('editor.asm.lsl', 'Logical shift left. A count out of range gives zero.', 'Przesunięcie logiczne w lewo. Liczba poza zakresem daje zero.'),
    ('editor.asm.lsr', 'Logical shift right. A count out of range gives zero.', 'Przesunięcie logiczne w prawo. Liczba poza zakresem daje zero.'),
    ('editor.asm.asr', 'Arithmetic shift right.', 'Przesunięcie arytmetyczne w prawo.'),
    ('editor.asm.ror', 'Rotate right.', 'Rotacja bitów w prawo.'),
    ('editor.asm.smin', 'Signed minimum.', 'Minimum ze znakiem.'),
    ('editor.asm.smax', 'Signed maximum.', 'Maksimum ze znakiem.'),
    ('editor.asm.umin', 'Unsigned minimum.', 'Minimum bez znaku.'),
    ('editor.asm.umax', 'Unsigned maximum.', 'Maksimum bez znaku.'),
    ('editor.asm.clz', 'Counts leading zero bits.', 'Zlicza wiodące zera.'),
    ('editor.asm.ctz', 'Counts trailing zero bits.', 'Zlicza końcowe zera.'),
    ('editor.asm.cnt', 'Counts set bits.', 'Zlicza ustawione bity.'),
    ('editor.asm.rev', 'Reverses the byte order.', 'Odwraca kolejność bajtów.'),
    ('editor.asm.fadd', 'Floating point addition.', 'Dodawanie zmiennoprzecinkowe.'),
    ('editor.asm.fsub', 'Floating point subtraction.', 'Odejmowanie zmiennoprzecinkowe.'),
    ('editor.asm.fmul', 'Floating point multiplication.', 'Mnożenie zmiennoprzecinkowe.'),
    ('editor.asm.fdiv', 'Floating point division.', 'Dzielenie zmiennoprzecinkowe.'),
    ('editor.asm.fsqrt', 'Floating point square root.', 'Pierwiastek kwadratowy zmiennoprzecinkowy.'),
    ('editor.asm.fmin', 'Floating point minimum.', 'Minimum zmiennoprzecinkowe.'),
    ('editor.asm.fmax', 'Floating point maximum.', 'Maksimum zmiennoprzecinkowe.'),
    ('editor.asm.fmadd', 'Multiply and add, rounded twice.', 'Mnożenie z dodawaniem, zaokrąglane dwukrotnie.'),
    ('editor.asm.cmp', 'Compares two integers. Must be followed directly by `b.cond` or `csel`.', 'Porównuje dwie liczby całkowite. Musi po nim bezpośrednio następować `b.cond` lub `csel`.'),
    ('editor.asm.fcmp', 'Compares two floating point values. Must be followed directly by `b.cond` or `csel`.', 'Porównuje dwie liczby zmiennoprzecinkowe. Musi po nim bezpośrednio następować `b.cond` lub `csel`.'),
    ('editor.asm.cbz', 'Branches when a register is zero.', 'Skok warunkowy, gdy rejestr jest równy zero.'),
    ('editor.asm.cbnz', 'Branches when a register is not zero.', 'Skok warunkowy, gdy rejestr jest różny od zera.'),
    ('editor.asm.b', 'Unconditional branch to a label in the same block.', 'Skok bezwarunkowy do etykiety w tym samym bloku.'),
    ('editor.asm.bl', 'Calls a function: `bl name, args` or `bl rd, name, args`.', 'Wywołuje funkcję: `bl name, args` lub `bl rd, name, args`.'),
    ('editor.asm.blr', 'Calls a function held in an object register.', 'Wywołuje funkcję przechowywaną w rejestrze obiektowym.'),
    ('editor.asm.ret', 'Returns from an `@Assembly` function.', 'Powrót z funkcji `@Assembly`.'),
    ('editor.asm.new', 'Creates an object: `new od, TypeName, args`.', 'Tworzy obiekt: `new od, TypeName, args`.'),
    ('editor.asm.yield', 'Yields a value from a generator.', 'Przekazuje wartość z generatora.'),
    ('editor.asm.wait', 'Waits for a task.', 'Czeka na zadanie.'),
    ('editor.asm.len', 'Length of an array, map or string.', 'Długość tablicy, mapy lub tekstu.'),
    ('editor.asm.cpy', 'Copies a block of elements.', 'Kopiuje blok elementów.'),
    ('editor.asm.set', 'Fills a block of elements.', 'Wypełnia blok elementów.'),
    ('editor.asm.movi', 'Sets every lane of a vector to a constant.', 'Ustawia każdy element wektora na stałą.'),
    ('editor.asm.dup', 'Copies a scalar into every lane of a vector.', 'Kopiuje wartość skalarną do każdego elementu wektora.'),
    ('editor.asm.addv', 'Adds all lanes of a vector.', 'Sumuje wszystkie elementy wektora.'),
    ('editor.asm.bic', 'Clears the bits of the first source that are set in the second.', 'Zeruje bity pierwszego operandu, które są ustawione w drugim (AND NOT).'),
    ('editor.asm.sqadd', 'Adds lanes and saturates to the signed range.', 'Dodaje elementy z nasyceniem w zakresie ze znakiem.'),
    ('editor.asm.sqsub', 'Subtracts lanes and saturates to the signed range.', 'Odejmuje elementy z nasyceniem w zakresie ze znakiem.'),
    ('editor.asm.uqadd', 'Adds lanes and saturates to the unsigned range.', 'Dodaje elementy z nasyceniem w zakresie bez znaku.'),
    ('editor.asm.uqsub', 'Subtracts lanes and saturates to the unsigned range.', 'Odejmuje elementy z nasyceniem w zakresie bez znaku.'),
    ('editor.asm.cmeq', 'Sets a lane to -1 when the lanes are equal and to 0 otherwise.', 'Ustawia element na -1 (same jedynki), gdy elementy są równe, a w przeciwnym razie na 0.'),
    ('editor.asm.cmgt', 'Sets a lane to -1 when the first is greater, compared with sign.', 'Ustawia element na -1, gdy pierwszy jest większy (porównanie ze znakiem), a w przeciwnym razie na 0.'),
    ('editor.asm.cmge', 'Sets a lane to -1 when the first is greater or equal, compared with sign.', 'Ustawia element na -1, gdy pierwszy jest większy lub równy (porównanie ze znakiem), a w przeciwnym razie na 0.'),
    ('editor.asm.cmhi', 'Sets a lane to -1 when the first is greater, compared without sign.', 'Ustawia element na -1, gdy pierwszy jest większy (porównanie bez znaku), a w przeciwnym razie na 0.'),
    ('editor.asm.cmhs', 'Sets a lane to -1 when the first is greater or equal, compared without sign.', 'Ustawia element na -1, gdy pierwszy jest większy lub równy (porównanie bez znaku), a w przeciwnym razie na 0.'),
    ('editor.asm.fcmeq', 'Compares floating point lanes for equality. The destination holds integer masks.', 'Porównuje elementy zmiennoprzecinkowe pod kątem równości. Rejestr docelowy zawiera maski całkowitoliczbowe.'),
    ('editor.asm.fcmgt', 'Compares floating point lanes for greater. The destination holds integer masks.', 'Sprawdza, czy elementy zmiennoprzecinkowe pierwszego operandu są większe. Rejestr docelowy zawiera maski całkowitoliczbowe.'),
    ('editor.asm.fcmge', 'Compares floating point lanes for greater or equal. The destination holds integer masks.', 'Sprawdza, czy elementy zmiennoprzecinkowe pierwszego operandu są większe lub równe. Rejestr docelowy zawiera maski całkowitoliczbowe.'),
    ('editor.asm.bsl', 'Bit select. Takes bits of the first source where the destination has ones and of the second elsewhere.', 'Bitowy wybór (bit select). Dla bitów ustawionych w rejestrze docelowym bierze bity pierwszego operandu, dla pozostałych bity drugiego.'),
    ('editor.asm.ins', 'Inserts a scalar into one lane of a vector.', 'Wstawia wartość skalarną do wybranego elementu wektora.'),
    ('editor.asm.umov', 'Reads one lane of a vector without sign extension.', 'Odczytuje element wektora bez rozszerzenia znaku.'),
    ('editor.asm.smov', 'Reads one lane of a vector with sign extension.', 'Odczytuje element wektora z rozszerzeniem znaku.'),
    ('editor.asm.zip1', 'Interleaves the lower halves of two vectors.', 'Przeplata elementy z dolnych połówek dwóch wektorów.'),
    ('editor.asm.zip2', 'Interleaves the upper halves of two vectors.', 'Przeplata elementy z górnych połówek dwóch wektorów.'),
    ('editor.asm.uzp1', 'Collects the even lanes of two vectors.', 'Wybiera elementy o parzystych indeksach z dwóch wektorów.'),
    ('editor.asm.uzp2', 'Collects the odd lanes of two vectors.', 'Wybiera elementy o nieparzystych indeksach z dwóch wektorów.'),
    ('editor.asm.trn1', 'Transposes the even lanes of two vectors.', 'Transponuje elementy o parzystych indeksach z dwóch wektorów.'),
    ('editor.asm.trn2', 'Transposes the odd lanes of two vectors.', 'Transponuje elementy o nieparzystych indeksach z dwóch wektorów.'),
    ('editor.asm.ext', 'Extracts a vector from the concatenation of two vectors, starting at a byte offset.', 'Wyodrębnia wektor ze złączenia dwóch wektorów, zaczynając od podanego przesunięcia w bajtach.'),
    ('editor.asm.smaxv', 'Largest lane of a vector, compared with sign.', 'Największy element wektora (porównanie ze znakiem).'),
    ('editor.asm.sminv', 'Smallest lane of a vector, compared with sign.', 'Najmniejszy element wektora (porównanie ze znakiem).'),
    ('editor.asm.umaxv', 'Largest lane of a vector, compared without sign.', 'Największy element wektora (porównanie bez znaku).'),
    ('editor.asm.uminv', 'Smallest lane of a vector, compared without sign.', 'Najmniejszy element wektora (porównanie bez znaku).'),
    ('editor.asm.fmaxv', 'Largest floating point lane of a vector.', 'Największy element zmiennoprzecinkowy wektora.'),
    ('editor.asm.fminv', 'Smallest floating point lane of a vector.', 'Najmniejszy element zmiennoprzecinkowy wektora.'),
    ('editor.asm.scvtf', 'Converts integer lanes to floating point lanes.', 'Konwertuje elementy całkowitoliczbowe na zmiennoprzecinkowe.'),
    ('editor.asm.fcvtzs', 'Converts floating point lanes to integer lanes, truncating and saturating.', 'Konwertuje elementy zmiennoprzecinkowe na całkowitoliczbowe z obcięciem i nasyceniem.'),
    ('editor.asm.sxtl', 'Widens the lower half of a vector with sign extension.', 'Rozszerza dolną połówkę wektora do szerszych elementów z rozszerzeniem znaku.'),
    ('editor.asm.uxtl', 'Widens the lower half of a vector with zero extension.', 'Rozszerza dolną połówkę wektora do szerszych elementów z uzupełnieniem zerami.'),
    ('editor.asm.frintz', 'Rounds floating point lanes toward zero.', 'Zaokrągla elementy zmiennoprzecinkowe w kierunku zera.'),
    ('editor.asm.frintm', 'Rounds floating point lanes down.', 'Zaokrągla elementy zmiennoprzecinkowe w dół (w kierunku minus nieskończoności).'),
    ('editor.asm.frintp', 'Rounds floating point lanes up.', 'Zaokrągla elementy zmiennoprzecinkowe w górę (w kierunku plus nieskończoności).'),
    ('editor.asm.frintn', 'Rounds floating point lanes to the nearest even value.', 'Zaokrągla elementy zmiennoprzecinkowe do najbliższej wartości, a przy remisie do parzystej.'),
    ('editor.asm.ldadd', 'Atomic add. Only inside a `synchronized` block.', 'Atomowe dodawanie. Tylko wewnątrz bloku `synchronized`.'),
    ('editor.asm.cas', 'Compare and swap. Only inside a `synchronized` block.', 'Porównaj i wymień (compare-and-swap). Tylko wewnątrz bloku `synchronized`.'),
    ('editor.asm.dmb', 'Memory barrier. Does nothing.', 'Bariera pamięci. Nic nie robi.'),
    ('editor.asm.zero', 'Zero register. Reads as zero and ignores writes.', 'Rejestr zerowy. Odczyt daje zero, zapis jest ignorowany.'),
    ('editor.asm.reg_w', 'Integer register (32 bits, wraps).', 'Rejestr Integer (32 bity, arytmetyka modularna).'),
    ('editor.asm.reg_x', 'LongInteger register (64 bits, wraps).', 'Rejestr LongInteger (64 bity, arytmetyka modularna).'),
    ('editor.asm.reg_s', 'Single register.', 'Rejestr Single.'),
    ('editor.asm.reg_d', 'Double register.', 'Rejestr Double.'),
    ('editor.asm.reg_o', 'Object register. Holds any other value with its run-time type.', 'Rejestr obiektowy. Przechowuje dowolną inną wartość wraz z jej typem w czasie działania.'),
    ('editor.asm.reg_v', 'Vector register with 2, 4, 8 or 16 lanes.', 'Rejestr wektorowy (128 bitów) z 2, 4, 8 lub 16 elementami.'),
    ('editor.asm.branch', 'Branches when the previous `cmp` or `fcmp` satisfies the condition {0}.', 'Skok warunkowy, gdy poprzednie `cmp` lub `fcmp` spełnia warunek {0}.'),
    ('editor.asm.paramNote', 'Parameter {0} arrives in {1}.', 'Parametr {0} trafia do rejestru {1}.'),
    ('editor.asm.resultToo', 'It also holds the result on return.', 'Zawiera też wynik przy powrocie.'),
    ('editor.asm.resultOf', 'On return it holds the result ({0}).', 'Przy powrocie zawiera wynik ({0}).'),
    ('editor.asm.labelAt', 'Label defined on line {0}.', 'Etykieta zdefiniowana w wierszu {0}.'),
    ('editor.asm.callName', 'Name of a function to call.', 'Nazwa wywoływanej funkcji.'),
    ('editor.asm.typeNote', 'Type used for a conversion or a new object.', 'Typ użyty w konwersji lub nowym obiekcie.'),
    ('editor.asm.paramDetail', 'parameter {0}: {1}', 'parametr {0}: {1}'),
    ('editor.asm.labelKind', 'label', 'etykieta'),
    ('editor.asm.typeKind', 'type', 'typ'),
    ('editor.doc.packageKeywords', '**Keywords:** {0}', '**Słowa kluczowe:** {0}'),
    ('editor.doc.packageModules', '**Modules:** {0}', '**Moduły:** {0}'),
    ('editor.doc.moduleOfPackage', 'Module of package **{0}**.', 'Moduł pakietu **{0}**.'),
    ('editor.doc.standaloneModule', 'Standalone module file `{0}`.', 'Samodzielny plik modułu `{0}`.'),
    ('editor.doc.moduleDeclares', '**Declares:** {0}', '**Deklaruje:** {0}'),
    ('editor.kind.function', 'Function', 'Funkcja'),
    ('editor.kind.method', 'Method', 'Metoda'),
    ('editor.kind.constructor', 'Constructor', 'Konstruktor'),
    ('editor.kind.type', 'Type', 'Typ'),
    ('editor.kind.var', 'Variable', 'Zmienna'),
    ('editor.kind.const', 'Constant', 'Stała'),
    ('editor.kind.param', 'Parameter', 'Parametr'),
    ('editor.kind.property', 'Property', 'Właściwość'),
    ('editor.kind.module', 'Module', 'Moduł'),
    ('editor.kind.enummember', 'Enum member', 'Element wyliczenia'),
    ('editor.kind.keyword', 'Keyword', 'Słowo kluczowe'),
    ('editor.diag.unknownField', 'Attribute "{0}" has no field "{1}"', 'Atrybut „{0}” nie ma pola „{1}”'),
    ('editor.doc.attributeField', 'Field of attribute **{0}**.', 'Pole atrybutu **{0}**.'),
    ('editor.diag.moduleNotFound', 'Module "{0}" was not found', 'Nie znaleziono modułu „{0}”'),
    ('editor.diag.importName', 'Module "{0}" has no "{1}"', 'Moduł „{0}” nie zawiera „{1}”')
  );

function TopazEditorText(const AKey, ALanguage: UnicodeString; out AText: UnicodeString): Boolean;
var
  I, Column: Integer;
begin
  Result := False;
  AText := '';
  if (ALanguage = 'pl') or (Copy(ALanguage, 1, 3) = 'pl-') then Column := 2 else Column := 1;
  for I := 0 to High(TopazEditorTexts) do
    if TopazEditorTexts[I, 0] = AKey then begin
      AText := TopazEditorTexts[I, Column];
      if TopazTranslationLoaded and (ALanguage = TopazTranslationLanguage) then
        AText := TopazTranslated(AKey, AText);
      exit(True);
    end;
end;

function TopazUITranslationEntries(const ALanguage: UnicodeString): UnicodeString;
var
  Text: TTopazUIText;
  Source, Translation: UnicodeString;
  I: Integer;
begin
  Result := '';
  for Text in TTopazUIText do begin
    Source := TopazUIText(Text, 'en');
    Translation := TopazUIText(Text, ALanguage);
    if Translation = Source then
      Translation := '';
    Result := Result + TopazPOEntry(TopazUITextKeys[Text], Source, Translation);
  end;

  for I := 0 to High(TopazEditorTexts) do begin
    Source := TopazEditorTexts[I, 1];
    if not TopazEditorText(TopazEditorTexts[I, 0], ALanguage, Translation) or (Translation = Source) then
      Translation := '';
    Result := Result + TopazPOEntry(TopazEditorTexts[I, 0], Source, Translation);
  end;
end;

procedure TTopazUIApplication.SetLanguage(const AValue: UnicodeString);
var
  Value, OldTitle: UnicodeString;
  Formats: TFormatSettings;
begin
  Value := NormalizeGUILanguage(AValue);
  if Value = FLanguage then
    exit;

  OldTitle := TopazUIText(uitWindow, FLanguage);
  FLanguage := Value;
  if (Value = 'pl') or (Copy(Value, 1, 3) = 'pl-') or (Value = 'en') or (Copy(Value, 1, 3) = 'en-') then begin
    Formats := TopazVMFormatSettings;
    TranslateErrorsRes(Copy(Value, 1, 2));
    TopazVMFormatSettings := Formats;
  end;
  UpdateLanguage(OldTitle);
end;

procedure TTopazUIApplication.UpdateLanguage(const AOldTitle: UnicodeString);
var
  I: SizeInt;
begin
  for I := 0 to High(Windows) do
    if Windows[I]^.Titlebar.Title = AOldTitle then begin
      Windows[I]^.Titlebar.Title := TopazUIText(uitWindow, FLanguage);
      Windows[I]^.Update([wupTitle]);
    end;

  ApplyLanguage;
end;

function TTopazUIApplication.FindTranslation(const ALanguage, AKey: UnicodeString;
  out AText: UnicodeString): Boolean;
var
  Code: UnicodeString;
  I, P: SizeInt;
begin
  Code := ALanguage;

  while Code <> '' do begin
    for I := 0 to High(FTranslations) do
      if (FTranslations[I].Language = Code) and (FTranslations[I].Key = AKey) then begin
        AText := FTranslations[I].Text;
        exit(True);
      end;

    P := LastDelimiter('-', Code);

    if P > 0 then
      Code := Copy(Code, 1, P - 1)
    else if Code <> 'en' then
      Code := 'en'
    else
      Code := '';
  end;

  Result := False;
end;

procedure TTopazUIApplication.SetTranslation(const ALanguage, AKey, AText: UnicodeString);
var
  Items: TTopazUITranslations;
begin
  SetLength(Items, 1);
  Items[0].Key := AKey;
  Items[0].Text := AText;
  SetTranslations(ALanguage, Items);
end;

procedure TTopazUIApplication.SetTranslations(const ALanguage: UnicodeString;
  const ATranslations: TTopazUITranslations);
var
  Code, OldTitle: UnicodeString;
  I, J, Index: SizeInt;
begin
  Code := NormalizeGUILanguage(ALanguage);
  for J := 0 to High(ATranslations) do
    if (Trim(ATranslations[J].Key) = '') or (Pos(#0, ATranslations[J].Key) > 0) or
      (Pos(#0, ATranslations[J].Text) > 0) then
      raise EArgumentException.Create('Translation key must be nonempty; keys and text cannot contain null characters.');

  if Length(ATranslations) = 0 then
    exit;

  OldTitle := TopazUIText(uitWindow, FLanguage);
  for J := 0 to High(ATranslations) do begin
    Index := -1;
    for I := 0 to High(FTranslations) do
      if (FTranslations[I].Language = Code) and
        (FTranslations[I].Key = ATranslations[J].Key) then begin
        Index := I;
        break;
      end;

    if Index < 0 then begin
      Index := Length(FTranslations);
      SetLength(FTranslations, Index + 1);
      FTranslations[Index].Language := Code;
      FTranslations[Index].Key := ATranslations[J].Key;
    end;

    FTranslations[Index].Text := ATranslations[J].Text;
  end;

  UpdateLanguage(OldTitle);
end;

function TTopazUIApplication.Translate(const AKey, ADefault: UnicodeString): UnicodeString;
var
  Text: TTopazUIText;
begin
  if (Trim(AKey) = '') or (Pos(#0, AKey) > 0) then
    raise EArgumentException.Create('Translation key must be nonempty and cannot contain null characters.');
  if FindTranslation(FLanguage, AKey, Result) then
    exit;
  for Text := Low(TTopazUIText) to High(TTopazUIText) do
    if TopazUITextKeys[Text] = AKey then
      exit(TopazUIText(Text, FLanguage));
  if TopazEditorText(AKey, FLanguage, Result) then
    exit;
  if ADefault <> '' then
    Result := ADefault
  else
    Result := AKey;
end;

procedure TTopazUIApplication.AddTask(const AText: UnicodeString;
  AProc: TTopazUIHandlerProc; AUserData: Pointer;
  ARelease: TTopazUIHandlerReleaseProc);
var
  Item: TTopazUIAppTask;
begin
  if Trim(AText) = '' then
    raise EArgumentException.Create('Application task label cannot be empty.');
  if Pos(#0, AText) > 0 then
    raise EArgumentException.Create('Application tasks cannot contain null characters.');
  if not Assigned(AProc) then
    raise EArgumentException.Create('Application task action cannot be empty.');
  if FNextTaskID = High(PtrUInt) then
    raise ERangeError.Create('Too many application task registrations.');
  Inc(FNextTaskID);
  Item.ID := FNextTaskID;
  Item.Text := AText;
  Item.Proc := AProc;
  Item.UserData := AUserData;
  Item.Release := ARelease;
  Insert(Item, FTasks, Length(FTasks));
  try
    PublishTasks;
  except
    Delete(FTasks, High(FTasks), 1);
    raise;
  end;
end;

procedure TTopazUIApplication.ClearTasks;
var
  Previous: TTopazUIAppTasks;
  I: SizeInt;
begin
  Previous := FTasks;
  FTasks := nil;
  try
    PublishTasks;
  except
    FTasks := Previous;
    raise;
  end;
  for I := 0 to High(Previous) do
    if Assigned(Previous[I].Release) then
      Previous[I].Release(Previous[I].UserData);
end;

procedure TTopazUIApplication.ReleaseTasks;
var
  I: SizeInt;
begin
  for I := 0 to High(FTasks) do
    if Assigned(FTasks[I].Release) then
      FTasks[I].Release(FTasks[I].UserData);
  FTasks := nil;
end;

procedure TTopazUIApplication.ExecuteTask(AID: PtrUInt);
var
  I: SizeInt;
  Item: TTopazUIAppTask;
  Event: TTopazUIEvent;
begin
  for I := 0 to High(FTasks) do
    if FTasks[I].ID = AID then begin
      Item := FTasks[I];
      Event := TTopazUIEvent.Create(uieClick, @Self);
      Item.Proc(@Event, Item.UserData);
      exit;
    end;
  raise EArgumentException.Create('Application task is no longer registered.');
end;

function TTopazUIApplication.TaskCount: SizeInt;
begin
  Result := Length(FTasks);
end;

function TTopazUIApplication.Task(AIndex: SizeInt): TTopazUIAppTask;
begin
  if (AIndex < 0) or (AIndex >= Length(FTasks)) then
    raise ERangeError.Create('Application task index out of bounds.');
  Result := FTasks[AIndex];
end;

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
  Pending: array of PTopazUIWindow;
begin
  Pending := Windows;
  Windows := nil;
  for i := Low(Pending) to High(Pending) do begin
    Pending[i]^.Done;
    Dispose(Pending[i]);
  end;
end;

function TTopazUIApplication.LastWindow: PTopazUIWindow;
begin
  if Length(Windows) > 0 then
    Result := Windows[High(Windows)]
  else
    Result := nil;
end;

function TTopazUIApplication.OwnerWindow: PTopazUIWindow;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to High(Windows) do
    if Assigned(Windows[I]) and not Assigned(Windows[I]^.Parent) and Windows[I]^.Focusable then
      exit(Windows[I]);
end;

{$ifdef Darwin}
var
  CocoaTabPadding: TTopazUIBoxPart;
{$endif}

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

function TTopazUIApplication.ReportError(const AMessage, ASource,
  AClass: UnicodeString): Boolean;
var
  Event: TTopazUIEvent;
begin
  Result := False;
  if FReportingError or not Handlers.Has('error') then exit;
  FReportingError := True;
  try
    Event := TTopazUIEvent.Create(uieError, @Self);
    Event.Text := AMessage;
    Event.ErrorSource := ASource;
    Event.ErrorClass := AClass;
    Result := Handlers.Fire('error', @Event);
  finally
    FReportingError := False;
  end;
end;

function IsTopazApplicationInitialized: Boolean;
begin
  Result := Assigned(App);
end;

var
  TopazModalCounter: QWord = 0;

procedure TopazStampModal(AWindow: PTopazUIWindow);
begin
  if not AWindow^.Modal then
    exit;
  Inc(TopazModalCounter);
  AWindow^.ModalStamp := TopazModalCounter;
end;

function TopazModalBlocks(ATop, AWindow: PTopazUIWindow; AFloating: Boolean): Boolean;
var
  Above: PTopazUIWindow;
begin
  Result := False;
  if not Assigned(ATop) or not Assigned(AWindow) or (ATop = AWindow) then
    exit;
  if AFloating and not Assigned(AWindow^.Parent) then
    exit;
  Above := AWindow^.Parent;
  while Assigned(Above) do begin
    if Above = ATop then
      exit;
    Above := Above^.Parent;
  end;
  Result := True;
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
  try
    if Assigned(App) then
      App^.Done;
  finally
    if Assigned(App) then begin
      Dispose(App);
      App := nil;
    end;
    TTopazUIElementFactory.FreeDetached;
  end;
end;

initialization
  InitializeUI;
  {$ifdef Windows}
  TopazMediaDevice := @Win32VideoDevice;
  {$endif}

finalization
  ResetTopazApplication;
  FinalizeUI;

end.
