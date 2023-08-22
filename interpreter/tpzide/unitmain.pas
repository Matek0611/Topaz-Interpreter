unit UnitMain;

{$mode objfpc}{$H+}

interface

uses
  {$IFDEF WINDOWS} Windows, Types, UxTheme, Themes, PospoLite.Menus.Radial,{$ENDIF}
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ActnList, attabs,
  ATStatusBar, ATSynEdit, ec_SyntAnal, ec_proc_lexer,
  ATSynEdit_Adapter_EControl, ATSynEdit_Hotspots, Menus, LCLType, LCLProc,
  LCLIntf, StdActns, DefaultTranslator, BGRABitmap, BGRABitmapTypes, Clipbrd,
  ExtCtrls, AsyncProcess, uCmdBox, UTF8Process;

type

  { TMainForm }

  TMainForm = class(TForm)
    acCopy: TAction;
    acOpen: TAction;
    acNew: TAction;
    acSave: TAction;
    acSaveAs: TAction;
    acExit: TAction;
    acClose: TAction;
    acClearHistory: TAction;
    acCut: TAction;
    acPaste: TAction;
    acDelete: TAction;
    acSelectAll: TAction;
    acUndo: TAction;
    acRedo: TAction;
    AsyncProcess1: TAsyncProcess;
    EditorPopupMenu: TPopupMenu;
    MainStatusBar: TATStatus;
    CmdBoxRun: TCmdBox;
    MainActionList: TActionList;
    MainMenu: TMainMenu;
    MainTabs: TATTabs;
    MainSynEdit: TATSynEdit;
    MenuItem1: TMenuItem;
    MenuItem2: TMenuItem;
    MenuItem5: TMenuItem;
    MenuItem6: TMenuItem;
    MenuItem7: TMenuItem;
    miReverseLines: TMenuItem;
    miShuffleLines: TMenuItem;
    miAllDupsBlanks: TMenuItem;
    miAllDups: TMenuItem;
    miAdjacentDups: TMenuItem;
    miAdjacentBlanks: TMenuItem;
    miSortAsc: TMenuItem;
    miTrimRight: TMenuItem;
    miTrimAll: TMenuItem;
    miAllBlanks: TMenuItem;
    miSep7: TMenuItem;
    miSortAscNo: TMenuItem;
    miSortDesc: TMenuItem;
    miSortDescNo: TMenuItem;
    miSep9: TMenuItem;
    miTrim: TMenuItem;
    miTrimLeft: TMenuItem;
    miSort: TMenuItem;
    miZoomReset: TMenuItem;
    miZoomOut: TMenuItem;
    miLowerCase: TMenuItem;
    miUpperCase: TMenuItem;
    miTitleCase: TMenuItem;
    miSentenceCase: TMenuItem;
    miInvertCase: TMenuItem;
    miChangeCase: TMenuItem;
    miSep6: TMenuItem;
    miUnindent: TMenuItem;
    miIndent: TMenuItem;
    miZoomIn: TMenuItem;
    MenuItem3: TMenuItem;
    MenuItem4: TMenuItem;
    miSep5: TMenuItem;
    miSelectAll: TMenuItem;
    miSep4: TMenuItem;
    miCut: TMenuItem;
    miPaste: TMenuItem;
    miDelete: TMenuItem;
    miUndo: TMenuItem;
    miRedo: TMenuItem;
    miSep3: TMenuItem;
    miClose: TMenuItem;
    miExit: TMenuItem;
    miSep2: TMenuItem;
    miSave: TMenuItem;
    miSaveAs: TMenuItem;
    miFile: TMenuItem;
    miClearOpenHistory: TMenuItem;
    miCopy: TMenuItem;
    FileOpenDialog: TOpenDialog;
    miSep0: TMenuItem;
    miEdit: TMenuItem;
    miView: TMenuItem;
    miRun: TMenuItem;
    miHelp: TMenuItem;
    miNew: TMenuItem;
    miOpen: TMenuItem;
    miRecentOpen: TMenuItem;
    miSep1: TMenuItem;
    {$IFDEF WINDOWS}EditorRadialMenu: TplxRadialMenu;{$ENDIF}
    pnlCmd: TPanel;
    miSep8: TMenuItem;
    Separator1: TMenuItem;
    spl1: TSplitter;
    procedure acCopyUpdate(Sender: TObject);
    procedure acCutUpdate(Sender: TObject);
    procedure acDeleteUpdate(Sender: TObject);
    procedure acExitExecute(Sender: TObject);
    procedure acNewExecute(Sender: TObject);
    procedure acOpenExecute(Sender: TObject);
    procedure acPasteUpdate(Sender: TObject);
    procedure acRedoUpdate(Sender: TObject);
    procedure acSaveAsExecute(Sender: TObject);
    procedure acSaveExecute(Sender: TObject);
    procedure acSelectAllUpdate(Sender: TObject);
    procedure acSynEditCmdClick(Sender: TObject);
    procedure acUndoUpdate(Sender: TObject);
    procedure AsyncProcess1ReadData(Sender: TObject);
    procedure FormActivate(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure MainMenuDrawItem(Sender: TObject; ACanvas: TCanvas; ARect: TRect;
      AState: TOwnerDrawState);
    procedure MainMenuMeasureItem(Sender: TObject; ACanvas: TCanvas;
      var AWidth, AHeight: Integer);
    procedure MainSynEditChangeCaretPos(Sender: TObject);
    procedure MainSynEditChangeModified(Sender: TObject);
    procedure MainSynEditHotspotEnter(Sender: TObject; AHotspotIndex: integer);
    procedure MainSynEditHotspotExit(Sender: TObject; AHotspotIndex: integer);
  private
    procedure LoadSourceCode(const AFileName: String);
    procedure UpdateMenuTheme;
  public
    SynManager: TecSyntaxManager;
    SynAdapter: TATAdapterEControl;

    procedure UpdateLang;
  end;

var
  MainForm: TMainForm;

implementation

uses TopazIDE.Settings, TopazIDE.EditorElements;

{$R *.lfm}

{$ifdef windows}
const
  PrevWndProc: WNDPROC = nil;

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
         brush.Color := $252525;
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


{ TMainForm }

procedure TMainForm.FormActivate(Sender: TObject);
begin
  SetupFormTitleBar(self);

  MainSynEdit.OptMinimapCustomScale := ScreenIntScale();
  MainSynEdit.OptStapleWidthPercent := ScreenIntScale();
  MainSynEdit.OptNumbersIndentPercents := ScreenIntScale();
  MainSynEdit.OptGutterPlusSize := ScreenIntScale(3) div 100;                      
  MainSynEdit.OptFoldUnderlineOffset := ScreenIntScale(3) div 100;
  MainSynEdit.PopupText := {$ifdef windows}EditorRadialMenu{$else}EditorPopupMenu{$endif};

  MainTabs.Height := ScreenIntScale(40) div 100;
  MainTabs.OptTabHeight := Round(MainTabs.Height * 0.9);
  MainTabs.OptFontScale := ScreenIntScale();
  MainTabs.OptScalePercents := ScreenIntScale();
end;

procedure TMainForm.acSynEditCmdClick(Sender: TObject);
begin
  MainSynEdit.DoCommand((Sender as TBasicAction).Tag, cInvokeMenuContext);
  MainSynEdit.Invalidate;
end;

procedure TMainForm.acUndoUpdate(Sender: TObject);
begin
  acUndo.Enabled := not MainSynEdit.ModeReadOnly and (MainSynEdit.UndoCount > 0);
end;

procedure TMainForm.AsyncProcess1ReadData(Sender: TObject);
begin

end;

procedure TMainForm.acCopyUpdate(Sender: TObject);
begin
  acCopy.Enabled := not MainSynEdit.ModeReadOnly and MainSynEdit.Carets.IsSelection;
end;

procedure TMainForm.acCutUpdate(Sender: TObject);
begin
  acCut.Enabled := not MainSynEdit.ModeReadOnly and MainSynEdit.Carets.IsSelection;
end;

procedure TMainForm.acDeleteUpdate(Sender: TObject);
begin
  acDelete.Enabled := not MainSynEdit.ModeReadOnly and MainSynEdit.Carets.IsSelection;
end;

procedure TMainForm.acExitExecute(Sender: TObject);
begin
  Close;
end;

procedure TMainForm.acNewExecute(Sender: TObject);
begin

end;

procedure TMainForm.acOpenExecute(Sender: TObject);
begin
  FileOpenDialog.Execute;
end;

procedure TMainForm.acPasteUpdate(Sender: TObject);
begin
  acRedo.Enabled := not MainSynEdit.ModeReadOnly and (Clipboard.HasFormat(CF_Text));
end;

procedure TMainForm.acRedoUpdate(Sender: TObject);
begin
  acRedo.Enabled := not MainSynEdit.ModeReadOnly and (MainSynEdit.RedoCount > 0);
end;

procedure TMainForm.acSaveAsExecute(Sender: TObject);
begin

end;

procedure TMainForm.acSaveExecute(Sender: TObject);
begin

end;

procedure TMainForm.acSelectAllUpdate(Sender: TObject);
begin
  acSelectAll.Enabled := not MainSynEdit.ModeReadOnly and not MainSynEdit.Carets.IsSelectionInAllCarets;
end;

procedure TMainForm.FormCreate(Sender: TObject);
var
  h: TATHotspotItem;
begin
  SetupScrollBar(MainSynEdit.ScrollbarHorz, true);
  SetupScrollBar(MainSynEdit.ScrollbarVert, true);
  SetupColorsDarkTheme(MainSynEdit.Colors);

  UpdateMenuTheme;

  if Screen.Fonts.IndexOf('Cascadia Code') > -1 then
    MainSynEdit.Font.Name := 'Cascadia Code'
  else
    MainSynEdit.Font.Name := 'Consolas';

  CmdBoxRun.Font.Name := MainSynEdit.Font.Name;

  SynManager := TecSyntaxManager.Create(self);
  SetupTopazAnalyzer(SynManager.AddAnalyzer);

  SynAdapter := TATAdapterEControl.Create(self);
  MainSynEdit.AdapterForHilite := SynAdapter;
  SynAdapter.DynamicHiliteEnabled := true;
  //SynAdapter.OnParseBegin := @AdapterParseBegin;
  //SynAdapter.OnParseDone := @AdapterParseDone;
  SynAdapter.Lexer := SynManager.FindAnalyzer('Topaz');
  SynAdapter.AddEditor(MainSynEdit);
  MainSynEdit.DoEventChange(0);
  MainSynEdit.Update;

  MainSynEdit.Strings.LoadFromFile('.\core\Topaz.Core.Math.tpz');
  MainTabs.AddTab(0, 'test 1');
  MainTabs.AddTab(1, 'test 2');
  //h.PosX := 2;
  //h.PosY := 3;
  //h.EndX := 30;
  //h.EndY := 4;
  //h.Tag := 12;
  //h.TagString := '<html><head><meta http-equiv="Content-Type" content="text/html; charset=utf-8"></head><body><p>teścik <b>x hdfg kj dfkjg fdku<br> fdgkgfhdkgfdh</b> kfhfdgk hkfdgh fkdg h gfd (%d, %d)</p></body></html>';
  //MainSynEdit.Hotspots.Add(h);

  EditorElementHintWindow := TTopazCodeHintWindow.Create(self);
  EditorElementHintWindow.PopupParent := self;
  EditorElementHintWindow.HtmlPreview.FixedTypeface := MainSynEdit.Font.Name;

  UpdateActions;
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
    ACanvas.Brush.Color := $252525;
    ACanvas.Rectangle(ARect);

    if not bDisabled then begin
      bmp := TBGRABitmap.Create(ARect.Width, ARect.Height, BGRAPixelTransparent);
      try
        r := ARect;
        if not bInBar then
          r.Inflate(-Scale96ToForm(1), -Scale96ToForm(1));
        bmp.FillRoundRectAntialias(0, 0, r.Width, r.Height, Scale96ToForm(4), Scale96ToForm(4), ColorToBGRA($353535));
        bmp.Draw(ACanvas, ARect.Left, ARect.Top, false);
      finally
        bmp.Free;
      end;
    end;
  end else begin
    ACanvas.Brush.Color := $252525;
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
    ACanvas.Pen.Color := $454545;
    Y := (ARect.Top + ARect.Bottom) div 2;
    ACanvas.Line(ARect.Left + dxMin, Y, ARect.Right - dxMin, Y);
    exit;
  end;

  if bDisabled then
    ACanvas.Font.Color := $454545
  else if bSel then
    ACanvas.Font.Color := clWhite
  else
    ACanvas.Font.Color := $cccccc;

  Windows.GetTextExtentPoint(ACanvas.Handle, PChar(cSampleTall), Length(cSampleTall), ExtTall);

  dx := specialize IfThen<Integer>(bInBar, dxCell, dxBig);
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
      ACanvas.Font.Color := $454545
    else if bSel then
      ACanvas.Font.Color := clWhite
    else
     ACanvas.Font.Color := $cccccc;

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
  AHeight := Max(Scale96ToForm(25), Size.cy);
end;

procedure TMainForm.MainSynEditChangeCaretPos(Sender: TObject);
begin
  TATStatusData(MainStatusBar.Panels.Items[0]).Caption := '%d : %d'.Format([MainSynEdit.Carets.Items[0].PosX + 1, MainSynEdit.Carets.Items[0].PosY + 1]);
  MainStatusBar.Invalidate;
end;

procedure TMainForm.MainSynEditChangeModified(Sender: TObject);
begin
  MainSynEditChangeCaretPos(Sender);
end;

procedure TMainForm.MainSynEditHotspotEnter(Sender: TObject;
  AHotspotIndex: integer);
var
  pt: TPoint;
begin
  pt := TPoint.Create(MainSynEdit.Hotspots[AHotspotIndex].PosX, MainSynEdit.Hotspots[AHotspotIndex].PosY+1);
  pt := MainSynEdit.CaretPosToClientPos(pt);
  pt := MainSynEdit.ClientToScreen(pt);
  EditorElementHintWindow.ActivateHint(pt.x, pt.y, MainSynEdit.Hotspots[AHotspotIndex].TagString);
end;

procedure TMainForm.MainSynEditHotspotExit(Sender: TObject;
  AHotspotIndex: integer);
begin
  EditorElementHintWindow.DeactivateHint;
end;

procedure TMainForm.LoadSourceCode(const AFileName: String);
var
  i: SizeInt;
begin
  //for i := 0 to MainTabs.Tabs.Count-1 do
    //if MainTabs.Tabs[i];
end;

procedure TMainForm.UpdateMenuTheme;
{$IFDEF WINDOWS}
var
  Prev: WNDPROC;
  mi: TMENUINFO;
{$ENDIF}
begin
  {$IFDEF WINDOWS}
  Prev := Windows.WNDPROC(SetWindowLongPtr(Self.Handle, GWL_WNDPROC, {%H-}PtrInt(@WndCallback)));
  if not Assigned(PrevWndProc) then
    PrevWndProc:= Prev;

  FillChar(mi{%H-}, sizeof(mi), 0);
  mi.cbSize := sizeof(mi);
  mi.fMask := MIM_BACKGROUND or MIM_APPLYTOSUBMENUS;
  mi.hbrBack := CreateSolidBrush($252525);
  SetMenuInfo(MainMenu.Handle, @mi);

  SetWindowTheme(MainSynEdit.Handle, 'DarkMode_Explorer', nil);
  SetWindowTheme(CmdBoxRun.Handle, 'DarkMode_Explorer', nil);
  {$ENDIF}
end;

procedure TMainForm.UpdateLang;
begin

end;

end.

