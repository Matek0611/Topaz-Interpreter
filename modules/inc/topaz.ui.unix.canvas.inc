{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type
  PTopazGtkImage = ^TTopazGtkImage;

  { TTopazGtkImage }

  TTopazGtkImage = record
    Surface: Pointer;
    Canvas: TTopazUIElementCanvas;
    Context: TTopazGtkContext;
  end;

function GtkCr(const ACanvas: TTopazUIElementCanvas): PCairo; inline;
begin
  Result := PTopazGtkContext(ACanvas.Context)^.Cr;
end;

procedure GtkSource(const ACanvas: TTopazUIElementCanvas; AColor: TTopazUIColor);
begin
  cairo_set_source_rgba(GtkCr(ACanvas), (AColor shr 24) / 255,
    ((AColor shr 16) and $FF) / 255, ((AColor shr 8) and $FF) / 255,
    (AColor and $FF) / 255 * PTopazGtkContext(ACanvas.Context)^.State.Opacity);
end;

procedure GtkBeginCanvas(var AContext: TTopazGtkContext; ACr: PCairo;
  AWindow: PTopazUIWindow; out ACanvas: TTopazUIElementCanvas);
begin
  AContext.Cr := ACr;
  AContext.State := Default(TTopazGtkState);
  AContext.State.Opacity := 1;
  AContext.Stack := nil;
  ACanvas := Default(TTopazUIElementCanvas);
  ACanvas.Context := @AContext;
  ACanvas.Window := AWindow;
  ACanvas.Width := 0;
  ACanvas.Height := 0;
  ACanvas.Active := True;
  ACanvas.HasDirtyRect := False;
  ACanvas.DirtyRect := TTopazUIRect.Empty;
  ACanvas.Path := nil;
  ACanvas.PathX := 0;
  ACanvas.PathY := 0;
end;

procedure GtkRoundRectPath(ACr: PCairo; const ARect: TTopazUIRect; ARadius: Double);
var
  R: Double;
begin
  R := Math.Max(0, Math.Min(ARadius, Math.Min(ARect.Width, ARect.Height) / 2));
  if R <= 0 then begin
    cairo_rectangle(ACr, ARect.Left, ARect.Top, ARect.Width, ARect.Height);
    exit;
  end;
  cairo_new_sub_path(ACr);
  cairo_arc(ACr, ARect.Right - R, ARect.Top + R, R, -Pi / 2, 0);
  cairo_arc(ACr, ARect.Right - R, ARect.Bottom - R, R, 0, Pi / 2);
  cairo_arc(ACr, ARect.Left + R, ARect.Bottom - R, R, Pi / 2, Pi);
  cairo_arc(ACr, ARect.Left + R, ARect.Top + R, R, Pi, Pi * 1.5);
  cairo_close_path(ACr);
end;

procedure GtkEllipsePath(ACr: PCairo; const ARect: TTopazUIRect);
begin
  if (ARect.Width <= 0) or (ARect.Height <= 0) then
    exit;
  cairo_save(ACr);
  cairo_translate(ACr, (ARect.Left + ARect.Right) / 2, (ARect.Top + ARect.Bottom) / 2);
  cairo_scale(ACr, ARect.Width / 2, ARect.Height / 2);
  cairo_new_sub_path(ACr);
  cairo_arc(ACr, 0, 0, 1, 0, Pi * 2);
  cairo_restore(ACr);
end;

procedure GtkReplayPath(ACr: PCairo; const APath: array of TTopazUICanvasPathCommand);
var
  I: SizeInt;
  PX, PY: Double;
begin
  cairo_new_path(ACr);
  PX := 0;
  PY := 0;
  for I := 0 to High(APath) do
    with APath[I] do
      case Kind of
        cpMove: begin
          cairo_move_to(ACr, X1, Y1);
          PX := X1;
          PY := Y1;
        end;
        cpLine: begin
          cairo_line_to(ACr, X1, Y1);
          PX := X1;
          PY := Y1;
        end;
        cpQuad: begin
          cairo_curve_to(ACr, PX + 2 / 3 * (X1 - PX), PY + 2 / 3 * (Y1 - PY),
            X2 + 2 / 3 * (X1 - X2), Y2 + 2 / 3 * (Y1 - Y2), X2, Y2);
          PX := X2;
          PY := Y2;
        end;
        cpCubic: begin
          cairo_curve_to(ACr, X1, Y1, X2, Y2, X3, Y3);
          PX := X3;
          PY := Y3;
        end;
        cpClose:
          cairo_close_path(ACr);
      end;
end;

function CanvasPathExtent(const APath: array of TTopazUICanvasPathCommand): TTopazUIRect;
var
  I: SizeInt;
  First: Boolean;
  R: TTopazUIRect;

  procedure Add(X, Y: Double);
  begin
    if First then
      R := TTopazUIRect.Create(X, Y, X, Y)
    else
      R := TTopazUIRect.Create(Math.Min(R.Left, X), Math.Min(R.Top, Y),
        Math.Max(R.Right, X), Math.Max(R.Bottom, Y));
    First := False;
  end;

begin
  First := True;
  R := TTopazUIRect.Empty;
  for I := 0 to High(APath) do
    with APath[I] do begin
      if Kind <> cpClose then
        Add(X1, Y1);
      if Kind in [cpQuad, cpCubic] then
        Add(X2, Y2);
      if Kind = cpCubic then
        Add(X3, Y3);
    end;
  Result := R;
end;

procedure GtkFillCurrent(const ACanvas: TTopazUIElementCanvas;
  const ABrush: TTopazUIElementShapeBrush; const ABounds: TTopazUIRect);
var
  Cr: PCairo;
  Pattern: Pointer;
  CX, CY, Ang, Len, Alpha: Double;
  I: Integer;
  C: TTopazUIColor;
begin
  Cr := GtkCr(ACanvas);
  if ABrush.Kind = bkSolid then begin
    GtkSource(ACanvas, ABrush.Color);
    cairo_fill(Cr);
    exit;
  end;
  if (ABrush.Kind <> bkGradient) or (ABrush.StopCount < 1) then begin
    cairo_new_path(Cr);
    exit;
  end;
  CX := (ABounds.Left + ABounds.Right) / 2;
  CY := (ABounds.Top + ABounds.Bottom) / 2;
  if ABrush.Radial then
    Pattern := cairo_pattern_create_radial(CX, CY, 0, CX, CY,
      Math.Max(ABounds.Width, ABounds.Height) / 2)
  else begin
    Ang := DegToRad(ABrush.Angle);
    Len := (Abs(ABounds.Width * Sin(Ang)) + Abs(ABounds.Height * Cos(Ang))) / 2;
    Pattern := cairo_pattern_create_linear(CX - Sin(Ang) * Len, CY + Cos(Ang) * Len,
      CX + Sin(Ang) * Len, CY - Cos(Ang) * Len);
  end;
  Alpha := PTopazGtkContext(ACanvas.Context)^.State.Opacity;
  for I := 0 to ABrush.StopCount - 1 do begin
    C := ABrush.Gradient[I].Color;
    cairo_pattern_add_color_stop_rgba(Pattern, ABrush.Gradient[I].Position,
      (C shr 24) / 255, ((C shr 16) and $FF) / 255, ((C shr 8) and $FF) / 255,
      (C and $FF) / 255 * Alpha);
  end;
  cairo_set_source(Cr, Pattern);
  cairo_fill(Cr);
  cairo_pattern_destroy(Pattern);
end;

type
  TTopazGtkShapeKind = (gskRound, gskEllipse, gskPath);

procedure GtkShapePath(const ACanvas: TTopazUIElementCanvas; AKind: TTopazGtkShapeKind;
  const ARect: TTopazUIRect; ARadius: Double);
begin
  case AKind of
    gskRound: begin
      cairo_new_path(GtkCr(ACanvas));
      GtkRoundRectPath(GtkCr(ACanvas), ARect, ARadius);
    end;
    gskEllipse: begin
      cairo_new_path(GtkCr(ACanvas));
      GtkEllipsePath(GtkCr(ACanvas), ARect);
    end;
    gskPath:
      GtkReplayPath(GtkCr(ACanvas), ACanvas.Path);
  end;
end;

procedure GtkBoxBlur(AData: PByte; AWidth, AHeight, AStride, ARadius: Integer; APixel: Integer = 1);
var
  Line: array of Byte;

  procedure Pass(AStart: PByte; ACount, AStep: Integer);
  var
    I, Sum, Size: Integer;
  begin
    for I := 0 to ACount - 1 do
      Line[I] := AStart[I * AStep];
    Size := ARadius * 2 + 1;
    Sum := 0;
    for I := 0 to Math.Min(ARadius, ACount - 1) do
      Inc(Sum, Line[I]);
    for I := 0 to ACount - 1 do begin
      AStart[I * AStep] := Sum div Size;
      if I + ARadius + 1 < ACount then
        Inc(Sum, Line[I + ARadius + 1]);
      if I - ARadius >= 0 then
        Dec(Sum, Line[I - ARadius]);
    end;
  end;

var
  I, Round: Integer;
begin
  SetLength(Line, Math.Max(AWidth, AHeight));
  for Round := 1 to 3 do begin
    for I := 0 to AHeight - 1 do
      Pass(AData + I * AStride, AWidth, APixel);
    for I := 0 to AWidth - 1 do
      Pass(AData + I * APixel, AHeight, AStride);
  end;
end;

procedure GtkBlurClamped(AData: PByte; AWidth, AHeight, AStride, ARadius, APixel: Integer);
var
  Line: array of Byte;

  procedure Pass(AStart: PByte; ACount, AStep: Integer);
  var
    I, K, Sum, Size: Integer;
  begin
    for I := 0 to ACount - 1 do
      Line[I] := AStart[I * AStep];
    Size := ARadius * 2 + 1;
    for I := 0 to ACount - 1 do begin
      Sum := 0;
      for K := I - ARadius to I + ARadius do
        Inc(Sum, Line[Math.Max(0, Math.Min(ACount - 1, K))]);
      AStart[I * AStep] := Sum div Size;
    end;
  end;

var
  I, Round: Integer;
begin
  SetLength(Line, Math.Max(AWidth, AHeight));
  for Round := 1 to 2 do begin
    for I := 0 to AHeight - 1 do
      Pass(AData + I * AStride, AWidth, APixel);
    for I := 0 to AWidth - 1 do
      Pass(AData + I * APixel, AHeight, AStride);
  end;
end;

procedure GtkDrawShadow(const ACanvas: TTopazUIElementCanvas; AKind: TTopazGtkShapeKind;
  const ARect: TTopazUIRect; ARadius: Double);
var
  Cr, MaskCr: PCairo;
  Surface: Pointer;
  Bounds: TTopazUIRect;
  Radius, Pad, Width, Height: Integer;
begin
  Cr := GtkCr(ACanvas);
  with PTopazGtkContext(ACanvas.Context)^.State do begin
    Radius := Math.Min(64, Round(ShadowBlur / 2));
    Bounds := ARect;
    Pad := Radius * 3 + 1;
    Width := Ceil(Bounds.Width) + Pad * 2;
    Height := Ceil(Bounds.Height) + Pad * 2;
    cairo_save(Cr);
    cairo_translate(Cr, ShadowX, ShadowY);
    if (Radius < 1) or (Width > 4096) or (Height > 4096) then begin
      GtkShapePath(ACanvas, AKind, ARect, ARadius);
      GtkSource(ACanvas, ShadowColor);
      cairo_fill(Cr);
    end else begin
      Surface := cairo_image_surface_create(CAIRO_FORMAT_A8, Width, Height);
      MaskCr := cairo_create(Surface);
      cairo_translate(MaskCr, Pad - Bounds.Left, Pad - Bounds.Top);
      case AKind of
        gskRound:
          GtkRoundRectPath(MaskCr, ARect, ARadius);
        gskEllipse:
          GtkEllipsePath(MaskCr, ARect);
        gskPath:
          GtkReplayPath(MaskCr, ACanvas.Path);
      end;
      cairo_set_source_rgba(MaskCr, 0, 0, 0, 1);
      cairo_fill(MaskCr);
      cairo_destroy(MaskCr);
      cairo_surface_flush(Surface);
      GtkBoxBlur(cairo_image_surface_get_data(Surface), Width, Height,
        cairo_image_surface_get_stride(Surface), Radius);
      cairo_surface_mark_dirty(Surface);
      GtkSource(ACanvas, ShadowColor);
      cairo_mask_surface(Cr, Surface, Bounds.Left - Pad, Bounds.Top - Pad);
      cairo_surface_destroy(Surface);
    end;
    cairo_restore(Cr);
    cairo_new_path(Cr);
  end;
end;

procedure GtkFillShape(const ACanvas: TTopazUIElementCanvas; AKind: TTopazGtkShapeKind;
  const ARect: TTopazUIRect; ARadius: Double; const ABrush: TTopazUIElementShapeBrush);
var
  Cr: PCairo;
begin
  if not Assigned(ACanvas.Context) then
    exit;
  if PTopazGtkContext(ACanvas.Context)^.State.Shadow then
    GtkDrawShadow(ACanvas, AKind, ARect, ARadius);
  GtkShapePath(ACanvas, AKind, ARect, ARadius);
  GtkFillCurrent(ACanvas, ABrush, ARect);
end;

procedure GtkStrokeShape(const ACanvas: TTopazUIElementCanvas; AKind: TTopazGtkShapeKind;
  const ARect: TTopazUIRect; ARadius: Double; AColor: TTopazUIColor; AWidth: Double);
begin
  if not Assigned(ACanvas.Context) or (AWidth <= 0) then
    exit;
  GtkShapePath(ACanvas, AKind, ARect, ARadius);
  GtkSource(ACanvas, AColor);
  cairo_set_line_width(GtkCr(ACanvas), AWidth);
  cairo_stroke(GtkCr(ACanvas));
end;

{ TTopazUIElementCanvas }

procedure TTopazUIElementCanvas.Save;
var
  C: PTopazGtkContext;
begin
  C := PTopazGtkContext(Context);
  if C = nil then
    exit;
  Insert(C^.State, C^.Stack, Length(C^.Stack));
  cairo_save(C^.Cr);
end;

procedure TTopazUIElementCanvas.Restore;
var
  C: PTopazGtkContext;
begin
  C := PTopazGtkContext(Context);
  if (C = nil) or (Length(C^.Stack) = 0) then
    exit;
  C^.State := C^.Stack[High(C^.Stack)];
  SetLength(C^.Stack, High(C^.Stack));
  cairo_restore(C^.Cr);
end;

procedure TTopazUIElementCanvas.Translate(AX, AY: Double);
begin
  if Assigned(Context) then
    cairo_translate(GtkCr(Self), AX, AY);
end;

function TTopazUIElementCanvas.PixelRatio: Double;
begin
  Result := 1;
end;

procedure TTopazUIElementCanvas.ScaleBy(ASX, ASY: Double);
begin
  if Assigned(Context) and (ASX <> 0) and (ASY <> 0) then
    cairo_scale(GtkCr(Self), ASX, ASY);
end;

procedure TTopazUIElementCanvas.Rotate(ARadians: Double);
begin
  if Assigned(Context) then
    cairo_rotate(GtkCr(Self), ARadians);
end;

procedure TTopazUIElementCanvas.Transform(AA, AB, AC, AD, AE, AF: Double);
var
  M: array[0..5] of Double;
begin
  if not Assigned(Context) or (AA * AD - AB * AC = 0) then
    exit;
  M[0] := AA;
  M[1] := AB;
  M[2] := AC;
  M[3] := AD;
  M[4] := AE;
  M[5] := AF;
  cairo_transform(GtkCr(Self), @M[0]);
end;

procedure TTopazUIElementCanvas.SetStrokeStyle(ALineCap, ALineJoin: Byte;
  const ADashes: array of Single);
var
  Dashes: array of Double;
  I: SizeInt;
begin
  if not Assigned(Context) then
    exit;
  cairo_set_line_cap(GtkCr(Self), Math.Min(ALineCap, 2));
  cairo_set_line_join(GtkCr(Self), Math.Min(ALineJoin, 2));
  SetLength(Dashes, Length(ADashes));
  for I := 0 to High(ADashes) do
    Dashes[I] := ADashes[I];
  if Length(Dashes) > 0 then
    cairo_set_dash(GtkCr(Self), @Dashes[0], Length(Dashes), 0)
  else
    cairo_set_dash(GtkCr(Self), nil, 0, 0);
end;

procedure TTopazUIElementCanvas.SetOpacity(AOpacity: Double);
begin
  if Assigned(Context) then
    with PTopazGtkContext(Context)^.State do
      Opacity := Opacity * Math.Max(0, Math.Min(1, AOpacity));
end;

procedure TTopazUIElementCanvas.SetShadow(AColor: TTopazUIColor; ABlur, AOffsetX,
  AOffsetY: Double);
begin
  if not Assigned(Context) then
    exit;
  with PTopazGtkContext(Context)^.State do begin
    Shadow := True;
    ShadowColor := AColor;
    ShadowBlur := Math.Max(0, ABlur);
    ShadowX := AOffsetX;
    ShadowY := AOffsetY;
  end;
end;

procedure TTopazUIElementCanvas.ClearShadow;
begin
  if Assigned(Context) then
    PTopazGtkContext(Context)^.State.Shadow := False;
end;

procedure TTopazUIElementCanvas.ClipRect(const ARect: TTopazUIRect);
begin
  ClipRoundRect(ARect, 0);
end;

procedure TTopazUIElementCanvas.ClipRoundRect(const ARect: TTopazUIRect; ARadius: Double);
begin
  if not Assigned(Context) then
    exit;
  cairo_new_path(GtkCr(Self));
  GtkRoundRectPath(GtkCr(Self), ARect, ARadius);
  cairo_clip(GtkCr(Self));
end;

procedure TTopazUIElementCanvas.ClipPath;
begin
  if not Assigned(Context) then
    exit;
  GtkReplayPath(GtkCr(Self), Path);
  cairo_clip(GtkCr(Self));
end;

procedure TTopazUIElementCanvas.ClipMask(AImage: Pointer; const ARect: TTopazUIRect);
begin
  ClipRect(ARect);
end;

procedure TTopazUIElementCanvas.FillRect(const ARect: TTopazUIRect;
  const ABrush: TTopazUIElementShapeBrush);
begin
  GtkFillShape(Self, gskRound, ARect, 0, ABrush);
end;

procedure TTopazUIElementCanvas.StrokeRect(const ARect: TTopazUIRect; AColor: TTopazUIColor;
  AWidth: Double);
begin
  GtkStrokeShape(Self, gskRound, ARect, 0, AColor, AWidth);
end;

procedure TTopazUIElementCanvas.FillRoundRect(const ARect: TTopazUIRect; ARadius: Double;
  const ABrush: TTopazUIElementShapeBrush);
begin
  GtkFillShape(Self, gskRound, ARect, ARadius, ABrush);
end;

procedure TTopazUIElementCanvas.StrokeRoundRect(const ARect: TTopazUIRect; ARadius: Double;
  AColor: TTopazUIColor; AWidth: Double);
begin
  GtkStrokeShape(Self, gskRound, ARect, ARadius, AColor, AWidth);
end;

procedure TTopazUIElementCanvas.FillEllipse(const ARect: TTopazUIRect;
  const ABrush: TTopazUIElementShapeBrush);
begin
  GtkFillShape(Self, gskEllipse, ARect, 0, ABrush);
end;

procedure TTopazUIElementCanvas.StrokeEllipse(const ARect: TTopazUIRect; AColor: TTopazUIColor;
  AWidth: Double);
begin
  GtkStrokeShape(Self, gskEllipse, ARect, 0, AColor, AWidth);
end;

procedure TTopazUIElementCanvas.DrawLine(AX1, AY1, AX2, AY2: Double; AColor: TTopazUIColor;
  AWidth: Double);
begin
  if not Assigned(Context) then
    exit;
  cairo_new_path(GtkCr(Self));
  cairo_move_to(GtkCr(Self), AX1, AY1);
  cairo_line_to(GtkCr(Self), AX2, AY2);
  GtkSource(Self, AColor);
  cairo_set_line_width(GtkCr(Self), AWidth);
  cairo_stroke(GtkCr(Self));
end;

procedure TTopazUIElementCanvas.FillPath(const ABrush: TTopazUIElementShapeBrush);
begin
  GtkFillShape(Self, gskPath, CanvasPathExtent(Path), 0, ABrush);
end;

procedure TTopazUIElementCanvas.StrokePath(AColor: TTopazUIColor; AWidth: Double);
begin
  GtkStrokeShape(Self, gskPath, TTopazUIRect.Empty, 0, AColor, AWidth);
end;

function GtkEscape(const AText: UnicodeString): UnicodeString;
var
  I: SizeInt;
begin
  Result := AText;
  for I := Length(Result) downto 1 do
    if (Result[I] < ' ') and not (Result[I] in [#9, #10, #13]) then
      Result[I] := ' ';
  Result := UnicodeStringReplace(Result, '&', '&amp;', [rfReplaceAll]);
  Result := UnicodeStringReplace(Result, '<', '&lt;', [rfReplaceAll]);
  Result := UnicodeStringReplace(Result, '>', '&gt;', [rfReplaceAll]);
end;

function GtkColorAttribute(AColor: TTopazUIColor): UnicodeString;
begin
  if AColor and $FF = 0 then
    AColor := AColor or 1;
  Result := '#' + UnicodeString(IntToHex(Int64(AColor), 8));
end;

function GtkFontFamily(const AName: UnicodeString): UnicodeString;
begin
  case LowerCase(AName) of
    '', 'default':
      Result := 'Sans';
    'consolas', 'menlo', 'monaco', 'courier', 'courier new', 'cascadia code', 'cascadia mono',
    'lucida console', 'sf mono':
      Result := 'Monospace';
    else
      Result := AName;
  end;
end;

function GtkMarkup(constref ABlock: TTopazUIElementTextBlock): UnicodeString;
var
  I, J, At: SizeInt;
  Attr: UnicodeString;
  Size: Double;

  function Chosen(AOffset: SizeInt): Boolean;
  var
    K: SizeInt;
  begin
    for K := 0 to High(ABlock.Selection.Positions) do
      if (AOffset >= ABlock.Selection.Positions[K].From) and
        (AOffset < ABlock.Selection.Positions[K].&To) then
          exit(True);
    Result := False;
  end;

  function Body(const AText: UnicodeString): UnicodeString;
  var
    From, Upto: SizeInt;
    Inside: Boolean;
  begin
    if Length(ABlock.Selection.Positions) = 0 then
      exit(GtkEscape(AText));
    Result := '';
    From := 1;
    while From <= Length(AText) do begin
      Inside := Chosen(At + From - 1);
      Upto := From + 1;
      while (Upto <= Length(AText)) and (Chosen(At + Upto - 1) = Inside) do
        Inc(Upto);
      if Inside then
        Result += '<span foreground="' + GtkColorAttribute(ABlock.Selection.ForegroundColor) + '">' +
          GtkEscape(Copy(AText, From, Upto - From)) + '</span>'
      else
        Result += GtkEscape(Copy(AText, From, Upto - From));
      From := Upto;
    end;
  end;

begin
  Result := '';
  At := 0;
  for I := 0 to High(ABlock.Parts) do
    with ABlock.Parts[I] do begin
      if not Visible then
        continue;
      Size := Font.Size;
      if IsNan(Size) or IsInfinite(Size) or (Size <= 0) or (Size > 1000) then
        Size := 12;
      Attr := ' font_family="' + GtkEscape(GtkFontFamily(Font.Name)) + '"' +
        ' size="' + UnicodeString(IntToStr(Round(Size * 1024 * 0.75))) + '"' +
        ' weight="' + UnicodeString(IntToStr(EnsureRange(Integer(Font.Weight), 100, 1000))) + '"' +
        ' foreground="' + GtkColorAttribute(Color) + '"';
      case Font.Style of
        fsItalic: Attr += ' style="italic"';
        fsOblique: Attr += ' style="oblique"';
        else;
      end;
      if fvSmallCaps in Font.Variants then
        Attr += ' variant="smallcaps"';
      if LetterSpacing <> 0 then
        Attr += ' letter_spacing="' + UnicodeString(IntToStr(Round(LetterSpacing * 1024))) + '"';
      for J := 0 to High(Decoration) do
        if (Decoration[J].Offset < 0) and (Decoration[J].Offset > -Size * 0.6) then
          Attr += ' strikethrough="true" strikethrough_color="' +
            Copy(GtkColorAttribute(Decoration[J].Color), 1, 7) + '"'
        else if Decoration[J].Offset < 0 then
          Attr += ' overline="single"'
        else if Decoration[J].Style = tdsDouble then
          Attr += ' underline="double"'
        else if Decoration[J].Style = tdsWavy then
          Attr += ' underline="error"'
        else
          Attr += ' underline="single"';
      Result += '<span' + Attr + '>' + Body(Content) + '</span>';
      Inc(At, Length(Content));
    end;
end;

procedure GtkSelectionBackgrounds(const ACanvas: TTopazUIElementCanvas; ACr: PCairo;
  ALayout: Pointer; constref ABlock: TTopazUIElementTextBlock; ALead: Double);
var
  I, At, Upto, Offset: SizeInt;
  Text: UnicodeString;
  Pos: array[0..3] of cint;
  Row: TTopazUIRect;
  Left, Right, Top, Height, RowTop: Double;
  Open: Boolean;
  Bytes: cint;

  procedure Fill(const ARect: TTopazUIRect; AColor: TTopazUIColor);
  begin
    cairo_new_path(ACr);
    GtkRoundRectPath(ACr, ARect, ABlock.Selection.Rounding);
    GtkSource(ACanvas, AColor);
    cairo_fill(ACr);
  end;

  procedure Flush;
  begin
    if not Open then
      exit;
    Open := False;
    Row := TTopazUIRect.Create(Round(Left), Round(Top + ABlock.Selection.Inset), Round(Right),
      Round(Top + Height - ABlock.Selection.Inset));
    if ABlock.Selection.Inset > 0 then begin
      Row.Left := Round((Row.Left + Row.Right - Row.Height) / 2);
      Row.Right := Row.Left + Row.Height;
    end;
    if ABlock.Selection.BorderColor <> 0 then begin
      Fill(TTopazUIRect.Create(Row.Left + 1, Row.Top + 1, Row.Right - 1, Row.Bottom),
        ABlock.Selection.BorderColor);
      Fill(TTopazUIRect.Create(Row.Left + 2, Row.Top + 2, Row.Right - 2, Row.Bottom - 2),
        ABlock.Selection.BackgroundColor);
    end else
      Fill(Row, ABlock.Selection.BackgroundColor);
  end;

begin
  if Length(ABlock.Selection.Positions) = 0 then
    exit;
  Text := '';
  for I := 0 to High(ABlock.Parts) do
    if ABlock.Parts[I].Visible then
      Text += ABlock.Parts[I].Content;
  for I := 0 to High(ABlock.Selection.Positions) do begin
    At := Math.Max(0, ABlock.Selection.Positions[I].From);
    Upto := Math.Min(Length(Text), ABlock.Selection.Positions[I].&To);
    Open := False;
    if At >= Upto then
      continue;
    Bytes := Length(UTF8Encode(Copy(Text, 1, At)));
    for Offset := At to Upto - 1 do begin
      if (Ord(Text[Offset + 1]) >= $DC00) and (Ord(Text[Offset + 1]) <= $DFFF) then
        continue;
      if (Ord(Text[Offset + 1]) >= $D800) and (Ord(Text[Offset + 1]) <= $DBFF) then begin
        pango_layout_index_to_pos(ALayout, Bytes, @Pos[0]);
        Inc(Bytes, 4);
      end else begin
        pango_layout_index_to_pos(ALayout, Bytes, @Pos[0]);
        Inc(Bytes, Length(UTF8Encode(Copy(Text, Offset + 1, 1))));
      end;
      if Text[Offset + 1] = #10 then
        continue;
      RowTop := Pos[1] / 1024 - ALead;
      if Open and (Abs(RowTop - Top) > 0.5) then
        Flush;
      if not Open then begin
        Open := True;
        Top := RowTop;
        Left := Pos[0] / 1024;
        Right := Left;
        if ABlock.Parts[0].LineHeight > 0 then
          Height := ABlock.Parts[0].LineHeight
        else
          Height := Pos[3] / 1024;
      end;
      Left := Math.Min(Left, Math.Min(Pos[0], Pos[0] + Pos[2]) / 1024);
      Right := Math.Max(Right, Math.Max(Pos[0], Pos[0] + Pos[2]) / 1024);
    end;
    Flush;
  end;
end;

function GtkTextLayout(ACr: PCairo; constref ABlock: TTopazUIElementTextBlock;
  AWidth, AHeight: Double): Pointer;
var
  Markup: UTF8String;
begin
  Result := pango_cairo_create_layout(ACr);
  Markup := UTF8Encode(GtkMarkup(ABlock));
  pango_layout_set_markup(Result, PAnsiChar(Markup), -1);
  if Length(ABlock.Parts) = 0 then
    exit;
  with ABlock.Parts[0] do begin
    if AWidth > 0 then begin
      pango_layout_set_width(Result, Round(AWidth * 1024));
      pango_layout_set_wrap(Result, 2);
      if Wrap = twNone then begin
        if Overflow <> '' then
          pango_layout_set_ellipsize(Result, 3)
        else
          pango_layout_set_width(Result, -1);
      end else if (AHeight > 0) and (Overflow <> '') then begin
        pango_layout_set_height(Result, Round(AHeight * 1024));
        pango_layout_set_ellipsize(Result, 3);
      end;
    end;
    case HorizontalPosition of
      tpEnd: pango_layout_set_alignment(Result, 2);
      tpCenter: pango_layout_set_alignment(Result, 1);
      tpJustify: pango_layout_set_justify(Result, 1);
      else;
    end;
    if Indent <> 0 then
      pango_layout_set_indent(Result, Round(Indent * 1024));
  end;
end;

function GtkLayoutExtent(ALayout: Pointer; constref ABlock: TTopazUIElementTextBlock;
  AWidth: Double; out ALead: Double): TPointF;
var
  W, H, Count: cint;
  LineHeight, Natural: Double;
begin
  W := 0;
  H := 0;
  ALead := 0;
  pango_layout_get_pixel_size(ALayout, @W, @H);
  if Length(ABlock.Parts) = 0 then
    exit(TPointF.Create(W, H));
  if (ABlock.Parts[0].Wrap = twNone) and (ABlock.Parts[0].Overflow = '') and (AWidth > 0) and
    (ABlock.Parts[0].HorizontalPosition in [tpCenter, tpEnd]) then
      pango_layout_set_width(ALayout, Round(Math.Max(AWidth, W) * 1024));
  Result := TPointF.Create(W, H);
  LineHeight := ABlock.Parts[0].LineHeight;
  if LineHeight <= 0 then
    exit;
  Count := Math.Max(1, pango_layout_get_line_count(ALayout));
  Natural := H / Count;
  pango_layout_set_spacing(ALayout, Round((LineHeight - Natural) * 1024));
  ALead := (LineHeight - Natural) / 2;
  Result.Y := Count * LineHeight;
end;

const
  GTK_TEXT_CACHE_BUCKETS = 256;
  GTK_TEXT_CACHE_WAYS = 2;

type

  { TTopazGtkTextEntry }

  TTopazGtkTextEntry = record
    Key: UnicodeString;
    Layout: Pointer;
    Extent: TPointF;
    Lead: Double;
  end;

var
  GtkTextLayouts: array[0..GTK_TEXT_CACHE_BUCKETS * GTK_TEXT_CACHE_WAYS - 1] of TTopazGtkTextEntry;
  GtkNextTextLayout: array[0..GTK_TEXT_CACHE_BUCKETS - 1] of Byte;

function GtkTextKey(constref ABlock: TTopazUIElementTextBlock; AWidth, AHeight: Double): UnicodeString;
begin
  with ABlock.Parts[0] do
    Result := GtkMarkup(ABlock) + #1 + UnicodeString(IntToStr(Round(AWidth * 64))) + #1 +
      UnicodeString(IntToStr(Round(AHeight * 64))) + #1 + UnicodeString(IntToStr(Ord(Wrap))) + #1 +
      Overflow + #1 + UnicodeString(IntToStr(Ord(HorizontalPosition))) + #1 +
      UnicodeString(IntToStr(Round(Indent * 64))) + #1 + UnicodeString(IntToStr(Round(LineHeight * 64)));
end;

function GtkKeyBucket(const AKey: UnicodeString): SizeInt;
var
  Hash: UInt32;
  I: SizeInt;
begin
  Hash := 2166136261;
  for I := 1 to Length(AKey) do
    Hash := UInt32((UInt64(Hash xor Ord(AKey[I])) * 16777619) and $FFFFFFFF);
  Result := Hash mod GTK_TEXT_CACHE_BUCKETS;
end;

function TopazUIMeasureText(constref ABlock: TTopazUIElementTextBlock;
  AMaxWidth: Double): TPointF;
var
  Surface, Layout: Pointer;
  Cr: PCairo;
  Lead: Double;
begin
  LoadGtkLibraries;
  Surface := cairo_image_surface_create(CAIRO_FORMAT_ARGB32, 1, 1);
  Cr := cairo_create(Surface);
  Layout := GtkTextLayout(Cr, ABlock, AMaxWidth, 0);
  Result := GtkLayoutExtent(Layout, ABlock, 0, Lead);
  g_object_unref(Layout);
  cairo_destroy(Cr);
  cairo_surface_destroy(Surface);
end;

procedure TTopazUIElementCanvas.DrawText(constref ABlock: TTopazUIElementTextBlock;
  const ARect: TTopazUIRect);
var
  Cr: PCairo;
  Layout: Pointer;
  Extent: TPointF;
  X, Y, Lead: Double;
  Key: UnicodeString;
  Bucket, Slot, I: SizeInt;
  Cached: Boolean;
begin
  if not Assigned(Context) or (Length(ABlock.Parts) = 0) or (ARect.Width <= 0) then
    exit;
  Cr := GtkCr(Self);
  Key := GtkTextKey(ABlock, ARect.Width, ARect.Height);
  Cached := Length(Key) <= 4096;
  Layout := nil;
  if Cached then begin
    Bucket := GtkKeyBucket(Key);
    for I := Bucket * GTK_TEXT_CACHE_WAYS to (Bucket + 1) * GTK_TEXT_CACHE_WAYS - 1 do
      if Assigned(GtkTextLayouts[I].Layout) and (GtkTextLayouts[I].Key = Key) then begin
        Layout := GtkTextLayouts[I].Layout;
        Extent := GtkTextLayouts[I].Extent;
        Lead := GtkTextLayouts[I].Lead;
        pango_cairo_update_layout(Cr, Layout);
        break;
      end;
  end;
  if not Assigned(Layout) then begin
    Layout := GtkTextLayout(Cr, ABlock, ARect.Width, ARect.Height);
    Extent := GtkLayoutExtent(Layout, ABlock, ARect.Width, Lead);
    if Cached then begin
      Slot := Bucket * GTK_TEXT_CACHE_WAYS + GtkNextTextLayout[Bucket];
      if Assigned(GtkTextLayouts[Slot].Layout) then
        g_object_unref(GtkTextLayouts[Slot].Layout);
      GtkTextLayouts[Slot].Key := Key;
      GtkTextLayouts[Slot].Layout := Layout;
      GtkTextLayouts[Slot].Extent := Extent;
      GtkTextLayouts[Slot].Lead := Lead;
      GtkNextTextLayout[Bucket] := (GtkNextTextLayout[Bucket] + 1) mod GTK_TEXT_CACHE_WAYS;
    end;
  end;
  X := ARect.Left + ABlock.Parts[0].Offset.X;
  Y := ARect.Top + ABlock.Parts[0].Offset.Y;
  case ABlock.Parts[0].VerticalPosition of
    tpCenter: Y += (ARect.Height - Extent.Y) / 2;
    tpEnd: Y += ARect.Height - Extent.Y;
    else;
  end;
  Y += Lead;
  cairo_save(Cr);
  if PTopazGtkContext(Context)^.State.Opacity < 1 then
    cairo_push_group(Cr);
  cairo_translate(Cr, X, Y);
  if ABlock.Parts[0].Angle <> 0 then
    cairo_rotate(Cr, DegToRad(ABlock.Parts[0].Angle));
  cairo_new_path(Cr);
  cairo_move_to(Cr, 0, 0);
  GtkSelectionBackgrounds(Self, Cr, Layout, ABlock, Lead);
  cairo_new_path(Cr);
  cairo_move_to(Cr, 0, 0);
  cairo_set_source_rgba(Cr, 0, 0, 0, 1);
  if ABlock.Parts[0].Outline.Size > 0 then begin
    pango_cairo_layout_path(Cr, Layout);
    cairo_set_line_width(Cr, ABlock.Parts[0].Outline.Size * 2);
    cairo_set_source_rgba(Cr, (ABlock.Parts[0].Outline.Color shr 24) / 255,
      ((ABlock.Parts[0].Outline.Color shr 16) and $FF) / 255,
      ((ABlock.Parts[0].Outline.Color shr 8) and $FF) / 255,
      (ABlock.Parts[0].Outline.Color and $FF) / 255);
    cairo_stroke(Cr);
    cairo_move_to(Cr, 0, 0);
  end;
  pango_cairo_show_layout(Cr, Layout);
  if PTopazGtkContext(Context)^.State.Opacity < 1 then begin
    cairo_pop_group_to_source(Cr);
    cairo_paint_with_alpha(Cr, PTopazGtkContext(Context)^.State.Opacity);
  end;
  cairo_restore(Cr);
  if not Cached then
    g_object_unref(Layout);
end;

function GtkNewImage(AWidth, AHeight: Integer): PTopazGtkImage;
begin
  LoadGtkLibraries;
  New(Result);
  Result^.Surface := cairo_image_surface_create(CAIRO_FORMAT_ARGB32,
    Math.Max(1, AWidth), Math.Max(1, AHeight));
  if cairo_surface_status(Result^.Surface) <> 0 then begin
    cairo_surface_destroy(Result^.Surface);
    Dispose(Result);
    raise EOutOfMemory.Create(TopazMessage(tmCannotCreateTheGraphicCanvas));
  end;
  GtkBeginCanvas(Result^.Context, cairo_create(Result^.Surface), nil, Result^.Canvas);
  Result^.Canvas.Width := Math.Max(1, AWidth);
  Result^.Canvas.Height := Math.Max(1, AHeight);
end;

function GtkImageFromPixbuf(APixbuf: Pointer): Pointer;
var
  Image: PTopazGtkImage;
begin
  Image := GtkNewImage(gdk_pixbuf_get_width(APixbuf), gdk_pixbuf_get_height(APixbuf));
  gdk_cairo_set_source_pixbuf(Image^.Context.Cr, APixbuf, 0, 0);
  cairo_paint(Image^.Context.Cr);
  Result := Image;
end;

function TopazUICreateImage(AWidth, AHeight: Integer): Pointer;
begin
  Result := GtkNewImage(AWidth, AHeight);
end;

function TopazUILoadImage(const AFileName: UnicodeString): Pointer;
var
  Pixbuf: Pointer;
begin
  if LowerCase(ExtractFileExt(AFileName)) = '.svg' then
    exit(TopazUILoadSvg(AFileName));
  LoadGtkLibraries;
  Pixbuf := gdk_pixbuf_new_from_file(PAnsiChar(GtkText(AFileName)), nil);
  if Pixbuf = nil then
    raise EInvalidOperation.Create(
        TopazMessage(tmCannotLoadTheImage, [UTF8Encode(AFileName)]));
  try
    Result := GtkImageFromPixbuf(Pixbuf);
  finally
    g_object_unref(Pixbuf);
  end;
end;

function TopazUILoadImageBytes(const ABytes: TBytes): Pointer;
var
  Loader, Pixbuf: Pointer;
  Ok: Boolean;
begin
  LoadGtkLibraries;
  if Length(ABytes) = 0 then
    raise EInvalidOperation.Create(TopazMessage(tmCannotDecodeAnEmptyImage));
  Loader := gdk_pixbuf_loader_new();
  try
    Ok := gdk_pixbuf_loader_write(Loader, @ABytes[0], Length(ABytes), nil) <> 0;
    Ok := (gdk_pixbuf_loader_close(Loader, nil) <> 0) and Ok;
    Pixbuf := gdk_pixbuf_loader_get_pixbuf(Loader);
    if not Ok or (Pixbuf = nil) then
      raise EInvalidOperation.Create(TopazMessage(tmCannotDecodeTheImageData));
    Result := GtkImageFromPixbuf(Pixbuf);
  finally
    g_object_unref(Loader);
  end;
end;

function TopazUIImageCanvas(AImage: Pointer): PTopazUIElementCanvas;
begin
  if AImage = nil then
    exit(nil);
  Result := @PTopazGtkImage(AImage)^.Canvas;
  Result^.Active := True;
end;

function TopazUIUpdateVideoImage(var AHandle: Pointer; APlayer: TTopazMediaPlayer): Boolean;
var
  Image: PTopazGtkImage;
  W, H: Integer;
begin
  Result := False;
  W := APlayer.VideoWidth;
  H := APlayer.VideoHeight;
  if (W <= 0) or (H <= 0) then
    exit;
  Image := AHandle;
  if not Assigned(Image) or (cairo_image_surface_get_width(Image^.Surface) <> W) or
    (cairo_image_surface_get_height(Image^.Surface) <> H) then
    Image := TopazUICreateImage(W, H);
  cairo_surface_flush(Image^.Surface);
  Result := APlayer.CopyFrame(cairo_image_surface_get_data(Image^.Surface),
    cairo_image_surface_get_stride(Image^.Surface), W, H);
  cairo_surface_mark_dirty(Image^.Surface);
  AHandle := Image;
end;

procedure TopazUIImageFlush(AImage: Pointer);
begin
  if Assigned(AImage) then
    cairo_surface_flush(PTopazGtkImage(AImage)^.Surface);
end;

function TopazUIImageSize(AImage: Pointer): TPointF;
begin
  if AImage = nil then
    exit(TPointF.Create(0, 0));
  Result := TPointF.Create(cairo_image_surface_get_width(PTopazGtkImage(AImage)^.Surface),
    cairo_image_surface_get_height(PTopazGtkImage(AImage)^.Surface));
end;

function GtkImagePixbuf(AImage: Pointer): Pointer;
var
  Size: TPointF;
begin
  if AImage = nil then
    exit(nil);
  TopazUIImageFlush(AImage);
  Size := TopazUIImageSize(AImage);
  Result := gdk_pixbuf_get_from_surface(PTopazGtkImage(AImage)^.Surface, 0, 0,
    Round(Size.X), Round(Size.Y));
end;

procedure TopazUISaveImage(AImage: Pointer; const AFileName: UnicodeString);
var
  Pixbuf: Pointer;
  Kind: AnsiString;
begin
  case LowerCase(ExtractFileExt(AnsiString(UTF8Encode(AFileName)))) of
    '.jpg', '.jpeg': Kind := 'jpeg';
    '.bmp': Kind := 'bmp';
    '.tif', '.tiff': Kind := 'tiff';
    '.png', '': Kind := 'png';
    else
      raise EInvalidOperation.Create(
          TopazMessage(tmUnsupportedImageFormat, [UTF8Encode(AFileName)]));
  end;
  Pixbuf := GtkImagePixbuf(AImage);
  if Pixbuf = nil then
    raise EInvalidOperation.Create(TopazMessage(tmThereIsNoImageToSave));
  try
    if gdk_pixbuf_save(Pixbuf, PAnsiChar(GtkText(AFileName)), PAnsiChar(Kind), nil, nil) = 0 then
      raise EInOutError.Create(TopazMessage(tmCannotSaveTheImage, [UTF8Encode(AFileName)]));
  finally
    g_object_unref(Pixbuf);
  end;
end;

procedure TopazUIFreeImage(AImage: Pointer);
var
  Image: PTopazGtkImage;
begin
  Image := PTopazGtkImage(AImage);
  if Image = nil then
    exit;
  cairo_destroy(Image^.Context.Cr);
  cairo_surface_destroy(Image^.Surface);
  Dispose(Image);
end;

procedure TTopazUIElementCanvas.DrawImage(AImage: Pointer; const ARect: TTopazUIRect;
  AOpacity: Double);
var
  Size: TPointF;
begin
  if not Assigned(Context) or not Assigned(AImage) or (ARect.Width <= 0) or
    (ARect.Height <= 0) then
      exit;
  TopazUIImageFlush(AImage);
  Size := TopazUIImageSize(AImage);
  cairo_save(GtkCr(Self));
  cairo_translate(GtkCr(Self), ARect.Left, ARect.Top);
  cairo_scale(GtkCr(Self), ARect.Width / Size.X, ARect.Height / Size.Y);
  cairo_set_source_surface(GtkCr(Self), PTopazGtkImage(AImage)^.Surface, 0, 0);
  cairo_paint_with_alpha(GtkCr(Self), AOpacity * PTopazGtkContext(Context)^.State.Opacity);
  cairo_restore(GtkCr(Self));
end;
