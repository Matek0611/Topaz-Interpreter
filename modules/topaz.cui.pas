unit Topaz.CUI;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}
{$macro on}
{$WARN 3031 off : Values in enumeration types have to be ascending}
{$WARN 4104 off : Implicit string type conversion from "$1" to "$2"}

interface

uses
  {$ifdef Windows}Windows,{$endif}
  {$ifdef Unix}termio,{$endif}
  Classes, SysUtils, Types, Math,
  Topaz.SourceUtils, Topaz.FastContainers;

{$define ESC := #$1B}
{$define CSI := ESC'['}

type

  TMouseButton = (mbLeft, mbRight, mbMiddle, mbExtra1, mbExtra2);

  TTCUIControlStatus = set of (csHovering, csPressing);

  TTCUIControlState = (
    csNormal,
    csFocused, csInactive,
    csHovered, csPressed
  );

  TTCUIBasicColor = 0..16;

  TTCUINamedBasicColor = (
    bcBlack, bcDarkBlue, bcDarkGreen, bcTeal, bcDarkRed, bcMagenta, bcOlive,
    bcSilver, bcGray, bcBlue, bcGreen, bcAqua, bcRed, bcPink, bcYellow, bcWhite,
    bcTransparent = $10
  );

  TTCUIColorLevel = (clNone, cl16, cl256, clTrueColor);

  { TTCUIColor }

  TTCUIColor = packed record
  strict private {%H-}class var
    FSystemLevel: TTCUIColorLevel;
  public
    constructor Create(ABasic: TTCUIBasicColor);
    constructor Create(AStandard: Byte);
    constructor Create(ARed, AGreen, ABlue: Byte);

    function IsTransparent: Boolean;
    class function Transparent: TTCUIColor; static;

    function AsEscapeSequence(ABackground: Boolean = False): UnicodeString;

    class property SystemLevel: TTCUIColorLevel read FSystemLevel;
  public
  case Level: TTCUIColorLevel of
    clNone: ();
    cl16: (Basic: TTCUIBasicColor);
    cl256: (Standard: Byte);
    clTrueColor: (Red, Green, Blue: Byte);
  end;

const
  csSelected = csPressed;
  TCUINoneColor: TTCUIColor = (Level: clNone{%H-});

  operator =(A, B: TTCUIColor): Boolean;
  operator :=(AName: TTCUINamedBasicColor): TTCUIBasicColor;
  operator :=(AValue: TTCUIBasicColor): TTCUINamedBasicColor;
  operator :=(AValue: TTCUIColor): TTCUIBasicColor;
  operator :=(AValue: TTCUIBasicColor): TTCUIColor;

  function DetermineSystemColorLevel: TTCUIColorLevel;

type

  { TTCUIColorSet }

  TTCUIColorSet = packed record
  public
    Foreground, Background: TTCUIColor;
  public
    constructor Create(AForeground, ABackground: TTCUIColor);

    function IsTransparent: Boolean;

    class function Transparent: TTCUIColorSet; static;
    class function Monochromatic: TTCUIColorSet; static;
  end;

  TTCUIControlStateColors = array[TTCUIControlState] of TTCUIColorSet;

const
  TCUIEmptyColorSet: TTCUIColorSet = (
    Foreground: (Level: clNone{%H-});
    Background: (Level: clNone{%H-})
  );

type

  { TTCUIChar }

  TTCUIChar = packed record
  public
    Code: UnicodeChar;
    Color: TTCUIColorSet;
  public
    constructor Create(ACode: UnicodeChar; AColor: TTCUIColorSet);

    procedure Change(ACode: UnicodeChar; AColor: TTCUIColorSet);

    class operator =(A, B: TTCUIChar): Boolean;
    class operator :=(AValue: UnicodeChar): TTCUIChar;
    class operator :=(AValue: TTCUIChar): UnicodeChar;
  end;

  PTCUIChar = ^TTCUIChar;
  TTCUIChars = array of TTCUIChar;
  TTCUICharOffsets = array of PTCUIChar;

  { TTCUICharBuffer }

  TTCUICharBuffer = class(specialize TTopazList<TTCUIChar>)

  end;

  { TTCUICursor }

  TTCUICursor = packed record
  public
    Position: TPoint;
    Visible: Boolean;
  public
    constructor Create(APosition: TPoint; AVisible: Boolean = True);
  end;

  { TTCUIClip }

  TTCUIClip = packed record
  public
    ScreenPosition: TPoint;
    Bounds: TRect;
    Visible: Boolean;
  public
    constructor Create(AScreenPos: TPoint; ABounds: TRect; AVisible: Boolean = True);

    procedure Reset;
    procedure Update(AX, AY, AWidth, AHeight: Integer); overload;
    procedure Update(constref AParent: TTCUIClip; AX, AY, AWidth, AHeight: Integer); overload;
  end;

  TTCUITextParamsFlag = (
    pfMultiline, pfUseColors, pfShowShortcut, pfWidthClip, pfWidthTextFit,
    pfWrap
  );
  TTCUITextParamsFlags = set of TTCUITextParamsFlag;

  { TTCUITextParams }

  TTCUITextParams = packed record
  public
    Position: TPoint;
    Flags: TTCUITextParamsFlags;
    Width: Integer;
    Align: TAlignment;
    VerticalAlign: TVerticalAlignment;
    Color: TTCUIColorSet;
    ShortcutKeyPosition: Integer;
    ShortcutKeyColor: TTCUIColorSet;
  public
    constructor Create(APosition: TPoint; AFlags: TTCUITextParamsFlags = [];
      AWidth: Integer = 0; AAlign: TAlignment = taLeftJustify;
      AVerticalAlign: TVerticalAlignment = taVerticalCenter;
      AShortcutKeyPosition: Integer = -1);
  end;

  { TTCUIDrawTextInfo }

  TTCUIDrawTextInfo = packed record
  public

  end;

  TTCUILineType = (
    ltSimple,
    ltSingle, ltSingleRounded, ltSingleHeavy,
    ltDashed, ltDashedHeavy,
    ltDouble
  );

  TTCUILinePosition = (
    lpTopLeft, lpTop, lpTopRight, lpRight, lpBottomRight, lpBottom,
    lpBottomLeft, lpLeft
  );

  TTCUISpecialSymbol = (
    ssEmpty, ssShadeLight, ssShadeMedium, ssShadeDark, ssFill,
    ssMenu, ssClose, ssMaximize, ssRestore,
    ssCheckboxOff, ssCheckboxOn, ssRadioOff, ssRadioOn,
    ssArrowLeft, ssArrowTop, ssArrowRight, ssArrowBottom

  );

  { TTCUIRenderer }

  TTCUIRenderer = class
  protected
    FChars: TTCUIChars;
    FOffsets: TTCUICharOffsets;
    FCursor: TTCUICursor;
    FWidth: Integer;
    FHeight: Integer;
    FTranslation: TPoint;
    FClip: TTCUIClip;
    FLastClip: TTCUIClip;
    FClipCopied: Boolean;
  public
    constructor Create;

    function ShowCursor(APos: TPoint): Boolean; overload;
    function ShowCursor(AX, AY: Integer): Boolean; overload;
    procedure HideCursor;
    function Visible: Boolean;

    function ReadCharacter(AX, AY: Integer; var AChar: TTCUIChar): Boolean;
    function WriteCharacter(AX, AY: Integer; ACode: UnicodeChar;
      AColor: TTCUIColorSet): Boolean;
    function WriteSpecialSymbol(AX, AY: Integer; ASymbol: TTCUISpecialSymbol;
      AColor: TTCUIColorSet): Boolean; inline;
    procedure WriteText(const AText: UnicodeString; constref AParams: TTCUITextParams);

    procedure ResetClip; inline;
    procedure UpdateClipRect(ARect: TRect); inline;
    procedure UpdateClipMargins(AMargins: TRect); inline;
    procedure Draw(AX, AY: Integer; ARenderer: TTCUIRenderer; AColor: TTCUIColorSet);

    procedure ClearSurface(ACode: UnicodeChar; AColor: TTCUIColorSet);
    procedure Clear(ACode: UnicodeChar; AColor: TTCUIColorSet);

    procedure FillRect(ARect: TRect; AChar: TTCUIChar);
    procedure StrokeRect(ARect: TRect; AColor: TTCUIColorSet; ALineType: TTCUILineType);
    procedure Rectangle(ARect: TRect; AFill: TTCUIChar; ABorderColor: TTCUIColorSet;
      ALineType: TTCUILineType); inline;
  end;

  { TTCUISurface }

  TTCUISurface = class(TTCUIRenderer)
  public
    procedure Recreate(AWidth, AHeight: Integer; AFill: TTCUIChar);
    procedure Resize(AWidth, AHeight: Integer; AFill: TTCUIChar);
    procedure Reset; inline;

    procedure ClearClip;
    procedure UpdateAbsoluteClip(constref AClip: TTCUIClip);
    procedure ExtendClip(AAmount: Integer);
    procedure ExtendClipCorner;

    procedure DarkenScreen;
    procedure LightenScreen;

    property Chars: TTCUIChars read FChars;
    property Cursor: TTCUICursor read FCursor;
    property Width: Integer read FWidth;
    property Height: Integer read FHeight;
    property Translation: TPoint read FTranslation write FTranslation;
  end;

  TTCUITerminalEventKind = (
    teNone,
    teKeyPressed, teShiftStateChanged,
    teMouseDown, teMouseUp, teMouseMove, teMouseWheel, teMouseDblClick,
    teResized,
    teInvalidate, teClosed
  );

  TTCUITerminalMouseWheel = (mwUp, mwDown, mwLeft, mwRight);

  { TTCUITerminalEvent }

  TTCUITerminalEvent = packed record
  public
    case Kind: TTCUITerminalEventKind of
      teNone, teClosed: ();
      teKeyPressed, teShiftStateChanged:
        (Character: UnicodeChar; ShiftState: TShiftState; Key: Word);
      teMouseDown, teMouseUp, teMouseMove, teMouseWheel, teMouseDblClick:
        (MousePosition: TPoint; MouseButton: set of TMouseButton;
        MouseWheel: set of TTCUITerminalMouseWheel);
      teResized: (Width, Height: Integer);
  end;

  { TTCUICustomTerminal }

  TTCUICustomTerminal = class
  private
    FCurrentSurface: TTCUISurface;
    FInitialized: Boolean;
    FLastCursorPosition: TPoint;
    FLastCursorVisible: Boolean;
    FMemorySurface: TTCUISurface;
  protected
    procedure Uninitialize; virtual;
  public
    constructor Create; virtual;
    destructor Destroy; override;

    function Initialize: Boolean; virtual;
    procedure FlushScreen; overload; virtual;
    procedure FlushScreen(ARect: TRect); overload; virtual;
    function UpdateCursor: Boolean; virtual;
    procedure RetrieveTerminalEvent(var AEvent: TTCUITerminalEvent); virtual;

    procedure Update; virtual;

    property LastCursorPosition: TPoint read FLastCursorPosition;
    property LastCursorVisible: Boolean read FLastCursorVisible;
    property MemorySurface: TTCUISurface read FMemorySurface;
    property CurrentSurface: TTCUISurface read FCurrentSurface;
    property Initialized: Boolean read FInitialized;
  end;

  {$ifndef Windows}

  { TTCUIVirtualTerminal }

  TTCUIVirtualTerminal = class(TTCUICustomTerminal)
  protected
    procedure Uninitialize; override;
  public
    constructor Create; override;

    function Initialize: Boolean; override;
    procedure FlushScreen; overload; override;
    procedure FlushScreen(ARect: TRect); overload; override;
    function UpdateCursor: Boolean; override;
    procedure RetrieveTerminalEvent(var AEvent: TTCUITerminalEvent); override;
  end;

  {$else}

  { TTCUIWindowsTerminal }

  TTCUIWindowsTerminal = class(TTCUICustomTerminal)
  private
    FConsoleBuffer: array of CHAR_INFO;
    FMemoryStdMode: DWORD;
    FLastMousePos: TPoint;
    FShiftState: TShiftState;

    function ResizeConsoleBuffer(AWidth, AHeight: Integer): Boolean;
  protected
    procedure Uninitialize; override;
  public
    constructor Create; override;

    function Initialize: Boolean; override;
    procedure FlushScreen; overload; override;
    procedure FlushScreen(ARect: TRect); overload; override;
    function UpdateCursor: Boolean; override;
    procedure RetrieveTerminalEvent(var AEvent: TTCUITerminalEvent); override;
  end;

  {$endif}

  TTCUIControl = class;
  TTCUIControls = array of TTCUIControl;

  TTCUIControlTerminalEvent = procedure(AControl: TTCUIControl; AEvent: TTCUITerminalEvent; AControlID: Integer);
  TTCUIControlPaintEvent = procedure(AControl: TTCUIControl; ARenderer: TTCUIRenderer);
  TTCUIControlKeyPressEvent = procedure(AControl: TTCUIControl; AKey: Word; AChar: UnicodeChar);
  TTCUIControlStartEvent = procedure(AControl: TTCUIControl);
  TTCUIControlTextUpdated = procedure(AControl: TTCUIControl);

  { TTCUIControlLayoutValue }

  TTCUIControlLayoutValue = packed record
  public
    constructor Create(AValue: Integer; AIsPercentage: Boolean = False);

    function Get(AParentValue: Integer): Integer;
  public
    case UsePercentages: Boolean of
      False: (Characters: Integer);
      True: (Percentage: Integer);
  end;

  TTCUIControlLayoutKind = (
    lkNone, lkResizePoint, lkAll,
    lkVerticalWidth, lkHorizontalHeight
  );

  { TTCUIControlContextLayoutFormat }

  TTCUIControlContextLayoutFormat = packed record
  public
    Kind: TTCUIControlLayoutKind;
    Align, Anchor: TAlignment;
    X, Y, Width, Height: TTCUIControlLayoutValue;
    AnchorLeft, AnchorTop, AnchorRight, AnchorBottom: TTCUIControlLayoutValue;
  end;

  { TTCUIControlContextLayout }

  TTCUIControlContextLayout = packed record
  public
    Bounds: TRect;
    MinWidth, MaxWidth: Integer;
    MinHeight, MaxHeight: Integer;
    Format: TTCUIControlContextLayoutFormat;
  end;

  TTCUIControlLayoutFlag = (
    lfVisible, lfEnabled, lfChecked,
    lfTabStop, lfExpanded,
    lfVScroll, lfHScroll
  );
  TTCUIControlLayoutFlags = set of TTCUIControlLayoutFlag;

  { TTCUIControlContextLayoutMetrics }

  TTCUIControlContextLayoutMetrics = packed record
    Align, Anchor: TAlignment;
    ParentWidth, ParentHeight: TTCUIControlLayoutValue;
    X, Y, Width, Height: TTCUIControlLayoutValue;
    AnchorLeft, AnchorTop, AnchorRight, AnchorBottom: TTCUIControlLayoutValue;
  end;

  { TTCUIControlContextLayoutInfo }

  TTCUIControlContextLayoutInfo = packed record
  public
    Flags: TTCUIControlLayoutFlags;
    Align, Dock: TAlignment;
    X, Y, Width, Height: TTCUIControlLayoutValue;
    Left, Top, Right, Bottom: TTCUIControlLayoutValue;
  public
    class function DefaultInfo: TTCUIControlContextLayoutInfo; static;
  end;

  { TTCUIControlContextScrollbar }

  TTCUIControlContextScrollbar = packed record
  public
    Value, MaxValue: SizeInt;
    Offset: Integer;
  end;

  { TTCUIControlContextScrollbars }

  TTCUIControlContextScrollbars = packed record
  public
    NonClient: Boolean;
    Vertical, Horizontal: TTCUIControlContextScrollbar;
  end;

  TTCUIControlContextFlag = (
    cfAlign, cfDock,
    cfLeft, cfTop, cfRight, cfBottom,
    cfX, cfY,
    cfWidth, cfHeight
  );
  TTCUIControlContextFlags = set of TTCUIControlContextFlag;

  { TTCUIControlContext }

  TTCUIControlContext = class
  private
    FChildren: TTCUIControls;
    FFlags: TTCUIControlContextFlags;
    FFocused: Boolean;
    FFullClip: TTCUIClip;
    FGroupID: SizeInt;
    FHovered: Boolean;
    FID: SizeInt;
    FLayout: TTCUIControlContextLayout;
    FMargins: TRect;
    FParent: TTCUIControl;
    FScreenClip: TTCUIClip;
    FScrollbars: TTCUIControlContextScrollbars;
    FShortcutKey: Word;
    FShortcutKeyPosition: Integer;
    FStarted: Boolean;
    FText: TTCUICharBuffer;
  public
    constructor Create;
    destructor Destroy; override;

    procedure CalculateLayout(AParent: TTCUIControl);

    property Focused: Boolean read FFocused;
    property Started: Boolean read FStarted;
    property Hovered: Boolean read FHovered;
    property ScreenClip: TTCUIClip read FScreenClip;
    property FullClip: TTCUIClip read FFullClip;
    property Layout: TTCUIControlContextLayout read FLayout;
    property Margins: TRect read FMargins;
    property Scrollbars: TTCUIControlContextScrollbars read FScrollbars;
    property ID: SizeInt read FID;
    property GroupID: SizeInt read FGroupID;
    property ShortcutKey: Word read FShortcutKey;
    property ShortcutKeyPosition: Integer read FShortcutKeyPosition;
    property Flags: TTCUIControlContextFlags read FFlags;
    property Text: TTCUICharBuffer read FText;
    property Parent: TTCUIControl read FParent;
    property Children: TTCUIControls read FChildren;
  end;

  { TTCUIControl }

  TTCUIControl = class
  private
    FContext: TTCUIControlContext;
    FOnKeyPress: TTCUIControlKeyPressEvent;
    FOnPaint: TTCUIControlTerminalEvent;
    FOnStart: TTCUIControlStartEvent;
    FOnTerminalEvent: TTCUIControlTerminalEvent;
    FOnTextUpdated: TTCUIControlTextUpdated;
  public
    constructor Create;
    destructor Destroy; override;



    property Context: TTCUIControlContext read FContext;
    property OnTerminalEvent: TTCUIControlTerminalEvent read FOnTerminalEvent write FOnTerminalEvent;
    property OnPaint: TTCUIControlTerminalEvent read FOnPaint write FOnPaint;
    property OnKeyPress: TTCUIControlKeyPressEvent read FOnKeyPress write FOnKeyPress;
    property OnStart: TTCUIControlStartEvent read FOnStart write FOnStart;
    property OnTextUpdated: TTCUIControlTextUpdated read FOnTextUpdated write FOnTextUpdated;
  end;


const
  TCUILineCodes: array[TTCUILineType] of array[TTCUILinePosition] of UnicodeChar = (
    ('+', '-', '+', '|', '+', '-', '+', '|'), // ltSimple
    (#$250C, #$2500, #$2510, #$2502, #$2518, #$2500, #$2514, #$2502), // ltSingle
    (#$256D, #$2500, #$256E, #$2502, #$256F, #$2500, #$2570, #$2502), // ltSingleRounded
    (#$250F, #$2501, #$2513, #$2503, #$251B, #$2501, #$2517, #$2503), // ltSingleHeavy
    (#$250C, #$2504, #$2510, #$2506, #$2518, #$2504, #$2514, #$2506), // ltDashed
    (#$250F, #$2505, #$2513, #$2507, #$251B, #$2505, #$2517, #$2507), // ltDashedHeavy
    (#$2554, #$2550, #$2557, #$2551, #$255D, #$2550, #$255A, #$2551)  // ltDouble
  );
  TCUISpecialSymbols: array[TTCUISpecialSymbol] of UnicodeChar = (
    #$0020, #$2591, #$2592, #$2593, #$2588,
    #$2261, #$22A0, #$229E, #$22A1,
    #$2610, #$2611, #$25CB, #$25CF,
    #$23F4, #$23F6, #$23F5, #$23F7

  );

implementation

uses Topaz.NativesAPI;

function HasEnvVar(AName: UnicodeString): Boolean; inline;
begin
  Result := GetEnvironmentVariable(AName) <> '';
end;

function EnvVar(AName: UnicodeString): UnicodeString; inline;
begin
  Result := GetEnvironmentVariable(AName);
end;

operator =(A, B: TTCUIColor): Boolean;
begin
  Result := A.Level = B.Level;

  if Result then
    case A.Level of
      cl16:
        Result := A.Basic = B.Basic;
      cl256:
        Result := A.Standard = B.Standard;
      clTrueColor:
        Result := (A.Red = B.Red) and (A.Green = B.Green) and (A.Blue = B.Blue);
    end;
end;

operator :=(AName: TTCUINamedBasicColor): TTCUIBasicColor;
begin
  Result := Ord(AName);
end;

operator :=(AValue: TTCUIBasicColor): TTCUINamedBasicColor;
begin
  Result := TTCUINamedBasicColor(AValue);
end;

operator :=(AValue: TTCUIColor): TTCUIBasicColor;
begin
  Result := AValue.Basic;
end;

operator :=(AValue: TTCUIBasicColor): TTCUIColor;
begin
  Result := TTCUIColor.Create(AValue);
end;

function DetermineSystemColorLevel: TTCUIColorLevel;
var
  t_version: LongInt;
begin
  Result := clNone;

  if (EnvVar('TERM') = 'dumb') then
    exit;

  if (HasEnvVar('TF_BUILD') and HasEnvVar('AGENT_NAME')) then
    exit(cl16);

  {$ifdef Windows}
  if (Win32MajorVersion >= 10) and (Win32BuildNumber >= 10586) then begin
    if Win32BuildNumber >= 14931 then
      exit(clTrueColor)
    else
      exit(cl256);
  end else exit(cl16);
  {$endif}

  if HasEnvVar('CI') then
    case EnvVar('CI') of
      'TRAVIS', 'APPVEYOR', 'GITLAB_CI', 'BUILDKITE', 'DRONE':
        exit(cl16);
      'GITHUB_ACTIONS', 'GITEA_ACTIONS', 'CIRCLECI':
        exit(clTrueColor);
      else exit;
    end;

  if (EnvVar('COLORTERM') = 'truecolor') or (EnvVar('TERM') = 'xterm-kitty') then
    exit(clTrueColor);

  if HasEnvVar('TERM_PROGRAM') then
    case EnvVar('TERM_PROGRAM') of
      'Apple_Terminal':
        exit(cl256);
      'iTerm.app': begin
        if TryStrToInt(String(EnvVar('TERM_PROGRAM_VERSION')).Split('.')[0], t_version) then
          if t_version >= 3 then
            exit(clTrueColor)
          else
            exit(cl256);
      end;
    end;

  if Pos('-256', EnvVar('TERM')) > 0 then
    exit(cl256);

  if HasEnvVar('COLORTERM') or TextHas(EnvVar('TERM'), ['screen', 'xterm', 'vt100', 'vt220', 'rxvt', 'color', 'ansi', 'cygwin', 'linux']) then
    exit(cl16);
end;

{ TTCUIColor }

constructor TTCUIColor.Create(ABasic: TTCUIBasicColor);
begin
  Level := cl16;
  Basic := ABasic;
end;

constructor TTCUIColor.Create(AStandard: Byte);
begin
  Level := cl256;
  Standard := AStandard;
end;

constructor TTCUIColor.Create(ARed, AGreen, ABlue: Byte);
begin
  Level := clTrueColor;
  Red := ARed;
  Green := AGreen;
  Blue := ABlue;
end;

function TTCUIColor.IsTransparent: Boolean;
begin
  Result := (Level = cl16) and (Basic = TTCUIBasicColor(bcTransparent));
end;

class function TTCUIColor.Transparent: TTCUIColor;
begin
  Result := TTCUIColor.Create(bcTransparent);
end;

function TTCUIColor.AsEscapeSequence(ABackground: Boolean): UnicodeString;
begin
  Result := CSI + IfThen(ABackground, '4', '3') + '8;';

  case Level of
    clNone:
      exit(AEC_RESET);
    cl16, cl256:
      Result += '5;' + IntToStr(Standard);
    clTrueColor:
      Result += '2;' + IntToStr(Red) + ';' + IntToStr(Green) + ';' + IntToStr(Blue);
  end;
end;

{ TTCUIColorSet }

constructor TTCUIColorSet.Create(AForeground, ABackground: TTCUIColor);
begin
  Foreground := AForeground;
  Background := ABackground;
end;

function TTCUIColorSet.IsTransparent: Boolean;
begin
  Result := Foreground.IsTransparent and Background.IsTransparent;
end;

class function TTCUIColorSet.Transparent: TTCUIColorSet;
begin
  Result := TTCUIColorSet.Create(TTCUIBasicColor(bcTransparent), TTCUIBasicColor(bcTransparent));
end;

class function TTCUIColorSet.Monochromatic: TTCUIColorSet;
begin
  Result := TTCUIColorSet.Create(TTCUIBasicColor(bcWhite), TTCUIBasicColor(bcBlack));
end;

{ TTCUIChar }

constructor TTCUIChar.Create(ACode: UnicodeChar; AColor: TTCUIColorSet);
begin
  Code := ACode;
  Color := AColor;
end;

procedure TTCUIChar.Change(ACode: UnicodeChar; AColor: TTCUIColorSet);
begin
  if ACode > #0 then
    Code := ACode;

  if not AColor.Foreground.IsTransparent then
    Color.Foreground := AColor.Foreground;

  if not AColor.Background.IsTransparent then
    Color.Background := AColor.Background;
end;

class operator TTCUIChar.=(A, B: TTCUIChar): Boolean;
begin
  Result := (A.Code = B.Code) and (A.Color.Foreground = B.Color.Foreground)
    and (A.Color.Background = B.Color.Background);
end;

class operator TTCUIChar.:=(AValue: UnicodeChar): TTCUIChar;
begin
  Result := TTCUIChar.Create(AValue, TTCUIColorSet.Monochromatic);
end;

class operator TTCUIChar.:=(AValue: TTCUIChar): UnicodeChar;
begin
  Result := AValue.Code;
end;

{ TTCUICursor }

constructor TTCUICursor.Create(APosition: TPoint; AVisible: Boolean);
begin
  Position := APosition;
  Visible := AVisible;
end;

{ TTCUIClip }

constructor TTCUIClip.Create(AScreenPos: TPoint; ABounds: TRect;
  AVisible: Boolean);
begin
  ScreenPosition := AScreenPos;
  Bounds := ABounds;
  Visible := AVisible;
end;

procedure TTCUIClip.Reset;
begin
  ScreenPosition := TPoint.Zero;
  Bounds := TRect.Empty;
  Visible := False;
end;

procedure TTCUIClip.Update(AX, AY, AWidth, AHeight: Integer);
begin
  ScreenPosition := TPoint.Create(AX, AY);

  if AX >= 0 then
    Bounds.Left := AX
  else begin
    Bounds.Left := 0;
    AWidth += AX;
  end;

  if AY >= 0 then
    Bounds.Top := AY
  else begin
    Bounds.Top := 0;
    AHeight += AY;
  end;

  if (AWidth > 0) and (AHeight > 0) then begin
    Bounds.Width := AWidth;
    Bounds.Height := AHeight;
    Visible := True;
  end else begin
    Bounds.Width := 0;
    Bounds.Height := 0;
    Visible := False;
  end;
end;

procedure TTCUIClip.Update(constref AParent: TTCUIClip; AX, AY, AWidth,
  AHeight: Integer);
var
  offset: Integer;
begin
  ScreenPosition := TPoint.Create(AParent.ScreenPosition.X + AX, AParent.ScreenPosition.Y + AY);

  if not AParent.Visible then begin
    Visible := False;
    exit;
  end;

  if AParent.Bounds.Left > ScreenPosition.X then begin
    Bounds.Left := AParent.Bounds.Left;
    AWidth -= AParent.Bounds.Left + ScreenPosition.X;
  end else Bounds.Left := ScreenPosition.X;

  if AParent.Bounds.Top > ScreenPosition.Y then begin
    Bounds.Top := AParent.Bounds.Top;
    AWidth -= AParent.Bounds.Top + ScreenPosition.Y;
  end else Bounds.Top := ScreenPosition.Y;

  if (AWidth > 0) and (AHeight > 0) then begin
    offset := AParent.Bounds.Left + AParent.Bounds.Width;

    if AWidth + Bounds.Left > offset then
      AWidth := offset - Bounds.Left;
    if AHeight + Bounds.Top > offset then
      AHeight := offset - Bounds.Top;

    if (AWidth > 0) and (AHeight > 0) then begin
      Bounds.Width := AWidth;
      Bounds.Height := AHeight;
      Visible := True;
      exit;
    end;
  end;

  Bounds.Width := 0;
  Bounds.Height := 0;
  Visible := False;
end;

{ TTCUITextParams }

constructor TTCUITextParams.Create(APosition: TPoint;
  AFlags: TTCUITextParamsFlags; AWidth: Integer; AAlign: TAlignment;
  AVerticalAlign: TVerticalAlignment; AShortcutKeyPosition: Integer);
begin
  Position := APosition;
  Flags := AFlags;
  Width := AWidth;
  Align := AAlign;
  VerticalAlign := AVerticalAlign;
  ShortcutKeyPosition := AShortcutKeyPosition;
  Color := TCUIEmptyColorSet;
  ShortcutKeyColor := TCUIEmptyColorSet;
end;

{ TTCUIRenderer }

constructor TTCUIRenderer.Create;
begin
  FChars := nil;
  FOffsets := nil;
  FCursor := TTCUICursor.Create(TPoint.Zero, False);
  FWidth := 0;
  FHeight := 0;
  FTranslation := TPoint.Zero;
  FClip := TTCUIClip.Create(TPoint.Zero, TRect.Empty, False);
  FLastClip := FClip;
  FClipCopied := False;
end;

function TTCUIRenderer.ShowCursor(APos: TPoint): Boolean;
begin
  Result := False;
  APos.Offset(FTranslation);

  if not FClip.Bounds.Contains(APos) then begin
    FCursor.Visible := false;
    exit;
  end;

  FCursor.Visible := True;
  FCursor.Position := APos;
  Result := True;
end;

function TTCUIRenderer.ShowCursor(AX, AY: Integer): Boolean;
begin
  Result := ShowCursor(TPoint.Create(AX, AY));
end;

procedure TTCUIRenderer.HideCursor;
begin
  FCursor.Visible := False;
end;

function TTCUIRenderer.Visible: Boolean;
begin
  Result := Assigned(FChars) and FClip.Visible;
end;

function TTCUIRenderer.ReadCharacter(AX, AY: Integer; var AChar: TTCUIChar):
  Boolean;
var
  pos: TPoint;
  c: ^TTCUIChar;
begin
  Result := False;

  if not Visible then
    exit;

  pos := TPoint.Create(AX, AY);
  pos.Offset(FTranslation);

  if not FClip.Bounds.Contains(pos) then
    exit;

  c := @FOffsets[pos.Y, AX];
  AChar.Code := c^.Code;

  if not c^.Color.IsTransparent then
    AChar.Color := c^.Color
  else begin
    if not c^.Color.Foreground.IsTransparent then
      AChar.Color.Foreground := c^.Color.Foreground;

    if not c^.Color.Background.IsTransparent then
      AChar.Color.Background := c^.Color.Background;
  end;

  Result := True;
end;

function TTCUIRenderer.WriteCharacter(AX, AY: Integer; ACode: UnicodeChar;
  AColor: TTCUIColorSet): Boolean;
var
  pos: TPoint;
  c: ^TTCUIChar;
begin
  Result := False;

  if not Visible then
    exit;

  pos := TPoint.Create(AX, AY);
  pos.Offset(FTranslation);

  if not FClip.Bounds.Contains(pos) then
    exit;

  c := @FOffsets[pos.Y, AX];

  if (ACode > #0) and not AColor.IsTransparent then
    c^ := TTCUIChar.Create(ACode, AColor)
  else
    c^.Change(ACode, AColor);
end;

function TTCUIRenderer.WriteSpecialSymbol(AX, AY: Integer;
  ASymbol: TTCUISpecialSymbol; AColor: TTCUIColorSet): Boolean;
begin
  Result := WriteCharacter(AX, AY, TCUISpecialSymbols[ASymbol], AColor);
end;

procedure TTCUIRenderer.WriteText(const AText: UnicodeString; constref AParams:
  TTCUITextParams);
begin

end;

procedure TTCUIRenderer.ResetClip;
begin
  if FClipCopied then
    exit;

  FClip := FLastClip;
end;

procedure TTCUIRenderer.UpdateClipRect(ARect: TRect);
begin
  if not FClipCopied then begin
    FLastClip := FClip;
    FClipCopied := True;
  end;

  if not FLastClip.Visible then
    exit;

  FClip.Bounds := TRect.Create(
    FLastClip.Bounds.Left + Max(0, ARect.Left),
    FLastClip.Bounds.Top + Max(0, ARect.Top),
    Min(FLastClip.Bounds.Right, FLastClip.Bounds.Left + ARect.Right),
    Min(FLastClip.Bounds.Bottom, FLastClip.Bounds.Top + ARect.Bottom)
  );
  FClip.Visible := (FClip.Bounds.Left <= FClip.Bounds.Right) and (FClip.Bounds.Top <= FClip.Bounds.Bottom);
end;

procedure TTCUIRenderer.UpdateClipMargins(AMargins: TRect);
begin
  if not FClipCopied then begin
    FLastClip := FClip;
    FClipCopied := True;
  end;

  if not FLastClip.Visible then
    exit;

  FClip.Bounds := TRect.Create(
    FLastClip.Bounds.Left + Max(0, AMargins.Left),
    FLastClip.Bounds.Top + Max(0, AMargins.Top),
    FLastClip.Bounds.Right - Max(0, AMargins.Right),
    FLastClip.Bounds.Bottom - Max(0, AMargins.Bottom)
  );
  FClip.Visible := (FClip.Bounds.Left <= FClip.Bounds.Right) and (FClip.Bounds.Top <= FClip.Bounds.Bottom);
end;

procedure TTCUIRenderer.Draw(AX, AY: Integer; ARenderer: TTCUIRenderer;
  AColor: TTCUIColorSet);
var
  crect: TRect;
  i, px: SizeInt;
begin
  if not FClip.Visible or not Assigned(FChars) then
    exit;

  if (AX = 0) and (AY = 0) and (FWidth = ARenderer.FWidth) and (FHeight = ARenderer.FHeight) then begin
    FChars := Copy(ARenderer.FChars, Low(ARenderer.FChars), High(ARenderer.FChars));
    exit;
  end;

  AX += FTranslation.X;
  AY += FTranslation.Y;
  crect := TRect.Empty;

  if AX < FClip.Bounds.Left then begin
    crect.Left := FClip.Bounds.Left - AX;
    AX := FClip.Bounds.Left;
  end;
  if AY < FClip.Bounds.Top then begin
    crect.Top := FClip.Bounds.Top - AY;
    AY := FClip.Bounds.Top;
  end;

  if (AX > FClip.Bounds.Right) or (AY > FClip.Bounds.Bottom) or (crect.Left >= ARenderer.FWidth) or (crect.Top >= ARenderer.FHeight) then
    exit;

  crect.Height := Min(FClip.Bounds.Bottom - AY + 1, ARenderer.FHeight - crect.Top);
  crect.Width := Min(FClip.Bounds.Right - AX + 1, ARenderer.FWidth - crect.Left);

  if (crect.Width <= 0) or (crect.Height <= 0) then
    exit;

  if AColor.IsTransparent then
    while crect.Height > 0 do begin
      System.Move(ARenderer.FOffsets[crect.Top, crect.Left], FOffsets[AY, AX], crect.Width * sizeof(TTCUIChar));
      crect.Top += 1;
      crect.Height := crect.Height - 1;
      AY += 1;
    end
  else
    while crect.Height > 0 do begin
      px := crect.Left;

      for i := AX to AX + crect.Width - 1 do begin
        if not AColor.IsTransparent then
          FOffsets[AY, i] := TTCUIChar.Create(ARenderer.FOffsets[crect.Top, px], AColor)
        else
          FOffsets[AY, i].Change(ARenderer.FOffsets[crect.Top, px], AColor);

        Inc(px);
      end;

      crect.Top += 1;
      crect.Height := crect.Height - 1;
      AY += 1;
    end;
end;

procedure TTCUIRenderer.ClearSurface(ACode: UnicodeChar; AColor: TTCUIColorSet);
var
  c: TTCUIChar;
  i: SizeInt;
begin
  if not Visible then
    exit;

  c := TTCUIChar.Create(ACode, TTCUIColorSet.Monochromatic);

  if not AColor.Foreground.IsTransparent then
    c.Color.Foreground := AColor.Foreground;
  if not AColor.Background.IsTransparent then
    c.Color.Background := AColor.Background;

  for i := Low(FChars) to High(FChars) do
    FChars[i] := c;
end;

procedure TTCUIRenderer.Clear(ACode: UnicodeChar; AColor: TTCUIColorSet);
begin
  if not Visible then
    exit;

  if (FClip.Bounds.Location = TPoint.Zero) and (FClip.Bounds.Size = TSize.Create(FWidth, FHeight)) then
    ClearSurface(ACode, AColor)
  else
    FillRect(
      TRect.Create(
        FClip.Bounds.Left - FTranslation.X,
        FClip.Bounds.Top - FTranslation.Y,
        FClip.Bounds.Right - FTranslation.X,
        FClip.Bounds.Bottom - FTranslation.Y
      ),
      TTCUIChar.Create(ACode, AColor)
    );
end;

procedure TTCUIRenderer.FillRect(ARect: TRect; AChar: TTCUIChar);
var
  x, y: SizeInt;
begin
  if not Visible then
    exit;

  ARect.TopLeft.Offset(FTranslation);
  ARect.BottomRight.Offset(FTranslation);

  ARect := TRect.Create(
    Max(ARect.Left, FClip.Bounds.Left),
    Max(ARect.Top, FClip.Bounds.Top),
    Min(ARect.Right, FClip.Bounds.Right),
    Min(ARect.Bottom, FClip.Bounds.Bottom)
  );

  if (ARect.Left > ARect.Right) or (ARect.Top > ARect.Bottom) then
    exit;

  for y := ARect.Top to ARect.Bottom do
    for x := ARect.Left to ARect.Right do
      if (AChar.Code > #0) and not AChar.Color.IsTransparent then
        FOffsets[y, x] := AChar
      else
        FOffsets[y, x].Change(AChar.Code, AChar.Color);
end;

procedure TTCUIRenderer.StrokeRect(ARect: TRect; AColor: TTCUIColorSet;
  ALineType: TTCUILineType);
var
  origin: TRect;
  x, y: SizeInt;
begin
  if not Visible then
    exit;

  ARect.TopLeft.Offset(FTranslation);
  ARect.BottomRight.Offset(FTranslation);

  origin := ARect;
  ARect := TRect.Create(
    Max(ARect.Left, FClip.Bounds.Left),
    Max(ARect.Top, FClip.Bounds.Top),
    Min(ARect.Right, FClip.Bounds.Right),
    Min(ARect.Bottom, FClip.Bounds.Bottom)
  );

  if (ARect.Left > ARect.Right) or (ARect.Top > ARect.Bottom) then
    exit;

  if ARect.Top = origin.Top then
    for x := ARect.Left to ARect.Right do
      if AColor.IsTransparent then
        FOffsets[ARect.Top, x].Change(TCUILineCodes[ALineType, lpTop], AColor)
      else
        FOffsets[ARect.Top, x] := TTCUIChar.Create(TCUILineCodes[ALineType, lpTop], AColor);

  if ARect.Bottom = origin.Bottom then
    for x := ARect.Left to ARect.Right do
      if AColor.IsTransparent then
        FOffsets[ARect.Bottom, x].Change(TCUILineCodes[ALineType, lpBottom], AColor)
      else
        FOffsets[ARect.Bottom, x] := TTCUIChar.Create(TCUILineCodes[ALineType, lpBottom], AColor);

  if ARect.Left = origin.Left then
    for y := ARect.Top to ARect.Bottom do
      if AColor.IsTransparent then
        FOffsets[y, ARect.Left].Change(TCUILineCodes[ALineType, lpLeft], AColor)
      else
        FOffsets[y, ARect.Left] := TTCUIChar.Create(TCUILineCodes[ALineType, lpLeft], AColor);

  if ARect.Right = origin.Right then
    for y := ARect.Top to ARect.Bottom do
      if AColor.IsTransparent then
        FOffsets[y, ARect.Right].Change(TCUILineCodes[ALineType, lpRight], AColor)
      else
        FOffsets[y, ARect.Right] := TTCUIChar.Create(TCUILineCodes[ALineType, lpRight], AColor);

  if ARect.Top = origin.Top then begin
    if ARect.Left = origin.Left then
      if AColor.IsTransparent then
        FOffsets[ARect.Top, ARect.Left].Change(TCUILineCodes[ALineType, lpTopLeft], AColor)
      else
        FOffsets[ARect.Top, ARect.Left] := TTCUIChar.Create(TCUILineCodes[ALineType, lpTopLeft], AColor);

    if ARect.Right = origin.Right then
      if AColor.IsTransparent then
        FOffsets[ARect.Top, ARect.Right].Change(TCUILineCodes[ALineType, lpTopRight], AColor)
      else
        FOffsets[ARect.Top, ARect.Right] := TTCUIChar.Create(TCUILineCodes[ALineType, lpTopRight], AColor);
  end;

  if ARect.Bottom = origin.Bottom then begin
    if ARect.Left = origin.Left then
      if AColor.IsTransparent then
        FOffsets[ARect.Bottom, ARect.Left].Change(TCUILineCodes[ALineType, lpBottomLeft], AColor)
      else
        FOffsets[ARect.Bottom, ARect.Left] := TTCUIChar.Create(TCUILineCodes[ALineType, lpBottomLeft], AColor);

    if ARect.Right = origin.Right then
      if AColor.IsTransparent then
        FOffsets[ARect.Bottom, ARect.Right].Change(TCUILineCodes[ALineType, lpBottomRight], AColor)
      else
        FOffsets[ARect.Bottom, ARect.Right] := TTCUIChar.Create(TCUILineCodes[ALineType, lpBottomRight], AColor);
  end;
end;

procedure TTCUIRenderer.Rectangle(ARect: TRect; AFill: TTCUIChar;
  ABorderColor: TTCUIColorSet; ALineType: TTCUILineType);
begin
  FillRect(ARect, AFill);
  StrokeRect(ARect, ABorderColor, ALineType);
end;

{ TTCUISurface }

procedure TTCUISurface.Recreate(AWidth, AHeight: Integer; AFill: TTCUIChar);
var
  y, x: SizeInt;
begin
  if (AWidth < 1) or (AHeight < 1) then
    exit;

  if (AWidth = FWidth) and (AHeight = FHeight) then begin
    Clear(AFill.Code, AFill.Color);
    exit;
  end;

  SetLength(FChars, AWidth * AHeight);
  SetLength(FOffsets, AHeight);

  for y := 0 to AHeight-1 do begin
    FOffsets[y] := @FChars[y * AWidth];

    for x := 0 to AWidth-1 do
      FOffsets[y, x] := AFill;
  end;

  FWidth := AWidth;
  FHeight := AHeight;
  Reset;
end;

procedure TTCUISurface.Resize(AWidth, AHeight: Integer; AFill: TTCUIChar);
var
  y, x: SizeInt;
begin
  if not Assigned(FChars) then begin
    Recreate(AWidth, AHeight, AFill);
    exit;
  end;

  if (AWidth < 1) or (AHeight < 1) or ((AWidth = FWidth) and (AHeight = FHeight)) then
    exit;

  SetLength(FChars, AWidth * AHeight);
  SetLength(FOffsets, AHeight);

  for y := 0 to AHeight-1 do begin
    FOffsets[y] := @FChars[y * AWidth];

    for x := IfThen(y < FHeight, Min(FWidth, AWidth), 0) to AWidth-1 do
      FOffsets[y, x] := AFill;
  end;

  FWidth := AWidth;
  FHeight := AHeight;
  Reset;
end;

procedure TTCUISurface.Reset;
begin
  FTranslation := TPoint.Zero;
  FClip.Bounds := TRect.Create(0, 0, FWidth - 1, FHeight - 1);
  FClip.Visible := True;
  FLastClip.Bounds := TRect.Empty;
  FLastClip.Visible := False;
  FClipCopied := False;
  HideCursor;
end;

procedure TTCUISurface.ClearClip;
begin
  FClip.Bounds := TRect.Create(0, 0, FWidth - 1, FHeight - 1);
  FClip.Visible := True;
  FClipCopied := False;
end;

procedure TTCUISurface.UpdateAbsoluteClip(constref AClip: TTCUIClip);
begin
  if not AClip.Visible then
    FClip.Visible := False
  else begin
    FClip.Bounds := TRect.Create(
      Max(0, AClip.Bounds.Left),
      Max(0, AClip.Bounds.Top),
      AClip.Bounds.Right,
      AClip.Bounds.Bottom
    );

    if FClip.Bounds.Right >= FWidth then
      FClip.Bounds.Right := FWidth - 1;
    if FClip.Bounds.Bottom >= FHeight then
      FClip.Bounds.Bottom := FHeight - 1;

    FClip.Visible := (FClip.Bounds.Left <= FClip.Bounds.Right) and (FClip.Bounds.Top <= FClip.Bounds.Bottom);
  end;

  FClipCopied := False;
end;

procedure TTCUISurface.ExtendClip(AAmount: Integer);
begin
  if not FClip.Visible then
    exit;

  FClip.Bounds := TRect.Create(
    Max(0, FClip.Bounds.Left - AAmount),
    Max(0, FClip.Bounds.Top - AAmount),
    Min(FClip.Bounds.Right + AAmount, FWidth - AAmount),
    Min(FClip.Bounds.Bottom + AAmount, FHeight - AAmount)
  );
end;

procedure TTCUISurface.ExtendClipCorner;
begin
  if not FClip.Visible then
    exit;

  if FClip.Bounds.Right + 1 < FWidth then
    FClip.Bounds.Right += 1;
  if FClip.Bounds.Bottom + 1 < FHeight then
    FClip.Bounds.Bottom += 1;
end;

procedure TTCUISurface.DarkenScreen;
var
  i: SizeInt;
begin
  for i := Low(FChars) to High(FChars) do
    FChars[i].Color := TTCUIColorSet.Create(TTCUIColor.Create(bcGray), TTCUIColor.Create(bcBlack));
end;

procedure TTCUISurface.LightenScreen;
var
  i: SizeInt;
begin
  for i := Low(FChars) to High(FChars) do
    FChars[i].Color := TTCUIColorSet.Create(TTCUIColor.Create(bcGray), TTCUIColor.Create(bcWhite));
end;

{ TTCUICustomTerminal }

procedure TTCUICustomTerminal.Uninitialize;
begin
  //
end;

constructor TTCUICustomTerminal.Create;
begin
  inherited Create;

  FInitialized := False;
  FLastCursorPosition := TPoint.Create(-1, -1);
  FLastCursorVisible := False;

  FCurrentSurface := TTCUISurface.Create;
  FMemorySurface := TTCUISurface.Create;
end;

destructor TTCUICustomTerminal.Destroy;
begin
  FCurrentSurface.ClearSurface(' ', TTCUIColorSet.Monochromatic);
  FMemorySurface.Draw(0, 0, FMemorySurface, TTCUIColorSet.Transparent);

  FlushScreen;

  if FMemorySurface.FCursor.Visible then
    FCurrentSurface.ShowCursor(FMemorySurface.FCursor.Position)
  else
    FCurrentSurface.HideCursor;

  UpdateCursor;
  Uninitialize;

  FCurrentSurface.Free;
  FMemorySurface.Free;

  inherited Destroy;
end;

function TTCUICustomTerminal.Initialize: Boolean;
begin
  Result := False;
end;

procedure TTCUICustomTerminal.FlushScreen;
begin
  //
end;

procedure TTCUICustomTerminal.FlushScreen(ARect: TRect);
begin
  //
end;

function TTCUICustomTerminal.UpdateCursor: Boolean;
begin
  Result := False;
end;

procedure TTCUICustomTerminal.RetrieveTerminalEvent(
  var AEvent: TTCUITerminalEvent);
begin
  FillByte(AEvent, SizeOf(AEvent), 0);
end;

procedure TTCUICustomTerminal.Update;
begin
  FlushScreen;

  if (FCurrentSurface.Cursor.Visible = FLastCursorVisible) or (FCurrentSurface.Cursor.Position = FLastCursorPosition) then
    exit;

  if not UpdateCursor then
    exit;

  FLastCursorPosition := FCurrentSurface.Cursor.Position;
  FLastCursorVisible := FCurrentSurface.Cursor.Visible;
end;

{$ifndef Windows}

{ TTCUIVirtualTerminal }

procedure TTCUIVirtualTerminal.Uninitialize;
begin

end;

constructor TTCUIVirtualTerminal.Create;
begin
  inherited Create;


end;

function TTCUIVirtualTerminal.Initialize: Boolean;
var
  w, h: Int32;
  c: TTCUIChar;
begin
  Result := False;



  c := TTCUIChar.Create(' ', TTCUIColorSet.Monochromatic);
  FCurrentSurface.Recreate(w, h, c);
  FMemorySurface.Recreate(w, h, c);

  Result := True;
end;

procedure TTCUIVirtualTerminal.FlushScreen;
begin
  inherited FlushScreen;
end;

procedure TTCUIVirtualTerminal.FlushScreen(ARect: TRect);
begin
  inherited FlushScreen(ARect);
end;

function TTCUIVirtualTerminal.UpdateCursor: Boolean;
begin
  Result := inherited UpdateCursor;
end;

procedure TTCUIVirtualTerminal.RetrieveTerminalEvent(
  var AEvent: TTCUITerminalEvent);
begin
  inherited RetrieveTerminalEvent(AEvent);
end;

{$else}

{ TTCUIWindowsTerminal }

function TTCUIWindowsTerminal.ResizeConsoleBuffer(AWidth, AHeight: Integer
  ): Boolean;
var
  newsize: Integer;
begin
  Result := False;
  newsize := ((AWidth * AHeight) or $FF) + 1;

  if newsize <= Length(FConsoleBuffer) then
    exit(True);

  SetLength(FConsoleBuffer, newsize);

  if Length(FConsoleBuffer) <> newsize then
    exit;

  Result := True;
end;

procedure TTCUIWindowsTerminal.Uninitialize;
begin
  if FInitialized then
    SetConsoleMode(GetStdHandle(STD_INPUT_HANDLE), FMemoryStdMode);
end;

constructor TTCUIWindowsTerminal.Create;
begin
  inherited Create;

  FConsoleBuffer := nil;
end;

function TTCUIWindowsTerminal.Initialize: Boolean;
var
  csbi: _CONSOLE_SCREEN_BUFFER_INFOEX;
begin
  Result := inherited Initialize;

  if not GetConsoleMode(GetStdHandle(STD_INPUT_HANDLE), FMemoryStdMode) then
    exit;
  if not SetConsoleMode(GetStdHandle(STD_INPUT_HANDLE), FMemoryStdMode or ENABLE_WINDOW_INPUT or ENABLE_MOUSE_INPUT or ENABLE_EXTENDED_FLAGS) then
    exit;

  csbi.cbSize := SizeOf(csbi);
  GetConsoleScreenBufferInfoEx(GetStdHandle(STD_OUTPUT_HANDLE), @csbi);

  // todo...

  FInitialized := True;
end;

procedure TTCUIWindowsTerminal.FlushScreen;
begin
  FlushScreen(TRect.Create(0, 0, FCurrentSurface.Width - 1, FCurrentSurface.Height - 1));
end;

procedure TTCUIWindowsTerminal.FlushScreen(ARect: TRect);
var
  y, x: SizeInt;
  srect: TRect;
  cwin, cempty: COORD;
  rwin: SMALL_RECT;
  commands: UnicodeString = '';
  prevcols: TTCUIColorSet;
begin
  srect := TRect.Create(
    Max(0, ARect.Left),
    Max(0, ARect.Top),
    Min(FCurrentSurface.Width - 1, ARect.Right),
    Min(FCurrentSurface.Height - 1, ARect.Bottom)
  );

  if (srect.Left > srect.Right) or (srect.Top > srect.Bottom) then
    exit;

  if TerminalVirtualProcessing then begin
    prevcols := TCUIEmptyColorSet;

    for y := srect.Top to srect.Bottom do
      for x := srect.Left to srect.Right do begin
        commands += CSI + IntToStr(y) + ';' + IntToStr(x) + 'H';

        if FCurrentSurface.FOffsets[y][x].Color.Background <> prevcols.Background then begin
          prevcols.Background := FCurrentSurface.FOffsets[y][x].Color.Background;
          commands += prevcols.Background.AsEscapeSequence(True);
        end;
        if FCurrentSurface.FOffsets[y][x].Color.Foreground <> prevcols.Foreground then begin
          prevcols.Foreground := FCurrentSurface.FOffsets[y][x].Color.Foreground;
          commands += prevcols.Foreground.AsEscapeSequence;
        end;

        commands += FCurrentSurface.FOffsets[y][x].Code;
      end;

    ConsoleWrite(commands);
  end else begin
    for x := Low(FConsoleBuffer) to High(FConsoleBuffer) do begin
      FConsoleBuffer[x].UnicodeChar := FCurrentSurface.Chars[x + srect.Width + 1].Code;
      FConsoleBuffer[x].Attributes := FCurrentSurface.Chars[x + srect.Width + 1].Color.Foreground.Basic or (FCurrentSurface.Chars[x + srect.Width + 1].Color.Background.Basic << 4);
    end;

    cwin.X := srect.Width;
    cwin.Y := srect.Height;
    cempty.X := 0;
    cempty.Y := 0;
    rwin.Left := srect.Left;
    rwin.Top := srect.Top;
    rwin.Right := srect.Right;
    rwin.Bottom := srect.Bottom;

    WriteConsoleOutputW(GetStdHandle(STD_OUTPUT_HANDLE), @FConsoleBuffer[0], cwin, cempty, rwin);
  end;
end;

function TTCUIWindowsTerminal.UpdateCursor: Boolean;
var
  cpos: COORD;
  cinfo: CONSOLE_CURSOR_INFO;
begin
  Result := inherited UpdateCursor;

  cinfo.dwSize := 10;
  cinfo.bVisible := FCurrentSurface.Cursor.Visible;

  if FCurrentSurface.Cursor.Visible then begin
    cpos.X := FCurrentSurface.Cursor.Position.X;
    cpos.Y := FCurrentSurface.Cursor.Position.Y;

    if not SetConsoleCursorPosition(GetStdHandle(STD_OUTPUT_HANDLE), cpos) then
      exit;
  end else if not SetConsoleCursorInfo(GetStdHandle(STD_OUTPUT_HANDLE), cinfo) then
    exit;

  Result := True;
end;

procedure TTCUIWindowsTerminal.RetrieveTerminalEvent(
  var AEvent: TTCUITerminalEvent);
var
  inrec: INPUT_RECORD;
  nread: DWORD = 0;
  sibuffer: CONSOLE_SCREEN_BUFFER_INFO;
  nwidth, nheight: SmallInt;
  wrect: SMALL_RECT;
  bufsize: COORD;
begin
  inherited RetrieveTerminalEvent(AEvent);

  if not ReadConsoleInputW(GetStdHandle(STD_INPUT_HANDLE), inrec{%H-}, 1, nread) or (nread <> 1) then
    exit;

  case inrec.EventType of
    KEY_EVENT: begin
      if inrec.Event.KeyEvent.bKeyDown and (inrec.Event.KeyEvent.UnicodeChar >= ' ') then
        AEvent.Character := inrec.Event.KeyEvent.UnicodeChar;

      AEvent.Key := inrec.Event.KeyEvent.wVirtualKeyCode;

      if (inrec.Event.KeyEvent.dwControlKeyState and LEFT_ALT_PRESSED) <> 0 then
        AEvent.ShiftState += [ssAlt];
      if (inrec.Event.KeyEvent.dwControlKeyState and RIGHT_ALT_PRESSED) <> 0 then
        AEvent.ShiftState += [ssAltGr];
      if (inrec.Event.KeyEvent.dwControlKeyState and (LEFT_CTRL_PRESSED or RIGHT_CTRL_PRESSED)) <> 0 then
        AEvent.ShiftState += [ssCtrl];
      if (inrec.Event.KeyEvent.dwControlKeyState and SHIFT_PRESSED) <> 0 then
        AEvent.ShiftState += [ssShift];

      if AEvent.ShiftState * [ssAlt, ssAltGr, ssCtrl] <> [] then
        AEvent.Character := #0;

      if AEvent.Key = 0 then begin
        if AEvent.ShiftState <> FShiftState then
          AEvent.Kind := teShiftStateChanged
        else if inrec.Event.KeyEvent.bKeyDown and (AEvent.Character > #0) then
          AEvent.Kind := teKeyPressed;
      end else if inrec.Event.KeyEvent.bKeyDown then
        AEvent.Kind := teKeyPressed;
    end;
    _MOUSE_EVENT: begin
      if inrec.Event.MouseEvent.dwEventFlags = MOUSE_MOVED then begin
        if (inrec.Event.MouseEvent.dwMousePosition.X = FLastMousePos.X) and (inrec.Event.MouseEvent.dwMousePosition.Y = FLastMousePos.Y) then
          exit;

        FLastMousePos := TPoint.Create(inrec.Event.MouseEvent.dwMousePosition.X, inrec.Event.MouseEvent.dwMousePosition.Y);
      end;

      AEvent.MousePosition := TPoint.Create(inrec.Event.MouseEvent.dwMousePosition.X, inrec.Event.MouseEvent.dwMousePosition.Y);

      if (inrec.Event.MouseEvent.dwButtonState and FROM_LEFT_1ST_BUTTON_PRESSED) <> 0 then
        AEvent.MouseButton += [mbLeft];
      if (inrec.Event.MouseEvent.dwButtonState and FROM_LEFT_2ND_BUTTON_PRESSED) <> 0 then
        AEvent.MouseButton += [mbMiddle];
      if (inrec.Event.MouseEvent.dwButtonState and FROM_LEFT_3RD_BUTTON_PRESSED) <> 0 then
        AEvent.MouseButton += [mbExtra1];
      if (inrec.Event.MouseEvent.dwButtonState and FROM_LEFT_4TH_BUTTON_PRESSED) <> 0 then
        AEvent.MouseButton += [mbExtra2];
      if (inrec.Event.MouseEvent.dwButtonState and RIGHTMOST_BUTTON_PRESSED) <> 0 then
        AEvent.MouseButton += [mbRight];

      case inrec.Event.MouseEvent.dwEventFlags of
        0:
          if inrec.Event.MouseEvent.dwButtonState <> 0 then
            AEvent.Kind := teMouseDown
          else
            AEvent.Kind := teMouseUp;
        MOUSE_MOVED:
          AEvent.Kind := teMouseMove;
        MOUSE_WHEELED: begin
          AEvent.Kind := teMouseWheel;

          if inrec.Event.MouseEvent.dwButtonState >= $80000000 then
            AEvent.MouseWheel += [mwDown]
          else
            AEvent.MouseWheel += [mwUp];
        end;
        DOUBLE_CLICK:
          AEvent.Kind := teMouseDblClick;
      end;
    end;
    WINDOW_BUFFER_SIZE_EVENT:
      if GetConsoleScreenBufferInfo(GetStdHandle(STD_OUTPUT_HANDLE), sibuffer{%H-}) then begin
        nwidth := sibuffer.srWindow.Right - sibuffer.srWindow.Left + 1;
        nheight := sibuffer.srWindow.Bottom - sibuffer.srWindow.Top + 1;

        wrect.Left := 0;
        wrect.Top := 0;
        wrect.Right := nwidth - 1;
        wrect.Bottom := nheight - 1;

        if not SetConsoleWindowInfo(GetStdHandle(STD_OUTPUT_HANDLE), True, wrect) then
          exit;

        bufsize.X := nwidth;
        bufsize.Y := nheight;

        if not SetConsoleScreenBufferSize(GetStdHandle(STD_OUTPUT_HANDLE), bufsize) then
          exit;

        if ResizeConsoleBuffer(nwidth, nheight) then begin
          AEvent.Kind := teResized;
          AEvent.Width := nwidth;
          AEvent.Height := nheight;
        end;
      end;
  end;
end;

{$endif}

{ TTCUIControlLayoutValue }

constructor TTCUIControlLayoutValue.Create(AValue: Integer;
  AIsPercentage: Boolean);
begin
  UsePercentages := AIsPercentage;
  Characters := AValue;
end;

function TTCUIControlLayoutValue.Get(AParentValue: Integer): Integer;
begin
  if UsePercentages then
    Result := Percentage * AParentValue div 10000
  else
    Result := Characters;
end;

{ TTCUIControlContextLayoutInfo }

class function TTCUIControlContextLayoutInfo.DefaultInfo: TTCUIControlContextLayoutInfo;
begin
  with Result do begin
    Flags := [];
    Align := taLeftJustify;
    Dock := taLeftJustify;
    X := TTCUIControlLayoutValue.Create(0);
    Y := TTCUIControlLayoutValue.Create(0);
    Width := TTCUIControlLayoutValue.Create(1);
    Height := TTCUIControlLayoutValue.Create(1);
    Left := TTCUIControlLayoutValue.Create(0);
    Top := TTCUIControlLayoutValue.Create(0);
    Right := TTCUIControlLayoutValue.Create(0);
    Bottom := TTCUIControlLayoutValue.Create(0);
  end;
end;

{ TTCUIControlContext }

constructor TTCUIControlContext.Create;
begin
  inherited Create;


end;

destructor TTCUIControlContext.Destroy;
begin


  inherited Destroy;
end;

procedure TTCUIControlContext.CalculateLayout(AParent: TTCUIControl);
var
  size: TPoint;
  metrics: TTCUIControlContextLayoutMetrics;
begin
  if not Assigned(AParent) then
    AParent := FParent;

  if not Assigned(AParent) then
    exit;

  //size := AParent.ClientSize;


end;

{ TTCUIControl }

constructor TTCUIControl.Create;
begin
  inherited Create;


end;

destructor TTCUIControl.Destroy;
begin


  inherited Destroy;
end;

initialization
  TTCUIColor.FSystemLevel := DetermineSystemColorLevel;
  {$ifndef Windows}
  TerminalVirtualProcessing := TTCUIColor.FSystemLevel > cl16;
  {$endif}

end.

