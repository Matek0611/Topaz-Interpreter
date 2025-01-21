unit Topaz.CUI;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}
{$WARN 3031 off : Values in enumeration types have to be ascending}

interface

uses
  Classes, SysUtils, Types, Math,
  Topaz.NativesAPI, Topaz.SourceUtils;

type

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

    class operator :=(AValue: UnicodeChar): TTCUIChar;
    class operator :=(AValue: TTCUIChar): UnicodeChar;
  end;

  TTCUIChars = array of TTCUIChar;
  TTCUICharOffsets = array of TTCUIChars;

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
    ShortcutPosition: Integer;
    ShortcutColor: TTCUIColorSet;
  public
    constructor Create(APosition: TPoint; AFlags: TTCUITextParamsFlags = [];
      AWidth: Integer = 0; AAlign: TAlignment = taLeftJustify;
      AVerticalAlign: TVerticalAlignment = taVerticalCenter;
      AShortcutPosition: Integer = -1);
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
    ssCheckboxOff, ssCheckboxOn, ssRadioOff, ssRadioOn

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
    procedure WriteText(const AText: UnicodeString; const AParams: TTCUITextParams);

    procedure ResetClip; inline;
    procedure UpdateClipRect(ARect: TRect); inline;
    procedure UpdateClipMargins(AMargins: TRect); inline;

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
    #$2610, #$2611, #$25CB, #$25CF

  );

implementation

function HasEnvVar(AName: UnicodeString): Boolean; inline;
begin
  Result := GetEnvironmentVariable(AName) <> '';
end;

function EnvVar(AName: UnicodeString): UnicodeString; inline;
begin
  Result := GetEnvironmentVariable(AName);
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
  AVerticalAlign: TVerticalAlignment; AShortcutPosition: Integer);
begin
  Position := APosition;
  Flags := AFlags;
  Width := AWidth;
  Align := AAlign;
  VerticalAlign := AVerticalAlign;
  ShortcutPosition := AShortcutPosition;
  Color := TCUIEmptyColorSet;
  ShortcutColor := TCUIEmptyColorSet;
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

procedure TTCUIRenderer.WriteText(const AText: UnicodeString;
  const AParams: TTCUITextParams);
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
    SetLength(FOffsets[y], AWidth);

    for x := 0 to AWidth-1 do begin
      FOffsets[y, x] := AFill;
      FChars[y * x + x] := AFill;
    end;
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
    SetLength(FOffsets[y], AWidth);

    for x := IfThen(y < FHeight, Min(FWidth, AWidth), 0) to AWidth-1 do begin
      FOffsets[y, x] := AFill;
      FChars[y * x + x] := AFill;
    end;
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

initialization
  TTCUIColor.FSystemLevel := DetermineSystemColorLevel;
  TerminalVirtualProcessing := TTCUIColor.FSystemLevel > cl16;

end.

