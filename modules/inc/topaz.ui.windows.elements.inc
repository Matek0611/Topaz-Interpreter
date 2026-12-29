{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

const
  TPZ_ELEMENT_PROP: PWideChar = 'TopazUIElement';
  TPZ_TBM_GETPOS = WM_USER;
  TPZ_TBM_SETPOS = WM_USER + 5;
  TPZ_TBM_SETRANGE = WM_USER + 6;
  TPZ_PBM_SETPOS = WM_USER + 2;
  TPZ_PBM_SETRANGE32 = WM_USER + 6;
  TPZ_PBM_GETPOS = WM_USER + 8;
  TPZ_EM_SETCUEBANNER = $1501;
  TPZ_BPBF_TOPDOWNDIB = 2;
  TPZ_DC_BRUSH = 18;
  TPZ_TBS_TRANSPARENTBKGND = $1000;
  TPZ_TVM_SETEXTENDEDSTYLE = $112C;
  TPZ_TVS_EX_DOUBLEBUFFER = $0004;
  TPZ_BN_SETFOCUS = 6;
  TPZ_EN_SETFOCUS = $100;
  TPZ_CBN_SETFOCUS = 3;
  TPZ_SLIDER_STEPS = 1000;
  TPZ_COMBO_DROP_HEIGHT = 200;
  TPZ_CLEARTYPE_QUALITY = 5;
  TPZ_CLEARTYPE_NATURAL_QUALITY = 6;
  TPZ_ANTIALIASED_QUALITY = 4;
  TPZ_BUTTON_ANIMATION_TIMER = $54505A;
  TPZ_SHAPE_RECT = 0;
  TPZ_SHAPE_ROUND = 1;
  TPZ_SHAPE_ELLIPSE = 2;
  TPZ_CLSID_WICImagingFactory: TGUID = '{CACAF262-9370-4615-A13B-9F5539DA4C0A}';
  TPZ_GUID_WICPixelFormat32bppPBGRA: TGUID = '{6fddc324-4e03-4bfe-b185-3d77768dc910}';

type
  TTopazWin32SubclassProc = function(AHandle: HWND; AMessage: UINT;
    AWParam: WPARAM; ALParam: LPARAM; ASubclassID: UINT_PTR;
    AReference: DWORD_PTR): LRESULT; stdcall;

function TopazSetWindowSubclass(AHandle: HWND; AProc: TTopazWin32SubclassProc;
  AID: UINT_PTR; AReference: DWORD_PTR): BOOL; stdcall;
  external 'comctl32.dll' name 'SetWindowSubclass';
function TopazDefSubclassProc(AHandle: HWND; AMessage: UINT;
  AWParam: WPARAM; ALParam: LPARAM): LRESULT; stdcall;
  external 'comctl32.dll' name 'DefSubclassProc';

function TopazTrackMouseEvent(var ATracking: TTrackMouseEvent): BOOL; stdcall;
  external 'user32.dll' name 'TrackMouseEvent';

function TopazSetWindowTheme(AHandle: HWND; ASubAppName,
  ASubIDList: PWideChar): HRESULT; stdcall;
  external 'uxtheme.dll' name 'SetWindowTheme';

function TopazBufferedPaintInit: HRESULT; stdcall;
  external 'uxtheme.dll' name 'BufferedPaintInit';
function TopazBufferedPaintUnInit: HRESULT; stdcall;
  external 'uxtheme.dll' name 'BufferedPaintUnInit';
function TopazBeginBufferedPaint(ADC: HDC; ARect: PRect; AFormat: Integer;
  AParams: Pointer; out ABufferDC: HDC): THandle; stdcall;
  external 'uxtheme.dll' name 'BeginBufferedPaint';
function TopazBufferedPaintSetAlpha(ABuffer: THandle; ARect: PRect;
  AAlpha: Byte): HRESULT; stdcall;
  external 'uxtheme.dll' name 'BufferedPaintSetAlpha';
function TopazGetBufferedPaintBits(ABuffer: THandle; out ABits: Pointer;
  out ARowPixels: Integer): HRESULT; stdcall;
  external 'uxtheme.dll' name 'GetBufferedPaintBits';
function TopazEndBufferedPaint(ABuffer: THandle; AUpdate: BOOL): HRESULT; stdcall;
  external 'uxtheme.dll' name 'EndBufferedPaint';

{$push}
{$packrecords 8}
type

  { TTopazWin32BufferedPaintParams }

  TTopazWin32BufferedPaintParams = record
    Size, Flags: DWORD;
    Exclude: PRect;
    Blend: Pointer;
  end;

  { TTopazWin32TreeItem }

  TTopazWin32TreeItem = record
    mask: UINT;
    hItem: HTREEITEM;
    state, stateMask: UINT;
    pszText: PWideChar;
    cchTextMax, iImage, iSelectedImage, cChildren: LongInt;
    lParam: LPARAM;
  end;

  { TTopazWin32TreeNotification }

  TTopazWin32TreeNotification = record
    hdr: TNMHDR;
    action: UINT;
    itemOld, itemNew: TTopazWin32TreeItem;
    ptDrag: TPoint;
  end;

  PTopazWin32TreeNotification = ^TTopazWin32TreeNotification;

  { TTopazWin32ButtonImages }

  TTopazWin32ButtonImages = record
    Images: HIMAGELIST;
    Margin: TRect;
    Align: UINT;
  end;
{$pop}

type

  { TTopazWin32CanvasPush }

  TTopazWin32CanvasPush = record
    Layer: ID2D1Layer;
    IsLayer: Boolean;
  end;

  { TTopazWin32CanvasFrame }

  TTopazWin32CanvasFrame = record
    Transform: TD2D1_MATRIX_3X2_F;
    StackLength: SizeInt;
    StrokeStyle: ID2D1StrokeStyle;
    StrokeDashes: array of Single;
    ShadowOn: Boolean;
    ShadowColor: TTopazUIColor;
    ShadowBlur, ShadowX, ShadowY: Double;
  end;

  PTopazWin32CanvasState = ^TTopazWin32CanvasState;

  { TTopazWin32CanvasState }

  TTopazWin32CanvasState = record
    Target: ID2D1RenderTarget;
    Owner: Pointer;
    Drawing: Boolean;
    StrokeStyle: ID2D1StrokeStyle;
    StrokeDashes: array of Single;
    Transform: TD2D1_MATRIX_3X2_F;
    Stack: array of TTopazWin32CanvasPush;
    Frames: array of TTopazWin32CanvasFrame;
    StackCount, FrameCount: SizeInt;
    ShadowOn: Boolean;
    ShadowColor: TTopazUIColor;
    ShadowBlur, ShadowX, ShadowY: Double;
    SolidBrushCache: TTopazWin32SolidBrushCache;
    SharedSolidBrushCache: PTopazWin32SolidBrushCache;
    SnapText: Boolean;
    PaintX, PaintY: Single;
  end;

  PTopazWin32Image = ^TTopazWin32Image;

  { TTopazWin32Image }

  TTopazWin32Image = record
    Bitmap: ID2D1Bitmap;
    Source: IWICBitmapSource;
    Writable: IWICBitmap;
    RenderTarget: ID2D1RenderTarget;
    State: TTopazWin32CanvasState;
    Canvas: TTopazUIElementCanvas;
    Width, Height: Single;
    Video: IUnknown;
    VideoDevice: Pointer;
  end;

  PTopazWin32ElementData = ^TTopazWin32ElementData;

  { TTopazWin32ElementData }

  TTopazWin32ElementData = record
    Font: HFONT;
    FontHeight: LongInt;
    FontQuality: DWORD;
    FontName: UnicodeString;
    Updating: Boolean;
    BoundsValid: Boolean;
    Bounds: TRect;
    Placeholder: UnicodeString;
    RangeValid: Boolean;
    RangeMin, RangeMax: LongInt;
    TabTitles: array of UnicodeString;
    ListItems: array of UnicodeString;
    Multiline, Password: Boolean;
    ModelRevision: UInt64;
    ColumnCount: Integer;
    NodeHandles: array of HTREEITEM;
    SpinHandle: HWND;
    OwnerDraw: Boolean;
    ModelPPI: Integer;
    ItemHeight: Integer;
    DrawTarget: ID2D1DCRenderTarget;
    Drawing, RepairingAlpha: Boolean;
    Capturing, CompositionDirty: Boolean;
    CompositionBitmap: ID2D1Bitmap;
    PreviousCompositionBitmap: ID2D1Bitmap;
    AnimationStarted: QWord;
    AnimateComposition, MouseInside: Boolean;
    CompositionWidth, CompositionHeight: Integer;
    SpinBounds: TRect;
    SpinBoundsValid: Boolean;
    ClipBounds, SpinClipBounds: TRect;
    ClipValid, SpinClipValid: Boolean;
    Clipped, SpinClipped: Boolean;
    TabClipPage: TRect;
    TabClipValid: Boolean;
    PaintPending, SpinPaintPending: Boolean;
    Images: HIMAGELIST;
    ButtonImage: Pointer;
    ButtonImagePPI: Integer;
    NativeBorder: Boolean;
    HintWindow: HWND;
    HintText, ImagePosition: UnicodeString;
    FontWeight: Integer;
    FontItalic: DWORD;
  end;

  { TTopazWin32TextMeasurement }

  TTopazWin32TextMeasurement = record
    Content, FontName: UnicodeString;
    FontSize, MaxWidth: Single;
    FontWidth, LetterSpacing: Double;
    FontWeight: UInt16;
    FontStyle: TTopazUIElementFontStyle;
    FontVariants: TTopazUIElementFontVariants;
    Wrapping: TDWRITE_WORD_WRAPPING;
    Size: TPointF;
    Layout: IDWriteTextLayout;
  end;

var
  Win32WICFactory: IWICImagingFactory = nil;
  Win32CtlBrush: HBRUSH = 0;
  Win32CtlBrushColor: TCOLORREF = TCOLORREF($FFFFFFFF);
  Win32CaptureBackground: LongInt = -1;
  Win32TextMeasurements: array[0..WIN32_TEXT_CACHE_SIZE - 1] of TTopazWin32TextMeasurement;
  Win32NextTextMeasurement: array[0..WIN32_TEXT_CACHE_BUCKETS - 1] of Byte;

function CanvasState(const ACanvas: TTopazUIElementCanvas): PTopazWin32CanvasState; inline;
begin
  Result := PTopazWin32CanvasState(ACanvas.Context);
  if Assigned(Result^.Owner) and not Result^.Drawing then begin
    Result^.Target.BeginDraw;
    Result^.Drawing := True;
  end;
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
  Cache: PTopazWin32SolidBrushCache;
  I: SizeInt;
begin
  Cache := AState^.SharedSolidBrushCache;
  if not Assigned(Cache) then
    Cache := @AState^.SolidBrushCache;
  for I := 0 to Cache^.Count - 1 do
    if Cache^.Colors[I] = AColor then
      exit(Cache^.Brushes[I]);
  Solid := nil;
  OleCheck(AState^.Target.CreateSolidColorBrush(TopazColorToD2DColor(AColor), nil, Solid));
  I := Cache^.Next;
  Cache^.Brushes[I] := Solid;
  Cache^.Colors[I] := AColor;
  Cache^.Count := Math.Min(Cache^.Count + 1, Length(Cache^.Brushes));
  Cache^.Next := (I + 1) mod Length(Cache^.Brushes);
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
        AState^.Target.CreateRadialGradientBrush(PD2D1_RADIAL_GRADIENT_BRUSH_PROPERTIES(@RadProps), nil, Coll,
          Rad);
        Result := Rad;
      end else begin
        Ang := DegToRad(ABrush.Angle);
        Len := (Abs(ABounds.Width * Sin(Ang)) + Abs(ABounds.Height * Cos(Ang))) / 2;
        LinProps.startPoint := Point2F(CX - Sin(Ang) * Len, CY + Cos(Ang) * Len);
        LinProps.endPoint := Point2F(CX + Sin(Ang) * Len, CY - Cos(Ang) * Len);
        Lin := nil;
        AState^.Target.CreateLinearGradientBrush(PD2D1_LINEAR_GRADIENT_BRUSH_PROPERTIES(@LinProps), nil, Coll,
          Lin);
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

procedure Win32StoreCanvasPush(AState: PTopazWin32CanvasState;
  const APush: TTopazWin32CanvasPush);
begin
  if AState^.StackCount = Length(AState^.Stack) then
    SetLength(AState^.Stack, Math.Max(8, AState^.StackCount * 2));
  AState^.Stack[AState^.StackCount] := APush;
  Inc(AState^.StackCount);
end;

procedure Win32PushLayer(AState: PTopazWin32CanvasState; AGeometry: ID2D1Geometry; AOpacity: Double);
var
  Params: TD2D1_LAYER_PARAMETERS;
  Params1: TD2D1_LAYER_PARAMETERS1;
  DeviceContext: ID2D1DeviceContext;
  Layer: ID2D1Layer;
  Push: TTopazWin32CanvasPush;
begin
  Layer := nil;

  Params.contentBounds := TD2D1_RECT_F.Create(-MaxSingle, -MaxSingle, MaxSingle, MaxSingle);
  Params.geometricMask := AGeometry;
  Params.maskAntialiasMode := D2D1_ANTIALIAS_MODE_PER_PRIMITIVE;
  Params.maskTransform.Identity;

  Params.opacity := AOpacity;
  Params.opacityBrush := nil;
  Params.layerOptions := D2D1_LAYER_OPTIONS_NONE;

  if Supports(AState^.Target, ID2D1DeviceContext, DeviceContext) then begin
    Params1.contentBounds := Params.contentBounds;
    Params1.geometricMask := Params.geometricMask;
    Params1.maskAntialiasMode := Params.maskAntialiasMode;
    Params1.maskTransform := Params.maskTransform;
    Params1.opacity := Params.opacity;
    Params1.opacityBrush := nil;
    Params1.layerOptions := D2D1_LAYER_OPTIONS1_NONE;
    DeviceContext.PushLayer(PD2D1_LAYER_PARAMETERS1(@Params1), nil);
  end else begin
    OleCheck(AState^.Target.CreateLayer(nil, Layer));
    AState^.Target.PushLayer(PD2D1_LAYER_PARAMETERS(@Params), Layer);
  end;

  Push.Layer := Layer;
  Push.IsLayer := True;
  Win32StoreCanvasPush(AState, Push);
end;

procedure Win32PopTo(AState: PTopazWin32CanvasState; ALength: SizeInt);
var
  Last: SizeInt;
begin
  while AState^.StackCount > ALength do begin
    Last := AState^.StackCount - 1;

    if AState^.Stack[Last].IsLayer then
      AState^.Target.PopLayer
    else
      AState^.Target.PopAxisAlignedClip;

    AState^.Stack[Last].Layer := nil;
    AState^.StackCount := Last;
  end;
end;

{ TTopazUIElementCanvas }

procedure TTopazUIElementCanvas.Save;
var
  St: PTopazWin32CanvasState;
  F: TTopazWin32CanvasFrame;
begin
  St := CanvasState(Self);
  F.Transform := St^.Transform;
  F.StackLength := St^.StackCount;
  F.StrokeStyle := St^.StrokeStyle;
  F.StrokeDashes := St^.StrokeDashes;
  F.ShadowOn := St^.ShadowOn;
  F.ShadowColor := St^.ShadowColor;
  F.ShadowBlur := St^.ShadowBlur;
  F.ShadowX := St^.ShadowX;
  F.ShadowY := St^.ShadowY;
  if St^.FrameCount = Length(St^.Frames) then
    SetLength(St^.Frames, Math.Max(8, St^.FrameCount * 2));
  St^.Frames[St^.FrameCount] := F;
  Inc(St^.FrameCount);
end;

procedure TTopazUIElementCanvas.Restore;
var
  St: PTopazWin32CanvasState;
  F: TTopazWin32CanvasFrame;
begin
  St := CanvasState(Self);

  if St^.FrameCount = 0 then
    exit;

  Dec(St^.FrameCount);
  F := St^.Frames[St^.FrameCount];
  Win32PopTo(St, F.StackLength);
  St^.Transform := F.Transform;
  St^.Target.SetTransform(St^.Transform);
  St^.StrokeStyle := F.StrokeStyle;
  St^.StrokeDashes := F.StrokeDashes;
  St^.Frames[St^.FrameCount].StrokeStyle := nil;
  St^.Frames[St^.FrameCount].StrokeDashes := nil;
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

function TTopazUIElementCanvas.PixelRatio: Double;
var
  DpiX, DpiY: Single;
begin
  CanvasState(Self)^.Target.GetDpi(DpiX, DpiY);
  Result := DpiX / 96;
  if Result < 1 then
    Result := 1;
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

procedure TTopazUIElementCanvas.Transform(AA, AB, AC, AD, AE, AF: Double);
var M: TD2D1_MATRIX_3X2_F;
begin
  M._11 := AA;
  M._12 := AB;
  M._21 := AC;
  M._22 := AD;
  M._31 := AE;
  M._32 := AF;
  Win32ApplyLocal(CanvasState(Self), M);
end;

procedure TTopazUIElementCanvas.SetStrokeStyle(ALineCap, ALineJoin: Byte;
  const ADashes: array of Single);
var
  St: PTopazWin32CanvasState;
  Props: TD2D1_STROKE_STYLE_PROPERTIES;
begin
  St := CanvasState(Self);
  FillChar(Props, SizeOf(Props), 0);
  Props.startCap := TD2D1_CAP_STYLE(ALineCap);
  Props.endCap := TD2D1_CAP_STYLE(ALineCap);
  Props.dashCap := TD2D1_CAP_STYLE(ALineCap);
  Props.lineJoin := TD2D1_LINE_JOIN(ALineJoin);
  Props.miterLimit := 4;
  Props.dashStyle := D2D1_DASH_STYLE_SOLID;
  if Length(ADashes) > 0 then
    Props.dashStyle := D2D1_DASH_STYLE_CUSTOM;
  St^.StrokeDashes := nil;
  SetLength(St^.StrokeDashes, Length(ADashes));
  if Length(ADashes) > 0 then
    Move(ADashes[0], St^.StrokeDashes[0], Length(ADashes) * SizeOf(Single));
  St^.StrokeStyle := nil;
  if Length(St^.StrokeDashes) > 0 then
    OleCheck(GlobalD2DFactory.CreateStrokeStyle(Props,
      @St^.StrokeDashes[0], Length(St^.StrokeDashes), St^.StrokeStyle))
  else
    OleCheck(GlobalD2DFactory.CreateStrokeStyle(Props, nil, 0, St^.StrokeStyle));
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
    AState^.Target.PushAxisAlignedClip(D2DRect(ARect), D2D1_ANTIALIAS_MODE_ALIASED);
    Push.Layer := nil;
    Push.IsLayer := False;
    Win32StoreCanvasPush(AState, Push);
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
        AState^.Target.DrawEllipse(E, ABrush, AWidth, AState^.StrokeStyle);
    end;
    TPZ_SHAPE_ROUND: begin
      RR := D2DRoundRect(ARect, ARadius);

      if AFill then
        AState^.Target.FillRoundedRectangle(RR, ABrush)
      else
        AState^.Target.DrawRoundedRectangle(RR, ABrush, AWidth, AState^.StrokeStyle);
    end;
  else
    if AFill then
      AState^.Target.FillRectangle(D2DRect(ARect), ABrush)
    else
      AState^.Target.DrawRectangle(D2DRect(ARect), ABrush, AWidth, AState^.StrokeStyle);
  end;
end;

procedure Win32DrawShadow(AState: PTopazWin32CanvasState; AKind: Integer; const ARect: TTopazUIRect;
  ARadius: Double);
var
  Brush: ID2D1Brush;
  Steps, I: Integer;
  Spread, BaseAlpha, U, Cur, Prev, LayerAlpha: Double;
  R: TTopazUIRect;
begin
  if not AState^.ShadowOn then
    exit;

  BaseAlpha := (AState^.ShadowColor and $FF) / 255;
  if (BaseAlpha <= 0) or (AState^.ShadowBlur <= 0) then
    exit;

  Steps := Math.Max(6, Math.Min(40, Round(AState^.ShadowBlur * 1.5)));
  Brush := Win32SolidBrush(AState, AState^.ShadowColor);
  Prev := 0;
  try
    for I := 0 to Steps - 1 do begin
      U := (I + 1) / Steps;
      Cur := BaseAlpha * U * U * (3 - 2 * U);
      if Prev < 1 then
        LayerAlpha := 1 - (1 - Cur) / (1 - Prev)
      else
        LayerAlpha := 0;
      Prev := Cur;
      Brush.SetOpacity(Math.Max(0, Math.Min(1, LayerAlpha / BaseAlpha)));
      Spread := AState^.ShadowBlur * (1 - 2 * I / (Steps - 1));
      R := TTopazUIRect.Create(ARect.Left - Spread + AState^.ShadowX, ARect.Top - Spread + AState^.ShadowY,
        ARect.Right + Spread + AState^.ShadowX, ARect.Bottom + Spread + AState^.ShadowY);

      if (R.Width > 0) and (R.Height > 0) then
        Win32DrawShape(AState, AKind, R, Math.Max(0, ARadius + Spread), Brush, 0, True);
    end;
  finally
    Brush.SetOpacity(1);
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

procedure TTopazUIElementCanvas.ClipMask(AImage: Pointer; const ARect: TTopazUIRect);
var
  St: PTopazWin32CanvasState;
  Bitmap: ID2D1Bitmap;
  Brush: ID2D1BitmapBrush;
  Params: TD2D1_LAYER_PARAMETERS;
  Push: TTopazWin32CanvasPush;
begin
  if not Assigned(AImage) then
    exit;
  TopazUIImageFlush(AImage);
  St := CanvasState(Self);
  Bitmap := nil;
  OleCheck(St^.Target.CreateBitmapFromWicBitmap(
    PTopazWin32Image(AImage)^.Source, nil, Bitmap));
  Brush := nil;
  OleCheck(St^.Target.CreateBitmapBrush(Bitmap, nil, nil, Brush));
  FillChar(Params, SizeOf(Params), 0);
  Params.contentBounds := D2DRect(ARect);
  Params.opacity := 1;
  Params.opacityBrush := Brush;
  Params.maskTransform.Identity;
  Push.IsLayer := True;
  OleCheck(St^.Target.CreateLayer(nil, Push.Layer));
  St^.Target.PushLayer(PD2D1_LAYER_PARAMETERS(@Params), Push.Layer);
  Win32StoreCanvasPush(St, Push);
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
  St^.Target.DrawLine(Point2F(AX1, AY1), Point2F(AX2, AY2),
    Win32SolidBrush(St, AColor), AWidth, St^.StrokeStyle);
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
    St^.Target.DrawGeometry(Geo, Win32SolidBrush(St, AColor), AWidth, St^.StrokeStyle);
end;

procedure Win32ClearTextMeasurements;
var
  I: SizeInt;
begin
  for I := 0 to High(Win32TextMeasurements) do
    Win32TextMeasurements[I] := Default(TTopazWin32TextMeasurement);
  FillChar(Win32NextTextMeasurement, SizeOf(Win32NextTextMeasurement), 0);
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
  Layout1: IDWriteTextLayout1;
  Layout4: IDWriteTextLayout4;
  Range: TDWRITE_TEXT_RANGE;
  AxisValues: array[0..1] of TDWRITE_FONT_AXIS_VALUE;
  Metrics: TDWRITE_TEXT_METRICS;
  W, FontSize: Single;
  Wrapping: TDWRITE_WORD_WRAPPING;
  Cacheable: Boolean;
  CacheIndex, Bucket, First: SizeInt;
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
  if Wrapping = DWRITE_WORD_WRAPPING_NO_WRAP then
    W := 100000;

  Cacheable := (Length(Content) <= 4096) and (Length(FontName) <= 256);
  Layout := nil;
  CacheIndex := -1;
  Bucket := 0;
  First := 0;
  if Cacheable then begin
    Bucket := Win32TextCacheBucket(Content, FontName);
    First := Bucket * WIN32_TEXT_CACHE_WAYS;
    for I := First to First + WIN32_TEXT_CACHE_WAYS - 1 do
      if (Win32TextMeasurements[I].FontSize = FontSize) and
        (Win32TextMeasurements[I].Wrapping = Wrapping) and
        (Win32TextMeasurements[I].FontWeight = ABlock.Parts[Part].Font.Weight) and
        (Win32TextMeasurements[I].FontWidth = ABlock.Parts[Part].Font.Width) and
        (Win32TextMeasurements[I].FontStyle = ABlock.Parts[Part].Font.Style) and
        (Win32TextMeasurements[I].FontVariants = ABlock.Parts[Part].Font.Variants) and
        (Win32TextMeasurements[I].LetterSpacing = ABlock.Parts[Part].LetterSpacing) and
        (Win32TextMeasurements[I].FontName = FontName) and
        (Win32TextMeasurements[I].Content = Content) then begin
        if Win32TextMeasurements[I].MaxWidth = W then
          exit(Win32TextMeasurements[I].Size);
        Layout := Win32TextMeasurements[I].Layout;
        CacheIndex := I;
        break;
      end;
  end;

  if Assigned(Layout) then
    OleCheck(Layout.SetMaxWidth(W))
  else begin
    Fmt := nil;
    {$R-}
    OleCheck(GlobalD2DWriteFactory.CreateTextFormat(PWideChar(FontName), nil,
      TDWRITE_FONT_WEIGHT(ABlock.Parts[Part].Font.Weight),
      MapFontStyle(ABlock.Parts[Part].Font.Style), DWRITE_FONT_STRETCH_NORMAL,
      FontSize, '', Fmt));
    {$R+}
    OleCheck(Fmt.SetWordWrapping(Wrapping));
    OleCheck(GlobalD2DWriteFactory.CreateTextLayout(PWideChar(Content), Length(Content),
      Fmt, W, 100000, Layout));
    Range.startPosition := 0;
    Range.length := Length(Content);
    ApplyOpenTypeFeatures(GlobalD2DWriteFactory, Layout, ABlock.Parts[Part].Font.Variants, Range);
    Layout.QueryInterface(IDWriteTextLayout1, Layout1);
    if (ABlock.Parts[Part].LetterSpacing <> 0) and Assigned(Layout1) then
      OleCheck(Layout1.SetCharacterSpacing(ABlock.Parts[Part].LetterSpacing, 0, 0, Range));
    Layout.QueryInterface(IDWriteTextLayout4, Layout4);
    if Assigned(Layout4) then begin
      AxisValues[0].axisTag := DWRITE_FONT_AXIS_TAG_WEIGHT;
      AxisValues[0].value := ABlock.Parts[Part].Font.Weight;
      AxisValues[1].axisTag := DWRITE_FONT_AXIS_TAG_WIDTH;
      AxisValues[1].value := ABlock.Parts[Part].Font.Width * 100;
      OleCheck(Layout4.SetFontAxisValues(@AxisValues[0], 2, Range));
    end else if ABlock.Parts[Part].Font.Width <> 1 then
      raise EInvalidOperation.Create(
          TopazMessage(tmFontWidthRequiresDirectWriteTextLayoutVersion));
  end;
  OleCheck(Layout.GetMetrics(Metrics));
  Result := TPointF.Create(Ceil(Metrics.widthIncludingTrailingWhitespace), Ceil(Metrics.Height));

  if Cacheable then begin
    if CacheIndex < 0 then begin
      CacheIndex := First + Win32NextTextMeasurement[Bucket];
      for I := First to First + WIN32_TEXT_CACHE_WAYS - 1 do
        if not Assigned(Win32TextMeasurements[I].Layout) then begin
          CacheIndex := I;
          break;
        end;
      Win32NextTextMeasurement[Bucket] := (CacheIndex + 1) mod WIN32_TEXT_CACHE_WAYS;
    end;
    Win32TextMeasurements[CacheIndex].Content := Content;
    Win32TextMeasurements[CacheIndex].FontName := FontName;
    Win32TextMeasurements[CacheIndex].FontSize := FontSize;
    Win32TextMeasurements[CacheIndex].MaxWidth := W;
    Win32TextMeasurements[CacheIndex].Wrapping := Wrapping;
    Win32TextMeasurements[CacheIndex].FontWeight := ABlock.Parts[Part].Font.Weight;
    Win32TextMeasurements[CacheIndex].FontWidth := ABlock.Parts[Part].Font.Width;
    Win32TextMeasurements[CacheIndex].FontStyle := ABlock.Parts[Part].Font.Style;
    Win32TextMeasurements[CacheIndex].FontVariants := ABlock.Parts[Part].Font.Variants;
    Win32TextMeasurements[CacheIndex].LetterSpacing := ABlock.Parts[Part].LetterSpacing;
    Win32TextMeasurements[CacheIndex].Size := Result;
    Win32TextMeasurements[CacheIndex].Layout := Layout;
  end;
end;

procedure TTopazUIElementCanvas.DrawText(constref ABlock: TTopazUIElementTextBlock;
  const ARect: TTopazUIRect);
var
  St: PTopazWin32CanvasState;
  Block: TTopazUIElementTextBlock;
  DpiX, DpiY: Single;
  ScaleX, ScaleY: Double;
  I: Integer;
  Off: TPointF;
begin
  if (Length(ABlock.Parts) = 0) or (ARect.Width <= 0) or (ARect.Height <= 0) then
    exit;

  St := CanvasState(Self);
  St^.Target.GetDpi(DpiX, DpiY);
  ScaleX := DpiX / 96;
  ScaleY := DpiY / 96;

  Block := ABlock;
  Block.Parts := Copy(ABlock.Parts);
  Block.Bounds := TTopazUIRect.Create(ARect.Left * ScaleX, ARect.Top * ScaleY,
    ARect.Right * ScaleX, ARect.Bottom * ScaleY);

  for I := 0 to High(Block.Parts) do begin
    Off := Block.Parts[I].Offset;
    Block.Parts[I].Offset := TPointF.Create(Off.X * ScaleX, Off.Y * ScaleY);
  end;

  for I := 0 to High(Block.Parts) do
    if Block.Parts[I].Visible then begin
      Win32DrawTextBlock(Block, St^.Target, Win32SolidBrush(St, Block.Parts[I].Color),
        St^.SnapText, St^.PaintX, St^.PaintY);
      break;
    end;
end;

procedure Win32EnsureWIC;
begin
  if not Assigned(Win32WICFactory) then
    OleCheck(CoCreateInstance(TPZ_CLSID_WICImagingFactory, nil, CLSCTX_INPROC_SERVER,
      IWICImagingFactory, Win32WICFactory));
end;

function Win32ImageFromSource(ASource: IWICBitmapSource; W, H: UINT): Pointer;
var
  Wic: IWICBitmap;
  RT: ID2D1RenderTarget;
  RTProps: TD2D1_RENDER_TARGET_PROPERTIES;
  Img: PTopazWin32Image;
begin
  Win32EnsureWIC;
  Wic := nil;
  OleCheck(Win32WICFactory.CreateBitmapFromSource(ASource, WICBitmapCacheOnLoad, Wic));

  FillChar(RTProps, SizeOf(RTProps), 0);
  RTProps.pixelFormat.format := DXGI_FORMAT_B8G8R8A8_UNORM;
  RTProps.pixelFormat.alphaMode := D2D1_ALPHA_MODE_PREMULTIPLIED;
  RTProps.dpiX := 96;
  RTProps.dpiY := 96;
  RT := nil;
  OleCheck(GlobalD2DFactory.CreateWicBitmapRenderTarget(Wic, RTProps, RT));

  New(Img);
  try
    FillChar(Img^, SizeOf(Img^), 0);
    Img^.Source := Wic;
    Img^.Writable := Wic;
    Img^.RenderTarget := RT;
    Img^.Width := W;
    Img^.Height := H;
    Img^.State.Target := RT;
    Img^.State.Owner := Img;
    Img^.State.Transform.Identity;
    Img^.State.SnapText := False;
    Img^.Canvas.Context := @Img^.State;
    Img^.Canvas.Window := nil;
    Img^.Canvas.Width := W;
    Img^.Canvas.Height := H;
    Img^.Canvas.Active := True;
    Result := Img;
  except
    Img^.RenderTarget := nil;
    Img^.Writable := nil;
    Img^.Bitmap := nil;
    Img^.Source := nil;
    Img^.State.Target := nil;
    Dispose(Img);
    raise;
  end;
end;

function Win32ImageFromDecoder(ADecoder: IWICBitmapDecoder): Pointer;
var
  Frame: IWICBitmapFrameDecode;
  Conv: IWICFormatConverter;
  W, H: UINT;
begin
  OleCheck(ADecoder.GetFrame(0, Frame));
  Conv := nil;
  Win32EnsureWIC;
  OleCheck(Win32WICFactory.CreateFormatConverter(Conv));
  OleCheck(Conv.Initialize(Frame, TPZ_GUID_WICPixelFormat32bppPBGRA,
    WICBitmapDitherTypeNone, nil, 0, WICBitmapPaletteTypeCustom));
  OleCheck(Conv.GetSize(W, H));
  Result := Win32ImageFromSource(Conv, W, H);
end;

function TopazUILoadImage(const AFileName: UnicodeString): Pointer;
var Decoder: IWICBitmapDecoder;
begin
  if LowerCase(ExtractFileExt(AFileName)) = '.svg' then
    exit(TopazUILoadSvg(AFileName));
  if not Assigned(GlobalD2DDevice) then
    raise EInvalidOperation.Create(TopazMessage(tmCannotLoadImageBeforeTheGraphicsDevice));
  Win32EnsureWIC;
  OleCheck(Win32WICFactory.CreateDecoderFromFilename(PWideChar(AFileName), nil, GENERIC_READ,
    WICDecodeMetadataCacheOnLoad, Decoder));
  Result := Win32ImageFromDecoder(Decoder);
end;

function TopazUILoadImageBytes(const ABytes: TBytes): Pointer;
var
  Stream: IWICStream;
  Decoder: IWICBitmapDecoder;
begin
  if Length(ABytes) = 0 then
    raise EReadError.Create(TopazMessage(tmCannotDecodeAnEmptyImage));
  if not Assigned(GlobalD2DDevice) then
    raise EInvalidOperation.Create(TopazMessage(tmCannotLoadImageBeforeTheGraphicsDevice));
  Win32EnsureWIC;
  OleCheck(Win32WICFactory.CreateStream(Stream));
  OleCheck(Stream.InitializeFromMemory(@ABytes[0], Length(ABytes)));
  OleCheck(Win32WICFactory.CreateDecoderFromStream(Stream, nil,
    WICDecodeMetadataCacheOnLoad, Decoder));
  Result := Win32ImageFromDecoder(Decoder);
end;

function TopazUICreateImage(AWidth, AHeight: Integer): Pointer;
var
  Wic: IWICBitmap;
  C: TD2D1_COLOR_F;
begin
  if not Assigned(GlobalD2DDevice) then
    raise EInvalidOperation.Create(
        TopazMessage(tmCannotCreateImageBeforeTheGraphicsDevice));
  if (AWidth <= 0) or (AHeight <= 0) then
    raise EArgumentOutOfRangeException.Create(
        TopazMessage(tmInvalidGraphicSizeX, [AWidth, AHeight]));
  Win32EnsureWIC;
  Wic := nil;
  OleCheck(Win32WICFactory.CreateBitmap(AWidth, AHeight, TPZ_GUID_WICPixelFormat32bppPBGRA,
    WICBitmapCacheOnLoad, Wic));
  Result := Win32ImageFromSource(Wic, AWidth, AHeight);
  PTopazWin32Image(Result)^.State.Target.BeginDraw;
  C.r := 0;
  C.g := 0;
  C.b := 0;
  C.a := 0;
  PTopazWin32Image(Result)^.State.Target.Clear(C);
  OleCheck(PTopazWin32Image(Result)^.State.Target.EndDraw);
  PTopazWin32Image(Result)^.Bitmap := nil;
end;

function TopazUIImageCanvas(AImage: Pointer): PTopazUIElementCanvas;
begin
  if not Assigned(AImage) then
    exit(nil);
  Result := @PTopazWin32Image(AImage)^.Canvas;
end;

procedure TopazUIImageFlush(AImage: Pointer);
begin
  if Assigned(AImage) and PTopazWin32Image(AImage)^.State.Drawing then begin
    OleCheck(PTopazWin32Image(AImage)^.State.Target.EndDraw);
    PTopazWin32Image(AImage)^.State.Drawing := False;
    PTopazWin32Image(AImage)^.Bitmap := nil;
  end;
end;

type
  ITopazVideoDevice = interface(IUnknown)
    ['{DB6F6DDB-AC77-4E88-8253-819DF9BBF140}']
    procedure Skip0; procedure Skip1;
    function CreateTexture2D(ADesc, AData: Pointer; out ATexture: IUnknown): HResult; stdcall;
  end;

  ITopazVideoThreads = interface(IUnknown)
    ['{9B7E4E00-342C-4106-A19F-4F2704F689F0}']
    procedure Enter; stdcall;
    procedure Leave; stdcall;
    function SetMultithreadProtected(AValue: BOOL): BOOL; stdcall;
  end;

  TTopazVideoTexture = record
    Width, Height, MipLevels, ArraySize, Format, SampleCount, SampleQuality, Usage,
      BindFlags, CpuFlags, MiscFlags: UINT;
  end;

function Win32VideoDevice: Pointer;
var
  Threads: ITopazVideoThreads;
begin
  Result := Pointer(GlobalD3D11Device);
  if Assigned(Result) and Supports(IUnknown(Result), ITopazVideoThreads, Threads) then
    Threads.SetMultithreadProtected(True);
end;

procedure Win32VideoBitmap(AImage: Pointer; const AContext: ID2D1DeviceContext);
var
  Image: PTopazWin32Image;
  Props: TD2D1_BITMAP_PROPERTIES1;
  Bitmap: ID2D1Bitmap1;
begin
  Image := AImage;
  if Assigned(Image^.Bitmap) then
    exit;
  FillChar(Props{%H-}, SizeOf(Props), 0);
  Props.pixelFormat.format := DXGI_FORMAT_B8G8R8A8_UNORM;
  Props.pixelFormat.alphaMode := D2D1_ALPHA_MODE_IGNORE;
  Props.dpiX := 96;
  Props.dpiY := 96;
  OleCheck(AContext.CreateBitmapFromDxgiSurface(Image^.Video as IDXGISurface, Props, Bitmap));
  Image^.Bitmap := Bitmap;
end;

procedure Win32VideoSnapshot(AImage: Pointer);
var
  Image: PTopazWin32Image;
  Context: ID2D1DeviceContext;
  Props: TD2D1_BITMAP_PROPERTIES1;
  Reader: ID2D1Bitmap1;
  Mapped: TD2D1_MAPPED_RECT;
  Size: TD2D1_SIZE_U;
  Wic: IWICBitmap;
begin
  Image := AImage;
  OleCheck(GlobalD2DDevice.CreateDeviceContext(D2D1_DEVICE_CONTEXT_OPTIONS_NONE, Context));
  Win32VideoBitmap(AImage, Context);
  FillChar(Props{%H-}, SizeOf(Props), 0);
  Props.pixelFormat.format := DXGI_FORMAT_B8G8R8A8_UNORM;
  Props.pixelFormat.alphaMode := D2D1_ALPHA_MODE_IGNORE;
  Props.dpiX := 96;
  Props.dpiY := 96;
  Props.bitmapOptions := TD2D1_BITMAP_OPTIONS(Ord(D2D1_BITMAP_OPTIONS_CPU_READ) or
    Ord(D2D1_BITMAP_OPTIONS_CANNOT_DRAW));
  Size.width := Round(Image^.Width);
  Size.height := Round(Image^.Height);
  OleCheck(Context.CreateBitmap(Size, nil, 0, @Props, Reader));
  OleCheck(Reader.CopyFromBitmap(nil, Image^.Bitmap, nil));
  OleCheck(Reader.Map(D2D1_MAP_OPTIONS_READ, Mapped));
  try
    OleCheck(Win32WICFactory.CreateBitmapFromMemory(Size.width, Size.height, TPZ_GUID_WICPixelFormat32bppPBGRA,
      Mapped.pitch, Mapped.pitch * Size.height, Mapped.bits, Wic));
    Image^.Source := Wic;
    Image^.Writable := Wic;
  finally
    Reader.Unmap;
  end;
end;

function TopazUIUpdateVideoImage(var AHandle: Pointer; APlayer: TTopazMediaPlayer): Boolean;
var
  Image: PTopazWin32Image;
  W, H: Integer;
  Desc: TTopazVideoTexture;
  Texture: IUnknown;
begin
  Result := False;
  W := APlayer.VideoWidth;
  H := APlayer.VideoHeight;
  if (W <= 0) or (H <= 0) or not Assigned(APlayer.Device) then
    exit;
  Image := AHandle;
  if not Assigned(Image) or (Round(Image^.Width) <> W) or (Round(Image^.Height) <> H) or
    (Image^.VideoDevice <> APlayer.Device) then begin
    FillChar(Desc{%H-}, SizeOf(Desc), 0);
    Desc.Width := W;
    Desc.Height := H;
    Desc.MipLevels := 1;
    Desc.ArraySize := 1;
    Desc.Format := 87;
    Desc.SampleCount := 1;
    Desc.BindFlags := 8 or 32;
    OleCheck((IUnknown(APlayer.Device) as ITopazVideoDevice).CreateTexture2D(@Desc, nil, Texture));
    Image := TopazUICreateImage(W, H);
    Image^.Video := Texture;
    Image^.VideoDevice := APlayer.Device;
  end;
  Result := APlayer.TransferFrame(Image^.Video, W, H);
  AHandle := Image;
end;

function Win32EncoderForExtension(const AExtension: UnicodeString;
  out AFormat: TGUID): Boolean;
const
  FormatBmp: TGUID = '{0AF1D87E-FCFE-4188-BDEB-A7906471CBE3}';
  FormatGif: TGUID = '{1F8A5601-7D4D-4CBD-9C82-1BC8D4EEB9A5}';
  FormatJpeg: TGUID = '{19E4A5AA-5662-4FC5-A0C0-1758028E1057}';
  FormatPng: TGUID = '{1B7CFAF4-713F-473C-BBCD-6137425FAEAF}';
  FormatTiff: TGUID = '{163BCC30-E2E9-4F0B-961D-A3E9FDB788A3}';
var
  Components: IEnumUnknown;
  Component: IUnknown;
  Info: IWICBitmapCodecInfo;
  Ext: UnicodeString;
  Buffer: array of WideChar;
  PBuffer: PWideChar;
  NoBuffer: PWideChar;
  Fetched, Needed: ULONG;
begin
  Result := False;
  case LowerCase(String(AExtension)) of
    'bmp': AFormat := FormatBmp;
    'gif': AFormat := FormatGif;
    'jpg', 'jpeg': AFormat := FormatJpeg;
    'png': AFormat := FormatPng;
    'tif', 'tiff': AFormat := FormatTiff;
  else
    AFormat := Default(TGUID);
  end;
  if not IsEqualGUID(AFormat, Default(TGUID)) then
    exit(True);

  Win32EnsureWIC;
  OleCheck(Win32WICFactory.CreateComponentEnumerator(Ord(WICEncoder), 0, Components));
  while Components.Next(1, Component, @Fetched) = S_OK do
    if Supports(Component, IWICBitmapCodecInfo, Info) then begin
      Needed := 0;
      NoBuffer := nil;
      if Failed(Info.GetFileExtensions(0, NoBuffer, Needed)) then
        continue;
      SetLength(Buffer, Needed + 1);
      PBuffer := @Buffer[0];
      if Failed(Info.GetFileExtensions(Length(Buffer), PBuffer, Needed)) then
        continue;
      Ext := UnicodeString(PWideChar(@Buffer[0]));
      if Pos('.' + LowerCase(String(AExtension)), LowerCase(String(Ext))) > 0 then begin
        OleCheck(Info.GetContainerFormat(AFormat));
        exit(True);
      end;
    end;
end;

procedure TopazUISaveImage(AImage: Pointer; const AFileName: UnicodeString);
var
  Format: TGUID;
  Encoder: IWICBitmapEncoder;
  Stream: IWICStream;
  Frame: IWICBitmapFrameEncode;
  Options: IPropertyBag2;
  PixelFormat: TWICPixelFormatGUID;
  Image: PTopazWin32Image;
  Extension: UnicodeString;
begin
  Extension := LowerCase(Copy(ExtractFileExt(AFileName), 2, MaxInt));
  if not Win32EncoderForExtension(Extension, Format) then
    raise EArgumentException.Create(
        TopazMessage(tmNoSystemImageEncoderFor, [ExtractFileExt(AFileName)]));
  Image := AImage;
  TopazUIImageFlush(AImage);
  Win32EnsureWIC;
  if Assigned(Image^.Video) then
    Win32VideoSnapshot(AImage);
  OleCheck(Win32WICFactory.CreateStream(Stream));
  OleCheck(Stream.InitializeFromFilename(PWideChar(AFileName), GENERIC_WRITE));
  OleCheck(Win32WICFactory.CreateEncoder(Format, nil, Encoder));
  OleCheck(Encoder.Initialize(Stream, WICBitmapEncoderNoCache));
  Options := nil;
  OleCheck(Encoder.CreateNewFrame(Frame, Options));
  OleCheck(Frame.Initialize(Options));
  OleCheck(Frame.SetSize(Round(Image^.Width), Round(Image^.Height)));
  OleCheck(Frame.SetResolution(96, 96));
  PixelFormat := TPZ_GUID_WICPixelFormat32bppPBGRA;
  OleCheck(Frame.SetPixelFormat(PixelFormat));
  OleCheck(Frame.WriteSource(Image^.Source, nil));
  OleCheck(Frame.Commit);
  OleCheck(Encoder.Commit);
end;

procedure TopazUIImageSeal(AImage: Pointer);
var
  Image: PTopazWin32Image;
begin
  if not Assigned(AImage) then
    exit;
  TopazUIImageFlush(AImage);
  Image := PTopazWin32Image(AImage);
  Image^.Canvas.Active := False;
  Finalize(Image^.State);
  FillChar(Image^.State, SizeOf(Image^.State), 0);
  Image^.RenderTarget := nil;
  Image^.Writable := nil;
end;

procedure TopazUIFreeImage(AImage: Pointer);
begin
  if Assigned(AImage) then begin
    PTopazWin32Image(AImage)^.Canvas.Active := False;
    TopazUIImageFlush(AImage);
    PTopazWin32Image(AImage)^.RenderTarget := nil;
    PTopazWin32Image(AImage)^.Writable := nil;
    PTopazWin32Image(AImage)^.Bitmap := nil;
    PTopazWin32Image(AImage)^.Source := nil;
    PTopazWin32Image(AImage)^.Video := nil;
    PTopazWin32Image(AImage)^.State.StrokeStyle := nil;
    PTopazWin32Image(AImage)^.State.StrokeDashes := nil;
    PTopazWin32Image(AImage)^.State.Target := nil;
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
  Bitmap: ID2D1Bitmap;
  CompositionTarget: ID2D1RenderTarget;
  St: PTopazWin32CanvasState;
begin
  if not Assigned(AImage) then
    exit;

  TopazUIImageFlush(AImage);
  R := D2DRect(ARect);
  St := CanvasState(Self);
  CompositionTarget := nil;
  if Assigned(Window) and Assigned(Window^.Base.Metadata) then
    CompositionTarget := PTopazWin32WindowMetadata(Window^.Base.Metadata)^.DXContext.D2DContext;
  if Assigned(PTopazWin32Image(AImage)^.Video) then begin
    if Assigned(CompositionTarget) and (St^.Target = CompositionTarget) then begin
      Win32VideoBitmap(AImage, St^.Target as ID2D1DeviceContext);
      St^.Target.DrawBitmap(PTopazWin32Image(AImage)^.Bitmap, PD2D1_RECT_F(@R), AOpacity,
        D2D1_BITMAP_INTERPOLATION_MODE_LINEAR, nil);
    end;
    exit;
  end;
  if Assigned(CompositionTarget) and (St^.Target = CompositionTarget) then begin
    if not Assigned(PTopazWin32Image(AImage)^.Bitmap) then
      OleCheck(St^.Target.CreateBitmapFromWicBitmap(
        PTopazWin32Image(AImage)^.Source, nil, PTopazWin32Image(AImage)^.Bitmap));
    Bitmap := PTopazWin32Image(AImage)^.Bitmap;
  end else begin
    Bitmap := nil;
    OleCheck(St^.Target.CreateBitmapFromWicBitmap(
      PTopazWin32Image(AImage)^.Source, nil, Bitmap));
  end;

  St^.Target.DrawBitmap(Bitmap, PD2D1_RECT_F(@R), AOpacity,
    D2D1_BITMAP_INTERPOLATION_MODE_LINEAR, nil);
end;

function Win32ImageBitmap(AImage: Pointer; AWidth, AHeight: Integer): HBITMAP;
var
  Info: TBitmapInfo;
  Pixels: Pointer;
  Scaler: IWICBitmapScaler;
begin
  TopazUIImageFlush(AImage);
  FillChar(Info, SizeOf(Info), 0);
  Info.bmiHeader.biSize := SizeOf(Info.bmiHeader);
  Info.bmiHeader.biWidth := AWidth;
  Info.bmiHeader.biHeight := -AHeight;
  Info.bmiHeader.biPlanes := 1;
  Info.bmiHeader.biBitCount := 32;
  Result := CreateDIBSection(0, Info, DIB_RGB_COLORS, Pixels, 0, 0);
  if Result = 0 then
    RaiseLastOSError;
  try
    OleCheck(Win32WICFactory.CreateBitmapScaler(Scaler));
    OleCheck(Scaler.Initialize(PTopazWin32Image(AImage)^.Source, AWidth, AHeight,
      WICBitmapInterpolationModeFant));
    OleCheck(Scaler.CopyPixels(nil, AWidth * 4, AWidth * AHeight * 4, PByte(Pixels)));
  except
    DeleteObject(Result);
    raise;
  end;
end;

function Win32AddImage(var AImages: HIMAGELIST; AImage: Pointer; ASize: Integer): Integer;
var Bitmap: HBITMAP;
begin
  if AImages = 0 then begin
    AImages := ImageList_Create(ASize, ASize, ILC_COLOR32, 1, 4);
    if AImages = 0 then
      raise EInvalidOperation.Create(TopazMessage(tmCannotCreateControlImageList));
  end;
  Bitmap := Win32ImageBitmap(AImage, ASize, ASize);
  try
    Result := ImageList_Add(AImages, Bitmap, 0);
    if Result < 0 then
      raise EInvalidOperation.Create(TopazMessage(tmCannotAddControlImage));
  finally
    DeleteObject(Bitmap);
  end;
end;

function Win32ImageIconEx(AImage: Pointer; AWidth, AHeight: Integer;
  ACursor: Boolean; AHotX, AHotY: Integer): HICON;
var
  Info: TBitmapInfo;
  Icon: TIconInfo;
  Pixels: Pointer;
  Color, Mask: HBITMAP;
  W, H: Integer;
  Scaler: IWICBitmapScaler;
  MaskBits: array of Byte;
begin
  Result := 0;
  if AImage = nil then
    exit;

  TopazUIImageFlush(AImage);
  W := AWidth;
  H := AHeight;
  OleCheck(Win32WICFactory.CreateBitmapScaler(Scaler));
  OleCheck(Scaler.Initialize(PTopazWin32Image(AImage)^.Source, W, H,
    WICBitmapInterpolationModeFant));
  FillChar(Info, SizeOf(Info), 0);
  Info.bmiHeader.biSize := SizeOf(Info.bmiHeader);
  Info.bmiHeader.biWidth := W;
  Info.bmiHeader.biHeight := -H;
  Info.bmiHeader.biPlanes := 1;
  Info.bmiHeader.biBitCount := 32;
  Color := CreateDIBSection(0, Info, DIB_RGB_COLORS, Pixels, 0, 0);

  if Color = 0 then
    RaiseLastOSError;
  Mask := 0;

  try
    OleCheck(Scaler.CopyPixels(nil, W * 4, W * H * 4, PByte(Pixels)));
    SetLength(MaskBits, ((W + 15) div 16) * 2 * H);
    Mask := CreateBitmap(W, H, 1, 1, @MaskBits[0]);

    if Mask = 0 then
      RaiseLastOSError;

    FillChar(Icon, SizeOf(Icon), 0);
    Icon.fIcon := not ACursor;
    Icon.xHotspot := AHotX;
    Icon.yHotspot := AHotY;
    Icon.hbmColor := Color;
    Icon.hbmMask := Mask;
    Result := CreateIconIndirect(Icon);

    if Result = 0 then
      RaiseLastOSError;
  finally
    if Mask <> 0 then
      DeleteObject(Mask);
    DeleteObject(Color);
  end;
end;

function Win32ImageIcon(AImage: Pointer): HICON;
begin
  Result := Win32ImageIconEx(AImage, GetSystemMetrics(SM_CXICON),
    GetSystemMetrics(SM_CYICON), False, 0, 0);
end;

function Win32SystemCursorId(const AName: UnicodeString): PtrUInt;
begin
  case AName of
    'hand', 'pointer': Result := 32649;
    'text', 'ibeam': Result := 32513;
    'wait': Result := 32514;
    'busy': Result := 32650;
    'cross', 'crosshair': Result := 32515;
    'sizewe', 'ew', 'resizeh': Result := 32644;
    'sizens', 'ns', 'resizev': Result := 32645;
    'sizenwse', 'nwse': Result := 32642;
    'sizenesw', 'nesw': Result := 32643;
    'sizeall', 'move': Result := 32646;
    'no', 'forbidden': Result := 32648;
    'help': Result := 32651;
    'up': Result := 32516;
  else
    Result := 32512;
  end;
end;

function Win32ApplyElementCursor(AWindow: PTopazUIWindow): Boolean;
var
  P: TPoint;
  Scale: Double;
  Element: PTopazUIElement;
  Handle: HCURSOR;
  Size: Integer;
begin
  Result := False;
  if AWindow^.DragActive then begin
    if AWindow^.DragAccepted then
      SetCursor(LoadCursorW(0, PWideChar(PtrUInt(32646))))
    else
      SetCursor(LoadCursorW(0, PWideChar(PtrUInt(32648))));
    exit(True);
  end;
  if not GetCursorPos(P) or not ScreenToClient(HWND(AWindow^.Base.Handle), P) then
    exit;
  Scale := AWindow^.PPI / 96;
  if Scale <= 0 then
    Scale := 1;
  Element := AWindow^.HitTestElements(P.X / Scale, P.Y / Scale);
  while Assigned(Element) do begin
    with Element^.Properties do
      if (Cursor <> '') or (CursorImage <> nil) then begin
        if CursorImage <> nil then begin
          if CursorHandle = 0 then begin
            Size := GetSystemMetrics(SM_CXCURSOR);
            CursorHandle := PtrUInt(Win32ImageIconEx(CursorImage.Handle, Size, Size,
              True, CursorHotX, CursorHotY));
          end;
          Handle := HCURSOR(CursorHandle);
        end else
          Handle := LoadCursorW(0, PWideChar(Win32SystemCursorId(Cursor)));
        if Handle <> 0 then begin
          SetCursor(Handle);
          exit(True);
        end;
      end;
    if Element^.ParentType <> eptElement then
      break;
    Element := Element^.ParentElement;
  end;
end;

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
var
  Scale: Double;
  Bounds: TRect;
begin
  if not Assigned(AWindow) or not AWindow^.Base.Initialized then
    exit;
  Scale := AWindow^.PPI / 96;
  Bounds := Rect(Floor(ARect.Left * Scale), Floor(ARect.Top * Scale),
    Ceil(ARect.Right * Scale), Ceil(ARect.Bottom * Scale));
  PTopazWin32WindowMetadata(AWindow^.Base.Metadata)^.DXContext.Invalidate(Bounds);
end;

procedure PlatformElementsChanged(AWindow: PTopazUIWindow);
var
  Client: TRect;
begin
  if not Assigned(AWindow) or not AWindow^.Base.Initialized then
    exit;
  if not GetClientRect(AWindow^.Base.Handle, Client) then
    RaiseLastOSError;
  PTopazWin32WindowMetadata(AWindow^.Base.Metadata)^.ElementsChanged := True;
  PTopazWin32WindowMetadata(AWindow^.Base.Metadata)^.DXContext.Invalidate(Client);
end;

function Win32BeginCanvas(AWindow: PTopazUIWindow; out ACanvas: TTopazUIElementCanvas):
  PTopazWin32CanvasState;
var
  DX: ^TTopazWin32DXContext;
begin
  Result := nil;
  DX := @PTopazWin32WindowMetadata(AWindow^.Base.Metadata)^.DXContext;

  if not Assigned(DX^.D2DContext) then
    exit;

  New(Result);
  Result^ := Default(TTopazWin32CanvasState);
  Result^.Target := DX^.D2DContext;
  Result^.Transform := DX^.PaintTransform;
  Result^.SnapText := True;
  Result^.PaintX := DX^.PaintTransform._31;
  Result^.PaintY := DX^.PaintTransform._32;
  Result^.Stack := nil;
  Result^.Frames := nil;
  Result^.StackCount := 0;
  Result^.FrameCount := 0;
  Result^.SharedSolidBrushCache := @DX^.SolidBrushCache;
  Result^.ShadowOn := False;
  Result^.Target.SetTransform(Result^.Transform);

  ACanvas := Default(TTopazUIElementCanvas);
  ACanvas.Context := Result;
  ACanvas.Window := AWindow;
  ACanvas.Width := 0;
  ACanvas.Height := 0;
  ACanvas.Active := True;
  ACanvas.HasDirtyRect := False;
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
  AState^.StrokeStyle := nil;
  AState^.StrokeDashes := nil;
  AState^.Target := nil;
  Dispose(AState);
end;

function Win32WindowHasMaterial(AWindow: PTopazUIWindow): Boolean;
begin
  Result := Assigned(AWindow) and
    ((weBlur in AWindow^.Effects) or (weBackdrop in AWindow^.Effects));
end;

function Win32WindowUsesGlass(AWindow: PTopazUIWindow): Boolean;
begin
  Result := Assigned(AWindow) and AWindow^.Color.HasTransparency and
    (Win32WindowHasMaterial(AWindow) or AWindow^.PassivePopup);
end;

function Win32ControlBackground(AElement: PTopazUIElement): TCOLORREF;
var
  Color: TTopazUIColor;
  Alpha, Shift: Integer;
  Background: DWORD;
begin
  if AElement^.ParentType = eptElement then begin
    Result := Win32ControlBackground(AElement^.ParentElement);
    if AElement^.ParentElement^.Properties.Style.Shape.Fill.Kind <> bkSolid then
      exit;

    Color := AElement^.ParentElement^.Properties.Style.Shape.Fill.Color;
    Alpha := Color and $FF;
    Background := 0;

    for Shift := 0 to 2 do
      Background := Background or
        (DWORD((Integer((Color shr (24 - Shift * 8)) and $FF) * Alpha +
          Integer((Result shr (Shift * 8)) and $FF) * (255 - Alpha) + 127) div 255)
        shl (Shift * 8));

    Result := TCOLORREF(Background);
  end else
    Result := TopazToColorRef(AElement^.Window^.Color);
end;

function Win32ControlAnimates(AElement: PTopazUIElement): Boolean;
begin
  Result := not Win32WindowHasMaterial(AElement^.Window) and
    not (weNoAnimations in AElement^.Window^.Effects);
end;

function Win32CompositesNativeControl(AElement: PTopazUIElement): Boolean;
begin
  Result := Assigned(AElement) and
    ((AElement^.Properties.Control in [ckCheckbox, ckRadio, ckSlider]) or
    ((AElement^.Properties.Control = ckButton) and
    (not AElement^.Properties.NativeBorder or Win32WindowHasMaterial(AElement^.Window))));
end;

procedure Win32CompositeNativeControl(AElement: PTopazUIElement;
  const ATarget: ID2D1RenderTarget; const ABounds: TD2D1_RECT_F);
var
  Data: PTopazWin32ElementData;
  Bounds: TRect;
  DC, BufferDC: HDC;
  Buffer: THandle;
  Bits: Pointer;
  RowPixels, X, Y, Pass, SavedBackground, Alpha, Difference, Channel: Integer;
  Pixel, Black, White: DWORD;
  BlackPixels, Pixels: array of DWORD;
  Source, Target, Output: PLongWord;
  Size: TD2D1_SIZE_U;
  Props: TD2D1_BITMAP_PROPERTIES;
  Params: TTopazWin32BufferedPaintParams;
  OldFont: HGDIOBJ;
  Progress: Single;
begin
  Data := PTopazWin32ElementData(AElement^.Base.Metadata);
  if not GetClientRect(AElement^.Base.Handle, Bounds) then
    RaiseLastOSError;
  if IsRectEmpty(Bounds) then
    exit;

  if Data^.CompositionDirty or not Assigned(Data^.CompositionBitmap) or
    (Data^.CompositionWidth <> Bounds.Width) or
    (Data^.CompositionHeight <> Bounds.Height) then begin
    SetLength(BlackPixels, SizeInt(Bounds.Width) * Bounds.Height);
    SetLength(Pixels, Length(BlackPixels));

    DC := GetDC(AElement^.Base.Handle);
    if DC = 0 then
      RaiseLastOSError;

    SavedBackground := Win32CaptureBackground;
    Data^.Capturing := True;
    try
      FillChar(Params, SizeOf(Params), 0);
      Params.Size := SizeOf(Params);
      Params.Flags := $0002;
      for Pass := 0 to 1 do begin
        if Pass = 0 then
          Win32CaptureBackground := 0
        else
          Win32CaptureBackground := $FFFFFF;

        Buffer := TopazBeginBufferedPaint(DC, @Bounds, TPZ_BPBF_TOPDOWNDIB, @Params, BufferDC);

        if Buffer = 0 then
          raise EInvalidOperation.Create(
              TopazMessage(tmCannotBufferTransparentNativeControl));

        try
          SetDCBrushColor(BufferDC, Win32CaptureBackground);
          if FillRect(BufferDC, Bounds, HBRUSH(GetStockObject(TPZ_DC_BRUSH))) = 0 then
            RaiseLastOSError;
          OldFont := SelectObject(BufferDC, Data^.Font);
          try
            SetBkMode(BufferDC, TRANSPARENT);
            if weDark in AElement^.Window^.Effects then
              SetTextColor(BufferDC, $F0F0F0)
            else if Length(AElement^.Properties.Text.Parts) > 0 then
              SetTextColor(BufferDC, TopazToColorRef(AElement^.Properties.Text.Parts[0].Color))
            else
              SetTextColor(BufferDC, GetSysColor(COLOR_BTNTEXT));
            SendMessageW(AElement^.Base.Handle, WM_PRINTCLIENT, WPARAM(BufferDC),
              PRF_CLIENT);
          finally
            SelectObject(BufferDC, OldFont);
          end;

          OleCheck(TopazGetBufferedPaintBits(Buffer, Bits, RowPixels));
          {$push}{$R-}{$Q-}
          for Y := 0 to Bounds.Height - 1 do begin
            Source := PLongWord(PtrUInt(Bits) + PtrUInt(SizeInt(Y) * RowPixels * SizeOf(DWORD)));
            Target := @BlackPixels[SizeInt(Y) * Bounds.Width];
            if Pass = 0 then
              Move(Source^, Target^, Bounds.Width * SizeOf(DWORD))
            else begin
              Output := @Pixels[SizeInt(Y) * Bounds.Width];
              for X := 0 to Bounds.Width - 1 do begin
                Black := Target[X];
                White := Source[X];
                Difference := 0;
                for Channel := 0 to 2 do begin
                  Alpha := Integer((White shr (Channel * 8)) and $FF) -
                    Integer((Black shr (Channel * 8)) and $FF);
                  if Alpha > 0 then
                    Inc(Difference, Alpha);
                end;
                Alpha := 255 - (Difference + 1) div 3;
                Pixel := DWORD(Alpha) shl 24;
                for Channel := 0 to 2 do begin
                  Difference := Integer((Black shr (Channel * 8)) and $FF);
                  if Difference > Alpha then
                    Difference := Alpha;
                  Pixel := Pixel or (DWORD(Difference) shl (Channel * 8));
                end;
                Output[X] := Pixel;
              end;
            end;
          end;
          {$pop}
        finally
          OleCheck(TopazEndBufferedPaint(Buffer, False));
        end;
      end;
    finally
      Win32CaptureBackground := SavedBackground;
      Data^.Capturing := False;
      ReleaseDC(AElement^.Base.Handle, DC);
    end;

    FillChar(Props, SizeOf(Props), 0);
    Props.pixelFormat.format := DXGI_FORMAT_B8G8R8A8_UNORM;
    Props.pixelFormat.alphaMode := D2D1_ALPHA_MODE_PREMULTIPLIED;
    Props.dpiX := 96;
    Props.dpiY := 96;
    Size.width := Bounds.Width;
    Size.height := Bounds.Height;
    Data^.PreviousCompositionBitmap := nil;

    if Data^.AnimateComposition and Win32ControlAnimates(AElement) and
      Assigned(Data^.CompositionBitmap) and
      (Data^.CompositionWidth = Bounds.Width) and
      (Data^.CompositionHeight = Bounds.Height) then begin
      Data^.PreviousCompositionBitmap := Data^.CompositionBitmap;
      Data^.CompositionBitmap := nil;
      Data^.AnimationStarted := GetTickCount64;
      if SetTimer(AElement^.Base.Handle, TPZ_BUTTON_ANIMATION_TIMER, 15, nil) = 0 then
        RaiseLastOSError;
    end;

    Data^.AnimateComposition := False;
    if Assigned(Data^.CompositionBitmap) and
      (Data^.CompositionWidth = Bounds.Width) and
      (Data^.CompositionHeight = Bounds.Height) then
      OleCheck(Data^.CompositionBitmap.CopyFromMemory(nil, @Pixels[0],
        Bounds.Width * SizeOf(DWORD)))
    else begin
      Data^.CompositionBitmap := nil;
      OleCheck(ATarget.CreateBitmap(Size, @Pixels[0], Bounds.Width * SizeOf(DWORD),
        Props, Data^.CompositionBitmap));
    end;

    Data^.CompositionWidth := Bounds.Width;
    Data^.CompositionHeight := Bounds.Height;
    Data^.CompositionDirty := False;
  end;

  ATarget.DrawBitmap(Data^.CompositionBitmap, @ABounds, 1,
    D2D1_BITMAP_INTERPOLATION_MODE_NEAREST_NEIGHBOR, nil);

  if Assigned(Data^.PreviousCompositionBitmap) then begin
    Progress := Math.Min(1.0, (GetTickCount64 - Data^.AnimationStarted) / 140);
    ATarget.DrawBitmap(Data^.PreviousCompositionBitmap, @ABounds, 1 - Progress,
      D2D1_BITMAP_INTERPOLATION_MODE_NEAREST_NEIGHBOR, nil);
  end;
end;

procedure Win32ExcludeNativeControls(AWindow: PTopazUIWindow);
var
  Target: ID2D1DeviceContext;
  Transform: TD2D1_MATRIX_3X2_F;
  Identity: TD2D1_MATRIX_3X2_F;
  DpiX, DpiY: Single;
  I: SizeInt;
  Damage: TRect;
  Found: Boolean;

  procedure Walk(AElement: PTopazUIElement);
  var
    Bounds, Page, Item, Intersection: TRect;
    Origin, ChildOrigin: TPoint;
    Clip, NativeClip: TD2D1_RECT_F;
    J, TabIndex, TabCount, SelectedTab, TabOverhang: SizeInt;
    Child: HWND;
    Data: PTopazWin32ElementData;

    procedure ClearNativeRect(const ARect: TD2D1_RECT_F);
    var
      VisibleRect: TD2D1_RECT_F;
    begin
      VisibleRect := TD2D1_RECT_F.Create(
        Math.Max(ARect.left, NativeClip.left), Math.Max(ARect.top, NativeClip.top),
        Math.Min(ARect.right, NativeClip.right), Math.Min(ARect.bottom, NativeClip.bottom));
      if (VisibleRect.right <= VisibleRect.left) or
        (VisibleRect.bottom <= VisibleRect.top) then
        exit;
      Target.PushAxisAlignedClip(VisibleRect, D2D1_ANTIALIAS_MODE_ALIASED);
      try
        Target.Clear(ColorF(0, 0, 0, 0));
      finally
        Target.PopAxisAlignedClip;
      end;
    end;
  begin
    if not AElement^.Properties.Visible or
      (AElement^.Properties.Style.Display = udNone) then
      exit;
    if (AElement^.Properties.Kind = ekNative) and
      (AElement^.Base.Handle <> 0) then begin
      Found := True;
      Data := PTopazWin32ElementData(AElement^.Base.Metadata);
      if (Length(AElement^.Children) = 0) and Assigned(Data) and
        Data^.BoundsValid and not IntersectRect(Intersection, Data^.Bounds, Damage) then
        exit;
    end;
    if (AElement^.Properties.Kind = ekNative) and
      (AElement^.Base.Handle <> 0) and IsWindowVisible(AElement^.Base.Handle) then begin
      Data := PTopazWin32ElementData(AElement^.Base.Metadata);
      if Assigned(Data) and Data^.ClipValid and Data^.Clipped and
        IsRectEmpty(Data^.ClipBounds) and not AElement^.Properties.Container then
        exit;
      if Assigned(Data) and Data^.BoundsValid then begin
        Bounds := Data^.Bounds;
        Origin := Bounds.TopLeft;
      end else begin
        if not GetWindowRect(AElement^.Base.Handle, Bounds) then
          RaiseLastOSError;
        Origin := Bounds.TopLeft;
        if not ScreenToClient(AWindow^.Base.Handle, Origin) then
          RaiseLastOSError;
      end;
      if (Length(AElement^.Children) = 0) and
        not IntersectRect(Intersection,
          Rect(Origin.X, Origin.Y, Origin.X + Bounds.Width, Origin.Y + Bounds.Height),
          Damage) then
        exit;
      Clip := TD2D1_RECT_F.Create(Origin.X * 96 / DpiX, Origin.Y * 96 / DpiY,
        (Origin.X + Bounds.Width) * 96 / DpiX,
        (Origin.Y + Bounds.Height) * 96 / DpiY);
      if AElement^.Properties.Control = ckCombobox then begin
        if not GetWindowRect(AElement^.Base.Handle, Item) then
          RaiseLastOSError;
        Clip.bottom := Math.Min(Clip.bottom, (Origin.Y + Item.Height) * 96 / DpiY);
      end;
      NativeClip := Clip;
      if Assigned(Data) and Data^.ClipValid and Data^.Clipped then begin
        NativeClip.left := Math.Max(Clip.left, (Origin.X + Data^.ClipBounds.Left) * 96 / DpiX);
        NativeClip.top := Math.Max(Clip.top, (Origin.Y + Data^.ClipBounds.Top) * 96 / DpiY);
        NativeClip.right := Math.Min(Clip.right, (Origin.X + Data^.ClipBounds.Right) * 96 / DpiX);
        NativeClip.bottom := Math.Min(Clip.bottom, (Origin.Y + Data^.ClipBounds.Bottom) * 96 / DpiY);
      end;
      if (NativeClip.right <= NativeClip.left) or
        (NativeClip.bottom <= NativeClip.top) then
        exit;
      if AElement^.Properties.Control = ckTabView then begin
        if Assigned(Data) and Data^.TabClipValid then
          Page := Data^.TabClipPage
        else begin
          Page := Rect(0, 0, Bounds.Width, Bounds.Height);
          SendMessageW(AElement^.Base.Handle, TCM_ADJUSTRECT, 0, LPARAM(@Page));
        end;
        TabCount := SendMessageW(AElement^.Base.Handle, TCM_GETITEMCOUNT, 0, 0);
        SelectedTab := SendMessageW(AElement^.Base.Handle, TCM_GETCURSEL, 0, 0);
        TabOverhang := Ceil(2 * DpiX / 96);
        for TabIndex := 0 to TabCount - 1 do begin
          if SendMessageW(AElement^.Base.Handle, TCM_GETITEMRECT,
            TabIndex, LPARAM(@Item)) = 0 then
            raise EInvalidOperation.Create(TopazMessage(tmCannotRetrieveNativeTabBounds));
          if TabIndex = SelectedTab then
            InflateRect(Item, TabOverhang, TabOverhang);
          ClearNativeRect(TD2D1_RECT_F.Create(
            (Origin.X + Item.Left) * 96 / DpiX,
            (Origin.Y + Math.Max(0, Item.Top)) * 96 / DpiY,
            (Origin.X + Item.Right) * 96 / DpiX,
            (Origin.Y + Math.Min(Page.Top, Item.Bottom)) * 96 / DpiY));
        end;
        Child := GetWindow(AElement^.Base.Handle, GW_CHILD);
        while Child <> 0 do begin
          if IsWindowVisible(Child) then begin
            if not GetWindowRect(Child, Item) then
              RaiseLastOSError;
            ChildOrigin := Item.TopLeft;
            if not ScreenToClient(AWindow^.Base.Handle, ChildOrigin) then
              RaiseLastOSError;
            ClearNativeRect(TD2D1_RECT_F.Create(
              ChildOrigin.X * 96 / DpiX, ChildOrigin.Y * 96 / DpiY,
              (ChildOrigin.X + Item.Width) * 96 / DpiX,
              Math.Min(Origin.Y + Page.Top, ChildOrigin.Y + Item.Height) * 96 / DpiY));
          end;
          Child := GetWindow(Child, GW_HWNDNEXT);
        end;
        ClearNativeRect(TD2D1_RECT_F.Create(Clip.left,
          (Origin.Y + Page.Bottom) * 96 / DpiY, Clip.right, Clip.bottom));
        ClearNativeRect(TD2D1_RECT_F.Create(Clip.left,
          (Origin.Y + Page.Top) * 96 / DpiY,
          (Origin.X + Page.Left) * 96 / DpiX,
          (Origin.Y + Page.Bottom) * 96 / DpiY));
        Clip.left := (Origin.X + Page.Right) * 96 / DpiX;
        Clip.top := (Origin.Y + Page.Top) * 96 / DpiY;
        Clip.bottom := (Origin.Y + Page.Bottom) * 96 / DpiY;
      end;
      if Win32CompositesNativeControl(AElement) then begin
        Target.PushAxisAlignedClip(NativeClip, D2D1_ANTIALIAS_MODE_ALIASED);
        try
          Win32CompositeNativeControl(AElement, Target, Clip);
        finally
          Target.PopAxisAlignedClip;
        end;
      end else
        ClearNativeRect(Clip);
    end;

    for J := 0 to High(AElement^.Children) do
      if IsLaidOut(AElement, AElement^.Children[J], J) then
        Walk(AElement^.Children[J]);
  end;

begin
  Target := PTopazWin32WindowMetadata(AWindow^.Base.Metadata)^.DXContext.D2DContext;
  Damage := PTopazWin32WindowMetadata(AWindow^.Base.Metadata)^.DXContext.PaintRect;
  Target.GetDpi(DpiX, DpiY);
  Target.GetTransform(Transform);
  Identity := PTopazWin32WindowMetadata(AWindow^.Base.Metadata)^.DXContext.PaintTransform;
  Target.SetTransform(Identity);
  Found := False;
  try
    for I := 0 to High(AWindow^.Elements) do
      Walk(AWindow^.Elements[I]);
  finally
    Target.SetTransform(Transform);
  end;
  PTopazWin32WindowMetadata(AWindow^.Base.Metadata)^.HasNativeControls := Found;
end;

procedure Win32SyncScrollbarOverlays(AWindow: PTopazUIWindow); forward;

function Win32ShouldReplay(AElement: PTopazUIElement): Boolean;
var
  Meta: PTopazWin32WindowMetadata;
  Bounds: TTopazUIRect;
  Resized: Boolean;
begin
  Result := False;
  if not Assigned(AElement^.Window) or not AElement^.Properties.ReplayOnResize then
    exit;
  Meta := PTopazWin32WindowMetadata(AElement^.Window^.Base.Metadata);
  if not Assigned(Meta) or not Assigned(Meta^.DXContext.Frame) or Meta^.DXContext.Refreshing or
    not Meta^.DXContext.Painting then
      exit;
  if (AElement^.FShot.Width <= 0) or (AElement^.FShot.Height <= 0) then
    exit;
  Bounds := AElement^.AbsoluteBounds;
  Resized := (Abs(Bounds.Width - AElement^.FShot.Width) > 0.5) or
    (Abs(Bounds.Height - AElement^.FShot.Height) > 0.5);
  if Resized and (Meta^.DXContext.InteractiveResize or (GetKeyState(VK_LBUTTON) < 0)) then begin
    if GetTickCount64 - AElement^.FResizedAt < 200 then
      Meta^.DXContext.Sizing := True;
    AElement^.FResizedAt := GetTickCount64;
  end;
  Result := Meta^.DXContext.Sizing;
end;

procedure Win32DrawReplay(AElement: PTopazUIElement; var ACanvas: TTopazUIElementCanvas);
var
  Meta: PTopazWin32WindowMetadata;
  Source, Target: TD2D1_RECT_F;
  W, H: Double;
  St: PTopazWin32CanvasState;
begin
  Meta := PTopazWin32WindowMetadata(AElement^.Window^.Base.Metadata);
  W := Math.Min(AElement^.FShot.Width, AElement^.Base.Box.Width);
  H := Math.Min(AElement^.FShot.Height, AElement^.Base.Box.Height);
  if (W <= 0) or (H <= 0) then
    exit;
  Source := TD2D1_RECT_F.Create(AElement^.FShot.Left, AElement^.FShot.Top, AElement^.FShot.Left + W,
    AElement^.FShot.Top + H);
  Target := TD2D1_RECT_F.Create(0, 0, W, H);
  St := CanvasState(ACanvas);
  St^.Target.DrawBitmap(Meta^.DXContext.Frame, @Target, 1, D2D1_BITMAP_INTERPOLATION_MODE_NEAREST_NEIGHBOR,
    @Source);
  Source := TD2D1_RECT_F.Create(AElement^.FShot.Left + Math.Min(3, W / 2), AElement^.FShot.Top + Math.Max(0, H - 10),
    AElement^.FShot.Left + Math.Min(3, W / 2) + 0.5, AElement^.FShot.Top + Math.Max(0, H - 10) + 0.5);
  if AElement^.Base.Box.Width > W then begin
    Target := TD2D1_RECT_F.Create(W, 0, AElement^.Base.Box.Width, H);
    St^.Target.DrawBitmap(Meta^.DXContext.Frame, @Target, 1, D2D1_BITMAP_INTERPOLATION_MODE_NEAREST_NEIGHBOR, @Source);
  end;
  if AElement^.Base.Box.Height > H then begin
    Target := TD2D1_RECT_F.Create(0, H, AElement^.Base.Box.Width, AElement^.Base.Box.Height);
    St^.Target.DrawBitmap(Meta^.DXContext.Frame, @Target, 1, D2D1_BITMAP_INTERPOLATION_MODE_NEAREST_NEIGHBOR, @Source);
  end;
  Meta^.DXContext.Replayed := True;
  SetTimer(AElement^.Window^.Base.Handle, WIN_SIZING_TIMER_ID, WIN_SIZING_PAUSE, nil);
end;

procedure Win32PaintElements(AWindow: PTopazUIWindow);
var
  Canvas: TTopazUIElementCanvas;
  St: PTopazWin32CanvasState;
  Client, Dirty: TTopazUIRect;
  Roots: TTopazUIElements;
  I: SizeInt;
  E: PTopazUIElement;
  DpiX, DpiY: Single;
  Damage: TRect;
begin
  if Length(AWindow^.Elements) = 0 then
    exit;

  St := Win32BeginCanvas(AWindow, Canvas);

  if not Assigned(St) then
    exit;

  try
    Client := WindowClientRect(AWindow);
    St^.Target.GetDpi(DpiX, DpiY);
    Damage := PTopazWin32WindowMetadata(AWindow^.Base.Metadata)^.DXContext.PaintRect;
    Dirty := TTopazUIRect.Create(Damage.Left * 96 / DpiX - Client.Left,
      Damage.Top * 96 / DpiY - Client.Top, Damage.Right * 96 / DpiX - Client.Left,
      Damage.Bottom * 96 / DpiY - Client.Top);
    Canvas.Translate(Client.Left, Client.Top);
    Roots := Copy(AWindow^.Elements);

    for I := 0 to High(Roots) do begin
      E := Roots[I];

      if ((E^.Properties.Kind = ekNative) and (E^.Base.Handle <> 0) and
        not E^.Properties.Container) or not E^.Properties.Visible then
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

  with PTopazWin32WindowMetadata(AWindow^.Base.Metadata)^ do begin
    if ElementsChanged or HasNativeControls then
      Win32ExcludeNativeControls(AWindow);
    if ElementsChanged or HasScrollbars then
      Win32SyncScrollbarOverlays(AWindow);
    ElementsChanged := False;
  end;
end;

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

function Win32ElementVisible(AElement: PTopazUIElement): Boolean;
var
  Cur: PTopazUIElement;
begin
  Result := True;
  Cur := AElement;

  while Assigned(Cur) do begin
    if not Cur^.Properties.Visible or (Cur^.Properties.Style.Display = udNone) or
      Cur^.Properties.NativeHidden then
        exit(False);

    if Cur^.ParentType = eptElement then begin
      if (Cur^.ParentElement^.Properties.Control = ckTabView) and
        (ChildIndex(Cur^.ParentElement, Cur) <> Cur^.ParentElement^.Properties.SelectedIndex) then
          exit(False);
      Cur := Cur^.ParentElement
    end else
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
  Quality: DWORD;
  NewFont: HFONT;
  Weight: Integer;
  Italic: DWORD;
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

  Weight := FW_NORMAL;
  Italic := 0;
  if AElement^.Properties.Options.Active and (Length(AElement^.Properties.Text.Parts) > 0) then
  begin
    if AElement^.Properties.Text.Parts[0].Font.Weight >= 600 then
      Weight := FW_BOLD;
    if AElement^.Properties.Text.Parts[0].Font.Style <> fsNormal then
      Italic := 1;
  end;

  if Assigned(AElement^.Window) and
    ((weBlur in AElement^.Window^.Effects) or (weBackdrop in AElement^.Window^.Effects)) and
    Win32CompositesNativeControl(AElement) and
    not ((AElement^.Properties.Control = ckButton) and AElement^.Properties.NativeBorder) then
    Quality := TPZ_ANTIALIASED_QUALITY
  else
    Quality := TPZ_CLEARTYPE_NATURAL_QUALITY;

  if (AData^.Font <> 0) and (AData^.FontHeight = Height) and
    (AData^.FontName = Name) and (AData^.FontQuality = Quality) and
    (AData^.FontWeight = Weight) and (AData^.FontItalic = Italic) then
    exit;

  NewFont := CreateFontW(Height, 0, 0, 0, Weight, Italic, 0, 0, DEFAULT_CHARSET, OUT_DEFAULT_PRECIS,
    CLIP_DEFAULT_PRECIS, Quality, DEFAULT_PITCH or FF_DONTCARE, PWideChar(Name));

  if NewFont = 0 then
    RaiseLastOSError;
  SendMessageW(HWND(AElement^.Base.Handle), WM_SETFONT, WPARAM(NewFont), 1);
  if AData^.Font <> 0 then
    DeleteObject(AData^.Font);

  AData^.Font := NewFont;
  AData^.FontHeight := Height;
  AData^.FontName := Name;
  AData^.FontQuality := Quality;
  AData^.FontWeight := Weight;
  AData^.FontItalic := Italic;
end;

procedure Win32RefreshNativeFonts(AWindow: PTopazUIWindow);
var
  I: SizeInt;

  procedure Walk(E: PTopazUIElement);
  var
    J: SizeInt;
    Data: PTopazWin32ElementData;
  begin
    if (E^.Properties.Kind = ekNative) and (E^.Base.Handle <> 0) and
      Assigned(E^.Base.Metadata) then begin
      Data := PTopazWin32ElementData(E^.Base.Metadata);
      Win32UpdateFont(E, Data);
      Data^.CompositionDirty := True;

      if not Win32ControlAnimates(E) then begin
        KillTimer(E^.Base.Handle, TPZ_BUTTON_ANIMATION_TIMER);
        Data^.PreviousCompositionBitmap := nil;
        Data^.AnimateComposition := False;
      end;
    end;

    for J := 0 to High(E^.Children) do
      Walk(E^.Children[J]);
  end;

begin
  for I := 0 to High(AWindow^.Elements) do
    Walk(AWindow^.Elements[I]);
end;

procedure Win32UpdateNativeTheme(E: PTopazUIElement);
  var
    H, Child: HWND;
    Theme: PWideChar;
    Dark: Boolean;
    Background, Foreground: COLORREF;
    Data: PTopazWin32ElementData;
  begin
    if (E^.Properties.Kind <> ekNative) or (E^.Base.Handle = 0) then
      exit;

    H := E^.Base.Handle;
    Data := PTopazWin32ElementData(E^.Base.Metadata);
    Dark := weDark in E^.Window^.Effects;
    Theme := nil;

    if Dark then begin
      Theme := 'DarkMode_Explorer';
      if E^.Properties.Control = ckCombobox then
        Theme := 'DarkMode_CFD';
      Background := $202020;
      Foreground := $F0F0F0;
    end else begin
      if E^.Properties.Control in [ckListView, ckTreeView] then
        Theme := 'Explorer';
      Background := GetSysColor(COLOR_WINDOW);
      Foreground := GetSysColor(COLOR_WINDOWTEXT);
    end;

    OleCheck(TopazSetWindowTheme(H, Theme, nil));
    Child := GetWindow(H, GW_CHILD);
    while Child <> 0 do begin
      OleCheck(TopazSetWindowTheme(Child, Theme, nil));
      Child := GetWindow(Child, GW_HWNDNEXT);
    end;

    if Assigned(Data) and (Data^.SpinHandle <> 0) then
      OleCheck(TopazSetWindowTheme(Data^.SpinHandle, Theme, nil));

    case E^.Properties.Control of
      ckListView: begin
        SendMessageW(H, LVM_SETBKCOLOR, 0, LPARAM(Background));
        SendMessageW(H, LVM_SETTEXTBKCOLOR, 0, LPARAM(Background));
        SendMessageW(H, LVM_SETTEXTCOLOR, 0, LPARAM(Foreground));
      end;
      ckTreeView: begin
        SendMessageW(H, TVM_SETBKCOLOR, 0, LPARAM(Background));
        SendMessageW(H, TVM_SETTEXTCOLOR, 0, LPARAM(Foreground));
      end;
    end;

    if Assigned(Data) then
      Data^.CompositionDirty := True;
  end;

  procedure Win32RefreshNativeThemes(AWindow: PTopazUIWindow);
  var
    I: SizeInt;

    procedure Walk(E: PTopazUIElement);
    var
      J: SizeInt;
    begin
      Win32UpdateNativeTheme(E);
      for J := 0 to High(E^.Children) do
        Walk(E^.Children[J]);
    end;
  begin
    for I := 0 to High(AWindow^.Elements) do
      Walk(AWindow^.Elements[I]);
  end;

function Win32DrawComboItem(AParam: LPARAM): Boolean; forward;

function Win32BorderlessControlProc(AHandle: HWND; AMessage: UINT;
  AWParam: WPARAM; ALParam: LPARAM; ASubclassID: UINT_PTR;
  AReference: DWORD_PTR): LRESULT; stdcall;
var
  E: PTopazUIElement;
  Data: PTopazWin32ElementData;
  DC: HDC;
  Paint: TPaintStruct;
  Bounds, TextRect: TRect;
  Text: UnicodeString;
  OldFont, OldPen: HGDIOBJ;
  Pen: HPEN;
  SavedDC, Size, X, Y, State: Integer;
  Item: TDrawItemStruct;
begin
  E := Win32ElementFromHandle(AHandle);
  if Assigned(E) and (E^.Properties.Control in [ckButton, ckCombobox]) and
    not E^.Properties.NativeBorder then begin
    if AMessage = WM_ERASEBKGND then
      exit(1);
    if (AMessage = WM_PAINT) or (AMessage = WM_PRINTCLIENT) then begin
      Data := PTopazWin32ElementData(E^.Base.Metadata);
      if AMessage = WM_PAINT then
        DC := BeginPaint(AHandle, Paint)
      else
        DC := HDC(AWParam);
      SavedDC := SaveDC(DC);
      try
        GetClientRect(AHandle, Bounds);
        if E^.Properties.Control = ckCombobox then
          Bounds.Bottom := Math.Min(Bounds.Bottom,
            Round(E^.Base.Box.Height * E^.Window^.PPI / 96));

        if E^.Properties.Control = ckButton then
          SendMessageW(GetParent(AHandle), WM_CTLCOLORBTN, WPARAM(DC), LPARAM(AHandle))
        else if weDark in E^.Window^.Effects then
          SetBkColor(DC, $202020)
        else
          SetBkColor(DC, GetSysColor(COLOR_WINDOW));

        SetDCBrushColor(DC, GetBkColor(DC));
        FillRect(DC, Bounds, HBRUSH(GetStockObject(TPZ_DC_BRUSH)));
        SetBkMode(DC, TRANSPARENT);

        if E^.Properties.Enabled and (weDark in E^.Window^.Effects) then
          SetTextColor(DC, $F0F0F0)
        else if E^.Properties.Enabled then
          SetTextColor(DC, GetSysColor(COLOR_WINDOWTEXT))
        else
          SetTextColor(DC, GetSysColor(COLOR_GRAYTEXT));

        OldFont := SelectObject(DC, Data^.Font);
        try
          TextRect := Bounds;
          Inc(TextRect.Left, 4);
          Dec(TextRect.Right, 4);
          Size := Math.Max(1, Round(16 * E^.Window^.PPI / 96));

          if E^.Properties.Control = ckCombobox then begin
            Dec(TextRect.Right, Size + 4);

            if E^.Properties.OwnerDraw then begin
              FillChar(Item, SizeOf(Item), 0);
              Item.CtlType := ODT_COMBOBOX;
              Item.hwndItem := AHandle;
              Item.hDC := DC;
              Item.rcItem := TextRect;
              State := SendMessageW(AHandle, CB_GETCURSEL, 0, 0);
              Item.itemID := UINT(-1);

              if State >= 0 then
                Item.itemID := State;

              Item.itemState := ODS_COMBOBOXEDIT;
              if not E^.Properties.Enabled then
                Item.itemState := Item.itemState or ODS_DISABLED;

              Win32DrawComboItem(LPARAM(@Item));
            end else begin
              Text := Win32GetText(AHandle);
              DrawTextW(DC, PWideChar(Text), Length(Text), TextRect,
                DT_SINGLELINE or DT_VCENTER or DT_END_ELLIPSIS or DT_NOPREFIX);
            end;

            X := Bounds.Right - Size div 2 - 6;
            Y := Bounds.Height div 2;
            Pen := CreatePen(PS_SOLID, 1, GetTextColor(DC));
            if Pen = 0 then
              RaiseLastOSError;

            OldPen := SelectObject(DC, Pen);
            try
              MoveToEx(DC, X - 3, Y - 1, nil);
              LineTo(DC, X, Y + 2);
              LineTo(DC, X + 3, Y - 1);
            finally
              SelectObject(DC, OldPen);
              DeleteObject(Pen);
            end;
          end else begin
            State := SendMessageW(AHandle, BM_GETSTATE, 0, 0);

            if (State and BST_PUSHED) <> 0 then
              OffsetRect(TextRect, 1, 1);
            if Data^.Images <> 0 then begin
              if not ImageList_Draw(Data^.Images, 0, DC,
                TextRect.Left, (Bounds.Height - Size) div 2, ILD_TRANSPARENT) then
                raise EInvalidOperation.Create(TopazMessage(tmCannotDrawButtonImage));
              Inc(TextRect.Left, Size + 4);
            end;

            Text := E^.GetText;
            DrawTextW(DC, PWideChar(Text), Length(Text), TextRect,
              DT_SINGLELINE or DT_VCENTER or DT_CENTER or DT_END_ELLIPSIS);
          end;

          if GetFocus = AHandle then
            DrawFocusRect(DC, TextRect);
        finally
          SelectObject(DC, OldFont);
        end;
      finally
        RestoreDC(DC, SavedDC);
        if AMessage = WM_PAINT then
          EndPaint(AHandle, Paint);
      end;
      exit(0);
    end;
  end;
  Result := TopazDefSubclassProc(AHandle, AMessage, AWParam, ALParam);
  E := Win32ElementFromHandle(AHandle);

  if Assigned(E) and (E^.Properties.Control in [ckButton, ckCombobox]) and
    not E^.Properties.NativeBorder then
    case AMessage of
      WM_SETFOCUS, WM_KILLFOCUS, WM_ENABLE, WM_LBUTTONDOWN, WM_LBUTTONUP,
      WM_KEYDOWN, WM_KEYUP, CB_SETCURSEL, CB_SHOWDROPDOWN, BM_SETSTATE:
        if not InvalidateRect(AHandle, nil, False) then
          RaiseLastOSError;
    end;
end;

procedure Win32RepairControlAlpha(AHandle: HWND; AComposited: Boolean);
var
  DC, BufferDC: HDC;
  Buffer: THandle;
  Bounds: TRect;
  Params: TTopazWin32BufferedPaintParams;
  E: PTopazUIElement;
  Glass: Boolean;
begin
  if not GetWindowRect(AHandle, Bounds) then
    RaiseLastOSError;

  Bounds := Rect(0, 0, Bounds.Width, Bounds.Height);
  if IsRectEmpty(Bounds) then
    exit;

  DC := GetWindowDC(AHandle);
  if DC = 0 then
    RaiseLastOSError;

  try
    if AComposited then begin
      E := Win32ElementFromHandle(AHandle);
      if not Assigned(E) then
        raise EInvalidOperation.Create(
            TopazMessage(tmCannotResolveCompositedNativeControl));

      Glass := Win32WindowUsesGlass(E^.Window);
      if not Glass then begin
        SetDCBrushColor(DC, Win32ControlBackground(E));
        if FillRect(DC, Bounds, HBRUSH(GetStockObject(TPZ_DC_BRUSH))) = 0 then
          RaiseLastOSError;
        exit;
      end;
    end;

    FillChar(Params, SizeOf(Params), 0);
    Params.Size := SizeOf(Params);
    Params.Flags := $0004;
    Buffer := TopazBeginBufferedPaint(DC, @Bounds, TPZ_BPBF_TOPDOWNDIB, @Params, BufferDC);
    if Buffer = 0 then
      raise EInvalidOperation.Create(TopazMessage(tmCannotBufferNativeControlAlpha));
    try
      if AComposited then begin
        if FillRect(BufferDC, Bounds, HBRUSH(GetStockObject(BLACK_BRUSH))) = 0 then
          RaiseLastOSError;
        OleCheck(TopazBufferedPaintSetAlpha(Buffer, nil, 0));
      end else begin
        if not BitBlt(BufferDC, 0, 0, Bounds.Width, Bounds.Height, DC, 0, 0, SRCCOPY) then
          RaiseLastOSError;
        OleCheck(TopazBufferedPaintSetAlpha(Buffer, nil, 255));
      end;
    except
      TopazEndBufferedPaint(Buffer, False);
      raise;
    end;

    OleCheck(TopazEndBufferedPaint(Buffer, True));
  finally
    ReleaseDC(AHandle, DC);
  end;
end;

procedure Win32PaintDarkTabs(E: PTopazUIElement);
var
  DC: HDC;
  Paint: TPaintStruct;
  Bounds, Item: TRect;
  I, Selected: Integer;
  Text: UnicodeString;
  OldFont: HGDIOBJ;
begin
  DC := BeginPaint(E^.Base.Handle, Paint);
  try
    if not GetClientRect(E^.Base.Handle, Bounds) then
      RaiseLastOSError;
    SetDCBrushColor(DC, $202020);

    if FillRect(DC, Bounds, HBRUSH(GetStockObject(TPZ_DC_BRUSH))) = 0 then
      RaiseLastOSError;
    OldFont := SelectObject(DC, PTopazWin32ElementData(E^.Base.Metadata)^.Font);

    try
      SetBkMode(DC, TRANSPARENT);
      Selected := SendMessageW(E^.Base.Handle, TCM_GETCURSEL, 0, 0);

      for I := 0 to High(E^.Properties.Items) do begin
        if SendMessageW(E^.Base.Handle, TCM_GETITEMRECT, I, LPARAM(@Item)) = 0 then
          raise EInvalidOperation.Create(TopazMessage(tmCannotRetrieveDarkTabBounds));

        if I = Selected then
          SetDCBrushColor(DC, $404040)
        else
          SetDCBrushColor(DC, $282828);
        if FillRect(DC, Item, HBRUSH(GetStockObject(TPZ_DC_BRUSH))) = 0 then
          RaiseLastOSError;
        if E^.Properties.Enabled then
          SetTextColor(DC, $F0F0F0)
        else
          SetTextColor(DC, $808080);

        Text := E^.Properties.Items[I];
        DrawTextW(DC, PWideChar(Text), Length(Text), Item,
          DT_SINGLELINE or DT_VCENTER or DT_CENTER or DT_END_ELLIPSIS or DT_NOPREFIX);

        if (I = Selected) and (GetFocus = E^.Base.Handle) then begin
          InflateRect(Item, -3, -3);
          DrawFocusRect(DC, Item);
        end;
      end;
    finally
      SelectObject(DC, OldFont);
    end;
  finally
    EndPaint(E^.Base.Handle, Paint);
  end;
end;

{$i topaz.ui.windows.scrollbars.inc}

function Win32NativeControlProc(AHandle: HWND; AMessage: UINT;
  AWParam: WPARAM; ALParam: LPARAM; ASubclassID: UINT_PTR;
  AReference: DWORD_PTR): LRESULT; stdcall;
var
  E: PTopazUIElement;
  Data: PTopazWin32ElementData;
  Paint: TPaintStruct;
  Bounds: TRect;
  Tracking: TTrackMouseEvent;
  KeyEvent: TTopazUIEvent;

  procedure InvalidateComposition(ADirty: Boolean = True);
  var
    Origin: TPoint;
  begin
    if ADirty then
      Data^.CompositionDirty := True;
    if Data^.Updating or not IsWindowVisible(AHandle) then
      exit;
    PTopazWin32WindowMetadata(E^.Window^.Base.Metadata)^.CompositionPending := True;
    if Data^.BoundsValid then
      Bounds := Data^.Bounds
    else begin
      if not GetWindowRect(AHandle, Bounds) then
        RaiseLastOSError;
      Origin := Bounds.TopLeft;
      if not ScreenToClient(E^.Window^.Base.Handle, Origin) then
        RaiseLastOSError;
      OffsetRect(Bounds, Origin.X - Bounds.Left, Origin.Y - Bounds.Top);
    end;
    PTopazWin32WindowMetadata(E^.Window^.Base.Metadata)^.DXContext.Invalidate(Bounds, True);
  end;
begin
  E := Win32ElementFromHandle(AHandle);
  if Assigned(E) then begin
    if (AMessage = WM_NCHITTEST) and E^.Properties.HitTransparent then
      exit(HTTRANSPARENT);
    if Win32ForwardScrollbarMouse(E, AMessage, AWParam) then
      exit(0);
    if (E^.Properties.Control in [ckTextbox, ckSpinEdit]) and
      ((AMessage = WM_KEYDOWN) or (AMessage = WM_KEYUP)) then begin
      if AMessage = WM_KEYDOWN then
        KeyEvent := TTopazUIEvent.Create(uieKeyDown, E)
      else
        KeyEvent := TTopazUIEvent.Create(uieKeyUp, E);
      KeyEvent.KeyCode := AWParam;
      if AMessage = WM_KEYDOWN then
        KeyEvent.Text := Win32KeyText(AWParam);
      Win32FillModifiers(KeyEvent);
      if E^.Dispatch(@KeyEvent) then
        exit(0);
    end;
    if (AMessage = WM_CHAR) and (E^.Properties.Control in [ckTextbox, ckSpinEdit]) and
      not E^.Properties.Multiline and ((AWParam = 13) or (AWParam = 27)) then
        exit(0);
    Data := PTopazWin32ElementData(E^.Base.Metadata);
    if (E^.Properties.Control = ckTabView) and (weDark in E^.Window^.Effects) then
      case AMessage of
        WM_ERASEBKGND: exit(1);
        WM_PAINT: begin
          Win32PaintDarkTabs(E);
          if Win32WindowUsesGlass(E^.Window) then
            Win32RepairControlAlpha(AHandle, False);
          exit(0);
        end;
      end;
    if Assigned(Data) and Data^.Capturing then begin
      if AMessage = WM_ERASEBKGND then
        exit(1);
      exit(Win32BorderlessControlProc(AHandle, AMessage, AWParam, ALParam,
        ASubclassID, AReference));
    end;
    if Assigned(Data) and (AMessage = WM_TIMER) and
      (AWParam = TPZ_BUTTON_ANIMATION_TIMER) then begin
      if not IsWindowVisible(AHandle) or
        not Win32ControlAnimates(E) or
        (GetTickCount64 - Data^.AnimationStarted >= 140) then begin
        KillTimer(AHandle, TPZ_BUTTON_ANIMATION_TIMER);
        Data^.PreviousCompositionBitmap := nil;
      end;
      InvalidateComposition(False);
      exit(0);
    end;
    if Assigned(Data) and Win32CompositesNativeControl(E) and
      (E^.Properties.Control in [ckButton, ckCheckbox, ckRadio]) then begin
      if (AMessage = WM_MOUSEMOVE) and not Data^.MouseInside then begin
        Data^.MouseInside := True;
        FillChar(Tracking, SizeOf(Tracking), 0);
        Tracking.cbSize := SizeOf(Tracking);
        Tracking.dwFlags := TME_LEAVE;
        Tracking.hwndTrack := AHandle;
        if not TopazTrackMouseEvent(Tracking) then
          RaiseLastOSError;
        Data^.AnimateComposition := Win32ControlAnimates(E);
        InvalidateComposition;
      end;
      case AMessage of
        WM_MOUSELEAVE, WM_LBUTTONDOWN, WM_LBUTTONUP, WM_SETFOCUS, WM_KILLFOCUS,
        BM_SETCHECK, BM_SETSTATE:
          begin
            if AMessage = WM_MOUSELEAVE then
              Data^.MouseInside := False;
            Data^.AnimateComposition := Win32ControlAnimates(E);
          end;
      end;
    end;
    if Assigned(Data) and Win32CompositesNativeControl(E) then
      case AMessage of
        WM_ERASEBKGND: exit(1);
        WM_NCPAINT: exit(0);
        WM_PAINT: begin
          BeginPaint(AHandle, Paint);
          try
            Win32RepairControlAlpha(AHandle, True);
          finally
            EndPaint(AHandle, Paint);
          end;
          InvalidateComposition;
          exit(0);
        end;
      end;
  end;
  Result := Win32BorderlessControlProc(AHandle, AMessage, AWParam, ALParam,
    ASubclassID, AReference);
  case AMessage of
    WM_PAINT, WM_NCPAINT, WM_ERASEBKGND, WM_SETTEXT, WM_ENABLE, WM_TIMER,
    WM_SETFOCUS, WM_KILLFOCUS, WM_LBUTTONDOWN, WM_LBUTTONUP,
    WM_MOUSELEAVE, WM_KEYDOWN, WM_KEYUP, BM_SETCHECK, BM_SETSTATE,
    WM_SIZE, WM_SETFONT, WM_STYLECHANGED, WM_THEMECHANGED, WM_UPDATEUISTATE,
    TPZ_TBM_SETPOS, TPZ_TBM_SETRANGE, WM_CHAR, WM_MOUSEMOVE, WM_LBUTTONDBLCLK,
    WM_PASTE, WM_CUT, WM_CLEAR, WM_UNDO, EM_SETSEL, EM_REPLACESEL:
      begin
        if (AMessage = WM_MOUSEMOVE) and ((AWParam and MK_LBUTTON) = 0) then
          exit;
        E := Win32ElementFromHandle(AHandle);
        if not Assigned(E) then
          exit;

        Data := PTopazWin32ElementData(E^.Base.Metadata);

        if not Assigned(Data) or Data^.RepairingAlpha then
          exit;
        if Win32CompositesNativeControl(E) then begin
          if AMessage <> WM_SIZE then
            InvalidateComposition;
          exit;
        end;
        if not Win32WindowUsesGlass(E^.Window) or
          not IsWindowVisible(AHandle) or Data^.Updating then
            exit;

        case AMessage of
          WM_SIZE, WM_SETFONT, WM_STYLECHANGED, WM_THEMECHANGED, WM_UPDATEUISTATE:
            exit;
        end;

        Data^.RepairingAlpha := True;
        try
          Win32RepairControlAlpha(AHandle, Win32CompositesNativeControl(E));
        finally
          Data^.RepairingAlpha := False;
        end;
      end;
  end;
end;

procedure Win32SetButtonImageList(H: HWND; AImages: HIMAGELIST; APosition: Integer);
var
  Images: TTopazWin32ButtonImages;
begin
  FillChar(Images, SizeOf(Images), 0);
  Images.Images := AImages;
  Images.Margin := Rect(4, 2, 4, 2);
  case APosition of
    1: Images.Align := 1;
    2: Images.Align := 2;
    3: Images.Align := 3;
  else
    Images.Align := 0;
  end;
  SendMessageW(H, $1602, 0, LPARAM(@Images));
end;

procedure Win32ToggleStyle(H: HWND; AClear, ASet: DWORD);
var
  Old, New: DWORD;
begin
  Old := DWORD(GetWindowLong(H, GWL_STYLE));
  New := (Old and not AClear) or ASet;
  if New <> Old then begin
    SetWindowLong(H, GWL_STYLE, LONG(New));
    InvalidateRect(H, nil, True);
  end;
end;

procedure Win32ApplyHint(AElement: PTopazUIElement; AData: PTopazWin32ElementData);
var
  Info: TTOOLINFOW;
  H: HWND;
begin
  H := HWND(AElement^.Base.Handle);
  with AElement^.Properties.Options do begin
    if Hint = AData^.HintText then
      exit;
    FillChar(Info, SizeOf(Info), 0);
    Info.cbSize := SizeOf(Info) - SizeOf(Pointer);
    Info.uFlags := TTF_IDISHWND or TTF_SUBCLASS;
    Info.hwnd := GetParent(H);
    Info.uId := UINT_PTR(H);
    Info.lpszText := PWideChar(Hint);
    if AData^.HintWindow = 0 then begin
      AData^.HintWindow := CreateWindowExW(WS_EX_TOPMOST, 'tooltips_class32', nil,
        WS_POPUP or TTS_ALWAYSTIP or TTS_NOPREFIX, 0, 0, 0, 0, GetParent(H), 0, HINSTANCE, nil);
      if AData^.HintWindow = 0 then
        exit;
      SendMessageW(AData^.HintWindow, TTM_ADDTOOLW, 0, LPARAM(@Info));
      SendMessageW(AData^.HintWindow, TTM_SETMAXTIPWIDTH, 0, 420);
    end else
      SendMessageW(AData^.HintWindow, TTM_UPDATETIPTEXTW, 0, LPARAM(@Info));
    AData^.HintText := Hint;
  end;
end;

procedure Win32ApplyOptions(AElement: PTopazUIElement; AData: PTopazWin32ElementData);
var
  H: HWND;
  Flag: DWORD;
  Position, I: Integer;
  Format: TFormatSettings;
  Shown: UnicodeString;
begin
  with AElement^.Properties do begin
    if not Options.Active then
      exit;
    H := HWND(AElement^.Base.Handle);
    Win32ApplyHint(AElement, AData);
    case Control of
      ckButton, ckCheckbox, ckRadio: begin
        Flag := 0;
        if Options.TextAlign = 'left' then
          Flag := BS_LEFT
        else if Options.TextAlign = 'center' then
          Flag := BS_CENTER
        else if Options.TextAlign = 'right' then
          Flag := BS_RIGHT;
        Win32ToggleStyle(H, BS_CENTER, Flag);
        if Control = ckButton then begin
          if Options.IconOnly and (Image <> nil) then
            SetWindowTextW(H, '');
          if (AData^.Images <> 0) and (AData^.ImagePosition <> Options.ImagePosition) then begin
            Position := 0;
            if Options.ImagePosition = 'right' then
              Position := 1
            else if Options.ImagePosition = 'top' then
              Position := 2
            else if Options.ImagePosition = 'bottom' then
              Position := 3;
            Win32SetButtonImageList(H, AData^.Images, Position);
            AData^.ImagePosition := Options.ImagePosition;
          end;
        end else begin
          if Options.TextOnLeft then
            Win32ToggleStyle(H, 0, BS_LEFTTEXT)
          else
            Win32ToggleStyle(H, BS_LEFTTEXT, 0);
          if Control = ckCheckbox then
            if Options.Indeterminate then begin
              Win32ToggleStyle(H, $F, BS_3STATE);
              SendMessageW(H, BM_SETCHECK, BST_INDETERMINATE, 0);
            end else begin
              Win32ToggleStyle(H, $F, BS_AUTOCHECKBOX);
              SendMessageW(H, BM_SETCHECK, IfThen(Checked, BST_CHECKED, BST_UNCHECKED), 0);
            end;
        end;
      end;
      ckTextbox, ckSpinEdit: begin
        SendMessageW(H, EM_SETREADONLY, Ord(Options.ReadOnly), 0);
        Flag := ES_LEFT;
        if Options.TextAlign = 'center' then
          Flag := ES_CENTER
        else if Options.TextAlign = 'right' then
          Flag := ES_RIGHT;
        Win32ToggleStyle(H, ES_CENTER or ES_RIGHT, Flag);
        if (Control = ckSpinEdit) and (Options.Decimals >= 0) then begin
          Format := DefaultFormatSettings;
          Shown := UnicodeString(FloatToStrF(Value, ffFixed, 15, Math.Min(10, Options.Decimals), Format));
          if (GetFocus <> H) and (Win32GetText(H) <> Shown) then
            SetWindowTextW(H, PWideChar(Shown));
        end;
        if (Control = ckSpinEdit) and (AData^.SpinHandle <> 0) then
          EnableWindow(AData^.SpinHandle, Enabled and not Options.ReadOnly);
      end;
      ckSlider: begin
        if Options.Vertical then
          Win32ToggleStyle(H, 0, TBS_VERT)
        else
          Win32ToggleStyle(H, TBS_VERT, 0);
        SendMessageW(H, TBM_CLEARTICS, 1, 0);
        if Options.TickCount >= 2 then begin
          Win32ToggleStyle(H, TBS_NOTICKS, 0);
          for I := 1 to Math.Min(Options.TickCount, 200) - 2 do
            SendMessageW(H, TBM_SETTIC, 0,
              Round(I * TPZ_SLIDER_STEPS / (Math.Min(Options.TickCount, 200) - 1)));
        end else
          Win32ToggleStyle(H, 0, TBS_NOTICKS);
        if Max > Min then
          SendMessageW(H, TPZ_TBM_SETPOS, 1, Round((TopazUISliderFlip(AElement, Value,
            Options.Inverted xor Options.Vertical) - Min) / (Max - Min) * TPZ_SLIDER_STEPS));
      end;
      ckProgress:
        if Options.Indeterminate then begin
          Win32ToggleStyle(H, 0, PBS_MARQUEE);
          SendMessageW(H, PBM_SETMARQUEE, 1, 30);
        end else if (DWORD(GetWindowLong(H, GWL_STYLE)) and PBS_MARQUEE) <> 0 then begin
          SendMessageW(H, PBM_SETMARQUEE, 0, 0);
          Win32ToggleStyle(H, PBS_MARQUEE, 0);
          SendMessageW(H, TPZ_PBM_SETPOS, Round(Value), 0);
        end;
      ckStatusBar:
        for I := 0 to High(Model.Columns) do begin
          Shown := Model.Columns[I].Text;
          if Options.TextAlign = 'center' then
            Shown := #9 + Shown
          else if Options.TextAlign = 'right' then
            Shown := #9#9 + Shown;
          SendMessageW(H, SB_SETTEXTW, I, LPARAM(PWideChar(Shown)));
        end;
      ckListBox:
        if Options.RowHeight > 0 then begin
          SendMessageW(H, LB_SETITEMHEIGHT, 0, Round(Options.RowHeight * AElement^.Window^.PPI / 96));
          InvalidateRect(H, nil, True);
        end;
      ckTreeView:
        if Options.RowHeight > 0 then
          SendMessageW(H, TVM_SETITEMHEIGHT, Round(Options.RowHeight * AElement^.Window^.PPI / 96), 0);
      ckListView: begin
        SendMessageW(H, LVM_SETEXTENDEDLISTVIEWSTYLE, LVS_EX_GRIDLINES,
          IfThen(Options.ShowGrid, LVS_EX_GRIDLINES, 0));
        if Options.HideHeader then
          Win32ToggleStyle(H, 0, LVS_NOCOLUMNHEADER)
        else
          Win32ToggleStyle(H, LVS_NOCOLUMNHEADER, 0);
      end;
    end;
  end;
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
  Style := WS_CHILD or WS_TABSTOP or WS_CLIPSIBLINGS or WS_CLIPCHILDREN;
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
      if AElement^.Properties.Multiline and AElement^.Properties.Password then
        raise EInvalidOperation.Create(
            TopazMessage(tmMultilinePasswordTextBoxesAreNotSupported));
      ClassName := 'EDIT';
      ExStyle := WS_EX_CLIENTEDGE;
      Style := Style or ES_AUTOHSCROLL;

      if AElement^.Properties.Password then
        Style := Style or ES_PASSWORD;

      if AElement^.Properties.Multiline then
        Style := (Style and not DWORD(ES_AUTOHSCROLL)) or ES_MULTILINE or ES_AUTOVSCROLL or ES_WANTRETURN or
          WS_VSCROLL;
    end;
    ckSpinEdit: begin
      ClassName := 'EDIT';
      ExStyle := WS_EX_CLIENTEDGE;
      Style := Style or ES_AUTOHSCROLL;
    end;
    ckListView: begin
      ClassName := 'SysListView32';
      Style := Style or LVS_REPORT or LVS_SINGLESEL or LVS_SHOWSELALWAYS or LVS_SHAREIMAGELISTS;
      ExStyle := WS_EX_CLIENTEDGE;
    end;
    ckTreeView: begin
      ClassName := 'SysTreeView32';
      Style := Style or TVS_HASLINES or TVS_LINESATROOT or TVS_HASBUTTONS or TVS_SHOWSELALWAYS;
      ExStyle := WS_EX_CLIENTEDGE;
    end;
    ckStatusBar: begin
      ClassName := 'msctls_statusbar32';
      Style := (Style and not DWORD(WS_TABSTOP)) or CCS_NOPARENTALIGN or CCS_NORESIZE;
    end;
    ckCombobox: begin
      ClassName := 'COMBOBOX';
      Style := Style or CBS_DROPDOWNLIST or WS_VSCROLL;
      if AElement^.Properties.OwnerDraw then
        Style := Style or CBS_OWNERDRAWFIXED or CBS_HASSTRINGS;
    end;
    ckListBox: begin
      ClassName := 'LISTBOX';
      Style := Style or LBS_NOTIFY or LBS_NOINTEGRALHEIGHT or WS_VSCROLL;
      ExStyle := WS_EX_CLIENTEDGE;
    end;
    ckSlider: begin
      ClassName := 'msctls_trackbar32';
      Style := Style or $10 or TPZ_TBS_TRANSPARENTBKGND;
    end;
    ckProgress: begin
      ClassName := 'msctls_progress32';
      Style := Style and not DWORD(WS_TABSTOP);
    end;
    ckTabView:
      ClassName := 'SysTabControl32';
  else
    exit;
  end;

  H := CreateWindowExW(ExStyle, ClassName, nil, Style, 0, 0, 80, 24, Parent, 0, HINSTANCE, nil);

  if H = 0 then
    RaiseLastOSError;

  New(Data);
  FillChar(Data^, SizeOf(Data^), 0);
  Data^.Multiline := AElement^.Properties.Multiline;
  Data^.Password := AElement^.Properties.Password;
  Data^.OwnerDraw := AElement^.Properties.OwnerDraw;
  Data^.NativeBorder := AElement^.Properties.NativeBorder;
  AElement^.Base.Handle := TTopazUIHandle(H);
  AElement^.Base.Metadata := Data;
  SetPropW(H, TPZ_ELEMENT_PROP, HANDLE(AElement));

  if AElement^.Properties.Control in [ckListView, ckTreeView] then
    OleCheck(TopazSetWindowTheme(H, 'Explorer', nil));
  if not TopazSetWindowSubclass(H, @Win32NativeControlProc, 1, 0) then
    raise EInvalidOperation.Create(TopazMessage(tmCannotSubclassNativeControl));
  if AElement^.Properties.Control = ckListView then
    SendMessageW(H, LVM_SETEXTENDEDLISTVIEWSTYLE, 0,
      LVS_EX_FULLROWSELECT or LVS_EX_DOUBLEBUFFER);
  if AElement^.Properties.Control = ckTreeView then
    SendMessageW(H, TPZ_TVM_SETEXTENDEDSTYLE,
      TPZ_TVS_EX_DOUBLEBUFFER, TPZ_TVS_EX_DOUBLEBUFFER);
  if AElement^.Properties.Control = ckSpinEdit then begin
    Data^.SpinHandle := CreateWindowExW(0, 'msctls_updown32', nil,
      WS_CHILD or WS_CLIPSIBLINGS or UDS_ARROWKEYS, 0, 0, 18, 24, Parent, 0, HINSTANCE, nil);
    if Data^.SpinHandle = 0 then
      RaiseLastOSError;
    SetPropW(Data^.SpinHandle, TPZ_ELEMENT_PROP, HANDLE(AElement));
    if not TopazSetWindowSubclass(Data^.SpinHandle, @Win32NativeControlProc, 1, 0) then
      raise EInvalidOperation.Create(TopazMessage(tmCannotSubclassNativeSpinControl));
    SendMessageW(Data^.SpinHandle, UDM_SETBUDDY, H, 0);
    SendMessageW(Data^.SpinHandle, UDM_SETRANGE32, 0, 100);
    SendMessageW(Data^.SpinHandle, UDM_SETPOS32, 0, 50);
  end;
  if AElement^.Properties.Control = ckTabView then
    if not SetWindowPos(H, HWND_BOTTOM, 0, 0, 0, 0,
      SWP_NOMOVE or SWP_NOSIZE or SWP_NOACTIVATE) then
        RaiseLastOSError;

  Win32UpdateNativeTheme(AElement);
  if AElement^.Properties.Control in [ckTextbox, ckListBox, ckListView, ckTreeView] then
    Win32StyleScrollbars(H, AElement);
  NativeUpdate(AElement);
end;

procedure NativeDestroy(AElement: PTopazUIElement);
var
  Data: PTopazWin32ElementData;
begin
  Data := PTopazWin32ElementData(AElement^.Base.Metadata);

  if Assigned(Data) and (Data^.HintWindow <> 0) then begin
    DestroyWindow(Data^.HintWindow);
    Data^.HintWindow := 0;
  end;
  if Assigned(Data) and (Data^.SpinHandle <> 0) then begin
    RemovePropW(Data^.SpinHandle, TPZ_ELEMENT_PROP);
    DestroyWindow(Data^.SpinHandle);
    Data^.SpinHandle := 0;
  end;
  if AElement^.Base.Handle <> 0 then begin
    KillTimer(HWND(AElement^.Base.Handle), TPZ_BUTTON_ANIMATION_TIMER);
    RemovePropW(HWND(AElement^.Base.Handle), TPZ_ELEMENT_PROP);
    DestroyWindow(HWND(AElement^.Base.Handle));
    AElement^.Base.Handle := 0;
  end;

  if Assigned(AElement^.Base.Metadata) then begin
    Data := PTopazWin32ElementData(AElement^.Base.Metadata);

    if Data^.Font <> 0 then
      DeleteObject(Data^.Font);

    Data^.FontName := '';
    Data^.TabTitles := nil;
    Data^.ListItems := nil;
    Data^.NodeHandles := nil;

    if Data^.Images <> 0 then
      ImageList_Destroy(Data^.Images);

    Dispose(Data);
    AElement^.Base.Metadata := nil;
  end;
end;

function Win32NativeBounds(AElement: PTopazUIElement): TRect;
var
  Abs: TTopazUIRect;
  S: Double;
  Height: Integer;
begin
  Abs := AElement^.AbsoluteBounds;
  S := AElement^.Window^.PPI / 96;
  Height := Round(AElement^.Base.Box.Height * S);
  if AElement^.Properties.Control = ckCombobox then
    Height += Round(TPZ_COMBO_DROP_HEIGHT * S);
  Result := Rect(Round(Abs.Left * S), Round(Abs.Top * S),
    Round(Abs.Left * S) + Round(AElement^.Base.Box.Width * S),
    Round(Abs.Top * S) + Height);
end;

function Win32NativePositionFlags(AData: PTopazWin32ElementData;
  const ABounds: TRect): UINT;
begin
  Result := SWP_NOZORDER or SWP_NOACTIVATE or SWP_NOCOPYBITS;
  if AData^.BoundsValid then begin
    if (AData^.Bounds.Left = ABounds.Left) and (AData^.Bounds.Top = ABounds.Top) then
      Result := Result or SWP_NOMOVE;
    if (AData^.Bounds.Width = ABounds.Width) and
      (AData^.Bounds.Height = ABounds.Height) then
        Result := Result or SWP_NOSIZE;
  end;
end;

function Win32NativeClipBounds(AElement: PTopazUIElement;
  const ABounds: TRect): TRect;
var
  Cur: PTopazUIElement;
  Bounds: TTopazUIRect;
  ParentClip: TRect;
  Scale: Double;
begin
  Result := ABounds;
  Scale := AElement^.Window^.PPI / 96;
  if AElement^.Properties.Control = ckCombobox then
    Result.Bottom := Math.Min(Result.Bottom,
      Result.Top + Round(AElement^.Base.Box.Height * Scale));
  if not GetClientRect(AElement^.Window^.Base.Handle, ParentClip) then
    RaiseLastOSError;
  if not IntersectRect(Result, Result, ParentClip) then
    exit(Rect(0, 0, 0, 0));

  Cur := AElement;
  while Cur^.ParentType = eptElement do begin
    Cur := Cur^.ParentElement;

    if Cur^.Properties.Style.Overflow = ovVisible then
      continue;

    Bounds := Cur^.AbsoluteBounds;

    if (Cur^.Properties.Control = ckGroupBox) and (ElemText(Cur) <> '') then
      Bounds.Top := Math.Min(Bounds.Bottom, Bounds.Top + InsetTop(Cur));

    ParentClip := Rect(Round(Bounds.Left * Scale), Round(Bounds.Top * Scale),
      Round(Bounds.Right * Scale), Round(Bounds.Bottom * Scale));

    if not IntersectRect(Result, Result, ParentClip) then
      exit(Rect(0, 0, 0, 0));
  end;
end;

procedure Win32ClipNativeControl(AElement: PTopazUIElement; AHandle: HWND;
  const ABounds: TRect; var AClipBounds: TRect; var AClipValid, AClipped: Boolean;
  ARedraw: Boolean = True; AVisibleClip: PRect = nil);
var
  Clip, TabPage: TRect;
  Region, PageRegion: HRGN;
  Clipped, IsTab: Boolean;
  Data: PTopazWin32ElementData;
  ErrorCode: DWORD;
begin
  if Assigned(AVisibleClip) then
    Clip := AVisibleClip^
  else
    Clip := Win32NativeClipBounds(AElement, ABounds);
  IsTab := AElement^.Properties.Control = ckTabView;
  Data := PTopazWin32ElementData(AElement^.Base.Metadata);
  if IsTab then begin
    TabPage := Rect(0, 0, ABounds.Width, ABounds.Height);
    SendMessageW(AHandle, TCM_ADJUSTRECT, 0, LPARAM(@TabPage));
  end;
  Clipped := not EqualRect(Clip, ABounds);
  if IsRectEmpty(Clip) then
    Clip := Rect(0, 0, 0, 0)
  else
    OffsetRect(Clip, -ABounds.Left, -ABounds.Top);
  if AClipValid and (AClipped = Clipped) and
    (not Clipped or EqualRect(AClipBounds, Clip)) and
    (not IsTab or (Data^.TabClipValid and EqualRect(Data^.TabClipPage, TabPage))) then
    exit;
  if Clipped or IsTab then begin
    Region := CreateRectRgn(Clip.Left, Clip.Top, Clip.Right, Clip.Bottom);
    if Region = 0 then
      RaiseLastOSError;
    if IsTab then begin
      PageRegion := CreateRectRgn(TabPage.Left, TabPage.Top, TabPage.Right, TabPage.Bottom);
      if PageRegion = 0 then begin
        ErrorCode := GetLastError;
        DeleteObject(Region);
        RaiseLastOSError(ErrorCode);
      end;
      try
        if CombineRgn(Region, Region, PageRegion, RGN_DIFF) = ERROR then begin
          ErrorCode := GetLastError;
          DeleteObject(Region);
          RaiseLastOSError(ErrorCode);
        end;
      finally
        DeleteObject(PageRegion);
      end;
    end;
    if SetWindowRgn(AHandle, Region, ARedraw) = 0 then begin
      ErrorCode := GetLastError;
      DeleteObject(Region);
      RaiseLastOSError(ErrorCode);
    end;
  end else if SetWindowRgn(AHandle, 0, ARedraw) = 0 then
    RaiseLastOSError;
  AClipBounds := Clip;
  AClipped := Clipped;
  AClipValid := True;
  if IsTab then begin
    Data^.TabClipPage := TabPage;
    Data^.TabClipValid := True;
  end;
end;

procedure Win32SyncNativeLayout(AWindow: PTopazUIWindow; AScrollOnly: Boolean;
  AGeometryOnly: Boolean);
type

  { TPosition }

  TPosition = record
    Element: PTopazUIElement;
    Handle: HWND;
    Spin: Boolean;
    Bounds, Clip: TRect;
    MoveNeeded: Boolean;
  end;
var
  Positions: array of TPosition;
  Count, MoveCount, I: SizeInt;
  Batch: HDWP;
  ErrorCode: DWORD;
  Flags: UINT;
  DeferredPaint, ClipChanged: Boolean;
  Scale: Double;
  Client: TTopazUIRect;
  ClientClip: TRect;
  Damage: TRect;
  DamageValid: Boolean;

  procedure AddDamage(const ABounds: TRect);
  var
    VisibleBounds: TRect;
  begin
    if not IntersectRect(VisibleBounds, ABounds, ClientClip) then
      exit;
    if DamageValid then
      UnionRect(Damage, Damage, VisibleBounds)
    else
      Damage := VisibleBounds;
    DamageValid := True;
  end;

  procedure AddPosition(AElement: PTopazUIElement; AHandle: HWND;
    const ABounds, AClip: TRect; ASpin, AMoveNeeded: Boolean);
  var
    Data: PTopazWin32ElementData;
  begin
    if not DeferredPaint and not AMoveNeeded then
      exit;
    if Count = Length(Positions) then
      SetLength(Positions, Math.Max(16, Count * 2));
    Positions[Count].Element := AElement;
    Positions[Count].Handle := AHandle;
    Positions[Count].Spin := ASpin;
    Positions[Count].Bounds := ABounds;
    Positions[Count].Clip := AClip;
    Positions[Count].MoveNeeded := AMoveNeeded;
    if AMoveNeeded then begin
      Inc(MoveCount);
      if DeferredPaint then begin
        Data := PTopazWin32ElementData(AElement^.Base.Metadata);
        if ASpin and Data^.SpinBoundsValid then
          AddDamage(Data^.SpinBounds)
        else if not ASpin and Data^.BoundsValid then
          AddDamage(Data^.Bounds);
        AddDamage(ABounds);
      end;
    end;
    Inc(Count);
  end;

  procedure Collect(AElement: PTopazUIElement; const AParentOrigin: TPointF;
    const AParentClip: TRect);
  var
    Data: PTopazWin32ElementData;
    Bounds, Clip, ChildClip, Viewport: TRect;
    Origin: TPointF;
    ViewBounds: TTopazUIRect;
    Offscreen: Boolean;
    J: SizeInt;
  begin
    if DeferredPaint and (not AElement^.Properties.Visible or
      (AElement^.Properties.Style.Display = udNone)) then
      exit;
    Origin := TPointF.Create(AParentOrigin.X + AElement^.Base.Box.Left,
      AParentOrigin.Y + AElement^.Base.Box.Top);
    if (AElement^.Properties.Kind = ekNative) and AElement^.Base.Initialized and
      (AElement^.Base.Handle <> 0) and Assigned(AElement^.Base.Metadata) and
      Assigned(AElement^.Window) and AElement^.Window^.Base.Initialized then begin
      Data := PTopazWin32ElementData(AElement^.Base.Metadata);
      Bounds := Rect(Round(Origin.X * Scale), Round(Origin.Y * Scale),
        Round(Origin.X * Scale) + Round(AElement^.Base.Box.Width * Scale),
        Round(Origin.Y * Scale) + Round(AElement^.Base.Box.Height * Scale));
      Clip := Rect(0, 0, 0, 0);
      if DeferredPaint then
        if not IntersectRect(Clip, Bounds, AParentClip) then
          Clip := Rect(0, 0, 0, 0);
      if AElement^.Properties.Control = ckCombobox then
        Bounds.Bottom += Round(TPZ_COMBO_DROP_HEIGHT * Scale);
      Offscreen := DeferredPaint and Data^.ClipValid and Data^.Clipped and
        IsRectEmpty(Data^.ClipBounds) and IsRectEmpty(Clip);
      AddPosition(AElement, AElement^.Base.Handle, Bounds, Clip, False,
        not Offscreen and (not Data^.BoundsValid or not EqualRect(Data^.Bounds, Bounds)));
      if Data^.SpinHandle <> 0 then begin
        Bounds.Left := Bounds.Right - Round(18 * AWindow^.PPI / 96);
        if not IntersectRect(Clip, Clip, Bounds) then
          Clip := Rect(0, 0, 0, 0);
        AddPosition(AElement, Data^.SpinHandle, Bounds, Clip, True,
          not Offscreen and (not Data^.SpinBoundsValid or not EqualRect(Data^.SpinBounds, Bounds)));
      end;
    end;
    ChildClip := AParentClip;
    if DeferredPaint and (AElement^.Properties.Style.Overflow <> ovVisible) then begin
      ViewBounds := TTopazUIRect.Bounds(Origin.X, Origin.Y,
        AElement^.Base.Box.Width, AElement^.Base.Box.Height);
      if (AElement^.Properties.Control = ckGroupBox) and (ElemText(AElement) <> '') then
        ViewBounds.Top := Math.Min(ViewBounds.Bottom, ViewBounds.Top + InsetTop(AElement));
      Viewport := Rect(Round(ViewBounds.Left * Scale), Round(ViewBounds.Top * Scale),
        Round(ViewBounds.Right * Scale), Round(ViewBounds.Bottom * Scale));
      if not IntersectRect(ChildClip, ChildClip, Viewport) then
        ChildClip := Rect(0, 0, 0, 0);
    end;
    if AElement^.Properties.Style.Overflow = ovScroll then begin
      Origin.X -= AElement^.Properties.ScrollX;
      Origin.Y -= AElement^.Properties.ScrollY;
    end;
    for J := 0 to High(AElement^.Children) do
      if not DeferredPaint or IsLaidOut(AElement, AElement^.Children[J], J) then
        Collect(AElement^.Children[J], Origin, ChildClip);
  end;

  procedure UpdateCollectedClip(const APosition: TPosition);
  var
    Data: PTopazWin32ElementData;

    procedure UpdateClip(AHandle: HWND; const ABounds: TRect;
      var AClip: TRect; var AValid, AClipped: Boolean);
    var
      PreviousClip: TRect;
      WasValid, WasClipped: Boolean;
    begin
      PreviousClip := AClip;
      WasValid := AValid;
      WasClipped := AClipped;
      Win32ClipNativeControl(APosition.Element, AHandle, ABounds,
        AClip, AValid, AClipped, False, @APosition.Clip);
      if not WasValid or (WasClipped <> AClipped) or
        not EqualRect(PreviousClip, AClip) then begin
        ClipChanged := True;
        AddDamage(APosition.Bounds);
        if not APosition.Spin then
          Data^.PaintPending := True
        else
          Data^.SpinPaintPending := True;
      end;
    end;
  begin
    Data := PTopazWin32ElementData(APosition.Element^.Base.Metadata);
    if APosition.Spin then
      UpdateClip(APosition.Handle, APosition.Bounds,
        Data^.SpinClipBounds, Data^.SpinClipValid, Data^.SpinClipped)
    else
      UpdateClip(APosition.Handle, APosition.Bounds,
        Data^.ClipBounds, Data^.ClipValid, Data^.Clipped);
  end;

begin
  DeferredPaint := AScrollOnly or AGeometryOnly;
  ClipChanged := False;
  DamageValid := False;
  Positions := nil;
  Count := 0;
  MoveCount := 0;
  Scale := AWindow^.PPI / 96;
  Client := WindowClientRect(AWindow);
  if not GetClientRect(AWindow^.Base.Handle, ClientClip) then
    RaiseLastOSError;
  for I := 0 to High(AWindow^.Elements) do
    Collect(AWindow^.Elements[I], TPointF.Create(Client.Left, Client.Top), ClientClip);

  if MoveCount > 0 then begin
    Batch := BeginDeferWindowPos(MoveCount);
    if Batch = 0 then
      RaiseLastOSError;
    for I := 0 to Count - 1 do begin
      if not Positions[I].MoveNeeded then
        continue;
      Flags := Win32NativePositionFlags(
        PTopazWin32ElementData(Positions[I].Element^.Base.Metadata), Positions[I].Bounds);
      if Positions[I].Spin then
        Flags := SWP_NOZORDER or SWP_NOACTIVATE or SWP_NOCOPYBITS;
      if DeferredPaint then
        Flags := Flags or SWP_NOREDRAW;
      with Positions[I] do
        Batch := DeferWindowPos(Batch, Handle, 0,
          Bounds.Left, Bounds.Top, Bounds.Width, Bounds.Height, Flags);
      if Batch = 0 then begin
        ErrorCode := GetLastError;
        raise EOSError.Create(
          TopazMessage(tmDeferWindowPosFailedForControlHWNDWindowsError, [I, IntToHex(PtrUInt(Positions[I].Element^.Base.Handle), SizeOf(HWND) * 2),
           ErrorCode, SysErrorMessage(ErrorCode)]));
      end;
    end;

    for I := 0 to Count - 1 do begin
      if not Positions[I].MoveNeeded then
        continue;
      with PTopazWin32ElementData(Positions[I].Element^.Base.Metadata)^ do begin
        if Positions[I].Spin then
          SpinBoundsValid := False
        else
          BoundsValid := False;
        Updating := True;
      end;
    end;
    try
      if not EndDeferWindowPos(Batch) then
        RaiseLastOSError;
      for I := 0 to Count - 1 do begin
        if not Positions[I].MoveNeeded then
          continue;
        with PTopazWin32ElementData(Positions[I].Element^.Base.Metadata)^ do begin
          if Positions[I].Spin then begin
            SpinBounds := Positions[I].Bounds;
            SpinBoundsValid := True;
          end else begin
            Bounds := Positions[I].Bounds;
            BoundsValid := True;
          end;
        end;
      end;
    finally
      for I := 0 to Count - 1 do
        if Positions[I].MoveNeeded then
          PTopazWin32ElementData(Positions[I].Element^.Base.Metadata)^.Updating := False;
    end;
  end;

  if DeferredPaint then
    for I := 0 to Count - 1 do
      UpdateCollectedClip(Positions[I])
  else
    for I := 0 to High(AWindow^.Elements) do
      SyncNativeTree(AWindow^.Elements[I]);
  if DeferredPaint then begin
    for I := 0 to Count - 1 do
      if Positions[I].MoveNeeded then
        with PTopazWin32ElementData(Positions[I].Element^.Base.Metadata)^ do
          if Positions[I].Spin then
            SpinPaintPending := True
          else
            PaintPending := True;
    if ((MoveCount > 0) or ClipChanged) and DamageValid then
      if not RedrawWindow(AWindow^.Base.Handle, @Damage, 0,
        RDW_INVALIDATE or RDW_ERASE or RDW_NOCHILDREN) then
        RaiseLastOSError;
  end;
end;

procedure Win32PaintScrolledControls(AWindow: PTopazUIWindow);
var
  I: SizeInt;

  procedure Walk(AElement: PTopazUIElement);
  var
    Data: PTopazWin32ElementData;
    J: SizeInt;
  begin
    if not AElement^.Properties.Visible or
      (AElement^.Properties.Style.Display = udNone) then
      exit;
    if (AElement^.Properties.Kind = ekNative) and (AElement^.Base.Handle <> 0) and
      Assigned(AElement^.Base.Metadata) and IsWindowVisible(AElement^.Base.Handle) then begin
      Data := PTopazWin32ElementData(AElement^.Base.Metadata);
      if Data^.ClipValid and Data^.Clipped and IsRectEmpty(Data^.ClipBounds) then begin
        Data^.PaintPending := False;
        Data^.SpinPaintPending := False;
        exit;
      end;
      if Data^.PaintPending then begin
        Data^.PaintPending := False;
        if Win32CompositesNativeControl(AElement) then begin
          if not ValidateRect(AElement^.Base.Handle, nil) then
            RaiseLastOSError;
          Win32RepairControlAlpha(AElement^.Base.Handle, True);
        end else
          if not RedrawWindow(AElement^.Base.Handle, nil, 0,
            RDW_INVALIDATE or RDW_ERASE or RDW_FRAME or RDW_UPDATENOW or RDW_ALLCHILDREN) then
            RaiseLastOSError;
      end;
      if (Data^.SpinHandle <> 0) and Data^.SpinPaintPending then begin
        Data^.SpinPaintPending := False;
        if not RedrawWindow(Data^.SpinHandle, nil, 0,
          RDW_INVALIDATE or RDW_ERASE or RDW_FRAME or RDW_UPDATENOW) then
          RaiseLastOSError;
      end;
    end;
    for J := 0 to High(AElement^.Children) do
      if IsLaidOut(AElement, AElement^.Children[J], J) then
        Walk(AElement^.Children[J]);
  end;
begin
  for I := 0 to High(AWindow^.Elements) do
    Walk(AWindow^.Elements[I]);
end;

procedure Win32UpdateModel(E: PTopazUIElement; Data: PTopazWin32ElementData);
var
  M: TTopazUIControlModel;
  H: HWND;
  I, J, GroupIndex, X: Integer;
  Column: TLVCOLUMNW;
  Row: TLVITEMW;
  Group: TLVGROUP;
  Node: TTVINSERTSTRUCTW;
  Parts: array of Integer;
  SuspendRedraw: Boolean;
  Images: array of TTopazUIGraphic;
  ImageIndices: array of Integer;
  ImageSize: Integer;

  function ImageIndex(AImage: TTopazUIGraphic): Integer;
  var K: SizeInt;
  begin
    if AImage = nil then
      exit(-2);
    for K := 0 to High(Images) do
      if Images[K] = AImage then
        exit(ImageIndices[K]);

    Result := Win32AddImage(Data^.Images, AImage.Handle, ImageSize);
    Insert(AImage, Images, Length(Images));
    Insert(Result, ImageIndices, Length(ImageIndices));
  end;
begin
  M := E^.Properties.Model;
  if (M = nil) or ((Data^.ModelRevision = M.Revision) and
    (Data^.ModelPPI = E^.Window^.PPI)) then
      exit;

  H := E^.Base.Handle;
  ImageSize := Math.Max(1, Round(16 * E^.Window^.PPI / 96));
  if E^.Properties.Control in [ckListView, ckTreeView] then begin
    if E^.Properties.Control = ckListView then
      SendMessageW(H, LVM_SETIMAGELIST, LVSIL_SMALL, 0)
    else
      SendMessageW(H, TVM_SETIMAGELIST, TVSIL_NORMAL, 0);
    if Data^.Images <> 0 then
      ImageList_Destroy(Data^.Images);
    Data^.Images := 0;
  end;
  SuspendRedraw := IsWindowVisible(H);
  if SuspendRedraw then
    SendMessageW(H, WM_SETREDRAW, 0, 0);
  try
    case E^.Properties.Control of
      ckListView: begin
        SendMessageW(H, LVM_DELETEALLITEMS, 0, 0);
        SendMessageW(H, LVM_REMOVEALLGROUPS, 0, 0);
        while Data^.ColumnCount > 0 do begin
          if SendMessageW(H, LVM_DELETECOLUMN, 0, 0) = 0 then
            raise EInvalidOperation.Create(TopazMessage(tmCannotDeleteListViewColumn));
          Dec(Data^.ColumnCount);
        end;
        for I := 0 to High(M.Columns) do begin
          FillChar(Column, SizeOf(Column), 0);
          Column.mask := LVCF_TEXT or LVCF_WIDTH or LVCF_SUBITEM;
          Column.pszText := PWideChar(M.Columns[I].Text);
          Column.cx := Round(M.Columns[I].Width * E^.Window^.PPI / 96);
          Column.iSubItem := I;
          if SendMessageW(H, LVM_INSERTCOLUMNW, I, LPARAM(@Column)) = -1 then
            raise EInvalidOperation.Create(TopazMessage(tmCannotInsertListViewColumn));
          Inc(Data^.ColumnCount);
        end;
        SendMessageW(H, LVM_ENABLEGROUPVIEW, Ord(Length(M.Groups) > 0), 0);
        if Length(M.Groups) > 0 then
          for I := -1 to High(M.Groups) do begin
            FillChar(Group, SizeOf(Group), 0);
            Group.cbSize := SizeOf(Group);
            Group.mask := LVGF_GROUPID or LVGF_HEADER;
            Group.iGroupId := I + 1;
            if I < 0 then
              Group.pszHeader := ''
            else
              Group.pszHeader := PWideChar(M.Groups[I].Text);
            if SendMessageW(H, LVM_INSERTGROUP, WPARAM(-1), LPARAM(@Group)) = -1 then
              raise EInvalidOperation.Create(
                TopazMessage(tmCannotInsertListViewGroupCommonControls));
          end;
        for I := 0 to High(M.Rows) do begin
          GroupIndex := 0;
          for J := 0 to High(M.Groups) do
            if M.Groups[J].ID = M.Rows[I].GroupID then
              GroupIndex := J + 1;
          for J := 0 to High(M.Rows[I].Cells) do begin
            FillChar(Row, SizeOf(Row), 0);
            Row.mask := LVIF_TEXT;
            Row.iItem := I;
            Row.iSubItem := J;
            Row.pszText := PWideChar(M.Rows[I].Cells[J]);
            if J = 0 then begin
              Row.mask := Row.mask or LVIF_IMAGE;
              Row.iImage := ImageIndex(M.Rows[I].Image);
              if Length(M.Groups) > 0 then begin
                Row.mask := Row.mask or LVIF_GROUPID;
                Row.iGroupId := GroupIndex;
              end;
              if SendMessageW(H, LVM_INSERTITEMW, 0, LPARAM(@Row)) = -1 then
                raise EInvalidOperation.Create(TopazMessage(tmCannotInsertListViewRow));
            end else
              if SendMessageW(H, LVM_SETITEMW, 0, LPARAM(@Row)) = 0 then
                raise EInvalidOperation.Create(TopazMessage(tmCannotUpdateListViewCell));
          end;
        end;
        SendMessageW(H, LVM_SETIMAGELIST, LVSIL_SMALL, LPARAM(Data^.Images));
      end;
      ckTreeView: begin
        SendMessageW(H, TVM_DELETEITEM, 0, LPARAM(TVI_ROOT));
        SetLength(Data^.NodeHandles, Length(M.Nodes));
        for I := 0 to High(M.Nodes) do begin
          FillChar(Node, SizeOf(Node), 0);
          Node.hParent := TVI_ROOT;
          for J := 0 to I - 1 do
            if M.Nodes[J].ID = M.Nodes[I].ParentID then
              Node.hParent := Data^.NodeHandles[J];
          Node.hInsertAfter := TVI_LAST;
          Node.item.mask := TVIF_TEXT or TVIF_PARAM;
          Node.item.pszText := PWideChar(M.Nodes[I].Text);
          Node.item.lParam := I;
          Node.item.mask := Node.item.mask or TVIF_IMAGE or TVIF_SELECTEDIMAGE;
          Node.item.iImage := ImageIndex(M.Nodes[I].Image);
          Node.item.iSelectedImage := Node.item.iImage;
          Data^.NodeHandles[I] := HTREEITEM(SendMessageW(H, TVM_INSERTITEMW, 0, LPARAM(@Node)));
          if Data^.NodeHandles[I] = nil then
            raise EInvalidOperation.Create(TopazMessage(tmCannotInsertTreeNode));
        end;
        SendMessageW(H, TVM_SETIMAGELIST, TVSIL_NORMAL, LPARAM(Data^.Images));
        for I := 0 to High(M.Nodes) do
          if M.Nodes[I].Expanded then
            SendMessageW(H, TVM_EXPAND, TVE_EXPAND, LPARAM(Data^.NodeHandles[I]));
      end;
      ckStatusBar: begin
        SetLength(Parts, Length(M.Columns));
        X := 0;
        for I := 0 to High(Parts) do begin
          X += Round(M.Columns[I].Width * E^.Window^.PPI / 96);
          Parts[I] := X;
        end;
        if Length(Parts) > 0 then begin
          if SendMessageW(H, SB_SETPARTS, Length(Parts), LPARAM(@Parts[0])) = 0 then
            raise EInvalidOperation.Create(TopazMessage(tmCannotSetStatusBarPanels));
          for I := 0 to High(Parts) do
            SendMessageW(H, SB_SETTEXTW, I, LPARAM(PWideChar(M.Columns[I].Text)));
        end else begin
          SetLength(Parts, 1);
          Parts[0] := -1;
          if SendMessageW(H, SB_SETPARTS, 1, LPARAM(@Parts[0])) = 0 then
            raise EInvalidOperation.Create(TopazMessage(tmCannotClearStatusBarPanels));
          SendMessageW(H, SB_SETTEXTW, 0, LPARAM(PWideChar('')));
        end;
      end;
    end;

    Data^.ModelRevision := M.Revision;
    Data^.ModelPPI := E^.Window^.PPI;
  finally
    if SuspendRedraw then begin
      SendMessageW(H, WM_SETREDRAW, 1, 0);
      if not RedrawWindow(H, nil, 0,
        RDW_INVALIDATE or RDW_ERASE or RDW_FRAME or RDW_ALLCHILDREN) then
        RaiseLastOSError;
    end;
  end;
end;

procedure NativeUpdate(AElement: PTopazUIElement);
var
  H: HWND;
  Data: PTopazWin32ElementData;
  Cur: UnicodeString;
  I: Integer;
  Range: Double;
  Visible: Boolean;
  Bounds: TRect;
  WindowStyle: LONG;
  TabItem: TTCITEMW;
  Page: TRect;
  Scale: Double;
  ItemsChanged, HadFocus: Boolean;
  RowState: TLVITEMW;
  SpinWidth: Integer;
  ArrowBounds: TRect;
  ExStyle: LONG;
  ButtonImages: TTopazWin32ButtonImages;
  NewImages, OldImages: HIMAGELIST;
  ImageSize: Integer;
begin
  if (AElement^.Base.Handle = 0) or not Assigned(AElement^.Window) or
    not AElement^.Window^.Base.Initialized or not Assigned(AElement^.Base.Metadata) then
      exit;
  if AElement^.Window^.ElementUpdateDepth > 0 then
    exit;

  H := HWND(AElement^.Base.Handle);
  Data := PTopazWin32ElementData(AElement^.Base.Metadata);
  if ((AElement^.Properties.Control = ckCombobox) and
    (Data^.OwnerDraw <> AElement^.Properties.OwnerDraw)) or
    ((AElement^.Properties.Control = ckTextbox) and
    ((Data^.Multiline <> AElement^.Properties.Multiline) or
     (Data^.Password <> AElement^.Properties.Password))) then begin
    if AElement^.Properties.Multiline and AElement^.Properties.Password then
      raise EInvalidOperation.Create(
          TopazMessage(tmMultilinePasswordTextBoxesAreNotSupported));
    HadFocus := GetFocus = H;
    NativeDestroy(AElement);
    NativeCreate(AElement);
    if HadFocus then
      NativeFocus(AElement);
    exit;
  end;

  Data^.Updating := True;
  try
    if AElement^.Properties.Control in [ckTextbox, ckListBox, ckListView, ckTreeView] then
      Win32StyleScrollbars(H, AElement);
    if AElement^.Properties.Control = ckCombobox then
      Win32StyleComboScrollbars(AElement);
    if Data^.NativeBorder <> AElement^.Properties.NativeBorder then begin
      Data^.NativeBorder := AElement^.Properties.NativeBorder;
      if not InvalidateRect(H, nil, True) then
        RaiseLastOSError;
    end;
    Bounds := Win32NativeBounds(AElement);
    if not Data^.BoundsValid or not EqualRect(Data^.Bounds, Bounds) then begin
      if not SetWindowPos(H, 0, Bounds.Left, Bounds.Top, Bounds.Width,
        Bounds.Height, Win32NativePositionFlags(Data, Bounds)) then
        RaiseLastOSError;
      Data^.Bounds := Bounds;
      Data^.BoundsValid := True;
    end;
    Win32ClipNativeControl(AElement, H, Bounds, Data^.ClipBounds,
      Data^.ClipValid, Data^.Clipped);

    Visible := Win32ElementVisible(AElement);
    WindowStyle := GetWindowLong(H, GWL_STYLE);
    ExStyle := GetWindowLong(H, GWL_EXSTYLE);
    if AElement^.Properties.Control in [ckTextbox, ckSpinEdit, ckListBox, ckListView, ckTreeView] then begin
      if AElement^.Properties.NativeBorder then
        ExStyle := ExStyle or WS_EX_CLIENTEDGE
      else
        ExStyle := ExStyle and not LONG(WS_EX_CLIENTEDGE);
      if ExStyle <> GetWindowLong(H, GWL_EXSTYLE) then begin
        SetWindowLong(H, GWL_EXSTYLE, ExStyle);
        if (GetWindowLong(H, GWL_EXSTYLE) and WS_EX_CLIENTEDGE) <> (ExStyle and WS_EX_CLIENTEDGE) then
          raise EInvalidOperation.Create(TopazMessage(tmCannotChangeNativeControlBorder));
        if not SetWindowPos(H, 0, 0, 0, 0, 0,
          SWP_NOMOVE or SWP_NOSIZE or SWP_NOZORDER or SWP_NOACTIVATE or SWP_FRAMECHANGED) then
          RaiseLastOSError;
      end;
    end;
    if AElement^.Properties.Control = ckButton then begin
      if AElement^.Properties.NativeBorder then
        WindowStyle := WindowStyle and not LONG(BS_FLAT)
      else
        WindowStyle := WindowStyle or BS_FLAT;
      if WindowStyle <> GetWindowLong(H, GWL_STYLE) then begin
        SetWindowLong(H, GWL_STYLE, WindowStyle);
        if (GetWindowLong(H, GWL_STYLE) and BS_FLAT) <> (WindowStyle and BS_FLAT) then
          raise EInvalidOperation.Create(TopazMessage(tmCannotChangeNativeButtonBorder));
        if not InvalidateRect(H, nil, True) then
          RaiseLastOSError;
      end;
    end;
    if Visible <> ((WindowStyle and WS_VISIBLE) <> 0) then
      ShowWindow(H, IfThen(Visible, SW_SHOWNA, SW_HIDE));
    Win32UpdateFont(AElement, Data);
    if (AElement^.Properties.Control = ckCombobox) and Data^.OwnerDraw and
      (Data^.ItemHeight <> Abs(Data^.FontHeight) + 8) then begin
      Data^.ItemHeight := Abs(Data^.FontHeight) + 8;
      SendMessageW(H, CB_SETITEMHEIGHT, 0, Data^.ItemHeight);
      SendMessageW(H, CB_SETITEMHEIGHT, WPARAM(-1), Data^.ItemHeight);
    end;
    if AElement^.Properties.Enabled <> ((WindowStyle and WS_DISABLED) = 0) then
      EnableWindow(H, AElement^.Properties.Enabled);
    Win32UpdateModel(AElement, Data);

    with AElement^.Properties do
      case Control of
        ckListView: begin
          FillChar(RowState, SizeOf(RowState), 0);
          RowState.stateMask := LVIS_SELECTED or LVIS_FOCUSED;
          if SendMessageW(H, LVM_GETNEXTITEM, WPARAM(-1), LVNI_SELECTED) <> SelectedIndex then begin
            SendMessageW(H, LVM_SETITEMSTATE, WPARAM(-1), LPARAM(@RowState));
            if (SelectedIndex >= 0) and (SelectedIndex < Length(Model.Rows)) then begin
              RowState.state := LVIS_SELECTED or LVIS_FOCUSED;
              SendMessageW(H, LVM_SETITEMSTATE, SelectedIndex, LPARAM(@RowState));
            end;
          end;
        end;
        ckTreeView:
          if (SelectedIndex >= 0) and (SelectedIndex < Length(Data^.NodeHandles)) then
            SendMessageW(H, TVM_SELECTITEM, TVGN_CARET, LPARAM(Data^.NodeHandles[SelectedIndex]))
          else
            SendMessageW(H, TVM_SELECTITEM, TVGN_CARET, 0);
        ckSpinEdit: begin
          if IsNan(Value) or IsInfinite(Value) or IsNan(Min) or IsInfinite(Min) or
            IsNan(Max) or IsInfinite(Max) or (Min > Max) then
              raise EArgumentException.Create(TopazMessage(tmInvalidSpinEditRangeOrValue));
          Value := Math.Max(Min, Math.Min(Max, Value));
          Cur := UnicodeString(FloatToStr(Value));
          if Win32GetText(H) <> Cur then
            SetWindowTextW(H, PWideChar(Cur));
          SpinWidth := Round(18 * AElement^.Window^.PPI / 96);
          ArrowBounds := Rect(Bounds.Right - SpinWidth, Bounds.Top, Bounds.Right, Bounds.Bottom);
          if not Data^.SpinBoundsValid or not EqualRect(ArrowBounds, Data^.SpinBounds) then begin
            SendMessageW(H, EM_SETMARGINS, EC_RIGHTMARGIN, MAKELONG(0, SpinWidth));
            if not SetWindowPos(Data^.SpinHandle, HWND_TOP, ArrowBounds.Left,
              ArrowBounds.Top, SpinWidth, Bounds.Height, SWP_NOACTIVATE) then
                RaiseLastOSError;
            Data^.SpinBounds := ArrowBounds;
            Data^.SpinBoundsValid := True;
          end;
          Win32ClipNativeControl(AElement, Data^.SpinHandle, ArrowBounds,
            Data^.SpinClipBounds, Data^.SpinClipValid, Data^.SpinClipped);
          WindowStyle := GetWindowLong(Data^.SpinHandle, GWL_STYLE);
          if Win32ElementVisible(AElement) <> ((WindowStyle and WS_VISIBLE) <> 0) then
            ShowWindow(Data^.SpinHandle, IfThen(Win32ElementVisible(AElement), SW_SHOWNA, SW_HIDE));
          if Enabled <> ((WindowStyle and WS_DISABLED) = 0) then
            EnableWindow(Data^.SpinHandle, Enabled);
        end;
        ckListBox: begin
          ItemsChanged := Length(Data^.ListItems) <> Length(Items);
          if not ItemsChanged then
            for I := 0 to High(Items) do
              if Data^.ListItems[I] <> Items[I] then begin
                ItemsChanged := True;
                break;
              end;
          if ItemsChanged then begin
            SendMessageW(H, WM_SETREDRAW, 0, 0);
            try
              SendMessageW(H, LB_RESETCONTENT, 0, 0);
              SendMessageW(H, LB_INITSTORAGE, Length(Items), Length(Items) * 32);
              for I := 0 to High(Items) do
                if SendMessageW(H, LB_ADDSTRING, 0, LPARAM(PWideChar(Items[I]))) < 0 then
                  raise EInvalidOperation.Create(
                      TopazMessage(tmCannotInsertNativeListBoxItem));
            finally
              SendMessageW(H, WM_SETREDRAW, 1, 0);
              InvalidateRect(H, nil, True);
            end;
            Data^.ListItems := Copy(Items);
          end;
          if SendMessageW(H, LB_GETCURSEL, 0, 0) <> SelectedIndex then
            SendMessageW(H, LB_SETCURSEL, SelectedIndex, 0);
        end;
        ckTabView: begin
          while SendMessageW(H, TCM_GETITEMCOUNT, 0, 0) > Length(Items) do
            if SendMessageW(H, TCM_DELETEITEM, Length(Items), 0) = 0 then
              raise EInvalidOperation.Create(TopazMessage(tmCannotDeleteNativeTab));
          for I := 0 to High(Items) do begin
            FillChar(TabItem, SizeOf(TabItem), 0);
            TabItem.mask := TCIF_TEXT;
            TabItem.pszText := PWideChar(Items[I]);
            if I >= SendMessageW(H, TCM_GETITEMCOUNT, 0, 0) then begin
              if SendMessageW(H, TCM_INSERTITEMW, I, LPARAM(@TabItem)) = -1 then
                raise EInvalidOperation.Create(TopazMessage(tmCannotInsertNativeTab));
            end else if (I >= Length(Data^.TabTitles)) or
              (Data^.TabTitles[I] <> Items[I]) then
                if SendMessageW(H, TCM_SETITEMW, I, LPARAM(@TabItem)) = 0 then
                  raise EInvalidOperation.Create(TopazMessage(tmCannotUpdateNativeTab));
          end;
          Data^.TabTitles := Copy(Items);
          if SendMessageW(H, TCM_GETCURSEL, 0, 0) <> SelectedIndex then
            SendMessageW(H, TCM_SETCURSEL, SelectedIndex, 0);
          Page := Rect(0, 0, 1000, 1000);
          SendMessageW(H, TCM_ADJUSTRECT, 0, LPARAM(@Page));
          Scale := AElement^.Window^.PPI / 96;
          AElement^.Base.Box.Padding := TTopazUIBoxPart.Create(
            Ceil(Page.Left / Scale), Ceil(Page.Top / Scale),
            Ceil((1000 - Page.Right) / Scale), Ceil((1000 - Page.Bottom) / Scale));
        end;
        ckButton, ckCheckbox, ckRadio: begin
          if (Control = ckButton) and ((Data^.ButtonImage <> Image) or
            ((Image <> nil) and (Data^.ButtonImagePPI <> AElement^.Window^.PPI))) then begin
            NewImages := 0;
            try
              if Image <> nil then begin
                ImageSize := Math.Max(1, Round(16 * AElement^.Window^.PPI / 96));
                Win32AddImage(NewImages, Image, ImageSize);
              end;
              FillChar(ButtonImages, SizeOf(ButtonImages), 0);
              ButtonImages.Images := NewImages;
              if NewImages = 0 then
                ButtonImages.Images := HIMAGELIST(High(PtrUInt));
              ButtonImages.Margin := Rect(4, 0, 4, 0);
              ButtonImages.Align := 0;
              if SendMessageW(H, $1602, 0, LPARAM(@ButtonImages)) = 0 then
                raise EInvalidOperation.Create(
                    TopazMessage(tmCannotSetButtonImageCommonControlsV6));
              OldImages := Data^.Images;
              Data^.Images := NewImages;
              NewImages := 0;
              if OldImages <> 0 then
                ImageList_Destroy(OldImages);
              Data^.ButtonImage := Image;
              Data^.ButtonImagePPI := AElement^.Window^.PPI;
            finally
              if NewImages <> 0 then
                ImageList_Destroy(NewImages);
            end;
          end;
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
          ItemsChanged := Length(Data^.ListItems) <> Length(Items);
          if not ItemsChanged then
            for I := 0 to High(Items) do
              if Data^.ListItems[I] <> Items[I] then begin
                ItemsChanged := True;
                break;
              end;
          if ItemsChanged or (SendMessageW(H, CB_GETCOUNT, 0, 0) <> Length(Items)) then begin
            SendMessageW(H, CB_RESETCONTENT, 0, 0);

            for I := 0 to High(Items) do
              if SendMessageW(H, CB_ADDSTRING, 0, LPARAM(PWideChar(Items[I]))) < 0 then
                raise EInvalidOperation.Create(
                    TopazMessage(tmCannotInsertNativeComboBoxItem));
            Data^.ListItems := Copy(Items);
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
    Win32ApplyOptions(AElement, Data);
  finally
    Data^.Updating := False;
  end;
end;

procedure Win32PrepareTabLayout(AWindow: PTopazUIWindow);
var
  I: SizeInt;

  procedure Walk(E: PTopazUIElement);
  var
    J: SizeInt;
  begin
    if E^.Properties.Control = ckTabView then
      NativeUpdate(E);
    for J := 0 to High(E^.Children) do
      Walk(E^.Children[J]);
  end;

begin
  for I := 0 to High(AWindow^.Elements) do
    Walk(AWindow^.Elements[I]);
end;

procedure NativeFocus(AElement: PTopazUIElement);
begin
  if Assigned(AElement^.Window) and
    PTopazWin32WindowMetadata(AElement^.Window^.Base.Metadata)^.PopupMode then begin
    if not (AElement^.Properties.Control in [ckTextbox, ckSpinEdit, ckCombobox]) or
      (AElement^.Base.Handle = 0) then
      exit;
    if GetActiveWindow <> HWND(AElement^.Window^.Base.Handle) then
      SetActiveWindow(HWND(AElement^.Window^.Base.Handle));
  end;
  if (AElement^.Base.Handle <> 0) and (GetFocus <> HWND(AElement^.Base.Handle)) then
    SetFocus(HWND(AElement^.Base.Handle));
end;

function Win32IsFocusCode(AControl: TTopazUIControlKind; ACode: Integer): Boolean;
begin
  case AControl of
    ckButton, ckCheckbox, ckRadio:
      Result := ACode = TPZ_BN_SETFOCUS;
    ckTextbox, ckSpinEdit:
      Result := ACode = TPZ_EN_SETFOCUS;
    ckCombobox:
      Result := ACode = TPZ_CBN_SETFOCUS;
    ckListBox:
      Result := ACode = LBN_SETFOCUS;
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

function Win32DrawComboItem(AParam: LPARAM): Boolean;
var
  Item: PDrawItemStruct;
  E: PTopazUIElement;
  Data: PTopazWin32ElementData;
  R: TRect;
  Selected: Boolean;
  Text: UnicodeString;
  OldFont: HGDIOBJ;
  Props: TD2D1_RENDER_TARGET_PROPERTIES;
  Target: ID2D1DCRenderTarget;
  State: PTopazWin32CanvasState;
  Canvas: TTopazUIElementCanvas;
  Ev: TTopazUIEvent;
  WasDrawing: Boolean;
begin
  Result := False;
  Item := PDrawItemStruct(AParam);

  if (Item = nil) or (Item^.CtlType <> ODT_COMBOBOX) then
    exit;
  E := PTopazUIElement(GetPropW(Item^.hwndItem, TPZ_ELEMENT_PROP));
  if (E = nil) or not E^.Properties.OwnerDraw then
    exit;

  Result := True;
  R := Item^.rcItem;
  Selected := (Item^.itemState and ODS_SELECTED) <> 0;

  if Selected then begin
    FillRect(Item^.hDC, R, GetSysColorBrush(COLOR_HIGHLIGHT));
    SetTextColor(Item^.hDC, GetSysColor(COLOR_HIGHLIGHTTEXT));
  end else if weDark in E^.Window^.Effects then begin
    SetDCBrushColor(Item^.hDC, $202020);
    if FillRect(Item^.hDC, R, HBRUSH(GetStockObject(TPZ_DC_BRUSH))) = 0 then
      RaiseLastOSError;
    SetTextColor(Item^.hDC, $F0F0F0);
  end else begin
    FillRect(Item^.hDC, R, GetSysColorBrush(COLOR_WINDOW));
    SetTextColor(Item^.hDC, GetSysColor(COLOR_WINDOWTEXT));
  end;
  if not E^.Properties.Enabled then
    SetTextColor(Item^.hDC, GetSysColor(COLOR_GRAYTEXT));

  SetBkMode(Item^.hDC, TRANSPARENT);
  Text := '';

  if (Item^.itemID <> UINT(-1)) and (Item^.itemID < UINT(Length(E^.Properties.Items))) then
    Text := E^.Properties.Items[Item^.itemID];

  Data := PTopazWin32ElementData(E^.Base.Metadata);
  OldFont := SelectObject(Item^.hDC, Data^.Font);
  try
    Inc(R.Left, 4);
    DrawTextW(Item^.hDC, PWideChar(Text), Length(Text), R,
      DT_SINGLELINE or DT_VCENTER or DT_END_ELLIPSIS);
  finally
    SelectObject(Item^.hDC, OldFont);
  end;
  if E^.Base.Handlers.Has('drawitem') and (Item^.itemID <> UINT(-1)) then begin
    FillChar(Props, SizeOf(Props), 0);
    Props._type := D2D1_RENDER_TARGET_TYPE_SOFTWARE;
    Props.pixelFormat.format := DXGI_FORMAT_B8G8R8A8_UNORM;
    Props.pixelFormat.alphaMode := D2D1_ALPHA_MODE_IGNORE;
    Props.dpiX := E^.Window^.PPI;
    Props.dpiY := Props.dpiX;
    WasDrawing := Data^.Drawing;
    if not Assigned(Data^.DrawTarget) or WasDrawing then begin
      OleCheck(GlobalD2DFactory.CreateDCRenderTarget(@Props, Target));
      if not WasDrawing then
        Data^.DrawTarget := Target;
    end else
      Target := Data^.DrawTarget;
    Target.SetDpi(Props.dpiX, Props.dpiY);
    OleCheck(Target.BindDC(Item^.hDC, @Item^.rcItem));
    New(State);
    State^ := Default(TTopazWin32CanvasState);
    State^.Target := Target;
    State^.Transform.Identity;
    State^.SnapText := False;
    State^.Stack := nil;
    State^.Frames := nil;
    State^.StackCount := 0;
    State^.FrameCount := 0;
    State^.SharedSolidBrushCache := nil;
    State^.SolidBrushCache.Count := 0;
    State^.SolidBrushCache.Next := 0;
    State^.ShadowOn := False;
    Canvas := Default(TTopazUIElementCanvas);
    Canvas.Context := State;
    Canvas.Window := E^.Window;
    Canvas.Width := Round(Item^.rcItem.Width * 96 / E^.Window^.PPI);
    Canvas.Height := Round(Item^.rcItem.Height * 96 / E^.Window^.PPI);
    Canvas.Active := True;
    Target.BeginDraw;
    Data^.Drawing := True;
    try
      Ev := TTopazUIEvent.Create(uieDrawItem, E);
      Ev.DrawCanvas := @Canvas;
      Ev.ItemIndex := Item^.itemID;
      Ev.ItemSelected := Selected;
      Ev.Dimensions := Point(Round(Canvas.Width), Round(Canvas.Height));
      Ev.Text := Text;
      E^.Dispatch(@Ev);
    finally
      try
        Win32EndCanvas(State, Canvas);
        OleCheck(Target.EndDraw);
      finally
        if E^.Base.Metadata = Data then
          Data^.Drawing := WasDrawing;
      end;
    end;
  end;
  if (Item^.itemState and ODS_FOCUS) <> 0 then
    DrawFocusRect(Item^.hDC, Item^.rcItem);
end;

function Win32NotificationCode(ACode: UINT): LongInt; inline;
begin
  Move(ACode, Result, SizeOf(Result));
end;

function Win32ElementNotifyHeader(AWindow: PTopazUIWindow; ALParam: LPARAM): Boolean;
var
  Header: PNMHDR;
  E: PTopazUIElement;
  Data: PTopazWin32ElementData;
  Tree: PTopazWin32TreeNotification;
  I: SizeInt;
  Code: LongInt;
  NextValue: Double;
begin
  Result := False;
  Header := PNMHDR(ALParam);
  if Header = nil then
    exit;

  Code := Win32NotificationCode(Header^.code);
  E := Win32ElementFromHandle(Header^.hwndFrom);
  if not Assigned(E) or not Assigned(E^.Base.Metadata) then
    exit;

  Data := PTopazWin32ElementData(E^.Base.Metadata);
  if Data^.Updating then
    exit(True);
  if (E^.Properties.Control in [ckListView, ckTreeView]) and
    (Code = NM_SETFOCUS) then begin
    AWindow^.FocusElement(E);
    exit(True);
  end;

  case E^.Properties.Control of
    ckListView:
      if Code = LVN_ITEMCHANGED then begin
        I := SendMessageW(E^.Base.Handle, LVM_GETNEXTITEM, WPARAM(-1), LVNI_SELECTED);
        if E^.Properties.SelectedIndex <> I then begin
          E^.Properties.SelectedIndex := I;
          Win32Dispatch(E, uieSelect);
          Win32Dispatch(E, uieChange);
        end;
        exit(True);
      end;
    ckTreeView: begin
      Tree := PTopazWin32TreeNotification(ALParam);
      if Code = TVN_ITEMEXPANDEDW then begin
        I := Tree^.itemNew.lParam;
        if (I >= 0) and (I < Length(E^.Properties.Model.Nodes)) then
          E^.Properties.Model.Nodes[I].Expanded := (Tree^.itemNew.state and TVIS_EXPANDED) <> 0;
        exit(True);
      end;
      if Code = TVN_SELCHANGEDW then begin
        E^.Properties.SelectedIndex := Tree^.itemNew.lParam;
        Win32Dispatch(E, uieSelect);
        Win32Dispatch(E, uieChange);
        exit(True);
      end;
    end;
    ckSpinEdit:
      if Code = UDN_DELTAPOS then begin
        NextValue := Math.Max(E^.Properties.Min, Math.Min(E^.Properties.Max,
          E^.Properties.Value + PNM_UPDOWN(ALParam)^.iDelta * E^.Properties.Step));
        if E^.Properties.Options.Active and E^.Properties.Options.WrapValue and
          (NextValue = E^.Properties.Value) then
          if NextValue = E^.Properties.Max then
            NextValue := E^.Properties.Min
          else
            NextValue := E^.Properties.Max;
        if NextValue = E^.Properties.Value then
          exit(True);
        E^.Properties.Value := NextValue;
        NativeUpdate(E);
        Win32Dispatch(E, uieInput);
        Win32Dispatch(E, uieChange);
        exit(True);
      end;
  end;

  if E^.Properties.Control <> ckTabView then
    exit;

  case Code of
    TCN_SELCHANGE: begin
      E^.Properties.SelectedIndex := SendMessageW(E^.Base.Handle, TCM_GETCURSEL, 0, 0);
      AWindow^.LayoutElements;
      Win32Dispatch(E, uieSelect);
      Win32Dispatch(E, uieChange);
      Result := True;
    end;
    TCN_FOCUSCHANGE: begin
      AWindow^.FocusElement(E);
      Result := True;
    end;
  end;
end;

function Win32ElementNotify(AWindow: PTopazUIWindow; AWParam: WPARAM; ALParam: LPARAM): Boolean;
var
  E: PTopazUIElement;
  H: HWND;
  Code: Integer;
  Data: PTopazWin32ElementData;
  Number: Double;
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
      ckSpinEdit:
        if Code = EN_CHANGE then begin
          if TryStrToFloat(string(Win32GetText(H)), Number) and
            not IsNan(Number) and not IsInfinite(Number) and
            (Number >= Min) and (Number <= Max) then begin
            Value := Number;
            Win32Dispatch(E, uieInput);
            Win32Dispatch(E, uieChange);
          end;
        end else if Code = EN_KILLFOCUS then
          NativeUpdate(E);
      ckListBox:
        if Code = LBN_SELCHANGE then begin
          SelectedIndex := SendMessageW(H, LB_GETCURSEL, 0, 0);
          Win32Dispatch(E, uieSelect);
          Win32Dispatch(E, uieChange);
        end;
      ckButton:
        if Code = BN_CLICKED then begin
          if Focusable then
            AWindow^.FocusElement(E);

          Win32Dispatch(E, uieClick);
        end;
      ckCheckbox:
        if Code = BN_CLICKED then begin
          if Options.Indeterminate then begin
            Options.Indeterminate := False;
            Win32ToggleStyle(H, $F, BS_AUTOCHECKBOX);
            SendMessageW(H, BM_SETCHECK, BST_CHECKED, 0);
          end;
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

          Text.Parts[0].Content := TopazUIFilterText(E, Win32GetText(H));
          if Text.Parts[0].Content <> Win32GetText(H) then begin
            Data^.Updating := True;
            SetWindowTextW(H, PWideChar(Text.Parts[0].Content));
            SendMessageW(H, EM_SETSEL, Length(Text.Parts[0].Content), Length(Text.Parts[0].Content));
            Data^.Updating := False;
          end;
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
  if E^.Properties.Options.Active then
    with E^.Properties do begin
      Value := TopazUISliderSnap(E, TopazUISliderFlip(E, Value, Options.Inverted xor Options.Vertical));
      if Options.SnapToTicks and (Max > Min) then
        SendMessageW(HWND(ALParam), TPZ_TBM_SETPOS, 1, Round((TopazUISliderFlip(E, Value,
          Options.Inverted xor Options.Vertical) - Min) / (Max - Min) * TPZ_SLIDER_STEPS));
    end;
  Win32Dispatch(E, uieInput);
  Win32Dispatch(E, uieChange);
  Result := True;
end;

function Win32EditStyleColor(AWindow: PTopazUIWindow; ADC: HDC; AControl: HWND;
  out AResult: LRESULT): Boolean;
var
  E: PTopazUIElement;
  Fill: TTopazUIColor;
  Ref: TCOLORREF;
begin
  Result := False;
  E := Win32ElementFromHandle(AControl);
  if not Assigned(E) or (E^.Properties.Control <> ckTextbox) then
    exit;
  if E^.Properties.Style.Shape.Fill.Kind <> bkSolid then
    exit;
  Fill := E^.Properties.Style.Shape.Fill.Color;
  if (Fill and $FF) <> $FF then
    exit;

  Ref := TopazToColorRef(Fill);
  SetBkColor(ADC, Ref);
  SetBkMode(ADC, OPAQUE);
  if Length(E^.Properties.Text.Parts) > 0 then
    SetTextColor(ADC, TopazToColorRef(E^.Properties.Text.Parts[0].Color))
  else if ((Ref and $FF) + ((Ref shr 8) and $FF) + ((Ref shr 16) and $FF)) > 384 then
    SetTextColor(ADC, 0)
  else
    SetTextColor(ADC, $FFFFFF);

  if (Win32CtlBrush = 0) or (Win32CtlBrushColor <> Ref) then begin
    if Win32CtlBrush <> 0 then
      DeleteObject(Win32CtlBrush);
    Win32CtlBrush := CreateSolidBrush(Ref);
    Win32CtlBrushColor := Ref;
  end;
  AResult := LRESULT(Win32CtlBrush);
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
  if Assigned(E) then
    Ref := Win32ControlBackground(E);
  if weDark in AWindow^.Effects then
    Ref := $202020;
  SetBkColor(ADC, Ref);
  if Win32WindowUsesGlass(AWindow) or (Win32CaptureBackground >= 0) then
    SetBkMode(ADC, TRANSPARENT)
  else
    SetBkMode(ADC, OPAQUE);

  if weDark in AWindow^.Effects then
    Text := $F0F0F0
  else if Assigned(E) and (Length(E^.Properties.Text.Parts) > 0) then
    Text := TopazToColorRef(E^.Properties.Text.Parts[0].Color)
  else if ((Ref and $FF) + ((Ref shr 8) and $FF) + ((Ref shr 16) and $FF)) > 384 then
    Text := 0
  else
    Text := $FFFFFF;

  SetTextColor(ADC, Text);

  if Win32CaptureBackground >= 0 then begin
    SetBkColor(ADC, Win32CaptureBackground);
    SetDCBrushColor(ADC, Win32CaptureBackground);
    exit(LRESULT(GetStockObject(TPZ_DC_BRUSH)));
  end;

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
  BufferDC: HDC;
  Buffer: THandle;
begin
  GetClipBox(ADC, R{%H-});
  if IsRectEmpty(R) then
    exit;

  if Win32CaptureBackground >= 0 then begin
    SetDCBrushColor(ADC, Win32CaptureBackground);
    if FillRect(ADC, R, HBRUSH(GetStockObject(TPZ_DC_BRUSH))) = 0 then
      RaiseLastOSError;
    exit;
  end;

  if Win32WindowUsesGlass(AWindow) then begin
    Buffer := TopazBeginBufferedPaint(ADC, @R, TPZ_BPBF_TOPDOWNDIB, nil, BufferDC);
    if Buffer = 0 then
      raise EInvalidOperation.Create(
          TopazMessage(tmCannotBufferTransparentWindowBackground));
    try
      if FillRect(BufferDC, R, HBRUSH(GetStockObject(BLACK_BRUSH))) = 0 then
        RaiseLastOSError;
      OleCheck(TopazBufferedPaintSetAlpha(Buffer, nil, 0));
    except
      TopazEndBufferedPaint(Buffer, False);
      raise;
    end;

    OleCheck(TopazEndBufferedPaint(Buffer, True));
    exit;
  end;

  Brush := CreateSolidBrush(TopazToColorRef(AWindow^.Color));
  FillRect(ADC, R, Brush);
  DeleteObject(Brush);
end;
