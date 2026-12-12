var
  TuiTerm: TTUITerminal = nil;

function TuiColor(AValue: Int64): TTUIColor;
begin
  if AValue <= 0 then begin
    Result.Level := cclNone;
    Result.Transparent := False;
  end else if AValue >= $1000000 then
    Result := TTUIColor.Create(Byte((AValue shr 16) and $FF), Byte((AValue shr 8) and $FF), Byte(AValue and $FF))
  else
    Result := TTUIColor.Create(Byte((AValue - 1) and $FF));
end;

function TuiPixel(ACode: UnicodeChar; AFg, ABg, AStyles: Int64): TTUIPixel;
var
  Style: TTUIPixelTextStyle;
  Set_: TTUIPixelTextStyles;
begin
  Set_ := [];
  for Style := Low(TTUIPixelTextStyle) to High(TTUIPixelTextStyle) do
    if (AStyles shr Ord(Style)) and 1 <> 0 then
      Include(Set_, Style);
  Result := TTUIPixel.Create(ACode, Set_, TuiColor(AFg), TuiColor(ABg));
end;

function TuiOpen(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  if TuiTerm = nil then
    TuiTerm := TTUITerminal.Create;
  TuiTerm.BeginSession;
  AResult := SysBool(AVM, True);
end;

function TuiClose(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  if TuiTerm <> nil then begin
    TuiTerm.EndSession;
    FreeAndNil(TuiTerm);
  end;
  AResult := SysBool(AVM, True);
end;

function TuiWidth(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  if TuiTerm <> nil then AResult := SysInt(AVM, TuiTerm.Surface.Bounds.Width)
  else AResult := SysInt(AVM, 0);
end;

function TuiHeight(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  if TuiTerm <> nil then AResult := SysInt(AVM, TuiTerm.Surface.Bounds.Height)
  else AResult := SysInt(AVM, 0);
end;

function TuiClear(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  if TuiTerm <> nil then
    TuiTerm.Surface.FillRect(TRect.Create(0, 0, TuiTerm.Surface.Bounds.Width, TuiTerm.Surface.Bounds.Height),
      TuiPixel(' ', 0, TextInt(AArguments, 0), 0));
  AResult := SysBool(AVM, TuiTerm <> nil);
end;

function TuiPut(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
  X, Y: SizeInt;
begin
  Result := True;
  if TuiTerm <> nil then begin
    Text := TextArg(AArguments, 2);
    X := TextInt(AArguments, 0);
    Y := TextInt(AArguments, 1);
    if Text <> '' then
      TuiTerm.Surface.WriteText(Text, TRect.Create(X, Y, X + Length(Text), Y + 1),
        TuiPixel(' ', TextInt(AArguments, 3), TextInt(AArguments, 4), TextInt(AArguments, 5)),
        staLeft, stlTop, False, False);
  end;
  AResult := SysBool(AVM, TuiTerm <> nil);
end;

function TuiFill(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Text: UnicodeString;
  X, Y: SizeInt;
begin
  Result := True;
  if TuiTerm <> nil then begin
    Text := TextArg(AArguments, 4);
    if Text = '' then Text := ' ';
    X := TextInt(AArguments, 0);
    Y := TextInt(AArguments, 1);
    TuiTerm.Surface.FillRect(TRect.Create(X, Y, X + TextInt(AArguments, 2), Y + TextInt(AArguments, 3)),
      TuiPixel(Text[1], TextInt(AArguments, 5), TextInt(AArguments, 6), 0));
  end;
  AResult := SysBool(AVM, TuiTerm <> nil);
end;

function TuiBox(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  X, Y, LineKind: SizeInt;
begin
  Result := True;
  if TuiTerm <> nil then begin
    X := TextInt(AArguments, 0);
    Y := TextInt(AArguments, 1);
    LineKind := TextInt(AArguments, 4);
    if (LineKind < Ord(Low(TTUILineType))) or (LineKind > Ord(High(TTUILineType))) then
      LineKind := Ord(ltSingle);
    TuiTerm.Surface.Rectangle(TRect.Create(X, Y, X + TextInt(AArguments, 2), Y + TextInt(AArguments, 3)),
      TuiPixel(' ', TextInt(AArguments, 5), TextInt(AArguments, 6), 0),
      TuiPixel(' ', TextInt(AArguments, 5), TextInt(AArguments, 6), 0),
      TTUILineType(LineKind));
  end;
  AResult := SysBool(AVM, TuiTerm <> nil);
end;

function TuiCursor(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  if TuiTerm <> nil then
    TuiTerm.CursorPosition := TPoint.Create(TextInt(AArguments, 0), TextInt(AArguments, 1));
  AResult := SysBool(AVM, TuiTerm <> nil);
end;

function TuiPresent(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := True;
  if TuiTerm <> nil then
    TuiTerm.Present;
  AResult := SysBool(AVM, TuiTerm <> nil);
end;

function TuiPoll(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Event: TTUIEvent;
  ShiftBits: Integer;
  Button, Wheel: Integer;
  Pos: TPoint;
  Key: Integer;
begin
  Result := True;
  if (TuiTerm = nil) or not TuiTerm.WaitEvent(Integer(TextInt(AArguments, 0)), Event) then begin
    AResult := SysStringArray(AVM, []);
    exit;
  end;
  ShiftBits := 0;
  Button := 0;
  Wheel := 0;
  Key := 0;
  Pos := TPoint.Create(0, 0);
  case Event.Kind of
    teKeyPressed, teShiftStateChanged: begin
      Key := Ord(Event.Key);
      if ssShift in Event.ShiftState then ShiftBits := ShiftBits or 1;
      if ssCtrl in Event.ShiftState then ShiftBits := ShiftBits or 2;
      if ssAlt in Event.ShiftState then ShiftBits := ShiftBits or 4;
    end;
    teMouseDown, teMouseUp, teMouseMove, teMouseWheel, teMouseDblClick: begin
      Pos := Event.MousePosition;
      Move(Event.MouseButton, Button, SizeOf(Event.MouseButton));
      Move(Event.MouseWheel, Wheel, SizeOf(Event.MouseWheel));
    end;
    teResized: Pos := TPoint.Create(Event.Width, Event.Height);
  end;
  AResult := SysStringArray(AVM, [UnicodeString(IntToStr(Ord(Event.Kind))), UnicodeString(IntToStr(Key)),
    UnicodeString(IntToStr(ShiftBits)), UnicodeString(IntToStr(Pos.X)), UnicodeString(IntToStr(Pos.Y)),
    UnicodeString(IntToStr(Button and $FF)), UnicodeString(IntToStr(Wheel and $FF))]);
end;

procedure RegisterStdTUI(AVM: TTopazVirtualMachineBase);
var
  VM: TTopazXVirtualMachine;
  S, I, B: TTopazXType;
begin
  VM := TTopazXVirtualMachine(AVM);
  S := VM.BasicTypeByKind(okUnicodeString);
  I := VM.BasicTypeByKind(okInt64);
  B := VM.BasicTypeByKind(okBoolean);
  SysAddFunc(AVM, 'CORE.TUI', 'OPEN', @TuiOpen, [], [], B);
  SysAddFunc(AVM, 'CORE.TUI', 'CLOSE', @TuiClose, [], [], B);
  SysAddFunc(AVM, 'CORE.TUI', 'WIDTH', @TuiWidth, [], [], I);
  SysAddFunc(AVM, 'CORE.TUI', 'HEIGHT', @TuiHeight, [], [], I);
  SysAddFunc(AVM, 'CORE.TUI', 'CLEAR', @TuiClear, ['BACKGROUND'], [I], B);
  SysAddFunc(AVM, 'CORE.TUI', 'PUT', @TuiPut, ['X', 'Y', 'TEXT', 'FOREGROUND', 'BACKGROUND', 'STYLES'], [I, I, S, I, I, I], B);
  SysAddFunc(AVM, 'CORE.TUI', 'FILL', @TuiFill, ['X', 'Y', 'WIDTH', 'HEIGHT', 'CHAR', 'FOREGROUND', 'BACKGROUND'], [I, I, I, I, S, I, I], B);
  SysAddFunc(AVM, 'CORE.TUI', 'BOX', @TuiBox, ['X', 'Y', 'WIDTH', 'HEIGHT', 'LINE', 'FOREGROUND', 'BACKGROUND'], [I, I, I, I, I, I, I], B);
  SysAddFunc(AVM, 'CORE.TUI', 'CURSOR', @TuiCursor, ['X', 'Y'], [I, I], B);
  SysAddFunc(AVM, 'CORE.TUI', 'PRESENT', @TuiPresent, [], [], B);
  SysAddFunc(AVM, 'CORE.TUI', 'POLL', @TuiPoll, ['TIMEOUT'], [I], TTopazXType(VM.GetGlobalType(Hash('ARRAY(UNICODESTRING)'))));
end;
