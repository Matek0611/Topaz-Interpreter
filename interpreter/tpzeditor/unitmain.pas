unit UnitMain;

{$mode objfpc}{$H+}
{$inline on}

interface

uses
  {$IFDEF WINDOWS}Windows, {$ENDIF}
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, ComCtrls,
  ActnList, Menus, GraphType, Math, Types, StdCtrls,
  BGRABitmap, BGRABitmapTypes,
  SynEdit, SynPluginSyncroEdit, SynEditMarkupHighAll,
  SynCompletion, SynEditMarkupFoldColoring,
  CIDE.TopazHighlighter, CIDE.Utils, CIDE.Markups, CIDE.CodeHints,
  Topaz.SourceUtils, Topaz.CodeAnalyzer,
  LCLType, LCLProc, LMessages, LCLIntf, SynEditTypes;

type

  { TMainForm }

  TMainForm = class(TForm)
    acTheme: TAction;
    Action1: TAction;
    Action2: TAction;
    Action3: TAction;
    Action4: TAction;
    Action5: TAction;
    MainImageList: TImageList;
    MainActionList: TActionList;
    MainEditor: TSynEdit;
    MainMenu: TMainMenu;
    MainSynCompletion: TSynCompletion;
    MainSynPluginSyncroEdit: TSynPluginSyncroEdit;
    MenuItem1: TMenuItem;
    MenuItem10: TMenuItem;
    MenuItem11: TMenuItem;
    MenuItem12: TMenuItem;
    MenuItem13: TMenuItem;
    MenuItem14: TMenuItem;
    MenuItem15: TMenuItem;
    MenuItem16: TMenuItem;
    MenuItem17: TMenuItem;
    MenuItem18: TMenuItem;
    MenuItem19: TMenuItem;
    MenuItem2: TMenuItem;
    MenuItem20: TMenuItem;
    MenuItem21: TMenuItem;
    MenuItem22: TMenuItem;
    MenuItem23: TMenuItem;
    MenuItem24: TMenuItem;
    MenuItem25: TMenuItem;
    MenuItem26: TMenuItem;
    MenuItem27: TMenuItem;
    MenuItem3: TMenuItem;
    MenuItem4: TMenuItem;
    MenuItem5: TMenuItem;
    MenuItem6: TMenuItem;
    MenuItem7: TMenuItem;
    MenuItem8: TMenuItem;
    MenuItem9: TMenuItem;

    procedure acThemeExecute(Sender: TObject);
    procedure FormActivate(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure MainEditorChange(Sender: TObject);
    procedure MainEditorShowHint(Sender: TObject; HintInfo: PHintInfo);
    procedure MainEditorStatusChange(Sender: TObject; Changes: TSynStatusChanges
      );
    procedure MainMenuDrawItem(Sender: TObject; ACanvas: TCanvas; ARect: TRect;
      AState: TOwnerDrawState);
    procedure MainMenuMeasureItem(Sender: TObject; ACanvas: TCanvas;
      var AWidth, AHeight: Integer);
    procedure MainSynCompletionExecute(Sender: TObject);
  private
    FCodeAnalyzer: TTopazDocCodeAnalyzer;
  public
    procedure UpdateTheme;
    procedure UpdateMenuTheme;
    procedure UpdateSynEditGlyphs;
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

  FCodeAnalyzer := TTopazDocCodeAnalyzer.Create;

  //MainEditor.Lines.LoadFromFile('core/Topaz.Core.Random.tpz');
  //MainEditor.Lines.LoadFromFile('core/Topaz.Core.Messages.tpz');
  //MainEditor.DoubleBuffered := true;
  MainEditor.Highlighter := TTopazSyntaxHighlighter.Create(self);
  //MainEditor.MarkupManager.AddMarkUp(TSynEditMarkupFoldColors.Create(MainEditor));
  MainEditor.MarkupManager.AddMarkUp(TSynEditMarkupHighlightAllCaret.Create(MainEditor));
  //MainEditor.MarkupManager.AddMarkUp(TTopazSynEditMarkupRainbowBrackets.Create(MainEditor));
  MainEditor.MarkupManager.AddMarkUp(TTopazSynEditMarkupPreprocessor.Create(MainEditor));

  if Screen.Fonts.IndexOf('Cascadia Code') > -1 then
    MainEditor.Font.Name := 'Cascadia Code';

  UpdateTheme;

  TopazHintWindowHighlighter := Highlighter;
end;

procedure TMainForm.FormDestroy(Sender: TObject);
begin
  FreeThenNil(FCodeAnalyzer);
end;

procedure TMainForm.MainEditorChange(Sender: TObject);
begin
  FCodeAnalyzer.AnalyzeSourceCode(MainEditor.Lines.Text{%H-});
end;

procedure TMainForm.MainEditorShowHint(Sender: TObject; HintInfo: PHintInfo);
var
  cp: TPoint;
begin
  cp := MainEditor.PixelsToRowColumn(HintInfo^.CursorPos);
  HintInfo^.HintStr := FCodeAnalyzer{%H-}.GetHTMLHint(MainEditor.GetWordAtRowCol(cp){%H-}, TTopazDocNodePosition.Create(cp.X, cp.Y), '');
  HintInfo^.HintWindowClass := TTopazCodeHintWindow;
end;

procedure TMainForm.MainEditorStatusChange(Sender: TObject;
  Changes: TSynStatusChanges);
begin
  if not (scModified in Changes) then exit;

  FCodeAnalyzer.AnalyzeSourceCode(MainEditor.Lines.Text{%H-});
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
  ACanvas.Font.Size := IfThen(bInBar, 9, 10);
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

procedure TMainForm.acThemeExecute(Sender: TObject);
begin
  acTheme.Checked := not acTheme.Checked;
  Highlighter.ChangeColorTheme(acTheme.Checked);
  UpdateTheme;
end;

procedure TMainForm.FormActivate(Sender: TObject);
begin
  SetupFormTitleBar(Self);
  MainEditor.Invalidate;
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

  UpdateSynEditGlyphs;

  SetControlDarkMode(MainEditor, acTheme.Checked);
  SetControlDarkMode(FindFormControl(MainSynCompletion.TheForm, TScrollBar) as TWinControl, acTheme.Checked);
  UpdateMenuTheme;

  Width := Width + 1;
  Width := Width - 1;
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
  mi.hbrBack := CreateSolidBrush(IfThen(DarkModeActive, $252525, $f8f8f8));
  SetMenuInfo(MainMenu.Handle, @mi);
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

function TMainForm.Highlighter: TTopazSyntaxHighlighter;
begin
  Result := MainEditor.Highlighter as TTopazSyntaxHighlighter;
end;

end.

