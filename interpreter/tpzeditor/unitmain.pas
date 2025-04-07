unit UnitMain;

{$mode objfpc}{$H+}{$Q-}{$R-}
{$inline on}
{$IFDEF DARWIN}{$modeswitch objectivec2}{$ENDIF}

interface

uses
  {$IFDEF WINDOWS}Windows, {$ENDIF}
  Classes, StdActns, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls,
  ComCtrls, ActnList, Menus, GraphType, Math, Types, StdCtrls, BGRABitmap,
  BGRABitmapTypes, SynEdit, SynPluginSyncroEdit, SynEditMarkupHighAll,
  SynCompletion, SynEditMarkupFoldColoring, CIDE.TopazHighlighter, CIDE.Utils,
  CIDE.Markups, CIDE.CodeHints, Topaz.SourceUtils, Topaz.CodeAnalyzer,
  Topaz.NativesAPI, LCLType,
  LCLProc, LMessages, LCLIntf, attabs, SynEditTypes, SynEditKeyCmds, Clipbrd,
  gettext, DefaultTranslator, Character;

type

  { TMainForm }

  TMainForm = class(TForm)
    acTheme: TAction;
    acEditCopy: TEditCopy;
    acEditCut: TEditCut;
    acEditDelete: TEditDelete;
    acEditPaste: TEditPaste;
    acEditSelectAll: TEditSelectAll;
    acAbout: TAction;
    acNewProgram: TAction;
    acNewModule: TAction;
    acNewWindow: TAction;
    acOpen: TAction;
    acSave: TAction;
    acSaveAs: TAction;
    acSaveAll: TAction;
    acCloseFile: TAction;
    acExit: TAction;
    acSelectWord: TAction;
    acSelectLine: TAction;
    acSelectParagraph: TAction;
    acSelectToBrace: TAction;
    acSelectClear: TAction;
    acIndentLines: TAction;
    acCaseUpper: TAction;
    acCaseLower: TAction;
    acCaseReverse: TAction;
    acComment: TAction;
    acCaseTitle: TAction;
    acFoldBlock: TAction;
    acFoldLevel0: TAction;
    acFoldLevel1: TAction;
    acFoldLevel2: TAction;
    acFoldLevel3: TAction;
    acFoldLevel4: TAction;
    acFoldLevel5: TAction;
    acFoldLevel6: TAction;
    acFoldLevel7: TAction;
    acFoldLevel8: TAction;
    acFoldLevel9: TAction;
    acNewClipbrd: TAction;
    acStayTop: TAction;
    acFullScr: TAction;
    acMinimize: TAction;
    acUnfoldBlock: TAction;
    acZoomIn: TAction;
    acZoomOut: TAction;
    acZoomReset: TAction;
    acUnindentLines: TAction;
    acUndo: TAction;
    acRedo: TAction;
    CIDEApplicationProperties: TApplicationProperties;
    MainMenu: TMainMenu;
    MainTabs: TATTabs;
    MainImageList: TImageList;
    MainActionList: TActionList;
    MainEditor: TSynEdit;
    MainSynCompletion: TSynCompletion;
    MainSynPluginSyncroEdit: TSynPluginSyncroEdit;
    miEnglish: TMenuItem;
    miLang: TMenuItem;
    miStayTop: TMenuItem;
    miFullScr: TMenuItem;
    miMinimize: TMenuItem;
    miAcTheme: TMenuItem;
    miRunPopup: TMenuItem;
    miNewClipbrd: TMenuItem;
    miWindow: TMenuItem;
    miFoldLevel1: TMenuItem;
    miFoldLevel2: TMenuItem;
    miFoldLevel3: TMenuItem;
    miFoldLevel4: TMenuItem;
    miFoldLevel5: TMenuItem;
    miFoldLevel6: TMenuItem;
    miFoldLevel7: TMenuItem;
    miFoldLevel8: TMenuItem;
    miFoldLevel9: TMenuItem;
    miFoldBlock: TMenuItem;
    miUnfoldBlock: TMenuItem;
    miFoldLevel0: TMenuItem;
    miBlockFolding: TMenuItem;
    miZoomReset: TMenuItem;
    miZoomIn: TMenuItem;
    miZoomOut: TMenuItem;
    miZoom: TMenuItem;
    miCaseTitle: TMenuItem;
    miComment: TMenuItem;
    miCaseLower: TMenuItem;
    miCaseUpper: TMenuItem;
    miCaseReverse: TMenuItem;
    miLetterCase: TMenuItem;
    miIndent: TMenuItem;
    miDecTab: TMenuItem;
    miSelectClear: TMenuItem;
    miSelectToBrace: TMenuItem;
    miSelectWord: TMenuItem;
    miSelectLine: TMenuItem;
    miSelectParagraph: TMenuItem;
    miDelete: TMenuItem;
    miSelectAll: TMenuItem;
    miUndo: TMenuItem;
    miRedo: TMenuItem;
    miCopy: TMenuItem;
    miCut: TMenuItem;
    miPaste: TMenuItem;
    miCloseFile: TMenuItem;
    miExit: TMenuItem;
    miSaveAs: TMenuItem;
    miSaveAll: TMenuItem;
    mipCut: TMenuItem;
    miSave: TMenuItem;
    miNewWindow: TMenuItem;
    miNewProgram: TMenuItem;
    miNewModule: TMenuItem;
    miNew: TMenuItem;
    miOpen: TMenuItem;
    miLastOpened: TMenuItem;
    miRun: TMenuItem;
    miTools: TMenuItem;
    miHelp: TMenuItem;
    mipCopy: TMenuItem;
    EditorPopupMenu: TPopupMenu;
    mipPaste: TMenuItem;
    mipSelectAll: TMenuItem;
    mipDelete: TMenuItem;
    miFile: TMenuItem;
    miEdit: TMenuItem;
    miView: TMenuItem;
    miFind: TMenuItem;
    MainPopupMenu: TPopupMenu;
    Separator1: TMenuItem;
    Separator10: TMenuItem;
    Separator11: TMenuItem;
    Separator12: TMenuItem;
    Separator2: TMenuItem;
    Separator3: TMenuItem;
    Separator4: TMenuItem;
    Separator5: TMenuItem;
    Separator6: TMenuItem;
    Separator7: TMenuItem;
    Separator8: TMenuItem;
    Separator9: TMenuItem;
    PopupTimer: TTimer;

    procedure acAboutExecute(Sender: TObject);
    procedure acCaseLowerExecute(Sender: TObject);
    procedure acCaseReverseExecute(Sender: TObject);
    procedure acCaseTitleExecute(Sender: TObject);
    procedure acCaseUpperExecute(Sender: TObject);
    procedure acCloseFileExecute(Sender: TObject);
    procedure acCommentExecute(Sender: TObject);
    procedure acExitExecute(Sender: TObject);
    procedure acFoldBlockExecute(Sender: TObject);
    procedure acFoldLevel0Execute(Sender: TObject);
    procedure acFullScrExecute(Sender: TObject);
    procedure acFullScrUpdate(Sender: TObject);
    procedure acIndentLinesExecute(Sender: TObject);
    procedure acMinimizeExecute(Sender: TObject);
    procedure acMinimizeUpdate(Sender: TObject);
    procedure acNewClipbrdExecute(Sender: TObject);
    procedure acNewClipbrdUpdate(Sender: TObject);
    procedure acNewModuleExecute(Sender: TObject);
    procedure acNewProgramExecute(Sender: TObject);
    procedure acOpenExecute(Sender: TObject);
    procedure acRedoExecute(Sender: TObject);
    procedure acRedoUpdate(Sender: TObject);
    procedure acSelectClearExecute(Sender: TObject);
    procedure acSelectParagraphExecute(Sender: TObject);
    procedure acSelectToBraceExecute(Sender: TObject);
    procedure acStayTopExecute(Sender: TObject);
    procedure acStayTopUpdate(Sender: TObject);
    procedure acThemeExecute(Sender: TObject);
    procedure acSelectWordExecute(Sender: TObject);
    procedure acSelectLineExecute(Sender: TObject);
    procedure acUndoExecute(Sender: TObject);
    procedure acUndoUpdate(Sender: TObject);
    procedure acUnfoldBlockExecute(Sender: TObject);
    procedure acUnindentLinesExecute(Sender: TObject);
    procedure acZoomInExecute(Sender: TObject);
    procedure acZoomOutExecute(Sender: TObject);
    procedure acZoomResetExecute(Sender: TObject);
    procedure CIDEApplicationPropertiesActivate(Sender: TObject);
    procedure EditorPopupMenuPopup(Sender: TObject);
    procedure FormChangeBounds(Sender: TObject);
    procedure FormClick(Sender: TObject);
    procedure FormDeactivate(Sender: TObject);
    procedure FormDropFiles(Sender: TObject; const FileNames: array of string);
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
    procedure MainTabsTabChanged(Sender: TObject);
    procedure MainTabsTabChangeQuery(Sender: TObject; ANewTabIndex: integer;
      var ACanChange: boolean);
    procedure MainTabsTabClick(Sender: TObject);
    procedure MainTabsTabClose(Sender: TObject; ATabIndex: integer;
      var ACanClose, ACanContinue: boolean);
    procedure MainTabsTabDragging(Sender: TObject; AIndexFrom, AIndexTo: integer
      ; var ACanDrop: boolean);
    procedure MainTabsTabMenuClick(Sender: TObject);
    procedure MainTabsTabPlusClick(Sender: TObject);
    procedure miEnglishClick(Sender: TObject);
    procedure miCustomLangClick(Sender: TObject);
    procedure PopupTimerTimer(Sender: TObject);
  private
    FCodeAnalyzer: TTopazDocCodeAnalyzer;
    FTabsCursorPos: TPoint;
    FPrevState: TWindowState;
    FPrevBounds: TRect;

    procedure InitAppMenu;
    procedure InitActionListShortcuts;
    procedure InitMenuLangsList;
  public
    procedure UpdateTheme;
    procedure UpdateMenuTheme;
    procedure UpdateSynEditGlyphs;
    procedure UpdateTitleBarBounds;

    function Highlighter: TTopazSyntaxHighlighter;
    procedure ChangeFileTab(ANewIndex: SizeInt);
  end;

var
  MainForm: TMainForm;

implementation

{$R *.lfm}

uses CIDE.Files
  {$IFDEF DARWIN}
   , CocoaAll, CocoaUtils
  {$ENDIF};

{ TMainForm }

procedure TMainForm.FormCreate(Sender: TObject);
var
  i: SizeInt;
begin
  Caption := Application.Title;

  PopupTimer.Enabled := {$ifdef Windows}True{$else}False{$endif};

  FPrevState := wsNormal;
  FPrevBounds := BoundsRect;

  InitAppMenu;
  InitActionListShortcuts;

  {$ifndef Windows}
  SetupFormTitleBar(Self, True);
  {$endif}

  GlobalFileManager.SynEdit := MainEditor;
  GlobalFileManager.Tabs := MainTabs;

  if ParamCount < 2 then
    GlobalFileManager.LoadEmpty
  else begin
    for i := 1 to ParamCount do
      GlobalFileManager.LoadFromFile(ParamStr(i){%H-});

    if GlobalFileManager.Files.Empty then
      GlobalFileManager.LoadEmpty;
  end;

  //FCodeAnalyzer := TTopazDocCodeAnalyzer.Create;
  FTabsCursorPos := TPoint.Create(-1, -1);

  MainEditor.Font.Name := DefaultFixedFont;
  MainEditor.Highlighter := TTopazSyntaxHighlighter.Create(self);
  //MainEditor.MarkupManager.AddMarkUp(TSynEditMarkupFoldColors.Create(MainEditor));
  MainEditor.MarkupManager.AddMarkUp(TSynEditMarkupHighlightAllCaret.Create(MainEditor));
  //MainEditor.MarkupManager.AddMarkUp(TTopazSynEditMarkupRainbowBrackets.Create(MainEditor));
  MainEditor.MarkupManager.AddMarkUp(TTopazSynEditMarkupPreprocessor.Create(MainEditor));

  {$ifdef Windows}
  SetupFormTitleBar(Self);
  {$endif}
  UpdateTheme;

  TopazHintWindowHighlighter := Highlighter;

  TranslateApp('');
  InitMenuLangsList;
end;

procedure TMainForm.FormDestroy(Sender: TObject);
begin
  //FCodeAnalyzer.Free;
end;

procedure TMainForm.FormMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
{$ifdef Windows}
var
  r, rmenu: TRect;
  padding, h: Integer;
  pnt: TPoint;
{$endif}
begin
  TitleBarMouseDown := true;
  Invalidate;

  {$ifdef Windows}
  if Button <> mbLeft then
    exit;

  r := TitleBarRect(self);
  padding := Round(r.Height * 0.25);
  h := r.Height - padding * 2;
  rmenu := TRect.Create(r.Left + padding * 2 + h, r.Top, r.Left + padding * 2 + h, r.Top);
  padding := Round(r.Height * 0.15);
  h := r.Height - padding * 2;
  rmenu := TRect.Create(rmenu.Left + padding, rmenu.Top + padding, rmenu.Right + padding + h, rmenu.Bottom + padding + h);

  if not rmenu.Contains(TPoint.Create(X, Y)) then
    exit;

  pnt := ClientToScreen(TPoint.Create(rmenu.Left, rmenu.Bottom));
  MainPopupMenu.PopUp(pnt.X, pnt.Y);
  {$endif}
end;

procedure TMainForm.FormMouseMove(Sender: TObject; Shift: TShiftState; X,
  Y: Integer);
begin
  if {$ifndef windows}(X < MainTabs.Left) or {$endif} (BorderStyle = bsNone) then
    Refresh;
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
    BoundsRect := FPrevBounds;

    if Left < 0 then
      Left := 0;
    if Top < 0 then
      Top := 0;
  end;

  UpdateTitleBarBounds;

  {$ifdef Darwin}
  SetupFormTitleBar(Self, WindowState <> wsMaximized);
  {$endif}
end;

procedure TMainForm.MainEditorChange(Sender: TObject);
var
  tdata: TATTabData;
  fdata: TCIDELoadedFile;
begin
  if (MainTabs.TabIndex < 0) or (MainTabs.TabIndex >= MainTabs.TabCount) then exit;

  tdata := TATTabData(MainTabs.Tabs.Items[MainTabs.TabIndex]);
  fdata := TCIDELoadedFile(tdata.TabObject);

  fdata.Source := MainEditor{%H-}.Lines.Text;
  fdata.LastCaret := MainEditor.LogicalCaretXY;

  //FCodeAnalyzer.AnalyzeSourceCode(MainEditor.Lines.Text{%H-});
end;

procedure TMainForm.MainEditorMouseEnter(Sender: TObject);
begin
  //Repaint;
end;

procedure TMainForm.MainEditorMouseLeave(Sender: TObject);
begin
  //Repaint;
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
var
  tdata: TATTabData;
  fdata: TCIDELoadedFile;
begin
  if not (scModified in Changes) or (MainTabs.TabIndex < 0) then exit;

  tdata := TATTabData(MainTabs.Tabs.Items[MainTabs.TabIndex]);
  fdata := TCIDELoadedFile(tdata.TabObject);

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
  BufW, mark: UnicodeString;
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
      r := ARect;
      if not bInBar then
        r.Inflate(-Scale96ToForm(2), -Scale96ToForm(2));

      bmp := TBGRABitmap.Create(r.Width, r.Height, BGRAPixelTransparent);
      try
        bmp.FillRoundRectAntialias(0, 0, r.Width, r.Height, Scale96ToForm(5), Scale96ToForm(5), ColorToBGRA(IfThen(DarkModeActive, $353535, $e6e6e6)));
        bmp.Draw(ACanvas, ARect.Left + (ARect.Width - bmp.Width) div 2, ARect.Top + (ARect.Height - bmp.Height) div 2, false);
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
  ACanvas.Font.Size := Scale96ToFont(9);
  ACanvas.Font.Style := [];

  Windows.GetTextExtentPoint(ACanvas.Handle, PChar(cSampleShort), Length(cSampleShort), ExtCell{%H-});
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

  Windows.GetTextExtentPoint(ACanvas.Handle, PChar(cSampleTall), Length(cSampleTall), ExtTall{%H-});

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
    if mi.RadioItem then
      mark := #$25CF
    else
      mark := #$2716;
    Windows.TextOutW(ACanvas.Handle, ARect.Left + (dx - dxCell) div 2, Y, PWideChar(mark), Length(mark));
  end;

  if mi.ShortCut <> 0 then begin
    ACanvas.Font.Style := [fsItalic];

    if bDisabled then
      ACanvas.Font.Color := IfThen(DarkModeActive, $454545, $cfcfcf)
    else if bSel then
      ACanvas.Font.Color := IfThen(DarkModeActive, clWhite, clBlackOpaque)
    else
      ACanvas.Font.Color := IfThen(DarkModeActive, $888888, $cccccc);

    BufW := UTF8Decode(ShortCutToText(mi.Shortcut){%H-});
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
      S+= '  ' + {%H-}ShortCutToText(mi.ShortCut);
    if mi.Count > 0 then;
      S+= ' >';
  end;

  Size := ACanvas.TextExtent(S);
  AWidth := Max(AWidth, Size.cx);
  AHeight := Max(Scale96ToForm(IfThen(not mi.IsInMenuBar and (mi.Menu = MainPopupMenu), 45, 30)), Size.cy);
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

procedure TMainForm.MainTabsTabChanged(Sender: TObject);
begin
  ChangeFileTab(MainTabs.TabIndex);
end;

procedure TMainForm.MainTabsTabChangeQuery(Sender: TObject;
  ANewTabIndex: integer; var ACanChange: boolean);
begin
  ACanChange := true;
  MainEditorChange(MainEditor);
  ChangeFileTab(ANewTabIndex);
end;

procedure TMainForm.MainTabsTabClick(Sender: TObject);
begin
  ChangeFileTab(MainTabs.TabIndex);
end;

procedure TMainForm.MainTabsTabClose(Sender: TObject; ATabIndex: integer;
  var ACanClose, ACanContinue: boolean);
begin
  ACanClose := true;
  ACanContinue := true;

  if MainTabs.TabCount < 2 then begin
    GlobalFileManager.ResetCounter;
    GlobalFileManager.LoadEmpty;
  end;

  GlobalFileManager.Remove(ATabIndex);

  if ATabIndex = 0 then
    ATabIndex += 1
  else
    ATabIndex -= 1;

  MainTabs.TabIndex := ATabIndex;
  ChangeFileTab(ATabIndex);
end;

procedure TMainForm.MainTabsTabDragging(Sender: TObject; AIndexFrom, AIndexTo:
  integer; var ACanDrop: boolean);
begin

end;

procedure TMainForm.MainTabsTabMenuClick(Sender: TObject);
begin
  MainTabs.TabIndex := (Sender as TComponent).Tag;
end;

procedure TMainForm.MainTabsTabPlusClick(Sender: TObject);
begin
  GlobalFileManager.LoadEmpty;
end;

procedure TMainForm.miEnglishClick(Sender: TObject);
begin
  if APP_LANG_CODE = 'en' then
    exit;

  TranslateApp('');
  {$ifdef Darwin}
  TranslateAppMenuItems;
  {$endif}

  MainPopupMenu.Items.Assign(MainMenu.Items);

  ShowMessage(APP_LANG_CHANGE_INFO);
end;

procedure TMainForm.miCustomLangClick(Sender: TObject);
var
  lng: String;
begin
  lng := (Sender as TMenuItem).Caption;

  if APP_LANG_CODE = Copy(lng, Pos('(', lng) + 1, Pos(')', lng) - Pos('(', lng) - 1) then
    exit;

  TranslateApp((Sender as TMenuItem).Hint);
  {$ifdef Darwin}
  TranslateAppMenuItems;
  {$endif}

  MainPopupMenu.Items.Assign(MainMenu.Items);

  ShowMessage(APP_LANG_CHANGE_INFO);
end;

procedure TMainForm.PopupTimerTimer(Sender: TObject);
{$ifdef Windows}
var
  pwin: HWND;
  chDC: HDC;
  chrc: TRect;
  chBrush: HBRUSH;
  winProcessID: DWORD;
  BorderThickness: Integer;
{$endif}
begin
  {$ifdef Windows}
  pwin := FindWindow('#32768', nil);
  GetWindowThreadProcessId(pwin, @winProcessID);

  if (pwin <> 0) and (winProcessID = GetCurrentProcessId) then begin
    chdc := GetWindowDC(pwin);
    try
      GetWindowRect(pwin, chrc{%H-});
      chrc.Offset(-chrc.Left, -chrc.Top);
      chBrush := CreateSolidBrush(ColorToRGB(IfThen(DarkModeActive, $252525, $f8f8f8)));
      BorderThickness := Scale96ToForm(4);
      FillRect(chDC, TRect.Create(chrc.Left, chrc.Top, chrc.Right, chrc.Top + BorderThickness), chBrush);
      FillRect(chDC, TRect.Create(chrc.Left, chrc.Bottom - BorderThickness, chrc.Right, chrc.Bottom), chBrush);
      FillRect(chDC, TRect.Create(chrc.Left, chrc.Top, chrc.Left + BorderThickness, chrc.Bottom), chBrush);
      FillRect(chDC, TRect.Create(chrc.Right - BorderThickness, chrc.Top, chrc.Right, chrc.Bottom), chBrush);
      DeleteObject(chBrush);
      chBrush := CreateSolidBrush(ColorToRGB(IfThen(DarkModeActive, $454545, $d4d4d4)));
      FrameRect(chDC, chrc, chBrush);
      DeleteObject(chBrush);
    finally
      ReleaseDC(pwin, chdc);
    end;
  end;
  {$endif}
end;

procedure TMainForm.InitAppMenu;
var
  amAbout: TMenuItem;

  procedure InitAppleSpecialMenu;
  var
    amMainBtn: TMenuItem;
  begin
    amMainBtn := TMenuItem.Create(self);
    amMainBtn.Caption := UTF8Encode(WideChar($F8FF));
    MainMenu.Items.Insert(0, amMainBtn);

    amAbout := TMenuItem.Create(self);
    amAbout.Action := acAbout;
    amMainBtn.Add(amAbout);

    {$ifdef Darwin}
    AppMenuOffset := 2;
    {$endif}
  end;

begin
  MainPopupMenu.Items.Assign(MainMenu.Items);

  {$ifdef Darwin}
  InitAppleSpecialMenu;
  acExit.Visible := False;
  {$else}
  amAbout := TMenuItem.Create(self);
  amAbout.Action := acAbout;
  miHelp.Add(amAbout);
  {$endif}

  {$ifdef Windows}
  Self.Menu := nil;
  {$endif}

  if not Assigned(MainTabs.TabMenuExternal) then begin
    MainTabs.TabMenuExternal := TPopupMenu.Create(Self);
    with MainTabs.TabMenuExternal do begin
      OwnerDraw := true;
      OnDrawItem := @MainMenuDrawItem;
      OnMeasureItem := @MainMenuMeasureItem;
    end;
  end;
end;

procedure TMainForm.InitActionListShortcuts;
var
  i: SizeInt;
  ac: TCustomAction;
begin
  for i := 0 to MainActionList.ActionCount-1 do begin
    ac := TCustomAction(MainActionList.Actions[i]);

    if ac.SecondaryShortCuts.Count < 1 then
      continue;

    {$ifdef Darwin}
    ac.ShortCut := TextToShortCut(ac.SecondaryShortCuts[0]);
    {$endif}
    ac.SecondaryShortCuts.Clear;
  end;
end;

procedure TMainForm.InitMenuLangsList;
var
  SearchRec: TSearchRec;
  Res: Integer;
  miNewLang: TMenuItem;
  mo: TMOFile;
  ldir: String;
begin
  while miLang.Count > 2 do
    miLang.Delete(miLang.Count - 1);

  ldir := {%H-}ProgramPath(AppLangsDir);

  Res := FindFirst(ldir + '*', faAnyFile, SearchRec);
  while Res = 0 do begin
    if (SearchRec.Name <> '.') and (SearchRec.Name <> '..') and (TopazUpperCase(ExtractFileExt(SearchRec.Name){%H-}) = '.MO') then begin
      miNewLang := TMenuItem.Create(Self);
      miLang.Add(miNewLang);
      try
        miNewLang.Hint := ConcatPaths([ldir, SearchRec.Name]);
        miNewLang.OnClick := @miCustomLangClick;

        mo := TMOFile.Create(miNewLang.Hint);
        try
          miNewLang.Caption := '%s (%s)'.Format([mo.Translate('English'), mo.Translate('en')]);
        finally
          mo.Free;
        end;
      except
        miLang.Delete(miLang.IndexOf(miNewLang));
      end;
    end;

    Res := FindNext(SearchRec);
  end;
  FindClose(SearchRec);

  MainPopupMenu.Items.Assign(MainMenu.Items);
end;

procedure TMainForm.acThemeExecute(Sender: TObject);
begin
  acTheme.Checked := not acTheme.Checked;

  {$ifndef Darwin}
  if (BorderStyle = bsNone) and (WindowState = wsMaximized) then
    WindowState := wsNormal;
  {$endif}

  UpdateTheme;

  {$ifndef Darwin}
  if (BorderStyle = bsNone) and (WindowState = wsNormal) then
    WindowState := wsMaximized;
  {$endif}
end;

procedure TMainForm.acSelectWordExecute(Sender: TObject);
begin
  MainEditor.SelectWord;
end;

procedure TMainForm.acSelectLineExecute(Sender: TObject);
begin
  MainEditor.SelectLine();
end;

procedure TMainForm.acRedoUpdate(Sender: TObject);
begin
  acRedo.Enabled := MainEditor.CanRedo;
end;

procedure TMainForm.acSelectClearExecute(Sender: TObject);
begin
  MainEditor.ClearSelection;
end;

procedure TMainForm.acSelectParagraphExecute(Sender: TObject);
begin
  MainEditor.SelectParagraph;
end;

procedure TMainForm.acSelectToBraceExecute(Sender: TObject);
begin
  MainEditor.SelectToBrace;
end;

procedure TMainForm.acStayTopExecute(Sender: TObject);
begin
  if FormStyle = fsSystemStayOnTop then
    FormStyle := fsNormal
  else
    FormStyle := fsSystemStayOnTop;

  UpdateMenuTheme;
  SetupFormTitleBar(Self{$ifdef Darwin}, True{$endif});
end;

procedure TMainForm.acStayTopUpdate(Sender: TObject);
begin
  acStayTop.Checked := FormStyle = fsSystemStayOnTop;
  acStayTop.Enabled := BorderStyle <> bsNone;
end;

procedure TMainForm.acRedoExecute(Sender: TObject);
begin
  MainEditor.Redo;
end;

procedure TMainForm.acIndentLinesExecute(Sender: TObject);
begin
  MainEditor.ExecuteCommand(ecBlockIndent, '', nil);
end;

procedure TMainForm.acMinimizeExecute(Sender: TObject);
begin
  {$ifdef Darwin}
  NSView(Handle).window.miniaturize(NSView(Handle).window);
  {$else}
  Application.Minimize;
  {$endif}
end;

procedure TMainForm.acMinimizeUpdate(Sender: TObject);
begin
  acMinimize.Enabled := WindowState <> wsMinimized;
end;

procedure TMainForm.acNewClipbrdExecute(Sender: TObject);
begin
  GlobalFileManager.LoadFromClipboard;
end;

procedure TMainForm.acNewClipbrdUpdate(Sender: TObject);
begin
  acNewClipbrd.Enabled := (Clipboard.HasFormat(CF_TEXT) or Clipboard.HasFormat(CF_HTML)) and (Trim(Clipboard.AsText) <> '');
end;

procedure TMainForm.acNewModuleExecute(Sender: TObject);
begin
  GlobalFileManager.LoadFromText('module New' + IntToStr(GlobalFileManager.Counter) + ';' + LineEnding + LineEnding{%H-});
end;

procedure TMainForm.acNewProgramExecute(Sender: TObject);
begin
  GlobalFileManager.LoadEmpty;
end;

procedure TMainForm.acOpenExecute(Sender: TObject);
begin
  GlobalFileManager.LoadFromDialog;
end;

procedure TMainForm.acCommentExecute(Sender: TObject);
begin

end;

procedure TMainForm.acExitExecute(Sender: TObject);
begin
  Close;
end;

procedure TMainForm.acFoldBlockExecute(Sender: TObject);
begin
  MainEditor.ExecuteCommand(EcFoldCurrent, '', nil);
end;

procedure TMainForm.acFoldLevel0Execute(Sender: TObject);
begin
  MainEditor.ExecuteCommand((Sender as TAction).Tag, '', nil);
end;

procedure TMainForm.acFullScrExecute(Sender: TObject);
begin
  {$ifdef Darwin}
  NSView(Handle).window.toggleFullScreen(NSView(Handle).window);
  {$else}
  if BorderStyle = bsNone then begin
    BorderStyle := bsSizeable;
    WindowState := FPrevState;

    if WindowState <> wsMaximized then
      BoundsRect := FPrevBounds;
  end else begin
    FPrevState := WindowState;

    if WindowState <> wsMaximized then
      FPrevBounds := BoundsRect;

    BorderStyle := bsNone;
    WindowState := wsMaximized;
  end;

  SetupFormTitleBar(Self);

  UpdateMenuTheme;
  UpdateTheme;
  {$endif}
end;

procedure TMainForm.acFullScrUpdate(Sender: TObject);
begin
  acFullScr.Checked := {$ifdef Darwin}CGRectToRect(NSView(Handle).window.frame) = CGRectToRect(NSScreen.mainScreen.frame){$else}BorderStyle = bsNone{$endif};
end;

procedure TMainForm.acCaseUpperExecute(Sender: TObject);
begin
  MainEditor.ExecuteCommand(ecUpperCase, '', nil);
end;

procedure TMainForm.acCloseFileExecute(Sender: TObject);
begin
  MainTabs.DeleteTab(MainTabs.TabIndex, true, false);
end;

procedure TMainForm.acCaseLowerExecute(Sender: TObject);
begin
  MainEditor.ExecuteCommand(ecLowerCase, '', nil);
end;

procedure TMainForm.acAboutExecute(Sender: TObject);
begin
  with TTaskDialog.Create(nil) do
  try
    Caption := Application.Title;
    Title := APP_INFO;
    Text := {%H-}TopazVersionText;
    CommonButtons := [tcbOk];
    Flags := [];

    Execute;
  finally
    Free;
  end;
end;

procedure TMainForm.acCaseReverseExecute(Sender: TObject);
begin
  MainEditor.ExecuteCommand(ecToggleCase, '', nil);
end;

procedure TMainForm.acCaseTitleExecute(Sender: TObject);
begin
  MainEditor.ExecuteCommand(ecTitleCase, '', nil);
end;

procedure TMainForm.acUndoExecute(Sender: TObject);
begin
  MainEditor.Undo;
end;

procedure TMainForm.acUndoUpdate(Sender: TObject);
begin
  acUndo.Enabled := MainEditor.CanUndo;
end;

procedure TMainForm.acUnfoldBlockExecute(Sender: TObject);
begin
  MainEditor.ExecuteCommand(EcUnFoldCurrent, '', nil);
end;

procedure TMainForm.acUnindentLinesExecute(Sender: TObject);
begin
  MainEditor.ExecuteCommand(ecBlockUnindent, '', nil);
end;

procedure TMainForm.acZoomInExecute(Sender: TObject);
begin
  MainEditor.ExecuteCommand(ecZoomIn, '', nil);
end;

procedure TMainForm.acZoomOutExecute(Sender: TObject);
begin
  MainEditor.ExecuteCommand(ecZoomOut, '', nil);
end;

procedure TMainForm.acZoomResetExecute(Sender: TObject);
begin
  MainEditor.ExecuteCommand(ecZoomNorm, '', nil);
end;

procedure TMainForm.CIDEApplicationPropertiesActivate(Sender: TObject);
begin
  {$ifdef Darwin}
  TranslateAppMenuItems;
  {$endif}
end;

procedure TMainForm.EditorPopupMenuPopup(Sender: TObject);
begin

end;

procedure TMainForm.FormChangeBounds(Sender: TObject);
begin
  if WindowState <> wsMaximized then
    FPrevBounds := BoundsRect;
end;

procedure TMainForm.FormClick(Sender: TObject);
{$ifdef Windows}
var
  pt: TPoint;
  rbtn: TCustomTitleBarButtonRects;
{$endif}
begin
  {$ifdef Windows}
  if (WindowState = wsMaximized) and (BorderStyle = bsNone) then begin
    pt := ScreenToClient(Mouse.CursorPos);
    rbtn := Win32TitleBarButtonRects(self);
    rbtn.Close.Bottom -= rbtn.Close.Top;
    rbtn.Close.Top := 0;
    rbtn.Maximize.Bottom -= rbtn.Maximize.Top;
    rbtn.Maximize.Top := 0;
    rbtn.Minimize.Bottom -= rbtn.Minimize.Top;
    rbtn.Minimize.Top := 0;

    if rbtn.Close.Contains(pt) then
      PostMessageW(Handle, WM_CLOSE, 0, 0)
    else if rbtn.Maximize.Contains(pt) then
      acFullScr.Execute
    else if rbtn.Minimize.Contains(pt) then begin
      acFullScr.Execute;
      ShowWindow(Handle, SW_MINIMIZE);
    end;
  end;
  {$endif}
end;

procedure TMainForm.FormDeactivate(Sender: TObject);
begin
  UpdateTitleBarBounds;
end;

procedure TMainForm.FormDropFiles(Sender: TObject; const FileNames: array of
  string);
var
  i: SizeInt;
begin
  for i := Low(FileNames) to High(FileNames) do
    GlobalFileManager.LoadFromFile(FileNames[i]{%H-});
end;

procedure TMainForm.FormResize(Sender: TObject);
begin
  UpdateTitleBarBounds;
end;

procedure TMainForm.MainTabsDblClick(Sender: TObject);
var
  dummy: Boolean;
begin
  if (MainTabs.GetTabAt(FTabsCursorPos.X, FTabsCursorPos.Y, dummy) <> cTabIndexEmptyArea) or (BorderStyle = bsNone) then exit;

  {$ifdef windows}
  if WindowState = wsMaximized then begin
    if BorderStyle = bsNone then
      acFullScrExecute(acFullScr);

    WindowState := wsNormal;
  end else if WindowState = wsNormal then
    WindowState := wsMaximized;
  {$endif}
end;

procedure TMainForm.MainTabsMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  dummy: Boolean;
  i, id: integer;
  data: TATTabData;
  mi: TMenuItem;
begin
  id := MainTabs.GetTabAt(X, Y, dummy);

  if id = cTabIndexArrowMenu then begin
    MainTabs.TabMenuExternal.Items.Clear;

    for i := 0 to MainTabs.TabCount-1 do
    begin
      data:= MainTabs.GetTabData(i);

      if data.TabVisible then begin
        mi := TMenuItem.Create(Self);
        mi.Tag := i;
        mi.Caption := data.TabCaptionFull;
        mi.OnClick := @MainTabsTabMenuClick;
        mi.RadioItem := true;
        mi.Checked := i = MainTabs.TabIndex;
        MainTabs.TabMenuExternal.Items.Add(mi);
      end;
    end;
  end;

  if BorderStyle = bsNone then exit;

  {$ifdef windows}
  if (Button = mbMiddle) or ((Button = mbLeft) and ((id = cTabIndexEmptyArea) or (id = cTabIndexNone) or ([ssShift, ssMiddle] * Shift <> []))) then begin
    ReleaseCapture;
    SendMessageW(Handle, WM_NCLBUTTONDOWN, HTCAPTION, 0);
  end;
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
  Highlighter.ChangeColorTheme(acTheme.Checked);

  Color := Highlighter.BgColor;

  MainEditor.Color := Highlighter.BgColor;
  MainEditor.Font.Color := Highlighter.IdentifierAttr.Foreground;
  MainEditor.SelectedColor.Background := Highlighter.SelectionColor;
  MainEditor.Gutter.Color := MainEditor.Color;
  MainEditor.Gutter.CodeFoldPart().MarkupInfo.Foreground := Highlighter.LinesColor;
  MainEditor.Gutter.CodeFoldPart().MarkupInfoCurrentFold.Foreground := AccentColor;
  MainEditor.Gutter.MarksPart().MarkupInfo.Background := MainEditor.Color;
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
  MainTabs.ColorSeparator := Lighten(AccentTitleBarColor, 120);
  MainTabs.ColorTabActive := Lighten(AccentTitleBarColor, 90);
  MainTabs.ColorTabPassive := Lighten(AccentTitleBarColor, 60);
  MainTabs.ColorTabOver := Lighten(AccentTitleBarColor, 140);
  MainTabs.ColorCloseX := $00AAAAAA;
  MainTabs.ColorCloseXOver := clWhite;
  MainTabs.ColorScrollMark := Lighten(AccentTitleBarColor, 150);

  UpdateSynEditGlyphs;

  SetControlDarkMode(nil, acTheme.Checked);
  SetControlDarkMode(Self, acTheme.Checked);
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

  SetWindowPos(Handle, 0, clientRect.left, clientRect.top,
    clientRect.right - clientRect.left, clientRect.bottom - clientRect.top,
    SWP_FRAMECHANGED or SWP_NOMOVE or SWP_NOSIZE);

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

procedure TMainForm.ChangeFileTab(ANewIndex: SizeInt);
var
  tdata: TATTabData;
  fdata: TCIDELoadedFile;
begin
  if (ANewIndex < 0) or (ANewIndex >= MainTabs.TabCount) then exit;

  tdata := TATTabData(MainTabs.Tabs.Items[ANewIndex]);
  fdata := TCIDELoadedFile(tdata.TabObject);

  MainEditor.Lines.Text := fdata.Source{%H-};
  MainEditor.LogicalCaretXY := fdata.LastCaret;
end;

end.

