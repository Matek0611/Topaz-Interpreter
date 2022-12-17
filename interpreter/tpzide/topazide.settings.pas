unit TopazIDE.Settings;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Windows, Classes, SysUtils, Forms, Themes, ATScrollBar, Graphics, math,
  ATSynEdit_Colors, ec_SyntAnal, ec_proc_lexer, ATSynEdit_Adapter_EControl,
  ec_syntax_format;

type

  { TTopazLexerColors }

  TTopazLexerColors = packed record
  public
    Symbol,
    Keyword,
    Strings,
    Level1, Level2, Level3, Level4, Level5
    : TColor;
  public
    procedure SetupLight;
    procedure SetupDark;
  end;

var
  TopazLexerColors: TTopazLexerColors;

procedure SetupFormTitleBar(AForm: TCustomForm);
procedure SetupScrollBar(AScrollbar: TATScrollbar; ADark: Boolean);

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

procedure SetupScrollBar(AScrollbar: TATScrollbar; ADark: Boolean);
begin
  with AScrollbar.Theme^ do
  begin
    ColorBG:= ifthen(ADark, $424242, $f0f0f0);
    ColorBorder:= ColorBG;
    ColorThumbBorder:= ColorBG;
    ColorThumbFill:= ifthen(ADark, $656565, $c0c0c0);
    ColorThumbFillOver:= ifthen(ADark, $707070, $bababa);
    ColorThumbFillPressed:= ifthen(ADark, $7a7a7a, $b0b0b0);
    ColorThumbDecor:= clNone;
    ColorThumbDecor2:= clNone;

    ColorArrowBorder:= ColorBG;
    ColorArrowFill:= ColorBG;
    ColorArrowFillOver:= ifthen(ADark, $626262, $e0e0e0);
    ColorArrowFillPressed:= ifthen(ADark, $727272, $dadada);

    ColorArrowSign:= ifthen(ADark, $fefefe, $505050);
    ColorScrolled:= ifthen(ADark, $323232, $e0e0e0);

    InitialSize:= 16;
    ScalePercents:= 100;
    ArrowStyleH:= asaArrowsNormal;
    ArrowStyleV:= asaArrowsNormal;
    ArrowSize:= 1;
    ArrowLengthPercents:= 100;
    BorderSize:= 0;
    TimerInterval:= 200;
    DirectJumpOnClickPageUpDown:= false;
    ClickFocusesParentControl:= true;

    MinSizeToShowThumb:= 10;
    ThumbMinSize:= 8;
    ThumbMarkerOffset:= 2;
    ThumbMarkerMinimalSize:= 20;
    ThumbMarkerDecorSize:= 0;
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
    SampleText.Text := 'System.WriteLine(''Hello world!'');';
    LineComment := '//';
    Charset := DEFAULT_CHARSET;
    Extentions := 'tpz';
    CurrentLineStyle := 'Current Line';
    //Gramma.Gramma := 'Skip = <Comment>; ';
    TokenTypeNames.AddStrings([
      'Unknown',
      'Comment',
      'Identifier',
      'Symbol',
      'String',
      'Integer const',
      'Float const',
      'Hex const',
      'Bin const',
      'Oct const',
      'Char const'
    ]);

    with Formats do begin
      with Add do begin
        DisplayName := 'Default';
        Font.Style := [];
        Font.Color := clNone;
        FormatType := ftCustomFont;
        FormatFlags := [ffBold, ffItalic, ffUnderline, ffStrikeOut, ffReadOnly, ffHidden];
      end;
      with Add do begin
        DisplayName := 'Identifier';
        Font.Style := [];
        Font.Color := clNone;
      end;
      with Add do begin
        DisplayName := 'Keywords';
        Font.Style := [fsBold];
        Font.Color := TopazLexerColors.Keyword;
      end;
      with Add do begin
        DisplayName := 'String';
        Font.Style := [];
        Font.Color := TopazLexerColors.Strings;
      end;
      with Add do begin
        DisplayName := 'Current block';
        FormatType := ftColor;
        BorderTypeLeft := blSolid;
        BorderColorLeft := clGray;
        BorderTypeTop := blSolid;
        BorderColorTop := clGray;
        BorderTypeRight := blSolid;
        BorderColorRight := clGray;
        BorderTypeBottom := blSolid;
        BorderColorBottom := clGray;
      end;
    end;

    with TokenRules do begin
      with Add do begin
        DisplayName := 'Id';
        StyleName := 'Identifier';
        Expression := '(?r)[a-z_]\w*';
        TokenType := 2;
        ColumnFrom := 0;
        ColumnTo := 0;
      end;
      with Add do begin
        DisplayName := 'String';
        StyleName := 'String';
        TokenType := 4;
        Expression := '''.*?(''|$)';
        ColumnFrom := 0;
        ColumnTo := 0;
      end;
      with Add do begin
        DisplayName := 'Char';
        StyleName := 'String';
        TokenType := 8;
        Expression := '\#(\d+|\$[\da-f]+)';
        ColumnFrom := 0;
        ColumnTo := 0;
      end;
    end;

    with BlockRules do begin
      with Add do begin
        DisplayName := 'Id keywords';
        StyleName := 'Keywords';
        BlockType := btTagDetect;
        HighlightPos := cpBound;
        IgnoreAsParent := false;

        with ConditionList.Add do begin
          IgnoreCase := true;
          TokenTypes := 4;
          TagList.AddStrings([
            'begin', 'end', 'div', 'mod', 'type', 'shl', 'shr', 'not', 'in',
            'is', 'as', 'and', 'or', 'of', 'xor', 'if', 'then', 'for', 'while',
            'repeat', 'until', 'do', 'to', 'downto', 'break', 'continue', 'case',
            'array', 'nil', 'var', 'varargs', 'const', 'class', 'interface',
            'specialize', 'inherited', 'exit', 'generic', 'function', 'procedure',
            'operator', 'constructor', 'destructor', 'enumerator', 'property',
            'read', 'write', 'private', 'protected', 'public', 'uses',
            'platform', 'unimplemented', 'deprecated', 'experimental', 'message',
            'external', 'raise', 'try', 'except', 'finally', 'on', 'with',
            'static', 'async', 'inline', 'abstract', 'sealed', 'else'
          ], true);
        end;
      end;

      with Add do begin
        DisplayName := 'Id exit';
        StyleName := 'Id exit';
        BlockType := btTagDetect;
        HighlightPos := cpAny;
        IgnoreAsParent := false;

        with ConditionList.Add do begin
          IgnoreCase := true;
          TokenTypes := 4;
          TagList.AddStrings(['Exit', 'Result'], true);
        end;
      end;
      //with Add do begin
      //  DisplayName := 'begin';
      //  StyleName := 'Current block';
      //  BlockEnd := 'End';
      //  DisplayInTree := false;
      //  DynHighlight := dhBound;
      //  HighlightPos := cpRange;
      //  DynSelectMin := true;
      //  DrawStaple := true;
      //  CollapseFmt := '%s0 ...';
      //  IgnoreAsParent := false;
      //  AutoCloseMode := acmCloseNearest;
      //  AutoCloseText := 'end;';
      //
      //  with ConditionList.Add do begin
      //    TagList.AddStrings(['begin', 'case'], true);
      //    TokenTypes := 4;
      //    IgnoreCase := true;
      //  end;
      //end;
      //with Add do begin
      //  DisplayName := 'End';
      //  BlockType := btRangeEnd;
      //  HighlightPos := cpBound;
      //  IgnoreAsParent := false;
      //
      //  with ConditionList.Add do begin
      //    TagList.AddStrings(['end'], true);
      //    TokenTypes := 4;
      //    IgnoreCase := true;
      //  end;
      //end;
      with Add do begin
        DisplayName := ';';
        BlockType := btRangeEnd;
        HighlightPos := cpBound;
        IgnoreAsParent := false;

        with ConditionList.Add do begin
          TagList.AddStrings([';'], true);
          TokenTypes := 8;
        end;
      end;
    end;
  end;
end;

{ TTopazLexerColors }

procedure TTopazLexerColors.SetupLight;
begin

end;

procedure TTopazLexerColors.SetupDark;
begin
  Keyword := $d89c58;
  Symbol := clNone;
  Strings := $7891ce;
  Level1 := $10d1ff;
  Level2 := $d670da;
  Level3 := $ff9f19;
  Level4 := $96ff19;
  Level5 := $19ffb9;
end;

initialization
  InitDwmLibrary;

  TopazLexerColors.SetupDark;

end.

