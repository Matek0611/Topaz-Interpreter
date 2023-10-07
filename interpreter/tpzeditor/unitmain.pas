unit UnitMain;

{$mode objfpc}{$H+}
{$inline on}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, ComCtrls,
  ActnList, GraphType, Math,
  BGRABitmap, BGRABitmapTypes,
  SynEdit, SynPluginSyncroEdit, SynEditMarkupHighAll,
  SynCompletion, SynEditMarkupFoldColoring,
  CIDE.TopazHighlighter, CIDE.Utils, CIDE.Markups;

type

  { TMainForm }

  TMainForm = class(TForm)
    acTheme: TAction;
    MainImageList: TImageList;
    MainActionList: TActionList;
    MainEditor: TSynEdit;
    MainSynCompletion: TSynCompletion;
    MainSynPluginSyncroEdit: TSynPluginSyncroEdit;
    MainToolBar: TToolBar;
    ToolButton1: TToolButton;
    ToolButton2: TToolButton;
    ToolButton3: TToolButton;
    ToolButton4: TToolButton;

    procedure acThemeExecute(Sender: TObject);
    procedure FormActivate(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure MainToolBarPaintButton(Sender: TToolButton; State: integer);
  private

  public
    procedure UpdateTheme;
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

  MainEditor.Lines.LoadFromFile('core/Topaz.Core.Random.tpz');
  //MainEditor.DoubleBuffered := true;
  MainEditor.Highlighter := TTopazSyntaxHighlighter.Create(self);
  //MainEditor.MarkupManager.AddMarkUp(TSynEditMarkupFoldColors.Create(MainEditor));
  MainEditor.MarkupManager.AddMarkUp(TSynEditMarkupHighlightAllCaret.Create(MainEditor));
  MainEditor.MarkupManager.AddMarkUp(TTopazSynEditMarkupRainbowBrackets.Create(MainEditor));

  if Screen.Fonts.IndexOf('Cascadia Code') > -1 then
    MainEditor.Font.Name := 'Cascadia Code';

  UpdateTheme;
end;

procedure TMainForm.MainToolBarPaintButton(Sender: TToolButton; State: integer);
var
  IconSize: TSize = (cx: 0; cy: 0);
  IconPos: TPoint;
  MainBtnRect: TRect;
  DropDownRect: TRect;
  R: TRect;
begin
  //with Sender do
  //begin
  //  if (Style = tbsDivider) then
  //  begin
  //    Canvas.Pen.Color := ColorBlendHalf(Highlighter.BgColor, Highlighter.LinesColor);
  //    with ClientRect.CenterPoint do
  //      Canvas.Line(X,3,X,Height-3);
  //
  //    Exit;
  //  end;
  //
  //  if ImageIndex > -1 then
  //    IconSize := MainToolBar.Images.SizeForPPI[MainToolBar.ImagesWidth, MainToolBar.Font.PixelsPerInch];
  //  if IconSize.cy <= 0 then
  //    IconSize.cx := 0;
  //
  //  MainBtnRect := ClientRect;
  //  if (Style = tbsButtonDrop) then
  //  begin
  //    DropDownRect := MainBtnRect;
  //    DropDownRect.Left := MainBtnRect.CenterPoint.X + 8;
  //    DropDownRect.Right := MainBtnRect.Right - 3;
  //
  //    MainBtnRect.Right := MainBtnRect.Right - 10;
  //  end;
  //
  //  IconPos.X := (MainBtnRect.Left + MainBtnRect.Right - IconSize.cx) div 2;
  //  IconPos.Y := (MainBtnRect.Top + MainBtnRect.Bottom - IconSize.cy) div 2;
  //
  //  Canvas.Brush.Color := Highlighter.LinesColor;
  //  Canvas.FillRect(Rect(ClientRect.Left, ClientRect.Top, ClientRect.Right, ClientRect.Bottom - 1));
  //
  //  if State in [2, 3] then // down/hover
  //  begin
  //    R := ClientRect;
  //    R.Inflate(-1, -2);
  //
  //    Canvas.Brush.Color := ColorBlend(Highlighter.BgColor, IfThen(acTheme.Checked, clBlack, clWhite), 200);
  //    Canvas.FillRect(R);
  //    CanvasPaintRoundedCorners(Canvas, R, [acckLeftTop, acckRightTop, acckLeftBottom, acckRightBottom], Color, Canvas.Brush.Color, Canvas.Brush.Color);
  //  end;
  //
  //  if ImageIndex > -1 then begin
  //    if Enabled then
  //      MainToolBar.Images.ResolutionForPPI[MainToolBar.ImagesWidth, Font.PixelsPerInch, GetCanvasScaleFactor].Draw(Canvas, IconPos.X, IconPos.Y, ImageIndex)
  //    else
  //      MainToolBar.Images.ResolutionForPPI[MainToolBar.ImagesWidth, Font.PixelsPerInch, GetCanvasScaleFactor].Draw(Canvas, IconPos.X, IconPos.Y, ImageIndex, gdeDisabled);
  //  end;
  //
  //  if (Style = tbsButtonDrop) then
  //    if (IconSize.cx <= 20) then
  //      CanvasPaintTriangleDown(Canvas, MainEditor.Font.Color, DropDownRect.CenterPoint, 1)
  //    else
  //      CanvasPaintTriangleDown(Canvas, MainEditor.Font.Color, DropDownRect.CenterPoint, 2);
  //end;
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
end;

procedure TMainForm.UpdateTheme;
begin
  Color := Highlighter.BgColor;

  MainToolBar.Color := Highlighter.BgColor;
  MainToolBar.Repaint;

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
  TTopazSynEditMarkupRainbowBrackets(MainEditor.MarkupByClass[TTopazSynEditMarkupRainbowBrackets]).UpdateColors(Highlighter);

  MainSynCompletion.SelectedColor := MainEditor.SelectedColor.Background;

  MainSynPluginSyncroEdit.MarkupInfo.FrameColor := Highlighter.LinesColor;
  MainSynPluginSyncroEdit.MarkupInfoArea.Background := Highlighter.SecondaryBgColor;
  MainSynPluginSyncroEdit.MarkupInfoCurrent.Background := Highlighter.SyncroMatchActive;
  MainSynPluginSyncroEdit.MarkupInfoSync.Background := Highlighter.SyncroMatchSync;

  UpdateSynEditGlyphs;

  SetControlDarkMode(MainEditor, acTheme.Checked);

  Width := Width + 1;
  Width := Width - 1;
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

