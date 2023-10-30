unit CIDE.Utils;

{$mode ObjFPC}{$H+}
{$inline on}

interface

uses
  Classes, SysUtils, Graphics, Forms, Themes, Controls, Math
  {$IFDEF WINDOWS}, Windows, DwmApi, UxTheme{$ENDIF};

var
  AccentColor: TColor = $00007CFF;
  AccentTextColor: TColor = $009E054B;
  AccentBorderColor: TColor = $004C13FF;

  DarkModeActive: Boolean = False;

procedure SetupFormTitleBar(AForm: TCustomForm); inline;
procedure SetControlDarkMode(AControl: TWinControl; const AActive: Boolean); inline;
procedure ApplyFormShadow(AForm: TCustomForm); inline;
function FindFormControl(AForm: TCustomForm; AClass: TControlClass): TControl;

{$IFDEF WINDOWS}
const
  PrevWndProc: WNDPROC = nil;

function WndCallback(AHWnd: HWND; uMsg: UINT; wParam: WParam; lParam: LParam): LRESULT; stdcall;
{$ENDIF}

implementation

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
  if not Assigned(AControl) then exit;

  {$IFDEF WINDOWS}
  if AActive then
    SetWindowTheme(AControl.Handle, 'DarkMode_Explorer', nil)
  else
    SetWindowTheme(AControl.Handle, 'Explorer', nil);
  {$ENDIF}

  AControl.Invalidate;
end;

procedure ApplyFormShadow(AForm: TCustomForm);
{$IFDEF WINDOWS}
const
  m: MARGINS = (cxLeftWidth: 0; cxRightWidth: 0; cyTopHeight: 1; cyBottomHeight: 0);
var
  wcp: DWord = 1; {DWMWCP_ROUND = 2}
  rp: DWord = DWMNCRP_ENABLED;
{$ENDIF}
begin
  {$IFDEF WINDOWS}
  DwmExtendFrameIntoClientArea(AForm.Handle, @m);
  DwmSetWindowAttribute(AForm.Handle, 33{DWMWA_WINDOW_CORNER_PREFERENCE}, @wcp, SizeOf(wcp));
  DwmSetWindowAttribute(AForm.Handle, DWMWA_NCRENDERING_POLICY, @rp, SizeOf(rp));
  {$ENDIF}
end;

function FindFormControl(AForm: TCustomForm; AClass: TControlClass): TControl;
var
  i: Integer;
begin
  Result := nil;
  if not Assigned(AForm) then exit;

  for i := 0 to AForm.ControlCount-1 do
    if AForm.Controls[i] is AClass then
      exit(AForm.Controls[i]);
end;

{$ifdef windows}
function WndCallback(AHWnd: HWND; uMsg: UINT; wParam: WParam; lParam: LParam): LRESULT; stdcall;
const
  OBJID_MENU = LONG($FFFFFFFD);
var
  dc: HDC;
  brush: TBrush;
  clientRect, windowRect: TRect;
  mbi: MENUBARINFO;
begin
  case uMsg of
     WM_NCPAINT,
     WM_NCACTIVATE: begin
       Result := Windows.DefWindowProc(AHWnd, uMsg, WParam, LParam);

       FillChar(mbi{%H-}, SizeOf(mbi), 0);
       mbi.cbSize := SizeOf(mbi);
       if not GetMenuBarInfo(AHWnd, OBJID_MENU, 0, @mbi) then
         exit;

       dc := GetWindowDC(AHWnd);
       try
         GetClientRect(AHWnd, clientRect);
         MapWindowPoints(AHWnd, 0, clientRect, 2);
         GetWindowRect(AHWnd, windowRect);
         OffsetRect(clientRect, -windowRect.Left, -windowRect.Top);
         clientRect.bottom := clientRect.Top;
         Dec(clientRect.Top);

         brush := TBrush.Create;
         brush.Color := IfThen(DarkModeActive, $252525, $f8f8f8);
         FillRect(dc, clientRect, brush.Reference.Handle);
         FreeAndNil(brush);
       finally
         ReleaseDC(AHWnd, dc);
       end;
       exit;
     end;
  end;

  if Assigned(PrevWndProc) then
    Result := CallWindowProc(PrevWndProc, AHWnd, uMsg, WParam, LParam);
end;
{$endif}

initialization
  {$IFDEF WINDOWS}
  InitDwmLibrary;
  {$ENDIF}

end.

