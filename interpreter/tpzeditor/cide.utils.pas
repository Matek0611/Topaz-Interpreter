unit CIDE.Utils;

{$mode ObjFPC}{$H+}
{$inline on}

interface

uses
  Classes, SysUtils, Graphics, Forms, Themes, Controls;

var
  AccentColor: TColor = $00007CFF;
  AccentTextColor: TColor = $009E054B;
  AccentBorderColor: TColor = $004C13FF;

procedure SetupFormTitleBar(AForm: TCustomForm); inline;
procedure SetControlDarkMode(AControl: TWinControl; const AActive: Boolean); inline;

implementation

{$IFDEF WINDOWS}
uses Windows, DwmApi, UxTheme;
{$ENDIF}

procedure SetupFormTitleBar(AForm: TCustomForm);
const
  //DWMWA_USE_IMMERSIVE_DARK_MODE_BEFORE_20H1: Integer = 19;
  DWMWA_USE_IMMERSIVE_DARK_MODE: Integer = 20;
  DWMWA_BORDER_COLOR = 34;
  DWMWA_CAPTION_COLOR = 35;
  DWMWA_TEXT_COLOR = 36;
  IsDarkMode: BOOL = true;
var
  AppTitleBackground, AppBorder, AppTitleText: COLORREF;
begin
  AppTitleBackground := AccentColor;
  AppBorder := AccentBorderColor;
  AppTitleText := AccentTextColor;

  {$IFDEF WINDOWS}
  // Windows 10
  DwmSetWindowAttribute(AForm.Handle, DWMWA_USE_IMMERSIVE_DARK_MODE, @IsDarkMode, SizeOf(IsDarkMode));
  // Windows 11
  DwmSetWindowAttribute(AForm.Handle, DWMWA_CAPTION_COLOR, @AppTitleBackground, SizeOf(AppTitleBackground));
  DwmSetWindowAttribute(AForm.Handle, DWMWA_BORDER_COLOR, @AppBorder, SizeOf(AppBorder));
  DwmSetWindowAttribute(AForm.Handle, DWMWA_TEXT_COLOR, @AppTitleText, SizeOf(AppTitleText));
  {$ENDIF}
end;

procedure SetControlDarkMode(AControl: TWinControl; const AActive: Boolean);
begin
  {$IFDEF WINDOWS}
  if AActive then
    SetWindowTheme(AControl.Handle, 'DarkMode_Explorer', nil)
  else
    SetWindowTheme(AControl.Handle, 'Explorer', nil);
  {$ENDIF}

  AControl.Invalidate;
end;

initialization
  {$IFDEF WINDOWS}
  InitDwmLibrary;
  {$ENDIF}

end.

