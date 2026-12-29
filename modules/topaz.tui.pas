{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Text-Based User Interface
}

unit Topaz.TUI;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}
{$modeswitch typehelpers}

interface

uses
  Classes, SysUtils, Types, Math, StrUtils, fgl,
  {$if defined(UNIX)}BaseUnix, termio,
  {$elseif defined(Windows)}Windows,
  {$endif}
  Topaz.NativesAPI, Topaz.ErrorMessages;

type

  TTUITerminal = class;

  TTUIBasicColor = (
    bcBlack, bcDarkBlue, bcDarkGreen, bcTeal, bcDarkRed, bcMagenta, bcOlive,
    bcSilver, bcGray, bcBlue, bcGreen, bcAqua, bcRed, bcPink, bcYellow, bcWhite
  );

  { TTUIColor }

  TTUIColor = record
  public
    constructor Create(const ABasic: TTUIBasicColor);
    constructor Create(const AStandard: Byte);
    constructor Create(const ARed, AGreen, ABlue: Byte);

    function IsTransparent: Boolean; inline;

    function AsEscapeSequence(const ABackground: Boolean = False): UnicodeString;

    function Lighter(const APercent: Integer): TTUIColor;
    function Darker(const APercent: Integer): TTUIColor;
    function AutoLight(const APercent: Integer): TTUIColor;
    function IsDark: Boolean;
  public
  case Level: TTopazConsoleColorLevel of
    cclNone: (Transparent: Boolean);
    ccl16: (Basic: TTUIBasicColor);
    ccl256: (Standard: Byte);
    cclTrueColor: (Red, Green, Blue: Byte);
  end;
  { TTUITheme }

  TTUITheme = record
  public
    ScreenBackground: TTUIColor;
    WindowBackground: TTUIColor;
    WindowBorder: TTUIColor;
    WindowShadow: TTUIColor;
    WindowForeground: TTUIColor;
    ActiveTitleBackground: TTUIColor;
    InactiveTitleBackground: TTUIColor;
    TitleForeground: TTUIColor;
    CloseButtonBackground: TTUIColor;
    ScrollbarTrack: TTUIColor;
    ScrollbarThumb: TTUIColor;
    MenuBackground: TTUIColor;
    MenuForeground: TTUIColor;
    MenuSelectedBackground: TTUIColor;
    MenuDisabledForeground: TTUIColor;
    Accent: TTUIColor;
    SyntaxKeyword: TTUIColor;
    SyntaxString: TTUIColor;
    SyntaxNumber: TTUIColor;
    SyntaxComment: TTUIColor;
    LineNumberForeground: TTUIColor;
  end;

  TTUIThemeKind = (
    ttkLight, ttkDark, ttkDracula, ttkNord, ttkSolarizedLight,
    ttkSolarizedDark, ttkMonokai, ttkGruvboxLight, ttkGruvboxDark,
    ttkTokyoNight, ttkCatppuccinMocha, ttkGitHubLight, ttkGitHubDark,
    ttkOcean, ttkForest, ttkOneDark, ttkOneLight, ttkCobalt,
    ttkAyuDark, ttkAyuLight, ttkMaterial, ttkEverforest,
    ttkSynthwave, ttkNightOwl, ttkHighContrast
  );

const
  tclNone: TTUIColor = (Level: cclNone; Transparent: False);
  tclTransparent: TTUIColor = (Level: cclNone; Transparent: True);

type

  TTUIPixelTextStyle = (
    ptsBold, ptsItalic, ptsFaint,
    ptsUnderline, ptsStrikethrough, ptsOverline,
    ptsBlink, ptsHidden
  );

  TTUIPixelTextStyles = set of TTUIPixelTextStyle;

  { TTUIPixelTextStyleHelper }

  TTUIPixelTextStyleHelper = type helper for TTUIPixelTextStyle
  public
    function AsEscapeSequence: UnicodeString;
  end;

  { TTUIPixelTextStylesHelper }

  TTUIPixelTextStylesHelper = type helper for TTUIPixelTextStyles
  public
    function AsEscapeSequence: UnicodeString;
  end;

  { TTUIPixel }

  TTUIPixel = record
  public
    Code: UnicodeChar;
    TextStyles: TTUIPixelTextStyles;
    Foreground: TTUIColor;
    Background: TTUIColor;
  public
    constructor Create(ACode: UnicodeChar; ATextStyles: TTUIPixelTextStyles;
      AForeground, ABackground: TTUIColor);

    function AsEscapeSequence: UnicodeString;
  end;

  TTUIPixels = array of TTUIPixel;
  PTUIPixel = ^TTUIPixel;

const
  TUIEmptyPixel: TTUIPixel = (
    Code: ' '; TextStyles: [];
    Foreground: (Level: cclNone; Transparent: False);
    Background: (Level: cclNone; Transparent: False)
  );

type

  TTUILineType = (
    ltSimple,
    ltSingle, ltSingleRounded, ltSingleHeavy,
    ltDashed, ltDashedHeavy,
    ltDouble
  );

  TTUILinePosition = (
    lpTopLeft, lpTop, lpTopRight, lpRight, lpBottomRight, lpBottom,
    lpBottomLeft, lpLeft
  );

  TTUISpecialSymbol = (
    ssEmpty, ssShadeLight, ssShadeMedium, ssShadeDark, ssFill,
    ssMenu, ssClose, ssMaximize, ssRestore,
    ssCheckboxOff, ssCheckboxOn, ssRadioOff, ssRadioOn,
    ssArrowLeft, ssArrowTop, ssArrowRight, ssArrowBottom,
    ssMoreArrow,
    ssMenuSeparatorLeft, ssMenuSeparatorRight, ssMenuMoreLine,
    ssTabLine, ssTabSide, ssTabBaseRight, ssTabBaseLeft,
    ssTabScrollLeft, ssTabScrollRight, ssTabClose,
    ssTabTopLeft, ssTabTopRight, ssTabAdd
  );

const
  TUILineCodes: array[TTUILineType, TTUILinePosition] of UnicodeChar = (
    ('+', '-', '+', '|', '+', '-', '+', '|'), // ltSimple
    (#$250C, #$2500, #$2510, #$2502, #$2518, #$2500, #$2514, #$2502), // ltSingle
    (#$256D, #$2500, #$256E, #$2502, #$256F, #$2500, #$2570, #$2502), // ltSingleRounded
    (#$250F, #$2501, #$2513, #$2503, #$251B, #$2501, #$2517, #$2503), // ltSingleHeavy
    (#$250C, #$2504, #$2510, #$2506, #$2518, #$2504, #$2514, #$2506), // ltDashed
    (#$250F, #$2505, #$2513, #$2507, #$251B, #$2505, #$2517, #$2507), // ltDashedHeavy
    (#$2554, #$2550, #$2557, #$2551, #$255D, #$2550, #$255A, #$2551)  // ltDouble
  );
  TUISpecialSymbols: array[TTUISpecialSymbol] of UnicodeChar = (
    #$0020, #$2591, #$2592, #$2593, #$2588,
    #$2261, #$22A0, #$229E, #$22A1,
    #$2610, #$2611, #$25CB, #$25CF,
    #$23F4, #$23F6, #$23F5, #$23F7,
    #$21F2,
    #$255F, #$2562, #$254D,
    #$2500, #$2502, #$2518, #$2514,
    #$25C4, #$25BA, #$00D7,
    #$250C, #$2510, '+'
  );

type

  TTUISurface = class;

  TTUISurfaceTextAlignment = (staLeft, staCenter, staRight);
  TTUISurfaceTextLayout = (stlTop, stlCenter, stlBottom);

  TTUISurfacePaintProc = procedure (constref ASurface: TTUISurface) of object;

  { TTUISurface }

  TTUISurface = class
  private
    FChangedBounds: TRect;
    FPreviousContent: TTUIPixels;
    FPreviousWidth, FPreviousHeight: LongInt;
    FPreviousContentValid: Boolean;
  public
    Bounds: TRect;
    Content: TTUIPixels;
  public
    constructor Create;

    procedure Resize(const AWidth, AHeight: LongInt);
    procedure Origin(const ALeft, ATop: LongInt);
    procedure Offset(const ALeft, ATop: LongInt);
    function ClipRect: TRect; inline;
    procedure Flush;

    procedure UpdateFrame(APaintProc: TTUISurfacePaintProc;
      const ATerminal: TTUITerminal);

    procedure UpdatePixel(const AX, AY: LongInt; const APixel: TTUIPixel); inline;
    procedure DrawTo(constref ASurface: TTUISurface);

    procedure Clear; inline;
    procedure FillRect(ARect: TRect; APixel: TTUIPixel);
    procedure StrokeRect(ARect: TRect; APixel: TTUIPixel;
      ALineType: TTUILineType); inline;
    procedure Rectangle(ARect: TRect; AFill, ABorder: TTUIPixel;
      ALineType: TTUILineType); inline;
    procedure Line(AFrom, ATo: TPoint; APixel: TTUIPixel);
    procedure Shadow(AOfRect: TRect; AColor: TTUIColor);

    procedure WriteText(const AText: UnicodeString; ARect: TRect; APixel: TTUIPixel;
      ATextAlignment: TTUISurfaceTextAlignment = staLeft;
      ATextLayout: TTUISurfaceTextLayout = stlTop; AUseEllipsis: Boolean = True;
      AParseAmpersands: Boolean = True);
  end;

  TTUITerminalEventKind = (
    teNone,
    teKeyPressed, teShiftStateChanged,
    teMouseDown, teMouseUp, teMouseMove, teMouseWheel, teMouseDblClick,
    teResized,
    teInvalidate, teClosed
  );

  TTUITerminalMouseWheel = (mwUp, mwDown, mwLeft, mwRight);
  TTUITerminalMouseWheels = set of TTUITerminalMouseWheel;
  TTUITerminalMouseButton = (mbLeft, mbRight, mbMiddle, mbExtra1, mbExtra2);
  TTUITerminalMouseButtons = set of TTUITerminalMouseButton;
  TTUITerminalInputParseState = (tipsNormal, tipsEscape, tipsCSI);

  { TTUIEvent }

  TTUIEvent = packed record
  public
    case Kind: TTUITerminalEventKind of
      teNone, teClosed: ();
      teKeyPressed, teShiftStateChanged:
        (Key: UnicodeChar; ShiftState: TShiftState);
      teMouseDown, teMouseUp, teMouseMove, teMouseWheel, teMouseDblClick:
        (MousePosition: TPoint; MouseButton: TTUITerminalMouseButtons;
        MouseWheel: TTUITerminalMouseWheels);
      teResized: (Width, Height: Integer);
  end;

  TTUIComponentState = (
    csActive, csHovered, csPressed
  );
  TTUIComponentStates = set of TTUIComponentState;

  TTUILayoutAlignment = (tlaNone, tlaTop, tlaBottom, tlaLeft, tlaRight,
    tlaClient);
  TTUILayoutAnchor = (tlaAnchorLeft, tlaAnchorTop, tlaAnchorRight,
    tlaAnchorBottom);
  TTUILayoutAnchors = set of TTUILayoutAnchor;

  TTUIComponent = class;
  TTUIComponents = array of TTUIComponent;
  TTUITreeNode = class;
  TTUITreeView = class;
  TTUIWindow = class;
  TTUIWindowManager = class;
  TTUIMenu = class;

  TTUIDockSide = (tdLeft, tdRight, tdTop, tdBottom);

  { TTUIComponent }

  TTUIComponent = class
  private
    FBounds: TRect;
    FChildren: TTUIComponents;
    FHandlesExternalEvents: Boolean;
    FParent: TTUIComponent;
    FAlignment: TTUILayoutAlignment;
    FAnchors: TTUILayoutAnchors;
    FLayoutBounds: TRect;
    FLayoutBaseParentWidth, FLayoutBaseParentHeight: Integer;
    FLayoutParentWidth, FLayoutParentHeight: Integer;
    FLayoutInitialized: Boolean;
    FStates: TTUIComponentStates;
    FVisible: Boolean;

    procedure SetBounds(const AValue: TRect);
    procedure SetAlignment(AValue: TTUILayoutAlignment);
    procedure SetAnchors(AValue: TTUILayoutAnchors);
    procedure SetStates(AValue: TTUIComponentStates);
    procedure SetVisible(AValue: Boolean);
    procedure SetLayoutParentSize(AWidth, AHeight: Integer;
      AResetBase: Boolean);
    procedure ApplyLayout(AParentWidth, AParentHeight: Integer);
  protected
    FTerminal: TTUITerminal;
  public
    constructor Create(const ATerminal: TTUITerminal); virtual;

    procedure Draw(constref ASurface: TTUISurface); virtual;
    function ProcessEvent(var AEvent: TTUIEvent): Boolean; virtual;
    procedure Invalidate;
    procedure Refresh;
    function MouseInside: Boolean;

    procedure Paint(constref ASurface: TTUISurface); virtual;
    procedure Close; virtual;
    procedure KeyPress(AKey: UnicodeChar; AShiftState: TShiftState); virtual;
    procedure ShiftStateChange(AKey: UnicodeChar; AShiftState: TShiftState); virtual;
    procedure MouseDown(AMousePosition: TPoint;
      AMouseButton: TTUITerminalMouseButtons;
      AMouseWheel: TTUITerminalMouseWheels); virtual;
    procedure MouseUp(AMousePosition: TPoint;
      AMouseButton: TTUITerminalMouseButtons;
      AMouseWheel: TTUITerminalMouseWheels); virtual;
    procedure MouseMove(AMousePosition: TPoint;
      AMouseButton: TTUITerminalMouseButtons;
      AMouseWheel: TTUITerminalMouseWheels); virtual;
    procedure MouseWheel(AMousePosition: TPoint;
      AMouseButton: TTUITerminalMouseButtons;
      AMouseWheel: TTUITerminalMouseWheels); virtual;
    procedure MouseDblClick(AMousePosition: TPoint;
      AMouseButton: TTUITerminalMouseButtons;
      AMouseWheel: TTUITerminalMouseWheels); virtual;
    procedure Resize(AWidth, AHeight: Integer); virtual;

    property Children: TTUIComponents read FChildren;
    property Parent: TTUIComponent read FParent;
    property Visible: Boolean read FVisible write SetVisible;
    property Bounds: TRect read FBounds write SetBounds;
    property Align: TTUILayoutAlignment read FAlignment write SetAlignment;
    property Anchors: TTUILayoutAnchors read FAnchors write SetAnchors;
    property States: TTUIComponentStates read FStates write SetStates;
    property HandlesExternalEvents: Boolean read FHandlesExternalEvents write FHandlesExternalEvents;
  end;

  TTUIContainer = class(TTUIComponent)
  public
    destructor Destroy; override;
    procedure AddControl(AControl: TTUIComponent);
  end;

  TTUIControlClickEvent = procedure(Sender: TObject) of object;
  TTUIBreadcrumbNavigateEvent = procedure(Sender: TObject;
    const APath: UnicodeString) of object;
  TTUIStringArray = array of UnicodeString;
  TTUIColorArray = array of TTUIColor;
  TTUIPixelTextStylesArray = array of TTUIPixelTextStyles;
  TTUISizeIntArray = array of SizeInt;
  TTUITreeNodes = array of TTUITreeNode;

  { TTUIControl }

  TTUIControl = class(TTUIComponent)
  private
    FEnabled: Boolean;
    FFocused: Boolean;
    FMousePressed: Boolean;
    FBorderVisible: Boolean;
    FOnClick: TTUIControlClickEvent;

    procedure SetBorderVisible(AValue: Boolean);
    procedure SetEnabled(AValue: Boolean);
    procedure SetFocused(AValue: Boolean);
    procedure ClearChildFocus;
  protected
    function ProcessChildrenEvent(var AEvent: TTUIEvent): Boolean; virtual;
    procedure Activate; virtual;
    procedure HandleKey(AKey: UnicodeChar; AShiftState: TShiftState); virtual;
    function IsHandledKey(AKey: UnicodeChar): Boolean; virtual;
    procedure DrawFrame(constref ASurface: TTUISurface;
      ABackground, AForeground: TTUIColor; ALineType: TTUILineType = ltSingle);
    function TextPixel: TTUIPixel;
  public
    constructor Create(const ATerminal: TTUITerminal); override;
    destructor Destroy; override;

    function ProcessEvent(var AEvent: TTUIEvent): Boolean; override;

    property Enabled: Boolean read FEnabled write SetEnabled;
    property Focused: Boolean read FFocused write SetFocused;
    property BorderVisible: Boolean read FBorderVisible write SetBorderVisible;
    property OnClick: TTUIControlClickEvent read FOnClick write FOnClick;
  end;

  { TTUILabel }

  TTUILabel = class(TTUIControl)
  private
    FCaption: UnicodeString;
    FTextAlignment: TTUISurfaceTextAlignment;

    procedure SetCaption(const AValue: UnicodeString);
    procedure SetTextAlignment(AValue: TTUISurfaceTextAlignment);
  public
    constructor Create(const ATerminal: TTUITerminal;
      const ACaption: UnicodeString = ''); reintroduce;

    procedure Paint(constref ASurface: TTUISurface); override;

    property Caption: UnicodeString read FCaption write SetCaption;
    property Alignment: TTUISurfaceTextAlignment read FTextAlignment write SetTextAlignment;
  end;

  { TTUIBreadcrumb }

  TTUIBreadcrumb = class(TTUIControl)
  private
    FPath: UnicodeString;
    FSegmentPaths: TTUIStringArray;
    FSegmentNames: TTUIStringArray;
    FSegmentLeft: TTUISizeIntArray;
    FSegmentRight: TTUISizeIntArray;
    FSeparatorLeft: TTUISizeIntArray;
    FSeparatorRight: TTUISizeIntArray;
    FHoveredSegment: SizeInt;
    FHoveredSeparator: SizeInt;
    FOnNavigate: TTUIBreadcrumbNavigateEvent;
    FPopupMenu: TTUIMenu;
    procedure SetPath(const AValue: UnicodeString);
    procedure AddSegment(const AName, APath: UnicodeString);
    function SegmentAt(const APosition: TPoint): SizeInt;
    function SeparatorAt(const APosition: TPoint): SizeInt;
    procedure OpenSeparatorMenu(AIndex: SizeInt);
  public
    destructor Destroy; override;
    procedure Paint(constref ASurface: TTUISurface); override;
    function ProcessEvent(var AEvent: TTUIEvent): Boolean; override;
    constructor Create(const ATerminal: TTUITerminal); reintroduce;

    property Path: UnicodeString read FPath write SetPath;
    property OnNavigate: TTUIBreadcrumbNavigateEvent read FOnNavigate
      write FOnNavigate;
  end;

  { TTUIButton }

  TTUIButton = class(TTUIControl)
  private
    FCaption: UnicodeString;
    procedure SetCaption(const AValue: UnicodeString);
  protected
    procedure HandleKey(AKey: UnicodeChar; AShiftState: TShiftState); override;
    function IsHandledKey(AKey: UnicodeChar): Boolean; override;
  public
    constructor Create(const ATerminal: TTUITerminal;
      const ACaption: UnicodeString = 'Button'); reintroduce;

    procedure Paint(constref ASurface: TTUISurface); override;

    property Caption: UnicodeString read FCaption write SetCaption;
  end;

  { TTUITextBox }

  TTUITextBox = class(TTUIControl)
  private
    FText: UnicodeString;
    FCaret: SizeInt;
    FSelectionStart: SizeInt;
    FSelectionActive: Boolean;
    FSelectingMouse: Boolean;

    function GetSelectedText: UnicodeString;
    function HasSelection: Boolean;
    procedure DeleteSelection;
    procedure SetText(const AValue: UnicodeString);
  protected
    procedure HandleKey(AKey: UnicodeChar; AShiftState: TShiftState); override;
    function IsHandledKey(AKey: UnicodeChar): Boolean; override;
  public
    constructor Create(const ATerminal: TTUITerminal;
      const AText: UnicodeString = ''); reintroduce;

    function ProcessEvent(var AEvent: TTUIEvent): Boolean; override;
    procedure Paint(constref ASurface: TTUISurface); override;
    procedure SelectAll;
    procedure CopySelection;
    procedure CutSelection;
    procedure DeleteSelectedText;
    procedure PasteText(const AText: UnicodeString);
    function CanCut: Boolean;
    function CanCopy: Boolean;
    function CanPaste: Boolean;
    function CanSelectAll: Boolean;

    property Text: UnicodeString read FText write SetText;
    property SelectedText: UnicodeString read GetSelectedText;
  end;

  { TTUIMemo }

  TTUIMemo = class(TTUIControl)
  private
    FLines: TTUIStringArray;
    FLineForegrounds: TTUIColorArray;
    FLineTextStyles: TTUIPixelTextStylesArray;
    FCaretX, FCaretY: SizeInt;
    FScrollOffset: SizeInt;
    FHorizontalOffset: SizeInt;
    FScrollBarDragOffset: SizeInt;
    FDraggingVerticalScrollBar, FDraggingHorizontalScrollBar: Boolean;
    FSelectionX, FSelectionY: SizeInt;
    FSelectionActive, FSelectingMouse: Boolean;
    FFileName: UnicodeString;
    FModified: Boolean;
    FReadOnly: Boolean;

    function GetLine(AIndex: SizeInt): UnicodeString;
    procedure SetLine(AIndex: SizeInt; const AValue: UnicodeString);
    function GetLineCount: SizeInt;
    procedure ResetLineFormatting;
    function GetSelectedText: UnicodeString;
    function GetText: UnicodeString;
    procedure SetText(const AValue: UnicodeString);
    procedure SetFileName(const AValue: UnicodeString);
    function GetMaxLineLength: SizeInt;
    procedure GetScrollBarState(out AVertical, AHorizontal: Boolean);
    function GetVisibleRows: SizeInt;
    function GetVisibleColumns: SizeInt;
    function GetVerticalScrollRange: SizeInt;
    function GetHorizontalScrollRange: SizeInt;
    function GetVerticalScrollTrackLength: SizeInt;
    function GetHorizontalScrollTrackLength: SizeInt;
    function GetHorizontalScrollTrackStart: SizeInt;
    function HasVerticalScrollBar: Boolean;
    function HasHorizontalScrollBar: Boolean;
    procedure UpdateScrollBars(const APosition: TPoint);
  protected
    procedure HandleKey(AKey: UnicodeChar; AShiftState: TShiftState); override;
    function IsHandledKey(AKey: UnicodeChar): Boolean; override;
    procedure SetCaretFromMouse(const APosition: TPoint); virtual;
    procedure ClearSelection;
    procedure DeleteSelection;
    function IsSelectedPosition(AX, AY: SizeInt): Boolean;
    function HasSelection: Boolean;
  public
    constructor Create(const ATerminal: TTUITerminal); reintroduce;

    function ProcessEvent(var AEvent: TTUIEvent): Boolean; override;
    procedure Paint(constref ASurface: TTUISurface); override;
    procedure AddLine(const ALine: UnicodeString);
    procedure AddFormattedLine(const ALine: UnicodeString;
      AForeground: TTUIColor; ATextStyles: TTUIPixelTextStyles = []);
    procedure ScrollToLine(ALine: SizeInt);
    procedure ScrollToBottom;
    procedure SelectAll;
    procedure CopySelection;
    procedure CutSelection;
    procedure DeleteSelectedText;
    procedure PasteText(const AText: UnicodeString);
    procedure LoadFromFile(const AFileName: UnicodeString);
    procedure SaveToFile(const AFileName: UnicodeString);
    procedure NewDocument;
    function CanCut: Boolean;
    function CanCopy: Boolean;
    function CanPaste: Boolean;
    function CanSelectAll: Boolean;

    property Lines[AIndex: SizeInt]: UnicodeString read GetLine write SetLine;
    property LineCount: SizeInt read GetLineCount;
    property OutputWidth: SizeInt read GetVisibleColumns;
    property CaretLine: SizeInt read FCaretY;
    property SelectedText: UnicodeString read GetSelectedText;
    property Text: UnicodeString read GetText write SetText;
    property FileName: UnicodeString read FFileName write SetFileName;
    property Modified: Boolean read FModified;
    property ReadOnly: Boolean read FReadOnly write FReadOnly;
  end;

  TTUIMultiLineTextBox = TTUIMemo;

  TTUISourceCodeEditorContextMenuEvent = procedure(Sender: TObject;
    const APosition: TPoint) of object;

  { TTUISourceCodeEditor }

  TTUISourceCodeEditor = class(TTUIMemo)
  private
    FShowLineNumbers: Boolean;
    FShowSyntaxHighlighting: Boolean;
    FShowStatusBar: Boolean;
    FHorizontalScrollBarDragOffset: SizeInt;
    FOnContextMenu: TTUISourceCodeEditorContextMenuEvent;

    procedure SetShowLineNumbers(AValue: Boolean);
    procedure SetShowSyntaxHighlighting(AValue: Boolean);
    procedure SetShowStatusBar(AValue: Boolean);
    function GetMaxLineLength: SizeInt;
    procedure GetScrollBarState(out AVertical, AHorizontal: Boolean);
    function GetCodeWidth: SizeInt;
    function GetVisibleEditorRows: SizeInt;
    function GetEditorTop: SizeInt;
    function GetHorizontalScrollTrackStart: SizeInt;
    function GetHorizontalScrollTrackLength: SizeInt;
    function GetVerticalScrollTrackLength: SizeInt;
    function HasVerticalScrollBar: Boolean;
    function HasHorizontalScrollBar: Boolean;
    function GetVerticalScrollRange: SizeInt;
    function GetHorizontalScrollRange: SizeInt;
    procedure UpdateScrollBars(const APosition: TPoint);
  protected
    procedure HandleKey(AKey: UnicodeChar; AShiftState: TShiftState); override;
    function IsHandledKey(AKey: UnicodeChar): Boolean; override;
    procedure SetCaretFromMouse(const APosition: TPoint); override;
  public
    constructor Create(const ATerminal: TTUITerminal); reintroduce;

    function ProcessEvent(var AEvent: TTUIEvent): Boolean; override;
    procedure Paint(constref ASurface: TTUISurface); override;
    function FindNext(const AText: UnicodeString): Boolean;
    procedure ReplaceAll(const AFindText, AReplaceText: UnicodeString);
    procedure IndentSelection;
    procedure OutdentSelection;

    property ShowLineNumbers: Boolean read FShowLineNumbers write SetShowLineNumbers;
    property ShowSyntaxHighlighting: Boolean read FShowSyntaxHighlighting
      write SetShowSyntaxHighlighting;
    property ShowStatusBar: Boolean read FShowStatusBar write SetShowStatusBar;
    property OnContextMenu: TTUISourceCodeEditorContextMenuEvent
      read FOnContextMenu write FOnContextMenu;
  end;

  TTUITabInfo = record
    Caption: UnicodeString;
    Page: TTUIComponent;
  end;
  TTUITabInfos = array of TTUITabInfo;
  TTUITabCloseEvent = procedure(ASender: TObject; AIndex: SizeInt;
    var ACanClose: Boolean) of object;
  TTUITabPart = (tpNone, tpTab, tpClose, tpScrollLeft, tpScrollRight, tpAdd);

  { TTUITabControl }

  TTUITabControl = class(TTUIControl)
  private
    FTabs: TTUITabInfos;
    FActiveIndex: SizeInt;
    FFirstTab: SizeInt;
    FClosableTabs: Boolean;
    FOnTabClose: TTUITabCloseEvent;
    FShowAddButton: Boolean;
    FOnAddTab: TNotifyEvent;
    FHoverPart: TTUITabPart;
    FHoverTab: SizeInt;

    function AddButtonWidth: Integer;
    function AddButtonLeft: Integer;
    function HitTest(const APosition: TPoint; out ATab: SizeInt): TTUITabPart;
    procedure UpdateHover(const APosition: TPoint; AInside: Boolean);
    procedure SetShowAddButton(AValue: Boolean);
    function TabWidthOf(AIndex: SizeInt): Integer;
    procedure SetClosableTabs(AValue: Boolean);
    function TabsWidth: Integer;
    function TabsOverflow: Boolean;
    function TabAreaLeft: Integer;
    function TabAreaRight: Integer;
    procedure ScrollTabs(ADelta: SizeInt);
    procedure EnsureActiveVisible;
    function GetTabCaption(AIndex: SizeInt): UnicodeString;
    function GetTabCount: SizeInt;
    function GetActivePage: TTUIComponent;
    function GetTabAt(AX: Integer): SizeInt;
    procedure SetActiveIndex(AValue: SizeInt);
    procedure LayoutPages;
  protected
    function ProcessChildrenEvent(var AEvent: TTUIEvent): Boolean; override;
    procedure Activate; override;
    procedure HandleKey(AKey: UnicodeChar; AShiftState: TShiftState); override;
    function IsHandledKey(AKey: UnicodeChar): Boolean; override;
  public
    constructor Create(const ATerminal: TTUITerminal); override;
    destructor Destroy; override;

    function ProcessEvent(var AEvent: TTUIEvent): Boolean; override;
    function AddTab(const ACaption: UnicodeString;
      APage: TTUIComponent): SizeInt;
    procedure SetTabCaption(AIndex: SizeInt; const ACaption: UnicodeString);
    procedure RemoveTab(AIndex: SizeInt);
    procedure Paint(constref ASurface: TTUISurface); override;
    procedure Resize(AWidth, AHeight: Integer); override;

    property TabCount: SizeInt read GetTabCount;
    property Tabs[AIndex: SizeInt]: UnicodeString read GetTabCaption;
    property ActiveIndex: SizeInt read FActiveIndex write SetActiveIndex;
    property ActivePage: TTUIComponent read GetActivePage;
    property ClosableTabs: Boolean read FClosableTabs write SetClosableTabs;
    property OnTabClose: TTUITabCloseEvent read FOnTabClose write FOnTabClose;
    property ShowAddButton: Boolean read FShowAddButton write SetShowAddButton;
    property OnAddTab: TNotifyEvent read FOnAddTab write FOnAddTab;
  end;

  { TTUIMultiScriptEditor }

  TTUIMultiScriptEditor = class(TTUITabControl)
  private
    function GetScript(AIndex: SizeInt): TTUISourceCodeEditor;
    function GetActiveEditor: TTUISourceCodeEditor;
    function GetScriptSource(AIndex: SizeInt): UnicodeString;
  public
    function AddScript(const AName: UnicodeString;
      const ASource: UnicodeString = ''): TTUISourceCodeEditor;
    procedure RemoveScript(AIndex: SizeInt);

    property Scripts[AIndex: SizeInt]: TTUISourceCodeEditor read GetScript;
    property ActiveEditor: TTUISourceCodeEditor read GetActiveEditor;
    property ScriptSources[AIndex: SizeInt]: UnicodeString read GetScriptSource;
  end;

  { TTUIListView }

  TTUIListView = class(TTUIControl)
  private
    FItems: TTUIStringArray;
    FGroupHeaders: array of Boolean;
    FSelectedIndex: SizeInt;
    FScrollOffset: SizeInt;
    FHoveredIndex: SizeInt;
    FHorizontalOffset: SizeInt;
    FVerticalScrollBarDragOffset: SizeInt;
    FHorizontalScrollBarDragOffset: SizeInt;
    FDraggingVerticalScrollBar: Boolean;
    FDraggingHorizontalScrollBar: Boolean;

    function GetItem(AIndex: SizeInt): UnicodeString;
    function GetCount: SizeInt;
    function GetMaxItemWidth: SizeInt;
    function IsGroupHeader(AIndex: SizeInt): Boolean;
    function FindSelectableIndex(AStart, ADelta: SizeInt): SizeInt;
    procedure SetSelectedIndex(AValue: SizeInt);
  protected
    procedure HandleKey(AKey: UnicodeChar; AShiftState: TShiftState); override;
    function IsHandledKey(AKey: UnicodeChar): Boolean; override;
  public
    constructor Create(const ATerminal: TTUITerminal); reintroduce;

    function ProcessEvent(var AEvent: TTUIEvent): Boolean; override;
    procedure Paint(constref ASurface: TTUISurface); override;
    procedure AddItem(const AItem: UnicodeString);
    procedure AddGroupHeader(const ACaption: UnicodeString);
    procedure Clear;
    function ItemIndexAt(const APosition: TPoint): SizeInt;
    procedure UpdateHoverAt(const APosition: TPoint);

    property Items[AIndex: SizeInt]: UnicodeString read GetItem; default;
    property Count: SizeInt read GetCount;
    property SelectedIndex: SizeInt read FSelectedIndex write SetSelectedIndex;
  end;

  { TTUITreeNode }

  TTUITreeNode = class
  private
    FText: UnicodeString;
    FExpanded: Boolean;
    FHasChildren: Boolean;
    FChildren: TTUITreeNodes;
    FOnChange: TNotifyEvent;

    procedure SetText(const AValue: UnicodeString);
    procedure SetExpanded(AValue: Boolean);
    procedure SetHasChildren(AValue: Boolean);
  public
    constructor Create(const AText: UnicodeString);
    destructor Destroy; override;

    function Add(const AText: UnicodeString): TTUITreeNode;

    property Text: UnicodeString read FText write SetText;
    property Expanded: Boolean read FExpanded write SetExpanded;
    property HasChildren: Boolean read FHasChildren write SetHasChildren;
    property Children: TTUITreeNodes read FChildren;
  end;

  { TTUITreeView }

  TTUITreeView = class(TTUIControl)
  private
    FRoots: array of TTUITreeNode;
    FSelectedNode: TTUITreeNode;
    FHoveredNode: TTUITreeNode;
    FScrollOffset: SizeInt;
    FHorizontalOffset: SizeInt;
    FVerticalScrollBarDragOffset: SizeInt;
    FHorizontalScrollBarDragOffset: SizeInt;
    FDraggingVerticalScrollBar: Boolean;
    FDraggingHorizontalScrollBar: Boolean;
    FOnExpand: TNotifyEvent;

    procedure DrawNode(constref ASurface: TTUISurface; ANode: TTUITreeNode;
      ADepth: SizeInt; var ARow: SizeInt; AHoveredNode: TTUITreeNode;
      AVisibleRows, AVisibleColumns, ABorderInset: SizeInt);
    procedure FindVisibleNode(ANode: TTUITreeNode; var ARow: SizeInt;
      ATargetRow: SizeInt; var AFound: TTUITreeNode);
    procedure FindNodeRow(ANode: TTUITreeNode; var ARow: SizeInt;
      ATarget: TTUITreeNode; var AFoundRow: SizeInt);
    function FindNodeDepth(ANode, ATarget: TTUITreeNode;
      ADepth: SizeInt): SizeInt;
    function CountVisibleNodes(ANode: TTUITreeNode): SizeInt;
    function MaxNodeWidth(ANode: TTUITreeNode; ADepth: SizeInt): SizeInt;
    procedure GetScrollBarState(out AVertical, AHorizontal: Boolean);
    function GetVisibleRows: SizeInt;
    function GetVisibleColumns: SizeInt;
    function NodeAtPosition(const APosition: TPoint): TTUITreeNode;
    procedure SetNodeExpanded(ANode: TTUITreeNode; AExpanded: Boolean);
    procedure NodeChanged(Sender: TObject);
  protected
    procedure HandleKey(AKey: UnicodeChar; AShiftState: TShiftState); override;
    function IsHandledKey(AKey: UnicodeChar): Boolean; override;
  public
    constructor Create(const ATerminal: TTUITerminal); reintroduce;
    destructor Destroy; override;

    function ProcessEvent(var AEvent: TTUIEvent): Boolean; override;
    procedure Paint(constref ASurface: TTUISurface); override;
    function AddRoot(const AText: UnicodeString): TTUITreeNode;
    procedure SelectNode(ANode: TTUITreeNode);
    procedure UpdateHoverAt(const APosition: TPoint);
    property OnExpand: TNotifyEvent read FOnExpand write FOnExpand;
    property SelectedNode: TTUITreeNode read FSelectedNode;
  end;

  TTUIComboChangeEvent = procedure(Sender: TObject) of object;

  { TTUIComboBox }

  TTUIComboBox = class(TTUIControl)
  private
    FItems: TTUIStringArray;
    FSelectedIndex: SizeInt;
    FDropMenu: TTUIMenu;
    FOnChange: TTUIComboChangeEvent;

    function GetItem(AIndex: SizeInt): UnicodeString;
    function GetCount: SizeInt;
    function GetExpanded: Boolean;
    procedure SetSelectedIndex(AValue: SizeInt);
  protected
    procedure Activate; override;
    procedure HandleKey(AKey: UnicodeChar; AShiftState: TShiftState); override;
    function IsHandledKey(AKey: UnicodeChar): Boolean; override;
  public
    constructor Create(const ATerminal: TTUITerminal); reintroduce;
    destructor Destroy; override;

    function ProcessEvent(var AEvent: TTUIEvent): Boolean; override;
    procedure Paint(constref ASurface: TTUISurface); override;
    procedure AddItem(const AItem: UnicodeString);
    procedure CloseDropDown;

    property Items[AIndex: SizeInt]: UnicodeString read GetItem; default;
    property Count: SizeInt read GetCount;
    property SelectedIndex: SizeInt read FSelectedIndex write SetSelectedIndex;
    property Expanded: Boolean read GetExpanded;
    property OnChange: TTUIComboChangeEvent read FOnChange write FOnChange;
  end;

  { TTUICheckBox }

  TTUICheckBox = class(TTUIControl)
  private
    FCaption: UnicodeString;
    FChecked: Boolean;

    procedure SetCaption(const AValue: UnicodeString);
    procedure SetChecked(AValue: Boolean);
  protected
    procedure Activate; override;
    procedure HandleKey(AKey: UnicodeChar; AShiftState: TShiftState); override;
    function IsHandledKey(AKey: UnicodeChar): Boolean; override;
  public
    constructor Create(const ATerminal: TTUITerminal;
      const ACaption: UnicodeString = ''); reintroduce;

    procedure Paint(constref ASurface: TTUISurface); override;

    property Caption: UnicodeString read FCaption write SetCaption;
    property Checked: Boolean read FChecked write SetChecked;
  end;

  { TTUIRadioButton }

  TTUIRadioButton = class(TTUIControl)
  private
    FCaption: UnicodeString;
    FChecked: Boolean;
    FGroupIndex: Integer;

    procedure SetCaption(const AValue: UnicodeString);
    procedure SetChecked(AValue: Boolean);
    procedure SetGroupIndex(AValue: Integer);
  protected
    procedure Activate; override;
    procedure HandleKey(AKey: UnicodeChar; AShiftState: TShiftState); override;
    function IsHandledKey(AKey: UnicodeChar): Boolean; override;
  public
    constructor Create(const ATerminal: TTUITerminal;
      const ACaption: UnicodeString = ''; AGroupIndex: Integer = 0); reintroduce;

    procedure Paint(constref ASurface: TTUISurface); override;

    property Caption: UnicodeString read FCaption write SetCaption;
    property Checked: Boolean read FChecked write SetChecked;
    property GroupIndex: Integer read FGroupIndex write SetGroupIndex;
  end;

  { TTUIToolBar }

  TTUIToolBar = class(TTUIControl)
  public
    constructor Create(const ATerminal: TTUITerminal); reintroduce;
    destructor Destroy; override;

    function AddButton(const ACaption: UnicodeString;
      AOnClick: TTUIControlClickEvent = nil): TTUIButton;
    procedure UpdateLayout;
    procedure Paint(constref ASurface: TTUISurface); override;
    procedure Resize(AWidth, AHeight: Integer); override;
  end;

  TTUIActionList = class;
  TTUIActionExecuteEvent = function(AObject: TObject): Boolean;
  TTUIActionUpdateEvent = function(AObject: TObject): Boolean;

  { TTUIAction }

  TTUIAction = class
  private
    FCaption: UnicodeString;
    FChecked: Boolean;
    FEnabled: Boolean;
    FOnExecute: TTUIActionExecuteEvent;
    FOnUpdate: TTUIActionUpdateEvent;
    FShortcut: TShortCut;
    FVisible: Boolean;
    FName: UnicodeString;
    FTerminal: TTUITerminal;
    FActionList: TTUIActionList;

    function GetEnabled: Boolean;
    procedure SetName(const AValue: UnicodeString);
  public
    constructor Create(ACaption, AName: UnicodeString;
      AOnExecute: TTUIActionExecuteEvent = nil; AShortcut: TShortCut = 0;
      AOnUpdate: TTUIActionUpdateEvent = nil;
      AVisible: Boolean = True; AEnabled: Boolean = True;
      AChecked: Boolean = False); virtual;

    property Caption: UnicodeString read FCaption write FCaption;
    property Name: UnicodeString read FName write SetName;
    property OnExecute: TTUIActionExecuteEvent read FOnExecute write FOnExecute;
    property OnUpdate: TTUIActionUpdateEvent read FOnUpdate write FOnUpdate;
    property Shortcut: TShortCut read FShortcut write FShortcut;
    property Visible: Boolean read FVisible write FVisible;
    property Enabled: Boolean read GetEnabled write FEnabled;
    property Checked: Boolean read FChecked write FChecked;
  end;

  { TTUIActionList }

  TTUIActionList = class
  public type
    TActions = class(specialize TFPGObjectList<TTUIAction>);
  private type
    TNameIndexEntry = record
      Name: UnicodeString;
      Action: TTUIAction;
    end;
  private
    FList: TActions;
    FTerminal: TTUITerminal;
    FNameIndex: array of TNameIndexEntry;
    FNameIndexCount: SizeInt;

    procedure InsertNameIndex(AAction: TTUIAction);
    procedure RebuildNameIndex;
    procedure ResizeNameIndex(ANewSize: SizeInt);
  public
    constructor Create(ATerminal: TTUITerminal = nil);
    destructor Destroy; override;

    function AddAction(AValue: TTUIAction): TTUIAction;
    function FindAction(const AName: UnicodeString): TTUIAction;
  end;

  TTUIMainMenu = class;
  TTUIPopupMenusManager = class;

  { TTUIScreen }

  TTUIScreen = class(TTUIComponent)
  private
    FMainMenu: TTUIMainMenu;
    FPattern: TTUIPixel;
    FPopupMenusManager: TTUIPopupMenusManager;
    FWindowManager: TTUIWindowManager;

    procedure SetPattern(const AValue: TTUIPixel);
  public
    constructor Create(const ATerminal: TTUITerminal); override;
    destructor Destroy; override;

    procedure FitTerminalSize;
    procedure ApplyTerminalSize(AWidth, AHeight: Integer);

    function ProcessEvent(var AEvent: TTUIEvent): Boolean; override;

    procedure Paint(constref ASurface: TTUISurface); override;
    procedure Resize(AWidth, AHeight: Integer); override;

    property Visible: Boolean read FVisible;
    property Pattern: TTUIPixel read FPattern write SetPattern;
    property MainMenu: TTUIMainMenu read FMainMenu;
    property PopupMenusManager: TTUIPopupMenusManager read FPopupMenusManager;
    property Windows: TTUIWindowManager read FWindowManager;
  end;

  { TTUIWindow }

  TTUIWindow = class(TTUIComponent)
  private
    FTitle: UnicodeString;
    FMinimized: Boolean;
    FMaximized: Boolean;
    FDocked: Boolean;
    FCentered: Boolean;
    FHoveredTitleButton: Integer;
    FScrollable: Boolean;
    FScrollOffset: Integer;
    FScrollBarDragOffset: Integer;
    FResizable: Boolean;
    FMinWidth: SizeInt;
    FMinHeight: SizeInt;
    FClosable: Boolean;
    FShowBorderButtons: Boolean;
    FShowMinimizeButton: Boolean;
    FShowMaximizeButton: Boolean;
    FShowCloseButton: Boolean;
    FShowUndockButton: Boolean;
    FModal: Boolean;
    FClosed: Boolean;
    FRestoreBounds: TRect;
    FUndockBounds: TRect;
    FManager: TTUIWindowManager;
    FClientSurface: TTUISurface;

    procedure SetTitle(const AValue: UnicodeString);
    procedure SetMinimized(AValue: Boolean);
    procedure SetMaximized(AValue: Boolean);
    procedure SetCentered(AValue: Boolean);
    procedure SetShowBorderButtons(AValue: Boolean);
    function GetShowWindowStateButtons: Boolean;
    procedure SetShowWindowStateButtons(AValue: Boolean);
    procedure SetShowMinimizeButton(AValue: Boolean);
    procedure SetShowMaximizeButton(AValue: Boolean);
    procedure SetShowCloseButton(AValue: Boolean);
    procedure SetShowUndockButton(AValue: Boolean);
    procedure SetModal(AValue: Boolean);
    function GetTitleButtonBounds(AButton: Integer): TRect;
    procedure UpdateTitleButtonHover(const APosition: TPoint);
    function IsUndockButtonAt(const APosition: TPoint): Boolean;
    procedure Center;
    procedure SetScrollable(AValue: Boolean);
    procedure SetScrollOffset(AValue: Integer);
    function GetContentHeight: Integer;
    function GetScrollRange: Integer;
    function HasVerticalScrollbar: Boolean;
    procedure UpdateScrollBarDrag(const APosition: TPoint);
    procedure OffsetControls(AOffsetX, AOffsetY: Integer);
  protected
    procedure Paint(constref ASurface: TTUISurface); override;
    procedure MouseDown(AMousePosition: TPoint;
      AMouseButton: TTUITerminalMouseButtons;
      AMouseWheel: TTUITerminalMouseWheels); override;
    procedure MouseDblClick(AMousePosition: TPoint;
      AMouseButton: TTUITerminalMouseButtons;
      AMouseWheel: TTUITerminalMouseWheels); override;
    procedure MouseMove(AMousePosition: TPoint;
      AMouseButton: TTUITerminalMouseButtons;
      AMouseWheel: TTUITerminalMouseWheels); override;
    procedure MouseUp(AMousePosition: TPoint;
      AMouseButton: TTUITerminalMouseButtons;
      AMouseWheel: TTUITerminalMouseWheels); override;
    procedure MouseWheel(AMousePosition: TPoint;
      AMouseButton: TTUITerminalMouseButtons;
      AMouseWheel: TTUITerminalMouseWheels); override;
    procedure Resize(AWidth, AHeight: Integer); override;
  public
    constructor Create(const ATerminal: TTUITerminal;
      const ATitle: UnicodeString = 'Window'); reintroduce; virtual;
    destructor Destroy; override;

    procedure Draw(constref ASurface: TTUISurface); override;
    function ProcessEvent(var AEvent: TTUIEvent): Boolean; override;
    { Controls are owned by the window; their bounds use client-area coordinates. }
    procedure AddControl(AControl: TTUIComponent);
    procedure RemoveControl(AControl: TTUIComponent);
    procedure Close; override;
    procedure Minimize;
    procedure Restore;
    procedure ScrollBy(ADelta: Integer);

    property Title: UnicodeString read FTitle write SetTitle;
    property Minimized: Boolean read FMinimized write SetMinimized;
    property Maximized: Boolean read FMaximized write SetMaximized;
    property Docked: Boolean read FDocked;
    property Centered: Boolean read FCentered write SetCentered;
    property Scrollable: Boolean read FScrollable write SetScrollable;
    property ScrollOffset: Integer read FScrollOffset write SetScrollOffset;
    property Resizable: Boolean read FResizable write FResizable;
    property MinWidth: SizeInt read FMinWidth write FMinWidth;
    property MinHeight: SizeInt read FMinHeight write FMinHeight;
    property Closable: Boolean read FClosable write FClosable;
    property ShowBorderButtons: Boolean read FShowBorderButtons
      write SetShowBorderButtons;
    property ShowMinimizeButton: Boolean read FShowMinimizeButton
      write SetShowMinimizeButton;
    property ShowMaximizeButton: Boolean read FShowMaximizeButton
      write SetShowMaximizeButton;
    property ShowCloseButton: Boolean read FShowCloseButton
      write SetShowCloseButton;
    property ShowUndockButton: Boolean read FShowUndockButton
      write SetShowUndockButton;
    property ShowWindowStateButtons: Boolean read GetShowWindowStateButtons
      write SetShowWindowStateButtons;
    property Modal: Boolean read FModal write SetModal;
    property Closed: Boolean read FClosed;
  end;

  TTUIWindows = array of TTUIWindow;

  { TTUIDockNode }

  TTUIDockNode = class
  public
    Window: TTUIWindow;
    First, Second: TTUIDockNode;
    Vertical: Boolean;
    Ratio: Double;
    Bounds: TRect;
    constructor Create(AWindow: TTUIWindow);
    destructor Destroy; override;
  end;

  { TTUIWindowManager }

  TTUIWindowManager = class(TTUIComponent)
  private
    FWindows: TTUIWindows;
    FActiveWindow: TTUIWindow;
    FRoot: TTUIDockNode;
    FDragWindow: TTUIWindow;
    FDragOffset: TPoint;
    FDragMoved: Boolean;
    FResizeNode: TTUIDockNode;
    FResizeStart: TPoint;
    FResizeRatio: Double;
    FResizeWindow: TTUIWindow;
    FWindowResizeStart: TPoint;
    FWindowResizeBounds: TRect;
    FWindowResizeLeft: Boolean;
    FWindowResizeTop: Boolean;
    FWindowResizeRight: Boolean;
    FWindowResizeBottom: Boolean;
    FScrollWindow: TTUIWindow;
    FScrollControl: TTUIComponent;
    FSelectionControl: TTUIControl;
    FMaximizedWindow: TTUIWindow;
    FMinimizedMenu: TTUIMenu;

    procedure LayoutDockTree(ANode: TTUIDockNode; const ABounds: TRect);
    function FindLargestEmptyDockArea(ANode: TTUIDockNode;
      out ABounds: TRect): Boolean;
    function WindowAtPosition(const APosition: TPoint): TTUIWindow;
    procedure RemoveDockWindow(ANode: TTUIDockNode; AWindow: TTUIWindow);
    function FindDockSplitter(ANode: TTUIDockNode;
      const APosition: TPoint): TTUIDockNode;
    procedure SetActive(AWindow: TTUIWindow);
    procedure BeginDrag(AWindow: TTUIWindow; const APosition: TPoint);
    function FindModalWindow: TTUIWindow;
  public
    constructor Create(const ATerminal: TTUITerminal); override;
    destructor Destroy; override;

    function Add(AWindow: TTUIWindow): TTUIWindow;
    procedure Activate(AWindow: TTUIWindow);
    procedure Remove(AWindow: TTUIWindow);
    { Dock splits the target's tile; DockToScreen splits the full work area. }
    procedure Dock(AWindow, ATarget: TTUIWindow; ASide: TTUIDockSide;
      ARatio: Double = 0.5);
    procedure DockToScreen(AWindow: TTUIWindow; ASide: TTUIDockSide;
      ARatio: Double = 0.5);
    procedure Undock(AWindow: TTUIWindow);
    procedure Maximize(AWindow: TTUIWindow);
    procedure Restore(AWindow: TTUIWindow);
    procedure CenterWindow(AWindow: TTUIWindow);
    procedure CenterWindows;
    procedure Cascade;
    function HasMinimizedWindows: Boolean;
    procedure ShowMinimizedWindowsPopup;
    procedure Layout;

    procedure Draw(constref ASurface: TTUISurface); override;
    function ProcessEvent(var AEvent: TTUIEvent): Boolean; override;
    procedure Resize(AWidth, AHeight: Integer); override;

    property Windows: TTUIWindows read FWindows;
    property ActiveWindow: TTUIWindow read FActiveWindow;
  end;

  TTUIMenuItem = class;

  { TTUIMenuItems }

  TTUIMenuItems = record
  public
    Items: array of TTUIMenuItem;
  public
    procedure Init;

    procedure Add(const AItem: TTUIMenuItem);
    procedure Remove(const AItem: TTUIMenuItem);
    procedure Delete(const AIndex: SizeInt);
    procedure Clear;
  end;

  PTUIMenuItems = ^TTUIMenuItems;

  { TTUIMenuItem }

  TTUIMenuItem = class
  private
    FAction: TTUIAction;
    FCaption: UnicodeString;
    FChecked: Boolean;
    FParent: TTUIMenuItem;
    FSubItems: TTUIMenuItems;
    FUsedCount: SizeInt;
    FVisible: Boolean;
    FOnExecute: TTUIActionExecuteEvent;
    FEnabled: Boolean;
    FShortcut: TShortCut;

    function GetCaption: UnicodeString;
    function GetChecked: Boolean;
    function GetEnabled: Boolean;
    function GetOnExecute: TTUIActionExecuteEvent;
    function GetShortcut: TShortCut;
    function GetVisible: Boolean;
    procedure SetCaption(AValue: UnicodeString);
    procedure SetChecked(AValue: Boolean);
    procedure SetEnabled(AValue: Boolean);
    procedure SetOnExecute(AValue: TTUIActionExecuteEvent);
    procedure SetShortcut(AValue: TShortCut);
    procedure SetVisible(AValue: Boolean);
  protected
    FBounds: TRect;
  public
    constructor Create(const AParent: TTUIMenuItem;
      AAction: TTUIAction = nil); virtual;
    constructor CreateSeparator(const AParent: TTUIMenuItem); virtual;
    destructor Destroy; override;

    procedure IncUsage;
    procedure DecUsage;

    function Execute: Boolean;

    property Parent: TTUIMenuItem read FParent;
    property SubItems: TTUIMenuItems read FSubItems;
    property UsedCount: SizeInt read FUsedCount;

    property Action: TTUIAction read FAction write FAction;

    property Visible: Boolean read GetVisible write SetVisible;
    property Caption: UnicodeString read GetCaption write SetCaption;
    property Checked: Boolean read GetChecked write SetChecked;
    property Shortcut: TShortCut read GetShortcut write SetShortcut;
    property Enabled: Boolean read GetEnabled write SetEnabled;
    property OnExecute: TTUIActionExecuteEvent read GetOnExecute write SetOnExecute;
  end;

  TTUIBreadcrumbMenuItem = class(TTUIMenuItem)
  public
    Breadcrumb: TTUIBreadcrumb;
    Path: UnicodeString;
  end;

  { TTUIMinimizedWindowMenuItem }

  TTUIMinimizedWindowMenuItem = class(TTUIMenuItem)
  public
    Window: TTUIWindow;

    constructor Create(AWindow: TTUIWindow); reintroduce;
  end;

  { TTUIMenu }

  TTUIMenu = class(TTUIComponent)
  private
    FItems: TTUIMenuItems;
  protected
    FBackground: TTUIColor;
    FForeground: TTUIColor;
  public
    constructor Create(const ATerminal: TTUITerminal); override;
    destructor Destroy; override;

    function ItemsPointer: PTUIMenuItems;
    procedure AddItem(const AItem: TTUIMenuItem);
    procedure ClearItems;
    property Items: TTUIMenuItems read FItems;
    property Background: TTUIColor read FBackground write FBackground;
    property Foreground: TTUIColor read FForeground write FForeground;
  end;

  { TTUIPopupMenu }

  TTUIPopupMenu = class(TTUIMenu)
  public
    procedure Paint(constref ASurface: TTUISurface); override;
  end;

  { TTUIMainMenu }

  TTUIMainMenu = class(TTUIMenu)
  private
    FActiveMenuItem: SizeInt;
    FHoveredMenuItem: SizeInt;
    FOverflowItems: TTUIMenuItems;
    FKeyboardEnabled: Boolean;
  protected
    function FindMenuItem(const APt: TPoint; out AItemRect: TRect): SizeInt;
    procedure SetOverflowItems(AStartIndex: SizeInt);
    procedure DrawMenuBar(constref ASurface: TTUISurface);
  public
    constructor Create(const ATerminal: TTUITerminal); override;

    procedure Paint(constref ASurface: TTUISurface); override;
    procedure KeyPress(AKey: UnicodeChar; AShiftState: TShiftState); override;
    procedure MouseDown(AMousePosition: TPoint;
      AMouseButton: TTUITerminalMouseButtons;
      AMouseWheel: TTUITerminalMouseWheels); override;
    procedure MouseMove(AMousePosition: TPoint;
      AMouseButton: TTUITerminalMouseButtons;
      AMouseWheel: TTUITerminalMouseWheels); override;
    procedure Resize(AWidth, AHeight: Integer); override;

    property KeyboardEnabled: Boolean read FKeyboardEnabled
      write FKeyboardEnabled;
  end;

  TTUIPopupMenuLevel = record
    Items: PTUIMenuItems;
    Parent: TTUIMenuItem;
    Bounds: TRect;
    HighlightedItem: SizeInt;
    ScrollPosition: SizeInt;
    VisibleItemsCount: SizeInt;
  end;

  { TTUIPopupMenusManager }

  TTUIPopupMenusManager = class(TTUIComponent)
  private
    FBackground: TTUIColor;
    FCurrentItems: PTUIMenuItems;
    FCurrentParent: TTUIMenuItem;
    FForeground: TTUIColor;
    FHighlightedItem: SizeInt;
    FScrollPosition: SizeInt;
    FVisibleItemsCount: SizeInt;
    FLevels: array of TTUIPopupMenuLevel;
  protected
    procedure RecalculateAll; inline;
    procedure RecalculateFormBounds;
    procedure RecalculateItemsBounds;
    function CaptureLevel: TTUIPopupMenuLevel;
    procedure RestoreLevel(const ALevel: TTUIPopupMenuLevel);
    procedure PaintCurrentPane(constref ASurface: TTUISurface);
    procedure OpenSubmenu(AID: SizeInt);
    procedure OpenPopup(AX, AY: SizeInt; const AItems: PTUIMenuItems;
      AParent: TTUIMenuItem);
    procedure ActivateLevel(ALevel: SizeInt);
    function FindLevelAt(const APosition: TPoint;
      out AItemID: SizeInt): SizeInt;

    function HighlightItem(AID: SizeInt): Boolean;
    procedure SelectItem(AID: SizeInt);
  public
    constructor Create(const ATerminal: TTUITerminal); override;

    procedure Paint(constref ASurface: TTUISurface); override;
    procedure KeyPress(AKey: UnicodeChar; AShiftState: TShiftState); override;
    procedure MouseDown(AMousePosition: TPoint;
      AMouseButton: TTUITerminalMouseButtons;
      AMouseWheel: TTUITerminalMouseWheels); override;
    procedure MouseMove(AMousePosition: TPoint;
      AMouseButton: TTUITerminalMouseButtons;
      AMouseWheel: TTUITerminalMouseWheels); override;
    procedure MouseWheel(AMousePosition: TPoint;
      AMouseButton: TTUITerminalMouseButtons;
      AMouseWheel: TTUITerminalMouseWheels); override;
    procedure Resize(AWidth, AHeight: Integer); override;

    procedure Popup(AX, AY: SizeInt; const AItems: PTUIMenuItems);
    procedure Hide;
    procedure ScrollUp;
    procedure ScrollDown;
    function GetItemAt(APosition: TPoint): SizeInt;

    property CurrentItems: PTUIMenuItems read FCurrentItems;
    property Background: TTUIColor read FBackground write FBackground;
    property Foreground: TTUIColor read FForeground write FForeground;
  end;

  { TTUIRawMode }

  TTUIRawMode = record
  private
  {$ifdef Windows}
    InMode, OutMode: DWORD;
    InCodePage: UINT;
  {$else}
    OldTermios: termios;
  {$endif}
    ModeEnabled: Boolean;
  private
    procedure SetEnabled(AValue: Boolean);

    procedure Enable;
    procedure Disable;
  public
    procedure Init;

    property Enabled: Boolean read ModeEnabled write SetEnabled;
  end;

  { TTUITerminal }

  TTUITerminal = class
  public const
    EventQueueSize = 32;
  private
    FAccent: TTUIColor;
    FTheme: TTUITheme;
    FActions: TTUIActionList;
    FFocusedControl: TTUIControl;
    FOnIdle: TNotifyEvent;
    FClipboard: UnicodeString;
    FBuffer: array[0..63] of UnicodeChar;
    FInputParseState: TTUITerminalInputParseState;
    FInputCSIParams: array[0..3] of Integer;
    FInputCSIParamCount: Integer;
    FInputCSIKeySubParam: Integer;
    FInputCSIShiftedKey: Integer;
    FCursorPosition: TPoint;
    FMousePosition: TPoint;
    FSurface: TTUISurface;
    FRunning: Boolean;
    FScreen: TTUIScreen;
    FRawMode: TTUIRawMode;
    FQueue: array[0..EventQueueSize-1] of TTUIEvent;
    FQueueHead, FQueueTail: Integer;
    FNeedsRepaint: Boolean;

    procedure SetCursorPosition(AValue: TPoint);
    procedure SetMousePosition(AValue: TPoint);
    procedure SetTheme(const AValue: TTUITheme);
    procedure SetClipboard(const AValue: UnicodeString);
    function DispatchActionShortcut(const AEvent: TTUIEvent): Boolean;
  protected
    procedure Update;
    procedure UpdateCursor;

    procedure PushEvent(const AEvent: TTUIEvent);
    function PopEvent(out AEvent: TTUIEvent): Boolean;
  public
    constructor Create; reintroduce;
    destructor Destroy; override;

    procedure Render;
    procedure Start;
    procedure Stop;

    procedure BeginSession;
    procedure EndSession;
    function WaitEvent(ATimeoutMs: Integer; out AEvent: TTUIEvent): Boolean;
    procedure Present;

    property Surface: TTUISurface read FSurface;
    property Running: Boolean read FRunning;
    property Screen: TTUIScreen read FScreen;
    property CursorPosition: TPoint read FCursorPosition write SetCursorPosition;
    property MousePosition: TPoint read FMousePosition write SetMousePosition;
    property Accent: TTUIColor read FAccent write FAccent;
    property Theme: TTUITheme read FTheme write SetTheme;
    property Actions: TTUIActionList read FActions;
    property FocusedControl: TTUIControl read FFocusedControl;
    property Clipboard: UnicodeString read FClipboard write SetClipboard;
    property OnIdle: TNotifyEvent read FOnIdle write FOnIdle;
  end;

  TTUIFileDialogEntry = record
    Name: UnicodeString;
    IsDirectory: Boolean;
  end;
  TTUIFileDialogEntries = array of TTUIFileDialogEntry;
  TTUIFileDialogDirectory = record
    Node: TTUITreeNode;
    Path: UnicodeString;
    Populated: Boolean;
  end;
  TTUIFileDialogDirectories = array of TTUIFileDialogDirectory;

  { TTUIFileDialog }

  TTUIFileDialog = class(TTUIWindow)
  private
    FEditor: TTUIMemo;
    FPreviousFocus: TTUIControl;
    FSaveDialog: Boolean;
    FFinished: Boolean;
    FDirectory: UnicodeString;
    FEntries: TTUIFileDialogEntries;
    FDirectoryTree: TTUITreeView;
    FDirectories: TTUIFileDialogDirectories;
    FBreadcrumb: TTUIBreadcrumb;
    FFileList: TTUIListView;
    FNameBox: TTUITextBox;
    FExtensionCombo: TTUIComboBox;
    FNameLabel: TTUILabel;
    FOpenButton: TTUIButton;
    FCancelButton: TTUIButton;
    FStatusLabel: TTUILabel;
    FPendingFileName: UnicodeString;
    FLastClickIndex: SizeInt;
    FLastClickTime: QWord;
    FLastDoubleClickTime: QWord;

    procedure AddDirectoryNode(ANode: TTUITreeNode; const APath: UnicodeString);
    procedure PopulateDirectoryNode(ANode: TTUITreeNode;
      const APath: UnicodeString);
    function DirectoryHasChildDirectories(const APath: UnicodeString): Boolean;
    procedure DirectoryExpanded(Sender: TObject);
    function DirectoryNodePath(ANode: TTUITreeNode): UnicodeString;
    procedure BuildDirectoryTree;
    procedure NavigateToDirectory(const APath: UnicodeString);
    procedure BreadcrumbNavigate(Sender: TObject; const APath: UnicodeString);
    procedure RefreshEntries;
    procedure UpdateFileNameFromSelection;
    procedure ExtensionChanged(Sender: TObject);
    procedure AcceptSelection(Sender: TObject);
    procedure CancelSelection(Sender: TObject);
    procedure SetStatus(const AValue: UnicodeString);
    procedure Finish;
    procedure LayoutDialogControls;
  public
    constructor Create(ATerminal: TTUITerminal; AEditor: TTUIMemo;
      ASaveDialog: Boolean); reintroduce;

    procedure Resize(AWidth, AHeight: Integer); override;
    function ProcessEvent(var AEvent: TTUIEvent): Boolean; override;
    procedure Close; override;
  end;

function TUIThemeLight: TTUITheme;
function TUIThemeDark: TTUITheme;
function TUITheme(AKind: TTUIThemeKind): TTUITheme;
function TUIThemeName(AKind: TTUIThemeKind): UnicodeString;

implementation

uses
  Topaz.SourceUtils, Topaz.Lexer, Topaz.ErrorCodes;

const
  TUIKeyHome = #$F705;
  TUIKeyEnd = #$F706;
  TUIKeyDelete = #$F704;
  TUIKeyF10 = #$F70A;
  InvisibleRect: TRect = (Left: -1; Top: -1; Right: -1; Bottom: -1);

type
  TTUIHighlightTokenCollector = class
  public
    Tokens: TTopazSourceTokenArray;
    procedure Capture(constref AToken: TTopazSourceToken);
  end;

  TTUIComboMenuItem = class(TTUIMenuItem)
  public
    ComboBox: TTUIComboBox;
    ItemIndex: SizeInt;
  end;

function ExecuteComboMenuItem(AObject: TObject): Boolean;
var
  MenuItem: TTUIComboMenuItem;
begin
  MenuItem := TTUIComboMenuItem(AObject);
  MenuItem.ComboBox.SelectedIndex := MenuItem.ItemIndex;
  Result := True;
end;

function RectContains(ARect: TRect; APoint: TPoint): Boolean;
begin
  Result := (APoint.X >= ARect.Left) and (APoint.Y >= ARect.Top) and
    (APoint.X <= ARect.Right) and (APoint.Y <= ARect.Bottom);
end;

procedure TTUIHighlightTokenCollector.Capture(
  constref AToken: TTopazSourceToken);
var
  Token: TTopazSourceToken;
begin
  Token := AToken;
  if (Token.Kind = stkComment) and (Token.Term <> '') and
    (Token.Term[1] = '/') then begin
    Dec(Token.StartPos.Index);
    Dec(Token.StartPos.Column);
  end;
  SetLength(Tokens, Length(Tokens) + 1);
  Tokens[High(Tokens)] := Token;
end;

function ClampByte(Value: Integer): Byte; inline;
begin
  Result := EnsureRange(Value, 0, 255);
end;

function ClampPercent(Value: Integer): Integer; inline;
begin
  Result := EnsureRange(Value, 0, 100);
end;

function ComparePoints(A, B: TPoint): TValueSign;
begin
  if A.X = B.X then
    Result := Sign(A.Y - B.Y)
  else
    Result := Sign(A.X - B.X);
end;

function CountSingleAmpersands(const S: UnicodeString): Integer;
var
  i, Len: Integer;
begin
  Result := 0;
  Len := Length(S);
  i := 1;

  while i <= Len do begin
    if S[i] = '&' then begin
      if (i < Len) and (S[i + 1] = '&') then
        Inc(i)
      else
        Inc(Result);
    end;

    Inc(i);
  end;
end;

{ TTUIColor }

constructor TTUIColor.Create(const ABasic: TTUIBasicColor);
begin
  Level := ccl16;
  Basic := ABasic;
end;

constructor TTUIColor.Create(const AStandard: Byte);
begin
  Level := ccl256;
  Standard := AStandard;
end;

constructor TTUIColor.Create(const ARed, AGreen, ABlue: Byte);
begin
  Level := cclTrueColor;
  Red := ARed;
  Green := AGreen;
  Blue := ABlue;
end;

function TTUIColor.IsTransparent: Boolean;
begin
  Result := (Level = cclNone) and Transparent;
end;

function TTUIColor.AsEscapeSequence(const ABackground: Boolean): UnicodeString;
begin
  Result := CSI + IfThen(ABackground, '4', '3') + '8;';

  case Level of
    cclNone:
      if Transparent then
        exit('')
      else
        Result += IfThen(ABackground, '49', '39');
    ccl16, ccl256:
      Result += '5;' {%H-}+ IntToStr(Standard);
    cclTrueColor:
      Result += '2;' + IntToStr(Red) + ';' + IntToStr(Green) + ';' {%H-}+ IntToStr(Blue);
  end;

  Result += AEC_END;
end;

function TTUIColor.Lighter(const APercent: Integer): TTUIColor;
var
  Factor: Double;
begin
  if APercent < 0 then
    exit(Darker(-APercent));

  case Level of
    cclTrueColor: begin
      Factor := 1 + (ClampPercent(APercent) / 100);

      Result.Level := cclTrueColor;
      Result.Red := ClampByte(Round(Red   * Factor));
      Result.Green := ClampByte(Round(Green * Factor));
      Result.Blue := ClampByte(Round(Blue  * Factor));
    end;
  else
    Result := Self;
  end;
end;

function TTUIColor.Darker(const APercent: Integer): TTUIColor;
const
  CubeLevels: array[0..5] of Byte = (0, 95, 135, 175, 215, 255);
var
  Factor: Double;
  RedValue, GreenValue, BlueValue, PaletteRed, PaletteGreen,
    PaletteBlue, GrayValue, Index, BestIndex, PaletteSize: Integer;
  Distance, BestDistance: LongInt;
  PaletteIndex: Integer;

  procedure GetPaletteRGB(AIndex: Integer; out ARed, AGreen, ABlue: Integer);
  begin
    if AIndex < 16 then
      case AIndex of
        0: begin ARed := 0; AGreen := 0; ABlue := 0; end;
        1: begin ARed := 0; AGreen := 0; ABlue := 128; end;
        2: begin ARed := 0; AGreen := 128; ABlue := 0; end;
        3: begin ARed := 0; AGreen := 128; ABlue := 128; end;
        4: begin ARed := 128; AGreen := 0; ABlue := 0; end;
        5: begin ARed := 128; AGreen := 0; ABlue := 128; end;
        6: begin ARed := 128; AGreen := 128; ABlue := 0; end;
        7: begin ARed := 192; AGreen := 192; ABlue := 192; end;
        8: begin ARed := 128; AGreen := 128; ABlue := 128; end;
        9: begin ARed := 0; AGreen := 0; ABlue := 255; end;
        10: begin ARed := 0; AGreen := 255; ABlue := 0; end;
        11: begin ARed := 0; AGreen := 255; ABlue := 255; end;
        12: begin ARed := 255; AGreen := 0; ABlue := 0; end;
        13: begin ARed := 255; AGreen := 0; ABlue := 255; end;
        14: begin ARed := 255; AGreen := 255; ABlue := 0; end;
        else begin ARed := 255; AGreen := 255; ABlue := 255; end;
      end
    else if AIndex < 232 then begin
      Dec(AIndex, 16);
      ARed := CubeLevels[AIndex div 36];
      AGreen := CubeLevels[(AIndex div 6) mod 6];
      ABlue := CubeLevels[AIndex mod 6];
    end else begin
      GrayValue := 8 + (AIndex - 232) * 10;
      ARed := GrayValue;
      AGreen := GrayValue;
      ABlue := GrayValue;
    end;
  end;
begin
  if APercent < 0 then
    exit(Lighter(-APercent));

  case Level of
    cclTrueColor: begin
      Factor := 1 - (ClampPercent(APercent) / 100);

      Result.Level := cclTrueColor;
      Result.Red := ClampByte(Round(Red   * Factor));
      Result.Green := ClampByte(Round(Green * Factor));
      Result.Blue := ClampByte(Round(Blue  * Factor));
    end;
    ccl16, ccl256: begin
      if Level = ccl16 then
        PaletteIndex := Ord(Basic)
      else
        PaletteIndex := Standard;
      GetPaletteRGB(PaletteIndex, RedValue, GreenValue, BlueValue);
      Factor := 1 - (ClampPercent(APercent) / 100);
      RedValue := Round(RedValue * Factor);
      GreenValue := Round(GreenValue * Factor);
      BlueValue := Round(BlueValue * Factor);
      PaletteSize := IfThen(Level = ccl16, 16, 256);
      BestIndex := 0;
      BestDistance := High(LongInt);
      for Index := 0 to PaletteSize - 1 do begin
        GetPaletteRGB(Index, PaletteRed, PaletteGreen, PaletteBlue);
        Distance := Sqr(RedValue - PaletteRed) +
          Sqr(GreenValue - PaletteGreen) + Sqr(BlueValue - PaletteBlue);
        if Distance < BestDistance then begin
          BestDistance := Distance;
          BestIndex := Index;
        end;
      end;
      Result := Self;
      if Level = ccl16 then
        Result.Basic := TTUIBasicColor(BestIndex)
      else
        Result.Standard := Byte(BestIndex);
    end;
  else
    Result := Self;
  end;
end;

function TTUIColor.AutoLight(const APercent: Integer): TTUIColor;
begin
  if IsDark then
    Result := Lighter(APercent)
  else
    Result := Darker(APercent);
end;

function TTUIColor.IsDark: Boolean;
var
  L: Integer;
begin
  case Level of
    cclTrueColor:
      L := (Red * 299 + Green * 587 + Blue * 114) div 1000;
    else
      exit(False);
  end;

  Result := L < 128;
end;

function BuildTUITheme(AScreenBackground, AWindowBackground, AForeground,
  ABorder, AAccent, AKeyword, AString, ANumber, AComment,
  ALineNumber: TTUIColor): TTUITheme;
var
  ActiveTitle: TTUIColor;
begin
  if AWindowBackground.IsDark then
    ActiveTitle := AWindowBackground.Lighter(18)
  else
    ActiveTitle := AWindowBackground.Darker(14);

  Result.ScreenBackground := AScreenBackground;
  Result.WindowBackground := AWindowBackground;
  Result.WindowBorder := ABorder;
  Result.WindowShadow := AScreenBackground.Darker(55);
  Result.WindowForeground := AForeground;
  Result.ActiveTitleBackground := ActiveTitle;
  Result.InactiveTitleBackground := AWindowBackground;
  Result.TitleForeground := AForeground;
  Result.CloseButtonBackground := TTUIColor.Create(220, 70, 70);
  Result.ScrollbarTrack := AWindowBackground.AutoLight(12);
  Result.ScrollbarThumb := ABorder;
  Result.MenuBackground := AWindowBackground;
  Result.MenuForeground := AForeground;
  if AWindowBackground.IsDark then
    Result.MenuSelectedBackground := AAccent.Lighter(25)
  else
    Result.MenuSelectedBackground := AAccent.Darker(20);
  Result.MenuDisabledForeground := AForeground.AutoLight(45);
  Result.Accent := AAccent;
  Result.SyntaxKeyword := AKeyword;
  Result.SyntaxString := AString;
  Result.SyntaxNumber := ANumber;
  Result.SyntaxComment := AComment;
  Result.LineNumberForeground := ALineNumber;
end;

function TUITheme(AKind: TTUIThemeKind): TTUITheme;
begin
  case AKind of
    ttkLight:
      Result := BuildTUITheme(TTUIColor.Create(250, 250, 250),
        TTUIColor.Create(255, 255, 255), TTUIColor.Create(25, 25, 25),
        TTUIColor.Create(150, 150, 150), TTUIColor.Create(220, 110, 20),
        TTUIColor.Create(0, 70, 160), TTUIColor.Create(160, 70, 0),
        TTUIColor.Create(120, 40, 150), TTUIColor.Create(0, 120, 60),
        TTUIColor.Create(120, 120, 120));
    ttkDark:
      Result := BuildTUITheme(TTUIColor.Create(21, 20, 26),
        TTUIColor.Create(30, 30, 30), TTUIColor.Create(235, 235, 235),
        TTUIColor.Create(90, 90, 100), TTUIColor.Create(255, 124, 0),
        TTUIColor.Create(86, 156, 214), TTUIColor.Create(206, 145, 120),
        TTUIColor.Create(181, 206, 168), TTUIColor.Create(106, 153, 85),
        TTUIColor.Create(110, 110, 110));
    ttkDracula:
      Result := BuildTUITheme(TTUIColor.Create(40, 42, 54),
        TTUIColor.Create(40, 42, 54), TTUIColor.Create(248, 248, 242),
        TTUIColor.Create(98, 94, 130), TTUIColor.Create(189, 147, 249),
        TTUIColor.Create(255, 121, 198), TTUIColor.Create(241, 250, 140),
        TTUIColor.Create(189, 147, 249), TTUIColor.Create(80, 250, 123),
        TTUIColor.Create(140, 140, 160));
    ttkNord:
      Result := BuildTUITheme(TTUIColor.Create(46, 52, 64),
        TTUIColor.Create(59, 66, 82), TTUIColor.Create(236, 239, 244),
        TTUIColor.Create(76, 86, 106), TTUIColor.Create(136, 192, 208),
        TTUIColor.Create(129, 161, 193), TTUIColor.Create(163, 190, 140),
        TTUIColor.Create(180, 142, 173), TTUIColor.Create(143, 188, 187),
        TTUIColor.Create(129, 139, 158));
    ttkSolarizedLight:
      Result := BuildTUITheme(TTUIColor.Create(253, 246, 227),
        TTUIColor.Create(238, 232, 213), TTUIColor.Create(88, 110, 117),
        TTUIColor.Create(147, 161, 161), TTUIColor.Create(38, 139, 210),
        TTUIColor.Create(133, 153, 0), TTUIColor.Create(42, 161, 152),
        TTUIColor.Create(211, 54, 130), TTUIColor.Create(147, 161, 161),
        TTUIColor.Create(147, 161, 161));
    ttkSolarizedDark:
      Result := BuildTUITheme(TTUIColor.Create(0, 43, 54),
        TTUIColor.Create(7, 54, 66), TTUIColor.Create(131, 148, 150),
        TTUIColor.Create(88, 110, 117), TTUIColor.Create(38, 139, 210),
        TTUIColor.Create(181, 137, 0), TTUIColor.Create(42, 161, 152),
        TTUIColor.Create(211, 54, 130), TTUIColor.Create(88, 110, 117),
        TTUIColor.Create(88, 110, 117));
    ttkMonokai:
      Result := BuildTUITheme(TTUIColor.Create(39, 40, 34),
        TTUIColor.Create(39, 40, 34), TTUIColor.Create(248, 248, 242),
        TTUIColor.Create(117, 113, 94), TTUIColor.Create(166, 226, 46),
        TTUIColor.Create(249, 38, 114), TTUIColor.Create(230, 219, 116),
        TTUIColor.Create(174, 129, 255), TTUIColor.Create(117, 113, 94),
        TTUIColor.Create(117, 113, 94));
    ttkGruvboxLight:
      Result := BuildTUITheme(TTUIColor.Create(251, 241, 199),
        TTUIColor.Create(235, 219, 178), TTUIColor.Create(60, 56, 54),
        TTUIColor.Create(168, 153, 132), TTUIColor.Create(215, 153, 33),
        TTUIColor.Create(157, 0, 6), TTUIColor.Create(121, 116, 14),
        TTUIColor.Create(177, 98, 134), TTUIColor.Create(121, 116, 14),
        TTUIColor.Create(146, 131, 116));
    ttkGruvboxDark:
      Result := BuildTUITheme(TTUIColor.Create(40, 40, 40),
        TTUIColor.Create(50, 48, 47), TTUIColor.Create(235, 219, 178),
        TTUIColor.Create(124, 111, 100), TTUIColor.Create(250, 189, 47),
        TTUIColor.Create(251, 73, 52), TTUIColor.Create(184, 187, 38),
        TTUIColor.Create(211, 134, 155), TTUIColor.Create(142, 192, 124),
        TTUIColor.Create(146, 131, 116));
    ttkTokyoNight:
      Result := BuildTUITheme(TTUIColor.Create(26, 27, 38),
        TTUIColor.Create(36, 40, 59), TTUIColor.Create(192, 202, 245),
        TTUIColor.Create(65, 72, 104), TTUIColor.Create(122, 162, 247),
        TTUIColor.Create(187, 154, 247), TTUIColor.Create(158, 206, 106),
        TTUIColor.Create(255, 158, 100), TTUIColor.Create(115, 122, 162),
        TTUIColor.Create(86, 95, 137));
    ttkCatppuccinMocha:
      Result := BuildTUITheme(TTUIColor.Create(24, 24, 37),
        TTUIColor.Create(30, 30, 46), TTUIColor.Create(205, 214, 244),
        TTUIColor.Create(88, 91, 112), TTUIColor.Create(203, 166, 247),
        TTUIColor.Create(137, 180, 250), TTUIColor.Create(166, 227, 161),
        TTUIColor.Create(250, 179, 135), TTUIColor.Create(148, 156, 187),
        TTUIColor.Create(108, 112, 134));
    ttkGitHubLight:
      Result := BuildTUITheme(TTUIColor.Create(246, 248, 250),
        TTUIColor.Create(255, 255, 255), TTUIColor.Create(31, 35, 40),
        TTUIColor.Create(208, 215, 222), TTUIColor.Create(9, 105, 218),
        TTUIColor.Create(130, 80, 223), TTUIColor.Create(10, 48, 105),
        TTUIColor.Create(5, 80, 174), TTUIColor.Create(26, 127, 55),
        TTUIColor.Create(89, 99, 110));
    ttkGitHubDark:
      Result := BuildTUITheme(TTUIColor.Create(13, 17, 23),
        TTUIColor.Create(22, 27, 34), TTUIColor.Create(230, 237, 243),
        TTUIColor.Create(48, 54, 61), TTUIColor.Create(47, 129, 247),
        TTUIColor.Create(210, 168, 255), TTUIColor.Create(165, 214, 255),
        TTUIColor.Create(121, 192, 255), TTUIColor.Create(126, 231, 135),
        TTUIColor.Create(125, 133, 144));
    ttkOcean:
      Result := BuildTUITheme(TTUIColor.Create(14, 31, 45),
        TTUIColor.Create(20, 45, 64), TTUIColor.Create(218, 232, 240),
        TTUIColor.Create(54, 91, 112), TTUIColor.Create(42, 161, 184),
        TTUIColor.Create(95, 180, 220), TTUIColor.Create(120, 210, 180),
        TTUIColor.Create(235, 180, 110), TTUIColor.Create(100, 150, 165),
        TTUIColor.Create(100, 145, 160));
    ttkForest:
      Result := BuildTUITheme(TTUIColor.Create(25, 35, 29),
        TTUIColor.Create(34, 48, 39), TTUIColor.Create(222, 235, 219),
        TTUIColor.Create(76, 105, 82), TTUIColor.Create(144, 190, 109),
        TTUIColor.Create(180, 210, 130), TTUIColor.Create(220, 190, 115),
        TTUIColor.Create(190, 150, 205), TTUIColor.Create(125, 175, 125),
        TTUIColor.Create(130, 155, 130));
    ttkOneDark:
      Result := BuildTUITheme(TTUIColor.Create(33, 37, 43),
        TTUIColor.Create(40, 44, 52), TTUIColor.Create(171, 178, 191),
        TTUIColor.Create(76, 82, 99), TTUIColor.Create(97, 175, 239),
        TTUIColor.Create(198, 120, 221), TTUIColor.Create(152, 195, 121),
        TTUIColor.Create(209, 154, 102), TTUIColor.Create(92, 99, 112),
        TTUIColor.Create(92, 99, 112));
    ttkOneLight:
      Result := BuildTUITheme(TTUIColor.Create(250, 250, 250),
        TTUIColor.Create(255, 255, 255), TTUIColor.Create(56, 58, 66),
        TTUIColor.Create(169, 173, 180), TTUIColor.Create(64, 120, 242),
        TTUIColor.Create(166, 38, 164), TTUIColor.Create(80, 161, 79),
        TTUIColor.Create(152, 104, 1), TTUIColor.Create(160, 161, 167),
        TTUIColor.Create(160, 161, 167));
    ttkCobalt:
      Result := BuildTUITheme(TTUIColor.Create(0, 34, 51),
        TTUIColor.Create(0, 43, 64), TTUIColor.Create(255, 255, 255),
        TTUIColor.Create(0, 93, 133), TTUIColor.Create(255, 157, 0),
        TTUIColor.Create(255, 157, 0), TTUIColor.Create(58, 217, 255),
        TTUIColor.Create(255, 157, 0), TTUIColor.Create(0, 153, 102),
        TTUIColor.Create(0, 153, 153));
    ttkAyuDark:
      Result := BuildTUITheme(TTUIColor.Create(15, 20, 25),
        TTUIColor.Create(11, 15, 20), TTUIColor.Create(191, 189, 182),
        TTUIColor.Create(60, 67, 77), TTUIColor.Create(230, 180, 80),
        TTUIColor.Create(255, 143, 64), TTUIColor.Create(173, 219, 103),
        TTUIColor.Create(255, 180, 84), TTUIColor.Create(92, 99, 112),
        TTUIColor.Create(92, 99, 112));
    ttkAyuLight:
      Result := BuildTUITheme(TTUIColor.Create(250, 250, 250),
        TTUIColor.Create(255, 255, 255), TTUIColor.Create(91, 96, 107),
        TTUIColor.Create(203, 204, 198), TTUIColor.Create(250, 128, 80),
        TTUIColor.Create(250, 128, 80), TTUIColor.Create(134, 179, 0),
        TTUIColor.Create(250, 173, 75), TTUIColor.Create(120, 130, 140),
        TTUIColor.Create(145, 150, 155));
    ttkMaterial:
      Result := BuildTUITheme(TTUIColor.Create(38, 50, 56),
        TTUIColor.Create(38, 50, 56), TTUIColor.Create(238, 255, 255),
        TTUIColor.Create(84, 110, 122), TTUIColor.Create(128, 203, 196),
        TTUIColor.Create(199, 146, 234), TTUIColor.Create(195, 232, 141),
        TTUIColor.Create(247, 140, 108), TTUIColor.Create(84, 110, 122),
        TTUIColor.Create(84, 110, 122));
    ttkEverforest:
      Result := BuildTUITheme(TTUIColor.Create(39, 46, 46),
        TTUIColor.Create(45, 53, 59), TTUIColor.Create(211, 198, 170),
        TTUIColor.Create(86, 97, 97), TTUIColor.Create(167, 192, 128),
        TTUIColor.Create(230, 126, 128), TTUIColor.Create(167, 192, 128),
        TTUIColor.Create(219, 188, 127), TTUIColor.Create(131, 151, 136),
        TTUIColor.Create(131, 151, 136));
    ttkSynthwave:
      Result := BuildTUITheme(TTUIColor.Create(38, 27, 58),
        TTUIColor.Create(47, 34, 71), TTUIColor.Create(255, 240, 255),
        TTUIColor.Create(104, 77, 142), TTUIColor.Create(255, 126, 219),
        TTUIColor.Create(255, 126, 219), TTUIColor.Create(54, 241, 232),
        TTUIColor.Create(255, 204, 102), TTUIColor.Create(154, 132, 184),
        TTUIColor.Create(154, 132, 184));
    ttkNightOwl:
      Result := BuildTUITheme(TTUIColor.Create(1, 22, 39),
        TTUIColor.Create(1, 31, 49), TTUIColor.Create(214, 222, 235),
        TTUIColor.Create(44, 67, 86), TTUIColor.Create(130, 170, 255),
        TTUIColor.Create(199, 146, 234), TTUIColor.Create(173, 219, 103),
        TTUIColor.Create(247, 140, 108), TTUIColor.Create(99, 119, 140),
        TTUIColor.Create(99, 119, 140));
    ttkHighContrast:
      Result := BuildTUITheme(TTUIColor.Create(0, 0, 0),
        TTUIColor.Create(0, 0, 0), TTUIColor.Create(255, 255, 255),
        TTUIColor.Create(255, 255, 255), TTUIColor.Create(255, 255, 0),
        TTUIColor.Create(0, 255, 255), TTUIColor.Create(0, 255, 0),
        TTUIColor.Create(255, 0, 255), TTUIColor.Create(255, 255, 255),
        TTUIColor.Create(255, 255, 255));
  end;
end;

function TUIThemeLight: TTUITheme;
begin
  Result := TUITheme(ttkLight);
end;

function TUIThemeDark: TTUITheme;
begin
  Result := TUITheme(ttkDark);
end;

function TUIThemeName(AKind: TTUIThemeKind): UnicodeString;
begin
  case AKind of
    ttkLight: Result := TTUIStrings.Settings.ThemeLight;
    ttkDark: Result := TTUIStrings.Settings.ThemeDark;
    ttkDracula: Result := TTUIStrings.Settings.ThemeDracula;
    ttkNord: Result := TTUIStrings.Settings.ThemeNord;
    ttkSolarizedLight: Result := TTUIStrings.Settings.ThemeSolarizedLight;
    ttkSolarizedDark: Result := TTUIStrings.Settings.ThemeSolarizedDark;
    ttkMonokai: Result := TTUIStrings.Settings.ThemeMonokai;
    ttkGruvboxLight: Result := TTUIStrings.Settings.ThemeGruvboxLight;
    ttkGruvboxDark: Result := TTUIStrings.Settings.ThemeGruvboxDark;
    ttkTokyoNight: Result := TTUIStrings.Settings.ThemeTokyoNight;
    ttkCatppuccinMocha: Result := TTUIStrings.Settings.ThemeCatppuccinMocha;
    ttkGitHubLight: Result := TTUIStrings.Settings.ThemeGitHubLight;
    ttkGitHubDark: Result := TTUIStrings.Settings.ThemeGitHubDark;
    ttkOcean: Result := TTUIStrings.Settings.ThemeOcean;
    ttkForest: Result := TTUIStrings.Settings.ThemeForest;
    ttkOneDark: Result := TTUIStrings.Settings.ThemeOneDark;
    ttkOneLight: Result := TTUIStrings.Settings.ThemeOneLight;
    ttkCobalt: Result := TTUIStrings.Settings.ThemeCobalt;
    ttkAyuDark: Result := TTUIStrings.Settings.ThemeAyuDark;
    ttkAyuLight: Result := TTUIStrings.Settings.ThemeAyuLight;
    ttkMaterial: Result := TTUIStrings.Settings.ThemeMaterial;
    ttkEverforest: Result := TTUIStrings.Settings.ThemeEverforest;
    ttkSynthwave: Result := TTUIStrings.Settings.ThemeSynthwave;
    ttkNightOwl: Result := TTUIStrings.Settings.ThemeNightOwl;
    ttkHighContrast: Result := TTUIStrings.Settings.ThemeHighContrast;
  else
    Result := '';
  end;
end;

{ TTUIPixelTextStyleHelper }

function TTUIPixelTextStyleHelper.AsEscapeSequence: UnicodeString;
const
  ESCAPES: array[TTUIPixelTextStyle] of UnicodeString = (
    '1', '3', '2', '4', '9', '53', '5', '8'
  );
begin
  Result := CSI + ESCAPES[Self] + AEC_END;
end;

{ TTUIPixelTextStylesHelper }

function TTUIPixelTextStylesHelper.AsEscapeSequence: UnicodeString;
var
  Style: TTUIPixelTextStyle;
begin
  Result := '';

  for Style in Self do
    Result += Style.AsEscapeSequence;
end;

constructor TTUIPixel.Create(ACode: UnicodeChar;
  ATextStyles: TTUIPixelTextStyles; AForeground, ABackground: TTUIColor);
begin
  Code := ACode;
  TextStyles := ATextStyles;
  Foreground := AForeground;
  Background := ABackground;
end;

function TTUIPixel.AsEscapeSequence: UnicodeString;
begin
  Result := AEC_RESET + TextStyles.AsEscapeSequence()
    + Foreground.AsEscapeSequence(False) + Background.AsEscapeSequence(True);

  if Code <> #0 then
    Result += Code;
end;

{ TTUISurface }

constructor TTUISurface.Create;
begin
  inherited Create;

  Bounds := TRect.Empty;
  FChangedBounds := TRect.Empty;
  SetLength(Content, 0);
  SetLength(FPreviousContent, 0);
  FPreviousWidth := -1;
  FPreviousHeight := -1;
  FPreviousContentValid := False;
end;

procedure TTUISurface.Resize(const AWidth, AHeight: LongInt);
var
  i: SizeInt;
begin
  if AWidth >= 0 then
    Bounds.Width := AWidth;
  if AHeight >= 0 then
    Bounds.Height := AHeight;

  if (AWidth >= 0) or (AHeight >= 0) then begin
    SetLength(Content, Bounds.Width * Bounds.Height);
    for i := 0 to High(Content) do
      Content[i] := TUIEmptyPixel;
    FChangedBounds := ClipRect;
  end;

  FPreviousContentValid := False;
end;

procedure TTUISurface.Origin(const ALeft, ATop: LongInt);
begin
  Bounds.SetLocation(ALeft, ATop);
end;

procedure TTUISurface.Offset(const ALeft, ATop: LongInt);
begin
  Bounds.Offset(ALeft, ATop);
end;

function TTUISurface.ClipRect: TRect;
begin
  Result := TRect.Create(0, 0, Bounds.Width - 1, Bounds.Height - 1);
end;

procedure TTUISurface.Flush;
var
  x, y: SizeInt;
  CommandLength: SizeInt;
  Res: UnicodeString;
  FullRedraw, InRun: Boolean;
  AttributesValid: Boolean;
  CurrentAttributes: TTUIPixel;

  function ColorsEqual(const A, B: TTUIColor): Boolean;
  begin
    if A.Level <> B.Level then
      exit(False);

    case A.Level of
      cclNone:
        Result := A.Transparent = B.Transparent;
      ccl16:
        Result := A.Basic = B.Basic;
      ccl256:
        Result := A.Standard = B.Standard;
      cclTrueColor:
        Result := (A.Red = B.Red) and (A.Green = B.Green) and
          (A.Blue = B.Blue);
    end;
  end;

  function PixelsEqual(const A, B: TTUIPixel): Boolean;
  begin
    Result := (A.Code = B.Code) and (A.TextStyles = B.TextStyles) and
      ColorsEqual(A.Foreground, B.Foreground) and
      ColorsEqual(A.Background, B.Background);
  end;

  function AttributesEqual(const A, B: TTUIPixel): Boolean;
  begin
    Result := (A.TextStyles = B.TextStyles) and
      ColorsEqual(A.Foreground, B.Foreground) and
      ColorsEqual(A.Background, B.Background);
  end;

  procedure EnsureCommandCapacity(ARequired: SizeInt);
  var
    NewCapacity: SizeInt;
  begin
    if ARequired <= Length(Res) then
      exit;

    NewCapacity := Length(Res);
    if NewCapacity = 0 then
      NewCapacity := 256;
    while ARequired > NewCapacity do begin
      if NewCapacity > High(SizeInt) div 2 then
        NewCapacity := ARequired
      else
        NewCapacity := NewCapacity * 2;
    end;
    SetLength(Res, NewCapacity);
  end;

  procedure AppendCommand(const AText: UnicodeString);
  var
    TextLength: SizeInt;
  begin
    TextLength := Length(AText);
    if TextLength = 0 then
      exit;

    EnsureCommandCapacity(CommandLength + TextLength);
    Move(AText[1], Res[CommandLength + 1], TextLength * SizeOf(UnicodeChar));
    Inc(CommandLength, TextLength);
  end;
begin
  Res := '';
  CommandLength := 0;
  AttributesValid := False;
  CurrentAttributes := TUIEmptyPixel;
  FullRedraw := not FPreviousContentValid or
    (FPreviousWidth <> Bounds.Width) or
    (FPreviousHeight <> Bounds.Height) or
    (Length(FPreviousContent) <> Length(Content));

  for y := 0 to Bounds.Height - 1 do begin
    InRun := False;
    for x := 0 to Bounds.Width - 1 do begin
      if not FullRedraw and PixelsEqual(
        Content[y * Bounds.Width + x],
        FPreviousContent[y * Bounds.Width + x]
      ) then begin
        InRun := False;
        continue;
      end;

      if not InRun then begin
          AppendCommand(UnicodeFormat(CSI + '%d;%dH', [y + 1, x + 1]));
        InRun := True;
      end;

      if not AttributesValid or not AttributesEqual(
        Content[y * Bounds.Width + x], CurrentAttributes
      ) then begin
        CurrentAttributes := Content[y * Bounds.Width + x];
        AttributesValid := True;
        AppendCommand(AEC_RESET +
          CurrentAttributes.TextStyles.AsEscapeSequence() +
          CurrentAttributes.Foreground.AsEscapeSequence(False) +
          CurrentAttributes.Background.AsEscapeSequence(True));
      end;

      if Content[y * Bounds.Width + x].Code <> #0 then
        AppendCommand(Content[y * Bounds.Width + x].Code);
    end;
  end;

  if CommandLength > 0 then begin
    SetLength(Res, CommandLength);
    ConsoleWrite(Res);
  end;

  SetLength(FPreviousContent, Length(Content));
  if Length(Content) > 0 then
    Move(Content[0], FPreviousContent[0], Length(Content) * SizeOf(TTUIPixel));
  FPreviousWidth := Bounds.Width;
  FPreviousHeight := Bounds.Height;
  FPreviousContentValid := True;
end;

procedure TTUISurface.UpdateFrame(APaintProc: TTUISurfacePaintProc;
  const ATerminal: TTUITerminal);
var
  x, y: SizeInt;
  PrevCur: TPoint;
begin
  FChangedBounds := TRect.Empty;
  PrevCur := ATerminal.CursorPosition;
  APaintProc(Self);

  ConsoleWrite(AEC_HIDE_CURSOR);

  for y := FChangedBounds.Top to FChangedBounds.Bottom do
    for x := FChangedBounds.Left to FChangedBounds.Right do begin
      ATerminal.CursorPosition := TPoint.Create(x, y);
      ConsoleWrite(Content[y * Bounds.Width + x].AsEscapeSequence());
    end;

  ATerminal.CursorPosition := PrevCur;
  ConsoleWrite(AEC_SHOW_CURSOR);
end;

procedure TTUISurface.UpdatePixel(const AX, AY: LongInt; const APixel: TTUIPixel);
begin
  if (AX < 0) or (AY < 0) or (AX >= Bounds.Width) or
    (AY >= Bounds.Height) or
    (Length(Content) <> Bounds.Width * Bounds.Height) then
    exit;

  Content[AY * Bounds.Width + AX] := APixel;
  FChangedBounds.Union(TRect.Create(AX, AY, AX, AY));
end;

procedure TTUISurface.DrawTo(constref ASurface: TTUISurface);
var
  SrcX, SrcY: NativeInt;
  DstX, DstY: NativeInt;
begin
  if (Bounds.Width <= 0) or (Bounds.Height <= 0) or (Length(Content) <> Bounds.Width * Bounds.Height) or
    (Length(ASurface.Content) <> ASurface.Bounds.Width * ASurface.Bounds.Height) then
      exit;

  for SrcY := 0 to Bounds.Height - 1 do begin
    DstY := Bounds.Top + SrcY;

    if (DstY < 0) or (DstY >= ASurface.Bounds.Height) then
      continue;

    for SrcX := 0 to Bounds.Width - 1 do begin
      DstX := Bounds.Left + SrcX;

      if (DstX < 0) or (DstX >= ASurface.Bounds.Width) then
        continue;

      ASurface.Content[DstY * ASurface.Bounds.Width + DstX] :=
        Content[SrcY * Bounds.Width + SrcX];
    end;
  end;
end;

procedure TTUISurface.Clear;
begin
  FillRect(TRect.Create(0, 0, Bounds.Width, Bounds.Height), TUIEmptyPixel);
end;

procedure TTUISurface.FillRect(ARect: TRect; APixel: TTUIPixel);
var
  x, y: LongInt;
  StartIndex: SizeInt;
begin
  if (Bounds.Width <= 0) or (Bounds.Height <= 0) or
    (Length(Content) <> Bounds.Width * Bounds.Height) or
    (ARect.Left > ARect.Right) or (ARect.Top > ARect.Bottom) then
    exit;

  ARect.Left := Max(ARect.Left, 0);
  ARect.Top := Max(ARect.Top, 0);
  ARect.Right := Min(ARect.Right, Bounds.Width - 1);
  ARect.Bottom := Min(ARect.Bottom, Bounds.Height - 1);
  if (ARect.Left > ARect.Right) or (ARect.Top > ARect.Bottom) then
    exit;

  for y := ARect.Top to ARect.Bottom do begin
    StartIndex := y * Bounds.Width + ARect.Left;

    for x := 0 to (ARect.Right - ARect.Left) do
      Content[StartIndex + x] := APixel;
  end;

  FChangedBounds.Union(ARect);
end;

procedure TTUISurface.StrokeRect(ARect: TRect; APixel: TTUIPixel;
  ALineType: TTUILineType);
var
  BottomLeftPt, TopRightPt: TPoint;
begin
  BottomLeftPt := TPoint.Create(ARect.Left, ARect.Bottom);
  TopRightPt := TPoint.Create(ARect.Right, ARect.Top);

  APixel.Code := TUILineCodes[ALineType, lpLeft];
  Line(ARect.TopLeft, BottomLeftPt, APixel);
  APixel.Code := TUILineCodes[ALineType, lpBottom];
  Line(BottomLeftPt, ARect.BottomRight, APixel);
  APixel.Code := TUILineCodes[ALineType, lpRight];
  Line(ARect.BottomRight, TopRightPt, APixel);
  APixel.Code := TUILineCodes[ALineType, lpTop];
  Line(TopRightPt, ARect.TopLeft, APixel);

  APixel.Code := TUILineCodes[ALineType, lpTopLeft];
  UpdatePixel(ARect.Left, ARect.Top, APixel);
  APixel.Code := TUILineCodes[ALineType, lpTopRight];
  UpdatePixel(ARect.Right, ARect.Top, APixel);
  APixel.Code := TUILineCodes[ALineType, lpBottomRight];
  UpdatePixel(ARect.Right, ARect.Bottom, APixel);
  APixel.Code := TUILineCodes[ALineType, lpBottomLeft];
  UpdatePixel(ARect.Left, ARect.Bottom, APixel);

  FChangedBounds.Union(ARect);
end;

procedure TTUISurface.Rectangle(ARect: TRect; AFill, ABorder: TTUIPixel;
  ALineType: TTUILineType);
begin
  FillRect(ARect, AFill);
  StrokeRect(ARect, ABorder, ALineType);
end;

procedure TTUISurface.Line(AFrom, ATo: TPoint; APixel: TTUIPixel);
var
  dx, dy, sx, sy, Err, Err2: LongInt;
  CurrentX, CurrentY: LongInt;
begin
  if ComparePoints(ATo, AFrom) = -1 then
    specialize Swap<TPoint>(AFrom, ATo);

  dx := Abs(ATo.X - AFrom.X);
  dy := Abs(ATo.Y - AFrom.Y);

  if AFrom.X < ATo.X then
    sx := 1
  else
    sx := -1;

  if AFrom.Y < ATo.Y then
    sy := 1
  else
    sy := -1;

  Err := dx - dy;
  CurrentX := AFrom.X;
  CurrentY := AFrom.Y;

  while True do begin
    UpdatePixel(CurrentX, CurrentY, APixel);

    if (CurrentX >= ATo.X) and (CurrentY >= ATo.Y) then
      break;

    Err2 := 2 * Err;

    if Err2 > -dy then begin
      Err := Err - dy;
      CurrentX := CurrentX + sx;
    end;

    if Err2 < dx then begin
      Err := Err + dx;
      CurrentY := CurrentY + sy;
    end;
  end;

  FChangedBounds.Union(TRect.Create(AFrom, ATo));
end;

procedure TTUISurface.Shadow(AOfRect: TRect; AColor: TTUIColor);
var
  x, y: SizeInt;
  r: TRect;
  Left, Top, Right, Bottom: SizeInt;
  TextColor: TTUIColor;
begin
  if (Bounds.Width <= 0) or (Bounds.Height <= 0) then
    exit;

  r := TRect.Create(AOfRect.Left + 1, AOfRect.Top + 1, AOfRect.Right + 1, AOfRect.Bottom + 1);
  TextColor := AColor.AutoLight(-25);

  y := r.Bottom;
  if (y >= 0) and (y < Bounds.Height) then begin
    Left := Max(0, r.Left);
    Right := Min(Bounds.Width - 1, r.Right);
    for x := Left to Right do begin
      with Content[y * Bounds.Width + x] do begin
        Background := AColor;
        Foreground := TextColor;
      end;
    end;
    if Left <= Right then
      FChangedBounds.Union(TRect.Create(Left, y, Right, y));
  end;

  x := r.Right;
  if (x >= 0) and (x < Bounds.Width) then begin
    Top := Max(0, r.Top);
    Bottom := Min(Bounds.Height - 1, r.Bottom - 1);
    for y := Top to Bottom do begin
      with Content[y * Bounds.Width + x] do begin
        Background := AColor;
        Foreground := TextColor;
      end;
    end;
    if Top <= Bottom then
      FChangedBounds.Union(TRect.Create(x, Top, x, Bottom));
  end;

end;

procedure TTUISurface.WriteText(const AText: UnicodeString; ARect: TRect;
  APixel: TTUIPixel; ATextAlignment: TTUISurfaceTextAlignment;
  ATextLayout: TTUISurfaceTextLayout; AUseEllipsis: Boolean;
  AParseAmpersands: Boolean);
var
  TextLen: Integer;
  StartX, StartY: Integer;
  SurfWidth: Integer;
  LineIndex: Integer;
  TextIndex: Integer;
  Drawn: Integer;
  CurrentX, CurrentY: Integer;
  VisibleLen: Integer;
  UnderlineNext: Boolean;
  IsLastLine: Boolean;
const
  EllipsisChar: UnicodeChar = #$2026;

  function CalcVisibleLength(AStart: Integer; MaxWidth: Integer): Integer;
  var
    Idx, Count: Integer;
  begin
    Idx := AStart;
    Count := 0;

    while (Idx <= TextLen) and (Count < MaxWidth) do begin
      if AParseAmpersands and (AText[Idx] = '&') then begin
        if (Idx < TextLen) and (AText[Idx + 1] = '&') then
          Inc(Idx);
      end else
        Inc(Count);

      Inc(Idx);
    end;

    Result := Count;
  end;

begin
  TextLen := Length(AText);
  if ARect.Height = 0 then
    Inc(ARect.Bottom);
  if (TextLen = 0) or (ARect.Width <= 0) or (ARect.Height <= 0) or
    (Bounds.Width <= 0) or (Bounds.Height <= 0) or
    (Length(Content) <> Bounds.Width * Bounds.Height) then
    exit;

  SurfWidth := Bounds.Width;

  case ATextLayout of
    stlTop:    StartY := ARect.Top;
    stlCenter: StartY := ARect.Top + (ARect.Height div 2);
    stlBottom: StartY := ARect.Bottom - 1;
  end;

  TextIndex := 1;
  LineIndex := 0;

  while (TextIndex <= TextLen) and (LineIndex < ARect.Height) do begin
    IsLastLine := (LineIndex = ARect.Height - 1);
    CurrentY := StartY + LineIndex;

    VisibleLen := CalcVisibleLength(TextIndex, ARect.Width);

    if AUseEllipsis and IsLastLine and
       (CalcVisibleLength(TextIndex, MaxInt) > ARect.Width) and
       (ARect.Width > 0) then
      VisibleLen := ARect.Width;

    case ATextAlignment of
      staLeft:
        StartX := ARect.Left;
      staCenter:
        StartX := ARect.Left + (ARect.Width - VisibleLen) div 2;
      staRight:
        StartX := ARect.Right - VisibleLen;
    end;

    Drawn := 0;
    UnderlineNext := False;

    while (TextIndex <= TextLen) and (Drawn < VisibleLen) do begin
      if AParseAmpersands and (AText[TextIndex] = '&') then begin
        if (TextIndex < TextLen) and (AText[TextIndex + 1] = '&') then begin
          APixel.Code := '&';
          Inc(TextIndex);
        end else begin
          UnderlineNext := True;
          Inc(TextIndex);
          Continue;
        end;
      end else
        APixel.Code := AText[TextIndex];

      if UnderlineNext then begin
        APixel.TextStyles += [ptsUnderline];
        UnderlineNext := False;
      end;

      CurrentX := StartX + Drawn;
      if (CurrentY >= 0) and (CurrentY < Bounds.Height) and
        (CurrentX >= 0) and (CurrentX < Bounds.Width) then
        Content[CurrentY * SurfWidth + CurrentX] := APixel;

      Inc(Drawn);
      Inc(TextIndex);

      APixel.TextStyles := APixel.TextStyles - [ptsUnderline];
    end;

    if AUseEllipsis and IsLastLine and (TextIndex <= TextLen) then begin
      CurrentX := StartX + Drawn - 1;
      if (CurrentY >= 0) and (CurrentY < Bounds.Height) and
        (CurrentX >= 0) and (CurrentX < Bounds.Width) then begin
        APixel.Code := EllipsisChar;
        Content[CurrentY * SurfWidth + CurrentX] := APixel;
      end;
    end;

    Inc(LineIndex);
  end;

  ARect.Left := Max(0, ARect.Left);
  ARect.Top := Max(0, ARect.Top);
  ARect.Right := Min(Bounds.Width - 1, ARect.Right);
  ARect.Bottom := Min(Bounds.Height - 1, ARect.Bottom);
  if (ARect.Left <= ARect.Right) and (ARect.Top <= ARect.Bottom) then
    FChangedBounds.Union(ARect);
end;

{ TTUIComponent }

procedure TTUIComponent.SetVisible(AValue: Boolean);
begin
  if FVisible = AValue then
    exit;

  FVisible := AValue;
  Invalidate;
end;

procedure TTUIComponent.SetBounds(const AValue: TRect);
begin
  if FBounds = AValue then
    exit;
  FBounds := AValue;
  FLayoutBounds := AValue;
  if FLayoutInitialized then begin
    FLayoutBaseParentWidth := FLayoutParentWidth;
    FLayoutBaseParentHeight := FLayoutParentHeight;
    if FAlignment <> tlaNone then
      ApplyLayout(FLayoutParentWidth, FLayoutParentHeight);
  end;
  Invalidate;
end;

procedure TTUIComponent.SetAlignment(AValue: TTUILayoutAlignment);
begin
  if FAlignment = AValue then
    exit;
  FAlignment := AValue;
  if FLayoutInitialized and (FBounds.Left = -1) and (FBounds.Top = -1) and
    (FBounds.Right = -1) and (FBounds.Bottom = -1) then begin
    FLayoutInitialized := False;
    SetLayoutParentSize(FLayoutParentWidth, FLayoutParentHeight, True);
  end;
  FLayoutBounds := FBounds;
  if FLayoutInitialized then begin
    FLayoutBaseParentWidth := FLayoutParentWidth;
    FLayoutBaseParentHeight := FLayoutParentHeight;
    ApplyLayout(FLayoutParentWidth, FLayoutParentHeight);
  end;
  Invalidate;
end;

procedure TTUIComponent.SetAnchors(AValue: TTUILayoutAnchors);
begin
  if FAnchors = AValue then
    exit;
  FAnchors := AValue;
  FLayoutBounds := FBounds;
  if FLayoutInitialized then begin
    FLayoutBaseParentWidth := FLayoutParentWidth;
    FLayoutBaseParentHeight := FLayoutParentHeight;
  end;
  Invalidate;
end;

procedure TTUIComponent.SetLayoutParentSize(AWidth, AHeight: Integer;
  AResetBase: Boolean);
begin
  AWidth := Max(0, AWidth);
  AHeight := Max(0, AHeight);
  if AResetBase or not FLayoutInitialized then begin
    FLayoutBaseParentWidth := AWidth;
    FLayoutBaseParentHeight := AHeight;
    if (FBounds.Left = -1) and
      (FBounds.Top = -1) and (FBounds.Right = -1) and
      (FBounds.Bottom = -1) then
      case FAlignment of
        tlaTop:
          FBounds := TRect.Create(0, 0, AWidth - 1, 0);
        tlaBottom:
          FBounds := TRect.Create(0, AHeight - 1, AWidth - 1,
            AHeight - 1);
        tlaLeft:
          FBounds := TRect.Create(0, 0, 0, AHeight - 1);
        tlaRight:
          FBounds := TRect.Create(AWidth - 1, 0, AWidth - 1,
            AHeight - 1);
        tlaClient:
          FBounds := TRect.Create(0, 0, AWidth - 1, AHeight - 1);
      end;
    FLayoutBounds := FBounds;
    FLayoutInitialized := True;
  end;
  FLayoutParentWidth := AWidth;
  FLayoutParentHeight := AHeight;
end;

procedure TTUIComponent.ApplyLayout(AParentWidth, AParentHeight: Integer);
var
  DeltaWidth, DeltaHeight, Left, Top, Right, Bottom: Integer;
begin
  SetLayoutParentSize(AParentWidth, AParentHeight, False);
  AParentWidth := Max(0, AParentWidth);
  AParentHeight := Max(0, AParentHeight);
  DeltaWidth := AParentWidth - FLayoutBaseParentWidth;
  DeltaHeight := AParentHeight - FLayoutBaseParentHeight;
  Left := FLayoutBounds.Left;
  Top := FLayoutBounds.Top;
  Right := FLayoutBounds.Right;
  Bottom := FLayoutBounds.Bottom;

  case FAlignment of
    tlaTop: begin
      Left := 0;
      Right := AParentWidth - 1;
    end;
    tlaBottom: begin
      Left := 0;
      Right := AParentWidth - 1;
      Inc(Top, DeltaHeight);
      Inc(Bottom, DeltaHeight);
    end;
    tlaLeft: begin
      Top := 0;
      Bottom := AParentHeight - 1;
    end;
    tlaRight: begin
      Top := 0;
      Bottom := AParentHeight - 1;
      Inc(Left, DeltaWidth);
      Inc(Right, DeltaWidth);
    end;
    tlaClient: begin
      Left := 0;
      Top := 0;
      Right := AParentWidth - 1;
      Bottom := AParentHeight - 1;
    end;
    tlaNone: begin
      if (tlaAnchorLeft in FAnchors) and
        (tlaAnchorRight in FAnchors) then
        Inc(Right, DeltaWidth)
      else if tlaAnchorRight in FAnchors then begin
        Inc(Left, DeltaWidth);
        Inc(Right, DeltaWidth);
      end else if not (tlaAnchorLeft in FAnchors) then begin
        Inc(Left, DeltaWidth div 2);
        Inc(Right, DeltaWidth div 2);
      end;

      if (tlaAnchorTop in FAnchors) and
        (tlaAnchorBottom in FAnchors) then
        Inc(Bottom, DeltaHeight)
      else if tlaAnchorBottom in FAnchors then begin
        Inc(Top, DeltaHeight);
        Inc(Bottom, DeltaHeight);
      end else if not (tlaAnchorTop in FAnchors) then begin
        Inc(Top, DeltaHeight div 2);
        Inc(Bottom, DeltaHeight div 2);
      end;
    end;
  end;

  FBounds := TRect.Create(Left, Top, Right, Bottom);
  FLayoutParentWidth := AParentWidth;
  FLayoutParentHeight := AParentHeight;
end;

procedure TTUIComponent.SetStates(AValue: TTUIComponentStates);
begin
  if FStates = AValue then
    exit;

  FStates := AValue;
  Refresh;
end;

constructor TTUIComponent.Create(const ATerminal: TTUITerminal);
begin
  inherited Create;

  FTerminal := ATerminal;
  FChildren := nil;
  FVisible := True;
  FBounds := InvisibleRect;
  FStates := [];
  FHandlesExternalEvents := False;
  FParent := nil;
  FAlignment := tlaNone;
  FAnchors := [tlaAnchorLeft, tlaAnchorTop];
  FLayoutBounds := FBounds;
  FLayoutBaseParentWidth := 0;
  FLayoutBaseParentHeight := 0;
  FLayoutParentWidth := 0;
  FLayoutParentHeight := 0;
  FLayoutInitialized := False;
end;

procedure TTUIComponent.Draw(constref ASurface: TTUISurface);
var
  i: SizeInt;
begin
  if not Visible then
    exit;

  Paint(ASurface);

  for i := Low(FChildren) to High(FChildren) do
    if FChildren[i].Visible then
      FChildren[i].Draw(ASurface);
end;

destructor TTUIContainer.Destroy;
var
  i: SizeInt;
begin
  for i := 0 to High(FChildren) do
    FChildren[i].Free;
  SetLength(FChildren, 0);
  inherited Destroy;
end;

procedure TTUIContainer.AddControl(AControl: TTUIComponent);
begin
  if not Assigned(AControl) or (AControl = Self) or
    (AControl.FTerminal <> FTerminal) or Assigned(AControl.FParent) then
    Exit;

  AControl.FParent := Self;
  SetLength(FChildren, Length(FChildren) + 1);
  FChildren[High(FChildren)] := AControl;
  Invalidate;
end;

function TTUIComponent.ProcessEvent(var AEvent: TTUIEvent): Boolean;
var
  i: SizeInt;
begin
  Result := False;

  if AEvent.Kind = teMouseMove then begin
    for i := Low(FChildren) to High(FChildren) do
      if FChildren[i].ProcessEvent(AEvent) then
        Result := True;
  end else
    for i := Low(FChildren) to High(FChildren) do
      if FChildren[i].ProcessEvent(AEvent) then
        exit(True);

  if not HandlesExternalEvents and (AEvent.Kind in [teMouseDown..teMouseDblClick]) and not MouseInside then begin
    States := States - [csHovered, csPressed];
    exit;
  end;

  Result := True;

  case AEvent.Kind of
    teClosed:
      Close;
    teKeyPressed:
      KeyPress(AEvent.Key, AEvent.ShiftState);
    teShiftStateChanged:
      ShiftStateChange(AEvent.Key, AEvent.ShiftState);
    teMouseDown: begin
      States := States + [csPressed];
      MouseDown(AEvent.MousePosition, AEvent.MouseButton, AEvent.MouseWheel);
    end;
    teMouseUp: begin
      States := States - [csPressed];
      MouseUp(AEvent.MousePosition, AEvent.MouseButton, AEvent.MouseWheel);
    end;
    teMouseMove: begin
      States := States + [csHovered];
      MouseMove(AEvent.MousePosition, AEvent.MouseButton, AEvent.MouseWheel);
    end;
    teMouseWheel:
      MouseWheel(AEvent.MousePosition, AEvent.MouseButton, AEvent.MouseWheel);
    teMouseDblClick:
      MouseDblClick(AEvent.MousePosition, AEvent.MouseButton, AEvent.MouseWheel);
    teResized: begin
      Resize(AEvent.Width, AEvent.Height);
      Invalidate;
    end;
  end;
end;

procedure TTUIComponent.Invalidate;
begin
  FTerminal.FNeedsRepaint := True;
end;

procedure TTUIComponent.Refresh;
begin
  Invalidate;
end;

function TTUIComponent.MouseInside: Boolean;
var
  Pt: TPoint;
begin
  Pt := FTerminal.FMousePosition;
  Result := (FBounds.Left <= Pt.X) and (Pt.X <= FBounds.Right) and
    (FBounds.Top <= Pt.Y) and (Pt.Y <= FBounds.Bottom);
end;

procedure TTUIComponent.Paint(constref ASurface: TTUISurface);
begin
  //
end;

procedure TTUIComponent.Close;
begin
  //
end;

procedure TTUIComponent.KeyPress(AKey: UnicodeChar; AShiftState: TShiftState);
begin
  //
end;

procedure TTUIComponent.ShiftStateChange(AKey: UnicodeChar;
  AShiftState: TShiftState);
begin
  //
end;

procedure TTUIComponent.MouseDown(AMousePosition: TPoint;
  AMouseButton: TTUITerminalMouseButtons; AMouseWheel: TTUITerminalMouseWheels);
begin
  //
end;

procedure TTUIComponent.MouseUp(AMousePosition: TPoint;
  AMouseButton: TTUITerminalMouseButtons; AMouseWheel: TTUITerminalMouseWheels);
begin
  //
end;

procedure TTUIComponent.MouseMove(AMousePosition: TPoint;
  AMouseButton: TTUITerminalMouseButtons; AMouseWheel: TTUITerminalMouseWheels);
begin
  //
end;

procedure TTUIComponent.MouseWheel(AMousePosition: TPoint;
  AMouseButton: TTUITerminalMouseButtons; AMouseWheel: TTUITerminalMouseWheels);
begin
  //
end;

procedure TTUIComponent.MouseDblClick(AMousePosition: TPoint;
  AMouseButton: TTUITerminalMouseButtons; AMouseWheel: TTUITerminalMouseWheels);
begin
  //
end;

procedure TTUIComponent.Resize(AWidth, AHeight: Integer);
begin
  ApplyLayout(AWidth, AHeight);
  Invalidate;
end;

{ TTUIControl }

constructor TTUIControl.Create(const ATerminal: TTUITerminal);
begin
  inherited Create(ATerminal);
  FEnabled := True;
  FBorderVisible := True;
  FFocused := False;
  FMousePressed := False;
  FOnClick := nil;
end;

procedure TTUIControl.SetEnabled(AValue: Boolean);
begin
  if FEnabled = AValue then
    exit;
  FEnabled := AValue;
  if not FEnabled then
    SetFocused(False);
  Invalidate;
end;

procedure TTUIControl.SetFocused(AValue: Boolean);
var
  OwnerComponent: TTUIComponent;
  ModalWindow: TTUIWindow;
begin
  if AValue then begin
    ModalWindow := FTerminal.FScreen.Windows.FindModalWindow;
    if Assigned(ModalWindow) then begin
      OwnerComponent := Parent;
      while Assigned(OwnerComponent) and
        not (OwnerComponent is TTUIWindow) do
        OwnerComponent := OwnerComponent.Parent;
      if (not Assigned(OwnerComponent)) or
        (TTUIWindow(OwnerComponent) <> ModalWindow) then
        Exit;
    end;
  end;

  if FFocused = AValue then begin
    if AValue then
      FTerminal.FFocusedControl := Self;
    if not AValue and (FTerminal.FFocusedControl = Self) then
      FTerminal.FFocusedControl := nil;
    exit;
  end;
  FFocused := AValue;
  if FFocused then begin
    States := States + [csActive];
    FTerminal.FFocusedControl := Self;
  end else begin
    States := States - [csActive, csPressed];
    if FTerminal.FFocusedControl = Self then
      FTerminal.FFocusedControl := nil;
  end;
end;

destructor TTUIControl.Destroy;
begin
  if FTerminal.FFocusedControl = Self then
    FTerminal.FFocusedControl := nil;
  inherited Destroy;
end;

procedure TTUIControl.ClearChildFocus;
var
  Root: TTUIComponent;
  procedure ClearFocusTree(AComponent: TTUIComponent);
  var
    i: SizeInt;
  begin
    if (AComponent <> Self) and (AComponent is TTUIControl) then
      TTUIControl(AComponent).SetFocused(False);
    for i := 0 to High(AComponent.Children) do
      ClearFocusTree(AComponent.Children[i]);
  end;
begin
  Root := Self;
  while Assigned(Root.Parent) do
    Root := Root.Parent;
  ClearFocusTree(Root);
end;

procedure TTUIControl.Activate;
begin
  if Assigned(FOnClick) then
    FOnClick(Self);
end;

procedure TTUIControl.HandleKey(AKey: UnicodeChar; AShiftState: TShiftState);
begin
end;

function TTUIControl.IsHandledKey(AKey: UnicodeChar): Boolean;
begin
  Result := False;
end;

function TTUIControl.ProcessChildrenEvent(var AEvent: TTUIEvent): Boolean;
var
  i: SizeInt;
begin
  Result := False;
  if AEvent.Kind = teMouseMove then begin
    for i := 0 to High(Children) do
      if Children[i].ProcessEvent(AEvent) then
        Result := True;
  end else
    for i := 0 to High(Children) do
      if Children[i].ProcessEvent(AEvent) then
        exit(True);
end;

procedure TTUIControl.SetBorderVisible(AValue: Boolean);
begin
  if FBorderVisible = AValue then
    exit;
  FBorderVisible := AValue;
  Invalidate;
end;

procedure TTUIControl.DrawFrame(constref ASurface: TTUISurface;
  ABackground, AForeground: TTUIColor; ALineType: TTUILineType);
var
  Pixel: TTUIPixel;
begin
  if (Bounds.Left > Bounds.Right) or (Bounds.Top > Bounds.Bottom) then
    exit;
  Pixel := TTUIPixel.Create(' ', [], AForeground, ABackground);
  if not FBorderVisible then begin
    ASurface.FillRect(Bounds, Pixel);
    exit;
  end;
  ASurface.Rectangle(Bounds, Pixel,
    TTUIPixel.Create(TUILineCodes[ALineType, lpTop], [], AForeground,
      ABackground), ALineType);
end;

function TTUIControl.TextPixel: TTUIPixel;
var
  FG, BG: TTUIColor;
begin
  FG := FTerminal.Theme.WindowForeground;
  BG := FTerminal.Theme.WindowBackground;
  if not Enabled then
    FG := FG.Darker(35)
  else if csHovered in States then
    FG := FTerminal.Theme.Accent;
  Result := TTUIPixel.Create(' ', [], FG, BG);
end;

function TTUIControl.ProcessEvent(var AEvent: TTUIEvent): Boolean;
var
  Inside: Boolean;
begin
  Result := ProcessChildrenEvent(AEvent);
  if Result then
    exit;

  if not Visible then
    exit;

  Inside := MouseInside;
  case AEvent.Kind of
    teMouseMove: begin
      if Enabled and Inside then
        States := States + [csHovered]
      else
        States := States - [csHovered];
      Result := Enabled and Inside;
    end;
    teMouseDown: begin
      if not Enabled or not Inside then
        exit;
      ClearChildFocus;
      SetFocused(True);
      FMousePressed := mbLeft in AEvent.MouseButton;
      if FMousePressed then
        States := States + [csPressed];
      MouseDown(AEvent.MousePosition, AEvent.MouseButton, AEvent.MouseWheel);
      Result := True;
    end;
    teMouseUp: begin
      if FMousePressed then begin
        FMousePressed := False;
        States := States - [csPressed];
        if Enabled and Inside then
          Activate;
        MouseUp(AEvent.MousePosition, AEvent.MouseButton, AEvent.MouseWheel);
        Result := True;
      end else if Enabled and Inside then
        Result := True;
    end;
    teMouseDblClick: begin
      if Enabled and Inside then begin
        MouseDblClick(AEvent.MousePosition, AEvent.MouseButton, AEvent.MouseWheel);
        Result := True;
      end;
    end;
    teMouseWheel: begin
      if Enabled and Inside then begin
        MouseWheel(AEvent.MousePosition, AEvent.MouseButton, AEvent.MouseWheel);
        Result := True;
      end;
    end;
    teKeyPressed: begin
      if Enabled and Focused and IsHandledKey(AEvent.Key) then begin
        HandleKey(AEvent.Key, AEvent.ShiftState);
        Result := True;
      end;
    end;
    teClosed:
      Close;
  end;
end;

{ TTUILabel }

constructor TTUILabel.Create(const ATerminal: TTUITerminal;
  const ACaption: UnicodeString);
begin
  inherited Create(ATerminal);
  FCaption := ACaption;
  FTextAlignment := staLeft;
  HandlesExternalEvents := False;
end;

procedure TTUILabel.SetCaption(const AValue: UnicodeString);
begin
  if FCaption = AValue then
    exit;
  FCaption := AValue;
  Invalidate;
end;

procedure TTUILabel.SetTextAlignment(AValue: TTUISurfaceTextAlignment);
begin
  if FTextAlignment = AValue then
    exit;
  FTextAlignment := AValue;
  Invalidate;
end;

procedure TTUILabel.Paint(constref ASurface: TTUISurface);
var
  Pixel: TTUIPixel;
begin
  Pixel := TextPixel;
  ASurface.WriteText(FCaption, Bounds, Pixel, FTextAlignment);
end;

{ TTUIBreadcrumb }

constructor TTUIBreadcrumb.Create(const ATerminal: TTUITerminal);
begin
  inherited Create(ATerminal);
  FPath := '';
  FSegmentPaths := nil;
  FSegmentNames := nil;
  FSegmentLeft := nil;
  FSegmentRight := nil;
  FSeparatorLeft := nil;
  FSeparatorRight := nil;
  FHoveredSegment := -1;
  FHoveredSeparator := -1;
  FOnNavigate := nil;
  FPopupMenu := TTUIMenu.Create(ATerminal);
  HandlesExternalEvents := False;
end;

destructor TTUIBreadcrumb.Destroy;
begin
  if FTerminal.FScreen.PopupMenusManager.CurrentItems =
    FPopupMenu.ItemsPointer then
    FTerminal.FScreen.PopupMenusManager.Hide;
  FPopupMenu.Free;
  inherited Destroy;
end;

procedure TTUIBreadcrumb.AddSegment(const AName, APath: UnicodeString);
var
  Index: SizeInt;
begin
  Index := Length(FSegmentNames);
  SetLength(FSegmentNames, Index + 1);
  SetLength(FSegmentPaths, Index + 1);
  SetLength(FSegmentLeft, Index + 1);
  SetLength(FSegmentRight, Index + 1);
  SetLength(FSeparatorLeft, Index + 1);
  SetLength(FSeparatorRight, Index + 1);
  FSegmentNames[Index] := AName;
  FSegmentPaths[Index] := APath;
  FSegmentLeft[Index] := -1;
  FSegmentRight[Index] := -1;
  FSeparatorLeft[Index] := -1;
  FSeparatorRight[Index] := -1;
end;

procedure TTUIBreadcrumb.SetPath(const AValue: UnicodeString);
var
  RootPath, CurrentPath, RemainingPath, Segment, NextPath: UnicodeString;
  SeparatorPosition: SizeInt;
begin
  if FPath = AValue then
    Exit;
  FPath := AValue;
  FSegmentPaths := nil;
  FSegmentNames := nil;
  FSegmentLeft := nil;
  FSegmentRight := nil;
  FSeparatorLeft := nil;
  FSeparatorRight := nil;
  FHoveredSegment := -1;
  FHoveredSeparator := -1;

  RootPath := ExtractFileDrive(FPath);
  if RootPath <> '' then
    RootPath := RootPath + DirectorySeparator
  else if (FPath <> '') and (FPath[1] = DirectorySeparator) then
    RootPath := DirectorySeparator;
  CurrentPath := RootPath;
  if RootPath <> '' then
    AddSegment(RootPath, RootPath);

  RemainingPath := Copy(FPath, Length(RootPath) + 1, MaxInt);
  while RemainingPath <> '' do begin
    SeparatorPosition := Pos(DirectorySeparator, RemainingPath);
    if SeparatorPosition = 0 then begin
      Segment := RemainingPath;
      RemainingPath := '';
    end else begin
      Segment := Copy(RemainingPath, 1, SeparatorPosition - 1);
      Delete(RemainingPath, 1, SeparatorPosition);
    end;
    if Segment = '' then
      Continue;
    if CurrentPath = '' then
      NextPath := Segment
    else
      NextPath := IncludeTrailingPathDelimiter(CurrentPath) + Segment;
    AddSegment(Segment, NextPath);
    CurrentPath := NextPath;
  end;
  Invalidate;
end;

function TTUIBreadcrumb.SeparatorAt(const APosition: TPoint): SizeInt;
var
  i: SizeInt;
begin
  Result := -1;
  if (APosition.Y < Bounds.Top) or (APosition.Y > Bounds.Bottom) then
    Exit;
  for i := 0 to High(FSeparatorLeft) do
    if (FSeparatorLeft[i] >= 0) and
      (APosition.X - Bounds.Left >= FSeparatorLeft[i]) and
      (APosition.X - Bounds.Left <= FSeparatorRight[i]) then
      Exit(i);
end;

function NavigateBreadcrumbMenuItem(AObject: TObject): Boolean;
begin
  Result := False;
  if not (AObject is TTUIBreadcrumbMenuItem) then
    Exit;
  if Assigned(TTUIBreadcrumbMenuItem(AObject).Breadcrumb.FOnNavigate) then
    TTUIBreadcrumbMenuItem(AObject).Breadcrumb.FOnNavigate(
      TTUIBreadcrumbMenuItem(AObject).Breadcrumb,
      TTUIBreadcrumbMenuItem(AObject).Path);
  Result := True;
end;

procedure TTUIBreadcrumb.OpenSeparatorMenu(AIndex: SizeInt);
var
  Search: TSearchRec;
  SearchResult: Integer;
  ParentPath: UnicodeString;
  PopupX: SizeInt;
  Item: TTUIBreadcrumbMenuItem;
begin
  if (AIndex < 0) or (AIndex >= Length(FSegmentPaths)) then
    Exit;
  ParentPath := FSegmentPaths[AIndex];
  FTerminal.FScreen.PopupMenusManager.Hide;
  FPopupMenu.ClearItems;
  SearchResult := FindFirst(IncludeTrailingPathDelimiter(ParentPath) + '*'{%H-},
    faDirectory, Search);
  if SearchResult = 0 then begin
    try
      repeat
        if (Search.Name <> '.') and (Search.Name <> '..') and
          ((Search.Attr and faDirectory) <> 0) then begin
          Item := TTUIBreadcrumbMenuItem.Create(nil);
          Item.Caption := Search.Name;
          Item.Breadcrumb := Self;
          Item.Path := IncludeTrailingPathDelimiter(ParentPath) + Search.Name;
          Item.OnExecute := @NavigateBreadcrumbMenuItem;
          FPopupMenu.AddItem(Item);
        end;
      until FindNext(Search) <> 0;
    finally
      SysUtils.FindClose(Search);
    end;
  end;
  if Length(FPopupMenu.Items.Items) > 0 then begin
    PopupX := Bounds.Left + FSeparatorLeft[AIndex] + 1;
    FTerminal.FScreen.PopupMenusManager.Popup(PopupX,
      Bounds.Bottom + 1, FPopupMenu.ItemsPointer);
  end;
end;

function TTUIBreadcrumb.SegmentAt(const APosition: TPoint): SizeInt;
var
  i: SizeInt;
begin
  Result := -1;
  if (APosition.Y < Bounds.Top) or (APosition.Y > Bounds.Bottom) then
    Exit;
  for i := 0 to High(FSegmentNames) do begin
    if (FSegmentLeft[i] >= 0) and
      (APosition.X - Bounds.Left >= FSegmentLeft[i]) and
      (APosition.X - Bounds.Left <= FSegmentRight[i]) then
      Exit(i);
  end;
end;

function TTUIBreadcrumb.ProcessEvent(var AEvent: TTUIEvent): Boolean;
var
  SegmentIndex, SeparatorIndex: SizeInt;
begin
  if AEvent.Kind = teMouseMove then begin
    SegmentIndex := SegmentAt(AEvent.MousePosition);
    SeparatorIndex := SeparatorAt(AEvent.MousePosition);
    if (FHoveredSegment <> SegmentIndex) or
      (FHoveredSeparator <> SeparatorIndex) then begin
      FHoveredSegment := SegmentIndex;
      FHoveredSeparator := SeparatorIndex;
      Invalidate;
    end;
  end;
  Result := inherited ProcessEvent(AEvent);
  if Result and (AEvent.Kind = teMouseDown) and
    (mbLeft in AEvent.MouseButton) then begin
    SegmentIndex := SegmentAt(AEvent.MousePosition);
    if (SegmentIndex >= 0) and Assigned(FOnNavigate) then
      FOnNavigate(Self, FSegmentPaths[SegmentIndex]);
    if SegmentIndex < 0 then begin
      SeparatorIndex := SeparatorAt(AEvent.MousePosition);
      if SeparatorIndex >= 0 then
        OpenSeparatorMenu(SeparatorIndex);
    end;
  end;
end;

procedure TTUIBreadcrumb.Paint(constref ASurface: TTUISurface);
var
  i, CurrentX, StartSegment, AvailableWidth, TotalWidth,
    SegmentWidth, DisplayWidth: SizeInt;
  TextY: SizeInt;
  ShowRoot: Boolean;
  Pixel: TTUIPixel;
  TextBounds: TRect;
  SegmentText: UnicodeString;

  procedure DrawSegment(AIndex: SizeInt);
  var
    SegmentPixel: TTUIPixel;
  begin
    if CurrentX > Bounds.Right - 1 then
      Exit;
    SegmentText := StringReplace(FSegmentNames[AIndex], '&', '&&',
      [rfReplaceAll]);
    DisplayWidth := Min(Length(SegmentText),
      Max(0, Bounds.Right - CurrentX));
    SegmentText := Copy(SegmentText, 1, DisplayWidth);
    if DisplayWidth <= 0 then
      Exit;
    FSegmentLeft[AIndex] := CurrentX - Bounds.Left;
    FSegmentRight[AIndex] := CurrentX + DisplayWidth - 1 - Bounds.Left;
    SegmentPixel := Pixel;
    if AIndex = FHoveredSegment then begin
      SegmentPixel.Background := FTerminal.Theme.MenuSelectedBackground;
      SegmentPixel.Foreground :=
        FTerminal.Theme.MenuSelectedBackground.AutoLight(90);
    end;
    TextBounds := TRect.Create(CurrentX, TextY,
      CurrentX + DisplayWidth - 1, TextY);
    ASurface.FillRect(TRect.Create(CurrentX, TextY,
      CurrentX + DisplayWidth - 1, TextY), SegmentPixel);
    ASurface.WriteText(SegmentText, TextBounds, SegmentPixel);
    Inc(CurrentX, DisplayWidth);
  end;

  procedure DrawSeparator(AIndex: SizeInt);
  var
    SeparatorPixel: TTUIPixel;
  begin
    if CurrentX > Bounds.Right - 1 then
      Exit;
    FSeparatorLeft[AIndex] := CurrentX - Bounds.Left;
    FSeparatorRight[AIndex] := Min(CurrentX + 2, Bounds.Right - 1) -
      Bounds.Left;
    SeparatorPixel := Pixel;
    if AIndex = FHoveredSeparator then begin
      SeparatorPixel.Background := FTerminal.Theme.MenuSelectedBackground;
      SeparatorPixel.Foreground :=
        FTerminal.Theme.MenuSelectedBackground.AutoLight(90);
    end;
    TextBounds := TRect.Create(CurrentX, TextY,
      Min(CurrentX + 2, Bounds.Right - 1), TextY);
    ASurface.FillRect(TextBounds, SeparatorPixel);
    if CurrentX + 1 <= Bounds.Right - 1 then begin
      SeparatorPixel.Code := '>';
      ASurface.UpdatePixel(CurrentX + 1, TextY, SeparatorPixel);
    end;
    Inc(CurrentX, 3);
  end;

begin
  Pixel := TextPixel;
  DrawFrame(ASurface, FTerminal.Theme.WindowBackground,
    FTerminal.Theme.WindowBorder);
  TextY := Bounds.Top + 1;
  ASurface.FillRect(TRect.Create(Bounds.Left + 1, TextY,
    Bounds.Right - 1, TextY), Pixel);
  for i := 0 to High(FSegmentNames) do begin
    FSegmentLeft[i] := -1;
    FSegmentRight[i] := -1;
  end;
  for i := 0 to High(FSeparatorLeft) do begin
    FSeparatorLeft[i] := -1;
    FSeparatorRight[i] := -1;
  end;
  CurrentX := Bounds.Left + 1;
  TotalWidth := 0;
  for i := 0 to High(FSegmentNames) do begin
    Inc(TotalWidth, Length(FSegmentNames[i]));
    if i > 0 then
      Inc(TotalWidth, 3);
  end;
  AvailableWidth := Bounds.Right - Bounds.Left - 1;
  StartSegment := 0;
  while (StartSegment < High(FSegmentNames)) and
    (TotalWidth > AvailableWidth) do begin
    Dec(TotalWidth, Length(FSegmentNames[StartSegment]) + 3);
    Inc(StartSegment);
  end;

  ShowRoot := False;
  if StartSegment > 0 then begin
    SegmentWidth := Length(FSegmentNames[0]) + 3 + TotalWidth;
    ShowRoot := SegmentWidth <= AvailableWidth;
  end;
  if ShowRoot then begin
    DrawSegment(0);
    DrawSeparator(0);
  end;
  for i := StartSegment to High(FSegmentNames) do begin
    if i > StartSegment then
      DrawSeparator(i - 1);
    DrawSegment(i);
  end;
end;

{ TTUIButton }

constructor TTUIButton.Create(const ATerminal: TTUITerminal;
  const ACaption: UnicodeString);
begin
  inherited Create(ATerminal);
  FCaption := ACaption;
end;

procedure TTUIButton.SetCaption(const AValue: UnicodeString);
begin
  if FCaption = AValue then
    exit;
  FCaption := AValue;
  if Parent is TTUIToolBar then
    TTUIToolBar(Parent).UpdateLayout;
  Invalidate;
end;

function TTUIButton.IsHandledKey(AKey: UnicodeChar): Boolean;
begin
  Result := (AKey = #10) or (AKey = #13) or (AKey = ' ');
end;

procedure TTUIButton.HandleKey(AKey: UnicodeChar; AShiftState: TShiftState);
begin
  Activate;
end;

procedure TTUIButton.Paint(constref ASurface: TTUISurface);
var
  Foreground, Background, Border: TTUIColor;
  Pixel: TTUIPixel;
  TextBounds: TRect;
  ButtonRow: SizeInt;
  IsPressed: Boolean;
begin
  IsPressed := csPressed in States;
  Background := FTerminal.Theme.MenuBackground;
  Foreground := FTerminal.Theme.MenuForeground;
  Border := FTerminal.Theme.WindowBorder;
  if not Enabled then begin
    Foreground := FTerminal.Theme.MenuDisabledForeground;
  end else if IsPressed then begin
    Background := FTerminal.Theme.MenuSelectedBackground;
    Foreground := Background.AutoLight(90);
    Border := FTerminal.Theme.Accent;
  end else if (csHovered in States) or Focused then begin
    Background := FTerminal.Theme.Accent;
    Foreground := Background.AutoLight(90);
    Border := FTerminal.Theme.Accent;
  end;
  Pixel := TTUIPixel.Create(' ', [], Foreground, Background);
  ButtonRow := Bounds.Top + Bounds.Height div 2;
  ASurface.FillRect(TRect.Create(Bounds.Left, ButtonRow, Bounds.Right,
    ButtonRow), Pixel);
  if Bounds.Width >= 2 then begin
    Pixel.Code := '[';
    Pixel.Foreground := Border;
    ASurface.UpdatePixel(Bounds.Left, ButtonRow, Pixel);
    Pixel.Code := ']';
    ASurface.UpdatePixel(Bounds.Right, ButtonRow, Pixel);
  end;
  TextBounds := TRect.Create(Bounds.Left + 2, ButtonRow,
    Bounds.Right - 1, ButtonRow);
  Pixel := TTUIPixel.Create(' ', [], Foreground, Background);
  ASurface.WriteText(Caption, TextBounds, Pixel, staCenter, stlTop);
end;

{ TTUITextBox }

constructor TTUITextBox.Create(const ATerminal: TTUITerminal;
  const AText: UnicodeString);
begin
  inherited Create(ATerminal);
  FText := AText;
  FCaret := Length(FText);
  FSelectionStart := FCaret;
  FSelectionActive := False;
  FSelectingMouse := False;
end;

procedure TTUITextBox.SetText(const AValue: UnicodeString);
begin
  if FText = AValue then
    exit;
  FText := AValue;
  FCaret := Length(FText);
  FSelectionStart := FCaret;
  FSelectionActive := False;
  Invalidate;
end;

function TTUITextBox.GetSelectedText: UnicodeString;
var
  StartAt, EndAt: SizeInt;
begin
  Result := '';
  if not HasSelection then
    Exit;
  StartAt := Min(FSelectionStart, FCaret);
  EndAt := Max(FSelectionStart, FCaret);
  Result := Copy(FText, StartAt + 1, EndAt - StartAt);
end;

function TTUITextBox.HasSelection: Boolean;
begin
  Result := FSelectionActive and (FCaret <> FSelectionStart);
end;

procedure TTUITextBox.DeleteSelection;
var
  StartAt, EndAt: SizeInt;
begin
  if not HasSelection then
    Exit;
  StartAt := Min(FSelectionStart, FCaret);
  EndAt := Max(FSelectionStart, FCaret);
  Delete(FText, StartAt + 1, EndAt - StartAt);
  FCaret := StartAt;
  FSelectionStart := FCaret;
  FSelectionActive := False;
end;

function TTUITextBox.IsHandledKey(AKey: UnicodeChar): Boolean;
begin
  Result := (AKey = #8) or (AKey = #13) or (AKey = TUIKeyEnd) or
    (AKey = TUIKeyHome) or (AKey = TUIKeyDelete) or (AKey = #127) or
    (AKey = #$F702) or (AKey = #$F703) or
    (Ord(AKey) >= 32);
end;

procedure TTUITextBox.HandleKey(AKey: UnicodeChar; AShiftState: TShiftState);
var
  StartAt, EndAt: SizeInt;
  IsNavigation, ReplacedSelection: Boolean;
begin
  if AKey = #1 then begin
    SelectAll;
    Exit;
  end;
  IsNavigation := (AKey = #$F702) or (AKey = #$F703) or
    (AKey = TUIKeyEnd) or (AKey = TUIKeyHome);
  if IsNavigation then begin
    if (ssShift in AShiftState) and not FSelectionActive then begin
      FSelectionStart := FCaret;
      FSelectionActive := True;
    end else if not (ssShift in AShiftState) then begin
      if HasSelection then begin
        StartAt := Min(FSelectionStart, FCaret);
        EndAt := Max(FSelectionStart, FCaret);
        if (AKey = #$F703) or (AKey = TUIKeyHome) then
          FCaret := StartAt
        else
          FCaret := EndAt;
      end;
      FSelectionStart := FCaret;
      FSelectionActive := False;
    end;
    case AKey of
      #$F703: FCaret := Max(0, FCaret - 1);
      #$F702: FCaret := Min(Length(FText), FCaret + 1);
      TUIKeyEnd: FCaret := Length(FText);
      TUIKeyHome: FCaret := 0;
    end;
    Invalidate;
    Exit;
  end;

  ReplacedSelection := HasSelection and
    ((AKey = #8) or (AKey = TUIKeyDelete) or (AKey = #127) or
     ((Ord(AKey) >= 32) and (AKey <> #127)));
  if ReplacedSelection then
    DeleteSelection
  else
    FSelectionActive := False;

  case AKey of
    #8, #127:
      if not ReplacedSelection and (FCaret > 0) then begin
        Delete(FText, FCaret, 1);
        Dec(FCaret);
      end;
    TUIKeyDelete:
      if not ReplacedSelection and (FCaret < Length(FText)) then
        Delete(FText, FCaret + 1, 1);
    #13:
      exit;
  else
    if Ord(AKey) >= 32 then begin
      Insert(AKey, FText, FCaret + 1);
      Inc(FCaret);
    end;
  end;
  FSelectionStart := FCaret;
  Invalidate;
end;

function TTUITextBox.ProcessEvent(var AEvent: TTUIEvent): Boolean;
var
  VisibleWidth, StartAt: SizeInt;
  OwnerComponent: TTUIComponent;
  OwnerWindow: TTUIWindow;
begin
  if Enabled and FSelectingMouse and
    (AEvent.Kind = teMouseMove) then begin
    VisibleWidth := Max(0, Bounds.Width - 2);
    StartAt := Max(0, FSelectionStart - VisibleWidth + 1);
    FCaret := EnsureRange(StartAt + AEvent.MousePosition.X - Bounds.Left - 1,
      0, Length(FText));
    FSelectionActive := FCaret <> FSelectionStart;
    Invalidate;
    Exit(True);
  end;
  Result := inherited ProcessEvent(AEvent);
  if Result and (AEvent.Kind = teMouseDown) and MouseInside and
    (mbLeft in AEvent.MouseButton) then begin
    VisibleWidth := Max(0, Bounds.Width - 2);
    StartAt := Max(0, FCaret - VisibleWidth + 1);
    FCaret := EnsureRange(StartAt + AEvent.MousePosition.X - Bounds.Left - 1,
      0, Length(FText));
    FSelectionStart := FCaret;
    FSelectionActive := False;
    FSelectingMouse := True;
    Invalidate;
    OwnerComponent := Parent;
    while Assigned(OwnerComponent) and not (OwnerComponent is TTUIWindow) do
      OwnerComponent := OwnerComponent.Parent;
    if Assigned(OwnerComponent) then begin
      OwnerWindow := TTUIWindow(OwnerComponent);
      if Assigned(OwnerWindow.FManager) then
        OwnerWindow.FManager.FSelectionControl := Self;
    end;
  end else if (AEvent.Kind = teMouseUp) and FSelectingMouse then begin
    FSelectingMouse := False;
    Result := True;
  end;
end;

procedure TTUITextBox.Paint(constref ASurface: TTUISurface);
var
  Pixel: TTUIPixel;
  TextBounds: TRect;
  StartAt, VisibleWidth, CaretX, Column, SelectionStart, SelectionEnd: SizeInt;
  CaretPixel: TTUIPixel;
begin
  DrawFrame(ASurface, FTerminal.Theme.WindowBackground,
    FTerminal.Theme.WindowBorder);
  TextBounds := Bounds;
  Inc(TextBounds.Left);
  Dec(TextBounds.Right);
  Inc(TextBounds.Top);
  Dec(TextBounds.Bottom);
  Pixel := TextPixel;
  VisibleWidth := Max(0, TextBounds.Width);
  StartAt := Max(0, FCaret - VisibleWidth + 1);
  if (TextBounds.Left <= TextBounds.Right) and
    (TextBounds.Top <= TextBounds.Bottom) then begin
    ASurface.WriteText(Copy(FText, StartAt + 1, VisibleWidth), TextBounds, Pixel);
    if HasSelection then begin
      SelectionStart := Max(StartAt, Min(FSelectionStart, FCaret));
      SelectionEnd := Min(StartAt + VisibleWidth,
        Max(FSelectionStart, FCaret));
      for Column := SelectionStart to SelectionEnd - 1 do begin
        if Column < Length(FText) then
          CaretPixel := TTUIPixel.Create(FText[Column + 1], [],
            FTerminal.Theme.WindowForeground, FTerminal.Theme.Accent)
        else
          CaretPixel := TTUIPixel.Create(' ', [],
            FTerminal.Theme.WindowForeground, FTerminal.Theme.Accent);
        ASurface.UpdatePixel(TextBounds.Left + Column - StartAt,
          TextBounds.Top, CaretPixel);
      end;
    end;
    CaretX := FCaret - StartAt;
    if Focused and (CaretX >= 0) and (CaretX < VisibleWidth) then begin
      if FCaret < Length(FText) then
        CaretPixel := TTUIPixel.Create(FText[FCaret + 1], [],
          FTerminal.Theme.WindowBackground, FTerminal.Theme.Accent)
      else
        CaretPixel := TTUIPixel.Create(' ', [],
          FTerminal.Theme.WindowBackground, FTerminal.Theme.Accent);
      ASurface.UpdatePixel(TextBounds.Left + CaretX, TextBounds.Top, CaretPixel);
    end;
  end;
end;

procedure TTUITextBox.SelectAll;
begin
  FSelectionStart := 0;
  FCaret := Length(FText);
  FSelectionActive := True;
  Invalidate;
end;

procedure TTUITextBox.CopySelection;
begin
  if CanCopy then
    FTerminal.Clipboard := SelectedText;
end;

procedure TTUITextBox.CutSelection;
begin
  if not CanCut then
    Exit;
  CopySelection;
  DeleteSelection;
  Invalidate;
end;

procedure TTUITextBox.DeleteSelectedText;
begin
  if not HasSelection then
    Exit;
  DeleteSelection;
  Invalidate;
end;

procedure TTUITextBox.PasteText(const AText: UnicodeString);
var
  PasteValue: UnicodeString;
begin
  if AText = '' then
    Exit;
  PasteValue := StringReplace(AText, #13#10, ' ', [rfReplaceAll]);
  PasteValue := StringReplace(PasteValue, #13, ' ', [rfReplaceAll]);
  PasteValue := StringReplace(PasteValue, #10, ' ', [rfReplaceAll]);
  if HasSelection then
    DeleteSelection;
  Insert(PasteValue, FText, FCaret + 1);
  Inc(FCaret, Length(PasteValue));
  FSelectionStart := FCaret;
  Invalidate;
end;

function TTUITextBox.CanCut: Boolean;
begin
  Result := HasSelection;
end;

function TTUITextBox.CanCopy: Boolean;
begin
  Result := HasSelection;
end;

function TTUITextBox.CanPaste: Boolean;
begin
  Result := FTerminal.Clipboard <> '';
end;

function TTUITextBox.CanSelectAll: Boolean;
begin
  Result := FText <> '';
end;

{ TTUIMemo }

constructor TTUIMemo.Create(const ATerminal: TTUITerminal);
begin
  inherited Create(ATerminal);
  FLines := nil;
  SetLength(FLines, 1);
  FLines[0] := '';
  SetLength(FLineForegrounds, 1);
  FLineForegrounds[0] := tclTransparent;
  SetLength(FLineTextStyles, 1);
  FLineTextStyles[0] := [];
  FSelectionX := 0;
  FSelectionY := 0;
  FSelectionActive := False;
  FSelectingMouse := False;
  FScrollOffset := 0;
  FHorizontalOffset := 0;
  FScrollBarDragOffset := 0;
  FDraggingVerticalScrollBar := False;
  FDraggingHorizontalScrollBar := False;
  FFileName := '';
  FModified := False;
end;

function TTUIMemo.GetLine(AIndex: SizeInt): UnicodeString;
begin
  if (AIndex < 0) or (AIndex >= Length(FLines)) then
    Exit('');
  Result := FLines[AIndex];
end;

procedure TTUIMemo.SetLine(AIndex: SizeInt; const AValue: UnicodeString);
begin
  if (AIndex < 0) or (AIndex >= Length(FLines)) then
    Exit;
  if FLines[AIndex] = AValue then
    Exit;
  FLines[AIndex] := AValue;
  FModified := True;
  Invalidate;
end;

function TTUIMemo.GetLineCount: SizeInt;
begin
  Result := Length(FLines);
end;

procedure TTUIMemo.ResetLineFormatting;
var
  i: SizeInt;
begin
  SetLength(FLineForegrounds, Length(FLines));
  SetLength(FLineTextStyles, Length(FLines));
  for i := 0 to High(FLines) do begin
    FLineForegrounds[i] := tclTransparent;
    FLineTextStyles[i] := [];
  end;
end;

function TTUIMemo.GetText: UnicodeString;
var
  i: SizeInt;
begin
  Result := '';
  for i := 0 to High(FLines) do begin
    if i > 0 then
      Result += #10;
    Result += FLines[i];
  end;
end;

procedure TTUIMemo.SetText(const AValue: UnicodeString);
var
  i, LineStart: SizeInt;
begin
  if GetText = AValue then
    Exit;
  SetLength(FLines, 0);
  LineStart := 1;
  i := 1;
  while i <= Length(AValue) do begin
    if AValue[i] in [#10, #13] then begin
      SetLength(FLines, Length(FLines) + 1);
      FLines[High(FLines)] := Copy(AValue, LineStart, i - LineStart);
      if (AValue[i] = #13) and (i < Length(AValue)) and
        (AValue[i + 1] = #10) then
        Inc(i);
      LineStart := i + 1;
    end;
    Inc(i);
  end;
  SetLength(FLines, Length(FLines) + 1);
  FLines[High(FLines)] := Copy(AValue, LineStart, MaxInt);
  ResetLineFormatting;
  FModified := True;
  ClearSelection;
  FCaretX := 0;
  FCaretY := 0;
  FScrollOffset := 0;
  FHorizontalOffset := 0;
  Invalidate;
end;

procedure TTUIMemo.SetFileName(const AValue: UnicodeString);
begin
  if FFileName = AValue then
    Exit;
  FFileName := AValue;
  Invalidate;
end;

function TTUIMemo.HasSelection: Boolean;
begin
  Result := FSelectionActive and
    ((FCaretX <> FSelectionX) or (FCaretY <> FSelectionY));
end;

function TTUIMemo.GetSelectedText: UnicodeString;
var
  StartX, StartY, EndX, EndY, i: SizeInt;
begin
  Result := '';
  if not HasSelection then
    exit;

  StartX := FSelectionX;
  StartY := FSelectionY;
  EndX := FCaretX;
  EndY := FCaretY;
  if (StartY > EndY) or ((StartY = EndY) and (StartX > EndX)) then begin
    specialize Swap<SizeInt>(StartX, EndX);
    specialize Swap<SizeInt>(StartY, EndY);
  end;
  if StartY = EndY then
    exit(Copy(FLines[StartY], StartX + 1, EndX - StartX));

  Result := Copy(FLines[StartY], StartX + 1, MaxInt) + #10;
  for i := StartY + 1 to EndY - 1 do
    Result += FLines[i] + #10;
  Result += Copy(FLines[EndY], 1, EndX);
end;

procedure TTUIMemo.ClearSelection;
begin
  FSelectionActive := False;
end;

procedure TTUIMemo.DeleteSelection;
var
  StartX, StartY, EndX, EndY: SizeInt;
  StartLine, EndLine: UnicodeString;
begin
  if not HasSelection then
    exit;

  StartX := FSelectionX;
  StartY := FSelectionY;
  EndX := FCaretX;
  EndY := FCaretY;
  if (StartY > EndY) or ((StartY = EndY) and (StartX > EndX)) then begin
    specialize Swap<SizeInt>(StartX, EndX);
    specialize Swap<SizeInt>(StartY, EndY);
  end;

  StartLine := FLines[StartY];
  EndLine := FLines[EndY];
  FLines[StartY] := Copy(StartLine, 1, StartX) +
    Copy(EndLine, EndX + 1, MaxInt);
  if EndY > StartY then
    System.Delete(FLines, StartY + 1, EndY - StartY);
  ResetLineFormatting;
  FCaretX := StartX;
  FCaretY := StartY;
  FModified := True;
  ClearSelection;
end;

function TTUIMemo.IsSelectedPosition(AX, AY: SizeInt): Boolean;
var
  StartX, StartY, EndX, EndY: SizeInt;
begin
  Result := False;
  if not HasSelection then
    exit;

  StartX := FSelectionX;
  StartY := FSelectionY;
  EndX := FCaretX;
  EndY := FCaretY;
  if (StartY > EndY) or ((StartY = EndY) and (StartX > EndX)) then begin
    specialize Swap<SizeInt>(StartX, EndX);
    specialize Swap<SizeInt>(StartY, EndY);
  end;

  if (AY < StartY) or (AY > EndY) then
    exit;
  if StartY = EndY then
    exit((AY = StartY) and (AX >= StartX) and (AX < EndX));
  if AY = StartY then
    exit(AX >= StartX);
  if AY = EndY then
    exit(AX < EndX);
  Result := True;
end;

function TTUIMemo.IsHandledKey(AKey: UnicodeChar): Boolean;
begin
  Result := (AKey = #1) or (AKey = #8) or (AKey = #10) or (AKey = #13) or
    (AKey = TUIKeyDelete) or (AKey = #127) or
    (AKey = #$F700) or (AKey = #$F701) or
    (AKey = #$F702) or (AKey = #$F703) or
    (AKey = TUIKeyEnd) or (AKey = TUIKeyHome) or
    (Ord(AKey) >= 32);
end;

procedure TTUIMemo.HandleKey(AKey: UnicodeChar; AShiftState: TShiftState);
var
  Line, NextLine: UnicodeString;
  i, StartX, StartY, EndX, EndY: SizeInt;
  IsNavigation, ReplacedSelection: Boolean;
begin
  if FReadOnly and not ((AKey = #$F700) or (AKey = #$F701) or
    (AKey = #$F702) or (AKey = #$F703) or
    (AKey = TUIKeyEnd) or (AKey = TUIKeyHome)) then
    exit;
  ReplacedSelection := False;
  if AKey = #1 then begin
    FSelectionX := 0;
    FSelectionY := 0;
    FCaretY := High(FLines);
    FCaretX := Length(FLines[FCaretY]);
    FSelectionActive := True;
  end else begin
    IsNavigation := (AKey = #$F700) or (AKey = #$F701) or
      (AKey = #$F702) or (AKey = #$F703) or
      (AKey = TUIKeyEnd) or (AKey = TUIKeyHome);
    if IsNavigation and HasSelection and not (ssShift in AShiftState) then begin
      if (AKey = #$F703) or (AKey = TUIKeyHome) then begin
        StartX := FSelectionX;
        StartY := FSelectionY;
        EndX := FCaretX;
        EndY := FCaretY;
        if (StartY > EndY) or ((StartY = EndY) and (StartX > EndX)) then begin
          specialize Swap<SizeInt>(StartX, EndX);
          specialize Swap<SizeInt>(StartY, EndY);
        end;
        FCaretX := StartX;
        FCaretY := StartY;
      end else if (AKey = #$F702) or (AKey = TUIKeyEnd) then begin
        StartX := FSelectionX;
        StartY := FSelectionY;
        EndX := FCaretX;
        EndY := FCaretY;
        if (StartY > EndY) or ((StartY = EndY) and (StartX > EndX)) then begin
          specialize Swap<SizeInt>(StartX, EndX);
          specialize Swap<SizeInt>(StartY, EndY);
        end;
        FCaretX := EndX;
        FCaretY := EndY;
      end else if AKey = #$F700 then
        FCaretY := Max(0, FCaretY - 1)
      else if AKey = #$F701 then
        FCaretY := Min(High(FLines), FCaretY + 1);
      if (AKey = #$F700) or (AKey = #$F701) then
        FCaretX := Min(FCaretX, Length(FLines[FCaretY]));
      if FCaretY < FScrollOffset then
        FScrollOffset := FCaretY
      else if FCaretY >= FScrollOffset + Max(1, GetVisibleRows) then
        FScrollOffset := FCaretY - Max(1, GetVisibleRows) + 1;
      FScrollOffset := Min(FScrollOffset, GetVerticalScrollRange);
      if FCaretX < FHorizontalOffset then
        FHorizontalOffset := FCaretX
      else if FCaretX >= FHorizontalOffset + Max(1, GetVisibleColumns) then
        FHorizontalOffset := FCaretX - Max(1, GetVisibleColumns) + 1;
      FHorizontalOffset := Min(FHorizontalOffset, GetHorizontalScrollRange);
      ClearSelection;
      Invalidate;
      exit;
    end;
    if IsNavigation then begin
      if ssShift in AShiftState then begin
        if not FSelectionActive then begin
          FSelectionX := FCaretX;
          FSelectionY := FCaretY;
          FSelectionActive := True;
        end;
      end else
        ClearSelection;
    end else begin
      if HasSelection and
        ((AKey in [#8, #10, #13, #127]) or (AKey = TUIKeyDelete) or
          (Ord(AKey) >= 32)) then begin
        DeleteSelection;
        ReplacedSelection := True;
      end else
        ClearSelection;
    end;
  end;

  Line := FLines[FCaretY];
  case AKey of
    #1:
      ;
    #8, #127:
      if not ReplacedSelection and (FCaretX > 0) then begin
        Delete(Line, FCaretX, 1);
        Dec(FCaretX);
        FLines[FCaretY] := Line;
        FModified := True;
      end else if not ReplacedSelection and (FCaretY > 0) then begin
        FCaretX := Length(FLines[FCaretY - 1]);
        FLines[FCaretY - 1] := FLines[FCaretY - 1] + Line;
        System.Delete(FLines, FCaretY, 1);
        ResetLineFormatting;
        Dec(FCaretY);
        FModified := True;
      end;
    TUIKeyDelete:
      if not ReplacedSelection then
        if FCaretX < Length(Line) then begin
          Delete(Line, FCaretX + 1, 1);
          FLines[FCaretY] := Line;
          FModified := True;
        end
        else if FCaretY < High(FLines) then begin
          FLines[FCaretY] := Line + FLines[FCaretY + 1];
          System.Delete(FLines, FCaretY + 1, 1);
          ResetLineFormatting;
          FModified := True;
        end;
    #10, #13: begin
      NextLine := Copy(Line, FCaretX + 1, MaxInt);
      FLines[FCaretY] := Copy(Line, 1, FCaretX);
      SetLength(FLines, Length(FLines) + 1);
      for i := High(FLines) downto FCaretY + 2 do
        FLines[i] := FLines[i - 1];
      FLines[FCaretY + 1] := NextLine;
      ResetLineFormatting;
      Inc(FCaretY);
      FCaretX := 0;
      FModified := True;
    end;
    #$F700:
      FCaretY := Max(0, FCaretY - 1);
    #$F701:
      FCaretY := Min(High(FLines), FCaretY + 1);
    #$F703:
      if FCaretX > 0 then
        Dec(FCaretX)
      else if FCaretY > 0 then begin
        Dec(FCaretY);
        FCaretX := Length(FLines[FCaretY]);
      end;
    #$F702:
      if FCaretX < Length(Line) then
        Inc(FCaretX)
      else if FCaretY < High(FLines) then begin
        Inc(FCaretY);
        FCaretX := 0;
      end;
    TUIKeyEnd:
      FCaretX := Length(FLines[FCaretY]);
    TUIKeyHome:
      FCaretX := 0;
  else
    if Ord(AKey) >= 32 then begin
      Insert(AKey, Line, FCaretX + 1);
      Inc(FCaretX);
      FLines[FCaretY] := Line;
      FModified := True;
    end;
  end;
  FCaretX := Min(FCaretX, Length(FLines[FCaretY]));
  if FSelectionActive and (FCaretX = FSelectionX) and
    (FCaretY = FSelectionY) then
    FSelectionActive := False;
  FScrollOffset := EnsureRange(FScrollOffset, 0, GetVerticalScrollRange);
  if FCaretY < FScrollOffset then
    FScrollOffset := FCaretY
  else if FCaretY >= FScrollOffset + Max(1, GetVisibleRows) then
    FScrollOffset := FCaretY - Max(1, GetVisibleRows) + 1;
  FScrollOffset := EnsureRange(FScrollOffset, 0, GetVerticalScrollRange);
  if FCaretX < FHorizontalOffset then
    FHorizontalOffset := FCaretX
  else if FCaretX >= FHorizontalOffset + Max(1, GetVisibleColumns) then
    FHorizontalOffset := FCaretX - Max(1, GetVisibleColumns) + 1;
  FHorizontalOffset := EnsureRange(FHorizontalOffset, 0,
    GetHorizontalScrollRange);
  Invalidate;
end;

procedure TTUIMemo.SetCaretFromMouse(const APosition: TPoint);
var
  BorderInset, VisibleRows: SizeInt;
begin
  BorderInset := Ord(BorderVisible);
  VisibleRows := GetVisibleRows;
  FCaretY := EnsureRange(FScrollOffset +
    EnsureRange(APosition.Y - Bounds.Top - BorderInset, 0,
      Max(0, VisibleRows - 1)), 0, High(FLines));
  FCaretX := EnsureRange(FHorizontalOffset +
    APosition.X - Bounds.Left - BorderInset,
    0, Length(FLines[FCaretY]));
end;

function TTUIMemo.GetMaxLineLength: SizeInt;
var
  i: SizeInt;
begin
  Result := 0;
  for i := 0 to High(FLines) do
    Result := Max(Result, Length(FLines[i]));
end;

procedure TTUIMemo.GetScrollBarState(out AVertical, AHorizontal: Boolean);
var
  VisibleRows, VisibleColumns: SizeInt;
  NextVertical, NextHorizontal: Boolean;
begin
  AVertical := False;
  AHorizontal := False;
  repeat
    VisibleRows := Max(0, Bounds.Height + 1 - 2 * Ord(BorderVisible));
    VisibleColumns := Max(0, Bounds.Width + 1 - 2 * Ord(BorderVisible));
    if not BorderVisible and AHorizontal then
      Dec(VisibleRows);
    if not BorderVisible and AVertical then
      Dec(VisibleColumns);
    NextVertical := Length(FLines) > Max(0, VisibleRows);
    NextHorizontal := GetMaxLineLength > Max(0, VisibleColumns);
    if (NextVertical = AVertical) and (NextHorizontal = AHorizontal) then
      break;
    AVertical := NextVertical;
    AHorizontal := NextHorizontal;
  until False;
end;

function TTUIMemo.GetVisibleRows: SizeInt;
begin
  Result := Max(0, Bounds.Height + 1 - 2 * Ord(BorderVisible));
  if not BorderVisible and HasHorizontalScrollBar then
    Dec(Result);
  Result := Max(0, Result);
end;

function TTUIMemo.GetVisibleColumns: SizeInt;
begin
  Result := Max(0, Bounds.Width + 1 - 2 * Ord(BorderVisible));
  if not BorderVisible and HasVerticalScrollBar then
    Dec(Result);
  Result := Max(0, Result);
end;

function TTUIMemo.GetVerticalScrollRange: SizeInt;
begin
  Result := Max(0, Length(FLines) - GetVisibleRows);
end;

function TTUIMemo.GetHorizontalScrollRange: SizeInt;
begin
  Result := Max(0, GetMaxLineLength - GetVisibleColumns);
end;

function TTUIMemo.GetVerticalScrollTrackLength: SizeInt;
begin
  Result := GetVisibleRows;
  if BorderVisible and not HasHorizontalScrollBar then
    Inc(Result);
end;

function TTUIMemo.GetHorizontalScrollTrackLength: SizeInt;
begin
  Result := GetVisibleColumns;
end;

function TTUIMemo.GetHorizontalScrollTrackStart: SizeInt;
begin
  Result := Bounds.Left + Ord(BorderVisible);
end;

function TTUIMemo.HasVerticalScrollBar: Boolean;
var
  HasHorizontal: Boolean;
begin
  GetScrollBarState(Result, HasHorizontal);
end;

function TTUIMemo.HasHorizontalScrollBar: Boolean;
var
  HasVertical: Boolean;
begin
  GetScrollBarState(HasVertical, Result);
end;

procedure TTUIMemo.UpdateScrollBars(const APosition: TPoint);
var
  TrackStart, TrackLength, ThumbLength, MaxThumbOffset: SizeInt;
begin
  if FDraggingVerticalScrollBar then begin
    TrackStart := Bounds.Top + Ord(BorderVisible);
    TrackLength := GetVerticalScrollTrackLength;
    if TrackLength <= 0 then
      exit;
    ThumbLength := Max(1, TrackLength * TrackLength div
      (TrackLength + GetVerticalScrollRange));
    MaxThumbOffset := TrackLength - ThumbLength;
    if MaxThumbOffset > 0 then
      FScrollOffset := Round(EnsureRange(APosition.Y - TrackStart -
        FScrollBarDragOffset, 0, MaxThumbOffset) *
        GetVerticalScrollRange / MaxThumbOffset);
  end else if FDraggingHorizontalScrollBar then begin
    TrackStart := GetHorizontalScrollTrackStart;
    TrackLength := GetHorizontalScrollTrackLength;
    if TrackLength <= 0 then
      exit;
    ThumbLength := Max(1, TrackLength * TrackLength div
      (TrackLength + GetHorizontalScrollRange));
    MaxThumbOffset := TrackLength - ThumbLength;
    if MaxThumbOffset > 0 then
      FHorizontalOffset := Round(EnsureRange(APosition.X - TrackStart -
        FScrollBarDragOffset, 0, MaxThumbOffset) *
        GetHorizontalScrollRange / MaxThumbOffset);
  end;
  Invalidate;
end;

function TTUIMemo.ProcessEvent(var AEvent: TTUIEvent): Boolean;
var
  TrackStart, TrackLength, ThumbLength, ThumbOffset, MaxThumbOffset: SizeInt;
  OwnerComponent: TTUIComponent;
  OwnerWindow: TTUIWindow;
begin
  if Enabled and Visible and (AEvent.Kind = teMouseDown) and
    (mbLeft in AEvent.MouseButton) then begin
    if HasVerticalScrollBar and
      (AEvent.MousePosition.X = Bounds.Right) and
      (AEvent.MousePosition.Y >= Bounds.Top + Ord(BorderVisible)) and
      (AEvent.MousePosition.Y < Bounds.Top + Ord(BorderVisible) +
        GetVerticalScrollTrackLength) then begin
      FDraggingVerticalScrollBar := True;
      FDraggingHorizontalScrollBar := False;
      TrackStart := Bounds.Top + Ord(BorderVisible);
      TrackLength := GetVerticalScrollTrackLength;
      ThumbLength := Max(1, TrackLength * TrackLength div
        (TrackLength + GetVerticalScrollRange));
      ThumbOffset := 0;
      if GetVerticalScrollRange > 0 then
        ThumbOffset := Round(FScrollOffset *
          (TrackLength - ThumbLength) / GetVerticalScrollRange);
      if (AEvent.MousePosition.Y >= TrackStart + ThumbOffset) and
        (AEvent.MousePosition.Y < TrackStart + ThumbOffset + ThumbLength) then
        FScrollBarDragOffset := AEvent.MousePosition.Y - TrackStart -
          ThumbOffset
      else begin
        FScrollBarDragOffset := ThumbLength div 2;
        MaxThumbOffset := TrackLength - ThumbLength;
        if (MaxThumbOffset > 0) and (GetVerticalScrollRange > 0) then
          FScrollOffset := Round(EnsureRange(AEvent.MousePosition.Y -
            TrackStart - FScrollBarDragOffset, 0, MaxThumbOffset) *
            GetVerticalScrollRange / MaxThumbOffset);
      end;
      OwnerComponent := Parent;
      while Assigned(OwnerComponent) and
        not (OwnerComponent is TTUIWindow) do
        OwnerComponent := OwnerComponent.Parent;
      if Assigned(OwnerComponent) then begin
        OwnerWindow := TTUIWindow(OwnerComponent);
        if Assigned(OwnerWindow.FManager) then begin
          OwnerWindow.FManager.FScrollWindow := OwnerWindow;
          OwnerWindow.FManager.FScrollControl := Self;
        end;
      end;
      Invalidate;
      exit(True);
    end;
    if HasHorizontalScrollBar and
      (AEvent.MousePosition.Y = Bounds.Bottom) and
      (AEvent.MousePosition.X >= GetHorizontalScrollTrackStart) and
      (AEvent.MousePosition.X < GetHorizontalScrollTrackStart +
        GetHorizontalScrollTrackLength) then begin
      FDraggingHorizontalScrollBar := True;
      FDraggingVerticalScrollBar := False;
      TrackStart := GetHorizontalScrollTrackStart;
      TrackLength := GetHorizontalScrollTrackLength;
      ThumbLength := Max(1, TrackLength * TrackLength div
        (TrackLength + GetHorizontalScrollRange));
      ThumbOffset := 0;
      if GetHorizontalScrollRange > 0 then
        ThumbOffset := Round(FHorizontalOffset *
          (TrackLength - ThumbLength) / GetHorizontalScrollRange);
      if (AEvent.MousePosition.X >= TrackStart + ThumbOffset) and
        (AEvent.MousePosition.X < TrackStart + ThumbOffset + ThumbLength) then
        FScrollBarDragOffset := AEvent.MousePosition.X - TrackStart -
          ThumbOffset
      else begin
        FScrollBarDragOffset := ThumbLength div 2;
        MaxThumbOffset := TrackLength - ThumbLength;
        if (MaxThumbOffset > 0) and (GetHorizontalScrollRange > 0) then
          FHorizontalOffset := Round(EnsureRange(AEvent.MousePosition.X -
            TrackStart - FScrollBarDragOffset, 0, MaxThumbOffset) *
            GetHorizontalScrollRange / MaxThumbOffset);
      end;
      OwnerComponent := Parent;
      while Assigned(OwnerComponent) and
        not (OwnerComponent is TTUIWindow) do
        OwnerComponent := OwnerComponent.Parent;
      if Assigned(OwnerComponent) then begin
        OwnerWindow := TTUIWindow(OwnerComponent);
        if Assigned(OwnerWindow.FManager) then begin
          OwnerWindow.FManager.FScrollWindow := OwnerWindow;
          OwnerWindow.FManager.FScrollControl := Self;
        end;
      end;
      Invalidate;
      exit(True);
    end;
  end;

  if (AEvent.Kind = teMouseMove) and
    (FDraggingVerticalScrollBar or FDraggingHorizontalScrollBar) then begin
    UpdateScrollBars(AEvent.MousePosition);
    exit(True);
  end;
  if AEvent.Kind = teMouseUp then begin
    FDraggingVerticalScrollBar := False;
    FDraggingHorizontalScrollBar := False;
    FScrollBarDragOffset := 0;
  end;

  if Enabled and (AEvent.Kind = teMouseMove) and FSelectingMouse then begin
    if AEvent.MousePosition.Y < Bounds.Top + Ord(BorderVisible) then
      FScrollOffset := Max(0, FScrollOffset - 1)
    else if AEvent.MousePosition.Y > Bounds.Bottom - Ord(BorderVisible) then
      FScrollOffset := Min(GetVerticalScrollRange,
        FScrollOffset + 1);
    SetCaretFromMouse(AEvent.MousePosition);
    FSelectionActive := (FCaretX <> FSelectionX) or
      (FCaretY <> FSelectionY);
    Invalidate;
    exit(True);
  end;

  if Enabled and (AEvent.Kind = teMouseWheel) and MouseInside then begin
    if mwUp in AEvent.MouseWheel then
      FScrollOffset := Max(0, FScrollOffset - 3)
    else if mwDown in AEvent.MouseWheel then
      FScrollOffset := Min(GetVerticalScrollRange, FScrollOffset + 3);
    Invalidate;
    Exit(True);
  end;
  Result := inherited ProcessEvent(AEvent);
  if Result and (AEvent.Kind = teMouseDown) and
    (mbLeft in AEvent.MouseButton) then begin
    SetCaretFromMouse(AEvent.MousePosition);
    FSelectionX := FCaretX;
    FSelectionY := FCaretY;
    FSelectionActive := False;
    FSelectingMouse := True;
    Invalidate;
    OwnerComponent := Parent;
    while Assigned(OwnerComponent) and not (OwnerComponent is TTUIWindow) do
      OwnerComponent := OwnerComponent.Parent;
    if Assigned(OwnerComponent) then begin
      OwnerWindow := TTUIWindow(OwnerComponent);
      if Assigned(OwnerWindow.FManager) then
        OwnerWindow.FManager.FSelectionControl := Self;
    end;
  end else if (AEvent.Kind = teMouseUp) and FSelectingMouse then begin
    FSelectingMouse := False;
    Result := True;
  end;
end;

procedure TTUIMemo.Paint(constref ASurface: TTUISurface);
var
  Pixel: TTUIPixel;
  TextBounds: TRect;
  DisplayLine: UnicodeString;
  i, Row, CaretX, VisibleRows, Column, TrackLength, ScrollRange,
    ThumbLength, ThumbOffset, SourceColumn: SizeInt;
  BorderInset, VisibleColumns: SizeInt;
begin
  DrawFrame(ASurface, FTerminal.Theme.WindowBackground,
    FTerminal.Theme.WindowBorder);
  BorderInset := Ord(BorderVisible);
  TextBounds := TRect.Create(Bounds.Left + BorderInset,
    Bounds.Top + BorderInset, Bounds.Right - BorderInset,
    Bounds.Bottom - BorderInset);
  VisibleRows := GetVisibleRows;
  VisibleColumns := GetVisibleColumns;
  if not BorderVisible and HasVerticalScrollBar then
    Dec(TextBounds.Right);
  if not BorderVisible and HasHorizontalScrollBar then
    Dec(TextBounds.Bottom);
  FScrollOffset := EnsureRange(FScrollOffset, 0, GetVerticalScrollRange);
  FHorizontalOffset := EnsureRange(FHorizontalOffset, 0,
    GetHorizontalScrollRange);
  Pixel := TextPixel;
  Row := 0;
  for i := FScrollOffset to High(FLines) do begin
    if Row >= VisibleRows then
      break;
    TextBounds.Top := Bounds.Top + BorderInset + Row;
    TextBounds.Bottom := TextBounds.Top;
    DisplayLine := Copy(FLines[i], FHorizontalOffset + 1,
      VisibleColumns);
    Pixel := TextPixel;
    if (i < Length(FLineForegrounds)) and
      (FLineForegrounds[i].Level <> cclNone) then
      Pixel.Foreground := FLineForegrounds[i];
    if i < Length(FLineTextStyles) then
      Pixel.TextStyles := FLineTextStyles[i];
    for Column := 1 to Length(DisplayLine) do
      if (Ord(DisplayLine[Column]) < 32) or
        (Ord(DisplayLine[Column]) = 127) then
        DisplayLine[Column] := ' ';
    ASurface.WriteText(DisplayLine, TextBounds, Pixel, staLeft, stlTop,
      False, False);
    for Column := 0 to Min(Length(DisplayLine), TextBounds.Width) do begin
      SourceColumn := FHorizontalOffset + Column;
      if IsSelectedPosition(SourceColumn, i) and
        (Bounds.Left + BorderInset + Column <=
          Bounds.Right - BorderInset) then begin
        if Column < Length(DisplayLine) then
          Pixel.Code := DisplayLine[Column + 1]
        else
          Pixel.Code := ' ';
        Pixel.Background := FTerminal.Theme.Accent;
        Pixel.Foreground := FTerminal.Theme.WindowForeground;
        ASurface.UpdatePixel(Bounds.Left + BorderInset + Column,
          TextBounds.Top, Pixel);
      end;
    end;
    Pixel := TextPixel;
    if Focused and (i = FCaretY) then begin
      CaretX := Bounds.Left + BorderInset + FCaretX - FHorizontalOffset;
      if (CaretX >= TextBounds.Left) and (CaretX <= TextBounds.Right) then begin
        if (FCaretX - FHorizontalOffset >= 0) and
          (FCaretX - FHorizontalOffset < Length(DisplayLine)) then
          Pixel.Code := DisplayLine[FCaretX - FHorizontalOffset + 1]
        else
          Pixel.Code := ' ';
        Pixel.Foreground := FTerminal.Theme.WindowBackground;
        Pixel.Background := FTerminal.Theme.Accent;
        ASurface.UpdatePixel(CaretX, TextBounds.Top, Pixel);
      end;
    end;
    Inc(Row);
  end;

  if HasVerticalScrollBar and (GetVerticalScrollTrackLength > 0) then begin
    TrackLength := GetVerticalScrollTrackLength;
    ScrollRange := GetVerticalScrollRange;
    ThumbLength := Max(1, TrackLength * TrackLength div
      Max(1, TrackLength + ScrollRange));
    ThumbOffset := 0;
    if ScrollRange > 0 then
      ThumbOffset := Round(FScrollOffset * (TrackLength - ThumbLength) /
        ScrollRange);
    Pixel := TTUIPixel.Create(' ', [], FTerminal.Theme.WindowForeground,
      FTerminal.Theme.ScrollbarTrack);
    ASurface.FillRect(TRect.Create(Bounds.Right,
      Bounds.Top + BorderInset, Bounds.Right,
      Bounds.Top + BorderInset + TrackLength - 1), Pixel);
    Pixel.Background := FTerminal.Theme.ScrollbarThumb;
    ASurface.FillRect(TRect.Create(Bounds.Right,
      Bounds.Top + BorderInset + ThumbOffset, Bounds.Right,
      Bounds.Top + BorderInset + ThumbOffset + ThumbLength - 1), Pixel);
  end;
  if HasHorizontalScrollBar and (GetHorizontalScrollTrackLength > 0) then begin
    TrackLength := GetHorizontalScrollTrackLength;
    ScrollRange := GetHorizontalScrollRange;
    ThumbLength := Max(1, TrackLength * TrackLength div
      Max(1, TrackLength + ScrollRange));
    ThumbOffset := 0;
    if ScrollRange > 0 then
      ThumbOffset := Round(FHorizontalOffset *
        (TrackLength - ThumbLength) / ScrollRange);
    Pixel := TTUIPixel.Create(' ', [], FTerminal.Theme.WindowForeground,
      FTerminal.Theme.ScrollbarTrack);
    ASurface.FillRect(TRect.Create(GetHorizontalScrollTrackStart,
      Bounds.Bottom, GetHorizontalScrollTrackStart + TrackLength - 1,
      Bounds.Bottom), Pixel);
    Pixel.Background := FTerminal.Theme.ScrollbarThumb;
    ASurface.FillRect(TRect.Create(GetHorizontalScrollTrackStart +
      ThumbOffset, Bounds.Bottom, GetHorizontalScrollTrackStart +
      ThumbOffset + ThumbLength - 1, Bounds.Bottom), Pixel);
  end;
end;

procedure TTUIMemo.AddLine(const ALine: UnicodeString);
begin
  AddFormattedLine(ALine, tclTransparent);
end;

procedure TTUIMemo.AddFormattedLine(const ALine: UnicodeString;
  AForeground: TTUIColor; ATextStyles: TTUIPixelTextStyles);
var
  i, LineStart: SizeInt;
  ReplaceInitialLine: Boolean;

  procedure AppendLine(const ALinePart: UnicodeString);
  var
    Index: SizeInt;
  begin
    if ReplaceInitialLine then begin
      Index := 0;
      ReplaceInitialLine := False;
    end else
      Index := Length(FLines);
    SetLength(FLines, Index + 1);
    FLines[Index] := ALinePart;
    SetLength(FLineForegrounds, Index + 1);
    FLineForegrounds[Index] := AForeground;
    SetLength(FLineTextStyles, Index + 1);
    FLineTextStyles[Index] := ATextStyles;
  end;
begin
  ReplaceInitialLine := (Length(FLines) = 1) and (FLines[0] = '');
  LineStart := 1;
  i := 1;
  while i <= Length(ALine) do begin
    if ALine[i] in [#10, #13] then begin
      AppendLine(Copy(ALine, LineStart, i - LineStart));
      if (ALine[i] = #13) and (i < Length(ALine)) and
        (ALine[i + 1] = #10) then
        Inc(i);
      LineStart := i + 1;
    end;
    Inc(i);
  end;
  AppendLine(Copy(ALine, LineStart, MaxInt));
  FModified := True;
  Invalidate;
end;

procedure TTUIMemo.ScrollToBottom;
begin
  FScrollOffset := GetVerticalScrollRange;
  Invalidate;
end;

procedure TTUIMemo.ScrollToLine(ALine: SizeInt);
begin
  FScrollOffset := EnsureRange(ALine, 0, GetVerticalScrollRange);
  Invalidate;
end;

procedure TTUIMemo.SelectAll;
begin
  FSelectionX := 0;
  FSelectionY := 0;
  FCaretY := High(FLines);
  FCaretX := Length(FLines[FCaretY]);
  FSelectionActive := True;
  Invalidate;
end;

procedure TTUIMemo.CopySelection;
begin
  if not CanCopy then
    Exit;
  FTerminal.Clipboard := SelectedText;
end;

procedure TTUIMemo.CutSelection;
begin
  if FReadOnly or not CanCut then
    Exit;
  CopySelection;
  DeleteSelection;
  Invalidate;
end;

procedure TTUIMemo.DeleteSelectedText;
begin
  if FReadOnly or not HasSelection then
    Exit;
  DeleteSelection;
  Invalidate;
end;

procedure TTUIMemo.PasteText(const AText: UnicodeString);
var
  Parts: TTUIStringArray;
  NormalizedText, BeforeText, AfterText: UnicodeString;
  i, PartStart, OldLineCount, AddedLines, TargetY: SizeInt;
begin
  if FReadOnly or (AText = '') then
    Exit;
  if HasSelection then
    DeleteSelection;

  NormalizedText := StringReplace(AText, #13#10, #10, [rfReplaceAll]);
  NormalizedText := StringReplace(NormalizedText, #13, #10, [rfReplaceAll]);
  SetLength(Parts, 0);
  PartStart := 1;
  i := 1;
  while i <= Length(NormalizedText) do begin
    if NormalizedText[i] = #10 then begin
      SetLength(Parts, Length(Parts) + 1);
      Parts[High(Parts)] := Copy(NormalizedText, PartStart, i - PartStart);
      PartStart := i + 1;
    end;
    Inc(i);
  end;
  SetLength(Parts, Length(Parts) + 1);
  Parts[High(Parts)] := Copy(NormalizedText, PartStart, MaxInt);

  TargetY := FCaretY;
  BeforeText := Copy(FLines[TargetY], 1, FCaretX);
  AfterText := Copy(FLines[TargetY], FCaretX + 1, MaxInt);
  OldLineCount := Length(FLines);
  AddedLines := Length(Parts) - 1;
  if AddedLines > 0 then begin
    SetLength(FLines, OldLineCount + AddedLines);
    for i := OldLineCount - 1 downto TargetY + 1 do
      FLines[i + AddedLines] := FLines[i];
  end;
  FLines[TargetY] := BeforeText + Parts[0];
  for i := 1 to High(Parts) do
    FLines[TargetY + i] := Parts[i];
  FLines[TargetY + High(Parts)] += AfterText;
  FCaretY := TargetY + High(Parts);
  FCaretX := Length(Parts[High(Parts)]);
  ResetLineFormatting;
  ClearSelection;
  FModified := True;
  Invalidate;
end;

procedure TTUIMemo.LoadFromFile(const AFileName: UnicodeString);
var
  FileLines: TStringList;
  i: SizeInt;
begin
  FileLines := TStringList.Create;
  try
    FileLines.LoadFromFile(AFileName);
    SetLength(FLines, Max(1, FileLines.Count));
    if FileLines.Count = 0 then
      FLines[0] := ''
    else
      for i := 0 to FileLines.Count - 1 do
        FLines[i] := FileLines[i];
  finally
    FileLines.Free;
  end;
  ResetLineFormatting;
  ClearSelection;
  FCaretX := 0;
  FCaretY := 0;
  FScrollOffset := 0;
  SetFileName(ExpandFileName(AFileName));
  FModified := False;
  Invalidate;
end;

procedure TTUIMemo.SaveToFile(const AFileName: UnicodeString);
var
  FileLines: TStringList;
  i: SizeInt;
begin
  FileLines := TStringList.Create;
  try
    for i := 0 to High(FLines) do
      FileLines.Add(FLines[i]);
    FileLines.SaveToFile(AFileName);
  finally
    FileLines.Free;
  end;
  SetFileName(ExpandFileName(AFileName));
  FModified := False;
  Invalidate;
end;

procedure TTUIMemo.NewDocument;
begin
  SetLength(FLines, 1);
  FLines[0] := '';
  ResetLineFormatting;
  SetFileName('');
  FSelectionActive := False;
  FCaretX := 0;
  FCaretY := 0;
  FScrollOffset := 0;
  FModified := False;
  Invalidate;
end;

function TTUIMemo.CanCut: Boolean;
begin
  Result := not FReadOnly and HasSelection;
end;

function TTUIMemo.CanCopy: Boolean;
begin
  Result := HasSelection;
end;

function TTUIMemo.CanPaste: Boolean;
begin
  Result := not FReadOnly and (FTerminal.Clipboard <> '');
end;

function TTUIMemo.CanSelectAll: Boolean;
begin
  Result := GetText <> '';
end;

{ TTUISourceCodeEditor }

constructor TTUISourceCodeEditor.Create(const ATerminal: TTUITerminal);
begin
  inherited Create(ATerminal);
  FShowLineNumbers := True;
  FShowSyntaxHighlighting := True;
  FShowStatusBar := False;
  FHorizontalOffset := 0;
  FHorizontalScrollBarDragOffset := 0;
  FDraggingVerticalScrollBar := False;
  FDraggingHorizontalScrollBar := False;
end;

procedure TTUISourceCodeEditor.SetShowLineNumbers(AValue: Boolean);
begin
  if FShowLineNumbers = AValue then
    exit;
  FShowLineNumbers := AValue;
  Invalidate;
end;

procedure TTUISourceCodeEditor.SetShowSyntaxHighlighting(AValue: Boolean);
begin
  if FShowSyntaxHighlighting = AValue then
    exit;
  FShowSyntaxHighlighting := AValue;
  Invalidate;
end;

procedure TTUISourceCodeEditor.SetShowStatusBar(AValue: Boolean);
begin
  if FShowStatusBar = AValue then
    exit;
  FShowStatusBar := AValue;
  Invalidate;
end;

function TTUISourceCodeEditor.IsHandledKey(AKey: UnicodeChar): Boolean;
begin
  Result := (AKey = #9) or (AKey = TUIKeyEnd) or (AKey = TUIKeyHome) or
    (AKey = TUIKeyDelete) or inherited IsHandledKey(AKey);
end;

procedure TTUISourceCodeEditor.SetCaretFromMouse(const APosition: TPoint);
var
  CodeLeft, GutterWidth: SizeInt;
begin
  GutterWidth := 0;
  if FShowLineNumbers then
    GutterWidth := Length(UnicodeFormat('%d', [LineCount])) + 1;
  CodeLeft := Bounds.Left + Ord(BorderVisible) + GutterWidth;

  if FSelectingMouse then begin
    if APosition.X < CodeLeft then
      FHorizontalOffset := Max(0, FHorizontalOffset - 1)
    else if APosition.X >= Bounds.Right - Ord(BorderVisible) -
      Ord(not BorderVisible and HasVerticalScrollBar) then
      FHorizontalOffset := Min(GetHorizontalScrollRange,
        FHorizontalOffset + 1);
  end;

  FCaretY := EnsureRange(FScrollOffset +
    EnsureRange(APosition.Y - GetEditorTop, 0,
      Max(0, GetVisibleEditorRows - 1)), 0, High(FLines));
  FCaretX := EnsureRange(FHorizontalOffset + APosition.X - CodeLeft,
    0, Length(FLines[FCaretY]));
end;

function TTUISourceCodeEditor.FindNext(const AText: UnicodeString): Boolean;
var
  FullText: UnicodeString;
  SearchStart, MatchStart, StartOffset, EndOffset: SizeInt;

  function FindMatch(AStartPosition: SizeInt): SizeInt;
  var
    CandidateStart, CandidateEnd: SizeInt;
  begin
    Result := 0;
    CandidateEnd := Length(FullText) - Length(AText) + 1;
    for CandidateStart := AStartPosition to CandidateEnd do
      if SameText(Copy(FullText, CandidateStart, Length(AText)), AText) then
        exit(CandidateStart);
  end;

  function PositionOffset(AX, AY: SizeInt): SizeInt;
  var
    LineIndex: SizeInt;
  begin
    Result := 0;
    for LineIndex := 0 to Min(AY - 1, High(FLines)) do
      Inc(Result, Length(FLines[LineIndex]) + 1);
    Inc(Result, EnsureRange(AX, 0, Length(FLines[EnsureRange(AY, 0,
      High(FLines))])));
  end;

  procedure SetPosition(AOffset: SizeInt; out AX, AY: SizeInt);
  begin
    AY := 0;
    while (AY < High(FLines)) and
      (AOffset > Length(FLines[AY])) do begin
      Dec(AOffset, Length(FLines[AY]) + 1);
      Inc(AY);
    end;
    AX := EnsureRange(AOffset, 0, Length(FLines[AY]));
  end;

begin
  Result := False;
  if AText = '' then
    exit;
  FullText := GetText;
  FullText := GetText;
  SearchStart := PositionOffset(FCaretX, FCaretY);
  if FSelectionActive then
    SearchStart := Max(SearchStart,
      PositionOffset(FSelectionX, FSelectionY));
  MatchStart := FindMatch(SearchStart + 1);
  if (MatchStart = 0) and (SearchStart > 0) then
    MatchStart := FindMatch(1);
  if MatchStart = 0 then
    exit;

  StartOffset := MatchStart - 1;
  EndOffset := StartOffset + Length(AText);
  SetPosition(StartOffset, FSelectionX, FSelectionY);
  SetPosition(EndOffset, FCaretX, FCaretY);
  FSelectionActive := True;
  FScrollOffset := EnsureRange(FSelectionY, 0, GetVerticalScrollRange);
  if FCaretX < FHorizontalOffset then
    FHorizontalOffset := FCaretX
  else if FCaretX >= FHorizontalOffset + GetCodeWidth then
    FHorizontalOffset := FCaretX - GetCodeWidth + 1;
  Invalidate;
  Result := True;
end;

procedure TTUISourceCodeEditor.ReplaceAll(const AFindText,
  AReplaceText: UnicodeString);
var
  UpdatedText: UnicodeString;
  OldCaretX, OldCaretY: SizeInt;
begin
  if AFindText = '' then
    exit;
  UpdatedText := StringReplace(GetText, AFindText, AReplaceText,
    [rfReplaceAll, rfIgnoreCase]);
  if UpdatedText = GetText then
    exit;
  OldCaretX := FCaretX;
  OldCaretY := FCaretY;
  Text := UpdatedText;
  FCaretY := EnsureRange(OldCaretY, 0, High(FLines));
  FCaretX := EnsureRange(OldCaretX, 0, Length(FLines[FCaretY]));
  Invalidate;
end;

procedure TTUISourceCodeEditor.IndentSelection;
var
  FirstLine, LastLine, i: SizeInt;
begin
  FirstLine := FCaretY;
  LastLine := FCaretY;
  if HasSelection then begin
    FirstLine := Min(FSelectionY, FCaretY);
    LastLine := Max(FSelectionY, FCaretY);
  end;
  for i := FirstLine to LastLine do
    FLines[i] := '  ' + FLines[i];
  if FCaretY >= FirstLine then
    Inc(FCaretX, 2);
  if FSelectionY >= FirstLine then
    Inc(FSelectionX, 2);
  ResetLineFormatting;
  FModified := True;
  Invalidate;
end;

procedure TTUISourceCodeEditor.OutdentSelection;
var
  FirstLine, LastLine, i, Removed: SizeInt;
  Changed: Boolean;
begin
  Changed := False;
  FirstLine := FCaretY;
  LastLine := FCaretY;
  if HasSelection then begin
    FirstLine := Min(FSelectionY, FCaretY);
    LastLine := Max(FSelectionY, FCaretY);
  end;
  for i := FirstLine to LastLine do begin
    Removed := 0;
    while (Removed < 2) and (Length(FLines[i]) > 0) and
      (FLines[i][1] = ' ') do begin
      Delete(FLines[i], 1, 1);
      Inc(Removed);
    end;
    if (Removed = 0) and (Length(FLines[i]) > 0) and (FLines[i][1] = #9) then begin
      Delete(FLines[i], 1, 1);
      Removed := 1;
    end;
    Changed := Changed or (Removed > 0);
    if i = FCaretY then
      FCaretX := Max(0, FCaretX - Removed);
    if i = FSelectionY then
      FSelectionX := Max(0, FSelectionX - Removed);
  end;
  if Changed then begin
    ResetLineFormatting;
    FModified := True;
    Invalidate;
  end;
end;

procedure TTUISourceCodeEditor.HandleKey(AKey: UnicodeChar;
  AShiftState: TShiftState);
var
  Line, Indent: UnicodeString;
  I: SizeInt;
begin
  case AKey of
    #9: begin
      if ssShift in AShiftState then
        OutdentSelection
      else
        IndentSelection;
    end;
    TUIKeyEnd, TUIKeyHome:
      inherited HandleKey(AKey, AShiftState);
    TUIKeyDelete: begin
      if HasSelection then
        DeleteSelection
      else begin
        ClearSelection;
        Line := FLines[FCaretY];
        if FCaretX < Length(Line) then begin
          Delete(Line, FCaretX + 1, 1);
          FModified := True;
        end else if FCaretY < High(FLines) then begin
          Line := Line + FLines[FCaretY + 1];
          System.Delete(FLines, FCaretY + 1, 1);
          FModified := True;
        end;
        FLines[FCaretY] := Line;
      end;
      Invalidate;
    end;
    #13: begin
      if HasSelection then begin
        inherited HandleKey(AKey, AShiftState);
      end else begin
        Line := FLines[FCaretY];
        I := 1;
        while (I <= Length(Line)) and (Line[I] in [' ', #9]) do
          Inc(I);
        Indent := Copy(Line, 1, I - 1);
        inherited HandleKey(AKey, AShiftState);
        if Indent <> '' then begin
          FLines[FCaretY] := Indent + FLines[FCaretY];
          FCaretX := Length(Indent);
        end;
      end;
    end;
  else
    inherited HandleKey(AKey, AShiftState);
  end;
  if FCaretY < FScrollOffset then
    FScrollOffset := FCaretY
  else if FCaretY >= FScrollOffset + GetVisibleEditorRows then
    FScrollOffset := FCaretY - GetVisibleEditorRows + 1;
  FScrollOffset := EnsureRange(FScrollOffset, 0, GetVerticalScrollRange);
  FHorizontalOffset := EnsureRange(FHorizontalOffset, 0,
    GetHorizontalScrollRange);
  if (AKey = TUIKeyEnd) or (AKey = TUIKeyHome) then
    Invalidate;
end;

function TTUISourceCodeEditor.ProcessEvent(var AEvent: TTUIEvent): Boolean;
var
  TrackStart, TrackLength, ThumbLength, ThumbOffset: SizeInt;
  OwnerComponent: TTUIComponent;
  OwnerWindow: TTUIWindow;

  procedure ScrollToPosition(APosition, ATrackStart, ATrackLength,
    AScrollRange, AThumbOffset: SizeInt; AVertical: Boolean);
  var
    CurrentMaxOffset, PositionOffset: SizeInt;
  begin
    if (ATrackLength <= 0) or (AScrollRange <= 0) then
      exit;
    ThumbLength := Max(1, ATrackLength * ATrackLength div
      (ATrackLength + AScrollRange));
    CurrentMaxOffset := ATrackLength - ThumbLength;
    if CurrentMaxOffset <= 0 then
      exit;
    PositionOffset := EnsureRange(APosition - ATrackStart -
      AThumbOffset, 0, CurrentMaxOffset);
    if AVertical then
      FScrollOffset := Round(PositionOffset * AScrollRange /
        CurrentMaxOffset)
    else
      FHorizontalOffset := Round(PositionOffset * AScrollRange /
        CurrentMaxOffset);
    Invalidate;
  end;

  procedure CaptureScrollDrag(AHorizontal: Boolean);
  begin
    FDraggingHorizontalScrollBar := AHorizontal;
    FDraggingVerticalScrollBar := not AHorizontal;
    OwnerComponent := Parent;
    while Assigned(OwnerComponent) and not (OwnerComponent is TTUIWindow) do
      OwnerComponent := OwnerComponent.Parent;
    if Assigned(OwnerComponent) then begin
      OwnerWindow := TTUIWindow(OwnerComponent);
      if Assigned(OwnerWindow.FManager) then begin
        OwnerWindow.FManager.FScrollWindow := OwnerWindow;
        OwnerWindow.FManager.FScrollControl := Self;
      end;
    end;

    if AHorizontal then begin
      TrackStart := GetHorizontalScrollTrackStart;
      TrackLength := GetHorizontalScrollTrackLength;
      ThumbLength := Max(1, TrackLength * TrackLength div
        (TrackLength + GetHorizontalScrollRange));
      ThumbOffset := 0;
      if GetHorizontalScrollRange > 0 then
        ThumbOffset := Round(FHorizontalOffset *
          (TrackLength - ThumbLength) / GetHorizontalScrollRange);
      if (AEvent.MousePosition.X >= TrackStart + ThumbOffset) and
        (AEvent.MousePosition.X < TrackStart + ThumbOffset + ThumbLength) then
        FHorizontalScrollBarDragOffset := AEvent.MousePosition.X -
          TrackStart - ThumbOffset
      else
        FHorizontalScrollBarDragOffset := ThumbLength div 2;
      ScrollToPosition(AEvent.MousePosition.X, TrackStart, TrackLength,
        GetHorizontalScrollRange, FHorizontalScrollBarDragOffset, False);
    end else begin
      TrackStart := GetEditorTop;
      TrackLength := GetVerticalScrollTrackLength;
      ThumbLength := Max(1, TrackLength * TrackLength div
        (TrackLength + GetVerticalScrollRange));
      ScrollToPosition(AEvent.MousePosition.Y, TrackStart, TrackLength,
        GetVerticalScrollRange, ThumbLength div 2, True);
    end;
  end;

begin
  if Visible and Enabled and MouseInside and
    (AEvent.Kind = teMouseDown) and (mbRight in AEvent.MouseButton) then begin
    Focused := True;
    if not HasSelection then
      SetCaretFromMouse(AEvent.MousePosition);
    if Assigned(FOnContextMenu) then
      FOnContextMenu(Self, AEvent.MousePosition);
    exit(True);
  end;

  if Visible and Enabled and (AEvent.Kind = teMouseDown) and
    (mbLeft in AEvent.MouseButton) then begin
    if HasVerticalScrollBar and
      (AEvent.MousePosition.X = Bounds.Right) and
      (AEvent.MousePosition.Y >= GetEditorTop) and
      (AEvent.MousePosition.Y < GetEditorTop +
        GetVerticalScrollTrackLength) then begin
      CaptureScrollDrag(False);
      exit(True);
    end;
    if HasHorizontalScrollBar and
      (AEvent.MousePosition.Y = Bounds.Bottom) and
      (AEvent.MousePosition.X >= GetHorizontalScrollTrackStart) and
      (AEvent.MousePosition.X < GetHorizontalScrollTrackStart +
        GetHorizontalScrollTrackLength) then begin
      CaptureScrollDrag(True);
      exit(True);
    end;
  end;

  if Enabled and MouseInside and (AEvent.Kind = teMouseWheel) then begin
    if mwUp in AEvent.MouseWheel then
      FScrollOffset := Max(0, FScrollOffset - 3)
    else if mwDown in AEvent.MouseWheel then
      FScrollOffset := Min(GetVerticalScrollRange, FScrollOffset + 3);
    Invalidate;
    exit(True);
  end;

  if (AEvent.Kind = teMouseMove) and
    (FDraggingVerticalScrollBar or FDraggingHorizontalScrollBar) then begin
    UpdateScrollBars(AEvent.MousePosition);
    exit(True);
  end;

  if AEvent.Kind = teMouseUp then begin
    FDraggingVerticalScrollBar := False;
    FDraggingHorizontalScrollBar := False;
    FHorizontalScrollBarDragOffset := 0;
  end;

  Result := inherited ProcessEvent(AEvent);
end;

function TTUISourceCodeEditor.GetMaxLineLength: SizeInt;
var
  i: SizeInt;
begin
  Result := 0;
  for i := 0 to High(FLines) do
    Result := Max(Result, Length(FLines[i]));
end;

procedure TTUISourceCodeEditor.GetScrollBarState(out AVertical,
  AHorizontal: Boolean);
var
  GutterWidth, CodeWidth, VisibleRows, BorderInset: SizeInt;
  NextVertical, NextHorizontal: Boolean;
begin
  BorderInset := Ord(BorderVisible);
  GutterWidth := 0;
  if FShowLineNumbers then
    GutterWidth := Length(UnicodeFormat('%d', [LineCount])) + 1;
  AVertical := False;
  AHorizontal := False;
  repeat
    CodeWidth := Max(0, Bounds.Width - 2 * BorderInset - GutterWidth);
    if not BorderVisible and AVertical then
      Dec(CodeWidth);
    VisibleRows := Max(0, Bounds.Height + 1 - 2 * BorderInset);
    if FShowStatusBar then
      Dec(VisibleRows);
    if not BorderVisible and AHorizontal then
      Dec(VisibleRows);
    VisibleRows := Max(0, VisibleRows);
    NextVertical := AVertical or (LineCount > VisibleRows);
    NextHorizontal := AHorizontal or (GetMaxLineLength > CodeWidth);
    if (NextVertical = AVertical) and
      (NextHorizontal = AHorizontal) then
      break;
    AVertical := NextVertical;
    AHorizontal := NextHorizontal;
  until False;
end;

function TTUISourceCodeEditor.GetCodeWidth: SizeInt;
var
  CodeLeft: SizeInt;
begin
  CodeLeft := Bounds.Left + Ord(BorderVisible);
  if FShowLineNumbers then
    Inc(CodeLeft, Length(UnicodeFormat('%d', [LineCount])) + 1);
  Result := Max(0, Bounds.Right - Ord(BorderVisible) - CodeLeft + 1);
  if not BorderVisible and HasVerticalScrollBar then
    Dec(Result);
  Result := Max(0, Result);
end;

function TTUISourceCodeEditor.GetVisibleEditorRows: SizeInt;
begin
  Result := Max(0, Bounds.Height + 1 - 2 * Ord(BorderVisible));
  if FShowStatusBar then
    Dec(Result);
  if not BorderVisible and HasHorizontalScrollBar then
    Dec(Result);
  Result := Max(0, Result);
end;

function TTUISourceCodeEditor.GetEditorTop: SizeInt;
begin
  Result := Bounds.Top + Ord(BorderVisible);
end;

function TTUISourceCodeEditor.GetHorizontalScrollTrackLength: SizeInt;
begin
  Result := GetCodeWidth;
end;

function TTUISourceCodeEditor.GetHorizontalScrollTrackStart: SizeInt;
begin
  Result := Bounds.Left + Ord(BorderVisible);
  if FShowLineNumbers then
    Inc(Result, Length(UnicodeFormat('%d', [LineCount])) + 1);
end;

function TTUISourceCodeEditor.GetVerticalScrollTrackLength: SizeInt;
begin
  Result := GetVisibleEditorRows;
  if BorderVisible and not HasHorizontalScrollBar and not FShowStatusBar then
    Inc(Result);
end;

function TTUISourceCodeEditor.HasVerticalScrollBar: Boolean;
var
  HasHorizontal: Boolean;
begin
  GetScrollBarState(Result, HasHorizontal);
end;

function TTUISourceCodeEditor.HasHorizontalScrollBar: Boolean;
var
  HasVertical: Boolean;
begin
  GetScrollBarState(HasVertical, Result);
end;

function TTUISourceCodeEditor.GetVerticalScrollRange: SizeInt;
begin
  Result := Max(0, LineCount - GetVisibleEditorRows);
end;

function TTUISourceCodeEditor.GetHorizontalScrollRange: SizeInt;
begin
  Result := Max(0, GetMaxLineLength - GetCodeWidth);
end;

procedure TTUISourceCodeEditor.UpdateScrollBars(const APosition: TPoint);
var
  CodeLeft, TrackStart, TrackLength, ThumbLength, MaxThumbOffset: SizeInt;
begin
  if FDraggingVerticalScrollBar then begin
    TrackStart := GetEditorTop;
    TrackLength := GetVerticalScrollTrackLength;
    if TrackLength <= 0 then
      exit;
    ThumbLength := Max(1, TrackLength * TrackLength div
      (TrackLength + GetVerticalScrollRange));
    MaxThumbOffset := TrackLength - ThumbLength;
    if MaxThumbOffset > 0 then
      FScrollOffset := Round(EnsureRange(APosition.Y - TrackStart -
        ThumbLength div 2, 0, MaxThumbOffset) *
        GetVerticalScrollRange / MaxThumbOffset);
  end else if FDraggingHorizontalScrollBar then begin
    TrackStart := GetHorizontalScrollTrackStart;
    TrackLength := GetHorizontalScrollTrackLength;
    if TrackLength <= 0 then
      exit;
    ThumbLength := Max(1, TrackLength * TrackLength div
      (TrackLength + GetHorizontalScrollRange));
    MaxThumbOffset := TrackLength - ThumbLength;
    if MaxThumbOffset > 0 then
      FHorizontalOffset := Round(EnsureRange(APosition.X - TrackStart -
        FHorizontalScrollBarDragOffset, 0, MaxThumbOffset) *
        GetHorizontalScrollRange / MaxThumbOffset);
  end;
  Invalidate;
end;

procedure TTUISourceCodeEditor.Paint(constref ASurface: TTUISurface);
type
  TSyntaxKind = (skPlain, skKeyword, skString, skNumber, skComment);
  TSyntaxLine = array of TSyntaxKind;
  TSyntaxLines = array of TSyntaxLine;
var
  Pixel, FillPixel, CaretPixel: TTUIPixel;
  TextBounds: TRect;
  CodeLeft, CodeWidth, VisibleRows, Row, LineIndex: SizeInt;
  StatusY: SizeInt;
  I, DrawX, CaretX, GutterWidth: SizeInt;
  TokenIndex, TokenLine, TokenStartColumn, TokenEndColumn: SizeInt;
  MaxLineLength, ScrollRange, TrackLength, ThumbLength, ThumbOffset: SizeInt;
  Line, NumberText: UnicodeString;
  TokenEndInclusive: Boolean;
  HighlightTokens: TTUIHighlightTokenCollector;
  LexerData: TTopazSourceLexerData;
  Lexer: TTopazSourceLexer;
  Token: TTopazSourceToken;
  Tokens: TTopazSourceTokenArray;
  SyntaxLines: TSyntaxLines;
  TokenSyntaxKind: TSyntaxKind;

  procedure DrawCharacter(AIndex: SizeInt; AChar: UnicodeChar;
    AKind: TSyntaxKind);
  var
    FG: TTUIColor;
    BG: TTUIColor;
  begin
    DrawX := CodeLeft + AIndex - 1 - FHorizontalOffset;
    if (DrawX < CodeLeft) or (DrawX >= CodeLeft + CodeWidth) then
      exit;
    case AKind of
      skKeyword: FG := FTerminal.Theme.SyntaxKeyword;
      skString: FG := FTerminal.Theme.SyntaxString;
      skNumber: FG := FTerminal.Theme.SyntaxNumber;
      skComment: FG := FTerminal.Theme.SyntaxComment;
      else FG := FTerminal.Theme.WindowForeground;
    end;
    BG := FTerminal.Theme.WindowBackground;
    if IsSelectedPosition(AIndex - 1, LineIndex) then
      BG := FTerminal.Theme.Accent;
    ASurface.UpdatePixel(DrawX, GetEditorTop + Row,
      TTUIPixel.Create(AChar, [], FG, BG));
  end;

  function GetTokenSyntaxKind(AKind: TTopazSourceTokenKind): TSyntaxKind;
  begin
    if AKind in [stkComment, stkDocComment] then
      exit(skComment);
    if AKind in [stkString, stkEnhancedString, stkInterpolationStart,
      stkInterpolationEnd, stkChar] then
      exit(skString);
    if AKind in [stkInteger, stkFloat] then
      exit(skNumber);
    if (AKind in TOPAZSOURCELEXER_KEYWORDS_TOKENS_SET) or
      (AKind in TopazOverloadableOperators) then
      exit(skKeyword);
    Result := skPlain;
  end;

begin
  DrawFrame(ASurface, FTerminal.Theme.WindowBackground,
    FTerminal.Theme.WindowBorder);
  GutterWidth := 0;
  if FShowLineNumbers then
    GutterWidth := Length(UnicodeFormat('%d', [LineCount])) + 1;
  CodeLeft := Bounds.Left + Ord(BorderVisible) + GutterWidth;
  CodeWidth := GetCodeWidth;
  VisibleRows := GetVisibleEditorRows;
  MaxLineLength := GetMaxLineLength;
  FHorizontalOffset := EnsureRange(FHorizontalOffset, 0,
    Max(0, MaxLineLength - CodeWidth));
  if FCaretX < FHorizontalOffset then
    FHorizontalOffset := FCaretX
  else if FCaretX >= FHorizontalOffset + CodeWidth then
    FHorizontalOffset := FCaretX - CodeWidth + 1;
  FHorizontalOffset := EnsureRange(FHorizontalOffset, 0,
    Max(0, MaxLineLength - CodeWidth));
  FScrollOffset := EnsureRange(FScrollOffset, 0, GetVerticalScrollRange);
  TextBounds := TRect.Create(Bounds.Left + Ord(BorderVisible), GetEditorTop,
    Bounds.Right - Ord(BorderVisible), Bounds.Bottom - Ord(BorderVisible));
  if not BorderVisible and HasHorizontalScrollBar then
    Dec(TextBounds.Bottom);
  if FShowStatusBar then
    Dec(TextBounds.Bottom);
  FillPixel := TTUIPixel.Create(' ', [], FTerminal.Theme.WindowForeground,
    FTerminal.Theme.WindowBackground);
  ASurface.FillRect(TextBounds, FillPixel);

  if GutterWidth > 0 then begin
    TextBounds.Right := CodeLeft - 1;
    FillPixel.Foreground := FTerminal.Theme.LineNumberForeground;
    ASurface.FillRect(TextBounds, FillPixel);
  end;

  SetLength(SyntaxLines, LineCount);
  if FShowSyntaxHighlighting then begin
    LexerData := TTopazSourceLexerData.Create(nil);
    try
      HighlightTokens := TTUIHighlightTokenCollector.Create;
      try
        Lexer := TTopazSourceLexer.Create(FileName, Text);
        try
          Lexer.Data := LexerData;
          Lexer.OnUnusedCodeAnalysis := @HighlightTokens.Capture;
          try
            repeat
              Token := Lexer.NextToken;
              if Token.Kind = stkEOF then
                break;
              SetLength(Tokens, Length(Tokens) + 1);
              Tokens[High(Tokens)] := Token;
            until False;
          except
            on E: ETopazSyntaxError do begin
              Tokens := nil;
              HighlightTokens.Tokens := nil;
            end;
          end;
          for I := 0 to High(HighlightTokens.Tokens) do begin
            SetLength(Tokens, Length(Tokens) + 1);
            Tokens[High(Tokens)] := HighlightTokens.Tokens[I];
          end;
        finally
          Lexer.Free;
        end;
      finally
        HighlightTokens.Free;
      end;
    finally
      LexerData.Free;
    end;
  end;

  for LineIndex := 0 to High(SyntaxLines) do begin
    SetLength(SyntaxLines[LineIndex], Length(FLines[LineIndex]));
    for I := 0 to High(SyntaxLines[LineIndex]) do
      SyntaxLines[LineIndex][I] := skPlain;
  end;
  for TokenIndex := 0 to High(Tokens) do begin
    Token := Tokens[TokenIndex];
    TokenSyntaxKind := GetTokenSyntaxKind(Token.Kind);
    if TokenSyntaxKind = skPlain then
      continue;
    TokenEndInclusive := Token.Kind in [stkString, stkEnhancedString,
      stkChar, stkDocComment, stkInterpolationStart, stkInterpolationEnd];
    if (Token.Kind = stkComment) and (Token.Term <> '') then
      TokenEndInclusive := Token.Term[1] = '{';
    for TokenLine := EnsureRange(Token.StartPos.Line - 1, 0,
      High(SyntaxLines)) to EnsureRange(Token.EndPos.Line - 1, 0,
      High(SyntaxLines)) do begin
      if TokenLine = Token.StartPos.Line - 1 then
        TokenStartColumn := Token.StartPos.Column
      else
        TokenStartColumn := 1;
      if TokenLine = Token.EndPos.Line - 1 then
        TokenEndColumn := Token.EndPos.Column - Ord(not TokenEndInclusive)
      else
        TokenEndColumn := Length(FLines[TokenLine]);
      TokenStartColumn := EnsureRange(TokenStartColumn, 1,
        Length(FLines[TokenLine]) + 1);
      TokenEndColumn := EnsureRange(TokenEndColumn, 0,
        Length(FLines[TokenLine]));
      for I := TokenStartColumn to TokenEndColumn do
        SyntaxLines[TokenLine][I - 1] := TokenSyntaxKind;
    end;
  end;

  Row := 0;
  for LineIndex := 0 to LineCount - 1 do begin
    if LineIndex < FScrollOffset then
      continue;
    if Row >= VisibleRows then
      break;

    Line := FLines[LineIndex];
    if FShowLineNumbers then begin
      NumberText := UnicodeFormat('%d', [LineIndex + 1]);
      Pixel := TTUIPixel.Create(' ',
        [], FTerminal.Theme.LineNumberForeground,
        FTerminal.Theme.WindowBackground);
      for I := 1 to Length(NumberText) do begin
        Pixel.Code := NumberText[I];
        ASurface.UpdatePixel(CodeLeft - 2 - Length(NumberText) + I,
          GetEditorTop + Row, Pixel);
      end;
    end;

    for I := 1 to Length(Line) do
      DrawCharacter(I, Line[I], SyntaxLines[LineIndex][I - 1]);

    if (LineIndex < High(FLines)) and
      IsSelectedPosition(Length(Line), LineIndex) then begin
      CaretX := CodeLeft + Length(Line) - FHorizontalOffset;
      if (CaretX >= CodeLeft) and (CaretX < CodeLeft + CodeWidth) then
        ASurface.UpdatePixel(CaretX, GetEditorTop + Row,
          TTUIPixel.Create(' ', [], FTerminal.Theme.WindowBackground,
            FTerminal.Theme.Accent));
    end;

    if Focused and (LineIndex = FCaretY) then begin
      CaretX := CodeLeft + FCaretX - FHorizontalOffset;
      if (CaretX >= CodeLeft) and (CaretX < CodeLeft + CodeWidth) then begin
        CaretPixel := ASurface.Content[
          (GetEditorTop + Row) * ASurface.Bounds.Width + CaretX];
        CaretPixel.Background := FTerminal.Theme.Accent;
        ASurface.UpdatePixel(CaretX, GetEditorTop + Row, CaretPixel);
      end;
    end;
    Inc(Row);
  end;

  if HasVerticalScrollBar then begin
    TrackLength := GetVerticalScrollTrackLength;
    ScrollRange := GetVerticalScrollRange;
    ThumbLength := Max(1, TrackLength * TrackLength div
      Max(1, TrackLength + ScrollRange));
    ThumbOffset := 0;
    if ScrollRange > 0 then
      ThumbOffset := Round(FScrollOffset * (TrackLength - ThumbLength) /
        ScrollRange);
    Pixel := TTUIPixel.Create(' ', [], FTerminal.Theme.WindowForeground,
      FTerminal.Theme.ScrollbarTrack);
    ASurface.FillRect(TRect.Create(Bounds.Right, GetEditorTop,
      Bounds.Right, GetEditorTop + TrackLength - 1), Pixel);
    Pixel.Background := FTerminal.Theme.ScrollbarThumb;
    ASurface.FillRect(TRect.Create(Bounds.Right,
      GetEditorTop + ThumbOffset, Bounds.Right,
      GetEditorTop + ThumbOffset + ThumbLength - 1), Pixel);
  end;

  if HasHorizontalScrollBar then begin
    TrackLength := GetHorizontalScrollTrackLength;
    ScrollRange := GetHorizontalScrollRange;
    ThumbLength := Max(1, TrackLength * TrackLength div
      Max(1, TrackLength + ScrollRange));
    ThumbOffset := 0;
    if ScrollRange > 0 then
      ThumbOffset := Round(FHorizontalOffset * (TrackLength - ThumbLength) /
        ScrollRange);
    Pixel := TTUIPixel.Create(' ', [], FTerminal.Theme.WindowForeground,
      FTerminal.Theme.ScrollbarTrack);
    ASurface.FillRect(TRect.Create(GetHorizontalScrollTrackStart,
      Bounds.Bottom, GetHorizontalScrollTrackStart + TrackLength - 1,
      Bounds.Bottom), Pixel);
    Pixel.Background := FTerminal.Theme.ScrollbarThumb;
    ASurface.FillRect(TRect.Create(GetHorizontalScrollTrackStart +
      ThumbOffset, Bounds.Bottom, GetHorizontalScrollTrackStart +
      ThumbOffset + ThumbLength - 1, Bounds.Bottom), Pixel);
  end;

  if FShowStatusBar then begin
    StatusY := Bounds.Bottom - Ord(BorderVisible);
    if not BorderVisible and HasHorizontalScrollBar then
      Dec(StatusY);
    Pixel := TTUIPixel.Create(' ', [], FTerminal.Theme.WindowBackground,
      FTerminal.Theme.Accent);
    ASurface.FillRect(TRect.Create(Bounds.Left + Ord(BorderVisible), StatusY,
      Bounds.Right - Ord(BorderVisible), StatusY), Pixel);
    ASurface.WriteText(UnicodeFormat(TTUIStrings.Settings.StatusLineFormat,
      [FCaretY + 1, FCaretX + 1]),
      TRect.Create(Bounds.Left + Ord(BorderVisible) + 1, StatusY,
        Bounds.Right - Ord(BorderVisible), StatusY), Pixel);
  end;
end;

{ TTUITabControl }

constructor TTUITabControl.Create(const ATerminal: TTUITerminal);
begin
  inherited Create(ATerminal);
  FTabs := nil;
  FActiveIndex := -1;
  FHoverTab := -1;
  FHoverPart := tpNone;
end;

destructor TTUITabControl.Destroy;
var
  i: SizeInt;
begin
  for i := 0 to High(Children) do begin
    Children[i].FParent := nil;
    Children[i].Free;
  end;
  SetLength(FChildren, 0);
  SetLength(FTabs, 0);
  inherited Destroy;
end;

function TTUITabControl.GetTabCaption(AIndex: SizeInt): UnicodeString;
begin
  if (AIndex < 0) or (AIndex >= Length(FTabs)) then
    exit('');
  Result := FTabs[AIndex].Caption;
end;

function TTUITabControl.GetTabCount: SizeInt;
begin
  Result := Length(FTabs);
end;

function TTUITabControl.GetActivePage: TTUIComponent;
begin
  if (FActiveIndex < 0) or (FActiveIndex >= Length(FTabs)) then
    exit(nil);
  Result := FTabs[FActiveIndex].Page;
end;

function TTUITabControl.TabWidthOf(AIndex: SizeInt): Integer;
begin
  Result := Length(FTabs[AIndex].Caption) + 4;
  if FClosableTabs then
    Inc(Result, 2);
end;

procedure TTUITabControl.SetClosableTabs(AValue: Boolean);
begin
  if FClosableTabs = AValue then
    exit;
  FClosableTabs := AValue;
  EnsureActiveVisible;
  Invalidate;
end;

function TTUITabControl.TabsWidth: Integer;
var
  i: SizeInt;
begin
  Result := 0;
  for i := 0 to High(FTabs) do
    Inc(Result, TabWidthOf(i));
end;

function TTUITabControl.TabsOverflow: Boolean;
begin
  Result := TabsWidth > Bounds.Width + 1 - AddButtonWidth;
end;

function TTUITabControl.AddButtonWidth: Integer;
begin
  if FShowAddButton then
    Result := 3
  else
    Result := 0;
end;

function TTUITabControl.AddButtonLeft: Integer;
begin
  if TabsOverflow then
    Result := Bounds.Right - AddButtonWidth + 1
  else
    Result := Bounds.Left + TabsWidth;
end;

procedure TTUITabControl.SetShowAddButton(AValue: Boolean);
begin
  if FShowAddButton = AValue then
    exit;
  FShowAddButton := AValue;
  EnsureActiveVisible;
  Invalidate;
end;

function TTUITabControl.HitTest(const APosition: TPoint;
  out ATab: SizeInt): TTUITabPart;
var
  i, TabLeft: SizeInt;
begin
  ATab := -1;
  Result := tpNone;
  if (APosition.Y < Bounds.Top) or (APosition.Y > Bounds.Top + 1) or
    (APosition.X < Bounds.Left) or (APosition.X > Bounds.Right) then
    exit;
  if TabsOverflow then begin
    if APosition.X = Bounds.Left then
      exit(tpScrollLeft);
    if APosition.X = Bounds.Right - AddButtonWidth then
      exit(tpScrollRight);
  end;
  if FShowAddButton and (APosition.X >= AddButtonLeft) and
    (APosition.X < AddButtonLeft + AddButtonWidth) then
    exit(tpAdd);
  ATab := GetTabAt(APosition.X);
  if ATab < 0 then
    exit;
  Result := tpTab;
  if FClosableTabs then begin
    TabLeft := TabAreaLeft;
    for i := FFirstTab to ATab - 1 do
      Inc(TabLeft, TabWidthOf(i));
    if APosition.X = TabLeft + TabWidthOf(ATab) - 3 then
      Result := tpClose;
  end;
end;

procedure TTUITabControl.UpdateHover(const APosition: TPoint; AInside: Boolean);
var
  Part: TTUITabPart;
  Tab: SizeInt;
begin
  Part := tpNone;
  Tab := -1;
  if AInside and Visible and Enabled then
    Part := HitTest(APosition, Tab);
  if (Part <> FHoverPart) or (Tab <> FHoverTab) then begin
    FHoverPart := Part;
    FHoverTab := Tab;
    Invalidate;
  end;
end;

function TTUITabControl.TabAreaLeft: Integer;
begin
  if TabsOverflow then
    Result := Bounds.Left + 1
  else
    Result := Bounds.Left;
end;

function TTUITabControl.TabAreaRight: Integer;
begin
  if TabsOverflow then
    Result := Bounds.Right - AddButtonWidth - 1
  else
    Result := Bounds.Right - AddButtonWidth;
end;

procedure TTUITabControl.ScrollTabs(ADelta: SizeInt);
var
  NewFirst: SizeInt;
begin
  if Length(FTabs) = 0 then
    exit;
  NewFirst := EnsureRange(FFirstTab + ADelta, 0, High(FTabs));
  if NewFirst <> FFirstTab then begin
    FFirstTab := NewFirst;
    Invalidate;
  end;
end;

procedure TTUITabControl.EnsureActiveVisible;
var
  i, Right: SizeInt;
begin
  if (FActiveIndex < 0) or (FActiveIndex >= Length(FTabs)) then
    exit;
  if not TabsOverflow then begin
    FFirstTab := 0;
    exit;
  end;
  if FFirstTab > FActiveIndex then
    FFirstTab := FActiveIndex;
  repeat
    Right := TabAreaLeft - 1;
    for i := FFirstTab to FActiveIndex do
      Inc(Right, TabWidthOf(i));
    if (Right <= TabAreaRight) or (FFirstTab >= FActiveIndex) then
      break;
    Inc(FFirstTab);
  until False;
end;

function TTUITabControl.GetTabAt(AX: Integer): SizeInt;
var
  i, TabLeft, TabWidth: SizeInt;
begin
  if (AX < TabAreaLeft) or (AX > TabAreaRight) then
    exit(-1);
  TabLeft := TabAreaLeft;
  for i := FFirstTab to High(FTabs) do begin
    TabWidth := TabWidthOf(i);
    if (AX >= TabLeft) and (AX < TabLeft + TabWidth) then
      exit(i);
    Inc(TabLeft, TabWidth);
  end;
  Result := -1;
end;

procedure TTUITabControl.SetActiveIndex(AValue: SizeInt);
var
  i: SizeInt;
begin
  if Length(FTabs) = 0 then
    AValue := -1
  else
    AValue := EnsureRange(AValue, 0, High(FTabs));
  if FActiveIndex = AValue then
    exit;
  FActiveIndex := AValue;
  for i := 0 to High(FTabs) do
    FTabs[i].Page.Visible := i = FActiveIndex;
  EnsureActiveVisible;
  LayoutPages;
  Invalidate;
end;

procedure TTUITabControl.LayoutPages;
var
  i, PageWidth, PageHeight: SizeInt;
  PageBounds: TRect;
begin
  if (Bounds.Left > Bounds.Right) or (Bounds.Top + 2 > Bounds.Bottom) then
    exit;
  PageBounds := TRect.Create(Bounds.Left, Bounds.Top + 3,
    Bounds.Right, Bounds.Bottom);
  PageWidth := Max(0, PageBounds.Width);
  PageHeight := Max(0, PageBounds.Height + 1);
  for i := 0 to High(FTabs) do begin
    FTabs[i].Page.Resize(PageWidth, PageHeight);
    FTabs[i].Page.Bounds := PageBounds;
  end;
end;

function TTUITabControl.AddTab(const ACaption: UnicodeString;
  APage: TTUIComponent): SizeInt;
var
  i: SizeInt;
begin
  Result := -1;
  if not Assigned(APage) or (APage = Self) or
    (APage.FTerminal <> FTerminal) then
    exit;
  for i := 0 to High(FTabs) do
    if FTabs[i].Page = APage then
      exit(i);
  if Assigned(APage.FParent) then
    exit;

  APage.Align := tlaNone;
  APage.FParent := Self;
  SetLength(FChildren, Length(FChildren) + 1);
  FChildren[High(FChildren)] := APage;
  SetLength(FTabs, Length(FTabs) + 1);
  Result := High(FTabs);
  FTabs[Result].Caption := ACaption;
  FTabs[Result].Page := APage;
  if FActiveIndex < 0 then
    FActiveIndex := Result;
  APage.Visible := Result = FActiveIndex;
  EnsureActiveVisible;
  LayoutPages;
  Invalidate;
end;

procedure TTUITabControl.SetTabCaption(AIndex: SizeInt;
  const ACaption: UnicodeString);
begin
  if (AIndex < 0) or (AIndex >= Length(FTabs)) then
    exit;
  if FTabs[AIndex].Caption = ACaption then
    exit;
  FTabs[AIndex].Caption := ACaption;
  EnsureActiveVisible;
  Invalidate;
end;

procedure TTUITabControl.RemoveTab(AIndex: SizeInt);
var
  i, NextActive: SizeInt;
  Page: TTUIComponent;
  OwnerComponent: TTUIComponent;
  OwnerWindow: TTUIWindow;

  function IsPageChild(AComponent: TTUIComponent): Boolean;
  begin
    while Assigned(AComponent) do begin
      if AComponent = Page then
        exit(True);
      AComponent := AComponent.Parent;
    end;
    Result := False;
  end;
begin
  if (AIndex < 0) or (AIndex >= Length(FTabs)) then
    exit;
  Page := FTabs[AIndex].Page;
  OwnerComponent := Parent;
  while Assigned(OwnerComponent) and not (OwnerComponent is TTUIWindow) do
    OwnerComponent := OwnerComponent.Parent;
  if Assigned(OwnerComponent) then begin
    OwnerWindow := TTUIWindow(OwnerComponent);
    if Assigned(OwnerWindow.FManager) then begin
      if IsPageChild(OwnerWindow.FManager.FSelectionControl) then
        OwnerWindow.FManager.FSelectionControl := nil;
      if IsPageChild(OwnerWindow.FManager.FScrollControl) then begin
        OwnerWindow.FManager.FScrollControl := nil;
        OwnerWindow.FManager.FScrollWindow := nil;
      end;
    end;
  end;
  System.Delete(FTabs, AIndex, 1);
  for i := 0 to High(FChildren) do
    if FChildren[i] = Page then begin
      System.Delete(FChildren, i, 1);
      break;
    end;
  Page.FParent := nil;
  Page.Free;

  if Length(FTabs) = 0 then
    FActiveIndex := -1
  else begin
    NextActive := FActiveIndex;
    if AIndex < FActiveIndex then
      Dec(NextActive)
    else if AIndex = FActiveIndex then
      NextActive := Min(AIndex, High(FTabs));
    FActiveIndex := -1;
    SetActiveIndex(NextActive);
  end;
  FFirstTab := EnsureRange(FFirstTab, 0, Max(0, High(FTabs)));
  EnsureActiveVisible;
  LayoutPages;
  Invalidate;
end;

function TTUITabControl.ProcessChildrenEvent(var AEvent: TTUIEvent): Boolean;
begin
  Result := False;
  if Assigned(ActivePage) and ActivePage.Visible then
    Result := ActivePage.ProcessEvent(AEvent);
end;

procedure TTUITabControl.Activate;
begin
  inherited Activate;
end;

function TTUITabControl.ProcessEvent(var AEvent: TTUIEvent): Boolean;
var
  TabIndex: SizeInt;
  Part: TTUITabPart;
  CanClose: Boolean;
  InStrip: Boolean;
begin
  if Visible and Enabled and Focused and
    (AEvent.Kind = teKeyPressed) and
    ((AEvent.Key = #$F702) or (AEvent.Key = #$F703)) then begin
    HandleKey(AEvent.Key, AEvent.ShiftState);
    exit(True);
  end;
  if AEvent.Kind = teMouseMove then
    UpdateHover(AEvent.MousePosition, MouseInside);
  if Visible and Enabled and (AEvent.Kind in [teMouseDown, teMouseWheel]) then begin
    InStrip := (AEvent.MousePosition.Y >= Bounds.Top) and
      (AEvent.MousePosition.Y <= Bounds.Top + 1) and
      (AEvent.MousePosition.X >= Bounds.Left) and
      (AEvent.MousePosition.X <= Bounds.Right);
    if InStrip and (AEvent.Kind = teMouseWheel) then begin
      if TabsOverflow then begin
        if (mwUp in AEvent.MouseWheel) or (mwLeft in AEvent.MouseWheel) then
          ScrollTabs(-1)
        else if (mwDown in AEvent.MouseWheel) or (mwRight in AEvent.MouseWheel) then
          ScrollTabs(1);
      end;
      exit(True);
    end;
    if InStrip and (AEvent.Kind = teMouseDown) and
      (mbLeft in AEvent.MouseButton) then begin
      Part := HitTest(AEvent.MousePosition, TabIndex);
      case Part of
        tpScrollLeft: begin
          ScrollTabs(-1);
          exit(True);
        end;
        tpScrollRight: begin
          ScrollTabs(1);
          exit(True);
        end;
        tpAdd: begin
          if Assigned(FOnAddTab) then
            FOnAddTab(Self);
          exit(True);
        end;
        tpClose: begin
          CanClose := True;
          if Assigned(FOnTabClose) then
            FOnTabClose(Self, TabIndex, CanClose);
          if CanClose then begin
            RemoveTab(TabIndex);
            FHoverPart := tpNone;
            FHoverTab := -1;
          end;
          exit(True);
        end;
        tpTab:
          ActiveIndex := TabIndex;
      end;
    end;
  end;
  Result := inherited ProcessEvent(AEvent);
end;

function TTUITabControl.IsHandledKey(AKey: UnicodeChar): Boolean;
begin
  Result := (AKey = #$F702) or (AKey = #$F703);
end;

procedure TTUITabControl.HandleKey(AKey: UnicodeChar;
  AShiftState: TShiftState);
begin
  if Length(FTabs) = 0 then
    exit;
  case AKey of
    #$F702: ActiveIndex := Min(High(FTabs), ActiveIndex + 1);
    #$F703: ActiveIndex := Max(0, ActiveIndex - 1);
  end;
end;

procedure TTUITabControl.Paint(constref ASurface: TTUISurface);
var
  i, j, TabLeft, TabWidth, ClipRight: SizeInt;
  Rect: TRect;
  Base, Pixel, LinePixel, ClosePixel: TTUIPixel;
  Caption, Line: UnicodeString;

  procedure PutText(const AText: UnicodeString; ALeft, ARow: Integer;
    const APixel: TTUIPixel);
  begin
    if (ALeft > ClipRight) or (Length(AText) = 0) then
      exit;
    ASurface.WriteText(AText, TRect.Create(ALeft, ARow,
      Min(ClipRight + 1, ALeft + Length(AText)), ARow + 1), APixel);
  end;

begin
  if (Bounds.Left > Bounds.Right) or (Bounds.Top > Bounds.Bottom) then
    exit;
  ClipRight := Bounds.Right;
  Base := TTUIPixel.Create(' ', [], FTerminal.Theme.WindowForeground,
    FTerminal.Theme.WindowBackground);
  if not Enabled then
    Base.Foreground := Base.Foreground.Darker(35);
  ASurface.FillRect(TRect.Create(Bounds.Left, Bounds.Top, Bounds.Right,
    Bounds.Top + 2), Base);
  Line := '';
  for i := Bounds.Left to Bounds.Right do
    Line := Line + TUISpecialSymbols[ssTabLine];
  PutText(Line, Bounds.Left, Bounds.Top + 2, Base);
  TabLeft := TabAreaLeft;
  ClipRight := TabAreaRight;
  for i := FFirstTab to High(FTabs) do begin
    TabWidth := TabWidthOf(i);
    if TabLeft > ClipRight then
      break;
    Pixel := Base;
    LinePixel := Base;
    if i = FActiveIndex then begin
      Pixel.Foreground := FTerminal.Theme.WindowBackground;
      Pixel.Background := FTerminal.Theme.Accent;
      LinePixel.Foreground := FTerminal.Theme.Accent;
    end else if (FHoverPart in [tpTab, tpClose]) and (FHoverTab = i) then begin
      Pixel.Foreground := FTerminal.Theme.Accent;
      LinePixel.Foreground := FTerminal.Theme.Accent;
    end;
    Line := TUISpecialSymbols[ssTabTopLeft];
    for j := 3 to TabWidth do
      Line := Line + TUISpecialSymbols[ssTabLine];
    Line := Line + TUISpecialSymbols[ssTabTopRight];
    PutText(Line, TabLeft, Bounds.Top, LinePixel);
    PutText(TUISpecialSymbols[ssTabSide], TabLeft, Bounds.Top + 1, LinePixel);
    Caption := ' ' + FTabs[i].Caption + ' ';
    if FClosableTabs then
      Caption := Caption + ' ' + ' ';
    PutText(Caption, TabLeft + 1, Bounds.Top + 1, Pixel);
    if FClosableTabs then begin
      ClosePixel := Pixel;
      if (FHoverPart = tpClose) and (FHoverTab = i) then begin
        ClosePixel.Foreground := FTerminal.Theme.WindowBackground;
        ClosePixel.Background := FTerminal.Theme.Accent;
      end;
      PutText(TUISpecialSymbols[ssTabClose], TabLeft + TabWidth - 3,
        Bounds.Top + 1, ClosePixel);
    end;
    PutText(TUISpecialSymbols[ssTabSide], TabLeft + TabWidth - 1,
      Bounds.Top + 1, LinePixel);
    if i = FActiveIndex then begin
      Caption := '';
      while Length(Caption) < TabWidth - 2 do
        Caption := Caption + ' ';
      PutText(TUISpecialSymbols[ssTabBaseRight], TabLeft, Bounds.Top + 2, Base);
      PutText(Caption, TabLeft + 1, Bounds.Top + 2, Base);
      PutText(TUISpecialSymbols[ssTabBaseLeft], TabLeft + TabWidth - 1,
        Bounds.Top + 2, Base);
    end;
    Inc(TabLeft, TabWidth);
  end;
  ClipRight := Bounds.Right;
  if TabsOverflow then begin
    Pixel := Base;
    Pixel.Foreground := FTerminal.Theme.Accent;
    if FHoverPart = tpScrollLeft then begin
      Pixel.Foreground := FTerminal.Theme.WindowBackground;
      Pixel.Background := FTerminal.Theme.Accent;
    end;
    PutText(TUISpecialSymbols[ssTabScrollLeft], Bounds.Left, Bounds.Top + 1,
      Pixel);
    Pixel := Base;
    Pixel.Foreground := FTerminal.Theme.Accent;
    if FHoverPart = tpScrollRight then begin
      Pixel.Foreground := FTerminal.Theme.WindowBackground;
      Pixel.Background := FTerminal.Theme.Accent;
    end;
    PutText(TUISpecialSymbols[ssTabScrollRight],
      Bounds.Right - AddButtonWidth, Bounds.Top + 1, Pixel);
  end;
  if FShowAddButton then begin
    Pixel := Base;
    LinePixel := Base;
    if FHoverPart = tpAdd then begin
      Pixel.Foreground := FTerminal.Theme.WindowBackground;
      Pixel.Background := FTerminal.Theme.Accent;
      LinePixel.Foreground := FTerminal.Theme.Accent;
    end;
    Line := TUISpecialSymbols[ssTabTopLeft] + TUISpecialSymbols[ssTabLine] +
      TUISpecialSymbols[ssTabTopRight];
    PutText(Line, AddButtonLeft, Bounds.Top, LinePixel);
    PutText(TUISpecialSymbols[ssTabSide], AddButtonLeft, Bounds.Top + 1,
      LinePixel);
    PutText(TUISpecialSymbols[ssTabAdd], AddButtonLeft + 1, Bounds.Top + 1,
      Pixel);
    PutText(TUISpecialSymbols[ssTabSide], AddButtonLeft + 2, Bounds.Top + 1,
      LinePixel);
  end;
end;

procedure TTUITabControl.Resize(AWidth, AHeight: Integer);
begin
  inherited Resize(AWidth, AHeight);
  EnsureActiveVisible;
  LayoutPages;
end;

{ TTUIMultiScriptEditor }

function TTUIMultiScriptEditor.GetScript(AIndex: SizeInt): TTUISourceCodeEditor;
begin
  Result := nil;
  if (AIndex >= 0) and (AIndex < TabCount) and
    (Children[AIndex] is TTUISourceCodeEditor) then
    Result := TTUISourceCodeEditor(Children[AIndex]);
end;

function TTUIMultiScriptEditor.GetActiveEditor: TTUISourceCodeEditor;
begin
  Result := nil;
  if ActivePage is TTUISourceCodeEditor then
    Result := TTUISourceCodeEditor(ActivePage);
end;

function TTUIMultiScriptEditor.GetScriptSource(AIndex: SizeInt): UnicodeString;
var
  Editor: TTUISourceCodeEditor;
  i: SizeInt;
begin
  Result := '';
  Editor := GetScript(AIndex);
  if not Assigned(Editor) then
    exit;
  for i := 0 to Editor.LineCount - 1 do begin
    if i > 0 then
      Result += #10;
    Result += Editor.Lines[i];
  end;
end;

function TTUIMultiScriptEditor.AddScript(const AName: UnicodeString;
  const ASource: UnicodeString): TTUISourceCodeEditor;
var
  i, LineStart: SizeInt;
  IsFirstLine: Boolean;
  ScriptLine: UnicodeString;
begin
  Result := TTUISourceCodeEditor.Create(FTerminal);
  Result.BorderVisible := False;
  IsFirstLine := True;
  LineStart := 1;
  i := 1;
  while i <= Length(ASource) do begin
    if ASource[i] in [#10, #13] then begin
      ScriptLine := Copy(ASource, LineStart, i - LineStart);
      if IsFirstLine then begin
        Result.Lines[0] := ScriptLine;
        IsFirstLine := False;
      end else
        Result.AddLine(ScriptLine);
      if (ASource[i] = #13) and (i < Length(ASource)) and
        (ASource[i + 1] = #10) then
        Inc(i);
      LineStart := i + 1;
    end;
    Inc(i);
  end;
  ScriptLine := Copy(ASource, LineStart, Length(ASource) - LineStart + 1);
  if IsFirstLine then
    Result.Lines[0] := ScriptLine
  else
    Result.AddLine(ScriptLine);

  if AddTab(AName, Result) < 0 then begin
    Result.Free;
    Result := nil;
    exit;
  end;
  ActiveIndex := TabCount - 1;
end;

procedure TTUIMultiScriptEditor.RemoveScript(AIndex: SizeInt);
begin
  RemoveTab(AIndex);
end;

{ TTUIListView }

constructor TTUIListView.Create(const ATerminal: TTUITerminal);
begin
  inherited Create(ATerminal);
  FItems := nil;
  FGroupHeaders := nil;
  FSelectedIndex := -1;
  FScrollOffset := 0;
  FHoveredIndex := -1;
  FHorizontalOffset := 0;
end;

function TTUIListView.GetItem(AIndex: SizeInt): UnicodeString;
begin
  if (AIndex < 0) or (AIndex >= Length(FItems)) then
    Exit('');
  Result := FItems[AIndex];
end;

function TTUIListView.GetCount: SizeInt;
begin
  Result := Length(FItems);
end;

function TTUIListView.GetMaxItemWidth: SizeInt;
var
  i: SizeInt;
begin
  Result := 0;
  for i := 0 to High(FItems) do
    Result := Max(Result, Length(FItems[i]));
end;

function TTUIListView.IsGroupHeader(AIndex: SizeInt): Boolean;
begin
  Result := False;
  if (AIndex >= 0) and (AIndex < Length(FGroupHeaders)) then
    Result := FGroupHeaders[AIndex];
end;

function TTUIListView.FindSelectableIndex(AStart, ADelta: SizeInt): SizeInt;
begin
  Result := AStart;
  while (Result >= 0) and (Result < Count) do begin
    if not IsGroupHeader(Result) then
      exit;
    Inc(Result, ADelta);
  end;
  Result := -1;
end;

procedure TTUIListView.SetSelectedIndex(AValue: SizeInt);
begin
  if (AValue < -1) or (AValue >= Count) then
    Exit;
  if IsGroupHeader(AValue) then begin
    AValue := FindSelectableIndex(AValue + 1, 1);
    if AValue < 0 then
      AValue := FindSelectableIndex(FSelectedIndex - 1, -1);
  end;
  if FSelectedIndex = AValue then
    Exit;
  FSelectedIndex := AValue;
  Invalidate;
end;

procedure TTUIListView.AddItem(const AItem: UnicodeString);
begin
  SetLength(FItems, Count + 1);
  FItems[High(FItems)] := AItem;
  SetLength(FGroupHeaders, Length(FItems));
  FGroupHeaders[High(FGroupHeaders)] := False;
  if FSelectedIndex < 0 then
    FSelectedIndex := High(FItems);
  Invalidate;
end;

procedure TTUIListView.AddGroupHeader(const ACaption: UnicodeString);
begin
  SetLength(FItems, Count + 1);
  FItems[High(FItems)] := ACaption;
  SetLength(FGroupHeaders, Length(FItems));
  FGroupHeaders[High(FGroupHeaders)] := True;
  Invalidate;
end;

procedure TTUIListView.Clear;
begin
  SetLength(FItems, 0);
  SetLength(FGroupHeaders, 0);
  FSelectedIndex := -1;
  FScrollOffset := 0;
  FHoveredIndex := -1;
  FHorizontalOffset := 0;
  Invalidate;
end;

function TTUIListView.IsHandledKey(AKey: UnicodeChar): Boolean;
begin
  Result := (AKey = #$F700) or (AKey = #$F701);
end;

function TTUIListView.ItemIndexAt(const APosition: TPoint): SizeInt;
begin
  Result := -1;
  if (APosition.X < Bounds.Left + 1) or
    (APosition.X >= Bounds.Right) or
    (APosition.Y < Bounds.Top + 1) or
    (APosition.Y >= Bounds.Bottom) then
    Exit;
  Result := APosition.Y - Bounds.Top - 1 + FScrollOffset;
  if Result >= Count then
    Result := -1;
end;

procedure TTUIListView.UpdateHoverAt(const APosition: TPoint);
var
  ItemIndex: SizeInt;
begin
  ItemIndex := ItemIndexAt(APosition);
  if FHoveredIndex <> ItemIndex then begin
    FHoveredIndex := ItemIndex;
    Invalidate;
  end;
end;

procedure TTUIListView.HandleKey(AKey: UnicodeChar; AShiftState: TShiftState);
var
  NextIndex: SizeInt;
begin
  if AKey = #$F700 then begin
    if SelectedIndex < 0 then
      NextIndex := FindSelectableIndex(Count - 1, -1)
    else
      NextIndex := FindSelectableIndex(SelectedIndex - 1, -1);
    if NextIndex < 0 then
      NextIndex := FindSelectableIndex(0, 1);
    SelectedIndex := NextIndex;
  end else if AKey = #$F701 then begin
    if SelectedIndex < 0 then
      NextIndex := FindSelectableIndex(0, 1)
    else
      NextIndex := FindSelectableIndex(SelectedIndex + 1, 1);
    if NextIndex < 0 then
      NextIndex := FindSelectableIndex(Count - 1, -1);
    SelectedIndex := NextIndex;
  end;
  if SelectedIndex >= 0 then begin
    if SelectedIndex < FScrollOffset then
      FScrollOffset := SelectedIndex
    else if SelectedIndex >= FScrollOffset + Max(1, Bounds.Height - 1) then
      FScrollOffset := SelectedIndex - Max(1, Bounds.Height - 1) + 1;
  end;
end;

function TTUIListView.ProcessEvent(var AEvent: TTUIEvent): Boolean;
var
  MaxOffset, ItemIndex, VisibleRows, ThumbHeight, ThumbTop: SizeInt;
  VisibleColumns, MaxHorizontalOffset, HorizontalThumbWidth,
    HorizontalThumbLeft: SizeInt;
  TrackStart, TrackLength, ThumbLength, ThumbOffset,
    ScrollRange, MaxThumbOffset: SizeInt;
  OwnerComponent: TTUIComponent;
  OwnerWindow: TTUIWindow;

  procedure UpdateScrollBar(const APosition: TPoint; AHorizontal: Boolean);
  begin
    if AHorizontal then begin
      TrackStart := Bounds.Left + 1;
      TrackLength := Max(0, Bounds.Width - 2);
      ScrollRange := Max(0, GetMaxItemWidth - TrackLength);
      ThumbLength := Max(1, TrackLength * TrackLength div
        (TrackLength + ScrollRange));
      MaxThumbOffset := TrackLength - ThumbLength;
      if MaxThumbOffset > 0 then begin
        ThumbOffset := EnsureRange(APosition.X - TrackStart -
          FHorizontalScrollBarDragOffset, 0, MaxThumbOffset);
        FHorizontalOffset := Round(ThumbOffset * ScrollRange /
          MaxThumbOffset);
      end;
    end else begin
      TrackStart := Bounds.Top + 1;
      TrackLength := Max(0, Bounds.Height - 1);
      ScrollRange := Max(0, Count - TrackLength);
      ThumbLength := Max(1, TrackLength * TrackLength div
        (TrackLength + ScrollRange));
      MaxThumbOffset := TrackLength - ThumbLength;
      if MaxThumbOffset > 0 then begin
        ThumbOffset := EnsureRange(APosition.Y - TrackStart -
          FVerticalScrollBarDragOffset, 0, MaxThumbOffset);
        FScrollOffset := Round(ThumbOffset * ScrollRange /
          MaxThumbOffset);
      end;
    end;
    Invalidate;
  end;

  procedure CaptureScrollBar(AHorizontal: Boolean);
  begin
    FDraggingHorizontalScrollBar := AHorizontal;
    FDraggingVerticalScrollBar := not AHorizontal;
    OwnerComponent := Parent;
    while Assigned(OwnerComponent) and not (OwnerComponent is TTUIWindow) do
      OwnerComponent := OwnerComponent.Parent;
    if Assigned(OwnerComponent) then begin
      OwnerWindow := TTUIWindow(OwnerComponent);
      if Assigned(OwnerWindow.FManager) then begin
        OwnerWindow.FManager.FScrollWindow := OwnerWindow;
        OwnerWindow.FManager.FScrollControl := Self;
      end;
    end;
  end;
begin
  if AEvent.Kind = teMouseMove then begin
    if FDraggingVerticalScrollBar then begin
      UpdateScrollBar(AEvent.MousePosition, False);
      Exit(True);
    end else if FDraggingHorizontalScrollBar then begin
      UpdateScrollBar(AEvent.MousePosition, True);
      Exit(True);
    end;
  end else if (AEvent.Kind = teMouseUp) and
    (FDraggingVerticalScrollBar or FDraggingHorizontalScrollBar) then begin
    FDraggingVerticalScrollBar := False;
    FDraggingHorizontalScrollBar := False;
    Exit(True);
  end;

  if AEvent.Kind = teMouseMove then
    UpdateHoverAt(AEvent.MousePosition);

  if Enabled and MouseInside and (AEvent.Kind = teMouseWheel) then begin
    if ([mwLeft, mwRight] * AEvent.MouseWheel) <> [] then begin
      VisibleColumns := Max(1, Bounds.Width - 2);
      MaxHorizontalOffset := Max(0, GetMaxItemWidth - VisibleColumns);
      if mwLeft in AEvent.MouseWheel then
        FHorizontalOffset := Max(0, FHorizontalOffset - 3)
      else
        FHorizontalOffset := Min(MaxHorizontalOffset,
          FHorizontalOffset + 3);
    end else begin
      VisibleRows := Max(1, Bounds.Height - 1);
      MaxOffset := Max(0, Count - VisibleRows);
      if mwUp in AEvent.MouseWheel then
        FScrollOffset := Max(0, FScrollOffset - 3)
      else if mwDown in AEvent.MouseWheel then
        FScrollOffset := Min(MaxOffset, FScrollOffset + 3);
    end;
    Invalidate;
    Exit(True);
  end;
  Result := inherited ProcessEvent(AEvent);
  if Enabled and MouseInside and (AEvent.Kind = teMouseDown) and
    (mbLeft in AEvent.MouseButton) and
    (AEvent.MousePosition.X = Bounds.Right) and
    (AEvent.MousePosition.Y > Bounds.Top) and
    (AEvent.MousePosition.Y < Bounds.Bottom) then begin
    VisibleRows := Max(1, Bounds.Height - 1);
    MaxOffset := Max(0, Count - VisibleRows);
    ThumbHeight := Max(1, VisibleRows * VisibleRows div Max(1, Count));
    ThumbTop := Bounds.Top + 1 + Round(FScrollOffset *
      (VisibleRows - ThumbHeight) / Max(1, MaxOffset));
    if (AEvent.MousePosition.Y >= ThumbTop) and
      (AEvent.MousePosition.Y < ThumbTop + ThumbHeight) then begin
      FVerticalScrollBarDragOffset := AEvent.MousePosition.Y - ThumbTop;
      CaptureScrollBar(False);
    end else if AEvent.MousePosition.Y < ThumbTop then
      FScrollOffset := Max(0, FScrollOffset - VisibleRows)
    else if AEvent.MousePosition.Y >= ThumbTop + ThumbHeight then
      FScrollOffset := Min(MaxOffset, FScrollOffset + VisibleRows);
    Invalidate;
    Exit(True);
  end;
  if Enabled and MouseInside and (AEvent.Kind = teMouseDown) and
    (mbLeft in AEvent.MouseButton) and
    (AEvent.MousePosition.Y = Bounds.Bottom) and
    (AEvent.MousePosition.X > Bounds.Left) and
    (AEvent.MousePosition.X < Bounds.Right) then begin
    VisibleColumns := Max(1, Bounds.Width - 2);
    MaxHorizontalOffset := Max(0, GetMaxItemWidth - VisibleColumns);
    HorizontalThumbWidth := Max(1, VisibleColumns * VisibleColumns div
      Max(1, GetMaxItemWidth));
    HorizontalThumbLeft := Bounds.Left + 1 + Round(FHorizontalOffset *
      (VisibleColumns - HorizontalThumbWidth) /
      Max(1, MaxHorizontalOffset));
    if (AEvent.MousePosition.X >= HorizontalThumbLeft) and
      (AEvent.MousePosition.X < HorizontalThumbLeft +
        HorizontalThumbWidth) then begin
      FHorizontalScrollBarDragOffset :=
        AEvent.MousePosition.X - HorizontalThumbLeft;
      CaptureScrollBar(True);
    end else if AEvent.MousePosition.X < HorizontalThumbLeft then
      FHorizontalOffset := Max(0, FHorizontalOffset - VisibleColumns)
    else if AEvent.MousePosition.X >=
      HorizontalThumbLeft + HorizontalThumbWidth then
      FHorizontalOffset := Min(MaxHorizontalOffset,
        FHorizontalOffset + VisibleColumns);
    Invalidate;
    Exit(True);
  end;
  if Result and (AEvent.Kind = teMouseDown) and MouseInside and
    (mbLeft in AEvent.MouseButton) then begin
    ItemIndex := ItemIndexAt(AEvent.MousePosition);
    if (ItemIndex >= 0) and (ItemIndex < Count) and
      not IsGroupHeader(ItemIndex) then
      SelectedIndex := ItemIndex;
  end;
end;

procedure TTUIListView.Paint(constref ASurface: TTUISurface);
var
  i, Row, VisibleRows, ThumbHeight, ThumbTop: SizeInt;
  VisibleColumns, MaxHorizontalOffset, HorizontalThumbWidth,
    HorizontalThumbLeft: SizeInt;
  Pixel: TTUIPixel;
  LineBounds, TextBounds: TRect;
  TotalVisible: SizeInt;
  MaxItemWidth: SizeInt;
  TrackPixel: TTUIPixel;
  DisplayText: UnicodeString;
begin
  DrawFrame(ASurface, FTerminal.Theme.WindowBackground,
    FTerminal.Theme.WindowBorder);
  Pixel := TTUIPixel.Create(' ', [], FTerminal.Theme.WindowForeground,
    FTerminal.Theme.WindowBackground);
  VisibleRows := Max(0, Bounds.Height - 1);
  VisibleColumns := Max(0, Bounds.Width - 2);
  MaxItemWidth := GetMaxItemWidth;
  MaxHorizontalOffset := Max(0, MaxItemWidth - VisibleColumns);
  FHorizontalOffset := EnsureRange(FHorizontalOffset, 0, MaxHorizontalOffset);
  Row := 0;
  for i := FScrollOffset to High(FItems) do begin
    if Row >= VisibleRows then
      break;
    LineBounds := Bounds;
    LineBounds.Left := Bounds.Left + 1;
    LineBounds.Right := Bounds.Right - 1;
    LineBounds.Top := Bounds.Top + 1 + Row;
    LineBounds.Bottom := LineBounds.Top;
    if IsGroupHeader(i) then
      Pixel := TTUIPixel.Create(' ', [ptsBold],
        FTerminal.Theme.WindowForeground,
        FTerminal.Theme.WindowBackground)
    else if i = FSelectedIndex then
      Pixel := TTUIPixel.Create(' ', [],
        FTerminal.Theme.MenuSelectedBackground.AutoLight(90),
        FTerminal.Theme.MenuSelectedBackground)
    else if i = FHoveredIndex then
        Pixel := TTUIPixel.Create(' ',
          [], FTerminal.Theme.MenuSelectedBackground.AutoLight(90),
          FTerminal.Theme.MenuSelectedBackground)
    else
      Pixel := TTUIPixel.Create(' ', [], FTerminal.Theme.WindowForeground,
        FTerminal.Theme.WindowBackground);
    ASurface.FillRect(LineBounds, Pixel);
    TextBounds := LineBounds;
    DisplayText := Copy(FItems[i], FHorizontalOffset + 1, VisibleColumns);
    ASurface.WriteText(DisplayText, TextBounds, Pixel);
    Inc(Row);
  end;

  TotalVisible := Count;
  if (VisibleRows > 0) and (TotalVisible > VisibleRows) then begin
    ThumbHeight := Max(1, VisibleRows * VisibleRows div TotalVisible);
    ThumbTop := Bounds.Top + 1 + Round(FScrollOffset *
      (VisibleRows - ThumbHeight) / Max(1, TotalVisible - VisibleRows));
    TrackPixel := TTUIPixel.Create(' ', [],
      FTerminal.Theme.WindowForeground, FTerminal.Theme.ScrollbarTrack);
    for i := Bounds.Top + 1 to Bounds.Bottom - 1 do
      ASurface.UpdatePixel(Bounds.Right, i, TrackPixel);
    TrackPixel.Background := FTerminal.Theme.ScrollbarThumb;
    for i := ThumbTop to ThumbTop + ThumbHeight - 1 do
      ASurface.UpdatePixel(Bounds.Right, i, TrackPixel);
  end;
  if (VisibleColumns > 0) and (MaxItemWidth > VisibleColumns) then begin
    HorizontalThumbWidth := Max(1,
      VisibleColumns * VisibleColumns div MaxItemWidth);
    HorizontalThumbLeft := Bounds.Left + 1 + Round(FHorizontalOffset *
      (VisibleColumns - HorizontalThumbWidth) /
      Max(1, MaxHorizontalOffset));
    TrackPixel := TTUIPixel.Create(' ', [],
      FTerminal.Theme.WindowForeground, FTerminal.Theme.ScrollbarTrack);
    for i := Bounds.Left + 1 to Bounds.Right - 1 do
      ASurface.UpdatePixel(i, Bounds.Bottom, TrackPixel);
    TrackPixel.Background := FTerminal.Theme.ScrollbarThumb;
    for i := HorizontalThumbLeft to
      HorizontalThumbLeft + HorizontalThumbWidth - 1 do
      ASurface.UpdatePixel(i, Bounds.Bottom, TrackPixel);
  end;
end;

{ TTUITreeNode }

constructor TTUITreeNode.Create(const AText: UnicodeString);
begin
  inherited Create;
  FText := AText;
  FExpanded := True;
  FHasChildren := False;
  FChildren := nil;
  FOnChange := nil;
end;

procedure TTUITreeNode.SetText(const AValue: UnicodeString);
begin
  if FText = AValue then
    exit;
  FText := AValue;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TTUITreeNode.SetExpanded(AValue: Boolean);
begin
  if FExpanded = AValue then
    exit;
  FExpanded := AValue;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TTUITreeNode.SetHasChildren(AValue: Boolean);
begin
  if FHasChildren = AValue then
    Exit;
  FHasChildren := AValue;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

destructor TTUITreeNode.Destroy;
var
  i: SizeInt;
begin
  for i := 0 to High(FChildren) do
    FChildren[i].Free;
  inherited Destroy;
end;

function TTUITreeNode.Add(const AText: UnicodeString): TTUITreeNode;
begin
  Result := TTUITreeNode.Create(AText);
  Result.FOnChange := FOnChange;
  SetLength(FChildren, Length(FChildren) + 1);
  FChildren[High(FChildren)] := Result;
  FHasChildren := True;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

{ TTUITreeView }

constructor TTUITreeView.Create(const ATerminal: TTUITerminal);
begin
  inherited Create(ATerminal);
  FRoots := nil;
  FSelectedNode := nil;
  FHoveredNode := nil;
  FScrollOffset := 0;
  FHorizontalOffset := 0;
  FOnExpand := nil;
end;

destructor TTUITreeView.Destroy;
var
  i: SizeInt;
begin
  for i := 0 to High(FRoots) do
    FRoots[i].Free;
  inherited Destroy;
end;

function TTUITreeView.AddRoot(const AText: UnicodeString): TTUITreeNode;
begin
  Result := TTUITreeNode.Create(AText);
  Result.FOnChange := @NodeChanged;
  SetLength(FRoots, Length(FRoots) + 1);
  FRoots[High(FRoots)] := Result;
  if not Assigned(FSelectedNode) then
    FSelectedNode := Result;
  Invalidate;
end;

procedure TTUITreeView.SelectNode(ANode: TTUITreeNode);
begin
  if FSelectedNode = ANode then
    Exit;
  FSelectedNode := ANode;
  Invalidate;
end;

procedure TTUITreeView.SetNodeExpanded(ANode: TTUITreeNode;
  AExpanded: Boolean);
var
  i, VisibleCount, MaxOffset: SizeInt;
begin
  if not Assigned(ANode) or
    (ANode.Expanded = AExpanded) or
    (AExpanded and not ANode.HasChildren) then
    Exit;
  ANode.Expanded := AExpanded;
  if AExpanded and Assigned(FOnExpand) then
    FOnExpand(ANode);
  VisibleCount := 0;
  for i := 0 to High(FRoots) do
    Inc(VisibleCount, CountVisibleNodes(FRoots[i]));
  MaxOffset := Max(0, VisibleCount - Max(1, GetVisibleRows));
  FScrollOffset := Min(FScrollOffset, MaxOffset);
  Invalidate;
end;

procedure TTUITreeView.UpdateHoverAt(const APosition: TPoint);
var
  Node: TTUITreeNode;
begin
  Node := NodeAtPosition(APosition);
  if FHoveredNode <> Node then begin
    FHoveredNode := Node;
    Invalidate;
  end;
end;

function TTUITreeView.NodeAtPosition(const APosition: TPoint): TTUITreeNode;
var
  TargetRow, Row, i, BorderInset: SizeInt;
  HasVertical, HasHorizontal: Boolean;
begin
  Result := nil;
  BorderInset := Ord(BorderVisible);
  GetScrollBarState(HasVertical, HasHorizontal);
  if (APosition.X < Bounds.Left + BorderInset) or
    (APosition.X > Bounds.Right - BorderInset) or
    (APosition.Y < Bounds.Top + BorderInset) or
    (APosition.Y > Bounds.Bottom - BorderInset) or
    (HasVertical and
      (APosition.X = Bounds.Right)) or
    (HasHorizontal and
      (APosition.Y = Bounds.Bottom)) then
    Exit;
  TargetRow := APosition.Y - Bounds.Top - BorderInset + FScrollOffset;
  Row := 0;
  for i := 0 to High(FRoots) do begin
    FindVisibleNode(FRoots[i], Row, TargetRow, Result);
    if Assigned(Result) then
      Exit;
  end;
end;

procedure TTUITreeView.NodeChanged(Sender: TObject);
begin
  Invalidate;
end;

procedure TTUITreeView.DrawNode(constref ASurface: TTUISurface;
  ANode: TTUITreeNode; ADepth: SizeInt; var ARow: SizeInt;
  AHoveredNode: TTUITreeNode; AVisibleRows, AVisibleColumns,
  ABorderInset: SizeInt);
var
  i: SizeInt;
  TextBounds: TRect;
  Pixel: TTUIPixel;
  Prefix, NodeText: UnicodeString;
begin
  if (ARow >= FScrollOffset) and
    (ARow < FScrollOffset + AVisibleRows) then begin
    TextBounds := TRect.Create(Bounds.Left + ABorderInset,
      Bounds.Top + ABorderInset + ARow - FScrollOffset,
      Bounds.Left + ABorderInset + AVisibleColumns - 1,
      Bounds.Top + ABorderInset + ARow - FScrollOffset);
    TextBounds.Bottom := TextBounds.Top;
    Pixel := TTUIPixel.Create(' ', [], FTerminal.Theme.WindowForeground,
      FTerminal.Theme.WindowBackground);
    Prefix := StringOfChar(' ', ADepth * 2);
    if ANode.HasChildren then begin
      if ANode.Expanded then
        Prefix := Prefix + '- '
      else
        Prefix := Prefix + '+ ';
    end else
      Prefix := Prefix + '  ';
    NodeText := Copy(Prefix + ANode.Text, FHorizontalOffset + 1,
      AVisibleColumns);
    if ANode = FSelectedNode then begin
      Pixel.Background := FTerminal.Theme.MenuSelectedBackground;
      Pixel.Foreground :=
        FTerminal.Theme.MenuSelectedBackground.AutoLight(90);
    end else if ANode = AHoveredNode then begin
      Pixel.Background := FTerminal.Theme.MenuSelectedBackground;
      Pixel.Foreground :=
        FTerminal.Theme.MenuSelectedBackground.AutoLight(90);
    end;
    ASurface.FillRect(TextBounds, Pixel);
    ASurface.WriteText(NodeText, TextBounds, Pixel);
  end;
  Inc(ARow);
  if ANode.Expanded then
    for i := 0 to High(ANode.Children) do
      DrawNode(ASurface, ANode.Children[i], ADepth + 1, ARow,
        AHoveredNode, AVisibleRows, AVisibleColumns, ABorderInset);
end;

procedure TTUITreeView.FindVisibleNode(ANode: TTUITreeNode;
  var ARow: SizeInt; ATargetRow: SizeInt; var AFound: TTUITreeNode);
var
  i: SizeInt;
begin
  if ARow = ATargetRow then begin
    AFound := ANode;
    exit;
  end;
  Inc(ARow);
  if ANode.Expanded then
    for i := 0 to High(ANode.Children) do begin
      FindVisibleNode(ANode.Children[i], ARow, ATargetRow, AFound);
      if Assigned(AFound) then
        exit;
    end;
end;

procedure TTUITreeView.FindNodeRow(ANode: TTUITreeNode; var ARow: SizeInt;
  ATarget: TTUITreeNode; var AFoundRow: SizeInt);
var
  i: SizeInt;
begin
  if ANode = ATarget then
    AFoundRow := ARow;
  Inc(ARow);
  if ANode.Expanded then
    for i := 0 to High(ANode.Children) do
      FindNodeRow(ANode.Children[i], ARow, ATarget, AFoundRow);
end;

function TTUITreeView.FindNodeDepth(ANode, ATarget: TTUITreeNode;
  ADepth: SizeInt): SizeInt;
var
  i: SizeInt;
begin
  if ANode = ATarget then
    Exit(ADepth);
  if ANode.Expanded then
    for i := 0 to High(ANode.Children) do begin
      Result := FindNodeDepth(ANode.Children[i], ATarget, ADepth + 1);
      if Result >= 0 then
        Exit;
    end;
  Result := -1;
end;

function TTUITreeView.CountVisibleNodes(ANode: TTUITreeNode): SizeInt;
var
  i: SizeInt;
begin
  Result := 1;
  if ANode.Expanded then
    for i := 0 to High(ANode.Children) do
      Inc(Result, CountVisibleNodes(ANode.Children[i]));
end;

function TTUITreeView.MaxNodeWidth(ANode: TTUITreeNode;
  ADepth: SizeInt): SizeInt;
var
  i: SizeInt;
  NodeWidth: SizeInt;
begin
  NodeWidth := ADepth * 2 + 2 + Length(ANode.Text);
  Result := NodeWidth;
  if ANode.Expanded then
    for i := 0 to High(ANode.Children) do
      Result := Max(Result,
        MaxNodeWidth(ANode.Children[i], ADepth + 1));
end;

procedure TTUITreeView.GetScrollBarState(out AVertical,
  AHorizontal: Boolean);
var
  i, TotalVisible, BaseRows, BaseColumns: SizeInt;
  MaxContentWidth: SizeInt;
  NextVertical, NextHorizontal: Boolean;
begin
  TotalVisible := 0;
  MaxContentWidth := 0;
  for i := 0 to High(FRoots) do begin
    Inc(TotalVisible, CountVisibleNodes(FRoots[i]));
    MaxContentWidth := Max(MaxContentWidth, MaxNodeWidth(FRoots[i], 0));
  end;
  BaseRows := Max(0, Bounds.Height + 1 - 2 * Ord(BorderVisible));
  BaseColumns := Max(0, Bounds.Width - 2 * Ord(BorderVisible));
  AVertical := False;
  AHorizontal := False;
  repeat
    NextVertical := TotalVisible > Max(0, BaseRows -
      Ord(not BorderVisible and AHorizontal));
    NextHorizontal := MaxContentWidth > Max(0, BaseColumns -
      Ord(not BorderVisible and AVertical));
    if (NextVertical = AVertical) and
      (NextHorizontal = AHorizontal) then
      break;
    AVertical := NextVertical;
    AHorizontal := NextHorizontal;
  until False;
end;

function TTUITreeView.GetVisibleRows: SizeInt;
var
  HasVertical, HasHorizontal: Boolean;
begin
  Result := Max(0, Bounds.Height + 1 - 2 * Ord(BorderVisible));
  GetScrollBarState(HasVertical, HasHorizontal);
  if not BorderVisible and HasHorizontal then
    Dec(Result);
  Result := Max(0, Result);
end;

function TTUITreeView.GetVisibleColumns: SizeInt;
var
  HasVertical, HasHorizontal: Boolean;
begin
  Result := Max(0, Bounds.Width - 2 * Ord(BorderVisible));
  GetScrollBarState(HasVertical, HasHorizontal);
  if not BorderVisible and HasVertical then
    Dec(Result);
  Result := Max(0, Result);
end;

procedure TTUITreeView.Paint(constref ASurface: TTUISurface);
var
  i, Row: SizeInt;
  Pixel: TTUIPixel;
  FillBounds: TRect;
  TotalVisible, VisibleRows, ThumbHeight, ThumbTop: SizeInt;
  VisibleColumns, MaxContentWidth, MaxHorizontalOffset,
    HorizontalThumbWidth, HorizontalThumbLeft: SizeInt;
  BorderInset: SizeInt;
  HasVertical, HasHorizontal: Boolean;
  TrackPixel: TTUIPixel;
begin
  DrawFrame(ASurface, FTerminal.Theme.WindowBackground,
    FTerminal.Theme.WindowBorder);
  BorderInset := Ord(BorderVisible);
  Pixel := TextPixel;
  GetScrollBarState(HasVertical, HasHorizontal);
  VisibleRows := Max(0, Bounds.Height + 1 - 2 * BorderInset -
    Ord(not BorderVisible and HasHorizontal));
  VisibleColumns := Max(0, Bounds.Width - 2 * BorderInset -
    Ord(not BorderVisible and HasVertical));
  FillBounds := TRect.Create(Bounds.Left + BorderInset,
    Bounds.Top + BorderInset,
    Bounds.Left + BorderInset + VisibleColumns - 1,
    Bounds.Top + BorderInset + VisibleRows - 1);
  ASurface.FillRect(FillBounds, Pixel);
  MaxContentWidth := 0;
  for i := 0 to High(FRoots) do
    MaxContentWidth := Max(MaxContentWidth, MaxNodeWidth(FRoots[i], 0));
  MaxHorizontalOffset := Max(0, MaxContentWidth - VisibleColumns);
  FHorizontalOffset := EnsureRange(FHorizontalOffset, 0, MaxHorizontalOffset);
  Row := 0;
  for i := 0 to High(FRoots) do
    DrawNode(ASurface, FRoots[i], 0, Row, FHoveredNode, VisibleRows,
      VisibleColumns, BorderInset);

  TotalVisible := 0;
  for i := 0 to High(FRoots) do
    Inc(TotalVisible, CountVisibleNodes(FRoots[i]));
  if (VisibleRows > 0) and (TotalVisible > VisibleRows) then begin
    ThumbHeight := Max(1, VisibleRows * VisibleRows div TotalVisible);
    ThumbTop := Bounds.Top + BorderInset + Round(FScrollOffset *
      (VisibleRows - ThumbHeight) / Max(1, TotalVisible - VisibleRows));
    TrackPixel := TTUIPixel.Create(' ', [],
      FTerminal.Theme.WindowForeground, FTerminal.Theme.ScrollbarTrack);
    for i := Bounds.Top + BorderInset to Bounds.Top + BorderInset +
      VisibleRows - 1 do
      ASurface.UpdatePixel(Bounds.Right, i, TrackPixel);
    TrackPixel.Background := FTerminal.Theme.ScrollbarThumb;
    for i := ThumbTop to ThumbTop + ThumbHeight - 1 do
      ASurface.UpdatePixel(Bounds.Right, i, TrackPixel);
  end;
  if (VisibleColumns > 0) and (MaxContentWidth > VisibleColumns) then begin
    HorizontalThumbWidth := Max(1, VisibleColumns * VisibleColumns div
      MaxContentWidth);
    HorizontalThumbLeft := Bounds.Left + BorderInset + Round(FHorizontalOffset *
      (VisibleColumns - HorizontalThumbWidth) /
      Max(1, MaxHorizontalOffset));
    TrackPixel := TTUIPixel.Create(' ', [],
      FTerminal.Theme.WindowForeground, FTerminal.Theme.ScrollbarTrack);
    for i := Bounds.Left + BorderInset to Bounds.Left + BorderInset +
      VisibleColumns - 1 do
      ASurface.UpdatePixel(i, Bounds.Bottom, TrackPixel);
    TrackPixel.Background := FTerminal.Theme.ScrollbarThumb;
    for i := HorizontalThumbLeft to
      HorizontalThumbLeft + HorizontalThumbWidth - 1 do
      ASurface.UpdatePixel(i, Bounds.Bottom, TrackPixel);
  end;
end;

function TTUITreeView.IsHandledKey(AKey: UnicodeChar): Boolean;
begin
  Result := (AKey = #$F700) or (AKey = #$F701) or
    (AKey = #$F702) or (AKey = #$F703);
end;

procedure TTUITreeView.HandleKey(AKey: UnicodeChar; AShiftState: TShiftState);
var
  Row, CurrentRow, TargetRow, i: SizeInt;
  Node: TTUITreeNode;
begin
  if AKey = #$F702 then begin
    SetNodeExpanded(FSelectedNode, True);
  end else if AKey = #$F703 then begin
    SetNodeExpanded(FSelectedNode, False);
  end else if Assigned(FSelectedNode) then begin
    Row := 0;
    CurrentRow := -1;
    for i := 0 to High(FRoots) do begin
      FindNodeRow(FRoots[i], Row, FSelectedNode, CurrentRow);
    end;
    TargetRow := CurrentRow;
    if AKey = #$F700 then
      Dec(TargetRow)
    else
      Inc(TargetRow);
    Row := 0;
    Node := nil;
    for i := 0 to High(FRoots) do begin
      FindVisibleNode(FRoots[i], Row, TargetRow, Node);
      if Assigned(Node) then
        break;
    end;
    if Assigned(Node) then
      FSelectedNode := Node;
    Row := 0;
    CurrentRow := -1;
    for i := 0 to High(FRoots) do
      FindNodeRow(FRoots[i], Row, FSelectedNode, CurrentRow);
    if CurrentRow < FScrollOffset then
      FScrollOffset := CurrentRow
    else if CurrentRow >= FScrollOffset + Max(1, GetVisibleRows) then
      FScrollOffset := CurrentRow - Max(1, GetVisibleRows) + 1;
  end;
  Invalidate;
end;

function TTUITreeView.ProcessEvent(var AEvent: TTUIEvent): Boolean;
var
  i, VisibleCount, MaxOffset, Depth, ThumbHeight, ThumbTop, VisibleRows,
    VisibleColumns, MaxContentWidth, MaxHorizontalOffset,
    HorizontalThumbWidth, HorizontalThumbLeft: SizeInt;
  BorderInset: SizeInt;
  HasVertical, HasHorizontal: Boolean;
  TrackStart, TrackLength, ThumbLength, ThumbOffset,
    ScrollRange, MaxThumbOffset: SizeInt;
  OwnerComponent: TTUIComponent;
  OwnerWindow: TTUIWindow;
  Node: TTUITreeNode;

  procedure UpdateScrollBar(const APosition: TPoint; AHorizontal: Boolean);
  var
    RootIndex: SizeInt;
  begin
    if AHorizontal then begin
      BorderInset := Ord(BorderVisible);
      TrackStart := Bounds.Left + BorderInset;
      TrackLength := GetVisibleColumns;
      MaxContentWidth := 0;
      for RootIndex := 0 to High(FRoots) do
        MaxContentWidth := Max(MaxContentWidth,
          MaxNodeWidth(FRoots[RootIndex], 0));
      ScrollRange := Max(0, MaxContentWidth - TrackLength);
      ThumbLength := Max(1, TrackLength * TrackLength div
        (TrackLength + ScrollRange));
      MaxThumbOffset := TrackLength - ThumbLength;
      if MaxThumbOffset > 0 then begin
        ThumbOffset := EnsureRange(APosition.X - TrackStart -
          FHorizontalScrollBarDragOffset, 0, MaxThumbOffset);
        FHorizontalOffset := Round(ThumbOffset * ScrollRange /
          MaxThumbOffset);
      end;
    end else begin
      BorderInset := Ord(BorderVisible);
      TrackStart := Bounds.Top + BorderInset;
      TrackLength := GetVisibleRows;
      VisibleCount := 0;
      for RootIndex := 0 to High(FRoots) do
        Inc(VisibleCount, CountVisibleNodes(FRoots[RootIndex]));
      ScrollRange := Max(0, VisibleCount - TrackLength);
      ThumbLength := Max(1, TrackLength * TrackLength div
        (TrackLength + ScrollRange));
      MaxThumbOffset := TrackLength - ThumbLength;
      if MaxThumbOffset > 0 then begin
        ThumbOffset := EnsureRange(APosition.Y - TrackStart -
          FVerticalScrollBarDragOffset, 0, MaxThumbOffset);
        FScrollOffset := Round(ThumbOffset * ScrollRange /
          MaxThumbOffset);
      end;
    end;
    Invalidate;
  end;

  procedure CaptureScrollBar(AHorizontal: Boolean);
  begin
    FDraggingHorizontalScrollBar := AHorizontal;
    FDraggingVerticalScrollBar := not AHorizontal;
    OwnerComponent := Parent;
    while Assigned(OwnerComponent) and not (OwnerComponent is TTUIWindow) do
      OwnerComponent := OwnerComponent.Parent;
    if Assigned(OwnerComponent) then begin
      OwnerWindow := TTUIWindow(OwnerComponent);
      if Assigned(OwnerWindow.FManager) then begin
        OwnerWindow.FManager.FScrollWindow := OwnerWindow;
        OwnerWindow.FManager.FScrollControl := Self;
      end;
    end;
  end;
begin
  BorderInset := Ord(BorderVisible);
  GetScrollBarState(HasVertical, HasHorizontal);
  if AEvent.Kind = teMouseMove then begin
    if FDraggingVerticalScrollBar then begin
      UpdateScrollBar(AEvent.MousePosition, False);
      Exit(True);
    end else if FDraggingHorizontalScrollBar then begin
      UpdateScrollBar(AEvent.MousePosition, True);
      Exit(True);
    end;
  end else if (AEvent.Kind = teMouseUp) and
    (FDraggingVerticalScrollBar or FDraggingHorizontalScrollBar) then begin
    FDraggingVerticalScrollBar := False;
    FDraggingHorizontalScrollBar := False;
    Exit(True);
  end;

  if AEvent.Kind = teMouseMove then
    UpdateHoverAt(AEvent.MousePosition);

  if Enabled and MouseInside and (AEvent.Kind = teMouseWheel) then begin
    if ([mwLeft, mwRight] * AEvent.MouseWheel) <> [] then begin
      VisibleColumns := Max(1, GetVisibleColumns);
      MaxContentWidth := 0;
      for i := 0 to High(FRoots) do
        MaxContentWidth := Max(MaxContentWidth, MaxNodeWidth(FRoots[i], 0));
      MaxHorizontalOffset := Max(0, MaxContentWidth - VisibleColumns);
      if mwLeft in AEvent.MouseWheel then
        FHorizontalOffset := Max(0, FHorizontalOffset - 3)
      else
        FHorizontalOffset := Min(MaxHorizontalOffset,
          FHorizontalOffset + 3);
    end else begin
      VisibleCount := 0;
      for i := 0 to High(FRoots) do
        Inc(VisibleCount, CountVisibleNodes(FRoots[i]));
      VisibleRows := Max(1, GetVisibleRows);
      MaxOffset := Max(0, VisibleCount - VisibleRows);
      if mwUp in AEvent.MouseWheel then
        FScrollOffset := Max(0, FScrollOffset - 3)
      else if mwDown in AEvent.MouseWheel then
        FScrollOffset := Min(MaxOffset, FScrollOffset + 3);
    end;
    Invalidate;
    Exit(True);
  end;
  if Enabled and MouseInside and (AEvent.Kind = teMouseDown) and
    (mbLeft in AEvent.MouseButton) and
    HasVertical and
    (AEvent.MousePosition.X = Bounds.Right) and
    (AEvent.MousePosition.Y >= Bounds.Top + BorderInset) and
    (AEvent.MousePosition.Y < Bounds.Top + BorderInset + GetVisibleRows) then begin
    VisibleCount := 0;
    for i := 0 to High(FRoots) do
      Inc(VisibleCount, CountVisibleNodes(FRoots[i]));
    VisibleRows := Max(1, GetVisibleRows);
    MaxOffset := Max(0, VisibleCount - VisibleRows);
    ThumbHeight := Max(1, VisibleRows * VisibleRows div
      Max(1, VisibleCount));
    ThumbTop := Bounds.Top + BorderInset + Round(FScrollOffset *
      (VisibleRows - ThumbHeight) / Max(1, MaxOffset));
    if (AEvent.MousePosition.Y >= ThumbTop) and
      (AEvent.MousePosition.Y < ThumbTop + ThumbHeight) then begin
      FVerticalScrollBarDragOffset := AEvent.MousePosition.Y - ThumbTop;
      CaptureScrollBar(False);
    end else if AEvent.MousePosition.Y < ThumbTop then
      FScrollOffset := Max(0, FScrollOffset - VisibleRows)
    else if AEvent.MousePosition.Y >= ThumbTop + ThumbHeight then
      FScrollOffset := Min(MaxOffset,
        FScrollOffset + VisibleRows);
    Invalidate;
    Exit(True);
  end;
  if Enabled and MouseInside and (AEvent.Kind = teMouseDown) and
    (mbLeft in AEvent.MouseButton) and
    HasHorizontal and
    (AEvent.MousePosition.Y = Bounds.Bottom) and
    (AEvent.MousePosition.X >= Bounds.Left + BorderInset) and
    (AEvent.MousePosition.X <
      Bounds.Left + BorderInset + GetVisibleColumns) then begin
    VisibleColumns := Max(1, GetVisibleColumns);
    MaxContentWidth := 0;

    for i := 0 to High(FRoots) do
      MaxContentWidth := Max(MaxContentWidth, MaxNodeWidth(FRoots[i], 0));
    MaxHorizontalOffset := Max(0, MaxContentWidth - VisibleColumns);

    if MaxHorizontalOffset > 0 then begin
      HorizontalThumbWidth := Max(1,
        VisibleColumns * VisibleColumns div MaxContentWidth);
      HorizontalThumbLeft := Bounds.Left + BorderInset + Round(FHorizontalOffset *
        (VisibleColumns - HorizontalThumbWidth) / MaxHorizontalOffset);
      if (AEvent.MousePosition.X >= HorizontalThumbLeft) and
        (AEvent.MousePosition.X < HorizontalThumbLeft +
          HorizontalThumbWidth) then begin
        FHorizontalScrollBarDragOffset :=
          AEvent.MousePosition.X - HorizontalThumbLeft;
        CaptureScrollBar(True);
      end else if AEvent.MousePosition.X < HorizontalThumbLeft then
        FHorizontalOffset := Max(0, FHorizontalOffset - VisibleColumns)
      else if AEvent.MousePosition.X >=
        HorizontalThumbLeft + HorizontalThumbWidth then
        FHorizontalOffset := Min(MaxHorizontalOffset,
          FHorizontalOffset + VisibleColumns);
    end;

    Invalidate;
    exit(True);
  end;

  Result := inherited ProcessEvent(AEvent);

  if Result and (AEvent.Kind = teMouseDown) and MouseInside and
    (mbLeft in AEvent.MouseButton) then begin
    Node := NodeAtPosition(AEvent.MousePosition);
    if Assigned(Node) then begin
      FSelectedNode := Node;
      Depth := -1;
      for i := 0 to High(FRoots) do begin
        Depth := FindNodeDepth(FRoots[i], Node, 0);
        if Depth >= 0 then
          Break;
      end;
      if Node.HasChildren and
        (AEvent.MousePosition.X <= Bounds.Left + 2 + Depth * 2) then
        SetNodeExpanded(Node, not Node.Expanded);
      Invalidate;
    end;
  end else if Result and (AEvent.Kind = teMouseDblClick) and MouseInside and
    (mbLeft in AEvent.MouseButton) then begin
    Node := NodeAtPosition(AEvent.MousePosition);
    if Assigned(Node) and Node.HasChildren then begin
      FSelectedNode := Node;
      SetNodeExpanded(Node, not Node.Expanded);
      Invalidate;
    end;
  end;
end;

{ TTUIComboBox }

constructor TTUIComboBox.Create(const ATerminal: TTUITerminal);
begin
  inherited Create(ATerminal);
  FItems := nil;
  FSelectedIndex := -1;
  FDropMenu := TTUIMenu.Create(ATerminal);
  FOnChange := nil;
end;

destructor TTUIComboBox.Destroy;
begin
  CloseDropDown;
  FDropMenu.Free;
  inherited Destroy;
end;

function TTUIComboBox.GetItem(AIndex: SizeInt): UnicodeString;
begin
  if (AIndex < 0) or (AIndex >= Length(FItems)) then
    exit('');
  Result := FItems[AIndex];
end;

function TTUIComboBox.GetCount: SizeInt;
begin
  Result := Length(FItems);
end;

function TTUIComboBox.GetExpanded: Boolean;
begin
  Result := FTerminal.Screen.PopupMenusManager.CurrentItems =
    FDropMenu.ItemsPointer;
end;

procedure TTUIComboBox.SetSelectedIndex(AValue: SizeInt);
begin
  if (AValue < -1) or (AValue >= Count) or (FSelectedIndex = AValue) then
    exit;
  FSelectedIndex := AValue;
  Invalidate;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TTUIComboBox.AddItem(const AItem: UnicodeString);
var
  MenuItem: TTUIComboMenuItem;
begin
  SetLength(FItems, Count + 1);
  FItems[High(FItems)] := AItem;
  MenuItem := TTUIComboMenuItem.Create(nil);
  MenuItem.Caption := AItem;
  MenuItem.ComboBox := Self;
  MenuItem.ItemIndex := High(FItems);
  MenuItem.OnExecute := @ExecuteComboMenuItem;
  FDropMenu.AddItem(MenuItem);
  if FSelectedIndex < 0 then
    FSelectedIndex := 0;
  Invalidate;
end;

procedure TTUIComboBox.CloseDropDown;
begin
  if GetExpanded then
    FTerminal.Screen.PopupMenusManager.Hide;
end;

procedure TTUIComboBox.Activate;
begin
  if Count = 0 then
    exit;
  if GetExpanded then
    FTerminal.Screen.PopupMenusManager.Hide
  else
    FTerminal.Screen.PopupMenusManager.Popup(Bounds.Left,
      Bounds.Bottom + 1, FDropMenu.ItemsPointer);
end;

function TTUIComboBox.IsHandledKey(AKey: UnicodeChar): Boolean;
begin
  Result := (AKey = #13) or (AKey = #32) or
    (AKey = #$F700) or (AKey = #$F701);
end;

procedure TTUIComboBox.HandleKey(AKey: UnicodeChar; AShiftState: TShiftState);
begin
  case AKey of
    #13, #32: Activate;
    #$F700: SelectedIndex := Max(0, SelectedIndex - 1);
    #$F701: SelectedIndex := Min(Count - 1, SelectedIndex + 1);
  end;
end;

function TTUIComboBox.ProcessEvent(var AEvent: TTUIEvent): Boolean;
begin
  Result := inherited ProcessEvent(AEvent);
end;

procedure TTUIComboBox.Paint(constref ASurface: TTUISurface);
var
  Pixel: TTUIPixel;
  TextBounds, ArrowBounds: TRect;
  IsHovered: Boolean;
begin
  IsHovered := Enabled and (csHovered in States);
  if IsHovered then
    DrawFrame(ASurface, FTerminal.Theme.WindowBackground,
      FTerminal.Theme.Accent)
  else
    DrawFrame(ASurface, FTerminal.Theme.WindowBackground,
      FTerminal.Theme.WindowBorder);
  Pixel := TextPixel;
  TextBounds := Bounds;
  Inc(TextBounds.Left);
  Dec(TextBounds.Right, 2);
  Inc(TextBounds.Top);
  Dec(TextBounds.Bottom);
  Dec(TextBounds.Right);
  if TextBounds.Top <= TextBounds.Bottom then
    ASurface.WriteText(GetItem(FSelectedIndex), TextBounds, Pixel);
  if Bounds.Width > 1 then begin
    ArrowBounds := TRect.Create(Bounds.Right - 2, Bounds.Top + 1,
      Bounds.Right - 1, Bounds.Bottom - 1);
    if IsHovered then
      Pixel.Background := FTerminal.Theme.MenuSelectedBackground
    else
      Pixel.Background := FTerminal.Theme.Accent;
    ASurface.FillRect(ArrowBounds, Pixel);
    Pixel.Foreground := Pixel.Background.AutoLight(90);
    if GetExpanded then
      ASurface.WriteText(#$25B4, ArrowBounds, Pixel, staCenter, stlCenter)
    else
      ASurface.WriteText(#$25BE, ArrowBounds, Pixel, staCenter, stlCenter);
  end;
end;

{ TTUICheckBox }

constructor TTUICheckBox.Create(const ATerminal: TTUITerminal;
  const ACaption: UnicodeString);
begin
  inherited Create(ATerminal);
  FCaption := ACaption;
  FChecked := False;
end;

procedure TTUICheckBox.SetCaption(const AValue: UnicodeString);
begin
  if FCaption = AValue then
    exit;
  FCaption := AValue;
  Invalidate;
end;

procedure TTUICheckBox.SetChecked(AValue: Boolean);
begin
  if FChecked = AValue then
    exit;
  FChecked := AValue;
  Invalidate;
end;

procedure TTUICheckBox.Activate;
begin
  Checked := not FChecked;
  inherited Activate;
end;

function TTUICheckBox.IsHandledKey(AKey: UnicodeChar): Boolean;
begin
  Result := AKey in [#13, #32];
end;

procedure TTUICheckBox.HandleKey(AKey: UnicodeChar; AShiftState: TShiftState);
begin
  Activate;
end;

procedure TTUICheckBox.Paint(constref ASurface: TTUISurface);
var
  Pixel: TTUIPixel;
  TextBounds: TRect;
begin
  Pixel := TextPixel;
  if Focused then begin
    Pixel.Foreground := FTerminal.Theme.Accent.AutoLight(90);
    Pixel.Background := FTerminal.Theme.Accent;
  end;
  TextBounds := Bounds;
  if FChecked then
    ASurface.WriteText('[x]', TRect.Create(Bounds.Left, Bounds.Top,
      Min(Bounds.Right, Bounds.Left + 3), Bounds.Bottom), Pixel)
  else
    ASurface.WriteText('[ ]', TRect.Create(Bounds.Left, Bounds.Top,
      Min(Bounds.Right, Bounds.Left + 3), Bounds.Bottom), Pixel);
  TextBounds.Left := Bounds.Left + 4;
  ASurface.WriteText(FCaption, TextBounds, Pixel);
end;

{ TTUIRadioButton }

constructor TTUIRadioButton.Create(const ATerminal: TTUITerminal;
  const ACaption: UnicodeString; AGroupIndex: Integer);
begin
  inherited Create(ATerminal);
  FCaption := ACaption;
  FGroupIndex := AGroupIndex;
  FChecked := False;
end;

procedure TTUIRadioButton.SetCaption(const AValue: UnicodeString);
begin
  if FCaption = AValue then
    exit;
  FCaption := AValue;
  Invalidate;
end;

procedure TTUIRadioButton.SetChecked(AValue: Boolean);
var
  i: SizeInt;
begin
  if FChecked = AValue then
    exit;
  FChecked := AValue;
  if FChecked and Assigned(Parent) then
    for i := 0 to High(Parent.Children) do
      if (Parent.Children[i] is TTUIRadioButton) and
        (Parent.Children[i] <> Self) and
        (TTUIRadioButton(Parent.Children[i]).GroupIndex = FGroupIndex) then begin
        TTUIRadioButton(Parent.Children[i]).FChecked := False;
        Parent.Children[i].Invalidate;
      end;
  Invalidate;
end;

procedure TTUIRadioButton.SetGroupIndex(AValue: Integer);
begin
  if FGroupIndex = AValue then
    exit;
  FGroupIndex := AValue;
  if FChecked then begin
    FChecked := False;
    SetChecked(True);
  end;
end;

procedure TTUIRadioButton.Activate;
begin
  SetChecked(True);
  inherited Activate;
end;

function TTUIRadioButton.IsHandledKey(AKey: UnicodeChar): Boolean;
begin
  Result := (AKey = #13) or (AKey = #32) or (AKey = #$F700) or
    (AKey = #$F701) or (AKey = #$F702) or (AKey = #$F703);
end;

procedure TTUIRadioButton.HandleKey(AKey: UnicodeChar;
  AShiftState: TShiftState);
var
  i, StartIndex, Step, CandidateIndex: SizeInt;
  Candidate: TTUIRadioButton;
begin
  if (AKey = #13) or (AKey = #32) then begin
    Activate;
    exit;
  end;
  if (AKey <> #$F700) and (AKey <> #$F701) and
    (AKey <> #$F702) and (AKey <> #$F703) then
    exit;
  if not Assigned(Parent) then
    exit;

  StartIndex := -1;
  for i := 0 to High(Parent.Children) do
    if Parent.Children[i] = Self then begin
      StartIndex := i;
      break;
    end;
  if StartIndex < 0 then
    exit;

  if (AKey = #$F700) or (AKey = #$F703) then
    Step := -1
  else
    Step := 1;
  for i := 1 to Length(Parent.Children) do begin
    CandidateIndex := (StartIndex + Step * i + Length(Parent.Children) * 2)
      mod Length(Parent.Children);
    if not (Parent.Children[CandidateIndex] is TTUIRadioButton) then
      continue;
    Candidate := TTUIRadioButton(Parent.Children[CandidateIndex]);
    if (Candidate.GroupIndex <> FGroupIndex) or not Candidate.Enabled or
      not Candidate.Visible then
      continue;
    if Assigned(FTerminal.FocusedControl) then
      FTerminal.FocusedControl.Focused := False;
    Candidate.Focused := True;
    Candidate.Checked := True;
    exit;
  end;
end;

procedure TTUIRadioButton.Paint(constref ASurface: TTUISurface);
var
  Pixel: TTUIPixel;
  TextBounds: TRect;
begin
  Pixel := TextPixel;
  if Focused then begin
    Pixel.Foreground := FTerminal.Theme.Accent.AutoLight(90);
    Pixel.Background := FTerminal.Theme.Accent;
  end;
  if FChecked then
    ASurface.WriteText('(o)', TRect.Create(Bounds.Left, Bounds.Top,
      Min(Bounds.Right, Bounds.Left + 3), Bounds.Bottom), Pixel)
  else
    ASurface.WriteText('( )', TRect.Create(Bounds.Left, Bounds.Top,
      Min(Bounds.Right, Bounds.Left + 3), Bounds.Bottom), Pixel);
  TextBounds := Bounds;
  TextBounds.Left := Bounds.Left + 4;
  ASurface.WriteText(FCaption, TextBounds, Pixel);
end;

{ TTUIToolBar }

constructor TTUIToolBar.Create(const ATerminal: TTUITerminal);
begin
  inherited Create(ATerminal);
end;

destructor TTUIToolBar.Destroy;
var
  i: SizeInt;
begin
  for i := 0 to High(FChildren) do
    FChildren[i].Free;
  SetLength(FChildren, 0);
  inherited Destroy;
end;

function TTUIToolBar.AddButton(const ACaption: UnicodeString;
  AOnClick: TTUIControlClickEvent): TTUIButton;
begin
  Result := TTUIButton.Create(FTerminal, ACaption);
  Result.OnClick := AOnClick;
  Result.FParent := Self;
  SetLength(FChildren, Length(FChildren) + 1);
  FChildren[High(FChildren)] := Result;
  UpdateLayout;
  Invalidate;
end;

procedure TTUIToolBar.Paint(constref ASurface: TTUISurface);
begin
  ASurface.FillRect(Bounds, TTUIPixel.Create(' ',
    [], FTerminal.Theme.WindowForeground, FTerminal.Theme.WindowBackground));
end;

procedure TTUIToolBar.Resize(AWidth, AHeight: Integer);
begin
  inherited Resize(AWidth, AHeight);
  UpdateLayout;
end;

procedure TTUIToolBar.UpdateLayout;
var
  i, X, CaptionWidth: SizeInt;
  Button: TTUIButton;
begin
  X := 0;
  for i := 0 to High(Children) do
    if Children[i] is TTUIButton then begin
      Button := TTUIButton(Children[i]);
      CaptionWidth := Length(Button.Caption) -
        CountSingleAmpersands(Button.Caption);
      Button.Bounds := TRect.Create(Bounds.Left + X, Bounds.Top,
        Bounds.Left + X + CaptionWidth + 3,
        Bounds.Bottom);
      Inc(X, CaptionWidth + 4);
    end;
end;

{ TTUIWindow }

constructor TTUIWindow.Create(const ATerminal: TTUITerminal;
  const ATitle: UnicodeString);
begin
  inherited Create(ATerminal);

  FTitle := ATitle;
  FMinimized := False;
  FMaximized := False;
  FDocked := False;
  FCentered := False;
  FHoveredTitleButton := -1;
  FScrollable := False;
  FScrollOffset := 0;
  FScrollBarDragOffset := 0;
  FResizable := False;
  FMinWidth := 8;
  FMinHeight := 4;
  FClosable := True;
  FShowBorderButtons := True;
  FShowMinimizeButton := True;
  FShowMaximizeButton := True;
  FShowCloseButton := True;
  FShowUndockButton := True;
  FModal := False;
  FClosed := False;
  FManager := nil;
  FBounds := TRect.Create(3, 3, 42, 14);
  FRestoreBounds := FBounds;
  FUndockBounds := FBounds;
  FClientSurface := TTUISurface.Create;
  HandlesExternalEvents := True;
end;

destructor TTUIWindow.Destroy;
var
  i: SizeInt;
begin
  for i := 0 to High(FChildren) do
    FChildren[i].Free;
  SetLength(FChildren, 0);
  FClientSurface.Free;
  inherited Destroy;
end;

procedure TTUIWindow.SetTitle(const AValue: UnicodeString);
begin
  if FTitle = AValue then
    exit;
  FTitle := AValue;
  Invalidate;
end;

procedure TTUIWindow.SetMinimized(AValue: Boolean);
var
  i: SizeInt;
  NextActive: TTUIWindow;
begin
  if FMinimized = AValue then
    exit;
  FMinimized := AValue;
  if Assigned(FManager) then begin
    if AValue then begin
      if FManager.FMaximizedWindow = Self then
        FManager.FMaximizedWindow := nil;
      if FManager.FActiveWindow = Self then begin
        NextActive := nil;
        for i := High(FManager.FWindows) downto 0 do
          if (FManager.FWindows[i] <> Self) and
            not FManager.FWindows[i].FMinimized and
            not FManager.FWindows[i].FClosed then begin
            NextActive := FManager.FWindows[i];
            break;
          end;
        FManager.SetActive(NextActive);
      end;
    end else begin
      if FMaximized then
        FManager.Maximize(Self)
      else
        FManager.SetActive(Self);
    end;
  end;
  Invalidate;
end;

procedure TTUIWindow.SetMaximized(AValue: Boolean);
begin
  if not Assigned(FManager) then begin
    FMaximized := AValue;
    Invalidate;
    exit;
  end;

  if AValue then
    FManager.Maximize(Self)
  else
    FManager.Restore(Self);
end;

procedure TTUIWindow.SetCentered(AValue: Boolean);
begin
  if FCentered = AValue then
    exit;
  FCentered := AValue;
  if FCentered and not FMaximized and not FDocked then
    Center;
  Invalidate;
end;

procedure TTUIWindow.SetShowBorderButtons(AValue: Boolean);
begin
  if FShowBorderButtons = AValue then
    exit;
  FShowBorderButtons := AValue;
  FHoveredTitleButton := -1;
  Invalidate;
end;

function TTUIWindow.GetShowWindowStateButtons: Boolean;
begin
  Result := FShowMinimizeButton and FShowMaximizeButton;
end;

procedure TTUIWindow.SetShowWindowStateButtons(AValue: Boolean);
begin
  ShowMinimizeButton := AValue;
  ShowMaximizeButton := AValue;
end;

procedure TTUIWindow.SetShowMinimizeButton(AValue: Boolean);
begin
  if FShowMinimizeButton = AValue then
    exit;
  FShowMinimizeButton := AValue;
  FHoveredTitleButton := -1;
  Invalidate;
end;

procedure TTUIWindow.SetShowMaximizeButton(AValue: Boolean);
begin
  if FShowMaximizeButton = AValue then
    exit;
  FShowMaximizeButton := AValue;
  FHoveredTitleButton := -1;
  Invalidate;
end;

procedure TTUIWindow.SetShowCloseButton(AValue: Boolean);
begin
  if FShowCloseButton = AValue then
    exit;
  FShowCloseButton := AValue;
  FHoveredTitleButton := -1;
  Invalidate;
end;

procedure TTUIWindow.SetShowUndockButton(AValue: Boolean);
begin
  if FShowUndockButton = AValue then
    exit;
  FShowUndockButton := AValue;
  FHoveredTitleButton := -1;
  Invalidate;
end;

procedure TTUIWindow.SetModal(AValue: Boolean);
var
  ModalWindow: TTUIWindow;
begin
  if FModal = AValue then
    exit;
  FModal := AValue;
  if Assigned(FManager) then begin
    if FModal then begin
      FTerminal.FScreen.PopupMenusManager.Hide;
      FManager.SetActive(Self)
    end else if FManager.ActiveWindow = Self then begin
      ModalWindow := FManager.FindModalWindow;
      if Assigned(ModalWindow) then
        FManager.SetActive(ModalWindow);
    end;
  end;
  Invalidate;
end;

function TTUIWindow.GetTitleButtonBounds(AButton: Integer): TRect;
var
  ButtonIndex, ButtonSlot: Integer;
  ButtonVisible: array[0..2] of Boolean;
begin
  Result := TRect.Create(1, 1, 0, 0);
  if not FShowBorderButtons or FDocked or (FBounds.Width < 12) or
    (AButton < 0) or (AButton > 2) then
    exit;

  ButtonVisible[0] := FShowMinimizeButton;
  ButtonVisible[1] := FShowMaximizeButton;
  ButtonVisible[2] := FClosable and FShowCloseButton;
  if not ButtonVisible[AButton] then
    exit;

  ButtonSlot := 0;
  for ButtonIndex := AButton + 1 to High(ButtonVisible) do
    if ButtonVisible[ButtonIndex] then
      Inc(ButtonSlot);
  Result := TRect.Create(FBounds.Right - 4 - ButtonSlot * 3, FBounds.Top,
    FBounds.Right - 2 - ButtonSlot * 3, FBounds.Top);
end;

procedure TTUIWindow.Center;
var
  ScreenWidth, ScreenHeight, WindowWidth, WindowHeight, Left, Top: Integer;
begin
  ScreenWidth := FTerminal.FSurface.Bounds.Width;
  ScreenHeight := FTerminal.FSurface.Bounds.Height;
  if (ScreenWidth <= 0) or (ScreenHeight <= 1) then
    exit;
  WindowWidth := FBounds.Width;
  WindowHeight := FBounds.Height;
  Left := Max(0, (ScreenWidth - WindowWidth) div 2);
  Top := Max(1, 1 + (ScreenHeight - 1 - WindowHeight) div 2);
  FBounds := TRect.Create(Left, Top, Left + WindowWidth,
    Top + WindowHeight);
end;

procedure TTUIWindow.UpdateTitleButtonHover(const APosition: TPoint);
var
  HoveredButton, ButtonIndex: Integer;
  ButtonBounds: TRect;
begin
  HoveredButton := -1;
  if FShowBorderButtons and not FMinimized and
    (APosition.Y = FBounds.Top) then begin
    if FDocked then begin
      if IsUndockButtonAt(APosition) then
        HoveredButton := 2;
    end else
      for ButtonIndex := 0 to 2 do begin
        ButtonBounds := GetTitleButtonBounds(ButtonIndex);
        if (ButtonBounds.Left <= ButtonBounds.Right) and
          (APosition.X >= ButtonBounds.Left) and
          (APosition.X <= ButtonBounds.Right) then begin
          HoveredButton := ButtonIndex;
          break;
        end;
      end;
  end;
  if FHoveredTitleButton = HoveredButton then
    exit;
  FHoveredTitleButton := HoveredButton;
  Invalidate;
end;

function TTUIWindow.IsUndockButtonAt(const APosition: TPoint): Boolean;
begin
  Result := FDocked and FShowBorderButtons and FShowUndockButton and
    (FBounds.Width >= 12) and
    (APosition.Y = FBounds.Top) and
    (APosition.X >= FBounds.Right - 4) and
    (APosition.X <= FBounds.Right - 2);
end;

procedure TTUIWindow.SetScrollable(AValue: Boolean);
begin
  if FScrollable = AValue then
    exit;
  FScrollable := AValue;
  if not FScrollable then
    FScrollOffset := 0;
  SetScrollOffset(FScrollOffset);
  Invalidate;
end;

function TTUIWindow.GetContentHeight: Integer;
var
  i: SizeInt;
begin
  Result := 0;
  for i := 0 to High(FChildren) do
    if FChildren[i].Visible then
      Result := Max(Result, FChildren[i].Bounds.Bottom + 1);
end;

function TTUIWindow.GetScrollRange: Integer;
begin
  Result := Max(0, GetContentHeight - (FBounds.Height - 1));
end;

function TTUIWindow.HasVerticalScrollbar: Boolean;
begin
  Result := FScrollable and (GetScrollRange > 0) and
    (FBounds.Width > 2) and (FBounds.Height > 3);
end;

procedure TTUIWindow.SetScrollOffset(AValue: Integer);
var
  ScrollRange: Integer;
begin
  if not FScrollable then
    AValue := 0;
  ScrollRange := GetScrollRange;
  AValue := EnsureRange(AValue, 0, ScrollRange);
  if FScrollOffset = AValue then
    exit;
  FScrollOffset := AValue;
  Invalidate;
end;

procedure TTUIWindow.ScrollBy(ADelta: Integer);
begin
  SetScrollOffset(FScrollOffset + ADelta);
end;

procedure TTUIWindow.UpdateScrollBarDrag(const APosition: TPoint);
var
  TrackHeight, ThumbHeight, MaxThumbOffset, ThumbOffset: Integer;
begin
  TrackHeight := FBounds.Height - 1;
  if (TrackHeight <= 0) or not HasVerticalScrollbar then
    exit;
  ThumbHeight := Max(1, TrackHeight * TrackHeight div GetContentHeight);
  MaxThumbOffset := TrackHeight - ThumbHeight;
  if MaxThumbOffset <= 0 then
    exit;
  ThumbOffset := EnsureRange(APosition.Y - (FBounds.Top + 1) -
    FScrollBarDragOffset, 0, MaxThumbOffset);
  SetScrollOffset(Round(ThumbOffset * GetScrollRange / MaxThumbOffset));
end;

procedure TTUIWindow.OffsetControls(AOffsetX, AOffsetY: Integer);
var
  i: SizeInt;

  procedure OffsetTree(AComponent: TTUIComponent; ADeltaX, ADeltaY: Integer);
  var
    ChildIndex: SizeInt;
  begin
    AComponent.FBounds.Offset(ADeltaX, ADeltaY);
    for ChildIndex := 0 to High(AComponent.Children) do
      OffsetTree(AComponent.Children[ChildIndex], ADeltaX, ADeltaY);
  end;
begin
  for i := 0 to High(FChildren) do
    OffsetTree(FChildren[i], AOffsetX, AOffsetY);
end;

procedure TTUIWindow.Paint(constref ASurface: TTUISurface);
var
  FrameRect, ClientRect, TitleRect, ButtonRect: TRect;
  MinimizeBounds, MaximizeBounds, CloseBounds: TRect;
  Background, Border, TitlePixel, ButtonPixel, CloseButtonPixel: TTUIPixel;
  CaptionText: UnicodeString;
  CaptionRight, TrackHeight, ThumbHeight, ThumbTop, ButtonIndex: Integer;
begin
  if FClosed or (FBounds.Width <= 0) or (FBounds.Height <= 0) then
    exit;

  Background := TTUIPixel.Create(' ', [],
    FTerminal.Theme.WindowForeground, FTerminal.Theme.WindowBorder);
  Border := TTUIPixel.Create(' ', [],
    FTerminal.Theme.WindowForeground, FTerminal.Theme.WindowBorder);
  FrameRect := FBounds;
  if FMinimized then
    FrameRect.Bottom := FrameRect.Top + 1;
  ASurface.Rectangle(FrameRect, Background, Border, ltSingle);

  TitleRect := TRect.Create(FBounds.Left + 1, FBounds.Top,
    FBounds.Right - 1, FBounds.Top);
  MinimizeBounds := GetTitleButtonBounds(0);
  MaximizeBounds := GetTitleButtonBounds(1);
  CloseBounds := GetTitleButtonBounds(2);
  if Assigned(FManager) and (FManager.ActiveWindow = Self) then
    TitlePixel := TTUIPixel.Create(' ', [ptsBold],
      FTerminal.Theme.TitleForeground, FTerminal.Theme.ActiveTitleBackground)
  else
    TitlePixel := TTUIPixel.Create(' ', [],
      FTerminal.Theme.TitleForeground, FTerminal.Theme.InactiveTitleBackground);
  ASurface.FillRect(TitleRect, TitlePixel);

  if FShowBorderButtons and (FBounds.Width >= 12) and
    ((FDocked and FShowUndockButton) or
    (not FDocked and (FShowMinimizeButton or FShowMaximizeButton or
    (FClosable and FShowCloseButton)))) then begin
    if FDocked then begin
      ButtonPixel := TitlePixel;
      ButtonRect := TRect.Create(FBounds.Right - 4, TitleRect.Top,
        FBounds.Right - 2, TitleRect.Top);
      if FHoveredTitleButton = 2 then begin
        ButtonPixel.Background := FTerminal.Theme.Accent;
        ButtonPixel.Foreground := FTerminal.Theme.Accent.AutoLight(70);
      end;
      ASurface.FillRect(ButtonRect, ButtonPixel);
      ButtonPixel.Code := #$2197;
      ASurface.UpdatePixel(FBounds.Right - 3, TitleRect.Top, ButtonPixel);
    end else begin
      if MinimizeBounds.Left <= MinimizeBounds.Right then begin
        ButtonPixel := TitlePixel;
        ButtonRect := MinimizeBounds;
        if FHoveredTitleButton = 0 then begin
          ButtonPixel.Background := FTerminal.Theme.Accent;
          ButtonPixel.Foreground := FTerminal.Theme.Accent.AutoLight(70);
        end;
        ASurface.FillRect(ButtonRect, ButtonPixel);
        ButtonPixel.Code := #$2212;
        ASurface.UpdatePixel(ButtonRect.Left + 1, TitleRect.Top, ButtonPixel);
      end;
      if MaximizeBounds.Left <= MaximizeBounds.Right then begin
        ButtonPixel := TitlePixel;
        ButtonRect := MaximizeBounds;
        if FHoveredTitleButton = 1 then begin
          ButtonPixel.Background := FTerminal.Theme.Accent;
          ButtonPixel.Foreground := FTerminal.Theme.Accent.AutoLight(70);
        end;
        ASurface.FillRect(ButtonRect, ButtonPixel);
        ButtonPixel.Code := #$25A1;
        if FMaximized then
          ButtonPixel.Code := #$25A3;
        ASurface.UpdatePixel(ButtonRect.Left + 1, TitleRect.Top, ButtonPixel);
      end;
      if CloseBounds.Left <= CloseBounds.Right then begin
        ButtonRect := CloseBounds;
        CloseButtonPixel := TTUIPixel.Create(' ', [],
          FTerminal.Theme.TitleForeground, TitlePixel.Background);
        if FHoveredTitleButton = 2 then begin
          CloseButtonPixel.Background := FTerminal.Theme.Accent;
          CloseButtonPixel.Foreground := FTerminal.Theme.Accent.AutoLight(70);
        end;
        ASurface.FillRect(ButtonRect, CloseButtonPixel);
        CloseButtonPixel.Code := #$00D7;
        ASurface.UpdatePixel(ButtonRect.Left + 1, TitleRect.Top,
          CloseButtonPixel);
      end;
    end;
  end;

  CaptionText := ' ' + FTitle;
  CaptionRight := FBounds.Right - 1;
  if FShowBorderButtons and (FBounds.Width >= 12) then begin
    if FDocked and FShowUndockButton then
      CaptionRight := FBounds.Right - 5
    else if not FDocked then
      for ButtonIndex := 0 to 2 do begin
        case ButtonIndex of
          0: ButtonRect := MinimizeBounds;
          1: ButtonRect := MaximizeBounds;
        else
          ButtonRect := CloseBounds;
        end;
        if ButtonRect.Left <= ButtonRect.Right then begin
          CaptionRight := ButtonRect.Left - 1;
          break;
        end;
      end;
  end;
  if FBounds.Width > 13 then
    ASurface.WriteText(CaptionText,
      TRect.Create(TitleRect.Left, TitleRect.Top, CaptionRight,
        TitleRect.Top + 1), TitlePixel, staLeft, stlTop);

  if FMinimized then
    exit;

  ClientRect := TRect.Create(FBounds.Left + 1, FBounds.Top + 1,
    FBounds.Right - 1, FBounds.Bottom - 1);
  Background.Foreground := FTerminal.Theme.WindowForeground;
  Background.Background := FTerminal.Theme.WindowBackground;
  ASurface.FillRect(ClientRect, Background);
  if HasVerticalScrollbar then begin
    TrackHeight := FBounds.Height - 1;
    ThumbHeight := Max(1, TrackHeight * TrackHeight div GetContentHeight);
    ThumbTop := FBounds.Top + 1 + Round(FScrollOffset *
      (TrackHeight - ThumbHeight) / GetScrollRange);
    Background.Code := ' ';
    Background.Foreground := FTerminal.Theme.WindowForeground;
    Background.Background := FTerminal.Theme.ScrollbarTrack;
    ASurface.FillRect(TRect.Create(FBounds.Right - 1, FBounds.Top + 1,
      FBounds.Right - 1, FBounds.Bottom - 1), Background);
    Background.Background := FTerminal.Theme.ScrollbarThumb;
    ASurface.FillRect(TRect.Create(FBounds.Right - 1, ThumbTop,
      FBounds.Right - 1, ThumbTop + ThumbHeight - 1), Background);
  end;
end;

procedure TTUIWindow.Draw(constref ASurface: TTUISurface);
var
  i: SizeInt;
  X, Y, ClientWidth, ClientHeight: SizeInt;
  DrawShadow: Boolean;
  Pixel: TTUIPixel;
begin
  if not Visible or FClosed then
    exit;

  DrawShadow := True;
  if Assigned(FManager) then begin
    if FDocked and Assigned(FManager.FMaximizedWindow) then
      DrawShadow := False
    else if FMaximized then
      for i := 0 to High(FManager.FWindows) do
        if FManager.FWindows[i].FDocked and
          not FManager.FWindows[i].FClosed then begin
          DrawShadow := False;
          Break;
        end;
  end;
  if DrawShadow then
    ASurface.Shadow(FBounds, FTerminal.Theme.WindowShadow);
  Paint(ASurface);
  if FMinimized then
    exit;

  ClientWidth := FBounds.Width - 1;
  if HasVerticalScrollbar then
    Dec(ClientWidth);
  ClientHeight := FBounds.Height - 1;
  if (ClientWidth <= 0) or (ClientHeight <= 0) then
    exit;

  if (FClientSurface.Bounds.Width <> ClientWidth) or
    (FClientSurface.Bounds.Height <> ClientHeight) then begin
    FClientSurface.Resize(ClientWidth, ClientHeight);
    for i := 0 to High(FChildren) do
      FChildren[i].Resize(ClientWidth, ClientHeight);
  end;
  SetScrollOffset(FScrollOffset);

  Pixel := TTUIPixel.Create(' ', [], FTerminal.Theme.WindowForeground,
    FTerminal.Theme.WindowBackground);
  FClientSurface.FillRect(FClientSurface.ClipRect, Pixel);
  OffsetControls(0, -FScrollOffset);
  try
    for i := 0 to High(FChildren) do
      if FChildren[i].Visible then
        FChildren[i].Draw(FClientSurface);
  finally
    OffsetControls(0, FScrollOffset);
  end;

  for Y := 0 to ClientHeight - 1 do
    for X := 0 to ClientWidth - 1 do
      if (FBounds.Left + X + 1 >= 0) and
        (FBounds.Left + X + 1 < ASurface.Bounds.Width) and
        (FBounds.Top + Y + 1 >= 0) and
        (FBounds.Top + Y + 1 < ASurface.Bounds.Height) then
        ASurface.Content[(FBounds.Top + Y + 1) * ASurface.Bounds.Width +
          FBounds.Left + X + 1] :=
            FClientSurface.Content[Y * ClientWidth + X];
end;

function TTUIWindow.ProcessEvent(var AEvent: TTUIEvent): Boolean;
var
  i: SizeInt;
  DX, DY: LongInt;
  FocusableControls: array of TTUIControl;
  CurrentFocusIndex, FocusIndex: SizeInt;

  procedure CollectFocusableControls(AComponent: TTUIComponent);
  var
    ChildIndex: SizeInt;
    Control: TTUIControl;
  begin
    if not AComponent.Visible then
      exit;
    if (AComponent is TTUIControl) and
      not (AComponent is TTUISourceCodeEditor) and
      not (AComponent is TTUIMemo) then begin
      Control := TTUIControl(AComponent);
      if Control.Enabled then begin
        SetLength(FocusableControls, Length(FocusableControls) + 1);
        FocusableControls[High(FocusableControls)] := Control;
      end;
    end;
    for ChildIndex := 0 to High(AComponent.Children) do
      CollectFocusableControls(AComponent.Children[ChildIndex]);
  end;
begin
  if FClosed or not Visible then
    exit(False);

  if (AEvent.Kind = teKeyPressed) and (AEvent.Key = #27) and FModal then begin
    Close;
    exit(True);
  end;

  if FMinimized then
    exit(inherited ProcessEvent(AEvent));

  if (AEvent.Kind = teMouseDown) and not FModal and Assigned(FManager) and
    (FManager.WindowAtPosition(AEvent.MousePosition) <> Self) then
    exit(False);

  if (AEvent.Kind = teKeyPressed) and (AEvent.Key = #9) and
    not (ssCtrl in AEvent.ShiftState) and
    not (FTerminal.FocusedControl is TTUISourceCodeEditor) and
    not (FTerminal.FocusedControl is TTUIMemo) then begin
    FocusableControls := nil;
    for i := 0 to High(FChildren) do
      CollectFocusableControls(FChildren[i]);
    if Length(FocusableControls) > 0 then begin
      CurrentFocusIndex := -1;
      for i := 0 to High(FocusableControls) do
        if FocusableControls[i] = FTerminal.FocusedControl then begin
          CurrentFocusIndex := i;
          break;
        end;
      if ssShift in AEvent.ShiftState then begin
        if CurrentFocusIndex <= 0 then
          FocusIndex := High(FocusableControls)
        else
          FocusIndex := CurrentFocusIndex - 1;
      end else if CurrentFocusIndex < 0 then
        FocusIndex := 0
      else
        FocusIndex := (CurrentFocusIndex + 1) mod Length(FocusableControls);
      if Assigned(FTerminal.FocusedControl) then
        FTerminal.FocusedControl.Focused := False;
      FocusableControls[FocusIndex].Focused := True;
      exit(True);
    end;
  end;

  if (AEvent.Kind = teKeyPressed) and
    (AEvent.Key in [#33, #34]) and (ssCtrl in AEvent.ShiftState) then
    for i := 0 to High(FChildren) do
      if FChildren[i] is TTUITabControl then begin
        with TTUITabControl(FChildren[i]) do
          if TabCount > 0 then
            if (AEvent.Key = #33) xor (ssShift in AEvent.ShiftState) then
              ActiveIndex := (ActiveIndex + TabCount - 1) mod TabCount
            else
              ActiveIndex := (ActiveIndex + 1) mod TabCount;
        exit(True);
      end;

  if (AEvent.Kind = teMouseDown) and (mbLeft in AEvent.MouseButton) and
    HasVerticalScrollbar and
    (AEvent.MousePosition.X = FBounds.Right - 1) then begin
    MouseDown(AEvent.MousePosition, AEvent.MouseButton, AEvent.MouseWheel);
    exit(True);
  end;

  if (AEvent.Kind = teMouseWheel) and FScrollable and
    (AEvent.MousePosition.Y >= FBounds.Top + 1) and
    FBounds.Contains(AEvent.MousePosition) then begin
    MouseWheel(AEvent.MousePosition, AEvent.MouseButton, AEvent.MouseWheel);
    exit(True);
  end;

  DX := FBounds.Left + 1;
  DY := FBounds.Top + 1 - FScrollOffset;
  OffsetControls(DX, DY);
  try
    Result := inherited ProcessEvent(AEvent);
  finally
    OffsetControls(-DX, -DY);
  end;
end;

procedure TTUIWindow.AddControl(AControl: TTUIComponent);
var
  i: SizeInt;
  ClientWidth, ClientHeight: Integer;
begin
  if not Assigned(AControl) or (AControl = Self) or
    (AControl.FTerminal <> FTerminal) then
    exit;

  for i := 0 to High(FChildren) do
    if FChildren[i] = AControl then
      exit;

  SetLength(FChildren, Length(FChildren) + 1);
  FChildren[High(FChildren)] := AControl;
  AControl.FParent := Self;
  if ((AControl is TTUISourceCodeEditor) or
    (AControl is TTUITabControl)) and (AControl.Bounds.Left = -1) and
    (AControl.Bounds.Top = -1) and (AControl.Bounds.Right = -1) and
    (AControl.Bounds.Bottom = -1) then
    AControl.Align := tlaClient;
  ClientWidth := Max(0, FBounds.Width - 1);
  if HasVerticalScrollbar then
    Dec(ClientWidth);
  ClientHeight := Max(0, FBounds.Height - 1);
  AControl.SetLayoutParentSize(ClientWidth, ClientHeight, True);
  if AControl.Align <> tlaNone then
    AControl.ApplyLayout(ClientWidth, ClientHeight);
  AControl.Resize(ClientWidth, ClientHeight);
  SetScrollOffset(FScrollOffset);
  Invalidate;
end;

procedure TTUIWindow.RemoveControl(AControl: TTUIComponent);
var
  i: SizeInt;
begin
  for i := 0 to High(FChildren) do
    if FChildren[i] = AControl then begin
      System.Delete(FChildren, i, 1);
      if Assigned(FManager) and (FManager.FScrollControl = AControl) then begin
        FManager.FScrollControl := nil;
        FManager.FScrollWindow := nil;
      end;
      if Assigned(FManager) and (FManager.FSelectionControl = AControl) then
        FManager.FSelectionControl := nil;
      AControl.FParent := nil;
      AControl.Free;
      SetScrollOffset(FScrollOffset);
      Invalidate;
      exit;
    end;
end;

procedure TTUIWindow.Close;
var
  i: SizeInt;
begin
  if not FClosable and not FModal then
    exit;
  FClosed := True;
  if Assigned(FManager) then begin
    if FManager.FScrollWindow = Self then begin
      FManager.FScrollWindow := nil;
      FManager.FScrollControl := nil;
    end;
    FManager.Undock(Self);
    if FManager.FMaximizedWindow = Self then
      FManager.FMaximizedWindow := nil;
    if FManager.ActiveWindow = Self then begin
      FManager.SetActive(nil);
      for i := High(FManager.FWindows) downto 0 do
        if not FManager.FWindows[i].FClosed then begin
          FManager.SetActive(FManager.FWindows[i]);
          break;
        end;
    end;
  end;
  Invalidate;
end;

procedure TTUIWindow.Minimize;
begin
  Minimized := True;
end;

procedure TTUIWindow.Restore;
begin
  if FMinimized then
    Minimized := False
  else if FMaximized then
    Maximized := False;
end;

procedure TTUIWindow.MouseDown(AMousePosition: TPoint;
  AMouseButton: TTUITerminalMouseButtons; AMouseWheel: TTUITerminalMouseWheels);
var
  TrackHeight, ThumbHeight, ThumbTop: Integer;
  ButtonBounds: TRect;
begin
  if Assigned(FManager) and not FModal and
    (FManager.WindowAtPosition(AMousePosition) <> Self) then
    exit;

  inherited MouseDown(AMousePosition, AMouseButton, AMouseWheel);

  if not (mbLeft in AMouseButton) then
    exit;

  if HasVerticalScrollbar and
    (AMousePosition.X = FBounds.Right - 1) then begin
    TrackHeight := FBounds.Height - 1;
    ThumbHeight := Max(1, TrackHeight * TrackHeight div GetContentHeight);
    ThumbTop := FBounds.Top + 1 + Round(FScrollOffset *
      (TrackHeight - ThumbHeight) / GetScrollRange);
    if AMousePosition.Y < ThumbTop then begin
      ScrollBy(-(FBounds.Height - 1));
      ThumbTop := FBounds.Top + 1 + Round(FScrollOffset *
        (TrackHeight - ThumbHeight) / GetScrollRange);
    end else if AMousePosition.Y > ThumbTop + ThumbHeight - 1 then begin
      ScrollBy(FBounds.Height - 1);
      ThumbTop := FBounds.Top + 1 + Round(FScrollOffset *
        (TrackHeight - ThumbHeight) / GetScrollRange);
    end;
    FScrollBarDragOffset := EnsureRange(AMousePosition.Y - ThumbTop,
      0, ThumbHeight - 1);
    if Assigned(FManager) then
      FManager.FScrollWindow := Self;
    exit;
  end;

  if FMinimized then begin
    Restore;
    exit;
  end;
  if AMousePosition.Y <> FBounds.Top then
    exit;

  if FDocked then begin
    if IsUndockButtonAt(AMousePosition) and Assigned(FManager) then
      FManager.Undock(Self);
    exit;
  end;

  if FShowBorderButtons and (FBounds.Width >= 12) then begin
    ButtonBounds := GetTitleButtonBounds(0);
    if (ButtonBounds.Left <= ButtonBounds.Right) and
      (AMousePosition.X >= ButtonBounds.Left) and
      (AMousePosition.X <= ButtonBounds.Right) then begin
      Minimize;
      exit;
    end;
    ButtonBounds := GetTitleButtonBounds(1);
    if (ButtonBounds.Left <= ButtonBounds.Right) and
      (AMousePosition.X >= ButtonBounds.Left) and
      (AMousePosition.X <= ButtonBounds.Right) then begin
      Maximized := not FMaximized;
      exit;
    end;
    ButtonBounds := GetTitleButtonBounds(2);
    if (ButtonBounds.Left <= ButtonBounds.Right) and
      (AMousePosition.X >= ButtonBounds.Left) and
      (AMousePosition.X <= ButtonBounds.Right) then begin
      Close;
      exit;
    end;
  end;
  if Assigned(FManager) and not FCentered and not FDocked then
    FManager.BeginDrag(Self, AMousePosition);
end;

procedure TTUIWindow.MouseDblClick(AMousePosition: TPoint;
  AMouseButton: TTUITerminalMouseButtons; AMouseWheel: TTUITerminalMouseWheels);
var
  ButtonIndex: Integer;
  ButtonBounds: TRect;
  CaptionRight: SizeInt;
begin
  inherited MouseDblClick(AMousePosition, AMouseButton, AMouseWheel);
  CaptionRight := FBounds.Right;
  for ButtonIndex := 0 to 2 do begin
    ButtonBounds := GetTitleButtonBounds(ButtonIndex);
    if ButtonBounds.Left <= ButtonBounds.Right then begin
      CaptionRight := ButtonBounds.Left;
      break;
    end;
  end;
  if FShowMaximizeButton and not FDocked and
    (AMousePosition.Y = FBounds.Top) and
    (AMousePosition.X < CaptionRight) then
    Maximized := not FMaximized;
end;

procedure TTUIWindow.MouseMove(AMousePosition: TPoint;
  AMouseButton: TTUITerminalMouseButtons; AMouseWheel: TTUITerminalMouseWheels);
begin
  inherited MouseMove(AMousePosition, AMouseButton, AMouseWheel);
end;

procedure TTUIWindow.MouseUp(AMousePosition: TPoint;
  AMouseButton: TTUITerminalMouseButtons; AMouseWheel: TTUITerminalMouseWheels);
begin
  inherited MouseUp(AMousePosition, AMouseButton, AMouseWheel);
end;

procedure TTUIWindow.MouseWheel(AMousePosition: TPoint;
  AMouseButton: TTUITerminalMouseButtons; AMouseWheel: TTUITerminalMouseWheels);
begin
  inherited MouseWheel(AMousePosition, AMouseButton, AMouseWheel);
  if not FScrollable then
    exit;
  if mwUp in AMouseWheel then
    ScrollBy(-3)
  else if mwDown in AMouseWheel then
    ScrollBy(3);
end;

procedure TTUIWindow.Resize(AWidth, AHeight: Integer);
var
  i: SizeInt;
  ClientWidth: Integer;
begin
  inherited Resize(AWidth, AHeight);
  ClientWidth := Max(0, AWidth - 1);
  if HasVerticalScrollbar then
    Dec(ClientWidth);
  for i := 0 to High(FChildren) do
    FChildren[i].Resize(ClientWidth, Max(0, AHeight - 1));
  SetScrollOffset(FScrollOffset);
end;

{ TTUIDockNode }

constructor TTUIDockNode.Create(AWindow: TTUIWindow);
begin
  inherited Create;
  Window := AWindow;
  First := nil;
  Second := nil;
  Vertical := True;
  Ratio := 0.5;
  Bounds := TRect.Empty;
end;

destructor TTUIDockNode.Destroy;
begin
  First.Free;
  Second.Free;
  inherited Destroy;
end;

{ TTUIWindowManager }

constructor TTUIWindowManager.Create(const ATerminal: TTUITerminal);
begin
  inherited Create(ATerminal);
  SetLength(FWindows, 0);
  FActiveWindow := nil;
  FRoot := nil;
  FDragWindow := nil;
  FDragMoved := False;
  FDragOffset := TPoint.Zero;
  FResizeNode := nil;
  FResizeStart := TPoint.Zero;
  FResizeRatio := 0.5;
  FResizeWindow := nil;
  FWindowResizeStart := TPoint.Zero;
  FWindowResizeBounds := TRect.Empty;
  FWindowResizeLeft := False;
  FWindowResizeTop := False;
  FWindowResizeRight := False;
  FWindowResizeBottom := False;
  FScrollWindow := nil;
  FScrollControl := nil;
  FSelectionControl := nil;
  FMaximizedWindow := nil;
  FMinimizedMenu := TTUIMenu.Create(ATerminal);
  FBounds := TRect.Empty;
  HandlesExternalEvents := True;
end;

destructor TTUIWindowManager.Destroy;
var
  i: SizeInt;
begin
  FRoot.Free;
  FMinimizedMenu.Free;
  for i := 0 to High(FWindows) do
    FWindows[i].Free;
  SetLength(FWindows, 0);
  inherited Destroy;
end;

function TTUIWindowManager.Add(AWindow: TTUIWindow): TTUIWindow;
var
  i: SizeInt;
begin
  Result := AWindow;
  if not Assigned(AWindow) or (AWindow.FTerminal <> FTerminal) or
    (AWindow.FManager <> nil) then
    exit(nil);
  for i := 0 to High(FWindows) do
    if FWindows[i] = AWindow then
      exit(AWindow);

  AWindow.FManager := Self;
  AWindow.FClosed := False;
  SetLength(FWindows, Length(FWindows) + 1);
  FWindows[High(FWindows)] := AWindow;
  if AWindow.FModal then
    FTerminal.FScreen.PopupMenusManager.Hide;
  if AWindow.FCentered then
    AWindow.Center;
  if AWindow.FModal or not Assigned(FActiveWindow) then
    SetActive(AWindow);
  Invalidate;
end;

procedure TTUIWindowManager.Remove(AWindow: TTUIWindow);
var
  i: SizeInt;
begin
  if not Assigned(AWindow) then
    exit;
  if FDragWindow = AWindow then begin
    FDragWindow := nil;
    FDragMoved := False;
  end;
  if FResizeWindow = AWindow then
    FResizeWindow := nil;
  if FScrollWindow = AWindow then begin
    FScrollWindow := nil;
    FScrollControl := nil;
  end;
  if Assigned(FSelectionControl) and
    (FSelectionControl.Parent = AWindow) then
    FSelectionControl := nil;
  if FTerminal.FScreen.PopupMenusManager.CurrentItems =
    FMinimizedMenu.ItemsPointer then
    FTerminal.FScreen.PopupMenusManager.Hide;
  FMinimizedMenu.ClearItems;
  Undock(AWindow);
  for i := 0 to High(FWindows) do
    if FWindows[i] = AWindow then begin
      System.Delete(FWindows, i, 1);
      if FActiveWindow = AWindow then
        FActiveWindow := nil;
      if FMaximizedWindow = AWindow then
        FMaximizedWindow := nil;
      AWindow.FManager := nil;
      AWindow.Free;
      if (Length(FWindows) > 0) and not Assigned(FActiveWindow) then
        FActiveWindow := FWindows[High(FWindows)];
      Invalidate;
      exit;
    end;
end;

procedure TTUIWindowManager.SetActive(AWindow: TTUIWindow);
var
  i, CurrentIndex: SizeInt;
  ModalWindow: TTUIWindow;

  procedure ClearFocus(AComponent: TTUIComponent);
  var
    ChildIndex: SizeInt;
  begin
    if AComponent is TTUIControl then
      TTUIControl(AComponent).SetFocused(False);
    for ChildIndex := 0 to High(AComponent.Children) do
      ClearFocus(AComponent.Children[ChildIndex]);
  end;

begin
  ModalWindow := FindModalWindow;
  if Assigned(ModalWindow) then begin
    AWindow := ModalWindow;
    for i := 0 to High(FWindows) do
      if FWindows[i] <> ModalWindow then
        ClearFocus(FWindows[i]);
  end;
  if FActiveWindow <> AWindow then
    FActiveWindow := AWindow;
  if Assigned(AWindow) then begin
    CurrentIndex := -1;
    for i := 0 to High(FWindows) do
      if FWindows[i] = AWindow then begin
        CurrentIndex := i;
        break;
      end;
    if (CurrentIndex >= 0) and (CurrentIndex < Length(FWindows)) then begin
      System.Delete(FWindows, CurrentIndex, 1);
      SetLength(FWindows, Length(FWindows) + 1);
      FWindows[High(FWindows)] := AWindow;
    end;
  end;
end;

procedure TTUIWindowManager.Activate(AWindow: TTUIWindow);
begin
  if not Assigned(AWindow) or (AWindow.FManager <> Self) then
    exit;
  SetActive(AWindow);
end;

function TTUIWindowManager.FindModalWindow: TTUIWindow;
var
  i: SizeInt;
begin
  for i := High(FWindows) downto 0 do
    if FWindows[i].FModal and not FWindows[i].FClosed and
      not FWindows[i].FMinimized and FWindows[i].Visible then
      exit(FWindows[i]);
  Result := nil;
end;

procedure TTUIWindowManager.BeginDrag(AWindow: TTUIWindow;
  const APosition: TPoint);
var
  RestoreBounds: TRect;
begin
  if not Assigned(AWindow) or AWindow.FDocked then
    exit;
  if WindowAtPosition(APosition) <> AWindow then
    exit;

  if AWindow.FMaximized then begin
    RestoreBounds := AWindow.FRestoreBounds;
    FDragOffset.X := APosition.X - AWindow.Bounds.Left;
    FDragOffset.X := Round(FDragOffset.X * RestoreBounds.Width /
      Max(1, AWindow.Bounds.Width));
    AWindow.FMaximized := False;
    if FMaximizedWindow = AWindow then
      FMaximizedWindow := nil;
    AWindow.Bounds := RestoreBounds;
    AWindow.Resize(RestoreBounds.Width, RestoreBounds.Height);
    if AWindow.FDocked then
      Undock(AWindow);
    AWindow.Bounds := RestoreBounds;
    AWindow.Resize(RestoreBounds.Width, RestoreBounds.Height);
    FDragOffset.Y := 1;
  end else
    FDragOffset := TPoint.Create(APosition.X - AWindow.Bounds.Left,
      APosition.Y - AWindow.Bounds.Top);

  if AWindow.FDocked then begin
    Undock(AWindow);
    AWindow.Resize(AWindow.Bounds.Width, AWindow.Bounds.Height);
  end;
  FDragWindow := AWindow;
  FDragMoved := False;
  Invalidate;
end;

procedure TTUIWindowManager.LayoutDockTree(ANode: TTUIDockNode;
  const ABounds: TRect);
var
  Extent, Total: SizeInt;
  FirstBounds, SecondBounds: TRect;
begin
  if not Assigned(ANode) then
    exit;
  ANode.Bounds := ABounds;

  if Assigned(ANode.Window) then begin
    ANode.Window.Bounds := ABounds;
    ANode.Window.FDocked := True;
    ANode.Window.Resize(ABounds.Width, ABounds.Height);
    exit;
  end;

  if not Assigned(ANode.First) or not Assigned(ANode.Second) then
    exit;

  if ANode.Vertical then begin
    Total := ABounds.Width;
    Extent := EnsureRange(Round(Total * ANode.Ratio), 1, Max(1, Total - 1));
    FirstBounds := TRect.Create(ABounds.Left, ABounds.Top,
      ABounds.Left + Extent - 1, ABounds.Bottom);
    SecondBounds := TRect.Create(ABounds.Left + Extent, ABounds.Top,
      ABounds.Right, ABounds.Bottom);
  end else begin
    Total := ABounds.Height;
    Extent := EnsureRange(Round(Total * ANode.Ratio), 1, Max(1, Total - 1));
    FirstBounds := TRect.Create(ABounds.Left, ABounds.Top,
      ABounds.Right, ABounds.Top + Extent - 1);
    SecondBounds := TRect.Create(ABounds.Left, ABounds.Top + Extent,
      ABounds.Right, ABounds.Bottom);
  end;
  LayoutDockTree(ANode.First, FirstBounds);
  LayoutDockTree(ANode.Second, SecondBounds);
end;

function TTUIWindowManager.FindLargestEmptyDockArea(ANode: TTUIDockNode;
  out ABounds: TRect): Boolean;
var
  FirstBounds, SecondBounds: TRect;
  FirstArea, SecondArea: Int64;
  HasFirst, HasSecond: Boolean;
begin
  Result := False;
  ABounds := TRect.Empty;
  if not Assigned(ANode) then
    exit;

  if not Assigned(ANode.Window) and not Assigned(ANode.First) and
    not Assigned(ANode.Second) then begin
    ABounds := ANode.Bounds;
    exit(True);
  end;

  HasFirst := FindLargestEmptyDockArea(ANode.First, FirstBounds);
  HasSecond := FindLargestEmptyDockArea(ANode.Second, SecondBounds);
  if not HasFirst and not HasSecond then
    exit;
  if HasFirst then
    FirstArea := Int64(FirstBounds.Width) * FirstBounds.Height
  else
    FirstArea := 0;
  if HasSecond then
    SecondArea := Int64(SecondBounds.Width) * SecondBounds.Height
  else
    SecondArea := 0;
  if HasFirst and (not HasSecond or (FirstArea >= SecondArea)) then
    ABounds := FirstBounds
  else
    ABounds := SecondBounds;
  Result := True;
end;

procedure TTUIWindowManager.RemoveDockWindow(ANode: TTUIDockNode;
  AWindow: TTUIWindow);
var
  Removed: Boolean;

  function Prune(ANode: TTUIDockNode): TTUIDockNode;
  var
    Other: TTUIDockNode;
  begin
    if not Assigned(ANode) then
      exit(nil);
    if Assigned(ANode.Window) then begin
      if ANode.Window = AWindow then begin
        ANode.Free;
        Removed := True;
        exit(nil);
      end;
      exit(ANode);
    end;
    if not Assigned(ANode.First) and not Assigned(ANode.Second) then begin
      ANode.Free;
      exit(nil);
    end;

    ANode.First := Prune(ANode.First);
    ANode.Second := Prune(ANode.Second);
    if not Assigned(ANode.First) then begin
      Other := ANode.Second;
      ANode.Second := nil;
      ANode.Free;
      exit(Other);
    end;
    if not Assigned(ANode.Second) then begin
      Other := ANode.First;
      ANode.First := nil;
      ANode.Free;
      exit(Other);
    end;
    Result := ANode;
  end;
begin
  Removed := False;
  FRoot := Prune(ANode);
  if Removed then
    AWindow.FDocked := False;
end;

procedure TTUIWindowManager.Dock(AWindow, ATarget: TTUIWindow;
  ASide: TTUIDockSide; ARatio: Double);
var
  TargetNode: TTUIDockNode;
  TargetWindow: TTUIWindow;
  TargetFirst: Boolean;

  function FindLeaf(ANode: TTUIDockNode; AWindow: TTUIWindow): TTUIDockNode;
  begin
    if not Assigned(ANode) then
      exit(nil);
    if ANode.Window = AWindow then
      exit(ANode);
    Result := FindLeaf(ANode.First, AWindow);
    if not Assigned(Result) then
      Result := FindLeaf(ANode.Second, AWindow);
  end;
begin
  if not Assigned(AWindow) or not Assigned(ATarget) or
    (AWindow = ATarget) or (AWindow.FManager <> Self) or
    (ATarget.FManager <> Self) then
    exit;

  if not AWindow.FDocked then
    AWindow.FUndockBounds := AWindow.Bounds;
  Undock(AWindow);
  TargetNode := FindLeaf(FRoot, ATarget);
  if not Assigned(TargetNode) then begin
    FRoot := TTUIDockNode.Create(ATarget);
    TargetNode := FRoot;
  end;
  if not Assigned(TargetNode.Window) then
    exit;

  TargetWindow := TargetNode.Window;
  TargetNode.Window := nil;
  TargetNode.Vertical := ASide in [tdLeft, tdRight];
  TargetNode.Ratio := EnsureRange(ARatio, 0.1, 0.9);
  TargetFirst := ASide in [tdLeft, tdTop];
  if TargetFirst then begin
    TargetNode.First := TTUIDockNode.Create(AWindow);
    TargetNode.Second := TTUIDockNode.Create(TargetWindow);
    TargetNode.Ratio := EnsureRange(ARatio, 0.1, 0.9);
  end else begin
    TargetNode.First := TTUIDockNode.Create(TargetWindow);
    TargetNode.Second := TTUIDockNode.Create(AWindow);
    TargetNode.Ratio := 1 - EnsureRange(ARatio, 0.1, 0.9);
  end;

  AWindow.FDocked := True;
  SetActive(AWindow);
  Layout;
end;

procedure TTUIWindowManager.DockToScreen(AWindow: TTUIWindow;
  ASide: TTUIDockSide; ARatio: Double);
var
  OldRoot, NewRoot: TTUIDockNode;
  NewWindowNode: TTUIDockNode;
  TargetFirst: Boolean;
begin
  if not Assigned(AWindow) or (AWindow.FManager <> Self) then
    exit;

  if not AWindow.FDocked then
    AWindow.FUndockBounds := AWindow.Bounds;
  Undock(AWindow);
  if not Assigned(FRoot) then begin
    NewRoot := TTUIDockNode.Create(nil);
    NewWindowNode := TTUIDockNode.Create(AWindow);
    NewRoot.Vertical := ASide in [tdLeft, tdRight];
    TargetFirst := ASide in [tdLeft, tdTop];
    if TargetFirst then begin
      NewRoot.First := NewWindowNode;
      NewRoot.Second := TTUIDockNode.Create(nil);
      NewRoot.Ratio := EnsureRange(ARatio, 0.1, 0.9);
    end else begin
      NewRoot.First := TTUIDockNode.Create(nil);
      NewRoot.Second := NewWindowNode;
      NewRoot.Ratio := 1 - EnsureRange(ARatio, 0.1, 0.9);
    end;
    FRoot := NewRoot;
    AWindow.FDocked := True;
    SetActive(AWindow);
    Layout;
    exit;
  end;

  OldRoot := FRoot;
  NewWindowNode := TTUIDockNode.Create(AWindow);
  NewRoot := TTUIDockNode.Create(nil);
  NewRoot.Vertical := ASide in [tdLeft, tdRight];
  TargetFirst := ASide in [tdLeft, tdTop];
  if TargetFirst then begin
    NewRoot.First := NewWindowNode;
    NewRoot.Second := OldRoot;
    NewRoot.Ratio := EnsureRange(ARatio, 0.1, 0.9);
  end else begin
    NewRoot.First := OldRoot;
    NewRoot.Second := NewWindowNode;
    NewRoot.Ratio := 1 - EnsureRange(ARatio, 0.1, 0.9);
  end;
  FRoot := NewRoot;
  AWindow.FDocked := True;
  SetActive(AWindow);
  Layout;
end;

procedure TTUIWindowManager.Undock(AWindow: TTUIWindow);
begin
  if not Assigned(AWindow) or not AWindow.FDocked then
    exit;
  RemoveDockWindow(FRoot, AWindow);
  if AWindow.FMaximized then begin
    AWindow.FMaximized := False;
    if FMaximizedWindow = AWindow then
      FMaximizedWindow := nil;
  end;
  AWindow.Bounds := AWindow.FUndockBounds;
  AWindow.FCentered := False;
  AWindow.Resize(AWindow.Bounds.Width, AWindow.Bounds.Height);
  Layout;
  AWindow.Center;
  SetActive(AWindow);
  Invalidate;
end;

procedure TTUIWindowManager.Maximize(AWindow: TTUIWindow);
begin
  if not Assigned(AWindow) or AWindow.FClosed then
    exit;
  if Assigned(FMaximizedWindow) and (FMaximizedWindow <> AWindow) then
    Restore(FMaximizedWindow);
  if not AWindow.FMaximized then
    AWindow.FRestoreBounds := AWindow.Bounds;
  AWindow.FMaximized := True;
  FMaximizedWindow := AWindow;
  SetActive(AWindow);
  Layout;
  Invalidate;
end;

procedure TTUIWindowManager.Restore(AWindow: TTUIWindow);
begin
  if not Assigned(AWindow) then
    exit;
  if AWindow.FMinimized then begin
    AWindow.FMinimized := False;
    Invalidate;
    exit;
  end;
  if not AWindow.FMaximized then
    exit;
  AWindow.FMaximized := False;
  if FMaximizedWindow = AWindow then
    FMaximizedWindow := nil;
  AWindow.Bounds := AWindow.FRestoreBounds;
  if AWindow.FDocked then
    Layout;
  if AWindow.FCentered and not AWindow.FDocked then
    AWindow.Center;
  if not AWindow.FDocked and (AWindow.Bounds.Top < 1) then
    AWindow.Bounds := TRect.Create(AWindow.Bounds.Left, 1,
      AWindow.Bounds.Right, 1 + AWindow.Bounds.Bottom - AWindow.Bounds.Top);
  AWindow.Resize(AWindow.Bounds.Width, AWindow.Bounds.Height);
  Invalidate;
end;

procedure TTUIWindowManager.CenterWindow(AWindow: TTUIWindow);
begin
  if not Assigned(AWindow) or (AWindow.FManager <> Self) or AWindow.FClosed or
    AWindow.FDocked or AWindow.FMinimized then
    exit;
  AWindow.Centered := True;
  AWindow.Center;
  Invalidate;
end;

procedure TTUIWindowManager.CenterWindows;
var
  i: SizeInt;
begin
  for i := 0 to High(FWindows) do
    if not FWindows[i].FClosed and not FWindows[i].FDocked and
      not FWindows[i].FMinimized and not FWindows[i].FMaximized then begin
      FWindows[i].Centered := True;
      FWindows[i].Center;
    end;
  Layout;
end;

procedure TTUIWindowManager.Cascade;
var
  i, WindowWidth, WindowHeight, MaxLeft, MaxTop, Left, Top: SizeInt;
  CascadeIndex, ColumnCount: SizeInt;
  Window: TTUIWindow;
begin
  if Assigned(FMaximizedWindow) then
    Restore(FMaximizedWindow);

  CascadeIndex := 0;
  for i := 0 to High(FWindows) do begin
    Window := FWindows[i];
    if Window.FClosed or Window.FDocked or Window.FMinimized then
      Continue;
    Window.Centered := False;
    WindowWidth := Window.Bounds.Width;
    WindowHeight := Window.Bounds.Height;
    MaxLeft := Max(0, FTerminal.FSurface.Bounds.Width - WindowWidth);
    MaxTop := Max(1, FTerminal.FSurface.Bounds.Height - WindowHeight);
    ColumnCount := Max(1, (MaxLeft + 1) div 2);
    Left := 2 + (CascadeIndex mod ColumnCount) * 2;
    Top := 2 + (CascadeIndex mod ColumnCount) * 2;
    if Left > MaxLeft then
      Left := MaxLeft;
    if Top > MaxTop then
      Top := MaxTop;
    Window.Bounds := TRect.Create(Left, Top, Left + WindowWidth - 1,
      Top + WindowHeight - 1);
    Window.Resize(WindowWidth, WindowHeight);
    Inc(CascadeIndex);
  end;
  Layout;
end;

procedure TTUIWindowManager.Layout;
var
  i: SizeInt;
  WorkArea, MaximizedArea: TRect;
begin
  WorkArea := TRect.Create(0, 1, FTerminal.FSurface.Bounds.Width - 1,
    FTerminal.FSurface.Bounds.Height - 1);
  if Assigned(FRoot) then
    LayoutDockTree(FRoot, WorkArea);
  if Assigned(FMaximizedWindow) then begin
    if not FMaximizedWindow.FDocked then begin
      if FMaximizedWindow.FModal then
        FMaximizedWindow.Bounds := WorkArea
      else if Assigned(FRoot) and
        FindLargestEmptyDockArea(FRoot, MaximizedArea) then
        FMaximizedWindow.Bounds := MaximizedArea
      else
        FMaximizedWindow.Bounds := WorkArea;
    end;
    FMaximizedWindow.Resize(FMaximizedWindow.Bounds.Width,
      FMaximizedWindow.Bounds.Height);
  end;
  for i := 0 to High(FWindows) do begin
    if FWindows[i].FCentered and not FWindows[i].FDocked and
      not FWindows[i].FMaximized then
      FWindows[i].Center;
    if not FWindows[i].FMaximized and not FWindows[i].FDocked and
      (FWindows[i].Bounds.Top < 1) then
      FWindows[i].Bounds := TRect.Create(FWindows[i].Bounds.Left, 1,
        FWindows[i].Bounds.Right,
        1 + FWindows[i].Bounds.Bottom - FWindows[i].Bounds.Top);
    FWindows[i].Invalidate;
  end;
  Invalidate;
end;

function RestoreMinimizedWindowMenuItem(AObject: TObject): Boolean;
var
  Item: TTUIMinimizedWindowMenuItem;
begin
  Result := False;
  if not (AObject is TTUIMinimizedWindowMenuItem) then
    exit;
  Item := TTUIMinimizedWindowMenuItem(AObject);
  if Assigned(Item.Window) and not Item.Window.FClosed and
    Item.Window.FMinimized then begin
    Item.Window.Minimized := False;
    Result := True;
  end;
end;

function TTUIWindowManager.HasMinimizedWindows: Boolean;
var
  i: SizeInt;
begin
  for i := 0 to High(FWindows) do
    if FWindows[i].FMinimized and not FWindows[i].FClosed then
      exit(True);
  Result := False;
end;

procedure TTUIWindowManager.ShowMinimizedWindowsPopup;
var
  i: SizeInt;
  Window: TTUIWindow;
  Item: TTUIMinimizedWindowMenuItem;
begin
  FTerminal.FScreen.PopupMenusManager.Hide;
  FMinimizedMenu.ClearItems;
  for i := 0 to High(FWindows) do begin
    Window := FWindows[i];
    if not Window.FMinimized or Window.FClosed then
      continue;
    Item := TTUIMinimizedWindowMenuItem.Create(Window);
    FMinimizedMenu.AddItem(Item);
  end;
  if Length(FMinimizedMenu.Items.Items) > 0 then
    FTerminal.FScreen.PopupMenusManager.Popup(0, 1,
      FMinimizedMenu.ItemsPointer);
end;

procedure TTUIWindowManager.Draw(constref ASurface: TTUISurface);
var
  i: SizeInt;
  ModalWindow: TTUIWindow;
begin
  ModalWindow := FindModalWindow;
  if Assigned(ModalWindow) then begin
    if Assigned(FMaximizedWindow) and FMaximizedWindow.Visible and
      not FMaximizedWindow.FClosed and (FMaximizedWindow <> ModalWindow) then
    begin
      FMaximizedWindow.Draw(ASurface);
      for i := 0 to High(FWindows) do
        if (FWindows[i] <> FMaximizedWindow) and
          (FWindows[i] <> ModalWindow) and FWindows[i].Visible and
          not FWindows[i].FClosed and not FWindows[i].FMinimized and
          FWindows[i].FDocked then
          FWindows[i].Draw(ASurface);
    end else
      for i := 0 to High(FWindows) do
        if (FWindows[i] <> ModalWindow) and FWindows[i].Visible and
          not FWindows[i].FClosed and not FWindows[i].FMinimized then
          FWindows[i].Draw(ASurface);

    for i := 0 to High(ASurface.Content) do begin
      ASurface.Content[i].Foreground :=
        ASurface.Content[i].Foreground.Darker(55);
      ASurface.Content[i].Background :=
          ASurface.Content[i].Background.Darker(55);
      Include(ASurface.Content[i].TextStyles, ptsFaint);
    end;
    ModalWindow.Draw(ASurface);
    exit;
  end;

  if Assigned(FMaximizedWindow) and FMaximizedWindow.Visible and
    not FMaximizedWindow.FClosed then begin
    FMaximizedWindow.Draw(ASurface);
    for i := 0 to High(FWindows) do
      if (FWindows[i] <> FMaximizedWindow) and FWindows[i].Visible and
        not FWindows[i].FClosed and not FWindows[i].FMinimized and
        FWindows[i].FDocked then
        FWindows[i].Draw(ASurface);
  end else
    for i := 0 to High(FWindows) do
      if FWindows[i].Visible and not FWindows[i].FClosed and
        not FWindows[i].FMinimized then
        FWindows[i].Draw(ASurface);
end;

function TTUIWindowManager.FindDockSplitter(ANode: TTUIDockNode;
  const APosition: TPoint): TTUIDockNode;
var
  SplitPosition: SizeInt;
begin
  Result := nil;
  if not Assigned(ANode) or Assigned(ANode.Window) then
    exit;
  if not Assigned(ANode.First) or not Assigned(ANode.Second) then
    exit;

  if ANode.Vertical then
    SplitPosition := ANode.First.Bounds.Right
  else
    SplitPosition := ANode.First.Bounds.Bottom;
  if ANode.Vertical then begin
    if (Abs(APosition.X - SplitPosition) <= 1) and
      (APosition.Y >= ANode.Bounds.Top) and (APosition.Y <= ANode.Bounds.Bottom) then
      exit(ANode);
  end else if (Abs(APosition.Y - SplitPosition) <= 1) and
    (APosition.X >= ANode.Bounds.Left) and (APosition.X <= ANode.Bounds.Right) then
    exit(ANode);

  Result := FindDockSplitter(ANode.First, APosition);
  if not Assigned(Result) then
    Result := FindDockSplitter(ANode.Second, APosition);
end;

function TTUIWindowManager.WindowAtPosition(
  const APosition: TPoint): TTUIWindow;
var
  i: SizeInt;
  Window: TTUIWindow;

  function ContainsPosition(AWindow: TTUIWindow): Boolean;
  begin
    Result := (APosition.X >= AWindow.Bounds.Left) and
      (APosition.X <= AWindow.Bounds.Right) and
      (APosition.Y >= AWindow.Bounds.Top) and
      (APosition.Y <= AWindow.Bounds.Bottom);
  end;

  function IsDrawable(AWindow: TTUIWindow): Boolean;
  begin
    Result := not AWindow.FClosed and AWindow.Visible and
      not AWindow.FMinimized;
  end;
begin
  Result := nil;

  if Assigned(FMaximizedWindow) and IsDrawable(FMaximizedWindow) then begin
    { Docked windows are painted after the maximized window. }
    for i := 0 to High(FWindows) do begin
      Window := FWindows[i];
      if (Window <> FMaximizedWindow) and IsDrawable(Window) and
        Window.FDocked and ContainsPosition(Window) then
        Result := Window;
    end;
    if Assigned(Result) then
      exit;
    if ContainsPosition(FMaximizedWindow) then
      Result := FMaximizedWindow;
    exit;
  end;

  for i := High(FWindows) downto 0 do begin
    Window := FWindows[i];
    if IsDrawable(Window) and ContainsPosition(Window) then begin
      Result := Window;
      exit;
    end;
  end;
end;

function TTUIWindowManager.ProcessEvent(var AEvent: TTUIEvent): Boolean;
var
  i: SizeInt;
  Window: TTUIWindow;
  ModalWindow: TTUIWindow;
  Splitter: TTUIDockNode;
  Position: TPoint;
  Side: TTUIDockSide;
  WasDragMoved: Boolean;
  WasWindowResize: Boolean;
  DeltaX, DeltaY, MinWidth, MinHeight: LongInt;
  ResizeBounds: TRect;

  function WindowContainsPosition(AWindow: TTUIWindow;
    const APosition: TPoint): Boolean;
  begin
    Result := (APosition.X >= AWindow.Bounds.Left) and
      (APosition.X <= AWindow.Bounds.Right) and
      (APosition.Y >= AWindow.Bounds.Top) and
      (APosition.Y <= AWindow.Bounds.Bottom);
  end;

  procedure ProcessCapturedScrollEvent;
  var
    ControlOffsetX, ControlOffsetY: LongInt;
  begin
    if not Assigned(FScrollWindow) or not Assigned(FScrollControl) then
      exit;
    ControlOffsetX := FScrollWindow.Bounds.Left + 1;
    ControlOffsetY := FScrollWindow.Bounds.Top + 1 -
      FScrollWindow.FScrollOffset;
    FScrollWindow.OffsetControls(ControlOffsetX, ControlOffsetY);
    try
      FScrollControl.ProcessEvent(AEvent);
    finally
      FScrollWindow.OffsetControls(-ControlOffsetX, -ControlOffsetY);
    end;
  end;

  procedure ProcessCapturedSelectionEvent;
  var
    OwnerComponent: TTUIComponent;
    SelectionWindow: TTUIWindow;
    ControlOffsetX, ControlOffsetY: LongInt;
    OriginalExternalEvents: Boolean;
  begin
    if not Assigned(FSelectionControl) then
      exit;
    OwnerComponent := FSelectionControl.Parent;
    while Assigned(OwnerComponent) and not (OwnerComponent is TTUIWindow) do
      OwnerComponent := OwnerComponent.Parent;
    if not Assigned(OwnerComponent) then
      exit;
    SelectionWindow := TTUIWindow(OwnerComponent);
    ControlOffsetX := SelectionWindow.Bounds.Left + 1;
    ControlOffsetY := SelectionWindow.Bounds.Top + 1 -
      SelectionWindow.FScrollOffset;
    SelectionWindow.OffsetControls(ControlOffsetX, ControlOffsetY);
    OriginalExternalEvents := FSelectionControl.HandlesExternalEvents;
    if AEvent.Kind = teMouseUp then
      FSelectionControl.HandlesExternalEvents := True;
    try
      FSelectionControl.ProcessEvent(AEvent);
    finally
      FSelectionControl.HandlesExternalEvents := OriginalExternalEvents;
      SelectionWindow.OffsetControls(-ControlOffsetX, -ControlOffsetY);
    end;
  end;
begin
  Result := False;
  WasDragMoved := False;
  WasWindowResize := False;

  ModalWindow := FindModalWindow;
  if Assigned(ModalWindow) then begin
    if AEvent.Kind = teMouseMove then
      ModalWindow.UpdateTitleButtonHover(AEvent.MousePosition);
    if (FScrollWindow = ModalWindow) and Assigned(FScrollControl) and
      (AEvent.Kind in [teMouseMove, teMouseUp]) then begin
      ProcessCapturedScrollEvent;
      if AEvent.Kind = teMouseUp then begin
        FScrollWindow := nil;
        FScrollControl := nil;
      end;
      exit(True);
    end;
    if (AEvent.Kind = teMouseDown) and (mbLeft in AEvent.MouseButton) and
      ModalWindow.Resizable and
      WindowContainsPosition(ModalWindow, AEvent.MousePosition) then begin
      Position := AEvent.MousePosition;
      FWindowResizeLeft := Position.X = ModalWindow.Bounds.Left;
      FWindowResizeTop := (Position.Y = ModalWindow.Bounds.Top) and
        (FWindowResizeLeft or (Position.X = ModalWindow.Bounds.Right));
      FWindowResizeRight := Position.X = ModalWindow.Bounds.Right;
      FWindowResizeBottom := Position.Y = ModalWindow.Bounds.Bottom;
      if FWindowResizeLeft or FWindowResizeTop or FWindowResizeRight or
        FWindowResizeBottom then begin
        FResizeWindow := ModalWindow;
        FWindowResizeStart := Position;
        FWindowResizeBounds := ModalWindow.Bounds;
        SetActive(ModalWindow);
        exit(True);
      end;
    end;
    if (AEvent.Kind = teMouseMove) and (FResizeWindow = ModalWindow) and
      (mbLeft in AEvent.MouseButton) then begin
      DeltaX := AEvent.MousePosition.X - FWindowResizeStart.X;
      DeltaY := AEvent.MousePosition.Y - FWindowResizeStart.Y;
      MinWidth := Max(8, ModalWindow.MinWidth);
      MinHeight := Max(4, ModalWindow.MinHeight);
      ResizeBounds := FWindowResizeBounds;
      if FWindowResizeLeft then
        ResizeBounds.Left := Max(0, Min(FWindowResizeBounds.Left + DeltaX,
          FWindowResizeBounds.Right - MinWidth + 1));
      if FWindowResizeTop then
        ResizeBounds.Top := Max(1, Min(FWindowResizeBounds.Top + DeltaY,
          FWindowResizeBounds.Bottom - MinHeight + 1));
      if FWindowResizeRight then
        ResizeBounds.Right := Min(FTerminal.FSurface.Bounds.Width - 1,
          Max(FWindowResizeBounds.Right + DeltaX,
            FWindowResizeBounds.Left + MinWidth - 1));
      if FWindowResizeBottom then
        ResizeBounds.Bottom := Min(FTerminal.FSurface.Bounds.Height - 1,
          Max(FWindowResizeBounds.Bottom + DeltaY,
            FWindowResizeBounds.Top + MinHeight - 1));
      ModalWindow.Bounds := ResizeBounds;
      ModalWindow.Resize(ResizeBounds.Width, ResizeBounds.Height);
      Invalidate;
      exit(True);
    end;
    if (AEvent.Kind = teMouseUp) and (FResizeWindow = ModalWindow) then begin
      if ModalWindow.Centered then
        ModalWindow.Center;
      FResizeWindow := nil;
      FWindowResizeLeft := False;
      FWindowResizeTop := False;
      FWindowResizeRight := False;
      FWindowResizeBottom := False;
      Invalidate;
      exit(True);
    end;
    if AEvent.Kind = teKeyPressed then begin
      SetActive(ModalWindow);
      ModalWindow.ProcessEvent(AEvent);
      exit(True);
    end;
    if AEvent.Kind in [teMouseDown, teMouseUp, teMouseMove, teMouseDblClick,
      teMouseWheel] then begin
      Position := AEvent.MousePosition;
      if WindowContainsPosition(ModalWindow, Position) then begin
        SetActive(ModalWindow);
        ModalWindow.ProcessEvent(AEvent);
      end else if AEvent.Kind = teMouseMove then begin
        ModalWindow.ProcessEvent(AEvent);
      end;
      exit(True);
    end;
  end;

  if AEvent.Kind = teKeyPressed then begin
    if Assigned(FActiveWindow) and FActiveWindow.Visible and
      not FActiveWindow.FClosed and not FActiveWindow.FMinimized then
      Result := FActiveWindow.ProcessEvent(AEvent);
    exit;
  end;

  if not (AEvent.Kind in [teMouseDown, teMouseUp, teMouseMove,
    teMouseDblClick, teMouseWheel]) then
    exit;

  Position := AEvent.MousePosition;
  if AEvent.Kind = teMouseDown then begin
    if mbLeft in AEvent.MouseButton then begin
      FDragWindow := nil;
      FDragMoved := False;
      FResizeWindow := nil;
      FResizeNode := nil;
    end;
    if mbLeft in AEvent.MouseButton then begin
      Window := WindowAtPosition(Position);
      if Assigned(Window) and Window.IsUndockButtonAt(Position) then begin
        SetActive(Window);
        Result := Window.ProcessEvent(AEvent);
        exit(True);
      end;
    end;

    Window := WindowAtPosition(Position);
    if not Assigned(Window) or Window.FDocked then begin
      Splitter := FindDockSplitter(FRoot, Position);
      if Assigned(Splitter) then begin
        FResizeNode := Splitter;
        FResizeStart := Position;
        FResizeRatio := Splitter.Ratio;
        exit(True);
      end;
    end;
    if mbLeft in AEvent.MouseButton then begin
      Window := WindowAtPosition(Position);
      if Assigned(Window) then begin
        if Window.FResizable and not Window.FDocked and
          not Window.FMaximized then begin
          FWindowResizeLeft := Position.X = Window.Bounds.Left;
          FWindowResizeTop := (Position.Y = Window.Bounds.Top) and
            (FWindowResizeLeft or (Position.X = Window.Bounds.Right));
          FWindowResizeRight := Position.X = Window.Bounds.Right;
          FWindowResizeBottom := Position.Y = Window.Bounds.Bottom;
          if FWindowResizeLeft or FWindowResizeTop or FWindowResizeRight or
            FWindowResizeBottom then begin
            FResizeWindow := Window;
            FWindowResizeStart := Position;
            FWindowResizeBounds := Window.Bounds;
            SetActive(Window);
            exit(True);
          end;
        end;
      end;
    end;
  end;

  if AEvent.Kind = teMouseMove then begin
    Window := WindowAtPosition(Position);
    for i := 0 to High(FWindows) do
      if FWindows[i] <> Window then
        FWindows[i].UpdateTitleButtonHover(TPoint.Create(-1, -1));
    if Assigned(Window) then
      Window.UpdateTitleButtonHover(Position);
    if Assigned(FScrollWindow) then begin
      if Assigned(FScrollControl) then
        ProcessCapturedScrollEvent
      else if mbLeft in AEvent.MouseButton then
        FScrollWindow.UpdateScrollBarDrag(Position);
      exit(True);
    end;
    if Assigned(FSelectionControl) then begin
      ProcessCapturedSelectionEvent;
      exit(True);
    end;
    if Assigned(FDragWindow) and (mbLeft in AEvent.MouseButton) then begin
      if FDragWindow.FDocked or FDragWindow.FClosed or
        not FDragWindow.Visible then begin
        FDragWindow := nil;
        FDragMoved := False;
        exit(True);
      end;
      FDragMoved := True;
      FDragWindow.Bounds.Offset(
        Position.X - FDragOffset.X - FDragWindow.Bounds.Left,
        Position.Y - FDragOffset.Y - FDragWindow.Bounds.Top);
      if FDragWindow.Bounds.Top < 1 then
        FDragWindow.Bounds.Offset(0, 1 - FDragWindow.Bounds.Top);
      Invalidate;
      exit(True);
    end;
    if Assigned(FResizeWindow) and (mbLeft in AEvent.MouseButton) then begin
      DeltaX := Position.X - FWindowResizeStart.X;
      DeltaY := Position.Y - FWindowResizeStart.Y;
      MinWidth := Max(8, FResizeWindow.MinWidth);
      MinHeight := Max(4, FResizeWindow.MinHeight);
      ResizeBounds := FWindowResizeBounds;
      if FWindowResizeLeft then
        ResizeBounds.Left := Max(0, Min(
          FWindowResizeBounds.Left + DeltaX,
          FWindowResizeBounds.Right - MinWidth + 1));
      if FWindowResizeTop then
        ResizeBounds.Top := Max(1, Min(
          FWindowResizeBounds.Top + DeltaY,
          FWindowResizeBounds.Bottom - MinHeight + 1));
      if ResizeBounds.Top < 1 then
        ResizeBounds.Top := 1;
      if FWindowResizeRight then
        ResizeBounds.Right := Min(FTerminal.FSurface.Bounds.Width - 1, Max(
          FWindowResizeBounds.Right + DeltaX,
          FWindowResizeBounds.Left + MinWidth - 1));
      if FWindowResizeBottom then
        ResizeBounds.Bottom := Min(FTerminal.FSurface.Bounds.Height - 1, Max(
          FWindowResizeBounds.Bottom + DeltaY,
          FWindowResizeBounds.Top + MinHeight - 1));
      FResizeWindow.Bounds := ResizeBounds;
      FResizeWindow.Resize(FResizeWindow.Bounds.Width,
        FResizeWindow.Bounds.Height);
      Invalidate;
      exit(True);
    end;
    if Assigned(FResizeNode) and (mbLeft in AEvent.MouseButton) then begin
      if FResizeNode.Vertical then
        FResizeNode.Ratio := EnsureRange(FResizeRatio +
          (Position.X - FResizeStart.X) / Max(1, FResizeNode.Bounds.Width),
          0.1, 0.9)
      else
        FResizeNode.Ratio := EnsureRange(FResizeRatio +
          (Position.Y - FResizeStart.Y) / Max(1, FResizeNode.Bounds.Height),
          0.1, 0.9);
      Layout;
      exit(True);
    end;
  end;

  if AEvent.Kind = teMouseUp then begin
    if Assigned(FScrollWindow) then begin
      if Assigned(FScrollControl) then
        ProcessCapturedScrollEvent;
      FScrollWindow := nil;
      FScrollControl := nil;
      exit(True);
    end;
    if Assigned(FSelectionControl) then begin
      ProcessCapturedSelectionEvent;
      FSelectionControl := nil;
      exit(True);
    end;
    WasDragMoved := FDragMoved;
    WasWindowResize := Assigned(FResizeWindow);
    if WasWindowResize and FResizeWindow.FCentered then
      FResizeWindow.Center;
    FDragMoved := False;
    FDragWindow := nil;
    FResizeNode := nil;
    FResizeWindow := nil;
    FWindowResizeLeft := False;
    FWindowResizeTop := False;
    FWindowResizeRight := False;
    FWindowResizeBottom := False;
  end;

  if (AEvent.Kind = teMouseUp) and WasWindowResize then
    exit(True);

  if (AEvent.Kind = teMouseUp) and WasDragMoved and Assigned(FActiveWindow) and
    not FActiveWindow.FDocked and not FActiveWindow.FMaximized then begin
    if Position.Y <= 1 then begin
      Maximize(FActiveWindow);
      exit(True);
    end else if Position.X <= 0 then
      Side := tdLeft
    else if Position.X >= FTerminal.FSurface.Bounds.Width - 1 then
      Side := tdRight
    else if Position.Y >= FTerminal.FSurface.Bounds.Height - 1 then
      Side := tdBottom
    else
      Side := tdLeft;

    if (Position.X <= 0) or (Position.X >= FTerminal.FSurface.Bounds.Width - 1) or
      (Position.Y >= FTerminal.FSurface.Bounds.Height - 1) then
      DockToScreen(FActiveWindow, Side);
    exit(True);
  end;

  if (AEvent.Kind = teMouseMove) and (AEvent.MouseButton = []) then begin
    for i := 0 to High(FWindows) do
      FWindows[i].ProcessEvent(AEvent);
    exit(True);
  end;

  Window := WindowAtPosition(Position);
  if Assigned(Window) then begin
    if AEvent.Kind = teMouseDown then
      SetActive(Window);
    Result := Window.ProcessEvent(AEvent);
  end;
end;

procedure TTUIWindowManager.Resize(AWidth, AHeight: Integer);
begin
  inherited Resize(AWidth, AHeight);
  Layout;
end;

{ TTUIAction }

constructor TTUIAction.Create(ACaption, AName: UnicodeString;
  AOnExecute: TTUIActionExecuteEvent; AShortcut: TShortCut;
  AOnUpdate: TTUIActionUpdateEvent; AVisible: Boolean; AEnabled: Boolean;
  AChecked: Boolean);
begin
  inherited Create;

  FCaption := ACaption;
  FName := AName;
  FOnExecute := AOnExecute;
  FOnUpdate := AOnUpdate;
  FShortcut := AShortcut;
  FVisible := AVisible;
  FEnabled := AEnabled;
  FChecked := AChecked;
  FTerminal := nil;
  FActionList := nil;
end;

function TTUIAction.GetEnabled: Boolean;
begin
  Result := FEnabled;
  if Result and Assigned(FOnUpdate) then
    Result := FOnUpdate(Self);
end;

procedure TTUIAction.SetName(const AValue: UnicodeString);
begin
  if FName = AValue then
    exit;
  FName := AValue;
  if Assigned(FActionList) then
    FActionList.RebuildNameIndex;
end;

{ TTUIActionList }

function ActionNameHash(const AName: UnicodeString;
  ACapacity: SizeInt): SizeInt;
var
  i: SizeInt;
begin
  Result := 0;
  for i := 1 to Length(AName) do
    Result := (Result * 31 + Ord(AName[i])) mod ACapacity;
end;

constructor TTUIActionList.Create(ATerminal: TTUITerminal);
begin
  inherited Create;

  FList := TActions.Create(True);
  FTerminal := ATerminal;
  SetLength(FNameIndex, 16);
  FNameIndexCount := 0;
end;

destructor TTUIActionList.Destroy;
begin
  FList.Free;

  inherited Destroy;
end;

function TTUIActionList.AddAction(AValue: TTUIAction): TTUIAction;
begin
  Result := AValue;

  if not Assigned(AValue) or (FList.IndexOf(AValue) >= 0) then
    exit;

  if not Assigned(AValue.FTerminal) then
    AValue.FTerminal := FTerminal;
  FList.Add(AValue);
  AValue.FActionList := Self;
  if (FNameIndexCount + 1) * 2 >= Length(FNameIndex) then
    ResizeNameIndex(Length(FNameIndex) * 2);
  InsertNameIndex(AValue);
end;

function TTUIActionList.FindAction(const AName: UnicodeString): TTUIAction;
var
  HashIndex, Probes: SizeInt;
  NormalizedName: UnicodeString;
begin
  if Length(FNameIndex) = 0 then
    exit(nil);

  NormalizedName := UnicodeUpperCase(AName);
  HashIndex := ActionNameHash(NormalizedName, Length(FNameIndex));

  for Probes := 0 to High(FNameIndex) do begin
    if not Assigned(FNameIndex[HashIndex].Action) then
      exit(nil);
    if UnicodeSameText(FNameIndex[HashIndex].Name, NormalizedName) then
      exit(FNameIndex[HashIndex].Action);

    HashIndex := (HashIndex + 1) mod Length(FNameIndex);
  end;

  Result := nil;
end;

procedure TTUIActionList.InsertNameIndex(AAction: TTUIAction);
var
  HashIndex: SizeInt;
  NormalizedName: UnicodeString;
begin
  if not Assigned(AAction) or (Length(FNameIndex) = 0) then
    exit;

  NormalizedName := UnicodeUpperCase(AAction.Name);
  HashIndex := ActionNameHash(NormalizedName, Length(FNameIndex));

  while Assigned(FNameIndex[HashIndex].Action) do begin
    if UnicodeSameText(FNameIndex[HashIndex].Name, NormalizedName) then
      exit;
    HashIndex := (HashIndex + 1) mod Length(FNameIndex);
  end;

  FNameIndex[HashIndex].Name := NormalizedName;
  FNameIndex[HashIndex].Action := AAction;
  Inc(FNameIndexCount);
end;

procedure TTUIActionList.RebuildNameIndex;
var
  i: SizeInt;
begin
  if Length(FNameIndex) = 0 then
    SetLength(FNameIndex, 16);

  while (FList.Count + 1) * 2 >= Length(FNameIndex) do
    SetLength(FNameIndex, Length(FNameIndex) * 2);

  for i := 0 to High(FNameIndex) do begin
    FNameIndex[i].Name := '';
    FNameIndex[i].Action := nil;
  end;

  FNameIndexCount := 0;
  for i := 0 to FList.Count - 1 do
    InsertNameIndex(FList[i]);
end;

procedure TTUIActionList.ResizeNameIndex(ANewSize: SizeInt);
var
  i: SizeInt;
begin
  if ANewSize < 16 then
    ANewSize := 16;
  SetLength(FNameIndex, ANewSize);

  for i := 0 to High(FNameIndex) do begin
    FNameIndex[i].Name := '';
    FNameIndex[i].Action := nil;
  end;

  FNameIndexCount := 0;
  for i := 0 to FList.Count - 1 do
    InsertNameIndex(FList[i]);
end;

function ActionFromObject(AObject: TObject): TTUIAction;
begin
  Result := nil;
  if AObject is TTUIAction then
    Result := TTUIAction(AObject)
  else if AObject is TTUIMenuItem then
    Result := TTUIMenuItem(AObject).Action;
end;

function FocusedTextControl(AAction: TTUIAction): TTUIControl; forward;

function FocusedMemo(AAction: TTUIAction): TTUIMemo;
var
  Control: TTUIControl;
begin
  Result := nil;
  Control := FocusedTextControl(AAction);
  if Control is TTUIMemo then
    Result := TTUIMemo(Control);
end;

function ScriptContainerForMemo(AMemo: TTUIMemo): TTUIMultiScriptEditor;
begin
  Result := nil;
  if Assigned(AMemo) and (AMemo.Parent is TTUIMultiScriptEditor) then
    Result := TTUIMultiScriptEditor(AMemo.Parent);
end;

function FocusedTextControl(AAction: TTUIAction): TTUIControl;
var
  Component: TTUIComponent;
begin
  Result := nil;
  if not Assigned(AAction) or not Assigned(AAction.FTerminal) then
    exit;
  if (AAction.FTerminal.FocusedControl is TTUITextBox) or
    (AAction.FTerminal.FocusedControl is TTUIMemo) then
    Result := AAction.FTerminal.FocusedControl;
  if not Assigned(Result) then
    exit;
  Component := Result;
  while Assigned(Component) do begin
    if not Component.Visible then begin
      Result := nil;
      exit;
    end;
    if (Component is TTUIControl) and not TTUIControl(Component).Enabled then
    begin
      Result := nil;
      exit;
    end;
    if Component is TTUIWindow then
      if TTUIWindow(Component).Closed or TTUIWindow(Component).Minimized or
        (AAction.FTerminal.Screen.Windows.ActiveWindow <> Component) then begin
        Result := nil;
        exit;
      end;
    Component := Component.Parent;
  end;
end;

function EditActionCanExecute(AObject: TObject): Boolean;
var
  Action: TTUIAction;
  TextControl: TTUIControl;
begin
  Action := ActionFromObject(AObject);
  TextControl := FocusedTextControl(Action);
  if not Assigned(Action) then
    exit(False);
  if (Action.Name = 'Edit.Cut') or (Action.Name = 'Edit.Delete') then begin
    if TextControl is TTUIMemo then
      Result := TTUIMemo(TextControl).CanCut
    else if TextControl is TTUITextBox then
      Result := TTUITextBox(TextControl).CanCut
    else
      Result := False;
  end else if Action.Name = 'Edit.Copy' then begin
    if TextControl is TTUIMemo then
      Result := TTUIMemo(TextControl).CanCopy
    else if TextControl is TTUITextBox then
      Result := TTUITextBox(TextControl).CanCopy
    else
      Result := False;
  end else if Action.Name = 'Edit.Paste' then begin
    if TextControl is TTUIMemo then
      Result := TTUIMemo(TextControl).CanPaste
    else if TextControl is TTUITextBox then
      Result := TTUITextBox(TextControl).CanPaste
    else
      Result := False;
  end else if Action.Name = 'Edit.SelectAll' then begin
    if TextControl is TTUIMemo then
      Result := TTUIMemo(TextControl).CanSelectAll
    else if TextControl is TTUITextBox then
      Result := TTUITextBox(TextControl).CanSelectAll
    else
      Result := False;
  end else
    Result := False;
end;

function FileActionCanExecute(AObject: TObject): Boolean;
var
  Action: TTUIAction;
  Memo: TTUIMemo;
  ScriptEditor: TTUIMultiScriptEditor;
begin
  Action := ActionFromObject(AObject);
  if not Assigned(Action) then
    exit(False);
  Memo := FocusedMemo(Action);
  if not Assigned(Memo) then
    exit(False);
  ScriptEditor := ScriptContainerForMemo(Memo);
  if Action.Name = 'File.Save' then
    Result := Memo.Modified and (Memo.FileName <> '')
  else if Action.Name = 'File.SaveAs' then
    Result := True
  else if Action.Name = 'File.New' then
    Result := not Memo.Modified and
      (Assigned(ScriptEditor) or (Memo.FileName <> '') or (Memo.Text <> ''))
  else if Action.Name = 'File.Open' then
    Result := not Memo.Modified
  else if Action.Name = 'File.Close' then
    Result := not Memo.Modified and
      ((Assigned(ScriptEditor) and (ScriptEditor.TabCount > 1)) or
       (Memo.FileName <> '') or (Memo.Text <> ''))
  else
    Result := False;
end;

function EditActionExecute(AObject: TObject): Boolean;
var
  Action: TTUIAction;
  TextControl: TTUIControl;
begin
  Result := False;
  Action := ActionFromObject(AObject);
  if not Assigned(Action) then
    exit;
  TextControl := FocusedTextControl(Action);
  if not EditActionCanExecute(Action) then
    exit;
  if Action.Name = 'Edit.Cut' then begin
    if TextControl is TTUIMemo then
      TTUIMemo(TextControl).CutSelection
    else if TextControl is TTUITextBox then
      TTUITextBox(TextControl).CutSelection;
  end else if Action.Name = 'Edit.Delete' then begin
    if TextControl is TTUIMemo then
      TTUIMemo(TextControl).DeleteSelectedText
    else if TextControl is TTUITextBox then
      TTUITextBox(TextControl).DeleteSelectedText;
  end else if Action.Name = 'Edit.Copy' then begin
    if TextControl is TTUIMemo then
      TTUIMemo(TextControl).CopySelection
    else if TextControl is TTUITextBox then
      TTUITextBox(TextControl).CopySelection;
  end else if Action.Name = 'Edit.Paste' then begin
    if TextControl is TTUIMemo then
      TTUIMemo(TextControl).PasteText(Action.FTerminal.Clipboard)
    else if TextControl is TTUITextBox then
      TTUITextBox(TextControl).PasteText(Action.FTerminal.Clipboard);
  end else if Action.Name = 'Edit.SelectAll' then begin
    if TextControl is TTUIMemo then
      TTUIMemo(TextControl).SelectAll
    else if TextControl is TTUITextBox then
      TTUITextBox(TextControl).SelectAll;
  end else
    exit;
  Result := True;
end;

function FileActionExecute(AObject: TObject): Boolean;
var
  Action: TTUIAction;
  Memo: TTUIMemo;
  ScriptEditor: TTUIMultiScriptEditor;
  NewEditor: TTUISourceCodeEditor;
  ScriptIndex: SizeInt;
  Dialog: TTUIFileDialog;
begin
  Result := False;
  Action := ActionFromObject(AObject);
  if not Assigned(Action) or not FileActionCanExecute(Action) then
    exit;
  Memo := FocusedMemo(Action);
  ScriptEditor := ScriptContainerForMemo(Memo);
  if Action.Name = 'File.New' then begin
    if Assigned(ScriptEditor) then begin
      NewEditor := ScriptEditor.AddScript('Untitled');
      if Assigned(NewEditor) then begin
        NewEditor.ClearChildFocus;
        NewEditor.SetFocused(True);
      end;
    end else
      Memo.NewDocument;
  end else if Action.Name = 'File.Close' then begin
    if Assigned(ScriptEditor) and (ScriptEditor.TabCount > 1) then begin
      ScriptIndex := -1;
      for ScriptIndex := 0 to ScriptEditor.TabCount - 1 do
        if ScriptEditor.Scripts[ScriptIndex] = Memo then
          Break;
      if (ScriptIndex >= 0) and (ScriptIndex < ScriptEditor.TabCount) then begin
        ScriptEditor.RemoveScript(ScriptIndex);
        if Assigned(ScriptEditor.ActiveEditor) then begin
          ScriptEditor.ActiveEditor.ClearChildFocus;
          ScriptEditor.ActiveEditor.SetFocused(True);
        end;
      end;
    end else
      Memo.NewDocument;
  end else if Action.Name = 'File.Open' then begin
    Dialog := TTUIFileDialog.Create(Action.FTerminal, Memo, False);
    Dialog.Modal := True;
    Action.FTerminal.Screen.Windows.Add(Dialog);
    Action.FTerminal.Screen.Windows.SetActive(Dialog);
  end else if Action.Name = 'File.SaveAs' then begin
    Dialog := TTUIFileDialog.Create(Action.FTerminal, Memo, True);
    Dialog.Modal := True;
    Action.FTerminal.Screen.Windows.Add(Dialog);
    Action.FTerminal.Screen.Windows.SetActive(Dialog);
  end else if Action.Name = 'File.Save' then
    try
      Memo.SaveToFile(Memo.FileName);
    except
      on E: Exception do begin
        Dialog := TTUIFileDialog.Create(Action.FTerminal, Memo, True);
        Dialog.Modal := True;
        Action.FTerminal.Screen.Windows.Add(Dialog);
        Action.FTerminal.Screen.Windows.SetActive(Dialog);
        Dialog.SetStatus(E.Message);
      end;
    end
  else
    exit;
  Result := True;
end;

constructor TTUIFileDialog.Create(ATerminal: TTUITerminal; AEditor: TTUIMemo;
  ASaveDialog: Boolean);
var
  DialogWidth, DialogHeight, ClientWidth, ClientHeight, ButtonsBottom: SizeInt;
  ListBottom, NameBoxTop, NameBoxBottom, StatusY,
    TreeWidth, ListLeft, ButtonWidth, ButtonGap: SizeInt;
  NameLabel: TTUIControl;
  OpenButton, CancelButton: TTUIButton;
begin
  inherited Create(ATerminal, IfThen(ASaveDialog,
    TTUIStrings.Dialogs.SaveFile, TTUIStrings.Dialogs.OpenFile));

  if not Assigned(AEditor) then
    raise EArgumentNilException.Create('AEditor');

  FEditor := AEditor;
  FPreviousFocus := ATerminal.FocusedControl;
  if Assigned(FPreviousFocus) then
    FPreviousFocus.SetFocused(False);
  FSaveDialog := ASaveDialog;
  FFinished := False;
  FPendingFileName := '';
  FLastClickIndex := -1;
  FLastClickTime := 0;
  FLastDoubleClickTime := 0;
  Modal := True;
  ShowWindowStateButtons := False;
  MinWidth := 32;
  MinHeight := 16;
  DialogWidth := Min(66, Max(32, ATerminal.FSurface.Bounds.Width - 2));
  DialogHeight := Min(22, Max(16, ATerminal.FSurface.Bounds.Height - 2));
  Bounds := TRect.Create(0, 0, DialogWidth - 1, DialogHeight - 1);
  Centered := True;
  Resizable := True;
  FDirectory := {%H-}GetCurrentDir;
  if AEditor.FileName <> '' then begin
    FDirectory := ExtractFileDir(AEditor.FileName);
    if FDirectory = '' then
      FDirectory := {%H-}GetCurrentDir;
  end;
  FDirectory := ExpandFileName(FDirectory);
  ClientWidth := Bounds.Width - 1;
  ClientHeight := Bounds.Height - 1;
  ButtonsBottom := ClientHeight - 2;
  StatusY := ButtonsBottom - 1;
  NameBoxBottom := ButtonsBottom - 3;
  NameBoxTop := NameBoxBottom - 2;
  ListBottom := Max(1, NameBoxTop - 1);
  TreeWidth := Min(21, Max(15, ClientWidth div 3));
  ListLeft := TreeWidth + 1;

  FBreadcrumb := TTUIBreadcrumb.Create(ATerminal);
  FBreadcrumb.Bounds := TRect.Create(0, 0, ClientWidth - 2, 2);
  FBreadcrumb.OnNavigate := @BreadcrumbNavigate;
  AddControl(FBreadcrumb);

  FDirectoryTree := TTUITreeView.Create(ATerminal);
  FDirectoryTree.Bounds := TRect.Create(0, 3, TreeWidth - 1, ListBottom);
  FDirectoryTree.OnExpand := @DirectoryExpanded;
  AddControl(FDirectoryTree);

  FFileList := TTUIListView.Create(ATerminal);
  FFileList.Bounds := TRect.Create(ListLeft, 3, ClientWidth - 2, ListBottom);
  AddControl(FFileList);

  NameLabel := TTUILabel.Create(ATerminal, TTUIStrings.Dialogs.FileName);
  NameLabel.Bounds := TRect.Create(0, NameBoxTop + 1, 12, NameBoxTop + 1);
  AddControl(NameLabel);
  FNameLabel := TTUILabel(NameLabel);

  FNameBox := TTUITextBox.Create(ATerminal);
  if ASaveDialog then
    FNameBox.Text := ExtractFileName(AEditor.FileName);
  AddControl(FNameBox);

  FStatusLabel := TTUILabel.Create(ATerminal, '');
  FStatusLabel.Bounds := TRect.Create(0, StatusY, ClientWidth - 2, StatusY);
  AddControl(FStatusLabel);

  ButtonWidth := Max(Length(IfThen(ASaveDialog, TTUIStrings.Dialogs.Save,
    TTUIStrings.Dialogs.Open)), Length(TTUIStrings.Dialogs.Cancel)) + 4;
  ButtonWidth := Max(ButtonWidth, 10);
  ButtonGap := 1;
  OpenButton := TTUIButton.Create(ATerminal,
    IfThen(ASaveDialog, TTUIStrings.Dialogs.Save, TTUIStrings.Dialogs.Open));
  CancelButton := TTUIButton.Create(ATerminal,
    TTUIStrings.Dialogs.Cancel);
  FOpenButton := OpenButton;
  FCancelButton := CancelButton;
  CancelButton.Bounds := TRect.Create(ClientWidth - ButtonWidth - 1,
    ButtonsBottom - 2, ClientWidth - 2, ButtonsBottom);
  CancelButton.OnClick := @CancelSelection;
  AddControl(CancelButton);

  OpenButton.Bounds := TRect.Create(
    CancelButton.Bounds.Left - ButtonWidth - ButtonGap - 1,
    ButtonsBottom - 2, CancelButton.Bounds.Left - ButtonGap - 2,
    ButtonsBottom);
  OpenButton.OnClick := @AcceptSelection;
  AddControl(OpenButton);

  FExtensionCombo := TTUIComboBox.Create(ATerminal);
  FExtensionCombo.AddItem('tpz');
  FExtensionCombo.AddItem('tpk');
  FExtensionCombo.AddItem('txt');
  FExtensionCombo.AddItem('*');
  FExtensionCombo.OnChange := @ExtensionChanged;
  if SameText(ExtractFileExt(AEditor.FileName), '.tpk') then
    FExtensionCombo.SelectedIndex := 1
  else if SameText(ExtractFileExt(AEditor.FileName), '.txt') then
    FExtensionCombo.SelectedIndex := 2
  else
    FExtensionCombo.SelectedIndex := 0;
  AddControl(FExtensionCombo);

  LayoutDialogControls;
  BuildDirectoryTree;
  RefreshEntries;
  if ASaveDialog then
    FNameBox.SetFocused(True)
  else
    FFileList.SetFocused(True);
end;

procedure TTUIFileDialog.Resize(AWidth, AHeight: Integer);
begin
  inherited Resize(AWidth, AHeight);
  LayoutDialogControls;
end;

procedure TTUIFileDialog.LayoutDialogControls;
var
  ClientWidth, ClientHeight, ButtonsBottom, StatusY, NameBoxTop,
    NameBoxBottom, ListBottom, TreeWidth, ListLeft, ButtonWidth,
    ButtonGap, ExtensionWidth: SizeInt;
begin
  ClientWidth := Max(1, Bounds.Width - 1);
  ClientHeight := Max(1, Bounds.Height - 1);
  ButtonsBottom := ClientHeight - 1;
  StatusY := ButtonsBottom - 2;
  NameBoxBottom := ButtonsBottom - 3;
  NameBoxTop := NameBoxBottom - 2;
  ListBottom := Max(4, NameBoxTop - 1);
  TreeWidth := Min(21, Max(10, ClientWidth div 3));
  ListLeft := TreeWidth + 1;
  FBreadcrumb.Bounds := TRect.Create(0, 0, ClientWidth - 2, 2);
  FDirectoryTree.Bounds := TRect.Create(0, 3, TreeWidth - 1, ListBottom);
  FFileList.Bounds := TRect.Create(ListLeft, 3, ClientWidth - 2, ListBottom);
  FNameLabel.Bounds := TRect.Create(0, NameBoxTop + 1, 12, NameBoxTop + 1);
  ExtensionWidth := Min(8, Max(6, ClientWidth - 15));
  FExtensionCombo.Bounds := TRect.Create(ClientWidth - ExtensionWidth - 2,
    NameBoxTop, ClientWidth - 2, NameBoxBottom);
  FNameBox.Bounds := TRect.Create(13, NameBoxTop,
    FExtensionCombo.Bounds.Left - 2, NameBoxBottom);
  FStatusLabel.Bounds := TRect.Create(0, StatusY, ClientWidth - 2, StatusY);
  ButtonWidth := Max(Length(IfThen(FSaveDialog, TTUIStrings.Dialogs.Save,
    TTUIStrings.Dialogs.Open)), Length(TTUIStrings.Dialogs.Cancel)) + 4;
  ButtonWidth := Max(ButtonWidth, 10);
  ButtonGap := 1;
  FOpenButton.Bounds := TRect.Create(
    (ClientWidth - (ButtonWidth * 2 + ButtonGap)) div 2,
    ButtonsBottom - 1,
    (ClientWidth - (ButtonWidth * 2 + ButtonGap)) div 2 +
      ButtonWidth - 1, ButtonsBottom);
  FCancelButton.Bounds := TRect.Create(FOpenButton.Bounds.Right +
    ButtonGap + 1, ButtonsBottom - 1,
    FOpenButton.Bounds.Right + ButtonGap + ButtonWidth, ButtonsBottom);
  FStatusLabel.Bounds := TRect.Create(FNameBox.Bounds.Left + 1, StatusY,
    ClientWidth - 2, StatusY);
end;

procedure TTUIFileDialog.AddDirectoryNode(ANode: TTUITreeNode;
  const APath: UnicodeString);
var
  Index: SizeInt;
begin
  Index := Length(FDirectories);
  SetLength(FDirectories, Index + 1);
  FDirectories[Index].Node := ANode;
  FDirectories[Index].Path := APath;
  FDirectories[Index].Populated := False;
end;

function TTUIFileDialog.DirectoryNodePath(ANode: TTUITreeNode): UnicodeString;
var
  i: SizeInt;
begin
  Result := '';
  for i := 0 to High(FDirectories) do
    if FDirectories[i].Node = ANode then
      exit(FDirectories[i].Path);
end;

procedure TTUIFileDialog.PopulateDirectoryNode(ANode: TTUITreeNode;
  const APath: UnicodeString);
var
  Search: TSearchRec;
  SearchResult: Integer;
  i: SizeInt;
  Child: TTUITreeNode;
  ChildPath: UnicodeString;
begin
  for i := 0 to High(FDirectories) do
    if FDirectories[i].Node = ANode then begin
      if FDirectories[i].Populated then
        exit;
      FDirectories[i].Populated := True;
      Break;
    end;

  SearchResult := FindFirst(IncludeTrailingPathDelimiter(APath) + '*'{%H-},
    faDirectory, Search);
  if SearchResult <> 0 then
    exit;
  try
    repeat
      if (Search.Name <> '.') and (Search.Name <> '..') and
        ((Search.Attr and faDirectory) <> 0) then begin
        ChildPath := IncludeTrailingPathDelimiter(APath) + Search.Name;
        Child := ANode.Add(Search.Name);
        Child.HasChildren := DirectoryHasChildDirectories(ChildPath);
        AddDirectoryNode(Child, ChildPath);
      end;
    until FindNext(Search) <> 0;
  finally
    SysUtils.FindClose(Search);
  end;
end;

function TTUIFileDialog.DirectoryHasChildDirectories(
  const APath: UnicodeString): Boolean;
var
  Search: TSearchRec;
  SearchResult: Integer;
begin
  Result := False;
  SearchResult := FindFirst(IncludeTrailingPathDelimiter(APath) + '*'{%H-},
    faDirectory, Search);
  if SearchResult <> 0 then
    exit;
  try
    repeat
      if (Search.Name <> '.') and (Search.Name <> '..') and
        ((Search.Attr and faDirectory) <> 0) then begin
        Result := True;
        exit;
      end;
    until FindNext(Search) <> 0;
  finally
    SysUtils.FindClose(Search);
  end;
end;

procedure TTUIFileDialog.DirectoryExpanded(Sender: TObject);
var
  Path: UnicodeString;
begin
  Path := DirectoryNodePath(TTUITreeNode(Sender));
  if Path <> '' then
    PopulateDirectoryNode(TTUITreeNode(Sender), Path);
end;

procedure TTUIFileDialog.BuildDirectoryTree;
var
  RootPath, CurrentPath, RelativePath, Segment, ParentPath: UnicodeString;
  RootNode, CurrentNode: TTUITreeNode;
  DriveMask: LongWord;
  i, SeparatorAt: SizeInt;
begin
  FDirectories := nil;
  CurrentNode := nil;
  RootPath := ExtractFileDrive(FDirectory) + DirectorySeparator;
  if RootPath = DirectorySeparator then
    RootPath := DirectorySeparator;

  {$ifdef Windows}
  DriveMask := GetLogicalDrives;
  for i := 0 to 25 do
    if (DriveMask and (LongWord(1) shl i)) <> 0 then begin
      Segment := UnicodeChar(Ord('A') + i) + ':' + DirectorySeparator;
      RootNode := FDirectoryTree.AddRoot(Segment);
      AddDirectoryNode(RootNode, Segment);
      if SameText(Segment, RootPath) then
        CurrentNode := RootNode;
    end;
  {$else}
  CurrentNode := FDirectoryTree.AddRoot(RootPath);
  AddDirectoryNode(CurrentNode, RootPath);
  {$endif}

  if not Assigned(CurrentNode) then begin
    CurrentNode := FDirectoryTree.AddRoot(RootPath);
    AddDirectoryNode(CurrentNode, RootPath);
  end;

  RelativePath := Copy(FDirectory, Length(RootPath) + 1, MaxInt);
  CurrentPath := RootPath;
  while RelativePath <> '' do begin
    SeparatorAt := Pos(DirectorySeparator, RelativePath);
    if SeparatorAt = 0 then begin
      Segment := RelativePath;
      RelativePath := '';
    end else begin
      Segment := Copy(RelativePath, 1, SeparatorAt - 1);
      Delete(RelativePath, 1, SeparatorAt);
    end;
    if Segment = '' then
      Continue;
    PopulateDirectoryNode(CurrentNode, CurrentPath);
    ParentPath := '';
    for i := 0 to High(CurrentNode.Children) do
      if SameText(CurrentNode.Children[i].Text, Segment) then begin
        CurrentNode := CurrentNode.Children[i];
        ParentPath := DirectoryNodePath(CurrentNode);
        Break;
      end;
    if ParentPath = '' then begin
      CurrentNode := CurrentNode.Add(Segment);
      ParentPath := IncludeTrailingPathDelimiter(CurrentPath) + Segment;
      AddDirectoryNode(CurrentNode, ParentPath);
    end;
    CurrentNode.Expanded := True;
    CurrentPath := ParentPath;
  end;
  FDirectoryTree.SelectNode(CurrentNode);
  PopulateDirectoryNode(CurrentNode, CurrentPath);
end;

procedure TTUIFileDialog.NavigateToDirectory(const APath: UnicodeString);
var
  i: SizeInt;
begin
  FDirectory := ExpandFileName(APath);
  FPendingFileName := '';
  FNameBox.Text := '';
  for i := 0 to High(FDirectories) do
    if SameText(FDirectories[i].Path, FDirectory) then begin
      FDirectoryTree.SelectNode(FDirectories[i].Node);
      PopulateDirectoryNode(FDirectories[i].Node, FDirectory);
      Break;
    end;
  RefreshEntries;
end;

procedure TTUIFileDialog.BreadcrumbNavigate(Sender: TObject;
  const APath: UnicodeString);
begin
  NavigateToDirectory(APath);
end;

procedure TTUIFileDialog.UpdateFileNameFromSelection;
var
  Selected: SizeInt;
begin
  Selected := FFileList.SelectedIndex;
  if (Selected >= 0) and (Selected < Length(FEntries)) and
    not FEntries[Selected].IsDirectory then
    FNameBox.Text := FEntries[Selected].Name;
end;

procedure TTUIFileDialog.ExtensionChanged(Sender: TObject);
begin
  RefreshEntries;
end;

procedure TTUIFileDialog.RefreshEntries;
var
  Search: TSearchRec;
  SearchResult: Integer;
  i, j, SortStart: SizeInt;
  TempEntry: TTUIFileDialogEntry;
  Entry: TTUIFileDialogEntry;
  ExtensionFilter: UnicodeString;
begin
  FBreadcrumb.Path := FDirectory;
  FFileList.Clear;
  SetLength(FEntries, 0);

  if not SameText(ExcludeTrailingPathDelimiter(FDirectory),
    ExcludeTrailingPathDelimiter(ExtractFileDrive(FDirectory) +
      DirectorySeparator)) then begin
    Entry.Name := '..';
    Entry.IsDirectory := True;
    SetLength(FEntries, Length(FEntries) + 1);
    FEntries[High(FEntries)] := Entry;
    FFileList.AddItem('[..]');
  end;

  ExtensionFilter := FExtensionCombo.Items[FExtensionCombo.SelectedIndex];
  SearchResult := FindFirst(IncludeTrailingPathDelimiter(FDirectory) + '*'{%H-},
    faAnyFile, Search);
  if SearchResult <> 0 then begin
    SetStatus(UnicodeFormat(TTUIStrings.Dialogs.CannotListDirectory,
      [FDirectory]));
    exit;
  end;
  try
    repeat
      if (Search.Name <> '.') and (Search.Name <> '..') then begin
        Entry.Name := Search{%H-}.Name;
        Entry.IsDirectory := (Search.Attr and faDirectory) <> 0;
        if not Entry.IsDirectory and (ExtensionFilter <> '*') and
          not SameText(ExtractFileExt(Entry.Name), '.' + ExtensionFilter) then
          Continue;
        SetLength(FEntries, Length(FEntries) + 1);
        FEntries[High(FEntries)] := Entry;
      end;
    until FindNext(Search) <> 0;
  finally
    SysUtils.FindClose(Search);
  end;
  SortStart := 0;
  if (Length(FEntries) > 0) and (FEntries[0].Name = '..') then
    SortStart := 1;
  for i := SortStart to High(FEntries) do
    for j := i + 1 to High(FEntries) do
      if (Ord(FEntries[i].IsDirectory) < Ord(FEntries[j].IsDirectory)) or
        ((FEntries[i].IsDirectory = FEntries[j].IsDirectory) and
          (CompareText(FEntries[i].Name, FEntries[j].Name) > 0)) then begin
        TempEntry := FEntries[i];
        FEntries[i] := FEntries[j];
        FEntries[j] := TempEntry;
      end;
  for i := FFileList.Count to High(FEntries) do
    if FEntries[i].IsDirectory then
      FFileList.AddItem('[' + FEntries[i].Name + ']')
    else
      FFileList.AddItem(FEntries[i].Name);
  FFileList.SelectedIndex := -1;
  SetStatus('');
end;

procedure TTUIFileDialog.SetStatus(const AValue: UnicodeString);
begin
  FStatusLabel.Caption := AValue;
end;

procedure TTUIFileDialog.AcceptSelection(Sender: TObject);
var
  Selected: SizeInt;
  i: SizeInt;
  Candidate: UnicodeString;
  ScriptEditor: TTUIMultiScriptEditor;
  NewEditor: TTUISourceCodeEditor;
  ScriptIndex: SizeInt;
begin
  Selected := FFileList.SelectedIndex;
  if (Selected >= 0) and (Selected < Length(FEntries)) and
    FEntries[Selected].IsDirectory then begin
    NavigateToDirectory(IncludeTrailingPathDelimiter(FDirectory) +
      FEntries[Selected].Name);
    exit;
  end;

  if FSaveDialog then
    Candidate := FNameBox.Text
  else if FNameBox.Text <> '' then
    Candidate := FNameBox.Text
  else if (Selected >= 0) and (Selected < Length(FEntries)) then
    Candidate := FEntries[Selected].Name
  else begin
    SetStatus(TTUIStrings.Dialogs.SelectFile);
    exit;
  end;

  if Candidate = '' then begin
    SetStatus(TTUIStrings.Dialogs.EnterFileName);
    exit;
  end;
  if FSaveDialog and (ExtractFileExt(Candidate) = '') and
    (FExtensionCombo.Items[FExtensionCombo.SelectedIndex] <> '*') then
    Candidate += '.' + FExtensionCombo.Items[FExtensionCombo.SelectedIndex];
  if (ExtractFileDrive(Candidate) <> '') or
    (Candidate[1] = DirectorySeparator) then
    Candidate := ExpandFileName(Candidate)
  else
    Candidate := ExpandFileName(IncludeTrailingPathDelimiter(FDirectory) +
      Candidate);

  try
    if FSaveDialog then begin
      if FileExists(Candidate) and (FPendingFileName <> Candidate) then begin
        FPendingFileName := Candidate;
        SetStatus(TTUIStrings.Dialogs.FileExistsOverwrite);
        exit;
      end;
      FEditor.SaveToFile(Candidate);
    end else begin
      if not FileExists(Candidate) then begin
        SetStatus(UnicodeFormat(TTUIStrings.Dialogs.FileNotFound,
          [Candidate]));
        exit;
      end;
      ScriptEditor := ScriptContainerForMemo(FEditor);
      if Assigned(ScriptEditor) then begin
        ScriptIndex := -1;
        if (FEditor.FileName = '') and not FEditor.Modified and
          (FEditor.Text = '') then
          for i := 0 to ScriptEditor.TabCount - 1 do
            if ScriptEditor.Scripts[i] = FEditor then begin
              ScriptIndex := i;
              Break;
            end;
        if (ScriptIndex >= 0) and (ScriptIndex < ScriptEditor.TabCount) then begin
          FEditor.LoadFromFile(Candidate);
          ScriptEditor.SetTabCaption(ScriptIndex, ExtractFileName(Candidate));
          FEditor.SetFocused(True);
          FPreviousFocus := FEditor;
        end else begin
          NewEditor := ScriptEditor.AddScript(ExtractFileName(Candidate));
          if not Assigned(NewEditor) then
            raise Exception.Create(TopazMessage(tmUnableToOpenFileInANew));
          try
            if FEditor is TTUISourceCodeEditor then begin
              NewEditor.ShowLineNumbers :=
                TTUISourceCodeEditor(FEditor).ShowLineNumbers;
              NewEditor.ShowSyntaxHighlighting :=
                TTUISourceCodeEditor(FEditor).ShowSyntaxHighlighting;
              NewEditor.ShowStatusBar :=
                TTUISourceCodeEditor(FEditor).ShowStatusBar;
            end;
            NewEditor.LoadFromFile(Candidate);
          except
            ScriptEditor.RemoveScript(ScriptEditor.TabCount - 1);
            raise;
          end;
          NewEditor.ClearChildFocus;
          NewEditor.SetFocused(True);
          FPreviousFocus := NewEditor;
        end;
      end else
        FEditor.LoadFromFile(Candidate);
    end;
    Finish;
  except
    on E: Exception do
      SetStatus(E.Message);
  end;
end;

procedure TTUIFileDialog.CancelSelection(Sender: TObject);
begin
  Finish;
end;

procedure TTUIFileDialog.Finish;
begin
  Close;
end;

procedure TTUIFileDialog.Close;
var
  Component: TTUIComponent;
begin
  if Assigned(FExtensionCombo) then
    FExtensionCombo.CloseDropDown;
  inherited Close;
  if FFinished then
    exit;
  FFinished := True;
  Component := FPreviousFocus;
  while Assigned(Component) and not (Component is TTUIWindow) do
    Component := Component.Parent;
  if Assigned(FPreviousFocus) and Assigned(Component) and
    (TTUIWindow(Component) = FTerminal.Screen.Windows.ActiveWindow) then
    FPreviousFocus.SetFocused(True);
end;

function TTUIFileDialog.ProcessEvent(var AEvent: TTUIEvent): Boolean;
var
  PreviousSelection: SizeInt;
  PreviousDirectoryNode: TTUITreeNode;
  ListBounds: TRect;
  ItemIndex: SizeInt;
  LocalPosition: TPoint;
  ClickTime: QWord;
begin
  if AEvent.Kind = teKeyPressed then begin
    if AEvent.Key = #27 then begin
      Finish;
      exit(True);
    end else if AEvent.Key = #13 then begin
      if FTerminal.FocusedControl = FDirectoryTree then
        exit(True);
      if FTerminal.FocusedControl <> FExtensionCombo then begin
        AcceptSelection(Self);
        exit(True);
      end;
    end;
  end;
  PreviousSelection := FFileList.SelectedIndex;
  PreviousDirectoryNode := FDirectoryTree.SelectedNode;
  Result := inherited ProcessEvent(AEvent);
  if AEvent.Kind = teMouseMove then begin
    LocalPosition := TPoint.Create(AEvent.MousePosition.X - Bounds.Left - 1,
      AEvent.MousePosition.Y - Bounds.Top - 1);
    FDirectoryTree.UpdateHoverAt(LocalPosition);
    FFileList.UpdateHoverAt(LocalPosition);
  end;
  if FDirectoryTree.SelectedNode <> PreviousDirectoryNode then begin
    FDirectory := DirectoryNodePath(FDirectoryTree.SelectedNode);
    if FDirectory <> '' then
      NavigateToDirectory(FDirectory);
  end;

  ListBounds := FFileList.Bounds;
  ListBounds.Offset(Bounds.Left + 1, Bounds.Top + 1);
  if (FFileList.SelectedIndex <> PreviousSelection) or
    ((AEvent.Kind = teMouseDown) and
      RectContains(ListBounds, AEvent.MousePosition)) then
    UpdateFileNameFromSelection;

  if (AEvent.Kind = teMouseDown) and (mbLeft in AEvent.MouseButton) then begin
    LocalPosition := TPoint.Create(AEvent.MousePosition.X - Bounds.Left - 1,
      AEvent.MousePosition.Y - Bounds.Top - 1);
    ItemIndex := FFileList.ItemIndexAt(LocalPosition);
    ClickTime := GetTickCount64;
    if (ItemIndex >= 0) and (ItemIndex = FLastClickIndex) and
      (ClickTime - FLastClickTime <= 500) then begin
      FLastClickIndex := -1;
      FLastDoubleClickTime := ClickTime;
      FFileList.SelectedIndex := ItemIndex;
      UpdateFileNameFromSelection;
      AcceptSelection(Self);
      Result := True;
    end else begin
      FLastClickIndex := ItemIndex;
      FLastClickTime := ClickTime;
    end;
  end else if AEvent.Kind = teMouseDblClick then begin
    ClickTime := GetTickCount64;
    FLastClickIndex := -1;
    if (FLastDoubleClickTime = 0) or
      (ClickTime - FLastDoubleClickTime > 500) then begin
      LocalPosition := TPoint.Create(AEvent.MousePosition.X - Bounds.Left - 1,
        AEvent.MousePosition.Y - Bounds.Top - 1);
      ItemIndex := FFileList.ItemIndexAt(LocalPosition);
      if ItemIndex >= 0 then begin
        FLastClickIndex := -1;
        FLastDoubleClickTime := ClickTime;
        FFileList.SelectedIndex := ItemIndex;
        UpdateFileNameFromSelection;
        AcceptSelection(Self);
        Result := True;
      end;
    end;
  end;
end;

{ TTUIScreen }

constructor TTUIScreen.Create(const ATerminal: TTUITerminal);
begin
  inherited Create(ATerminal);

  FPattern := TTUIPixel.Create(' ', [], ATerminal.Theme.ScreenBackground,
    ATerminal.Theme.ScreenBackground);
  FMainMenu := TTUIMainMenu.Create(ATerminal);
  FWindowManager := TTUIWindowManager.Create(ATerminal);
  FPopupMenusManager := TTUIPopupMenusManager.Create(ATerminal);
end;

destructor TTUIScreen.Destroy;
begin
  FPopupMenusManager.Hide;
  FWindowManager.Free;
  FPopupMenusManager.Free;
  FMainMenu.Free;

  inherited Destroy;
end;

procedure TTUIScreen.FitTerminalSize;
var
  NewWidth, NewHeight: Integer;
{$ifdef Windows}
  HOut: THandle;
  Csbi: TConsoleScreenBufferInfo;
{$else}
  Ws: winsize;
{$endif}
begin
  {$ifdef Windows}
  HOut := GetStdHandle(STD_OUTPUT_HANDLE);

  if (HOut = INVALID_HANDLE_VALUE) or not GetConsoleScreenBufferInfo(HOut, Csbi) then
    exit;

  NewWidth  := Csbi.srWindow.Right - Csbi.srWindow.Left + 1;
  NewHeight := Csbi.srWindow.Bottom - Csbi.srWindow.Top + 1;
  {$else}
  if fpIOCtl(StdOutputHandle, TIOCGWINSZ, @Ws) <> 0 then
    exit;

  NewWidth  := Ws.ws_col;
  NewHeight := Ws.ws_row;
  {$endif}

  ApplyTerminalSize(NewWidth, NewHeight);
end;

procedure TTUIScreen.ApplyTerminalSize(AWidth, AHeight: Integer);
begin
  if (AWidth <= 0) or (AHeight <= 0) or
    ((FTerminal.FSurface.Bounds.Width = AWidth) and
    (FTerminal.FSurface.Bounds.Height = AHeight)) then
    exit;

  FTerminal.FSurface.Resize(AWidth, AHeight);
  FTerminal.FNeedsRepaint := True;
  Resize(AWidth, AHeight);
end;

function TTUIScreen.ProcessEvent(var AEvent: TTUIEvent): Boolean;
  function IsMainMenuPopupOpen: Boolean;
  var
    MenuIndex: SizeInt;
  begin
    Result := FPopupMenusManager.CurrentItems = @FMainMenu.FOverflowItems;
    if Result then
      exit;
    for MenuIndex := Low(FMainMenu.FItems.Items) to
      High(FMainMenu.FItems.Items) do
      if FPopupMenusManager.CurrentItems =
        @FMainMenu.FItems.Items[MenuIndex].FSubItems then
        exit(True);
    Result := False;
  end;

begin
  if (AEvent.Kind = teKeyPressed) and
    Assigned(FPopupMenusManager.CurrentItems) then begin
    if FMainMenu.KeyboardEnabled and IsMainMenuPopupOpen and
      ((AEvent.Key = #$F702) or (AEvent.Key = #$F703) or
      (AEvent.Key = TUIKeyF10) or (AEvent.Key = #27)) then begin
      Result := FMainMenu.ProcessEvent(AEvent);
      exit(True);
    end;
    Result := FPopupMenusManager.ProcessEvent(AEvent);
    exit(True);
  end;

  if Assigned(FWindowManager.FindModalWindow) and
    (AEvent.Kind in [teKeyPressed, teMouseDown, teMouseUp, teMouseMove,
      teMouseWheel, teMouseDblClick]) then begin
    if Assigned(FPopupMenusManager.CurrentItems) then begin
      Result := FPopupMenusManager.ProcessEvent(AEvent);
      exit(True);
    end;
    Result := FWindowManager.ProcessEvent(AEvent);
    exit(True);
  end;

  if AEvent.Kind in [teMouseDown, teMouseDblClick] then begin
    if Assigned(FPopupMenusManager.CurrentItems) then begin
      if RectContains(FMainMenu.Bounds, AEvent.MousePosition) then
        Result := FMainMenu.ProcessEvent(AEvent)
      else
        Result := FPopupMenusManager.ProcessEvent(AEvent);
      exit(True);
    end;

    if FMainMenu.Visible and RectContains(FMainMenu.Bounds,
      AEvent.MousePosition) then begin
      Result := FMainMenu.ProcessEvent(AEvent);
      exit(True);
    end;

    Result := FWindowManager.ProcessEvent(AEvent);
    exit;
  end;

  {$B+}
  Result := inherited ProcessEvent(AEvent) or FMainMenu.ProcessEvent(AEvent)
    or FWindowManager.ProcessEvent(AEvent)
    or FPopupMenusManager.ProcessEvent(AEvent);
  {$B-}
end;

procedure TTUIScreen.Paint(constref ASurface: TTUISurface);
begin
  inherited Paint(ASurface);

  ASurface.FillRect(ASurface.ClipRect, FPattern);

  if FMainMenu.Visible then
    FMainMenu.Draw(ASurface);

  FWindowManager.Draw(ASurface);
  FPopupMenusManager.Draw(ASurface);
end;

procedure TTUIScreen.SetPattern(const AValue: TTUIPixel);
begin
  FPattern := AValue;
  Invalidate;
end;

procedure TTUIScreen.Resize(AWidth, AHeight: Integer);
begin
  inherited Resize(AWidth, AHeight);

  FMainMenu.Resize(AWidth, AHeight);
  FWindowManager.Resize(AWidth, AHeight);
  FPopupMenusManager.Resize(AWidth, AHeight);
end;

{ TTUIMenuItem }

function TTUIMenuItem.GetCaption: UnicodeString;
begin
  if Assigned(FAction) then
    Result := FAction.Caption
  else
    Result := FCaption;
end;

function TTUIMenuItem.GetChecked: Boolean;
begin
  if Assigned(FAction) then
    Result := FAction.Checked
  else
    Result := FChecked;
end;

function TTUIMenuItem.GetEnabled: Boolean;
begin
  if Assigned(FAction) then
    Result := FAction.Enabled
  else
    Result := FEnabled;
end;

function TTUIMenuItem.GetOnExecute: TTUIActionExecuteEvent;
begin
  if Assigned(FAction) then
    Result := FAction.OnExecute
  else
    Result := FOnExecute;
end;

function TTUIMenuItem.GetShortcut: TShortCut;
begin
  if Assigned(FAction) then
    Result := FAction.Shortcut
  else
    Result := FShortcut;
end;

function TTUIMenuItem.GetVisible: Boolean;
begin
  if Assigned(FAction) then
    Result := FAction.Visible
  else
    Result := FVisible;
end;

procedure TTUIMenuItem.SetCaption(AValue: UnicodeString);
begin
  if FCaption = AValue then
    exit;

  FCaption := AValue;

  if Assigned(FAction) then
    FAction.Caption := AValue;
end;

procedure TTUIMenuItem.SetChecked(AValue: Boolean);
begin
  if FChecked = AValue then
    exit;

  FChecked := AValue;

  if Assigned(FAction) then
    FAction.Checked := AValue;
end;

procedure TTUIMenuItem.SetEnabled(AValue: Boolean);
begin
  if FEnabled = AValue then
    exit;

  FEnabled := AValue;

  if Assigned(FAction) then
    FAction.Enabled := AValue;
end;

procedure TTUIMenuItem.SetOnExecute(AValue: TTUIActionExecuteEvent);
begin
  if FOnExecute = AValue then
    exit;

  FOnExecute := AValue;

  if Assigned(FAction) then
    FAction.OnExecute := AValue;
end;

procedure TTUIMenuItem.SetShortcut(AValue: TShortCut);
begin
  if FShortcut = AValue then
    exit;

  FShortcut := AValue;

  if Assigned(FAction) then
    FAction.Shortcut := AValue;
end;

procedure TTUIMenuItem.SetVisible(AValue: Boolean);
begin
  if FVisible = AValue then
    exit;

  FVisible := AValue;

  if Assigned(FAction) then
    FAction.Visible := AValue;
end;

constructor TTUIMenuItem.Create(const AParent: TTUIMenuItem; AAction: TTUIAction);
begin
  inherited Create;

  FParent := AParent;
  FUsedCount := 0;

  FAction := AAction;

  FCaption := 'New Item';
  FVisible := True;
  FChecked := False;
  FEnabled := True;
  FShortcut := 0;
  FOnExecute := nil;

  FSubItems.Init;

  FBounds := InvisibleRect;
end;

constructor TTUIMenuItem.CreateSeparator(const AParent: TTUIMenuItem);
begin
  Create(AParent);

  FCaption := '-';
end;

destructor TTUIMenuItem.Destroy;
begin
  FSubItems.Clear;

  inherited Destroy;
end;

constructor TTUIMinimizedWindowMenuItem.Create(AWindow: TTUIWindow);
begin
  inherited Create(nil);
  Window := AWindow;
  Caption := AWindow.Title;
  OnExecute := @RestoreMinimizedWindowMenuItem;
end;

procedure TTUIMenuItem.IncUsage;
begin
  InterlockedIncrement64(FUsedCount);
end;

procedure TTUIMenuItem.DecUsage;
begin
  if InterlockedDecrement64(FUsedCount) <= 0 then
    Free;
end;

function TTUIMenuItem.Execute: Boolean;
begin
  if not Enabled then
    exit(False);
  if Assigned(FAction) and Assigned(FAction.OnExecute) then
    Result := FAction.OnExecute(Self)
  else if Assigned(FOnExecute) then
    Result := FOnExecute(Self)
  else
    Result := False;
end;

{ TTUIMenuItems }

procedure TTUIMenuItems.Init;
begin
  SetLength(Items, 0);
end;

procedure TTUIMenuItems.Add(const AItem: TTUIMenuItem);
begin
  if not Assigned(AItem) then
    exit;

  AItem.IncUsage;
  SetLength(Items, Length(Items) + 1);
  Items[High(Items)] := AItem;
end;

procedure TTUIMenuItems.Remove(const AItem: TTUIMenuItem);
var
  i: SizeInt;
begin
  for i := Low(Items) to High(Items) do
    if Items[i] = AItem then begin
      Delete(i);
      break;
    end;
end;

procedure TTUIMenuItems.Delete(const AIndex: SizeInt);
begin
  if (AIndex < Low(Items)) or (AIndex > High(Items)) then
    exit;

  Items[AIndex].DecUsage;
  System.Delete(Items, AIndex, 1);
end;

procedure TTUIMenuItems.Clear;
var
  i: SizeInt;
begin
  for i := Low(Items) to High(Items) do
    Items[i].DecUsage;

  SetLength(Items, 0);
end;

{ TTUIMenu }

procedure TTUIMainMenu.DrawMenuBar(constref ASurface: TTUISurface);
var
  i, x: SizeInt;
  Px: TTUIPixel;
  r: TRect;
const
  MITextStyle: array[Boolean] of TTUIPixelTextStyles = ([], [ptsBold]);
  MITitleBG: array[Boolean] of Integer = (0, 10);

  function MouseInRect: Boolean;
  begin
    Result := (csHovered in FStates) and r.Contains(FTerminal.FMousePosition);
  end;

  function IsPopupActive: Boolean;
  begin
    if not Assigned(FTerminal.FScreen.PopupMenusManager.CurrentItems) then
      exit(False);

    Result := @FItems.Items[i].FSubItems =
      FTerminal.FScreen.PopupMenusManager.CurrentItems;
  end;

  function ItemBackground(AActive: Boolean): TTUIColor;
  begin
    if AActive then
      Result := FTerminal.Theme.MenuSelectedBackground
    else
      Result := FBackground.AutoLight(MITitleBG[False]);
  end;

  function ItemForeground(AActive: Boolean): TTUIColor;
  begin
    if AActive then
      Result := FTerminal.Theme.MenuSelectedBackground.AutoLight(90)
    else
      Result := FForeground;
  end;

  function ItemLength: SizeInt;
  begin
    Result := Length(FItems.Items[i].Caption) - CountSingleAmpersands(FItems.Items[i].Caption) + 2;
  end;

begin
  Px := TTUIPixel.Create(' ', [], FForeground, FBackground);

  ASurface.FillRect(FBounds, Px);
  x := 1;
  if FTerminal.FScreen.Windows.HasMinimizedWindows then begin
    r := TRect.Create(FBounds.Left, FBounds.Top,
      FBounds.Left + 3, FBounds.Top + 1);
    ASurface.WriteText(' '#$2261' ', r,
      TTUIPixel.Create(#0, MITextStyle[(csHovered in FStates) and
        r.Contains(FTerminal.FMousePosition)],
        ItemForeground((csHovered in FStates) and
          r.Contains(FTerminal.FMousePosition)),
        ItemBackground((csHovered in FStates) and
          r.Contains(FTerminal.FMousePosition))), staCenter, stlCenter);
    x := 4;
  end;

  for i := Low(FItems.Items) to High(FItems.Items) do begin
    if not FItems.Items[i].Visible then
      continue;

    r := TRect.Create(FBounds.Left + x, FBounds.Top, FBounds.Left + x + ItemLength, FBounds.Top + 1);

    if r.Right + 3 > FBounds.Right then begin
      r := TRect.Create(FBounds.Right - 3, FBounds.Top, FBounds.Right, FBounds.Top + 1);
      SetOverflowItems(i);

      ASurface.WriteText(
        TUISpecialSymbols[ssMoreArrow],
        r,
        TTUIPixel.Create(#0,
          MITextStyle[MouseInRect or
            (@FOverflowItems = FTerminal.FScreen.PopupMenusManager.CurrentItems)],
          ItemForeground(@FOverflowItems =
            FTerminal.FScreen.PopupMenusManager.CurrentItems), ItemBackground(
              @FOverflowItems = FTerminal.FScreen.PopupMenusManager.CurrentItems)),
        staCenter, stlCenter
      );

      break;
    end;

    ASurface.WriteText(
      ' ' + FItems.Items[i].Caption + ' ',
      r,
      TTUIPixel.Create(#0, MITextStyle[MouseInRect or IsPopupActive],
        ItemForeground(IsPopupActive), ItemBackground(IsPopupActive)),
      staCenter, stlCenter
    );
    x += 1 + ItemLength;
  end;
end;

constructor TTUIMenu.Create(const ATerminal: TTUITerminal);
begin
  inherited Create(ATerminal);

  FItems.Init;
  FBackground := ATerminal.Theme.MenuBackground;
  FForeground := ATerminal.Theme.MenuForeground;
end;

function TTUIMenu.ItemsPointer: PTUIMenuItems;
begin
  Result := @FItems;
end;

procedure TTUIMenu.AddItem(const AItem: TTUIMenuItem);
begin
  FItems.Add(AItem);
end;

procedure TTUIMenu.ClearItems;
begin
  FItems.Clear;
end;

destructor TTUIMenu.Destroy;
begin
  FItems.Clear;

  inherited Destroy;
end;

{ TTUIPopupMenu }

procedure TTUIPopupMenu.Paint(constref ASurface: TTUISurface);
begin
  inherited Paint(ASurface);


end;

{ TTUIMainMenu }

function TTUIMainMenu.FindMenuItem(const APt: TPoint; out AItemRect: TRect
  ): SizeInt;
var
  i, x: SizeInt;
  r: TRect;

  function ItemLength: SizeInt;
  begin
    Result := Length(FItems.Items[i].Caption) -
      CountSingleAmpersands(FItems.Items[i].Caption) + 2;
  end;

begin
  Result := -1;
  x := 1;
  if FTerminal.FScreen.Windows.HasMinimizedWindows then
    x := 4;

  for i := Low(FItems.Items) to High(FItems.Items) do begin
    if not FItems.Items[i].Visible or (FItems.Items[i].Caption = '-') then
      continue;

    r := TRect.Create(FBounds.Left + x, FBounds.Top,
      FBounds.Left + x + ItemLength, FBounds.Top + 1);

    if r.Right + 3 > FBounds.Right then begin
      r := TRect.Create(FBounds.Right - 2, FBounds.Top, FBounds.Right, FBounds.Top + 1);

      if RectContains(r, APt) then begin
        AItemRect := r;
        exit(-2);
      end;

      break;
    end;

    if RectContains(r, APt) then begin
      AItemRect := r;
      exit(i);
    end;

    x += 1 + ItemLength;

    if APt.X < r.Right then
      break;
  end;
end;

constructor TTUIMainMenu.Create(const ATerminal: TTUITerminal);
begin
  inherited Create(ATerminal);

  FActiveMenuItem := -1;
  FHoveredMenuItem := -1;
  FKeyboardEnabled := True;
  FBounds := TRect.Empty;
end;

procedure TTUIMainMenu.Paint(constref ASurface: TTUISurface);
begin
  inherited Paint(ASurface);

  DrawMenuBar(ASurface);
end;

procedure TTUIMainMenu.KeyPress(AKey: UnicodeChar; AShiftState: TShiftState);
var
  i, MenuIndex: SizeInt;
  PopupOpen: Boolean;

  function HasMnemonic(const ACaption: UnicodeString): Boolean;
  var
    CaptionIndex: SizeInt;
  begin
    CaptionIndex := 1;
    while CaptionIndex <= Length(ACaption) do begin
      if ACaption[CaptionIndex] <> '&' then begin
        Inc(CaptionIndex);
        continue;
      end;

      if (CaptionIndex < Length(ACaption)) and
        (ACaption[CaptionIndex + 1] = '&') then begin
        Inc(CaptionIndex, 2);
        continue;
      end;

      if (CaptionIndex < Length(ACaption)) and
        UnicodeSameText(ACaption[CaptionIndex + 1], AKey) then
        exit(True);
      Inc(CaptionIndex, 2);
    end;
    Result := False;
  end;

  function IsMenuPopupOpen: Boolean;
  var
    MenuIndex: SizeInt;
  begin
    Result := FTerminal.FScreen.PopupMenusManager.CurrentItems =
      @FOverflowItems;
    if Result then
      exit;
    for MenuIndex := Low(FItems.Items) to High(FItems.Items) do
      if FTerminal.FScreen.PopupMenusManager.CurrentItems =
        @FItems.Items[MenuIndex].FSubItems then
        exit(True);
    Result := False;
  end;

  procedure OpenMenu(AIndex: SizeInt);
  var
    MenuIndex, MenuX, MenuItemLength: SizeInt;
    MenuRect: TRect;
  begin
    MenuX := 1;
    if FTerminal.FScreen.Windows.HasMinimizedWindows then
      MenuX := 4;

    for MenuIndex := Low(FItems.Items) to High(FItems.Items) do begin
      if not FItems.Items[MenuIndex].Visible then
        continue;
      MenuItemLength := Length(FItems.Items[MenuIndex].Caption) -
        CountSingleAmpersands(FItems.Items[MenuIndex].Caption) + 2;
      MenuRect := TRect.Create(FBounds.Left + MenuX, FBounds.Top,
        FBounds.Left + MenuX + MenuItemLength, FBounds.Top + 1);
      if MenuRect.Right + 3 > FBounds.Right then begin
        SetOverflowItems(AIndex);
        FActiveMenuItem := AIndex;
        MenuRect := TRect.Create(FBounds.Right - 3, FBounds.Top,
          FBounds.Right, FBounds.Top + 1);
        FTerminal.FScreen.PopupMenusManager.Popup(MenuRect.Left,
          MenuRect.Bottom, @FOverflowItems);
        Refresh;
        exit;
      end;
      if MenuIndex = AIndex then begin
        FActiveMenuItem := MenuIndex;
        FTerminal.FScreen.PopupMenusManager.Popup(MenuRect.Left,
          MenuRect.Bottom, @FItems.Items[MenuIndex].FSubItems);
        Refresh;
        exit;
      end;
      Inc(MenuX, 1 + MenuItemLength);
    end;
  end;

begin
  inherited KeyPress(AKey, AShiftState);
  if not FKeyboardEnabled then
    exit;

  PopupOpen := IsMenuPopupOpen;
  if PopupOpen and (AKey = #27) then begin
    FTerminal.FScreen.PopupMenusManager.Hide;
    FActiveMenuItem := -1;
    Refresh;
    exit;
  end;
  if PopupOpen and (Length(FItems.Items) > 0) and
    ((AKey = #$F702) or (AKey = #$F703)) then begin
    for i := 1 to Length(FItems.Items) do begin
      if AKey = #$F702 then
        MenuIndex := (FActiveMenuItem + i) mod Length(FItems.Items)
      else
        MenuIndex := (FActiveMenuItem - i + Length(FItems.Items) * 2) mod
          Length(FItems.Items);
      if FItems.Items[MenuIndex].Visible and FItems.Items[MenuIndex].Enabled
        and (Length(FItems.Items[MenuIndex].FSubItems.Items) > 0) then begin
        OpenMenu(MenuIndex);
        exit;
      end;
    end;
  end;
  if (AKey = TUIKeyF10) and (AShiftState = []) then begin
    if PopupOpen then begin
      FTerminal.FScreen.PopupMenusManager.Hide;
      FActiveMenuItem := -1;
      Refresh;
      exit;
    end;
    for i := Low(FItems.Items) to High(FItems.Items) do
      if FItems.Items[i].Visible and FItems.Items[i].Enabled and
        (FItems.Items[i].Caption <> '-') and
        (Length(FItems.Items[i].FSubItems.Items) > 0) then begin
        OpenMenu(i);
        exit;
      end;
    exit;
  end;

  if (ssAlt in AShiftState) and not (ssCtrl in AShiftState) then
    for i := Low(FItems.Items) to High(FItems.Items) do
      if FItems.Items[i].Visible and FItems.Items[i].Enabled and
        (Length(FItems.Items[i].FSubItems.Items) > 0) and
        HasMnemonic(FItems.Items[i].Caption) then begin
        OpenMenu(i);
        exit;
      end;
end;

procedure TTUIMainMenu.MouseDown(AMousePosition: TPoint;
  AMouseButton: TTUITerminalMouseButtons; AMouseWheel: TTUITerminalMouseWheels);
var
  NewItemID: SizeInt;
  ItemR: TRect;
begin
  inherited MouseDown(AMousePosition, AMouseButton, AMouseWheel);

  if (mbLeft in AMouseButton) and
    FTerminal.FScreen.Windows.HasMinimizedWindows and
    RectContains(TRect.Create(FBounds.Left + 1, FBounds.Top,
      FBounds.Left + 3, FBounds.Top + 1), AMousePosition) then begin
    FTerminal.FScreen.Windows.ShowMinimizedWindowsPopup;
    exit;
  end;

  NewItemID := FindMenuItem(AMousePosition, ItemR);

  if NewItemID = -2 then begin
    FTerminal.FScreen.PopupMenusManager.Popup(ItemR.Left, ItemR.Bottom,
      @FOverflowItems);
  end else if NewItemID > -1 then begin
    if @FItems.Items[NewItemID].FSubItems <> FTerminal.FScreen.PopupMenusManager.CurrentItems then
      FTerminal.FScreen.PopupMenusManager.Hide;

    FActiveMenuItem := NewItemID;

    if Length(FItems.Items[NewItemID].FSubItems.Items) > 0 then
      FTerminal.FScreen.PopupMenusManager.Popup(ItemR.Left, ItemR.Bottom, @FItems.Items[NewItemID].FSubItems);
  end else
    FTerminal.FScreen.PopupMenusManager.Hide;
end;

procedure TTUIMainMenu.MouseMove(AMousePosition: TPoint;
  AMouseButton: TTUITerminalMouseButtons; AMouseWheel: TTUITerminalMouseWheels);
var
  NewHoveredMenuItem: SizeInt;
  ItemRect: TRect;
begin
  inherited MouseMove(AMousePosition, AMouseButton, AMouseWheel);

  NewHoveredMenuItem := FindMenuItem(AMousePosition, ItemRect);
  if NewHoveredMenuItem <> FHoveredMenuItem then begin
    FHoveredMenuItem := NewHoveredMenuItem;
    Refresh;
  end;
end;

procedure TTUIMainMenu.Resize(AWidth, AHeight: Integer);
begin
  inherited Resize(AWidth, AHeight);

  Bounds := TRect.Create(0, 0, AWidth, 0);
end;

procedure TTUIMainMenu.SetOverflowItems(AStartIndex: SizeInt);
var
  i, ItemCount, ItemIndex: SizeInt;
begin
  ItemCount := 0;
  for i := AStartIndex to High(FItems.Items) do
    if FItems.Items[i].Visible then
      Inc(ItemCount);

  SetLength(FOverflowItems.Items, ItemCount);
  ItemIndex := 0;
  for i := AStartIndex to High(FItems.Items) do
    if FItems.Items[i].Visible then begin
      FOverflowItems.Items[ItemIndex] := FItems.Items[i];
      Inc(ItemIndex);
    end;
end;

{ TTUIPopupMenusManager }

procedure TTUIPopupMenusManager.RecalculateAll;
begin
  RecalculateFormBounds;
  RecalculateItemsBounds;
end;

procedure TTUIPopupMenusManager.RecalculateFormBounds;
var
  i, VisibleCount, MaxVisibleRows: SizeInt;
  MaxItemWidth: SizeInt = 0;
begin
  VisibleCount := 0;
  for i := Low(FCurrentItems^.Items) to High(FCurrentItems^.Items) do begin
    if not FCurrentItems^.Items[i].Visible then
      continue;

    Inc(VisibleCount);
    MaxItemWidth := Max(MaxItemWidth,
      Length(FCurrentItems^.Items[i].Caption +
        ShortcutAsText(FCurrentItems^.Items[i].Shortcut)) +
        Ord(Length(FCurrentItems^.Items[i].FSubItems.Items) > 0));
  end;

  FBounds.Width := Min(MaxItemWidth + 6,
    Max(1, FTerminal.FSurface.Bounds.Width - 2));
  MaxVisibleRows := Max(1,
    (FTerminal.FSurface.Bounds.Height * 2 div 3) - 2);
  FBounds.Height := Min(VisibleCount, MaxVisibleRows) + 1;
  FScrollPosition := EnsureRange(FScrollPosition, 0,
    Max(0, VisibleCount - (FBounds.Height - 1)));
end;

procedure TTUIPopupMenusManager.RecalculateItemsBounds;
var
  i: SizeInt;
begin
  FVisibleItemsCount := 0;

  for i := Low(FCurrentItems^.Items) to High(FCurrentItems^.Items) do begin
    if not FCurrentItems^.Items[i].Visible then
      FCurrentItems^.Items[i].FBounds := InvisibleRect
    else begin
      FCurrentItems^.Items[i].FBounds := TRect.Create(
        FBounds.Left + 1,
        FBounds.Top + 1 + FVisibleItemsCount - FScrollPosition,
        FBounds.Right - 1,
        FBounds.Top + 1 + FVisibleItemsCount - FScrollPosition
      );
      Inc(FVisibleItemsCount);
    end;
  end;
end;

function TTUIPopupMenusManager.CaptureLevel: TTUIPopupMenuLevel;
begin
  Result.Items := FCurrentItems;
  Result.Parent := FCurrentParent;
  Result.Bounds := FBounds;
  Result.HighlightedItem := FHighlightedItem;
  Result.ScrollPosition := FScrollPosition;
  Result.VisibleItemsCount := FVisibleItemsCount;
end;

procedure TTUIPopupMenusManager.RestoreLevel(
  const ALevel: TTUIPopupMenuLevel);
begin
  FCurrentItems := ALevel.Items;
  FCurrentParent := ALevel.Parent;
  FBounds := ALevel.Bounds;
  FHighlightedItem := ALevel.HighlightedItem;
  FScrollPosition := ALevel.ScrollPosition;
  FVisibleItemsCount := ALevel.VisibleItemsCount;
end;

procedure TTUIPopupMenusManager.ActivateLevel(ALevel: SizeInt);
begin
  if (ALevel < 0) or (ALevel >= Length(FLevels)) then
    exit;

  RestoreLevel(FLevels[ALevel]);
  SetLength(FLevels, ALevel);
end;

function TTUIPopupMenusManager.FindLevelAt(const APosition: TPoint;
  out AItemID: SizeInt): SizeInt;
var
  i: SizeInt;
  ActiveLevel: TTUIPopupMenuLevel;
begin
  AItemID := GetItemAt(APosition);
  if AItemID >= 0 then
    exit(Length(FLevels));

  ActiveLevel := CaptureLevel;
  for i := High(FLevels) downto 0 do begin
    RestoreLevel(FLevels[i]);
    AItemID := GetItemAt(APosition);
    if AItemID >= 0 then begin
      RestoreLevel(ActiveLevel);
      exit(i);
    end;
  end;

  RestoreLevel(ActiveLevel);
  Result := -1;
end;

function TTUIPopupMenusManager.HighlightItem(AID: SizeInt): Boolean;
begin
  if (AID < 0) or not Assigned(FCurrentItems) or (AID >= Length(FCurrentItems^.Items)) or (FCurrentItems^.Items[AID].Caption = '-') then
    exit(False);

  Result := True;

  if FHighlightedItem = AID then
    exit;

  if FCurrentItems^.Items[AID].FBounds.Top < FBounds.Top + 1 then begin
    Dec(FScrollPosition, FBounds.Top + 1 -
      FCurrentItems^.Items[AID].FBounds.Top);
    RecalculateItemsBounds;
  end else if FCurrentItems^.Items[AID].FBounds.Top >= FBounds.Bottom then begin
    Inc(FScrollPosition, FCurrentItems^.Items[AID].FBounds.Top -
      (FBounds.Bottom - 1));
    RecalculateItemsBounds;
  end;

  FHighlightedItem := AID;
  Refresh;
end;

procedure TTUIPopupMenusManager.SelectItem(AID: SizeInt);
var
  Item: TTUIMenuItem;
begin
  if not Assigned(FCurrentItems) or (AID < 0) or
    (AID >= Length(FCurrentItems^.Items)) then
    exit;

  if (AID <> FHighlightedItem) and not HighlightItem(AID) then
    exit;

  if not FCurrentItems^.Items[AID].Enabled then
    exit;

  Item := FCurrentItems^.Items[AID];
  if Length(Item.FSubItems.Items) > 0 then begin
    OpenSubmenu(AID);
    exit;
  end;

  Hide;
  Item.Execute;
end;

constructor TTUIPopupMenusManager.Create(const ATerminal: TTUITerminal);
begin
  inherited Create(ATerminal);

  FBounds := InvisibleRect;
  FCurrentItems := nil;
  SetLength(FLevels, 0);
  FForeground := ATerminal.Theme.MenuForeground;
  FBackground := ATerminal.Theme.MenuBackground;

  HandlesExternalEvents := True;
end;

procedure TTUIPopupMenusManager.OpenPopup(AX, AY: SizeInt;
  const AItems: PTUIMenuItems; AParent: TTUIMenuItem);
var
  ItemIndex: SizeInt;
  ScreenWidth, ScreenHeight: SizeInt;
begin
  if not Assigned(AItems) then
    exit;

  if not Assigned(AParent) then
    SetLength(FLevels, 0);

  FCurrentItems := AItems;
  FCurrentParent := AParent;
  FScrollPosition := 0;
  FHighlightedItem := -1;
  FVisibleItemsCount := 0;
  FBounds := TRect.Create(AX, AY, AX, AY);

  RecalculateAll;

  for ItemIndex := Low(FCurrentItems^.Items) to High(FCurrentItems^.Items) do
    if FCurrentItems^.Items[ItemIndex].Visible and
      (FCurrentItems^.Items[ItemIndex].Caption <> '-') then begin
      FHighlightedItem := ItemIndex;
      break;
    end;

  ScreenWidth := FTerminal.FSurface.Bounds.Width;
  ScreenHeight := FTerminal.FSurface.Bounds.Height;

  if FBounds.Right >= ScreenWidth then
    FBounds.Offset(ScreenWidth - FBounds.Right - 1, 0);
  if FBounds.Left < 0 then
    FBounds.Offset(-FBounds.Left, 0);
  if FBounds.Bottom >= ScreenHeight then
    FBounds.Offset(0, ScreenHeight - FBounds.Bottom - 1);
  if FBounds.Top < 0 then
    FBounds.Offset(0, -FBounds.Top);

  RecalculateItemsBounds;
  Invalidate;
end;

procedure TTUIPopupMenusManager.OpenSubmenu(AID: SizeInt);
var
  Item: TTUIMenuItem;
  ParentBounds: TRect;
  ParentRight, LeftOfParent: SizeInt;
begin
  if not Assigned(FCurrentItems) or (AID < 0) or
    (AID >= Length(FCurrentItems^.Items)) then
    exit;

  Item := FCurrentItems^.Items[AID];
  if not Item.Enabled or (Length(Item.FSubItems.Items) = 0) then
    exit;

  if FCurrentParent = Item then
    exit;

  ParentBounds := Item.FBounds;
  ParentRight := FBounds.Right;
  LeftOfParent := ParentBounds.Left - 1;
  SetLength(FLevels, Length(FLevels) + 1);
  FLevels[High(FLevels)] := CaptureLevel;

  OpenPopup(ParentRight + 1, ParentBounds.Top, @Item.FSubItems, Item);
  if (FBounds.Left <= ParentRight) and (LeftOfParent - FBounds.Width >= 0) then begin
    FBounds.Offset(LeftOfParent - FBounds.Width - FBounds.Left, 0);
    RecalculateItemsBounds;
  end;
end;

procedure TTUIPopupMenusManager.Paint(constref ASurface: TTUISurface);
var
  i: SizeInt;
  ActiveLevel: TTUIPopupMenuLevel;
begin
  if not Assigned(FCurrentItems) then
    exit;

  ActiveLevel := CaptureLevel;
  for i := 0 to High(FLevels) do begin
    RestoreLevel(FLevels[i]);
    PaintCurrentPane(ASurface);
  end;
  RestoreLevel(ActiveLevel);
  PaintCurrentPane(ASurface);
end;

procedure TTUIPopupMenusManager.PaintCurrentPane(
  constref ASurface: TTUISurface);
var
  i: SizeInt;
  px: TTUIPixel;
  CapRec, ShcRec: TRect;
  ShcTxt: UnicodeString;
begin
  if not Assigned(FCurrentItems) then
    exit;

  px := TTUIPixel.Create(' ', [], FForeground.AutoLight(10), FBackground);

  ASurface.Rectangle(FBounds, px, px, ltDouble);
  ASurface.Shadow(FBounds, FBackground.AutoLight(20));

  if FScrollPosition > 0 then begin
    px.Code := TUISpecialSymbols[ssMenuMoreLine];
    ASurface.Line(TPoint.Create(FBounds.Left + 2, FBounds.Top), TPoint.Create(FBounds.Right - 2, FBounds.Top), px);
    px.Code := ' ';
  end;

  if FScrollPosition + (FBounds.Height - 1) < FVisibleItemsCount then begin
    px.Code := TUISpecialSymbols[ssMenuMoreLine];
    ASurface.Line(TPoint.Create(FBounds.Left + 2, FBounds.Bottom), TPoint.Create(FBounds.Right - 2, FBounds.Bottom), px);
    px.Code := ' ';
  end;

  for i := Low(FCurrentItems^.Items) to High(FCurrentItems^.Items) do begin
    if not FCurrentItems^.Items[i].Visible then
      continue;

    CapRec := FCurrentItems^.Items[i].FBounds;
    px.Background := FBackground;
    px.Foreground := FForeground;

    if (CapRec.Top > FBounds.Bottom - 1) or (CapRec.Bottom <= FBounds.Top) then
      continue;

    if FCurrentItems^.Items[i].Caption = '-' then begin
      px.Code := TUILineCodes[ltSingle, lpTop];
      ASurface.Line(CapRec.TopLeft, TPoint.Create(CapRec.Right, CapRec.Top), px);
      px.Code := TUISpecialSymbols[ssMenuSeparatorLeft];
      ASurface.UpdatePixel(CapRec.Left - 1, CapRec.Top, px);
      px.Code := TUISpecialSymbols[ssMenuSeparatorRight];
      ASurface.UpdatePixel(CapRec.Right + 1, CapRec.Top, px);
      px.Code := ' ';

      continue;
    end;

    if FHighlightedItem = i then begin
      px.Background := FTerminal.Theme.MenuSelectedBackground;
      px.Foreground :=
        FTerminal.Theme.MenuSelectedBackground.AutoLight(90);

      ASurface.FillRect(FCurrentItems^.Items[i].FBounds, px);
    end else if not FCurrentItems^.Items[i].Enabled then
      px.Foreground := FBackground.AutoLight(45);

    if FCurrentItems^.Items[i].Shortcut > 0 then begin
      ShcTxt := ShortcutAsText(FCurrentItems^.Items[i].Shortcut);
      CapRec.Left += 2;
      ShcRec := CapRec;
      CapRec.Right -= 1 + Length(ShcTxt);
      ShcRec.Left := CapRec.Right + 1;
      ShcRec.Right := ShcRec.Left + Length(ShcTxt);
      ShcRec.Height := ShcRec.Height + 1;
    end else begin
      ShcTxt := '';
      CapRec.Left += 2;
    end;

    CapRec.Height := CapRec.Height + 1;
    ASurface.WriteText(FCurrentItems^.Items[i].Caption, CapRec, px, staLeft, stlCenter);

    if FCurrentItems^.Items[i].Shortcut > 0 then begin
      px.TextStyles += [ptsItalic];
      if FHighlightedItem <> i then
        px.Foreground := px.Background.AutoLight(60);
      ASurface.WriteText(ShcTxt, ShcRec, px, staRight, stlCenter);
      px.TextStyles -= [ptsItalic];
    end;

    if Length(FCurrentItems^.Items[i].FSubItems.Items) > 0 then begin
      px.Code := TUISpecialSymbols[ssArrowRight];
      ASurface.UpdatePixel(FCurrentItems^.Items[i].FBounds.Right - 1,
        FCurrentItems^.Items[i].FBounds.Top, px);
      px.Code := ' ';
    end;
  end;
end;

procedure TTUIPopupMenusManager.KeyPress(AKey: UnicodeChar; AShiftState: TShiftState);

  function FindItemAbove: SizeInt;
  begin
    Result := FHighlightedItem - 1;

    while (Result >= 0) and ((FCurrentItems^.Items[Result].Caption = '-') or not FCurrentItems^.Items[Result].Visible) do
      Dec(Result);
  end;

  function FindItemBelow: SizeInt;
  begin
    Result := FHighlightedItem + 1;

    while (Result < Length(FCurrentItems^.Items)) and ((FCurrentItems^.Items[Result].Caption = '-') or not FCurrentItems^.Items[Result].Visible) do
      Inc(Result);
  end;

begin
  inherited KeyPress(AKey, AShiftState);

  if not Assigned(FCurrentItems) then
    exit;

  if AKey in [#10, #13] then
    SelectItem(FHighlightedItem)
  else if AKey = #$F700 then
    HighlightItem(FindItemAbove)
  else if AKey = #$F701 then
    HighlightItem(FindItemBelow)
  else if AKey = #$F702 then
    OpenSubmenu(FHighlightedItem)
  else if (AKey = #$F703) and (Length(FLevels) > 0) then begin
    ActivateLevel(High(FLevels));
    Refresh;
  end;
end;

procedure TTUIPopupMenusManager.MouseDown(AMousePosition: TPoint;
  AMouseButton: TTUITerminalMouseButtons; AMouseWheel: TTUITerminalMouseWheels);
var
  ItemID, Level: SizeInt;
begin
  inherited MouseDown(AMousePosition, AMouseButton, AMouseWheel);

  if not Assigned(FCurrentItems) then
    exit;

  if RectContains(FBounds, AMousePosition) and
    (AMousePosition.Y = FBounds.Top) and (FScrollPosition > 0) then begin
    ScrollUp;
    exit;
  end;
  if RectContains(FBounds, AMousePosition) and
    (AMousePosition.Y = FBounds.Bottom) and
    (FScrollPosition < Max(0, FVisibleItemsCount - (FBounds.Height - 1))) then begin
    ScrollDown;
    exit;
  end;

  Level := FindLevelAt(AMousePosition, ItemID);
  if Level < 0 then begin
    if not RectContains(FTerminal.FScreen.MainMenu.Bounds, AMousePosition) then
      Hide;
    exit;
  end;

  if Level < Length(FLevels) then
    ActivateLevel(Level);
  SelectItem(ItemID);
end;

procedure TTUIPopupMenusManager.MouseMove(AMousePosition: TPoint;
  AMouseButton: TTUITerminalMouseButtons; AMouseWheel: TTUITerminalMouseWheels);
var
  ID, Level: SizeInt;
  Item: TTUIMenuItem;
begin
  inherited MouseMove(AMousePosition, AMouseButton, AMouseWheel);

  if not Assigned(FCurrentItems) then
    exit;

  Level := FindLevelAt(AMousePosition, ID);
  if Level < 0 then
    exit;

  if Level < Length(FLevels) then begin
    Item := FLevels[Level].Items^.Items[ID];
    if (Level < High(FLevels)) and (FLevels[Level + 1].Parent = Item) then
      exit;
    if (Level = High(FLevels)) and (FCurrentParent = Item) then
      exit;
  end;

  if Level < Length(FLevels) then
    ActivateLevel(Level);

  if (ID >= 0) and (ID <> FHighlightedItem) then
    HighlightItem(ID);

  if (ID >= 0) and
    (Length(FCurrentItems^.Items[ID].FSubItems.Items) > 0) then
    OpenSubmenu(ID);
end;

procedure TTUIPopupMenusManager.MouseWheel(AMousePosition: TPoint;
  AMouseButton: TTUITerminalMouseButtons; AMouseWheel: TTUITerminalMouseWheels);
begin
  inherited MouseWheel(AMousePosition, AMouseButton, AMouseWheel);

  if not Assigned(FCurrentItems) or ([mwUp, mwDown] * AMouseWheel = []) then
    exit;

  if (mwUp in AMouseWheel) then
    ScrollUp
  else if (mwDown in AMouseWheel) then
    ScrollDown;
end;

procedure TTUIPopupMenusManager.Resize(AWidth, AHeight: Integer);
begin
  inherited Resize(AWidth, AHeight);

  Hide;
end;

procedure TTUIPopupMenusManager.Popup(AX, AY: SizeInt; const AItems: PTUIMenuItems);
begin
  OpenPopup(AX, AY, AItems, nil);
end;

procedure TTUIPopupMenusManager.Hide;
begin
  if not Assigned(FCurrentItems) then
    exit;

  FCurrentItems := nil;
  FCurrentParent := nil;
  FBounds := InvisibleRect;
  SetLength(FLevels, 0);
  Invalidate;
end;

procedure TTUIPopupMenusManager.ScrollUp;
begin
  if FScrollPosition <= 0 then
    exit;

  Dec(FScrollPosition);
  RecalculateItemsBounds;
  Invalidate;
end;

procedure TTUIPopupMenusManager.ScrollDown;
begin
  if FScrollPosition >=
    Max(0, FVisibleItemsCount - (FBounds.Height - 1)) then
    exit;

  Inc(FScrollPosition);
  RecalculateItemsBounds;
  Invalidate;
end;

function TTUIPopupMenusManager.GetItemAt(APosition: TPoint): SizeInt;
var
  i: SizeInt;
begin
  Result := -1;

  if not Assigned(FCurrentItems) then
    exit;

  for i := Low(FCurrentItems^.Items) to High(FCurrentItems^.Items) do begin
    if (FCurrentItems^.Items[i].FBounds.Top > FBounds.Bottom - 1) or
      (FCurrentItems^.Items[i].FBounds.Bottom <= FBounds.Top) then
        continue;

    if RectContains(FCurrentItems^.Items[i].FBounds, APosition) then
      exit(i);
  end;
end;

{ TTUIRawMode }

procedure TTUIRawMode.SetEnabled(AValue: Boolean);
begin
  if AValue = ModeEnabled then
    exit;

  if AValue then
    Enable
  else
    Disable;
end;

procedure TTUIRawMode.Enable;
var
{$ifdef Windows}
  HIn, HOut: THandle;
{$else}
  NewTerm: termios;
{$endif}
begin
  {$ifdef Windows}
  HIn  := GetStdHandle(STD_INPUT_HANDLE);
  HOut := GetStdHandle(STD_OUTPUT_HANDLE);

  InCodePage := GetConsoleCP;
  if not SetConsoleCP(CP_UTF8) then
    RaiseLastOSError;
  GetConsoleMode(HIn, InMode);
  GetConsoleMode(HOut, OutMode);

  SetConsoleMode(HIn, ENABLE_EXTENDED_FLAGS or ENABLE_VIRTUAL_TERMINAL_INPUT or
    ENABLE_WINDOW_INPUT);
  SetConsoleMode(HOut, OutMode or ENABLE_VIRTUAL_TERMINAL_PROCESSING or DISABLE_NEWLINE_AUTO_RETURN);
  {$else}
  TcGetAttr(StdInputHandle, OldTermios);

  NewTerm := OldTermios;
  NewTerm.c_lflag := NewTerm.c_lflag and not (ICANON or ECHO);
  NewTerm.c_iflag := NewTerm.c_iflag and not (IXON or ICRNL);
  NewTerm.c_oflag := NewTerm.c_oflag and not (OPOST);
  NewTerm.c_cc[VMIN]  := 0;
  NewTerm.c_cc[VTIME] := 0;

  TcSetAttr(StdInputHandle, TCSANOW, NewTerm);
  {$endif}

  Write(AEC_ALTERNATE_BUFFER_ON + AEC_EVENTS);

  ModeEnabled := True;
end;

procedure TTUIRawMode.Disable;
{$ifdef Windows}
var
  HIn, HOut: THandle;
{$endif}
begin
  if not ModeEnabled then
    exit;

  {$ifdef Windows}
  HIn := GetStdHandle(STD_INPUT_HANDLE);
  HOut := GetStdHandle(STD_OUTPUT_HANDLE);

  SetConsoleMode(HIn, InMode);
  SetConsoleMode(HOut, OutMode);
  if not SetConsoleCP(InCodePage) then
    RaiseLastOSError;
  {$else}
  TcSetAttr(StdInputHandle, TCSANOW, OldTermios);
  {$endif}

  Write(AEC_EVENTS_NONE + AEC_ALTERNATE_BUFFER_OFF + AEC_RESET_CURSOR + AEC_RESET);

  ModeEnabled := False;
end;

procedure TTUIRawMode.Init;
begin
  ModeEnabled := False;
end;

{ TTUITerminal }

procedure TTUITerminal.SetCursorPosition(AValue: TPoint);
begin
  if (FCursorPosition = AValue) or not FSurface.Bounds.Contains(AValue) then
    exit;

  FCursorPosition := AValue;
  UpdateCursor;
end;

procedure TTUITerminal.SetMousePosition(AValue: TPoint);
begin
  if FMousePosition = AValue then
    exit;

  FMousePosition := AValue;
end;

procedure TTUITerminal.SetTheme(const AValue: TTUITheme);
begin
  FTheme := AValue;
  FAccent := AValue.Accent;

  if Assigned(FScreen) then begin
    FScreen.FPattern := TTUIPixel.Create(' ', [], AValue.ScreenBackground,
      AValue.ScreenBackground);
    FScreen.FMainMenu.FBackground := AValue.MenuBackground;
    FScreen.FMainMenu.FForeground := AValue.MenuForeground;
    FScreen.FPopupMenusManager.FBackground := AValue.MenuBackground;
    FScreen.FPopupMenusManager.FForeground := AValue.MenuForeground;
    FScreen.Invalidate;
  end;
end;

procedure TTUITerminal.Update;
var
  i: Integer;
  C: UnicodeChar;
  Event: TTUIEvent;
  Btn: Integer;

  procedure ResetCSI; inline;
  begin
    FInputCSIParams[0] := 0;
    FInputCSIParams[1] := 0;
    FInputCSIParams[2] := 0;
    FInputCSIParams[3] := 0;
    FInputCSIParamCount := 0;
    FInputCSIKeySubParam := 0;
    FInputCSIShiftedKey := 0;
  end;

  function GetCSIShiftState(AParamIndex: Integer): TShiftState;
  var
    Modifier: Integer;
  begin
    Result := [];
    if (FInputCSIParamCount = 0) or (AParamIndex < 0) or
      (AParamIndex > FInputCSIParamCount) then
      exit;
    Modifier := FInputCSIParams[AParamIndex] - 1;
    if (Modifier and 1) <> 0 then
      Include(Result, ssShift);
    if (Modifier and 2) <> 0 then
      Include(Result, ssAlt);
    if (Modifier and 4) <> 0 then
      Include(Result, ssCtrl);
  end;

begin
  for i := 0 to High(FBuffer) do begin
    C := FBuffer[i];
    if C = #0 then
      break;

    case FInputParseState of
      tipsNormal:
        case C of
          #27: begin
            FInputParseState := tipsEscape;
            ResetCSI;
          end;
          #13, #9, #8:
            begin
              Event.Kind := teKeyPressed;
              Event.Key := C;
              Event.ShiftState := [];
              PushEvent(Event);
            end;
        else
          begin
            Event.Kind := teKeyPressed;
            Event.Key := C;
            Event.ShiftState := [];
            PushEvent(Event);
          end;
        end;
      tipsEscape:
        begin
          if C = '[' then begin
            FInputParseState := tipsCSI;
            ResetCSI;
          end else begin
            Event.Kind := teKeyPressed;
            Event.Key := C;
            Event.ShiftState := [ssAlt];
            PushEvent(Event);
            FInputParseState := tipsNormal;
          end;
        end;
      tipsCSI:
        begin
          if C = '<' then begin
            ResetCSI;
            continue;
          end;

          if C = ':' then begin
            if (FInputCSIParamCount = 0) and
              (FInputCSIKeySubParam < 2) then
              Inc(FInputCSIKeySubParam);
            continue;
          end;

          if (C >= '0') and (C <= '9') then begin
            if (FInputCSIParamCount = 0) and
              (FInputCSIKeySubParam = 1) then
              FInputCSIShiftedKey := FInputCSIShiftedKey * 10 +
                (Ord(C) - 48)
            else if FInputCSIKeySubParam <> 2 then
              FInputCSIParams[FInputCSIParamCount] :=
                FInputCSIParams[FInputCSIParamCount] * 10 + (Ord(C) - 48);
            continue;
          end;

          if C = ';' then begin
            if FInputCSIParamCount < 2 then
              Inc(FInputCSIParamCount);
            FInputCSIKeySubParam := 0;
            continue;
          end;

          if (C >= #32) and (C <= #63) then
            continue;

          case C of
            'A', 'B', 'C', 'D':
              begin
                Event.Kind := teKeyPressed;
                Event.ShiftState := GetCSIShiftState(FInputCSIParamCount);

                case C of
                  'A': Event.Key := #$F700;
                  'B': Event.Key := #$F701;
                  'C': Event.Key := #$F702;
                  'D': Event.Key := #$F703;
                end;

                PushEvent(Event);
              end;
            'H', 'F':
              begin
                Event.Kind := teKeyPressed;
                Event.ShiftState := GetCSIShiftState(FInputCSIParamCount);
                if C = 'H' then
                  Event.Key := TUIKeyHome
                else
                  Event.Key := TUIKeyEnd;
                PushEvent(Event);
              end;
            'Z':
              begin
                Event.Kind := teKeyPressed;
                Event.Key := #9;
                Event.ShiftState := [ssShift];
                PushEvent(Event);
              end;
            '~':
              begin
                Event.Kind := teKeyPressed;
                Event.ShiftState := GetCSIShiftState(FInputCSIParamCount);

                if (FInputCSIParams[0] = 27) and
                  (FInputCSIParamCount >= 2) then begin
                  if (FInputCSIParams[2] >= 32) and
                    (FInputCSIParams[2] <= $FFFF) then begin
                    Event.Key := UnicodeChar(FInputCSIParams[2]);
                    Event.ShiftState := GetCSIShiftState(1);
                    PushEvent(Event);
                  end;
                end else begin
                  case FInputCSIParams[0] of
                    1, 7: Event.Key := TUIKeyHome;
                    4, 8: Event.Key := TUIKeyEnd;
                    2: Event.Key := #45;
                    3: Event.Key := TUIKeyDelete;
                    21: Event.Key := TUIKeyF10;
                    5: Event.Key := #33;
                    6: Event.Key := #34;
                    11..20, 22..24:
                      Event.Key := Chr(112 + (FInputCSIParams[0] - 11));
                  end;

                  PushEvent(Event);
                end;
              end;
            'u':
              if (FInputCSIParams[0] >= 32) and
                (FInputCSIParams[0] <= $FFFF) then begin
                Event.Kind := teKeyPressed;
                if (FInputCSIShiftedKey >= 32) and
                  (FInputCSIShiftedKey <= $FFFF) and
                  (ssShift in GetCSIShiftState(1)) then
                  Event.Key := UnicodeChar(FInputCSIShiftedKey)
                else
                  Event.Key := UnicodeChar(FInputCSIParams[0]);
                Event.ShiftState := GetCSIShiftState(1);
                PushEvent(Event);
              end;
            'M', 'm':
              begin
                Btn := FInputCSIParams[0];

                Event.MousePosition.X := FInputCSIParams[1] - 1;
                Event.MousePosition.Y := FInputCSIParams[2] - 1;

                Event.MouseButton := [];
                Event.MouseWheel := [];

                if (Btn and 64) <> 0 then begin
                  Event.Kind := teMouseWheel;

                  if (Btn and 1) = 0 then
                    Include(Event.MouseWheel, mwUp)
                  else
                    Include(Event.MouseWheel, mwDown);
                end else begin
                  if (Btn and 32) <> 0 then
                    Event.Kind := teMouseMove
                  else if C = 'M' then begin
                    Event.Kind := teMouseDown;
                    CursorPosition := Event.MousePosition;
                  end else
                    Event.Kind := teMouseUp;

                  case (Btn and 3) of
                    0: Include(Event.MouseButton, mbLeft);
                    1: Include(Event.MouseButton, mbMiddle);
                    2: Include(Event.MouseButton, mbRight);
                    3: Include(Event.MouseButton, mbExtra1);
                  end;

                  MousePosition := Event.MousePosition;
                end;

                PushEvent(Event);
              end;
            't':
              if FInputCSIParams[0] = 8 then
                FScreen.ApplyTerminalSize(FInputCSIParams[2],
                  FInputCSIParams[1]);
          end;
          if (C >= #$40) and (C <= #$7E) then
            FInputParseState := tipsNormal;
        end;
    end;
  end;

  if FInputParseState = tipsEscape then begin
    Event.Kind := teKeyPressed;
    Event.Key := #27;
    Event.ShiftState := [];
    PushEvent(Event);
    FInputParseState := tipsNormal;
  end;
end;

procedure TTUITerminal.UpdateCursor;
begin
  ConsoleWrite(UnicodeFormat(CSI + '%d;%dH', [FCursorPosition.Y + 1, FCursorPosition.X + 1]));
end;

procedure TTUITerminal.PushEvent(const AEvent: TTUIEvent);
var
  Next, Previous: Integer;
begin
  if (AEvent.Kind = teMouseMove) and (FQueueHead <> FQueueTail) then begin
    Previous := (FQueueHead + EventQueueSize - 1) mod EventQueueSize;
    if FQueue[Previous].Kind = teMouseMove then begin
      FQueue[Previous] := AEvent;
      exit;
    end;
  end;

  Next := (FQueueHead + 1) mod EventQueueSize;
  if Next = FQueueTail then
    exit;

  FQueue[FQueueHead] := AEvent;
  FQueueHead := Next;
end;

function TTUITerminal.PopEvent(out AEvent: TTUIEvent): Boolean;
begin
  if FQueueTail = FQueueHead then
    exit(False);

  AEvent := FQueue[FQueueTail];
  FQueueTail := (FQueueTail + 1) mod EventQueueSize;
  Result := True;
end;

constructor TTUITerminal.Create;
begin
  inherited Create;

  Stop;

  FTheme := TUIThemeLight;
  FAccent := FTheme.Accent;
  FSurface := TTUISurface.Create;
  FActions := TTUIActionList.Create(Self);
  FFocusedControl := nil;
  FClipboard := '';
  FInputParseState := tipsNormal;
  FInputCSIParams[0] := 0;
  FInputCSIParams[1] := 0;
  FInputCSIParams[2] := 0;
  FInputCSIParams[3] := 0;
  FInputCSIParamCount := 0;
  FInputCSIKeySubParam := 0;
  FInputCSIShiftedKey := 0;
  FScreen := TTUIScreen.Create(Self);
  FRawMode.Init;

  FCursorPosition := TPoint.Zero;

  FQueueHead := 0;
  FQueueTail := 0;
end;

destructor TTUITerminal.Destroy;
begin
  Stop;

  FScreen.Free;
  FActions.Free;
  FSurface.Free;

  inherited Destroy;
end;

procedure TTUITerminal.Render;
begin
  FNeedsRepaint := False;
  FScreen.Draw(FSurface);
  Present;
end;

procedure TTUITerminal.Start;
var
  Event: TTUIEvent;
{$ifdef Windows}
  InputHandle: THandle;
  InputRecord: TInputRecord;
  EventsRead: DWORD;
{$endif}
begin
  FRunning := True;
  FNeedsRepaint := True;

  FRawMode.Enabled := True;
  try
    {$ifdef Windows}
    InputHandle := GetStdHandle(STD_INPUT_HANDLE);
    {$endif}
    while FRunning do begin
      FScreen.FitTerminalSize;

      while PopEvent(Event) do
        if not ((Event.Kind = teKeyPressed) and
          DispatchActionShortcut(Event)) then
          FScreen.ProcessEvent(Event);

      if Assigned(FOnIdle) then
        FOnIdle(Self);

      if FNeedsRepaint then
        Render;

      {$ifdef Windows}
      if WaitForSingleObject(InputHandle, 10) = WAIT_OBJECT_0 then begin
        EventsRead := 0;
        if PeekConsoleInput(InputHandle, InputRecord, 1, EventsRead) and
          (EventsRead > 0) and
          (InputRecord.EventType = WINDOW_BUFFER_SIZE_EVENT) then begin
          EventsRead := 0;
          if not ReadConsoleInput(InputHandle, InputRecord, 1, EventsRead) then
            RaiseLastOSError;
          if EventsRead > 0 then
            FScreen.FitTerminalSize;
        end else if ConsoleReadBuffer(FBuffer) then
          Update;
      end;
      {$else}
      if ConsoleReadBuffer(FBuffer) then
        Update
      else
        Sleep(10);
      {$endif}

      while PopEvent(Event) do
        if not ((Event.Kind = teKeyPressed) and
          DispatchActionShortcut(Event)) then
          FScreen.ProcessEvent(Event);

      if FNeedsRepaint then
        Render;
    end;
  finally
    FRawMode.Enabled := False;
  end;
end;

procedure TTUITerminal.Stop;
begin
  FRunning := False;
end;

procedure TTUITerminal.BeginSession;
begin
  FRunning := True;
  FRawMode.Enabled := True;
  FQueueHead := 0;
  FQueueTail := 0;
  FScreen.FitTerminalSize;
  ConsoleWrite(AEC_RESET);
  ConsoleWrite(CSI + '2J');
  FSurface.Clear;
end;

procedure TTUITerminal.EndSession;
begin
  if not FRunning then
    exit;
  FRunning := False;
  ConsoleWrite(AEC_RESET);
  ConsoleWrite(AEC_SHOW_CURSOR);
  ConsoleWrite(CSI + '2J');
  ConsoleWrite(CSI + '1;1H');
  FRawMode.Enabled := False;
end;

function TTUITerminal.WaitEvent(ATimeoutMs: Integer; out AEvent: TTUIEvent): Boolean;
var
  Waited, OldWidth, OldHeight: Integer;
{$ifdef Windows}
  InputHandle: THandle;
  InputRecord: TInputRecord;
  EventsRead: DWORD;
{$endif}
begin
  Waited := 0;
  AEvent.Kind := teNone;
  {$ifdef Windows}
  InputHandle := GetStdHandle(STD_INPUT_HANDLE);
  {$endif}
  repeat
    OldWidth := FSurface.Bounds.Width;
    OldHeight := FSurface.Bounds.Height;
    FScreen.FitTerminalSize;
    if (OldWidth <> FSurface.Bounds.Width) or (OldHeight <> FSurface.Bounds.Height) then begin
      AEvent.Kind := teResized;
      AEvent.Width := FSurface.Bounds.Width;
      AEvent.Height := FSurface.Bounds.Height;
      exit(True);
    end;
    if PopEvent(AEvent) then
      exit(True);
    {$ifdef Windows}
    if WaitForSingleObject(InputHandle, 10) = WAIT_OBJECT_0 then begin
      EventsRead := 0;
      if PeekConsoleInput(InputHandle, InputRecord, 1, EventsRead) and
        (EventsRead > 0) and
        (InputRecord.EventType = WINDOW_BUFFER_SIZE_EVENT) then begin
        EventsRead := 0;
        ReadConsoleInput(InputHandle, InputRecord, 1, EventsRead);
      end else if ConsoleReadBuffer(FBuffer) then
        Update;
    end;
    {$else}
    if ConsoleReadBuffer(FBuffer) then
      Update
    else
      Sleep(10);
    {$endif}
    if PopEvent(AEvent) then
      exit(True);
    Inc(Waited, 10);
  until (ATimeoutMs >= 0) and (Waited >= ATimeoutMs);
  Result := False;
end;

procedure TTUITerminal.Present;
begin
  ConsoleWrite(CSI + '?2026h');
  try
    ConsoleWrite(AEC_HIDE_CURSOR);
    FSurface.Flush;
    ConsoleWrite(AEC_RESET);
    UpdateCursor;
    ConsoleWrite(AEC_SHOW_CURSOR);
  finally
    ConsoleWrite(CSI + '?2026l');
  end;
end;

procedure TTUITerminal.SetClipboard(const AValue: UnicodeString);
begin
  if FClipboard = AValue then
    exit;

  FClipboard := AValue;
  FNeedsRepaint := True;
end;

function TTUITerminal.DispatchActionShortcut(
  const AEvent: TTUIEvent): Boolean;
var
  Key: Word;
  ShiftState: TShiftState;
  Shortcut: TShortCut;
  i: SizeInt;
  Action: TTUIAction;
begin
  Result := False;
  if Assigned(FScreen.Windows.FindModalWindow) then
    exit;
  Key := Ord(AEvent.Key);
  ShiftState := AEvent.ShiftState;

  if (Key > 0) and (Key <= 26) and
    not (Key in [8, 9, 10, 13]) then begin
    Key := Ord('A') + Key - 1;
    Include(ShiftState, ssCtrl);
  end;

  Shortcut := KeyToShortcut(Key, ShiftState);
  if Shortcut = 0 then
    exit;

  for i := 0 to FActions.FList.Count - 1 do begin
    Action := FActions.FList[i];

    if Action.Shortcut <> Shortcut then
      continue;

    if Action.Visible and Action.Enabled and Assigned(Action.OnExecute) then begin
      Action.OnExecute(Action);
      exit(True);
    end;
  end;
end;

end.
