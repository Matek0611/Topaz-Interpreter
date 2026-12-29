{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

const
  COCOA_TEXT_DRAW_OPTIONS = 1;
  COCOA_TEXT_UNLIMITED = 100000;

var
  CocoaRecreating: Boolean = False;

function CocoaStr(AString: NSString): UnicodeString;
begin
  if Assigned(AString) then
    Result := TopazUTF8Decode(AString.UTF8String)
  else
    Result := '';
end;

procedure CGSetFill(AContext: CGContextRef; AColor: TTopazUIColor);
begin
  CGContextSetRGBFillColor(AContext, (AColor shr 24) / 255, ((AColor shr 16) and $FF) / 255,
    ((AColor shr 8) and $FF) / 255, (AColor and $FF) / 255);
end;

procedure CGSetStroke(AContext: CGContextRef; AColor: TTopazUIColor);
begin
  CGContextSetRGBStrokeColor(AContext, (AColor shr 24) / 255, ((AColor shr 16) and $FF) / 255,
    ((AColor shr 8) and $FF) / 255, (AColor and $FF) / 255);
end;

procedure CGAddRoundRect(AContext: CGContextRef; const ARect: TTopazUIRect; ARadius: Double);
var
  R: Double;
begin
  R := Math.Min(ARadius, Math.Min(ARect.Width, ARect.Height) / 2);

  if R <= 0 then begin
    CGContextAddRect(AContext, CGRectMake(ARect.Left, ARect.Top, ARect.Width, ARect.Height));
    exit;
  end;

  CGContextMoveToPoint(AContext, ARect.Left + R, ARect.Top);
  CGContextAddArcToPoint(AContext, ARect.Right, ARect.Top, ARect.Right, ARect.Bottom, R);
  CGContextAddArcToPoint(AContext, ARect.Right, ARect.Bottom, ARect.Left, ARect.Bottom, R);
  CGContextAddArcToPoint(AContext, ARect.Left, ARect.Bottom, ARect.Left, ARect.Top, R);
  CGContextAddArcToPoint(AContext, ARect.Left, ARect.Top, ARect.Right, ARect.Top, R);
  CGContextClosePath(AContext);
end;

procedure CGReplayPath(AContext: CGContextRef; const APath: array of TTopazUICanvasPathCommand);
var
  I: SizeInt;
  CX, CY: Double;
begin
  CGContextBeginPath(AContext);
  CX := 0;
  CY := 0;

  for I := 0 to High(APath) do
    with APath[I] do
      case Kind of
        cpMove: begin
          CGContextMoveToPoint(AContext, X1, Y1);
          CX := X1;
          CY := Y1;
        end;
        cpLine: begin
          CGContextAddLineToPoint(AContext, X1, Y1);
          CX := X1;
          CY := Y1;
        end;
        cpQuad: begin
          CGContextAddQuadCurveToPoint(AContext, X1, Y1, X2, Y2);
          CX := X2;
          CY := Y2;
        end;
        cpCubic: begin
          CGContextAddCurveToPoint(AContext, X1, Y1, X2, Y2, X3, Y3);
          CX := X3;
          CY := Y3;
        end;
        cpClose:
          CGContextClosePath(AContext);
      end;
end;

procedure CGFillCurrentPath(AContext: CGContextRef; const ABrush: TTopazUIElementShapeBrush;
  const ABounds: TTopazUIRect);
var
  Space: CGColorSpaceRef;
  Grad: CGGradientRef;
  Comps: array[0..63] of CGFloat;
  Locs: array[0..15] of CGFloat;
  I, N: Integer;
  CX, CY, Len, Rad, Ang: Double;
begin
  case ABrush.Kind of
    bkSolid: begin
      CGSetFill(AContext, ABrush.Color);
      CGContextFillPath(AContext);
    end;

    bkGradient: begin
      N := ABrush.StopCount;

      if N < 1 then begin
        CGContextBeginPath(AContext);
        exit;
      end;

      if N = 1 then begin
        CGSetFill(AContext, ABrush.Gradient[0].Color);
        CGContextFillPath(AContext);
        exit;
      end;

      for I := 0 to N - 1 do begin
        Comps[I * 4] := (ABrush.Gradient[I].Color shr 24) / 255;
        Comps[I * 4 + 1] := ((ABrush.Gradient[I].Color shr 16) and $FF) / 255;
        Comps[I * 4 + 2] := ((ABrush.Gradient[I].Color shr 8) and $FF) / 255;
        Comps[I * 4 + 3] := (ABrush.Gradient[I].Color and $FF) / 255;
        Locs[I] := ABrush.Gradient[I].Position;
      end;

      Space := CGColorSpaceCreateDeviceRGB;
      Grad := CGGradientCreateWithColorComponents(Space, @Comps[0], @Locs[0], N);
      CX := (ABounds.Left + ABounds.Right) / 2;
      CY := (ABounds.Top + ABounds.Bottom) / 2;

      CGContextSaveGState(AContext);
      CGContextClip(AContext);

      if ABrush.Radial then begin
        Rad := Math.Max(ABounds.Width, ABounds.Height) / 2;
        CGContextDrawRadialGradient(AContext, Grad, CGPointMake(CX, CY), 0,
          CGPointMake(CX, CY), Rad, kCGGradientDrawsBeforeStartLocation or kCGGradientDrawsAfterEndLocation);
      end else begin
        Ang := DegToRad(ABrush.Angle);
        Len := (Abs(ABounds.Width * Sin(Ang)) + Abs(ABounds.Height * Cos(Ang))) / 2;
        CGContextDrawLinearGradient(AContext, Grad,
          CGPointMake(CX - Sin(Ang) * Len, CY + Cos(Ang) * Len),
          CGPointMake(CX + Sin(Ang) * Len, CY - Cos(Ang) * Len),
          kCGGradientDrawsBeforeStartLocation or kCGGradientDrawsAfterEndLocation);
      end;

      CGContextRestoreGState(AContext);
      CGGradientRelease(Grad);
      CGColorSpaceRelease(Space);
    end;
  else
    CGContextBeginPath(AContext);
  end;
end;

{ TTopazUIElementCanvas }

procedure TTopazUIElementCanvas.Save;
begin
  CGContextSaveGState(CGContextRef(Context));
end;

procedure TTopazUIElementCanvas.Restore;
begin
  CGContextRestoreGState(CGContextRef(Context));
end;

procedure TTopazUIElementCanvas.Translate(AX, AY: Double);
begin
  CGContextTranslateCTM(CGContextRef(Context), AX, AY);
end;

function TTopazUIElementCanvas.PixelRatio: Double;
begin
  Result := 1;
end;

procedure TTopazUIElementCanvas.ScaleBy(ASX, ASY: Double);
begin
  CGContextScaleCTM(CGContextRef(Context), ASX, ASY);
end;

procedure TTopazUIElementCanvas.Rotate(ARadians: Double);
begin
  CGContextRotateCTM(CGContextRef(Context), ARadians);
end;

procedure TTopazUIElementCanvas.Transform(AA, AB, AC, AD, AE, AF: Double);
begin
  CGContextConcatCTM(CGContextRef(Context), CGAffineTransformMake(AA, AB, AC, AD, AE, AF));
end;

procedure TTopazUIElementCanvas.SetStrokeStyle(ALineCap, ALineJoin: Byte;
  const ADashes: array of Single);
var Dashes: array of CGFloat;
    I: SizeInt;
begin
  CGContextSetLineCap(CGContextRef(Context), CGLineCap(ALineCap));
  CGContextSetLineJoin(CGContextRef(Context), CGLineJoin(ALineJoin));
  SetLength(Dashes, Length(ADashes));
  for I := 0 to High(ADashes) do
    Dashes[I] := ADashes[I];
  if Length(Dashes) > 0 then
    CGContextSetLineDash(CGContextRef(Context), 0, @Dashes[0], Length(Dashes))
  else
    CGContextSetLineDash(CGContextRef(Context), 0, nil, 0);
end;

procedure TTopazUIElementCanvas.SetOpacity(AOpacity: Double);
begin
  CGContextSetAlpha(CGContextRef(Context), AOpacity);
end;

procedure TTopazUIElementCanvas.SetShadow(AColor: TTopazUIColor; ABlur, AOffsetX,
  AOffsetY: Double);
var
  Space: CGColorSpaceRef;
  Comps: array[0..3] of CGFloat;
  Color: CGColorRef;
begin
  Space := CGColorSpaceCreateDeviceRGB;
  Comps[0] := (AColor shr 24) / 255;
  Comps[1] := ((AColor shr 16) and $FF) / 255;
  Comps[2] := ((AColor shr 8) and $FF) / 255;
  Comps[3] := (AColor and $FF) / 255;
  Color := CGColorCreate(Space, @Comps[0]);
  CGContextSetShadowWithColor(CGContextRef(Context), CGSizeMake(AOffsetX, -AOffsetY), ABlur, Color);
  CGColorRelease(Color);
  CGColorSpaceRelease(Space);
end;

procedure TTopazUIElementCanvas.ClearShadow;
begin
  CGContextSetShadowWithColor(CGContextRef(Context), CGSizeMake(0, 0), 0, nil);
end;

procedure TTopazUIElementCanvas.ClipRect(const ARect: TTopazUIRect);
begin
  CGContextClipToRect(CGContextRef(Context), CGRectMake(ARect.Left, ARect.Top, ARect.Width, ARect.Height));
end;

procedure TTopazUIElementCanvas.ClipRoundRect(const ARect: TTopazUIRect; ARadius: Double);
begin
  CGContextBeginPath(CGContextRef(Context));
  CGAddRoundRect(CGContextRef(Context), ARect, ARadius);
  CGContextClip(CGContextRef(Context));
end;

procedure TTopazUIElementCanvas.ClipPath;
begin
  CGReplayPath(CGContextRef(Context), Path);
  CGContextClip(CGContextRef(Context));
end;

procedure TTopazUIElementCanvas.FillRect(const ARect: TTopazUIRect;
  const ABrush: TTopazUIElementShapeBrush);
begin
  CGContextBeginPath(CGContextRef(Context));
  CGContextAddRect(CGContextRef(Context), CGRectMake(ARect.Left, ARect.Top, ARect.Width, ARect.Height));
  CGFillCurrentPath(CGContextRef(Context), ABrush, ARect);
end;

procedure TTopazUIElementCanvas.StrokeRect(const ARect: TTopazUIRect; AColor: TTopazUIColor;
  AWidth: Double);
begin
  CGSetStroke(CGContextRef(Context), AColor);
  CGContextSetLineWidth(CGContextRef(Context), AWidth);
  CGContextStrokeRect(CGContextRef(Context), CGRectMake(ARect.Left, ARect.Top, ARect.Width, ARect.Height));
end;

procedure TTopazUIElementCanvas.FillRoundRect(const ARect: TTopazUIRect; ARadius: Double;
  const ABrush: TTopazUIElementShapeBrush);
begin
  CGContextBeginPath(CGContextRef(Context));
  CGAddRoundRect(CGContextRef(Context), ARect, ARadius);
  CGFillCurrentPath(CGContextRef(Context), ABrush, ARect);
end;

procedure TTopazUIElementCanvas.StrokeRoundRect(const ARect: TTopazUIRect; ARadius: Double;
  AColor: TTopazUIColor; AWidth: Double);
begin
  CGContextBeginPath(CGContextRef(Context));
  CGAddRoundRect(CGContextRef(Context), ARect, ARadius);
  CGSetStroke(CGContextRef(Context), AColor);
  CGContextSetLineWidth(CGContextRef(Context), AWidth);
  CGContextStrokePath(CGContextRef(Context));
end;

procedure TTopazUIElementCanvas.FillEllipse(const ARect: TTopazUIRect;
  const ABrush: TTopazUIElementShapeBrush);
begin
  CGContextBeginPath(CGContextRef(Context));
  CGContextAddEllipseInRect(CGContextRef(Context), CGRectMake(ARect.Left, ARect.Top, ARect.Width,
    ARect.Height));
  CGFillCurrentPath(CGContextRef(Context), ABrush, ARect);
end;

procedure TTopazUIElementCanvas.StrokeEllipse(const ARect: TTopazUIRect; AColor: TTopazUIColor;
  AWidth: Double);
begin
  CGSetStroke(CGContextRef(Context), AColor);
  CGContextSetLineWidth(CGContextRef(Context), AWidth);
  CGContextStrokeEllipseInRect(CGContextRef(Context), CGRectMake(ARect.Left, ARect.Top, ARect.Width,
    ARect.Height));
end;

procedure TTopazUIElementCanvas.DrawLine(AX1, AY1, AX2, AY2: Double; AColor: TTopazUIColor;
  AWidth: Double);
begin
  CGContextBeginPath(CGContextRef(Context));
  CGContextMoveToPoint(CGContextRef(Context), AX1, AY1);
  CGContextAddLineToPoint(CGContextRef(Context), AX2, AY2);
  CGSetStroke(CGContextRef(Context), AColor);
  CGContextSetLineWidth(CGContextRef(Context), AWidth);
  CGContextStrokePath(CGContextRef(Context));
end;

procedure TTopazUIElementCanvas.FillPath(const ABrush: TTopazUIElementShapeBrush);
begin
  CGReplayPath(CGContextRef(Context), Path);
  CGFillCurrentPath(CGContextRef(Context), ABrush, CanvasPathBounds(Self));
end;

procedure TTopazUIElementCanvas.StrokePath(AColor: TTopazUIColor; AWidth: Double);
begin
  CGReplayPath(CGContextRef(Context), Path);
  CGSetStroke(CGContextRef(Context), AColor);
  CGContextSetLineWidth(CGContextRef(Context), AWidth);
  CGContextStrokePath(CGContextRef(Context));
end;

function TopazCTRubyAnnotationCreate(AAlignment, AOverhang: Byte; ASize: CGFloat;
  AText: Pointer): Pointer; cdecl;
  external '/System/Library/Frameworks/CoreText.framework/CoreText' name 'CTRubyAnnotationCreate';

var
  kCTRubyAnnotationAttributeName: Pointer; cvar; external
    '/System/Library/Frameworks/CoreText.framework/CoreText';

function CocoaCreateFont(const AFont: TTopazUIElementFont): NSFont;
const
  FeatureType: array[TTopazUIElementFontVariant] of Integer = (37, 1, 21, 6, 11, 1, 36);
  FeatureSelector: array[TTopazUIElementFontVariant] of Integer = (1, 2, 0, 0, 2, 4, 1);
var
  Size: CGFloat;
  Traits, Attributes, Feature: NSMutableDictionary;
  Features: NSMutableArray;
  Descriptor: NSFontDescriptor;
  Variant: TTopazUIElementFontVariant;
begin
  Size := AFont.Size;
  if Size <= 0 then
    Size := 12;

  Result := nil;

  if (AFont.Name <> '') and not SameText(AFont.Name, 'default') then
    Result := NSFont.fontWithName_size(UnicodeStringToNSString(AFont.Name), Size);

  if not Assigned(Result) and (AFont.Name <> '') and not SameText(AFont.Name, 'default') then
    Result := NSFontManager.sharedFontManager.fontWithFamily_traits_weight_size(
      UnicodeStringToNSString(AFont.Name), 0, 5, Size);

  if not Assigned(Result) then begin
    if AFont.Weight >= 600 then
      Result := NSFont.boldSystemFontOfSize(Size)
    else
      Result := NSFont.systemFontOfSize(Size);
  end;

  Traits := NSMutableDictionary.dictionaryWithCapacity(2);
  Traits.setObject_forKey(NSNumber.numberWithDouble(
    Math.EnsureRange((Integer(AFont.Weight) - 400) / 500, -0.8, 1.0)), NSFontWeightTrait);
  Traits.setObject_forKey(NSNumber.numberWithDouble(
    Math.EnsureRange(AFont.Width - 1, -1.0, 1.0)), NSFontWidthTrait);
  Attributes := NSMutableDictionary.dictionaryWithCapacity(2);
  Attributes.setObject_forKey(Traits, NSFontTraitsAttribute);
  if AFont.Variants <> [] then begin
    Features := NSMutableArray.array_;
    for Variant := Low(TTopazUIElementFontVariant) to High(TTopazUIElementFontVariant) do
      if Variant in AFont.Variants then begin
        Feature := NSMutableDictionary.dictionaryWithCapacity(2);
        Feature.setObject_forKey(NSNumber.numberWithInt(FeatureType[Variant]),
          NSFontFeatureTypeIdentifierKey);
        Feature.setObject_forKey(NSNumber.numberWithInt(FeatureSelector[Variant]),
          NSFontFeatureSelectorIdentifierKey);
        Features.addObject(Feature);
      end;
    Attributes.setObject_forKey(Features, NSFontFeatureSettingsAttribute);
  end;
  Descriptor := Result.fontDescriptor.fontDescriptorByAddingAttributes(Attributes);
  Result := NSFont.fontWithDescriptor_size(Descriptor, Size);
  if not Assigned(Result) then
    raise EInvalidOperation.Create(TopazMessage(tmCannotCreateTheRequestedFont));

  if (AFont.Style <> fsNormal) and Assigned(Result) then
    Result := NSFontManager.sharedFontManager.convertFont_toHaveTrait(Result, NSItalicFontMask);
end;

const
  COCOA_FONT_CACHE_SIZE = 64;

var
  CocoaFontKeys: array[0..COCOA_FONT_CACHE_SIZE - 1] of TTopazUIElementFont;
  CocoaFontValues: array[0..COCOA_FONT_CACHE_SIZE - 1] of NSFont;
  CocoaNextFont: SizeInt = 0;

function CocoaFont(const AFont: TTopazUIElementFont): NSFont;
var
  I: SizeInt;
begin
  for I := 0 to COCOA_FONT_CACHE_SIZE - 1 do
    if Assigned(CocoaFontValues[I]) and (CocoaFontKeys[I].Name = AFont.Name) and
      (CocoaFontKeys[I].Size = AFont.Size) and (CocoaFontKeys[I].Weight = AFont.Weight) and
      (CocoaFontKeys[I].Width = AFont.Width) and (CocoaFontKeys[I].Style = AFont.Style) and
      (CocoaFontKeys[I].Variants = AFont.Variants) then
      exit(CocoaFontValues[I]);

  Result := CocoaCreateFont(AFont);
  if pthread_main_np = 0 then
    exit;
  I := CocoaNextFont;
  CocoaNextFont := (CocoaNextFont + 1) mod COCOA_FONT_CACHE_SIZE;
  if Assigned(CocoaFontValues[I]) then
    CocoaFontValues[I].release;
  Result.retain;
  CocoaFontValues[I] := Result;
  CocoaFontKeys[I] := AFont;
end;

var
  CocoaDrawStorage, CocoaTrimStorage: NSTextStorage;
  CocoaDrawLayout, CocoaTrimLayout: NSLayoutManager;
  CocoaDrawContainer, CocoaTrimContainer: NSTextContainer;

procedure CocoaTextSystem(var AStorage: NSTextStorage; var ALayout: NSLayoutManager;
  var AContainer: NSTextContainer; AWidth: CGFloat);
begin
  if not Assigned(AStorage) then begin
    AStorage := NSTextStorage.alloc.init;
    ALayout := NSLayoutManager.alloc.init;
    AContainer := NSTextContainer.alloc.initWithContainerSize(
      NSMakeSize(AWidth, COCOA_TEXT_UNLIMITED));
    AContainer.setLineFragmentPadding(0);
    ALayout.addTextContainer(AContainer);
    AStorage.addLayoutManager(ALayout);
  end else
    AContainer.setContainerSize(NSMakeSize(AWidth, COCOA_TEXT_UNLIMITED));
end;

function CocoaAttributedText(constref ABlock: TTopazUIElementTextBlock;
  AManualOverflow: Boolean = False): NSMutableAttributedString;
var
  I: SizeInt;
  Attrs: NSMutableDictionary;
  Para: NSMutableParagraphStyle;
  Part: NSAttributedString;
  FontSize: Double;
  Ruby: Pointer;
  RubyText: array[0..3] of Pointer;
  RubyAlign: Byte;
begin
  Result := NSMutableAttributedString.alloc.init.autorelease;

  for I := 0 to High(ABlock.Parts) do begin
    if not ABlock.Parts[I].Visible then
      continue;

    Para := NSMutableParagraphStyle.alloc.init.autorelease;
    case ABlock.Parts[I].HorizontalPosition of
      tpStart: Para.setAlignment(0);
      {$ifdef CPUAARCH64}
      tpCenter: Para.setAlignment(1);
      tpEnd: Para.setAlignment(2);
      {$else}
      tpEnd: Para.setAlignment(1);
      tpCenter: Para.setAlignment(2);
      {$endif}
      tpJustify: Para.setAlignment(3);
    end;

    case ABlock.Parts[I].Wrap of
      twNone:
        if not AManualOverflow and
          ((ABlock.Parts[I].Overflow = #$2026) or
           (ABlock.Parts[I].Overflow = 'ellipsis')) then
          Para.setLineBreakMode(4)
        else
          Para.setLineBreakMode(2);
      twBalance: Para.setLineBreakMode(1);
    else
      Para.setLineBreakMode(0);
    end;

    if ABlock.Parts[I].LineHeight > 0 then begin
      Para.setMinimumLineHeight(ABlock.Parts[I].LineHeight);
      Para.setMaximumLineHeight(ABlock.Parts[I].LineHeight);
    end;

    if ABlock.Parts[I].Indent <> 0 then
      Para.setFirstLineHeadIndent(ABlock.Parts[I].Indent);

    Attrs := NSMutableDictionary.dictionaryWithCapacity(6);
    Attrs.setObject_forKey(CocoaFont(ABlock.Parts[I].Font), NSFontAttributeName);
    Attrs.setObject_forKey(TopazToNSColor(ABlock.Parts[I].Color), NSForegroundColorAttributeName);
    Attrs.setObject_forKey(Para, NSParagraphStyleAttributeName);

    if ABlock.Parts[I].LetterSpacing <> 0 then
      Attrs.setObject_forKey(NSNumber.numberWithDouble(ABlock.Parts[I].LetterSpacing), NSKernAttributeName);

    if ABlock.Parts[I].Outline.Size > 0 then begin
      FontSize := ABlock.Parts[I].Font.Size;
      if FontSize <= 0 then
        FontSize := 12;
      Attrs.setObject_forKey(NSNumber.numberWithDouble(-100 * ABlock.Parts[I].Outline.Size / FontSize),
        NSStrokeWidthAttributeName);
      Attrs.setObject_forKey(TopazToNSColor(ABlock.Parts[I].Outline.Color), NSStrokeColorAttributeName);
    end;

    if ABlock.Parts[I].Ruby.Content <> '' then begin
      FillChar(RubyText, SizeOf(RubyText), 0);
      RubyText[Ord(ABlock.Parts[I].Ruby.Position)] :=
        Pointer(UnicodeStringToNSString(ABlock.Parts[I].Ruby.Content));
      case ABlock.Parts[I].Ruby.Align of
        raStart: RubyAlign := 1;
        raCenter: RubyAlign := 2;
        raSpaceBetween: RubyAlign := 4;
        raSpaceAround: RubyAlign := 5;
      end;
      Ruby := TopazCTRubyAnnotationCreate(RubyAlign, 0, 0.45, @RubyText[0]);
      if not Assigned(Ruby) then
        raise EInvalidOperation.Create(TopazMessage(tmCannotCreateRubyAnnotation));
      try
        Attrs.setObject_forKey(NSObject(Ruby), NSString(kCTRubyAnnotationAttributeName));
      finally
        CFRelease(CFTypeRef(Ruby));
      end;
    end;

    Part := NSAttributedString.alloc.initWithString_attributes(
      UnicodeStringToNSString(ABlock.Parts[I].Content), Attrs).autorelease;
    Result.appendAttributedString(Part);
  end;
end;

function CocoaTrimText(AText: NSMutableAttributedString; const AOverflow: UnicodeString;
  AWrap: TTopazUIElementTextWrap; AWidth, AHeight: Double;
  out AVisibleLength: SizeInt): NSMutableAttributedString;
var
  Storage: NSTextStorage;
  Layout: NSLayoutManager;
  Container: NSTextContainer;
  Marker: NSAttributedString;
  Attributes: NSMutableDictionary;
  Source: NSString;
  Range: NSRange;
  Boundaries: array of SizeInt;
  Count, Index, LowIndex, HighIndex, MidIndex, Best: SizeInt;
  Candidate: NSMutableAttributedString;
  Box: NSRect;
  MeasureWidth: Double;
  MarkerText: UnicodeString;

  function Fits(ATextToMeasure: NSAttributedString): Boolean;
  begin
    Storage.setAttributedString(ATextToMeasure);
    Layout.ensureLayoutForTextContainer(Container);
    Box := Layout.usedRectForTextContainer(Container);
    Result := (Box.size.width <= AWidth + 0.01) and
      (Box.size.height <= AHeight + 0.01);
  end;

  function MakeCandidate(APrefix: SizeInt): NSMutableAttributedString;
  begin
    Result := NSMutableAttributedString.alloc.init.autorelease;
    if APrefix > 0 then
      Result.appendAttributedString(AText.attributedSubstringFromRange(NSMakeRange(0, APrefix)));
    Result.appendAttributedString(Marker);
  end;

begin
  Result := AText;
  AVisibleLength := AText.length;
  if (AOverflow = '') or (AVisibleLength = 0) then
    exit;

  MeasureWidth := AWidth;
  if AWrap = twNone then
    MeasureWidth := COCOA_TEXT_UNLIMITED;
  CocoaTextSystem(CocoaTrimStorage, CocoaTrimLayout, CocoaTrimContainer, MeasureWidth);
  Storage := CocoaTrimStorage;
  Layout := CocoaTrimLayout;
  Container := CocoaTrimContainer;
  begin
    if Fits(AText) then
      exit;
    if (Layout.numberOfGlyphs > 0) then
      AHeight := Math.Max(AHeight,
        Layout.lineFragmentRectForGlyphAtIndex_effectiveRange(0, nil).size.height);
    if Fits(AText) then
      exit;

    Attributes := NSMutableDictionary.dictionaryWithDictionary(
      AText.attributesAtIndex_effectiveRange(0, nil));
    Attributes.removeObjectForKey(NSObject(kCTRubyAnnotationAttributeName));
    MarkerText := AOverflow;
    if MarkerText = 'ellipsis' then
      MarkerText := #$2026;
    Marker := NSAttributedString.alloc.initWithString_attributes(
      UnicodeStringToNSString(MarkerText), Attributes).autorelease;
    Source := AText.string_;
    SetLength(Boundaries, 16);
    Count := 1;
    Boundaries[0] := 0;
    Index := 0;
    while Index < AVisibleLength do begin
      Range := Source.rangeOfComposedCharacterSequenceAtIndex(Index);
      Index := Range.location + Range.length;
      if Count = Length(Boundaries) then
        SetLength(Boundaries, Count * 2);
      Boundaries[Count] := Index;
      Inc(Count);
    end;

    LowIndex := 0;
    HighIndex := Count - 1;
    Best := 0;
    while LowIndex <= HighIndex do begin
      MidIndex := LowIndex + (HighIndex - LowIndex) div 2;
      Candidate := MakeCandidate(Boundaries[MidIndex]);
      if Fits(Candidate) then begin
        Best := MidIndex;
        LowIndex := MidIndex + 1;
      end else
        HighIndex := MidIndex - 1;
    end;
    AVisibleLength := Boundaries[Best];
    Result := MakeCandidate(AVisibleLength);
  end;
end;

const
  COCOA_MEASURE_BUCKETS = 1024;
  COCOA_MEASURE_WAYS = 4;

type

  { TTopazCocoaTextMeasurement }

  TTopazCocoaTextMeasurement = record
    Valid: Boolean;
    Part: TTopazUIElementText;
    MaxWidth: Double;
    Size: TPointF;
  end;

var
  CocoaMeasurements: array[0..COCOA_MEASURE_BUCKETS * COCOA_MEASURE_WAYS - 1] of TTopazCocoaTextMeasurement;
  CocoaNextMeasurement: array[0..COCOA_MEASURE_BUCKETS - 1] of Byte;

function CocoaMeasureBucket(const APart: TTopazUIElementText): SizeInt;
var
  Hash: UInt32;
  I: SizeInt;
begin
  Hash := 2166136261;
  for I := 1 to Length(APart.Content) do
    Hash := UInt32((UInt64(Hash xor Ord(APart.Content[I])) * 16777619) and $FFFFFFFF);
  for I := 1 to Length(APart.Font.Name) do
    Hash := UInt32((UInt64(Hash xor Ord(APart.Font.Name[I])) * 16777619) and $FFFFFFFF);
  Result := Hash mod COCOA_MEASURE_BUCKETS;
end;

function CocoaSameMeasureInput(const A, B: TTopazUIElementText): Boolean;
begin
  Result := (A.Content = B.Content) and (A.Font.Name = B.Font.Name) and
    (A.Font.Size = B.Font.Size) and (A.Font.Weight = B.Font.Weight) and
    (A.Font.Width = B.Font.Width) and (A.Font.Style = B.Font.Style) and
    (A.Font.Variants = B.Font.Variants) and (A.LetterSpacing = B.LetterSpacing) and
    (A.LineHeight = B.LineHeight) and (A.Indent = B.Indent) and (A.Wrap = B.Wrap) and
    (A.HorizontalPosition = B.HorizontalPosition) and (A.Overflow = B.Overflow);
end;

function TopazUIMeasureText(constref ABlock: TTopazUIElementTextBlock;
  AMaxWidth: Double): TPointF;
var
  Text: NSAttributedString;
  Box: NSRect;
  W: CGFloat;
  Cacheable: Boolean;
  Bucket, I, Slot: SizeInt;
begin
  Result := TPointF.Create(0, 0);

  if Length(ABlock.Parts) = 0 then
    exit;

  Cacheable := (Length(ABlock.Parts) = 1) and ABlock.Parts[0].Visible and
    (ABlock.Parts[0].Ruby.Content = '') and (ABlock.Parts[0].Outline.Size <= 0) and
    (Length(ABlock.Parts[0].Content) <= 4096) and (Length(ABlock.Parts[0].Font.Name) <= 256);
  Bucket := 0;
  if Cacheable then begin
    Bucket := CocoaMeasureBucket(ABlock.Parts[0]);
    for I := Bucket * COCOA_MEASURE_WAYS to (Bucket + 1) * COCOA_MEASURE_WAYS - 1 do
      if CocoaMeasurements[I].Valid and (CocoaMeasurements[I].MaxWidth = AMaxWidth) and
        CocoaSameMeasureInput(CocoaMeasurements[I].Part, ABlock.Parts[0]) then
        exit(CocoaMeasurements[I].Size);
  end;

  Text := CocoaAttributedText(ABlock);
  W := AMaxWidth;
  if W <= 0 then
    W := COCOA_TEXT_UNLIMITED;

  Box := Text.boundingRectWithSize_options(NSMakeSize(W, COCOA_TEXT_UNLIMITED), COCOA_TEXT_DRAW_OPTIONS);
  Result := TPointF.Create(Ceil(Box.size.width), Ceil(Box.size.height));

  if Cacheable then begin
    Slot := Bucket * COCOA_MEASURE_WAYS + CocoaNextMeasurement[Bucket];
    CocoaNextMeasurement[Bucket] := (CocoaNextMeasurement[Bucket] + 1) mod COCOA_MEASURE_WAYS;
    CocoaMeasurements[Slot].Valid := True;
    CocoaMeasurements[Slot].Part := ABlock.Parts[0];
    CocoaMeasurements[Slot].MaxWidth := AMaxWidth;
    CocoaMeasurements[Slot].Size := Result;
  end;
end;

function CocoaOpticalShift(AText: NSMutableAttributedString; ALayout: NSLayoutManager): Double;
var
  Font: NSFont;
  Line: NSRect;
  Baseline, Letters: Double;
begin
  Result := 0;
  if AText.length = 0 then
    exit;
  Font := NSFont(AText.attribute_atIndex_effectiveRange(NSFontAttributeName, 0, nil));
  if not Assigned(Font) then
    exit;
  Line := ALayout.lineFragmentRectForGlyphAtIndex_effectiveRange(0, nil);
  Baseline := ALayout.locationForGlyphAtIndex(0).y;
  Letters := Baseline - (Font.xHeight + Font.capHeight) / 4;
  Result := Ceil(Letters - Line.size.height / 2);
end;

const
  COCOA_TEXT_CACHE_LIMIT = 2000;
  COCOA_TEXT_CACHE_LENGTH = 512;

var
  CocoaTextCache: NSMutableDictionary;

function CocoaLaidOutText(AText: NSMutableAttributedString; const AOverflow: UnicodeString;
  AWrap: TTopazUIElementTextWrap; AWidth, AHeight: Double; AShared: Boolean;
  out AVisibleLength: SizeInt): NSTextStorage;
var
  Entry: NSArray;
  Key: NSAttributedString;
  Shape: NSString;
  Trimmed: NSMutableAttributedString;
  Layout: NSLayoutManager;
  Container: NSTextContainer;
begin
  AShared := AShared and (AText.length <= COCOA_TEXT_CACHE_LENGTH);
  if AShared then begin
    if not Assigned(CocoaTextCache) then
      CocoaTextCache := NSMutableDictionary.alloc.init;
    Shape := UnicodeStringToNSString(UnicodeString(Format('%.3f:%.3f:%d:',
      [AWidth, AHeight, Ord(AWrap)])) + AOverflow);
    Entry := NSArray(CocoaTextCache.objectForKey(AText));
    if Assigned(Entry) and NSString(Entry.objectAtIndex(1)).isEqualToString(Shape) then begin
      AVisibleLength := NSNumber(Entry.objectAtIndex(2)).integerValue;
      exit(NSTextStorage(Entry.objectAtIndex(0)));
    end;
  end;

  Key := nil;
  if AShared then
    Key := NSAttributedString.alloc.initWithAttributedString(AText).autorelease;
  Trimmed := CocoaTrimText(AText, AOverflow, AWrap, AWidth, AHeight, AVisibleLength);

  if not AShared then begin
    CocoaTextSystem(CocoaDrawStorage, CocoaDrawLayout, CocoaDrawContainer, AWidth);
    CocoaDrawStorage.setAttributedString(Trimmed);
    exit(CocoaDrawStorage);
  end;

  Result := nil;
  Layout := nil;
  Container := nil;
  CocoaTextSystem(Result, Layout, Container, AWidth);
  Layout.release;
  Container.release;
  Result.setAttributedString(Trimmed);
  Result.autorelease;
  if CocoaTextCache.count >= COCOA_TEXT_CACHE_LIMIT then
    CocoaTextCache.removeAllObjects;
  CocoaTextCache.setObject_forKey(NSArray.arrayWithObjects(Result, Shape,
    NSNumber.numberWithInteger(AVisibleLength), nil), Key);
end;

procedure TTopazUIElementCanvas.DrawText(constref ABlock: TTopazUIElementTextBlock;
  const ARect: TTopazUIRect);
var
  Text: NSMutableAttributedString;
  Storage: NSTextStorage;
  Layout: NSLayoutManager;
  Container: NSTextContainer;
  Box, Fragment, LineBounds, GlyphBounds: NSRect;
  ClipBounds: CGRect;
  GlyphRange, LineRange, Slice: NSRange;
  Location, GlyphLocation: NSPoint;
  Y, Free, X1, X2, Baseline, WaveX, WaveStep, WaveY, DeviceScale: Double;
  Offs: TPointF;
  BasePart, I, J, Start, Last, Glyph, LineEnd, G, VisibleLength, RangeEnd: SizeInt;
  Row: TTopazUIRect;
  Decoration: TTopazUIElementTextDecoration;
  Dashes: array[0..1] of CGFloat;
  Font: NSFont;
  Previous, Graphics: NSGraphicsContext;
begin
  if (Length(ABlock.Parts) = 0) or (ARect.Width <= 0) or (ARect.Height <= 0) then
    exit;

  BasePart := 0;
  while (BasePart < Length(ABlock.Parts)) and not ABlock.Parts[BasePart].Visible do
    Inc(BasePart);
  if BasePart = Length(ABlock.Parts) then
    exit;

  Text := CocoaAttributedText(ABlock, True);
  Storage := CocoaLaidOutText(Text, ABlock.Parts[BasePart].Overflow,
    ABlock.Parts[BasePart].Wrap, ARect.Width, ARect.Height,
    Length(ABlock.Selection.Positions) = 0, VisibleLength);
  Layout := NSLayoutManager(Storage.layoutManagers.objectAtIndex(0));
  Container := NSTextContainer(Layout.textContainers.objectAtIndex(0));
  for I := 0 to High(ABlock.Selection.Positions) do
    with ABlock.Selection.Positions[I] do begin
      RangeEnd := Math.Min(&To, VisibleLength);
      if From >= RangeEnd then
        continue;
      Storage.addAttribute_value_range(NSForegroundColorAttributeName,
        TopazToNSColor(ABlock.Selection.ForegroundColor), NSMakeRange(From, RangeEnd - From));
    end;
  Text := NSMutableAttributedString(Storage);
  begin
    Layout.ensureLayoutForTextContainer(Container);
    Box := Layout.usedRectForTextContainer(Container);
    Free := ARect.Height - Box.size.height;
    Offs := ABlock.Parts[BasePart].Offset;

    case ABlock.Parts[BasePart].VerticalPosition of
      tpCenter: Y := ARect.Top + Free / 2 - CocoaOpticalShift(Text, Layout);
      tpEnd: Y := ARect.Top + Free;
    else
      Y := ARect.Top;
    end;
    if (ABlock.Parts[BasePart].VerticalPosition = tpStart) and (ABlock.Parts[BasePart].LineHeight > 0) then
      Y := Y - 1;
    DeviceScale := Abs(CGContextGetCTM(CGContextRef(Context)).d);
    if DeviceScale > 0 then
      Y := Floor(Y * DeviceScale + 0.5) / DeviceScale;

    CGContextSaveGState(CGContextRef(Context));
    Previous := NSGraphicsContext.currentContext;
    if Assigned(Previous) then
      Previous.retain;
    Graphics := NSGraphicsContext.graphicsContextWithGraphicsPort_flipped(Context, True);
    NSGraphicsContext.setCurrentContext(Graphics);
    try
      CGContextClipToRect(CGContextRef(Context),
        CGRectMake(ARect.Left, ARect.Top, ARect.Width, ARect.Height));
      if ABlock.Parts[BasePart].Angle <> 0 then begin
        CGContextTranslateCTM(CGContextRef(Context), ARect.Left + Offs.X, Y + Offs.Y);
        CGContextRotateCTM(CGContextRef(Context), DegToRad(ABlock.Parts[BasePart].Angle));
        CGContextTranslateCTM(CGContextRef(Context), -ARect.Left - Offs.X, -Y - Offs.Y);
      end;
      for I := 0 to High(ABlock.Selection.Positions) do begin
        with ABlock.Selection.Positions[I] do begin
          RangeEnd := Math.Min(&To, VisibleLength);
          if From >= RangeEnd then
            continue;
          GlyphRange := Layout.glyphRangeForCharacterRange_actualCharacterRange(
            NSMakeRange(From, RangeEnd - From), nil);
        end;
        Glyph := GlyphRange.location;
        Last := GlyphRange.location + GlyphRange.length;
        while Glyph < Last do begin
          Fragment := Layout.lineFragmentRectForGlyphAtIndex_effectiveRange(Glyph, @LineRange);
          LineEnd := Math.Min(Last, SizeInt(LineRange.location + LineRange.length));
          if LineEnd <= Glyph then
            break;
          Slice := NSMakeRange(Glyph, LineEnd - Glyph);
          LineBounds := Layout.boundingRectForGlyphRange_inTextContainer(Slice, Container);
          Row := TTopazUIRect.Bounds(Round(ARect.Left + Offs.X + LineBounds.origin.x),
            Round(Y + Offs.Y + Fragment.origin.y + ABlock.Selection.Inset),
            Round(LineBounds.size.width),
            Round(Fragment.size.height - 2 * ABlock.Selection.Inset));
          if ABlock.Selection.Inset > 0 then begin
            Row.Left := Round((Row.Left + Row.Right - Row.Height) / 2);
            Row.Right := Row.Left + Row.Height;
          end;
          if ABlock.Selection.BorderColor <> 0 then begin
            CGSetFill(CGContextRef(Context), ABlock.Selection.BorderColor);
            CGContextBeginPath(CGContextRef(Context));
            CGAddRoundRect(CGContextRef(Context), TTopazUIRect.Create(Row.Left + 1, Row.Top + 1,
              Row.Right - 1, Row.Bottom), ABlock.Selection.Rounding);
            CGContextFillPath(CGContextRef(Context));
            Row := TTopazUIRect.Create(Row.Left + 2, Row.Top + 2, Row.Right - 2, Row.Bottom - 2);
          end;
          CGSetFill(CGContextRef(Context), ABlock.Selection.BackgroundColor);
          CGContextBeginPath(CGContextRef(Context));
          CGAddRoundRect(CGContextRef(Context), Row, ABlock.Selection.Rounding);
          CGContextFillPath(CGContextRef(Context));
          Glyph := LineEnd;
        end;
      end;

      Start := 0;
      for I := 0 to High(ABlock.Parts) do begin
        if not ABlock.Parts[I].Visible then
          continue;
        if Start >= VisibleLength then
          break;
        RangeEnd := Math.Min(Start + Length(ABlock.Parts[I].Content), VisibleLength);
        GlyphRange := Layout.glyphRangeForCharacterRange_actualCharacterRange(
          NSMakeRange(Start, RangeEnd - Start), nil);
        Inc(Start, Length(ABlock.Parts[I].Content));
        for J := 0 to High(ABlock.Parts[I].Decoration) do begin
          Decoration := ABlock.Parts[I].Decoration[J];
          Glyph := GlyphRange.location;
          Last := GlyphRange.location + GlyphRange.length;
          while Glyph < Last do begin
            Fragment := Layout.lineFragmentRectForGlyphAtIndex_effectiveRange(Glyph, @LineRange);
            LineEnd := Math.Min(Last, SizeInt(LineRange.location + LineRange.length));
            if LineEnd <= Glyph then
              break;
            Slice := NSMakeRange(Glyph, LineEnd - Glyph);
            LineBounds := Layout.boundingRectForGlyphRange_inTextContainer(Slice, Container);
            Location := Layout.locationForGlyphAtIndex(Glyph);
            X1 := ARect.Left + Offs.X + LineBounds.origin.x;
            X2 := X1 + LineBounds.size.width;
            Baseline := Y + Offs.Y + Fragment.origin.y + Location.y + Decoration.Offset;
            CGContextSaveGState(CGContextRef(Context));
            try
              if Decoration.SkipInk then begin
                Font := CocoaFont(ABlock.Parts[I].Font);
                for G := Glyph to LineEnd - 1 do begin
                  GlyphLocation := Layout.locationForGlyphAtIndex(G);
                  GlyphBounds := Font.boundingRectForGlyph(Layout.glyphAtIndex(G));
                  if (GlyphBounds.size.width <= 0) or (GlyphBounds.size.height <= 0) then
                    continue;
                  ClipBounds := CGContextGetClipBoundingBox(CGContextRef(Context));
                  CGContextBeginPath(CGContextRef(Context));
                  CGContextAddRect(CGContextRef(Context), ClipBounds);
                  CGContextAddRect(CGContextRef(Context), CGRectMake(
                    ARect.Left + Offs.X + Fragment.origin.x + GlyphLocation.x + GlyphBounds.origin.x - 1,
                    Y + Offs.Y + Fragment.origin.y + GlyphLocation.y -
                      GlyphBounds.origin.y - GlyphBounds.size.height - 1,
                    GlyphBounds.size.width + 2, GlyphBounds.size.height + 2));
                  CGContextEOClip(CGContextRef(Context));
                end;
              end;
              CGSetStroke(CGContextRef(Context), Decoration.Color);
              CGContextSetLineWidth(CGContextRef(Context), Decoration.Thickness);
              if Decoration.Style in [tdsDotted, tdsDashed] then begin
                if Decoration.Style = tdsDotted then begin
                  Dashes[0] := Decoration.Thickness;
                  Dashes[1] := Decoration.Thickness * 2;
                  CGContextSetLineCap(CGContextRef(Context), kCGLineCapRound);
                end else begin
                  Dashes[0] := Decoration.Thickness * 3;
                  Dashes[1] := Decoration.Thickness * 3;
                end;
                CGContextSetLineDash(CGContextRef(Context), 0, @Dashes[0], 2);
              end else
                CGContextSetLineDash(CGContextRef(Context), 0, nil, 0);
              CGContextBeginPath(CGContextRef(Context));
              CGContextMoveToPoint(CGContextRef(Context), X1, Baseline);
              if Decoration.Style = tdsWavy then begin
                WaveStep := Math.Max(Decoration.Thickness * 2, 1);
                WaveX := X1;
                WaveY := -Decoration.Thickness;
                while WaveX < X2 do begin
                  WaveX := Math.Min(WaveX + WaveStep, X2);
                  CGContextAddLineToPoint(CGContextRef(Context), WaveX, Baseline + WaveY);
                  WaveY := -WaveY;
                end;
              end else
                CGContextAddLineToPoint(CGContextRef(Context), X2, Baseline);
              if Decoration.Style = tdsDouble then begin
                CGContextMoveToPoint(CGContextRef(Context), X1, Baseline + Decoration.Thickness * 2);
                CGContextAddLineToPoint(CGContextRef(Context), X2, Baseline + Decoration.Thickness * 2);
              end;
              CGContextStrokePath(CGContextRef(Context));
            finally
              CGContextRestoreGState(CGContextRef(Context));
            end;
            Glyph := LineEnd;
          end;
        end;
      end;
      GlyphRange := Layout.glyphRangeForTextContainer(Container);
      Layout.drawGlyphsForGlyphRange_atPoint(GlyphRange, NSMakePoint(ARect.Left + Offs.X, Y + Offs.Y));
    finally
      NSGraphicsContext.setCurrentContext(Previous);
      if Assigned(Previous) then
        Previous.release;
      CGContextRestoreGState(CGContextRef(Context));
    end;
  end;
end;

function CocoaColorOf(AColor: TTopazUIColor): NSColor;
begin
  Result := NSColor.colorWithSRGBRed_green_blue_alpha(((AColor shr 24) and $FF) / 255,
    ((AColor shr 16) and $FF) / 255, ((AColor shr 8) and $FF) / 255, (AColor and $FF) / 255);
end;

type
  PTopazCocoaImage = ^TTopazCocoaImage;

  { TTopazCocoaImage }

  TTopazCocoaImage = record
    Image: NSImage;
    Overlay: CGContextRef;
    Canvas: TTopazUIElementCanvas;
    Width, Height: Double;
  end;

procedure TTopazUIElementCanvas.ClipMask(AImage: Pointer; const ARect: TTopazUIRect);
var Mask: CGImageRef;
begin
  if not Assigned(AImage) then
    exit;
  TopazUIImageFlush(AImage);
  Mask := CGBitmapContextCreateImage(PTopazCocoaImage(AImage)^.Overlay);
  try
    CGContextClipToMask(CGContextRef(Context),
      CGRectMake(ARect.Left, ARect.Top, ARect.Width, ARect.Height), Mask);
  finally
    CGImageRelease(Mask);
  end;
end;

function CocoaCreateImageCanvas(W, H: Double): CGContextRef;
var Space: CGColorSpaceRef;
begin
  Space := CGColorSpaceCreateDeviceRGB;
  try
    Result := CGBitmapContextCreate(nil, Max(1, Ceil(W)), Max(1, Ceil(H)),
      8, Max(1, Ceil(W)) * 4, Space, 1);
    if Result = nil then
      raise EOutOfMemory.Create(TopazMessage(tmCannotCreateTheGraphicCanvas));
  finally
    CGColorSpaceRelease(Space);
  end;
end;

function CocoaUprightImage(ABuffer: CGContextRef): CGImageRef;
var
  Source: CGImageRef;
  Target: CGContextRef;
  W, H: Integer;
begin
  Source := CGBitmapContextCreateImage(ABuffer);
  W := CGBitmapContextGetWidth(ABuffer);
  H := CGBitmapContextGetHeight(ABuffer);
  Target := CocoaCreateImageCanvas(W, H);
  try
    CGContextTranslateCTM(Target, 0, H);
    CGContextScaleCTM(Target, 1, -1);
    CGContextDrawImage(Target, CGRectMake(0, 0, W, H), Source);
    Result := CGBitmapContextCreateImage(Target);
  finally
    CGContextRelease(Target);
    CGImageRelease(Source);
  end;
end;

function TopazUILoadImage(const AFileName: UnicodeString): Pointer;
var
  Img: NSImage;
  Data: PTopazCocoaImage;
  Graphics, Previous: NSGraphicsContext;
  Rep: NSImageRep;
  Pixels: NSSize;
  I: Integer;
begin
  if LowerCase(ExtractFileExt(AFileName)) = '.svg' then
    exit(TopazUILoadSvg(AFileName));

  Img := NSImage.alloc.initWithContentsOfFile(UnicodeStringToNSString(AFileName));

  if not Assigned(Img) then
    raise EReadError.Create(
        TopazMessage(tmCannotDecodeImageUsingMacOSImageCodecs, [UTF8Encode(AFileName)]));
  if not Img.isValid then begin
    Img.release;
    raise EReadError.Create(
        TopazMessage(tmInvalidOrUnsupportedImage, [UTF8Encode(AFileName)]));
  end;

  New(Data);
  try
    FillChar(Data^, SizeOf(Data^), 0);
    Data^.Image := Img;
    Pixels := Img.size;
    for I := 0 to Integer(Img.representations.count) - 1 do begin
      Rep := NSImageRep(Img.representations.objectAtIndex(I));
      if (Rep.pixelsWide > Pixels.width) and (Rep.pixelsHigh > 0) then
        Pixels := NSMakeSize(Rep.pixelsWide, Rep.pixelsHigh);
    end;
    Data^.Width := Pixels.width;
    Data^.Height := Pixels.height;
    Data^.Overlay := CocoaCreateImageCanvas(Data^.Width, Data^.Height);
    Graphics := NSGraphicsContext.graphicsContextWithGraphicsPort_flipped(Data^.Overlay, False);
    Previous := NSGraphicsContext.currentContext;
    if Assigned(Previous) then
      Previous.saveGraphicsState;
    try
      NSGraphicsContext.setCurrentContext(Graphics);
      CGContextSaveGState(Data^.Overlay);
      CGContextTranslateCTM(Data^.Overlay, 0, CGBitmapContextGetHeight(Data^.Overlay));
      CGContextScaleCTM(Data^.Overlay, 1, -1);
      Img.drawInRect_fromRect_operation_fraction_respectFlipped_hints(
        NSMakeRect(0, 0, Data^.Width, Data^.Height), NSZeroRect, 2, 1, False, nil);
      CGContextRestoreGState(Data^.Overlay);
    finally
      if Assigned(Previous) then begin
        NSGraphicsContext.setCurrentContext(Previous);
        Previous.restoreGraphicsState;
      end else
        NSGraphicsContext.setCurrentContext(nil);
    end;
    Img.release;
    Data^.Image := nil;
    Data^.Canvas.Context := Data^.Overlay;
    Data^.Canvas.Window := nil;
    Data^.Canvas.Width := Data^.Width;
    Data^.Canvas.Height := Data^.Height;
    Data^.Canvas.Active := True;
    Result := Data;
  except
    if Assigned(Data^.Overlay) then
      CGContextRelease(Data^.Overlay);
    if Assigned(Img) then
      Img.release;
    Dispose(Data);
    raise;
  end;
end;

function TopazUILoadImageBytes(const ABytes: TBytes): Pointer;
var
  FileName: UnicodeString;
  Stream: TFileStream;
begin
  FileName := UnicodeString(GetTempFileName('', 'topaz-image'));
  try
    Stream := TFileStream.Create(FileName, fmCreate);
    try
      if Length(ABytes) > 0 then
        Stream.WriteBuffer(ABytes[0], Length(ABytes));
    finally
      Stream.Free;
    end;
    Result := TopazUILoadImage(FileName);
  finally
    DeleteFile(String(FileName));
  end;
end;

function TopazUICreateImage(AWidth, AHeight: Integer): Pointer;
var Data: PTopazCocoaImage;
begin
  if (AWidth <= 0) or (AHeight <= 0) then
    raise EArgumentOutOfRangeException.Create(
        TopazMessage(tmInvalidGraphicSizeX, [AWidth, AHeight]));
  New(Data);
  try
    FillChar(Data^, SizeOf(Data^), 0);
    Data^.Width := AWidth;
    Data^.Height := AHeight;
    Data^.Overlay := CocoaCreateImageCanvas(AWidth, AHeight);
    Data^.Canvas.Context := Data^.Overlay;
    Data^.Canvas.Window := nil;
    Data^.Canvas.Width := AWidth;
    Data^.Canvas.Height := AHeight;
    Data^.Canvas.Active := True;
    Result := Data;
  except
    if Assigned(Data^.Overlay) then
      CGContextRelease(Data^.Overlay);
    Dispose(Data);
    raise;
  end;
end;

function TopazUIUpdateVideoImage(var AHandle: Pointer; APlayer: TTopazMediaPlayer): Boolean;
var
  Image: PTopazCocoaImage;
  W, H, Row, Column: Integer;
  Frame: array of Byte;
  Source, Target: PByte;
begin
  Result := False;
  W := APlayer.VideoWidth;
  H := APlayer.VideoHeight;
  if (W <= 0) or (H <= 0) then
    exit;
  Image := AHandle;
  if not Assigned(Image) or (Round(Image^.Width) <> W) or (Round(Image^.Height) <> H) then
    Image := TopazUICreateImage(W, H);
  AHandle := Image;
  Frame := nil;
  SetLength(Frame, W * H * 4);
  Result := APlayer.CopyFrame(@Frame[0], W * 4, W, H);
  if not Result then
    exit;
  Target := CGBitmapContextGetData(Image^.Overlay);
  for Row := 0 to H - 1 do begin
    Source := @Frame[(H - 1 - Row) * W * 4];
    for Column := 0 to W - 1 do begin
      Target[0] := Source[2];
      Target[1] := Source[1];
      Target[2] := Source[0];
      Target[3] := 255;
      Inc(Source, 4);
      Inc(Target, 4);
    end;
  end;
end;

function TopazUIImageCanvas(AImage: Pointer): PTopazUIElementCanvas;
begin
  if Assigned(AImage) then
    Result := @PTopazCocoaImage(AImage)^.Canvas
  else
    Result := nil;
end;

function CocoaNSImage(AImage: Pointer): NSImage;
var Overlay: CGImageRef;
begin
  Result := nil;
  if not Assigned(AImage) then
    exit;
  Overlay := CocoaUprightImage(PTopazCocoaImage(AImage)^.Overlay);
  try
    Result := NSImage.alloc.initWithCGImage_size(Overlay,
      NSMakeSize(PTopazCocoaImage(AImage)^.Width,
      PTopazCocoaImage(AImage)^.Height)).autorelease;
  finally
    CGImageRelease(Overlay);
  end;
end;

procedure TopazUIImageFlush(AImage: Pointer);
begin
  if Assigned(AImage) and Assigned(PTopazCocoaImage(AImage)^.Overlay) then
    CGContextFlush(PTopazCocoaImage(AImage)^.Overlay);
end;

procedure TopazUISaveImage(AImage: Pointer; const AFileName: UnicodeString);
var
  Data: PTopazCocoaImage;
  Representation: NSData;
  Bitmap: NSBitmapImageRep;
  Image: CGImageRef;
  FileType: NSBitmapImageFileType;
begin
  Data := AImage;
  TopazUIImageFlush(AImage);
  case LowerCase(String(ExtractFileExt(AFileName))) of
    '.bmp': FileType := NSBitmapImageFileType(1);
    '.gif': FileType := NSBitmapImageFileType(2);
    '.jpg', '.jpeg': FileType := NSBitmapImageFileType(3);
    '.png': FileType := NSBitmapImageFileType(4);
  else
    FileType := NSBitmapImageFileType(0);
  end;
  Image := CocoaUprightImage(Data^.Overlay);
  try
    Bitmap := NSBitmapImageRep.alloc.initWithCGImage(Image);
    try
      Representation := Bitmap.representationUsingType_properties(FileType, nil);
      if (not Assigned(Representation)) or
        (not Representation.writeToFile_atomically(UnicodeStringToNSString(AFileName), True)) then
        raise EWriteError.Create(
            TopazMessage(tmCannotSaveImage, [UTF8Encode(AFileName)]));
    finally
      Bitmap.release;
    end;
  finally
    CGImageRelease(Image);
  end;
end;

procedure TopazUIFreeImage(AImage: Pointer);
begin
  if Assigned(AImage) then begin
    PTopazCocoaImage(AImage)^.Canvas.Active := False;
    if Assigned(PTopazCocoaImage(AImage)^.Image) then
      PTopazCocoaImage(AImage)^.Image.release;
    if Assigned(PTopazCocoaImage(AImage)^.Overlay) then
      CGContextRelease(PTopazCocoaImage(AImage)^.Overlay);
    Dispose(PTopazCocoaImage(AImage));
  end;
end;

function TopazUIImageSize(AImage: Pointer): TPointF;
begin
  if Assigned(AImage) then
    Result := TPointF.Create(PTopazCocoaImage(AImage)^.Width,
      PTopazCocoaImage(AImage)^.Height)
  else
    Result := TPointF.Create(0, 0);
end;

procedure TTopazUIElementCanvas.DrawImage(AImage: Pointer; const ARect: TTopazUIRect;
  AOpacity: Double);
var Overlay: CGImageRef;
begin
  if not Assigned(AImage) then
    exit;

  Overlay := CGBitmapContextCreateImage(PTopazCocoaImage(AImage)^.Overlay);
  CGContextSaveGState(CGContextRef(Context));
  try
    if AOpacity < 1 then begin
      CGContextBeginTransparencyLayer(CGContextRef(Context), nil);
      CGContextSetAlpha(CGContextRef(Context), Math.Max(0, AOpacity));
    end;
    CGContextDrawImage(CGContextRef(Context),
      CGRectMake(ARect.Left, ARect.Top, ARect.Width, ARect.Height), Overlay);
    if AOpacity < 1 then
      CGContextEndTransparencyLayer(CGContextRef(Context));
  finally
    CGContextRestoreGState(CGContextRef(Context));
    CGImageRelease(Overlay);
  end;
end;

var
  CocoaCursorOverridden: Boolean = False;

function CocoaSystemCursor(const AName: UnicodeString): NSCursor;
begin
  case AName of
    'hand', 'pointer': Result := NSCursor.pointingHandCursor;
    'text', 'ibeam': Result := NSCursor.IBeamCursor;
    'cross', 'crosshair', 'sizenwse', 'nwse', 'sizenesw', 'nesw': Result := NSCursor.crosshairCursor;
    'sizewe', 'ew', 'resizeh': Result := NSCursor.resizeLeftRightCursor;
    'sizens', 'ns', 'resizev': Result := NSCursor.resizeUpDownCursor;
    'sizeall', 'move': Result := NSCursor.openHandCursor;
    'no', 'forbidden': Result := NSCursor.operationNotAllowedCursor;
    'up': Result := NSCursor.resizeUpCursor;
  else
    Result := NSCursor.arrowCursor;
  end;
end;

procedure CocoaApplyElementCursor(AWindow: PTopazUIWindow; AX, AY: Double);
var
  Element: PTopazUIElement;
  Cur: NSCursor;
begin
  Cur := nil;
  Element := AWindow^.HitTestElements(AX, AY);
  while Assigned(Element) do begin
    with Element^.Properties do
      if (Cursor <> '') or (CursorImage <> nil) then begin
        if CursorImage <> nil then begin
          if CursorHandle = 0 then begin
            Cur := NSCursor.alloc.initWithImage_hotSpot(
              CocoaNSImage(CursorImage.Handle), NSMakePoint(CursorHotX, CursorHotY));
            CursorHandle := PtrUInt(Cur);
          end;
          Cur := NSCursor(CursorHandle);
        end else
          Cur := CocoaSystemCursor(Cursor);
        break;
      end;
    if Element^.ParentType <> eptElement then
      break;
    Element := Element^.ParentElement;
  end;

  if Assigned(Cur) then begin
    Cur.set_;
    CocoaCursorOverridden := True;
  end else if CocoaCursorOverridden then begin
    NSCursor.arrowCursor.set_;
    CocoaCursorOverridden := False;
  end;
end;

function CocoaTitlebarHeight(AWindow: NSWindow): CGFloat;
begin
  Result := NSHeight(AWindow.contentView.frame) - NSHeight(AWindow.contentLayoutRect);
  if Result < 0 then
    Result := 0;
end;

function CocoaLiveWindow(AWindow: PTopazUIWindow): NSWindow;
begin
  Result := nil;
  if not Assigned(AWindow) or not AWindow^.Base.Initialized then
    exit;
  Result := NSWindow(AWindow^.Base.Handle);
  if not Result.isKindOfClass(NSWindow) then begin
    AWindow^.Base.Handle := 0;
    Result := nil;
  end;
end;

function WindowClientRect(AWindow: PTopazUIWindow): TTopazUIRect;
var
  Wnd: NSWindow;
  Top: Double;
begin
  Wnd := CocoaLiveWindow(AWindow);
  if Wnd = nil then
    exit(TTopazUIRect.Bounds(0, 0, AWindow^.Base.Box.Width, AWindow^.Base.Box.Height));

  Top := 0;

  if AWindow^.Titlebar.Visible then
    Top := CocoaTitlebarHeight(Wnd);

  Result := TTopazUIRect.Bounds(0, Top, Wnd.contentView.bounds.size.width,
    Math.Max(0, Wnd.contentView.bounds.size.height - Top));
end;

procedure InvalidateWindowRect(AWindow: PTopazUIWindow; const ARect: TTopazUIRect);
var
  View: NSView;
  H, L, T, R, B: CGFloat;
begin
  if not Assigned(AWindow) or not AWindow^.Base.Initialized or (pthread_main_np = 0) then
    exit;
  if CocoaLiveWindow(AWindow) = nil then
    exit;

  View := NSWindow(AWindow^.Base.Handle).contentView;
  H := View.bounds.size.height;
  L := Math.Max(0, Floor(ARect.Left) - 1);
  T := Math.Max(0, Floor(ARect.Top) - 1);
  R := Math.Min(View.bounds.size.width, Ceil(ARect.Right) + 1);
  B := Math.Min(H, Ceil(ARect.Bottom) + 1);
  if (R <= L) or (B <= T) then
    exit;
  View.setNeedsDisplayInRect(NSMakeRect(L, H - B, R - L, B - T));
end;

procedure PlatformElementsChanged(AWindow: PTopazUIWindow);
begin
  InvalidateWindowRect(AWindow, WindowClientRect(AWindow));
end;

procedure CocoaBeginCanvas(AHeight: Double; AWindow: PTopazUIWindow;
  out ACanvas: TTopazUIElementCanvas; AFlipped: Boolean = False);
var
  Ctx: CGContextRef;
begin
  Ctx := CGContextRef(NSGraphicsContext.currentContext.graphicsPort);
  NSGraphicsContext.currentContext.saveGraphicsState;
  CGContextSaveGState(Ctx);
  if not AFlipped then begin
    CGContextTranslateCTM(Ctx, 0, AHeight);
    CGContextScaleCTM(Ctx, 1, -1);
  end;
  NSGraphicsContext.setCurrentContext(NSGraphicsContext.graphicsContextWithGraphicsPort_flipped(Ctx, True));

  ACanvas := Default(TTopazUIElementCanvas);
  ACanvas.Context := Ctx;
  ACanvas.Window := AWindow;
  ACanvas.Width := 0;
  ACanvas.Height := 0;
  ACanvas.Active := True;
  ACanvas.HasDirtyRect := False;
  ACanvas.Path := nil;
  ACanvas.PathX := 0;
  ACanvas.PathY := 0;
end;

procedure CocoaEndCanvas(var ACanvas: TTopazUIElementCanvas);
begin
  ACanvas.Active := False;
  CGContextRestoreGState(CGContextRef(ACanvas.Context));
  NSGraphicsContext.currentContext.restoreGraphicsState;
end;

procedure CocoaPaintElements(AView: NSView; AWindow: PTopazUIWindow; const ADirty: NSRect);
var
  Canvas: TTopazUIElementCanvas;
  Client, Dirty: TTopazUIRect;
  H: Double;
  Roots: TTopazUIElements;
  I: SizeInt;
  E: PTopazUIElement;
begin
  if Length(AWindow^.Elements) = 0 then
    exit;

  H := AView.bounds.size.height;
  Client := WindowClientRect(AWindow);
  Dirty := TTopazUIRect.Bounds(ADirty.origin.x - Client.Left,
    H - ADirty.origin.y - ADirty.size.height - Client.Top, ADirty.size.width, ADirty.size.height);

  CocoaBeginCanvas(H, AWindow, Canvas);
  try
    Canvas.ClipRect(TTopazUIRect.Bounds(ADirty.origin.x,
      H - ADirty.origin.y - ADirty.size.height, ADirty.size.width, ADirty.size.height));
    Canvas.Translate(Client.Left, Client.Top);
    Roots := Copy(AWindow^.Elements);

    for I := 0 to High(Roots) do begin
      E := Roots[I];

      if ((E^.Properties.Kind = ekNative) and not E^.Properties.Container) or not E^.Properties.Visible then
        continue;

      Canvas.Save;
      Canvas.Translate(E^.Base.Box.Left, E^.Base.Box.Top);
      E^.Paint(Canvas, TTopazUIRect.Bounds(Dirty.Left - E^.Base.Box.Left, Dirty.Top - E^.Base.Box.Top,
        Dirty.Width, Dirty.Height));
      Canvas.Restore;
    end;
  finally
    CocoaEndCanvas(Canvas);
  end;
end;

function CocoaNativePaint(AView: NSView; AElement: Pointer; const ADirty: NSRect): Boolean;
var
  E: PTopazUIElement;
  Canvas: TTopazUIElementCanvas;
  DirtyTop: Double;
begin
  E := AElement;
  Result := Assigned(E) and E^.Properties.CustomPaint and E^.Base.Handlers.Has('paint');

  if not Result then
    exit;

  DirtyTop := ADirty.origin.y;
  if not AView.isFlipped then
    DirtyTop := AView.bounds.size.height - ADirty.origin.y - ADirty.size.height;
  CocoaBeginCanvas(AView.bounds.size.height, E^.Window, Canvas, AView.isFlipped);
  try
    E^.Paint(Canvas, TTopazUIRect.Bounds(ADirty.origin.x, DirtyTop,
      ADirty.size.width, ADirty.size.height));
  finally
    CocoaEndCanvas(Canvas);
  end;
end;

procedure CocoaFillModifiers(var AEvent: TTopazUIEvent; ASource: NSEvent);
var
  Flags: NSUInteger;
begin
  Flags := ASource.modifierFlags;
  AEvent.ShiftKey := Flags and NSShiftKeyMask <> 0;
  AEvent.CtrlKey := Flags and NSControlKeyMask <> 0;
  AEvent.AltKey := Flags and NSAlternateKeyMask <> 0;
  AEvent.MetaKey := Flags and NSCommandKeyMask <> 0;
end;

function CocoaRouteMouse(AView: NSView; AWindow: PTopazUIWindow; ASource: NSEvent;
  AType: TTopazUIEventType; AButtons: UInt8): Boolean;
var
  Pt: NSPoint;
  Ev: TTopazUIEvent;
begin
  Pt := AView.convertPoint_fromView(ASource.locationInWindow, nil);

  Ev := TTopazUIEvent.Create(AType, AWindow);
  Ev.LocalPosition := TPoint.Create(Round(Pt.x), Round(AView.bounds.size.height - Pt.y));
  Ev.GlobalPosition := TPoint.Create(Round(NSEvent.mouseLocation.x),
    Round(NSScreen.mainScreen.frame.size.height - NSEvent.mouseLocation.y));
  Ev.MouseButtons := AButtons;
  Ev.MouseClicks := 0;

  if AType in [uieMouseDown, uieMouseUp, uieContextMenu] then
    Ev.MouseClicks := ASource.clickCount;

  if AType = uieMouseWheel then begin
    Ev.ScrollingDeltaX := ASource.scrollingDeltaX;
    Ev.ScrollingDeltaY := ASource.scrollingDeltaY;

    if not ASource.hasPreciseScrollingDeltas then begin
      Ev.ScrollingDeltaX *= 10;
      Ev.ScrollingDeltaY *= 10;
    end;
  end;

  CocoaFillModifiers(Ev, ASource);
  Result := AWindow^.RouteEvent(@Ev);
end;

const
  COCOA_VK_TABLE: array[0..127] of Word = (
    65, 83, 68, 70, 72, 71, 90, 88, 67, 86, 0, 66, 81, 87, 69, 82,
    89, 84, 49, 50, 51, 52, 54, 53, 187, 57, 55, 189, 56, 48, 221, 79,
    85, 219, 73, 80, 13, 76, 74, 222, 75, 186, 220, 188, 191, 78, 77, 190,
    9, 32, 192, 8, 13, 27, 93, 91, 16, 20, 18, 17, 16, 18, 17, 0,
    0, 110, 0, 106, 0, 107, 0, 144, 0, 0, 0, 111, 13, 0, 109, 0,
    0, 187, 96, 97, 98, 99, 100, 101, 102, 103, 0, 104, 105, 0, 0, 0,
    116, 117, 118, 114, 119, 120, 0, 122, 0, 124, 0, 0, 0, 121, 0, 123,
    0, 0, 0, 36, 33, 46, 115, 35, 113, 34, 112, 37, 39, 40, 38, 0);

function CocoaVirtualKey(AMacKeyCode: Integer): Integer;
begin
  if (AMacKeyCode >= 0) and (AMacKeyCode <= 127) and (COCOA_VK_TABLE[AMacKeyCode] <> 0) then
    Result := COCOA_VK_TABLE[AMacKeyCode]
  else
    Result := AMacKeyCode + 1000;
end;

function CocoaRouteKey(AWindow: PTopazUIWindow; ASource: NSEvent; AType: TTopazUIEventType): Boolean;
var
  Ev: TTopazUIEvent;
  Chars, Base, KeyText: UnicodeString;
  Printable: Boolean;
  Letter: Integer;
begin
  Chars := CocoaStr(ASource.characters);
  Base := CocoaStr(ASource.charactersIgnoringModifiers);

  Printable := (Length(Chars) > 0) and (Ord(Chars[1]) >= 32) and (Ord(Chars[1]) <> 127) and
    not ((Ord(Chars[1]) >= $F700) and (Ord(Chars[1]) <= $F8FF));

  KeyText := '';
  case ASource.keyCode of
    36, 76: KeyText := #13;
    48: KeyText := #9;
    51: KeyText := #8;
    53: KeyText := #27;
  end;
  if (KeyText = '') and Printable then
    KeyText := Chars;

  Ev := TTopazUIEvent.Create(AType, AWindow);
  Ev.KeyCode := CocoaVirtualKey(ASource.keyCode);
  Ev.Text := KeyText;
  CocoaFillModifiers(Ev, ASource);
  Result := AWindow^.RouteEvent(@Ev);

  if Result or (AType <> uieKeyDown) then
    exit;

  if Printable and not Ev.CtrlKey and not Ev.MetaKey then begin
    Ev.&Type := uieChar;
    Ev.Text := Chars;
    Result := AWindow^.RouteEvent(@Ev);
  end else if (Ev.CtrlKey or Ev.MetaKey) and not Ev.AltKey and (Length(Base) = 1) then begin
    Letter := Ord(LowerCase(Base)[1]);
    if (Letter >= Ord('a')) and (Letter <= Ord('z')) then begin
      if (Letter = Ord('z')) and Ev.ShiftKey then
        Letter := Ord('y');
      Ev.&Type := uieChar;
      Ev.Text := UnicodeChar(Letter - Ord('a') + 1);
      Result := AWindow^.RouteEvent(@Ev);
    end;
  end;
end;

type

  { TTopazCocoaClipView }

  TTopazCocoaClipView = objcclass(NSClipView)
  public
    ElementPtr: Pointer;

    function hitTest(aPoint: NSPoint): NSView; override;
  end;

  { TTopazCocoaImageCell }

  TTopazCocoaImageCell = objcclass(NSTextFieldCell)
  public
    ItemImage: NSImage;

    procedure drawWithFrame_inView(cellFrame: NSRect; controlView_: NSView);
      message 'drawWithFrame:inView:'; override;
  end;

  { TTopazCocoaActionTarget }

  TTopazCocoaActionTarget = objcclass(NSObject)
  public
    ElementPtr: Pointer;
    Updating, Multiline, Password, NativeBorder: Boolean;
    ListItems: NSMutableArray;
    ModelRevision: UInt64;
    DisplayRows: NSMutableArray;
    NodeItems: NSMutableArray;
    SpinField: NSTextField;
    Stepper: NSStepper;
    ClipView: NSClipView;
  public
    procedure activated(sender: id); message 'activated:';
    procedure tabView_didSelectTabViewItem(tabView: NSTabView;
      tabViewItem: NSTabViewItem); message 'tabView:didSelectTabViewItem:';
    procedure controlTextDidBeginEditing(obj: NSNotification); override;
    procedure controlTextDidChange(obj: NSNotification); override;
    procedure controlTextDidEndEditing(obj: NSNotification); override;
    function control_textView_doCommandBySelector(control: NSControl; textView: NSTextView;
      commandSelector: SEL): ObjCBOOL; message 'control:textView:doCommandBySelector:';
    procedure textDidBeginEditing(obj: NSNotification); message 'textDidBeginEditing:';
    procedure textDidChange(obj: NSNotification); message 'textDidChange:';
    procedure textDidEndEditing(obj: NSNotification); message 'textDidEndEditing:';
    function numberOfRowsInTableView(tableView: NSTableView): NSInteger; message 'numberOfRowsInTableView:';
    function tableView_objectValueForTableColumn_row(tableView: NSTableView;
      tableColumn: NSTableColumn; row: NSInteger): id; message 'tableView:objectValueForTableColumn:row:';
    procedure tableViewSelectionDidChange(obj: NSNotification); message 'tableViewSelectionDidChange:';
    function tableView_shouldSelectRow(tableView: NSTableView; row: NSInteger):
      ObjCBOOL; message 'tableView:shouldSelectRow:';
    function tableView_isGroupRow(tableView: NSTableView; row: NSInteger):
      ObjCBOOL; message 'tableView:isGroupRow:';
    procedure tableView_willDisplayCell_forTableColumn_row(tableView: NSTableView;
      cell: id; tableColumn: NSTableColumn; row: NSInteger);
      message 'tableView:willDisplayCell:forTableColumn:row:';
    procedure outlineView_willDisplayCell_forTableColumn_item(outlineView: NSOutlineView;
      cell: id; tableColumn: NSTableColumn; item: id);
      message 'outlineView:willDisplayCell:forTableColumn:item:';
    function outlineView_numberOfChildrenOfItem(outlineView: NSOutlineView; item: id):
      NSInteger; message 'outlineView:numberOfChildrenOfItem:';
    function outlineView_child_ofItem(outlineView: NSOutlineView; index: NSInteger; item: id):
      id; message 'outlineView:child:ofItem:';
    function outlineView_isItemExpandable(outlineView: NSOutlineView; item: id):
      ObjCBOOL; message 'outlineView:isItemExpandable:';
    function outlineView_objectValueForTableColumn_byItem(outlineView: NSOutlineView;
      tableColumn: NSTableColumn; item: id): id; message 'outlineView:objectValueForTableColumn:byItem:';
    function outlineView_shouldSelectItem(outlineView: NSOutlineView; item: id):
      ObjCBOOL; message 'outlineView:shouldSelectItem:';
    procedure outlineViewSelectionDidChange(obj: NSNotification); message 'outlineViewSelectionDidChange:';
    procedure outlineViewItemDidExpand(obj: NSNotification); message 'outlineViewItemDidExpand:';
    procedure outlineViewItemDidCollapse(obj: NSNotification); message 'outlineViewItemDidCollapse:';
  end;

  { TTopazCocoaButtonView }

  TTopazCocoaButtonView = objcclass(NSButton)
  public
    ElementPtr: Pointer;
  public
    procedure drawRect(dirtyRect: NSRect); message 'drawRect:'; override;
  end;

  { TTopazCocoaTextView }

  TTopazCocoaTextView = objcclass(NSTextField)
  public
    ElementPtr: Pointer;
  public
    procedure drawRect(dirtyRect: NSRect); message 'drawRect:'; override;
    function textView_menu_forEvent_atIndex(view: NSTextView; aMenu: NSMenu;
      event: NSEvent; charIndex: NSUInteger): NSMenu; message 'textView:menu:forEvent:atIndex:';
  end;

  { TTopazCocoaSecureTextView }

  TTopazCocoaSecureTextView = objcclass(NSSecureTextField)
  public
    ElementPtr: Pointer;
  public
    procedure drawRect(dirtyRect: NSRect); message 'drawRect:'; override;
    function textView_menu_forEvent_atIndex(view: NSTextView; aMenu: NSMenu;
      event: NSEvent; charIndex: NSUInteger): NSMenu; message 'textView:menu:forEvent:atIndex:';
  end;

  { TTopazCocoaPopUpView }

  TTopazCocoaPopUpView = objcclass(NSPopUpButton)
  public
    ElementPtr: Pointer;
    PopupPanel: NSPanel;
    PopupScroll: NSScrollView;
    PopupDone: Boolean;
    PopupCommitIndex: NSInteger;
  public
    procedure drawRect(dirtyRect: NSRect); message 'drawRect:'; override;
    procedure mouseDown(theEvent: NSEvent); override;
    procedure keyDown(theEvent: NSEvent); override;
    procedure performClick(sender: id); override;
    procedure closeScrollPopover; message 'topazCloseScrollPopover';
    function isDropdownShown: ObjCBOOL; message 'topazIsDropdownShown';
    procedure runDropdown(initialEvent: NSEvent); message 'topazRunDropdown:';
  end;

  { TTopazCocoaComboItemView }

  TTopazCocoaComboItemView = objcclass(NSView)
  public
    ElementPtr: Pointer;
    ItemIndex: NSInteger;
    Highlighted: Boolean;

    procedure drawRect(dirtyRect: NSRect); override;
    procedure mouseEntered(event: NSEvent); override;
    procedure mouseExited(event: NSEvent); override;
    procedure mouseUp(event: NSEvent); override;
  end;

  { TTopazCocoaSliderView }

  TTopazCocoaSliderView = objcclass(NSSlider)
  public
    ElementPtr: Pointer;
  public
    procedure drawRect(dirtyRect: NSRect); message 'drawRect:'; override;
  end;

  NSSwitch = objcclass external name 'NSSwitch' (NSControl)
  public
    function intrinsicContentSize: NSSize; message 'intrinsicContentSize';
    function state: NSInteger; message 'state';
    procedure setState(AValue: NSInteger); message 'setState:';
  end;

  { TTopazCocoaSwitchView }

  TTopazCocoaSwitchView = objcclass(NSSwitch)
  public
    ElementPtr: Pointer;
  end;

  { TTopazCocoaTabView }

  TTopazCocoaTabView = objcclass(NSTabView)
  public
    ElementPtr: Pointer;
  public
    function hitTest(aPoint: NSPoint): NSView; message 'hitTest:'; override;
  end;

  { TTopazCocoaPageView }

  TTopazCocoaPageView = objcclass(NSView)
  public
    ElementPtr: Pointer;
    PageIndex: SizeInt;
  public
    function hitTest(aPoint: NSPoint): NSView; message 'hitTest:'; override;
    procedure drawRect(dirtyRect: NSRect); message 'drawRect:'; override;
  end;

  { TTopazCocoaProgressView }

  TTopazCocoaProgressView = objcclass(NSProgressIndicator)
  public
    ElementPtr: Pointer;
  public
    procedure drawRect(dirtyRect: NSRect); message 'drawRect:'; override;
  end;

{ TTopazCocoaTabView }

function TTopazCocoaTabView.hitTest(aPoint: NSPoint): NSView;
begin
  if NSPointInRect(convertPoint_fromView(aPoint, superview), contentRect) then
    Result := nil
  else
    Result := inherited hitTest(aPoint);
end;

{ TTopazCocoaClipView }

function TTopazCocoaClipView.hitTest(aPoint: NSPoint): NSView;
var
  P: NSPoint;
  I: NSInteger;
  View: NSView;
  Current: PTopazUIElement;
begin
  Result := nil;
  if isHidden then
    exit;

  Current := ElementPtr;
  while Assigned(Current) do begin
    if Current^.Properties.HitTransparent then
      exit;
    if Current^.ParentType <> eptElement then
      break;
    Current := Current^.ParentElement;
  end;

  P := convertPoint_fromView(aPoint, superview);
  if not NSPointInRect(P, bounds) then
    exit;

  for I := NSInteger(subviews.count) - 1 downto 0 do begin
    View := NSView(subviews.objectAtIndex(I));
    if not View.isHidden then begin
      Result := View.hitTest(P);
      if Assigned(Result) then
        exit;
    end;
  end;
end;

{ TTopazCocoaPageView }

function TTopazCocoaPageView.hitTest(aPoint: NSPoint): NSView;
begin
  Result := nil;
end;

procedure TTopazCocoaPageView.drawRect(dirtyRect: NSRect);
var
  E, Kid: PTopazUIElement;
  Canvas: TTopazUIElementCanvas;
  Tab: NSView;
  P: NSPoint;
  TopY: Double;
begin
  E := ElementPtr;

  if not Assigned(E) or not Assigned(E^.Window) or (E^.Base.Handle = 0) or
    (PageIndex < 0) or (PageIndex > High(E^.Children)) then
      exit;

  Kid := E^.Children[PageIndex];

  if not Kid^.Properties.Visible then
    exit;

  Tab := NSView(E^.Base.Handle);
  CocoaBeginCanvas(bounds.size.height, E^.Window, Canvas);
  try
    P := Tab.convertPoint_fromView(NSMakePoint(0, bounds.size.height), Self);

    if Tab.isFlipped then
      TopY := P.y
    else
      TopY := Tab.bounds.size.height - P.y;

    Canvas.Translate(-P.x, -TopY);
    Canvas.Translate(Kid^.Base.Box.Left, Kid^.Base.Box.Top);
    Kid^.Paint(Canvas, TTopazUIRect.Bounds(0, 0, Kid^.Base.Box.Width, Kid^.Base.Box.Height));
  finally
    CocoaEndCanvas(Canvas);
  end;
end;

{ TTopazCocoaButtonView }

procedure TTopazCocoaButtonView.drawRect(dirtyRect: NSRect);
begin
  if not CocoaNativePaint(Self, ElementPtr, dirtyRect) then
    inherited drawRect(dirtyRect);
end;

procedure CocoaLocalizeTextMenu(AMenu: NSMenu);
const
  Actions: array[0..7] of PChar = (
    'undo:', 'redo:', 'cut:', 'copy:', 'paste:', 'pasteAsPlainText:',
    'delete:', 'selectAll:'
  );
  Captions: array[0..7] of TTopazUIText = (
    uitUndo, uitRedo, uitCut, uitCopy, uitPaste, uitPasteMatchStyle,
    uitDelete, uitSelectAll
  );
var
  I, J: NSInteger;
  Item: NSMenuItem;
begin
  if not Assigned(AMenu) then
    exit;
  for I := 0 to AMenu.numberOfItems - 1 do begin
    Item := AMenu.itemAtIndex(I);
    for J := Low(Actions) to High(Actions) do
      if Item.action = sel_registerName(Actions[J]) then begin
        Item.setTitle(UnicodeStringToNSString(TopazUIText(Captions[J],
          TopazApplication^.Language)));
        break;
      end;
    CocoaLocalizeTextMenu(Item.submenu);
  end;
end;

{ TTopazCocoaTextView }

function TTopazCocoaTextView.textView_menu_forEvent_atIndex(view: NSTextView;
  aMenu: NSMenu; event: NSEvent; charIndex: NSUInteger): NSMenu;
begin
  CocoaLocalizeTextMenu(aMenu);
  Result := aMenu;
end;

{ TTopazCocoaSecureTextView }

function TTopazCocoaSecureTextView.textView_menu_forEvent_atIndex(view: NSTextView;
  aMenu: NSMenu; event: NSEvent; charIndex: NSUInteger): NSMenu;
begin
  CocoaLocalizeTextMenu(aMenu);
  Result := aMenu;
end;

{ TTopazCocoaTextView }

procedure TTopazCocoaTextView.drawRect(dirtyRect: NSRect);
begin
  if not CocoaNativePaint(Self, ElementPtr, dirtyRect) then
    inherited drawRect(dirtyRect);
end;

{ TTopazCocoaSecureTextView }

procedure TTopazCocoaSecureTextView.drawRect(dirtyRect: NSRect);
begin
  if not CocoaNativePaint(Self, ElementPtr, dirtyRect) then
    inherited drawRect(dirtyRect);
end;

procedure CocoaDrawComboItem(E: PTopazUIElement; Index: NSInteger;
  Selected: Boolean; const Frame: NSRect; AView: NSView);
var
  Canvas: TTopazUIElementCanvas;
  Ev: TTopazUIEvent;
  Attrs: NSMutableDictionary;
  Text: NSAttributedString;
  Top: Double;
begin
  if (E = nil) or (Index < 0) or (Index >= Length(E^.Properties.Items)) then
    exit;

  NSGraphicsContext.currentContext.saveGraphicsState;
  try
    if Selected then
      NSColor.selectedMenuItemColor.setFill
    else
      NSColor.controlBackgroundColor.setFill;

    NSRectFill(Frame);
    Attrs := NSMutableDictionary.dictionary;
    Attrs.setObject_forKey(NSFont.systemFontOfSize(0), NSFontAttributeName);

    if Selected then
      Attrs.setObject_forKey(NSColor.selectedMenuItemTextColor, NSForegroundColorAttributeName)
    else
      Attrs.setObject_forKey(NSColor.controlTextColor, NSForegroundColorAttributeName);

    Text := NSAttributedString.alloc.initWithString_attributes(
      UnicodeStringToNSString(E^.Properties.Items[Index]), Attrs);

    try
      Text.drawInRect(NSMakeRect(Frame.origin.x + 4, Frame.origin.y + 3,
        Math.Max(0, Frame.size.width - 8), Frame.size.height - 4));
    finally
      Text.release;
    end;

    if E^.Base.Handlers.Has('drawitem') then begin
      Top := Frame.origin.y;

      if not AView.isFlipped then
        Top := AView.bounds.size.height - Frame.origin.y - Frame.size.height;

      CocoaBeginCanvas(AView.bounds.size.height, E^.Window, Canvas, AView.isFlipped);
      try
        Canvas.Translate(Frame.origin.x, Top);
        Canvas.Width := Frame.size.width;
        Canvas.Height := Frame.size.height;
        Canvas.ClipRect(TTopazUIRect.Create(0, 0, Canvas.Width, Canvas.Height));
        Ev := TTopazUIEvent.Create(uieDrawItem, E);
        Ev.DrawCanvas := @Canvas;
        Ev.ItemIndex := Index;
        Ev.ItemSelected := Selected;
        Ev.Dimensions := Point(Round(Canvas.Width), Round(Canvas.Height));
        Ev.Text := E^.Properties.Items[Index];
        E^.Dispatch(@Ev);
      finally
        CocoaEndCanvas(Canvas);
      end;
    end;
  finally
    NSGraphicsContext.currentContext.restoreGraphicsState;
  end;
end;

{ TTopazCocoaComboItemView }

procedure TTopazCocoaComboItemView.drawRect(dirtyRect: NSRect);
begin
  CocoaDrawComboItem(ElementPtr, ItemIndex, Highlighted, bounds, Self);
end;

procedure TTopazCocoaComboItemView.mouseEntered(event: NSEvent);
begin
  Highlighted := True;
  setNeedsDisplay_(True);
end;

procedure TTopazCocoaComboItemView.mouseExited(event: NSEvent);
begin
  Highlighted := False;
  setNeedsDisplay_(True);
end;

procedure TTopazCocoaComboItemView.mouseUp(event: NSEvent);
var
  E: PTopazUIElement;
  Popup: NSPopUpButton;
begin
  E := ElementPtr;
  if (E = nil) or not E^.Properties.Enabled then
    exit;

  Popup := NSPopUpButton(E^.Base.Handle);
  Popup.selectItemAtIndex(ItemIndex);
  Popup.menu.cancelTracking;
  TTopazCocoaActionTarget(E^.Base.Metadata).activated(Popup);
end;

{ TTopazCocoaPopUpView }

procedure TTopazCocoaPopUpView.drawRect(dirtyRect: NSRect);
var
  E: PTopazUIElement;
begin
  if not CocoaNativePaint(Self, ElementPtr, dirtyRect) then
    inherited drawRect(dirtyRect);

  E := ElementPtr;
  if Assigned(E) and E^.Properties.OwnerDraw then
    CocoaDrawComboItem(E, indexOfSelectedItem, False,
      NSMakeRect(4, 3, Math.Max(0, bounds.size.width - 26), Math.Max(0, bounds.size.height - 6)),
      Self);
end;

{ TTopazCocoaSliderView }

procedure TTopazCocoaSliderView.drawRect(dirtyRect: NSRect);
begin
  if not CocoaNativePaint(Self, ElementPtr, dirtyRect) then
    inherited drawRect(dirtyRect);
end;

{ TTopazCocoaProgressView }

procedure TTopazCocoaProgressView.drawRect(dirtyRect: NSRect);
begin
  if not CocoaNativePaint(Self, ElementPtr, dirtyRect) then
    inherited drawRect(dirtyRect);
end;

function CocoaElementVisible(AElement: PTopazUIElement): Boolean;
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

procedure CocoaUncheckGroup(AWindow: PTopazUIWindow; AExcept: PTopazUIElement);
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

{ TTopazCocoaActionTarget }

procedure TTopazCocoaActionTarget.activated(sender: id);
var
  E: PTopazUIElement;
  Ev: TTopazUIEvent;
  View: NSObject;
begin
  E := ElementPtr;

  if Updating or not Assigned(E) or not Assigned(E^.Window) then
    exit;

  View := NSObject(sender);

  with E^.Properties do
    case Control of
      ckCheckbox: begin
        if Options.Indeterminate then begin
          Options.Indeterminate := False;
          NSButton(View).setAllowsMixedState(False);
          NSButton(View).setState(NSOnState);
        end;
        Checked := NSButton(View).state = NSOnState;
      end;
      ckRadio: begin
        Checked := True;
        CocoaUncheckGroup(E^.Window, E);
      end;
      ckCombobox: begin
        SelectedIndex := NSPopUpButton(View).indexOfSelectedItem;
        if (SelectedIndex >= 0) and (SelectedIndex <= High(Items)) then
          E^.SetText(Items[SelectedIndex]);
      end;
      ckSlider:
        Value := TopazUISliderFlip(E, NSSlider(View).doubleValue, Options.Active and Options.Inverted);
      ckSpinEdit: begin
        Value := Stepper.doubleValue;
        SpinField.setDoubleValue(Value);
      end;
      ckSwitch:
        Checked := NSSwitch(View).state = NSOnState;
    end;

  if Assigned(E^.Window) and E^.Properties.Focusable then
    E^.Window^.FocusElement(E);

  case E^.Properties.Control of
    ckButton: begin
      Ev := TTopazUIEvent.Create(uieClick, E);
      E^.Dispatch(@Ev);
    end;
    ckCheckbox, ckRadio: begin
      Ev := TTopazUIEvent.Create(uieChange, E);
      E^.Dispatch(@Ev);
      Ev := TTopazUIEvent.Create(uieClick, E);
      E^.Dispatch(@Ev);
    end;
    ckCombobox: begin
      Ev := TTopazUIEvent.Create(uieSelect, E);
      E^.Dispatch(@Ev);
      Ev := TTopazUIEvent.Create(uieChange, E);
      E^.Dispatch(@Ev);
    end;
    ckSwitch: begin
      Ev := TTopazUIEvent.Create(uieChange, E);
      E^.Dispatch(@Ev);
    end;
    ckSlider, ckSpinEdit: begin
      Ev := TTopazUIEvent.Create(uieInput, E);
      E^.Dispatch(@Ev);
      Ev := TTopazUIEvent.Create(uieChange, E);
      E^.Dispatch(@Ev);
    end;
  end;
end;

procedure TTopazCocoaActionTarget.tabView_didSelectTabViewItem(tabView: NSTabView;
  tabViewItem: NSTabViewItem);
var
  E: PTopazUIElement;
  Ev: TTopazUIEvent;
  Idx: SizeInt;
begin
  E := ElementPtr;

  if not Assigned(E) or not Assigned(E^.Window) then
    exit;

  Idx := tabView.indexOfTabViewItem(tabViewItem);

  if (Idx < 0) or (Idx = E^.Properties.SelectedIndex) then
    exit;

  E^.Properties.SelectedIndex := Idx;
  Ev := TTopazUIEvent.Create(uieSelect, E);
  E^.Dispatch(@Ev);
  Ev := TTopazUIEvent.Create(uieChange, E);
  E^.Dispatch(@Ev);
  E^.Window^.LayoutElements;
end;

procedure TTopazCocoaActionTarget.controlTextDidBeginEditing(obj: NSNotification);
var
  E: PTopazUIElement;
begin
  E := ElementPtr;

  if Assigned(E) and Assigned(E^.Window) then
    E^.Window^.FocusElement(E);
end;

procedure TTopazCocoaActionTarget.controlTextDidChange(obj: NSNotification);
var
  E: PTopazUIElement;
  Ev: TTopazUIEvent;
  Number: Double;
begin
  E := ElementPtr;

  if Updating or not Assigned(E) then
    exit;
  if E^.Properties.Control = ckSpinEdit then begin
    if TryStrToFloat(string(CocoaStr(SpinField.stringValue)), Number) and
      not IsNan(Number) and not IsInfinite(Number) and
      (Number >= E^.Properties.Min) and (Number <= E^.Properties.Max) then begin
      E^.Properties.Value := Number;
      Stepper.setDoubleValue(Number);
      Ev := TTopazUIEvent.Create(uieInput, E);
      E^.Dispatch(@Ev);
      Ev := TTopazUIEvent.Create(uieChange, E);
      E^.Dispatch(@Ev);
    end;
    exit;
  end;
  if E^.Properties.Control <> ckTextbox then
    exit;

  if Length(E^.Properties.Text.Parts) = 0 then
    E^.SetText('');

  E^.Properties.Text.Parts[0].Content := TopazUIFilterText(E, CocoaStr(NSControl(obj.object_).stringValue));
  if E^.Properties.Text.Parts[0].Content <> CocoaStr(NSControl(obj.object_).stringValue) then
    NSControl(obj.object_).setStringValue(UnicodeStringToNSString(E^.Properties.Text.Parts[0].Content));
  Ev := TTopazUIEvent.Create(uieInput, E);
  Ev.Text := E^.GetText;
  E^.Dispatch(@Ev);
  Ev := TTopazUIEvent.Create(uieChange, E);
  Ev.Text := E^.GetText;
  E^.Dispatch(@Ev);
end;

function TTopazCocoaActionTarget.control_textView_doCommandBySelector(control: NSControl;
  textView: NSTextView; commandSelector: SEL): ObjCBOOL;
var
  E: PTopazUIElement;
  Ev: TTopazUIEvent;
  Code: Integer;
begin
  Result := False;
  E := ElementPtr;

  if not Assigned(E) or (E^.Properties.Control <> ckTextbox) then
    exit;
  if commandSelector = objcselector('insertNewline:') then
    Code := 13
  else if commandSelector = objcselector('cancelOperation:') then
    Code := 27
  else
    exit;

  Ev := TTopazUIEvent.Create(uieKeyDown, E);
  Ev.KeyCode := Code;
  Ev.Text := UnicodeChar(Code);
  Result := E^.Dispatch(@Ev);
end;

procedure TTopazCocoaActionTarget.controlTextDidEndEditing(obj: NSNotification);
var
  E: PTopazUIElement;
begin
  E := ElementPtr;

  if Assigned(E) and (E^.Properties.Control = ckSpinEdit) then
    NativeUpdate(E);
  if Assigned(E) and Assigned(E^.Window) and (E^.Window^.FocusedElement = E) then
    E^.Window^.FocusElement(nil);
end;

procedure TTopazCocoaActionTarget.textDidBeginEditing(obj: NSNotification);
begin
  controlTextDidBeginEditing(obj);
end;

procedure TTopazCocoaActionTarget.textDidEndEditing(obj: NSNotification);
begin
  controlTextDidEndEditing(obj);
end;

procedure TTopazCocoaActionTarget.textDidChange(obj: NSNotification);
var
  E: PTopazUIElement;
  Ev: TTopazUIEvent;
  Part: TTopazUIElementText;
begin
  E := ElementPtr;
  if Updating or not Assigned(E) then
    exit;

  if Length(E^.Properties.Text.Parts) = 0 then begin
    Part.Init;
    E^.Properties.Text.AddText(Part);
  end;

  E^.Properties.Text.Parts[0].Content := TopazUIFilterText(E, CocoaStr(NSTextView(obj.object_).string_));
  if E^.Properties.Text.Parts[0].Content <> CocoaStr(NSTextView(obj.object_).string_) then
    NSTextView(obj.object_).setString(UnicodeStringToNSString(E^.Properties.Text.Parts[0].Content));
  Ev := TTopazUIEvent.Create(uieInput, E);
  Ev.Text := E^.GetText;
  E^.Dispatch(@Ev);
  Ev := TTopazUIEvent.Create(uieChange, E);
  Ev.Text := E^.GetText;
  E^.Dispatch(@Ev);
end;

{ TTopazCocoaImageCell }

procedure TTopazCocoaImageCell.drawWithFrame_inView(cellFrame: NSRect; controlView_: NSView);
var
  ImageRect: NSRect;
begin
  if ItemImage <> nil then begin
    ImageRect := NSMakeRect(cellFrame.origin.x + 2,
      cellFrame.origin.y + Math.Max(0, (cellFrame.size.height - 16) / 2),
      16, Math.Min(16, cellFrame.size.height));
    ItemImage.drawInRect_fromRect_operation_fraction_respectFlipped_hints(
      ImageRect, NSZeroRect, NSCompositeSourceOver, 1, True, nil);
    cellFrame.origin.x += 22;
    cellFrame.size.width := Math.Max(0, cellFrame.size.width - 22);
  end;

  inherited drawWithFrame_inView(cellFrame, controlView_);
end;

{ TTopazCocoaActionTarget }

procedure TTopazCocoaActionTarget.tableView_willDisplayCell_forTableColumn_row(
  tableView: NSTableView; cell: id; tableColumn: NSTableColumn; row: NSInteger);
var E: PTopazUIElement; R: NSInteger;
begin
  if not cell.isKindOfClass(TTopazCocoaImageCell) then
    exit;

  TTopazCocoaImageCell(cell).ItemImage := nil;
  E := ElementPtr;
  if (E = nil) or (row < 0) or (row >= NSInteger(DisplayRows.count)) then
    exit;

  R := NSNumber(DisplayRows.objectAtIndex(row)).integerValue;
  if (R >= 0) and (R < Length(E^.Properties.Model.Rows)) and
    (E^.Properties.Model.Rows[R].Image <> nil) then
    TTopazCocoaImageCell(cell).ItemImage := CocoaNSImage(E^.Properties.Model.Rows[R].Image.Handle);
end;

procedure TTopazCocoaActionTarget.outlineView_willDisplayCell_forTableColumn_item(
  outlineView: NSOutlineView; cell: id; tableColumn: NSTableColumn; item: id);
var E: PTopazUIElement; R: NSInteger;
begin
  if not cell.isKindOfClass(TTopazCocoaImageCell) then
    exit;

  TTopazCocoaImageCell(cell).ItemImage := nil;
  E := ElementPtr;
  if (E = nil) or (item = nil) then
    exit;

  R := NSNumber(item).integerValue;
  if (R >= 0) and (R < Length(E^.Properties.Model.Nodes)) and
    (E^.Properties.Model.Nodes[R].Image <> nil) then
    TTopazCocoaImageCell(cell).ItemImage := CocoaNSImage(E^.Properties.Model.Nodes[R].Image.Handle);
end;

function TTopazCocoaActionTarget.numberOfRowsInTableView(tableView: NSTableView): NSInteger;
begin
  if not Assigned(ElementPtr) then
    exit(0);

  if PTopazUIElement(ElementPtr)^.Properties.Control = ckListView then
    Result := DisplayRows.count
  else
    Result := Length(PTopazUIElement(ElementPtr)^.Properties.Items);
end;

function TTopazCocoaActionTarget.tableView_objectValueForTableColumn_row(
  tableView: NSTableView; tableColumn: NSTableColumn; row: NSInteger): id;
var
  E: PTopazUIElement;
  R, C: SizeInt;
begin
  E := ElementPtr;
  Result := nil;

  if Assigned(E) and (E^.Properties.Control = ckListView) then begin
    if (row < 0) or (row >= NSInteger(DisplayRows.count)) then
      exit;

    R := NSNumber(DisplayRows.objectAtIndex(row)).integerValue;
    if R < 0 then
      exit(UnicodeStringToNSString(E^.Properties.Model.Groups[-R - 1].Text));

    C := tableView.tableColumns.indexOfObject(tableColumn);
    if (C >= 0) and (C < Length(E^.Properties.Model.Rows[R].Cells)) then
      Result := UnicodeStringToNSString(E^.Properties.Model.Rows[R].Cells[C]);

    exit;
  end;

  if Assigned(E) and (row >= 0) and (row < Length(E^.Properties.Items)) then
    Result := UnicodeStringToNSString(E^.Properties.Items[row]);
end;

function TTopazCocoaActionTarget.tableView_shouldSelectRow(
  tableView: NSTableView; row: NSInteger): ObjCBOOL;
begin
  Result := Assigned(ElementPtr) and PTopazUIElement(ElementPtr)^.Properties.Enabled;
  if Result and (PTopazUIElement(ElementPtr)^.Properties.Control = ckListView) then
    Result := (row >= 0) and (row < NSInteger(DisplayRows.count)) and
      (NSNumber(DisplayRows.objectAtIndex(row)).integerValue >= 0);
end;

function TTopazCocoaActionTarget.tableView_isGroupRow(tableView: NSTableView;
  row: NSInteger): ObjCBOOL;
begin
  Result := Assigned(ElementPtr) and
    (PTopazUIElement(ElementPtr)^.Properties.Control = ckListView) and
    (row >= 0) and (row < NSInteger(DisplayRows.count)) and
    (NSNumber(DisplayRows.objectAtIndex(row)).integerValue < 0);
end;

procedure TTopazCocoaActionTarget.tableViewSelectionDidChange(obj: NSNotification);
var
  E: PTopazUIElement;
  Ev: TTopazUIEvent;
begin
  E := ElementPtr;
  if Updating or not Assigned(E) then
    exit;

  E^.Properties.SelectedIndex := NSTableView(obj.object_).selectedRow;
  if E^.Properties.Control = ckListView then
    if (E^.Properties.SelectedIndex >= 0) and
      (E^.Properties.SelectedIndex < NSInteger(DisplayRows.count)) then
        E^.Properties.SelectedIndex := NSNumber(DisplayRows.objectAtIndex(
          E^.Properties.SelectedIndex)).integerValue;

  if Assigned(E^.Window) then
    E^.Window^.FocusElement(E);

  Ev := TTopazUIEvent.Create(uieSelect, E);
  E^.Dispatch(@Ev);
  Ev := TTopazUIEvent.Create(uieChange, E);
  E^.Dispatch(@Ev);
end;

function TTopazCocoaActionTarget.outlineView_numberOfChildrenOfItem(
  outlineView: NSOutlineView; item: id): NSInteger;
var
  M: TTopazUIControlModel;
  ParentID: Int64;
  I: SizeInt;
begin
  Result := 0;
  if not Assigned(ElementPtr) then
    exit;

  M := PTopazUIElement(ElementPtr)^.Properties.Model;
  ParentID := 0;

  if item <> nil then
    ParentID := M.Nodes[NSNumber(item).integerValue].ID;

  for I := 0 to High(M.Nodes) do
    if M.Nodes[I].ParentID = ParentID then
      Inc(Result);
end;

function TTopazCocoaActionTarget.outlineView_child_ofItem(
  outlineView: NSOutlineView; index: NSInteger; item: id): id;
var
  M: TTopazUIControlModel;
  ParentID: Int64;
  I: SizeInt;
begin
  Result := nil;
  if not Assigned(ElementPtr) then
    exit;

  M := PTopazUIElement(ElementPtr)^.Properties.Model;
  ParentID := 0;

  if item <> nil then
    ParentID := M.Nodes[NSNumber(item).integerValue].ID;

  for I := 0 to High(M.Nodes) do
    if M.Nodes[I].ParentID = ParentID then begin
      if index = 0 then
        exit(NodeItems.objectAtIndex(I));
      Dec(index);
    end;
end;

function TTopazCocoaActionTarget.outlineView_isItemExpandable(
  outlineView: NSOutlineView; item: id): ObjCBOOL;
begin
  Result := outlineView_numberOfChildrenOfItem(outlineView, item) > 0;
end;

function TTopazCocoaActionTarget.outlineView_objectValueForTableColumn_byItem(
  outlineView: NSOutlineView; tableColumn: NSTableColumn; item: id): id;
begin
  Result := UnicodeStringToNSString(
    PTopazUIElement(ElementPtr)^.Properties.Model.Nodes[NSNumber(item).integerValue].Text);
end;

function TTopazCocoaActionTarget.outlineView_shouldSelectItem(
  outlineView: NSOutlineView; item: id): ObjCBOOL;
begin
  Result := Assigned(ElementPtr) and PTopazUIElement(ElementPtr)^.Properties.Enabled;
end;

procedure TTopazCocoaActionTarget.outlineViewSelectionDidChange(obj: NSNotification);
var
  E: PTopazUIElement;
  Ev: TTopazUIEvent;
  Outline: NSOutlineView;
begin
  if Updating or not Assigned(ElementPtr) then
    exit;
  E := ElementPtr;
  Outline := NSOutlineView(obj.object_);
  E^.Properties.SelectedIndex := -1;

  if Outline.selectedRow >= 0 then
    E^.Properties.SelectedIndex := NSNumber(Outline.itemAtRow(Outline.selectedRow)).integerValue;
  if Assigned(E^.Window) then
    E^.Window^.FocusElement(E);

  Ev := TTopazUIEvent.Create(uieSelect, E);
  E^.Dispatch(@Ev);
  Ev := TTopazUIEvent.Create(uieChange, E);
  E^.Dispatch(@Ev);
end;

procedure TTopazCocoaActionTarget.outlineViewItemDidExpand(obj: NSNotification);
begin
  if not Updating and Assigned(ElementPtr) then
    PTopazUIElement(ElementPtr)^.Properties.Model.Nodes[
      NSNumber(obj.userInfo.objectForKey(NSSTR('NSObject'))).integerValue].Expanded := True;
end;

procedure TTopazCocoaActionTarget.outlineViewItemDidCollapse(obj: NSNotification);
begin
  if not Updating and Assigned(ElementPtr) then
    PTopazUIElement(ElementPtr)^.Properties.Model.Nodes[
      NSNumber(obj.userInfo.objectForKey(NSSTR('NSObject'))).integerValue].Expanded := False;
end;

{$i topaz.ui.macos.scrollbars.inc}

procedure NativeCreate(AElement: PTopazUIElement);
var
  Parent: NSView;
  View: NSView;
  ChildView, Below: NSView;
  Cur: PTopazUIElement;
  I: NSUInteger;
  Target: TTopazCocoaActionTarget;
  Frame: NSRect;
  Scroll: NSScrollView;
  Editor: NSTextView;
  Table: NSTableView;
  Column: NSTableColumn;
  Outline: NSOutlineView;
begin
  if not Assigned(AElement^.Window) or not AElement^.Window^.Base.Initialized or
    (AElement^.Base.Handle <> 0) then
      exit;

  Parent := NSWindow(AElement^.Window^.Base.Handle).contentView;
  Frame := NSMakeRect(0, 0, 80, 24);

  Target := TTopazCocoaActionTarget.alloc.init;
  Target.ElementPtr := AElement;
  Target.Updating := False;
  Target.Multiline := AElement^.Properties.Multiline;
  Target.Password := AElement^.Properties.Password;
  Target.NativeBorder := True;
  Target.ListItems := nil;
  View := nil;

  case AElement^.Properties.Control of
    ckButton, ckCheckbox, ckRadio: begin
      View := TTopazCocoaButtonView.alloc.initWithFrame(Frame);
      TTopazCocoaButtonView(View).ElementPtr := AElement;

      case AElement^.Properties.Control of
        ckCheckbox:
          NSButton(View).setButtonType(3);
        ckRadio:
          NSButton(View).setButtonType(4);
      else
        NSButton(View).setButtonType(7);
        NSButton(View).setBezelStyle(1);
      end;

      NSControl(View).setTarget(Target);
      NSControl(View).setAction(objcselector('activated:'));
    end;
    ckTextbox: begin
      if AElement^.Properties.Multiline then begin
        if AElement^.Properties.Password then begin
          Target.release;
          raise EInvalidOperation.Create(
              TopazMessage(tmMultilinePasswordTextBoxesAreNotSupported));
        end;
        Scroll := TTopazCocoaScrollView.alloc.initWithFrame(Frame);
        Scroll.setHasVerticalScroller(True);
        Scroll.setAutohidesScrollers(True);
        Scroll.setBorderType(NSBezelBorder);
        Editor := NSTextView.alloc.initWithFrame(Scroll.contentView.bounds);
        Editor.setRichText(False);
        Editor.setVerticallyResizable(True);
        Editor.setHorizontallyResizable(False);
        Editor.setAutoresizingMask(NSViewWidthSizable);
        Editor.setMaxSize(NSMakeSize(COCOA_TEXT_UNLIMITED, COCOA_TEXT_UNLIMITED));
        Editor.textContainer.setContainerSize(NSMakeSize(Scroll.contentSize.width, COCOA_TEXT_UNLIMITED));
        Editor.textContainer.setWidthTracksTextView(True);
        Editor.setDelegate(NSTextViewDelegateProtocol(Target));
        Scroll.setDocumentView(Editor);
        Editor.release;
        View := Scroll;
      end else if AElement^.Properties.Password then begin
        View := TTopazCocoaSecureTextView.alloc.initWithFrame(Frame);
        TTopazCocoaSecureTextView(View).ElementPtr := AElement;
      end else begin
        View := TTopazCocoaTextView.alloc.initWithFrame(Frame);
        TTopazCocoaTextView(View).ElementPtr := AElement;
      end;

      if not AElement^.Properties.Multiline then
        NSTextField(View).setDelegate(NSTextFieldDelegateProtocol(Target));
    end;
    ckListBox: begin
      Scroll := TTopazCocoaScrollView.alloc.initWithFrame(Frame);
      Scroll.setHasVerticalScroller(True);
      Scroll.setAutohidesScrollers(True);
      Scroll.setBorderType(NSBezelBorder);
      Table := NSTableView.alloc.initWithFrame(Scroll.contentView.bounds);
      Table.setHeaderView(nil);
      Table.setAllowsMultipleSelection(False);
      Table.setAllowsEmptySelection(True);
      Column := NSTableColumn.alloc.initWithIdentifier(UnicodeStringToNSString('item'));
      Column.setEditable(False);
      Column.setWidth(Scroll.contentSize.width);
      Table.addTableColumn(Column);
      Column.release;
      Table.setColumnAutoresizingStyle(NSTableViewLastColumnOnlyAutoresizingStyle);
      Table.setDataSource(NSTableViewDataSourceProtocol(Target));
      Table.setDelegate(NSTableViewDelegateProtocol(Target));
      Scroll.setDocumentView(Table);
      Table.release;
      View := Scroll;
    end;
    ckListView, ckTreeView: begin
      Scroll := TTopazCocoaScrollView.alloc.initWithFrame(Frame);
      Scroll.setHasVerticalScroller(True);
      Scroll.setHasHorizontalScroller(True);
      Scroll.setAutohidesScrollers(True);
      Scroll.setBorderType(NSBezelBorder);
      if AElement^.Properties.Control = ckTreeView then begin
        Outline := NSOutlineView.alloc.initWithFrame(Scroll.contentView.bounds);
        Column := NSTableColumn.alloc.initWithIdentifier(NSSTR('node'));
        Column.setEditable(False);
        Column.setDataCell(TTopazCocoaImageCell.alloc.initTextCell(NSSTR('')).autorelease);
        Outline.addTableColumn(Column);
        Outline.setOutlineTableColumn(Column);
        Column.release;
        Outline.setHeaderView(nil);
        Outline.setDataSource(NSOutlineViewDataSourceProtocol(Target));
        Outline.setDelegate(NSOutlineViewDelegateProtocol(Target));
        Table := Outline;
        Target.NodeItems := NSMutableArray.alloc.init;
      end else begin
        Target.DisplayRows := NSMutableArray.alloc.init;
        Table := NSTableView.alloc.initWithFrame(Scroll.contentView.bounds);
        Table.setDataSource(NSTableViewDataSourceProtocol(Target));
        Table.setDelegate(NSTableViewDelegateProtocol(Target));
      end;
      Table.setAllowsMultipleSelection(False);
      Table.setAllowsEmptySelection(True);
      Scroll.setDocumentView(Table);
      Table.release;
      View := Scroll;
    end;
    ckSpinEdit: begin
      View := NSView.alloc.initWithFrame(Frame);
      Target.SpinField := NSTextField.alloc.initWithFrame(Frame);
      Target.SpinField.setDelegate(NSTextFieldDelegateProtocol(Target));
      View.addSubview(Target.SpinField);
      Target.SpinField.release;
      Target.Stepper := NSStepper.alloc.initWithFrame(Frame);
      Target.Stepper.setValueWraps(False);
      Target.Stepper.setTarget(Target);
      Target.Stepper.setAction(objcselector('activated:'));
      View.addSubview(Target.Stepper);
      Target.Stepper.release;
    end;
    ckStatusBar:
      View := NSView.alloc.initWithFrame(Frame);
    ckCombobox: begin
      View := TTopazCocoaPopUpView.alloc.initWithFrame_pullsDown(Frame, False);
      TTopazCocoaPopUpView(View).ElementPtr := AElement;
      NSControl(View).setTarget(Target);
      NSControl(View).setAction(objcselector('activated:'));
    end;
    ckSwitch: begin
      View := TTopazCocoaSwitchView.alloc.initWithFrame(Frame);
      TTopazCocoaSwitchView(View).ElementPtr := AElement;
      NSControl(View).setTarget(Target);
      NSControl(View).setAction(objcselector('activated:'));
    end;
    ckSlider: begin
      View := TTopazCocoaSliderView.alloc.initWithFrame(Frame);
      TTopazCocoaSliderView(View).ElementPtr := AElement;
      NSControl(View).setTarget(Target);
      NSControl(View).setAction(objcselector('activated:'));
    end;
    ckTabView: begin
      View := TTopazCocoaTabView.alloc.initWithFrame(Frame);
      TTopazCocoaTabView(View).ElementPtr := AElement;
      NSTabView(View).setTabViewType(NSTopTabsBezelBorder);
      NSTabView(View).setDelegate(NSTabViewDelegateProtocol(Target));
    end;
    ckProgress: begin
      View := TTopazCocoaProgressView.alloc.initWithFrame(Frame);
      TTopazCocoaProgressView(View).ElementPtr := AElement;
      NSProgressIndicator(View).setIndeterminate(False);
    end;
  end;

  if not Assigned(View) then begin
    Target.release;
    exit;
  end;

  Target.ClipView := TTopazCocoaClipView.alloc.initWithFrame(Frame);
  TTopazCocoaClipView(Target.ClipView).ElementPtr := AElement;
  Target.ClipView.setDrawsBackground(False);
  Target.ClipView.setCopiesOnScroll(False);
  Target.ClipView.addSubview(View);
  Below := nil;

  if (AElement^.Properties.Control = ckTabView) and (Parent.subviews.count > 0) then
    for I := 0 to Parent.subviews.count - 1 do begin
      ChildView := NSView(Parent.subviews.objectAtIndex(I));
      if not ChildView.isKindOfClass(TTopazCocoaClipView) then 
        continue;
      Cur := TTopazCocoaClipView(ChildView).ElementPtr;
      
      while Assigned(Cur) and (Cur^.ParentType = eptElement) do begin
        Cur := Cur^.ParentElement;
        if Cur = AElement then begin
          Below := ChildView;
          break;
        end;
      end;
      if Assigned(Below) then
        break;
    end;
  if Assigned(Below) then
    Parent.addSubview_positioned_relativeTo(Target.ClipView, NSWindowBelow, Below)
  else
    Parent.addSubview(Target.ClipView);

  AElement^.Base.Handle := TTopazUIHandle(View);
  AElement^.Base.Metadata := Target;
  NativeUpdate(AElement);
end;

procedure NativeDestroy(AElement: PTopazUIElement);
begin
  if Assigned(AElement^.Base.Metadata) then
    TTopazCocoaActionTarget(AElement^.Base.Metadata).ClipView.removeFromSuperview;
  if AElement^.Base.Handle <> 0 then begin
    if NSView(AElement^.Base.Handle).isKindOfClass(TTopazCocoaPopUpView) then begin
      TTopazCocoaPopUpView(AElement^.Base.Handle).closeScrollPopover;
      TTopazCocoaPopUpView(AElement^.Base.Handle).ElementPtr := nil;
    end;
    if NSView(AElement^.Base.Handle).isKindOfClass(TTopazCocoaScrollView) then
      TTopazCocoaScrollView(AElement^.Base.Handle).stopScrollbars;
    NSView(AElement^.Base.Handle).removeFromSuperview;
    NSView(AElement^.Base.Handle).release;
    AElement^.Base.Handle := 0;
  end;

  if Assigned(AElement^.Base.Metadata) then begin
    TTopazCocoaActionTarget(AElement^.Base.Metadata).ClipView.release;
    TTopazCocoaActionTarget(AElement^.Base.Metadata).ElementPtr := nil;
    if Assigned(TTopazCocoaActionTarget(AElement^.Base.Metadata).ListItems) then
      TTopazCocoaActionTarget(AElement^.Base.Metadata).ListItems.release;
    if Assigned(TTopazCocoaActionTarget(AElement^.Base.Metadata).NodeItems) then
      TTopazCocoaActionTarget(AElement^.Base.Metadata).NodeItems.release;
    if Assigned(TTopazCocoaActionTarget(AElement^.Base.Metadata).DisplayRows) then
      TTopazCocoaActionTarget(AElement^.Base.Metadata).DisplayRows.release;
    TTopazCocoaActionTarget(AElement^.Base.Metadata).release;
    AElement^.Base.Metadata := nil;
  end;
end;

procedure CocoaUpdateModel(E: PTopazUIElement; Target: TTopazCocoaActionTarget; View: NSView);
var
  M: TTopazUIControlModel;
  Table: NSTableView;
  Outline: NSOutlineView;
  Column: NSTableColumn;
  LabelView: NSTextField;
  I, J, X: SizeInt;
begin
  M := E^.Properties.Model;
  if (M = nil) or (M.Revision = Target.ModelRevision) then
    exit;

  case E^.Properties.Control of
    ckListView: begin
      Table := NSTableView(NSScrollView(View).documentView);
      
      while Table.tableColumns.count > 0 do
        Table.removeTableColumn(NSTableColumn(Table.tableColumns.objectAtIndex(0)));
      
      for I := 0 to High(M.Columns) do begin
        Column := NSTableColumn.alloc.initWithIdentifier(
          UnicodeStringToNSString(IntToStr(M.Columns[I].ID)));
        Column.setEditable(False);
        Column.headerCell.setStringValue(UnicodeStringToNSString(M.Columns[I].Text));
        
        if I = 0 then
          Column.setDataCell(TTopazCocoaImageCell.alloc.initTextCell(NSSTR('')).autorelease);
        
        Column.setWidth(M.Columns[I].Width);
        NSCell(Column.dataCell).setFont(NSFont.systemFontOfSize(0));
        Table.addTableColumn(Column);
        Column.release;
      end;

      Target.DisplayRows.removeAllObjects;

      for I := -1 to High(M.Groups) do begin
        if I >= 0 then 
          Target.DisplayRows.addObject(NSNumber.numberWithInteger(-I - 1));

        for J := 0 to High(M.Rows) do
          if ((I = -1) and (M.Rows[J].GroupID = 0)) or
            ((I >= 0) and (M.Rows[J].GroupID = M.Groups[I].ID)) then begin
            Target.DisplayRows.addObject(NSNumber.numberWithInteger(J));
          end;
      end;

      Table.reloadData;
    end;
    ckTreeView: begin
      Outline := NSOutlineView(NSScrollView(View).documentView);
      Target.NodeItems.removeAllObjects;

      for I := 0 to High(M.Nodes) do
        Target.NodeItems.addObject(NSNumber.numberWithInteger(I));
      
      Outline.reloadData;
      
      for I := 0 to High(M.Nodes) do
        if M.Nodes[I].Expanded then
          Outline.expandItem(Target.NodeItems.objectAtIndex(I));
    end;
    ckStatusBar: begin
      while View.subviews.count > 0 do
        NSView(View.subviews.objectAtIndex(0)).removeFromSuperview;
        
      X := 0;
      for I := 0 to High(M.Columns) do begin
        LabelView := NSTextField.alloc.initWithFrame(
          NSMakeRect(X, 0, M.Columns[I].Width, View.bounds.size.height));
        LabelView.setEditable(False);
        LabelView.setSelectable(False);
        LabelView.setBezeled(True);
        LabelView.setAutoresizingMask(NSViewHeightSizable);
        LabelView.setFont(NSFont.systemFontOfSize(0));
        LabelView.setStringValue(UnicodeStringToNSString(M.Columns[I].Text));
        View.addSubview(LabelView);
        LabelView.release;
        Inc(X, M.Columns[I].Width);
      end;
    end;
  end;
  Target.ModelRevision := M.Revision;
end;

function CocoaNativeClipBounds(AElement: PTopazUIElement;
  const ABounds: TTopazUIRect): TTopazUIRect;
var
  Cur: PTopazUIElement;
  Bounds, Track, Thumb: TTopazUIRect;
  Content: NSRect;
  Tab: NSView;

  procedure IntersectBounds(const AClip: TTopazUIRect);
  begin
    Result.Left := Math.Max(Result.Left, AClip.Left);
    Result.Top := Math.Max(Result.Top, AClip.Top);
    Result.Right := Math.Max(Result.Left, Math.Min(Result.Right, AClip.Right));
    Result.Bottom := Math.Max(Result.Top, Math.Min(Result.Bottom, AClip.Bottom));
  end;

begin
  Result := ABounds;
  IntersectBounds(WindowClientRect(AElement^.Window));
  Cur := AElement;
  while Cur^.ParentType = eptElement do begin
    Cur := Cur^.ParentElement;
    if (Cur^.Properties.Style.Overflow = ovVisible) and
      (Cur^.Properties.Control <> ckTabView) then
      continue;
    Bounds := Cur^.AbsoluteBounds;
    if (Cur^.Properties.Control = ckTabView) and (Cur^.Base.Handle <> 0) then begin
      Tab := NSView(Cur^.Base.Handle);
      Content := NSTabView(Tab).contentRect;
      Bounds.Left += Content.origin.x;
      if Tab.isFlipped then
        Bounds.Top += Content.origin.y
      else
        Bounds.Top += Tab.bounds.size.height - NSMaxY(Content);
      Bounds.Right := Bounds.Left + Content.size.width;
      Bounds.Bottom := Bounds.Top + Content.size.height;
    end;
    if (Cur^.Properties.Control = ckGroupBox) and (ElemText(Cur) <> '') then
      Bounds.Top := Math.Min(Bounds.Bottom, Bounds.Top + InsetTop(Cur));
    if ElementScrollBar(Cur, True, Track, Thumb) then
      Bounds.Right := Math.Max(Bounds.Left, Bounds.Right - 12);
    if ElementScrollBar(Cur, False, Track, Thumb) then
      Bounds.Bottom := Math.Max(Bounds.Top, Bounds.Bottom - 12);
    IntersectBounds(Bounds);
  end;
end;

procedure CocoaApplyColorScheme(AElement: PTopazUIElement; AView: NSView);
var
  Current: PTopazUIElement;
  Scheme: ShortInt;
begin
  Current := AElement;
  Scheme := 0;
  while Assigned(Current) do begin
    Scheme := Current^.Properties.ColorScheme;
    if (Scheme <> 0) or (Current^.ParentType <> eptElement) then
      break;
    Current := Current^.ParentElement;
  end;

  case Scheme of
    1: AView.setAppearance(NSAppearance.appearanceNamed(NSSTR('NSAppearanceNameAqua')));
    2: AView.setAppearance(NSAppearance.appearanceNamed(NSSTR('NSAppearanceNameDarkAqua')));
  else
    AView.setAppearance(nil);
  end;
end;

function CocoaTextAlignment(const AValue: UnicodeString; ADefault: Integer): Integer;
begin
  Result := ADefault;
  if AValue = 'left' then
    Result := 0
  else if AValue = 'center' then
    Result := {$ifdef CPUAARCH64}1{$else}2{$endif}
  else if AValue = 'right' then
    Result := {$ifdef CPUAARCH64}2{$else}1{$endif};
end;

procedure CocoaApplyOptions(AElement: PTopazUIElement; ATarget: TTopazCocoaActionTarget;
  AView: NSView);
var
  Font: NSFont;
  Table: NSTableView;
  I: SizeInt;
  Format: TFormatSettings;
begin
  with AElement^.Properties do begin
    if not Options.Active then
      exit;
    if Options.Hint = '' then
      AView.setToolTip(nil)
    else
      AView.setToolTip(UnicodeStringToNSString(Options.Hint));
    Font := nil;
    if Length(Text.Parts) > 0 then
      Font := CocoaFont(Text.Parts[0].Font);
    case Control of
      ckButton, ckCheckbox, ckRadio: begin
        if Assigned(Font) then
          NSControl(AView).setFont(Font);
        NSControl(AView).setAlignment(CocoaTextAlignment(Options.TextAlign,
          {$ifdef CPUAARCH64}IfThen(Control = ckButton, 1, 0){$else}IfThen(Control = ckButton, 2, 0){$endif}));
        if Control = ckButton then begin
          if Image <> nil then begin
            if Options.ImagePosition = 'right' then
              NSButton(AView).setImagePosition(NSImageRight)
            else if Options.ImagePosition = 'top' then
              NSButton(AView).setImagePosition(NSImageAbove)
            else if Options.ImagePosition = 'bottom' then
              NSButton(AView).setImagePosition(NSImageBelow)
            else
              NSButton(AView).setImagePosition(NSImageLeft);
            if Options.IconOnly then
              NSButton(AView).setImagePosition(NSImageOnly);
          end;
        end else begin
          if Options.TextOnLeft then
            NSButton(AView).setImagePosition(NSImageRight)
          else
            NSButton(AView).setImagePosition(NSImageLeft);
          if Control = ckCheckbox then begin
            NSButton(AView).setAllowsMixedState(Options.Indeterminate);
            if Options.Indeterminate then
              NSButton(AView).setState(NSMixedState)
            else if Checked then
              NSButton(AView).setState(NSOnState)
            else
              NSButton(AView).setState(NSOffState);
          end;
        end;
      end;
      ckTextbox:
        if Multiline then begin
          NSTextView(NSScrollView(AView).documentView).setEditable(Enabled and not Options.ReadOnly);
          NSTextView(NSScrollView(AView).documentView).setAlignment(
            CocoaTextAlignment(Options.TextAlign, 0));
        end else begin
          if Assigned(Font) then
            NSTextField(AView).setFont(Font);
          NSTextField(AView).setEditable(not Options.ReadOnly);
          NSTextField(AView).setSelectable(Enabled);
          NSTextField(AView).setAlignment(CocoaTextAlignment(Options.TextAlign, 0));
        end;
      ckCombobox:
        if Assigned(Font) then
          NSControl(AView).setFont(Font);
      ckSpinEdit: begin
        if Assigned(Font) then
          ATarget.SpinField.setFont(Font);
        ATarget.SpinField.setEditable(not Options.ReadOnly);
        ATarget.SpinField.setAlignment(CocoaTextAlignment(Options.TextAlign, 0));
        ATarget.Stepper.setEnabled(Enabled and not Options.ReadOnly);
        ATarget.Stepper.setValueWraps(Options.WrapValue);
        if Options.Decimals >= 0 then begin
          Format := DefaultFormatSettings;
          Format.DecimalSeparator := '.';
          ATarget.SpinField.setStringValue(UnicodeStringToNSString(
            UnicodeString(FloatToStrF(Value, ffFixed, 15, Math.Min(10, Options.Decimals), Format))));
        end;
      end;
      ckSlider: begin
        NSSlider(AView).setValue_forKey(NSNumber.numberWithBool(Options.Vertical), NSSTR('vertical'));
        if Options.TickCount >= 2 then begin
          NSSlider(AView).setNumberOfTickMarks(Options.TickCount);
          NSSlider(AView).setAllowsTickMarkValuesOnly(Options.SnapToTicks);
        end else begin
          NSSlider(AView).setNumberOfTickMarks(0);
          NSSlider(AView).setAllowsTickMarkValuesOnly(False);
        end;
        NSSlider(AView).setDoubleValue(TopazUISliderFlip(AElement, Value, Options.Inverted));
      end;
      ckProgress: begin
        NSProgressIndicator(AView).setIndeterminate(Options.Indeterminate);
        if Options.Indeterminate then
          NSProgressIndicator(AView).startAnimation(nil)
        else
          NSProgressIndicator(AView).stopAnimation(nil);
      end;
      ckTabView:
        if Assigned(Font) then
          NSTabView(AView).setFont(Font);
      ckStatusBar:
        for I := 0 to SizeInt(AView.subviews.count) - 1 do begin
          if Assigned(Font) then
            NSTextField(AView.subviews.objectAtIndex(I)).setFont(Font);
          NSTextField(AView.subviews.objectAtIndex(I)).setAlignment(
            CocoaTextAlignment(Options.TextAlign, 0));
          if Options.Hint = '' then
            NSView(AView.subviews.objectAtIndex(I)).setToolTip(nil)
          else
            NSView(AView.subviews.objectAtIndex(I)).setToolTip(UnicodeStringToNSString(Options.Hint));
        end;
      ckListBox, ckListView, ckTreeView: begin
        Table := NSTableView(NSScrollView(AView).documentView);
        if Options.ShowGrid and (Control = ckListView) then
          Table.setGridStyleMask(NSTableViewSolidVerticalGridLineMask or
            NSTableViewSolidHorizontalGridLineMask)
        else
          Table.setGridStyleMask(NSTableViewGridNone);
        if (Control <> ckListView) and (Options.RowHeight > 0) then
          Table.setRowHeight(Options.RowHeight);
        if Control = ckListView then
          if Options.HideHeader then
            Table.setHeaderView(nil)
          else if Table.headerView = nil then
            Table.setHeaderView(NSTableHeaderView.alloc.init.autorelease);
        if Assigned(Font) then
          for I := 0 to SizeInt(Table.tableColumns.count) - 1 do
            NSCell(NSTableColumn(Table.tableColumns.objectAtIndex(I)).dataCell).setFont(Font);
        Table.setNeedsDisplay_(True);
      end;
    end;
  end;
end;

procedure NativeUpdate(AElement: PTopazUIElement);
var
  View: NSView;
  Abs, Clip: TTopazUIRect;
  H: Double;
  SwitchSize: NSSize;
  I: SizeInt;
  Cur: UnicodeString;
  Item: NSTabViewItem;
  Page: NSView;
  Target: TTopazCocoaActionTarget;
  Editor: NSTextView;
  Table: NSTableView;
  HadFocus, ItemsChanged: Boolean;
  Outline: NSOutlineView;
  Row: NSInteger;
  ComboItem: TTopazCocoaComboItemView;
  MenuItem: NSMenuItem;
begin
  if (AElement^.Base.Handle = 0) or not Assigned(AElement^.Window) or
    not AElement^.Window^.Base.Initialized then
      exit;

  View := NSView(AElement^.Base.Handle);
  Target := TTopazCocoaActionTarget(AElement^.Base.Metadata);
  CocoaApplyColorScheme(AElement, Target.ClipView);
  if (AElement^.Properties.Control = ckTextbox) and
    ((Target.Multiline <> AElement^.Properties.Multiline) or
     (Target.Password <> AElement^.Properties.Password)) then begin
    if AElement^.Properties.Multiline and AElement^.Properties.Password then
      raise EInvalidOperation.Create(
          TopazMessage(tmMultilinePasswordTextBoxesAreNotSupported));

    HadFocus := AElement^.Window^.FocusedElement = AElement;
    NativeDestroy(AElement);
    NativeCreate(AElement);

    if HadFocus then
      NativeFocus(AElement);
    exit;
  end;

  Abs := AElement^.AbsoluteBounds;
  H := NSWindow(AElement^.Window^.Base.Handle).contentView.bounds.size.height;

  if AElement^.Properties.Control = ckSwitch then begin
    SwitchSize := NSSwitch(View).intrinsicContentSize;
    Abs := TTopazUIRect.Bounds(Abs.Left,
      Abs.Top + (AElement^.Base.Box.Height - SwitchSize.height) / 2,
      SwitchSize.width, SwitchSize.height);
  end;
  Clip := CocoaNativeClipBounds(AElement, Abs.Inflate(6, 6));
  Target.ClipView.setFrame(NSMakeRect(Clip.Left, H - Clip.Bottom, Clip.Width, Clip.Height));
  View.setFrame(NSMakeRect(Abs.Left - Clip.Left, Clip.Bottom - Abs.Bottom,
    Abs.Width, Abs.Height));
  Target.ClipView.setHidden(not CocoaElementVisible(AElement) or
    (Clip.Width <= 0) or (Clip.Height <= 0));

  Target.Updating := True;
  try
  if Target.NativeBorder <> AElement^.Properties.NativeBorder then
  with AElement^.Properties do
    case Control of
      ckListBox, ckListView, ckTreeView:
        if NativeBorder then
          NSScrollView(View).setBorderType(NSBezelBorder)
        else
          NSScrollView(View).setBorderType(NSNoBorder);
      ckTextbox:
        if Multiline then begin
          if NativeBorder then
            NSScrollView(View).setBorderType(NSBezelBorder)
          else
            NSScrollView(View).setBorderType(NSNoBorder);
        end else begin
          NSTextField(View).setBezeled(NativeBorder);
          if not NativeBorder then
            NSTextField(View).setBordered(False);
        end;
      ckSpinEdit: begin
        Target.SpinField.setBezeled(NativeBorder);
        if not NativeBorder then
          Target.SpinField.setBordered(False);
      end;
      ckButton: NSButton(View).setBordered(NativeBorder);
      ckCombobox: NSPopUpButton(View).setBordered(NativeBorder);
    end;

  Target.NativeBorder := AElement^.Properties.NativeBorder;
  if View.isKindOfClass(TTopazCocoaScrollView) then
    CocoaStyleScrollbars(TTopazCocoaScrollView(View), AElement);
  CocoaUpdateModel(AElement, Target, View);
  with AElement^.Properties do
    case Control of
      ckListView, ckTreeView: begin
        Table := NSTableView(NSScrollView(View).documentView);
        for I := 0 to SizeInt(Table.tableColumns.count) - 1 do
          NSCell(NSTableColumn(Table.tableColumns.objectAtIndex(I)).dataCell).setEnabled(Enabled);
        Row := -1;
        if Control = ckTreeView then begin
          Outline := NSOutlineView(Table);
          if (SelectedIndex >= 0) and (SelectedIndex < Length(Model.Nodes)) then
            Row := Outline.rowForItem(Target.NodeItems.objectAtIndex(SelectedIndex));
        end else
          for I := 0 to SizeInt(Target.DisplayRows.count) - 1 do
            if (NSNumber(Target.DisplayRows.objectAtIndex(I)).integerValue >= 0) and
              (NSNumber(Target.DisplayRows.objectAtIndex(I)).integerValue = SelectedIndex) then
              Row := I;
        if Row <> Table.selectedRow then
          if Row >= 0 then
            Table.selectRowIndexes_byExtendingSelection(NSIndexSet.indexSetWithIndex(Row), False)
          else
            Table.deselectAll(nil);
      end;
      ckSpinEdit: begin
        if IsNan(Value) or IsInfinite(Value) or IsNan(Min) or IsInfinite(Min) or
          IsNan(Max) or IsInfinite(Max) or (Min > Max) then
            raise EArgumentException.Create(TopazMessage(tmInvalidSpinEditRangeOrValue));
        Value := Math.Max(Min, Math.Min(Max, Value));
        Target.SpinField.setFrame(NSMakeRect(0, 0,
          Math.Max(0, View.bounds.size.width - 22), View.bounds.size.height));
        Target.Stepper.setFrame(NSMakeRect(Math.Max(0, View.bounds.size.width - 20),
          0, 20, View.bounds.size.height));
        Target.Stepper.setMinValue(Min);
        Target.Stepper.setMaxValue(Max);
        Target.Stepper.setIncrement(Step);
        Target.Stepper.setDoubleValue(Value);
        Target.SpinField.setDoubleValue(Value);
        Target.SpinField.setFont(NSFont.systemFontOfSize(0));
        Target.SpinField.setEnabled(Enabled);
        Target.Stepper.setEnabled(Enabled);
      end;
      ckListBox: begin
        Table := NSTableView(NSScrollView(View).documentView);
        NSCell(NSTableColumn(Table.tableColumns.objectAtIndex(0)).dataCell).setEnabled(Enabled);
        if Length(Text.Parts) > 0 then
          NSCell(NSTableColumn(Table.tableColumns.objectAtIndex(0)).dataCell).setFont(
            CocoaFont(Text.Parts[0].Font))
        else
          NSCell(NSTableColumn(Table.tableColumns.objectAtIndex(0)).dataCell).setFont(
            NSFont.systemFontOfSize(0));
        ItemsChanged := not Assigned(Target.ListItems);
        if not ItemsChanged then begin
          ItemsChanged := Target.ListItems.count <> NSUInteger(Length(Items));
          if not ItemsChanged then
            for I := 0 to High(Items) do
              if CocoaStr(NSString(Target.ListItems.objectAtIndex(I))) <> Items[I] then begin
                ItemsChanged := True;
                break;
              end;
        end;
        if ItemsChanged then begin
          if not Assigned(Target.ListItems) then
            Target.ListItems := NSMutableArray.alloc.init;
          Target.ListItems.removeAllObjects;
          for I := 0 to High(Items) do
            Target.ListItems.addObject(UnicodeStringToNSString(Items[I]));
          Table.reloadData;
        end;
        if Table.selectedRow <> SelectedIndex then
          if (SelectedIndex >= 0) and (SelectedIndex < Length(Items)) then
            Table.selectRowIndexes_byExtendingSelection(
              NSIndexSet.indexSetWithIndex(SelectedIndex), False)
          else
            Table.deselectAll(nil);
      end;
      ckButton, ckCheckbox, ckRadio: begin
        NSButton(View).setTitle(UnicodeStringToNSString(AElement^.GetText));
        NSControl(View).setEnabled(Enabled);
        if Control = ckButton then begin
          NSButton(View).setImage(CocoaNSImage(Image));
          if Image <> nil then
            NSButton(View).setImagePosition(NSImageLeft)
          else
            NSButton(View).setImagePosition(NSNoImage);
        end;

        if Control <> ckButton then begin
          if Checked then
            NSButton(View).setState(NSOnState)
          else
            NSButton(View).setState(NSOffState);
        end;
      end;
      ckTextbox: begin
        if Multiline then begin
          Editor := NSTextView(NSScrollView(View).documentView);
          if CocoaStr(Editor.string_) <> AElement^.GetText then
            Editor.setString(UnicodeStringToNSString(AElement^.GetText));
          Editor.setEditable(Enabled);
          Editor.setSelectable(Enabled);
          if (Style.Shape.Fill.Kind = bkSolid) and ((Style.Shape.Fill.Color and $FF) <> 0) then begin
            Editor.setDrawsBackground(True);
            Editor.setBackgroundColor(CocoaColorOf(Style.Shape.Fill.Color));
          end;
          if Length(Text.Parts) > 0 then
            Editor.setTextColor(CocoaColorOf(Text.Parts[0].Color));
          if Length(Text.Parts) > 0 then
            Editor.setFont(CocoaFont(Text.Parts[0].Font))
          else
            Editor.setFont(NSFont.systemFontOfSize(0));
        end else begin
          Cur := CocoaStr(NSControl(View).stringValue);

          if Cur <> AElement^.GetText then
            NSControl(View).setStringValue(UnicodeStringToNSString(AElement^.GetText));

          NSControl(View).setEnabled(Enabled);
          NSTextField(View).setPlaceholderString(UnicodeStringToNSString(Placeholder));
          if (Style.Shape.Fill.Kind = bkSolid) and ((Style.Shape.Fill.Color and $FF) <> 0) then begin
            NSTextField(View).setDrawsBackground(True);
            NSTextField(View).setBackgroundColor(CocoaColorOf(Style.Shape.Fill.Color));
          end;
          if Length(Text.Parts) > 0 then
            NSTextField(View).setTextColor(CocoaColorOf(Text.Parts[0].Color));
        end;
      end;
      ckCombobox: begin
        ItemsChanged := not Assigned(Target.ListItems);
        if not ItemsChanged then begin
          ItemsChanged := Target.ListItems.count <> NSUInteger(Length(Items));
          if not ItemsChanged then
            for I := 0 to High(Items) do
              if CocoaStr(NSString(Target.ListItems.objectAtIndex(I))) <> Items[I] then begin
                ItemsChanged := True;
                break;
              end;
        end;
        if ItemsChanged then begin
          if Target.ListItems = nil then
            Target.ListItems := NSMutableArray.alloc.init;
          Target.ListItems.removeAllObjects;
          NSPopUpButton(View).removeAllItems;
          for I := 0 to High(Items) do begin
            Target.ListItems.addObject(UnicodeStringToNSString(Items[I]));
            NSPopUpButton(View).addItemWithTitle(UnicodeStringToNSString(Items[I]));
          end;
        end;
        for I := 0 to High(Items) do begin
          MenuItem := NSPopUpButton(View).itemAtIndex(I);
          if OwnerDraw and (MenuItem.view = nil) then begin
            ComboItem := TTopazCocoaComboItemView.alloc.initWithFrame(
              NSMakeRect(0, 0, Math.Max(80, View.bounds.size.width), 24));
            ComboItem.ElementPtr := AElement;
            ComboItem.ItemIndex := I;
            ComboItem.addTrackingRect_owner_userData_assumeInside(
              ComboItem.bounds, ComboItem, nil, False);
            MenuItem.setView(ComboItem);
            ComboItem.release;
          end else if not OwnerDraw and (MenuItem.view <> nil) then
            MenuItem.setView(nil);
        end;

        if (SelectedIndex >= 0) and (SelectedIndex <= High(Items)) then
          NSPopUpButton(View).selectItemAtIndex(SelectedIndex);

        NSControl(View).setEnabled(Enabled);
        if (TTopazCocoaPopUpView(View).PopupScroll <> nil) and
          TTopazCocoaPopUpView(View).isDropdownShown then begin
          CocoaStyleScrollbars(TTopazCocoaScrollView(
            TTopazCocoaPopUpView(View).PopupScroll), AElement);
          if ItemsChanged then
            NSTableView(TTopazCocoaPopUpView(View).PopupScroll.documentView).reloadData;
        end;
      end;
      ckSwitch: begin
        if Checked then
          NSSwitch(View).setState(NSOnState)
        else
          NSSwitch(View).setState(NSOffState);

        NSControl(View).setEnabled(Enabled);
      end;
      ckSlider: begin
        NSSlider(View).setMinValue(Min);
        NSSlider(View).setMaxValue(Max);
        NSSlider(View).setDoubleValue(Value);
        NSControl(View).setEnabled(Enabled);
      end;
      ckTabView: begin
        while NSTabView(View).numberOfTabViewItems > Length(Items) do
          NSTabView(View).removeTabViewItem(NSTabView(View).tabViewItemAtIndex(
            NSTabView(View).numberOfTabViewItems - 1));

        while NSTabView(View).numberOfTabViewItems < Length(Items) do begin
          Item := NSTabViewItem.alloc.init.autorelease;
          Page := TTopazCocoaPageView.alloc.initWithFrame(NSMakeRect(0, 0, 10, 10)).autorelease;
          Item.setView(Page);
          NSTabView(View).addTabViewItem(Item);
        end;

        for I := 0 to High(Items) do begin
          Item := NSTabView(View).tabViewItemAtIndex(I);
          Item.setLabel(UnicodeStringToNSString(Items[I]));
          TTopazCocoaPageView(Item.view).ElementPtr := AElement;
          TTopazCocoaPageView(Item.view).PageIndex := I;
          Item.view.setNeedsDisplay_(True);
        end;

        if (SelectedIndex >= 0) and (SelectedIndex <= High(Items)) and
          (NSTabView(View).indexOfTabViewItem(NSTabView(View).selectedTabViewItem) <> SelectedIndex) then
            NSTabView(View).selectTabViewItemAtIndex(SelectedIndex);
      end;
      ckProgress: begin
        NSProgressIndicator(View).setMinValue(Min);
        NSProgressIndicator(View).setMaxValue(Max);
        NSProgressIndicator(View).setDoubleValue(Value);
      end;
    end;
  CocoaApplyOptions(AElement, Target, View);
  finally
    Target.Updating := False;
  end;

  View.setNeedsDisplay_(True);
end;

procedure NativeFocus(AElement: PTopazUIElement);
var
  View: NSView;
  Resp: NSResponder;
begin
  if (AElement^.Base.Handle = 0) or not Assigned(AElement^.Window) then
    exit;

  View := NSView(AElement^.Base.Handle);
  if AElement^.Properties.Control in [ckListBox, ckListView, ckTreeView] then
    View := NSScrollView(View).documentView
  else if AElement^.Properties.Control = ckSpinEdit then
    View := TTopazCocoaActionTarget(AElement^.Base.Metadata).SpinField
  else if
    ((AElement^.Properties.Control = ckTextbox) and AElement^.Properties.Multiline) then
      View := NSScrollView(View).documentView;
  Resp := View.window.firstResponder;

  if (Resp = View) or (Resp.isKindOfClass(NSText) and (id(NSText(Resp).delegate) = id(View))) then
    exit;

  View.window.makeFirstResponder(View);
end;
