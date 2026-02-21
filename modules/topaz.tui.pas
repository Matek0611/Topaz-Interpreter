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
  Classes, SysUtils, Types, Math,
  {$if defined(UNIX)}BaseUnix, termio,
  {$elseif defined(Windows)}Windows,
  {$endif}
  Topaz.NativesAPI;

type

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
    ssMoreArrow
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
    #$21F2
  );

type

  TTUISurfaceTextAlignment = (staLeft, staCenter, staRight);
  TTUISurfaceTextLayout = (stlTop, stlCenter, stlBottom);

  { TTUISurface }

  TTUISurface = class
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

    procedure UpdatePixel(const AX, AY: LongInt; const APixel: TTUIPixel); inline;
    procedure DrawTo(constref ASurface: TTUISurface);

    procedure Clear; inline;
    procedure FillRect(ARect: TRect; APixel: TTUIPixel);
    procedure StrokeRect(ARect: TRect; APixel: TTUIPixel;
      ALineType: TTUILineType); inline;
    procedure Rectangle(ARect: TRect; AFill, ABorder: TTUIPixel;
      ALineType: TTUILineType); inline;
    procedure Line(AFrom, ATo: TPoint; APixel: TTUIPixel);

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
        (Character: UnicodeChar; ShiftState: TShiftState; Key: Word);
      teMouseDown, teMouseUp, teMouseMove, teMouseWheel, teMouseDblClick:
        (MousePosition: TPoint; MouseButton: TTUITerminalMouseButtons;
        MouseWheel: TTUITerminalMouseWheels);
      teResized: (Width, Height: Integer);
  end;

  TTUITerminal = class;

  TTUIComponent = class;
  TTUIComponents = array of TTUIComponent;

  { TTUIComponent }

  TTUIComponent = class
  private
    FBounds: TRect;
    FChildren: TTUIComponents;
    FVisible: Boolean;

    procedure SetVisible(AValue: Boolean);
  protected
    FTerminal: TTUITerminal;
  public
    constructor Create(const ATerminal: TTUITerminal); virtual;

    procedure Draw(constref ASurface: TTUISurface); virtual;
    function ProcessEvent(var AEvent: TTUIEvent): Boolean; virtual;
    procedure Invalidate;

    procedure Paint(constref ASurface: TTUISurface); virtual;
    procedure Close; virtual;
    procedure KeyPress(ACharacter: UnicodeChar; AShiftState: TShiftState;
      AKey: Word); virtual;
    procedure ShiftStateChange(ACharacter: UnicodeChar; AShiftState: TShiftState;
      AKey: Word); virtual;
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
  end;

  TTUIMainMenu = class;

  { TTUIScreen }

  TTUIScreen = class(TTUIComponent)
  private
    FMainMenu: TTUIMainMenu;
    FPattern: TTUIPixel;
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

  { TTUIMenuItem }

  TTUIMenuItem = class
  private
    FCaption: UnicodeString;
    FChecked: Boolean;
    FParent: TTUIMenuItem;
    FSubItems: TTUIMenuItems;
    FUsedCount: SizeInt;
    FVisible: Boolean;

    procedure SetCaption(AValue: UnicodeString);
    procedure SetChecked(AValue: Boolean);
    procedure SetVisible(AValue: Boolean);
  public
    constructor Create(const AParent: TTUIMenuItem); virtual;
    destructor Destroy; override;

    procedure IncUsage;
    procedure DecUsage;

    property Parent: TTUIMenuItem read FParent;
    property SubItems: TTUIMenuItems read FSubItems;
    property UsedCount: SizeInt read FUsedCount;
    property Visible: Boolean read FVisible write SetVisible;
    property Caption: UnicodeString read FCaption write SetCaption;
    property Checked: Boolean read FChecked write SetChecked;
  end;

  { TTUIMenu }

  TTUIMenu = class(TTUIComponent)
  private
    FItems: TTUIMenuItems;
  protected
    FBackground: TTUIColor;
    FForeground: TTUIColor;

    procedure DrawMenuBar(constref ASurface: TTUISurface);
    procedure DrawSubMenu(const AItem: TTUIMenuItem; constref ASurface: TTUISurface);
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
  public
    constructor Create(const ATerminal: TTUITerminal); override;

    procedure Paint(constref ASurface: TTUISurface); override;
    procedure Resize(AWidth, AHeight: Integer); override;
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
  end;

implementation

uses
  Topaz.SourceUtils;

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
    + Foreground.AsEscapeSequence(False) + Background.AsEscapeSequence(True)
    + Code;
end;

{ TTUISurface }

constructor TTUISurface.Create;
begin
  inherited Create;

  Bounds := TRect.Empty;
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
  Res: UnicodeString = '';
begin
  for y := 0 to Bounds.Height - 1 do
    for x := 0 to Bounds.Width - 1 do
      Res += Content[y * Bounds.Width + x].AsEscapeSequence();

  ConsoleWrite(Res);
end;

procedure TTUISurface.UpdatePixel(const AX, AY: LongInt; const APixel: TTUIPixel);
begin
  if (AX < 0) or (AY < 0) or (AX > Bounds.Right) or (AY > Bounds.Bottom) then
    exit;

  Content[AY * Bounds.Width + AX] := APixel;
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
end;

procedure TTUISurface.WriteText(const AText: UnicodeString; ARect: TRect;
  APixel: TTUIPixel; ATextAlignment: TTUISurfaceTextAlignment;
  ATextLayout: TTUISurfaceTextLayout; AUseEllipsis: Boolean);
var
  TextLen, i, j, LineStart, LineLen: LongInt;
  StartX, StartY: LongInt;
  SurfWidth: LongInt;
  P: PTUIPixel;
  VisibleWidth: LongInt;
  IsLastLine: Boolean;
const
  EllipsisChar: UnicodeChar = #$2026;
begin
  TextLen := Length(AText);

  if (TextLen = 0) or (ARect.Width <= 0) or (ARect.Height <= 0) then
    exit;

  SurfWidth := Bounds.Width;

  case ATextLayout of
    stlTop:
      StartY := ARect.Top;
    stlCenter:
      StartY := ARect.Top + (ARect.Height div 2);
    stlBottom:
      StartY := ARect.Bottom - 1;
  end;

  if (StartY < 0) or (StartY >= Bounds.Height) then
    exit;

  LineStart := 1;
  j := 0;

  while (LineStart <= TextLen) and (j < ARect.Height) do begin
    LineLen := TextLen - LineStart + 1;
    if LineLen > ARect.Width then
      LineLen := ARect.Width;

    IsLastLine := (j = ARect.Height - 1);

    if AUseEllipsis and IsLastLine and (LineStart + LineLen - 1 < TextLen) and
      (ARect.Width >= 1) then
        LineLen := ARect.Width;

    case ATextAlignment of
      staLeft:
        StartX := ARect.Left;
      staCenter:
        StartX := ARect.Left + (ARect.Width - LineLen) div 2;
      staRight:
        StartX := ARect.Right - LineLen;
    end;

    if (StartX < 0) or (StartX >= Bounds.Width) then
      break;

    VisibleWidth := LineLen;
    if StartX + VisibleWidth > Bounds.Width then
      VisibleWidth := Bounds.Width - StartX;
    if VisibleWidth <= 0 then
      break;

    P := @Content[(StartY + j) * SurfWidth + StartX];

    for i := 0 to VisibleWidth - 1 do begin
      if AUseEllipsis and IsLastLine and (LineStart + i > TextLen - 1) and
         (LineStart + LineLen - 1 < TextLen) then
        APixel.Code := EllipsisChar
      else
        APixel.Code := AText[LineStart + i];

      P^ := APixel;
      Inc(P);
    end;

    Inc(LineStart, LineLen);
    Inc(j);
  end;
end;

{ TTUIComponent }

procedure TTUIComponent.SetVisible(AValue: Boolean);
begin
  if FVisible = AValue then
    exit;

  FVisible := AValue;
  FTerminal.FNeedsRepaint := True;
end;

constructor TTUIComponent.Create(const ATerminal: TTUITerminal);
begin
  inherited Create;

  FTerminal := ATerminal;
  FChildren := nil;
  FVisible := True;
  FBounds := TRect.Empty;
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

  if (AEvent.Kind in [teMouseDown..teMouseDblClick]) and not FBounds.Contains(AEvent.MousePosition) then
    exit;

  Result := True;

  case AEvent.Kind of
    teClosed:
      Close;
    teKeyPressed:
      KeyPress(AEvent.Character, AEvent.ShiftState, AEvent.Key);
    teShiftStateChanged:
      ShiftStateChange(AEvent.Character, AEvent.ShiftState, AEvent.Key);
    teMouseDown:
      MouseDown(AEvent.MousePosition, AEvent.MouseButton, AEvent.MouseWheel);
    teMouseUp:
      MouseUp(AEvent.MousePosition, AEvent.MouseButton, AEvent.MouseWheel);
    teMouseMove:
      MouseMove(AEvent.MousePosition, AEvent.MouseButton, AEvent.MouseWheel);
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

procedure TTUIComponent.Paint(constref ASurface: TTUISurface);
begin
  //
end;

procedure TTUIComponent.Close;
begin
  //
end;

procedure TTUIComponent.KeyPress(ACharacter: UnicodeChar;
  AShiftState: TShiftState; AKey: Word);
begin
  //
end;

procedure TTUIComponent.ShiftStateChange(ACharacter: UnicodeChar;
  AShiftState: TShiftState; AKey: Word);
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

{ TTUIScreen }

constructor TTUIScreen.Create(const ATerminal: TTUITerminal);
begin
  inherited Create(ATerminal);

  FPattern := TTUIPixel.Create(' ', [], TTUIColor.Create(21, 20, 26), TTUIColor.Create(250, 250, 250));
  FMainMenu := TTUIMainMenu.Create(FTerminal);
end;

destructor TTUIScreen.Destroy;
begin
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
  Result := inherited ProcessEvent(AEvent) or FMainMenu.ProcessEvent(AEvent);
end;

procedure TTUIScreen.Paint(constref ASurface: TTUISurface);
begin
  inherited Paint(ASurface);

  ASurface.FillRect(ASurface.ClipRect, FPattern);

  if FMainMenu.Visible then
    FMainMenu.Draw(ASurface);
end;

procedure TTUIScreen.Resize(AWidth, AHeight: Integer);
begin
  inherited Resize(AWidth, AHeight);

  FMainMenu.Resize(AWidth, AHeight);
end;

{ TTUIMenuItem }

procedure TTUIMenuItem.SetCaption(AValue: UnicodeString);
begin
  if FCaption = AValue then
    exit;

  FCaption := AValue;
end;

procedure TTUIMenuItem.SetChecked(AValue: Boolean);
begin
  if FChecked = AValue then
    exit;

  FChecked := AValue;
end;

procedure TTUIMenuItem.SetVisible(AValue: Boolean);
begin
  if FVisible = AValue then
    exit;

  FVisible := AValue;
end;

constructor TTUIMenuItem.Create(const AParent: TTUIMenuItem);
begin
  inherited Create;

  FParent := AParent;
  FUsedCount := 0;
  FCaption := '';
  FVisible := True;
  FChecked := False;
  FSubItems.Init;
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
begin
  Px := TTUIPixel.Create(' ', [], FForeground, FBackground);
  x := 0;

  ASurface.FillRect(FBounds, Px);
  x := 1;

  for i := Low(FItems.Items) to High(FItems.Items) do begin
    if not FItems.Items[i].Visible then
      continue;

    r := TRect.Create(FBounds.Left + x, FBounds.Top, FBounds.Left + x + Length(FItems.Items[i].Caption), FBounds.Top + 1);

    if r.Right + 3 > ASurface.Bounds.Right then begin
      r := TRect.Create(FBounds.Right - 2, FBounds.Top, FBounds.Right, FBounds.Top + 1);

      ASurface.WriteText(
        TUISpecialSymbols[ssMoreArrow],
        r,
        TTUIPixel.Create(#0, MITextStyle[r.Contains(FTerminal.MousePosition)], FForeground, FBackground),
        staCenter, stlCenter             // todo: mousestate(s)? = [in, out, down, up, dragging, ...]
      );

      break;
    end;

    ASurface.WriteText(
      FItems.Items[i].Caption,
      r,
      TTUIPixel.Create(#0, MITextStyle[r.Contains(FTerminal.MousePosition)], FForeground, FBackground),
      staCenter, stlCenter
    );
    x += 2 + Length(FItems.Items[i].Caption);
  end;
end;

procedure TTUIMenu.DrawSubMenu(const AItem: TTUIMenuItem; constref
  ASurface: TTUISurface);
begin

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

constructor TTUIMainMenu.Create(const ATerminal: TTUITerminal);
begin
  inherited Create(ATerminal);


end;

procedure TTUIMainMenu.Paint(constref ASurface: TTUISurface);
begin
  inherited Paint(ASurface);

  DrawMenuBar(ASurface);
end;

procedure TTUIMainMenu.Resize(AWidth, AHeight: Integer);
begin
  inherited Resize(AWidth, AHeight);

  Bounds := TRect.Create(0, 0, AWidth, 0);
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

  GetConsoleMode(HIn, State.InMode);
  GetConsoleMode(HOut, State.OutMode);

  SetConsoleMode(HIn, State.InMode and not (ENABLE_LINE_INPUT or ENABLE_ECHO_INPUT or ENABLE_PROCESSED_INPUT));
  SetConsoleMode(HOut, State.OutMode or ENABLE_VIRTUAL_TERMINAL_PROCESSING);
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

  Write(AEC_ALTERNATE_BUFFER_OFF);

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
  FNeedsRepaint := True;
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
              Event.Key := Ord(C);
              Event.Character := C;
              Event.ShiftState := [];
              PushEvent(Event);
            end;
        else
          begin
            Event.Kind := teKeyPressed;
            Event.Key := Ord(C);
            Event.Character := C;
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
            Event.Key := Ord(C);
            Event.Character := C;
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
                Event.Character := #0;
                Event.ShiftState := [];

                case C of
                  'A': Event.Key := 38;
                  'B': Event.Key := 40;
                  'C': Event.Key := 39;
                  'D': Event.Key := 37;
                end;

                PushEvent(Event);
                State := psNormal;
              end;
            '~':
              begin
                Event.Kind := teKeyPressed;
                Event.Character := #0;
                Event.ShiftState := [];

                case TermParam[0] of
                  1, 7: Event.Key := 36; // Home
                  4, 8: Event.Key := 35; // End
                  2: Event.Key := 45; // Insert
                  3: Event.Key := 46; // Delete
                  5: Event.Key := 33; // PageUp
                  6: Event.Key := 34; // PageDown
                  11..24:
                    Event.Key := 112 + (TermParam[0] - 11); // F1–F12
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
  FSurface.Free;

  inherited Destroy;
end;

procedure TTUITerminal.Render;
begin
  FNeedsRepaint := False;
  FScreen.Draw(FSurface);

  ConsoleWrite(AEC_CLEAR_SCROLLBACK + AEC_RESET_CURSOR);
  FSurface.Flush;
  ConsoleWrite(AEC_RESET);

  UpdateCursor;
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

