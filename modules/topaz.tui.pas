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
    ssArrowLeft, ssArrowTop, ssArrowRight, ssArrowBottom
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
    #$23F4, #$23F6, #$23F5, #$23F7
  );

type

  TTUISurfaceTextAlignment = (staLeft, staCenter, staRight);
  TTUISurfaceTextLayout = (stlTop, stlCenter, stlBottom);

  { TTUISurface }

  TTUISurface = record
  public
    Bounds: TRect;
    Content: TTUIPixels;
  public
    procedure Init;

    procedure Resize(const AWidth, AHeight: LongInt);
    procedure Origin(const ALeft, ATop: LongInt);
    procedure Offset(const ALeft, ATop: LongInt);

    procedure UpdatePixel(const AX, AY: LongInt; const APixel: TTUIPixel); inline;

    procedure Clear; inline;
    procedure FillRect(ARect: TRect; APixel: TTUIPixel);
    procedure StrokeRect(ARect: TRect; APixel: TTUIPixel;
      ALineType: TTUILineType); inline;
    procedure Rectangle(ARect: TRect; AFill, ABorder: TTUIPixel;
      ALineType: TTUILineType); inline;
    procedure Line(AFrom, ATo: TPoint; APixel: TTUIPixel);

    procedure WriteText(const AText: UnicodeString; ARect: TRect; APixel: TTUIPixel;
      ATextAlignment: TTUISurfaceTextAlignment = staLeft;
      ATextLayout: TTUISurfaceTextLayout = stlTop);
  end;

  PTUISurface = ^TTUISurface;

  TTUIComponent = class;
  TTUIComponents = array of TTUIComponent;

  { TTUIComponent }

  TTUIComponent = class
  private
    FChildren: TTUIComponents;
    FSurface: TTUISurface;
  public
    constructor Create;

    procedure Draw(const ASurface: PTUISurface);
    procedure Redraw; virtual;

    property Surface: TTUISurface read FSurface;
    property Children: TTUIComponents read FChildren;
  end;

  { TTUIScreen }

  TTUIScreen = class(TTUIComponent)

  end;

  { TTUITerminal }

  TTUITerminal = class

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
  Result := AEC_RESET + TextStyles.AsEscapeSequence
    + Foreground.AsEscapeSequence(False) + Background.AsEscapeSequence(True)
    + Code;
end;

{ TTUISurface }

procedure TTUISurface.Init;
begin
  Bounds := TRect.Empty;
  Content := nil;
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

procedure TTUISurface.UpdatePixel(const AX, AY: LongInt; const APixel: TTUIPixel);
begin
  if (AX < 0) or (AY < 0) or (AX > Bounds.Right) or (AY > Bounds.Bottom) then
    exit;

  Content[AY * Bounds.Width + AX] := APixel;
end;

procedure TTUISurface.Clear;
begin
  FillRect(TRect.Create(0, 0, Bounds.Width, Bounds.Height), TUIEmptyPixel);
end;

procedure TTUISurface.FillRect(ARect: TRect; APixel: TTUIPixel);
var
  x, y: LongInt;
  RowWidthInBytes: PtrInt;
  FirstRowPtr, DestPtr: PTUIPixel;
begin
  if (ARect.Left > ARect.Right) or (ARect.Top > ARect.Bottom) then
    exit;

  ARect.Left := EnsureRange(ARect.Left, 0, Bounds.Width + 1);
  ARect.Top := EnsureRange(ARect.Top, 0, Bounds.Height + 1);
  ARect.Right := EnsureRange(ARect.Right, ARect.Left, Bounds.Width + 1);
  ARect.Bottom := EnsureRange(ARect.Bottom, ARect.Top, Bounds.Height + 1);

  RowWidthInBytes := (ARect.Right - ARect.Left + 1) * SizeOf(TTUIPixel);
  FirstRowPtr := @Content[ARect.Top * Bounds.Width + ARect.Left];

  for x := 0 to (ARect.Right - ARect.Left) do
    (FirstRowPtr + x)^ := APixel;

  for y := ARect.Top + 1 to ARect.Bottom do begin
    DestPtr := @Content[y * Bounds.Width + ARect.Left];
    Move(FirstRowPtr^, DestPtr^, RowWidthInBytes);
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
    if (CurrentX >= 0) and (CurrentX < Bounds.Width) and (CurrentY >= 0) and (CurrentY < Bounds.Height) then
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
  ATextLayout: TTUISurfaceTextLayout);
begin

end;

{ TTUIComponent }

constructor TTUIComponent.Create;
begin
  FSurface.Init;
  FChildren := nil;
end;

procedure TTUIComponent.Draw(const ASurface: PTUISurface);
begin

end;

procedure TTUIComponent.Redraw;
begin

end;

end.

