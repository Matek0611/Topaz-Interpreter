{ macOS: canvas, text, images, native controls and input routing for UI elements }

const
  COCOA_TEXT_DRAW_OPTIONS = 1;
  COCOA_TEXT_UNLIMITED = 100000;

var
  CocoaRecreating: Boolean = False;

function CocoaStr(AString: NSString): UnicodeString;
begin
  if Assigned(AString) then
    Result := UTF8Decode(AString.UTF8String)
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

procedure TTopazUIElementCanvas.ScaleBy(ASX, ASY: Double);
begin
  CGContextScaleCTM(CGContextRef(Context), ASX, ASY);
end;

procedure TTopazUIElementCanvas.Rotate(ARadians: Double);
begin
  CGContextRotateCTM(CGContextRef(Context), ARadians);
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
  CGContextAddEllipseInRect(CGContextRef(Context), CGRectMake(ARect.Left, ARect.Top, ARect.Width, ARect.Height));
  CGFillCurrentPath(CGContextRef(Context), ABrush, ARect);
end;

procedure TTopazUIElementCanvas.StrokeEllipse(const ARect: TTopazUIRect; AColor: TTopazUIColor;
  AWidth: Double);
begin
  CGSetStroke(CGContextRef(Context), AColor);
  CGContextSetLineWidth(CGContextRef(Context), AWidth);
  CGContextStrokeEllipseInRect(CGContextRef(Context), CGRectMake(ARect.Left, ARect.Top, ARect.Width, ARect.Height));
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

{ Text }

function CocoaFont(const AFont: TTopazUIElementFont): NSFont;
var
  Size: CGFloat;
begin
  Size := AFont.Size;
  if Size <= 0 then
    Size := 12;

  Result := nil;

  if (AFont.Name <> '') and not SameText(AFont.Name, 'default') then
    Result := NSFont.fontWithName_size(UnicodeStringToNSString(AFont.Name), Size);

  if not Assigned(Result) then begin
    if AFont.Weight >= 600 then
      Result := NSFont.boldSystemFontOfSize(Size)
    else
      Result := NSFont.systemFontOfSize(Size);
  end;

  if (AFont.Style <> fsNormal) and Assigned(Result) then
    Result := NSFontManager.sharedFontManager.convertFont_toHaveTrait(Result, NSItalicFontMask);
end;

function CocoaAttributedText(constref ABlock: TTopazUIElementTextBlock): NSMutableAttributedString;
var
  I: SizeInt;
  Attrs: NSMutableDictionary;
  Para: NSMutableParagraphStyle;
  Part: NSAttributedString;
begin
  Result := NSMutableAttributedString.alloc.init.autorelease;

  for I := 0 to High(ABlock.Parts) do begin
    if not ABlock.Parts[I].Visible then
      continue;

    Para := NSMutableParagraphStyle.alloc.init.autorelease;
    Para.setAlignment(Ord(ABlock.Parts[I].HorizontalPosition));

    case ABlock.Parts[I].Wrap of
      twNone:
        if ABlock.Parts[I].Overflow = 'ellipsis' then
          Para.setLineBreakMode(4)
        else
          Para.setLineBreakMode(2);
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

    if Length(ABlock.Parts[I].Decoration) > 0 then begin
      Attrs.setObject_forKey(NSNumber.numberWithInt(1), NSUnderlineStyleAttributeName);
      Attrs.setObject_forKey(TopazToNSColor(ABlock.Parts[I].Decoration[0].Color), NSUnderlineColorAttributeName);
    end;

    Part := NSAttributedString.alloc.initWithString_attributes(
      UnicodeStringToNSString(ABlock.Parts[I].Content), Attrs).autorelease;
    Result.appendAttributedString(Part);
  end;
end;

function TopazUIMeasureText(constref ABlock: TTopazUIElementTextBlock;
  AMaxWidth: Double): TPointF;
var
  Text: NSAttributedString;
  Box: NSRect;
  W: CGFloat;
begin
  Result := TPointF.Create(0, 0);

  if Length(ABlock.Parts) = 0 then
    exit;

  Text := CocoaAttributedText(ABlock);
  W := AMaxWidth;
  if W <= 0 then
    W := COCOA_TEXT_UNLIMITED;

  Box := Text.boundingRectWithSize_options(NSMakeSize(W, COCOA_TEXT_UNLIMITED), COCOA_TEXT_DRAW_OPTIONS);
  Result := TPointF.Create(Ceil(Box.size.width), Ceil(Box.size.height));
end;

procedure TTopazUIElementCanvas.DrawText(constref ABlock: TTopazUIElementTextBlock;
  const ARect: TTopazUIRect);
var
  Text: NSAttributedString;
  Box: NSRect;
  Y, Free: Double;
  Offs: TPointF;
begin
  if (Length(ABlock.Parts) = 0) or (ARect.Width <= 0) then
    exit;

  Text := CocoaAttributedText(ABlock);
  Box := Text.boundingRectWithSize_options(NSMakeSize(ARect.Width, COCOA_TEXT_UNLIMITED), COCOA_TEXT_DRAW_OPTIONS);
  Free := ARect.Height - Box.size.height;
  Offs := ABlock.Parts[0].Offset;

  case ABlock.Parts[0].VerticalPosition of
    tpCenter:
      Y := ARect.Top + Free / 2;
    tpEnd:
      Y := ARect.Top + Free;
  else
    Y := ARect.Top;
  end;

  Text.drawWithRect_options(NSMakeRect(ARect.Left + Offs.X, Y + Offs.Y, ARect.Width,
    Math.Max(Box.size.height, 1)), COCOA_TEXT_DRAW_OPTIONS);
end;

{ Images }

function TopazUILoadImage(const AFileName: UnicodeString): Pointer;
var
  Img: NSImage;
begin
  Img := NSImage.alloc.initWithContentsOfFile(UnicodeStringToNSString(AFileName));
  Result := Img;
end;

procedure TopazUIFreeImage(AImage: Pointer);
begin
  if Assigned(AImage) then
    NSImage(AImage).release;
end;

function TopazUIImageSize(AImage: Pointer): TPointF;
begin
  if Assigned(AImage) then
    Result := TPointF.Create(NSImage(AImage).size.width, NSImage(AImage).size.height)
  else
    Result := TPointF.Create(0, 0);
end;

procedure TTopazUIElementCanvas.DrawImage(AImage: Pointer; const ARect: TTopazUIRect;
  AOpacity: Double);
begin
  if not Assigned(AImage) then
    exit;

  NSImage(AImage).drawInRect_fromRect_operation_fraction_respectFlipped_hints(
    NSMakeRect(ARect.Left, ARect.Top, ARect.Width, ARect.Height), NSZeroRect, 2, AOpacity, True, nil);
end;

{ Window geometry and invalidation }

function CocoaTitlebarHeight(AWindow: NSWindow): CGFloat;
begin
  Result := NSHeight(AWindow.contentView.frame) - NSHeight(AWindow.contentLayoutRect);
  if Result < 0 then
    Result := 0;
end;

function WindowClientRect(AWindow: PTopazUIWindow): TTopazUIRect;
var
  Wnd: NSWindow;
  Top: Double;
begin
  if not AWindow^.Base.Initialized then
    exit(TTopazUIRect.Bounds(0, 0, AWindow^.Base.Box.Width, AWindow^.Base.Box.Height));

  Wnd := NSWindow(AWindow^.Base.Handle);
  Top := 0;

  if AWindow^.Titlebar.Visible then
    Top := CocoaTitlebarHeight(Wnd);

  Result := TTopazUIRect.Bounds(0, Top, Wnd.contentView.bounds.size.width,
    Math.Max(0, Wnd.contentView.bounds.size.height - Top));
end;

procedure InvalidateWindowRect(AWindow: PTopazUIWindow; const ARect: TTopazUIRect);
var
  View: NSView;
  H: Double;
begin
  if not Assigned(AWindow) or not AWindow^.Base.Initialized or (pthread_main_np = 0) then
    exit;

  View := NSWindow(AWindow^.Base.Handle).contentView;
  H := View.bounds.size.height;
  View.setNeedsDisplayInRect(NSMakeRect(ARect.Left, H - ARect.Bottom, ARect.Width, ARect.Height));
end;

procedure PlatformElementsChanged(AWindow: PTopazUIWindow);
begin
  InvalidateWindowRect(AWindow, WindowClientRect(AWindow));
end;

{ Painting }

procedure CocoaBeginCanvas(AHeight: Double; AWindow: PTopazUIWindow;
  out ACanvas: TTopazUIElementCanvas);
var
  Ctx: CGContextRef;
begin
  Ctx := CGContextRef(NSGraphicsContext.currentContext.graphicsPort);
  NSGraphicsContext.currentContext.saveGraphicsState;
  CGContextSaveGState(Ctx);
  CGContextTranslateCTM(Ctx, 0, AHeight);
  CGContextScaleCTM(Ctx, 1, -1);
  NSGraphicsContext.setCurrentContext(NSGraphicsContext.graphicsContextWithGraphicsPort_flipped(Ctx, True));

  ACanvas.Context := Ctx;
  ACanvas.Window := AWindow;
  ACanvas.Width := 0;
  ACanvas.Height := 0;
  ACanvas.Active := True;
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
  Dirty := TTopazUIRect.Bounds(ADirty.origin.x - Client.Left, H - ADirty.origin.y - ADirty.size.height - Client.Top,
    ADirty.size.width, ADirty.size.height);

  CocoaBeginCanvas(H, AWindow, Canvas);
  try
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
begin
  E := AElement;
  Result := Assigned(E) and E^.Properties.CustomPaint and E^.Base.Handlers.Has('paint');

  if not Result then
    exit;

  CocoaBeginCanvas(AView.bounds.size.height, E^.Window, Canvas);
  try
    E^.Paint(Canvas, TTopazUIRect.Bounds(ADirty.origin.x, AView.bounds.size.height - ADirty.origin.y - ADirty.size.height,
      ADirty.size.width, ADirty.size.height));
  finally
    CocoaEndCanvas(Canvas);
  end;
end;

{ Input routing }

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

function CocoaRouteKey(AWindow: PTopazUIWindow; ASource: NSEvent; AType: TTopazUIEventType): Boolean;
var
  Ev: TTopazUIEvent;
  Chars: UnicodeString;
begin
  Chars := CocoaStr(ASource.characters);

  if (Chars = #25) or (ASource.keyCode = 48) then
    Chars := #9;

  Ev := TTopazUIEvent.Create(AType, AWindow);
  Ev.KeyCode := ASource.keyCode;
  Ev.Text := Chars;
  CocoaFillModifiers(Ev, ASource);
  Result := AWindow^.RouteEvent(@Ev);

  if not Result and (AType = uieKeyDown) and (Chars <> '') and (Chars <> #9) and
    not Ev.CtrlKey and not Ev.MetaKey then begin
      Ev.&Type := uieChar;
      Result := AWindow^.RouteEvent(@Ev);
  end;
end;

{ Native controls }

type

  { TTopazCocoaActionTarget }

  TTopazCocoaActionTarget = objcclass(NSObject)
  public
    ElementPtr: Pointer;
  public
    procedure activated(sender: id); message 'activated:';
    procedure tabView_didSelectTabViewItem(tabView: NSTabView; tabViewItem: NSTabViewItem); message 'tabView:didSelectTabViewItem:';
    procedure controlTextDidBeginEditing(obj: NSNotification); override;
    procedure controlTextDidChange(obj: NSNotification); override;
    procedure controlTextDidEndEditing(obj: NSNotification); override;
  end;

  TTopazCocoaButtonView = objcclass(NSButton)
  public
    ElementPtr: Pointer;
  public
    procedure drawRect(dirtyRect: NSRect); message 'drawRect:'; override;
  end;

  TTopazCocoaTextView = objcclass(NSTextField)
  public
    ElementPtr: Pointer;
  public
    procedure drawRect(dirtyRect: NSRect); message 'drawRect:'; override;
    function textView_menu_forEvent_atIndex(view: NSTextView; aMenu: NSMenu;
      event: NSEvent; charIndex: NSUInteger): NSMenu; message 'textView:menu:forEvent:atIndex:';
  end;

  TTopazCocoaSecureTextView = objcclass(NSSecureTextField)
  public
    ElementPtr: Pointer;
  public
    procedure drawRect(dirtyRect: NSRect); message 'drawRect:'; override;
    function textView_menu_forEvent_atIndex(view: NSTextView; aMenu: NSMenu;
      event: NSEvent; charIndex: NSUInteger): NSMenu; message 'textView:menu:forEvent:atIndex:';
  end;

  TTopazCocoaPopUpView = objcclass(NSPopUpButton)
  public
    ElementPtr: Pointer;
  public
    procedure drawRect(dirtyRect: NSRect); message 'drawRect:'; override;
  end;

  TTopazCocoaSliderView = objcclass(NSSlider)
  public
    ElementPtr: Pointer;
  public
    procedure drawRect(dirtyRect: NSRect); message 'drawRect:'; override;
  end;

  NSSwitch = objcclass external name 'NSSwitch' (NSControl)
  public
    function state: NSInteger; message 'state';
    procedure setState(AValue: NSInteger); message 'setState:';
  end;

  TTopazCocoaSwitchView = objcclass(NSSwitch)
  public
    ElementPtr: Pointer;
  end;

  TTopazCocoaTabView = objcclass(NSTabView)
  public
    ElementPtr: Pointer;
  public
    function hitTest(aPoint: NSPoint): NSView; message 'hitTest:'; override;
  end;

  TTopazCocoaPageView = objcclass(NSView)
  public
    ElementPtr: Pointer;
    PageIndex: SizeInt;
  public
    function hitTest(aPoint: NSPoint): NSView; message 'hitTest:'; override;
    procedure drawRect(dirtyRect: NSRect); message 'drawRect:'; override;
  end;

  TTopazCocoaProgressView = objcclass(NSProgressIndicator)
  public
    ElementPtr: Pointer;
  public
    procedure drawRect(dirtyRect: NSRect); message 'drawRect:'; override;
  end;

function TTopazCocoaTabView.hitTest(aPoint: NSPoint): NSView;
begin
  if NSPointInRect(convertPoint_fromView(aPoint, superview), contentRect) then
    Result := nil
  else
    Result := inherited hitTest(aPoint);
end;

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

function TTopazCocoaTextView.textView_menu_forEvent_atIndex(view: NSTextView;
  aMenu: NSMenu; event: NSEvent; charIndex: NSUInteger): NSMenu;
begin
  CocoaLocalizeTextMenu(aMenu);
  Result := aMenu;
end;

function TTopazCocoaSecureTextView.textView_menu_forEvent_atIndex(view: NSTextView;
  aMenu: NSMenu; event: NSEvent; charIndex: NSUInteger): NSMenu;
begin
  CocoaLocalizeTextMenu(aMenu);
  Result := aMenu;
end;

procedure TTopazCocoaTextView.drawRect(dirtyRect: NSRect);
begin
  if not CocoaNativePaint(Self, ElementPtr, dirtyRect) then
    inherited drawRect(dirtyRect);
end;

procedure TTopazCocoaSecureTextView.drawRect(dirtyRect: NSRect);
begin
  if not CocoaNativePaint(Self, ElementPtr, dirtyRect) then
    inherited drawRect(dirtyRect);
end;

procedure TTopazCocoaPopUpView.drawRect(dirtyRect: NSRect);
begin
  if not CocoaNativePaint(Self, ElementPtr, dirtyRect) then
    inherited drawRect(dirtyRect);
end;

procedure TTopazCocoaSliderView.drawRect(dirtyRect: NSRect);
begin
  if not CocoaNativePaint(Self, ElementPtr, dirtyRect) then
    inherited drawRect(dirtyRect);
end;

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
    if not Cur^.Properties.Visible or (Cur^.Properties.Style.Display = udNone) then
      exit(False);

    if Cur^.ParentType = eptElement then
      Cur := Cur^.ParentElement
    else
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

procedure TTopazCocoaActionTarget.activated(sender: id);
var
  E: PTopazUIElement;
  Ev: TTopazUIEvent;
  View: NSObject;
begin
  E := ElementPtr;

  if not Assigned(E) or not Assigned(E^.Window) then
    exit;

  View := NSObject(sender);

  with E^.Properties do
    case Control of
      ckCheckbox:
        Checked := NSButton(View).state = NSOnState;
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
        Value := NSSlider(View).doubleValue;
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
    ckSlider: begin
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
begin
  E := ElementPtr;

  if not Assigned(E) or (E^.Properties.Control <> ckTextbox) then
    exit;

  if Length(E^.Properties.Text.Parts) = 0 then
    E^.SetText('');

  E^.Properties.Text.Parts[0].Content := CocoaStr(NSControl(obj.object_).stringValue);
  Ev := TTopazUIEvent.Create(uieInput, E);
  Ev.Text := E^.GetText;
  E^.Dispatch(@Ev);
  Ev := TTopazUIEvent.Create(uieChange, E);
  Ev.Text := E^.GetText;
  E^.Dispatch(@Ev);
end;

procedure TTopazCocoaActionTarget.controlTextDidEndEditing(obj: NSNotification);
var
  E: PTopazUIElement;
begin
  E := ElementPtr;

  if Assigned(E) and Assigned(E^.Window) and (E^.Window^.FocusedElement = E) then
    E^.Window^.FocusElement(nil);
end;

procedure NativeCreate(AElement: PTopazUIElement);
var
  Parent: NSView;
  View: NSView;
  Target: TTopazCocoaActionTarget;
  Frame: NSRect;
begin
  if not Assigned(AElement^.Window) or not AElement^.Window^.Base.Initialized or
    (AElement^.Base.Handle <> 0) then
      exit;

  Parent := NSWindow(AElement^.Window^.Base.Handle).contentView;
  Frame := NSMakeRect(0, 0, 80, 24);

  Target := TTopazCocoaActionTarget.alloc.init;
  Target.ElementPtr := AElement;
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
      if AElement^.Properties.Password then begin
        View := TTopazCocoaSecureTextView.alloc.initWithFrame(Frame);
        TTopazCocoaSecureTextView(View).ElementPtr := AElement;
      end else begin
        View := TTopazCocoaTextView.alloc.initWithFrame(Frame);
        TTopazCocoaTextView(View).ElementPtr := AElement;
      end;

      NSTextField(View).setDelegate(NSTextFieldDelegateProtocol(Target));
    end;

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

  Parent.addSubview(View);

  AElement^.Base.Handle := TTopazUIHandle(View);
  AElement^.Base.Metadata := Target;
  NativeUpdate(AElement);
end;

procedure NativeDestroy(AElement: PTopazUIElement);
begin
  if AElement^.Base.Handle <> 0 then begin
    NSView(AElement^.Base.Handle).removeFromSuperview;
    NSView(AElement^.Base.Handle).release;
    AElement^.Base.Handle := 0;
  end;

  if Assigned(AElement^.Base.Metadata) then begin
    TTopazCocoaActionTarget(AElement^.Base.Metadata).ElementPtr := nil;
    TTopazCocoaActionTarget(AElement^.Base.Metadata).release;
    AElement^.Base.Metadata := nil;
  end;
end;

procedure NativeUpdate(AElement: PTopazUIElement);
var
  View: NSView;
  Abs: TTopazUIRect;
  H: Double;
  I: SizeInt;
  Titles: NSMutableArray;
  Cur: UnicodeString;
  Item: NSTabViewItem;
  Page: NSView;
begin
  if (AElement^.Base.Handle = 0) or not Assigned(AElement^.Window) or
    not AElement^.Window^.Base.Initialized then
      exit;

  View := NSView(AElement^.Base.Handle);
  Abs := AElement^.AbsoluteBounds;
  H := NSWindow(AElement^.Window^.Base.Handle).contentView.bounds.size.height;

  if AElement^.Properties.Control = ckSwitch then
    View.setFrame(NSMakeRect(Abs.Left, H - Abs.Top - (AElement^.Base.Box.Height + 22) / 2, 38, 22))
  else if AElement^.Properties.Control = ckTabView then
    View.setFrame(NSMakeRect(Abs.Left, H - Abs.Top - AElement^.Base.Box.Height,
      AElement^.Base.Box.Width, AElement^.Base.Box.Height))
  else
    View.setFrame(NSMakeRect(Abs.Left, H - Abs.Top - AElement^.Base.Box.Height,
      AElement^.Base.Box.Width, AElement^.Base.Box.Height));
  View.setHidden(not CocoaElementVisible(AElement));

  with AElement^.Properties do
    case Control of
      ckButton, ckCheckbox, ckRadio: begin
        NSButton(View).setTitle(UnicodeStringToNSString(AElement^.GetText));
        NSControl(View).setEnabled(Enabled);

        if Control <> ckButton then begin
          if Checked then
            NSButton(View).setState(NSOnState)
          else
            NSButton(View).setState(NSOffState);
        end;
      end;

      ckTextbox: begin
        Cur := CocoaStr(NSControl(View).stringValue);

        if Cur <> AElement^.GetText then
          NSControl(View).setStringValue(UnicodeStringToNSString(AElement^.GetText));

        NSControl(View).setEnabled(Enabled);
        NSTextField(View).setPlaceholderString(UnicodeStringToNSString(Placeholder));
      end;

      ckCombobox: begin
        if NSPopUpButton(View).numberOfItems <> Length(Items) then begin
          NSPopUpButton(View).removeAllItems;

          for I := 0 to High(Items) do
            NSPopUpButton(View).addItemWithTitle(UnicodeStringToNSString(Items[I]));
        end;

        if (SelectedIndex >= 0) and (SelectedIndex <= High(Items)) then
          NSPopUpButton(View).selectItemAtIndex(SelectedIndex);

        NSControl(View).setEnabled(Enabled);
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
  Resp := View.window.firstResponder;

  if (Resp = View) or (Resp.isKindOfClass(NSText) and (id(NSText(Resp).delegate) = id(View))) then
    exit;

  View.window.makeFirstResponder(View);
end;
