unit UnitMain;

{$mode objfpc}{$H+}
{$inline on}
{$IFDEF DARWIN}{$modeswitch objectivec2}{$ENDIF}

interface

uses
  {$IFDEF WINDOWS}Windows, {$ENDIF}
  Classes, StdActns, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls,
  ComCtrls, ActnList, Menus, GraphType, Math, Types, StdCtrls, BGRABitmap,
  BGRABitmapTypes, SynEdit, SynPluginSyncroEdit, SynEditMarkupHighAll,
  SynCompletion, SynEditMarkupFoldColoring, CIDE.TopazHighlighter, CIDE.Utils,
  CIDE.Markups, CIDE.CodeHints, Topaz.SourceUtils, Topaz.CodeAnalyzer, LCLType,
  LCLProc, LMessages, LCLIntf, attabs, SynEditTypes;

type

  { TMainForm }

  TMainForm = class(TForm)
    acTheme: TAction;
    EditCopy1: TEditCopy;
    EditCut1: TEditCut;
    EditDelete1: TEditDelete;
    EditPaste1: TEditPaste;
    EditSelectAll1: TEditSelectAll;
    MainTabs: TATTabs;
    MainImageList: TImageList;
    MainActionList: TActionList;
    MainEditor: TSynEdit;
    MainSynCompletion: TSynCompletion;
    MainSynPluginSyncroEdit: TSynPluginSyncroEdit;
    MenuItem1: TMenuItem;
    MenuItem2: TMenuItem;
    EditorPopupMenu: TPopupMenu;
    MenuItem3: TMenuItem;
    MenuItem4: TMenuItem;
    MenuItem5: TMenuItem;
    Separator1: TMenuItem;

    procedure acThemeExecute(Sender: TObject);
    procedure FormChangeBounds(Sender: TObject);
    procedure FormDeactivate(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure MainTabsDblClick(Sender: TObject);
    procedure MainTabsMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure MainTabsMouseLeave(Sender: TObject);
    procedure MainTabsMouseMove(Sender: TObject; Shift: TShiftState; X,
      Y: Integer);
    procedure FormActivate(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure FormMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure FormMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure FormPaint(Sender: TObject);
    procedure FormWindowStateChange(Sender: TObject);
    procedure MainEditorChange(Sender: TObject);
    procedure MainEditorMouseEnter(Sender: TObject);
    procedure MainEditorMouseLeave(Sender: TObject);
    procedure MainEditorShowHint(Sender: TObject; HintInfo: PHintInfo);
    procedure MainEditorStatusChange(Sender: TObject; Changes: TSynStatusChanges
      );
    procedure MainMenuDrawItem(Sender: TObject; ACanvas: TCanvas; ARect: TRect;
      AState: TOwnerDrawState);
    procedure MainMenuMeasureItem(Sender: TObject; ACanvas: TCanvas;
      var AWidth, AHeight: Integer);
    procedure MainSynCompletionExecute(Sender: TObject);
    procedure MainTabsResize(Sender: TObject);
  private
    FCodeAnalyzer: TTopazDocCodeAnalyzer;
    FTabsCursorPos: TPoint;

    procedure InitAppMenu;
  public
    procedure UpdateTheme;
    procedure UpdateMenuTheme;
    procedure UpdateSynEditGlyphs;
    procedure UpdateTitleBarBounds;
    function Highlighter: TTopazSyntaxHighlighter;
  end;

var
  MainForm: TMainForm;

implementation

{$R *.lfm}

{ TMainForm }

procedure TMainForm.FormCreate(Sender: TObject);
begin
  Caption := Application.Title;

  InitAppMenu;

  {$ifndef Windows}
  SetupFormTitleBar(Self, True);
  {$endif}

  //FCodeAnalyzer := TTopazDocCodeAnalyzer.Create;
  FTabsCursorPos := TPoint.Create(-1, -1);

  //MainEditor.Lines.LoadFromFile('core/Topaz.Core.Random.tpz');
  //MainEditor.Lines.LoadFromFile('core/Topaz.Core.Messages.tpz');
  //MainEditor.DoubleBuffered := true;
  MainEditor.Highlighter := TTopazSyntaxHighlighter.Create(self);
  //MainEditor.MarkupManager.AddMarkUp(TSynEditMarkupFoldColors.Create(MainEditor));
  MainEditor.MarkupManager.AddMarkUp(TSynEditMarkupHighlightAllCaret.Create(MainEditor));
  //MainEditor.MarkupManager.AddMarkUp(TTopazSynEditMarkupRainbowBrackets.Create(MainEditor));
  MainEditor.MarkupManager.AddMarkUp(TTopazSynEditMarkupPreprocessor.Create(MainEditor));

  if Screen.Fonts.IndexOf('Cascadia Code') > -1 then
    MainEditor.Font.Name := 'Cascadia Code'
  else if Screen.Fonts.IndexOf('Consolas') > -1 then
    MainEditor.Font.Name := 'Consolas'
  else if Screen.Fonts.IndexOf('Andale Mono') > -1 then
    MainEditor.Font.Name := 'Andale Mono';

  UpdateTheme;

  TopazHintWindowHighlighter := Highlighter;
end;

procedure TMainForm.FormDestroy(Sender: TObject);
begin
  //FCodeAnalyzer.Free;
end;

procedure TMainForm.FormMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  TitleBarMouseDown := true;
  Invalidate;
end;

procedure TMainForm.FormMouseMove(Sender: TObject; Shift: TShiftState; X,
  Y: Integer);
begin
  {$ifndef windows}
  if X < MainTabs.Left then
    Refresh;
  {$endif}
end;

procedure TMainForm.FormMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  TitleBarMouseDown := false;
  Invalidate;
end;

procedure TMainForm.FormPaint(Sender: TObject);
var
  r, rmenu: TRect;
  bmp, logo: TBGRABitmap;
  padding, h: Integer;
  titlecolor: TColor;
  cbtn: TBGRAPixel;
  mpoint: TPoint;
  {$ifdef windows}
  rbtn: TCustomTitleBarButtonRects;
  hbtn: TCustomTitleBarHoveredButton = ctbNone;
  {$endif}
begin
  r := TitleBarRect(self);

  titlecolor := AccentTitleBarColor;
  {$ifdef Windows}
  if not Active then
    titlecolor := Lighten(titlecolor, 130);
  if MainTabs.ColorBg <> titlecolor then
    MainTabs.ColorBg := titlecolor;
  MainTabs.Refresh;
  {$endif}

  Canvas.Brush.Color := titlecolor;
  Canvas.FillRect(TRect.Create(0, 0, r.Right, r.Bottom));

  bmp := TBGRABitmap.Create(r.Width, r.Height);
  try
    logo := TBGRABitmap.Create;
    try
      logo.LoadFromResource('TOPAZ_512');
      padding := Round(r.Height * 0.25);
      h := r.Height - padding * 2;
      BGRAReplace(logo, logo.Resample(Round(logo.Width * h / logo.Height), h, rmFineResample));
      bmp.PutImage(padding, padding, logo, dmDrawWithTransparency);
    finally
      logo.Free;
    end;

    rmenu := TRect.Create(r.Left + padding * 2 + h, r.Top, r.Left + padding * 2 + h, r.Top);
    padding := Round(r.Height * 0.15);
    h := r.Height - padding * 2;
    rmenu := TRect.Create(rmenu.Left + padding, rmenu.Top + padding, rmenu.Right + padding + h, rmenu.Bottom + padding + h);
    mpoint := ScreenToClient(Mouse.CursorPos);

    {$ifdef windows}
    rbtn := Win32TitleBarButtonRects(self);
    rbtn.Close.Bottom -= rbtn.Close.Top;
    rbtn.Close.Top := 0;
    rbtn.Maximize.Bottom -= rbtn.Maximize.Top;
    rbtn.Maximize.Top := 0;
    rbtn.Minimize.Bottom -= rbtn.Minimize.Top;
    rmenu.Bottom -= rbtn.Minimize.Top;
    rmenu.Top -= rbtn.Minimize.Top;
    rbtn.Minimize.Top := 0;

    if rbtn.Close.Contains(mpoint) then
      hbtn := ctbClose
    else if rbtn.Maximize.Contains(mpoint) then
      hbtn := ctbMaximize
    else if rbtn.Minimize.Contains(mpoint) then
      hbtn := ctbMinimize;

    cbtn := Lighten(IfThen(hbtn = ctbClose, RGB($CC, 0, 0), Lighten(titlecolor, 160)), IfThen(TitleBarMouseDown, 80, 100));

    if hbtn = ctbClose then
      bmp.FillRect(rbtn.Close, cbtn, dmDrawWithTransparency)
    else if hbtn = ctbMaximize then
      bmp.FillRect(rbtn.Maximize, cbtn, dmDrawWithTransparency)
    else if hbtn = ctbMinimize then
      bmp.FillRect(rbtn.Minimize, cbtn, dmDrawWithTransparency);

    if rmenu.Contains(mpoint) then begin
      bmp.FillRoundRectAntialias(rmenu.Left, rmenu.Top, rmenu.Right, rmenu.Bottom, Scale96ToForm(5), Scale96ToForm(5), cbtn);
      cbtn := clWhite;
    end else cbtn := $00AAAAAA;

    padding := rmenu.Height div 4;
    bmp.DrawLineAntialias(rmenu.Left + padding, rmenu.Top + rmenu.Height / 3, rmenu.Right - 1 - padding, rmenu.Top + rmenu.Height / 3, cbtn, 1.5);
    bmp.DrawLineAntialias(rmenu.Left + padding, rmenu.Top + rmenu.Height / 2, rmenu.Right - 1 - padding, rmenu.Top + rmenu.Height / 2, cbtn, 1.5);
    bmp.DrawLineAntialias(rmenu.Left + padding, rmenu.Top + rmenu.Height / 3 * 2, rmenu.Right - 1 - padding, rmenu.Top + rmenu.Height / 3 * 2, cbtn, 1.5);

    h := Scale96ToForm(5);
    padding := Scale96ToForm(2);

    mpoint := rbtn.Close.CenterPoint;
    cbtn := IfThen(Active or (hbtn = ctbClose), clWhite, $00AAAAAA);
    bmp.DrawLineAntialias(mpoint.X - h, mpoint.Y - h, mpoint.X + h, mpoint.Y + h, cbtn, 1);
    bmp.DrawLineAntialias(mpoint.X - h, mpoint.Y + h, mpoint.X + h, mpoint.Y - h, cbtn, 1);

    mpoint := rbtn.Minimize.CenterPoint;
    cbtn := IfThen(Active or (hbtn = ctbMinimize), clWhite, $00AAAAAA);
    bmp.DrawLineAntialias(mpoint.X - h, mpoint.Y, mpoint.X + h, mpoint.Y, cbtn, 1);

    mpoint := rbtn.Maximize.CenterPoint;
    cbtn := IfThen(Active or (hbtn = ctbMaximize), clWhite, $00AAAAAA);
    if WindowState = wsMaximized then begin
      bmp.RoundRectAntialias(mpoint.X - h, mpoint.Y - h + padding, mpoint.X + h - padding, mpoint.Y + h, 2, 2, cbtn, 1);
      bmp.DrawPolyLineAntialias(Concat([TPointF.Create(mpoint.X - h + padding, mpoint.Y - h)],
      BezierCurve(TPointF.Create(mpoint.X + h - padding, mpoint.Y - h), TPointF.Create(mpoint.X + h, mpoint.Y - h),
      TPointF.Create(mpoint.X + h, mpoint.Y)).ToPoints(), [TPointF.Create(mpoint.X + h, mpoint.Y + h - padding)]), cbtn, 1);
    end else bmp.RoundRectAntialias(mpoint.X - h, mpoint.Y - h, mpoint.X + h, mpoint.Y + h, 2, 2, cbtn, 1);
    {$endif}

    bmp.Draw(Canvas, r.Left, r.Top, false);
  finally
    bmp.Free;
  end;
end;

procedure TMainForm.FormWindowStateChange(Sender: TObject);
begin
  FTabsCursorPos := TPoint.Create(-1, -1);

  if WindowState <> wsMaximized then begin
    if Left < 0 then
      Left := 0;
    if Top < 0 then
      Top := 0;
  end;

  UpdateTitleBarBounds;

  {$ifdef Darwin}
  SetupFormTitleBar(Self, True);
  {$endif}
end;

procedure TMainForm.MainEditorChange(Sender: TObject);
begin
  //FCodeAnalyzer.AnalyzeSourceCode(MainEditor.Lines.Text{%H-});
end;

procedure TMainForm.MainEditorMouseEnter(Sender: TObject);
begin
  Repaint;
end;

procedure TMainForm.MainEditorMouseLeave(Sender: TObject);
begin
  Repaint;
end;

procedure TMainForm.MainEditorShowHint(Sender: TObject; HintInfo: PHintInfo);
var
  cp: TPoint;
begin
  cp := MainEditor.PixelsToRowColumn(HintInfo^.CursorPos);
  //HintInfo^.HintStr := FCodeAnalyzer{%H-}.GetHTMLHint(MainEditor.GetWordAtRowCol(cp){%H-}, TTopazDocNodePosition.Create(cp.X, cp.Y), '');
  HintInfo^.HintWindowClass := TTopazCodeHintWindow;
end;

procedure TMainForm.MainEditorStatusChange(Sender: TObject;
  Changes: TSynStatusChanges);
begin
  if not (scModified in Changes) then exit;

  //FCodeAnalyzer.AnalyzeSourceCode(MainEditor.Lines.Text{%H-});
end;

procedure TMainForm.MainMenuDrawItem(Sender: TObject; ACanvas: TCanvas;
  ARect: TRect; AState: TOwnerDrawState);
{$IFDEF WINDOWS}
const
  cSampleShort = '0';
  cSampleTall = 'ŚAyę';
var
  mi: TMenuItem;
  dx, dxCell, dxMin, dxBig, Y: integer;
  ExtCell, ExtTall, Ext2: Types.TSize;
  NDrawFlags: UINT = 0;
  bSel, bDisabled, bInBar, bHasSubmenu: boolean;
  BufW: UnicodeString;
  R: TRect;
  bmp: TBGRABitmap;
{$ENDIF}
begin
  {$IFDEF WINDOWS}
  mi := Sender as TMenuItem;
  bSel := odSelected in AState;
  bDisabled := odDisabled in AState;
  bInBar := mi.IsInMenuBar;
  bHasSubmenu := (not bInBar) and (mi.Count > 0);

  if bSel then begin
    ACanvas.Pen.Style := psClear;
    ACanvas.Brush.Color := IfThen(DarkModeActive, $252525, $f8f8f8);
    ACanvas.Rectangle(ARect);

    if not bDisabled then begin
      bmp := TBGRABitmap.Create(ARect.Width, ARect.Height, BGRAPixelTransparent);
      try
        r := ARect;
        if not bInBar then
          r.Inflate(-Scale96ToForm(1), -Scale96ToForm(1));
        bmp.FillRoundRectAntialias(0, 0, r.Width, r.Height, Scale96ToForm(5), Scale96ToForm(5), ColorToBGRA(IfThen(DarkModeActive, $353535, $e6e6e6)));
        bmp.Draw(ACanvas, ARect.Left, ARect.Top, false);
      finally
        bmp.Free;
      end;
    end;
  end else begin
    ACanvas.Brush.Color := IfThen(DarkModeActive, $252525, $f8f8f8);
    ACanvas.FillRect(ARect);
    ACanvas.Brush.Style := bsClear;
  end;

  ACanvas.Font.Name := 'default';
  ACanvas.Font.Size := 9;
  ACanvas.Font.Style := [];

  Windows.GetTextExtentPoint(ACanvas.Handle, PChar(cSampleShort), Length(cSampleShort), ExtCell);
  dxCell := ExtCell.cx;
  dxMin := dxCell * 50 div 100;
  dxBig := Scale96ToForm(25);

  if mi.IsLine then begin
    ACanvas.Pen.Color := IfThen(DarkModeActive, $454545, $d4d4d4);
    Y := (ARect.Top + ARect.Bottom) div 2;
    ACanvas.Line(ARect.Left + dxMin, Y, ARect.Right - dxMin, Y);
    exit;
  end;

  if bDisabled then
    ACanvas.Font.Color := IfThen(DarkModeActive, $454545, $cfcfcf)
  else if bSel then
    ACanvas.Font.Color := IfThen(DarkModeActive, clWhite, clBlackOpaque)
  else
    ACanvas.Font.Color := IfThen(DarkModeActive, $cccccc, $3b3b3b);

  Windows.GetTextExtentPoint(ACanvas.Handle, PChar(cSampleTall), Length(cSampleTall), ExtTall);

  dx := IfThen(bInBar, dxCell, dxBig);
  Y:= (ARect.Top + ARect.Bottom - ExtTall.cy) div 2;

  if odNoAccel in AState then
    NDrawFlags := DT_HIDEPREFIX;

  BufW:= UTF8Decode(mi.Caption);
  R.Left:= ARect.Left+dx;
  R.Top:= Y;
  R.Right:= ARect.Right;
  R.Bottom:= ARect.Bottom;
  ACanvas.Brush.Style := bsClear;
  Windows.DrawTextW(ACanvas.Handle, PWideChar(BufW), Length(BufW), R, NDrawFlags);

  if mi.Checked then begin
    //if mi.RadioItem then
    //  mark := MenuStylerTheme.CharRadiomark
    //else
    //  mark := MenuStylerTheme.CharCheckmark;
    //Windows.TextOutW(ACanvas.Handle,
    //  ARect.Left+ (dx-dxCell) div 2,
    //  Y, @mark, 1);
  end;

  if mi.ShortCut <> 0 then begin
    if bDisabled then
      ACanvas.Font.Color := IfThen(DarkModeActive, $454545, $cfcfcf)
    else if bSel then
      ACanvas.Font.Color := IfThen(DarkModeActive, clWhite, clBlackOpaque)
    else
     ACanvas.Font.Color := IfThen(DarkModeActive, $cccccc, $3b3b3b);

    BufW := UTF8Decode(ShortCutToText(mi.Shortcut));
    Windows.GetTextExtentPointW(ACanvas.Handle, PWideChar(BufW), Length(BufW), Ext2);
    Windows.TextOutW(ACanvas.Handle, ARect.Right - Ext2.cx - dxCell * 250 div 100,
      Y, PWideChar(BufW), Length(BufW));
  end;

  if bHasSubmenu then begin
    bmp := TBGRABitmap.Create(Scale96ToForm(5), Scale96ToForm(9), BGRAPixelTransparent);
    try
      bmp.DrawPolyLineAntialias([TPointF.Create(0, 0), TPointF.Create(bmp.Width-1, (bmp.Height-1)/2),
        TPointF.Create(0, bmp.Height-1)], ColorToBGRA(ACanvas.Font.Color), 1);
      bmp.Draw(ACanvas, ARect.Right - dxCell * 200 div 100 - 2, ARect.Top + (ARect.Height - bmp.Height) div 2, false);
    finally
      bmp.Free;
    end;

    Windows.ExcludeClipRect(ACanvas.Handle, ARect.Right - dxCell * 250 div 100,
      ARect.Top, ARect.Right, ARect.Bottom);
  end;
  {$ENDIF}
end;

procedure TMainForm.MainMenuMeasureItem(Sender: TObject; ACanvas: TCanvas;
  var AWidth, AHeight: Integer);
var
  Size: TSize;
  mi: TMenuItem;
  S: string;
begin
  mi := Sender as TMenuItem;
  S := mi.Caption;
  if mi.IsInMenuBar then
    S := s.Replace('&', '');

  if S = '-' then exit;

  ACanvas.Font.Name := 'default';
  ACanvas.Font.Size := 9;
  ACanvas.Font.Style := [];

  if not mi.IsInMenuBar then
  begin
    S:= '     ' + S;
    if mi.ShortCut <> 0 then
      S+= '  ' + ShortCutToText(mi.ShortCut);
    if mi.Count > 0 then;
      S+= ' >';
  end;

  Size := ACanvas.TextExtent(S);
  AWidth := Max(AWidth, Size.cx);
  AHeight := Max(Scale96ToForm(30), Size.cy);
end;

procedure TMainForm.MainSynCompletionExecute(Sender: TObject);
begin
  ApplyFormShadow(MainSynCompletion.TheForm);

  MainSynCompletion.TheForm.DrawBorderColor := Highlighter.LinesColor;
  MainSynCompletion.TheForm.BackgroundColor := Highlighter.BgColor;
  MainSynCompletion.TheForm.Font.Color := Highlighter.IdentifierAttr.Foreground;
end;

procedure TMainForm.MainTabsResize(Sender: TObject);
begin
  FTabsCursorPos := TPoint.Create(-1, -1);
end;

procedure TMainForm.InitAppMenu;

  procedure InitAppleSpecialMenu;
  var
    amMainBtn, amAbout, amSettings: TMenuItem;
  begin
    Menu := TMainMenu.Create(self);

    amMainBtn := TMenuItem.Create(self);
    amMainBtn.Caption := UTF8Encode(WideChar($F8FF));
    Menu.Items.Insert(0, amMainBtn);

    amAbout := TMenuItem.Create(self);
    amAbout.Caption := 'About';
    amMainBtn.Add(amAbout);
  end;

begin
  {$ifdef Darwin}
  InitAppleSpecialMenu;
  {$endif}
end;

procedure TMainForm.acThemeExecute(Sender: TObject);
begin
  acTheme.Checked := not acTheme.Checked;
  Highlighter.ChangeColorTheme(acTheme.Checked);
  UpdateTheme;
end;

procedure TMainForm.FormChangeBounds(Sender: TObject);
begin

end;

procedure TMainForm.FormDeactivate(Sender: TObject);
begin
  UpdateTitleBarBounds;
end;

procedure TMainForm.FormResize(Sender: TObject);
begin
  UpdateTitleBarBounds;
end;

procedure TMainForm.MainTabsDblClick(Sender: TObject);
var
  dummy: Boolean;
begin
  if MainTabs.GetTabAt(FTabsCursorPos.X, FTabsCursorPos.Y, dummy) <> cTabIndexNone then exit;

  {$ifdef windows}
  if WindowState = wsMaximized then
    WindowState := wsNormal
  else if WindowState = wsNormal then
    WindowState := wsMaximized;
  {$endif}
end;

procedure TMainForm.MainTabsMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  dummy: Boolean;
begin
  if MainTabs.GetTabAt(X, Y, dummy) <> cTabIndexNone then exit;

  {$ifdef windows}
  ReleaseCapture;
  SendMessageW(Handle, WM_NCLBUTTONDOWN, HTCAPTION, 0);
  {$endif}
end;

procedure TMainForm.MainTabsMouseLeave(Sender: TObject);
begin
  FTabsCursorPos := TPoint.Create(-1, -1);
end;

procedure TMainForm.MainTabsMouseMove(Sender: TObject; Shift: TShiftState; X,
  Y: Integer);
begin
  FTabsCursorPos := TPoint.Create(X, Y);
end;

procedure TMainForm.FormActivate(Sender: TObject);
begin
  UpdateTitleBarBounds;
end;

procedure TMainForm.UpdateTheme;
begin
  DarkModeActive := acTheme.Checked;

  Color := Highlighter.BgColor;

  MainEditor.Color := Highlighter.BgColor;
  MainEditor.Font.Color := Highlighter.IdentifierAttr.Foreground;
  MainEditor.SelectedColor.Background := Highlighter.SelectionColor;
  MainEditor.Gutter.Color := MainEditor.Color;
  MainEditor.Gutter.CodeFoldPart().MarkupInfo.Foreground := Highlighter.LinesColor;
  MainEditor.FoldedCodeColor.Foreground := Highlighter.LinesColor;
  MainEditor.FoldedCodeColor.FrameColor := Highlighter.LinesColor;
  MainEditor.LineHighlightColor.FrameColor := Highlighter.SelectedLineColor;
  MainEditor.LineHighlightColor.Background := Highlighter.BgColor;
  MainEditor.RightEdgeColor := Highlighter.LinesColor;

  TSynEditMarkupHighlightAllCaret(MainEditor.MarkupByClass[TSynEditMarkupHighlightAllCaret]).MarkupInfo.Background := Highlighter.SyncroMatchActive;
  //TTopazSynEditMarkupRainbowBrackets(MainEditor.MarkupByClass[TTopazSynEditMarkupRainbowBrackets]).UpdateColors(Highlighter);
  TTopazSynEditMarkupPreprocessor(MainEditor.MarkupByClass[TTopazSynEditMarkupPreprocessor]).MarkupInfo.Foreground := IfThen(DarkModeActive, clDkGray, clLtGray);

  MainSynCompletion.SelectedColor := MainEditor.SelectedColor.Background;

  MainSynPluginSyncroEdit.MarkupInfo.FrameColor := Highlighter.LinesColor;
  MainSynPluginSyncroEdit.MarkupInfoArea.Background := Highlighter.SecondaryBgColor;
  MainSynPluginSyncroEdit.MarkupInfoCurrent.Background := Highlighter.SyncroMatchActive;
  MainSynPluginSyncroEdit.MarkupInfoSync.Background := Highlighter.SyncroMatchSync;

  MainTabs.ColorActiveMark := AccentColor;
  MainTabs.ColorArrow := $00AAAAAA;
  MainTabs.ColorArrowOver := clWhite;
  MainTabs.ColorSeparator := Lighten(AccentTitleBarColor, 160);
  MainTabs.ColorTabActive := MainEditor.Color;
  MainTabs.ColorTabPassive := Lighten(AccentTitleBarColor, 60);
  MainTabs.ColorTabOver := Lighten(AccentTitleBarColor, 140);
  MainTabs.ColorCloseX := $00AAAAAA;
  MainTabs.ColorCloseXOver := clWhite;

  UpdateSynEditGlyphs;

  SetControlDarkMode(MainEditor, acTheme.Checked);
  SetControlDarkMode(FindFormControl(MainSynCompletion.TheForm, TScrollBar) as TWinControl, acTheme.Checked);
  UpdateMenuTheme;
end;

procedure TMainForm.UpdateMenuTheme;
{$IFDEF WINDOWS}
var
  Prev: WNDPROC;
  mi: TMENUINFO;
{$ENDIF}
begin
  {$IFDEF WINDOWS}
  MainFormInst := Self;
  Prev := Windows.WNDPROC(SetWindowLongPtr(Self.Handle, GWL_WNDPROC, {%H-}PtrInt(@WndCallback)));
  if not Assigned(PrevWndProc) then
    PrevWndProc:= Prev;

  //Win32MenuApplyBackColor(EditorPopupMenu.Handle, IfThen(DarkModeActive, $252525, $f8f8f8));

  //FillChar(mi{%H-}, sizeof(mi), 0);
  //mi.cbSize := sizeof(mi);
  //mi.fMask := MIM_BACKGROUND or MIM_APPLYTOSUBMENUS;
  //mi.hbrBack := CreateSolidBrush(IfThen(DarkModeActive, $252525, $f8f8f8));
  //SetMenuInfo(MainMenu.Handle, @mi);
  {$ENDIF}
end;

procedure TMainForm.UpdateSynEditGlyphs;
var
  bmp: TBGRABitmap;
  s: TMemoryStream;
begin
  bmp := TBGRABitmap.Create(Scale96ToForm(14), Scale96ToForm(14));
  try
    bmp.EllipseAntialias(bmp.Width/2, bmp.Height/2, bmp.Width/2-2, bmp.Height/2-2, Highlighter.LinesColor, 1, Highlighter.SelectionColor);

    bmp.LoadFromBitmapIfNeeded;
    s := TMemoryStream.Create;
    try
      bmp.SaveToStreamAs(s, ifBmp);
      s.Position := 0;
      MainSynPluginSyncroEdit.GutterGlyph.LoadFromStream(s, s.Size);
    finally
      s.Free;
    end;
  finally
    bmp.Free;
  end;
end;

procedure TMainForm.UpdateTitleBarBounds;
var
  r: TRect;
begin
  r := TitleBarRect(self);
  MainEditor.BorderSpacing.Top := r.Top + r.Height;
  MainEditor.Invalidate;
  MainTabs.Top := MainEditor.Top - MainTabs.Height;
  {$ifdef windows}
  MainTabs.Width := Win32TitleBarButtonRects(self).Minimize.Left - MainTabs.Left - 1;
  {$else}
  MainTabs.Width := Width - MainTabs.Left - 1;
  {$endif}
  MainTabs.OptTabHeight := MainTabs.Height - 4;
  {$ifndef Windows}
  MainTabs.ColorBg := AccentTitleBarColor;
  MainTabs.Refresh;
  {$ifdef Darwin}
  MainTabs.Left := Round(TitleBarRect(self).Left * 1.15 + 32);
  {$endif}
  {$endif}
end;

function TMainForm.Highlighter: TTopazSyntaxHighlighter;
begin
  Result := MainEditor.Highlighter as TTopazSyntaxHighlighter;
end;

end.

