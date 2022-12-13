unit TopazIDE.Settings;

{$mode objfpc}{$H+}

interface

uses
  Windows, Classes, SysUtils, Forms, Themes, ATScrollBar, Graphics,
  ATSynEdit_Colors, ec_SyntAnal, ec_proc_lexer, ATSynEdit_Adapter_EControl;

procedure SetupFormTitleBar(AForm: TCustomForm);
procedure SetupScrollBar(AScrollbar: TATScrollbar);

procedure SetupColorsLightTheme(AColors: TATEditorColors);
procedure SetupColorsDarkTheme(AColors: TATEditorColors);

procedure SetupTopazAnalyzer(AAnalyzer: TecSyntAnalyzer);

implementation

{$IFDEF WINDOWS}
uses DwmApi;
{$ENDIF}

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

procedure SetupColorsLightTheme(AColors: TATEditorColors);
begin
  with AColors do begin
    TextFont:= clBlack;
    TextBG:= clWhite;
    TextSelFont:= clHighlightText;
    TextSelBG:= clHighlight;
    TextDisabledFont:= clGray;
    TextDisabledBG:= $f0f0f0;
    Caret:= clBlack;
    Markers:= $0000c0;
    MacroRecordBorder:= AColors.Markers;
    DragDropMarker:= AColors.Markers;
    GitMarkerBG:= AColors.Markers;
    GutterFont:= clGray;
    GutterBG:= $e0e0e0;
    GutterCaretFont:= clGray;
    GutterCaretBG:= $c8c8c8;
    GutterFoldLine:= clGray;
    GutterFoldLine2:= $904040;
    GutterFoldBG:= $c8c8c8;
    GutterSeparatorBG:= clBlack;
    CurrentLineBG:= $d0f0d0;
    BookmarkBG:= clMoneyGreen;
    RulerBG:= AColors.GutterBG;
    RulerFont:= clGray;
    CollapseLine:= $a06060;
    CollapseMarkFont:= $e08080;
    CollapseMarkBG:= clCream;
    CollapseMarkBorder:= $e08080;
    MarginRight:= clLtGray;
    MarginCaret:= clLime;
    MarginUser:= clYellow;
    IndentVertLines:= clMedGray;
    UnprintedFont:= $5050f0;
    UnprintedBG:= $e0e0e0;
    UnprintedHexFont:= clMedGray;
    MinimapBorder:= clLtGray;
    MinimapSelBG:= $eeeeee;
    MinimapTooltipBG:= clMoneyGreen;
    MinimapTooltipBorder:= clGray;
    StateChanged:= $00f0f0;
    StateAdded:= $20c020;
    StateSaved:= clMedGray;
    TextHintFont:= clGray;
    BlockStaple:= clMedGray;
    BlockStapleForCaret:= clNone;
    BlockSepLine:= clMedGray;
    Links:= clBlue;
    LockedBG:= $e0e0e0;
    MarkedLinesBG:= $f0e0b0;
    BorderLine:= clMedGray;
    BorderLineFocused:= clNavy;
    BorderParentBG:= clWindow;
    ComboboxArrow:= clGray;
    ComboboxArrowBG:= $f0f0f0;
  end;
end;

procedure SetupColorsDarkTheme(AColors: TATEditorColors);
begin
  with AColors do begin
    TextFont:= $d0d0d0;
    TextBG:= $222222;
    TextSelFont:= $d0d0d0;
    TextSelBG := $82542c;
    TextDisabledFont:= $d9d9d9;
    TextDisabledBG:= $333333;
    Caret:= $aeaeae;
    Markers:= $0000c0;
    MacroRecordBorder:= AColors.Markers;
    DragDropMarker:= AColors.Markers;
    GitMarkerBG:= AColors.Markers;
    GutterFont:= $808080;
    GutterBG:= $222222;
    GutterCaretFont:= $d0d0d0;
    GutterCaretBG:= $222222;
    GutterFoldLine:= $d0d0d0;
    GutterFoldLine2:= $904040;
    GutterFoldBG:= $222222;
    GutterSeparatorBG:= $404040;
    CurrentLineBG:= $1e1e1e;
    BookmarkBG:= clMoneyGreen;
    RulerBG:= AColors.GutterBG;
    RulerFont:= $404040;
    CollapseLine:= $a06060;
    CollapseMarkFont:= $e08080;
    CollapseMarkBG:= clCream;
    CollapseMarkBorder:= $e08080;
    MarginRight:= $606060;
    MarginCaret:= $707070;
    MarginUser:= $a0a0a0;
    IndentVertLines:= clMedGray;
    UnprintedFont:= $5050f0;
    UnprintedBG:= $e0e0e0;
    UnprintedHexFont:= clMedGray;
    MinimapBorder:= $404040;
    MinimapSelBG:= $111111;
    MinimapTooltipBG:= $252525;
    MinimapTooltipBorder:= $404040;
    StateChanged:= $444444;
    StateAdded:= $555555;
    StateSaved:= $333333;
    TextHintFont:= clGray;
    BlockStaple:= clMedGray;
    BlockStapleForCaret:= clNone;
    BlockSepLine:= clMedGray;
    Links:= $a5662d;
    LockedBG:= $e0e0e0;
    MarkedLinesBG:= $f0e0b0;
    BorderLine:= $404040;
    BorderLineFocused:= $707070;
    BorderParentBG:= $404040;
    ComboboxArrow:= clGray;
    ComboboxArrowBG:= $f0f0f0;
  end;
end;

procedure SetupTopazAnalyzer(AAnalyzer: TecSyntAnalyzer);
begin
  with AAnalyzer do begin
    LexerName := 'Topaz';


  end;
end;

initialization
  InitDwmLibrary;

end.

