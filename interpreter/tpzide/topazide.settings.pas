unit TopazIDE.Settings;

{$mode objfpc}{$H+}

interface

uses
  Windows, Classes, SysUtils, Forms, Themes, DwmApi, ATScrollBar, Graphics;

procedure SetupFormTitleBar(AForm: TCustomForm);
procedure SetupScrollBar(AScrollbar: TATScrollbar);

implementation

procedure SetupFormTitleBar(AForm: TCustomForm);
const
  DWMWA_USE_IMMERSIVE_DARK_MODE_BEFORE_20H1: Integer = 19;
  DWMWA_USE_IMMERSIVE_DARK_MODE: Integer = 20;
  DWMWA_BORDER_COLOR = 34;
  DWMWA_CAPTION_COLOR = 35;
  DWMWA_TEXT_COLOR = 36;

  IsDarkMode: BOOL = true;
  AppColor: COLORREF = $000083FF;
begin
  {$IFDEF WINDOWS}
  // Windows 10
  DwmSetWindowAttribute(AForm.Handle, DWMWA_USE_IMMERSIVE_DARK_MODE, @IsDarkMode, SizeOf(IsDarkMode));
  // Windows 11
  DwmSetWindowAttribute(AForm.Handle, DWMWA_CAPTION_COLOR, @AppColor, SizeOf(AppColor));
  {$ENDIF}
end;

procedure SetupScrollBar(AScrollbar: TATScrollbar);
begin
  with AScrollbar.Theme^ do
  begin
    ColorBG:= $d0d0d0;
    ColorBorder:= clLtGray;
    ColorThumbBorder:= $808080;
    ColorThumbFill:= $c0c0c0;
    ColorThumbFillOver:= $d0d0d0;
    ColorThumbFillPressed:= $e0c0c0;
    ColorThumbDecor:= ColorThumbBorder;
    ColorThumbDecor2:= clWhite;

    ColorArrowBorder:= $808080;
    ColorArrowFill:= $c0c0c0;
    ColorArrowFillOver:= $d0d0d0;
    ColorArrowFillPressed:= $e0a0a0;

    ColorArrowSign:= $404040;
    ColorScrolled:= $d0b0b0;

    InitialSize:= 16;
    ScalePercents:= 100;
    ArrowStyleH:= asaArrowsNormal;
    ArrowStyleV:= asaArrowsNormal;
    ArrowSize:= 2;
    ArrowLengthPercents:= 100;
    BorderSize:= 0;
    TimerInterval:= 200;
    DirectJumpOnClickPageUpDown:= false;
    ClickFocusesParentControl:= true;

    MinSizeToShowThumb:= 10;
    ThumbMinSize:= 8;
    ThumbMarkerOffset:= 3;
    ThumbMarkerMinimalSize:= 20;
    ThumbMarkerDecorSize:= 2;
    ThumbMarkerDecorSpace:= 2;
    ThumbMarkerDecorDouble:= false;
    ThumbRoundedRect:= false;
  end;
end;

initialization
  InitDwmLibrary;

end.

