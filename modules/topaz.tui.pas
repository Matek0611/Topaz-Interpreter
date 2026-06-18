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
    ssMenuSeparatorLeft, ssMenuSeparatorRight, ssMenuMoreLine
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
    #$255F, #$2562, #$254D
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

  TTUIComponent = class;
  TTUIComponents = array of TTUIComponent;

  { TTUIComponent }

  TTUIComponent = class
  private
    FBounds: TRect;
    FChildren: TTUIComponents;
    FHandlesExternalEvents: Boolean;
    FStates: TTUIComponentStates;
    FVisible: Boolean;

    procedure SetStates(AValue: TTUIComponentStates);
    procedure SetVisible(AValue: Boolean);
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
    property Visible: Boolean read FVisible write SetVisible;
    property Bounds: TRect read FBounds write FBounds;
    property States: TTUIComponentStates read FStates write SetStates;
    property HandlesExternalEvents: Boolean read FHandlesExternalEvents write FHandlesExternalEvents;
  end;

  TTUIActionList = class;
  TTUIActionExecuteEvent = function(AObject: TObject): Boolean;

  { TTUIAction }

  TTUIAction = class
  private
    FCaption: UnicodeString;
    FChecked: Boolean;
    FEnabled: Boolean;
    FOnExecute: TTUIActionExecuteEvent;
    FShortcut: TShortCut;
    FVisible: Boolean;
  public
    constructor Create(ACaption: UnicodeString = 'New Action';
      AOnExecute: TTUIActionExecuteEvent = nil; AShortcut: TShortCut = 0;
      AVisible: Boolean = True; AEnabled: Boolean = True;
      AChecked: Boolean = False); virtual;

    property Caption: UnicodeString read FCaption write FCaption;
    property OnExecute: TTUIActionExecuteEvent read FOnExecute write FOnExecute;
    property Shortcut: TShortCut read FShortcut write FShortcut;
    property Visible: Boolean read FVisible write FVisible;
    property Enabled: Boolean read FEnabled write FEnabled;
    property Checked: Boolean read FChecked write FChecked;
  end;

  { TTUIActionList }

  TTUIActionList = class
  public type
    TActions = class(specialize TFPGObjectList<TTUIAction>);
  private
    FList: TActions;
  public
    constructor Create;
    destructor Destroy; override;

    function AddAction(AValue: TTUIAction): TTUIAction;
  end;

  TTUIMainMenu = class;
  TTUIPopupMenusManager = class;

  { TTUIScreen }

  TTUIScreen = class(TTUIComponent)
  private
    FMainMenu: TTUIMainMenu;
    FPattern: TTUIPixel;
    FPopupMenusManager: TTUIPopupMenusManager;
  public
    constructor Create(const ATerminal: TTUITerminal); override;
    destructor Destroy; override;

    procedure FitTerminalSize;

    function ProcessEvent(var AEvent: TTUIEvent): Boolean; override;

    procedure Paint(constref ASurface: TTUISurface); override;
    procedure Resize(AWidth, AHeight: Integer); override;

    property Visible: Boolean read FVisible;
    property Pattern: TTUIPixel read FPattern write FPattern;
    property MainMenu: TTUIMainMenu read FMainMenu;
    property PopupMenusManager: TTUIPopupMenusManager read FPopupMenusManager;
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

  { TTUIMenu }

  TTUIMenu = class(TTUIComponent)
  private
    FItems: TTUIMenuItems;
  protected
    FBackground: TTUIColor;
    FForeground: TTUIColor;

    procedure DrawMenuBar(constref ASurface: TTUISurface);
  public
    constructor Create(const ATerminal: TTUITerminal); override;
    destructor Destroy; override;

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
  protected
    function FindMenuItem(const APt: TPoint; out AItemRect: TRect): SizeInt;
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
  protected
    procedure RecalculateAll; inline;
    procedure RecalculateFormBounds;
    procedure RecalculateItemsBounds;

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
    FActions: TTUIActionList;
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
    property Actions: TTUIActionList read FActions;
  end;

implementation

uses
  Topaz.SourceUtils;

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
end;

procedure TTUISurface.Resize(const AWidth, AHeight: LongInt);
begin
  if AWidth >= 0 then
    Bounds.Width := AWidth;
  if AHeight >= 0 then
    Bounds.Height := AHeight;

  if (AWidth >= 0) or (AHeight >= 0) then
    SetLength(Content, AWidth * AHeight);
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
  {$ifdef Windows}
  Res: UnicodeString = '';
  {$endif}
begin
  for y := 0 to Bounds.Height - 1 do
    for x := 0 to Bounds.Width - 1 do
      {$ifndef Windows}
      ConsoleWrite(Content[y * Bounds.Width + x].AsEscapeSequence());
      {$else}
        Res += Content[y * Bounds.Width + x].AsEscapeSequence();
      ConsoleWrite(Res);
      {$endif}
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
  if (AX < 0) or (AY < 0) or (AX > Bounds.Right) or (AY > Bounds.Bottom) then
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
  StartIndex: LongInt;
begin
  if (ARect.Left > ARect.Right) or (ARect.Top > ARect.Bottom) then
    exit;

  ARect.Left := EnsureRange(ARect.Left, 0, Bounds.Width - 1);
  ARect.Top := EnsureRange(ARect.Top, 0, Bounds.Height - 1);
  ARect.Right := EnsureRange(ARect.Right, ARect.Left, Bounds.Width - 1);
  ARect.Bottom := EnsureRange(ARect.Bottom, ARect.Top, Bounds.Height - 1);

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
  i: SizeInt;
  r: TRect;
  TextColor: TTUIColor;
begin
  r := TRect.Create(AOfRect.Left + 1, AOfRect.Top + 1, AOfRect.Right + 1, AOfRect.Bottom + 1);
  TextColor := AColor.AutoLight(-25);

  if r.Bottom < Bounds.Bottom then
    for i := r.Left to r.Right do
      with Content[r.Bottom * Bounds.Width + i] do begin
        Background := AColor;
        Foreground := TextColor;
      end;

  for i := r.Top to Min(r.Bottom, Bounds.Bottom) - 1 do
    with Content[i * Bounds.Width + AOfRect.Right + 1] do begin
      Background := AColor;
      Foreground := TextColor;
    end;

  FChangedBounds.Union(r);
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
  VisibleLen: Integer;
  UnderlineNext: Boolean;
  IsLastLine: Boolean;
  P: PTUIPixel;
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
  if (TextLen = 0) or (ARect.Width <= 0) or (ARect.Height <= 0) then
    exit;

  SurfWidth := Bounds.Width;

  case ATextLayout of
    stlTop:    StartY := ARect.Top;
    stlCenter: StartY := ARect.Top + (ARect.Height div 2);
    stlBottom: StartY := ARect.Bottom - 1;
  end;

  if (StartY < 0) or (StartY >= Bounds.Height) then
    exit;

  TextIndex := 1;
  LineIndex := 0;

  while (TextIndex <= TextLen) and (LineIndex < ARect.Height) and (StartY + LineIndex >= Bounds.Top) do begin
    IsLastLine := (LineIndex = ARect.Height - 1);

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

    if (StartX < 0) or (StartX >= Bounds.Width) then
      break;

    P := @Content[(StartY + LineIndex) * SurfWidth + StartX];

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

      P^ := APixel;
      Inc(P);
      Inc(Drawn);
      Inc(TextIndex);

      APixel.TextStyles := APixel.TextStyles - [ptsUnderline];
    end;

    if AUseEllipsis and IsLastLine and (TextIndex <= TextLen) then begin
      Dec(P);
      APixel.Code := EllipsisChar;
      P^ := APixel;
    end;

    Inc(LineIndex);
  end;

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
  FTerminal.FSurface.UpdateFrame(@Paint, FTerminal);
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
  //
end;

{ TTUIAction }

constructor TTUIAction.Create(ACaption: UnicodeString;
  AOnExecute: TTUIActionExecuteEvent; AShortcut: TShortCut; AVisible: Boolean;
  AEnabled: Boolean; AChecked: Boolean);
begin
  inherited Create;

  FCaption := ACaption;
  FOnExecute := AOnExecute;
  FShortcut := AShortcut;
  FVisible := AVisible;
  FEnabled := AEnabled;
  FChecked := AChecked;
end;

{ TTUIActionList }

constructor TTUIActionList.Create;
begin
  inherited Create;

  FList := TActions.Create(True);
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

  FList.Add(AValue);
end;

{ TTUIScreen }

constructor TTUIScreen.Create(const ATerminal: TTUITerminal);
begin
  inherited Create(ATerminal);

  FPattern := TTUIPixel.Create(' ', [], TTUIColor.Create(21, 20, 26), TTUIColor.Create(250, 250, 250));
  FMainMenu := TTUIMainMenu.Create(ATerminal);
  FPopupMenusManager := TTUIPopupMenusManager.Create(ATerminal);
end;

destructor TTUIScreen.Destroy;
begin
  FPopupMenusManager.Free;
  FMainMenu.Free;

  inherited Destroy;
end;

procedure TTUIScreen.FitTerminalSize;
var
  NewWidth, NewHeight: Integer;
  Event: TTUIEvent;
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

  if (NewWidth <= 0) or (NewHeight <= 0) or ((FTerminal.FSurface.Bounds.Width = NewWidth) and
    (FTerminal.FSurface.Bounds.Height = NewHeight)) then exit;

  FTerminal.FSurface.Bounds.Width := NewWidth;
  FTerminal.FSurface.Bounds.Height := NewHeight;
  FTerminal.FSurface.Resize(NewWidth, NewHeight);

  Event.Kind := teResized;
  Event.Width := NewWidth;
  Event.Height := NewHeight;
  FTerminal.PushEvent(Event);
end;

function TTUIScreen.ProcessEvent(var AEvent: TTUIEvent): Boolean;
begin
  {$B+}
  Result := inherited ProcessEvent(AEvent) or FMainMenu.ProcessEvent(AEvent)
    or FPopupMenusManager.ProcessEvent(AEvent);
  {$B-}
end;

procedure TTUIScreen.Paint(constref ASurface: TTUISurface);
begin
  inherited Paint(ASurface);

  ASurface.FillRect(ASurface.ClipRect, FPattern);

  if FMainMenu.Visible then
    FMainMenu.Draw(ASurface);

  FPopupMenusManager.Draw(ASurface);
end;

procedure TTUIScreen.Resize(AWidth, AHeight: Integer);
begin
  inherited Resize(AWidth, AHeight);

  FMainMenu.Resize(AWidth, AHeight);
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

procedure TTUIMenu.DrawMenuBar(constref ASurface: TTUISurface);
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
    if not Assigned(FTerminal.FScreen.PopupMenusManager.CurrentItems) or (Length(FItems.Items[i].FSubItems.Items) < 1) then
      exit(False);

    Result := @FItems.Items[i].FSubItems = FTerminal.FScreen.PopupMenusManager.CurrentItems;
  end;

  function ItemLength: SizeInt;
  begin
    Result := Length(FItems.Items[i].Caption) - CountSingleAmpersands(FItems.Items[i].Caption) + 2;
  end;

begin
  Px := TTUIPixel.Create(' ', [], FForeground, FBackground);

  ASurface.FillRect(FBounds, Px);
  x := 1;

  for i := Low(FItems.Items) to High(FItems.Items) do begin
    if not FItems.Items[i].Visible then
      continue;

    r := TRect.Create(FBounds.Left + x, FBounds.Top, FBounds.Left + x + ItemLength, FBounds.Top + 1);

    if r.Right + 3 > FBounds.Right then begin
      r := TRect.Create(FBounds.Right - 2, FBounds.Top, FBounds.Right, FBounds.Top + 1);

      ASurface.WriteText(
        TUISpecialSymbols[ssMoreArrow],
        r,
        TTUIPixel.Create(#0, MITextStyle[MouseInRect or IsPopupActive], FForeground, FBackground.AutoLight(MITitleBG[IsPopupActive])),
        staCenter, stlCenter
      );

      break;
    end;

    ASurface.WriteText(
      ' ' + FItems.Items[i].Caption + ' ',
      r,
      TTUIPixel.Create(#0, MITextStyle[MouseInRect or IsPopupActive], FForeground, FBackground.AutoLight(MITitleBG[IsPopupActive])),
      staCenter, stlCenter
    );
    x += 1 + ItemLength;
  end;
end;

constructor TTUIMenu.Create(const ATerminal: TTUITerminal);
begin
  inherited Create(ATerminal);

  FItems.Init;
  FBackground := TTUIColor.Create(238, 238, 238);
  FForeground := TTUIColor.Create(20, 20, 20);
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
begin
  Result := -1;
  x := 1;

  for i := Low(FItems.Items) to High(FItems.Items) do begin
    if not FItems.Items[i].Visible or (FItems.Items[i].Caption = '-') then
      continue;

    r := TRect.Create(FBounds.Left + x, FBounds.Top, FBounds.Left + x + Length(FItems.Items[i].Caption), FBounds.Top + 1);

    if r.Right + 3 > FBounds.Right then begin
      r := TRect.Create(FBounds.Right - 2, FBounds.Top, FBounds.Right, FBounds.Top + 1);

      if RectContains(r, APt) then begin
        AItemRect := r;
        exit(i);
      end;

      break;
    end;

    if RectContains(r, APt) then begin
      AItemRect := r;
      exit(i);
    end;

    x += 2 + Length(FItems.Items[i].Caption);

    if APt.X < r.Right then
      break;
  end;
end;

constructor TTUIMainMenu.Create(const ATerminal: TTUITerminal);
begin
  inherited Create(ATerminal);

  FActiveMenuItem := -1;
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

  NewItemID := FindMenuItem(AMousePosition, ItemR);

  if NewItemID > -1 then begin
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
begin
  inherited MouseMove(AMousePosition, AMouseButton, AMouseWheel);

  Refresh;
end;

procedure TTUIMainMenu.Resize(AWidth, AHeight: Integer);
begin
  inherited Resize(AWidth, AHeight);

  Bounds := TRect.Create(0, 0, AWidth, 0);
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

    MaxItemWidth := Max(MaxItemWidth, Length(FCurrentItems^.Items[i].Caption + ShortcutAsText(FCurrentItems^.Items[i].Shortcut)));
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
  if ((AID <> FHighlightedItem) and not HighlightItem(AID)) or not FCurrentItems^.Items[AID].Enabled then
    exit;

  Item := FCurrentItems^.Items[AID];
  Hide;
  Item.Execute;
end;

constructor TTUIPopupMenusManager.Create(const ATerminal: TTUITerminal);
begin
  inherited Create(ATerminal);

  FBounds := InvisibleRect;
  FCurrentItems := nil;
  FForeground := TTUIColor.Create(20, 20, 20);
  FBackground := TTUIColor.Create(220, 220, 220);

  HandlesExternalEvents := True;
end;

procedure TTUIPopupMenusManager.Paint(constref ASurface: TTUISurface);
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
      px.Background := FTerminal.Accent;

      if FCurrentItems^.Items[i].Enabled then
        px.Foreground := FTerminal.Accent.AutoLight(-75)
      else
        px.Background := FBackground.AutoLight(15);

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
  else if AKey = #38 then
    HighlightItem(FindItemAbove)
  else if AKey = #40 then
    HighlightItem(FindItemBelow);
end;

procedure TTUIPopupMenusManager.MouseDown(AMousePosition: TPoint;
  AMouseButton: TTUITerminalMouseButtons; AMouseWheel: TTUITerminalMouseWheels);
begin
  inherited MouseDown(AMousePosition, AMouseButton, AMouseWheel);

  if not RectContains(FBounds, AMousePosition) then begin
    if not RectContains(FTerminal.FScreen.MainMenu.Bounds, AMousePosition) then
      Hide;
    exit;
  end;

  SelectItem(GetItemAt(AMousePosition));
end;

procedure TTUIPopupMenusManager.MouseMove(AMousePosition: TPoint;
  AMouseButton: TTUITerminalMouseButtons; AMouseWheel: TTUITerminalMouseWheels);
var
  ID: SizeInt;
begin
  inherited MouseMove(AMousePosition, AMouseButton, AMouseWheel);

  ID := GetItemAt(AMousePosition);
  if FHighlightedItem > -1 then
    HighlightItem(ID);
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
  if not Assigned(AItems) then
    exit;

  FCurrentItems := AItems;
  FCurrentParent := nil;
  FScrollPosition := 0;
  FHighlightedItem := 0;
  FBounds := TRect.Create(AX, AY, AX, AY);

  RecalculateAll;
  Invalidate;
end;

procedure TTUIPopupMenusManager.Hide;
begin
  if not Assigned(FCurrentItems) then
    exit;

  FCurrentItems := nil;
  FBounds := InvisibleRect;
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

  SetConsoleMode(HIn, ENABLE_EXTENDED_FLAGS or ENABLE_VIRTUAL_TERMINAL_INPUT);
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
                Event.ShiftState := [];

                case C of
                  'A': Event.Key := #38;
                  'B': Event.Key := #40;
                  'C': Event.Key := #39;
                  'D': Event.Key := #37;
                end;

                PushEvent(Event);
                State := psNormal;
              end;
            '~':
              begin
                Event.Kind := teKeyPressed;
                Event.ShiftState := [];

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
                Event.Kind := teResized;
                Event.Height := TermParam[1];
                Event.Width  := TermParam[2];
                PushEvent(Event);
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
  Next: Integer;
begin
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

  FSurface := TTUISurface.Create;
  FActions := TTUIActionList.Create;
  FScreen := TTUIScreen.Create(Self);
  FRawMode.Init;

  FCursorPosition := TPoint.Zero;

  FQueueHead := 0;
  FQueueTail := 0;

  FAccent := TTUIColor.Create(255, 124, 0);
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

  ConsoleWrite(AEC_CLEAR_SCROLLBACK + AEC_HIDE_CURSOR + AEC_RESET_CURSOR);
  FSurface.Flush;
  ConsoleWrite(AEC_RESET);

  UpdateCursor;
  ConsoleWrite(AEC_SHOW_CURSOR);
end;

procedure TTUITerminal.Start;
var
  Event: TTUIEvent;
begin
  FRunning := True;
  FNeedsRepaint := True;

  FRawMode.Enabled := True;
  try
    while FRunning do begin
      FScreen.FitTerminalSize;

      if ConsoleReadBuffer(FBuffer) then
        Update;

      while PopEvent(Event) do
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

end.

