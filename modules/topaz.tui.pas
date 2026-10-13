{
  Author: Marcin S. (Matek0611)
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: BSD-3-Clause (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)

  Topaz Text-Based User Interface
}

unit Topaz.TUI;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}
{$modeswitch typehelpers}

interface

uses
  Classes, SysUtils, Types, Math, fgl,
  {$if defined(UNIX)}BaseUnix, termio,
  {$elseif defined(Windows)}Windows,
  {$endif}
  Topaz.NativesAPI;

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
      ATextLayout: TTUISurfaceTextLayout = stlTop; AUseEllipsis: Boolean = True);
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

  TTUIControlClickEvent = procedure(Sender: TObject) of object;
  TTUIStringArray = array of UnicodeString;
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
    property Focused: Boolean read FFocused;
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

  { TTUIButton }

  TTUIButton = class(TTUIControl)
  private
    FCaption: UnicodeString;
    procedure SetCaption(const AValue: UnicodeString);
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
    FCaretX, FCaretY: SizeInt;
    FScrollOffset: SizeInt;
    FSelectionX, FSelectionY: SizeInt;
    FSelectionActive, FSelectingMouse: Boolean;
    FFileName: UnicodeString;
    FModified: Boolean;

    function GetLine(AIndex: SizeInt): UnicodeString;
    procedure SetLine(AIndex: SizeInt; const AValue: UnicodeString);
    function GetLineCount: SizeInt;
    function GetSelectedText: UnicodeString;
    function GetText: UnicodeString;
    procedure SetText(const AValue: UnicodeString);
    procedure SetFileName(const AValue: UnicodeString);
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
    property SelectedText: UnicodeString read GetSelectedText;
    property Text: UnicodeString read GetText write SetText;
    property FileName: UnicodeString read FFileName write SetFileName;
    property Modified: Boolean read FModified;
  end;

  TTUIMultiLineTextBox = TTUIMemo;

  { TTUISourceCodeEditor }

  TTUISourceCodeEditor = class(TTUIMemo)
  private
    FShowLineNumbers: Boolean;
    FHorizontalOffset: SizeInt;
    FHorizontalScrollBarDragOffset: SizeInt;
    FDraggingVerticalScrollBar: Boolean;
    FDraggingHorizontalScrollBar: Boolean;

    procedure SetShowLineNumbers(AValue: Boolean);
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

    property ShowLineNumbers: Boolean read FShowLineNumbers write SetShowLineNumbers;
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
    FSelectedIndex: SizeInt;
    FScrollOffset: SizeInt;

    function GetItem(AIndex: SizeInt): UnicodeString;
    function GetCount: SizeInt;
    procedure SetSelectedIndex(AValue: SizeInt);
  protected
    procedure HandleKey(AKey: UnicodeChar; AShiftState: TShiftState); override;
    function IsHandledKey(AKey: UnicodeChar): Boolean; override;
  public
    constructor Create(const ATerminal: TTUITerminal); reintroduce;

    function ProcessEvent(var AEvent: TTUIEvent): Boolean; override;
    procedure Paint(constref ASurface: TTUISurface); override;
    procedure AddItem(const AItem: UnicodeString);
    procedure Clear;

    property Items[AIndex: SizeInt]: UnicodeString read GetItem; default;
    property Count: SizeInt read GetCount;
    property SelectedIndex: SizeInt read FSelectedIndex write SetSelectedIndex;
  end;

  { TTUITreeNode }

  TTUITreeNode = class
  private
    FText: UnicodeString;
    FExpanded: Boolean;
    FChildren: TTUITreeNodes;
    FOnChange: TNotifyEvent;

    procedure SetText(const AValue: UnicodeString);
    procedure SetExpanded(AValue: Boolean);
  public
    constructor Create(const AText: UnicodeString);
    destructor Destroy; override;

    function Add(const AText: UnicodeString): TTUITreeNode;

    property Text: UnicodeString read FText write SetText;
    property Expanded: Boolean read FExpanded write SetExpanded;
    property Children: TTUITreeNodes read FChildren;
  end;

  { TTUITreeView }

  TTUITreeView = class(TTUIControl)
  private
    FRoots: array of TTUITreeNode;
    FSelectedNode: TTUITreeNode;
    FScrollOffset: SizeInt;

    procedure DrawNode(constref ASurface: TTUISurface; ANode: TTUITreeNode;
      ADepth: SizeInt; var ARow: SizeInt);
    procedure FindVisibleNode(ANode: TTUITreeNode; var ARow: SizeInt;
      ATargetRow: SizeInt; var AFound: TTUITreeNode);
    procedure FindNodeRow(ANode: TTUITreeNode; var ARow: SizeInt;
      ATarget: TTUITreeNode; var AFoundRow: SizeInt);
    function CountVisibleNodes(ANode: TTUITreeNode): SizeInt;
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
    property SelectedNode: TTUITreeNode read FSelectedNode;
  end;

  { TTUIComboBox }

  TTUIComboBox = class(TTUIControl)
  private
    FItems: TTUIStringArray;
    FSelectedIndex: SizeInt;
    FExpanded: Boolean;
    FDropOffset: SizeInt;

    function GetItem(AIndex: SizeInt): UnicodeString;
    function GetCount: SizeInt;
    procedure SetSelectedIndex(AValue: SizeInt);
  protected
    procedure Activate; override;
    procedure HandleKey(AKey: UnicodeChar; AShiftState: TShiftState); override;
    function IsHandledKey(AKey: UnicodeChar): Boolean; override;
  public
    constructor Create(const ATerminal: TTUITerminal); reintroduce;

    function ProcessEvent(var AEvent: TTUIEvent): Boolean; override;
    procedure Paint(constref ASurface: TTUISurface); override;
    procedure AddItem(const AItem: UnicodeString);

    property Items[AIndex: SizeInt]: UnicodeString read GetItem; default;
    property Count: SizeInt read GetCount;
    property SelectedIndex: SizeInt read FSelectedIndex write SetSelectedIndex;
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
    property GroupIndex: Integer read FGroupIndex write FGroupIndex;
  end;

  { TTUIToolBar }

  TTUIToolBar = class(TTUIControl)
  public
    constructor Create(const ATerminal: TTUITerminal); reintroduce;
    destructor Destroy; override;

    function AddButton(const ACaption: UnicodeString;
      AOnClick: TTUIControlClickEvent = nil): TTUIButton;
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
    FClosable: Boolean;
    FClosed: Boolean;
    FRestoreBounds: TRect;
    FManager: TTUIWindowManager;
    FClientSurface: TTUISurface;

    procedure SetTitle(const AValue: UnicodeString);
    procedure SetMinimized(AValue: Boolean);
    procedure SetMaximized(AValue: Boolean);
    procedure SetCentered(AValue: Boolean);
    procedure UpdateTitleButtonHover(const APosition: TPoint);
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
    property Closable: Boolean read FClosable write FClosable;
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
    procedure RemoveDockWindow(ANode: TTUIDockNode; AWindow: TTUIWindow);
    function FindDockSplitter(ANode: TTUIDockNode;
      const APosition: TPoint): TTUIDockNode;
    procedure SetActive(AWindow: TTUIWindow);
    procedure BeginDrag(AWindow: TTUIWindow; const APosition: TPoint);
  public
    constructor Create(const ATerminal: TTUITerminal); override;
    destructor Destroy; override;

    function Add(AWindow: TTUIWindow): TTUIWindow;
    procedure Remove(AWindow: TTUIWindow);
    { Dock splits the target's tile; DockToScreen splits the full work area. }
    procedure Dock(AWindow, ATarget: TTUIWindow; ASide: TTUIDockSide;
      ARatio: Double = 0.5);
    procedure DockToScreen(AWindow: TTUIWindow; ASide: TTUIDockSide;
      ARatio: Double = 0.5);
    procedure Undock(AWindow: TTUIWindow);
    procedure Maximize(AWindow: TTUIWindow);
    procedure Restore(AWindow: TTUIWindow);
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
  protected
    function FindMenuItem(const APt: TPoint; out AItemRect: TRect): SizeInt;
    procedure SetOverflowItems(AStartIndex: SizeInt);
    procedure DrawMenuBar(constref ASurface: TTUISurface);
  public
    constructor Create(const ATerminal: TTUITerminal); override;

    procedure Paint(constref ASurface: TTUISurface); override;
    procedure MouseDown(AMousePosition: TPoint;
      AMouseButton: TTUITerminalMouseButtons;
      AMouseWheel: TTUITerminalMouseWheels); override;
    procedure MouseMove(AMousePosition: TPoint;
      AMouseButton: TTUITerminalMouseButtons;
      AMouseWheel: TTUITerminalMouseWheels); override;
    procedure Resize(AWidth, AHeight: Integer); override;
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
    FClipboard: UnicodeString;
    FBuffer: array[0..63] of UnicodeChar;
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

    property Running: Boolean read FRunning;
    property Screen: TTUIScreen read FScreen;
    property CursorPosition: TPoint read FCursorPosition write SetCursorPosition;
    property MousePosition: TPoint read FMousePosition write SetMousePosition;
    property Accent: TTUIColor read FAccent write FAccent;
    property Theme: TTUITheme read FTheme write SetTheme;
    property Actions: TTUIActionList read FActions;
    property FocusedControl: TTUIControl read FFocusedControl;
    property Clipboard: UnicodeString read FClipboard write SetClipboard;
  end;

  TTUIFileDialogEntry = record
    Name: UnicodeString;
    IsDirectory: Boolean;
  end;
  TTUIFileDialogEntries = array of TTUIFileDialogEntry;

  { TTUIFileDialog }

  TTUIFileDialog = class(TTUIWindow)
  private
    FEditor: TTUIMemo;
    FPreviousFocus: TTUIControl;
    FSaveDialog: Boolean;
    FFinished: Boolean;
    FDirectory: UnicodeString;
    FEntries: TTUIFileDialogEntries;
    FPathLabel: TTUILabel;
    FFileList: TTUIListView;
    FNameBox: TTUITextBox;
    FStatusLabel: TTUILabel;
    FPendingFileName: UnicodeString;
    procedure RefreshEntries;
    procedure AcceptSelection(Sender: TObject);
    procedure CancelSelection(Sender: TObject);
    procedure SetStatus(const AValue: UnicodeString);
    procedure Finish;
  public
    constructor Create(ATerminal: TTUITerminal; AEditor: TTUIMemo;
      ASaveDialog: Boolean); reintroduce;
    function ProcessEvent(var AEvent: TTUIEvent): Boolean; override;
    procedure Close; override;
  end;

function TUIThemeLight: TTUITheme;
function TUIThemeDark: TTUITheme;

implementation

uses
  Topaz.SourceUtils, Topaz.Lexer;

const
  InvisibleRect: TRect = (Left: -1; Top: -1; Right: -1; Bottom: -1);

function RectContains(ARect: TRect; APoint: TPoint): Boolean;
begin
  Result := (APoint.X >= ARect.Left) and (APoint.Y >= ARect.Top) and
    (APoint.X <= ARect.Right) and (APoint.Y <= ARect.Bottom);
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
var
  Factor: Double;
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

function TUIThemeLight: TTUITheme;
begin
  Result.ScreenBackground := TTUIColor.Create(250, 250, 250);
  Result.WindowBackground := TTUIColor.Create(bcWhite);
  Result.WindowBorder := TTUIColor.Create(bcGray);
  Result.WindowShadow := TTUIColor.Create(170, 170, 170);
  Result.WindowForeground := TTUIColor.Create(bcBlack);
  Result.ActiveTitleBackground := TTUIColor.Create(160, 160, 160);
  Result.InactiveTitleBackground := TTUIColor.Create(225, 225, 225);
  Result.TitleForeground := TTUIColor.Create(bcBlack);
  Result.CloseButtonBackground := TTUIColor.Create(bcRed);
  Result.ScrollbarTrack := TTUIColor.Create(bcSilver);
  Result.ScrollbarThumb := TTUIColor.Create(bcGray);
  Result.MenuBackground := TTUIColor.Create(238, 238, 238);
  Result.MenuForeground := TTUIColor.Create(20, 20, 20);
  Result.MenuSelectedBackground := TTUIColor.Create(160, 160, 160);
  Result.MenuDisabledForeground := TTUIColor.Create(130, 130, 130);
  Result.Accent := TTUIColor.Create(255, 124, 0);
  Result.SyntaxKeyword := TTUIColor.Create(0, 70, 160);
  Result.SyntaxString := TTUIColor.Create(160, 70, 0);
  Result.SyntaxNumber := TTUIColor.Create(120, 40, 150);
  Result.SyntaxComment := TTUIColor.Create(0, 120, 60);
  Result.LineNumberForeground := TTUIColor.Create(120, 120, 120);
end;

function TUIThemeDark: TTUITheme;
begin
  Result.ScreenBackground := TTUIColor.Create(21, 20, 26);
  Result.WindowBackground := TTUIColor.Create(30, 30, 30);
  Result.WindowBorder := TTUIColor.Create(bcGray);
  Result.WindowShadow := TTUIColor.Create(0, 0, 0);
  Result.WindowForeground := TTUIColor.Create(bcWhite);
  Result.ActiveTitleBackground := TTUIColor.Create(70, 70, 78);
  Result.InactiveTitleBackground := TTUIColor.Create(45, 45, 50);
  Result.TitleForeground := TTUIColor.Create(bcWhite);
  Result.CloseButtonBackground := TTUIColor.Create(bcRed);
  Result.ScrollbarTrack := TTUIColor.Create(45, 45, 50);
  Result.ScrollbarThumb := TTUIColor.Create(bcGray);
  Result.MenuBackground := TTUIColor.Create(45, 45, 50);
  Result.MenuForeground := TTUIColor.Create(235, 235, 235);
  Result.MenuSelectedBackground := TTUIColor.Create(70, 70, 78);
  Result.MenuDisabledForeground := TTUIColor.Create(120, 120, 120);
  Result.Accent := TTUIColor.Create(255, 124, 0);
  Result.SyntaxKeyword := TTUIColor.Create(86, 156, 214);
  Result.SyntaxString := TTUIColor.Create(206, 145, 120);
  Result.SyntaxNumber := TTUIColor.Create(181, 206, 168);
  Result.SyntaxComment := TTUIColor.Create(106, 153, 85);
  Result.LineNumberForeground := TTUIColor.Create(110, 110, 110);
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
  ATextLayout: TTUISurfaceTextLayout; AUseEllipsis: Boolean);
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
      if AText[Idx] = '&' then begin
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
      if AText[TextIndex] = '&' then begin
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

function TTUIComponent.ProcessEvent(var AEvent: TTUIEvent): Boolean;
var
  i: SizeInt;
begin
  Result := False;

  for i := Low(FChildren) to High(FChildren) do
    if FChildren[i].ProcessEvent(AEvent) then
      exit;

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
begin
  if FFocused = AValue then begin
    if AValue then
      FTerminal.FFocusedControl := Self;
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
  for i := 0 to High(Children) do
    if Children[i].ProcessEvent(AEvent) then
      exit(True);
  Result := False;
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
  Invalidate;
end;

procedure TTUIButton.Paint(constref ASurface: TTUISurface);
var
  FG, BG: TTUIColor;
  Pixel: TTUIPixel;
  TextBounds: TRect;
begin
  FG := FTerminal.Theme.WindowForeground;
  BG := FTerminal.Theme.WindowBackground;
  if not Enabled then
    FG := FG.Darker(35)
  else if (csHovered in States) or Focused then begin
    BG := FTerminal.Theme.Accent;
    FG := FTerminal.Theme.WindowBackground;
  end;
  DrawFrame(ASurface, BG, FG);
  TextBounds := Bounds;
  Inc(TextBounds.Left);
  Dec(TextBounds.Right);
  Pixel := TTUIPixel.Create(' ', [], FG, BG);
  ASurface.WriteText(FCaption, TextBounds, Pixel, staCenter, stlCenter);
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
  FCaret := Min(FCaret, Length(FText));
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
  Result := (AKey = #8) or (AKey = #13) or (AKey = #35) or
    (AKey = #36) or (AKey = #46) or (AKey = #127) or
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
    (AKey = #35) or (AKey = #36);
  if IsNavigation then begin
    if (ssShift in AShiftState) and not FSelectionActive then begin
      FSelectionStart := FCaret;
      FSelectionActive := True;
    end else if not (ssShift in AShiftState) then begin
      if HasSelection then begin
        StartAt := Min(FSelectionStart, FCaret);
        EndAt := Max(FSelectionStart, FCaret);
        if (AKey = #$F703) or (AKey = #36) then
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
      #35: FCaret := Length(FText);
      #36: FCaret := 0;
    end;
    Invalidate;
    Exit;
  end;

  ReplacedSelection := HasSelection and
    ((AKey = #8) or (AKey = #46) or (AKey = #127) or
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
    #46:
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
  FSelectionX := 0;
  FSelectionY := 0;
  FSelectionActive := False;
  FSelectingMouse := False;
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
  FModified := True;
  ClearSelection;
  FCaretX := 0;
  FCaretY := 0;
  FScrollOffset := 0;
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
    (AKey = #46) or (AKey = #127) or (AKey = #$F700) or (AKey = #$F701) or
    (AKey = #$F702) or (AKey = #$F703) or (AKey = #35) or (AKey = #36) or
    (Ord(AKey) >= 32);
end;

procedure TTUIMemo.HandleKey(AKey: UnicodeChar; AShiftState: TShiftState);
var
  Line, NextLine: UnicodeString;
  i, VisibleRows, StartX, StartY, EndX, EndY: SizeInt;
  IsNavigation, ReplacedSelection: Boolean;
begin
  ReplacedSelection := False;
  if AKey = #1 then begin
    FSelectionX := 0;
    FSelectionY := 0;
    FCaretY := High(FLines);
    FCaretX := Length(FLines[FCaretY]);
    FSelectionActive := True;
  end else begin
    IsNavigation := (AKey = #$F700) or (AKey = #$F701) or
      (AKey = #$F702) or (AKey = #$F703) or (AKey = #35) or
      (AKey = #36);
    if IsNavigation and HasSelection and not (ssShift in AShiftState) then begin
      if (AKey = #$F703) or (AKey = #36) then begin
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
      end else if (AKey = #$F702) or (AKey = #35) then begin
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
      else if FCaretY >= FScrollOffset + Max(1, Bounds.Height - 2) then
        FScrollOffset := FCaretY - Max(1, Bounds.Height - 2) + 1;
      FScrollOffset := Min(FScrollOffset,
        Max(0, Length(FLines) - Max(1, Bounds.Height - 2)));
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
        ((AKey in [#8, #10, #13, #127]) or (Ord(AKey) >= 32)) then begin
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
        Dec(FCaretY);
        FModified := True;
      end;
    #46:
      if not ReplacedSelection then
        if FCaretX < Length(Line) then begin
          Delete(Line, FCaretX + 1, 1);
          FLines[FCaretY] := Line;
          FModified := True;
        end
        else if FCaretY < High(FLines) then begin
          FLines[FCaretY] := Line + FLines[FCaretY + 1];
          System.Delete(FLines, FCaretY + 1, 1);
          FModified := True;
        end;
    #10, #13: begin
      NextLine := Copy(Line, FCaretX + 1, MaxInt);
      FLines[FCaretY] := Copy(Line, 1, FCaretX);
      SetLength(FLines, Length(FLines) + 1);
      for i := High(FLines) downto FCaretY + 2 do
        FLines[i] := FLines[i - 1];
      FLines[FCaretY + 1] := NextLine;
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
    #35:
      FCaretX := Length(FLines[FCaretY]);
    #36:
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
  VisibleRows := Max(1, Bounds.Height - 2);
  if FCaretY < FScrollOffset then
    FScrollOffset := FCaretY
  else if FCaretY >= FScrollOffset + VisibleRows then
    FScrollOffset := FCaretY - VisibleRows + 1;
  FScrollOffset := Min(FScrollOffset, Max(0, Length(FLines) - VisibleRows));
  Invalidate;
end;

procedure TTUIMemo.SetCaretFromMouse(const APosition: TPoint);
begin
  FCaretY := EnsureRange(FScrollOffset +
    EnsureRange(APosition.Y - Bounds.Top - 1, 0,
      Max(0, Bounds.Height - 3)), 0, High(FLines));
  FCaretX := EnsureRange(APosition.X - Bounds.Left - 1,
    0, Length(FLines[FCaretY]));
end;

function TTUIMemo.ProcessEvent(var AEvent: TTUIEvent): Boolean;
var
  MaxOffset: SizeInt;
  OwnerComponent: TTUIComponent;
  OwnerWindow: TTUIWindow;
begin
  if Enabled and (AEvent.Kind = teMouseMove) and FSelectingMouse then begin
    if AEvent.MousePosition.Y < Bounds.Top + 1 then
      FScrollOffset := Max(0, FScrollOffset - 1)
    else if AEvent.MousePosition.Y > Bounds.Bottom - 1 then
      FScrollOffset := Min(Max(0, LineCount - Max(1, Bounds.Height - 2)),
        FScrollOffset + 1);
    SetCaretFromMouse(AEvent.MousePosition);
    FSelectionActive := (FCaretX <> FSelectionX) or
      (FCaretY <> FSelectionY);
    Invalidate;
    exit(True);
  end;

  if Enabled and (AEvent.Kind = teMouseWheel) and MouseInside then begin
    MaxOffset := Max(0, LineCount - Max(1, Bounds.Height - 2));
    if mwUp in AEvent.MouseWheel then
      FScrollOffset := Max(0, FScrollOffset - 3)
    else if mwDown in AEvent.MouseWheel then
      FScrollOffset := Min(MaxOffset, FScrollOffset + 3);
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
  i, Row, CaretX, VisibleRows, Column: SizeInt;
begin
  DrawFrame(ASurface, FTerminal.Theme.WindowBackground,
    FTerminal.Theme.WindowBorder);
  TextBounds := Bounds;
  Inc(TextBounds.Left);
  Dec(TextBounds.Right);
  Inc(TextBounds.Top);
  Dec(TextBounds.Bottom);
  Pixel := TextPixel;
  VisibleRows := Max(0, Bounds.Height - 2);
  Row := 0;
  for i := FScrollOffset to High(FLines) do begin
    if Row >= VisibleRows then
      break;
    TextBounds.Top := Bounds.Top + 1 + Row;
    TextBounds.Bottom := TextBounds.Top;
    ASurface.WriteText(FLines[i], TextBounds, Pixel);
    for Column := 0 to Min(Length(FLines[i]), TextBounds.Width) do
      if IsSelectedPosition(Column, i) and
        (Bounds.Left + 1 + Column <= Bounds.Right - 1) then begin
        if Column < Length(FLines[i]) then
          Pixel.Code := FLines[i][Column + 1]
        else
          Pixel.Code := ' ';
        Pixel.Background := FTerminal.Theme.Accent;
        Pixel.Foreground := FTerminal.Theme.WindowForeground;
        ASurface.UpdatePixel(Bounds.Left + 1 + Column, TextBounds.Top, Pixel);
      end;
    Pixel := TextPixel;
    if Focused and (i = FCaretY) then begin
      CaretX := Bounds.Left + 1 + FCaretX;
      if (CaretX <= Bounds.Right - 1) then
        ASurface.UpdatePixel(CaretX, TextBounds.Top,
          TTUIPixel.Create(' ', [], FTerminal.Theme.WindowBackground,
            FTerminal.Theme.Accent));
    end;
    Inc(Row);
  end;
end;

procedure TTUIMemo.AddLine(const ALine: UnicodeString);
begin
  SetLength(FLines, Length(FLines) + 1);
  FLines[High(FLines)] := ALine;
  FModified := True;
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
  if not CanCut then
    Exit;
  CopySelection;
  DeleteSelection;
  Invalidate;
end;

procedure TTUIMemo.DeleteSelectedText;
begin
  if not HasSelection then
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
  if AText = '' then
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
  Result := HasSelection;
end;

function TTUIMemo.CanCopy: Boolean;
begin
  Result := HasSelection;
end;

function TTUIMemo.CanPaste: Boolean;
begin
  Result := FTerminal.Clipboard <> '';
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

function TTUISourceCodeEditor.IsHandledKey(AKey: UnicodeChar): Boolean;
begin
  Result := (AKey = #9) or (AKey = #35) or (AKey = #36) or
    (AKey = #46) or inherited IsHandledKey(AKey);
end;

procedure TTUISourceCodeEditor.SetCaretFromMouse(const APosition: TPoint);
var
  CodeLeft, GutterWidth: SizeInt;
begin
  GutterWidth := 0;
  if FShowLineNumbers then
    GutterWidth := Length(UnicodeFormat('%d', [LineCount])) + 1;
  CodeLeft := Bounds.Left + 1 + GutterWidth;

  if FSelectingMouse then begin
    if APosition.X < CodeLeft then
      FHorizontalOffset := Max(0, FHorizontalOffset - 1)
    else if APosition.X >= Bounds.Right - Ord(HasVerticalScrollBar) then
      FHorizontalOffset := Min(GetHorizontalScrollRange,
        FHorizontalOffset + 1);
  end;

  FCaretY := EnsureRange(FScrollOffset +
    EnsureRange(APosition.Y - GetEditorTop, 0,
      Max(0, GetVisibleEditorRows - 1)), 0, High(FLines));
  FCaretX := EnsureRange(FHorizontalOffset + APosition.X - CodeLeft,
    0, Length(FLines[FCaretY]));
end;

procedure TTUISourceCodeEditor.HandleKey(AKey: UnicodeChar;
  AShiftState: TShiftState);
var
  Line, Indent: UnicodeString;
  I: SizeInt;
begin
  case AKey of
    #9: begin
      if HasSelection then
        DeleteSelection;
      ClearSelection;
      Line := FLines[FCaretY];
      Insert('  ', Line, FCaretX + 1);
      FLines[FCaretY] := Line;
      Inc(FCaretX, 2);
      FModified := True;
      Invalidate;
    end;
    #35, #36:
      inherited HandleKey(AKey, AShiftState);
    #46: begin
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
  if AKey in [#35, #36] then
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
    CodeWidth := Max(0, Bounds.Width - 2 - GutterWidth);
    VisibleRows := Max(0, Bounds.Height - 2 * BorderInset);
    if not BorderVisible and AHorizontal then
      Dec(VisibleRows);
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
  CodeLeft := Bounds.Left + 1;
  if FShowLineNumbers then
    Inc(CodeLeft, Length(UnicodeFormat('%d', [LineCount])) + 1);
  Result := Max(0, Bounds.Right - CodeLeft);
end;

function TTUISourceCodeEditor.GetVisibleEditorRows: SizeInt;
begin
  Result := Max(0, Bounds.Height - 2 * Ord(BorderVisible));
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
  Result := Bounds.Right - GetHorizontalScrollTrackStart;
  Result := Max(0, Result);
end;

function TTUISourceCodeEditor.GetHorizontalScrollTrackStart: SizeInt;
begin
  Result := Bounds.Left + 1;
  if FShowLineNumbers then
    Inc(Result, Length(UnicodeFormat('%d', [LineCount])) + 1);
end;

function TTUISourceCodeEditor.GetVerticalScrollTrackLength: SizeInt;
begin
  Result := GetVisibleEditorRows;
  if BorderVisible and not HasHorizontalScrollBar then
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
  TCommentMode = (cmNone, cmCurly, cmParen);
  TSyntaxKind = (skPlain, skKeyword, skString, skNumber, skComment);
var
  Pixel, FillPixel, CaretPixel: TTUIPixel;
  TextBounds: TRect;
  CodeLeft, CodeWidth, VisibleRows, Row, LineIndex: SizeInt;
  I, J, K, WordStart, DrawX, CaretX, GutterWidth: SizeInt;
  MaxLineLength, ScrollRange, TrackLength, ThumbLength, ThumbOffset: SizeInt;
  Line, WordText, NumberText: UnicodeString;
  CommentMode: TCommentMode;
  QuoteChar: UnicodeChar;
  EscapeNext, IsKeyword: Boolean;
  SyntaxKind: TSyntaxKind;

  function IsWordStart(AChar: UnicodeChar): Boolean;
  begin
    Result := (AChar = '_') or ((AChar >= 'A') and (AChar <= 'Z')) or
      ((AChar >= 'a') and (AChar <= 'z')) or (Ord(AChar) > 127);
  end;

  function IsWordChar(AChar: UnicodeChar): Boolean;
  begin
    Result := IsWordStart(AChar) or ((AChar >= '0') and (AChar <= '9'));
  end;

  function IsTopazKeyword(const AWord: UnicodeString): Boolean;
  var
    KeywordIndex, CharIndex: SizeInt;
    UpperWord: UnicodeString;
  begin
    UpperWord := AWord;
    for CharIndex := 1 to Length(UpperWord) do
      if (UpperWord[CharIndex] >= 'a') and (UpperWord[CharIndex] <= 'z') then
        UpperWord[CharIndex] :=
          UnicodeChar(Ord(UpperWord[CharIndex]) - Ord('a') + Ord('A'));
    for KeywordIndex := Low(TOPAZSOURCELEXER_KEYWORDS) to
      High(TOPAZSOURCELEXER_KEYWORDS) do
      if UpperWord = TOPAZSOURCELEXER_KEYWORDS[KeywordIndex] then
        exit(True);
    Result := False;
  end;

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

begin
  DrawFrame(ASurface, FTerminal.Theme.WindowBackground,
    FTerminal.Theme.WindowBorder);
  GutterWidth := 0;
  if FShowLineNumbers then
    GutterWidth := Length(UnicodeFormat('%d', [LineCount])) + 1;
  CodeLeft := Bounds.Left + 1 + GutterWidth;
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
  TextBounds := TRect.Create(Bounds.Left + 1, GetEditorTop,
    Bounds.Right - 1, Bounds.Bottom - Ord(BorderVisible));
  if not BorderVisible and HasHorizontalScrollBar then
    Dec(TextBounds.Bottom);
  FillPixel := TTUIPixel.Create(' ', [], FTerminal.Theme.WindowForeground,
    FTerminal.Theme.WindowBackground);
  ASurface.FillRect(TextBounds, FillPixel);

  if GutterWidth > 0 then begin
    TextBounds.Right := CodeLeft - 1;
    FillPixel.Foreground := FTerminal.Theme.LineNumberForeground;
    ASurface.FillRect(TextBounds, FillPixel);
  end;

  CommentMode := cmNone;
  Row := 0;
  for LineIndex := 0 to LineCount - 1 do begin
    if LineIndex < FScrollOffset then begin
      Line := FLines[LineIndex];
      I := 1;
      while I <= Length(Line) do begin
        if CommentMode = cmCurly then begin
          if Line[I] = '}' then
            CommentMode := cmNone;
          Inc(I);
        end else if CommentMode = cmParen then begin
          if (Line[I] = '*') and (I < Length(Line)) and
            (Line[I + 1] = ')') then begin
            CommentMode := cmNone;
            Inc(I, 2);
          end else
            Inc(I);
        end else if (Line[I] = '{') then begin
          CommentMode := cmCurly;
          Inc(I);
        end else if (Line[I] = '(') and (I < Length(Line)) and
          (Line[I + 1] = '*') then begin
          CommentMode := cmParen;
          Inc(I, 2);
        end else if (Line[I] = '/') and (I < Length(Line)) and
          (Line[I + 1] = '/') then
          break
        else if Line[I] in ['''', '"'] then begin
          QuoteChar := Line[I];
          Inc(I);
          EscapeNext := False;
          while I <= Length(Line) do begin
            if (Line[I] = QuoteChar) and not EscapeNext then begin
              Inc(I);
              break;
            end;
            if (Line[I] = '\') and not EscapeNext then
              EscapeNext := True
            else
              EscapeNext := False;
            Inc(I);
          end;
        end else if IsWordStart(Line[I]) then begin
          Inc(I);
          while (I <= Length(Line)) and IsWordChar(Line[I]) do
            Inc(I);
        end else
          Inc(I);
      end;
      continue;
    end;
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

    I := 1;
    while I <= Length(Line) do begin
      SyntaxKind := skPlain;
      if CommentMode = cmCurly then begin
        SyntaxKind := skComment;
        if Line[I] = '}' then
          CommentMode := cmNone;
        DrawCharacter(I, Line[I], SyntaxKind);
        Inc(I);
        continue;
      end else if CommentMode = cmParen then begin
        SyntaxKind := skComment;
        if (Line[I] = '*') and (I < Length(Line)) and
          (Line[I + 1] = ')') then begin
          DrawCharacter(I, Line[I], SyntaxKind);
          DrawCharacter(I + 1, Line[I + 1], SyntaxKind);
          CommentMode := cmNone;
          Inc(I, 2);
        end else begin
          DrawCharacter(I, Line[I], SyntaxKind);
          Inc(I);
        end;
        continue;
      end;

      if (Line[I] = '/') and (I < Length(Line)) and (Line[I + 1] = '/') then begin
        for J := I to Length(Line) do
          DrawCharacter(J, Line[J], skComment);
        break;
      end;

      if Line[I] = '{' then begin
        CommentMode := cmCurly;
        DrawCharacter(I, Line[I], skComment);
        Inc(I);
        continue;
      end;

      if (Line[I] = '(') and (I < Length(Line)) and (Line[I + 1] = '*') then begin
        CommentMode := cmParen;
        DrawCharacter(I, Line[I], skComment);
        DrawCharacter(I + 1, Line[I + 1], skComment);
        Inc(I, 2);
        continue;
      end;

      if Line[I] in ['''', '"'] then begin
        QuoteChar := Line[I];
        WordStart := I;
        EscapeNext := False;
        repeat
          DrawCharacter(I, Line[I], skString);
          if (Line[I] = QuoteChar) and not EscapeNext and (I > WordStart) then begin
            Inc(I);
            break;
          end;
          if (Line[I] = '\') and not EscapeNext then
            EscapeNext := True
          else
            EscapeNext := False;
          Inc(I);
        until I > Length(Line);
        continue;
      end;

      if IsWordStart(Line[I]) then begin
        WordStart := I;
        Inc(I);
        while (I <= Length(Line)) and IsWordChar(Line[I]) do
          Inc(I);
        WordText := Copy(Line, WordStart, I - WordStart);
        IsKeyword := IsTopazKeyword(WordText);
        for K := WordStart to I - 1 do
          if IsKeyword then
            DrawCharacter(K, Line[K], skKeyword)
          else
            DrawCharacter(K, Line[K], skPlain);
        continue;
      end;

      if (Line[I] >= '0') and (Line[I] <= '9') then begin
        J := I;
        while (I <= Length(Line)) and
          (((Line[I] >= '0') and (Line[I] <= '9')) or
           ((Line[I] >= 'a') and (Line[I] <= 'z')) or
           ((Line[I] >= 'A') and (Line[I] <= 'Z')) or
           (Line[I] in ['_', '.'])) do
          Inc(I);
        for K := J to I - 1 do
          DrawCharacter(K, Line[K], skNumber);
        continue;
      end;

      DrawCharacter(I, Line[I], SyntaxKind);
      Inc(I);
    end;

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
    Pixel := TTUIPixel.Create(#$2591, [],
      FTerminal.Theme.ScrollbarTrack, FTerminal.Theme.WindowBackground);
    ASurface.FillRect(TRect.Create(Bounds.Right, GetEditorTop,
      Bounds.Right, GetEditorTop + TrackLength - 1), Pixel);
    Pixel.Code := #$2588;
    Pixel.Foreground := FTerminal.Theme.ScrollbarThumb;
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
    Pixel := TTUIPixel.Create(#$2591, [],
      FTerminal.Theme.ScrollbarTrack, FTerminal.Theme.WindowBackground);
    ASurface.FillRect(TRect.Create(GetHorizontalScrollTrackStart,
      Bounds.Bottom, GetHorizontalScrollTrackStart + TrackLength - 1,
      Bounds.Bottom), Pixel);
    Pixel.Code := #$2588;
    Pixel.Foreground := FTerminal.Theme.ScrollbarThumb;
    ASurface.FillRect(TRect.Create(GetHorizontalScrollTrackStart +
      ThumbOffset, Bounds.Bottom, GetHorizontalScrollTrackStart +
      ThumbOffset + ThumbLength - 1, Bounds.Bottom), Pixel);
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
  PageHeight := Max(0, PageBounds.Height);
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
  if AEvent.Kind = teMouseMove then
    UpdateHover(AEvent.MousePosition, MouseInside);
  if Visible and Enabled and (AEvent.Kind in [teMouseDown, teMouseWheel]) then begin
    InStrip := (AEvent.MousePosition.Y >= Bounds.Top) and
      (AEvent.MousePosition.Y <= Bounds.Top + 2) and
      (AEvent.MousePosition.X >= Bounds.Left) and
      (AEvent.MousePosition.X <= Bounds.Right);
    if InStrip and (AEvent.Kind = teMouseWheel) then begin
      if (mwUp in AEvent.MouseWheel) or (mwLeft in AEvent.MouseWheel) then
        ScrollTabs(-1)
      else if (mwDown in AEvent.MouseWheel) or (mwRight in AEvent.MouseWheel) then
        ScrollTabs(1);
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
    #$F702: ActiveIndex := Max(0, ActiveIndex - 1);
    #$F703: ActiveIndex := Min(High(FTabs), ActiveIndex + 1);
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
  FSelectedIndex := -1;
  FScrollOffset := 0;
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

procedure TTUIListView.SetSelectedIndex(AValue: SizeInt);
begin
  if (AValue < -1) or (AValue >= Count) or (FSelectedIndex = AValue) then
    Exit;
  FSelectedIndex := AValue;
  Invalidate;
end;

procedure TTUIListView.AddItem(const AItem: UnicodeString);
begin
  SetLength(FItems, Count + 1);
  FItems[High(FItems)] := AItem;
  if FSelectedIndex < 0 then
    FSelectedIndex := 0;
  Invalidate;
end;

procedure TTUIListView.Clear;
begin
  SetLength(FItems, 0);
  FSelectedIndex := -1;
  FScrollOffset := 0;
  Invalidate;
end;

function TTUIListView.IsHandledKey(AKey: UnicodeChar): Boolean;
begin
  Result := (AKey = #$F700) or (AKey = #$F701);
end;

procedure TTUIListView.HandleKey(AKey: UnicodeChar; AShiftState: TShiftState);
begin
  if AKey = #$F700 then
    SelectedIndex := Max(0, SelectedIndex - 1)
  else if AKey = #$F701 then
    SelectedIndex := Min(Count - 1, SelectedIndex + 1);
  if SelectedIndex >= 0 then begin
    if SelectedIndex < FScrollOffset then
      FScrollOffset := SelectedIndex
    else if SelectedIndex >= FScrollOffset + Max(1, Bounds.Height - 2) then
      FScrollOffset := SelectedIndex - Max(1, Bounds.Height - 2) + 1;
  end;
end;

function TTUIListView.ProcessEvent(var AEvent: TTUIEvent): Boolean;
var
  MaxOffset, ItemIndex, VisibleRows: SizeInt;
begin
  if Enabled and MouseInside and (AEvent.Kind = teMouseWheel) then begin
    VisibleRows := Max(1, Bounds.Height - 2);
    MaxOffset := Max(0, Count - VisibleRows);
    if mwUp in AEvent.MouseWheel then
      FScrollOffset := Max(0, FScrollOffset - 3)
    else if mwDown in AEvent.MouseWheel then
      FScrollOffset := Min(MaxOffset, FScrollOffset + 3);
    Invalidate;
    Exit(True);
  end;
  Result := inherited ProcessEvent(AEvent);
  if Result and (AEvent.Kind = teMouseDown) and MouseInside and
    (mbLeft in AEvent.MouseButton) then begin
    ItemIndex := AEvent.MousePosition.Y - Bounds.Top - 1 + FScrollOffset;
    if (ItemIndex >= 0) and (ItemIndex < Count) then
      SelectedIndex := ItemIndex;
  end;
end;

procedure TTUIListView.Paint(constref ASurface: TTUISurface);
var
  i, Row, VisibleRows: SizeInt;
  Pixel: TTUIPixel;
  LineBounds: TRect;
begin
  DrawFrame(ASurface, FTerminal.Theme.WindowBackground,
    FTerminal.Theme.WindowBorder);
  Pixel := TextPixel;
  VisibleRows := Max(0, Bounds.Height - 2);
  Row := 0;
  for i := FScrollOffset to High(FItems) do begin
    if Row >= VisibleRows then
      break;
    LineBounds := Bounds;
    LineBounds.Left := Bounds.Left + 1;
    LineBounds.Right := Bounds.Right - 1;
    LineBounds.Top := Bounds.Top + 1 + Row;
    LineBounds.Bottom := LineBounds.Top;
    if i = FSelectedIndex then
      Pixel := TTUIPixel.Create(' ', [], FTerminal.Theme.WindowBackground,
        FTerminal.Theme.Accent)
    else
      Pixel := TextPixel;
    ASurface.FillRect(LineBounds, Pixel);
    ASurface.WriteText(FItems[i], LineBounds, Pixel);
    Inc(Row);
  end;
end;

{ TTUITreeNode }

constructor TTUITreeNode.Create(const AText: UnicodeString);
begin
  inherited Create;
  FText := AText;
  FExpanded := True;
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
end;

{ TTUITreeView }

constructor TTUITreeView.Create(const ATerminal: TTUITerminal);
begin
  inherited Create(ATerminal);
  FRoots := nil;
  FSelectedNode := nil;
  FScrollOffset := 0;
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

procedure TTUITreeView.NodeChanged(Sender: TObject);
begin
  Invalidate;
end;

procedure TTUITreeView.DrawNode(constref ASurface: TTUISurface;
  ANode: TTUITreeNode; ADepth: SizeInt; var ARow: SizeInt);
var
  i: SizeInt;
  TextBounds: TRect;
  Pixel: TTUIPixel;
  Prefix: UnicodeString;
begin
  if (ARow >= FScrollOffset) and
    (ARow < FScrollOffset + Max(0, Bounds.Height - 2)) then begin
    TextBounds := Bounds;
    TextBounds.Left := Bounds.Left + 1;
    TextBounds.Right := Bounds.Right - 1;
    TextBounds.Top := Bounds.Top + 1 + ARow - FScrollOffset;
    TextBounds.Bottom := TextBounds.Top;
    Pixel := TextPixel;
    Prefix := StringOfChar(' ', ADepth * 2);
    if Length(ANode.Children) > 0 then begin
      if ANode.Expanded then
        Prefix := Prefix + '- '
      else
        Prefix := Prefix + '+ ';
    end else
      Prefix := Prefix + '  ';
    if ANode = FSelectedNode then begin
      Pixel.Background := FTerminal.Theme.Accent;
      Pixel.Foreground := FTerminal.Theme.WindowBackground;
    end;
    ASurface.FillRect(TextBounds, Pixel);
    ASurface.WriteText(Prefix + ANode.Text, TextBounds, Pixel);
  end;
  Inc(ARow);
  if ANode.Expanded then
    for i := 0 to High(ANode.Children) do
      DrawNode(ASurface, ANode.Children[i], ADepth + 1, ARow);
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

function TTUITreeView.CountVisibleNodes(ANode: TTUITreeNode): SizeInt;
var
  i: SizeInt;
begin
  Result := 1;
  if ANode.Expanded then
    for i := 0 to High(ANode.Children) do
      Inc(Result, CountVisibleNodes(ANode.Children[i]));
end;

procedure TTUITreeView.Paint(constref ASurface: TTUISurface);
var
  i, Row: SizeInt;
  Pixel: TTUIPixel;
  FillBounds: TRect;
begin
  DrawFrame(ASurface, FTerminal.Theme.WindowBackground,
    FTerminal.Theme.WindowBorder);
  Pixel := TextPixel;
  FillBounds := Bounds;
  Inc(FillBounds.Left);
  Dec(FillBounds.Right);
  Inc(FillBounds.Top);
  Dec(FillBounds.Bottom);
  ASurface.FillRect(FillBounds, Pixel);
  Row := 0;
  for i := 0 to High(FRoots) do
    DrawNode(ASurface, FRoots[i], 0, Row);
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
    if Assigned(FSelectedNode) and (Length(FSelectedNode.Children) > 0) then
      FSelectedNode.Expanded := True;
  end else if AKey = #$F703 then begin
    if Assigned(FSelectedNode) and FSelectedNode.Expanded then
      FSelectedNode.Expanded := False;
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
    else if CurrentRow >= FScrollOffset + Max(1, Bounds.Height - 2) then
      FScrollOffset := CurrentRow - Max(1, Bounds.Height - 2) + 1;
  end;
  Invalidate;
end;

function TTUITreeView.ProcessEvent(var AEvent: TTUIEvent): Boolean;
var
  Row, i, Target, VisibleCount, MaxOffset: SizeInt;
  Node: TTUITreeNode;
begin
  if Enabled and MouseInside and (AEvent.Kind = teMouseWheel) then begin
    VisibleCount := 0;
    for i := 0 to High(FRoots) do
      Inc(VisibleCount, CountVisibleNodes(FRoots[i]));
    MaxOffset := Max(0, VisibleCount - Max(1, Bounds.Height - 2));
    if mwUp in AEvent.MouseWheel then
      FScrollOffset := Max(0, FScrollOffset - 3)
    else if mwDown in AEvent.MouseWheel then
      FScrollOffset := Min(MaxOffset, FScrollOffset + 3);
    Invalidate;
    Exit(True);
  end;
  Result := inherited ProcessEvent(AEvent);
  if Result and (AEvent.Kind = teMouseDown) and MouseInside and
    (mbLeft in AEvent.MouseButton) then begin
    Target := AEvent.MousePosition.Y - Bounds.Top - 1 + FScrollOffset;
    Row := 0;
    Node := nil;
    for i := 0 to High(FRoots) do begin
      FindVisibleNode(FRoots[i], Row, Target, Node);
      if Assigned(Node) then
        break;
    end;
    if Assigned(Node) then begin
      FSelectedNode := Node;
      Invalidate;
    end;
  end else if Result and (AEvent.Kind = teMouseDblClick) and MouseInside and
    (mbLeft in AEvent.MouseButton) then begin
    Target := AEvent.MousePosition.Y - Bounds.Top - 1 + FScrollOffset;
    Row := 0;
    Node := nil;
    for i := 0 to High(FRoots) do begin
      FindVisibleNode(FRoots[i], Row, Target, Node);
      if Assigned(Node) then
        break;
    end;
    if Assigned(Node) and (Length(Node.Children) > 0) then begin
      FSelectedNode := Node;
      Node.Expanded := not Node.Expanded;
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
  FExpanded := False;
  FDropOffset := 0;
end;

function TTUIComboBox.GetItem(AIndex: SizeInt): UnicodeString;
begin
  if (AIndex < 0) or (AIndex >= Length(FItems)) then
    Exit('');
  Result := FItems[AIndex];
end;

function TTUIComboBox.GetCount: SizeInt;
begin
  Result := Length(FItems);
end;

procedure TTUIComboBox.SetSelectedIndex(AValue: SizeInt);
begin
  if (AValue < -1) or (AValue >= Count) or (FSelectedIndex = AValue) then
    Exit;
  FSelectedIndex := AValue;
  if FExpanded then begin
    if FSelectedIndex < FDropOffset then
      FDropOffset := FSelectedIndex
    else if FSelectedIndex >= FDropOffset + 5 then
      FDropOffset := FSelectedIndex - 4;
  end;
  Invalidate;
end;

procedure TTUIComboBox.AddItem(const AItem: UnicodeString);
begin
  SetLength(FItems, Count + 1);
  FItems[High(FItems)] := AItem;
  if FSelectedIndex < 0 then
    FSelectedIndex := 0;
  Invalidate;
end;

procedure TTUIComboBox.Activate;
begin
  FExpanded := not FExpanded;
  if FExpanded and (FSelectedIndex >= 0) then
    FDropOffset := Min(FSelectedIndex, Max(0, Count - 5));
  Invalidate;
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
var
  DropRows, ItemIndex: SizeInt;
  InDrop: Boolean;
begin
  DropRows := Min(5, Count);
  InDrop := FExpanded and (AEvent.Kind in [teMouseDown, teMouseUp, teMouseMove,
    teMouseDblClick, teMouseWheel]) and
    Enabled and
    (AEvent.MousePosition.X >= Bounds.Left) and
    (AEvent.MousePosition.X <= Bounds.Right) and
    (AEvent.MousePosition.Y > Bounds.Bottom) and
    (AEvent.MousePosition.Y <= Bounds.Bottom + DropRows);
  if InDrop and (AEvent.Kind = teMouseDown) then begin
    ItemIndex := FDropOffset + AEvent.MousePosition.Y - Bounds.Bottom - 1;
    SelectedIndex := ItemIndex;
    FExpanded := False;
    Invalidate;
    inherited Activate;
    Exit(True);
  end;
  if FExpanded and (AEvent.Kind = teMouseDown) and
    not MouseInside and not InDrop then begin
    FExpanded := False;
    Invalidate;
  end;
  Result := inherited ProcessEvent(AEvent);
end;

procedure TTUIComboBox.Paint(constref ASurface: TTUISurface);
var
  Pixel: TTUIPixel;
  TextBounds, ItemBounds: TRect;
  i: SizeInt;
begin
  DrawFrame(ASurface, FTerminal.Theme.WindowBackground,
    FTerminal.Theme.WindowBorder);
  Pixel := TextPixel;
  TextBounds := Bounds;
  Inc(TextBounds.Left);
  Dec(TextBounds.Right, 2);
  Inc(TextBounds.Top);
  Dec(TextBounds.Bottom);
  if TextBounds.Top <= TextBounds.Bottom then
    ASurface.WriteText(GetItem(FSelectedIndex), TextBounds, Pixel);
  if Bounds.Width > 1 then
    ASurface.WriteText(#$25BE, TRect.Create(Bounds.Right - 1, Bounds.Top + 1,
      Bounds.Right - 1, Bounds.Bottom - 1), Pixel);
  if FExpanded then
    for i := FDropOffset to Min(FDropOffset + 4, High(FItems)) do begin
      ItemBounds := TRect.Create(Bounds.Left, Bounds.Bottom + 1 + i - FDropOffset,
        Bounds.Right, Bounds.Bottom + 1 + i - FDropOffset);
      Pixel := TTUIPixel.Create(' ', [], FTerminal.Theme.WindowForeground,
        FTerminal.Theme.WindowBackground);
      if i = FSelectedIndex then begin
        Pixel.Foreground := FTerminal.Theme.WindowBackground;
        Pixel.Background := FTerminal.Theme.Accent;
      end;
      ASurface.FillRect(ItemBounds, Pixel);
      ASurface.WriteText(FItems[i], ItemBounds, Pixel);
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
  FChecked := not FChecked;
  Invalidate;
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
  TextBounds := Bounds;
  ASurface.WriteText('[ ]', TRect.Create(Bounds.Left, Bounds.Top,
    Min(Bounds.Right, Bounds.Left + 2), Bounds.Bottom), Pixel);
  if FChecked then
    ASurface.WriteText('x', TRect.Create(Bounds.Left + 1, Bounds.Top,
      Bounds.Left + 1, Bounds.Bottom), Pixel);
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

procedure TTUIRadioButton.Activate;
begin
  SetChecked(True);
  inherited Activate;
end;

function TTUIRadioButton.IsHandledKey(AKey: UnicodeChar): Boolean;
begin
  Result := AKey in [#13, #32];
end;

procedure TTUIRadioButton.HandleKey(AKey: UnicodeChar;
  AShiftState: TShiftState);
begin
  Activate;
end;

procedure TTUIRadioButton.Paint(constref ASurface: TTUISurface);
var
  Pixel: TTUIPixel;
  TextBounds: TRect;
begin
  Pixel := TextPixel;
  ASurface.WriteText('( )', TRect.Create(Bounds.Left, Bounds.Top,
    Min(Bounds.Right, Bounds.Left + 2), Bounds.Bottom), Pixel);
  if FChecked then
    ASurface.WriteText('*', TRect.Create(Bounds.Left + 1, Bounds.Top,
      Bounds.Left + 1, Bounds.Bottom), Pixel);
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
var
  i, X: SizeInt;
begin
  Result := TTUIButton.Create(FTerminal, ACaption);
  Result.OnClick := AOnClick;
  Result.FParent := Self;
  X := 0;
  for i := 0 to High(Children) - 1 do
    if Children[i] is TTUIButton then
      X := Max(X, Children[i].Bounds.Right - Bounds.Left + 1);
  Result.Bounds := TRect.Create(Bounds.Left + X, Bounds.Top,
    Bounds.Left + X + Length(ACaption) + 3, Bounds.Bottom);
  SetLength(FChildren, Length(FChildren) + 1);
  FChildren[High(FChildren)] := Result;
  Invalidate;
end;

procedure TTUIToolBar.Paint(constref ASurface: TTUISurface);
begin
  ASurface.FillRect(Bounds, TTUIPixel.Create(' ',
    [], FTerminal.Theme.WindowForeground, FTerminal.Theme.WindowBackground));
end;

procedure TTUIToolBar.Resize(AWidth, AHeight: Integer);
var
  i, X: SizeInt;
begin
  inherited Resize(AWidth, AHeight);
  X := 0;
  for i := 0 to High(Children) do
    if Children[i] is TTUIButton then begin
      Children[i].Bounds := TRect.Create(Bounds.Left + X, Bounds.Top,
        Bounds.Left + X + Length(TTUIButton(Children[i]).Caption) + 3,
        Bounds.Bottom);
      Inc(X, Children[i].Bounds.Width + 1);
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
  FClosable := True;
  FClosed := False;
  FManager := nil;
  FBounds := TRect.Create(3, 3, 42, 14);
  FRestoreBounds := FBounds;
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

procedure TTUIWindow.Center;
var
  ScreenWidth, ScreenHeight, WindowWidth, WindowHeight: Integer;
begin
  ScreenWidth := FTerminal.FSurface.Bounds.Width;
  ScreenHeight := FTerminal.FSurface.Bounds.Height;
  if (ScreenWidth <= 0) or (ScreenHeight <= 1) then
    exit;
  WindowWidth := FBounds.Width;
  WindowHeight := FBounds.Height;
  FBounds := TRect.Create((ScreenWidth - WindowWidth) div 2,
    1 + (ScreenHeight - 1 - WindowHeight) div 2,
    (ScreenWidth - WindowWidth) div 2 + WindowWidth - 1,
    1 + (ScreenHeight - 1 - WindowHeight) div 2 + WindowHeight - 1);
end;

procedure TTUIWindow.UpdateTitleButtonHover(const APosition: TPoint);
var
  HoveredButton: Integer;
begin
  HoveredButton := -1;
  if not FMinimized and (FBounds.Width >= 12) and
    (APosition.Y = FBounds.Top) then begin
    if (APosition.X >= FBounds.Right - 10) and
      (APosition.X <= FBounds.Right - 8) then
      HoveredButton := 0
    else if (APosition.X >= FBounds.Right - 7) and
      (APosition.X <= FBounds.Right - 5) then
      HoveredButton := 1
    else if FClosable and (APosition.X >= FBounds.Right - 4) and
      (APosition.X <= FBounds.Right - 2) then
      HoveredButton := 2;
  end;
  if FHoveredTitleButton = HoveredButton then
    exit;
  FHoveredTitleButton := HoveredButton;
  Invalidate;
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
  Background, Border, TitlePixel, ButtonPixel, CloseButtonPixel: TTUIPixel;
  CaptionText: UnicodeString;
  TrackHeight, ThumbHeight, ThumbTop: Integer;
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
  if Assigned(FManager) and (FManager.ActiveWindow = Self) then
    TitlePixel := TTUIPixel.Create(' ', [ptsBold],
      FTerminal.Theme.TitleForeground, FTerminal.Theme.ActiveTitleBackground)
  else
    TitlePixel := TTUIPixel.Create(' ', [],
      FTerminal.Theme.TitleForeground, FTerminal.Theme.InactiveTitleBackground);
  ASurface.FillRect(TitleRect, TitlePixel);

  if FBounds.Width >= 12 then begin
    ButtonPixel := TitlePixel;
    ButtonRect := TRect.Create(FBounds.Right - 10, TitleRect.Top,
      FBounds.Right - 8, TitleRect.Top);
    if FHoveredTitleButton = 0 then begin
      ButtonPixel.Background := FTerminal.Theme.Accent;
      ButtonPixel.Foreground := FTerminal.Theme.Accent.AutoLight(70);
    end;
    ASurface.FillRect(ButtonRect, ButtonPixel);
    ButtonPixel.Code := #$2212;
    ASurface.UpdatePixel(FBounds.Right - 9, TitleRect.Top, ButtonPixel);
    ButtonRect.Offset(3, 0);
    ButtonPixel := TitlePixel;
    if FHoveredTitleButton = 1 then begin
      ButtonPixel.Background := FTerminal.Theme.Accent;
      ButtonPixel.Foreground := FTerminal.Theme.Accent.AutoLight(70);
    end;
    ASurface.FillRect(ButtonRect, ButtonPixel);
    ButtonPixel.Code := #$25A1;
    if FMaximized then
      ButtonPixel.Code := #$25A3;
    ASurface.UpdatePixel(FBounds.Right - 6, TitleRect.Top, ButtonPixel);
    if FClosable then begin
      ButtonRect.Offset(3, 0);
      CloseButtonPixel := TTUIPixel.Create(' ', [],
        FTerminal.Theme.TitleForeground, TitlePixel.Background);
      if FHoveredTitleButton = 2 then begin
        CloseButtonPixel.Background := FTerminal.Theme.Accent;
        CloseButtonPixel.Foreground := FTerminal.Theme.Accent.AutoLight(70);
      end;
      ASurface.FillRect(ButtonRect, CloseButtonPixel);
      CloseButtonPixel.Code := #$00D7;
      ASurface.UpdatePixel(FBounds.Right - 3, TitleRect.Top, CloseButtonPixel);
    end;
  end;

  CaptionText := ' ' + FTitle;
  if FBounds.Width > 13 then
    ASurface.WriteText(CaptionText,
      TRect.Create(TitleRect.Left, TitleRect.Top, FBounds.Right - 11,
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
    Background.Code := #$2591;
    Background.Foreground := FTerminal.Theme.ScrollbarTrack;
    Background.Background := FTerminal.Theme.WindowBackground;
    ASurface.FillRect(TRect.Create(FBounds.Right - 1, FBounds.Top + 1,
      FBounds.Right - 1, FBounds.Bottom - 1), Background);
    Background.Code := #$2588;
    Background.Foreground := FTerminal.Theme.ScrollbarThumb;
    ASurface.FillRect(TRect.Create(FBounds.Right - 1, ThumbTop,
      FBounds.Right - 1, ThumbTop + ThumbHeight - 1), Background);
  end;
end;

procedure TTUIWindow.Draw(constref ASurface: TTUISurface);
var
  i: SizeInt;
  X, Y, ClientWidth, ClientHeight: SizeInt;
  Pixel: TTUIPixel;
begin
  if not Visible or FClosed then
    exit;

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
begin
  if FClosed or not Visible then
    exit(False);

  if FMinimized then
    exit(inherited ProcessEvent(AEvent));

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
  if not FClosable then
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
begin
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

  if (AMousePosition.X >= FBounds.Right - 4) and
    (AMousePosition.X <= FBounds.Right - 2) and FClosable then
    Close
  else if (AMousePosition.X >= FBounds.Right - 7) and
    (AMousePosition.X <= FBounds.Right - 5) then
    Maximized := not FMaximized
  else if (AMousePosition.X >= FBounds.Right - 10) and
    (AMousePosition.X <= FBounds.Right - 8) then
    Minimize
  else if Assigned(FManager) and not FCentered then
    FManager.BeginDrag(Self, AMousePosition);
end;

procedure TTUIWindow.MouseDblClick(AMousePosition: TPoint;
  AMouseButton: TTUITerminalMouseButtons; AMouseWheel: TTUITerminalMouseWheels);
begin
  inherited MouseDblClick(AMousePosition, AMouseButton, AMouseWheel);
  if (AMousePosition.Y = FBounds.Top) and
    (AMousePosition.X < FBounds.Right - 10) then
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
  if AWindow.FCentered then
    AWindow.Center;
  if not Assigned(FActiveWindow) then
    FActiveWindow := AWindow;
  Invalidate;
end;

procedure TTUIWindowManager.Remove(AWindow: TTUIWindow);
var
  i: SizeInt;
begin
  if not Assigned(AWindow) then
    exit;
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
begin
  if FActiveWindow = AWindow then
    exit;
  FActiveWindow := AWindow;
  if Assigned(AWindow) then begin
    CurrentIndex := -1;
    for i := 0 to High(FWindows) do
      if FWindows[i] = AWindow then begin
        CurrentIndex := i;
        break;
      end;
    if CurrentIndex >= 0 then begin
      System.Delete(FWindows, CurrentIndex, 1);
      SetLength(FWindows, Length(FWindows) + 1);
      FWindows[High(FWindows)] := AWindow;
    end;
  end;
end;

procedure TTUIWindowManager.BeginDrag(AWindow: TTUIWindow;
  const APosition: TPoint);
var
  RestoreBounds: TRect;
begin
  if not Assigned(AWindow) then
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

  Undock(AWindow);
  if not Assigned(FRoot) then begin
    FRoot := TTUIDockNode.Create(AWindow);
    AWindow.FDocked := True;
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
  if AWindow.FMaximized then
    AWindow.Bounds := AWindow.FRestoreBounds;
  Layout;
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
  AWindow.Bounds := TRect.Create(0, 1, FTerminal.FSurface.Bounds.Width - 1,
    FTerminal.FSurface.Bounds.Height - 1);
  AWindow.Resize(AWindow.Bounds.Width, AWindow.Bounds.Height);
  SetActive(AWindow);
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

procedure TTUIWindowManager.Layout;
var
  i: SizeInt;
  WorkArea: TRect;
begin
  WorkArea := TRect.Create(0, 1, FTerminal.FSurface.Bounds.Width - 1,
    FTerminal.FSurface.Bounds.Height - 1);
  if Assigned(FMaximizedWindow) then begin
    FMaximizedWindow.Bounds := WorkArea;
    FMaximizedWindow.Resize(WorkArea.Width, WorkArea.Height);
  end else if Assigned(FRoot) then
    LayoutDockTree(FRoot, WorkArea);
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
begin
  if Assigned(FMaximizedWindow) and FMaximizedWindow.Visible and
    not FMaximizedWindow.FClosed then begin
    FMaximizedWindow.Draw(ASurface);
  end   else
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

function TTUIWindowManager.ProcessEvent(var AEvent: TTUIEvent): Boolean;
var
  i: SizeInt;
  Window: TTUIWindow;
  Splitter: TTUIDockNode;
  Position: TPoint;
  Side: TTUIDockSide;
  WasDragMoved: Boolean;
  WasWindowResize: Boolean;
  DeltaX, DeltaY, MinWidth, MinHeight: LongInt;
  ResizeBounds: TRect;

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
    Splitter := FindDockSplitter(FRoot, Position);
    if Assigned(Splitter) then begin
      FResizeNode := Splitter;
      FResizeStart := Position;
      FResizeRatio := Splitter.Ratio;
      exit(True);
    end;
    if mbLeft in AEvent.MouseButton then begin
      for i := High(FWindows) downto 0 do begin
        Window := FWindows[i];
        if Window.FClosed or not Window.Visible or not Window.FResizable or
          Window.FDocked or Window.FMaximized or Window.FMinimized or
          (Position.X < Window.Bounds.Left) or
          (Position.X > Window.Bounds.Right) or
          (Position.Y < Window.Bounds.Top) or
          (Position.Y > Window.Bounds.Bottom) then
          continue;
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

  if AEvent.Kind = teMouseMove then begin
    for i := 0 to High(FWindows) do
      FWindows[i].UpdateTitleButtonHover(Position);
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
      MinWidth := 8;
      MinHeight := 4;
      ResizeBounds := FWindowResizeBounds;
      if FWindowResizeLeft then
        ResizeBounds.Left := Min(
          FWindowResizeBounds.Left + DeltaX,
          FWindowResizeBounds.Right - MinWidth + 1);
      if FWindowResizeTop then
        ResizeBounds.Top := Min(
          FWindowResizeBounds.Top + DeltaY,
          FWindowResizeBounds.Bottom - MinHeight + 1);
      if ResizeBounds.Top < 1 then
        ResizeBounds.Top := 1;
      if FWindowResizeRight then
        ResizeBounds.Right := Max(
          FWindowResizeBounds.Right + DeltaX,
          FWindowResizeBounds.Left + MinWidth - 1);
      if FWindowResizeBottom then
        ResizeBounds.Bottom := Max(
          FWindowResizeBounds.Bottom + DeltaY,
          FWindowResizeBounds.Top + MinHeight - 1);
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

  for i := High(FWindows) downto 0 do begin
    Window := FWindows[i];
    if Window.FClosed or Window.FMinimized or not Window.Visible or
      not Window.Bounds.Contains(Position) then
      continue;
    if AEvent.Kind = teMouseDown then
      SetActive(Window);
    Result := Window.ProcessEvent(AEvent);
    exit;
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
    Exit;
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
    Exit;
  if (AAction.FTerminal.FocusedControl is TTUITextBox) or
    (AAction.FTerminal.FocusedControl is TTUIMemo) then
    Result := AAction.FTerminal.FocusedControl;
  if not Assigned(Result) then
    Exit;
  Component := Result;
  while Assigned(Component) do begin
    if not Component.Visible then begin
      Result := nil;
      Exit;
    end;
    if (Component is TTUIControl) and not TTUIControl(Component).Enabled then
    begin
      Result := nil;
      Exit;
    end;
    if Component is TTUIWindow then
      if TTUIWindow(Component).Closed or TTUIWindow(Component).Minimized or
        (AAction.FTerminal.Screen.Windows.ActiveWindow <> Component) then begin
        Result := nil;
        Exit;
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
    Exit(False);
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
    Exit(False);
  Memo := FocusedMemo(Action);
  if not Assigned(Memo) then
    Exit(False);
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
    Exit;
  TextControl := FocusedTextControl(Action);
  if not EditActionCanExecute(Action) then
    Exit;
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
    Exit;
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
    Exit;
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
    Action.FTerminal.Screen.Windows.Add(Dialog);
    Action.FTerminal.Screen.Windows.SetActive(Dialog);
  end else if Action.Name = 'File.SaveAs' then begin
    Dialog := TTUIFileDialog.Create(Action.FTerminal, Memo, True);
    Action.FTerminal.Screen.Windows.Add(Dialog);
    Action.FTerminal.Screen.Windows.SetActive(Dialog);
  end else if Action.Name = 'File.Save' then
    try
      Memo.SaveToFile(Memo.FileName);
    except
      on E: Exception do begin
        Dialog := TTUIFileDialog.Create(Action.FTerminal, Memo, True);
        Action.FTerminal.Screen.Windows.Add(Dialog);
        Action.FTerminal.Screen.Windows.SetActive(Dialog);
        Dialog.SetStatus(E.Message);
      end;
    end
  else
    Exit;
  Result := True;
end;

constructor TTUIFileDialog.Create(ATerminal: TTUITerminal; AEditor: TTUIMemo;
  ASaveDialog: Boolean);
var
  DialogWidth, DialogHeight, ClientWidth, ClientHeight, ButtonsBottom: SizeInt;
  ListBottom, NameLabelY, NameBoxTop, NameBoxBottom, StatusY,
    ButtonsTop: SizeInt;
  NameLabel, OpenButton, CancelButton: TTUIControl;
begin
  inherited Create(ATerminal, IfThen(ASaveDialog, 'Save File', 'Open File'));

  FEditor := AEditor;
  FPreviousFocus := ATerminal.FocusedControl;
  if Assigned(FPreviousFocus) then
    FPreviousFocus.SetFocused(False);
  FSaveDialog := ASaveDialog;
  FFinished := False;
  FPendingFileName := '';
  DialogWidth := Min(66, Max(30, ATerminal.FSurface.Bounds.Width - 2));
  DialogHeight := Min(20, Max(12, ATerminal.FSurface.Bounds.Height - 2));
  Bounds := TRect.Create(0, 0, DialogWidth - 1, DialogHeight - 1);
  Centered := True;
  FDirectory := GetCurrentDir;
  if AEditor.FileName <> '' then begin
    FDirectory := ExtractFileDir(AEditor.FileName);
    if FDirectory = '' then
      FDirectory := GetCurrentDir;
  end;
  FDirectory := ExpandFileName(FDirectory);
  ClientWidth := Bounds.Width - 1;
  ClientHeight := Bounds.Height - 1;
  ButtonsBottom := ClientHeight - 1;
  ButtonsTop := ButtonsBottom - 2;
  StatusY := ButtonsTop - 1;
  NameBoxBottom := StatusY - 1;
  NameBoxTop := NameBoxBottom - 2;
  NameLabelY := NameBoxTop - 1;
  ListBottom := Max(1, NameLabelY - 1);

  FPathLabel := TTUILabel.Create(ATerminal, '');
  FPathLabel.Bounds := TRect.Create(0, 0, ClientWidth - 1, 0);
  AddControl(FPathLabel);

  FFileList := TTUIListView.Create(ATerminal);
  FFileList.Bounds := TRect.Create(0, 1, ClientWidth - 1, ListBottom);
  AddControl(FFileList);

  NameLabel := TTUILabel.Create(ATerminal, 'File name:');
  NameLabel.Bounds := TRect.Create(0, NameLabelY, ClientWidth - 1,
    NameLabelY);
  AddControl(NameLabel);

  FNameBox := TTUITextBox.Create(ATerminal);
  FNameBox.Bounds := TRect.Create(0, NameBoxTop, ClientWidth - 1,
    NameBoxBottom);
  if ASaveDialog then
    FNameBox.Text := ExtractFileName(AEditor.FileName);
  AddControl(FNameBox);

  FStatusLabel := TTUILabel.Create(ATerminal, '');
  FStatusLabel.Bounds := TRect.Create(0, StatusY, ClientWidth - 1, StatusY);
  AddControl(FStatusLabel);

  OpenButton := TTUIButton.Create(ATerminal,
    IfThen(ASaveDialog, 'Save', 'Open'));
  OpenButton.Bounds := TRect.Create(ClientWidth - 23, ButtonsTop,
    ClientWidth - 13, ButtonsBottom);
  OpenButton.OnClick := @AcceptSelection;
  AddControl(OpenButton);

  CancelButton := TTUIButton.Create(ATerminal, 'Cancel');
  CancelButton.Bounds := TRect.Create(ClientWidth - 11, ButtonsTop,
    ClientWidth - 1, ButtonsBottom);
  CancelButton.OnClick := @CancelSelection;
  AddControl(CancelButton);

  RefreshEntries;
  if ASaveDialog then
    FNameBox.SetFocused(True)
  else
    FFileList.SetFocused(True);
end;

procedure TTUIFileDialog.RefreshEntries;
var
  Search: TSearchRec;
  SearchResult: Integer;
  Entry: TTUIFileDialogEntry;
begin
  FPathLabel.Caption := FDirectory;
  FFileList.Clear;
  SetLength(FEntries, 0);

  if ExtractFileDir(FDirectory) <> FDirectory then begin
    Entry.Name := '..';
    Entry.IsDirectory := True;
    SetLength(FEntries, Length(FEntries) + 1);
    FEntries[High(FEntries)] := Entry;
    FFileList.AddItem('[..]');
  end;

  SearchResult := FindFirst(IncludeTrailingPathDelimiter(FDirectory) + '*'{%H-},
    faAnyFile, Search);
  if SearchResult <> 0 then begin
    SetStatus('Cannot list directory: ' + FDirectory);
    Exit;
  end;
  try
    repeat
      if (Search.Name = '.') or (Search.Name = '..') then
        Continue;
      Entry.Name := Search{%H-}.Name;
      Entry.IsDirectory := (Search.Attr and faDirectory) <> 0;
      SetLength(FEntries, Length(FEntries) + 1);
      FEntries[High(FEntries)] := Entry;
      if Entry.IsDirectory then
        FFileList.AddItem('[' + Entry.Name + ']')
      else
        FFileList.AddItem(Entry.Name);
    until FindNext(Search) <> 0;
  finally
    SysUtils.FindClose(Search);
  end;
  SetStatus('');
end;

procedure TTUIFileDialog.SetStatus(const AValue: UnicodeString);
begin
  FStatusLabel.Caption := AValue;
end;

procedure TTUIFileDialog.AcceptSelection(Sender: TObject);
var
  Selected: SizeInt;
  Candidate: UnicodeString;
  ScriptEditor: TTUIMultiScriptEditor;
  NewEditor: TTUISourceCodeEditor;
begin
  Selected := FFileList.SelectedIndex;
  if (Selected >= 0) and (Selected < Length(FEntries)) and
    FEntries[Selected].IsDirectory then begin
    FDirectory := ExpandFileName(IncludeTrailingPathDelimiter(FDirectory) +
      FEntries[Selected].Name);
    FPendingFileName := '';
    RefreshEntries;
    Exit;
  end;

  if FSaveDialog then
    Candidate := FNameBox.Text
  else if FNameBox.Text <> '' then
    Candidate := FNameBox.Text
  else if (Selected >= 0) and (Selected < Length(FEntries)) then
    Candidate := FEntries[Selected].Name
  else begin
    SetStatus('Select a file or enter a file name.');
    Exit;
  end;

  if Candidate = '' then begin
    SetStatus('Enter a file name.');
    Exit;
  end;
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
        SetStatus('File exists; press Save again to overwrite.');
        Exit;
      end;
      FEditor.SaveToFile(Candidate);
    end else begin
      if not FileExists(Candidate) then begin
        SetStatus('File not found: ' + Candidate);
        Exit;
      end;
      ScriptEditor := ScriptContainerForMemo(FEditor);
      if Assigned(ScriptEditor) then begin
        NewEditor := ScriptEditor.AddScript(ExtractFileName(Candidate));
        if not Assigned(NewEditor) then
          raise Exception.Create('Unable to open file in a new tab.');
        try
          NewEditor.LoadFromFile(Candidate);
        except
          ScriptEditor.RemoveScript(ScriptEditor.TabCount - 1);
          raise;
        end;
        NewEditor.ClearChildFocus;
        NewEditor.SetFocused(True);
        FPreviousFocus := NewEditor;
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
  inherited Close;
  if FFinished then
    Exit;
  FFinished := True;
  Component := FPreviousFocus;
  while Assigned(Component) and not (Component is TTUIWindow) do
    Component := Component.Parent;
  if Assigned(FPreviousFocus) and Assigned(Component) and
    (TTUIWindow(Component) = FTerminal.Screen.Windows.ActiveWindow) then
    FPreviousFocus.SetFocused(True);
end;

function TTUIFileDialog.ProcessEvent(var AEvent: TTUIEvent): Boolean;
begin
  if AEvent.Kind = teKeyPressed then begin
    if AEvent.Key = #27 then begin
      Finish;
      Exit(True);
    end else if AEvent.Key = #13 then begin
      AcceptSelection(Self);
      Exit(True);
    end;
  end;
  Result := inherited ProcessEvent(AEvent);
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
  FPopupMenusManager.Free;
  FWindowManager.Free;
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
begin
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
    Exit(False);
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
        r.Contains(FTerminal.FMousePosition)], FForeground,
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
          FForeground, ItemBackground(
            @FOverflowItems = FTerminal.FScreen.PopupMenusManager.CurrentItems)),
        staCenter, stlCenter
      );

      break;
    end;

    ASurface.WriteText(
      ' ' + FItems.Items[i].Caption + ' ',
      r,
      TTUIPixel.Create(#0, MITextStyle[MouseInRect or IsPopupActive],
        FForeground, ItemBackground(IsPopupActive)),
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
  FBounds := TRect.Empty;
end;

procedure TTUIMainMenu.Paint(constref ASurface: TTUISurface);
begin
  inherited Paint(ASurface);

  DrawMenuBar(ASurface);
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
  i: SizeInt;
  MaxItemWidth: SizeInt = 0;
begin
  for i := Low(FCurrentItems^.Items) to High(FCurrentItems^.Items) do begin
    if (i < FScrollPosition) or not FCurrentItems^.Items[i].Visible then
      continue;

    MaxItemWidth := Max(MaxItemWidth,
      Length(FCurrentItems^.Items[i].Caption +
        ShortcutAsText(FCurrentItems^.Items[i].Shortcut)) +
        Ord(Length(FCurrentItems^.Items[i].FSubItems.Items) > 0));
  end;

  FBounds.Width := Min(MaxItemWidth + 6, FTerminal.FSurface.Bounds.Width div 2);
  FBounds.Height := EnsureRange(Length(FCurrentItems^.Items), 1, FTerminal.FSurface.Bounds.Height div 3 * 2) + 1;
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

  if FCurrentItems^.Items[AID].FBounds.Bottom < FBounds.Top + 1 then begin
    FScrollPosition := -FCurrentItems^.Items[AID].FBounds.Top + 1;
    RecalculateItemsBounds;
  end else if FCurrentItems^.Items[AID].FBounds.Top >= FBounds.Bottom then begin
    FScrollPosition := FCurrentItems^.Items[AID].FBounds.Top + FScrollPosition - FBounds.Bottom + 1;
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

  if (FScrollPosition + 1) + (FBounds.Height - 2) < FVisibleItemsCount then begin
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

      if FCurrentItems^.Items[i].Enabled then
        px.Foreground := FTerminal.Theme.MenuSelectedBackground.AutoLight(-75)
      else
        px.Foreground := FTerminal.Theme.MenuDisabledForeground;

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
  if (FScrollPosition + 1) + (FBounds.Height - 2) >= FVisibleItemsCount then
    exit;

  Inc(FScrollPosition);
  RecalculateItemsBounds;
  Invalidate;
end;

procedure TTUIPopupMenusManager.ScrollDown;
begin
  if FScrollPosition <= 0 then
    exit;

  Dec(FScrollPosition);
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
type
  TParseState = (psNormal, psEsc, psCSI);
var
  State: TParseState = psNormal;
  TermParam: array[0..3] of Integer;
  TermParamCount: Integer;
  i: Integer;
  C: UnicodeChar;
  Event: TTUIEvent;
  Btn: Integer;

  procedure ResetCSI; inline;
  begin
    TermParam[0] := 0;
    TermParam[1] := 0;
    TermParam[2] := 0;
    TermParamCount := 0;
  end;

  function GetCSIShiftState: TShiftState;
  var
    Modifier: Integer;
  begin
    Result := [];
    if TermParamCount = 0 then
      exit;
    Modifier := TermParam[TermParamCount] - 1;
    if (Modifier and 1) <> 0 then
      Include(Result, ssShift);
    if (Modifier and 2) <> 0 then
      Include(Result, ssAlt);
    if (Modifier and 4) <> 0 then
      Include(Result, ssCtrl);
  end;

begin
  ResetCSI;

  for i := 0 to High(FBuffer) do begin
    C := FBuffer[i];
    if C = #0 then
      break;

    case State of
      psNormal:
        case C of
          #27:
            State := psEsc;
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
      psEsc:
        begin
          if C = '[' then begin
            State := psCSI;
            ResetCSI;
          end else begin
            Event.Kind := teKeyPressed;
            Event.Key := C;
            Event.ShiftState := [ssAlt];
            PushEvent(Event);
            State := psNormal;
          end;
        end;
      psCSI:
        begin
          if C = '<' then begin
            ResetCSI;
            continue;
          end;

          if (C >= '0') and (C <= '9') then
          begin
            TermParam[TermParamCount] := TermParam[TermParamCount] * 10 + (Ord(C) - 48);
            continue;
          end;

          if C = ';' then begin
            if TermParamCount < 2 then
              Inc(TermParamCount);
            continue;
          end;

          case C of
            'A', 'B', 'C', 'D':
              begin
                Event.Kind := teKeyPressed;
                Event.ShiftState := GetCSIShiftState;

                case C of
                  'A': Event.Key := #$F700;
                  'B': Event.Key := #$F701;
                  'C': Event.Key := #$F702;
                  'D': Event.Key := #$F703;
                end;

                PushEvent(Event);
                State := psNormal;
              end;
            'H', 'F':
              begin
                Event.Kind := teKeyPressed;
                Event.ShiftState := GetCSIShiftState;
                if C = 'H' then
                  Event.Key := #36
                else
                  Event.Key := #35;
                PushEvent(Event);
                State := psNormal;
              end;
            '~':
              begin
                Event.Kind := teKeyPressed;
                Event.ShiftState := GetCSIShiftState;

                case TermParam[0] of
                  1, 7: Event.Key := #36;
                  4, 8: Event.Key := #35;
                  2: Event.Key := #45;
                  3: Event.Key := #46;
                  5: Event.Key := #33;
                  6: Event.Key := #34;
                  11..24:
                    Event.Key := Chr(112 + (TermParam[0] - 11));
                end;

                PushEvent(Event);
                State := psNormal;
              end;
            'M', 'm':
              begin
                Btn := TermParam[0];

                Event.MousePosition.X := TermParam[1] - 1;
                Event.MousePosition.Y := TermParam[2] - 1;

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
                State := psNormal;
              end;
            't':
              if TermParam[0] = 8 then begin
                FScreen.ApplyTerminalSize(TermParam[2], TermParam[1]);
                State := psNormal;
              end;
            else
              State := psNormal;
          end;
        end;
    end;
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

  ConsoleWrite(AEC_HIDE_CURSOR);
  FSurface.Flush;
  ConsoleWrite(AEC_RESET);

  UpdateCursor;
  ConsoleWrite(AEC_SHOW_CURSOR);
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
