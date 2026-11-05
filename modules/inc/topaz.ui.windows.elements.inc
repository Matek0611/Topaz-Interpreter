{ Win32: Direct2D canvas, text, images, native controls and input routing for UI elements }

const
  TPZ_ELEMENT_PROP: PWideChar = 'TopazUIElement';
  TPZ_TBM_GETPOS = WM_USER;
  TPZ_TBM_SETPOS = WM_USER + 5;
  TPZ_TBM_SETRANGE = WM_USER + 6;
  TPZ_PBM_SETPOS = WM_USER + 2;
  TPZ_PBM_SETRANGE32 = WM_USER + 6;
  TPZ_PBM_GETPOS = WM_USER + 8;
  TPZ_EM_SETCUEBANNER = $1501;
  TPZ_BN_SETFOCUS = 6;
  TPZ_EN_SETFOCUS = $100;
  TPZ_CBN_SETFOCUS = 3;
  TPZ_SLIDER_STEPS = 1000;
  TPZ_COMBO_DROP_HEIGHT = 200;
  TPZ_CLEARTYPE_QUALITY = 5;
  TPZ_SHAPE_RECT = 0;
  TPZ_SHAPE_ROUND = 1;
  TPZ_SHAPE_ELLIPSE = 2;
  TPZ_CLSID_WICImagingFactory: TGUID = '{CACAF262-9370-4615-A13B-9F5539DA4C0A}';
  TPZ_GUID_WICPixelFormat32bppPBGRA: TGUID = '{6fddc324-4e03-4bfe-b185-3d77768dc910}';

type

  TTopazWin32CanvasPush = record
    Layer: ID2D1Layer;
    IsLayer: Boolean;
  end;

  TTopazWin32CanvasFrame = record
    Transform: TD2D1_MATRIX_3X2_F;
    StackLength: SizeInt;
    ShadowOn: Boolean;
    ShadowColor: TTopazUIColor;
    ShadowBlur, ShadowX, ShadowY: Double;
  end;

  PTopazWin32CanvasState = ^TTopazWin32CanvasState;

  TTopazWin32CanvasState = record
    Target: ID2D1RenderTarget;
    Transform: TD2D1_MATRIX_3X2_F;
    Stack: array of TTopazWin32CanvasPush;
    Frames: array of TTopazWin32CanvasFrame;
    ShadowOn: Boolean;
    ShadowColor: TTopazUIColor;
    ShadowBlur, ShadowX, ShadowY: Double;
  end;

  PTopazWin32Image = ^TTopazWin32Image;

  TTopazWin32Image = record
    Bitmap: ID2D1Bitmap;
    Width, Height: Single;
  end;

  PTopazWin32ElementData = ^TTopazWin32ElementData;

  TTopazWin32ElementData = record
    Font: HFONT;
    FontHeight: LongInt;
    FontName: UnicodeString;
    Updating: Boolean;
    BoundsValid: Boolean;
    Bounds: TRect;
    Placeholder: UnicodeString;
    RangeValid: Boolean;
    RangeMin, RangeMax: LongInt;
  end;

  TTopazWin32TextMeasurement = record
    Content, FontName: UnicodeString;
    FontSize, MaxWidth: Single;
    Wrapping: TDWRITE_WORD_WRAPPING;
    Size: TPointF;
  end;

var
  Win32WICFactory: IWICImagingFactory = nil;
  Win32CtlBrush: HBRUSH = 0;
  Win32CtlBrushColor: TCOLORREF = TCOLORREF($FFFFFFFF);
  Win32TextMeasurements: array[0..127] of TTopazWin32TextMeasurement;
  Win32TextMeasurementCount: SizeInt = 0;
  Win32NextTextMeasurement: SizeInt = 0;

{ Canvas }

function CanvasState(const ACanvas: TTopazUIElementCanvas): PTopazWin32CanvasState; inline;
begin
  Result := PTopazWin32CanvasState(ACanvas.Context);
end;

function D2DRect(const ARect: TTopazUIRect): TD2D1_RECT_F;
begin
  Result := TD2D1_RECT_F.Create(ARect.Left, ARect.Top, ARect.Right, ARect.Bottom);
end;

function D2DRoundRect(const ARect: TTopazUIRect; ARadius: Double): TD2D1_ROUNDED_RECT;
var
  R: Double;
begin
  R := Math.Max(0, Math.Min(ARadius, Math.Min(ARect.Width, ARect.Height) / 2));
  Result.rect := D2DRect(ARect);
  Result.radiusX := R;
  Result.radiusY := R;
end;

function D2DEllipse(const ARect: TTopazUIRect): TD2D1_ELLIPSE;
begin
  Result.point := Point2F((ARect.Left + ARect.Right) / 2, (ARect.Top + ARect.Bottom) / 2);
  Result.radiusX := ARect.Width / 2;
  Result.radiusY := ARect.Height / 2;
end;

function Win32SolidBrush(AState: PTopazWin32CanvasState; AColor: TTopazUIColor): ID2D1Brush;
var
  Solid: ID2D1SolidColorBrush;
begin
  Solid := nil;
  AState^.Target.CreateSolidColorBrush(TopazColorToD2DColor(AColor), nil, Solid);
  Result := Solid;
end;

function Win32MakeBrush(AState: PTopazWin32CanvasState; const ABrush: TTopazUIElementShapeBrush;
  const ABounds: TTopazUIRect): ID2D1Brush;
var
  Stops: array[0..15] of TD2D1_GRADIENT_STOP;
  Coll: ID2D1GradientStopCollection;
  Lin: ID2D1LinearGradientBrush;
  Rad: ID2D1RadialGradientBrush;
  LinProps: TD2D1_LINEAR_GRADIENT_BRUSH_PROPERTIES;
  RadProps: TD2D1_RADIAL_GRADIENT_BRUSH_PROPERTIES;
  I, N: Integer;
  CX, CY, Len, Ang: Double;
begin
  Result := nil;

  case ABrush.Kind of
    bkSolid:
      Result := Win32SolidBrush(AState, ABrush.Color);

    bkGradient: begin
      N := ABrush.StopCount;

      if N < 1 then
        exit;

      if N = 1 then
        exit(Win32SolidBrush(AState, ABrush.Gradient[0].Color));

      if N > 16 then
        N := 16;

      for I := 0 to N - 1 do begin
        Stops[I].position := ABrush.Gradient[I].Position;
        Stops[I].color := TopazColorToD2DColor(ABrush.Gradient[I].Color);
      end;

      Coll := nil;

      if Failed(AState^.Target.CreateGradientStopCollection(PD2D1_GRADIENT_STOP(@Stops[0]), N,
        D2D1_GAMMA_2_2, D2D1_EXTEND_MODE_CLAMP, Coll)) then
          exit;

      CX := (ABounds.Left + ABounds.Right) / 2;
      CY := (ABounds.Top + ABounds.Bottom) / 2;

      if ABrush.Radial then begin
        RadProps.center := Point2F(CX, CY);
        RadProps.gradientOriginOffset := Point2F(0, 0);
        RadProps.radiusX := Math.Max(ABounds.Width, ABounds.Height) / 2;
        RadProps.radiusY := RadProps.radiusX;
        Rad := nil;
        AState^.Target.CreateRadialGradientBrush(PD2D1_RADIAL_GRADIENT_BRUSH_PROPERTIES(@RadProps), nil, Coll, Rad);
        Result := Rad;
      end else begin
        Ang := DegToRad(ABrush.Angle);
        Len := (Abs(ABounds.Width * Sin(Ang)) + Abs(ABounds.Height * Cos(Ang))) / 2;
        LinProps.startPoint := Point2F(CX - Sin(Ang) * Len, CY + Cos(Ang) * Len);
        LinProps.endPoint := Point2F(CX + Sin(Ang) * Len, CY - Cos(Ang) * Len);
        Lin := nil;
        AState^.Target.CreateLinearGradientBrush(PD2D1_LINEAR_GRADIENT_BRUSH_PROPERTIES(@LinProps), nil, Coll, Lin);
        Result := Lin;
      end;
    end;
  end;
end;

procedure Win32ApplyLocal(AState: PTopazWin32CanvasState; const ALocal: TD2D1_MATRIX_3X2_F);
var
  M: TD2D1_MATRIX_3X2_F;
begin
  M.SetProduct(ALocal, AState^.Transform);
  AState^.Transform := M;
  AState^.Target.SetTransform(M);
end;

function Win32IsRotated(AState: PTopazWin32CanvasState): Boolean;
begin
  Result := (Abs(AState^.Transform._12) > 0.0001) or (Abs(AState^.Transform._21) > 0.0001);
end;

procedure Win32PushLayer(AState: PTopazWin32CanvasState; AGeometry: ID2D1Geometry; AOpacity: Double);
var
  Params: TD2D1_LAYER_PARAMETERS;
  Layer: ID2D1Layer;
  Push: TTopazWin32CanvasPush;
begin
  Layer := nil;
  AState^.Target.CreateLayer(nil, Layer);

  Params.contentBounds := TD2D1_RECT_F.Create(-MaxSingle, -MaxSingle, MaxSingle, MaxSingle);
  Params.geometricMask := AGeometry;
  Params.maskAntialiasMode := D2D1_ANTIALIAS_MODE_PER_PRIMITIVE;
  Params.maskTransform.Identity;

  if Assigned(AGeometry) then
    Params.maskTransform := AState^.Transform;

  Params.opacity := AOpacity;
  Params.opacityBrush := nil;
  Params.layerOptions := D2D1_LAYER_OPTIONS_NONE;

  AState^.Target.PushLayer(PD2D1_LAYER_PARAMETERS(@Params), Layer);

  Push.Layer := Layer;
  Push.IsLayer := True;
  Insert(Push, AState^.Stack, Length(AState^.Stack));
end;

procedure Win32PopTo(AState: PTopazWin32CanvasState; ALength: SizeInt);
var
  Last: SizeInt;
begin
  while Length(AState^.Stack) > ALength do begin
    Last := High(AState^.Stack);

    if AState^.Stack[Last].IsLayer then
      AState^.Target.PopLayer
    else
      AState^.Target.PopAxisAlignedClip;

    AState^.Stack[Last].Layer := nil;
    SetLength(AState^.Stack, Last);
  end;
end;

procedure TTopazUIElementCanvas.Save;
var
  St: PTopazWin32CanvasState;
  F: TTopazWin32CanvasFrame;
begin
  St := CanvasState(Self);
  F.Transform := St^.Transform;
  F.StackLength := Length(St^.Stack);
  F.ShadowOn := St^.ShadowOn;
  F.ShadowColor := St^.ShadowColor;
  F.ShadowBlur := St^.ShadowBlur;
  F.ShadowX := St^.ShadowX;
  F.ShadowY := St^.ShadowY;
  Insert(F, St^.Frames, Length(St^.Frames));
end;

procedure TTopazUIElementCanvas.Restore;
var
  St: PTopazWin32CanvasState;
  F: TTopazWin32CanvasFrame;
begin
  St := CanvasState(Self);

  if Length(St^.Frames) = 0 then
    exit;

  F := St^.Frames[High(St^.Frames)];
  SetLength(St^.Frames, Length(St^.Frames) - 1);
  Win32PopTo(St, F.StackLength);
  St^.Transform := F.Transform;
  St^.Target.SetTransform(St^.Transform);
  St^.ShadowOn := F.ShadowOn;
  St^.ShadowColor := F.ShadowColor;
  St^.ShadowBlur := F.ShadowBlur;
  St^.ShadowX := F.ShadowX;
  St^.ShadowY := F.ShadowY;
end;

procedure TTopazUIElementCanvas.Translate(AX, AY: Double);
var
  M: TD2D1_MATRIX_3X2_F;
begin
  M.Translation(AX, AY);
  Win32ApplyLocal(CanvasState(Self), M);
end;

procedure TTopazUIElementCanvas.ScaleBy(ASX, ASY: Double);
var
  M: TD2D1_MATRIX_3X2_F;
begin
  M.Scale(ASX, ASY);
  Win32ApplyLocal(CanvasState(Self), M);
end;

procedure TTopazUIElementCanvas.Rotate(ARadians: Double);
var
  M: TD2D1_MATRIX_3X2_F;
begin
  M.Rotation(RadToDeg(ARadians));
  Win32ApplyLocal(CanvasState(Self), M);
end;

procedure TTopazUIElementCanvas.SetOpacity(AOpacity: Double);
begin
  Win32PushLayer(CanvasState(Self), nil, Math.Max(0, Math.Min(1, AOpacity)));
end;

procedure TTopazUIElementCanvas.SetShadow(AColor: TTopazUIColor; ABlur, AOffsetX,
  AOffsetY: Double);
var
  St: PTopazWin32CanvasState;
begin
  St := CanvasState(Self);
  St^.ShadowOn := True;
  St^.ShadowColor := AColor;
  St^.ShadowBlur := Math.Max(0, ABlur);
  St^.ShadowX := AOffsetX;
  St^.ShadowY := AOffsetY;
end;

procedure TTopazUIElementCanvas.ClearShadow;
begin
  CanvasState(Self)^.ShadowOn := False;
end;

procedure Win32ShapeGeometry(AKind: Integer; const ARect: TTopazUIRect; ARadius: Double;
  out AGeometry: ID2D1Geometry);
var
  Rect: ID2D1RectangleGeometry;
  Round: ID2D1RoundedRectangleGeometry;
  Ellipse: ID2D1EllipseGeometry;
  R: TD2D1_RECT_F;
  RR: TD2D1_ROUNDED_RECT;
  E: TD2D1_ELLIPSE;
begin
  AGeometry := nil;

  case AKind of
    TPZ_SHAPE_ELLIPSE: begin
      E := D2DEllipse(ARect);
      Ellipse := nil;
      GlobalD2DFactory.CreateEllipseGeometry(PD2D1_ELLIPSE(@E), Ellipse);
      AGeometry := Ellipse;
    end;
    TPZ_SHAPE_ROUND: begin
      RR := D2DRoundRect(ARect, ARadius);
      Round := nil;
      GlobalD2DFactory.CreateRoundedRectangleGeometry(PD2D1_ROUNDED_RECT(@RR), Round);
      AGeometry := Round;
    end;
  else
    R := D2DRect(ARect);
    Rect := nil;
    GlobalD2DFactory.CreateRectangleGeometry(PD2D1_RECT_F(@R), Rect);
    AGeometry := Rect;
  end;
end;

procedure Win32PushClip(AState: PTopazWin32CanvasState; AKind: Integer; const ARect: TTopazUIRect;
  ARadius: Double);
var
  Geo: ID2D1Geometry;
  Push: TTopazWin32CanvasPush;
begin
  if (AKind = TPZ_SHAPE_RECT) and not Win32IsRotated(AState) then begin
    AState^.Target.PushAxisAlignedClip(D2DRect(ARect), D2D1_ANTIALIAS_MODE_PER_PRIMITIVE);
    Push.Layer := nil;
    Push.IsLayer := False;
    Insert(Push, AState^.Stack, Length(AState^.Stack));
    exit;
  end;

  Win32ShapeGeometry(AKind, ARect, ARadius, Geo);
  Win32PushLayer(AState, Geo, 1);
end;

procedure Win32DrawShape(AState: PTopazWin32CanvasState; AKind: Integer; const ARect: TTopazUIRect;
  ARadius: Double; ABrush: ID2D1Brush; AWidth: Double; AFill: Boolean);
var
  RR: TD2D1_ROUNDED_RECT;
  E: TD2D1_ELLIPSE;
begin
  case AKind of
    TPZ_SHAPE_ELLIPSE: begin
      E := D2DEllipse(ARect);

      if AFill then
        AState^.Target.FillEllipse(E, ABrush)
      else
        AState^.Target.DrawEllipse(E, ABrush, AWidth);
    end;
    TPZ_SHAPE_ROUND: begin
      RR := D2DRoundRect(ARect, ARadius);

      if AFill then
        AState^.Target.FillRoundedRectangle(RR, ABrush)
      else
        AState^.Target.DrawRoundedRectangle(RR, ABrush, AWidth);
    end;
  else
    if AFill then
      AState^.Target.FillRectangle(D2DRect(ARect), ABrush)
    else
      AState^.Target.DrawRectangle(D2DRect(ARect), ABrush, AWidth);
  end;
end;

procedure Win32DrawShadow(AState: PTopazWin32CanvasState; AKind: Integer; const ARect: TTopazUIRect;
  ARadius: Double);
var
  Brush: ID2D1Brush;
  Steps, I: Integer;
  Spread: Double;
  R: TTopazUIRect;
begin
  if not AState^.ShadowOn then
    exit;

  Steps := Math.Max(1, Math.Min(10, Round(AState^.ShadowBlur / 2)));
  Brush := Win32SolidBrush(AState, AState^.ShadowColor);
  Brush.SetOpacity(Math.Min(1, 1.6 / Steps));

  for I := Steps downto 1 do begin
    Spread := AState^.ShadowBlur * I / Steps;
    R := TTopazUIRect.Create(ARect.Left - Spread + AState^.ShadowX, ARect.Top - Spread + AState^.ShadowY,
      ARect.Right + Spread + AState^.ShadowX, ARect.Bottom + Spread + AState^.ShadowY);

    if (R.Width > 0) and (R.Height > 0) then
      Win32DrawShape(AState, AKind, R, ARadius + Spread, Brush, 0, True);
  end;
end;

procedure TTopazUIElementCanvas.ClipRect(const ARect: TTopazUIRect);
begin
  Win32PushClip(CanvasState(Self), TPZ_SHAPE_RECT, ARect, 0);
end;

procedure TTopazUIElementCanvas.ClipRoundRect(const ARect: TTopazUIRect; ARadius: Double);
begin
  if ARadius <= 0 then
    Win32PushClip(CanvasState(Self), TPZ_SHAPE_RECT, ARect, 0)
  else
    Win32PushClip(CanvasState(Self), TPZ_SHAPE_ROUND, ARect, ARadius);
end;

function Win32PathGeometry(const APath: array of TTopazUICanvasPathCommand;
  out AGeometry: ID2D1PathGeometry): Boolean;
var
  Sink: ID2D1GeometrySink;
  Figure: Boolean;
  I: SizeInt;
  Bez: TD2D1_BEZIER_SEGMENT;
  Quad: TD2D1_QUADRATIC_BEZIER_SEGMENT;
begin
  Result := False;
  AGeometry := nil;

  if Length(APath) = 0 then
    exit;

  if Failed(GlobalD2DFactory.CreatePathGeometry(AGeometry)) or Failed(AGeometry.Open(Sink)) then
    exit;

  Figure := False;

  for I := 0 to High(APath) do
    with APath[I] do
      case Kind of
        cpMove: begin
          if Figure then
            Sink.EndFigure(D2D1_FIGURE_END_OPEN);

          Sink.BeginFigure(Point2F(X1, Y1), D2D1_FIGURE_BEGIN_FILLED);
          Figure := True;
        end;
        cpLine:
          if Figure then
            Sink.AddLine(Point2F(X1, Y1));
        cpQuad:
          if Figure then begin
            Quad.point1 := Point2F(X1, Y1);
            Quad.point2 := Point2F(X2, Y2);
            Sink.AddQuadraticBezier(PD2D1_QUADRATIC_BEZIER_SEGMENT(@Quad));
          end;
        cpCubic:
          if Figure then begin
            Bez.point1 := Point2F(X1, Y1);
            Bez.point2 := Point2F(X2, Y2);
            Bez.point3 := Point2F(X3, Y3);
            Sink.AddBezier(PD2D1_BEZIER_SEGMENT(@Bez));
          end;
        cpClose:
          if Figure then begin
            Sink.EndFigure(D2D1_FIGURE_END_CLOSED);
            Figure := False;
          end;
      end;

  if Figure then
    Sink.EndFigure(D2D1_FIGURE_END_OPEN);

  Result := Succeeded(Sink.Close);
end;

procedure TTopazUIElementCanvas.ClipPath;
var
  Geo: ID2D1PathGeometry;
begin
  if Win32PathGeometry(Path, Geo) then
    Win32PushLayer(CanvasState(Self), Geo, 1);
end;

procedure Win32FillShape(AState: PTopazWin32CanvasState; AKind: Integer; const ARect: TTopazUIRect;
  ARadius: Double; const ABrush: TTopazUIElementShapeBrush);
var
  Brush: ID2D1Brush;
begin
  Win32DrawShadow(AState, AKind, ARect, ARadius);
  Brush := Win32MakeBrush(AState, ABrush, ARect);

  if Assigned(Brush) then
    Win32DrawShape(AState, AKind, ARect, ARadius, Brush, 0, True);
end;

procedure Win32StrokeShape(AState: PTopazWin32CanvasState; AKind: Integer; const ARect: TTopazUIRect;
  ARadius: Double; AColor: TTopazUIColor; AWidth: Double);
begin
  Win32DrawShape(AState, AKind, ARect, ARadius, Win32SolidBrush(AState, AColor), AWidth, False);
end;

procedure TTopazUIElementCanvas.FillRect(const ARect: TTopazUIRect;
  const ABrush: TTopazUIElementShapeBrush);
begin
  Win32FillShape(CanvasState(Self), TPZ_SHAPE_RECT, ARect, 0, ABrush);
end;

procedure TTopazUIElementCanvas.StrokeRect(const ARect: TTopazUIRect; AColor: TTopazUIColor;
  AWidth: Double);
begin
  Win32StrokeShape(CanvasState(Self), TPZ_SHAPE_RECT, ARect, 0, AColor, AWidth);
end;

procedure TTopazUIElementCanvas.FillRoundRect(const ARect: TTopazUIRect; ARadius: Double;
  const ABrush: TTopazUIElementShapeBrush);
begin
  Win32FillShape(CanvasState(Self), TPZ_SHAPE_ROUND, ARect, ARadius, ABrush);
end;

procedure TTopazUIElementCanvas.StrokeRoundRect(const ARect: TTopazUIRect; ARadius: Double;
  AColor: TTopazUIColor; AWidth: Double);
begin
  Win32StrokeShape(CanvasState(Self), TPZ_SHAPE_ROUND, ARect, ARadius, AColor, AWidth);
end;

procedure TTopazUIElementCanvas.FillEllipse(const ARect: TTopazUIRect;
  const ABrush: TTopazUIElementShapeBrush);
begin
  Win32FillShape(CanvasState(Self), TPZ_SHAPE_ELLIPSE, ARect, 0, ABrush);
end;

procedure TTopazUIElementCanvas.StrokeEllipse(const ARect: TTopazUIRect; AColor: TTopazUIColor;
  AWidth: Double);
begin
  Win32StrokeShape(CanvasState(Self), TPZ_SHAPE_ELLIPSE, ARect, 0, AColor, AWidth);
end;

procedure TTopazUIElementCanvas.DrawLine(AX1, AY1, AX2, AY2: Double; AColor: TTopazUIColor;
  AWidth: Double);
var
  St: PTopazWin32CanvasState;
begin
  St := CanvasState(Self);
  St^.Target.DrawLine(Point2F(AX1, AY1), Point2F(AX2, AY2), Win32SolidBrush(St, AColor), AWidth);
end;

procedure TTopazUIElementCanvas.FillPath(const ABrush: TTopazUIElementShapeBrush);
var
  St: PTopazWin32CanvasState;
  Geo: ID2D1PathGeometry;
  Brush: ID2D1Brush;
  Shadow: ID2D1Brush;
  Saved: TD2D1_MATRIX_3X2_F;
  Offset: TD2D1_MATRIX_3X2_F;
  M: TD2D1_MATRIX_3X2_F;
begin
  St := CanvasState(Self);

  if not Win32PathGeometry(Path, Geo) then
    exit;

  if St^.ShadowOn then begin
    Shadow := Win32SolidBrush(St, St^.ShadowColor);
    Saved := St^.Transform;
    Offset.Translation(St^.ShadowX, St^.ShadowY);
    M.SetProduct(Offset, Saved);
    St^.Target.SetTransform(M);
    St^.Target.FillGeometry(Geo, Shadow);
    St^.Target.SetTransform(Saved);
  end;

  Brush := Win32MakeBrush(St, ABrush, CanvasPathBounds(Self));

  if Assigned(Brush) then
    St^.Target.FillGeometry(Geo, Brush);
end;

procedure TTopazUIElementCanvas.StrokePath(AColor: TTopazUIColor; AWidth: Double);
var
  St: PTopazWin32CanvasState;
  Geo: ID2D1PathGeometry;
begin
  St := CanvasState(Self);

  if Win32PathGeometry(Path, Geo) then
    St^.Target.DrawGeometry(Geo, Win32SolidBrush(St, AColor), AWidth);
end;

{ Text }

procedure Win32ClearTextMeasurements;
var
  I: SizeInt;
begin
  for I := 0 to Win32TextMeasurementCount - 1 do
    Win32TextMeasurements[I] := Default(TTopazWin32TextMeasurement);
  Win32TextMeasurementCount := 0;
  Win32NextTextMeasurement := 0;
end;

function Win32TextContent(constref ABlock: TTopazUIElementTextBlock; out APart: Integer): UnicodeString;
var
  I: Integer;
begin
  Result := '';
  APart := -1;

  for I := 0 to High(ABlock.Parts) do
    if ABlock.Parts[I].Visible then begin
      if APart < 0 then
        APart := I;

      Result += ABlock.Parts[I].Content;
    end;
end;

function TopazUIMeasureText(constref ABlock: TTopazUIElementTextBlock;
  AMaxWidth: Double): TPointF;
var
  Content, FontName: UnicodeString;
  Part: Integer;
  I: SizeInt;
  Fmt: IDWriteTextFormat;
  Layout: IDWriteTextLayout;
  Metrics: TDWRITE_TEXT_METRICS;
  W, FontSize: Single;
  Wrapping: TDWRITE_WORD_WRAPPING;
  Cacheable: Boolean;
begin
  Result := TPointF.Create(0, 0);

  if not Assigned(GlobalD2DWriteFactory) then
    exit;

  Content := Win32TextContent(ABlock, Part);

  if (Part < 0) or (Content = '') then
    exit;

  W := AMaxWidth;
  FontSize := Win32FontSize(ABlock.Parts[Part].Font);
  FontName := Win32FontName(ABlock.Parts[Part].Font);
  if W <= 0 then begin
    W := 100000;
    Wrapping := DWRITE_WORD_WRAPPING_NO_WRAP;
  end else
    Wrapping := MapWrapping(ABlock.Parts[Part].Wrap);

  // Bound retained text as well as entry count; compare actual DirectWrite inputs.
  Cacheable := (Length(Content) <= 4096) and
    (Length(FontName) <= 256);
  if Cacheable then
    for I := 0 to Win32TextMeasurementCount - 1 do
      if (Win32TextMeasurements[I].MaxWidth = W) and
        (Win32TextMeasurements[I].FontSize = FontSize) and
        (Win32TextMeasurements[I].Wrapping = Wrapping) and
        (Win32TextMeasurements[I].FontName = FontName) and
        (Win32TextMeasurements[I].Content = Content) then
          exit(Win32TextMeasurements[I].Size);

  Fmt := nil;
  OleCheck(GlobalD2DWriteFactory.CreateTextFormat(PWideChar(FontName), nil,
    DWRITE_FONT_WEIGHT_NORMAL, DWRITE_FONT_STYLE_NORMAL, DWRITE_FONT_STRETCH_NORMAL,
    FontSize, '', Fmt));
  OleCheck(Fmt.SetWordWrapping(Wrapping));

  Layout := nil;
  OleCheck(GlobalD2DWriteFactory.CreateTextLayout(PWideChar(Content), Length(Content), Fmt, W, 100000, Layout));
  OleCheck(Layout.GetMetrics(Metrics));
  Result := TPointF.Create(Ceil(Metrics.widthIncludingTrailingWhitespace), Ceil(Metrics.Height));

  if Cacheable then begin
    Win32TextMeasurements[Win32NextTextMeasurement].Content := Content;
    Win32TextMeasurements[Win32NextTextMeasurement].FontName := FontName;
    Win32TextMeasurements[Win32NextTextMeasurement].FontSize := FontSize;
    Win32TextMeasurements[Win32NextTextMeasurement].MaxWidth := W;
    Win32TextMeasurements[Win32NextTextMeasurement].Wrapping := Wrapping;
    Win32TextMeasurements[Win32NextTextMeasurement].Size := Result;
    Win32TextMeasurementCount := Math.Min(Win32TextMeasurementCount + 1,
      Length(Win32TextMeasurements));
    Win32NextTextMeasurement := (Win32NextTextMeasurement + 1) mod Length(Win32TextMeasurements);
  end;
end;

procedure TTopazUIElementCanvas.DrawText(constref ABlock: TTopazUIElementTextBlock;
  const ARect: TTopazUIRect);
var
  St: PTopazWin32CanvasState;
  Block: TTopazUIElementTextBlock;
  DpiX, DpiY: Single;
  S: Double;
  I: Integer;
  Off: TPointF;
begin
  if (Length(ABlock.Parts) = 0) or (ARect.Width <= 0) or (ARect.Height <= 0) then
    exit;

  St := CanvasState(Self);
  St^.Target.GetDpi(DpiX, DpiY);
  S := DpiX / 96;

  Block := ABlock;
  Block.Parts := Copy(ABlock.Parts);
  Block.Bounds := TTopazUIRect.Create(ARect.Left * S, ARect.Top * S, ARect.Right * S, ARect.Bottom * S);

  for I := 0 to High(Block.Parts) do begin
    Off := Block.Parts[I].Offset;
    Block.Parts[I].Offset := TPointF.Create(Off.X * S, Off.Y * S);
  end;

  Win32DrawTextBlock(Block, St^.Target);
end;

{ Images }

function TopazUILoadImage(const AFileName: UnicodeString): Pointer;
var
  Decoder: IWICBitmapDecoder;
  Frame: IWICBitmapFrameDecode;
  Conv: IWICFormatConverter;
  Ctx: ID2D1DeviceContext;
  RT: ID2D1RenderTarget;
  Bmp: ID2D1Bitmap;
  Props: TD2D1_BITMAP_PROPERTIES;
  Img: PTopazWin32Image;
  W, H: UINT;
begin
  Result := nil;

  if not Assigned(GlobalD2DDevice) then
    exit;

  if not Assigned(Win32WICFactory) and
    Failed(CoCreateInstance(TPZ_CLSID_WICImagingFactory, nil, CLSCTX_INPROC_SERVER,
      IWICImagingFactory, Win32WICFactory)) then
        exit;

  Decoder := nil;

  if Failed(Win32WICFactory.CreateDecoderFromFilename(PWideChar(AFileName), nil, GENERIC_READ,
    WICDecodeMetadataCacheOnLoad, Decoder)) or Failed(Decoder.GetFrame(0, Frame)) then
      exit;

  Conv := nil;

  if Failed(Win32WICFactory.CreateFormatConverter(Conv)) or
    Failed(Conv.Initialize(Frame, TPZ_GUID_WICPixelFormat32bppPBGRA, WICBitmapDitherTypeNone, nil, 0,
      WICBitmapPaletteTypeCustom)) then
        exit;

  Conv.GetSize(W, H);
  Ctx := nil;

  if Failed(GlobalD2DDevice.CreateDeviceContext(D2D1_DEVICE_CONTEXT_OPTIONS_NONE, Ctx)) then
    exit;

  RT := Ctx;
  FillChar(Props, SizeOf(Props), 0);
  Props.pixelFormat.format := DXGI_FORMAT_B8G8R8A8_UNORM;
  Props.pixelFormat.alphaMode := D2D1_ALPHA_MODE_PREMULTIPLIED;
  Props.dpiX := 96;
  Props.dpiY := 96;
  Bmp := nil;

  if Failed(RT.CreateBitmapFromWicBitmap(Conv, PD2D1_BITMAP_PROPERTIES(@Props), Bmp)) then
    exit;

  New(Img);
  Img^.Bitmap := Bmp;
  Img^.Width := W;
  Img^.Height := H;
  Result := Img;
end;

procedure TopazUIFreeImage(AImage: Pointer);
begin
  if Assigned(AImage) then begin
    PTopazWin32Image(AImage)^.Bitmap := nil;
    Dispose(PTopazWin32Image(AImage));
  end;
end;

function TopazUIImageSize(AImage: Pointer): TPointF;
begin
  if Assigned(AImage) then
    Result := TPointF.Create(PTopazWin32Image(AImage)^.Width, PTopazWin32Image(AImage)^.Height)
  else
    Result := TPointF.Create(0, 0);
end;

procedure TTopazUIElementCanvas.DrawImage(AImage: Pointer; const ARect: TTopazUIRect;
  AOpacity: Double);
var
  R: TD2D1_RECT_F;
begin
  if not Assigned(AImage) then
    exit;

  R := D2DRect(ARect);
  CanvasState(Self)^.Target.DrawBitmap(PTopazWin32Image(AImage)^.Bitmap, PD2D1_RECT_F(@R), AOpacity,
    D2D1_BITMAP_INTERPOLATION_MODE_LINEAR, nil);
end;

{ Window geometry and invalidation }

function WindowClientRect(AWindow: PTopazUIWindow): TTopazUIRect;
var
  R: TRect;
  S, W, H: Double;
  P: TTopazUIBoxPart;
begin
  if not AWindow^.Base.Initialized then
    exit(TTopazUIRect.Bounds(0, 0, AWindow^.Base.Box.Width, AWindow^.Base.Box.Height));

  GetClientRect(HWND(AWindow^.Base.Handle), R{%H-});
  S := AWindow^.PPI / 96;

  if S <= 0 then
    S := 1;

  W := R.Width / S;
  H := R.Height / S;
  P := AWindow^.Base.Box.Padding;

  Result := TTopazUIRect.Bounds(P.Left, P.Top, Math.Max(0, W - P.Left - P.Right),
    Math.Max(0, H - P.Top - P.Bottom));
end;

procedure InvalidateWindowRect(AWindow: PTopazUIWindow; const ARect: TTopazUIRect);
begin
  if Assigned(AWindow) and AWindow^.Base.Initialized then
    InvalidateRect(HWND(AWindow^.Base.Handle), nil, False);
end;

procedure PlatformElementsChanged(AWindow: PTopazUIWindow);
begin
  InvalidateWindowRect(AWindow, WindowClientRect(AWindow));
end;

{ Painting }

function Win32BeginCanvas(AWindow: PTopazUIWindow; out ACanvas: TTopazUIElementCanvas): PTopazWin32CanvasState;
var
  DX: ^TTopazWin32DXContext;
begin
  Result := nil;
  DX := @PTopazWin32WindowMetadata(AWindow^.Base.Metadata)^.DXContext;

  if not Assigned(DX^.D2DContext) then
    exit;

  New(Result);
  Result^.Target := DX^.D2DContext;
  Result^.Transform.Identity;
  Result^.Stack := nil;
  Result^.Frames := nil;
  Result^.ShadowOn := False;
  Result^.Target.SetTransform(Result^.Transform);

  ACanvas.Context := Result;
  ACanvas.Window := AWindow;
  ACanvas.Width := 0;
  ACanvas.Height := 0;
  ACanvas.Active := True;
  ACanvas.Path := nil;
  ACanvas.PathX := 0;
  ACanvas.PathY := 0;
end;

procedure Win32EndCanvas(AState: PTopazWin32CanvasState; var ACanvas: TTopazUIElementCanvas);
begin
  ACanvas.Active := False;
  Win32PopTo(AState, 0);
  AState^.Transform.Identity;
  AState^.Target.SetTransform(AState^.Transform);
  AState^.Stack := nil;
  AState^.Frames := nil;
  AState^.Target := nil;
  Dispose(AState);
end;

procedure Win32ExcludeNativeControls(AWindow: PTopazUIWindow);
var
  Target: ID2D1DeviceContext;
  Transform: TD2D1_MATRIX_3X2_F;
  Identity: TD2D1_MATRIX_3X2_F;
  DpiX, DpiY: Single;
  I: SizeInt;

  procedure Walk(AElement: PTopazUIElement);
  var
    Bounds: TRect;
    Origin: TPoint;
    Clip: TD2D1_RECT_F;
    J: SizeInt;
  begin
    if (AElement^.Properties.Kind = ekNative) and
      (AElement^.Base.Handle <> 0) and IsWindowVisible(AElement^.Base.Handle) then begin
      if not GetWindowRect(AElement^.Base.Handle, Bounds) then
        RaiseLastOSError;
      Origin := Bounds.TopLeft;
      if not ScreenToClient(AWindow^.Base.Handle, Origin) then
        RaiseLastOSError;
      Clip := TD2D1_RECT_F.Create(Origin.X * 96 / DpiX, Origin.Y * 96 / DpiY,
        (Origin.X + Bounds.Width) * 96 / DpiX,
        (Origin.Y + Bounds.Height) * 96 / DpiY);
      Target.PushAxisAlignedClip(Clip, D2D1_ANTIALIAS_MODE_ALIASED);
      try
        Target.Clear(ColorF(0, 0, 0, 0));
      finally
        Target.PopAxisAlignedClip;
      end;
    end;

    for J := 0 to High(AElement^.Children) do
      Walk(AElement^.Children[J]);
  end;

begin
  Target := PTopazWin32WindowMetadata(AWindow^.Base.Metadata)^.DXContext.D2DContext;
  Target.GetDpi(DpiX, DpiY);
  Target.GetTransform(Transform);
  Identity.Identity;
  Target.SetTransform(Identity);
  try
    // DirectComposition does not apply the parent's WS_CLIPCHILDREN region.
    for I := 0 to High(AWindow^.Elements) do
      Walk(AWindow^.Elements[I]);
  finally
    Target.SetTransform(Transform);
  end;
end;

procedure Win32PaintElements(AWindow: PTopazUIWindow);
var
  Canvas: TTopazUIElementCanvas;
  St: PTopazWin32CanvasState;
  Client, Dirty: TTopazUIRect;
  Roots: TTopazUIElements;
  I: SizeInt;
  E: PTopazUIElement;
begin
  if Length(AWindow^.Elements) = 0 then
    exit;

  St := Win32BeginCanvas(AWindow, Canvas);

  if not Assigned(St) then
    exit;

  try
    Client := WindowClientRect(AWindow);
    Dirty := TTopazUIRect.Bounds(0, 0, Client.Width, Client.Height);
    Canvas.Translate(Client.Left, Client.Top);
    Roots := Copy(AWindow^.Elements);

    for I := 0 to High(Roots) do begin
      E := Roots[I];

      if ((E^.Properties.Kind = ekNative) and (E^.Base.Handle <> 0)) or not E^.Properties.Visible then
        continue;

      Canvas.Save;
      Canvas.Translate(E^.Base.Box.Left, E^.Base.Box.Top);
      E^.Paint(Canvas, TTopazUIRect.Bounds(Dirty.Left - E^.Base.Box.Left, Dirty.Top - E^.Base.Box.Top,
        Dirty.Width, Dirty.Height));
      Canvas.Restore;
    end;
  finally
    Win32EndCanvas(St, Canvas);
  end;
  Win32ExcludeNativeControls(AWindow);
end;

{ Input routing }

procedure Win32FillModifiers(var AEvent: TTopazUIEvent);
begin
  AEvent.ShiftKey := GetKeyState(VK_SHIFT) < 0;
  AEvent.CtrlKey := GetKeyState(VK_CONTROL) < 0;
  AEvent.AltKey := GetKeyState(VK_MENU) < 0;
  AEvent.MetaKey := (GetKeyState(VK_LWIN) < 0) or (GetKeyState(VK_RWIN) < 0);
end;

function Win32RouteMouse(AWindow: PTopazUIWindow; AType: TTopazUIEventType; AButtons: UInt8;
  AClicks: UInt16; AX, AY: LongInt; ADeltaX: Double = 0; ADeltaY: Double = 0): Boolean;
var
  Ev: TTopazUIEvent;
  S: Double;
  P: TPoint;
begin
  S := AWindow^.PPI / 96;

  if S <= 0 then
    S := 1;

  Ev := TTopazUIEvent.Create(AType, AWindow);
  Ev.LocalPosition := TPoint.Create(Round(AX / S), Round(AY / S));

  if GetCursorPos(P{%H-}) then
    Ev.GlobalPosition := P;

  Ev.MouseButtons := AButtons;
  Ev.MouseClicks := AClicks;
  Ev.ScrollingDeltaX := ADeltaX;
  Ev.ScrollingDeltaY := ADeltaY;
  Win32FillModifiers(Ev);
  Result := AWindow^.RouteEvent(@Ev);
end;

function Win32RouteKey(AWindow: PTopazUIWindow; AType: TTopazUIEventType; ACode: WPARAM;
  const AText: UnicodeString): Boolean;
var
  Ev: TTopazUIEvent;
begin
  Ev := TTopazUIEvent.Create(AType, AWindow);
  Ev.KeyCode := ACode;
  Ev.Text := AText;
  Win32FillModifiers(Ev);
  Result := AWindow^.RouteEvent(@Ev);
end;

function Win32KeyText(ACode: WPARAM): UnicodeString;
begin
  case ACode of
    VK_TAB:
      Result := #9;
    VK_RETURN:
      Result := #13;
    VK_ESCAPE:
      Result := #27;
    VK_BACK:
      Result := #8;
  else
    Result := '';
  end;
end;

{ Native controls }

function Win32ElementVisible(AElement: PTopazUIElement): Boolean;
var
  Cur: PTopazUIElement;
begin
  Result := True;
  Cur := AElement;

  while Assigned(Cur) do begin
    if not Cur^.Properties.Visible or (Cur^.Properties.Style.Display = udNone) then
      exit(False);

    if Cur^.ParentType = eptElement then
      Cur := Cur^.ParentElement
    else
      Cur := nil;
  end;
end;

function Win32GetText(AHandle: HWND): UnicodeString;
var
  Len: Integer;
begin
  Len := GetWindowTextLengthW(AHandle);
  SetLength(Result, Len);

  if Len > 0 then begin
    GetWindowTextW(AHandle, PWideChar(Result), Len + 1);
    SetLength(Result, Len);
  end;
end;

procedure Win32UncheckGroup(AWindow: PTopazUIWindow; AExcept: PTopazUIElement);
  procedure Walk(E: PTopazUIElement);
  var
    I: SizeInt;
  begin
    if (E <> AExcept) and (E^.Properties.Control = ckRadio) and E^.Properties.Checked and
      (E^.Properties.Group = AExcept^.Properties.Group) then begin
        E^.Properties.Checked := False;
        E^.UpdateNative;
    end;

    for I := 0 to High(E^.Children) do
      Walk(E^.Children[I]);
  end;

var
  I: SizeInt;
begin
  for I := 0 to High(AWindow^.Elements) do
    Walk(AWindow^.Elements[I]);
end;

function Win32ElementFromHandle(AHandle: HWND): PTopazUIElement;
begin
  Result := PTopazUIElement(GetPropW(AHandle, TPZ_ELEMENT_PROP));
end;

procedure Win32UpdateFont(AElement: PTopazUIElement; AData: PTopazWin32ElementData);
var
  Name: UnicodeString;
  Size: Double;
  Height: LongInt;
begin
  Win32LoadSystemFont;
  Name := Win32SystemFontName;
  Size := Win32SystemFontSize;

  if Length(AElement^.Properties.Text.Parts) > 0 then
    with AElement^.Properties.Text.Parts[0] do begin
      Name := Win32FontName(Font);
      Size := Win32FontSize(Font);
    end;

  Height := -Round(Size * AElement^.Window^.PPI / 96);

  if (AData^.Font <> 0) and (AData^.FontHeight = Height) and (AData^.FontName = Name) then
    exit;

  if AData^.Font <> 0 then
    DeleteObject(AData^.Font);

  AData^.Font := CreateFontW(Height, 0, 0, 0, FW_NORMAL, 0, 0, 0, DEFAULT_CHARSET, OUT_DEFAULT_PRECIS,
    CLIP_DEFAULT_PRECIS, TPZ_CLEARTYPE_QUALITY, DEFAULT_PITCH or FF_DONTCARE, PWideChar(Name));
  AData^.FontHeight := Height;
  AData^.FontName := Name;
  SendMessageW(HWND(AElement^.Base.Handle), WM_SETFONT, WPARAM(AData^.Font), 1);
end;

procedure NativeCreate(AElement: PTopazUIElement);
var
  Parent, H: HWND;
  ClassName: PWideChar;
  Style, ExStyle: DWORD;
  Data: PTopazWin32ElementData;
begin
  if not Assigned(AElement^.Window) or not AElement^.Window^.Base.Initialized or
    (AElement^.Base.Handle <> 0) then
      exit;

  if AElement^.Properties.CustomPaint and AElement^.Base.Handlers.Has('paint') then
    exit;

  Parent := HWND(AElement^.Window^.Base.Handle);
  Style := WS_CHILD or WS_TABSTOP;
  ExStyle := 0;

  case AElement^.Properties.Control of
    ckButton: begin
      ClassName := 'BUTTON';
      Style := Style or BS_PUSHBUTTON;
    end;
    ckCheckbox: begin
      ClassName := 'BUTTON';
      Style := Style or BS_AUTOCHECKBOX;
    end;
    ckRadio: begin
      ClassName := 'BUTTON';
      Style := Style or BS_RADIOBUTTON;
    end;
    ckTextbox: begin
      ClassName := 'EDIT';
      ExStyle := WS_EX_CLIENTEDGE;
      Style := Style or ES_AUTOHSCROLL;

      if AElement^.Properties.Password then
        Style := Style or ES_PASSWORD;

      if AElement^.Properties.Multiline then
        Style := (Style and not DWORD(ES_AUTOHSCROLL)) or ES_MULTILINE or ES_AUTOVSCROLL or ES_WANTRETURN or WS_VSCROLL;
    end;
    ckCombobox: begin
      ClassName := 'COMBOBOX';
      Style := Style or CBS_DROPDOWNLIST or WS_VSCROLL;
    end;
    ckSlider: begin
      ClassName := 'msctls_trackbar32';
      Style := Style or $10;
    end;
    ckProgress: begin
      ClassName := 'msctls_progress32';
      Style := Style and not DWORD(WS_TABSTOP);
    end;
  else
    exit;
  end;

  H := CreateWindowExW(ExStyle, ClassName, nil, Style, 0, 0, 80, 24, Parent, 0, HINSTANCE, nil);

  if H = 0 then
    RaiseLastOSError;

  New(Data);
  FillChar(Data^, SizeOf(Data^), 0);
  AElement^.Base.Handle := TTopazUIHandle(H);
  AElement^.Base.Metadata := Data;
  SetPropW(H, TPZ_ELEMENT_PROP, HANDLE(AElement));
  NativeUpdate(AElement);
end;

procedure NativeDestroy(AElement: PTopazUIElement);
var
  Data: PTopazWin32ElementData;
begin
  if AElement^.Base.Handle <> 0 then begin
    RemovePropW(HWND(AElement^.Base.Handle), TPZ_ELEMENT_PROP);
    DestroyWindow(HWND(AElement^.Base.Handle));
    AElement^.Base.Handle := 0;
  end;

  if Assigned(AElement^.Base.Metadata) then begin
    Data := PTopazWin32ElementData(AElement^.Base.Metadata);

    if Data^.Font <> 0 then
      DeleteObject(Data^.Font);

    Data^.FontName := '';
    Dispose(Data);
    AElement^.Base.Metadata := nil;
  end;
end;

procedure NativeUpdate(AElement: PTopazUIElement);
var
  H: HWND;
  Data: PTopazWin32ElementData;
  Abs: TTopazUIRect;
  S: Double;
  Cur: UnicodeString;
  I, Height: Integer;
  Range: Double;
  Visible: Boolean;
  Bounds: TRect;
  WindowStyle: LONG;
begin
  if (AElement^.Base.Handle = 0) or not Assigned(AElement^.Window) or
    not AElement^.Window^.Base.Initialized or not Assigned(AElement^.Base.Metadata) then
      exit;

  H := HWND(AElement^.Base.Handle);
  Data := PTopazWin32ElementData(AElement^.Base.Metadata);
  Abs := AElement^.AbsoluteBounds;
  S := AElement^.Window^.PPI / 96;
  Height := Round(AElement^.Base.Box.Height * S);

  if AElement^.Properties.Control = ckCombobox then
    Height += Round(TPZ_COMBO_DROP_HEIGHT * S);

  Data^.Updating := True;
  try
    Bounds := Rect(Round(Abs.Left * S), Round(Abs.Top * S),
      Round(Abs.Left * S) + Round(AElement^.Base.Box.Width * S),
      Round(Abs.Top * S) + Height);
    if not Data^.BoundsValid or not EqualRect(Data^.Bounds, Bounds) then begin
      if not SetWindowPos(H, 0, Bounds.Left, Bounds.Top, Bounds.Width,
        Bounds.Height, SWP_NOZORDER or SWP_NOACTIVATE) then
        RaiseLastOSError;
      Data^.Bounds := Bounds;
      Data^.BoundsValid := True;
    end;

    Visible := Win32ElementVisible(AElement);
    WindowStyle := GetWindowLong(H, GWL_STYLE);
    if Visible <> ((WindowStyle and WS_VISIBLE) <> 0) then
      ShowWindow(H, IfThen(Visible, SW_SHOWNA, SW_HIDE));
    Win32UpdateFont(AElement, Data);
    if AElement^.Properties.Enabled <> ((WindowStyle and WS_DISABLED) = 0) then
      EnableWindow(H, AElement^.Properties.Enabled);

    with AElement^.Properties do
      case Control of
        ckButton, ckCheckbox, ckRadio: begin
          Cur := AElement^.GetText;

          if Win32GetText(H) <> Cur then
            SetWindowTextW(H, PWideChar(Cur));

          if (Control <> ckButton) and
            (SendMessageW(H, BM_GETCHECK, 0, 0) <> IfThen(Checked, BST_CHECKED, BST_UNCHECKED)) then
              SendMessageW(H, BM_SETCHECK, IfThen(Checked, BST_CHECKED, BST_UNCHECKED), 0);
        end;

        ckTextbox: begin
          Cur := AElement^.GetText;

          if Win32GetText(H) <> Cur then
            SetWindowTextW(H, PWideChar(Cur));

          if not Multiline and (Data^.Placeholder <> Placeholder) then begin
            SendMessageW(H, TPZ_EM_SETCUEBANNER, 1, LPARAM(PWideChar(Placeholder)));
            Data^.Placeholder := Placeholder;
          end;
        end;

        ckCombobox: begin
          if SendMessageW(H, CB_GETCOUNT, 0, 0) <> Length(Items) then begin
            SendMessageW(H, CB_RESETCONTENT, 0, 0);

            for I := 0 to High(Items) do
              SendMessageW(H, CB_ADDSTRING, 0, LPARAM(PWideChar(Items[I])));
          end;

          if (SelectedIndex >= 0) and (SelectedIndex <= High(Items)) and
            (SendMessageW(H, CB_GETCURSEL, 0, 0) <> SelectedIndex) then
            SendMessageW(H, CB_SETCURSEL, SelectedIndex, 0);
        end;

        ckSlider: begin
          Range := Max - Min;
          if not Data^.RangeValid then begin
            SendMessageW(H, TPZ_TBM_SETRANGE, 1, MAKELONG(0, TPZ_SLIDER_STEPS));
            Data^.RangeValid := True;
          end;

          if (Range > 0) and
            (SendMessageW(H, TPZ_TBM_GETPOS, 0, 0) <> Round((Value - Min) / Range * TPZ_SLIDER_STEPS)) then
            SendMessageW(H, TPZ_TBM_SETPOS, 1, Round((Value - Min) / Range * TPZ_SLIDER_STEPS));
        end;

        ckProgress: begin
          if not Data^.RangeValid or (Data^.RangeMin <> Round(Min)) or
            (Data^.RangeMax <> Round(Max)) then begin
            SendMessageW(H, TPZ_PBM_SETRANGE32, Round(Min), Round(Max));
            Data^.RangeMin := Round(Min);
            Data^.RangeMax := Round(Max);
            Data^.RangeValid := True;
          end;
          if SendMessageW(H, TPZ_PBM_GETPOS, 0, 0) <> Round(Value) then
            SendMessageW(H, TPZ_PBM_SETPOS, Round(Value), 0);
        end;
      end;
  finally
    Data^.Updating := False;
  end;
end;

procedure NativeFocus(AElement: PTopazUIElement);
begin
  if (AElement^.Base.Handle <> 0) and (GetFocus <> HWND(AElement^.Base.Handle)) then
    SetFocus(HWND(AElement^.Base.Handle));
end;

function Win32IsFocusCode(AControl: TTopazUIControlKind; ACode: Integer): Boolean;
begin
  case AControl of
    ckButton, ckCheckbox, ckRadio:
      Result := ACode = TPZ_BN_SETFOCUS;
    ckTextbox:
      Result := ACode = TPZ_EN_SETFOCUS;
    ckCombobox:
      Result := ACode = TPZ_CBN_SETFOCUS;
  else
    Result := False;
  end;
end;

procedure Win32Dispatch(AElement: PTopazUIElement; AType: TTopazUIEventType; const AText: UnicodeString = '');
var
  Ev: TTopazUIEvent;
begin
  Ev := TTopazUIEvent.Create(AType, AElement);
  Ev.Text := AText;
  AElement^.Dispatch(@Ev);
end;

function Win32ElementNotify(AWindow: PTopazUIWindow; AWParam: WPARAM; ALParam: LPARAM): Boolean;
var
  E: PTopazUIElement;
  H: HWND;
  Code: Integer;
  Data: PTopazWin32ElementData;
begin
  Result := False;
  H := HWND(ALParam);
  E := Win32ElementFromHandle(H);

  if not Assigned(E) or not Assigned(E^.Base.Metadata) then
    exit;

  Data := PTopazWin32ElementData(E^.Base.Metadata);

  if Data^.Updating then
    exit(True);

  Code := HIWORD(AWParam);
  Result := True;

  if Win32IsFocusCode(E^.Properties.Control, Code) then begin
    AWindow^.FocusElement(E);
    exit;
  end;

  with E^.Properties do
    case Control of
      ckButton:
        if Code = BN_CLICKED then begin
          if Focusable then
            AWindow^.FocusElement(E);

          Win32Dispatch(E, uieClick);
        end;

      ckCheckbox:
        if Code = BN_CLICKED then begin
          Checked := SendMessageW(H, BM_GETCHECK, 0, 0) = BST_CHECKED;
          Win32Dispatch(E, uieChange);
          Win32Dispatch(E, uieClick);
        end;

      ckRadio:
        if Code = BN_CLICKED then begin
          Checked := True;
          SendMessageW(H, BM_SETCHECK, BST_CHECKED, 0);
          Win32UncheckGroup(AWindow, E);
          Win32Dispatch(E, uieChange);
          Win32Dispatch(E, uieClick);
        end;

      ckCombobox:
        if Code = CBN_SELCHANGE then begin
          SelectedIndex := SendMessageW(H, CB_GETCURSEL, 0, 0);

          if (SelectedIndex >= 0) and (SelectedIndex <= High(Items)) then
            E^.SetText(Items[SelectedIndex]);

          Win32Dispatch(E, uieSelect);
          Win32Dispatch(E, uieChange);
        end;

      ckTextbox:
        if Code = EN_CHANGE then begin
          if Length(Text.Parts) = 0 then
            E^.SetText('');

          Text.Parts[0].Content := Win32GetText(H);
          Win32Dispatch(E, uieInput, E^.GetText);
          Win32Dispatch(E, uieChange, E^.GetText);
        end;
    else
      Result := False;
    end;
end;

function Win32ElementScroll(AWindow: PTopazUIWindow; ALParam: LPARAM): Boolean;
var
  E: PTopazUIElement;
  Pos: Integer;
begin
  Result := False;
  E := Win32ElementFromHandle(HWND(ALParam));

  if not Assigned(E) or (E^.Properties.Control <> ckSlider) then
    exit;

  Pos := SendMessageW(HWND(ALParam), TPZ_TBM_GETPOS, 0, 0);
  E^.Properties.Value := E^.Properties.Min + (E^.Properties.Max - E^.Properties.Min) * Pos / TPZ_SLIDER_STEPS;
  Win32Dispatch(E, uieInput);
  Win32Dispatch(E, uieChange);
  Result := True;
end;

function Win32ControlColor(AWindow: PTopazUIWindow; ADC: HDC; AControl: HWND): LRESULT;
var
  E: PTopazUIElement;
  Ref: TCOLORREF;
  Text: TCOLORREF;
begin
  Ref := TopazToColorRef(AWindow^.Color);
  E := Win32ElementFromHandle(AControl);
  SetBkColor(ADC, Ref);

  if Assigned(E) and (Length(E^.Properties.Text.Parts) > 0) then
    Text := TopazToColorRef(E^.Properties.Text.Parts[0].Color)
  else if ((Ref and $FF) + ((Ref shr 8) and $FF) + ((Ref shr 16) and $FF)) > 384 then
    Text := 0
  else
    Text := $FFFFFF;

  SetTextColor(ADC, Text);

  if (Win32CtlBrush = 0) or (Win32CtlBrushColor <> Ref) then begin
    if Win32CtlBrush <> 0 then
      DeleteObject(Win32CtlBrush);

    Win32CtlBrush := CreateSolidBrush(Ref);
    Win32CtlBrushColor := Ref;
  end;

  Result := LRESULT(Win32CtlBrush);
end;

procedure Win32EraseBackground(AWindow: PTopazUIWindow; ADC: HDC);
var
  R: TRect;
  Brush: HBRUSH;
begin
  GetClipBox(ADC, R{%H-});
  Brush := CreateSolidBrush(TopazToColorRef(AWindow^.Color));
  FillRect(ADC, R, Brush);
  DeleteObject(Brush);
end;
