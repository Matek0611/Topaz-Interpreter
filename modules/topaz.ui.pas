unit Topaz.UI;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}
{$modeswitch typehelpers}
{$macro on}
{$ifdef Darwin}
  {$modeswitch objectivec2}
{$endif}

interface

uses
  {$ifdef Darwin}
  MacOSAll, CocoaAll,
  {$endif}
  {$ifdef Windows}
  Windows, ComObj, DwmApi, UxTheme, CommCtrl,
  {$endif}
  Classes, SysUtils;

{$packenum 1}

type

  PTopazUIApplication = ^TTopazUIApplication;
  PTopazUIWindow = ^TTopazUIWindow;

  TTopazUIColor = type $00000000..$FFFFFFFF; // #RRGGBBAA

  { TTopazUIColorHelper }

  TTopazUIColorHelper = type helper for TTopazUIColor
  public
    function IsTransparent: Boolean;
    function HasTransparency: Boolean;
  end;

  TTopazUIEventType = (
    uieCreate, uieDestroy,
    uiePaint,
    uieHitTest
  );

  TTopazUIEvent = function(AType: TTopazUIEventType; AData, AResult: Pointer): Boolean;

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

  { TTopazUIControl }

  TTopazUIControl = packed record
  public
    Handle: UInt64;
    Events: TTopazUIEvent;
    Box: TTopazUIBox;
  public
    procedure Reset;
    function Initialized: Boolean;
  end;

  TTopazUIWindowUpdatePart = (
    wupBoxBounds, wupBoxPadding,
    wupTitle,
    wupTitlebarButtons, wupTitlebarColor, wupTitlebarVisibility,
    wupResizeable, wupColor, wupEffects, wupOpacity,
    wupBorderStyle, wupBorderColor, wupBorderVisibility
  );
  TTopazUIWindowUpdateParts = set of TTopazUIWindowUpdatePart;

  TTopazUIWindowEffect = (
    weDark = 1, weShadow, weBlur
  );
  TTopazUIWindowEffects = set of TTopazUIWindowEffect;

  TTopazUIWindowTitlebarButton = (
    wtbMinimize, wtbMaximizeOrRestore, wtbClose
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
    SelfPtr: ^TTopazUIWindow;
    Base: TTopazUIControl;
    Application: PTopazUIApplication;
    Parent: PTopazUIWindow;
    Titlebar: TTopazUIWindowTitlebar;
    Resizeable: Boolean;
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

    procedure Show;

    function ScaleValue(AValue: Int64): Int64; overload;
    function ScaleValue(AValue: Double): Double; overload;
  end;

  { TTopazUIApplication }

  TTopazUIApplication = packed record
  public
    Handle: UInt64;
    Terminated: Boolean;
    PPI: UInt16;
    Windows: array of PTopazUIWindow;
  public
    procedure Init;
    procedure Done;

    procedure Run;

    function ScaleValue(AValue: Int64): Int64; overload;
    function ScaleValue(AValue: Double): Double; overload;

    function CreateWindow(AParent: PTopazUIWindow = nil): PTopazUIWindow;
    function RemoveWindow(AWindow: PTopazUIWindow): Boolean;
    procedure ClearWindows;
  end;

{$packenum default}

  function TopazApplication: PTopazUIApplication;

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

procedure InitializeUI; forward;
procedure FinalizeUI; forward;

{ TTopazUIColorHelper }

function TTopazUIColorHelper.IsTransparent: Boolean;
begin
  Result := (Self and $000000FF) = 0;
end;

function TTopazUIColorHelper.HasTransparency: Boolean;
begin
  Result := (Self and $000000FF) < $FF;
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

{ TTopazUIWindow }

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
  i, wpos: SizeInt;
begin
  Result := false;
  wpos := -1;

  if not Assigned(AWindow) or (AWindow^.Application <> @Self) then
    exit;

  for i := Low(Windows) to High(Windows) do
    if Windows[i] = AWindow then begin
      wpos := i;
      break;
    end;

  if wpos < 0 then
    exit;

  Delete(Windows, wpos, 1);
  AWindow^.Done;
  Dispose(AWindow);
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

function TopazApplication: PTopazUIApplication;
begin
  if not Assigned(App) then begin
    New(App);
    App^.Init;
  end;

  Result := App;
end;

initialization
  InitializeUI;

finalization
  FinalizeUI;

  if Assigned(App) then begin
    App^.Done;
    Dispose(App);
  end;

end.

