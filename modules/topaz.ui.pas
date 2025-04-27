unit Topaz.UI;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  {$IFDEF DARWIN}
  MacOSAll, CocoaAll,
  {$ENDIF}
  {$IFDEF WINDOWS}
  Windows, ComObj,
  {$ENDIF}
  Classes, SysUtils;

{$packenum 1}

type

  PTopazUIApplication = ^TTopazUIApplication;
  PTopazUIWindow = ^TTopazUIWindow;

  TTopazUIEventType = (
    uieCreate, uieDestroy,
    uiePaint
  );

  TTopazUIEvent = procedure(AType: TTopazUIEventType; AData, AResult: Pointer);

  { TTopazUIBoxPart }

  TTopazUIBoxPart = packed record
  public
    Left, Top, Right, Bottom: Int64;
  public
    constructor Create(ALeft, ATop, ARight, ABottom: Int64);
    constructor Create(AInline, ABlock: Int64);
    constructor Create(AAll: Int64);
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
    wupTitle,
    wupBoxMargins, wupBoxPadding
  );
  TTopazUIWindowUpdateParts = set of TTopazUIWindowUpdatePart;

  TTopazUIWindowBorderStyle = (
    wbsNormal,
    wbsPlain, wbsBorderless,
    wbsDialog, wbsUtility
  );

  { TTopazUIWindow }

  TTopazUIWindow = packed record
  public
    Base: TTopazUIControl;
    Application: PTopazUIApplication;
    Parent: PTopazUIWindow;
    Title: UnicodeString;
    Sizeable: Boolean;
    BorderStyle: TTopazUIWindowBorderStyle;
  public
    procedure Init(ASelf: PTopazUIWindow; AApplication: PTopazUIApplication;
      AParent: PTopazUIWindow);
    procedure Done;

    procedure Update(AParts: TTopazUIWindowUpdateParts);

    procedure Show;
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

    function ScaleValue(AValue: Int64): Int64;
  end;

{$packenum default}

const
  TOPAZ_WINDOW_WIDTH_DEF = 350;
  TOPAZ_WINDOW_HEIGHT_DEF = 200;

implementation

procedure InitializeUI; forward;
procedure FinalizeUI; forward;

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
  Right := AAll;
  Right := AAll;
  Bottom := AAll;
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

initialization
  InitializeUI;

finalization
  FinalizeUI;

end.

