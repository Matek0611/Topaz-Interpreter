unit CIDE.Markups;

{$mode ObjFPC}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, Graphics,
  LCLIntf, LCLType, Math,
  Topaz.FastContainers, Topaz.Lexer, Topaz.SourceUtils,
  CIDE.TopazHighlighter,
  SynEditHighlighter, SynEditTypes, SynEditStrConst, SynEditMarkup, SynEdit,
  SynEditMiscClasses, SynEditMarkupIfDef;

type

  TBooleanArrayHelper = specialize TTopazArrayHelper<Boolean>;

   { TTopazHashMapPointFunction }

  TTopazHashMapPointFunction = packed class(specialize TTopazHashMapAbstractFunction<TPoint>)
  public
    class function Hash(AValue: TPoint): UInt32; override;
  end;

  TTopazRainbowBracketInfoList = class(specialize TTopazHashMap<TPoint, Byte, TTopazHashMapPointFunction>);

  { TTopazSynEditMarkupRainbowBrackets }

  TTopazSynEditMarkupRainbowBrackets = class(TSynEditMarkup)
  private
    FNeedInvalidate: Boolean;
    FColors: array[Low(TTopazBracketsLevelColors)..High(TTopazBracketsLevelColors)] of TSynSelectedColor;
    FList: TTopazRainbowBracketInfoList;
  protected
    procedure DoTopLineChanged(OldTopLine : Integer); override;
    procedure DoLinesInWindoChanged(OldLinesInWindow : Integer); override;
    procedure DoTextChanged(StartLine, EndLine, ACountDiff: Integer); override;
    procedure DoMarkupChanged(AMarkup: TSynSelectedColor); override;
    procedure DoEnabledChanged(Sender: TObject); override;
    procedure DoVisibleChanged(AVisible: Boolean); override;
  public
    constructor Create(ASynEdit: TSynEditBase);
    destructor Destroy; override;

    procedure DecPaintLock; override;
    function GetMarkupAttributeAtRowCol(const aRow: Integer;
      const aStartCol: TLazSynDisplayTokenBound;
      const AnRtlInfo: TLazSynDisplayRtlInfo): TSynSelectedColor; override;
    procedure GetNextMarkupColAfterRowCol(const aRow: Integer;
      const aStartCol: TLazSynDisplayTokenBound;
      const AnRtlInfo: TLazSynDisplayRtlInfo; out ANextPhys, ANextLog: Integer
      ); override;

    procedure UpdateColors(AHighlighter: TTopazSyntaxHighlighter);
    procedure InvalidateRainbowBrackets;
  end;

  { TTopazSyntaxPreprocessorCoordRange }

  TTopazSyntaxPreprocessorCoordRange = TRect;
  TTopazSyntaxPreprocessorCoordRanges = packed array of TTopazSyntaxPreprocessorCoordRange;
  TTopazSyntaxPreprocessorCoordRangeHelper = specialize TTopazArrayHelper<TTopazSyntaxPreprocessorCoordRange>;

  { TTopazSynEditMarkupPreprocessor }

  TTopazSynEditMarkupPreprocessor = class(TSynEditMarkup)
  private
    FBounds: TTopazSyntaxPreprocessorCoordRanges;
  protected
    procedure DoTopLineChanged(OldTopLine : Integer); override;
    procedure DoLinesInWindoChanged(OldLinesInWindow : Integer); override;
    procedure DoTextChanged(StartLine, EndLine, ACountDiff: Integer); override;
    procedure DoMarkupChanged(AMarkup: TSynSelectedColor); override;
    procedure DoEnabledChanged(Sender: TObject); override;
    procedure DoVisibleChanged(AVisible: Boolean); override;
    procedure UpdateCoords;
    function CheckCoord(ARow, AColumn: Integer): Boolean;
  public
    constructor Create(ASynEdit: TSynEditBase);

    function GetMarkupAttributeAtRowCol(const aRow: Integer;
      const aStartCol: TLazSynDisplayTokenBound;
      const AnRtlInfo: TLazSynDisplayRtlInfo): TSynSelectedColor; override;
    procedure GetNextMarkupColAfterRowCol(const aRow: Integer;
      const aStartCol: TLazSynDisplayTokenBound;
      const AnRtlInfo: TLazSynDisplayRtlInfo; out ANextPhys, ANextLog: Integer
      ); override;
  end;

implementation

{ TTopazHashMapPointFunction }

class function TTopazHashMapPointFunction.Hash(AValue: TPoint): UInt32;
begin
  Result := not AValue.X - not AValue.Y + AValue.X + AValue.Y;
  //Result := TTopazHashMapStringFunction.Hash(AValue.X.ToString + AValue.Y.ToString);
end;

{ TTopazSynEditMarkupRainbowBrackets }

procedure TTopazSynEditMarkupRainbowBrackets.DoTopLineChanged(
  OldTopLine: Integer);
begin
  inherited DoTopLineChanged(OldTopLine);

  InvalidateRainbowBrackets;
end;

procedure TTopazSynEditMarkupRainbowBrackets.DoLinesInWindoChanged(
  OldLinesInWindow: Integer);
begin
  inherited DoLinesInWindoChanged(OldLinesInWindow);

  InvalidateRainbowBrackets;
end;

procedure TTopazSynEditMarkupRainbowBrackets.DoTextChanged(StartLine, EndLine,
  ACountDiff: Integer);
begin
  inherited DoTextChanged(StartLine, EndLine, ACountDiff);

  InvalidateRainbowBrackets;
end;

procedure TTopazSynEditMarkupRainbowBrackets.DoMarkupChanged(
  AMarkup: TSynSelectedColor);
begin
  inherited DoMarkupChanged(AMarkup);

  InvalidateRainbowBrackets;
end;

procedure TTopazSynEditMarkupRainbowBrackets.DoEnabledChanged(Sender: TObject);
begin
  inherited DoEnabledChanged(Sender);

  InvalidateRainbowBrackets;
end;

procedure TTopazSynEditMarkupRainbowBrackets.DoVisibleChanged(AVisible: Boolean
  );
begin
  inherited DoVisibleChanged(AVisible);

  if SynEdit.IsVisible then
    InvalidateRainbowBrackets;
end;

constructor TTopazSynEditMarkupRainbowBrackets.Create(ASynEdit: TSynEditBase);
var
  i: SizeInt;
begin
  inherited Create(ASynEdit);

  for i := Low(FColors) to High(FColors) do
    FColors[i] := TSynSelectedColor.Create('Bracket Color ' + i.ToString);

  FList := TTopazRainbowBracketInfoList.Create();
end;

destructor TTopazSynEditMarkupRainbowBrackets.Destroy;
var
  i: SizeInt;
begin
  FList.Free;

  for i := Low(FColors) to High(FColors) do
    FColors[i].Free;

  inherited Destroy;
end;

procedure TTopazSynEditMarkupRainbowBrackets.DecPaintLock;
begin
  inherited DecPaintLock;

  if (FPaintLock = 0) and FNeedInvalidate then
    InvalidateRainbowBrackets;
end;

function TTopazSynEditMarkupRainbowBrackets.GetMarkupAttributeAtRowCol(
  const aRow: Integer; const aStartCol: TLazSynDisplayTokenBound;
  const AnRtlInfo: TLazSynDisplayRtlInfo): TSynSelectedColor;
var
  id: Byte;
begin
  if FList.FindOnly(TPoint.Create(aRow, aStartCol.Logical), id) and (SynEdit.Lines[aRow-1][aStartCol.Logical] in ['(', '[', ')', ']']) then begin
    Result := FColors[id];
    //Result.SetFrameBoundsLog(aStartCol.Logical - 1, aStartCol.Logical + 1);
  end else Result := nil;
end;

procedure TTopazSynEditMarkupRainbowBrackets.GetNextMarkupColAfterRowCol(
  const aRow: Integer; const aStartCol: TLazSynDisplayTokenBound;
  const AnRtlInfo: TLazSynDisplayRtlInfo; out ANextPhys, ANextLog: Integer);
begin
  ANextLog := -1;
  ANextPhys := -1;
  //if aRow >= SynEdit.Lines.Count then begin
  //  ANextLog := -1;
  //end else begin
  //  if aStartCol.Logical > SynEdit.Lines[aRow].Length then begin
  //    ANextLog := 1;
  //  end else begin
  //    ANextLog := aStartCol.Logical + 1;
  //  end;
  //end;
end;

procedure TTopazSynEditMarkupRainbowBrackets.UpdateColors(
  AHighlighter: TTopazSyntaxHighlighter);
var
  i: SizeInt;
begin
  if not Assigned(AHighlighter) then exit;

  for i := Low(FColors) to High(FColors) do begin
    FColors[i].ForePriority := 1;
    FColors[i].Foreground := AHighlighter.BracketsLevelColors[i];
    FColors[i].Background := clNone;
  end;

  if SynEdit.Visible then
    InvalidateRainbowBrackets;
end;

procedure TTopazSynEditMarkupRainbowBrackets.InvalidateRainbowBrackets;
var
  i, j: SizeInt;
  stackp, stackb: specialize TTopazArrayWrapper<TPoint>;
  color: Byte;
begin
  FNeedInvalidate := True;
  if (not SynEdit.HandleAllocated) or (FPaintLock > 0) or (not SynEdit.IsVisible) then
    exit;
  FNeedInvalidate := False;

  color := High(FColors);
  FList.Clear;

  stackp.Reset;
  stackb.Reset;

  //for i := SynEdit.TopLine to Min(SynEdit.Lines.Count - 1, SynEdit.TopLine + SynEdit.LinesInWindow - 1) do begin
  for i := 0 to SynEdit.Lines.Count - 1 do begin
    for j := 1 to SynEdit.Lines[i-1].Length do begin
      case SynEdit.Lines[i-1][j] of
        '(':
          begin
            stackp.Add(TPoint.Create(i, j));
            color := (color + 1) mod Length(FColors);
          end;
        '[':
          begin
            stackb.Add(TPoint.Create(i, j));
            color := (color + 1) mod Length(FColors);
          end;
        ')':
          if not stackp.Empty then begin
            FList.Insert(stackp.Pop, color);
            FList.Insert(TPoint.Create(i, j), color);

            if color = 0 then
              color := High(FColors)
            else
              color := (color - 1) mod Length(FColors);
          end;
        ']':
          if not stackb.Empty then begin
            FList.Insert(stackb.Pop, color);
            FList.Insert(TPoint.Create(i, j), color);

            if color = 0 then
              color := High(FColors)
            else
              color := (color - 1) mod Length(FColors);
          end;
      end;
    end;
  end;
end;

{ TTopazSynEditMarkupPreprocessor }

procedure TTopazSynEditMarkupPreprocessor.DoTopLineChanged(OldTopLine: Integer);
begin
  inherited DoTopLineChanged(OldTopLine);

  SynEdit.Invalidate;
end;

procedure TTopazSynEditMarkupPreprocessor.DoLinesInWindoChanged(
  OldLinesInWindow: Integer);
begin
  inherited DoLinesInWindoChanged(OldLinesInWindow);

  SynEdit.Invalidate;
end;

procedure TTopazSynEditMarkupPreprocessor.DoTextChanged(StartLine, EndLine,
  ACountDiff: Integer);
begin
  inherited DoTextChanged(StartLine, EndLine, ACountDiff);

  UpdateCoords;
  SynEdit.Invalidate;
end;

procedure TTopazSynEditMarkupPreprocessor.DoMarkupChanged(
  AMarkup: TSynSelectedColor);
begin
  inherited DoMarkupChanged(AMarkup);

  SynEdit.Invalidate;
end;

procedure TTopazSynEditMarkupPreprocessor.DoEnabledChanged(Sender: TObject);
begin
  inherited DoEnabledChanged(Sender);

  UpdateCoords;
  SynEdit.Invalidate;
end;

procedure TTopazSynEditMarkupPreprocessor.DoVisibleChanged(AVisible: Boolean);
begin
  inherited DoVisibleChanged(AVisible);

  UpdateCoords;
  SynEdit.Invalidate;
end;

procedure TTopazSynEditMarkupPreprocessor.UpdateCoords;
var
  data: TTopazSourceLexerData;
  line, col: SizeInt;
  cmnt: Integer = 0;
  str: Boolean = false;
  strt: Char = '''';
  pkey, defn, defc: UnicodeString;
  ifactive, ifres: Boolean;
  ifpact: TBooleanArrayHelper.THelperArray = nil;

  procedure SkipSpacesOrEndings;
  begin
    while (line < SynEdit.Lines.Count) and (col <= SynEdit.Lines[line].Length) do begin
      case SynEdit.Lines[line][col] of
        #1..#32:
          Inc(col);
        '\': begin
          col := 1;
          Inc(line);
        end;
        else exit;
      end;
    end;
  end;

  function GetDefContent: String;
  begin
    Result := '';

    while (line < SynEdit.Lines.Count) and (col <= SynEdit.Lines[line].Length) do begin
      case SynEdit.Lines[line][col] of
        '\': begin
          col := 1;
          Inc(line);
        end;
        else begin
          Result += SynEdit.Lines[line][col];
          Inc(col);
        end;
      end;
    end;
  end;

  procedure SkipInactiveIfs;
  var
    extraifs: Integer = 0;
    _cmnt: Integer = 0;
    _str: Boolean = false;
    _strt: Char = '''';
    _pkey: UnicodeString;
  begin
    while line < SynEdit.Lines.Count do begin
      col := 1;

      while col <= SynEdit.Lines[line].Length do begin
        case SynEdit.Lines[line][col] of
          '{':
            if not _str then Inc(_cmnt);
          '}':
            if not _str and (_cmnt > 0) then Dec(_cmnt);
          '\':
            if _str and (_strt = '"') then Inc(col);
          '''', '"':
            if _cmnt = 0 then begin
              if _str and (_strt = SynEdit.Lines[line][col]) then
                _str := false
              else begin
                _str := true;
                _strt := SynEdit.Lines[line][col];
              end;
            end;
          '/':
            if not _str and (_cmnt = 0) and (Copy(SynEdit.Lines[line], col+1, 1) = '/') then begin
              Inc(line);
              col := 1;
              continue;
            end;
          '@': begin
            Inc(col);
            SkipSpacesOrEndings;

            _pkey := '';
            while (col <= SynEdit.Lines[line].Length) and Identifiers[SynEdit.Lines[line][col]] do begin
              _pkey += SynEdit{%H-}.Lines[line][col];
              Inc(col);
            end;

            _pkey := TopazUpperCase(_pkey);

            //if _pkey = data.PrepList[4] then Inc(extraifs)
            //else if _pkey = data.PrepList[6] then Dec(extraifs);

            if extraifs < 1 then begin
              Inc(line);
              col := 1;
              exit;
            end else break;
          end;
        end;

        Inc(col);
      end;

      Inc(line);
    end;
  end;

  function CheckActive: Boolean; inline;
  begin
    Result := (Length(ifpact) > 0);

    if Result then
      Result := ifpact[High(ifpact)]
    else
      Result := true;
  end;

begin
  SetLength(FBounds, 0);

  data := TTopazSourceLexerData.Create(nil);
  try
    line := 0;

    while line < SynEdit.Lines.Count do begin
      col := 1;

      while col <= SynEdit.Lines[line].Length do begin
        case SynEdit.Lines[line][col] of
          '{':
            if not str then Inc(cmnt);
          '}':
            if not str and (cmnt > 0) then Dec(cmnt);
          '\':
            if str and (strt = '"') then Inc(col);
          '''', '"':
            if cmnt = 0 then begin
              if str and (strt = SynEdit.Lines[line][col]) then
                str := false
              else begin
                str := true;
                strt := SynEdit.Lines[line][col];
              end;
            end;
          '/':
            if not str and (cmnt = 0) and (Copy(SynEdit.Lines[line], col+1, 1) = '/') then begin
              Inc(line);
              col := 1;
              continue;
            end;
          '@': begin
            Inc(col);
            SkipSpacesOrEndings;

            pkey := '';
            while (col <= SynEdit.Lines[line].Length) and Identifiers[SynEdit.Lines[line][col]] do begin
              pkey += SynEdit{%H-}.Lines[line][col];
              Inc(col);
            end;

            pkey := TopazUpperCase(pkey);

            //if (pkey = data.PrepList[4]) and not CheckActive then
            //  SkipInactiveIfs
            //else if pkey = data.PrepList[6] then begin // end
            //  if not CheckActive then begin
            //    FBounds[High(FBounds)].Right := col;
            //    FBounds[High(FBounds)].Bottom := line - 1;
            //  end;
            //
            //  TBooleanArrayHelper.PopBack(ifpact);
            //
            //  Inc(line);
            //  col := 1;
            //  continue;
            //end else if pkey = data.PrepList[5] then begin
            //  SkipSpacesOrEndings;
            //
            //  if TopazUpperCase(Copy(SynEdit.Lines[line], col, Length(data.PrepList[4]))) = data.PrepList[4] then begin
            //    Inc(col, Length(data.PrepList[4]));
            //    SkipSpacesOrEndings;
            //
            //    defc := {%H-}GetDefContent();
            //
            //    if not CheckActive and (Length(FBounds) > 0) then begin
            //      FBounds[High(FBounds)].Right := col;
            //      FBounds[High(FBounds)].Bottom := line - 1;
            //    end;
            //
            //    ifactive := data.Evaluate(defc).AsBoolean();
            //    if Length(ifpact) < 1 then begin
            //      TBooleanArrayHelper.PushBack(ifpact, ifactive);
            //      ifres := ifactive;
            //    end else if CheckActive then begin
            //      ifpact[High(ifpact)] := false;
            //      ifres := false;
            //    end else begin
            //      ifpact[High(ifpact)] := ifactive;
            //      ifres := ifactive;
            //    end;
            //
            //    if not ifres then begin
            //      SetLength(FBounds, Length(FBounds) + 1);
            //      FBounds[High(FBounds)] := TTopazSyntaxPreprocessorCoordRange.Create(1, line + 1, 1, line + 1);
            //    end;
            //  end else begin
            //    if not CheckActive then begin
            //      FBounds[High(FBounds)].Right := col;
            //      FBounds[High(FBounds)].Bottom := line - 1;
            //    //end else begin
            //      //SetLength(FBounds, Length(FBounds) + 1);
            //      //FBounds[High(FBounds)] := TTopazSyntaxPreprocessorCoordRange.Create(1, line + 1, 1, line + 1);
            //    end;
            //  end;
            //
            //  Inc(line);
            //  col := 1;
            //  continue;
            //end;
            //
            //if not CheckActive then begin
            //  Inc(line);
            //  col := 1;
            //  continue;
            //end;
            //
            //if (pkey = data.PrepList[0]) or (pkey = data.PrepList[1]) then begin // define/undefine
            //  SkipSpacesOrEndings;
            //
            //  defn := '';
            //  while (col <= SynEdit.Lines[line].Length) and Identifiers[SynEdit.Lines[line][col]] do begin
            //    defn += SynEdit{%H-}.Lines[line][col];
            //    Inc(col);
            //  end;
            //  defn := TopazUpperCase(pkey);
            //
            //  if pkey = data.PrepList[1] then begin
            //    data.Undefine(defn);
            //  end else begin
            //    SkipSpacesOrEndings;
            //
            //    if Copy(SynEdit.Lines[line], col, 2) = ':=' then begin
            //      col += 2;
            //      defc := {%H-}GetDefContent();
            //    end else defc := '';
            //
            //    data.AddDefine(defn, data.Evaluate(defc));
            //  end;
            //
            //  Inc(line);
            //  col := 1;
            //  continue;
            //end else if pkey = data.PrepList[2] then begin // language
            //  SkipSpacesOrEndings;
            //
            //  if Copy(SynEdit.Lines[line], col, 2) = ':=' then begin
            //    col += 2;
            //    defc := {%H-}GetDefContent();
            //    data.ChangeLang(defc);
            //  end;
            //end else if pkey = data.PrepList[4] then begin // if
            //  SkipSpacesOrEndings;
            //  defc := {%H-}GetDefContent();
            //  ifactive := data.Evaluate(defc).AsBoolean();
            //
            //  TBooleanArrayHelper.PushBack(ifpact, ifactive);
            //
            //  if not ifactive then begin
            //    SetLength(FBounds, Length(FBounds) + 1);
            //    FBounds[High(FBounds)] := TTopazSyntaxPreprocessorCoordRange.Create(1, line + 1, 1, line + 1);
            //  end;
            //end;
          end;
        end;

        Inc(col);
      end;

      Inc(line);
    end;
  finally
    data.Free;
  end;
end;

function TTopazSynEditMarkupPreprocessor.CheckCoord(ARow, AColumn: Integer
  ): Boolean;
var
  i: integer;
begin
  Result := false;

  for i := 0 to High(FBounds) do
    if (((FBounds[i].Top = ARow) or (FBounds[i].Bottom = ARow)) and (AColumn >= FBounds[i].Left)) or
    ((FBounds[i].Top <= ARow) and (FBounds[i].Bottom >= ARow)) then
      exit(true);
end;

constructor TTopazSynEditMarkupPreprocessor.Create(ASynEdit: TSynEditBase);
begin
  inherited Create(ASynEdit);

  MarkupInfo.Foreground := clLtGray;
  MarkupInfo.ForeAlpha := 180;
  MarkupInfo.ForePriority := 99999;
  MarkupInfo.Background := clNone;
end;

function TTopazSynEditMarkupPreprocessor.GetMarkupAttributeAtRowCol(
  const aRow: Integer; const aStartCol: TLazSynDisplayTokenBound;
  const AnRtlInfo: TLazSynDisplayRtlInfo): TSynSelectedColor;
begin
  if CheckCoord(aRow-1, aStartCol.Logical) then
    Result := MarkupInfo
  else
    Result := nil;
end;

procedure TTopazSynEditMarkupPreprocessor.GetNextMarkupColAfterRowCol(
  const aRow: Integer; const aStartCol: TLazSynDisplayTokenBound;
  const AnRtlInfo: TLazSynDisplayRtlInfo; out ANextPhys, ANextLog: Integer);
begin
  ANextLog := -1;
  ANextPhys := -1;
end;

end.

