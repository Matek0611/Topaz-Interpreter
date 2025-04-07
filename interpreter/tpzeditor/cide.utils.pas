unit CIDE.Utils;

{$mode ObjFPC}{$H+}{$Q-}{$R-}
{$inline on}
{$IFDEF DARWIN}{$modeswitch objectivec2}{$ENDIF}

interface

uses
  Classes, SysUtils, Graphics, Forms, Themes, Controls, Math, GraphUtil, Menus,
  Process, gettext, LCLTranslator, attabs
  {$IFDEF WINDOWS}, Windows, DwmApi, UxTheme{$ENDIF}
  {$IFDEF DARWIN}, CocoaAll, CocoaUtils{$ENDIF};

var
  AccentColor: TColor = $00007CFF;
  AccentTextColor: TColor = $009E054B;
  AccentBorderColor: TColor = $004C13FF;
  AccentTitleBarColor: TColor = $002E2E2E;

  DarkModeActive: Boolean = False;

  TitleBarMouseDown: Boolean = False;

  FixedFontList: TStringList = nil;
  AppLangsDir: UnicodeString = './../lang';

procedure SetupFormTitleBar(AForm: TCustomForm; ARemoveTitle: Boolean = False); inline;
procedure SetControlDarkMode(AControl: TWinControl; const AActive: Boolean); inline;
procedure ApplyFormShadow(AForm: TCustomForm); inline;
function FindFormControl(AForm: TCustomForm; AClass: TControlClass): TControl;
function TitleBarRect(AForm: TForm): TRect;

function Lighten(ARGB: TColor; APercentage: Integer): TColor;
function DefaultFixedFont: String;
function ProgramPath(AIncludePath: UnicodeString = ''): UnicodeString;
procedure TranslateApp(ALangFileName: String);

{$IFDEF WINDOWS}
type
  TCustomTitleBarHoveredButton = (ctbNone, ctbMinimize, ctbMaximize, ctbClose);

  { TCustomTitleBarButtonRects }

  TCustomTitleBarButtonRects = record
    Minimize, Maximize, Close: TRect;
  end;

var
  PrevWndProc: WNDPROC = nil;
  MainFormInst: TForm = nil;

const
  WIN32_BTN_SIZE = 47;

procedure Win32MenuApplyBackColor(AHandle: HMENU; AColor: TColor);
function Win32TitleBarRect(AForm: TForm): TRect;
function Win32TitleBarButtonRects(AForm: TForm): TCustomTitleBarButtonRects;
function WndCallback(AHWnd: HWND; uMsg: UINT; wParam: WParam; lParam: LParam): LRESULT; stdcall;
{$ENDIF}

{$ifdef Darwin}
var
  AppMenuOffset: Integer;

procedure TranslateAppMenuItems;
{$endif}

resourcestring
  APP_LANG_ID = 'en-US';
  APP_LANG_CODE = 'en';
  APP_LANG_NAME = 'English';

  APP_LANG_CHANGE_INFO = 'The application must be restarted for the new translation to be properly applied.';
  APP_INFO = 'Compact integrated development environment for the Topaz language';

  APPLE_APPMENU_SERVICES = 'Services';
  APPLE_APPMENU_HIDE_APP = 'Hide Topaz Compact IDE';
  APPLE_APPMENU_HIDE_OTHERS = 'Hide Others';
  APPLE_APPMENU_SHOW_ALL = 'Show All';
  APPLE_APPMENU_QUIT = 'Quit Topaz Compact IDE';

implementation

{$IFDEF DARWIN}

procedure NSSetControlAppearance(AControl: TWinControl; DarkMode: Boolean);
var
  Appearance: NSAppearance;
begin
  if DarkMode then
    Appearance := NSAppearance.appearanceNamed(NSAppearanceNameVibrantDark)
  else
    Appearance := NSAppearance.appearanceNamed(NSAppearanceNameVibrantLight);

  NSView(AControl.Handle).setAppearance(Appearance);
end;

procedure NSSetWindowAppearance(AWindow: NSWindow; DarkMode: Boolean);
var
  Appearance: NSAppearance;
begin
  if DarkMode then
    Appearance := NSAppearance.appearanceNamed(NSAppearanceNameVibrantDark)
  else
    Appearance := NSAppearance.appearanceNamed(NSAppearanceNameVibrantLight);

  AWindow.setAppearance(Appearance);
end;

procedure SetAppAppearance(DarkMode: Boolean);
var
  Appearance: NSAppearance;
begin
  if DarkMode then
    Appearance := NSAppearance.appearanceNamed(NSAppearanceNameVibrantDark)
  else
    Appearance := NSAppearance.appearanceNamed(NSAppearanceNameVibrantLight);

  NSApp.setAppearance(Appearance);
end;

{$ENDIF}

procedure SetupFormTitleBar(AForm: TCustomForm; ARemoveTitle: Boolean = False);
{$IFDEF WINDOWS}
const
  //DWMWA_USE_IMMERSIVE_DARK_MODE_BEFORE_20H1: Integer = 19;
  DWMWA_USE_IMMERSIVE_DARK_MODE: Integer = 20;
  DWMWA_BORDER_COLOR = 34;
  DWMWA_CAPTION_COLOR = 35;
  DWMWA_TEXT_COLOR = 36;
  IsDarkMode: BOOL = true;
{$ENDIF}
{$ifdef Darwin}
var
  TitlebarView: NSView;
  FrameRect: NSRect;
{$endif}
var
  AppTitleBackground, AppBorder, AppTitleText: {$IFNDEF WINDOWS}TColor{$ELSE}COLORREF{$ENDIF};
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
  {$IFDEF DARWIN}
  NSView(AForm.Handle).window.setTitlebarAppearsTransparent(ARemoveTitle);
  NSView(AForm.Handle).window.setStyleMask(NSView(AForm.Handle).window.styleMask or NSMiniaturizableWindowMask or NSResizableWindowMask or IfThen(ARemoveTitle, NSFullSizeContentViewWindowMask or NSWindowTitleHidden));
  NSView(AForm.Handle).window.setMovableByWindowBackground(true);
  {$ENDIF}

  if ARemoveTitle then begin
    AForm.Caption := '';
    {$ifdef Darwin}
    NSView(AForm.Handle).window.setRepresentedURL(nil);
    {$else}
    // AForm.Icon.Clear;
    {$endif}
  end;
end;

procedure SetControlDarkMode(AControl: TWinControl; const AActive: Boolean);
begin
  if not Assigned(AControl) then
    {$ifdef Darwin}
    begin
      SetAppAppearance(AActive);
      exit;
    end
    {$else}
      exit
    {$endif};

  {$IFDEF WINDOWS}
  if AActive then
    SetWindowTheme(AControl.Handle, 'DarkMode_Explorer', nil)
  else
    SetWindowTheme(AControl.Handle, 'Explorer', nil);
  {$ENDIF}
  {$ifdef Darwin}
  if AControl is TCustomForm then
    NSSetWindowAppearance(NSView(AControl.Handle).window, AActive)
  else
    NSSetControlAppearance(AControl, AActive);
  {$endif}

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

function TitleBarRect(AForm: TForm): TRect;
begin
  {$ifdef windows}
  Result := Win32TitleBarRect(AForm);
  {$else}
  Result := TRect.Create(0, 0, AForm.Width, ScaleY(40, 96));
  {$ifdef Darwin}Result.Offset(ScaleY(75, 96), 0){$endif}
  {$endif}
end;

function Brightness(AColor: TColor): double;
begin
  Result := 0.2126 * Red(AColor) + 0.7152 * Green(AColor) + 0.0722 * Blue(AColor);
end;

function Lighten(ARGB: TColor; APercentage: Integer): TColor;
var
  H, S, L: Word;
begin
  ColorRGBToHLS(ARGB, H, L, S);
  L := (Cardinal(L) * APercentage) div 100;
  Result := ColorHLSToRGB(H, L, S);
end;

function DefaultFixedFont: String;
begin
  if FixedFontList.IndexOf('JetBrains Mono') > -1 then
    Result := 'JetBrains Mono'
  else if FixedFontList.IndexOf('Cascadia Code') > -1 then
    Result := 'Cascadia Code'
  else if FixedFontList.IndexOf('Menlo') > -1 then
    Result := 'Menlo'
  else if FixedFontList.IndexOf('Consolas') > -1 then
    Result := 'Consolas'
  else if FixedFontList.IndexOf('Courier New') > -1 then
    Result := 'Courier New'
  else Result := 'monospace';
end;

{$ifdef Darwin}
procedure SetAppLanguage(const LangCode: string);
var
  defaults: NSUserDefaults;
  languages: NSArray;
begin
  languages := NSArray.arrayWithObject(NSSTR(LangCode));
  defaults := NSUserDefaults.standardUserDefaults;
  defaults.setObject_forKey(languages, NSSTR('AppleLanguages'));
  defaults.synchronize;
end;

procedure TranslateAppMenuItems;
var
  appMenu: NSMenu;
begin
  appMenu := NSApp.mainMenu.itemAtIndex(0).submenu;

  if appMenu.numberOfItems < 1 then
    exit;

  appmenu.itemAtIndex(AppMenuOffset).setTitle(StrToNSStr(APPLE_APPMENU_SERVICES));
  appMenu.itemAtIndex(AppMenuOffset + 2).setTitle(StrToNSStr(APPLE_APPMENU_HIDE_APP));
  appMenu.itemAtIndex(AppMenuOffset + 3).setTitle(StrToNSStr(APPLE_APPMENU_HIDE_OTHERS));
  appMenu.itemAtIndex(AppMenuOffset + 4).setTitle(StrToNSStr(APPLE_APPMENU_SHOW_ALL));
  appMenu.itemAtIndex(AppMenuOffset + 6).setTitle(StrToNSStr(APPLE_APPMENU_QUIT));
end;
{$endif}

function ProgramPath(AIncludePath: UnicodeString): UnicodeString;
begin
  Result := {%H-}ExtractFilePath(Application.ExeName);
  {$ifdef Darwin}
  Result := {%H-}ExpandFileName(IncludeTrailingPathDelimiter(Result) + './../../../');
  {$endif}

  if AIncludePath <> '' then
    Result := {%H-}IncludeTrailingPathDelimiter(ExpandFileName(IncludeTrailingPathDelimiter(Result) + AIncludePath));
end;

procedure TranslateApp(ALangFileName: String);
begin
  if ALangFileName = '' then
    ResetResourceTables
  else
    TranslateResourceStrings(ALangFileName);

  SetDefaultLang(APP_LANG_CODE, ProgramPath(AppLangsDir){%H-});

  {$ifdef Darwin}
  SetAppLanguage(APP_LANG_ID);
  {$endif}
end;

{$ifdef windows}
procedure Win32MenuApplyBackColor(AHandle: HMENU; AColor: TColor);
var
  mi: TMENUINFO;
  s: DWORD;
begin
  FillChar(mi{%H-}, sizeof(mi), 0);
  mi.cbSize := sizeof(mi);

  if not GetMenuInfo(AHandle, @mi) then exit;

  s := mi.dwStyle;
  FillChar(mi{%H-}, sizeof(mi), 0);
  mi.cbSize := sizeof(mi);
  mi.fMask := MIM_BACKGROUND or MIM_APPLYTOSUBMENUS or MIM_STYLE;
  mi.hbrBack := CreateSolidBrush(AColor);
  mi.dwStyle := s and not (WS_EX_DLGMODALFRAME or WS_EX_WINDOWEDGE or WS_EX_TOOLWINDOW);
  SetMenuInfo(AHandle, @mi);
end;

function Win32DPIScale(AValue: LongInt; ADPI: LongInt): LongInt;
begin
  Result := Floor(AValue * ADPI / 96);
end;

function Win32TitleBarRect(AForm: TForm): TRect;
var
  tbsize: TSize;
  theme: HTHEME;
begin
  theme := OpenThemeData(AForm.Handle, 'WINDOW');
  GetThemePartSize(theme, 0, WP_CAPTION, CS_ACTIVE, nil, TS_TRUE, tbsize);
  CloseThemeData(theme);

  GetClientRect(AForm.Handle, Result);
  Result.Top := IfThen((AForm.WindowState = wsMaximized) and (AForm.BorderStyle <> bsNone), GetSystemMetrics(SM_CYSIZEFRAME));
  Result.Height := 2 + Win32DPIScale(tbsize.cy + 10, AForm.Monitor.PixelsPerInch);
end;

function Win32TitleBarButtonRects(AForm: TForm): TCustomTitleBarButtonRects;
var
  btnsize: LongInt;
begin
  btnsize := Win32DPIScale(WIN32_BTN_SIZE, AForm.Monitor.PixelsPerInch);

  Result.Close := Win32TitleBarRect(AForm);
  Result.Close.Left := Result.Close.Right - btnsize;

  Result.Maximize := Result.Close;
  Result.Maximize.Left -= btnsize;
  Result.Maximize.Right -= btnsize;

  Result.Minimize := Result.Maximize;
  Result.Minimize.Left -= btnsize;
  Result.Minimize.Right -= btnsize;
end;

function WndCallback(AHWnd: HWND; uMsg: UINT; wParam: WParam; lParam: LParam): LRESULT; stdcall;

  function IsMenuBtnHovered(X, Y: Integer): Boolean;
  var
    r, rmenu: TRect;
    padding, h: Integer;
  begin
    r := TitleBarRect(MainFormInst);
    padding := Round(r.Height * 0.25);
    h := r.Height - padding * 2;
    rmenu := TRect.Create(r.Left + padding * 2 + h, r.Top, r.Left + padding * 2 + h, r.Top);
    padding := Round(r.Height * 0.15);
    h := r.Height - padding * 2;
    rmenu := TRect.Create(rmenu.Left + padding, rmenu.Top + padding, rmenu.Right + padding + h, rmenu.Bottom + padding + h);

    Result := rmenu.Contains(TPoint.Create(X, Y));
  end;

const
  OBJID_MENU = LONG($FFFFFFFD);
var
  dc: HDC;
  brush: TBrush;
  clientRect, windowRect, titleRect: TRect;
  mbi: MENUBARINFO;
  sframe: TSize;
  padding: LongInt;
  ncparams: PNCCALCSIZEPARAMS;
  hit: LRESULT;
  btn, hbtn: TCustomTitleBarHoveredButton;
  cursorpt: TPoint;
  btnrects: TCustomTitleBarButtonRects;
  ps: PAINTSTRUCT;
  canvas: TCanvas;
begin
  btn := TCustomTitleBarHoveredButton(GetWindowLongPtrW(AHWnd, GWLP_USERDATA));

  case uMsg of
     WM_CREATE: begin
       GetWindowRect(AHWnd, clientRect);
       SetWindowPos(AHWnd, 0, clientRect.left, clientRect.top,
         clientRect.right - clientRect.left, clientRect.bottom - clientRect.top,
         SWP_FRAMECHANGED or SWP_NOMOVE or SWP_NOSIZE);
     end;
     WM_ACTIVATE: begin
       windowRect := Win32TitleBarRect(MainFormInst);
       InvalidateRect(AHWnd, windowRect, FALSE);
       SetWindowPos(AHWnd, 0, 0, 0, 0, 0, SWP_FRAMECHANGED or SWP_NOMOVE or SWP_NOSIZE);
     end;
     WM_NCCALCSIZE: begin
       if wParam = 0 then
         exit(CallWindowProc(PrevWndProc, AHWnd, uMsg, WParam, LParam));

       sframe := TSize.Create(
         Win32DPIScale(GetSystemMetrics(SM_CXFRAME), MainFormInst.Monitor.PixelsPerInch),
         Win32DPIScale(GetSystemMetrics(SM_CYFRAME), MainFormInst.Monitor.PixelsPerInch)
       );
       padding := Win32DPIScale(GetSystemMetrics(SM_CXPADDEDBORDER), MainFormInst.Monitor.PixelsPerInch);
       ncparams := {%H-}PNCCALCSIZEPARAMS(lParam);

       if MainFormInst.BorderStyle <> bsNone then begin
         ncparams^.rgrc[0].Right -= sframe.cx + padding;
         ncparams^.rgrc[0].Left += sframe.cx + padding;
         ncparams^.rgrc[0].Bottom -= sframe.cy + padding;
       end;

       if MainFormInst.WindowState = wsMaximized then
         ncparams^.rgrc[0].Top += padding;

       exit(0);
     end;
     WM_NCHITTEST: begin
       hit := CallWindowProc(PrevWndProc, AHWnd, uMsg, WParam, LParam);

       if (MainFormInst.BorderStyle <> bsNone)
         and (hit in [HTNOWHERE, HTRIGHT, HTLEFT, HTTOP, HTBOTTOM, HTTOPLEFT, HTTOPRIGHT, HTBOTTOMRIGHT, HTBOTTOMLEFT]) then
           exit(hit);

       case btn of
         ctbClose:
           exit(HTCLOSE);
         ctbMinimize:
           exit(HTMINBUTTON);
         ctbMaximize:
           exit(HTMAXBUTTON);
       end;

       sframe.cy := Win32DPIScale(GetSystemMetrics(SM_CYFRAME), MainFormInst.Monitor.PixelsPerInch);
       padding := Win32DPIScale(GetSystemMetrics(SM_CXPADDEDBORDER), MainFormInst.Monitor.PixelsPerInch);
       cursorpt := TPoint.Create(GET_X_LPARAM(lParam), GET_Y_LPARAM(lParam));
       ScreenToClient(AHWnd, cursorpt);

       if IsMenuBtnHovered(cursorpt.X, cursorpt.Y) or (MainFormInst.BorderStyle = bsNone) then
         exit(HTCLIENT);

       if (cursorpt.y > 0) and (cursorpt.y < sframe.cy + padding) then
         exit(HTTOP);

       if (cursorpt.y < Win32TitleBarRect(MainFormInst).Bottom) then
         exit(HTCAPTION);

       exit(HTCLIENT);
     end;
     WM_NCMOUSEMOVE: begin
       cursorpt := MainFormInst.ScreenToClient(Mouse.CursorPos);
       btnrects := Win32TitleBarButtonRects(MainFormInst);
       hbtn := ctbNone;

       if btnrects.Close.Contains(cursorpt) then
         hbtn := ctbClose
       else if btnrects.Maximize.Contains(cursorpt) then
         hbtn := ctbMaximize
       else if btnrects.Minimize.Contains(cursorpt) then
         hbtn := ctbMinimize;

       InvalidateRect(AHWnd, TRect.Create(0, 0, MainFormInst.Scale96ToForm(90), btnrects.Close.Bottom), false);

       if (hbtn <> btn) or (hbtn <> ctbNone) then begin
         InvalidateRect(AHWnd, btnrects.Close, false);
         InvalidateRect(AHWnd, btnrects.Maximize, false);
         InvalidateRect(AHWnd, btnrects.Minimize, false);
         SetWindowLongPtrW(AHWnd, GWLP_USERDATA, LONG_PTR(hbtn));
       end;
     end;
     WM_MOUSEMOVE:
     if (btn <> ctbNone) or TitleBarMouseDown then begin
       if TitleBarMouseDown and (btn = ctbNone) then
         TitleBarMouseDown := false;

       windowRect := Win32TitleBarRect(MainFormInst);
       InvalidateRect(AHWnd, windowRect, false);
       SetWindowLongPtrW(AHWnd, GWLP_USERDATA, LONG_PTR(ctbNone));
     end;
     WM_NCMOUSELEAVE: begin
       TitleBarMouseDown := false;

       windowRect := Win32TitleBarRect(MainFormInst);
       InvalidateRect(AHWnd, windowRect, false);
     end;
     WM_NCLBUTTONDOWN:
     if btn <> ctbNone then begin
       TitleBarMouseDown := true;

       windowRect := Win32TitleBarRect(MainFormInst);
       InvalidateRect(AHWnd, windowRect, false);
       exit(0);
     end;
     WM_NCLBUTTONUP: begin
       TitleBarMouseDown := false;

       if btn <> ctbNone then begin
         windowRect := Win32TitleBarRect(MainFormInst);
         InvalidateRect(AHWnd, windowRect, false);
       end;

       case btn of
         ctbClose:
           PostMessageW(AHWnd, WM_CLOSE, 0, 0);
         ctbMinimize:
           ShowWindow(AHWnd, SW_MINIMIZE);
         ctbMaximize:
           ShowWindow(AHWnd, IfThen(MainFormInst.WindowState = wsMaximized, SW_NORMAL, SW_MAXIMIZE));
       end;

       if btn <> ctbNone then
         exit(0);
     end;
  end;

  if Assigned(PrevWndProc) then
    Result := CallWindowProc(PrevWndProc, AHWnd, uMsg, WParam, LParam);
end;
{$endif}

{$ifdef Windows}
function EnumFontFamProc(var _para1: ENUMLOGFONTEXW; var _para2: NEWTEXTMETRICEXW;
  _para3: LongInt; _para4: LPARAM): Integer; stdcall;
begin
  if (_para1.elfLogFont.lfPitchAndFamily and FIXED_PITCH) <> 0 then
    FixedFontList.Add(_para1.elfLogFont.lfFaceName);

  Result := 1;
end;
{$endif}

procedure InitSystemFixedFonts;
var
{$ifdef Windows}
  DC: HDC;
  LogFont: TLogFontW;
{$else}{$ifdef Darwin}
  FontManager: NSFontManager;
  FontArray: NSArray;
  i: Integer;
  FontName: NSString;
  Font: NSFont;
{$else}
  Output: TStringList;
  i: Integer;
{$endif}{$endif}
begin
  {$ifdef Windows}
  DC := GetDC(0);
  try
    FillChar(LogFont, SizeOf(LogFont), 0);
    LogFont.lfCharSet := DEFAULT_CHARSET;
    EnumFontFamiliesExW(DC, LogFont, @EnumFontFamProc, 0, 0);
  finally
    ReleaseDC(0, DC);
  end;
  {$else}{$ifdef Darwin}
  FontManager := NSFontManager.sharedFontManager;
  FontArray := FontManager.availableFontFamilies;

  for i := 0 to FontArray.count - 1 do
  begin
    FontName := NSString(FontArray.objectAtIndex(i));
    Font := NSFont.fontWithName_size(FontName, 12);

    if (FontManager.traitsOfFont(Font) and NSFixedPitchFontMask) <> 0 then
      FixedFontList.Add(NSStringToString(FontName));
  end;
  {$else}
  Output := TStringList.Create;
  try
    if RunCommand('fc-list', [':spacing=mono', 'family'], Output.Text) then
    begin
      for i := 0 to Output.Count - 1 do
        FixedFontList.Add(Output[i]);
    end;
  finally
    Output.Free;
  end;
  {$endif}{$endif}
end;

initialization
  {$IFDEF WINDOWS}
  InitDwmLibrary;
  {$ENDIF}
  FixedFontList := TStringList.Create;
  InitSystemFixedFonts;

finalization
  FixedFontList.Free;

end.

